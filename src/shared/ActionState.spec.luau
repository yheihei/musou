--!strict
local ActionState = require("./ActionState")
local Config = require("./Config")
local KinkyuKaihi = require("./KinkyuKaihi")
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

test("先行入力は1つだけ持ち、後の入力で上書きする", function()
	local state = step(ActionState.new(), 0, "Attack")
	state = step(state, 0.1, "Attack")
	state = step(state, 0.15, "ChargeKogeki")
	local _, started = step(state, 0.3)
	expect(started).toBe("ChargeKogeki")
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

test("割り込める行動はキャンセル受付の前でも始める", function()
	local state = step(ActionState.new(), 0, "ChargeKogeki")
	local next, started = step(state, 0.1, "Ougi")
	expect(started).toBe("Ougi")
	expect(next.action).toBe("Ougi")
end)

test("割り込める行動も同じ行動には割り込まない", function()
	local state = step(ActionState.new(), 0, "Ougi")
	local next, started = step(state, 0.5, "Ougi")
	expect(started).toBe(nil)
	expect(next.startedAt).toBe(0)
end)

test("始められない行動の入力は捨てる", function()
	local state, started = step(ActionState.new(), 0, "Jump")
	expect(started).toBe(nil)
	expect(state.action).toBe(nil)
	expect(state.buffered).toBe(nil)
end)

test("先行入力が始められなくなっていたら捨てる", function()
	local canOugi = true
	local function gated(action: string): ActionState.Timeline?
		if action == "Ougi" and not canOugi then
			return nil
		end
		return timelines[action]
	end
	local state = ActionState.step(ActionState.new(), 0, "Ougi", gated, BUFFER_TIME)
	state = ActionState.step(state, 0.5, "Ougi", gated, BUFFER_TIME)
	expect(state.buffered).toBe("Ougi")
	canOugi = false
	local next, started = ActionState.step(state, 1, nil, gated, BUFFER_TIME)
	expect(started).toBe(nil)
	expect(next.buffered).toBe(nil)
	expect(next.action).toBe(nil)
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

test("続きの行動を始められないときは待機に戻る", function()
	local down: ActionState.Timeline =
		{ Startup = 0, Active = 0, Recovery = 0.8, CancelFrom = 0.8, Advance = 0, Next = "GetUp" }
	local state = ActionState.interrupt("Down", 0, down)
	local next, started = step(state, 0.8)
	expect(started).toBe(nil)
	expect(next.action).toBe(nil)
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

-- ガードを押している間だけガードを始められる（ActionService の timelineFor と同じ）
local GUARD: ActionState.Timeline = { Startup = 0, Active = math.huge, Recovery = 0, CancelFrom = 0, Advance = 0 }
local function guardOf(held: boolean): ActionState.TimelineOf
	return function(action: string): ActionState.Timeline?
		if action == "Guard" then
			return if held then GUARD else nil
		end
		return timelines[action]
	end
end

test(
	"ガードを押したまま、ガードで受けた硬直の間に押した通常攻撃は、ガードへ戻った後に始める（#56）",
	function()
		local guardHit = Config.Action.GuardHit
		local ends = ActionState.duration(guardHit)
		for _, held in { true, false } do
			local timelineOfGuard = guardOf(held)
			local hit = ActionState.interrupt("GuardHit", 0, guardHit)
			local buffered = ActionState.step(hit, 0.1, "Attack", timelineOfGuard, BUFFER_TIME)
			expect(buffered.buffered).toBe("Attack")
			local back, started = ActionState.step(buffered, ends, nil, timelineOfGuard, BUFFER_TIME)
			if held then
				-- 押したままならガードへ戻り、通常攻撃は捨てずに持つ
				expect(started).toBe("Guard")
				expect(back.action).toBe("Guard")
				expect(back.startedAt).toBe(ends)
				expect(back.buffered).toBe("Attack")
				expect(back.bufferedAt).toBe(0.1)
				local attacking, startedNext = ActionState.step(back, ends + 1 / 60, nil, timelineOfGuard, BUFFER_TIME)
				expect(startedNext).toBe("Attack")
				expect(attacking.action).toBe("Attack")
			else
				-- 離していれば硬直が明けた時点で通常攻撃を始める（今までどおり）
				expect(started).toBe("Attack")
				expect(back.action).toBe("Attack")
			end
		end
	end
)

test(
	"ガードを押したまま、緊急回避の間に押した通常攻撃は、ガードへ戻った後に始める（#56）",
	function()
		local kaihi = KinkyuKaihi.timeline(1)
		local ends = ActionState.duration(kaihi)
		local timelineOfGuard = guardOf(true)
		local dodging = ActionState.interrupt("KinkyuKaihi", 0, kaihi)
		local buffered = ActionState.step(dodging, ends - 0.1, "Attack", timelineOfGuard, BUFFER_TIME)
		local back, started = ActionState.step(buffered, ends, nil, timelineOfGuard, BUFFER_TIME)
		expect(started).toBe("Guard")
		expect(back.buffered).toBe("Attack")
		local _, startedNext = ActionState.step(back, ends + 1 / 60, nil, timelineOfGuard, BUFFER_TIME)
		expect(startedNext).toBe("Attack")
	end
)

test("続きと同じ行動の先行入力は捨て、続きの行動を始め直さない", function()
	local guardHit = Config.Action.GuardHit
	local ends = ActionState.duration(guardHit)
	local timelineOfGuard = guardOf(true)
	-- ガードで受けた硬直の間に離して押し直したガード
	local buffered =
		ActionState.step(ActionState.interrupt("GuardHit", 0, guardHit), 0.1, "Guard", timelineOfGuard, BUFFER_TIME)
	expect(buffered.buffered).toBe("Guard")
	local back, started = ActionState.step(buffered, ends, nil, timelineOfGuard, BUFFER_TIME)
	expect(started).toBe("Guard")
	expect(back.buffered).toBe(nil)
	local still, startedNext = ActionState.step(back, ends + 1 / 60, nil, timelineOfGuard, BUFFER_TIME)
	expect(startedNext).toBe(nil)
	expect(still.startedAt).toBe(ends)
end)

test(
	"持ち越した先行入力も BufferTime を過ぎると捨てる（ダウンの間の入力は起き上がりの後に出ない）",
	function()
		local down: ActionState.Timeline =
			{ Startup = 0, Active = 0, Recovery = 0.8, CancelFrom = 0.8, Advance = 0, Next = "GetUp" }
		local getUp: ActionState.Timeline = { Startup = 0, Active = 0, Recovery = 0.5, CancelFrom = 0.5, Advance = 0 }
		local function chainOf(action: string): ActionState.Timeline?
			if action == "GetUp" then
				return getUp
			end
			return timelines[action]
		end
		local buffered = ActionState.step(ActionState.interrupt("Down", 0, down), 0.7, "Attack", chainOf, BUFFER_TIME)
		local gettingUp = ActionState.step(buffered, 0.8, nil, chainOf, BUFFER_TIME)
		expect(gettingUp.action).toBe("GetUp")
		expect(gettingUp.buffered).toBe("Attack")
		local expired = ActionState.step(gettingUp, 1.11, nil, chainOf, BUFFER_TIME)
		expect(expired.action).toBe("GetUp")
		expect(expired.buffered).toBe(nil)
		local idle, started = ActionState.step(expired, 1.3, nil, chainOf, BUFFER_TIME)
		expect(started).toBe(nil)
		expect(idle.action).toBe(nil)
	end
)

-- ActionService の timelineFor と同じ決まり。ガードは押している間だけ始め、緊急回避は押している間の、
-- ガードとガードで受けた硬直の最中だけ受ける（KinkyuKaihi.isUketsuke に、状態遷移が渡すそのときの行動を渡す）。
-- airborne はガードを始められない空中の間（押したままでもガードへ戻らない）
type Kaihi = { held: boolean, airborne: boolean }
local function kaihiOf(input: Kaihi): ActionState.TimelineOf
	return function(action: string, state: ActionState.State?): ActionState.Timeline?
		if action == "Guard" then
			return if input.held and not input.airborne then GUARD else nil
		elseif action == "KinkyuKaihi" then
			if not KinkyuKaihi.isUketsuke(if state then state.action else nil, input.held) then
				return nil
			end
			return KinkyuKaihi.timeline(1)
		end
		return timelines[action] or (Config.Action :: any)[action]
	end
end

local GUARD_HIT = Config.Action.GuardHit
local GUARD_HIT_ENDS = ActionState.duration(GUARD_HIT)
local FRAME = 1 / 60

-- from から to まで 1/60 秒ごとに進め、始めた行動を順に返す
local function run(
	state: ActionState.State,
	from: number,
	to: number,
	timelineOfKaihi: ActionState.TimelineOf
): (ActionState.State, { string })
	local started = {}
	local t = from
	while t <= to + 1e-9 do
		local action
		state, action = ActionState.step(state, t, nil, timelineOfKaihi, Config.Action.BufferTime)
		if action then
			table.insert(started, action)
		end
		t += FRAME
	end
	return state, started
end

test(
	"ガードを押したまま、ガードで受けた硬直の間に入れた緊急回避は、先行入力にしてガードへ戻った後に1回だけ出す（#56）",
	function()
		local timelineOfKaihi = kaihiOf({ held = true, airborne = false })
		local hit = ActionState.interrupt("GuardHit", 0, GUARD_HIT)
		local buffered, started = ActionState.step(hit, 0.1, "KinkyuKaihi", timelineOfKaihi, Config.Action.BufferTime)
		-- 硬直の最中はまだ出さない（硬直は延びも縮みもしない）
		expect(started).toBe(nil)
		expect(buffered.action).toBe("GuardHit")
		expect(buffered.startedAt).toBe(0)
		expect(buffered.buffered).toBe("KinkyuKaihi")
		local back, chained = ActionState.step(buffered, GUARD_HIT_ENDS, nil, timelineOfKaihi, Config.Action.BufferTime)
		expect(chained).toBe("Guard")
		expect(back.buffered).toBe("KinkyuKaihi")
		local dodging, dodged =
			ActionState.step(back, GUARD_HIT_ENDS + FRAME, nil, timelineOfKaihi, Config.Action.BufferTime)
		expect(dodged).toBe("KinkyuKaihi")
		expect(dodging.buffered).toBe(nil)
		-- 回避が終わったらガードへ戻り、方向を入れ直さない限り（クライアントは入れ始めたときだけ送る）続けて出さない
		local after, list = run(dodging, GUARD_HIT_ENDS + 2 * FRAME, GUARD_HIT_ENDS + 3, timelineOfKaihi)
		expect(list).toEqual({ "Guard" })
		expect(after.action).toBe("Guard")
	end
)

test(
	"硬直が明けた瞬間（ガードへ戻る前）に届いた緊急回避は、ガードへ戻ってすぐに出す（#56）",
	function()
		local timelineOfKaihi = kaihiOf({ held = true, airborne = false })
		local hit = ActionState.interrupt("GuardHit", 0, GUARD_HIT)
		local next, started =
			ActionState.step(hit, GUARD_HIT_ENDS, "KinkyuKaihi", timelineOfKaihi, Config.Action.BufferTime)
		expect(started).toBe("KinkyuKaihi")
		expect(next.action).toBe("KinkyuKaihi")
	end
)

test(
	"ガードを離したら、ガードで受けた硬直の間に入れた緊急回避は出さない（#56）",
	function()
		local input = { held = true, airborne = false }
		local timelineOfKaihi = kaihiOf(input)
		local buffered = ActionState.step(
			ActionState.interrupt("GuardHit", 0, GUARD_HIT),
			0.05,
			"KinkyuKaihi",
			timelineOfKaihi,
			Config.Action.BufferTime
		)
		expect(buffered.buffered).toBe("KinkyuKaihi")
		-- ActionService の releaseGuard と同じく、離したら先行入力のガードと緊急回避を捨てる。硬直はそのまま
		input.held = false
		local released = ActionState.discard(ActionState.finish(buffered, "Guard"), "KinkyuKaihi")
		expect(released.action).toBe("GuardHit")
		expect(released.startedAt).toBe(0)
		expect(released.buffered).toBe(nil)
		local after, list = run(released, 0.1, 1, timelineOfKaihi)
		expect(list).toEqual({})
		expect(after.action).toBe(nil)

		-- 先行入力が残っていても、始める時点でガードを押していなければ始めずに捨てる
		local kept, listKept = run(buffered, 0.1, 1, timelineOfKaihi)
		expect(listKept).toEqual({})
		expect(kept.action).toBe(nil)
		expect(kept.buffered).toBe(nil)
	end
)

test(
	"押したままでもガードへ戻れなければ（空中など）、先行入力の緊急回避は始めずに捨てる",
	function()
		local input = { held = true, airborne = false }
		local timelineOfKaihi = kaihiOf(input)
		local buffered = ActionState.step(
			ActionState.interrupt("GuardHit", 0, GUARD_HIT),
			0.1,
			"KinkyuKaihi",
			timelineOfKaihi,
			Config.Action.BufferTime
		)
		input.airborne = true
		local after, list = run(buffered, 0.15, 1, timelineOfKaihi)
		expect(list).toEqual({})
		expect(after.action).toBe(nil)
		expect(after.buffered).toBe(nil)
	end
)

test(
	"ガードで受け直して硬直をやり直したら（被弾の中断）、先行入力の緊急回避は捨てる（#56）",
	function()
		local timelineOfKaihi = kaihiOf({ held = true, airborne = false })
		local buffered = ActionState.step(
			ActionState.interrupt("GuardHit", 0, GUARD_HIT),
			0.1,
			"KinkyuKaihi",
			timelineOfKaihi,
			Config.Action.BufferTime
		)
		expect(buffered.buffered).toBe("KinkyuKaihi")
		-- DamageService はガードで受け直すたびに ActionService.interrupt で硬直を始め直す
		local again = ActionState.interrupt("GuardHit", 0.2, GUARD_HIT)
		expect(again.buffered).toBe(nil)
		local after, list = run(again, 0.2 + FRAME, 1.5, timelineOfKaihi)
		expect(list).toEqual({ "Guard" })
		expect(after.action).toBe("Guard")
	end
)

test("先行入力の緊急回避も BufferTime を過ぎると捨てる", function()
	local timelineOfKaihi = kaihiOf({ held = true, airborne = false })
	-- 今の値は硬直（0.25 秒）が BufferTime（0.4 秒）より短く、硬直の間の入力は時間切れにならない
	expect(GUARD_HIT_ENDS < Config.Action.BufferTime).toBe(true)
	local short = 0.1
	local buffered =
		ActionState.step(ActionState.interrupt("GuardHit", 0, GUARD_HIT), 0.1, "KinkyuKaihi", timelineOfKaihi, short)
	local back, chained = ActionState.step(buffered, GUARD_HIT_ENDS, nil, timelineOfKaihi, short)
	expect(chained).toBe("Guard")
	expect(back.buffered).toBe(nil)
	local _, started = ActionState.step(back, GUARD_HIT_ENDS + FRAME, nil, timelineOfKaihi, short)
	expect(started).toBe(nil)
end)

test(
	"ガードで受けた硬直の間の緊急回避と通常攻撃は、先行入力の1つの枠で後の入力が勝つ（#56）",
	function()
		local timelineOfKaihi = kaihiOf({ held = true, airborne = false })
		local hit = ActionState.interrupt("GuardHit", 0, GUARD_HIT)
		local kaihiThenAttack = ActionState.step(
			ActionState.step(hit, 0.05, "KinkyuKaihi", timelineOfKaihi, Config.Action.BufferTime),
			0.1,
			"Attack",
			timelineOfKaihi,
			Config.Action.BufferTime
		)
		expect(kaihiThenAttack.buffered).toBe("Attack")
		local _, first = run(kaihiThenAttack, GUARD_HIT_ENDS, GUARD_HIT_ENDS + FRAME, timelineOfKaihi)
		expect(first).toEqual({ "Guard", "Attack" })

		local attackThenKaihi = ActionState.step(
			ActionState.step(hit, 0.05, "Attack", timelineOfKaihi, Config.Action.BufferTime),
			0.1,
			"KinkyuKaihi",
			timelineOfKaihi,
			Config.Action.BufferTime
		)
		expect(attackThenKaihi.buffered).toBe("KinkyuKaihi")
		local _, second = run(attackThenKaihi, GUARD_HIT_ENDS, GUARD_HIT_ENDS + FRAME, timelineOfKaihi)
		expect(second).toEqual({ "Guard", "KinkyuKaihi" })
	end
)

test(
	"ガードとガードで受けた硬直のほかの最中の緊急回避は、今までどおり先行入力にせず捨てる",
	function()
		local timelineOfKaihi = kaihiOf({ held = true, airborne = false })
		for _, case in
			{
				{ action = "Attack", timeline = ATTACK },
				{ action = "Flinch", timeline = Config.Action.Flinch },
				{ action = "KinkyuKaihi", timeline = KinkyuKaihi.timeline(1) },
			}
		do
			local state = ActionState.interrupt(case.action, 0, case.timeline)
			local next, started =
				ActionState.step(state, 0.05, "KinkyuKaihi", timelineOfKaihi, Config.Action.BufferTime)
			expect(started).toBe(nil)
			expect(next.buffered).toBe(nil)
		end
		-- ガードの最中は今までどおりすぐに出す
		local guarding = ActionState.step(ActionState.new(), 0, "Guard", timelineOfKaihi, Config.Action.BufferTime)
		local _, started = ActionState.step(guarding, 1, "KinkyuKaihi", timelineOfKaihi, Config.Action.BufferTime)
		expect(started).toBe("KinkyuKaihi")
	end
)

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

test("Config の行動のタイムラインは長さが正で、受付は行動の中にある", function()
	local all = {}
	for _, set in { Config.Bukishu.Shuriken, Config.Bukishu.Katana } do
		for _, timeline in set.Attack do
			table.insert(all, timeline)
		end
		for _, timeline in set.ChargeKogeki do
			table.insert(all, timeline)
		end
		table.insert(all, set.JumpAttack)
	end
	for _, timeline in Config.Ougi.Timelines do
		table.insert(all, timeline)
	end
	for _, name in { "Flinch", "Down", "GetUp", "GuardHit" } do
		table.insert(all, (Config.Action :: any)[name])
	end
	for _, timeline in all do
		expect(ActionState.duration(timeline) > 0).toBe(true)
		expect(timeline.CancelFrom >= 0).toBe(true)
		expect(timeline.CancelFrom <= ActionState.duration(timeline) + 1e-9).toBe(true)
	end
end)

test("被弾の反応の行動は、終わるまで次の行動を受け付けない", function()
	for _, name in { "Flinch", "Down", "GetUp", "GuardHit" } do
		local timeline = (Config.Action :: any)[name] :: ActionState.Timeline
		expect(timeline.CancelFrom).toBeNear(ActionState.duration(timeline))
	end
end)

test("奥義は攻撃の硬直にも割り込み、終わるまで次の行動を受け付けない", function()
	for _, timeline in Config.Ougi.Timelines do
		expect(timeline.Interrupt).toBe(true)
		expect(timeline.CancelFrom).toBeNear(ActionState.duration(timeline))
	end
end)

test("刃の火遁は前方の扇に多段で当たり、最後の一撃だけ吹き飛ばす", function()
	local hits = ActionState.hits(Config.Ougi.Timelines.Katon)
	expect(#hits > 2).toBe(true)
	for index, scheduled in hits do
		expect(scheduled.hit.Shape.Kind).toBe("Sector")
		expect((scheduled.hit.Shape.Angle :: number) < 180).toBe(true)
		expect(scheduled.hit.Reaction).toBe(if index == #hits then "Knockback" else "Flinch")
	end
	expect(hits[#hits].at > hits[#hits - 1].at).toBe(true)
end)
