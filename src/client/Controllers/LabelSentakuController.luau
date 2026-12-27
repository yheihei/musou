--!strict
-- 拠点と秘計の地点（落石地点・大火計地域）の名札（ラベル）を、自分の画面にだけ出す（#180）。
-- 全部の名札をいつも出さず、Config.luau の LabelSentaku 節の間隔ごとに、中にいる拠点・注目の拠点・今使える秘計の地点・
-- 近くのものから合計の上限までを、画面の上で重ならないように選んで出す。選び方と名札の文は ReplicatedStorage.Shared.LabelSentaku にある。
-- 選ぶのはクライアントごとなので、ほかの人の名札の出し方は変えない。
--
-- - 拠点の名札は、ReplicatedStorage.Kyoten の拠点ごとの Attribute（DisplayName・Gun・Taikyu・MaxTaikyu・Koritsu・
--   Position・Size・Yaw・Bottom）から作り、拠点の範囲の中心の上に出す。名札は workspace の LabelSentaku の下に置く、
--   自分の画面にだけある見えないパーツに付ける（StreamingEnabled で拠点の板が読み込まれていなくても、遠い拠点の名札を出せる）
-- - 拠点の名札は、サーバーが拠点の板を出している間（ReplicatedStorage.Kyoten の Attribute の Ban）だけ出す
-- - 秘計の地点の名札は、HikeiMejirushiController が出す旗の竿と大火計地域の枠の真ん中に付ける。
--   目印が読み込みから外れて旗や枠が消えたら、名札も一緒に消える
-- - 名札は2行。拠点は名前と、所属の軍・耐久（孤立していれば「孤立」）で、枠の左端の帯を軍の色にする。
--   秘計の地点は役割と、今その秘計を使える地点だけ説明（持ち込んでまだ使っておらず、秘計の対象になる距離の内にいるとき。
--   #182 の PM判断 10/21 06:57）で、左端の帯を旗の布と枠の色にする。説明を出さない名札は1行に縮める。大きさはピクセルで決め、
--   遠くても縮めない。選んだ名札は、体や建物より手前に出す（AlwaysOnTop）
-- - 名札と固定札の枠は、#182 の HUD の共通の意匠（秘計の知らせと同じ墨の地・角の丸み・薄い金属の縁。HudIsho.shirase。
--   HUD 監査の 17、PM判断 10/21 11:50）。軍の色は縁でなく、秘計の知らせと同じく左端の縦の帯で示す。帯は内側の左の余白の幅に
--   収め、文の行の位置と大きさを変えずに文と重ねない
-- - 中にいる拠点は、1つだけを固定札（カメラの向きによらず画面の決まった位置に出す札。#180 の PM判断 10/19）にも、名札と同じ
--   文と帯の色で出す（選び方は LabelSentaku.chooseKotei。範囲を出ても少しの間は残す）。拠点の板を出している間だけ。
--   置き場所は ReplicatedStorage.Shared.TouchLayout が決める。PC では安全な範囲の実際の大きさと右下の秘計の枚の数から
--   縮めずに（pcKoteiFudaOf）、タッチの配置では Ui.touchLayout の placement の koteiFuda に koteiFudaScale で縮めて置き、
--   画面の大きさ・タッチの配置・秘計の持ち込みが変わったら置き直す。通常の固定札を置けない画面（低いスマホの横画面）と
--   スマホの小さい画面（Ui.isSumaho。#119 の PM判断 2026-10-24 15:45）では、TouchLayout が選んだ省スペース版（幅・高さ・
--   内側の余白を詰めた形。2行と文は同じ。#180 の PM判断 10/20）にする
-- - 固定札の中の並べ方は ReplicatedStorage.Shared.KoteiFuda が決め、文の幅は TextService で測る（#182 の PM判断
--   2026-10-22 09:45 で見比べた A「墨斬り」の固定札にそろえた形）。1行目は左に名前、右端に拠点の状態の枠付きの小さい札
--   （孤立は薄い赤の文字と赤の縁、兵糧庫は薄い金の文字と金の縁。拠点の Attribute の Koritsu・NeverIsolated）。
--   通常の固定札の2行目は「耐久」＋ゲージ＋数の1行で、左に軍の名前と「耐久」、右端に今の耐久と上限の数、間に拠点の軍の色で
--   今の耐久の割合（2行目の数と同じ値。LabelSentaku.taikyuWariaiOf）を塗った細いゲージを置く（#182 の PM判断 10/21 20:52 の
--   「固定札は陣営の左帯＋名前＋耐久ゲージ/実数」）。省スペース版の2行目は軍の名前・耐久・数の1行の文で、ゲージは出さない。
--   枠の大きさと置き場所は変えない。中身（名前・状態・2行目の文）か形が変わったときだけ並べ直す
-- - 固定札を出している間は、その拠点のワールドの名札を出さず、名札は固定札と合わせて合計の上限までにする
--   （LabelSentaku.chooseWithKotei）。置き場所の無い画面と、固定札を止めている間（Config.luau の KoteiFuda か、窓口の
--   SetKoteiFuda が書く Player の Attribute の KoteiFuda）は固定札を出さず、中にいる拠点は今までどおりワールドの名札で出す
-- - スマホの小さい画面（Ui.isSumaho。#119 の PM判断 2026-10-24 23:36）では、中にいない拠点（注目の拠点・近くの拠点）と
--   秘計の地点のワールドの名札を出さず、中にいる拠点は固定札1枚だけにする（固定札を出せないときだけ、中にいる拠点の名札を出す。
--   決め方は LabelSentaku.sumahoKohoOf）。秘計の兵糧庫の札（HyorokoService が workspace.Hikei.Hyoroko の米俵に付ける
--   「兵糧庫」の BillboardGui）も、自分の画面でだけ Enabled を切る。どちらも選び直しの間隔ごとに読み直すので、戦闘中に
--   窓口の SetSumaho で切り替えても次の間隔で追う。兵糧庫の札は届いたときにもすぐ合わせる（サーバーは Enabled のまま作るので、
--   間隔を待つと作られた直後に最大 0.1 秒見える）。タブレットと PC は今までと同じ
-- - 出すのは戦闘のフェーズの出撃メンバーだけ（ミニマップと同じ条件。BattleStatus.isVisible）。
--   イベントシーンの再生中と、キャラクターがいない間（倒れて再出撃を待つ間など）は出さない。固定札も猶予なしで消し、
--   選び方の状態ごと片付ける（前の拠点を残さない）
-- - 秘計を持ち込んでいるかは Player の Attribute（HikeiMochikomi・HikeiUsed）から読む
-- - 秘計に使えない地点は今使える地点にしない（LabelSentaku.tsukaeru。説明を添えず、使える地点として優先しない。名札・旗・枠は出す）。
--   誰も入れない大火計地域は障壁のフォルダー（workspace.MichiShoheki）の Attribute の DaikakeiHairenai で（障壁が無ければ無い。#124）、
--   岩が落ちている落石地点（残す岩も）は RakusekiService が workspace.Hikei.Rakuseki に地点 ID の名前で置く岩のモデルで読む（#114）
-- - 窓口の ShowLabelId が Player の Attribute の LabelId を true にしたら、名札と固定札に拠点 ID と地点 ID を添える（開発確認用）
-- - テストプレイでの確認用に、選んだ名札（「種類/ID:理由」をカンマでつないだ文字列。LabelSentaku.describe）を
--   LocalPlayer の Attribute の LabelSentaku に、注目の拠点（「Kyoten/拠点 ID」。無ければ空）を LabelSentakuFocus に、
--   固定札に出している拠点 ID（出していなければ空）を LabelSentakuKotei に、固定札の置き場所（TouchLayout の候補の名前。
--   置けない画面なら None、固定札を止めていれば Off）を LabelSentakuKoteiBasho に、この画面の固定札が省スペース版かを
--   LabelSentakuKoteiCompact に書く。
--   サーバーへは複製しないので、Studio の execute_luau の Client で読む

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local BattleStatus = require(ReplicatedStorage.Shared.BattleStatus)
local Colors = require(ReplicatedStorage.Shared.Colors)
local Config = require(ReplicatedStorage.Shared.Config)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local HikeiNoticeFuda = require(ReplicatedStorage.Shared.HikeiNoticeFuda)
local KaiwaWaku = require(ReplicatedStorage.Shared.KaiwaWaku)
local KoteiFuda = require(ReplicatedStorage.Shared.KoteiFuda)
local LabelSentaku = require(ReplicatedStorage.Shared.LabelSentaku)
local MichiShoheki = require(ReplicatedStorage.Shared.MichiShoheki)
local TouchLayout = require(ReplicatedStorage.Shared.TouchLayout)
local HudIsho = require(script.Parent.Parent.HudIsho)
local PartyClient = require(script.Parent.Parent.PartyClient)
local Ui = require(script.Parent.Parent.Ui)
local MisebaMa = require(script.Parent.Parent.MisebaMa)
local EventSceneController = require(script.Parent.EventSceneController)
local HikeiMejirushiController = require(script.Parent.HikeiMejirushiController)

