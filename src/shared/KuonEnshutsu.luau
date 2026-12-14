--!strict
-- 久遠（KariKuon。雑賀の将、武器は鬼火）の型の見た目の計算（#471。わいへい 2026-12-10「主要敵キャラの攻撃時のエフェクトが
-- まだなさそう」）。型の定義の Enshutsu（Config.luau の KataEnshutsuDef）と判定の形から、爪の三本筋・鬼火の払いの弧・
-- 落ちる鬼火・巡る鬼火・降る鬼火の位置を決める。描くのはクライアントの描き手（KataEgaku/Kuon.luau）。判定には関わらない
-- （サーバーは読まない）。位置はどれも、足もとを原点に体の向きを前にした（前 mae・右 migi・高さ takasa）で返す。
--
-- - 猫の爪（KuonTsume）: 体の前の箱の中に、右上から左下へ引っ掻く平行な三本の筋（tsumeOf）
-- - 鬼火払い（KuonHarai）: 扇の内側を左から右へ払う鬼火の弧（haraiOf。開きは扇の開きの内）
-- - 鬼火爆ぜ（KuonHaze）: 予備動作の間に手の鬼火が足もとへ落ち（hazeTamaOf）、当たりで爆ぜて判定の輪まで広がる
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

-- 種類（= 型 ID）→ 描き方
KuonEnshutsu.TSUME = "KuonTsume"
KuonEnshutsu.HARAI = "KuonHarai"
KuonEnshutsu.HAZE = "KuonHaze"
KuonEnshutsu.WA = "KuonOnibiWa"
KuonEnshutsu.RANBU = "KuonRanbu"
KuonEnshutsu.SHURUI = {
	KuonEnshutsu.TSUME,
	KuonEnshutsu.HARAI,
	KuonEnshutsu.HAZE,
	KuonEnshutsu.WA,
	KuonEnshutsu.RANBU,
}

-- 爪の筋の数と、1 本の筋の節の数
KuonEnshutsu.TSUME_HON = 3
KuonEnshutsu.TSUME_FUSHI = 4
-- 爪の筋の面の前の位置（箱の前の長さに対する割合）、横の広がり（箱の幅の半分に対する割合）、上と下の端の高さ、筋どうしの間
local TSUME_MAE = 0.5
local TSUME_YOKO = 0.7
local TSUME_UE = 5.4
local TSUME_SHITA = 3.9
local TSUME_AIDA = 0.55
-- 払いの弧の半径（扇の半径に対する割合）・開き（扇の開きに対する割合）・高さ
local HARAI_HANKEI = 0.75
local HARAI_HIRAKI = 0.85
local HARAI_TAKASA = 4
-- 爆ぜの鬼火の、手の位置（始め）と、落ちる所（終わり）
local HAZE_TE: Ten = { mae = 1.2, migi = 0.8, takasa = 4.2 }
local HAZE_JIMEN: Ten = { mae = 1.5, migi = 0, takasa = 0.4 }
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
-- 地面に広がる輪（dogu.hirogaruWa）の部品の数（KataEnshutsuController の WA_KAZU）
KuonEnshutsu.WA_BUHIN = 24

local function shapeOf(kata: Config.KataDef): any
	local hit = kata.Hits[1]
	return if hit then hit.Shape :: any else nil
end

export type Suji = { hajime: Ten, owari: Ten }

-- 猫の爪の三本の筋（右上から左下へ）。箱（前 Range・幅 Width）の中。箱でない型は nil
function KuonEnshutsu.tsumeOf(kata: Config.KataDef): { Suji }?
	local shape = shapeOf(kata)
	if not shape or shape.Kind ~= "Box" or type(shape.Range) ~= "number" or type(shape.Width) ~= "number" then
		return nil
	end
	local mae = shape.Range * TSUME_MAE
	local yoko = shape.Width / 2 * TSUME_YOKO
	local result: { Suji } = {}
	for index = 1, KuonEnshutsu.TSUME_HON do
		local zure = (index - (KuonEnshutsu.TSUME_HON + 1) / 2) * TSUME_AIDA
		table.insert(result, {
			hajime = { mae = mae, migi = yoko, takasa = TSUME_UE + zure },
			owari = { mae = mae, migi = -yoko, takasa = TSUME_SHITA + zure },
		})
	end
	return result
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

-- 鬼火爆ぜの、予備動作の割合 a（0〜1）の鬼火の位置。手から足もとへ、だんだん速く落ちる
function KuonEnshutsu.hazeTamaOf(a: number): Ten
	local s = math.clamp(a, 0, 1) ^ 2
	return {
		mae = HAZE_TE.mae + (HAZE_JIMEN.mae - HAZE_TE.mae) * s,
		migi = HAZE_TE.migi + (HAZE_JIMEN.migi - HAZE_TE.migi) * s,
		takasa = HAZE_TE.takasa + (HAZE_JIMEN.takasa - HAZE_TE.takasa) * s,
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

-- 描き手が 1 つの型で作る部品（dogu.buhin）の数（型の始めから終わりまでの合計）。粒を散らす元は 1 つ、広がる輪は WA_BUHIN
-- （描き手 KataEgaku/Kuon.luau を変えたら合わせる。Studio の実測は workspace.KataOmosa）
function KuonEnshutsu.buhinKazuOf(kind: string, kazu: number): number
	local n = math.max(math.floor(kazu), 1)
	if kind == KuonEnshutsu.TSUME then
		-- 筋と、火花の元
		return KuonEnshutsu.TSUME_HON * KuonEnshutsu.TSUME_FUSHI + 1
	elseif kind == KuonEnshutsu.HARAI then
		-- 弧と、煙の元
		return n + 1
	elseif kind == KuonEnshutsu.HAZE then
		-- 落ちる鬼火・爆ぜの玉・輪・煙の元
		return 1 + 1 + KuonEnshutsu.WA_BUHIN + 1
	elseif kind == KuonEnshutsu.WA then
		-- 巡る鬼火・弾ける鬼火・輪・煙の元
		return n * 2 + KuonEnshutsu.WA_BUHIN + 1
	elseif kind == KuonEnshutsu.RANBU then
		-- 使い回す火の玉と炎の元と空の火の筋の台と巡る鬼火の台、締めの輪と煙の元
		return KuonEnshutsu.AME_TAMA + KuonEnshutsu.AME_HAZE + 2 + KuonEnshutsu.WA_BUHIN + 1
	end
	return 0
end

return KuonEnshutsu
