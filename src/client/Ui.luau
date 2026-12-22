--!strict
-- 画面の共通部品。Instance の生成、書体と文字の大きさ、画面の配色、ボタン、
-- 入力の種類とボタン表記の切り替え、ゲームパッドのボタンの絵、ゲームパッドでボタンを選んでよくなるまでの待ち、
-- ゲームパッドやキーの操作で選んでいる部品の移動、
-- ScreenGui の重なり順、タッチの配置、タッチで遊んでいるか、安全な範囲の大きさと小さい画面（スマホ横画面）の部品をまとめる。
-- 軍・クラン・キャラクターの色は ReplicatedStorage.Shared.Colors に置く。
--
-- - ゲームパッドで選んでいるボタン（フォーカス）は、ボタンの外側に水色の枠を出す。確定した選択（金色の枠と「選択中」）と
--   見分けられるように、色と位置を分ける（#131）
-- - 窓口の SetInputKind が Player の Attribute（InputMap.KIND_ATTRIBUTE）に入力の種類を書いたら、その種類に決めて扱う（確認用）
-- - 端末と入力の判断は 4 つの問いにまとめてある（#222 の PM判断 2026-12-02。決め方と使いどころの一覧は
--   ReplicatedStorage.Shared.Tanmatsu の頭）。重い端末か（isOmoiTanmatsu）・タッチで操作しているか（isTouchInput）・
--   画面が小さいか（isSmallScreen）・今の入力の種類（inputKind）。UserInputService の PreferredInput などを各画面で直に読まない

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")

local HudKankaku = require(ReplicatedStorage.Shared.HudKankaku)
local InputMap = require(ReplicatedStorage.Shared.InputMap)
local Moji = require(ReplicatedStorage.Shared.Moji)
local MojiOsame = require(ReplicatedStorage.Shared.MojiOsame)
local SmallScreen = require(ReplicatedStorage.Shared.SmallScreen)
local Tanmatsu = require(ReplicatedStorage.Shared.Tanmatsu)
local TouchLayout = require(ReplicatedStorage.Shared.TouchLayout)
local GengoKanri = require(script.Parent.GengoKanri)

local Ui = {}

-- 欄に収める文の幅（Ui.osameru）に足す余り。測った幅と描いた幅の端数で、ちょうどの文がはみ出さないように
-- （固定札の文の幅の MEASURE_YOYUU と同じ値。LabelSentakuController）
local OSAME_YOYUU = 2

-- ScreenGui の重なり順（DisplayOrder）。後に書いたものほど上に重なる
Ui.Layer = {
	Hud = 10,
	-- 撃たれた向きの印（UtaretaMukiController。#476）。HUD より上、タッチの操作ボタンより下
	UtaretaMuki = 11,
	TouchControls = 12,
	BattleStatus = 15,
	-- 中にいる拠点の固定札（LabelSentakuController）
	KoteiFuda = 17,
	Minimap = 20,
	-- 撃破の節目と自分の秘計の墨帯のカットイン（SumiobiHyoji。#182 の PM判断 2026-10-22 15:37）。見本と同じくミニマップより上、
	-- 台詞と秘計の知らせ（危機の知らせも出る）より下に描く
	Sumiobi = 25,
	BattleSerifu = 30,
	HikeiNotice = 40,
	Waiting = 60,
	Letterbox = 65,
	SkipCount = 70,
	Dialogue = 80,
	Selection = 90,
	-- 出撃前の画面から開く窓（特技ツリーなど）
	LobbyWindow = 95,
	Result = 100,
	Title = 110,
	-- 戦場へ出るときの暗転（AntenClient。#352）。移動の覆いのすぐ下で、HUD・会話・選択・リザルト・タイトルの画面より上
	Anten = 115,
	-- 切符からの出撃を待つ間の覆い（IdoClient。#187）
	Ido = 120,
	-- 出撃の一枚絵の幕（ShutsujinMaku。#605）。閉まった障子を、下の覆いか暗転へ渡す
	Shutsujin = 125,
}

-- 右上のミニマップの一辺と、画面の上端・右端からの余白（ピクセル）。
-- 上端からの余白は、画面上部の戦況（上端から 8、高さ 68）の下にあける。狭い画面で戦況と重ならないように。
-- 右端からの余白は HUD の間隔の決まりの画面の端（HudKankaku.Hashi）。秘計の知らせはミニマップの左に積む
Ui.Minimap = {
	Size = 200,
	Top = 84,
	Right = HudKankaku.Hashi,
}

-- 書体の段階
Ui.Font = {
	Body = Enum.Font.Gotham,
	Bold = Enum.Font.GothamBold,
	Heavy = Enum.Font.GothamBlack,
}

-- 文字の大きさの段階
Ui.TextSize = {
	Small = 14,
	Body = 18,
	Large = 24,
	Title = 32,
	Huge = 44,
}

-- 画面の配色
Ui.Color = {
	Text = Color3.new(1, 1, 1),
	Panel = Color3.fromRGB(30, 30, 30),
	Accent = Color3.fromRGB(255, 220, 150),
	Selected = Color3.fromRGB(255, 200, 60),
	-- 確定した選択の背景。金色の枠（Selected）と合わせて、フォーカスの枠（Focus）と見分ける
	SelectedFill = Color3.fromRGB(70, 55, 20),
	-- ゲームパッドやキーの操作で選んでいるボタンの枠（フォーカス）
	Focus = Color3.fromRGB(90, 210, 255),
	Disabled = Color3.fromRGB(90, 90, 90),
	Gauge = Color3.fromRGB(255, 140, 40),
	GaugeFull = Color3.fromRGB(255, 60, 30),
	Health = Color3.fromRGB(90, 200, 110),
	HealthLow = Color3.fromRGB(230, 70, 60),
}

