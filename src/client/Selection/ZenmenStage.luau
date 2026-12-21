--!strict
-- 出撃前の画面の全画面の配置（#185）の、ストーリーとステージの欄。
-- 上に 4 つのクランのストーリー（押すと Remotes.SelectStory）、下に画面に出しているストーリー（選んでいるストーリー、
-- 無ければリーダーが開放した最初のストーリー。SelectionRules.shownStory）のステージの札を番号順に並べる（Remotes.SelectStage）。
-- 選べるのはリーダーだけで、リーダーが開放したステージのあるストーリーと、開放済みのステージに限る。判定はサーバーが行う
-- （押したら SelectionRules をクライアントでも呼び、選べなければ送らずに理由を出す）。
--
-- - 選んだストーリーとステージは、金の太枠と塗りと印（ZenmenKit.mark）で見せる。「選択中」の字は出さない
-- - ステージは、絵が主役の札を 1 枚ずつ送って見せる（#159。並びは Stages.sentakuOf、置き場所は SentakuZenmen.meguriOf）。
--   絵は 16:9 のまま切らずに出し、Roblox の画像を読み込めるまでは影絵で代用する（StageEyecatch）
-- - 札に出す絵・名前・押して選ぶステージ・Attribute の Hyoji は、出しているステージの ID 1 つから引く（食い違わせない）。
--   リーダーが送ると、選べるステージならそのまま SelectStage を送る（出している札 = 出撃先）。リーダーでない人には
--   送るボタンを出さず、リーダーの選んだステージを出す
-- - 送るのは、絵の左右の端の前へ・次へ（マウスとタッチ）、札の上の左右のスワイプ（タッチ）、L1・R1（ゲームパッド。
--   前へ・次へにボタンの絵を出す）。端では止まり、送れない向きのボタンは出さない。何枚目かは点で見せる
-- - 開放していないステージと配置が準備中のステージは、絵を暗くして錠と「未開放」「準備中」を重ねる。ストーリーも同じ字を添える
-- - 試験用ステージは並べない（2026-12-17）。選べる試験用ステージ（Stages の shikenSentaku。#586）だけ、Studio で並ぶ
--   （Stages.sentakuOf）
-- - リーダーでない人には、見出しの下に「人数とステージはリーダーの ○○ が決める」の 1 行。進行の保存が全部失敗している間は、
--   同じ行にその旨を出す（Progress.HOZON_SHIPPAI_TEXT）
-- - ゲームパッドの段は Story・Stage。リーダーには画面に出しているストーリーを選び、リーダー以外にはこの欄を飛ばす。
--   ストーリーを決めたらステージへ、ステージを決めたらキャラクターの欄へ進める（#131）。タブの配置で隠れている間も段は
--   消さない（画面が、選ぶ前にタブを切り替える）

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Characters = require(ReplicatedStorage.Shared.Characters)
local PanelYohaku = require(ReplicatedStorage.Shared.PanelYohaku)
local Progress = require(ReplicatedStorage.Shared.Progress)
local Moji = require(ReplicatedStorage.Shared.Moji)
local RejectMessage = require(ReplicatedStorage.Shared.RejectMessage)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local SelectionRules = require(ReplicatedStorage.Shared.SelectionRules)
local SentakuZenmen = require(ReplicatedStorage.Shared.SentakuZenmen)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Stages = require(ReplicatedStorage.Shared.Stages)
local Ui = require(script.Parent.Parent.Ui)
local SectionKit = require(script.Parent.SectionKit)
local ZenmenKit = require(script.Parent.ZenmenKit)
local StageEyecatch = require(script.Parent.StageEyecatch)

local ZenmenStage = {}

-- 暗くしたストーリーとステージに添える字。選べない理由（SelectionRules.checkStoryId・checkStageId）で引く
local CLOSED_LABELS: { [string]: string } = Moji.hyoOf({
	StoryNotReady = "Selection.Stage.Closed.StoryNotReady",
	StoryLocked = "Selection.Stage.Closed.StoryLocked",
	StageLocked = "Selection.Stage.Closed.StageLocked",
	StageNotReady = "Selection.Stage.Closed.StageNotReady",
})

