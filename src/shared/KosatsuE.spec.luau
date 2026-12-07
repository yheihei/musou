--!strict
local KosatsuE = require("./KosatsuE")
local testkit = require("@testkit")

local test = testkit.test
local expect = testkit.expect

test("日本語の人には、プレースに入っている高札の絵をそのまま出す（#394）", function()
	for fuda, gyo in KosatsuE.HYO do
		for mai in gyo do
			expect(KosatsuE.sakiOf("ja", fuda, mai, "rbxassetid://1")).toBe("rbxassetid://1")
		end
	end
end)

test("英語の人には、高札 2 枚の絵 6 つとも英語の札を出す（#394）", function()
	local kazu = 0
	local mita: { [string]: boolean } = {}
	for fuda, gyo in KosatsuE.HYO do
		for mai, e in gyo do
			local saki = KosatsuE.sakiOf("en", fuda, mai, "rbxassetid://1")
			expect(saki).toBe(e.en)
			expect(string.match(saki, "^rbxassetid://%d+$") ~= nil).toBe(true)
			-- 同じ絵を 2 か所に入れていない
			expect(mita[saki] == nil).toBe(true)
			mita[saki] = true
			kazu += 1
		end
	end
	expect(kazu).toBe(6)
	expect(KosatsuE.HYO.Kosatsu.Hidari ~= nil and KosatsuE.HYO.Kosatsu.Migi ~= nil).toBe(true)
	for i = 1, 4 do
		expect(KosatsuE.HYO.Kosatsu2[`E{i}`] ~= nil).toBe(true)
	end
end)

test("表に無い札・絵・言語は、プレースの絵のまま（#394）", function()
	expect(KosatsuE.sakiOf("en", "Kosatsu3", "E1", "rbxassetid://7")).toBe("rbxassetid://7")
	expect(KosatsuE.sakiOf("en", "Kosatsu", "E9", "rbxassetid://7")).toBe("rbxassetid://7")
	expect(KosatsuE.sakiOf("fr", "Kosatsu", "Hidari", "rbxassetid://7")).toBe("rbxassetid://7")
end)
