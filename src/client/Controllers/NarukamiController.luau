--!strict
-- 味方首領ハヤテの相棒の鷹ナルカミ（#143。NINJAMCP の設定は相棒の鷹の名）を、個体（workspace.JoninKotai.Hayate）の周りに自分の画面でだけ
-- Part で組んで描く。見た目だけで、判定・AI・体力・撃破には触れない。動きの計算は ReplicatedStorage.Shared.Narukami、形と動きの値は
-- Config.luau の Narukami 節にある。
--
-- - Part は Anchored で CanCollide・CanTouch・CanQuery を切り、クライアントだけに置く（複製しない）
-- - 普段は個体の上で輪を描いて羽ばたき、個体が型を出すと判定の時刻（個体の Attribute の KataHanteiAt。JoninKotaiService が型の始めに
--   書く）に着くよう、個体の正面の先へ急降下して輪へ戻る。向きは飛び出すときの個体の向き（個体は相手の方を向いて型を出す）
-- - 個体が止まって戦っていない間は、左の前腕の骨（LeftForeArm と LeftHand の TransformedWorldCFrame。R15 の体は部品）の上へ降りて
--   翼をたたむ。腕が見つからなければ輪を描くだけ。Config の Tomaru の Yuko が false なら止まらない
-- - 鷹は、個体が消えた・倒れた・実体化圏の外（Jittaikaken.shouldAppear。自分のキャラクターから水平に測る）・戦闘の画面の外
--   （BattleStatus.isVisible。ステージの終わりとイベントシーンの再生中を含む）のどれでも消す
-- - Heartbeat は個体がいる間だけつなぐ。個体が消えるか倒れたら切る
-- - 確かめる用に、workspace の Folder の Narukami（自分の画面にだけある）の Attribute に、今の状態（Jotai。鷹がいなければ無し）、急降下の回数
--   （Kyuko）、作った回数（Tsukuri）、消した回数と最後の理由（Keshi・KeshiRiyu。Kieta・Taore・Toi・Gamen・Buhin）、Heartbeat をつないでいるか
--   （Heartbeat）を書く。サーバーへは複製しないので、Studio の execute_luau の Client で読む

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BattleStatus = require(ReplicatedStorage.Shared.BattleStatus)
local Config = require(ReplicatedStorage.Shared.Config)
local Jittaikaken = require(ReplicatedStorage.Shared.Jittaikaken)
local Narukami = require(ReplicatedStorage.Shared.Narukami)
local PartyClient = require(script.Parent.Parent.PartyClient)
local EventSceneController = require(script.Parent.EventSceneController)

local NarukamiController = {}

local player = Players.LocalPlayer

-- 個体を置くフォルダ（JoninKotaiService.FOLDER）と鷹を連れた個体の名前、型の判定の時刻の Attribute（JoninKotaiService）、確かめる用の Folder
local KOTAI_FOLDER = "JoninKotai"
local KOTAI_NAME = "Hayate"
local HANTEI_ATTRIBUTE = "KataHanteiAt"
local FOLDER_NAME = "Narukami"
-- 腕が見つからないときに探し直す間隔（秒）
local UDE_SAGASHI = 1

-- 胴の部品（胴の中心からの決まった位置と向き）
type Buhin = {
	part: BasePart,
	offset: CFrame,
}

-- 片方の翼の部品。side は右が 1、左が -1
type Tsubasa = {
	side: number,
	uchi: BasePart,
	obi: BasePart,
	soto: BasePart,
	hashi: BasePart,
	-- 先の三角の板の向き
	hashiMuki: CFrame,
}

-- 描いている鷹
type Taka = {
	model: Model,
	buhin: { Buhin },
	tsubasa: { Tsubasa },
	-- BulkMoveTo に渡す部品と CFrame
	parts: { BasePart },
	cframes: { CFrame },
	jotai: Narukami.Jotai,
	ichi: Narukami.Point,
	-- 体の向き（位置なし）と傾き、前の向き、翼の角度
	muki: CFrame,
	bank: number,
	mae: Narukami.Point,
	hane: Narukami.Hane,
}

