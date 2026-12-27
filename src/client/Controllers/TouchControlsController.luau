--!strict
-- スマホ横画面の戦闘の操作ボタン（タッチの操作）。画面の右下に通常攻撃・チャージ攻撃・ガード・奥義のボタンを、
-- 左上（撃破数の下）に持ち込んだ秘計の枚のボタンを出し、押した入力を InputController の行動の入口へ渡す
-- （サーバーへは Remotes.Action だけを送り、行動を出せるかはサーバーが決める）。
-- 移動は Roblox 標準のサムスティック、ジャンプは標準のジャンプボタンを使い、ここでは作らない（タブレットの戦闘の間は、標準の
-- ボタンの位置と大きさを操作ボタンのまとまりに合わせて替える。HyojunJump）。
-- 出すかの判断は ReplicatedStorage.Shared.TouchControls、配置は ReplicatedStorage.Shared.TouchLayout、
-- 大きさは Config.luau の TouchControls 節にある。
--
-- - 出すのは、タッチで遊んでいる人のうち戦闘のフェーズの出撃メンバーだけ（画面上部の戦況と同じ条件）。
--   キーボードとマウスやゲームパッドに切り替えたら消す。Player の Attribute の TouchControls（窓口の SetTouchControls）で強制できる
-- - 出している間は Ui.setTouchLayout でタッチの配置にする（戦闘の画面を画面の大きさに合わせて縮め、
--   HUD の秘計の枚を隠し、撃破数を左上へ移す。台詞と秘計の知らせは配置の位置と倍率に置く）
-- - 操作ボタンを出していなくても、画面が小さい人（Ui.isSmallScreen）の戦闘の画面はタッチの配置にする（#222 の PM判断 2026-12-03。
--   条件は Tanmatsu.hudTouchHaichiOf。ゲームパッドをつないだスマホで、PC の配置のまま体力の枠・秘計の枠・ミニマップが重なった）。
--   操作ボタンを出す条件は変えない（タッチで操作している人だけ）ので、この間は操作ボタンの跡を空けたタッチの配置になり、
--   秘計の枚は HUD がキーの札つきで左上の同じ場所に出す（HUDController。Ui.touchLayout の botan が false）。確認用に、
--   PlayerGui.TouchControls の Attribute の HudTouch（タッチの配置にしているか）に書く
-- - 端末と入力の 4 つの問い（#222 の PM判断 2026-12-02。一覧は ReplicatedStorage.Shared.Tanmatsu の頭）のうち、端末の様子で決まる
--   2 つをここで決めて Ui に知らせる。タッチで操作しているか（フェーズを問わない。Tanmatsu.touchSosaOf）は Ui.setTouchInput
--   （イベントシーンのスキップのボタンの置き方など、戦闘の外の画面が使う）、重い端末か（Tanmatsu.omoiOf。サーバーへ知らせる
--   端末の種類と同じ答え）は Ui.setOmoiTanmatsu（兵站切断の光の上限と花吹雪の花びらの枚数が使う）。確認用に、
--   PlayerGui.TouchControls の Attribute の Omoi に書く
-- - スマホの小さい画面か（SmallScreen.isSumaho。タッチの端末（TouchControls.isTouchDevice）で、安全な範囲の短い辺が 480 未満）を
--   Ui.setSumaho で知らせ、タッチの配置にも渡す（#119 の PM判断 2026-10-24 13:41・15:45。ミニマップの下の詳細の2段を出さず、
--   中にいる拠点の固定札を省スペース版にする画面。操作ボタンを出していないときも決める。窓口の SetSumaho（Player の
--   Attribute の Sumaho）で決められる）
-- - タブレットか（SmallScreen.isTablet。タッチの端末で、スマホの小さい画面でない画面）も同じく決め、Ui.setTablet で知らせ、
--   タッチの配置にも渡す（#119 の PM判断 2026-10-31。ミニマップの下の詳細の2段を出さず、左上の秘計の枚を、名前と「済」を残して
--   余白と幅を詰めた小さい枚にする。大きさは Config.luau の TouchControls 節の TabletHikeiWidth x TabletHikeiHeight で、
--   中の並びは HikeiMai.touchNakamiOf。押せる範囲は見える枚と同じで、透明な広い範囲を残さない。固定札とワールドの名札は
--   スマホ扱いにしない。窓口の SetTablet（Player の Attribute の Tablet）で決められる）。タブレットの判断のタッチの端末は、
--   キーボードを後からつないだタブレットと、初めからキーボードのある画面の物理的な大きさが Small のタッチの端末も含める
--   （TouchControls.isTabletDevice。#119 の PM判断 2026-10-31 17:45。窓口の SetDeviceGiji で模擬できる）。確認用に、
--   PlayerGui.TouchControls の Attribute の Sumaho・Tablet・TabletKonkyo（根拠。TouchControls.tabletKonkyoOf）・DisplaySize・
--   HikeiChiisai に書く
-- - タブレットでは、右下の操作ボタンをジャンプごと詰める（#144 の PM判断 2026-11-01 17:00。TouchLayout の tabletBotan）。
--   ボタンの中の大きさは Config.luau の TouchControls 節の AttackSize などのままにして UIScale で実際の大きさへ縮め、文字と本数の
--   札の釣り合いをスマホと同じにする。見える丸と押せる範囲は同じ
-- - ボタンは押した瞬間に送る。通常攻撃とガードは、押した指を離すまで続く（指がボタンの外へずれても続ける）。
--   キーやゲームパッドと一緒に押していれば、指を離してもキーの分で続く（InputController が入力ごとに覚える）。
--   ボタンを隠したとき・窓の焦点が外れたとき（アプリを裏へ回した）・Roblox のメニューを開いたときは、押している指は
--   離したことにする（離した知らせが来ないまま押したことになって残り、ボタンを押し直しても送らなくならないように。
--   #56 の PM判断 2026-10-27 13:51 の3）。押したまま戻っても、押し直すまで始めない
-- - 奥義のボタンだけは、タップかカメラの操作かを見分ける（#144 の PM判断 2026-11-01 17:00。決まりは ReplicatedStorage.Shared.OugiTap）。
--   ほかで始めた指がボタンの上へ動いてきても押したことにせず、タブレットではボタンの上で始めた指を離した瞬間に、ほとんど動かず
--   短かったときだけ送る（押した見た目は押した瞬間に出し、動きすぎたら消す）。スマホなどは押した瞬間に送るまま。確認用に、ボタンの
--   Attribute の SaigoHantei（Tap・Yokogiri・Drag・Nagaoshi・Torikeshi）と OkuttaKaisu に書く。模擬のクリックでは指を
--   動かせないので、Studio では PlayerGui.TouchControls.OugiGiji（BindableEvent）を Fire(状態, 指の番号, x, y) で呼ぶと同じ処理を
--   通る（状態は Begin・Change・End・Cancel。覚えていない指の Change は横切り）
-- - ガード中にサムスティックを倒すと緊急回避になる（InputController が Humanoid.MoveDirection から判定する。PC と同じ処理）
-- - 奥義のボタンにストックの本数を出し、0 本なら暗くする。本数の札は、本数があれば HUD のストックの丸と同じ金、0 本なら
--   弱い金属の色にし、体力が危ないときの赤と分ける（#182・#178 の PM判断 10/21 09:50。判断は ReplicatedStorage.Shared.OugiHyoji、
--   色は HudIsho.jotaiIroOf）。秘計の枚は HUD と同じく名前を出し、使用済みの枚は暗くして、PC の枚のキーの札と同じ短い「済」の
--   印を名前の下に弱い金属の色の札で出す（#182 の PM判断 10/22 朝。大きさと位置は ReplicatedStorage.Shared.HikeiMai の
--   touchSumiOf で、縮めた画面でも読める下限の大きさにする）。持ち込みの無い枚は出さない。暗いボタンも押せば送る
--   （使えるかはサーバーが決める）
-- - 自分の秘計を使ったとき（使用済みが新しく増えた枚。初めて読んだ値と減ったときは出さない。DaiEnshutsu.shinkiShiyoOf）は、
--   PC の枚（HUDController）と同じく、「済」の札を判子のように HikeiMai.SUMI_POP 倍から SUMI_POP_TIME 秒で戻し（枚からはみ出す
--   倍率は下げる。HikeiMai.sumiPopOf。危機の間も出す）、大演出を出せるとき（DaiEnshutsuKanri。危機の間は出さない）は枚を金に
--   光らせて HIKARI_TIME 秒で引き（#182 の PM判断 10/22 09:45 の原案比較の続き）、PC と同じ墨帯のカットイン（SumiobiHyoji。
--   #182 の PM判断 2026-10-22 15:37・15:47）を、操作ボタンと秘計の枚に掛からない画面の上寄り（たいてい左上の枚の下）に、
--   画面に合わせて縮めて出す。帯を置けない画面では光だけにする。枚の大きさ・位置・押せる範囲は変えない。
--   演出の軽減の間は広げず、光らせず、帯も出さない。確認用に、PlayerGui.TouchControls の Attribute に光らせた回数（HikariKaisu）・
--   最後の出し方（SaigoHikariKatachi。Midashi か Hashi）・最後の判子の倍率（SaigoSumiPop。広げなければ 1）を書く
-- - ボタンと秘計の枚は、HUD の共通の意匠（#182 の PM判断 10/21 09:50。HUD の監査の 14）の暗い地（墨）と薄い金属の縁にし、
--   PC の秘計の枚と同じ地と縁の透明度・角の丸み・使用済みの斜めの線にする（HudIsho.Mai）。押している間は地を濃くして
--   縁を金で太くし、使えない見た目（ストックの無い奥義・使用済みの秘計）では地を薄くして文字と縁を弱い金属の色にする
--   （縁を薄くするのは秘計の枚だけ。ストックの無い奥義のボタンは場所が分かるよう縁の濃さを残す）
-- - 画面は横向きに固定する（PlayerGui.ScreenOrientation）
-- - テストプレイでの確認用に、ボタンは PlayerGui.TouchControls の Attack・ChargeKogeki・Guard・Ougi・Hikei1〜3（TextButton）で、
--   位置と大きさは AbsolutePosition・AbsoluteSize で、押している指の数はボタンの Attribute の Yubi で読める

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local BattleStatus = require(ReplicatedStorage.Shared.BattleStatus)
local Config = require(ReplicatedStorage.Shared.Config)
local DaiEnshutsu = require(ReplicatedStorage.Shared.DaiEnshutsu)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local HikeiMai = require(ReplicatedStorage.Shared.HikeiMai)
local OugiHyoji = require(ReplicatedStorage.Shared.OugiHyoji)
local OugiTap = require(ReplicatedStorage.Shared.OugiTap)
local SmallScreen = require(ReplicatedStorage.Shared.SmallScreen)
local Tanmatsu = require(ReplicatedStorage.Shared.Tanmatsu)
local TouchControls = require(ReplicatedStorage.Shared.TouchControls)
local TouchLayout = require(ReplicatedStorage.Shared.TouchLayout)
local DaiEnshutsuKanri = require(script.Parent.Parent.DaiEnshutsuKanri)
local GekihaHyoji = require(script.Parent.Parent.GekihaHyoji)
local HudIsho = require(script.Parent.Parent.HudIsho)
local HudKankaku = require(ReplicatedStorage.Shared.HudKankaku)
local HyojunJump = require(script.Parent.Parent.HyojunJump)
local OugiAizu = require(script.Parent.Parent.OugiAizu)
local PartyClient = require(script.Parent.Parent.PartyClient)
local SumiobiHyoji = require(script.Parent.Parent.SumiobiHyoji)
local Ui = require(script.Parent.Parent.Ui)
local MisebaMa = require(script.Parent.Parent.MisebaMa)
local EventSceneController = require(script.Parent.EventSceneController)
local InputController = require(script.Parent.InputController)

