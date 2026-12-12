--!strict
-- タイトル画面。入室するたびに、ロビーの画面より手前に出す（保存はしない）。
-- タイトルと「はじめる」のボタンを並べ、
-- はじめるを押したら閉じて、ロビーの画面（出撃前の画面。待機中の人には待機中の表示）に進む。
-- タイトルは ReplicatedStorage.Shared.Title にある。
-- はじめるを押したら、初回プレイの計測用に通知する。
--
-- - 出撃前の画面と待機中の表示は、isOpen と changed を見て、タイトル画面を閉じるまで出さない
--   （後ろの出撃前の画面のボタンを、ゲームパッドで選べないように）
-- - はじめるは、クリック・タッチと、InputMap の Hajimeru（Enter と、ゲームパッドの A・B・X・Y のどれでも）で押す。
--   ゲームパッドのボタンは画面の選択を通さずに受けるので、入室してすぐに押せる（はじめるを選ぶ待ちは無い。#148）。
--   出している間は戦闘の操作を受け付けない（InputController）ので、押したボタンで後ろの奥義などは出ない
-- - 押して閉じた後の Ui.MENU_SWITCH_GUARD 秒は、同じボタンの入力を受けて捨てる（連打で次の画面のボタンを押さないように）
-- - ボタン表記は入力の種類で切り替える。キーボードでは Enter を、ゲームパッドでは A の絵（取れなければ A）を添え、タッチでは添えない
-- - 押した入力は InputLog に残す（どのボタンで進んだかの確認用）
-- - 窓口の ShowTitle が Player の Attribute（Title.REQUEST_ATTRIBUTE）を書き換えたら、もう一度出す（確認用）
-- - 出撃メンバーとしてステージに出ている間は出さない。出している間に出撃したら、押さずに閉じる（Title.canShow）
-- - 後ろの画面は幕で覆う。押した音は Confirm
-- - はじめるの下に Meshy と、OtoLogic の素材（歓声・発動音・接地音）を使っている間はその表記を出す。
--   素材の登録と窓口の試用は開くたびに見る
-- - 小さい画面（スマホ横画面。Ui.isSmallScreen）では、中身を安全な範囲（トップバーとノッチの内側）に置き、
--   行の間隔を詰める。それでも高さに収まらなければ、文字が読める下限とボタンが押せる大きさを下回らない範囲で縮める（Ui.fitHeight）

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local InputMap = require(ReplicatedStorage.Shared.InputMap)
local Kanki = require(ReplicatedStorage.Shared.Kanki)
local Moji = require(ReplicatedStorage.Shared.Moji)
local MusouOto = require(ReplicatedStorage.Shared.MusouOto)
local ShutsugekiIdo = require(ReplicatedStorage.Shared.ShutsugekiIdo)
local SmallScreen = require(ReplicatedStorage.Shared.SmallScreen)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local TatakiOto = require(ReplicatedStorage.Shared.TatakiOto)
local Title = require(ReplicatedStorage.Shared.Title)
local FunnelShirase = require(script.Parent.Parent.FunnelShirase)
local GengoKanri = require(script.Parent.Parent.GengoKanri)
local HudIsho = require(script.Parent.Parent.HudIsho)
local IdoClient = require(script.Parent.Parent.IdoClient)
local InputLog = require(script.Parent.Parent.InputLog)
local PartyClient = require(script.Parent.Parent.PartyClient)
local Ui = require(script.Parent.Parent.Ui)

local TitleController = {}

-- キーとゲームパッドで「はじめる」を押す操作の名前と、押して閉じた後に同じ入力を捨てる操作の名前
local ACTION = "TitleHajimeru"
local GUARD_ACTION = "TitleHajimeruGuard"
-- はじめるのボタンの中に出す、ゲームパッドのボタンの絵の大きさ（ピクセル）
local GLYPH_SIZE = 28
-- ゲームページの一枚目。刃の顔と刀を左に残す（assets/store/thumbnail/army.png、#443）。
local KEY_ART = "rbxassetid://138468506957775"
-- 日英共通の透過ロゴ（assets/store/logo/cryptoninja-1000-slash.png、#148）。
local TITLE_LOGO = "rbxassetid://133151735251819"
local LOGO_ASPECT = 1983 / 793
-- 中身の幅の上限（ピクセル）
local CONTENT_WIDTH = 720
-- 中身の行の間隔
local GAP = 12
-- はじめるのボタンの大きさ
local BUTTON_WIDTH = 240
local BUTTON_HEIGHT = 52
-- 小さい画面での中身の行の間隔と、縮めてよい倍率の下限（一番小さい文字は Ui.TextSize.Body、ボタンははじめる）
local SMALL_GAP = 8
local MIN_SCALE = SmallScreen.minScale(Ui.TextSize.Body, BUTTON_HEIGHT)

