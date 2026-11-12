--!strict
-- 出撃前の画面の人数の欄（#191）。募集の組（PartyState の jogen がある）にいるときだけ出し、組の人数の上限を
-- 1〜パーティーの最大人数から選ぶ。選べるのはリーダーだけで、今の人数より少なくはできない。
-- 上限 1 の組には、ほかの人が入れない（1人で出撃する）。
-- 設定人数がそろうまで出撃できない検査が有効な間（PartyState の soroi。#185）は、見出しに「今の人数/設定人数」を添える
-- （募集エリアの札と同じ形。Boshu.fuda）。

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boshu = require(ReplicatedStorage.Shared.Boshu)
local Config = require(ReplicatedStorage.Shared.Config)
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

type Choice = {
	ninzu: number,
	button: TextButton,
	stroke: UIStroke,
}

function NinzuSection.build(context: SectionKit.Context): SectionKit.Section
	local frame, content = SectionKit.section("Ninzu", MIDASHI, 0)
	frame.Visible = false
	local midashi = frame:FindFirstChild("Title") :: TextLabel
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
			midashi.Text = if state.soroi and jogen then `{MIDASHI}　{Boshu.fuda(ima, jogen)}` else MIDASHI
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
