--!strict
-- 画面上部の戦況の表示。#182 の共通の意匠（暗い半透明の帯・薄い金属の縁・斜めの切り込み。HudIsho）の横長の帯に、
-- 中央の残り時間、両脇の両軍の総兵力（帳簿が有効な戦闘だけ）と軍全体の士気、中央近くの兵力差を出す。
-- 士気は ReplicatedStorage.Shiki（ShikiService が作る Configuration）の Attribute の Mikatagun・Tekigun、
-- 残り時間は workspace の Attribute の BattleDeadline（workspace:GetServerTimeNow の時刻）、
-- 兵力（パーティーの再出撃の残り回数）は workspace の Attribute の Heiryoku、
-- 両軍の総兵力は workspace の Attribute の GundanShiken・SoheiryokuMikatagun・SoheiryokuTekigun（#181 の帳簿が有効な
-- 戦闘の間だけサーバーが置く）から読む。判断と文と枠の中の並べ方は ReplicatedStorage.Shared.BattleStatus にある。
-- ソロの初回死亡敗北が効いている出撃（workspace の Attribute の SoloShibo が true。#109）では、兵力を隠し、
-- 同じ場所に「倒れたら敗北」（BattleStatus.SOLO_SHIBO_TEXT）を出す（旧の兵力と混ぜない）。
--
-- - 出すのは戦闘のフェーズの出撃メンバーだけ。ロビー・イベントシーン・リザルトのフェーズと、待機中の人には出さない
-- - イベントシーンの再生中も隠す。EventSceneController の started・stopped を受け、フェーズと合わせて決める
--   （HUD のように再生の終わりで出し直すと、終了のイベントシーンの後のリザルトで出てしまう）
-- - 総兵力がある形（帳簿が有効な戦闘）: 1段目に「味方軍 {総兵力}」・残り時間・「{総兵力} 敵軍」を対置し、2段目の中央に
--   再出撃の兵力（「再出撃 残り N」。総兵力と取り違えないよう「兵力」と書かない）かソロの文、両脇に「士気」と細い士気の
--   ゲージ、3段目の中央に「兵力差 +N／-N／0」。狭い画面では兵力差の段から省き、ソロの文と再出撃の兵力は残す
--   （#182 の PM判断 10/21）。味方軍は明るい青、敵軍は赤の文字だが、名前の札でも書き分ける
-- - 総兵力が無い形（帳簿の無い戦い。通常の伊賀1など）: 総兵力と兵力差は出さない（架空の値を入れない）。1段目に士気の
--   太いゲージと残り時間、2段目に「味方軍の士気」「敵軍の士気」と、中央に兵力（「兵力 N」）かソロの文
-- - 窓口の SetSoheiryoku の総兵力の試験値（workspace の Attribute の SoheiryokuShikenchiMikatagun・
--   SoheiryokuShikenchiTekigun）は、帳簿が有効でない戦闘でだけ総兵力がある形で出し、枠の右の外側に「試験値」の札を添える
--   （帳簿の値と検証の結果を混ぜない。BattleStatus.hyojiSoheiryokuOf）。札は試験値を出している間だけ出す
-- - 士気のゲージは中央の側を根元にして外へ伸ばし、値が変わったら長さを Tween で変える
-- - 残り時間は、出している間は毎フレーム数え直す
-- - 残り時間はしきい値（Config.luau の BattleStatus 節）以下で黄色、さらに下で赤にする。兵力0は赤で出す
-- - 拠点の軍が変わったら（ReplicatedStorage.Kyoten の拠点ごとの Attribute の Gun）、戦況を出している間だけ、
--   自分の軍（味方軍）が制圧したときは Seiatsu、自分の軍の拠点が陥落したときは Kanraku の効果音を本人に鳴らす
--   （判断は ReplicatedStorage.Shared.Sounds の kyotenSceneFor）。出撃で拠点を作ったときと、途中で読み込んだときは鳴らさない
-- - タッチの配置（スマホの戦闘の操作ボタンを出している間）では、画面の大きさに合わせて枠ごと縮める（Ui.fitTouchLayout）。
--   縮めても文字が読める下限を下回らないよう、枠の中の文字の大きさと段の組み方を BattleStatus.haichiOf で決め直す
--   （入らない段は優先の低い兵力差の段から省き、2段も入らなければ残り時間と中央の文だけを1段に並べる。
--   枠の大きさは変えないので、TouchLayout の配置と固定札の置き場所は変わらない）
-- - テストプレイでの確認用に、文は PlayerGui.BattleStatus.Panel の Remaining・Sa・Heiryoku（ソロの初回死亡敗北の間は
--   Visible が false で、代わりに SoloShibo の Visible が true）、総兵力は Mikatagun と Tekigun の Mei・Kazu、
--   ゲージは Mikatagun と Tekigun の Gauge.Fill（Size の X の Scale が長さの割合）、士気の名前は Mikatagun と Tekigun の
--   Title、試験値の札は Shikenchi で読める。Panel の Attribute の Soheiryoku（総兵力がある形か）・Sa（兵力差の数）・
--   Shikenchi（総兵力に試験値を出しているか）でも読める

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BattleStatus = require(ReplicatedStorage.Shared.BattleStatus)
local Colors = require(ReplicatedStorage.Shared.Colors)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Saishutsugeki = require(ReplicatedStorage.Shared.Saishutsugeki)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Sounds = require(ReplicatedStorage.Shared.Sounds)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local HudIsho = require(script.Parent.Parent.HudIsho)
local PartyClient = require(script.Parent.Parent.PartyClient)
local Ui = require(script.Parent.Parent.Ui)
local EventSceneController = require(script.Parent.EventSceneController)