-- props を instance に設定する。文字（TextLabel・TextButton・TextBox）の props には、Text の代わりに次の 2 つを書ける（#392）
-- - MojiKey: 文字の表のキー。今の言語で Text を書き、言語が変わったら書き直す（GengoKanri.kaku）
-- - MojiBun: 今の言語の文を返す関数（差込のある文）。同じく言語が変わったら書き直す
local function kakeru(instance: Instance, props: { [string]: any })
	for key, value in props do
		if key == "MojiKey" then
			GengoKanri.kaku(instance :: any, function(): string
				return Moji.get(value)
			end)
		elseif key == "MojiBun" then
			GengoKanri.kaku(instance :: any, value)
		else
			(instance :: any)[key] = value
		end
	end
end

-- className の Instance を作り、props を設定して children を入れる（props の MojiKey・MojiBun は上の kakeru）
function Ui.create<T>(className: string, props: { [string]: any }, children: { Instance }?): T
	local instance = Instance.new(className :: any)
	kakeru(instance, props)
	local list: { Instance } = children or {}
	for _, child in list do
		child.Parent = instance
	end
	return instance :: any
end

-- 重なり順を決めた ScreenGui を作って PlayerGui に置く。layer は Ui.Layer の値
function Ui.screenGui(name: string, layer: number, children: { Instance }?): ScreenGui
	return Ui.create("ScreenGui", {
		Name = name,
		DisplayOrder = layer,
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	}, children)
end

-- ゲームパッドで選んでいるボタン（フォーカス）を囲む枠のボタンからの離れ（ピクセル）。ボタンの金色の枠（確定した選択）の外に出す
local FOCUS_OUTSET = 5
-- 選択の枠の線の太さ
local FOCUS_THICKNESS = 3

-- ゲームパッドで選んでいるボタンを囲む枠。ボタンの SelectionImageObject に使う。
-- 確定した選択の金色の枠と重ならないよう、ボタンの外側に水色で出す
local selectionFrame: Frame? = nil
local function getSelectionFrame(): Frame
	if not selectionFrame then
		selectionFrame = Ui.create("Frame", {
			Name = "SelectionFrame",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(-FOCUS_OUTSET, -FOCUS_OUTSET),
			Size = UDim2.new(1, FOCUS_OUTSET * 2, 1, FOCUS_OUTSET * 2),
		}, {
			Ui.create("UICorner", { CornerRadius = UDim.new(0, 10) }),
			Ui.create("UIStroke", {
				Color = Ui.Color.Focus,
				Thickness = FOCUS_THICKNESS,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
		})
	end
	return selectionFrame :: Frame
end

-- 共通の見た目の文字。背景なし・左寄せ・本文の大きさで作り、props で上書きする
function Ui.text(props: { [string]: any }): TextLabel
	local kotei: { [string]: any } = {
		BackgroundTransparency = 1,
		Font = Ui.Font.Body,
		TextSize = Ui.TextSize.Body,
		TextColor3 = Ui.Color.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
	}
	for key, value in props do
		kotei[key] = value
	end
	return Ui.create("TextLabel", kotei)
end

-- 共通の見た目のボタン。props で位置や文言を上書きする
function Ui.button(props: { [string]: any }): TextButton
	local button = Ui.create("TextButton", {
		AutoButtonColor = true,
		BackgroundColor3 = Ui.Color.Panel,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Font = Ui.Font.Bold,
		TextSize = Ui.TextSize.Body,
		TextColor3 = Ui.Color.Text,
		Selectable = true,
		SelectionImageObject = getSelectionFrame(),
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 8) }),
		Ui.create("UIStroke", {
			Color = Ui.Color.Accent,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
	})
	kakeru(button, props)
	return button :: TextButton
end

export type InputKind = "Keyboard" | "Gamepad" | "Touch"

-- 入力の種類を UserInputType から判定する。キーボードとマウスはまとめて Keyboard
local function inputKindOf(inputType: Enum.UserInputType): InputKind?
	if inputType == Enum.UserInputType.Touch then
		return "Touch"
	end
	local name = inputType.Name
	if string.sub(name, 1, 7) == "Gamepad" then
		return "Gamepad"
	end
	if inputType == Enum.UserInputType.Keyboard or string.sub(name, 1, 5) == "Mouse" then
		return "Keyboard"
	end
	return nil
end
Ui.inputKindOf = inputKindOf

-- 入室してすぐの種類（決め方は ReplicatedStorage.Shared.Tanmatsu の shokiNyuryokuOf）
local function initialKind(): InputKind
	return Tanmatsu.shokiNyuryokuOf(
		#UserInputService:GetConnectedGamepads() > 0,
		inputKindOf(UserInputService:GetLastInputType()),
		UserInputService.TouchEnabled,
		UserInputService.KeyboardEnabled
	)
end

-- 実際の入力から決めた種類に、窓口の SetInputKind で決めた種類（Player の Attribute）を当てた今の種類
-- （決め方は ReplicatedStorage.Shared.Tanmatsu の nyuryokuOf）
local function kindNow(detected: InputKind): InputKind
	return Tanmatsu.nyuryokuOf(Players.LocalPlayer:GetAttribute(InputMap.KIND_ATTRIBUTE), detected)
end

local detectedKind: InputKind = initialKind()
local currentKind: InputKind = kindNow(detectedKind)
local kindChanged = Instance.new("BindableEvent")

local function applyKind()
	local kind = kindNow(detectedKind)
	if kind ~= currentKind then
		currentKind = kind
		kindChanged:Fire(kind)
	end
end

local function setKind(kind: InputKind)
	detectedKind = kind
	applyKind()
end

-- ゲームパッドをつないだらゲームパッド、最後に使った入力が変わったらその種類にする
UserInputService.GamepadConnected:Connect(function()
	setKind("Gamepad")
end)
UserInputService.GamepadDisconnected:Connect(function()
	if #UserInputService:GetConnectedGamepads() == 0 then
		setKind(inputKindOf(UserInputService:GetLastInputType()) or "Keyboard")
	end
end)
UserInputService.LastInputTypeChanged:Connect(function(inputType)
	local kind: InputKind? = inputKindOf(inputType)
	if kind then
		setKind(kind)
	end
end)
Players.LocalPlayer:GetAttributeChangedSignal(InputMap.KIND_ATTRIBUTE):Connect(applyKind)

-- 今の入力の種類（端末と入力の 4 つの問いの 1 つ。一覧は ReplicatedStorage.Shared.Tanmatsu の頭）。最後に使った入力で決め、
-- 窓口の SetInputKind で決められる。キーの表記を出す・隠す・替える所は、どれもこれだけで決める（#222 の PM判断 2026-12-02。
-- 端末の種類・タッチの操作ボタンを出しているか・画面の大きさでは決めない）
function Ui.inputKind(): InputKind
	return currentKind
end

-- 入力の種類が変わったときに呼ぶ
function Ui.onInputKindChanged(callback: (InputKind) -> ()): RBXScriptConnection
	return kindChanged.Event:Connect(callback)
end

-- ゲームパッドで画面のボタンを選べるようになる、入室からの秒数（time()）と、キャラクターの Humanoid を待つ秒数の上限
local SELECT_AFTER_START = 3
local HUMANOID_TIMEOUT = 10
-- 決定のボタン（A）を離すのを待つ秒数の上限
local RELEASE_TIMEOUT = 3

-- 画面を切り替えた（タイトル画面を閉じた）後、次の画面でボタンを選ぶまであける秒数。
-- 連打した A が次の画面の最初のボタンを押してしまわないように（#148）
Ui.MENU_SWITCH_GUARD = 0.4

-- どれかのゲームパッドで決定のボタン（A）を押しているか
local function isKetteiHeld(): boolean
	for _, gamepad in UserInputService:GetConnectedGamepads() do
		if UserInputService:IsGamepadButtonDown(gamepad, Enum.KeyCode.ButtonA) then
			return true
		end
	end
	return false
end

-- ゲームパッドで画面のボタンを選んでよくなる（GuiService.SelectedObject を設定してよくなる）まで待つ。
-- 入室直後に選ぶと、ゲームパッドをつないだままテストプレイを始めたときに Studio が落ちる。
-- そのため、入室から SELECT_AFTER_START 秒たち、キャラクターが出るまで待つ。
-- notBefore（time() の時刻）を渡すと、その時刻になるまでも待つ。
-- 決定のボタン（A）を押したままなら、離すまで待つ（長押しした A が、選んだボタンを押さないように）。
-- 待った後に、画面を閉じていないかなどを呼び出し元で確かめてから選ぶ
function Ui.waitForSelectable(notBefore: number?)
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end
	local player = Players.LocalPlayer
	local character = player.Character or player.CharacterAdded:Wait()
	character:WaitForChild("Humanoid", HUMANOID_TIMEOUT)
	local rest = math.max(SELECT_AFTER_START, notBefore or 0) - time()
	if rest > 0 then
		task.wait(rest)
	end
	local deadline = os.clock() + RELEASE_TIMEOUT
	while isKetteiHeld() and os.clock() < deadline do
		task.wait()
	end
end

-- 今すぐ GuiService.SelectedObject を設定してよいか（入室から SELECT_AFTER_START 秒たち、キャラクターがいる）。
-- 押した操作に合わせてすぐ選ぶとき（戻るなど）に使う。待てるときは Ui.waitForSelectable で待つ
function Ui.canSelectNow(): boolean
	local character = Players.LocalPlayer.Character
	return time() >= SELECT_AFTER_START and character ~= nil and character:FindFirstChildOfClass("Humanoid") ~= nil
end

-- ゲームパッドのボタンの絵（Roblox が今つないでいるゲームパッドに合わせて返す。Xbox と PlayStation の絵がある）。
-- 取れなければ nil（呼び出し元は InputMap の表記の文字を出す）
function Ui.glyph(keyCode: Enum.KeyCode): string?
	local ok, image = pcall(function()
		return UserInputService:GetImageForKeyCode(keyCode)
	end)
	if ok and type(image) == "string" and image ~= "" then
		return image
	end
	return nil
end

-- screen の中で、ゲームパッドやキーの操作で選んでいる部品（GuiService.SelectedObject）が別の部品へ移ったときに呼ぶ。
-- 何も選んでいない状態から選んだとき（画面を開いて最初のボタンを選んだとき）、選択を外したとき、
-- ほかの画面の部品との間で移ったときは呼ばない
function Ui.onSelectionMoved(screen: ScreenGui, callback: () -> ()): RBXScriptConnection
	local previous: GuiObject? = GuiService.SelectedObject
	return GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
		local from = previous
		local to = GuiService.SelectedObject
		previous = to
		if from and to and from ~= to and from:IsDescendantOf(screen) and to:IsDescendantOf(screen) then
			callback()
		end
	end)
