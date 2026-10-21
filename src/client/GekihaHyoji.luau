--!strict
-- 撃破の表示（#182）。HUD の右下（タッチの配置では左上）に本人の撃破数を大きい太字の数字と小さい「撃破」で出し、
-- 撃破数が増えたら加算・連続撃破・節目の飾りと音を添える。判断は ReplicatedStorage.Shared.GekihaEnshutsu、
-- 仮の値は Config.luau の GekihaEnshutsu 節にある。HUDController が部品を作らせて HUD の ScreenGui に入れる。
--
-- - 数字は Player の Attribute の Gekihasu（サーバーが決めた本人の撃破数）を、届いたらすぐそのまま出す。桁が変わっても、
--   PC は数字の右端、タッチの配置は左端を動かさず、枠に入らない桁数では文字を小さくする（COUNT_MIN_SIZE まで）
-- - 意匠は暗い帯（左へ薄れる）・薄い金属の縁・琥珀の斜めの下線（HudIsho）。数字は白から薄い金へ移る太字に暗い縁取り。
--   帯は枠の上端から上部の戦況の帯と同じ高さで描き、数字の上にも余白をあける（タッチの配置では、横に並ぶ上部の戦況の帯と
--   上端と下端がそろう。#182 の PM判断 10/21）。「撃破」と数字の間は HUD の間隔の決まり（HudKankaku.Kumi）
-- - 加算：1体は数字を小さく広げ、琥珀の光と短い斬線。2体以上は「+N」が数字へ吸い込まれ、数字を大きく広げる。
--   連続撃破の段階が上がるほど斬線を増やし（2段階から数字の残像）、撃破の左の札に「連続撃破 N」を出して、途切れたら静かに消す
-- - 節目：置き場所（GekihaEnshutsu の pcBashoOf・touchBashoOf）に大見出しを出す。墨の扇形が開き、500ごとから金色の切り返しと
--   文字の残像、1000ごとは切り返しを2本にして数字の残像も出す。置けない画面と警告の間は端に縮め、札に節目の文を金色で出し、
--   数字を広げて金の斬線を引く
-- - 演出の軽減の間は、広げる・動かす・残像・光・扇形・斬線を止め、数字と「+N」と札と大見出しの文だけを出し入れする
-- - 音は本人にだけ鳴らす（OtoMax 個の Sound を使い回す）。窓口の LogSound を入れている間は [Sound] の行を出す
-- - 部品は Config の数（大見出し・「+N」・飾り）だけ作り置きして使い回し、動かしている Tween は使い回す前に止める。
--   毎フレームの見回りはせず、窓を閉じる時刻と連続撃破が途切れる時刻だけ task.delay で待つ
-- - 戦闘のフェーズの出撃メンバーで、イベントシーンを再生していない間だけ飾る。外れたら出している飾りと音を止める
-- - どの部品も入力を受け取らない（Active は false）
-- - テストプレイでの確認用に、数字は PlayerGui.HUD.Gekihasu.Count、札は PlayerGui.HUD.GekihaEnshutsu.Renzoku の Text、
--   大見出しは PlayerGui.HUD.GekihaEnshutsu.Fushime の Midashi で読める。Gekihasu の Attribute に、出した加算の回数
--   （KasanKaisu）・最後の加算の体数（SaigoKasan）・連続撃破の段階（RenzokuDankai）・出した節目の回数（FushimeKaisu）・
--   最後の節目の文（SaigoFushime）と出し方（SaigoKatachi。Midashi か Hashi）・演出の軽減（Keigen）を書く

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local BattleStatus = require(ReplicatedStorage.Shared.BattleStatus)
local Config = require(ReplicatedStorage.Shared.Config)
local GekihaEnshutsu = require(ReplicatedStorage.Shared.GekihaEnshutsu)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local HudKankaku = require(ReplicatedStorage.Shared.HudKankaku)
local Sounds = require(ReplicatedStorage.Shared.Sounds)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local HudIsho = require(script.Parent.HudIsho)
local PartyClient = require(script.Parent.PartyClient)
local Ui = require(script.Parent.Ui)

local GekihaHyoji = {}

local player = Players.LocalPlayer
local params = Config.GekihaEnshutsu

-- 画面の端からの余白（HUD の間隔の決まりの HudKankaku.Hashi。ReplicatedStorage.Shared.TouchLayout の SCREEN_MARGIN も読む）と、
-- 撃破の表示の枠（設計の大きさのピクセル）。枠は TouchLayout の GEKIHASU_WIDTH・GEKIHASU_HEIGHT と同じ値にする（変えたら
-- TouchLayout も直す）
local MARGIN = HudKankaku.Hashi
local WIDTH = 240
local HEIGHT = 72
-- 数字の文字の大きさ（平常時）と、桁が多くて枠に入らないときに縮める下限（タッチの一番小さい倍率 0.375 でも 12 ピクセル）。
-- 数字の箱の高さと、縦の中心
local COUNT_SIZE = 64
local COUNT_MIN_SIZE = 32
local COUNT_HEIGHT = 64
local COUNT_Y = 36
-- 「撃破」の文字の大きさ・幅と数字との間（PC）。タッチの配置では、実際の画面で読める下限を下回らない大きさまで上げる
local LABEL_SIZE = 20
local LABEL_WIDTH = 44
local LABEL_GAP = HudKankaku.Kumi
local TOUCH_LABEL_GAP = HudKankaku.Kumi
-- PC の数字の右端（枠の左からの位置）
local COUNT_RIGHT = WIDTH - LABEL_WIDTH - LABEL_GAP
-- 帯の上端と高さ（上部の戦況の帯と同じ高さ。タッチの配置では戦況と同じ高さの左上に置くので、上端と下端がそろう）、
-- 帯の地の透明度
local OBI_TOP = 0
local OBI_HEIGHT = BattleStatus.PANEL_HEIGHT
local OBI_TRANSPARENCY = 0.25
-- 数字の下の琥珀の斜めの線（切り込み）の長さ（PC とタッチの配置）・中心の高さ・傾き（度。右上がり）。PC は「撃破」の手前で止める
local KIRIKOMI_LENGTH = 188
local KIRIKOMI_TOUCH_LENGTH = 160
local KIRIKOMI_Y = 66
local KIRIKOMI_ANGLE = -4
-- 数字の後ろの琥珀の光の高さ
local HIKARI_HEIGHT = 56
-- 「+N」の文字の大きさと箱、数字へ吸い込まれるまでに縮める倍率
local KASAN_SIZE = 30
local KASAN_WIDTH = 120
local KASAN_HEIGHT = 34
local KASAN_SHRINK = 0.55
-- 斬線の太さ・数字の幅に足す長さ・加算の中の1本ずつの傾き（度）・色
local ZAN_THICKNESS = 3
local ZAN_EXTRA = 36
local ZAN_ANGLES = { -16, -7, -25 }
local ZAN_COLOR = Color3.fromRGB(255, 244, 214)
-- 斬線が伸びる秒数と、出しておく秒数。数字の残像を出しておく秒数と、横へ流す距離
local ZAN_GROW = 0.07
local ZAN_TIME = 0.26
local ZANZO_TIME = 0.34
local ZANZO_DRIFT = 18
-- 数字の後ろの琥珀の光の、灯すまでの秒数と、一番明るいときの透明度（1体・まとまり・節目）
local HIKARI_RISE = 0.05
local HIKARI_SINGLE = 0.6
local HIKARI_MATOME = 0.4
local HIKARI_FUSHIME = 0.2
-- 大見出しの扇形（墨の筆の線）の要（右の端の真ん中）と長さ、1本ずつの開き（度）、格ごとの本数と太さ
local SENKEI_PIVOT_X = GekihaEnshutsu.FUSHIME_WIDTH - 8
local SENKEI_PIVOT_Y = GekihaEnshutsu.FUSHIME_HEIGHT / 2
local SENKEI_LENGTH = 300
local SENKEI_ANGLES = { 0, -3.5, 3.5, -7, 7 }
local SENKEI_COUNTS = { 3, 4, 5 }
local SENKEI_THICKNESS = { 12, 14, 16 }
-- 金色の切り返し（大見出しの文字を斜めに切る2本の線）の傾き・長さ・太さ・中心
local KIN_ANGLES = { -10, 8 }
local KIN_LENGTH = 260
local KIN_THICKNESS = 4
local KIN_CENTERS = { Vector2.new(150, 48), Vector2.new(176, 32) }
-- 大見出しの文字の右の余白、文字が入ってくる距離、文字の残像を流す距離、消すのにかける秒数
local MIDASHI_PADDING = 20
local MIDASHI_SLIDE = 18
local MIDASHI_ZANZO_DRIFT = 22
local FADE_OUT = 0.25
-- 連続撃破の札の、文字の右の余白・帯の透明度・消すのにかける秒数・節目の文を出す色
local RENZOKU_PADDING = 10
local RENZOKU_OBI_TRANSPARENCY = 0.3
local RENZOKU_FADE = 0.4
local RENZOKU_POP = 1.18
-- 再出撃の保護の間に、左下の操作の案内と台詞を上へ寄せる高さ（HUDController の HOGO_HEIGHT 46 と、左下の枠と保護の表示の
-- 間 HudKankaku.TsumiHogo の和。Ui.hudLift の値）
local HUD_LIFT = 46 + HudKankaku.TsumiHogo
-- 連続撃破が途切れる時刻から、途切れたかを確かめるまでに足す秒数
local EXPIRE_SLACK = 0.02