local folder: Folder? = nil
local kotai: Model? = nil
local connection: RBXScriptConnection? = nil
local taka: Taka? = nil
-- 個体の前のフレームの位置と、最後に動いた時刻
local maeIchi: Vector3? = nil
local ugoitaAt = 0
-- 左の前腕の肘と手首（骨か部品）と、次に探す時刻
local hiji: Instance? = nil
local tekubi: Instance? = nil
local udeSagashiAt = 0

local function folderOf(): Folder
	local current = folder
	if current and current.Parent then
		return current
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created.Parent = Workspace
	folder = created
	return created
end

local function addCount(name: string)
	local f = folderOf()
	f:SetAttribute(name, ((f:GetAttribute(name) :: number?) or 0) + 1)
end

local function colorOf(iro: { number }): Color3
	return Color3.fromRGB(iro[1], iro[2], iro[3])
end

local function newPart(model: Model, name: string, wedge: boolean, size: Vector3, iro: { number }): BasePart
	local part: BasePart = if wedge then Instance.new("WedgePart") else Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = size
	part.Color = colorOf(iro)
	part.Parent = model
	return part
end

-- 先の三角の板の向き。くさびの厚みの軸（X）を上下へ、三角の直角（くさびの下・後ろ）を肘の側の前の縁へ向ける
local function hashiMukiOf(side: number): CFrame
	return CFrame.fromMatrix(Vector3.zero, Vector3.new(0, -side, 0), Vector3.new(0, 0, 1), Vector3.new(-side, 0, 0))
end

local function build(now: number, ichi: Narukami.Point, look: Vector3, yonda: number?): Taka
	local params = Config.Narukami
	local scale = params.Scale
	local model = Instance.new("Model")
	model.Name = "Taka"
	local buhin: { Buhin } = {}
	local parts: { BasePart } = {}
	local cframes: { CFrame } = {}
	for _, def in params.Buhin do
		local size = Vector3.new(def.Size[1], def.Size[2], def.Size[3]) * scale
		local part = newPart(model, def.Name, def.Kata == "Wedge", size, def.Iro)
		local offset = CFrame.new(Vector3.new(def.Ichi[1], def.Ichi[2], def.Ichi[3]) * scale)
			* CFrame.Angles(0, math.rad(def.Yaw or 0), 0)
		table.insert(buhin, { part = part, offset = offset })
		table.insert(parts, part)
		table.insert(cframes, CFrame.identity)
	end
	local hane = params.Hane
	local tsubasa: { Tsubasa } = {}
	for _, side in { 1, -1 } do
		local function ita(name: string, def: Config.NarukamiItaDef): BasePart
			local size = Vector3.new(def.Span, def.Atsusa, def.Chord) * scale
			local part = newPart(model, `{name}{if side > 0 then "Migi" else "Hidari"}`, false, size, def.Iro)
			table.insert(parts, part)
			table.insert(cframes, CFrame.identity)
			return part
		end
		local uchi = ita("Uchi", hane.Uchi)
		local obi = ita("Obi", hane.Obi)
		local soto = ita("Soto", hane.Soto)
		local hashiSize = Vector3.new(hane.Hashi.Atsusa, hane.Hashi.Chord, hane.Hashi.Span) * scale
		local hashi = newPart(model, `Hashi{if side > 0 then "Migi" else "Hidari"}`, true, hashiSize, hane.Hashi.Iro)
		table.insert(parts, hashi)
		table.insert(cframes, CFrame.identity)
		table.insert(
			tsubasa,
			{ side = side, uchi = uchi, obi = obi, soto = soto, hashi = hashi, hashiMuki = hashiMukiOf(side) }
		)
	end
	model.Parent = folderOf()
	addCount("Tsukuri")
	return {
		model = model,
		buhin = buhin,
		tsubasa = tsubasa,
		parts = parts,
		cframes = cframes,
		jotai = Narukami.newJotai(now, ichi, yonda),
		ichi = ichi,
		muki = CFrame.lookAt(Vector3.zero, look),
		bank = 0,
		mae = { x = look.X, y = look.Y, z = look.Z },
		hane = Narukami.haneOf("Mawaru", now, params),
	}
