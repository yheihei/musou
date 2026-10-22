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
-- - 枠の左に、操作キャラクター（Player の Attribute の CharacterId）の顔グラフィックの通常の表情を丸い絵（Kao）で出す（#182 の
--   PM判断 10/22 09:45 の原案比較で見比べた A「墨斬り」の左下）。絵は枠の中に置き、枠の大きさは変えずにゲージを縮める。
--   登録の無いキャラクターと、タッチの配置で丸が小さくなりすぎる画面では出さず、絵の無い並びにする（並びと出すかは
--   ReplicatedStorage.Shared.TairyokuWaku）。確かめる用に、枠（Status）の Attribute に KaoChara（読んだ CharacterId）と
--   KaoMieru（絵を出しているか）を書く
-- - 使えるストックの丸と満タンの奥義ゲージは金、空の丸は塗らずに弱い金属の色の縁だけにし、体力が危ないときの赤と分ける
--   （#182・#178 の PM判断 10/21 09:50。判断は ReplicatedStorage.Shared.OugiHyoji、色は HudIsho.jotaiIroOf）。
--   ためている途中のゲージは橙
-- - 再出撃の保護の間は、体力の枠の上に「再出撃保護中」と残りの秒数、外れる条件（攻撃・奥義・秘計を使うと解除）を出す（#117）。
--   残りはキャラクターの Attribute の HogoUntil（ReplicatedStorage.Shared.Saishutsugeki.HOGO_ATTRIBUTE）とサーバーの時刻で数え、
--   時間切れ・攻撃・奥義・秘計（サーバーが Attribute を消す）・倒れたとき・戦闘のフェーズの外で消す。出す間は操作の案内を上へ寄せ、
--   HUD の上の戦闘中の台詞も同じ高さだけ寄せる（Ui.setHudLift）
-- - 右下に撃破数（GekihaHyoji）。その直上の連続撃破の帯の上に、持ち込んだ秘計の枚を枚の順に並べ、秘計→連続撃破→撃破の合計を
--   近い一群に見せる（#182 の PM判断 10/21 20:52。撃破の大見出しはさらにその上。GekihaEnshutsu）。枚は #182 の共通の意匠
--   （暗い半透明の地と薄い金属の縁）で、名前（18px の太字）を主にし、切るボタンの表記を小さいキーの札（使えるときは金）にして
--   名前の隣に置く（並びは ReplicatedStorage.Shared.HikeiMai。表記が長いゲームパッドではキーの札を名前の上）。使用済みの枚は
--   キーの札に短い「済」の印を出し、地と縁を薄くして文字を灰色にし、枚を斜めに切る線でも見分ける（色だけに頼らない）。
--   使用済みは秘計の使用済みの Attribute（サーバーの確定値）が変わったらすぐ出し、演出を待たない。持ち込みが無いときは出さない。
--   使用回数・重複の禁止・発動の判定は HikeiService のまま
-- - 自分の秘計を使ったとき（使用済みが新しく増えたとき。初めて読んだ値と減ったときは出さない）は、その枚に短い墨の払いと
--   金の線を Config.luau の DaiEnshutsu 節の HikeiTime 秒出して Kieru 秒で消し、名前を少し広げる。大演出は同時に1件で、危機の
--   間は出さない（DaiEnshutsuKanri。出している節目の大見出しは打ち切る）。演出の軽減の間とタッチの配置では出さない
--   （タッチの配置の枚の金の光と「済」の判子は TouchControlsController が出す）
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
local DaiEnshutsu = require(ReplicatedStorage.Shared.DaiEnshutsu)
local GekihaEnshutsu = require(ReplicatedStorage.Shared.GekihaEnshutsu)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local HikeiMai = require(ReplicatedStorage.Shared.HikeiMai)
local HudKankaku = require(ReplicatedStorage.Shared.HudKankaku)
local InputMap = require(ReplicatedStorage.Shared.InputMap)
local OugiHyoji = require(ReplicatedStorage.Shared.OugiHyoji)
local Saishutsugeki = require(ReplicatedStorage.Shared.Saishutsugeki)
local SosaAnnai = require(ReplicatedStorage.Shared.SosaAnnai)
local TairyokuWaku = require(ReplicatedStorage.Shared.TairyokuWaku)
local TouchLayout = require(ReplicatedStorage.Shared.TouchLayout)
local DaiEnshutsuKanri = require(script.Parent.Parent.DaiEnshutsuKanri)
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
-- ReplicatedStorage.Shared.TouchLayout の STATUS_WIDTH・STATUS_HEIGHT と同じ値（TairyokuWaku）
local MARGIN = HudKankaku.Hashi
local PANEL_WIDTH = TairyokuWaku.WIDTH
local PANEL_HEIGHT = TairyokuWaku.HEIGHT
-- 枠の内側の左と右の余白（HudKankaku.WakuYoko）。体力の数とストックの右端は、右の余白でそろえる（#178）。人物の丸い絵・見出し・
-- ゲージの左端とゲージの長さは TairyokuWaku.narabiOf で決める（絵が無ければ見出しが左の余白から始まる）
local PANEL_PADDING = HudKankaku.WakuYoko
local PANEL_PADDING_RIGHT = HudKankaku.WakuYoko
local CONTENT_RIGHT = PANEL_WIDTH - PANEL_PADDING_RIGHT
-- 見出し（体力・奥義）の文字の大きさと幅（2字ぶん。TairyokuWaku.MIDASHI_WIDTH）
local HEADING_SIZE = Ui.TextSize.Small
local HEADING_WIDTH = TairyokuWaku.MIDASHI_WIDTH
-- 体力の数の欄の幅（「360 / 360」が右の余白の内に入る幅。TairyokuWaku.SUU_WIDTH）と文字の大きさ（主の段の数として 20px 以上。
-- #182 の PM判断 10/21 20:52）
local HEALTH_TEXT_WIDTH = TairyokuWaku.SUU_WIDTH
local HEALTH_TEXT_SIZE = 20
-- 1行目（体力）と2行目（奥義）の縦の中心、体力の長いゲージと奥義の細いゲージの太さ
local ROW1_Y = 26
local ROW2_Y = 58
local HEALTH_BAR_HEIGHT = 20
local GAUGE_HEIGHT = 12
-- 枠の地の透明度
local PANEL_TRANSPARENCY = 0.3
-- ストックの丸の大きさと間隔と縁の太さ。丸は右の余白の内に、右端をそろえて並べる
local PIP_SIZE = TairyokuWaku.MARU
local PIP_GAP = TairyokuWaku.MARU_KAN
local PIP_STROKE = 1
-- 人物の丸い絵の縁の太さと透明度（見本の A の 1.5px・不透明度 0.7 の金属の色）
local KAO_FUCHI = 1.5
local KAO_FUCHI_TRANSPARENCY = 0.3
-- 撃破数の枠の高さ（GekihaHyoji の枠。TouchLayout の GEKIHASU_HEIGHT と同じ値）と、秘計の枚の大きさ（HikeiMai）と間隔。
-- 枚どうしの間は HUD の間隔の決まり（HudKankaku.Narabi）。撃破数の枠と枚の並びの間には連続撃破の帯（GekihaEnshutsu の
-- RENZOKU_HEIGHT）を挟み、帯の上と下を HudKankaku.TonariRenzoku あける（TouchLayout も読む）
local GEKIHASU_HEIGHT = 72
local HIKEI_WIDTH = HikeiMai.WIDTH
local HIKEI_HEIGHT = HikeiMai.HEIGHT
local HIKEI_GAP = HudKankaku.Narabi
local HIKEI_ABOVE = HudKankaku.TonariRenzoku * 2 + GekihaEnshutsu.RENZOKU_HEIGHT
-- 自分の秘計の払い（墨の帯）の長さと太さ、金の線の長さと縦のずれ、伸ばす秒数、名前を広げる倍率。帯と線は枚の中に収め、
-- 隣の枚に掛けない
local HARAI_LENGTH = HIKEI_WIDTH
local HARAI_THICKNESS = 34
local HARAI_SEN_LENGTH = HIKEI_WIDTH - 12
local HARAI_SEN_Y = 15
local HARAI_IN = 0.12
local HARAI_POP = 1.12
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