-- 札の地と、画の場所の塗り
local FUDA_JI = Color3.fromRGB(22, 22, 22)
local GAZO_UE = Color3.fromRGB(58, 52, 44)
local GAZO_SHITA = Color3.fromRGB(30, 27, 23)
-- 名前の帯の中の「第Nステージ」の行の高さ、名前の行の高さ（絵の下の帯と、絵の右の帯。右の帯は長い名前を 2 行に折る）
local ORD_TAKASA = 20
local TTL_TAKASA = 38
local TTL_TAKASA_YOKO = 44
-- 絵の下の帯の名前の文字の大きさ
local TTL_MOJI = 30
-- 試験用ステージの名前の上の行（文字の表のキー）
local SHIKEN_ORD = "SelectionV2.Stage.ShikenOrd"
-- 何枚目かの点の直径と間
local TEN = 8
local TEN_AIDA = 6
-- L1・R1 で送る割り当ての名前
local OKURI_ACTION = "SentakuStageOkuri"

type Story = {
	clan: Characters.ClanId,
	button: TextButton,
	name: TextLabel,
	status: TextLabel,
	stroke: UIStroke,
}

-- 前へ・次へ。yama は山形の印、glyph はゲームパッドの L1・R1 の札（白い丸に L・R の文字）
type Okuri = {
	button: TextButton,
	yama: Frame,
	glyph: TextLabel,
	keyCode: Enum.KeyCode,
}

-- 1 枚ずつ送って見せる札
type Fuda = {
	button: TextButton,
	stroke: UIStroke,
	gazo: Frame,
	-- ステージの ID → 絵。出しているステージのものだけ見せる。絵の無いステージは画の場所の塗りのまま
	arts: { [string]: Frame },
	kurai: Frame,
	cap: Frame,
	ord: TextLabel,
	ttl: TextLabel,
	seigen: UITextSizeConstraint,
	mark: Frame,
	toji: Frame,
	tojiMoji: TextLabel,
	mae: Okuri,
	tsugi: Okuri,
	ten: Frame,
	tens: { Frame },
}

local function buildStory(clan: Characters.ClanId, onPress: (Characters.ClanId) -> ()): Story
	local button = Ui.button({
		Name = clan,
		Text = "",
	})
	local name = Ui.text({
		Name = "ClanName",
		Font = Ui.Font.Bold,
		TextXAlignment = Enum.TextXAlignment.Center,
		MojiBun = function(): string
			return Characters.clanNameOf(clan)
		end,
		Parent = button,
	})
	local status = Ui.text({
		Name = "Status",
		Font = Ui.Font.Bold,
		TextSize = Ui.TextSize.Small,
		TextColor3 = ZenmenKit.USUI,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "",
		Visible = false,
		Parent = button,
	})
	button.Activated:Connect(function()
		onPress(clan)
	end)
	return {
		clan = clan,
		button = button,
		name = name,
		status = status,
		stroke = button:FindFirstChildOfClass("UIStroke") :: UIStroke,
	}
end

