--!strict
local DanGoto = require("./DanGoto")
local Dankai = require("./Dankai")
local OiteMugen = require("./OiteMugen")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local NARABI = { "Ichi", "Ni", "San", "Shi" }
local HYO = { Ni = 2, San = 3 }

test("choudo は今の段の行だけを返し、行の無い段と全部済んだ後は nil", function()
	expect(DanGoto.choudo(HYO, "Ni")).toBe(2)
	expect(DanGoto.choudo(HYO, "Shi")).toBe(nil)
	expect(DanGoto.choudo(HYO, nil)).toBe(nil)
	expect(DanGoto.choudo(nil :: { [string]: number }?, "Ni")).toBe(nil)
end)

test("saigo は、行の無い段と全部済んだ後に、前の段の行を続ける", function()
	expect({ DanGoto.saigo(HYO, NARABI, "San") }).toEqual({ 3, "San" } :: { any })
	expect({ DanGoto.saigo(HYO, NARABI, "Shi") }).toEqual({ 3, "San" } :: { any })
	expect({ DanGoto.saigo(HYO, NARABI, nil) }).toEqual({ 3, "San" } :: { any })
end)

test("saigo は、行のある段より前と、並びに無い段では nil", function()
	expect((DanGoto.saigo(HYO, NARABI, "Ichi"))).toBe(nil)
	expect((DanGoto.saigo(HYO, NARABI, "Go"))).toBe(nil)
	expect((DanGoto.saigo(nil :: { [string]: number }?, NARABI, "San"))).toBe(nil)
end)

test(
	"追手の表は、行のある段だけ書いた欄が替わり、空の nerai は空のまま、元の表は変わらない",
	function()
		local moto: Dankai.OiteMugen = {
			kyoten = "A",
			hajime = "Ichi",
			mumei = { "T1", "T2", "T3" },
			namae = {},
			doji = 3,
			nerai = { "X" },
			danGoto = { Ni = { nerai = {} }, San = { doji = 2, oikake = true } },
		}
		local ni = OiteMugen.danTeigiOf(moto, "Ni")
		expect({ ni.nerai, ni.doji } :: { any }).toEqual({ {}, 3 } :: { any })
		expect(ni.oikake).toBe(nil)
		local san = OiteMugen.danTeigiOf(moto, "San")
		expect({ san.nerai, san.doji, san.oikake } :: { any }).toEqual({ { "X" }, 2, true } :: { any })
		expect(OiteMugen.danTeigiOf(moto, "Shi")).toBe(moto)
		expect(moto.doji).toBe(3)
	end
)
