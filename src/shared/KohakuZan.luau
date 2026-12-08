--!strict
-- 狐白の通常 3 段と抜き打ちの斬撃の見た目の計算（#431。本人の依頼 2026-12-08「エフェクトない場合はなんらか術っぽいエフェクトが
-- 出るようにしといて」を、岩爺 #429 と同じ作りの狐白へ広げた）。型の判定の形（Config.luau の Kata 節の Hits の Shape）と
-- 型の Enshutsu から、刀の通り道の弧・地面の裂け目・抜き打ちの溜めの進みを決める。描くのはクライアントの描き手
-- （KataEgaku/Kohaku.luau）。判定には関わらない（サーバーは読まない）。Roblox の API は使わない。
--
-- - 位置は、体の向きを前とした足もとからの位置（mae = 前、migi = 右、takasa = 足もとからの高さ）
-- - 弧は、刀の通る順に並べた点の折れ線。点と点の間に、振る面に垂直に立てた帯（tatsu の向き。乱舞の斬撃の弧と同じ、
--   外は淡く幅広・内は明るく細い 2 枚）を置く。帯は両端を細らせる（hosoriOf）
-- - どの弧も判定の形の中に収める（帯の高さ・厚み・重ねの分を含む。KohakuZan.spec.luau が判定の形 HitShape で確かめる）。
--   先は判定の縁の近くまで届かせる（見た目が届く所と当たる所をそろえる）
-- - 袈裟（KohakuKesa）は右上から左下、横薙ぎ（KohakuNagi）は左から右へ水平、真っ向（KohakuOroshi）は頭の上から前の地面へ
--   （帯は横に立てる。正面から見て縦の一筋）。斬り下ろした先から、判定の箱の先まで地面の細い裂け目が走る
-- - 抜き打ち（KohakuIai）は、判定の扇の縁の内側を左から右へ走る水平の弧。予備動作の間、同じ弧の所に細い線（刃筋）が
--   左の端から伸びて扇の向きと広さを見せ（予備動作の SEN_TODOKU の割合までに右の端へ届く）、鞘口の光が溜まる（tameOf）
-- - 秒は持たない。溜めは予備動作に対する割合、弧の走る速さと残る長さは型の Enshutsu の Nobi・Nokori

local Config = require("./Config")

local KohakuZan = {}

export type Def = Config.KataEnshutsuDef

-- 種類（型の Enshutsu の Kind）
KohakuZan.KESA = "KohakuKesa"
KohakuZan.NAGI = "KohakuNagi"
KohakuZan.OROSHI = "KohakuOroshi"
KohakuZan.IAI = "KohakuIai"

export type Ten = { mae: number, migi: number, takasa: number }

-- 帯の寸法。sotoTakasa・uchiTakasa は外と内の帯の高さ（tatsu の向きの長さ。真ん中のいちばん太い所）、sotoAtsusa・uchiAtsusa は
-- 帯の厚み（内の帯を少し厚くして、外の帯の面から芯を出す）
export type Obi = { sotoTakasa: number, uchiTakasa: number, sotoAtsusa: number, uchiAtsusa: number }

-- 弧。ten は刀の通る順の点（節の数 + 1 個）、tatsu は帯の立つ向き（単位の向き）
export type Ko = { ten: { Ten }, tatsu: Ten, obi: Obi }

-- 弧の節の数（型の Enshutsu の Kazu）の下限と上限
local FUSHI_MIN = 4
local FUSHI_MAX = 14
-- 隣の帯と重ねる長さ（折れ目のすき間を埋める）
KohakuZan.KASANE = 0.12

