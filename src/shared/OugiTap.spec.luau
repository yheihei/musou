--!strict
local Config = require("./Config")
local OugiTap = require("./OugiTap")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local MOVE_MAX = Config.TouchControls.OugiTapMoveMax
local TIME_MAX = Config.TouchControls.OugiTapTimeMax

test("タブレットの短いタップは、押した瞬間でなく、離した瞬間に出す", function()
	local state = OugiTap.new()
	expect(OugiTap.began(state, "a", "Begin", 100, 100, 10, "Tap")).toBe("Oshita")
	expect(OugiTap.isOshite(state, "a")).toBe(true)
	expect(OugiTap.ended(state, "a", 100, 100, 10.08, false)).toBe("Tap")
	expect(OugiTap.isOshite(state, "a")).toBe(false)
	-- 離した後に同じ指の知らせがもう一度届いても（ボタンの見張りと TouchEnded の両方から来る）、1回だけ
	expect(OugiTap.ended(state, "a", 100, 100, 10.09, false)).toBe(nil)
end)

test("指のぶれは動いてよい距離の内ならタップのまま（境目はちょうどまで）", function()
	local state = OugiTap.new()
	OugiTap.began(state, "a", "Begin", 100, 100, 10, "Tap")
	expect(OugiTap.moved(state, "a", 100 + MOVE_MAX, 100)).toBe(nil)
	expect(OugiTap.ended(state, "a", 100 + MOVE_MAX, 100, 10.1, false)).toBe("Tap")
	-- 斜めは距離で測る
	OugiTap.began(state, "b", "Begin", 100, 100, 10, "Tap")
	local slant = MOVE_MAX * 0.8
	expect(OugiTap.moved(state, "b", 100 + slant, 100 + slant)).toBe("Drag")
end)

test("ボタンの上で始めて動いた指（カメラの操作）では、離しても出さない", function()
	local state = OugiTap.new()
	OugiTap.began(state, "a", "Begin", 100, 100, 10, "Tap")
	expect(OugiTap.moved(state, "a", 100, 100 - (MOVE_MAX + 1))).toBe("Drag")
	-- 押した見た目はそこで終わる
	expect(OugiTap.isOshite(state, "a")).toBe(false)
	expect(OugiTap.ended(state, "a", 100, 40, 10.2, false)).toBe(nil)
end)

test("動いてから戻ってきた指でも出さない", function()
	local state = OugiTap.new()
	OugiTap.began(state, "a", "Begin", 100, 100, 10, "Tap")
	expect(OugiTap.moved(state, "a", 160, 100)).toBe("Drag")
	expect(OugiTap.moved(state, "a", 100, 100)).toBe(nil)
	expect(OugiTap.ended(state, "a", 100, 100, 10.2, false)).toBe(nil)
end)

test(
	"動いた知らせが届く前に離しても、離した位置で測って出さない（速く払った指）",
	function()
		local state = OugiTap.new()
		OugiTap.began(state, "a", "Begin", 100, 100, 10, "Tap")
		expect(OugiTap.ended(state, "a", 180, 60, 10.03, false)).toBe("Drag")
	end
)

test("ボタンの外で始めて横切った指は、どの端末でも押したことにしない", function()
	for _, mode: OugiTap.Mode in { "Tap", "Oshi" } do
		local state = OugiTap.new()
		expect(OugiTap.began(state, "camera", "Change", 100, 100, 10, mode)).toBe("Yokogiri")
		expect(OugiTap.isOshite(state, "camera")).toBe(false)
		expect(OugiTap.moved(state, "camera", 120, 100)).toBe(nil)
		expect(OugiTap.ended(state, "camera", 120, 100, 10.05, false)).toBe(nil)
	end
end)

test("ボタンの近くで始めてボタンへ入った指も、横切りとして出さない", function()
	local state = OugiTap.new()
	-- 届いたときの位置がボタンの端で、始めた点からの移動がわずかでも、Begin でなければ押したことにしない
	expect(OugiTap.began(state, "camera", "Change", 100, 100, 10, "Tap")).toBe("Yokogiri")
	expect(OugiTap.ended(state, "camera", 100, 100, 10.05, false)).toBe(nil)
end)