local LabelSentakuController = {}

local player = Players.LocalPlayer

-- 拠点の Attribute を置くフォルダ（KyotenService.FOLDER）と、拠点の板を出しているかの Attribute（KyotenService.BAN_ATTRIBUTE）
local KYOTEN_FOLDER = "Kyoten"
local BAN_ATTRIBUTE = "Ban"
-- 拠点の名札を出す、拠点の目印の下の面からの高さ（スタッド）
local KYOTEN_LABEL_HEIGHT = 12
-- 秘計の兵糧庫の札。HyorokoService が workspace の Hikei（HikeiService.folderOf）の下の Hyoroko に、拠点 ID の名前の Model で
-- 米俵を置き、その子に置く BillboardGui の名前
local HIKEI_FOLDER = "Hikei"
local HYOROKO_FOLDER = "Hyoroko"
local HYOROKO_FUDA = "Label"

-- 名札の大きさ（ピクセル）。2行の名札（拠点と、説明を出す秘計の地点）と、1行の名札（説明を出さない秘計の地点）
local WIDE_WIDTH = 160
local SHORT_WIDTH = 128
local TWO_LINE_HEIGHT = 44
local ONE_LINE_HEIGHT = 26
-- 名札の内側の余白と、1行目と2行目の高さ（ピクセル）
local PADDING = 3
local TITLE_HEIGHT = 20
local DETAIL_HEIGHT = 18
-- 中にいる拠点の固定札の大きさ・内側の余白・行の高さと中の並べ方は ReplicatedStorage.Shared.KoteiFuda にある（通常の形
-- 200x50 と省スペース版 132x38。大きさを変えたら TouchLayout の KOTEI_FUDA_WIDTH などと一緒に直す）。
-- 耐久のゲージの地は弱い金属の色を薄く、塗りは拠点の軍の色（左端の帯と同じ）
local KOTEI_GAUGE_TRANSPARENCY = 0.55
-- 固定札の1行目の右端の状態の札の角の丸み（ピクセル）と、札の文字と縁の色。孤立は見本の薄い赤の文字（#ff9c8c）と赤の縁
-- （#e0412e）、兵糧庫は薄い金の文字（#ffe6a8）と金の縁（#ffc850）
local KOTEI_FUDA_CORNER = 2
local JOTAI_IRO: { [KoteiFuda.JotaiKind]: { moji: Color3, fuchi: Color3 } } = {
	Koritsu = { moji = HudIsho.Color.KoritsuMoji, fuchi = Color3.fromRGB(224, 65, 46) },
	Hyoroko = { moji = HudIsho.Color.UsuKin, fuchi = HudIsho.Color.Kin },
	-- 閉じた拠点（配置の tojiru）は、灰の文字と灰の縁
	Tojita = { moji = Color3.fromRGB(215, 215, 215), fuchi = Color3.fromRGB(140, 140, 140) },
}
-- 名札と固定札の枠の左端の、軍の色（秘計の地点は旗の布と枠の色）の帯の幅（ピクセル）。文の行に重ねないよう、内側の左の余白
-- （名札は PADDING、固定札は KoteiFuda の通常の形と省スペース版の paddingX の小さいほう）を超えない。
-- 固定札は形を変えても同じ幅にする
local STRIPE_WIDTH = 3
local KOTEI_STRIPE_WIDTH = 4
-- 固定札の文の幅を測る範囲（1行に書いた幅を測るので、十分に広くする）と、測った幅に足す余裕（タッチの配置の UIScale で
-- 縮めて描いたときの丸めで、欄からはみ出したり名前の末尾を省いたりしないように）
local MEASURE_BOUNDS = Vector2.new(4096, 4096)
local MEASURE_YOYUU = 2
-- 2行目の文字の色
local DETAIL_COLOR = Color3.fromRGB(225, 225, 225)

