--!strict
-- 久遠（KariKuon。雑賀の将、武器は鬼火）の型の見た目の計算（#471。わいへい 2026-12-10「主要敵キャラの攻撃時のエフェクトが
-- まだなさそう」）。型の定義の Enshutsu（Config.luau の KataEnshutsuDef）と判定の形から、鬼火の払いの弧・
-- 落ちる鬼火・巡る鬼火・降る鬼火の位置を決める。描くのはクライアントの描き手（KataEgaku/Kuon.luau）。判定には関わらない
-- （サーバーは読まない）。位置はどれも、足もとを原点に体の向きを前にした（前 mae・右 migi・高さ takasa）で返す。
--
-- - 猫の爪（KuonTsume）: 体の前の箱の幅いっぱいの三本の爪痕。弧の大きさは描き手が箱の形から決める
-- - 鬼火払い（KuonHarai）: 扇の内側を左から右へ払う弧（haraiOf。開きは扇の開きの内）
-- - 鬼火爆ぜ（KuonHaze）: 予備動作の間に手の鬼火を頭の上へ掲げて足もとへ落とし（hazeTamaOf）、当たりで爆ぜて判定の輪まで広がる。噴き上がる炎の
--   並びは描き手が持つ
-- - 鬼火の輪（KuonOnibiWa）: 予備動作の間、体の周りを Kazu 個の鬼火が巡り（KataEnshutsu.jinOf の巡り方。wakaOf）、当たりで
--   判定の半径の内まで外へ弾ける（tobuOf）
-- - 乱舞（KuonRanbu）: 頭上に Kazu 個の鬼火を灯して巡らせ（zujoOf）、空から火の玉が判定の輪の内いっぱいに絶え間なく降り注ぐ
--   （ameOf。#549）。当たりごとに何本か火柱が立ち（hashiraOf）、締めは一斉に落ちて火柱が並ぶ。判定の半径まで広がる輪
-- - 猫の目（KuonNekonome）と鬼火（KuonOnibi）は判定を持たない（KataOkiService が欄 Oki で当てる）ので、ここは描かない。
--   印・火の玉・落ちた所の火柱はサーバーの KataOkiService（Vfx.area・Vfx.onibi・判定の見た目 Hibashira。#544）が出す

local Arashi = require("./Arashi")
local Config = require("./Config")
local KataEnshutsu = require("./KataEnshutsu")

local KuonEnshutsu = {}

export type Def = Config.KataEnshutsuDef

-- 足もとを原点に、体の向きを前にした位置
export type Ten = { mae: number, migi: number, takasa: number }

-- 払いの弧の半径（扇の半径に対する割合）・開き（扇の開きに対する割合）・高さ
local HARAI_HANKEI = 0.75
local HARAI_HIRAKI = 0.85
local HARAI_TAKASA = 4
-- 爆ぜの鬼火の、手の位置（始め）・頭の上に掲げる所・落ちる所（終わり）と、掲げきる時と落とし始める時（予備動作の割合。体の動き
-- （UgokiKuon の KuonHaze）の、両手を上げきる時と振り下ろす時に合わせる）
local HAZE_TE: Ten = { mae = 1.2, migi = 0.8, takasa = 4.2 }
local HAZE_UE: Ten = { mae = 0.5, migi = 0, takasa = 6.2 }
local HAZE_JIMEN: Ten = { mae = 1.5, migi = 0, takasa = 0.4 }
local HAZE_AGARU = 0.5
local HAZE_OTOSU = 0.74
-- 巡る鬼火の高さと、上下に揺れる幅
local WA_TAKASA = 4.2
local WA_YURE = 0.4
-- 弾けた鬼火が届く所（判定の半径に対する割合）
local TOBU_SOTO = 0.9
-- 頭上の鬼火の巡る半径・高さ・速さ（ラジアン/秒）
local ZUJO_HANKEI = 2.2
local ZUJO_TAKASA = 7.5
local ZUJO_MAWARI = math.rad(200)
-- 乱舞の火の雨（#549）。当たり 1 回ぶんの数、当たりの時刻ちょうどに着く割合、締めに一斉に着く数、落ち始める高さ（足もとから）、
-- 落ちる秒、落ち始めの横のずれ（斜めに降る）、玉の大きさ、円の縁からの控え
local AME_KAZU = { 16, 15 }
local AME_CHOUDO = 0.5
local AME_SHIME = 24
KuonEnshutsu.AME_TAKASA = 20
KuonEnshutsu.AME_OCHIRU = 0.32
local AME_ZURE = 7
local AME_OKISA_MIN = 1.2
local AME_OKISA_MAX = 2.4
local AME_HIKAE = 1.2
-- 使い回す玉の数と、着いた所で噴く炎の元の数
KuonEnshutsu.AME_TAMA = 40
KuonEnshutsu.AME_HAZE = 24
-- 当たりごとの火柱の数と 1 本の炎の粒の数、締めの数と粒の数、円の縁からの控え
local HASHIRA = { kazu = 3, tsubu = 6 }
local HASHIRA_SHIME = { kazu = 10, tsubu = 9 }
local HASHIRA_HIKAE = 1.6

local function shapeOf(kata: Config.KataDef): any
	local hit = kata.Hits[1]
	return if hit then hit.Shape :: any else nil
end

export type Harai = { hankei: number, hiraki: number, takasa: number }

