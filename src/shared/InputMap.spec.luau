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
