--!strict
local ActionState = require("./ActionState")
local Characters = require("./Characters")
local Combo = require("./Combo")
local Config = require("./Config")
local Motions = require("./Motions")
local Stats = require("./Stats")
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

-- 通常攻撃の6段を続けて出したときの、1段目の開始から6段目の終わりまでの秒数
local function comboDuration(characterId: string): number
	local speed = (Stats.baseOf(characterId) :: Stats.Values).AttackSpeed
	local total = 0
	local steps = bukishuOf(characterId).Attack
	for index, step in steps do
		local timeline = ActionState.scale(step, speed)
		total += if index < #steps then timeline.CancelFrom else ActionState.duration(timeline)
	end
	return total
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

test("刃と石舟斎では判定の形が違う段がある", function()
	local jin = bukishuOf("Jin").Attack
	local sekishusai = bukishuOf("Sekishusai").Attack
	local differs = false
	for index, step in jin do
		local a = (step.Hits :: { Config.HitDef })[1].Shape
		local b = (sekishusai[index].Hits :: { Config.HitDef })[1].Shape
		if a.Kind ~= b.Kind then
			differs = true
		end
	end
	expect(differs).toBe(true)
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

test("金鬼の6段は石舟斎の6段より長くかかる", function()
	expect(comboDuration("KanaOni") > comboDuration("Sekishusai")).toBe(true)
end)

-- 判定の水平の届く距離（箱は奥行き、扇と球は半径）と、横の広がり（箱は幅、扇は半径と角度の幅、球は直径）
local function reachOf(shape: Config.ShapeDef): (number, number)
	if shape.Kind == "Box" then
		return shape.Range :: number, shape.Width :: number
	elseif shape.Kind == "Sector" then
		local radius, angle = shape.Radius :: number, shape.Angle :: number
		local half = math.rad(math.min(angle, 180) / 2)
		return radius, 2 * radius * math.sin(half)
	end
	return shape.Radius :: number, 2 * (shape.Radius :: number)
end

test(
	"金鬼の斬馬刀は、どの段も石舟斎の刀と同じかより遠くまで広く届き、発生は短くならず、1歩は 5 スタッドまでで、受付は刀より後（#141）",
	function()
		local katana, zanbato = Config.Bukishu.Katana, Config.Bukishu.Zanbato
		for _, kind in { "Attack", "ChargeKogeki" } do
			for step, timeline in (zanbato :: any)[kind] :: { Config.ActionTimeline } do
				local label = `Zanbato {kind} {step}`
				local base = ((katana :: any)[kind] :: { Config.ActionTimeline })[step]
				local range, width = reachOf((timeline.Hits :: { Config.HitDef })[1].Shape)
				local baseRange = reachOf((base.Hits :: { Config.HitDef })[1].Shape)
				-- 縦に叩く箱も幅 14 で、刀の細い突きや箱より広い
				if range < 13 or range < baseRange or width < 14 then
					error(`{label} の判定が狭い（奥行き {range}、幅 {width}）`, 0)
				end
				expect(timeline.Startup >= base.Startup).toBe(true)
				-- 前進は1歩を大きくした（#141）が、1歩は跳びかからない大きさまでで、前進を始める時刻は持続の終わりより前
				expect(timeline.Advance <= 5).toBe(true)
				expect((timeline.AdvanceFrom or 0) < timeline.Startup + timeline.Active).toBe(true)
				-- 受付は攻撃の速さで割る前の値で、刀より後で 2 倍まで（金鬼はこの上に 1.25 倍）。重い刃を振り抜いて止める分だけ遅い
				expect(timeline.CancelFrom >= base.CancelFrom).toBe(true)
				expect(timeline.CancelFrom <= base.CancelFrom * 2 + 1e-9).toBe(true)
				-- 倍率の合計は刀の 3 割増しまで（手数が少ない分を1回で補う）
				local function total(list: { Config.HitDef }): number
					local sum = 0
					for _, hit in list do
						sum += hit.Power * (hit.Repeat or 1)
					end
					return sum
				end
				if total(timeline.Hits :: { Config.HitDef }) > total(base.Hits :: { Config.HitDef }) * 1.3 + 1e-9 then
					error(`{label} の倍率の合計が刀より大きい`, 0)
				end
			end
		end
		expect(Stats.baseOf("KanaOni").AttackSpeed).toBe(0.8)
	end
)

test("技の判定は形ごとの寸法を持ち、持続の間に出て、受付は行動の中にある", function()
	local required = {
		Box = { "Range", "Width" },
		Sector = { "Radius", "Angle" },
		Sphere = { "Radius" },
		Line = { "Length", "Width", "Speed" },
		Ring = { "Radius" },
		Hemisphere = { "Radius" },
	}
	local all: { Config.ActionTimeline } = {}
	for _, bukishu in { "Shuriken", "Katana", "Zanbato" } do
		local set = (Config.Bukishu :: any)[bukishu] :: Config.BukishuDef
		for _, timeline in set.Attack do
			table.insert(all, timeline)
		end
		for _, timeline in set.ChargeKogeki do
			table.insert(all, timeline)
		end
	end
	for _, timeline in Config.Ougi.Timelines do
		table.insert(all, timeline)
	end
	for _, timeline in all do
		expect(timeline.CancelFrom <= ActionState.duration(timeline) + 1e-9).toBe(true)
		local hits = ActionState.hits(timeline)
		expect(#hits > 0).toBe(true)
		for _, scheduled in hits do
			-- 判定が出終わる前に次の行動を受け付けない
			expect(scheduled.at <= timeline.Startup + timeline.Active + 1e-9).toBe(true)
			expect(scheduled.at <= timeline.CancelFrom).toBe(true)
			for _, field in required[scheduled.hit.Shape.Kind] do
				expect(type((scheduled.hit.Shape :: any)[field])).toBe("number")
			end
		end
	end
end)
