--!strict
local ActionState = require("./ActionState")
local Config = require("./Config")
local Damage = require("./Damage")
local Stats = require("./Stats")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 受ける側は原点に立って -Z を向き、攻撃は正面の 5 スタッド先から来る
local ORIGIN = vector.create(0, 0, -5)
local BEHIND = vector.create(0, 0, 5)

local function defender(overrides: { [string]: any }?): Damage.Defender
	local result: { [string]: any } = {
		action = nil,
		startedAt = 0,
		defense = 10,
		forceField = false,
		invulnerableUntil = 0,
		flinchImmuneUntil = 0,
		position = vector.create(0, 0, 0),
		facing = vector.create(0, 0, -1),
	}
	for key, value in overrides or {} do
		result[key] = value
	end
	return result :: any
end

local function attack(power: number, reaction: Damage.Reaction): Damage.Attack
	return { origin = ORIGIN, power = power, reaction = reaction }
end

test("防御の高いキャラクターほど被ダメージが小さい", function()
	local jin = Stats.baseOf("Jin") :: Stats.Values
	local kanaOni = Stats.baseOf("KanaOni") :: Stats.Values
	local toJin = Damage.resolve(defender({ defense = jin.Defense }), attack(30, "None"), 10)
	local toKanaOni = Damage.resolve(defender({ defense = kanaOni.Defense }), attack(30, "None"), 10)
	expect(toJin.result).toBe("Hit")
	expect(toJin.amount).toBeNear(Stats.damage(1, 30, jin.Defense))
	expect(toKanaOni.amount < toJin.amount).toBe(true)
end)

test("奥義の最中は無敵で、ダメージも反応もゲージの増加も無い", function()
	local outcome = Damage.resolve(defender({ action = "Ougi" }), attack(30, "Knockback"), 10)
	expect(outcome.result).toBe("Invulnerable")
	expect(outcome.amount).toBe(0)
	expect(outcome.action).toBe(nil)
	expect(outcome.gauge).toBe(0)
end)

test("緊急回避は始めてから Invulnerable 秒だけ無敵", function()
	local seconds = Config.KinkyuKaihi.Invulnerable
	local during =
		Damage.resolve(defender({ action = "KinkyuKaihi", startedAt = 10 }), attack(30, "Flinch"), 10 + seconds - 0.01)
	expect(during.result).toBe("Invulnerable")
	expect(during.amount).toBe(0)
	local after =
		Damage.resolve(defender({ action = "KinkyuKaihi", startedAt = 10 }), attack(30, "Flinch"), 10 + seconds)
	expect(after.result).toBe("Hit")
end)

test("ForceField を持つ間と、無敵が切れる時刻の前は無敵", function()
	expect(Damage.resolve(defender({ forceField = true }), attack(30, "Flinch"), 10).result).toBe("Invulnerable")
	expect(Damage.resolve(defender({ invulnerableUntil = 11 }), attack(30, "Flinch"), 10).result).toBe("Invulnerable")
	expect(Damage.resolve(defender({ invulnerableUntil = 10 }), attack(30, "Flinch"), 10).result).toBe("Hit")
end)

test(
	"ガードの最中は正面からの攻撃を被ダメージ 0 で受け、ガードの硬直を起こす",
	function()
		for _, action in { "Guard", "GuardHit" } do
			local outcome = Damage.resolve(defender({ action = action }), attack(30, "Knockback"), 10)
			expect(outcome.result).toBe("Guard")
			expect(outcome.amount).toBe(0)
			expect(outcome.action).toBe("GuardHit")
			expect(outcome.gauge).toBe(0)
		end
	end
)

test("ガードの最中でも背後と真横からの攻撃は通常どおり受ける", function()
	local fromBehind =
		Damage.resolve(defender({ action = "Guard" }), { origin = BEHIND, power = 30, reaction = "Flinch" }, 10)
	expect(fromBehind.result).toBe("Hit")
	expect(fromBehind.amount > 0).toBe(true)
	expect(fromBehind.action).toBe("Flinch")
	local fromSide = Damage.resolve(
		defender({ action = "Guard" }),
		{ origin = vector.create(5, 0, 0), power = 30, reaction = "Flinch" },
		10
	)
	expect(fromSide.result).toBe("Hit")
end)

test(
	"ガードできない攻撃（秘計の火や爆発）は、ガードの最中に正面から来ても受ける",
	function()
		local outcome = Damage.resolve(
			defender({ action = "Guard" }),
			{ origin = ORIGIN, power = 30, reaction = "Knockback", guardable = false },
			10
		)
		expect(outcome.result).toBe("Hit")
		expect(outcome.amount > 0).toBe(true)
		expect(outcome.action).toBe("Down")
	end
)

test("ガードしていなければ正面からの攻撃も受ける", function()
	expect(Damage.resolve(defender(), attack(30, "Flinch"), 10).result).toBe("Hit")
end)

test(
	"ガードを押したまま正面から続けて受けると、毎回被ダメージ 0 でガードの硬直をやり直す（今までどおり）",
	function()
		-- 押している（guardHeld が true）か、省いたとき
		for index = 1, 2 do
			local held: boolean? = if index == 1 then true else nil
			for i = 0, 5 do
				local action = if i == 0 then "Guard" else "GuardHit"
				local now = 10 + i * 0.1
				local outcome = Damage.resolve(
					defender({ action = action, startedAt = now - 0.1, guardHeld = held }),
					attack(30, "Flinch"),
					now
				)
				expect(outcome.result).toBe("Guard")
				expect(outcome.amount).toBe(0)
				expect(outcome.action).toBe("GuardHit")
				expect(outcome.gauge).toBe(0)
			end
		end
	end
)

