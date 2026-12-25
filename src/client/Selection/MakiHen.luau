--!strict
-- 出撃前の画面（#647）の、「シナリオをえらぶ」。どのクランの編を遊ぶかをリーダーが選ぶ（Remotes.SelectStory）。押したら、届いた
-- ところでステージの画面へ進む。判定はサーバーが行う（選べないものは、送らずに理由を出す）。
--
-- - 4 つのクランを縦長の札で横に並べる。選べる編は、クランの色の地に人物を 3 人。選んである編は金の枠
-- - まだ選べない編は、人物を黒い影絵にして錠と「準備中」（または「未開放」）を出す。選べる編が 1 つの間も並べて、この先が
--   あることを見せる（本人 2026-12-25）
-- - 並べるステージに全部勝った編には「クリア」の印
-- - 確認用に、札の Attribute で読める。Sentaku は選んでいるか、Toji は選べない理由

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Characters = require(ReplicatedStorage.Shared.Characters)
local KaoGraphic = require(ReplicatedStorage.Shared.KaoGraphic)
local Moji = require(ReplicatedStorage.Shared.Moji)
local RejectMessage = require(ReplicatedStorage.Shared.RejectMessage)
local SelectionRules = require(ReplicatedStorage.Shared.SelectionRules)
local SentakuMaki = require(ReplicatedStorage.Shared.SentakuMaki)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Stages = require(ReplicatedStorage.Shared.Stages)
local Ui = require(script.Parent.Parent.Ui)
local MakiKit = require(script.Parent.MakiKit)
local SectionKit = require(script.Parent.SectionKit)

local MakiHen = {}

local IRO = MakiKit.IRO
-- 札に出す人物（真ん中・左・右の順）と、地の色
local E: { [string]: { hito: { string }, iro: Color3 } } = {
	Iga = { hito = { "Jin", "Torika", "KanaOni" }, iro = Color3.fromHex("8c2323") },
	Koga = { hito = { "Nemu", "Shaoran", "KariUka" }, iro = Color3.fromHex("5b3a86") },
	Fuma = { hito = { "Karma", "Aun", "Atoza" }, iro = Color3.fromHex("2f6b4f") },
	Saika = { hito = { "KariMagoichi", "KariBenten", "KariNagisa" }, iro = Color3.fromHex("2b5f8a") },
}
-- 選べない編の、地の暗さ（クランの色に掛ける）と、影絵の色。影絵は形が読めるように真ん中の 1 人だけ
local TOJI_AKARUSA = 0.62
local KAGEE = Color3.fromHex("0a0908")
-- 選べない編に添える字（SelectionRules.checkStoryId の理由で引く）
local TOJI_JI_HYO: { [string]: string } = Moji.hyoOf({
	StoryNotReady = "Selection.Stage.Closed.StoryNotReady",
	StoryLocked = "Selection.Stage.Closed.StoryLocked",
})
-- 人物の大きさ（札の幅に対する比）と、横のずれ、目の高さ（札の高さに対する比）
local BASHO = {
	{ okisa = 1.5, x = 0.5, y = 0.42 },
	{ okisa = 1.05, x = 0.2, y = 0.2 },
	{ okisa = 1.05, x = 0.82, y = 0.2 },
}

type Fuda = {
	clan: Characters.ClanId,
	button: TextButton,
	ugoki: MakiKit.Ugoki,
	hito: { ImageLabel },
	na: TextLabel,
	toji: TextLabel,
	jo: Frame,
	joScale: UIScale,
	shirushi: MakiKit.Shirushi,
	waku: MakiKit.Uchiwaku,
	myaku: (on: boolean) -> (),
}

