--!strict
local Config = require("./Config")
local Ikkiuchi = require("./Ikkiuchi")
local Kosen = require("./Kosen")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function side(gun: any, health: number): Kosen.JoninSide
	return { gun = gun, health = health, attack = 14, defense = 15, shiki = 50 }
end

test("データの戦いは首領の体力を将どうしの式で減らし、下限で止める", function()
	local sho, shuryo = side("Tekigun", 600), side("Mikatagun", 1000)
	local ato = Ikkiuchi.susumeru(sho, shuryo, 1000, 1)
	expect(math.abs(1000 - ato - Kosen.joninDamage(sho, shuryo) * Config.Ikkiuchi.Bai) < 1e-6).toBe(true)
	expect(Ikkiuchi.susumeru(sho, shuryo, 1000, 0)).toBe(1000)
	expect(Ikkiuchi.susumeru(sho, shuryo, 1000, 1e6)).toBe(Ikkiuchi.shitaOf(1000))
	-- もう下限より下なら、増やさない
	expect(Ikkiuchi.susumeru(sho, side("Mikatagun", 10), 1000, 1)).toBe(10)
end)

test("下限のある間は、下限より下へ減らさない。回復は止めない", function()
	expect(Ikkiuchi.tomeru(100, 20, 30)).toBe(30)
	expect(Ikkiuchi.tomeru(100, 40, 30)).toBe(40)
	expect(Ikkiuchi.tomeru(20, 10, 30)).toBe(20)
	expect(Ikkiuchi.tomeru(20, 25, 30)).toBe(25)
	expect(Ikkiuchi.tomeru(100, 0, nil)).toBe(0)
end)
