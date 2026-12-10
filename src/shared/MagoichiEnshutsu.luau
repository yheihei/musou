--!strict
-- 孫市（KariMagoichi。雑賀の首領、回転式の拳銃 2 丁）の型の見た目の計算（#469。わいへい 2026-12-10「主要敵キャラの攻撃時の
-- エフェクトがまだなさそう」）。型の定義の Enshutsu（Config.luau の KataEnshutsuDef）と判定の形から、銃口の火・弾の筋・
-- 締めの弾の雨・銃床の打ち込みの弧の向きと長さを決める。描くのはクライアントの描き手（KataEgaku/Magoichi.luau）。部品は
-- 射線の帯と同じ client の Juko.luau（#476）を使う。判定には関わらない（サーバーは読まない）。
--
-- - 銃口は手の骨の局所の Y の上（両手とも、拳銃の銃口 mae が指の向き = 骨の局所の +Y。Buki.luau の boneMigi・boneHidari の
--   Kenju）。握る所（ichi）から銃口まで SAKI
-- - 弾の筋はどれも判定の形の中に収める（体の真ん中から、向き kakudo へ nagasa まで。直線は長さ、扇は半径と開き、輪は半径）。
--   速さは判定の Speed（直線）、無い形は射線の帯の弾の筋と同じ速さ
-- - 撃つ手は型ごとに決める（teOf）。二丁撃ちは 1 発目が右・2 発目が左、乱れ撃ちは右左を替えて締めは両手、込め撃ちと乱舞は両手
-- - 込め撃ちと乱舞は、予備動作（溜め）の間、両手の銃口にきらめき（射線の帯と同じ口）を灯す
-- - 乱舞の締め（天へ撃った弾が降り注ぐ）は、判定の輪の内の Kazu 個の点へ、上から弾の筋が落ちる（ameOf）
-- - 銃床打ち（MagoichiJudai）は銃を撃たない。体の前の箱の中に、横に払う弧と、打ち込んだ所の火花を出す（judaiOf）

local Buki = require("./Buki")
local Config = require("./Config")

local MagoichiEnshutsu = {}

export type Def = Config.KataEnshutsuDef

-- 撃つ手
export type Te = "Migi" | "Hidari"

-- 型ごとの形（種類 = 型の Enshutsu の Kind → 形）。juko は銃を撃つか、tame は溜めの間に銃口にきらめきを灯すか、ame は締めに
-- 弾の雨を降らすか、futosa は弾の筋の太さ（スタッド）、ookisa は銃口の火の大きさの倍率（射線の帯の火に対して）
export type Katachi = { juko: boolean, tame: boolean, ame: boolean, futosa: number, ookisa: number }
MagoichiEnshutsu.KATACHI = {
	MagoichiJudai = { juko = false, tame = false, ame = false, futosa = 0, ookisa = 0 },
	MagoichiNicho = { juko = true, tame = false, ame = false, futosa = 0.22, ookisa = 0.7 },
	MagoichiRensha = { juko = true, tame = false, ame = false, futosa = 0.2, ookisa = 0.7 },
	MagoichiKomeuchi = { juko = true, tame = true, ame = false, futosa = 0.7, ookisa = 1.5 },
	MagoichiRanbu = { juko = true, tame = true, ame = true, futosa = 0.22, ookisa = 0.8 },
} :: { [string]: Katachi }

-- 拳銃の握る所から銃口までの長さ（スタッド。Buki.luau の Kenju の「握りから先まで 0.98」の見込み）
MagoichiEnshutsu.SAKI = 0.95
-- 弾の筋の長さ（判定の届く長さに対する割合。形の縁の少し手前で止める）
local TAMA_NAGASA = 0.95
-- 乱れ撃ちの弾の筋の向き（扇の開きの半分に対する割合。右・左・右・左。締めは両手で両端）
local RENSHA_MUKI = { 0.65, -0.65, 0.25, -0.25 }
local RENSHA_SHIME = 0.85
-- 乱舞の弾の筋の向きの、当たりごとのずれ（黄金角。前の当たりの間を埋める）
local OUGON = math.rad(137.5)
-- 弾の雨の点の、判定の半径に対する外の割合と、落ち始める高さ（足もとから）
local AME_SOTO = 0.85
MagoichiEnshutsu.AME_TAKASA = 16
-- 銃床打ちの弧の開き（ラジアン）と、弧の半径の上限（箱の前の長さに対する割合）、火花の前の位置（箱の前の長さに対する割合）
local JUDAI_HIRAKI = math.rad(100)
local JUDAI_HANKEI = 0.55
local JUDAI_HIBANA = 0.6

-- 撃つ手の、手の骨の局所の Y の上の銃口の高さ（握る所 ichi + SAKI）
function MagoichiEnshutsu.jukoYOf(te: Te): number
	local mount = if te == "Hidari" then Buki.boneHidari.Kenju else Buki.boneMigi.Kenju
	return mount.ichi + MagoichiEnshutsu.SAKI
end

