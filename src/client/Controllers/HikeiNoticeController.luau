--!strict
-- 秘計の知らせ。Remotes.NotifyHikei を受けて、画面の右端に秘計の名前と、誰の秘計がどうなったかを出す。
-- 発動・打ち消し・期限切れは発動者の軍の色、失敗（本人にだけ届く）は灰色の帯を付ける。
-- 文は ReplicatedStorage.Shared.HikeiNotice、出しておく秒数は Config.luau の Hikei 節の NoticeTime にある。
-- 上忍の一時退避・再出撃・再出撃不可・撤退の知らせ（Remotes.NotifyGundan。#181 の PM判断 2026-10-21 20:14）も、同じ並びに
-- 同じ枠と秒数で、上忍の軍の色の帯を付けて出す（文は ReplicatedStorage.Shared.GundanNotice。見出しは「{名前}が一時退避」の
-- 形で長くなるので、枠の幅に入らなければ添える文の大きさまで縮める。効果音は鳴らさない）
--
-- - 枠は #182 の HUD の一時の知らせの意匠（墨の地・角の丸み 4・薄い金属の縁。HudIsho.shirase）で、戦闘中の台詞と同じ系統に
--   そろえる（HUD 監査の 17）。消すときは地・帯・文字と一緒に縁も薄くする
-- - 戦闘中の台詞（左下、HUD の上）と重ならないよう、右端の上寄りに縦に積む。新しい知らせを上に出す
-- - 右上のミニマップ（Ui.Minimap）と重ならないよう、ミニマップの左に、ミニマップの上端から積む
--   （ミニマップの下に積むと、低い画面で右下の HUD と重なるため）
-- - 出しておけるのは MAX_NOTICES 件まで。超えたら古いものから消す
-- - 入力を受け取らない表示だけなので、出している間も操作はそのまま
-- - 発動の知らせ（どちらの軍の秘計でも）には、秘計の発動の効果音（HikeiHatsudo）を添える。ほかの知らせは鳴らさない
-- - タッチの配置（スマホの戦闘の操作ボタンを出している間）では、画面の大きさに合わせて並びごと縮める（Ui.fitTouchLayout）。
--   ただし一番小さい文字（Detail の Ui.TextSize.Small）が読める下限（Config.luau の SmallScreen 節の MinTextSize）を
--   下回るほどは縮めず（TouchLayout.hikeiNoticeScaleOf）、その分、出しておく件数を Config.luau の TouchControls 節の
--   HikeiNoticeMax までにし、左の秘計の枚に近づく画面では幅を狭める（Ui.touchLayout の placement の hikeiNoticeWidth）。
--   操作ボタンは並びの下に置く（ReplicatedStorage.Shared.TouchLayout）

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Colors = require(ReplicatedStorage.Shared.Colors)
local Config = require(ReplicatedStorage.Shared.Config)
local GundanNotice = require(ReplicatedStorage.Shared.GundanNotice)
local HikeiNotice = require(ReplicatedStorage.Shared.HikeiNotice)
local HudKankaku = require(ReplicatedStorage.Shared.HudKankaku)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local TouchLayout = require(ReplicatedStorage.Shared.TouchLayout)
local HudIsho = require(script.Parent.Parent.HudIsho)
local Ui = require(script.Parent.Parent.Ui)

local HikeiNoticeController = {}

-- 画面の右端からの位置（ミニマップの左に、HUD の間隔の決まりの隣の部品との間 HudKankaku.TonariShirase をあける）と、
-- 知らせ1件の大きさと、知らせどうしの間（HudKankaku.Narabi）（ピクセル）。ReplicatedStorage.Shared.TouchLayout の
-- NOTICE_RIGHT・NOTICE_ITEM_HEIGHT も同じ間隔を読む（知らせの幅と高さを変えたら TouchLayout も直す）
local RIGHT = Ui.Minimap.Right + Ui.Minimap.Size + HudKankaku.TonariShirase
local WIDTH = 320
local HEIGHT = 56
local STRIPE = 6
local GAP = HudKankaku.Narabi
local MAX_NOTICES = 4
-- 消えるまでの時間（秒）
local FADE_TIME = 0.3

local FAILURE_COLOR = Ui.Color.Disabled

local list: Frame
-- 出している知らせ（新しい順）
local shown: { Frame } = {}
local order = 0

local function remove(panel: Frame)
	local index = table.find(shown, panel)
	if index then
		table.remove(shown, index)
	end
	panel:Destroy()
end

-- 出しておける件数と、知らせ1件の幅。タッチの配置では読める大きさで出すので、件数を減らし、狭い画面では幅も狭める
local function maxNotices(): number
	return if Ui.touchLayout().active then Config.TouchControls.HikeiNoticeMax else MAX_NOTICES
end

local function noticeWidth(): number
	local layout = Ui.touchLayout()
	local placement = layout.placement
	return if layout.active and placement then placement.hikeiNoticeWidth else WIDTH
end