end

-- 鷹を消す。理由を確かめる用の Attribute に書く
local function removeTaka(riyu: string)
	local current = taka
	if not current then
		return
	end
	taka = nil
	current.model:Destroy()
	local f = folderOf()
	addCount("Keshi")
	f:SetAttribute("KeshiRiyu", riyu)
	f:SetAttribute("Jotai", nil)
end

local step: (dt: number) -> ()

-- 鷹を連れる個体を替える。Heartbeat は個体がいる間だけつなぐ
local function setKotai(model: Model?, riyu: string)
	if kotai == model then
		return
	end
	removeTaka(riyu)
	if connection then
		connection:Disconnect()
		connection = nil
	end
	kotai = model
	maeIchi = nil
	hiji = nil
	tekubi = nil
	udeSagashiAt = 0
	if model then
		connection = RunService.Heartbeat:Connect(step)
	end
	folderOf():SetAttribute("Heartbeat", model ~= nil)
end

-- 戦闘の画面か（戦闘のフェーズの出撃メンバーで、イベントシーンの再生中でない）
local function isVisible(): boolean
	local partyState = PartyClient.get()
	local me = PartyClient.me()
	return BattleStatus.isVisible(
		if partyState then partyState.phase else nil,
		me == nil or me.waiting,
		EventSceneController.isPlaying()
	)
end

-- 個体が実体化圏の中か。自分のキャラクター（いなければカメラ）から水平に測る（出入りの半径に差があるので、縁で出入りを繰り返さない）
local function isNear(position: Vector3): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local origin: Vector3
	if root and root:IsA("BasePart") then
		origin = root.Position
	else
		local camera = Workspace.CurrentCamera
		if not camera then
			return false
		end
		origin = camera.CFrame.Position
	end
	local distance = Jittaikaken.nearestDistance({ x = position.X, z = position.Z }, { { x = origin.X, z = origin.Z } })
	return Jittaikaken.shouldAppear(taka ~= nil, distance, Config.Jittaikaken)
end

-- 左の前腕の肘と手首を探す。骨の体は骨（名前は Hayate.rbxmx の LeftForeArm・LeftHand）、R15 の体は部品
local function findUde(model: Model, now: number)
	if hiji and hiji.Parent and tekubi and tekubi.Parent then
		return
	end
	hiji, tekubi = nil, nil
	if now < udeSagashiAt then
		return
	end
	udeSagashiAt = now + UDE_SAGASHI
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Bone") then
			if descendant.Name == "LeftForeArm" then
				hiji = descendant
			elseif descendant.Name == "LeftHand" then
				tekubi = descendant
			end
		end
	end
	if not hiji or not tekubi then
		hiji = model:FindFirstChild("LeftLowerArm")
		tekubi = model:FindFirstChild("LeftHand")
	end
end

-- 骨か部品の今の位置（骨は描画するときの位置。Appearance.headPositionOf と同じ）
local function positionOf(instance: Instance?): Vector3?
	if not instance then
		return nil
	elseif instance:IsA("Bone") then
		return instance.TransformedWorldCFrame.Position
	elseif instance:IsA("BasePart") then
		return instance.Position
	end
	return nil
end

-- 止まる位置（左の前腕の上）。腕が無ければ nil
local function udeIchiOf(root: BasePart): Narukami.Point?
	local tomaru = Config.Narukami.Tomaru
	if not tomaru.Yuko then
		return nil
	end
	local from, to = positionOf(hiji), positionOf(tekubi)
	if not from or not to then
		return nil
	end
	local at = from:Lerp(to, tomaru.Ude)
		+ Vector3.yAxis * tomaru.Ue * Config.Narukami.Scale
		- root.CFrame.RightVector * tomaru.Yoko
	return { x = at.X, y = at.Y, z = at.Z }
