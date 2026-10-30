--!strict
local Config = require("./Config")
local Hibana = require("./Hibana")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local v = vector.create

test("窓の中では Max 回まで出し、窓を過ぎたら数え直す", function()
	local state = Hibana.new()
	local results = {}
	for _ = 1, 6 do
		table.insert(results, Hibana.yurusu(state, 10, 4, 0.25))
	end
	expect(results).toEqual({ true, true, true, true, false, false })
	-- 窓の終わりの手前はまだ出さない
	expect(Hibana.yurusu(state, 10.125, 4, 0.25)).toBe(false)
	-- 窓を過ぎたら数え直す
	expect(Hibana.yurusu(state, 10.25, 4, 0.25)).toBe(true)
	expect(state.kazu).toBe(1)
	expect(state.hajime).toBe(10.25)
end)

test(
	"C5 の1回の撒き（八方の当たりがまとめて届く）でも、Config の上限までしか出さない",
	function()
		local state = Hibana.new()
		local shown = 0
		-- 8 方向 × 3 体に同じ時刻に当たる
		for _ = 1, 24 do
			if Hibana.yurusu(state, 5, Config.Hibana.Max, Config.Hibana.Interval) then
				shown += 1
			end
		end
		expect(shown).toBe(Config.Hibana.Max)
		expect(Config.Hibana.Max > 0).toBe(true)
		expect(Config.Hibana.Interval > 0).toBe(true)
	end
)

test("火花は体の中心から攻撃元の側へ水平に出し、高さは体の中心のまま", function()
	local position, toward = Hibana.ichiOf(v(0, 3, 0), v(10, 8, 0), 1.1)
	expect(position.x).toBeNear(1.1)
	expect(position.y).toBe(3)
	expect(position.z).toBeNear(0)
	local direction = toward :: vector
	expect(direction.x).toBeNear(1)
	expect(direction.y).toBe(0)
end)

test("攻撃元が真上か同じ位置なら、体の中心で向きは無い", function()
	local position, toward = Hibana.ichiOf(v(1, 3, 2), v(1, 9, 2), 1.1)
	expect(position).toEqual(v(1, 3, 2))
	expect(toward).toBe(nil)
end)
