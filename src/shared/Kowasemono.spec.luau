--!strict
local Config = require("./Config")
local Kowasemono = require("./Kowasemono")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function params(kae: { [string]: number }): Config.HeikiSection
	local p = table.clone(Config.Heiki)
	for key, value in kae do
		(p :: any)[key] = value
	end
	return p
end

local P = params({ OshiBairitsu = 0.5, DojiKiru = 4, TeppoIryoku = 30, TeppoKijunHeisu = 40, KogekiKyori = 30 })

test("遠くの押す力は割合と倍率に比例し、個体戦の担当の兵は押さない", function()
	local zentai = Kowasemono.oshiOf({ heisu = 100, shiki = 50 }, 50, 1, P)
	expect(zentai > 0).toBe(true)
	expect(Kowasemono.oshiOf({ heisu = 100, shiki = 50 }, 50, 0.5, P)).toBeNear(zentai / 2, 1e-9)
	expect(Kowasemono.oshiOf({ heisu = 100, shiki = 50 }, 50, 1, params({ OshiBairitsu = 1 }))).toBeNear(
		zentai * 2,
		1e-9
	)
	expect(Kowasemono.oshiOf({ heisu = 100, shiki = 50, kirikomi = 40 }, 50, 1, P)).toBeNear(
		Kowasemono.oshiOf({ heisu = 60, shiki = 50 }, 50, 1, P),
		1e-9
	)
	expect(Kowasemono.oshiOf({ heisu = 10, shiki = 50, kirikomi = 99 }, 50, 1, P)).toBe(0)
	-- 士気が持ち主より高い隊ほど強く押す
	expect(Kowasemono.oshiOf({ heisu = 100, shiki = 80 }, 50, 1, P) > zentai).toBe(true)
end)

test("物 1 つへ向ける割合は、相手の部隊・将・物の数で等しく分ける", function()
	expect(Kowasemono.wariaiOf(0, 0, 1)).toBe(1)
	expect(Kowasemono.wariaiOf(1, 0, 1)).toBeNear(0.5, 1e-9)
	expect(Kowasemono.wariaiOf(1, 1, 2)).toBeNear(0.25, 1e-9)
	expect(Kowasemono.wariaiOf(3, 0, 0)).toBe(0)
end)

test("個体の 1 撃は、全部当たると隊全体の毎秒とそろう", function()
	local side = { heisu = 120, shiki = 50, kirikomi = 30 }
	local ichigeki = Kowasemono.ichigekiOf(side, 50, P)
	local byo = Kowasemono.oshiOf({ heisu = 120, shiki = 50 }, 50, 1, P)
	expect(ichigeki * P.DojiKiru / Kowasemono.kankakuOf()).toBeNear(byo, 1e-9)
end)

test("鉄砲の 1 斉射は基準の兵数まで比例し、それより多くても同じ", function()
	expect(Kowasemono.teppoOf(40, P)).toBe(30)
	expect(Kowasemono.teppoOf(80, P)).toBe(30)
	expect(Kowasemono.teppoOf(20, P)).toBeNear(15, 1e-9)
	expect(Kowasemono.teppoOf(0, P)).toBe(0)
end)

test("遠くで数えるのは、個体が出ていない隊が攻める距離の内にいる時だけ", function()
	expect(Kowasemono.tookuKa(0, 30, P)).toBe(true)
	expect(Kowasemono.tookuKa(1, 10, P)).toBe(false)
	expect(Kowasemono.tookuKa(0, 30.5, P)).toBe(false)
end)
