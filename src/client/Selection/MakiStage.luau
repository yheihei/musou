--!strict
-- 出撃前の画面（巻物。#603）の、戦場の面。選んだ戦の絵を大きく出し、上にクランのタブ、下に戦の札を並べる。
-- 選べるのはリーダーだけで、リーダーが開放したステージに限る。判定はサーバーが行う（押したら SelectionRules をクライアントでも
-- 呼び、選べなければ送らずに理由を出す）。並べるステージは Stages.sentakuOf（試験用ステージは並べない）。
--
-- - 開いた面: 絵・敵の軍と首領・題字・戦の札（番号。勝った戦は朱の「勝」、開放していない戦は錠、選んだ戦は金の枠で少し上に出す）
-- - 畳んだ面: 絵の見せ場と番号。出撃の段: 絵・敵の軍と首領・題字
-- - クランのタブは、選べるクランを左に、まだ選べないクランを後ろにまとめて「準備中」を 1 つだけ添える
-- - 進行の保存が全部失敗している間は、題字の上にその旨を出す（Progress.hozonShippaiText）
-- - 確認用に、戦の札の Attribute で読める。Sentaku は選んでいるか、Toji は選べない理由

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Characters = require(ReplicatedStorage.Shared.Characters)
local Moji = require(ReplicatedStorage.Shared.Moji)
local Progress = require(ReplicatedStorage.Shared.Progress)
local RejectMessage = require(ReplicatedStorage.Shared.RejectMessage)
local SelectionRules = require(ReplicatedStorage.Shared.SelectionRules)
local SentakuMaki = require(ReplicatedStorage.Shared.SentakuMaki)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Stages = require(ReplicatedStorage.Shared.Stages)
local Ui = require(script.Parent.Parent.Ui)
local MakiKit = require(script.Parent.MakiKit)
local SectionKit = require(script.Parent.SectionKit)
local StageEyecatch = require(script.Parent.StageEyecatch)

local MakiStage = {}

local IRO = MakiKit.IRO
-- 選べないクランに添える字（SelectionRules.checkStoryId の理由で引く）
local CLOSED_LABELS: { [string]: string } = Moji.hyoOf({
	StoryNotReady = "Selection.Stage.Closed.StoryNotReady",
	StoryLocked = "Selection.Stage.Closed.StoryLocked",
})
-- 畳んだ面と小さい札で、絵を枠からさらに拡大する倍率
local HOSOI_BAI = 1.12
local FUDA_BAI = 1.28
-- 選んだ戦の札を上へ出す高さ（大きい画面と小さい画面）
local AGARU = { 10, 5 }

type Fuda = {
	id: string,
	button: TextButton,
	stroke: UIStroke,
	e: ImageLabel,
	kage: Frame,
	num: TextLabel,
	kachi: Frame,
	kachiJi: TextLabel,
	kachiWa: Frame,
	jo: Frame,
	joScale: UIScale,
}

type Tab = {
	clan: Characters.ClanId,
	button: TextButton,
	stroke: UIStroke,
}

