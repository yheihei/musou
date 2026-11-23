--!strict
-- 出撃前の画面の全画面の配置（#185）の、ストーリーとステージの欄。
-- 上に 4 つのクランのストーリー、下に画面に出しているストーリーのステージの札を番号順に並べる。選ぶ決まりは StageSection と
-- 同じで、選べるのはリーダーだけ、判定はサーバーが行う（押したら SelectionRules をクライアントでも呼び、選べなければ送らずに
-- 理由を出す）。
--
-- - 選んだストーリーとステージは、金の太枠と塗りと印（ZenmenKit.mark）で見せる。「選択中」の字は出さない
-- - 札の並べ方は本数で変わる（SentakuZenmen.fudaOf。1〜2 本は大きな札、3 列の 3〜6 本は 2 列の格子、7 本以上と
--   タブの 3 本以上は送る）。ステージの画の Roblox のアセットを使わず、伊賀 1・2 は出撃札の中に影絵を置く
-- - 開放していないステージと配置が準備中のステージは、暗くして錠と「未開放」「準備中」を重ねる。ストーリーも同じ字を添える
-- - 試験用ステージ（Stages.SHIKEN_ENTRY の間だけ。Studio の開発確認）は、札の本数に数えず、欄の下の小さな行に並べる
--   （本番と同じ札の並びを Studio で見られるように）
-- - リーダーでない人には、見出しの下に「人数とステージはリーダーの ○○ が決める」の 1 行。進行の保存が全部失敗している間は、
--   同じ行にその旨を出す（Progress.HOZON_SHIPPAI_TEXT）
-- - ゲームパッドの段は StageSection と同じ（Story・Stage）。タブの配置で隠れている間も段は消さない（画面が、選ぶ前に
--   タブを切り替える）

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Characters = require(ReplicatedStorage.Shared.Characters)
local PanelYohaku = require(ReplicatedStorage.Shared.PanelYohaku)
local Progress = require(ReplicatedStorage.Shared.Progress)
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
local CLOSED_LABELS: { [string]: string } = {
	StoryNotReady = "準備中",
	StoryLocked = "未開放",
	StageLocked = "未開放",
	StageNotReady = "準備中",
}

-- 札の地と、画の場所の塗り
local FUDA_JI = Color3.fromRGB(22, 22, 22)
local GAZO_UE = Color3.fromRGB(58, 52, 44)
local GAZO_SHITA = Color3.fromRGB(30, 27, 23)
-- 札の下の名前の帯の高さ（大きな札と小さな札）、横に並べる札（タブの 1 本）の画の幅
local CAP_DAI = 76
local CAP_SHO = 58
local YOKO_GAZO = 250
-- 名前の帯の中の「第Nステージ」の行の高さ
local ORD_TAKASA = 20
-- 開発確認用の行のボタンの間
local SHIKEN_AIDA = 8

-- 札の形。Dai は大きな札、Sho は格子と送りの小さな札、Yoko は画を左・名前を右に並べる札
type Katachi = "Dai" | "Sho" | "Yoko"

type Story = {
	clan: Characters.ClanId,
	button: TextButton,
	name: TextLabel,
	status: TextLabel,
	stroke: UIStroke,
}

type Fuda = {
	id: string,
	-- 札のステージの名前（試験用ステージの名前に替えた後、戻すのに使う）
	namae: string,
	clan: Characters.ClanId,
	button: TextButton,
	stroke: UIStroke,
	gazo: Frame,
	eyecatches: { [string]: Frame },
	cap: Frame,
	ord: TextLabel,
	-- 名前を幅に合わせて縮めるときの上限（試験用ステージの名前に替えている間だけ縮める）
	seigen: UITextSizeConstraint,
	-- 名前を選んだ試験用ステージに替えているか（SentakuZenmen.fudaHyojiOf。「第Nステージ」の行を出さない）
	kari: boolean,
	ttl: TextLabel,
	mark: Frame,
	toji: Frame,
	tojiMoji: TextLabel,
}

