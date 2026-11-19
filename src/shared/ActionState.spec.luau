--!strict
local ActionState = require("./ActionState")
local Actions = require("./Actions")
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

-- ActionService.interrupt と同じ決まり。ガードを押したまま、ガードかガードで受けた硬直の最中からガードで受けた硬直を
-- 始める（ガード成立の受け直し）ときだけ、先行入力の緊急回避を持ち越す。ほかの被弾の反応は今の行動と先行入力を捨てる
local function ukeru(state: ActionState.State, t: number, reaction: string, held: boolean): ActionState.State
	local timeline = (Config.Action :: any)[reaction] :: ActionState.Timeline
	if KinkyuKaihi.isUkenaoshi(state.action, reaction, held) then
		return ActionState.interruptKeeping(state, reaction, t, timeline, "KinkyuKaihi")
	end
	return ActionState.interrupt(reaction, t, timeline)
end

-- 受け続ける間の入力か出来事。action はその時刻に届いた入力、saisou は通常攻撃の押しっぱなしの送り直しか、
-- run は状態を替える出来事（ガードを離す・被弾など）
type Dekigoto = {
	at: number,
	action: string?,
	saisou: boolean?,
	run: ((ActionState.State, number) -> ActionState.State)?,
}
-- 始めた行動と時刻
type Hajimeta = { action: string, at: number }

-- ガードを押してガードを始め、0 秒から interval 秒ごとに正面から受け続け（ガードを押している間の、ガードとガードで受けた
-- 硬直の最中はガードで受けた硬直をやり直す。ほかの行動の最中の当たりは数えない）、dekigoto を時刻の順に入れて、to 秒まで
-- 1/60 秒ごとに進める（ActionService の Heartbeat と同じく、待機でガードを押したままならガードに戻す。onAction と同じく、
-- 先行入力に緊急回避かチャージ攻撃を持っている間の通常攻撃の送り直しは捨てる。Actions.isSaisouMushi）。
-- 同じ時刻は、当たり・出来事・フレームの順。最後の状態と、状態遷移が始めた行動と時刻を返す
local function ukeTsuzukeru(
	input: Kaihi,
	interval: number,
	dekigoto: { Dekigoto },
	to: number,
	bufferTime: number?
): (ActionState.State, { Hajimeta })
	local timelineOfKaihi = kaihiOf(input)
	local buffer = bufferTime or Config.Action.BufferTime
	type Event = { at: number, kind: number, dekigoto: Dekigoto? }
	local events: { Event } = {}
	for k = 0, math.floor(to / interval + 1e-9) do
		table.insert(events, { at = k * interval, kind = 1 })
	end
	for _, d in dekigoto do
		table.insert(events, { at = d.at, kind = 2, dekigoto = d })
	end
	for k = 0, math.floor(to / FRAME + 1e-9) do
		table.insert(events, { at = k * FRAME, kind = 3 })
	end
	table.sort(events, function(a, b)
		if a.at ~= b.at then
			return a.at < b.at
		end
		return a.kind < b.kind
	end)
	local state = ActionState.step(ActionState.new(), 0, "Guard", timelineOfKaihi, buffer)
	local started: { Hajimeta } = {}
	for _, event in events do
		local action: string? = nil
		local d = event.dekigoto
		if event.kind == 1 then
			if KinkyuKaihi.isUketsuke(state.action, input.held) then
				state = ukeru(state, event.at, "GuardHit", input.held)
			end
		elseif d then
			local kaeru = d.run
			if kaeru then
				state = kaeru(state, event.at)
			elseif not Actions.isSaisouMushi(state.buffered, d.saisou == true and d.action == "Attack") then
				state, action = ActionState.step(state, event.at, d.action, timelineOfKaihi, buffer)
			end
		else
			state, action = ActionState.step(state, event.at, nil, timelineOfKaihi, buffer)
			if action == nil and state.action == nil and state.buffered == nil and input.held then
				state, action = ActionState.step(state, event.at, "Guard", timelineOfKaihi, buffer)
			end
		end
		if action then
			table.insert(started, { action = action, at = event.at })
		end
	end
	return state, started
end

-- 始めた行動の名前だけを並べる
local function namesOf(started: { Hajimeta }): { string }
	local names = {}
	for _, entry in started do
		table.insert(names, entry.action)
	end
	return names
end