test(
	"ガードを離した後に残ったガードで受けた硬直の最中は、正面からもガードしていないときと同じに受け、硬直をやり直さない（#56）",
	function()
		for _, reaction in Damage.reactions do
			for _, immuneUntil in { 0, 20 } do
				local released = Damage.resolve(
					defender({
						action = "GuardHit",
						startedAt = 9.9,
						guardHeld = false,
						flinchImmuneUntil = immuneUntil,
					}),
					attack(30, reaction),
					10
				)
				local idle = Damage.resolve(defender({ flinchImmuneUntil = immuneUntil }), attack(30, reaction), 10)
				expect(released.result).toBe("Hit")
				expect(released.amount).toBeNear(idle.amount)
				expect(released.amount > 0).toBe(true)
				expect(released.gauge).toBeNear(idle.gauge)
				expect(released.action).toBe(idle.action)
				expect(released.invulnerableUntil).toBe(idle.invulnerableUntil)
				expect(released.flinchImmuneUntil).toBe(idle.flinchImmuneUntil)
				expect(released.oshimodoshi ~= nil).toBe(idle.oshimodoshi ~= nil)
				expect(released.action ~= "GuardHit").toBe(true)
			end
		end
		-- のけぞらない間でなければのけぞり、のけぞらない間ならダメージだけで反応しない（硬直を延ばさない）
		local flinch = Damage.resolve(
			defender({ action = "GuardHit", startedAt = 9.9, guardHeld = false }),
			attack(30, "Flinch"),
			10
		)
		expect(flinch.action).toBe("Flinch")
		local immune = Damage.resolve(
			defender({ action = "GuardHit", startedAt = 9.9, guardHeld = false, flinchImmuneUntil = 20 }),
			attack(30, "Flinch"),
			10
		)
		expect(immune.action).toBe(nil)
		-- 背後・ガードできない攻撃・無敵は今までどおり
		expect(
			Damage.resolve(
				defender({ action = "GuardHit", guardHeld = false }),
				{ origin = BEHIND, power = 30, reaction = "Flinch" },
				10
			).result
		).toBe("Hit")
		expect(
			Damage.resolve(
				defender({ action = "GuardHit", guardHeld = false, forceField = true }),
				attack(30, "Flinch"),
				10
			).result
		).toBe("Invulnerable")
		-- 離している間の待機・攻撃中も、今までどおり受ける
		expect(Damage.resolve(defender({ guardHeld = false }), attack(30, "Flinch"), 10).result).toBe("Hit")
	end
)

-- 被ダメージの窓口（DamageService）と行動の状態遷移（ActionService）の流れ。ガードを押したまま、正面から 0.1 秒ごとに
-- 受け続け、途中で離す。passHeld が false なら、ガードを押しているかを渡さない（前の決まり）。
-- 離してからの、動ける（待機の）フレームの数・ガードで受けた回数・受けたダメージの回数・最後の行動を返す
local function guardThenRelease(passHeld: boolean): (number, number, number, string?)
	local guard: ActionState.Timeline = { Startup = 0, Active = math.huge, Recovery = 0, CancelFrom = 0, Advance = 0 }
	local held = true
	local function timelineOf(action: string): ActionState.Timeline?
		if action == "Guard" then
			return if held then guard else nil
		end
		return (Config.Action :: any)[action]
	end
	local frame = 1 / 60
	local releaseAt = 1.05
	local endAt = 4
	local machine = ActionState.step(ActionState.new(), 0, "Guard", timelineOf)
	local flinchImmuneUntil = 0
	local nextHit = 0.1
	local idleFrames, guarded, hurt = 0, 0, 0
	local t = 0
	while t <= endAt do
		if held and t >= releaseAt then
			-- ActionService の releaseGuard と同じ
			held = false
			machine = ActionState.discard(ActionState.finish(machine, "Guard"), "KinkyuKaihi")
		end
		machine = ActionState.step(machine, t, nil, timelineOf)
		if t >= nextHit - 1e-9 then
			nextHit += 0.1
			local outcome = Damage.resolve(
				defender({
					action = machine.action,
					startedAt = machine.startedAt,
					flinchImmuneUntil = flinchImmuneUntil,
					guardHeld = if passHeld then held else nil,
				}),
				attack(5, "Flinch"),
				t
			)
			flinchImmuneUntil = outcome.flinchImmuneUntil
			if not held then
				if outcome.result == "Guard" then
					guarded += 1
				elseif outcome.amount > 0 then
					hurt += 1
				end
			end
			local reaction = outcome.action
			if reaction then
				machine = ActionState.interrupt(reaction, t, (Config.Action :: any)[reaction])
			end
		end
		if not held and machine.action == nil then
			idleFrames += 1
		end
		t += frame
	end
	return idleFrames, guarded, hurt, machine.action
end

