--!strict
local Dankai = require("./Dankai")
local HiTsuke = require("./HiTsuke")
local ShiroEnjo = require("./ShiroEnjo")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function gyo(kae: { [string]: any }): HiTsuke.Teigi
	local teigi: any = { id = "A", name = "蔵", x = 0, z = 0, yake = { sizeX = 40, sizeZ = 40 } }
	for key, value in kae do
		teigi[key] = value
	end
	return teigi
end

test(
	"火をつける段は、書いた数だけ違う所に火がつくと済み、同じ所は 2 度数えない",
	function()
		Dankai.definitions.TameshiHi = {
			dan = {
				{ id = "Mae", mokuhyo = "X", joken = { shurui = "Totatsu", kyoten = "K" } },
				{ id = "Hi", mokuhyo = "Y", joken = { shurui = "HiTsuke", hiList = { "A", "B", "C" }, kazu = 2 } },
			},
			shori = "Dasshutsu",
		}
		local state = Dankai.new("TameshiHi") :: Dankai.State
		-- 番の前は倒せない
		expect(Dankai.hiBanKa(state, "A")).toBe(false)
		expect(Dankai.susumu(state, true).sunda).toEqual({ "Mae" })
		expect(Dankai.hiBanKa(state, "A")).toBe(true)
		expect(Dankai.hiBanKa(state, "D")).toBe(false)
		expect(Dankai.hiTsuita(state, "A")).toBe(true)
		expect(Dankai.hiTsuita(state, "A")).toBe(false)
		expect(Dankai.hiBanKa(state, "A")).toBe(false)
		expect(Dankai.susumu(state, false).sunda).toEqual({})
		expect(Dankai.atoOf(state, "HiTsuke")).toBe(1)
		expect(Dankai.taishoListOf(state)).toEqual({ "B", "C" })
		Dankai.hiTsuita(state, "C")
		expect(Dankai.susumu(state, false).sunda).toEqual({ "Hi" })
		Dankai.definitions.TameshiHi = nil :: any
	end
)

test("火をつける所の表は、誤りのある行を受け付けない", function()
	local function kazu(list: { HiTsuke.Teigi }): number
		HiTsuke.definitions.TameshiHi = list
		local problems = HiTsuke.check("TameshiHi", { A = true, K = true }, function(id: string): boolean
			return id == "K"
		end)
		HiTsuke.definitions.TameshiHi = nil :: any
		return #problems
	end
	expect(kazu({ gyo({}) })).toBe(0)
	expect(kazu({ gyo({}), gyo({}) })).toBe(1)
	-- 段の条件に無い所・拠点か将と重なる ID・広さの無い範囲・倒れた姿の無い見た目
	expect(kazu({ gyo({ id = "B" }) })).toBe(1)
	expect(kazu({ gyo({ id = "K" }) })).toBe(1)
	expect(kazu({ gyo({ yake = { sizeX = 0, sizeZ = 40 } }) })).toBe(1)
	expect(kazu({ gyo({ mitame = "Seiro" }) })).toBe(1)
end)

test("燃える城の行は、段と火をつける所のどちらか 1 つで出る", function()
	HiTsuke.definitions.TameshiHi = { gyo({}) }
	local function ukeruKa(dan: string?, hiTsuke: string?, owari: string?): boolean
		return ShiroEnjo.deruProblem("TameshiHi", dan, hiTsuke, owari) == nil
	end
	expect(ukeruKa("Dan", nil, "Ato")).toBe(true)
	expect(ukeruKa(nil, "A")).toBe(true)
	expect(ukeruKa(nil, nil)).toBe(false)
	expect(ukeruKa("Dan", "A")).toBe(false)
	expect(ukeruKa(nil, "B")).toBe(false)
	expect(ukeruKa(nil, "A", "Ato")).toBe(false)
	HiTsuke.definitions.TameshiHi = nil :: any
	-- 今の表
	expect(ShiroEnjo.check()).toEqual({})
end)
