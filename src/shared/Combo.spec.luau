--!strict
local Characters = require("./Characters")
local Combo = require("./Combo")
local Config = require("./Config")
local Motions = require("./Motions")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local STEPS = 6
local RESET = 0.5

test("最初の通常攻撃は1段目", function()
	expect(Combo.count(Combo.new(), 10, STEPS, RESET) + 1).toBe(1)
end)

test("途切れる時間の内に押すと次の段に進む", function()
	local state = Combo.advance(2, 10, 0.3)
	expect(Combo.count(state, 10.3, STEPS, RESET)).toBe(2)
	expect(Combo.count(state, 10.8, STEPS, RESET)).toBe(2)
end)

test("キャンセル受付が始まってから途切れる時間を超えると1段目に戻る", function()
	local state = Combo.advance(2, 10, 0.3)
	expect(Combo.count(state, 10.81, STEPS, RESET)).toBe(0)
end)

test("最後の段の後は1段目に戻る", function()
	local state = Combo.advance(STEPS, 10, 0.7)
	expect(Combo.count(state, 10.7, STEPS, RESET)).toBe(0)
end)

test("1段目から6段目まで順に進み、7回目は1段目", function()
	local state = Combo.new()
	local t = 0
	local steps = {}
	for _ = 1, STEPS + 1 do
		local step = Combo.count(state, t, STEPS, RESET) + 1
		table.insert(steps, step)
		state = Combo.advance(step, t, 0.3)
		t += 0.3
	end
	expect(steps).toEqual({ 1, 2, 3, 4, 5, 6, 1 })
end)

test("通常攻撃を n 段出した後のチャージ攻撃は C(n+1)", function()
	expect(Combo.chargeIndex(Combo.new(), 10, STEPS, RESET)).toBe(1)
	for n = 1, 5 do
		local state = Combo.advance(n, 10, 0.3)
		expect(Combo.chargeIndex(state, 10.4, STEPS, RESET)).toBe(n + 1)
	end
end)

test("6段目の後と途切れた後のチャージ攻撃は C1", function()
	expect(Combo.chargeIndex(Combo.advance(6, 10, 0.7), 10.7, STEPS, RESET)).toBe(1)
	expect(Combo.chargeIndex(Combo.advance(3, 10, 0.3), 10.81, STEPS, RESET)).toBe(1)
end)

-- 武器種の技の定義

local function bukishuOf(characterId: string): Config.BukishuDef
	local character = Characters.get(characterId) :: Characters.Character
	return (Config.Bukishu :: any)[character.bukishu :: string]
end

test("どの武器種も通常攻撃は6段、チャージ攻撃は C1〜C6 の6つ", function()
	for _, bukishu in { "Shuriken", "Katana", "Zanbato" } do
		expect(#(Config.Bukishu :: any)[bukishu].Attack).toBe(6)
		expect(#(Config.Bukishu :: any)[bukishu].ChargeKogeki).toBe(6)
	end
end)

test(
	"手裏剣セットと刀セットではチャージ攻撃の中身が違い、手裏剣セットは飛び道具を使う",
	function()
		local function kinds(timeline: Config.ActionTimeline): string
			local list = {}
			for _, hit in timeline.Hits or {} do
				table.insert(list, hit.Shape.Kind)
			end
			return table.concat(list, ",")
		end
		local differs = 0
		local line = false
		for index, shuriken in Config.Bukishu.Shuriken.ChargeKogeki do
			if kinds(shuriken) ~= kinds(Config.Bukishu.Katana.ChargeKogeki[index]) then
				differs += 1
			end
			if string.find(kinds(shuriken), "Line") then
				line = true
			end
		end
		expect(differs > 0).toBe(true)
		expect(line).toBe(true)
	end
)

test("どの武器種にもジャンプ攻撃は無く、ジャンプはそのまま跳べる（#141）", function()
	for _, bukishu in { "Shuriken", "Katana", "Zanbato", "Doku" } do
		expect(((Config.Bukishu :: any)[bukishu] :: any).JumpAttack).toBe(nil)
		expect(((Motions.Bukishu :: any)[bukishu] :: any).JumpAttack).toBe(nil)
		expect(((Motions.BoneBukishu :: any)[bukishu] :: any).JumpAttack).toBe(nil)
	end
	expect(Config.Jump.Height > 0).toBe(true)
end)

test("C2 と C3 は打ち上げ、C1 と C4 は吹き飛ばす", function()
	for _, bukishu in { "Shuriken", "Katana", "Zanbato" } do
		local list = (Config.Bukishu :: any)[bukishu].ChargeKogeki :: { Config.ActionTimeline }
		expect((list[1].Hits :: { Config.HitDef })[1].Reaction).toBe("Knockback")
		expect((list[2].Hits :: { Config.HitDef })[1].Reaction).toBe("Launch")
		expect((list[3].Hits :: { Config.HitDef })[1].Reaction).toBe("Launch")
		expect((list[4].Hits :: { Config.HitDef })[1].Reaction).toBe("Knockback")
	end
end)

test("操作キャラクターはみな武器種の技を持つ", function()
	for id, character in Characters.definitions do
		if character.playable then
			expect(#bukishuOf(id).Attack > 0).toBe(true)
		end
	end
end)

test("手裏剣セットには飛び道具（直線）の段がある", function()
	local found = false
	for _, step in Config.Bukishu.Shuriken.Attack do
		for _, hit in step.Hits or {} do
			if hit.Shape.Kind == "Line" then
				found = true
			end
		end
	end
	expect(found).toBe(true)
end)
