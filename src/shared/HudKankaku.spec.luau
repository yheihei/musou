--!strict
local HudKankaku = require("./HudKankaku")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local NAMES = { "WakuYoko", "WakuTate", "FudaYoko", "FudaTate", "Dan", "Kumi", "Retsu" }

test("間隔の値は 4 の倍数の段階（4・8・12・16）から選ぶ", function()
	for _, name in NAMES do
		local value = (HudKankaku :: any)[name]
		expect(type(value)).toBe("number")
		if not table.find({ 4, 8, 12, 16 }, value) then
			error(`{name} が {value}（4・8・12・16 のどれでもない）`)
		end
	end
end)

test(
	"小さい札より枠と帯の内側を広くあけ、項目の中より項目のまとまりどうしを広くあける",
	function()
		expect(HudKankaku.FudaYoko <= HudKankaku.WakuYoko).toBe(true)
		expect(HudKankaku.FudaTate <= HudKankaku.WakuTate).toBe(true)
		expect(HudKankaku.Dan <= HudKankaku.Kumi).toBe(true)
		expect(HudKankaku.Kumi < HudKankaku.Retsu).toBe(true)
		-- 左右の余白は上下より広い（横長の枠と帯の端の文字を、枠の縁から離す）
		expect(HudKankaku.WakuYoko > HudKankaku.WakuTate).toBe(true)
	end
)

test(
	"左下の体力の枠・秘計の枚・保護の表示・撃破の表示は、決まりの値で並べる（同じ値を数で書き直さない）",
	function()
		local hud = testkit.readFile("src/client/Controllers/HUDController.luau") :: string
		expect(hud ~= nil).toBe(true)
		for _, line in
			{
				"local PANEL_PADDING = HudKankaku.WakuYoko",
				"local PANEL_PADDING_RIGHT = HudKankaku.WakuYoko",
				"local BAR_X = PANEL_PADDING + HEADING_WIDTH + HudKankaku.Kumi",
				"local BAR_GAP = HudKankaku.Retsu",
				"Position = UDim2.fromOffset(HudKankaku.FudaYoko, HudKankaku.FudaTate)",
				"Position = UDim2.fromOffset(PANEL_PADDING, 3)",
			}
		do
			if not string.find(hud, line, 1, true) then
				error(`HUDController.luau に「{line}」が無い`)
			end
		end
		local gekiha = testkit.readFile("src/client/GekihaHyoji.luau") :: string
		expect(gekiha ~= nil).toBe(true)
		for _, line in { "local LABEL_GAP = HudKankaku.Kumi", "local TOUCH_LABEL_GAP = HudKankaku.Kumi" } do
			if not string.find(gekiha, line, 1, true) then
				error(`GekihaHyoji.luau に「{line}」が無い`)
			end
		end
	end
)
