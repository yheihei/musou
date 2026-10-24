--!strict
local Config = require("./Config")
local SmallScreen = require("./SmallScreen")
local TouchControls = require("./TouchControls")
local TouchLayout = require("./TouchLayout")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 横画面の端末の安全な範囲（上のバー・ノッチ・ホームバーを除いた画面）の大きさ（ピクセル）
local PHONES = {
	{ name = "iPhone SE", width = 667, height = 317 },
	{ name = "小さい Android", width = 640, height = 302 },
	{ name = "iPhone 14", width = 750, height = 311 },
	{ name = "iPhone 15 Pro Max", width = 814, height = 351 },
	{ name = "横長の Android", width = 800, height = 302 },
	{ name = "iPhone SE（第1世代）", width = 568, height = 262 },
}

-- 今の配置のままにする大きい画面
local LARGE = {
	{ name = "iPad", width = 1024, height = 710 },
	{ name = "iPad mini", width = 1133, height = 666 },
	{ name = "Android タブレット", width = 1280, height = 742 },
	{ name = "PC の小さい窓", width = 1100, height = 492 },
	{ name = "Studio の窓", width = 1280, height = 542 },
	{ name = "フル HD", width = 1920, height = 1022 },
}

-- 呼び出し側（クライアント）の定数。変えたらここも直す
local RESULT_PANEL_WIDTH = 520 -- ResultController の PANEL_WIDTH
local RESULT_FOOTER_HEIGHT = 52 -- ResultController の BUTTON_HEIGHT
local WINDOW_WIDTH = 760 -- TokugiWindow の WINDOW_WIDTH
local DIALOGUE_MAX_WIDTH = 920 -- Dialogue の WINDOW_MAX_WIDTH

type Rect = SmallScreen.Rect

local function inside(r: Rect, width: number, height: number): boolean
	return r.x >= 0 and r.y >= 0 and r.x + r.width <= width + 1e-9 and r.y + r.height <= height + 1e-9
end

local function overlaps(a: Rect, b: Rect): boolean
	return a.x < b.x + b.width and b.x < a.x + a.width and a.y < b.y + b.height and b.y < a.y + a.height
end

test("小さい PC の窓でも、タッチでないときは元の配置を保つ", function()
	for _, size in { { 667, 317 }, { 800, 600 }, { 1280, 400 } } do
		expect(SmallScreen.isSmall(size[1], size[2])).toBe(true)
		expect(SmallScreen.useCompactLayout(size[1], size[2], false)).toBe(false)
	end
end)

test("同じスマホの大きさでも、入力を切り替えると元の配置へ戻る", function()
	for _, phone in PHONES do
		expect(SmallScreen.useCompactLayout(phone.width, phone.height, true)).toBe(true)
		expect(SmallScreen.useCompactLayout(phone.width, phone.height, false)).toBe(false)
		expect(SmallScreen.useCompactLayout(phone.width, phone.height, true)).toBe(true)
	end
	for _, large in LARGE do
		expect(SmallScreen.useCompactLayout(large.width, large.height, true)).toBe(false)
	end
end)

test("スマホの横画面は小さい画面、PC の窓とタブレットは大きい画面", function()
	for _, phone in PHONES do
		expect(SmallScreen.isSmall(phone.width, phone.height)).toBe(true)
	end
	for _, screen in LARGE do
		if SmallScreen.isSmall(screen.width, screen.height) then
			error(`{screen.name}（{screen.width}x{screen.height}）を小さい画面とみなした`)
		end
	end
	-- 幅だけが狭い窓も小さい画面
	expect(SmallScreen.isSmall(900, 700)).toBe(true)
	-- 大きさが決まる前は大きい画面として扱う
	expect(SmallScreen.isSmall(0, 0)).toBe(false)
end)

test("窓口の SetScreenSize で決められる大きさは 200 から 4096 まで", function()
	expect(SmallScreen.isValidSize(667, 317)).toBe(true)
	expect(SmallScreen.isValidSize(200, 4096)).toBe(true)
	expect(SmallScreen.isValidSize(199, 317)).toBe(false)
	expect(SmallScreen.isValidSize(667, 4097)).toBe(false)
end)