test(
	"ガードを押したまま受け直したら、先行入力の緊急回避は期限と出す時刻を変えずに持ち越す（#56 の PM判断 2026-10-27 15:48）",
	function()
		local timelineOfKaihi = kaihiOf({ held = true, airborne = false })
		local buffered = ActionState.step(
			ActionState.interrupt("GuardHit", 0, GUARD_HIT),
			0.1,
			"KinkyuKaihi",
			timelineOfKaihi,
			Config.Action.BufferTime
		)
		expect(buffered.bufferedReadyAt).toBe(nil)
		local again = ukeru(buffered, 0.2, "GuardHit", true)
		-- 硬直はやり直し、先行入力は入力した時刻のまま、出す時刻は入力したときの硬直が明けていた時刻
		expect(again.action).toBe("GuardHit")
		expect(again.startedAt).toBe(0.2)
		expect(again.buffered).toBe("KinkyuKaihi")
		expect(again.bufferedAt).toBe(0.1)
		expect(again.bufferedReadyAt).toBe(GUARD_HIT.CancelFrom)
		-- 受け直しを重ねても出す時刻と期限は動かない
		local third = ukeru(again, 0.24, "GuardHit", true)
		expect(third.startedAt).toBe(0.24)
		expect(third.bufferedAt).toBe(0.1)
		expect(third.bufferedReadyAt).toBe(GUARD_HIT.CancelFrom)
		-- 引数の状態は書き換えない
		expect(buffered.startedAt).toBe(0)
		expect(again.startedAt).toBe(0.2)

		-- 硬直の途中（明けていた時刻の前）はまだ出さず、明けていた時刻を過ぎた最初のフレームで硬直を打ち切って出す
		local waiting, none = ActionState.step(third, 0.245, nil, timelineOfKaihi, Config.Action.BufferTime)
		expect(none).toBe(nil)
		expect(waiting.action).toBe("GuardHit")
		local dodging, dodged =
			ActionState.step(waiting, GUARD_HIT_ENDS, nil, timelineOfKaihi, Config.Action.BufferTime)
		expect(dodged).toBe("KinkyuKaihi")
		expect(dodging.action).toBe("KinkyuKaihi")
		expect(dodging.startedAt).toBe(GUARD_HIT_ENDS)
		expect(dodging.buffered).toBe(nil)
		expect(dodging.bufferedReadyAt).toBe(nil)
	end
)

test(
	"正面から 0.1 秒ごとに受け続けても、ガードを押したまま入れた緊急回避は入力したときの硬直が明けた時刻に1回だけ出る（#56）",
	function()
		for _, interval in { 0.1, 0.05, 1 / 60, 0.2 } do
			local after, started = ukeTsuzukeru(
				{ held = true, airborne = false },
				interval,
				{ { at = 0.05, action = "KinkyuKaihi" } },
				4
			)
			-- 回避が終わったらガードへ戻り、また受け続けて硬直のまま。2回目は出ない
			expect(namesOf(started)).toEqual({ "KinkyuKaihi", "Guard" })
			-- 入力したときの硬直は、入力の時刻までに最後に受けた当たり（同じ時刻なら当たりが先）で始まった硬直
			local ends = math.floor(0.05 / interval + 1e-9) * interval + GUARD_HIT_ENDS
			expect(started[1].at >= ends - 1e-9).toBe(true)
			expect(started[1].at < ends + FRAME).toBe(true)
			expect(after.action).toBe("GuardHit")
			expect(after.buffered).toBe(nil)
		end
		-- 後の硬直の間に入れたら、その硬直（入力したとき）が明けた時刻に出す
		local _, later = ukeTsuzukeru(
			{ held = true, airborne = false },
			0.1,
			{ { at = 0.32, action = "KinkyuKaihi" } },
			4
		)
		expect(namesOf(later)).toEqual({ "KinkyuKaihi", "Guard" })
		expect(later[1].at >= 0.3 + GUARD_HIT_ENDS - 1e-9).toBe(true)
		expect(later[1].at < 0.3 + GUARD_HIT_ENDS + FRAME).toBe(true)
	end
)

test("受け続けても、緊急回避を入れなければ何も出ない（自動で回避しない）", function()
	local after, started = ukeTsuzukeru({ held = true, airborne = false }, 0.1, {}, 4)
	expect(started).toEqual({})
	expect(after.action).toBe("GuardHit")
	expect(after.buffered).toBe(nil)
end)

