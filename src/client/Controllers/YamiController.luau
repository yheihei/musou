--!strict
-- 型の間、戦場を闇にする（#299。伊賀3 の総大将の岩爺の乱舞「幻術 漆黒」が本丸を闇にする）。判定と命中はサーバーだけが決め、
-- ここは見た目だけ。個体（workspace.JoninKotai の子）の Attribute（Kusari.KATA・AT・BAI。JoninKotaiService が見た目のある型の
-- 始めに書き、型を終えると消す）を見張り、闇の濃さは ReplicatedStorage.Shared.Yami がサーバーの時間軸で決める。
--
-- - どの人物のどの型で闇にするかは、ステージの定義（Stages.luau の kataYami。キャラクター ID → 型 ID）。ここに人物 ID・
--   ステージ ID の分岐は書かない。値は Config.luau の Kata 節の YamiMitame
-- - 個体から Todoku より近い本人の画面に、Lighting の ColorCorrectionEffect（KataYami）で色を掛ける。自分の画面だけで、
--   サーバーの Lighting は変えない。動きを減らす設定（GuiService.ReducedMotionEnabled）では弱める
-- - 闇の間、自分のキャラクターに明かり（PointLight。KataYamiAkari）を付け、足もとと予兆を見失わないようにする
-- - 闇の間、そのステージの区画の城の天守（workspace.Stages.<区画>.Shiro.Tenshu。城の無い区画では何もしない）を紫に光らせる
--   （Highlight と PointLight。どちらも自分の画面だけ）
-- - 天守の上から空へ光の柱を立て、天守の上から闇にしている将の頭上へ光の帯を注ぐ（#305。Beam。塗りと明かりだけでは、
--   北向きの通常のカメラの端に写るだけで、本丸の戦いの中で気づけなかった。帯は将のそばに届くので、将と戦っている本人の
--   画面に必ず入る）。値は Config.luau の Kata 節の YamiMitame の Tenshu の Hashira・Obi、濃さは Yami.hashiraOf
-- - 型がやめられたら・個体から離れたら、YameModori 秒で戻す
-- - 闇の間、足元の予兆の線を太く明るくするのは YochoMitameController（#318。今の濃さを omo で渡す。ここは描かない）
-- - 画面が描かれていない間も値が進むよう Heartbeat で動かす。確かめるときは Lighting.KataYami の Enabled と Brightness、
--   workspace.KataYamiTenshu の有無を読む

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local Config = require(ReplicatedStorage.Shared.Config)
local Kata = require(ReplicatedStorage.Shared.Kata)
local Kusari = require(ReplicatedStorage.Shared.Kusari)
local Stages = require(ReplicatedStorage.Shared.Stages)
local Yami = require(ReplicatedStorage.Shared.Yami)

local YamiController = {}

local FOLDER_NAME = "JoninKotai"
local EFFECT_NAME = "KataYami"
local AKARI_NAME = "KataYamiAkari"
local TENSHU_NAME = "KataYamiTenshu"

local ima = 0
local effect: ColorCorrectionEffect? = nil
-- 自分の周りの明かり
local akari: PointLight? = nil
-- 天守の光（光らせている天守・塗り・明かりを置く部品）
local tenshu: {
	model: Model,
	nuri: Highlight,
	moto: Part,
	hikari: PointLight,
	hashira: Beam,
	obi: Beam,
	-- 帯の先（闇にしている将の頭上へ動かす）
	saki: Attachment,
}? =
	nil
-- 今、闇にしているステージ（天守を探す区画）
local imaStage: Stages.Stage? = nil

