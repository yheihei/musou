--!strict
-- カメラのすぐ手前の下忍と味方の将を自分の画面でだけ薄くする（#179。計算は TemaeTomei.luau、値は Config.luau の TemaeTomei 節）。
-- workspace.Enemies の個体（両軍の下忍）と、workspace.JoninKotai の味方軍の将と、workspace.Tsuiju の付いてくる人物（伊賀2。みな味方）
-- を見る。敵の上忍と首領は攻撃の予兆を読むので薄くしない。
-- 味方の将は、手前へ来ると頭が画面の下の真ん中をおおい、自分と足元が見えなくなるので足した（#637 の PM判断 2026-12-25）。
-- 画面の上で自分の体に重なる味方の下忍と将は、カメラから離れていても薄くする（#641）。自分の体に縁を付ける代わりで、敵は薄くしない。
-- 標準のカメラの間だけ（イベントシーンの画は変えない）。
-- 個体がフォルダを離れる（倒れてプールへ戻る）ときは薄さを 0 に戻す。判定と当たりはサーバーのまま。
-- 倒れた体（両軍の下忍と将）は、サーバーが消す直前に薄れさせる（#633 の PM判断 2026-12-25。まとめて倒した体が一斉にぱっと消えた）。
-- 戦闘のフェーズだけで、決着の演出の間に残す首領の体は薄れさせない。
-- 窓口の SetTemaeTomei が workspace の Attribute TemaeTomei に書いた真偽を、Config より先に見る

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local PartyClient = require(script.Parent.Parent.PartyClient)
local TemaeTomei = require(ReplicatedStorage.Shared.TemaeTomei)
local Tsuiju = require(ReplicatedStorage.Shared.Tsuiju)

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
	-- 倒れた人物は寝かせて残すので、薄れさせない
	{ name = Tsuiju.FOLDER, jumyo = math.huge },
}
-- 見つけたフォルダ（名前ごと）
local folderNo: { [string]: Instance? } = {}

local kotaiOf: { [Instance]: Kotai } = {}
-- 味方軍の下忍の体の CollisionGroup（下忍は軍の Attribute を持たない）
local MIKATA_GROUP = "Mikatagun"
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

-- 味方軍の下忍か将か
local function mikataKa(model: Model): boolean
	if model:GetAttribute("Gun") == "Mikatagun" then
		return true
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	return root ~= nil and root:IsA("BasePart") and root.CollisionGroup == MIKATA_GROUP
end

-- カメラから見た位置
local function ichiOf(position: Vector3, cf: CFrame): TemaeTomei.Ichi
	local sonoba = cf:PointToObjectSpace(position)
	return { migi = sonoba.X, ue = sonoba.Y, fukasa = -sonoba.Z }
end

-- 戦っている自分の体の、カメラから見た位置。標準のカメラでない間・倒れている間は nil
local function jibunOf(camera: Camera): TemaeTomei.Ichi?
	if camera.CameraType ~= Enum.CameraType.Custom and camera.CameraType ~= Enum.CameraType.Track then
		return nil
	end
	local character = Players.LocalPlayer.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if not character or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return ichiOf(character:GetPivot().Position, camera.CFrame)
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
	local jibun = if sentou then jibunOf(camera) else nil
	for _, model in folder:GetChildren() do
		if not model:IsA("Model") then
			continue
		end
		local mokuhyo = 0
		if kieruKa(model, def.jumyo, now) and sentou then
			mokuhyo = 1
		elseif yuko and (def.gun == nil or model:GetAttribute("Gun") == def.gun) then
			local position = model:GetPivot().Position
			local rel = position - cf.Position
			mokuhyo = TemaeTomei.mokuhyoOf(rel:Dot(look), rel.Magnitude, focusFukasa, Config.TemaeTomei)
			if jibun and mikataKa(model) then
				mokuhyo =
					math.max(mokuhyo, TemaeTomei.kasanariOf(ichiOf(position, cf), jibun, Config.TemaeTomei.Mikata))
			end
		end
		local kotai = kotaiOf[model]
		if kotai then
			kotai.mokuhyo = mokuhyo
		elseif mokuhyo > 0 then
			hajimeru(model, mokuhyo)
		end
	end
end

-- 体がフォルダを離れる（倒れてプールへ戻る・消える）ときは、薄さを 0 に戻す
local function hanareru(model: Instance)
	local kotai = kotaiOf[model]
	if kotai then
		kaku(kotai, 0)
		kotaiOf[model] = nil
	end
end

-- 見るフォルダ。まだ無ければ、できてから見る（付いてくる人物のフォルダは、その人物のいる出撃で初めて作られる）
local function folderOf(name: string): Instance?
	local folder = folderNo[name]
	if folder and folder.Parent == workspace then
		return folder
	end
	local atarashii = workspace:FindFirstChild(name)
	if atarashii then
		atarashii.ChildRemoved:Connect(hanareru)
	end
	folderNo[name] = atarashii
	return atarashii
end

function TemaeTomeiController.start()
	RunService.Heartbeat:Connect(function(dt)
		machi -= dt
		if machi <= 0 then
			machi = Config.TemaeTomei.Kankaku
			for _, def in FOLDERS do
				local folder = folderOf(def.name)
				if folder then
					mitsukeru(folder, def)
				end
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
end

return TemaeTomeiController