-- kazu 回のうち ban 回目に撃つ手
function MagoichiEnshutsu.teOf(kind: string, ban: number, kazu: number): { Te }
	if kind == "MagoichiNicho" then
		return { if ban % 2 == 1 then "Migi" else "Hidari" }
	elseif kind == "MagoichiRensha" then
		if ban >= kazu then
			return { "Migi", "Hidari" }
		end
		return { if ban % 2 == 1 then "Migi" else "Hidari" }
	elseif kind == "MagoichiKomeuchi" or kind == "MagoichiRanbu" then
		return { "Migi", "Hidari" }
	end
	return {}
end

-- 弾の筋 1 本。kakudo は体の向きからの向き（ラジアン。右が正）、nagasa は体の真ん中からの長さ
export type Tama = { te: Te, kakudo: number, nagasa: number }

local function shapeOf(kata: Config.KataDef): any
	local hit = kata.Hits[1]
	return if hit then hit.Shape :: any else nil
end

-- 判定の形の、弾の筋が届く長さ（直線は長さ、扇と輪は半径）。形が無ければ 0
function MagoichiEnshutsu.todokuOf(kata: Config.KataDef): number
	local shape = shapeOf(kata)
	if not shape then
		return 0
	end
	local nagasa = shape.Length or shape.Radius or shape.Range
	return if type(nagasa) == "number" then nagasa else 0
end

-- 弾の筋の速さ（判定の直線の Speed。無ければ nil = 射線の帯の弾の筋と同じ）
function MagoichiEnshutsu.hayasaOf(kata: Config.KataDef): number?
	local shape = shapeOf(kata)
	local speed = if shape then shape.Speed else nil
	return if type(speed) == "number" and speed > 0 then speed else nil
end

-- kazu 回のうち ban 回目の当たりの弾の筋（撃つ手ごとに 1 本）。乱舞の締めは弾の雨なので空。銃を撃たない型も空
function MagoichiEnshutsu.tamaOf(kind: string, kata: Config.KataDef, ban: number, kazu: number): { Tama }
	local katachi = MagoichiEnshutsu.KATACHI[kind]
	local shape = shapeOf(kata)
	local result: { Tama } = {}
	if not katachi or not katachi.juko or not shape then
		return result
	end
	if katachi.ame and ban >= kazu then
		return result
	end
	local nagasa = MagoichiEnshutsu.todokuOf(kata) * TAMA_NAGASA
	local te = MagoichiEnshutsu.teOf(kind, ban, kazu)
	for index, hand in te do
		local kakudo = 0
		if shape.Kind == "Sector" and type(shape.Angle) == "number" and shape.Angle < 360 then
			local hanbun = math.rad(shape.Angle) / 2
			if #te >= 2 then
				kakudo = hanbun * RENSHA_SHIME * (if index == 1 then 1 else -1)
			else
				kakudo = hanbun * RENSHA_MUKI[(ban - 1) % #RENSHA_MUKI + 1]
			end
		elseif shape.Kind == "Ring" or shape.Kind == "Sector" then
			-- 全方位: 右手と左手は背中合わせ。当たりごとに黄金角ずつ回す
			kakudo = ((ban - 1) * OUGON + (index - 1) * math.pi) % (math.pi * 2)
		end
		table.insert(result, { te = hand, kakudo = kakudo, nagasa = nagasa })
	end
	return result
end

-- 弾の雨の落ちる点（体の真ん中からの、前 mae・右 yoko）。判定の輪の半径の AME_SOTO 倍の内に、Kazu 個を黄金角で散らす
export type Ten = { mae: number, yoko: number }
function MagoichiEnshutsu.ameOf(def: Def, kata: Config.KataDef): { Ten }
	local hankei = MagoichiEnshutsu.todokuOf(kata) * AME_SOTO
	local kazu = math.max(math.floor(def.Kazu), 1)
	local result: { Ten } = {}
	for index = 1, kazu do
		local r = hankei * math.sqrt((index - 0.5) / kazu)
		local kakudo = index * OUGON
		table.insert(result, { mae = r * math.cos(kakudo), yoko = r * math.sin(kakudo) })
	end
	return result
end

-- 銃床打ちの弧（体の真ん中を中心に、前を真ん中に開き hiraki の水平の弧。半径 hankei）と、打ち込んだ所の火花の前の位置。
-- 弧の両端と火花は判定の箱（前 Range・幅 Width）の中
export type Judai = { hankei: number, hiraki: number, hibana: number }
function MagoichiEnshutsu.judaiOf(kata: Config.KataDef): Judai?
	local shape = shapeOf(kata)
	if not shape or shape.Kind ~= "Box" or type(shape.Range) ~= "number" or type(shape.Width) ~= "number" then
		return nil
	end
	local hankei = math.min(shape.Range * JUDAI_HANKEI, (shape.Width / 2) / math.sin(JUDAI_HIRAKI / 2))
	return { hankei = hankei, hiraki = JUDAI_HIRAKI, hibana = shape.Range * JUDAI_HIBANA }
end

return MagoichiEnshutsu
