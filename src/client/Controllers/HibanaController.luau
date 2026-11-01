--!strict
-- 命中の波紋（#49 の PM判断 2026-11-01 09:40。本人「敵に攻撃を与えた時の、線みたいなのが不自然」「光るのはいい」）。
-- サーバー（Combat/Vfx）が出す命中の光の Model（Hibana）と C4 の煙玉の Model（Kemuri）と上忍・首領の踏ん張りの Model（Funbari）の Attribute の Hamon（Config の
-- HibanaHade.Hamon の種類）と Ichi（芯の位置）を読み、自分の画面で、カメラへ向けた細い輪を素早く広げて消す。見た目だけで、
-- 判定と命中はサーバーが決める。新しい Remote は使わない。
--
-- - 輪は BillboardGui（大きさはスタッド）の中の丸い Frame の UIStroke で、Heartbeat ごとに半径・線の太さ・透明度を
--   HibanaHade.hamonOf に合わせる（減速しながら広がり、細くなって消える）。輪の中（Frame の背景）は出始めだけ淡く光って抜ける。
--   AlwaysOnTop にせず、体の向こうの輪は体に隠れる
-- - カメラから見てプレイヤー（カメラの Focus）より手前の輪は、プレイヤーの所に出したときの画面の大きさまで縮める
--   （HibanaHade.hamonChikaOf。2026-11-01 の Studio の群れの画で、カメラと刃の間の敵の締めの輪が画面の幅の半分を超えて
--   HUD を横切った）
-- - 台の Attachment は workspace.Terrain に置き、Heartbeat が止まっても消えるよう Debris にも渡す
-- - 確かめる用に、workspace の Folder の HibanaHamon（自分の画面にだけある）の Attribute に、出した輪の数（Kaisu）と最後の種類
--   （Shurui）を書く

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local HibanaHade = require(ReplicatedStorage.Shared.HibanaHade)

local HibanaController = {}

-- 波紋を書くサーバーの Model の名前（Combat/Vfx の HIBANA_NAME・KEMURI_NAME・FUNBARI_NAME）と、数を書く Folder の名前
local MOTO_NAMES = { Hibana = true, Kemuri = true, Funbari = true }
local FOLDER_NAME = "HibanaHamon"
-- Heartbeat が止まったときに消すまでの余り（秒）
local DEBRIS_AMARI = 0.2

type Wa = {
	dai: Attachment,
	gui: BillboardGui,
	maru: Frame,
	sen: UIStroke,
	hajime: number,
	def: Config.HamonDef,
}

local wa: { Wa } = {}
local folder: Folder? = nil
local kaisu = 0

local function folderOf(): Folder
	local current = folder
	if current and current.Parent then
		return current
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created:SetAttribute("Kaisu", kaisu)
	created.Parent = workspace
	folder = created
	return created
end

-- 輪の半径・線の太さ・透明度を、出してからの秒 t に合わせる
local function place(item: Wa, t: number)
	local hankei, futosa, toumei, naka = HibanaHade.hamonOf(item.def, t / item.def.Nokori)
	local camera = workspace.CurrentCamera
	if camera then
		local me = camera.CFrame.Position
		hankei = HibanaHade.hamonChikaOf(
			hankei,
			(item.dai.WorldPosition - me).Magnitude,
			(camera.Focus.Position - me).Magnitude
		)
	end
	item.gui.Size = UDim2.fromScale(hankei * 2, hankei * 2)
	item.sen.Thickness = futosa
	item.sen.Transparency = toumei
	item.maru.BackgroundTransparency = naka
end

-- 種類 def の波紋を、位置 ichi に出す
local function dasu(def: Config.HamonDef, ichi: Vector3)
	local dai = Instance.new("Attachment")
	dai.Name = "Hamon"
	dai.WorldPosition = ichi
	local gui = Instance.new("BillboardGui")
	gui.Adornee = dai
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.Brightness = def.Akarusa
	gui.ResetOnSpawn = false
	local iro = Color3.fromRGB(def.Iro[1], def.Iro[2], def.Iro[3])
	local maru = Instance.new("Frame")
	maru.Size = UDim2.fromScale(1, 1)
	maru.BackgroundColor3 = iro
	maru.BorderSizePixel = 0
	local kado = Instance.new("UICorner")
	kado.CornerRadius = UDim.new(0.5, 0)
	kado.Parent = maru
	local sen = Instance.new("UIStroke")
	sen.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	sen.Color = iro
	sen.Parent = maru
	maru.Parent = gui
	local item: Wa = { dai = dai, gui = gui, maru = maru, sen = sen, hajime = os.clock(), def = def }
	place(item, 0)
	gui.Parent = dai
	dai.Parent = workspace.Terrain
	Debris:AddItem(dai, def.Nokori + DEBRIS_AMARI)
	table.insert(wa, item)
end

local function onAdded(child: Instance)
	if not MOTO_NAMES[child.Name] or not child:IsA("Model") then
		return
	end
	local shurui = child:GetAttribute("Hamon")
	local ichi = child:GetAttribute("Ichi")
	if type(shurui) ~= "string" or typeof(ichi) ~= "Vector3" then
		return
	end
	local def = HibanaHade.hamonDefOf(shurui)
	if not def then
		return
	end
	dasu(def, ichi :: Vector3)
	kaisu += 1
	local current = folderOf()
	current:SetAttribute("Shurui", shurui)
	current:SetAttribute("Kaisu", kaisu)
end

local function update()
	if #wa == 0 then
		return
	end
	local now = os.clock()
	local nokori: { Wa } = {}
	for _, item in wa do
		local t = now - item.hajime
		if t >= item.def.Nokori or item.dai.Parent == nil then
			item.dai:Destroy()
		else
			place(item, t)
			table.insert(nokori, item)
		end
	end
	wa = nokori
end

function HibanaController.start()
	folderOf()
	workspace.ChildAdded:Connect(onAdded)
	RunService.Heartbeat:Connect(update)
end

return HibanaController