test(
	"受け続ける間に、ガードを離す・実ダメージの中断・イベントシーン・ガードへ戻れないときは、先行入力の緊急回避を出さない（#56）",
	function()
		local kaihi = { at = 0.05, action = "KinkyuKaihi" }

		-- ガードを離した（ActionService の releaseGuard と同じく、先行入力のガードと緊急回避を捨てる）
		local released = { held = true, airborne = false }
		local _, startedReleased = ukeTsuzukeru(released, 0.1, {
			kaihi,
			{
				at = 0.15,
				run = function(state)
					released.held = false
					return ActionState.discard(ActionState.finish(state, "Guard"), "KinkyuKaihi")
				end,
			},
		}, 2)
		expect(startedReleased).toEqual({})

		-- 背後からのけぞる当たり（実ダメージの中断）。のけぞりが明けた後に押したままならガードへ戻るが、回避は出ない
		local _, startedFlinch = ukeTsuzukeru({ held = true, airborne = false }, 0.1, {
			kaihi,
			{
				at = 0.15,
				run = function(state, t)
					return ukeru(state, t, "Flinch", true)
				end,
			},
		}, 2)
		expect(namesOf(startedFlinch)).toEqual({ "Guard" })

		-- イベントシーンに入った（ActionService の Heartbeat と同じく、先行入力を捨てる）
		local _, startedScene = ukeTsuzukeru({ held = true, airborne = false }, 0.1, {
			kaihi,
			{
				at = 0.15,
				run = function(state)
					return ActionState.discard(state, state.buffered :: string)
				end,
			},
		}, 2)
		expect(startedScene).toEqual({})

		-- 出す時刻にガードへ戻れない（空中など）。先行入力だけを捨て、受け直した硬直は縮めない
		local airborne = { held = true, airborne = false }
		local after, startedAir = ukeTsuzukeru(airborne, 0.1, {
			kaihi,
			{
				at = 0.2,
				run = function(state)
					airborne.airborne = true
					return state
				end,
			},
		}, 0.27)
		expect(startedAir).toEqual({})
		expect(after.action).toBe("GuardHit")
		expect(after.startedAt).toBeNear(0.2)
		expect(after.buffered).toBe(nil)
	end
)

test(
	"受け直しで期限は延ばさない（入力した時刻から BufferTime を過ぎたら、出す時刻の前でも捨てる）",
	function()
		local short = 0.1
		local after, started = ukeTsuzukeru(
			{ held = true, airborne = false },
			0.1,
			{ { at = 0.05, action = "KinkyuKaihi" } },
			2,
			short
		)
		expect(started).toEqual({})
		expect(after.buffered).toBe(nil)
		-- 期限の内なら出る
		local _, startedLong = ukeTsuzukeru(
			{ held = true, airborne = false },
			0.1,
			{ { at = 0.05, action = "KinkyuKaihi" } },
			2,
			0.21
		)
		expect(namesOf(startedLong)).toEqual({ "KinkyuKaihi", "Guard" })
	end
)

test(
	"受け直しで持ち越すのは緊急回避だけで、先行入力の通常攻撃は今までどおり捨てる。入力の上書きは今までどおり後の入力が勝つ",
	function()
		local _, startedAttack = ukeTsuzukeru(
			{ held = true, airborne = false },
			0.1,
			{ { at = 0.05, action = "Attack" } },
			2
		)
		expect(startedAttack).toEqual({})

		-- 回避の後に押した通常攻撃が先行入力を上書きし、受け直しで捨てる
		local _, startedOverwritten = ukeTsuzukeru({ held = true, airborne = false }, 0.1, {
			{ at = 0.05, action = "KinkyuKaihi" },
			{ at = 0.15, action = "Attack" },
		}, 2)
		expect(startedOverwritten).toEqual({})

		-- 通常攻撃の後に入れた回避は持ち越し、出す時刻は回避を入れたときの硬直が明けた時刻
		local _, startedKaihi = ukeTsuzukeru({ held = true, airborne = false }, 0.1, {
			{ at = 0.05, action = "Attack" },
			{ at = 0.15, action = "KinkyuKaihi" },
		}, 2)
		expect(namesOf(startedKaihi)).toEqual({ "KinkyuKaihi", "Guard" })
		expect(startedKaihi[1].at >= 0.1 + GUARD_HIT_ENDS - 1e-9).toBe(true)
		expect(startedKaihi[1].at < 0.1 + GUARD_HIT_ENDS + FRAME).toBe(true)
	end
)

test(
	"持ち越した緊急回避を入れ直しても出す時刻は遅らせず、期限は入れ直した時刻から数える（#56）",
	function()
		local timelineOfKaihi = kaihiOf({ held = true, airborne = false })
		local carried = ukeru(
			ActionState.step(
				ActionState.interrupt("GuardHit", 0, GUARD_HIT),
				0.05,
				"KinkyuKaihi",
				timelineOfKaihi,
				Config.Action.BufferTime
			),
			0.1,
			"GuardHit",
			true
		)
		local again = ActionState.step(carried, 0.15, "KinkyuKaihi", timelineOfKaihi, Config.Action.BufferTime)
		expect(again.buffered).toBe("KinkyuKaihi")
		expect(again.bufferedAt).toBe(0.15)
		expect(again.bufferedReadyAt).toBe(GUARD_HIT.CancelFrom)
		-- 0.1 秒ごとに方向を入れ直し続けても、最初の硬直が明けた時刻に1回だけ出る
		local dekigoto = {}
		for k = 0, 9 do
			table.insert(dekigoto, { at = 0.05 + k * 0.1, action = "KinkyuKaihi" })
		end
		local _, started = ukeTsuzukeru({ held = true, airborne = false }, 0.1, dekigoto, 3)
		expect(started[1].action).toBe("KinkyuKaihi")
		expect(started[1].at < GUARD_HIT_ENDS + FRAME).toBe(true)
	end
)

