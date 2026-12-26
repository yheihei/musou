--!strict
-- 出撃前の画面（#647）の、「シナリオをえらぶ」。どのクランの編を遊ぶかをリーダーが選ぶ（Remotes.SelectStory）。押したら、届いた
-- ところでステージの画面へ進む。判定はサーバーが行う（選べないものは、送らずに理由を出す）。
--
-- - 4 つのクランを縦長の札で横に並べる。絵はクランの紋を染めた軍旗（assets/sentaku/hen）。人物の絵は、キャラの画面と
--   見分けがつかないので出さない（本人 2026-12-26）。選んである編は金の枠
-- - まだ選べない編は、旗の絵を暗くして錠と「準備中」（または「未開放」）を出す。選べる編が 1 つの間も並べて、この先が
--   あることを見せる（本人 2026-12-25）
-- - 並べるステージに全部勝った編には「クリア」の印
-- - 確認用に、札の Attribute で読める。Sentaku は選んでいるか、Toji は選べない理由

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Characters = require(ReplicatedStorage.Shared.Characters)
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
-- 札の絵（1024 × 1536。下の 3 割は題のための黒い地面）
local HATA: { [string]: string } = {
	Iga = "rbxassetid://114894533883366",
	Koga = "rbxassetid://88423272588441",
	Fuma = "rbxassetid://70585405806028",
	Saika = "rbxassetid://127450809256187",
}
-- 絵の縦横比（幅 ÷ 高さ）と、札の幅に対する絵の幅の上限。細長い札（PC の 16:9）で、旗竿の端や旗の角が切れないようにする。
-- 絵が札の下まで届かない分は、札の地の黒がそのまま続く
local HATA_HI = 2 / 3
local HATA_SAIDAI = 1.14
-- 選べない編の、絵に掛ける色。紋と旗の形が読める暗さに留める
local TOJI_IRO = Color3.fromRGB(82, 82, 88)
-- 錠の高さ（札の高さに対する比）。紋と題の間
local JO_Y = 0.66
-- 選べない編に添える字（SelectionRules.checkStoryId の理由で引く）
local TOJI_JI_HYO: { [string]: string } = Moji.hyoOf({
	StoryNotReady = "Selection.Stage.Closed.StoryNotReady",
	StoryLocked = "Selection.Stage.Closed.StoryLocked",
})

type Fuda = {
	clan: Characters.ClanId,
	button: TextButton,
	ugoki: MakiKit.Ugoki,
	hata: ImageLabel,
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
			BackgroundColor3 = IRO.Men,
			BackgroundTransparency = 0,
			SelectionImageObject = MakiKit.fokasu(),
			Parent = naka,
		})
		stroke.Enabled = false
		local e = MakiKit.kiri("E", button)
		local hata = Ui.create("ImageLabel", {
			Name = "Hata",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			BackgroundTransparency = 1,
			Image = HATA[clan],
			Parent = e,
		}) :: ImageLabel
		local kage = MakiKit.kage("Kage", false, { { 0, 1 }, { 0.6, 1 }, { 0.86, 0.15 }, { 1, 0.05 } })
		kage.ZIndex = 3
		kage.Parent = e
		local jo, joScale = MakiKit.jo(IRO.Usu)
		jo.ZIndex = 4
		jo.Position = UDim2.fromScale(0.5, JO_Y)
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
			hata = hata,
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

	-- 画面を開く前に読んでおく（初めて出す時に、絵の無い札を見せない）
	task.spawn(function()
		local hatas: { Instance } = {}
		for _, fuda in fudas do
			table.insert(hatas, fuda.hata)
		end
		ContentProvider:PreloadAsync(hatas)
	end)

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
				local haba = math.max(r.width, math.min(r.height * HATA_HI, r.width * HATA_SAIDAI))
				fuda.hata.Size = UDim2.fromOffset(haba, haba / HATA_HI)
				fuda.hata.ImageColor3 = if toji then TOJI_IRO else Color3.new(1, 1, 1)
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
