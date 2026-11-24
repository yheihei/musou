--!strict
local Config = require("./Config")
local GamenChosei = require("./GamenChosei")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test(
	"画面の調整は伊賀2 の新しい配置だけ。伊賀1 とほかのステージは注視点 0・枠の倍率 1 のまま（#159 の本人の決定 2026-11-24）",
	function()
		local chushi, waku = {}, {}
		for id in Config.GamenChosei.ChushiUe do
			table.insert(chushi, id)
		end
		for id in Config.GamenChosei.KaiwaWakuBai do
			table.insert(waku, id)
		end
		expect(chushi).toEqual({ "Iga2Shin" })
		expect(waku).toEqual({ "Iga2Shin" })
		expect(Stages.get("Iga2Shin") ~= nil).toBe(true)
		expect(GamenChosei.chushiUeOf("Iga2Shin")).toBe(1.5)
		expect(GamenChosei.wakuBaiOf("Iga2Shin")).toBe(0.78)
		local kazu = 0
		for id in Stages.definitions do
			kazu += 1
			if id ~= "Iga2Shin" then
				expect(GamenChosei.chushiUeOf(id)).toBe(0)
				expect(GamenChosei.wakuBaiOf(id)).toBe(1)
			end
		end
		expect(kazu > 1).toBe(true)
		expect(GamenChosei.chushiUeOf("Iga1")).toBe(0)
		expect(GamenChosei.wakuBaiOf("Iga1")).toBe(1)
		expect(GamenChosei.chushiUeOf(nil)).toBe(0)
		expect(GamenChosei.wakuBaiOf(nil)).toBe(1)
	end
)

test("Attribute の値は範囲に収めて読み、数でなければ変えない値にする", function()
	expect(GamenChosei.chushiUeYomu(nil)).toBe(0)
	expect(GamenChosei.chushiUeYomu("1.5")).toBe(0)
	expect(GamenChosei.chushiUeYomu(0 / 0)).toBe(0)
	expect(GamenChosei.chushiUeYomu(-2)).toBe(0)
	expect(GamenChosei.chushiUeYomu(1.5)).toBe(1.5)
	expect(GamenChosei.chushiUeYomu(99)).toBe(Config.GamenChosei.ChushiUeMax)
	expect(GamenChosei.wakuBaiYomu(nil)).toBe(1)
	expect(GamenChosei.wakuBaiYomu(true)).toBe(1)
	expect(GamenChosei.wakuBaiYomu(0 / 0)).toBe(1)
	expect(GamenChosei.wakuBaiYomu(0.78)).toBe(0.78)
	expect(GamenChosei.wakuBaiYomu(0.1)).toBe(Config.GamenChosei.KaiwaWakuBaiMin)
	expect(GamenChosei.wakuBaiYomu(2)).toBe(1)
	expect(GamenChosei.CHUSHI_ATTRIBUTE ~= GamenChosei.WAKU_ATTRIBUTE).toBe(true)
end)
