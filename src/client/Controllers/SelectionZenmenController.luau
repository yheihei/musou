--!strict
-- 出撃前の画面（全画面の配置。#185 の v2。本人が採用した案 2026-11-13）。ロビーのフェーズで、待機中でない人に出す。
-- 出撃前の画面はこれ 1 つで、本番と Studio で同じものを出す（旗と、前の右寄せのパネルは #242 で消した）。
-- 選択は Remotes で送り、受け付けるかはサーバーが決める。画面は届いた PartyState（PartyClient）だけを映し、
-- 先回りして変えない。拒否の理由は SelectionRejected で届き、下の帯の知らせに出す。
-- 窓と欄は src/client/Selection の Zenmen で始まるモジュール。
--
-- - 画面は幕で全体を覆い、3 列（人数と組の枠・ストーリーとステージ・キャラクターと秘計）か、狭い画面ではタブ 3 つで出す
--   （ZenmenMado）。左上の「出撃の準備」の見出し・奥義の説明・熟練度の表記・特技の欄は出さない
-- - タイトル画面（TitleController）を出している間と、切符からの出撃を待つ間（IdoClient.machi）は出さない
--   （後ろのボタンをゲームパッドで選べないように）
-- - 右上の ×・下の帯のキャンセル・最上位の B は同じ「閉じる」。人数・ステージ・キャラクターを選んでいなくても閉じられる。
--   募集の組（PartyState の jogen がある）にいる間は Remotes.TaishutsuKumi を送る退出で、サーバーが本人だけを組から
--   抜けさせて、空の PartyState で画面が閉じる。主のパーティー（募集が無効のサーバーと戦闘のサーバー）では画面を閉じるだけで
--   サーバーへ何も送らず、所属・リーダー・人数・選択は変わらない。閉じている間は開き直す入口
--   （SelectionIriguchi.Hiraku「出撃の準備」。ゲームパッドは Y）を出し、戦闘から戻ったときと募集の組に入ったときは画面を
--   出し直す（#185 の PM判断 2026-11-13・11-14。出し分けは ReplicatedStorage.Shared.SentakuHiraki）。
--   閉じた直後（Ui.MENU_SWITCH_GUARD 秒）は入口を受けない
-- - 特技ツリーの入口（Zenmen.Tokugi）は出さない（#150 の 2026-11-16 の PM判断）
-- - ゲームパッドのときは、画面が開いたら最初のボタンを選ぶ（スティックと十字キーで移動、A で決定）。
--   タイトル画面を閉じた直後は Ui.MENU_SWITCH_GUARD 秒あけ、A を離してから選ぶ（連打と長押しで最初のボタンを押さないように）
-- - ゲームパッドの段は、公開ロビーへ戻る → （人数）→ ストーリー → ステージ → キャラクター → 秘計 → 出撃。
--   かっこの段は進むときと戻るときに飛ばす（順の決まりは ReplicatedStorage.Shared.SentakuDan）。決定して選択が通ったら
--   次の段へ進め、B（InputMap の Modoru）で前の段へ戻し、Y（ShutsugekiHe）で出撃ボタンへ移す。どちらも出している間だけ
--   割り当てる（#131）。タブの配置では、選ぶ前にその段のタブへ切り替える
-- - 拒否の音は Cancel。ゲームパッドやキーの操作で選んでいるボタンが移ったら Cursor を鳴らす。
--   画面を閉じた後に届いた拒否（出撃を続けて押した2回目の NotLobby など）は、出さず鳴らさない
-- - 拒否の理由と、サーバーを移れなかった理由と今いる場所の文（IdoClient.shippai）は、下の帯の上の知らせに出す
--   （画面の上の浮いた文は幕に重なるので、IdoClient.shiraseAzukaru で隠す。出しておく秒は Config の Ido 節の ShippaiHyoji）。
--   着いたサーバーが出撃を中止した後は、帰還の欄（KikanSection）が同じ文を常設するので、知らせには出さない（#190）
-- - 幕の下に隠れる左上の非公式の表記（NoticeController）は、出している間は消し（Player の Attribute の
--   SentakuZenmenHiraki）、同じ表記を下の帯に出す（ZenmenObi）
-- - 確認用に、今ゲームパッドで移れる段の名前（上から順）を ScreenGui の Attribute の Dan にコンマ区切りで置く

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local InputMap = require(ReplicatedStorage.Shared.InputMap)
local KobetsuKikan = require(ReplicatedStorage.Shared.KobetsuKikan)
local RejectMessage = require(ReplicatedStorage.Shared.RejectMessage)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local SentakuDan = require(ReplicatedStorage.Shared.SentakuDan)
local SentakuHiraki = require(ReplicatedStorage.Shared.SentakuHiraki)
local SentakuZenmen = require(ReplicatedStorage.Shared.SentakuZenmen)
local ShutsugekiIdo = require(ReplicatedStorage.Shared.ShutsugekiIdo)
local SmallScreen = require(ReplicatedStorage.Shared.SmallScreen)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local TouchLayout = require(ReplicatedStorage.Shared.TouchLayout)
local GengoKanri = require(script.Parent.Parent.GengoKanri)
local InputLog = require(script.Parent.Parent.InputLog)
local MenuHint = require(script.Parent.Parent.MenuHint)
local IdoClient = require(script.Parent.Parent.IdoClient)
local PartyClient = require(script.Parent.Parent.PartyClient)
local TokugiClient = require(script.Parent.Parent.TokugiClient)
local Ui = require(script.Parent.Parent.Ui)
local TitleController = require(script.Parent.TitleController)
local SelectionFolder = script.Parent.Parent:WaitForChild("Selection")
local SectionKit = require(SelectionFolder:WaitForChild("SectionKit"))
local KikanSection = require(SelectionFolder:WaitForChild("KikanSection"))
local ZenmenCharacter = require(SelectionFolder:WaitForChild("ZenmenCharacter"))
local ZenmenHikei = require(SelectionFolder:WaitForChild("ZenmenHikei"))
local ZenmenMado = require(SelectionFolder:WaitForChild("ZenmenMado"))
local ZenmenNinzu = require(SelectionFolder:WaitForChild("ZenmenNinzu"))
local ZenmenObi = require(SelectionFolder:WaitForChild("ZenmenObi"))
local ZenmenStage = require(SelectionFolder:WaitForChild("ZenmenStage"))

