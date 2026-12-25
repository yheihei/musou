--!strict
-- 出撃前の画面（#647）の、「忍計を 3 つえらぶ」。キャラの画面の忍計のボタンから寄り道で開き、決定で戻る。上に持ち込む 3 つの枠、
-- 下に全部の忍計の札を系統ごとの列で並べる。札を押すと持ち込む・外す、枠を押すと外す（Remotes.SelectHikei）。判定はサーバーが行う。
--
-- - 手を付けていない人には、サーバーが配る 3 つが初めから入って見える（MemberState の hikeiKari。#603）
-- - 3 つそろったら残りの札を薄くする。押すと、送らずに上限の文を出す
-- - ほかのメンバーが選んだ札は暗くして、説明の代わりにその人の名前を出す（配られただけの仮の分は、使っていることにしない）
-- - サーバーが忍計を渡せない理由（MemberState の hikeiFusoku）は、決定の左に出す
-- - 確認用に、札の Attribute の Jun（持ち込む順）で読める

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hikei = require(ReplicatedStorage.Shared.Hikei)
local Jukurendo = require(ReplicatedStorage.Shared.Jukurendo)
local RejectMessage = require(ReplicatedStorage.Shared.RejectMessage)
local SentakuMaki = require(ReplicatedStorage.Shared.SentakuMaki)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local InputMap = require(ReplicatedStorage.Shared.InputMap)
local MenuHint = require(script.Parent.Parent.MenuHint)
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
	ugoki: MakiKit.Ugoki,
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