local TouchControlsController = {}

local player = Players.LocalPlayer

-- InputController に渡す、押している入力の元
local SOURCE: InputController.Source = "Touch"
-- 地の透明度。押していないとき、押している間、使えない見た目のとき（奥義のストックが無い・秘計を使った）。
-- 押していないときと使えないときは、PC の秘計の枚と同じ（HudIsho.Mai）
local IDLE_TRANSPARENCY = HudIsho.Mai.Chi
local PRESSED_TRANSPARENCY = 0.05
local DIM_TRANSPARENCY = HudIsho.Mai.ChiTsukaenai
-- 縁の太さ。押していないときと押している間
local IDLE_STROKE = 2
local PRESSED_STROKE = 4
-- 奥義のストックの本数の札の一辺と縁の太さ（設計の大きさのピクセル）
local STOCK_BADGE = 34
local STOCK_BADGE_STROKE = 1.5

-- ボタン1つ
type View = {
	button: TextButton,
	scaler: UIScale,
	stroke: UIStroke,
	-- 押している指（マウスの左ボタンも含む。奥義のボタンの模擬の指は InputObject でない）
	touches: { [any]: boolean },
	-- 使えない見た目にするか
	dimmed: boolean,
	-- 丸い操作ボタンか（秘計の枚でないか）
	round: boolean,
	-- 離したときに呼ぶ（押している間続く操作だけ）
	onRelease: (() -> ())?,
	-- 押している間の2本目の指でも onPress を呼ぶか（攻撃のボタンだけ。重ねて押した通常攻撃を別の押しにする。#88）
	kasane: boolean?,
}

