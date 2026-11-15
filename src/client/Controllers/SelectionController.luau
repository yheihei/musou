--!strict
-- 出撃前の画面。ロビーのフェーズで、待機中でない人に、画面の右側へ選択の欄を縦に並べて出す。
-- 上からストーリーとステージ・キャラクター・特技・秘計の欄（スクロール）、下にメンバーの準備状況と出撃ボタンの帯を置く。
-- 特技の欄からは特技ツリーの画面（Selection/TokugiWindow）を開く。
-- 選択は Remotes で送り、受け付けるかはサーバーが決める。画面は届いた PartyState（PartyClient）だけを映し、
-- 先回りして変えない。拒否の理由は SelectionRejected で届き、パネルの下に出す。
-- 欄は src/client/Selection の下にある。
--
-- - タイトル画面（TitleController）を出している間は出さない（後ろのボタンをゲームパッドで選べないように）
-- - ゲームパッドのときは、画面が開いたら最初のボタンを選ぶ（スティックと十字キーで移動、A で決定）。
--   タイトル画面を閉じた直後は Ui.MENU_SWITCH_GUARD 秒あけ、A を離してから選ぶ（連打と長押しで最初のボタンを押さないように）
-- - 欄のステップ（SectionKit.Step）を上から並べ、決定して選択が通ったら選ぶボタンを次の欄へ進める
--   （ストーリー → ステージ → キャラクター → 秘計 → 出撃。特技は飛ばす。戦闘のサーバーのロビーでは、いちばん上に
--   「公開ロビーへ戻る」が入る。順の決まりは ReplicatedStorage.Shared.SentakuDan）。B（InputMap の Modoru）で前の欄へ戻し、
--   Y（ShutsugekiHe）で出撃ボタンへ移す。どちらも出している間だけ割り当てる（#131）
-- - 見出しの右上に ×（Panel.Tojiru）を出す。B は、戻る先の欄が無いとき（いちばん上の欄か、何も選んでいないとき）に × と
--   同じ閉じるになる。人数・ステージ・キャラクターを選んでいなくても閉じられる（出し分けは ReplicatedStorage.Shared.SentakuHiraki）
--   - 募集の組（PartyState の jogen がある）にいる間は、Remotes.TaishutsuKumi を送り、サーバーが本人だけを組から抜けさせて、
--     空の PartyState で画面が閉じる（#185 の PM判断 2026-11-13）
--   - 主のパーティー（募集が無効のサーバーと戦闘のサーバー）では、画面を閉じるだけ。サーバーへ何も送らず、所属・リーダー・
--     人数・選択は変わらない。閉じている間は、画面の右上（PC は撃破数の下）に開き直す入口（SelectionIriguchi.Hiraku「出撃の準備」）を出す。
--     ゲームパッドは Y で開く。戦闘から戻ったときと募集の組に入ったときは、画面を出し直す（#185 の PM判断 2026-11-14）
-- - 見出しの右に、今の入力の種類の決定・戻る・出撃への操作を出す（MenuHint。タッチでは出さない）
-- - 拒否の音は Cancel。ゲームパッドやキーの操作で選んでいるボタンが移ったら Cursor を鳴らす。
--   画面を閉じた後に届いた拒否（出撃を続けて押した2回目の NotLobby など）は、出さず鳴らさない
-- - 小さい画面（スマホ横画面。Ui.isSmallScreen）では、文字とボタンを縮めずに、ロビーの右に高さいっぱいで置く
--   （左上の非公式の表記と横に並べる。ReplicatedStorage.Shared.SmallScreen の lobbyOf）。見出しを詰め、拒否の理由は
--   見出しに重ねて出して、その分だけ欄のスクロールを広くする。HUD はロビーでは出さない（HUDController）
-- - サーバーを移れなかった理由と今いる場所の文（IdoClient.shippai）は、この画面を出している間はパネルの中に出す
--   （画面の上の浮いた文は見出しに重なるので、IdoClient.shiraseAzukaru で隠す。#187 の PM判断 2026-11-12）。
--   大きい画面は下の拒否の理由の欄、小さい画面は欄のいちばん上の行（Body.IdoShippai。見出しに重ねると、折り返した文が
--   いちばん上の「公開ロビーへ戻る」を覆うため）。出しておく秒は Config の Ido 節の ShippaiHyoji。
--   着いたサーバーが出撃を中止した後は、帰還の欄（KikanSection）が同じ文を常設するので、ここには出さない（#190）。
--   その間、帰還の欄は見出しと欄の間のスクロールしない帯（Panel.Josetsu）へ移し、欄（Body）はその高さだけ低くする
-- - 確認用に、今ゲームパッドで移れる段の名前（上から順）を ScreenGui の Attribute の Dan にコンマ区切りで置く
-- - 全画面の配置（#185 の v2。SelectionZenmenController）の旗が立っている間は、この画面を作らずにそちらを始める

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local InputMap = require(ReplicatedStorage.Shared.InputMap)
local KobetsuKikan = require(ReplicatedStorage.Shared.KobetsuKikan)
local RejectMessage = require(ReplicatedStorage.Shared.RejectMessage)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local SentakuDan = require(ReplicatedStorage.Shared.SentakuDan)
local SentakuWaku = require(ReplicatedStorage.Shared.SentakuWaku)
local SentakuHiraki = require(ReplicatedStorage.Shared.SentakuHiraki)
local SentakuZenmen = require(ReplicatedStorage.Shared.SentakuZenmen)
local ShutsugekiIdo = require(ReplicatedStorage.Shared.ShutsugekiIdo)
local SmallScreen = require(ReplicatedStorage.Shared.SmallScreen)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local TouchLayout = require(ReplicatedStorage.Shared.TouchLayout)
local InputLog = require(script.Parent.Parent.InputLog)
local MenuHint = require(script.Parent.Parent.MenuHint)
local IdoClient = require(script.Parent.Parent.IdoClient)
local PartyClient = require(script.Parent.Parent.PartyClient)
local TokugiClient = require(script.Parent.Parent.TokugiClient)
local Ui = require(script.Parent.Parent.Ui)
local TitleController = require(script.Parent.TitleController)
local SelectionFolder = script.Parent.Parent:WaitForChild("Selection")
local SectionKit = require(SelectionFolder:WaitForChild("SectionKit"))
local NinzuSection = require(SelectionFolder:WaitForChild("NinzuSection"))
local StageSection = require(SelectionFolder:WaitForChild("StageSection"))
local CharacterSection = require(SelectionFolder:WaitForChild("CharacterSection"))
local TokugiSection = require(SelectionFolder:WaitForChild("TokugiSection"))
local HikeiSection = require(SelectionFolder:WaitForChild("HikeiSection"))
local KikanSection = require(SelectionFolder:WaitForChild("KikanSection"))
local ShutsugekiBar = require(SelectionFolder:WaitForChild("ShutsugekiBar"))

