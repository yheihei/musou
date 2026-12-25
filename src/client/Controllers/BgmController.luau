--!strict
-- 場面ごとの BGM を本人の画面で流す。場面は ReplicatedStorage.Shared.Bgm の sceneFor が、
-- PartyState のフェーズと本人が待機中かと、最後に届いた StageResult の勝敗から決める。
-- 曲は同じモジュールの登録表、音量とフェードの長さは Config.luau の Bgm 節にある。
--
-- - 場面ごとにループする Sound を1つずつ作り、SoundService の Bgm フォルダに置く
-- - 戦闘の場面だけはステージごとの曲（Bgm.battleOf。Sound の名前は Battle_<ステージ>）も作り、戦闘に入る前に出撃したステージ（workspace の Attribute。無ければ PartyState の stage）の曲へ替える
-- - 起動時に別スレッドで全部の曲を読み込み、読み込めなかった曲ごとに警告を出す
-- - 場面が変わったら、前の曲を音量 0 まで下げて止め、次の曲を音量 0 から上げる。両方を同時に進める
-- - 切り替えの途中でまた変わったら、それぞれの曲を今の音量から下げるか上げる
-- - PartyState が届く前と、待機中の人（出撃中に入った人）はロビーの曲
-- - サーバーはリザルトのフェーズの PartyState を StageResult より先に送る。勝敗が届くまでは前の曲を続ける
-- - 覚えた勝敗は、PartyState が届いたときに最新のフェーズがリザルトでなければ忘れる
-- - 決着の演出の間は曲を止める。その中の会話（勝利の会話。KetchakuController）の間だけは、案（ReplicatedStorage.Shared.Ketchaku の
--   kaiwaBgmSceneOf。戦闘の曲を小さく続ける Sento・イベントシーンの曲 Scene・無音 Muon。窓口の SetKetchakuKaiwa Bgm で聞き比べる）の
--   曲を流し、会話を終えたら下げて止める（#126 の PM判断 2026-11-10 10:58。ジングルは KetchakuController）。
--   会話の無い勝利で締め台詞と続ける行を出している間（伊賀2・伊賀3。KetchakuController.isShimeChu）も同じ案で流す
-- - イベントシーンのうち sentoBgm のシーン（EventScenes.luau。伊賀4 の孫市を倒した後）は、同じ案で戦闘の曲を小さく続ける
-- - 曲の Sound は SoundGroup（BgmOnryo）に束ねる。奥義や敵将の討ち取りの間に曲だけを下げるのは BgmOnryo で、ここの音量とは別
-- - 流している場面を Bgm フォルダの Attribute の Scene に、向かっている音量を Volume に書く（テストプレイでの確認用）
-- - 場面が変わったら、環境音（#338。Sounds.luau の kankyo。ロビーの庭の水・鳥・鹿威し）も同じ場面のものに切り替える
--   （SoundPlayer.setKankyo。場面の判断は BGM と同じ 1 つ）

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Bgm = require(ReplicatedStorage.Shared.Bgm)
local Config = require(ReplicatedStorage.Shared.Config)
local Ketchaku = require(ReplicatedStorage.Shared.Ketchaku)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local BgmOnryo = require(script.Parent.Parent.BgmOnryo)
local PartyClient = require(script.Parent.Parent.PartyClient)
local EventScenes = require(ReplicatedStorage.Shared.EventScenes)
local EventSceneController = require(script.Parent.EventSceneController)
local KetchakuController = require(script.Parent.KetchakuController)

local BgmController = {}

-- 流している場面を書く、Bgm フォルダの Attribute
local SCENE_ATTRIBUTE = "Scene"

-- 場面1つぶんの曲
type Track = {
	sound: Sound,
	-- フェードで向かっている音量
	target: number,
	tween: Tween?,
}