local function buildFuda(stage: Stages.Stage, onPress: (string) -> ()): Fuda
	local button, stroke = MakiKit.botan({ Name = stage.id, Text = "", BackgroundTransparency = 0 })
	local waku = MakiKit.nuri({
		Name = "Waku",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = button,
	})
	local e: ImageLabel = Ui.create("ImageLabel", {
		Name = "E",
		BackgroundTransparency = 1,
		Image = StageEyecatch.imageOf(stage.eyecatch) or "",
		Parent = waku,
	})
	local kage = MakiKit.kage("Kage", true, { { 0, 0.15 }, { 0.55, 1 }, { 1, 1 } })
	kage.ZIndex = 2
	kage.Parent = waku
	local num = MakiKit.mincho({ Name = "Num", ZIndex = 3, AnchorPoint = Vector2.new(0, 1), Parent = button })
	-- 丸い印の内側の白い輪（角ばった継ぎ目にすると、丸でなく四角になる）
	local kachiWaSen = MakiKit.fuchi(2, Color3.new(1, 1, 1))
	kachiWaSen.LineJoinMode = Enum.LineJoinMode.Round
	local kachiWa = MakiKit.nuri({
		Name = "Wa",
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.new(1, -8, 1, -8),
		BackgroundTransparency = 1,
	}, { Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }), kachiWaSen })
	local kachiJi = MakiKit.mincho({
		Name = "Ji",
		ZIndex = 2,
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local kachi = MakiKit.nuri({
		Name = "Kachi",
		ZIndex = 3,
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = IRO.Shu,
		Parent = button,
	}, { Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }), kachiWa, kachiJi })
	local jo, joScale = MakiKit.jo(IRO.Kurai)
	jo.ZIndex = 3
	jo.Parent = button
	button.Activated:Connect(function()
		onPress(stage.id)
	end)
	return {
		id = stage.id,
		button = button,
		stroke = stroke,
		e = e,
		kage = kage,
		num = num,
		kachi = kachi,
		kachiJi = kachiJi,
		kachiWa = kachiWa,
		jo = jo,
		joScale = joScale,
	}
end

export type Bubun = {
	-- 中身を今の様子に合わせて描く
	egaku: (v: MakiKit.Egaku) -> (),
	-- この段を開いた時に、ゲームパッドで選ぶボタン
	saisho: () -> GuiObject?,
}

