--!strict
-- 首領戦の記録（#134 の比べる記録）。出撃ごとに、敵軍の首領に当たったプレイヤーの攻撃の数と体力の推移、首領と戦う間に倒れた
-- 敵軍の下忍の個体（巻き添え）、敵軍の本陣の耐久の推移、出撃メンバーごとの本陣の中と外にいた時間と、近くに敵がいる・動いている・
-- 止まって待つ時間、決着を数える。値は Config.luau の Shuryosen 節、出来事を渡すのは HonjinBunriService。
-- Roblox の API は使わない。時刻は呼ぶ側が渡す（os.clock）。記録の時刻は戦闘のフェーズを始めてからの秒
--
-- - 首領と戦う間は、倒れていない出撃メンバーの誰かが、倒れていない首領から Kyori の内にいる間。位置を調べるたびに決め直す
-- - 巻き添えは、首領と戦う間に倒れた敵軍の下忍の個体。本陣の範囲の中で倒れた数（本陣の耐久を減らした数）と、部隊ごとの数も数える
-- - 出撃メンバーの時間は、位置を調べた間隔を、調べた時の様子に振り分ける。本陣の中か外か、近くに敵（TekiKyori の内の敵軍の体）が
--   いれば交戦、いなければ動く速さが IdouSokudo より速いと移動、それ以下は空待ち
-- - 首領の体力と本陣の耐久の推移は、SuiiInterval の区切りごとに最後の値だけを残す（前と同じ値は残さない）
-- - 首領の反応は、初めて出撃メンバーを狙った（向かって動き始めた）秒とそのとき迎え撃ちだったか、初めて型を出した秒、
--   迎え撃ちを始めた回数と迎え撃っていた秒を数える（#134 の比べる設定の2）
-- - 守備の追跡は、敵軍の本陣の守備の下忍の個体が追い始めた・戻り始めた・戻り終えた・戻り終える前に追い直した（往復）回数と、
--   担当の位置から HanareKyori より遠くにいた個体の数の最大と推移を数える（比べる設定の1。A と B でも数える）
-- - 首領のそばの守備は、首領と戦う間に首領から SobaKyori の内にいた守備の下忍の個体の数の最大・平均・推移を数える
-- - 決着した後は数えない。記録は呼ぶ側が次の出撃まで残す

local Config = require("./Config")

export type Params = Config.ShuryosenSection

-- 近くに敵がいる（交戦 Sento）、いなくて動いている（移動 Idou）、いなくて止まっている（空待ち Karamachi）
export type Jotai = "Sento" | "Idou" | "Karamachi"

-- 出撃メンバー1人の、位置を調べた時の様子
export type Sample = {
	name: string,
	-- 敵軍の本陣の範囲の中か
	naka: boolean,
	-- 首領までの水平の距離。首領が倒れたか分からなければ nil
	shuryoKyori: number?,
	-- 一番近い敵軍の体までの水平の距離。いなければ nil
	tekiKyori: number?,
	-- 前に調べた時からの水平の速さ（スタッド/秒）
	speed: number,
}

-- 出撃メンバー1人の時間（秒）
export type Jikan = {
	naka: number,
	soto: number,
	sento: number,
	idou: number,
	karamachi: number,
	-- 首領から Kyori の内にいた時間
	shuryosen: number,
}

-- 推移の1点。t は戦闘のフェーズを始めてからの秒
export type Suii = { t: number, value: number }

export type Gekiha = {
	-- 倒れた敵軍の下忍の個体の数
	zentai: number,
	-- そのうちプレイヤーがとどめを刺した数
	player: number,
	-- そのうち本陣の範囲の中で倒れた数
	honjinNaka: number,
	-- 首領と戦う間に倒れた数（巻き添え）と、そのうち本陣の範囲の中で倒れた数
	makizoe: number,
	makizoeNaka: number,
	-- 部隊 ID ごとの倒れた数と巻き添えの数（部隊に属さない個体は数えない）
	butai: { [string]: number },
	makizoeButai: { [string]: number },
}

export type Kessan = {
	at: number,
	victory: boolean,
	reason: string,
	shuryoHealth: number?,
	taikyu: number?,
}

