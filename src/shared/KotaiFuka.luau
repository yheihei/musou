--!strict
-- 下忍の個体の上限を比べる負荷の記録の数え方（#76 の PM判断 2026-10-21。サーバー全体の上限を 40 → 48 → 60 で比べ、
-- 15:49 の判断で既定を 60 に、2026-10-24 09:38 の判断（本人の指示）で 80 にした。上げた後の負荷と、40・48・60 との比べにも使う）。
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
-- - 時間の内訳（jikan。#76 の PM判断 2026-10-21 11:50）: 数える間隔を、間隔の始めの様子と間隔の間に動いた速さで振り分ける。
--   攻撃の届く範囲（KogekiKyori）に敵軍の下忍がいれば交戦（Sento）、いなくて敵軍の上忍か首領の個体がその内にいれば
--   上忍・首領（Jonin）、どちらもいなくて動く速さが IdouSokudo より速いと移動（Idou）、それ以下は手待ち（Machi。攻撃できる
--   範囲に敵がいない待ち）。分類の名前は補充のテンポの記録（HojuTempo.jotaiOf）と同じ。手待ちは、近く（ChikakuKyori）に
--   下忍がいる（来るのを待つ）と、いないでも分ける
-- - 空白の内訳と再出現: 空白（近くに下忍がいない連続の秒。上の空白と同じ決まり）を、その中の移動・手待ち・上忍と首領の秒に分ける。
--   空白の始まりは、出撃メンバーが近くの下忍を倒してから GekihaGo 秒の内なら撃破の後（Gekiha）、ほかは Sonota（離れた・敵が
--   去った・記録の頭）。撃破の後の空白の長さ（次に近くに下忍が来るまで）を増援の再出現の時間として数え、記録の終わりで続いている
--   ものは打ち切り（uchikiri）として別に数える
-- - 上限の滞在: 出し入れの判断で上限に届いた回数と、続けて届いていた一番長い回数（届かない数の記録に足す）。上限は判断の
--   ときの今の上限（Shindan の cap）
-- - 需要の山（juyo）: 判断ごとの需要がしきい値以上だった回数と、続いた場面の数、需要の最大。需要が BamenJuyo を超えた場面
--   （続いた判断のまとまり）の始まりと終わり、その間の需要と出ている個体の数の最大、需要が一番多かった判断のまとまりの数と場所。
--   BamenJuyo は旧既定の上限 40（10/21 の記録と比べる値）で、超えても今の上限に届いたことにはならない
-- - クライアントの同時記録（KotaiFukaController）: 描画のフレーム時間と、描画しているか（byogaOf）、入力の反応（hannou。
--   待機から送った行動が始まった知らせが届くまで）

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

-- 基準の値 kijun（旧既定の 40 体の p95 など）と比べて、今の値 ima が rate（0.2 なら 20%）以上悪い（大きい）か。どちらかが無ければ false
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
	-- 今続けて上限に届いている判断の回数と、続けて届いていた一番多い回数（上限の滞在）
	renzoku: number,
	renzokuSaidai: number,
}

function KotaiFuka.newTodokanai(): TodokanaiKiroku
	local riyuByo: { [Riyu]: number } = {}
	local omo: { [Riyu]: number } = {}
	for _, name in KotaiFuka.RIYU do
		riyuByo[name] = 0
		omo[name] = 0
	end
	return {
		kaisu = 0,
		todoita = 0,
		byo = 0,
		riyuByo = riyuByo,
		omo = omo,
		saidai = 0,
		renzoku = 0,
		renzokuSaidai = 0,
	}
end

-- 1回の判断の内訳 todokanai を、判断の間隔 seconds の分として足す
function KotaiFuka.addTodokanai(kiroku: TodokanaiKiroku, todokanai: Todokanai, seconds: number)
	kiroku.kaisu += 1
	if todokanai.short <= 0 then
		kiroku.todoita += 1
		kiroku.renzoku += 1
		kiroku.renzokuSaidai = math.max(kiroku.renzokuSaidai, kiroku.renzoku)
		return
	end
	kiroku.renzoku = 0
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

-- 時間の振り分け（名前と意味は HojuTempo.Jotai と同じ。距離はこの記録の KogekiKyori）
export type Jotai = "Sento" | "Jonin" | "Idou" | "Machi"