end

export type Labels = {
	Keyboard: string,
	Gamepad: string,
	Touch: string?,
}

-- 入力の種類に合わせたボタン表記を返す。kind を省くと今の入力の種類を使う。
-- 言語で変わる表記（「十字キー左」「クリック」）は、今の言語の文で返る（InputMap.hyokiOf。#392）
function Ui.label(labels: Labels, kind: InputKind?): string
	local which = kind or currentKind
	if which == "Gamepad" then
		return InputMap.hyokiOf(labels, "Gamepad")
	elseif which == "Touch" then
		return labels.Touch or InputMap.hyokiOf(labels, "Keyboard")
	end
	return InputMap.hyokiOf(labels, "Keyboard")
end

-- タッチの配置。タッチの操作ボタンを出している間と、画面が小さい人の戦闘の画面（TouchControlsController が
-- Tanmatsu.hudTouchHaichiOf で決める。#222 の PM判断 2026-12-03）は、戦闘の画面を同じ倍率で縮め、縮める前の大きさの画面に
-- 置いたように並べる（計算は ReplicatedStorage.Shared.TouchLayout）。操作ボタンを出しているか（botan）は別の値で、
-- ゲームパッドをつないだスマホは active だけが true（操作ボタンの跡を空けたタッチの配置）
export type TouchLayout = {
	-- 戦闘の画面をタッチの配置にしているか（HUD の情報の枠・台詞・知らせ・固定札・墨帯の置き方はこれを読む）
	active: boolean,
	-- タッチの操作ボタンを出しているか（true なら active も true）。操作ボタンの枚が代わりに出るもの（HUD の秘計の枚）だけが読む
	botan: boolean,
	-- 戦闘の画面を縮める倍率。タッチの配置でないときは 1
	scale: number,
	-- タッチの配置のときの配置（TouchLayout.compute の結果）。台詞と秘計の知らせは、ここから位置と倍率を読む
	placement: TouchLayout.Layout?,
}

