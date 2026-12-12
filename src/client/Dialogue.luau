--!strict
-- イベントシーンの会話窓。話者・表情・台詞を say に渡すと、画面の下に顔グラフィックと名前と台詞を出し、
-- 1文字ずつ表示して、表示時間がたったら戻る。全員が同じ進行で見るよう、ボタンでなく時間で送る。
-- 送りの速さと表示時間は Config.luau の Serifu 節にあり、秒数の計算は ReplicatedStorage.Shared.Serifu が持つ。
--
-- - 話者はキャラクター ID。名前はキャラクターの名前（Characters.nameOf。今の言語）で、定義に無ければ渡した文字列をそのまま名前にする
-- - 文は、呼ぶ側が今の言語の表から引いて渡す（EventScenes.hyojiOf。#393）。台本の行は、表示時間 byo に台本の文（日本語）の
--   長さで決めた秒（Serifu.lineTime）を渡す（言語で進行を変えない。全員が同じ時刻に次の台詞へ進む）
-- - 顔は顔グラフィックの登録表（KaoGraphic）から引く。登録の無い話者は顔の枠を出さず、台詞を左へ広げる
-- - 長い台詞は折り返し、枠に収まらなければ文字を小さくする（TEXT_SIZE_MIN まで）
-- - say を続けて呼ぶと、前の台詞を打ち切って新しい台詞を出す
-- - ue を渡した say（決着の演出の中の勝利の会話。KetchakuController）は、戦闘画面と通常のカメラのまま流すので、画面の下の窓で
--   なく、戦闘中の台詞と同じ場所に同じ大きさの文字で出す（KaiwaMado。#126 の PM判断 2026-11-10 18:04）。場所は戦闘中の台詞と
--   同じ足元の帯＝下の真ん中（本人 2026-11-30「撃破したとき、右上にも中央下にも情報がでる」「中央下に統一してほしい」。
--   11-10 の「上部の会話の枠」から替えた）。帯にできない PC の狭い窓だけ、今までの上部の会話の枠（上部の戦況の帯の下・
--   ミニマップの左。右上のスキップのボタンに掛かる画面ではその下）。
--   1文字ずつの表示と表示時間は下の窓と同じ。下の窓は専用のカメラのイベントシーン（EventSceneController）だけが使う。
--   スマホの小さい枠に収まらず分けた文（KaiwaMado）は、同じ表示時間を部分の文字の数で分け、部分ごとに1文字ずつ出して送る
--   （台本の秒数は変えない。#125・#126 の PM判断 2026-11-12 17:21）。
--   上の枠と下の窓は同時に出さない。確かめる用に ScreenGui（PlayerGui.Dialogue）の Attribute の Ichi に、出している場所
--   （Ue・Shita。閉じたら空文字）を書く
-- - 小さい画面（スマホ横画面。Ui.isSmallScreen）では、窓を安全な範囲の下に幅いっぱいで置き、高さと顔を詰める
--   （Config.luau の SmallScreen 節の DialogueHeight と DialogueFaceSize。ReplicatedStorage.Shared.SmallScreen の dialogueOf）。
--   文字は縮めずに使い、台詞は大きい画面と同じく TEXT_SIZE_MIN（読める下限の 12 より大きい）までしか小さくしない

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")

local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local KaoGraphic = require(ReplicatedStorage.Shared.KaoGraphic)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local Serifu = require(ReplicatedStorage.Shared.Serifu)
local SmallScreen = require(ReplicatedStorage.Shared.SmallScreen)
local KaiwaMado = require(script.Parent.KaiwaMado)
local KaoSakiyomi = require(script.Parent.KaoSakiyomi)
local Ui = require(script.Parent.Ui)

local Dialogue = {}

-- 窓の大きさと顔の大きさ（ピクセル）
local WINDOW_HEIGHT = 168
local WINDOW_MAX_WIDTH = 920
local FACE_SIZE = 148
local PADDING = 12
-- 顔の枠の黒い地の透け具合（画像を読み終えるまでは出さない。KaoSakiyomi.ji）
local KAO_JI_TOMEI = 0.5
local NAME_HEIGHT = 30
-- 台詞の文字の大きさの上限と下限。収まらなければ上限から2ずつ小さくする
local TEXT_SIZE_MAX = Ui.TextSize.Large
local TEXT_SIZE_MIN = 14

type Gui = {
	screen: ScreenGui,
	window: Frame,
	-- 窓の大きさの上限
	constraint: UISizeConstraint,
	face: ImageLabel,
	name: TextLabel,
	text: TextLabel,
	-- 画面の上部の会話の枠（ue の say で使う）
	ue: KaiwaMado.Mado,
}