function MakiHen.build(context: SectionKit.Context, naka: Frame): MakiKit.Bubun
	local fudas: { Fuda } = {}
	local riyu: { [string]: SelectionRules.Reject? } = {}
	for _, clan in Characters.clanIds do
		local button, stroke = MakiKit.botan({
			Name = clan,
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 0,
			SelectionImageObject = MakiKit.fokasu(),
			Parent = naka,
		})
		stroke.Enabled = false
		local e = MakiKit.kiri("E", button)
		local hito: { ImageLabel } = {}
		for index, id in E[clan].hito do
			local tachie = KaoGraphic.tachieOf(id)
			hito[index] = Ui.create("ImageLabel", {
				Name = `Hito{index}`,
				ZIndex = if index == 1 then 2 else 1,
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundTransparency = 1,
				Image = if tachie then `rbxassetid://{tachie}` else "",
				Parent = e,
			}) :: ImageLabel
			if index > 1 then
				-- 後ろの人は、絵の下の端をぼかす
				Ui.create("UIGradient", {
					Rotation = 90,
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0),
						NumberSequenceKeypoint.new(0.6, 0),
						NumberSequenceKeypoint.new(0.95, 1),
						NumberSequenceKeypoint.new(1, 1),
					}),
					Parent = hito[index],
				})
			end
		end
		local kage = MakiKit.kage("Kage", false, { { 0, 1 }, { 0.6, 1 }, { 0.86, 0.15 }, { 1, 0.05 } })
		kage.ZIndex = 3
		kage.Parent = e
		local jo, joScale = MakiKit.jo(IRO.Usu)
		jo.ZIndex = 4
		jo.Position = UDim2.fromScale(0.5, 0.62)
		jo.Parent = button
		local waku = MakiKit.uchiwaku("Waku", 6)
		waku.frame.Parent = button
		button.Activated:Connect(function()
			local reject = riyu[clan]
			if reject then
				SoundPlayer.playUi("Cancel")
				context.notify(RejectMessage.of(reject), button)
				return
			end
			SoundPlayer.playUi("Confirm")
			context.send("SelectStory", clan)
		end)
		table.insert(fudas, {
			clan = clan,
			button = button,
			ugoki = MakiKit.ugoki(button),
			hito = hito,
			na = MakiKit.mincho({
				Name = "Na",
				ZIndex = 4,
				AnchorPoint = Vector2.new(0, 1),
				TextXAlignment = Enum.TextXAlignment.Center,
				Parent = button,
			}),
			toji = Ui.text({
				Name = "TojiJi",
				ZIndex = 4,
				AnchorPoint = Vector2.new(0, 1),
				Font = Ui.Font.Bold,
				TextColor3 = IRO.Usu,
				TextXAlignment = Enum.TextXAlignment.Center,
				Parent = button,
			}),
			jo = jo,
			joScale = joScale,
			shirushi = MakiKit.shirushi("Kachi", button),
			waku = waku,
			myaku = MakiKit.myaku(waku),
		})
	end

	local ima: Characters.ClanId? = nil
	return {
		egaku = function(v: MakiKit.Egaku)
			local s = v.s
			ima = v.clan
			local requester: SelectionRules.Requester = {
				phase = v.state.phase,
				isLeader = v.leader,
				waiting = v.me ~= nil and v.me.waiting,
			}
			for index, r in SentakuMaki.yokoNarabi(s, #fudas) do
				local fuda = fudas[index]
				local toji = SelectionRules.checkStoryId(fuda.clan, v.state.unlockedStages)
				riyu[fuda.clan] = SelectionRules.checkStory(requester, fuda.clan, v.state.unlockedStages)
				local mine = toji == nil and fuda.clan == v.clan
				fuda.ugoki.oku(r)
				if v.iri then
					fuda.ugoki.iri(index)
				end
				fuda.button.BackgroundColor3 = if toji
					then Color3.new():Lerp(E[fuda.clan].iro, TOJI_AKARUSA)
					else E[fuda.clan].iro
				for ban, hito in fuda.hito do
					local basho = BASHO[ban]
					local okisa = r.width * basho.okisa
					local me = KaoGraphic.meOf(E[fuda.clan].hito[ban])
					hito.Visible = toji == nil or ban == 1
					hito.ImageColor3 = if toji
						then KAGEE
						elseif ban == 1 then Color3.new(1, 1, 1)
						else Color3.new(0.62, 0.62, 0.62)
					hito.Position = UDim2.fromOffset(r.width * basho.x, r.height * basho.y - okisa * me)
					hito.Size = UDim2.fromOffset(okisa, okisa)
				end
				local shita = if s.pc then 26 else 12
				local moji = if s.pc then 78 else 44
				local ji = if s.pc then 27 else 18
				local tojiTakasa = if toji then ji * 1.5 else 0
				fuda.na.Text = Moji.get("Selection.Maki.HenNa", { clan = Characters.clanNameOf(fuda.clan) })
				fuda.na.TextColor3 = if toji then IRO.Kurai else Color3.new(1, 1, 1)
				fuda.na.Position = UDim2.new(0, 6, 1, -shita - tojiTakasa)
				fuda.na.Size = UDim2.new(1, -12, 0, moji)
				MakiKit.osameru(fuda.na, r.width - 20, if toji then moji * 0.8 else moji)
				fuda.toji.Visible = toji ~= nil
				fuda.toji.Text = if toji then TOJI_JI_HYO[toji] or "" else ""
				fuda.toji.TextSize = ji
				fuda.toji.Position = UDim2.new(0, 6, 1, -shita)
				fuda.toji.Size = UDim2.new(1, -12, 0, ji * 1.1)
				fuda.jo.Visible = toji ~= nil
				fuda.joScale.Scale = if s.pc then 3.2 else 2
				-- 並べるステージに全部勝ったか
				local kachi = toji == nil
				for _, stage in Stages.sentakuOf(fuda.clan) do
					kachi = kachi and table.find(v.state.clearedStages, stage.id) ~= nil
				end
				fuda.shirushi.egaku(kachi and "Kachi" or nil, s)
				fuda.waku.set(
					if mine then (if s.pc then 7 else 4) else (if s.pc then 2 else 1),
					if mine then IRO.Kin elseif toji then IRO.TomariMoji else IRO.Moji
				)
				fuda.myaku(mine)
				fuda.button:SetAttribute("Sentaku", mine)
				fuda.button:SetAttribute("Toji", toji)
			end
		end,
		saisho = function(): GuiObject?
			local hajime: GuiObject? = nil
			for _, fuda in fudas do
				if fuda.clan == ima and riyu[fuda.clan] == nil then
					return fuda.button
				end
				if riyu[fuda.clan] == nil then
					hajime = hajime or fuda.button
				end
			end
			return hajime
		end,
	}
end

return MakiHen
