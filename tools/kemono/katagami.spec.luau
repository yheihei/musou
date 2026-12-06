--!strict
-- 獣の体の型紙を組む道具（katagami.luau）と、書き出した狐火・管狐の型紙（assets/karada）の検査（#383 #384）
local roblox = require("@lune/roblox")
local Karada = require("../../src/shared/Karada")
local Katagami = require("./katagami")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-3
end

-- 取り込んだモデルの書き出しの代わり。根の骨は Y 軸で 180 度回り、子の骨は親より後ろに並ぶ
local function fakeDump(): Katagami.Dump
	return {
		meshparts = {
			{
				name = "Node1",
				meshId = "rbxassetid://111",
				colorMap = "rbxassetid://222",
				size = { 0.5, 1.2, 2 },
				cframe = { 0.01, 0.02, 0.03, 1, 0, 0, 0, 1, 0, 0, 0, 1 },
			},
		},
		bones = {
			{ name = "head", parent = "hips", cframe = { 0, 0.2, 0.3, 1, 0, 0, 0, 1, 0, 0, 0, 1 } },
			{ name = "root", parent = "Node1", cframe = { 0, -0.4, 0.1, -1, 0, 0, 0, 1, 0, 0, 0, -1 } },
			{ name = "hips", parent = "root", cframe = { 0, 0.3, -0.2, 1, 0, 0, 0, 1, 0, 0, 0, 1 } },
		},
	}
end

test(
	"型紙は縮める前の大きさで、骨を書き出しの親子と CFrame のまま写し、獣の体の印を付ける",
	function()
		local model, kazu = Katagami.build(fakeDump(), "KitsuneBi", 2.5)
		expect(kazu).toBe(3)
		expect(model.Name).toBe("KitsuneBi")
		expect(model:GetAttribute(Karada.MESH_ATTRIBUTE)).toBe("rbxassetid://111")
		expect(model:GetAttribute(Karada.TEXTURE_ATTRIBUTE)).toBe("rbxassetid://222")
		expect(model:GetAttribute(Karada.SCALE_ATTRIBUTE)).toBe(2.5)
		expect(model:GetAttribute(Karada.KEMONO_ATTRIBUTE)).toBe("KitsuneBi")
		local holder = model:FindFirstChild(Karada.PART)
		expect(holder.ClassName).toBe("Part")
		expect(model.PrimaryPart).toBe(holder)
		expect(holder.Transparency).toBe(1)
		expect(holder.Anchored).toBe(true)
		expect(holder.CanCollide).toBe(false)
		-- 足もとが原点
		expect(near(holder.Size.Y, 1.2)).toBe(true)
		expect(near(holder.CFrame.Position.Y, 0.6)).toBe(true)
		local root = holder:FindFirstChild("root")
		expect(near(root.CFrame.LookVector.Z, 1)).toBe(true)
		expect(near(root.CFrame.Position.Y, -0.4)).toBe(true)
		local head = root.hips.head
		expect(near(head.CFrame.Position.Z, 0.3)).toBe(true)
	end
)

test("縮尺は高さか前後の長さから決める", function()
	expect(near(Katagami.scaleOfTakasa(fakeDump(), 3), 2.5)).toBe(true)
	expect(near(Katagami.scaleOfNagasa(fakeDump(), 4), 2)).toBe(true)
end)

test("親の無い骨・メッシュの無い書き出しは組まない", function()
	local dump = fakeDump()
	dump.bones[1].parent = "nai"
	expect(function()
		Katagami.build(dump, "KitsuneBi", 2)
	end).toThrow()
	local dump2 = fakeDump()
	dump2.meshparts[1].meshId = ""
	expect(function()
		Katagami.build(dump2, "KitsuneBi", 2)
	end).toThrow()
end)

local function yomu(id: string): any
	local text = testkit.readFile(`assets/karada/{id}.rbxmx`)
	expect(text ~= nil).toBe(true)
	return roblox.deserializeModel(text :: string)[1]
end

local function honeOf(model: any): { [string]: any }
	local found = {}
	for _, bone in model:FindFirstChild(Karada.PART):GetDescendants() do
		if bone.ClassName == "Bone" then
			found[bone.Name] = bone
		end
	end
	return found
end

test("書き出した狐火の型紙は骨 46 本、縮めると高さ 3、頭は前（-Z）", function()
	local model = yomu("KitsuneBi")
	expect(model:GetAttribute(Karada.KEMONO_ATTRIBUTE)).toBe("KitsuneBi")
	local hone = honeOf(model)
	local kazu = 0
	for _ in hone do
		kazu += 1
	end
	expect(kazu).toBe(46)
	local holder = model:FindFirstChild(Karada.PART)
	local scale = model:GetAttribute(Karada.SCALE_ATTRIBUTE)
	expect(near(holder.Size.Y * scale, 3)).toBe(true)
	-- 頭の骨は尻尾の付け根より前（-Z）。根の骨は取り込みのまま Y 軸で 180 度回る
	local function ichi(bone: any): any
		local cframe = bone.CFrame
		local parent = bone.Parent
		while parent and parent.ClassName == "Bone" do
			cframe = parent.CFrame * cframe
			parent = parent.Parent
		end
		return (holder.CFrame * cframe).Position
	end
	expect(ichi(hone.head).Z < ichi(hone.tail_01).Z - 0.5).toBe(true)
	expect(near(hone.root.CFrame.LookVector.Z, 1)).toBe(true)
	expect(string.match(model:GetAttribute(Karada.MESH_ATTRIBUTE), "^rbxassetid://%d+$") ~= nil).toBe(true)
	expect(string.match(model:GetAttribute(Karada.TEXTURE_ATTRIBUTE), "^rbxassetid://%d+$") ~= nil).toBe(true)
end)

test(
	"書き出した管狐の型紙は骨 36 本で、縮めた前後の長さが狐火の 1.2 倍（本人 2026-12-07「管狐、あと1.2倍ぐらい」）",
	function()
		local kitsunebi = yomu("KitsuneBi")
		local model = yomu("Kudagitsune")
		expect(model:GetAttribute(Karada.KEMONO_ATTRIBUTE)).toBe("Kudagitsune")
		local kazu = 0
		for _ in honeOf(model) do
			kazu += 1
		end
		expect(kazu).toBe(36)
		local nagasa = model:FindFirstChild(Karada.PART).Size.Z * model:GetAttribute(Karada.SCALE_ATTRIBUTE)
		local kitsunebiNagasa = kitsunebi:FindFirstChild(Karada.PART).Size.Z
			* kitsunebi:GetAttribute(Karada.SCALE_ATTRIBUTE)
		expect(near(nagasa, kitsunebiNagasa * 1.2)).toBe(true)
	end
)

test("動きの表（Kemono.luau）が書く骨と尻尾の炎の骨は、どれも型紙にある", function()
	local Config = require("../../src/shared/Config")
	local Kemono = require("../../src/shared/Kemono")
	for id, hyo in Kemono.HYO do
		local hone = honeOf(yomu(id))
		for _, name in hyo.hone do
			if not hone[name] then
				error(`{id} の型紙に骨 {name} が無い`)
			end
		end
		expect(hone[Config.Kemono.AtamaHone] ~= nil).toBe(true)
		for _, name in Config.Kemono.Honoo.Hone[id] or {} do
			expect(hone[name] ~= nil).toBe(true)
		end
	end
end)
