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
-- - 名札は2行。拠点は名前と、所属の軍・耐久（孤立していれば「孤立」）で、縁を軍の色にする。
--   秘計の地点は役割と、要るときだけ説明（その秘計を持ち込んでまだ使っていないか、秘計の対象になる距離の内にいるとき）で、
--   縁を旗の布と枠の色にする。説明を出さない名札は1行に縮める。大きさはピクセルで決め、遠くても縮めない。
--   選んだ名札は、体や建物より手前に出す（AlwaysOnTop）
-- - 中にいる拠点は、1つだけを固定札（カメラの向きによらず画面の決まった位置に出す札。#180 の PM判断 10/19）にも、名札と同じ
--   2行と縁の色で出す（選び方は LabelSentaku.chooseKotei。範囲を出ても少しの間は残す）。拠点の板を出している間だけ。
--   置き場所は ReplicatedStorage.Shared.TouchLayout が決める。PC では安全な範囲の実際の大きさと右下の秘計の枚の数から
--   縮めずに（pcKoteiFudaOf）、タッチの配置では Ui.touchLayout の placement の koteiFuda に koteiFudaScale で縮めて置き、
--   画面の大きさ・タッチの配置・秘計の持ち込みが変わったら置き直す。通常の固定札を置けない画面（一番低いスマホの横画面）では、
--   TouchLayout が選んだ省スペース版（幅・高さ・内側の余白を詰めた形。2行と文は同じ。#180 の PM判断 10/20）にする
-- - 固定札を出している間は、その拠点のワールドの名札を出さず、名札は固定札と合わせて合計の上限までにする
--   （LabelSentaku.chooseWithKotei）。置き場所の無い画面と、固定札を止めている間（Config.luau の KoteiFuda か、窓口の
--   SetKoteiFuda が書く Player の Attribute の KoteiFuda）は固定札を出さず、中にいる拠点は今までどおりワールドの名札で出す
-- - 出すのは戦闘のフェーズの出撃メンバーだけ（ミニマップと同じ条件。BattleStatus.isVisible）。
--   イベントシーンの再生中と、キャラクターがいない間（倒れて再出撃を待つ間など）は出さない。固定札も猶予なしで消し、
--   選び方の状態ごと片付ける（前の拠点を残さない）
-- - 秘計を持ち込んでいるかは Player の Attribute（HikeiMochikomi・HikeiUsed）から読む
-- - 窓口の ShowLabelId が Player の Attribute の LabelId を true にしたら、名札と固定札に拠点 ID と地点 ID を添える（開発確認用）
-- - テストプレイでの確認用に、選んだ名札（「種類/ID:理由」をカンマでつないだ文字列。LabelSentaku.describe）を
--   LocalPlayer の Attribute の LabelSentaku に、注目の拠点（「Kyoten/拠点 ID」。無ければ空）を LabelSentakuFocus に、
--   固定札に出している拠点 ID（出していなければ空）を LabelSentakuKotei に、固定札の置き場所（TouchLayout の候補の名前。
--   置けない画面なら None、固定札を止めていれば Off）を LabelSentakuKoteiBasho に、この画面の固定札が省スペース版かを
--   LabelSentakuKoteiCompact に書く。
--   サーバーへは複製しないので、Studio の execute_luau の Client で読む

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleStatus = require(ReplicatedStorage.Shared.BattleStatus)
local Colors = require(ReplicatedStorage.Shared.Colors)
local Config = require(ReplicatedStorage.Shared.Config)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local LabelSentaku = require(ReplicatedStorage.Shared.LabelSentaku)
local TouchLayout = require(ReplicatedStorage.Shared.TouchLayout)
local PartyClient = require(script.Parent.Parent.PartyClient)
local Ui = require(script.Parent.Parent.Ui)
local EventSceneController = require(script.Parent.EventSceneController)
local HikeiMejirushiController = require(script.Parent.HikeiMejirushiController)

local LabelSentakuController = {}

local player = Players.LocalPlayer

-- 拠点の Attribute を置くフォルダ（KyotenService.FOLDER）と、拠点の板を出しているかの Attribute（KyotenService.BAN_ATTRIBUTE）
local KYOTEN_FOLDER = "Kyoten"
local BAN_ATTRIBUTE = "Ban"
-- 拠点の名札を出す、拠点の目印の下の面からの高さ（スタッド）
local KYOTEN_LABEL_HEIGHT = 12

