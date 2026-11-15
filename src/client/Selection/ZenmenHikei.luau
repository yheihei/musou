--!strict
-- 出撃前の画面の全画面の配置（#185）の、秘計の欄。
-- 系統（Jukurendo.keitoList の順）を 3 列に並べ、列の中に系統の秘計を覚える順（Config.luau の Jukurendo 節の並び）に置く。
-- 覚えた秘計を押すと選ぶ・外す（Remotes.SelectHikei）。覚えた秘計か、持ち込みの上限、パーティーで重ならないかは
-- サーバーが判定する（決まりは HikeiSection と同じ）。
--
-- - 本人が選んだ秘計は、金の太枠と塗りと、右上の選んだ順の番号で見せる
-- - 覚えていない秘計は、暗い札に名前と錠だけ（押せない）。熟練度と習得の条件は出さない（本人 2026-11-13）
-- - 他のメンバーが選んだ秘計は暗くし、説明の代わりに選んだ人の名前を出す
-- - 札の説明は短い方（Hikei.tanbunOf。墨帯のカットインと同じ文）
-- - 系統の名前の行に、熟練度の記録を読み込んでいる間・読めなかったとき・今のまま出撃すると本人の秘計が 0 枚になるとき
--   （サーバーの hikeiFusoku。#97）だけ、その旨を出す（その間は系統の名前を出さない）
-- - 3 列の配置では見出しと「選んだ数/上限」を出す。タブの配置ではタブが見出しの代わり
-- - ゲームパッドでこの欄へ移ったら、最初に選んだ秘計、無ければ最初の覚えた秘計を選ぶ。持ち込みの上限まで選んだら出撃ボタンへ進める

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hikei = require(ReplicatedStorage.Shared.Hikei)
local Jukurendo = require(ReplicatedStorage.Shared.Jukurendo)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local SentakuZenmen = require(ReplicatedStorage.Shared.SentakuZenmen)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local JukurendoClient = require(script.Parent.Parent.JukurendoClient)
local Ui = require(script.Parent.Parent.Ui)
local SectionKit = require(script.Parent.SectionKit)
local ZenmenKit = require(script.Parent.ZenmenKit)

local ZenmenHikei = {}

-- 配置の型ごとの寸法（基準の大きさのピクセル）
type Sunpo = {
	-- 見出しの行の高さ（0 なら出さない）、系統の名前の行の高さ
	midashi: number,
	keito: number,
	-- 列の間、札の上の間
	retsuAida: number,
	fudaAida: number,
	-- 札の中の左右と上の余白、名前の行の高さと字の大きさ、名前と説明の間
	x: number,
	ue: number,
	namae: number,
	namaeMoji: number,
	setsumeiUe: number,
	-- 番号の札の大きさと、右上からの離れ
	ban: number,
	banHashi: number,
}
local SUNPO: { [SentakuZenmen.Kata]: Sunpo } = {
	Pc = {
		midashi = 34,
		keito = 24,
		retsuAida = 10,
		fudaAida = 6,
		x = 12,
		ue = 10,
		namae = 26,
		namaeMoji = 20,
		setsumeiUe = 2,
		ban = 26,
		banHashi = 8,
	},
	Tab = {
		midashi = 0,
		keito = 20,
		retsuAida = 9,
		fudaAida = 6,
		x = 9,
		ue = 6,
		namae = 20,
		namaeMoji = 16,
		setsumeiUe = 1,
		ban = 24,
		banHashi = 5,
	},
}
-- 番号の字の色（金の上の墨）と、説明の字の色
local BAN_SUMI = Color3.fromRGB(28, 22, 8)
local SETSUMEI = Color3.fromRGB(214, 214, 214)

type Card = {
	id: string,
	button: TextButton,
	name: TextLabel,
	setsumei: TextLabel,
	ban: TextLabel,
	jo: Frame,
	stroke: UIStroke,
	-- 本人が覚えたか
	oboeta: boolean,
}

-- 系統 1 つの名前と札
type Retsu = {
	keito: string,
	name: TextLabel,
	cards: { Card },
}

