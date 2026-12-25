--!strict
-- 出撃前の画面（巻物。#603）の、忍計の面。上に持ち込む 3 つの枠、下に全部の忍計の札を系統ごとの列で並べる。
-- 札を押すと持ち込む・外す、枠を押すと外す（Remotes.SelectHikei）。判定はサーバーが行う。
--
-- - 手を付けていない人には、サーバーが配る 3 つが初めから入って見える（MemberState の hikeiKari。#603）
-- - 3 つそろったら残りの札を薄くする。押すと、送らずに上限の文を出す
-- - ほかのメンバーが選んだ札は暗くして、説明の代わりにその人の名前を出す（配られただけの仮の分は、使っていることにしない）
-- - 大きい画面は札に説明を添える。小さい画面は名前だけで、下の 1 行に、最後に触れた札の説明を出す。サーバーが忍計を渡せない
--   理由（MemberState の hikeiFusoku）は、どちらも下の行に出す
-- - 畳んだ面と出撃の段: 3 つの枠を下に積む
-- - 確認用に、札の Attribute の Jun（持ち込む順）で読める

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hikei = require(ReplicatedStorage.Shared.Hikei)
local Jukurendo = require(ReplicatedStorage.Shared.Jukurendo)
local RejectMessage = require(ReplicatedStorage.Shared.RejectMessage)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Ui = require(script.Parent.Parent.Ui)
local MakiKit = require(script.Parent.MakiKit)
local SectionKit = require(script.Parent.SectionKit)

local MakiNinkei = {}

local IRO = MakiKit.IRO

type Card = {
	id: string,
	retsu: number,
	gyo: number,
	button: TextButton,
	stroke: UIStroke,
	namae: TextLabel,
	setsumei: TextLabel,
	ban: TextLabel,
}
type Waku = {
	button: TextButton,
	stroke: UIStroke,
	ban: TextLabel,
	namae: TextLabel,
}