type Label = {
	-- 名札を見分ける名前（LabelSentaku.keyOf）
	key: string,
	billboard: BillboardGui,
	title: TextLabel,
	detail: TextLabel,
	-- 枠の左端の、軍の色（秘計の地点は旗の布と枠の色）の帯
	stripe: Frame,
}

-- 拠点の名札と、それを付ける見えないパーツ
type KyotenLabel = {
	anchor: Part,
	label: Label,
}

-- 中にいる拠点の固定札
type Kotei = {
	screen: ScreenGui,
	panel: Frame,
	-- タッチの配置で縮める倍率
	scaler: UIScale,
	-- 1行目の名前と、右端の状態の札（孤立・兵糧庫。出すときだけ見せる）
	title: TextLabel,
	fuda: { [KoteiFuda.JotaiKind]: TextLabel },
	-- 2行目。通常の形は軍の名前と「耐久」、省スペース版は数まで入れた1行（RichText）
	detail: TextLabel,
	-- 2行目の右端の今の耐久と上限の数（RichText。通常の形だけ）
	suuji: TextLabel,
	-- 枠の左端の、拠点の軍の色の帯
	stripe: Frame,
	-- 2行目の耐久のゲージと、その塗り（省スペース版と、入らないときは隠す）
	gauge: Frame,
	gaugeFill: Frame,
	-- 省スペース版の形にしているか
	compact: boolean,
	-- 今の並べ方を決めた形と中身（kumiKeyOf。変わったときだけ並べ直す）
	kumiKey: string,
}

-- 固定札に出す、拠点の名札の1行目と2行目の部分と帯の色と、耐久のゲージの長さの割合。input は固定札に並べる中身
type KyotenText = {
	title: string,
	parts: LabelSentaku.KyotenDetailParts,
	gun: Gun.Gun,
	input: KoteiFuda.Input,
	color: Color3,
	ratio: number,
}

-- 拠点の Configuration から引く拠点の名札と、秘計の地点の目印のパーツから引く名札
local kyotenLabels: { [Instance]: KyotenLabel } = {}
local chitenLabels: { [BasePart]: Label } = {}
local anchorFolder: Folder
-- このクライアントの選び方の状態
local state = LabelSentaku.newState()
-- 中にいる拠点の固定札と、このクライアントの固定札の選び方の状態
local kotei: Kotei
local koteiState = LabelSentaku.newKoteiState()
-- 注目の拠点の ID（LabelSentaku.chumokuKyotenOf。ミニマップの文字を絞る画面で読む）
local chumokuKyoten: { string } = {}
-- 今の画面での固定札の置き場所の候補の名前。置ける場所が無い画面では nil（固定札を出さない）
local koteiBasho: TouchLayout.KoteiFudaBasho? = nil

