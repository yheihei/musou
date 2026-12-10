--!strict
local Config = require("./Config")
local KataOki = require("./KataOki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local ATARI: Config.HitDef = {
	Shape = { Kind = "Ring", Inner = 0, Radius = 6, Height = 10 },
	Power = 1.4,
	Reaction = "Knockback",
	Knockback = 55,
	Futtobi = true,
}

local YOMI: Config.KataOkiDef = { Kind = "Yomi", Made = 30, Atari = ATARI }
local OI: Config.KataOkiDef = { Kind = "Oi", Made = 60, Hayasa = 10, Oi = 4, Chikaku = 2, Kotei = 1, Atari = ATARI }

test(
	"猫の目は、相手が今の速さのまま進んだ先の所に置く。止まっていれば足元（#413）",
	function()
		local x, z = KataOki.yomiOf(YOMI, 0, 0, 10, 0, 0, 0, 1.2)
		expect(x).toBe(10)
		expect(z).toBe(0)
		x, z = KataOki.yomiOf(YOMI, 0, 0, 10, 0, 0, 5, 2)
		expect(x).toBe(10)
		expect(z).toBe(10)
	end
)

test("猫の目の置く所は、将から Made より遠ければ Made の所へ寄せる（#413）", function()
	local x, z = KataOki.yomiOf(YOMI, 0, 0, 20, 0, 20, 0, 1)
	expect(x).toBe(30)
	expect(z).toBe(0)
end)

test("鬼火は相手の方へ Hayasa × 秒だけ進み、相手を追い越さない（#413）", function()
	local x, z = KataOki.oiSusumu(OI, 0, 0, 20, 0, 0.5)
	expect(x).toBe(5)
	expect(z).toBe(0)
	x, z = KataOki.oiSusumu(OI, 0, 0, 3, 0, 1)
	expect(x).toBe(3)
	expect(z).toBe(0)
	x, z = KataOki.oiSusumu(OI, 1, 1, 1, 1, 1)
	expect(x).toBe(1)
	expect(z).toBe(1)
end)

test(
	"鬼火は相手に Chikaku まで寄るか、Oi 秒経つか、将から Made 離れたら止まる（#413）",
	function()
		expect(KataOki.oiTomaru(OI, 0, 0, 10, 0, 1, 0, 0)).toBe(false)
		expect(KataOki.oiTomaru(OI, 8.5, 0, 10, 0, 1, 0, 0)).toBe(true)
		expect(KataOki.oiTomaru(OI, 0, 0, 10, 0, 4, 0, 0)).toBe(true)
		expect(KataOki.oiTomaru(OI, 60, 0, 90, 0, 1, 0, 0)).toBe(true)
		expect(KataOki.koteiOf(OI)).toBe(1)
		expect(KataOki.koteiOf(YOMI)).toBe(0)
	end
)

test("置く当たりの威力は Atari の Power × 将の攻撃（#413）", function()
	expect(KataOki.iryokuOf(YOMI, 10)).toBeNear(14)
end)
