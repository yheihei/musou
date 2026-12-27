--!strict
local Kogun = require("./Kogun")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local PARAMS: Kogun.Params = { Kyori = 8, Yose = 0.5, Shita = 0.5, UgokiByo = 1 }

test("部隊より速い将は、近くでは部隊の速さへ寄り、遠くでは自分の速さ", function()
	expect(Kogun.hayasaOf(8, 20, 12, PARAMS)).toBe(12)
	expect(Kogun.hayasaOf(12, 20, 12, PARAMS)).toBe(14)
	expect(Kogun.hayasaOf(24, 20, 12, PARAMS)).toBe(20)
	expect(Kogun.hayasaOf(100, 20, 12, PARAMS)).toBe(20)
end)

test("近すぎる将は遅く歩くが、下の限りより遅くしない", function()
	expect(Kogun.hayasaOf(4, 20, 12, PARAMS)).toBe(10)
	expect(Kogun.hayasaOf(0, 20, 12, { Kyori = 20, Yose = 0.5, Shita = 0.5, UgokiByo = 1 })).toBe(6)
end)

test(
	"部隊より遅い将は自分の速さのまま。同じ速さの将は、近ければ遅く歩いて止まらない",
	function()
		expect(Kogun.hayasaOf(0, 10, 26, PARAMS)).toBe(10)
		expect(Kogun.hayasaOf(4, 20, 20, PARAMS)).toBe(18)
		expect(Kogun.hayasaOf(8, 20, 20, PARAMS)).toBe(20)
		expect(Kogun.hayasaOf(100, 20, 20, PARAMS)).toBe(20)
	end
)

test("戻る位置は、最後に動いてから UgokiByo の内だけ動いている", function()
	expect(Kogun.ugoiteiruKa(nil, 10, PARAMS)).toBe(false)
	expect(Kogun.ugoiteiruKa(9.5, 10, PARAMS)).toBe(true)
	expect(Kogun.ugoiteiruKa(9, 10, PARAMS)).toBe(true)
	expect(Kogun.ugoiteiruKa(8.9, 10, PARAMS)).toBe(false)
end)
