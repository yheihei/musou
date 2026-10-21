--!strict
-- 画面下部の HUD。自分の体力、奥義ゲージ（次の1本までの量とストックの本数）、撃破数、持ち込んだ秘計の残り、
-- 操作の案内を出す。体力は Humanoid から、奥義ゲージは Player の Attribute（OugiGauge・OugiStock）から、
-- 秘計は Player の Attribute（HikeiMochikomi・HikeiUsed。ReplicatedStorage.Shared.Hikei の decodeList で読む）から読む。
-- 撃破数（Player の Attribute の Gekihasu）の表示と撃破の演出は GekihaHyoji が持つ（#182）。Roblox 標準の体力表示は消す。
--
-- - 左下の枠は #182 の共通の意匠（暗い半透明の帯・薄い金属の縁・斜めの切り込み。HudIsho）。1行目に体力の長いゲージと数、
--   2行目に奥義ゲージの細いゲージとストックの本数（上限の数だけ丸を並べる）。枠の内側の余白と項目の間は HUD の間隔の決まり
--   （ReplicatedStorage.Shared.HudKankaku。左右は同じ WakuYoko）で、体力の数とストックの右端を枠の右の余白でそろえ、
--   2行とも枠の中に収める（#178）。見出し（体力・奥義）は小さい金属の色の字にして、ゲージと体力の数より弱く出す
-- - 使えるストックの丸と満タンの奥義ゲージは金、空の丸は塗らずに弱い金属の色の縁だけにし、体力が危ないときの赤と分ける
--   （#182・#178 の PM判断 10/21 09:50。判断は ReplicatedStorage.Shared.OugiHyoji、色は HudIsho.jotaiIroOf）。
--   ためている途中のゲージは橙
-- - 再出撃の保護の間は、体力の枠の上に「再出撃保護中」と残りの秒数、外れる条件（攻撃・奥義・秘計を使うと解除）を出す（#117）。
--   残りはキャラクターの Attribute の HogoUntil（ReplicatedStorage.Shared.Saishutsugeki.HOGO_ATTRIBUTE）とサーバーの時刻で数え、
--   時間切れ・攻撃・奥義・秘計（サーバーが Attribute を消す）・倒れたとき・戦闘のフェーズの外で消す。出す間は操作の案内を上へ寄せ、
--   HUD の上の戦闘中の台詞も同じ高さだけ寄せる（Ui.setHudLift）
-- - 右下に撃破数（GekihaHyoji）。その上の別の帯（撃破の大見出しはさらにその上。GekihaEnshutsu）に、持ち込んだ秘計の枚を、
--   枚の順に並べる。枚は #182 の共通の意匠（暗い半透明の地と薄い金属の縁）で、左上に切るボタンの表記（使えるときは金）、
--   その下に名前。使用済みの枚は地と縁を薄くして文字を灰色にし、右上の「使用済み」の文字と、枚を斜めに切る線の印でも
--   見分ける（色だけに頼らない）。持ち込みが無いときは出さない。使用回数・重複の禁止・発動の判定は HikeiService のまま
-- - 体力のゲージの上に操作の案内。ボタン表記は入力の対応表から引き、入力の種類で切り替える（秘計の枚のボタンも）。
--   読める下限の大きさの金属の色の字にして、戦場と体力の枠より目立たせない（#182 の PM判断 10/21）。
--   案内はいつも出さず、出撃の開始と入力の種類が変わったときに出して時間で薄く消し、消えている間は同じ場所に小さい
--   「操作」の札を出す。札をクリックかタッチで押すか、キーとボタン（InputMap.Sosa。InputController の sosaPressed）で
--   出し直す（#182 の PM判断 10/21 09:50。判断は ReplicatedStorage.Shared.SosaAnnai、秒数は Config.luau の SosaAnnai 節）。
--   見た目が変わる時刻だけ task.delay で待ち、毎フレームは見回らない。確かめる用に、案内（Hint）の Attribute に、
--   この出撃で出した回数（AnnaiKaisu）・最後に出した理由（AnnaiRiyu）・今の表記（AnnaiHyoki）を書く
-- - イベントシーンの再生中は setVisible で隠す
-- - 小さい画面（スマホ横画面。Ui.isSmallScreen）では、戦闘のフェーズの出撃メンバーにだけ出す。ロビー・リザルトと
--   待機中の人には出さない（狭い画面を出撃前の画面と非公式の表記に使う。出す条件は画面上部の戦況と同じ BattleStatus.isVisible）
-- - タッチの配置（スマホの戦闘の操作ボタンを出している間。Ui.touchLayout）では、右下を操作ボタンに空けるため、
--   操作の案内と「操作」の札と秘計の枚を隠し（秘計の枚はタッチの操作ボタンが名前と使用済みを出す）、撃破数を左上
--   （ReplicatedStorage.Shared.TouchLayout の gekihasuOf）へ移して左に寄せる（並びは GekihaHyoji）。体力と奥義ゲージの枠と
--   撃破数は、画面の大きさに合わせて縮める

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local BattleStatus = require(ReplicatedStorage.Shared.BattleStatus)
local Config = require(ReplicatedStorage.Shared.Config)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local HudKankaku = require(ReplicatedStorage.Shared.HudKankaku)
local InputMap = require(ReplicatedStorage.Shared.InputMap)
local OugiHyoji = require(ReplicatedStorage.Shared.OugiHyoji)
local Saishutsugeki = require(ReplicatedStorage.Shared.Saishutsugeki)
local SosaAnnai = require(ReplicatedStorage.Shared.SosaAnnai)
local TouchLayout = require(ReplicatedStorage.Shared.TouchLayout)
local GekihaHyoji = require(script.Parent.Parent.GekihaHyoji)
local HudIsho = require(script.Parent.Parent.HudIsho)
local PartyClient = require(script.Parent.Parent.PartyClient)
local Ui = require(script.Parent.Parent.Ui)
local InputController = require(script.Parent.InputController)