-- 攻撃の届く範囲の下忍の数 kogeki・上忍か首領の個体がその内にいるか jonin・動く速さ speed（スタッド/秒）から、時間の振り分け
function KotaiFuka.jotaiOf(kogeki: number, jonin: boolean, speed: number, idouSokudo: number): Jotai
	if kogeki > 0 then
		return "Sento"
	elseif jonin then
		return "Jonin"
	elseif speed > idouSokudo then
		return "Idou"
	end
	return "Machi"
end

-- 空白の始まりの種類。Gekiha は撃破の後、Sonota はそれ以外（離れた・敵が去った・記録の頭）
export type KuhakuShurui = "Gekiha" | "Sonota"

-- 空白の中の秒の内訳（交戦は空白の中では起きない。攻撃の届く範囲は近くより狭いので）
export type Uchiwake = { idou: number, machi: number, jonin: number }

-- 出撃メンバー1人の、数えた時の様子
export type Yosu = {
	t: number,
	x: number,
	z: number,
	-- 攻撃の届く範囲と近くの敵軍の下忍の数、攻撃の届く範囲に敵軍の上忍か首領の個体がいるか
	kogeki: number,
	chikaku: number,
	jonin: boolean,
}

-- 続いている空白と、終わった空白
export type KuhakuNaka = { since: number, shurui: KuhakuShurui, uchiwake: Uchiwake }
export type KuhakuOwatta = { byo: number, shurui: KuhakuShurui, uchiwake: Uchiwake }

-- 出撃メンバー1人の時間の内訳の記録
export type Jikan = {
	-- 前に数えた様子（倒れて数えなかった後は nil にして、その間は数えない）
	mae: Yosu?,
	-- 振り分けた秒。手待ちは近くに下忍がいた（machiChikaku）といなかった（machiNashi）で分ける
	sento: number,
	jonin: number,
	idou: number,
	machiChikaku: number,
	machiNashi: number,
	naka: KuhakuNaka?,
	owatta: { KuhakuOwatta },
}

function KotaiFuka.newJikan(): Jikan
	return { mae = nil, sento = 0, jonin = 0, idou = 0, machiChikaku = 0, machiNashi = 0, naka = nil, owatta = {} }
end

-- 時刻 yosu.t の様子で、時間の内訳と空白を1回分進める。前の様子からの間隔を、前の様子（攻撃の届く範囲・上忍と首領・近く）と
-- 間隔の間に動いた速さで振り分ける（空白の中の内訳の合計が空白の長さになるように、間隔の始めの様子で数える）。
-- gekihaAt は出撃メンバーがこのメンバーの近くの下忍を最後に倒した時刻（無ければ nil）。空白の始まりから gekihaGo 秒の内なら
-- 撃破の後の空白にする
function KotaiFuka.susumeJikan(jikan: Jikan, yosu: Yosu, gekihaAt: number?, idouSokudo: number, gekihaGo: number)
	local mae = jikan.mae
	if mae then
		local dt = yosu.t - mae.t
		if dt > 0 then
			local dx, dz = yosu.x - mae.x, yosu.z - mae.z
			local jotai = KotaiFuka.jotaiOf(mae.kogeki, mae.jonin, math.sqrt(dx * dx + dz * dz) / dt, idouSokudo)
			if jotai == "Sento" then
				jikan.sento += dt
			elseif jotai == "Jonin" then
				jikan.jonin += dt
			elseif jotai == "Idou" then
				jikan.idou += dt
			elseif mae.chikaku > 0 then
				jikan.machiChikaku += dt
			else
				jikan.machiNashi += dt
			end
			local naka = jikan.naka
			if naka then
				if jotai == "Idou" then
					naka.uchiwake.idou += dt
				elseif jotai == "Jonin" then
					naka.uchiwake.jonin += dt
				elseif jotai == "Machi" then
					naka.uchiwake.machi += dt
				end
			end
		end
	end
	local naka = jikan.naka
	if yosu.chikaku > 0 then
		if naka then
			table.insert(
				jikan.owatta,
				{ byo = math.max(yosu.t - naka.since, 0), shurui = naka.shurui, uchiwake = naka.uchiwake }
			)
			jikan.naka = nil
		end
	elseif naka == nil then
		local gekiha = gekihaAt ~= nil and yosu.t >= gekihaAt and yosu.t - gekihaAt <= gekihaGo
		jikan.naka = {
			since = yosu.t,
			shurui = if gekiha then "Gekiha" else "Sonota",
			uchiwake = { idou = 0, machi = 0, jonin = 0 },
		}
	end
	jikan.mae = yosu
