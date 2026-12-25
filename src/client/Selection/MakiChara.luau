--!strict
-- 出撃前の画面（#647）の、「キャラをえらぶ」。シナリオのクランの操作キャラクターを縦長の札で横に並べ、押すと Remotes.SelectCharacter で
-- 選ぶ。選べるか（ほかのメンバーとの重なりなど）はサーバーが判定する（SelectionRules.checkCharacter をクライアントでも呼び、
-- 選べなければ送らずに理由を出す）。立ち絵は公式原画の透過版（KaoGraphic.tachieOf）、地は原画の地の色（KaoGraphic.jiOf）。
--
-- - 札の場所と幅は、誰を選んでも変えない。選んだ人は金の枠で少し持ち上げ、絵を大きくし、奥義の名前を出す。ほかの人は少し暗くする
-- - 選べない人は、色を落として暗くし、頭の上の白い札に、選んだメンバーの名前か短い理由を出す
-- - 並べた人の目は同じ高さにそろえる（絵ごとの目の高さは KaoGraphic.meOf）
-- - 確認用に、札の Attribute の Sentaku で本人が選んでいるかを読める

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Characters = require(ReplicatedStorage.Shared.Characters)
local KaoGraphic = require(ReplicatedStorage.Shared.KaoGraphic)
local Moji = require(ReplicatedStorage.Shared.Moji)
local RejectMessage = require(ReplicatedStorage.Shared.RejectMessage)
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
-- 英語の名前の、日本語に対する大きさ
local EIGO = 0.8
-- 札の明るさ（ほかの人を選んでいる時・選べない時）と、選べない札に残す色の濃さ
local KURAI = 0.74
local DAME = 0.36
local DAME_IRO = 0.12
-- 選んだ人の、絵と名前の大きさと、持ち上げる高さ（札の高さに対する比）
local E_BAI = 1.07
local NA_BAI = 1.12
local AGARU = 0.016

type Card = {
	id: string,
	button: TextButton,
	ugoki: MakiKit.Ugoki,
	e: ImageLabel,
	kage: Frame,
	na: TextLabel,
	ougi: Frame,
	ougiJi: TextLabel,
	ougiNa: TextLabel,
	fuda: TextLabel,
	waku: MakiKit.Uchiwaku,
}

-- 地の色を、明るさ akarusa・色の濃さ kosa にする
local function someru(color: Color3, akarusa: number, kosa: number): Color3
	local hai = color.R * 0.3 + color.G * 0.59 + color.B * 0.11
	return Color3.new(hai, hai, hai):Lerp(color, kosa):Lerp(Color3.new(), 1 - akarusa)
end

local function buildCard(id: string, naka: Frame): Card
	local button, stroke = MakiKit.botan({
		Name = id,
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 0,
		SelectionImageObject = MakiKit.fokasu(),
		Parent = naka,
	})
	stroke.Enabled = false
	local sugata = MakiKit.kiri("Sugata", button)
	local tachie = KaoGraphic.tachieOf(id)
	local e: ImageLabel = Ui.create("ImageLabel", {
		Name = "Tachie",
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		Image = if tachie then `rbxassetid://{tachie}` else KaoGraphic.imageOf(id, "Tsujo") or "",
		Parent = sugata,
	})
	local kage = MakiKit.kage("Kage", false, { { 0, 1 }, { 0.55, 1 }, { 0.87, 0.12 }, { 1, 0.1 } })
	kage.ZIndex = 2
	kage.Parent = sugata
	local ougiJi = Ui.text({
		Name = "Ji",
		LayoutOrder = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		Font = Ui.Font.Heavy,
		TextColor3 = IRO.Kin,
		MojiKey = "Hud.OugiLabel",
	})
	local ougiNa = Ui.text({
		Name = "Na",
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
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
			Padding = UDim.new(0, 7),
		}),
		ougiJi,
		ougiNa,
	})
	local waku = MakiKit.uchiwaku("Kinwaku", 6)
	waku.frame.Parent = button
	return {
		id = id,
		button = button,
		ugoki = MakiKit.ugoki(button),
		e = e,
		kage = kage,
		na = MakiKit.mincho({
			Name = "Namae",
			ZIndex = 4,
			AnchorPoint = Vector2.new(0, 1),
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = "",
			Parent = button,
		}),
		ougi = ougi,
		ougiJi = ougiJi,
		ougiNa = ougiNa,
		fuda = Ui.text({
			Name = "Riyu",
			ZIndex = 5,
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = IRO.Kami,
			BackgroundTransparency = 0,
			Font = Ui.Font.Bold,
			TextColor3 = IRO.Ji,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = button,
		}),
		waku = waku,
	}
end