local HUDController = {}

local player = Players.LocalPlayer
local screen: ScreenGui? = nil
-- イベントシーンの再生中でないか（setVisible）
local eventVisible = true

-- 画面の端からの余白（HUD の間隔の決まりの HudKankaku.Hashi）と、左下の枠の大きさ（ピクセル）。枠の大きさは
-- ReplicatedStorage.Shared.TouchLayout の STATUS_WIDTH・STATUS_HEIGHT と同じ値にする
local MARGIN = HudKankaku.Hashi
local PANEL_WIDTH = 460
local PANEL_HEIGHT = 84
-- 枠の内側の左と右の余白（HudKankaku.WakuYoko）。体力の数とストックの右端は、右の余白でそろえる（#178）
local PANEL_PADDING = HudKankaku.WakuYoko
local PANEL_PADDING_RIGHT = HudKankaku.WakuYoko
local CONTENT_RIGHT = PANEL_WIDTH - PANEL_PADDING_RIGHT
-- 見出し（体力・奥義）の文字の大きさと幅（2字ぶん）と、ゲージの左端（見出しとの間は HudKankaku.Kumi）
local HEADING_SIZE = Ui.TextSize.Small
local HEADING_WIDTH = HEADING_SIZE * 2
local BAR_X = PANEL_PADDING + HEADING_WIDTH + HudKankaku.Kumi
-- 体力の数の欄の幅（「360 / 360」が右の余白の内に入る幅）と、ゲージとの間（HudKankaku.Retsu）
local HEALTH_TEXT_WIDTH = 96
local BAR_GAP = HudKankaku.Retsu
-- 体力と奥義のゲージの幅。体力の数の欄の左で止める
local BAR_WIDTH = CONTENT_RIGHT - HEALTH_TEXT_WIDTH - BAR_GAP - BAR_X
-- 1行目（体力）と2行目（奥義）の縦の中心、体力の長いゲージと奥義の細いゲージの太さ
local ROW1_Y = 26
local ROW2_Y = 58
local HEALTH_BAR_HEIGHT = 20
local GAUGE_HEIGHT = 12
-- 枠の地の透明度
local PANEL_TRANSPARENCY = 0.3
-- 体力の割合がこれ以下なら体力のゲージを赤くする
local LOW_HEALTH = 0.3
-- ストックの丸の大きさと間隔と縁の太さ。丸は右の余白の内に、右端をそろえて並べる
local PIP_SIZE = 18
local PIP_GAP = 6
local PIP_STROKE = 1
-- 撃破数の枠の高さ（GekihaHyoji の枠。TouchLayout の GEKIHASU_HEIGHT と同じ値）と、秘計の枚の大きさと間隔。
-- 枚どうしの間と、撃破数の枠と枚の並びの間は HUD の間隔の決まり（HudKankaku.Narabi・TonariMai。TouchLayout も読む）
local GEKIHASU_HEIGHT = 72
local HIKEI_WIDTH = 112
local HIKEI_HEIGHT = 58
local HIKEI_GAP = HudKankaku.Narabi
local HIKEI_ABOVE = HudKankaku.TonariMai
-- 再出撃の保護の表示の大きさと、体力の枠との間（ピクセル）。大きさを変えたら ReplicatedStorage.Shared.TouchLayout と
-- GekihaEnshutsu の HOGO_WIDTH・HOGO_HEIGHT も直す（中にいる拠点の固定札と撃破の飾りは、保護の表示と、上へ寄せた操作の
-- 案内と台詞を避ける）。枠との間は HUD の間隔の決まり（HudKankaku.TsumiHogo。TouchLayout と GekihaEnshutsu も読む）
local HOGO_WIDTH = 300
local HOGO_HEIGHT = 46
local HOGO_GAP = HudKankaku.TsumiHogo
-- 操作の案内の、体力の枠からの間（HudKankaku.TsumiAnnai。TouchLayout も読む）と文字の大きさ（読める下限。Config.luau の
-- SmallScreen 節の MinTextSize）。字は下限より縮めず、案内の中身（InputMap.hints。Roblox 標準のジャンプを出さない）で行を
-- 左下の枠の幅に収める
local HINT_GAP = HudKankaku.TsumiAnnai
local HINT_SIZE = Config.SmallScreen.MinTextSize
-- 案内が消えている間に出す「操作」の札の高さ（案内の行と同じ。ReplicatedStorage.Shared.TouchLayout の PC_HINT_HEIGHT）。
-- 札は案内の行の範囲の左端に置き、内側は小さい札の余白（HudKankaku.FudaYoko・FudaTate）
local FUDA_HEIGHT = 20

