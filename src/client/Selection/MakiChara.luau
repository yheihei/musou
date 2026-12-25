--!strict
-- 出撃前の画面（巻物。#603）の、キャラの面。選べるクランの操作キャラクターを縦の面で横に並べ、押すと Remotes.SelectCharacter で
-- 選ぶ。選べるか（首領・NPC・ほかのメンバーとの重なりなど）はサーバーが判定する（暗くする理由は SelectionRules.checkCharacter を
-- クライアントでも呼んで出す）。立ち絵は公式原画の透過版（KaoGraphic.tachieOf）、地は原画の地の色（KaoGraphic.jiOf）。
--
-- - 開いた面: 選んだ人の面が広がり、金の枠と奥義の名前が出る。選べない人は暗くして、頭の上に、ほかのメンバーが選んでいれば
--   その人の名前、ほかは短い理由を白い札で出す
-- - 並べた人の目は、選んだ人もほかの人も同じ高さにそろえる（絵ごとの目の高さは KaoGraphic.meOf）。高さは、目がいちばん低い
--   絵の下端が暗がりより上に出ない所で決める
-- - 畳んだ面と出撃の段: 選んだ人だけを出す
-- - 確認用に、面の Attribute の Sentaku で本人が選んでいるかを読める

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Characters = require(ReplicatedStorage.Shared.Characters)
local KaoGraphic = require(ReplicatedStorage.Shared.KaoGraphic)
local Moji = require(ReplicatedStorage.Shared.Moji)
local SelectionRules = require(ReplicatedStorage.Shared.SelectionRules)
local SentakuMaki = require(ReplicatedStorage.Shared.SentakuMaki)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Ui = require(script.Parent.Parent.Ui)
local MakiKit = require(script.Parent.MakiKit)
local SectionKit = require(script.Parent.SectionKit)

local MakiChara = {}

local IRO = MakiKit.IRO
-- 札に添える短い理由。載っていない理由は出さない（知らせの文で伝える）
local SHORT_REASONS: { [string]: string } = Moji.hyoOf({
	Shuryo = "Selection.Character.Reason.Shuryo",
	NpcInStage = "Selection.Character.Reason.NpcInStage",
	OtherClan = "Selection.Character.Reason.OtherClan",
	NotPlayable = "Selection.Character.Reason.NotPlayable",
	UnknownCharacter = "Selection.Character.Reason.UnknownCharacter",
})
-- 立ち絵の下の暗がり（下へいくほど暗い）
local KAGE = { { 0, 1 }, { 0.62, 0.08 }, { 1, 0.05 } }
-- 英語の名前の、日本語に対する大きさ
local EIGO_NAMAE = 0.76

-- 立ち絵・暗がり・名前。面 1 つぶん
type Sugata = {
	frame: Frame,
	e: ImageLabel,
	kage: Frame,
	namae: TextLabel,
	set: (id: string) -> (),
}
type Card = {
	id: string,
	button: TextButton,
	sugata: Sugata,
	ougi: Frame,
	ougiJi: TextLabel,
	ougiNa: TextLabel,
	maku: Frame,
	fuda: TextLabel,
	waku: MakiKit.Uchiwaku,
}

