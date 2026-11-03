--!strict
local Config = require("./Config")
local Settchi = require("./Settchi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("度合いは判定の時刻に 1 で、前後で戻る（#108）", function()
	local c = Config.Settchi
	expect(Settchi.omomiOf(0)).toBe(1)
	expect(Settchi.omomiOf(c.Ato)).toBe(1)
	expect(Settchi.omomiOf(-c.Mae)).toBe(0)
	expect(Settchi.omomiOf(c.Ato + c.Modori)).toBe(0)
	local mae = Settchi.omomiOf(-c.Mae / 2)
	expect(mae > 0 and mae < 1).toBe(true)
end)

test("向きは長さを保って高さを合わせ、届かない高さは縮める（#108）", function()
	local bai, y = Settchi.mukiOf(3, -2, -3)
	expect(y).toBe(-3)
	expect((3 * bai) ^ 2 + y * y).toBeNear(13)
	local baiToi, yToi = Settchi.mukiOf(3, -4, -9)
	expect(yToi).toBeNear(-5)
	expect(baiToi).toBeNear(0)
end)
