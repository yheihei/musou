--!strict
-- ガードカウンター（#56 の PM判断 2026-10-24 13:34）の受付の判断の検査
local ActionState = require("./ActionState")
local Config = require("./Config")
local Damage = require("./Damage")
local GuardCounter = require("./GuardCounter")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local P = Config.GuardCounter
local EPS = 1e-6

-- 受ける側は原点に立って -Z を向く。攻撃は正面か背後の 5 スタッド先から来る
local FRONT = vector.create(0, 0, -5)
local BEHIND = vector.create(0, 0, 5)

local function defender(action: string?, startedAt: number?, forceField: boolean?): Damage.Defender
	return {
		action = action,
		startedAt = startedAt or 0,
		defense = 10,
		forceField = forceField == true,
		invulnerableUntil = 0,
		flinchImmuneUntil = 0,
		position = vector.create(0, 0, 0),
		facing = vector.create(0, 0, -1),
	}
end

-- 被ダメージの窓口と同じ流れ。攻撃を受けた結果がガード（正面のガードの成功）のときだけ guard を呼ぶ
local function ukeru(
	state: GuardCounter.State,
	now: number,
	who: Damage.Defender,
	attack: Damage.Attack
): (GuardCounter.State, GuardCounter.GuardResult?)
	local outcome = Damage.resolve(who, attack, now)
	if outcome.result ~= "Guard" then
		return state, nil
	end
	return GuardCounter.guard(state, now, P)
end

local function attack(origin: vector, guardable: boolean?): Damage.Attack
	return { origin = origin, power = 10, reaction = "Flinch", guardable = guardable }
end

test(
	"ガードを押している間のチャージ攻撃は反撃の試行、離した後は通常のチャージ攻撃",
	function()
		expect(GuardCounter.routeOf(true)).toBe("GuardCounter")
		expect(GuardCounter.routeOf(false)).toBe("ChargeKogeki")
		-- 離した後は、待機からチャージ攻撃（C1〜C6）を今までどおり始める
		local guard: ActionState.Timeline =
			{ Startup = 0, Active = math.huge, Recovery = 0, CancelFrom = 0, Advance = 0 }
		local charge: ActionState.Timeline =
			{ Startup = 0.1, Active = 0.1, Recovery = 0.3, CancelFrom = 0.4, Advance = 0 }
		local function timelineOf(action: string): ActionState.Timeline?
			return if action == "Guard" then guard elseif action == "ChargeKogeki" then charge else nil
		end
		local state = ActionState.step(ActionState.new(), 10, "Guard", timelineOf)
		expect(state.action).toBe("Guard")
		state = ActionState.finish(state, "Guard")
		expect(state.action).toBe(nil)
		local next, started = ActionState.step(state, 10.5, GuardCounter.routeOf(false), timelineOf)
		expect(started).toBe("ChargeKogeki")
		expect(next.action).toBe("ChargeKogeki")
	end
)

test("後の入力ですぐに出すのは、ガードとガードで受けた硬直の最中だけ", function()
	expect(GuardCounter.isKamae("Guard")).toBe(true)
	expect(GuardCounter.isKamae("GuardHit")).toBe(true)
	expect(GuardCounter.isKamae(nil)).toBe(false)
	expect(GuardCounter.isKamae("Flinch")).toBe(false)
	expect(GuardCounter.isKamae("Attack")).toBe(false)
	expect(GuardCounter.isKamae("GuardCounter")).toBe(false)
end)

test(
	"先行の試行は、押してから Senko 秒の中のガードの成功で反撃を出し、過ぎたら外れる",
	function()
		local pressed, result = GuardCounter.press(GuardCounter.new(), 10, true, P)
		expect(result).toBe("Machi")
		expect(GuardCounter.isMachi(pressed, 10 + P.Senko, P)).toBe(true)
		local _, inside = GuardCounter.guard(pressed, 10 + P.Senko, P)
		expect(inside).toBe("Hatsudo")
		local late, outside = GuardCounter.guard(pressed, 10 + P.Senko + 0.01, P)
		expect(outside).toBe("Kiroku")
		-- 外れた試行は捨て、ガードの成功は後の入力のために覚える
		expect(late.machiAt).toBe(nil)
		expect(late.guardAt).toBe(10 + P.Senko + 0.01)
	end
)