test(
	"ガードを離した後に残った硬直と、ガードで受けた硬直のほかの被弾の反応では、先行入力を持ち越さない",
	function()
		expect(KinkyuKaihi.isUkenaoshi("GuardHit", "GuardHit", false)).toBe(false)
		local timelineOfKaihi = kaihiOf({ held = true, airborne = false })
		local buffered = ActionState.step(
			ActionState.interrupt("GuardHit", 0, GUARD_HIT),
			0.1,
			"KinkyuKaihi",
			timelineOfKaihi,
			Config.Action.BufferTime
		)
		for _, reaction in { "Flinch", "Down" } do
			local hit = ukeru(buffered, 0.2, reaction, true)
			expect(hit.action).toBe(reaction)
			expect(hit.buffered).toBe(nil)
			expect(hit.bufferedReadyAt).toBe(nil)
		end
		-- interruptKeeping は、先行入力がほかの行動なら interrupt と同じに捨てる
		local attack = ActionState.step(
			ActionState.interrupt("GuardHit", 0, GUARD_HIT),
			0.1,
			"Attack",
			timelineOfKaihi,
			Config.Action.BufferTime
		)
		local kept = ActionState.interruptKeeping(attack, "GuardHit", 0.2, GUARD_HIT, "KinkyuKaihi")
		expect(kept.buffered).toBe(nil)
		expect(kept.bufferedReadyAt).toBe(nil)
	end
)

test(
	"ガードへ戻った直後（先行入力を出す前のフレーム）に受け直しても、持ち越して次のフレームで出す",
	function()
		local timelineOfKaihi = kaihiOf({ held = true, airborne = false })
		local buffered = ActionState.step(
			ActionState.interrupt("GuardHit", 0, GUARD_HIT),
			0.1,
			"KinkyuKaihi",
			timelineOfKaihi,
			Config.Action.BufferTime
		)
		local back = ActionState.step(buffered, GUARD_HIT_ENDS, nil, timelineOfKaihi, Config.Action.BufferTime)
		expect(back.action).toBe("Guard")
		expect(back.buffered).toBe("KinkyuKaihi")
		local again = ukeru(back, GUARD_HIT_ENDS + 0.005, "GuardHit", true)
		expect(again.bufferedReadyAt).toBe(GUARD_HIT_ENDS)
		local _, started =
			ActionState.step(again, GUARD_HIT_ENDS + FRAME, nil, timelineOfKaihi, Config.Action.BufferTime)
		expect(started).toBe("KinkyuKaihi")
	end
)

-- 押しっぱなしの通常攻撃。from に押し始め（印なし）を送り、to まで HOLD 秒ごとに送り直す（saisou は送り直しに印を付けるか）
local HOLD = 0.1
local function oshippanashi(from: number, to: number, saisou: boolean): { Dekigoto }
	local list: { Dekigoto } = { { at = from, action = "Attack" } }
	local k = 1
	while from + k * HOLD <= to + 1e-9 do
		table.insert(list, { at = from + k * HOLD, action = "Attack", saisou = saisou })
		k += 1
	end
	return list
end

-- 始めた緊急回避の数
local function kaihiCount(started: { Hajimeta }): number
	local count = 0
	for _, entry in started do
		if entry.action == "KinkyuKaihi" then
			count += 1
		end
	end
	return count
end

test(
	"押しっぱなしの通常攻撃の送り直しでは、正面から受け続けても先行入力の緊急回避を上書きしない（#56 の PM判断 2026-10-27 15:48）",
	function()
		local dekigoto = oshippanashi(0.02, 1.5, true)
		table.insert(dekigoto, { at = 0.05, action = "KinkyuKaihi" })
		local _, started = ukeTsuzukeru({ held = true, airborne = false }, 0.1, dekigoto, 2)
		expect(started[1].action).toBe("KinkyuKaihi")
		expect(started[1].at >= GUARD_HIT_ENDS - 1e-9).toBe(true)
		expect(started[1].at < GUARD_HIT_ENDS + FRAME).toBe(true)
		expect(kaihiCount(started)).toBe(1)

		-- 送り直しの印が無ければ（押し直した通常攻撃と同じ）、今までどおり後の入力が上書きし、受け直しで捨てて回避は出ない
		local plain = oshippanashi(0.02, 1.5, false)
		table.insert(plain, { at = 0.05, action = "KinkyuKaihi" })
		local _, startedPlain = ukeTsuzukeru({ held = true, airborne = false }, 0.1, plain, 2)
		expect(kaihiCount(startedPlain)).toBe(0)
	end
)