type Tweens = { Tween }

-- 「+N」1つ
type Kasan = {
	label: TextLabel,
	stroke: UIStroke,
	scaler: UIScale,
	tweens: Tweens,
	token: number,
	busyUntil: number,
}

-- 短命の飾り1つ（斬線か数字の残像に使う）
type Soshoku = {
	frame: Frame,
	zanzo: TextLabel,
	tweens: Tweens,
	token: number,
	busyUntil: number,
}

-- 撃破の音1つ
type OtoSlot = {
	sound: Sound,
	fushime: boolean,
}

type Gui = {
	frame: Frame,
	count: TextLabel,
	countScale: UIScale,
	label: TextLabel,
	obi: Frame,
	fuchi: Frame,
	kirikomi: Frame,
	hikari: Frame,
	kasan: { Kasan },
	soshoku: { Soshoku },
	overlay: Frame,
	renzoku: Frame,
	renzokuScale: UIScale,
	renzokuObi: Frame,
	renzokuKirikomi: Frame,
	renzokuText: TextLabel,
	renzokuStroke: UIStroke,
	fushime: Frame,
	fushimeScale: UIScale,
	midashi: TextLabel,
	midashiStroke: UIStroke,
	zanzo: { TextLabel },
	sumi: { Frame },
	kin: { Frame },
}

local EMPTY_BASHO: GekihaEnshutsu.Basho = { fushime = nil, fushimeScale = 1, renzoku = nil, renzokuScale = 1 }

local gui: Gui? = nil
local state = GekihaEnshutsu.new()
-- HUD を出しているか（イベントシーンの再生中でないか。HUDController が渡す）
local eventVisibleOf: () -> boolean = function(): boolean
	return true
end
-- 今の配置（タッチの配置か、その倍率）
local touchActive = false
local touchScale = 1
-- 数字の文と、文字の大きさ・幅（設計の大きさ）、「撃破」の幅
local countText = ""
local countSize = COUNT_SIZE
local countWidth = 0
local labelWidth = LABEL_WIDTH
-- 大見出しと札の置き場所（再出撃の保護が無いときと、保護の間）
local basho = EMPTY_BASHO
local bashoLifted = EMPTY_BASHO
-- 待っている処理の番号。止めたり出し直したりしたら進め、古い処理を捨てる
local flushToken = 0
local expireToken = 0
local fushimeToken = 0
local renzokuToken = 0
local tagFushimeToken = 0
local punchTweens: Tweens = {}
local hikariTweens: Tweens = {}
local renzokuTweens: Tweens = {}
local fushimeTweens: Tweens = {}
local punchToken = 0
local hikariToken = 0
-- 札に出す連続撃破の数（途切れたら nil）と、札に節目の文を出しているか（出している間は連続撃破の数を後で出す）
local renzokuCount: number? = nil
local renzokuFushime = false
local otoSlots: { OtoSlot } = {}
local lastOtoAt: number? = nil
-- 出した加算と節目の回数（確認用の Attribute に書く）
local kasanKaisu = 0
local fushimeKaisu = 0

local function getGui(): Gui
	return gui :: Gui
end

-- object の goals を time 秒で Tween し、list に覚える（使い回す前に cancel で止める）
local function track(
	list: Tweens,
	object: Instance,
	time: number,
	goals: { [string]: any },
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?
)
	local tween = TweenService:Create(
		object,
		TweenInfo.new(time, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out),
		goals
	)
	table.insert(list, tween)
	tween:Play()
end

local function cancel(list: Tweens)
	for _, tween in list do
		tween:Cancel()
	end
	table.clear(list)
end

-- 文の幅（設計の大きさのピクセル）
local function measure(text: string, size: number, font: Enum.Font): number
	return TextService:GetTextSize(text, size, font, Vector2.new(4096, 4096)).X
end

-- text を幅 box に収める文字の大きさ。size で入らなければ、入る大きさまで（minSize まで）小さくする
local function fitSize(text: string, size: number, box: number, font: Enum.Font, minSize: number): number
	local width = measure(text, size, font)
	if width <= box or width <= 0 then
		return size
	end
	return math.max(minSize, math.floor(size * box / width))
end

-- 演出を軽減するか（窓口の SetEnshutsuKeigen。Auto なら Roblox の設定のモーションの軽減）
local function isKeigen(): boolean
	local ok, reduced = pcall(function(): any
		return (GuiService :: any).ReducedMotionEnabled
	end)
	return GekihaEnshutsu.isKeigen(player:GetAttribute(GekihaEnshutsu.KEIGEN_ATTRIBUTE), ok and reduced == true)