test(
	"ガードの成功から Ato 秒の中の押下で反撃を出し、過ぎた押下は先行の試行として待つ",
	function()
		local guarded, result = GuardCounter.guard(GuardCounter.new(), 10, P)
		expect(result).toBe("Kiroku")
		expect(GuardCounter.hasGuard(guarded, 10 + P.Ato, P)).toBe(true)
		local fired, inside = GuardCounter.press(guarded, 10 + P.Ato, true, P)
		expect(inside).toBe("Hatsudo")
		expect(fired.hatsudoAt).toBe(10 + P.Ato)
		expect(fired.guardAt).toBe(nil)
		local _, outside = GuardCounter.press(guarded, 10 + P.Ato + 0.01, true, P)
		expect(outside).toBe("Machi")
	end
)

test(
	"ガードで受けた硬直の最中も受け付け、ほかの行動の最中は後の入力ですぐには出さない",
	function()
		local guarded = GuardCounter.guard(GuardCounter.new(), 10, P)
		local _, hit = GuardCounter.press(guarded, 10.1, GuardCounter.isKamae("GuardHit"), P)
		expect(hit).toBe("Hatsudo")
		local _, flinch = GuardCounter.press(guarded, 10.1, GuardCounter.isKamae("Flinch"), P)
		expect(flinch).toBe("Machi")
	end
)

test(
	"成り立つのは正面のガードの成功だけで、構えるだけ・背面・ガードできない攻撃・無敵では成り立たない",
	function()
		local now = 10
		local pressed = GuardCounter.press(GuardCounter.new(), now, true, P)
		local t = now + P.Senko / 2
		-- 正面からガードで受けた
		local _, front = ukeru(pressed, t, defender("Guard", 9), attack(FRONT))
		expect(front).toBe("Hatsudo")
		-- ガードで受けた硬直の最中に正面から受けても成り立つ
		local _, guardHit = ukeru(pressed, t, defender("GuardHit", 9.9), attack(FRONT))
		expect(guardHit).toBe("Hatsudo")
		-- 背面からの被弾・ガードできない攻撃・ForceField で受けなかった攻撃は、ガードの成功にならない
		local _, back = ukeru(pressed, t, defender("Guard", 9), attack(BEHIND))
		expect(back).toBe(nil)
		local _, fire = ukeru(pressed, t, defender("Guard", 9), attack(FRONT, false))
		expect(fire).toBe(nil)
		local _, hogo = ukeru(pressed, t, defender("Guard", 9, true), attack(FRONT))
		expect(hogo).toBe(nil)
		-- 構えるだけ（攻撃を受けない）なら、先行の試行は窓を過ぎて外れる
		expect(GuardCounter.isMachi(pressed, now + P.Senko + 0.01, P)).toBe(false)
		-- ガードしていなければ正面から受けても成り立たない
		local _, idle = ukeru(pressed, t, defender(nil), attack(FRONT))
		expect(idle).toBe(nil)
	end
)

test(
	"成功したガードと先行の試行は1回で使い切り、続けて受けても反撃を重ねない",
	function()
		local state = GuardCounter.press(GuardCounter.new(), 10, true, P)
		local result
		state, result = GuardCounter.guard(state, 10.05, P)
		expect(result).toBe("Hatsudo")
		-- 同じ攻撃の続きの当たりや、ほかの敵の当たりを続けて受けても、反撃にしない
		state, result = GuardCounter.guard(state, 10.1, P)
		expect(result).toBe("Kiroku")
		state, result = GuardCounter.guard(state, 10.2, P)
		expect(result).toBe("Kiroku")
		-- 連打の間隔を空けて押しても、反撃の後の間隔の中は試行にしない（待つ試行も作らない）
		state, result = GuardCounter.press(state, 10.4, true, P)
		expect(result).toBe("Kankaku")
		expect(state.machiAt).toBe(nil)
		local _, again = GuardCounter.guard(state, 10.45, P)
		expect(again).toBe("Kiroku")
		-- 反撃から Kankaku 秒たてば、また出せる
		state = GuardCounter.guard(state, 10.05 + P.Kankaku - 0.1, P)
		local _, reuse = GuardCounter.press(state, 10.05 + P.Kankaku, true, P)
		expect(reuse).toBe("Hatsudo")
	end
)

test(
	"前の押下から Renda 秒の中の押し直しは試行にせず、待っている試行の窓も延ばさない",
	function()
		local state, result = GuardCounter.press(GuardCounter.new(), 10, true, P)
		expect(result).toBe("Machi")
		state, result = GuardCounter.press(state, 10.1, true, P)
		expect(result).toBe("Renda")
		-- 最初の押下から Senko 秒を過ぎたガードの成功は外れ（2回目の押下では窓を延ばさない）
		local guarded, late = GuardCounter.guard(state, 10 + P.Senko + 0.02, P)
		expect(late).toBe("Kiroku")
		-- 連打を続ける間は、ガードの成功の後の押下でも試行にならない
		local _, still = GuardCounter.press(guarded, 10.2, true, P)
		expect(still).toBe("Renda")
		-- 待っている試行は、押し直しでは消えずに窓の中なら成り立つ
		local _, inside = GuardCounter.guard(state, 10 + P.Senko, P)
		expect(inside).toBe("Hatsudo")
		-- Renda 秒を空ければ、また試行になる
		local _, rested = GuardCounter.press(state, 10.1 + P.Renda, true, P)
		expect(rested).toBe("Machi")
	end
)

