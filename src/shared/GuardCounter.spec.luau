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

-- 窓口（ActionService・DamageService）と同じ流れで、刃の行動の状態遷移と受付の状態を一緒に進める出来事。
-- Press はチャージ攻撃の押下（ガードを押している間は反撃の試行）、Front と Back は正面と背後からの攻撃、Attack は通常攻撃の
-- 押下、Release はガードを離す、Tick は入力の無い1コマ
type Kind = "Press" | "Front" | "Back" | "Attack" | "Release" | "Tick"
type Dekigoto = { at: number, kind: Kind }
-- 出来事ごとの受付の結果（押下とガードの成功だけ）と被ダメージの結果（攻撃だけ）
type Kekka = { uketsuke: string?, outcome: Damage.Outcome? }

-- 窓口のガード（離すまで続き、始めから次の行動を受け付ける）と被弾の反応
local GUARD_TIMELINE: ActionState.Timeline =
	{ Startup = 0, Active = math.huge, Recovery = 0, CancelFrom = 0, Advance = 0 }
local HANNO: { [string]: ActionState.Timeline } = {
	Flinch = Config.Action.Flinch,
	Down = Config.Action.Down,
	GetUp = Config.Action.GetUp,
	GuardHit = Config.Action.GuardHit,
}

-- 最初の出来事の 1 秒前からガードを押している刃に、出来事を時刻の順に起こす。最後の行動の状態と、出来事ごとの結果を返す
local function nagasu(list: { Dekigoto }): (ActionState.State, { Kekka })
	local held = true
	-- 通常攻撃は手裏剣セットの1段目（反撃の後はコンボが途切れる。途切れさせるのは CombatService）
	local function timelineOf(action: string): ActionState.Timeline?
		if action == "Guard" then
			return if held then GUARD_TIMELINE else nil
		elseif action == "Attack" then
			return Config.Bukishu.Shuriken.Attack[1]
		end
		return HANNO[action]
	end
	local machine = ActionState.step(ActionState.new(), list[1].at - 1, "Guard", timelineOf)
	local counter = GuardCounter.new()
	local kekka: { Kekka } = {}
	for _, item in list do
		local now = item.at
		machine = ActionState.step(machine, now, nil, timelineOf)
		local uketsuke: string? = nil
		local outcome: Damage.Outcome? = nil
		if item.kind == "Press" then
			local result
			counter, result = GuardCounter.press(counter, now, GuardCounter.isKamae(machine.action), P)
			uketsuke = result
		elseif item.kind == "Front" or item.kind == "Back" then
			local who = defender(machine.action, machine.startedAt)
			who.guardHeld = held
			local resolved = Damage.resolve(who, attack(if item.kind == "Front" then FRONT else BEHIND), now)
			outcome = resolved
			local hanno = resolved.action
			if hanno then
				machine = ActionState.interrupt(hanno, now, HANNO[hanno])
			end
			if resolved.result == "Guard" then
				local result
				counter, result = GuardCounter.guard(counter, now, P)
				uketsuke = result
			end
		elseif item.kind == "Attack" then
			machine = ActionState.step(machine, now, "Attack", timelineOf)
		elseif item.kind == "Release" then
			held = false
			machine = ActionState.finish(machine, "Guard")
			counter = GuardCounter.release(counter)
		end
		if uketsuke == "Hatsudo" then
			-- 今の行動（ガードかガードで受けた硬直）と先行入力を捨てて反撃を始める
			machine = ActionState.interrupt(GuardCounter.ACTION, now, SECTION.Timeline)
		end
		table.insert(kekka, { uketsuke = uketsuke, outcome = outcome })
	end
	return machine, kekka
end

-- 受付の結果だけを順に並べる（窓口の DumpGuardCounter の log と同じ並び）
local function uketsukeOf(kekka: { Kekka }): { string }
	local list = {}
	for _, item in kekka do
		if item.uketsuke then
			table.insert(list, item.uketsuke)
		end
	end
	return list
end

-- list の後ろに extra を足した出来事
local function tsuzukete(list: { Dekigoto }, extra: { Dekigoto }): { Dekigoto }
	local all = table.clone(list)
	for _, item in extra do
		table.insert(all, item)
	end
	return all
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
	for index = 0, 19 do
		table.insert(guards, 10.55 + index * 0.3)
	end
	local mash = {}
	for index = 0, 30 do
		table.insert(mash, 10 + index * 0.1)
	end
	-- 3 秒の連打で 10 回受けても、反撃は連打の始めの 1 回まで
	expect(count(mash, guards) <= 1).toBe(true)
	-- 受ける瞬間に合わせて、反撃の後の間隔を空けて1回ずつ押せば、そのたびに成り立つ
	local aimed = { guards[1] - 0.05, guards[8] - 0.05, guards[15] - 0.05 }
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

