--!strict
-- 門（#159）の扉の動きを、自分の画面でだけ描く（#371）。置くのと開閉の姿はサーバーの MonService、形は
-- ReplicatedStorage.Shared.Mon の monpiOf、秒は Config.luau の Mon 節の Monpi。ステージ ID・門 ID では分けない（部品の
-- Attribute だけを読む）。
--
-- - workspace.Mon の下の、Attribute の Yure（門 ID）と Shime（閉じた姿の CFrame）のある部品（当たりの扉と門扉の部品）を
--   門ごとに覚える。扉に付く部品は Jiku（蝶番の CFrame）と Kakudo（開いた角度）も持つ。部品の姿は、開いた割合 w と
--   揺れのずれから、Jiku * 回転（Kakudo × w）* Jiku⁻¹ * Shime + ずれ で書く（覚えた CFrame へ戻さない。揺れの途中で門が
--   開いても、終わった時に閉じた姿へ戻らない）
-- - 門扉の Model（<門 ID>Monpi）の Attribute の Aki が true に変わったら、AkuByo 秒で扉 2 枚を奥へ押し開く（衝車の門は、
--   最後の一打の時にサーバーが開ける。#312）。false に変わったら、すぐ閉じた姿にする（サーバーが当たりの扉を戻すので、
--   閉じる動きは描かない）。初めて見た門は、サーバーの置いた姿のまま
-- - yurasu で、門の部品を押す向きへ揺らして戻す（衝車が打つたび。OkimonoEgakuController）
-- - 動かす物がある間だけ Heartbeat をつなぐ

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Mon = require(ReplicatedStorage.Shared.Mon)

local MonEgakuController = {}

-- 揺れ。muki は押す向き、at は始めた時刻
type Yure = { muki: Vector3, at: number, haba: number, byo: number }
-- 開く動き。kara は始めた時の開いた割合、at は始めた時刻
type Hiraki = { kara: number, at: number }

-- 部品 → 門 ID
local monOf: { [BasePart]: string } = {}
-- 開いている途中の門と、その割合（描いた値）
local hirakiOf: { [string]: Hiraki } = {}
local wariaiOf: { [string]: number } = {}
local yureOf: { [string]: Yure } = {}
local heartbeat: RBXScriptConnection? = nil
local folderConns: { RBXScriptConnection } = {}

local function monpiModelOf(id: string): Instance?
	local oya = workspace:FindFirstChild(Mon.FOLDER)
	return if oya then oya:FindFirstChild(Mon.monpiNameOf(id)) else nil
end

-- 門 id の今の開いた割合（開く動きの途中はその値、ほかは Model の Aki）
local function wariaiNow(id: string): number
	local ima = wariaiOf[id]
	if ima then
		return ima
	end
	local model = monpiModelOf(id)
	return if model and model:GetAttribute("Aki") == true then 1 else 0
end

-- 部品 part を、開いた割合 wariai と揺れのずれ zure の姿に置く
local function oku(part: BasePart, wariai: number, zure: Vector3)
	local shime = part:GetAttribute("Shime")
	if typeof(shime) ~= "CFrame" then
		return
	end
	local jiku = part:GetAttribute("Jiku")
	local kakudo = part:GetAttribute("Kakudo")
	local cframe = shime
	if typeof(jiku) == "CFrame" and type(kakudo) == "number" and wariai > 0 then
		cframe = jiku * CFrame.Angles(0, math.rad(kakudo * wariai), 0) * jiku:Inverse() * shime
	end
	part.CFrame = cframe + zure
end

local step: () -> ()

local function tsunagu()
	local iru = next(hirakiOf) ~= nil or next(yureOf) ~= nil
	local current = heartbeat
	if iru and not current then
		heartbeat = RunService.Heartbeat:Connect(function()
			step()
		end)
	elseif not iru and current then
		current:Disconnect()
		heartbeat = nil
	end
end

-- 門 id の部品を、今の割合とずれで置き直す
local function okiNaosu(id: string, zure: Vector3)
	local wariai = wariaiNow(id)
	for part, mon in monOf do
		if mon == id then
			oku(part, wariai, zure)
		end
	end