-- 秘計の枚1つ
type HikeiCard = {
	view: View,
	name: TextLabel,
	-- 名前の欄の幅と、文字の大きさ・収まらない時に縮める下限（applyLayout が枚の形で決める。まだなら幅 0。#424）
	nameHaba: number,
	nameSize: number,
	nameKagen: number,
	used: TextLabel,
	-- 「済」の判子を広げる倍率と、今の配置で広げてよい一番大きい倍率（HikeiMai.sumiPopOf）
	usedPop: UIScale,
	sumiPop: number,
	-- 使用済みの印。枚を斜めに切る線
	sen: Frame,
	-- 自分の秘計を使ったときに枚を金に光らせる地と、その Tween、出し直したら古い処理を捨てる番号
	hikari: Frame,
	tweens: { Tween },
	token: number,
}

local screen: ScreenGui
local views: { View } = {}
local attack: View
local chargeKogeki: View
local guard: View
local ougi: View
local ougiStock: TextLabel
local ougiStockFuchi: UIStroke
-- 奥義のボタンを押している指の判定と、今の決まり（タブレットは離した瞬間）、送った回数（確認用の Attribute）
local ougiTap = OugiTap.new()
local ougiMode: OugiTap.Mode = "Oshi"
local ougiOkutta = 0
local hikeiCards: { HikeiCard } = {}
-- 枚の名前が欄に収まらない時だけ、字を縮める（#424。共通の口 Ui.osameru。日本語の名前は欄に収まるので今までの大きさのまま、
-- 英語の「Great Fire」のような長い名前だけ縮む。下限は画面で読める大きさ。HikeiMai.touchNakamiOf の nameKagen）。
-- 欄（applyLayout）か文（refreshHikei・言語）が変わるたびに呼ぶ
local function osameruName(card: HikeiCard)
	if card.nameHaba > 0 then
		Ui.osameru(card.name, card.nameHaba, card.nameSize, card.nameKagen)
	end
end
-- 前に読んだ秘計の使用済み（自分の秘計を使った枚を見分ける。まだ読んでいなければ nil）と、光らせた回数（確認用の Attribute）
local lastUsed: { string }? = nil
local hikariKaisu = 0
-- 収まらないと警告した画面の大きさ。同じ大きさで何度も警告しない
local warnedSize: Vector2? = nil
-- この遊びの間に、キーボードの無いタッチの端末だったことがあるか（TouchControls.dattaOf）。実際の端末の記録と、窓口の
-- SetDeviceGiji の模擬の間の記録（gijiDatta）を分け、模擬をやめたときは模擬の記録だけを消す（窓口は公開サーバーでも
-- 開発者コンソールから呼べるので、実機で模擬をやめても、後からキーボードをつないだタブレットの記録を消さない）
local touchDeviceDatta = false
local gijiDatta = false

-- ボタンの見た目。押している間は地を濃くして縁を金で太くし、使えない見た目では地を薄くして、文字と縁を弱い金属の色にする。
-- 使えない見た目の縁は、秘計の枚では PC の使用済みの枚と同じに薄くし、丸い操作ボタン（ストックの無い奥義）では
-- ボタンの場所が分かるよう、押していないときと同じ濃さに残す。確認用に、押している指の数をボタンの Attribute の Yubi に書く
local function refreshLook(view: View)
	local yubi = 0
	for _ in view.touches do
		yubi += 1
	end
	view.button:SetAttribute("Yubi", yubi)
	local pressed = yubi > 0
	view.button.BackgroundTransparency = if pressed
		then PRESSED_TRANSPARENCY
		elseif view.dimmed then DIM_TRANSPARENCY
		else IDLE_TRANSPARENCY
	view.button.TextColor3 = if view.dimmed and not pressed then HudIsho.NibuKinzoku else Ui.Color.Text
	view.stroke.Color = if pressed
		then HudIsho.Color.Kin
		elseif view.dimmed then HudIsho.NibuKinzoku
		else HudIsho.Color.Kinzoku
	view.stroke.Transparency = if pressed
		then 0
		elseif view.dimmed and not view.round then HudIsho.Mai.FuchiTsukaenai
		else HudIsho.Mai.Fuchi
	view.stroke.Thickness = if pressed then PRESSED_STROKE else IDLE_STROKE
end

-- 指を離した（離したことにする）。全部の指を離したら onRelease を呼ぶ
local function release(view: View, input: InputObject)
	if not view.touches[input] then
		return
	end
	view.touches[input] = nil
	if next(view.touches) == nil and view.onRelease then
		view.onRelease()
	end
	refreshLook(view)
end

local function isEnded(input: InputObject): boolean
	return input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel
end

-- 押したら onPress を呼び、押した指を離すまで見張る。ボタンの外で離しても受け取れるよう、入力そのものの状態を見る
local function bind(view: View, onPress: () -> ())
	view.button.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.Touch and kind ~= Enum.UserInputType.MouseButton1 then
			return
		end
		if view.touches[input] then
			return
		end
		local first = next(view.touches) == nil
		view.touches[input] = true
		-- 攻撃のボタンは、押している間の2本目の指も別の押しとして知らせる（kasane。#88）
		if first or view.kasane then
			onPress()
		end
		refreshLook(view)
		-- 届くのが遅れて、もう離していることがある
		if isEnded(input) then
			release(view, input)
			return
		end
		local connection: RBXScriptConnection
		connection = input.Changed:Connect(function()
			if isEnded(input) then
				connection:Disconnect()
				release(view, input)
			end
		end)
	end)
end

-- 奥義の判定の結果を受ける。Tap なら奥義を送る。確認用に Attribute へ書く
local function ougiHantei(hantei: OugiTap.Hantei?)
	if not hantei or hantei == "Oshita" then
		return
	end
	ougi.button:SetAttribute("SaigoHantei", hantei)
	if hantei == "Tap" then
		ougiOkutta += 1
		ougi.button:SetAttribute("OkuttaKaisu", ougiOkutta)
		InputController.ougi()
	end
end

