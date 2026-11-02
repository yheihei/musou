--!strict
local ActionState = require("./ActionState")
local Config = require("./Config")
local HitShape = require("./HitShape")
local Trajectory = require("./Trajectory")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local v = vector.create

-- Config.luau の値を調整してもテストが揺れないよう、重力と倍率を固定する
local PARAMS: Trajectory.Params = {
	Gravity = 100,
	KnockbackLift = 0.5,
	LaunchLift = 1,
	LaunchDrift = 0.1,
	AirLift = 20,
	AirDrift = 5,
	Flinch = 0.35,
	Down = 1,
	GetUp = 0.5,
	JoninScale = 0.5,
	FlinchPush = 0.5,
	JoninFlinchPush = 0.25,
	FlinchPushTime = 0.12,
	RockSlideOff = 10,
}

local EAST = v(1, 0, 0)

local function near(a: vector, b: vector)
	expect(a.x).toBeNear(b.x)
	expect(a.y).toBeNear(b.y)
	expect(a.z).toBeNear(b.z)
end

test("同じ初速なら、同じ経過時間で同じ位置を返す", function()
	local velocity = Trajectory.initialVelocity("Knockback", EAST, 40, false, 1, PARAMS) :: vector
	local a = Trajectory.new(v(0, 3, 0), velocity, PARAMS)
	local b = Trajectory.new(v(0, 3, 0), velocity, PARAMS)
	for _, t in { 0, 0.1, 0.25, 0.4 } do
		near(Trajectory.positionAt(a, t), Trajectory.positionAt(b, t))
	end
end)

test("位置は初速と重力で決まり、0 秒は飛び始めた位置", function()
	local trajectory = Trajectory.new(v(1, 2, 3), v(10, 20, 0), PARAMS)
	near(Trajectory.positionAt(trajectory, 0), v(1, 2, 3))
	-- 0.2 秒後: x = 1 + 10 × 0.2、y = 2 + 20 × 0.2 - 100 × 0.04 / 2
	near(Trajectory.positionAt(trajectory, 0.2), v(3, 4, 3))
	expect(Trajectory.velocityAt(trajectory, 0.2).y).toBeNear(0)
end)

test("吹き飛びは攻撃元から離れる向きへ飛び、少し浮く", function()
	local velocity = Trajectory.initialVelocity("Knockback", v(0, 5, -3), 40, false, 1, PARAMS) :: vector
	near(velocity, v(0, 20, -40))
end)

test("打ち上げは真上へ浮き、横へは少しだけ流れる", function()
	local velocity = Trajectory.initialVelocity("Launch", EAST, 50, false, 1, PARAMS) :: vector
	near(velocity, v(5, 50, 0))
end)

test("地上でののけぞりと反応の無い攻撃は軌道を作らない", function()
	expect(Trajectory.initialVelocity("Flinch", EAST, 8, false, 1, PARAMS)).toBe(nil)
	expect(Trajectory.initialVelocity("None", EAST, 8, true, 1, PARAMS)).toBe(nil)
	expect(Trajectory.initialVelocity("Knockback", EAST, 0, false, 1, PARAMS)).toBe(nil)
end)

test("打ち上げた敵に追撃すると、その位置から浮き直す", function()
	local launched =
		Trajectory.new(v(0, 0, 0), Trajectory.initialVelocity("Launch", EAST, 50, false, 1, PARAMS) :: vector, PARAMS)
	-- 頂点を過ぎて落ち始めたところで、のけぞりの攻撃を当てる
	local hitAt = 0.7
	expect(Trajectory.velocityAt(launched, hitAt).y < 0).toBe(true)
	local position = Trajectory.positionAt(launched, hitAt)
	local juggle =
		Trajectory.new(position, Trajectory.initialVelocity("Flinch", EAST, 8, true, 1, PARAMS) :: vector, PARAMS)
	near(Trajectory.positionAt(juggle, 0), position)
	expect(Trajectory.velocityAt(juggle, 0).y > 0).toBe(true)
	expect(Trajectory.positionAt(juggle, 0.1).y > position.y).toBe(true)
end)