local gui: Gui? = nil
-- 上部の枠に台詞を出しているか（画面の配置が変わったときに置き直す）
local ueIma = false
-- 今出している台詞の番号。say を続けて呼んだら前の台詞を打ち切るのに使う
local current = 0

local function build(): Gui
	local face = Ui.create("ImageLabel", {
		Name = "Face",
		Position = UDim2.fromOffset(PADDING, (WINDOW_HEIGHT - FACE_SIZE) / 2),
		Size = UDim2.fromOffset(FACE_SIZE, FACE_SIZE),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = KAO_JI_TOMEI,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 8) }),
	})
	local name = Ui.text({
		Name = "SpeakerName",
		Size = UDim2.new(1, 0, 0, NAME_HEIGHT),
		Font = Ui.Font.Heavy,
		TextSize = Ui.TextSize.Large,
		TextColor3 = Ui.Color.Accent,
	})
	local text = Ui.text({
		Name = "Line",
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextSize = TEXT_SIZE_MAX,
		Font = Ui.Font.Body,
	})
	local constraint = Ui.create("UISizeConstraint", { MaxSize = Vector2.new(WINDOW_MAX_WIDTH, WINDOW_HEIGHT) })
	local window = Ui.create("Frame", {
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.new(0.8, 0, 0, WINDOW_HEIGHT),
		BackgroundColor3 = Ui.Color.Panel,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 10) }),
		Ui.create("UIStroke", { Color = Ui.Color.Accent, Thickness = 2 }),
		constraint,
		face,
		name,
		text,
	})
	-- 勝利の会話も、戦闘中の台詞と同じ足元の帯（下の真ん中）に出す（本人 2026-11-30「中央下に統一してほしい」）
	local ue = KaiwaMado.new(true)
	local screen = Ui.screenGui("Dialogue", Ui.Layer.Dialogue, { window, ue.panel })
	screen.Enabled = false
	-- 画面の大きさ・タッチの配置が変わったら、上部の枠に出している台詞を新しい置き場所に置き直す（文字の進み方はそのまま）
	KaiwaMado.onHaichiChanged(function()
		if ueIma and KaiwaMado.isDashiteiru(ue) then
			local mieru = ue.text.MaxVisibleGraphemes
			KaiwaMado.okinaosu(ue)
			ue.text.MaxVisibleGraphemes = mieru
		end
	end)
	return {
		screen = screen,
		window = window :: Frame,
		constraint = constraint :: UISizeConstraint,
		face = face :: ImageLabel,
		name = name,
		text = text,
		ue = ue,
	}
end

local function getGui(): Gui
	if not gui then
		gui = build()
	end
	return gui :: Gui
end

-- 窓の位置と大きさを画面の大きさに合わせ、窓の高さと顔の一辺を返す。
-- 小さい画面では安全な範囲の下に幅いっぱいで置き、高さと顔を詰める。大きい画面では画面の下の中央に置く
local function place(view: Gui): (number, number)
	if Ui.isSmallScreen() then
		local size = Ui.safeAreaSize()
		local rect = SmallScreen.dialogueOf(size.X, size.Y, WINDOW_MAX_WIDTH)
		view.window.AnchorPoint = Vector2.zero
		view.window.Position = UDim2.fromOffset(rect.x, rect.y)
		view.window.Size = UDim2.fromOffset(rect.width, rect.height)
		view.constraint.MaxSize = Vector2.new(WINDOW_MAX_WIDTH, rect.height)
		return rect.height, Config.SmallScreen.DialogueFaceSize
	end
	view.window.AnchorPoint = Vector2.new(0.5, 1)
	view.window.Position = UDim2.new(0.5, 0, 1, -24)
	view.window.Size = UDim2.new(0.8, 0, 0, WINDOW_HEIGHT)
	view.constraint.MaxSize = Vector2.new(WINDOW_MAX_WIDTH, WINDOW_HEIGHT)
	return WINDOW_HEIGHT, FACE_SIZE
end

-- 顔の有無で、名前と台詞の左端を決める。windowHeight は窓の高さ、faceSize は顔の一辺
local function layout(view: Gui, hasFace: boolean, windowHeight: number, faceSize: number)
	local left = if hasFace then PADDING * 2 + faceSize else PADDING * 2
	view.face.Position = UDim2.fromOffset(PADDING, (windowHeight - faceSize) / 2)
	view.face.Size = UDim2.fromOffset(faceSize, faceSize)
	view.face.Visible = hasFace
	view.name.Position = UDim2.fromOffset(left, PADDING)
	view.name.Size = UDim2.new(1, -(left + PADDING * 2), 0, NAME_HEIGHT)
	view.text.Position = UDim2.fromOffset(left, PADDING + NAME_HEIGHT + 4)
	view.text.Size = UDim2.new(1, -(left + PADDING * 2), 1, -(PADDING * 2 + NAME_HEIGHT + 4))
