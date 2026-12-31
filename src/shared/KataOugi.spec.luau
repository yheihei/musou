--!strict
local KataOugi = require("./KataOugi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local GYO = { Kata = "Shiken", Wariai = 0.3, Todoku = 20 }

test(
	"体力で出す型は、割合を切ったら出す番になり、ちょうどと上では出さない",
	function()
		expect(KataOugi.dasuKa(GYO, false, 301, 1000)).toBe(false)
		expect(KataOugi.dasuKa(GYO, false, 300, 1000)).toBe(false)
		expect(KataOugi.dasuKa(GYO, false, 299, 1000)).toBe(true)
	end
)

test("1 度出したら、割合の下でも 2 度目は出さない", function()
	expect(KataOugi.dasuKa(GYO, true, 100, 1000)).toBe(false)
end)

test("割合を飛ばして倒れたら、出す番にならない", function()
	expect(KataOugi.dasuKa(GYO, false, 0, 1000)).toBe(false)
end)

test("代償は最大体力の割合を失い、1 を残す。もう 1 以下なら減らさない", function()
	expect(KataOugi.daishoNoAto(280, 1000, 0.1)).toBe(180)
	expect(KataOugi.daishoNoAto(100, 1000, 0.1)).toBe(1)
	expect(KataOugi.daishoNoAto(40, 1000, 0.1)).toBe(1)
	expect(KataOugi.daishoNoAto(0.5, 1000, 0.1)).toBe(0.5)
end)

test(
	"順に出る予兆は、最初に当たる時刻の決めた秒前から、最後に当たる時刻まで",
	function()
		local kara, made = KataOugi.yochoOf({ 2, 2.5, 3 }, 0.75)
		expect(kara).toBe(1.25)
		expect(made).toBe(3)
	end
)

test(
	"予兆の秒が当たる時刻より長ければ、型の始めから描く。当たる時刻が無ければ描かない",
	function()
		local kara, made = KataOugi.yochoOf({ 0.5 }, 1)
		expect(kara).toBe(0)
		expect(made).toBe(0.5)
		expect(KataOugi.yochoOf({}, 1)).toBe(nil)
	end
)

test(
	"1 人に 1 回の当たりは、同じ型の 2 つ目を当てず、別の相手と次の型には当てる",
	function()
		local sumi: { [string]: boolean } = {}
		expect(KataOugi.hajimeteKa(sumi, "A")).toBe(true)
		expect(KataOugi.hajimeteKa(sumi, "A")).toBe(false)
		expect(KataOugi.hajimeteKa(sumi, "B")).toBe(true)
		expect(KataOugi.hajimeteKa({}, "A")).toBe(true)
	end
)