function MakiNinkei.build(
	context: SectionKit.Context,
	naka: Frame
): { egaku: (v: MakiKit.Egaku) -> (), saisho: () -> GuiObject? }
	local asanoha = MakiKit.asanoha(0.9)
	asanoha.image.Parent = naka
	local fudaRow = MakiKit.nuri({
		Name = "Cards",
		ZIndex = 2,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Parent = naka,
	})
	local wakuRow = MakiKit.nuri({
		Name = "Waku",
		ZIndex = 2,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Parent = naka,
	})
	local shita = Ui.text({
		Name = "Shita",
		ZIndex = 2,
		TextColor3 = IRO.Usu,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = naka,
	})

	-- 本人が持ち込む忍計（順）、選べる忍計、ほかのメンバーが選んだ忍計と選んだ人の名前
	local mine: { string } = {}
	local ownerOf: { [string]: string } = {}
	-- 最後に触れた札（小さい画面の説明の行に出す）
	local fureta: string? = nil
	local mae: MakiKit.Egaku? = nil

	local function egakuShita(v: MakiKit.Egaku)
		local riyu = if v.me then v.me.hikeiFusoku else nil
		local id = fureta or mine[#mine]
		shita.Text = if riyu then Hikei.fusokuTextOf(riyu) elseif v.s.pc or not id then "" else Hikei.tanbunOf(id)
		shita.TextColor3 = if riyu then Ui.Color.Accent else IRO.Usu
	end
	local function fureru(id: string)
		fureta = id
		if mae then
			egakuShita(mae)
		end
	end

	local function kaeru(id: string)
		local selected = table.find(mine, id) == nil
		fureru(id)
		if selected and #mine >= Hikei.MOCHIKOMI_MAX then
			SoundPlayer.playUi("Cancel")
			context.notify(RejectMessage.of("HikeiLimit"))
			return
		end
		SoundPlayer.playUi(if selected then "Confirm" else "Cancel")
		context.send("SelectHikei", id, selected)
	end

	local wakus: { Waku } = {}
	for index = 1, Hikei.MOCHIKOMI_MAX do
		local button, stroke = MakiKit.botan({ Name = `Waku{index}`, Text = "", Parent = wakuRow })
		local ban = MakiKit.ban("Ban", IRO.Ji, IRO.Kami)
		ban.Text = tostring(index)
		ban.Parent = button
		local namae = Ui.text({ Name = "Namae", Font = Ui.Font.Heavy, TextWrapped = true, Parent = button })
		button.Activated:Connect(function()
			local id = mine[index]
			if id then
				kaeru(id)
			end
		end)
		table.insert(wakus, { button = button, stroke = stroke, ban = ban, namae = namae })
	end

	local cards: { Card } = {}
	local gyoKazu = 1
	for retsu, keito in Jukurendo.keitoList do
		local def = Jukurendo.keitoDef(keito)
		local gyo = 0
		for _, entry in if def then def.Hikei else {} do
			if not Hikei.get(entry.Id) then
				continue
			end
			local id = entry.Id
			gyo += 1
			local button, stroke = MakiKit.botan({ Name = id, Text = "", Parent = fudaRow })
			local card: Card = {
				id = id,
				retsu = retsu,
				gyo = gyo,
				button = button,
				stroke = stroke,
				namae = Ui.text({
					Name = "Namae",
					Font = Ui.Font.Heavy,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Parent = button,
				}),
				setsumei = Ui.text({
					Name = "Setsumei",
					TextColor3 = IRO.Usu,
					TextWrapped = true,
					TextTruncate = Enum.TextTruncate.AtEnd,
					TextYAlignment = Enum.TextYAlignment.Top,
					Parent = button,
				}),
				ban = MakiKit.ban("Ban", IRO.Ji, IRO.Kin),
			}
			card.ban.Parent = button
			button.Activated:Connect(function()
				kaeru(id)
			end)
			button.SelectionGained:Connect(function()
				fureru(id)
			end)
			table.insert(cards, card)
		end
		gyoKazu = math.max(gyoKazu, gyo)
	end

	-- 持ち込む 3 つの枠。開いた面では上に横並び、ほかでは下に積む
	local function egakuWaku(v: MakiKit.Egaku)
		local s = v.s
		local hiraku = v.mitame == "Hiraku"
		local tatamu = v.mitame == "Tatamu"
		local kazu = #wakus
		for index, waku in wakus do
			local id = mine[index]
			local w, h, moji, ban
			if hiraku then
				w = (v.width - s.sx - s.hx - s.gap * (kazu - 1)) / kazu
				h = s.sh
				moji, ban = if s.pc then 24 else 15, if s.pc then 34 else 22
				MakiKit.oku(waku.button, s.sx + (index - 1) * (w + s.gap), s.sy, w, h)
			else
				local yoko = if tatamu then (if s.pc then 8 else 4) else (if s.pc then 16 else 8)
				local aida = if tatamu then (if s.pc then 8 else 4) else (if s.pc then 12 else 6)
				w = v.width - yoko * 2
				h = if tatamu then (if s.pc then 84 else 44) else (if s.pc then 96 else 48)
				moji = if tatamu then (if s.pc then 17 else 12) else (if s.pc then 23 else 14)
				ban = if tatamu then 0 elseif s.pc then 34 else 22
				local y = s.h - (if s.pc then 26 else 12) - (kazu - index + 1) * h - (kazu - index) * aida
				MakiKit.oku(waku.button, yoko, y, w, h)
			end
			local ari = id ~= nil
			waku.button.BackgroundColor3 = if ari then IRO.Erabi else IRO.Men
			waku.button.BackgroundTransparency = if ari then 0 else 0.4
			waku.button.AutoButtonColor = ari
			waku.button.Selectable = hiraku and ari
			waku.stroke.Color = if ari then IRO.Kin else IRO.Waku
			waku.stroke.Thickness = if ari then 2 else 1
			waku.stroke.Transparency = if ari then 0 else 0.3
			waku.ban.Visible = ban > 0
			waku.ban.TextSize = if s.pc then 19 else 13
			local hashi = if s.pc then 16 else 10
			waku.ban.AnchorPoint = Vector2.new(0, 0.5)
			waku.ban.Position = UDim2.new(0, hashi, 0.5, 0)
			waku.ban.Size = UDim2.fromOffset(ban, ban)
			waku.namae.Text = if id then Hikei.nameOf(id) else ""
			waku.namae.TextXAlignment = if tatamu then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
			local hidari = if tatamu then 2 else hashi + ban + (if s.pc then 12 else 8)
			waku.namae.Position = UDim2.fromOffset(hidari, 0)
			local haba = w - hidari - (if tatamu then 2 else 6)
			waku.namae.Size = UDim2.new(0, haba, 1, 0)
			if tatamu then
				waku.namae.TextSize = if v.eigo then moji - 3 else moji
			else
				Ui.osameru(waku.namae, haba, moji, 11)
			end
		end
	end

	local function egakuCards(v: MakiKit.Egaku)
		local s = v.s
		local learned = Hikei.selectable()
		local ippai = #mine >= Hikei.MOCHIKOMI_MAX
		-- 小さい画面の英語は、題の札が長く下りるので、札の右から並べる
		local hidari = if v.eigo and not s.pc then s.sx else s.hx
		local retsuKazu = math.max(#Jukurendo.keitoList, 1)
		local w = (v.width - hidari - s.hx - s.gap * (retsuKazu - 1)) / retsuKazu
		-- 行が 3 つでなくても、同じ高さの範囲に分ける
		local h = (s.chh * 3 + s.gap * 2 - s.gap * (gyoKazu - 1)) / gyoKazu
		for _, card in cards do
			local jun = table.find(mine, card.id)
			local owner = ownerOf[card.id]
			local oboeta = table.find(learned, card.id) ~= nil
			local usui = jun == nil and (ippai or owner ~= nil or not oboeta)
			MakiKit.oku(card.button, hidari + (card.retsu - 1) * (w + s.gap), s.cy + (card.gyo - 1) * (h + s.gap), w, h)
			local ususa = if usui then 0.5 else 0
			card.button.BackgroundColor3 = if jun then IRO.Erabi else IRO.Fuda
			card.button.BackgroundTransparency = ususa
			card.button.Selectable = v.mitame == "Hiraku" and oboeta
			card.stroke.Color = if jun then IRO.Kin else IRO.FudaWaku
			card.stroke.Thickness = if jun then 3 else 1
			card.stroke.Transparency = ususa
			local x = if s.pc then 18 else 12
			local ban = if s.pc then 30 else 22
			card.namae.Text = Hikei.nameOf(card.id)
			card.namae.TextTransparency = ususa
			local haba = w - x * 2 - ban
			card.namae.Size = UDim2.fromOffset(haba, s.hn * 1.2)
			Ui.osameru(card.namae, haba, s.hn, 11)
			card.setsumei.Text = if owner and not jun then owner elseif s.pc then Hikei.tanbunOf(card.id) else ""
			card.setsumei.Visible = card.setsumei.Text ~= ""
			card.setsumei.TextSize = s.hd
			card.setsumei.TextTransparency = ususa
			local setsuTakasa = if s.pc then s.hd * 2.5 else s.hd * 1.3
			local kei = s.hn * 1.2 + (if card.setsumei.Visible then setsuTakasa + 4 else 0)
			local y = (h - kei) / 2
			card.namae.Position = UDim2.fromOffset(x, y)
			card.setsumei.Position = UDim2.fromOffset(x, y + s.hn * 1.2 + 4)
			card.setsumei.Size = UDim2.fromOffset(w - x * 2, setsuTakasa)
			card.ban.Visible = jun ~= nil
			card.ban.Text = if jun then tostring(jun) else ""
			card.ban.TextSize = if s.pc then 17 else 13
			card.ban.AnchorPoint = Vector2.new(1, if s.pc then 0 else 0.5)
			card.ban.Position = if s.pc then UDim2.new(1, -10, 0, 10) else UDim2.new(1, -8, 0.5, 0)
			card.ban.Size = UDim2.fromOffset(ban, ban)
			card.button:SetAttribute("Jun", jun)
		end
	end

	local function egaku(v: MakiKit.Egaku)
		mae = v
		local s = v.s
		mine = if v.me then v.me.hikei else {}
		table.clear(ownerOf)
		for _, member in v.state.members do
			if member.userId ~= Players.LocalPlayer.UserId and not member.hikeiKari then
				for _, id in member.hikei do
					ownerOf[id] = member.name
				end
			end
		end
		asanoha.haba(s.a * 2)
		local hiraku = v.mitame == "Hiraku"
		if not hiraku then
			fureta = nil
		end
		fudaRow.Visible = hiraku
		wakuRow.Visible = v.mitame ~= "Maki"
		shita.Visible = hiraku
		shita.TextSize = if s.pc then 16 else 13
		MakiKit.oku(shita, s.hx, s.h - (if s.pc then 27 else 34), v.width - s.hx * 2, 24)
		egakuWaku(v)
		egakuCards(v)
		egakuShita(v)
	end

	return {
		egaku = egaku,
		saisho = function(): GuiObject?
			local hajime: GuiObject? = nil
			for _, card in cards do
				if card.id == mine[1] and card.button.Selectable then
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

return MakiNinkei
