--!strict
-- 骨の体のプレイヤーのキャラクターの腕を、空中の間だけ体の横へ向ける（#141 の PM判断 2026-11-02 17:42）。足と胴は標準のジャンプと
-- 落下のまま。向ける腕は Motions.KuchuUde、向きは Config.luau の KuchuUde 節。
--
-- - 1 本のアニメーションは骨ごとに切れないので、物理を進める前（PreSimulation。Animator が Transform を書いた後）に、肩から手までの
--   骨の Transform を書き換える。Transform は複製されないので、自分のキャラクターだけでなく全員のキャラクターをここで書く
-- - 重みは体に流れている標準のジャンプと落下の重み（Motions.kuchuUdeOmomiOf）。Animate の切り替えとそろって効き始め、戻る。
--   行動のモーション（吹き飛びやダウンなど）が流れている間は書かない
-- - R15 の体と Motions.KuchuUde に無い武器種は何もしない

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local Motions = require(ReplicatedStorage.Shared.Motions)

local KuchuUdeController = {}

-- 腕の骨がまだ届いていないキャラクターを探し直す秒
local SAGASU_KANKAKU = 1

type Ude = {
	soto: number,
	kata: Bone,
	ude: Bone,
	hiji: Bone,
	te: Bone,
}

type Entry = {
	character: Model,
	nextTry: number,
	root: BasePart?,
	animator: Animator?,
	spine: Bone?,
	udes: { Ude }?,
}

local entries: { [Player]: Entry } = {}

local function characterIdOf(character: Model, player: Player): string?
	for _, source in { character, player } :: { Instance } do
		local id = source:GetAttribute("CharacterId")
		if type(id) == "string" and Characters.get(id) then
			return id
		end
	end
	return nil
end

-- キャラクターの腕の骨を探して entry に入れる。骨の体でない、向ける腕が無い、まだ届いていないときは入れない
local function sagasu(entry: Entry, player: Player)
	local character = entry.character
	local characterId = characterIdOf(character, player)
	local sides = if characterId then Motions.kuchuUdeOf(characterId) else nil
	if not sides or not Appearance.isBoneBody(character) then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local bones: { [string]: Bone } = {}
	for _, bone in character:GetDescendants() do
		if bone:IsA("Bone") then
			bones[bone.Name] = bone
		end
	end
	local udes: { Ude } = {}
	for _, side in sides do
		local kata, ude, hiji, te =
			bones[`{side}Shoulder`], bones[`{side}Arm`], bones[`{side}ForeArm`], bones[`{side}Hand`]
		if not kata or not ude or not hiji or not te then
			return
		end
		table.insert(udes, { soto = if side == "Left" then -1 else 1, kata = kata, ude = ude, hiji = hiji, te = te })
	end
	if animator and root and bones.Spine then
		entry.root, entry.animator, entry.spine, entry.udes = root, animator, bones.Spine, udes
	end
end

-- 骨の長さの向き（+Y）を、world の向き direction へ向ける Transform。base は Transform を掛ける前の骨の world の CFrame
local function mukeru(base: CFrame, direction: Vector3): CFrame
	local d = base:VectorToObjectSpace(direction).Unit
	-- +Y との外積
	local axis = Vector3.new(d.Z, 0, -d.X)
	local length = axis.Magnitude
	if length < 1e-4 then
		return CFrame.identity
	end
	return CFrame.fromAxisAngle(axis / length, math.atan2(length, d.Y))
end

local function udeWoMukeru(ude: Ude, spine: CFrame, root: CFrame, omomi: number)
	local section = Config.KuchuUde
	ude.kata.Transform = ude.kata.Transform:Lerp(CFrame.identity, omomi)
	local udeBase = spine * ude.kata.CFrame * ude.kata.Transform * ude.ude.CFrame
	local udeMuki = root:VectorToWorldSpace(Vector3.new(ude.soto * section.UdeSoto, -1, section.UdeMae))
	ude.ude.Transform = ude.ude.Transform:Lerp(mukeru(udeBase, udeMuki), omomi)
	local hijiBase = udeBase * ude.ude.Transform * ude.hiji.CFrame
	local hijiMuki = root:VectorToWorldSpace(Vector3.new(ude.soto * section.HijiSoto, -1, section.HijiMae))
	ude.hiji.Transform = ude.hiji.Transform:Lerp(mukeru(hijiBase, hijiMuki), omomi)
	ude.te.Transform = ude.te.Transform:Lerp(CFrame.identity, omomi)
end

local function kakiKae(entry: Entry)
	local animator, root, spine, udes = entry.animator, entry.root, entry.spine, entry.udes
	if not animator or not root or not spine or not udes or not root.Parent then
		return
	end
	local jump, action = 0, 0
	for _, track in animator:GetPlayingAnimationTracks() do
		local animation = track.Animation
		local id = if animation then string.match(animation.AnimationId, "%d+$") else nil
		if id and Motions.isKuchuAnimation(id) then
			jump += track.WeightCurrent
		elseif track.Priority.Value >= Enum.AnimationPriority.Action.Value then
			action += track.WeightCurrent
		end
	end
	local omomi = Motions.kuchuUdeOmomiOf(jump, action, Config.KuchuUde.OmomiBai)
	if omomi <= 0 then
		return
	end
	local spineWorld, rootWorld = spine.TransformedWorldCFrame, root.CFrame
	for _, ude in udes do
		udeWoMukeru(ude, spineWorld, rootWorld, omomi)
	end
end

function KuchuUdeController.start()
	Players.PlayerRemoving:Connect(function(player: Player)
		entries[player] = nil
	end)
	RunService.PreSimulation:Connect(function()
		local now = os.clock()
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local entry = entries[player]
			if not character then
				entries[player] = nil
				continue
			end
			if not entry or entry.character ~= character then
				entry = { character = character, nextTry = 0 }
				entries[player] = entry
			end
			local current = entry :: Entry
			if not current.udes and now >= current.nextTry then
				current.nextTry = now + SAGASU_KANKAKU
				sagasu(current, player)
			end
			kakiKae(current)
		end
	end)
end

return KuchuUdeController
