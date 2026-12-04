--!strict
local Config = require("./Config")
local PartySize = require("./PartySize")
local Stats = require("./Stats")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、倍率の表を固定する
local PARAMS: PartySize.Params = {
	JoninHealth = { 1, 1.4, 1.8, 2.2 },
	JoninHeisu = { 1, 1.3, 1.6, 1.9 },
	Heiryoku = { 10, 2, 2, 3 },
}

test("人数ごとの倍率は表の人数の位置の値", function()
	expect(PartySize.joninHealthOf(1, PARAMS)).toBe(1)
	expect(PartySize.joninHealthOf(2, PARAMS)).toBe(1.4)
	expect(PartySize.joninHealthOf(4, PARAMS)).toBe(2.2)
end)

test("人数は 1 から表の長さまでに収める", function()
	expect(PartySize.joninHealthOf(0, PARAMS)).toBe(1)
	expect(PartySize.joninHealthOf(-3, PARAMS)).toBe(1)
	expect(PartySize.joninHealthOf(9, PARAMS)).toBe(2.2)
	expect(PartySize.multiplier({}, 3)).toBe(1)
end)

test("兵力は表の人数の位置の回数で、表の外の人数は端の値", function()
	expect(PartySize.heiryokuOf(1, PARAMS)).toBe(10)
	expect(PartySize.heiryokuOf(2, PARAMS)).toBe(2)
	expect(PartySize.heiryokuOf(3, PARAMS)).toBe(2)
	expect(PartySize.heiryokuOf(4, PARAMS)).toBe(3)
	expect(PartySize.heiryokuOf(0, PARAMS)).toBe(10)
	expect(PartySize.heiryokuOf(9, PARAMS)).toBe(3)
	expect(PartySize.heiryokuOf(2, { JoninHealth = {}, JoninHeisu = {}, Heiryoku = {} })).toBe(0)
end)

test("Config.luau の兵力は 2人・3人で 2、4人で 3（#276）", function()
	expect(#Config.PartySize.Heiryoku).toBe(Config.Party.MaxMembers)
	expect(PartySize.heiryokuOf(2)).toBe(2)
	expect(PartySize.heiryokuOf(3)).toBe(2)
	expect(PartySize.heiryokuOf(4)).toBe(3)
	expect(PartySize.heiryokuOf(1) > 0).toBe(true)
end)

test("敵軍の上忍と首領だけ体力の最大を上げ、味方軍と1人のときは補正しない", function()
	local base: Stats.Values = { MaxHealth = 600, Attack = 14, Defense = 12, WalkSpeed = 14, AttackSpeed = 1 }
	local teki = Stats.compute(base, PartySize.modifiersOf("Tekigun", 4, PARAMS))
	expect(teki.MaxHealth).toBeNear(1320)
	expect(teki.Attack).toBe(14)
	expect(teki.Defense).toBe(12)
	expect(PartySize.modifiersOf("Mikatagun", 4, PARAMS)).toEqual({})
	expect(PartySize.modifiersOf("Tekigun", 1, PARAMS)).toEqual({})
end)

test(
	"Config.luau の表は上限人数の分だけあり、人数が増えるほど倍率が下がらない",
	function()
		for _, list in { Config.PartySize.JoninHealth } do
			expect(#list).toBe(Config.Party.MaxMembers)
			expect(list[1]).toBe(1)
			for index = 2, #list do
				expect(list[index] >= list[index - 1]).toBe(true)
			end
		end
	end
)

test(
	"敵将の率いる兵数の倍率は表の人数の位置の値で、人数は 1 から表の長さまでに収める",
	function()
		expect(PartySize.joninHeisuOf(1, PARAMS)).toBe(1)
		expect(PartySize.joninHeisuOf(2, PARAMS)).toBe(1.3)
		expect(PartySize.joninHeisuOf(4, PARAMS)).toBe(1.9)
		expect(PartySize.joninHeisuOf(7, PARAMS)).toBe(1.9)
		expect(PartySize.joninHeisuOf(0, PARAMS)).toBe(1)
	end
)