-- 奥義のボタンの押した見た目を、判定が覚えている指にそろえる
local function ougiLook(yubi: any)
	ougi.touches[yubi] = if OugiTap.isOshite(ougiTap, yubi) then true else nil
	refreshLook(ougi)
end

local function ougiBegan(yubi: any, jotai: string, x: number, y: number)
	ougiHantei(OugiTap.began(ougiTap, yubi, jotai, x, y, os.clock(), ougiMode))
	ougiLook(yubi)
end

local function ougiMoved(yubi: any, x: number, y: number)
	local hantei = OugiTap.moved(ougiTap, yubi, x, y)
	if hantei then
		ougiHantei(hantei)
		ougiLook(yubi)
	end
end

local function ougiEnded(yubi: any, x: number, y: number, cancelled: boolean)
	if OugiTap.isOshite(ougiTap, yubi) then
		ougiHantei(OugiTap.ended(ougiTap, yubi, x, y, os.clock(), cancelled))
		ougiLook(yubi)
	end
end

-- 奥義のボタンの指を見張る。ボタンに届いた指の状態を判定に渡し、覚えた指の移動と離した知らせを渡す
local function bindOugi(view: View)
	view.button.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if (kind ~= Enum.UserInputType.Touch and kind ~= Enum.UserInputType.MouseButton1) or view.touches[input] then
			return
		end
		local position = input.Position
		ougiBegan(input, input.UserInputState.Name, position.X, position.Y)
		if not view.touches[input] then
			return
		end
		local connection: RBXScriptConnection
		connection = input.Changed:Connect(function()
			local now = input.Position
			if isEnded(input) then
				connection:Disconnect()
				ougiEnded(input, now.X, now.Y, input.UserInputState == Enum.UserInputState.Cancel)
			else
				ougiMoved(input, now.X, now.Y)
				if not view.touches[input] then
					connection:Disconnect()
				end
			end
		end)
	end)
end

-- ボタンを作る。round なら丸いボタン、そうでなければ角を少し丸めた四角い枚にする。地は墨、縁は薄い金属（HudIsho.fuchi）。
-- onPress を省くと、押した指の見張りを呼び出し側で付ける
local function newView(
	name: string,
	text: string,
	textSize: number,
	round: boolean,
	onPress: (() -> ())?,
	onRelease: (() -> ())?
): View
	local stroke: UIStroke = HudIsho.fuchi(IDLE_STROKE, HudIsho.Mai.Fuchi)
	local scaler: UIScale = Ui.create("UIScale", { Name = "TouchScale" })
	local button: TextButton = Ui.create("TextButton", {
		Name = name,
		AutoButtonColor = false,
		Selectable = false,
		BackgroundColor3 = HudIsho.Color.Sumi,
		BackgroundTransparency = IDLE_TRANSPARENCY,
		BorderSizePixel = 0,
		Font = Ui.Font.Heavy,
		TextSize = textSize,
		TextColor3 = Ui.Color.Text,
		TextStrokeTransparency = 0.5,
		-- 文字の表のキー（秘計の枚は空で作り、後から名前を書く）
		MojiKey = if text ~= "" then text else nil,
		Text = if text == "" then "" else nil,
		Parent = screen,
	}, {
		Ui.create("UICorner", { CornerRadius = if round then UDim.new(0.5, 0) else UDim.new(0, HudIsho.Mai.Kado) }),
		stroke,
		scaler,
	})
	local view: View = {
		button = button,
		scaler = scaler,
		stroke = stroke,
		touches = {},
		dimmed = false,
		round = round,
		onRelease = onRelease,
	}
	if onPress then
		bind(view, onPress)
	end
	table.insert(views, view)
	return view
end

