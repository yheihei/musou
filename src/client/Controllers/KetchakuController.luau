--!strict
-- 決着の演出の画面（#126 の PM判断 2026-11-05 21:24・21:27）。Remotes.KetchakuEnshutsu を受けて、serifuSeconds の後に
-- 画面の中央へ勝敗の帯を出してジングルを鳴らす。PartyState のフェーズが Ketchaku を抜けたら帯を消し、ジングルを下げる。歩きと跳びはサーバーが止める。
-- 進行はサーバーが時間で進めるので、音が鳴らなくても止まらない。締め台詞は戦闘中の台詞の枠（SerifuController）に出る。
--
-- - 勝利の会話のある演出（kaiwa。#184 の PM判断 2026-11-10 の 2）は、帯の前に、戦闘画面と通常のカメラのまま会話窓（Dialogue の ue。
--   戦闘中の台詞と同じく PC・タブレットは左下の立ち絵と細い帯、スマホは足元の中央の帯。#542）へ台本の台詞を
--   順に出す。カメラ・役者・黒帯には触らない。会話の間は kaiwaStarted・kaiwaStopped でスキップのボタン（SkipController）を出し、
--   同じ合図で HUDController が会話窓とスキップに重なる戦闘 HUD を隠し、BgmController が会話の間の曲を決める（#126 の PM判断 2026-11-10 10:58）。
--   全員がスキップするとサーバーが tobashi 付きで送り直すので、会話を閉じて帯を出す
-- - 会話の無い締めの台詞（shime。戦闘中の台詞の枠に出る）の間も、同じ合図でスキップのボタンを出す（#635 の PM判断 2026-12-25）。
--   飛ばしたら tobashita を発火し、SerifuController が出している台詞を閉じる
-- - 敵の首領の撃破の勝ちは、演出が届いた時に最後の一撃（UchitoriEnshutsu.shuryo。#635）を先に出す。最初の台詞は、サーバーが
--   その分だけ遅らせて送る
-- - 戦闘の終わりの敵の将の撃破の知らせ（「狐白を撃破！」。#182 の PM判断 2026-11-29 13:10。ObiKanri.owari）とは重ねない。
--   勝敗の帯は、撃破の知らせが出ている・待っている間だけ、出し切るのを待ってから出す（戦闘の終わりから Config.luau の
--   KaiwaObi 節の OwariMachiMax 秒まで。ObiKanri.owariMatsu。余韻がその分だけ縮む。サーバーの進行は変えない）。勝利の
--   会話は時間をサーバーが進めるので待たず、最初の台詞を出す時に撃破の知らせを消す。決着の演出を抜けた時にも消す。
--   討ち取りのカットイン（UchitoriEnshutsu）が出ていれば、それも消えきるのを待つ。どちらの待ちも、帯を最低 Config.luau の
--   Ketchaku 節の ObiMin 秒見せられる所で切り上げる（#635）
-- - 確かめる用に、ScreenGui（PlayerGui.Ketchaku）の Attribute に Title・Shown（帯を出した回数）、ジングルの読み込みを Jingle に書く。
--   Kiroku は今の演出で画面に出した順（会話の台本の ID と Obi を「ID@演出が届いてからの秒」で並べた文字列）

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Bgm = require(ReplicatedStorage.Shared.Bgm)
local Config = require(ReplicatedStorage.Shared.Config)
local EventScenes = require(ReplicatedStorage.Shared.EventScenes)
local HokokuOto = require(ReplicatedStorage.Shared.HokokuOto)
local Ketchaku = require(ReplicatedStorage.Shared.Ketchaku)
local Moji = require(ReplicatedStorage.Shared.Moji)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local Serifu = require(ReplicatedStorage.Shared.Serifu)
local Dialogue = require(script.Parent.Parent.Dialogue)
local HokokuOtoKanri = require(script.Parent.Parent.HokokuOtoKanri)
local HudIsho = require(script.Parent.Parent.HudIsho)
local ObiKanri = require(script.Parent.Parent.ObiKanri)
local PartyClient = require(script.Parent.Parent.PartyClient)
local UchitoriEnshutsu = require(script.Parent.Parent.UchitoriEnshutsu)
local Ui = require(script.Parent.Parent.Ui)

local KetchakuController = {}

local TITLE_TEXT_SIZE = 120
local SUB_TEXT_SIZE = 40
local TITLE_SCALE_FROM = 1.5

