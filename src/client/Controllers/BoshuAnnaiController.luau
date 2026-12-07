--!strict
-- 募集の組に入ろうとして定員で断られた本人に、満員の案内を出す（#191 の PM判断 2026-11-13）。
-- サーバー（BoshuService）が、断っている間だけ LocalPlayer の Attribute（Boshu.ANNAI_ATTRIBUTE）に断った組の上限を書く。
-- ここはその値を見て出すだけ。値が無くなったら消す（組に入れた、エリアを出た、空きができた）。
-- 文は ReplicatedStorage.Shared.Boshu の annaiText。上限が最大より小さい組のときだけ、リーダーが人数を増やせることを添える。
--
-- - 断られている間は出したままにする。エリアの中での入り直しのたびに出し直さず、音も鳴らさない
-- - タイトル画面（TitleController）を出している間は出さない
-- - 置き場所は、大きい画面では画面の上から2割ほど下げた中央、小さい画面では待機中の表示と同じ右の枠（SmallScreen.lobbyOf の
--   waiting。断られた人は組にいないので、出撃前の画面は開いていない。左上の非公式の表記と重ならない）
-- - テストプレイでの確認用に、ScreenGui（PlayerGui.BoshuAnnai）の Enabled と、Attribute の Jogen（断った組の上限）・
--   Fuyaseru（添える文を出しているか）で読める。出していない間は Attribute が無い

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boshu = require(ReplicatedStorage.Shared.Boshu)
local Config = require(ReplicatedStorage.Shared.Config)
local SmallScreen = require(ReplicatedStorage.Shared.SmallScreen)
local GengoKanri = require(script.Parent.Parent.GengoKanri)
local Ui = require(script.Parent.Parent.Ui)
local TitleController = require(script.Parent.TitleController)

local BoshuAnnaiController = {}

-- 大きい画面での位置（画面の高さの割合）と幅（ピクセル）
local TOP = 0.22
local WIDTH = 360

function BoshuAnnaiController.start()
	local player = Players.LocalPlayer
	local title = Ui.create("TextLabel", {
		Name = "Title",
		LayoutOrder = 0,
		Size = UDim2.new(1, 0, 0, Ui.TextSize.Large),
		BackgroundTransparency = 1,
		Font = Ui.Font.Heavy,
		TextSize = Ui.TextSize.Large,
		TextColor3 = Ui.Color.HealthLow,
		Text = "",
	}) :: TextLabel
	local soe = Ui.create("TextLabel", {
		Name = "Soe",
		LayoutOrder = 1,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Font = Ui.Font.Body,
		TextSize = Ui.TextSize.Body,
		TextColor3 = Ui.Color.Text,
		TextWrapped = true,
		Text = "",
	}) :: TextLabel
	local banner = Ui.create("Frame", {
		Name = "Banner",
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Ui.Color.Panel,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
	}, {
		Ui.create("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 4),
		}),
		Ui.create("UIPadding", {
			PaddingTop = UDim.new(0, 10),
			PaddingBottom = UDim.new(0, 10),
			PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 12),
		}),
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 8) }),
		title,
		soe,
	}) :: Frame
	local screen = Ui.screenGui("BoshuAnnai", Ui.Layer.Waiting, { banner })
	screen.Enabled = false

	local function applyLayout()
		if Ui.isSmallScreen() then
			local size = Ui.safeAreaSize()
			local lobby = SmallScreen.lobbyOf(size.X, size.Y)
			banner.AnchorPoint = Vector2.zero
			banner.Position = UDim2.fromOffset(lobby.waiting.x, lobby.waiting.y)
			banner.Size = UDim2.fromOffset(lobby.waiting.width, 0)
		else
			banner.AnchorPoint = Vector2.new(0.5, 0)
			banner.Position = UDim2.fromScale(0.5, TOP)
			banner.Size = UDim2.fromOffset(WIDTH, 0)
		end
	end
	Ui.onSafeAreaChanged(applyLayout)
	applyLayout()

	local function refresh()
		local value = player:GetAttribute(Boshu.ANNAI_ATTRIBUTE)
		local jogen = if type(value) == "number" then value else nil
		if not jogen or TitleController.isOpen() then
			screen.Enabled = false
			screen:SetAttribute("Jogen", nil)
			screen:SetAttribute("Fuyaseru", nil)
			return
		end
		local annai, soeText = Boshu.annaiText(jogen, Config.Party.MaxMembers)
		title.Text = annai
		soe.Text = soeText or ""
		soe.Visible = soeText ~= nil
		screen:SetAttribute("Jogen", jogen)
		screen:SetAttribute("Fuyaseru", soeText ~= nil)
		screen.Enabled = true
	end

	player:GetAttributeChangedSignal(Boshu.ANNAI_ATTRIBUTE):Connect(refresh)
	TitleController.changed:Connect(refresh)
	-- 言語が変わったら、出している案内を引き直す（#392）
	GengoKanri.onKawatta(refresh)
	refresh()
end

return BoshuAnnaiController
