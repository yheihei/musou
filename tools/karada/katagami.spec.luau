--!strict
-- 骨の体の型紙を組む道具（katagami.luau）と、書き出した刃の型紙（assets/karada/Jin.rbxmx）の検査（#139）
local roblox = require("@lune/roblox")
local Karada = require("../../src/shared/Karada")
local Katagami = require("./katagami")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect
local Instance, Vector3, CFrame, Content = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Content

local SCALE = 5 / 170

-- 取り込んで縮めたモデルの代わり。char1（MeshPart）の下に Hips → Spine と Head の骨を持ち、180 度回して置く
local function fakePlace(): (any, any)
	local workspace = Instance.new("Folder")
	local model = Instance.new("Model")
	model.Name = "Jin"
	local part = Instance.new("MeshPart")
	part.Name = "char1"
	part.Size = Vector3.new(144, 170, 62) * SCALE
	part.CFrame = CFrame.new(-12, 4.5, -12) * CFrame.Angles(0, math.pi, 0)
	part.MeshContent = Content.fromUri("rbxassetid://111")
	part.TextureContent = Content.fromUri("rbxassetid://222")
	part.Parent = model
	local hips = Instance.new("Bone")
	hips.Name = "Hips"
	hips.CFrame = CFrame.new(0, -0.5, 0.1) * CFrame.Angles(0.1, 0, 0)
	hips.Parent = part
	local spine = Instance.new("Bone")
	spine.Name = "Spine"
	spine.CFrame = CFrame.new(0, 0.2, 0)
	spine.Parent = hips
	local head = Instance.new("Bone")
	head.Name = "Head"
	head.CFrame = CFrame.new(0, 1, 0)
	head.Parent = part
	local saves = Instance.new("ObjectValue")
	saves.Name = "AnimSaves"
	saves.Parent = model
	model.Parent = workspace
	model.Scale = SCALE
	local game = {
		GetService = function(_, name: string)
			assert(name == "Workspace", name)
			return workspace
		end,
	}
	return game, model
end

-- 骨の CFrame は少し丸めて持つので（0.2 が 0.199997）、縮尺で割った後は 1e-3 まで許す
local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-3
end

test(
	"型紙は縮める前の大きさで、骨の位置を取り込み縮尺で割り、向きは取り込んだまま",
	function()
		local game = fakePlace()
		local model, summary = Katagami.build(game, "Jin", "Jin")
		expect(model.Name).toBe("Jin")
		expect(model:GetAttribute(Karada.MESH_ATTRIBUTE)).toBe("rbxassetid://111")
		expect(model:GetAttribute(Karada.TEXTURE_ATTRIBUTE)).toBe("rbxassetid://222")
		expect(near(model:GetAttribute(Karada.SCALE_ATTRIBUTE), SCALE)).toBe(true)
		local holder = model:FindFirstChild("char1")
		expect(holder.ClassName).toBe("Part")
		expect(holder.Transparency).toBe(1)
		expect(holder.Anchored).toBe(true)
		expect(holder.CanCollide).toBe(false)
		expect(model.PrimaryPart).toBe(holder)
		expect(near(holder.Size.Y, 170)).toBe(true)
		-- 足もとが原点、向きは 180 度回したまま
		expect(near(holder.CFrame.Position.Y, 85)).toBe(true)
		expect(near(holder.CFrame.LookVector.Z, 1)).toBe(true)
		local hips = holder:FindFirstChild("Hips")
		expect(near(hips.CFrame.Position.Y, -0.5 / SCALE)).toBe(true)
		expect(near(hips.CFrame.Position.Z, 0.1 / SCALE)).toBe(true)
		expect(near(hips.CFrame.LookVector.Y, math.sin(0.1))).toBe(true)
		expect(near(hips:FindFirstChild("Spine").CFrame.Position.Y, 0.2 / SCALE)).toBe(true)
		expect(holder:FindFirstChild("Head") ~= nil).toBe(true)
		expect(summary.bones).toBe(3)
		expect(#summary.missing).toBe(19)
		expect(model:FindFirstChild("AnimSaves")).toBe(nil)
	end
)

test("縮めていないモデルとメッシュの無いモデルは組まない", function()
	local game, model = fakePlace()
	model.Scale = 1
	expect(function()
		Katagami.build(game, "Jin", "Jin")
	end).toThrow()
	local game2, model2 = fakePlace()
	model2.char1.MeshContent = Content.none
	expect(function()
		Katagami.build(game2, "Jin", "Jin")
	end).toThrow()
	expect(function()
		Katagami.build(game2, "Torika", "Torika")
	end).toThrow()
end)

test("rbxmx に書いて読み直しても、Attribute・骨・PrimaryPart が残る", function()
	local game = fakePlace()
	local model = Katagami.build(game, "Jin", "Jin")
	local back = roblox.deserializeModel(Katagami.serialize(model))[1]
	expect(back:GetAttribute(Karada.MESH_ATTRIBUTE)).toBe("rbxassetid://111")
	expect(back.PrimaryPart and back.PrimaryPart.Name).toBe("char1")
	expect(near(back.char1.Hips.Spine.CFrame.Position.Y, 0.2 / SCALE)).toBe(true)
end)

test(
	"書き出した刃の型紙は、骨 23 本で R15 の関節 22 本がそろい、縮めると高さ 5",
	function()
		local text = testkit.readFile("assets/karada/Jin.rbxmx")
		expect(text ~= nil).toBe(true)
		local model = roblox.deserializeModel(text :: string)[1]
		expect(model.Name).toBe("Jin")
		local holder = model:FindFirstChild(Karada.PART)
		expect(holder.ClassName).toBe("Part")
		local names = {}
		for _, bone in holder:GetDescendants() do
			if bone.ClassName == "Bone" then
				table.insert(names, bone.Name)
			end
		end
		expect(#names).toBe(23)
		local _, missing = Karada.jointsOf(names)
		expect(#missing).toBe(0)
		local scale = model:GetAttribute(Karada.SCALE_ATTRIBUTE)
		expect(near(holder.Size.Y * scale, 5)).toBe(true)
		expect(string.match(model:GetAttribute(Karada.MESH_ATTRIBUTE), "^rbxassetid://%d+$") ~= nil).toBe(true)
		expect(string.match(model:GetAttribute(Karada.TEXTURE_ATTRIBUTE), "^rbxassetid://%d+$") ~= nil).toBe(true)
	end
)