test(
	"ガードを押したまま正面から受け続けて離すと、残りの硬直とのけぞりの後は、受け続けても動ける（#56）",
	function()
		local idleFrames, guarded, hurt = guardThenRelease(true)
		-- 離した後はガードで受けず、毎回ダメージを受ける（意図しない無敵にしない）
		expect(guarded).toBe(0)
		expect(hurt > 0).toBe(true)
		-- 離してから 3 秒弱のうち、のけぞり（0.35 秒）と、のけぞらない間（1 秒）の後ののけぞりの間のほかは動ける
		local flinch = ActionState.duration(Config.Action.Flinch)
		local cycle = flinch + Config.Damage.FlinchImmunity
		local seconds = 4 - 1.05
		local maxLocked = (math.floor(seconds / cycle) + 1) * flinch + ActionState.duration(Config.Action.GuardHit)
		expect(idleFrames / 60 >= seconds - maxLocked - 0.1).toBe(true)

		-- 前の決まり（ガードを押しているかを見ない）なら、離した後も硬直をやり直し続けて動けず、無傷のまま
		local oldIdle, oldGuarded, oldHurt, oldAction = guardThenRelease(false)
		expect(oldIdle).toBe(0)
		expect(oldGuarded > 20).toBe(true)
		expect(oldHurt).toBe(0)
		expect(oldAction).toBe("GuardHit")
	end
)

test(
	"ガードを離した後に残った硬直が明けた後の次の被弾と、押し直したガードは今までどおり",
	function()
		-- 硬直が明けて待機に戻った後は、ガードしていないときと同じにのけぞる
		local after = Damage.resolve(defender({ guardHeld = false }), attack(30, "Flinch"), 10.3)
		expect(after.result).toBe("Hit")
		expect(after.action).toBe("Flinch")
		-- 残った硬直の間にガードを押し直したら、正面はまたガードで受ける
		local again = Damage.resolve(
			defender({ action = "GuardHit", startedAt = 9.9, guardHeld = true }),
			attack(30, "Flinch"),
			10
		)
		expect(again.result).toBe("Guard")
		expect(again.action).toBe("GuardHit")
	end
)

test("攻撃中は無敵ではない", function()
	local outcome = Damage.resolve(defender({ action = "Attack" }), attack(30, "Flinch"), 10)
	expect(outcome.result).toBe("Hit")
	expect(outcome.action).toBe("Flinch")
end)

test("のけぞりの攻撃はのけぞりを始め、明けてからしばらくはのけぞらない", function()
	local first = Damage.resolve(defender(), attack(10, "Flinch"), 10)
	expect(first.action).toBe("Flinch")
	local immuneUntil = 10 + ActionState.duration(Config.Action.Flinch) + Config.Damage.FlinchImmunity
	expect(first.flinchImmuneUntil).toBeNear(immuneUntil)

	local during = Damage.resolve(defender({ flinchImmuneUntil = first.flinchImmuneUntil }), attack(10, "Flinch"), 10.5)
	expect(during.result).toBe("Hit")
	expect(during.amount > 0).toBe(true)
	expect(during.action).toBe(nil)

	local after =
		Damage.resolve(defender({ flinchImmuneUntil = first.flinchImmuneUntil }), attack(10, "Flinch"), immuneUntil)
	expect(after.action).toBe("Flinch")
end)

test(
	"のけぞらない間を貫く攻撃はのけぞらせ、無敵・ガード・鬼神化は貫かない（#108）",
	function()
		local tsuranuku: Damage.Attack = { origin = ORIGIN, power = 10, reaction = "Flinch", tsuranuku = true }
		local during = Damage.resolve(defender({ flinchImmuneUntil = 20 }), tsuranuku, 10)
		expect(during.action).toBe("Flinch")
		expect(during.flinchImmuneUntil > 20 - 10).toBe(true)
		expect(Damage.resolve(defender({ invulnerableUntil = 20 }), tsuranuku, 10).action).toBe(nil)
		expect(Damage.resolve(defender({ forceField = true }), tsuranuku, 10).action).toBe(nil)
		local kishin = Damage.resolve(defender({ noFlinch = true, flinchImmuneUntil = 20 }), tsuranuku, 10)
		expect(kishin.action).toBe(nil)
		expect(kishin.funbari).toBe(true)
	end
)

test("吹き飛びと打ち上げはダウンにし、起き上がった後まで無敵にする", function()
	for _, reaction in { "Knockback", "Launch" } :: { Damage.Reaction } do
		local outcome = Damage.resolve(defender(), attack(10, reaction), 10)
		expect(outcome.action).toBe("Down")
		local getUpEnd = 10 + ActionState.duration(Config.Action.Down) + ActionState.duration(Config.Action.GetUp)
		expect(outcome.invulnerableUntil).toBeNear(getUpEnd + Config.Damage.GetUpInvulnerable)
	end
	expect(Config.Action.Down.Next).toBe("GetUp")
end)

test("のけぞらない間でもダウンは起こす", function()
	local outcome = Damage.resolve(defender({ flinchImmuneUntil = 20 }), attack(10, "Knockback"), 10)
	expect(outcome.action).toBe("Down")
end)

test("のけぞらない状態（鬼神化）ではのけぞりを起こさず、ダメージは受ける", function()
	local outcome = Damage.resolve(defender({ noFlinch = true }), attack(10, "Flinch"), 10)
	expect(outcome.result).toBe("Hit")
	expect(outcome.amount > 0).toBe(true)
	expect(outcome.action).toBe(nil)
	expect(outcome.flinchImmuneUntil).toBe(0)
end)