-- onKettei は決定を押した時
function MakiNinkei.build(context: SectionKit.Context, naka: Frame, onKettei: () -> ()): MakiKit.Bubun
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
		Font = Ui.Font.Bold,
		TextColor3 = Ui.Color.Accent,
		TextWrapped = true,
		Parent = naka,
	})
	local kettei, ketteiStroke = MakiKit.botan({
		Name = "Kettei",
		ZIndex = 2,
		AutoButtonColor = false,
		BackgroundColor3 = IRO.Shu,
		BackgroundTransparency = 0,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "",
		SelectionImageObject = MakiKit.fokasu(),
		Parent = naka,
	})
	ketteiStroke.Enabled = false
	kettei.FontFace = MakiKit.MINCHO
	MenuHint.decorate(kettei, { binding = InputMap.ShutsugekiHe, text = "Selection.Maki.Kettei" })
	local ketteiUgoki = MakiKit.ugoki(kettei)
	kettei.Activated:Connect(onKettei)

	-- 本人が持ち込む忍計（順）、選べる忍計、ほかのメンバーが選んだ忍計と選んだ人の名前
	local mine: { string } = {}
	local ownerOf: { [string]: string } = {}
	local function kaeru(id: string, button: GuiObject)
		local selected = table.find(mine, id) == nil
		if selected and #mine >= Hikei.MOCHIKOMI_MAX then
			SoundPlayer.playUi("Cancel")
			context.notify(RejectMessage.of("HikeiLimit"), button)
			return
		end
		SoundPlayer.playUi(if selected then "Confirm" else "Cancel")
		context.send("SelectHikei", id, selected)
	end

	local wakus: { Waku } = {}
	for index = 1, Hikei.MOCHIKOMI_MAX do
		local button, stroke = MakiKit.botan({
			Name = `Waku{index}`,
			Text = "",
			SelectionImageObject = MakiKit.fokasu(),
			Parent = wakuRow,
		})
		local ban = MakiKit.ban("Ban", IRO.Ji, IRO.Kami)
		ban.Text = tostring(index)
		ban.Parent = button
		local namae = Ui.text({ Name = "Namae", Font = Ui.Font.Heavy, TextWrapped = true, Parent = button })
		button.Activated:Connect(function()
			local id = mine[index]
			if id then
				kaeru(id, button)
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
			local button, stroke = MakiKit.botan({
				Name = id,
				Text = "",
				SelectionImageObject = MakiKit.fokasu(),
				Parent = fudaRow,
			})
			local card: Card = {
				id = id,
				retsu = retsu,
				gyo = gyo,
				button = button,
				ugoki = MakiKit.ugoki(button),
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
				kaeru(id, button)
			end)
			table.insert(cards, card)
		end
		gyoKazu = math.max(gyoKazu, gyo)
	end

	local function egakuWaku(v: MakiKit.Egaku, n: SentakuMaki.NinkeiNarabi)
		local s = v.s
		for index, waku in wakus do
			local id = mine[index]
			local r = n.waku[index]
			local ari = id ~= nil
			MakiKit.oku(waku.button, r.x, r.y, r.width, r.height)
			waku.button.BackgroundColor3 = if ari then IRO.Erabi else IRO.Men
			waku.button.BackgroundTransparency = if ari then 0 else 0.4
			waku.button.AutoButtonColor = ari
			waku.button.Selectable = ari
			waku.stroke.Color = if ari then IRO.Kin else IRO.Waku
			waku.stroke.Thickness = if ari then 2 else 1
			waku.stroke.Transparency = if ari then 0 else 0.3
			local ban = if s.pc then 34 else 22
			local hashi = if s.pc then 16 else 8
			waku.ban.TextSize = if s.pc then 25 else 17
			waku.ban.AnchorPoint = Vector2.new(0, 0.5)
			waku.ban.Position = UDim2.new(0, hashi, 0.5, 0)
			waku.ban.Size = UDim2.fromOffset(ban, ban)
			waku.namae.Text = if id then Hikei.nameOf(id) else ""
			local hidari = hashi + ban + (if s.pc then 14 else 8)
			local haba = r.width - hidari - 6
			waku.namae.Position = UDim2.fromOffset(hidari, 0)
			waku.namae.Size = UDim2.new(0, haba, 1, 0)
			Ui.osameru(waku.namae, haba, if s.pc then 32 else 21, 11)
		end
	end

	local function egakuCards(v: MakiKit.Egaku, n: SentakuMaki.NinkeiNarabi)
		local s = v.s
		local learned = Hikei.selectable()
		local ippai = #mine >= Hikei.MOCHIKOMI_MAX
		for _, card in cards do
			local r = n.fuda[card.retsu][card.gyo]
			local jun = table.find(mine, card.id)
			local owner = ownerOf[card.id]
			local oboeta = table.find(learned, card.id) ~= nil
			local usui = jun == nil and (ippai or owner ~= nil or not oboeta)
			card.ugoki.oku(r)
			if v.iri then
				card.ugoki.iri(card.gyo)
			end
			local ususa = if usui then 0.5 else 0
			card.button.BackgroundColor3 = if jun then IRO.Erabi else IRO.Fuda
			card.button.BackgroundTransparency = ususa
			card.button.Selectable = oboeta
			card.stroke.Color = if jun then IRO.Kin else IRO.FudaWaku
			card.stroke.Thickness = if jun then 3 else 1
			card.stroke.Transparency = ususa
			local x = if s.pc then 20 else 10
			local ban = if s.pc then 30 else 20
			local moji = if s.pc then 34 else 21
			local setsuMoji = if s.pc then 21 else 15
			card.namae.Text = Hikei.nameOf(card.id)
			card.namae.TextTransparency = ususa
			local haba = r.width - x * 2 - ban
			card.namae.Size = UDim2.fromOffset(haba, moji)
			Ui.osameru(card.namae, haba, moji, 11)
			card.setsumei.Text = if owner and not jun then owner else Hikei.tanbunOf(card.id)
			card.setsumei.TextSize = setsuMoji
			card.setsumei.TextTransparency = ususa
			-- 説明は 2 行まで。札が低い時は、入る行数だけにする
			local gyosu = math.clamp(math.floor((r.height - moji - 8) / setsuMoji), 1, 2)
			local setsuTakasa = setsuMoji * gyosu + 2
			local y = math.max((r.height - moji - 2 - setsuTakasa) / 2, 2)
			card.namae.Position = UDim2.fromOffset(x, y)
			card.setsumei.Position = UDim2.fromOffset(x, y + moji + 2)
			card.setsumei.Size = UDim2.fromOffset(r.width - x * 2, setsuTakasa)
			card.ban.Visible = jun ~= nil
			card.ban.Text = if jun then tostring(jun) else ""
			card.ban.TextSize = if s.pc then 23 else 16
			card.ban.AnchorPoint = Vector2.new(1, 0)
			card.ban.Position = UDim2.new(1, if s.pc then -10 else -6, 0, if s.pc then 10 else 6)
			card.ban.Size = UDim2.fromOffset(ban, ban)
			card.button:SetAttribute("Jun", jun)
		end
	end

	return {
		egaku = function(v: MakiKit.Egaku)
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
			local n = SentakuMaki.ninkeiNarabi(s, #wakus, math.max(#Jukurendo.keitoList, 1), gyoKazu)
			egakuWaku(v, n)
			egakuCards(v, n)
			local obi = SentakuMaki.obiNarabi(s)
			ketteiUgoki.oku(obi.kettei)
			kettei.TextSize = if s.pc then 46 else 28
			local riyu = if v.me then v.me.hikeiFusoku else nil
			shita.Text = if riyu then Hikei.fusokuTextOf(riyu) else ""
			shita.TextSize = if s.pc then 24 else 17
			MakiKit.oku(shita, s.x, obi.kettei.y, obi.kettei.x - s.x - 12, obi.kettei.height)
		end,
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
			return hajime or kettei
		end,
	}
end

return MakiNinkei
