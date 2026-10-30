--!strict
local ActionState = require("./ActionState")
local Config = require("./Config")
local Karada = require("./Karada")
local Kiseki = require("./Kiseki")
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
		for bukishu, set in Config.Bukishu do
			for _, action in ITEMS do
				local list = (set :: any)[action] :: { ActionState.Timeline }
				for step, timeline in list do
					local kiseki = 0
					for _, hit in hitsOf(timeline) do
						if hit.Mitame == "Kiseki" then
							kiseki += 1
							-- 飛び道具（直線）には付けない
							expect(hit.Shape.Kind ~= "Line").toBe(true)
						end
					end
					local want = bukishu == "Shuriken" and table.find(expected[action], step) ~= nil
					expect(kiseki).toBe(if want then #hitsOf(timeline) else 0)
				end
			end
			for _, hit in hitsOf(set.JumpAttack) do
				expect(hit.Mitame).toBe(nil)
			end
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
	-- 表の武器種と行動も Config にある
	for bukishu, actions in Kiseki.TEASHI do
		expect(Config.Bukishu[bukishu] ~= nil).toBe(true)
		for action, steps in actions do
			local list = (Config.Bukishu[bukishu] :: any)[action] :: { ActionState.Timeline }
			for step in steps do
				expect(list[step] ~= nil).toBe(true)
			end
		end
	end
end)

test("C4 は煙玉（Kemuri）、C6 の締めの球は衝撃（Shogeki）で、どちらも球", function()
	local c4 = hitsOf(SHURIKEN.ChargeKogeki[4])
	expect(#c4).toBe(1)
	expect(c4[1].Mitame).toBe("Kemuri")
	expect(c4[1].Shape.Kind).toBe("Sphere")
	local c6 = hitsOf(SHURIKEN.ChargeKogeki[6])
	expect(c6[#c6].Mitame).toBe("Shogeki")
	expect(c6[#c6].Shape.Kind).toBe("Sphere")
	-- ほかに Kemuri と Shogeki は無い
	local count = 0
	for _, set in Config.Bukishu do
		for _, action in ITEMS do
			for _, timeline in (set :: any)[action] :: { ActionState.Timeline } do
				for _, hit in hitsOf(timeline) do
					if hit.Mitame == "Kemuri" or hit.Mitame == "Shogeki" then
						count += 1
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
	"刃と酉花（同じ手裏剣セット）は同じ手足に引き、刀セットと判定の無い行動と知らないキャラクターには引かない",
	function()
		local jin = Kiseki.of("Jin", "Attack", 6, nil) :: Kiseki.Yotei
		expect(jin.teashi).toEqual({ "RightHand", "LeftHand" })
		local torika = Kiseki.of("Torika", "Attack", 6, nil) :: Kiseki.Yotei
		expect(torika.teashi).toEqual(jin.teashi)
		expect(Kiseki.of("Jin", "ChargeKogeki", 3, nil) ~= nil).toBe(true)
		expect(Kiseki.of("Jin", "Attack", 3, nil)).toBe(nil)
		expect(Kiseki.of("Jin", "ChargeKogeki", 4, nil)).toBe(nil)
		expect(Kiseki.of("Jin", "JumpAttack", nil, nil)).toBe(nil)
		expect(Kiseki.of("Jin", "Guard", nil, nil)).toBe(nil)
		expect(Kiseki.of("Sekishusai", "Attack", 1, nil)).toBe(nil)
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
