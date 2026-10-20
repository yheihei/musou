--!strict
-- 下忍の個体の上限を比べる負荷の記録の数え方（#76 の PM判断 2026-10-21。サーバー全体の上限を 40 → 48 → 60 で段階的に比べる）。
-- 記録を取るのは KotaiFukaService、上限の切り替え（窓口の SetMaxKotai）は GeninKotaiService、値は Config.luau の KotaiFuka 節にある。
-- Roblox の API は使わない。位置は水平の (x, z)、時間は秒（時刻は呼ぶ側の os.clock）。
--
-- - 分布（bunpu）: 標本の数・平均・最小・最大と、p50・p95・p99（小さい順に並べた nearest-rank）。標本が無ければ数 0 だけ
-- - 届かない数の内訳（todokanai）: 出し入れの1回の判断の後に、出ている個体の数（両軍）が上限に届かない数を、次の順に割り振る
--   （足すと届かない数になる）
--   1. メンバーなし（nashi）: 区画の中に倒れていない出撃メンバーがいない
--   2. 兵が足りない（heisu）: 出す対象の部隊（メンバーの近くの部隊）の兵数で決まる、まとまりの枠の合計が上限より少ない分
--   3. 出現待ち（shutsugen）: 出したい部隊の周りに出せる位置が無く（視界の中など）、この判断で出せなかった分
--   4. 枠（waku）: 1回の判断で出す上限（GeninKotai 節の MaxPerTick）を使い切り、この判断では出しに行かなかった分
--   5. 配分（haibun）: まとまりの枠はあるが、味方軍の枠（MikataRate）・返却待ちの補充の停止・部隊ごとの目標の分け方（兵数の比）で、
--      この判断で出す部隊が無かった分（上の残り）
-- - 判断ごとの内訳を足し合わせ（addTodokanai）、理由ごとの「届かない数 × 判断の間隔」（個体・秒）と、一番多い理由だった回数を数える
-- - 空白（kuhaku）: 出撃メンバーの近く（ChikakuKyori）に攻撃できる敵軍の下忍の個体がいない連続の秒。首領が近い・耐久が減る間も
--   除かない。KuhakuMin 秒以上続いたものを1回に数える。一番長い秒は短い空白も含め、続いている空白も入れる
-- - 一撃（hantei）: プレイヤーの攻撃の判定1つで当てた数（下忍・上忍・首領）と、倒した下忍の数。当てた数 0 は空振り。
--   技（通常攻撃・チャージ攻撃・ジャンプ攻撃・奥義）ごとと、1回の技（同じ行動の判定の合計）ごとにも数える
-- - 近くの数（chikakuOf）: 出撃メンバー1人から、攻撃の届く範囲と近くにいる敵軍の下忍の数
-- - 山（yama）: 出来事（新しく作った体・撃破）の時刻から、幅（秒）の中に入る数の一番多い数

local KotaiFuka = {}

-- 空白のまとめに出す、長い順の件数
local NAGAI = 5

-- 水平の位置
export type Point = { x: number, z: number }

-- 標本の分布
export type Bunpu = {
	n: number,
	mean: number?,
	min: number?,
	max: number?,
	p50: number?,
	p95: number?,
	p99: number?,
}

-- 小さい順に並べた標本の p（0〜1）の値（nearest-rank。順位は ceil(p × 数) を 1〜数に収めたもの）。標本が無ければ nil
function KotaiFuka.percentile(sorted: { number }, p: number): number?
	local n = #sorted
	if n == 0 then
		return nil
	end
	-- 掛け算の誤差で順位が1つ上がらないよう、わずかに引いてから切り上げる
	local index = math.clamp(math.ceil(p * n - 1e-9), 1, n)
	return sorted[index]
end

-- 標本の分布。数・平均・最小・最大・p50・p95・p99。標本が無ければ数 0 だけ
function KotaiFuka.bunpu(samples: { number }): Bunpu
	local n = #samples
	if n == 0 then
		return { n = 0 }
	end
	local sorted = table.clone(samples)
	table.sort(sorted)
	local total = 0
	for _, value in sorted do
		total += value
	end
	return {
		n = n,
		mean = total / n,
		min = sorted[1],
		max = sorted[n],
		p50 = KotaiFuka.percentile(sorted, 0.5),
		p95 = KotaiFuka.percentile(sorted, 0.95),
		p99 = KotaiFuka.percentile(sorted, 0.99),
	}
end

