--!strict
-- 出撃前の画面の全画面の配置（#185）の、下の帯。
-- 3 列の配置は左にキャンセル、右に出撃。タブの配置は左に選んだ内容の小さな並び（人数・ステージ・顔・秘計の数）、右に出撃。
-- 出撃ボタンは Remotes.Shutsugeki を送り、出撃できるかはサーバーが判定する（決まりは ShutsugekiBar と同じ）。
--
-- - 出撃ボタンの左（タブは選んだ内容の下）に出す文は、自分では変えられない待ちだけ（SentakuZenmen.machiOf。あとN人 /
--   キャラクターを選んでいないメンバーがいます / リーダーの出撃を待つ / メンバーの到着を待っています）。次に選ぶものの案内と
--   「全員の準備ができた」「1人の出撃は、倒れたら敗北」は出さない（本人 2026-11-13）
-- - 出撃できない間は出撃ボタンを暗くする。リーダーが押せば今までどおり送り、サーバーの拒否の理由が知らせに出る。
--   リーダーでない人と、着いたサーバーが出撃を断っている間（ShutsugekiIdo.shutsugekiTome。#190）は、送らずに拒否の文を出す
-- - キャンセルは × と同じ（画面が渡す onCancel）。ゲームパッドでは選ばせない（B で閉じる）
-- - タブの配置の選んだ内容は、選んでいないものを薄い線の空き枠で見せる（「未選択」の字を出さない）。待ちの文が無い間は、
--   今のまま出撃すると本人の秘計・特技が無くなる旨（秘計なし・特技なし）を同じ場所に出す（3 列では人数の枠の中に出る）
-- - 非公式の表記（ADR 0001・#39）は、幕で隠れる左上の表記の代わりに、この帯に出す。3 列は見出しと全文、タブは見出しだけ
-- - 確認用に、帯の Attribute で読める。NinzuFusoku は設定人数まであと何人か（検査が無効な間は無い）、Tome は着いたサーバーが
--   出撃を断っている理由（断らない間は無い）、Dekiru は出撃ボタンが明るいか

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boshu = require(ReplicatedStorage.Shared.Boshu)
local InputMap = require(ReplicatedStorage.Shared.InputMap)
local KaoGraphic = require(ReplicatedStorage.Shared.KaoGraphic)
local NinzuHyoji = require(ReplicatedStorage.Shared.NinzuHyoji)
local Notice = require(ReplicatedStorage.Shared.Notice)
local RejectMessage = require(ReplicatedStorage.Shared.RejectMessage)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local SelectionRules = require(ReplicatedStorage.Shared.SelectionRules)
local SentakuZenmen = require(ReplicatedStorage.Shared.SentakuZenmen)
local ShutsugekiIdo = require(ReplicatedStorage.Shared.ShutsugekiIdo)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Stages = require(ReplicatedStorage.Shared.Stages)
local Tokugi = require(ReplicatedStorage.Shared.Tokugi)
local MenuHint = require(script.Parent.Parent.MenuHint)
local TokugiClient = require(script.Parent.Parent.TokugiClient)
local Ui = require(script.Parent.Parent.Ui)
local SectionKit = require(script.Parent.SectionKit)
local ZenmenKit = require(script.Parent.ZenmenKit)

local ZenmenObi = {}

-- 選んだ内容の並びの、字の大きさ・左右の余白・間・ステージの名前の幅の上限・空き枠の幅
local SUM_MOJI = 16
local SUM_YOHAKU = 9
local SUM_AIDA = 8
local SUM_STAGE_MAX = 132
local SUM_AKI = 84
-- 帯の塗りを左右へ広げる幅（画面の比が基準と違っても、帯が端で切れないように）
local NURI_HIROGE = 4000

-- 出撃するメンバー（待機中でない人）が全員キャラクターを選んでいるか
local function allReady(state: RemoteSchema.PartyState): boolean
	for _, member in state.members do
		if not member.waiting and not member.character then
			return false
		end
	end
	return true
end

-- 選んだ内容の並びの 1 つ（字の入った小さな枠）
local function buildChip(name: string): TextLabel
	local chip = Ui.text({
		Name = name,
		BackgroundColor3 = Ui.Color.Panel,
		BackgroundTransparency = 0.1,
		Font = Ui.Font.Bold,
		TextSize = SUM_MOJI,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = "",
	})
	Ui.create("UICorner", { CornerRadius = UDim.new(0, 6), Parent = chip })
	-- 字でなく枠に線を引く（TextLabel の UIStroke は、何もしないと字の縁取りになる）
	Ui.create("UIStroke", {
		Color = Ui.Color.Accent,
		Thickness = 1,
		Transparency = 0.45,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = chip,
	})
	return chip
