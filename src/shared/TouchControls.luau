--!strict
-- スマホ横画面の戦闘の操作ボタン（タッチの操作）を出すかの判断。Roblox の API は使わない。
-- 表示はクライアントの TouchControlsController、配置の計算は TouchLayout.luau にある。
--
-- - 出すのは、タッチで遊んでいる人のうち、戦闘のフェーズの出撃メンバーだけ（画面上部の戦況と同じ条件。BattleStatus.isVisible）
-- - タッチで遊んでいるかは、UserInputService.PreferredInput が Touch か（使えなければ最後の入力の種類が Touch か）で決める。
--   ゲームパッドやキーボードとマウスに切り替えたら出さない
-- - Studio のテストプレイでは、Auto ならタッチとみなさない。マウスのクリックがタッチとして届き、キーボードも無い端末と
--   報告する環境がある（開発者の Studio は TouchEnabled が true、KeyboardEnabled が false）。PC の開発者に出し続けないため。
--   デバイスエミュレーターや Studio で確かめるときは、窓口の SetTouchControls で On にする
-- - Player の Attribute の TouchControls（窓口の SetTouchControls が書く）で、On なら端末を問わずタッチとみなし、
--   Off なら出さない。Auto か無ければ端末で決める
-- - タッチで遊んでいるかとは別に、タッチの端末か（isTouchDevice。タッチがあってキーボードの無い端末）も決める。スマホの小さい
--   画面の判断（SmallScreen.isSumaho。#119 の PM判断 2026-10-24 13:41）に使い、ゲームパッドに切り替えても変わらない
-- - タブレットの判断（SmallScreen.isTablet）には、キーボードをつないだタブレットも含める（isTabletDevice。#119 の PM判断
--   2026-10-31 17:45）。この遊びの間にキーボードの無いタッチの端末だったか、Roblox が画面の物理的な大きさを Small
--   （GuiService.ViewportDisplaySize。たいていのタブレット・スマホ・携帯機）と分類したタッチの端末。端末の種類を返す
--   UserInputService の GetDeviceType・GetPlatform はゲームのスクリプトから呼べない（RobloxScriptSecurity）
-- - 窓口の SetDeviceGiji（Player の Attribute の DeviceGiji）で、Studio でタッチ・キーボード・画面の大きさの分類を模擬できる

local BattleStatus = require("./BattleStatus")
local RemoteSchema = require("./RemoteSchema")

-- 出すかの決め方。On は端末を問わずタッチとみなす、Off は出さない、Auto は端末の入力の種類で決める
export type Mode = "On" | "Off" | "Auto"

-- 入力の種類（クライアントの Ui.inputKind と同じ）
export type InputKind = "Keyboard" | "Gamepad" | "Touch"

-- 端末の入力の様子
export type Device = {
	-- Studio のテストプレイか
	studio: boolean,
	-- UserInputService の TouchEnabled と KeyboardEnabled
	touchEnabled: boolean,
	keyboardEnabled: boolean,
	-- UserInputService.PreferredInput の名前（Touch・KeyboardAndMouse・Gamepad）。使えなければ nil
	preferredInput: string?,
	-- 最後に使った入力の種類
	lastInputKind: InputKind,
	-- GuiService.ViewportDisplaySize の名前（Small・Medium・Large）。使えなければ nil
	displaySize: string?,
	-- この遊びの間に、キーボードの無いタッチの端末だったことがあるか（dattaOf。後からキーボードをつないでも残す）
	touchDeviceDatta: boolean?,
}

-- タブレットの判断に使うタッチの端末とみなした根拠（tabletKonkyoOf）。On は窓口の SetTouchControls、NoKeyboard はキーボードの
-- 無いタッチの端末、Datta はこの遊びの間にキーボードの無いタッチの端末だった、Small は画面の物理的な大きさの分類
export type TabletKonkyo = "On" | "NoKeyboard" | "Datta" | "Small"

local TouchControls = {}

-- 出すかの決め方を置く Player の Attribute。値は Mode の文字列
TouchControls.ATTRIBUTE = "TouchControls"

