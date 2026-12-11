--!strict
local Config = require("./Config")
local Hikei = require("./Hikei")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("上限以下で重なりの無い持ち込みは受け付ける", function()
	expect(Hikei.checkMochikomi({ "Fukuhei", "Rakuseki", "Kishinka" }, { "Daikatsu" })).toBe(nil)
	expect(Hikei.checkMochikomi({ "Fukuhei" }, {})).toBe(nil)
	expect(Hikei.checkMochikomi({}, {})).toBe(nil)
end)

test("上限を超える持ち込みは拒否する", function()
	expect(Hikei.checkMochikomi({ "Fukuhei", "Rakuseki", "Kishinka", "Daikatsu" }, {})).toBe("HikeiLimit")
end)

test(
	"1枚も選んでいない人には、誰も選んでいない秘計を表の順に1枚ずつ順に配る",
	function()
		expect(Hikei.assignMochikomi({ {}, {}, {}, {} })).toEqual({
			{ "Fukuhei", "Bakuhawana", "Zengunhokyu" },
			{ "Rakuseki", "Chohatsu" },
			{ "Daikakei", "Kishinka" },
			{ "Hyoroko", "Daikatsu" },
		})
		expect(Hikei.assignMochikomi({ {} })).toEqual({ { "Fukuhei", "Rakuseki", "Daikakei" } })
		expect(Hikei.assignMochikomi({ {}, {} })).toEqual({
			{ "Fukuhei", "Daikakei", "Bakuhawana" },
			{ "Rakuseki", "Hyoroko", "Chohatsu" },
		})
	end
)

test("配る秘計が足りなければ、残りの分だけ配る", function()
	local result = Hikei.assignMochikomi({
		{ "Fukuhei", "Rakuseki", "Daikakei" },
		{ "Hyoroko", "Bakuhawana", "Chohatsu" },
		{},
		{},
	})
	expect(result[3]).toEqual({ "Kishinka", "Zengunhokyu" })
	expect(result[4]).toEqual({ "Daikatsu" })
end)

test("使用済みの枚の2回目は失敗する", function()
	local usage = Hikei.newUsage()
	local mochikomi = { "Fukuhei", "Kishinka" }
	local id = Hikei.checkUse(usage, "1", mochikomi, 2)
	expect(id).toBe("Kishinka")
	expect(Hikei.markUsed(usage, "1", "Kishinka")).toBe(true)

	local again, failure = Hikei.checkUse(usage, "1", mochikomi, 2)
	expect(again).toBe(nil)
	expect(failure).toBe("Used")
	expect(Hikei.markUsed(usage, "1", "Kishinka")).toBe(false)
	-- 他の枚と他の発動者には影響しない
	expect(Hikei.checkUse(usage, "1", mochikomi, 1)).toBe("Fukuhei")
	expect(Hikei.checkUse(usage, "2", { "Kishinka" }, 1)).toBe("Kishinka")
end)

-- 落石地点も大火計地域もあるステージ、落石地点だけのステージ、どちらも無いステージ（#359）
local BASHO_RYOHO: Hikei.Basho = { rakusekiChiten = 5, daikakeiChiiki = 3 }
local BASHO_RAKUSEKI: Hikei.Basho = { rakusekiChiten = 1, daikakeiChiiki = 0 }
local BASHO_NASHI: Hikei.Basho = { rakusekiChiten = 0, daikakeiChiiki = 0 }

test(
	"持ち込みは使える場所のある秘計だけに絞り、持ち込みの順のまま詰める。元の一覧は変えない（#359）",
	function()
		local mochikomi = { "Fukuhei", "Rakuseki", "Daikakei" }
		expect(Hikei.tsukaeruOf(mochikomi, BASHO_RYOHO)).toEqual({ "Fukuhei", "Rakuseki", "Daikakei" })
		expect(Hikei.tsukaeruOf(mochikomi, BASHO_RAKUSEKI)).toEqual({ "Fukuhei", "Rakuseki" })
		expect(Hikei.tsukaeruOf(mochikomi, BASHO_NASHI)).toEqual({ "Fukuhei" })
		expect(mochikomi).toEqual({ "Fukuhei", "Rakuseki", "Daikakei" })
		-- 先頭や真ん中が外れても、残った秘計が 1 枚目から詰まる
		expect(Hikei.tsukaeruOf({ "Rakuseki", "Kishinka", "Daikakei" }, BASHO_NASHI)).toEqual({ "Kishinka" })
		expect(Hikei.tsukaeruOf({ "Daikakei", "Rakuseki", "Daikatsu" }, BASHO_RAKUSEKI)).toEqual({
			"Rakuseki",
			"Daikatsu",
		})
		expect(Hikei.tsukaeruOf({ "Hyoroko", "Rakuseki", "Bakuhawana" }, BASHO_NASHI)).toEqual({
			"Hyoroko",
			"Bakuhawana",
		})
		-- 全部外れたら 0 枚（枚の置き場ごと出ない）。持ち込みが空でも空
		expect(Hikei.tsukaeruOf({ "Rakuseki", "Daikakei" }, BASHO_NASHI)).toEqual({})
		expect(Hikei.tsukaeruOf({}, BASHO_NASHI)).toEqual({})
		-- 絞った後も持ち込みとして受け付けられる
		expect(Hikei.checkMochikomi(Hikei.tsukaeruOf(mochikomi, BASHO_NASHI), {})).toBe(nil)
	end
)