-- 首領の反応
export type Hanno = {
	-- 初めて出撃メンバーを狙った（向かって動き始めた）秒と、そのとき迎え撃ちだったか
	firstTargetAt: number?,
	firstTargetGeigeki: boolean?,
	-- 狙う相手がいない状態から出撃メンバーを狙った回数
	targetKaisu: number,
	-- 初めて型を出した秒と、出した型の数
	firstKataAt: number?,
	kataKaisu: number,
	-- 迎え撃ちを始めた回数と初めて始めた秒、迎え撃っていた秒の合計、最後に知らされた迎え撃ちの様子
	geigekiKaisu: number,
	geigekiFirstAt: number?,
	geigekiJikan: number,
	geigekiChu: boolean,
}

-- 敵軍の本陣の守備の下忍の個体の追跡
export type Tsuiseki = {
	-- 追い始めた・戻り始めた・担当の位置に戻り終えた・戻り終える前に追い直した（往復）回数（HonjinBunri.TsuisekiHenka）
	oihajime: number,
	modorihajime: number,
	modotta: number,
	oufuku: number,
	-- 担当の位置から HanareKyori より遠くにいた個体の数の、最大と推移
	hanareMax: number,
	hanareSuii: { Suii },
}

-- 首領と戦う間に、首領から SobaKyori の内にいた守備の下忍の個体の数
export type Soba = {
	max: number,
	-- 数 × 秒の合計と、数えた秒（平均を求める）
	sekibun: number,
	jikan: number,
	suii: { Suii },
}

export type Kiroku = {
	-- 戦闘のフェーズを始めた時刻（os.clock）
	startedAt: number,
	shuryoHealth: number?,
	shuryoMax: number?,
	-- 首領に当たったプレイヤーの攻撃の数と、与えたダメージの合計
	hits: number,
	damage: number,
	firstHitAt: number?,
	shuryoDefeatedAt: number?,
	kenko: { Suii },
	taikyu: number?,
	taikyuSuii: { Suii },
	seiatsuAt: number?,
	-- 最後に位置を調べた時に、首領と戦う間だったか
	shuryosenChu: boolean,
	-- 首領と戦う間の合計の秒数と、入った回数
	shuryosenJikan: number,
	shuryosenKaisu: number,
	gekiha: Gekiha,
	jikan: { [string]: Jikan },
	kessan: Kessan?,
	hanno: Hanno,
	tsuiseki: Tsuiseki,
	soba: Soba,
}

local Shuryosen = {}

local function paramsOf(params: Params?): Params
	return params or Config.Shuryosen
end

-- 戦闘のフェーズを始めた時刻 startedAt の記録を作る
function Shuryosen.new(startedAt: number): Kiroku
	return {
		startedAt = startedAt,
		shuryoHealth = nil,
		shuryoMax = nil,
		hits = 0,
		damage = 0,
		firstHitAt = nil,
		shuryoDefeatedAt = nil,
		kenko = {},
		taikyu = nil,
		taikyuSuii = {},
		seiatsuAt = nil,
		shuryosenChu = false,
		shuryosenJikan = 0,
		shuryosenKaisu = 0,
		gekiha = {
			zentai = 0,
			player = 0,
			honjinNaka = 0,
			makizoe = 0,
			makizoeNaka = 0,
			butai = {},
			makizoeButai = {},
		},
		jikan = {},
		kessan = nil,
		hanno = {
			firstTargetAt = nil,
			firstTargetGeigeki = nil,
			targetKaisu = 0,
			firstKataAt = nil,
			kataKaisu = 0,
			geigekiKaisu = 0,
			geigekiFirstAt = nil,
			geigekiJikan = 0,
			geigekiChu = false,
		},
		tsuiseki = { oihajime = 0, modorihajime = 0, modotta = 0, oufuku = 0, hanareMax = 0, hanareSuii = {} },
		soba = { max = 0, sekibun = 0, jikan = 0, suii = {} },
	}
end

local function elapsedOf(kiroku: Kiroku, now: number): number
	return math.max(now - kiroku.startedAt, 0)
end