-- 名札の大きさ（ピクセル）。2行の名札（拠点と、説明を出す秘計の地点）と、1行の名札（説明を出さない秘計の地点）
local WIDE_WIDTH = 160
local SHORT_WIDTH = 128
local TWO_LINE_HEIGHT = 44
local ONE_LINE_HEIGHT = 26
-- 名札の内側の余白と、1行目と2行目の高さ（ピクセル）
local PADDING = 3
local TITLE_HEIGHT = 20
local DETAIL_HEIGHT = 18
-- 中にいる拠点の固定札の大きさ（ピクセル。タッチの配置では縮める前の大きさ）と、内側の左右と上下の余白、1行目と2行目の高さ。
-- 大きさを変えたら ReplicatedStorage.Shared.TouchLayout の KOTEI_FUDA_WIDTH・KOTEI_FUDA_HEIGHT も直す
local KOTEI_WIDTH = 200
local KOTEI_HEIGHT = 50
local KOTEI_PADDING_X = 8
local KOTEI_PADDING_Y = 5
local KOTEI_TITLE_HEIGHT = 22
local KOTEI_DETAIL_HEIGHT = 18
-- 省スペース版の固定札（#180 の PM判断 10/20。通常の固定札を置けない画面だけで使う）の大きさと余白と行の高さ。2行と文は
-- 通常の固定札と同じ。1行目は KOTEI_COMPACT_TITLE_TEXT から Ui.TextSize.Small まで、2行目は Ui.TextSize.Small で出し、
-- 読める下限で止めた倍率で縮めても 12 ピクセルを下回らない。大きさを変えたら TouchLayout の KOTEI_COMPACT_WIDTH・
-- KOTEI_COMPACT_HEIGHT も直す
local KOTEI_COMPACT_WIDTH = 132
local KOTEI_COMPACT_HEIGHT = 38
local KOTEI_COMPACT_PADDING_X = 4
local KOTEI_COMPACT_PADDING_Y = 2
local KOTEI_COMPACT_TITLE_HEIGHT = 18
local KOTEI_COMPACT_DETAIL_HEIGHT = 16
local KOTEI_COMPACT_TITLE_TEXT = 16
-- 名札と固定札の地の色と透明度、角の丸み、縁の太さ、2行目の文字の色
local PANEL_COLOR = Color3.fromRGB(20, 20, 20)
local PANEL_TRANSPARENCY = 0.35
local CORNER_RADIUS = 6
local STROKE_THICKNESS = 2
local DETAIL_COLOR = Color3.fromRGB(225, 225, 225)

type Label = {
	-- 名札を見分ける名前（LabelSentaku.keyOf）
	key: string,
	billboard: BillboardGui,
	title: TextLabel,
	detail: TextLabel,
	stroke: UIStroke,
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
	title: TextLabel,
	detail: TextLabel,
	-- 1行目と2行目の文字の大きさの上限と下限
	titleSize: UITextSizeConstraint,
	detailSize: UITextSizeConstraint,
	stroke: UIStroke,
	-- 省スペース版の形にしているか
	compact: boolean,
}

