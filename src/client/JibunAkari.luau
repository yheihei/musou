--!strict
-- 自分にだけ、上から光を当てる（#642）。奥義の溜めで画面を沈めている間、自分の体は沈めずに立たせる。自分の画面にだけ出し、体に縁や
-- 塗りは付けない（人物の見た目を変えない）。影は落とさない。灯す・消すのは OugiMisebaController、値は Config.luau の OugiMiseba 節の Akari。
--
-- - 光は、カメラから見て自分の手前の上から当てる（画面に見えている側が照る）。自分とカメラを追う
-- - tomosu は灯す（入る・保つ・戻す秒を渡し、済んだら消える）。kesu は今の明るさから消す

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local WazaEgakuDogu = require(script.Parent.WazaEgakuDogu)

local JibunAkari = {}

local P = Config.OugiMiseba.Akari

-- 明るさの動き（0〜1）。kara から iri 秒で mokuhyo へ、tamotsu 秒保ち、modoshi 秒で 0 へ
type Oshi = { kara: number, mokuhyo: number, hajime: number, iri: number, tamotsu: number, modoshi: number }

local oshi: Oshi? = nil
local ima = 0
local hikari: SpotLight? = nil
local setsuzoku: RBXScriptConnection? = nil

local function hikariOf(): SpotLight
	local found = hikari
	if found and found.Parent and found.Parent.Parent then
		return found
	end
	local created = Instance.new("SpotLight")
	created.Face = Enum.NormalId.Front
	created.Angle = P.Kaku
	created.Range = P.Todoku
	created.Color = Color3.fromRGB(P.Iro[1], P.Iro[2], P.Iro[3])
	created.Shadows = false
	created.Brightness = 0
	created.Parent = WazaEgakuDogu.dai("JibunAkari")
	hikari = created
	return created
end

local function owaru()
	oshi = nil
	ima = 0
	if hikari then
		hikari.Brightness = 0
		hikari.Enabled = false
	end
	if setsuzoku then
		setsuzoku:Disconnect()
		setsuzoku = nil
	end
end

local function step()
	local character = Players.LocalPlayer.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local camera = workspace.CurrentCamera
	local o = oshi
	if not o or not camera or not root or not root:IsA("BasePart") then
		owaru()
		return
	end
	local t = os.clock() - o.hajime
	if t < o.iri then
		ima = o.kara + (o.mokuhyo - o.kara) * (t / o.iri)
	elseif t < o.iri + o.tamotsu then
		ima = o.mokuhyo
	elseif t < o.iri + o.tamotsu + o.modoshi then
		ima = o.mokuhyo * (1 - (t - o.iri - o.tamotsu) / o.modoshi)
	else
		owaru()
		return
	end
	local muki = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
	local temae = if muki.Magnitude > 0.01 then -muki.Unit * P.Temae else Vector3.zero
	local akari = hikariOf()
	local dai = akari.Parent :: BasePart
	dai.CFrame = CFrame.lookAt(root.Position + temae + Vector3.yAxis * P.Takasa, root.Position)
	akari.Brightness = P.Akarusa * ima
	akari.Enabled = true
end

local function osu(mokuhyo: number, iri: number, tamotsu: number, modoshi: number)
	oshi = {
		kara = ima,
		mokuhyo = mokuhyo,
		hajime = os.clock(),
		iri = iri,
		tamotsu = tamotsu,
		modoshi = modoshi,
	}
	if not setsuzoku then
		setsuzoku = RunService.PreRender:Connect(step)
	end
end

-- 灯す。iri・tamotsu・modoshi は入る・保つ・戻す秒
function JibunAkari.tomosu(iri: number, tamotsu: number, modoshi: number)
	osu(1, iri, tamotsu, modoshi)
end

-- 今の明るさから byo 秒で消す。灯していなければ何もしない
function JibunAkari.kesu(byo: number)
	if oshi then
		osu(ima, 0, 0, byo)
	end
end

return JibunAkari
