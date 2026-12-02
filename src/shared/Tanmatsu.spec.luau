--!strict
local Config = require("./Config")
local Tanmatsu = require("./Tanmatsu")
local TouchControls = require("./TouchControls")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("クライアントから届いた端末の種類は Touch と Pc だけを受け取る", function()
	expect(Tanmatsu.parse("Touch")).toBe("Touch")
	expect(Tanmatsu.parse("Pc")).toBe("Pc")
	for _, value in { "touch", "Auto", "", 1, true, {} } :: { any } do
		expect(Tanmatsu.parse(value)).toBe(nil)
	end
	expect(Tanmatsu.parse(nil)).toBe(nil)
	expect(Tanmatsu.kindOf(true)).toBe("Touch")
	expect(Tanmatsu.kindOf(false)).toBe("Pc")
end)

test("窓口の扱いは touch・pc・auto（大文字と小文字は問わない）", function()
	expect(Tanmatsu.parseAtsukai("touch")).toBe("Touch")
	expect(Tanmatsu.parseAtsukai("PC")).toBe("Pc")
	expect(Tanmatsu.parseAtsukai("Auto")).toBe("Auto")
	expect(Tanmatsu.parseAtsukai("on")).toBe(nil)
	expect(Tanmatsu.parseAtsukai(nil)).toBe(nil)
	expect(Tanmatsu.parseAtsukai(1)).toBe(nil)
end)

test(
	"1 人の端末の種類は、窓口の扱いが先で、無ければ知らせ、知らせも無ければ PC",
	function()
		expect(Tanmatsu.kimeru(nil, nil)).toBe("Pc")
		expect(Tanmatsu.kimeru("Touch", nil)).toBe("Touch")
		expect(Tanmatsu.kimeru("Touch", "Auto")).toBe("Touch")
		expect(Tanmatsu.kimeru("Pc", "Auto")).toBe("Pc")
		expect(Tanmatsu.kimeru("Touch", "Pc")).toBe("Pc")
		expect(Tanmatsu.kimeru("Pc", "Touch")).toBe("Touch")
		expect(Tanmatsu.kimeru(nil, "Touch")).toBe("Touch")
	end
)

test("混ざった組は、1 人でもタッチの端末がいればタッチあり。抜ければ無し", function()
	expect(Tanmatsu.touchAri({})).toBe(false)
	expect(Tanmatsu.touchAri({ "Pc" })).toBe(false)
	expect(Tanmatsu.touchAri({ "Touch" })).toBe(true)
	expect(Tanmatsu.touchAri({ "Pc", "Pc", "Touch", "Pc" })).toBe(true)
	expect(Tanmatsu.touchAri({ "Pc", "Pc", "Pc" })).toBe(false)
end)

-- 端末と入力の 4 つの問い（#222 の PM判断 2026-12-02）。端末（Pc・スマホ・タブレット）× 入力（Keyboard・Gamepad・Touch）×
-- 画面（大・小）の組み合わせを、Roblox が報告する端末の様子と安全な範囲の大きさに直して、4 つの関数へ渡す

type Tanmatsu3 = "Pc" | "Sumaho" | "Tablet"
type Gamen = "Dai" | "Sho"

-- 画面の大きさ（安全な範囲）。大は PC の窓・タブレット、小はスマホの横画面・狭い PC の窓
local GAMEN: { [Gamen]: { number } } = {
	Dai = { 1280, 742 },
	Sho = { 667, 317 },
}

-- 組み合わせを、端末の入力の様子（TouchControls.Device）にする。
-- - Pc はキーボードがあってタッチの無い端末。Touch で遊ぶ Pc はタッチの画面の PC（キーボードがあり、画面の分類は Medium）
-- - スマホ・タブレットはタッチがあってキーボードの無い端末。Keyboard で遊ぶ間は、後からキーボードをつないだ端末
--   （KeyboardEnabled が true になり、この遊びの間にキーボードの無いタッチの端末だった記録が残る）
-- - 入力は UserInputService.PreferredInput と最後の入力の種類の両方に出る
local function deviceOf(tanmatsu: Tanmatsu3, nyuryoku: TouchControls.InputKind): TouchControls.Device
	local touchTanmatsu = tanmatsu ~= "Pc"
	return {
		studio = false,
		touchEnabled = touchTanmatsu or nyuryoku == "Touch",
		keyboardEnabled = not touchTanmatsu or nyuryoku == "Keyboard",
		preferredInput = if nyuryoku == "Touch"
			then "Touch"
			elseif nyuryoku == "Gamepad" then "Gamepad"
			else "KeyboardAndMouse",
		lastInputKind = nyuryoku,
		displaySize = if touchTanmatsu then "Small" else "Medium",
		touchDeviceDatta = touchTanmatsu,
	}
end