end

-- 警告の間か（戦闘の残り時間を危険の赤で出している間）
local function isKeikoku(): boolean
	local deadline = workspace:GetAttribute(StagePhase.DEADLINE_ATTRIBUTE)
	local remaining = if type(deadline) == "number" then deadline - workspace:GetServerTimeNow() else nil
	return GekihaEnshutsu.isKeikoku(remaining)
end

-- 今の置き場所。再出撃の保護の間（左下の案内と台詞を上へ寄せている間）は、寄せた位置も避けた置き場所
local function currentBasho(): GekihaEnshutsu.Basho
	return if Ui.hudLift() > 0 then bashoLifted else basho
end

-- 数字の文の左端と右端（撃破の表示の枠の中の位置）
local function numberSpan(): (number, number)
	if touchActive then
		local left = labelWidth + TOUCH_LABEL_GAP
		return left, left + countWidth
	end
	return COUNT_RIGHT - countWidth, COUNT_RIGHT
end

-- 数字の文字の大きさを、枠に入る大きさにする
local function fitCount()
	local g = getGui()
	local box = if touchActive then WIDTH - labelWidth - TOUCH_LABEL_GAP else COUNT_RIGHT
	countSize = fitSize(countText, COUNT_SIZE, box, Ui.Font.Heavy, COUNT_MIN_SIZE)
	countWidth = math.min(measure(countText, countSize, Ui.Font.Heavy), box)
	g.count.TextSize = countSize
end

-- 数字を撃破数 raw にする（すぐそのまま出す）
local function setCount(raw: unknown)
	countText = GekihaEnshutsu.countText(raw)
	getGui().count.Text = countText
	fitCount()
end

-- 帯と線の薄れる向きを、PC（左へ薄れる）とタッチの配置（右へ薄れる）で入れ替える
local function mirror(object: Instance, flipped: boolean)
	local fade = object:FindFirstChild("Fade")
	if fade and fade:IsA("UIGradient") then
		fade.Rotation = if flipped then 180 else 0
	end
end

-- 枠の中の並びを、PC（数字は右寄せ、「撃破」は右）とタッチの配置（「撃破」は左、数字は左寄せ）で決める
local function layoutFrame()
	local g = getGui()
	if touchActive then
		local size = math.max(LABEL_SIZE, math.ceil(Config.SmallScreen.MinTextSize / touchScale))
		labelWidth = size * 2 + 4
		g.label.TextSize = size
		g.label.AnchorPoint = Vector2.new(0, 1)
		g.label.Position = UDim2.new(0, 0, 1, -6)
		g.label.Size = UDim2.fromOffset(labelWidth, size + 4)
		g.label.TextXAlignment = Enum.TextXAlignment.Left
		g.count.AnchorPoint = Vector2.new(0, 0.5)
		g.count.Position = UDim2.fromOffset(labelWidth + TOUCH_LABEL_GAP, COUNT_Y)
		g.count.Size = UDim2.fromOffset(WIDTH - labelWidth - TOUCH_LABEL_GAP, COUNT_HEIGHT)
		g.count.TextXAlignment = Enum.TextXAlignment.Left
		g.hikari.AnchorPoint = Vector2.new(0, 0.5)
		g.hikari.Position = UDim2.fromOffset(labelWidth, COUNT_Y)
		g.hikari.Size = UDim2.fromOffset(WIDTH - labelWidth, HIKARI_HEIGHT)
		g.kirikomi.Position = UDim2.fromOffset(labelWidth + 4 + KIRIKOMI_TOUCH_LENGTH / 2, KIRIKOMI_Y)
		g.kirikomi.Size = UDim2.fromOffset(KIRIKOMI_TOUCH_LENGTH, 2)
	else
		labelWidth = LABEL_WIDTH
		g.label.TextSize = LABEL_SIZE
		g.label.AnchorPoint = Vector2.new(1, 1)
		g.label.Position = UDim2.new(1, 0, 1, -6)
		g.label.Size = UDim2.fromOffset(LABEL_WIDTH, LABEL_SIZE + 4)
		g.label.TextXAlignment = Enum.TextXAlignment.Right
		g.count.AnchorPoint = Vector2.new(1, 0.5)
		g.count.Position = UDim2.fromOffset(COUNT_RIGHT, COUNT_Y)
		g.count.Size = UDim2.fromOffset(COUNT_RIGHT, COUNT_HEIGHT)
		g.count.TextXAlignment = Enum.TextXAlignment.Right
		g.hikari.AnchorPoint = Vector2.new(1, 0.5)
		g.hikari.Position = UDim2.fromOffset(COUNT_RIGHT + 6, COUNT_Y)
		g.hikari.Size = UDim2.fromOffset(COUNT_RIGHT + 12, HIKARI_HEIGHT)
		g.kirikomi.Position = UDim2.fromOffset(COUNT_RIGHT - KIRIKOMI_LENGTH / 2, KIRIKOMI_Y)
		g.kirikomi.Size = UDim2.fromOffset(KIRIKOMI_LENGTH, 3)
	end
	mirror(g.obi, touchActive)
	mirror(g.fuchi, touchActive)
	mirror(g.kirikomi, touchActive)
	fitCount()
end

-- 大見出しと札の置き場所を決め直す。タッチの配置は配置の結果から、PC は安全な範囲の実際の大きさと秘計の枚の数から
local function refreshBasho()
	local layout = Ui.touchLayout()
	local placement = layout.placement
	if layout.active and placement then
		basho = GekihaEnshutsu.touchBashoOf(placement, 0)
		bashoLifted = GekihaEnshutsu.touchBashoOf(placement, HUD_LIFT)
		return
	end
	local size = Ui.realSafeAreaSize()
	local hikeiCount = #Hikei.decodeList(player:GetAttribute(Hikei.MOCHIKOMI_ATTRIBUTE))
	basho = GekihaEnshutsu.pcBashoOf(size.X, size.Y, hikeiCount, 0)
	bashoLifted = GekihaEnshutsu.pcBashoOf(size.X, size.Y, hikeiCount, HUD_LIFT)
end

-- 大見出しか札を置き場所 r に置く。タッチの配置は設計の大きさなので、戦闘の画面の倍率を掛ける
local function placeOverlay(object: GuiObject, scaler: UIScale, r: GekihaEnshutsu.Rect, k: number)
	local s = if touchActive then touchScale else 1
	object.Position = UDim2.fromOffset(r.x * s, r.y * s)
	scaler.Scale = k * s
end

-- 作り置きの中から使う番号を選ぶ。空いているものが無ければ、一番早く空くもの（一番古いもの）を使い回す
local function pickIndex(count: number, busyUntilOf: (number) -> number, now: number): number
	local best = 1
	for index = 1, count do
		local busy = busyUntilOf(index)
		if busy <= now then
			return index
		end
		if busy < busyUntilOf(best) then
			best = index
		end
	end
	return best
end