local TWEEN = TweenInfo.new(0.15)

-- 操作の案内。ボタン表の順に「ボタン 操作」を並べる
local function hintText(): string
	local parts = {}
	for _, hint in InputMap.hints() do
		table.insert(parts, `{Ui.label(hint.labels)} {hint.name}`)
	end
	return table.concat(parts, "   ")
end

-- 「操作」の札の文。出し直すキーかボタンの表記を金（操作できるもの）で、「操作」を金属の色で書く（RichText）
local function fudaText(): string
	return `<font color="#{HudIsho.Color.Kin:ToHex()}">{Ui.label(InputMap.Sosa.labels)}</font> 操作`
end

local function label(props: { [string]: any }): TextLabel
	local base: { [string]: any } = {
		BackgroundTransparency = 1,
		Font = Ui.Font.Bold,
		TextSize = Ui.TextSize.Body,
		TextColor3 = Ui.Color.Text,
		TextStrokeTransparency = 0.4,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for key, value in props do
		base[key] = value
	end
	return Ui.create("TextLabel", base)
end

-- 横長のゲージ。縦の中心を centerY にして置き、中身（Fill）の幅を割合で変える
local function bar(name: string, centerY: number, height: number, color: Color3): (Frame, Frame)
	local fill = Ui.create("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
	}, { Ui.create("UICorner", { CornerRadius = UDim.new(0, 3) }) })
	local frame = Ui.create("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(BAR_X, centerY),
		Size = UDim2.fromOffset(BAR_WIDTH, height),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 3) }),
		-- ゲージの縁は枠と同じ金属の色（金は成果と操作できるものの強調に使う）
		Ui.create("UIStroke", { Color = HudIsho.Color.Kinzoku, Thickness = 1, Transparency = 0.35 }),
		fill,
	})
	return frame :: Frame, fill :: Frame
end

-- 秘計の枚1つ
type HikeiSlot = {
	frame: Frame,
	-- 薄い金属の縁
	fuchi: UIStroke,
	-- 切るボタンの表記
	key: TextLabel,
	name: TextLabel,
	-- 使用済みの文字と、枚を斜めに切る線の印
	used: TextLabel,
	sen: Frame,
}

-- 秘計の枚の地と縁の透明度（使えるときと使用済み）と、使用済みの印の線の傾き（度）。スマホの秘計の枚と同じ値（HudIsho.Mai）
local HIKEI_TRANSPARENCY = HudIsho.Mai.Chi
local HIKEI_USED_TRANSPARENCY = HudIsho.Mai.ChiTsukaenai
local HIKEI_FUCHI_TRANSPARENCY = HudIsho.Mai.Fuchi
local HIKEI_USED_FUCHI_TRANSPARENCY = HudIsho.Mai.FuchiTsukaenai
local HIKEI_SEN_ROTATION = HudIsho.Mai.SenKatamuki

-- ストックの丸1つと、その縁
type Pip = {
	frame: Frame,
	fuchi: UIStroke,
}

type Gui = {
	healthFill: Frame,
	healthText: TextLabel,
	gaugeFill: Frame,
	pips: { Pip },
	hint: TextLabel,
	-- 案内の文字の縁取りと、出しきっているときの透明度（薄くして消すときに文字と一緒に上げる）
	hintRinkaku: UIStroke,
	hintRinkakuTransparency: number,
	-- 案内が消えている間に出す「操作」の札と、その縁
	fuda: TextButton,
	fudaFuchi: UIStroke,
	hikeiRow: Frame,
	hikeiSlots: { HikeiSlot },
	-- 再出撃の保護の表示と、残りの秒数
	hogo: Frame,
	hogoTime: TextLabel,
}

