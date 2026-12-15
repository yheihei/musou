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

test("幹にかかる線は、寄り道の円への接線の点へ寄る（中心が左なら右へ）", function()
	local sakuin = Shogai.sakuin({ maru(10, 0.5, 2) }, MASU)
	local x, z = Shogai.yokeru(sakuin, 0, 0, 30, 0, HANKEI, YOYU, MAE)
	expect(z < 0).toBe(true)
	expect(math.abs(math.sqrt((x - 10) ^ 2 + (z - 0.5) ^ 2) - 4) < 1e-6).toBe(true)
	expect(math.abs((x * (x - 10) + z * (z - 0.5))) < 1e-6).toBe(true)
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

test(
	"行き先が障害物の中なら外へ出す（本当の厚みの内なら、来る所から見て向こう側へ）",
	function()
		local sakuin = Shogai.sakuin({ kaku(0, 0, 1, 0, 10, 0.5) }, MASU)
		local x, z = Shogai.soto(sakuin, 3, 1.0, HANKEI, 0, 10)
		expect({ x, z }).toEqual({ 3, 1.5 })
		local x2, z2 = Shogai.soto(sakuin, 3, 0.2, HANKEI, 0, 10)
		expect({ x2, z2 }).toEqual({ 3, -1.5 })
	end
)

test("幹の円は、部品の軸に沿って高さに比べた分ずらす", function()
	local miki = Shogai.mikiOf("Matsu", { r = 0.1, x = -0.2, z = 0 }, 100, 50, 0, 1, -1, 0, 20, 0.8)
	expect(close(miki.x, 100)).toBe(true)
	expect(close(miki.z, 46)).toBe(true)
	expect(close(miki.r, 2)).toBe(true)
	local hosoi = Shogai.mikiOf("Momiji", { r = 0.01, x = 0, z = 0 }, 0, 0, 1, 0, 0, 1, 20, 0.8)
	expect(hosoi.r).toBe(0.8)
end)

test("建物の部品の角の並びを、向きのある長方形で囲む", function()
	local kura = Shogai.kakou("Kura", { { 0, 0 }, { 0, 6 }, { 12, 0 }, { 12, 6 } }, 0, 2, 1)
	expect(kura and kura.uz).toBe(1)
	expect(kura and { kura.x, kura.z, kura.hu, kura.hv }).toEqual({ 6, 3, 3, 6 })
	expect(Shogai.kakou("Nashi", {}, 1, 0, 1)).toBe(nil)
end)

test("ほかの壁の中に入る角の端は回らず、もう一方の端を回る", function()
	local sakuin = Shogai.sakuin({ kaku(0, 0, 1, 0, 10, 0.5), kaku(11, 3, 0, 1, 7, 0.5) }, MASU)
	local x, z = Shogai.yokeru(sakuin, 2, -6, 6, 6, HANKEI, YOYU, MAE)
	expect(close(x, -12)).toBe(true)
	expect(close(z, -2.5)).toBe(true)
end)

test("同じ線の上のすき間の狭い幕は 1 枚にまとめ、広い口と円はそのまま", function()
	local list = Shogai.tsunagu({
		kaku(-10, 0, 1, 0, 5, 0.5),
		kaku(1, 0, 1, 0, 5, 0.5),
		kaku(20, 0, 1, 0, 2, 0.5),
		maru(0, 30, 2),
	}, 4)
	expect(#list).toBe(3)
	local matome = list[2]
	expect(matome.kind).toBe("Kaku")
	if matome.kind == "Kaku" then
		expect(close(matome.x, -4.5)).toBe(true)
		expect(close(matome.hu, 10.5)).toBe(true)
	end
end)