test(
	"縮めてよい倍率の下限は、一番小さい文字が読める下限を、ボタンが押せる大きさを下回らない倍率",
	function()
		local p = Config.SmallScreen
		expect(SmallScreen.minScale(14)).toBeNear(p.MinTextSize / 14)
		expect(SmallScreen.minScale(18, 52)).toBeNear(math.max(p.MinTextSize / 18, p.MinTouchSize / 52))
		-- 下限より小さい文字やボタンでも、大きくはしない
		expect(SmallScreen.minScale(10)).toBe(1)
		expect(SmallScreen.minScale(24, 40)).toBe(1)
	end
)

test("読める下限で止めた倍率は、下限より縮めず、それ以上ならそのまま", function()
	local p = Config.SmallScreen
	expect(SmallScreen.withReadableFloor(0.5, 14)).toBeNear(p.MinTextSize / 14)
	expect(SmallScreen.withReadableFloor(0.95, 14)).toBe(0.95)
	expect(SmallScreen.withReadableFloor(1, 13)).toBe(1)
	-- 縮めたあとの一番小さい文字は読める下限以上
	for _, scale in { 0.375, 0.47, 0.5, 0.55, 0.85 } do
		expect(SmallScreen.withReadableFloor(scale, 13) * 13 >= p.MinTextSize - 1e-9).toBe(true)
	end
end)

test("収まる倍率は、収まれば 1、収まらなければ縮め、下限より縮めない", function()
	expect(SmallScreen.fitScale(280, 300, 0.8)).toBe(1)
	expect(SmallScreen.fitScale(400, 300, 0.5)).toBeNear(0.75)
	expect(SmallScreen.fitScale(400, 300, 0.85)).toBe(0.85)
	-- 高さがまだ決まっていないときは縮めない
	expect(SmallScreen.fitScale(0, 300, 0.85)).toBe(1)
end)

test(
	"スマホのロビーは、左上に非公式の表記、右に出撃前の画面を、重ねずに画面の中へ並べる",
	function()
		local p = Config.SmallScreen
		for _, phone in PHONES do
			local lobby = SmallScreen.lobbyOf(phone.width, phone.height)
			local where = `{phone.name}（{phone.width}x{phone.height}）`
			for name, r in { notice = lobby.notice, panel = lobby.panel, waiting = lobby.waiting } do
				if not inside(r, phone.width, phone.height) then
					error(`{where}: {name} が画面からはみ出す`)
				end
			end
			if overlaps(lobby.notice, lobby.panel) or overlaps(lobby.notice, lobby.waiting) then
				error(`{where}: 非公式の表記と出撃前の画面が重なる`)
			end
			expect(lobby.notice.x).toBe(p.Margin)
			expect(lobby.panel.x + lobby.panel.width).toBe(phone.width - p.Margin)
			expect(lobby.panel.width >= p.PanelMinWidth and lobby.panel.width <= p.PanelMaxWidth).toBe(true)
			-- 出撃前の画面の欄のスクロールに 100 以上残る（見出しと出撃の帯を除く）
			if lobby.body < 100 then
				error(`{where}: 欄のスクロールが {lobby.body} しかない`)
			end
		end
	end
)

test(
	"非公式の表記は、見出しが収まる幅を残す（余白と両方の幅の下限が入る画面）",
	function()
		local p = Config.SmallScreen
		for width = p.Margin * 3 + p.NoticeMinWidth + p.PanelMinWidth, p.Width - 1, 25 do
			local lobby = SmallScreen.lobbyOf(width, 317)
			expect(lobby.notice.width >= p.NoticeMinWidth).toBe(true)
			-- 間は余白と同じ
			expect(lobby.panel.x - (lobby.notice.x + lobby.notice.width)).toBe(p.Margin)
		end
		-- 広い小さい画面では、出撃前の画面は大きい画面と同じ幅にし、残りを表記に使う
		local wide = SmallScreen.lobbyOf(990, 400)
		expect(wide.panel.width).toBe(p.PanelMaxWidth)
		expect(wide.notice.width > p.NoticeMinWidth).toBe(true)
	end
)