-- 平らな地面（高さ 0）から打ち上げた上忍（反応を弱める倍率 JoninScale）に、hitTimes の時刻ごとにのけぞりの攻撃（通常の当たり）を
-- 当てたときの、着地する時刻。Hanno と同じく、空中にいる間の当たりだけ hitVelocity で軌道をやり直し、着地した後の当たりは数えない。
-- noFlinch はのけぞらない状態（鬼神化）か
local function juggle(noFlinch: boolean, hitTimes: { number }): number
	local scale = PARAMS.JoninScale
	local launch = Trajectory.hitVelocity("Launch", EAST, 50, false, noFlinch, scale, PARAMS) :: vector
	local trajectory = Trajectory.new(v(0, 0, 0), launch, PARAMS)
	local startedAt = 0
	for _, at in hitTimes do
		if Trajectory.hasLanded(trajectory, at - startedAt, 0) then
			break
		end
		local velocity = Trajectory.hitVelocity("Flinch", EAST, 0, true, noFlinch, scale, PARAMS)
		if velocity then
			trajectory = Trajectory.new(Trajectory.positionAt(trajectory, at - startedAt), velocity, PARAMS)
			startedAt = at
		end
	end
	return startedAt + (Trajectory.landingTime(trajectory, 0) :: number)
end

test(
	"鬼神化の上忍は、空中でのけぞりの攻撃を受けても浮かせ直さず、打ち上げの軌道のまま同じ時刻に着地する（#99 の PM判断 2026-10-28）",
	function()
		expect(Trajectory.hitVelocity("Flinch", EAST, 0, true, true, PARAMS.JoninScale, PARAMS)).toBe(nil)
		-- 打ち上げの上向きの初速 25（50 × 0.5）、重力 100 なので 0.5 秒で着地する。落ち始めた 0.35 秒に当てても変わらない
		expect(juggle(true, {})).toBeNear(0.5)
		expect(juggle(true, { 0.35 })).toBeNear(0.5)
		-- 0.1 秒ごとに当て続けても、浮かせ続けられない（雑兵の通常の当たりで将を空中に留め続けない）
		local renda = {}
		for i = 1, 10 do
			table.insert(renda, i * 0.1)
		end
		expect(juggle(true, renda)).toBeNear(0.5)
	end
)

test(
	"鬼神化していない上忍は、今までどおり空中でのけぞりの攻撃を受けると浮かせ直し、当て続ければ浮き続ける",
	function()
		near(
			Trajectory.hitVelocity("Flinch", EAST, 0, true, false, PARAMS.JoninScale, PARAMS) :: vector,
			v(PARAMS.AirDrift * PARAMS.JoninScale, PARAMS.AirLift * PARAMS.JoninScale, 0)
		)
		-- 0.35 秒に高さ 2.625 で上向きの初速 10 に浮かせ直し、そこから 0.35 秒で着地する
		expect(juggle(false, { 0.35 })).toBeNear(0.7)
		local renda = {}
		for i = 1, 10 do
			table.insert(renda, i * 0.1)
		end
		expect(juggle(false, renda) > 1).toBe(true)
	end
)

test(
	"吹き飛びと打ち上げは、鬼神化の体にも地上と空中の両方で軌道を作り、地上ののけぞりは鬼神化によらず軌道を作らない",
	function()
		local scale = PARAMS.JoninScale
		for _, airborne in { false, true } do
			for _, reaction in { "Knockback", "Launch" } :: { Config.Reaction } do
				local expected = Trajectory.initialVelocity(reaction, EAST, 40, airborne, scale, PARAMS) :: vector
				near(Trajectory.hitVelocity(reaction, EAST, 40, airborne, true, scale, PARAMS) :: vector, expected)
				near(Trajectory.hitVelocity(reaction, EAST, 40, airborne, false, scale, PARAMS) :: vector, expected)
			end
		end
		expect(Trajectory.hitVelocity("Flinch", EAST, 0, false, true, scale, PARAMS)).toBe(nil)
		expect(Trajectory.hitVelocity("Flinch", EAST, 0, false, false, scale, PARAMS)).toBe(nil)
		expect(Trajectory.hitVelocity("None", EAST, 0, true, false, scale, PARAMS)).toBe(nil)
	end
)

test("平らな地面では、初めと同じ高さに戻ったときに着地する", function()
	local trajectory = Trajectory.new(v(0, 0, 0), v(10, 20, 0), PARAMS)
	expect(Trajectory.landingTime(trajectory, 0) :: number).toBeNear(0.4)
	expect(Trajectory.hasLanded(trajectory, 0.39, 0)).toBe(false)
	expect(Trajectory.hasLanded(trajectory, 0.4, 0)).toBe(true)
end)

