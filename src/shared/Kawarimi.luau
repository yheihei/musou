--!strict
-- 型の間に体を横へずらす短い移動の計算（#194 の PM判断 2026-11-20 13:45。狐白の変わり身の候補「短く見える横への回避・位置取り」）。
-- 数値は Config.luau の Kata 節の型の Kawashi にある。時刻は引数で受け取り、Roblox の API は使わない。
-- 体を動かすのはサーバーの JoninKotaiService と Combat/FumikomiDosa で、ここは向き・側・区間・行き先だけを決める。
--
-- - 横は、型を出し始めたときの向き（相手の方向）に垂直な水平の向き。体の向きは変えない（相手の方を向いたまま横へ動く）
-- - 側は体の左が先（クリップ id384 の足の運びが左前。元のクリップの腰は体の左へ 3.2・前へ 3.0 スタッド動く）。左に動ける距離が
--   Saitei より短いときだけ右にし、右も短ければ動かない（その場で回るだけ）。動ける距離は、壁・門・道の障壁・足元の端の手前で
--   打ち切った距離で、サーバーが光線で測って渡す（FumikomiDosa.reach。踏み込みと同じ測り方）
-- - 区間は、型を出し始めて Hajime 秒後から Jikan 秒で、等速に Kyori スタッド（Fumikomi の計画と同じ形。打ち切った距離までで止まる）
-- - 判定・無敵・予兆は足さない
-- - 位置と向きは水平の (x, z)。x は東、z は南が +（ワールドの座標）

local Config = require("./Config")
local Fumikomi = require("./Fumikomi")

export type Params = Config.KawashiDef

-- 体の左か右か
export type Gawa = "Hidari" | "Migi"

local Kawarimi = {}

-- 向きとみなさない長さ
local EPSILON = 1e-6

-- 向き (lookX, lookZ) を向いた体の、側 gawa の横の向き（水平の単位ベクトル）。北（-z）を向いた体の左は西（-x）、右は東（+x）。
-- 向きの長さが 0 なら nil
function Kawarimi.mukiOf(lookX: number, lookZ: number, gawa: Gawa): (number?, number?)
	local length = math.sqrt(lookX * lookX + lookZ * lookZ)
	if length < EPSILON then
		return nil, nil
	end
	local x, z = lookX / length, lookZ / length
	if gawa == "Hidari" then
		return z, -x
	end
	return -z, x
end

-- 動く側を選ぶ。hidari・migi は左と右へ動ける距離（打ち切った後。スタッド）。左が saitei 以上なら左、そうでなく右が saitei 以上なら右、
-- どちらも短ければ nil（動かない）
function Kawarimi.erabu(hidari: number, migi: number, saitei: number): Gawa?
	if hidari >= saitei then
		return "Hidari"
	end
	if migi >= saitei then
		return "Migi"
	end
	return nil
end

-- 型を出し始めてからの秒で表した、横へ動く計画（Fumikomi.offsetAt・total・finishOf で読む）。Kyori か Jikan が 0 以下なら空
function Kawarimi.planOf(params: Params): Fumikomi.Plan
	if params.Kyori <= 0 or params.Jikan <= 0 then
		return {}
	end
	local start = math.max(params.Hajime, 0)
	return { { start = start, finish = start + params.Jikan, distance = params.Kyori } }
end

-- 位置 (x, z) から、向き (lookX, lookZ) を向いた体の側 gawa へ kyori スタッド動いた行き先。向きの長さが 0 なら元の位置
function Kawarimi.sakiOf(
	x: number,
	z: number,
	lookX: number,
	lookZ: number,
	gawa: Gawa,
	kyori: number
): (number, number)
	local mx, mz = Kawarimi.mukiOf(lookX, lookZ, gawa)
	if not mx or not mz then
		return x, z
	end
	return x + mx * kyori, z + mz * kyori
end

-- 型を出し始めて elapsed 秒の、横へ動いた距離（打ち切った距離 allowed まで）
function Kawarimi.kyoriAt(params: Params, elapsed: number, allowed: number): number
	return math.min(Fumikomi.offsetAt(Kawarimi.planOf(params), elapsed), math.max(allowed, 0))
end

return Kawarimi
