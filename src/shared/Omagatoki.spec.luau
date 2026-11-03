--!strict
-- 逢魔刻の夕闇の色の重み（#108）。

local Config = require("./Config")
local Omagatoki = require("./Omagatoki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local DEF = Config.Kata.OmagatokiMitame

test("型の外は 0 で、Nobi 秒で付き切り、終わりの Modori 秒で戻る", function()
	expect(Omagatoki.omoOf(DEF, -1, 6)).toBe(0)
	expect(Omagatoki.omoOf(DEF, 0, 6)).toBe(0)
	expect(Omagatoki.omoOf(DEF, DEF.Nobi, 6)).toBe(1)
	expect(Omagatoki.omoOf(DEF, 6 - DEF.Modori - 0.01, 6)).toBe(1)
	expect(Omagatoki.omoOf(DEF, 6, 6)).toBe(0)
	local naka = Omagatoki.omoOf(DEF, DEF.Nobi / 2, 6)
	expect(naka > 0 and naka < 1).toBe(true)
end)

test("目標へは YameModori 秒で 0 から 1 まで動く速さを超えずに寄る", function()
	expect(Omagatoki.susumu(1, 0, 0.1, 0.3)).toBeNear(1 - 0.1 / 0.3, 1e-6)
	expect(Omagatoki.susumu(0, 1, 0.1, 0.3)).toBeNear(0.1 / 0.3, 1e-6)
	expect(Omagatoki.susumu(0.5, 0.5, 0.1, 0.3)).toBe(0.5)
	expect(Omagatoki.susumu(0.9, 1, 0.1, 0.3)).toBe(1)
	expect(Omagatoki.susumu(0.05, 0, 0.1, 0.3)).toBe(0)
end)

test("色の付く速さと戻る速さは、susumu の上限より遅い（途中でつかえない）", function()
	expect(DEF.Nobi >= DEF.YameModori).toBe(true)
	expect(DEF.Modori >= DEF.YameModori).toBe(true)
end)