local function buildGui()
	screen = Ui.screenGui("TouchControls", Ui.Layer.TouchControls)
	screen.Enabled = false

	attack = newView("Attack", "TouchControls.Attack", Ui.TextSize.Huge, true, function()
		InputController.pressAttack(SOURCE)
	end, function()
		InputController.releaseAttack(SOURCE)
	end)
	attack.kasane = true
	chargeKogeki =
		newView("ChargeKogeki", "TouchControls.ChargeKogeki", Ui.TextSize.Large, true, InputController.chargeKogeki)
	guard = newView("Guard", "TouchControls.Guard", Ui.TextSize.Large, true, function()
		InputController.pressGuard(SOURCE)
	end, function()
		InputController.releaseGuard(SOURCE)
	end)
	ougi = newView("Ougi", "TouchControls.Ougi", Ui.TextSize.Large, true)
	bindOugi(ougi)
	-- 確認用の指の模擬（模擬のクリックでは指を動かせない）。本物の指と同じ判定を通る
	local giji: BindableEvent = Ui.create("BindableEvent", { Name = "OugiGiji", Parent = screen })
	giji.Event:Connect(function(jotai: string, yubi: any, x: number, y: number)
		local key = `Giji{yubi}`
		if OugiTap.isOshite(ougiTap, key) then
			if jotai == "End" or jotai == "Cancel" then
				ougiEnded(key, x, y, jotai == "Cancel")
			else
				ougiMoved(key, x, y)
			end
		elseif jotai ~= "End" then
			ougiBegan(key, jotai, x, y)
		end
	end)
	-- 奥義のストックの本数の札。右上の角に重ねる。塗り分けは refreshOugi（作るときは 0 本の見た目）
	local kara = HudIsho.jotaiIroOf(false)
	ougiStock = Ui.text({
		Name = "Stock",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 4, 0, -4),
		Size = UDim2.fromOffset(STOCK_BADGE, STOCK_BADGE),
		BackgroundTransparency = kara.nuriTransparency,
		BackgroundColor3 = kara.nuri,
		Font = Ui.Font.Heavy,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = kara.moji,
		Text = "0",
		Parent = ougi.button,
	})
	Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = ougiStock })
	ougiStockFuchi = Ui.create("UIStroke", {
		Name = "Fuchi",
		Color = kara.fuchi,
		Thickness = STOCK_BADGE_STROKE,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = ougiStock,
	})
	-- 1 本たまった時と満タンの合図（#634。PC のストックの丸とゲージと同じ）。上に重ねる飾りだけを動かす
	OugiAizu.touch(ougi.button, ougiStock)

	for slot = 1, Hikei.MOCHIKOMI_MAX do
		local view = newView(`Hikei{slot}`, "", Ui.TextSize.Title, false, function()
			InputController.hikei(slot)
		end)
		view.button.Visible = false
		-- 名前は PC の秘計の枚と同じ暗い縁取り。枚の内側の左右は小さい札の余白（HudKankaku.FudaYoko）。名前の欄・「済」の札・
		-- 斜めの線の位置と大きさは applyLayout が枚の形（HikeiMai.touchNakamiOf）で決める
		-- 自分の秘計を使ったときに枚を金に光らせる地（PC の枚と同じ。名前と印の下に描く。入力は受け取らない）
		local hikari = Ui.create("Frame", {
			Name = "Hikari",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = HudIsho.Color.Kin,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Active = false,
			ZIndex = 1,
			Visible = false,
			Parent = view.button,
		}, { Ui.create("UICorner", { CornerRadius = UDim.new(0, HudIsho.Mai.Kado) }) })
		local name = Ui.text({
			Name = "HikeiName",
			Position = UDim2.fromOffset(HudKankaku.FudaYoko, HikeiMai.TOUCH_NAME_Y),
			Size = UDim2.new(1, -HudKankaku.FudaYoko * 2, 0, HikeiMai.TOUCH_NAME_HEIGHT),
			Font = Ui.Font.Heavy,
			TextSize = HikeiMai.TOUCH_NAME_SIZE,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 2,
			Parent = view.button,
		})
		HudIsho.rinkaku(name, 1.5)
		-- 使用済みの「済」の札（PC の枚のキーの札と同じ短い印。赤くせず弱い金属の色）。大きさと位置は applyLayout が決め、
		-- 判子を真ん中から広げるので真ん中を要に置く
		local used = Ui.text({
			Name = "Used",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Font = Ui.Font.Heavy,
			TextColor3 = HudIsho.NibuKinzoku,
			TextXAlignment = Enum.TextXAlignment.Center,
			MojiBun = HikeiMai.sumiText,
			ZIndex = 2,
			Visible = false,
			Parent = view.button,
		})
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 3), Parent = used })
		Ui.create("UIStroke", {
			Name = "Fuchi",
			Color = HudIsho.NibuKinzoku,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = used,
		})
		local usedPop: UIScale = Ui.create("UIScale", { Name = "Pop", Parent = used })
		-- 使用済みの印。名前の真ん中を左下から右上へ斜めに切る線（PC の秘計の枚と同じ。入力は受け取らない）
		local sen = HudIsho.kirikomi({
			Name = "UsedSen",
			Position = UDim2.new(0.5, 0, 0, HikeiMai.TOUCH_NAME_Y + HikeiMai.TOUCH_NAME_HEIGHT / 2),
			Size = UDim2.new(1, -8, 0, 2),
			ZIndex = 2,
			Visible = false,
			Parent = view.button,
		}, Ui.Color.Disabled, HudIsho.Mai.SenKatamuki, "None")
		local card: HikeiCard = {
			view = view,
			name = name,
			nameHaba = 0,
			nameSize = HikeiMai.TOUCH_NAME_SIZE,
			nameKagen = HikeiMai.TOUCH_NAME_SIZE,
			used = used,
			usedPop = usedPop,
			sumiPop = 1,
			sen = sen,
			hikari = hikari,
			tweens = {},
			token = 0,
		}
		table.insert(hikeiCards, card)
		-- 名前の文が替わったら（持ち込み・言語）、欄に収まるかを決め直す
		name:GetPropertyChangedSignal("Text"):Connect(function()
			osameruName(card)
		end)
	end
end

-- UserInputService.PreferredInput の名前。使えない Roblox では nil
local function preferredInputName(): string?
	local ok, value = pcall(function(): any
		return (UserInputService :: any).PreferredInput
	end)
	if ok and typeof(value) == "EnumItem" then
		return value.Name
	end
	return nil
end

-- GuiService.ViewportDisplaySize（画面の物理的な大きさの分類）の名前。使えない Roblox では nil
local function displaySizeName(): string?
	local ok, value = pcall(function(): any
		return (GuiService :: any).ViewportDisplaySize
	end)
	if ok and typeof(value) == "EnumItem" then
		return value.Name
	end
	return nil
end

-- 端末の入力の様子。窓口の SetDeviceGiji の模擬があれば模擬で替え、この遊びの間にキーボードの無いタッチの端末だったかを
-- 覚える（後からキーボードをつないだタブレットをタブレットのままにする。#119 の PM判断 2026-10-31 17:45）
local function deviceOf(): TouchControls.Device
	local jitsu: TouchControls.Device = {
		studio = RunService:IsStudio(),
		touchEnabled = UserInputService.TouchEnabled,
		keyboardEnabled = UserInputService.KeyboardEnabled,
		preferredInput = preferredInputName(),
		lastInputKind = Ui.inputKind(),
		displaySize = displaySizeName(),
	}
	touchDeviceDatta = TouchControls.dattaOf(touchDeviceDatta, jitsu)
	jitsu.touchDeviceDatta = touchDeviceDatta
	local device = TouchControls.withGiji(jitsu, player:GetAttribute(TouchControls.GIJI_ATTRIBUTE))
	-- 模擬の間（withGiji が別の表を返した）は、模擬の間の記録で決める
	if device ~= jitsu then
		gijiDatta = TouchControls.dattaOf(gijiDatta, device)
		device.touchDeviceDatta = gijiDatta
	end
	return device
end

-- ボタンを設計の大きさの位置 rect に置く。縮めた後の位置へ移し、大きさは UIScale で縮める。タブレットの詰めたボタンは、中の
-- 大きさを moto（Config.luau の TouchControls 節の AttackSize など）のままにして、実際の大きさまで UIScale で縮める
-- （TabletAttackSize で文字が欄からはみ出さないように）
local function place(view: View, rect: TouchLayout.Rect, layout: TouchLayout.Layout, moto: number)
	local scale = layout.scale
	view.button.Position = UDim2.fromOffset(rect.x * scale, rect.y * scale)
	if layout.tabletBotan then
		view.scaler.Scale = rect.width * scale / moto
		view.button.Size = UDim2.fromOffset(moto, moto)
	else
		view.scaler.Scale = scale
		view.button.Size = UDim2.fromOffset(rect.width, rect.height)
	end
end

-- 秘計の枚を、設計の大きさの位置 rect の、実際の画面の位置に置く。枚の中の大きさ（hikeiMaiWidth x hikeiMaiHeight）を枚の倍率
-- （hikeiMaiScale）で縮める。タブレットの小さい枚は、実際の画面のピクセルの大きさを倍率 1 で出す（見える枚と押せる範囲は同じ）
local function placeHikei(view: View, rect: TouchLayout.Rect, layout: TouchLayout.Layout)
	view.scaler.Scale = layout.hikeiMaiScale
	view.button.Position = UDim2.fromOffset(rect.x * layout.scale, rect.y * layout.scale)
	view.button.Size = UDim2.fromOffset(layout.hikeiMaiWidth, layout.hikeiMaiHeight)
