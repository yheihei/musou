--!strict
-- ステージの結果の画面（#636 の PM判断 2026-12-25 で作り直した）。Remotes.StageResult を受けて KekkaGamen に書かせ、順に出す。
-- ここは、いつ出していつ閉じるか、残りを飛ばす入力、次の行動（ロビーへ戻る）の押し方だけを持つ。見た目と出すものは KekkaGamen、
-- 並びと時刻は ReplicatedStorage.Shared.KekkaNarabi、文は ReplicatedStorage.Shared.ResultMessage、値は Config.luau の Kekka 節。
-- 評価の印「S・A・B・C」はサーバーが決めて結果に載せる（ReplicatedStorage.Shared.Hyoka）。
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
-- - ゲームパッドの選択は SentakuMamori に任せる。出し終わったらボタンを選び、外れても選び直す（#640）。押したら選択を外し、
--   ロビーに戻ったときに出撃前の画面が最初のボタンを選べるようにする
-- - ゲームパッドの決定（A）は、ボタンを選んでいなくても押せるように、この画面でも直に受ける（#640）
-- - 押した音は Confirm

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
local SentakuMamori = require(script.Parent.Parent.SentakuMamori)
local Ui = require(script.Parent.Parent.Ui)

local ResultController = {}

-- 残りを飛ばす操作と、出し終わった後の決定（ゲームパッドの A）の名前
local TOBASU = "KekkaTobasu"
local KETTEI = "KekkaKettei"
-- 押した後、フェーズが変わらなければボタンを戻すまでの秒数
local PENDING_TIME = 3
-- ゲームパッドで押せるようになるまでの、画面を開いてからの秒数（戦闘中に押していた A で押してしまわないように）
local PAD_AFTER_OPEN = 1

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
	local ukeToken = 0

	-- 出し終わった時の動きと、ボタンを押した時の動き（下で決める）
	local owatta: (tobashita: boolean) -> () = function() end
	local press: () -> () = function() end
	local gamen = KekkaGamen.build(function(tobashita: boolean)
		owatta(tobashita)
	end)
	local keys = tobasuKeys()

	-- ゲームパッドで押してよくなったか
	local function padOseru(): boolean
		return time() >= math.max(openedAt + PAD_AFTER_OPEN, oseruAt)
	end

	-- 覆いと入力の割り当てを外す
	local function hodoku()
		ukeToken += 1
		gamen.ooi.Visible = false
		ContextActionService:UnbindAction(TOBASU)
		ContextActionService:UnbindAction(KETTEI)
	end

	-- 流している間、どこを押しても残りをすぐ出すように受ける
	local function ukeru()
		hodoku()
		gamen.ooi.Visible = true
		ContextActionService:BindActionAtPriority(TOBASU, function(_, state: Enum.UserInputState)
			if state == Enum.UserInputState.Begin then
				gamen.tobasu()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value + 1, table.unpack(keys))
	end

	-- 受けるのをやめ、下のボタンを押せるようにする。ゲームパッドの決定は、選んでいるボタンが無い時だけここへ届く
	local function hanasu()
		hodoku()
		ContextActionService:BindActionAtPriority(KETTEI, function(_, state: Enum.UserInputState)
			if state == Enum.UserInputState.Begin and padOseru() then
				press()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value + 1, Enum.KeyCode.ButtonA)
	end

	-- 選んでいるのがこの画面のボタンなら選択を外す
	local function clearSelection()
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(gamen.screen) then
			GuiService.SelectedObject = nil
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

	press = function()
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
	end

	local function refresh()
		local state = PartyClient.get()
		local visible = result ~= nil and state ~= nil and state.phase == "Result"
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
				clearSelection()
			end
		elseif wasVisible then
			wasVisible = false
			gamen.screen.Enabled = false
			gamen.tomeru()
			hodoku()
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
		end
	end)
	gamen.botan.Activated:Connect(function()
		press()
	end)
	gamen.ooi.InputBegan:Connect(function(input: InputObject)
		local shurui = input.UserInputType
		if shurui == Enum.UserInputType.MouseButton1 or shurui == Enum.UserInputType.Touch then
			gamen.tobasu()
		end
	end)
	SentakuMamori.toroku({
		screen = gamen.screen,
		hiraku = function(): boolean
			return gamen.screen.Enabled and isLeader and not pending and not gamen.nagareteiru() and padOseru()
		end,
		saisho = function(): GuiObject?
			return gamen.botan
		end,
	})
	refresh()
end

return ResultController
