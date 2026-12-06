--!strict
-- 模様の材質（MaterialVariant）の表（Moyo.luau。#349）の検査。名前が重ならず、元の材質と並べ方が Roblox の Enum の名前で、
-- 画像が登録済みの ID（rbxassetid://数字）で、タイルが大きめ（低い画質・スマホで模様がつぶれない）であることを確かめる。
-- 画像の見た目と、部品の Color が模様に掛かることは Studio の画で確かめる
local Moyo = require("./Moyo")
local roblox = require("@lune/roblox")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function enumNamesOf(enum: any): { [string]: boolean }
	local result: { [string]: boolean } = {}
	for _, item in enum:GetEnumItems() do
		result[item.Name] = true
	end
	return result
end

test("名前はどれも違い、元の材質と並べ方は Roblox の Enum の名前。get で引ける", function()
	local materials = enumNamesOf(roblox.Enum.Material)
	local patterns = enumNamesOf(roblox.Enum.MaterialPattern)
	local names: { [string]: boolean } = {}
	for _, moyo in Moyo.LIST do
		expect(names[moyo.name]).toBe(nil)
		names[moyo.name] = true
		expect(materials[moyo.base]).toBe(true)
		expect(patterns[moyo.pattern]).toBe(true)
		expect(Moyo.get(moyo.name)).toBe(moyo)
	end
	expect(Moyo.get("Nai")).toBe(nil)
	expect(#Moyo.LIST).toBe(9)
end)

test("画像の組はどれも使われ、3 枚とも登録済みの ID（rbxassetid://数字）", function()
	local tsukau: { [string]: boolean } = {}
	for _, moyo in Moyo.LIST do
		local gazo = Moyo.gazoOf(moyo)
		expect(gazo ~= nil).toBe(true)
		tsukau[moyo.gazo] = true
	end
	local kazu = 0
	local ids: { [string]: boolean } = {}
	for key, gazo in Moyo.GAZO do
		kazu += 1
		expect(tsukau[key]).toBe(true)
		expect(#gazo.nani > 0).toBe(true)
		for _, id in { gazo.color, gazo.normal, gazo.roughness } do
			expect(string.match(id, "^rbxassetid://%d+$") ~= nil).toBe(true)
			-- 同じ画像を 2 か所に書かない（色・法線・粗さの取り違えを見つける）
			expect(ids[id]).toBe(nil)
			ids[id] = true
		end
	end
	expect(kazu).toBe(8)
end)

test(
	"タイルは大きめ（低い画質・スマホで模様がつぶれない）。地面と漆喰は並びの繰り返しを目立たせない Organic",
	function()
		for _, moyo in Moyo.LIST do
			expect(moyo.studsPerTile >= 12).toBe(true)
		end
		for _, name in { "Tsuchi", "Jari", "Kusa", "Shikkui" } do
			expect((Moyo.get(name) :: Moyo.Moyo).pattern).toBe("Organic")
		end
		expect(Moyo.HEIKIN > 0 and Moyo.HEIKIN < 1).toBe(true)
	end
)
