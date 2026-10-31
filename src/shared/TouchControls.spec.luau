--!strict
local RemoteSchema = require("./RemoteSchema")
local SmallScreen = require("./SmallScreen")
local TouchControls = require("./TouchControls")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 端末の入力の様子。省いた項目は、Studio でない PC（キーボードとマウス）の値
local function device(overrides: { [string]: any }?): TouchControls.Device
	local result: { [string]: any } = {
		studio = false,
		touchEnabled = false,
		keyboardEnabled = true,
		preferredInput = "KeyboardAndMouse",
		lastInputKind = "Keyboard",
	}
	for key, value in overrides or {} do
		result[key] = value
	end
	return result :: any
end

-- PreferredInput が使えない端末（表に nil を書いても項目は消えないので、作ってから消す）
local function withoutPreferredInput(lastInputKind: TouchControls.InputKind): TouchControls.Device
	local result = device({ lastInputKind = lastInputKind })
	result.preferredInput = nil
	return result
end

local PHONE =
	device({ touchEnabled = true, keyboardEnabled = false, preferredInput = "Touch", lastInputKind = "Touch" })

test("Attribute の値は On と Off のほかは Auto とみなす", function()
	expect(TouchControls.modeOf("On")).toBe("On")
	expect(TouchControls.modeOf("Off")).toBe("Off")
	expect(TouchControls.modeOf("Auto")).toBe("Auto")
	expect(TouchControls.modeOf(nil)).toBe("Auto")
	expect(TouchControls.modeOf("on")).toBe("Auto")
	expect(TouchControls.modeOf(true)).toBe("Auto")
end)

test("窓口の on・off・auto は大文字と小文字を問わず読み、ほかの値は読まない", function()
	expect(TouchControls.parseMode("on")).toBe("On")
	expect(TouchControls.parseMode("OFF")).toBe("Off")
	expect(TouchControls.parseMode("Auto")).toBe("Auto")
	expect(TouchControls.parseMode("yes")).toBe(nil)
	expect(TouchControls.parseMode(1)).toBe(nil)
	expect(TouchControls.parseMode(nil)).toBe(nil)
end)

test("PreferredInput が使えるときは、Touch のときだけタッチで遊んでいるとみなす", function()
	expect(TouchControls.prefersTouch(PHONE)).toBe(true)
	-- スマホにゲームパッドをつないで使ったら出さない
	expect(TouchControls.prefersTouch(device({ touchEnabled = true, preferredInput = "Gamepad" }))).toBe(false)
	-- タッチの画面のある PC でも、キーボードとマウスを使っている間は出さない
	expect(TouchControls.prefersTouch(device({ touchEnabled = true, lastInputKind = "Touch" }))).toBe(false)
	expect(TouchControls.prefersTouch(device({ touchEnabled = true, preferredInput = "Touch" }))).toBe(true)
end)

test("PreferredInput が使えないときは、最後に使った入力の種類で決める", function()
	expect(TouchControls.prefersTouch(withoutPreferredInput("Touch"))).toBe(true)
	expect(TouchControls.prefersTouch(withoutPreferredInput("Gamepad"))).toBe(false)
	expect(TouchControls.prefersTouch(withoutPreferredInput("Keyboard"))).toBe(false)
end)

test(
	"Studio では、クリックがタッチとして届いても、キーボードが無いと報告されてもタッチとみなさない",
	function()
		local clickAsTouch =
			device({ studio = true, touchEnabled = true, preferredInput = "Touch", lastInputKind = "Touch" })
		expect(TouchControls.prefersTouch(clickAsTouch)).toBe(false)
		local noKeyboard = device({
			studio = true,
			touchEnabled = true,
			keyboardEnabled = false,
			preferredInput = "Touch",
			lastInputKind = "Touch",
		})
		expect(TouchControls.prefersTouch(noKeyboard)).toBe(false)
		expect(TouchControls.isActive("Auto", noKeyboard)).toBe(false)
		expect(TouchControls.isActive("On", noKeyboard)).toBe(true)
	end
)

