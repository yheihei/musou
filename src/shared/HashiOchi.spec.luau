--!strict
local HashiOchi = require("./HashiOchi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 東西に流れる川。味方の本陣は南
local KAWA = { { x = 0, z = 0, sizeX = 400, sizeZ = 60 } }
local HONJIN = { x = 0, z = 120 }

test(
	"手前の岸と橋の上の味方は陣へ、敵は陣の奥へ。守る隊と向こう岸の者は残す",
	function()
		expect(HashiOchi.sakiOf({ gun = "Mikatagun", doko = "Kawa" })).toBe("Jin")
		expect(HashiOchi.sakiOf({ gun = "Mikatagun", doko = "Kochira" })).toBe("Jin")
		expect(HashiOchi.sakiOf({ gun = "Mikatagun", doko = "Kochira", mamoru = true })).toBe(nil)
		expect(HashiOchi.sakiOf({ gun = "Mikatagun", doko = "Kawa", mamoru = true })).toBe("Kishi")
		expect(HashiOchi.sakiOf({ gun = "Mikatagun", doko = "Mukou" })).toBe(nil)
		expect(HashiOchi.sakiOf({ gun = "Tekigun", doko = "Kochira", mamoru = true })).toBe("Oku")
		expect(HashiOchi.sakiOf({ gun = "Tekigun", doko = "Mukou" })).toBe(nil)
	end
)

test("川を渡る道だけを拾い、向こう岸の端を橋向こうの陣とする", function()
	local jin, oku = { x = 0, z = -100 }, { x = 0, z = -300 }
	local wataru, mukou = HashiOchi.wataruOf(KAWA, HONJIN, {
		{ kyotenA = "Jin", kyotenB = "Oku", ten = { jin, oku } },
		{ kyotenA = "Jin", kyotenB = "Honjin", ten = { jin, { x = 0, z = -40 }, { x = 0, z = 40 }, HONJIN } },
	})
	expect(wataru).toEqual({ { kyotenA = "Jin", kyotenB = "Honjin" } })
	expect(mukou).toBe("Jin")
	expect(HashiOchi.okuOf(jin, KAWA, 50)).toEqual({ x = 0, z = -150 })
end)
