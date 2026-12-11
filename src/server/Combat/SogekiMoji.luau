--!strict
-- 狙撃の型の光る字（#412。イチヤの忍びいろは。狙撃の種類の行の欄 Moji。値は Config.luau の Tobidogu 節の Sogeki の行）。
-- 呼ぶのは TobidoguService だけで、ここは見た目だけを持つ（当たりは帯で決める。鉄砲と同じ）。
--
-- - kaku: 狙い始めに、撃つ将の足元から Takasa 上に、帯の先（狙う相手）を向いた字（光る画 3 本の「い」）を置く。画は狙う秒の
--   前半で 1 画ずつ現れ、後半で光って太る
-- - tobasu: 撃つ時に、字を帯の先へ Hayasa で飛ばして消す
-- - kesu: 撃たずに終わった（型をやめた・撃つ将が倒れた・戦闘の外）時に字を消す
-- 部品は当たり・接触・空間の問い合わせから外し、固定した芯に溶接する（芯を動かすと字ごと動く）
-- 字の形・置き方・画を出す順と秒は、型の見た目と同じ共通の表（ReplicatedStorage.Shared の MojiKaku。#486）から読む

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local MojiKaku = require(ReplicatedStorage.Shared.MojiKaku)

local SogekiMoji = {}

-- 書く字（「い」）と、画の太さ・光って太る先の太さ・透明度・書き終えるまでの割合（MojiKaku.IROHA）
-- （光は Neon の部品だけで出す。サーバーの光の部品は Vfx.luau だけが作る決まり。#449）
local JI = "い"
local KAKU = MojiKaku.kakuOf(JI) :: { MojiKaku.Kaku }
local FUTOSA = MojiKaku.IROHA.futosa
local HIKARU_FUTOSA = MojiKaku.IROHA.hikaruFutosa
local TOMEI = MojiKaku.IROHA.tomei
local KAKIOWARI = MojiKaku.IROHA.kakiowari

-- 何字目か（色を順に回す）
local ban = 0

local function iroOf(moji: Config.TobidoguMoji): Color3
	ban += 1
	local iro = moji.Iro[(ban - 1) % #moji.Iro + 1]
	return Color3.fromRGB(iro[1], iro[2], iro[3])
end

local function buhin(size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.Neon
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	return part
end

-- moto（撃つ将の足元）の上に、saki（狙う相手の足元）を向いた字を置き、byo 秒で書いて光らせる。置いた Model を返す
function SogekiMoji.kaku(moto: Vector3, saki: Vector3, moji: Config.TobidoguMoji, byo: number): Model
	local color = iroOf(moji)
	local center = moto + Vector3.new(0, moji.Takasa, 0)
	local muki = Vector3.new(saki.X - moto.X, 0, saki.Z - moto.Z)
	local cframe = if muki.Magnitude > 1e-3 then CFrame.lookAt(center, center + muki) else CFrame.new(center)
	local model = Instance.new("Model")
	model.Name = "SogekiMoji"
	local shin = buhin(Vector3.new(0.2, 0.2, 0.2), color)
	shin.Transparency = 1
	shin.Anchored = true
	shin.CFrame = cframe
	shin.Parent = model
	model.PrimaryPart = shin
	for index, kaku in KAKU do
		local x, y, nagasa, katamuki = MojiKaku.okiOf(kaku, moji.Okisa, false)
		local part = buhin(Vector3.new(FUTOSA, nagasa, FUTOSA), color)
		part.Transparency = 1
		part.Massless = true
		part.CFrame = cframe * CFrame.new(x, y, 0) * CFrame.Angles(0, 0, katamuki)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = shin
		weld.Part1 = part
		weld.Parent = part
		part.Parent = model
		-- 1 画ずつ現れる（筆で書く順）
		local okure, nagasaByo = MojiKaku.dasuOf(index, #KAKU, byo, KAKIOWARI)
		TweenService:Create(
			part,
			TweenInfo.new(nagasaByo, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, okure),
			{ Transparency = TOMEI }
		):Play()
		-- 書き終えたら、飛ぶまでの間に画が光って太る（予兆が強まる）
		local nokori = byo * (1 - KAKIOWARI)
		local futoru = Vector3.new(HIKARU_FUTOSA, part.Size.Y, HIKARU_FUTOSA)
		TweenService:Create(
			part,
			TweenInfo.new(
				math.max(nokori, 0.05),
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In,
				0,
				false,
				byo * KAKIOWARI
			),
			{ Size = futoru }
		):Play()
	end
	model.Parent = workspace
	-- 撃たずに消し忘れても残らない
	Debris:AddItem(model, byo + 5)
	return model
end

-- 字 model を、今の位置から saki（狙う相手の足元）の上へ Hayasa で飛ばして消す
function SogekiMoji.tobasu(model: Model, saki: Vector3, moji: Config.TobidoguMoji)
	local shin = model.PrimaryPart
	if not shin or not model.Parent then
		return
	end
	local ate = saki + Vector3.new(0, 2.5, 0)
	local kyori = (ate - shin.Position).Magnitude
	local byo = math.max(kyori / math.max(moji.Hayasa, 1), 0.05)
	local muki = ate - shin.Position
	local goal = if muki.Magnitude > 1e-3 then CFrame.lookAt(ate, ate + muki) else CFrame.new(ate)
	TweenService:Create(shin, TweenInfo.new(byo, Enum.EasingStyle.Linear), { CFrame = goal }):Play()
	Debris:AddItem(model, byo + 0.1)
end

function SogekiMoji.kesu(model: Model?)
	if model then
		model:Destroy()
	end
end

return SogekiMoji