-- 答えの表。端末・入力・画面 → 重い端末か・タッチで操作しているか・画面が小さいか・今の入力の種類
local HYO: { { any } } = {
	{ "Pc", "Keyboard", "Dai", false, false, false, "Keyboard" },
	{ "Pc", "Keyboard", "Sho", false, false, true, "Keyboard" },
	{ "Pc", "Gamepad", "Dai", false, false, false, "Gamepad" },
	{ "Pc", "Gamepad", "Sho", false, false, true, "Gamepad" },
	{ "Pc", "Touch", "Dai", false, true, false, "Touch" },
	{ "Pc", "Touch", "Sho", false, true, true, "Touch" },
	{ "Sumaho", "Keyboard", "Dai", true, false, false, "Keyboard" },
	{ "Sumaho", "Keyboard", "Sho", true, false, true, "Keyboard" },
	{ "Sumaho", "Gamepad", "Dai", true, false, false, "Gamepad" },
	{ "Sumaho", "Gamepad", "Sho", true, false, true, "Gamepad" },
	{ "Sumaho", "Touch", "Dai", true, true, false, "Touch" },
	{ "Sumaho", "Touch", "Sho", true, true, true, "Touch" },
	{ "Tablet", "Keyboard", "Dai", true, false, false, "Keyboard" },
	{ "Tablet", "Keyboard", "Sho", true, false, true, "Keyboard" },
	{ "Tablet", "Gamepad", "Dai", true, false, false, "Gamepad" },
	{ "Tablet", "Gamepad", "Sho", true, false, true, "Gamepad" },
	{ "Tablet", "Touch", "Dai", true, true, false, "Touch" },
	{ "Tablet", "Touch", "Sho", true, true, true, "Touch" },
}

