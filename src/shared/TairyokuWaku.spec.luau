--!strict
local Characters = require("./Characters")
local Config = require("./Config")
local HudKankaku = require("./HudKankaku")
local KaoGraphic = require("./KaoGraphic")
local TairyokuWaku = require("./TairyokuWaku")
local TouchLayout = require("./TouchLayout")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Rect = TairyokuWaku.Rect

local function rightOf(rect: Rect): number
	return rect.x + rect.width
end

local function bottomOf(rect: Rect): number
	return rect.y + rect.height
end

-- 枠の中の行（HUDController の ROW1_Y・ROW2_Y を縦の中心に、高さ 24 の見出しと体力の数の欄、太さ 20 と 12 のゲージ）
local ROW1_Y, ROW2_Y = 26, 58
local ROW_HEIGHT = 24

-- 操作キャラクター（Config.luau の Stats 節の Characters。選べるキャラクター）
local function sosaCharacters(): { string }
	local ids = {}
	for id in Config.Stats.Characters do
		table.insert(ids, id)
	end
	table.sort(ids)
	return ids
end

test(
	"枠の大きさは TouchLayout の左下の体力の枠と同じ（人物の丸い絵を出しても変えない）",
	function()
		local pc = TouchLayout.pcScreensOf(1280, 720, 3).Status
		expect(pc.width).toBe(TairyokuWaku.WIDTH)
		expect(pc.height).toBe(TairyokuWaku.HEIGHT)
		local touch = TouchLayout.screensOf(1120, 640).Status
		expect(touch.width).toBe(TairyokuWaku.WIDTH)
		expect(touch.height).toBe(TairyokuWaku.HEIGHT)
	end
)

test(
	"絵の無い並びは今までの並び（見出しは左の余白から、ゲージは見出しの右に Kumi、体力の数の欄の左に Retsu あけて 284）",
	function()
		local narabi = TairyokuWaku.narabiOf(false)
		expect(narabi.kao).toBe(nil)
		expect(narabi.midashiX).toBe(HudKankaku.WakuYoko)
		expect(narabi.gaugeX).toBe(narabi.midashiX + TairyokuWaku.MIDASHI_WIDTH + HudKankaku.Kumi)
		expect(narabi.migi).toBe(TairyokuWaku.WIDTH - HudKankaku.WakuYoko)
		expect(narabi.migi - TairyokuWaku.SUU_WIDTH - (narabi.gaugeX + narabi.gaugeWidth)).toBe(HudKankaku.Retsu)
		expect({ narabi.midashiX, narabi.gaugeX, narabi.gaugeWidth, narabi.migi }).toEqual({ 16, 52, 284, 444 })
	end
)

