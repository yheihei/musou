--!strict
-- カメラのすぐ手前の下忍と味方の将を自分の画面でだけ薄くする（#179。計算は TemaeTomei.luau、値は Config.luau の TemaeTomei 節）。
-- workspace.Enemies の個体（両軍の下忍）と、workspace.JoninKotai の味方軍の将を見る。敵の上忍と首領は攻撃の予兆を読むので薄くしない。
-- 味方の将は、手前へ来ると頭が画面の下の真ん中をおおい、自分と足元が見えなくなるので足した（#637 の PM判断 2026-12-25）。
-- 個体がフォルダを離れる（倒れてプールへ戻る）ときは薄さを 0 に戻す。判定と当たりはサーバーのまま。
-- 倒れた体（両軍の下忍と将）は、サーバーが消す直前に薄れさせる（#633 の PM判断 2026-12-25。まとめて倒した体が一斉にぱっと消えた）。
-- 戦闘のフェーズだけで、決着の演出の間に残す首領の体は薄れさせない。
-- 窓口の SetTemaeTomei が workspace の Attribute TemaeTomei に書いた真偽を、Config より先に見る

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local PartyClient = require(script.Parent.Parent.PartyClient)
local TemaeTomei = require(ReplicatedStorage.Shared.TemaeTomei)

local TemaeTomeiController = {}

type Kotai = {
	parts: { BasePart | Decal },
	ima: number,
	mokuhyo: number,
}

-- 見るフォルダと、その中で手前に来たら薄くする体の軍（nil は両軍）、倒れた体を残す秒
type Miru = { name: string, gun: string?, jumyo: number }
local FOLDERS: { Miru } = {
	{ name = "Enemies", jumyo = Config.EnemyAI.CorpseLifetime },
	{ name = "JoninKotai", gun = "Mikatagun", jumyo = Config.Jittaikaken.CorpseLifetime },
}

local kotaiOf: { [Instance]: Kotai } = {}
-- 倒れているのを初めて見た時刻
local taoretaAt: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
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

-- 倒れていて、サーバーが消す時刻が近いか
local function kieruKa(model: Model, jumyo: number, now: number): boolean
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health > 0 then
		taoretaAt[model] = nil
		return false
	end
	local at = taoretaAt[model] or now
	taoretaAt[model] = at
	return now - at >= jumyo - Config.TemaeTomei.Kie
end

local function mitsukeru(folder: Instance, def: Miru)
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
	local now = os.clock()
	local state = PartyClient.get()
	local sentou = state ~= nil and state.phase == "Battle"
	for _, model in folder:GetChildren() do
		if not model:IsA("Model") then
			continue
		end
		local mokuhyo = 0
		if kieruKa(model, def.jumyo, now) and sentou then
			mokuhyo = 1
		elseif yuko and (def.gun == nil or model:GetAttribute("Gun") == def.gun) then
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
		local miru: { { folder: Instance, def: Miru } } = {}
		for _, def in FOLDERS do
			local folder = workspace:WaitForChild(def.name)
			folder.ChildRemoved:Connect(function(model)
				local kotai = kotaiOf[model]
				if kotai then
					kaku(kotai, 0)
					kotaiOf[model] = nil
				end
			end)
			table.insert(miru, { folder = folder, def = def })
		end
		RunService.Heartbeat:Connect(function(dt)
			machi -= dt
			if machi <= 0 then
				machi = Config.TemaeTomei.Kankaku
				for _, item in miru do
					mitsukeru(item.folder, item.def)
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
