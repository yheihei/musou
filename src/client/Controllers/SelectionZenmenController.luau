--!strict
-- 出撃前の画面（全画面の巻物。#603。本人が採用した案 2026-12-22）。ロビーのフェーズで、待機中でない人に出す。本番と Studio で
-- 同じものを出す。選択は Remotes で送り、受け付けるかはサーバーが決める。画面は届いた PartyState（PartyClient）だけを映し、
-- 先回りして変えない。拒否の理由は SelectionRejected で届き、下の帯の知らせに出す。
-- 窓と面は src/client/Selection の Maki で始まるモジュール。段の進み方と配置の計算は ReplicatedStorage.Shared.SentakuMaki。
--
-- - 段は「人数 → 戦場 → キャラ → 忍計 → 出撃」。今の段だけを大きく開き、決定で次へ進む。済んだ段は畳んだ面を押すと戻れ、
--   一度出撃まで進んだ後は、直した段の決定で出撃へ直接戻る。人数の段は募集の組のリーダーにだけあり（#604）、戦場はリーダーだけが
--   選ぶ。リーダーでない人はキャラから始まる
-- - 段は本人の画面だけが持つ（サーバーへ送らない）。画面を開いた時に、前回の選択が残っていれば出撃の段から始める（人数の段が
--   ある人は、いつも人数から始め、選択が残っていれば決定で出撃へ進む）。開いてから
--   まだ何も押していない間に届いた選択（保存や切符から戻った分）でも、始める段を決め直す
-- - タイトル画面（TitleController）を出している間と、切符からの出撃を待つ間（IdoClient.machi）は出さない
--   （後ろのボタンをゲームパッドで選べないように）
-- - 下の帯の左のボタンは、前の段があれば「戻る」、最初の段なら「閉じる」。B も同じ。人数・ステージ・キャラクターを選んで
--   いなくても閉じられる。募集の組（PartyState の jogen がある）にいる間の閉じるは Remotes.TaishutsuKumi を送る退出で、サーバーが
--   本人だけを組から抜けさせて、空の PartyState で画面が閉じる。主のパーティー（募集が無効のサーバーと戦闘のサーバー）では画面を
--   閉じるだけでサーバーへ何も送らず、所属・リーダー・人数・選択は変わらない。閉じている間は開き直す入口
--   （SelectionIriguchi.Hiraku「出撃の準備」。ゲームパッドは Y）を出し、戦闘から戻ったときと募集の組に入ったときは画面を
--   出し直す（#185 の PM判断 2026-11-13・11-14。出し分けは ReplicatedStorage.Shared.SentakuHiraki）。
--   閉じた直後（Ui.MENU_SWITCH_GUARD 秒）は入口を受けない
-- - ゲームパッドのときは、画面が開いたら最初のボタンを選ぶ（スティックと十字キーで移動、A で押す）。選べるのは今の段のボタンと、
--   下の帯の決定。Y（ShutsugekiHe）は決定、B（Modoru）は戻る。出撃の段では Y で出撃の面を選ぶ（押すのは A）。段が移ったら、
--   その段のボタンを選び直す。タイトル画面を閉じた直後は Ui.MENU_SWITCH_GUARD 秒あけ、A を離してから選ぶ
--   （連打と長押しで最初のボタンを押さないように）
-- - 人数・ステージ・キャラクターを本人が選んだら、その選択が届いたところで決定へフォーカスを移す（OKURU。本人 2026-12-23。#608）。
--   マウスで選んだ人も Enter で決定できる。断られた時・段が移った時・待つ間に別のボタンへ動かした時は移さない。
--   ゲームパッドのほかは札へフォーカスを移さず、段が移って決定を押せなければ外す。タッチは枠の動きだけを見せる
-- - 拒否の音は Cancel。ゲームパッドやキーの操作で選んでいるボタンが移ったら Cursor を鳴らす。
--   画面を閉じた後に届いた拒否（出撃を続けて押した2回目の NotLobby など）は、出さず鳴らさない
-- - 拒否の理由と、サーバーを移れなかった理由と今いる場所の文（IdoClient.shippai）は、下の帯の知らせに出す
--   （画面の上の浮いた文は幕に重なるので、IdoClient.shiraseAzukaru で隠す。出しておく秒は Config の Ido 節の ShippaiHyoji）。
--   着いたサーバーが出撃を中止した後は、帰還の欄（KikanSection）が同じ文を常設するので、知らせには出さない（#190）

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local InputMap = require(ReplicatedStorage.Shared.InputMap)
local KobetsuKikan = require(ReplicatedStorage.Shared.KobetsuKikan)
local RejectMessage = require(ReplicatedStorage.Shared.RejectMessage)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local SentakuHiraki = require(ReplicatedStorage.Shared.SentakuHiraki)
local SentakuMaki = require(ReplicatedStorage.Shared.SentakuMaki)
local ShutsugekiIdo = require(ReplicatedStorage.Shared.ShutsugekiIdo)
local SmallScreen = require(ReplicatedStorage.Shared.SmallScreen)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local TouchLayout = require(ReplicatedStorage.Shared.TouchLayout)
local GengoKanri = require(script.Parent.Parent.GengoKanri)
local FunnelShirase = require(script.Parent.Parent.FunnelShirase)
local InputLog = require(script.Parent.Parent.InputLog)
local MenuHint = require(script.Parent.Parent.MenuHint)
local IdoClient = require(script.Parent.Parent.IdoClient)
local PartyClient = require(script.Parent.Parent.PartyClient)
local Ui = require(script.Parent.Parent.Ui)
local TitleController = require(script.Parent.TitleController)
local SelectionFolder = script.Parent.Parent:WaitForChild("Selection")
local MakiMado = require(SelectionFolder:WaitForChild("MakiMado"))
local SectionKit = require(SelectionFolder:WaitForChild("SectionKit"))

