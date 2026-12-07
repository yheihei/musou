--!strict
-- ガードを割る当たり（#402。部隊の飛び道具の鉄砲）。当たりの側の欄 guardWaru で表し、ガードの側に飛び道具やステージの枝は無い。
-- 欄の無い当たりの受け方は今までどおり（Damage.spec.luau は変えていない）
local ActionState = require("./ActionState")
local Characters = require("./Characters")
local Config = require("./Config")
local Damage = require("./Damage")
local KinkyuKaihi = require("./KinkyuKaihi")
local Motions = require("./Motions")
local OugiHatsudo = require("./OugiHatsudo")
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

local function teppo(origin: vector?): Damage.Attack
	return { origin = origin or ORIGIN, power = 30, reaction = "Flinch", guardWaru = true }
end

test(
	"ガードを割る当たりを正面のガードで受けると、防がずに割れて大きな隙ができる",
	function()
		for _, action in { "Guard", "GuardHit" } do
			local outcome = Damage.resolve(defender({ action = action }), teppo(), 10)
			expect(outcome.result).toBe("GuardWare")
			expect(outcome.action).toBe("GuardWare")
			-- 押し戻さない（ガードの成功ではない）
			expect(outcome.oshimodoshi).toBe(nil)
			-- 通すダメージは Guard 節の WareDamage の割合
			expect(outcome.amount).toBeNear(Stats.damage(1, 30, 10) * Config.Guard.WareDamage)
			expect(outcome.gauge).toBeNear(outcome.amount * Config.Ougi.GainPerDamageTaken)
			-- 無敵・のけぞらない間は変えない
			expect(outcome.invulnerableUntil).toBe(0)
			expect(outcome.flinchImmuneUntil).toBe(0)
		end
		expect(Config.Guard.WareDamage).toBe(0)
	end
)

test("欄の無い当たりは、今までどおりガードで防ぐ", function()
	local outcome =
		Damage.resolve(defender({ action = "Guard" }), { origin = ORIGIN, power = 30, reaction = "Flinch" }, 10)
	expect(outcome.result).toBe("Guard")
	expect(outcome.action).toBe("GuardHit")
	expect(outcome.amount).toBe(0)
end)

test(
	"ガードしていない・背中から受けた・ガードを離した後なら、ほかの当たりと同じに当たる",
	function()
		local futsu: Damage.Attack = { origin = ORIGIN, power = 30, reaction = "Flinch" }
		local machi = Damage.resolve(defender(), teppo(), 10)
		expect(machi).toEqual(Damage.resolve(defender(), futsu, 10))
		expect(machi.result).toBe("Hit")
		expect(machi.action).toBe("Flinch")
		local senaka = Damage.resolve(defender({ action = "Guard" }), teppo(BEHIND), 10)
		expect(senaka.result).toBe("Hit")
		local hanashita = Damage.resolve(defender({ action = "GuardHit", guardHeld = false }), teppo(), 10)
		expect(hanashita.result).toBe("Hit")
	end
)

test("緊急回避の無敵の間と奥義の最中は、ガードを割る当たりも受けない", function()
	local kaihi = Damage.resolve(
		defender({ action = "KinkyuKaihi", startedAt = 10 }),
		teppo(),
		10 + Config.KinkyuKaihi.Invulnerable - 0.01
	)
	expect(kaihi.result).toBe("Invulnerable")
	expect(kaihi.action).toBe(nil)
	local ato = Damage.resolve(
		defender({ action = "KinkyuKaihi", startedAt = 10 }),
		teppo(),
		10 + Config.KinkyuKaihi.Invulnerable
	)
	expect(ato.result).toBe("Hit")
	expect(Damage.resolve(defender({ action = "Ougi" }), teppo(), 10).result).toBe("Invulnerable")
end)

test("割られた隙の最中は、ガードを押していても防げない（大きな隙）", function()
	local futsu: Damage.Attack = { origin = ORIGIN, power = 30, reaction = "Flinch" }
	local outcome = Damage.resolve(defender({ action = "GuardWare", startedAt = 10, guardHeld = true }), futsu, 10.5)
	expect(outcome.result).toBe("Hit")
	expect(outcome.action).toBe("Flinch")
	expect(outcome.amount > 0).toBe(true)
end)

test(
	"割られた隙は、のけぞりとガードで受けた硬直より長く、緊急回避も奥義も出せない",
	function()
		local nagasa = ActionState.duration(Config.Action.GuardWare)
		expect(nagasa >= 1).toBe(true)
		expect(nagasa > ActionState.duration(Config.Action.Flinch)).toBe(true)
		expect(nagasa > ActionState.duration(Config.Action.GuardHit)).toBe(true)
		-- ガードへは戻らない（続きの行動が無い）
		expect(Config.Action.GuardWare.Next).toBe(nil)
		expect(KinkyuKaihi.isUketsuke("GuardWare", true)).toBe(false)
		expect(KinkyuKaihi.isUkenaoshi("Guard", "GuardWare", true)).toBe(false)
		expect(OugiHatsudo.rejectReason(4, true, "GuardWare", false)).toBe("GuardWare")
		expect(OugiHatsudo.isWarikomi("GuardWare")).toBe(false)
	end
)

test(
	"割られた隙のモーションは、専用のものができるまで、のけぞりのモーション",
	function()
		for _, characterId in { "Jin", "Torika", "Sekishusai", "KanaOni" } do
			assert(Characters.get(characterId), characterId)
			for _, body in { "R15", "Bone" } :: { Motions.Body } do
				expect(Motions.forAction(characterId, "GuardWare", nil, body)).toBe(
					Motions.forAction(characterId, "Flinch", nil, body)
				)
			end
		end
	end
)