end

step = function()
	local now = os.clock()
	local ugoita: { [string]: Vector3 } = {}
	for id, hiraki in hirakiOf do
		local byo = Config.Mon.Monpi.AkuByo
		local p = if byo > 0 then math.clamp((now - hiraki.at) / byo, 0, 1) else 1
		-- 押されて勢いよく開き、壁の側でゆっくり止まる
		local w = hiraki.kara + (1 - hiraki.kara) * (1 - (1 - p) ^ 3)
		if p >= 1 then
			hirakiOf[id] = nil
			wariaiOf[id] = nil
		else
			wariaiOf[id] = w
		end
		ugoita[id] = Vector3.zero
	end
	for id, yure in yureOf do
		local p = if yure.byo > 0 then (now - yure.at) / yure.byo else 1
		if p >= 1 then
			yureOf[id] = nil
			ugoita[id] = Vector3.zero
		else
			-- 打たれて奥へ押され、揺れながら戻る
			ugoita[id] = yure.muki * (yure.haba * (1 - p) * (1 - p) * math.cos(p * math.pi * 6))
		end
	end
	for id, zure in ugoita do
		okiNaosu(id, zure)
	end
	tsunagu()
end

-- 門 id の扉と門扉を、向き muki へ haba スタッド押して揺らす（byo 秒で戻る）。揺れの途中なら始めからやり直す
function MonEgakuController.yurasu(id: string, muki: Vector3, haba: number, byo: number)
	yureOf[id] = { muki = muki, at = os.clock(), haba = haba, byo = byo }
	tsunagu()
end

local function akiKawatta(model: Model)
	local id = model:GetAttribute("Mon")
	if type(id) ~= "string" then
		return
	end
	if model:GetAttribute("Aki") == true then
		hirakiOf[id] = { kara = wariaiOf[id] or 0, at = os.clock() }
		wariaiOf[id] = wariaiOf[id] or 0
	else
		hirakiOf[id] = nil
		wariaiOf[id] = nil
	end
	-- 次の Heartbeat を待たずに、始めの姿を書く（サーバーの開いた姿が 1 コマ見えないように）
	okiNaosu(id, Vector3.zero)
	tsunagu()
end

local function mitsuketa(item: Instance)
	if item:IsA("BasePart") then
		local id = item:GetAttribute("Yure")
		if type(id) == "string" then
			monOf[item] = id
			-- 開く動きの途中に読み込まれた部品は、今の割合の姿へ
			if wariaiOf[id] then
				oku(item, wariaiOf[id], Vector3.zero)
			end
		end
	elseif item:IsA("Model") and type(item:GetAttribute("Mon")) == "string" then
		table.insert(
			folderConns,
			item:GetAttributeChangedSignal("Aki"):Connect(function()
				akiKawatta(item)
			end)
		)
	end
end

local function wasureru()
	for _, conn in folderConns do
		conn:Disconnect()
	end
	table.clear(folderConns)
	table.clear(monOf)
	table.clear(hirakiOf)
	table.clear(wariaiOf)
	table.clear(yureOf)
	tsunagu()
end

local function miharu(folder: Instance)
	wasureru()
	table.insert(folderConns, folder.DescendantAdded:Connect(mitsuketa))
	table.insert(
		folderConns,
		folder.DescendantRemoving:Connect(function(item: Instance)
			if item:IsA("BasePart") then
				monOf[item] = nil
			end
		end)
	)
	for _, item in folder:GetDescendants() do
		mitsuketa(item)
	end
end

function MonEgakuController.start()
	workspace.ChildAdded:Connect(function(child: Instance)
		if child.Name == Mon.FOLDER and child:IsA("Folder") then
			miharu(child)
		end
	end)
	workspace.ChildRemoved:Connect(function(child: Instance)
		if child.Name == Mon.FOLDER and child:IsA("Folder") then
			wasureru()
		end
	end)
	local folder = workspace:FindFirstChild(Mon.FOLDER)
	if folder and folder:IsA("Folder") then
		miharu(folder)
	end
end

return MonEgakuController
