--!strict
-- 斬る・蹴る技の手足の軌跡（#49 の PM判断 2026-10-30 15:45 の4「斬撃/蹴りは動きの方向を短い軌跡で」）。プレイヤー全員
-- （自分とほかの人）のキャラクターで、判定に見た目 Kiseki（Config.luau）が付いた技の間だけ、技の手足（Kiseki.luau）の先に
-- 短く細い Trail を自分の画面で引く（サーバーとほかのクライアントへは複製しない）。判定と命中は変えない。
--
-- - サーバーが行動の始めに書くキャラクターの Attribute（Action・ActionStep・ActionDuration・ActionStartedAt）から、サーバーと
--   同じタイムライン（KogekiYotei）で出す間を求め（Kiseki.of）、サーバーの時間軸（GetServerTimeNow − ActionStartedAt）で
--   出し入れする。行動を知るのが遅れたら残りの間だけ出し、出す間を過ぎてから知った技は出さない。行動が変わったらすぐ止める
-- - 帯の両端は根元の部品（HumanoidRootPart）に付けた2つの Attachment で、出している間は Heartbeat ごとに、手足の関節の今の
--   位置（R15 の体は前腕・すねの部品の関節の Attachment の WorldPosition、骨の体は関節の骨の TransformedWorldCFrame）から
--   Kiseki.hashiOf の所へ動かす。骨を Trail の端に直接使える（Bone は Attachment の仲間）かを Studio で確かめていないので、
--   R15 の体と同じ形にした。背面の Studio でも値を確かめられるよう、描画のたびでなく Heartbeat で回す
-- - 関節が見つからない手足（作りの違う体）には引かない。体が替わったら（再出現）、新しい体で作り直す
-- - その体がその技で手足を動かすモーションを流さないとき（Kiseki.ugokuOf。今は R15 の体の手裏剣セットで、酉花など）は引かない。
--   手足が止まったままで軌跡では技が見えないので、サーバーが仮の板を出す（#49 の PM判断 2026-10-30 17:45 の1。二重に出さない）。
--   引かなかった技は、workspace の Folder の Kiseki（自分の画面にだけある）の Attribute に、回数（Kari）と最後の技（KariWaza）を書く
-- - 確かめるために、Trail（名前は TRAIL_PREFIX と手足。根元の部品の子）の Attribute に、出した回数（Kaisu）、知るのが遅れて
--   出せなかった回数（Miokuri）、最後の技（Waza。行動と段）、予定の間（Yotei。行動の開始からの秒の「始め-終わり」）、その技を
--   知った時と、最後に出し始めた時と止めた時の行動の開始からの秒（Shitta・Hajime・Owari）を書く。サーバーへは複製しないので、
--   Studio の execute_luau の Client で読む

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Characters = require(ReplicatedStorage.Shared.Characters)
local Kiseki = require(ReplicatedStorage.Shared.Kiseki)
local MotionPlayer = require(ReplicatedStorage.Shared.MotionPlayer)

local KisekiController = {}

-- Trail の名前の頭（後ろに手足の名前）と、帯の両端の Attachment の名前の後ろ
local TRAIL_PREFIX = "Kiseki"
local UCHI_SUFFIX = "Uchi"
local SOTO_SUFFIX = "Soto"
-- 確かめる値を書く Folder の名前（workspace の子。自分の画面にだけある）
local FOLDER_NAME = "Kiseki"
-- 軌跡の色・透明度（出た所から消える所へ）・帯の幅の倍率（同じ）・残る秒数・長さの上限と、新しい節を足す最短の動き
-- （スタッド）・光り方。白く細く短くして、敵や予兆を覆わない
local TRAIL_COLOR = ColorSequence.new(Color3.fromRGB(240, 244, 255))
local TRAIL_TRANSPARENCY = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.3),
	NumberSequenceKeypoint.new(1, 1),
})
local TRAIL_WIDTH = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(1, 0.25),
})
local TRAIL_LIFETIME = 0.15
local TRAIL_MAX_LENGTH = 6
local TRAIL_MIN_LENGTH = 0.05
local TRAIL_LIGHT_EMISSION = 0.5

-- 手足1つの軌跡。uchi と soto は関節（R15 の体は Attachment、骨の体は Bone）、uchiHashi と sotoHashi は帯の両端
type Te = {
	trail: Trail,
	uchiHashi: Attachment,
	sotoHashi: Attachment,
	uchi: Instance,
	soto: Instance,
	kansetsu: Kiseki.Kansetsu,
	kaisu: number,
	miokuri: number,
}

