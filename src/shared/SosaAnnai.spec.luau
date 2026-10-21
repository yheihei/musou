--!strict
local Config = require("./Config")
local SosaAnnai = require("./SosaAnnai")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local SHOW = Config.SosaAnnai.ShowSeconds
local FADE = Config.SosaAnnai.FadeSeconds

-- 出しきっているか・薄くしている途中か・消えきって札を出しているかを、短い名前にする
local function katachiOf(state: SosaAnnai.State, now: number): string
	local view = SosaAnnai.viewOf(state, now)
	if view.fuda then
		expect(view.koi).toBe(0)
		return "Fuda"
	elseif view.usureru then
		expect(view.koi > 0 and view.koi < 1).toBe(true)
		return "Usureru"
	elseif view.koi == 1 then
		return "Annai"
	end
	expect(view.koi).toBe(0)
	return "Nashi"
end

test("仮の値は PM判断（10/21 09:50）のとおり 8 秒出して 0.5 秒で消す", function()
	expect(SHOW).toBe(8)
	expect(FADE).toBe(0.5)
end)

test(
	"出撃の開始で案内を出し、ShowSeconds 秒たったら FadeSeconds 秒で薄くして消し、消えたら札を出す",
	function()
		local state = SosaAnnai.new()
		expect(katachiOf(state, 0)).toBe("Nashi")
		SosaAnnai.start(state, 100, "Keyboard")
		expect(state.riyu).toBe("Shutsugeki")
		expect(state.kaisu).toBe(1)
		expect(katachiOf(state, 100)).toBe("Annai")
		expect(katachiOf(state, 100 + SHOW - 0.01)).toBe("Annai")
		expect(katachiOf(state, 100 + SHOW + FADE / 2)).toBe("Usureru")
		expect(SosaAnnai.viewOf(state, 100 + SHOW + FADE / 2).koi).toBeNear(0.5)
		expect(katachiOf(state, 100 + SHOW + FADE)).toBe("Fuda")
		expect(katachiOf(state, 100 + 600)).toBe("Fuda")
	end
)

test(
	"次に見た目が変わる時刻は、薄くし始める時刻・消えきる時刻の順で、消えきったら無い",
	function()
		local state = SosaAnnai.new()
		expect(SosaAnnai.nextChangeOf(state, 0)).toBe(nil)
		SosaAnnai.start(state, 10, "Gamepad")
		expect(SosaAnnai.nextChangeOf(state, 10)).toBe(10 + SHOW)
		expect(SosaAnnai.nextChangeOf(state, 10 + SHOW)).toBe(10 + SHOW + FADE)
		expect(SosaAnnai.nextChangeOf(state, 10 + SHOW + FADE)).toBe(nil)
	end
)

test(
	"戦闘の外（開始の前と、終わった後）は案内も札も出さず、札を押しても出さない",
	function()
		local state = SosaAnnai.new()
		expect(SosaAnnai.toggle(state, 5)).toBe(false)
		expect(katachiOf(state, 5)).toBe("Nashi")
		SosaAnnai.start(state, 10, "Keyboard")
		SosaAnnai.stop(state)
		expect(katachiOf(state, 11)).toBe("Nashi")
		expect(SosaAnnai.nextChangeOf(state, 11)).toBe(nil)
		expect(SosaAnnai.setHyoki(state, 12, "Gamepad")).toBe(false)
		expect(katachiOf(state, 12)).toBe("Nashi")
	end
)

test(
	"入力の種類が変わって表記が替わったら出し直すが、同じ出撃で自動で出した表記には出し直さない",
	function()
		local state = SosaAnnai.new()
		SosaAnnai.start(state, 0, "Keyboard")
		-- キーボードの案内が消えた後に、ゲームパッドに替えた（初めての表記なので出す）
		expect(SosaAnnai.setHyoki(state, 30, "Gamepad")).toBe(true)
		expect(state.riyu).toBe("Nyuryoku")
		expect(katachiOf(state, 30)).toBe("Annai")
		expect(katachiOf(state, 30 + SHOW + FADE)).toBe("Fuda")
		-- キーボードとゲームパッドを行き来しても、もう自動では出さない（札の表記だけが替わる）
		expect(SosaAnnai.setHyoki(state, 60, "Keyboard")).toBe(false)
		expect(SosaAnnai.setHyoki(state, 61, "Gamepad")).toBe(false)
		expect(SosaAnnai.setHyoki(state, 62, "Keyboard")).toBe(false)
		expect(katachiOf(state, 62)).toBe("Fuda")
		expect(state.kaisu).toBe(2)
		-- 同じ表記のままなら何もしない
		expect(SosaAnnai.setHyoki(state, 63, "Keyboard")).toBe(false)
	end
)

test(
	"案内を出している間に表記が替わったら、新しい表記の案内を出し直して ShowSeconds 秒出す",
	function()
		local state = SosaAnnai.new()
		SosaAnnai.start(state, 0, "Keyboard")
		expect(SosaAnnai.setHyoki(state, 5, "Gamepad")).toBe(true)
		expect(katachiOf(state, 5 + SHOW - 0.01)).toBe("Annai")
		expect(katachiOf(state, 5 + SHOW + FADE)).toBe("Fuda")
	end
)