test("特技ツリーの窓は、余白の内側いっぱいに置き、横は中央にそろえる", function()
	local p = Config.SmallScreen
	for _, phone in PHONES do
		local window = SmallScreen.windowOf(phone.width, phone.height, WINDOW_WIDTH)
		expect(inside(window, phone.width, phone.height)).toBe(true)
		expect(window.y).toBe(p.Margin)
		expect(window.height).toBe(phone.height - p.Margin * 2)
		expect(window.width <= WINDOW_WIDTH).toBe(true)
		expect(window.x).toBeNear(phone.width - (window.x + window.width))
	end
end)

test(
	"リザルトは、パネルとその下のボタンの帯を画面に収め、収まらない中身はパネルの中でスクロールする",
	function()
		local p = Config.SmallScreen
		for _, phone in PHONES do
			for _, content in { 200, 354, 444, 900 } do
				local result =
					SmallScreen.resultOf(phone.width, phone.height, RESULT_PANEL_WIDTH, content, RESULT_FOOTER_HEIGHT)
				local where = `{phone.name} の中身 {content}`
				if not inside(result.panel, phone.width, phone.height) then
					error(`{where}: パネルが画面からはみ出す`)
				end
				if not inside(result.footer, phone.width, phone.height) then
					error(`{where}: ボタンの帯が画面からはみ出す`)
				end
				-- ボタンの帯はパネルの下に間隔をあけて置く
				expect(result.footer.y).toBeNear(result.panel.y + result.panel.height + p.Gap)
				expect(result.footer.height).toBe(RESULT_FOOTER_HEIGHT)
				expect(result.panel.height <= content).toBe(true)
				expect(
					result.panel.y >= p.Margin
						and result.footer.y + result.footer.height <= phone.height - p.Margin + 1e-9
				).toBe(true)
			end
		end
		-- 中身が収まれば、パネルは中身の高さで、まとめて縦の中央に置く
		local fits = SmallScreen.resultOf(667, 317, RESULT_PANEL_WIDTH, 200, RESULT_FOOTER_HEIGHT)
		expect(fits.panel.height).toBe(200)
		expect(fits.panel.y).toBeNear(317 - (fits.footer.y + fits.footer.height))
		expect(fits.panel.width).toBe(RESULT_PANEL_WIDTH)
	end
)

test(
	"会話窓は下に、タッチの端末のスキップのボタンは右上に置き、画面に収めて重ねない",
	function()
		local p = Config.SmallScreen
		for _, phone in PHONES do
			local dialogue = SmallScreen.dialogueOf(phone.width, phone.height, DIALOGUE_MAX_WIDTH)
			local skip = SmallScreen.skipOf(phone.width, phone.height)
			expect(inside(dialogue, phone.width, phone.height)).toBe(true)
			expect(inside(skip, phone.width, phone.height)).toBe(true)
			expect(overlaps(dialogue, skip)).toBe(false)
			expect(dialogue.y + dialogue.height).toBe(phone.height - p.Margin)
			expect(dialogue.height).toBe(p.DialogueHeight)
			expect(skip.x + skip.width).toBe(phone.width - p.Margin)
			expect(skip.y).toBe(p.Margin)
		end
	end
)

test("スキップのボタンは指で押せる大きさ", function()
	local p = Config.SmallScreen
	expect(math.min(p.SkipWidth, p.SkipHeight) >= p.MinTouchSize).toBe(true)
end)

-- 端末の入力の様子（TouchControls.Device）。省いた項目は、Studio でないスマホでタッチで遊んでいるときの値
local function device(overrides: { [string]: any }?): TouchControls.Device
	local result: { [string]: any } = {
		studio = false,
		touchEnabled = true,
		keyboardEnabled = false,
		preferredInput = "Touch",
		lastInputKind = "Touch",
	}
	for key, value in overrides or {} do
		result[key] = value
	end
	return result :: any
end

-- 端末 d の安全な範囲が width x height のとき、スマホの小さい画面か（クライアントの TouchControlsController と同じ決め方）
local function sumaho(
	d: TouchControls.Device,
	width: number,
	height: number,
	mode: TouchControls.Mode?,
	override: unknown?
)
	return SmallScreen.isSumaho(width, height, TouchControls.isTouchDevice(mode or "Auto", d), override)
end