-- キャラクター1体。te は手足ごとの軌跡（関節が見つからない手足は false）。yotei は今の行動の手足と出す間（無ければ出さない）、
-- dashita は今の行動で軌跡を出したか
type Rig = {
	player: Player,
	character: Model,
	root: BasePart,
	te: { [string]: Te | false },
	yotei: Kiseki.Yotei?,
	startedAt: number,
	dashita: boolean,
	connection: RBXScriptConnection,
}

local rigs: { [Model]: Rig } = {}
local container: Folder? = nil
-- 手足を動かすモーションが無くて引かなかった技の数
local kariKaisu = 0

-- キャラクターの ID。見た目を当てた後はキャラクターの Attribute に、その前は Player の Attribute にある
local function characterIdOf(character: Model, player: Player): string
	for _, source in { character, player } :: { Instance } do
		local id = source:GetAttribute("CharacterId")
		if type(id) == "string" and Characters.get(id) then
			return id
		end
	end
	return Characters.DEFAULT_ID
end

local function numberAttribute(instance: Instance, name: string): number?
	local value = instance:GetAttribute(name)
	return if type(value) == "number" then value else nil
end

-- 体の関節 joint（R15 の関節の名前）。骨の体は骨、R15 の体は部品 partName の中の Attachment。無ければ nil
local function kansetsuOf(character: Model, boneBody: boolean, partName: string, joint: string): Instance?
	if boneBody then
		local name = Kiseki.boneOf(joint)
		if not name then
			return nil
		end
		for _, descendant in character:GetDescendants() do
			if descendant:IsA("Bone") and descendant.Name == name then
				return descendant
			end
		end
		return nil
	end
	local part = character:FindFirstChild(partName)
	local attachment = part and part:FindFirstChild(Kiseki.r15AttachmentOf(joint))
	return if attachment and attachment:IsA("Attachment") then attachment else nil
end

-- 関節の今の位置。骨は描画するモーションの姿の位置
local function positionOf(joint: Instance): Vector3
	if joint:IsA("Bone") then
		return joint.TransformedWorldCFrame.Position
	end
	return (joint :: Attachment).WorldPosition
end

-- 手足 teashi の軌跡。初めてなら関節を探して作る。関節が見つからなければ nil
local function teOf(rig: Rig, teashi: Kiseki.Teashi): Te?
	local known = rig.te[teashi]
	if known ~= nil then
		return if known then known else nil
	end
	local kansetsu = Kiseki.KANSETSU[teashi]
	local boneBody = Appearance.isBoneBody(rig.character)
	local uchi = kansetsuOf(rig.character, boneBody, kansetsu.part, kansetsu.uchi)
	local soto = kansetsuOf(rig.character, boneBody, kansetsu.part, kansetsu.soto)
	if not uchi or not soto then
		rig.te[teashi] = false
		return nil
	end
	local name = `{TRAIL_PREFIX}{teashi}`
	local uchiHashi = Instance.new("Attachment")
	uchiHashi.Name = name .. UCHI_SUFFIX
	uchiHashi.Parent = rig.root
	local sotoHashi = Instance.new("Attachment")
	sotoHashi.Name = name .. SOTO_SUFFIX
	sotoHashi.Parent = rig.root
	local trail = Instance.new("Trail")
	trail.Name = name
	trail.Attachment0 = uchiHashi
	trail.Attachment1 = sotoHashi
	trail.Color = TRAIL_COLOR
	trail.Transparency = TRAIL_TRANSPARENCY
	trail.WidthScale = TRAIL_WIDTH
	trail.Lifetime = TRAIL_LIFETIME
	trail.MaxLength = TRAIL_MAX_LENGTH
	trail.MinLength = TRAIL_MIN_LENGTH
	trail.LightEmission = TRAIL_LIGHT_EMISSION
	trail.LightInfluence = 0
	trail.FaceCamera = false
	trail.Enabled = false
	trail:SetAttribute("Kaisu", 0)
	trail:SetAttribute("Miokuri", 0)
	trail:SetAttribute("Karada", if boneBody then "Bone" else "R15")
	trail.Parent = rig.root
	local te: Te = {
		trail = trail,
		uchiHashi = uchiHashi,
		sotoHashi = sotoHashi,
		uchi = uchi,
		soto = soto,
		kansetsu = kansetsu,
		kaisu = 0,
		miokuri = 0,
	}
	rig.te[teashi] = te
	return te
end

-- 帯の両端を、手足の関節の今の位置へ動かす
local function ugokasu(te: Te)
	local uchi, soto = Kiseki.hashiOf(positionOf(te.uchi), positionOf(te.soto), te.kansetsu)
	te.uchiHashi.WorldPosition = uchi
	te.sotoHashi.WorldPosition = soto
end

-- 出している軌跡を止める（出た分は Lifetime で消える）。keika は止めた時の行動の開始からの秒
local function tomeru(rig: Rig, keika: number)
	for _, te in rig.te do
		if te and te.trail.Enabled then
			te.trail.Enabled = false
			te.trail:SetAttribute("Owari", keika)
		end
	end