local function buildCard(id: string, onPress: (string) -> ()): Card
	local definition = Hikei.get(id) :: Hikei.Definition
	local name = Ui.text({
		Name = "HikeiName",
		Font = Ui.Font.Bold,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = definition.displayName,
	})
	local setsumei = Ui.text({
		Name = "Setsumei",
		TextSize = Ui.TextSize.Small,
		TextColor3 = SETSUMEI,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = Hikei.tanbunOf(id),
	})
	local ban = Ui.text({
		Name = "Ban",
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = Ui.Color.Selected,
		BackgroundTransparency = 0,
		Font = Ui.Font.Heavy,
		TextSize = 16,
		TextColor3 = BAN_SUMI,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "",
		Visible = false,
	})
	Ui.create("UICorner", { CornerRadius = UDim.new(0, 6), Parent = ban })
	local jo = ZenmenKit.jo(ZenmenKit.USUI)
	jo.AnchorPoint = Vector2.new(1, 0)
	jo.Visible = false
	local button = Ui.button({
		Name = id,
		Text = "",
		Visible = false,
	})
	name.Parent = button
	setsumei.Parent = button
	ban.Parent = button
	jo.Parent = button
	button.Activated:Connect(function()
		onPress(id)
	end)
	return {
		id = id,
		button = button,
		name = name,
		setsumei = setsumei,
		ban = ban,
		jo = jo,
		stroke = button:FindFirstChildOfClass("UIStroke") :: UIStroke,
		oboeta = false,
	}
end