-- 窓口の SetDeviceGiji が、端末の入力の様子の模擬を書く Player の Attribute。値は Touch・Keyboard・Tap と画面の大きさの分類
-- （Small・Medium・Large）を「,」でつないだ文字列（Studio で、キーボードをつないだタブレットなどを確かめる用）
TouchControls.GIJI_ATTRIBUTE = "DeviceGiji"

local GIJI_GO = { "Touch", "Keyboard", "Tap", "Small", "Medium", "Large" }
local DISPLAY_SIZES = { Small = true, Medium = true, Large = true }

TouchControls.modes = { "On", "Off", "Auto" } :: { Mode }

-- Attribute の値を決め方にする。On と Off 以外（無いときを含む）は Auto
function TouchControls.modeOf(value: unknown): Mode
	if value == "On" or value == "Off" then
		return value :: Mode
	end
	return "Auto"
end

-- 窓口に渡された文字列（on・off・auto。大文字と小文字は問わない）を決め方にする。どれでもなければ nil
function TouchControls.parseMode(text: unknown): Mode?
	if type(text) ~= "string" then
		return nil
	end
	local lower = string.lower(text)
	for _, mode in TouchControls.modes do
		if string.lower(mode) == lower then
			return mode
		end
	end
	return nil
end

-- 端末の入力の様子から、タッチで遊んでいるとみなすか
function TouchControls.prefersTouch(device: Device): boolean
	if device.studio then
		return false
	end
	if device.preferredInput ~= nil then
		return device.preferredInput == "Touch"
	end
	return device.lastInputKind == "Touch"
end

-- タッチの端末か（スマホの小さい画面を見分ける条件。SmallScreen.isSumaho。#119 の PM判断 2026-10-24 13:41）。タッチがあって
-- キーボードの無い端末（Ui の入力の種類の初めの決め方と同じ）で、PreferredInput と最後の入力の種類は見ない（スマホに
-- ゲームパッドをつないで遊んでいる間もタッチの端末のまま）。キーボードのある端末（タッチの画面の PC）は含めない。
-- Studio のテストプレイは、prefersTouch と同じ理由で、Auto と Off ではタッチの端末とみなさない。mode が On なら、端末を問わず
-- タッチの端末とみなす（デバイスエミュレーターで確かめるときは、操作ボタンと同じく SetTouchControls で On にする）
function TouchControls.isTouchDevice(mode: Mode, device: Device): boolean
	if mode == "On" then
		return true
	end
	if device.studio then
		return false
	end
	return device.touchEnabled and not device.keyboardEnabled
end

-- この遊びの間に、キーボードの無いタッチの端末だったことがあるか。datta は前の値で、一度 true になれば、キーボードをつないでも
-- true のまま（キーボードを後からつないだタブレットをタブレットのままにする。#119 の PM判断 2026-10-31 17:45）。
-- Studio のテストプレイは数えない（isTouchDevice と同じ理由）
function TouchControls.dattaOf(datta: boolean, device: Device): boolean
	return datta or (not device.studio and device.touchEnabled and not device.keyboardEnabled)
end

-- タブレットの判断（SmallScreen.isTablet）に使うタッチの端末とみなす根拠。どれでもなければ nil（#119 の PM判断 2026-10-31 17:45。
-- 本人のタブレットで詳細の2段を隠す方針は、キーボードをつないだだけでは戻さない）。isTouchDevice の端末（On・NoKeyboard）に
-- 加えて、タッチのある端末は、キーボードがあっても、この遊びの間にキーボードの無いタッチの端末だった（Datta）か、Roblox が
-- 画面の物理的な大きさを Small と分類した（Small）ならタッチの端末とみなす。タッチの画面の PC（たいていのノートとモニターは
-- Medium。境目の数値は公開されていない）は含めない。解像度・PreferredInput・最後の入力の種類は見ないので、ゲームパッドやマウスを使っても替わらない
function TouchControls.tabletKonkyoOf(mode: Mode, device: Device): TabletKonkyo?
	if mode == "On" then
		return "On"
	elseif device.studio or not device.touchEnabled then
		return nil
	elseif not device.keyboardEnabled then
		return "NoKeyboard"
	elseif device.touchDeviceDatta then
		return "Datta"
	elseif device.displaySize == "Small" then
		return "Small"
	end
	return nil
