--!strict
-- 弁天（KariBenten。三味線と撥）の型の見た目の計算（#488。わいへい 2026-12-10「楽器を弾いてそのおとが飛んでくる感じで」）。
-- 型の定義の Enshutsu（Config.luau の KataEnshutsuDef）と判定の形から、弾く手元の光の大きさを決める。描くのはクライアントの
-- 描き手（KataEgaku/Benten.luau）。飛ぶ音の波そのものは判定の見た目（Mitame の Otonami。NageShurikenController）が描く。
-- 判定には関わらない（サーバーは読まない）。
--
-- - 弾く手元の光: 予備動作（撥を振りかぶる間）に撥の手に灯る光と、弾いた瞬間に手元から前へ向いて広がる音の輪と光の粒。
--   輪の半径は判定の直線の幅の半分の内（帯の外へ出さない）
-- - 3 段目（弦音）は強くかき鳴らすので輪を大きく、粒を多くし、締めとしてカメラを少し揺らす

local Config = require("./Config")

local BentenEnshutsu = {}

export type Def = Config.KataEnshutsuDef

-- 型ごとの形（種類 = 型の Enshutsu の Kind → 形）。wa は手元の音の輪の半径の、判定の直線の幅の半分に対する割合（1 以下）、
-- tomoshi は予備動作の間に撥の手に灯す光の大きさ（スタッド）
export type Katachi = { wa: number, tomoshi: number }
BentenEnshutsu.KATACHI = {
	BentenBachi = { wa = 0.8, tomoshi = 0.5 },
	BentenKaeshi = { wa = 0.8, tomoshi = 0.5 },
	BentenTsurune = { wa = 0.95, tomoshi = 0.8 },
} :: { [string]: Katachi }

-- 手元の光の、足もとからの高さの下限（周りを囲む下忍の頭より上には上げない。撥の手が低い時の下限）
BentenEnshutsu.TE_SHITA = 2.4

local function lineOf(kata: Config.KataDef): any
	local hit = kata.Hits[1]
	local shape = if hit then hit.Shape :: any else nil
	return if shape and shape.Kind == "Line" then shape else nil
end

-- 判定の直線の幅（スタッド）。直線でなければ nil
function BentenEnshutsu.habaOf(kata: Config.KataDef): number?
	local line = lineOf(kata)
	local width = if line then line.Width else nil
	return if type(width) == "number" and width > 0 then width else nil
end

-- 種類 kind の型の、弾いた瞬間に手元から広がる音の輪の半径。判定の直線の幅の半分 × 形の wa（帯の内）。形か直線が無ければ 0
function BentenEnshutsu.teWaOf(kind: string, kata: Config.KataDef): number
	local katachi = BentenEnshutsu.KATACHI[kind]
	local haba = BentenEnshutsu.habaOf(kata)
	if not katachi or not haba then
		return 0
	end
	return haba / 2 * math.clamp(katachi.wa, 0, 1)
end

-- 予備動作 yobi 秒の型の、始めから t 秒の撥の手の光の濃さ（0〜1）。振りかぶるにつれて濃くなり、弾く時刻（yobi）で消える
-- （その先は飛ぶ音の波が描かれる）
function BentenEnshutsu.tomoshiOf(t: number, yobi: number): number
	if t < 0 or t >= yobi or yobi <= 0 then
		return 0
	end
	local a = t / yobi
	return 1 - (1 - a) ^ 2
end

return BentenEnshutsu
