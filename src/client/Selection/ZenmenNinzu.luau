--!strict
-- 出撃前の画面の全画面の配置（#185）の、人数と組の枠の欄。
-- 上に人数の上限を選ぶボタン（募集の組にいるときだけ。#191。1〜パーティーの最大人数から選び、選べるのはリーダーだけで、
-- 今の人数より少なくはできない。上限 1 の組にはほかの人が入れない。Remotes.SetKumiJogen）、下に組の枠を 1〜最大人数まで縦に並べる。
--
-- - 枠の様子は文字で書かない。キャラクターを選んだ人は公式の顔、まだの人は空き枠、空いた席は薄い線の枠、閉じた席は暗い枠
-- - リーダーには「リーダー」の札。3 列の配置では、名前の下に選んだキャラクターの名前と秘計の数を出す
-- - 見出しの右に「今の人数/上限」（募集の組でなければ今の人数）
-- - 確認用に、枠（Waku1〜）の Attribute の Jotai（Junbi・Sentaku・Aki・Toji）と、検査が有効な間は欄の Attribute の
--   Settei（設定人数）・Genzai（在籍の人数）・Junbi（準備できた人数）・Manin（満員か）を書く（NinzuHyoji）

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local KaoGraphic = require(ReplicatedStorage.Shared.KaoGraphic)
local NinzuHyoji = require(ReplicatedStorage.Shared.NinzuHyoji)
local Moji = require(ReplicatedStorage.Shared.Moji)
local RejectMessage = require(ReplicatedStorage.Shared.RejectMessage)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local SentakuZenmen = require(ReplicatedStorage.Shared.SentakuZenmen)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Ui = require(script.Parent.Parent.Ui)
local SectionKit = require(script.Parent.SectionKit)
local ZenmenKit = require(script.Parent.ZenmenKit)

local ZenmenNinzu = {}

-- 配置の型ごとの寸法（基準の大きさのピクセル）
type Sunpo = {
	-- 選ぶボタンの高さと間、数字の大きさ
	erabu: number,
	erabuAida: number,
	suji: number,
	-- 見出しと選ぶボタンの間、選ぶボタンと枠の間、枠どうしの間
	ue: number,
	shita: number,
	wakuAida: number,
	-- 枠の中の番号・顔の大きさと左端、名前の左端と大きさ
	ban: number,
	banX: number,
	kao: number,
	kaoX: number,
	namaeX: number,
	namae: number,
}
local SUNPO: { [SentakuZenmen.Kata]: Sunpo } = {
	Pc = {
		erabu = 72,
		erabuAida = 12,
		suji = 36,
		ue = 2,
		shita = 12,
		wakuAida = 10,
		ban = 28,
		banX = 12,
		kao = 88,
		kaoX = 52,
		namaeX = 152,
		namae = Ui.TextSize.Body,
	},
	Tab = {
		erabu = 48,
		erabuAida = 8,
		suji = 26,
		ue = 6,
		shita = 8,
		wakuAida = 6,
		ban = 22,
		banX = 8,
		kao = 26,
		kaoX = 38,
		namaeX = 72,
		namae = Ui.TextSize.Small,
	},
}
-- 「リーダー」の札の幅と高さ
local FUDA_WIDTH = 68
local FUDA_HEIGHT = 22

type Choice = {
	ninzu: number,
	button: TextButton,
	stroke: UIStroke,
}

type Waku = {
	frame: Frame,
	stroke: UIStroke,
	ban: TextLabel,
	kao: ZenmenKit.Kao,
	namae: TextLabel,
	soe: TextLabel,
	fuda: TextLabel,
}

