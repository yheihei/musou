--!strict
-- イベントシーンの場の仕掛け（#660）。橋などの置物を落とす手順（EventScenes.luau の Kuzusu）と、船などの置物を動かす手順（Hakobu）と、
-- カメラのそばの明かり（EventScene の hojo）を、自分の画面だけで動かす。EventSceneController が呼ぶ。どのシーンにも使える。
-- 値は Config.luau の EventSceneDogu 節。
--
-- - 落とす物は、ステージの区画（workspace.Stages.<区画>）の中の、名前 mono の置物（Model か部品）。部品を真ん中から順に落とし、
--   落ちきったら見えなくする。サーバーの部品は変えないので、当たり判定は残る（シーンの間は操作を止めている）。
--   落とした部品は、待機中に戻るまで（modosu）落ちたままにする（リザルトの後ろで橋が元に戻って見えない）
-- - 動かす物（船。手順 Hakobu。#671）は、置物を平らに滑らせる。乗せた役者は、置物との位置を保って一緒に動く。落とした物と同じ時に戻す
--   動かしている間は、波で少し上下に揺らす。置物に据えたカメラ（Camera の noru。#687）は、揺らさずに同じ道を進める（酔わない）

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local ShiinDogu = {}

type Buhin = { part: BasePart, moto: CFrame, okure: number, mawari: Vector3 }

-- 落とした部品（元の位置へ戻すまで覚えておく）と、落としている間の処理
local otoshita: { Buhin } = {}
local connection: RBXScriptConnection? = nil
-- 動かした置物と元の位置
local hakonda: { [PVInstance]: CFrame } = {}
-- 動かしている置物。kara は動き出した所、hayasa は動き出した後の速さ（道のりを 1 とした割合/秒）
type Hakobi = {
	mono: PVInstance,
	kara: CFrame,
	saki: Vector3,
	hajime: number,
	byo: number,
	kasoku: number,
	hayasa: number,
	-- 揺れを除いた今の位置
	ima: CFrame,
}
local hakobi: Hakobi? = nil
-- 置物に据えたカメラ。kara・saki は置物から見た位置
type NoriCamera = { mono: PVInstance, kara: CFrame?, saki: CFrame, hajime: number, byo: number }
local noriCamera: NoriCamera? = nil
local hakobuConnection: RBXScriptConnection? = nil
-- 置物に乗っている役者の体の中心と、置物から見た位置
local noriZure: { [BasePart]: CFrame } = {}

local function tomeru()
	if connection then
		connection:Disconnect()
		connection = nil
	end
end

-- 区画 kukaku の直下の置物 mono。無ければ nil
local function monoOf(kukaku: string, mono: string): Instance?
	local stages = workspace:FindFirstChild("Stages")
	local basho = stages and stages:FindFirstChild(kukaku)
	return basho and basho:FindFirstChild(mono)
end

-- 置物 mono が、戦闘中にもう落ちているか（サーバーの HashiService が付ける Attribute Ochita。#666）
function ShiinDogu.ochitaKa(kukaku: string, mono: string): boolean
	local model = monoOf(kukaku, mono)
	return model ~= nil and model:GetAttribute("Ochita") == true
end

-- 落とした部品を元の位置へ戻す（何も落としていなければ何もしない）
function ShiinDogu.modosu()
	tomeru()
	for _, buhin in otoshita do
		if buhin.part.Parent then
			buhin.part.CFrame = buhin.moto
			buhin.part.LocalTransparencyModifier = 0
		end
	end
	table.clear(otoshita)
	if hakobuConnection then
		hakobuConnection:Disconnect()
		hakobuConnection = nil
	end
	hakobi = nil
	noriCamera = nil
	for mono, moto in hakonda do
		if mono.Parent then
			mono:PivotTo(moto)
		end
	end
	table.clear(hakonda)
	table.clear(noriZure)
end

-- 役者の体 karada を、動かしている置物から降ろす（下がった役者を、置物が連れ戻さないように）
function ShiinDogu.oriru(karada: BasePart)
	noriZure[karada] = nil
end

-- 区画 kukaku の直下の置物 mono（無ければ nil）
function ShiinDogu.monoOf(kukaku: string?, mono: string?): PVInstance?
	local stages = workspace:FindFirstChild("Stages")
	local basho = if stages and kukaku then stages:FindFirstChild(kukaku) else nil
	local item = if basho and mono then basho:FindFirstChild(mono) else nil
	return if item and item:IsA("PVInstance") then item else nil