test(
	"上忍と首領を交互の反撃で拘束し続けない（反撃で吹き飛ばしてから起き上がるまでより長く、反応を延ばさない）",
	function()
		local reaction = Config.EnemyReaction
		local hit = SECTION.Timeline.Hits :: { Config.HitDef }
		-- 平らな地面で吹き飛んでから着地するまで（上忍と首領は JoninScale を掛けて短く飛ぶ）
		local lift = hit[1].Knockback * reaction.KnockbackLift * reaction.JoninScale
		local flight = 2 * lift / reaction.Gravity
		local tsuzuku = flight + reaction.Down + reaction.GetUp
		expect(SECTION.JoninKankaku > tsuzuku).toBe(true)
		-- 2人が 0.1 秒ごとに交互に反撃を当てても、吹き飛ばすのは JoninKankaku 秒に1回まで
		local lastAt: number? = nil
		local count = 0
		for index = 0, 59 do
			local now = 10 + index * 0.1
			if GuardCounter.joninHanno(lastAt, now, SECTION.JoninKankaku, nil) then
				lastAt = now
				count += 1
			end
		end
		expect(count <= math.floor(6 / SECTION.JoninKankaku + EPS) + 1).toBe(true)
		-- 最初から無効にはしない（JoninKankaku 秒ごとには吹き飛ばす）
		expect(count >= 2).toBe(true)
	end
)

