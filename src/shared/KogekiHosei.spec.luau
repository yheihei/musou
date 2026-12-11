--!strict
local KogekiHosei = require("./KogekiHosei")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- PM判断の仮値（発生前 ±20 度、振り始めてから追加 ±10 度、横は1段 0.5 スタッド）
local STEER: KogekiHosei.Steer = { TurnBefore = 20, TurnAfter = 10, TurnSpeed = 400, Side = 0.5 }
local DT = 1 / 60

-- yaw の向きの入力（大きさ 1）
local function toward(yaw: number): KogekiHosei.Input
	local x, z = KogekiHosei.lookOf(yaw)
	return { x = x, z = z }
end

-- 段の始めの向きから見て右へ degrees 度の入力
local function rightOf(base: number, degrees: number): KogekiHosei.Input
	return toward(base - degrees)
end

-- seconds 秒、同じ入力で進めた状態と、横の速さ × 秒の和を返す
local function run(
	state: KogekiHosei.State,
	steer: KogekiHosei.Steer,
	seconds: number,
	input: KogekiHosei.Input?
): (KogekiHosei.State, number)
	local moved = 0
	local steps = math.round(seconds / DT)
	for _ = 1, steps do
		local side
		state, side = KogekiHosei.update(state, steer, DT, input)
		moved += side * DT
	end
	return state, moved
end

test("向きは CFrame.Angles(0, yaw, 0) と同じ（0 で -Z、90 で -X、右は look を右へ 90 度）", function()
	local x, z = KogekiHosei.lookOf(0)
	expect(x).toBeNear(0)
	expect(z).toBeNear(-1)
	x, z = KogekiHosei.lookOf(90)
	expect(x).toBeNear(-1)
	expect(z).toBeNear(0)
	local rx, rz = KogekiHosei.rightOf(0)
	expect(rx).toBeNear(1)
	expect(rz).toBeNear(0)
	expect(KogekiHosei.yawOf(-1, 0)).toBeNear(90)
	expect(KogekiHosei.yawOf(0, 1)).toBeNear(180)
end)

test("角度の差は (-180, 180] に収める", function()
	expect(KogekiHosei.angleDiff(170, -170)).toBeNear(-20)
	expect(KogekiHosei.angleDiff(-170, 170)).toBeNear(20)
	expect(KogekiHosei.angleDiff(180, 0)).toBeNear(180)
	expect(KogekiHosei.angleDiff(-180, 0)).toBeNear(180)
	expect(KogekiHosei.angleDiff(30, 400)).toBeNear(-10)
end)

test(
	"段の始めに方向を入れていれば、その向きへ選び直す（次の段の始めでも同じ）",
	function()
		local state = KogekiHosei.start(0, toward(-120), 0.06, 0.08)
		expect(state.yaw).toBeNear(-120)
		expect(state.base).toBeNear(-120)
		local reselect = KogekiHosei.turned(state)
		-- 右回りに 120 度
		expect(reselect).toBeNear(120)
		-- 次の段は、前の段の終わりの向きから選び直す
		local nextStep = KogekiHosei.start(state.yaw, toward(90), 0.06, 0.08)
		expect(nextStep.yaw).toBeNear(90)
	end
)

test("段の始めに方向を入れていなければ、それまでの向きのまま", function()
	local state = KogekiHosei.start(35, nil, 0.06, 0.08)
	expect(state.yaw).toBeNear(35)
	state = KogekiHosei.start(35, { x = 0.2, z = 0.1 }, 0.06, 0.08)
	expect(state.yaw).toBeNear(35)
end)

test("発生の前は段の始めの向きから TurnBefore 度までしか回らない", function()
	local state = KogekiHosei.start(0, nil, 0.2, 0.1)
	-- 真右へ入れ続ける
	state = run(state, STEER, 0.2, rightOf(0, 90))
	expect(state.swing == nil).toBe(true)
	expect(state.yaw).toBeNear(-20)
	local _, before = KogekiHosei.turned(state)
	expect(before).toBeNear(20)
end)

test("1フレームに回る量は TurnSpeed × dt まで（滑らかに回る）", function()
	local state = KogekiHosei.start(0, nil, 0.2, 0.1)
	local previous = state.yaw
	for _ = 1, 18 do
		state = KogekiHosei.update(state, STEER, DT, rightOf(0, 90))
		expect(math.abs(KogekiHosei.angleDiff(state.yaw, previous)) <= STEER.TurnSpeed * DT + 1e-9).toBe(true)
		previous = state.yaw
	end
end)

test("真横いっぱいに入れ続けると、持続の終わりでちょうど Side 動く", function()
	-- 向きを回さなければ、入力はずっと真横
	local noTurn = table.clone(STEER)
	noTurn.TurnBefore = 0
	noTurn.TurnAfter = 0
	local state = KogekiHosei.start(0, nil, 0.06, 0.08)
	local moved
	state, moved = run(state, noTurn, 0.5, rightOf(0, 90))
	expect(moved).toBeNear(STEER.Side)
	expect(state.sideUsed).toBeNear(STEER.Side)
end)

test(
	"前進の量は、フレームの長さによらず Advance（share を掛けた速さ × dt の和）",
	function()
		local speed = 1.5 / 0.14
		for _, hz in { 60, 15, 7 } do
			local state = KogekiHosei.start(0, nil, 0.06, 0.08)
			local advanced = 0
			while not KogekiHosei.isOver(state) do
				local next, _, share = KogekiHosei.update(state, STEER, 1 / hz, nil)
				state = next
				advanced += speed * share / hz
			end
			expect(advanced).toBeNear(1.5, 1e-6)
		end
	end
)

test("踏み込みは前の道の一番近い相手の手前で止まる", function()
	local fumikomi = { Tomari = 2.5, Haba = 4 }
	local function at(x: number, z: number, radius: number?)
		return { position = vector.create(x, 0, z), radius = radius }
	end
	-- 北（-z）を向いて原点に立つ
	local function of(targets)
		return KogekiHosei.fumikomiOf(3, 0, 0, 0, -1, targets, fumikomi)
	end
	expect(of({})).toBe(3)
	expect(of({ at(0, -20) })).toBe(3)
	-- 体の半径の分だけ手前で止まる
	expect(of({ at(0, -5) })).toBeNear(2.5)
	expect(of({ at(0, -5, 1) })).toBeNear(1.5)
	-- 一番近い相手で止まる
	expect(of({ at(0, -5), at(1, -4) })).toBeNear(1.5)
	-- 手前より近ければ進まない（後ろへは下がらない）
	expect(of({ at(0, -1) })).toBe(0)
	-- 後ろと横の相手は見ない
	expect(of({ at(0, 1) })).toBe(3)
	expect(of({ at(4.5, -3) })).toBe(3)
	expect(of({ at(4.5, -3, 1) })).toBeNear(0)
end)

test("前進は今の向きへ、横の速さは右へ足す", function()
	local x, z = KogekiHosei.velocity(0, 10, 0)
	expect(x).toBeNear(0)
	expect(z).toBeNear(-10)
	x, z = KogekiHosei.velocity(-20, 10, 0)
	local lx, lz = KogekiHosei.lookOf(-20)
	expect(x).toBeNear(lx * 10)
	expect(z).toBeNear(lz * 10)
	x, z = KogekiHosei.velocity(0, 10, 2)
	expect(x).toBeNear(2)
	expect(z).toBeNear(-10)
end)