-- 箱の弧（袈裟・横薙ぎ）: 弧の開き（片側。ラジアン）、両端の前への距離、判定の箱の先と横の端から内へ空ける幅
local HAKO_HIRAKI = math.rad(80)
local HAKO_MOTO = 1.6
local HAKO_SAKI_YOHAKU = 0.5
local HAKO_YOKO_YOHAKU = 0.8
-- 袈裟: 弧の真ん中の高さと、両端の上下の幅（始めが上）。横薙ぎ: 弧の高さ（周りを囲む下忍の頭より上）
local KESA_TAKASA = 4.7
local KESA_AGARI = 1.3
local NAGI_TAKASA = 4.3
local HAKO_OBI: Obi = { sotoTakasa = 2.2, uchiTakasa = 0.8, sotoAtsusa = 0.34, uchiAtsusa = 0.4 }

-- 真っ向: 斬り下ろした先（判定の箱の長さに対する割合）、弧の中心の前への距離（斬り下ろした先に対する割合）、
-- 頭の上の高さと斬り下ろした先の高さ、振り始めの角度（頭の真上より後ろ。ラジアン）
local OROSHI_CHAKUCHI = 0.5
local OROSHI_CHUSHIN = 0.35
local OROSHI_UE = 6.8
local OROSHI_SHITA = 0.5
local OROSHI_HAJIME = math.rad(-15)
local OROSHI_OBI: Obi = { sotoTakasa = 1.3, uchiTakasa = 0.45, sotoAtsusa = 0.34, uchiAtsusa = 0.4 }
-- 裂け目: 節の数、判定の箱の先から内へ空ける幅、横へ折れる幅、根元と先の太さ
local SAKEME_FUSHI = 4
local SAKEME_SAKI_YOHAKU = 0.5
local SAKEME_YURE = 0.4
KohakuZan.SAKEME_MOTO = 0.36
KohakuZan.SAKEME_SAKI = 0.14

-- 抜き打ち: 判定の扇の縁から内へ空ける幅と、扇の両端から内へ空ける角度（度）、弧の高さ
local IAI_FUCHI_YOHAKU = 0.5
local IAI_HASHI_YOHAKU = 4
local IAI_TAKASA = 4.3
local IAI_OBI: Obi = { sotoTakasa = 2.4, uchiTakasa = 0.8, sotoAtsusa = 0.36, uchiAtsusa = 0.42 }
-- 溜め: 刃筋の細い線が右の端へ届く、予備動作に対する割合。鞘口の光が閃き始める、予備動作に対する割合
local SEN_TODOKU = 0.6
local HIRAMEKI_HAJIME = 0.82

-- 弧が端から端へ走りきるのは、Nobi の何倍の秒か（乱舞の斬撃の弧と同じ。走りきってから少し止まって見える）
local HASHIRU = 0.8
-- 裂け目が走り始めるのは、Nobi の何倍の秒からか（刀が地面へ届いてから）
local SAKEME_HAJIME = 0.5

local function lerp(a: number, b: number, u: number): number
	return a + (b - a) * u
end

-- 弧の節の数
function KohakuZan.fushiOf(kazu: number): number
	return math.clamp(math.floor(kazu), FUSHI_MIN, FUSHI_MAX)
end

-- 帯の細り（0〜1）。u は弧の端から端への割合（0〜1）。両端が 0、真ん中が 1（刃の通った跡の形）
function KohakuZan.hosoriOf(u: number): number
	return math.sin(math.pi * math.clamp(u, 0, 1))
end

