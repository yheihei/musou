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
--   ガードはくり返す。窓口の SetMotion で差し替えた項目は、差し替えの ID（一時 ID も）と区間で流す
-- - 判定のある行動は、サーバーと同じ判定の時刻（KogekiYotei。攻撃の速さで伸び縮みさせたもの）を MotionPlayer に渡し、
--   取得元の打つコマ（utsu）をその時刻に合わせて流す（#49 の PM判断 2026-10-30 15:45）。打つコマのある技は、重ねて移る秒数を
--   最初の判定の時刻までの残りに縮め（Motions.fadeOf。下限 2コマ）、判定の時刻に打つ姿の重みが満ちるようにする。
--   前の行動のトラックも同じ秒数で止める（前のトラックの重みが残ると、同じ優先度の重みで分け合って打つ姿が薄まる）
-- - ID は体の種類（R15 の体か骨の体。Appearance.motionBodyOf）ごとの一覧から引き（Motions.chooseAction。#16）、
--   その体の ID が 0 の行動は流さない。窓口の差し替えも体ごと（骨の体の差し替えは R15 の体では使わない）
-- - 公開していないクリップの一時 ID（RegisterKeyframeSequence が返す文字列）は、登録したクライアントでしか読めないので、
--   試すときはクライアントで登録してから、その一時 ID を窓口の SetMotion に渡す（#139。Studio のテストプレイだけ）
-- - 石舟斎の無刀取り（骨の体。#141 #106）とガードカウンター（骨の体。#56）は、1本の区間でなく公開済みのクリップの区間の列を、
--   サーバーの時間軸に合わせて順に流す（Motions.renzokuOf。区間は hold で残し、次の区間へ区間の fade か RENZOKU_FADE 秒で移る）。
--   行動が変わるか倒れたら、残りの区間は流さない。遅れて知ったら、過ぎた区間は流さず、流している区間の途中の位置から流す（Motions.renzokuYoteiOf）
-- - 読み込んだトラックはモーションの ID ごとに使い回す。同じクリップ（同じ ID）の項目の行動が続くとき（刀の通常攻撃の
--   1段目と2段目、ガードで受け直した硬直）は、同じ ID のもう1本のトラックで流し、
--   前の行動のトラックを重ねて止める（Motions.reusableTrackOf。1本のままだと前の行動の姿から重ねて移れず、次の区間の頭へ跳ぶ）。
--   間に別のクリップの行動を挟んでも、まだ重みを残して消えかけているトラックは使い回さない（C6 の直後のガードからの反撃。#56）
-- - 倒れたら、その体のダウン（Down）のモーションを区間のとおり等速で流し、終わりの仰向けの姿で残す。倒れた後の行動の変化では
--   流し直さない。ダウンの ID が 0 の体（今の R15 の体。倒れると関節が外れる）は何も流さない。骨の体の高さはサーバーの
--   KaradaService が倒れたときに持ち上げる（#139 の PM判断 2026-10-29 17:45 の「既存のダウン素材を通す段階で限定対処」）
-- - ほかのプレイヤーのモーションはその人のクライアントが流して複製されるが、このクライアントが読み込むまで動かない。その人が
--   使うキャラクターが決まったら（Player の Attribute の CharacterId）、そのキャラクターの行動のモーションを先に読み込む
-- - 骨の動きの表（Ugoki.SOSA。#596）で動かす行動は、前の行動のトラックを止めるだけで何も流さない。同じ判定（Ugoki.actionClipOf）で
--   UgokiController が全員の画面の骨へ書く

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Characters = require(ReplicatedStorage.Shared.Characters)
local GuardCounterEnshutsu = require(ReplicatedStorage.Shared.GuardCounterEnshutsu)
local KogekiYotei = require(ReplicatedStorage.Shared.KogekiYotei)
local MotionPlayer = require(ReplicatedStorage.Shared.MotionPlayer)
local Motions = require(ReplicatedStorage.Shared.Motions)
local Ugoki = require(ReplicatedStorage.Shared.Ugoki)
local MitameDokei = require(script.Parent.Parent.MitameDokei)

local MotionController = {}

-- モーションを切り替えるときに重ねて移る秒数
local FADE_TIME = 0.1
-- 奥義の区間の列（Motions.renzokuOf）の次の区間へ重ねて移る秒数
local RENZOKU_FADE = 0.05

local PRIORITIES: { [Motions.Priority]: Enum.AnimationPriority } = {
	Action = Enum.AnimationPriority.Action,
	Action2 = Enum.AnimationPriority.Action2,
}

-- ほかのプレイヤーの分で読み込みを頼んだモーションの ID（同じ ID を重ねて頼まない）
local hokaYomikomi: { [number]: boolean } = {}

