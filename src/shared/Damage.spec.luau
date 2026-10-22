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
	"のけぞらない間・鬼神化・ガード・無敵・ダウン・空中・反応の無い攻撃では押し戻さない",
	function()
		local cases: { { name: string, state: { [string]: any }, reaction: Damage.Reaction } } = {
			{ name = "のけぞらない間", state = { flinchImmuneUntil = 20 }, reaction = "Flinch" },
			{ name = "鬼神化", state = { noFlinch = true }, reaction = "Flinch" },
			{ name = "ガード", state = { action = "Guard" }, reaction = "Flinch" },
			{ name = "ガードで受けた硬直", state = { action = "GuardHit" }, reaction = "Flinch" },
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