function MakiStage.build(context: SectionKit.Context, naka: Frame): Bubun
	naka.BackgroundColor3 = IRO.Men
	-- 大きな絵。ステージごとに初めて見せる時に作る
	local arts: { [string]: Frame } = {}
	-- 絵の無いステージの地
	local muji = MakiKit.asanoha(0.8)
	muji.image.BackgroundColor3 = IRO.Ai
	muji.image.BackgroundTransparency = 0
	muji.image.Parent = naka
	local kage = MakiKit.kage("Kage", false, { { 0, 1 }, { 0.42, 1 }, { 1, 0.08 } })
	kage.ZIndex = 2
	kage.Parent = naka

	local tabRow = MakiKit.nuri({
		Name = "Clans",
		ZIndex = 4,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Parent = naka,
	})
	local junbi = Ui.text({
		Name = "Junbi",
		Font = Ui.Font.Bold,
		BackgroundColor3 = IRO.Men,
		BackgroundTransparency = 0.28,
		TextColor3 = IRO.Usu,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = tabRow,
	})

	-- 保存の失敗・敵の行・題字を、下から積む
	local hozon = Ui.text({
		Name = "Hozon",
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 22),
		Font = Ui.Font.Bold,
		TextSize = Ui.TextSize.Small,
		TextColor3 = Ui.Color.Accent,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local tekiShirushi = Ui.text({
		Name = "Teki",
		LayoutOrder = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Font = Ui.Font.Bold,
		BackgroundColor3 = IRO.Shu,
		BackgroundTransparency = 0,
		TextXAlignment = Enum.TextXAlignment.Center,
		MojiKey = "Selection.Maki.Teki",
	})
	local tekiYohaku: UIPadding = Ui.create("UIPadding", { Parent = tekiShirushi })
	local tekiBun = Ui.text({
		Name = "Gun",
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.X,
		Font = Ui.Font.Bold,
	})
	local tekiGyo = MakiKit.nuri({
		Name = "TekiGyo",
		LayoutOrder = 2,
		BackgroundTransparency = 1,
	}, {
		Ui.create("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 8),
		}),
		tekiShirushi,
		tekiBun,
	})
	local ttl = MakiKit.mincho({
		Name = "Title",
		LayoutOrder = 3,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		LineHeight = 1,
	})
	local bun = MakiKit.nuri({
		Name = "Bun",
		ZIndex = 4,
		AnchorPoint = Vector2.new(0, 1),
		BackgroundTransparency = 1,
		Parent = naka,
	}, {
		Ui.create("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			Padding = UDim.new(0, 2),
		}),
		hozon,
		tekiGyo,
		ttl,
	})
	local fudaRow = MakiKit.nuri({
		Name = "Stages",
		ZIndex = 4,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Parent = naka,
	})
	-- 畳んだ面の番号
	local hosoiNum = MakiKit.mincho({
		Name = "Num",
		ZIndex = 4,
		AnchorPoint = Vector2.new(0, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = naka,
	})

	-- 選べない理由（届いた選択で決める）
	local storyRejects: { [string]: SelectionRules.Reject? } = {}
	local stageRejects: { [string]: SelectionRules.Reject? } = {}

	local function osu(reject: SelectionRules.Reject?, remote: string, id: string)
		if reject then
			SoundPlayer.playUi("Cancel")
			context.notify(RejectMessage.of(reject))
			return
		end
		SoundPlayer.playUi("Confirm")
		context.send(remote, id)
	end

	local tabs: { Tab } = {}
	for _, clan in Characters.clanIds do
		local button, stroke = MakiKit.botan({ Name = clan, TextSize = 16, Parent = tabRow })
		button.Activated:Connect(function()
			osu(storyRejects[clan], "SelectStory", clan)
		end)
		table.insert(tabs, { clan = clan, button = button, stroke = stroke })
	end

	-- 並べている戦の札と、そのクラン
	local fudas: { Fuda } = {}
	local fudaClan: Characters.ClanId? = nil
	local sentaku: string? = nil

	local function egakuTabs(v: MakiKit.Egaku)
		local s = v.s
		local x = if v.eigo and s.pc then s.c + 8 else s.tagX + s.tagW + (if s.pc then 12 else 7)
		local aida = if s.pc then 6 else 4
		local tojiRiyu: string? = nil
		-- 選べるクランを先に、まだ選べないクランを後ろにまとめる
		for _, toji in { false, true } do
			for _, tab in tabs do
				local closed = SelectionRules.checkStoryId(tab.clan, v.state.unlockedStages)
				if (closed ~= nil) ~= toji then
					continue
				end
				local ima = tab.clan == v.clan
				tojiRiyu = tojiRiyu or closed
				MakiKit.oku(tab.button, x, 0, s.tabW, s.tabH + (if ima and s.pc then 10 else 0))
				x += s.tabW + aida
				tab.button.Text = Characters.clanNameOf(tab.clan)
				tab.button.TextSize = if v.eigo then s.tabF - 2 else s.tabF
				tab.button.BackgroundColor3 = if ima then IRO.Kami else IRO.Men
				tab.button.BackgroundTransparency = if ima then 0 else 0.28
				tab.button.TextColor3 = if ima then IRO.Ji elseif toji then IRO.Kurai else IRO.Moji
				tab.button.Selectable = not toji and v.leader
				tab.button.AutoButtonColor = not toji
				tab.stroke.Enabled = false
				tab.button:SetAttribute("Sentaku", ima)
			end
		end
		junbi.Visible = tojiRiyu ~= nil
		if tojiRiyu then
			junbi.Text = CLOSED_LABELS[tojiRiyu] or ""
			junbi.TextSize = if s.pc then 14 else 13
			local haba = math.ceil(#junbi.Text * (if v.eigo then 0.62 else 0.36) * junbi.TextSize) + 16
			MakiKit.oku(junbi, x, 0, haba, if s.pc then s.tabH else 34)
		end
	end

	local function egakuFudas(v: MakiKit.Egaku)
		local s = v.s
		local stages = Stages.sentakuOf(v.clan)
		if fudaClan ~= v.clan then
			fudaClan = v.clan
			for _, fuda in fudas do
				fuda.button:Destroy()
			end
			table.clear(fudas)
			for _, stage in stages do
				local fuda = buildFuda(stage, function(id)
					osu(stageRejects[id], "SelectStage", id)
				end)
				fuda.button.Parent = fudaRow
				table.insert(fudas, fuda)
			end
		end
		local haba = SentakuMaki.fudaHaba(#fudas, s.thW, s.thG, v.width - s.thX * 2)
		for index, fuda in fudas do
			local ima = fuda.id == v.state.stage
			local closed = SelectionRules.checkStageId(fuda.id, v.state.unlockedStages)
			local kachi = table.find(v.state.clearedStages, fuda.id) ~= nil
			local agaru = if ima then (if s.pc then AGARU[1] else AGARU[2]) else 0
			MakiKit.oku(fuda.button, s.thX + (index - 1) * (haba + s.thG), s.h - s.thB - s.thH - agaru, haba, s.thH)
			fuda.button.BackgroundColor3 = IRO.Fuda
			fuda.stroke.Thickness = if ima then (if s.pc then 4 else 3) else (if s.pc then 2 else 1)
			fuda.stroke.Color = if ima then IRO.Kin elseif closed then IRO.TomariMoji else IRO.Moji
			fuda.e.Visible = closed == nil
			fuda.kage.Visible = closed == nil
			local style = (Stages.get(fuda.id) :: Stages.Stage).eyecatch
			local mie = StageEyecatch.mieOf(style, "Fuda")
			local r = SentakuMaki.oouOf(16, 9, haba, s.thH, mie.X, mie.Y, FUDA_BAI)
			MakiKit.oku(fuda.e, r.x, r.y, r.width, r.height)
			fuda.num.Text = tostring(index)
			fuda.num.TextSize = s.num
			fuda.num.TextColor3 = if closed then IRO.TomariMoji else Ui.Color.Text
			fuda.num.Position = UDim2.new(0, if s.pc then 12 else 8, 1, if s.pc then -4 else -2)
			fuda.num.Size = UDim2.fromOffset(s.num, s.num * 1.1)
			fuda.kachi.Visible = kachi
			fuda.kachi.Position = UDim2.new(1, if s.pc then -8 else -4, 0, if s.pc then 8 else 4)
			fuda.kachi.Size = UDim2.fromOffset(s.seal, s.seal)
			fuda.kachiJi.Text = Moji.get("Selection.Maki.Kachi")
			fuda.kachiJi.TextSize = math.floor(s.seal * (if v.eigo then 0.3 else 0.54))
			fuda.kachiWa.Position = UDim2.fromOffset(s.seal * 0.09, s.seal * 0.09)
			fuda.kachiWa.Size = UDim2.new(1, -s.seal * 0.18, 1, -s.seal * 0.18)
			fuda.jo.Visible = closed ~= nil
			fuda.joScale.Scale = if s.pc then 1.5 else 1
			fuda.button.Selectable = v.leader and closed == nil
			fuda.button:SetAttribute("Sentaku", ima)
			fuda.button:SetAttribute("Toji", closed)
		end
	end

	local function egaku(v: MakiKit.Egaku)
		local s = v.s
		local stage = v.stage
		local me = v.me
		sentaku = v.state.stage
		local requester: SelectionRules.Requester = {
			phase = v.state.phase,
			isLeader = v.leader,
			waiting = me ~= nil and me.waiting,
		}
		for _, clan in Characters.clanIds do
			storyRejects[clan] = SelectionRules.checkStory(requester, clan, v.state.unlockedStages)
		end
		for _, item in Stages.sentakuOf(v.clan) do
			stageRejects[item.id] = SelectionRules.checkStage(requester, item.id, v.state.unlockedStages)
		end

		-- 絵
		local style = if stage then stage.eyecatch else nil
		if stage and style and not arts[stage.id] then
			local art = MakiKit.nuri({ Name = stage.id, BackgroundTransparency = 1, Parent = naka })
			StageEyecatch.add(art, style)
			arts[stage.id] = art
		end
		local hiraku = v.mitame == "Hiraku"
		local tatamu = v.mitame == "Tatamu"
		local mie = StageEyecatch.mieOf(style, if hiraku then "Hiraku" else "Hosoi")
		local r = SentakuMaki.oouOf(16, 9, v.width, s.h, mie.X, mie.Y, if tatamu then HOSOI_BAI else 1)
		for id, art in arts do
			local dasu = stage ~= nil and stage.id == id
			MakiKit.ugokasu(
				art,
				UDim2.fromOffset(r.x, r.y),
				UDim2.fromOffset(r.width, r.height),
				if dasu and art.Visible then MakiKit.utsuru(v) else nil
			)
			art.Visible = dasu
		end
		muji.haba(s.a * 2)
		muji.image.Visible = style == nil

		-- 番号（並びの順。並ばない試験用ステージには出さない）
		local ban: number? = nil
		for index, item in Stages.sentakuOf(v.clan) do
			if stage and item.id == stage.id then
				ban = index
			end
		end
		hosoiNum.Visible = tatamu and ban ~= nil
		hosoiNum.Text = if ban then tostring(ban) else ""
		hosoiNum.TextSize = s.slN
		hosoiNum.Position = UDim2.new(0, 0, 1, if s.pc then -10 else -4)
		hosoiNum.Size = UDim2.fromOffset(s.c, s.slN * 1.1)

		-- 敵の行と題字
		bun.Visible = not tatamu and v.mitame ~= "Maki" and stage ~= nil
		if stage then
			local hidari = if hiraku then s.thX elseif s.pc then 24 else 12
			local migi = if hiraku then s.thX elseif s.pc then 16 else 8
			local shita = if hiraku then s.ttlShita elseif s.pc then 26 else 12
			bun.Position = UDim2.fromOffset(hidari, s.h - shita)
			bun.Size = UDim2.fromOffset(v.width - hidari - migi, s.h - shita)
			local shippai = Players.LocalPlayer:GetAttribute(Progress.MIHOZON_ATTRIBUTE) == true
			hozon.Visible = shippai
			hozon.Text = if shippai then Progress.hozonShippaiText() else ""
			local takasa = s.ene + 8
			tekiGyo.Size = UDim2.new(1, 0, 0, takasa)
			tekiShirushi.TextSize = s.ene
			tekiShirushi.Size = UDim2.fromOffset(0, takasa)
			tekiYohaku.PaddingLeft = UDim.new(0, if s.pc then 8 else 5)
			tekiYohaku.PaddingRight = tekiYohaku.PaddingLeft
			tekiBun.TextSize = s.ene
			tekiBun.Size = UDim2.fromOffset(0, takasa)
			local gun = if stage.tekigunFuseru
				then Moji.get("Selection.Maki.NazoNoGun")
				else Characters.clanNameOf(stage.tekigun)
			local shuryo = stage.shuryo.tekigun
			tekiBun.Text = if shuryo then `{gun}  {Characters.nameOf(shuryo)}` else gun
			ttl.Text = Stages.nameOf(stage.id)
			ttl.TextSize = math.floor(
				if hiraku then s.ttl * (if v.eigo then 0.74 else 1) else s.ttlF * (if v.eigo then 0.8 else 1)
			)
		end

		tabRow.Visible = hiraku
		fudaRow.Visible = hiraku
		if hiraku then
			egakuTabs(v)
		end
		egakuFudas(v)
	end

	return {
		egaku = egaku,
		saisho = function(): GuiObject?
			local hajime: GuiObject? = nil
			for _, fuda in fudas do
				if fuda.button.Selectable then
					if fuda.id == sentaku then
						return fuda.button
					end
					hajime = hajime or fuda.button
				end
			end
			return hajime
		end,
	}
end

return MakiStage
