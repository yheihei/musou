--!strict
local ActionState = require("./ActionState")
local Characters = require("./Characters")
local Config = require("./Config")
local GuardCounter = require("./GuardCounter")
local Karada = require("./Karada")
local Kiseki = require("./Kiseki")
local Motions = require("./Motions")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local v = vector.create

local SHURIKEN = Config.Bukishu.Shuriken

-- 武器種のタイムラインの並び（通常攻撃の段とチャージ攻撃の C）。名前は行動の名前
local ITEMS = { "Attack", "ChargeKogeki" }

local function hitsOf(timeline: ActionState.Timeline): { Config.HitDef }
	return timeline.Hits or {}
end

test(
	"見た目 Kiseki は手裏剣セットの斬る・蹴る技（1・2・4・6段目、C1〜C3）の判定に全部付き、ほかの技には付かない",
	function()
		local expected = { Attack = { 1, 2, 4, 6 }, ChargeKogeki = { 1, 2, 3 } }
		for _, action in ITEMS do
			local list = (SHURIKEN :: any)[action] :: { ActionState.Timeline }
			for step, timeline in list do
				local kiseki = 0
				for _, hit in hitsOf(timeline) do
					if hit.Mitame == "Kiseki" then
						kiseki += 1
						-- 飛び道具（直線）には付けない
						expect(hit.Shape.Kind ~= "Line").toBe(true)
					end
				end
				local want = table.find(expected[action], step) ~= nil
				expect(kiseki).toBe(if want then #hitsOf(timeline) else 0)
			end
		end
		for _, hit in hitsOf(SHURIKEN.JumpAttack) do
			expect(hit.Mitame).toBe(nil)
		end
	end
)

test(
	"刀を振る武器種は、どの判定にも見た目があり（仮の板を出さない）、球は衝撃の輪、ほかは軌跡と弧（#141）",
	function()
		for bukishu, set in Config.Bukishu do
			if bukishu == "Shuriken" or bukishu == "Doku" then
				continue
			end
			for _, action in ITEMS do
				for _, timeline in (set :: any)[action] :: { ActionState.Timeline } do
					local kiseki = 0
					for _, hit in hitsOf(timeline) do
						expect(hit.Mitame ~= nil).toBe(true)
						expect(hit.Shape.Kind ~= "Line").toBe(true)
						if hit.Mitame == "Shogeki" then
							expect(hit.Shape.Kind).toBe("Sphere")
						else
							expect(hit.Mitame).toBe("Kiseki")
							kiseki += 1
						end
					end
					-- どの技も、振っている刃の軌跡と弧を出す
					expect(kiseki > 0).toBe(true)
				end
			end
			-- ジャンプ攻撃は着地の衝撃の輪
			local jump = hitsOf(set.JumpAttack)
			expect(#jump).toBe(1)
			expect(jump[1].Mitame).toBe("Shogeki")
			expect(jump[1].Shape.Kind).toBe("Sphere")
		end
	end
)

test("軌跡を引く手足の表は、見た目 Kiseki の付いた技と同じ並び", function()
	for bukishu, set in Config.Bukishu do
		for _, action in ITEMS do
			local list = (set :: any)[action] :: { ActionState.Timeline }
			for step, timeline in list do
				local hasKiseki = false
				for _, hit in hitsOf(timeline) do
					hasKiseki = hasKiseki or hit.Mitame == "Kiseki"
				end
				local teashi = Kiseki.teashiOf(bukishu, action, step)
				expect(teashi ~= nil).toBe(hasKiseki)
				if teashi then
					expect(#teashi > 0).toBe(true)
					for _, name in teashi do
						expect(Kiseki.KANSETSU[name] ~= nil).toBe(true)
					end
				end
			end
		end
	end
	-- 表の武器種と行動も Config にある（ガードカウンターは段 GuardCounter.STEP の1つだけで、判定に Kiseki が付く）
	for bukishu, actions in Kiseki.TEASHI do
		expect(Config.Bukishu[bukishu] ~= nil).toBe(true)
		for action, steps in actions do
			if action == GuardCounter.ACTION then
				for step in steps do
					expect(step).toBe(GuardCounter.STEP)
				end
				for _, hit in hitsOf(Config.GuardCounter.Timeline) do
					expect(hit.Mitame).toBe("Kiseki")
				end
				continue
			end
			local list = (Config.Bukishu[bukishu] :: any)[action] :: { ActionState.Timeline }
			for step in steps do
				expect(list[step] ~= nil).toBe(true)
			end
		end
	end
end)

test("ガードカウンターはどの武器種も表で引く（段は無くてよい）", function()
	expect(Kiseki.teashiOf("Shuriken", GuardCounter.ACTION, nil)).toEqual({ "RightHand" })
	expect(Kiseki.teashiOf("Katana", GuardCounter.ACTION, nil)).toEqual({ "RightHand" })
	local jin = Kiseki.of("Jin", GuardCounter.ACTION, nil, nil)
	expect(jin ~= nil).toBe(true)
	if jin then
		-- 返しの判定（0.05 秒）の MAE 秒前（行動の開始より前にしない）から、持続の終わりと判定の ATO 秒後の遅い方まで
		expect(jin.mado.from).toBeNear(0)
		expect(jin.mado.to).toBeNear(math.max(0.05 + 0.08, 0.05 + Kiseki.ATO))
	end
	expect((Kiseki.of("Sekishusai", GuardCounter.ACTION, nil, nil) :: Kiseki.Yotei).teashi).toEqual({ "RightHand" })
end)

test("C4 は煙玉（Kemuri）、C6 の締めの球は衝撃（Shogeki）で、どちらも球", function()
	local c4 = hitsOf(SHURIKEN.ChargeKogeki[4])
	expect(#c4).toBe(1)
	expect(c4[1].Mitame).toBe("Kemuri")
	expect(c4[1].Shape.Kind).toBe("Sphere")
	local c6 = hitsOf(SHURIKEN.ChargeKogeki[6])
	expect(c6[#c6].Mitame).toBe("Shogeki")
	expect(c6[#c6].Shape.Kind).toBe("Sphere")
	-- 手裏剣セットのほかの技に Kemuri と Shogeki は無く、Kemuri は手裏剣セットだけ
	local count = 0
	for bukishu, set in Config.Bukishu do
		for _, action in ITEMS do
			for _, timeline in (set :: any)[action] :: { ActionState.Timeline } do
				for _, hit in hitsOf(timeline) do
					if bukishu == "Shuriken" and (hit.Mitame == "Kemuri" or hit.Mitame == "Shogeki") then
						count += 1
					elseif hit.Mitame == "Kemuri" and bukishu ~= "Doku" then
						error(`{bukishu} に煙玉の見た目がある`, 0)
					end
				end
			end
		end
	end
	expect(count).toBe(2)
end)

test(
	"出す間は、一番早い判定の MAE 秒前から、持続の終わりと最後の判定の ATO 秒後の遅い方まで",
	function()
		-- 1段目は 0.05 秒の判定なので開始から（開始より前にはしない）、判定の ATO 秒後まで（持続の終わり 0.13 秒より遅い）
		local mado1 = Kiseki.madoOf(SHURIKEN.Attack[1], SHURIKEN.Attack[1]) :: Kiseki.Mado
		expect(mado1.from).toBe(0)
		expect(mado1.to).toBeNear(0.05 + Kiseki.ATO)
		expect(mado1.to > 0.13).toBe(true)
		-- C1 は 0.18 秒の判定の MAE 秒前から
		local c1 = Kiseki.madoOf(SHURIKEN.ChargeKogeki[1], SHURIKEN.ChargeKogeki[1]) :: Kiseki.Mado
		expect(c1.from).toBeNear(0.18 - Kiseki.MAE)
		expect(c1.to).toBeNear(0.18 + Kiseki.ATO)
		-- C3 は蹴り上げ（0.14）の前から、3回の追い打ちを含む持続の終わり 0.64 秒まで（最後の判定 0.5 の ATO 秒後より遅い）
		local c3 = Kiseki.madoOf(SHURIKEN.ChargeKogeki[3], SHURIKEN.ChargeKogeki[3]) :: Kiseki.Mado
		expect(c3.from).toBeNear(0.14 - Kiseki.MAE)
		expect(c3.to).toBeNear(0.64)
		-- どの技も行動の終わりは越えない
		for step, teashi in Kiseki.TEASHI.Shuriken.Attack do
			expect(#teashi > 0).toBe(true)
			local timeline = SHURIKEN.Attack[step]
			local mado = Kiseki.madoOf(timeline, timeline) :: Kiseki.Mado
			expect(mado.from < mado.to).toBe(true)
			expect(mado.to <= ActionState.duration(timeline)).toBe(true)
		end
		-- 手裏剣を投げる3段目には出さない
		expect(Kiseki.madoOf(SHURIKEN.Attack[3], SHURIKEN.Attack[3])).toBe(nil)
	end
)

test("攻撃の速さで行動が伸びると、出す間も MAE も同じ倍率で伸びる", function()
	local base = SHURIKEN.ChargeKogeki[1]
	local yotei = Kiseki.of("Jin", "ChargeKogeki", 1, ActionState.duration(base) * 2) :: Kiseki.Yotei
	expect(yotei.mado.from).toBeNear((0.18 - Kiseki.MAE) * 2)
	expect(yotei.mado.to).toBeNear((0.18 + Kiseki.ATO) * 2)
	expect(yotei.teashi).toEqual({ "RightFoot" })
end)

test(
	"刃と酉花は武器種ごとの手足に引き、判定の無い行動と知らないキャラクターには引かない",
	function()
		local jin = Kiseki.of("Jin", "Attack", 6, nil) :: Kiseki.Yotei
		expect(jin.teashi).toEqual({ "RightHand", "LeftHand" })
		local torika = Kiseki.of("Torika", "Attack", 6, nil) :: Kiseki.Yotei
		expect(torika.teashi).toEqual({ "RightHand" })
		expect(Kiseki.of("Jin", "ChargeKogeki", 3, nil) ~= nil).toBe(true)
		expect(Kiseki.of("Jin", "Attack", 3, nil)).toBe(nil)
		expect(Kiseki.of("Jin", "ChargeKogeki", 4, nil)).toBe(nil)
		expect(Kiseki.of("Jin", "JumpAttack", nil, nil)).toBe(nil)
		expect(Kiseki.of("Jin", "Guard", nil, nil)).toBe(nil)
		expect(Kiseki.of("Sekishusai", "JumpAttack", nil, nil)).toBe(nil)
		expect(Kiseki.of("Nobody", "Attack", 1, nil)).toBe(nil)
	end
)

test("手足の関節は R15 の Attachment と骨の体の骨の名前に引ける", function()
	expect(Kiseki.r15AttachmentOf("RightWrist")).toBe("RightWristRigAttachment")
	for _, kansetsu in Kiseki.KANSETSU do
		expect(Kiseki.boneOf(kansetsu.uchi) ~= nil).toBe(true)
		expect(Kiseki.boneOf(kansetsu.soto) ~= nil).toBe(true)
		expect(kansetsu.uchiWariai < kansetsu.sotoWariai).toBe(true)
	end
	expect(Kiseki.boneOf(Kiseki.KANSETSU.RightHand.soto)).toBe(Karada.JOINTS.RightWrist)
	expect(Kiseki.boneOf(Kiseki.KANSETSU.LeftFoot.uchi)).toBe("LeftLeg")
end)

test("帯の両端は、体の側の関節から先の関節への線の割合の所", function()
	local kansetsu = Kiseki.KANSETSU.RightHand
	local uchi, soto = Kiseki.hashiOf(v(0, 0, 0), v(0, -2, 0), kansetsu)
	expect(uchi.y).toBeNear(-2 * kansetsu.uchiWariai)
	expect(soto.y).toBeNear(-2 * kansetsu.sotoWariai)
	expect(uchi.x).toBe(0)
	expect(soto.z).toBe(0)
end)

-- 表 list の key の値を value にして fn を呼び、元に戻す
local function withMotion(list: any, key: any, value: number, fn: () -> ())
	local saved = list[key]
	list[key] = value
	local ok, err = pcall(fn)
	list[key] = saved
	if not ok then
		error(err, 0)
	end
end

test(
	"手足を動かすモーションの有無は体ごとの ID で決め、ID が 0 の体（R15 の体の手裏剣セット）は軌跡を引かず仮の板にする",
	function()
		-- 骨の体の刃は12項目とも公開した ID があるので、斬る・蹴る技は軌跡
		for action, steps in Kiseki.TEASHI.Shuriken do
			for step in steps do
				expect(Kiseki.ugokuOf(nil, "Jin", action, step, "Bone")).toBe(
					Motions.forAction("Jin", action, step, "Bone") > 0
				)
				expect(Kiseki.ugokuOf(nil, "Jin", action, step, "Bone")).toBe(true)
				-- R15 の体（酉花と、骨の体を読めなかった刃）は R15 の体の ID で決め、骨の体の ID に代えない
				for _, id in { "Jin", "Torika" } do
					expect(Kiseki.ugokuOf(nil, id, action, step, "R15")).toBe(
						Motions.forAction(id, action, step, "R15") > 0
					)
				end
			end
		end
		-- 2026-10-30 は R15 の体の手裏剣セットの攻撃のモーションがどれも 0 で、酉花の斬る・蹴る技は仮の板
		withMotion(Motions.Bukishu.Doku.Attack, 1, 0, function()
			expect(Kiseki.ugokuOf(nil, "Torika", "Attack", 1, "R15")).toBe(false)
			-- R15 の体にモーションが入れば、自動で軌跡に替わる
			withMotion(Motions.Bukishu.Doku.Attack, 1, 101, function()
				expect(Kiseki.ugokuOf(nil, "Torika", "Attack", 1, "R15")).toBe(true)
			end)
		end)
		-- 骨の体の ID が 0 なら、骨の体でも仮の板
		withMotion(Motions.BoneBukishu.Shuriken.ChargeKogeki, 2, 0, function()
			expect(Kiseki.ugokuOf(nil, "Jin", "ChargeKogeki", 2, "Bone")).toBe(false)
		end)
	end
)

test(
	"刀セットは右手に引き、骨の体は公開したモーションで軌跡に、R15 の体は ID が 0 なので仮の板にする（#141）",
	function()
		local katana = "Sekishusai"
		expect((Characters.get(katana) :: Characters.Character).bukishu).toBe("Katana")
		for action, steps in Kiseki.TEASHI.Katana do
			for step, teashi in steps do
				expect(teashi).toEqual({ "RightHand" })
				expect(Kiseki.ugokuOf(nil, katana, action, step, "Bone")).toBe(true)
				expect(Kiseki.ugokuOf(nil, katana, action, step, "R15")).toBe(false)
			end
		end
		-- 刀セットのガードカウンターは1段目のモーションを借り、軌跡は表で引く
		expect(Motions.chooseAction(nil, katana, "GuardCounter", nil, "Bone") ~= nil).toBe(true)
		expect(Kiseki.ugokuOf(nil, katana, "GuardCounter", nil, "Bone")).toBe(true)
		-- 骨の体の ID が 0 の項目は仮の板
		withMotion(Motions.BoneBukishu.Katana.Attack, 1, 0, function()
			expect(Kiseki.ugokuOf(nil, katana, "Attack", 1, "Bone")).toBe(false)
			expect(Kiseki.ugokuOf(nil, katana, "GuardCounter", nil, "Bone")).toBe(false)
		end)
		-- 表に無い技（ジャンプ攻撃）は、モーションがあっても軌跡の側にしない
		expect(Motions.chooseAction(nil, katana, "JumpAttack", nil, "Bone") ~= nil).toBe(true)
		expect(Kiseki.ugokuOf(nil, katana, "JumpAttack", nil, "Bone")).toBe(false)
	end
)

test(
	"金鬼の斬馬刀も右手に引き、骨の体は軌跡で、石舟斎と同じ手足の窓を攻撃の速さで伸ばす（#141）",
	function()
		for action, steps in Kiseki.TEASHI.Zanbato do
			for step, teashi in steps do
				expect(teashi).toEqual({ "RightHand" })
				expect(Kiseki.ugokuOf(nil, "KanaOni", action, step, "Bone")).toBe(true)
				expect(Kiseki.ugokuOf(nil, "KanaOni", action, step, "R15")).toBe(false)
			end
		end
		local base = Config.Bukishu.Zanbato.Attack[1]
		local yotei = Kiseki.of("KanaOni", "Attack", 1, ActionState.duration(base) / 0.8) :: Kiseki.Yotei
		expect(yotei.mado.to).toBeNear((base.Startup + Kiseki.ATO) / 0.8)
	end
)

test("窓口の SetMotion で差し替えた技は、ID が 0 の体でも手足が動くとみなす", function()
	withMotion(Motions.Bukishu.Shuriken.ChargeKogeki, 1, 0, function()
		local label = Motions.actionLabelOf("Torika", "ChargeKogeki", 1) :: string
		local tests: { [string]: Motions.MotionTest } = { [label] = { id = 507770239 } }
		expect(Kiseki.ugokuOf(tests, "Torika", "ChargeKogeki", 1, "R15")).toBe(true)
		-- 骨の体の差し替えは R15 の体に効かない
		local boneTests: { [string]: Motions.MotionTest } = { [Motions.testKeyOf(label, "Bone")] = { id = 507770239 } }
		expect(Kiseki.ugokuOf(boneTests, "Torika", "ChargeKogeki", 1, "R15")).toBe(false)
		-- 一時 ID だけの差し替えも流す
		local temp: { [string]: Motions.MotionTest } =
			{ [label] = { id = 0, content = "f25413323a93d8928c155abc5c7b6abd" } }
		expect(Kiseki.ugokuOf(temp, "Torika", "ChargeKogeki", 1, "R15")).toBe(true)
	end)
end)