-- 固定札に出す、拠点の名札の2行と縁の色
type KyotenText = {
	title: string,
	detail: string,
	color: Color3,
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
-- 今の画面での固定札の置き場所の候補の名前。置ける場所が無い画面では nil（固定札を出さない）
local koteiBasho: TouchLayout.KoteiFudaBasho? = nil

-- 名札と固定札の文の1行。枠に収まるよう、maxTextSize から読める下限（Config.luau の SmallScreen 節の MinTextSize）まで縮める。
-- 文字の大きさの上限と下限（UITextSizeConstraint）も返す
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
	local stroke: UIStroke = Ui.create("UIStroke", {
		Name = "Stroke",
		Thickness = STROKE_THICKNESS,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
	local panel = Ui.create("Frame", {
		Name = "Panel",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = PANEL_COLOR,
		BackgroundTransparency = PANEL_TRANSPARENCY,
		BorderSizePixel = 0,
	}, { Ui.create("UICorner", { CornerRadius = UDim.new(0, CORNER_RADIUS) }), stroke, title, detail })
	local billboard: BillboardGui = Ui.create("BillboardGui", {
		Name = "Label",
		Size = UDim2.fromOffset(WIDE_WIDTH, TWO_LINE_HEIGHT),
		StudsOffsetWorldSpace = Vector3.new(0, height, 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
		Enabled = false,
	}, { panel })
	billboard.Parent = parent
	return { key = key, billboard = billboard, title = title, detail = detail, stroke = stroke }
end

-- 中にいる拠点の固定札を作る。名札と同じ2行と縁で、作ったときは出さない（中にいる拠点を選んだら出す）。
-- 形は通常の固定札で作り、省スペース版にするときは setKoteiForm で変える
local function newKotei(): Kotei
	local title, titleSize = textRow(
		"Title",
		UDim2.fromOffset(KOTEI_PADDING_X, KOTEI_PADDING_Y),
		UDim2.new(1, -KOTEI_PADDING_X * 2, 0, KOTEI_TITLE_HEIGHT),
		Ui.TextSize.Body
	)
	local detail, detailSize = textRow(
		"Detail",
		UDim2.fromOffset(KOTEI_PADDING_X, KOTEI_PADDING_Y + KOTEI_TITLE_HEIGHT),
		UDim2.new(1, -KOTEI_PADDING_X * 2, 0, KOTEI_DETAIL_HEIGHT),
		Ui.TextSize.Small,
		DETAIL_COLOR
	)
	local stroke: UIStroke = Ui.create("UIStroke", {
		Name = "Stroke",
		Thickness = STROKE_THICKNESS,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
	local scaler: UIScale = Ui.create("UIScale", { Name = "TouchScale" })
	local panel: Frame = Ui.create("Frame", {
		Name = "Panel",
		Size = UDim2.fromOffset(KOTEI_WIDTH, KOTEI_HEIGHT),
		BackgroundColor3 = PANEL_COLOR,
		BackgroundTransparency = PANEL_TRANSPARENCY,
		BorderSizePixel = 0,
	}, { Ui.create("UICorner", { CornerRadius = UDim.new(0, CORNER_RADIUS) }), stroke, scaler, title, detail })
	local screen = Ui.screenGui("KoteiFuda", Ui.Layer.KoteiFuda, { panel })
	screen.Enabled = false
	return {
		screen = screen,
		panel = panel,
		scaler = scaler,
		title = title,
		detail = detail,
		titleSize = titleSize,
		detailSize = detailSize,
		stroke = stroke,
		compact = false,
	}
end

-- 固定札の形を、通常の固定札か省スペース版にする（変わるときだけ書く）。大きさ・内側の余白・行の高さ・文字の大きさの
-- 上限と下限を変え、文と縁の色はそのまま。省スペース版の文字は Ui.TextSize.Small より小さくしない
local function setKoteiForm(compact: boolean)
	if kotei.compact == compact then
		return
	end
	kotei.compact = compact
	local width = if compact then KOTEI_COMPACT_WIDTH else KOTEI_WIDTH
	local height = if compact then KOTEI_COMPACT_HEIGHT else KOTEI_HEIGHT
	local paddingX = if compact then KOTEI_COMPACT_PADDING_X else KOTEI_PADDING_X
	local paddingY = if compact then KOTEI_COMPACT_PADDING_Y else KOTEI_PADDING_Y
	local titleHeight = if compact then KOTEI_COMPACT_TITLE_HEIGHT else KOTEI_TITLE_HEIGHT
	local detailHeight = if compact then KOTEI_COMPACT_DETAIL_HEIGHT else KOTEI_DETAIL_HEIGHT
	local minTextSize = if compact then Ui.TextSize.Small else Config.SmallScreen.MinTextSize
	kotei.panel.Size = UDim2.fromOffset(width, height)
	kotei.title.Position = UDim2.fromOffset(paddingX, paddingY)
	kotei.title.Size = UDim2.new(1, -paddingX * 2, 0, titleHeight)
	kotei.detail.Position = UDim2.fromOffset(paddingX, paddingY + titleHeight)
	kotei.detail.Size = UDim2.new(1, -paddingX * 2, 0, detailHeight)
	-- 上限を先に書く（下限が上限を超える間を作らない）
	kotei.titleSize.MaxTextSize = if compact then KOTEI_COMPACT_TITLE_TEXT else Ui.TextSize.Body
	kotei.titleSize.MinTextSize = minTextSize
	kotei.detailSize.MinTextSize = minTextSize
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
	if label.stroke.Color ~= color then
		label.stroke.Color = color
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

-- 固定札に拠点の2行と縁の色を出す（変わったときだけ書く）。text が nil なら隠す
local function showKotei(text: KyotenText?)
	if text then
		if kotei.title.Text ~= text.title then
			kotei.title.Text = text.title
		end
		if kotei.detail.Text ~= text.detail then
			kotei.detail.Text = text.detail
		end
		if kotei.stroke.Color ~= text.color then
			kotei.stroke.Color = text.color
		end
	end
	local enabled = text ~= nil
	if kotei.screen.Enabled ~= enabled then
		kotei.screen.Enabled = enabled
	end
end

-- 固定札の置き場所を決め直す。タッチの配置では TouchLayout が決めた位置（設計の大きさに戦闘の画面の倍率を掛ける）と倍率
-- （読める下限で止めた倍率）にし、そうでなければ安全な範囲の実際の大きさと右下の秘計の枚の数で TouchLayout.pcKoteiFudaOf が
-- 決めた位置に縮めずに置く。TouchLayout が省スペース版を選んだ画面と、窓口の SetKoteiFuda の compact の間は、
-- 固定札をその形にする（compact では置き場所を変えない）。置ける場所が無い画面では koteiBasho を nil にする（固定札を出さない）
local function placeKotei()
	local forced = LabelSentaku.koteiCompactForced(player:GetAttribute(LabelSentaku.KOTEI_ATTRIBUTE))
	local layout = Ui.touchLayout()
	local placement = layout.placement
	if layout.active and placement then
		local rect = placement.koteiFuda
		koteiBasho = if rect then placement.koteiFudaBasho else nil
		if rect then
			setKoteiForm(placement.koteiFudaCompact or forced)
			kotei.panel.Position = UDim2.fromOffset(rect.x * placement.scale, rect.y * placement.scale)
			kotei.scaler.Scale = placement.koteiFudaScale
		end
		return
	end
	-- 右下の HUD は、持ち込んだ秘計の数だけ枚を出す（HUDController）
	local size = Ui.realSafeAreaSize()
	local hikeiCount = #Hikei.decodeList(player:GetAttribute(Hikei.MOCHIKOMI_ATTRIBUTE))
	local rect, basho, compact = TouchLayout.pcKoteiFudaOf(size.X, size.Y, hikeiCount)
	koteiBasho = if rect then basho else nil
	if rect then
		setKoteiForm(compact or forced)
		kotei.panel.Position = UDim2.fromOffset(rect.x, rect.y)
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
		EventSceneController.isPlaying()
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

local function update()
	local camera = workspace.CurrentCamera
	local root = rootOf()
	local koteiEnabled = LabelSentaku.koteiEnabled(player:GetAttribute(LabelSentaku.KOTEI_ATTRIBUTE))
	if not camera or not root or not isVisible() then
		-- 倒れた間と戦闘の画面の外では、固定札も猶予なしで消し、前の拠点を残さない
		hideAll()
		showKotei(nil)
		state = LabelSentaku.newState()
		koteiState = LabelSentaku.newKoteiState()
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

	-- 固定札の候補（拠点の板を出している間の拠点）と、固定札に出す拠点の2行と縁の色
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
			local title, detail = LabelSentaku.kyotenText({
				id = config.Name,
				name = if type(name) == "string" then name else nil,
				gun = gun :: Gun.Gun,
				taikyu = taikyu,
				maxTaikyu = maxTaikyu,
				koritsu = config:GetAttribute("Koritsu") == true,
			}, showId)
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
			kyotenTexts[config.Name] = { title = title, detail = detail, color = color }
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
		local held = LabelSentaku.holds(item.kind, mochikomi, used)
		local explain = LabelSentaku.explains(item.kind, distance, held)
		local title, detail = LabelSentaku.chitenText(item.kind, item.id, explain, showId)
		local width = if detail then WIDE_WIDTH else SHORT_WIDTH
		local height = if detail then TWO_LINE_HEIGHT else ONE_LINE_HEIGHT
		setContent(label, title, detail, width, height, item.color)
		addCandidate(
			label,
			item.kind,
			item.anchor.Position + Vector3.new(0, item.height, 0),
			distance,
			false,
			LabelSentaku.usable(item.kind, distance, held),
			width,
			height
		)
	end

	-- 中にいる拠点の固定札。置き場所のある画面で、固定札を止めていない間だけ出す
	local koteiId = LabelSentaku.chooseKotei(koteiKoho, koteiState, now)
	local shownKotei = if koteiEnabled and koteiBasho and koteiId then koteiId else nil
	showKotei(if shownKotei then kyotenTexts[shownKotei] else nil)

	-- 固定札に出している拠点のワールドの名札は出さず、名札は固定札と合わせて合計の上限まで
	local viewport = camera.ViewportSize
	local result = LabelSentaku.chooseWithKotei(
		candidates,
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
	writeResult(LabelSentaku.describe(result), result.focus or "")
	writeKotei(shownKotei or "", koteiEnabled)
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
	player:GetAttributeChangedSignal(Hikei.MOCHIKOMI_ATTRIBUTE):Connect(placeKotei)
	-- 窓口の SetKoteiFuda の compact で、固定札の形が変わる
	player:GetAttributeChangedSignal(LabelSentaku.KOTEI_ATTRIBUTE):Connect(placeKotei)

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
