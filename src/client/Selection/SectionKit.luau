--!strict
-- 出撃前の画面に共通する型と部品。

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local Ui = require(script.Parent.Parent.Ui)

-- 欄が使う、画面の側の機能
export type Context = {
	-- Remotes の名前と引数で、選択をサーバーへ送る
	send: (remoteName: string, ...any) -> (),
	-- 画面の下に文を出す（サーバーへ送る前に分かる理由を出すとき）
	notify: (text: string) -> (),
}

export type Section = {
	frame: Frame,
	-- 届いた PartyState を映す
	update: (state: RemoteSchema.PartyState) -> (),
	-- ゲームパッドで画面を開いたときに選ぶボタン
	firstButton: () -> GuiObject?,
}

local SectionKit = {}

-- 見出しの付いた欄の枠を作り、枠と中身を入れる Frame を返す。order は欄の並び順。
-- key は見出しの文のキー（文字の表。言語が変わったら書き直す。#392）
function SectionKit.section(name: string, key: string, order: number): (Frame, Frame)
	local content = Ui.create("Frame", {
		Name = "Content",
		LayoutOrder = 2,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	})
	local frame = Ui.create("Frame", {
		Name = name,
		LayoutOrder = order,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, {
		Ui.create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }),
		Ui.text({
			Name = "Title",
			LayoutOrder = 0,
			Size = UDim2.new(1, 0, 0, Ui.TextSize.Large + 4),
			Font = Ui.Font.Heavy,
			TextSize = Ui.TextSize.Large,
			TextColor3 = Ui.Color.Accent,
			MojiKey = key,
		}),
		content,
	})
	return frame :: Frame, content :: Frame
end

-- PartyState の中の本人
function SectionKit.me(state: RemoteSchema.PartyState): RemoteSchema.MemberState?
	for _, member in state.members do
		if member.userId == Players.LocalPlayer.UserId then
			return member
		end
	end
	return nil
end

-- 本人がリーダーか
function SectionKit.isLeader(state: RemoteSchema.PartyState): boolean
	return state.leader == Players.LocalPlayer.UserId
end

-- 見えているボタンか（自分と親の GuiObject がすべて Visible）
function SectionKit.isVisible(object: GuiObject): boolean
	local current: Instance? = object
	while current and current:IsA("GuiObject") do
		if not (current :: GuiObject).Visible then
			return false
		end
		current = current.Parent
	end
	return true
end

return SectionKit