local gui: ScreenGui
local obi: Frame
local titleLabel: TextLabel
local subLabel: TextLabel
local scale: UIScale
local jingles: { [boolean]: Sound } = {}
-- 今の演出の番号。抜けた後に遅れて覚めた待ちが帯を出さないように使う
local generation = 0
local playing = false
-- 今の会話の番号と、会話か締めの台詞を流しているか。やめたら番号を進め、遅れて覚めた待ちが台詞を出さないようにする
local kaiwaBan = 0
local kaiwaChu = false
-- 流しているのが、会話窓（Dialogue）に出す会話か（締めの台詞は戦闘中の台詞の枠に出るので、会話窓は触らない）
local kaiwaMado = false
-- 今の演出が届いた時刻（os.clock）と、画面に出した順の記録
local todoitaAt = 0
local kiroku: { string } = {}

local kaiwaStartedEvent = Instance.new("BindableEvent")
-- 決着の演出の中の会話か締めの台詞を流し始めたときに発火する
KetchakuController.kaiwaStarted = kaiwaStartedEvent.Event
-- 勝利の演出で、会話（kaiwa）の無いまま締め台詞と続ける行を出している間（演出が届いてから勝敗の帯を出すまで）か
local shimeChu = false
local shimeChangedEvent = Instance.new("BindableEvent")
-- shimeChu が変わったときに発火する（BgmController が戦闘の曲を小さく続ける。伊賀2・伊賀3 の勝利の後の会話）
KetchakuController.shimeChanged = shimeChangedEvent.Event
local kaiwaStoppedEvent = Instance.new("BindableEvent")
-- 決着の演出の中の会話か締めの台詞を終えた（流しきった・全員がスキップした・演出を抜けた）ときに発火する
KetchakuController.kaiwaStopped = kaiwaStoppedEvent.Event
local tobashitaEvent = Instance.new("BindableEvent")
-- 決着の演出の中の会話か締めの台詞を、全員がスキップしたときに発火する
KetchakuController.tobashita = tobashitaEvent.Event

-- 決着の演出の中の会話か締めの台詞を流しているか（スキップのボタンを出し、重なる戦闘 HUD を隠している間）
function KetchakuController.isKaiwaChu(): boolean
	return kaiwaChu
end

-- 戦闘の曲を小さく続ける間か（会話の間と、勝利の締め台詞の間。敗北の締め台詞の間は今までどおり曲を止める）
function KetchakuController.isKyokuTsuzuku(): boolean
	return kaiwaMado or shimeChu
end

local function setShimeChu(value: boolean)
	if shimeChu == value then
		return
	end
	shimeChu = value
	shimeChangedEvent:Fire()
end

local function shirusu(id: string)
	table.insert(kiroku, string.format("%s@%.1f", id, os.clock() - todoitaAt))
	gui:SetAttribute("Kiroku", table.concat(kiroku, ","))
end

-- 会話か締めの台詞を終え、会話窓を使っていれば閉じる。流していなければ何もしない
local function stopKaiwa()
	if not kaiwaChu then
		return
	end
	kaiwaChu = false
	kaiwaBan += 1
	if kaiwaMado then
		kaiwaMado = false
		Dialogue.close()
	end
	kaiwaStoppedEvent:Fire()
end

-- 会話の台詞を、演出が届いてからの時刻どおりに会話窓へ出す。流しきったら会話窓を閉じる
local function startKaiwa(enshutsu: RemoteSchema.KetchakuEnshutsu)
	local plan: any = enshutsu
	local serifu = Ketchaku.kaiwaSerifuOf(plan)
	if #serifu == 0 then
		return
	end
	kaiwaBan += 1
	local ban = kaiwaBan
	kaiwaChu = true
	kaiwaMado = true
	kaiwaStartedEvent:Fire()
	local startedAt = todoitaAt
	task.spawn(function()
		for _, item in serifu do
			local delay = startedAt + item.at - os.clock()
			if delay > 0 then
				task.wait(delay)
			end
			if ban ~= kaiwaBan then
				return
			end
			-- 会話窓を使う前に、戦闘の終わりの撃破の知らせを消す（閉じた後は何もしない）
			ObiKanri.owariShimeru()
			local step = item.step
			shirusu(step.id or "Kaiwa")
			-- 出す文は今の言語の表から引き、表示時間は台本の文の長さのまま（サーバーの会話の秒数と合わせる。#393）
			local text = step.text :: string
			local bun = EventScenes.hyojiOf(enshutsu.kaiwa :: string, step)
			task.spawn(Dialogue.say, step.speaker :: string, step.hyojo or "Tsujo", bun, true, Serifu.lineTime(text))
		end
		local nokori = startedAt + (enshutsu.kaiwaMae or 0) + (enshutsu.kaiwaSeconds or 0) - os.clock()
		if nokori > 0 then
			task.wait(nokori)
		end
		if ban == kaiwaBan then
			stopKaiwa()
		end
	end)