-- 箱の中の横の弧。hajimeMigi は始めの側（1 = 右、-1 = 左）、agari は始めの端の高さに足す幅（終わりの端からは引く）
local function hakoNoKo(shape: Config.ShapeDef, fushi: number, hajimeMigi: number, takasa: number, agari: number): Ko?
	local range, width = shape.Range, shape.Width
	if not range or not width then
		return nil
	end
	local saki = math.max(range - HAKO_SAKI_YOHAKU, HAKO_MOTO)
	local yoko = math.max(width / 2 - HAKO_YOKO_YOHAKU, 0)
	local hashi = math.cos(HAKO_HIRAKI)
	local ten: { Ten } = {}
	for index = 0, fushi do
		local kakudo = lerp(-HAKO_HIRAKI, HAKO_HIRAKI, index / fushi)
		-- 始めの端が 1、終わりの端が -1
		local s = -math.sin(kakudo) / math.sin(HAKO_HIRAKI)
		ten[index + 1] = {
			mae = lerp(HAKO_MOTO, saki, (math.cos(kakudo) - hashi) / (1 - hashi)),
			migi = hajimeMigi * yoko * s,
			takasa = takasa + agari * s,
		}
	end
	-- 振る面（前の向きと、始めの端から終わりの端への向きが張る面）に垂直な向き。上を向く側を取る
	local nagasa = math.sqrt(agari * agari + yoko * yoko)
	local tatsu: Ten = if nagasa > 1e-6
		then { mae = 0, migi = -hajimeMigi * agari / nagasa, takasa = yoko / nagasa }
		else { mae = 0, migi = 0, takasa = 1 }
	return { ten = ten, tatsu = tatsu, obi = HAKO_OBI }
end

-- 真っ向の弧。頭の上（少し後ろ）から、前の地面（斬り下ろした先）へ。帯は横に立てる
local function oroshiNoKo(shape: Config.ShapeDef, fushi: number): Ko?
	local range = shape.Range
	if not range then
		return nil
	end
	local chakuchi = range * OROSHI_CHAKUCHI
	local chushin = chakuchi * OROSHI_CHUSHIN
	local ten: { Ten } = {}
	for index = 0, fushi do
		local kakudo = lerp(OROSHI_HAJIME, math.pi / 2, index / fushi)
		ten[index + 1] = {
			mae = chushin + (chakuchi - chushin) * math.sin(kakudo),
			migi = 0,
			takasa = OROSHI_SHITA + (OROSHI_UE - OROSHI_SHITA) * math.cos(kakudo),
		}
	end
	return { ten = ten, tatsu = { mae = 0, migi = 1, takasa = 0 }, obi = OROSHI_OBI }
end

-- 抜き打ちの弧。判定の扇の縁の内側を、左の端から右の端へ
local function iaiNoKo(shape: Config.ShapeDef, fushi: number): Ko?
	local radius, angle = shape.Radius, shape.Angle
	if not radius or not angle then
		return nil
	end
	local hankei = math.max(radius - IAI_FUCHI_YOHAKU, 0.5)
	local hiraki = math.rad(math.clamp(angle / 2 - IAI_HASHI_YOHAKU, 1, 176))
	local ten: { Ten } = {}
	for index = 0, fushi do
		local kakudo = lerp(-hiraki, hiraki, index / fushi)
		ten[index + 1] = { mae = hankei * math.cos(kakudo), migi = hankei * math.sin(kakudo), takasa = IAI_TAKASA }
	end
	return { ten = ten, tatsu = { mae = 0, migi = 0, takasa = 1 }, obi = IAI_OBI }
end

-- 種類 kind の斬撃の弧。shape は型の判定の形、kazu は型の Enshutsu の Kazu（弧の節の数）。ほかの種類と、形の合わない
-- 判定（箱でない袈裟など）は nil
function KohakuZan.koOf(kind: string, shape: Config.ShapeDef, kazu: number): Ko?
	local fushi = KohakuZan.fushiOf(kazu)
	if kind == KohakuZan.KESA then
		return hakoNoKo(shape, fushi, 1, KESA_TAKASA, KESA_AGARI)
	elseif kind == KohakuZan.NAGI then
		return hakoNoKo(shape, fushi, -1, NAGI_TAKASA, 0)
	elseif kind == KohakuZan.OROSHI then
		return oroshiNoKo(shape, fushi)
	elseif kind == KohakuZan.IAI then
		return iaiNoKo(shape, fushi)
	end
	return nil
end

