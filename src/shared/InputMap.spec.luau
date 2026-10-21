--!strict
local Hikei = require("./Hikei")
local InputMap = require("./InputMap")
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
	local bindings =
		{ InputMap.Attack, InputMap.ChargeKogeki, InputMap.Guard, InputMap.Ougi, InputMap.Sosa, InputMap.Skip }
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
	expect(InputMap.Sosa.keyboard).toEqual({ "KeyCode.H" })
	expect(InputMap.Sosa.gamepad).toEqual({ "KeyCode.DPadDown" })
	expect(InputMap.Skip.keyboard).toEqual({ "KeyCode.F" })
	expect(InputMap.Skip.gamepad).toEqual({ "KeyCode.ButtonR1" })
end)

test(
	"操作の案内を出し直す入力は、押したときに1回だけで、表記は H と十字キー下（START・SELECT・右スティックの押し込みは使わない）",
	function()
		expect(InputMap.Sosa.trigger).toBe("Press")
		expect(InputMap.Sosa.labels).toEqual({ Keyboard = "H", Gamepad = "十字キー下" })
		for _, input in InputMap.Sosa.gamepad do
			expect(table.find({ "KeyCode.ButtonStart", "KeyCode.ButtonSelect", "KeyCode.ButtonR3" }, input)).toBe(nil)
		end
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
	"戦闘の HUD の操作の案内は設計のボタン表と同じ順で、どれにも PC とゲームパッドの表記がある（Roblox 標準のジャンプは出さない）",
	function()
		local names = {}
		for _, hint in InputMap.hints() do
			table.insert(names, hint.name)
			expect(#hint.labels.Keyboard > 0).toBe(true)
			expect(#hint.labels.Gamepad > 0).toBe(true)
		end
		expect(names).toEqual({ "通常攻撃", "チャージ攻撃", "ガード", "奥義", "秘計" })
	end
)

test("秘計の案内の表記は、枚ごとの表記と合っている", function()
	expect(InputMap.HikeiLabels.Keyboard).toBe(
		`{InputMap.Hikei[1].labels.Keyboard}〜{InputMap.Hikei[#InputMap.Hikei].labels.Keyboard}`
	)
	for _, binding in InputMap.Hikei do
		expect(string.find(binding.labels.Gamepad, InputMap.HikeiLabels.Gamepad, 1, true) ~= nil).toBe(true)
	end
end)
