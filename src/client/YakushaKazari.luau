--!strict
-- イベントシーンの役者に付ける物（#699）。背に立てる幟（手順 Appear の hata）と、左手に持つ物（motsu）。EventSceneController が呼ぶ。
-- どのシーンのどの役者にも使える。
--
-- - 幟は、布の色を遠くの大軍の旗（Config.Taigun.Hata.IroKumi）と、紋を紋の表（Kamon.luau）と同じにする。近くの幟で紋を見せ、
--   遠くの紋の無い旗がどの軍かを色でつなぐ
-- - 付けた物は役者のモデルの子なので、シーンが終わるか飛ばされると役者と一緒に消える
-- - 付けるのは出す時なので、紋の画像と物のメッシュは、シーンの始めに見本（mihonOf）を体と一緒に読んでおく

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Buki = require(ReplicatedStorage.Shared.Buki)
local Config = require(ReplicatedStorage.Shared.Config)
local EventScenes = require(ReplicatedStorage.Shared.EventScenes)
local Kamon = require(ReplicatedStorage.Shared.Kamon)

local YakushaKazari = {}

local HATA = "Hata"
-- 付けている物の名前を書く Attribute（同じ物を付け直さない）
local CLAN = "Clan"

local function iroOf(iro: { number }): Color3
	return Color3.fromRGB(iro[1], iro[2], iro[3])
end

-- 体の中心 root に、足元から見た位置 ichi（右・上・後ろ）で付ける見た目だけの部品
local function buhin(
	hata: Model,
	root: BasePart,
	ashi: number,
	name: string,
	size: Vector3,
	ichi: Vector3,
	iro: Color3
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = iro
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CFrame = root.CFrame * CFrame.new(ichi.X, ichi.Y - ashi, ichi.Z)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = part
	weld.Parent = part
	part.Parent = hata
	return part
end

-- クラン clan の紋の面
local function monOf(clan: string): Decal
	local decal = Instance.new("Decal")
	decal.Name = Kamon.MEN
	decal.Texture = Kamon.gazoOf(clan)
	decal.Color3 = iroOf(Kamon.IRO)
	return decal
end

-- 台本 scene で役者 name に付ける物（幟の紋と、左手の物）を集めた見本。先に読むためだけの物で、workspace には置かない。
-- 付ける物が無ければ nil
function YakushaKazari.mihonOf(scene: EventScenes.EventScene, name: string): Model?
	local mihon = Instance.new("Model")
	local mita: { [string]: boolean } = {}
	for _, step in scene.steps or {} do
		if step.yakusha ~= name then
			continue
		end
		if step.hata and not mita[step.hata] then
			mita[step.hata] = true
			monOf(step.hata).Parent = mihon
		end
		if step.motsu and not mita[step.motsu] then
			mita[step.motsu] = true
			local folder = ReplicatedStorage:FindFirstChild(Buki.FOLDER)
			local mono = folder and folder:FindFirstChild(step.motsu)
			if mono then
				mono:Clone().Parent = mihon
			end
		end
	end
	return if next(mita) then mihon else nil
end

-- 役者の体 model（中心 root、地面から中心まで ashi）の背に、クラン clan の幟を立てる。nil なら外す
function YakushaKazari.hata(model: Model, root: BasePart, ashi: number, clan: string?)
	local mae = model:FindFirstChild(HATA)
	if mae then
		if mae:GetAttribute(CLAN) == clan then
			return
		end
		mae:Destroy()
	end
	if not clan then
		return
	end
	local c = Config.EventSceneDogu.Hata
	local nagasa, futosa = c.Sao[1], c.Sao[2]
	local haba, take, atsusa = c.Nuno[1], c.Nuno[2], c.Nuno[3]
	local hata = Instance.new("Model")
	hata.Name = HATA
	hata:SetAttribute(CLAN, clan)
	local saki = c.Shita + nagasa
	buhin(
		hata,
		root,
		ashi,
		"Sao",
		Vector3.new(futosa, nagasa, futosa),
		Vector3.new(c.Yoko, c.Shita + nagasa / 2, c.Ushiro),
		iroOf(c.SaoIro)
	)
	-- 布は竿から体の外（右）へ張る
	local nunoX = c.Yoko + haba / 2
	local nunoUe = saki - c.NunoShita
	local iro = (Config.Taigun.Hata.IroKumi[clan] or Config.Taigun.Hata.Iro)[1]
	buhin(
		hata,
		root,
		ashi,
		"Nuno",
		Vector3.new(haba, take, atsusa),
		Vector3.new(nunoX, nunoUe - take / 2, c.Ushiro),
		iroOf(iro)
	)
	local ita = buhin(
		hata,
		root,
		ashi,
		"Mon",
		Vector3.new(c.Mon[1], c.Mon[1], atsusa + 0.04),
		Vector3.new(nunoX, nunoUe - c.Mon[2], c.Ushiro),
		iroOf(iro)
	)
	ita.Transparency = 1
	for _, men in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local decal = monOf(clan)
		decal.Face = men
		decal.Parent = ita
	end
	hata.Parent = model
end

-- 役者の体 model の左手に、物 bukiId を持たせる。nil なら、前に持たせた物を外す（人物の左手の武器には触らない）
function YakushaKazari.motsu(model: Model, bukiId: string?)
	local ima = model:GetAttribute("Motsu")
	if ima == bukiId then
		return
	end
	model:SetAttribute("Motsu", bukiId)
	Appearance.motaseruHidari(model, bukiId)
	local mono = model:FindFirstChild(Buki.HIDARI)
	for _, part in if mono then mono:GetDescendants() else {} do
		if part:IsA("BasePart") then
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
		end
	end
end

return YakushaKazari
