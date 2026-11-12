--!strict
-- 出撃前の画面の人数の欄（#191）。募集の組（PartyState の jogen がある）にいるときだけ出し、組の人数の上限を
-- 1〜パーティーの最大人数から選ぶ。選べるのはリーダーだけで、今の人数より少なくはできない。
-- 上限 1 の組には、ほかの人が入れない（1人で出撃する）。
-- 設定人数がそろうまで出撃できない検査が有効な間（PartyState の soroi。#185）だけ、選ぶボタンの下に Soroi の枠を足す
-- （#191 の PM判断 2026-11-12。出し分けは NinzuHyoji。検査が無効な間は Soroi を親から外し、欄は今までのまま）。
-- - Waku: 選ぶボタンと同じ並びの枠（Waku1〜）。在籍の人の名前（まだ選んでいる人は赤）、空き、閉じた枠で、
--   設定人数を増やすと閉じた枠が空きになって人が入れることを配置で見せる。様子は枠の Attribute の Jotai（Junbi・Sentaku・Aki・Toji）
-- - Kazu: 設定人数（Settei）・現在の人数（Genzai）・準備できた人数（Junbi）を別の数で出す。
--   同じ数を欄（Ninzu）の Attribute の Settei・Genzai・Junbi と Manin（満員か）にも書く（検査が無効な間は無い）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local NinzuHyoji = require(ReplicatedStorage.Shared.NinzuHyoji)
local RejectMessage = require(ReplicatedStorage.Shared.RejectMessage)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Ui = require(script.Parent.Parent.Ui)
local SectionKit = require(script.Parent.SectionKit)

local NinzuSection = {}

-- ボタンの高さと間隔（ピクセル）
local HEIGHT = 44
local GAP = 6
local MIDASHI = "人数"
-- 検査が有効な間に足す、枠の行と数の行の高さ、数どうしの間（ピクセル）
local WAKU_HEIGHT = 24
local KAZU_HEIGHT = 20
local KAZU_GAP = 16

type Waku = {
	label: TextLabel,
	stroke: UIStroke,
}

-- 枠の見た目。在籍の人の枠は名前（まだ選んでいる人は赤）、空きは枠線だけ、閉じた枠は暗く塗る
local function paintWaku(waku: Waku, jotai: NinzuHyoji.Waku, namae: string?)
	local label = waku.label
	local iru = jotai == "Junbi" or jotai == "Sentaku"
	label.Text = if iru then namae or "" elseif jotai == "Aki" then NinzuHyoji.AKI else ""
	label.TextColor3 = if jotai == "Sentaku"
		then Ui.Color.HealthLow
		elseif jotai == "Aki" then Ui.Color.Accent
		else Ui.Color.Text
	label.BackgroundColor3 = if jotai == "Toji" then Ui.Color.Disabled else Ui.Color.Panel
	label.BackgroundTransparency = if iru then 0.1 elseif jotai == "Aki" then 1 else 0.35
	waku.stroke.Transparency = if jotai == "Toji" then 1 else 0
	label:SetAttribute("Jotai", jotai)
end

type Choice = {
	ninzu: number,
	button: TextButton,
	stroke: UIStroke,
}

