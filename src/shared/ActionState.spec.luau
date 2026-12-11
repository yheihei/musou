--!strict
local ActionState = require("./ActionState")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 攻撃は 0.5 秒で終わり、0.3 秒から次を受け付ける
local ATTACK: ActionState.Timeline = { Startup = 0.1, Active = 0.1, Recovery = 0.3, CancelFrom = 0.3, Advance = 0 }
local CHARGE: ActionState.Timeline = { Startup = 0.2, Active = 0.2, Recovery = 0.6, CancelFrom = 1, Advance = 0 }
local OUGI: ActionState.Timeline =
	{ Startup = 0, Active = 1, Recovery = 0, CancelFrom = 1, Advance = 0, Interrupt = true }
local HIRUMI: ActionState.Timeline = { Startup = 0, Active = 0, Recovery = 0.4, CancelFrom = 0.4, Advance = 0 }
local BUFFER_TIME = 0.4

local timelines: { [string]: ActionState.Timeline } = {
	Attack = ATTACK,
	ChargeKogeki = CHARGE,
	Ougi = OUGI,
}
local function timelineOf(action: string): ActionState.Timeline?
	return timelines[action]
end

local function step(state: ActionState.State, now: number, input: string?): (ActionState.State, string?)
	return ActionState.step(state, now, input, timelineOf, BUFFER_TIME)
end

test("待機中の入力はすぐにその行動を始める", function()
	local state, started = step(ActionState.new(), 10, "Attack")
	expect(started).toBe("Attack")
	expect(state.action).toBe("Attack")
	expect(state.startedAt).toBe(10)
end)

test("キャンセル受付の前の入力は始めず、受付の後の入力はすぐに始める", function()
	local state = step(ActionState.new(), 0, "Attack")
	local before, startedBefore = step(state, 0.29, "ChargeKogeki")
	expect(startedBefore).toBe(nil)
	expect(before.action).toBe("Attack")

	local after, startedAfter = step(state, 0.3, "ChargeKogeki")
	expect(startedAfter).toBe("ChargeKogeki")
	expect(after.action).toBe("ChargeKogeki")
	expect(after.startedAt).toBe(0.3)
end)

test("受付の前の入力は先行入力になり、受付が始まった時点で1回だけ始める", function()
	local state = step(ActionState.new(), 0, "Attack")
	state = step(state, 0.1, "Attack")
	expect(state.buffered).toBe("Attack")

	local started
	state, started = step(state, 0.2)
	expect(started).toBe(nil)
	state, started = step(state, 0.3)
	expect(started).toBe("Attack")
	expect(state.startedAt).toBe(0.3)
	expect(state.buffered).toBe(nil)
	state, started = step(state, 0.31)
	expect(started).toBe(nil)
end)

test("先行入力は BufferTime を過ぎると捨てる", function()
	local state = step(ActionState.new(), 0, "ChargeKogeki")
	state = step(state, 0.1, "Attack")
	local later, started = step(state, 1)
	expect(started).toBe(nil)
	expect(later.buffered).toBe(nil)
end)

test("行動は発生・持続・硬直を合わせた時間で終わり、待機に戻る", function()
	expect(ActionState.duration(ATTACK)).toBeNear(0.5)
	local state = step(ActionState.new(), 0, "Attack")
	expect(step(state, 0.49).action).toBe("Attack")
	expect(step(state, 0.5).action).toBe(nil)
end)

test("始められない行動の入力は捨てる", function()
	local state, started = step(ActionState.new(), 0, "Jump")
	expect(started).toBe(nil)
	expect(state.action).toBe(nil)
	expect(state.buffered).toBe(nil)
end)

test("被弾で今の行動と先行入力を捨てて中断する", function()
	local state = step(ActionState.new(), 0, "ChargeKogeki")
	state = step(state, 0.1, "Attack")
	local hit = ActionState.interrupt("Hirumi", 0.2, HIRUMI)
	expect(hit.action).toBe("Hirumi")
	expect(hit.buffered).toBe(nil)
	-- のけぞりの間の入力は先行入力になり、のけぞりが明けてから始まる
	local during = step(hit, 0.3, "Attack")
	expect(during.action).toBe("Hirumi")
	local _, started = step(during, 0.61)
	expect(started).toBe("Attack")
end)