end

-- 台詞が枠に収まる文字の大きさ。上限から2ずつ小さくし、下限でも収まらなければ下限にする
local function fitTextSize(label: TextLabel, text: string): number
	local width = label.AbsoluteSize.X
	local height = label.AbsoluteSize.Y
	if width <= 0 or height <= 0 then
		return TEXT_SIZE_MAX
	end
	local size = TEXT_SIZE_MAX
	while size > TEXT_SIZE_MIN do
		local bounds = TextService:GetTextSize(text, size, label.Font, Vector2.new(width, math.huge))
		if bounds.Y <= height then
			break
		end
		size -= 2
	end
	return size
end

-- 部品 label に出した文 text を1文字ずつ表示して、出し始めから byo 秒たったら戻る（その間は待つ）。token は say の番号で、
-- 次の say か close で打ち切られたら false を返す
local function nagasu(label: TextLabel, text: string, byo: number, token: number): boolean
	local count = Serifu.length(text)
	local typing = math.min(Serifu.typingTime(text), byo)
	local started = os.clock()
	label.MaxVisibleGraphemes = 0
	while token == current do
		local elapsed = os.clock() - started
		if elapsed >= typing then
			break
		end
		label.MaxVisibleGraphemes = math.floor(elapsed / typing * count)
		RunService.Heartbeat:Wait()
	end
	if token ~= current then
		return false
	end
	label.MaxVisibleGraphemes = -1
	local holdUntil = started + byo
	while token == current and os.clock() < holdUntil do
		RunService.Heartbeat:Wait()
	end
	return token == current
end

-- 会話窓に台詞を出し、1文字ずつ表示して、表示時間がたったら戻る（その間は待つ）。
-- 戻った後も窓は残る。閉じるのは close。ue を渡すと、画面の下の窓でなく画面の上部の会話の枠に出す。
-- byo は表示時間（秒）。省くと line の長さで決める（Serifu.lineTime）
function Dialogue.say(speaker: string, hyojo: RemoteSchema.Hyojo, line: string, ue: boolean?, byo: number?)
	current += 1
	local token = current
	local view = getGui()
	local image = KaoGraphic.imageOf(speaker, hyojo)
	local name = Characters.nameOf(speaker)
	local zentai = byo or Serifu.lineTime(line)
	-- 1文字ずつ出す本文の部品
	local label: TextLabel
	if ue then
		view.window.Visible = false
		ueIma = true
		KaiwaMado.dasu(view.ue, speaker, name, hyojo, line, true)
		label = view.ue.text
		label.MaxVisibleGraphemes = 0
		view.screen:SetAttribute("Ichi", "Ue")
		view.screen.Enabled = true
		-- 枠に収まらず分けた文は、表示時間を部分の文字の数で分けて、部分ごとに1文字ずつ出す（分けていなければ1回で終わる）
		while nagasu(label, KaiwaMado.bunOf(view.ue), KaiwaMado.jikanOf(view.ue, zentai), token) do
			if not KaiwaMado.susumeru(view.ue) then
				break
			end
			label.MaxVisibleGraphemes = 0
		end
		return
	else
		ueIma = false
		KaiwaMado.kesu(view.ue)
		view.window.Visible = true
		view.name.Text = name
		view.face.Image = image or ""
		KaoSakiyomi.ji(view.face, KAO_JI_TOMEI)
		local windowHeight, faceSize = place(view)
		layout(view, image ~= nil, windowHeight, faceSize)
		view.screen:SetAttribute("Ichi", "Shita")
		view.screen.Enabled = true
		view.text.Text = line
		-- 位置と大きさが決まってから文字の大きさを合わせる
		RunService.Heartbeat:Wait()
		if token ~= current then
			return
		end
		view.text.TextSize = fitTextSize(view.text, line)
		label = view.text
	end

	nagasu(label, line, zentai, token)
end

-- 会話窓を閉じる。出している途中の台詞は打ち切る
function Dialogue.close()
	current += 1
	ueIma = false
	if gui then
		KaiwaMado.kesu(gui.ue)
		gui.screen.Enabled = false
		gui.screen:SetAttribute("Ichi", "")
	end
end

-- 会話窓を出しているか
function Dialogue.isOpen(): boolean
	return gui ~= nil and gui.screen.Enabled
end

return Dialogue
