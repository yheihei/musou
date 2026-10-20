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
