--!strict
local Config = require("./Config")
local GekihaEnshutsu = require("./GekihaEnshutsu")
local BattleStatus = require("./BattleStatus")
local HudKankaku = require("./HudKankaku")
local Moji = require("./Moji")
local TairyokuWaku = require("./TairyokuWaku")
local TouchLayout = require("./TouchLayout")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Rect = TairyokuWaku.Rect

local function rect(x: number, y: number, width: number, height: number): Rect
	return { x = x, y = y, width = width, height = height }
end

local function rightOf(r: Rect): number
	return r.x + r.width
end

local function bottomOf(r: Rect): number
	return r.y + r.height
end

-- 枠の中の部品の範囲（HUDController の置き方。行の縦の中心に、見出しと体力の数の欄は行の箱の高さ、ゲージとストックの丸は
-- それぞれの太さで置く）
local function buhinOf(): { [string]: Rect }
	local narabi = TairyokuWaku.narabi()
	local half = TairyokuWaku.ROW_HEIGHT / 2
	local stockWidth = TairyokuWaku.stockWidthOf(Config.Ougi.MaxStock)
	return {
		HealthLabel = rect(narabi.midashiX, narabi.row1Y - half, TairyokuWaku.MIDASHI_WIDTH, TairyokuWaku.ROW_HEIGHT),
		OugiLabel = rect(narabi.midashiX, narabi.row2Y - half, TairyokuWaku.MIDASHI_WIDTH, TairyokuWaku.ROW_HEIGHT),
		Health = rect(
			narabi.gaugeX,
			narabi.row1Y - TairyokuWaku.HEALTH_BAR_HEIGHT / 2,
			narabi.gaugeWidth,
			TairyokuWaku.HEALTH_BAR_HEIGHT
		),
		OugiGauge = rect(
			narabi.gaugeX,
			narabi.row2Y - TairyokuWaku.GAUGE_HEIGHT / 2,
			narabi.gaugeWidth,
			TairyokuWaku.GAUGE_HEIGHT
		),
		HealthText = rect(
			narabi.migi - TairyokuWaku.SUU_WIDTH,
			narabi.row1Y - half,
			TairyokuWaku.SUU_WIDTH,
			TairyokuWaku.ROW_HEIGHT
		),
		OugiStock = rect(narabi.migi - stockWidth, narabi.row2Y - TairyokuWaku.MARU / 2, stockWidth, TairyokuWaku.MARU),
	}
end

test(
	"枠は TouchLayout の左下の体力の枠と同じ大きさで、高さは右下の撃破の表示の枠とそろえる（2つの帯の上端が同じ高さ）",
	function()
		local pc = TouchLayout.pcScreensOf(1280, 720, 3)
		expect(pc.Status.width).toBe(TairyokuWaku.WIDTH)
		expect(pc.Status.height).toBe(TairyokuWaku.HEIGHT)
		local touch = TouchLayout.screensOf(1120, 640).Status
		expect(touch.width).toBe(TairyokuWaku.WIDTH)
		expect(touch.height).toBe(TairyokuWaku.HEIGHT)
		expect(TairyokuWaku.HEIGHT).toBe(GekihaEnshutsu.WAKU_HEIGHT)
		-- 撃破の表示を右下に置く狭い窓では、左下の枠と上端と下端がそろう（広い窓は撃破の表示が右上。#182）
		local narrow = TouchLayout.pcScreensOf(900, 640, 0)
		expect(narrow.Status.y).toBe(narrow.Gekihasu.y)
		expect(bottomOf(narrow.Status)).toBe(bottomOf(narrow.Gekihasu))
		expect({ TairyokuWaku.WIDTH, TairyokuWaku.HEIGHT }).toEqual({ 460, 72 })
	end
)

