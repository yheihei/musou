--!strict
local Karada = require("./Karada")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 刃のリグの骨（kensho/meshy-rig の写しの Workspace.Jin.char1 の下の 23 本）
local JIN_BONES = {
	"Hips",
	"Spine02",
	"Spine01",
	"Spine",
	"LeftShoulder",
	"LeftArm",
	"LeftForeArm",
	"LeftHand",
	"RightShoulder",
	"RightArm",
	"RightForeArm",
	"RightHand",
	"neck",
	"Head",
	"LeftUpLeg",
	"LeftLeg",
	"LeftFoot",
	"LeftToeBase",
	"RightUpLeg",
	"RightLeg",
	"RightFoot",
	"RightToeBase",
	"Armature",
}

test("R15 の関節 22 本を、別々の骨に対応づける", function()
	local count, seen = 0, {}
	for _, bone in Karada.JOINTS do
		count += 1
		expect(seen[bone]).toBe(nil)
		seen[bone] = true
	end
	expect(count).toBe(22)
end)

test("刃のリグの骨なら、22 本の関節がすべて見つかる", function()
	local found, missing = Karada.jointsOf(JIN_BONES)
	local count = 0
	for _ in found do
		count += 1
	end
	expect(count).toBe(22)
	expect(#missing).toBe(0)
	expect(found.Root).toBe("Hips")
	expect(found.HeadBase).toBe("Head")
end)

test("足りない骨は、関節の名前の順に並べて返す", function()
	local found, missing = Karada.jointsOf({ "Hips", "Head" })
	expect(found.Root).toBe("Hips")
	expect(found.Neck).toBe(nil)
	expect(#missing).toBe(20)
	-- Chest（Spine）が HeadBase の前、Neck（neck）が後
	expect(table.find(missing, "Spine") < table.find(missing, "neck")).toBe(true)
end)

test("HumanoidRootPart の中心は、足もとから HipHeight と根元の高さの半分だけ上", function()
	-- 高さ 5 の体、HipHeight 2、根元の高さ 2: 足もとは中心の 2.5 下、根元の中心は足もとの 3 上なので、中心の 0.5 上
	expect(Karada.rootLiftOf(5, 2, 2)).toBe(0.5)
	expect(Karada.rootLiftOf(4, 1, 2)).toBe(0)
end)
