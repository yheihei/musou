--!strict
local Kyuchi = require("./Kyuchi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("代わりの上忍に代えた将は、囲む相手の候補も代わりの上忍になる", function()
	local aite: Kyuchi.Aite = { kimekata = "Saisho", kouho = { "A", "B" } }
	expect(Kyuchi.kawattaAiteOf(aite, { A = "Kawari1" })).toEqual({ kimekata = "Saisho", kouho = { "Kawari1", "B" } })
	-- 渡した表は書き換えない
	expect(aite.kouho).toEqual({ "A", "B" })
end)

test("代える将がいなければ、候補はそのまま", function()
	local aite: Kyuchi.Aite = { kimekata = "Saisho", kouho = { "A" } }
	expect(Kyuchi.kawattaAiteOf(aite, nil)).toEqual(aite)
	expect(Kyuchi.kawattaAiteOf(aite, { C = "Kawari1" })).toEqual(aite)
	expect(Kyuchi.kawattaAiteOf({ kimekata = "Saisho", kouho = nil }, { A = "Kawari1" }).kouho).toBe(nil)
end)