-- 分布の値を、小数点以下 digits 桁に丸めたもの（窓口で返す用。数はそのまま）
function KotaiFuka.marume(bunpu: Bunpu, digits: number): Bunpu
	local scale = 10 ^ digits
	local function round(value: number?): number?
		return if value then math.round(value * scale) / scale else nil
	end
	return {
		n = bunpu.n,
		mean = round(bunpu.mean),
		min = round(bunpu.min),
		max = round(bunpu.max),
		p50 = round(bunpu.p50),
		p95 = round(bunpu.p95),
		p99 = round(bunpu.p99),
	}
end

-- 基準の値 kijun（40 体の p95 など）と比べて、今の値 ima が rate（0.2 なら 20%）以上悪い（大きい）か。どちらかが無ければ false
function KotaiFuka.akka(kijun: number?, ima: number?, rate: number): boolean
	if kijun == nil or ima == nil or kijun <= 0 then
		return false
	end
	return ima >= kijun * (1 + rate) - 1e-9
end

-- 出し入れの1回の判断の様子（GeninKotaiService が判断の後に渡す）
export type Shindan = {
	-- 今の上限（窓口の SetMaxKotai で替えた値か、Config.luau の MaxKotai）
	cap: number,
	-- 判断の後に出ている個体の数（両軍）と、軍ごとの数
	present: number,
	mikata: number,
	teki: number,
	-- まとまりの枠の合計・需要の合計・味方軍の上限の合計・味方軍の目標の合計と、まとまりの数
	quota: number,
	demand: number,
	mikataCap: number,
	mikataTarget: number,
	groups: number,
	-- 区画の中の倒れていない出撃メンバーの数
	members: number,
	-- この判断で出したい数・出した数・出す位置が無く出せなかった数（出現待ち）・1回の上限で出しに行かなかった数（枠）
	want: number,
	spawned: number,
	shutsugen: number,
	waku: number,
	-- この判断で部隊へ戻した数
	returned: number,
	-- 判断にかかった時間（ミリ秒）
	ms: number,
}

-- 上限に届かない理由
export type Riyu = "nashi" | "heisu" | "shutsugen" | "waku" | "haibun"

-- 届かない理由を割り振る順。一番多い理由が同じ数のときも、この順で先の理由にする
KotaiFuka.RIYU = { "nashi", "heisu", "shutsugen", "waku", "haibun" } :: { Riyu }

-- 1回の判断の届かない数（short）と、理由ごとの数（足すと short）
export type Todokanai = {
	short: number,
	riyu: { [Riyu]: number },
}

-- 1回の判断の様子から、上限に届かない数を理由に割り振る（割り振る順はヘッダーのとおり）
function KotaiFuka.todokanai(shindan: Shindan): Todokanai
	local cap = math.max(math.floor(shindan.cap), 0)
	local short = math.max(cap - math.floor(shindan.present), 0)
	local riyu: { [Riyu]: number } = {}
	for _, name in KotaiFuka.RIYU do
		riyu[name] = 0
	end
	if short <= 0 then
		return { short = 0, riyu = riyu }
	end
	if shindan.members <= 0 then
		riyu.nashi = short
		return { short = short, riyu = riyu }
	end
	local rest = short
	local function take(amount: number): number
		local used = math.clamp(math.floor(amount), 0, rest)
		rest -= used
		return used
	end
	riyu.heisu = take(cap - shindan.quota)
	riyu.shutsugen = take(shindan.shutsugen)
	riyu.waku = take(shindan.waku)
	riyu.haibun = rest
	return { short = short, riyu = riyu }
end

-- 判断ごとの届かない数を足し合わせた記録
export type TodokanaiKiroku = {
	-- 数えた判断の回数と、上限に届いた回数
	kaisu: number,
	todoita: number,
	-- 届かない数 × 判断の間隔の合計（個体・秒）と、その理由ごとの内訳
	byo: number,
	riyuByo: { [Riyu]: number },
	-- 理由ごとの、一番多い理由だった判断の回数
	omo: { [Riyu]: number },
	-- 一番多かった届かない数
	saidai: number,
}

function KotaiFuka.newTodokanai(): TodokanaiKiroku
	local riyuByo: { [Riyu]: number } = {}
	local omo: { [Riyu]: number } = {}
	for _, name in KotaiFuka.RIYU do
		riyuByo[name] = 0
		omo[name] = 0
	end
	return { kaisu = 0, todoita = 0, byo = 0, riyuByo = riyuByo, omo = omo, saidai = 0 }
end

