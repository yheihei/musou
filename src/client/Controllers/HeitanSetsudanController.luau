--!strict
-- 兵站切断の表示（#101 の PM判断 2026-11-04 20:49。本人の「下がってる感があるエフェクト」「敵も同じ」）。サーバーが切断の体に付けたタグ
-- （ReplicatedStorage.Shared.HeitanSetsudan の TAG。プレイヤー・上忍・首領の体と、下忍は部隊ごとに1体）を読み、自分の画面にだけ
-- 足元の沈んだ色の円・下へ落ちる粒・足元の短い文を出す。判定と能力値はサーバーだけが決め、ここは見た目だけ。
--
-- - 色だけに頼らず、粒の落ちる動きと文でも読ませる。頭上の名札と体力バー・敵味方の色・ガードの姿勢・無双の予兆は覆わない
--   （円は足元の暗い色で、文は頭上でなく足元に、体の手前へずらして出す）
-- - 全画面の効果と連続の通知は出さない。タグが外れたら（復旧・区域の外・戦闘の外）すぐ消す
-- - 自分の体の文はいつも出す。ほかの体の文は MAX_DISTANCE までで、スマホの小さい画面（Ui.isSumaho）では出さない（円と粒は出す）
-- - 倒れた体（体力 0）と、戦闘の画面の外（BattleStatus.isVisible。イベントシーンの再生中も）では隠す
-- - タグは読み込みから外れて戻っても付いたまま。体が読み込まれていなければ毎フレーム待ち、読み込みから外れた部品の分は作り直す
-- - 部品は体の HumanoidRootPart の下に置き（サーバーへは複製しない）、円は体の傾きによらず水平に保つ

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BattleStatus = require(ReplicatedStorage.Shared.BattleStatus)
local HeitanSetsudan = require(ReplicatedStorage.Shared.HeitanSetsudan)
local PartyClient = require(script.Parent.Parent.PartyClient)
local Ui = require(script.Parent.Parent.Ui)
local EventSceneController = require(script.Parent.EventSceneController)

local HeitanSetsudanController = {}

local player = Players.LocalPlayer

-- 足元の円の半径と厚み（スタッド）、色と透明度、足の裏から浮かせる高さ
local RING_RADIUS = 2.8
local RING_HEIGHT = 0.1
local RING_COLOR = Color3.fromRGB(44, 38, 66)
local RING_TRANSPARENCY = 0.4
local RING_LIFT = 0.15
-- 横にした円柱の軸（Z）を縦へ
local RING_KATAMUKI = CFrame.Angles(math.rad(90), 0, 0)

-- 下へ落ちる粒。腰の少し上から出し、重力で足元へ落とす
local TSUBU_HEIGHT = 1
local TSUBU_RATE = 9
local TSUBU_LIFETIME = NumberRange.new(0.7, 1)
local TSUBU_SPEED = NumberRange.new(1, 2.5)
local TSUBU_SPREAD = Vector2.new(50, 50)
local TSUBU_GRAVITY = Vector3.new(0, -9, 0)
local TSUBU_SIZE = NumberSequence.new(0.28, 0.08)
local TSUBU_TRANSPARENCY = NumberSequence.new(0.1, 1)
local TSUBU_COLOR = ColorSequence.new(Color3.fromRGB(70, 60, 104))

-- 足元の文。ほかの体の文を出す距離（スタッド）、足の裏からの高さ、体の手前へずらす量（カメラの向きのスタッド）、大きさ
local MAX_DISTANCE = 70
local MOJI_LIFT = 0.8
local MOJI_MAE = 2
local MOJI_SIZE = UDim2.fromOffset(190, 22)
local MOJI_PX = 14
local MOJI_COLOR = Color3.fromRGB(202, 192, 232)
local MOJI_FUCHI = Color3.fromRGB(16, 13, 24)

-- 作った部品1体分
type Hyoji = {
	root: BasePart,
	humanoid: Humanoid,
	-- 足の裏の HumanoidRootPart の中心からの深さ
	ashi: number,
	ring: CylinderHandleAdornment,
	attachment: Attachment,
	emitter: ParticleEmitter,
	moji: BillboardGui,
}

-- タグの付いた体から引く、作った部品（読み込みを待っている体は false）
local hyoji: { [Instance]: Hyoji | false } = {}

local function kesu(item: Hyoji)
	item.ring:Destroy()
	item.attachment:Destroy()
	item.moji:Destroy()
end