test(
	"見出しは左の余白から、ゲージは見出しの右に Kumi、体力の数の欄の左に Retsu あけ、数とストックの丸は右の余白にそろえる（#178）",
	function()
		local narabi = TairyokuWaku.narabi()
		local buhin = buhinOf()
		expect(narabi.midashiX).toBe(HudKankaku.WakuYoko)
		expect(narabi.gaugeX - rightOf(buhin.HealthLabel)).toBe(HudKankaku.Kumi)
		expect(buhin.HealthText.x - rightOf(buhin.Health)).toBe(HudKankaku.Retsu)
		expect(narabi.migi).toBe(TairyokuWaku.WIDTH - HudKankaku.WakuYoko)
		expect(rightOf(buhin.HealthText)).toBe(narabi.migi)
		expect(rightOf(buhin.OugiStock)).toBe(narabi.migi)
		-- ストックの丸の並び（右寄せ）は、2行目のゲージの右に Retsu 以上あく
		expect(buhin.OugiStock.x - rightOf(buhin.OugiGauge) >= HudKankaku.Retsu).toBe(true)
		-- 体力のゲージは長い主の線のまま（人物の丸い絵があったときの 204 より長い前の長さ）
		expect({ narabi.midashiX, narabi.gaugeX, narabi.gaugeWidth, narabi.migi }).toEqual({ 16, 52, 284, 444 })
	end
)

test(
	"2行は上下の余白（WakuTate）の内に収まり、行どうしは重ならず、上と下の余白がそろう",
	function()
		local narabi = TairyokuWaku.narabi()
		local buhin = buhinOf()
		for name, r in buhin do
			if r.x < HudKankaku.WakuYoko or rightOf(r) > TairyokuWaku.WIDTH - HudKankaku.WakuYoko then
				error(`{name} が左右の余白の外（{r.x}〜{rightOf(r)}）`)
			end
			if r.y < HudKankaku.WakuTate or bottomOf(r) > TairyokuWaku.HEIGHT - HudKankaku.WakuTate then
				error(`{name} が上下の余白の外（{r.y}〜{bottomOf(r)}）`)
			end
		end
		-- 1行目の箱の下と2行目の箱の上の間
		local half = TairyokuWaku.ROW_HEIGHT / 2
		expect((narabi.row2Y - half) - (narabi.row1Y + half) >= HudKankaku.Dan).toBe(true)
		-- 上の余白（行の箱の上）と下の余白（行の箱の下）は同じ
		expect(narabi.row1Y - half).toBe(TairyokuWaku.HEIGHT - (narabi.row2Y + half))
		-- 1行目の部品は2行目の部品と縦に重ならない
		for _, a in { buhin.HealthLabel, buhin.Health, buhin.HealthText } do
			for _, b in { buhin.OugiLabel, buhin.OugiGauge, buhin.OugiStock } do
				expect(bottomOf(a) <= b.y).toBe(true)
			end
		end
		expect({ narabi.row1Y, narabi.row2Y }).toEqual({ 20, 52 })
	end
)