local SelectionController = {}

-- 画面の端からの余白と、パネルの幅（左上の非公式の表記と重ならない幅）、
-- 右下の撃破数の表示を避ける下の余白（ピクセル）
local MARGIN = 16
local PANEL_WIDTH = 460
local BOTTOM_CLEARANCE = 112
-- 見出しと、下の拒否の理由の欄の高さ。拒否の理由は2行まで折り返して出す（文字の大きさ 18 の2行と上下の余白。
-- 1行の高さでは、2行になる文の2行目が切れていた。StageNotReady の文、2026-10-17 の Studio）
local HEADER_HEIGHT = 40
-- 欄（Body）の上の余白（ピクセル）。帯（Josetsu）を出している間は、選択の枠の幅（Ui.SELECTION_SOTO）まで広げる
local BODY_PADDING_TOP = 4
local MESSAGE_HEIGHT = 48
-- 小さい画面の見出しの高さ（ReplicatedStorage.Shared.SmallScreen の LOBBY_HEADER_HEIGHT と同じ値）。
-- 拒否の理由は見出しに重ねるので、下の欄は設けない
local SMALL_HEADER_HEIGHT = 36
-- 拒否の理由を出しておく秒数
local MESSAGE_TIME = 4
-- 決定して送った選択が通るのを待つ秒数の上限（過ぎたら次の欄へ進めない）
local PENDING_TIME = 3
-- 戻る（B）と出撃へ（Y）の操作の名前
local MODORU_ACTION = "SelectionModoru"
local SHUTSUGEKI_HE_ACTION = "SelectionShutsugekiHe"
-- 見出しの右の操作の案内の幅（ピクセル）
local HINT_WIDTH = 260
-- 閉じた画面を開き直す入口（Y）の操作の名前と、入口のボタンの大きさと、PC の撃破数の下にあける間（ピクセル）
local HIRAKU_ACTION = "SelectionHiraku"
local IRIGUCHI_WIDTH = 200
local IRIGUCHI_HEIGHT = 44
local IRIGUCHI_GAP = 12
-- 見出しの右上の ×（閉じる）の幅と、右端・案内とのすき間（ピクセル）。高さは見出しから上下 TOJIRU_GAP ずつ引く。
-- 小さい画面は指で押すので幅を広げる
local TOJIRU_WIDTH = 36
local SMALL_TOJIRU_WIDTH = 48
local TOJIRU_GAP = 4

type Gui = {
	screen: ScreenGui,
	panel: Frame,
	header: TextLabel,
	-- 見出しの右の操作の案内
	hint: MenuHint.Hint,
	-- 見出しの右上の ×
	tojiru: TextButton,
	-- 閉じた画面を開き直す入口（主のパーティーで閉じている間だけ出す）
	iriguchi: ScreenGui,
	hiraku: TextButton,
	body: ScrollingFrame,
	-- 見出しと欄の間の、スクロールしない帯。着いたサーバーが出撃を中止した後の、理由・今いる場所・帰還の入口を置く（#190）
	josetsu: Frame,
	footer: Frame,
	message: TextLabel,
	-- 小さい画面で、欄のいちばん上に出す、サーバーを移れなかった理由と今いる場所の文
	shippai: TextLabel,
}

-- 決定して送り、通るのを待っている選択。step はステップの名前
type Pending = {
	step: string,
	done: (state: RemoteSchema.PartyState) -> boolean,
	at: number,
}

