--!strict
local Chika = require("./Chika")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 東へ潜って 10 下がり、北へまっすぐ進む道。地面は 0
local MICHI: Chika.Ichi = {
	id = "Michi",
	ten = { { x = 0, y = 0, z = 0 }, { x = 40, y = -30, z = 0 }, { x = 40, y = -30, z = -60 } },
	haba = 16,
	takasa = 14,
	hako = { x0 = -20, x1 = 60, z0 = -80, z1 = 20, soko = -40 },
}

test("道のいちばん近い所までの距離と、そこの床の高さを返す", function()
	local d, yuka = Chika.kyoriOf(MICHI, 20, 5)
	expect(d).toBeNear(5)
	expect(yuka).toBeNear(-15)
	d, yuka = Chika.kyoriOf(MICHI, 47, -30)
	expect(d).toBeNear(7)
	expect(yuka).toBeNear(-30)
end)

test("穴は道の幅だけ空き、土が薄い所は天井が無い", function()
	local yuka, tenjo, hiraki = Chika.anaOf(MICHI, 40, -30, 0)
	expect(yuka :: number).toBeNear(-30)
	expect(tenjo).toBeNear(-16)
	expect(hiraki).toBeNear(1)
	local _, asai = Chika.anaOf(MICHI, 8, 0, 0)
	expect(asai).toBe(math.huge)
	expect((Chika.anaOf(MICHI, 60, -30, 0))).toBe(nil)
end)

test("中にいるのは、床から天井までの間の人だけ", function()
	expect(Chika.nakaKa({ MICHI }, 40, -27, -30)).toBe(true)
	-- 真上の地面に立つ人・道から離れた人・箱の外
	expect(Chika.nakaKa({ MICHI }, 40, 3, -30)).toBe(false)
	expect(Chika.nakaKa({ MICHI }, 0, -27, -60)).toBe(false)
	expect(Chika.nakaKa({ MICHI }, 40, -27, -90)).toBe(false)
	expect(Chika.nakaKa({}, 40, -27, -30)).toBe(false)
end)

test("床は箱の所だけを空けて、重ならずに分ける", function()
	local function menseki(list: { Chika.Ichi }): number
		local kei = 0
		for _, ita in Chika.yukaOf(list, 200, 200) do
			kei += ita.sizeX * ita.sizeZ
		end
		return kei
	end
	expect(#Chika.yukaOf({}, 200, 200)).toBe(1)
	expect(menseki({})).toBeNear(40000)
	expect(menseki({ MICHI })).toBeNear(40000 - 80 * 100)
	for _, ita in Chika.yukaOf({ MICHI }, 200, 200) do
		local hanareX = math.abs(ita.x - 20) - ita.sizeX / 2 - 40
		local hanareZ = math.abs(ita.z + 30) - ita.sizeZ / 2 - 50
		expect(math.max(hanareX, hanareZ) >= 0).toBe(true)
	end
end)

test("箱がマスからずれる・区画からはみ出す・道に近すぎるのを見つける", function()
	expect(#Chika.problemsOf(MICHI, 200, 200)).toBe(0)
	expect(#Chika.problemsOf(MICHI, 100, 200) > 0).toBe(true)
	local zure = table.clone(MICHI)
	zure.hako = { x0 = -18, x1 = 60, z0 = -80, z1 = 20, soko = -40 }
	expect(#Chika.problemsOf(zure, 200, 200) > 0).toBe(true)
	local semai = table.clone(MICHI)
	semai.hako = { x0 = -20, x1 = 52, z0 = -80, z1 = 20, soko = -40 }
	expect(#Chika.problemsOf(semai, 200, 200) > 0).toBe(true)
end)
