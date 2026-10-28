--!strict
-- 吹き飛びと打ち上げの軌道。物理演算に任せず、初速と重力と経過時間から位置を決める。
-- 下忍にも上忍・首領にも同じ関数を使い、上忍・首領は反応を弱める倍率で短く飛ばす。
-- 初速の決め方と重力は Config.luau の EnemyReaction 節にある。位置は vector で受け取り、Roblox の API は使わない。
--
-- - 吹き飛びは、攻撃元から離れる向きへ技の吹き飛ばす強さ（Knockback）で飛ばし、少し浮かせる
-- - 打ち上げは、真上へ技の Knockback で浮かせ、横へは少しだけ流す
-- - 空中で攻撃を受けたら、その位置から軌道をやり直す（追撃で再び浮く）。空中でののけぞりは AirLift で浮かせ直す
-- - のけぞらない状態（秘計の鬼神化の上忍と首領）は、空中でのけぞりの攻撃（通常の当たり）を受けても浮かせ直さず、今の軌道の
--   まま落ちる。吹き飛びと打ち上げは今までどおり軌道をやり直す（hitVelocity。#99 の PM判断 2026-10-28）
-- - 地上でののけぞりと、反応の無い攻撃は軌道を作らない
-- - 着地は、落ちている途中で地面の高さ以下になったとき。地面の高さは呼ぶ側が地点ごとに渡す（傾斜と段差に合わせる）
-- - 飛んでいる途中で物に当たったら、面の向きと、地面に数えない物（秘計の落石の岩。上に足場の無い作り）かで扱いを決める
--   （contactOf）。岩には着地せず、切り立った面では体を岩から離して面に沿って滑らせ、頂（上を向いた面）では岩から離れる向き
--   （awayFrom）へ滑り落とす（slideVelocity。#99 の PM判断 2026-10-23「壁・道の障壁・永続落石を抜けない」）

local Config = require("./Config")

export type Params = Config.EnemyReactionSection

export type Trajectory = {
	-- 飛び始めた位置
	origin: vector,
	-- 初速（スタッド/秒）
	velocity: vector,
	-- 下向きの加速度（スタッド/秒²）
	gravity: number,
}

-- 飛んでいる途中で当たった面の扱い。Land は着地、Wall は面に沿って滑る（壁と天井）。地面に数えない物（落石の岩）には
-- 着地せず、RockWall（切り立った面）は体を岩から離して面に沿って滑り、RockTop（床とみなす向きの面。岩の頂の上の方）は
-- 岩から離れる向きへ滑り落ちる
export type Contact = "Land" | "Wall" | "RockWall" | "RockTop"

local Trajectory = {}

local ZERO = vector.create(0, 0, 0)
-- 水平の成分がこれより短い向きは、水平の向きが決まらないとみなす（岩の頂の真上の面など）
local FLAT_MIN = 0.05

-- 向きの水平成分の単位ベクトル。長さが無ければ 0
local function flatUnit(direction: vector): vector
	local flat = vector.create(direction.x, 0, direction.z)
	if vector.magnitude(flat) < 1e-6 then
		return ZERO
	end
	return vector.normalize(flat)
end

-- 反応と吹き飛ばす強さから初速を決める。軌道を作らない反応なら nil。
-- direction は攻撃元から受ける側への向き（水平成分だけを使う）、force は技の Knockback、
-- airborne は受ける側が空中にいるか、scale は反応を弱める倍率（上忍と首領は JoninScale）
function Trajectory.initialVelocity(
	reaction: Config.Reaction,
	direction: vector,
	force: number,
	airborne: boolean,
	scale: number?,
	params: Params?
): vector?
	local p = params or Config.EnemyReaction
	local s = scale or 1
	local away = flatUnit(direction)
	if reaction == "Knockback" and force > 0 then
		return away * (force * s) + vector.create(0, force * p.KnockbackLift * s, 0)
	elseif reaction == "Launch" and force > 0 then
		return away * (force * p.LaunchDrift * s) + vector.create(0, force * p.LaunchLift * s, 0)
	elseif reaction == "Flinch" and airborne then
		return away * (p.AirDrift * s) + vector.create(0, p.AirLift * s, 0)
	end
	return nil
end