local folder: Folder
local tracks: { [Bgm.Scene]: Track } = {}
-- 流している場面。まだ決めていなければ nil
local current: Bgm.SceneOrSilence? = nil
-- 流している場面の音量に掛けている割合
local currentRate = 1
-- 最後に届いた StageResult の勝敗。届いていないか忘れた後は nil
local victory: boolean? = nil
-- 流しているイベントシーンの ID。流していなければ nil
local eventSceneId: string? = nil
-- 戦闘の曲の Sound。アセット ID ごと（登録表の Battle と、ステージごとの曲）
local battleSounds: { [number]: Sound } = {}
-- 戦闘の場面の曲を選んだステージ（音量を引く。Bgm.volumeOf）
local battleStage: string? = nil

-- track の音量を FadeTime 秒かけて volume にする。0 まで下げきったら止める
local function fade(track: Track, volume: number)
	if track.target == volume then
		return
	end
	track.target = volume
	local previous = track.tween
	if previous then
		previous:Cancel()
	end
	local tween = TweenService:Create(
		track.sound,
		TweenInfo.new(Config.Bgm.FadeTime, Enum.EasingStyle.Linear),
		{ Volume = volume }
	)
	track.tween = tween
	tween.Completed:Connect(function(state: Enum.PlaybackState)
		if track.tween ~= tween then
			return
		end
		track.tween = nil
		if state == Enum.PlaybackState.Completed and volume == 0 then
			track.sound:Stop()
		end
	end)
	tween:Play()
end

-- scene の曲に切り替える。止まっていれば頭から流し、ほかの曲は下げて止める。曲の無い場面（決着の演出）は全部を下げて止める。
-- rate は場面の音量に掛ける割合（決着の演出の中の会話の間に小さく続けるとき）。同じ場面でも割合が変われば音量だけ変える
local function switchTo(scene: Bgm.SceneOrSilence, rate: number)
	if scene == current and rate == currentRate then
		return
	end
	current = scene
	currentRate = rate
	-- 環境音（#338。Sounds.luau の kankyo）も、同じ場面のものに切り替える（ロビーにいる間だけ庭の音。出撃したら止まる）
	SoundPlayer.setKankyo(scene)
	folder:SetAttribute(SCENE_ATTRIBUTE, scene)
	folder:SetAttribute("Volume", Bgm.volumeOf(scene, battleStage) * rate)
	for name, track in tracks do
		if name == scene then
			if not track.sound.Playing then
				track.sound.Volume = 0
				track.sound:Play()
			end
			fade(track, Bgm.volumeOf(name, battleStage) * rate)
		else
			fade(track, 0)
		end
	end
end

-- 戦闘の場面の曲を、stage のもの（Bgm.battleOf）に替える。戦闘の曲を流している間（出撃中・決着の演出）は替えない。
-- 曲ごとの Sound は起動時に作って読み込んでおき、戦闘の場面の track の sound を差し替える
local function setBattleSound(stage: string?)
	local track = tracks.Battle
	local sound = battleSounds[Bgm.battleOf(stage).id]
	if not track or not sound or current == "Battle" or current == "Ketchaku" then
		return
	end
	battleStage = stage
	if track.sound == sound then
		return
	end
	local previous = track.tween
	if previous then
		previous:Cancel()
		track.tween = nil
	end
	track.sound:Stop()
	track.sound.Volume = 0
	track.target = 0
	track.sound = sound
end

