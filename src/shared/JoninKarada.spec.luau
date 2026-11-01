--!strict
local JoninKarada = require("./JoninKarada")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test(
	"雛形の鍵は、R15 の仮の見た目なら軍とキャラクター ID、骨の体なら組んだ体の型紙の ID を足す",
	function()
		expect(JoninKarada.templateKeyOf("Tekigun", "ShikenJonin1", nil)).toBe("Tekigun/ShikenJonin1")
		expect(JoninKarada.templateKeyOf("Mikatagun", "Hayate", "Jin")).toBe("Mikatagun/Hayate:Jin")
		-- 代役を外す（R15）・替える（別の型紙）・自分の型紙を足す、のどれでも前の雛形と鍵が重ならない
		local keys = {
			JoninKarada.templateKeyOf("Mikatagun", "Hayate", nil),
			JoninKarada.templateKeyOf("Mikatagun", "Hayate", "Jin"),
			JoninKarada.templateKeyOf("Mikatagun", "Hayate", "Hayate"),
			JoninKarada.templateKeyOf("Tekigun", "Hayate", "Jin"),
		}
		local seen = {}
		for _, key in keys do
			expect(seen[key]).toBe(nil)
			seen[key] = true
		end
	end
)

test("骨の体の個体は、反応の外の生きた体だけ速さで待機と走りを選ぶ", function()
	-- 閾値 0.75、止まってから 0.3 秒で待機
	expect(JoninKarada.idoOf(nil, nil, true, 12, 0, 0.75, 0.3)).toBe("Run")
	expect(JoninKarada.idoOf(nil, nil, true, 0, 0, 0.75, 0.3)).toBe("Idle")
	-- 走りは、止まってから IdleDelay 秒たつまで続ける（下忍の個体と同じ）
	expect(JoninKarada.idoOf("Run", nil, true, 0, 0.1, 0.75, 0.3)).toBe("Run")
	expect(JoninKarada.idoOf("Run", nil, true, 0, 0.3, 0.75, 0.3)).toBe("Idle")
end)

test("反応の最中と倒れた骨の体は、型紙の姿にせず待機のまま", function()
	for _, kind in { "Flinch", "Air", "Down", "GetUp" } do
		expect(JoninKarada.idoOf("Run", kind, true, 20, 0, 0.75, 0.3)).toBe("Idle")
	end
	expect(JoninKarada.idoOf("Run", nil, false, 20, 0, 0.75, 0.3)).toBe("Idle")
	expect(JoninKarada.idoOf(nil, "Down", false, 0, 0, 0.75, 0.3)).toBe("Idle")
end)

test(
	"型の最中と反応の最中は、水平の速さを 0 へ寄せる（止まるときに滑らない）",
	function()
		local x, z = JoninKarada.yoseSakiOf(1, 0, 16, true, 10, 0.5)
		expect(x).toBe(0)
		expect(z).toBe(0)
	end
)

test("MoveDirection があれば、その向きの歩く速さへ寄せる", function()
	local x, z = JoninKarada.yoseSakiOf(0.6, -0.8, 10, false, 10, 0.5)
	expect(x).toBe(6)
	expect(z).toBe(-8)
end)

test(
	"MoveDirection が無ければ、向かう先に着いた体だけ 0 へ寄せ、遠ければ Humanoid に任せる",
	function()
		local x, z = JoninKarada.yoseSakiOf(0, 0, 16, false, 0.4, 0.5)
		expect(x).toBe(0)
		expect(z).toBe(0)
		-- MoveTo で歩く NPC の MoveDirection が書かれていなくても、歩きを止めない
		local fx, fz = JoninKarada.yoseSakiOf(0, 0, 16, false, 8, 0.5)
		expect(fx).toBe(nil)
		expect(fz).toBe(nil)
	end
)

-- 個体を出すサービスの書き方を読んで確かめる（Roblox の API を使うので require しない）
local function readSource(path: string): string
	local source = testkit.readFile(path)
	if not source then
		error(`{path} を読めない`)
	end
	return source
end

test(
	"上忍と首領の個体は、組み終えた骨の体を待たずに引き、写しに名札と武器を付けて雛形にする（#143）",
	function()
		local kotai = readSource("src/server/Services/JoninKotaiService.luau")
		-- 組むのを待たない（待つと出し入れが止まる）
		expect(string.find(kotai, "KaradaService.readyBodyOf(id)", 1, true) ~= nil).toBe(true)
		expect(string.find(kotai, "KaradaService.bodyOf(", 1, true)).toBe(nil)
		-- 雛形の鍵に組んだ体を足す（代役を替えるか外したら、次に出す個体から別の雛形）
		expect(
			string.find(kotai, "JoninKarada.templateKeyOf(gun, id, if body then body.Name else nil)", 1, true) ~= nil
		).toBe(true)
		-- 骨の体には ApplyDescription を当てない（HipHeight を書き換える）。名札と武器は付ける
		expect(string.find(kotai, "ApplyDescription(", 1, true)).toBe(nil)
		expect(string.find(kotai, "Appearance.attachNameTag(model, id)", 1, true) ~= nil).toBe(true)
		expect(string.find(kotai, "Appearance.attachBuki(model, id)", 1, true) ~= nil).toBe(true)
		-- 立っているところで倒れた骨の体は寝かせる（そのままだと HipHeight だけ地面へ沈む）
		expect(string.find(kotai, "Hanno.taoreNokosu(kotai.body", 1, true) ~= nil).toBe(true)
		-- 待機と移動と歩きの寄せは物理を進める前
		expect(string.find(kotai, "RunService.PreSimulation:Connect(", 1, true) ~= nil).toBe(true)

		local hanno = readSource("src/server/Combat/Hanno.luau")
		expect(string.find(hanno, "function Hanno.taoreNokosu(body: Body, now: number)", 1, true) ~= nil).toBe(true)
	end
)