test(
	"長く置いたままの指は、動かさずに離しても出さない（境目はちょうどまで）",
	function()
		local state = OugiTap.new()
		OugiTap.began(state, "a", "Begin", 100, 100, 0, "Tap")
		expect(OugiTap.ended(state, "a", 100, 100, TIME_MAX, false)).toBe("Tap")
		OugiTap.began(state, "b", "Begin", 100, 100, 0, "Tap")
		expect(OugiTap.ended(state, "b", 100, 100, TIME_MAX + 0.01, false)).toBe("Nagaoshi")
	end
)

test("取り消された指では出さない", function()
	local state = OugiTap.new()
	OugiTap.began(state, "a", "Begin", 100, 100, 10, "Tap")
	expect(OugiTap.ended(state, "a", 100, 100, 10.05, true)).toBe("Torikeshi")
	expect(OugiTap.began(state, "b", "Cancel", 100, 100, 10, "Tap")).toBe("Torikeshi")
	expect(OugiTap.isOshite(state, "b")).toBe(false)
end)

test("移動・カメラ・攻撃の指が同時にあっても、本当のタップの反応は同じ", function()
	local state = OugiTap.new()
	-- 移動の指とカメラの指の動きはボタンに関係なく全部届く（TouchMoved・TouchEnded）
	expect(OugiTap.moved(state, "move", 10, 500)).toBe(nil)
	expect(OugiTap.moved(state, "camera", 700, 300)).toBe(nil)
	expect(OugiTap.began(state, "tap", "Begin", 900, 600, 10, "Tap")).toBe("Oshita")
	-- タップの間にカメラの指がボタンを横切る
	expect(OugiTap.began(state, "camera", "Change", 905, 590, 10.02, "Tap")).toBe("Yokogiri")
	expect(OugiTap.moved(state, "camera", 960, 500)).toBe(nil)
	expect(OugiTap.moved(state, "move", 30, 480)).toBe(nil)
	expect(OugiTap.ended(state, "camera", 960, 500, 10.04, false)).toBe(nil)
	expect(OugiTap.ended(state, "move", 30, 480, 10.05, false)).toBe(nil)
	expect(OugiTap.isOshite(state, "tap")).toBe(true)
	expect(OugiTap.ended(state, "tap", 901, 601, 10.08, false)).toBe("Tap")
end)

test("ボタンの上でカメラを動かす指があっても、別の指のタップで出す", function()
	local state = OugiTap.new()
	OugiTap.began(state, "camera", "Begin", 900, 600, 10, "Tap")
	OugiTap.began(state, "tap", "Begin", 910, 610, 10.01, "Tap")
	expect(OugiTap.moved(state, "camera", 800, 600)).toBe("Drag")
	expect(OugiTap.ended(state, "tap", 910, 610, 10.06, false)).toBe("Tap")
	expect(OugiTap.ended(state, "camera", 700, 600, 10.2, false)).toBe(nil)
end)

test(
	"親指を置いたまま別の指でタップしても出し、置いていた指を離しても2回は出さない",
	function()
		local state = OugiTap.new()
		OugiTap.began(state, "rest", "Begin", 900, 600, 10, "Tap")
		OugiTap.began(state, "tap", "Begin", 910, 610, 10.3, "Tap")
		expect(OugiTap.ended(state, "tap", 910, 610, 10.35, false)).toBe("Tap")
		expect(OugiTap.ended(state, "rest", 900, 600, 10.4, false)).toBe(nil)
	end
)

test("2本の指で同時にタップしても、出すのは1回", function()
	local state = OugiTap.new()
	OugiTap.began(state, "a", "Begin", 900, 600, 10, "Tap")
	OugiTap.began(state, "b", "Begin", 910, 610, 10, "Tap")
	expect(OugiTap.ended(state, "a", 900, 600, 10.05, false)).toBe("Tap")
	expect(OugiTap.ended(state, "b", 910, 610, 10.06, false)).toBe(nil)
	-- 次のタップはまた出す
	OugiTap.began(state, "c", "Begin", 900, 600, 11, "Tap")
	expect(OugiTap.ended(state, "c", 900, 600, 11.05, false)).toBe("Tap")
end)

test("届いたときにもう離れていた指は、短いタップとして1回だけ出す", function()
	local state = OugiTap.new()
	expect(OugiTap.began(state, "a", "End", 100, 100, 10, "Tap")).toBe("Tap")
	expect(OugiTap.isOshite(state, "a")).toBe(false)
	expect(OugiTap.ended(state, "a", 100, 100, 10, false)).toBe(nil)
	-- 別の指を押している間のスマホは、今までどおり2本目では出さない
	local phone = OugiTap.new()
	OugiTap.began(phone, "a", "Begin", 100, 100, 10, "Oshi")
	expect(OugiTap.began(phone, "b", "End", 100, 100, 10, "Oshi")).toBe(nil)
end)