test(
	"タッチの端末は、タッチがあってキーボードの無い端末で、PreferredInput と最後の入力の種類を見ない（#119 の PM判断 2026-10-24 13:41）",
	function()
		expect(TouchControls.isTouchDevice("Auto", PHONE)).toBe(true)
		-- スマホにゲームパッドをつないで使っている
		local gamepad = device({
			touchEnabled = true,
			keyboardEnabled = false,
			preferredInput = "Gamepad",
			lastInputKind = "Gamepad",
		})
		expect(TouchControls.isTouchDevice("Auto", gamepad)).toBe(true)
		expect(TouchControls.isTouchDevice("Off", gamepad)).toBe(true)
		-- PC と、タッチの画面のある PC（タッチで遊んでいても）
		expect(TouchControls.isTouchDevice("Auto", device())).toBe(false)
		expect(TouchControls.isTouchDevice("Auto", device({ touchEnabled = true, preferredInput = "Touch" }))).toBe(
			false
		)
		-- Studio は On のときだけ
		local studio = device({ studio = true, touchEnabled = true, keyboardEnabled = false })
		expect(TouchControls.isTouchDevice("Auto", studio)).toBe(false)
		expect(TouchControls.isTouchDevice("Off", studio)).toBe(false)
		expect(TouchControls.isTouchDevice("On", studio)).toBe(true)
		expect(TouchControls.isTouchDevice("On", device())).toBe(true)
	end
)

-- キーボードの無い iPad（10.9 インチなど、短い辺が 480 以上）
local TABLET =
	device({ touchEnabled = true, keyboardEnabled = false, preferredInput = "Touch", lastInputKind = "Touch" })

test(
	"タブレットの判断では、キーボードを後からつないでも、初めからキーボードのある Small の画面もタッチの端末（#119 の PM判断 2026-10-31 17:45）",
	function()
		expect(TouchControls.tabletKonkyoOf("Auto", TABLET)).toBe("NoKeyboard")
		-- 後からキーボードをつないだ（この遊びの間にキーボードの無いタッチの端末だった）。画面の分類は問わない
		local datta = TouchControls.dattaOf(false, TABLET)
		expect(datta).toBe(true)
		for _, size in { "Small", "Medium", "Large" } do
			local tsunaida = device({ touchEnabled = true, displaySize = size, touchDeviceDatta = datta })
			expect(TouchControls.tabletKonkyoOf("Auto", tsunaida)).toBe("Datta")
			-- スマホの小さい画面の判断（isTouchDevice）は今までどおりキーボードで外れる
			expect(TouchControls.isTouchDevice("Auto", tsunaida)).toBe(false)
		end
		-- 初めからキーボードのあるタブレット（Roblox が画面の物理的な大きさを Small と分類した）
		expect(TouchControls.tabletKonkyoOf("Auto", device({ touchEnabled = true, displaySize = "Small" }))).toBe(
			"Small"
		)
		-- タッチの画面の PC（Medium・Large か、分類の無い Roblox）は含めない。タッチで遊んでいても同じ
		for _, size in { "Medium", "Large", "Nashi" } do
			for _, preferredInput in { "KeyboardAndMouse", "Touch", "Gamepad" } do
				local pc = device({
					touchEnabled = true,
					displaySize = if size == "Nashi" then nil else size,
					preferredInput = preferredInput,
				})
				expect(TouchControls.tabletKonkyoOf("Auto", pc)).toBe(nil)
				expect(TouchControls.isTabletDevice("Auto", pc)).toBe(false)
			end
		end
		-- タッチの無い Small の画面（PC の小さい窓など）は含めない
		expect(TouchControls.tabletKonkyoOf("Auto", device({ displaySize = "Small" }))).toBe(nil)
		expect(TouchControls.tabletKonkyoOf("Auto", device({ displaySize = "Small", touchDeviceDatta = true }))).toBe(
			nil
		)
	end
)

test(
	"タブレットの判断の根拠は、PreferredInput・最後の入力の種類・ゲームパッドで替わらない",
	function()
		for _, preferredInput in { "Touch", "KeyboardAndMouse", "Gamepad" } do
			for _, lastInputKind in { "Touch", "Keyboard", "Gamepad" } :: { TouchControls.InputKind } do
				local tablet = device({
					touchEnabled = true,
					keyboardEnabled = false,
					preferredInput = preferredInput,
					lastInputKind = lastInputKind,
				})
				expect(TouchControls.tabletKonkyoOf("Auto", tablet)).toBe("NoKeyboard")
				local tsunaida = device({
					touchEnabled = true,
					preferredInput = preferredInput,
					lastInputKind = lastInputKind,
					displaySize = "Medium",
					touchDeviceDatta = true,
				})
				expect(TouchControls.tabletKonkyoOf("Auto", tsunaida)).toBe("Datta")
				expect(TouchControls.tabletKonkyoOf("Off", tsunaida)).toBe("Datta")
			end
		end
	end
)

