--!strict
-- 型の見た目で使うメッシュ（KataMesh.HYO）の元の MeshPart を、起動時に作って ReplicatedStorage に置く（#549。BukiMitameService と
-- 同じ作り方）。作れなかったら warn だけ出し、クライアントの描き手は部品で代える。まだ上げていない仮の ID（KataMesh.KARI）は作らない

local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KataMesh = require(ReplicatedStorage.Shared.KataMesh)

local KataMeshService = {}

function KataMeshService.start()
	local folder = Instance.new("Folder")
	folder.Name = KataMesh.FOLDER
	folder.Parent = ReplicatedStorage
	for name, def in KataMesh.HYO do
		if KataMesh.kariKa(def) then
			continue
		end
		task.spawn(function()
			local ok, err = pcall(function()
				local part = AssetService:CreateMeshPartAsync(Content.fromUri(def.mesh), {
					CollisionFidelity = Enum.CollisionFidelity.Box,
					RenderFidelity = Enum.RenderFidelity.Automatic,
				})
				part.Name = name
				part.TextureContent = Content.fromUri(def.texture)
				part.Size = part.MeshSize
				part.Anchored = true
				part.CanCollide = false
				part.CanQuery = false
				part.CanTouch = false
				part.CastShadow = false
				local bones: { [string]: Bone } = {}
				for _, hone in def.hone or {} do
					local bone = Instance.new("Bone")
					bone.Name = hone.na
					bone.CFrame = hone.cf
					bone.Parent = if hone.oya then bones[hone.oya] else part
					bones[hone.na] = bone
				end
				part.Parent = folder
			end)
			if not ok then
				warn(`KataMeshService: {name} のメッシュを作れなかった: {tostring(err)}`)
			end
		end)
	end
end

return KataMeshService