type Gui = {
	screen: ScreenGui,
	backdrop: Frame,
	art: ImageLabel,
	fade: UIGradient,
	logo: Frame,
	-- タイトル・はじめるを縦に並べる中身と、その並び
	content: Frame,
	list: UIListLayout,
	hajimeru: TextButton,
	-- はじめるのボタンの右に出す、ゲームパッドの A の絵
	glyph: ImageLabel,
	-- はじめるの下のクレジット
	credit: TextLabel,
}

local gui: Gui? = nil
local open = false
local changedEvent = Instance.new("BindableEvent")

-- タイトル画面を開いたときと閉じたときに発火する
TitleController.changed = changedEvent.Event

-- タイトル画面を出しているか
function TitleController.isOpen(): boolean
	return open
end

-- 読み込み中や画像を取得できないときも、同じ場所に正式名を出す。
local function buildTextLogo(logo: Frame)
	local brand = Ui.text({
		Name = "Brand",
		Parent = logo,
		Size = UDim2.fromScale(1, 0.34),
		Font = Ui.Font.Heavy,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		MojiBun = function(): string
			return string.match(Title.midashi(), "^.-:") or ""
		end,
	})
	HudIsho.rinkaku(brand, 2)
	local headline = Ui.text({
		Name = "Headline",
		Parent = logo,
		Position = UDim2.fromScale(0, 0.3),
		Size = UDim2.fromScale(1, 0.6),
		Font = Ui.Font.Heavy,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		RichText = true,
		MojiBun = function(): string
			local name = string.gsub(Title.midashi(), "^.-:%s*", "")
			return `<i>{name}</i>`
		end,
	})
	HudIsho.kinMoji(headline, 3, HudIsho.Color.Kohaku)
	HudIsho.kirikomi({
		Parent = logo,
		Position = UDim2.fromScale(0.5, 0.89),
		Size = UDim2.fromScale(0.85, 0.033),
	}, HudIsho.Color.Shu, -2, "Left")
end

local function buildLogo(): Frame
	local logo = Ui.create("Frame", {
		Name = "Logo",
		LayoutOrder = 1,
		BackgroundTransparency = 1,
	}) :: Frame
	local textLogo = Ui.create("Frame", {
		Name = "TextLogo",
		Parent = logo,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}) :: Frame
	buildTextLogo(textLogo)
	-- 画像を隠して待つと読み込みが始まらない端末がある。文字の側だけ切り替える。
	local image = Ui.create("ImageLabel", {
		Name = "Wordmark",
		Parent = logo,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		Image = TITLE_LOGO,
	}) :: ImageLabel
	-- IsLoaded の変更通知が届かず、再表示直後は前の値が残ることもある。タイトルを出す間だけ描画前に見る。
	local drawing: RBXScriptConnection? = nil
	local function refresh()
		local fallback = not image.IsLoaded
		if textLogo.Visible ~= fallback then
			textLogo.Visible = fallback
		end
	end
	changedEvent.Event:Connect(function()
		if open then
			refresh()
			drawing = RunService.PreRender:Connect(refresh)
		elseif drawing then
			drawing:Disconnect()
			drawing = nil
		end
	end)
	return logo
end