local function buildWaku(index: number): Waku
	local stroke: UIStroke = Ui.create("UIStroke", { Color = Ui.Color.Accent, Thickness = 1 })
	local ban = Ui.text({
		Name = "Ban",
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Ui.Color.Accent,
		BackgroundTransparency = 0.84,
		Font = Ui.Font.Heavy,
		TextColor3 = Ui.Color.Accent,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = tostring(index),
	})
	Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = ban })
	local kao = ZenmenKit.kao("Kao")
	kao.frame.AnchorPoint = Vector2.new(0, 0.5)
	-- 枠が低いとき（「公開ロビーへ戻る」が同じ列に出ている間など）は、正方形のまま枠に収まる大きさへ縮める
	Ui.create("UIAspectRatioConstraint", { AspectRatio = 1, Parent = kao.frame })
	local namae = Ui.text({
		Name = "Namae",
		Font = Ui.Font.Bold,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = "",
	})
	local soe = Ui.text({
		Name = "Soe",
		TextSize = Ui.TextSize.Small,
		TextColor3 = ZenmenKit.USUI,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = "",
	})
	local fuda = Ui.text({
		Name = "Leader",
		Size = UDim2.fromOffset(FUDA_WIDTH, FUDA_HEIGHT),
		Font = Ui.Font.Bold,
		TextSize = Ui.TextSize.Small,
		TextColor3 = Ui.Color.Accent,
		TextXAlignment = Enum.TextXAlignment.Center,
		MojiKey = "SelectionV2.Ninzu.LeaderFuda",
		Visible = false,
	})
	Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = fuda })
	-- 字でなく札の枠に線を引く（TextLabel の UIStroke は、何もしないと字の縁取りになる）
	Ui.create("UIStroke", {
		Color = Ui.Color.Accent,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = fuda,
	})
	local frame = Ui.create("Frame", {
		Name = `Waku{index}`,
		LayoutOrder = index,
		BackgroundColor3 = Ui.Color.Panel,
		BorderSizePixel = 0,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 8) }),
		stroke,
		ban,
		kao.frame,
		namae,
		soe,
		fuda,
	})
	return { frame = frame :: Frame, stroke = stroke, ban = ban, kao = kao, namae = namae, soe = soe, fuda = fuda }
end

