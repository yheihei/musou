--!strict
local SentoTome = require("./SentoTome")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local JOGEN, YOBUN = 6, 0.5

test("始めると止まり、終えると止めていた秒を返す", function()
	local jotai = SentoTome.new()
	expect(SentoTome.chuKa(jotai, 100, YOBUN)).toBe(false)
	expect(SentoTome.owaru(jotai, 100)).toBe(nil)
	local ban = SentoTome.hajimeru(jotai, 100, 3, JOGEN, YOBUN)
	expect(SentoTome.chuKa(jotai, 102.5, YOBUN)).toBe(true)
	expect(SentoTome.owaru(jotai, 103, ban)).toBe(3)
	expect(SentoTome.chuKa(jotai, 103, YOBUN)).toBe(false)
	expect(SentoTome.owaru(jotai, 103, ban)).toBe(nil)
end)

test("止めている間と、0 秒以下では始めない", function()
	local jotai = SentoTome.new()
	expect(SentoTome.hajimeru(jotai, 100, 0, JOGEN, YOBUN)).toBe(nil)
	expect(SentoTome.hajimeru(jotai, 100, -1, JOGEN, YOBUN)).toBe(nil)
	SentoTome.hajimeru(jotai, 100, 3, JOGEN, YOBUN)
	expect(SentoTome.hajimeru(jotai, 102, 3, JOGEN, YOBUN)).toBe(nil)
	expect(SentoTome.owaru(jotai, 103)).toBe(3)
end)

test("止める秒は上限で切る", function()
	local jotai = SentoTome.new()
	SentoTome.hajimeru(jotai, 100, 60, JOGEN, YOBUN)
	expect(SentoTome.chuKa(jotai, 106.4, YOBUN)).toBe(true)
	expect(SentoTome.chuKa(jotai, 106.5, YOBUN)).toBe(false)
end)

test("終え忘れても、期限を余分まで過ぎたら止まっておらず、また始められる", function()
	local jotai = SentoTome.new()
	SentoTome.hajimeru(jotai, 100, 3, JOGEN, YOBUN)
	expect(SentoTome.chuKa(jotai, 103.4, YOBUN)).toBe(true)
	expect(SentoTome.chuKa(jotai, 103.5, YOBUN)).toBe(false)
	expect(SentoTome.hajimeru(jotai, 110, 3, JOGEN, YOBUN) ~= nil).toBe(true)
	expect(SentoTome.chuKa(jotai, 111, YOBUN)).toBe(true)
end)

test("前の番号では、後の間を終えない", function()
	local jotai = SentoTome.new()
	local mae = SentoTome.hajimeru(jotai, 100, 3, JOGEN, YOBUN)
	SentoTome.owaru(jotai, 101)
	SentoTome.hajimeru(jotai, 102, 3, JOGEN, YOBUN)
	expect(SentoTome.owaru(jotai, 103, mae)).toBe(nil)
	expect(SentoTome.chuKa(jotai, 103, YOBUN)).toBe(true)
end)
