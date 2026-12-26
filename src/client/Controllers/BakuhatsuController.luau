--!strict
-- 秘計の爆破罠の、爆発した瞬間の現地の演出（#116 の PM判断 2026-10-24）。Remotes.NotifyBakuhatsu（サーバーの BakuhawanaService が
-- 爆発した瞬間に出撃メンバー全員へ1回送る。中身と見え方は ReplicatedStorage.Shared.BakuhatsuEnshutsu、秒と大きさは Config.luau の
-- Bakuhawana 節の Enshutsu）を受けて、爆発の中心の地面に、白金の閃光の玉と金の細い縦の柱・地面を拠点の範囲の端まで広がる朱の輪・
-- 中心の周りに低く膨らむ墨の煙を、自分の画面にだけ短く出す。
--
-- - 戦場の中にだけ描き、画面を覆う板やカットインは使わない（仕掛けた本人への墨帯のカットインは HikeiHakkaController）
-- - 部品は固定し、当たり判定・接触・空間クエリ（カメラの寄りを含む）・影から外す。見え方は Heartbeat で進め、消えきったら片付ける
-- - 輪は、短い板を円に並べて描く（地面に沿う平らな輪。中を塗らない）
-- - 確かめる用に、演出のフォルダ（workspace.BakuhatsuEnshutsu）の Attribute に、最後の拠点（SaigoKyoten）・輪の半径
--   （SaigoHankei）と、届いた回数（Kaisu。最後に書く）を書く

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BakuhatsuEnshutsu = require(ReplicatedStorage.Shared.BakuhatsuEnshutsu)
local Config = require(ReplicatedStorage.Shared.Config)

local BakuhatsuController = {}

-- 閃光の玉・縦の柱・輪・煙の色（HUD の白金・金・朱・墨に寄せる）
local SENKO_COLOR = Color3.fromRGB(255, 246, 220)
local HASHIRA_COLOR = Color3.fromRGB(255, 200, 80)
local WA_COLOR = Color3.fromRGB(240, 96, 32)
local KEMURI_COLOR = Color3.fromRGB(40, 34, 28)
-- 輪を描く板の数・厚み（スタッド）・隣の板と重ねる割合（継ぎ目を空けない）・地面から浮かせる高さ（スタッド）
local WA_KAZU = 32
local WA_ATSUSA = 0.3
local WA_KASANE = 1.08
local WA_UKI = 0.2
-- 部品の大きさの下限（スタッド。部品の大きさは 0 にできない）
local MIN_SIZE = 0.05

-- 出している演出1つ
type Dashite = {
	bakuhatsu: BakuhatsuEnshutsu.Bakuhatsu,
	startedAt: number,
	model: Model,
	senko: Part,
	hashira: Part,
	wa: { Part },
	kemuri: { Part },
}

local container: Folder
local dashite: { Dashite } = {}
local connection: RBXScriptConnection? = nil
local kaisu = 0