function ZenmenNinzu.build(context: SectionKit.Context): ZenmenKit.Bubun
	local max = Config.Party.MaxMembers
	local midashi, _, kazu = ZenmenKit.midashi("Selection.Ninzu.Title")
	local choiceRow: Frame = Ui.create("Frame", {
		Name = "Choices",
		BackgroundTransparency = 1,
		Visible = false,
	})
	local choiceGrid: UIGridLayout = Ui.create("UIGridLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = choiceRow,
	})
	local wakuRow: Frame = Ui.create("Frame", {
		Name = "Waku",
		BackgroundTransparency = 1,
	})
	local wakuGrid: UIGridLayout = Ui.create("UIGridLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = wakuRow,
	})
	local frame: Frame = Ui.create("Frame", {
		Name = "Ninzu",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, { midashi, choiceRow, wakuRow })

	-- 本人がリーダーか、今の人数、今の上限。届いた PartyState で決める
	local isLeader = false
	local ima = 0
	local jogen: number? = nil
	local kata: SentakuZenmen.Kata = "Pc"

	local function onPress(ninzu: number)
		local reject: RemoteSchema.RejectReason? = if not isLeader
			then "NotLeader"
			elseif ninzu < ima then "NinzuChoka"
			else nil
		if reject then
			SoundPlayer.playUi("Cancel")
			context.notify(RejectMessage.of(reject))
			return
		end
		SoundPlayer.playUi("Confirm")
		context.send("SetKumiJogen", ninzu)
		context.pressed("Ninzu", function(state)
			return state.jogen == ninzu
		end)
	end

	local choices: { Choice } = {}
	local choiceButtons: { GuiObject } = {}
	for ninzu = 1, max do
		local button = Ui.button({
			Name = `Ninzu{ninzu}`,
			LayoutOrder = ninzu,
			Font = Ui.Font.Heavy,
			Text = tostring(ninzu),
			Parent = choiceRow,
		})
		button.Activated:Connect(function()
			onPress(ninzu)
		end)
		table.insert(choices, {
			ninzu = ninzu,
			button = button,
			stroke = button:FindFirstChildOfClass("UIStroke") :: UIStroke,
		})
		table.insert(choiceButtons, button)
	end

	local wakus: { Waku } = {}
	for index = 1, max do
		local waku = buildWaku(index)
		waku.frame.Parent = wakuRow
		table.insert(wakus, waku)
	end

	-- 見出し・選ぶボタン・枠の位置と大きさ。選ぶボタンを出していなければ、枠を見出しのすぐ下から並べる
	local function narabu()
		local s = SUNPO[kata]
		local top = ZenmenKit.midashiTakasa(kata)
		ZenmenKit.midashiHaichi(midashi, kata)
		choiceRow.Position = UDim2.fromOffset(0, top + s.ue)
		choiceRow.Size = UDim2.new(1, 0, 0, s.erabu)
		-- 幅ちょうどにすると端数で最後の1つが次の行に回るので、間隔1つ分だけ余らせる
		choiceGrid.CellSize = UDim2.new(1 / max, -s.erabuAida, 0, s.erabu)
		choiceGrid.CellPadding = UDim2.fromOffset(s.erabuAida, 0)
		for _, choice in choices do
			choice.button.TextSize = s.suji
		end
		local wakuTop = if choiceRow.Visible then top + s.ue + s.erabu + s.shita else top + s.ue
		wakuRow.Position = UDim2.fromOffset(0, wakuTop)
		wakuRow.Size = UDim2.new(1, 0, 1, -wakuTop)
		wakuGrid.CellSize = UDim2.new(1, 0, 1 / max, -s.wakuAida * (max - 1) / max)
		wakuGrid.CellPadding = UDim2.fromOffset(0, s.wakuAida)
		for _, waku in wakus do
			waku.ban.Position = UDim2.new(0, s.banX, 0.5, 0)
			waku.ban.Size = UDim2.fromOffset(s.ban, s.ban)
			waku.ban.TextSize = if kata == "Pc" then 16 else Ui.TextSize.Small
			waku.kao.frame.Position = UDim2.new(0, s.kaoX, 0.5, 0)
			waku.kao.frame.Size = UDim2.new(0, s.kao, 1, -4)
			waku.namae.TextSize = s.namae
			if kata == "Pc" then
				-- 名前・選んだ内容・札を縦に 3 行
				waku.namae.AnchorPoint = Vector2.zero
				waku.namae.Position = UDim2.new(0, s.namaeX, 0.5, -37)
				waku.namae.Size = UDim2.new(1, -(s.namaeX + 10), 0, 24)
				waku.soe.Position = UDim2.new(0, s.namaeX, 0.5, -13)
				waku.soe.Size = UDim2.new(1, -(s.namaeX + 10), 0, 20)
				waku.fuda.AnchorPoint = Vector2.zero
				waku.fuda.Position = UDim2.new(0, s.namaeX, 0.5, 13)
			else
				-- 名前の右に札。選んだ内容は顔で見せる
				waku.namae.AnchorPoint = Vector2.new(0, 0.5)
				waku.namae.Position = UDim2.new(0, s.namaeX, 0.5, 0)
				waku.namae.Size = UDim2.new(1, -(s.namaeX + FUDA_WIDTH + 14), 0, 20)
				waku.fuda.AnchorPoint = Vector2.new(1, 0.5)
				waku.fuda.Position = UDim2.new(1, -6, 0.5, 0)
			end
			waku.soe.Visible = kata == "Pc"
		end
	end

	-- 枠 1 つの見た目
	local function paintWaku(
		waku: Waku,
		jotai: NinzuHyoji.Waku,
		member: RemoteSchema.MemberState?,
		leader: boolean,
		soe: string
	)
		local iru = member ~= nil and (jotai == "Junbi" or jotai == "Sentaku")
		local jibun = member ~= nil and member.userId == Players.LocalPlayer.UserId
		waku.frame.BackgroundColor3 = if jotai == "Toji" then Color3.new(0, 0, 0) else Ui.Color.Panel
		waku.frame.BackgroundTransparency = if iru then 0.1 elseif jotai == "Aki" then 0.7 else 0.72
		waku.stroke.Thickness = if jibun then 2 else 1
		waku.stroke.Transparency = if jotai == "Toji" then 1 elseif iru and jibun then 0 elseif iru then 0.45 else 0.6
		waku.ban.TextColor3 = if jotai == "Toji" then Ui.Color.Disabled else Ui.Color.Accent
		waku.ban.BackgroundTransparency = if jotai == "Toji" then 0.94 else 0.84
		waku.kao.frame.Visible = jotai ~= "Toji"
		waku.kao.set(if member and member.character then KaoGraphic.imageOf(member.character, "Tsujo") else nil)
		waku.namae.Text = if iru and member then member.name else ""
		waku.soe.Text = if iru then soe else ""
		waku.fuda.Visible = iru and leader
		waku.frame:SetAttribute("Jotai", jotai)
	end

	-- 名前の下に添える文。選んだキャラクターの名前と秘計の数。出撃すると秘計や特技が無くなる人には、その旨も添える
	local function soeOf(member: RemoteSchema.MemberState): string
		if member.waiting then
			return Moji.get("Selection.Shutsugeki.Waiting")
		end
		local character = if member.character then Characters.get(member.character) else nil
		local parts: { string } = {}
		if character then
			table.insert(
				parts,
				Moji.get("SelectionV2.Ninzu.Soe", { character = Characters.nameOf(character.id), n = #member.hikei })
			)
		end
		if member.hikeiFusoku then
			table.insert(parts, Moji.get("Selection.Shutsugeki.HikeiNashi"))
		end
		return table.concat(parts, "　")
	end

	local function update(state: RemoteSchema.PartyState)
		jogen = state.jogen
		isLeader = SectionKit.isLeader(state)
		ima = #state.members
		local limit = state.jogen
		kazu.Text = if limit then `{ima}/{limit}` else tostring(ima)
		if choiceRow.Visible ~= (limit ~= nil) then
			choiceRow.Visible = limit ~= nil
			narabu()
		end
		for _, choice in choices do
			local dimmed = not isLeader or choice.ninzu < ima
			SectionKit.paintChoice(choice.button, choice.stroke, choice.ninzu == limit, dimmed)
			choice.button.TextColor3 = if dimmed and choice.ninzu ~= limit then ZenmenKit.USUI else Ui.Color.Text
		end
		-- 募集の組でなければ（主のパーティー）、いる人の枠だけを開く
		local jotai: { NinzuHyoji.Waku } = if limit then NinzuHyoji.wakuOf(limit, state.members, max) else {}
		for index, waku in wakus do
			local member = state.members[index]
			local ima1: NinzuHyoji.Waku = jotai[index]
				or (if member then (if NinzuHyoji.junbiOf(member) then "Junbi" else "Sentaku") else "Toji")
			paintWaku(
				waku,
				ima1,
				member,
				member ~= nil and member.userId == state.leader,
				if member then soeOf(member) else ""
			)
		end
		if state.soroi and limit then
			local k = NinzuHyoji.kazuOf(limit, state.members)
			frame:SetAttribute("Settei", k.settei)
			frame:SetAttribute("Genzai", k.genzai)
			frame:SetAttribute("Junbi", k.junbi)
			frame:SetAttribute("Manin", NinzuHyoji.maninOf(true, k.genzai, k.settei))
		else
			for _, name in { "Settei", "Genzai", "Junbi", "Manin" } do
				frame:SetAttribute(name, nil)
			end
		end
	end

	narabu()
	return {
		frame = frame,
		update = update,
		haichi = function(value: SentakuZenmen.Kata)
			kata = value
			narabu()
		end,
		-- 画面を開いたときに選ぶのは、今までどおりストーリーとステージから（人数は選ばなくても出撃できる）
		firstButton = function(): GuiObject?
			return nil
		end,
		steps = {
			{
				name = "Ninzu",
				focus = function(): GuiObject?
					if not choiceRow.Visible then
						return nil
					end
					for _, choice in choices do
						if choice.ninzu == jogen then
							return choice.button
						end
					end
					return choices[1].button
				end,
				owns = function(object: GuiObject): boolean
					return SectionKit.ownsAny(choiceButtons, object)
				end,
				optional = true,
			},
		},
	}
end

return ZenmenNinzu
