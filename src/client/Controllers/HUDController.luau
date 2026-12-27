--!strict
-- 画面下部の HUD。自分の体力、奥義ゲージ（次の1本までの量とストックの本数）、撃破数、持ち込んだ秘計の残りを出す。
-- 体力は Humanoid から、奥義ゲージは Player の Attribute（OugiGauge・OugiStock）から、
-- 秘計は Player の Attribute（HikeiMochikomi・HikeiUsed。ReplicatedStorage.Shared.Hikei の decodeList で読む）から読む。
-- 撃破数（Player の Attribute の Gekihasu）の表示と撃破の演出は GekihaHyoji が持つ（#182）。Roblox 標準の体力表示は消す。
-- 通常の画面は戦場と共闘を見やすく静かにし、撃破と秘計の見せ場との差を強める（#182 の PM判断 2026-10-22 18:46。左下の枠の
-- 人物の丸い絵と、その上の横長の操作の案内と「操作」の札を消した。新しい説明をいつも出す形で埋め直さない）
--
-- - 左下の枠は、右下の撃破の表示と左右で対になる墨の帯（見本の A「墨斬り」の左下）。地は左を濃く右へ薄れさせ、上の縁に右へ
--   薄れる金属の色の細線を引く（四角い縁取り・角の丸み・右上の斜めの切り込みは使わない）。高さは撃破の表示の枠とそろえ、
--   2つの帯の上端を同じ高さにする。1行目に体力の長いゲージと数、2行目に奥義ゲージの細いゲージとストックの本数（上限の数だけ
--   丸を並べる）。大きさ・並び・地の薄れ方は ReplicatedStorage.Shared.TairyokuWaku で、内側の余白と項目の間は HUD の間隔の
--   決まり（ReplicatedStorage.Shared.HudKankaku）。体力の数とストックの右端を枠の右の余白でそろえ、2行とも枠の中に収める
--   （#178）。見出し（体力・奥義）は小さい金属の色の字にして、ゲージと体力の数より弱く出す
-- - 使えるストックの丸と満タンの奥義ゲージは金、空の丸は塗らずに弱い金属の色の縁だけにし、体力が危ないときの赤と分ける
--   （#182・#178 の PM判断 10/21 09:50。判断は ReplicatedStorage.Shared.OugiHyoji、色は HudIsho.jotaiIroOf）。
--   ためている途中のゲージは橙
-- - 再出撃の保護の間は、体力の枠の上に「再出撃保護中」と残りの秒数、外れる条件（攻撃・奥義・秘計を使うと解除）を出す（#117）。
--   狭い画面では外れる条件を隠して残りの秒数を読める大きさにする（TairyokuWaku.hogoHyojiOf。#178）。
--   残りはキャラクターの Attribute の HogoUntil（ReplicatedStorage.Shared.Saishutsugeki.HOGO_ATTRIBUTE）とサーバーの時刻で数え、
--   時間切れ・攻撃・奥義・秘計（サーバーが Attribute を消す）・倒れたとき・戦闘のフェーズの外で消す。出す間は HUD の上の
--   戦闘中の台詞を同じ高さだけ上へ寄せる（Ui.setHudLift）
-- - 右下に撃破数（GekihaHyoji）。そのすぐ上に、持ち込んだ秘計の枚を枚の順に並べ、秘計→撃破の合計を
--   近い一群に見せる（#182 の PM判断 10/21 20:52。#354。撃破の節目は画面の上寄りの墨帯。SumiobiHyoji）。枚は #182 の共通の意匠
--   （暗い半透明の地と薄い金属の縁）で、名前（18px の太字）を主にし、切るボタンの表記を小さいキーの札（使えるときは金）にして
--   名前の隣に置く（並びは ReplicatedStorage.Shared.HikeiMai。表記が長いゲームパッドではキーの札を名前の上）。ボタン表記は
--   入力の対応表（InputMap.Hikei）から引き、入力の種類で切り替える。使用済みの枚はキーの札に短い「済」の印を出し、地と縁を
--   薄くして文字を灰色にし、枚を斜めに切る線でも見分ける（色だけに頼らない）。
--   使用済みは秘計の使用済みの Attribute（サーバーの確定値）が変わったらすぐ出し、演出を待たない。持ち込みが無いときは出さない。
--   使用回数・重複の禁止・発動の判定は HikeiService のまま
-- - 自分の秘計を使ったとき（使用済みが新しく増えたとき。初めて読んだ値と減ったときは出さない）は、その枚を金に光らせて
--   名前を少し広げ、画面の上寄りに墨帯のカットイン（SumiobiHyoji。顔・朱の「秘計」の印・秘計の名前・系統の札・説明。#182 の
--   PM判断 2026-10-22 15:37・15:47）を Config.luau の DaiEnshutsu 節の HikeiTime 秒出して Kieru 秒で消す（前の枚の上の墨の払いと
--   金の線は、帯に置き換えた）。使用済みの印はすぐ出し、帯を待たない。大演出は同時に1件で、危機の間は出さない
--   （DaiEnshutsuKanri。出している節目の帯は打ち切る）。演出の軽減の間と操作ボタンを出している間は出さない（操作ボタンを出している間の枚の金の光と
--   「済」の判子と帯は TouchControlsController が出す）。確かめる用に、枚の並び（Hikei）の Attribute に、光と帯を出した回数
--   （HaraiKaisu）と最後の出し方（SaigoHaraiKatachi。Midashi か Hashi）を書く
-- - イベントシーンの再生中は setVisible で隠す
-- - 決着の演出の中の会話（勝利の会話。KetchakuController）の間も隠す。左下の体力枠が会話窓に、右上の撃破数がスキップに重なるため
--   （#126 の PM判断 2026-11-10 10:58。案は ReplicatedStorage.Shared.Ketchaku の hudTaihiOf、窓口の SetKetchakuKaiwa Hud Mae で隠さない前の形）。
--   会話を終えたら（流しきった・全員がスキップ・演出を抜けた）戻す。確かめる用に、隠しているかを ScreenGui の Attribute KaiwaTaihi に書く
-- - 小さい画面（スマホ横画面。Ui.isSmallScreen）では、戦闘のフェーズの出撃メンバーにだけ出す。ロビー・リザルトと
--   待機中の人には出さない（狭い画面を出撃前の画面に使う。出す条件は画面上部の戦況と同じ BattleStatus.isVisible）
-- - タッチの配置（スマホの戦闘の操作ボタンを出している間と、画面が小さい人の戦闘の画面。Ui.touchLayout の active）では、
--   右下を操作ボタンに空けるため、撃破数を左上（ReplicatedStorage.Shared.TouchLayout の touchGekihasuOf）へ移す。見た目は PC と
--   同じ形で、左上の空けてある範囲に収まる大きさへ詰める（#221 の PM判断 2026-12-01）。体力と奥義ゲージの枠と撃破数は、
--   画面の大きさに合わせて縮める
-- - 操作ボタンを出している間（Ui.touchLayout の botan）は、秘計の枚を隠す（秘計の枚はタッチの操作ボタンが名前と使用済みを出す）。
--   タッチの配置でも操作ボタンを出していない間（ゲームパッドをつないだスマホ・狭い PC の窓。#222 の PM判断 2026-12-03）は、
--   キーの札つきの秘計の枚を、タッチの配置が秘計の枚に空けてある左上（撃破数の下。TouchLayout の hikei）へ収めて出す
--   （HikeiMai.touchWakuOf。縮めた分だけ文字を大きくして読める下限を保つ）。自分の秘計を使った枚の光と墨帯もここが出す

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local BattleStatus = require(ReplicatedStorage.Shared.BattleStatus)
local Config = require(ReplicatedStorage.Shared.Config)
local DaiEnshutsu = require(ReplicatedStorage.Shared.DaiEnshutsu)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local HikeiMai = require(ReplicatedStorage.Shared.HikeiMai)
local HudKankaku = require(ReplicatedStorage.Shared.HudKankaku)
local InputMap = require(ReplicatedStorage.Shared.InputMap)
local Ketchaku = require(ReplicatedStorage.Shared.Ketchaku)
local MojiOsame = require(ReplicatedStorage.Shared.MojiOsame)
local OugiHyoji = require(ReplicatedStorage.Shared.OugiHyoji)
local Saishutsugeki = require(ReplicatedStorage.Shared.Saishutsugeki)
local TairyokuWaku = require(ReplicatedStorage.Shared.TairyokuWaku)
local TouchLayout = require(ReplicatedStorage.Shared.TouchLayout)
local DaiEnshutsuKanri = require(script.Parent.Parent.DaiEnshutsuKanri)
local GekihaHyoji = require(script.Parent.Parent.GekihaHyoji)
local GengoKanri = require(script.Parent.Parent.GengoKanri)
local HudIsho = require(script.Parent.Parent.HudIsho)
local OugiAizu = require(script.Parent.Parent.OugiAizu)
local MisebaMa = require(script.Parent.Parent.MisebaMa)
local PartyClient = require(script.Parent.Parent.PartyClient)
local SumiobiHyoji = require(script.Parent.Parent.SumiobiHyoji)
local TairyokuZanzo = require(script.Parent.Parent.TairyokuZanzo)
local Ui = require(script.Parent.Parent.Ui)
local KetchakuController = require(script.Parent.KetchakuController)

