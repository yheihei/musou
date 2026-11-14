--!strict
-- 出撃前の画面の下の帯。メンバーごとのキャラクターの選択状況と、出撃ボタンを出す。
-- 出撃ボタンは Remotes.Shutsugeki を送り、出撃できるかはサーバーが判定する。
-- 押す前にも出撃できない理由が分かるよう、SelectionRules.checkShutsugeki をクライアントでも呼んで横に出す。
--
-- - 出撃ボタンを押せるのはリーダーだけ。リーダー以外には暗いボタンと「リーダーの出撃を待つ」を出す
-- - メンバーは入った順に、リーダーの印と選んだキャラクター（未選択なら「未選択」）を並べる。待機中の人は「待機中」
-- - 特技の記録を読めていない本人の行には、本人の画面にだけ「特技なし」を添える（#150 の PM判断 2026-11-05 15:45。Tokugi.NASHI_TEXT）。
--   行の右端に幅を取って置き、長い名前は左の文を省略する（小さい画面でも切れない。#150 の PM判断 2026-11-05 17:45）
-- - 今のまま出撃すると秘計が 0 枚になる人の行には「秘計なし」を添える（ほかのメンバーが選択を調整できるように。#97 の PM判断 2026-11-04 17:43）
-- - このまま出撃したらソロの初回死亡敗北が効くとき（出撃するメンバーが1人で、次の出撃の切り替えが入っている。
--   Shohai.soloShiboSetsumeiOf）だけ、メンバーの行の下に「1人の出撃は、倒れたら敗北」を出す（#109・#182 の PM判断 10/21。
--   戦闘中の上部には常設しない）。切り替えは workspace の Attribute の SoloShiboHaiboku（窓口の SetSoloShibo も映す）、
--   届く前は Config.luau の Stage 節の SoloShiboHaiboku で決める。確認用に Members.SoloShibo の Visible と Text で読める
-- - 募集の組で、設定人数がそろうまで出撃できない検査が有効な間（PartyState の soroi。#185）は、在籍の人数が設定人数と
--   同じになるまで、出撃ボタンを暗くして理由（NinzuFusoku）を出す。設定・現在・準備の数は人数の欄に出る（NinzuSection）。
--   設定人数に足りない間は、ソロの説明を出さず、同じ場所に「あと1人を待っています」を出す（#191 の PM判断 2026-11-12。
--   NinzuHyoji.annaiOf。設定人数 1 の組と、そろった後に 1 人で出撃する組はソロの説明のまま）。
--   確認用に Members.SoroiMachi の Visible と Text、帯の Attribute の NinzuFusoku（あと何人か。検査が無効な間は無い）で読める
-- - 着いた戦闘のサーバーが出撃を中止した後と、期待メンバーの到着を待っている間（workspace の Attribute の ShutsugekiTochaku。
--   ShutsugekiIdo.shutsugekiTome）は、リーダーにも出撃ボタンを暗くし、押しても送らずに拒否の文を出す（サーバーも断る。#190 の
--   PM判断 2026-11-14）。横の理由は、中止の後は短い文（IdoHyoji.CHUSHI_SHUTSUGEKI_TEXT。中止の理由と帰還の入口は欄のいちばん上の
--   KikanSection）。確認用に帯の Attribute の Tome（断る理由。断らない間は無い）で読める

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boshu = require(ReplicatedStorage.Shared.Boshu)
local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local IdoHyoji = require(ReplicatedStorage.Shared.IdoHyoji)
local NinzuHyoji = require(ReplicatedStorage.Shared.NinzuHyoji)
local RejectMessage = require(ReplicatedStorage.Shared.RejectMessage)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local Saishutsugeki = require(ReplicatedStorage.Shared.Saishutsugeki)
local SelectionRules = require(ReplicatedStorage.Shared.SelectionRules)
local Shohai = require(ReplicatedStorage.Shared.Shohai)
local ShutsugekiIdo = require(ReplicatedStorage.Shared.ShutsugekiIdo)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Tokugi = require(ReplicatedStorage.Shared.Tokugi)
local SectionKit = require(script.Parent.SectionKit)
local TokugiClient = require(script.Parent.Parent.TokugiClient)
local Ui = require(script.Parent.Parent.Ui)

local ShutsugekiBar = {}

-- 帯の高さと出撃ボタンの大きさ（ピクセル）
ShutsugekiBar.HEIGHT = 104
local BUTTON_WIDTH = 132
local BUTTON_HEIGHT = 48
local MEMBER_ROW = 20
-- 行の右端の「特技なし」の幅（小さい文字の 4 字と間）
local NASHI_WIDTH = 60

