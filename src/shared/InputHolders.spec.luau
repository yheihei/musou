--!strict
local InputHolders = require("./InputHolders")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local LEFT_SHIFT = InputHolders.of("Key", "Keyboard", "LeftShift")
local RIGHT_SHIFT = InputHolders.of("Key", "Keyboard", "RightShift")
local PAD1_L1 = InputHolders.of("Key", "Gamepad1", "ButtonL1")
local PAD2_L1 = InputHolders.of("Key", "Gamepad2", "ButtonL1")
-- Studio の模擬入力は、ゲームパッドのボタンもキーボードの種類で届く
local MOGI_L1 = InputHolders.of("Key", "Keyboard", "ButtonL1")
local MOUSE = InputHolders.of("Key", "MouseButton1", "Unknown")
local Z = InputHolders.of("Key", "Keyboard", "Z")
local TOUCH = InputHolders.of("Touch")
-- 割り当てを外したときなどに ContextActionService が渡す、どのキーでもない入力
local NANIMO = InputHolders.of("Key", "None", "Unknown")

test(
	"入力の名前は、キーとゲームパッドが入力の種類とキーの組、タッチの操作ボタンが1つ",
	function()
		expect(InputHolders.nameOf(LEFT_SHIFT)).toBe("Keyboard.LeftShift")
		expect(InputHolders.nameOf(PAD1_L1)).toBe("Gamepad1.ButtonL1")
		expect(InputHolders.nameOf(MOUSE)).toBe("MouseButton1.Unknown")
		expect(InputHolders.nameOf(TOUCH)).toBe("Touch")
		-- タッチの操作ボタンは、種類とキーを渡しても1つにまとめる
		expect(InputHolders.nameOf(InputHolders.of("Touch", "Touch", "Unknown"))).toBe("Touch")
		expect(InputHolders.nameOf(InputHolders.of("Key"))).toBe("Key")
		-- 2台のゲームパッドの L1 と、キーボードの種類で届く模擬入力の L1 は別の入力
		local names = {
			InputHolders.nameOf(PAD1_L1),
			InputHolders.nameOf(PAD2_L1),
			InputHolders.nameOf(MOGI_L1),
		}
		expect(names[1] ~= names[2] and names[1] ~= names[3] and names[2] ~= names[3]).toBe(true)
	end
)

test("押し始めだけを知らせ、押している間にほかの入力を押しても知らせない", function()
	local holders = InputHolders.new()
	expect(InputHolders.isHeld(holders)).toBe(false)
	expect(InputHolders.press(holders, LEFT_SHIFT)).toBe(true)
	expect(InputHolders.press(holders, RIGHT_SHIFT)).toBe(false)
	expect(InputHolders.press(holders, PAD1_L1)).toBe(false)
	expect(InputHolders.count(holders)).toBe(3)
	expect(InputHolders.namesOf(holders)).toEqual({ "Gamepad1.ButtonL1", "Keyboard.LeftShift", "Keyboard.RightShift" })
end)

test("PC の2キー: 片方を離しても続き、もう片方も離したときに離し終わる", function()
	local holders = InputHolders.new()
	InputHolders.press(holders, LEFT_SHIFT)
	InputHolders.press(holders, RIGHT_SHIFT)
	expect(InputHolders.release(holders, LEFT_SHIFT)).toBe(false)
	expect(InputHolders.isHeld(holders)).toBe(true)
	expect(InputHolders.release(holders, RIGHT_SHIFT)).toBe(true)
	expect(InputHolders.isHeld(holders)).toBe(false)
	-- 離した後に押し直せば、また押し始めになる
	expect(InputHolders.press(holders, LEFT_SHIFT)).toBe(true)
end)

test(
	"キーとゲームパッド: Shift を離しても L1 を押している間は続く（逆の順でも同じ）",
	function()
		local holders = InputHolders.new()
		InputHolders.press(holders, LEFT_SHIFT)
		InputHolders.press(holders, PAD1_L1)
		expect(InputHolders.release(holders, LEFT_SHIFT)).toBe(false)
		expect(InputHolders.release(holders, PAD1_L1)).toBe(true)

		InputHolders.press(holders, PAD1_L1)
		InputHolders.press(holders, LEFT_SHIFT)
		expect(InputHolders.release(holders, PAD1_L1)).toBe(false)
		expect(InputHolders.release(holders, LEFT_SHIFT)).toBe(true)
	end
)

test("キーとタッチ: どちらを先に離しても、残る方を押している間は続く", function()
	local holders = InputHolders.new()
	InputHolders.press(holders, TOUCH)
	InputHolders.press(holders, LEFT_SHIFT)
	expect(InputHolders.release(holders, TOUCH)).toBe(false)
	expect(InputHolders.release(holders, LEFT_SHIFT)).toBe(true)

	InputHolders.press(holders, LEFT_SHIFT)
	InputHolders.press(holders, TOUCH)
	expect(InputHolders.release(holders, LEFT_SHIFT)).toBe(false)
	expect(InputHolders.release(holders, TOUCH)).toBe(true)
end)

test("通常攻撃のマウスと Z も、片方を離しても続く", function()
	local holders = InputHolders.new()
	expect(InputHolders.press(holders, MOUSE)).toBe(true)
	expect(InputHolders.press(holders, Z)).toBe(false)
	expect(InputHolders.release(holders, MOUSE)).toBe(false)
	expect(InputHolders.release(holders, Z)).toBe(true)
end)

