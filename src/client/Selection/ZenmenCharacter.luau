--!strict
-- 出撃前の画面の全画面の配置（#185）の、キャラクターの欄。
-- 画面に出しているストーリー（SelectionRules.shownStory。ステージの欄と同じ）のクランの操作キャラクターを、顔と名前の札で
-- 横に並べ、押すと Remotes.SelectCharacter で選ぶ。選べるかはサーバーが判定する（決まりは CharacterSection と同じ）。
--
-- - 顔は顔グラフィックの登録表（KaoGraphic）の通常の表情の公式原画を、正方形のままそのまま出す（切り抜かない・角を丸めない）
-- - 本人が選んだキャラクターは、金の太枠と塗りと、名前の右の印（ZenmenKit.mark）で見せる。「選択中」の字は出さない
-- - 選べないキャラクターは顔と名前を暗くし、名前の下に、ほかのメンバーが選んでいればその人の名前、ほかは短い理由を添える
-- - 武器と奥義の行は出さない（本人 2026-11-13「奥義の説明はいらない」）
-- - 3 列の配置では見出しを出す。タブの配置ではタブが見出しの代わり

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Characters = require(ReplicatedStorage.Shared.Characters)
local KaoGraphic = require(ReplicatedStorage.Shared.KaoGraphic)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local SelectionRules = require(ReplicatedStorage.Shared.SelectionRules)
local SentakuZenmen = require(ReplicatedStorage.Shared.SentakuZenmen)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Stages = require(ReplicatedStorage.Shared.Stages)
local Ui = require(script.Parent.Parent.Ui)
local SectionKit = require(script.Parent.SectionKit)
local ZenmenKit = require(script.Parent.ZenmenKit)

local ZenmenCharacter = {}

-- 配置の型ごとの寸法（基準の大きさのピクセル）
type Sunpo = {
	-- 札の上端（欄の上から）と高さ、札の間
	ue: number,
	takasa: number,
	aida: number,
	-- 顔の大きさと、顔と名前の間、名前の行の高さ
	kao: number,
	kaoShita: number,
	namae: number,
}
local SUNPO: { [SentakuZenmen.Kata]: Sunpo } = {
	Pc = { ue = SentakuZenmen.MIDASHI.Pc, takasa = 200, aida = 10, kao = 126, kaoShita = 4, namae = 34 },
	Tab = { ue = 6, takasa = 220, aida = 8, kao = 150, kaoShita = 2, namae = 32 },
}
-- 札の上の余白、名前の字の大きさ、名前と印の間、印の大きさ、名前の下の 1 行の高さ
local FUDA_UE = 8
local NAMAE_MOJI = 22
local MARK_AIDA = 8
local MARK = 26
local SOE_TAKASA = 18
-- 1 行に並べる札の数の下限（少ないクランでも札を広げすぎない）
local NARABI = 4

-- 札に添える短い理由。載っていない理由は札には出さない（知らせの文で伝える）
local SHORT_REASONS: { [string]: string } = {
	Shuryo = "首領",
	NpcInStage = "NPC で登場",
	OtherClan = "別のクラン",
	NotPlayable = "選べない",
	UnknownCharacter = "選べない",
}

type Card = {
	id: string,
	button: TextButton,
	kao: ZenmenKit.Kao,
	name: TextLabel,
	-- 名前の字の幅
	nameHaba: number,
	mark: Frame,
	soe: TextLabel,
	stroke: UIStroke,
	mine: boolean,
}

local function buildCard(character: Characters.Character, onPress: (string) -> ()): Card
	local button = Ui.button({
		Name = character.id,
		Text = "",
	})
	local kao = ZenmenKit.kao("Kao")
	kao.frame.AnchorPoint = Vector2.new(0.5, 0)
	kao.frame.Parent = button
	kao.set(KaoGraphic.imageOf(character.id, "Tsujo"))
	local name = Ui.text({
		Name = "CharacterName",
		Font = Ui.Font.Bold,
		TextSize = NAMAE_MOJI,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = character.displayName,
		Parent = button,
	})
	local mark = ZenmenKit.mark()
	mark.AnchorPoint = Vector2.new(0, 0.5)
	mark.Parent = button
	local soe = Ui.text({
		Name = "Soe",
		Font = Ui.Font.Bold,
		TextSize = Ui.TextSize.Small,
		TextColor3 = ZenmenKit.USUI,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = "",
		Parent = button,
	})
	button.Activated:Connect(function()
		onPress(character.id)
	end)
	return {
		id = character.id,
		button = button,
		kao = kao,
		name = name,
		nameHaba = ZenmenKit.mojiHaba(character.displayName, NAMAE_MOJI, Ui.Font.Bold),
		mark = mark,
		soe = soe,
		stroke = button:FindFirstChildOfClass("UIStroke") :: UIStroke,
		mine = false,
	}
end