-- スマホの小さい画面の判断（isSumaho）の代表の寸法（#119 の PM判断 2026-10-24 15:45 の確認条件。安全な範囲の大きさ）。
-- 既出の iPhone・Android の横画面と、端末の画面全体（844x390・932x430）と、左右のノッチを除いた値
local SUMAHO_PHONES = {
	{ name = "iPhone SE", width = 667, height = 317 },
	{ name = "小さい Android", width = 640, height = 302 },
	{ name = "iPhone 14", width = 750, height = 311 },
	{ name = "iPhone 15 Pro Max", width = 814, height = 351 },
	{ name = "横長の Android", width = 800, height = 302 },
	{ name = "iPhone SE（第1世代）", width = 568, height = 262 },
	{ name = "iPhone 14 の横画面の全体", width = 844, height = 390 },
	{ name = "iPhone 15 Pro Max の横画面の全体", width = 932, height = 430 },
	{ name = "iPhone 14（左右のノッチを除く）", width = 750, height = 390 },
	{ name = "iPhone 15 Pro Max（左右のノッチを除く）", width = 838, height = 430 },
	{ name = "iPhone 14（左右のノッチとホームバーを除く）", width = 750, height = 369 },
}

-- 詳細の2段を今までどおり出すタブレット（小さいタブレット・開いた折りたたみのスマホを含む。安全な範囲の大きさと画面全体）
local SUMAHO_TABLETS = {
	{ name = "900x700 のタブレット", width = 900, height = 700 },
	{ name = "iPad", width = 1024, height = 768 },
	{ name = "iPad（安全な範囲）", width = 1024, height = 710 },
	{ name = "iPad Air", width = 1180, height = 820 },
	{ name = "iPad mini", width = 1133, height = 744 },
	{ name = "iPad mini（安全な範囲）", width = 1133, height = 666 },
	{ name = "iPad Pro 12.9", width = 1366, height = 966 },
	{ name = "Android タブレット", width = 1280, height = 800 },
	{ name = "Android タブレット（安全な範囲）", width = 1280, height = 742 },
	{ name = "8 インチの Android タブレット", width = 962, height = 601 },
	{ name = "開いた折りたたみのスマホ", width = 829, height = 690 },
}

test(
	"スマホの横画面はスマホの小さい画面、小さいタブレットを含むタブレットの横画面は違う（#119 の PM判断 2026-10-24 15:45。短い辺で決める）",
	function()
		for _, phone in SUMAHO_PHONES do
			if not sumaho(device(), phone.width, phone.height) then
				error(
					`{phone.name}（{phone.width}x{phone.height}）をスマホの小さい画面とみなさなかった`
				)
			end
		end
		for _, tablet in SUMAHO_TABLETS do
			if sumaho(device(), tablet.width, tablet.height) then
				error(`{tablet.name}（{tablet.width}x{tablet.height}）をスマホの小さい画面とみなした`)
			end
		end
		-- 境目は SmallScreen 節の SumahoShortSide（短い辺が 480 未満）。幅が 1000 に満たないだけではスマホにしない
		local p = Config.SmallScreen
		expect(p.SumahoShortSide).toBe(480)
		expect(sumaho(device(), 999, p.SumahoShortSide - 1)).toBe(true)
		expect(sumaho(device(), 1400, p.SumahoShortSide - 1)).toBe(true)
		expect(sumaho(device(), 999, p.SumahoShortSide)).toBe(false)
		expect(sumaho(device(), p.SumahoShortSide, p.SumahoShortSide)).toBe(false)
		expect(sumaho(device(), p.SumahoShortSide - 1, 900)).toBe(true)
		-- ロビーなどを詰めて並べる小さい画面（isSmall。幅 1000 未満か高さ 480 未満）の判断は変えない
		expect(SmallScreen.isSmall(999, 480)).toBe(true)
		expect(SmallScreen.isSmall(900, 700)).toBe(true)
		expect(SmallScreen.isSmall(1000, 480)).toBe(false)
		-- 大きさが決まる前（0）はスマホとみなさない
		expect(sumaho(device(), 0, 0)).toBe(false)
		expect(sumaho(device(), 0, 390)).toBe(false)
	end
)

