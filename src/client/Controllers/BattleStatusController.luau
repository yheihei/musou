--!strict
-- 画面上部の戦況の表示。#182 の共通の意匠（暗い半透明の帯・薄い金属の縁・斜めの切り込み。HudIsho）の横長の帯に、
-- 中央の残り時間、両脇の両軍の総兵力（帳簿が有効な戦闘だけ）と軍全体の士気を出す。
-- 士気は ReplicatedStorage.Shiki（ShikiService が作る Configuration）の Attribute の Mikatagun・Tekigun、
-- 残り時間は workspace の Attribute の BattleDeadline（workspace:GetServerTimeNow の時刻）、
-- 兵力（パーティーの再出撃の残り回数）は workspace の Attribute の Heiryoku、
-- 両軍の総兵力は workspace の Attribute の GundanShiken・SoheiryokuMikatagun・SoheiryokuTekigun（#181 の帳簿が有効な
-- 戦闘の間だけサーバーが置く）から読む。判断と文と枠の中の並べ方は ReplicatedStorage.Shared.BattleStatus にある。
-- ソロの初回死亡敗北が効いている出撃（workspace の Attribute の SoloShibo が true。#109）では、兵力を出さず、代わりの文も
-- 出さない（倒れたら敗北になることは出撃前の画面の出撃の帯で知らせる。#182 の PM判断 10/21）。
-- 兵力差（味方軍 − 敵軍）も出さず、左右の総兵力の実数を比べさせる（差の数は確認用の Attribute に残す）。
--
-- - 出すのは戦闘のフェーズの出撃メンバーだけ。ロビー・イベントシーン・リザルトのフェーズと、待機中の人には出さない
-- - イベントシーンの再生中も隠す。EventSceneController の started・stopped を受け、フェーズと合わせて決める
--   （HUD のように再生の終わりで出し直すと、終了のイベントシーンの後のリザルトで出てしまう）
-- - 2段に組む（BattleStatus.haichiOf）。総兵力がある形（帳簿が有効な戦闘）: 1段目に総兵力・残り時間・総兵力を対置し、
--   2段目の両脇に「士気」と士気のゲージ、2人以上の出撃では2段目の中央に再出撃の兵力（「再出撃 残り N」。総兵力と取り違えない
--   よう「兵力」と書かない）を出す。味方軍は明るい青、敵軍は赤の文字で、左右の位置と色で見分ける（「味方軍」「敵軍」の文字は
--   本人の指定 2026-11-07 で出さない。#182）
-- - 総兵力が無い形（帳簿の無い戦い）: 総兵力は出さない（架空の値を入れない）。1段目に士気の太いゲージと残り時間、2段目に
--   「士気」と、2人以上の出撃では中央に兵力（「兵力 N」）
-- - 枠の内側の余白と項目の間は HUD の間隔の決まり（ReplicatedStorage.Shared.HudKankaku）。総兵力の数を残り時間より大きく出す
-- - 窓口の SetSoheiryoku の総兵力の試験値（workspace の Attribute の SoheiryokuShikenchiMikatagun・
--   SoheiryokuShikenchiTekigun）は、帳簿が有効でない戦闘でだけ総兵力がある形で出し、枠の右下の外側に「試験値」の札を添える
--   （帳簿の値と検証の結果を混ぜない。BattleStatus.hyojiSoheiryokuOf）。札は試験値を出している間だけ出す
-- - 士気のゲージは中央の側を根元にして外へ伸ばし、値が変わったら長さを Tween で変える
-- - 残り時間は、出している間は毎フレーム数え直す
-- - 残り時間はしきい値（Config.luau の BattleStatus 節）以下で黄色、さらに下で赤にする。兵力0は赤で出す
-- - 拠点の軍が変わったら（ReplicatedStorage.Kyoten の拠点ごとの Attribute の Gun）、戦況を出している間だけ、
--   自分の軍の拠点が陥落したときに Kanraku の効果音を本人に鳴らす（判断は ReplicatedStorage.Shared.Sounds の
--   kyotenSceneFor）。出撃で拠点を作ったときと、途中で読み込んだときは鳴らさない。自分の軍（味方軍）が制圧したときの
--   Seiatsu は、ここからでなく、制圧の札「拠点制圧」が画面に出た時に鳴る（#225 の PM判断 2026-11-30・#381）。
--   知らせの札の良報・悪報の音（#138）と同じ音なので、知らせの音の共通の口 HokokuOtoKanri.hyoji に渡して1つの間隔の
--   決まりで鳴らす（拠点の音は1回のまま）
-- - タッチの配置（スマホの戦闘の操作ボタンを出している間と、画面が小さい人の戦闘の画面。Ui.touchLayout の active）では、画面の大きさに合わせて枠ごと縮める（Ui.fitTouchLayout）。
--   縮めても文字が読める下限を下回らないよう、枠の中の文字の大きさと段の組み方を BattleStatus.haichiOf で決め直す
--   （入らなければ上下の余白と段の間から詰め、2段も入らなければ残り時間と中央の文だけを1段に並べる。
--   枠の大きさは変えないので、TouchLayout の配置と固定札の置き場所は変わらない）
-- - 比べる設定の1段案（#182 の監査の 5。workspace の Attribute の JokyoIchidan が true。窓口の SetJokyoIchidan、既定は
--   Config.luau の BattleStatus 節の Ichidan で切）が入っている間は、帳簿の無い戦いのソロ（総兵力も2段目の中央の文も無い
--   出撃）だけ、士気の名前と太いゲージと残り時間を1段に並べ、帯の地と上下の縁の線を並べ方の範囲（BattleStatus の Haichi の
--   obi）まで低くして枠の上端にそろえる。帳簿の有る戦いと2人以上の出撃は今の2段のまま。枠（Panel）の大きさと位置は変えない
-- - テストプレイでの確認用に、文は PlayerGui.BattleStatus.Panel の Remaining・Heiryoku（ソロの初回死亡敗北の間は Visible が
--   false）、総兵力は Mikatagun と Tekigun の Kazu、ゲージは Mikatagun と Tekigun の Gauge.Fill（Size の X の Scale が
--   長さの割合）、士気の名前は Mikatagun と Tekigun の Title、試験値の札は Shikenchi、帯は ObiLeft・ObiRight・SenUe・SenShita
--   で読める。Panel の Attribute の Soheiryoku（総兵力がある形か）・Sa（兵力差の数。画面には出さない）・Shikenchi（総兵力に
--   試験値を出しているか）・Ichidan（1段案で並べているか）でも読める

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BattleStatus = require(ReplicatedStorage.Shared.BattleStatus)
local HokokuOto = require(ReplicatedStorage.Shared.HokokuOto)
local Colors = require(ReplicatedStorage.Shared.Colors)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Saishutsugeki = require(ReplicatedStorage.Shared.Saishutsugeki)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local TouchLayout = require(ReplicatedStorage.Shared.TouchLayout)
local GengoKanri = require(script.Parent.Parent.GengoKanri)
local HokokuOtoKanri = require(script.Parent.Parent.HokokuOtoKanri)
local HudIsho = require(script.Parent.Parent.HudIsho)
local PartyClient = require(script.Parent.Parent.PartyClient)
local Ui = require(script.Parent.Parent.Ui)
local MisebaMa = require(script.Parent.Parent.MisebaMa)
local EventSceneController = require(script.Parent.EventSceneController)