local touchLayout: TouchLayout = { active = false, botan = false, scale = 1, placement = nil }
local touchLayoutChanged = Instance.new("BindableEvent")

-- 今のタッチの配置
function Ui.touchLayout(): TouchLayout
	return touchLayout
end

-- 今の画面の大きさで決めたタッチの配置（操作ボタンを出していない間も、TouchControlsController が決め直すたびに覚える）
local touchKouho: TouchLayout.Layout? = nil

-- 戦闘の画面をタッチの配置で見る人（タッチで遊んでいる人と、画面が小さい人。Tanmatsu.hudTouchHaichiOf）の、今の画面の
-- タッチの配置。タッチの配置にしていない間（決着の演出の勝利の会話）も返す。足元の帯を、戦闘中と同じ場所に置くために読む
-- （KaiwaMado。本人 2026-11-30「中央下に統一してほしい」）。どちらでもなければ nil（PC の置き方）
function Ui.touchHaichi(): TouchLayout.Layout?
	if touchLayout.placement then
		return touchLayout.placement
	end
	return if Tanmatsu.hudTouchHaichiOf(Ui.isTouchInput(), Ui.isSmallScreen(), true) then touchKouho else nil
end

-- タッチの配置を切り替える。active は戦闘の画面をタッチの配置にするか、placement は今の画面の大きさで決めた配置、botan は
-- タッチの操作ボタンを出しているか（出しているなら active も true で渡す）。TouchControlsController だけが呼ぶ
function Ui.setTouchLayout(active: boolean, placement: TouchLayout.Layout, botan: boolean)
	touchKouho = placement
	local nextScale = if active then placement.scale else 1
	local previous = touchLayout.placement
	-- 同じ大きさでも、スマホの小さい画面かが変わって詳細の2段を置くか・固定札の置き場所か形が変われば、置き直す
	-- （TouchLayout.sameHaichi。詳細の2段がどちらも無い画面でも、固定札を前の位置と形のまま残さない）
	local samePlacement = not active or TouchLayout.sameHaichi(previous, placement)
	-- 配置が同じでも、操作ボタンを出しているかが変われば知らせる（小さい画面でタッチとゲームパッドを替えたとき、HUD の秘計の
	-- 枚を出す・隠すを替える）
	if
		active == touchLayout.active
		and botan == touchLayout.botan
		and nextScale == touchLayout.scale
		and samePlacement
	then
		return
	end
	touchLayout = { active = active, botan = botan, scale = nextScale, placement = if active then placement else nil }
	touchLayoutChanged:Fire()
end

-- タッチの配置が変わったときに呼ぶ
function Ui.onTouchLayoutChanged(callback: (TouchLayout) -> ()): RBXScriptConnection
	return touchLayoutChanged.Event:Connect(function()
		callback(touchLayout)
	end)
end

-- 戦闘の画面の部品（ScreenGui の直下の Frame）をタッチの配置に合わせる。タッチの配置の間は、部品を倍率で縮め（UIScale）、
-- 位置の Offset も同じ倍率で縮める（縮める前の大きさの画面に置いた位置になる）。大きさは Offset で決めた部品にだけ使う。
-- touchPosition と touchAnchor を渡すと、タッチの配置の間はその位置（縮める前の値）と AnchorPoint に移す。
-- scaleOf を渡すと、タッチの配置の間の部品の倍率を、戦闘の画面の倍率から scaleOf で決める（読ませる部品を読める下限で止めるとき）。
-- 元の位置と AnchorPoint は、呼んだときの値を覚えておき、タッチの配置をやめたら戻す。pcPlace を渡すと、タッチの配置でない間の
-- 位置と AnchorPoint と倍率を pcPlace で決める（窓の大きさとトップバーで変わる部品。返り値の関数を呼ぶと置き直す）。
-- touchPlace を渡すと、タッチの配置の間の位置を touchPlace で決める（倍率を受け取り、実際のピクセルの位置を返す。nil を
-- 返したら今までどおり。タッチの配置でトップバーの空きへ寄せる上部の戦況。倍率と AnchorPoint は変えない）。
-- layoutOf を渡すと、今のタッチの配置の代わりに layoutOf が返す配置に合わせる（知らせの並びの Ui.shiraseTouchLayout。
-- 足元に積む間は、タッチの配置でも PC と同じ pcPlace で置く）
function Ui.fitTouchLayout(
	object: GuiObject,
	touchPosition: UDim2?,
	touchAnchor: Vector2?,
	scaleOf: ((scale: number) -> number)?,
	pcPlace: (() -> (UDim2, Vector2?, number?))?,
	touchPlace: ((scale: number) -> UDim2?)?,
	layoutOf: (() -> TouchLayout)?
): () -> ()
	local basePosition = object.Position
	local baseAnchor = object.AnchorPoint
	local scaler = Ui.create("UIScale", { Name = "TouchScale", Parent = object }) :: UIScale
	local function apply(ima: TouchLayout)
		local layout = if layoutOf then layoutOf() else ima
		if pcPlace and not layout.active then
			local position, anchor, scale = pcPlace()
			scaler.Scale = scale or 1
			object.AnchorPoint = anchor or baseAnchor
			object.Position = position
			return
		end
		local position = if layout.active and touchPosition then touchPosition else basePosition
		local scale = if layout.active then layout.scale else 1
		scaler.Scale = if layout.active and scaleOf then scaleOf(scale) else scale
		object.AnchorPoint = if layout.active and touchAnchor then touchAnchor else baseAnchor
		-- 窓口の SetScreenSize の仮の大きさがある間のタッチの配置は、画面の割合（Scale）で決めた位置を、実際の窓でなく仮の
		-- 大きさの割合に直す（上部の戦況・ミニマップ・秘計の知らせ・左下の枠が、仮の大きさの中に並ぶ。#125。前は実際の窓の
		-- 右端・真ん中・下端に並び、仮の大きさで決めた操作ボタンや会話の枠と画で重なって見えた）。仮の大きさが無ければ今までどおり
		local giji = Players.LocalPlayer:GetAttribute(SmallScreen.SIZE_ATTRIBUTE)
		local placed = if layout.active and touchPlace then touchPlace(scale) else nil
		if placed then
			object.Position = if typeof(giji) == "Vector2"
				then UDim2.fromOffset(
					placed.X.Scale * giji.X + placed.X.Offset,
					placed.Y.Scale * giji.Y + placed.Y.Offset
				)
				else placed
			return
		end
		if layout.active and typeof(giji) == "Vector2" then
			object.Position = UDim2.fromOffset(
				position.X.Scale * giji.X + position.X.Offset * scale,
				position.Y.Scale * giji.Y + position.Y.Offset * scale
			)
			return
		end
		object.Position =
			UDim2.new(position.X.Scale, position.X.Offset * scale, position.Y.Scale, position.Y.Offset * scale)
	end
	Ui.onTouchLayoutChanged(apply)
	-- 仮の大きさを決めた・外したときも置き直す（配置が同じで onTouchLayoutChanged が来ないときのため。窓口を使わなければ来ない）
	Players.LocalPlayer:GetAttributeChangedSignal(SmallScreen.SIZE_ATTRIBUTE):Connect(function()
		apply(touchLayout)
	end)
	apply(touchLayout)
	return function()
		apply(touchLayout)
	end