end

-- 置物 mono の、揺れを除いた今の位置
local function michiOf(mono: PVInstance): CFrame
	local h = hakobi
	return if h and h.mono == mono then h.ima else mono:GetPivot()
end

-- 動かしている置物（と乗せた役者）と、据えたカメラを、今の時刻の所へ進める。どちらも無くなったら毎フレームの処理をやめる
local function susumeru()
	local now = os.clock()
	local h = hakobi
	if h then
		local t = math.clamp(now - h.hajime, 0, h.byo)
		-- kasoku 秒で速さ hayasa まで上がり、後は同じ速さ
		local wari = if t < h.kasoku then h.hayasa * t * t / (2 * h.kasoku) else h.hayasa * (t - h.kasoku / 2)
		h.ima = h.kara + h.saki * wari
		local def = Config.EventSceneDogu.Hakobu
		local nami = (now - h.hajime) * 2 * math.pi / def.Shuki
		local tsuyosa = if h.byo > 0 then math.min(t / math.max(h.kasoku, 0.01), 1) else 0
		local yureta = h.ima
			* CFrame.new(0, math.sin(nami) * def.Joge * tsuyosa, 0)
			* CFrame.Angles(0, 0, math.rad(math.sin(nami * 0.7 + 1) * def.Katamuki * tsuyosa))
		h.mono:PivotTo(yureta)
		for karada, za in noriZure do
			if karada.Parent then
				karada.CFrame = yureta * za
			end
		end
	end
	local c = noriCamera
	if c and c.mono.Parent then
		local u = if c.byo > 0 then math.clamp((now - c.hajime) / c.byo, 0, 1) else 1
		local kara = c.kara
		local za = if kara then kara:Lerp(c.saki, 0.5 - 0.5 * math.cos(math.pi * u)) else c.saki
		workspace.CurrentCamera.CFrame = michiOf(c.mono) * za
	end
	if h or c then
		if not hakobuConnection then
			hakobuConnection = RunService.PreRender:Connect(susumeru)
		end
	elseif hakobuConnection then
		hakobuConnection:Disconnect()
		hakobuConnection = nil
	end
end

-- 置物 mono を、今の所から東へ x・南へ z、byo 秒で動かす（0 ならすぐ移す）。kasoku は動き出しにかける秒（省くと byo。終わりまで速くなる）。
-- noru は一緒に動かす役者の体の中心
function ShiinDogu.hakobu(mono: PVInstance, x: number, z: number, byo: number, kasoku: number?, noru: { BasePart })
	local moto = michiOf(mono)
	if not hakonda[mono] then
		hakonda[mono] = moto
	end
	local ima = mono:GetPivot()
	table.clear(noriZure)
	for _, karada in noru do
		noriZure[karada] = ima:ToObjectSpace(karada.CFrame)
	end
	local a = math.clamp(kasoku or byo, 0, byo)
	hakobi = {
		mono = mono,
		kara = if byo > 0 then moto else moto + Vector3.new(x, 0, z),
		saki = if byo > 0 then Vector3.new(x, 0, z) else Vector3.zero,
		hajime = os.clock(),
		byo = byo,
		kasoku = a,
		hayasa = if byo > 0 then 1 / (byo - a / 2) else 0,
		ima = moto,
	}
	susumeru()
end