test("上っている間は地面より低くても着地しない（段差の手前で止まらない）", function()
	local trajectory = Trajectory.new(v(0, 0, 0), v(10, 20, 0), PARAMS)
	expect(Trajectory.hasLanded(trajectory, 0.05, 5)).toBe(false)
	-- 頂点（高さ 2）を過ぎて落ちてくると、高さ 1 の段の上に着地する
	expect(Trajectory.hasLanded(trajectory, 0.3, 1)).toBe(false)
	expect(Trajectory.hasLanded(trajectory, 0.35, 1)).toBe(true)
end)

test("高い段には早く、低い地面には遅く着地する", function()
	local trajectory = Trajectory.new(v(0, 0, 0), v(10, 20, 0), PARAMS)
	local flat = Trajectory.landingTime(trajectory, 0) :: number
	local step = Trajectory.landingTime(trajectory, 1) :: number
	local slope = Trajectory.landingTime(trajectory, -2) :: number
	expect(step < flat).toBe(true)
	expect(slope > flat).toBe(true)
end)

test("上忍は反応を弱める倍率で、下忍より短く飛ぶ", function()
	local function distance(scale: number): number
		local velocity = Trajectory.initialVelocity("Knockback", EAST, 40, false, scale, PARAMS) :: vector
		local trajectory = Trajectory.new(v(0, 0, 0), velocity, PARAMS)
		local landing = Trajectory.landingTime(trajectory, 0) :: number
		return Trajectory.positionAt(trajectory, landing).x
	end
	local genin = distance(1)
	local jonin = distance(PARAMS.JoninScale)
	expect(jonin < genin).toBe(true)
	expect(jonin).toBeNear(genin * PARAMS.JoninScale * PARAMS.JoninScale)
end)

-- 奥義の技を1体の敵に当て続けたときの、各判定の時刻での敵の高さを返す。最初の判定で浮く前提で、
-- 判定ごとに軌道をやり直す（EnemyService と同じ）。敵は高さ standHeight で立ち、地面は 0、技を出す人も同じ高さに立つ
local function simulate(
	timeline: Config.ActionTimeline,
	standHeight: number,
	scale: number,
	startX: number
): { { at: number, x: number, y: number, airborne: boolean } }
	local params = Config.EnemyReaction
	local direction = v(1, 0, 0)
	local result = {}
	local trajectory: Trajectory.Trajectory? = nil
	local startedAt = 0
	local position = v(startX, standHeight, 0)
	for _, scheduled in ActionState.hits(timeline) do
		local airborne = false
		local current = trajectory
		if current then
			local elapsed = scheduled.at - startedAt
			airborne = not Trajectory.hasLanded(current, elapsed, standHeight)
			position = if airborne
				then Trajectory.positionAt(current, elapsed)
				else v(position.x, standHeight, position.z)
		end
		table.insert(result, { at = scheduled.at, x = position.x, y = position.y, airborne = airborne })
		local hit = scheduled.hit
		local velocity = Trajectory.initialVelocity(hit.Reaction, direction, hit.Knockback, airborne, scale, params)
		if velocity then
			trajectory = Trajectory.new(position, velocity, params)
			startedAt = scheduled.at
		end
	end
	return result
end

-- 足もとの半球の判定（足もとは原点、地面は 0）。敵の中心が (x, y) にいて、体の水平の半径が radius なら当たるか
local function hankyuNiHairu(shape: Config.ShapeDef, x: number, y: number, radius: number): boolean
	local origin: HitShape.Origin = { position = v(0, 0, 0), look = v(0, 0, -1) }
	local inside = HitShape.test(HitShape.fromDef(shape, Config.Hitbox.Height), origin, v(x, y, 0), radius)
	return inside
end

-- 足もとの半径 hankei の半球に、高さ standHeight で立つ敵が当たる一番遠い水平の距離
local function fuchiOf(hankei: number, standHeight: number, radius: number): number
	local soto = hankei + radius
	return math.sqrt(soto * soto - standHeight * standHeight)
end

