--!strict
-- 撃破の表示（#182）。HUD の右下（タッチの配置では左上）に本人の撃破数を大きい太字の数字と小さい「撃破」で出し、
-- 撃破数が増えたら加算・連続撃破・節目の飾りと音を添える。判断は ReplicatedStorage.Shared.GekihaEnshutsu、
-- 仮の値は Config.luau の GekihaEnshutsu 節にある。HUDController が部品を作らせて HUD の ScreenGui に入れる。
--
-- - 数字は Player の Attribute の Gekihasu（サーバーが決めた本人の撃破数）を、届いたらすぐそのまま出す。桁が変わっても、
--   PC は数字の右端、タッチの配置は左端を動かさず、枠に入らない桁数では文字を小さくする（並びは GekihaEnshutsu の wakuOf・suujiOf）
-- - 意匠は暗い帯（左へ薄れる）・薄い金属の縁・琥珀の短い斜線（HudIsho）。数字は白から薄い金へ移る太字に暗い縁取り。
--   帯は枠の上端から上部の戦況の帯と同じ高さで描き、数字の上にも余白をあける（タッチの配置では、横に並ぶ上部の戦況の帯と
--   上端と下端がそろう。#182 の PM判断 10/21）。PC は数字のすぐ右に縦書きの「撃破」を寄せ（数字と見出しを1つのまとまりにする。
--   #182 の PM判断 10/21 20:52）、タッチの配置は左に読める横書きの「撃破」。「撃破」と数字の間は HUD の間隔の決まり（Kumi）
-- - 加算：1体は数字を小さく広げ、琥珀の光と短い斬線。2体以上は「+N」が短く動いて数字へ吸い込まれ、数字を大きく広げる。
--   連続撃破の段階が上がるほど斬線を増やし（2段階から数字の残像）、札に「連続撃破 N」を出して、途切れたら静かに消す。
--   札は PC では撃破の直上の帯（右下の秘計の枚→連続撃破→撃破の一群）、タッチの配置では撃破の右。段階（3/10/20 体）で文字を
--   白→薄い金→金にし、段階が上がったときに墨の払い・短い朱の斬線・金の飛沫を足す（GekihaEnshutsu.renzokuMieOf）。
--   札を置けない画面（タッチの配置の多く。GekihaEnshutsu.fudaOkibaOf）では、連続撃破と端に縮めた節目の文を、知らせの並び
--   （右上、ミニマップの左）の先頭の枠に一時に出す（#182 の PM判断 2026-10-22 09:45。枠は HikeiNoticeController が
--   setShiraseWaku で渡す。危機の知らせを先にし、ほかの知らせを消さない決まりは DaiEnshutsu.gekihaWakuOf。枠でも見出しと数を
--   分け、段階が上がったら数だけを広げて、払い・朱の斬線・飛沫を枠の中に出す）
-- - 節目：置き場所（GekihaEnshutsu の pcBashoOf・touchBashoOf）に大見出しを出す。墨の扇形が開き（約 0.12 秒で入る）、白から金の
--   大見出しと金の飛沫、500ごとから金色の切り返しと文字の残像、1000ごとは切り返しを2本にして数字の残像も出し、格の秒数
--   （FushimeTime）の後に DaiEnshutsu 節の Kieru 秒で消す。大演出は同時に1件で、危機（DaiEnshutsuKanri）・置けない画面・自分の
--   秘計の払い・拠点の制圧の払いの間は端に縮め、札に節目の文を金色で出し、数字を広げて金の斬線を引く。出している大見出しは、
--   自分の秘計の払いか拠点の制圧の払いか危機が始まったら打ち切って薄く消す
-- - 演出の軽減の間は、広げる・動かす・残像・光・扇形・斬線を止め、数字と「+N」と札と大見出しの文だけを出し入れする
-- - 音は本人にだけ鳴らす（OtoMax 個の Sound を使い回す）。窓口の LogSound を入れている間は [Sound] の行を出す
-- - 部品は Config の数（大見出し・「+N」・飾り）だけ作り置きして使い回し、動かしている Tween は使い回す前に止める。
--   毎フレームの見回りはせず、窓を閉じる時刻と連続撃破が途切れる時刻だけ task.delay で待つ
-- - 戦闘のフェーズの出撃メンバーで、イベントシーンを再生していない間だけ飾る。外れたら出している飾りと音を止める
-- - どの部品も入力を受け取らない（Active は false）
-- - テストプレイでの確認用に、数字は PlayerGui.HUD.Gekihasu.Count、札は PlayerGui.HUD.GekihaEnshutsu.Renzoku の Attribute の Moji（見出しは Midashi、数は Suuji、窓の残りの細線は Nokori）、
--   大見出しは PlayerGui.HUD.GekihaEnshutsu.Fushime の Midashi で読める。Gekihasu の Attribute に、出した加算の回数
--   （KasanKaisu）・最後の加算の体数（SaigoKasan）・連続撃破の段階（RenzokuDankai）・出した節目の回数（FushimeKaisu）・
--   最後の節目の文（SaigoFushime）と出し方（SaigoKatachi。Midashi か Hashi）・その時の危機（SaigoKiki）・演出の軽減（Keigen）・
--   打ち切った大見出しの回数（UchikiriKaisu）と、最後に札を出した場所（FudaOkiba。Fuda か Shirase）を書く

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local BattleStatus = require(ReplicatedStorage.Shared.BattleStatus)
local Config = require(ReplicatedStorage.Shared.Config)
local DaiEnshutsu = require(ReplicatedStorage.Shared.DaiEnshutsu)
local GekihaEnshutsu = require(ReplicatedStorage.Shared.GekihaEnshutsu)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local HudKankaku = require(ReplicatedStorage.Shared.HudKankaku)
local Sounds = require(ReplicatedStorage.Shared.Sounds)
local DaiEnshutsuKanri = require(script.Parent.DaiEnshutsuKanri)
local HudIsho = require(script.Parent.HudIsho)
local PartyClient = require(script.Parent.PartyClient)
local Ui = require(script.Parent.Ui)

