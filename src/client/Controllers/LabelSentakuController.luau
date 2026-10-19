--!strict
-- 拠点と秘計の地点（落石地点・大火計地域）の名札（ラベル）を、自分の画面にだけ出す（#180）。
-- 全部の名札をいつも出さず、Config.luau の LabelSentaku 節の間隔ごとに、中にいる拠点・今使える秘計の地点・注目の拠点・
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
-- - 出すのは戦闘のフェーズの出撃メンバーだけ（ミニマップと同じ条件。BattleStatus.isVisible）。
--   イベントシーンの再生中と、キャラクターがいない間（倒れて再出撃を待つ間など）は出さない
-- - 秘計を持ち込んでいるかは Player の Attribute（HikeiMochikomi・HikeiUsed）から読む
-- - 窓口の ShowLabelId が Player の Attribute の LabelId を true にしたら、名札に拠点 ID と地点 ID を添える（開発確認用）
-- - テストプレイでの確認用に、選んだ名札（「種類/ID:理由」をカンマでつないだ文字列。LabelSentaku.describe）を
--   LocalPlayer の Attribute の LabelSentaku に、注目の拠点（「Kyoten/拠点 ID」。無ければ空）を LabelSentakuFocus に書く。
--   サーバーへは複製しないので、Studio の execute_luau の Client で読む

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleStatus = require(ReplicatedStorage.Shared.BattleStatus)
local Colors = require(ReplicatedStorage.Shared.Colors)
local Config = require(ReplicatedStorage.Shared.Config)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local LabelSentaku = require(ReplicatedStorage.Shared.LabelSentaku)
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
-- 名札の地の色と透明度、縁の太さ、2行目の文字の色
local PANEL_COLOR = Color3.fromRGB(20, 20, 20)
local PANEL_TRANSPARENCY = 0.35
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

-- 拠点の Configuration から引く拠点の名札と、秘計の地点の目印のパーツから引く名札
local kyotenLabels: { [Instance]: KyotenLabel } = {}
local chitenLabels: { [BasePart]: Label } = {}
local anchorFolder: Folder
-- このクライアントの選び方の状態
local state = LabelSentaku.newState()

-- 名札を作り、parent の中心から height だけ上に出す。作ったときは出さない（選んだら出す）
local function newLabel(key: string, parent: BasePart, height: number): Label
	local title = Ui.text({
		Name = "Title",
		Position = UDim2.fromOffset(PADDING, PADDING),
		Size = UDim2.new(1, -PADDING * 2, 0, TITLE_HEIGHT),
		Font = Ui.Font.Bold,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	Ui.create("UITextSizeConstraint", {
		MaxTextSize = Ui.TextSize.Body,
		MinTextSize = Config.SmallScreen.MinTextSize,
		Parent = title,
	})
	local detail = Ui.text({
		Name = "Detail",
		Position = UDim2.fromOffset(PADDING, PADDING + TITLE_HEIGHT),
		Size = UDim2.new(1, -PADDING * 2, 0, DETAIL_HEIGHT),
		Font = Ui.Font.Bold,
		TextColor3 = DETAIL_COLOR,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	Ui.create("UITextSizeConstraint", {
		MaxTextSize = Ui.TextSize.Small,
		MinTextSize = Config.SmallScreen.MinTextSize,
		Parent = detail,
	})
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
	}, { Ui.create("UICorner", { CornerRadius = UDim.new(0, 6) }), stroke, title, detail })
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

-- 確認用に、選んだ名札と注目の拠点を LocalPlayer の Attribute に書く（変わったときだけ）
local function writeResult(selected: string, focus: string)
	if player:GetAttribute(LabelSentaku.RESULT_ATTRIBUTE) ~= selected then
		player:SetAttribute(LabelSentaku.RESULT_ATTRIBUTE, selected)
	end
	if player:GetAttribute(LabelSentaku.FOCUS_ATTRIBUTE) ~= focus then
		player:SetAttribute(LabelSentaku.FOCUS_ATTRIBUTE, focus)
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
	if not camera or not root or not isVisible() then
		hideAll()
		state = LabelSentaku.newState()
		writeResult("", "")
		return
	end
	local folder = ReplicatedStorage:FindFirstChild(KYOTEN_FOLDER)
	local chitenList = HikeiMejirushiController.list()
	syncKyoten(folder)
	syncChiten(chitenList)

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
			setContent(entry.label, title, detail, WIDE_WIDTH, TWO_LINE_HEIGHT, Colors.Gun[gun :: Gun.Gun])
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
			addCandidate(
				entry.label,
				"Kyoten",
				entry.anchor.Position + Vector3.new(0, KYOTEN_LABEL_HEIGHT, 0),
				math.sqrt(dx * dx + dz * dz),
				inside,
				false,
				WIDE_WIDTH,
				TWO_LINE_HEIGHT
			)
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

	local viewport = camera.ViewportSize
	local result = LabelSentaku.choose(candidates, viewport.X, viewport.Y, state, os.clock())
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
end

function LabelSentakuController.start()
	local folder = Instance.new("Folder")
	folder.Name = "LabelSentaku"
	folder.Parent = workspace
	anchorFolder = folder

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