-- 前へ・次へのボタン。muki は 1 なら次へ（右向きの山形）、-1 なら前へ
local function buildOkuri(name: string, muki: number, keyCode: Enum.KeyCode, onPress: () -> ()): Okuri
	local function sen(y: number, kaiten: number): Frame
		return Ui.create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, muki, 0.5, y),
			Size = UDim2.fromOffset(3, 14),
			Rotation = kaiten,
			BackgroundColor3 = Ui.Color.Text,
			BorderSizePixel = 0,
		})
	end
	local yama: Frame = Ui.create("Frame", {
		Name = "Yama",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, { sen(-4, -45 * muki), sen(4, 45 * muki) })
	-- ボタンの絵（LB・RB）ではなく L・R の文字で見せる（本人の指示 2026-12-17）
	local glyph: TextLabel = Ui.create("TextLabel", {
		Name = "Glyph",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(28, 28),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Text = if muki < 0 then "L" else "R",
		TextColor3 = Color3.new(0, 0, 0),
		TextSize = 18,
		Font = Ui.Font.Bold,
		Visible = false,
	}, { Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	local button = Ui.button({
		Name = name,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.3,
		Text = "",
		-- ゲームパッドは L1・R1 で送るので、選ぶボタンにはしない
		Selectable = false,
		ZIndex = 3,
		Visible = false,
	})
	local kado = button:FindFirstChildOfClass("UICorner")
	if kado then
		kado.CornerRadius = UDim.new(0.5, 0)
	end
	yama.Parent = button
	glyph.Parent = button
	button.Activated:Connect(onPress)
	return { button = button, yama = yama, glyph = glyph, keyCode = keyCode }
end

-- ゲームパッドの間は、前へ・次へに L・R の札を出す。ほかは山形
local function okuriHyoji(okuri: Okuri)
	local pad = Ui.inputKind() == "Gamepad"
	okuri.glyph.Visible = pad
	okuri.yama.Visible = not pad
end

-- 送って見せる札。stages は絵を持たせるステージ（全部のストーリーの、送って見せるステージ）、kazu は点の数の上限
local function buildFuda(stages: { Stages.Stage }, kazu: number, onPress: () -> (), onOkuru: (muki: number) -> ()): Fuda
	local button = Ui.button({
		Name = "Fuda",
		BackgroundColor3 = FUDA_JI,
		BackgroundTransparency = 0,
		Text = "",
		Visible = false,
	})
	local gazo: Frame = Ui.create("Frame", {
		Name = "Gazo",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = button,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 6) }),
		Ui.create("UIGradient", { Rotation = 90, Color = ColorSequence.new(GAZO_UE, GAZO_SHITA) }),
	})
	local arts: { [string]: Frame } = {}
	for _, stage in stages do
		if stage.eyecatch and not arts[stage.id] then
			local art: Frame = Ui.create("Frame", {
				Name = "Eyecatch_" .. stage.id,
				Size = UDim2.fromScale(1, 1),
				BorderSizePixel = 0,
				ClipsDescendants = true,
				Visible = false,
				Parent = gazo,
			})
			StageEyecatch.add(art, stage.eyecatch)
			arts[stage.id] = art
		end
	end
	-- 開放していないステージと準備中のステージの絵に掛ける暗さ
	local kurai: Frame = Ui.create("Frame", {
		Name = "Kurai",
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Visible = false,
		Parent = gazo,
	})
	local ord = Ui.text({
		Name = "Ord",
		TextSize = Ui.TextSize.Small,
		TextColor3 = Ui.Color.Accent,
		Text = "",
	})
	-- 名前は帯の幅に合わせて縮める（長い名前を切らない）
	local ttl = Ui.text({
		Name = "StageName",
		Font = Ui.Font.Heavy,
		TextScaled = true,
		Text = "",
	})
	local seigen: UITextSizeConstraint = Ui.create("UITextSizeConstraint", {
		MinTextSize = Ui.TextSize.Small,
		MaxTextSize = TTL_MOJI,
		Parent = ttl,
	})
	local mark = ZenmenKit.mark()
	local cap: Frame = Ui.create("Frame", {
		Name = "Cap",
		BackgroundColor3 = FUDA_JI,
		BorderSizePixel = 0,
		Parent = button,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 6) }),
		ord,
		ttl,
		mark,
	})
	local jo = ZenmenKit.jo(Ui.Color.Text)
	jo.Position = UDim2.fromOffset(8, 4)
	local tojiMoji = Ui.text({
		Name = "Moji",
		Position = UDim2.fromOffset(32, 0),
		Size = UDim2.new(1, -40, 1, 0),
		Font = Ui.Font.Bold,
		TextSize = Ui.TextSize.Small,
		Text = "",
	})
	local toji: Frame = Ui.create("Frame", {
		Name = "Toji",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(104, 28),
		ZIndex = 2,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.28,
		BorderSizePixel = 0,
		Visible = false,
		Parent = button,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		Ui.create("UIStroke", { Color = ZenmenKit.USUI, Thickness = 1 }),
		jo,
		tojiMoji,
	})
	local ten: Frame = Ui.create("Frame", {
		Name = "Ten",
		BackgroundTransparency = 1,
		ZIndex = 3,
	})
	local tens: { Frame } = {}
	for index = 1, kazu do
		tens[index] = Ui.create("Frame", {
			Name = tostring(index),
			Size = UDim2.fromOffset(TEN, TEN),
			BorderSizePixel = 0,
			Visible = false,
			Parent = ten,
		}, { Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	end
	button.Activated:Connect(onPress)
	-- タッチは、札の上の左右のスワイプでも送る（左へ払うと次へ）
	button.TouchSwipe:Connect(function(direction: Enum.SwipeDirection)
		if direction == Enum.SwipeDirection.Left then
			onOkuru(1)
		elseif direction == Enum.SwipeDirection.Right then
			onOkuru(-1)
		end
	end)
	return {
		button = button,
		stroke = button:FindFirstChildOfClass("UIStroke") :: UIStroke,
		gazo = gazo,
		arts = arts,
		kurai = kurai,
		cap = cap,
		ord = ord,
		ttl = ttl,
		seigen = seigen,
		mark = mark,
		toji = toji,
		tojiMoji = tojiMoji,
		mae = buildOkuri("Mae", -1, Enum.KeyCode.ButtonL1, function()
			onOkuru(-1)
		end),
		tsugi = buildOkuri("Tsugi", 1, Enum.KeyCode.ButtonR1, function()
			onOkuru(1)
		end),
		ten = ten,
		tens = tens,
	}
end

-- 札と、前へ・次へと、点の行を置く。kazu は点の数（送って見せるステージの数）
local function okuFuda(fuda: Fuda, m: SentakuZenmen.Meguri, kazu: number)
	ZenmenKit.oku(fuda.button, m.fuda)
	ZenmenKit.oku(fuda.gazo, m.gazo)
	ZenmenKit.oku(fuda.cap, m.cap)
	ZenmenKit.oku(fuda.mae.button, m.mae)
	ZenmenKit.oku(fuda.tsugi.button, m.tsugi)
	ZenmenKit.oku(fuda.ten, m.ten)
	fuda.toji.Position = UDim2.fromOffset(m.gazo.x + m.gazo.width / 2, m.gazo.y + m.gazo.height / 2)
	local narabi = kazu * TEN + math.max(kazu - 1, 0) * TEN_AIDA
	local hidari = if m.yoko then 0 else (m.ten.width - narabi) / 2
	for index, dot in fuda.tens do
		dot.Position = UDim2.fromOffset(hidari + (index - 1) * (TEN + TEN_AIDA), 0)
	end
	if m.yoko then
		-- 絵の右の帯。名前は下に寄せ、印は右上（点の行の右）
		fuda.ord.AnchorPoint = Vector2.new(0, 1)
		fuda.ord.Position = UDim2.new(0, 14, 1, -(10 + TTL_TAKASA_YOKO + 2))
		fuda.ord.Size = UDim2.new(1, -28, 0, ORD_TAKASA)
		fuda.ttl.AnchorPoint = Vector2.new(0, 1)
		fuda.ttl.Position = UDim2.new(0, 14, 1, -10)
		fuda.ttl.Size = UDim2.new(1, -28, 0, TTL_TAKASA_YOKO)
		fuda.ttl.TextYAlignment = Enum.TextYAlignment.Bottom
		fuda.seigen.MaxTextSize = Ui.TextSize.Large
		fuda.mark.AnchorPoint = Vector2.new(1, 0)
		fuda.mark.Position = UDim2.new(1, -10, 0, 8)
		return
	end
	-- 絵の下の帯。上下の余白は、先頭の「第Nステージ」の字の上と、末尾の名前の字の下の空きを引いて、見た目でそろえる（panel-padding）
	local x = 14
	local ue = PanelYohaku.jogeOf(
		(m.cap.height - ORD_TAKASA - TTL_TAKASA) / 2,
		PanelYohaku.jiUeOf(ORD_TAKASA, Ui.TextSize.Small),
		PanelYohaku.jiShitaOf(TTL_TAKASA, TTL_MOJI)
	)
	fuda.ord.AnchorPoint = Vector2.zero
	fuda.ord.Position = UDim2.fromOffset(x, ue)
	fuda.ord.Size = UDim2.new(1, -(x + 44), 0, ORD_TAKASA)
	fuda.ttl.AnchorPoint = Vector2.zero
	fuda.ttl.Position = UDim2.fromOffset(x, ue + ORD_TAKASA)
	fuda.ttl.Size = UDim2.new(1, -(x + 44), 0, TTL_TAKASA)
	fuda.ttl.TextYAlignment = Enum.TextYAlignment.Center
	fuda.seigen.MaxTextSize = TTL_MOJI
	fuda.mark.AnchorPoint = Vector2.new(1, 0.5)
	fuda.mark.Position = UDim2.new(1, -12, 0.5, 0)
end

function ZenmenStage.build(context: SectionKit.Context): ZenmenKit.Bubun
	local midashi = ZenmenKit.midashi("Selection.Stage.Title")
	local note = Ui.text({
		Name = "Note",
		TextSize = Ui.TextSize.Small,
		TextColor3 = Ui.Color.Accent,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = "",
		Visible = false,
	})
	local storyRow: Frame = Ui.create("Frame", {
		Name = "Stories",
		BackgroundTransparency = 1,
	})
	-- 送って見せる札と、前へ・次へと、点の行の置き場
	local narabe: Frame = Ui.create("Frame", {
		Name = "Stages",
		BackgroundTransparency = 1,
	})
	local frame: Frame = Ui.create("Frame", {
		Name = "Stage",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, { midashi, note, storyRow, narabe })

	-- 本人がリーダーか、画面に出しているストーリー、ストーリーとステージを押したときに選べない理由、
	-- 選んでいるストーリーとステージ。届いた PartyState で決める
	local isLeader = false
	local shown: Characters.ClanId? = nil
	local storyRejects: { [string]: SelectionRules.Reject? } = {}
	local stageRejects: { [string]: SelectionRules.Reject? } = {}
	local selectedStory: Characters.ClanId? = nil
	local selectedStage: string? = nil
	local kata: SentakuZenmen.Kata = "Pc"
	-- 札に出しているステージ。絵・名前・押して選ぶステージは、ここから引く
	local hyoji: string? = nil
	-- 送って SelectStage を送ったステージと、その時刻。返事が届くまで、札を前の選択へ戻さない
	local okutta: string? = nil
	local okuttaAt = 0
	local unlocked: { string } = {}

	local function onPressStory(clan: Characters.ClanId)
		local reject = storyRejects[clan]
		if reject then
			SoundPlayer.playUi("Cancel")
			context.notify(RejectMessage.of(reject))
			return
		end
		SoundPlayer.playUi("Confirm")
		context.send("SelectStory", clan)
		context.pressed("Story", function(state)
			return state.story == clan
		end)
	end
	local function onPressStage(stageId: string)
		local reject = stageRejects[stageId]
		if reject then
			SoundPlayer.playUi("Cancel")
			context.notify(RejectMessage.of(reject))
			return
		end
		SoundPlayer.playUi("Confirm")
		context.send("SelectStage", stageId)
		context.pressed("Stage", function(state)
			return state.stage == stageId
		end)
	end

	local stories: { Story } = {}
	local storyButtons: { GuiObject } = {}
	for _, clan in Characters.clanIds do
		local story = buildStory(clan, onPressStory)
		story.button.Parent = storyRow
		table.insert(stories, story)
		table.insert(storyButtons, story.button)
	end

	-- ストーリーごとの、送って見せるステージの ID の並び
	local idsOf: { [string]: { string } } = {}
	local subete: { Stages.Stage } = {}
	local saidai = 0
	for _, clan in Characters.clanIds do
		local ids: { string } = {}
		for _, stage in Stages.sentakuOf(clan) do
			table.insert(ids, stage.id)
			table.insert(subete, stage)
		end
		idsOf[clan] = ids
		saidai = math.max(saidai, #ids)
	end
	local function narabiOf(): { string }
		return if shown then idsOf[shown] or {} else {}
	end

	local egaku: () -> ()

	-- 札を送る。リーダーだけ。選べるステージなら、そのまま選ぶ（出している札 = 出撃先）。選べないステージは見せるだけ
	local function okuru(muki: number)
		if not isLeader then
			return
		end
		local saki = SentakuZenmen.meguriSakiOf(narabiOf(), hyoji, muki)
		if not saki then
			return
		end
		hyoji = saki
		egaku()
		if stageRejects[saki] == nil then
			SoundPlayer.playUi("Confirm")
			okutta = saki
			okuttaAt = os.clock()
			context.send("SelectStage", saki)
		else
			SoundPlayer.playUi("Cursor")
		end
	end

	local fuda = buildFuda(subete, saidai, function()
		if hyoji then
			onPressStage(hyoji)
		end
	end, okuru)
	fuda.button.Parent = narabe
	fuda.mae.button.Parent = narabe
	fuda.tsugi.button.Parent = narabe
	fuda.ten.Parent = narabe
	local stageButtons: { GuiObject } = { fuda.button, fuda.mae.button, fuda.tsugi.button }

	-- 札の絵・名前・選んだ見た目・前へと次へ・点を、出しているステージに合わせる
	function egaku()
		local id = hyoji
		local stage = if id then Stages.get(id) else nil
		local ids = narabiOf()
		fuda.button.Visible = stage ~= nil
		fuda.mae.button.Visible = isLeader and stage ~= nil and SentakuZenmen.meguriSakiOf(ids, id, -1) ~= nil
		fuda.tsugi.button.Visible = isLeader and stage ~= nil and SentakuZenmen.meguriSakiOf(ids, id, 1) ~= nil
		okuriHyoji(fuda.mae)
		okuriHyoji(fuda.tsugi)
		for index, dot in fuda.tens do
			local ima = ids[index] ~= nil and ids[index] == id
			dot.Visible = stage ~= nil and #ids > 1 and index <= #ids
			dot.BackgroundColor3 = if ima then Ui.Color.Text else ZenmenKit.USUI
			dot.BackgroundTransparency = if ima then 0 else 0.5
		end
		for artId, art in fuda.arts do
			art.Visible = artId == id
		end
		fuda.button:SetAttribute("Hyoji", id)
		if not id or not stage then
			fuda.button:SetAttribute("Sentaku", false)
			fuda.button:SetAttribute("Toji", nil)
			return
		end
		local closed = SelectionRules.checkStageId(id, unlocked)
		local selected = selectedStage == id
		local usui = closed ~= nil and not selected
		fuda.ttl.Text = Stages.nameOf(stage.id)
		fuda.ord.Text = if stage.shiken
			then Moji.get(SHIKEN_ORD)
			else Moji.get("SelectionV2.Stage.Ord", { order = stage.order })
		fuda.stroke.Color = if selected then Ui.Color.Selected else Ui.Color.Accent
		fuda.stroke.Thickness = if selected then 3 else 1
		fuda.stroke.Transparency = if usui then 0.75 else 0
		fuda.cap.BackgroundColor3 = if selected then Ui.Color.SelectedFill else FUDA_JI
		fuda.kurai.Visible = closed ~= nil
		fuda.ord.TextColor3 = if usui then ZenmenKit.USUI else Ui.Color.Accent
		fuda.ttl.TextColor3 = if usui then ZenmenKit.USUI else Ui.Color.Text
		fuda.mark.Visible = selected
		fuda.tojiMoji.Text = if closed then CLOSED_LABELS[closed] or "" else ""
		fuda.toji.Visible = fuda.tojiMoji.Text ~= ""
		fuda.button:SetAttribute("Sentaku", selected)
		fuda.button:SetAttribute("Toji", closed)
	end

	-- 見出し・1 行・ストーリー・札を、今の配置の型と出しているものに合わせて置く
	local function narabu()
		local pc = kata == "Pc"
		local waku = SentakuZenmen.wakuOf(kata).stage
		local uchi = SentakuZenmen.stageUchiOf(kata, waku.width, waku.height, note.Visible, false)
		ZenmenKit.midashiHaichi(midashi, kata)
		ZenmenKit.oku(note, uchi.note)

		ZenmenKit.oku(storyRow, uchi.stories)
		local aida = if pc then 8 else 6
		local haba = (uchi.stories.width - aida * (#stories - 1)) / math.max(#stories, 1)
		for index, story in stories do
			story.button.Position = UDim2.fromOffset((index - 1) * (haba + aida), 0)
			story.button.Size = UDim2.fromOffset(haba, uchi.stories.height)
			story.name.TextSize = if pc then Ui.TextSize.Body else 16
			if story.status.Visible then
				-- 名前の下に「準備中」「未開放」
				story.name.Position = UDim2.fromOffset(0, if pc then 6 else 3)
				story.name.Size = UDim2.new(1, 0, 0, if pc then 22 else 20)
				story.status.Position = UDim2.fromOffset(0, if pc then 28 else 23)
				story.status.Size = UDim2.new(1, 0, 0, 18)
			else
				story.name.Position = UDim2.new()
				story.name.Size = UDim2.fromScale(1, 1)
			end
		end

		ZenmenKit.oku(narabe, uchi.fuda)
		okuFuda(fuda, SentakuZenmen.meguriOf(kata, uchi.fuda.width, uchi.fuda.height), #narabiOf())
	end

	local lastState: RemoteSchema.PartyState? = nil

	local function update(state: RemoteSchema.PartyState)
		lastState = state
		local leaderName = Moji.get("Selection.Stage.LeaderFallback")
		for _, member in state.members do
			if member.userId == state.leader then
				leaderName = member.name
			end
		end
		isLeader = SectionKit.isLeader(state)
		note.Text = if Players.LocalPlayer:GetAttribute(Progress.MIHOZON_ATTRIBUTE) == true
			then Progress.hozonShippaiText()
			elseif isLeader then ""
			else Moji.get("SelectionV2.Stage.HintMember", { leader = leaderName })
		note.Visible = note.Text ~= ""
		local me = SectionKit.me(state)
		local requester: SelectionRules.Requester = {
			phase = state.phase,
			isLeader = isLeader,
			waiting = me ~= nil and me.waiting,
		}
		local stage = if state.stage then Stages.get(state.stage) else nil
		local maeShown, maeStage = shown, selectedStage
		shown = SelectionRules.shownStory(state.story, stage, state.unlockedStages)
		selectedStage = state.stage
		selectedStory = state.story
		unlocked = state.unlockedStages
		-- 札に出すステージ。選択かストーリーが変わったら、選んでいるステージ（同じストーリーのもの）へ合わせる。
		-- 送った直後に届いた前の選択には合わせない（続けて送ったときに札が戻らないように）
		local ids = narabiOf()
		if okutta and (state.stage == okutta or os.clock() - okuttaAt > 1) then
			okutta = nil
		end
		if not okutta and (shown ~= maeShown or state.stage ~= maeStage) then
			if stage and state.stage and stage.clan == shown and Stages.isAvailable(state.stage) then
				hyoji = state.stage
			end
		end
		local ima = if hyoji then Stages.get(hyoji) else nil
		if not ima or ima.clan ~= shown then
			hyoji = ids[1]
		end

		for _, item in stories do
			local closed = SelectionRules.checkStoryId(item.clan, state.unlockedStages)
			local selected = state.story == item.clan
			storyRejects[item.clan] = SelectionRules.checkStory(requester, item.clan, state.unlockedStages)
			SectionKit.paintChoice(item.button, item.stroke, selected, closed ~= nil)
			item.name.TextColor3 = if closed == nil or selected then Ui.Color.Text else ZenmenKit.USUI
			item.status.Text = if closed then CLOSED_LABELS[closed] or "" else ""
			item.status.Visible = item.status.Text ~= ""
		end
		table.clear(stageRejects)
		for _, item in subete do
			stageRejects[item.id] = SelectionRules.checkStage(requester, item.id, state.unlockedStages)
		end
		-- 窓口で選んだ内部の試験用ステージを出している間も、押したときの理由を引けるように
		if hyoji and stageRejects[hyoji] == nil and table.find(ids, hyoji) == nil then
			stageRejects[hyoji] = SelectionRules.checkStage(requester, hyoji, state.unlockedStages)
		end
		egaku()
		narabu()
	end

	-- 進行の保存が全部失敗している間と、書けたとき
	Players.LocalPlayer:GetAttributeChangedSignal(Progress.MIHOZON_ATTRIBUTE):Connect(function()
		if lastState then
			update(lastState)
		end
	end)

	-- ストーリーの段で選ぶボタン。選んでいるストーリー、無ければ画面に出しているストーリー
	local function storyFocus(): GuiObject?
		if not isLeader then
			return nil
		end
		local target = selectedStory or shown
		for _, item in stories do
			if item.clan == target then
				return item.button
			end
		end
		return if stories[1] then stories[1].button else nil
	end

	-- ステージの段で選ぶボタン。送って見せる札（決定で、出しているステージを選ぶ）。
	-- タブの配置で欄ごと隠れていても返す（札そのものを出しているかだけを見る）
	local function stageFocus(): GuiObject?
		if not isLeader or not fuda.button.Visible then
			return nil
		end
		return fuda.button
	end

	-- ゲームパッドの L1・R1 で送る。この欄を画面に出している間だけ受け、それ以外は下の割り当て（ガード・スキップ）へ流す
	ContextActionService:BindActionAtPriority(OKURI_ACTION, function(_, inputState, input)
		local screen = frame:FindFirstAncestorOfClass("ScreenGui")
		if not screen or not screen.Enabled or not SectionKit.isVisible(frame) or not fuda.button.Visible then
			return Enum.ContextActionResult.Pass
		end
		if inputState == Enum.UserInputState.Begin then
			okuru(if input.KeyCode == Enum.KeyCode.ButtonR1 then 1 else -1)
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1)
	Ui.onInputKindChanged(function()
		okuriHyoji(fuda.mae)
		okuriHyoji(fuda.tsugi)
	end)

	narabu()
	return {
		frame = frame,
		update = update,
		haichi = function(value: SentakuZenmen.Kata)
			kata = value
			narabu()
		end,
		firstButton = storyFocus,
		steps = {
			{
				name = "Story",
				focus = storyFocus,
				owns = function(object: GuiObject): boolean
					return SectionKit.ownsAny(storyButtons, object)
				end,
			},
			{
				name = "Stage",
				focus = stageFocus,
				owns = function(object: GuiObject): boolean
					return SectionKit.ownsAny(stageButtons, object)
				end,
			},
		},
	}
end

return ZenmenStage