test(
	"受け直しの無い1回のガードでも、送り直しは先行入力の緊急回避を上書きせず、押し直した通常攻撃は今までどおり上書きする",
	function()
		local dekigoto = oshippanashi(0.02, 1, true)
		table.insert(dekigoto, { at = 0.05, action = "KinkyuKaihi" })
		local _, started = ukeTsuzukeru({ held = true, airborne = false }, 10, dekigoto, 1)
		-- 硬直が明けてガードへ戻った次のフレームで回避し、回避の後に押しっぱなしの攻撃が続く
		expect(started[1].action).toBe("Guard")
		expect(started[2].action).toBe("KinkyuKaihi")
		expect(kaihiCount(started)).toBe(1)
		expect(started[3].action).toBe("Guard")
		expect(started[4].action).toBe("Attack")

		local repress = {
			{ at = 0.05, action = "KinkyuKaihi" },
			{ at = 0.1, action = "Attack" },
		}
		local _, startedRepress = ukeTsuzukeru({ held = true, airborne = false }, 10, repress, 1)
		expect(namesOf(startedRepress)[2]).toBe("Attack")
		expect(kaihiCount(startedRepress)).toBe(0)

		-- 緊急回避の後に押し直したのでなく、回避を入れる前から押しっぱなしの攻撃の先行入力は、回避で上書きする（後の入力が勝つ）
		local before = oshippanashi(0.02, 0.04, true)
		table.insert(before, { at = 0.05, action = "KinkyuKaihi" })
		local _, startedBefore = ukeTsuzukeru({ held = true, airborne = false }, 10, before, 1)
		expect(namesOf(startedBefore)[2]).toBe("KinkyuKaihi")
	end
)

test(
	"送り直しを捨てるのは先行入力が緊急回避か地上のチャージ攻撃の間だけで、ほかの先行入力（ガードなど）は今までどおり送り直しで上書きする",
	function()
		local state = step(ActionState.new(), 0, "Attack")
		state = step(state, 0.1, "ChargeKogeki")
		expect(state.buffered).toBe("ChargeKogeki")
		expect(Actions.isSaisouMushi(state.buffered, true)).toBe(true)
		-- 押し直した通常攻撃（印なし）は今までどおり上書きする
		expect(Actions.isSaisouMushi(state.buffered, false)).toBe(false)
		expect(step(state, 0.2, "Attack").buffered).toBe("Attack")

		-- 攻撃の最中に押したガードの先行入力は、今までどおり送り直しで上書きする（ガードには広げない）
		local timelineOfKaihi = kaihiOf({ held = true, airborne = false })
		local guarding = ActionState.step(
			ActionState.step(ActionState.new(), 0, "Attack", timelineOfKaihi, BUFFER_TIME),
			0.1,
			"Guard",
			timelineOfKaihi,
			BUFFER_TIME
		)
		expect(guarding.buffered).toBe("Guard")
		expect(Actions.isSaisouMushi(guarding.buffered, true)).toBe(false)
		expect(ActionState.step(guarding, 0.2, "Attack", timelineOfKaihi, BUFFER_TIME).buffered).toBe("Attack")
	end
)

-- 地上で、dekigoto を時刻の順に入れて、to 秒まで 1/60 秒ごとに進める（ActionService の onAction と同じく、捨てる送り直しは
-- 状態遷移に渡さない）。同じ時刻は、出来事・フレームの順。最後の状態と、状態遷移が始めた行動と時刻を返す
local function kogekiTsuzukeru(
	dekigoto: { Dekigoto },
	to: number,
	bufferTime: number?
): (ActionState.State, { Hajimeta })
	local buffer = bufferTime or BUFFER_TIME
	type Event = { at: number, dekigoto: Dekigoto? }
	local events: { Event } = {}
	for _, d in dekigoto do
		table.insert(events, { at = d.at, dekigoto = d })
	end
	for k = 0, math.floor(to / FRAME + 1e-9) do
		table.insert(events, { at = k * FRAME })
	end
	table.sort(events, function(a, b)
		if a.at ~= b.at then
			return a.at < b.at
		end
		return a.dekigoto ~= nil and b.dekigoto == nil
	end)
	local state = ActionState.new()
	local started: { Hajimeta } = {}
	for _, event in events do
		local action: string? = nil
		local d = event.dekigoto
		if d then
			local kaeru = d.run
			if kaeru then
				state = kaeru(state, event.at)
			elseif not Actions.isSaisouMushi(state.buffered, d.saisou == true and d.action == "Attack") then
				state, action = ActionState.step(state, event.at, d.action, timelineOf, buffer)
			end
		else
			state, action = ActionState.step(state, event.at, nil, timelineOf, buffer)
		end
		if action then
			table.insert(started, { action = action, at = event.at })
		end
	end
	return state, started
