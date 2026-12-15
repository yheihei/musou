--!strict
local Shogai = require("./Shogai")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、値を固定する
local HANKEI, YOYU, MAE, MASU = 1, 1, 20, 16

local function maru(x: number, z: number, r: number): Shogai.Mono
	return { kind = "Maru", name = "Ki", x = x, z = z, r = r }
end

local function kaku(x: number, z: number, ux: number, uz: number, hu: number, hv: number): Shogai.Mono
	return { kind = "Kaku", name = "Maku", x = x, z = z, ux = ux, uz = uz, hu = hu, hv = hv }
end

local function close(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

test("障害物が無い線は、行き先をそのまま返す", function()
	local sakuin = Shogai.sakuin({ maru(0, 50, 2) }, MASU)
	local x, z = Shogai.yokeru(sakuin, 0, 0, 10, 0, HANKEI, YOYU, MAE)
	expect({ x, z }).toEqual({ 10, 0 })
end)

test("幹にかかる線は、幹の横へ寄り道する（中心が左なら右へ）", function()
	local sakuin = Shogai.sakuin({ maru(10, 0.5, 2) }, MASU)
	local x, z = Shogai.yokeru(sakuin, 0, 0, 30, 0, HANKEI, YOYU, MAE)
	expect(close(x, 10)).toBe(true)
	expect(close(z, 0.5 - 4)).toBe(true)
end)

test("先 mae より遠い障害物は、まだ避けない", function()
	local sakuin = Shogai.sakuin({ maru(40, 0, 2) }, MASU)
	local x, z = Shogai.yokeru(sakuin, 0, 0, 80, 0, HANKEI, YOYU, MAE)
	expect({ x, z }).toEqual({ 80, 0 })
end)

test("幕にかかる線は、行き先に近い側の角へ寄り道し、着いたら次の角へ回る", function()
	-- x 方向に長さ 20 の幕（z = 0）。向こう側の右寄りの点へ行く
	local sakuin = Shogai.sakuin({ kaku(0, 0, 1, 0, 10, 0.5) }, MASU)
	local x, z = Shogai.yokeru(sakuin, 2, -6, 6, 6, HANKEI, YOYU, MAE)
	expect(close(x, 12)).toBe(true)
	expect(close(z, -2.5)).toBe(true)
	local x2, z2 = Shogai.yokeru(sakuin, 12, -2.5, 6, 6, HANKEI, YOYU, MAE)
	expect(close(x2, 12)).toBe(true)
	expect(close(z2, 2.5)).toBe(true)
end)

test("幕の口（隙間）を通る線は、そのまま進む", function()
	local sakuin = Shogai.sakuin({ kaku(-12, 0, 1, 0, 6, 0.5), kaku(12, 0, 1, 0, 6, 0.5) }, MASU)
	local x, z = Shogai.yokeru(sakuin, 0, -10, 0, 10, HANKEI, YOYU, MAE)
	expect({ x, z }).toEqual({ 0, 10 })
end)

test("行き先が障害物の中なら、外の一番近い点へ出す", function()
	local sakuin = Shogai.sakuin({ kaku(0, 0, 1, 0, 10, 0.5) }, MASU)
	local x, z = Shogai.yokeru(sakuin, 0, 10, 3, 0.2, HANKEI, YOYU, MAE)
	expect(close(x, 3)).toBe(true)
	expect(math.abs(z - 1.5) < 0.05).toBe(true)
end)

test("中から外へ向かう線は止めない", function()
	local sakuin = Shogai.sakuin({ maru(0, 0, 2) }, MASU)
	local x, z = Shogai.yokeru(sakuin, 0, 2.5, 0, 10, HANKEI, YOYU, MAE)
	expect({ x, z }).toEqual({ 0, 10 })
end)

test("幹の円は、部品の軸に沿って高さに比べた分ずらす", function()
	local miki = Shogai.mikiOf("Matsu", { r = 0.1, x = -0.2, z = 0 }, 100, 50, 0, 1, -1, 0, 20, 0.8)
	expect(close(miki.x, 100)).toBe(true)
	expect(close(miki.z, 46)).toBe(true)
	expect(close(miki.r, 2)).toBe(true)
	local hosoi = Shogai.mikiOf("Momiji", { r = 0.01, x = 0, z = 0 }, 0, 0, 1, 0, 0, 1, 20, 0.8)
	expect(hosoi.r).toBe(0.8)
end)

test("向きの無い部品からは長方形を作らない", function()
	expect(Shogai.kakuOf("Maku", 0, 0, 0, 0, 10, 0.2, 1)).toBe(nil)
	local maku = Shogai.kakuOf("Maku", 0, 0, 0, 2, 10, 0.2, 1)
	expect(maku and maku.uz).toBe(1)
	expect(maku and maku.hv).toBe(0.5)
end)