type Shiken = {
	id: string,
	name: TextLabel?,
	clan: Characters.ClanId,
	button: TextButton,
	stroke: UIStroke,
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
		Text = Characters.clanNames[clan],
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

local function buildFuda(stage: Stages.Stage, onPress: (string) -> ()): Fuda
	local button = Ui.button({
		Name = stage.id,
		BackgroundColor3 = FUDA_JI,
		BackgroundTransparency = 0,
		Text = "",
		Visible = false,
	})
	local gazo: Frame = Ui.create("Frame", {
		Name = "Gazo",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = button,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 6) }),
		Ui.create("UIGradient", { Rotation = 90, Color = ColorSequence.new(GAZO_UE, GAZO_SHITA) }),
	})
	local eyecatches: { [string]: Frame } = {}
	-- 伊賀 2 を選んだときは、既存の大札の題だけでなく絵も差し替える。
	for _, id in { stage.id, if stage.id == "Iga1" then "Iga2Shin" else stage.id } do
		local item = Stages.get(id)
		if not eyecatches[id] and item and item.eyecatch then
			local art: Frame = Ui.create("Frame", {
				Name = "Eyecatch_" .. id,
				Size = UDim2.fromScale(1, 1),
				BorderSizePixel = 0,
				ClipsDescendants = true,
				Visible = id == stage.id,
				Parent = gazo,
			})
			StageEyecatch.add(art, item.eyecatch)
			eyecatches[id] = art
		end
	end
	local ord = Ui.text({
		Name = "Ord",
		TextSize = Ui.TextSize.Small,
		TextColor3 = Ui.Color.Accent,
		Text = `第{stage.order}ステージ`,
	})
	local ttl = Ui.text({
		Name = "StageName",
		Font = Ui.Font.Heavy,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = stage.displayName,
	})
	local seigen: UITextSizeConstraint = Ui.create("UITextSizeConstraint", {
		MinTextSize = Ui.TextSize.Small,
		MaxTextSize = Ui.TextSize.Large,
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
	button.Activated:Connect(function()
		onPress(stage.id)
	end)
	return {
		id = stage.id,
		namae = stage.displayName,
		clan = stage.clan,
		button = button,
		stroke = button:FindFirstChildOfClass("UIStroke") :: UIStroke,
		gazo = gazo,
		eyecatches = eyecatches,
		cap = cap,
		ord = ord,
		seigen = seigen,
		kari = false,
		ttl = ttl,
		mark = mark,
		toji = toji,
		tojiMoji = tojiMoji,
	}
end

local function buildShiken(stage: Stages.Stage, onPress: (string) -> ()): Shiken
	local button = Ui.button({
		Name = stage.id,
		TextSize = Ui.TextSize.Small,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = stage.displayName,
		Visible = false,
	})
	local name: TextLabel? = nil
	if stage.eyecatch then
		button.Text = ""
		StageEyecatch.thumbnail(button, stage.eyecatch)
		name = Ui.text({
			Name = "StageName",
			Position = UDim2.fromOffset(68, 0),
			Size = UDim2.new(1, -74, 1, 0),
			TextSize = Ui.TextSize.Small,
			TextWrapped = true,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = stage.displayName,
			Parent = button,
		})
	else
		Ui.create("UIPadding", {
			PaddingLeft = UDim.new(0, 6),
			PaddingRight = UDim.new(0, 6),
			Parent = button,
		})
	end
	button.Activated:Connect(function()
		onPress(stage.id)
	end)
	return {
		id = stage.id,
		clan = stage.clan,
		name = name,
		button = button,
		stroke = button:FindFirstChildOfClass("UIStroke") :: UIStroke,
	}
end

-- 札の中の部品を、札の形に合わせて置く
local function okuFuda(fuda: Fuda, katachi: Katachi)
	if katachi == "Yoko" then
		fuda.gazo.Position = UDim2.fromOffset(3, 3)
		fuda.gazo.Size = UDim2.new(0, YOKO_GAZO, 1, -6)
		fuda.cap.Position = UDim2.fromOffset(YOKO_GAZO + 6, 3)
		fuda.cap.Size = UDim2.new(1, -(YOKO_GAZO + 9), 1, -6)
		fuda.ord.AnchorPoint = Vector2.new(0, 1)
		fuda.ord.Position = UDim2.new(0, 14, 1, -42)
		fuda.ord.Size = UDim2.new(1, -62, 0, 20)
		fuda.ttl.AnchorPoint = Vector2.new(0, 1)
		fuda.ttl.Position = UDim2.new(0, 14, 1, -10)
		fuda.ttl.Size = UDim2.new(1, -62, 0, 30)
		fuda.ttl.TextSize = Ui.TextSize.Large
		fuda.seigen.MaxTextSize = Ui.TextSize.Large
		fuda.mark.AnchorPoint = Vector2.new(1, 1)
		fuda.mark.Position = UDim2.new(1, -12, 1, -12)
		fuda.toji.Position = UDim2.new(0, 3 + YOKO_GAZO / 2, 0.5, 0)
		return
	end
	local dai = katachi == "Dai"
	local capTakasa = if dai then CAP_DAI else CAP_SHO
	local x = if dai then 14 else 10
	local ttlTakasa = if dai then 38 else 24
	local ttlMoji = if dai then 30 else Ui.TextSize.Body
	-- 帯の上下の余白は、先頭の「第Nステージ」の字の上と、末尾の名前の字の下の空きを引いて、見た目でそろえる（panel-padding）
	-- 「第Nステージ」の行を出さない札（試験用ステージの名前に替えている間）は、名前の行だけを帯の上下の真ん中に置く
	local ordTakasa = if fuda.kari then 0 else ORD_TAKASA
	local ue = PanelYohaku.jogeOf(
		(capTakasa - ordTakasa - ttlTakasa) / 2,
		if fuda.kari then PanelYohaku.jiUeOf(ttlTakasa, ttlMoji) else PanelYohaku.jiUeOf(ORD_TAKASA, Ui.TextSize.Small),
		PanelYohaku.jiShitaOf(ttlTakasa, ttlMoji)
	)
	fuda.gazo.Position = UDim2.fromOffset(3, 3)
	fuda.gazo.Size = UDim2.new(1, -6, 1, -(capTakasa + 6))
	fuda.cap.Position = UDim2.new(0, 3, 1, -(capTakasa + 3))
	fuda.cap.Size = UDim2.new(1, -6, 0, capTakasa)
	fuda.ord.AnchorPoint = Vector2.zero
	fuda.ord.Position = UDim2.fromOffset(x, ue)
	fuda.ord.Size = UDim2.new(1, -(x + 44), 0, ORD_TAKASA)
	fuda.ttl.AnchorPoint = Vector2.zero
	fuda.ttl.Position = UDim2.fromOffset(x, ue + ordTakasa)
	fuda.ttl.Size = UDim2.new(1, -(x + 44), 0, ttlTakasa)
	fuda.ttl.TextSize = ttlMoji
	fuda.seigen.MaxTextSize = ttlMoji
	fuda.mark.AnchorPoint = Vector2.new(1, 0.5)
	fuda.mark.Position = UDim2.new(1, -12, 0.5, 0)
	fuda.toji.Position = UDim2.new(0.5, 0, 0.5, -capTakasa / 2)
end

function ZenmenStage.build(context: SectionKit.Context): ZenmenKit.Bubun
	local midashi = ZenmenKit.midashi("ストーリーとステージ")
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
	-- 送らない並べ方の札の置き場と、送る並べ方の札の置き場
	local narabe: Frame = Ui.create("Frame", {
		Name = "Stages",
		BackgroundTransparency = 1,
	})
	local okuri: ScrollingFrame = Ui.create("ScrollingFrame", {
		Name = "Okuri",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = Ui.Color.Accent,
		Selectable = false,
		Visible = false,
	})
	local shikenRow: Frame = Ui.create("Frame", {
		Name = "Shiken",
		BackgroundTransparency = 1,
		Visible = false,
	})
	local frame: Frame = Ui.create("Frame", {
		Name = "Stage",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, { midashi, note, storyRow, narabe, okuri, shikenRow })

	-- 本人がリーダーか、画面に出しているストーリー、ストーリーとステージを押したときに選べない理由、
	-- 選んでいるストーリーとステージ。届いた PartyState で決める
	local isLeader = false
	local shown: Characters.ClanId? = nil
	local storyRejects: { [string]: SelectionRules.Reject? } = {}
	local stageRejects: { [string]: SelectionRules.Reject? } = {}
	local selectedStory: Characters.ClanId? = nil
	local selectedStage: string? = nil
	local kata: SentakuZenmen.Kata = "Pc"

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

	-- 全部のストーリーのステージの札を作っておき、画面に出しているストーリーのものだけを見せる
	local fudas: { Fuda } = {}
	local shikens: { Shiken } = {}
	local stageButtons: { GuiObject } = {}
	-- ストーリーごとの札の枚数
	local maisuOf: { [string]: number } = {}
	for _, clan in Characters.clanIds do
		for _, stage in Stages.storyOf(clan) do
			maisuOf[clan] = (maisuOf[clan] or 0) + 1
			local fuda = buildFuda(stage, onPressStage)
			fuda.button.Parent = narabe
			table.insert(fudas, fuda)
			table.insert(stageButtons, fuda.button)
		end
	end
	if Stages.SHIKEN_ENTRY then
		for _, clan in Characters.clanIds do
			for _, stage in Stages.shikenOf(clan) do
				local shiken = buildShiken(stage, onPressStage)
				shiken.button.Parent = shikenRow
				table.insert(shikens, shiken)
				table.insert(stageButtons, shiken.button)
			end
		end
	end

	-- 見出し・1 行・ストーリー・札・開発確認用の行を、今の配置の型と出しているものに合わせて置く
	local function narabu()
		local pc = kata == "Pc"
		local waku = SentakuZenmen.wakuOf(kata).stage
		local mieruFuda: { Fuda } = {}
		for _, fuda in fudas do
			fuda.button.Visible = fuda.clan == shown
			if fuda.button.Visible then
				table.insert(mieruFuda, fuda)
			end
		end
		local mieruShiken: { Shiken } = {}
		for _, shiken in shikens do
			shiken.button.Visible = shiken.clan == shown
			if shiken.button.Visible then
				table.insert(mieruShiken, shiken)
			end
		end
		local uchi = SentakuZenmen.stageUchiOf(kata, waku.width, waku.height, note.Visible, #mieruShiken > 0)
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

		local f = SentakuZenmen.fudaOf(#mieruFuda, kata, uchi.fuda.width, uchi.fuda.height)
		local okuru = f.narabi.katachi == "OkuriTate" or f.narabi.katachi == "OkuriYoko"
		local katachi: Katachi = if f.narabi.katachi == "Ichi"
			then (if pc then "Dai" else "Yoko")
			elseif pc and f.narabi.katachi == "Narabu" and f.narabi.cols == 1 then "Dai"
			else "Sho"
		ZenmenKit.oku(narabe, uchi.fuda)
		ZenmenKit.oku(okuri, uchi.fuda)
		narabe.Visible = not okuru
		okuri.Visible = okuru
		okuri.CanvasSize = UDim2.fromOffset(f.canvasWidth, f.canvasHeight)
		okuri.ScrollingDirection = if f.narabi.katachi == "OkuriYoko"
			then Enum.ScrollingDirection.X
			else Enum.ScrollingDirection.Y
		for index, fuda in mieruFuda do
			local rect = f.rects[index]
			fuda.button.Parent = if okuru then okuri else narabe
			if rect then
				ZenmenKit.oku(fuda.button, rect)
			end
			okuFuda(fuda, katachi)
			-- 横に送るときは、選んだ札が見える位置へ寄せる
			if rect and f.narabi.katachi == "OkuriYoko" and fuda.id == selectedStage then
				local saki = rect.x + rect.width / 2 - uchi.fuda.width / 2
				okuri.CanvasPosition = Vector2.new(math.clamp(saki, 0, math.max(f.canvasWidth - uchi.fuda.width, 0)), 0)
			end
		end

		ZenmenKit.oku(shikenRow, uchi.shiken)
		shikenRow.Visible = #mieruShiken > 0
		local shikenHaba = (uchi.shiken.width - SHIKEN_AIDA * (#mieruShiken - 1)) / math.max(#mieruShiken, 1)
		for index, shiken in mieruShiken do
			shiken.button.Position = UDim2.fromOffset((index - 1) * (shikenHaba + SHIKEN_AIDA), 0)
			shiken.button.Size = UDim2.fromOffset(shikenHaba, uchi.shiken.height)
		end
	end

	local lastState: RemoteSchema.PartyState? = nil

	local function update(state: RemoteSchema.PartyState)
		lastState = state
		local leaderName = "リーダー"
		for _, member in state.members do
			if member.userId == state.leader then
				leaderName = member.name
			end
		end
		isLeader = SectionKit.isLeader(state)
		note.Text = if Players.LocalPlayer:GetAttribute(Progress.MIHOZON_ATTRIBUTE) == true
			then Progress.HOZON_SHIPPAI_TEXT
			elseif isLeader then ""
			else `人数とステージはリーダーの {leaderName} が決める`
		note.Visible = note.Text ~= ""
		local me = SectionKit.me(state)
		local requester: SelectionRules.Requester = {
			phase = state.phase,
			isLeader = isLeader,
			waiting = me ~= nil and me.waiting,
		}
		local stage = if state.stage then Stages.get(state.stage) else nil
		shown = SelectionRules.shownStory(state.story, stage, state.unlockedStages)
		selectedStory = state.story
		selectedStage = state.stage

		for _, item in stories do
			local closed = SelectionRules.checkStoryId(item.clan, state.unlockedStages)
			local selected = state.story == item.clan
			storyRejects[item.clan] = SelectionRules.checkStory(requester, item.clan, state.unlockedStages)
			SectionKit.paintChoice(item.button, item.stroke, selected, closed ~= nil)
			item.name.TextColor3 = if closed == nil or selected then Ui.Color.Text else ZenmenKit.USUI
			item.status.Text = if closed then CLOSED_LABELS[closed] or "" else ""
			item.status.Visible = item.status.Text ~= ""
		end
		for _, fuda in fudas do
			local closed = SelectionRules.checkStageId(fuda.id, state.unlockedStages)
			-- 札が 1 枚のストーリーで試験用ステージを選んでいる間は、札の名前を選んだステージに替え、選んだ見た目にする
			-- （押して選ぶのは札のステージのまま。Attribute の Sentaku も札のステージが選ばれているかのまま）
			local hyojiId = SentakuZenmen.fudaHyojiOf(
				fuda.id,
				fuda.clan,
				maisuOf[fuda.clan] or 0,
				if stage then { id = stage.id, clan = stage.clan :: string, shiken = stage.shiken } else nil
			)
			local hyoji = if hyojiId ~= fuda.id then Stages.get(hyojiId) else nil
			fuda.kari = hyoji ~= nil
			fuda.ttl.Text = if hyoji then hyoji.displayName else fuda.namae
			fuda.ttl.TextScaled = fuda.kari
			fuda.ord.Visible = not fuda.kari
			fuda.button:SetAttribute("Hyoji", hyojiId)
			if hyoji then
				closed = SelectionRules.checkStageId(hyojiId, state.unlockedStages)
			end
			local sentakuChu = state.stage == fuda.id
			local selected = sentakuChu or hyoji ~= nil
			local usui = closed ~= nil and not selected
			stageRejects[fuda.id] = SelectionRules.checkStage(requester, fuda.id, state.unlockedStages)
			fuda.stroke.Color = if selected then Ui.Color.Selected else Ui.Color.Accent
			fuda.stroke.Thickness = if selected then 3 else 1
			fuda.stroke.Transparency = if usui then 0.75 else 0
			fuda.cap.BackgroundColor3 = if selected then Ui.Color.SelectedFill else FUDA_JI
			fuda.gazo.BackgroundTransparency = if closed then 0.55 else 0
			for id, art in fuda.eyecatches do
				art.Visible = id == hyojiId
			end
			fuda.ord.TextColor3 = if usui then ZenmenKit.USUI else Ui.Color.Accent
			fuda.ttl.TextColor3 = if usui then ZenmenKit.USUI else Ui.Color.Text
			fuda.mark.Visible = selected
			fuda.tojiMoji.Text = if closed then CLOSED_LABELS[closed] or "" else ""
			fuda.toji.Visible = fuda.tojiMoji.Text ~= ""
			fuda.button:SetAttribute("Sentaku", sentakuChu)
			fuda.button:SetAttribute("Toji", closed)
		end
		for _, shiken in shikens do
			local closed = SelectionRules.checkStageId(shiken.id, state.unlockedStages)
			local selected = state.stage == shiken.id
			stageRejects[shiken.id] = SelectionRules.checkStage(requester, shiken.id, state.unlockedStages)
			SectionKit.paintChoice(shiken.button, shiken.stroke, selected, closed ~= nil)
			local textColor = if closed == nil or selected then Ui.Color.Text else ZenmenKit.USUI
			shiken.button.TextColor3 = textColor
			if shiken.name then
				shiken.name.TextColor3 = textColor
			end
		end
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

	-- ステージの段で選ぶボタン。選んでいるステージ、無ければ出撃できる最初のステージ（試験用ステージを含む）。
	-- タブの配置で欄ごと隠れていても返す（札そのものを出しているかだけを見る）
	local function stageFocus(): GuiObject?
		if not isLeader then
			return nil
		end
		local first: GuiObject? = nil
		local function miru(id: string, button: GuiObject): GuiObject?
			if not button.Visible then
				return nil
			end
			if id == selectedStage then
				return button
			end
			if not first and stageRejects[id] == nil then
				first = button
			end
			return nil
		end
		for _, fuda in fudas do
			local found = miru(fuda.id, fuda.button)
			if found then
				return found
			end
		end
		for _, shiken in shikens do
			local found = miru(shiken.id, shiken.button)
			if found then
				return found
			end
		end
		return first
	end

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