-- 持ち込んだ秘計の枚を並べる。枚は秘計のボタンの数だけ作り、持ち込みの無い枚は隠す
local function buildHikeiRow(): (Frame, { HikeiSlot })
	local slots: { HikeiSlot } = {}
	local children: { Instance } = {
		Ui.create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, HIKEI_GAP),
		}),
	}
	for slot = 1, #InputMap.Hikei do
		-- 枚の内側は小さい札の余白（HudKankaku.FudaYoko・FudaTate）
		local key = label({
			Name = "Key",
			Position = UDim2.fromOffset(HudKankaku.FudaYoko, HudKankaku.FudaTate),
			Size = UDim2.new(1, -HudKankaku.FudaYoko * 2, 0, 18),
			TextSize = Ui.TextSize.Small,
			TextColor3 = HudIsho.Color.Kin,
		})
		local name = label({
			Name = "HikeiName",
			Position = UDim2.fromOffset(HudKankaku.FudaYoko, HudKankaku.FudaTate + 18),
			Size = UDim2.new(1, -HudKankaku.FudaYoko * 2, 0, 30),
			Font = Ui.Font.Heavy,
			TextSize = Ui.TextSize.Large,
		})
		HudIsho.rinkaku(name, 1.5)
		local used = label({
			Name = "Used",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -HudKankaku.FudaYoko, 0, HudKankaku.FudaTate),
			Size = UDim2.fromOffset(60, 18),
			TextSize = Ui.TextSize.Small,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = Ui.Color.Disabled,
			Text = "使用済み",
			Visible = false,
		})
		-- 使用済みの印。枚を左下から右上へ斜めに切る線（入力は受け取らない）
		local sen = HudIsho.kirikomi({
			Name = "UsedSen",
			Position = UDim2.fromScale(0.5, 0.62),
			Size = UDim2.new(1, -8, 0, 2),
			Visible = false,
		}, Ui.Color.Disabled, HIKEI_SEN_ROTATION, "None")
		local fuchi = HudIsho.fuchi(1, HIKEI_FUCHI_TRANSPARENCY)
		local frame = HudIsho.obi({
			Name = `Hikei{slot}`,
			LayoutOrder = slot,
			Size = UDim2.fromOffset(HIKEI_WIDTH, HIKEI_HEIGHT),
			Visible = false,
		}, HIKEI_TRANSPARENCY, "None")
		for _, child in
			{ Ui.create("UICorner", { CornerRadius = UDim.new(0, HudIsho.Mai.Kado) }), fuchi, key, name, used, sen }
		do
			child.Parent = frame
		end
		table.insert(slots, { frame = frame, fuchi = fuchi, key = key, name = name, used = used, sen = sen })
		table.insert(children, frame)
	end
	local row = Ui.create("Frame", {
		Name = "Hikei",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -MARGIN, 1, -(MARGIN + GEKIHASU_HEIGHT + HIKEI_ABOVE)),
		Size = UDim2.fromOffset((HIKEI_WIDTH + HIKEI_GAP) * #InputMap.Hikei, HIKEI_HEIGHT),
		BackgroundTransparency = 1,
		Visible = false,
	}, children)
	return row :: Frame, slots
end