test("端末 × 入力 × 画面の組み合わせごとの、4 つの問いの答え", function()
	expect(#HYO).toBe(3 * 3 * 2)
	for _, gyo in HYO do
		local tanmatsu, nyuryoku, gamen = gyo[1] :: Tanmatsu3, gyo[2] :: TouchControls.InputKind, gyo[3] :: Gamen
		local device = deviceOf(tanmatsu, nyuryoku)
		local size = GAMEN[gamen]
		local kotae = {
			Tanmatsu.omoiOf("Auto", device),
			Tanmatsu.touchSosaOf("Auto", device),
			Tanmatsu.chiisaiOf(size[1], size[2]),
			Tanmatsu.nyuryokuOf(nil, device.lastInputKind) :: any,
		}
		for i, namae in
			{ "重い端末か", "タッチで操作しているか", "画面が小さいか", "今の入力の種類" }
		do
			if kotae[i] ~= gyo[3 + i] then
				error(
					`{tanmatsu} × {nyuryoku} × {gamen} の{namae}が {tostring(kotae[i])}（表は {tostring(
						gyo[3 + i]
					)}）`
				)
			end
		end
	end
end)

test("4 つの問いは、ほかの軸で答えが替わらない", function()
	for _, tanmatsu in { "Pc", "Sumaho", "Tablet" } :: { Tanmatsu3 } do
		for _, nyuryoku in { "Keyboard", "Gamepad", "Touch" } :: { TouchControls.InputKind } do
			local device = deviceOf(tanmatsu, nyuryoku)
			-- 重い端末かは端末だけ（入力を替えても同じ。ゲームパッドやキーボードをつないだスマホ・タブレットも重い端末）
			expect(Tanmatsu.omoiOf("Auto", device)).toBe(tanmatsu ~= "Pc")
			-- タッチで操作しているか・今の入力の種類は入力だけ（端末を替えても同じ）
			expect(Tanmatsu.touchSosaOf("Auto", device)).toBe(nyuryoku == "Touch")
			expect(Tanmatsu.nyuryokuOf(nil, device.lastInputKind)).toBe(nyuryoku)
		end
	end
	-- 画面が小さいかは大きさだけ（関数が端末も入力も受け取らない）。境目は Config の SmallScreen 節の Width x Height
	local p = Config.SmallScreen
	expect(Tanmatsu.chiisaiOf(p.Width, p.Height)).toBe(false)
	expect(Tanmatsu.chiisaiOf(p.Width - 1, p.Height)).toBe(true)
	expect(Tanmatsu.chiisaiOf(p.Width, p.Height - 1)).toBe(true)
	-- 大きさが決まる前は大きい画面
	expect(Tanmatsu.chiisaiOf(0, 0)).toBe(false)
end)

test(
	"PC の普通の窓は大きい画面のまま。幅 1000 か高さ 480 に満たない窓は小さい画面",
	function()
		for _, size in { { 1179, 819 }, { 1468, 686 }, { 1280, 542 }, { 1920, 1022 } } do
			expect(Tanmatsu.chiisaiOf(size[1], size[2])).toBe(false)
		end
		for _, size in { { 828, 653 }, { 999, 819 }, { 1468, 479 } } do
			expect(Tanmatsu.chiisaiOf(size[1], size[2])).toBe(true)
		end
	end
)

test(
	"重い端末かは、サーバーへ知らせる端末の種類（下忍の個体の上限 0.7 倍）と同じ答え",
	function()
		for _, tanmatsu in { "Pc", "Sumaho", "Tablet" } :: { Tanmatsu3 } do
			for _, nyuryoku in { "Keyboard", "Gamepad", "Touch" } :: { TouchControls.InputKind } do
				local omoi = Tanmatsu.omoiOf("Auto", deviceOf(tanmatsu, nyuryoku))
				local kind = Tanmatsu.kindOf(omoi)
				expect(kind).toBe(if tanmatsu == "Pc" then "Pc" else "Touch")
				-- サーバーは知らせをそのまま使い（窓口の扱いが無ければ）、1 人の組ならその人の種類で決まる
				expect(Tanmatsu.touchAri({ Tanmatsu.kimeru(kind, nil) })).toBe(omoi)
			end
		end
	end
)

test("窓口の SetTouchControls は、タッチで操作しているかと重い端末かに効く", function()
	local pc = deviceOf("Pc", "Keyboard")
	local sumaho = deviceOf("Sumaho", "Touch")
	-- on は端末を問わずタッチで操作していて、重い端末
	expect(Tanmatsu.touchSosaOf("On", pc)).toBe(true)
	expect(Tanmatsu.omoiOf("On", pc)).toBe(true)
	-- off はタッチで操作していないが、端末は重いまま（入力の上書きで間引きを外さない）
	expect(Tanmatsu.touchSosaOf("Off", sumaho)).toBe(false)
	expect(Tanmatsu.omoiOf("Off", sumaho)).toBe(true)
	-- 今の入力の種類には効かない（SetInputKind で決める）
	expect(Tanmatsu.nyuryokuOf(nil, pc.lastInputKind)).toBe("Keyboard")
end)

test("Studio のテストプレイは、窓口の上書きが無ければ PC の答え", function()
	-- 開発者の Studio は、タッチがあってキーボードの無い端末と報告することがある
	local studio: TouchControls.Device = {
		studio = true,
		touchEnabled = true,
		keyboardEnabled = false,
		preferredInput = "Touch",
		lastInputKind = "Touch",
		displaySize = "Small",
	}
	expect(Tanmatsu.omoiOf("Auto", studio)).toBe(false)
	expect(Tanmatsu.touchSosaOf("Auto", studio)).toBe(false)
	expect(Tanmatsu.omoiOf("On", studio)).toBe(true)
	expect(Tanmatsu.touchSosaOf("On", studio)).toBe(true)
	-- 窓口の SetDeviceGiji の模擬の間は、模擬の端末で答える
	local giji = TouchControls.withGiji(studio, "Touch,Tap")
	expect(Tanmatsu.omoiOf("Auto", giji)).toBe(true)
	expect(Tanmatsu.touchSosaOf("Auto", giji)).toBe(true)
	-- キーボードをつないだタブレットの模擬（一度キーボードの無いタッチの端末だった）は、タッチで操作していないが重い端末
	local tablet = TouchControls.withGiji(studio, "Touch,Keyboard")
	tablet.touchDeviceDatta = true
	expect(Tanmatsu.omoiOf("Auto", tablet)).toBe(true)
	expect(Tanmatsu.touchSosaOf("Auto", tablet)).toBe(false)
end)

test("今の入力の種類は、窓口の SetInputKind が先で、無ければ最後に使った入力", function()
	expect(Tanmatsu.nyuryokuOf(nil, "Keyboard")).toBe("Keyboard")
	expect(Tanmatsu.nyuryokuOf(nil, "Touch")).toBe("Touch")
	expect(Tanmatsu.nyuryokuOf("Gamepad", "Touch")).toBe("Gamepad")
	expect(Tanmatsu.nyuryokuOf("Touch", "Keyboard")).toBe("Touch")
	expect(Tanmatsu.nyuryokuOf("Keyboard", "Gamepad")).toBe("Keyboard")
	-- 3 つの種類のほかの値は無いものとする
	for _, value in { "auto", "touch", "", 1, true, {} } :: { any } do
		expect(Tanmatsu.nyuryokuOf(value, "Gamepad")).toBe("Gamepad")
	end
end)

test("入室してすぐの入力の種類。スマホは最初のタッチの前から Touch", function()
	-- 入力の記録が無い間は、タッチがあってキーボードの無い端末なら Touch（キーの表記を出さない）
	expect(Tanmatsu.shokiNyuryokuOf(false, nil, true, false)).toBe("Touch")
	-- PC と、キーボードをつないだタッチの端末は Keyboard
	expect(Tanmatsu.shokiNyuryokuOf(false, nil, false, true)).toBe("Keyboard")
	expect(Tanmatsu.shokiNyuryokuOf(false, nil, true, true)).toBe("Keyboard")
	-- 入力の記録があればその種類
	expect(Tanmatsu.shokiNyuryokuOf(false, "Keyboard", true, false)).toBe("Keyboard")
	expect(Tanmatsu.shokiNyuryokuOf(false, "Touch", true, true)).toBe("Touch")
	-- ゲームパッドをつないでいれば Gamepad（スマホでも）
	expect(Tanmatsu.shokiNyuryokuOf(true, nil, true, false)).toBe("Gamepad")
	expect(Tanmatsu.shokiNyuryokuOf(true, "Touch", true, false)).toBe("Gamepad")
end)
