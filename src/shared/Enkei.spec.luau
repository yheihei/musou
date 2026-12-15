--!strict
local Enkei = require("./Enkei")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local P = { Bai = 0.3, Chikai = 120, Toi = 160 }

test("近くは 1、遠くとメンバーなしは Bai、間は直線", function()
	expect(Enkei.baiOf(50, P)).toBe(1)
	expect(Enkei.baiOf(120, P)).toBe(1)
	expect(Enkei.baiOf(140, P)).toBeNear(0.65, 1e-9)
	expect(Enkei.baiOf(160, P)).toBeNear(0.3, 1e-9)
	expect(Enkei.baiOf(500, P)).toBeNear(0.3, 1e-9)
	expect(Enkei.baiOf(nil, P)).toBeNear(0.3, 1e-9)
end)

test("Bai 1 なら距離によらず 1。範囲の外の Bai と逆さの距離は受け付けない", function()
	expect(Enkei.baiOf(200, { Bai = 1, Chikai = 120, Toi = 160 })).toBe(1)
	expect(Enkei.baiOf(200, { Bai = -1, Chikai = 120, Toi = 160 })).toBe(0)
	-- Toi が Chikai 以下なら、Chikai を境に 1 と Bai に分ける
	expect(Enkei.baiOf(130, { Bai = 0.3, Chikai = 160, Toi = 120 })).toBe(1)
	expect(Enkei.baiOf(170, { Bai = 0.3, Chikai = 160, Toi = 120 })).toBeNear(0.3, 1e-9)
	expect(Enkei.baiOf(0 / 0, P)).toBeNear(0.3, 1e-9)
end)

test("いちばん近いメンバーで決める", function()
	local points = { { x = 300, z = 0 }, { x = 0, z = 130 } }
	expect(Enkei.baiAt({ x = 0, z = 0 }, points, P)).toBeNear(1 + (0.3 - 1) * 0.25, 1e-9)
	expect(Enkei.baiAt({ x = 0, z = 0 }, {}, P)).toBeNear(0.3, 1e-9)
end)