-- 押した入力の KeyCode の名前（記録用）
local function keyNameOf(input: InputObject?): string
	return if input then input.KeyCode.Name else "?"
end

local function buildGui(): Gui
	-- 位置と大きさは applyLayout が画面の大きさに合わせて決める
	local shippai = Ui.text({
		Name = "IdoShippai",
		LayoutOrder = -2,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Font = Ui.Font.Bold,
		TextColor3 = Ui.Color.HealthLow,
		TextWrapped = true,
		Text = "",
		Visible = false,
	})
	local body = Ui.create("ScrollingFrame", {
		Name = "Body",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = Ui.Color.Accent,
		Selectable = false,
	}, {
		Ui.create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 14) }),
		Ui.create("UIPadding", {
			PaddingTop = UDim.new(0, BODY_PADDING_TOP),
			PaddingBottom = UDim.new(0, 12),
			PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 16),
		}),
		shippai,
	})
	-- 高さは中身に合わせる（出していない間は欄を詰めない。applyLayout）
	local josetsu = Ui.create("Frame", {
		Name = "Josetsu",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = false,
	}, {
		Ui.create("UIPadding", {
			PaddingTop = UDim.new(0, 4),
			PaddingBottom = UDim.new(0, 8),
			PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 16),
		}),
	})
	local footer = Ui.create("Frame", {
		Name = "Footer",
		AnchorPoint = Vector2.new(0, 1),
		Size = UDim2.new(1, 0, 0, ShutsugekiBar.HEIGHT),
		BackgroundTransparency = 1,
	})
	-- 小さい画面では見出しに重ねて出すので、文の後ろを塗れるようにし、見出しより上に重ねる
	local message = Ui.text({
		Name = "Message",
		ZIndex = 2,
		BackgroundColor3 = Ui.Color.Panel,
		Font = Ui.Font.Bold,
		TextColor3 = Ui.Color.HealthLow,
		TextWrapped = true,
		Text = "",
	})
	local header = Ui.text({
		Name = "Header",
		Position = UDim2.fromOffset(12, 0),
		Font = Ui.Font.Heavy,
		TextSize = Ui.TextSize.Title - 4,
		Text = "出撃の準備",
	})
	local hint = MenuHint.build({
		{ binding = InputMap.Kettei, text = "決定", gamepadKey = "KeyCode.ButtonA" },
		{ binding = InputMap.Modoru, text = "戻る" },
		{ binding = InputMap.ShutsugekiHe, text = "出撃へ" },
	})
	hint.frame.AnchorPoint = Vector2.new(1, 0.5)
	hint.frame.Size = UDim2.fromOffset(HINT_WIDTH, 22)
	-- ゲームパッドでは選ばせない（B で閉じる。欄の進みに入れない）。小さい画面で見出しに重ねる拒否の理由より上に出す
	local tojiru = Ui.button({
		Name = "Tojiru",
		AnchorPoint = Vector2.new(1, 0),
		ZIndex = 3,
		Font = Ui.Font.Heavy,
		TextSize = Ui.TextSize.Large,
		Text = "×",
		Selectable = false,
	})
	-- ゲームパッドでは選ばせない（Y で開く。ロビーを歩く操作を取らない）
	local hiraku = Ui.button({
		Name = "Hiraku",
		Font = Ui.Font.Heavy,
		TextSize = Ui.TextSize.Body,
		Text = "出撃の準備",
		Selectable = false,
	})
	MenuHint.decorate(hiraku, "出撃の準備", { binding = InputMap.ShutsugekiHe, text = "出撃の準備" })
	local iriguchi = Ui.screenGui("SelectionIriguchi", Ui.Layer.Selection, { hiraku })
	iriguchi.Enabled = false
	local panel = Ui.create("Frame", {
		Name = "Panel",
		BackgroundColor3 = Ui.Color.Panel,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 10) }),
		Ui.create("UIStroke", { Color = Ui.Color.Accent, Thickness = 1 }),
		header,
		hint.frame,
		tojiru,
		josetsu,
		body,
		footer,
		message,
	})
	local screen = Ui.screenGui("Selection", Ui.Layer.Selection, { panel })
	screen.Enabled = false
	return {
		screen = screen,
		panel = panel :: Frame,
		header = header,
		hint = hint,
		tojiru = tojiru,
		iriguchi = iriguchi,
		hiraku = hiraku,
		body = body :: ScrollingFrame,
		josetsu = josetsu :: Frame,
		footer = footer :: Frame,
		message = message,
		shippai = shippai,
	}
end