local GekihaHyoji = {}

local player = Players.LocalPlayer
local params = Config.GekihaEnshutsu

-- 画面の端からの余白（HUD の間隔の決まりの HudKankaku.Hashi。ReplicatedStorage.Shared.TouchLayout の SCREEN_MARGIN も読む）と、
-- 撃破の表示の枠（設計の大きさのピクセル。TouchLayout の GEKIHASU_WIDTH・GEKIHASU_HEIGHT と同じ値）
local MARGIN = HudKankaku.Hashi
local WIDTH = GekihaEnshutsu.WAKU_WIDTH
local HEIGHT = GekihaEnshutsu.WAKU_HEIGHT
-- 数字の文字の大きさ（平常時）と、数字の箱の高さと縦の中心
local COUNT_SIZE = GekihaEnshutsu.COUNT_SIZE
local COUNT_HEIGHT = 64
local COUNT_Y = GekihaEnshutsu.COUNT_Y
-- 帯の上端と高さ（上部の戦況の帯と同じ高さ。タッチの配置では戦況と同じ高さの左上に置くので、上端と下端がそろう）、
-- 帯の地の透明度
local OBI_TOP = 0
local OBI_HEIGHT = BattleStatus.PANEL_HEIGHT
local OBI_TRANSPARENCY = 0.25
-- 数字の下の琥珀の短い斜線（切り込み）の傾き（度。右上がり）。長さと位置は GekihaEnshutsu.wakuOf
local KIRIKOMI_ANGLE = -6
-- 数字の後ろの琥珀の光の高さ
local HIKARI_HEIGHT = 56
-- 「+N」の文字の大きさ（資料の A の 24px）と箱、数字へ吸い込まれるまでに縮める倍率
local KASAN_SIZE = 24
local KASAN_WIDTH = 100
local KASAN_HEIGHT = 28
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
-- 大見出しの文字の右の余白、文字が入ってくる距離と秒数（資料の A の約 0.1〜0.12 秒）、文字の残像を流す距離、
-- 消すのにかける秒数（大演出の Kieru）と、打ち切ったときに消すのにかける秒数
local MIDASHI_PADDING = 20
local MIDASHI_SLIDE = 18
local MIDASHI_IN = 0.12
local MIDASHI_ZANZO_DRIFT = 22
local FADE_OUT = Config.DaiEnshutsu.Kieru
local UCHIKIRI_FADE = 0.15
-- 金の飛沫（小さい金の菱形）の大きさ・飛ぶ秒数・飛ぶ向き（ピクセル）と、大見出しで格ごとに出す数
local SHIBUKI_SIZE = 6
local SHIBUKI_TIME = 0.35
local SHIBUKI_MUKI = { Vector2.new(-46, -24), Vector2.new(-58, 8), Vector2.new(-24, 28), Vector2.new(-30, -36) }
local SHIBUKI_FUSHIME = { 2, 3, 4 }
-- 連続撃破の札の、帯の透明度・消すのにかける秒数（出し直すときに数か節目の文を広げる倍率は GekihaEnshutsu.fudaPopOf）
local RENZOKU_OBI_TRANSPARENCY = 0.3
local RENZOKU_FADE = 0.4
-- 連続撃破の札の墨の払い（帯が右から左へ伸びる秒数）と、短い朱の斬線の長さ・太さ・傾き（度）・出しておく秒数（知らせの並びの
-- 枠の飾りと同じ値。GekihaEnshutsu）
local RENZOKU_HARAI = GekihaEnshutsu.RENZOKU_HARAI_TIME
local SHU_LENGTH = GekihaEnshutsu.RENZOKU_SHU_LENGTH
local SHU_THICKNESS = GekihaEnshutsu.RENZOKU_SHU_THICKNESS
local SHU_ANGLE = GekihaEnshutsu.RENZOKU_SHU_ANGLE
local SHU_TIME = GekihaEnshutsu.RENZOKU_SHU_TIME
-- 連続撃破の札の段階ごとの文字の色（GekihaEnshutsu.renzokuMieOf の iro）
local RENZOKU_IRO: { [GekihaEnshutsu.RenzokuIro]: Color3 } = {
	Shiro = Color3.new(1, 1, 1),
	UsuKin = HudIsho.Color.UsuKin,
	Kin = HudIsho.Color.Kin,
}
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
	-- 札の見出し（「連続撃破」）と数（か節目の文）とその縁取り、数を広げる倍率、窓の残りの細線
	renzokuMidashi: TextLabel,
	renzokuMidashiStroke: UIStroke,
	renzokuSuuji: TextLabel,
	renzokuSuujiStroke: UIStroke,
	renzokuSuujiPop: UIScale,
	renzokuNokori: Frame,
	-- 連続撃破の札の短い朱の斬線と金の飛沫
	renzokuShu: Frame,
	renzokuShibuki: { Frame },
	fushime: Frame,
	fushimeScale: UIScale,
	midashi: TextLabel,
	midashiStroke: UIStroke,
	zanzo: { TextLabel },
	sumi: { Frame },
	kin: { Frame },
	-- 大見出しの金の飛沫
	shibuki: { Frame },
}

