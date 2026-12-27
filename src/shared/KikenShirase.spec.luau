--!strict
local KikenShirase = require("./KikenShirase")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function kiku(jotai: KikenShirase.Jotai, mae: number, ato: number, now: number, matsu: boolean?): boolean
	return KikenShirase.susumeru(jotai, mae, ato, 100, 0.35, 40, now, matsu == true)
end

test(
	"割合を下から切った時に 1 回だけ出し、割合以上へ戻ったら、間隔の後にまた出す",
	function()
		local jotai = KikenShirase.new()
		expect(kiku(jotai, 100, 35, 0)).toBe(false)
		expect(kiku(jotai, 35, 34, 1)).toBe(true)
		expect(kiku(jotai, 34, 10, 60)).toBe(false)
		expect(kiku(jotai, 10, 60, 61)).toBe(false)
		expect(kiku(jotai, 60, 20, 62)).toBe(true)
	end
)

test("間隔の中と囲まれている間は出さず、その後に減った時に出す", function()
	local jotai = KikenShirase.new()
	expect(kiku(jotai, 100, 30, 0)).toBe(true)
	expect(kiku(jotai, 30, 80, 5)).toBe(false)
	expect(kiku(jotai, 80, 30, 10)).toBe(false)
	expect(kiku(jotai, 30, 28, 41, true)).toBe(false)
	expect(kiku(jotai, 28, 26, 42)).toBe(true)
end)

test("倒れた時と、下にいるまま回復した時は出さない", function()
	local jotai = KikenShirase.new()
	expect(kiku(jotai, 100, 0, 0)).toBe(false)
	expect(kiku(jotai, 10, 20, 1)).toBe(false)
end)