local function buildGui(): Gui
	local logo = buildLogo()
	local hajimeru = Ui.button({
		Name = "Hajimeru",
		LayoutOrder = 4,
		Size = UDim2.fromOffset(BUTTON_WIDTH, BUTTON_HEIGHT),
		BackgroundColor3 = Ui.Color.GaugeFull,
		Font = Ui.Font.Heavy,
		TextSize = Ui.TextSize.Large,
		MojiKey = "Title.Hajimeru",
	})
	local glyph = Ui.create("ImageLabel", {
		Name = "Glyph",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(GLYPH_SIZE, GLYPH_SIZE),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = hajimeru,
	}) :: ImageLabel
	-- 背景の白い刀に重なっても読めるよう文字に縁を付ける
	local credit = Ui.text({
		Name = "Credit",
		LayoutOrder = 5,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
	})
	HudIsho.rinkaku(credit, 1.5)
	local list = Ui.create("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, GAP),
	})
	-- 位置と幅は applyLayout が画面の大きさに合わせて決める
	local content = Ui.create("Frame", {
		Name = "Content",
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, {
		Ui.create("UISizeConstraint", { MaxSize = Vector2.new(CONTENT_WIDTH, math.huge) }),
		list,
		logo,
		hajimeru,
		credit,
	})
	-- 後ろのロビーと HUD を覆う幕。クリックとタッチを後ろへ通さない
	local backdrop = Ui.create("Frame", {
		Name = "Backdrop",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(4, 12, 23),
		BorderSizePixel = 0,
		Active = true,
		ZIndex = 1,
	})
	local art = Ui.create("ImageLabel", {
		Name = "KeyArt",
		BackgroundTransparency = 1,
		Image = KEY_ART,
		ScaleType = Enum.ScaleType.Crop,
		ZIndex = 1,
	}) :: ImageLabel
	local fade = Ui.create("UIGradient", {
		Parent = art,
		Transparency = HudIsho.sequence({ { 0, 0 }, { 0.3, 0.04 }, { 0.59, 0.68 }, { 1, 0.9 } }),
	}) :: UIGradient
	local screen = Ui.screenGui("Title", Ui.Layer.Title, { backdrop, art, content })
	screen.IgnoreGuiInset = true
	screen.Enabled = false
	return {
		screen = screen,
		backdrop = backdrop :: Frame,
		art = art,
		fade = fade,
		logo = logo,
		content = content :: Frame,
		list = list :: UIListLayout,
		hajimeru = hajimeru,
		glyph = glyph,
		credit = credit,
	}
end

-- クレジットの行を、今の効果音の使い方に合わせる
local function refreshCredit(current: Gui)
	local kanki = Kanki.idOf(Config.Kanki.Id, ReplicatedStorage.Shared.Kanki:GetAttribute(Kanki.SHIKEN_ATTRIBUTE))
		~= nil
	-- 無双乱舞の発動音（#138）も同じ OtoLogic の素材なので、同じ行で表記する
	local musou = MusouOto.idOf(
		Config.MusouOto.Id,
		ReplicatedStorage.Shared.MusouOto:GetAttribute(MusouOto.SHIKEN_ATTRIBUTE)
	) ~= nil
	local tataki = TatakiOto.idOf(
		Config.TatakiOto.Id,
		ReplicatedStorage.Shared.TatakiOto:GetAttribute(TatakiOto.SHIKEN_ATTRIBUTE)
	) ~= nil
	local lines = Title.creditsOf(kanki or musou or tataki)
	current.credit.Text = table.concat(lines, "\n")
	current.credit.Visible = #lines > 0
end

-- 安全な範囲の中でロゴと開始ボタン、クレジットを収める高さ
local contentLimit: number? = nil

-- 横画面は刃の右、縦画面は顔の下にロゴを置く。
local function applyLayout(current: Gui)
	local small = Ui.isSmallScreen()
	Ui.useSafeArea(current.screen, current.backdrop, small)
	local size = if small then Ui.safeAreaSize() else current.screen.AbsoluteSize
	local inner = SmallScreen.innerOf(size.X, size.Y)
	local wide = inner.width >= inner.height and inner.width >= 520
	local portrait = inner.height > inner.width
	local width = math.min(CONTENT_WIDTH, inner.width * (if wide then 0.54 else 1))
	-- 幕の余白まで絵を拡大すると、横向きスマホで顔が切れる。絵だけは端末の寸法で配置する。
	local first, last = GuiService:GetGuiInset()
	current.art.Position = if small then UDim2.fromOffset(-first.X, -first.Y) else UDim2.new()
	-- 縦長では原画の左側を見せる。中央を切り取ると刃が画面外に出る。
	local topBottom = if small then first.Y + last.Y else 0
	local leftRight = if small then first.X + last.X else 0
	local extra = if portrait then math.max(0, (size.Y + topBottom) * 1.55 - size.X - leftRight) else 0
	current.art.Size = UDim2.new(1, leftRight + extra, 1, topBottom)
	current.fade.Rotation = if wide then 0 else 90
	current.content.Position = UDim2.fromOffset(
		inner.x + inner.width * (if wide then 0.71 else 0.5),
		inner.y + inner.height * (if portrait then 0.64 else 0.5)
	)
	current.content.Size = UDim2.fromOffset(width, 0)
	current.logo.Size = UDim2.fromOffset(width, math.min(width / LOGO_ASPECT, inner.height * 0.46))
	current.list.Padding = UDim.new(0, if small then SMALL_GAP else GAP)
	contentLimit = if portrait then inner.height * 0.72 else inner.height
end

-- はじめるのボタン表記。キーボードでは Enter を、ゲームパッドでは A の絵（取れなければ A の文字）を添え、タッチでは添えない
local function refreshLabel(current: Gui)
	local kind = Ui.inputKind()
	local image = if kind == "Gamepad" then Ui.glyph(Enum.KeyCode.ButtonA) else nil
	current.glyph.Image = image or ""
	current.glyph.Visible = image ~= nil
	GengoKanri.kaku(current.hajimeru, function(): string
		return if kind == "Touch" or image
			then Moji.get("Title.Hajimeru")
			else Moji.get("Title.HajimeruKey", { key = Ui.label(InputMap.Hajimeru.labels, kind) })
	end)
end

-- はじめるを押す入力（InputMap の Hajimeru のキーボードとゲームパッドの入力）
local function keyCodes(): { Enum.KeyCode }
	local result = {}
	for _, list in { InputMap.Hajimeru.keyboard, InputMap.Hajimeru.gamepad } do
		for _, input in list do
			local kind, name = InputMap.parse(input)
			local value: Enum.KeyCode? = nil
			if kind == "KeyCode" and name then
				local ok, found = pcall(function(): any
					return (Enum.KeyCode :: any)[name]
				end)
				value = if ok then found else nil
			end
			if value then
				table.insert(result, value)
			else
				warn(`TitleController: 対応表の入力 {input} は KeyCode に無い`)
			end
		end
	end
	return result
end

-- 本人が今タイトル画面を出せるか（出撃メンバーとしてステージに出ていないか）
local function canShowNow(): boolean
	local state = PartyClient.get()
	local me = PartyClient.me()
	return Title.canShow(if state then state.phase else nil, me ~= nil and not me.waiting)
end

-- 押して閉じた後、Ui.MENU_SWITCH_GUARD 秒だけ、はじめるの入力を受けて捨てる（連打した入力を次の画面に渡さない）。
-- 次の画面の操作（出撃前の画面の戻るなど。優先度 High）より先に受けるよう、優先度を上げる
local GUARD_PRIORITY = Enum.ContextActionPriority.High.Value + 10
local guardToken = 0
local function guardAfterClose()
	guardToken += 1
	local token = guardToken
	ContextActionService:BindActionAtPriority(GUARD_ACTION, function()
		return Enum.ContextActionResult.Sink
	end, false, GUARD_PRIORITY, table.unpack(keyCodes()))
	task.delay(Ui.MENU_SWITCH_GUARD, function()
		if token == guardToken then
			ContextActionService:UnbindAction(GUARD_ACTION)
		end
	end)
end

-- 閉じる。pressed なら押して閉じた（連打の入力を捨てる）
local function close(pressed: boolean)
	local current = gui
	if not open or not current then
		return
	end
	open = false
	ContextActionService:UnbindAction(ACTION)
	if pressed then
		guardAfterClose()
	end
	-- 選択を外しておき、出撃前の画面が最初のボタンを選べるようにする
	local selected = GuiService.SelectedObject
	if selected and selected:IsDescendantOf(current.screen) then
		GuiService.SelectedObject = nil
	end
	current.screen.Enabled = false
	changedEvent:Fire()
end

-- はじめるを押す。source は押した入力（記録用）
local function press(source: string)
	if not open then
		return
	end
	InputLog.note(`はじめる（{source}）`)
	SoundPlayer.playUi("Confirm")
	close(true)
	-- ファネルの記録（#441）。タイトルを抜けた
	FunnelShirase.shiraseru("Title")
end

local function openTitle()
	local current = gui
	if open or not current then
		return
	end
	open = true
	guardToken += 1
	ContextActionService:UnbindAction(GUARD_ACTION)
	refreshLabel(current)
	refreshCredit(current)
	current.screen.Enabled = true
	ContextActionService:BindActionAtPriority(ACTION, function(_, state, input)
		if state == Enum.UserInputState.Begin then
			press(input.KeyCode.Name)
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value, table.unpack(keyCodes()))
	changedEvent:Fire()
end

function TitleController.start()
	local current = buildGui()
	gui = current
	-- 小さい画面で高さに収まらなければ縮める
	local refit = Ui.fitHeight(current.content, function()
		return contentLimit, MIN_SCALE
	end)
	local function relayout()
		applyLayout(current)
		refit()
	end
	Ui.onSafeAreaChanged(relayout)
	relayout()
	current.hajimeru.Activated:Connect(function(input)
		press(if input then `ボタン {input.UserInputType.Name}` else "ボタン")
	end)
	PartyClient.changed:Connect(function()
		-- 出している間に出撃メンバーとしてステージに出たら（窓口で出し直した後に出撃したときなど）、押さずに閉じる
		if open and not canShowNow() then
			close(false)
		end
	end)
	Players.LocalPlayer:GetAttributeChangedSignal(Title.REQUEST_ATTRIBUTE):Connect(function()
		if canShowNow() then
			openTitle()
		end
	end)
	Ui.onInputKindChanged(function()
		if open then
			refreshLabel(current)
		end
	end)
	-- 言語が変わったら、クレジットの行を引き直す（題・表記・はじめるは GengoKanri.kaku が書き直す。#392）
	GengoKanri.onKawatta(function()
		refreshCredit(current)
	end)
	-- 入室したら、PartyState が届く前でも出す（出撃中に入った待機中の人も）。
	-- 出撃か帰還でサーバーを移ってきた人には出さない（#187）
	if ShutsugekiIdo.titleDasu(IdoClient.kippu()) then
		openTitle()
	end
end

return TitleController