-- パネルと、中の見出し・欄・出撃の帯・拒否の理由の位置と大きさを、画面の大きさに合わせる。small は小さい画面か
local function applyLayout(gui: Gui, small: boolean)
	local header = if small then SMALL_HEADER_HEIGHT else HEADER_HEIGHT
	local message = if small then 0 else MESSAGE_HEIGHT
	if small then
		-- ロビーの右に高さいっぱいで置く（左上の非公式の表記と並べる）
		local size = Ui.safeAreaSize()
		local rect = SmallScreen.lobbyOf(size.X, size.Y).panel
		gui.panel.AnchorPoint = Vector2.zero
		gui.panel.Position = UDim2.fromOffset(rect.x, rect.y)
		gui.panel.Size = UDim2.fromOffset(rect.width, rect.height)
		gui.hiraku.AnchorPoint = Vector2.new(1, 0)
		-- × と同じ場所に置かない（続けて押した2回目で開き直さないように、見出しの下へ下げる）
		gui.hiraku.Position = UDim2.fromOffset(rect.x + rect.width, rect.y + header + IRIGUCHI_GAP)
		-- 拒否の理由は見出しに重ねる。長い文は折り返して下へ伸びる
		gui.message.AnchorPoint = Vector2.zero
		gui.message.Position = UDim2.fromOffset(12, 0)
		gui.message.Size = UDim2.new(1, -24, 0, header)
		gui.message.AutomaticSize = Enum.AutomaticSize.Y
	else
		-- 画面の右側。右下の撃破数の表示を避けて下をあける
		gui.panel.AnchorPoint = Vector2.new(1, 0)
		gui.panel.Position = UDim2.new(1, -MARGIN, 0, MARGIN)
		gui.panel.Size = UDim2.new(0, PANEL_WIDTH, 1, -(MARGIN + BOTTOM_CLEARANCE))
		-- 入口は画面の右上。PC の撃破数を右上に出している窓では、その下へ下げる（ロビーではミニマップを出さないので空いている）
		local top = MARGIN
		if not Ui.touchLayout().active then
			local size = Ui.realSafeAreaSize()
			local place = TouchLayout.pcGekihasuOf(size.X, size.Y, Ui.topbar())
			if place.migiue then
				top = math.max(MARGIN, place.rect.y + place.rect.height + IRIGUCHI_GAP)
			end
		end
		-- × と同じ場所に置かない（続けて押した2回目で開き直さないように、見出しの下へ下げる）
		top = math.max(top, MARGIN + header + IRIGUCHI_GAP)
		gui.hiraku.AnchorPoint = Vector2.new(1, 0)
		gui.hiraku.Position = UDim2.new(1, -MARGIN, 0, top)
		gui.message.AnchorPoint = Vector2.new(0, 1)
		gui.message.Position = UDim2.new(0, 12, 1, -6)
		gui.message.Size = UDim2.new(1, -24, 0, MESSAGE_HEIGHT - 8)
		gui.message.AutomaticSize = Enum.AutomaticSize.None
	end
	gui.hiraku.Size = UDim2.fromOffset(IRIGUCHI_WIDTH, IRIGUCHI_HEIGHT)
	gui.header.Size = UDim2.new(1, -24, 0, header)
	-- 案内は × の左へ寄せる
	local tojiruWidth = if small then SMALL_TOJIRU_WIDTH else TOJIRU_WIDTH
	gui.tojiru.Position = UDim2.new(1, -TOJIRU_GAP, 0, TOJIRU_GAP)
	gui.tojiru.Size = UDim2.fromOffset(tojiruWidth, header - TOJIRU_GAP * 2)
	local hintRight = tojiruWidth + TOJIRU_GAP * 2
	gui.hint.frame.Position = UDim2.new(1, -hintRight, 0, header / 2)
	-- スクロールしない帯を出している間は、その高さだけ欄を下げて低くする（帯の高さは中身で決まる）
	local josetsu = if gui.josetsu.Visible then gui.josetsu.AbsoluteSize.Y else 0
	gui.josetsu.Position = UDim2.fromOffset(0, header)
	gui.body.Position = UDim2.fromOffset(0, header + josetsu)
	gui.body.Size = UDim2.new(1, 0, 1, -(header + josetsu + ShutsugekiBar.HEIGHT + message))
	-- 帯を出している間は、欄の上の余白を選択の枠の幅まで広げる（いちばん上のボタンの枠が帯へ出ないように。#190）
	local padding = gui.body:FindFirstChildOfClass("UIPadding")
	if padding then
		padding.PaddingTop = UDim.new(0, if gui.josetsu.Visible then Ui.SELECTION_SOTO else BODY_PADDING_TOP)
	end
	gui.footer.Position = UDim2.new(0, 0, 1, -message)
	-- 見出しに重ねた拒否の理由は、出している間だけ後ろを塗って見出しを隠す
	gui.message.BackgroundTransparency = if small and gui.message.Text ~= "" then 0 else 1
end