test(
	"反撃は成功から命中の HogoAto 秒後まで無敵で、過ぎたら通常どおり受ける（ガードでもない）",
	function()
		local hogo = SECTION.Timeline.Startup + SECTION.HogoAto
		local during = Damage.resolve(defender("GuardCounter", 10), attack(FRONT), 10 + hogo - 0.01)
		expect(during.result).toBe("Invulnerable")
		expect(during.amount).toBe(0)
		local after = Damage.resolve(defender("GuardCounter", 10), attack(FRONT), 10 + hogo + 0.001)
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
		local timeline = SECTION.Timeline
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
	"外れた試行（早すぎ・遅すぎ・連打・反撃の後の間隔の中）はガードのままで、続く正面は被ダメージ 0 で受け、背面は無敵にならずに受ける",
	function()
		local reis: { { name: string, dekigoto: { Dekigoto }, uketsuke: { string } } } = {
			-- 押してから Senko 秒を過ぎた被弾（Studio の確認の「押してから 0.4 秒後の被弾」）
			{
				name = "早すぎ",
				dekigoto = { { at = 10, kind = "Press" }, { at = 10.4, kind = "Front" } },
				uketsuke = { "Machi", "Kiroku" },
			},
			-- ガードの成功から Ato 秒を過ぎた押下
			{
				name = "遅すぎ",
				dekigoto = { { at = 10, kind = "Front" }, { at = 10 + P.Ato + 0.05, kind = "Press" } },
				uketsuke = { "Kiroku", "Machi" },
			},
			-- 早すぎた押下から Renda 秒の中の押し直し（ガードの成功から Ato 秒の中でも試行にしない）
			{
				name = "連打",
				dekigoto = {
					{ at = 10, kind = "Press" },
					{ at = 10.2, kind = "Front" },
					{ at = 10.3, kind = "Press" },
				},
				uketsuke = { "Machi", "Kiroku", "Renda" },
			},
			-- 反撃が終わってガードへ戻った後の、Kankaku 秒の中に受けてから押した2回目
			{
				name = "間隔の中",
				dekigoto = {
					{ at = 10, kind = "Front" },
					{ at = 10.05, kind = "Press" },
					{ at = 11.5, kind = "Front" },
					{ at = 11.55, kind = "Press" },
				},
				uketsuke = { "Kiroku", "Hatsudo", "Kankaku", "Kankaku" },
			},
		}
		local koChoku = ActionState.duration(Config.Action.GuardHit)
		for _, rei in reis do
			local machine, kekka = nagasu(rei.dekigoto)
			expect(uketsukeOf(kekka)).toEqual(rei.uketsuke)
			-- 外れた後は反撃を始めず、ガードかガードで受けた硬直のまま
			if not GuardCounter.isKamae(machine.action) then
				error(`{rei.name}: 外れた後の行動が {machine.action}`, 0)
			end
			-- 先行の窓を過ぎてから正面で受けても、ガードで被ダメージ 0。硬直が明けたらガードへ戻る
			local last = rei.dekigoto[#rei.dekigoto].at
			local front = tsuzukete(rei.dekigoto, {
				{ at = last + 0.6, kind = "Front" },
				{ at = last + 0.6 + koChoku + 0.01, kind = "Tick" },
			})
			local modori, frontKekka = nagasu(front)
			local guarded = frontKekka[#front - 1]
			local guardOutcome = guarded.outcome :: Damage.Outcome
			expect(guardOutcome.result).toBe("Guard")
			expect(guardOutcome.amount).toBe(0)
			expect(guardOutcome.action).toBe("GuardHit")
			expect(guarded.uketsuke).toBe("Kiroku")
			expect(modori.action).toBe("Guard")
			-- 外れた試行は無敵を与えない（背後からは通常どおり受けてのけぞる）
			local back = tsuzukete(rei.dekigoto, { { at = last + 0.6, kind = "Back" } })
			local _, backKekka = nagasu(back)
			local backOutcome = backKekka[#back].outcome :: Damage.Outcome
			expect(backOutcome.result).toBe("Hit")
			expect(backOutcome.amount > 0).toBe(true)
			expect(backOutcome.action).toBe("Flinch")
		end
	end
)

test(
	"反撃の後は、何も押さなければガードへ戻り（離していれば待機）、通常攻撃は反撃のキャンセル受付から続く",
	function()
		local timeline = SECTION.Timeline
		-- 正面から受けた 0.05 秒後の押下で反撃を始める
		local hajime = 10.05
		local seiko: { Dekigoto } = { { at = 10, kind = "Front" }, { at = hajime, kind = "Press" } }
		local cancel = hajime + timeline.CancelFrom
		local owari = hajime + ActionState.duration(timeline)
		local function sonoAto(extra: { Dekigoto }): ActionState.State
			local machine, kekka = nagasu(tsuzukete(seiko, extra))
			expect(kekka[2].uketsuke).toBe("Hatsudo")
			return machine
		end
		-- 押したままなら終わった時点でガードへ戻り、反撃の途中で離していれば待機に戻る
		expect(sonoAto({ { at = owari + 0.01, kind = "Tick" } }).action).toBe("Guard")
		local hanashita = sonoAto({ { at = hajime + 0.1, kind = "Release" }, { at = owari + 0.01, kind = "Tick" } })
		expect(hanashita.action).toBe(nil)
		for _, hanasu in { false, true } do
			local mae: { Dekigoto } = if hanasu then { { at = hajime + 0.1, kind = "Release" } } else {}
			-- キャンセル受付の前に押した通常攻撃は、先行入力にして受付で始める（ガードへ戻るのを待たない）
			local oshita = tsuzukete(mae, { { at = cancel - 0.1, kind = "Attack" } })
			local machi = sonoAto(oshita)
			expect(machi.action).toBe(GuardCounter.ACTION)
			expect(machi.buffered).toBe("Attack")
			local tsuzuki = sonoAto(tsuzukete(oshita, { { at = cancel + 0.001, kind = "Tick" } }))
			expect(tsuzuki.action).toBe("Attack")
			expect(tsuzuki.startedAt).toBe(cancel + 0.001)
			-- 受付の後に押した通常攻撃はすぐ始める
			local sugu = sonoAto(tsuzukete(mae, { { at = cancel + 0.01, kind = "Attack" } }))
			expect(sugu.action).toBe("Attack")
			expect(sugu.startedAt).toBe(cancel + 0.01)
		end
		-- ガードへ戻った後に押した通常攻撃もすぐ始める
		local guardKara = sonoAto({ { at = owari + 0.01, kind = "Tick" }, { at = owari + 0.1, kind = "Attack" } })
		expect(guardKara.action).toBe("Attack")
		expect(guardKara.startedAt).toBe(owari + 0.1)
	end
)

test(
	"Config の受付の窓と反撃の技は、PM の仮案（先行 0.15・後 0.25・連打 0.35、技の終わりから再発動 0.5・命中から無敵 0.2、前方 140 度・半径 8・通常攻撃1発・初速 45）",
	function()
		expect(P.Senko).toBe(0.15)
		expect(P.Ato).toBe(0.25)
		expect(P.Renda).toBe(0.35)
		expect(SECTION.Saihatsudo).toBe(0.5)
		expect(SECTION.HogoAto).toBe(0.2)
		local timeline = SECTION.Timeline
		local hits = timeline.Hits :: { Config.HitDef }
		expect(#hits).toBe(1)
		expect(hits[1].Shape).toEqual({ Kind = "Sector", Radius = 8, Angle = 140 })
		expect(hits[1].Reaction).toBe("Knockback")
		expect(hits[1].Knockback).toBe(45)
		-- 威力は手裏剣の通常攻撃の1段目と同じ
		local first = (Config.Bukishu.Shuriken.Attack[1].Hits :: { Config.HitDef })[1]
		expect(hits[1].Power).toBe(first.Power)
		-- 前方の扇はガードの正面の角度と同じ。その場で出し、終わったらガードへ戻る
		expect(hits[1].Shape.Angle).toBe(Config.Guard.Angle)
		expect(timeline.Advance).toBe(0)
		expect(timeline.Next).toBe("Guard")
		-- 無敵は判定が出た後まで続き、反撃の全体より短い。再発動の間隔は反撃の全体より長い
		local duration = ActionState.duration(timeline)
		local hogo = GuardCounterJikan.mutekiOf(timeline)
		expect(hogo >= timeline.Startup + timeline.Active).toBe(true)
		expect(hogo < duration).toBe(true)
		expect(P.Kankaku > duration).toBe(true)
		expect(timeline.CancelFrom <= duration).toBe(true)
	end
)
