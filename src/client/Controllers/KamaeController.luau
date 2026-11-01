--!strict
-- 自分のキャラクターの骨の体に、武器種の構えを重ねる（#141。石舟斎の青眼と金鬼の担ぎ）。止まっている間は足までの構え、
-- 走っている間と空中は腕だけの構えを流す。行動のモーションは優先度が上（Action）なので、行動の間は隠れ、終わると構えに戻る。
-- 構えの無い武器種と R15 の体には何もしない

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local MotionPlayer = require(ReplicatedStorage.Shared.MotionPlayer)
local Motions = require(ReplicatedStorage.Shared.Motions)

local KamaeController = {}

-- 体の種類が分かるまで待つ秒数
local BODY_WAIT = 5

local function characterIdOf(character: Model): string
	for _, source in { character, Players.LocalPlayer } :: { Instance } do
		local id = source:GetAttribute("CharacterId")
		if type(id) == "string" and Characters.get(id) then
			return id
		end
	end
	return Characters.DEFAULT_ID
end

local function trackOf(animator: Animator, content: string): AnimationTrack
	local animation = Instance.new("Animation")
	animation.AnimationId = content
	local track = animator:LoadAnimation(animation)
	track.Priority = Enum.AnimationPriority.Movement
	track.Looped = true
	return track
end

-- 出現した直後は体の中身がまだ届いていないことがあるので、骨の体か R15 の体か分かるまで待つ（出撃し直すと届くのが遅れた。2026-11-01 の Studio）
local function waitBoneBody(character: Model): boolean
	local deadline = os.clock() + BODY_WAIT
	while character.Parent and os.clock() < deadline do
		if character:FindFirstChild("LowerTorso") then
			return false
		end
		if Appearance.isBoneBody(character) then
			return true
		end
		task.wait(0.1)
	end
	return false
end

local function watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	local animator = humanoid and humanoid:WaitForChild("Animator", 10) :: Animator?
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not humanoid or not animator or not root or not waitBoneBody(character) then
		return
	end
	local characterId = characterIdOf(character)
	local tests = MotionPlayer.tests()
	local tachi = Motions.kamaeContentOf(tests, characterId, "Tachi")
	local hashiri = Motions.kamaeContentOf(tests, characterId, "Hashiri")
	if not tachi or not hashiri then
		return
	end
	local section = Config.Kamae
	local tachiTrack, hashiriTrack = trackOf(animator, tachi), trackOf(animator, hashiri)
	local moving = false
	tachiTrack:Play(section.FadeTachi)
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function()
		if not character.Parent or humanoid.Health <= 0 then
			connection:Disconnect()
			tachiTrack:Stop(section.FadeHashiri)
			hashiriTrack:Stop(section.FadeHashiri)
			return
		end
		local velocity = root.AssemblyLinearVelocity
		local speed = math.sqrt(velocity.X * velocity.X + velocity.Z * velocity.Z)
		local inAir = humanoid.FloorMaterial == Enum.Material.Air
		local now = inAir or speed > (if moving then section.StopSpeed else section.MoveSpeed)
		if now ~= moving then
			moving = now
			if moving then
				tachiTrack:Stop(section.FadeHashiri)
				hashiriTrack:Play(section.FadeHashiri)
			else
				hashiriTrack:Stop(section.FadeTachi)
				tachiTrack:Play(section.FadeTachi)
			end
		end
	end)
end

function KamaeController.start()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end
end

return KamaeController
