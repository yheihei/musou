--!strict
-- 明朝体の字の札（#555。わいへい 2026-12-15「「伝」の時は明朝体にしたほうがいい」）。宙に書いて飛ばす字（Kata 節の Moji。
-- イチヤのチャージの「伝」）を、棒の画でなく Roblox の明朝体（Kata 節の Moji の Shotai。Noto Serif JP）の字で見せる。
--
-- - 薄い透明の部品の表（前）と裏に SurfaceGui を貼る。前（部品の -Z の側）からも後ろからも、裏返らずに読める
-- - 書く途中は、読む人から見た左から右へ窓を開いて見せる（亻 → 云 の順に現れる）
-- - 色は IroNami を左から右へ並べたぼかし。光に影響されず、明るく出す（棒の画の光る材質の代わり）
-- - 字の形はフォントが持つので、字の表（MojiKaku）に画の無い字は呼ぶ側が出さない

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage.Shared.Config)

local MojiSho = {}

-- 札の絵の 1 辺（ピクセル）、縁の余白、部品の厚み（スタッド）
local GAMEN = 256
local YOHAKU = 10
-- 字を描く大きさ（ピクセル。TextSize の上限）
local JI_OKISA = 100
local ATSUSA = 0.05
-- 字の太さ、字の縁（白い光の縁）の太さと透明度、明るさ（SurfaceGui の Brightness）
local FUTOSA = Enum.FontWeight.Heavy
local FUCHI = 3
local FUCHI_TOUMEI = 0.25
local AKARUSA = 2.5
-- 札の 1 辺の、字の大きさ（Okisa）に対する倍率（字は余白のぶん札より小さく写るので、棒の画の字と同じ大きさに見える値）
local FUDA_BAI = 1.4
-- 窓・字・縁の名前
local MADO = "Mado"
local JI = "Ji"
local FUCHI_NAME = "Fuchi"

type Men = { mado: Frame, ji: TextLabel, fuchi: UIStroke }

local menOf: { [BasePart]: { Men } } = setmetatable({}, { __mode = "k" }) :: any

local function iroNami(): ColorSequence
	local nami = Config.Kata.Moji.IroNami
	if #nami < 2 then
		local rgb = nami[1] or { 255, 255, 255 }
		return ColorSequence.new(Color3.fromRGB(rgb[1], rgb[2], rgb[3]))
	end
	local list: { ColorSequenceKeypoint } = {}
	for index, rgb in nami do
		table.insert(list, ColorSequenceKeypoint.new((index - 1) / (#nami - 1), Color3.fromRGB(rgb[1], rgb[2], rgb[3])))
	end
	return ColorSequence.new(list)
end

local function shotai(): Font
	return Font.new(Config.Kata.Moji.Shotai, FUTOSA)
end

local function menWoHaru(part: BasePart, face: Enum.NormalId, ji: string): Men
	local gui = Instance.new("SurfaceGui")
	gui.Name = `Men{face.Name}`
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(GAMEN, GAMEN)
	gui.LightInfluence = 0
	gui.Brightness = AKARUSA
	gui.Parent = part
	local mado = Instance.new("Frame")
	mado.Name = MADO
	mado.BackgroundTransparency = 1
	mado.BorderSizePixel = 0
	mado.ClipsDescendants = true
	mado.Size = UDim2.fromScale(0, 1)
	mado.Parent = gui
	local label = Instance.new("TextLabel")
	label.Name = JI
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(YOHAKU, YOHAKU)
	label.Size = UDim2.fromOffset(JI_OKISA, JI_OKISA)
	label.FontFace = shotai()
	label.Text = ji
	label.TextSize = JI_OKISA
	-- 字の大きさは 100 ピクセルまでなので、倍率を掛けて札いっぱいに描く
	local bai = Instance.new("UIScale")
	bai.Scale = (GAMEN - YOHAKU * 2) / JI_OKISA
	bai.Parent = label
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextTransparency = 1
	label.Parent = mado
	local nami = Instance.new("UIGradient")
	nami.Color = iroNami()
	nami.Parent = label
	local fuchi = Instance.new("UIStroke")
	fuchi.Name = FUCHI_NAME
	fuchi.Thickness = FUCHI
	fuchi.Color = Color3.new(1, 1, 1)
	fuchi.Transparency = 1
	fuchi.Parent = label
	return { mado = mado, ji = label, fuchi = fuchi }
end

-- 部品 part を字 ji の札にする（大きさは Kata 節の Moji の Okisa。まだ見せない）
function MojiSho.haru(part: BasePart, ji: string)
	local okisa = Config.Kata.Moji.Okisa * FUDA_BAI
	part.Size = Vector3.new(okisa, okisa, ATSUSA)
	part.Transparency = 1
	menOf[part] = {
		menWoHaru(part, Enum.NormalId.Front, ji),
		menWoHaru(part, Enum.NormalId.Back, ji),
	}
end

-- 写した札（Clone）は表を引き直す
local function yomiNaosu(part: BasePart): { Men }
	local list: { Men } = {}
	for _, gui in part:GetChildren() do
		local mado = gui:IsA("SurfaceGui") and gui:FindFirstChild(MADO)
		local label = mado and mado:FindFirstChild(JI)
		local fuchi = label and label:FindFirstChild(FUCHI_NAME)
		if mado and mado:IsA("Frame") and label and label:IsA("TextLabel") and fuchi and fuchi:IsA("UIStroke") then
			table.insert(list, { mado = mado, ji = label, fuchi = fuchi })
		end
	end
	menOf[part] = list
	return list
end

-- 札を、書けた割合 wariai（0〜1。左から右へ）と透明度 toumei で見せる
function MojiSho.miseru(part: BasePart, wariai: number, toumei: number)
	local w = math.clamp(wariai, 0, 1)
	local t = math.clamp(toumei, 0, 1)
	for _, men in menOf[part] or yomiNaosu(part) do
		men.mado.Size = UDim2.fromScale(w, 1)
		men.ji.TextTransparency = t
		men.fuchi.Transparency = FUCHI_TOUMEI + (1 - FUCHI_TOUMEI) * t
	end
end

-- 明朝体を先に読み込む（初めて書く時に別の書体で出ないように、画面の外に見えない字を 1 つ置いたままにする）
function MojiSho.yomu()
	local player = Players.LocalPlayer
	local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
	if not playerGui or playerGui:FindFirstChild("MojiShoYomu") then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "MojiShoYomu"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -1000
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(-200, -200)
	label.Size = UDim2.fromOffset(40, 40)
	label.FontFace = shotai()
	label.Text = "伝"
	label.TextTransparency = 0.99
	label.Parent = gui
	gui.Parent = playerGui
end

return MojiSho
