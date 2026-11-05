--!strict
-- 決着の演出の画面（#126 の PM判断 2026-11-05 21:24・21:27）。Remotes.KetchakuEnshutsu を受けて、serifuSeconds の後に
-- 画面の中央へ勝敗の帯を出してジングルを鳴らす。PartyState のフェーズが Ketchaku を抜けたら帯を消し、ジングルを下げる。歩きと跳びはサーバーが止める。
-- 進行はサーバーが時間で進めるので、音が鳴らなくても止まらない。締め台詞は戦闘中の台詞の枠（SerifuController）に出る。
--
-- - 確かめる用に、ScreenGui（PlayerGui.Ketchaku）の Attribute に Title・Shown（帯を出した回数）、ジングルの読み込みを Jingle に書く

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Bgm = require(ReplicatedStorage.Shared.Bgm)
local Config = require(ReplicatedStorage.Shared.Config)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local HudIsho = require(script.Parent.Parent.HudIsho)
local PartyClient = require(script.Parent.Parent.PartyClient)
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
	titleLabel.Text = enshutsu.title
	subLabel.Text = enshutsu.sub or ""
	subLabel.Visible = enshutsu.sub ~= nil
	scale.Scale = TITLE_SCALE_FROM
	obi.Visible = true
	TweenService:Create(
		scale,
		TweenInfo.new(Config.Ketchaku.TitleIn, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = 1 }
	):Play()
	gui:SetAttribute("Title", enshutsu.title)
	gui:SetAttribute("Shown", (gui:GetAttribute("Shown") :: number? or 0) + 1)
	local jingle = jingles[enshutsu.victory]
	jingle.Volume = Config.Ketchaku.JingleVolume
	jingle.TimePosition = 0
	jingle:Play()
end

local function finish()
	if not playing then
		return
	end
	playing = false
	generation += 1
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
	task.delay(enshutsu.serifuSeconds, function()
		if run == generation then
			showTitle(enshutsu)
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
		Position = UDim2.fromScale(0.5, 0.42),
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
	titleLabel.Position = UDim2.fromScale(0.5, 0.4)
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
