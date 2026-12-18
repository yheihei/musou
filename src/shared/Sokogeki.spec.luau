--!strict
local Sokogeki = require("./Sokogeki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local PARAMS: Sokogeki.Params = {
	Dasu = true,
	CheckInterval = 1,
	HeiryokuRate = 0.3,
	Shiki = 25,
	Tsuzuku = 60,
	ShubiMoDeru = false,
	Taisho = { A = "Tekigun", B = "Dareka" },
}

-- 総兵力 1000 を見た後の状態
local function mita(): Sokogeki.State
	local state = Sokogeki.shoki()
	Sokogeki.susumeru(state, { heiryoku = 1000, shiki = 50 }, 1, PARAMS)
	return state
end

test("表に無いステージと正しくない軍は対象にしない", function()
	expect(Sokogeki.taishoOf("A", PARAMS)).toBe("Tekigun")
	expect(Sokogeki.taishoOf("B", PARAMS)).toBe(nil)
	expect(Sokogeki.taishoOf("C", PARAMS)).toBe(nil)
	expect(Sokogeki.taishoOf(nil, PARAMS)).toBe(nil)
end)

test("兵力と士気の両方が境目以下の時だけ悪い", function()
	local state = mita()
	expect(Sokogeki.warui(state, { heiryoku = 300, shiki = 25 }, PARAMS)).toBe(true)
	expect(Sokogeki.warui(state, { heiryoku = 301, shiki = 25 }, PARAMS)).toBe(false)
	expect(Sokogeki.warui(state, { heiryoku = 300, shiki = 26 }, PARAMS)).toBe(false)
end)

test("総兵力を一度も見ていない軍は悪いとみなさない", function()
	local state = Sokogeki.shoki()
	expect(Sokogeki.warui(state, { heiryoku = 0, shiki = 0 }, PARAMS)).toBe(false)
	expect(Sokogeki.susumeru(state, { heiryoku = 0, shiki = 0 }, 100, PARAMS)).toBe(false)
end)

test("悪いままが続いた秒で 1 回だけ始まる", function()
	local state = mita()
	local warui = { heiryoku = 200, shiki = 10 }
	expect(Sokogeki.susumeru(state, warui, 59, PARAMS)).toBe(false)
	expect(Sokogeki.susumeru(state, warui, 1, PARAMS)).toBe(true)
	expect(state.hatsudo).toBe(true)
	expect(Sokogeki.susumeru(state, warui, 60, PARAMS)).toBe(false)
end)

test("途中で条件が切れたら 0 から数え直す", function()
	local state = mita()
	local warui = { heiryoku = 200, shiki = 10 }
	Sokogeki.susumeru(state, warui, 50, PARAMS)
	Sokogeki.susumeru(state, { heiryoku = 200, shiki = 40 }, 1, PARAMS)
	expect(state.tsuzuki).toBe(0)
	expect(Sokogeki.susumeru(state, warui, 59, PARAMS)).toBe(false)
end)

test("割合は増えた後のいちばん多い値から測る", function()
	local state = mita()
	Sokogeki.susumeru(state, { heiryoku = 2000, shiki = 50 }, 1, PARAMS)
	expect(Sokogeki.rateOf(state, 500)).toBe(0.25)
	expect(Sokogeki.rateOf(Sokogeki.shoki(), 0)).toBe(1)
end)

test("首領は出ず、将のいない部隊は設定で決まる", function()
	expect(Sokogeki.deruKa(true, false, PARAMS)).toBe(true)
	expect(Sokogeki.deruKa(true, true, PARAMS)).toBe(false)
	expect(Sokogeki.deruKa(false, false, PARAMS)).toBe(false)
	local shubiMo = table.clone(PARAMS)
	shubiMo.ShubiMoDeru = true
	expect(Sokogeki.deruKa(false, false, shubiMo)).toBe(true)
end)