test("続きのある行動は、終わった時点で続きの行動を始める", function()
	local down: ActionState.Timeline =
		{ Startup = 0, Active = 0, Recovery = 0.8, CancelFrom = 0.8, Advance = 0, Next = "GetUp" }
	local getUp: ActionState.Timeline = { Startup = 0, Active = 0, Recovery = 0.5, CancelFrom = 0.5, Advance = 0 }
	local function chainOf(action: string): ActionState.Timeline?
		if action == "GetUp" then
			return getUp
		end
		return timelines[action]
	end
	local state = ActionState.interrupt("Down", 0, down)
	local during, startedDuring = ActionState.step(state, 0.79, nil, chainOf, BUFFER_TIME)
	expect(startedDuring).toBe(nil)
	expect(during.action).toBe("Down")

	-- ダウンの間の入力は、起き上がりより後に回る
	local buffered = ActionState.step(state, 0.7, "Attack", chainOf, BUFFER_TIME)
	local next, started = ActionState.step(buffered, 0.8, nil, chainOf, BUFFER_TIME)
	expect(started).toBe("GetUp")
	expect(next.action).toBe("GetUp")
	expect(next.startedAt).toBe(0.8)
	local later, startedLater = ActionState.step(next, 1.3, "Attack", chainOf, BUFFER_TIME)
	expect(startedLater).toBe("Attack")
	expect(later.action).toBe("Attack")
end)

test("押している間だけ続く行動は、離すと待機に戻り、先行入力なら捨てる", function()
	local guard: ActionState.Timeline = { Startup = 0, Active = math.huge, Recovery = 0, CancelFrom = 0, Advance = 0 }
	local function withGuard(action: string): ActionState.Timeline?
		if action == "Guard" then
			return guard
		end
		return timelines[action]
	end
	local state = ActionState.step(ActionState.new(), 0, "Guard", withGuard, BUFFER_TIME)
	expect(state.action).toBe("Guard")
	-- 離すまでは続く
	expect(ActionState.step(state, 100, nil, withGuard, BUFFER_TIME).action).toBe("Guard")
	expect(ActionState.finish(state, "Guard").action).toBe(nil)

	-- 攻撃の受付の前に押したガードは先行入力になり、離すと捨てる
	local attacking = ActionState.step(ActionState.new(), 0, "Attack", withGuard, BUFFER_TIME)
	local buffered = ActionState.step(attacking, 0.1, "Guard", withGuard, BUFFER_TIME)
	expect(buffered.buffered).toBe("Guard")
	local released = ActionState.finish(buffered, "Guard")
	expect(released.action).toBe("Attack")
	expect(released.buffered).toBe(nil)
	expect(buffered.buffered).toBe("Guard")

	-- 受付の後の攻撃はガードから始められる
	local _, started = ActionState.step(state, 1, "Attack", withGuard, BUFFER_TIME)
	expect(started).toBe("Attack")
end)

test("discard は先行入力だけを捨て、今の行動は続ける", function()
	local state = step(ActionState.new(), 0, "Attack")
	state = step(state, 0.1, "Attack")
	expect(ActionState.discard(state, "ChargeKogeki")).toBe(state)
	local dropped = ActionState.discard(state, "Attack")
	expect(dropped.action).toBe("Attack")
	expect(dropped.startedAt).toBe(0)
	expect(dropped.buffered).toBe(nil)
	expect(state.buffered).toBe("Attack")
end)

test("攻撃の速さで時間を割り、前進量はそのまま", function()
	local timeline: ActionState.Timeline = {
		Startup = 0.1,
		Active = 0.2,
		Recovery = 0.4,
		CancelFrom = 0.5,
		Advance = 2,
		Hits = {
			{
				Shape = { Kind = "Sphere", Radius = 5 },
				Power = 1,
				Reaction = "Flinch",
				Knockback = 0,
				Delay = 0.1,
				Repeat = 2,
				Interval = 0.05,
			},
		},
	}
	local slow = ActionState.scale(timeline, 0.8)
	expect(slow.Startup).toBeNear(0.125)
	expect(ActionState.duration(slow)).toBeNear(0.7 / 0.8)
	expect(slow.CancelFrom).toBeNear(0.625)
	expect(slow.Advance).toBe(2)
	local hit = (slow.Hits :: { any })[1]
	expect(hit.Delay).toBeNear(0.125)
	expect(hit.Interval).toBeNear(0.0625)
	-- 元の表は書き換えない
	expect(timeline.Startup).toBe(0.1)
	expect(((timeline.Hits :: { any })[1]).Delay).toBe(0.1)
	expect(ActionState.scale(timeline, 1)).toBe(timeline)
	local withFrom = table.clone(timeline)
	withFrom.AdvanceFrom = 0.24
	expect(ActionState.scale(withFrom, 0.8).AdvanceFrom).toBeNear(0.3)
	expect(ActionState.scale(timeline, 0.8).AdvanceFrom).toBe(nil)
end)