-- 出撃するメンバー（待機中でない人）が全員キャラクターを選んでいるか
local function allReady(state: RemoteSchema.PartyState): boolean
	for _, member in state.members do
		if not member.waiting and not member.character then
			return false
		end
	end
	return true
end

local function characterName(id: string?): string
	local character = if id then Characters.get(id) else nil
	return if character then character.displayName else "未選択"
end

-- 出撃するメンバー（待機中でない人）の数
local function shutsugekiCount(state: RemoteSchema.PartyState): number
	local count = 0
	for _, member in state.members do
		if not member.waiting then
			count += 1
		end
	end
	return count
end

-- 次の出撃に使うソロの初回死亡敗北の切り替え。サーバーが書く Attribute が届く前は Config の値
local function soloShiboEnabled(): boolean
	local value = workspace:GetAttribute(Saishutsugeki.SOLO_SHIBO_HAIBOKU_ATTRIBUTE)
	return if type(value) == "boolean" then value else Config.Stage.SoloShiboHaiboku
end

function ShutsugekiBar.build(context: SectionKit.Context): SectionKit.Section
	local members = Ui.create("Frame", {
		Name = "Members",
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -(BUTTON_WIDTH + 36), 0, MEMBER_ROW * 4),
		BackgroundTransparency = 1,
	}, {
		Ui.create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local button = Ui.button({
		Name = "Shutsugeki",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 8),
		Size = UDim2.fromOffset(BUTTON_WIDTH, BUTTON_HEIGHT),
		Font = Ui.Font.Heavy,
		TextSize = Ui.TextSize.Large,
		Text = "出撃",
	})
	local reason = Ui.text({
		Name = "Reason",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, BUTTON_HEIGHT + 12),
		Size = UDim2.fromOffset(BUTTON_WIDTH + 60, ShutsugekiBar.HEIGHT - BUTTON_HEIGHT - 16),
		TextSize = Ui.TextSize.Small,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = "",
	})
	-- 1人で出撃するときに、メンバーの行の下に出すソロの初回死亡敗北の説明。狭い画面では折り返す
	local soloShibo = Ui.text({
		Name = "SoloShibo",
		LayoutOrder = Config.Party.MaxMembers + 1,
		Size = UDim2.new(1, 0, 0, MEMBER_ROW),
		AutomaticSize = Enum.AutomaticSize.Y,
		Font = Ui.Font.Bold,
		TextSize = Ui.TextSize.Small,
		TextColor3 = Ui.Color.Accent,
		TextWrapped = true,
		Text = "",
		Visible = false,
		Parent = members,
	})
	-- 設定人数に足りない間に、ソロの説明の代わりに出す、そろうのを待つ案内（検査が有効な間だけ）
	local soroiMachi = Ui.text({
		Name = "SoroiMachi",
		LayoutOrder = Config.Party.MaxMembers + 2,
		Size = UDim2.new(1, 0, 0, MEMBER_ROW),
		AutomaticSize = Enum.AutomaticSize.Y,
		Font = Ui.Font.Bold,
		TextSize = Ui.TextSize.Small,
		TextColor3 = Ui.Color.Accent,
		TextWrapped = true,
		Text = "",
		Visible = false,
		Parent = members,
	})
	local frame = Ui.create("Frame", {
		Name = "ShutsugekiBar",
		Size = UDim2.new(1, 0, 0, ShutsugekiBar.HEIGHT),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.6,
		BorderSizePixel = 0,
	}, { members, button, reason })

	-- 着いたサーバーが、このサーバーでの出撃を断っている理由（中止の後と、到着を待っている間）。断っていなければ nil
	local function tomeOf(): ("TochakuChushi" | "TochakuMachi")?
		local jotai = workspace:GetAttribute(ShutsugekiIdo.TOCHAKU_ATTRIBUTE)
		return ShutsugekiIdo.shutsugekiTome(if type(jotai) == "string" then jotai else nil, false)
	end

	local isLeader = false
	button.Activated:Connect(function()
		local tome = tomeOf()
		if tome then
			SoundPlayer.playUi("Cancel")
			context.notify(RejectMessage.of(tome))
			return
		end
		if not isLeader then
			SoundPlayer.playUi("Cancel")
			context.notify(RejectMessage.of("NotLeader"))
			return
		end
		SoundPlayer.playUi("Confirm")
		context.send("Shutsugeki")
	end)

	local memberLabels: { TextLabel } = {}
	-- 最後に届いた PartyState（切り替えの Attribute が変わったときに映し直す）
	local lastState: RemoteSchema.PartyState? = nil

	-- このまま出撃したらソロの初回死亡敗北が効くときだけ、説明を出す
	local function refreshSoloShibo(state: RemoteSchema.PartyState)
		local setsumei = Shohai.soloShiboSetsumeiOf(soloShiboEnabled(), shutsugekiCount(state))
		local machi: string? = nil
		local fusoku: number? = nil
		if state.soroi and state.jogen then
			setsumei, machi = NinzuHyoji.annaiOf(true, state.jogen, #state.members, setsumei)
			fusoku = NinzuHyoji.fusokuOf(#state.members, state.jogen)
		end
		soloShibo.Text = setsumei or ""
		soloShibo.Visible = setsumei ~= nil
		soroiMachi.Text = machi or ""
		soroiMachi.Visible = machi ~= nil
		frame:SetAttribute("NinzuFusoku", fusoku)
	end
	workspace:GetAttributeChangedSignal(Saishutsugeki.SOLO_SHIBO_HAIBOKU_ATTRIBUTE):Connect(function()
		local state = lastState
		if state then
			refreshSoloShibo(state)
		end
	end)

	local function update(state: RemoteSchema.PartyState)
		lastState = state
		isLeader = SectionKit.isLeader(state)
		for _, label in memberLabels do
			label:Destroy()
		end
		table.clear(memberLabels)
		local tokugi = TokugiClient.get()
		for index, member in state.members do
			local leaderMark = if member.userId == state.leader then "（リーダー）" else ""
			local status = if member.waiting then "待機中" else characterName(member.character)
			local ready = member.waiting or member.character ~= nil
			local tokugiNashi = member.userId == Players.LocalPlayer.UserId and tokugi ~= nil and not tokugi.loaded
			local label = Ui.text({
				Name = `Member{index}`,
				LayoutOrder = index,
				Size = UDim2.new(1, if tokugiNashi then -NASHI_WIDTH else 0, 0, MEMBER_ROW),
				TextSize = Ui.TextSize.Small,
				TextColor3 = if ready then Ui.Color.Text else Ui.Color.HealthLow,
				TextTruncate = if tokugiNashi then Enum.TextTruncate.AtEnd else Enum.TextTruncate.None,
				Text = `{member.name}{leaderMark}　{status}{if member.hikeiFusoku then "　秘計なし" else ""}`,
				Parent = members,
			})
			if tokugiNashi then
				Ui.text({
					Name = "TokugiNashi",
					Position = UDim2.fromScale(1, 0),
					Size = UDim2.fromOffset(NASHI_WIDTH, MEMBER_ROW),
					TextSize = Ui.TextSize.Small,
					TextColor3 = label.TextColor3,
					TextXAlignment = Enum.TextXAlignment.Right,
					Text = Tokugi.NASHI_TEXT,
					Parent = label,
				})
			end
			table.insert(memberLabels, label)
		end
		refreshSoloShibo(state)

		local me = SectionKit.me(state)
		local reject = SelectionRules.checkShutsugeki({
			phase = state.phase,
			isLeader = isLeader,
			waiting = me ~= nil and me.waiting,
		}, state.stage, state.unlockedStages, allReady(state))
		if not reject and state.soroi and state.jogen and not Boshu.ninzuSorou(true, #state.members, state.jogen) then
			reject = "NinzuFusoku"
		end
		local tome = tomeOf()
		frame:SetAttribute("Tome", tome)
		local canGo = reject == nil and tome == nil
		button.BackgroundColor3 = if canGo then Ui.Color.GaugeFull else Ui.Color.Disabled
		button.TextColor3 = if isLeader and not tome then Ui.Color.Text else Ui.Color.Disabled:Lerp(Ui.Color.Text, 0.5)
		if tome then
			reason.Text = if tome == "TochakuChushi" then IdoHyoji.CHUSHI_SHUTSUGEKI_TEXT else RejectMessage.of(tome)
		elseif not isLeader then
			reason.Text = "リーダーの出撃を待つ"
		elseif reject then
			reason.Text = RejectMessage.of(reject)
		else
			reason.Text = "全員の準備ができた"
		end
		reason.TextColor3 = if canGo then Ui.Color.Selected else Ui.Color.Text
	end

	workspace:GetAttributeChangedSignal(ShutsugekiIdo.TOCHAKU_ATTRIBUTE):Connect(function()
		local state = lastState
		if state then
			update(state)
		end
	end)

	return {
		frame = frame :: Frame,
		update = update,
		firstButton = function(): GuiObject?
			return button
		end,
		steps = {
			{
				name = "Shutsugeki",
				focus = function(): GuiObject?
					return button
				end,
				owns = function(object: GuiObject): boolean
					return object == button or object:IsDescendantOf(button)
				end,
			},
		},
	}
end

return ShutsugekiBar