end

-- 出撃メンバーが倒れて数えなかった（区画の外・倒れた）ときに呼ぶ。次に数えるまでの間は内訳に入れない（空白は続ける）
function KotaiFuka.yasumuJikan(jikan: Jikan)
	jikan.mae = nil
end

-- 空白1つのまとめ（秒と種類と内訳）
export type KuhakuIchi = { byo: number, shurui: KuhakuShurui, idou: number, machi: number, jonin: number }

-- 時間の内訳のまとめ
export type JikanMatome = {
	-- 振り分けた秒の合計と内訳（machi は machiChikaku と machiNashi の合計）
	byo: number,
	sento: number,
	jonin: number,
	idou: number,
	machi: number,
	machiChikaku: number,
	machiNashi: number,
	-- minimum 秒以上の空白（続いているものも入れる）の回数と、その中の秒の内訳の合計、種類ごとの回数と秒の合計
	kuhaku: {
		kaisu: number,
		idou: number,
		machi: number,
		jonin: number,
		shurui: { [KuhakuShurui]: { kaisu: number, goukei: number } },
	},
	-- 今続いている空白（短くても。無ければ nil）
	ima: KuhakuIchi?,
	-- minimum 秒以上の空白の、長い順（5 件まで）
	nagai: { KuhakuIchi },
	-- 撃破の後の終わった空白の長さ（短いものも入れる）と、その中の秒の内訳の合計。打ち切りは続いている撃破の後の空白
	saishutsugen: { number },
	saishutsugenUchiwake: Uchiwake,
	uchikiri: { number },
	-- 撃破の後でない終わった空白の長さ（短いものも入れる）
	sonota: { number },
}

local function ichiOf(byo: number, shurui: KuhakuShurui, uchiwake: Uchiwake): KuhakuIchi
	return { byo = byo, shurui = shurui, idou = uchiwake.idou, machi = uchiwake.machi, jonin = uchiwake.jonin }
end