local BATTLE: Hikei.ActivationCheck = { battle = true, alive = true }

test("発動は戦闘のフェーズ、生存、持ち込み、使用済みの順に確かめる", function()
	local usage = Hikei.newUsage()
	local mochikomi = { "Fukuhei", "Kishinka" }
	expect(Hikei.checkActivation(BATTLE, usage, "1", mochikomi, 2)).toBe("Kishinka")

	local _, outside = Hikei.checkActivation({ battle = false, alive = true }, usage, "1", mochikomi, 2)
	expect(outside).toBe("NotBattle")
	local _, down = Hikei.checkActivation({ battle = true, alive = false }, usage, "1", mochikomi, 2)
	expect(down).toBe("Down")
	-- 戦闘の外なら、倒れていても戦闘の外を理由にする
	local _, both = Hikei.checkActivation({ battle = false, alive = false }, usage, "1", mochikomi, 9)
	expect(both).toBe("NotBattle")

	local _, noSlot = Hikei.checkActivation(BATTLE, usage, "1", mochikomi, 3)
	expect(noSlot).toBe("NoSlot")
	local _, huge = Hikei.checkActivation(BATTLE, usage, "1", mochikomi, 1e9)
	expect(huge).toBe("NoSlot")

	Hikei.markUsed(usage, "1", "Kishinka")
	local _, used = Hikei.checkActivation(BATTLE, usage, "1", mochikomi, 2)
	expect(used).toBe("Used")
end)

local function request(hikei: string, target: string, now: number): Hikei.EffectRequest
	return { hikei = hikei, user = "1", gun = "Mikatagun", target = target, targetGun = nil, now = now }
end

test("効果は効果時間のあいだだけ有効で、期限切れは取り出せる", function()
	local effects = Hikei.newEffects()
	local duration = Config.Hikei.Duration.Kishinka
	local effect = Hikei.addEffect(effects, request("Kishinka", "Player1", 100))
	expect(effect ~= nil).toBe(true)
	expect((effect :: Hikei.Effect).expiresAt).toBe(100 + duration)

	expect(Hikei.isActive(effects, "Player1", "Kishinka", 100 + duration - 0.01)).toBe(true)
	expect(Hikei.takeExpired(effects, 100 + duration - 0.01)).toEqual({})
	expect(Hikei.isActive(effects, "Player1", "Kishinka", 100 + duration)).toBe(false)

	local expired = Hikei.takeExpired(effects, 100 + duration)
	expect(#expired).toBe(1)
	expect(expired[1].hikei).toBe("Kishinka")
	expect(#effects).toBe(0)
	-- 取り出した効果は2回目には出てこない
	expect(Hikei.takeExpired(effects, 100 + duration + 1)).toEqual({})
end)

test("大喝は相手の軍の強化の秘計だけを打ち消し、ほかの効果は残す", function()
	local effects = Hikei.newEffects()
	-- 敵の上忍が自分に鬼神化、味方のプレイヤーが自分に鬼神化、敵の上忍が味方のプレイヤーを動揺させた
	Hikei.addEffect(effects, {
		hikei = "Kishinka",
		user = "Jonin1",
		gun = "Tekigun",
		target = "Jonin1",
		targetGun = "Tekigun",
		now = 0,
	})
	Hikei.addEffect(effects, {
		hikei = "Kishinka",
		user = "1",
		gun = "Mikatagun",
		target = "Player1",
		targetGun = "Mikatagun",
		now = 0,
	})
	Hikei.addEffect(effects, {
		hikei = "Daikatsu",
		user = "Jonin1",
		gun = "Tekigun",
		target = "Player1",
		targetGun = "Mikatagun",
		now = 0,
	})

	local dispelled = Hikei.dispelKyoka(effects, "Mikatagun", 10)
	expect(#dispelled).toBe(1)
	expect(dispelled[1].target).toBe("Jonin1")
	expect(Hikei.isActive(effects, "Jonin1", "Kishinka", 10)).toBe(false)
	expect(Hikei.isActive(effects, "Player1", "Kishinka", 10)).toBe(true)
	expect(Hikei.isActive(effects, "Player1", "Daikatsu", 10)).toBe(true)
end)

test("距離の上限以内で一番近い地点を返し、上限を超えたら nil を返す", function()
	local candidates = {
		{ id = "R2", distance = 40 },
		{ id = "R1", distance = 25 },
		{ id = "R3", distance = 80 },
	}
	expect(Hikei.nearest(candidates, 60)).toBe("R1")
	expect(Hikei.nearest(candidates, 20)).toBe(nil)
	expect(Hikei.nearest({}, 60)).toBe(nil)
	expect(Hikei.nearest({ { id = "R1", distance = 60 } }, 60)).toBe("R1")
end)