local function buildGui(): Gui
	local healthBar, healthFill = bar("Health", ROW1_Y, HEALTH_BAR_HEIGHT, Ui.Color.Health)
	local gaugeBar, gaugeFill = bar("OugiGauge", ROW2_Y, GAUGE_HEIGHT, Ui.Color.Gauge)
	-- 体力の数は右寄せにし、右端を枠の右の余白にそろえる（満タン・減少・0 のどれでも枠に触れない）
	local healthText = label({
		Name = "HealthText",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromOffset(CONTENT_RIGHT, ROW1_Y),
		Size = UDim2.fromOffset(HEALTH_TEXT_WIDTH, 24),
		Font = Ui.Font.Heavy,
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "0",
	})

	local pips: { Pip } = {}
	local pipChildren: { Instance } = {
		Ui.create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, PIP_GAP),
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
	}
	-- 丸は空（使えない）の見た目で作る。塗り分けは refreshOugi
	local kara = HudIsho.jotaiIroOf(false)
	for index = 1, Config.Ougi.MaxStock do
		local fuchi = Ui.create("UIStroke", { Name = "Fuchi", Color = kara.fuchi, Thickness = PIP_STROKE })
		local pip = Ui.create("Frame", {
			Name = `Stock{index}`,
			LayoutOrder = index,
			Size = UDim2.fromOffset(PIP_SIZE, PIP_SIZE),
			BackgroundColor3 = kara.nuri,
			BackgroundTransparency = kara.nuriTransparency,
			BorderSizePixel = 0,
		}, {
			Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			fuchi,
		})
		table.insert(pips, { frame = pip :: Frame, fuchi = fuchi :: UIStroke })
		table.insert(pipChildren, pip)
	end
	-- ストックの丸は右寄せに並べ、右端を体力の数と同じ右の余白にそろえる（右端の丸が枠に触れない）
	local stock = Ui.create("Frame", {
		Name = "OugiStock",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromOffset(CONTENT_RIGHT, ROW2_Y),
		Size = UDim2.fromOffset(
			PIP_SIZE * Config.Ougi.MaxStock + PIP_GAP * math.max(Config.Ougi.MaxStock - 1, 0),
			PIP_SIZE
		),
		BackgroundTransparency = 1,
	}, pipChildren)

	-- 再出撃の保護の表示。体力の枠の上に置き、枠と一緒にタッチの配置で縮める。体力の枠と同じ意匠（薄い金属の縁）で、
	-- 文の左端を体力の枠の見出しにそろえる（左右の余白は HudKankaku.WakuYoko）
	local hogoTime = label({
		Name = "Time",
		Position = UDim2.fromOffset(PANEL_PADDING, 3),
		Size = UDim2.new(1, -PANEL_PADDING * 2, 0, 22),
		Font = Ui.Font.Heavy,
		TextColor3 = Ui.Color.Accent,
		Text = "",
	})
	local hogo = Ui.create("Frame", {
		Name = "Hogo",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromOffset(0, -HOGO_GAP),
		Size = UDim2.fromOffset(HOGO_WIDTH, HOGO_HEIGHT),
		BackgroundColor3 = HudIsho.Color.Sumi,
		BackgroundTransparency = PANEL_TRANSPARENCY,
		BorderSizePixel = 0,
		Visible = false,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 4) }),
		HudIsho.fuchi(1),
		hogoTime,
		label({
			Name = "Kaijo",
			Position = UDim2.fromOffset(PANEL_PADDING, 24),
			Size = UDim2.new(1, -PANEL_PADDING * 2, 0, 18),
			TextSize = Ui.TextSize.Small,
			Text = Saishutsugeki.HOGO_KAIJO_TEXT,
		}),
	})

	-- 左下の枠。暗い半透明の地に薄い金属の縁を付け、右上の角に斜めの切り込みの線を入れる
	local panel = Ui.create("Frame", {
		Name = "Status",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, MARGIN, 1, -MARGIN),
		Size = UDim2.fromOffset(PANEL_WIDTH, PANEL_HEIGHT),
		BackgroundColor3 = HudIsho.Color.Sumi,
		BackgroundTransparency = PANEL_TRANSPARENCY,
		BorderSizePixel = 0,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 4) }),
		HudIsho.fuchi(1),
		-- 右上の角を斜めに切る線。右の余白（体力の数より右）の中に収める
		HudIsho.kirikomi({
			Name = "Kirikomi",
			Position = UDim2.fromOffset(PANEL_WIDTH - 8, 8),
			Size = UDim2.fromOffset(20, 2),
		}, HudIsho.Color.Kinzoku, -45, "None"),
		label({
			Name = "HealthLabel",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(PANEL_PADDING, ROW1_Y),
			Size = UDim2.fromOffset(HEADING_WIDTH, 24),
			TextSize = HEADING_SIZE,
			TextColor3 = HudIsho.Color.Kinzoku,
			Text = "体力",
		}),
		label({
			Name = "OugiLabel",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(PANEL_PADDING, ROW2_Y),
			Size = UDim2.fromOffset(HEADING_WIDTH, 24),
			TextSize = HEADING_SIZE,
			TextColor3 = HudIsho.Color.Kinzoku,
			Text = "奥義",
		}),
		healthBar,
		healthText,
		gaugeBar,
		stock,
		hogo,
	})

	-- 操作の案内は、出撃の開始と入力の種類が変わったときだけ出す（作るときは隠す）
	local hint = label({
		Name = "Hint",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, MARGIN, 1, -(MARGIN + PANEL_HEIGHT + HINT_GAP)),
		Size = UDim2.fromOffset(820, 20),
		Font = Ui.Font.Bold,
		TextSize = HINT_SIZE,
		TextColor3 = HudIsho.Color.Kinzoku,
		Text = hintText(),
		Visible = false,
	})
	local hintRinkaku = HudIsho.rinkaku(hint, 1)

	-- 案内が消えている間に出す「操作」の札。案内の行の左端に、体力の枠と同じ意匠（暗い地と薄い金属の縁）で置き、
	-- 押すと案内を出し直す。ゲームパッドで選ぶボタンにはしない（戦闘中の十字キーとスティックを画面に取られない）
	local fudaFuchi = HudIsho.fuchi(1)
	local fuda: TextButton = Ui.create("TextButton", {
		Name = "SosaFuda",
		AnchorPoint = Vector2.new(0, 1),
		Position = hint.Position,
		Size = UDim2.fromOffset(0, FUDA_HEIGHT),
		AutomaticSize = Enum.AutomaticSize.X,
		AutoButtonColor = false,
		Selectable = false,
		BackgroundColor3 = HudIsho.Color.Sumi,
		BackgroundTransparency = PANEL_TRANSPARENCY,
		BorderSizePixel = 0,
		Font = Ui.Font.Bold,
		TextSize = HINT_SIZE,
		TextColor3 = HudIsho.Color.Kinzoku,
		RichText = true,
		Text = fudaText(),
		Visible = false,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 4) }),
		fudaFuchi,
		Ui.create("UIPadding", {
			PaddingLeft = UDim.new(0, HudKankaku.FudaYoko),
			PaddingRight = UDim.new(0, HudKankaku.FudaYoko),
			PaddingTop = UDim.new(0, HudKankaku.FudaTate),
			PaddingBottom = UDim.new(0, HudKankaku.FudaTate),
		}),
	})

	-- 撃破数の枠（右下）と、節目の大見出しと連続撃破の札の層（GekihaHyoji）
	local gekihasu, gekihaEnshutsu = GekihaHyoji.build()

	local hikeiRow, hikeiSlots = buildHikeiRow()

	screen = Ui.screenGui("HUD", Ui.Layer.Hud, { panel, hint, fuda, gekihasu, hikeiRow, gekihaEnshutsu })

	-- タッチの配置では、体力と奥義ゲージの枠を縮め、撃破数を左上へ移す
	Ui.fitTouchLayout(panel)
	local touchGekihasu = TouchLayout.gekihasuOf()
	Ui.fitTouchLayout(gekihasu, UDim2.fromOffset(touchGekihasu.x, touchGekihasu.y), Vector2.zero)

	return {
		healthFill = healthFill,
		healthText = healthText,
		gaugeFill = gaugeFill,
		pips = pips,
		hint = hint,
		hintRinkaku = hintRinkaku,
		hintRinkakuTransparency = hintRinkaku.Transparency,
		fuda = fuda,
		fudaFuchi = fudaFuchi,
		hikeiRow = hikeiRow,
		hikeiSlots = hikeiSlots,
		hogo = hogo :: Frame,
		hogoTime = hogoTime,
	}