end

-- 画面の大きさから配置を決めてボタンを置き、配置を返す。sumaho（スマホの小さい画面）なら、配置に詳細の2段を置かない。
-- tablet（タブレット）なら、配置に詳細の2段を置かず、秘計の枚を小さい枚にする。botan は、操作ボタンを出すか
-- （出さない間は、操作ボタンが収まらない画面の警告を出さない。狭い PC の窓をキーボードで遊ぶ人に、出していないボタンの
-- 警告を出さない）
local function applyLayout(sumaho: boolean, tablet: boolean, botan: boolean): TouchLayout.Layout
	-- 窓口の SetScreenSize の仮の大きさがあれば、その大きさの倍率と配置にする（Studio で狭い画面を確かめる用。#178）。
	-- 無ければ安全な範囲の実際の大きさ（Ui.realSafeAreaSize。この画面（screen）と同じ作りの、いつも出している測る用の
	-- ScreenGui）。この画面の AbsoluteSize は、操作ボタンを出していない間は実際の大きさにならないので使わない（操作ボタンを
	-- 出さないままタッチの配置にする、ゲームパッドをつないだスマホの配置が、別の大きさで決まらないように。#222）
	local giji = player:GetAttribute(SmallScreen.SIZE_ATTRIBUTE)
	local size = if typeof(giji) == "Vector2" then giji else Ui.realSafeAreaSize()
	local layout = TouchLayout.compute(size.X, size.Y, nil, sumaho, tablet)
	ougiMode = if layout.tabletBotan then "Tap" else "Oshi"
	local p = Config.TouchControls
	place(attack, layout.attack, layout, p.AttackSize)
	place(chargeKogeki, layout.chargeKogeki, layout, p.ChargeKogekiSize)
	place(guard, layout.guard, layout, p.GuardSize)
	place(ougi, layout.ougi, layout, p.OugiSize)
	local w, h = layout.hikeiMaiWidth, layout.hikeiMaiHeight
	-- 名前の欄と「済」の札は枚の形で決める。「済」は縮めた画面でも読める大きさにして名前の下に置く（真ん中を要にする）。
	-- 判子を広げる倍率は枚に収まるまで
	local nakami = HikeiMai.touchNakamiOf(w, h, layout.hikeiMaiScale, layout.hikeiChiisai)
	local sumi = nakami.sumi
	for slot, card in hikeiCards do
		placeHikei(card.view, layout.hikei[slot], layout)
		card.name.Position = UDim2.fromOffset(nakami.name.x, nakami.name.y)
		card.name.Size = UDim2.new(1, -nakami.name.x * 2, 0, nakami.name.height)
		card.name.TextSize = nakami.nameSize
		card.nameHaba, card.nameSize, card.nameKagen = nakami.name.width, nakami.nameSize, nakami.nameKagen
		osameruName(card)
		card.sen.Position = UDim2.new(0.5, 0, 0, nakami.senY)
		card.used.TextSize = nakami.sumiSize
		card.used.Position = UDim2.fromOffset(sumi.x + sumi.width / 2, sumi.y + sumi.height / 2)
		card.used.Size = UDim2.fromOffset(sumi.width, sumi.height)
		card.sumiPop = HikeiMai.sumiPopOf(sumi, w, h)
	end
	screen:SetAttribute("HikeiChiisai", layout.hikeiChiisai)
	if botan and not layout.fits and size.X > 0 and size.Y > 0 and warnedSize ~= size then
		warnedSize = size
		warn(`TouchControlsController: タッチの操作ボタンが画面（{size.X}x{size.Y}）に収まらない`)
	end
	return layout
end

-- 標準のジャンプボタンを、タブレットの戦闘の間だけ操作ボタンのまとまりの範囲へ替え、それ以外は標準の値に戻す（スマホは触らない）。
-- 位置の Offset は標準のボタンの画面の右下からの値にする
local function applyJump(shown: boolean, layout: TouchLayout.Layout)
	if not (shown and layout.tabletBotan) then
		HyojunJump.setOkiba(nil, nil)
		return
	end
	local size = screen.AbsoluteSize
	local jump, scale = layout.jump, layout.scale
	HyojunJump.setOkiba(
		UDim2.new(1, math.round(jump.x * scale) - size.X, 1, math.round(jump.y * scale) - size.Y),
		UDim2.fromOffset(math.round(jump.width * scale), math.round(jump.height * scale))
	)
end

-- 押している指を全部離したことにする
local function releaseAll()
	OugiTap.clear(ougiTap)
	for _, view in views do
		if next(view.touches) == nil then
			continue
		end
		table.clear(view.touches)
		if view.onRelease then
			view.onRelease()
		end
		refreshLook(view)
	end
end

-- 端末の種類（タッチの端末か PC か）を、最初と替わったときにサーバーへ知らせる（Remotes.ReportCameraView の 5 つ目の値。カメラの
-- 値は送らない。#204）。サーバーは、出撃メンバーに 1 人でもタッチの端末がいる戦場の下忍の個体の上限を下げる
-- （GeninKotai.capOf）。判断は重い端末か（Tanmatsu.omoiOf。タブレットの判断の根拠 TouchControls.tabletKonkyoOf があるか。
-- タッチの配置の端末と、キーボードをつないだタブレット）で、PreferredInput と最後の入力の種類は見ない（ゲームパッドを使っても
-- 替わらない）。同じ答えを Ui.setOmoiTanmatsu にも渡し、各自の画面の間引き（兵站切断の光・花びら）と条件をそろえる（#222）
local tanmatsuOkutta: { kind: Tanmatsu.Kind? } = {}
local function hokokuTanmatsu(omoi: boolean)
	local kind = Tanmatsu.kindOf(omoi)
	if tanmatsuOkutta.kind == kind then
		return
	end
	tanmatsuOkutta.kind = kind
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ReportCameraView") :: RemoteEvent
	remote:FireServer(nil, nil, nil, nil, kind)
end

