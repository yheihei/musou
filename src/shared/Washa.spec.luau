--!strict
local Washa = require("./Washa")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test(
	"シーンの話者は、続けて流すシーンの分も重ねずに集め、誰か決まっていないプレイヤーの役者は入れない",
	function()
		local mita: { [string]: boolean } = {}
		for _, id in Washa.ofScene("Iga4Kachi") do
			expect(mita[id]).toBe(nil)
			expect(string.match(id, "^Player%d")).toBe(nil)
			mita[id] = true
		end
		expect(next(mita) ~= nil).toBe(true)
	end
)

test("無いシーンと無いステージは空", function()
	expect(#Washa.ofScene("Nai")).toBe(0)
	expect(#Washa.ofScene(nil)).toBe(0)
	expect(#Washa.ofStage("Nai")).toBe(0)
	expect(#Washa.ofStage(nil)).toBe(0)
end)