end

function ZenmenObi.build(context: SectionKit.Context, onCancel: () -> ()): ZenmenKit.Bubun
	local nuri = Ui.create("Frame", {
		Name = "Nuri",
		Position = UDim2.fromOffset(-NURI_HIROGE, 0),
		Size = UDim2.new(1, NURI_HIROGE * 2, 1, NURI_HIROGE),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
	}, {
		Ui.create("Frame", {
			Name = "Sen",
			Size = UDim2.new(1, 0, 0, 1),
			BackgroundColor3 = Ui.Color.Accent,
			BackgroundTransparency = 0.65,
			BorderSizePixel = 0,
		}),
	})
	local cancel = Ui.button({
		Name = "Cancel",
		ZIndex = 2,
		TextSize = 20,
		Text = "キャンセル",
		Selectable = false,
	})
	MenuHint.decorate(cancel, "キャンセル", { binding = InputMap.Modoru, text = "キャンセル" })
	cancel.Activated:Connect(onCancel)
	local button = Ui.button({
		Name = "Shutsugeki",
		ZIndex = 2,
		Font = Ui.Font.Heavy,
		Text = "出撃",
	})
	local buttonStroke = button:FindFirstChildOfClass("UIStroke")
	if buttonStroke then
		buttonStroke.Transparency = 1
	end
	MenuHint.decorate(button, "出撃", { binding = InputMap.ShutsugekiHe, text = "出撃" })
	local machi = Ui.text({
		Name = "Machi",
		ZIndex = 2,
		Font = Ui.Font.Bold,
		TextColor3 = Ui.Color.Accent,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = "",
	})
	-- 非公式の表記。見出しと本文（本文は 3 列だけ）
	local noticeTitle = Ui.text({
		Name = "Title",
		Font = Ui.Font.Bold,
		TextSize = Ui.TextSize.Small,
		TextColor3 = Ui.Color.Accent,
		Text = Notice.unofficial.title,
	})
	local noticeBody = Ui.text({
		Name = "Body",
		Position = UDim2.fromOffset(0, 18),
		Size = UDim2.new(1, 0, 1, -18),
		TextSize = Ui.TextSize.Small,
		TextColor3 = ZenmenKit.USUI,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = table.concat(Notice.unofficial.lines, "\n"),
	})
	local notice: Frame = Ui.create("Frame", {
		Name = "Hikoshiki",
		ZIndex = 2,
		BackgroundTransparency = 1,
	}, { noticeTitle, noticeBody })

	-- 選んだ内容の小さな並び（タブの配置だけ）
	local ninzuChip = buildChip("Ninzu")
	local stageChip = buildChip("Stage")
	local stageAki = ZenmenKit.akiwaku("StageAki", 6)
	local kao = ZenmenKit.kao("Kao")
	local hikeiChip = buildChip("Hikei")
	local sum: Frame = Ui.create("Frame", {
		Name = "Sum",
		ZIndex = 2,
		BackgroundTransparency = 1,
		Visible = false,
	}, { ninzuChip, stageChip, stageAki, kao.frame, hikeiChip })

	local frame: Frame = Ui.create("Frame", {
		Name = "Obi",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, { nuri, cancel, button, machi, notice, sum })

	local kata: SentakuZenmen.Kata = "Pc"
	local isLeader = false
	-- 最後に届いた PartyState（配置の型と、着いたサーバーの様子が変わったときに映し直す）
	local lastState: RemoteSchema.PartyState? = nil

	-- 着いたサーバーが、このサーバーでの出撃を断っている理由（中止の後と、到着を待っている間）。断っていなければ nil
	local function tomeOf(): ("TochakuChushi" | "TochakuMachi")?
		local jotai = workspace:GetAttribute(ShutsugekiIdo.TOCHAKU_ATTRIBUTE)
		return ShutsugekiIdo.shutsugekiTome(if type(jotai) == "string" then jotai else nil, false)
	end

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

	-- 選んだ内容の並びを、左から詰めて置く
	local function narabuSum(haba: number)
		local x = 0
		local function oku(object: GuiObject, w: number)
			object.Position = UDim2.fromOffset(x, 0)
			object.Size = UDim2.new(0, w, 1, 0)
			x += w + SUM_AIDA
		end
		local function chipHaba(chip: TextLabel, max: number): number
			return math.min(ZenmenKit.mojiHaba(chip.Text, SUM_MOJI, Ui.Font.Bold) + SUM_YOHAKU * 2, max)
		end
		oku(ninzuChip, chipHaba(ninzuChip, haba))
		if stageChip.Visible then
			oku(stageChip, chipHaba(stageChip, SUM_STAGE_MAX))
		else
			oku(stageAki, SUM_AKI)
		end
		local sumTakasa = SentakuZenmen.obiOf("Tab").sum.height
		oku(kao.frame, sumTakasa)
		oku(hikeiChip, chipHaba(hikeiChip, haba))
	end

	-- 帯の中の部品を、今の配置の型に合わせて置く
	local function narabu()
		local pc = kata == "Pc"
		local o = SentakuZenmen.obiOf(kata)
		cancel.Visible = o.cancel ~= nil
		if o.cancel then
			ZenmenKit.oku(cancel, o.cancel)
		end
		ZenmenKit.oku(button, o.go)
		button.TextSize = if pc then 28 else Ui.TextSize.Large
		ZenmenKit.oku(machi, o.machi)
		machi.TextSize = if pc then 20 else Ui.TextSize.Small
		machi.TextXAlignment = if pc then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
		ZenmenKit.oku(notice, o.notice)
		noticeBody.Visible = pc
		noticeTitle.Size = if pc then UDim2.new(1, 0, 0, 18) else UDim2.fromScale(1, 1)
		noticeTitle.TextXAlignment = if pc then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right
		sum.Visible = not pc
		ZenmenKit.oku(sum, o.sum)
		if not pc then
			if machi.Text ~= "" then
				sum.Position = UDim2.fromOffset(o.sum.x, o.sumNidan)
			end
			narabuSum(o.sum.width)
		end
	end

	local function update(state: RemoteSchema.PartyState)
		lastState = state
		isLeader = SectionKit.isLeader(state)
		local me = SectionKit.me(state)
		local reject = SelectionRules.checkShutsugeki({
			phase = state.phase,
			isLeader = isLeader,
			waiting = me ~= nil and me.waiting,
		}, state.stage, state.unlockedStages, allReady(state))
		local fusoku: number? = nil
		if state.soroi and state.jogen then
			fusoku = NinzuHyoji.fusokuOf(#state.members, state.jogen)
			if not reject and not Boshu.ninzuSorou(true, #state.members, state.jogen) then
				reject = "NinzuFusoku"
			end
		end
		local tome = tomeOf()
		frame:SetAttribute("NinzuFusoku", fusoku)
		frame:SetAttribute("Tome", tome)
		local canGo = reject == nil and tome == nil
		frame:SetAttribute("Dekiru", canGo)
		button.BackgroundColor3 = if canGo then Ui.Color.GaugeFull else Ui.Color.Disabled
		button.BackgroundTransparency = 0
		button.TextColor3 = if canGo then Ui.Color.Text else Color3.fromRGB(200, 200, 200)

		local hokaMisentaku = false
		for _, member in state.members do
			if member.userId ~= Players.LocalPlayer.UserId and not member.waiting and not member.character then
				hokaMisentaku = true
			end
		end
		local bun = SentakuZenmen.machiOf({
			tome = tome,
			leader = isLeader,
			fusoku = fusoku or 0,
			hokaMisentaku = hokaMisentaku,
		})
		if not bun and kata == "Tab" and me then
			-- タブの配置は人数の枠に添える文を出さないので、本人の「秘計なし」「特技なし」はここに出す
			local parts: { string } = {}
			if me.hikeiFusoku then
				table.insert(parts, "秘計なし")
			end
			local tokugi = TokugiClient.get()
			if tokugi ~= nil and not tokugi.loaded then
				table.insert(parts, Tokugi.NASHI_TEXT)
			end
			if #parts > 0 then
				bun = table.concat(parts, "　")
			end
		end
		machi.Text = bun or ""

		local stage = if state.stage then Stages.get(state.stage) else nil
		ninzuChip.Text = `{state.jogen or #state.members}人`
		stageChip.Text = if stage then stage.displayName else ""
		stageChip.Visible = stage ~= nil
		stageAki.Visible = stage == nil
		kao.set(if me and me.character then KaoGraphic.imageOf(me.character, "Tsujo") else nil)
		hikeiChip.Text = `秘計 {if me then #me.hikei else 0}`
		narabu()
	end

	workspace:GetAttributeChangedSignal(ShutsugekiIdo.TOCHAKU_ATTRIBUTE):Connect(function()
		local state = lastState
		if state then
			update(state)
		end
	end)

	narabu()
	return {
		frame = frame,
		update = update,
		haichi = function(value: SentakuZenmen.Kata)
			kata = value
			local state = lastState
			if state then
				update(state)
			else
				narabu()
			end
		end,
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

return ZenmenObi