test("連打だけでは安定して成り立たず、狙った1回の押下は成り立つ", function()
	-- 0.3 秒ごとに正面から受ける間、0.1 秒ごとにチャージ攻撃を連打する（ガードの成功は押下の 0.05 秒後から）
	local function count(presses: { number }, guards: { number }): number
		local events = {}
		for _, at in presses do
			table.insert(events, { at = at, kind = "Press" })
		end
		for _, at in guards do
			table.insert(events, { at = at, kind = "Guard" })
		end
		table.sort(events, function(a, b)
			return a.at < b.at
		end)
		local state = GuardCounter.new()
		local hatsudo = 0
		for _, event in events do
			local result
			if event.kind == "Press" then
				state, result = GuardCounter.press(state, event.at, true, P)
			else
				state, result = GuardCounter.guard(state, event.at, P)
			end
			if result == "Hatsudo" then
				hatsudo += 1
			end
		end
		return hatsudo
	end
	local guards = {}
	for index = 0, 9 do
		table.insert(guards, 10.55 + index * 0.3)
	end
	local mash = {}
	for index = 0, 30 do
		table.insert(mash, 10 + index * 0.1)
	end
	-- 3 秒の連打で 10 回受けても、反撃は連打の始めの 1 回まで
	expect(count(mash, guards) <= 1).toBe(true)
	-- 受ける瞬間に合わせて、反撃の後の間隔を空けて1回ずつ押せば、そのたびに成り立つ
	local aimed = { guards[1] - 0.05, guards[5] - 0.05, guards[9] - 0.05 }
	expect(count(aimed, guards)).toBe(3)
end)

test(
	"ガードを離したら待っている試行とガードの成功を捨て、反撃の後の間隔は残す",
	function()
		local pressed = GuardCounter.press(GuardCounter.new(), 10, true, P)
		local released = GuardCounter.release(pressed)
		local _, result = GuardCounter.guard(released, 10.05, P)
		expect(result).toBe("Kiroku")

		local guarded = GuardCounter.guard(GuardCounter.new(), 20, P)
		local _, again = GuardCounter.press(GuardCounter.release(guarded), 20.1, true, P)
		expect(again).toBe("Machi")

		local fired = GuardCounter.press(GuardCounter.guard(GuardCounter.new(), 30, P), 30.1, true, P)
		expect(fired.hatsudoAt).toBe(30.1)
		local kept = GuardCounter.release(fired)
		expect(kept.hatsudoAt).toBe(30.1)
		local _, cooling = GuardCounter.press(GuardCounter.guard(kept, 30.6, P), 30.7, true, P)
		expect(cooling).toBe("Kankaku")
	end
)

test("引数の状態は書き換えない", function()
	local state = GuardCounter.new()
	GuardCounter.press(state, 10, true, P)
	GuardCounter.guard(state, 10, P)
	expect(state).toEqual(GuardCounter.new())
	local pressed = GuardCounter.press(state, 10, true, P)
	local snapshot = table.clone(pressed)
	GuardCounter.guard(pressed, 10.05, P)
	GuardCounter.release(pressed)
	expect(pressed).toEqual(snapshot)
end)

test(
	"上忍と首領は、反撃で吹き飛ばしてから JoninKankaku 秒の中と、飛んでいる・倒れている・起き上がる間は反応を起こさない",
	function()
		local kankaku = P.JoninKankaku
		-- まだ吹き飛ばしていなければ、最初の反撃は反応を起こす（ボスを最初から無効にはしない）
		expect(GuardCounter.joninHanno(nil, 10, kankaku, nil)).toBe(true)
		expect(GuardCounter.joninHanno(10, 10 + kankaku - 0.01, kankaku, nil)).toBe(false)
		expect(GuardCounter.joninHanno(10, 10 + kankaku, kankaku, nil)).toBe(true)
		for _, kind in { "Air", "Down", "GetUp" } do
			expect(GuardCounter.joninHanno(nil, 10, kankaku, kind)).toBe(false)
		end
		expect(GuardCounter.joninHanno(nil, 10, kankaku, "Flinch")).toBe(true)
	end
)

