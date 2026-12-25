--!strict
-- カメラのすぐ手前の下忍と味方の将を自分の画面でだけ薄くする（#179。計算は TemaeTomei.luau、値は Config.luau の TemaeTomei 節）。
-- workspace.Enemies の個体（両軍の下忍）と、workspace.JoninKotai の味方軍の将を見る。敵の上忍と首領は攻撃の予兆を読むので薄くしない。
-- 味方の将は、手前へ来ると頭が画面の下の真ん中をおおい、自分と足元が見えなくなるので足した（#637 の PM判断 2026-12-25）。
-- 個体がフォルダを離れる（倒れてプールへ戻る）ときは薄さを 0 に戻す。判定と当たりはサーバーのまま。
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

-- 見るフォルダと、その中で薄くする体の軍（nil は両軍）
local FOLDERS: { { name: string, gun: string? } } = {
	{ name = "Enemies" },
	{ name = "JoninKotai", gun = "Mikatagun" },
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

local function mitsukeru(folder: Instance, gun: string?)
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
		if not model:IsA("Model") or (gun and model:GetAttribute("Gun") ~= gun) then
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
		local miru: { { folder: Instance, gun: string? } } = {}
		for _, def in FOLDERS do
			local folder = workspace:WaitForChild(def.name)
			folder.ChildRemoved:Connect(function(model)
				local kotai = kotaiOf[model]
				if kotai then
					kaku(kotai, 0)
					kotaiOf[model] = nil
				end
			end)
			table.insert(miru, { folder = folder, gun = def.gun })
		end
		RunService.Heartbeat:Connect(function(dt)
			machi -= dt
			if machi <= 0 then
				machi = Config.TemaeTomei.Kankaku
				for _, item in miru do
					mitsukeru(item.folder, item.gun)
				end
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
