--!strict
-- 骨の体の型紙（assets/karada/<キャラクター ID>.rbxmx）を、クリップ編集に取り込んだモデルから組む（#139）。
-- build.luau（Lune の道具）と katagami.spec.luau が読む。型紙の決まりは src/shared/Karada.luau。
--
-- - 取り込んだモデル（Studio でホーム > インポートし、ScaleTo で縮めたもの。kensho/meshy-rig の「取り込みの手順」）の
--   char1（MeshPart）から、メッシュとテクスチャの ID・取り込み縮尺（Model.Scale）・骨（名前・親・CFrame）を読む
-- - 型紙は縮める前の大きさ（Model.Scale 1）で組む。char1 は骨を持つだけの仮の Part（透明・固定・当たりなし）にし、
--   大きさと骨の位置を取り込み縮尺で割る。向きは取り込んだ char1 のまま、足もとを原点に置く
-- - メッシュ・テクスチャ・取り込み縮尺は型紙の Attribute に書く。サーバーが起動時に MeshPart を作って縮める（KaradaService）
-- - アニメーションの保存先（AnimSaves・RBX_ANIMSAVES）・AnimationController・InitialPoses は入れない

local roblox = require("@lune/roblox")

local Karada = require("../../src/shared/Karada")

local Instance, CFrame = roblox.Instance, roblox.CFrame

local Katagami = {}

export type Summary = {
	bones: number,
	missing: { string },
	scale: number,
	size: any,
	mesh: string,
	texture: string,
}

-- 骨 source の子の骨を、位置を scale で割って parent の下に写す
local function copyBones(source: any, parent: any, scale: number, names: { string })
	for _, child in source:GetChildren() do
		if child.ClassName == "Bone" then
			local cframe = child.CFrame
			local bone = Instance.new("Bone")
			bone.Name = child.Name
			bone.CFrame = CFrame.new(cframe.Position / scale) * (cframe - cframe.Position)
			bone.Parent = parent
			table.insert(names, child.Name)
			copyBones(child, bone, scale, names)
		end
	end
end

-- game（rbxl を読んだもの）の Workspace のモデル modelName から、キャラクター characterId の型紙を組んで、
-- 型紙（Model。親なし）とまとめを返す
function Katagami.build(game: any, modelName: string, characterId: string): (any, Summary)
	local source = game:GetService("Workspace"):FindFirstChild(modelName)
	assert(source and source.ClassName == "Model", `Workspace に {modelName} のモデルが無い`)
	local part = source:FindFirstChild(Karada.PART)
	assert(part and part.ClassName == "MeshPart", `{modelName} に {Karada.PART}（MeshPart）が無い`)
	local scale = source.Scale
	assert(
		scale > 0 and scale < 1,
		`{modelName} の Model.Scale が {scale}（取り込んで ScaleTo で縮めたモデルを渡す）`
	)
	local mesh = part.MeshContent.Uri
	local texture = part.TextureContent.Uri
	assert(type(mesh) == "string" and mesh ~= "", `{modelName} の {Karada.PART} にメッシュが無い`)

	local model = Instance.new("Model")
	model.Name = characterId
	model:SetAttribute(Karada.MESH_ATTRIBUTE, mesh)
	model:SetAttribute(Karada.TEXTURE_ATTRIBUTE, texture or "")
	model:SetAttribute(Karada.SCALE_ATTRIBUTE, scale)

	local size = part.Size / scale
	local holder = Instance.new("Part")
	holder.Name = Karada.PART
	holder.Size = size
	holder.CFrame = CFrame.new(0, size.Y / 2, 0) * (part.CFrame - part.CFrame.Position)
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanTouch = false
	holder.CanQuery = false
	holder.Transparency = 1
	holder.Parent = model
	model.PrimaryPart = holder

	local names = {}
	copyBones(part, holder, scale, names)
	local _, missing = Karada.jointsOf(names)
	return model,
		{
			bones = #names,
			missing = missing,
			scale = scale,
			size = size,
			mesh = mesh,
			texture = texture or "",
		}
end

-- 型紙を rbxmx（XML）の文字列にする
function Katagami.serialize(model: any): string
	return roblox.serializeModel({ model }, true)
end

return Katagami
