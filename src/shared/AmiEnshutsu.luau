--!strict
-- 糸の網の見た目の計算（#306。おえんの乱舞「糸脈・千筋」とチャージ「糸罠」）。型の定義の Enshutsu（Config.luau の
-- KataEnshutsuDef の Shime・ShimeMachi）と判定の時刻から、網の見た目の半径を決める。描くのはクライアントの描き手
-- （KataEgaku/Oen.luau）。判定には関わらない（サーバーは読まない）。
--
-- - 網は、最後の判定の瞬間まで判定の半径いっぱいに張ったまま（見た目が届く所と当たる所をそろえる。網の外へ出たように
--   見える所で当たらない）。締まるのは最後の判定の後（ShimeMachi 秒おいてから、Nobi 秒で Shime 倍へ）
-- - 放射の糸は、予備動作の前半に足もとから判定の半径まで走りきる（糸ごとに少しずつ遅れる）

local Config = require("./Config")

local AmiEnshutsu = {}

export type Def = Config.KataEnshutsuDef

-- 放射の糸の数（型の Enshutsu の Kazu）の下限と上限
local SUJI_MIN = 6
local SUJI_MAX = 18
-- 放射の糸が走りきるまでの秒と、糸ごとの遅れの上限（どちらも予備動作に対する割合）
local SUJI_HASHIRU = 0.5
local SUJI_OKURE = 0.12

-- 始めが速く、終わりがゆるい進み方（0〜1）
local function nameraka(a: number): number
	local c = math.clamp(a, 0, 1)
	return 1 - (1 - c) ^ 2
end

-- 放射の糸の数
function AmiEnshutsu.sujiKazuOf(def: Def): number
	return math.clamp(math.floor(def.Kazu), SUJI_MIN, SUJI_MAX)
end

-- 型を出し始めてから t 秒の、放射の糸 ban 本目（1〜kazu）の伸び（0〜1。1 で判定の半径まで届く）。yobi は予備動作の秒
function AmiEnshutsu.sujiNobiOf(yobi: number, ban: number, kazu: number, t: number): number
	local okure = ((ban * 5) % kazu) / kazu * yobi * SUJI_OKURE
	return nameraka((t - okure) / (yobi * SUJI_HASHIRU))
end

-- 網が締まり始める時刻（型を出し始めてからの秒）。saigo は最後の判定の時刻
function AmiEnshutsu.shimeHajimeOf(def: Def, saigo: number): number
	local machi = def.ShimeMachi or 0
	return saigo + machi
end

-- 型を出し始めてから t 秒の、網の見た目の半径の、判定の半径に対する倍率。締まり始める時刻までは 1（最後の判定の瞬間も 1）、
-- そこから Nobi 秒で Shime へ（始めが速い）。Shime の無い見た目は締まらない
function AmiEnshutsu.bairitsuOf(def: Def, saigo: number, t: number): number
	local shime = def.Shime or 1
	local u = t - AmiEnshutsu.shimeHajimeOf(def, saigo)
	if u <= 0 then
		return 1
	end
	return 1 - (1 - shime) * nameraka(u / def.Nobi)
end

return AmiEnshutsu