local function buildSugata(name: string): Sugata
	local e: ImageLabel = Ui.create("ImageLabel", {
		Name = "Tachie",
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = 1,
	})
	local kage = MakiKit.kage("Kage", false, KAGE)
	kage.ZIndex = 2
	kage.AnchorPoint = Vector2.new(0, 1)
	kage.Position = UDim2.fromScale(0, 1)
	local namae = MakiKit.mincho({
		Name = "Namae",
		ZIndex = 3,
		AnchorPoint = Vector2.new(0, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local frame = MakiKit.nuri({
		Name = name,
		Size = UDim2.fromScale(1, 1),
		ClipsDescendants = true,
	}, { e, kage, namae })
	return {
		frame = frame,
		e = e,
		kage = kage,
		namae = namae,
		set = function(id: string)
			local tachie = KaoGraphic.tachieOf(id)
			e.Image = if tachie then `rbxassetid://{tachie}` else KaoGraphic.imageOf(id, "Tsujo") or ""
			frame.BackgroundColor3 = Color3.fromHex(KaoGraphic.jiOf(id))
			namae.Text = Characters.nameOf(id)
		end,
	}
end

local function buildCard(id: string, onPress: (string) -> ()): Card
	local button, stroke = MakiKit.botan({
		Name = id,
		Text = "",
		BackgroundTransparency = 1,
		SelectionImageObject = MakiKit.uchiFocus(),
	})
	stroke.Enabled = false
	local sugata = buildSugata("Sugata")
	sugata.frame.Parent = button
	local ougiJi = Ui.text({
		Name = "Ji",
		LayoutOrder = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Font = Ui.Font.Heavy,
		TextColor3 = IRO.Kin,
		MojiKey = "Hud.OugiLabel",
	})
	local ougiNa = Ui.text({
		Name = "Na",
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.X,
		Font = Ui.Font.Bold,
	})
	local ougi = MakiKit.nuri({
		Name = "Ougi",
		ZIndex = 4,
		AnchorPoint = Vector2.new(0, 1),
		BackgroundTransparency = 1,
		Parent = button,
	}, {
		Ui.create("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 8),
		}),
		ougiJi,
		ougiNa,
	})
	local maku = MakiKit.nuri({
		Name = "Maku",
		ZIndex = 5,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = IRO.Men,
		BackgroundTransparency = 0.3,
		Parent = button,
	})
	local fuda = Ui.text({
		Name = "Riyu",
		ZIndex = 6,
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = IRO.Kami,
		BackgroundTransparency = 0,
		Font = Ui.Font.Bold,
		TextColor3 = IRO.Ji,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = button,
	})
	local waku = MakiKit.uchiwaku("Kinwaku", 7)
	waku.frame.Parent = button
	button.Activated:Connect(function()
		onPress(id)
	end)
	return {
		id = id,
		button = button,
		sugata = sugata,
		ougi = ougi,
		ougiJi = ougiJi,
		ougiNa = ougiNa,
		maku = maku,
		fuda = fuda,
		waku = waku,
	}
end

function MakiChara.build(
	context: SectionKit.Context,
	naka: Frame
): { egaku: (v: MakiKit.Egaku) -> (), saisho: () -> GuiObject? }
	local row = MakiKit.nuri({
		Name = "Characters",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Parent = naka,
	})
	-- 畳んだ面と出撃の段で出す、選んだ 1 人
	local hitori = buildSugata("Hitori")
	hitori.frame.Parent = naka

	local function onPress(id: string)
		SoundPlayer.playUi("Confirm")
		context.send("SelectCharacter", id)
	end

	local cards: { Card } = {}
	local narabi = ""
	local mineId: string? = nil

	local function egaku(v: MakiKit.Egaku)
		local s = v.s
		local me = v.me
		local maeId = mineId
		mineId = if me then me.character else nil
		local hiraku = v.mitame == "Hiraku"
		local namaeBai = if v.eigo then EIGO_NAMAE else 1

		-- 並べる操作キャラクター（ストーリーのクランだけ。#624）
		local ids: { string } = {}
		for _, character in Characters.playableOf(if v.stage then v.stage.clan else v.clan) do
			table.insert(ids, character.id)
		end
		local key = table.concat(ids, "/")
		if key ~= narabi then
			narabi = key
			for _, card in cards do
				card.button:Destroy()
			end
			table.clear(cards)
			for _, id in ids do
				local card = buildCard(id, onPress)
				card.button.Parent = row
				table.insert(cards, card)
			end
		end

		row.Visible = hiraku
		local requester: SelectionRules.Requester = {
			phase = v.state.phase,
			isLeader = v.leader,
			waiting = me ~= nil and me.waiting,
		}
		-- ほかのメンバーが選んだキャラクターと、選んだ人の名前
		local ownerOf: { [string]: string } = {}
		local takenByOthers: { string } = {}
		for _, member in v.state.members do
			if member ~= me and member.character then
				ownerOf[member.character] = member.name
				table.insert(takenByOthers, member.character)
			end
		end
		local erabi = table.find(ids, mineId or "") ~= nil
		local cs, co = SentakuMaki.charaHaba(#cards, v.width, s.csBai, erabi)
		-- 目をそろえる高さ
		local meHikui = 0
		for _, id in ids do
			meHikui = math.max(meHikui, KaoGraphic.meOf(id))
		end
		local meY = s.h - s.tShita - s.tO * (1 - meHikui)
		local x = 0
		for _, card in cards do
			local mine = card.id == mineId
			local haba = if mine then cs else co
			MakiKit.ugokasu(
				card.button,
				UDim2.fromOffset(x, 0),
				UDim2.fromOffset(haba, s.h),
				if hiraku and maeId ~= mineId then MakiKit.HIROGARU else nil
			)
			x += haba
			local sugata = card.sugata
			sugata.set(card.id)
			local okisa = if mine then s.tS elseif erabi then s.tO else (s.tS + s.tO) / 2
			MakiKit.ugokasu(
				sugata.e,
				UDim2.new(0.5, 0, 0, meY + okisa * (1 - KaoGraphic.meOf(card.id))),
				UDim2.fromOffset(okisa, okisa),
				if hiraku and maeId ~= mineId then MakiKit.HIROGARU else nil
			)
			sugata.kage.Size = UDim2.new(1, 0, 0, if s.pc then 190 else 92)
			local ougiTakasa = s.ou + 8
			local shita = if s.pc then 24 else 10
			local moji = (if mine then s.nmS else s.nmO) * namaeBai
			sugata.namae.Position = UDim2.new(0, 4, 1, -(shita + (if mine then ougiTakasa else 0)))
			sugata.namae.Size = UDim2.new(1, -8, 0, moji * 1.25)
			MakiKit.osameru(sugata.namae, haba - 12, moji)
			card.ougi.Visible = mine
			card.ougi.Position = UDim2.new(0, 0, 1, -shita + 4)
			card.ougi.Size = UDim2.new(1, 0, 0, ougiTakasa)
			card.ougiJi.Size = UDim2.fromScale(0, 1)
			card.ougiJi.TextSize = s.ou
			card.ougiNa.Size = UDim2.fromScale(0, 1)
			card.ougiNa.TextSize = s.ou
			local character = Characters.get(card.id)
			card.ougiNa.Text = if character then Characters.ougiNameOf(character.ougi) else ""

			local reject = SelectionRules.checkCharacter(requester, card.id, v.stage, takenByOthers)
			local kurai = reject ~= nil and not mine
			card.maku.Visible = kurai
			card.fuda.Text = if mine
				then ""
				elseif ownerOf[card.id] then ownerOf[card.id]
				elseif reject then SHORT_REASONS[reject] or ""
				else ""
			card.fuda.Visible = card.fuda.Text ~= ""
			card.fuda.TextSize = if s.pc then 16 else 13
			card.fuda.Position = UDim2.new(0.5, 0, 0, if s.pc then 150 else 70)
			card.fuda.Size = UDim2.new(1, if s.pc then -28 else -14, 0, if s.pc then 30 else 24)
			card.waku.frame.Visible = mine
			card.waku.set(if s.pc then 5 else 4, IRO.Kin)
			card.button.Selectable = hiraku and not kurai
			card.button:SetAttribute("Sentaku", mine)
		end

		-- 畳んだ面と出撃の段
		hitori.frame.Visible = (v.mitame == "Tatamu" or v.mitame == "Narabu") and mineId ~= nil
		if mineId then
			hitori.set(mineId)
			local tatamu = v.mitame == "Tatamu"
			local okisa = if tatamu then s.tC else s.tF
			-- 絵は面の幅が動いている間も、動き終わった場所に置く
			hitori.e.Position =
				UDim2.fromOffset(if tatamu then s.c * 0.43 else v.width / 2, if tatamu then s.h else s.h - s.tShita)
			hitori.e.Size = UDim2.fromOffset(okisa, okisa)
			hitori.kage.Visible = not tatamu
			hitori.kage.Size = UDim2.new(1, 0, 0, if s.pc then 190 else 90)
			hitori.namae.Visible = not tatamu
			hitori.namae.Position = UDim2.new(0, 0, 1, if s.pc then -26 else -12)
			local moji = s.nmS * (if v.eigo then 0.62 else 1)
			hitori.namae.Size = UDim2.fromOffset(v.width, moji * 1.25)
			MakiKit.osameru(hitori.namae, v.width - 16, moji)
		end
	end

	return {
		egaku = egaku,
		saisho = function(): GuiObject?
			local hajime: GuiObject? = nil
			for _, card in cards do
				if card.id == mineId and card.button.Selectable then
					return card.button
				end
				if card.button.Selectable then
					hajime = hajime or card.button
				end
			end
			return hajime
		end,
	}
end

return MakiChara
