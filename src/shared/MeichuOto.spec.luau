--!strict
local Config = require("./Config")
local MeichuOto = require("./MeichuOto")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local DEF = Config.Sound.Meichu

test("続けて当てた軽い音は、間隔の中なら鳴らさず、奥義は間隔を広げる", function()
	local state = MeichuOto.new()
	expect(MeichuOto.omosaOf(state, 10, false, "a", false)).toBe("Karui")
	expect(MeichuOto.omosaOf(state, 10 + DEF.Kankaku / 2, false, "a", false)).toBe(nil)
	expect(MeichuOto.omosaOf(state, 10 + (DEF.Kankaku + DEF.KankakuOugi) / 2, false, "a", true)).toBe(nil)
	expect(MeichuOto.omosaOf(state, 10 + DEF.KankakuOugi * 1.01, false, "a", true)).toBe("Karui")
end)

test("締めは軽い音の直後でも重い音を鳴らし、同じ技では 1 回だけ", function()
	local state = MeichuOto.new()
	MeichuOto.omosaOf(state, 10, false, "a", false)
	expect(MeichuOto.omosaOf(state, 10.001, true, "a", false)).toBe("Omoi")
	expect(MeichuOto.omosaOf(state, 10.5, true, "a", false)).toBe(nil)
	expect(MeichuOto.omosaOf(state, 10.5, true, "b", false)).toBe("Omoi")
end)

test("重い音の直後は軽い音を重ねない", function()
	local state = MeichuOto.new()
	MeichuOto.omosaOf(state, 10, true, "a", false)
	expect(MeichuOto.omosaOf(state, 10 + DEF.OmoiNoAto / 2, false, "b", false)).toBe(nil)
	expect(MeichuOto.omosaOf(state, 10 + DEF.OmoiNoAto * 1.01, false, "b", false)).toBe("Karui")
end)

test("軽い音は武器種で刃物と打撃に分け、重い音は分けない", function()
	expect(MeichuOto.shuruiOf("Shuriken", "Karui")).toBe("KaruiKiri")
	expect(MeichuOto.shuruiOf("Zanbato", "Karui")).toBe("KaruiUchi")
	expect(MeichuOto.shuruiOf("Shuriken", "Omoi")).toBe("Omoi")
end)

test("大勢に当てるほど大きくし、奥義の途中の軽い音だけ下げる", function()
	expect(MeichuOto.bairitsuOf("Karui", 1, false)).toBeNear(1)
	expect(MeichuOto.bairitsuOf("Karui", 30, false) > MeichuOto.bairitsuOf("Karui", 5, false)).toBe(true)
	expect(MeichuOto.bairitsuOf("Karui", 1, true) < 1).toBe(true)
	expect(MeichuOto.bairitsuOf("Omoi", 1, true)).toBeNear(1)
end)

test("Attribute の 1 行は書いたとおりに読め、形が違えば読まない", function()
	local shurui, bairitsu = MeichuOto.yomu(MeichuOto.kaku(12, "KaruiUchi", 1.25))
	expect(shurui).toBe("KaruiUchi")
	expect(bairitsu).toBeNear(1.25)
	expect((MeichuOto.yomu(nil))).toBe(nil)
	expect((MeichuOto.yomu("12:Naiyo:1.00"))).toBe(nil)
end)

test("別テイクは 1〜TAKE の中で、前と同じ番号を選ばない", function()
	for mae = 1, MeichuOto.TAKE do
		for _, rand in { 0, 0.4, 0.999 } do
			local take = MeichuOto.takeOf(mae, rand)
			expect(take ~= mae and take >= 1 and take <= MeichuOto.TAKE).toBe(true)
		end
	end
	expect(MeichuOto.takeOf(nil, 0.999)).toBe(MeichuOto.TAKE)
end)