test(
	"スマホにゲームパッドをつないで遊んでも、操作ボタンを消しても、スマホの小さい画面のまま（最後の入力の種類を見ない）",
	function()
		for _, phone in SUMAHO_PHONES do
			local gamepad = device({ preferredInput = "Gamepad", lastInputKind = "Gamepad" })
			expect(TouchControls.isActive("Auto", gamepad)).toBe(false)
			expect(sumaho(gamepad, phone.width, phone.height)).toBe(true)
			-- PreferredInput の無い Roblox で、最後の入力がゲームパッド
			local old = device({ lastInputKind = "Gamepad" })
			old.preferredInput = nil
			expect(sumaho(old, phone.width, phone.height)).toBe(true)
			-- 窓口の SetTouchControls で操作ボタンを消しても
			expect(sumaho(device(), phone.width, phone.height, "Off")).toBe(true)
		end
		-- タッチとゲームパッドを行き来しても、どの寸法でも判断が替わらない（2段がちらつかない）
		local sizes = table.clone(SUMAHO_PHONES)
		for _, tablet in SUMAHO_TABLETS do
			table.insert(sizes, tablet)
		end
		for _, size in sizes do
			local touch = sumaho(device(), size.width, size.height)
			for _, kind in { "Gamepad", "Touch", "Gamepad", "Keyboard", "Touch" } do
				local preferred = if kind == "Gamepad" then "Gamepad" elseif kind == "Touch" then "Touch" else nil
				local d = device({ lastInputKind = kind })
				d.preferredInput = preferred
				if sumaho(d, size.width, size.height) ~= touch then
					error(
						`{size.name}（{size.width}x{size.height}）: 最後の入力が {kind} で判断が替わった`
					)
				end
			end
		end
	end
)

test(
	"代表の寸法で、iPhone の横画面は詳細の2段なし・固定札は省スペース版、タブレットと狭い PC は2段も固定札も今のまま（#119 の PM判断 2026-10-24 15:45 の確認条件）",
	function()
		local function sameRect(a: TouchLayout.Rect?, b: TouchLayout.Rect?): boolean
			if a == nil or b == nil then
				return a == b
			end
			return a.x == b.x and a.y == b.y and a.width == b.width and a.height == b.height
		end
		for _, phone in SUMAHO_PHONES do
			local label = `{phone.name}（{phone.width}x{phone.height}）`
			local judged = sumaho(device(), phone.width, phone.height)
			expect(judged).toBe(true)
			-- タッチの配置
			local layout = TouchLayout.compute(phone.width, phone.height, nil, judged)
			if layout.butaiShosai ~= nil then
				error(`{label}: 詳細の2段を置いた`)
			end
			if not layout.koteiFuda or not layout.koteiFudaCompact then
				error(`{label}: 固定札が省スペース版でない`)
			end
			-- ゲームパッドに切り替えて PC の配置になっても、詳細の2段を出さず、固定札は置けるなら省スペース版
			local gamepad =
				sumaho(device({ preferredInput = "Gamepad", lastInputKind = "Gamepad" }), phone.width, phone.height)
			expect(gamepad).toBe(true)
			for count = 0, 3 do
				expect(TouchLayout.pcButaiShosaiOf(phone.width, phone.height, count, gamepad)).toBe(nil)
				local kotei, _, compact = TouchLayout.pcKoteiFudaOf(phone.width, phone.height, count, nil, gamepad)
				if kotei and not compact then
					error(`{label} 枚{count}: PC の配置で通常の固定札にした`)
				end
			end
		end
		for _, tablet in SUMAHO_TABLETS do
			local label = `{tablet.name}（{tablet.width}x{tablet.height}）`
			local judged = sumaho(device(), tablet.width, tablet.height)
			expect(judged).toBe(false)
			local layout = TouchLayout.compute(tablet.width, tablet.height, nil, judged)
			local before = TouchLayout.compute(tablet.width, tablet.height)
			if layout.butaiShosai == nil then
				error(`{label}: 詳細の2段を置かなかった`)
			end
			if not layout.koteiFuda or layout.koteiFudaCompact then
				error(`{label}: 通常の固定札でない`)
			end
			expect(sameRect(layout.butaiShosai, before.butaiShosai)).toBe(true)
			expect(sameRect(layout.koteiFuda, before.koteiFuda)).toBe(true)
		end
		-- 狭い PC（キーボードのある端末）。判断はスマホでなく、詳細の2段と固定札は今までの PC の決まりのまま
		local pc = device({
			touchEnabled = false,
			keyboardEnabled = true,
			preferredInput = "KeyboardAndMouse",
			lastInputKind = "Keyboard",
		})
		for _, size in { { 800, 600 }, { 800, 700 }, { 900, 700 }, { 1024, 640 }, { 1280, 720 } } do
			local judged = sumaho(pc, size[1], size[2])
			expect(judged).toBe(false)
			for count = 0, 3 do
				local shosai, compact = TouchLayout.pcButaiShosaiOf(size[1], size[2], count, judged)
				local beforeShosai, beforeCompact = TouchLayout.pcButaiShosaiOf(size[1], size[2], count)
				expect(sameRect(shosai, beforeShosai)).toBe(true)
				expect(compact).toBe(beforeCompact)
				local kotei, _, koteiCompact = TouchLayout.pcKoteiFudaOf(size[1], size[2], count, nil, judged)
				local beforeKotei, _, beforeKoteiCompact = TouchLayout.pcKoteiFudaOf(size[1], size[2], count)
				expect(sameRect(kotei, beforeKotei)).toBe(true)
				expect(koteiCompact).toBe(beforeKoteiCompact)
			end
		end
		-- 800x600 は秘計を持ち込んでいなければ2段（省スペース）を出す（持ち込むと高さ 604 に満たないので、前から出さない）。
		-- 800x700 以上は秘計を3枚持ち込んでも出す
		expect(TouchLayout.pcButaiShosaiOf(800, 600, 0) ~= nil).toBe(true)
		for _, size in { { 800, 700 }, { 900, 700 }, { 1024, 640 }, { 1280, 720 } } do
			expect(TouchLayout.pcButaiShosaiOf(size[1], size[2], 3) ~= nil).toBe(true)
		end
	end
)