test("のけぞらない状態でも、吹き飛びと打ち上げはダウンにする", function()
	for _, reaction in { "Knockback", "Launch" } :: { Damage.Reaction } do
		local outcome = Damage.resolve(defender({ noFlinch = true }), attack(10, reaction), 10)
		expect(outcome.action).toBe("Down")
	end
end)

test("反応の無い攻撃はダメージだけで中断しない", function()
	local outcome = Damage.resolve(defender(), attack(10, "None"), 10)
	expect(outcome.result).toBe("Hit")
	expect(outcome.action).toBe(nil)
	expect(outcome.flinchImmuneUntil).toBe(0)
	expect(outcome.invulnerableUntil).toBe(0)
end)

test("奥義ゲージは受けたダメージ × GainPerDamageTaken だけ溜まる", function()
	local outcome = Damage.resolve(defender({ defense = 0 }), attack(40, "None"), 10)
	expect(outcome.amount).toBe(40)
	expect(outcome.gauge).toBeNear(40 * Config.Ougi.GainPerDamageTaken)
end)

-- 押し戻し（#99 の PM判断 2026-10-23）

local function near(a: vector, b: vector): boolean
	return vector.magnitude(a - b) < 1e-6
end

test(
	"地上でのけぞりを始めた当たりは、攻撃元から離れる水平の向きに押し戻す",
	function()
		-- 攻撃は正面（-Z）から来るので、後ろ（+Z）へ押し戻す
		local outcome = Damage.resolve(defender(), attack(10, "Flinch"), 10)
		expect(outcome.action).toBe("Flinch")
		local muki = outcome.oshimodoshi :: vector
		expect(muki ~= nil).toBe(true)
		expect(near(muki, vector.create(0, 0, 1))).toBe(true)

		-- 斜め上の右から来たら、高さを除いて左下へ（長さ 1）
		local fromRight =
			Damage.resolve(defender(), { origin = vector.create(3, 6, -3), power = 10, reaction = "Flinch" }, 10)
		local diagonal = fromRight.oshimodoshi :: vector
		expect(diagonal.y).toBe(0)
		expect(vector.magnitude(diagonal)).toBeNear(1)
		expect(near(diagonal, vector.normalize(vector.create(-1, 0, 1)))).toBe(true)
	end
)

test("攻撃元と重なっているときは、向いている向きの後ろへ押し戻す", function()
	local outcome = Damage.resolve(
		defender({ facing = vector.create(1, 0, 0) }),
		{ origin = vector.create(0, 3, 0), power = 10, reaction = "Flinch" },
		10
	)
	expect(near(outcome.oshimodoshi :: vector, vector.create(-1, 0, 0))).toBe(true)
	expect(Damage.oshimodoshiMuki(vector.zero, vector.create(0, 1, 0), vector.zero)).toBe(nil)
end)

test(
	"のけぞらない間・鬼神化・無敵・ダウン・空中・反応の無い攻撃では押し戻さない",
	function()
		local cases: { { name: string, state: { [string]: any }, reaction: Damage.Reaction } } = {
			{ name = "のけぞらない間", state = { flinchImmuneUntil = 20 }, reaction = "Flinch" },
			{ name = "鬼神化", state = { noFlinch = true }, reaction = "Flinch" },
			{ name = "奥義", state = { action = "Ougi" }, reaction = "Flinch" },
			{ name = "緊急回避", state = { action = "KinkyuKaihi", startedAt = 10 }, reaction = "Flinch" },
			{ name = "無敵", state = { invulnerableUntil = 20 }, reaction = "Flinch" },
			{ name = "ForceField", state = { forceField = true }, reaction = "Flinch" },
			{ name = "空中", state = { airborne = true }, reaction = "Flinch" },
			{ name = "吹き飛び", state = {}, reaction = "Knockback" },
			{ name = "打ち上げ", state = {}, reaction = "Launch" },
			{ name = "反応なし", state = {}, reaction = "None" },
		}
		for _, case in cases do
			local outcome = Damage.resolve(defender(case.state), attack(10, case.reaction), 10)
			if outcome.oshimodoshi ~= nil then
				error(`{case.name} で押し戻した`)
			end
		end
		-- 空中でものけぞりは今までどおり起こす（押し戻さないだけ）
		expect(Damage.resolve(defender({ airborne = true }), attack(10, "Flinch"), 10).action).toBe("Flinch")
	end
)

test("正面で防いだ当たりは地上なら攻撃元から離れる向きを返す（#56）", function()
	for _, action in { "Guard", "GuardHit" } do
		local outcome = Damage.resolve(defender({ action = action }), attack(10, "Flinch"), 10)
		expect(outcome.result).toBe("Guard")
		expect(outcome.amount).toBe(0)
		expect(near(outcome.oshimodoshi :: vector, vector.create(0, 0, 1))).toBe(true)
	end
	-- 強打でも向きは同じ（距離は GuardOshi が決める）
	local kyoda = Damage.resolve(defender({ action = "Guard" }), attack(10, "Knockback"), 10)
	expect(near(kyoda.oshimodoshi :: vector, vector.create(0, 0, 1))).toBe(true)
	-- 斜めの正面からは、向きを変えずに攻撃元から離れる
	local naname = Damage.resolve(
		defender({ action = "Guard" }),
		{ origin = vector.create(3, 0, -3), power = 10, reaction = "Flinch" },
		10
	)
	expect(naname.result).toBe("Guard")
	local diagonal = naname.oshimodoshi :: vector
	expect(math.abs(diagonal.x + math.sqrt(0.5)) < 1e-6).toBe(true)
	expect(math.abs(diagonal.z - math.sqrt(0.5)) < 1e-6).toBe(true)
end)