end

-- Roblox のトップバーの実際の値（TouchLayout.pcGekihasuOf などに渡す）。height は安全な範囲より上の高さ、left と right は
-- 開発者が使ってよい横の範囲（GuiService.TopbarInset）
function Ui.topbar(): TouchLayout.Topbar
	local inset = GuiService:GetGuiInset()
	local band = GuiService.TopbarInset
	return { height = inset.Y, left = band.Min.X, right = band.Max.X }
end

-- タッチの配置（スマホもタブレットも）で、上部の戦況をトップバーの空きへ寄せるか（TouchLayout.touchJokyoYOf）を決めるための、
-- 狭く見積もったトップバーの値（#182 の PM判断 2026-11-18）。ノッチのある端末で GuiService.TopbarInset の横の値が画面の左端
-- からか安全な範囲の左端からかを実機で測っていないので、どちらでも Roblox の操作とノッチに掛からない範囲にする（左は値の
-- まま、右は安全な範囲に入らない左右の幅の合計 origin（Ui.safeAreaYohakuX）を引く）。高さは、安全な範囲より上の高さと
-- トップバーの空きの高さの小さいほう
function Ui.touchTopbar(origin: number): TouchLayout.Topbar
	local inset = GuiService:GetGuiInset()
	local band = GuiService.TopbarInset
	return {
		height = math.min(inset.Y, band.Height),
		left = band.Min.X,
		right = band.Max.X - math.max(origin, 0),
	}
end

-- トップバーの空きが変わったときに呼ぶ
function Ui.onTopbarChanged(callback: () -> ()): RBXScriptConnection
	return GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(callback)
end

-- タッチで操作しているか（端末と入力の 4 つの問いの 1 つ。一覧は ReplicatedStorage.Shared.Tanmatsu の頭。フェーズを問わない）。
-- TouchControlsController が Tanmatsu.touchSosaOf（TouchControls.isActive）で決める（戦闘の操作ボタンを出すかと同じ判断。
-- 窓口の SetTouchControls で強制できる）。イベントシーンのスキップのボタンの大きさと位置など、指で押す前提の置き方に使う。
-- キーの表記を出すかには使わない（Ui.inputKind）
local touchInput = false
local touchInputChanged = Instance.new("BindableEvent")

function Ui.isTouchInput(): boolean
	return touchInput
end

-- TouchControlsController だけが呼ぶ。変わったら、安全な範囲が変わったときと同じ知らせ（onSafeAreaChanged）で各画面が置き直す
function Ui.setTouchInput(active: boolean)
	if active ~= touchInput then
		touchInput = active
		touchInputChanged:Fire(active)
	end
end

-- 重い端末か（端末と入力の 4 つの問いの 1 つ。一覧は ReplicatedStorage.Shared.Tanmatsu の頭）。スマホ・タブレットで、サーバーへ
-- 知らせる端末の種類（#204 の下忍の個体の上限 0.7 倍）と同じ判断（Tanmatsu.omoiOf）。TouchControlsController が決める。
-- 各自の画面の重さのための間引き（兵站切断の光の上限・花吹雪の花びらの枚数）はこれで決める。入力の種類と画面の大きさを
-- 見ないので、ゲームパッドやキーボードを使っても替わらない。窓口の SetTanmatsu はサーバーの下忍の数だけに効き、ここには効かない
local omoiTanmatsu = false

function Ui.isOmoiTanmatsu(): boolean
	return omoiTanmatsu
end

-- TouchControlsController だけが呼ぶ（読む側は使うたびに読むので、変わった知らせは無い）
function Ui.setOmoiTanmatsu(active: boolean)
	omoiTanmatsu = active
end

-- スマホの小さい画面か（ReplicatedStorage.Shared.SmallScreen の isSumaho。タッチの端末で、安全な範囲の実際の大きさの短い辺が
-- 480 未満。窓口の SetSumaho で決められる）。TouchControlsController が決める。この画面では、ミニマップの下の武将の詳細の2段を
-- 出さず、中にいる拠点の固定札を省スペース版にする（#119 の PM判断 2026-10-24 13:41・15:45。タッチの配置は
-- TouchLayout.compute が、PC の配置は TouchLayout.pcButaiShosaiOf・pcKoteiFudaOf が決める）。中にいない拠点と秘計の地点の
-- ワールドの名札も出さない（#119 の PM判断 2026-10-24 23:36。LabelSentakuController）。タッチで遊んでいるかと違い、
-- ゲームパッドに切り替えても変わらない
local sumaho = false

function Ui.isSumaho(): boolean
	return sumaho
end