-- 区画 kukaku の直下の置物 mono を、byo 秒で落とす（下まで探すと、同じ名前のカメラの目印を拾うことがある）。落とす物の真ん中（地面の爆発を出す所）を返す。区画に置物が無ければ nil
function ShiinDogu.kuzusu(kukaku: string, mono: string, byo: number): Vector3?
	local model = monoOf(kukaku, mono)
	if not model then
		return nil
	end
	ShiinDogu.modosu()
	local parts: { BasePart } = {}
	if model:IsA("BasePart") then
		table.insert(parts, model)
	end
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			table.insert(parts, item)
		end
	end
	if #parts == 0 then
		return nil
	end
	local wa = Vector3.zero
	for _, part in parts do
		wa += part.Position
	end
	local naka = wa / #parts
	local tooi = 1
	for _, part in parts do
		local zure = part.Position - naka
		tooi = math.max(tooi, Vector3.new(zure.X, 0, zure.Z).Magnitude)
	end
	local def = Config.EventSceneDogu.Kuzusu
	local ran = Random.new(1)
	for _, part in parts do
		local zure = part.Position - naka
		local tooku = Vector3.new(zure.X, 0, zure.Z).Magnitude / tooi
		table.insert(otoshita, {
			part = part,
			moto = part.CFrame,
			-- 真ん中から両端へ順に落ちる
			okure = tooku * byo * def.Okure,
			mawari = Vector3.new(ran:NextNumber(-1, 1), ran:NextNumber(-0.4, 0.4), ran:NextNumber(-1, 1))
				* math.rad(def.Mawari),
		})
	end
	local hajime = os.clock()
	connection = RunService.Heartbeat:Connect(function()
		local ima = os.clock() - hajime
		local nokori = false
		for _, buhin in otoshita do
			local t = math.max(ima - buhin.okure, 0)
			local sageru = 0.5 * def.Omosa * t * t
			if not buhin.part.Parent then
				continue
			elseif sageru >= def.Fukasa then
				buhin.part.LocalTransparencyModifier = 1
				continue
			end
			nokori = true
			if t > 0 then
				local kaku = buhin.mawari * t
				buhin.part.CFrame = (buhin.moto - Vector3.yAxis * sageru)
					* CFrame.fromEulerAnglesXYZ(kaku.X, kaku.Y, kaku.Z)
			end
		end
		if not nokori then
			tomeru()
		end
	end)
	return naka
end

-- 置物 mono に据えたカメラを降ろす（切り替えのたびと、シーンを終えた時。何度呼んでもよい）
function ShiinDogu.cameraOrosu()
	noriCamera = nil
end

-- カメラを置物 mono に据えて、一緒に動かす（#687）。mejirushi は置物が元の所にある時のカメラの位置。byo が 0 より大きければ、今の所
-- から byo 秒で寄せる
function ShiinDogu.cameraNoseru(mono: PVInstance, mejirushi: CFrame, byo: number)
	local ima = michiOf(mono)
	noriCamera = {
		mono = mono,
		kara = if byo > 0 then ima:ToObjectSpace(workspace.CurrentCamera.CFrame) else nil,
		saki = (hakonda[mono] or mono:GetPivot()):ToObjectSpace(mejirushi),
		hajime = os.clock(),
		byo = byo,
	}
	susumeru()
end

-- カメラと一緒に動く、見えない台を置いて返す（#687。効果音を置く）。akarui なら弱い明かりを付け、暗い空の下でも役者の顔を読ませる。
-- folder は片付ける時に一緒に消えるフォルダ
function ShiinDogu.soba(folder: Instance, akarui: boolean): BasePart
	local def = Config.EventSceneDogu.Hojo
	local dai = Instance.new("Part")
	dai.Name = "Soba"
	dai.Size = Vector3.one * 0.1
	dai.Transparency = 1
	dai.Anchored = true
	dai.CanCollide = false
	dai.CanQuery = false
	dai.CanTouch = false
	dai.CastShadow = false
	dai.CFrame = workspace.CurrentCamera.CFrame * CFrame.new(def.Yoko, def.Ue, 0)
	dai.Parent = folder
	local iro: ColorCorrectionEffect? = nil
	if akarui then
		local akari = Instance.new("PointLight")
		akari.Color = Color3.fromRGB(def.Iro[1], def.Iro[2], def.Iro[3])
		akari.Range = def.Todoku
		akari.Brightness = def.Hikari
		akari.Shadows = false
		akari.Parent = dai
		local created = Instance.new("ColorCorrectionEffect")
		created.Name = "EventSceneHojo"
		created.Brightness = def.Akarusa
		created.Contrast = def.Kontorasuto
		created.Parent = Lighting
		iro = created
	end
	local tsunagi: RBXScriptConnection
	tsunagi = RunService.PreRender:Connect(function()
		if dai:IsDescendantOf(workspace) then
			dai.CFrame = workspace.CurrentCamera.CFrame * CFrame.new(def.Yoko, def.Ue, 0)
			return
		end
		tsunagi:Disconnect()
		if iro then
			iro:Destroy()
		end
	end)
	return dai
end

return ShiinDogu
