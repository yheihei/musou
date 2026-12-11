--!strict
-- 自分のキャラクターの骨の体に、武器種の構えを重ねる（#141。石舟斎の青眼と金鬼の担ぎ）。止まっている間は足までの構え、
-- 走っている間と空中は腕だけの構えを流す。行動のモーションは優先度が上（Action）なので、行動の間は隠れ、終わると構えに戻る。
-- 刃の向きが逆の構え（金鬼の担ぎと引きずり）は、そのまま合成すると刃が体の前を大回りして床へ入るので、間に中継の姿（Naka）を通す。
-- 構えの無い武器種と R15 の体には何もしない
-- TachiKarada の入口で渡された体（イベントシーンの役者。#495）にも同じ決まりで流す。渡された体は HumanoidRootPart を固定して
-- 台本が動かすので、速さは位置の変わりで測り、空中とは見ない。人物は体の CharacterId だけで選ぶ（自分のキャラクターの ID は借りない）

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local MotionPlayer = require(ReplicatedStorage.Shared.MotionPlayer)
local Motions = require(ReplicatedStorage.Shared.Motions)
local TachiKarada = require(script.Parent.Parent.TachiKarada)

local KamaeController = {}

-- 体の種類が分かるまで待つ秒数
local BODY_WAIT = 5

-- 体 character の人物。渡された体（yakusha）は体の CharacterId だけで選び、無ければ nil
local function characterIdOf(character: Model, yakusha: boolean): string?
	local sources: { Instance } = if yakusha then { character } else { character, Players.LocalPlayer }
	for _, source in sources do
		local id = source:GetAttribute("CharacterId")
		if type(id) == "string" and Characters.get(id) then
			return id
		end
	end
	return if yakusha then nil else Characters.DEFAULT_ID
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

local function watch(character: Model, yakusha: boolean)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	local animator = humanoid and humanoid:WaitForChild("Animator", 10) :: Animator?
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not humanoid or not animator or not root or not waitBoneBody(character) then
		return
	end
	-- 出現と同じ瞬間に流したトラックはすぐ破棄される（Stopped の後に Destroying。2026-11-02 の Studio。1 コマ後からは残る）
	task.wait()
	local characterId = characterIdOf(character, yakusha)
	if not characterId then
		return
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
	-- 初めて流す立ちの構えは溶かし込まない（#521。出たばかりの体・イベントシーンの役者は最初から構えで立つ）
	tachiTrack:Play(0)
	-- 渡された体の前のコマの位置
	local mae: Vector3? = nil
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function(dt: number)
		if not character.Parent or humanoid.Health <= 0 then
			connection:Disconnect()
			current:Stop(section.FadeHashiri)
			return
		end
		local speed: number, inAir: boolean
		if yakusha then
			local ichi = root.Position
			speed, inAir = TachiKarada.hayasaOf(mae, ichi, dt), false
			mae = ichi
		else
			local velocity = root.AssemblyLinearVelocity
			speed = math.sqrt(velocity.X * velocity.X + velocity.Z * velocity.Z)
			inAir = humanoid.FloorMaterial == Enum.Material.Air
		end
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
	player.CharacterAdded:Connect(function(character: Model)
		watch(character, false)
	end)
	if player.Character then
		task.spawn(watch, player.Character, false)
	end
	-- 渡された体は、workspace に出るたびに見張る（下げると Heartbeat の見張りを外す）
	CollectionService:GetInstanceAddedSignal(TachiKarada.TAG):Connect(function(instance: Instance)
		if instance:IsA("Model") then
			task.spawn(watch, instance, true)
		end
	end)
end

return KamaeController