test(
	"人物の丸い絵は枠の内側の左上に上下の余白を除いた丸で置き、見出し・ゲージ・体力の数・ストックの丸に重ならない",
	function()
		local narabi = TairyokuWaku.narabiOf(true)
		local kao = narabi.kao
		if not kao then
			error("絵の範囲が無い")
		end
		-- 丸は枠の内側の余白の中（左は WakuYoko、上下は WakuTate）で、上下の余白を除いた高さいっぱい
		expect(kao.x).toBe(HudKankaku.WakuYoko)
		expect(kao.y).toBe(HudKankaku.WakuTate)
		expect(kao.width).toBe(kao.height)
		expect(bottomOf(kao)).toBe(TairyokuWaku.HEIGHT - HudKankaku.WakuTate)
		expect(kao.width).toBe(TairyokuWaku.KAO_SIZE)
		-- 見出しは丸の右に Retsu あけ、ゲージは見出しの右に Kumi あける
		expect(narabi.midashiX - rightOf(kao)).toBe(HudKankaku.Retsu)
		expect(narabi.gaugeX - (narabi.midashiX + TairyokuWaku.MIDASHI_WIDTH)).toBe(HudKankaku.Kumi)
		-- 体力の数の欄とストックの丸の右端（右の余白）は絵の無い並びと同じで、数の欄の左に Retsu あけてゲージを止める
		local nashi = TairyokuWaku.narabiOf(false)
		expect(narabi.migi).toBe(nashi.migi)
		local suuLeft = narabi.migi - TairyokuWaku.SUU_WIDTH
		expect(suuLeft - (narabi.gaugeX + narabi.gaugeWidth)).toBe(HudKankaku.Retsu)
		-- ストックの丸の並び（右寄せ）は、2行目のゲージの右に Retsu 以上あく
		local stockLeft = narabi.migi - TairyokuWaku.stockWidthOf(Config.Ougi.MaxStock)
		expect(stockLeft - (narabi.gaugeX + narabi.gaugeWidth) >= HudKankaku.Retsu).toBe(true)
		-- ゲージは見本の A の長さ（GAUGE_MIN）以上を残し、絵の無い並びより短い
		expect(narabi.gaugeWidth >= TairyokuWaku.GAUGE_MIN).toBe(true)
		expect(narabi.gaugeWidth < nashi.gaugeWidth).toBe(true)
		expect({ narabi.midashiX, narabi.gaugeX, narabi.gaugeWidth }).toEqual({ 96, 132, 204 })
		-- 丸は2つの行の見出しの左にあり、見出し・ゲージ・数の欄・ストックの丸のどれとも横に重ならない
		for _, rowY in { ROW1_Y, ROW2_Y } do
			local top, bottom = rowY - ROW_HEIGHT / 2, rowY + ROW_HEIGHT / 2
			expect(top >= HudKankaku.WakuTate and bottom <= TairyokuWaku.HEIGHT - HudKankaku.WakuTate).toBe(true)
			expect(rightOf(kao) <= narabi.midashiX).toBe(true)
		end
		expect(rightOf(kao) < suuLeft and rightOf(kao) < stockLeft).toBe(true)
	end
)