function NinzuSection.build(context: SectionKit.Context): SectionKit.Section
	local frame, content = SectionKit.section("Ninzu", MIDASHI, 0)
	frame.Visible = false
	local max = Config.Party.MaxMembers
	local row: Frame = Ui.create("Frame", {
		Name = "Choices",
		Size = UDim2.new(1, 0, 0, HEIGHT),
		BackgroundTransparency = 1,
		Parent = content,
	}, {
		-- 幅ちょうどにすると端数で最後の1つが次の行に回るので、間隔1つ分だけ余らせる
		Ui.create("UIGridLayout", {
			CellSize = UDim2.new(1 / max, -GAP, 0, HEIGHT),
			CellPadding = UDim2.fromOffset(GAP, 0),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	-- 本人がリーダーか、今の人数、今の上限。届いた PartyState で決める
	local isLeader = false
	local ima = 0
	local jogen: number? = nil

	local function onPress(ninzu: number)
		local reject: RemoteSchema.RejectReason? = if not isLeader
			then "NotLeader"
			elseif ninzu < ima then "NinzuChoka"
			else nil
		if reject then
			SoundPlayer.playUi("Cancel")
			context.notify(RejectMessage.of(reject))
			return
		end
		SoundPlayer.playUi("Confirm")
		context.send("SetKumiJogen", ninzu)
		context.pressed("Ninzu", function(state)
			return state.jogen == ninzu
		end)
	end

	local choices: { Choice } = {}
	for ninzu = 1, max do
		local button = Ui.button({
			Name = `Ninzu{ninzu}`,
			LayoutOrder = ninzu,
			Text = tostring(ninzu),
			Parent = row,
		})
		button.Activated:Connect(function()
			onPress(ninzu)
		end)
		table.insert(choices, {
			ninzu = ninzu,
			button = button,
			stroke = button:FindFirstChildOfClass("UIStroke") :: UIStroke,
		})
	end

	-- 検査が有効な間だけ content に入れる（無効な間は親が無く、欄の高さも今までのまま）
	local soroi: Frame = Ui.create("Frame", {
		Name = "Soroi",
		Position = UDim2.fromOffset(0, HEIGHT + GAP),
		Size = UDim2.new(1, 0, 0, WAKU_HEIGHT + GAP + KAZU_HEIGHT),
		BackgroundTransparency = 1,
	})
	local wakuRow = Ui.create("Frame", {
		Name = "Waku",
		Size = UDim2.new(1, 0, 0, WAKU_HEIGHT),
		BackgroundTransparency = 1,
		Parent = soroi,
	}, {
		-- 選ぶボタンと同じ割りで、数字の真下に枠が来る
		Ui.create("UIGridLayout", {
			CellSize = UDim2.new(1 / max, -GAP, 0, WAKU_HEIGHT),
			CellPadding = UDim2.fromOffset(GAP, 0),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local wakus: { Waku } = {}
	for index = 1, max do
		local label = Ui.text({
			Name = `Waku{index}`,
			LayoutOrder = index,
			BackgroundColor3 = Ui.Color.Panel,
			BorderSizePixel = 0,
			TextSize = Ui.TextSize.Small,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = "",
			Parent = wakuRow,
		})
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 6), Parent = label })
		local stroke: UIStroke = Ui.create("UIStroke", {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = Ui.Color.Accent,
			Thickness = 1,
			Parent = label,
		})
		table.insert(wakus, { label = label, stroke = stroke })
	end
	local kazuRow = Ui.create("Frame", {
		Name = "Kazu",
		Position = UDim2.fromOffset(0, WAKU_HEIGHT + GAP),
		Size = UDim2.new(1, 0, 0, KAZU_HEIGHT),
		BackgroundTransparency = 1,
		Parent = soroi,
	}, {
		Ui.create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, KAZU_GAP),
		}),
	})
	local function kazuLabel(name: string, order: number): TextLabel
		return Ui.text({
			Name = name,
			LayoutOrder = order,
			Size = UDim2.fromOffset(0, KAZU_HEIGHT),
			AutomaticSize = Enum.AutomaticSize.X,
			TextSize = Ui.TextSize.Small,
			Text = "",
			Parent = kazuRow,
		})
	end
	local settei = kazuLabel("Settei", 1)
	local genzai = kazuLabel("Genzai", 2)
	local junbi = kazuLabel("Junbi", 3)

	-- 検査が有効な間の枠と数。無効な間は外して、Attribute も消す
	local function updateSoroi(state: RemoteSchema.PartyState)
		local limit = state.jogen
		if not state.soroi or not limit then
			soroi.Parent = nil
			for _, name in { "Settei", "Genzai", "Junbi", "Manin" } do
				frame:SetAttribute(name, nil)
			end
			return
		end
		local kazu = NinzuHyoji.kazuOf(limit, state.members)
		for index, jotai in NinzuHyoji.wakuOf(limit, state.members, max) do
			local member = state.members[index]
			paintWaku(wakus[index], jotai, if member then member.name else nil)
		end
		settei.Text = NinzuHyoji.kazuText(NinzuHyoji.SETTEI, kazu.settei)
		genzai.Text = NinzuHyoji.kazuText(NinzuHyoji.GENZAI, kazu.genzai)
		genzai.TextColor3 = if kazu.genzai < kazu.settei then Ui.Color.HealthLow else Ui.Color.Text
		junbi.Text = NinzuHyoji.kazuText(NinzuHyoji.JUNBI, kazu.junbi)
		junbi.TextColor3 = if kazu.junbi < kazu.genzai then Ui.Color.HealthLow else Ui.Color.Text
		frame:SetAttribute("Settei", kazu.settei)
		frame:SetAttribute("Genzai", kazu.genzai)
		frame:SetAttribute("Junbi", kazu.junbi)
		frame:SetAttribute("Manin", NinzuHyoji.maninOf(true, kazu.genzai, kazu.settei))
		soroi.Parent = content
	end

	local function buttons(): { GuiObject }
		local result: { GuiObject } = {}
		for _, choice in choices do
			table.insert(result, choice.button)
		end
		return result
	end

	return {
		frame = frame,
		update = function(state: RemoteSchema.PartyState)
			jogen = state.jogen
			isLeader = SectionKit.isLeader(state)
			ima = #state.members
			frame.Visible = jogen ~= nil
			updateSoroi(state)
			for _, choice in choices do
				local dimmed = not isLeader or choice.ninzu < ima
				SectionKit.paintChoice(choice.button, choice.stroke, choice.ninzu == jogen, dimmed)
			end
		end,
		-- 画面を開いたときに選ぶのは、今までどおりストーリーとステージから（人数は選ばなくても出撃できる）
		firstButton = function(): GuiObject?
			return nil
		end,
		steps = {
			{
				name = "Ninzu",
				focus = function(): GuiObject?
					if not frame.Visible then
						return nil
					end
					for _, choice in choices do
						if choice.ninzu == jogen then
							return choice.button
						end
					end
					return choices[1].button
				end,
				owns = function(object: GuiObject): boolean
					return SectionKit.ownsAny(buttons(), object)
				end,
				optional = true,
			},
		},
	}
end

return NinzuSection