-- 並びの幅と、出している知らせの幅と件数を、今の配置に合わせる
local function applyLayout()
	local width = noticeWidth()
	list.Size = UDim2.fromOffset(width, (HEIGHT + GAP) * MAX_NOTICES)
	for _, panel in shown do
		panel.Size = UDim2.fromOffset(width, HEIGHT)
	end
	while #shown > maxNotices() do
		remove(shown[#shown])
	end
end

local function fadeOut(panel: Frame)
	if not panel.Parent then
		return
	end
	local info = TweenInfo.new(FADE_TIME)
	TweenService:Create(panel, info, { BackgroundTransparency = 1 }):Play()
	for _, child in panel:GetDescendants() do
		if child:IsA("TextLabel") then
			TweenService:Create(child, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		elseif child:IsA("Frame") then
			TweenService:Create(child, info, { BackgroundTransparency = 1 }):Play()
		elseif child:IsA("UIStroke") then
			-- 薄い金属の縁も地と一緒に消す
			TweenService:Create(child, info, { Transparency = 1 }):Play()
		end
	end
	task.delay(FADE_TIME, function()
		if panel.Parent then
			remove(panel)
		end
	end)
end

-- 知らせ1件を並びの一番上に出す。color は左端の帯の色（見出しは shippai でなければ白へ寄せた同じ色）、shippai は失敗の知らせか、
-- scaled は見出しを枠の幅に入らなければ縮めるか（上忍の軍団の知らせ。名前を切らない）
local function showPanel(title: string, detail: string, color: Color3, shippai: boolean, scaled: boolean)
	order -= 1
	local titleLabel = Ui.text({
		Name = "Title",
		Position = UDim2.fromOffset(STRIPE + 10, 4),
		Size = UDim2.new(1, -(STRIPE + 20), 0, 26),
		Font = Ui.Font.Heavy,
		TextSize = Ui.TextSize.Large,
		TextColor3 = if shippai then Ui.Color.Text else color:Lerp(Color3.new(1, 1, 1), 0.45),
		TextStrokeTransparency = 0.5,
		Text = title,
	})
	if scaled then
		-- 幅に入る間は秘計の知らせと同じ大きさ、入らなければ添える文の大きさまで縮める
		titleLabel.TextScaled = true
		Ui.create("UITextSizeConstraint", {
			MaxTextSize = Ui.TextSize.Large,
			MinTextSize = Ui.TextSize.Small,
			Parent = titleLabel,
		})
	end
	-- 枠は HUD の一時の知らせの意匠（墨の地・薄い金属の縁。HudIsho.shirase）。左端の帯で発動者の軍（失敗は灰色）を示す
	local panel = HudIsho.shirase({
		Name = "Notice",
		LayoutOrder = order,
		Size = UDim2.fromOffset(noticeWidth(), HEIGHT),
	}, {
		Ui.create("Frame", {
			Name = "Stripe",
			Size = UDim2.new(0, STRIPE, 1, 0),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
		}),
		titleLabel,
		Ui.text({
			Name = "Detail",
			Position = UDim2.fromOffset(STRIPE + 10, 30),
			Size = UDim2.new(1, -(STRIPE + 20), 0, 20),
			TextSize = Ui.TextSize.Small,
			TextStrokeTransparency = 0.6,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = detail,
		}),
	})
	panel.Parent = list
	table.insert(shown, 1, panel)
	while #shown > maxNotices() do
		remove(shown[#shown])
	end
	task.delay(Config.Hikei.NoticeTime, fadeOut, panel)
end

local function show(notice: HikeiNotice.Notice)
	local shippai = notice.kind == "Shippai"
	local color = if shippai then FAILURE_COLOR else Colors.Gun[notice.gun]
	showPanel(HikeiNotice.titleOf(notice), HikeiNotice.detailOf(notice), color, shippai, false)
end

-- 上忍の軍団の知らせ（一時退避・再出撃・再出撃不可・撤退）。帯は上忍の軍の色
local function showGundan(notice: GundanNotice.Notice)
	showPanel(GundanNotice.titleOf(notice), GundanNotice.detailOf(notice), Colors.Gun[notice.gun], false, true)
end

function HikeiNoticeController.start()
	list = Ui.create("Frame", {
		Name = "List",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -RIGHT, 0, Ui.Minimap.Top),
		Size = UDim2.fromOffset(WIDTH, (HEIGHT + GAP) * MAX_NOTICES),
		BackgroundTransparency = 1,
	}, {
		Ui.create("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, GAP),
		}),
	})
	Ui.screenGui("HikeiNotice", Ui.Layer.HikeiNotice, { list })
	Ui.fitTouchLayout(list, nil, nil, TouchLayout.hikeiNoticeScaleOf)
	Ui.onTouchLayoutChanged(applyLayout)
	applyLayout()

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotes:WaitForChild("NotifyHikei") :: RemoteEvent
	remote.OnClientEvent:Connect(function(notice: unknown)
		if not HikeiNotice.isNotice(notice) then
			warn("HikeiNoticeController: 秘計の知らせの形が正しくない")
			return
		end
		local received = notice :: HikeiNotice.Notice
		show(received)
		if received.kind == "Hatsudo" then
			SoundPlayer.playUi("HikeiHatsudo")
		end
	end)
	local gundanRemote = remotes:WaitForChild("NotifyGundan") :: RemoteEvent
	gundanRemote.OnClientEvent:Connect(function(notice: unknown)
		if not GundanNotice.isNotice(notice) then
			warn("HikeiNoticeController: 上忍の軍団の知らせの形が正しくない")
			return
		end
		showGundan(notice :: GundanNotice.Notice)
	end)
end

return HikeiNoticeController