test("PC の狭い窓は、タッチの画面の PC でも、スマホの小さい画面とみなさない", function()
	local pc = device({
		touchEnabled = false,
		keyboardEnabled = true,
		preferredInput = "KeyboardAndMouse",
		lastInputKind = "Keyboard",
	})
	local touchPc = device({ keyboardEnabled = true })
	for _, size in { { 800, 600 }, { 800, 450 }, { 667, 317 }, { 1280, 400 }, { 900, 700 } } do
		expect(SmallScreen.isSmall(size[1], size[2])).toBe(true)
		expect(sumaho(pc, size[1], size[2])).toBe(false)
		expect(sumaho(pc, size[1], size[2], "Off")).toBe(false)
		expect(sumaho(touchPc, size[1], size[2])).toBe(false)
		expect(sumaho(device({ keyboardEnabled = true, preferredInput = "Gamepad" }), size[1], size[2])).toBe(false)
	end
end)

test(
	"Studio では、SetTouchControls の On の間だけ端末で決め、SetSumaho の On・Off は端末と大きさを問わない",
	function()
		-- 開発者の Studio は TouchEnabled が true、KeyboardEnabled が false と報告する
		local studio = device({ studio = true })
		expect(sumaho(studio, 750, 311)).toBe(false)
		expect(sumaho(studio, 750, 311, "Off")).toBe(false)
		-- デバイスエミュレーターでスマホを選び、SetTouchControls で On にしたとき
		expect(sumaho(studio, 750, 311, "On")).toBe(true)
		expect(sumaho(studio, 1024, 710, "On")).toBe(false)
		expect(sumaho(studio, 1179, 819, "On")).toBe(false)
		-- 窓口の SetSumaho（Player の Attribute の Sumaho）
		expect(sumaho(studio, 1179, 819, "Auto", "On")).toBe(true)
		expect(sumaho(device(), 750, 311, "Auto", "Off")).toBe(false)
		expect(sumaho(device(), 750, 311, "Auto", "Auto")).toBe(true)
		expect(sumaho(device(), 750, 311, "Auto", "on")).toBe(true)
		expect(sumaho(device(), 1024, 710, "Auto", "on")).toBe(false)
		expect(SmallScreen.SUMAHO_ATTRIBUTE).toBe("Sumaho")
	end
)