local BattleStatusController = {}

-- 軍全体の士気を複製する Configuration の名前（ShikiService.STATE）
local SHIKI_STATE = "Shiki"
-- 拠点ごとの Configuration を置くフォルダの名前（KyotenService.FOLDER）
local KYOTEN_FOLDER = "Kyoten"
-- プレイヤーの軍。出撃メンバーはいつも味方軍
local PLAYER_GUN: Gun.Gun = "Mikatagun"
-- 画面の上端（Roblox のトップバーの下）からの余白（ピクセル）。変えたら TouchLayout の BATTLE_STATUS_TOP も直す。
-- 枠の大きさは BattleStatus.PANEL_WIDTH・PANEL_HEIGHT
local TOP = 8
-- 帯の地の透明度と、縁の線の透明度
local OBI_TRANSPARENCY = 0.3
local SEN_TRANSPARENCY = 0.35
-- 残り時間の列の両脇の斜めの切り込み。傾き（度）、残り時間の列の端からの離れ（両脇の欄との間の半分）、段の高さから縮める長さ
local KIRIKOMI_ROTATION = 12
local KIRIKOMI_OFFSET = 5
local KIRIKOMI_INSET = 8

-- 士気のゲージの長さを変える時間
local GAUGE_TWEEN = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- 強調の段階ごとの文字の色
local EMPHASIS_COLORS: { [BattleStatus.Emphasis]: Color3 } = {
	None = Ui.Color.Text,
	Warning = Ui.Color.Selected,
	Danger = Ui.Color.HealthLow,
}

-- 軍ごとの明るい文字の色（名前の札・総兵力の数の下側・兵力差）。軍の色を白へ寄せて暗い帯の上で読めるようにする
local LIGHT: { [Gun.Gun]: Color3 } = {
	Mikatagun = Colors.Gun.Mikatagun:Lerp(Color3.new(1, 1, 1), 0.45),
	Tekigun = Colors.Gun.Tekigun:Lerp(Color3.new(1, 1, 1), 0.45),
}

-- 軍ごとの欄。味方軍を左、敵軍を右に置く
local LEFT: { [Gun.Gun]: boolean } = {
	Mikatagun = true,
	Tekigun = false,
}

-- 軍1つぶんの欄の部品
type Side = {
	frame: Frame,
	-- 総兵力の名前の札と数
	mei: TextLabel,
	kazu: TextLabel,
	-- 士気のゲージの枠と中身、士気の名前
	gauge: Frame,
	fill: Frame,
	title: TextLabel,
}

type Gui = {
	screen: ScreenGui,
	panel: Frame,
	remaining: TextLabel,
	sa: TextLabel,
	heiryoku: TextLabel,
	-- ソロの初回死亡敗北が効いている出撃で、兵力の代わりに出す文
	soloShibo: TextLabel,
	-- 総兵力に試験値を出している間だけ、枠の右の外側に出す「試験値」の札
	shikenchi: TextLabel,
	sides: { [Gun.Gun]: Side },
	-- 残り時間の列の両脇の斜めの切り込み
	kirikomi: { Frame },
}

