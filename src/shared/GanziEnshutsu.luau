--!strict
-- 岩爺（数珠・幻術）の通常 3 段の見た目の計算（#429 の本人の依頼 2026-12-08「エフェクトない場合はなんらか術っぽいエフェクトが
-- 出るようにしといて」）。型の判定の箱（体から前へ Range、幅 Width）と、型の秒（予備動作）、型の Enshutsu（Config.luau の
-- KataEnshutsuDef）から、念の弧・珠の残光・念の筋・気の粒・衝撃の波の、体から見た水平の位置を決める。描くのはクライアントの
-- 描き手（KataEgaku/Ganzi.luau）。判定には関わらない（サーバーは読まない）。
--
-- - どの見た目も、判定の箱の中に収める（見た目が届く所と当たる所をそろえる。部品の太さの半分も箱の中。GanziEnshutsu.spec.luau）
-- - 秒は決め打ちにしない。予備動作の間の見た目は、渡された予備動作の秒 yobi に対する割合で進む。当たりの見た目は、型の
--   Enshutsu の Nobi 秒で届ききり、Nokori 秒で消える
-- - 喝（3 段目）は、予備動作の SUJI_TODOKU の割合までに、念の筋が箱の両の縁の内側を箱の先まで伸びる（当たる向きと幅が、
--   当たりの前に読める）。当たりの波は、掌の先から箱の先へ走り、前の縁が箱の先にちょうど重なって止まる

local Config = require("./Config")

local GanziEnshutsu = {}

export type Def = Config.KataEnshutsuDef

-- 判定の箱（体から前へ range、左右へ width の半分ずつ）
export type Hako = { range: number, width: number }
-- 体から見た水平の位置（mae は前へ、yoko は右へ）
export type Ten = { mae: number, yoko: number }

-- 念の弧（1・2 段目）の半径（箱の長さに対する割合）と、弧の端と箱の横の縁の間（スタッド）
local KO_WARIAI = 0.84
local KO_YOYU = 0.6
-- 念の弧の帯が端へ届くのは、Nobi 秒のこの割合の時
local KO_TODOKU = 0.8
-- 念の弧の芯の太さ（帯の部品でいちばん太い）と、珠の直径
GanziEnshutsu.KO_FUTOSA = 0.3
GanziEnshutsu.TAMA_OKISA = 0.55

-- 念の筋（3 段目の予備動作）の、箱の横の縁からの内への寄り、体から根元までの前への距離、箱の先へ届く予備動作に対する割合、太さ
local SUJI_YOYU = 0.45
local SUJI_MOTO = 1.4
local SUJI_TODOKU = 0.6
GanziEnshutsu.SUJI_FUTOSA = 0.14

-- 気の粒（3 段目の予備動作）。掌へ寄るひと巡りの、予備動作に対する割合。粒の出る所（箱の長さに対する割合。内と外）と、
-- 箱の横の縁との間。集まる所（掌の前。体から前へ）。粒のいちばん大きい直径
local KI_SHUKI = 0.45
local KI_UCHI = 0.45
local KI_SOTO = 0.9
local KI_YOYU = 0.7
local KI_ATSUMARU = 1.8
GanziEnshutsu.KI_OKISA = 0.4
-- 粒ごとの出る所をばらす刻み（黄金比の小数。同じ並びがくり返さない）
local OUGON = 0.6180339887

-- 衝撃の波（3 段目の当たり）。出る所（掌の先。体から前へ）、面の厚み、広がりきった波の端と箱の横の縁の間、出た時の幅の割合、
-- 端が真ん中より後ろへ反る長さ（幅の半分に対する割合）
local NAMI_MOTO = 2.2
local NAMI_YOYU = 0.4
local NAMI_HAJIME = 0.35
local NAMI_SORI = 0.42
GanziEnshutsu.NAMI_ATSUMI = 0.3
-- 波の枚数。2 枚目からの遅れ（Nobi に対する割合）、止まる所の手前へのずれ（スタッド）、幅の割合
GanziEnshutsu.NAMI_MAI = 2
local NAMI_OKURE = 0.35
local NAMI_AIDA = 1.5
local NAMI_CHIISAI = 0.72