-- 体力の数（RichText）。#182 の PM判断 2026-10-22 朝で見比べた A「墨斬り」にそろえ、今の体力を大きく白で、上限を項目の名前と
-- 同じ大きさ（HEADING_SIZE）の金属の色で弱く書く
local function healthTextOf(health: number, maxHealth: number): string
	return `{math.ceil(health)}<font size="{HEADING_SIZE}" color="#{HudIsho.Color.Kinzoku:ToHex()}"> / {math.ceil(
		maxHealth
	)}</font>`
end

-- 横長のゲージ。縦の中心を centerY にして置き、中身（Fill）の幅を割合で変える。左端と長さは絵の無い並びで作り、
-- 人物の丸い絵を出すかで applyKao が置き直す
local function bar(name: string, centerY: number, height: number, color: Color3): (Frame, Frame)
	local narabi = TairyokuWaku.narabiOf(false)
	local fill = Ui.create("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
	}, { Ui.create("UICorner", { CornerRadius = UDim.new(0, 3) }) })
	local frame = Ui.create("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(narabi.gaugeX, centerY),
		Size = UDim2.fromOffset(narabi.gaugeWidth, height),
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
	-- キーの札（切るボタンの表記か、使用済みの「済」）とその縁
	key: TextLabel,
	keyFuchi: UIStroke,
	-- 「済」の判子を広げる倍率（自分の秘計を使ったとき）
	keyPop: UIScale,
	name: TextLabel,
	-- 名前を広げる倍率（自分の秘計の払い）
	namePop: UIScale,
	-- 枚を斜めに切る線の印（使用済み）
	sen: Frame,
	-- 自分の秘計の払い（墨の帯と金の線）と、動かしている Tween、出し直したら古い処理を捨てる番号
	harai: Frame,
	haraiSen: Frame,
	-- 自分の秘計を使ったときに枚を金に光らせる地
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
	-- 左下の枠と、人物の丸い絵・見出し・ゲージ（絵を出すかで applyKao が置き直す）
	panel: Frame,
	kao: ImageLabel,
	healthLabel: TextLabel,
	ougiLabel: TextLabel,
	healthBar: Frame,
	gaugeBar: Frame,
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
		-- 自分の秘計の払い。枚の右端から左へ伸びる墨の帯（枚の中に収め、先を薄くする）と、その下の縁の金の線。
		-- 文字より下に描く（ZIndex 0）
		local harai = HudIsho.obi({
			Name = "Harai",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(1, 0.5),
			Size = UDim2.fromOffset(0, HARAI_THICKNESS),
			ZIndex = 0,
			Visible = false,
		}, 0, "Left")
		local haraiSen = HudIsho.kirikomi({
			Name = "HaraiSen",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, HARAI_SEN_Y),
			Size = UDim2.fromOffset(0, 2),
			ZIndex = 1,
			Visible = false,
		}, HudIsho.Color.Kin, -3, "Left")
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
				harai,
				haraiSen,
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
			harai = harai,
			haraiSen = haraiSen,
			hikari = hikari,
			tweens = {},
			token = 0,
		})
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
		Position = UDim2.fromOffset(CONTENT_RIGHT, ROW2_Y),
		Size = UDim2.fromOffset(TairyokuWaku.stockWidthOf(Config.Ougi.MaxStock), PIP_SIZE),
		BackgroundTransparency = 1,
	}, pipChildren)

	-- 再出撃の保護の表示。体力の枠の上に置き、枠と一緒にタッチの配置で縮める。体力の枠と同じ意匠（薄い金属の縁）で、
	-- 文の左端を体力の枠の内側の左端（人物の丸い絵の左端。絵が無ければ見出し）にそろえる（左右の余白は HudKankaku.WakuYoko）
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

	-- 人物の丸い絵。顔の画像の範囲を見本の A の切り方で切り出し（TairyokuWaku.kiriOf）、暗い地と薄い金属の縁の丸にする。
	-- 作るときは隠し、出すかと顔は applyKao が決める
	local kaoRect = TairyokuWaku.narabiOf(true).kao :: TairyokuWaku.Rect
	local kiri = TairyokuWaku.kiriOf()
	local kao = Ui.create("ImageLabel", {
		Name = "Kao",
		Position = UDim2.fromOffset(kaoRect.x, kaoRect.y),
		Size = UDim2.fromOffset(kaoRect.width, kaoRect.height),
		BackgroundColor3 = HudIsho.Color.KaoChi,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Image = "",
		ImageRectOffset = Vector2.new(kiri.x, kiri.y),
		ImageRectSize = Vector2.new(kiri.size, kiri.size),
		Visible = false,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		HudIsho.fuchi(KAO_FUCHI, KAO_FUCHI_TRANSPARENCY),
	})
	local healthLabel = label({
		Name = "HealthLabel",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(PANEL_PADDING, ROW1_Y),
		Size = UDim2.fromOffset(HEADING_WIDTH, 24),
		TextSize = HEADING_SIZE,
		TextColor3 = HudIsho.Color.Kinzoku,
		Text = "体力",
	})
	local ougiLabel = label({
		Name = "OugiLabel",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(PANEL_PADDING, ROW2_Y),
		Size = UDim2.fromOffset(HEADING_WIDTH, 24),
		TextSize = HEADING_SIZE,
		TextColor3 = HudIsho.Color.Kinzoku,
		Text = "奥義",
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
		kao,
		healthLabel,
		ougiLabel,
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
		panel = panel :: Frame,
		kao = kao :: ImageLabel,
		healthLabel = healthLabel,
		ougiLabel = ougiLabel,
		healthBar = healthBar,
		gaugeBar = gaugeBar,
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

-- 左下の枠の人物の丸い絵を、操作キャラクター（Player の Attribute の CharacterId）の通常の表情の顔で出すか決め、見出しと
-- ゲージを置き直す（TairyokuWaku）。登録の無いキャラクターと、タッチの配置で丸が小さくなりすぎる倍率では出さない
local function applyKao(gui: Gui)
	local layout = Ui.touchLayout()
	local characterId = player:GetAttribute("CharacterId")
	local image = TairyokuWaku.kaoOf(characterId)
	local mieru = TairyokuWaku.kaoMieruOf(image, if layout.active then layout.scale else 1)
	local narabi = TairyokuWaku.narabiOf(mieru)
	gui.kao.Image = if mieru and image then image else ""
	gui.kao.Visible = mieru
	gui.healthLabel.Position = UDim2.fromOffset(narabi.midashiX, ROW1_Y)
	gui.ougiLabel.Position = UDim2.fromOffset(narabi.midashiX, ROW2_Y)
	gui.healthBar.Position = UDim2.fromOffset(narabi.gaugeX, ROW1_Y)
	gui.healthBar.Size = UDim2.fromOffset(narabi.gaugeWidth, HEALTH_BAR_HEIGHT)
	gui.gaugeBar.Position = UDim2.fromOffset(narabi.gaugeX, ROW2_Y)
	gui.gaugeBar.Size = UDim2.fromOffset(narabi.gaugeWidth, GAUGE_HEIGHT)
	gui.panel:SetAttribute("KaoChara", if type(characterId) == "string" then characterId else "")
	gui.panel:SetAttribute("KaoMieru", mieru)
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

	-- 自分の秘計の払いを止めて隠す
	local function stopHarai(view: HikeiSlot)
		for _, tween in view.tweens do
			tween:Cancel()
		end
		table.clear(view.tweens)
		view.token += 1
		view.harai.Visible = false
		view.haraiSen.Visible = false
		view.hikari.Visible = false
		view.namePop.Scale = 1
	end

	local function haraiTween(view: HikeiSlot, object: Instance, time: number, goals: { [string]: any })
		local tween =
			TweenService:Create(object, TweenInfo.new(time, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), goals)
		table.insert(view.tweens, tween)
		tween:Play()
	end

	-- 自分の秘計を使った枚を金に光らせて HikeiMai.HIKARI_TIME 秒で引き（資料の A の秘計発動）、墨の払いと金の線を HikeiTime 秒
	-- 出して Kieru 秒で消し、名前を少し広げて戻す
	local haraiKaisu = 0
	local function playHarai(view: HikeiSlot)
		stopHarai(view)
		local token = view.token
		local p = Config.DaiEnshutsu
		view.hikari.BackgroundTransparency = HikeiMai.HIKARI_TSUYOSA
		view.hikari.Visible = true
		haraiTween(view, view.hikari, HikeiMai.HIKARI_TIME, { BackgroundTransparency = 1 })
		task.delay(HikeiMai.HIKARI_TIME, function()
			if token == view.token then
				view.hikari.Visible = false
			end
		end)
		view.harai.Size = UDim2.fromOffset(0, HARAI_THICKNESS)
		view.harai.BackgroundTransparency = 0
		view.harai.Visible = true
		view.haraiSen.Size = UDim2.fromOffset(0, 2)
		view.haraiSen.BackgroundTransparency = 0
		view.haraiSen.Visible = true
		haraiTween(view, view.harai, HARAI_IN, { Size = UDim2.fromOffset(HARAI_LENGTH, HARAI_THICKNESS) })
		haraiTween(view, view.haraiSen, HARAI_IN, { Size = UDim2.fromOffset(HARAI_SEN_LENGTH, 2) })
		view.namePop.Scale = HARAI_POP
		haraiTween(view, view.namePop, 0.25, { Scale = 1 })
		task.delay(p.HikeiTime, function()
			if token ~= view.token then
				return
			end
			haraiTween(view, view.harai, p.Kieru, { BackgroundTransparency = 1 })
			haraiTween(view, view.haraiSen, p.Kieru, { BackgroundTransparency = 1 })
		end)
		task.delay(p.HikeiTime + p.Kieru, function()
			if token == view.token then
				view.harai.Visible = false
				view.haraiSen.Visible = false
			end
		end)
		haraiKaisu += 1
		gui.hikeiRow:SetAttribute("HaraiKaisu", haraiKaisu)
	end
	-- 自分の秘計の払いを打ち切る（危機が始まった。DaiEnshutsuKanri）
	DaiEnshutsuKanri.onUchikiri("Hikei", function()
		for _, view in gui.hikeiSlots do
			if view.harai.Visible then
				stopHarai(view)
			end
		end
	end)

	-- 持ち込んだ秘計の枚に、名前と切るボタンのキーの札を出す（並びは HikeiMai）。使用済みの枚は暗くし、キーの札を「済」にする。
	-- 使用済みが新しく増えた枚（自分の秘計を使った）には払いを出す。タッチの配置では、タッチの操作ボタンが枚を出すので隠す
	local lastUsed: { string }? = nil
	local function refreshHikei()
		local mochikomi = Hikei.decodeList(player:GetAttribute(Hikei.MOCHIKOMI_ATTRIBUTE))
		local used = Hikei.decodeList(player:GetAttribute(Hikei.USED_ATTRIBUTE))
		local touch = Ui.touchLayout().active
		local shinki = DaiEnshutsu.shinkiShiyoOf(lastUsed, used)
		lastUsed = used
		gui.hikeiRow.Visible = #mochikomi > 0 and not touch
		for slot, view in gui.hikeiSlots do
			local id = mochikomi[slot]
			local definition = if id then Hikei.get(id) else nil
			view.frame.Visible = definition ~= nil
			if not definition then
				stopHarai(view)
				continue
			end
			local isUsed = table.find(used, definition.id) ~= nil
			local keyText = Ui.label(InputMap.Hikei[slot].labels)
			local haichi = HikeiMai.haichiOf(keyText, definition.displayName)
			-- キーの札は真ん中を要に置く（「済」の判子を真ん中から広げる）
			view.key.AnchorPoint = Vector2.new(0.5, 0.5)
			view.key.Position =
				UDim2.fromOffset(haichi.key.x + haichi.key.width / 2, haichi.key.y + haichi.key.height / 2)
			view.key.Size = UDim2.fromOffset(haichi.key.width, haichi.key.height)
			view.key.Text = HikeiMai.keyTextOf(keyText, isUsed)
			view.name.Position = UDim2.fromOffset(haichi.name.x, haichi.name.y)
			view.name.Size = UDim2.fromOffset(haichi.name.width, haichi.name.height)
			view.name.Text = definition.displayName
			view.frame.BackgroundTransparency = if isUsed then HIKEI_USED_TRANSPARENCY else HIKEI_TRANSPARENCY
			view.fuchi.Transparency = if isUsed then HIKEI_USED_FUCHI_TRANSPARENCY else HIKEI_FUCHI_TRANSPARENCY
			-- キーの札は、使えるときは金、使用済みは弱い金属の色の「済」（赤い印にしない）
			view.key.TextColor3 = if isUsed then HudIsho.NibuKinzoku else HudIsho.Color.Kin
			view.keyFuchi.Color = if isUsed then HudIsho.NibuKinzoku else HudIsho.Color.Kin
			view.name.TextColor3 = if isUsed then Ui.Color.Disabled else Ui.Color.Text
			view.sen.Visible = isUsed
			-- 自分の秘計を使った枚の払い（戦闘の出撃メンバーの間だけ。軽減の間とタッチの配置では出さない）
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
					DaiEnshutsuKanri.hajimeru("Hikei", DaiEnshutsu.jikanOf("Hikei"))
					playHarai(view)
				end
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
			-- 危険の体力（DaiEnshutsu.kikenTairyokuOf）は、ゲージを赤くし、体力の数も薄い赤にする（資料の A の苦戦。上限の
			-- 「/ 上限」は金属の色のまま）
			local kiken = DaiEnshutsu.kikenTairyokuOf(humanoid.Health, humanoid.MaxHealth)
			gui.healthFill.BackgroundColor3 = if kiken then Ui.Color.HealthLow else Ui.Color.Health
			gui.healthText.TextColor3 = if kiken then HudIsho.Color.KikenMoji else Ui.Color.Text
			gui.healthText.Text = healthTextOf(humanoid.Health, humanoid.MaxHealth)
		end
		table.insert(healthConnections, humanoid.HealthChanged:Connect(refresh))
		table.insert(healthConnections, humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(refresh))
		refresh()
	end

	player:GetAttributeChangedSignal("CharacterId"):Connect(function()
		applyKao(gui)
	end)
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
	-- Ui.fitTouchLayout）。左下の枠を縮める倍率で、人物の丸い絵を出すかを決め直す
	local function applyTouchLayout(layout: Ui.TouchLayout)
		applyKao(gui)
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
	-- 大演出の順番（危機の見張り）と、撃破数の表示と撃破の演出（HUD を出しているか、イベントシーンの再生中でないかを渡す）
	DaiEnshutsuKanri.start()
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
