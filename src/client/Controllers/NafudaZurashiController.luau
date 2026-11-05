--!strict
-- 頭上の名札の重なりを、自分の画面でだけほどく（#119 の PM判断 10/21 21:18）。
-- 上忍と首領の個体（workspace.JoninKotai）とプレイヤーのキャラクターの名札（Appearance.luau の NameTag。頭は Appearance.headOf で、
-- 骨の体は頭の骨）の名前の文字が
-- 画面の上で重なるときだけ、名前の文字の行を短く上へずらし、密集して収まらない名前は文字を一時的に抑える。
-- 決め方は ReplicatedStorage.Shared.NafudaZurashi、値は Config.luau の NafudaZurashi 節にある。
--
-- - 変えるのは、名札の中の名前の TextLabel の位置と文字の透明度だけ（このクライアントの中だけで、サーバーへは複製しない）。
--   動揺の札の文字は、名前のすぐ上の行を保つように名前と同じだけ動かす（#123）。
--   名札の BillboardGui の位置、軍の色の体力バー、個体、AI や物理の位置は変えない。名前の複製や説明の札は出さず、
--   文字の大きさも変えない
-- - 見ている対象（ミニマップの詳細の上段と下段に出している味方軍と敵軍の武将。MinimapController.chumokuListOf。#119 の PM判断
--   2026-10-23 20:01・21:14）の上忍と首領の名前を一番先に残し（両段の武将どうしは近い順）、次に自分のキャラクターから近い名前、
--   自分の名札を最後にする
-- - 毎フレーム（カメラを動かした後）決め直すが、前のフレームの段を先に試すので、重なった名前の上下は入れ替わらない。
--   重なりが解けたら元の位置へ戻し、抑えた文字も戻す
-- - 名札が画面の外・カメラの後ろ・名札を見せる距離（MaxDistance）の外にあるときと、戦闘の画面の外（BattleStatus.isVisible）
--   では、ずらしも抑えも外す
-- - テストプレイでの確認用に、割り当て（NafudaZurashi.describe。「Jonin/ShikenJonin1:0,Jonin/ShikenJonin2:1」の形で、
--   文字を抑えた名前は「:-」、プレイヤーは「Player/UserId」）を LocalPlayer の Attribute の NafudaZurashi に書く。
--   サーバーへは複製しないので、Studio の execute_luau の Client で読む

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local BattleStatus = require(ReplicatedStorage.Shared.BattleStatus)
local Config = require(ReplicatedStorage.Shared.Config)
local NafudaZurashi = require(ReplicatedStorage.Shared.NafudaZurashi)
local PartyClient = require(script.Parent.Parent.PartyClient)
local EventSceneController = require(script.Parent.EventSceneController)
local MinimapController = require(script.Parent.MinimapController)

local NafudaZurashiController = {}

local player = Players.LocalPlayer

-- 名札の名前（Appearance.luau）、上忍と首領の個体を置くフォルダ（JoninKotaiService.FOLDER）、確認用の Attribute の名前
local NAME_TAG = "NameTag"
local DOYO_TAG = "Doyo"
local KOTAI_FOLDER = "JoninKotai"
local ATTRIBUTE = "NafudaZurashi"

-- 名前の TextLabel の、ずらす前の位置と文字の透明度
type Moto = {
	position: UDim2,
	text: number,
	stroke: number,
}

-- 今のフレームの名札1つ
type Kouho = {
	fuda: NafudaZurashi.Fuda,
	label: TextLabel,
}

-- 名前の TextLabel から、ずらす前の値（名札が消えたら表からも消えるよう、弱い参照にする）
local motoOf: { [TextLabel]: Moto } = setmetatable({} :: { [TextLabel]: Moto }, { __mode = "k" }) :: any
-- 今ずらしているか抑えている名前
local touched: { [TextLabel]: boolean } = {}
-- 前のフレームの割り当て
local previous: NafudaZurashi.Wariate = {}

-- 名札を出す画面か（戦闘のフェーズの出撃メンバーで、イベントシーンの再生中でない）
local function isVisible(): boolean
	local partyState = PartyClient.get()
	local me = PartyClient.me()
	return BattleStatus.isVisible(
		if partyState then partyState.phase else nil,
		me == nil or me.waiting,
		EventSceneController.isPlaying()
	)
end

-- 見ている対象の武将のキャラクター ID の集まり。詳細の両段に出している上忍と首領
local function chumokuJonin(): { [string]: boolean }
	local set: { [string]: boolean } = {}
	for _, id in MinimapController.chumokuListOf() do
		set[id] = true
	end
	return set
end