end

local function fadeOut(sound: Sound)
	if not sound.Playing then
		return
	end
	local tween =
		TweenService:Create(sound, TweenInfo.new(Config.Ketchaku.JingleFade, Enum.EasingStyle.Linear), { Volume = 0 })
	tween.Completed:Connect(function(state: Enum.PlaybackState)
		if state == Enum.PlaybackState.Completed then
			sound:Stop()
		end
	end)
	tween:Play()
end

local function showTitle(enshutsu: RemoteSchema.KetchakuEnshutsu)
	-- 大きい文と添え書きは、サーバーが符号で送る（Ketchaku.planOf）。今の言語で組む
	local title = Moji.toku(enshutsu.title)
	titleLabel.Text = title
	subLabel.Text = if enshutsu.sub then Moji.toku(enshutsu.sub) else ""
	subLabel.Visible = enshutsu.sub ~= nil
	-- 添え書きの無い表示（勝利）は、大きい文を帯の縦の真ん中に出す（#333）
	titleLabel.Position = UDim2.fromScale(0.5, Ketchaku.titleYOf(enshutsu.sub ~= nil))
	scale.Scale = TITLE_SCALE_FROM
	obi.Visible = true
	TweenService:Create(
		scale,
		TweenInfo.new(Config.Ketchaku.TitleIn, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = 1 }
	):Play()
	gui:SetAttribute("Title", title)
	shirusu("Obi")
	gui:SetAttribute("Shown", (gui:GetAttribute("Shown") :: number? or 0) + 1)
	local jingle = jingles[enshutsu.victory]
	jingle.Volume = Config.Ketchaku.JingleVolume
	jingle.TimePosition = 0
	jingle:Play()
	if enshutsu.victory then
		HokokuOtoKanri.hyoji(HokokuOto.otoOf("Shouri"))
	end
end

local function finish()
	-- 決着の演出を抜けたら、戦闘の終わりの撃破の知らせを次の画面へ持ち越さない（開いていなければ何もしない）
	ObiKanri.owariShimeru()
	if not playing then
		return
	end
	UchitoriEnshutsu.tomeru()
	playing = false
	generation += 1
	stopKaiwa()
	setShimeChu(false)
	obi.Visible = false
	for _, jingle in jingles do
		fadeOut(jingle)
	end
end

