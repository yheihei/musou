--!strict
local Hikei = require("./Hikei")
local InputMap = require("./InputMap")
local Moji = require("./Moji")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("入力はすべて KeyCode か UserInputType の名前で書く", function()
	for _, entry in InputMap.all() do
		local kind, name = InputMap.parse(entry.input)
		expect(kind ~= nil and name ~= nil).toBe(true)
	end
	expect(InputMap.parse("E")).toBe(nil)
	expect(InputMap.parse("Enum.KeyCode.E")).toBe(nil)
end)

test("どの操作にも PC とゲームパッドの入力と表記がある", function()
	local bindings = { InputMap.Attack, InputMap.ChargeKogeki, InputMap.Guard, InputMap.Ougi, InputMap.Skip }
	for _, binding in InputMap.Hikei do
		table.insert(bindings, binding :: any)
	end
	for _, binding in bindings do
		expect(#binding.keyboard > 0).toBe(true)
		expect(#binding.gamepad > 0).toBe(true)
		expect(#binding.labels.Keyboard > 0).toBe(true)
		expect(#binding.labels.Gamepad > 0).toBe(true)
	end
end)

test("1つの入力を2つの操作に割り当てない", function()
	local owner: { [string]: string } = {}
	local duplicates = {}
	for _, entry in InputMap.all() do
		if owner[entry.input] and owner[entry.input] ~= entry.name then
			table.insert(duplicates, entry.input)
		end
		owner[entry.input] = entry.name
	end
	expect(duplicates).toEqual({})
end)

test(
	"PC の入力はキーボードとマウス、ゲームパッドの入力はゲームパッドのボタン",
	function()
		for _, entry in InputMap.all() do
			local kind, name = InputMap.parse(entry.input)
			local isGamepad = kind == "KeyCode"
				and (string.sub(name :: string, 1, 6) == "Button" or string.sub(name :: string, 1, 4) == "DPad")
			expect(isGamepad).toBe(entry.device == "gamepad")
		end
	end
)

test("移動・ジャンプ・カメラの標準の入力は使わない", function()
	local reserved = {
		"KeyCode.W",
		"KeyCode.A",
		"KeyCode.S",
		"KeyCode.D",
		"KeyCode.Space",
		"KeyCode.ButtonA",
		"KeyCode.Thumbstick1",
		"KeyCode.Thumbstick2",
		"KeyCode.ButtonSelect",
		"KeyCode.ButtonStart",
	}
	for _, entry in InputMap.all() do
		expect(table.find(reserved, entry.input)).toBe(nil)
	end
end)

test("右クリックは押したときに1回送る操作にだけ割り当てる", function()
	local bindings = {
		Attack = InputMap.Attack,
		ChargeKogeki = InputMap.ChargeKogeki,
		Guard = InputMap.Guard,
		Ougi = InputMap.Ougi,
	}
	for _, operation in bindings do
		if table.find(operation.keyboard, "UserInputType.MouseButton2") then
			expect(operation.trigger).toBe("Press")
		end
	end
	for _, binding in InputMap.Hikei do
		expect(table.find(binding.keyboard, "UserInputType.MouseButton2")).toBe(nil)
	end
end)

test("秘計のボタンの数は持ち込みの上限枚数と同じ", function()
	expect(#InputMap.Hikei).toBe(Hikei.MOCHIKOMI_MAX)
end)

test("設計のボタン表どおりの割り当て", function()
	expect(InputMap.Attack.keyboard).toEqual({ "UserInputType.MouseButton1", "KeyCode.Z" })
	expect(InputMap.Attack.gamepad).toEqual({ "KeyCode.ButtonX" })
	expect(InputMap.ChargeKogeki.keyboard).toEqual({ "UserInputType.MouseButton2", "KeyCode.X", "KeyCode.E" })
	expect(InputMap.ChargeKogeki.gamepad).toEqual({ "KeyCode.ButtonY" })
	expect(InputMap.Guard.gamepad).toEqual({ "KeyCode.ButtonL1" })
	expect(InputMap.Ougi.keyboard).toEqual({ "KeyCode.Q" })
	expect(InputMap.Ougi.gamepad).toEqual({ "KeyCode.ButtonB" })
	expect(InputMap.Hikei[1].gamepad).toEqual({ "KeyCode.DPadLeft" })
	expect(InputMap.Hikei[2].gamepad).toEqual({ "KeyCode.DPadUp" })
	expect(InputMap.Hikei[3].gamepad).toEqual({ "KeyCode.DPadRight" })
	expect(InputMap.Skip.keyboard).toEqual({ "KeyCode.F" })
	expect(InputMap.Skip.gamepad).toEqual({ "KeyCode.ButtonR1" })
end)

test(
	"戦闘の HUD の操作の案内とそれを出し直す入力は持たない（#182 の PM判断 2026-10-22 18:46。H と十字キー下は割り当てない）",
	function()
		expect((InputMap :: any).Sosa).toBe(nil)
		expect((InputMap :: any).hints).toBe(nil)
		for _, entry in InputMap.all() do
			expect(table.find({ "KeyCode.H", "KeyCode.DPadDown" }, entry.input)).toBe(nil)
		end
		local input = testkit.readFile("src/client/Controllers/InputController.luau") :: string
		expect(input ~= nil).toBe(true)
		expect(string.find(input, "Sosa", 1, true)).toBe(nil)
		expect(string.find(input, "sosaPressed", 1, true)).toBe(nil)
	end
)

test("スキップは押したときに1回送り、取り消しの入力は無い", function()
	expect(InputMap.Skip.trigger).toBe("Press")
	local names = {}
	for _, entry in InputMap.all() do
		if entry.name == "Skip" then
			table.insert(names, entry.input)
		end
	end
	expect(names).toEqual({ "KeyCode.F", "KeyCode.ButtonR1" })
end)

test("はじめるは Enter と、ゲームパッドの A・B・X・Y のどれでも押せ、表記は A", function()
	expect(InputMap.Hajimeru.trigger).toBe("Press")
	expect(InputMap.Hajimeru.keyboard).toEqual({ "KeyCode.Return", "KeyCode.KeypadEnter" })
	expect(InputMap.Hajimeru.gamepad).toEqual({
		"KeyCode.ButtonA",
		"KeyCode.ButtonB",
		"KeyCode.ButtonX",
		"KeyCode.ButtonY",
	})
	expect(InputMap.Hajimeru.labels).toEqual({ Keyboard = "Enter", Gamepad = "A" })
end)

test("画面の操作は戦闘の操作の一覧に入れない", function()
	for _, entry in InputMap.all() do
		expect(table.find({ "Hajimeru", "Kettei", "Modoru", "ShutsugekiHe" }, entry.name)).toBe(nil)
	end
end)

test(
	"画面の操作の中では、1つの入力を2つの操作に割り当てない（はじめるはタイトル画面だけで使う）",
	function()
		local owner: { [string]: string } = {}
		local duplicates = {}
		for _, entry in InputMap.menuAll() do
			if entry.name ~= "Hajimeru" then
				if owner[entry.input] and owner[entry.input] ~= entry.name then
					table.insert(duplicates, entry.input)
				end
				owner[entry.input] = entry.name
			end
		end
		expect(duplicates).toEqual({})
	end
)

test(
	"画面の操作は Roblox のメニュー（START）と画面の操作の切り替え（SELECT）とスティックを使わない",
	function()
		for _, entry in InputMap.menuAll() do
			local kind = InputMap.parse(entry.input)
			expect(kind ~= nil).toBe(true)
			expect(table.find({
				"KeyCode.ButtonStart",
				"KeyCode.ButtonSelect",
				"KeyCode.Thumbstick1",
				"KeyCode.Thumbstick2",
			}, entry.input)).toBe(nil)
		end
	end
)

test("決定は表記だけ、戻るは B、出撃へは Y", function()
	expect(InputMap.Kettei.keyboard).toEqual({})
	expect(InputMap.Kettei.gamepad).toEqual({})
	expect(InputMap.Kettei.labels).toEqual({ Keyboard = "クリック", Gamepad = "A" })
	expect(InputMap.Modoru.gamepad).toEqual({ "KeyCode.ButtonB" })
	expect(InputMap.Modoru.labels.Gamepad).toBe("B")
	expect(InputMap.ShutsugekiHe.gamepad).toEqual({ "KeyCode.ButtonY" })
	expect(InputMap.ShutsugekiHe.labels.Gamepad).toBe("Y")
end)

test(
	"今の言語が en なら、言語で変わるボタン表記は英語で出る。キーの名前は変わらない（#392）",
	function()
		Moji.setGengo("en")
		local ok, err = pcall(function()
			expect(InputMap.hyokiOf(InputMap.Hikei[1].labels, "Gamepad")).toBe("D-Pad Left")
			expect(InputMap.hyokiOf(InputMap.Hikei[2].labels, "Gamepad")).toBe("D-Pad Up")
			expect(InputMap.hyokiOf(InputMap.Hikei[3].labels, "Gamepad")).toBe("D-Pad Right")
			expect(InputMap.hyokiOf(InputMap.Hikei[1].labels, "Keyboard")).toBe("1")
			expect(InputMap.hyokiOf(InputMap.Kettei.labels, "Keyboard")).toBe("Click")
			expect(InputMap.hyokiOf(InputMap.Skip.labels, "Gamepad")).toBe("R1")
		end)
		-- ほかの spec は既定の ja で走る
		Moji.setGengo(Moji.KITEI)
		if not ok then
			error(err, 0)
		end
	end
)

test("日本語のボタン表記は定義のまま出る（文字の表の日本語は定義と同じ）", function()
	for _, binding in InputMap.Hikei do
		expect(InputMap.hyokiOf(binding.labels, "Gamepad")).toBe(binding.labels.Gamepad)
		expect(InputMap.hyokiOf(binding.labels, "Keyboard")).toBe(binding.labels.Keyboard)
	end
	expect(InputMap.hyokiOf(InputMap.Kettei.labels, "Keyboard")).toBe("クリック")
	expect(Moji.hiku("ja", "Input.Label.Hikei1.Gamepad")).toBe(InputMap.Hikei[1].labels.Gamepad)
	expect(Moji.hiku("ja", "Input.Label.Kettei.Keyboard")).toBe(InputMap.Kettei.labels.Keyboard)
end)