-- 欄の文字1つ。位置と大きさと文字の大きさは並べ方（BattleStatus.haichiOf）で決める
local function sideText(name: string, left: boolean): TextLabel
	return Ui.text({
		Name = name,
		Font = Ui.Font.Bold,
		TextSize = Ui.TextSize.Small,
		TextXAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Center,
		Text = "",
		Visible = false,
	})
end

-- 軍1つぶんの欄。枠と同じ大きさの透明な Frame に、名前の札・数・ゲージ・士気の名前を置く（位置は枠の座標）
local function side(gun: Gun.Gun): Side
	local left = LEFT[gun]
	-- ゲージの根元。左の欄は右端（中央の側）、右の欄は左端
	local root = if left then 1 else 0
	local fill: Frame = Ui.create("Frame", {
		Name = "Fill",
		AnchorPoint = Vector2.new(root, 0),
		Position = UDim2.fromScale(root, 0),
		Size = UDim2.fromScale(0, 1),
		-- 色は UIGradient で決める（地の色と掛け合わせるので地は白）
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 3) }),
		-- 上を明るく、金属の帯のように見せる
		Ui.create("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(LIGHT[gun], Colors.Gun[gun]),
		}),
	})
	local gauge: Frame = Ui.create("Frame", {
		Name = "Gauge",
		BackgroundColor3 = HudIsho.Color.Sumi,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Visible = false,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 3) }),
		HudIsho.fuchi(1, 0.45),
		fill,
	})
	-- 総兵力の数は中央の側に寄せ、名前の札（「味方軍」「敵軍」）は数のすぐ外側に置く（どちらも中央の側へ寄せる）
	local mei = sideText("Mei", not left)
	mei.TextColor3 = LIGHT[gun]
	HudIsho.rinkaku(mei, 1.5)
	local kazu = sideText("Kazu", not left)
	kazu.Font = Ui.Font.Heavy
	HudIsho.kinMoji(kazu, 2, LIGHT[gun])
	-- 士気の名前（「士気」「味方軍の士気」）
	local title = sideText("Title", left)
	title.TextColor3 = LIGHT[gun]
	HudIsho.rinkaku(title, 1.5)
	local frame: Frame = Ui.create("Frame", {
		Name = gun,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, { gauge, mei, kazu, title })
	return { frame = frame, mei = mei, kazu = kazu, gauge = gauge, fill = fill, title = title }
end

-- 中央の列の文字1つ
local function centerText(name: string, font: Enum.Font): TextLabel
	local label = Ui.text({
		Name = name,
		Font = font,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		Text = "",
	})
	HudIsho.rinkaku(label, 1.5)
	return label
end

-- 帯の上下の縁の細い線。両端へ薄れる
local function sen(name: string, y: number): Frame
	return Ui.create("Frame", {
		Name = name,
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = HudIsho.Color.Kinzoku,
		BackgroundTransparency = SEN_TRANSPARENCY,
		BorderSizePixel = 0,
	}, {
		Ui.create("UIGradient", {
			Transparency = HudIsho.sequence({ { 0, 1 }, { 0.22, 0.2 }, { 0.78, 0.2 }, { 1, 1 } }),
		}),
	})
end

local function buildGui(): Gui
	local remaining = centerText("Remaining", Ui.Font.Heavy)
	remaining.Text = BattleStatus.NO_REMAINING
	local sa = centerText("Sa", Ui.Font.Bold)
	sa.Visible = false
	local heiryoku = centerText("Heiryoku", Ui.Font.Bold)
	heiryoku.Text = BattleStatus.heiryokuText(nil)
	local soloShibo = centerText("SoloShibo", Ui.Font.Bold)
	soloShibo.Text = BattleStatus.SOLO_SHIBO_TEXT
	soloShibo.Visible = false
	-- 試験値の札。帯の意匠の金や軍の色と見分けるよう、黄色の地に暗い文字で出す
	local shikenchi: TextLabel = Ui.text({
		Name = "Shikenchi",
		Font = Ui.Font.Bold,
		Text = BattleStatus.SHIKENCHI_TEXT,
		TextColor3 = HudIsho.Color.Sumi,
		TextXAlignment = Enum.TextXAlignment.Center,
		BackgroundColor3 = Ui.Color.Selected,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Visible = false,
	})
	Ui.create("UICorner", { CornerRadius = UDim.new(0, 3), Parent = shikenchi })
	local kirikomi: { Frame } = {}
	for index = 1, 2 do
		table.insert(
			kirikomi,
			HudIsho.kirikomi(
				{ Name = `Kirikomi{index}`, Size = UDim2.fromOffset(2, BattleStatus.PANEL_HEIGHT - 20) },
				HudIsho.Color.Kinzoku,
				KIRIKOMI_ROTATION,
				"None"
			)
		)
	end
	local children: { Instance } = {
		-- 暗い半透明の帯。真ん中を濃く、両端へ薄れる。文字とゲージの下に描く
		HudIsho.obi({
			Name = "ObiLeft",
			Size = UDim2.fromScale(0.5, 1),
			ZIndex = 0,
		}, OBI_TRANSPARENCY, "Left"),
		HudIsho.obi({
			Name = "ObiRight",
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromScale(0.5, 1),
			ZIndex = 0,
		}, OBI_TRANSPARENCY, "Right"),
		sen("SenUe", 0),
		sen("SenShita", BattleStatus.PANEL_HEIGHT - 1),
		remaining,
		sa,
		heiryoku,
		soloShibo,
		shikenchi,
	}
	for _, line in kirikomi do
		line.BackgroundTransparency = 0.5
		table.insert(children, line)
	end
	local sides: { [Gun.Gun]: Side } = {}
	for _, gun in Gun.list do
		local view = side(gun)
		sides[gun] = view
		table.insert(children, view.frame)
	end
	local panel: Frame = Ui.create("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, TOP),
		Size = UDim2.fromOffset(BattleStatus.PANEL_WIDTH, BattleStatus.PANEL_HEIGHT),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, children)
	local screen = Ui.screenGui("BattleStatus", Ui.Layer.BattleStatus, { panel })
	screen.Enabled = false
	Ui.fitTouchLayout(panel)
	return {
		screen = screen,
		panel = panel,
		remaining = remaining,
		sa = sa,
		heiryoku = heiryoku,
		soloShibo = soloShibo,
		shikenchi = shikenchi,
		sides = sides,
		kirikomi = kirikomi,
	}
end

-- 並べ方の項目1つを部品に当てる。文字の部品には文字の大きさ（と、選んだ書き方の文）も当てる。
-- shown が false なら、並べ方で出す項目でも隠す（ソロの文と兵力の切り替え）
local function place(object: GuiObject, item: BattleStatus.Koumoku, shown: boolean?)
	object.Position = UDim2.fromOffset(item.x, item.y)
	object.Size = UDim2.fromOffset(item.width, item.height)
	object.Visible = item.visible and shown ~= false
	if object:IsA("TextLabel") then
		local label = object :: TextLabel
		if item.textSize > 0 then
			label.TextSize = item.textSize
		end
		local text = item.text
		if text then
			label.Text = text
		end
	end
end

function BattleStatusController.start()
	local gui = buildGui()
	-- 最後に書いた残り時間の文。変わったときだけ書き直す
	local shownRemaining = ""
	-- 今の両軍の総兵力（帳簿の無い戦いでは nil）とそれが窓口の試験値か、ソロの初回死亡敗北が効いているか、中央の文
	local soheiryoku: BattleStatus.Soheiryoku? = nil
	local shikenchi = false
	local soloShibo = false
	local subText = BattleStatus.heiryokuText(nil)

	-- 枠の中の並べ方を、今の倍率・文・総兵力で決め直して当てる
	local function relayout()
		local layout = Ui.touchLayout()
		local haichi = BattleStatus.haichiOf({
			scale = if layout.active then layout.scale else 1,
			remaining = shownRemaining,
			sub = subText,
			soheiryoku = soheiryoku,
			shikenchi = shikenchi,
		})
		place(gui.remaining, haichi.remaining)
		place(gui.sa, haichi.sa)
		place(gui.heiryoku, haichi.sub, not soloShibo)
		place(gui.soloShibo, haichi.sub, soloShibo)
		place(gui.shikenchi, haichi.shikenchi)
		for gun, view in gui.sides do
			local left = gun == "Mikatagun"
			place(view.mei, if left then haichi.mikatagunMei else haichi.tekigunMei)
			place(view.kazu, if left then haichi.mikatagunKazu else haichi.tekigunKazu)
			place(view.gauge, if left then haichi.mikatagunGauge else haichi.tekigunGauge)
			place(view.title, if left then haichi.mikatagunShiki else haichi.tekigunShiki)
		end
		-- 斜めの切り込みは、残り時間の列の両脇（両脇の欄との間）に、残り時間の段の高さだけ置く
		local remaining = haichi.remaining
		local middle = remaining.y + remaining.height / 2
		local length = math.max(remaining.height - KIRIKOMI_INSET, KIRIKOMI_INSET)
		for index, line in gui.kirikomi do
			local x = if index == 1
				then remaining.x - KIRIKOMI_OFFSET
				else remaining.x + remaining.width + KIRIKOMI_OFFSET
			line.Position = UDim2.fromOffset(x, middle)
			line.Size = UDim2.fromOffset(2, length)
			line.Visible = remaining.visible
		end
		gui.panel:SetAttribute("Soheiryoku", haichi.soheiryoku)
		gui.panel:SetAttribute("Shikenchi", shikenchi)
	end

	local function refreshRemaining()
		local deadline = workspace:GetAttribute(StagePhase.DEADLINE_ATTRIBUTE)
		local seconds = if type(deadline) == "number" then deadline - workspace:GetServerTimeNow() else nil
		local text = BattleStatus.formatRemaining(seconds)
		if text == shownRemaining then
			return
		end
		-- 桁が変わったときだけ並べ直す（並べ方は "99:59" より長い文でだけ変わる）
		local relayoutNeeded = #text ~= #shownRemaining
		shownRemaining = text
		gui.remaining.Text = text
		gui.remaining.TextColor3 = EMPHASIS_COLORS[BattleStatus.remainingEmphasis(seconds)]
		if relayoutNeeded then
			relayout()
		end
	end

	local function refreshHeiryoku()
		-- ソロの初回死亡敗北が効いている出撃では、兵力（再出撃の残り回数）の代わりに文を出す
		soloShibo = not BattleStatus.showsHeiryoku(workspace:GetAttribute(Saishutsugeki.SOLO_SHIBO_ATTRIBUTE) == true)
		local value = workspace:GetAttribute(Saishutsugeki.HEIRYOKU_ATTRIBUTE)
		local heiryoku = if type(value) == "number" then value else nil
		local emphasis = BattleStatus.heiryokuEmphasis(heiryoku)
		-- 総兵力を出している間は「兵力」と書かず「再出撃 残り N」と書く（総兵力と取り違えさせない）
		gui.heiryoku.Text = BattleStatus.heiryokuLabelText(heiryoku, soheiryoku ~= nil)
		gui.heiryoku.TextColor3 = EMPHASIS_COLORS[emphasis]
		gui.heiryoku.Font = if emphasis == "None" then Ui.Font.Bold else Ui.Font.Heavy
		subText = if soloShibo then BattleStatus.SOLO_SHIBO_TEXT else gui.heiryoku.Text
		relayout()
	end

	-- 両軍の総兵力と兵力差。帳簿の無い戦いでは総兵力も兵力差も出さない（窓口の試験値があれば、札を添えて出す）
	local function refreshSoheiryoku()
		soheiryoku, shikenchi = BattleStatus.hyojiSoheiryokuOf(
			workspace:GetAttribute(BattleStatus.GUNDAN_SHIKEN_ATTRIBUTE),
			workspace:GetAttribute(BattleStatus.SOHEIRYOKU_ATTRIBUTES.Mikatagun),
			workspace:GetAttribute(BattleStatus.SOHEIRYOKU_ATTRIBUTES.Tekigun),
			workspace:GetAttribute(BattleStatus.SHIKENCHI_ATTRIBUTES.Mikatagun),
			workspace:GetAttribute(BattleStatus.SHIKENCHI_ATTRIBUTES.Tekigun)
		)
		local current = soheiryoku
		if current then
			gui.sides.Mikatagun.kazu.Text = BattleStatus.kazuText(current.mikatagun)
			gui.sides.Tekigun.kazu.Text = BattleStatus.kazuText(current.tekigun)
			local sa = BattleStatus.saOf(current)
			local muki = BattleStatus.saMukiOf(sa)
			gui.sa.Text = BattleStatus.saText(sa)
			gui.sa.TextColor3 = if muki == "None" then Ui.Color.Text else LIGHT[muki :: Gun.Gun]
			gui.panel:SetAttribute("Sa", sa)
		else
			gui.panel:SetAttribute("Sa", nil)
		end
		-- 再出撃の兵力の書き方（「兵力」か「再出撃 残り」）も変わるので、書き直してから並べ直す
		refreshHeiryoku()
	end

	-- 軍全体の士気をゲージの長さにする。animate なら Tween で変える
	local function refreshShiki(shikiState: Instance, gun: Gun.Gun, animate: boolean)
		local value = shikiState:GetAttribute(gun)
		local size = UDim2.fromScale(BattleStatus.shikiRatio(if type(value) == "number" then value else nil), 1)
		local fill = gui.sides[gun].fill
		if animate then
			TweenService:Create(fill, GAUGE_TWEEN, { Size = size }):Play()
		else
			fill.Size = size
		end
	end

	-- 渡される PartyState は、続けて届いたときに最新でないことがあるので、最新の写しで決める
	local function refreshVisible()
		local state = PartyClient.get()
		local me = PartyClient.me()
		local visible = BattleStatus.isVisible(
			if state then state.phase else nil,
			me == nil or me.waiting,
			EventSceneController.isPlaying()
		)
		if visible and not gui.screen.Enabled then
			-- 出す前に数え直し、前に出していた残り時間を一瞬でも見せない
			refreshRemaining()
		end
		gui.screen.Enabled = visible
	end

	PartyClient.changed:Connect(refreshVisible)
	EventSceneController.started:Connect(refreshVisible)
	EventSceneController.stopped:Connect(refreshVisible)
	workspace:GetAttributeChangedSignal(Saishutsugeki.HEIRYOKU_ATTRIBUTE):Connect(refreshHeiryoku)
	workspace:GetAttributeChangedSignal(Saishutsugeki.SOLO_SHIBO_ATTRIBUTE):Connect(refreshHeiryoku)
	workspace:GetAttributeChangedSignal(BattleStatus.GUNDAN_SHIKEN_ATTRIBUTE):Connect(refreshSoheiryoku)
	for _, attribute in BattleStatus.SOHEIRYOKU_ATTRIBUTES do
		workspace:GetAttributeChangedSignal(attribute):Connect(refreshSoheiryoku)
	end
	for _, attribute in BattleStatus.SHIKENCHI_ATTRIBUTES do
		workspace:GetAttributeChangedSignal(attribute):Connect(refreshSoheiryoku)
	end
	Ui.onTouchLayoutChanged(function()
		relayout()
	end)
	RunService.Heartbeat:Connect(function()
		if gui.screen.Enabled then
			refreshRemaining()
		end
	end)
	-- 拠点の軍が変わったら、制圧か陥落の効果音を鳴らす。拠点ごとに最後に見た軍を覚えておき、比べる。
	-- 最初に見た軍（出撃で拠点を作ったときと、途中で読み込んだとき）は覚えるだけで鳴らさない。
	-- 拠点の Configuration は決着とロビーへの戻りで消えるので、つないだ接続も一緒に切れる
	local function watchKyoten(kyoten: Instance)
		local known = kyoten:GetAttribute("Gun")
		kyoten:GetAttributeChangedSignal("Gun"):Connect(function()
			local gun = kyoten:GetAttribute("Gun")
			local scene = Sounds.kyotenSceneFor(known, gun, PLAYER_GUN)
			known = gun
			if scene and gui.screen.Enabled then
				SoundPlayer.playUi(scene)
			end
		end)
	end

	-- 士気と拠点の Configuration はサーバーが起動したときに作る。届くまで待つ間も、ほかの画面の起動を止めない
	task.spawn(function()
		local shikiState = ReplicatedStorage:WaitForChild(SHIKI_STATE)
		for _, gun in Gun.list do
			shikiState:GetAttributeChangedSignal(gun):Connect(function()
				refreshShiki(shikiState, gun, true)
			end)
			refreshShiki(shikiState, gun, false)
		end
	end)
	task.spawn(function()
		local kyotenFolder = ReplicatedStorage:WaitForChild(KYOTEN_FOLDER)
		kyotenFolder.ChildAdded:Connect(watchKyoten)
		for _, kyoten in kyotenFolder:GetChildren() do
			watchKyoten(kyoten)
		end
	end)
	refreshSoheiryoku()
	refreshVisible()
end

return BattleStatusController