-- 出すかを決め直し、出すならボタンを置き直してタッチの配置にする。出さなくても、画面が小さい人の戦闘の画面はタッチの配置に
-- する（Tanmatsu.hudTouchHaichiOf。#222 の PM判断 2026-12-03）。タッチで遊んでいるか（フェーズを問わない）も
-- Ui.setTouchInput で知らせる（イベントシーンのスキップのボタンなど、戦闘の外の画面が使う）。
-- スマホの小さい画面か（SmallScreen.isSumaho。タッチの端末で、安全な範囲の実際の大きさの短い辺が 480 未満）も決め、配置に使い、
-- Ui.setSumaho で知らせる（#119 の PM判断 2026-10-24 13:41。ミニマップの下の詳細の2段を出さない。ゲームパッドに切り替えて
-- 操作ボタンを消しても同じ）。タブレットか（SmallScreen.isTablet）も決め、配置に使い、Ui.setTablet で知らせる（#119 の PM判断
-- 2026-10-31）。どちらもタッチの端末か（最後の入力の種類を見ない）と大きさで決めるので、マウスやゲームパッドを一度使っただけでは
-- 替わらない。タブレットは、キーボードをつないでも替わらない（TouchControls.isTabletDevice。#119 の PM判断 2026-10-31 17:45）。
-- 渡される PartyState は、続けて届いたときに最新でないことがあるので、最新の写しで決める
local function refresh()
	local state = PartyClient.get()
	local me = PartyClient.me()
	local mode = TouchControls.modeOf(player:GetAttribute(TouchControls.ATTRIBUTE))
	local device = deviceOf()
	local phase = if state then state.phase else nil
	local waiting = me == nil or me.waiting
	local playing = EventSceneController.isPlaying()
	local shown = TouchControls.isShown(mode, device, phase, waiting, playing)
	-- 戦闘の画面をタッチの配置にするか。操作ボタンを出している間と、画面が小さい人の戦闘の画面（戦況を出す条件と同じ）。
	-- 画面が小さいかは窓口の SetScreenSize の仮の大きさも読む（Ui.isSmallScreen）
	local haichi = Tanmatsu.hudTouchHaichiOf(shown, Ui.isSmallScreen(), BattleStatus.isVisible(phase, waiting, playing))
	-- 大きさは安全な範囲の実際の大きさ（Ui.realSafeAreaSize。いつも出している測る用の ScreenGui）。この画面（screen）の
	-- AbsoluteSize は、操作ボタンを 1 度も出していない間（最初からゲームパッドで遊ぶスマホ）は実際の大きさにならず、
	-- スマホの小さい画面がタブレットと判断された（2026-12-02 の Studio の端末の模擬。iphone_14 で 706x600 のまま。#222）
	local size = Ui.realSafeAreaSize()
	local touchDevice = TouchControls.isTouchDevice(mode, device)
	local tabletKonkyo = TouchControls.tabletKonkyoOf(mode, device)
	local sumaho = SmallScreen.isSumaho(size.X, size.Y, touchDevice, player:GetAttribute(SmallScreen.SUMAHO_ATTRIBUTE))
	local tablet = SmallScreen.isTablet(
		size.X,
		size.Y,
		tabletKonkyo ~= nil,
		player:GetAttribute(SmallScreen.TABLET_ATTRIBUTE),
		sumaho
	)
	screen:SetAttribute("Sumaho", sumaho)
	screen:SetAttribute("Tablet", tablet)
	screen:SetAttribute("TabletKonkyo", tabletKonkyo)
	-- 重い端末か（サーバーへ知らせる種類と、各自の画面の間引きを同じ答えで決める。#222 の PM判断 2026-12-02）
	local omoi = Tanmatsu.omoiOf(mode, device)
	screen:SetAttribute("Omoi", omoi)
	Ui.setOmoiTanmatsu(omoi)
	hokokuTanmatsu(omoi)
	screen:SetAttribute("DisplaySize", device.displaySize)
	screen:SetAttribute("HudTouch", haichi)
	local layout = applyLayout(sumaho, tablet, shown)
	-- 見せ場の間（MisebaMa。#674）は、配置を変えずにボタンだけを隠す（戦闘の画面の配置を数秒で行き来させない）
	local dasu = shown and not MisebaMa.isChu()
	if not dasu then
		releaseAll()
	end
	screen.Enabled = dasu
	applyJump(shown, layout)
	Ui.setTouchInput(Tanmatsu.touchSosaOf(mode, device))
	Ui.setTouchLayout(haichi, layout, shown)
	Ui.setSumaho(sumaho)
	Ui.setTablet(tablet)
end

-- 奥義のボタンにストックの本数を出し、0 本なら暗くする。本数の札は、本数があれば金、0 本なら弱い金属の色にする
local function refreshOugi()
	local hyoji = OugiHyoji.of(player:GetAttribute("OugiStock"), player:GetAttribute("OugiGauge"))
	local iro = HudIsho.jotaiIroOf(hyoji.fuda == "Tsukaeru")
	ougiStock.Text = tostring(hyoji.stock)
	ougiStock.BackgroundColor3 = iro.nuri
	ougiStock.BackgroundTransparency = iro.nuriTransparency
	ougiStock.TextColor3 = iro.moji
	ougiStockFuchi.Color = iro.fuchi
	ougi.dimmed = hyoji.stock <= 0
	refreshLook(ougi)
end

-- 枚の金の光を止めて隠す
local function stopHikari(card: HikeiCard)
	for _, tween in card.tweens do
		tween:Cancel()
	end
	table.clear(card.tweens)
	card.token += 1
	card.hikari.Visible = false
end