test(
	"入力の種類はタッチをキーボードの表記で出し、タッチの配置では表記を持たない",
	function()
		expect(SosaAnnai.hyokiOf("Keyboard", false)).toBe("Keyboard")
		expect(SosaAnnai.hyokiOf("Touch", false)).toBe("Keyboard")
		expect(SosaAnnai.hyokiOf("Gamepad", false)).toBe("Gamepad")
		expect(SosaAnnai.hyokiOf("Keyboard", true)).toBe(nil)
		expect(SosaAnnai.hyokiOf("Gamepad", true)).toBe(nil)
		-- キーボードとタッチを行き来しても（Studio でクリックがタッチとして届くとき）、表記は替わらず出し直さない
		local state = SosaAnnai.new()
		SosaAnnai.start(state, 0, SosaAnnai.hyokiOf("Keyboard", false))
		expect(SosaAnnai.setHyoki(state, 20, SosaAnnai.hyokiOf("Touch", false))).toBe(false)
		expect(katachiOf(state, 20)).toBe("Fuda")
	end
)

test(
	"タッチの配置では案内も札も出さず、タッチの配置で始めた出撃は、キーボードに替えたときに初めて案内を出す",
	function()
		local state = SosaAnnai.new()
		SosaAnnai.start(state, 0, nil)
		expect(state.kaisu).toBe(0)
		expect(katachiOf(state, 1)).toBe("Nashi")
		expect(SosaAnnai.toggle(state, 2)).toBe(false)
		expect(SosaAnnai.setHyoki(state, 3, "Keyboard")).toBe(true)
		expect(katachiOf(state, 3)).toBe("Annai")
		-- 出している間にタッチの配置へ替えたら、案内を消す。戻っても、出した表記なら札だけにする
		expect(SosaAnnai.setHyoki(state, 4, nil)).toBe(false)
		expect(katachiOf(state, 4)).toBe("Nashi")
		expect(SosaAnnai.setHyoki(state, 5, "Keyboard")).toBe(false)
		expect(katachiOf(state, 5)).toBe("Fuda")
	end
)

test(
	"札（とキーとボタン）は、消えている案内を出し直し、出しきっている案内を今から薄くして消し、薄くしている途中なら出し直す",
	function()
		local state = SosaAnnai.new()
		SosaAnnai.start(state, 0, "Keyboard")
		local hidden = SHOW + FADE + 10
		expect(katachiOf(state, hidden)).toBe("Fuda")
		expect(SosaAnnai.toggle(state, hidden)).toBe(true)
		expect(state.riyu).toBe("Fuda")
		expect(state.kaisu).toBe(2)
		expect(katachiOf(state, hidden + SHOW - 0.01)).toBe("Annai")
		-- 出しきっている間に押したら、今から薄くして消す
		expect(SosaAnnai.toggle(state, hidden + 1)).toBe(false)
		expect(katachiOf(state, hidden + 1 + FADE / 2)).toBe("Usureru")
		expect(katachiOf(state, hidden + 1 + FADE)).toBe("Fuda")
		-- 薄くしている途中に押したら、出し直す
		SosaAnnai.toggle(state, hidden + 20)
		SosaAnnai.toggle(state, hidden + 21)
		expect(SosaAnnai.toggle(state, hidden + 21 + FADE / 2)).toBe(true)
		expect(katachiOf(state, hidden + 21 + FADE / 2 + SHOW - 0.01)).toBe("Annai")
	end
)

test("次の出撃では、自動で出した表記を数え直して、また出撃の開始で出す", function()
	local state = SosaAnnai.new()
	SosaAnnai.start(state, 0, "Keyboard")
	SosaAnnai.setHyoki(state, 1, "Gamepad")
	SosaAnnai.stop(state)
	SosaAnnai.start(state, 100, "Gamepad")
	expect(state.kaisu).toBe(1)
	expect(state.riyu).toBe("Shutsugeki")
	expect(katachiOf(state, 100)).toBe("Annai")
	expect(SosaAnnai.setHyoki(state, 120, "Keyboard")).toBe(true)
end)

test("薄くする秒数が 0 なら、ShowSeconds 秒たったらすぐ札にする", function()
	local params = { ShowSeconds = 3, FadeSeconds = 0 }
	local state = SosaAnnai.new()
	SosaAnnai.start(state, 0, "Keyboard", params)
	expect(SosaAnnai.viewOf(state, 2.9, params).koi).toBe(1)
	expect(SosaAnnai.viewOf(state, 3, params).fuda).toBe(true)
	expect(SosaAnnai.nextChangeOf(state, 0, params)).toBe(3)
	expect(SosaAnnai.nextChangeOf(state, 3, params)).toBe(nil)
end)

test(
	"HUD は操作の案内をいつも出さず、出撃の開始と表記の変化で出し、消えている間の「操作」の札とキーとボタンで出し直す",
	function()
		-- 常設の案内に戻さない（#182 の PM判断 10/21 09:50）
		local hud = testkit.readFile("src/client/Controllers/HUDController.luau") :: string
		expect(hud ~= nil).toBe(true)
		for _, word in
			{
				'Name = "SosaFuda"',
				"SosaAnnai.start(",
				"SosaAnnai.stop(",
				"SosaAnnai.setHyoki(",
				"SosaAnnai.toggle(",
				"InputController.sosaPressed:Connect(",
				"gui.fuda.Activated:Connect(",
			}
		do
			if not string.find(hud, word, 1, true) then
				error(`HUDController.luau に「{word}」が無い`)
			end
		end
		expect(string.find(hud, "gui.hint.Visible = not layout.active", 1, true)).toBe(nil)
		-- 出し直すキーとボタンは、戦闘の操作と同じ間だけ割り当てる
		local input = testkit.readFile("src/client/Controllers/InputController.luau") :: string
		expect(input ~= nil).toBe(true)
		expect(string.find(input, 'bindPress("Sosa", InputMap.Sosa,', 1, true) ~= nil).toBe(true)
		expect(string.find(input, '"Ougi", "Sosa" }', 1, true) ~= nil).toBe(true)
	end
)
