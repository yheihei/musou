--!strict
local Config = require("./Config")
local Taiki = require("./Taiki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test(
	"待機の姿はカルマ・酉花・アウン・アトザだけで、アウンとアトザは同じ（#143）",
	function()
		local names = {}
		for id in Config.Taiki.Poses do
			names[id] = true
		end
		expect(names).toEqual({ Karma = true, Torika = true, Aun = true, Atoza = true })
		expect(Config.Taiki.Poses.Aun).toEqual(Config.Taiki.Poses.Atoza)
		expect(Taiki.poseOf("Jin")).toBe(nil)
	end
)

test("止まっている間だけ待機の姿にする（#143）", function()
	local tomaru = { hayasa = 0, action = 0, kata = false, tatsu = true }
	expect(Taiki.mokuhyoOf(tomaru)).toBe(1)
	expect(Taiki.mokuhyoOf({ hayasa = 10, action = 0, kata = false, tatsu = true })).toBe(0)
	expect(Taiki.mokuhyoOf({ hayasa = 0, action = 1, kata = false, tatsu = true })).toBe(0)
	expect(Taiki.mokuhyoOf({ hayasa = 0, action = 0, kata = true, tatsu = true })).toBe(0)
	expect(Taiki.mokuhyoOf({ hayasa = 0, action = 0, kata = false, tatsu = false })).toBe(0)
end)

test("度合いは一気に変えない", function()
	local byo = Config.Taiki.Byo
	expect(Taiki.yoseOf(0, 1, byo / 2)).toBeNear(0.5)
	expect(Taiki.yoseOf(0, 1, byo * 2)).toBe(1)
	expect(Taiki.yoseOf(1, 0, byo * 2)).toBe(0)
end)

test("初めて書く体は溶かし込まずに目標から始める（#521）", function()
	expect(Taiki.yoseru(0, 1, 0.01, true)).toBe(1)
	expect(Taiki.yoseru(1, 0, 0.01, true)).toBe(0)
	expect(Taiki.yoseru(0, 1, 0.01, false)).toBeNear(0.01)
	expect(Taiki.yoseOf(0, 1, 0, true)).toBe(1)
end)

test("膝は 2 本の骨の長さで決まり、届かない距離は縮める", function()
	local along, hiza, d = Taiki.hizaOf(0.76, 0.72, 1.2)
	expect(d).toBeNear(1.2)
	expect(along * along + hiza * hiza).toBeNear(0.76 * 0.76)
	expect((1.2 - along) ^ 2 + hiza * hiza).toBeNear(0.72 * 0.72)
	local _, nobi, nobiD = Taiki.hizaOf(0.76, 0.72, 5)
	expect(nobiD < 0.76 + 0.72).toBe(true)
	expect(nobi < 0.1).toBe(true)
end)

test("息の上下は Haba の中で動く", function()
	local iki = Config.Taiki.Iki
	expect(math.abs(Taiki.ikiOf(iki.Shuki / 4)) <= iki.Haba + 1e-6).toBe(true)
	expect(Taiki.ikiOf(0)).toBeNear(0)
end)
