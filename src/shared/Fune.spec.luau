--!strict
local Config = require("./Config")
local Fune = require("./Fune")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 橋（x ±20）で東西に切れた川
local KAWA = {
	{ x = -260, z = 360, sizeX = 480, sizeZ = 70 },
	{ x = 260, z = 360, sizeX = 480, sizeZ = 70 },
}

test("船は岸の点の側に横付けし、橋と反対の端の方から来る", function()
	local p = Config.Fune
	local kita = Fune.tsukuOf({ x = 75, z = 315 }, KAWA) :: Fune.Tsuku
	expect(kita.x).toBe(75)
	expect(kita.z).toBe(325 + p.KishiSuki + p.Haba / 2)
	expect(kita.kuruX).toBe(1)
	expect(kita.kuruZ).toBe(0)
	expect(kita.kishiZ).toBe(-1)
	local minami = Fune.tsukuOf({ x = -90, z = 400 }, KAWA) :: Fune.Tsuku
	expect(minami.z).toBe(395 - p.KishiSuki - p.Haba / 2)
	expect(minami.kuruX).toBe(-1)
	expect(minami.kishiZ).toBe(1)
	expect(Fune.tsukuOf({ x = 0, z = 0 }, {})).toBe(nil)
end)

test("船は川の四角からはみ出さない（着く所も、来る距離も）", function()
	local p = Config.Fune
	local hashi = Fune.tsukuOf({ x = 0, z = 300 }, KAWA) :: Fune.Tsuku
	expect(math.abs(hashi.x)).toBe(20 + p.Nagasa / 2)
	-- 南北に長い、短い川
	local tate = Fune.tsukuOf({ x = 60, z = 10 }, { { x = 0, z = 0, sizeX = 70, sizeZ = 80 } }) :: Fune.Tsuku
	expect(tate.x).toBe(35 - p.KishiSuki - p.Haba / 2)
	expect(tate.z).toBe(10)
	expect(tate.kuruZ).toBe(-1)
	expect(tate.kishiX).toBe(1)
	expect(Fune.kuruKyoriOf(tate)).toBe(40 - p.Nagasa / 2 + 10)
end)

test("残りの距離は、動き出す前は全部、TsukuByo 秒で 0。戻らない", function()
	local byo = Config.Fune.TsukuByo
	expect(Fune.nokoriOf(90, -1)).toBe(90)
	expect(Fune.nokoriOf(90, byo)).toBe(0)
	expect(Fune.nokoriOf(90, byo + 10)).toBe(0)
	expect(Fune.nokoriOf(90, byo / 2) < 45).toBe(true)
end)

test("立ち位置は 5 人まで重ならず、船の中にある", function()
	for a = 1, Fune.TEIIN do
		local za = Fune.zaOf(a)
		expect(math.abs(za.x) < Config.Fune.Haba / 2 - 1).toBe(true)
		expect(math.abs(za.z) < Config.Fune.Nagasa / 2 - 4).toBe(true)
		for b = 1, a - 1 do
			local hoka = Fune.zaOf(b)
			expect((za.x - hoka.x) ^ 2 + (za.z - hoka.z) ^ 2 > 16).toBe(true)
		end
	end
	expect(Fune.TEIIN).toBe(5)
end)
