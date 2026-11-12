--!strict
-- 出撃前の画面の「公開ロビーへ戻る」。戦闘のサーバーのロビーに残った人（公開ロビーへの帰還に失敗した後など）にだけ、
-- 欄のいちばん上に出す（#187 の PM判断 2026-11-12）。公開ロビーでは出さない。
-- 押すと Remotes.ReturnToLobby を送り、再戦なしで帰還をやり直す。受け付けるかはサーバーが決める（StageService.modoruKokai）。
--
-- - 出すかは、サーバーが置いた値（workspace の Attribute の戦闘のサーバーかと、PartyState のフェーズ）で決める（IdoHyoji.modoruDasu）
-- - 押せるのはリーダーだけ（リザルトの帰還と同じ）。リーダー以外には暗いボタンを出し、押すと拒否の文を出す（出撃ボタンと同じ）
-- - 覆い・連打のまとめ・失敗の文は、リザルトの帰還と同じ経路（画面の send が IdoClient.osu("Kikan") を通す）。
--   失敗したら覆いが外れて、このボタンは残る
-- - ゲームパッドの欄の進み（ステップ）には入れない。スティックと十字キーで選べる

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local IdoHyoji = require(ReplicatedStorage.Shared.IdoHyoji)
local RejectMessage = require(ReplicatedStorage.Shared.RejectMessage)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local ShutsugekiIdo = require(ReplicatedStorage.Shared.ShutsugekiIdo)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local SectionKit = require(script.Parent.SectionKit)
local Ui = require(script.Parent.Parent.Ui)

local KikanSection = {}

-- ボタンの高さ（ピクセル）
local BUTTON_HEIGHT = 40

function KikanSection.build(context: SectionKit.Context): SectionKit.Section
	local button = Ui.button({
		Name = "ModoruKokai",
		Size = UDim2.new(1, 0, 0, BUTTON_HEIGHT),
		Text = IdoHyoji.MODORU_TEXT,
	})
	local frame = Ui.create("Frame", {
		Name = "Kikan",
		LayoutOrder = -1,
		Size = UDim2.new(1, 0, 0, BUTTON_HEIGHT),
		BackgroundTransparency = 1,
		Visible = false,
	}, { button })

	local isLeader = false
	button.Activated:Connect(function()
		if not isLeader then
			SoundPlayer.playUi("Cancel")
			context.notify(RejectMessage.of("NotLeader"))
			return
		end
		SoundPlayer.playUi("Confirm")
		context.send("ReturnToLobby")
	end)

	-- 最後に届いた PartyState（戦闘のサーバーかの Attribute が変わったときに映し直す）
	local lastState: RemoteSchema.PartyState? = nil
	local function update(state: RemoteSchema.PartyState)
		lastState = state
		isLeader = SectionKit.isLeader(state)
		local sento = workspace:GetAttribute(ShutsugekiIdo.SENTO_ATTRIBUTE) == true
		frame.Visible = IdoHyoji.modoruDasu(sento, state.phase)
		button.BackgroundColor3 = if isLeader then Ui.Color.Panel else Ui.Color.Disabled
		button.TextColor3 = if isLeader then Ui.Color.Text else Ui.Color.Disabled:Lerp(Ui.Color.Text, 0.5)
	end
	workspace:GetAttributeChangedSignal(ShutsugekiIdo.SENTO_ATTRIBUTE):Connect(function()
		local state = lastState
		if state then
			update(state)
		end
	end)

	return {
		frame = frame :: Frame,
		update = update,
		firstButton = function(): GuiObject?
			return nil
		end,
		steps = {},
	}
end

return KikanSection
