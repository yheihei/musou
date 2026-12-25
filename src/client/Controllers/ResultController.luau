--!strict
-- ステージの結果の画面（#636 の PM判断 2026-12-25 で作り直した）。Remotes.StageResult を受けて KekkaGamen に書かせ、順に出す。
-- ここは、いつ出していつ閉じるか、残りを飛ばす入力、次の行動（ロビーへ戻る）の押し方だけを持つ。見た目と出すものは KekkaGamen、
-- 並びと時刻は ReplicatedStorage.Shared.KekkaNarabi、文は ReplicatedStorage.Shared.ResultMessage、値は Config.luau の Kekka 節。
-- 評価の印「天・地・人」はサーバーが決めて結果に載せる（ReplicatedStorage.Shared.Hyoka）。
--
-- - 出すのは StageResult を受けた人（出撃して残っているメンバー）だけ。待機中の人には届かないので出さない
-- - StageResult と PartyState（PartyClient）は届く順が決まっていない。両方がそろってから開き、開いた時から流す。フェーズが
--   リザルトでなくなったら閉じ、受けた結果を捨てる。出している間に次の結果が届いたら、始めから流し直す
-- - 流している間は、最初の入力（クリック・タップ・決定・スキップのキー）で残りをすぐ出す。画面全体の覆いと入力の割り当てで
--   受けるので、同じ押しが下のボタンに届かない。飛ばした後も Ui.MENU_SWITCH_GUARD 秒は受け続け、続けて押した分も捨てる
-- - 言語（GengoKanri）と進行の保存の失敗（Progress.MIHOZON_ATTRIBUTE。開放した戦の見出しの「（未保存）」。#150）が変わったら、
--   受けた結果を書き直す（流し直さない）
-- - 次の行動はリーダーだけが選び、Remotes.ReturnToLobby を送る。ボタンは勝敗どちらも「ロビーへ戻る」だけ（「もう一度挑む」は
--   本人の指示で 2026-12-17 に外した）。ほかの人には待ちの文を出す。リーダーかは PartyState が届くたびに確かめ直す（途中で
--   リーダーが抜けたら、次のリーダーにボタンを出す）。受け付けるかはサーバーが決める
-- - 押したらボタンを止めて二重に送らない。PENDING_TIME 秒たってもリザルトのままなら（受け付けられなかったら）戻す。
--   戦闘のサーバーからの帰還は、押した直後からサーバーを移る間の読み込み表示（IdoClient）が出る。その間は戻さず、
--   読み込み表示が移らずに終わったら戻す（#187）
-- - ゲームパッドのときは、出し終わったらボタンを選ぶ。押したら選択を外し、ロビーに戻ったときに出撃前の画面が最初のボタンを
--   選べるようにする
-- - 押した音は Confirm。ゲームパッドやキーの操作で選んでいるボタンが移ったら Cursor を鳴らす

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local InputMap = require(ReplicatedStorage.Shared.InputMap)
local Progress = require(ReplicatedStorage.Shared.Progress)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local ResultMessage = require(ReplicatedStorage.Shared.ResultMessage)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local GengoKanri = require(script.Parent.Parent.GengoKanri)
local IdoClient = require(script.Parent.Parent.IdoClient)
local KekkaGamen = require(script.Parent.Parent.KekkaGamen)
local PartyClient = require(script.Parent.Parent.PartyClient)
local Ui = require(script.Parent.Parent.Ui)

local ResultController = {}

-- 残りを飛ばす操作の名前
local TOBASU = "KekkaTobasu"
-- 押した後、フェーズが変わらなければボタンを戻すまでの秒数
local PENDING_TIME = 3
-- ゲームパッドで最初のボタンを選ぶまでの、画面を開いてからの秒数（戦闘中に押していた A で押してしまわないように）
local SELECT_AFTER_OPEN = 1

-- PartyState の中のリーダーの名前。リーダーがいないか、メンバーに見つからなければ nil
local function leaderNameOf(state: RemoteSchema.PartyState): string?
	for _, member in state.members do
		if member.userId == state.leader then
			return member.name
		end
	end
	return nil
end

-- 残りを飛ばすキー。決定（タイトル画面の「はじめる」と同じ割り当て）と、イベントシーンのスキップ
local function tobasuKeys(): { Enum.KeyCode }
	local keys: { Enum.KeyCode } = {}
	for _, operation in { InputMap.Hajimeru, InputMap.Skip } do
		for _, list in { operation.keyboard, operation.gamepad } do
			for _, input in list do
				local kind, name = InputMap.parse(input)
				if kind == "KeyCode" and name then
					local ok, value = pcall(function(): any
						return (Enum.KeyCode :: any)[name]
					end)
					if ok and value then
						table.insert(keys, value)
					end
				end
			end
		end
	end
	return keys