test("同じ入力を2回押しても1つに数え、1回離せば離し終わる", function()
	local holders = InputHolders.new()
	expect(InputHolders.press(holders, LEFT_SHIFT)).toBe(true)
	expect(InputHolders.press(holders, LEFT_SHIFT)).toBe(false)
	expect(InputHolders.count(holders)).toBe(1)
	expect(InputHolders.release(holders, LEFT_SHIFT)).toBe(true)
end)

test("押していない入力を離しても何もしない（2回目の離す知らせも）", function()
	local holders = InputHolders.new()
	expect(InputHolders.release(holders, LEFT_SHIFT)).toBe(false)
	InputHolders.press(holders, RIGHT_SHIFT)
	expect(InputHolders.release(holders, LEFT_SHIFT)).toBe(false)
	expect(InputHolders.isHeld(holders)).toBe(true)
	expect(InputHolders.release(holders, RIGHT_SHIFT)).toBe(true)
	expect(InputHolders.release(holders, RIGHT_SHIFT)).toBe(false)
end)

test(
	"全部離す（窓の焦点・メニュー・割り当てを外す）は、キーもタッチも離し、押していなければ知らせない",
	function()
		local holders = InputHolders.new()
		expect(InputHolders.releaseAll(holders)).toBe(false)
		InputHolders.press(holders, LEFT_SHIFT)
		InputHolders.press(holders, PAD1_L1)
		InputHolders.press(holders, TOUCH)
		expect(InputHolders.releaseAll(holders)).toBe(true)
		expect(InputHolders.isHeld(holders)).toBe(false)
		-- 押したまま戻ってきて後から届いた離す知らせは何もしない。押し直せば押し始めになる
		expect(InputHolders.release(holders, LEFT_SHIFT)).toBe(false)
		expect(InputHolders.press(holders, PAD1_L1)).toBe(true)
	end
)

test(
	"入力の元ごとに離す（文字の入力でキーだけ）: タッチの操作ボタンを押していれば続く",
	function()
		local holders = InputHolders.new()
		InputHolders.press(holders, LEFT_SHIFT)
		InputHolders.press(holders, PAD1_L1)
		InputHolders.press(holders, TOUCH)
		expect(InputHolders.releaseMoto(holders, "Key")).toBe(false)
		expect(InputHolders.namesOf(holders)).toEqual({ "Touch" })
		expect(InputHolders.releaseMoto(holders, "Key")).toBe(false)
		expect(InputHolders.releaseMoto(holders, "Touch")).toBe(true)
		-- 何も押していなければ知らせない
		expect(InputHolders.releaseMoto(holders, "Touch")).toBe(false)

		InputHolders.press(holders, LEFT_SHIFT)
		expect(InputHolders.releaseMoto(holders, "Key")).toBe(true)
	end
)

test("ゲームパッドが外れたら、そのゲームパッドの入力だけを離す", function()
	local holders = InputHolders.new()
	InputHolders.press(holders, PAD1_L1)
	InputHolders.press(holders, PAD2_L1)
	InputHolders.press(holders, LEFT_SHIFT)
	expect(InputHolders.releaseShurui(holders, "Gamepad1")).toBe(false)
	expect(InputHolders.namesOf(holders)).toEqual({ "Gamepad2.ButtonL1", "Keyboard.LeftShift" })
	expect(InputHolders.releaseShurui(holders, "Gamepad2")).toBe(false)
	expect(InputHolders.releaseShurui(holders, "Keyboard")).toBe(true)

	-- 外れたゲームパッドの入力しか押していなければ離し終わる。タッチの操作ボタンは種類を見ない
	InputHolders.press(holders, PAD1_L1)
	expect(InputHolders.releaseShurui(holders, "Gamepad1")).toBe(true)
	InputHolders.press(holders, TOUCH)
	expect(InputHolders.releaseShurui(holders, "")).toBe(false)
	expect(InputHolders.isHeld(holders)).toBe(true)
end)

test("取り消しは、押している入力ならそれだけを離す", function()
	local holders = InputHolders.new()
	InputHolders.press(holders, LEFT_SHIFT)
	InputHolders.press(holders, PAD1_L1)
	expect(InputHolders.cancel(holders, LEFT_SHIFT)).toBe(false)
	expect(InputHolders.namesOf(holders)).toEqual({ "Gamepad1.ButtonL1" })
	expect(InputHolders.cancel(holders, PAD1_L1)).toBe(true)
end)

test(
	"取り消しで、どのキーでもない入力が届いたら、キーとゲームパッドの入力を全部離してタッチは残す",
	function()
		local holders = InputHolders.new()
		InputHolders.press(holders, LEFT_SHIFT)
		InputHolders.press(holders, PAD1_L1)
		expect(InputHolders.cancel(holders, NANIMO)).toBe(true)
		expect(InputHolders.isHeld(holders)).toBe(false)

		InputHolders.press(holders, LEFT_SHIFT)
		InputHolders.press(holders, TOUCH)
		expect(InputHolders.cancel(holders, NANIMO)).toBe(false)
		expect(InputHolders.namesOf(holders)).toEqual({ "Touch" })
		-- 何も押していなければ知らせない
		local empty = InputHolders.new()
		expect(InputHolders.cancel(empty, NANIMO)).toBe(false)
	end
)
