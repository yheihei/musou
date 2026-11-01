--!strict
local Config = require("./Config")
local KameraYure = require("./KameraYure")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("表に無い武器種は揺らさず、斬馬刀は締めのほうが強い", function()
	expect(KameraYure.tsuyosaOf("Shuriken", false)).toBe(0)
	expect(KameraYure.tsuyosaOf("Shuriken", true)).toBe(0)
	expect(KameraYure.tsuyosaOf("Doku", true)).toBe(0)
	expect(KameraYure.tsuyosaOf("Katana", true)).toBe(0)
	local tsujo = KameraYure.tsuyosaOf("Zanbato", false)
	local shime = KameraYure.tsuyosaOf("Zanbato", true)
	expect(tsujo > 0).toBe(true)
	expect(shime > tsujo).toBe(true)
end)

test(
	"まとめて当てても揺れを重ねず、間の中では今より強い当たりだけが揺らし直す",
	function()
		local state = KameraYure.new()
		expect(KameraYure.yurusu(state, 10, 0)).toBe(false)
		expect(KameraYure.yurusu(state, 10, 0.1)).toBe(true)
		-- 同じ時刻に同じ強さで何体に当てても1回
		expect(KameraYure.yurusu(state, 10, 0.1)).toBe(false)
		expect(KameraYure.yurusu(state, 10, 0.05)).toBe(false)
		-- 強い当たりは間の中でも揺らし直す
		expect(KameraYure.yurusu(state, 10.01, 0.3)).toBe(true)
		-- 間を過ぎれば弱い当たりでも揺らす
		expect(KameraYure.yurusu(state, 10.02 + Config.KameraYure.Aida, 0.1)).toBe(true)
		expect(state.tsuyosa).toBe(0.1)
	end
)

test("ずれは始めに下へ沈み、強さを超えず、Nagasa 秒で 0 になる", function()
	local tsuyosa = 0.3
	local nagasa = Config.KameraYure.Nagasa
	local x0, y0 = KameraYure.zureOf(tsuyosa, 0)
	expect(x0).toBe(0)
	expect(y0).toBe(-tsuyosa)
	for i = 0, 10 do
		local x, y = KameraYure.zureOf(tsuyosa, nagasa * i / 10)
		expect(math.sqrt(x * x + y * y) <= tsuyosa + 1e-9).toBe(true)
	end
	expect({ KameraYure.zureOf(tsuyosa, nagasa) }).toEqual({ 0, 0 })
	expect({ KameraYure.zureOf(tsuyosa, -0.01) }).toEqual({ 0, 0 })
end)

test("揺れは短く小さい（酔わず、画面の狙いを奪わない）", function()
	local params = Config.KameraYure
	expect(params.Nagasa <= 0.4).toBe(true)
	expect(params.Aida < params.Nagasa).toBe(true)
	for _, def in params.Bukishu do
		expect(def.Tsujo > 0 and def.Tsujo <= def.Shime).toBe(true)
		expect(def.Shime <= 0.5).toBe(true)
	end
end)
