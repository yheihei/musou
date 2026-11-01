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

-- 体を組むサービスの書き方を読んで確かめる（Roblox の API を使うので require しない）
local function readSource(path: string): string
	local source = testkit.readFile(path)
	if not source then
		error(`{path} を読めない`)
	end
	return source
end

test(
	"イベントシーンの役者の雛形は、組み終えた骨の体を待たずに引き、組み終えたら骨の体に替える（#139）",
	function()
		local karada = readSource("src/server/Services/KaradaService.luau")
		expect(string.find(karada, "function KaradaService.readyBodyOf(", 1, true) ~= nil).toBe(true)
		expect(string.find(karada, "assembledEvent:Fire(id)", 1, true) ~= nil).toBe(true)

		local event = readSource("src/server/Services/EventSceneService.luau")
		-- 組んでいる途中でも待たない（待つと、その間に流したイベントシーンで役者の雛形が無い）
		expect(string.find(event, "KaradaService.readyBodyOf(characterId)", 1, true) ~= nil).toBe(true)
		expect(string.find(event, "KaradaService.bodyOf(", 1, true)).toBe(nil)
		-- EventSceneService.start は KaradaService.start より先に呼ばれるので、組み終えた知らせで替える
		expect(string.find(event, "KaradaService.assembled:Connect(useBoneBody)", 1, true) ~= nil).toBe(true)
		-- 骨の体には ApplyDescription を当てない（HipHeight を書き換える）。名札と武器は付ける
		expect(string.find(event, "ApplyDescription(", 1, true)).toBe(nil)
		expect(string.find(event, "Appearance.attachNameTag(model, characterId)", 1, true) ~= nil).toBe(true)
		expect(string.find(event, "Appearance.attachBuki(model, characterId)", 1, true) ~= nil).toBe(true)
	end
)

test("下忍のクランの型紙の ID は Genin とクランの ID（#142）", function()
	expect(Karada.geninIdOf("Iga")).toBe("GeninIga")
	expect(Karada.geninIdOf("Fuma")).toBe("GeninFuma")
end)