end

-- Roblox 標準の体力表示を消す。読み込み直後は失敗することがあるので、通るまでやり直す
local function disableCoreHealth()
	for _ = 1, 20 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
		end)
		if ok then
			return
		end
		task.wait(0.5)
	end
	warn("HUDController: 標準の体力表示を消せなかった")
end

-- 出すかを決め直す。イベントシーンの再生中は隠し、小さい画面では戦闘のフェーズの出撃メンバーにだけ出す。
-- 渡される PartyState は、続けて届いたときに最新でないことがあるので、最新の写しで決める
local function refreshVisible()
	local current = screen
	if not current then
		return
	end
	local state = PartyClient.get()
	local me = PartyClient.me()
	local fighting = BattleStatus.isVisible(if state then state.phase else nil, me == nil or me.waiting, false)
	current.Enabled = eventVisible and (fighting or not Ui.isSmallScreen())
end

-- HUD を出すか隠すかを切り替える（イベントシーンの再生中は隠す）
function HUDController.setVisible(visible: boolean)
	eventVisible = visible
	refreshVisible()
	GekihaHyoji.refreshActive()
end

function HUDController.start()
	local gui = buildGui()
	task.spawn(disableCoreHealth)

	-- ゲージは次の1本までの量を出す。本数が上限なら満タンで、使えるものと同じ金で出す（ためている途中は橙）。
	-- ストックの丸は使える本数だけ金で塗り、空の丸は弱い金属の色の縁だけにする（体力の危険の赤と分ける）
	local function refreshOugi()
		local hyoji = OugiHyoji.of(player:GetAttribute("OugiStock"), player:GetAttribute("OugiGauge"))
		TweenService:Create(gui.gaugeFill, TWEEN, { Size = UDim2.fromScale(hyoji.ratio, 1) }):Play()
		gui.gaugeFill.BackgroundColor3 = if hyoji.gauge == "Manten"
			then HudIsho.jotaiIroOf(true).nuri
			else Ui.Color.Gauge
		for index, pip in gui.pips do
			local iro = HudIsho.jotaiIroOf(hyoji.maru[index] == "Tsukaeru")
			pip.frame.BackgroundColor3 = iro.nuri
			pip.frame.BackgroundTransparency = iro.nuriTransparency
			pip.fuchi.Color = iro.fuchi
		end
	end

	-- 持ち込んだ秘計の枚に、名前と切るボタンを出す。使用済みの枚は暗くする。
	-- タッチの配置では、タッチの操作ボタンが枚を出すので隠す
	local function refreshHikei()
		local mochikomi = Hikei.decodeList(player:GetAttribute(Hikei.MOCHIKOMI_ATTRIBUTE))
		local used = Hikei.decodeList(player:GetAttribute(Hikei.USED_ATTRIBUTE))
		gui.hikeiRow.Visible = #mochikomi > 0 and not Ui.touchLayout().active
		for slot, view in gui.hikeiSlots do
			local id = mochikomi[slot]
			local definition = if id then Hikei.get(id) else nil
			view.frame.Visible = definition ~= nil
			if definition then
				local isUsed = table.find(used, definition.id) ~= nil
				view.key.Text = Ui.label(InputMap.Hikei[slot].labels)
				view.name.Text = definition.displayName
				view.frame.BackgroundTransparency = if isUsed then HIKEI_USED_TRANSPARENCY else HIKEI_TRANSPARENCY
				view.fuchi.Transparency = if isUsed then HIKEI_USED_FUCHI_TRANSPARENCY else HIKEI_FUCHI_TRANSPARENCY
				view.key.TextColor3 = if isUsed then Ui.Color.Disabled else HudIsho.Color.Kin
				view.name.TextColor3 = if isUsed then Ui.Color.Disabled else Ui.Color.Text
				view.used.Visible = isUsed
				view.sen.Visible = isUsed
			end
		end
	end

	local healthConnections: { RBXScriptConnection } = {}
	local function watchHealth(character: Model)
		for _, connection in healthConnections do
			connection:Disconnect()
		end
		table.clear(healthConnections)
		local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
		if not humanoid then
			return
		end
		local function refresh()
			local ratio = if humanoid.MaxHealth > 0 then math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1) else 0
			TweenService:Create(gui.healthFill, TWEEN, { Size = UDim2.fromScale(ratio, 1) }):Play()
			gui.healthFill.BackgroundColor3 = if ratio <= LOW_HEALTH then Ui.Color.HealthLow else Ui.Color.Health
			gui.healthText.Text = `{math.ceil(humanoid.Health)} / {math.ceil(humanoid.MaxHealth)}`
		end
		table.insert(healthConnections, humanoid.HealthChanged:Connect(refresh))
		table.insert(healthConnections, humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(refresh))
		refresh()
	end

	player:GetAttributeChangedSignal("OugiStock"):Connect(refreshOugi)
	player:GetAttributeChangedSignal("OugiGauge"):Connect(refreshOugi)
	player:GetAttributeChangedSignal(Hikei.MOCHIKOMI_ATTRIBUTE):Connect(refreshHikei)
	player:GetAttributeChangedSignal(Hikei.USED_ATTRIBUTE):Connect(refreshHikei)
	player.CharacterAdded:Connect(watchHealth)
	if player.Character then
		task.spawn(watchHealth, player.Character)
	end
	-- 操作の案内（#182 の PM判断 10/21 09:50）。出す・消す時刻は SosaAnnai が決め、見た目が変わる時刻だけ task.delay で待つ
	local annai = SosaAnnai.new()
	local annaiToken = 0
	local annaiTweens: { Tween } = {}
	local function hyokiOf(layout: Ui.TouchLayout): SosaAnnai.Hyoki?
		return SosaAnnai.hyokiOf(Ui.inputKind(), layout.active)
	end
	-- 案内の濃さと札を今の時刻の見た目にし、薄くしている間は消えきるまで薄くする
	local function applyAnnai()
		annaiToken += 1
		local token = annaiToken
		for _, tween in annaiTweens do
			tween:Cancel()
		end
		table.clear(annaiTweens)
		local now = os.clock()
		local view = SosaAnnai.viewOf(annai, now)
		local nextAt = SosaAnnai.nextChangeOf(annai, now)
		gui.hint.Visible = view.koi > 0
		gui.hint.TextTransparency = 1 - view.koi
		gui.hintRinkaku.Transparency = 1 - view.koi * (1 - gui.hintRinkakuTransparency)
		if view.usureru and nextAt then
			local info = TweenInfo.new(nextAt - now, Enum.EasingStyle.Linear)
			table.insert(annaiTweens, TweenService:Create(gui.hint, info, { TextTransparency = 1 }))
			table.insert(annaiTweens, TweenService:Create(gui.hintRinkaku, info, { Transparency = 1 }))
			for _, tween in annaiTweens do
				tween:Play()
			end
		end
		gui.fuda.Visible = view.fuda
		gui.hint:SetAttribute("AnnaiKaisu", annai.kaisu)
		gui.hint:SetAttribute("AnnaiRiyu", annai.riyu)
		gui.hint:SetAttribute("AnnaiHyoki", annai.hyoki)
		if nextAt then
			task.delay(math.max(nextAt - now, 0), function()
				if token == annaiToken then
					applyAnnai()
				end
			end)
		end
	end
	-- 札かキーとボタンで、出している案内を消し、消えている案内を出し直す
	local function toggleAnnai()
		SosaAnnai.toggle(annai, os.clock())
		applyAnnai()
	end

	-- タッチの配置では操作の案内と「操作」の札を隠す（左上へ移した撃破数の並びは GekihaHyoji、枠の位置と縮めるのは
	-- Ui.fitTouchLayout）
	local function applyTouchLayout(layout: Ui.TouchLayout)
		refreshHikei()
		SosaAnnai.setHyoki(annai, os.clock(), hyokiOf(layout))
		applyAnnai()
	end

	-- 再出撃の保護の残り。戦闘のフェーズで、倒れていなくて、サーバーが付けた保護の時刻が残っている間だけ出す
	local function refreshHogo()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local untilAt = if character then character:GetAttribute(Saishutsugeki.HOGO_ATTRIBUTE) else nil
		local state = PartyClient.get()
		local text: string? = nil
		if type(untilAt) == "number" and humanoid and humanoid.Health > 0 and state and state.phase == "Battle" then
			text = Saishutsugeki.hogoTextOf(untilAt - workspace:GetServerTimeNow())
		end
		local visible = text ~= nil
		if text then
			gui.hogoTime.Text = text
		end
		if gui.hogo.Visible ~= visible then
			gui.hogo.Visible = visible
			-- 操作の案内と「操作」の札を、保護の表示の上へ寄せる（タッチの配置ではどちらも出さない）。
			-- HUD の上の台詞も同じ高さだけ寄せる
			local lift = if visible then HOGO_HEIGHT + HOGO_GAP else 0
			local position = UDim2.new(0, MARGIN, 1, -(MARGIN + PANEL_HEIGHT + HINT_GAP + lift))
			gui.hint.Position = position
			gui.fuda.Position = position
			Ui.setHudLift(lift)
		end
	end

	Ui.onInputKindChanged(function()
		gui.hint.Text = hintText()
		gui.fuda.Text = fudaText()
		refreshHikei()
		-- 表記が替わったら、この出撃でまだ自動で出していない表記の案内を出す
		SosaAnnai.setHyoki(annai, os.clock(), hyokiOf(Ui.touchLayout()))
		applyAnnai()
	end)
	-- 出撃の開始（戦闘の操作を受け付け始めた）で案内を出し、戦闘の外へ出たら案内も札も隠す。タッチの配置は同じ
	-- PartyState の変化で TouchControlsController が決めるので、決め終わった後に表記を読む（タッチの配置で始めた出撃で、
	-- まだ出していないキーボードの表記を出したことにしない）
	InputController.activeChanged:Connect(function(active: boolean)
		task.defer(function()
			if active ~= InputController.isActive() then
				return
			end
			if active then
				SosaAnnai.start(annai, os.clock(), hyokiOf(Ui.touchLayout()))
			else
				SosaAnnai.stop(annai)
			end
			applyAnnai()
		end)
	end)
	InputController.sosaPressed:Connect(toggleAnnai)
	gui.fuda.Activated:Connect(toggleAnnai)
	-- 札にマウスを載せている間は、縁を金にして押せることを見せる
	gui.fuda.MouseEnter:Connect(function()
		gui.fudaFuchi.Color = HudIsho.Color.Kin
	end)
	gui.fuda.MouseLeave:Connect(function()
		gui.fudaFuchi.Color = HudIsho.Color.Kinzoku
	end)
	RunService.Heartbeat:Connect(refreshHogo)
	Ui.onTouchLayoutChanged(applyTouchLayout)
	PartyClient.changed:Connect(refreshVisible)
	Ui.onSafeAreaChanged(refreshVisible)
	-- 撃破数の表示と撃破の演出（HUD を出しているか、イベントシーンの再生中でないかを渡す）
	GekihaHyoji.start(function(): boolean
		return eventVisible
	end)
	refreshOugi()
	if InputController.isActive() then
		SosaAnnai.start(annai, os.clock(), hyokiOf(Ui.touchLayout()))
	end
	applyTouchLayout(Ui.touchLayout())
	refreshVisible()
end

return HUDController
