--!strict
-- ガードカウンター（#56 の PM判断 2026-10-24 13:34）の受付の判断の検査
local ActionState = require("./ActionState")
local Config = require("./Config")
local Damage = require("./Damage")
local GuardCounter = require("./GuardCounter")
local GuardCounterJikan = require("./GuardCounterJikan")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local P = GuardCounterJikan.paramsOf("Ichibyo")
local SECTION = Config.GuardCounter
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
		-- 同じ攻撃の続きの当たりや、ほかの敵の当たりを続けて受けても、反撃にしない（次の反撃の材料にもしない）
		state, result = GuardCounter.guard(state, 10.1, P)
		expect(result).toBe("Kankaku")
		expect(state.guardAt).toBe(nil)
		state, result = GuardCounter.guard(state, 10.2, P)
		expect(result).toBe("Kankaku")
		-- 連打の間隔を空けて押しても、反撃の後の間隔の中は試行にしない（待つ試行も作らない）
		state, result = GuardCounter.press(state, 10.4, true, P)
		expect(result).toBe("Kankaku")
		expect(state.machiAt).toBe(nil)
		local _, again = GuardCounter.guard(state, 10.45, P)
		expect(again).toBe("Kankaku")
		-- 間隔の中のガードの成功は覚えないので、間隔が明けた直後の押下は先行の試行で待つだけ
		local mada = GuardCounter.guard(state, 10.05 + P.Kankaku - 0.1, P)
		local _, machi = GuardCounter.press(mada, 10.05 + P.Kankaku, true, P)
		expect(machi).toBe("Machi")
		-- 間隔が明けてからの新しいガードの成功と新しい押下で、また出せる
		local aketa = GuardCounter.guard(state, 10.05 + P.Kankaku, P)
		local _, reuse = GuardCounter.press(aketa, 10.05 + P.Kankaku + 0.05, true, P)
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

test(
	"上忍と首領は、反撃で吹き飛ばしてから JoninKankaku 秒の中と、飛んでいる・倒れている・起き上がる間は反応を起こさない",
	function()
		local kankaku = SECTION.JoninKankaku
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