end

-- 体の水平の正面。向きが無ければ -Z
local function flatLookOf(root: BasePart): Vector3
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	return if flat.Magnitude > 1e-3 then flat.Unit else Vector3.new(0, 0, -1)
end

-- 今の鷹の位置と向きと翼の角度から、全部の部品の CFrame を置く
local function place(current: Taka)
	local params = Config.Narukami
	local scale = params.Scale
	local hane = params.Hane
	local body = CFrame.new(current.ichi.x, current.ichi.y, current.ichi.z) * current.muki
	local cframes = current.cframes
	local index = 0
	for _, item in current.buhin do
		index += 1
		cframes[index] = body * item.offset
	end
	local angles = current.hane
	for _, wing in current.tsubasa do
		local side = wing.side
		local kata = body
			* CFrame.new(side * hane.Kata[1] * scale, hane.Kata[2] * scale, hane.Kata[3] * scale)
			* CFrame.Angles(0, -side * math.rad(angles.ushiro), 0)
			* CFrame.Angles(0, 0, side * math.rad(angles.ue))
			* CFrame.Angles(math.rad(angles.hineri), 0, 0)
		local uchi = hane.Uchi
		cframes[index + 1] = kata * CFrame.new(side * uchi.Span / 2 * scale, -uchi.Shita * scale, uchi.Mae * scale)
		local obi = hane.Obi
		cframes[index + 2] = kata * CFrame.new(side * obi.Span / 2 * scale, -obi.Shita * scale, obi.Mae * scale)
		local hijiCFrame = kata
			* CFrame.new(side * uchi.Span * scale, 0, 0)
			* CFrame.Angles(0, 0, side * math.rad(angles.hiji))
		local soto = hane.Soto
		cframes[index + 3] = hijiCFrame
			* CFrame.new(side * soto.Span / 2 * scale, -soto.Shita * scale, soto.Mae * scale)
		local hashi = hane.Hashi
		cframes[index + 4] = hijiCFrame
			* CFrame.new(side * (soto.Span + hashi.Span / 2) * scale, -hashi.Shita * scale, hashi.Mae * scale)
			* wing.hashiMuki
		index += 4
	end
	Workspace:BulkMoveTo(current.parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
end

-- 鷹を1フレーム進める。now はサーバーの時刻（型の判定の時刻と同じ時間軸）
local function advance(current: Taka, model: Model, root: BasePart, now: number, dt: number)
	local params = Config.Narukami
	local position = root.Position
	-- 個体が止まっているか
	local before = maeIchi
	if not before then
		ugoitaAt = now
	elseif dt > 0 then
		local moved = Vector3.new(position.X - before.X, 0, position.Z - before.Z).Magnitude / dt
		if moved > params.Tomaru.UgokiSokudo then
			ugoitaAt = now
		end
	end
	maeIchi = position
	findUde(model, now)
	local ude = udeIchiOf(root)
	local raw = model:GetAttribute(HANTEI_ATTRIBUTE)
	local hanteiAt = if type(raw) == "number" then raw else nil
	local look = flatLookOf(root)
	local mawari = Narukami.mawariOf(position.X, position.Y, position.Z, now, params)
	local maeJotai = current.jotai
	local jotai = Narukami.tsugi(maeJotai, {
		now = now,
		hanteiAt = hanteiAt,
		shizuka = Narukami.shizukaOf(now, ugoitaAt, hanteiAt, params),
		ude = ude ~= nil,
		ichi = current.ichi,
		saki = Narukami.kyukoSakiOf(position.X, position.Y, position.Z, look.X, look.Z, params),
	}, params)
	current.jotai = jotai
	if jotai.kind ~= maeJotai.kind then
		folderOf():SetAttribute("Jotai", jotai.kind)
		if jotai.kind == "Kyuko" then
			addCount("Kyuko")
		end
	end
	local ichi = Narukami.ichiOf(jotai, now, mawari, ude, params)
	-- 体の向き。止まる間は個体の正面へ起こす。飛ぶ間は動いた向きへ向け、曲がる向きへ傾ける
	local desired: CFrame
	if jotai.kind == "Tomaru" then
		current.bank = Narukami.yoseOf(current.bank, 0, dt, params.MukiYose)
		desired = CFrame.lookAt(Vector3.zero, look) * CFrame.Angles(math.rad(params.Tomaru.Pitch), 0, 0)
	else
		local forward =
			Narukami.mukiOf(ichi.x - current.ichi.x, ichi.y - current.ichi.y, ichi.z - current.ichi.z, params)
		if forward then
			local bank = Narukami.bankOf(current.mae.x, current.mae.z, forward.x, forward.z, dt, params)
			current.bank = Narukami.yoseOf(current.bank, bank, dt, params.MukiYose)
			current.mae = forward
		end
		local mae = current.mae
		desired = CFrame.lookAt(Vector3.zero, Vector3.new(mae.x, mae.y, mae.z))
			* CFrame.Angles(0, 0, math.rad(current.bank))
	end
	local alpha = 1 - math.exp(-params.MukiYose * math.max(dt, 0))
	current.muki = current.muki:Lerp(desired, alpha)
	current.ichi = ichi
	-- 翼の角度
	local target = Narukami.haneOf(jotai.kind, now, params)
	local rate = params.HaneYose
	current.hane = {
		ue = Narukami.yoseOf(current.hane.ue, target.ue, dt, rate),
		ushiro = Narukami.yoseOf(current.hane.ushiro, target.ushiro, dt, rate),
		hineri = Narukami.yoseOf(current.hane.hineri, target.hineri, dt, rate),
		hiji = Narukami.yoseOf(current.hane.hiji, target.hiji, dt, rate),
	}
	place(current)
end

step = function(dt: number)
	local model = kotai
	if not model then
		return
	end
	if not model:IsDescendantOf(Workspace) then
		setKotai(nil, "Kieta")
		return
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid then
		removeTaka("Buhin")
		return
	end
	if humanoid.Health <= 0 then
		-- 倒れた個体はもう出直さない（消えるまでの間も描かない）
		setKotai(nil, "Taore")
		return
	end
	if not isVisible() then
		removeTaka("Gamen")
		return
	end
	if not isNear(root.Position) then
		removeTaka("Toi")
		return
	end
	local now = Workspace:GetServerTimeNow()
	local current = taka
	if not current then
		local raw = model:GetAttribute(HANTEI_ATTRIBUTE)
		local position = root.Position
		local params = Config.Narukami
		current = build(
			now,
			Narukami.mawariOf(position.X, position.Y, position.Z, now, params),
			flatLookOf(root),
			if type(raw) == "number" then raw else nil
		)
		taka = current
		maeIchi = nil
		folderOf():SetAttribute("Jotai", "Mawaru")
	end
	advance(current :: Taka, model, root, now, dt)
end

-- イベントシーンの鷹（#184）。戦闘の鷹とは別に、シーンの役者の腕の上に出して飛び立たせる
local sceneTaka: Taka? = nil
local sceneConnection: RBXScriptConnection? = nil

local function clearSceneTaka()
	if sceneConnection then
		sceneConnection:Disconnect()
		sceneConnection = nil
	end
	if sceneTaka then
		sceneTaka.model:Destroy()
		sceneTaka = nil
	end
	folderOf():SetAttribute("SceneJotai", nil)
end

-- 役者の左の前腕の肘と手首（骨か部品）
local function sceneUdeOf(model: Model): (Instance?, Instance?)
	local from: Instance?, to: Instance? = nil, nil
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Bone") then
			if descendant.Name == "LeftForeArm" then
				from = descendant
			elseif descendant.Name == "LeftHand" then
				to = descendant
			end
		end
	end
	if not from or not to then
		return model:FindFirstChild("LeftLowerArm"), model:FindFirstChild("LeftHand")
	end
	return from, to
end

-- シーンの鷹の腕の上の位置。腕が無ければ肩の高さの横
local function sceneTomariOf(root: BasePart, from: Instance?, to: Instance?): Narukami.Point
	local params = Config.Narukami
	local s = params.Scene
	local a, b = positionOf(from), positionOf(to)
	local base = if a and b then a:Lerp(b, params.Tomaru.Ude) else root.Position + Vector3.yAxis * 1.5
	local at = base + Vector3.yAxis * s.Ue * params.Scale - root.CFrame.RightVector * s.Yoko
	return { x = at.X, y = at.Y, z = at.Z }
end

local function onSceneNarukami(model: Model?, dousa: string?)
	clearSceneTaka()
	if not model then
		return
	end
	local rootInstance = model:FindFirstChild("HumanoidRootPart")
	if not rootInstance or not rootInstance:IsA("BasePart") then
		return
	end
	local root: BasePart = rootInstance
	local params = Config.Narukami
	local from, to = sceneUdeOf(model)
	local start = sceneTomariOf(root, from, to)
	local look = flatLookOf(root)
	local current = build(Workspace:GetServerTimeNow(), start, look, nil)
	sceneTaka = current
	folderOf():SetAttribute("SceneJotai", dousa)
	local startedAt = os.clock()
	if dousa == "Tobitatsu" then
		local sun = Lighting:GetSunDirection()
		local houkou = Narukami.tobitatsuHoukouOf({ x = sun.X, y = sun.Y, z = sun.Z }, params)
		local muki = CFrame.lookAt(Vector3.zero, Vector3.new(houkou.x, houkou.y, houkou.z))
		sceneConnection = RunService.Heartbeat:Connect(function()
			local t = os.clock() - startedAt
			if t >= params.Scene.Byo then
				clearSceneTaka()
				return
			end
			current.ichi = Narukami.tobitatsuOf(start, houkou, t, params)
			current.muki = muki
			current.hane = Narukami.haneOf("Mawaru", t, params)
			place(current)
		end)
	else
		local muki = CFrame.lookAt(Vector3.zero, look) * CFrame.Angles(math.rad(params.Scene.Pitch), 0, 0)
		sceneConnection = RunService.Heartbeat:Connect(function()
			current.ichi = sceneTomariOf(root, from, to)
			current.muki = muki
			current.hane = Narukami.haneOf("Tomaru", os.clock() - startedAt, params)
			place(current)
		end)
	end
	place(current)
end

-- 個体のフォルダを見張る
local function watchFolder(kotaiFolder: Instance)
	kotaiFolder.ChildAdded:Connect(function(child)
		if child.Name == KOTAI_NAME and child:IsA("Model") then
			setKotai(child, "Kieta")
		end
	end)
	kotaiFolder.ChildRemoved:Connect(function(child)
		if child == kotai then
			setKotai(nil, "Kieta")
		end
	end)
	local present = kotaiFolder:FindFirstChild(KOTAI_NAME)
	if present and present:IsA("Model") then
		setKotai(present, "Kieta")
	end
end

function NarukamiController.start()
	EventSceneController.narukami:Connect(onSceneNarukami)
	local kotaiFolder = Workspace:FindFirstChild(KOTAI_FOLDER)
	if kotaiFolder then
		watchFolder(kotaiFolder)
		return
	end
	local waiting: RBXScriptConnection? = nil
	waiting = Workspace.ChildAdded:Connect(function(child)
		if child.Name == KOTAI_FOLDER then
			if waiting then
				waiting:Disconnect()
			end
			watchFolder(child)
		end
	end)
end

return NarukamiController