function MakiChara.build(context: SectionKit.Context, naka: Frame): MakiKit.Bubun
	local cards: { Card } = {}
	local narabi = ""
	local mineId: string? = nil
	-- 選べない理由
	local riyu: { [string]: SelectionRules.Reject? } = {}

	local function egaku(v: MakiKit.Egaku)
		local s = v.s
		local me = v.me
		local maeId = mineId
		mineId = if me then me.character else nil

		-- 並べる操作キャラクター（シナリオのクランだけ。#624）
		local ids: { string } = {}
		local meHikui = 0
		for _, character in Characters.playableOf(if v.stage then v.stage.clan else v.clan) do
			table.insert(ids, character.id)
			meHikui = math.max(meHikui, KaoGraphic.meOf(character.id))
		end
		local key = table.concat(ids, "/")
		if key ~= narabi then
			narabi = key
			for _, card in cards do
				card.button:Destroy()
			end
			table.clear(cards)
			for _, id in ids do
				local card = buildCard(id, naka)
				card.button.Activated:Connect(function()
					local reject = riyu[id]
					if reject and id ~= mineId then
						SoundPlayer.playUi("Cancel")
						context.notify(RejectMessage.of(reject), card.button)
						return
					end
					SoundPlayer.playUi("Confirm")
					context.send("SelectCharacter", id)
				end)
				table.insert(cards, card)
			end
		end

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
		-- 選んだ人が替わった時だけ、なめらかに動かす
		local info = if maeId ~= mineId and not v.iri then MakiKit.HIROGARU else nil
		local n = SentakuMaki.charaNarabi(s, #cards, meHikui)
		for index, card in cards do
			local r = n.fuda[index]
			local mine = card.id == mineId
			local reject = SelectionRules.checkCharacter(requester, card.id, v.stage, takenByOthers)
			riyu[card.id] = reject
			local dame = reject ~= nil and not mine
			card.ugoki.oku(
				{ x = r.x, y = r.y - (if mine then r.height * AGARU else 0), width = r.width, height = r.height },
				info
			)
			if v.iri then
				card.ugoki.iri(index)
			end
			local akarusa = if dame then DAME elseif erabi and not mine then KURAI else 1
			local ji = someru(Color3.fromHex(KaoGraphic.jiOf(card.id)), akarusa, if dame then DAME_IRO else 1)
			local e = Color3.new(akarusa, akarusa, akarusa)
			if info then
				TweenService:Create(card.button, info, { BackgroundColor3 = ji }):Play()
				TweenService:Create(card.e, info, { ImageColor3 = e }):Play()
			else
				card.button.BackgroundColor3 = ji
				card.e.ImageColor3 = e
			end
			-- 目の高さを動かさずに、選んだ人の絵を大きくする
			local okisa = n.okisa * (if mine then E_BAI else 1)
			MakiKit.ugokasu(
				card.e,
				UDim2.new(0.5, 0, 0, n.me - okisa * KaoGraphic.meOf(card.id)),
				UDim2.fromOffset(okisa, okisa),
				info
			)
			card.na.Text = Characters.nameOf(card.id)
			card.na.TextColor3 = if dame then IRO.Kurai else Color3.new(1, 1, 1)
			local moji = s.nm * (if mine then NA_BAI else 1) * (if v.eigo then EIGO else 1)
			card.na.Position =
				UDim2.new(0, 4, 1, if mine then (if s.pc then -42 else -22) else (if s.pc then -18 else -7))
			card.na.Size = UDim2.new(1, -8, 0, moji * 1.25)
			MakiKit.osameru(card.na, r.width - 14, math.floor(moji))
			card.ougi.Visible = mine
			card.ougi.Position = UDim2.new(0, 0, 1, if s.pc then -14 else -7)
			card.ougi.Size = UDim2.new(1, 0, 0, s.ou * 1.2)
			card.ougiJi.TextSize = s.ou
			card.ougiNa.TextSize = s.ou
			local character = Characters.get(card.id)
			card.ougiNa.Text = if character then Characters.ougiNameOf(character.ougi) else ""
			card.fuda.Text = if not dame
				then ""
				elseif ownerOf[card.id] then ownerOf[card.id]
				else SHORT_REASONS[reject :: string] or ""
			card.fuda.Visible = card.fuda.Text ~= ""
			card.fuda.TextSize = if s.pc then 23 else 17
			card.fuda.Position = UDim2.fromScale(0.5, 0.1)
			card.fuda.Size = UDim2.new(0.76, 0, 0, if s.pc then 34 else 24)
			card.waku.frame.Visible = mine
			card.waku.set(if s.pc then 7 else 4, IRO.Kin)
			card.button:SetAttribute("Sentaku", mine)
		end
	end

	return {
		egaku = egaku,
		saisho = function(): GuiObject?
			local hajime: GuiObject? = nil
			for _, card in cards do
				if card.id == mineId then
					return card.button
				end
				if riyu[card.id] == nil then
					hajime = hajime or card.button
				end
			end
			-- 全員が選べない時も、理由を読めるように先頭を選ぶ
			return hajime or (if cards[1] then cards[1].button else nil)
		end,
	}
end

return MakiChara