-- 推移に値を足す。最後の点と同じ区切りなら置き換え、前と同じ値なら足さない
local function pushSuii(list: { Suii }, t: number, value: number, interval: number)
	local last = list[#list]
	if last and interval > 0 and math.floor(last.t / interval) == math.floor(t / interval) then
		local before = list[#list - 1]
		if before and before.value == value then
			table.remove(list)
		else
			last.t = t
			last.value = value
		end
		return
	end
	if last and last.value == value then
		return
	end
	table.insert(list, { t = t, value = value })
end

-- 首領の体力を書く（始めの値と、変わるたび）
function Shuryosen.kenko(kiroku: Kiroku, now: number, health: number, max: number, params: Params?)
	if kiroku.kessan then
		return
	end
	kiroku.shuryoHealth = health
	kiroku.shuryoMax = max
	pushSuii(kiroku.kenko, elapsedOf(kiroku, now), health, paramsOf(params).SuiiInterval)
end

-- 首領に攻撃が当たった。byPlayer はプレイヤーの攻撃か（プレイヤーの攻撃だけ数える）。減らなかった当たり（無敵の間の 0）は数えない
function Shuryosen.hit(kiroku: Kiroku, now: number, amount: number, byPlayer: boolean)
	if kiroku.kessan or not byPlayer or amount <= 0 then
		return
	end
	kiroku.hits += 1
	kiroku.damage += amount
	if kiroku.firstHitAt == nil then
		kiroku.firstHitAt = elapsedOf(kiroku, now)
	end
end

-- 首領が倒れた
function Shuryosen.shuryoDefeated(kiroku: Kiroku, now: number)
	if kiroku.kessan or kiroku.shuryoDefeatedAt then
		return
	end
	kiroku.shuryoDefeatedAt = elapsedOf(kiroku, now)
	kiroku.shuryosenChu = false
end

-- 敵軍の本陣の耐久を書く（始めの値と、変わるたび）。制圧された後は書かない（制圧した軍の耐久になる）
function Shuryosen.taikyu(kiroku: Kiroku, now: number, value: number, params: Params?)
	if kiroku.kessan or kiroku.seiatsuAt then
		return
	end
	kiroku.taikyu = value
	pushSuii(kiroku.taikyuSuii, elapsedOf(kiroku, now), value, paramsOf(params).SuiiInterval)
end

-- 敵軍の本陣が制圧された
function Shuryosen.seiatsu(kiroku: Kiroku, now: number)
	if kiroku.kessan or kiroku.seiatsuAt then
		return
	end
	kiroku.seiatsuAt = elapsedOf(kiroku, now)
end

-- 敵軍の下忍の個体が倒れた。butaiId は属する部隊（無ければ nil）、honjinNaka は倒れた位置が敵軍の本陣の範囲の中か、
-- byPlayer はプレイヤーがとどめを刺したか。首領と戦う間なら巻き添えに数える
function Shuryosen.taoreta(kiroku: Kiroku, butaiId: string?, honjinNaka: boolean, byPlayer: boolean)
	if kiroku.kessan then
		return
	end
	local gekiha = kiroku.gekiha
	gekiha.zentai += 1
	if byPlayer then
		gekiha.player += 1
	end
	if honjinNaka then
		gekiha.honjinNaka += 1
	end
	if butaiId then
		gekiha.butai[butaiId] = (gekiha.butai[butaiId] or 0) + 1
	end
	if kiroku.shuryosenChu then
		gekiha.makizoe += 1
		if honjinNaka then
			gekiha.makizoeNaka += 1
		end
		if butaiId then
			gekiha.makizoeButai[butaiId] = (gekiha.makizoeButai[butaiId] or 0) + 1
		end
	end
end

-- 近くの敵までの距離 tekiKyori（いなければ nil）と動く速さ speed から、交戦・移動・空待ちのどれか
function Shuryosen.jotaiOf(tekiKyori: number?, speed: number, params: Params?): Jotai
	local p = paramsOf(params)
	if tekiKyori and tekiKyori <= p.TekiKyori then
		return "Sento"
	elseif speed > p.IdouSokudo then
		return "Idou"
	end
	return "Karamachi"
end

-- 首領と戦う間か。首領までの距離が Kyori の内
function Shuryosen.isShuryosen(shuryoKyori: number?, params: Params?): boolean
	return shuryoKyori ~= nil and shuryoKyori <= paramsOf(params).Kyori
end

local function jikanOf(kiroku: Kiroku, name: string): Jikan
	local found = kiroku.jikan[name]
	if found then
		return found
	end
	local created: Jikan = { naka = 0, soto = 0, sento = 0, idou = 0, karamachi = 0, shuryosen = 0 }
	kiroku.jikan[name] = created
	return created
end

-- 位置を調べた。dt は前に調べた時からの秒、samples は倒れていない出撃メンバーの様子。首領と戦う間かを決め直し、
-- 時間を振り分ける
function Shuryosen.sample(kiroku: Kiroku, dt: number, samples: { Sample }, params: Params?)
	if kiroku.kessan then
		return
	end
	local p = paramsOf(params)
	local duration = math.max(dt, 0)
	local chu = false
	for _, sample in samples do
		local jikan = jikanOf(kiroku, sample.name)
		if sample.naka then
			jikan.naka += duration
		else
			jikan.soto += duration
		end
		local jotai = Shuryosen.jotaiOf(sample.tekiKyori, sample.speed, p)
		if jotai == "Sento" then
			jikan.sento += duration
		elseif jotai == "Idou" then
			jikan.idou += duration
		else
			jikan.karamachi += duration
		end
		if kiroku.shuryoDefeatedAt == nil and Shuryosen.isShuryosen(sample.shuryoKyori, p) then
			jikan.shuryosen += duration
			chu = true
		end
	end
	if chu then
		kiroku.shuryosenJikan += duration
		if not kiroku.shuryosenChu then
			kiroku.shuryosenKaisu += 1
		end
	end
	kiroku.shuryosenChu = chu
end

-- 首領が狙う相手のいない状態から出撃メンバーを狙った（向かって動き始めた）。geigeki はそのとき迎え撃ちだったか
function Shuryosen.shuryoTarget(kiroku: Kiroku, now: number, geigeki: boolean)
	if kiroku.kessan then
		return
	end
	local hanno = kiroku.hanno
	hanno.targetKaisu += 1
	if hanno.firstTargetAt == nil then
		hanno.firstTargetAt = elapsedOf(kiroku, now)
		hanno.firstTargetGeigeki = geigeki
	end
end

-- 首領が型を出した
function Shuryosen.shuryoKata(kiroku: Kiroku, now: number)
	if kiroku.kessan then
		return
	end
	local hanno = kiroku.hanno
	hanno.kataKaisu += 1
	if hanno.firstKataAt == nil then
		hanno.firstKataAt = elapsedOf(kiroku, now)
	end
end

-- 今の迎え撃ちの様子 chu を知らせる。dt は前に知らせた時からの秒で、前の様子が迎え撃ちならその秒を足す。始めたら回数を足す
function Shuryosen.geigeki(kiroku: Kiroku, now: number, dt: number, chu: boolean)
	if kiroku.kessan then
		return
	end
	local hanno = kiroku.hanno
	if hanno.geigekiChu then
		hanno.geigekiJikan += math.max(dt, 0)
	end
	if chu and not hanno.geigekiChu then
		hanno.geigekiKaisu += 1
		if hanno.geigekiFirstAt == nil then
			hanno.geigekiFirstAt = elapsedOf(kiroku, now)
		end
	end
	hanno.geigekiChu = chu
end

-- 守備の下忍の個体の追跡の様子が変わった（HonjinBunri.TsuisekiHenka）
function Shuryosen.tsuisekiHenka(kiroku: Kiroku, henka: string)
	if kiroku.kessan then
		return
	end
	local tsuiseki = kiroku.tsuiseki
	if henka == "Oihajime" then
		tsuiseki.oihajime += 1
	elseif henka == "Modorihajime" then
		tsuiseki.modorihajime += 1
	elseif henka == "Modotta" then
		tsuiseki.modotta += 1
	elseif henka == "Oufuku" then
		tsuiseki.oufuku += 1
	end
end

-- 守備の下忍の個体の位置を調べた。hanare は担当の位置から HanareKyori より遠くにいた個体の数、soba は首領から SobaKyori の内に
-- いた個体の数（首領が倒れたかいなければ nil）、dt は前に調べた時からの秒。首領のそばの数は首領と戦う間だけ数えるので、
-- 同じ間隔の sample の後に呼ぶ
function Shuryosen.shubiSample(kiroku: Kiroku, now: number, dt: number, hanare: number, soba: number?, params: Params?)
	if kiroku.kessan then
		return
	end
	local interval = paramsOf(params).SuiiInterval
	local t = elapsedOf(kiroku, now)
	local tsuiseki = kiroku.tsuiseki
	tsuiseki.hanareMax = math.max(tsuiseki.hanareMax, hanare)
	pushSuii(tsuiseki.hanareSuii, t, hanare, interval)
	if soba == nil or not kiroku.shuryosenChu then
		return
	end
	local record = kiroku.soba
	local duration = math.max(dt, 0)
	record.max = math.max(record.max, soba)
	record.sekibun += soba * duration
	record.jikan += duration
	pushSuii(record.suii, t, soba, interval)
end

-- 決着した。victory は勝ったか、reason は理由（RemoteSchema の ResultReason）。首領の体力と本陣の耐久は最後に書いた値
function Shuryosen.kessanOf(kiroku: Kiroku, now: number, victory: boolean, reason: string)
	if kiroku.kessan then
		return
	end
	kiroku.kessan = {
		at = elapsedOf(kiroku, now),
		victory = victory,
		reason = reason,
		shuryoHealth = kiroku.shuryoHealth,
		taikyu = kiroku.taikyu,
	}
	kiroku.shuryosenChu = false
end

local function round(value: number?): number?
	if value == nil then
		return nil
	end
	return math.round(value * 10) / 10
end

local function suiiOf(list: { Suii }): { { number } }
	local result = {}
	for _, point in list do
		table.insert(result, { round(point.t) :: number, round(point.value) :: number })
	end
	return result
end

-- 窓口に出す形（端数は小数1桁。推移は [秒, 値] の並び）。now は今の時刻（決着の後は決着の時刻までの秒）
function Shuryosen.describe(kiroku: Kiroku, now: number): { [string]: any }
	local kessan = kiroku.kessan
	local jikan = {}
	for name, value in kiroku.jikan do
		jikan[name] = {
			naka = round(value.naka),
			soto = round(value.soto),
			sento = round(value.sento),
			idou = round(value.idou),
			karamachi = round(value.karamachi),
			shuryosen = round(value.shuryosen),
		}
	end
	return {
		elapsed = round(if kessan then kessan.at else elapsedOf(kiroku, now)),
		kessan = if kessan
			then {
				at = round(kessan.at),
				victory = kessan.victory,
				reason = kessan.reason,
				shuryoHealth = round(kessan.shuryoHealth),
				taikyu = round(kessan.taikyu),
			}
			else nil,
		shuryo = {
			health = round(kiroku.shuryoHealth),
			max = round(kiroku.shuryoMax),
			hits = kiroku.hits,
			damage = round(kiroku.damage),
			firstHitAt = round(kiroku.firstHitAt),
			defeatedAt = round(kiroku.shuryoDefeatedAt),
			kenko = suiiOf(kiroku.kenko),
		},
		honjin = {
			taikyu = round(kiroku.taikyu),
			seiatsuAt = round(kiroku.seiatsuAt),
			suii = suiiOf(kiroku.taikyuSuii),
		},
		shuryosen = { jikan = round(kiroku.shuryosenJikan), kaisu = kiroku.shuryosenKaisu },
		gekiha = {
			zentai = kiroku.gekiha.zentai,
			player = kiroku.gekiha.player,
			honjinNaka = kiroku.gekiha.honjinNaka,
			makizoe = kiroku.gekiha.makizoe,
			makizoeNaka = kiroku.gekiha.makizoeNaka,
			butai = table.clone(kiroku.gekiha.butai),
			makizoeButai = table.clone(kiroku.gekiha.makizoeButai),
		},
		jikan = jikan,
		hanno = {
			firstTargetAt = round(kiroku.hanno.firstTargetAt),
			firstTargetGeigeki = kiroku.hanno.firstTargetGeigeki,
			targetKaisu = kiroku.hanno.targetKaisu,
			firstKataAt = round(kiroku.hanno.firstKataAt),
			kataKaisu = kiroku.hanno.kataKaisu,
			geigekiKaisu = kiroku.hanno.geigekiKaisu,
			geigekiFirstAt = round(kiroku.hanno.geigekiFirstAt),
			geigekiJikan = round(kiroku.hanno.geigekiJikan),
		},
		tsuiseki = {
			oihajime = kiroku.tsuiseki.oihajime,
			modorihajime = kiroku.tsuiseki.modorihajime,
			modotta = kiroku.tsuiseki.modotta,
			oufuku = kiroku.tsuiseki.oufuku,
			hanareMax = kiroku.tsuiseki.hanareMax,
			hanareSuii = suiiOf(kiroku.tsuiseki.hanareSuii),
		},
		soba = {
			max = kiroku.soba.max,
			heikin = if kiroku.soba.jikan > 0 then round(kiroku.soba.sekibun / kiroku.soba.jikan) else nil,
			jikan = round(kiroku.soba.jikan),
			suii = suiiOf(kiroku.soba.suii),
		},
	}
end

return Shuryosen
