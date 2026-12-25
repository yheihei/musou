--!strict
-- とどめで吹き飛んだ下忍が地面に落ちた所の、薄い土けむり（#633）。サーバーの Combat/Chakuchi が workspace に書く合図
-- （Shitome.luau の kemuriYomu）を読んで、落ちた所に煙と土くれを少しだけ出す。音は付けない。
-- 敵を隠さないよう、小さく・薄く・短くする（操作キャラの軌跡と同じく、濃さで派手にしない。#629）。遠い着地は出さず、
-- 低い画質の設定と重い端末では半分にする（Aura.hikuiKa）

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Aura = require(ReplicatedStorage.Shared.Aura)
local Config = require(ReplicatedStorage.Shared.Config)
local Shitome = require(ReplicatedStorage.Shared.Shitome)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local Ui = require(script.Parent.Parent.Ui)
local WazaEgakuDogu = require(script.Parent.Parent.WazaEgakuDogu)

local ChakuchiController = {}

-- 1 か所の煙と土くれの数、同じコマに置ける所の数、煙が消えるまでの秒
local KEMURI = 3
local KURE = 2
local IKE = 8
local BYO = 0.4
local IRO = Color3.fromRGB(206, 194, 170)

local function kumu(): WazaEgakuDogu.Ike
	return WazaEgakuDogu.ike(WazaEgakuDogu.dai("Chakuchi"), IKE, {
		kemuri = {
			atai = {
				Color = ColorSequence.new(IRO),
				LightInfluence = 1,
				Size = WazaEgakuDogu.narabi({ { 0, 0.9 }, { 0.35, 1.9 }, { 1, 2.4 } }),
				Transparency = WazaEgakuDogu.narabi({ { 0, 0.5 }, { 0.4, 0.65 }, { 1, 1 } }),
				Lifetime = NumberRange.new(BYO * 0.7, BYO),
				Speed = NumberRange.new(4, 8),
				Drag = 5,
				Rotation = NumberRange.new(-180, 180),
				SpreadAngle = Vector2.new(70, 70),
				EmissionDirection = Enum.NormalId.Front,
			},
			e = ArashiDogu.BAKUEN,
		},
		kure = {
			atai = {
				Color = ColorSequence.new(IRO),
				LightInfluence = 1,
				Size = NumberSequence.new(0.7, 0.4),
				Transparency = WazaEgakuDogu.narabi({ { 0, 0.15 }, { 0.6, 0.3 }, { 1, 1 } }),
				Lifetime = NumberRange.new(BYO * 0.7, BYO),
				Speed = NumberRange.new(9, 15),
				Acceleration = Vector3.new(0, -60, 0),
				Rotation = NumberRange.new(-180, 180),
				SpreadAngle = Vector2.new(40, 40),
				EmissionDirection = Enum.NormalId.Front,
			},
			e = ArashiDogu.TSUCHI,
		},
	})
end

local function hikuiKa(): boolean
	local ok, gashitsu = pcall(function()
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value
	end)
	return Aura.hikuiKa(Ui.isOmoiTanmatsu(), if ok then gashitsu else 0)
end

function ChakuchiController.start()
	local ike = kumu()
	local connection: RBXScriptConnection? = nil
	local function koshin()
		WazaEgakuDogu.susumeru(ike)
		if #ike.machi == 0 and connection then
			connection:Disconnect()
			connection = nil
		end
	end
	workspace:GetAttributeChangedSignal(Shitome.CHAKUCHI_ATTRIBUTE):Connect(function()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local bai = if hikuiKa() then 0.5 else 1
		local todoku = Config.EnemyReaction.Shitome.Kemuri.Todoku
		for _, basho in Shitome.kemuriYomu(workspace:GetAttribute(Shitome.CHAKUCHI_ATTRIBUTE)) do
			local ichi = Vector3.new(basho.x, basho.y + 0.4, basho.z)
			if (ichi - camera.CFrame.Position).Magnitude <= todoku then
				WazaEgakuDogu.utsu(ike, "kemuri", ichi, Vector3.yAxis, KEMURI * bai)
				WazaEgakuDogu.utsu(ike, "kure", ichi, Vector3.yAxis, KURE * bai)
			end
		end
		if not connection and #ike.machi > 0 then
			connection = RunService.Heartbeat:Connect(koshin)
		end
	end)
end

return ChakuchiController
