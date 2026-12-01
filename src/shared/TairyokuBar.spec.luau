--!strict
local Config = require("./Config")
local TairyokuBar = require("./TairyokuBar")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 決め方の値。Config.luau の TairyokuBar 節と同じ値を写し、値を見直してもテストの意図が変わらないようにする
local PARAMS: TairyokuBar.Params = {
	NakamiSaisho = 0.04,
}

test("体力が 0 より上なら、中身を最小の幅より短くしない", function()
	-- 体力 0.17 / 600 で止まった将（#214）
	expect(TairyokuBar.nakamiOf(0.17 / 600, PARAMS)).toBe(0.04)
	expect(TairyokuBar.nakamiOf(0.001, PARAMS)).toBe(0.04)
	expect(TairyokuBar.nakamiOf(0.039, PARAMS)).toBe(0.04)
	expect(TairyokuBar.nakamiOf(1e-12, PARAMS)).toBe(0.04)
end)

test("体力 0 は幅 0 で、数でない値と負の値も幅 0", function()
	expect(TairyokuBar.nakamiOf(0, PARAMS)).toBe(0)
	expect(TairyokuBar.nakamiOf(-0.5, PARAMS)).toBe(0)
	expect(TairyokuBar.nakamiOf(0 / 0, PARAMS)).toBe(0)
end)

test("最小の幅より長い時は割合のままで、1 を超えない", function()
	expect(TairyokuBar.nakamiOf(0.04, PARAMS)).toBe(0.04)
	expect(TairyokuBar.nakamiOf(0.05, PARAMS)).toBe(0.05)
	expect(TairyokuBar.nakamiOf(0.5, PARAMS)).toBe(0.5)
	expect(TairyokuBar.nakamiOf(1, PARAMS)).toBe(1)
	expect(TairyokuBar.nakamiOf(1.2, PARAMS)).toBe(1)
	expect(TairyokuBar.nakamiOf(math.huge, PARAMS)).toBe(1)
end)

test("体力が減るほど幅は短くなるか同じで、長くならない", function()
	local mae = TairyokuBar.nakamiOf(1, PARAMS)
	for i = 199, 0, -1 do
		local haba = TairyokuBar.nakamiOf(i / 200, PARAMS)
		expect(haba <= mae).toBe(true)
		mae = haba
	end
end)

test("params を渡さなければ Config の TairyokuBar 節の値を使う", function()
	expect(TairyokuBar.nakamiOf(0.17 / 600)).toBe(Config.TairyokuBar.NakamiSaisho)
	expect(TairyokuBar.nakamiOf(0.5)).toBe(0.5)
	expect(TairyokuBar.nakamiOf(0)).toBe(0)
end)

test(
	"Config の最小の幅は、頭上のバーのどの長さでも 1 ピクセルより太く、細い線 1 本にとどまる",
	function()
		local saisho = Config.TairyokuBar.NakamiSaisho
		-- 上忍と首領の個体・付いてくる人物のバー（Appearance.luau の BAR_WIDTH 100）と、仲間のバー（Haba 〜 SaishoHaba）
		for _, haba in { 100, Config.NakamaTairyoku.Haba, Config.NakamaTairyoku.SaishoHaba } do
			expect(saisho * haba > 1).toBe(true)
		end
		expect(saisho * 100 <= 5).toBe(true)
	end
)

test(
	"頭上のバーは、上忍と首領の個体・付いてくる人物（Appearance）も仲間（NakamaTairyokuController）も同じ関数を通す",
	function()
		local appearance = testkit.readFile("src/shared/Appearance.luau") :: string
		local controller = testkit.readFile("src/client/Controllers/NakamaTairyokuController.luau") :: string
		expect(appearance ~= nil and controller ~= nil).toBe(true)
		local function mustFind(source: string, text: string, label: string)
			if not string.find(source, text, 1, true) then
				error(`{label} に「{text}」が無い`)
			end
		end
		local function mustNotFind(source: string, text: string, label: string)
			if string.find(source, text, 1, true) then
				error(`{label} に「{text}」が残っている`)
			end
		end
		-- 上忍と首領の個体（JoninKotaiService）と付いてくる人物（TsuijuService）は、どちらも Appearance.setHealthBar で書く
		mustFind(appearance, "fill.Size = UDim2.fromScale(TairyokuBar.nakamiOf(rate), 1)", "Appearance.luau")
		-- 仲間のバーは、作る時も毎フレームも、残りと残像の両方を通す
		mustFind(controller, "local function nakami(wariai: number): UDim2", "NakamaTairyokuController.luau")
		mustFind(controller, "return UDim2.fromScale(TairyokuBar.nakamiOf(wariai), 1)", "NakamaTairyokuController.luau")
		mustFind(controller, "local nokori = nakami(bar.zanzo.wariai)", "NakamaTairyokuController.luau")
		mustFind(controller, "local zanzo = nakami(bar.zanzo.zanzo)", "NakamaTairyokuController.luau")
		-- 割合をそのまま幅にする書き方を残さない
		mustNotFind(controller, "UDim2.fromScale(wariai, 1)", "NakamaTairyokuController.luau")
		mustNotFind(controller, "UDim2.fromScale(bar.zanzo", "NakamaTairyokuController.luau")
	end
)