-- TouchControlsController だけが呼ぶ。変わったら、安全な範囲が変わったときと同じく各画面の配置を決め直させる
-- （onSafeAreaChanged。PC の配置の詳細・固定札・節目の大見出しが、詳細を置くかを読み直す）
local sumahoChanged = Instance.new("BindableEvent")
function Ui.setSumaho(active: boolean)
	if active ~= sumaho then
		sumaho = active
		sumahoChanged:Fire(active)
	end
end

-- タブレットか（ReplicatedStorage.Shared.SmallScreen の isTablet。タッチの端末で、スマホの小さい画面でない画面。窓口の SetTablet で
-- 決められる）。TouchControlsController が決める。この画面でも、ミニマップの下の武将の詳細の2段を出さず、左上の秘計の枚を
-- 小さくする（#119 の PM判断 2026-10-31。タッチの配置は TouchLayout.compute が、PC の配置の詳細は TouchLayout.pcButaiShosaiOf が
-- 決める）。スマホの小さい画面と違い、中にいる拠点の固定札とワールドの名札は今のまま（固定札は詳細を出す画面と同じに置く）。
-- タッチで遊んでいるかと違い、ゲームパッドに切り替えても変わらない
local tablet = false

function Ui.isTablet(): boolean
	return tablet
end

-- TouchControlsController だけが呼ぶ。変わったら、スマホの小さい画面と同じく各画面の配置を決め直させる
local tabletChanged = Instance.new("BindableEvent")
function Ui.setTablet(active: boolean)
	if active ~= tablet then
		tablet = active
		tabletChanged:Fire(active)
	end
end

-- 左下の HUD が上へ伸びている高さ（縮める前のピクセル）。再出撃の保護の表示を出している間だけ 0 より大きい（HUDController が決める）。
-- 左下の HUD の上に置く部品（足元の会話の帯の置き場所の判断）は、この高さを避ける（保護の表示に重ねない。戦闘中の台詞は
-- 2026-11-10 から画面の上部の会話の枠に出すので、この高さを読まない）
local hudLift = 0
local hudLiftChanged = Instance.new("BindableEvent")

function Ui.hudLift(): number
	return hudLift
end

-- HUDController だけが呼ぶ
function Ui.setHudLift(lift: number)
	if lift ~= hudLift then
		hudLift = lift
		hudLiftChanged:Fire(lift)
	end
end

-- 左下の HUD が上へ伸びている高さが変わったときに呼ぶ
function Ui.onHudLiftChanged(callback: (number) -> ()): RBXScriptConnection
	return hudLiftChanged.Event:Connect(callback)
end

-- 上部の戦況の帯のすぐ下に出している今の目標の 1 行（MokuhyoGyoController）の高さ（帯との間を含む実際のピクセル）。出して
-- いなければ 0。戦況の帯のすぐ下に置く部品（上部の会話の枠）は、この高さだけ下げる。
-- 範囲（文字のある幅だけ。実際のピクセル）は、タッチの配置で会話の枠を出していない間、会話の枠の代わりに知らせる
-- （KaiwaMado。同じ場所に出る知らせの並びと固定札が、行に重ならないよう下へ寄る）
local mokuhyoGyo = 0
local mokuhyoGyoRect: TouchLayout.Rect? = nil
local mokuhyoGyoChanged = Instance.new("BindableEvent")

function Ui.mokuhyoGyo(): number
	return mokuhyoGyo
end

function Ui.mokuhyoGyoRect(): TouchLayout.Rect?
	return mokuhyoGyoRect
end

-- MokuhyoGyoController だけが呼ぶ
function Ui.setMokuhyoGyo(takasa: number, rect: TouchLayout.Rect?)
	local mae = mokuhyoGyoRect
	local onaji = (mae == nil and rect == nil)
		or (
			mae ~= nil
			and rect ~= nil
			and mae.x == rect.x
			and mae.y == rect.y
			and mae.width == rect.width
			and mae.height == rect.height
		)
	if takasa ~= mokuhyoGyo or not onaji then
		mokuhyoGyo = takasa
		mokuhyoGyoRect = rect
		mokuhyoGyoChanged:Fire()
	end
end

-- 今の目標の 1 行の高さが変わったときに呼ぶ
function Ui.onMokuhyoGyoChanged(callback: () -> ()): RBXScriptConnection
	return mokuhyoGyoChanged.Event:Connect(callback)
end

-- 知らせの並び（HikeiNoticeController の List）を、右上でなく自キャラの足元の会話の帯の場所に下から積む（#182 の PM判断
-- 2026-11-28。本人「軍団の撃破や指令表示が右上にあり、目に入ってこない」。2026-11-29 からは「帯は 1 本・1 つずつ」で、台詞の
-- 帯を出している間は知らせを待たせる。ObiKanri）。PC もタッチの配置も同じ（#182 の PM判断 2026-11-29 17:15。本人「スマホと
-- タブレット表示時、会話と情報が右上とかにでたりしてる。下の真ん中中央に統一したい」「パソコンと同じ配置でいいからね」）。
-- 下端は KaiwaMado が決める（帯を出していなければ帯の下端、出している間は帯の上。帯にできない狭い画面は nil で、今までの
-- 右上）。KaiwaMado が provider を置き、帯を出した・隠したときに fireObiShiraseChanged で知らせる
local obiShiraseProvider: (() -> (number?, number?))? = nil
local obiShiraseChanged = Instance.new("BindableEvent")

function Ui.setObiShiraseProvider(provider: () -> (number?, number?))
	obiShiraseProvider = provider
	obiShiraseChanged:Fire()
end

function Ui.fireObiShiraseChanged()
	obiShiraseChanged:Fire()
end

-- 足元に積むときの並びの下端（安全な範囲の実際のピクセル）。帯にできない狭い画面は nil
function Ui.obiShiraseShita(): number?
	if not obiShiraseProvider then
		return nil
	end
	local shita = obiShiraseProvider()
	return shita
end

-- 足元に積むときの並びの横の中央（安全な範囲の実際のピクセル）。左下の立ち絵の右の細い帯（#515）の中央。nil なら画面の中央
function Ui.obiShiraseChuo(): number?
	if not obiShiraseProvider then
		return nil
	end
	local _, chuo = obiShiraseProvider()
	return chuo