-- 始めが速く、終わりがゆるい進み方（0〜1）
local function nameraka(a: number): number
	local c = math.clamp(a, 0, 1)
	return 1 - (1 - c) ^ 2
end

-- 型の最初の判定の箱。箱でない形は nil
function GanziEnshutsu.hakoOf(kata: Config.KataDef): Hako?
	local hit = kata.Hits[1]
	local shape = if hit then hit.Shape else nil
	if not shape or shape.Kind ~= "Box" then
		return nil
	end
	local range, width = shape.Range, shape.Width
	if not range or not width or range <= 0 or width <= 0 then
		return nil
	end
	return { range = range, width = width }
end

-- 位置 ten を、箱の縁から yoyu だけ内側の範囲へ収める（体の骨の位置から置く光を、箱の外へ出さない）
function GanziEnshutsu.osameru(hako: Hako, ten: Ten, yoyu: number): Ten
	local maeMax = math.max(hako.range - yoyu, yoyu)
	local yokoMax = math.max(hako.width / 2 - yoyu, 0)
	return { mae = math.clamp(ten.mae, yoyu, maeMax), yoko = math.clamp(ten.yoko, -yokoMax, yokoMax) }
end

export type Ko = { hankei: number, hiraki: number }

-- 念の弧（体を中心にした水平の円の、前の一部）。半径と開き（ラジアン）。両端が箱の幅の中に収まる開きにする
function GanziEnshutsu.koOf(hako: Hako): Ko
	local hankei = hako.range * KO_WARIAI
	local yoko = math.max(hako.width / 2 - KO_YOYU, 0)
	return { hankei = hankei, hiraki = 2 * math.asin(math.clamp(yoko / hankei, 0, 1)) }
end

-- 念の弧の上の点。u は走る向きの進み（0 が走り始めの端、1 が走り終わりの端）。hidariHe なら右の端から左の端へ（払い）、
-- そうでなければ左の端から右の端へ（返し）
function GanziEnshutsu.koTenOf(ko: Ko, u: number, hidariHe: boolean): Ten
	local susumi = math.clamp(u, 0, 1)
	local kakudo = ko.hiraki * (if hidariHe then 0.5 - susumi else susumi - 0.5)
	return { mae = ko.hankei * math.cos(kakudo), yoko = ko.hankei * math.sin(kakudo) }
end

-- 当たりから t 秒の、念の弧の帯の先の進み（0〜1。Nobi 秒の KO_TODOKU の割合で端へ届く）と濃さ（Nobi までは 1、その後
-- Nokori 秒で 0 へ）。消えた後は nil
function GanziEnshutsu.hashiriOf(def: Def, t: number): (number?, number?)
	if t < 0 or t > def.Nobi + def.Nokori then
		return nil, nil
	end
	local saki = math.clamp(t / (def.Nobi * KO_TODOKU), 0, 1)
	local kosa = if t <= def.Nobi then 1 else 1 - (t - def.Nobi) / def.Nokori
	return saki, math.clamp(kosa, 0, 1)
end

-- 珠の残光。kazu 粒のうち ban 粒目（1 から）の、弧の上の進み u と、当たりから t 秒の濃さ（帯の先が通った時に灯って 1、
-- そこから見た目の残る長さの終わりへ向けて 0 へ。灯る前と消えた後は 0）
function GanziEnshutsu.tamaOf(def: Def, kazu: number, ban: number, t: number): (number, number)
	local u = (ban - 0.5) / math.max(kazu, 1)
	local tomoru = u * def.Nobi * KO_TODOKU
	local owari = def.Nobi + def.Nokori
	if t < tomoru or t >= owari then
		return u, 0
	end
	return u, math.clamp(1 - (t - tomoru) / (owari - tomoru), 0, 1)
end

export type Suji = { moto: number, saki: number, yoko: number }