local EMPTY_BASHO: GekihaEnshutsu.Basho = { fushime = nil, fushimeScale = 1, renzoku = nil, renzokuScale = 1 }

-- 知らせの並びの先頭の枠（撃破の表示の札を置けない画面で、札の代わりに一時に使う。HikeiNoticeController が渡す）。
-- dasu は札の中身を出す（pop は段階が上がったか節目で、少し広げるか）。kesu は消す（fade なら静かに薄くして消す）
export type ShiraseWaku = {
	dasu: (fuda: GekihaEnshutsu.Fuda, pop: boolean) -> (),
	kesu: (fade: boolean) -> (),
}

local gui: Gui? = nil
local state = GekihaEnshutsu.new()
local shiraseWaku: ShiraseWaku? = nil
-- HUD を出しているか（イベントシーンの再生中でないか。HUDController が渡す）
local eventVisibleOf: () -> boolean = function(): boolean
	return true
end
-- 今の配置（タッチの配置か、その倍率）
local touchActive = false
local touchScale = 1
-- 枠の中の並び（GekihaEnshutsu.wakuOf）と、数字の文と、文字の大きさ・左端と右端（設計の大きさ）
local waku = GekihaEnshutsu.wakuOf(false)
local countText = ""
local suuji: GekihaEnshutsu.Suuji = { size = COUNT_SIZE, left = waku.countRight, right = waku.countRight }
-- 大見出しと札の置き場所（再出撃の保護が無いときと、保護の間）
local basho = EMPTY_BASHO
local bashoLifted = EMPTY_BASHO
-- 待っている処理の番号。止めたり出し直したりしたら進め、古い処理を捨てる
local flushToken = 0
local expireToken = 0
local fushimeToken = 0
local renzokuToken = 0
local renzokuKazariToken = 0
local tagFushimeToken = 0
local punchTweens: Tweens = {}
local hikariTweens: Tweens = {}
local renzokuTweens: Tweens = {}
local renzokuKazariTweens: Tweens = {}
local fushimeTweens: Tweens = {}
local punchToken = 0
local hikariToken = 0
-- 大見出しに出している節目（打ち切ったら札に縮めて出す。出していなければ nil）
local midashiFushime: GekihaEnshutsu.Fushime? = nil
-- 札に出す連続撃破の数（途切れたら nil）と段階、札に節目の文を出しているか（出している間は連続撃破の数を後で出す）
local renzokuCount: number? = nil
local renzokuDankai = 0
local renzokuFushime = false
-- 札を出している場所（撃破の表示の札か、知らせの並びの先頭の枠か。GekihaEnshutsu.fudaOkibaOf）。出していなければ nil
local fudaOkiba: GekihaEnshutsu.FudaOkiba? = nil
local otoSlots: { OtoSlot } = {}
local lastOtoAt: number? = nil
-- 出した加算と節目の回数と、打ち切った大見出しの回数（確認用の Attribute に書く）
local kasanKaisu = 0
local fushimeKaisu = 0
local uchikiriKaisu = 0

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

-- 今の置き場所。再出撃の保護の間（左下の案内と台詞を上へ寄せている間）は、寄せた位置も避けた置き場所
local function currentBasho(): GekihaEnshutsu.Basho
	return if Ui.hudLift() > 0 then bashoLifted else basho
end

-- 数字の文の左端と右端（撃破の表示の枠の中の位置）
local function numberSpan(): (number, number)
	return suuji.left, suuji.right
end

-- 太字の数字の文の幅（設計の大きさのピクセル）
local function measureCount(text: string, size: number): number
	return measure(text, size, Ui.Font.Heavy)
end

-- 数字の文字の大きさを、枠に入る大きさにする（数字の動かない端は GekihaEnshutsu.suujiOf が決める）
local function fitCount()
	suuji = GekihaEnshutsu.suujiOf(countText, waku, measureCount)
	getGui().count.TextSize = suuji.size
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

-- 枠の中の並びを、PC（数字は右寄せ、縦書きの「撃破」は数字のすぐ右）とタッチの配置（横書きの「撃破」は左、数字は左寄せ）で
-- 決める（GekihaEnshutsu.wakuOf）
local function layoutFrame()
	local g = getGui()
	waku = GekihaEnshutsu.wakuOf(touchActive, touchScale)
	local label = waku.label
	g.label.TextSize = waku.labelSize
	g.label.AnchorPoint = Vector2.zero
	g.label.Position = UDim2.fromOffset(label.x, label.y)
	g.label.Size = UDim2.fromOffset(label.width, label.height)
	g.label.LineHeight = 1
	if waku.tate then
		g.label.Text = "撃\n破"
		g.label.TextXAlignment = Enum.TextXAlignment.Center
		g.label.TextYAlignment = Enum.TextYAlignment.Center
		g.count.AnchorPoint = Vector2.new(1, 0.5)
		g.count.Position = UDim2.fromOffset(waku.countRight, COUNT_Y)
		g.count.Size = UDim2.fromOffset(waku.countRight - waku.countLeft, COUNT_HEIGHT)
		g.count.TextXAlignment = Enum.TextXAlignment.Right
		g.hikari.AnchorPoint = Vector2.new(1, 0.5)
		g.hikari.Position = UDim2.fromOffset(waku.countRight + 6, COUNT_Y)
		g.hikari.Size = UDim2.fromOffset(waku.countRight + 12, HIKARI_HEIGHT)
		g.kirikomi.Size = UDim2.fromOffset(waku.kirikomiLength, 3)
	else
		g.label.Text = "撃破"
		g.label.TextXAlignment = Enum.TextXAlignment.Left
		g.label.TextYAlignment = Enum.TextYAlignment.Bottom
		g.count.AnchorPoint = Vector2.new(0, 0.5)
		g.count.Position = UDim2.fromOffset(waku.countLeft, COUNT_Y)
		g.count.Size = UDim2.fromOffset(waku.countRight - waku.countLeft, COUNT_HEIGHT)
		g.count.TextXAlignment = Enum.TextXAlignment.Left
		g.hikari.AnchorPoint = Vector2.new(0, 0.5)
		g.hikari.Position = UDim2.fromOffset(label.width, COUNT_Y)
		g.hikari.Size = UDim2.fromOffset(WIDTH - label.width, HIKARI_HEIGHT)
		g.kirikomi.Size = UDim2.fromOffset(waku.kirikomiLength, 2)
	end
	g.kirikomi.Position = UDim2.fromOffset(waku.kirikomiX, waku.kirikomiY)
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
	label.TextSize = suuji.size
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