end

-- 始めた行動のうち action の数
local function countOf(started: { Hajimeta }, action: string): number
	local count = 0
	for _, entry in started do
		if entry.action == action then
			count += 1
		end
	end
	return count
end

test(
	"押しっぱなしの通常攻撃の段の最中に入れたチャージ攻撃の先行入力は、送り直しで上書きせず、段の受付で出す（#137 の PM判断 2026-10-30）",
	function()
		-- 0.02 秒に押し始め、0.1 秒ごとに送り直す。段（0.3 秒から受付）の最中の 0.15 秒にチャージ攻撃を押す
		local dekigoto = oshippanashi(0.02, 2, true)
		table.insert(dekigoto, { at = 0.15, action = "ChargeKogeki" })
		local _, started = kogekiTsuzukeru(dekigoto, 2)
		expect(started[1]).toEqual({ action = "Attack", at = 0.02 })
		expect(started[2].action).toBe("ChargeKogeki")
		expect(started[2].at >= 0.02 + ATTACK.CancelFrom - 1e-9).toBe(true)
		expect(started[2].at < 0.02 + ATTACK.CancelFrom + FRAME).toBe(true)
		expect(countOf(started, "ChargeKogeki")).toBe(1)
		-- チャージ攻撃の受付から、押しっぱなしの通常攻撃が続く
		expect(started[3].action).toBe("Attack")
		expect(started[3].at >= started[2].at + CHARGE.CancelFrom - 1e-9).toBe(true)
	end
)

test(
	"押し直した通常攻撃（印の無い送り）は、今までどおり先行入力のチャージ攻撃を上書きする（後の入力が勝つ）",
	function()
		-- 0.02 秒に押して 0.12 秒の送り直しの後に離し、0.15 秒にチャージ攻撃を押し、0.2 秒に押し直して押しっぱなしにする
		local dekigoto = oshippanashi(0.02, 0.12, true)
		table.insert(dekigoto, { at = 0.15, action = "ChargeKogeki" })
		for _, d in oshippanashi(0.2, 2, true) do
			table.insert(dekigoto, d)
		end
		local _, started = kogekiTsuzukeru(dekigoto, 2)
		expect(started[2].action).toBe("Attack")
		expect(started[2].at < 0.02 + ATTACK.CancelFrom + FRAME).toBe(true)
		expect(countOf(started, "ChargeKogeki")).toBe(0)
	end
)

test(
	"先行入力のチャージ攻撃も BufferTime を過ぎると捨て、押しっぱなしの通常攻撃が続く",
	function()
		local short = 0.1
		local dekigoto = oshippanashi(0.02, 2, true)
		table.insert(dekigoto, { at = 0.15, action = "ChargeKogeki" })
		local _, started = kogekiTsuzukeru(dekigoto, 2, short)
		expect(countOf(started, "ChargeKogeki")).toBe(0)
		expect(started[2].action).toBe("Attack")
		expect(started[2].at < 0.02 + ATTACK.CancelFrom + FRAME).toBe(true)
	end
)