local SelectionZenmenController = {}

-- 戻る（B）と決定（Y）の操作の名前
local MODORU_ACTION = "SelectionModoru"
local KETTEI_ACTION = "SelectionKettei"
-- 閉じた画面を開き直す入口（Y）の操作の名前と、入口のボタンの大きさ・画面の端からの余白・上の部品とあける間（ピクセル）。
-- 置き場所は、PC は右上の撃破数の下、小さい画面は右上（SmallScreen.lobbyOf の panel の右上）
local HIRAKU_ACTION = "SelectionHiraku"
local IRIGUCHI_WIDTH = 200
local IRIGUCHI_HEIGHT = 44
local IRIGUCHI_GAP = 12
local MARGIN = 16
-- 入口を画面の上の端から下げる高さ（大きい画面と小さい画面。前の右寄せのパネルの見出しの高さで、入口の場所を変えずに残した）
local HEADER_HEIGHT = 40
local SMALL_HEADER_HEIGHT = 36

-- 選んだら決定へフォーカスを移す選択（Remotes の名前）と、届いた選択がその値になったか
local OKURU: { [string]: (state: RemoteSchema.PartyState, atai: unknown) -> boolean } = {
	SetKumiJogen = function(state, atai)
		return state.jogen == atai
	end,
	SelectStage = function(state, atai)
		return state.stage == atai
	end,
	SelectCharacter = function(state, atai)
		local me = SectionKit.me(state)
		return me ~= nil and me.character == atai
	end,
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

	-- 窓（後で作る）。面が呼ぶ知らせは、窓ができてから出す
	local mado: MakiMado.Mado? = nil
	local function showMessage(text: string, seconds: number?)
		if mado then
			mado.shirase(text, seconds)
		end
	end

	-- 今の段（画面を出していない間は nil）と、画面を開いてから本人が何か押したか
	local dan: SentakuMaki.Dan? = nil
	local osita = false
	-- 選んだ札を押した時（後で決める）
	local okuruMachi: (remoteName: string, atai: unknown) -> () = function() end

	local context: SectionKit.Context = {
		send = function(remoteName: string, ...: any)
			osita = true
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
				okuruMachi(remoteName, (...))
			end
		end,
		notify = function(text: string)
			showMessage(text)
		end,
	}

	local hirakuMen: (saki: number) -> () = function() end
	local gamen = MakiMado.build(context, function(saki)
		hirakuMen(saki)
	end)
	mado = gamen

	-- 入口を置く
	local function okuIriguchi()
		if Ui.isSmallScreen() then
			local size = Ui.safeAreaSize()
			local rect = SmallScreen.lobbyOf(size.X, size.Y).panel
			hirakuButton.Position = UDim2.fromOffset(rect.x + rect.width, rect.y + SMALL_HEADER_HEIGHT + IRIGUCHI_GAP)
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
			top = math.max(top, MARGIN + HEADER_HEIGHT + IRIGUCHI_GAP)
			hirakuButton.Position = UDim2.new(1, -MARGIN, 0, top)
		end
	end

	-- 今の選択と段を描く
	local function egaku(ugoku: boolean)
		local state = PartyClient.get()
		if state and dan and gamen.screen.Enabled then
			gamen.egaku(state, dan, ugoku)
		end
	end
	Ui.onSafeAreaChanged(function()
		egaku(false)
		okuIriguchi()
	end)
	Ui.onTouchLayoutChanged(okuIriguchi)
	okuIriguchi()
	-- 「公開ロビーへ戻る」が出た時・消えた時に組み直す（1 コマに 1 回にまとめる）
	local yotei = false
	gamen.onKikanKawatta(function()
		if yotei then
			return
		end
		yotei = true
		task.defer(function()
			yotei = false
			egaku(false)
		end)
	end)

	-- ゲームパッドで選ぶボタンを移す。ゲームパッドで、この画面のボタンを選んでいるか何も選んでいないときだけ。
	-- 入室直後（Ui.canSelectNow でない間）は選ばない（Studio が落ちるのを避ける）
	-- ゲームパッドのほかは札を選ばず、押せる決定を選んでいる時だけ残す（マウスで選んだ人の Enter）
	local function focusTo(button: GuiObject?)
		local selected = GuiService.SelectedObject
		if selected and not selected:IsDescendantOf(gamen.screen) then
			return
		end
		if Ui.inputKind() ~= "Gamepad" then
			if
				selected and not (selected == gamen.kettei and selected.Selectable and SectionKit.isVisible(selected))
			then
				GuiService.SelectedObject = nil
			end
			return
		end
		if not button or not gamen.screen.Enabled or not Ui.canSelectNow() then
			return
		end
		GuiService.SelectedObject = button
	end

	-- 本人が押して、届くのを待っている選択。moto は押した時にフォーカスのあったボタン
	local okuri: { remote: string, atai: unknown, moto: GuiObject? }? = nil
	-- 待っている選択が届いていたら、決定へフォーカスを移す
	local function okuruKettei()
		local machi = okuri
		local state = PartyClient.get()
		if not machi or not state or not OKURU[machi.remote](state, machi.atai) then
			return
		end
		task.spawn(function()
			-- 札を押した A を離すまで待つ（同じ A で決定まで押さないように）
			Ui.waitForSelectable()
			if okuri ~= machi then
				return
			end
			okuri = nil
			local kettei = gamen.kettei
			if
				not dan
				or not (kettei.Selectable and SectionKit.isVisible(kettei))
				or GuiService.SelectedObject ~= machi.moto
			then
				return
			end
			if Ui.inputKind() ~= "Touch" then
				GuiService.SelectedObject = kettei
			end
			gamen.nerau(dan.ima)
		end)
	end
	function okuruMachi(remoteName: string, atai: unknown)
		if OKURU[remoteName] then
			okuri = { remote = remoteName, atai = atai, moto = GuiService.SelectedObject }
			-- 選んであるものをもう一度押した時は、もう届いている
			okuruKettei()
		end
	end

	-- 段 saki へ移る
	local function utsuru(saki: number)
		if not dan then
			return
		end
		osita = true
		local tsugi = SentakuMaki.utsuru(dan, saki)
		dan = tsugi
		okuri = nil
		gamen.kesu()
		egaku(true)
		focusTo(gamen.saisho(tsugi.ima))
	end

	-- 畳んだ面を押した
	function hirakuMen(saki: number)
		local state = PartyClient.get()
		if not state or not dan then
			return
		end
		local yosu = MakiMado.yosuOf(state)
		if SentakuMaki.hirakeruKa(dan, saki, yosu) then
			SoundPlayer.playUi("Confirm")
			utsuru(saki)
		elseif saki < SentakuMaki.saishoOf(yosu) then
			SoundPlayer.playUi("Cancel")
			showMessage(RejectMessage.of("NotLeader"))
		end
	end

	-- 決定。次の段へ進む。出撃の段では、ゲームパッドで出撃の面を選ぶだけ（押すのは A）
	local function kettei(naniDe: string)
		local state = PartyClient.get()
		if not state or not dan then
			return
		end
		if dan.ima == SentakuMaki.SHUTSUGEKI or gamen.kakushi() then
			focusTo(gamen.saisho(dan.ima))
			return
		end
		local saki = SentakuMaki.tsugiOf(dan, MakiMado.yosuOf(state))
		InputLog.note(`決定（{naniDe}）`)
		if saki then
			SoundPlayer.playUi("Confirm")
			utsuru(saki)
		else
			SoundPlayer.playUi("Cancel")
		end
	end

	-- 募集の組にいるか（PartyState の jogen がある）
	local function kumiChu(): boolean
		local state = PartyClient.get()
		return state ~= nil and state.jogen ~= nil
	end

	-- 本人が閉じたかの覚えと、画面を出し直す関数（後で決める）
	local hiraki = SentakuHiraki.new()
	-- 閉じた時刻。直後の入口の操作は受けない（続けて押した分で開き直さない）
	local tojitaAt = 0
	local refreshNow: () -> () = function() end

	-- 閉じる（最初の段の「閉じる」と B）。募集の組にいる間は退出で、サーバーが本人だけを抜けさせ、空の PartyState が届いて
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

	-- 戻る。前の段が無ければ閉じる
	local function modoru(naniDe: string)
		local state = PartyClient.get()
		if not state or not dan then
			return
		end
		local saki = SentakuMaki.maeOf(dan, MakiMado.yosuOf(state))
		-- 巻物を出していない間（出撃を中止した後）は、段が無いので閉じる
		SoundPlayer.playUi("Cancel")
		if saki and not gamen.kakushi() then
			InputLog.note(`戻る（{naniDe}）`)
			utsuru(saki)
		else
			tojiru(naniDe)
		end
	end
	gamen.modoru.Activated:Connect(function()
		modoru("ボタン")
	end)
	gamen.kettei.Activated:Connect(function()
		kettei("ボタン")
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

	-- 操作 name を、値 value の間だけ割り当てる
	local bound: { [string]: boolean } = {}
	local function wariate(value: boolean, name: string, key: Enum.KeyCode, action: (naniDe: string) -> ())
		if value == (bound[name] == true) then
			return
		end
		bound[name] = value
		if not value then
			ContextActionService:UnbindAction(name)
			return
		end
		ContextActionService:BindActionAtPriority(name, function(_, state, input)
			if state == Enum.UserInputState.Begin then
				action(keyNameOf(input))
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, key)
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
			if not GuiService.SelectedObject and dan then
				GuiService.SelectedObject = gamen.saisho(dan.ima)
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

	-- 段を、届いた選択に合わせる。段が変わったら true
	local function awaseru(state: RemoteSchema.PartyState): boolean
		local yosu = MakiMado.yosuOf(state)
		local mae = dan
		local ato = if mae and osita then SentakuMaki.awaseru(mae, yosu) else SentakuMaki.hajimeOf(yosu)
		dan = ato
		return mae ~= nil and mae.ima ~= ato.ima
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
		wariate(visible, MODORU_ACTION, Enum.KeyCode.ButtonB, modoru)
		wariate(visible, KETTEI_ACTION, Enum.KeyCode.ButtonY, kettei)
		iriguchi.Enabled = hyoji.iriguchi
		wariate(hyoji.iriguchi, HIRAKU_ACTION, Enum.KeyCode.ButtonY, hiraku)
		-- サーバーを移れなかった文は、この画面を出している間は知らせに出す（浮いた文は幕の上に重なる）
		IdoClient.shiraseAzukaru(visible)
		if visible and not wasVisible then
			dan = nil
			osita = false
			-- ファネルの記録（#441）。出撃の準備の画面が出た
			FunnelShirase.shiraseru("Junbi")
		end
		if state and visible then
			local utsutta = awaseru(state)
			egaku(utsutta)
			if utsutta then
				okuri = nil
			end
			okuruKettei()
			-- 段が変わったか、選んでいたボタンが消えたか選べなくなったら、今の段のボタンを選び直す
			local selected = GuiService.SelectedObject
			if
				wasVisible
				and dan
				and (
					utsutta
					or selected == nil
					or (
						selected:IsDescendantOf(gamen.screen)
						and not (selected.Selectable and SectionKit.isVisible(selected))
					)
				)
			then
				focusTo(gamen.saisho(dan.ima))
			end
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
			dan = nil
			okuri = nil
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
	local rejected = remotes:WaitForChild("SelectionRejected") :: RemoteEvent
	rejected.OnClientEvent:Connect(function(reason: RemoteSchema.RejectReason)
		okuri = nil
		-- 画面を閉じた後に届いた拒否（出撃を続けて押した2回目の NotLobby など。出撃を受け付けた PartyState の後に届く）は、
		-- 出さず鳴らさない。届く順で画面を閉じる前に呼ばれることがあるので、画面の Enabled でなく最新の PartyState で決める
		if not shouldShow() or hiraki.tojita then
			return
		end
		SoundPlayer.playUi("Cancel")
		if reason == "IdoShippai" and IdoClient.shippai() ~= nil then
			-- 移れなかった理由と今いる場所の文を出している。同じ知らせを、同じ中身の拒否の文で書き換えない
			return
		end
		showMessage(RejectMessage.of(reason))
	end)
	Ui.onInputKindChanged(function(kind)
		egaku(false)
		if kind == "Touch" then
			focusTo(nil)
		end
		if kind == "Gamepad" and gamen.screen.Enabled and not GuiService.SelectedObject then
			selectFirstButton()
		end
	end)
	Ui.onSelectionMoved(gamen.screen, function()
		SoundPlayer.playUi("Cursor")
	end)
	-- 言語が変わったら、今の状態で面の文を書き直す
	GengoKanri.onKawatta(refresh)
	refresh()
end

return SelectionZenmenController