local HUDController = {}

local player = Players.LocalPlayer
local screen: ScreenGui? = nil
-- イベントシーンの再生中でないか（setVisible）
local eventVisible = true
-- 決着の演出の中の会話の間で、隠す案（Taihi）か
local kaiwaTaihi = false

-- 画面の端からの余白（HUD の間隔の決まりの HudKankaku.Hashi）と、左下の枠の大きさ（ピクセル。ReplicatedStorage.Shared.TouchLayout の
-- STATUS_WIDTH・STATUS_HEIGHT も TairyokuWaku を読む）
local MARGIN = HudKankaku.Hashi
local PANEL_WIDTH = TairyokuWaku.WIDTH
local PANEL_HEIGHT = TairyokuWaku.HEIGHT
-- 枠の中の並び（見出し・ゲージの左端とゲージの長さ・行の縦の中心・体力の数とストックの右端。TairyokuWaku.narabi）
local NARABI = TairyokuWaku.narabi()
-- 枠の内側の左の余白（HudKankaku.WakuYoko）。再出撃の保護の表示の文も、この余白から書く
local PANEL_PADDING = HudKankaku.WakuYoko
-- 見出し（体力・奥義）の文字の大きさと幅（2字ぶん。TairyokuWaku.MIDASHI_WIDTH）
local HEADING_SIZE = Ui.TextSize.Small
local HEADING_WIDTH = TairyokuWaku.MIDASHI_WIDTH
-- 体力の数の欄の幅（「360 / 360」が右の余白の内に入る幅。TairyokuWaku.SUU_WIDTH）と文字の大きさ（主の段の数として 20px 以上。
-- #182 の PM判断 10/21 20:52）
local HEALTH_TEXT_WIDTH = TairyokuWaku.SUU_WIDTH
local HEALTH_TEXT_SIZE = TairyokuWaku.SUU_SIZE
-- 1行目（体力）と2行目（奥義）の縦の中心と行の箱の高さ、体力の長いゲージと奥義の細いゲージの太さ
local ROW1_Y = NARABI.row1Y
local ROW2_Y = NARABI.row2Y
local ROW_HEIGHT = TairyokuWaku.ROW_HEIGHT
local HEALTH_BAR_HEIGHT = TairyokuWaku.HEALTH_BAR_HEIGHT
local GAUGE_HEIGHT = TairyokuWaku.GAUGE_HEIGHT
-- 再出撃の保護の表示の地の透明度（一時の知らせの枠と同じ）
local HOGO_TRANSPARENCY = HudIsho.Shirase.Transparency
-- ストックの丸の大きさと間隔と縁の太さ。丸は右の余白の内に、右端をそろえて並べる
local PIP_SIZE = TairyokuWaku.MARU
local PIP_GAP = TairyokuWaku.MARU_KAN
local PIP_STROKE = 1
-- 秘計の枚の大きさ（HikeiMai）と間隔。
-- 枚どうしの間は HUD の間隔の決まり（HudKankaku.Narabi）。撃破数の枠と枚の並びの間は HudKankaku.TonariGekiha
-- （TouchLayout も読む。#354 で間に挟んでいた帯を無くした）
local HIKEI_WIDTH = HikeiMai.WIDTH
local HIKEI_HEIGHT = HikeiMai.HEIGHT
local HIKEI_GAP = HudKankaku.Narabi
local HIKEI_ABOVE = HudKankaku.TonariGekiha
-- 自分の秘計を使ったときに名前を広げる倍率（資料の A の秘計発動の、押した枚の 1.12 倍）
local HARAI_POP = 1.12
-- 再出撃の保護の表示の大きさと、体力の枠との間（ピクセル）。大きさを変えたら ReplicatedStorage.Shared.TouchLayout の
-- HOGO_WIDTH・HOGO_HEIGHT も直す（中にいる拠点の固定札は、保護の表示と、上へ寄せた台詞を
-- 避ける）。枠との間は HUD の間隔の決まり（HudKankaku.TsumiHogo。TouchLayout も読む）
local HOGO_WIDTH = TairyokuWaku.HOGO_WIDTH
local HOGO_HEIGHT = TairyokuWaku.HOGO_HEIGHT
local HOGO_GAP = HudKankaku.TsumiHogo