-- 攻撃を受けた体の初速（initialVelocity に、受ける側がのけぞらない状態かを合わせたもの）。軌道を作らないなら nil で、
-- 飛んでいれば今の軌道のまま続ける。airborne は受ける側が空中にいるか、noFlinch はのけぞらない状態（秘計の鬼神化の上忍と首領）か。
-- 吹き飛びと打ち上げは、のけぞらない状態でも空中でも軌道を作る（やり直す）。空中でののけぞりの攻撃（通常の当たり）は、のけぞる体
-- だけ浮かせ直し、のけぞらない体は浮かせ直さない（#99 の PM判断 2026-10-28「鬼神化中の上忍・首領は空中でも通常Flinchで
-- 浮かせ直さない」「現在の軌道を強制終了させず、そのまま継続させる」。前は、のけぞらない状態を見る前に初速を決め、空中で浮かせ直した）
function Trajectory.hitVelocity(
	reaction: Config.Reaction,
	direction: vector,
	force: number,
	airborne: boolean,
	noFlinch: boolean,
	scale: number?,
	params: Params?
): vector?
	return Trajectory.initialVelocity(reaction, direction, force, airborne and not noFlinch, scale, params)
end

-- 位置 origin から初速 velocity で飛び始める軌道
function Trajectory.new(origin: vector, velocity: vector, params: Params?): Trajectory
	local p = params or Config.EnemyReaction
	return { origin = origin, velocity = velocity, gravity = p.Gravity }
end

-- 飛び始めてから elapsed 秒後の位置
function Trajectory.positionAt(trajectory: Trajectory, elapsed: number): vector
	local t = math.max(elapsed, 0)
	local drop = 0.5 * trajectory.gravity * t * t
	return trajectory.origin + trajectory.velocity * t - vector.create(0, drop, 0)
end

-- 飛び始めてから elapsed 秒後の速さ
function Trajectory.velocityAt(trajectory: Trajectory, elapsed: number): vector
	local t = math.max(elapsed, 0)
	return trajectory.velocity - vector.create(0, trajectory.gravity * t, 0)
end

-- 落ちている途中で高さが groundY 以下になったか（着地したか）。上っている間は地面より下でも着地しない
function Trajectory.hasLanded(trajectory: Trajectory, elapsed: number, groundY: number): boolean
	if Trajectory.velocityAt(trajectory, elapsed).y > 0 then
		return false
	end
	return Trajectory.positionAt(trajectory, elapsed).y <= groundY
end

-- 高さ groundY の平らな地面に着地するまでの秒数。重力が無いなど、着地しなければ nil
function Trajectory.landingTime(trajectory: Trajectory, groundY: number): number?
	local g = trajectory.gravity
	local vy = trajectory.velocity.y
	local height = trajectory.origin.y - groundY
	if g <= 0 then
		return nil
	end
	-- height + vy t - g t² / 2 = 0 の大きい方の解
	local discriminant = vy * vy + 2 * g * height
	if discriminant < 0 then
		return nil
	end
	local t = (vy + math.sqrt(discriminant)) / g
	return if t >= 0 then t else nil
end

-- 飛んでいる途中で当たった面の扱い。normalY は面の向きの上向きの成分、rock は地面に数えない物（落石の岩）か、
-- floorNormalY は床とみなす面の向きの上向きの成分の下限
function Trajectory.contactOf(normalY: number, rock: boolean, floorNormalY: number): Contact
	if normalY >= floorNormalY then
		return if rock then "RockTop" else "Land"
	end
	return if rock then "RockWall" else "Wall"
end

-- 岩から離れる水平の向き（単位ベクトル）。当たった面の向き normal の水平の成分を使い、それが短ければ（頂の真上）来た向き
-- heading の逆、それも短ければ（真上から落ちてきた）fallback（攻撃元の方）。どれも決まらなければ 0
function Trajectory.awayFrom(normal: vector, heading: vector, fallback: vector): vector
	for _, candidate in { normal, -heading, fallback } do
		local flat = vector.create(candidate.x, 0, candidate.z)
		if vector.magnitude(flat) >= FLAT_MIN then
			return vector.normalize(flat)
		end
	end
	return ZERO
end

-- 面に当たったときに滑らせ直す速さ。面の向き normal へ向かう速さを消して面に沿わせ、away と minAway を渡すと away へ
-- 向かう水平の速さを minAway 以上にする（岩の頂に止まらずに滑り落ちる）。最後に maxSpeed で打ち切る
function Trajectory.slideVelocity(
	velocity: vector,
	normal: vector,
	maxSpeed: number,
	away: vector?,
	minAway: number?
): vector
	local into = vector.dot(velocity, normal)
	local along = if into < 0 then velocity - normal * into else velocity
	if away and minAway then
		local out = vector.dot(along, away)
		if out < minAway then
			along += away * (minAway - out)
		end
	end
	if vector.magnitude(along) > maxSpeed then
		along = vector.normalize(along) * maxSpeed
	end
	return along
end

return Trajectory
