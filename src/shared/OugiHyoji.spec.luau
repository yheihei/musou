--!strict
local Config = require("./Config")
local OugiHyoji = require("./OugiHyoji")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local MAX = Config.Ougi.MaxStock

test(
	"0 本なら、丸は全部が空で、札も使えない系統。ゲージはためている途中の量",
	function()
		local hyoji = OugiHyoji.of(0, Config.Ougi.PerStock * 0.25)
		expect(hyoji.stock).toBe(0)
		expect(hyoji.fuda).toBe("Tsukaenai")
		expect(hyoji.gauge).toBe("Tameru")
		expect(hyoji.ratio).toBeNear(0.25)
		expect(#hyoji.maru).toBe(MAX)
		for _, jotai in hyoji.maru do
			expect(jotai).toBe("Tsukaenai")
		end
	end
)

test("丸は使える本数だけ左から使える系統にし、残りは空の系統にする", function()
	for stock = 1, MAX - 1 do
		local hyoji = OugiHyoji.of(stock, 0)
		expect(hyoji.fuda).toBe("Tsukaeru")
		expect(hyoji.gauge).toBe("Tameru")
		for index, jotai in hyoji.maru do
			expect(jotai).toBe(if index <= stock then "Tsukaeru" else "Tsukaenai")
		end
	end
end)

test(
	"上限の本数なら、ゲージは満タン（割合 1）で使える系統、丸は全部が使える系統",
	function()
		local hyoji = OugiHyoji.of(MAX, 0)
		expect(hyoji.gauge).toBe("Manten")
		expect(hyoji.ratio).toBe(1)
		expect(hyoji.fuda).toBe("Tsukaeru")
		for _, jotai in hyoji.maru do
			expect(jotai).toBe("Tsukaeru")
		end
	end
)

test(
	"Attribute が無いか範囲の外なら、0 本から上限までとゲージの 0 から 1 に収める",
	function()
		local none = OugiHyoji.of(nil, nil)
		expect(none.stock).toBe(0)
		expect(none.ratio).toBe(0)
		expect(none.fuda).toBe("Tsukaenai")
		expect(OugiHyoji.of(-2, -10).stock).toBe(0)
		expect(OugiHyoji.of(-2, -10).ratio).toBe(0)
		expect(OugiHyoji.of(MAX + 3, 0).stock).toBe(MAX)
		expect(OugiHyoji.of(MAX + 3, 0).gauge).toBe("Manten")
		expect(OugiHyoji.of(1, Config.Ougi.PerStock * 3).ratio).toBe(1)
		expect(OugiHyoji.of("2", 50).stock).toBe(0)
	end
)

test(
	"左下の HUD とタッチの奥義のボタンは、ストックと札と満タンのゲージを体力の危険と同じ赤の系統で塗らない",
	function()
		-- 体力の危険の赤（Ui.Color.HealthLow）と取り違えないよう、ストックの色を HudIsho の使えるかの色で決める（#182 の PM判断 10/21 09:50）
		for _, path in
			{ "src/client/Controllers/HUDController.luau", "src/client/Controllers/TouchControlsController.luau" }
		do
			local source = testkit.readFile(path) :: string
			expect(source ~= nil).toBe(true)
			for _, word in { "GaugeFull", "OugiHyoji.of(", "HudIsho.jotaiIroOf(" } do
				local found = string.find(source, word, 1, true) ~= nil
				if found ~= (word ~= "GaugeFull") then
					error(`{path} の「{word}」が{if found then "ある" else "無い"}`)
				end
			end
		end
	end
)