local TWEEN = TweenInfo.new(0.15)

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

-- 体力の数（RichText）。#182 の PM判断 2026-10-22 朝で見比べた A「墨斬り」にそろえ、今の体力を大きく白で、上限を項目の名前と
-- 同じ大きさ（HEADING_SIZE）の金属の色で弱く書く
local function healthTextOf(health: number, maxHealth: number, hojo: boolean): string
	if not hojo then
		return tostring(math.ceil(health))
	end
	return `{math.ceil(health)}<font size="{HEADING_SIZE}" color="#{HudIsho.Color.Kinzoku:ToHex()}"> / {math.ceil(
		maxHealth
	)}</font>`
end

-- 横長のゲージ。左端と長さは枠の中の並び（TairyokuWaku.narabi）で、縦の中心を centerY にして置き、中身（Fill）の幅を
-- 割合で変える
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
		Position = UDim2.fromOffset(NARABI.gaugeX, centerY),
		Size = UDim2.fromOffset(NARABI.gaugeWidth, height),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 3) }),
		-- ゲージの縁は枠の上の縁の細線と同じ金属の色（金は成果と操作できるものの強調に使う）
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
	-- キーの札（切るボタンの表記か、使用済みの「済」）とその縁
	key: TextLabel,
	keyFuchi: UIStroke,
	-- 「済」の判子を広げる倍率（自分の秘計を使ったとき）
	keyPop: UIScale,
	name: TextLabel,
	-- 名前を広げる倍率（自分の秘計を使ったとき）
	namePop: UIScale,
	-- 枚を斜めに切る線の印（使用済み）
	sen: Frame,
	-- 自分の秘計を使ったときに枚を金に光らせる地と、動かしている Tween、出し直したら古い処理を捨てる番号
	hikari: Frame,
	tweens: { Tween },
	token: number,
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
	healthBar: Frame,
	healthFill: Frame,
	healthText: TextLabel,
	healthLabel: TextLabel,
	ougiLabel: TextLabel,
	gaugeBar: Frame,
	gaugeFill: Frame,
	pips: { Pip },
	hikeiRow: Frame,
	hikeiSlots: { HikeiSlot },
	-- 再出撃の保護の表示と、残りの秒数
	hogo: Frame,
	hogoTime: TextLabel,
	hogoKaijo: TextLabel,
}

