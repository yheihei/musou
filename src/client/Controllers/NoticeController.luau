--!strict
-- 出撃メンバーでない人（ロビーのフェーズの全員と、出撃中に入った待機中の人）に、
-- 画面の隅へ非公式ファンゲームの表記を出す。待機中の人には待機中であることも出す。
-- 文言は ReplicatedStorage.Shared.Notice にある。
-- 非公式の表記は、見出しの 1 行（「非公式ファンゲーム」）だけの小さい札にする（#422 の PM判断 2026-12-08 07:15。
-- 前の見出しと本文 3 行の札は、ロビーの奥の高札を隠した）。本文の 3 行は、タイトル画面（#148）と出撃前の画面の下の帯に出す。
-- ステージや画面の大きさで文を分けない。
-- タイトル画面（TitleController）を出している間は、どちらも出さない（タイトル画面に見出しと本文を出す）。
-- 出撃前の画面（全画面の配置。#185。SelectionZenmenController）を出している間は、非公式の表記を出さない
-- （幕の下に隠れるので、その画面の下の帯に同じ表記を出す）。
--
-- - 小さい画面（スマホ横画面。Ui.isSmallScreen）では、文字を縮めずに、表記をロビーの左上に、
--   待機中の表示を右に置く（ReplicatedStorage.Shared.SmallScreen の lobbyOf）。
--   待機中の表示は、高さに収まらなければ、文字が読める下限を下回らない範囲で縮める（Ui.fitHeight）。
--   非公式の表記は 1 行で、文字は一番小さい Ui.TextSize.Small なので縮めない

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Notice = require(ReplicatedStorage.Shared.Notice)
local PanelYohaku = require(ReplicatedStorage.Shared.PanelYohaku)
local SentakuZenmen = require(ReplicatedStorage.Shared.SentakuZenmen)
local SmallScreen = require(ReplicatedStorage.Shared.SmallScreen)
local PartyClient = require(script.Parent.Parent.PartyClient)
local Ui = require(script.Parent.Parent.Ui)
local TitleController = require(script.Parent.TitleController)

local NoticeController = {}

-- 大きい画面での、表記の位置、待機中の表示の位置（画面の幅と高さの割合）と幅（ピクセル）
local UNOFFICIAL_MARGIN = 16
local WAITING_TOP = 0.22
local WAITING_WIDTH = 560
-- 非公式の表記の札（見出しの 1 行だけ。#422）。文字は出撃前の画面の下の帯の見出しと同じ、一番小さい太字。
-- 幅と高さは文で決まる（日本語で約 150×26、英語の Unofficial Fan Game で約 185×26 の見込み。前は 480×約 150）。
-- 上下の余白は見た目でそろえる（PanelYohaku.jogeOf。字の上の空き 2.8 と下の空き 2.1 の差は 1 に満たないので、
-- この大きさでは上下とも 6。見える余白は上 8.8・下 8.1 の見込み）。左右は字の横の空きがほぼ無いので、
-- 上下の見える余白より少し広い 10
local UNOFFICIAL_TEXT_SIZE = Ui.TextSize.Small
local UNOFFICIAL_YOHAKU = 6
local UNOFFICIAL_YOKO = 10
local UNOFFICIAL_KADO = 6
-- 小さい画面で縮めてよい倍率の下限。待機中の表示の一番小さい文字は Ui.TextSize.Body
local MIN_SCALE = SmallScreen.minScale(Ui.TextSize.Body)

local function buildUnofficial(): (ScreenGui, Frame)
	-- 行の高さは文字の大きさと同じ。先頭も末尾もこの 1 行
	local ue, shita = PanelYohaku.jogeOf(
		UNOFFICIAL_YOHAKU,
		PanelYohaku.jiUeOf(UNOFFICIAL_TEXT_SIZE, UNOFFICIAL_TEXT_SIZE),
		PanelYohaku.jiShitaOf(UNOFFICIAL_TEXT_SIZE, UNOFFICIAL_TEXT_SIZE)
	)
	-- 位置は applyLayout が画面の大きさに合わせて決める。大きさは文に合わせる（言語を替えても合う）
	local panel = Ui.create("Frame", {
		Name = "Panel",
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = Ui.Color.Panel,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
	}, {
		Ui.create("UIPadding", {
			PaddingTop = UDim.new(0, ue),
			PaddingBottom = UDim.new(0, shita),
			PaddingLeft = UDim.new(0, UNOFFICIAL_YOKO),
			PaddingRight = UDim.new(0, UNOFFICIAL_YOKO),
		}),
		Ui.create("UICorner", { CornerRadius = UDim.new(0, UNOFFICIAL_KADO) }),
		Ui.create("TextLabel", {
			Name = "Title",
			Size = UDim2.fromOffset(0, UNOFFICIAL_TEXT_SIZE),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Font = Ui.Font.Bold,
			TextSize = UNOFFICIAL_TEXT_SIZE,
			TextColor3 = Ui.Color.Accent,
			TextXAlignment = Enum.TextXAlignment.Left,
			MojiBun = Notice.unofficialTitle,
		}),
	})
	return Ui.screenGui("UnofficialNotice", Ui.Layer.UnofficialNotice, { panel }), panel :: Frame
end

local function buildWaiting(): (ScreenGui, Frame)
	-- 大きい画面では、左上の非公式の表記と重ならないよう、画面の上から2割ほど下げて中央に出す（applyLayout）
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
	local unofficial, panel = buildUnofficial()
	local waiting, banner = buildWaiting()

	-- 小さい画面で、待機中の表示を収める高さ（大きい画面では nil）
	local bannerLimit: number? = nil
	local refitBanner = Ui.fitHeight(banner, function()
		return bannerLimit, MIN_SCALE
	end)

	-- 表記と待機中の表示の位置と幅を、画面の大きさに合わせる
	local function applyLayout()
		if Ui.isSmallScreen() then
			local size = Ui.safeAreaSize()
			local lobby = SmallScreen.lobbyOf(size.X, size.Y)
			panel.Position = UDim2.fromOffset(lobby.notice.x, lobby.notice.y)
			banner.AnchorPoint = Vector2.zero
			banner.Position = UDim2.fromOffset(lobby.waiting.x, lobby.waiting.y)
			banner.Size = UDim2.fromOffset(lobby.waiting.width, 0)
			bannerLimit = lobby.waiting.height
		else
			panel.Position = UDim2.fromOffset(UNOFFICIAL_MARGIN, UNOFFICIAL_MARGIN)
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
		local state = PartyClient.get()
		local me = PartyClient.me()
		local isWaiting = me ~= nil and me.waiting
		-- PartyState が届く前はロビーにいるものとして表記を出す
		local inLobby = state == nil or state.phase == "Lobby"
		local titleOpen = TitleController.isOpen()
		-- 出撃前の画面（全画面の配置。#185）を出している間は、幕の下に隠れるので消す（同じ表記を、その画面の下の帯に出す）
		local zenmen = Players.LocalPlayer:GetAttribute(SentakuZenmen.HIRAKI_ATTRIBUTE) == true
		unofficial.Enabled = (inLobby or isWaiting) and not titleOpen and not zenmen
		waiting.Enabled = isWaiting and not titleOpen
	end

	PartyClient.changed:Connect(refresh)
	TitleController.changed:Connect(refresh)
	Players.LocalPlayer:GetAttributeChangedSignal(SentakuZenmen.HIRAKI_ATTRIBUTE):Connect(refresh)
	refresh()
end

return NoticeController
