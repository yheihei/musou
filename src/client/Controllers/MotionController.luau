--!strict
-- 自分のキャラクターに、行動に合わせたモーションを再生する。
-- サーバーは行動を始めるたびにキャラクターの Attribute（Action・ActionStep・ActionDuration・ActionStartedAt）を書く。
-- その変化を見て ReplicatedStorage.Shared.Motions からモーションを引き、行動の長さに合わせた速さで再生する。
--
-- - キャラクターの持ち主はクライアントなので、ここで再生したモーションはサーバーとほかのクライアントへ複製される
-- - 攻撃判定の時刻と前進量はサーバーが Config.luau の値で決める。モーションは見た目だけで、判定は変わらない
-- - ID が 0 の行動は再生しない。前の行動のモーションは止め、待機と移動のモーションに戻す
-- - 行動のモーションは、待機と移動（Animate の Idle・Movement）より上の優先度で重ねる
-- - サーバーが行動を始めてから届くまでの遅れの分だけ、モーションを進めた位置から再生する
-- - 取得元の区間（Motions.sourceForAction）を行動の長さに合わせて流し、区間の終わりの姿で次の行動まで残す（MotionPlayer）。
--   ガードはくり返す。窓口の SetMotion で差し替えた項目は、差し替えの ID と区間で流す
-- - 読み込んだトラックはモーションの ID ごとに使い回す。同じクリップ（同じ ID）の項目の行動が続くとき（刀の通常攻撃の
--   1段目と2段目、ガードカウンターの後の1段目、ガードで受け直した硬直）は、同じ ID のもう1本のトラックで流し、前の行動の
--   トラックを重ねて止める（Motions.reusableTrackOf。1本のままだと前の行動の姿から重ねて移れず、次の区間の頭へ跳ぶ）

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Characters = require(ReplicatedStorage.Shared.Characters)
local MotionPlayer = require(ReplicatedStorage.Shared.MotionPlayer)
local Motions = require(ReplicatedStorage.Shared.Motions)

local MotionController = {}

-- モーションを切り替えるときに重ねて移る秒数
local FADE_TIME = 0.1

local PRIORITIES: { [Motions.Priority]: Enum.AnimationPriority } = {
	Action = Enum.AnimationPriority.Action,
	Action2 = Enum.AnimationPriority.Action2,
}

type Rig = {
	character: Model,
	animator: Animator,
	-- モーションの ID から引く、読み込んだトラック（同じ ID の行動が続くときに重ねて移れるよう、1つの ID に2本まで）
	tracks: { [number]: { AnimationTrack } },
	-- 再生中の行動のトラック
	current: AnimationTrack?,
}

-- キャラクターの ID。見た目を当てた後はキャラクターの Attribute に、その前は Player の Attribute にある
local function characterIdOf(character: Model): string
	for _, source in { character, Players.LocalPlayer } :: { Instance } do
		local id = source:GetAttribute("CharacterId")
		if type(id) == "string" and Characters.get(id) then
			return id
		end
	end
	return Characters.DEFAULT_ID
end

-- モーション motionId のトラック。前の行動のトラック previous でない、読み込んだトラックを使い回し（Motions.reusableTrackOf）、
-- 無ければもう1本読み込む
local function trackOf(rig: Rig, motionId: number, previous: AnimationTrack?): AnimationTrack
	local loaded = rig.tracks[motionId]
	if not loaded then
		loaded = {}
		rig.tracks[motionId] = loaded
	end
	local reusable = Motions.reusableTrackOf(loaded, previous)
	if reusable then
		return reusable
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = `rbxassetid://{motionId}`
	local track = rig.animator:LoadAnimation(animation)
	table.insert(loaded, track)
	return track
end

local function numberAttribute(instance: Instance, name: string): number?
	local value = instance:GetAttribute(name)
	return if type(value) == "number" then value else nil
end

-- キャラクターの今の行動のモーションを再生する。待機に戻ったか、モーションの無い行動なら止める
local function play(rig: Rig)
	local character = rig.character
	local previous = rig.current
	rig.current = nil
	local action = character:GetAttribute("Action")
	local motionId = 0
	local source: Motions.MeshySource? = nil
	if type(action) == "string" then
		local characterId = characterIdOf(character)
		local step = numberAttribute(character, "ActionStep")
		motionId, source = Motions.withTest(
			MotionPlayer.tests(),
			Motions.actionLabelOf(characterId, action, step),
			Motions.forAction(characterId, action, step),
			Motions.sourceForAction(characterId, action, step)
		)
	end
	if previous then
		previous:Stop(FADE_TIME)
	end
	if type(action) ~= "string" or motionId <= 0 then
		return
	end

	local track = trackOf(rig, motionId, previous)
	local startedAt = numberAttribute(character, "ActionStartedAt")
	local looped = Motions.isLooped(action)
	track.Priority = PRIORITIES[Motions.priorityOf(action)]
	MotionPlayer.play(track, {
		source = source,
		duration = numberAttribute(character, "ActionDuration"),
		fade = FADE_TIME,
		looped = looped,
		-- 区間の終わりの姿で、次の行動（待機に戻るときも ActionStartedAt が変わる）まで残す
		hold = not looped,
		elapsed = if startedAt then workspace:GetServerTimeNow() - startedAt else nil,
	})
	rig.current = track
end

local function watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	local animator = humanoid and humanoid:WaitForChild("Animator", 10) :: Animator?
	if not animator then
		return
	end
	local rig: Rig = { character = character, animator = animator, tracks = {}, current = nil }
	-- 待機に戻ったとき（Action が nil になったとき）も ActionStartedAt は変わる
	character:GetAttributeChangedSignal("ActionStartedAt"):Connect(function()
		play(rig)
	end)
	-- 使うモーションを先に読み込み、最初の再生から長さが分かるようにする
	for _, motionId in Motions.idsOf(characterIdOf(character)) do
		trackOf(rig, motionId, nil)
	end
	if character:GetAttribute("Action") ~= nil then
		play(rig)
	end
end

function MotionController.start()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end
end

return MotionController
