--!strict
local Config = require("./Config")
local KaradaIdo = require("./KaradaIdo")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("地上と空中で、生きていて拘束が無ければ寄せる", function()
	for _, state in { "Running", "RunningNoPhysics", "Landed", "Jumping", "Freefall" } do
		expect(KaradaIdo.yoseruka(state, 312, false)).toBe(true)
	end
end)

test("倒れた・拘束の間・Humanoid に任せる状態では寄せない", function()
	expect(KaradaIdo.yoseruka("Running", 0, false)).toBe(false)
	expect(KaradaIdo.yoseruka("Running", 312, true)).toBe(false)
	expect(KaradaIdo.yoseruka("Freefall", 312, true)).toBe(false)
	for _, state in
		{ "Dead", "Physics", "PlatformStanding", "Seated", "Climbing", "Swimming", "Ragdoll", "FallingDown" }
	do
		expect(KaradaIdo.yoseruka(state, 312, false)).toBe(false)
	end
end)

test("差が1フレームの量より小さければ、目標の速さにする", function()
	local x, z = KaradaIdo.yose(23, 0, 24, 0, 16.7)
	expect(x).toBe(24)
	expect(z).toBe(0)
end)

test("差が大きければ、目標の向きへ差の長さ maxDelta だけ寄せる", function()
	-- 緊急回避の拘束が外れた直後（+X へ 46.7）に止まる。1フレームで 16.7 落ちる
	local x, z = KaradaIdo.yose(46.7, 0, 0, 0, 16.7)
	expect(x).toBeNear(30, 1e-9)
	expect(z).toBe(0)
	-- 斜めの差は長さで寄せる（成分ごとに寄せない）
	x, z = KaradaIdo.yose(0, 0, 30, 40, 10)
	expect(x).toBeNear(6, 1e-9)
	expect(z).toBeNear(8, 1e-9)
end)

test("maxDelta が 0 以下なら、速さを変えない", function()
	local x, z = KaradaIdo.yose(5, -3, 24, 0, 0)
	expect(x).toBe(5)
	expect(z).toBe(-3)
end)

test("Config の加速なら、60 fps で全速 24 から2フレームで止まる（R15 の体と同じ）", function()
	local maxDelta = Config.Appearance.BoneIdoKasoku / 60
	local x, z = KaradaIdo.yose(24, 0, 0, 0, maxDelta)
	expect(x > 0).toBe(true)
	x, z = KaradaIdo.yose(x, z, 0, 0, maxDelta)
	expect(x).toBe(0)
	expect(z).toBe(0)
end)