local function onEnshutsu(value: unknown)
	if type(value) ~= "table" then
		warn("KetchakuController: 決着の演出の中身が正しくない")
		return
	end
	local enshutsu = value :: RemoteSchema.KetchakuEnshutsu
	generation += 1
	local run = generation
	playing = true
	stopKaiwa()
	todoitaAt = os.clock()
	if enshutsu.tobashi then
		table.insert(kiroku, "Tobashi")
		UchitoriEnshutsu.tomeru()
		tobashitaEvent:Fire()
	else
		kiroku = {}
	end
	gui:SetAttribute("Kiroku", table.concat(kiroku, ","))
	if enshutsu.kaiwa then
		startKaiwa(enshutsu)
	elseif enshutsu.shime then
		kaiwaChu = true
		kaiwaStartedEvent:Fire()
	end
	setShimeChu(enshutsu.victory and not enshutsu.kaiwa)
	local shuryo = RemoteSchema.ketchakuShuryoOf(enshutsu)
	if shuryo then
		-- 戦闘の HUD は、会話と締めの台詞の間と、小さい画面では隠れている（HUDController）
		local hudNashi = Ui.isSmallScreen()
			or Ketchaku.hudTaihiOf(workspace:GetAttribute(Ketchaku.KAIWA_HUD_ATTRIBUTE), kaiwaChu)
		if UchitoriEnshutsu.shuryo(shuryo, hudNashi) then
			shirusu("Cutin")
		end
	end
	-- 撃破の知らせとカットインを待つのは、勝敗の帯を ObiMin 秒見せられる所まで（余韻はサーバーが時間で進める）
	local kigen = todoitaAt + enshutsu.serifuSeconds + enshutsu.yoinSeconds - Config.Ketchaku.ObiMin
	local function machiKa(): boolean
		return run == generation and os.clock() < kigen
	end
	task.delay(enshutsu.serifuSeconds, function()
		if run == generation then
			stopKaiwa()
			setShimeChu(false)
			-- 戦闘の終わりの撃破の知らせとカットインを出し切るのを待ち、残っていれば消してから勝敗の帯を出す（無ければ待たない）
			ObiKanri.owariMatsu(machiKa)
			while UchitoriEnshutsu.isMieru() and machiKa() do
				RunService.Heartbeat:Wait()
			end
			if run == generation then
				ObiKanri.owariShimeru()
				UchitoriEnshutsu.tomeru()
				showTitle(enshutsu)
			end
		end
	end)
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "Ketchaku"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 40
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	obi = HudIsho.obi({
		Name = "Obi",
		AnchorPoint = Vector2.new(0.5, 0.5),
		-- 帯は画面の縦横の真ん中（#333 の本人の依頼 2026-12-05。前は縦 0.42 で、真ん中より上だった）
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 0.26),
		Visible = false,
		Parent = gui,
	}, 0.2, "None")

	scale = Instance.new("UIScale")
	scale.Parent = obi

	titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "Title"
	titleLabel.BackgroundTransparency = 1
	titleLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	titleLabel.Position = UDim2.fromScale(0.5, Ketchaku.titleYOf(true))
	titleLabel.Size = UDim2.fromScale(0.94, 0.7)
	titleLabel.Font = Ui.Font.Heavy
	titleLabel.TextSize = TITLE_TEXT_SIZE
	titleLabel.TextScaled = true
	titleLabel.Parent = obi
	local titleLimit = Instance.new("UITextSizeConstraint")
	titleLimit.MaxTextSize = TITLE_TEXT_SIZE
	titleLimit.MinTextSize = 24
	titleLimit.Parent = titleLabel
	HudIsho.kinMoji(titleLabel, 3)

	subLabel = Instance.new("TextLabel")
	subLabel.Name = "Sub"
	subLabel.BackgroundTransparency = 1
	subLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	subLabel.Position = UDim2.fromScale(0.5, 0.86)
	subLabel.Size = UDim2.fromScale(0.94, 0.22)
	subLabel.Font = Ui.Font.Bold
	subLabel.TextSize = SUB_TEXT_SIZE
	subLabel.TextScaled = true
	subLabel.TextColor3 = Color3.new(1, 1, 1)
	subLabel.Parent = obi
	local subLimit = Instance.new("UITextSizeConstraint")
	subLimit.MaxTextSize = SUB_TEXT_SIZE
	subLimit.MinTextSize = 14
	subLimit.Parent = subLabel
	HudIsho.rinkaku(subLabel, 2)
end

local function buildJingles()
	local folder = Instance.new("Folder")
	folder.Name = "KetchakuJingle"
	local sounds = {}
	for _, victory in { true, false } do
		local definition = Bgm.jingleOf(victory)
		local sound = Instance.new("Sound")
		sound.Name = if victory then "Victory" else "Defeat"
		sound.SoundId = `rbxassetid://{definition.id}`
		sound.Looped = false
		sound.Parent = folder
		jingles[victory] = sound
		table.insert(sounds, sound)
	end
	folder.Parent = SoundService
	task.spawn(function()
		ContentProvider:PreloadAsync(sounds)
		local loaded = true
		for _, sound in sounds do
			if not sound.IsLoaded then
				loaded = false
				warn(`KetchakuController: ジングル {sound.Name}（{sound.SoundId}）を読み込めなかった`)
			end
		end
		gui:SetAttribute("Jingle", loaded)
	end)
end

function KetchakuController.start()
	build()
	buildJingles()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("KetchakuEnshutsu") :: RemoteEvent
	remote.OnClientEvent:Connect(onEnshutsu)
	PartyClient.changed:Connect(function()
		local state = PartyClient.get()
		if not state or state.phase ~= "Ketchaku" then
			finish()
		end
	end)
end

return KetchakuController