local function refresh()
	local state = PartyClient.get()
	local shutsugeki = workspace:GetAttribute(Bgm.STAGE_ATTRIBUTE)
	setBattleSound(if type(shutsugeki) == "string" then shutsugeki elseif state then state.stage else nil)
	local me = PartyClient.me()
	-- PartyState が届く前とパーティーにいないときも、待機中の人と同じくロビーの曲にする
	local waiting = me == nil or me.waiting
	local phase = if state then state.phase else nil
	-- 決着の演出の中の会話・勝利の締め台詞と、sentoBgm のイベントシーンの間に流す場面（案が無音か、どれも流していなければ nil）
	local scene_ = EventScenes.get(eventSceneId)
	local kaiwa = Ketchaku.kaiwaBgmSceneOf(
		workspace:GetAttribute(Ketchaku.KAIWA_BGM_ATTRIBUTE),
		(phase == "Ketchaku" and (KetchakuController.isKaiwaChu() or KetchakuController.isShimeChu()))
			or (phase == "EventScene" and scene_ ~= nil and scene_.sentoBgm == true)
	)
	local scene = Bgm.sceneFor(phase, waiting, victory, kaiwa)
	if scene then
		switchTo(scene, if kaiwa and scene == kaiwa then Ketchaku.kaiwaBgmRateOf(kaiwa) else 1)
	end
end

-- 全部の曲を読み込み、読み込めなかった曲ごとに警告を出す
local function preload()
	local sounds = {}
	for _, scene in Bgm.scenes do
		local track = tracks[scene]
		if track and scene ~= "Battle" then
			table.insert(sounds, track.sound)
		end
	end
	for _, sound in battleSounds do
		table.insert(sounds, sound)
	end
	ContentProvider:PreloadAsync(sounds)
	for _, sound in sounds do
		if not sound.IsLoaded then
			warn(`BgmController: 曲 {sound.Name}（{sound.SoundId}）を読み込めなかった`)
		end
	end
end

function BgmController.start()
	folder = Instance.new("Folder")
	folder.Name = "Bgm"
	for _, scene in Bgm.scenes do
		local definition = Bgm.get(scene)
		if definition then
			local sound = Instance.new("Sound")
			sound.Name = scene
			sound.SoundId = `rbxassetid://{definition.id}`
			sound.Looped = true
			sound.Volume = 0
			sound.SoundGroup = BgmOnryo.group()
			sound.Parent = folder
			tracks[scene] = { sound = sound, target = 0, tween = nil }
			if scene == "Battle" then
				battleSounds[definition.id] = sound
			end
		end
	end
	-- ステージごとの戦闘の曲（Bgm.battleByStage）
	for stage, definition in Bgm.battleByStage do
		if not battleSounds[definition.id] then
			local sound = Instance.new("Sound")
			sound.Name = `Battle_{stage}`
			sound.SoundId = `rbxassetid://{definition.id}`
			sound.Looped = true
			sound.Volume = 0
			sound.SoundGroup = BgmOnryo.group()
			sound.Parent = folder
			battleSounds[definition.id] = sound
		end
	end
	folder.Parent = SoundService
	task.spawn(preload)

	local resultRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("StageResult") :: RemoteEvent
	resultRemote.OnClientEvent:Connect(function(result: unknown)
		local outcome = if type(result) == "table" then (result :: any).victory else nil
		if type(outcome) ~= "boolean" then
			warn("BgmController: StageResult に勝敗が無い")
			return
		end
		victory = outcome
		refresh()
	end)
	-- 渡される PartyState は、続けて届いたときに最新でないことがあるので、最新の写しで決める
	PartyClient.changed:Connect(function()
		local state = PartyClient.get()
		if not state or state.phase ~= "Result" then
			victory = nil
		end
		refresh()
	end)
	KetchakuController.kaiwaStarted:Connect(refresh)
	KetchakuController.kaiwaStopped:Connect(refresh)
	KetchakuController.shimeChanged:Connect(refresh)
	EventSceneController.started:Connect(function(sceneId: string)
		eventSceneId = sceneId
		refresh()
	end)
	EventSceneController.stopped:Connect(function()
		eventSceneId = nil
		refresh()
	end)
	workspace:GetAttributeChangedSignal(Ketchaku.KAIWA_BGM_ATTRIBUTE):Connect(refresh)
	workspace:GetAttributeChangedSignal(Bgm.STAGE_ATTRIBUTE):Connect(refresh)
	refresh()
end

return BgmController