function SelectionController.start()
	-- 全画面の配置（#185 の v2）の旗が立っていれば、この画面の代わりにそちらを出す（Config.luau の SentakuZenmen 節。
	-- Studio のテストで有効、本番のサーバーは確認が済むまで無効）。旗が無効なら、ここから下は今までどおり
	if SentakuZenmen.hata(RunService:IsStudio()) then
		local zenmen = require(script.Parent:WaitForChild("SelectionZenmenController")) :: any
		zenmen.start()
		return
	end
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local gui = buildGui()
	local small = Ui.isSmallScreen()
	applyLayout(gui, small)
	Ui.onSafeAreaChanged(function()
		small = Ui.isSmallScreen()
		applyLayout(gui, small)
	end)
	Ui.onTouchLayoutChanged(function()
		applyLayout(gui, small)
	end)
	gui.message:GetPropertyChangedSignal("Text"):Connect(function()
		gui.message.BackgroundTransparency = if small and gui.message.Text ~= "" then 0 else 1
	end)

	-- 拒否の理由を出す。続けて届いたら新しい方を出し、古い方の消す予定は取り消す
	local messageToken = 0
	local function showMessage(text: string, seconds: number?)
		messageToken += 1
		local token = messageToken
		gui.message.Text = text
		task.delay(seconds or MESSAGE_TIME, function()
			if messageToken == token then
				gui.message.Text = ""
			end
		end)
	end

	-- サーバーを移れなかった理由と今いる場所の文を、パネルの中に出す。大きい画面は下の拒否の理由の欄、
	-- 小さい画面は欄のいちばん上の行（見えるように、欄をいちばん上へ戻す）
	local shippaiToken = 0
	local function hideShippai()
		shippaiToken += 1
		gui.shippai.Visible = false
	end
	local function showShippai(text: string, seconds: number)
		if not small then
			showMessage(text, seconds)
			return
		end
		shippaiToken += 1
		local token = shippaiToken
		gui.shippai.Text = text
		gui.shippai.Visible = true
		gui.body.CanvasPosition = Vector2.zero
		task.delay(seconds, function()
			if shippaiToken == token then
				gui.shippai.Visible = false
			end
		end)
	end

	-- 決定して送り、通るのを待っている選択と、通ったら次の欄へ進める関数（後で決める）
	local pending: Pending? = nil
	local advancePending: (state: RemoteSchema.PartyState) -> () = function() end
	local context: SectionKit.Context = {
		send = function(remoteName: string, ...: any)
			-- サーバーを移る間の読み込み表示を出している間は、何も送らない（二重の出撃を抑える）。
			-- 出撃は、移動になるなら押した直後から読み込み表示を出す（#187）
			if
				IdoClient.busy()
				or (remoteName == "Shutsugeki" and not IdoClient.osu("Shutsugeki"))
				or (remoteName == "ReturnToLobby" and not IdoClient.osu("Kikan"))
				or (remoteName == KobetsuKikan.REMOTE and not IdoClient.osu("Kikan"))
			then
				return
			end
			local remote = remotes:FindFirstChild(remoteName)
			if remote and remote:IsA("RemoteEvent") then
				remote:FireServer(...)
			end
		end,
		notify = showMessage,
		pressed = function(step: string, done: (state: RemoteSchema.PartyState) -> boolean)
			local next: Pending = { step = step, done = done, at = os.clock() }
			pending = next
			-- 選んでいるものをもう一度決めたときは PartyState が変わらず届かないので、今の PartyState でも確かめる
			task.defer(function()
				local state = PartyClient.get()
				if pending == next and state then
					advancePending(state)
				end
			end)
		end,
	}
	local bar = ShutsugekiBar.build(context)
	bar.frame.Parent = gui.footer
	local kikan = KikanSection.build(context)
	local sections: { SectionKit.Section } = {
		-- 戦闘のサーバーのロビーに残った人の「公開ロビーへ戻る」（#187）。欄のいちばん上に出るので、ステップもいちばん上
		-- （出していない間はステップごと飛ばす。画面を開いたときに最初に選ぶボタンは持たない）
		kikan,
		NinzuSection.build(context),
		StageSection.build(context),
		CharacterSection.build(context),
		TokugiSection.build(context),
		HikeiSection.build(context),
		bar,
	}
	for _, section in sections do
		if section ~= bar then
			section.frame.Parent = gui.body
		end
	end

	-- 着いたサーバーが出撃を中止した後（欄の Attribute の Kotei）は、帰還の欄を、スクロールする欄の外の帯へ移す
	-- （スクロールや、ゲームパッドで選んだボタンへの自動のスクロールで、理由と帰還の入口が画面の外へ出ないように。#190）。
	-- 中止でない間は、今までどおり欄のいちばん上
	local function okuKikan()
		local kotei = kikan.frame:GetAttribute(KikanSection.KOTEI_ATTRIBUTE) == true
		kikan.frame.Parent = if kotei then gui.josetsu else gui.body
		gui.josetsu.Visible = kotei
		applyLayout(gui, small)
	end
	kikan.frame:GetAttributeChangedSignal(KikanSection.KOTEI_ATTRIBUTE):Connect(okuKikan)
	gui.josetsu:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		applyLayout(gui, small)
	end)
	okuKikan()

	-- 帯を出している間、ゲームパッドで選んでいるボタンの枠（外へ Ui.SELECTION_SOTO）を欄の窓に収める（#190 の PM判断
	-- 2026-11-14 14:54。枠は欄の切り抜きを受けず、窓の外へ出た分が帯に重なる。計算は SentakuWaku）。
	-- 選択が変わったら欄の送りを寄せ、手で送って窓の外へ出た間は、そのボタンの枠を見えなくする（窓へ戻ったら戻す）。
	-- 帯を出していない間は何もしない（今までの見た目とスクロールのまま）。
	-- 確認用に、欄の Attribute で読める。WakuYose は寄せた回数、WakuKakushi は枠を隠している間か
	local wakuKara = Ui.create("Frame", { Name = "WakuKara", BackgroundTransparency = 1, Size = UDim2.new() })
	local wakuKakushita: GuiObject? = nil
	local wakuMoto: GuiObject? = nil
	local wakuYose = 0
	gui.body:SetAttribute("WakuYose", 0)
	gui.body:SetAttribute("WakuKakushi", false)
	local function wakuModosu()
		local button = wakuKakushita
		if button then
			button.SelectionImageObject = wakuMoto
			wakuKakushita = nil
			wakuMoto = nil
			gui.body:SetAttribute("WakuKakushi", false)
		end
	end
	local function wakuInput(selected: GuiObject): SentakuWaku.Input
		local top = selected.AbsolutePosition.Y
		local madoTop = gui.body.AbsolutePosition.Y
		return {
			top = top,
			bottom = top + selected.AbsoluteSize.Y,
			madoTop = madoTop,
			madoBottom = madoTop + gui.body.AbsoluteSize.Y,
			soto = Ui.SELECTION_SOTO,
		}
	end
	-- 帯を出している間に、欄の中で選んでいるボタン
	local function wakuTaisho(): GuiObject?
		local selected = GuiService.SelectedObject
		if
			not selected
			or not gui.josetsu.Visible
			or not gui.screen.Enabled
			or not selected:IsDescendantOf(gui.body)
		then
			return nil
		end
		return selected
	end
	local function wakuMiru()
		local selected = wakuTaisho()
		if wakuKakushita and wakuKakushita ~= selected then
			wakuModosu()
		end
		if not selected then
			return
		end
		local kakusu = SentakuWaku.kakusu(wakuInput(selected))
		if kakusu and not wakuKakushita then
			wakuKakushita = selected
			wakuMoto = selected.SelectionImageObject
			selected.SelectionImageObject = wakuKara
			gui.body:SetAttribute("WakuKakushi", true)
		elseif not kakusu then
			wakuModosu()
		end
	end
	local function wakuYoseru()
		local selected = wakuTaisho()
		if selected then
			local yose = SentakuWaku.yose(wakuInput(selected))
			local ima = gui.body.CanvasPosition.Y
			local tsugi = SentakuWaku.okuri(ima, yose, gui.body.AbsoluteCanvasSize.Y - gui.body.AbsoluteWindowSize.Y)
			if math.abs(tsugi - ima) >= 0.5 then
				wakuYose += 1
				gui.body:SetAttribute("WakuYose", wakuYose)
				gui.body.CanvasPosition = Vector2.new(gui.body.CanvasPosition.X, tsugi)
			end
		end
		wakuMiru()
	end
	GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
		-- 選んだボタンへの自動のスクロールの後に寄せる
		task.defer(wakuYoseru)
	end)
	gui.body:GetPropertyChangedSignal("CanvasPosition"):Connect(wakuMiru)
	gui.body:GetPropertyChangedSignal("AbsoluteSize"):Connect(wakuMiru)
	gui.josetsu:GetPropertyChangedSignal("Visible"):Connect(function()
		task.defer(wakuYoseru)
	end)

	local function firstButton(): GuiObject?
		for _, section in sections do
			local button = section.firstButton()
			if button then
				return button
			end
		end
		return nil
	end

	-- 欄のステップを上から順に並べたもの
	local steps: { SectionKit.Step } = {}
	for _, section in sections do
		for _, step in section.steps do
			table.insert(steps, step)
		end
	end

	-- 今選んでいるボタンのステップの番号。この画面のボタンを選んでいなければ nil
	local function currentStep(): number?
		local selected = GuiService.SelectedObject
		if not selected or not selected:IsDescendantOf(gui.screen) then
			return nil
		end
		for index, step in steps do
			if step.owns(selected) then
				return index
			end
		end
		return nil
	end

	-- ステップの今の様子（選べるボタンがあるか）。順の決まりは SentakuDan
	local function danOf(): { SentakuDan.Dan }
		local list: { SentakuDan.Dan } = {}
		for index, step in steps do
			-- 飛ばす欄のボタンは、今までどおり引かない
			list[index] = {
				name = step.name,
				optional = step.optional,
				aru = not step.optional and step.focus() ~= nil,
			}
		end
		return list
	end

	-- from の番号から direction（1 か -1）の向きにたどり、選ぶボタンのある最初のステップのボタン。飛ばす欄は飛ばす
	local function stepButton(from: number, direction: number): GuiObject?
		local index = SentakuDan.tsugi(danOf(), from, direction)
		return if index then steps[index].focus() else nil
	end

	local function indexOf(name: string): number?
		for index, step in steps do
			if step.name == name then
				return index
			end
		end
		return nil
	end

	-- ゲームパッドで選ぶボタンを移す。ゲームパッドで、この画面のボタンを選んでいるか何も選んでいないときだけ。
	-- 入室直後（Ui.canSelectNow でない間）は選ばない（Studio が落ちるのを避ける）
	local function focusTo(button: GuiObject?)
		if not button or Ui.inputKind() ~= "Gamepad" or not gui.screen.Enabled or not Ui.canSelectNow() then
			return
		end
		local selected = GuiService.SelectedObject
		if selected and not selected:IsDescendantOf(gui.screen) then
			return
		end
		GuiService.SelectedObject = button
	end

	-- 決定して送った選択が通ったら、選ぶボタンを次の欄へ進める
	function advancePending(state: RemoteSchema.PartyState)
		local current = pending
		if not current then
			return
		end
		if os.clock() - current.at > PENDING_TIME then
			pending = nil
			return
		end
		if not current.done(state) then
			return
		end
		pending = nil
		local index = indexOf(current.step)
		if index then
			focusTo(stepButton(index, 1))
		end
	end

	-- 募集の組にいるか（PartyState の jogen がある）
	local function kumiChu(): boolean
		local state = PartyClient.get()
		return state ~= nil and state.jogen ~= nil
	end

	-- 本人が閉じたかの覚えと、画面を出し直す関数（後で決める）
	local hiraki = SentakuHiraki.new()
	-- 閉じた時刻。直後の入口の操作は受けない（× を続けて押した分で開き直さない）
	local tojitaAt = 0
	local refreshNow: () -> () = function() end

	-- 閉じる（× と最上位の戻る）。募集の組にいる間は退出で、サーバーが本人だけを抜けさせ、空の PartyState が届いて
	-- 画面が閉じる（続けて押した分は、サーバーが組にいない人の分として捨てる）。主のパーティーでは画面を閉じるだけで、
	-- サーバーへ何も送らない
	local function tojiru(naniDe: string)
		if not gui.screen.Enabled then
			return
		end
		InputLog.note(`閉じる（{naniDe}）`)
		if SentakuHiraki.tojiru(hiraki, kumiChu()) == "Taishutsu" then
			context.send("TaishutsuKumi")
		else
			tojitaAt = os.clock()
			refreshNow()
		end
	end
	gui.tojiru.Activated:Connect(function()
		tojiru("×")
	end)

	-- 閉じた画面を、入口から開き直す
	local function hiraku(naniDe: string)
		if not gui.iriguchi.Enabled or os.clock() - tojitaAt < Ui.MENU_SWITCH_GUARD then
			return
		end
		InputLog.note(`出撃の準備を開く（{naniDe}）`)
		SentakuHiraki.hiraku(hiraki)
		refreshNow()
	end
	gui.hiraku.Activated:Connect(function()
		hiraku("ボタン")
	end)

	-- 戻る（B）。選ぶボタンを前の欄へ戻す。戻る先の欄が無ければ（いちばん上の欄か、この画面のボタンを選んでいない）閉じる。
	-- 移ったときのカーソル移動の音（Cursor）は Ui.onSelectionMoved が1回鳴らす（ここでは鳴らさない）
	local function modoru()
		local index = currentStep()
		local target = if index then stepButton(index, -1) else nil
		if target then
			focusTo(target)
		else
			tojiru("B")
		end
	end

	-- 出撃へ（Y）。選ぶボタンを出撃ボタンへ移す。移ったときの Cursor は戻ると同じく Ui.onSelectionMoved が鳴らす
	local function shutsugekiHe()
		local index = indexOf("Shutsugeki")
		local step = if index then steps[index] else nil
		local target = if step then step.focus() else nil
		if target and GuiService.SelectedObject ~= target then
			focusTo(target)
		end
	end

	-- 戻ると出撃へを、画面を出している間だけ割り当てる。特技ツリーの窓（LobbyWindow）は、より高い優先度で戻るを受ける
	local bound = false
	local function bindMenu(value: boolean)
		if value == bound then
			return
		end
		bound = value
		if not value then
			ContextActionService:UnbindAction(MODORU_ACTION)
			ContextActionService:UnbindAction(SHUTSUGEKI_HE_ACTION)
			return
		end
		ContextActionService:BindActionAtPriority(MODORU_ACTION, function(_, state, input)
			if state == Enum.UserInputState.Begin then
				InputLog.note(`戻る（{keyNameOf(input)}）`)
				modoru()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
		ContextActionService:BindActionAtPriority(SHUTSUGEKI_HE_ACTION, function(_, state, input)
			if state == Enum.UserInputState.Begin then
				InputLog.note(`出撃へ（{keyNameOf(input)}）`)
				shutsugekiHe()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonY)
	end

	-- 入口を出している間だけ、開く（Y）を割り当てる
	local hirakuBound = false
	local function bindHiraku(value: boolean)
		if value == hirakuBound then
			return
		end
		hirakuBound = value
		if not value then
			ContextActionService:UnbindAction(HIRAKU_ACTION)
			return
		end
		ContextActionService:BindActionAtPriority(HIRAKU_ACTION, function(_, state, input)
			if state == Enum.UserInputState.Begin then
				hiraku(keyNameOf(input))
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonY)
	end

	-- ゲームパッドのとき、最初のボタンを選ぶ。
	-- 入室直後に選ぶと、ゲームパッドをつないだままテストプレイを始めたときに Studio が落ちる。
	-- そのため、Ui.waitForSelectable で入室から決まった秒数たち、キャラクターが出るまで待ってから選ぶ。
	-- notBefore（time() の時刻）を渡すと、その時刻まで待つ（タイトル画面を閉じた直後）。待つ間に画面を閉じたら選ばない
	local selectToken = 0
	local function selectFirstButton(notBefore: number?)
		selectToken += 1
		local token = selectToken
		task.spawn(function()
			Ui.waitForSelectable(notBefore)
			if token ~= selectToken or not gui.screen.Enabled or Ui.inputKind() ~= "Gamepad" then
				return
			end
			if not GuiService.SelectedObject then
				GuiService.SelectedObject = firstButton()
			end
		end)
	end

	-- 画面を出す元の条件（ロビーのフェーズの待機中でない人で、タイトル画面を出しておらず、切符からの出撃を待つ間でもない）。
	-- 最新の PartyState の写しで決める。本人が閉じている間は、この条件でも画面を出さずに入口を出す（SentakuHiraki）
	local function shouldShow(): boolean
		local state = PartyClient.get()
		local me = PartyClient.me()
		return state ~= nil
			and state.phase == "Lobby"
			and me ~= nil
			and not me.waiting
			and not TitleController.isOpen()
			and not IdoClient.machi()
	end

	local wasVisible = false
	-- パネルの中に出した、サーバーを移れなかった文の番号（同じ文を出し直さない）
	local shippaiBan: number? = nil
	-- タイトル画面を出していたか（閉じた直後に開いたかを見分ける）
	local titleWasOpen = TitleController.isOpen()
	local function refresh()
		local state = PartyClient.get()
		local titleOpen = TitleController.isOpen()
		local hyoji = SentakuHiraki.miru(hiraki, shouldShow(), kumiChu())
		local visible = hyoji.gamen
		gui.screen.Enabled = visible
		bindMenu(visible)
		gui.iriguchi.Enabled = hyoji.iriguchi
		bindHiraku(hyoji.iriguchi)
		-- サーバーを移れなかった文は、この画面を出している間はパネルの中に出す（浮いた文は見出しに重なる）
		IdoClient.shiraseAzukaru(visible)
		if state and visible then
			for _, section in sections do
				section.update(state)
			end
			advancePending(state)
			gui.screen:SetAttribute("Dan", table.concat(SentakuDan.ichiran(danOf()), ","))
			local bun, ban, nokori = IdoClient.shippai()
			if bun and ban ~= shippaiBan then
				shippaiBan = ban
				-- 着いたサーバーが出撃を中止した後は、理由・今いる場所・帰還が移れなかった理由をスクロールしない帯に常設している
				-- （KikanSection。#190）。同じ文を、消える欄に重ねて出さない
				local josetsu = KobetsuKikan.dasu(
					workspace:GetAttribute(ShutsugekiIdo.SENTO_ATTRIBUTE) == true,
					state.phase,
					workspace:GetAttribute(ShutsugekiIdo.TOCHAKU_ATTRIBUTE)
				)
				if not josetsu then
					showShippai(bun, math.min(nokori, Config.Ido.ShippaiHyoji))
				end
			end
		end
		if visible and not wasVisible and Ui.inputKind() == "Gamepad" then
			-- タイトル画面を閉じた直後は、連打した A を受けないように少しあけてから選ぶ
			selectFirstButton(if titleWasOpen then time() + Ui.MENU_SWITCH_GUARD else nil)
		elseif not visible then
			selectToken += 1
			pending = nil
			local selected = GuiService.SelectedObject
			if selected and selected:IsDescendantOf(gui.screen) then
				GuiService.SelectedObject = nil
			end
			gui.message.Text = ""
			-- 出し直したときに、まだ残っている文を出せるように忘れる
			hideShippai()
			shippaiBan = nil
		end
		wasVisible = visible
		titleWasOpen = titleOpen
	end
	refreshNow = refresh

	PartyClient.changed:Connect(refresh)
	TitleController.changed:Connect(refresh)
	-- サーバーを移る間の読み込み表示が、移らずに終わったら（着いた先のあきらめと、移動の失敗）、出撃前の画面を出す（#187）
	IdoClient.changed:Connect(refresh)
	TokugiClient.changed:Connect(refresh)
	local rejected = remotes:WaitForChild("SelectionRejected") :: RemoteEvent
	rejected.OnClientEvent:Connect(function(reason: RemoteSchema.RejectReason)
		-- 画面を閉じた後に届いた拒否（出撃を続けて押した2回目の NotLobby など。出撃を受け付けた PartyState の後に届く）は、
		-- 出さず鳴らさない。届く順で画面を閉じる前に呼ばれることがあるので、画面の Enabled でなく最新の PartyState で決める
		if not shouldShow() or hiraki.tojita then
			return
		end
		pending = nil
		SoundPlayer.playUi("Cancel")
		if reason == "IdoShippai" and IdoClient.shippai() ~= nil then
			-- 移れなかった理由と今いる場所の文を出している。同じ欄を、同じ中身の拒否の文で書き換えない
			return
		end
		showMessage(RejectMessage.of(reason))
	end)
	Ui.onInputKindChanged(function(kind)
		if kind == "Gamepad" and gui.screen.Enabled and not GuiService.SelectedObject then
			selectFirstButton()
		end
	end)
	Ui.onSelectionMoved(gui.screen, function()
		SoundPlayer.playUi("Cursor")
	end)
	refresh()
end

return SelectionController