test(
	"ガードでも無敵・空中・側面と背面の被弾では、防いだ押し戻しをしない（#56）",
	function()
		-- 無敵の間は当たらない
		local muteki = Damage.resolve(defender({ action = "Guard", invulnerableUntil = 20 }), attack(10, "Flinch"), 10)
		expect(muteki.result).toBe("Invulnerable")
		expect(muteki.oshimodoshi).toBe(nil)
		-- 空中で防いでも動かさない
		local kuchu = Damage.resolve(defender({ action = "GuardHit", airborne = true }), attack(10, "Flinch"), 10)
		expect(kuchu.result).toBe("Guard")
		expect(kuchu.oshimodoshi).toBe(nil)
		-- 背面は被弾（反応はのけぞりの決まりのまま）
		local haimen =
			Damage.resolve(defender({ action = "Guard" }), { origin = BEHIND, power = 10, reaction = "None" }, 10)
		expect(haimen.result).toBe("Hit")
		expect(haimen.oshimodoshi).toBe(nil)
	end
)

test(
	"攻撃中に当たってのけぞったら押し戻し、のけぞらない間に当たったら攻撃を止めず押し戻さない",
	function()
		local first = Damage.resolve(defender({ action = "Attack", startedAt = 9.9 }), attack(10, "Flinch"), 10)
		expect(first.action).toBe("Flinch")
		expect(first.oshimodoshi ~= nil).toBe(true)
		local during = Damage.resolve(
			defender({ action = "Attack", startedAt = 11, flinchImmuneUntil = first.flinchImmuneUntil }),
			attack(10, "Flinch"),
			11.1
		)
		expect(during.action).toBe(nil)
		expect(during.oshimodoshi).toBe(nil)
	end
)

