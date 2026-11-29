--!strict
-- 武器の見た目を Meshy のメッシュに差し替える（#210。決まりと値は Buki.luau の mitame）。
--
-- - 起動時に、Buki.mitame にある武器の ReplicatedStorage.Weapons のモデルへ、AssetService:CreateMeshPartAsync で作った
--   MeshPart を Handle に溶接し、Handle のほかの部品を外す。この後に写す武器（Appearance.luau）はメッシュの見た目になる
-- - Handle と、その中の握り（Grip）・軌跡（KisekiMoto・KisekiSaki）の Attachment は変えない。Handle は透明にして、メッシュの
--   柄の中に収まる大きさへ縮める（Attachment の位置は Handle の中心からなので動かない）
-- - メッシュを作れなかったら warn して、部品のモデルのままにする
-- - 結果はモデルの Attribute の Mitame に残す（"mesh" か "buhin: <理由>"。確認用）

local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Buki = require(ReplicatedStorage.Shared.Buki)

local BukiMitameService = {}

local ATTRIBUTE = "Mitame"

local function toVector3(v: vector): Vector3
	return Vector3.new(v.x, v.y, v.z)
end

local function sashikae(template: Model, id: string)
	local mitame = Buki.mitame[id]
	local okiba = Buki.mitameOkibaOf(id)
	local handle = template:FindFirstChild(Buki.HANDLE)
	if not okiba or not handle or not handle:IsA("BasePart") then
		error(`{Buki.HANDLE} が無い`, 0)
	end
	local part = AssetService:CreateMeshPartAsync(Content.fromUri(mitame.mesh), {
		CollisionFidelity = Enum.CollisionFidelity.Box,
		RenderFidelity = Enum.RenderFidelity.Precise,
	})
	part.Name = Buki.MITAME
	part.TextureContent = Content.fromUri(mitame.texture)
	part.Size = part.MeshSize * mitame.bairitsu
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	local oki = CFrame.fromMatrix(toVector3(okiba.ichi), toVector3(okiba.x), toVector3(okiba.y), toVector3(okiba.z))
	part.CFrame = handle.CFrame * oki
	local weld = Instance.new("Weld")
	weld.Part0 = handle
	weld.Part1 = part
	weld.C0 = oki
	weld.Parent = part
	-- ここまで来たら部品を外す（途中で失敗したら部品のまま）
	for _, child in template:GetChildren() do
		if child:IsA("BasePart") and child ~= handle then
			child:Destroy()
		end
	end
	handle.Transparency = 1
	handle.Size = Vector3.new(Buki.MITAME_HANDLE, Buki.MITAME_HANDLE, handle.Size.Z)
	part.Parent = template
end

function BukiMitameService.start()
	local folder = ReplicatedStorage:FindFirstChild(Buki.FOLDER)
	if not folder then
		return
	end
	for id in Buki.mitame do
		local template = folder:FindFirstChild(id)
		if not template or not template:IsA("Model") then
			continue
		end
		task.spawn(function()
			local ok, err = pcall(sashikae, template, id)
			if ok then
				template:SetAttribute(ATTRIBUTE, "mesh")
			else
				template:SetAttribute(ATTRIBUTE, `buhin: {tostring(err)}`)
				warn(
					`BukiMitameService: {id} のメッシュを作れず、部品のモデルのままにした: {tostring(
						err
					)}`
				)
			end
		end)
	end
end

return BukiMitameService