local SelectionZenmenController = {}

-- 決定して送った選択が通るのを待つ秒数の上限（過ぎたら次の欄へ進めない）
local PENDING_TIME = 3
-- 戻る（B）と出撃へ（Y）の操作の名前
local MODORU_ACTION = "SelectionModoru"
local SHUTSUGEKI_HE_ACTION = "SelectionShutsugekiHe"
-- 閉じた画面を開き直す入口（Y）の操作の名前と、入口のボタンの大きさ・画面の端からの余白・上の部品とあける間（ピクセル）。
-- 置き場所は、PC は右上の撃破数の下、小さい画面は右上（SmallScreen.lobbyOf の panel の右上）で、× の下端より下にする
local HIRAKU_ACTION = "SelectionHiraku"
local IRIGUCHI_WIDTH = 200
local IRIGUCHI_HEIGHT = 44
local IRIGUCHI_GAP = 12
local MARGIN = 16
-- 入口を画面の上の端から下げる高さ（大きい画面と小さい画面。前の右寄せのパネルの見出しの高さで、入口の場所を変えずに残した）
local HEADER_HEIGHT = 40
local SMALL_HEADER_HEIGHT = 36

-- 決定して送り、通るのを待っている選択。step は段の名前
type Pending = {
	step: string,
	done: (state: RemoteSchema.PartyState) -> boolean,
	at: number,
}

-- 押した入力の KeyCode の名前（記録用）
local function keyNameOf(input: InputObject?): string
	return if input then input.KeyCode.Name else "?"
end