end

-- 確かめる値を書く Folder（無ければ作る）
local function folderOf(): Folder
	local folder = container
	if folder and folder.Parent then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created:SetAttribute("Kari", kariKaisu)
	created.Parent = workspace
	container = created
	return created
end

-- 行動が変わったら、前の行動の軌跡を止め、今の行動で軌跡を引く手足と出す間を読み直す
local function yominaosu(rig: Rig)
	local character = rig.character
	tomeru(rig, workspace:GetServerTimeNow() - rig.startedAt)
	rig.yotei = nil
	local action = character:GetAttribute("Action")
	local startedAt = numberAttribute(character, "ActionStartedAt")
	if type(action) ~= "string" or not startedAt then
		return
	end
	local step = numberAttribute(character, "ActionStep")
	local characterId = characterIdOf(character, rig.player)
	local yotei = Kiseki.of(characterId, action, step, numberAttribute(character, "ActionDuration"))
	if not yotei then
		return
	end
	local waza = if step then `{action}{step}` else action
	-- 手足を動かすモーションの無い体は、サーバーが仮の板を出すので引かない
	if not Kiseki.ugokuOf(MotionPlayer.tests(), characterId, action, step, Appearance.motionBodyOf(character)) then
		kariKaisu += 1
		local folder = folderOf()
		folder:SetAttribute("KariWaza", `{character.Name} {waza}`)
		folder:SetAttribute("Kari", kariKaisu)
		return
	end
	rig.yotei = yotei
	rig.startedAt = startedAt
	rig.dashita = false
	local mado = string.format("%.3f-%.3f", yotei.mado.from, yotei.mado.to)
	local shitta = workspace:GetServerTimeNow() - startedAt
	for _, teashi in yotei.teashi do
		local te = teOf(rig, teashi)
		if te then
			te.trail:SetAttribute("Waza", waza)
			te.trail:SetAttribute("Yotei", mado)
			te.trail:SetAttribute("Shitta", shitta)
		end
	end
end

-- 出す間を過ぎてから知った（一度も出せなかった）技を数える
local function miokuru(rig: Rig, yotei: Kiseki.Yotei)
	for _, teashi in yotei.teashi do
		local te = rig.te[teashi]
		if te then
			te.miokuri += 1
			te.trail:SetAttribute("Miokuri", te.miokuri)
		end
	end
end

local function hazusu(character: Model)
	local rig = rigs[character]
	if rig then
		rig.connection:Disconnect()
		rigs[character] = nil
	end
end

local function watch(player: Player, character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root or not root:IsA("BasePart") or character.Parent == nil then
		return
	end
	hazusu(character)
	local rig: Rig = {
		player = player,
		character = character,
		root = root,
		te = {},
		yotei = nil,
		startedAt = 0,
		dashita = false,
		-- 待機に戻ったとき（Action が nil になったとき）も ActionStartedAt は変わる
		connection = character:GetAttributeChangedSignal("ActionStartedAt"):Connect(function()
			local current = rigs[character]
			if current then
				yominaosu(current)
			end
		end),
	}
	rigs[character] = rig
	yominaosu(rig)
end

-- 出す間の軌跡を出し入れし、出している軌跡の両端を手足へ動かす
local function mawaru()
	local now = workspace:GetServerTimeNow()
	for character, rig in rigs do
		if character.Parent == nil then
			hazusu(character)
			continue
		end
		local yotei = rig.yotei
		if not yotei then
			continue
		end
		local keika = now - rig.startedAt
		if keika > yotei.mado.to then
			tomeru(rig, keika)
			if not rig.dashita then
				miokuru(rig, yotei)
			end
			rig.yotei = nil
			continue
		end
		if keika < yotei.mado.from then
			continue
		end
		for _, teashi in yotei.teashi do
			local te = rig.te[teashi]
			if not te then
				continue
			end
			ugokasu(te)
			rig.dashita = true
			local trail = te.trail
			if not trail.Enabled then
				-- 前に出した所から線を引かないよう、消してから出す
				trail:Clear()
				trail.Enabled = true
				te.kaisu += 1
				trail:SetAttribute("Kaisu", te.kaisu)
				trail:SetAttribute("Hajime", keika)
				trail:SetAttribute("Owari", nil)
			end
		end
	end
end

function KisekiController.start()
	folderOf()
	local function track(player: Player)
		player.CharacterAdded:Connect(function(character)
			watch(player, character)
		end)
		player.CharacterRemoving:Connect(hazusu)
		if player.Character then
			task.spawn(watch, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(track)
	for _, player in Players:GetPlayers() do
		track(player)
	end
	RunService.Heartbeat:Connect(mawaru)
end

return KisekiController