end

-- タブレットの判断（SmallScreen.isTablet）に使う、タッチの端末か（tabletKonkyoOf）。スマホの小さい画面の判断（isSumaho）は
-- 今までどおり isTouchDevice を使う
function TouchControls.isTabletDevice(mode: Mode, device: Device): boolean
	return TouchControls.tabletKonkyoOf(mode, device) ~= nil
end

-- 窓口に渡された語（touch・keyboard・tap・small・medium・large。大文字と小文字は問わない）を GIJI_ATTRIBUTE の値にする。
-- touch は TouchEnabled、keyboard は KeyboardEnabled、tap は PreferredInput が Touch（無ければ KeyboardAndMouse）、
-- small・medium・large は ViewportDisplaySize（無ければ nil）。off だけなら nil（模擬をやめる）。
-- 分からない語か、語が無いか、画面の大きさの分類が2つあれば、2つ目にその語（語が無ければ ""）を返す
function TouchControls.parseGiji(words: { unknown }): (string?, string?)
	if #words == 1 and type(words[1]) == "string" and string.lower(words[1] :: string) == "off" then
		return nil, nil
	end
	if #words == 0 then
		return nil, ""
	end
	local found: { [string]: boolean } = {}
	local size: string? = nil
	for _, word in words do
		if type(word) ~= "string" then
			return nil, tostring(word)
		end
		local go: string? = nil
		for _, candidate in GIJI_GO do
			if string.lower(candidate) == string.lower(word) then
				go = candidate
			end
		end
		if go == nil or (DISPLAY_SIZES[go] and size ~= nil and size ~= go) then
			return nil, word
		end
		if DISPLAY_SIZES[go] then
			size = go
		end
		found[go] = true
	end
	local value = {}
	for _, go in GIJI_GO do
		if found[go] then
			table.insert(value, go)
		end
	end
	return table.concat(value, ","), nil
end

-- 模擬の値 giji（GIJI_ATTRIBUTE の値）で端末の入力の様子を替える。値が無いか空の文字列なら device のまま。模擬の間は
-- Studio のテストプレイでないものとして扱う（Studio の除外より模擬を先にする）。この遊びの間の記録（touchDeviceDatta）は残す
function TouchControls.withGiji(device: Device, giji: unknown): Device
	if type(giji) ~= "string" or giji == "" then
		return device
	end
	local found: { [string]: boolean } = {}
	for go in string.gmatch(giji, "[^,]+") do
		found[go] = true
	end
	local size: string? = nil
	for _, go in GIJI_GO do
		if size == nil and DISPLAY_SIZES[go] and found[go] then
			size = go
		end
	end
	return {
		studio = false,
		touchEnabled = found.Touch == true,
		keyboardEnabled = found.Keyboard == true,
		preferredInput = if found.Tap then "Touch" else "KeyboardAndMouse",
		lastInputKind = if found.Tap then "Touch" else "Keyboard",
		displaySize = size,
		touchDeviceDatta = device.touchDeviceDatta,
	}
end

-- タッチの操作を使うか（戦闘のフェーズかは問わない）
function TouchControls.isActive(mode: Mode, device: Device): boolean
	if mode == "On" then
		return true
	elseif mode == "Off" then
		return false
	end
	return TouchControls.prefersTouch(device)
end

-- タッチの操作ボタンを出すか。phase・waiting・playing は BattleStatus.isVisible と同じ
function TouchControls.isShown(
	mode: Mode,
	device: Device,
	phase: RemoteSchema.Phase?,
	waiting: boolean,
	playing: boolean
): boolean
	return TouchControls.isActive(mode, device) and BattleStatus.isVisible(phase, waiting, playing)
end

return TouchControls