-- 念の筋（3 段目の予備動作）。型を出し始めてから t 秒の、筋の根元と先（体から前へ）と、左右の位置（体から右へ yoko と
-- 左へ yoko の 2 本）。yobi は予備動作の秒。先は、予備動作の SUJI_TODOKU の割合までに箱の先（太さの半分だけ手前）へ届き、
-- そのまま当たりを待つ
function GanziEnshutsu.sujiOf(hako: Hako, yobi: number, t: number): Suji
	local todoku = hako.range - GanziEnshutsu.SUJI_FUTOSA / 2
	local moto = math.min(SUJI_MOTO, todoku)
	local nobi = if yobi > 0 then nameraka(t / (yobi * SUJI_TODOKU)) else 1
	return {
		moto = moto,
		saki = moto + (todoku - moto) * nobi,
		yoko = math.max(hako.width / 2 - SUJI_YOYU, 0),
	}
end

-- 気の粒（3 段目の予備動作）。kazu 粒のうち ban 粒目（1 から）の、型を出し始めてから t 秒の位置と、掌への寄り（0 で出た所、
-- 1 で掌の前）。箱の前のほうの左右から、掌の前へ吸い寄せられるのをくり返す（奇数の粒は右から、偶数の粒は左から）
function GanziEnshutsu.kiOf(hako: Hako, yobi: number, kazu: number, ban: number, t: number): (Ten, number)
	local shuki = yobi * KI_SHUKI
	local meguri = if shuki > 0 then (math.max(t, 0) / shuki + (ban - 1) / math.max(kazu, 1)) % 1 else 1
	local yori = meguri * meguri
	local tane = (ban * OUGON) % 1
	local atsumaru = math.min(KI_ATSUMARU, hako.range)
	local mae0 = hako.range * (KI_UCHI + (KI_SOTO - KI_UCHI) * tane)
	local gawa = if ban % 2 == 1 then 1 else -1
	local yoko0 = gawa * math.max(hako.width / 2 - KI_YOYU, 0) * (0.5 + 0.5 * ((tane * 7) % 1))
	return { mae = mae0 + (atsumaru - mae0) * yori, yoko = yoko0 * (1 - yori) }, yori
end

export type Nami = { saki: number, haba: number, sori: number, kosa: number }

-- 衝撃の波（3 段目の当たり）。mai 枚目（1 から）の、当たりから t 秒の、真ん中の位置（体から前へ）と幅の半分、端の反り、濃さ。
-- 掌の先から出て、広がりながら Nobi 秒で箱の先へ届き（1 枚目の前の縁が箱の先に重なる）、Nokori 秒で消える。2 枚目からは
-- 遅れて出て、小さく、手前で止まる。出る前と消えた後は nil
function GanziEnshutsu.namiOf(hako: Hako, def: Def, mai: number, t: number): Nami?
	local keika = t - (mai - 1) * NAMI_OKURE * def.Nobi
	if keika < 0 or t > def.Nobi + def.Nokori then
		return nil
	end
	local susumi = nameraka(keika / def.Nobi)
	local moto = math.min(NAMI_MOTO, hako.range / 2)
	local todoku = math.max(hako.range - GanziEnshutsu.NAMI_ATSUMI / 2 - (mai - 1) * NAMI_AIDA, moto)
	local okisa = if mai <= 1 then 1 else NAMI_CHIISAI
	local haba = math.max(hako.width / 2 - NAMI_YOYU, 0) * okisa * (NAMI_HAJIME + (1 - NAMI_HAJIME) * susumi)
	local kosa = if t <= def.Nobi then 1 else 1 - (t - def.Nobi) / def.Nokori
	return {
		saki = moto + (todoku - moto) * susumi,
		haba = haba,
		sori = haba * NAMI_SORI,
		kosa = math.clamp(kosa, 0, 1),
	}
end

-- 波の面の上の点。v は左右（-1 が左の端、0 が真ん中、1 が右の端）。真ん中が前へ出て、端が後ろへ反る
function GanziEnshutsu.namiTenOf(nami: Nami, v: number): Ten
	local c = math.clamp(v, -1, 1)
	return { mae = nami.saki - nami.sori * c * c, yoko = nami.haba * c }
end

return GanziEnshutsu
