--!strict
local KosatsuE = require("./KosatsuE")
local testkit = require("@testkit")

local test = testkit.test
local expect = testkit.expect

test("日本語の人には、プレースに入っている高札の絵をそのまま出す（#394）", function()
	for mai in KosatsuE.HYO do
		expect(KosatsuE.sakiOf("ja", mai, "rbxassetid://1")).toBe("rbxassetid://1")
	end
end)

test("英語の人には、表にある絵 6 つとも英語の札を出す（#394）", function()
	local kazu = 0
	local mita: { [string]: boolean } = {}
	for mai, e in KosatsuE.HYO do
		local saki = KosatsuE.sakiOf("en", mai, "rbxassetid://1")
		expect(saki).toBe(e.en)
		expect(string.match(saki, "^rbxassetid://%d+$") ~= nil).toBe(true)
		-- 同じ絵を 2 か所に入れていない
		expect(mita[saki] == nil).toBe(true)
		mita[saki] = true
		kazu += 1
	end
	expect(kazu).toBe(6)
	for _, mai in { "Hidari", "Migi", "E1", "E2", "E3", "E4" } do
		expect(KosatsuE.HYO[mai] ~= nil).toBe(true)
	end
end)

test("表に無い絵・言語は、プレースの絵のまま（#394）", function()
	expect(KosatsuE.sakiOf("en", "E9", "rbxassetid://7")).toBe("rbxassetid://7")
	expect(KosatsuE.sakiOf("fr", "Hidari", "rbxassetid://7")).toBe("rbxassetid://7")
end)

test(
	"絵は名前だけで引く。高札の Model の名前・枚数・1 枚に載る絵の数を表に持たない（#422）",
	function()
		-- 行は 言語 → ID だけ（高札の名前の段が無い）
		for _, e in KosatsuE.HYO do
			for gengo, id in e do
				expect(type(gengo)).toBe("string")
				expect(type(id)).toBe("string")
			end
		end
		-- 高札の Model は、置く道具が書く Attribute で見分ける
		expect(KosatsuE.SHIRUSHI).toBe("OkuHan")
		-- 画面の側（KosatsuController）に、高札の Model の名前と枚数の決め打ちが無い
		local source = testkit.readFile("src/client/Controllers/KosatsuController.luau") :: string
		for _, kotoba in { '"Kosatsu"', "Lobby.Kosatsu", "Kosatsu2", "Kosatsu3", '"E1"', '"Hidari"' } do
			expect(string.find(source, kotoba, 1, true)).toBe(nil)
		end
		expect(string.find(source, "KosatsuE.SHIRUSHI", 1, true) ~= nil).toBe(true)
	end
)