local function buhin(name: string, color: Color3, material: Enum.Material, shape: Enum.PartType, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = material
	part.Color = color
	part.Transparency = 1
	part.Size = Vector3.one * MIN_SIZE
	part.Parent = parent
	return part
end

-- 見え方 jotai を部品に当てる
local function apply(d: Dashite, jotai: BakuhatsuEnshutsu.Jotai)
	local e = Config.Bakuhawana.Enshutsu
	local b = d.bakuhatsu
	local ground = Vector3.new(b.x, b.y, b.z)

	local senko = jotai.senko
	d.senko.Transparency = if senko.mieru then senko.ususa else 1
	d.senko.Size = Vector3.one * math.max(senko.okisa, MIN_SIZE)
	d.senko.CFrame = CFrame.new(ground + Vector3.new(0, e.SenkoTakasa, 0))

	-- 円柱の軸（X）を縦にして、下の端を地面に付ける
	local hashira = jotai.hashira
	local takasa = math.max(hashira.takasa, MIN_SIZE)
	local futosa = math.max(hashira.futosa, MIN_SIZE)
	d.hashira.Transparency = if hashira.mieru then hashira.ususa else 1
	d.hashira.Size = Vector3.new(takasa, futosa, futosa)
	d.hashira.CFrame = CFrame.new(ground + Vector3.new(0, takasa / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))

	-- 輪の板は、長さ（Z）を円の接線に、幅（X）を中心からの向きにそろえる
	local wa = jotai.wa
	local hankei = math.max(wa.hankei, MIN_SIZE)
	local nagasa = math.max(2 * math.pi * hankei / WA_KAZU * WA_KASANE, MIN_SIZE)
	local waUsusa = if wa.mieru then wa.ususa else 1
	for index, part in d.wa do
		local angle = (index - 1) / WA_KAZU * 2 * math.pi
		local position = ground + Vector3.new(math.cos(angle) * hankei, WA_UKI, math.sin(angle) * hankei)
		local sessen = Vector3.new(-math.sin(angle), 0, math.cos(angle))
		part.Size = Vector3.new(e.WaHaba, WA_ATSUSA, nagasa)
		part.CFrame = CFrame.lookAt(position, position + sessen)
		part.Transparency = waUsusa
	end

	local kemuri = jotai.kemuri
	local kemuriUsusa = if kemuri.mieru then kemuri.ususa else 1
	for index, part in d.kemuri do
		local dx, dy, dz = BakuhatsuEnshutsu.kemuriIchiOf(index, jotai)
		part.Size = Vector3.one * math.max(kemuri.okisa, MIN_SIZE)
		part.CFrame = CFrame.new(ground + Vector3.new(dx, dy, dz))
		part.Transparency = kemuriUsusa
	end
end

local function step()
	local now = os.clock()
	for index = #dashite, 1, -1 do
		local d = dashite[index]
		local jotai = BakuhatsuEnshutsu.jotaiOf(now - d.startedAt, d.bakuhatsu.hankei)
		if jotai.mieru then
			apply(d, jotai)
		else
			d.model:Destroy()
			table.remove(dashite, index)
		end
	end
	if #dashite == 0 and connection then
		connection:Disconnect()
		connection = nil
	end
end

-- 爆発の演出を1つ出し始める
local function dasu(bakuhatsu: BakuhatsuEnshutsu.Bakuhatsu)
	local model = Instance.new("Model")
	model.Name = bakuhatsu.kyoten
	local d: Dashite = {
		bakuhatsu = bakuhatsu,
		startedAt = os.clock(),
		model = model,
		senko = buhin("Senko", SENKO_COLOR, Enum.Material.Neon, Enum.PartType.Ball, model),
		hashira = buhin("Hashira", HASHIRA_COLOR, Enum.Material.Neon, Enum.PartType.Cylinder, model),
		wa = {},
		kemuri = {},
	}
	for index = 1, WA_KAZU do
		table.insert(d.wa, buhin(`Wa{index}`, WA_COLOR, Enum.Material.Neon, Enum.PartType.Block, model))
	end
	for index = 1, Config.Bakuhawana.Enshutsu.KemuriKazu do
		local part = buhin(`Kemuri{index}`, KEMURI_COLOR, Enum.Material.SmoothPlastic, Enum.PartType.Ball, model)
		table.insert(d.kemuri, part)
	end
	apply(d, BakuhatsuEnshutsu.jotaiOf(0, bakuhatsu.hankei))
	model.Parent = container
	table.insert(dashite, d)
	if not connection then
		connection = RunService.Heartbeat:Connect(step)
	end
end

local function onBakuhatsu(value: unknown)
	if not BakuhatsuEnshutsu.isBakuhatsu(value) then
		warn("BakuhatsuController: 爆発の知らせの形が正しくない")
		return
	end
	local bakuhatsu = value :: BakuhatsuEnshutsu.Bakuhatsu
	dasu(bakuhatsu)
	kaisu += 1
	container:SetAttribute("SaigoKyoten", bakuhatsu.kyoten)
	container:SetAttribute("SaigoHankei", bakuhatsu.hankei)
	container:SetAttribute("Kaisu", kaisu)
end

-- 自分の画面だけに爆発を 1 つ出す（イベントシーンで橋を落とす時など。#660）。ichi は地面の位置、hankei は輪が広がる半径
function BakuhatsuController.dasu(ichi: Vector3, hankei: number)
	dasu({ kyoten = "Shiin", x = ichi.X, y = ichi.Y, z = ichi.Z, hankei = hankei })
end

function BakuhatsuController.start()
	local folder = Instance.new("Folder")
	folder.Name = "BakuhatsuEnshutsu"
	folder.Parent = workspace
	container = folder
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("NotifyBakuhatsu") :: RemoteEvent
	remote.OnClientEvent:Connect(onBakuhatsu)
end

return BakuhatsuController