local function iroOf(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local function hikariNoObi(
	name: string,
	moto: Attachment,
	saki: Attachment,
	haba0: number,
	haba1: number,
	parent: Instance
): Beam
	local beam = Instance.new("Beam")
	beam.Name = name
	beam.Attachment0 = moto
	beam.Attachment1 = saki
	beam.FaceCamera = true
	beam.Width0 = haba0
	beam.Width1 = haba1
	beam.Color = ColorSequence.new(iroOf(Config.Kata.YamiMitame.Tenshu.Iro))
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Segments = 1
	beam.Transparency = NumberSequence.new(1)
	beam.Parent = parent
	return beam
end

-- いちばん濃い闇の目標と、そのステージ、闇にしている将の足もとの位置
local function mokuhyoOf(): (number, Stages.Stage?, Vector3?)
	local folder = workspace:FindFirstChild(FOLDER_NAME)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not folder or not root then
		return 0, nil, nil
	end
	local def = Config.Kata.YamiMitame
	local serverNow = workspace:GetServerTimeNow()
	local mokuhyo = 0
	local doko: Stages.Stage? = nil
	local sho: Vector3? = nil
	for _, child in folder:GetChildren() do
		local at = child:GetAttribute(Kusari.AT)
		local kataId = child:GetAttribute(Kusari.KATA)
		if type(at) ~= "number" or type(kataId) ~= "string" then
			continue
		end
		local characterId = child:GetAttribute("CharacterId")
		local stage = Stages.kataYamiOf(if type(characterId) == "string" then characterId else child.Name, kataId)
		local entry = if stage then Kata.get(kataId) else nil
		local moto = child:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not stage or not entry or not moto or (moto.Position - root.Position).Magnitude > def.Todoku then
			continue
		end
		local attackSpeed = child:GetAttribute(Kusari.BAI)
		-- 型の速さ（#426。将の強さの組で型を速く出す時にサーバーが個体へ書く）も、サーバーと同じ写しで掛ける
		local timeline = Kata.timelineOf(
			entry.def,
			if type(attackSpeed) == "number" then attackSpeed else 1,
			Kata.kotaiHayasaOf(child)
		)
		local hits = ActionState.hits(timeline)
		local shime = if #hits > 0 then hits[#hits].at else timeline.Startup
		local omo = Yami.omoOf(def, serverNow - at, shime)
		if omo > mokuhyo then
			mokuhyo = omo
			doko = stage
			sho = moto.Position
		end
	end
	return mokuhyo, doko, sho
end

local function tenshuWoKesu()
	local current = tenshu
	if current then
		tenshu = nil
		current.nuri:Destroy()
		current.moto:Destroy()
	end
end

-- ステージ stage の区画の城の天守を、濃さ omo で光らせる（城か天守が無ければ何もしない）。sho は闇にしている将の足もとの
-- 位置（分かる間だけ。光の帯の先をその頭上へ動かす）
local function tenshuWoHikaraseru(stage: Stages.Stage, omo: number, sho: Vector3?)
	local def = Config.Kata.YamiMitame
	local current = tenshu
	if not current or not current.model:IsDescendantOf(workspace) then
		tenshuWoKesu()
		local stages = workspace:FindFirstChild("Stages")
		local kukaku = if stages then stages:FindFirstChild(stage.kukaku) else nil
		local shiro = if kukaku then kukaku:FindFirstChild("Shiro") else nil
		local model = if shiro then shiro:FindFirstChild("Tenshu") else nil
		if not model or not model:IsA("Model") then
			return
		end
		local cf, size = model:GetBoundingBox()
		local moto = Instance.new("Part")
		moto.Name = TENSHU_NAME
		moto.Anchored = true
		moto.CanCollide = false
		moto.CanQuery = false
		moto.CanTouch = false
		moto.Transparency = 1
		moto.Size = Vector3.new(1, 1, 1)
		-- 上の重の高さ（箱の上から 1/4 下）に明かりを置く
		moto.CFrame = cf * CFrame.new(0, size.Y / 4, 0)
		moto.Parent = workspace
		local hikari = Instance.new("PointLight")
		hikari.Color = iroOf(def.Tenshu.Iro)
		hikari.Range = def.Tenshu.Todoku
		hikari.Shadows = false
		hikari.Brightness = 0
		hikari.Parent = moto
		local nuri = Instance.new("Highlight")
		nuri.Name = TENSHU_NAME
		nuri.Adornee = model
		nuri.DepthMode = Enum.HighlightDepthMode.Occluded
		nuri.FillColor = iroOf(def.Tenshu.Iro)
		nuri.OutlineColor = iroOf(def.Tenshu.Iro)
		nuri.FillTransparency = 1
		nuri.OutlineTransparency = 1
		nuri.Parent = moto
		-- 光の柱（天守の屋根の上から空へ）と、将へ注ぐ光の帯（#305）。Attachment は moto（向きを回さない部品）の下に置く
		moto.CFrame = CFrame.new(moto.Position)
		local ue = Instance.new("Attachment")
		ue.Name = "Ue"
		ue.Position = Vector3.new(0, size.Y / 4, 0)
		ue.Parent = moto
		local sora = Instance.new("Attachment")
		sora.Name = "Sora"
		sora.Position = Vector3.new(0, size.Y / 4 + def.Tenshu.Hashira.Takasa, 0)
		sora.Parent = moto
		local saki = Instance.new("Attachment")
		saki.Name = "Saki"
		saki.Position = ue.Position
		saki.Parent = moto
		local hashira = hikariNoObi("Hashira", ue, sora, def.Tenshu.Hashira.Haba, def.Tenshu.Hashira.Haba / 4, moto)
		local obi = hikariNoObi("Obi", ue, saki, def.Tenshu.Obi.MotoHaba, def.Tenshu.Obi.SakiHaba, moto)
		current = {
			model = model,
			nuri = nuri,
			moto = moto,
			hikari = hikari,
			hashira = hashira,
			obi = obi,
			saki = saki,
		}
		tenshu = current
	end
	local nuriToumei, akarusa = Yami.tenshuOf(def, omo)
	current.nuri.FillTransparency = nuriToumei
	current.nuri.OutlineTransparency = math.clamp(1 - omo, 0, 1)
	current.hikari.Brightness = akarusa
	local hashiraToumei, obiToumei = Yami.hashiraOf(def, omo)
	current.hashira.Transparency = NumberSequence.new(hashiraToumei, 1)
	if sho then
		current.saki.WorldPosition = sho + Vector3.new(0, def.Tenshu.Obi.Takasa, 0)
	end
	current.obi.Transparency = NumberSequence.new(obiToumei)
	-- 確かめる用（濃さと、帯の先が将の頭上にあるか）
	current.moto:SetAttribute("Omo", math.round(omo * 100) / 100)
end

-- 自分のキャラクターの周りの明かりを、濃さ omo に合わせる（0 なら外す）
local function akariWoAwaseru(omo: number)
	local def = Config.Kata.YamiMitame
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local current = akari
	if omo <= 0 or not root then
		if current then
			akari = nil
			current:Destroy()
		end
		return
	end
	if not current or current.Parent ~= root then
		if current then
			current:Destroy()
		end
		local created = Instance.new("PointLight")
		created.Name = AKARI_NAME
		created.Color = iroOf(def.Jibun.Iro)
		created.Range = def.Jibun.Todoku
		created.Shadows = false
		created.Parent = root
		akari = created
		current = created
	end
	current.Brightness = def.Jibun.Hikari * omo
end

local function step(dt: number)
	local def = Config.Kata.YamiMitame
	local mokuhyo, stage, sho = mokuhyoOf()
	if stage then
		imaStage = stage
	end
	local tsugi = Yami.susumu(def, ima, mokuhyo, dt)
	if tsugi == ima then
		return
	end
	ima = tsugi
	local current = effect
	if not current then
		local created = Instance.new("ColorCorrectionEffect")
		created.Name = EFFECT_NAME
		created.Parent = Lighting
		effect = created
		current = created
	end
	local w, akarusa, kontorasuto, azayaka = Yami.gamenOf(def, ima, GuiService.ReducedMotionEnabled)
	current.Enabled = ima > 0
	current.TintColor = Color3.new(1, 1, 1):Lerp(iroOf(def.Iro), w)
	current.Brightness = akarusa
	current.Contrast = kontorasuto
	current.Saturation = azayaka
	akariWoAwaseru(ima)
	local doko = imaStage
	if ima > 0 and doko then
		tenshuWoHikaraseru(doko, ima, sho)
	else
		tenshuWoKesu()
		imaStage = nil
	end
end

-- 今の闇の濃さ（0〜1。闇の間に足元の予兆を太く明るくする YochoMitameController が読む。#318）
function YamiController.omo(): number
	return ima
end

function YamiController.start()
	RunService.Heartbeat:Connect(step)
end

return YamiController