-- 真っ向の地面の裂け目。斬り下ろした先（弧 ko の終わり）から、判定の箱の先の手前まで前へ走る折れ線（takasa は 0。
-- 描き手が地面から少し浮かせる）。根元と先は折らない（先が箱の横へ出ない）
function KohakuZan.sakemeOf(shape: Config.ShapeDef, ko: Ko): { Ten }
	local moto = ko.ten[#ko.ten]
	local range = shape.Range or moto.mae
	local saki = math.max(range - SAKEME_SAKI_YOHAKU, moto.mae)
	local ten: { Ten } = {}
	for index = 0, SAKEME_FUSHI do
		local yoko = if index == 0 or index == SAKEME_FUSHI then 0 else SAKEME_YURE * (if index % 2 == 1 then 1 else -1)
		ten[index + 1] = { mae = lerp(moto.mae, saki, index / SAKEME_FUSHI), migi = moto.migi + yoko, takasa = 0 }
	end
	return ten
end

-- 描き手が 1 つの型で作る部品（dogu.buhin）の数。帯 2 枚 × 節の数に、火花を散らす元 1 つと、真っ向は裂け目の節、
-- 抜き打ちは鞘口の光の玉 2 つを足す（描き手 KataEgaku/Kohaku.luau を変えたら合わせる。Studio の実測は workspace.KataOmosa）
function KohakuZan.buhinKazuOf(kind: string, kazu: number): number
	local kazoe = KohakuZan.fushiOf(kazu) * 2 + 1
	if kind == KohakuZan.OROSHI then
		kazoe += SAKEME_FUSHI
	elseif kind == KohakuZan.IAI then
		kazoe += 2
	end
	return kazoe
end

-- 当たりから t 秒の、弧の見えている範囲（0〜1。始めの端から）。Nobi の HASHIRU 倍の秒で端まで走りきる
function KohakuZan.miseruOf(def: Def, t: number): number
	return math.clamp(t / (def.Nobi * HASHIRU), 0, 1)
end

-- 当たりから t 秒の、弧の濃さ（Nobi までは 1、その後 Nokori 秒で 0 へ）。当たりの前と消えた後は 0
function KohakuZan.kosaOf(def: Def, t: number): number
	if t < 0 or t > def.Nobi + def.Nokori then
		return 0
	end
	return if t <= def.Nobi then 1 else math.clamp(1 - (t - def.Nobi) / def.Nokori, 0, 1)
end

-- 当たりから t 秒の、裂け目の見えている範囲（0〜1。根元から）。刀が地面へ届いてから走り始め、Nobi 秒で先まで届く
function KohakuZan.sakemeSusumiOf(def: Def, t: number): number
	local hajime = def.Nobi * SAKEME_HAJIME
	local a = math.clamp((t - hajime) / (def.Nobi - hajime), 0, 1)
	return 1 - (1 - a) ^ 2
end

-- 抜き打ちの溜め。sen は刃筋の細い線の見えている範囲（0〜1。左の端から。予備動作の SEN_TODOKU までに右の端へ届き、
-- 当たりまでそのまま）、hikari は鞘口の光の大きさ（0〜1。予備動作の終わりに 1）、hirameki は抜く直前の閃き（0〜1）
export type Tame = { sen: number, hikari: number, hirameki: number }

-- 予備動作 yobi 秒の型の、出し始めてから t 秒の溜め
function KohakuZan.tameOf(yobi: number, t: number): Tame
	local a = if yobi > 0 then math.clamp(t / yobi, 0, 1) else 1
	local todoku = math.clamp(a / SEN_TODOKU, 0, 1)
	return {
		sen = 1 - (1 - todoku) ^ 2,
		hikari = a * a * (3 - 2 * a),
		hirameki = math.clamp((a - HIRAMEKI_HAJIME) / (1 - HIRAMEKI_HAJIME), 0, 1),
	}
end

return KohakuZan