local function takeSoshoku(duration: number): Soshoku
	local g = getGui()
	local now = os.clock()
	local index = pickIndex(#g.soshoku, function(i: number): number
		return g.soshoku[i].busyUntil
	end, now)
	local soshoku = g.soshoku[index]
	cancel(soshoku.tweens)
	soshoku.token += 1
	soshoku.busyUntil = now + duration
	return soshoku
end

-- 数字を scale 倍に広げてから、landing 秒で元の大きさへ着地させる（少し沈んでから戻る）
local function punch(scale: number, landing: number)
	local g = getGui()
	cancel(punchTweens)
	punchToken += 1
	local token = punchToken
	local up = landing * 0.3
	track(punchTweens, g.countScale, up, { Scale = scale })
	task.delay(up, function()
		if token == punchToken then
			track(
				punchTweens,
				g.countScale,
				landing - up,
				{ Scale = 1 },
				Enum.EasingStyle.Back,
				Enum.EasingDirection.Out
			)
		end
	end)
end

-- 数字の後ろの琥珀の光を短く灯す。strength は一番明るいときの透明度、duration は消えるまでの秒数
local function pulseHikari(strength: number, duration: number)
	local g = getGui()
	cancel(hikariTweens)
	hikariToken += 1
	local token = hikariToken
	track(hikariTweens, g.hikari, HIKARI_RISE, { BackgroundTransparency = strength })
	task.delay(HIKARI_RISE, function()
		if token == hikariToken then
			track(hikariTweens, g.hikari, duration, { BackgroundTransparency = 1 })
		end
	end)
end