function ZenmenCharacter.build(context: SectionKit.Context): ZenmenKit.Bubun
	local midashi = ZenmenKit.midashi("キャラクター")
	local cardRow: Frame = Ui.create("Frame", {
		Name = "Cards",
		BackgroundTransparency = 1,
	})
	local frame: Frame = Ui.create("Frame", {
		Name = "Character",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, { midashi, cardRow })

	local function onPress(characterId: string)
		SoundPlayer.playUi("Confirm")
		context.send("SelectCharacter", characterId)
		context.pressed("Character", function(state)
			local me = SectionKit.me(state)
			return me ~= nil and me.character == characterId
		end)
	end

	-- 並べているクランと、その札。本人が選んだキャラクターと、選べるキャラクター（届いた PartyState で決める）
	local shownClan: Characters.ClanId? = nil
	local cards: { Card } = {}
	local mineId: string? = nil
	local selectable: { [string]: boolean } = {}
	local kata: SentakuZenmen.Kata = "Pc"

	-- 見出しと札を、今の配置の型に合わせて置く
	local function narabu()
		local s = SUNPO[kata]
		local waku = SentakuZenmen.wakuOf(kata).character
		midashi.Visible = kata == "Pc"
		ZenmenKit.midashiHaichi(midashi, kata)
		cardRow.Position = UDim2.fromOffset(0, s.ue)
		cardRow.Size = UDim2.fromOffset(waku.width, s.takasa)
		local kazu = math.max(#cards, NARABI)
		local haba = (waku.width - s.aida * (kazu - 1)) / kazu
		local kao = math.min(s.kao, haba - FUDA_UE * 2)
		local namaeY = FUDA_UE + kao + s.kaoShita
		for index, card in cards do
			card.button.Position = UDim2.fromOffset((index - 1) * (haba + s.aida), 0)
			card.button.Size = UDim2.fromOffset(haba, s.takasa)
			card.kao.frame.Position = UDim2.new(0.5, 0, 0, FUDA_UE)
			card.kao.frame.Size = UDim2.fromOffset(kao, kao)
			-- 名前と印を、合わせて札の中央に置く（印は選んだ札だけ）
			local markHaba = if card.mine then MARK_AIDA + MARK else 0
			local nameHaba = math.min(card.nameHaba, haba - 8 - markHaba)
			local x = (haba - nameHaba - markHaba) / 2
			card.name.Position = UDim2.fromOffset(x, namaeY)
			card.name.Size = UDim2.fromOffset(nameHaba, s.namae)
			card.mark.Position = UDim2.fromOffset(x + nameHaba + MARK_AIDA, namaeY + s.namae / 2)
			card.mark.Visible = card.mine
			card.soe.Position = UDim2.fromOffset(4, namaeY + s.namae)
			card.soe.Size = UDim2.new(1, -8, 0, SOE_TAKASA)
		end
	end

	local function showClan(clan: Characters.ClanId)
		if shownClan == clan then
			return
		end
		shownClan = clan
		for _, card in cards do
			card.button:Destroy()
		end
		table.clear(cards)
		for _, character in Characters.playableOf(clan) do
			local card = buildCard(character, onPress)
			card.button.Parent = cardRow
			table.insert(cards, card)
		end
	end

	local function update(state: RemoteSchema.PartyState)
		local stage = if state.stage then Stages.get(state.stage) else nil
		local clan = SelectionRules.shownStory(state.story, stage, state.unlockedStages)
		showClan(clan)
		local me = SectionKit.me(state)
		local requester: SelectionRules.Requester = {
			phase = state.phase,
			isLeader = SectionKit.isLeader(state),
			waiting = me ~= nil and me.waiting,
		}
		-- 他のメンバーが選んだキャラクターと、選んだ人の名前
		local ownerOf: { [string]: string } = {}
		local takenByOthers: { string } = {}
		for _, member in state.members do
			if member ~= me and member.character then
				ownerOf[member.character] = member.name
				table.insert(takenByOthers, member.character)
			end
		end

		mineId = if me then me.character else nil
		table.clear(selectable)
		for _, card in cards do
			local mine = me ~= nil and me.character == card.id
			local reject = SelectionRules.checkCharacter(requester, card.id, stage, takenByOthers)
			local dimmed = reject ~= nil and not mine
			selectable[card.id] = reject == nil
			card.mine = mine
			SectionKit.paintChoice(card.button, card.stroke, mine, dimmed)
			card.name.TextColor3 = if dimmed then ZenmenKit.USUI else Ui.Color.Text
			card.kao.kurai(dimmed)
			local owner = ownerOf[card.id]
			card.soe.Text = if mine then "" elseif owner then owner elseif reject then SHORT_REASONS[reject] or "" else ""
			card.button:SetAttribute("Sentaku", mine)
		end
		narabu()
	end

	-- この欄へ移ったときに選ぶ札。選んだキャラクター、無ければ最初に選べるキャラクター
	local function focus(): GuiObject?
		local first: GuiObject? = nil
		for _, card in cards do
			if card.id == mineId then
				return card.button
			end
			if not first and selectable[card.id] then
				first = card.button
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
		firstButton = function(): GuiObject?
			return focus() or (if cards[1] then cards[1].button else nil)
		end,
		steps = {
			{
				name = "Character",
				focus = focus,
				owns = function(object: GuiObject): boolean
					return object:IsDescendantOf(cardRow)
				end,
			},
		},
	}
end

return ZenmenCharacter