test("Studio のテストプレイは、タブレットの判断でも On のときだけタッチの端末", function()
	local studio = device({
		studio = true,
		touchEnabled = true,
		keyboardEnabled = false,
		displaySize = "Small",
		touchDeviceDatta = true,
	})
	expect(TouchControls.tabletKonkyoOf("Auto", studio)).toBe(nil)
	expect(TouchControls.tabletKonkyoOf("Off", studio)).toBe(nil)
	expect(TouchControls.tabletKonkyoOf("On", studio)).toBe("On")
	expect(TouchControls.tabletKonkyoOf("On", device())).toBe("On")
	-- Studio はこの遊びの間の記録にも数えない
	expect(TouchControls.dattaOf(false, studio)).toBe(false)
end)

test(
	"キーボードの無いタッチの端末だった記録は、一度付けばキーボードやマウスの端末でも消えない",
	function()
		expect(TouchControls.dattaOf(false, device())).toBe(false)
		expect(TouchControls.dattaOf(false, device({ touchEnabled = true }))).toBe(false)
		expect(TouchControls.dattaOf(false, PHONE)).toBe(true)
		expect(TouchControls.dattaOf(true, device())).toBe(true)
		expect(TouchControls.dattaOf(true, device({ touchEnabled = true }))).toBe(true)
	end
)

test(
	"タブレットの判断を SmallScreen に渡すと、キーボードをつないだタブレットだけがタブレットのまま",
	function()
		local function hantei(width: number, height: number, d: TouchControls.Device): (boolean, boolean)
			local sumaho = SmallScreen.isSumaho(width, height, TouchControls.isTouchDevice("Auto", d))
			return sumaho, SmallScreen.isTablet(width, height, TouchControls.isTabletDevice("Auto", d), nil, sumaho)
		end
		local tsunaida = device({ touchEnabled = true, displaySize = "Medium", touchDeviceDatta = true })
		local small = device({ touchEnabled = true, displaySize = "Small" })
		for _, size in { { 1180, 820 }, { 820, 1180 }, { 1024, 768 }, { 744, 1133 } } do
			local sumaho, tablet = hantei(size[1], size[2], TABLET)
			expect(sumaho).toBe(false)
			expect(tablet).toBe(true)
			sumaho, tablet = hantei(size[1], size[2], tsunaida)
			expect(sumaho).toBe(false)
			expect(tablet).toBe(true)
			sumaho, tablet = hantei(size[1], size[2], small)
			expect(sumaho).toBe(false)
			expect(tablet).toBe(true)
		end
		-- スマホは今までどおり（キーボードが無ければスマホの小さい画面、つないだら今までどおりどちらでもない）
		local sumaho, tablet = hantei(844, 390, PHONE)
		expect(sumaho).toBe(true)
		expect(tablet).toBe(false)
		for _, phone in
			{
				device({ touchEnabled = true, displaySize = "Small" }),
				device({ touchEnabled = true, displaySize = "Small", touchDeviceDatta = true }),
			}
		do
			sumaho, tablet = hantei(844, 390, phone)
			expect(sumaho).toBe(false)
			expect(tablet).toBe(false)
		end
		-- PC とタッチの画面の PC は今までどおり
		for _, pc in { device(), device({ touchEnabled = true, displaySize = "Medium", preferredInput = "Touch" }) } do
			sumaho, tablet = hantei(1920, 1080, pc)
			expect(sumaho).toBe(false)
			expect(tablet).toBe(false)
		end
	end
)

test(
	"窓口の SetDeviceGiji の語は大文字と小文字を問わず決まった順の値にし、分からない語を返す",
	function()
		expect(TouchControls.parseGiji({ "small", "KEYBOARD", "touch" })).toBe("Touch,Keyboard,Small")
		expect(TouchControls.parseGiji({ "Tap", "touch" })).toBe("Touch,Tap")
		expect(TouchControls.parseGiji({ "small", "Small" })).toBe("Small")
		expect(select(2, TouchControls.parseGiji({ "off" }))).toBe(nil)
		expect(TouchControls.parseGiji({ "OFF" })).toBe(nil)
		expect(select(2, TouchControls.parseGiji({}))).toBe("")
		expect(select(2, TouchControls.parseGiji({ "touch", "mouse" }))).toBe("mouse")
		expect(select(2, TouchControls.parseGiji({ "touch", "off" }))).toBe("off")
		expect(select(2, TouchControls.parseGiji({ "small", "large" }))).toBe("large")
		expect(select(2, TouchControls.parseGiji({ "touch", 1 }))).toBe("1")
	end
)