function ZenmenHikei.build(context: SectionKit.Context): ZenmenKit.Bubun
	local midashi, _, kazu = ZenmenKit.midashi("秘計")
	-- 系統の名前の行。記録の様子の文を出している間は、系統の名前の代わりにその文
	local jotai = Ui.text({
		Name = "Jotai",
		Size = UDim2.fromScale(1, 1),
		TextSize = Ui.TextSize.Small,
		TextColor3 = Ui.Color.Accent,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = "",
		Visible = false,
	})
	local keitoRow: Frame = Ui.create("Frame", {
		Name = "Keito",
		BackgroundTransparency = 1,
	}, { jotai })
	local cardArea: Frame = Ui.create("Frame", {
		Name = "Cards",
		BackgroundTransparency = 1,
	})
	local frame: Frame = Ui.create("Frame", {
		Name = "Hikei",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, { midashi, keitoRow, cardArea })

	-- 本人が選んだ順の秘計。押したときに選ぶか外すかを決めるのに使う
	local mine: { string } = {}
	local retsus: { Retsu } = {}
	local kata: SentakuZenmen.Kata = "Pc"

	local function onPress(id: string)
		local card: Card? = nil
		for _, retsu in retsus do
			for _, item in retsu.cards do
				if item.id == id then
					card = item
				end
			end
		end
		if not card or not card.oboeta then
			-- 覚えていない秘計は押せない
			return
		end
		local selected = table.find(mine, id) == nil
		SoundPlayer.playUi(if selected then "Confirm" else "Cancel")
		context.send("SelectHikei", id, selected)
		-- 上限の枚数を選び終えたら、出撃ボタンへ進める
		if selected and #mine + 1 >= Hikei.MOCHIKOMI_MAX then
			context.pressed("Hikei", function(state)
				local me = SectionKit.me(state)
				return me ~= nil and #me.hikei >= Hikei.MOCHIKOMI_MAX
			end)
		end
	end

	-- いちばん多い系統の秘計の数（札の行の数）
	local gyo = 1
	for _, keito in Jukurendo.keitoList do
		local name = Ui.text({
			Name = keito,
			Font = Ui.Font.Bold,
			TextSize = 16,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = Jukurendo.names[keito] or keito,
			Parent = keitoRow,
		})
		local cards: { Card } = {}
		local def = Jukurendo.keitoDef(keito)
		if def then
			for _, entry in def.Hikei do
				if Hikei.get(entry.Id) then
					local card = buildCard(entry.Id, onPress)
					card.button.Parent = cardArea
					table.insert(cards, card)
				end
			end
		end
		gyo = math.max(gyo, #cards)
		table.insert(retsus, { keito = keito, name = name, cards = cards })
	end

	-- 見出し・系統の名前・札を、今の配置の型に合わせて置く
	local function narabu()
		local s = SUNPO[kata]
		local waku = SentakuZenmen.wakuOf(kata).hikei
		midashi.Visible = s.midashi > 0
		midashi.Size = UDim2.new(1, 0, 0, s.midashi)
		keitoRow.Position = UDim2.fromOffset(0, s.midashi)
		keitoRow.Size = UDim2.fromOffset(waku.width, s.keito)
		local top = s.midashi + s.keito
		cardArea.Position = UDim2.fromOffset(0, top)
		cardArea.Size = UDim2.fromOffset(waku.width, waku.height - top)
		local retsuKazu = math.max(#retsus, 1)
		local haba = (waku.width - s.retsuAida * (retsuKazu - 1)) / retsuKazu
		-- 札の高さは、行の数で欄の残りを分ける
		local takasa = math.floor((waku.height - top) / gyo) - s.fudaAida
		local setsumeiY = s.ue + s.namae + s.setsumeiUe
		for retsuIndex, retsu in retsus do
			local x = (retsuIndex - 1) * (haba + s.retsuAida)
			retsu.name.Position = UDim2.fromOffset(x, 0)
			retsu.name.Size = UDim2.fromOffset(haba, s.keito)
			for index, card in retsu.cards do
				card.button.Position = UDim2.fromOffset(x, s.fudaAida + (index - 1) * (takasa + s.fudaAida))
				card.button.Size = UDim2.fromOffset(haba, takasa)
				card.name.Position = UDim2.fromOffset(s.x, s.ue)
				card.name.Size = UDim2.new(1, -(s.x * 2 + s.ban + 4), 0, s.namae)
				card.name.TextSize = s.namaeMoji
				card.setsumei.Position = UDim2.fromOffset(s.x, setsumeiY)
				card.setsumei.Size = UDim2.new(1, -s.x * 2, 0, math.max(takasa - setsumeiY - 2, 0))
				card.ban.Position = UDim2.new(1, -s.banHashi, 0, s.banHashi)
				card.ban.Size = UDim2.fromOffset(s.ban, s.ban)
				card.jo.Position = UDim2.new(1, -s.x, 0, s.ue + 2)
			end
		end
	end

	local lastState: RemoteSchema.PartyState? = nil
	local function render()
		local received = JukurendoClient.get()
		local data = if received then received.data else Jukurendo.new()
		local learned = if received then Jukurendo.learned(data) else {}
		local me = if lastState then SectionKit.me(lastState) else nil
		mine = if me then me.hikei else {}
		kazu.Text = `{#mine}/{Hikei.MOCHIKOMI_MAX}`
		local riyu = if me then me.hikeiFusoku else nil
		jotai.Text = if not received
			then "秘計の記録を読み込んでいます"
			elseif
				not received.loaded
			then "秘計の記録を読み込めませんでした。覚えた秘計の一部が出ていないことがあります"
			elseif riyu then Hikei.fusokuTextOf(riyu)
			else ""
		jotai.Visible = jotai.Text ~= ""
		-- 他のメンバーが選んだ秘計と、選んだ人の名前
		local ownerOf: { [string]: string } = {}
		if lastState then
			for _, member in lastState.members do
				if member.userId ~= Players.LocalPlayer.UserId then
					for _, id in member.hikei do
						ownerOf[id] = member.name
					end
				end
			end
		end
		for _, retsu in retsus do
			retsu.name.Visible = not jotai.Visible
			for _, card in retsu.cards do
				local oboeta = table.find(learned, card.id) ~= nil
				local slot = table.find(mine, card.id)
				local owner = ownerOf[card.id]
				local dimmed = owner ~= nil or not oboeta
				card.oboeta = oboeta
				card.button.Visible = received ~= nil
				card.button.Active = oboeta
				card.button.Selectable = oboeta
				card.button.AutoButtonColor = oboeta
				SectionKit.paintChoice(card.button, card.stroke, slot ~= nil, dimmed)
				card.button.BackgroundTransparency = if not oboeta
					then 0.65
					elseif dimmed and not slot then 0.35
					else 0.1
				card.stroke.Transparency = if oboeta then 0 else 0.75
				card.name.TextColor3 = if dimmed and not slot then ZenmenKit.USUI else Ui.Color.Text
				card.setsumei.Visible = oboeta
				card.setsumei.Text = if owner and not slot then owner else Hikei.tanbunOf(card.id)
				card.setsumei.TextColor3 = if owner and not slot then ZenmenKit.USUI else SETSUMEI
				card.ban.Text = if slot then tostring(slot) else ""
				card.ban.Visible = slot ~= nil
				card.jo.Visible = not oboeta
				card.button:SetAttribute("Oboeta", oboeta)
				card.button:SetAttribute("Jun", slot)
			end
		end
	end

	JukurendoClient.changed:Connect(render)
	narabu()
	render()

	-- 最初の覚えた秘計の札
	local function firstCard(): GuiObject?
		for _, retsu in retsus do
			for _, card in retsu.cards do
				if card.button.Visible and card.oboeta then
					return card.button
				end
			end
		end
		return nil
	end

	-- この欄へ移ったときに選ぶ札。最初に選んだ秘計、無ければ最初の覚えた秘計
	local function focus(): GuiObject?
		for _, retsu in retsus do
			for _, card in retsu.cards do
				if card.id == mine[1] and card.button.Visible and card.oboeta then
					return card.button
				end
			end
		end
		return firstCard()
	end

	return {
		frame = frame,
		update = function(state: RemoteSchema.PartyState)
			lastState = state
			render()
		end,
		haichi = function(value: SentakuZenmen.Kata)
			kata = value
			narabu()
		end,
		firstButton = firstCard,
		steps = {
			{
				name = "Hikei",
				focus = focus,
				owns = function(object: GuiObject): boolean
					return object:IsDescendantOf(cardArea)
				end,
			},
		},
	}
end

return ZenmenHikei
