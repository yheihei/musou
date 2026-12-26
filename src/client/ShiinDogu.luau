--!strict
-- イベントシーンの場の仕掛け（#660）。橋などの置物を落とす手順（EventScenes.luau の Kuzusu）と、画面を闇に包む・晴らす手順（Yami）を
-- 自分の画面だけで動かす。EventSceneController が呼ぶ。どのシーンにも使える。値は Config.luau の EventSceneDogu 節。
--
-- - 落とす物は、ステージの区画（workspace.Stages.<区画>）の中の、名前 mono の置物（Model か部品）。部品を真ん中から順に落とし、
--   落ちきったら見えなくする。サーバーの部品は変えないので、当たり判定は残る（シーンの間は操作を止めている）。
--   落とした部品は、待機中に戻るまで（modosu）落ちたままにする（リザルトの後ろで橋が元に戻って見えない）
-- - 動かす物（船。手順 Hakobu。#671）は、置物を平らに滑らせる。乗せた役者は、置物との位置を保って一緒に動く。落とした物と同じ時に戻す
-- - 闇は、画面の色の効果 1 つと、出ている役者の明かり（PointLight）。型の間の闇（YamiController）とは別の効果で、混ざらない。
--   動きを減らす設定の端末では、型の間の闇と同じく弱める（Yami.gamenOf）

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Yami = require(ReplicatedStorage.Shared.Yami)

local ShiinDogu = {}

local EFFECT_NAME = "EventSceneYami"
local AKARI_NAME = "EventSceneYamiAkari"

type Buhin = { part: BasePart, moto: CFrame, okure: number, mawari: Vector3 }

-- 落とした部品（元の位置へ戻すまで覚えておく）と、落としている間の処理
local otoshita: { Buhin } = {}
local connection: RBXScriptConnection? = nil
local effect: ColorCorrectionEffect? = nil
-- 動かした置物と元の位置、動かしている間の処理
local hakonda: { [PVInstance]: CFrame } = {}
local hakobuConnection: RBXScriptConnection? = nil
-- 置物に乗っている役者の体の中心と、置物から見た位置
local noriZure: { [BasePart]: CFrame } = {}
local akariList: { PointLight } = {}

local function iroOf(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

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

-- 置物 mono を、今の所から東へ x・南へ z、byo 秒で動かす（ゆっくり動き出す）。noru は一緒に動かす役者の体の中心
function ShiinDogu.hakobu(mono: PVInstance, x: number, z: number, byo: number, noru: { BasePart })
	local moto = mono:GetPivot()
	if not hakonda[mono] then
		hakonda[mono] = moto
	end
	table.clear(noriZure)
	for _, karada in noru do
		noriZure[karada] = moto:ToObjectSpace(karada.CFrame)
	end
	if hakobuConnection then
		hakobuConnection:Disconnect()
	end
	local hajime = os.clock()
	hakobuConnection = RunService.PreRender:Connect(function()
		local t = math.clamp((os.clock() - hajime) / math.max(byo, 0.01), 0, 1)
		local ima = moto + Vector3.new(x, 0, z) * (t * t)
		mono:PivotTo(ima)
		for karada, za in noriZure do
			if karada.Parent then
				karada.CFrame = ima * za
			end
		end
		if t >= 1 and hakobuConnection then
			hakobuConnection:Disconnect()
			hakobuConnection = nil
		end
	end)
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

-- 画面の闇の濃さを、byo 秒で kosa（0 で晴れる、1 でいちばん濃い）へ動かす。karada は明かりを付ける役者の体の中心
function ShiinDogu.yami(kosa: number, byo: number, karada: { BasePart })
	local def = Config.EventSceneDogu.Yami
	local current = effect
	if not current then
		local created = Instance.new("ColorCorrectionEffect")
		created.Name = EFFECT_NAME
		created.Parent = Lighting
		effect = created
		current = created
	end
	local info = TweenInfo.new(math.max(byo, 0.01), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	local w, akarusa, kontorasuto, azayaka = Yami.gamenOf(def, kosa, GuiService.ReducedMotionEnabled)
	TweenService:Create(current, info, {
		TintColor = Color3.new(1, 1, 1):Lerp(iroOf(def.Iro), w),
		Brightness = akarusa,
		Contrast = kontorasuto,
		Saturation = azayaka,
	}):Play()
	for _, root in karada do
		if not root:FindFirstChild(AKARI_NAME) then
			local akari = Instance.new("PointLight")
			akari.Name = AKARI_NAME
			akari.Color = iroOf(def.Akari.Iro)
			akari.Range = def.Akari.Todoku
			akari.Brightness = 0
			akari.Shadows = false
			akari.Parent = root
			table.insert(akariList, akari)
		end
	end
	for _, akari in akariList do
		TweenService:Create(akari, info, { Brightness = def.Akari.Hikari * kosa }):Play()
	end
end

-- 闇をすぐに消す（シーンを終えた時。何度呼んでもよい）
function ShiinDogu.kesu()
	for _, akari in akariList do
		akari:Destroy()
	end
	table.clear(akariList)
	if effect then
		effect:Destroy()
		effect = nil
	end
end

return ShiinDogu
