--!strict
-- 草で地面の縁が欠けないよう、敵の予兆の外周だけを画面へ投影する（#535）。
-- 扇も最初の棒を基準に 1 本の線にする。部品を追うので、溜め中の向き直りにも付いていく。
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local YochoMitame = require(game:GetService("ReplicatedStorage").Shared.YochoMitame)

local YochoTemae = {}
local gui = Instance.new("ScreenGui")
gui.Name = "YochoTemae"
gui.DisplayOrder = -1
-- Camera.ViewportSize はノッチを除いた範囲なので、原点をそこにそろえる（None だとノッチの幅だけ左へずれる）。線はノッチの側まで出す
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.ClipToDeviceSafeArea = false
gui.ResetOnSpawn = false

type Sen = { path: Path2D, ten: { Vector3 }, haba: number }
local list: { [BasePart]: Sen } = {}
local connection: RBXScriptConnection? = nil

-- 部品の座標での外周。扇の棒は中央が原点で、先端は -Z 側。
local function tenOf(part: BasePart, katachi: string): { Vector3 }?
	local x, z = part.Size.X / 2, part.Size.Z / 2
	if katachi == YochoMitame.KATACHI_ITA then
		return { Vector3.new(-x, 0, -z), Vector3.new(x, 0, -z), Vector3.new(x, 0, z), Vector3.new(-x, 0, z) }
	end
	local ten: { Vector3 } = {}
	local center, radius, angle = Vector3.zero, x, 360
	if katachi == YochoMitame.KATACHI_BO then
		local ogi = part:GetAttribute(YochoMitame.OGI_ATTRIBUTE)
		if typeof(ogi) ~= "number" then
			return nil
		end
		center, radius, angle = Vector3.new(0, 0, z), 2 * z, ogi
		table.insert(ten, center)
	end
	local kazu = math.max(1, math.ceil(angle / 10))
	for i = 0, if angle == 360 then kazu - 1 else kazu do
		local a = math.rad(angle * i / kazu)
		table.insert(ten, center - Vector3.new(math.sin(a), 0, math.cos(a)) * radius)
	end
	return ten
end

local function egaku()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local viewport = camera.ViewportSize
	local scale = viewport.Y / (2 * math.tan(math.rad(camera.FieldOfView) / 2))
	for part, sen in list do
		local cf = camera.CFrame:ToObjectSpace(part.CFrame)
		local path = sen.path
		-- 遠くの戦いに線を足さない。近くでも体を隠さない細さに留める。
		local futosa = sen.haba * scale / math.max(1, cf.Position.Magnitude)
		if futosa < 1 or cf.Position.Z > part.Size.Magnitude then
			path.Visible = false
			continue
		end
		local points = {}
		local function put(p: Vector3)
			table.insert(
				points,
				Path2DControlPoint.new(
					UDim2.fromOffset(viewport.X / 2 - p.X * scale / p.Z, viewport.Y / 2 + p.Y * scale / p.Z)
				)
			)
		end
		-- カメラの後ろへ回った辺を手前で切り、画面を横切る反転した線を出さない
		local a = cf * sen.ten[#sen.ten]
		local near = camera.NearPlaneZ
		for _, ten in sen.ten do
			local b = cf * ten
			if (a.Z < near) ~= (b.Z < near) then
				put(a:Lerp(b, (near - a.Z) / (b.Z - a.Z)))
			end
			if b.Z < near then
				put(b)
			end
			a = b
		end
		path.Visible = #points >= 3
		if path.Visible then
			path.Thickness = math.min(futosa, math.clamp(viewport.Y / 240, 2, 5))
			path:SetControlPoints(points)
		end
	end
end

function YochoTemae.ateru(part: BasePart, katachi: string, iro: Color3, haba: number)
	local sen = list[part]
	if sen then
		sen.haba = haba
		return
	end
	local ten = tenOf(part, katachi)
	if not ten then
		return
	end
	if not connection then
		gui.Parent = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		connection = RunService.PreRender:Connect(egaku)
	end
	local path = Instance.new("Path2D")
	path.Name = "YochoFuchi"
	path.Closed = true
	path.Color3 = iro
	path.Parent = gui
	list[part] = { path = path, ten = ten, haba = haba }
end

function YochoTemae.kesu(part: BasePart)
	local sen = list[part]
	if sen then
		sen.path:Destroy()
		list[part] = nil
		if connection and not next(list) then
			connection:Disconnect()
			connection = nil
		end
	end
end

return YochoTemae
