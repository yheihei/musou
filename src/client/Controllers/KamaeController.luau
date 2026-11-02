--!strict
-- 自分のキャラクターの骨の体に、武器種の構えを重ねる（#141。石舟斎の青眼と金鬼の担ぎ）。止まっている間は足までの構え、
-- 走っている間と空中は腕だけの構えを流す。行動のモーションは優先度が上（Action）なので、行動の間は隠れ、終わると構えに戻る。
-- 刃の向きが逆の構え（金鬼の担ぎと引きずり）は、そのまま合成すると刃が体の前を大回りして床へ入るので、間に中継の姿（Naka）を通す。
-- 構えの無い武器種と R15 の体には何もしない
-- 空中の間は、標準のジャンプと落下の上に両手が体の横にある姿を重ねる（Motions.kuchuShiseiContentOf）。優先度は待機の構えと
-- 走りの構えより下（Idle）なので、石舟斎の右腕は走りの構えのまま。金鬼には重ねない。自分の Animator で流すので、ほかの人にも見える

local ContentProvider = game:GetService("ContentProvider")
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

-- 空中の間だけ空中の姿を重ねる。着地したらすぐに止めず、標準の落下が待機か走りへ移り終わってから戻す
local function watchKuchu(character: Model, humanoid: Humanoid, animator: Animator, content: string)
	local section = Config.Kamae
	local animation = Instance.new("Animation")
	animation.AnimationId = content
	task.spawn(function()
		ContentProvider:PreloadAsync({ animation })
	end)
	local track = animator:LoadAnimation(animation)
	track.Priority = Enum.AnimationPriority.Idle
	track.Looped = true
	local playing = false
	local landedAt: number? = nil
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function()
		if not character.Parent or humanoid.Health <= 0 then
			connection:Disconnect()
			track:Stop(section.KuchuFadeOut)
			return
		end
		local state = humanoid:GetState()
		if state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall then
			landedAt = nil
			if not playing then
				playing = true
				track:Play(section.KuchuFadeIn)
			end
		elseif playing then
			landedAt = landedAt or os.clock()
			if os.clock() - (landedAt :: number) >= section.KuchuHold then
				playing = false
				track:Stop(section.KuchuFadeOut)
			end
		end
	end)
end

local function watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	local animator = humanoid and humanoid:WaitForChild("Animator", 10) :: Animator?
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not humanoid or not animator or not root or not waitBoneBody(character) then
		return
	end
	-- 出現と同じ瞬間に流したトラックはすぐ破棄される（Stopped の後に Destroying。2026-11-02 の Studio。1 コマ後からは残る）
	task.wait()
	local characterId = characterIdOf(character)
	local kuchu = Motions.kuchuShiseiContentOf(characterId)
	if kuchu then
		watchKuchu(character, humanoid, animator, kuchu)
	end
	local tests = MotionPlayer.tests()
	local tachi = Motions.kamaeContentOf(tests, characterId, "Tachi")
	local hashiri = Motions.kamaeContentOf(tests, characterId, "Hashiri")
	if not tachi or not hashiri then
		return
	end
	local naka = Motions.kamaeContentOf(tests, characterId, "Naka")
	local section = Config.Kamae
	local tachiTrack, hashiriTrack = trackOf(animator, tachi), trackOf(animator, hashiri)
	local nakaTrack = if naka then trackOf(animator, naka) else nil
	local current = tachiTrack
	local moving = false
	-- 中継の姿へ移り始めた後、先の構えへ移る時刻
	local nakaUntil: number? = nil
	local function switchTo(track: AnimationTrack, fade: number)
		if track ~= current then
			current:Stop(fade)
			track:Play(fade)
			current = track
		end
	end
	tachiTrack:Play(section.FadeTachi)
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function()
		if not character.Parent or humanoid.Health <= 0 then
			connection:Disconnect()
			current:Stop(section.FadeHashiri)
			return
		end
		local velocity = root.AssemblyLinearVelocity
		local speed = math.sqrt(velocity.X * velocity.X + velocity.Z * velocity.Z)
		local inAir = humanoid.FloorMaterial == Enum.Material.Air
		local now = inAir or speed > (if moving then section.StopSpeed else section.MoveSpeed)
		local fade = if now then section.FadeHashiri else section.FadeTachi
		local target = if now then hashiriTrack else tachiTrack
		if now ~= moving then
			moving = now
			if nakaTrack then
				switchTo(nakaTrack, fade / 2)
				nakaUntil = os.clock() + fade / 2
			else
				switchTo(target, fade)
			end
		elseif nakaUntil and os.clock() >= nakaUntil then
			nakaUntil = nil
			switchTo(target, fade / 2)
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