test("スマホは今までどおり押した瞬間に出し、動いても離しても何もしない", function()
	local state = OugiTap.new()
	expect(OugiTap.began(state, "a", "Begin", 100, 100, 10, "Oshi")).toBe("Tap")
	expect(OugiTap.isOshite(state, "a")).toBe(true)
	expect(OugiTap.moved(state, "a", 300, 100)).toBe(nil)
	expect(OugiTap.isOshite(state, "a")).toBe(true)
	-- 2本目の指は押した見た目だけ
	expect(OugiTap.began(state, "b", "Begin", 110, 100, 10.1, "Oshi")).toBe("Oshita")
	expect(OugiTap.ended(state, "b", 110, 100, 10.2, false)).toBe(nil)
	expect(OugiTap.ended(state, "a", 300, 100, 20, false)).toBe(nil)
	expect(OugiTap.isOshite(state, "a")).toBe(false)
	-- 離した後の次の指でまた出す
	expect(OugiTap.began(state, "c", "Begin", 100, 100, 21, "Oshi")).toBe("Tap")
end)

test(
	"忘れた指は、離しても出さない（ボタンを隠したとき・窓の焦点が外れたとき）",
	function()
		local state = OugiTap.new()
		OugiTap.began(state, "a", "Begin", 100, 100, 10, "Tap")
		OugiTap.clear(state)
		expect(OugiTap.isOshite(state, "a")).toBe(false)
		expect(OugiTap.ended(state, "a", 100, 100, 10.05, false)).toBe(nil)
	end
)

test("同じ指を二重に覚えない（入り直しは何もしない）", function()
	local state = OugiTap.new()
	OugiTap.began(state, "a", "Begin", 100, 100, 10, "Tap")
	expect(OugiTap.began(state, "a", "Begin", 200, 100, 11, "Tap")).toBe(nil)
	expect(OugiTap.ended(state, "a", 100, 100, 10.05, false)).toBe("Tap")
end)

test("値を渡せる", function()
	local p = table.clone(Config.TouchControls)
	p.OugiTapMoveMax = 5
	p.OugiTapTimeMax = 0.1
	local state = OugiTap.new()
	OugiTap.began(state, "a", "Begin", 100, 100, 10, "Tap")
	expect(OugiTap.moved(state, "a", 106, 100, p)).toBe("Drag")
	OugiTap.began(state, "b", "Begin", 100, 100, 10, "Tap")
	expect(OugiTap.ended(state, "b", 100, 100, 10.2, false, p)).toBe("Nagaoshi")
end)

test(
	"動いてよい距離はボタンの一辺より短く、タップの秒の上限は速いタップより十分に長い",
	function()
		local p = Config.TouchControls
		expect(p.OugiTapMoveMax < p.TabletOugiSize / 2).toBe(true)
		expect(p.OugiTapMoveMax >= 8).toBe(true)
		expect(p.OugiTapTimeMax >= 0.4).toBe(true)
		expect(p.OugiTapTimeMax <= 1.5).toBe(true)
	end
)

test(
	"TouchControlsController は、ボタンに届いた指の状態を渡し、タブレットだけ離した瞬間の決まりにする",
	function()
		local touch = testkit.readFile("src/client/Controllers/TouchControlsController.luau") :: string
		for _, word in
			{
				"ougiBegan(input, input.UserInputState.Name, position.X, position.Y)",
				'ougiMode = if layout.tabletBotan then "Tap" else "Oshi"',
				"UserInputService.TouchMoved:Connect",
				"OugiTap.clear(ougiTap)",
			}
		do
			if not string.find(touch, word, 1, true) then
				error(`TouchControlsController.luau に「{word}」が無い`)
			end
		end
		-- 奥義のほかの操作は、押した瞬間に送るまま
		for _, word in
			{
				"InputController.pressAttack(SOURCE)",
				"InputController.pressGuard(SOURCE)",
				"InputController.chargeKogeki",
			}
		do
			if not string.find(touch, word, 1, true) then
				error(`TouchControlsController.luau に「{word}」が無い`)
			end
		end
	end
)