-- 1回の判断の内訳 todokanai を、判断の間隔 seconds の分として足す
function KotaiFuka.addTodokanai(kiroku: TodokanaiKiroku, todokanai: Todokanai, seconds: number)
	kiroku.kaisu += 1
	if todokanai.short <= 0 then
		kiroku.todoita += 1
		return
	end
	kiroku.byo += todokanai.short * seconds
	kiroku.saidai = math.max(kiroku.saidai, todokanai.short)
	local omo: Riyu? = nil
	local omoKazu = 0
	for _, name in KotaiFuka.RIYU do
		local amount = todokanai.riyu[name] or 0
		kiroku.riyuByo[name] += amount * seconds
		if amount > omoKazu then
			omo, omoKazu = name, amount
		end
	end
	if omo then
		kiroku.omo[omo] += 1
	end
end

-- 出撃メンバー1人の空白の記録
export type Kuhaku = {
	-- 今の空白が始まった時刻（近くに攻撃できる下忍がいれば nil）
	since: number?,
	-- 終わった空白のうち、minimum 秒以上続いたものの長さ
	nagasa: { number },
	-- 終わった空白の秒の合計と、一番長かった秒（どちらも短い空白を含む）
	goukei: number,
	saidai: number,
}

function KotaiFuka.newKuhaku(): Kuhaku
	return { since = nil, nagasa = {}, goukei = 0, saidai = 0 }
end

-- 時刻 now に、近くに攻撃できる敵軍の下忍がいるか（aru）を見て、空白を1回分進める。
-- いなければ空白を始め（続いていれば保つ）、いれば続いていた空白を終える。minimum 秒以上続いた空白を1回に数える
function KotaiFuka.updateKuhaku(kuhaku: Kuhaku, now: number, aru: boolean, minimum: number)
	local since = kuhaku.since
	if aru then
		if since then
			local length = math.max(now - since, 0)
			kuhaku.goukei += length
			kuhaku.saidai = math.max(kuhaku.saidai, length)
			if length >= minimum then
				table.insert(kuhaku.nagasa, length)
			end
			kuhaku.since = nil
		end
	elseif since == nil then
		kuhaku.since = now
	end
end

-- 空白のまとめ
export type KuhakuMatome = {
	-- minimum 秒以上続いた空白の回数と、その平均の秒（無ければ nil）
	kaisu: number,
	heikin: number?,
	-- 一番長い空白の秒と、空白の秒の合計（短い空白と続いている空白を含む）
	saidai: number,
	goukei: number,
	-- 今続いている空白の秒（無ければ nil）
	ima: number?,
	-- minimum 秒以上続いた空白の、長い順の秒（5 件まで）
	nagai: { number },
}

-- 時刻 now までの空白のまとめ。続いている空白も、minimum 秒以上なら1回に数える
function KotaiFuka.kuhakuOf(kuhaku: Kuhaku, now: number, minimum: number): KuhakuMatome
	local list = table.clone(kuhaku.nagasa)
	local goukei = kuhaku.goukei
	local saidai = kuhaku.saidai
	local ima: number? = nil
	local since = kuhaku.since
	if since then
		local length = math.max(now - since, 0)
		ima = length
		goukei += length
		saidai = math.max(saidai, length)
		if length >= minimum then
			table.insert(list, length)
		end
	end
	table.sort(list, function(a, b)
		return a > b
	end)
	local total = 0
	local nagai = {}
	for index, length in list do
		total += length
		if index <= NAGAI then
			table.insert(nagai, length)
		end
	end
	return {
		kaisu = #list,
		heikin = if #list > 0 then total / #list else nil,
		saidai = saidai,
		goukei = goukei,
		ima = ima,
		nagai = nagai,
	}
end

-- 技ごとの判定の記録
export type HanteiWaza = {
	kaisu: number,
	karaburi: number,
	ateta: { number },
	taoshita: { number },
}

-- 1回の技（同じ行動の判定）の合計
export type HanteiIkkai = { waza: string, ateta: number, taoshita: number }

-- プレイヤーの攻撃の判定の記録
export type Hantei = {
	-- 判定の数と、当てた数 0 の判定（空振り）の数
	kaisu: number,
	karaburi: number,
	-- 当てた判定ごとの、当てた数と倒した下忍の数（標本）
	ateta: { number },
	taoshita: { number },
	-- 技ごとの記録
	waza: { [string]: HanteiWaza },
	-- 1回の技を見分ける文字列ごとの合計
	ikkai: { [string]: HanteiIkkai },
}

function KotaiFuka.newHantei(): Hantei
	return { kaisu = 0, karaburi = 0, ateta = {}, taoshita = {}, waza = {}, ikkai = {} }
end

