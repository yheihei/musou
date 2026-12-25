--!strict
local AtariTome = require("./AtariTome")
local Config = require("./Config")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local DEF = Config.Tegotae.Tome

test("止めの間は遅れが増え、追い付いたら 0 に戻って元の動きに重なる", function()
	local state = AtariTome.new()
	expect(AtariTome.zureOf(state, 10)).toBe(0)
	AtariTome.tomeru(state, 10, 0.05)
	expect(AtariTome.zureOf(state, 10)).toBe(0)
	local saidai = 0.05 * (1 - DEF.Susumi)
	expect(AtariTome.zureOf(state, 10.05)).toBeNear(saidai)
	expect(AtariTome.zureOf(state, 10.05 + saidai / (DEF.Oitsuki - 1) / 2)).toBeNear(saidai / 2)
	expect(AtariTome.zureOf(state, 10.05 + saidai / (DEF.Oitsuki - 1) + 0.001)).toBe(0)
end)

test("同じ時に続けて当たっても足さず、長いほうだけ止める", function()
	local state = AtariTome.new()
	AtariTome.tomeru(state, 10, 0.08)
	AtariTome.tomeru(state, 10, 0.03)
	expect(AtariTome.zureOf(state, 10.08)).toBeNear(0.08 * (1 - DEF.Susumi))
end)

test(
	"追い付く途中の次の当たりは残りの遅れから止め直し、遅れは上限を超えない",
	function()
		local state = AtariTome.new()
		AtariTome.tomeru(state, 10, 0.05)
		local mae = AtariTome.zureOf(state, 10.07)
		AtariTome.tomeru(state, 10.07, 0.03)
		expect(AtariTome.zureOf(state, 10.07)).toBeNear(mae)
		expect(AtariTome.zureOf(state, 10.1)).toBeNear(mae + 0.03 * (1 - DEF.Susumi))
		for kai = 1, 20 do
			AtariTome.tomeru(state, 10.1 + kai * 0.02, 0.1)
			expect(AtariTome.zureOf(state, 10.12 + kai * 0.02) <= DEF.Jogen + 1e-6).toBe(true)
		end
	end
)