end

-- 知らせの並び（HikeiNoticeController）が読むタッチの配置。足元に積む間は、タッチの配置を出していても出していない配置を返す
-- （並びの倍率・幅・件数・置き場所の決め方を PC と同じにする。操作ボタンをよけて上へ移す・絞る・保持する決まりは使わない。
-- 帯が操作ボタンやサムスティックに重なっても、位置と大きさを変えない）。帯にできない狭い画面は今のタッチの配置のまま
local TOUCH_NASHI: TouchLayout = { active = false, botan = false, scale = 1, placement = nil }
function Ui.shiraseTouchLayout(): TouchLayout
	return if touchLayout.active and Ui.obiShiraseShita() then TOUCH_NASHI else touchLayout
end

-- 並び list の積み方を今の置き場所に合わせ（足元は下から・中央、ほかは今までどおり上から・左）、足元に積むなら下端を返す
function Ui.obiShiraseAwaseru(list: Frame): number?
	local shita = Ui.obiShiraseShita()
	local narabi = list:FindFirstChildOfClass("UIListLayout")
	if narabi then
		narabi.VerticalAlignment = if shita then Enum.VerticalAlignment.Bottom else Enum.VerticalAlignment.Top
		narabi.HorizontalAlignment = if shita then Enum.HorizontalAlignment.Center else Enum.HorizontalAlignment.Left
	end
	return shita
end

-- 出しておける件数 max を、足元に積む間は jogen（Config の KaiwaObi 節の ShiraseMax）までにする
function Ui.obiShiraseMax(max: number, jogen: number): number
	return if Ui.obiShiraseShita() then math.min(max, jogen) else max
end

-- 足元に積む並びを置き直すとき（帯を出した・隠した、窓の大きさ・トップバー・左下の HUD の上の表示の高さが変わった）に呼ぶ
function Ui.onObiShiraseChanged(callback: () -> ())
	obiShiraseChanged.Event:Connect(callback)
	Ui.onSafeAreaChanged(callback)
	Ui.onTopbarChanged(callback)
	hudLiftChanged.Event:Connect(function()
		callback()
	end)
end

-- 画面の上部に出している会話の枠（戦闘中の台詞と勝利の会話。KaiwaMado）の範囲（安全な範囲の座標の実際のピクセル）。出して
-- いなければ nil。同じ場所に出る秘計の知らせの並びと拠点の固定札は、枠を出している間だけこの下へ寄せる
-- （ReplicatedStorage.Shared.KaiwaWaku の oshiOf。#125 の PM判断 2026-11-10 18:03）
local kaiwaWaku: TouchLayout.Rect? = nil
local kaiwaWakuChanged = Instance.new("BindableEvent")

function Ui.kaiwaWaku(): TouchLayout.Rect?
	return kaiwaWaku
end

-- 知らせの並び（HikeiNoticeController）が寄る上部の会話の枠。タッチの配置で足元に積む間は nil（PC と同じ。その間の
-- Ui.kaiwaWaku は戦況の帯の下の今の目標の 1 行の範囲で、足元の並びはよけない。上部の固定札は今までどおり Ui.kaiwaWaku でよける）
function Ui.shiraseKaiwaWaku(): TouchLayout.Rect?
	return if touchLayout.active and Ui.obiShiraseShita() then nil else kaiwaWaku
end

-- KaiwaMado だけが呼ぶ
function Ui.setKaiwaWaku(rect: TouchLayout.Rect?)
	local mae = kaiwaWaku
	if
		mae == rect
		or (
			mae
			and rect
			and mae.x == rect.x
			and mae.y == rect.y
			and mae.width == rect.width
			and mae.height == rect.height
		)
	then
		return
	end
	kaiwaWaku = rect
	kaiwaWakuChanged:Fire()
end

-- 会話の枠を出した・消した・大きさが変わったときに呼ぶ
function Ui.onKaiwaWakuChanged(callback: () -> ()): RBXScriptConnection
	return kaiwaWakuChanged.Event:Connect(callback)
end

-- 安全な範囲（Roblox のトップバーと、端末のノッチやホームバーを除いた範囲）。IgnoreGuiInset でない ScreenGui の中身が
-- 置かれる範囲で、小さい画面か（ReplicatedStorage.Shared.SmallScreen）はこの大きさで決める。
-- 窓口の SetScreenSize が Player の Attribute（SmallScreen.SIZE_ATTRIBUTE）に仮の大きさを書いたら、その大きさを使う
-- （Studio でスマホの配置を確かめる用。小さい画面の配置は、安全な範囲の左上からその大きさの中に並ぶ）
local safeAreaProbe: ScreenGui? = nil
local safeAreaChanged = Instance.new("BindableEvent")

-- タッチで操作しているかが変わったときも、指で押す前提の置き方（スキップのボタン・選択画面の押せる大きさの下限）を決め直す
touchInputChanged.Event:Connect(function()
	safeAreaChanged:Fire()
end)
-- スマホの小さい画面かが変わったときも、詳細の2段とそれを避ける部品を置き直す
sumahoChanged.Event:Connect(function()
	safeAreaChanged:Fire()
end)
-- タブレットかが変わったときも、詳細の2段を置き直す
tabletChanged.Event:Connect(function()
	safeAreaChanged:Fire()
end)

-- 安全な範囲の大きさを測る、中身の無い ScreenGui。初めて使うときに作る
local function getSafeAreaProbe(): ScreenGui
	local probe = safeAreaProbe
	if probe then
		return probe
	end
	local created = Ui.screenGui("SafeArea", 0)
	created:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		safeAreaChanged:Fire()
	end)
	Players.LocalPlayer:GetAttributeChangedSignal(SmallScreen.SIZE_ATTRIBUTE):Connect(function()
		safeAreaChanged:Fire()
	end)
	safeAreaProbe = created
	return created
end

-- 安全な範囲の大きさ（窓口の SetScreenSize で決めた仮の大きさがあれば、その大きさ）
function Ui.safeAreaSize(): Vector2
	local override = Players.LocalPlayer:GetAttribute(SmallScreen.SIZE_ATTRIBUTE)
	if typeof(override) == "Vector2" then
		return override
	end
	return getSafeAreaProbe().AbsoluteSize