-- 鬼火払いの弧（体の真ん中を中心に、前を真ん中にした水平の弧）。扇（Radius・Angle）の中。扇でない型は nil
function KuonEnshutsu.haraiOf(kata: Config.KataDef): Harai?
	local shape = shapeOf(kata)
	if not shape or shape.Kind ~= "Sector" or type(shape.Radius) ~= "number" or type(shape.Angle) ~= "number" then
		return nil
	end
	return {
		hankei = shape.Radius * HARAI_HANKEI,
		hiraki = math.rad(math.min(shape.Angle, 360)) * HARAI_HIRAKI,
		takasa = HARAI_TAKASA,
	}
end

-- 鬼火爆ぜの、予備動作の割合 a（0〜1）の鬼火の位置。手から頭の上へ掲げ、足もとへだんだん速く落ちる
function KuonEnshutsu.hazeTamaOf(a: number): Ten
	local otosu = a > HAZE_OTOSU
	local moto, saki = if otosu then HAZE_UE else HAZE_TE, if otosu then HAZE_JIMEN else HAZE_UE
	local s = if otosu
		then math.clamp((a - HAZE_OTOSU) / (1 - HAZE_OTOSU), 0, 1) ^ 2
		else 1 - (1 - math.clamp(a / HAZE_AGARU, 0, 1)) ^ 2
	return {
		mae = moto.mae + (saki.mae - moto.mae) * s,
		migi = moto.migi + (saki.migi - moto.migi) * s,
		takasa = moto.takasa + (saki.takasa - moto.takasa) * s,
	}
end

-- 鬼火の輪の、予備動作 yobi 秒の型の、出し始めてから t 秒の、kazu 個のうち index 個目の巡る鬼火の位置（判定の半径 hankei の内）
function KuonEnshutsu.wakaOf(hankei: number, yobi: number, t: number, index: number, kazu: number): Ten
	local jin = KataEnshutsu.jinOf(yobi, t)
	local kakudo = jin.onibiKakudo + (index - 1) * math.pi * 2 / math.max(kazu, 1)
	local r = hankei * jin.onibi
	return {
		mae = r * math.cos(kakudo),
		migi = r * math.sin(kakudo),
		takasa = WA_TAKASA + WA_YURE * math.sin(kakudo * 2),
	}
end

-- 巡る鬼火の位置 moto から、外へ弾けて届く所（同じ向きの、判定の半径の TOBU_SOTO 倍）
function KuonEnshutsu.tobuOf(moto: Ten, hankei: number): Ten
	local r = math.sqrt(moto.mae * moto.mae + moto.migi * moto.migi)
	local mae, migi = 1, 0
	if r > 1e-6 then
		mae, migi = moto.mae / r, moto.migi / r
	end
	return { mae = mae * hankei * TOBU_SOTO, migi = migi * hankei * TOBU_SOTO, takasa = moto.takasa }
end

-- 乱舞の頭上の、kazu 個のうち index 個目の鬼火の、出し始めてから t 秒の位置
function KuonEnshutsu.zujoOf(t: number, index: number, kazu: number): Ten
	local kakudo = math.max(t, 0) * ZUJO_MAWARI + (index - 1) * math.pi * 2 / math.max(kazu, 1)
	return {
		mae = ZUJO_HANKEI * math.cos(kakudo),
		migi = ZUJO_HANKEI * math.sin(kakudo),
		takasa = ZUJO_TAKASA,
	}
end

-- 降る火の玉 1 つ。x・z は着く所（体の真ん中から。体の向きによらない）、zureX・zureZ は落ち始めの横のずれ、at は着く時刻
export type Ame = { x: number, z: number, zureX: number, zureZ: number, okisa: number, at: number }

-- 乱舞で降る火の玉の並び（着く時刻の順）。jikoku は判定の時刻。輪でない型は空
function KuonEnshutsu.ameOf(kata: Config.KataDef, jikoku: { number }): { Ame }
	local shape = shapeOf(kata)
	local result: { Ame } = {}
	if not shape or type(shape.Radius) ~= "number" or #jikoku < 2 then
		return result
	end
	for index, ochi in Arashi.ochiOf(jikoku, AME_KAZU, AME_CHOUDO, AME_SHIME) do
		local x, z = Arashi.tenOf(index, shape.Radius - AME_HIKAE, 0)
		table.insert(result, {
			x = x,
			z = z,
			-- みな同じ向きから、少しばらけて斜めに降る
			zureX = AME_ZURE * (0.7 + 0.5 * ((index * 0.618) % 1)),
			zureZ = AME_ZURE * (((index * 0.414) % 1) - 0.5),
			okisa = AME_OKISA_MIN + (AME_OKISA_MAX - AME_OKISA_MIN) * ((index * 0.732) % 1),
			at = ochi.at,
		})
	end
	table.sort(result, function(a, b)
		return a.at < b.at
	end)
	return result
end

export type HashiraTen = { x: number, z: number, kazu: number }

-- 乱舞の ban 回目の当たりで火柱の立つ所（判定の輪の内）と炎の粒の数。締めは多く
function KuonEnshutsu.hashiraOf(kata: Config.KataDef, ban: number, kazu: number): { HashiraTen }
	local shape = shapeOf(kata)
	local result: { HashiraTen } = {}
	if not shape or type(shape.Radius) ~= "number" then
		return result
	end
	local def = if ban >= kazu then HASHIRA_SHIME else HASHIRA
	for index = 1, def.kazu do
		local x, z = Arashi.tenOf(ban * 7 + index, shape.Radius - HASHIRA_HIKAE, 4)
		table.insert(result, { x = x, z = z, kazu = def.tsubu })
	end
	return result
end

return KuonEnshutsu