test(
	"顔は顔グラフィックの登録表の操作キャラクターの通常の表情で、登録の無いキャラクターと決まっていないときは出さない",
	function()
		local ids = sosaCharacters()
		expect(#ids >= 4).toBe(true)
		for _, id in ids do
			local image = TairyokuWaku.kaoOf(id)
			if image == nil then
				error(`{id} の顔が無い`)
			end
			expect(image).toBe(KaoGraphic.imageOf(id, "Tsujo"))
			expect(TairyokuWaku.kaoMieruOf(image, 1)).toBe(true)
		end
		-- 登録の無いキャラクター（試験の上忍）・まだ決まっていない（nil）・文字でない値は出さない
		expect(Characters.get("ShikenJonin1") ~= nil).toBe(true)
		expect(KaoGraphic.imageOf("ShikenJonin1", "Tsujo")).toBe(nil)
		for _, value in { "ShikenJonin1", "Nai", 5, true } :: { any } do
			expect(TairyokuWaku.kaoOf(value)).toBe(nil)
		end
		expect(TairyokuWaku.kaoOf(nil)).toBe(nil)
		expect(TairyokuWaku.kaoMieruOf(nil, 1)).toBe(false)
	end
)

test(
	"PC では出し、タッチの配置で枠を縮めて丸が画面で KAO_MIN（32px）を下回る画面（一番小さいスマホ）では出さない",
	function()
		local image = TairyokuWaku.kaoOf("KanaOni")
		expect(TairyokuWaku.KAO_MIN).toBe(32)
		-- PC は縮めない
		expect(TairyokuWaku.kaoMieruOf(image, 1)).toBe(true)
		-- 横長のタッチの画面を 560x240 から 2600x1100 まで調べる
		local mieru, kakusu = 0, 0
		for width = 560, 2600, 20 do
			for height = 240, 1100, 20 do
				if width >= height then
					local layout = TouchLayout.compute(width, height)
					local okisa = TairyokuWaku.KAO_SIZE * layout.scale
					local shown = TairyokuWaku.kaoMieruOf(image, layout.scale)
					if shown ~= (okisa >= TairyokuWaku.KAO_MIN - 1e-9) then
						error(`{width}x{height}: 丸 {okisa}px で出すかが {shown}`)
					end
					if shown then
						mieru += 1
					else
						kakusu += 1
					end
				end
			end
		end
		expect(mieru > 0 and kakusu > 0).toBe(true)
		-- PM判断と #180 で見てきた画面（実際の画面のピクセル）
		local function at(width: number, height: number): boolean
			return TairyokuWaku.kaoMieruOf(image, TouchLayout.compute(width, height).scale)
		end
		expect(at(667, 375)).toBe(true) -- iPhone SE の横画面（丸 約 40px）
		expect(at(667, 317)).toBe(true) -- 丸 約 34px
		expect(at(560, 320)).toBe(true) -- 丸 34px
		expect(at(560, 285)).toBe(false) -- 丸 約 30px
		expect(at(560, 240)).toBe(false) -- 一番小さいスマホ（丸 約 26px）
		expect(at(1179, 819)).toBe(true) -- 縮めない
		-- 出さない画面は絵の無い並び（ゲージを長くする）
		expect(TairyokuWaku.narabiOf(false).gaugeWidth > TairyokuWaku.narabiOf(true).gaugeWidth).toBe(true)
	end
)

test(
	"丸の中は見本の A の切り方（直径 80 の丸に 100×100 の絵を左 -10・上 -6）と同じ範囲を写す",
	function()
		local kiri = TairyokuWaku.kiriOf()
		expect({ kiri.x, kiri.y, kiri.size }).toEqual({ 51, 31, 410 })
		-- 画像の中に収まる
		expect(kiri.x >= 0 and kiri.x + kiri.size <= KaoGraphic.SIZE).toBe(true)
		expect(kiri.y >= 0 and kiri.y + kiri.size <= KaoGraphic.SIZE).toBe(true)
		-- 見本の丸 80 に写すと、左 -10・上 -6 に 100 の絵を置いた範囲（1px 未満の差）
		local bai = 80 / kiri.size
		expect(math.abs(KaoGraphic.SIZE * bai - 100) < 1).toBe(true)
		expect(math.abs(kiri.x * bai - 10) < 1).toBe(true)
		expect(math.abs(kiri.y * bai - 6) < 1).toBe(true)
	end
)

test(
	"HUDController は左下の枠の並びと人物の丸い絵を TairyokuWaku で決め、CharacterId とタッチの配置の変化で置き直す",
	function()
		local hud = testkit.readFile("src/client/Controllers/HUDController.luau") :: string
		expect(hud ~= nil).toBe(true)
		for _, line in
			{
				"local PANEL_WIDTH = TairyokuWaku.WIDTH",
				"local PANEL_HEIGHT = TairyokuWaku.HEIGHT",
				"local HEALTH_TEXT_WIDTH = TairyokuWaku.SUU_WIDTH",
				"local image = TairyokuWaku.kaoOf(characterId)",
				"local mieru = TairyokuWaku.kaoMieruOf(image, if layout.active then layout.scale else 1)",
				"local narabi = TairyokuWaku.narabiOf(mieru)",
				"ImageRectOffset = Vector2.new(kiri.x, kiri.y)",
				"ImageRectSize = Vector2.new(kiri.size, kiri.size)",
				'player:GetAttributeChangedSignal("CharacterId")',
				'gui.panel:SetAttribute("KaoMieru", mieru)',
				"applyKao(gui)",
				"BackgroundColor3 = HudIsho.Color.KaoChi",
			}
		do
			if not string.find(hud, line, 1, true) then
				error(`HUDController.luau に「{line}」が無い`)
			end
		end
		-- 前の、並びを数で決めた行は残さない
		for _, old in { "local BAR_X =", "local BAR_WIDTH =", "local PANEL_WIDTH = 460" } do
			if string.find(hud, old, 1, true) then
				error(`HUDController.luau に前の「{old}」が残っている`)
			end
		end
		-- ストックの丸の大きさと間は同じ値を読む
		expect(string.find(hud, "local PIP_SIZE = TairyokuWaku.MARU", 1, true) ~= nil).toBe(true)
		expect(string.find(hud, "local PIP_GAP = TairyokuWaku.MARU_KAN", 1, true) ~= nil).toBe(true)
		-- 見出しの文字の大きさ（Ui.TextSize.Small）は TairyokuWaku.MIDASHI_SIZE と同じ
		local ui = testkit.readFile("src/client/Ui.luau") :: string
		expect(string.find(ui, `\tSmall = {TairyokuWaku.MIDASHI_SIZE},`, 1, true) ~= nil).toBe(true)
	end
)
