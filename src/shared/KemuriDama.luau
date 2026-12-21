--!strict
-- 煙玉の見た目（灰色の玉を膨らませながら消す。#76）。サーバーの Combat/Vfx.luau の smoke（個体の出入り）と、イベントシーンの役者が
-- 煙に消える手順（#590。クライアントの YakushaShigusa）が同じ見た目で出す。当たり判定は持たない。
-- Roblox の API を使うので、Lune のテストからは読まない

local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local KemuriDama = {}

-- 玉の色（ほかの煙の見た目も同じ色で出す）
KemuriDama.IRO = Color3.fromRGB(215, 215, 222)
-- 玉の数・広がり（スタッド）・はじめと終わりの大きさ（スタッド）・浮かせる高さの上限（スタッド）・透明度・残す秒数
local COUNT = 6
local SPREAD = 1.5
local START_SIZE = 2.5
local END_SIZE = 6.5
local RISE = 2
local TRANSPARENCY = 0.2
local LIFETIME = 0.6

-- position（体の中ほど）の周りに煙を出す。parent を省くと workspace の直下
function KemuriDama.dasu(position: Vector3, parent: Instance?)
	for index = 1, COUNT do
		local angle = (index / COUNT + math.random() * 0.1) * math.pi * 2
		local offset = Vector3.new(math.cos(angle), 0, math.sin(angle)) * SPREAD * math.random()
		local part = Instance.new("Part")
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.one * START_SIZE
		part.CFrame = CFrame.new(position + offset + Vector3.new(0, math.random() * RISE, 0))
		part.Color = KemuriDama.IRO
		part.Material = Enum.Material.SmoothPlastic
		part.Transparency = TRANSPARENCY
		part.CastShadow = false
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Parent = parent or workspace
		Debris:AddItem(part, LIFETIME)
		TweenService:Create(part, TweenInfo.new(LIFETIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.one * END_SIZE,
			Transparency = 1,
		}):Play()
	end
end

return KemuriDama
