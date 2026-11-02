--!strict
-- カメラのすぐ手前の下忍を自分の画面でだけ薄くする（#179。計算は TemaeTomei.luau、値は Config.luau の TemaeTomei 節）。
-- workspace.Enemies の個体だけを見る。上忍と首領は攻撃の予兆を読むので薄くしない。
-- 個体が Enemies を離れる（倒れてプールへ戻る）ときは薄さを 0 に戻す。判定と当たりはサーバーのまま。
-- 窓口の SetTemaeTomei が workspace の Attribute TemaeTomei に書いた真偽を、Config より先に見る

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local TemaeTomei = require(ReplicatedStorage.Shared.TemaeTomei)

local TemaeTomeiController = {}

type Kotai = {
	parts: { BasePart | Decal },
	ima: number,
	mokuhyo: number,
}

local kotaiOf: { [Instance]: Kotai } = {}
local machi = 0

local function kaku(kotai: Kotai, value: number)
	kotai.ima = value
	for _, part in kotai.parts do
		part.LocalTransparencyModifier = value
	end
end

local function hajimeru(model: Instance, mokuhyo: number)
	local parts: { BasePart | Decal } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") or descendant:IsA("Decal") then
			table.insert(parts, descendant)
		end
	end
	kotaiOf[model] = { parts = parts, ima = 0, mokuhyo = mokuhyo }
end

local function mitsukeru(folder: Instance)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local yuko = workspace:GetAttribute("TemaeTomei")
	if yuko == nil then
		yuko = Config.TemaeTomei.Yuko
	end
	local cf = camera.CFrame
	local look = cf.LookVector
	local focusFukasa = (camera.Focus.Position - cf.Position):Dot(look)
	for _, model in folder:GetChildren() do
		if not model:IsA("Model") then
			continue
		end
		local mokuhyo = 0
		if yuko then
			local rel = model:GetPivot().Position - cf.Position
			mokuhyo = TemaeTomei.mokuhyoOf(rel:Dot(look), rel.Magnitude, focusFukasa, Config.TemaeTomei)
		end
		local kotai = kotaiOf[model]
		if kotai then
			kotai.mokuhyo = mokuhyo
		elseif mokuhyo > 0 then
			hajimeru(model, mokuhyo)
		end
	end
end

function TemaeTomeiController.start()
	task.spawn(function()
		local folder = workspace:WaitForChild("Enemies")
		folder.ChildRemoved:Connect(function(model)
			local kotai = kotaiOf[model]
			if kotai then
				kaku(kotai, 0)
				kotaiOf[model] = nil
			end
		end)
		RunService.Heartbeat:Connect(function(dt)
			machi -= dt
			if machi <= 0 then
				machi = Config.TemaeTomei.Kankaku
				mitsukeru(folder)
			end
			for model, kotai in kotaiOf do
				if kotai.ima ~= kotai.mokuhyo then
					kaku(kotai, TemaeTomei.susumu(kotai.ima, kotai.mokuhyo, dt, Config.TemaeTomei))
				elseif kotai.mokuhyo == 0 then
					kotaiOf[model] = nil
				end
			end
		end)
	end)
end

return TemaeTomeiController