test(
	"上忍と首領を交互の反撃で拘束し続けない（反撃で吹き飛ばしてから起き上がるまでより長く、反応を延ばさない）",
	function()
		local reaction = Config.EnemyReaction
		local hit = P.Timeline.Hits :: { Config.HitDef }
		-- 平らな地面で吹き飛んでから着地するまで（上忍と首領は JoninScale を掛けて短く飛ぶ）
		local lift = hit[1].Knockback * reaction.KnockbackLift * reaction.JoninScale
		local flight = 2 * lift / reaction.Gravity
		local tsuzuku = flight + reaction.Down + reaction.GetUp
		expect(P.JoninKankaku > tsuzuku).toBe(true)
		-- 2人が 0.1 秒ごとに交互に反撃を当てても、吹き飛ばすのは JoninKankaku 秒に1回まで
		local lastAt: number? = nil
		local count = 0
		for index = 0, 59 do
			local now = 10 + index * 0.1
			if GuardCounter.joninHanno(lastAt, now, P.JoninKankaku, nil) then
				lastAt = now
				count += 1
			end
		end
		expect(count <= math.floor(6 / P.JoninKankaku + EPS) + 1).toBe(true)
		-- 最初から無効にはしない（JoninKankaku 秒ごとには吹き飛ばす）
		expect(count >= 2).toBe(true)
	end
)

test(
	"反撃の立ち上がりだけ Hogo 秒の無敵で、過ぎたら通常どおり受ける（ガードでもない）",
	function()
		local during = Damage.resolve(defender("GuardCounter", 10), attack(FRONT), 10 + P.Hogo - 0.01)
		expect(during.result).toBe("Invulnerable")
		expect(during.amount).toBe(0)
		local after = Damage.resolve(defender("GuardCounter", 10), attack(FRONT), 10 + P.Hogo + 0.001)
		expect(after.result).toBe("Hit")
		expect(after.action).toBe("Flinch")
		-- 外れた試行ではガードのまま（無敵は無い。背面からは通常どおり受ける）
		local back = Damage.resolve(defender("Guard", 9), attack(BEHIND), 10)
		expect(back.result).toBe("Hit")
	end
)

test(
	"反撃は終わったときにガードを押したままならガードへ戻り、離していたら待機に戻る",
	function()
		local timeline = P.Timeline
		local guard: ActionState.Timeline =
			{ Startup = 0, Active = math.huge, Recovery = 0, CancelFrom = 0, Advance = 0 }
		local state = ActionState.interrupt(GuardCounter.ACTION, 10, timeline)
		local finish = 10 + ActionState.duration(timeline) + 0.001
		local held, chained = ActionState.step(state, finish, nil, function(action)
			return if action == "Guard" then guard else nil
		end)
		expect(chained).toBe("Guard")
		expect(held.action).toBe("Guard")
		local released = ActionState.step(state, finish, nil, function()
			return nil
		end)
		expect(released.action).toBe(nil)
	end
)

test(
	"Config の受付の窓と反撃の技は、PM の仮案（先行 0.15・後 0.25・連打 0.35・再使用 1・保護 0.2、前方 140 度・半径 8・通常攻撃1発・初速 45）",
	function()
		expect(P.Senko).toBe(0.15)
		expect(P.Ato).toBe(0.25)
		expect(P.Renda).toBe(0.35)
		expect(P.Kankaku).toBe(1)
		expect(P.Hogo).toBe(0.2)
		local timeline = P.Timeline
		local hits = timeline.Hits :: { Config.HitDef }
		expect(#hits).toBe(1)
		expect(hits[1].Shape).toEqual({ Kind = "Sector", Radius = 8, Angle = 140 })
		expect(hits[1].Reaction).toBe("Knockback")
		expect(hits[1].Knockback).toBe(45)
		-- 威力は手裏剣・刀の通常攻撃の1段目と同じ
		for _, bukishu in { Config.Bukishu.Shuriken, Config.Bukishu.Katana } do
			local first = (bukishu.Attack[1].Hits :: { Config.HitDef })[1]
			expect(hits[1].Power).toBe(first.Power)
		end
		-- 前方の扇はガードの正面の角度と同じ。その場で出し、終わったらガードへ戻る
		expect(hits[1].Shape.Angle).toBe(Config.Guard.Angle)
		expect(timeline.Advance).toBe(0)
		expect(timeline.Next).toBe("Guard")
		-- 保護は判定が出た後まで続き、反撃の全体より短い。再使用の間隔は反撃の全体より長い
		local duration = ActionState.duration(timeline)
		expect(P.Hogo >= timeline.Startup + timeline.Active).toBe(true)
		expect(P.Hogo < duration).toBe(true)
		expect(P.Kankaku > duration).toBe(true)
		expect(timeline.CancelFrom <= duration).toBe(true)
	end
)