-- モデルの名札を、今のフレームの名札にする。名札が見えていなければ nil
local function kouhoOf(model: Instance, id: string, camera: Camera, origin: Vector3): Kouho?
	if not model:IsA("Model") then
		return nil
	end
	local head = Appearance.headOf(model)
	local headPosition = head and Appearance.headPositionOf(head)
	if not head or not headPosition then
		return nil
	end
	local tag = head:FindFirstChild(NAME_TAG)
	if not tag or not tag:IsA("BillboardGui") or not tag.Enabled then
		return nil
	end
	local label = tag:FindFirstChildOfClass("TextLabel")
	if not label or label.Text == "" then
		return nil
	end
	local moto = motoOf[label]
	if not moto then
		moto = { position = label.Position, text = label.TextTransparency, stroke = label.TextStrokeTransparency }
		motoOf[label] = moto
		-- 上へずらした名前を、名札の枠の外にも出す
		tag.ClipsDescendants = false
	end
	local cameraPosition = camera.CFrame.Position
	if (headPosition - cameraPosition).Magnitude > tag.MaxDistance then
		return nil
	end
	-- 名札の枠の中心（StudsOffset はカメラの向きに沿う）
	local center = headPosition + camera.CFrame:VectorToWorldSpace(tag.StudsOffset) + tag.StudsOffsetWorldSpace
	local point, onScreen = camera:WorldToViewportPoint(center)
	if not onScreen or point.Z <= 0 then
		return nil
	end
	local bounds = label.TextBounds
	if bounds.X <= 0 or bounds.Y <= 0 then
		return nil
	end
	-- 名前の文字の枠の中心は、名札の枠の中心から、ずらす前の名前の行の中心まで下げた所（文字は行の真ん中に出る）
	local tagHeight = tag.Size.Y.Offset
	local labelHeight = label.Size.Y.Scale * tagHeight + label.Size.Y.Offset
	local top = moto.position.Y.Scale * tagHeight + moto.position.Y.Offset
	return {
		fuda = {
			id = id,
			x = point.X,
			y = point.Y - tagHeight / 2 + top + labelHeight / 2,
			width = bounds.X,
			height = bounds.Y,
			distance = (headPosition - origin).Magnitude,
		},
		label = label,
	}
end

-- 今のフレームで見えている名札
local function collect(camera: Camera): { Kouho }
	local list: { Kouho } = {}
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local origin = if root and root:IsA("BasePart") then root.Position else camera.CFrame.Position
	local chumoku = chumokuJonin()
	local folder = workspace:FindFirstChild(KOTAI_FOLDER)
	if folder then
		for _, model in folder:GetChildren() do
			local kouho = kouhoOf(model, `Jonin/{model.Name}`, camera, origin)
			if kouho then
				kouho.fuda.chumoku = chumoku[model.Name] == true
				table.insert(list, kouho)
			end
		end
	end
	for _, other in Players:GetPlayers() do
		local model = other.Character
		local kouho = model and kouhoOf(model, `Player/{other.UserId}`, camera, origin)
		if kouho then
			kouho.fuda.jibun = other == player
			table.insert(list, kouho)
		end
	end
	return list
end

-- 動揺の札（DaikatsuService）の文字を名前と同じだけ動かして、名前のすぐ上の行を保つ（#123）。
-- 札の無い名札では何もしない
local function doyoFollow(label: TextLabel, position: UDim2)
	local tag = label.Parent
	local head = tag and tag.Parent
	local doyo = head and head:FindFirstChild(DOYO_TAG)
	local text = doyo and doyo:FindFirstChild("Text")
	if text and text:IsA("TextLabel") and text.Position ~= position then
		text.Position = position
	end
end

-- 名前を元の位置と透明度に戻す
local function restore(label: TextLabel)
	local moto = motoOf[label]
	if not moto then
		return
	end
	if label.Position ~= moto.position then
		label.Position = moto.position
	end
	doyoFollow(label, moto.position)
	if label.TextTransparency ~= moto.text then
		label.TextTransparency = moto.text
	end
	if label.TextStrokeTransparency ~= moto.stroke then
		label.TextStrokeTransparency = moto.stroke
	end
end

-- 名前を段 dan へずらす。dan が nil なら文字を抑える（位置は前のまま）
local function apply(label: TextLabel, dan: number?)
	local moto = motoOf[label]
	if not moto then
		return
	end
	if dan == nil then
		label.TextTransparency = 1
		label.TextStrokeTransparency = 1
		return
	end
	local position = moto.position + UDim2.fromOffset(0, -dan * Config.NafudaZurashi.Step)
	if label.Position ~= position then
		label.Position = position
	end
	doyoFollow(label, position)
	if label.TextTransparency ~= moto.text then
		label.TextTransparency = moto.text
	end
	if label.TextStrokeTransparency ~= moto.stroke then
		label.TextStrokeTransparency = moto.stroke
	end
end

local function update()
	local camera = workspace.CurrentCamera
	local list = if camera and isVisible() then collect(camera) else {}
	local fudaList: { NafudaZurashi.Fuda } = {}
	local seen: { [TextLabel]: boolean } = {}
	for _, kouho in list do
		table.insert(fudaList, kouho.fuda)
		seen[kouho.label] = true
	end
	local wariate = NafudaZurashi.assign(fudaList, previous)
	previous = wariate
	for label in touched do
		if not seen[label] then
			restore(label)
			touched[label] = nil
		end
	end
	for _, kouho in list do
		apply(kouho.label, wariate[kouho.fuda.id])
		touched[kouho.label] = true
	end
	local text = NafudaZurashi.describe(fudaList, wariate)
	if player:GetAttribute(ATTRIBUTE) ~= text then
		player:SetAttribute(ATTRIBUTE, text)
	end
end

function NafudaZurashiController.start()
	-- カメラを動かした後に、そのフレームの名札の位置で決める
	RunService:BindToRenderStep("NafudaZurashi", Enum.RenderPriority.Camera.Value + 1, update)
end

return NafudaZurashiController
