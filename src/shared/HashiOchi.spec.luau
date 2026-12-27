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

test("橋の口の向こう岸の縁を塞ぐ。橋の側の人だけが負になる", function()
	local kawa = {
		{ x = -110, z = 0, sizeX = 180, sizeZ = 60 },
		{ x = 110, z = 0, sizeX = 180, sizeZ = 60 },
	}
	local tome = HashiOchi.tomeOf(kawa, HONJIN)
	expect(tome).toEqual({ x = 0, z = -30, haba = 40, ux = 1, uz = 0, nx = 0, nz = -1 })
	if tome then
		expect(HashiOchi.okuyukiOf(tome, 5, -32)).toBe(2)
		expect(HashiOchi.okuyukiOf(tome, 5, 40)).toBe(-70)
	end
	-- 橋の口の無い川は塞がない
	expect(HashiOchi.tomeOf(KAWA, HONJIN)).toBe(nil)
end)