end

-- 安全な範囲の実際の大きさ（窓口の SetScreenSize の仮の大きさを使わない）。タッチの配置でない画面（PC）の部品は、
-- 仮の大きさでなく実際の画面に並ぶので、PC の配置で部品が重なるかはこの大きさで決める
function Ui.realSafeAreaSize(): Vector2
	return getSafeAreaProbe().AbsoluteSize
end

-- 画面の幅のうち、安全な範囲に入らない左右の幅の合計（ノッチのある端末の横画面で 0 より大きい。Ui.touchTopbar に渡す）。
-- ScreenGui の AbsolutePosition は安全な範囲の左上が 0 なので、左だけのずれは読めない（2026-11-18 の Studio）。左右の合計を
-- 左のずれとして使う（実際の左のずれ以上なので、狭く見積もる側）
function Ui.safeAreaYohakuX(): number
	local camera = workspace.CurrentCamera
	if not camera then
		return 0
	end
	return math.max(camera.ViewportSize.X - getSafeAreaProbe().AbsoluteSize.X, 0)
end

-- 画面が小さいか（端末と入力の 4 つの問いの 1 つ。一覧は ReplicatedStorage.Shared.Tanmatsu の頭）。詰めて並べる配置
-- （スマホ横画面の配置）にするかを、安全な範囲の大きさだけで決める（#222 の PM判断 2026-12-02。入力の種類と端末の種類は
-- 見ないので、ゲームパッドをつないだスマホも、幅 1000・高さ 480 に満たない PC の窓も、詰めて並べる）
function Ui.isSmallScreen(): boolean
	local size = Ui.safeAreaSize()
	return Tanmatsu.chiisaiOf(size.X, size.Y)
end

-- 安全な範囲の大きさ・タッチで操作しているか・スマホの小さい画面か・タブレットかが変わったとき（窓口で仮の大きさを
-- 決めたときも）に呼ぶ
function Ui.onSafeAreaChanged(callback: () -> ()): RBXScriptConnection
	getSafeAreaProbe()
	return safeAreaChanged.Event:Connect(callback)
end

-- 幕で画面全体を覆う画面（タイトル画面・特技ツリーの窓・リザルト）の、中身を置く範囲を切り替える。
-- safe なら、中身を安全な範囲に置き（小さい画面。トップバーとノッチに掛けない）、幕は画面の外まで広げて全体を覆う。
-- safe でなければ、今までどおり画面全体（IgnoreGuiInset）に置き、幕も画面全体にする
local BACKDROP_BLEED = 200
function Ui.useSafeArea(screen: ScreenGui, backdrop: GuiObject, safe: boolean)
	screen.IgnoreGuiInset = not safe
	-- 安全な範囲の外へ広げた幕を、ノッチの側で切らない
	screen.ClipToDeviceSafeArea = not safe
	backdrop.Position = if safe then UDim2.fromOffset(-BACKDROP_BLEED, -BACKDROP_BLEED) else UDim2.new()
	backdrop.Size = if safe then UDim2.new(1, BACKDROP_BLEED * 2, 1, BACKDROP_BLEED * 2) else UDim2.fromScale(1, 1)
end

-- object（AutomaticSize の Y で高さが文の長さで決まる部品）を、limit が返す高さに収まるよう UIScale（FitScale）で縮める。
-- limit は収める高さと縮めてよい倍率の下限（SmallScreen.minScale）を返す。高さが nil なら縮めない。
-- 部品の大きさが変わるたびに決め直す。返り値は、limit の値が変わったとき（配置を変えたとき）に呼ぶ決め直しの関数
function Ui.fitHeight(object: GuiObject, limit: () -> (number?, number)): () -> ()
	local scaler = Ui.create("UIScale", { Name = "FitScale", Parent = object }) :: UIScale
	local function refresh()
		local maxHeight, minScale = limit()
		local scale = 1
		if maxHeight then
			-- AbsoluteSize は縮めた後の大きさなので、今の倍率で割って縮める前の高さにする
			scale = SmallScreen.fitScale(object.AbsoluteSize.Y / scaler.Scale, maxHeight, minScale)
		end
		-- 測り直した高さの端数で倍率が行き来しないよう、小さな違いでは変えない
		if math.abs(scaler.Scale - scale) > 1e-3 then
			scaler.Scale = scale
		end
	end
	object:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh)
	refresh()
	return refresh
end

-- 文字 label の文が幅 haba の欄に 1 行で収まらない時だけ、字を縮める（#424。決め方は ReplicatedStorage.Shared.MojiOsame の
-- sizeOf。言語で長さの変わる文の欄に通す。言語では分けず、今出している文の幅だけを測る）。
-- - 今の大きさ saidai で収まる文は saidai のまま（見た目を変えない）。収まらなければ 1 ずつ下げ、下限 kagen でも収まらなければ
--   kagen のままにする
-- - haba と saidai・kagen は label と同じ座標の値（UIScale で縮める前のピクセル。TextService の幅も縮める前の値）
-- - 測る文は label.Text。RichText の欄は、タグを除いた文を bun で渡す
-- label の TextSize を書き、決めた大きさと、収まったかを返す。文か欄が変わるたびに呼ぶ（TextScaled のように自動では追わない）
function Ui.osameru(label: TextLabel, haba: number, saidai: number, kagen: number, bun: string?): (number, boolean)
	local font = label.Font
	local size, fits = MojiOsame.sizeOf(function(text: string, moji: number): number
		return TextService:GetTextSize(text, moji, font, Vector2.new(8192, 8192)).X + OSAME_YOYUU
	end, bun or label.Text, haba, saidai, kagen)
	label.TextSize = size
	return size, fits
end

-- TouchLayout の既定のトップバーを実際の値にする（値を渡さない置き場所の判断も同じトップバーで決める。#182）
TouchLayout.setTopbar(Ui.topbar())
Ui.onTopbarChanged(function()
	TouchLayout.setTopbar(Ui.topbar())
end)

return Ui