end

function ResultController.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local resultRemote = remotes:WaitForChild("StageResult") :: RemoteEvent
	local returnRemote = remotes:WaitForChild("ReturnToLobby") :: RemoteEvent
	local player = Players.LocalPlayer

	-- 受けた結果。フェーズがリザルトでなくなったら捨てる
	local result: RemoteSchema.StageResult? = nil
	local isLeader = false
	-- リーダー以外に出す待ちの文
	local machi = ""
	-- ボタンを押して、フェーズが変わるのを待っているか
	local pending = false
	local pendingToken = 0
	-- 画面を開いた時刻と、ボタンを押してよくなる時刻（time()）
	local openedAt = 0
	local oseruAt = 0
	local wasVisible = false
	local selectToken = 0
	local ukeToken = 0

	-- 出し終わった時の動き（下で決める）
	local owatta: (tobashita: boolean) -> () = function() end
	local gamen = KekkaGamen.build(function(tobashita: boolean)
		owatta(tobashita)
	end)
	local keys = tobasuKeys()

	-- 流している間、どこを押しても残りをすぐ出すように受ける
	local function ukeru()
		ukeToken += 1
		gamen.ooi.Visible = true
		-- 受けている間に次の結果が届いた時に、割り当てを重ねない
		ContextActionService:UnbindAction(TOBASU)
		ContextActionService:BindActionAtPriority(TOBASU, function(_, state: Enum.UserInputState)
			if state == Enum.UserInputState.Begin then
				gamen.tobasu()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value + 1, table.unpack(keys))
	end

	-- 受けるのをやめ、下のボタンを押せるようにする
	local function hanasu()
		ukeToken += 1
		gamen.ooi.Visible = false
		ContextActionService:UnbindAction(TOBASU)
	end

	-- 選んでいるのがこの画面のボタンなら選択を外す
	local function clearSelection()
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(gamen.screen) then
			GuiService.SelectedObject = nil
		end
	end

	-- ゲームパッドのとき、ボタンを選ぶ。流している途中は選ばない（出し終わったら owatta が選ぶ）。
	-- 入室直後に選ぶと、ゲームパッドをつないだままテストプレイを始めたときに Studio が落ちる（出撃前の画面と同じ）。
	-- そのため、Ui.waitForSelectable で入室から決まった秒数たち、キャラクターが出て、A を離すまで待ってから選ぶ。
	-- 待つ間に画面を閉じたか、ボタンを押したら選ばない
	local function selectButton()
		selectToken += 1
		if gamen.nagareteiru() then
			return
		end
		local token = selectToken
		task.spawn(function()
			Ui.waitForSelectable(math.max(openedAt + SELECT_AFTER_OPEN, oseruAt))
			if
				token ~= selectToken
				or not gamen.screen.Enabled
				or not isLeader
				or pending
				or Ui.inputKind() ~= "Gamepad"
			then
				return
			end
			if not GuiService.SelectedObject then
				GuiService.SelectedObject = gamen.botan
			end
		end)
	end

	local function selectIfGamepad()
		if Ui.inputKind() == "Gamepad" and isLeader and not pending and not GuiService.SelectedObject then
			selectButton()
		end
	end

	-- 右下のボタンか待ちの文を、リーダーかと押した後の待ちに合わせる
	local function paint()
		gamen.tsugi(isLeader, machi, pending)
	end

	-- 押した後の待ちをやめ、ボタンを押せるように戻す
	local function cancelPending()
		pendingToken += 1
		if pending then
			pending = false
			paint()
		end
	end

	local function press()
		if pending or not gamen.screen.Enabled or not isLeader or gamen.nagareteiru() or time() < oseruAt then
			return
		end
		-- サーバーを移る間の読み込み表示を出している間は送らない。戦闘のサーバーからの帰還は、押した直後から
		-- 読み込み表示を出す（#187）
		if IdoClient.busy() or not IdoClient.osu("Kikan") then
			return
		end
		pending = true
		pendingToken += 1
		local token = pendingToken
		SoundPlayer.playUi("Confirm")
		-- 選択を外しておき、ロビーに戻ったときに出撃前の画面が最初のボタンを選べるようにする
		selectToken += 1
		clearSelection()
		paint()
		returnRemote:FireServer()
		task.delay(PENDING_TIME, function()
			if token ~= pendingToken or IdoClient.busy() then
				-- サーバーを移っている間は、読み込み表示が終わるまで押せないままにする（終わったら下の IdoClient.changed で戻す）
				return
			end
			-- フェーズが変わらなかった（受け付けられなかった）ので、押し直せるようにする
			pending = false
			paint()
			if gamen.screen.Enabled then
				selectIfGamepad()
			end
		end)
	end

	-- 受けた結果を書く。敷く絵は、今の PartyState のステージ
	local function kaku(received: RemoteSchema.StageResult)
		local state = PartyClient.get()
		gamen.kaku(
			received,
			if state then state.stage else nil,
			player:GetAttribute(Progress.MIHOZON_ATTRIBUTE) == true
		)
	end

	-- 始めから流す
	local function hajimeru()
		openedAt = time()
		oseruAt = math.huge
		cancelPending()
		selectToken += 1
		clearSelection()
		ukeru()
		gamen.nagasu()
	end

	owatta = function(tobashita: boolean)
		-- 飛ばした押しの続きや、開いてすぐの押しがボタンに届かないよう、間を置いてから受けるのをやめる
		oseruAt = math.max(if tobashita then time() + Ui.MENU_SWITCH_GUARD else 0, openedAt + Ui.MENU_SWITCH_GUARD)
		local nokori = oseruAt - time()
		if nokori > 0 then
			ukeToken += 1
			local token = ukeToken
			task.delay(nokori, function()
				if token == ukeToken then
					hanasu()
				end
			end)
		else
			hanasu()
		end
		selectIfGamepad()
	end

	local function refresh()
		local state = PartyClient.get()
		local visible = result ~= nil and state ~= nil and state.phase == "Result"
		local wasLeader = isLeader
		isLeader = state ~= nil and state.leader == player.UserId
		machi = ResultMessage.waitingFor(if state then leaderNameOf(state) else nil)
		if not visible or not wasVisible then
			-- 閉じたときと開いたときは、押した後の待ちを持ち越さない
			cancelPending()
		end
		paint()
		if visible and not wasVisible then
			wasVisible = true
			if result then
				kaku(result)
			end
			hajimeru()
			gamen.screen.Enabled = true
		elseif visible then
			if not isLeader then
				selectToken += 1
				clearSelection()
			elseif not wasLeader then
				selectIfGamepad()
			end
		elseif wasVisible then
			wasVisible = false
			gamen.screen.Enabled = false
			gamen.tomeru()
			hanasu()
			selectToken += 1
			clearSelection()
		end
	end

	resultRemote.OnClientEvent:Connect(function(value: unknown)
		if not ResultMessage.isResult(value) then
			warn("ResultController: ステージの結果の形が正しくない")
			return
		end
		local received = value :: RemoteSchema.StageResult
		result = received
		-- フェーズがまだ届いていなくても、先に書いて画像を読み始める
		kaku(received)
		if wasVisible then
			hajimeru()
		end
		refresh()
	end)
	-- 出している結果の文を引き直す（言語と、進行の保存の失敗）
	local function kakinaosu()
		if result then
			kaku(result)
			refresh()
		end
	end
	GengoKanri.onKawatta(kakinaosu)
	player:GetAttributeChangedSignal(Progress.MIHOZON_ATTRIBUTE):Connect(kakinaosu)
	-- 渡される PartyState は、続けて届いたときに最新でないことがある（決着から結果までが同じフレームに届く）。
	-- 古い写しで結果を捨てないよう、最新の写しで決める
	PartyClient.changed:Connect(function()
		local state = PartyClient.get()
		if not state or state.phase ~= "Result" then
			result = nil
		end
		if state and state.phase == "Ketchaku" then
			-- 決着の演出の間に、使った人物の立ち絵を読んでおく
			local me = PartyClient.me()
			if me and me.character then
				gamen.sakiyomi(me.character)
			end
		end
		refresh()
	end)
	-- サーバーを移れずに読み込み表示が終わったら、押した後の待ちをやめて押し直せるようにする（#187）
	IdoClient.changed:Connect(function()
		if pending and not IdoClient.busy() then
			cancelPending()
			if gamen.screen.Enabled then
				selectIfGamepad()
			end
		end
	end)
	gamen.botan.Activated:Connect(press)
	gamen.ooi.InputBegan:Connect(function(input: InputObject)
		local shurui = input.UserInputType
		if shurui == Enum.UserInputType.MouseButton1 or shurui == Enum.UserInputType.Touch then
			gamen.tobasu()
		end
	end)
	Ui.onInputKindChanged(function()
		if gamen.screen.Enabled then
			selectIfGamepad()
		end
	end)
	Ui.onSelectionMoved(gamen.screen, function()
		SoundPlayer.playUi("Cursor")
	end)
	refresh()
end

return ResultController