test("模擬の値で端末の入力の様子を替え、模擬の間は Studio として扱わない", function()
	local studio = device({ studio = true, touchEnabled = true, keyboardEnabled = false, touchDeviceDatta = true })
	expect(TouchControls.withGiji(studio, nil)).toBe(studio)
	expect(TouchControls.withGiji(studio, "")).toBe(studio)
	local tsunaida = TouchControls.withGiji(studio, "Touch,Keyboard,Small")
	expect(tsunaida.studio).toBe(false)
	expect(tsunaida.touchEnabled).toBe(true)
	expect(tsunaida.keyboardEnabled).toBe(true)
	expect(tsunaida.displaySize).toBe("Small")
	expect(tsunaida.preferredInput).toBe("KeyboardAndMouse")
	expect(tsunaida.lastInputKind).toBe("Keyboard")
	expect(tsunaida.touchDeviceDatta).toBe(true)
	expect(TouchControls.prefersTouch(tsunaida)).toBe(false)
	local tap = TouchControls.withGiji(device(), "Touch,Tap")
	expect(tap.keyboardEnabled).toBe(false)
	expect(tap.displaySize).toBe(nil)
	expect(tap.preferredInput).toBe("Touch")
	expect(TouchControls.prefersTouch(tap)).toBe(true)
	expect(TouchControls.tabletKonkyoOf("Auto", tap)).toBe("NoKeyboard")
	-- 模擬を外した Studio の窓は、模擬の間の記録があってもタブレットにしない
	expect(TouchControls.tabletKonkyoOf("Auto", studio)).toBe(nil)
end)

test("On は端末を問わずタッチの操作を使い、Off は使わない", function()
	expect(TouchControls.isActive("On", device())).toBe(true)
	expect(TouchControls.isActive("Off", PHONE)).toBe(false)
	expect(TouchControls.isActive("Auto", PHONE)).toBe(true)
	expect(TouchControls.isActive("Auto", device())).toBe(false)
end)

test(
	"ボタンを出すのは、タッチの操作を使う人のうち戦闘のフェーズの出撃メンバーだけ",
	function()
		expect(TouchControls.isShown("Auto", PHONE, "Battle", false, false)).toBe(true)
		for _, phase in { "Lobby", "EventScene", "Result" } :: { RemoteSchema.Phase } do
			expect(TouchControls.isShown("Auto", PHONE, phase, false, false)).toBe(false)
			expect(TouchControls.isShown("On", device(), phase, false, false)).toBe(false)
		end
		expect(TouchControls.isShown("Auto", PHONE, nil, false, false)).toBe(false)
		-- 待機中の人と、イベントシーンの再生中には出さない
		expect(TouchControls.isShown("Auto", PHONE, "Battle", true, false)).toBe(false)
		expect(TouchControls.isShown("Auto", PHONE, "Battle", false, true)).toBe(false)
		-- PC では出さず、On にすれば出す
		expect(TouchControls.isShown("Auto", device(), "Battle", false, false)).toBe(false)
		expect(TouchControls.isShown("On", device(), "Battle", false, false)).toBe(true)
	end
)

test(
	"タッチの操作ボタンと秘計の枚は、PC の秘計の枚と同じ HUD の意匠（墨の地と薄い金属の縁、使用済みの斜めの線）で作る",
	function()
		-- 古い意匠（灰色の地・金の縁・角の丸み 10）に戻さない（#182 の PM判断 10/21 09:50。HUD の監査の 14）
		local source = testkit.readFile("src/client/Controllers/TouchControlsController.luau") :: string
		expect(source ~= nil).toBe(true)
		for _, word in
			{
				"HudIsho.fuchi(IDLE_STROKE, HudIsho.Mai.Fuchi)",
				"BackgroundColor3 = HudIsho.Color.Sumi",
				"UDim.new(0, HudIsho.Mai.Kado)",
				'Name = "UsedSen"',
				"HudIsho.rinkaku(name, 1.5)",
			}
		do
			if not string.find(source, word, 1, true) then
				error(`TouchControlsController.luau に「{word}」が無い`)
			end
		end
		for _, word in { "Ui.Color.Panel", "Ui.Color.Accent", "Ui.Color.Selected" } do
			if string.find(source, word, 1, true) then
				error(`TouchControlsController.luau に「{word}」がある`)
			end
		end
		-- PC の秘計の枚も同じ地と縁の透明度と角の丸みを使う
		local hud = testkit.readFile("src/client/Controllers/HUDController.luau") :: string
		expect(hud ~= nil).toBe(true)
		for _, word in { "HudIsho.Mai.ChiTsukaenai", "HudIsho.Mai.FuchiTsukaenai", "UDim.new(0, HudIsho.Mai.Kado)" } do
			if not string.find(hud, word, 1, true) then
				error(`HUDController.luau に「{word}」が無い`)
			end
		end
	end
)