function SelectionZenmenController.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")

	-- 閉じた画面を開き直す入口。ゲームパッドでは選ばせない（Y で開く。ロビーを歩く操作を取らない）
	local hirakuButton = Ui.button({
		Name = "Hiraku",
		AnchorPoint = Vector2.new(1, 0),
		Size = UDim2.fromOffset(IRIGUCHI_WIDTH, IRIGUCHI_HEIGHT),
		Font = Ui.Font.Heavy,
		TextSize = Ui.TextSize.Body,
		Text = "",
		Selectable = false,
	})
	MenuHint.decorate(hirakuButton, { binding = InputMap.ShutsugekiHe, text = "Selection.Iriguchi.Hiraku" })
	local iriguchi = Ui.screenGui("SelectionIriguchi", Ui.Layer.Selection, { hirakuButton })
	iriguchi.Enabled = false

	-- 窓（後で作る）。欄が呼ぶ知らせは、窓ができてから出す
	local mado: ZenmenMado.Mado? = nil
	local function showMessage(text: string, seconds: number?)
		if mado then
			mado.shirase(text, seconds)
		end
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
		notify = function(text: string)
			showMessage(text)
		end,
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

	-- 閉じる（後で決める。下の帯のキャンセルが呼ぶ）
	local tojiruNow: (naniDe: string) -> () = function(_naniDe: string) end

	local kikan = KikanSection.build(context)
	local ninzu = ZenmenNinzu.build(context)
	local stage = ZenmenStage.build(context)
	local character = ZenmenCharacter.build(context)
	local hikei = ZenmenHikei.build(context)
	local obi = ZenmenObi.build(context, function()
		tojiruNow("キャンセル")
	end)
	local gamen = ZenmenMado.build({
		ninzu = ninzu,
		stage = stage,
		character = character,
		hikei = hikei,
		obi = obi,
		kikan = kikan,
	})
	mado = gamen
	-- 特技ツリーの入口は出さない（#150 の 2026-11-16 の PM判断。ZenmenMado がボタンを隠す）

	-- PartyState を映す欄と、画面を開いたときに最初に選ぶボタンを探す順
	local sections: { SectionKit.Section } = { kikan, ninzu, stage, character, hikei, obi }

	-- 段を上から順に並べたもの
	local steps: { SectionKit.Step } = {}
	local function tasu(list: { SectionKit.Step })
		for _, step in list do
			table.insert(steps, step)
		end
	end
	tasu(kikan.steps)
	tasu(ninzu.steps)
	tasu(stage.steps)
	tasu(character.steps)
	tasu(hikei.steps)
	tasu(obi.steps)

	-- 入口を置く。× の下端より下（× と同じ場所だと、続けて押した 2 回目で開き直す）
	local function okuIriguchi()
		local shita = gamen.tojiruShita() + IRIGUCHI_GAP
		if Ui.isSmallScreen() then
			local size = Ui.safeAreaSize()
			local rect = SmallScreen.lobbyOf(size.X, size.Y).panel
			local top = math.max(rect.y + SMALL_HEADER_HEIGHT + IRIGUCHI_GAP, shita)
			hirakuButton.Position = UDim2.fromOffset(rect.x + rect.width, top)
		else
			-- PC の撃破数を右上に出している窓では、その下へ下げる（ロビーではミニマップを出さないので空いている）
			local top = MARGIN
			if not Ui.touchLayout().active then
				local size = Ui.realSafeAreaSize()
				local place = TouchLayout.pcGekihasuOf(size.X, size.Y, Ui.topbar())
				if place.migiue then
					top = math.max(MARGIN, place.rect.y + place.rect.height + IRIGUCHI_GAP)
				end
			end
			top = math.max(top, MARGIN + HEADER_HEIGHT + IRIGUCHI_GAP, shita)
			hirakuButton.Position = UDim2.new(1, -MARGIN, 0, top)
		end
	end
	local function narabu()
		gamen.narabu()
		okuIriguchi()
	end
	Ui.onSafeAreaChanged(narabu)
	Ui.onTouchLayoutChanged(function()
		okuIriguchi()
	end)
	okuIriguchi()

	local function firstButton(): GuiObject?
		for _, section in sections do
			local button = section.firstButton()
			if button then
				return button
			end
		end
		return nil
	end

	-- 今選んでいるボタンの段の番号。この画面のボタンを選んでいなければ nil
	local function currentStep(): number?
		local selected = GuiService.SelectedObject
		if not selected or not selected:IsDescendantOf(gamen.screen) then
			return nil
		end
		for index, step in steps do
			if step.owns(selected) then
				return index
			end
		end
		-- タブを選んでいる間は、そのタブの最初の段にいるものとする（B で閉じずに、前の段へ戻す）
		local tabDan = gamen.tabDan(selected)
		if tabDan then
			for index, step in steps do
				if step.name == tabDan then
					return index
				end
			end
		end
		return nil
	end

	-- 段の今の様子（選べるボタンがあるか）。順の決まりは SentakuDan
	local function danOf(): { SentakuDan.Dan }
		local list: { SentakuDan.Dan } = {}
		for index, step in steps do
			-- 飛ばす欄のボタンは引かない
			list[index] = {
				name = step.name,
				optional = step.optional,
				aru = not step.optional and step.focus() ~= nil,
			}
		end
		return list
	end

	-- from の番号から direction（1 か -1）の向きにたどり、選ぶボタンのある最初の段のボタン。飛ばす欄は飛ばす
	local function stepButton(from: number, direction: number): GuiObject?
		local index = SentakuDan.tsugi(danOf(), from, direction)
		local step = if index then steps[index] else nil
		return if step then step.focus() else nil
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
	-- 入室直後（Ui.canSelectNow でない間）は選ばない（Studio が落ちるのを避ける）。
	-- タブの配置では、先にそのボタンのある欄のタブへ切り替える
	local function focusTo(button: GuiObject?)
		if not button or Ui.inputKind() ~= "Gamepad" or not gamen.screen.Enabled or not Ui.canSelectNow() then
			return
		end
		local selected = GuiService.SelectedObject
		if selected and not selected:IsDescendantOf(gamen.screen) then
			return
		end
		gamen.miseru(button)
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

	-- 閉じる（×・キャンセル・最上位の戻る）。募集の組にいる間は退出で、サーバーが本人だけを抜けさせ、空の PartyState が届いて
	-- 画面が閉じる（続けて押した分は、サーバーが組にいない人の分として捨てる）。主のパーティーでは画面を閉じるだけで、
	-- サーバーへ何も送らない
	local function tojiru(naniDe: string)
		if not gamen.screen.Enabled then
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
	tojiruNow = tojiru
	gamen.tojiru.Activated:Connect(function()
		tojiru("×")
	end)

	-- 閉じた画面を、入口から開き直す
	local function hiraku(naniDe: string)
		if not iriguchi.Enabled or os.clock() - tojitaAt < Ui.MENU_SWITCH_GUARD then
			return
		end
		InputLog.note(`出撃の準備を開く（{naniDe}）`)
		SentakuHiraki.hiraku(hiraki)
		refreshNow()
	end
	hirakuButton.Activated:Connect(function()
		hiraku("ボタン")
	end)

	-- 戻る（B）。選ぶボタンを前の段へ戻す。戻る先の段が無ければ（いちばん上の段か、この画面の段のボタンを選んでいない）閉じる。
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

	-- 戻ると出撃へを、画面を出している間だけ割り当てる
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
			if token ~= selectToken or not gamen.screen.Enabled or Ui.inputKind() ~= "Gamepad" then
				return
			end
			if not GuiService.SelectedObject then
				local button = firstButton()
				if button then
					gamen.miseru(button)
				end
				GuiService.SelectedObject = button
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
	-- 知らせに出した、サーバーを移れなかった文の番号（同じ文を出し直さない）
	local shippaiBan: number? = nil
	-- タイトル画面を出していたか（閉じた直後に開いたかを見分ける）
	local titleWasOpen = TitleController.isOpen()
	local function refresh()
		local state = PartyClient.get()
		local titleOpen = TitleController.isOpen()
		local hyoji = SentakuHiraki.miru(hiraki, shouldShow(), kumiChu())
		local visible = hyoji.gamen
		gamen.screen.Enabled = visible
		-- 幕の下に隠れる左上の非公式の表記を消す（同じ表記を下の帯に出している）
		Players.LocalPlayer:SetAttribute(SentakuZenmen.HIRAKI_ATTRIBUTE, if visible then true else nil)
		bindMenu(visible)
		iriguchi.Enabled = hyoji.iriguchi
		bindHiraku(hyoji.iriguchi)
		-- サーバーを移れなかった文は、この画面を出している間は知らせに出す（浮いた文は幕の上に重なる）
		IdoClient.shiraseAzukaru(visible)
		if visible and not wasVisible then
			-- 出していない間に変わった画面の大きさに合わせる
			narabu()
		end
		if state and visible then
			for _, section in sections do
				section.update(state)
			end
			gamen.update(state)
			advancePending(state)
			gamen.screen:SetAttribute("Dan", table.concat(SentakuDan.ichiran(danOf()), ","))
			local bun, ban, nokori = IdoClient.shippai()
			if bun and ban ~= shippaiBan then
				shippaiBan = ban
				-- 着いたサーバーが出撃を中止した後は、理由・今いる場所・帰還が移れなかった理由を常設している
				-- （KikanSection。#190）。同じ文を、消える知らせに重ねて出さない
				local josetsu = KobetsuKikan.dasu(
					workspace:GetAttribute(ShutsugekiIdo.SENTO_ATTRIBUTE) == true,
					state.phase,
					workspace:GetAttribute(ShutsugekiIdo.TOCHAKU_ATTRIBUTE)
				)
				if not josetsu then
					showMessage(bun, math.min(nokori, Config.Ido.ShippaiHyoji))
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
			if selected and selected:IsDescendantOf(gamen.screen) then
				GuiService.SelectedObject = nil
			end
			gamen.kesu()
			-- 出し直したときに、まだ残っている文を出せるように忘れる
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
			-- 移れなかった理由と今いる場所の文を出している。同じ知らせを、同じ中身の拒否の文で書き換えない
			return
		end
		showMessage(RejectMessage.of(reason))
	end)
	Ui.onInputKindChanged(function(kind)
		if kind == "Gamepad" and gamen.screen.Enabled and not GuiService.SelectedObject then
			selectFirstButton()
		end
	end)
	Ui.onSelectionMoved(gamen.screen, function()
		SoundPlayer.playUi("Cursor")
	end)
	-- 言語が変わったら、今の状態で欄の文を書き直す
	GengoKanri.onKawatta(refresh)
	refresh()
end

return SelectionZenmenController