local BattleStatusController = {}

-- 軍全体の士気を複製する Configuration の名前（ShikiService.STATE）
local SHIKI_STATE = "Shiki"
-- 拠点ごとの Configuration を置くフォルダの名前（KyotenService.FOLDER）
local KYOTEN_FOLDER = "Kyoten"
-- 画面の上端（Roblox のトップバーの下）からの余白（ピクセル。トップバーの空きに入らない画面の位置）。PC は
-- TouchLayout.pcJokyoYOf、タッチの配置は TouchLayout.touchJokyoYOf で、入ればトップバーの空きの中へ寄せる（#182 の本人の
-- 指定 2026-11-07）。変えたら TouchLayout の BATTLE_STATUS_TOP も直す。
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

-- 軍ごとの明るい文字の色（名前の札・総兵力の数の下側・士気の名前）。軍の色を白へ寄せて暗い帯の上で読めるようにする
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
	-- 総兵力の数
	kazu: TextLabel,
	-- 士気のゲージの枠と中身、士気の名前
	gauge: Frame,
	fill: Frame,
	title: TextLabel,
}

type Gui = {
	screen: ScreenGui,
	panel: Frame,
	-- 帯の地（左右の半分）と上下の縁の線。1段案だけ枠より低く描く
	obiLeft: Frame,
	obiRight: Frame,
	senUe: Frame,
	senShita: Frame,
	remaining: TextLabel,
	-- 2段目の中央の兵力（2人以上の出撃だけ）
	heiryoku: TextLabel,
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
	-- 総兵力の数は中央の側に寄せる
	local kazu = sideText("Kazu", not left)
	kazu.Font = Ui.Font.Heavy
	HudIsho.kinMoji(kazu, 2, LIGHT[gun])
	-- 士気の名前（「士気」）
	local title = sideText("Title", left)
	title.TextColor3 = LIGHT[gun]
	HudIsho.rinkaku(title, 1.5)
	local frame: Frame = Ui.create("Frame", {
		Name = gun,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, { gauge, kazu, title })
	return { frame = frame, kazu = kazu, gauge = gauge, fill = fill, title = title }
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
	local heiryoku = centerText("Heiryoku", Ui.Font.Bold)
	heiryoku.Text = BattleStatus.heiryokuText(nil)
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
	-- 暗い半透明の帯。真ん中を濃く、両端へ薄れる。文字とゲージの下に描く
	local obiLeft = HudIsho.obi({
		Name = "ObiLeft",
		Size = UDim2.fromScale(0.5, 1),
		ZIndex = 0,
	}, OBI_TRANSPARENCY, "Left")
	local obiRight = HudIsho.obi({
		Name = "ObiRight",
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromScale(0.5, 1),
		ZIndex = 0,
	}, OBI_TRANSPARENCY, "Right")
	local senUe = sen("SenUe", 0)
	local senShita = sen("SenShita", BattleStatus.PANEL_HEIGHT - 1)
	local children: { Instance } = {
		obiLeft,
		obiRight,
		senUe,
		senShita,
		remaining,
		heiryoku,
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
	-- PC はトップバーの空きの中へ寄せる（入らない窓はトップバーの下）
	-- タッチの配置も、縮めた枠がトップバーの空きに入ればその中へ寄せる（スマホは #182 の PM判断 2026-11-18、タブレットは
	-- #221 の PM判断 2026-12-01 で同じ式にそろえた。入らなければトップバーの下のまま）
	local refreshPanel = Ui.fitTouchLayout(panel, nil, nil, nil, function()
		return UDim2.new(0.5, 0, 0, TouchLayout.pcJokyoYOf(Ui.realSafeAreaSize().X, Ui.topbar()))
	end, function(scale: number): UDim2?
		local y = TouchLayout.touchJokyoYOf(Ui.safeAreaSize().X, scale, Ui.touchTopbar(Ui.safeAreaYohakuX()))
		return UDim2.new(0.5, 0, 0, y)
	end)
	Ui.onSafeAreaChanged(refreshPanel)
	Ui.onTopbarChanged(refreshPanel)
	return {
		screen = screen,
		panel = panel,
		obiLeft = obiLeft,
		obiRight = obiRight,
		senUe = senUe,
		senShita = senShita,
		remaining = remaining,
		heiryoku = heiryoku,
		shikenchi = shikenchi,
		sides = sides,
		kirikomi = kirikomi,
	}
end

-- 並べ方の項目1つを部品に当てる。文字の部品には文字の大きさ（と、選んだ書き方の文）も当てる
local function place(object: GuiObject, item: BattleStatus.Koumoku)
	object.Position = UDim2.fromOffset(item.x, item.y)
	object.Size = UDim2.fromOffset(item.width, item.height)
	object.Visible = item.visible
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
	-- 今の両軍の総兵力（帳簿の無い戦いでは nil）とそれが窓口の試験値か、2段目の中央の文（ソロの初回死亡敗北が効いている
	-- 出撃では nil）
	local soheiryoku: BattleStatus.Soheiryoku? = nil
	local shikenchi = false
	local subText: string? = BattleStatus.heiryokuText(nil)

	-- 枠の中の並べ方を、今の倍率・文・総兵力で決め直して当てる
	local function relayout()
		local layout = Ui.touchLayout()
		local haichi = BattleStatus.haichiOf({
			scale = if layout.active then layout.scale else 1,
			remaining = shownRemaining,
			sub = subText,
			soheiryoku = soheiryoku,
			shikenchi = shikenchi,
			shikenchiShita = not layout.active,
			ichidanAn = workspace:GetAttribute(BattleStatus.ICHIDAN_ATTRIBUTE) == true,
		})
		-- 帯の地と上下の縁の線は、並べ方の帯の範囲に描く（1段案だけ低い。枠の大きさと位置は変えない）
		local obi = haichi.obi
		gui.obiLeft.Position = UDim2.fromOffset(0, obi.y)
		gui.obiLeft.Size = UDim2.new(0.5, 0, 0, obi.height)
		gui.obiRight.Position = UDim2.new(0.5, 0, 0, obi.y)
		gui.obiRight.Size = UDim2.new(0.5, 0, 0, obi.height)
		gui.senUe.Position = UDim2.fromOffset(0, obi.y)
		gui.senShita.Position = UDim2.fromOffset(0, obi.y + obi.height - 1)
		place(gui.remaining, haichi.remaining)
		place(gui.heiryoku, haichi.sub)
		place(gui.shikenchi, haichi.shikenchi)
		for gun, view in gui.sides do
			local left = gun == "Mikatagun"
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
		gui.panel:SetAttribute("Ichidan", haichi.ichidanAn)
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
		-- ソロの初回死亡敗北が効いている出撃では、兵力（再出撃の残り回数）も代わりの文も出さない（2段目の中央を空ける）
		local shows = BattleStatus.showsHeiryoku(workspace:GetAttribute(Saishutsugeki.SOLO_SHIBO_ATTRIBUTE) == true)
		local value = workspace:GetAttribute(Saishutsugeki.HEIRYOKU_ATTRIBUTE)
		local heiryoku = if type(value) == "number" then value else nil
		local emphasis = BattleStatus.heiryokuEmphasis(heiryoku)
		-- 総兵力を出している間は「兵力」と書かず「再出撃 残り N」と書く（総兵力と取り違えさせない）
		gui.heiryoku.Text = BattleStatus.heiryokuLabelText(heiryoku, soheiryoku ~= nil)
		gui.heiryoku.TextColor3 = EMPHASIS_COLORS[emphasis]
		gui.heiryoku.Font = if emphasis == "None" then Ui.Font.Bold else Ui.Font.Heavy
		subText = if shows then gui.heiryoku.Text else nil
		relayout()
	end

	-- 両軍の総兵力。帳簿の無い戦いでは出さない（窓口の試験値があれば、札を添えて出す）。兵力差は画面に出さず、
	-- 確認用の Attribute（Panel の Sa）にだけ書く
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
			gui.panel:SetAttribute("Sa", BattleStatus.saOf(current))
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
			EventSceneController.isPlaying() or MisebaMa.isChu()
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
	MisebaMa.changed:Connect(refreshVisible)
	workspace:GetAttributeChangedSignal(Saishutsugeki.HEIRYOKU_ATTRIBUTE):Connect(refreshHeiryoku)
	workspace:GetAttributeChangedSignal(Saishutsugeki.SOLO_SHIBO_ATTRIBUTE):Connect(refreshHeiryoku)
	workspace:GetAttributeChangedSignal(BattleStatus.GUNDAN_SHIKEN_ATTRIBUTE):Connect(refreshSoheiryoku)
	for _, attribute in BattleStatus.SOHEIRYOKU_ATTRIBUTES do
		workspace:GetAttributeChangedSignal(attribute):Connect(refreshSoheiryoku)
	end
	for _, attribute in BattleStatus.SHIKENCHI_ATTRIBUTES do
		workspace:GetAttributeChangedSignal(attribute):Connect(refreshSoheiryoku)
	end
	-- 言語が変わったら、数と兵力と士気の名前を引き直して並べ直す（#392）
	GengoKanri.onKawatta(refreshSoheiryoku)
	-- 比べる設定の1段案を切り替えたら、すぐ並べ直す
	workspace:GetAttributeChangedSignal(BattleStatus.ICHIDAN_ATTRIBUTE):Connect(relayout)
	Ui.onTouchLayoutChanged(function()
		relayout()
	end)
	RunService.Heartbeat:Connect(function()
		if gui.screen.Enabled then
			refreshRemaining()
		end
	end)
	-- 拠点の軍が変わったら、陥落の効果音を鳴らす（制圧の音は制圧の札から。#225）。拠点ごとに最後に見た軍を覚えておき、比べる。
	-- 最初に見た軍（出撃で拠点を作ったときと、途中で読み込んだとき）は覚えるだけで鳴らさない。陥落には札が無く、戦況と
	-- ミニマップの拠点の色が替わったこの時が画面に出た時なので、ここから知らせの音の共通の口へ渡す（#381）。鳴らすかは
	-- HokokuOto.hyojiOf が、知らせの札の良報・悪報の音と合わせて決める（戦況を出していない間は鳴らさない）。
	-- 拠点の Configuration は決着とロビーへの戻りで消えるので、つないだ接続も一緒に切れる
	local function watchKyoten(kyoten: Instance)
		local known = kyoten:GetAttribute("Gun")
		kyoten:GetAttributeChangedSignal("Gun"):Connect(function()
			local gun = kyoten:GetAttribute("Gun")
			local before = known
			known = gun
			local oto = HokokuOto.otoKyoten(before, gun, "Mikatagun")
			if oto then
				HokokuOtoKanri.hyoji(oto, gui.screen.Enabled)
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
