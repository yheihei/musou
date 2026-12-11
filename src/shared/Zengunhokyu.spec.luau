--!strict
local Zengunhokyu = require("./Zengunhokyu")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local PARAMS: Zengunhokyu.Params = { Rate = 0.3 }

test("最大体力の割合だけ戻し、最大体力で止める", function()
	expect(Zengunhokyu.kaifukuOf(100, 1000, PARAMS)).toBeNear(400, 1e-9)
	expect(Zengunhokyu.kaifukuOf(900, 1000, PARAMS)).toBe(1000)
	expect(Zengunhokyu.kaifukuOf(1000, 1000, PARAMS)).toBe(1000)
end)

test("倒れているものは戻さない", function()
	expect(Zengunhokyu.kaifukuOf(0, 1000, PARAMS)).toBe(0)
end)

test(
	"対象は同じ軍の、倒れていない・満タンでないものだけで、候補の順に返す",
	function()
		local candidates: { Zengunhokyu.Candidate } = {
			{ id = "Hayate", gun = "Mikatagun", health = 500, maxHealth = 1000 },
			{ id = "Atoza", gun = "Tekigun", health = 500, maxHealth = 1000 },
			{ id = "Karuma", gun = "Mikatagun", health = 0, maxHealth = 1000 },
			{ id = "Aun", gun = "Mikatagun", health = 1000, maxHealth = 1000 },
			{ id = "1", gun = "Mikatagun", health = 10, maxHealth = 312 },
		}
		local ids = {}
		for _, candidate in Zengunhokyu.taishoOf("Mikatagun", candidates) do
			table.insert(ids, candidate.id)
		end
		expect(ids).toEqual({ "Hayate", "1" })
		expect(#Zengunhokyu.taishoOf("Mikatagun", { candidates[3], candidates[4] })).toBe(0)
	end
)