-- 自分の秘計を使った枚を金に光らせて HikeiMai.HIKARI_TIME 秒で引く（PC の枚と同じ光り方）
local function playHikari(card: HikeiCard)
	stopHikari(card)
	local token = card.token
	card.hikari.BackgroundTransparency = HikeiMai.HIKARI_TSUYOSA
	card.hikari.Visible = true
	local tween = TweenService:Create(
		card.hikari,
		TweenInfo.new(HikeiMai.HIKARI_TIME, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
		{ BackgroundTransparency = 1 }
	)
	table.insert(card.tweens, tween)
	tween:Play()
	task.delay(HikeiMai.HIKARI_TIME, function()
		if token == card.token then
			card.hikari.Visible = false
		end
	end)
end

-- 自分の秘計 id を使った枚の「済」の判子と金の光と墨帯（戦闘の出撃メンバーで操作ボタンを出している間だけ。演出の軽減の間は
-- 出さない）。判子は危機の間も出し、光と帯は大演出を出せるとき（DaiEnshutsuKanri）だけ出して、帯を出している間（置けなければ
-- 光らせている間）を自分の秘計の大演出にする
local function playShiyo(card: HikeiCard, id: string)
	if GekihaHyoji.isKeigen() then
		card.usedPop.Scale = 1
		screen:SetAttribute("SaigoSumiPop", 1)
		screen:SetAttribute("SaigoHikariKatachi", DaiEnshutsuKanri.katachiOf("Hikei"))
		return
	end
	card.usedPop.Scale = card.sumiPop
	TweenService:Create(
		card.usedPop,
		TweenInfo.new(HikeiMai.SUMI_POP_TIME, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out),
		{ Scale = 1 }
	):Play()
	screen:SetAttribute("SaigoSumiPop", card.sumiPop)
	local katachi = DaiEnshutsuKanri.katachiOf("Hikei")
	screen:SetAttribute("SaigoHikariKatachi", katachi)
	if katachi == "Midashi" then
		local jikan = SumiobiHyoji.hikei(id)
		DaiEnshutsuKanri.hajimeru("Hikei", jikan or HikeiMai.HIKARI_TIME)
		playHikari(card)
		hikariKaisu += 1
		screen:SetAttribute("HikariKaisu", hikariKaisu)
	end
end

-- 持ち込んだ秘計の枚に名前を出す。使用済みの枚は暗くして「済」の札を出し、持ち込みの無い枚は隠す。使用済みが新しく増えた枚
-- （自分の秘計を使った）は、操作ボタンを出していれば判子と光を出す
local function refreshHikei()
	local mochikomi = Hikei.decodeList(player:GetAttribute(Hikei.MOCHIKOMI_ATTRIBUTE))
	local used = Hikei.decodeList(player:GetAttribute(Hikei.USED_ATTRIBUTE))
	local shinki = DaiEnshutsu.shinkiShiyoOf(lastUsed, used)
	lastUsed = used
	for slot, card in hikeiCards do
		local id = mochikomi[slot]
		local definition = if id then Hikei.get(id) else nil
		card.view.button.Visible = definition ~= nil
		if not definition then
			stopHikari(card)
			continue
		end
		local isUsed = table.find(used, definition.id) ~= nil
		card.name.Text = Hikei.nameOf(definition.id)
		card.name.TextColor3 = if isUsed then Ui.Color.Disabled else Ui.Color.Text
		card.used.Visible = isUsed
		card.sen.Visible = isUsed
		card.view.dimmed = isUsed
		refreshLook(card.view)
		if table.find(shinki, definition.id) and screen.Enabled and GekihaHyoji.isActive() then
			playShiyo(card, definition.id)
		end
	end
end

-- 画面を横向きに固定する（向きを変えられるスマホで縦にしない）
local function lockLandscape()
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
	playerGui.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor
end

function TouchControlsController.start()
	buildGui()
	lockLandscape()
	HyojunJump.start()

	PartyClient.changed:Connect(refresh)
	EventSceneController.started:Connect(refresh)
	EventSceneController.stopped:Connect(refresh)
	MisebaMa.changed:Connect(refresh)
	player:GetAttributeChangedSignal(TouchControls.ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(SmallScreen.SUMAHO_ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(SmallScreen.TABLET_ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(TouchControls.GIJI_ATTRIBUTE):Connect(function()
		-- 模擬をやめたら、模擬の間に覚えた記録を消す（実際の端末の記録は残す）
		if player:GetAttribute(TouchControls.GIJI_ATTRIBUTE) == nil then
			gijiDatta = false
		end
		refresh()
	end)
	Ui.onInputKindChanged(refresh)
	-- 言語が変わったら、枚の名前と「済」の札の幅を引き直して並べ直す（#392）
	require(script.Parent.Parent.GengoKanri).onKawatta(refresh)
	-- PreferredInput・ViewportDisplaySize の無い Roblox では、変化の通知を作れない（最後の入力の種類の変化で決め直す）。
	-- キーボードをつないだ・外したときも決め直す
	for _, pair in
		{
			{ UserInputService, "PreferredInput" },
			{ UserInputService, "KeyboardEnabled" },
			{ UserInputService, "TouchEnabled" },
			{ GuiService, "ViewportDisplaySize" },
		} :: { { any } }
	do
		local ok, signal = pcall(function()
			return (pair[1] :: Instance):GetPropertyChangedSignal(pair[2])
		end)
		if ok then
			signal:Connect(refresh)
		end
	end
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh)
	player:GetAttributeChangedSignal(SmallScreen.SIZE_ATTRIBUTE):Connect(refresh)
	-- 操作ボタンを出していない間は、この画面の AbsoluteSize が変わらないので、安全な範囲の実際の大きさが変わったときにも
	-- 決め直す（Ui.onSafeAreaChanged はここで決めた値の変化でも届くので、大きさが変わったときだけ。#222）
	local mitaOkisa = Ui.realSafeAreaSize()
	Ui.onSafeAreaChanged(function()
		local okisa = Ui.realSafeAreaSize()
		if okisa ~= mitaOkisa then
			mitaOkisa = okisa
			refresh()
		end
	end)

	-- 指を離した通知を、ボタンの見張りとは別にも受け、押したままにならないようにする
	UserInputService.TouchEnded:Connect(function(input)
		local position = input.Position
		ougiEnded(input, position.X, position.Y, false)
		for _, view in views do
			release(view, input)
		end
	end)
	-- 奥義のボタンの上で始めた指の移動（ボタンの見張りとは別にも受け、動いて戻った指を見落とさない）
	UserInputService.TouchMoved:Connect(function(input)
		local position = input.Position
		ougiMoved(input, position.X, position.Y)
	end)
	-- 窓の焦点が外れた（アプリを裏へ回した）とメニューを開いた間は、離した知らせが届かないことがあるので、押している指を
	-- 離したことにする（InputController も同じ場面でタッチの分を離す）
	UserInputService.WindowFocusReleased:Connect(releaseAll)
	GuiService.MenuOpened:Connect(releaseAll)

	player:GetAttributeChangedSignal("OugiStock"):Connect(refreshOugi)
	player:GetAttributeChangedSignal(Hikei.MOCHIKOMI_ATTRIBUTE):Connect(refreshHikei)
	player:GetAttributeChangedSignal(Hikei.USED_ATTRIBUTE):Connect(refreshHikei)
	-- 危機が始まったら、光らせている枚の光を打ち切る（判子と使用済みの印はそのまま。帯は SumiobiHyoji が薄く消す）
	DaiEnshutsuKanri.onUchikiri("Hikei", function()
		for _, card in hikeiCards do
			if card.hikari.Visible then
				stopHikari(card)
			end
		end
	end)
	refreshOugi()
	refreshHikei()
	refresh()
end

return TouchControlsController