-- タッチの配置で操作ボタンを出していない間（ゲームパッドをつないだスマホ・狭い PC の窓。#222 の PM判断 2026-12-03）の、秘計の枚の
-- 並べ方（HikeiMai.touchWakuOf）と、並びの左上の位置（実際の画面のピクセル。タッチの配置が秘計の枚に空けてある範囲の左上）。
-- PC の配置と、操作ボタンを出している間（枚を隠す）は nil
local function touchHikeiWakuOf(): (HikeiMai.TouchWaku?, number, number)
	local layout = Ui.touchLayout()
	local placement = layout.placement
	if not layout.active or layout.botan or not placement then
		return nil, 0, 0
	end
	local s = placement.scale
	local ichi, ni = placement.hikei[1], placement.hikei[2]
	if not ichi then
		return nil, 0, 0
	end
	local pitch = if ni then (ni.x - ichi.x) * s else ichi.width * s
	return HikeiMai.touchWakuOf(ichi.width * s, ichi.height * s, pitch), ichi.x * s, ichi.y * s
end

-- 持ち込んだ秘計の枚を並べる。枚は秘計のボタンの数だけ作り、持ち込みの無い枚は隠す
local function buildHikeiRow(): (Frame, { HikeiSlot })
	local slots: { HikeiSlot } = {}
	local children: { Instance } = {
		Ui.create("UIListLayout", {
			Name = "Narabi",
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, HIKEI_GAP),
		}),
		-- タッチの配置で操作ボタンを出していない間に、並びを縮める（placeHikeiRow）
		Ui.create("UIScale", { Name = "TouchScale" }),
	}
	for slot = 1, #InputMap.Hikei do
		-- 枚の中の並び（位置と大きさ）は refreshHikei が HikeiMai で決める。キーの札は小さい札（縁と角の丸み）にする
		local keyFuchi = Ui.create("UIStroke", {
			Name = "Fuchi",
			Color = HudIsho.Color.Kin,
			Thickness = 1,
			Transparency = 0.35,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		})
		local key = label({
			Name = "Key",
			TextSize = HikeiMai.KEY_SIZE,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = HudIsho.Color.Kin,
			ZIndex = 2,
		})
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 3), Parent = key })
		keyFuchi.Parent = key
		local keyPop: UIScale = Ui.create("UIScale", { Name = "Pop", Parent = key })
		local name = label({
			Name = "HikeiName",
			Font = Ui.Font.Heavy,
			TextSize = HikeiMai.NAME_SIZE,
			ZIndex = 2,
		})
		HudIsho.rinkaku(name, 1.5)
		local namePop: UIScale = Ui.create("UIScale", { Name = "Pop", Parent = name })
		-- 使用済みの印。枚を左下から右上へ斜めに切る線（入力は受け取らない）
		local sen = HudIsho.kirikomi({
			Name = "UsedSen",
			Position = UDim2.fromScale(0.5, 0.62),
			Size = UDim2.new(1, -8, 0, 2),
			ZIndex = 3,
			Visible = false,
		}, Ui.Color.Disabled, HIKEI_SEN_ROTATION, "None")
		-- 自分の秘計を使ったときに枚を金に光らせる地（文字の下。資料の A の秘計発動）
		local hikari = Ui.create("Frame", {
			Name = "Hikari",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = HudIsho.Color.Kin,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 1,
			Visible = false,
		}, { Ui.create("UICorner", { CornerRadius = UDim.new(0, HudIsho.Mai.Kado) }) })
		local fuchi = HudIsho.fuchi(1, HIKEI_FUCHI_TRANSPARENCY)
		local frame = HudIsho.obi({
			Name = `Hikei{slot}`,
			LayoutOrder = slot,
			Size = UDim2.fromOffset(HIKEI_WIDTH, HIKEI_HEIGHT),
			Visible = false,
		}, HIKEI_TRANSPARENCY, "None")
		for _, child in
			{
				Ui.create("UICorner", { CornerRadius = UDim.new(0, HudIsho.Mai.Kado) }),
				fuchi,
				hikari,
				key,
				name,
				sen,
			}
		do
			child.Parent = frame
		end
		table.insert(slots, {
			frame = frame,
			fuchi = fuchi,
			key = key,
			keyFuchi = keyFuchi,
			keyPop = keyPop,
			name = name,
			namePop = namePop,
			sen = sen,
			hikari = hikari,
			tweens = {},
			token = 0,
		})
		table.insert(children, frame)
	end
	local row = Ui.create("Frame", {
		Name = "Hikei",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -MARGIN, 1, -MARGIN),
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
		Position = UDim2.fromOffset(NARABI.migi, ROW1_Y),
		Size = UDim2.fromOffset(HEALTH_TEXT_WIDTH, ROW_HEIGHT),
		Font = Ui.Font.Heavy,
		TextSize = HEALTH_TEXT_SIZE,
		TextXAlignment = Enum.TextXAlignment.Right,
		RichText = true,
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
		Position = UDim2.fromOffset(NARABI.migi, ROW2_Y),
		Size = UDim2.fromOffset(TairyokuWaku.stockWidthOf(Config.Ougi.MaxStock), PIP_SIZE),
		BackgroundTransparency = 1,
	}, pipChildren)

	-- 再出撃の保護の表示。体力の枠の上に置き、枠と一緒にタッチの配置で縮める。一時の知らせの意匠（墨の地・角の丸み・薄い
	-- 金属の縁。HudIsho.Shirase）で、文の左端を体力の枠の見出しの左端にそろえる（左右の余白は HudKankaku.WakuYoko）
	local hogoTime = label({
		Name = "Time",
		Position = UDim2.fromOffset(PANEL_PADDING, TairyokuWaku.HOGO_JIKAN_Y),
		Size = UDim2.new(1, -PANEL_PADDING * 2, 0, TairyokuWaku.HOGO_JIKAN_HEIGHT),
		Font = Ui.Font.Heavy,
		TextSize = TairyokuWaku.HOGO_JIKAN_SIZE,
		TextColor3 = Ui.Color.Accent,
		Text = "",
	})
	local hogoKaijo = label({
		Name = "Kaijo",
		Position = UDim2.fromOffset(PANEL_PADDING, 24),
		Size = UDim2.new(1, -PANEL_PADDING * 2, 0, 18),
		TextSize = TairyokuWaku.HOGO_KAIJO_SIZE,
		MojiBun = Saishutsugeki.hogoKaijoText,
	})
	local hogo = Ui.create("Frame", {
		Name = "Hogo",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromOffset(0, -HOGO_GAP),
		Size = UDim2.fromOffset(HOGO_WIDTH, HOGO_HEIGHT),
		BackgroundColor3 = HudIsho.Color.Sumi,
		BackgroundTransparency = HOGO_TRANSPARENCY,
		BorderSizePixel = 0,
		Visible = false,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, HudIsho.Shirase.Corner) }),
		HudIsho.fuchi(HudIsho.Shirase.Fuchi),
		hogoTime,
		hogoKaijo,
	})

	local healthLabel = label({
		Name = "HealthLabel",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(NARABI.midashiX, ROW1_Y),
		Size = UDim2.fromOffset(HEADING_WIDTH, ROW_HEIGHT),
		TextSize = HEADING_SIZE,
		TextColor3 = HudIsho.Color.Kinzoku,
		MojiKey = "Hud.HealthLabel",
	})
	local ougiLabel = label({
		Name = "OugiLabel",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(NARABI.midashiX, ROW2_Y),
		Size = UDim2.fromOffset(HEADING_WIDTH, ROW_HEIGHT),
		TextSize = HEADING_SIZE,
		TextColor3 = HudIsho.Color.Kinzoku,
		MojiKey = "Hud.OugiLabel",
	})

	-- 左下の枠。右下の撃破の表示と左右で対になる墨の帯で、地は左を濃く右へ薄れ（TairyokuWaku.OBI_USURE）、上の縁に右へ
	-- 薄れる金属の色の細線を引く（撃破の表示の上の縁の細線と同じ作り）。四角い縁取り・角の丸み・斜めの切り込みは付けない
	local panel = Ui.create("Frame", {
		Name = "Status",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, MARGIN, 1, -MARGIN),
		Size = UDim2.fromOffset(PANEL_WIDTH, PANEL_HEIGHT),
		BackgroundColor3 = HudIsho.Color.Sumi,
		BackgroundTransparency = TairyokuWaku.OBI_TRANSPARENCY,
		BorderSizePixel = 0,
	}, {
		Ui.create("UIGradient", { Name = "Fade", Transparency = HudIsho.sequence(TairyokuWaku.OBI_USURE) }),
		HudIsho.kirikomi({
			Name = "Fuchi",
			Position = UDim2.fromOffset(PANEL_WIDTH / 2, 0),
			Size = UDim2.fromOffset(PANEL_WIDTH, 1),
		}, HudIsho.Color.Kinzoku, 0, "Right"),
		healthLabel,
		ougiLabel,
		healthBar,
		healthText,
		gaugeBar,
		stock,
		hogo,
	})

	-- 撃破数の枠（GekihaHyoji）
	local gekihasu = GekihaHyoji.build()

	local hikeiRow, hikeiSlots = buildHikeiRow()

	screen = Ui.screenGui("HUD", Ui.Layer.Hud, { panel, gekihasu, hikeiRow })

	-- タッチの配置では、体力と奥義ゲージの枠を縮め、撃破数を左上へ移す。撃破数の枠は PC と同じ形のまま、左上の空けてある
	-- 範囲に収まる倍率を戦闘の画面の倍率に掛ける（TouchLayout.touchGekihasuOf。#221 の PM判断 2026-12-01）
	Ui.fitTouchLayout(panel)
	local touchGekihasu = TouchLayout.touchGekihasuOf()
	local refreshGekihasu = Ui.fitTouchLayout(
		gekihasu,
		UDim2.fromOffset(touchGekihasu.rect.x, touchGekihasu.rect.y),
		Vector2.zero,
		function(scale: number): number
			return scale * touchGekihasu.scale
		end,
		function()
			local size = Ui.realSafeAreaSize()
			local place = TouchLayout.pcGekihasuOf(size.X, size.Y, Ui.topbar())
			return UDim2.fromOffset(place.rect.x + place.rect.width, place.rect.y), Vector2.new(1, 0), place.scale
		end
	)
	-- 撃破数を右上へ移した窓は秘計の枚を画面の下の余白にそろえ、右下に置く窓は撃破の表示のすぐ上に積む。
	-- タッチの配置で操作ボタンを出していない間は、タッチの配置が秘計の枚に空けてある左上の範囲へ、枚の順に左から収める
	-- （touchHikeiWakuOf。操作ボタンの枚と同じ場所。操作ボタンを出している間は refreshHikei が隠す）
	local hikeiNarabi = hikeiRow:FindFirstChild("Narabi") :: UIListLayout
	local hikeiScale = hikeiRow:FindFirstChild("TouchScale") :: UIScale
	local function placeHikeiRow()
		refreshGekihasu()
		local waku, x, y = touchHikeiWakuOf()
		hikeiRow:SetAttribute("TouchWaku", waku ~= nil)
		if waku then
			hikeiScale.Scale = waku.scale
			hikeiNarabi.HorizontalAlignment = Enum.HorizontalAlignment.Left
			hikeiNarabi.Padding = UDim.new(0, waku.aida)
			hikeiRow.AnchorPoint = Vector2.zero
			hikeiRow.Position = UDim2.fromOffset(x, y)
			return
		end
		hikeiScale.Scale = 1
		hikeiNarabi.HorizontalAlignment = Enum.HorizontalAlignment.Right
		hikeiNarabi.Padding = UDim.new(0, HIKEI_GAP)
		hikeiRow.AnchorPoint = Vector2.new(1, 1)
		local size = Ui.realSafeAreaSize()
		local place = TouchLayout.pcGekihasuOf(size.X, size.Y, Ui.topbar())
		local above = if place.migiue then 0 else place.rect.height + HIKEI_ABOVE
		hikeiRow.Position = UDim2.new(1, -MARGIN, 1, -(MARGIN + above))
	end
	placeHikeiRow()
	Ui.onSafeAreaChanged(placeHikeiRow)
	Ui.onTopbarChanged(placeHikeiRow)
	Ui.onTouchLayoutChanged(placeHikeiRow)

	return {
		healthBar = healthBar,
		healthFill = healthFill,
		healthText = healthText,
		healthLabel = healthLabel,
		ougiLabel = ougiLabel,
		gaugeBar = gaugeBar,
		gaugeFill = gaugeFill,
		pips = pips,
		hikeiRow = hikeiRow,
		hikeiSlots = hikeiSlots,
		hogo = hogo :: Frame,
		hogoTime = hogoTime,
		hogoKaijo = hogoKaijo,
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
	-- 小さい画面は狭く、ロビー・リザルト・待機中は出撃前の画面などの窓に使うので、その間は HUD を隠す（#221 の PM判断 2026-12-01 で残す）
	-- 見せ場の間（#674）は画面だけを隠す（知らせと目標は止めない。GekihaHyoji.refreshActive は呼ばない）
	current.Enabled = eventVisible and not kaiwaTaihi and not MisebaMa.isChu() and (fighting or not Ui.isSmallScreen())
end

-- 決着の演出の中の会話の間に隠すかを決め直す（会話の始めと終わり、窓口が案を替えたとき）
local function refreshKaiwaTaihi()
	kaiwaTaihi =
		Ketchaku.hudTaihiOf(workspace:GetAttribute(Ketchaku.KAIWA_HUD_ATTRIBUTE), KetchakuController.isKaiwaChu())
	local current = screen
	if current then
		current:SetAttribute("KaiwaTaihi", kaiwaTaihi)
	end
	refreshVisible()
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
	-- 1 本たまった時と満タンの合図（#634）。上に重ねる飾りだけを動かすので、塗り分けは上の refreshOugi のまま
	local maru: { GuiObject } = {}
	for _, pip in gui.pips do
		table.insert(maru, pip.frame)
	end
	OugiAizu.pc(gui.gaugeBar, maru)

	-- 自分の秘計を使った枚の光を止めて隠す
	local function stopHikari(view: HikeiSlot)
		for _, tween in view.tweens do
			tween:Cancel()
		end
		table.clear(view.tweens)
		view.token += 1
		view.hikari.Visible = false
		view.namePop.Scale = 1
	end

	local function hikariTween(view: HikeiSlot, object: Instance, time: number, goals: { [string]: any })
		local tween =
			TweenService:Create(object, TweenInfo.new(time, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), goals)
		table.insert(view.tweens, tween)
		tween:Play()
	end

	-- 自分の秘計を使った枚を金に光らせて HikeiMai.HIKARI_TIME 秒で引き、名前を少し広げて戻す（資料の A の秘計発動の押した枚）
	local haraiKaisu = 0
	local function playHikari(view: HikeiSlot)
		stopHikari(view)
		local token = view.token
		view.hikari.BackgroundTransparency = HikeiMai.HIKARI_TSUYOSA
		view.hikari.Visible = true
		hikariTween(view, view.hikari, HikeiMai.HIKARI_TIME, { BackgroundTransparency = 1 })
		task.delay(HikeiMai.HIKARI_TIME, function()
			if token == view.token then
				view.hikari.Visible = false
			end
		end)
		view.namePop.Scale = HARAI_POP
		hikariTween(view, view.namePop, 0.25, { Scale = 1 })
		haraiKaisu += 1
		gui.hikeiRow:SetAttribute("HaraiKaisu", haraiKaisu)
	end
	-- 自分の秘計の大演出を打ち切る（危機が始まった。DaiEnshutsuKanri。帯は SumiobiHyoji が薄く消す）
	DaiEnshutsuKanri.onUchikiri("Hikei", function()
		for _, view in gui.hikeiSlots do
			if view.hikari.Visible then
				stopHikari(view)
			end
		end
	end)

	-- 持ち込んだ秘計の枚に、名前と切るボタンのキーの札を出す（並びは HikeiMai）。使用済みの枚は暗くし、キーの札を「済」にする。
	-- 使用済みが新しく増えた枚（自分の秘計を使った）は光らせて墨帯を出す。操作ボタンを出している間（Ui.touchLayout の botan）は、
	-- タッチの操作ボタンが枚を出すので隠す。タッチの配置で操作ボタンを出していない間は、縮めた枚の文字を読める大きさにする
	-- （touchHikeiWakuOf。置き場所と倍率は buildGui の placeHikeiRow）
	local lastUsed: { string }? = nil
	local function refreshHikei()
		local mochikomi = Hikei.decodeList(player:GetAttribute(Hikei.MOCHIKOMI_ATTRIBUTE))
		local used = Hikei.decodeList(player:GetAttribute(Hikei.USED_ATTRIBUTE))
		local touch = Ui.touchLayout().botan
		local waku = touchHikeiWakuOf()
		local keySize = if waku then waku.keySize else HikeiMai.KEY_SIZE
		local nameSize = if waku then waku.nameSize else HikeiMai.NAME_SIZE
		local shinki = DaiEnshutsu.shinkiShiyoOf(lastUsed, used)
		lastUsed = used
		gui.hikeiRow.Visible = #mochikomi > 0 and not touch
		for slot, view in gui.hikeiSlots do
			local id = mochikomi[slot]
			local definition = if id then Hikei.get(id) else nil
			view.frame.Visible = definition ~= nil
			if not definition then
				stopHikari(view)
				continue
			end
			local isUsed = table.find(used, definition.id) ~= nil
			local keyText = Ui.label(InputMap.Hikei[slot].labels)
			local haichi = HikeiMai.haichiOf(keyText, Hikei.nameOf(definition.id), keySize, nameSize)
			view.key.TextSize = keySize
			view.name.TextSize = nameSize
			-- キーの札は真ん中を要に置く（「済」の判子を真ん中から広げる）
			view.key.AnchorPoint = Vector2.new(0.5, 0.5)
			view.key.Position =
				UDim2.fromOffset(haichi.key.x + haichi.key.width / 2, haichi.key.y + haichi.key.height / 2)
			view.key.Size = UDim2.fromOffset(haichi.key.width, haichi.key.height)
			view.key.Text = HikeiMai.keyTextOf(keyText, isUsed)
			view.name.Position = UDim2.fromOffset(haichi.name.x, haichi.name.y)
			view.name.Size = UDim2.fromOffset(haichi.name.width, haichi.name.height)
			view.name.Text = Hikei.nameOf(definition.id)
			-- 枚に収まらない名前だけ字を縮める（英語の Demon Form など。#524。収まる名前は nameSize のまま）
			Ui.osameru(
				view.name,
				haichi.name.width,
				nameSize,
				MojiOsame.yomeruKagenOf(nameSize, if waku then waku.scale else 1)
			)
			view.frame.BackgroundTransparency = if isUsed then HIKEI_USED_TRANSPARENCY else HIKEI_TRANSPARENCY
			view.fuchi.Transparency = if isUsed then HIKEI_USED_FUCHI_TRANSPARENCY else HIKEI_FUCHI_TRANSPARENCY
			-- キーの札は、使えるときは金、使用済みは弱い金属の色の「済」（赤い印にしない）
			view.key.TextColor3 = if isUsed then HudIsho.NibuKinzoku else HudIsho.Color.Kin
			view.keyFuchi.Color = if isUsed then HudIsho.NibuKinzoku else HudIsho.Color.Kin
			view.name.TextColor3 = if isUsed then Ui.Color.Disabled else Ui.Color.Text
			view.sen.Visible = isUsed
			-- 自分の秘計を使った枚の光と墨帯（戦闘の出撃メンバーの間だけ。軽減の間と操作ボタンを出している間は出さない）
			if table.find(shinki, definition.id) and GekihaHyoji.isActive() and not touch then
				-- 「済」の判子を広げてから戻す（使用済みはすぐ出したまま。危機の間も出す。軽減の間は広げない）
				view.keyPop.Scale = 1
				if not GekihaHyoji.isKeigen() then
					view.keyPop.Scale = HikeiMai.sumiPopOf(haichi.key)
					TweenService:Create(
						view.keyPop,
						TweenInfo.new(HikeiMai.SUMI_POP_TIME, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out),
						{ Scale = 1 }
					):Play()
				end
				local katachi = DaiEnshutsuKanri.katachiOf("Hikei")
				gui.hikeiRow:SetAttribute("SaigoHaraiKatachi", katachi)
				if katachi == "Midashi" and not GekihaHyoji.isKeigen() then
					-- 帯を置けない窓では、光らせている間だけを自分の秘計の大演出にする
					local jikan = SumiobiHyoji.hikei(definition.id)
					DaiEnshutsuKanri.hajimeru("Hikei", jikan or HikeiMai.HIKARI_TIME)
					playHikari(view)
				end
			end
		end
	end

	-- タッチの配置で枠を縮めたら、読める下限に合わせて中の出し方を替える（TairyokuWaku.hyojiOf。#178）
	local hojo = true
	local hogoTanbun = false
	local refreshHealthText: (() -> ())? = nil
	local function refreshHyoji()
		local scale = Ui.touchLayout().scale
		local hyoji = TairyokuWaku.hyojiOf(scale)
		hojo = hyoji.hojo
		gui.healthLabel.Visible = hojo
		gui.ougiLabel.Visible = hojo
		-- 見出しの欄は今の言語の文の幅（TairyokuWaku.midashiWidth。#392）。ゲージはその右から（hyoji.gaugeX）
		local midashi = UDim2.fromOffset(TairyokuWaku.midashiWidth(), ROW_HEIGHT)
		gui.healthLabel.Size = midashi
		gui.ougiLabel.Size = midashi
		for _, frame in { gui.healthBar, gui.gaugeBar } do
			frame.Position = UDim2.fromOffset(hyoji.gaugeX, frame.Position.Y.Offset)
			frame.Size = UDim2.fromOffset(hyoji.gaugeWidth, frame.Size.Y.Offset)
		end
		gui.healthText.TextSize = hyoji.suuSize
		gui.healthText.Size = UDim2.fromOffset(HEALTH_TEXT_WIDTH, hyoji.suuHeight)
		local hogoHyoji = TairyokuWaku.hogoHyojiOf(scale)
		hogoTanbun = hogoHyoji.tanbun
		gui.hogoKaijo.Visible = hogoHyoji.kaijo
		gui.hogoTime.TextSize = hogoHyoji.jikanSize
		gui.hogoTime.Position = UDim2.fromOffset(PANEL_PADDING, hogoHyoji.jikanY)
		gui.hogoTime.Size = UDim2.new(1, -PANEL_PADDING * 2, 0, hogoHyoji.jikanHeight)
		if refreshHealthText then
			refreshHealthText()
		end
	end
	Ui.onTouchLayoutChanged(refreshHyoji)
	-- 言語が変わったら、見出しの欄の幅とゲージの左端を決め直す（#392）
	GengoKanri.onKawatta(refreshHyoji)
	refreshHyoji()

	-- 減った分の残像と、大きく減った時の数の弾み（#637）
	local zanzo = TairyokuZanzo.tsukeru(gui.healthBar, gui.healthFill, gui.healthText)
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
			-- 危険の体力（DaiEnshutsu.kikenTairyokuOf）は、ゲージを赤くし、体力の数も薄い赤にする（資料の A の苦戦。上限の
			-- 「/ 上限」は金属の色のまま）
			local kiken = DaiEnshutsu.kikenTairyokuOf(humanoid.Health, humanoid.MaxHealth)
			gui.healthFill.BackgroundColor3 = if kiken then Ui.Color.HealthLow else Ui.Color.Health
			gui.healthText.TextColor3 = if kiken then HudIsho.Color.KikenMoji else Ui.Color.Text
			gui.healthText.Text = healthTextOf(humanoid.Health, humanoid.MaxHealth, hojo)
			zanzo(ratio)
		end
		refreshHealthText = refresh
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
	-- 再出撃の保護の残り。戦闘のフェーズで、倒れていなくて、サーバーが付けた保護の時刻が残っている間だけ出す
	local function refreshHogo()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local untilAt = if character then character:GetAttribute(Saishutsugeki.HOGO_ATTRIBUTE) else nil
		local state = PartyClient.get()
		local text: string? = nil
		if type(untilAt) == "number" and humanoid and humanoid.Health > 0 and state and state.phase == "Battle" then
			text = Saishutsugeki.hogoTextOf(untilAt - workspace:GetServerTimeNow(), hogoTanbun)
		end
		local visible = text ~= nil
		if text then
			gui.hogoTime.Text = text
		end
		if gui.hogo.Visible ~= visible then
			gui.hogo.Visible = visible
			-- HUD の上の台詞を、保護の表示の上へ寄せる
			Ui.setHudLift(if visible then HOGO_HEIGHT + HOGO_GAP else 0)
		end
	end

	-- 秘計の枚のボタン表記は入力の種類で替える
	Ui.onInputKindChanged(refreshHikei)
	-- 言語が変わったら、枚の名前と「済」の札を引き直して並べ直す（#392）
	GengoKanri.onKawatta(refreshHikei)
	RunService.Heartbeat:Connect(refreshHogo)
	-- 操作ボタンを出している間は秘計の枚を隠し、タッチの配置で出していない間は左上へ収める（左上へ移した撃破数の並びは
	-- GekihaHyoji、枠の位置と縮めるのは Ui.fitTouchLayout）
	Ui.onTouchLayoutChanged(refreshHikei)
	PartyClient.changed:Connect(refreshVisible)
	MisebaMa.changed:Connect(refreshVisible)
	Ui.onSafeAreaChanged(refreshVisible)
	KetchakuController.kaiwaStarted:Connect(refreshKaiwaTaihi)
	KetchakuController.kaiwaStopped:Connect(refreshKaiwaTaihi)
	workspace:GetAttributeChangedSignal(Ketchaku.KAIWA_HUD_ATTRIBUTE):Connect(refreshKaiwaTaihi)
	-- 大演出の順番（危機の見張り）と、墨帯のカットインと、撃破数の表示と撃破の演出（HUD を出しているか、イベントシーンの
	-- 再生中でないかを渡す）
	DaiEnshutsuKanri.start()
	SumiobiHyoji.start()
	GekihaHyoji.start(function(): boolean
		return eventVisible
	end)
	refreshOugi()
	refreshHikei()
	refreshKaiwaTaihi()
end

return HUDController