-- 判定1つの結果を足す。key は1回の技を見分ける文字列（プレイヤーと行動を始めた時刻）、waza は技の名前、
-- ateta は当てた数、taoshita は倒した下忍の数
function KotaiFuka.addHantei(hantei: Hantei, key: string, waza: string, ateta: number, taoshita: number)
	local hit = math.max(math.floor(ateta), 0)
	local kill = math.max(math.floor(taoshita), 0)
	hantei.kaisu += 1
	local entry = hantei.waza[waza]
	if not entry then
		entry = { kaisu = 0, karaburi = 0, ateta = {}, taoshita = {} }
		hantei.waza[waza] = entry
	end
	entry.kaisu += 1
	if hit <= 0 then
		hantei.karaburi += 1
		entry.karaburi += 1
	else
		table.insert(hantei.ateta, hit)
		table.insert(hantei.taoshita, kill)
		table.insert(entry.ateta, hit)
		table.insert(entry.taoshita, kill)
	end
	local ikkai = hantei.ikkai[key]
	if not ikkai then
		ikkai = { waza = waza, ateta = 0, taoshita = 0 }
		hantei.ikkai[key] = ikkai
	end
	ikkai.ateta += hit
	ikkai.taoshita += kill
end

-- 技ごとのまとめ。ikkai は1回の技の数、ikkaiTaoshita は1回の技で倒した下忍の数の分布
export type HanteiWazaMatome = {
	kaisu: number,
	karaburi: number,
	ateta: Bunpu,
	taoshita: Bunpu,
	ikkai: number,
	ikkaiTaoshita: Bunpu,
}

-- 判定の記録のまとめ。ateta・taoshita は当てた判定（空振りを除く）の当てた数と倒した数の分布
export type HanteiMatome = {
	kaisu: number,
	karaburi: number,
	ateta: Bunpu,
	taoshita: Bunpu,
	waza: { [string]: HanteiWazaMatome },
}

function KotaiFuka.hanteiOf(hantei: Hantei): HanteiMatome
	local ikkaiOf: { [string]: { number } } = {}
	for _, ikkai in hantei.ikkai do
		local list = ikkaiOf[ikkai.waza]
		if not list then
			list = {}
			ikkaiOf[ikkai.waza] = list
		end
		table.insert(list, ikkai.taoshita)
	end
	local waza: { [string]: HanteiWazaMatome } = {}
	for name, entry in hantei.waza do
		local list = ikkaiOf[name] or {}
		waza[name] = {
			kaisu = entry.kaisu,
			karaburi = entry.karaburi,
			ateta = KotaiFuka.bunpu(entry.ateta),
			taoshita = KotaiFuka.bunpu(entry.taoshita),
			ikkai = #list,
			ikkaiTaoshita = KotaiFuka.bunpu(list),
		}
	end
	return {
		kaisu = hantei.kaisu,
		karaburi = hantei.karaburi,
		ateta = KotaiFuka.bunpu(hantei.ateta),
		taoshita = KotaiFuka.bunpu(hantei.taoshita),
		waza = waza,
	}
end

-- 出撃メンバー1人（point）から、攻撃の届く範囲 kogeki と近く chikaku（どちらも水平の距離。境目は含む）にいる
-- 敵軍の下忍（teki の位置）の数
function KotaiFuka.chikakuOf(point: Point, teki: { Point }, kogeki: number, chikaku: number): (number, number)
	local inKogeki, inChikaku = 0, 0
	for _, position in teki do
		local dx, dz = position.x - point.x, position.z - point.z
		local squared = dx * dx + dz * dz
		if squared <= kogeki * kogeki then
			inKogeki += 1
		end
		if squared <= chikaku * chikaku then
			inChikaku += 1
		end
	end
	return inKogeki, inChikaku
end

-- 数 count を、seconds 秒の間の1分あたりにした値。秒が 0 以下なら nil
function KotaiFuka.maiFun(count: number, seconds: number): number?
	if seconds <= 0 then
		return nil
	end
	return count * 60 / seconds
end

-- 出来事の時刻 times から、幅 haba（秒）の中に入る出来事の数の一番多い数（始まりから haba 未満の時刻を同じ幅に数える）
function KotaiFuka.yama(times: { number }, haba: number): number
	local sorted = table.clone(times)
	table.sort(sorted)
	local best = 0
	local first = 1
	for last = 1, #sorted do
		while first < last and sorted[last] - sorted[first] >= haba do
			first += 1
		end
		best = math.max(best, last - first + 1)
	end
	return best
end

return KotaiFuka