test(
	"囲まれて続けて当たっても、押し戻しはのけぞり1回に1回で、動けない時間を延ばさない",
	function()
		-- 0.1 秒ごとに 3 秒間当て続ける
		local state = defender()
		local pushedAt: { number } = {}
		for i = 0, 30 do
			local now = 10 + i * 0.1
			local outcome = Damage.resolve(state, attack(1, "Flinch"), now)
			state = defender({ flinchImmuneUntil = outcome.flinchImmuneUntil })
			if outcome.oshimodoshi then
				expect(outcome.action).toBe("Flinch")
				table.insert(pushedAt, now)
			end
		end
		-- のけぞり（0.35 秒）と、明けてからのけぞらない間（1 秒）を合わせた間隔より詰めて押さない
		local interval = ActionState.duration(Config.Action.Flinch) + Config.Damage.FlinchImmunity
		expect(#pushedAt >= 2).toBe(true)
		expect(#pushedAt <= math.floor(3 / interval) + 1).toBe(true)
		for i = 2, #pushedAt do
			expect(pushedAt[i] - pushedAt[i - 1] >= interval - 1e-9).toBe(true)
		end
		-- 押し戻している間はのけぞりの中に収まる（動けない時間はのけぞりのまま）
		expect(Config.Damage.OshimodoshiDistance > 0).toBe(true)
		expect(Config.Damage.OshimodoshiDuration > 0).toBe(true)
		expect(Config.Damage.OshimodoshiDuration < ActionState.duration(Config.Action.Flinch)).toBe(true)
	end
)

test("鬼神化でのけぞりの攻撃を受けたら踏ん張り、ほかでは踏ん張らない", function()
	local kishinka = Damage.resolve(defender({ noFlinch = true }), attack(10, "Flinch"), 10)
	expect(kishinka.funbari).toBe(true)
	expect(kishinka.action).toBe(nil)
	expect(kishinka.amount > 0).toBe(true)
	-- のけぞらない間に重なっていても踏ん張る
	expect(Damage.resolve(defender({ noFlinch = true, flinchImmuneUntil = 20 }), attack(10, "Flinch"), 10).funbari).toBe(
		true
	)

	expect(Damage.resolve(defender(), attack(10, "Flinch"), 10).funbari).toBe(false)
	expect(Damage.resolve(defender({ flinchImmuneUntil = 20 }), attack(10, "Flinch"), 10).funbari).toBe(false)
	for _, reaction in { "Knockback", "Launch", "None" } :: { Damage.Reaction } do
		expect(Damage.resolve(defender({ noFlinch = true }), attack(10, reaction), 10).funbari).toBe(false)
	end
	expect(Damage.resolve(defender({ noFlinch = true, action = "Guard" }), attack(10, "Flinch"), 10).funbari).toBe(
		false
	)
	expect(Damage.resolve(defender({ noFlinch = true, action = "Ougi" }), attack(10, "Flinch"), 10).funbari).toBe(false)
end)

test("引数の状態は書き換えない", function()
	local state = defender()
	Damage.resolve(state, attack(10, "Knockback"), 10)
	expect(state.invulnerableUntil).toBe(0)
	expect(state.flinchImmuneUntil).toBe(0)
end)

test("気絶の攻撃は気絶を始める。ダメージと奥義ゲージは受ける（#108）", function()
	local outcome = Damage.resolve(defender(), attack(10, "Kizetsu"), 10)
	expect(outcome.result).toBe("Hit")
	expect(outcome.action).toBe("Kizetsu")
	expect(outcome.amount > 0).toBe(true)
	expect(outcome.gauge > 0).toBe(true)
	expect(outcome.kizetsuImmuneUntil).toBe(
		10 + ActionState.duration(Config.Action.Kizetsu) + Config.Damage.KizetsuImmunity
	)
	expect(outcome.oshimodoshi).toBe(nil)
end)

test(
	"気絶しない間に受けた気絶の攻撃はのけぞりで、のけぞらない間ならダメージだけ（気絶を重ねない。#108）",
	function()
		local outcome = Damage.resolve(defender({ kizetsuImmuneUntil = 20 }), attack(10, "Kizetsu"), 10)
		expect(outcome.action).toBe("Flinch")
		local flinchImmune =
			Damage.resolve(defender({ kizetsuImmuneUntil = 20, flinchImmuneUntil = 20 }), attack(10, "Kizetsu"), 10)
		expect(flinchImmune.action).toBe(nil)
		expect(flinchImmune.result).toBe("Hit")
	end
)

test(
	"気絶は、攻撃を受けると起きる。のけぞらない間でも、反応の無い攻撃でも起きる（拘束を続けない。#108）",
	function()
		local sleeping = { action = "Kizetsu", startedAt = 10, flinchImmuneUntil = 30, kizetsuImmuneUntil = 19.5 }
		for _, reaction in { "None", "Flinch", "Kizetsu" } :: { Damage.Reaction } do
			local outcome = Damage.resolve(defender(sleeping), attack(10, reaction), 10.5)
			expect(outcome.action).toBe("Flinch")
			expect(outcome.kizetsuImmuneUntil).toBe(
				10.5 + ActionState.duration(Config.Action.Flinch) + Config.Damage.KizetsuImmunity
			)
		end
		for _, reaction in { "Knockback", "Launch" } :: { Damage.Reaction } do
			expect(Damage.resolve(defender(sleeping), attack(10, reaction), 10.5).action).toBe("Down")
		end
	end
)

test(
	"気絶の攻撃は、鬼神化は踏ん張り、無敵は受けず、正面のガードは防ぐ（#108）",
	function()
		local noFlinch = Damage.resolve(defender({ noFlinch = true }), attack(10, "Kizetsu"), 10)
		expect(noFlinch.action).toBe(nil)
		expect(noFlinch.funbari).toBe(true)
		local muteki = Damage.resolve(defender({ invulnerableUntil = 20 }), attack(10, "Kizetsu"), 10)
		expect(muteki.result).toBe("Invulnerable")
		expect(muteki.action).toBe(nil)
		local guard = Damage.resolve(defender({ action = "Guard", startedAt = 9 }), attack(10, "Kizetsu"), 10)
		expect(guard.result).toBe("Guard")
		expect(guard.action).toBe("GuardHit")
	end
)

-- Config の瞳術と同じ攻撃（窓口の MEMBER_AITE と同じ渡し方）
local function hitomiNoKogeki(): Damage.Attack
	local hit = (Config.Kata.Kojin :: any).Karma.KarmaHitomi.Hits[1]
	return {
		origin = ORIGIN,
		power = 10,
		reaction = hit.Reaction,
		tsuranuku = hit.Tsuranuku,
		futtobi = if hit.Futtobi then hit.Knockback else nil,
	}
end

test(
	"瞳術は飛ばさず、その場で 3 秒気絶させる。威力・予兆・射程・間隔は変えず、ほかの反応の秒も変えない（#108 の PM判断 2026-11-05 18:38）",
	function()
		local outcome = Damage.resolve(defender(), hitomiNoKogeki(), 10)
		expect(outcome.result).toBe("Hit")
		expect(outcome.action).toBe("Kizetsu")
		expect(outcome.futtobi).toBe(nil)
		expect(outcome.oshimodoshi).toBe(nil)
		expect(ActionState.duration(Config.Action.Kizetsu)).toBe(3)
		expect(Config.Action.Kizetsu.CancelFrom).toBe(3)
		expect(outcome.kizetsuImmuneUntil).toBe(10 + 3 + Config.Damage.KizetsuImmunity)
		-- 変えないもの
		local hitomi = (Config.Kata.Kojin :: any).Karma.KarmaHitomi
		expect(hitomi.Hits[1].Power).toBe(0.4)
		expect(hitomi.YobiDosa).toBe(1.2)
		expect(hitomi.Maai).toBe(20)
		expect(hitomi.Machi).toBe(13)
		expect(Config.Damage.KizetsuImmunity).toBe(8)
		expect(ActionState.duration(Config.Action.Flinch)).toBe(0.35)
		expect(ActionState.duration(Config.Action.Down)).toBe(0.8)
		expect(ActionState.duration(Config.Action.GetUp)).toBe(0.5)
	end
)

test(
	"鬼神化は瞳術を被害だけで踏ん張り、飛ばず気絶しない。無敵と正面のガードは変えない（#108 の PM判断 2026-11-05 18:38）",
	function()
		local hitomi = hitomiNoKogeki()
		local kishin = Damage.resolve(defender({ noFlinch = true }), hitomi, 10)
		expect(kishin.result).toBe("Hit")
		expect(kishin.amount > 0).toBe(true)
		expect(kishin.action).toBe(nil)
		expect(kishin.funbari).toBe(true)
		expect(kishin.futtobi).toBe(nil)
		expect(kishin.oshimodoshi).toBe(nil)
		-- 気絶を付けないので、次の気絶しない間を増やさない
		expect(kishin.kizetsuImmuneUntil).toBe(0)
		-- 気絶しない間でも同じ
		local immune = Damage.resolve(defender({ noFlinch = true, kizetsuImmuneUntil = 20 }), hitomi, 10)
		expect(immune.action).toBe(nil)
		expect(immune.funbari).toBe(true)
		expect(immune.futtobi).toBe(nil)
		-- 無敵と正面のガードでは何も起きない
		local muteki = Damage.resolve(defender({ noFlinch = true, invulnerableUntil = 20 }), hitomi, 10)
		expect(muteki.result).toBe("Invulnerable")
		expect(muteki.funbari).toBe(false)
		local guard = Damage.resolve(defender({ noFlinch = true, action = "Guard", startedAt = 9 }), hitomi, 10)
		expect(guard.result).toBe("Guard")
		expect(guard.futtobi).toBe(nil)
	end
)

test(
	"鬼神化の有無と気絶の間で、瞳術・通常・吹き飛びの反応を比べる（#108 の PM判断 2026-11-05 18:38）",
	function()
		local hitomi = hitomiNoKogeki()
		local tsujo: Damage.Attack = { origin = ORIGIN, power = 10, reaction = "Flinch" }
		-- 逢魔刻の波・カルマの無双の締めなど
		local futtobi: Damage.Attack = { origin = ORIGIN, power = 10, reaction = "Knockback", futtobi = 55 }
		local kizetsu = { action = "Kizetsu", startedAt = 9 }
		local kishin = { noFlinch = true }
		local kishinKizetsu = { noFlinch = true, action = "Kizetsu", startedAt = 9 }
		local kumi: { { state: any, attack: Damage.Attack, action: string?, funbari: boolean, tobu: boolean } } = {
			{ state = {}, attack = hitomi, action = "Kizetsu", funbari = false, tobu = false },
			{ state = {}, attack = tsujo, action = "Flinch", funbari = false, tobu = false },
			{ state = {}, attack = futtobi, action = "Down", funbari = false, tobu = true },
			-- 気絶の間は、瞳術でも起きる
			{ state = kizetsu, attack = hitomi, action = "Flinch", funbari = false, tobu = false },
			{ state = kizetsu, attack = tsujo, action = "Flinch", funbari = false, tobu = false },
			{ state = kizetsu, attack = futtobi, action = "Down", funbari = false, tobu = true },
			{ state = kishin, attack = hitomi, action = nil, funbari = true, tobu = false },
			{ state = kishin, attack = tsujo, action = nil, funbari = true, tobu = false },
			{ state = kishin, attack = futtobi, action = "Down", funbari = false, tobu = true },
			-- 気絶の後に鬼神化しても、当たれば起きる（自動では解かない）
			{ state = kishinKizetsu, attack = hitomi, action = "Flinch", funbari = false, tobu = false },
			{ state = kishinKizetsu, attack = tsujo, action = "Flinch", funbari = false, tobu = false },
			{ state = kishinKizetsu, attack = futtobi, action = "Down", funbari = false, tobu = true },
		}
		for _, k in kumi do
			local outcome = Damage.resolve(defender(k.state), k.attack, 10)
			expect(outcome.action).toBe(k.action)
			expect(outcome.funbari).toBe(k.funbari)
			expect(outcome.futtobi ~= nil).toBe(k.tobu)
			expect(outcome.amount > 0).toBe(true)
		end
	end
)

test(
	"途中で被弾したら 3 秒を待たずに起き、起きた時から次の気絶しない間を数え直す（#108 の PM判断 2026-11-05 18:38）",
	function()
		local at = 10
		local kizetsu = Damage.resolve(defender(), hitomiNoKogeki(), at)
		local sleeping = { action = "Kizetsu", startedAt = at, kizetsuImmuneUntil = kizetsu.kizetsuImmuneUntil }
		local tsujo = Damage.resolve(defender(sleeping), attack(10, "Flinch"), at + 1)
		expect(tsujo.action).toBe("Flinch")
		expect(tsujo.kizetsuImmuneUntil).toBe(
			at + 1 + ActionState.duration(Config.Action.Flinch) + Config.Damage.KizetsuImmunity
		)
		-- 吹き飛びはダウンで起きる
		local futtobi: Damage.Attack = { origin = ORIGIN, power = 10, reaction = "Knockback", futtobi = 55 }
		expect(Damage.resolve(defender(sleeping), futtobi, at + 1).action).toBe("Down")
	end
)

test(
	"瞳術を続けて受けても気絶はつながらず、3 秒が上限のまま、気絶しない間が明けるまで次の気絶は付かない（#108 の PM判断 2026-11-05 18:38）",
	function()
		-- 待ちを無視して 0.5 秒ごとに受け続けた最悪の場合
		local hitomi = hitomiNoKogeki()
		local action: string? = nil
		local startedAt = 0
		local immuneUntil = 0
		local flinchUntil = 0
		local kizetsuKaisu = 0
		local maeKizetsu = -math.huge
		local t = 0
		while t < 60 do
			if action == "Kizetsu" and t >= startedAt + 3 then
				action = nil
			end
			local outcome = Damage.resolve(
				defender({
					action = action,
					startedAt = startedAt,
					kizetsuImmuneUntil = immuneUntil,
					flinchImmuneUntil = flinchUntil,
				}),
				hitomi,
				t
			)
			immuneUntil = outcome.kizetsuImmuneUntil
			flinchUntil = outcome.flinchImmuneUntil
			if outcome.action == "Kizetsu" then
				kizetsuKaisu += 1
				-- 次の気絶は、前の気絶の明けから KizetsuImmunity 秒より後
				expect(t >= maeKizetsu + Config.Damage.KizetsuImmunity).toBe(true)
				maeKizetsu = t
				action, startedAt = "Kizetsu", t
			elseif outcome.action == "Flinch" then
				action = nil
			end
			t += 0.5
		end
		-- 次の瞳術で起こされ、そこから数え直すので、気絶は 9 秒に 1 回まで
		expect(kizetsuKaisu).toBe(7)
		-- 型の待ちどおりなら、気絶は毎回 3 秒明けて、次の瞳術の前に動ける
		local hitomiDef = (Config.Kata.Kojin :: any).Karma.KarmaHitomi
		expect(ActionState.duration(Config.Action.Kizetsu) + Config.Damage.KizetsuImmunity < hitomiDef.Machi).toBe(true)
	end
)

test(
	"カルマの瞳術で続けて気絶しない: 瞳術の待ち時間と気絶の秒数の和が、1回の気絶の後の気絶しない間より長くても、次の瞳術の前に動ける（#108）",
	function()
		local hitomi = (Config.Kata.Kojin :: any).Karma.KarmaHitomi
		expect(ActionState.duration(Config.Action.Kizetsu) < hitomi.Machi).toBe(true)
	end
)

test("無双の最終段でダウンしたら、攻撃元から離れる向きを返す（#108）", function()
	local attacked: Damage.Attack = { origin = ORIGIN, power = 10, reaction = "Knockback", futtobi = 55 }
	local outcome = Damage.resolve(defender(), attacked, 10)
	expect(outcome.result).toBe("Hit")
	expect(outcome.action).toBe("Down")
	expect(outcome.futtobi).toBe(vector.create(0, 0, 1))
	-- 無敵の秒は今までのダウンと同じ（DamageService が着地に合わせて延ばす）
	local ima = Damage.resolve(defender(), attack(10, "Knockback"), 10)
	expect(ima.futtobi).toBe(nil)
	expect(outcome.invulnerableUntil).toBe(ima.invulnerableUntil)
end)

test(
	"無双の最終段でも、ガード・無敵・のけぞりの当たりでは飛ばさない（#108）",
	function()
		local attacked: Damage.Attack = { origin = ORIGIN, power = 10, reaction = "Knockback", futtobi = 55 }
		-- 正面のガードは防ぐ
		local guard = Damage.resolve(defender({ action = "Guard", guardHeld = true }), attacked, 10)
		expect(guard.result).toBe("Guard")
		expect(guard.futtobi).toBe(nil)
		-- 無敵
		local muteki = Damage.resolve(defender({ invulnerableUntil = 20 }), attacked, 10)
		expect(muteki.result).toBe("Invulnerable")
		expect(muteki.futtobi).toBe(nil)
		local ougi = Damage.resolve(defender({ action = "Ougi" }), attacked, 10)
		expect(ougi.futtobi).toBe(nil)
		local field = Damage.resolve(defender({ forceField = true }), attacked, 10)
		expect(field.futtobi).toBe(nil)
		-- のけぞりの当たりは飛ばさない（各 tick）
		local tick: Damage.Attack = { origin = ORIGIN, power = 10, reaction = "Flinch", futtobi = 55 }
		expect(Damage.resolve(defender(), tick, 10).futtobi).toBe(nil)
		-- 背面はガードできないので飛ぶ
		local ushiro: Damage.Attack = { origin = BEHIND, power = 10, reaction = "Knockback", futtobi = 55 }
		local back = Damage.resolve(defender({ action = "Guard", guardHeld = true }), ushiro, 10)
		expect(back.action).toBe("Down")
		expect(back.futtobi).toBe(vector.create(0, 0, -1))
	end
)

test("無双の最終段は鬼神化と気絶の間でもダウンして飛ぶ（#108）", function()
	local attacked: Damage.Attack = { origin = ORIGIN, power = 10, reaction = "Knockback", futtobi = 55 }
	expect(Damage.resolve(defender({ noFlinch = true }), attacked, 10).futtobi ~= nil).toBe(true)
	expect(Damage.resolve(defender({ action = "Kizetsu", startedAt = 9 }), attacked, 10).futtobi ~= nil).toBe(true)
end)