-- 数字に斬線を1本引く。angle は傾き（度）、delay は引き始めるまでの秒数
local function slash(angle: number, color: Color3, thickness: number, delay: number)
	local left, right = numberSpan()
	local soshoku = takeSoshoku(delay + ZAN_TIME)
	local token = soshoku.token
	local frame = soshoku.frame
	local length = right - left + ZAN_EXTRA
	soshoku.zanzo.Visible = false
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Rotation = angle
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromOffset(0, thickness)
	frame.Position = UDim2.fromOffset((left + right) / 2, COUNT_Y)
	frame.Visible = true
	task.delay(delay, function()
		if token ~= soshoku.token then
			return
		end
		frame.BackgroundTransparency = 0
		track(soshoku.tweens, frame, ZAN_GROW, { Size = UDim2.fromOffset(length, thickness) })
		track(
			soshoku.tweens,
			frame,
			ZAN_TIME - ZAN_GROW,
			{ BackgroundTransparency = 1 },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
	end)
	task.delay(delay + ZAN_TIME, function()
		if token == soshoku.token then
			frame.Visible = false
		end
	end)
end

-- 数字の残像を1つ出し、横へ流しながら消す。delay は出すまでの秒数
local function zanzoNumber(delay: number)
	local g = getGui()
	local soshoku = takeSoshoku(delay + ZANZO_TIME)
	local token = soshoku.token
	local frame, label = soshoku.frame, soshoku.zanzo
	local home = g.count.Position
	frame.Rotation = 0
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = g.count.AnchorPoint
	frame.Position = home
	frame.Size = g.count.Size
	label.Text = countText
	label.TextSize = countSize
	label.TextXAlignment = g.count.TextXAlignment
	label.TextTransparency = 1
	label.Visible = true
	frame.Visible = true
	-- PC は左へ（数字が伸びる側）、タッチの配置は右へ流す
	local drift = if touchActive then ZANZO_DRIFT else -ZANZO_DRIFT
	task.delay(delay, function()
		if token ~= soshoku.token then
			return
		end
		label.TextTransparency = 0.45
		track(soshoku.tweens, frame, ZANZO_TIME, { Position = home + UDim2.fromOffset(drift, 0) })
		track(soshoku.tweens, label, ZANZO_TIME, { TextTransparency = 1 })
	end)
	task.delay(delay + ZANZO_TIME, function()
		if token == soshoku.token then
			frame.Visible = false
			label.Visible = false
		end
	end)
end

-- 「+N」を出し、数字へ吸い込ませる。軽減の間は動かさずに消す
local function showKasan(count: number, landing: number, keigen: boolean)
	local g = getGui()
	local now = os.clock()
	local duration = landing + 0.15
	local index = pickIndex(#g.kasan, function(i: number): number
		return g.kasan[i].busyUntil
	end, now)
	local kasan = g.kasan[index]
	cancel(kasan.tweens)
	kasan.token += 1
	kasan.busyUntil = now + duration
	local token = kasan.token
	local label = kasan.label
	local left, right = numberSpan()
	local from: UDim2
	local to: UDim2
	if touchActive then
		label.AnchorPoint = Vector2.new(0, 0.5)
		label.TextXAlignment = Enum.TextXAlignment.Left
		from = UDim2.fromOffset(right + 16, 10)
		to = UDim2.fromOffset(right - 24, 30)
	else
		label.AnchorPoint = Vector2.new(1, 0.5)
		label.TextXAlignment = Enum.TextXAlignment.Right
		-- 撃破の左に札を置ける画面（左が空いている）では左から、空いていなければ枠の中から吸い込ませる
		local reach = if currentBasho().renzoku then 16 else -8
		from = UDim2.fromOffset(left - reach, 10)
		to = UDim2.fromOffset(left + 24, 30)
	end
	label.Text = GekihaEnshutsu.kasanText(count)
	label.Position = from
	label.TextTransparency = 0
	kasan.stroke.Transparency = 0.05
	kasan.scaler.Scale = 1
	label.Visible = true
	if keigen then
		track(kasan.tweens, label, duration, { TextTransparency = 1 }, Enum.EasingStyle.Linear)
		track(kasan.tweens, kasan.stroke, duration, { Transparency = 1 }, Enum.EasingStyle.Linear)
	else
		track(kasan.tweens, label, landing, { Position = to }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		track(
			kasan.tweens,
			kasan.scaler,
			landing,
			{ Scale = KASAN_SHRINK },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		task.delay(landing * 0.55, function()
			if token ~= kasan.token then
				return
			end
			track(kasan.tweens, label, landing * 0.45, { TextTransparency = 1 })
			track(kasan.tweens, kasan.stroke, landing * 0.45, { Transparency = 1 })
		end)
	end
	task.delay(duration, function()
		if token == kasan.token then
			label.Visible = false
		end
	end)
end

-- 札に text を color で出す。置き場所が無ければ出さずに false。pop なら（軽減の間を除いて）少し広げてから戻す
local function showTag(text: string, color: Color3, pop: boolean): boolean
	local g = getGui()
	local current = currentBasho()
	local r = current.renzoku
	cancel(renzokuTweens)
	renzokuToken += 1
	if not r then
		g.renzoku.Visible = false
		return false
	end
	placeOverlay(g.renzoku, g.renzokuScale, r, current.renzokuScale)
	g.renzokuText.Text = text
	g.renzokuText.TextColor3 = color
	g.renzokuText.TextTransparency = 0
	g.renzokuStroke.Transparency = 0.05
	g.renzokuObi.BackgroundTransparency = RENZOKU_OBI_TRANSPARENCY
	g.renzokuKirikomi.BackgroundTransparency = 0
	g.renzoku.Visible = true
	if pop and not isKeigen() then
		local base = g.renzokuScale.Scale
		g.renzokuScale.Scale = base * RENZOKU_POP
		track(renzokuTweens, g.renzokuScale, 0.2, { Scale = base }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	end
	return true
end

-- 札を静かに消す
local function fadeTag()
	local g = getGui()
	cancel(renzokuTweens)
	renzokuToken += 1
	local token = renzokuToken
	track(renzokuTweens, g.renzokuText, RENZOKU_FADE, { TextTransparency = 1 })
	track(renzokuTweens, g.renzokuStroke, RENZOKU_FADE, { Transparency = 1 })
	track(renzokuTweens, g.renzokuObi, RENZOKU_FADE, { BackgroundTransparency = 1 })
	track(renzokuTweens, g.renzokuKirikomi, RENZOKU_FADE, { BackgroundTransparency = 1 })
	task.delay(RENZOKU_FADE, function()
		if token == renzokuToken then
			g.renzoku.Visible = false
		end
	end)
end

-- 札に連続撃破の数を出す（節目の文を出している間は、節目の後に出す）
local function showRenzoku(count: number, agatta: boolean)
	renzokuCount = count
	if not renzokuFushime then
		showTag(GekihaEnshutsu.renzokuText(count), HudIsho.Color.UsuKin, agatta)
	end
end

-- 連続撃破が途切れたので札を消す（節目の文を出している間は、節目の後に消す）
local function endRenzoku()
	renzokuCount = nil
	if not renzokuFushime and getGui().renzoku.Visible then
		fadeTag()
	end
end

-- 札に節目の文を金色で出す（端に縮めた節目）。出し終えたら、続いている連続撃破の数に戻すか消す
local function showFushimeOnTag(fushime: GekihaEnshutsu.Fushime)
	tagFushimeToken += 1
	local token = tagFushimeToken
	renzokuFushime = showTag(fushime.text, HudIsho.Color.Kin, true)
	if not renzokuFushime then
		return
	end
	task.delay(fushime.duration, function()
		if token ~= tagFushimeToken then
			return
		end
		renzokuFushime = false
		local count = renzokuCount
		if count then
			showTag(GekihaEnshutsu.renzokuText(count), HudIsho.Color.UsuKin, false)
		else
			fadeTag()
		end
	end)
end

-- 大見出しを置き場所 r（倍率 k）に出す。軽減の間は文字だけを出し入れする
local function showMidashi(fushime: GekihaEnshutsu.Fushime, r: GekihaEnshutsu.Rect, k: number, keigen: boolean)
	local g = getGui()
	cancel(fushimeTweens)
	fushimeToken += 1
	local token = fushimeToken
	local kaku = math.clamp(fushime.kaku, 1, #GekihaEnshutsu.FUSHIME_TEXT_SIZES)
	local textSize = fitSize(
		fushime.text,
		GekihaEnshutsu.FUSHIME_TEXT_SIZES[kaku],
		GekihaEnshutsu.FUSHIME_WIDTH - MIDASHI_PADDING * 2,
		Ui.Font.Heavy,
		GekihaEnshutsu.FUSHIME_TEXT_SIZES[1]
	)
	placeOverlay(g.fushime, g.fushimeScale, r, k)
	g.midashi.Text = fushime.text
	g.midashi.TextSize = textSize
	g.midashi.TextTransparency = 1
	g.midashiStroke.Transparency = 1
	for _, zanzo in g.zanzo do
		zanzo.Visible = false
	end
	for _, bar in g.sumi do
		bar.Visible = false
	end
	for _, line in g.kin do
		line.Visible = false
	end
	g.fushime.Visible = true
	local home = UDim2.fromOffset(0, 0)
	if keigen then
		g.midashi.Position = home
		track(fushimeTweens, g.midashi, 0.12, { TextTransparency = 0 })
		track(fushimeTweens, g.midashiStroke, 0.12, { Transparency = 0.05 })
	else
		-- 文字は右から少し入ってくる
		g.midashi.Position = home + UDim2.fromOffset(MIDASHI_SLIDE, 0)
		track(
			fushimeTweens,
			g.midashi,
			0.16,
			{ Position = home, TextTransparency = 0 },
			Enum.EasingStyle.Back,
			Enum.EasingDirection.Out
		)
		track(fushimeTweens, g.midashiStroke, 0.12, { Transparency = 0.05 })
		-- 墨の扇形。右の端の要から、筆の線を少しずつずらして左へ開く
		local thickness = SENKEI_THICKNESS[kaku]
		for index, bar in g.sumi do
			if index > SENKEI_COUNTS[kaku] then
				continue
			end
			local angle = 180 + SENKEI_ANGLES[index]
			local radians = math.rad(angle)
			local length = SENKEI_LENGTH * (1 - (index - 1) * 0.06)
			bar.Rotation = angle
			bar.Size = UDim2.fromOffset(0, thickness)
			bar.Position = UDim2.fromOffset(SENKEI_PIVOT_X, SENKEI_PIVOT_Y)
			bar.BackgroundTransparency = 0.1
			bar.Visible = true
			local target = UDim2.fromOffset(
				SENKEI_PIVOT_X + math.cos(radians) * length / 2,
				SENKEI_PIVOT_Y + math.sin(radians) * length / 2
			)
			task.delay((index - 1) * 0.025, function()
				if token == fushimeToken then
					track(
						fushimeTweens,
						bar,
						0.16,
						{ Size = UDim2.fromOffset(length, thickness), Position = target },
						Enum.EasingStyle.Quart,
						Enum.EasingDirection.Out
					)
				end
			end)
		end
		-- 金色の切り返し（500ごとから1本、1000ごとは2本）
		for index, line in g.kin do
			if index > kaku - 1 then
				continue
			end
			local center = KIN_CENTERS[index]
			line.Rotation = KIN_ANGLES[index]
			line.Position = UDim2.fromOffset(center.X, center.Y)
			line.Size = UDim2.fromOffset(0, KIN_THICKNESS)
			line.BackgroundTransparency = 0
			line.Visible = true
			task.delay(0.08 + (index - 1) * 0.09, function()
				if token ~= fushimeToken then
					return
				end
				track(fushimeTweens, line, 0.08, { Size = UDim2.fromOffset(KIN_LENGTH, KIN_THICKNESS) })
				track(
					fushimeTweens,
					line,
					0.45,
					{ BackgroundTransparency = 1 },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
			end)
		end
		-- 文字の残像（500ごとから）。大見出しの文字から左へ流して消す
		for index, zanzo in g.zanzo do
			if index > kaku - 1 then
				continue
			end
			zanzo.Text = fushime.text
			zanzo.TextSize = textSize
			zanzo.Position = home
			zanzo.TextTransparency = 1
			zanzo.Visible = true
			task.delay(0.1 + (index - 1) * 0.06, function()
				if token ~= fushimeToken then
					return
				end
				zanzo.TextTransparency = 0.5
				track(fushimeTweens, zanzo, 0.38, {
					Position = home - UDim2.fromOffset(MIDASHI_ZANZO_DRIFT * index, 0),
					TextTransparency = 1,
				})
			end)
		end
	end
	-- 出す秒数の終わりに向けて消す
	task.delay(math.max(fushime.duration - FADE_OUT, 0), function()
		if token ~= fushimeToken then
			return
		end
		track(fushimeTweens, g.midashi, FADE_OUT, { TextTransparency = 1 })
		track(fushimeTweens, g.midashiStroke, FADE_OUT, { Transparency = 1 })
		for _, bar in g.sumi do
			track(fushimeTweens, bar, FADE_OUT, { BackgroundTransparency = 1 })
		end
	end)
	task.delay(fushime.duration, function()
		if token == fushimeToken then
			g.fushime.Visible = false
		end
	end)
end

-- 撃破の音を鳴らす。節目の音は、鳴っているほかの撃破の音を止めて鳴らす
local function playOto(list: { GekihaEnshutsu.Oto }, fushime: boolean)
	if #list == 0 then
		return
	end
	local now = os.clock()
	local free = 0
	for _, slot in otoSlots do
		if not slot.sound.IsPlaying then
			free += 1
		end
	end
	if not GekihaEnshutsu.otoKyoka(lastOtoAt, now, free, fushime) then
		return
	end
	local logging = ReplicatedStorage.Shared.SoundPlayer:GetAttribute("Log") == true
	local used: { OtoSlot } = {}
	for _, oto in list do
		local definition = Sounds.get(oto.Sound)
		if not definition then
			continue
		end
		local slot: OtoSlot? = nil
		for _, candidate in otoSlots do
			if not candidate.sound.IsPlaying and not table.find(used, candidate) then
				slot = candidate
				break
			end
		end
		if not slot and fushime then
			for _, candidate in otoSlots do
				if not candidate.fushime and not table.find(used, candidate) then
					slot = candidate
					break
				end
			end
		end
		if not slot then
			break
		end
		table.insert(used, slot)
		slot.sound:Stop()
		slot.sound.SoundId = `rbxassetid://{definition.id}`
		slot.sound.Volume = oto.Volume
		slot.sound.PlaybackSpeed = oto.Speed
		slot.fushime = fushime
		slot.sound:Play()
		if logging then
			print(string.format("[Sound] %s クライアント %.2f 撃破", oto.Sound, workspace:GetServerTimeNow()))
		end
	end
	lastOtoAt = now
end

-- 確認用の Attribute に、出した飾りを書く
local function record(flush: GekihaEnshutsu.Flush, katachi: GekihaEnshutsu.Katachi?, keigen: boolean)
	local frame = getGui().frame
	kasanKaisu += 1
	frame:SetAttribute("KasanKaisu", kasanKaisu)
	frame:SetAttribute("SaigoKasan", flush.kasan.count)
	frame:SetAttribute("RenzokuDankai", flush.renzoku.dankai)
	frame:SetAttribute("Keigen", keigen)
	local fushime = flush.fushime
	if fushime then
		fushimeKaisu += 1
		frame:SetAttribute("FushimeKaisu", fushimeKaisu)
		frame:SetAttribute("SaigoFushime", fushime.text)
		frame:SetAttribute("SaigoKatachi", katachi)
	end
end

-- 連続撃破が途切れる時刻に、途切れたかを確かめる（最後に頼んだ確かめだけを行う）
local function scheduleExpire()
	local deadline = GekihaEnshutsu.renzokuDeadline(state)
	if not deadline then
		return
	end
	expireToken += 1
	local token = expireToken
	task.delay(math.max(deadline - os.clock(), 0) + EXPIRE_SLACK, function()
		if token == expireToken and GekihaEnshutsu.expire(state, os.clock()) then
			endRenzoku()
		end
	end)
end

-- 窓を閉じた飾りを出す
local function play(flush: GekihaEnshutsu.Flush)
	local keigen = isKeigen()
	local kasan = flush.kasan
	local renzoku = flush.renzoku
	if not keigen then
		punch(kasan.punch, kasan.landing)
		pulseHikari(if kasan.matome then HIKARI_MATOME else HIKARI_SINGLE, kasan.landing)
		-- 斬線は段階の数だけ（段階の手前と1段階は1本）。2段階から数字の残像を添える
		for index = 1, math.min(math.max(renzoku.dankai, 1), #ZAN_ANGLES) do
			slash(ZAN_ANGLES[index], ZAN_COLOR, ZAN_THICKNESS, (index - 1) * 0.04)
		end
		if renzoku.dankai >= 2 then
			zanzoNumber(0.02)
		end
	end
	if kasan.matome then
		showKasan(kasan.count, kasan.landing, keigen)
	end
	if renzoku.dankai >= 1 then
		showRenzoku(renzoku.count, renzoku.agatta)
	end
	local fushime = flush.fushime
	local katachi: GekihaEnshutsu.Katachi? = nil
	if fushime then
		local current = currentBasho()
		local r = current.fushime
		katachi = GekihaEnshutsu.katachiOf(isKeikoku(), r ~= nil)
		local kaku = math.clamp(fushime.kaku, 1, #params.FushimePunch)
		if katachi == "Midashi" and r then
			showMidashi(fushime, r, current.fushimeScale, keigen)
		else
			showFushimeOnTag(fushime)
		end
		if not keigen then
			-- 数字を節目の倍率で広げ、端に縮めたときは金の斬線を2本引く。1000ごとは数字の残像も出す
			punch(params.FushimePunch[kaku], params.LandingMax)
			pulseHikari(HIKARI_FUSHIME, params.LandingMax * 2)
			if katachi == "Hashi" then
				slash(-20, HudIsho.Color.Kin, 4, 0)
				slash(12, HudIsho.Color.Kin, 4, 0.08)
			end
			if kaku >= 3 then
				zanzoNumber(0)
				zanzoNumber(0.1)
			end
		end
	end
	local otos, isFushime = GekihaEnshutsu.otoOf(flush)
	playOto(otos, isFushime)
	record(flush, katachi, keigen)
	scheduleExpire()
end

-- 出している飾りと音をすべて止める（戦闘の外に出たとき、配置や軽減を切り替えたとき）。まとめている途中の加算と
-- 連続撃破の数え方（GekihaEnshutsu の状態）はそのままにし、次の飾りから出し直す
local function stopAll()
	local g = gui
	if not g then
		return
	end
	fushimeToken += 1
	renzokuToken += 1
	tagFushimeToken += 1
	punchToken += 1
	hikariToken += 1
	cancel(punchTweens)
	cancel(hikariTweens)
	cancel(renzokuTweens)
	cancel(fushimeTweens)
	g.countScale.Scale = 1
	g.hikari.BackgroundTransparency = 1
	for _, kasan in g.kasan do
		cancel(kasan.tweens)
		kasan.token += 1
		kasan.busyUntil = 0
		kasan.label.Visible = false
	end
	for _, soshoku in g.soshoku do
		cancel(soshoku.tweens)
		soshoku.token += 1
		soshoku.busyUntil = 0
		soshoku.frame.Visible = false
		soshoku.zanzo.Visible = false
	end
	g.fushime.Visible = false
	g.renzoku.Visible = false
	renzokuCount = nil
	renzokuFushime = false
	for _, slot in otoSlots do
		slot.sound:Stop()
	end
end

-- 撃破数が変わった。数字はすぐ変え、増えた分は窓にまとめて、窓を閉じる時刻に飾りを出す
local function onGekihasu()
	local raw = player:GetAttribute("Gekihasu")
	setCount(raw)
	local closesAt = GekihaEnshutsu.observe(state, raw, os.clock(), player:GetAttribute(GekihaEnshutsu.SYNC_ATTRIBUTE))
	if not closesAt then
		return
	end
	flushToken += 1
	local token = flushToken
	task.delay(math.max(closesAt - os.clock(), 0), function()
		if token ~= flushToken then
			return
		end
		local flush = GekihaEnshutsu.flush(state)
		if flush then
			play(flush)
		end
	end)
end

-- 同期の印が変わった（窓口の SetGekihasu・出撃の初期化）。今の撃破数を飾りを出さずに基準にする（撃破数が後から届いたときは、
-- 印と同じ値なので observe が同期として読む）
local function onSync()
	local raw = player:GetAttribute("Gekihasu")
	setCount(raw)
	GekihaEnshutsu.sync(state, raw)
	endRenzoku()
end

-- タッチの配置が変わった。枠の中の並びと置き場所を決め直し、出している飾りは止める
local function applyTouchLayout(layout: Ui.TouchLayout)
	touchActive = layout.active
	touchScale = layout.scale
	stopAll()
	layoutFrame()
	refreshBasho()
end

-- 飾ってよいかを決め直す（戦闘のフェーズの出撃メンバーで、イベントシーンを再生していない間）。外れたら飾りを止める
function GekihaHyoji.refreshActive()
	if not gui then
		return
	end
	local partyState = PartyClient.get()
	local me = PartyClient.me()
	local active = BattleStatus.isVisible(
		if partyState then partyState.phase else nil,
		me == nil or me.waiting,
		not eventVisibleOf()
	)
	if active ~= state.active then
		GekihaEnshutsu.setActive(state, active, player:GetAttribute("Gekihasu"))
		if not active then
			stopAll()
		end
	end
end

-- 「+N」1つを作る
local function buildKasan(index: number): Kasan
	local label = Ui.text({
		Name = `Kasan{index}`,
		Size = UDim2.fromOffset(KASAN_WIDTH, KASAN_HEIGHT),
		Font = Ui.Font.Heavy,
		TextSize = KASAN_SIZE,
		TextColor3 = HudIsho.Color.Kin,
		ZIndex = 7,
		Visible = false,
		Active = false,
	})
	local stroke = HudIsho.rinkaku(label, 2)
	local scaler: UIScale = Ui.create("UIScale", { Name = "Shrink", Parent = label })
	return { label = label, stroke = stroke, scaler = scaler, tweens = {}, token = 0, busyUntil = 0 }
end

-- 短命の飾り1つを作る（斬線の線と、数字の残像の文字）
local function buildSoshoku(index: number): Soshoku
	local zanzo = Ui.text({
		Name = "Zanzo",
		Size = UDim2.fromScale(1, 1),
		Font = Ui.Font.Heavy,
		TextSize = COUNT_SIZE,
		TextColor3 = HudIsho.Color.Kohaku,
		Visible = false,
		Active = false,
	})
	local frame: Frame = Ui.create("Frame", {
		Name = `Soshoku{index}`,
		BackgroundColor3 = ZAN_COLOR,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 6,
		Visible = false,
		Active = false,
	}, {
		-- 斬線の両端を薄くする
		Ui.create("UIGradient", {
			Transparency = HudIsho.sequence({ { 0, 1 }, { 0.2, 0 }, { 0.8, 0 }, { 1, 1 } }),
		}),
		zanzo,
	})
	return { frame = frame, zanzo = zanzo, tweens = {}, token = 0, busyUntil = 0 }
end

-- 撃破の表示の枠（Gekihasu）と、大見出しと札を置く画面全体の層（GekihaEnshutsu）を作る。HUDController が HUD の
-- ScreenGui に入れる。枠は右下に置き、タッチの配置では左上へ移す（Ui.fitTouchLayout。TouchLayout.gekihasuOf）
function GekihaHyoji.build(): (Frame, Frame)
	local count = Ui.text({
		Name = "Count",
		Font = Ui.Font.Heavy,
		TextSize = COUNT_SIZE,
		Text = "0",
		ZIndex = 5,
		Active = false,
	})
	HudIsho.kinMoji(count, 2.5)
	local countScale: UIScale = Ui.create("UIScale", { Name = "Punch", Parent = count })
	local label = Ui.text({
		Name = "Label",
		Font = Ui.Font.Bold,
		TextSize = LABEL_SIZE,
		TextColor3 = HudIsho.Color.UsuKin,
		TextYAlignment = Enum.TextYAlignment.Bottom,
		Text = "撃破",
		ZIndex = 5,
		Active = false,
	})
	HudIsho.rinkaku(label, 1.5)
	local obi = HudIsho.obi({
		Name = "Obi",
		Position = UDim2.fromOffset(0, OBI_TOP),
		Size = UDim2.new(1, 0, 0, OBI_HEIGHT),
		ZIndex = 1,
	}, OBI_TRANSPARENCY, "Left")
	local fuchi = HudIsho.kirikomi({
		Name = "Fuchi",
		Position = UDim2.fromOffset(WIDTH / 2, OBI_TOP),
		Size = UDim2.fromOffset(WIDTH, 1),
		ZIndex = 2,
	}, HudIsho.Color.Kinzoku, 0, "Left")
	local kirikomi = HudIsho.kirikomi({
		Name = "Kirikomi",
		Size = UDim2.fromOffset(KIRIKOMI_LENGTH, 3),
		ZIndex = 3,
	}, HudIsho.Color.Kohaku, KIRIKOMI_ANGLE, "Left")
	local hikari: Frame = Ui.create("Frame", {
		Name = "Hikari",
		BackgroundColor3 = HudIsho.Color.Kohaku,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 2,
		Active = false,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		Ui.create("UIGradient", {
			Transparency = HudIsho.sequence({ { 0, 1 }, { 0.5, 0.2 }, { 1, 1 } }),
		}),
	})

	local kasanList: { Kasan } = {}
	local soshokuList: { Soshoku } = {}
	local children: { Instance } = { obi, fuchi, hikari, kirikomi, count, label }
	for index = 1, params.KasanMax do
		local kasan = buildKasan(index)
		table.insert(kasanList, kasan)
		table.insert(children, kasan.label)
	end
	for index = 1, params.SoshokuMax do
		local soshoku = buildSoshoku(index)
		table.insert(soshokuList, soshoku)
		table.insert(children, soshoku.frame)
	end
	local frame: Frame = Ui.create("Frame", {
		Name = "Gekihasu",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -MARGIN, 1, -MARGIN),
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		BackgroundTransparency = 1,
		Active = false,
	}, children)

	-- 連続撃破の札。暗い帯に右寄せの文と、下に琥珀の斜めの線
	local renzokuText = Ui.text({
		Name = "Text",
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, -RENZOKU_PADDING, 1, 0),
		Font = Ui.Font.Bold,
		TextSize = GekihaEnshutsu.RENZOKU_TEXT_SIZE,
		TextColor3 = HudIsho.Color.UsuKin,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 3,
		Active = false,
	})
	local renzokuStroke = HudIsho.rinkaku(renzokuText, 1.5)
	local renzokuObi = HudIsho.obi({
		Name = "Obi",
		Size = UDim2.fromScale(1, 1),
		ZIndex = 1,
	}, RENZOKU_OBI_TRANSPARENCY, "Left")
	local renzokuKirikomi = HudIsho.kirikomi({
		Name = "Kirikomi",
		Position = UDim2.new(0.55, 0, 1, -2),
		Size = UDim2.new(0.9, 0, 0, 2),
		ZIndex = 2,
	}, HudIsho.Color.Kohaku, -3, "Left")
	local renzokuScale: UIScale = Ui.create("UIScale", { Name = "Scale" })
	local renzoku: Frame = Ui.create("Frame", {
		Name = "Renzoku",
		Size = UDim2.fromOffset(GekihaEnshutsu.RENZOKU_WIDTH, GekihaEnshutsu.RENZOKU_HEIGHT),
		BackgroundTransparency = 1,
		Visible = false,
		Active = false,
	}, { renzokuScale, renzokuObi, renzokuKirikomi, renzokuText })

	-- 節目の大見出し。墨の扇形・金色の切り返し・文字の残像・文字
	local midashi = Ui.text({
		Name = "Midashi",
		Size = UDim2.fromOffset(GekihaEnshutsu.FUSHIME_WIDTH - MIDASHI_PADDING, GekihaEnshutsu.FUSHIME_HEIGHT),
		Font = Ui.Font.Heavy,
		TextSize = GekihaEnshutsu.FUSHIME_TEXT_SIZES[1],
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 4,
		Active = false,
	})
	local midashiStroke = HudIsho.kinMoji(midashi, 3, HudIsho.Color.Kin)
	local fushimeScale: UIScale = Ui.create("UIScale", { Name = "Scale" })
	local fushimeChildren: { Instance } = { fushimeScale, midashi }
	local sumi: { Frame } = {}
	for index = 1, #SENKEI_ANGLES do
		local bar: Frame = Ui.create("Frame", {
			Name = `Sumi{index}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = HudIsho.Color.Sumi,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 1,
			Visible = false,
			Active = false,
		}, {
			-- 要の側を濃く、先を薄くする（傾きで線の左端が要の側になる）
			Ui.create("UIGradient", {
				Transparency = HudIsho.sequence({ { 0, 0.05 }, { 0.6, 0.35 }, { 1, 1 } }),
			}),
		})
		table.insert(sumi, bar)
		table.insert(fushimeChildren, bar)
	end
	local kin: { Frame } = {}
	for index = 1, #KIN_ANGLES do
		local line: Frame = Ui.create("Frame", {
			Name = `Kin{index}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = HudIsho.Color.Kin,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 3,
			Visible = false,
			Active = false,
		}, {
			Ui.create("UIGradient", {
				Transparency = HudIsho.sequence({ { 0, 1 }, { 0.15, 0 }, { 0.85, 0 }, { 1, 1 } }),
			}),
		})
		table.insert(kin, line)
		table.insert(fushimeChildren, line)
	end
	local zanzo: { TextLabel } = {}
	for index = 1, 2 do
		local copy = Ui.text({
			Name = `Zanzo{index}`,
			Size = midashi.Size,
			Font = Ui.Font.Heavy,
			TextSize = GekihaEnshutsu.FUSHIME_TEXT_SIZES[1],
			TextColor3 = HudIsho.Color.Kohaku,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextTransparency = 1,
			ZIndex = 2,
			Visible = false,
			Active = false,
		})
		table.insert(zanzo, copy)
		table.insert(fushimeChildren, copy)
	end
	local fushime: Frame = Ui.create("Frame", {
		Name = "Fushime",
		Size = UDim2.fromOffset(GekihaEnshutsu.FUSHIME_WIDTH, GekihaEnshutsu.FUSHIME_HEIGHT),
		BackgroundTransparency = 1,
		Visible = false,
		Active = false,
	}, fushimeChildren)

	local overlay: Frame = Ui.create("Frame", {
		Name = "GekihaEnshutsu",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 5,
		Active = false,
	}, { renzoku, fushime })

	gui = {
		frame = frame,
		count = count,
		countScale = countScale,
		label = label,
		obi = obi,
		fuchi = fuchi,
		kirikomi = kirikomi,
		hikari = hikari,
		kasan = kasanList,
		soshoku = soshokuList,
		overlay = overlay,
		renzoku = renzoku,
		renzokuScale = renzokuScale,
		renzokuObi = renzokuObi,
		renzokuKirikomi = renzokuKirikomi,
		renzokuText = renzokuText,
		renzokuStroke = renzokuStroke,
		fushime = fushime,
		fushimeScale = fushimeScale,
		midashi = midashi,
		midashiStroke = midashiStroke,
		zanzo = zanzo,
		sumi = sumi,
		kin = kin,
	}
	layoutFrame()
	return frame, overlay
end

-- 撃破数と配置の変化を購読して始める。isEventVisible は HUD を出しているか（イベントシーンの再生中でないか）
function GekihaHyoji.start(isEventVisible: () -> boolean)
	eventVisibleOf = isEventVisible
	for index = 1, params.OtoMax do
		local sound = Instance.new("Sound")
		sound.Name = `GekihaOto{index}`
		sound.Parent = SoundService
		table.insert(otoSlots, { sound = sound, fushime = false })
	end
	player:GetAttributeChangedSignal("Gekihasu"):Connect(onGekihasu)
	player:GetAttributeChangedSignal(GekihaEnshutsu.SYNC_ATTRIBUTE):Connect(onSync)
	player:GetAttributeChangedSignal(Hikei.MOCHIKOMI_ATTRIBUTE):Connect(refreshBasho)
	-- 演出の軽減を切り替えたら、出している飾りを止める（次の飾りから切り替える）
	player:GetAttributeChangedSignal(GekihaEnshutsu.KEIGEN_ATTRIBUTE):Connect(stopAll)
	pcall(function()
		GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(stopAll)
	end)
	PartyClient.changed:Connect(GekihaHyoji.refreshActive)
	Ui.onTouchLayoutChanged(applyTouchLayout)
	Ui.onSafeAreaChanged(refreshBasho)
	applyTouchLayout(Ui.touchLayout())
	local raw = player:GetAttribute("Gekihasu")
	setCount(raw)
	GekihaEnshutsu.sync(state, raw)
	GekihaHyoji.refreshActive()
end

return GekihaHyoji