test(
	"地は左を濃く右へ薄れ、体力の数とストックの丸の後ろでも KOISA_MIN 以上の濃さを残す",
	function()
		local narabi = TairyokuWaku.narabi()
		local buhin = buhinOf()
		-- 左端は前の四角い枠と同じ濃さ（透明度 0.3）で、右へ行くほど薄く、右端は数の後ろより薄い
		expect(math.abs(TairyokuWaku.obiKoisaOf(0) - 0.7) < 1e-9).toBe(true)
		local previous = math.huge
		for x = 0, TairyokuWaku.WIDTH, 10 do
			local koisa = TairyokuWaku.obiKoisaOf(x)
			expect(koisa <= previous + 1e-9).toBe(true)
			previous = koisa
		end
		expect(TairyokuWaku.obiKoisaOf(TairyokuWaku.WIDTH) < TairyokuWaku.obiKoisaOf(narabi.migi)).toBe(true)
		expect(TairyokuWaku.obiKoisaOf(TairyokuWaku.WIDTH) < 0.3).toBe(true)
		-- 数とストックの丸の右端（一番薄い所）でも下限の濃さを残す
		for _, r in { buhin.HealthText, buhin.OugiStock } do
			expect(TairyokuWaku.obiKoisaOf(rightOf(r)) >= TairyokuWaku.KOISA_MIN).toBe(true)
		end
		-- 見出しとゲージの左側は前の枠と同じ濃さに近い
		expect(TairyokuWaku.obiKoisaOf(rightOf(buhin.HealthLabel)) > 0.65).toBe(true)
		-- 薄れ方の点は位置の順で、0 から 1 まで
		local points = TairyokuWaku.OBI_USURE
		expect(points[1][1]).toBe(0)
		expect(points[#points][1]).toBe(1)
		for index = 2, #points do
			expect(points[index][1] > points[index - 1][1]).toBe(true)
		end
	end
)

test(
	"HUDController は左下の枠を TairyokuWaku の大きさ・並び・薄れ方で作り、人物の丸い絵と操作の案内と「操作」の札を出さない（#182 の PM判断 2026-10-22 18:46）",
	function()
		local hud = testkit.readFile("src/client/Controllers/HUDController.luau") :: string
		expect(hud ~= nil).toBe(true)
		for _, line in
			{
				"local PANEL_WIDTH = TairyokuWaku.WIDTH",
				"local PANEL_HEIGHT = TairyokuWaku.HEIGHT",
				"local NARABI = TairyokuWaku.narabi()",
				"local HEALTH_TEXT_WIDTH = TairyokuWaku.SUU_WIDTH",
				"local PIP_SIZE = TairyokuWaku.MARU",
				"local PIP_GAP = TairyokuWaku.MARU_KAN",
				"BackgroundTransparency = TairyokuWaku.OBI_TRANSPARENCY",
				'Ui.create("UIGradient", { Name = "Fade", Transparency = HudIsho.sequence(TairyokuWaku.OBI_USURE) })',
				'}, HudIsho.Color.Kinzoku, 0, "Right"),',
			}
		do
			if not string.find(hud, line, 1, true) then
				error(`HUDController.luau に「{line}」が無い`)
			end
		end
		-- 消した部品と、前の四角い枠の飾り（右上の斜めの切り込み）を残さない
		for _, old in
			{
				'Name = "Kao"',
				'Name = "Hint"',
				'Name = "SosaFuda"',
				'Name = "Kirikomi"',
				"KaoMieru",
				"SosaAnnai",
				"InputMap.hints",
				"sosaPressed",
				"CharacterId",
			}
		do
			if string.find(hud, old, 1, true) then
				error(`HUDController.luau に消した「{old}」が残っている`)
			end
		end
		-- 見出しの文字の大きさ（Ui.TextSize.Small）は TairyokuWaku.MIDASHI_SIZE と同じ
		local ui = testkit.readFile("src/client/Ui.luau") :: string
		expect(string.find(ui, `\tSmall = {TairyokuWaku.MIDASHI_SIZE},`, 1, true) ~= nil).toBe(true)
		-- 操作の案内の判断と設定は残さない
		expect(testkit.readFile("src/shared/SosaAnnai.luau")).toBe(nil)
		expect((Config :: any).SosaAnnai).toBe(nil)
	end
)

test(
	"秘計の墨帯のカットインの顔は残す（顔の画像の先読みと帯の顔の絵。左下の顔だけを消した）",
	function()
		local sumiobi = testkit.readFile("src/client/SumiobiHyoji.luau") :: string
		expect(sumiobi ~= nil).toBe(true)
		expect(string.find(sumiobi, "PreloadAsync", 1, true) ~= nil).toBe(true)
		expect(string.find(sumiobi, 'GetAttributeChangedSignal("CharacterId")', 1, true) ~= nil).toBe(true)
	end
)

test(
	"戦闘中の台詞は左下の枠の上でなく画面の上部の会話の枠に出す（#125 の PM判断 2026-11-10 18:03。左下の会話の枠は廃止）",
	function()
		local width, height = 1179, 761
		local screens = TouchLayout.pcScreensOf(width, height, 3)
		expect(screens.Hint).toBe(nil)
		-- TouchLayout は前の台詞の場所（左下の枠の上）を空けたまま、ほかの部品を並べる
		expect(screens.Status.y - bottomOf(screens.Serifu)).toBe(HudKankaku.TsumiSerifu)
		local serifu = testkit.readFile("src/client/Controllers/SerifuController.luau") :: string
		expect(serifu ~= nil).toBe(true)
		expect(string.find(serifu, "KaiwaMado.dasu(gui.mado,", 1, true) ~= nil).toBe(true)
		for _, old in { "TairyokuWaku", "TsumiSerifu", "Ui.hudLift", "placement.serifu" } do
			if string.find(serifu, old, 1, true) then
				error(`SerifuController.luau に左下の枠の置き方の「{old}」が残る`)
			end
		end
	end
)

test("枠を縮めなければ、中の出し方は今の並びのまま（#178）", function()
	local narabi = TairyokuWaku.narabi()
	for _, scale in { 1, 0.914, 12 / 14 } do
		local hyoji = TairyokuWaku.hyojiOf(scale)
		expect(hyoji.hojo).toBe(true)
		expect(hyoji.suuSize).toBe(TairyokuWaku.SUU_SIZE)
		expect(hyoji.suuHeight).toBe(TairyokuWaku.ROW_HEIGHT)
		expect(hyoji.gaugeX).toBe(narabi.gaugeX)
		expect(hyoji.gaugeWidth).toBe(narabi.gaugeWidth)
	end
end)

test(
	"縮めた枠では体力の数が読める下限以上で、下限を下回る見出しと「/ 上限」は出さず、ゲージの右端は変えない（#178）",
	function()
		local narabi = TairyokuWaku.narabi()
		local migi = narabi.gaugeX + narabi.gaugeWidth
		local minText = Config.SmallScreen.MinTextSize
		-- 667×375・667×317・560×285・560×240 の倍率
		for _, scale in { 667 / 1120, 317 / 640, 285 / 640, 240 / 640 } do
			local hyoji = TairyokuWaku.hyojiOf(scale)
			expect(hyoji.suuSize * scale >= minText).toBe(true)
			expect(TairyokuWaku.MIDASHI_SIZE * scale < minText).toBe(true)
			expect(hyoji.hojo).toBe(false)
			expect(hyoji.gaugeX).toBe(narabi.midashiX)
			expect(hyoji.gaugeX + hyoji.gaugeWidth).toBe(migi)
		end
	end
)

test(
	"体力の数を大きくしても枠の上と 2 行目のストックの丸に掛からない（#178）",
	function()
		local narabi = TairyokuWaku.narabi()
		for _, scale in { 0.6, 0.495, 0.375, 0.2, 0.05 } do
			local hyoji = TairyokuWaku.hyojiOf(scale)
			expect(narabi.row1Y - hyoji.suuHeight / 2 >= 0).toBe(true)
			expect(narabi.row1Y + hyoji.suuHeight / 2 <= narabi.row2Y - TairyokuWaku.MARU / 2).toBe(true)
			-- 3 桁の数が欄の幅に入る（Heavy の数字は 1 字 0.65 em 以下）
			expect(3 * 0.65 * hyoji.suuSize <= TairyokuWaku.SUU_WIDTH).toBe(true)
		end
	end
)

test("再出撃の保護の表示は PC の大きさで 2 行のまま変えない（#178）", function()
	for _, scale in { 1, 0.914, 12 / 14 } do
		local hogo = TairyokuWaku.hogoHyojiOf(scale)
		expect(hogo.kaijo).toBe(true)
		expect(hogo.tanbun).toBe(false)
		expect(hogo.jikanSize).toBe(TairyokuWaku.HOGO_JIKAN_SIZE)
		expect(hogo.jikanY).toBe(TairyokuWaku.HOGO_JIKAN_Y)
		expect(hogo.jikanHeight).toBe(TairyokuWaku.HOGO_JIKAN_HEIGHT)
	end
end)

test(
	"狭い画面の保護の表示は説明を隠し、残りの秒数の文が下限以上で表示の枠に入る（#178）",
	function()
		local minText = Config.SmallScreen.MinTextSize
		local haba = TairyokuWaku.HOGO_WIDTH - 2 * HudKankaku.WakuYoko
		-- 844×390・667×375・667×317・560×285・560×240 の倍率
		for _, scale in { 390 / 640, 667 / 1120, 317 / 640, 285 / 640, 240 / 640 } do
			local hogo = TairyokuWaku.hogoHyojiOf(scale)
			expect(hogo.kaijo).toBe(false)
			expect(hogo.jikanSize * scale >= minText).toBe(true)
			expect(hogo.jikanY).toBe(0)
			expect(hogo.jikanHeight).toBe(TairyokuWaku.HOGO_HEIGHT)
			expect(hogo.jikanSize <= hogo.jikanHeight).toBe(true)
			local em = if hogo.tanbun then TairyokuWaku.HOGO_TANBUN_EM else TairyokuWaku.HOGO_NAGABUN_EM
			expect(em * hogo.jikanSize <= haba).toBe(true)
		end
		-- 文は入る限り長いまま。入らない狭さで短くする
		expect(TairyokuWaku.hogoHyojiOf(317 / 640).tanbun).toBe(false)
		expect(TairyokuWaku.hogoHyojiOf(240 / 640).tanbun).toBe(true)
	end
)

test(
	"見出しの欄は今の言語の文の幅。日本語は 2 字ぶんのまま、英語は「Ougi」が入る幅に広げてゲージを右から始める（#392）",
	function()
		-- 日本語（既定）は今までの並び
		expect(TairyokuWaku.midashiWidth()).toBe(TairyokuWaku.MIDASHI_WIDTH)
		local ja = TairyokuWaku.narabi()
		expect(ja.midashiWidth).toBe(TairyokuWaku.MIDASHI_WIDTH)
		expect(ja.gaugeX).toBe(ja.midashiX + TairyokuWaku.MIDASHI_WIDTH + HudKankaku.Kumi)
		Moji.setGengo("en")
		local ok, err = pcall(function()
			local haba = TairyokuWaku.midashiWidth()
			expect(haba >= BattleStatus.textWidth("Ougi", TairyokuWaku.MIDASHI_SIZE)).toBe(true)
			expect(haba >= BattleStatus.textWidth("HP", TairyokuWaku.MIDASHI_SIZE)).toBe(true)
			expect(haba > TairyokuWaku.MIDASHI_WIDTH).toBe(true)
			local en = TairyokuWaku.narabi()
			expect(en.midashiWidth).toBe(haba)
			-- 見出しとゲージの間は同じで、ゲージの右端（体力の数の左）は動かない
			expect(en.gaugeX).toBe(en.midashiX + haba + HudKankaku.Kumi)
			expect(en.gaugeX + en.gaugeWidth).toBe(ja.gaugeX + ja.gaugeWidth)
			expect(en.gaugeWidth > 0).toBe(true)
			-- 縮めて見出しを出さない画面は、今までどおり見出しの左端からゲージを始める
			local hyoji = TairyokuWaku.hyojiOf(0.5)
			if not hyoji.hojo then
				expect(hyoji.gaugeX).toBe(en.midashiX)
				expect(hyoji.gaugeX + hyoji.gaugeWidth).toBe(ja.gaugeX + ja.gaugeWidth)
			end
		end)
		-- ほかの spec は既定の ja で走る
		Moji.setGengo(Moji.KITEI)
		if not ok then
			error(err, 0)
		end
	end
)
