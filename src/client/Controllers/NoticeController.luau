--!strict
-- 出撃中に入った待機中の人に、待機中であることを出す。
-- 文言は ReplicatedStorage.Shared.Notice にある。ステージや画面の大きさで文を分けない。
-- タイトル画面（TitleController）を出している間は出さない。
--
-- - 小さい画面（スマホ横画面。Ui.isSmallScreen）では、文字を縮めずに、待機中の表示をロビーの右の枠に置く
--   （ReplicatedStorage.Shared.SmallScreen の lobbyOf）。高さに収まらなければ、文字が読める下限を下回らない範囲で
--   縮める（Ui.fitHeight）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Notice = require(ReplicatedStorage.Shared.Notice)
local SmallScreen = require(ReplicatedStorage.Shared.SmallScreen)
local PartyClient = require(script.Parent.Parent.PartyClient)
local Ui = require(script.Parent.Parent.Ui)
local TitleController = require(script.Parent.TitleController)

local NoticeController = {}

-- 大きい画面での、待機中の表示の位置（画面の高さの割合）と幅（ピクセル）
local WAITING_TOP = 0.22
local WAITING_WIDTH = 560
-- 小さい画面で縮めてよい倍率の下限。待機中の表示の一番小さい文字は Ui.TextSize.Body
local MIN_SCALE = SmallScreen.minScale(Ui.TextSize.Body)

local function buildWaiting(): (ScreenGui, Frame)
	-- 大きい画面では、画面の上から2割ほど下げて中央に出す（applyLayout）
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
		Ui.create("TextLabel", {
			Name = "Title",
			LayoutOrder = 0,
			Size = UDim2.new(1, 0, 0, Ui.TextSize.Title),
			BackgroundTransparency = 1,
			Font = Ui.Font.Heavy,
			TextSize = Ui.TextSize.Title,
			TextColor3 = Ui.Color.Selected,
			MojiBun = Notice.waitingTitle,
		}),
		Ui.create("TextLabel", {
			Name = "Body",
			LayoutOrder = 1,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Font = Ui.Font.Body,
			TextSize = Ui.TextSize.Body,
			TextColor3 = Ui.Color.Text,
			TextWrapped = true,
			MojiBun = Notice.waitingBody,
		}),
	})
	return Ui.screenGui("Waiting", Ui.Layer.Waiting, { banner }), banner :: Frame
end

function NoticeController.start()
	local waiting, banner = buildWaiting()

	-- 小さい画面で、待機中の表示を収める高さ（大きい画面では nil）
	local bannerLimit: number? = nil
	local refitBanner = Ui.fitHeight(banner, function()
		return bannerLimit, MIN_SCALE
	end)

	-- 待機中の表示の位置と幅を、画面の大きさに合わせる
	local function applyLayout()
		if Ui.isSmallScreen() then
			local size = Ui.safeAreaSize()
			local lobby = SmallScreen.lobbyOf(size.X, size.Y)
			banner.AnchorPoint = Vector2.zero
			banner.Position = UDim2.fromOffset(lobby.waiting.x, lobby.waiting.y)
			banner.Size = UDim2.fromOffset(lobby.waiting.width, 0)
			bannerLimit = lobby.waiting.height
		else
			banner.AnchorPoint = Vector2.new(0.5, 0)
			banner.Position = UDim2.fromScale(0.5, WAITING_TOP)
			banner.Size = UDim2.fromOffset(WAITING_WIDTH, 0)
			bannerLimit = nil
		end
		refitBanner()
	end
	Ui.onSafeAreaChanged(applyLayout)
	applyLayout()

	local function refresh()
		local me = PartyClient.me()
		waiting.Enabled = me ~= nil and me.waiting and not TitleController.isOpen()
	end

	PartyClient.changed:Connect(refresh)
	TitleController.changed:Connect(refresh)
	refresh()
end

return NoticeController