test(
	"無刀取りの連斬と最後の一撃は、打ち上げた敵が半球の外へ抜けず、段数のすべてが空中の敵に届く",
	function()
		local timeline = Config.Ougi.Timelines.MutoDori
		local hits = timeline.Hits :: { Config.HitDef }
		local launch, ren, shime = hits[1], hits[2], hits[3]
		-- 下忍（立つ高さ 3）と、反応を弱める上忍（立つ高さ 4.2）を、すぐそばと打ち上げの半球の縁に置く。体の半径は 0〜2 で確かめる
		for _, radius in { 0, 1, 2 } do
			local launchRadius = launch.Shape.Radius :: number
			local cases = {
				{ standHeight = 3, scale = 1, startX = 2 },
				{ standHeight = 3, scale = 1, startX = fuchiOf(launchRadius, 3, radius) },
				{ standHeight = 4.2, scale = Config.EnemyReaction.JoninScale, startX = 2 },
				{
					standHeight = 4.2,
					scale = Config.EnemyReaction.JoninScale,
					startX = fuchiOf(launchRadius, 4.2, radius),
				},
			}
			for _, case in cases do
				local results = simulate(timeline, case.standHeight, case.scale, case.startX)
				-- 打ち上げ 1 回、連斬 Repeat 回、最後の一撃 1 回
				expect(#results).toBe(1 + (ren.Repeat or 1) + 1)
				expect(hankyuNiHairu(launch.Shape, results[1].x, results[1].y, radius)).toBe(true)
				for index = 2, #results do
					local item = results[index]
					expect(item.airborne).toBe(true)
					local shape = if index == #results then shime.Shape else ren.Shape
					expect(hankyuNiHairu(shape, item.x, item.y, radius)).toBe(true)
				end
			end
		end
	end
)

test(
	"無刀取りの打ち上げの外の敵は、押し戻されずに地上で連斬と最後の一撃を全部受ける",
	function()
		local timeline = Config.Ougi.Timelines.MutoDori
		local hits = timeline.Hits :: { Config.HitDef }
		local launch, ren, shime = hits[1], hits[2], hits[3]
		expect(ren.Reaction).toBe("Flinch")
		expect(ren.Oshi).toBe(0)
		-- ドームの縁の敵は打ち上げに当たらず、連斬と最後の一撃の半径の中にいる
		for _, radius in { 0, 1, 2 } do
			local x = fuchiOf(ren.Shape.Radius :: number, 3, radius) - 0.01
			expect(hankyuNiHairu(launch.Shape, x, 3, radius)).toBe(false)
			expect(hankyuNiHairu(ren.Shape, x, 3, radius)).toBe(true)
			expect(hankyuNiHairu(shime.Shape, x, 3, radius)).toBe(true)
		end
		-- 打ち上げの判定は連斬より小さい（打ち上げをドーム全部に広げると、縁の敵が外へ流れて連斬が空振りする）
		expect((launch.Shape.Radius :: number) < (ren.Shape.Radius :: number)).toBe(true)
	end
)

-- 落石の岩（#99 の PM判断 2026-10-23「永続落石を抜けない」）。岩は地面 0 から高さ IWA_TAKASA までの切り立った円柱の上に、
-- 同じ半径の球の頂を載せた形（RakusekiService と同じ作り。球の下半分は柱の中）。Hanno と同じ手順で1フレームずつ動かす
local FLOOR_NORMAL_Y = 0.7
local SURFACE_GAP = 0.05
local MAX_SLIDE_SPEED = 150
local IWA_RADIUS = 7
local IWA_TAKASA = 15
local BODY_RADIUS = 2
local DT = 1 / 60

type Atari = { position: vector, normal: vector, distance: number, rock: boolean }

-- 線分 origin → origin + direction が、岩（頂の球の上半分・柱の側面）か地面（高さ 0）に最初に当たる所
local function castIwa(origin: vector, direction: vector): Atari?
	local best: Atari? = nil
	local function consider(t: number, normal: vector, rock: boolean)
		if t >= 0 and t <= 1 and (best == nil or t < (best :: Atari).distance) then
			best = { position = origin + direction * t, normal = normal, distance = t, rock = rock }
		end
	end
	-- 頂の球
	local center = v(0, IWA_TAKASA, 0)
	local offset = origin - center
	local a = vector.dot(direction, direction)
	local b = 2 * vector.dot(direction, offset)
	local c = vector.dot(offset, offset) - IWA_RADIUS * IWA_RADIUS
	local disc = b * b - 4 * a * c
	if a > 1e-12 and disc >= 0 then
		local t = (-b - math.sqrt(disc)) / (2 * a)
		local point = origin + direction * t
		if point.y >= IWA_TAKASA then
			consider(t, vector.normalize(point - center), true)
		end
	end
	-- 柱の側面
	local ah = direction.x * direction.x + direction.z * direction.z
	local bh = 2 * (origin.x * direction.x + origin.z * direction.z)
	local ch = origin.x * origin.x + origin.z * origin.z - IWA_RADIUS * IWA_RADIUS
	local disch = bh * bh - 4 * ah * ch
	if ah > 1e-12 and disch >= 0 then
		local t = (-bh - math.sqrt(disch)) / (2 * ah)
		local point = origin + direction * t
		if point.y >= 0 and point.y < IWA_TAKASA then
			consider(t, vector.normalize(v(point.x, 0, point.z)), true)
		end
	end
	-- 地面
	if origin.y > 0 and origin.y + direction.y <= 0 then
		consider(origin.y / -direction.y, v(0, 1, 0), false)
	end
	return best
end

-- 体の中心が岩の中に入り込んだ深さ（入っていなければ 0 以下）
local function depthInIwa(position: vector): number
	local flat = math.sqrt(position.x * position.x + position.z * position.z)
	if position.y < IWA_TAKASA then
		return IWA_RADIUS - flat
	end
	return IWA_RADIUS - vector.magnitude(position - v(0, IWA_TAKASA, 0))
end

-- start から初速 velocity で飛ばし、着地した位置（3 秒たっても着地しなければ nil）と、岩に入り込んだ一番深い深さを返す。
-- 攻撃元は -Z の側（fallback）
local function flyAtIwa(start: vector, velocity: vector, minAway: number?): (vector?, number)
	local trajectory = Trajectory.new(start, velocity, PARAMS)
	local startedAt = 0
	local from = start
	local deepest = depthInIwa(start)
	for frame = 1, math.floor(3 / DT) do
		local now = frame * DT
		local position = Trajectory.positionAt(trajectory, now - startedAt)
		local current = Trajectory.velocityAt(trajectory, now - startedAt)
		local step = position - from
		local hit = castIwa(from, step)
		if hit then
			local contact = Trajectory.contactOf(hit.normal.y, hit.rock, FLOOR_NORMAL_Y)
			if contact == "Land" then
				return hit.position, deepest
			end
			local heading = vector.normalize(step)
			local away = Trajectory.awayFrom(hit.normal, heading, v(0, 0, -1))
			from = if contact == "RockWall"
				then hit.position + away * BODY_RADIUS
				else hit.position + hit.normal * SURFACE_GAP
			local along = Trajectory.slideVelocity(
				current,
				hit.normal,
				MAX_SLIDE_SPEED,
				if contact == "RockTop" then away else nil,
				minAway
			)
			trajectory = Trajectory.new(from, along, PARAMS)
			startedAt = now
		else
			from = position
		end
		deepest = math.max(deepest, depthInIwa(from))
	end
	return nil, deepest
end

test("落石の岩には着地せず、切り立った面は壁、上を向いた面は頂として扱う", function()
	expect(Trajectory.contactOf(1, false, FLOOR_NORMAL_Y)).toBe("Land")
	expect(Trajectory.contactOf(0.2, false, FLOOR_NORMAL_Y)).toBe("Wall")
	expect(Trajectory.contactOf(-1, false, FLOOR_NORMAL_Y)).toBe("Wall")
	expect(Trajectory.contactOf(0, true, FLOOR_NORMAL_Y)).toBe("RockWall")
	expect(Trajectory.contactOf(0.69, true, FLOOR_NORMAL_Y)).toBe("RockWall")
	expect(Trajectory.contactOf(0.7, true, FLOOR_NORMAL_Y)).toBe("RockTop")
	expect(Trajectory.contactOf(1, true, FLOOR_NORMAL_Y)).toBe("RockTop")
end)

test(
	"岩から離れる向きは面の向きの水平の成分、頂の真上なら来た向きの逆、真上から落ちたら攻撃元の方",
	function()
		near(Trajectory.awayFrom(v(0.6, 0.8, 0), v(1, 0, 0), v(0, 0, -1)), v(1, 0, 0))
		near(Trajectory.awayFrom(v(0, 0, -1), v(0, 0, 1), v(1, 0, 0)), v(0, 0, -1))
		-- 頂の真上の面（水平の成分がほとんど無い）は、来た向き（+X）の逆へ
		near(Trajectory.awayFrom(v(0.01, 1, 0), v(0.6, -0.8, 0), v(0, 0, -1)), v(-1, 0, 0))
		-- 真上から落ちてきたら、攻撃元の方（fallback）へ
		near(Trajectory.awayFrom(v(0, 1, 0), v(0, -1, 0), v(0, 0, -1)), v(0, 0, -1))
		near(Trajectory.awayFrom(v(0, 1, 0), v(0, -1, 0), v(0, 1, 0)), v(0, 0, 0))
	end
)

test(
	"面に当たったら面へ向かう速さだけを消し、離れていく速さはそのまま、速すぎれば打ち切る",
	function()
		-- +X へ飛んで -X 向きの壁に当たる。横（Z）と上下の速さは残る
		near(Trajectory.slideVelocity(v(40, 10, 5), v(-1, 0, 0), 150), v(0, 10, 5))
		-- 面から離れていく速さは消さない
		near(Trajectory.slideVelocity(v(-3, -20, 0), v(-1, 0, 0), 150), v(-3, -20, 0))
		near(Trajectory.slideVelocity(v(300, 0, 400), v(-1, 0, 0), 150), v(0, 0, 150))
	end
)

test(
	"岩の頂では、岩から離れる水平の速さを下限まで足し、もう速ければそのまま",
	function()
		-- 真上から頂に落ちると、面に沿う速さが 0 になる。下限の 10 だけ外へ（-Z）向かわせる
		near(Trajectory.slideVelocity(v(0, -30, 0), v(0, 1, 0), 150, v(0, 0, -1), 10), v(0, 0, -10))
		near(Trajectory.slideVelocity(v(0, -30, 0), v(0, 1, 0), 150), v(0, 0, 0))
		-- 外へ 12 で流れていれば足さない
		local fast = Trajectory.slideVelocity(v(12, 0, 0), v(0, 1, 0), 150, v(1, 0, 0), 10)
		near(fast, v(12, 0, 0))
	end
)

test(
	"吹き飛ばして岩の柱に当てると、体の半径だけ手前で落ちて岩の前に倒れ、岩を抜けない",
	function()
		for _, height in { 3, 8, 14 } do
			local landed, deepest = flyAtIwa(v(-20, height, 0), v(50, 20, 1), 10)
			expect(landed ~= nil).toBe(true)
			local point = landed :: vector
			expect(point.y).toBeNear(0)
			-- 岩の手前（-X の側）の、岩の面から体の半径ほど離れた所に倒れる
			expect(point.x <= -IWA_RADIUS - BODY_RADIUS + 0.5).toBe(true)
			expect(point.x > -IWA_RADIUS - BODY_RADIUS - 3).toBe(true)
			expect(deepest <= 0.01).toBe(true)
		end
	end
)

test(
	"岩の頂の真上に落ちても乗ったまま止まらず、岩の外へ滑り落ちて着地する",
	function()
		local landed, deepest = flyAtIwa(v(0, 30, 0), v(0, 0, 0), 10)
		expect(landed ~= nil).toBe(true)
		local point = landed :: vector
		expect(point.y).toBeNear(0)
		expect(math.sqrt(point.x * point.x + point.z * point.z) >= IWA_RADIUS).toBe(true)
		-- 決まらない向きは攻撃元の方（-Z）へ落ちる
		expect(point.z < 0).toBe(true)
		expect(deepest <= 0.01).toBe(true)
		-- 岩から離れる速さの下限が無いと、頂に乗ったまま 3 秒たっても着地しない
		local stuck = flyAtIwa(v(0, 30, 0), v(0, 0, 0), nil)
		expect(stuck).toBe(nil)
	end
)

test("岩の近くで打ち上げて頂に落ちても、岩の中に入らず岩の外に着地する", function()
	for _, case in { { x = -12, vx = 10 }, { x = -9, vx = 6 }, { x = -10, vx = 14 } } do
		local landed, deepest = flyAtIwa(v(case.x, 3, 0.5), v(case.vx, 65, 0), 10)
		expect(landed ~= nil).toBe(true)
		local point = landed :: vector
		expect(math.sqrt(point.x * point.x + point.z * point.z) >= IWA_RADIUS).toBe(true)
		expect(deepest <= 0.01).toBe(true)
	end
end)