-- 時刻 now までの時間の内訳のまとめ。続いている空白の長さは now まで、内訳は最後に数えたときまで
function KotaiFuka.jikanOf(jikan: Jikan, now: number, minimum: number): JikanMatome
	local shurui: { [KuhakuShurui]: { kaisu: number, goukei: number } } = {
		Gekiha = { kaisu = 0, goukei = 0 },
		Sonota = { kaisu = 0, goukei = 0 },
	}
	local kuhaku = { kaisu = 0, idou = 0, machi = 0, jonin = 0, shurui = shurui }
	local list: { KuhakuIchi } = {}
	local saishutsugen, uchikiri, sonota = {}, {}, {}
	local saishutsugenUchiwake: Uchiwake = { idou = 0, machi = 0, jonin = 0 }
	local function count(ichi: KuhakuIchi)
		if ichi.byo < minimum then
			return
		end
		kuhaku.kaisu += 1
		kuhaku.idou += ichi.idou
		kuhaku.machi += ichi.machi
		kuhaku.jonin += ichi.jonin
		shurui[ichi.shurui].kaisu += 1
		shurui[ichi.shurui].goukei += ichi.byo
		table.insert(list, ichi)
	end
	for _, owatta in jikan.owatta do
		count(ichiOf(owatta.byo, owatta.shurui, owatta.uchiwake))
		if owatta.shurui == "Gekiha" then
			table.insert(saishutsugen, owatta.byo)
			saishutsugenUchiwake.idou += owatta.uchiwake.idou
			saishutsugenUchiwake.machi += owatta.uchiwake.machi
			saishutsugenUchiwake.jonin += owatta.uchiwake.jonin
		else
			table.insert(sonota, owatta.byo)
		end
	end
	local ima: KuhakuIchi? = nil
	local naka = jikan.naka
	if naka then
		local current = ichiOf(math.max(now - naka.since, 0), naka.shurui, naka.uchiwake)
		ima = current
		count(current)
		if naka.shurui == "Gekiha" then
			table.insert(uchikiri, current.byo)
		end
	end
	table.sort(list, function(a, b)
		return a.byo > b.byo
	end)
	local nagai = {}
	for index = 1, math.min(#list, NAGAI) do
		table.insert(nagai, list[index])
	end
	local machi = jikan.machiChikaku + jikan.machiNashi
	return {
		byo = jikan.sento + jikan.jonin + jikan.idou + machi,
		sento = jikan.sento,
		jonin = jikan.jonin,
		idou = jikan.idou,
		machi = machi,
		machiChikaku = jikan.machiChikaku,
		machiNashi = jikan.machiNashi,
		kuhaku = kuhaku,
		ima = ima,
		nagai = nagai,
		saishutsugen = saishutsugen,
		saishutsugenUchiwake = saishutsugenUchiwake,
		uchikiri = uchikiri,
		sonota = sonota,
	}
end

-- 拠点の場所（一番近い拠点を探す用）
export type KyotenIchi = { id: string, name: string, gun: string, x: number, z: number }

-- point に一番近い拠点と、その水平の距離。拠点が無ければ nil
function KotaiFuka.chikaiKyoten(point: Point, kyoten: { KyotenIchi }): (KyotenIchi?, number?)
	local best: KyotenIchi? = nil
	local bestSquared = math.huge
	for _, entry in kyoten do
		local dx, dz = entry.x - point.x, entry.z - point.z
		local squared = dx * dx + dz * dz
		if squared < bestSquared then
			best, bestSquared = entry, squared
		end
	end
	return best, if best then math.sqrt(bestSquared) else nil
end

-- 需要が BamenJuyo を超えた場面。秒は記録を始めてからの秒、owari は需要が超えなくなった判断の秒（続いていれば nil）
export type JuyoBamen = {
	hajime: number,
	owari: number?,
	-- 場面の間の需要と出ている個体の数（両軍）の最大
	juyo: number,
	present: number,
	-- 需要が一番多かった判断のまとまりの数と、そのときの場所（basho で受け取った値）
	groups: number,
	basho: any?,
}

-- 需要の山の記録
export type Juyo = {
	-- しきい値と、需要がしきい値以上だった判断の回数・続いた場面の数（並びはしきい値と同じ）
	shikii: { number },
	kaisu: { number },
	bamenKazu: { number },
	-- 前の判断で、需要がしきい値以上だったか
	ue: { boolean },
	saidai: number,
	-- BamenJuyo を超えた場面（listMax 件まで。超えた分は hoka に数える）
	bamen: { JuyoBamen },
	hoka: number,
	-- 今の判断が場面の中か（naka）と、一覧に入れた今の場面（一覧の上限を超えた場面なら nil）
	naka: boolean,
	ima: JuyoBamen?,
}

function KotaiFuka.newJuyo(shikii: { number }): Juyo
	local kaisu, bamenKazu, ue = {}, {}, {}
	for index in shikii do
		kaisu[index] = 0
		bamenKazu[index] = 0
		ue[index] = false
	end
	return {
		shikii = table.clone(shikii),
		kaisu = kaisu,
		bamenKazu = bamenKazu,
		ue = ue,
		saidai = 0,
		bamen = {},
		hoka = 0,
		naka = false,
		ima = nil,
	}
end

-- 記録を始めてから t 秒の判断の様子 shindan を足す。需要が bamenJuyo を超えた判断の続きを1つの場面にし、listMax 件まで残す。
-- basho は場面の中で需要が一番多くなった判断で呼び、返した値（出撃メンバーの位置と一番近い拠点など）を場面に残す
function KotaiFuka.addJuyo(
	juyo: Juyo,
	t: number,
	shindan: Shindan,
	bamenJuyo: number,
	listMax: number,
	basho: (() -> any)?
)
	local demand = shindan.demand
	juyo.saidai = math.max(juyo.saidai, demand)
	for index, shikii in juyo.shikii do
		local ue = demand >= shikii
		if ue then
			juyo.kaisu[index] += 1
			if not juyo.ue[index] then
				juyo.bamenKazu[index] += 1
			end
		end
		juyo.ue[index] = ue
	end
	if demand <= bamenJuyo then
		if juyo.naka then
			local ima = juyo.ima
			if ima then
				ima.owari = t
			end
			juyo.naka = false
			juyo.ima = nil
		end
		return
	end
	if not juyo.naka then
		juyo.naka = true
		if #juyo.bamen < listMax then
			local bamen: JuyoBamen = { hajime = t, owari = nil, juyo = 0, present = 0, groups = 0, basho = nil }
			table.insert(juyo.bamen, bamen)
			juyo.ima = bamen
		else
			juyo.hoka += 1
			juyo.ima = nil
		end
	end
	local ima = juyo.ima
	if not ima then
		return
	end
	ima.present = math.max(ima.present, shindan.present)
	if demand > ima.juyo then
		ima.juyo = demand
		ima.groups = shindan.groups
		ima.basho = if basho then basho() else nil
	end
end

-- 描画の様子。Zenmen は前面で描画している、Saishoka は窓が最小化（ViewportSize が 1×1）、Haimen は描画が止まっている
-- （RenderStepped が 0 回。背面）、Kanbiki は描画を間引いている（RenderStepped が Heartbeat の kanbikiWariai 未満。Studio の窓が
-- 前面でないと描画を 15 fps に落とす）
export type Byoga = "Zenmen" | "Saishoka" | "Haimen" | "Kanbiki"

-- RenderStepped と Heartbeat の回数と、ViewportSize が 1×1 以下だった標本の数から、描画の様子
function KotaiFuka.byogaOf(render: number, heartbeat: number, saishoka: number, kanbikiWariai: number): Byoga
	if saishoka > 0 then
		return "Saishoka"
	elseif render <= 0 then
		return "Haimen"
	elseif heartbeat > 0 and render < heartbeat * kanbikiWariai then
		return "Kanbiki"
	end
	return "Zenmen"
end

-- 入力の反応の記録。待機（キャラクターの Attribute の Action が無い）の間に、前の送信から kankaku 秒以上空けて送った行動を
-- 測る対象にし、次に行動が始まった知らせ（ActionStartedAt の変化で Action がある）が届くまでの秒を数える。
-- 押しっぱなしで送り直した分は前の送信から空いていないので測らない（止まった状態から1回送る測り方と同じ意味）
export type Hannou = {
	-- 送った数と、測る対象にした数
	soshin: number,
	taisho: number,
	-- 前に送った時刻と、始まりを待っている送信の時刻
	mae: number?,
	machi: number?,
	-- 始まりが届くまでのミリ秒（標本）と、saidai 秒の内に届かなかった数
	ms: { number },
	nashi: number,
}

function KotaiFuka.newHannou(): Hannou
	return { soshin = 0, taisho = 0, mae = nil, machi = nil, ms = {}, nashi = 0 }
end

-- 時刻 now に行動を送った。taiki は送ったときに待機だったか。saidai 秒を過ぎて始まりを待っている送信は、届かなかったに数える
function KotaiFuka.soshin(hannou: Hannou, now: number, taiki: boolean, kankaku: number, saidai: number)
	hannou.soshin += 1
	local machi = hannou.machi
	if machi and now - machi > saidai then
		hannou.nashi += 1
		hannou.machi = nil
		machi = nil
	end
	local mae = hannou.mae
	local aita = mae == nil or now - mae >= kankaku
	hannou.mae = now
	if machi == nil and taiki and aita then
		hannou.taisho += 1
		hannou.machi = now
	end
end

-- 時刻 now に行動が始まった知らせが届いた。始まりを待っている送信があれば組にする（saidai 秒を過ぎていれば届かなかったに数える）
function KotaiFuka.hajimari(hannou: Hannou, now: number, saidai: number)
	local machi = hannou.machi
	if machi == nil then
		return
	end
	hannou.machi = nil
	local byo = now - machi
	if byo <= saidai then
		table.insert(hannou.ms, byo * 1000)
	else
		hannou.nashi += 1
	end
end

-- 入力の反応のまとめ。kumi は組にできた数、machi は時刻 now に始まりを待っている送信の数（0 か 1）
export type HannouMatome = { soshin: number, taisho: number, kumi: number, nashi: number, machi: number, ms: Bunpu }

function KotaiFuka.hannouOf(hannou: Hannou, now: number, saidai: number): HannouMatome
	local nashi, machi = hannou.nashi, 0
	local pending = hannou.machi
	if pending then
		if now - pending > saidai then
			nashi += 1
		else
			machi = 1
		end
	end
	return {
		soshin = hannou.soshin,
		taisho = hannou.taisho,
		kumi = #hannou.ms,
		nashi = nashi,
		machi = machi,
		ms = KotaiFuka.bunpu(hannou.ms),
	}
end

return KotaiFuka