-- 名札の文の1行。枠に収まるよう、maxTextSize から読める下限（Config.luau の SmallScreen 節の MinTextSize）まで縮める。
-- 文字の大きさの上限と下限（UITextSizeConstraint）も返す。固定札の文の行は koteiText（大きさは KoteiFuda が決める）
local function textRow(
	name: string,
	position: UDim2,
	size: UDim2,
	maxTextSize: number,
	color: Color3?
): (TextLabel, UITextSizeConstraint)
	local row = Ui.text({
		Name = name,
		Position = position,
		Size = size,
		Font = Ui.Font.Bold,
		TextColor3 = color or Ui.Color.Text,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local constraint: UITextSizeConstraint = Ui.create("UITextSizeConstraint", {
		MaxTextSize = maxTextSize,
		MinTextSize = Config.SmallScreen.MinTextSize,
		Parent = row,
	})
	return row, constraint
end

-- 固定札の2行目（RichText）。#182 の PM判断 2026-10-22 朝で見比べた A「墨斬り」の固定札にそろえ、軍の名前を軍の文字の色、
-- 「耐久」と上限を金属の色（項目の名前と上限は弱く）、今の耐久を白（値は強く）で書く。孤立は2行目に書かず、1行目の右端の
-- 状態の札にする（KoteiFuda）。文は名札の2行目と同じ部分（LabelSentaku.kyotenDetailParts）
local function moji(color: Color3, text: string): string
	return `<font color="#{color:ToHex()}">{text}</font>`
end

-- 2行目の軍の名前（軍の文字の色）
local function koteiGunOf(parts: LabelSentaku.KyotenDetailParts, gun: Gun.Gun): string
	local gunColor = if gun == "Mikatagun" then HudIsho.Color.MikataMoji else HudIsho.Color.TekiMoji
	return moji(gunColor, parts.gun)
end

-- 2行目の軍の名前と「耐久」
local function koteiMidashiOf(parts: LabelSentaku.KyotenDetailParts, gun: Gun.Gun): string
	return KoteiFuda.midashiOf(koteiGunOf(parts, gun), moji(HudIsho.Color.Kinzoku, parts.taikyuMidashi))
end

-- 2行目の今の耐久と上限の数
local function koteiSuujiOf(parts: LabelSentaku.KyotenDetailParts): string
	return `{moji(Ui.Color.Text, parts.taikyu)}{moji(HudIsho.Color.Kinzoku, "/" .. parts.maxTaikyu)}`
end

-- 固定札の文の幅（Ui.Font.Bold で1行に書いた幅に MEASURE_YOYUU を足す）。KoteiFuda の並べ方に渡す
local function measure(text: string, size: number): number
	return TextService:GetTextSize(text, size, Ui.Font.Bold, MEASURE_BOUNDS).X + MEASURE_YOYUU
end

-- 枠の左端の、軍の色の帯。色は文を書くとき（setContent・showKotei）に塗る
local function newStripe(width: number): Frame
	return Ui.create("Frame", {
		Name = "Stripe",
		Size = UDim2.new(0, width, 1, 0),
		BorderSizePixel = 0,
	})
end

-- 名札を作り、parent の中心から height だけ上に出す。作ったときは出さない（選んだら出す）
local function newLabel(key: string, parent: BasePart, height: number): Label
	local title = textRow(
		"Title",
		UDim2.fromOffset(PADDING, PADDING),
		UDim2.new(1, -PADDING * 2, 0, TITLE_HEIGHT),
		Ui.TextSize.Body
	)
	local detail = textRow(
		"Detail",
		UDim2.fromOffset(PADDING, PADDING + TITLE_HEIGHT),
		UDim2.new(1, -PADDING * 2, 0, DETAIL_HEIGHT),
		Ui.TextSize.Small,
		DETAIL_COLOR
	)
	local stripe = newStripe(STRIPE_WIDTH)
	-- 枠は HUD の共通の意匠（墨の地・角の丸み・薄い金属の縁。HudIsho.shirase）。軍の色は左端の帯で示す
	local panel = HudIsho.shirase({ Name = "Panel", Size = UDim2.fromScale(1, 1) }, { stripe, title, detail })
	local billboard: BillboardGui = Ui.create("BillboardGui", {
		Name = "Label",
		Size = UDim2.fromOffset(WIDE_WIDTH, TWO_LINE_HEIGHT),
		StudsOffsetWorldSpace = Vector3.new(0, height, 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
		Enabled = false,
	}, { panel })
	billboard.Parent = parent
	return { key = key, billboard = billboard, title = title, detail = detail, stripe = stripe }
end

-- 固定札の文の1行。大きさと位置と文字の大きさは並べ方（applyKumi）で決める（文の幅に MEASURE_YOYUU を足した欄に置く）
local function koteiText(name: string, alignment: Enum.TextXAlignment, color: Color3?): TextLabel
	return Ui.text({
		Name = name,
		Font = Ui.Font.Bold,
		TextSize = KoteiFuda.MOJI,
		TextColor3 = color or Ui.Color.Text,
		TextXAlignment = alignment,
	})
end

-- 固定札の1行目の右端の状態の札（孤立・兵糧庫）。地は透かし、文字と縁（外側に KoteiFuda.FUCHI）を JOTAI_IRO で塗った
-- 枠付きの小さい札。出すかと位置は並べ方（applyKumi）で決める
local function newJotaiFuda(kind: KoteiFuda.JotaiKind): TextLabel
	local iro = JOTAI_IRO[kind]
	local label = koteiText(kind, Enum.TextXAlignment.Center, iro.moji)
	label.Visible = false
	Ui.create("UICorner", { CornerRadius = UDim.new(0, KOTEI_FUDA_CORNER), Parent = label })
	Ui.create("UIStroke", {
		Name = "Fuchi",
		Color = iro.fuchi,
		Thickness = KoteiFuda.FUCHI,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = label,
	})
	return label
end

-- 中にいる拠点の固定札を作る。名札と同じ枠で、作ったときは出さない（中にいる拠点を選んだら出す）。
-- 形は通常の固定札で作り、省スペース版にするときは setKoteiForm で変える。中の並べ方は拠点の文を書くとき（showKotei）に決める
local function newKotei(): Kotei
	-- 名前は、読める下限の大きさでも欄に入らなければ末尾を省く（拠点 ID を添える確認用の長い名前など）
	local title = koteiText("Title", Enum.TextXAlignment.Left)
	title.TextTruncate = Enum.TextTruncate.AtEnd
	local fuda = {
		Tojita = newJotaiFuda("Tojita"),
		Koritsu = newJotaiFuda("Koritsu"),
		Hyoroko = newJotaiFuda("Hyoroko"),
	}
	-- 2行目は強弱を付けて書き分ける（koteiMidashiOf・koteiSuujiOf）
	local detail = koteiText("Detail", Enum.TextXAlignment.Left, DETAIL_COLOR)
	detail.RichText = true
	local suuji = koteiText("Suuji", Enum.TextXAlignment.Right)
	suuji.RichText = true
	local stripe = newStripe(KOTEI_STRIPE_WIDTH)
	local scaler: UIScale = Ui.create("UIScale", { Name = "TouchScale" })
	-- 耐久のゲージ。塗りの色と長さは拠点の文を書くとき（showKotei）に決める
	local gaugeFill: Frame = Ui.create("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(1, 1),
		BorderSizePixel = 0,
	})
	local gauge: Frame = Ui.create("Frame", {
		Name = "Gauge",
		BackgroundColor3 = HudIsho.NibuKinzoku,
		BackgroundTransparency = KOTEI_GAUGE_TRANSPARENCY,
		BorderSizePixel = 0,
	}, { gaugeFill })
	-- 枠は名札と同じ HUD の共通の意匠（HudIsho.shirase）と左端の帯
	local panel = HudIsho.shirase({
		Name = "Panel",
		Size = UDim2.fromOffset(KoteiFuda.TSUJO.width, KoteiFuda.TSUJO.height),
	}, { stripe, scaler, title, fuda.Tojita, fuda.Koritsu, fuda.Hyoroko, detail, gauge, suuji })
	local screen = Ui.screenGui("KoteiFuda", Ui.Layer.KoteiFuda, { panel })
	screen.Enabled = false
	return {
		screen = screen,
		panel = panel,
		scaler = scaler,
		title = title,
		fuda = fuda,
		detail = detail,
		suuji = suuji,
		stripe = stripe,
		gauge = gauge,
		gaugeFill = gaugeFill,
		compact = false,
		kumiKey = "",
	}
end

-- 固定札の形を、通常の固定札か省スペース版にする（変わるときだけ書く）。枠の大きさだけ先に変え、中の並べ方は次に拠点の文を
-- 書くとき（showKotei）にこの形で決め直す。枠と帯（幅も）はそのまま
local function setKoteiForm(compact: boolean)
	if kotei.compact == compact then
		return
	end
	kotei.compact = compact
	local katachi = if compact then KoteiFuda.COMPACT else KoteiFuda.TSUJO
	kotei.panel.Size = UDim2.fromOffset(katachi.width, katachi.height)
	kotei.kumiKey = ""
end

-- 部品を並べ方の範囲（枠の左上からのピクセル）に置く（変わるときだけ書く）
local function place(object: GuiObject, rect: KoteiFuda.Rect)
	local position = UDim2.fromOffset(rect.x, rect.y)
	if object.Position ~= position then
		object.Position = position
	end
	local size = UDim2.fromOffset(rect.width, rect.height)
	if object.Size ~= size then
		object.Size = size
	end
end

-- 固定札の中を、KoteiFuda が決めた並べ方にする。出さない状態の札とゲージと数の欄は隠す
local function applyKumi(kumi: KoteiFuda.Kumi)
	kotei.panel.Size = UDim2.fromOffset(kumi.width, kumi.height)
	place(kotei.title, kumi.title)
	kotei.title.TextSize = kumi.titleSize
	local shown: { [string]: boolean } = {}
	for _, item in kumi.fuda do
		local label = kotei.fuda[item.kind]
		place(label, item.rect)
		label.Text = item.moji
		label.Visible = true
		shown[item.kind] = true
	end
	for kind, label in kotei.fuda do
		label.Visible = shown[kind] == true
	end
	place(kotei.detail, kumi.detail)
	kotei.detail.TextSize = kumi.detailSize
	local gauge = kumi.gauge
	kotei.gauge.Visible = gauge ~= nil
	if gauge then
		place(kotei.gauge, gauge)
	end
	local suuji = kumi.suuji
	kotei.suuji.Visible = suuji ~= nil
	if suuji then
		place(kotei.suuji, suuji)
		kotei.suuji.TextSize = kumi.detailSize
	end
end

-- 並べ方を決めた形と中身を見分ける文（同じなら並べ直さない）
local function kumiKeyOf(input: KoteiFuda.Input, compact: boolean): string
	local kinds = {}
	for _, jotai in input.jotai do
		table.insert(kinds, jotai.kind)
	end
	return table.concat({
		if compact then "Compact" else "Tsujo",
		input.title,
		table.concat(kinds, ","),
		input.midashi,
		input.suuji,
		input.suujiHaba,
	}, "\n")
end

-- 名札の文と大きさを変える（変わったときだけ書く）。detail が nil なら1行目だけにする
local function setContent(label: Label, title: string, detail: string?, width: number, height: number, color: Color3)
	if label.title.Text ~= title then
		label.title.Text = title
	end
	local text = detail or ""
	if label.detail.Text ~= text then
		label.detail.Text = text
	end
	label.detail.Visible = detail ~= nil
	local size = UDim2.fromOffset(width, height)
	if label.billboard.Size ~= size then
		label.billboard.Size = size
	end
	if label.stripe.BackgroundColor3 ~= color then
		label.stripe.BackgroundColor3 = color
	end
end

local function setEnabled(label: Label, enabled: boolean)
	if label.billboard.Enabled ~= enabled then
		label.billboard.Enabled = enabled
	end
end

local function hideAll()
	for _, entry in kyotenLabels do
		setEnabled(entry.label, false)
	end
	for _, label in chitenLabels do
		setEnabled(label, false)
	end
end

-- 固定札に拠点の2行と状態の札と帯の色を出す（変わったときだけ書く）。text が nil なら隠す
local function showKotei(text: KyotenText?)
	if text then
		local key = kumiKeyOf(text.input, kotei.compact)
		if kotei.kumiKey ~= key then
			kotei.kumiKey = key
			applyKumi(KoteiFuda.kumiOf(text.input, kotei.compact, measure))
		end
		if kotei.title.Text ~= text.title then
			kotei.title.Text = text.title
		end
		local midashi = koteiMidashiOf(text.parts, text.gun)
		local suuji = koteiSuujiOf(text.parts)
		-- 省スペース版は2行目の文に数も入れる（KoteiFuda.compactDetailOf と同じ並び）
		local detail = if kotei.compact
			then KoteiFuda.compactBunOf(midashi, suuji, koteiGunOf(text.parts, text.gun))
			else midashi
		if kotei.detail.Text ~= detail then
			kotei.detail.Text = detail
		end
		if kotei.suuji.Text ~= suuji then
			kotei.suuji.Text = suuji
		end
		if kotei.stripe.BackgroundColor3 ~= text.color then
			kotei.stripe.BackgroundColor3 = text.color
		end
		if kotei.gaugeFill.BackgroundColor3 ~= text.color then
			kotei.gaugeFill.BackgroundColor3 = text.color
		end
		local fill = UDim2.fromScale(text.ratio, 1)
		if kotei.gaugeFill.Size ~= fill then
			kotei.gaugeFill.Size = fill
		end
	end
	local enabled = text ~= nil
	if kotei.screen.Enabled ~= enabled then
		kotei.screen.Enabled = enabled
	end
end

-- 画面の上部の会話の枠（Ui.kaiwaWaku）を出している間に、範囲（実際のピクセル）の固定札を枠の下へ寄せる高さ。枠に掛からない
-- 置き場所なら 0（#125 の PM判断 2026-11-10 18:03。会話と固定札を重ねない）。寄せた高さを Attribute の KoteiKaiwaOshi に書く
local function kaiwaOshiOf(x: number, y: number, width: number, height: number): number
	local oshi = KaiwaWaku.oshiOf(Ui.kaiwaWaku(), { x = x, y = y, width = width, height = height })
	if player:GetAttribute("KoteiKaiwaOshi") ~= oshi then
		player:SetAttribute("KoteiKaiwaOshi", oshi)
	end
	return oshi
end

-- 固定札の置き場所を決め直す。タッチの配置では TouchLayout が決めた位置（設計の大きさに戦闘の画面の倍率を掛ける）と倍率
-- （読める下限で止めた倍率）にし、そうでなければ安全な範囲の実際の大きさと右下の秘計の枚の数で TouchLayout.pcKoteiFudaOf が
-- 決めた位置に縮めずに置く。TouchLayout が省スペース版を選んだ画面と、窓口の SetKoteiFuda の compact の間は、
-- 固定札をその形にする（compact では置き場所を変えない）。置ける場所が無い画面では koteiBasho を nil にする（固定札を出さない）。
-- スマホの小さい画面（Ui.isSumaho）では、出さない詳細の2段を避けず、省スペース版だけを置く（#119 の PM判断 2026-10-24 13:41・
-- 15:45。タッチの配置は TouchLayout.compute が決める）
local function placeKotei()
	local forced = LabelSentaku.koteiCompactForced(player:GetAttribute(LabelSentaku.KOTEI_ATTRIBUTE))
	local layout = Ui.touchLayout()
	local placement = layout.placement
	if layout.active and placement then
		local rect = placement.koteiFuda
		koteiBasho = if rect then placement.koteiFudaBasho else nil
		if rect then
			setKoteiForm(placement.koteiFudaCompact or forced)
			local x, y = rect.x * placement.scale, rect.y * placement.scale
			-- 秘計の知らせと同居させる比較用の配置（HikeiNoticeFuda。既定は off）で固定札を動かしている間は、その左上に置く
			-- （HikeiNoticeController が書く。大きさ・形・倍率は変えない。無ければ今までどおり）
			local ido = player:GetAttribute(HikeiNoticeFuda.IDO_ATTRIBUTE)
			if typeof(ido) == "Vector2" then
				x, y = ido.X, ido.Y
			end
			local oshi = kaiwaOshiOf(x, y, rect.width * placement.scale, rect.height * placement.scale)
			kotei.panel.Position = UDim2.fromOffset(x, y + oshi)
			kotei.scaler.Scale = placement.koteiFudaScale
		end
		return
	end
	-- 右下の HUD は、持ち込んだ秘計の数だけ枚を出す（HUDController）
	local size = Ui.realSafeAreaSize()
	local hikeiCount = #Hikei.decodeList(player:GetAttribute(Hikei.MOCHIKOMI_ATTRIBUTE))
	local rect, basho, compact = TouchLayout.pcKoteiFudaOf(size.X, size.Y, hikeiCount, nil, Ui.isSumaho())
	koteiBasho = if rect then basho else nil
	if rect then
		setKoteiForm(compact or forced)
		kotei.panel.Position = UDim2.fromOffset(rect.x, rect.y + kaiwaOshiOf(rect.x, rect.y, rect.width, rect.height))
		kotei.scaler.Scale = 1
	end
end

-- 確認用に、選んだ名札と注目の拠点を LocalPlayer の Attribute に書く（変わったときだけ）
local function writeResult(selected: string, focus: string)
	if player:GetAttribute(LabelSentaku.RESULT_ATTRIBUTE) ~= selected then
		player:SetAttribute(LabelSentaku.RESULT_ATTRIBUTE, selected)
	end
	if player:GetAttribute(LabelSentaku.FOCUS_ATTRIBUTE) ~= focus then
		player:SetAttribute(LabelSentaku.FOCUS_ATTRIBUTE, focus)
	end
end

-- 確認用に、固定札に出している拠点 ID（出していなければ空）と、固定札の置き場所（置ける場所が無ければ None、
-- 固定札を止めていれば Off）と、この画面の固定札が省スペース版か（置ける場所が無ければ false）を
-- LocalPlayer の Attribute に書く（変わったときだけ）
local function writeKotei(id: string, enabled: boolean)
	local basho = if not enabled then LabelSentaku.KOTEI_BASHO_OFF else koteiBasho or LabelSentaku.KOTEI_BASHO_NONE
	local compact = koteiBasho ~= nil and kotei.compact
	if player:GetAttribute(LabelSentaku.KOTEI_RESULT_ATTRIBUTE) ~= id then
		player:SetAttribute(LabelSentaku.KOTEI_RESULT_ATTRIBUTE, id)
	end
	if player:GetAttribute(LabelSentaku.KOTEI_BASHO_ATTRIBUTE) ~= basho then
		player:SetAttribute(LabelSentaku.KOTEI_BASHO_ATTRIBUTE, basho)
	end
	if player:GetAttribute(LabelSentaku.KOTEI_COMPACT_ATTRIBUTE) ~= compact then
		player:SetAttribute(LabelSentaku.KOTEI_COMPACT_ATTRIBUTE, compact)
	end
end

-- 拠点の名札と、それを付ける見えないパーツ（自分の画面にだけある）を作る
local function newKyotenLabel(config: Instance): KyotenLabel
	local anchor: Part = Ui.create("Part", {
		Name = config.Name,
		Anchored = true,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
		CastShadow = false,
		Transparency = 1,
		Size = Vector3.one,
	})
	anchor.Parent = anchorFolder
	local entry: KyotenLabel = {
		anchor = anchor,
		label = newLabel(LabelSentaku.keyOf("Kyoten", config.Name), anchor, KYOTEN_LABEL_HEIGHT),
	}
	kyotenLabels[config] = entry
	return entry
end

-- 拠点の Configuration に合わせて、拠点の名札を作り、範囲の中心へ置く。消えた拠点の名札は片付ける
local function syncKyoten(folder: Instance?)
	local seen: { [Instance]: boolean } = {}
	for _, config in if folder then folder:GetChildren() else {} do
		local position = config:GetAttribute("Position")
		local bottom = config:GetAttribute("Bottom")
		if typeof(position) ~= "Vector2" or type(bottom) ~= "number" then
			continue
		end
		seen[config] = true
		local entry = kyotenLabels[config] or newKyotenLabel(config)
		local cframe = CFrame.new(position.X, bottom, position.Y)
		if entry.anchor.CFrame ~= cframe then
			entry.anchor.CFrame = cframe
		end
	end
	for config, entry in kyotenLabels do
		if not seen[config] then
			kyotenLabels[config] = nil
			entry.anchor:Destroy()
		end
	end
end

-- 出している秘計の地点の目印に合わせて名札を付ける。旗や枠を作り直したら付け直し、消えた目印の名札は片付ける
local function syncChiten(list: { HikeiMejirushiController.Chiten })
	local seen: { [BasePart]: boolean } = {}
	for _, item in list do
		seen[item.marker] = true
		local label = chitenLabels[item.marker]
		if not label or label.billboard.Parent ~= item.anchor then
			if label then
				label.billboard:Destroy()
			end
			chitenLabels[item.marker] = newLabel(LabelSentaku.keyOf(item.kind, item.id), item.anchor, item.height)
		end
	end
	for marker, label in chitenLabels do
		if not seen[marker] then
			chitenLabels[marker] = nil
			label.billboard:Destroy()
		end
	end
end

-- 名札を出す画面か（戦闘のフェーズの出撃メンバーで、イベントシーンの再生中でない）
local function isVisible(): boolean
	local partyState = PartyClient.get()
	local me = PartyClient.me()
	return BattleStatus.isVisible(
		if partyState then partyState.phase else nil,
		me == nil or me.waiting,
		EventSceneController.isPlaying() or MisebaMa.isChu()
	)
end

-- 自分のキャラクターの HumanoidRootPart。倒れているかいなければ nil
local function rootOf(): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if humanoid and humanoid.Health > 0 and root then
		return root
	end
	return nil
end

-- 秘計の兵糧庫の札を、スマホの小さい画面では出さず、そうでなければ出す（LabelSentaku.sumahoDasu）。札はサーバーが作り、
-- 作った後は Enabled を変えないので、自分の画面でだけ書き換える（ほかの人の画面と米俵は変えない）
local function syncHyorokoFuda(sumaho: boolean)
	local root = workspace:FindFirstChild(HIKEI_FOLDER)
	local folder = root and root:FindFirstChild(HYOROKO_FOLDER)
	if not folder then
		return
	end
	local dasu = LabelSentaku.sumahoDasu("Hyoroko", false, false, sumaho)
	for _, model in folder:GetChildren() do
		local fuda = model:FindFirstChild(HYOROKO_FUDA)
		if fuda and fuda:IsA("BillboardGui") and fuda.Enabled ~= dasu then
			fuda.Enabled = dasu
		end
	end
end

-- 兵糧庫の札が届いたら、次の選び直しの間隔を待たずに自分の画面に合わせる。workspace.Hikei とその下の Hyoroko は、
-- まだ無ければできたときから見る（戦闘の最初の兵糧庫は workspace.Hikei ごと札まで一度に届くので、見始めたときにも合わせる）
local function watchHyorokoFuda()
	local function watchFolder(folder: Instance)
		folder.DescendantAdded:Connect(function(descendant)
			if descendant.Name == HYOROKO_FUDA and descendant:IsA("BillboardGui") then
				syncHyorokoFuda(Ui.isSumaho())
			end
		end)
		syncHyorokoFuda(Ui.isSumaho())
	end
	local function watchRoot(root: Instance)
		local folder = root:FindFirstChild(HYOROKO_FOLDER)
		if folder then
			watchFolder(folder)
		end
		root.ChildAdded:Connect(function(child)
			if child.Name == HYOROKO_FOLDER then
				watchFolder(child)
			end
		end)
	end
	local root = workspace:FindFirstChild(HIKEI_FOLDER)
	if root then
		watchRoot(root)
	end
	workspace.ChildAdded:Connect(function(child)
		if child.Name == HIKEI_FOLDER then
			watchRoot(child)
		end
	end)
end

-- 秘計の落石の岩。RakusekiService が workspace の Hikei（HikeiService.folderOf）の下の Rakuseki に、岩を落とした落石地点の
-- ID の名前の Model で置き、岩が消えたら消す
local RAKUSEKI_FOLDER = "Rakuseki"

-- 岩が落ちている落石地点の ID の集合（試合の終わりまで残す岩も）。岩が無ければ空
local function iwaOf(): { [string]: boolean }
	local result: { [string]: boolean } = {}
	local root = workspace:FindFirstChild(HIKEI_FOLDER)
	local folder = root and root:FindFirstChild(RAKUSEKI_FOLDER)
	if folder then
		for _, model in folder:GetChildren() do
			result[model.Name] = true
		end
	end
	return result
end

local function update()
	local camera = workspace.CurrentCamera
	local root = rootOf()
	local koteiEnabled = LabelSentaku.koteiEnabled(player:GetAttribute(LabelSentaku.KOTEI_ATTRIBUTE))
	local sumaho = Ui.isSumaho()
	syncHyorokoFuda(sumaho)
	if not camera or not root or not isVisible() then
		-- 倒れた間と戦闘の画面の外では、固定札も猶予なしで消し、前の拠点を残さない
		hideAll()
		showKotei(nil)
		state = LabelSentaku.newState()
		koteiState = LabelSentaku.newKoteiState()
		chumokuKyoten = {}
		writeResult("", "")
		writeKotei("", koteiEnabled)
		return
	end
	local folder = ReplicatedStorage:FindFirstChild(KYOTEN_FOLDER)
	local chitenList = HikeiMejirushiController.list()
	syncKyoten(folder)
	syncChiten(chitenList)

	local now = os.clock()
	local showId = player:GetAttribute(LabelSentaku.ID_ATTRIBUTE) == true
	local mochikomi = Hikei.decodeList(player:GetAttribute(Hikei.MOCHIKOMI_ATTRIBUTE))
	local used = Hikei.decodeList(player:GetAttribute(Hikei.USED_ATTRIBUTE))
	-- 道の障壁の通れる範囲と重ならない（誰も入れない）大火計地域。障壁のフォルダーが無ければ空
	local shoheki = workspace:FindFirstChild(MichiShoheki.FOLDER)
	local hairenai =
		MichiShoheki.decodeHairenai(if shoheki then shoheki:GetAttribute(MichiShoheki.HAIRENAI_ATTRIBUTE) else nil)
	-- 岩が落ちている落石地点（重ねて落とせない）
	local iwa = iwaOf()
	local cameraFrame = camera.CFrame
	local eye = cameraFrame.Position
	local look = cameraFrame.LookVector
	local here = root.Position

	local candidates: { LabelSentaku.Candidate } = {}
	-- 名札を候補にする。position は名札の中心のワールドの位置、inside は中にいる拠点か、usable は今使える秘計の地点か
	local function addCandidate(
		label: Label,
		kind: LabelSentaku.Kind,
		position: Vector3,
		distance: number,
		inside: boolean,
		usable: boolean,
		width: number,
		height: number
	)
		local point = camera:WorldToViewportPoint(position)
		table.insert(candidates, {
			key = label.key,
			kind = kind,
			distance = distance,
			inside = inside,
			usable = usable,
			angle = LabelSentaku.yawAngle(eye.X, eye.Z, look.X, look.Z, position.X, position.Z),
			front = point.Z > 0,
			x = point.X,
			y = point.Y,
			width = width,
			height = height,
		})
	end

	-- 固定札の候補（拠点の板を出している間の拠点）と、固定札に出す拠点の2行と帯の色
	local koteiKoho: { LabelSentaku.KoteiKoho } = {}
	local kyotenTexts: { [string]: KyotenText } = {}
	if folder and folder:GetAttribute(BAN_ATTRIBUTE) == true then
		for config, entry in kyotenLabels do
			local gun = config:GetAttribute("Gun")
			local taikyu = config:GetAttribute("Taikyu")
			local maxTaikyu = config:GetAttribute("MaxTaikyu")
			local position = config:GetAttribute("Position")
			if
				not Gun.isGun(gun)
				or type(taikyu) ~= "number"
				or type(maxTaikyu) ~= "number"
				or typeof(position) ~= "Vector2"
			then
				continue
			end
			local name = config:GetAttribute("DisplayName")
			local info: LabelSentaku.KyotenInfo = {
				id = config.Name,
				name = if type(name) == "string" then name else nil,
				gun = gun :: Gun.Gun,
				taikyu = taikyu,
				maxTaikyu = maxTaikyu,
				koritsu = config:GetAttribute("Koritsu") == true,
				tojita = config:GetAttribute("Tojita") == true,
			}
			local title, detail = LabelSentaku.kyotenText(info, showId)
			local color = Colors.Gun[gun :: Gun.Gun]
			setContent(entry.label, title, detail, WIDE_WIDTH, TWO_LINE_HEIGHT, color)
			local size = config:GetAttribute("Size")
			local yaw = config:GetAttribute("Yaw")
			local inside = typeof(size) == "Vector2"
				and LabelSentaku.insideKyoten(
					here.X,
					here.Z,
					position.X,
					position.Y,
					size.X,
					size.Y,
					if type(yaw) == "number" then yaw else 0
				)
			local dx, dz = here.X - position.X, here.Z - position.Y
			local distance = math.sqrt(dx * dx + dz * dz)
			addCandidate(
				entry.label,
				"Kyoten",
				entry.anchor.Position + Vector3.new(0, KYOTEN_LABEL_HEIGHT, 0),
				distance,
				inside,
				false,
				WIDE_WIDTH,
				TWO_LINE_HEIGHT
			)
			table.insert(koteiKoho, { id = config.Name, distance = distance, inside = inside })
			-- 固定札は2行目の部分を書き分け、孤立と兵糧庫（孤立しない拠点。NeverIsolated）を1行目の状態の札にする
			local parts = LabelSentaku.kyotenDetailParts(info)
			kyotenTexts[config.Name] = {
				title = title,
				parts = parts,
				gun = gun :: Gun.Gun,
				input = KoteiFuda.inputOf(title, parts, config:GetAttribute("NeverIsolated") == true),
				color = color,
				ratio = LabelSentaku.taikyuWariaiOf(taikyu, maxTaikyu),
			}
		end
	end

	for _, item in chitenList do
		local label = chitenLabels[item.marker]
		if not label then
			continue
		end
		local marker = item.marker
		-- 大火計地域は範囲の縁までの距離（秘計の対象を選ぶときと同じ。中なら 0）
		local distance: number
		if item.kind == "Daikakei" then
			local offset = marker.CFrame:PointToObjectSpace(Vector3.new(here.X, marker.Position.Y, here.Z))
			distance = Hikei.distanceToArea(offset.X, offset.Z, marker.Size.X, marker.Size.Z)
		else
			local dx, dz = here.X - marker.Position.X, here.Z - marker.Position.Z
			distance = math.sqrt(dx * dx + dz * dz)
		end
		-- 説明は、今その秘計を使える地点だけに添える。誰も入れない大火計地域（大火計が対象に選ばない）と、岩が落ちている
		-- 落石地点（AlreadyActive で断られる）は使える地点にしない
		local tsukaeru = LabelSentaku.tsukaeru(item.kind, item.id, hairenai, iwa)
		local usable =
			LabelSentaku.usable(item.kind, distance, LabelSentaku.holds(item.kind, mochikomi, used), tsukaeru)
		local title, detail = LabelSentaku.chitenText(item.kind, item.id, usable, showId)
		local width = if detail then WIDE_WIDTH else SHORT_WIDTH
		local height = if detail then TWO_LINE_HEIGHT else ONE_LINE_HEIGHT
		setContent(label, title, detail, width, height, item.color)
		addCandidate(
			label,
			item.kind,
			item.anchor.Position + Vector3.new(0, item.height, 0),
			distance,
			false,
			usable,
			width,
			height
		)
	end

	-- 中にいる拠点の固定札。置き場所のある画面で、固定札を止めていない間だけ出す
	local koteiId = LabelSentaku.chooseKotei(koteiKoho, koteiState, now)
	local shownKotei = if koteiEnabled and koteiBasho and koteiId then koteiId else nil
	showKotei(if shownKotei then kyotenTexts[shownKotei] else nil)

	-- 固定札に出している拠点のワールドの名札は出さず、名札は固定札と合わせて合計の上限まで。スマホの小さい画面では、
	-- 中にいない拠点と秘計の地点の名札を候補から外し、固定札を出している間は中にいる拠点の名札も出さない
	local viewport = camera.ViewportSize
	local result = LabelSentaku.chooseWithKotei(
		LabelSentaku.sumahoKohoOf(candidates, shownKotei ~= nil, sumaho),
		viewport.X,
		viewport.Y,
		state,
		now,
		if shownKotei then LabelSentaku.keyOf("Kyoten", shownKotei) else nil
	)
	local selected: { [string]: boolean } = {}
	for _, item in result.selected do
		selected[item.key] = true
	end
	for _, entry in kyotenLabels do
		setEnabled(entry.label, selected[entry.label.key] == true)
	end
	for _, label in chitenLabels do
		setEnabled(label, selected[label.key] == true)
	end
	chumokuKyoten = LabelSentaku.chumokuKyotenOf(koteiId, result.focus)
	writeResult(LabelSentaku.describe(result), result.focus or "")
	writeKotei(shownKotei or "", koteiEnabled)
end

-- 注目の拠点の ID（中にいる拠点、カメラの向きの先の拠点の順。スマホの小さい画面は中にいる拠点だけ）。ミニマップの文字を
-- 絞る画面の札と輪に使う（MinimapController）
function LabelSentakuController.chumokuKyotenOf(): { string }
	return chumokuKyoten
end

function LabelSentakuController.start()
	local folder = Instance.new("Folder")
	folder.Name = "LabelSentaku"
	folder.Parent = workspace
	anchorFolder = folder

	kotei = newKotei()
	placeKotei()
	-- 固定札の置き場所は、画面の大きさ・タッチの配置・右下の秘計の枚の数で変わる
	Ui.onTouchLayoutChanged(function()
		placeKotei()
	end)
	Ui.onSafeAreaChanged(placeKotei)
	Ui.onKaiwaWakuChanged(placeKotei)
	player:GetAttributeChangedSignal(Hikei.MOCHIKOMI_ATTRIBUTE):Connect(placeKotei)
	-- 窓口の SetKoteiFuda の compact で、固定札の形が変わる
	player:GetAttributeChangedSignal(LabelSentaku.KOTEI_ATTRIBUTE):Connect(placeKotei)
	player:GetAttributeChangedSignal(HikeiNoticeFuda.IDO_ATTRIBUTE):Connect(placeKotei)
	watchHyorokoFuda()

	task.spawn(function()
		while true do
			task.wait(Config.LabelSentaku.UpdateInterval)
			-- 1回の失敗で名札の選び直しが止まらないよう、失敗は警告にして次の間隔で続ける
			local ok, err = pcall(update)
			if not ok then
				warn(`LabelSentakuController: 名札を選び直せなかった: {err}`)
			end
		end
	end)
end

return LabelSentakuController