type Rig = {
	character: Model,
	animator: Animator,
	-- モーション（Animation.AnimationId に入れる文字列）から引く、読み込んだトラック（同じモーションの行動が続くときに
	-- 重ねて移れるよう、1つのモーションに2本まで）
	tracks: { [string]: { AnimationTrack } },
	-- 再生中の行動のトラック
	current: AnimationTrack?,
	-- 倒れたか（倒れた後は行動のモーションを流さない）
	dead: boolean,
	-- 奥義の区間の列の番号。行動が変わるたびに増やし、前の列の残りの区間を捨てる
	renzoku: number,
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

-- 止めたトラックが重みを残して消えかけている間か（止めたトラックも重みが 0 になるまで姿に混ざる）
local function nokotteiru(track: AnimationTrack): boolean
	return track.WeightCurrent > 1e-3
end

-- モーション content（Animation.AnimationId に入れる文字列）のトラック。前の行動のトラック previous でも消えかけでもない、
-- 読み込んだトラックを使い回し（Motions.reusableTrackOf）、無ければもう1本読み込む
local function trackOf(rig: Rig, content: string, previous: AnimationTrack?): AnimationTrack
	local loaded = rig.tracks[content]
	if not loaded then
		loaded = {}
		rig.tracks[content] = loaded
	end
	local reusable = Motions.reusableTrackOf(loaded, previous, nokotteiru)
	if reusable then
		return reusable
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = content
	local track = rig.animator:LoadAnimation(animation)
	table.insert(loaded, track)
	return track
end

local function numberAttribute(instance: Instance, name: string): number?
	local value = instance:GetAttribute(name)
	return if type(value) == "number" then value else nil
end

-- キャラクター characterId の行動 action（段 step、長さ duration）の判定の時刻（行動の開始からの秒。早い順）。判定が無ければ nil
local function hitTimesOf(characterId: string, action: string, step: number?, duration: number?): { number }?
	local timeline = KogekiYotei.of(characterId, action, step, duration)
	return if timeline then KogekiYotei.timesOf(timeline) else nil
end

-- 時刻 startedAt に始めた自分の行動の、当たりの止めの遅れ（#633。MotionPlayer の Options の zure）
local function zureOf(startedAt: number?): ((saki: number) -> number)?
	if not startedAt then
		return nil
	end
	return function(saki: number): number
		return MitameDokei.zureOf(startedAt, saki)
	end
end

-- 行動 action の区間の列 list を順に流す。duration は行動の長さ、elapsed は行動を始めてからの秒（サーバーの時間軸）、zure は当たりの
-- 止めの遅れ。過ぎた区間は流さず、流している区間の途中で知ったら、その分だけ進めた位置から流す
local function playRenzoku(
	rig: Rig,
	action: string,
	list: { Motions.RenzokuKoma },
	duration: number?,
	elapsed: number?,
	zure: ((saki: number) -> number)?
)
	local token = rig.renzoku
	local scale = Motions.renzokuScaleOf(list, duration)
	local kiten = os.clock() - (elapsed or 0)
	local function koma(item: Motions.RenzokuKoma)
		if rig.renzoku ~= token or rig.dead then
			return
		end
		local content = Motions.contentOf(Motions.BoneClips[item.source.clip] or 0)
		if not content then
			return
		end
		local fade = item.fade or RENZOKU_FADE
		local previous = rig.current
		if previous then
			MotionPlayer.tomeru(previous, fade)
		end
		local hajime = item.hajime * scale
		local times: { number }? = nil
		if item.utsuAt then
			local kokomade: { number } = {}
			for _, at in item.utsuAt do
				table.insert(kokomade, at * scale - hajime)
			end
			times = kokomade
		end
		local track = trackOf(rig, content, previous)
		track.Priority = PRIORITIES[Motions.priorityOf(action)]
		MotionPlayer.play(track, {
			source = item.source,
			duration = (item.owari - item.hajime) * scale,
			fade = fade,
			hold = true,
			elapsed = math.max(os.clock() - kiten - hajime, 0),
			times = times,
			zure = zure,
		})
		rig.current = track
	end
	for _, yotei in Motions.renzokuYoteiOf(list, scale, os.clock() - kiten) do
		if yotei.machi <= 0 then
			koma(yotei.item)
		else
			task.delay(yotei.machi, koma, yotei.item)
		end
	end
end

-- キャラクターの今の行動のモーションを再生する。待機に戻ったか、モーションの無い行動なら止める
local function play(rig: Rig)
	if rig.dead then
		return
	end
	local character = rig.character
	rig.renzoku += 1
	local previous = rig.current
	rig.current = nil
	local action = character:GetAttribute("Action")
	local content: string? = nil
	local source: Motions.MeshySource? = nil
	local times: { number }? = nil
	local step = numberAttribute(character, "ActionStep")
	local duration = numberAttribute(character, "ActionDuration")
	local startedAt = numberAttribute(character, "ActionStartedAt")
	local elapsed = if startedAt then workspace:GetServerTimeNow() - startedAt else nil
	if type(action) == "string" then
		local characterId = characterIdOf(character)
		local body = Appearance.motionBodyOf(character)
		-- ガードカウンターの演出の案（#56。窓口の SetGuardCounterEnshutsu）は、動きを組むときに読む
		local enshutsu = GuardCounterEnshutsu.of(workspace:GetAttribute(GuardCounterEnshutsu.ATTRIBUTE))
		local renzoku = Motions.renzokuOf(MotionPlayer.tests(), characterId, action, body, duration, enshutsu)
		if renzoku then
			rig.current = previous
			playRenzoku(rig, action, renzoku, duration, elapsed, zureOf(startedAt))
			return
		end
		-- 骨の表（Ugoki.SOSA）で動かす行動は、前の行動のトラックだけ止めて UgokiController に任せる（#596）
		if body == "Bone" and Ugoki.actionClipOf(characterId, action, step) then
			if previous then
				MotionPlayer.tomeru(previous, FADE_TIME)
			end
			return
		end
		content, source = Motions.chooseAction(MotionPlayer.tests(), characterId, action, step, body)
		times = hitTimesOf(characterId, action, step, duration)
	end
	local fade = Motions.fadeOf(source, times, elapsed, FADE_TIME)
	if previous then
		MotionPlayer.tomeru(previous, fade)
	end
	if type(action) ~= "string" or not content then
		return
	end

	local track = trackOf(rig, content, previous)
	local looped = Motions.isLooped(action)
	track.Priority = PRIORITIES[Motions.priorityOf(action)]
	MotionPlayer.play(track, {
		source = source,
		duration = duration,
		fade = fade,
		looped = looped,
		-- 区間の終わりの姿で、次の行動（待機に戻るときも ActionStartedAt が変わる）まで残す
		hold = not looped,
		elapsed = elapsed,
		times = times,
		zure = zureOf(startedAt),
	})
	rig.current = track
end

-- 倒れたときの姿を流す。ダウンの区間を等速で流し、終わりの姿で残す。その体のダウンの ID が 0 なら前の行動を止めるだけ
local function playDeath(rig: Rig)
	rig.dead = true
	rig.renzoku += 1
	local character = rig.character
	local previous = rig.current
	rig.current = nil
	local content, source = Motions.chooseAction(
		MotionPlayer.tests(),
		characterIdOf(character),
		"Down",
		nil,
		Appearance.motionBodyOf(character)
	)
	if previous then
		MotionPlayer.tomeru(previous, FADE_TIME)
	end
	if not content then
		return
	end
	local track = trackOf(rig, content, previous)
	track.Priority = PRIORITIES[Motions.priorityOf("Down")]
	MotionPlayer.play(track, { source = source, fade = FADE_TIME, hold = true })
	rig.current = track
end

local function watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	local animator = humanoid and humanoid:WaitForChild("Animator", 10) :: Animator?
	if not animator then
		return
	end
	local rig: Rig =
		{ character = character, animator = animator, tracks = {}, current = nil, dead = false, renzoku = 0 }
	if (humanoid :: Humanoid).Health <= 0 then
		return
	end
	(humanoid :: Humanoid).Died:Once(function()
		playDeath(rig)
	end)
	-- 待機に戻ったとき（Action が nil になったとき）も ActionStartedAt は変わる
	character:GetAttributeChangedSignal("ActionStartedAt"):Connect(function()
		play(rig)
	end)
	-- 使うモーションを先に読み込み、最初の再生から長さが分かるようにする
	for _, motionId in Motions.idsOf(characterIdOf(character), Appearance.motionBodyOf(character)) do
		trackOf(rig, `rbxassetid://{motionId}`, nil)
	end
	if character:GetAttribute("Action") ~= nil then
		play(rig)
	end
end

-- 上忍と首領の型のモーションを先に読み込む（#108）。サーバーの個体が流すモーションは、読み込むまでこのクライアントで動かない
-- （最初の型の始めの約 0.3 秒）
local function preloadKata()
	local animations = {}
	for _, motionId in Motions.kataIds() do
		local animation = Instance.new("Animation")
		animation.AnimationId = `rbxassetid://{motionId}`
		table.insert(animations, animation)
	end
	ContentProvider:PreloadAsync(animations)
end

-- ほかのプレイヤー hoka が使うキャラクターの行動のモーションを先に読み込む。読み込む前は、その人が初めて出す技の始めに技が見えない
-- （上忍と首領の型の preloadKata と同じ。型で約 0.3 秒）
local function preloadHoka(hoka: Player)
	local characterId = hoka:GetAttribute("CharacterId")
	if type(characterId) ~= "string" then
		return
	end
	local animations = {}
	for _, body in { "Bone", "R15" } :: { Motions.Body } do
		for _, motionId in Motions.idsOf(characterId, body) do
			if not hokaYomikomi[motionId] then
				hokaYomikomi[motionId] = true
				local animation = Instance.new("Animation")
				animation.AnimationId = `rbxassetid://{motionId}`
				table.insert(animations, animation)
			end
		end
	end
	if #animations > 0 then
		ContentProvider:PreloadAsync(animations)
	end
end

local function watchHoka(hoka: Player)
	if hoka == Players.LocalPlayer then
		return
	end
	hoka:GetAttributeChangedSignal("CharacterId"):Connect(function()
		preloadHoka(hoka)
	end)
	task.spawn(preloadHoka, hoka)
end

function MotionController.start()
	task.spawn(preloadKata)
	Players.PlayerAdded:Connect(watchHoka)
	for _, hoka in Players:GetPlayers() do
		watchHoka(hoka)
	end
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end
end

return MotionController