test("判定は発生から Delay 秒後に出て、繰り返す判定は Interval ごとに並ぶ", function()
	local timeline: ActionState.Timeline = {
		Startup = 0.1,
		Active = 0.5,
		Recovery = 0.2,
		CancelFrom = 0.8,
		Advance = 0,
		Hits = {
			{
				Shape = { Kind = "Sphere", Radius = 5 },
				Power = 2,
				Reaction = "Knockback",
				Knockback = 30,
				Delay = 0.4,
			},
			{
				Shape = { Kind = "Sphere", Radius = 3 },
				Power = 0.5,
				Reaction = "Flinch",
				Knockback = 0,
				Repeat = 3,
				Interval = 0.1,
			},
		},
	}
	local times = {}
	local powers = {}
	for _, scheduled in ActionState.hits(timeline) do
		table.insert(times, math.floor(scheduled.at * 100 + 0.5) / 100)
		table.insert(powers, scheduled.hit.Power)
	end
	expect(times).toEqual({ 0.1, 0.2, 0.3, 0.5 })
	expect(powers).toEqual({ 0.5, 0.5, 0.5, 2 })
	expect(#ActionState.hits(ATTACK)).toBe(0)
end)

test("引数の状態は書き換えない", function()
	local state = ActionState.new()
	step(state, 0, "Attack")
	expect(state.action).toBe(nil)
	local attacking = step(state, 0, "Attack")
	step(attacking, 0.1, "Attack")
	expect(attacking.buffered).toBe(nil)
end)

test(
	"延ばしたのけぞりの終わりは、始め直しより遅いときだけ返す（#108 の連続の型）",
	function()
		local flinch = ActionState.interrupt("Flinch", 10, HIRUMI)
		-- 延ばしていないのけぞりは、始め直した方が遅く終わる
		expect(ActionState.nobashitaOwari(flinch, "Flinch", 10.1, HIRUMI)).toBe(nil)
		expect(ActionState.nobashitaOwari(flinch, "Flinch", 10, HIRUMI)).toBe(nil)
		-- 次の判定まで 1.05 秒に延ばした。途中で別の当たりを受けても、始めから 1.05 秒より縮めない
		local nobashita = table.clone(flinch)
		local timeline = table.clone(HIRUMI)
		timeline.Recovery = 1.05
		timeline.CancelFrom = 1.05
		nobashita.timeline = timeline
		expect(ActionState.nobashitaOwari(nobashita, "Flinch", 10.2, HIRUMI)).toBe(11.05)
		-- 始め直した方が遅ければ見ない
		expect(ActionState.nobashitaOwari(nobashita, "Flinch", 10.9, HIRUMI)).toBe(nil)
		-- ほかの行動と待機は見ない
		expect(ActionState.nobashitaOwari(nobashita, "Down", 10.2, HIRUMI)).toBe(nil)
		expect(ActionState.nobashitaOwari(ActionState.new(), "Flinch", 10.2, HIRUMI)).toBe(nil)
	end
)

-- 押しっぱなしの送り直しと、離した知らせ（#88 の PM判断 2026-11-19 15:45）。攻撃は 0.3 秒から次を受け付ける
local function saisouStep(state: ActionState.State, now: number): (ActionState.State, string?)
	return ActionState.step(state, now, "Attack", timelineOf, BUFFER_TIME, true)
end

test("hanasu は、ほかの行動の先行入力と、先行入力の無い状態を変えない", function()
	local state = step(ActionState.new(), 0, "Attack")
	expect(ActionState.hanasu(state, "Attack")).toBe(state)
	-- 送り直しがチャージ攻撃の先行入力を上書きしない決まり（Actions.isSaisouMushi）の後も、チャージ攻撃は残る
	local charge = step(state, 0.1, "ChargeKogeki")
	expect(ActionState.hanasu(charge, "Attack")).toBe(charge)
	-- 送り直しの先行入力を、後から押したチャージ攻撃が上書きしたら、送り直しの印は消える
	local overwritten = step(saisouStep(state, 0.1), 0.15, "ChargeKogeki")
	expect(overwritten.buffered).toBe("ChargeKogeki")
	expect(overwritten.bufferedSaisou).toBe(nil)
	expect(ActionState.hanasu(overwritten, "Attack")).toBe(overwritten)
	expect(ActionState.hanasu(overwritten, "ChargeKogeki")).toBe(overwritten)
end)