test(
	"先行入力のチャージ攻撃は被弾の中断で今までどおり捨て、のけぞりが明けたら押しっぱなしの通常攻撃が続く",
	function()
		local dekigoto = oshippanashi(0.02, 2, true)
		table.insert(dekigoto, { at = 0.15, action = "ChargeKogeki" })
		table.insert(dekigoto, {
			at = 0.2,
			run = function(_, t)
				return ActionState.interrupt("Flinch", t, Config.Action.Flinch)
			end,
		})
		local _, started = kogekiTsuzukeru(dekigoto, 2)
		expect(countOf(started, "ChargeKogeki")).toBe(0)
		expect(started[2].action).toBe("Attack")
		expect(started[2].at >= 0.2 + Config.Action.Flinch.CancelFrom - 1e-9).toBe(true)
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

test("Config の行動のタイムラインは長さが正で、受付は行動の中にある", function()
	local all = {}
	for _, set in { Config.Bukishu.Shuriken, Config.Bukishu.Katana, Config.Bukishu.Zanbato } do
		for _, timeline in set.Attack do
			table.insert(all, timeline)
		end
		for _, timeline in set.ChargeKogeki do
			table.insert(all, timeline)
		end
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

test(
	"Saigo の付いた判定は最後の回だけ反応を替え、のけぞらない間を貫かない（#108）",
	function()
		local hit: Config.HitDef = {
			Shape = { Kind = "Sector", Radius = 10, Angle = 360 },
			Repeat = 3,
			Interval = 0.5,
			Power = 1,
			Reaction = "Flinch",
			Tsuranuku = true,
			Knockback = 5,
			Saigo = { Reaction = "Knockback", Knockback = 45, Futtobi = true },
		}
		local timeline: Config.ActionTimeline =
			{ Startup = 1, Active = 1, Recovery = 1, CancelFrom = 3, Advance = 0, Hits = { hit } }
		local hits = ActionState.hits(timeline)
		expect(#hits).toBe(3)
		expect(hits[1].hit.Reaction).toBe("Flinch")
		expect(hits[1].hit.Futtobi).toBe(nil)
		expect(hits[2].hit.Tsuranuku).toBe(true)
		expect(hits[2].hit.Futtobi).toBe(nil)
		expect(hits[3].hit.Reaction).toBe("Knockback")
		expect(hits[3].hit.Knockback).toBe(45)
		expect(hits[3].hit.Futtobi).toBe(true)
		expect(hits[3].hit.Tsuranuku).toBe(nil)
		expect(hits[3].at).toBeNear(2)
		-- もとの判定は書き換えない
		expect(hit.Reaction).toBe("Flinch")
	end
)

test(
	"味方と敵の無双は、最後の判定で吹き飛ばすか打ち上げる（#108 の PM判断 2026-11-04 07:34）",
	function()
		local function saigoNoHanno(timeline: Config.ActionTimeline): Config.Reaction
			local hits = ActionState.hits(timeline)
			return hits[#hits].hit.Reaction
		end
		for id, timeline in Config.Ougi.Timelines do
			local reaction = saigoNoHanno(timeline)
			if reaction ~= "Knockback" and reaction ~= "Launch" then
				error(`奥義 {id} の最後の判定が {reaction}`)
			end
		end
		for _, kata in Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } } do
			for id, def in kata do
				if def.MusouHatsudo then
					local reaction = saigoNoHanno({
						Startup = def.YobiDosa,
						Active = def.Active,
						Recovery = def.Recovery,
						CancelFrom = def.YobiDosa + def.Active + def.Recovery,
						Advance = 0,
						Hits = def.Hits,
					})
					if reaction ~= "Knockback" and reaction ~= "Launch" then
						error(`型 {id} の最後の判定が {reaction}`)
					end
				end
			end
		end
	end
)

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

test("短く押した1回は、離したら送り直しの先行入力を捨てて1段で終わる", function()
	local state = step(ActionState.new(), 0, "Attack")
	-- 0.1 秒後の送り直しは、受付の前なので先行入力に入る
	state = saisouStep(state, 0.1)
	expect(state.buffered).toBe("Attack")
	expect(state.bufferedSaisou).toBe(true)
	-- 0.13 秒で離す
	local released = ActionState.hanasu(state, "Attack")
	expect(released.buffered).toBe(nil)
	expect(released.bufferedSaisou).toBe(nil)
	expect(released.action).toBe("Attack")
	-- 受付が始まっても次の段は始まらない
	local started: string?
	released, started = step(released, 0.3, nil)
	expect(started).toBe(nil)
	released, started = step(released, 0.5, nil)
	expect(started).toBe(nil)
	expect(released.action).toBe(nil)
	-- 離さなかった元の状態は、今までどおり受付で次の段が始まる
	local _, held = step(state, 0.3, nil)
	expect(held).toBe("Attack")
end)

test("押したまま段の受付が来れば、送り直しの先行入力で今までどおり続く", function()
	-- 2進で割り切れる時刻で進める。1 コマ 1/16 秒、送り直しは 2 コマ（0.125 秒）ごと
	local state = step(ActionState.new(), 0, "Attack")
	local hajimari = { 0 }
	for tick = 1, 32 do
		local now = tick / 16
		local started: string?
		state, started = step(state, now, nil)
		if started then
			table.insert(hajimari, now)
		end
		if tick % 2 == 0 then
			state, started = saisouStep(state, now)
			if started then
				table.insert(hajimari, now)
			end
		end
	end
	-- 受付の 0.3 秒を過ぎた最初のコマ（0.3125 秒後）ごとに次の段
	expect(#hajimari).toBe(7)
	for index, at in hajimari do
		expect(at).toBe((index - 1) * 0.3125)
	end
end)

test("続きの行動（Next）へ持ち越した送り直しの先行入力も、離したら捨てる", function()
	local timelinesNext: { [string]: ActionState.Timeline } = {
		Attack = ATTACK,
		Down = { Startup = 0, Active = 0, Recovery = 0.5, CancelFrom = 0.5, Advance = 0, Next = "GetUp" },
		GetUp = { Startup = 0, Active = 0, Recovery = 0.5, CancelFrom = 0.5, Advance = 0 },
	}
	local function timelineOfNext(action: string): ActionState.Timeline?
		return timelinesNext[action]
	end
	local down = ActionState.interrupt("Down", 0, timelinesNext.Down)
	-- ダウンの終わりぎわの送り直しは先行入力に入り、起き上がりへ持ち越す
	local buffered = ActionState.step(down, 0.4, "Attack", timelineOfNext, BUFFER_TIME, true)
	expect(buffered.bufferedSaisou).toBe(true)
	local getUp, started = ActionState.step(buffered, 0.5, nil, timelineOfNext, BUFFER_TIME)
	expect(started).toBe("GetUp")
	expect(getUp.buffered).toBe("Attack")
	expect(getUp.bufferedSaisou).toBe(true)
	local released = ActionState.hanasu(getUp, "Attack")
	expect(released.buffered).toBe(nil)
	expect(released.action).toBe("GetUp")
end)

test("押し直して入れた先行入力は、送り直しが重なっても離したときに残る", function()
	local state = step(ActionState.new(), 0, "Attack")
	state = ActionState.hanasu(state, "Attack")
	-- 0.12 秒に押し直す（印の無い送り）。受付の前なので先行入力
	state = step(state, 0.12, "Attack")
	expect(state.buffered).toBe("Attack")
	expect(state.bufferedSaisou).toBe(nil)
	-- 押したままの送り直しが重なる。期限は今までどおり入れ直した時刻から
	state = saisouStep(state, 0.22)
	expect(state.bufferedSaisou).toBe(nil)
	expect(state.bufferedAt).toBe(0.22)
	local released = ActionState.hanasu(state, "Attack")
	expect(released).toBe(state)
	local _, started = step(released, 0.3, nil)
	expect(started).toBe("Attack")
end)

test("離してすぐ押し直せば、送り直しを捨てた後の押し直しで次の段が出る", function()
	local state = step(ActionState.new(), 0, "Attack")
	state = saisouStep(state, 0.1)
	state = ActionState.hanasu(state, "Attack")
	expect(state.buffered).toBe(nil)
	state = step(state, 0.16, "Attack")
	expect(state.buffered).toBe("Attack")
	state = ActionState.hanasu(state, "Attack")
	local started: string?
	state, started = step(state, 0.3, nil)
	expect(started).toBe("Attack")
	-- 2段目の後は続かない
	state, started = step(state, 0.6, nil)
	expect(started).toBe(nil)
end)

test("ほかの行動の最中に押し始めた通常攻撃の先行入力は、離しても残る", function()
	-- チャージ攻撃は 1 秒から次を受け付ける。先行入力は 0.4 秒で切れるので、0.7 秒に押す
	local state = step(ActionState.new(), 0, "ChargeKogeki")
	state = step(state, 0.7, "Attack")
	expect(state.bufferedSaisou).toBe(nil)
	state = saisouStep(state, 0.8)
	state = ActionState.hanasu(state, "Attack")
	expect(state.buffered).toBe("Attack")
	local _, started = step(state, 1, nil)
	expect(started).toBe("Attack")
end)

test("送り直しだけで入った先行入力は、押し直しが届いたら押し直しになる", function()
	local state = step(ActionState.new(), 0, "Attack")
	state = saisouStep(state, 0.1)
	expect(state.bufferedSaisou).toBe(true)
	state = step(state, 0.2, "Attack")
	expect(state.bufferedSaisou).toBe(nil)
	expect(ActionState.hanasu(state, "Attack")).toBe(state)
end)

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

test("期限切れと discard は、送り直しの印も一緒に消す", function()
	local state = saisouStep(step(ActionState.new(), 0, "Attack"), 0.1)
	local dropped = ActionState.discard(state, "Attack")
	expect(dropped.buffered).toBe(nil)
	expect(dropped.bufferedSaisou).toBe(nil)
	-- 攻撃より長い行動の最中の送り直しは 0.4 秒で切れる
	local long =
		ActionState.step(step(ActionState.new(), 0, "ChargeKogeki"), 0.1, "Attack", timelineOf, BUFFER_TIME, true)
	expect(long.bufferedSaisou).toBe(true)
	local expired = step(long, 0.6, nil)
	expect(expired.buffered).toBe(nil)
	expect(expired.bufferedSaisou).toBe(nil)
end)