-- 「+N」を出し、数字へ吸い込ませる（KasanIdo ほどの短い移動で、KasanSaidai 秒までに消す）。軽減の間は動かさずに消す
local function showKasan(count: number, landing: number, keigen: boolean)
	local g = getGui()
	local now = os.clock()
	local duration = math.min(landing + 0.05, params.KasanSaidai)
	local move = math.min(landing, duration)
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
	-- 数字の伸びる側の端の上から、KasanIdo ほど斜めに動いて数字へ入る
	local dx, dy = params.KasanIdo, params.KasanIdo / 2
	local from: UDim2
	local to: UDim2
	if touchActive then
		label.AnchorPoint = Vector2.new(0, 0.5)
		label.TextXAlignment = Enum.TextXAlignment.Left
		from = UDim2.fromOffset(right + dx / 2, 14)
		to = UDim2.fromOffset(right - dx / 2, 14 + dy)
	else
		label.AnchorPoint = Vector2.new(1, 0.5)
		label.TextXAlignment = Enum.TextXAlignment.Right
		from = UDim2.fromOffset(left - dx / 2, 14)
		to = UDim2.fromOffset(left + dx / 2, 14 + dy)
	end
	-- タッチの配置では、縮めた画面でも読める下限を下回らない大きさまで上げる
	local size = if touchActive
		then math.max(KASAN_SIZE, math.ceil(Config.SmallScreen.MinTextSize / touchScale))
		else KASAN_SIZE
	label.TextSize = size
	label.Size = UDim2.fromOffset(KASAN_WIDTH * size / KASAN_SIZE, KASAN_HEIGHT * size / KASAN_SIZE)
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
		track(kasan.tweens, label, move, { Position = to }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		track(
			kasan.tweens,
			kasan.scaler,
			move,
			{ Scale = KASAN_SHRINK },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		task.delay(move * 0.55, function()
			if token ~= kasan.token then
				return
			end
			track(kasan.tweens, label, duration - move * 0.55, { TextTransparency = 1 })
			track(kasan.tweens, kasan.stroke, duration - move * 0.55, { Transparency = 1 })
		end)
	end
	task.delay(duration, function()
		if token == kasan.token then
			label.Visible = false
		end
	end)
end

-- 札の中身 fuda を出す。撃破の表示の札を置けない画面（タッチの配置の多く）では、知らせの並びの先頭の枠
-- （HikeiNoticeController が渡す setShiraseWaku）に出す。どちらにも出せなければ false。pop なら（軽減の間を除いて）少し広げて
-- から戻す
local function showTag(fuda: GekihaEnshutsu.Fuda, pop: boolean): boolean
	local g = getGui()
	local current = currentBasho()
	local r = current.renzoku
	cancel(renzokuTweens)
	renzokuToken += 1
	g.frame:SetAttribute("FudaOkiba", GekihaEnshutsu.fudaOkibaOf(current))
	if not r then
		-- 札を置けない画面。知らせの並びの先頭の枠を一時に使う（#182 の PM判断 2026-10-22 09:45）
		g.renzoku.Visible = false
		local shirase = shiraseWaku
		if not shirase then
			fudaOkiba = nil
			return false
		end
		fudaOkiba = "Shirase"
		shirase.dasu(fuda, pop and not isKeigen())
		return true
	end
	if fudaOkiba == "Shirase" and shiraseWaku then
		shiraseWaku.kesu(false)
	end
	fudaOkiba = "Fuda"
	placeOverlay(g.renzoku, g.renzokuScale, r, current.renzokuScale)
	-- 小さい「連続撃破」の見出しと、段階ごとに大きくする数（GekihaEnshutsu.fudaMojiOf・fudaNarabiOf）。端に縮めた節目は文だけ
	local moji = GekihaEnshutsu.fudaMojiOf(fuda)
	local midashiText = moji.midashi
	local narabi = GekihaEnshutsu.fudaNarabiOf(
		measure(moji.suuji, moji.suujiSize, Ui.Font.Heavy),
		if midashiText then measure(midashiText, GekihaEnshutsu.RENZOKU_MIDASHI_SIZE, Ui.Font.Bold) else nil
	)
	local fudaSuuji = narabi.suuji
	g.renzokuSuuji.Text = moji.suuji
	g.renzokuSuuji.TextSize = moji.suujiSize
	g.renzokuSuuji.TextColor3 = RENZOKU_IRO[moji.iro]
	-- 数は下の真ん中を要にして広げる。箱は縮めて描く字の丸めの分だけ左右に広げる（GekihaEnshutsu.suujiHakoOf）
	g.renzokuSuuji.Position = UDim2.fromOffset(fudaSuuji.x + fudaSuuji.width / 2, fudaSuuji.y + fudaSuuji.height)
	g.renzokuSuuji.Size = UDim2.fromOffset(GekihaEnshutsu.suujiHakoOf(fudaSuuji, moji.suuji).width, fudaSuuji.height)
	g.renzokuSuuji.TextTransparency = 0
	g.renzokuSuujiStroke.Transparency = 0.05
	g.renzokuSuujiPop.Scale = 1
	local midashi = narabi.midashi
	g.renzokuMidashi.Visible = midashi ~= nil
	if midashi then
		g.renzokuMidashi.Text = midashiText or ""
		g.renzokuMidashi.Position = UDim2.fromOffset(midashi.x, midashi.y)
		g.renzokuMidashi.Size = UDim2.fromOffset(midashi.width, midashi.height)
		g.renzokuMidashi.TextTransparency = 0
		g.renzokuMidashiStroke.Transparency = 0.05
	end
	g.renzokuObi.BackgroundTransparency = RENZOKU_OBI_TRANSPARENCY
	-- 窓の残りの細線。連続撃破が途切れる時刻まで、残りの割合の長さから 0 へ縮める（節目の文では出さない）
	local nokori = narabi.nokori
	local wariai = GekihaEnshutsu.nokoriOf(fuda.made, os.clock())
	g.renzokuNokori.Visible = fuda.fushime == nil and wariai > 0
	g.renzokuNokori.Position = UDim2.fromOffset(nokori.x + nokori.width, nokori.y + nokori.height / 2)
	g.renzokuNokori.Size = UDim2.fromOffset(nokori.width * wariai, nokori.height)
	g.renzokuNokori.BackgroundTransparency = 0
	if g.renzokuNokori.Visible then
		track(
			renzokuTweens,
			g.renzokuNokori,
			wariai * params.RenzokuWindow,
			{ Size = UDim2.fromOffset(0, nokori.height) },
			Enum.EasingStyle.Linear
		)
	end
	g.renzoku:SetAttribute("Moji", GekihaEnshutsu.fudaTextOf(fuda))
	g.renzoku.Visible = true
	if pop and not isKeigen() then
		-- 段階が上がったときは数だけを 1.5 倍から戻す（資料の A）。端に縮めた節目の文は少しだけ広げる
		g.renzokuSuujiPop.Scale = GekihaEnshutsu.fudaPopOf(fuda)
		track(
			renzokuTweens,
			g.renzokuSuujiPop,
			GekihaEnshutsu.RENZOKU_SUUJI_POP_TIME,
			{ Scale = 1 },
			Enum.EasingStyle.Cubic,
			Enum.EasingDirection.Out
		)
	end
	return true
end

-- 札を出しているか（撃破の表示の札か、知らせの並びの先頭の枠に）
local function isTagShown(): boolean
	return fudaOkiba == "Shirase" or getGui().renzoku.Visible
end

-- 札を静かに消す
local function fadeTag()
	local g = getGui()
	cancel(renzokuTweens)
	renzokuToken += 1
	if fudaOkiba == "Shirase" then
		fudaOkiba = nil
		if shiraseWaku then
			shiraseWaku.kesu(true)
		end
		return
	end
	fudaOkiba = nil
	local token = renzokuToken
	track(renzokuTweens, g.renzokuMidashi, RENZOKU_FADE, { TextTransparency = 1 })
	track(renzokuTweens, g.renzokuMidashiStroke, RENZOKU_FADE, { Transparency = 1 })
	track(renzokuTweens, g.renzokuSuuji, RENZOKU_FADE, { TextTransparency = 1 })
	track(renzokuTweens, g.renzokuSuujiStroke, RENZOKU_FADE, { Transparency = 1 })
	track(renzokuTweens, g.renzokuObi, RENZOKU_FADE, { BackgroundTransparency = 1 })
	track(renzokuTweens, g.renzokuNokori, RENZOKU_FADE, { BackgroundTransparency = 1 })
	task.delay(RENZOKU_FADE, function()
		if token == renzokuToken then
			g.renzoku.Visible = false
		end
	end)
end

-- 金の飛沫。list の小さい金の菱形を、親の中の origin から SHIBUKI_MUKI の向きへ count 個飛ばして消す。delay 秒後に飛ばし、
-- isCurrent が偽になっていたら（止めたか出し直した）飛ばさない
local function tobasu(
	list: { Frame },
	tweens: Tweens,
	origin: Vector2,
	count: number,
	delay: number,
	isCurrent: () -> boolean
)
	for index, dot in list do
		if index > count then
			dot.Visible = false
			continue
		end
		local muki = SHIBUKI_MUKI[(index - 1) % #SHIBUKI_MUKI + 1]
		dot.Position = UDim2.fromOffset(origin.X, origin.Y)
		dot.BackgroundTransparency = 1
		dot.Visible = true
		task.delay(delay, function()
			if not isCurrent() then
				return
			end
			dot.BackgroundTransparency = 0
			track(tweens, dot, SHIBUKI_TIME, {
				Position = UDim2.fromOffset(origin.X + muki.X, origin.Y + muki.Y),
				BackgroundTransparency = 1,
			})
		end)
		task.delay(delay + SHIBUKI_TIME, function()
			if isCurrent() then
				dot.Visible = false
			end
		end)
	end
end

-- 連続撃破の段階が上がったときの札の飾り（GekihaEnshutsu.renzokuMieOf）。墨の払い（帯が右から左へ伸びる）、10 体からは
-- 短い朱の斬線、20 体からは金の飛沫。軽減の間は出さない
local function renzokuKazari(mie: GekihaEnshutsu.RenzokuMie)
	local g = getGui()
	cancel(renzokuKazariTweens)
	renzokuKazariToken += 1
	local token = renzokuKazariToken
	local function isCurrent(): boolean
		return token == renzokuKazariToken
	end
	if mie.harai then
		g.renzokuObi.Size = UDim2.fromScale(0, 1)
		track(
			renzokuKazariTweens,
			g.renzokuObi,
			RENZOKU_HARAI,
			{ Size = UDim2.fromScale(1, 1) },
			Enum.EasingStyle.Quart,
			Enum.EasingDirection.Out
		)
	end
	local shu = g.renzokuShu
	shu.Visible = false
	if mie.shuZan then
		shu.Size = UDim2.fromOffset(0, SHU_THICKNESS)
		shu.BackgroundTransparency = 0
		shu.Visible = true
		task.delay(RENZOKU_HARAI / 2, function()
			if not isCurrent() then
				return
			end
			track(renzokuKazariTweens, shu, 0.07, { Size = UDim2.fromOffset(SHU_LENGTH, SHU_THICKNESS) })
			track(
				renzokuKazariTweens,
				shu,
				SHU_TIME,
				{ BackgroundTransparency = 1 },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
		end)
		task.delay(RENZOKU_HARAI / 2 + SHU_TIME, function()
			if isCurrent() then
				shu.Visible = false
			end
		end)
	end
	local origin = Vector2.new(GekihaEnshutsu.RENZOKU_WIDTH * 0.4, GekihaEnshutsu.RENZOKU_HEIGHT / 2)
	tobasu(
		g.renzokuShibuki,
		renzokuKazariTweens,
		origin,
		if mie.kinShibuki then #g.renzokuShibuki else 0,
		RENZOKU_HARAI,
		isCurrent
	)
end

-- 札に連続撃破の数を出す（節目の文を出している間は、節目の後に出す）。文字の色は段階 dankai で白→薄い金→金にし、段階が
-- 上がったとき（agatta）は数を広げて飾りを足す（知らせの並びの枠では、枠が数を広げて枠の中に飾りを出す）
local function showRenzoku(count: number, dankai: number, agatta: boolean)
	renzokuCount = count
	renzokuDankai = dankai
	if renzokuFushime then
		return
	end
	local mie = GekihaEnshutsu.renzokuMieOf(dankai)
	local fuda: GekihaEnshutsu.Fuda = { renzoku = count, dankai = dankai, made = GekihaEnshutsu.renzokuDeadline(state) }
	if showTag(fuda, agatta) and fudaOkiba == "Fuda" and agatta and not isKeigen() then
		renzokuKazari(mie)
	end
end

-- 連続撃破が途切れたので札を消す（節目の文を出している間は、節目の後に消す）
local function endRenzoku()
	renzokuCount = nil
	if not renzokuFushime and isTagShown() then
		fadeTag()
	end
end

-- 札に節目の文を金色で出す（端に縮めた節目）。出し終えたら、続いている連続撃破の数に戻すか消す
local function showFushimeOnTag(fushime: GekihaEnshutsu.Fushime)
	tagFushimeToken += 1
	local token = tagFushimeToken
	renzokuFushime = showTag({ fushime = fushime.text, dankai = renzokuDankai }, true)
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
			showTag({ renzoku = count, dankai = renzokuDankai, made = GekihaEnshutsu.renzokuDeadline(state) }, false)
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
	midashiFushime = fushime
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
	for _, dot in g.shibuki do
		dot.Visible = false
	end
	g.fushime.Visible = true
	local home = UDim2.fromOffset(0, 0)
	if keigen then
		g.midashi.Position = home
		track(fushimeTweens, g.midashi, MIDASHI_IN, { TextTransparency = 0 })
		track(fushimeTweens, g.midashiStroke, MIDASHI_IN, { Transparency = 0.05 })
	else
		-- 墨の払い（扇形）が開き、白から金の大見出しが右から少し入ってきて（約 0.12 秒）、金の飛沫が飛ぶ
		g.midashi.Position = home + UDim2.fromOffset(MIDASHI_SLIDE, 0)
		task.delay(0.04, function()
			if token ~= fushimeToken then
				return
			end
			track(
				fushimeTweens,
				g.midashi,
				MIDASHI_IN,
				{ Position = home, TextTransparency = 0 },
				Enum.EasingStyle.Back,
				Enum.EasingDirection.Out
			)
			track(fushimeTweens, g.midashiStroke, MIDASHI_IN, { Transparency = 0.05 })
		end)
		tobasu(
			g.shibuki,
			fushimeTweens,
			Vector2.new(GekihaEnshutsu.FUSHIME_WIDTH * 0.45, GekihaEnshutsu.FUSHIME_HEIGHT / 2),
			SHIBUKI_FUSHIME[kaku],
			MIDASHI_IN,
			function(): boolean
				return token == fushimeToken
			end
		)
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
			task.delay((index - 1) * 0.02, function()
				if token == fushimeToken then
					track(
						fushimeTweens,
						bar,
						MIDASHI_IN,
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
	-- 墨は出している間に少しずつ薄れ、出す秒数の後に FADE_OUT 秒（大演出の Kieru）で消す
	for _, bar in g.sumi do
		if bar.Visible then
			track(
				fushimeTweens,
				bar,
				fushime.duration,
				{ BackgroundTransparency = 0.45 },
				Enum.EasingStyle.Linear,
				Enum.EasingDirection.Out
			)
		end
	end
	task.delay(fushime.duration, function()
		if token ~= fushimeToken then
			return
		end
		-- 消している間に打ち切っても、札には縮めない（出す秒数は終わった）
		midashiFushime = nil
		track(fushimeTweens, g.midashi, FADE_OUT, { TextTransparency = 1 })
		track(fushimeTweens, g.midashiStroke, FADE_OUT, { Transparency = 1 })
		for _, bar in g.sumi do
			track(fushimeTweens, bar, FADE_OUT, { BackgroundTransparency = 1 })
		end
	end)
	task.delay(fushime.duration + FADE_OUT, function()
		if token == fushimeToken then
			g.fushime.Visible = false
			midashiFushime = nil
		end
	end)
end

-- 出している大見出しを打ち切る（自分の秘計の払いか危機が始まった。DaiEnshutsuKanri）。待たせずに短く薄く消し、節目の文は
-- 端（連続撃破の札）に縮めて出す
local function uchikiriMidashi()
	local g = gui
	local fushime = midashiFushime
	midashiFushime = nil
	if not g or not g.fushime.Visible then
		return
	end
	if fushime then
		showFushimeOnTag(fushime)
	end
	cancel(fushimeTweens)
	fushimeToken += 1
	local token = fushimeToken
	track(fushimeTweens, g.midashi, UCHIKIRI_FADE, { TextTransparency = 1 })
	track(fushimeTweens, g.midashiStroke, UCHIKIRI_FADE, { Transparency = 1 })
	for _, list in { g.sumi, g.kin, g.shibuki } do
		for _, bar in list do
			track(fushimeTweens, bar, UCHIKIRI_FADE, { BackgroundTransparency = 1 })
		end
	end
	for _, zanzo in g.zanzo do
		zanzo.Visible = false
	end
	task.delay(UCHIKIRI_FADE, function()
		if token == fushimeToken then
			g.fushime.Visible = false
		end
	end)
	uchikiriKaisu += 1
	g.frame:SetAttribute("UchikiriKaisu", uchikiriKaisu)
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
local function record(flush: GekihaEnshutsu.Flush, katachi: GekihaEnshutsu.Katachi?, keigen: boolean, kiki: boolean?)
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
		frame:SetAttribute("SaigoKiki", kiki == true)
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
		showRenzoku(renzoku.count, renzoku.dankai, renzoku.agatta)
	end
	local fushime = flush.fushime
	local katachi: GekihaEnshutsu.Katachi? = nil
	local kiki: boolean? = nil
	if fushime then
		local current = currentBasho()
		local r = current.fushime
		-- 大演出は同時に1件。危機（残り時間の赤・体力の危険・孤立などの出来事）と、自分の秘計の払いの間は端に縮める
		kiki = DaiEnshutsuKanri.isKiki()
		katachi = GekihaEnshutsu.katachiOf(DaiEnshutsuKanri.katachiOf("Fushime") == "Hashi", r ~= nil)
		local kaku = math.clamp(fushime.kaku, 1, #params.FushimePunch)
		if katachi == "Midashi" and r then
			DaiEnshutsuKanri.hajimeru("Fushime", DaiEnshutsu.jikanOf("Fushime", fushime.kaku))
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
	record(flush, katachi, keigen, kiki)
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
	renzokuKazariToken += 1
	tagFushimeToken += 1
	punchToken += 1
	hikariToken += 1
	cancel(punchTweens)
	cancel(hikariTweens)
	cancel(renzokuTweens)
	cancel(renzokuKazariTweens)
	cancel(fushimeTweens)
	DaiEnshutsuKanri.owaru("Fushime")
	g.countScale.Scale = 1
	g.hikari.BackgroundTransparency = 1
	g.renzokuObi.Size = UDim2.fromScale(1, 1)
	g.renzokuShu.Visible = false
	for _, list in { g.renzokuShibuki, g.shibuki } do
		for _, dot in list do
			dot.Visible = false
		end
	end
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
	if fudaOkiba == "Shirase" and shiraseWaku then
		shiraseWaku.kesu(false)
	end
	fudaOkiba = nil
	midashiFushime = nil
	renzokuCount = nil
	renzokuDankai = 0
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

-- 飾ってよいか（戦闘のフェーズの出撃メンバーで、イベントシーンを再生していない間）。HUDController が自分の秘計の払いを
-- 出すかを決めるのにも使う
function GekihaHyoji.isActive(): boolean
	return state.active
end

-- 演出を軽減するか（HUDController の秘計の払いも同じ決め方にする）
function GekihaHyoji.isKeigen(): boolean
	return isKeigen()
end

-- 札の文字の色（GekihaEnshutsu.fudaIroOf の段階の色）。知らせの並びの先頭の枠も同じ色で出す
function GekihaHyoji.renzokuIroOf(iro: GekihaEnshutsu.RenzokuIro): Color3
	return RENZOKU_IRO[iro]
end

-- 撃破の表示の札を置けない画面で、札の代わりに使う知らせの並びの先頭の枠を渡す（HikeiNoticeController.start）
function GekihaHyoji.setShiraseWaku(shirase: ShiraseWaku)
	shiraseWaku = shirase
end

-- 金の飛沫の小さい菱形1つ（入力は受け取らない）
local function buildShibuki(index: number, zIndex: number): Frame
	return Ui.create("Frame", {
		Name = `Shibuki{index}`,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(SHIBUKI_SIZE, SHIBUKI_SIZE),
		Rotation = 45,
		BackgroundColor3 = HudIsho.Color.Kin,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = zIndex,
		Visible = false,
		Active = false,
	})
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
	-- 「撃破」。PC は縦書き、タッチの配置は横書き（文・大きさ・並びは layoutFrame）
	local label = Ui.text({
		Name = "Label",
		Font = Ui.Font.Bold,
		TextSize = GekihaEnshutsu.LABEL_TATE_SIZE,
		TextColor3 = HudIsho.Color.UsuKin,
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
		Size = UDim2.fromOffset(waku.kirikomiLength, 3),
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

	-- 連続撃破の札。暗い帯に、小さい「連続撃破」の見出しと大きい数（資料の A の大量撃破）、下に窓の残りの金の細線。帯は右端を
	-- 要にして、段階が上がると右から左へ伸びる（墨の払い）。10 体からの短い朱の斬線と、20 体からの金の飛沫を作り置く
	local renzokuMidashi = Ui.text({
		Name = "Midashi",
		Font = Ui.Font.Bold,
		TextSize = GekihaEnshutsu.RENZOKU_MIDASHI_SIZE,
		TextColor3 = HudIsho.Color.Kinzoku,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Bottom,
		ZIndex = 3,
		Active = false,
	})
	local renzokuMidashiStroke = HudIsho.rinkaku(renzokuMidashi, 1.5)
	local renzokuSuuji = Ui.text({
		Name = "Suuji",
		AnchorPoint = Vector2.new(0.5, 1),
		Font = Ui.Font.Heavy,
		TextSize = GekihaEnshutsu.RENZOKU_SUUJI_SIZES[1],
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Bottom,
		ZIndex = 3,
		Active = false,
	})
	local renzokuSuujiStroke = HudIsho.rinkaku(renzokuSuuji, 1.5)
	local renzokuSuujiPop: UIScale = Ui.create("UIScale", { Name = "Pop", Parent = renzokuSuuji })
	local renzokuObi = HudIsho.obi({
		Name = "Obi",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromScale(1, 1),
		ZIndex = 1,
	}, RENZOKU_OBI_TRANSPARENCY, "Left")
	-- 窓の残りの細線（右端を要にして左へ縮める。左へ薄れる金）
	local renzokuNokori = HudIsho.kirikomi({
		Name = "Nokori",
		AnchorPoint = Vector2.new(1, 0.5),
		Size = UDim2.fromOffset(0, GekihaEnshutsu.RENZOKU_NOKORI_THICKNESS),
		ZIndex = 2,
		Visible = false,
	}, HudIsho.Color.Kin, 0, "Left")
	local renzokuShu = HudIsho.kirikomi({
		Name = "Shu",
		Position = UDim2.fromOffset(GekihaEnshutsu.RENZOKU_WIDTH * 0.32, GekihaEnshutsu.RENZOKU_HEIGHT / 2),
		Size = UDim2.fromOffset(0, SHU_THICKNESS),
		ZIndex = 4,
		Visible = false,
	}, HudIsho.Color.Shu, SHU_ANGLE, "None")
	local renzokuScale: UIScale = Ui.create("UIScale", { Name = "Scale" })
	local renzokuChildren: { Instance } =
		{ renzokuScale, renzokuObi, renzokuNokori, renzokuMidashi, renzokuSuuji, renzokuShu }
	local renzokuShibuki: { Frame } = {}
	for index = 1, 3 do
		local dot = buildShibuki(index, 4)
		table.insert(renzokuShibuki, dot)
		table.insert(renzokuChildren, dot)
	end
	local renzoku: Frame = Ui.create("Frame", {
		Name = "Renzoku",
		Size = UDim2.fromOffset(GekihaEnshutsu.RENZOKU_WIDTH, GekihaEnshutsu.RENZOKU_HEIGHT),
		BackgroundTransparency = 1,
		Visible = false,
		Active = false,
	}, renzokuChildren)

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
	local shibuki: { Frame } = {}
	for index = 1, SHIBUKI_FUSHIME[#SHIBUKI_FUSHIME] do
		local dot = buildShibuki(index, 5)
		table.insert(shibuki, dot)
		table.insert(fushimeChildren, dot)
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
		renzokuMidashi = renzokuMidashi,
		renzokuMidashiStroke = renzokuMidashiStroke,
		renzokuSuuji = renzokuSuuji,
		renzokuSuujiStroke = renzokuSuujiStroke,
		renzokuSuujiPop = renzokuSuujiPop,
		renzokuNokori = renzokuNokori,
		renzokuShu = renzokuShu,
		renzokuShibuki = renzokuShibuki,
		fushime = fushime,
		fushimeScale = fushimeScale,
		midashi = midashi,
		midashiStroke = midashiStroke,
		zanzo = zanzo,
		sumi = sumi,
		kin = kin,
		shibuki = shibuki,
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
	-- 自分の秘計の払いか危機が始まったら、出している大見出しを打ち切る（大演出は同時に1件）
	DaiEnshutsuKanri.onUchikiri("Fushime", uchikiriMidashi)
	applyTouchLayout(Ui.touchLayout())
	local raw = player:GetAttribute("Gekihasu")
	setCount(raw)
	GekihaEnshutsu.sync(state, raw)
	GekihaHyoji.refreshActive()
end

return GekihaHyoji
