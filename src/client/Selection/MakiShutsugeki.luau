--!strict
-- 出撃前の画面（巻物。#603）の、出撃の面。面の全体が出撃のボタンで、Remotes.Shutsugeki を送る。出撃できるかはサーバーが判定する。
--
-- - 下に出す文は、自分では変えられない待ちだけ（SentakuMaki.machiOf）。待ちが無ければ、忍計を渡せない人に「忍計なし」
-- - 出撃できない間は面を暗くする。リーダーが押せばそのまま送り、サーバーの拒否の理由が知らせに出る。リーダーでない人と、
--   着いたサーバーが出撃を断っている間（ShutsugekiIdo.shutsugekiTome。#190）は、送らずに拒否の文を出す
-- - 確認用に、ボタンの Attribute で読める。NinzuFusoku は設定人数まであと何人か（検査が無効な間は無い）、Tome は着いたサーバーが
--   出撃を断っている理由（断らない間は無い）、Dekiru は面が明るいか

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boshu = require(ReplicatedStorage.Shared.Boshu)
local Moji = require(ReplicatedStorage.Shared.Moji)
local NinzuHyoji = require(ReplicatedStorage.Shared.NinzuHyoji)
local RejectMessage = require(ReplicatedStorage.Shared.RejectMessage)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local SelectionRules = require(ReplicatedStorage.Shared.SelectionRules)
local SentakuMaki = require(ReplicatedStorage.Shared.SentakuMaki)
local ShutsugekiIdo = require(ReplicatedStorage.Shared.ShutsugekiIdo)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Ui = require(script.Parent.Parent.Ui)
local MakiKit = require(script.Parent.MakiKit)
local SectionKit = require(script.Parent.SectionKit)

local MakiShutsugeki = {}

local IRO = MakiKit.IRO
-- 英語の横書きの、縦書きに対する大きさ
local EIGO = 0.46

-- 出撃するメンバー（待機中でない人）が全員キャラクターを選んでいるか
local function allReady(state: RemoteSchema.PartyState): boolean
	for _, member in state.members do
		if not member.waiting and not member.character then
			return false
		end
	end
	return true
end

-- 着いたサーバーが、このサーバーでの出撃を断っている理由（中止の後と、到着を待っている間）。断っていなければ nil
local function tomeOf(): ("TochakuChushi" | "TochakuMachi")?
	local jotai = workspace:GetAttribute(ShutsugekiIdo.TOCHAKU_ATTRIBUTE)
	return ShutsugekiIdo.shutsugekiTome(if type(jotai) == "string" then jotai else nil, false)
end

function MakiShutsugeki.build(
	context: SectionKit.Context,
	naka: Frame
): { egaku: (v: MakiKit.Egaku) -> (), saisho: () -> GuiObject? }
	local button, stroke = MakiKit.botan({
		Name = "Shutsugeki",
		Size = UDim2.fromScale(1, 1),
		-- ゲームパッドで選んでいる間に朱が沈まないように、選択とマウスでは色を変えない
		AutoButtonColor = false,
		BackgroundTransparency = 0,
		Text = "",
		SelectionImageObject = MakiKit.uchiFocus(),
		Parent = naka,
	})
	stroke.Enabled = false
	local tate = MakiKit.tate("Tate")
	tate.frame.Size = UDim2.fromScale(1, 1)
	tate.frame.Parent = button
	local yoko = MakiKit.mincho({
		Name = "Yoko",
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = button,
	})
	local machi = Ui.text({
		Name = "Machi",
		ZIndex = 2,
		AnchorPoint = Vector2.new(0, 1),
		Font = Ui.Font.Bold,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Bottom,
		Parent = button,
	})

	local isLeader = false
	button.Activated:Connect(function()
		local reject = tomeOf() or (if isLeader then nil else "NotLeader" :: RemoteSchema.RejectReason)
		if reject then
			SoundPlayer.playUi("Cancel")
			context.notify(RejectMessage.of(reject))
			return
		end
		SoundPlayer.playUi("Confirm")
		context.send("Shutsugeki")
	end)

	local mae: MakiKit.Egaku? = nil
	local function egaku(v: MakiKit.Egaku)
		mae = v
		local s = v.s
		local state = v.state
		isLeader = v.leader
		button.Visible = v.mitame == "Narabu"
		button.Selectable = v.mitame == "Narabu"
		local reject = SelectionRules.checkShutsugeki({
			phase = state.phase,
			isLeader = isLeader,
			waiting = v.me ~= nil and v.me.waiting,
		}, state.stage, state.unlockedStages, allReady(state))
		local fusoku: number? = nil
		if state.soroi and state.jogen then
			fusoku = NinzuHyoji.fusokuOf(#state.members, state.jogen)
			if not reject and not Boshu.ninzuSorou(true, #state.members, state.jogen) then
				reject = "NinzuFusoku"
			end
		end
		local tome = tomeOf()
		local dekiru = reject == nil and tome == nil
		button:SetAttribute("NinzuFusoku", fusoku)
		button:SetAttribute("Tome", tome)
		button:SetAttribute("Dekiru", dekiru)

		local color = if dekiru then Color3.new(1, 1, 1) else IRO.TomariMoji
		button.BackgroundColor3 = if dekiru then IRO.Shu else IRO.Tomari
		local text = Moji.get("Selection.Shutsugeki.Button")
		tate.frame.Visible = not v.eigo
		yoko.Visible = v.eigo
		if v.eigo then
			yoko.Text = text
			yoko.TextColor3 = color
			MakiKit.osameru(yoko, v.width - 24, s.big * EIGO)
		else
			tate.kaku(text, s.big, color)
		end

		local hokaMisentaku = false
		for _, member in state.members do
			if member.userId ~= Players.LocalPlayer.UserId and not member.waiting and not member.character then
				hokaMisentaku = true
			end
		end
		local bun = SentakuMaki.machiOf({
			tome = tome,
			leader = isLeader,
			fusoku = fusoku or 0,
			hokaMisentaku = hokaMisentaku,
		})
		if not bun and v.me and v.me.hikeiFusoku then
			bun = Moji.get("Selection.Shutsugeki.HikeiNashi")
		end
		machi.Text = bun or ""
		machi.TextSize = if s.pc then 16 else 13
		machi.Position = UDim2.new(0, 8, 1, if s.pc then -24 else -10)
		machi.Size = UDim2.new(1, -16, 0, if s.pc then 66 else 50)
	end
	workspace:GetAttributeChangedSignal(ShutsugekiIdo.TOCHAKU_ATTRIBUTE):Connect(function()
		if mae then
			egaku(mae)
		end
	end)

	return {
		egaku = egaku,
		saisho = function(): GuiObject?
			return button
		end,
	}
end

return MakiShutsugeki