local function tsukuru(model: Model, root: BasePart, humanoid: Humanoid): Hyoji
	local ring = Instance.new("CylinderHandleAdornment")
	ring.Name = "HeitanSetsudanRing"
	ring.Adornee = root
	ring.Radius = RING_RADIUS
	ring.Height = RING_HEIGHT
	ring.Color3 = RING_COLOR
	ring.Transparency = RING_TRANSPARENCY
	ring.AlwaysOnTop = false
	ring.Parent = root

	local attachment = Instance.new("Attachment")
	attachment.Name = "HeitanSetsudanTsubu"
	attachment.Position = Vector3.new(0, TSUBU_HEIGHT, 0)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = TSUBU_RATE
	emitter.Lifetime = TSUBU_LIFETIME
	emitter.Speed = TSUBU_SPEED
	emitter.SpreadAngle = TSUBU_SPREAD
	emitter.EmissionDirection = Enum.NormalId.Bottom
	emitter.Acceleration = TSUBU_GRAVITY
	emitter.Size = TSUBU_SIZE
	emitter.Transparency = TSUBU_TRANSPARENCY
	emitter.Color = TSUBU_COLOR
	emitter.LightEmission = 0
	emitter.Parent = attachment
	attachment.Parent = root

	local ashi = root.Size.Y / 2 + humanoid.HipHeight
	local moji = Instance.new("BillboardGui")
	moji.Name = "HeitanSetsudanMoji"
	moji.Adornee = root
	moji.Size = MOJI_SIZE
	moji.StudsOffset = Vector3.new(0, MOJI_LIFT - ashi, MOJI_MAE)
	moji.LightInfluence = 0
	moji.AlwaysOnTop = false
	-- 自分の体は距離で消さない
	moji.MaxDistance = if model == player.Character then math.huge else MAX_DISTANCE
	local label = Ui.text({
		Name = "Moji",
		Size = UDim2.fromScale(1, 1),
		Text = HeitanSetsudan.HYOJI_TEXT,
		Font = Ui.Font.Bold,
		TextSize = MOJI_PX,
		TextColor3 = MOJI_COLOR,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextStrokeColor3 = MOJI_FUCHI,
		TextStrokeTransparency = 0.2,
	})
	label.Parent = moji
	moji.Parent = root

	return {
		root = root,
		humanoid = humanoid,
		ashi = ashi,
		ring = ring,
		attachment = attachment,
		emitter = emitter,
		moji = moji,
	}
end

-- 体の部品がそろっていれば部品を作る（無ければ false のまま次のフレームで確かめる）
local function dekireba(instance: Instance): Hyoji | false
	if not instance:IsA("Model") then
		return false
	end
	local model = instance :: Model
	local root = model:FindFirstChild("HumanoidRootPart")
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid then
		return false
	end
	return tsukuru(model, root, humanoid)
end

local function hazusu(instance: Instance)
	local item = hyoji[instance]
	if item then
		kesu(item)
	end
	hyoji[instance] = nil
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

local function step()
	if next(hyoji) == nil then
		return
	end
	local visible = isVisible()
	local sumaho = Ui.isSumaho()
	for instance, item in hyoji do
		local current = item
		-- 読み込みから外れた部品は作り直す（タグは付いたまま）
		if current and not current.root.Parent then
			kesu(current)
			current = false
			hyoji[instance] = false
		end
		if not current then
			current = dekireba(instance)
			hyoji[instance] = current
		end
		if current then
			local alive = visible and current.humanoid.Health > 0
			current.emitter.Enabled = alive
			current.ring.Visible = alive
			current.moji.Enabled = alive and (instance == player.Character or not sumaho)
			if alive then
				-- 体が倒れて傾いても円は水平に保つ
				local root = current.root
				local ashimoto = root.Position - Vector3.new(0, current.ashi - RING_LIFT, 0)
				current.ring.CFrame = root.CFrame:ToObjectSpace(CFrame.new(ashimoto) * RING_KATAMUKI)
			end
		end
	end
end

function HeitanSetsudanController.start()
	CollectionService:GetInstanceAddedSignal(HeitanSetsudan.TAG):Connect(function(instance: Instance)
		if hyoji[instance] == nil then
			hyoji[instance] = false
		end
	end)
	CollectionService:GetInstanceRemovedSignal(HeitanSetsudan.TAG):Connect(hazusu)
	for _, instance in CollectionService:GetTagged(HeitanSetsudan.TAG) do
		hyoji[instance] = false
	end
	RunService.Heartbeat:Connect(step)
end

return HeitanSetsudanController
