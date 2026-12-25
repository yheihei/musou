--!strict
-- 出撃前の画面（#647）の、「ステージをえらぶ」。選んだシナリオのステージを大きな絵の札で並べ、リーダーが選ぶ（Remotes.SelectStage）。
-- 押したら、届いたところでキャラの画面へ進む。リーダーが開放したステージだけを選べる。判定はサーバーが行う（押したら SelectionRules を
-- クライアントでも呼び、選べなければ送らずに理由を出す）。並べるステージは Stages.sentakuOf（試験用ステージは並べない）。
--
-- - 札は絵・番号・題。勝ったステージは「クリア」、次に遊ぶステージ（開いていて、まだ勝っていない先頭。2 番目から）は「NEW」の印。
--   選んであるステージは金の枠が明滅する
-- - 開いていないステージは暗くして錠を出し、押すと「ステージ N をクリアするとひらきます」
-- - 進行の保存が全部失敗している間は、札の上の右端にその旨を出す（Progress.hozonShippaiText）
-- - 確認用に、札の Attribute で読める。Sentaku は選んでいるか、Toji は選べない理由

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
-- 英語の題の、日本語に対する大きさ
local EIGO = 0.78

type Fuda = {
	id: string,
	button: TextButton,
	ugoki: MakiKit.Ugoki,
	maku: Frame,
	kage: Frame,
	ban: TextLabel,
	na: TextLabel,
	jo: Frame,
	joScale: UIScale,
	shirushi: MakiKit.Shirushi,
	waku: MakiKit.Uchiwaku,
	myaku: (on: boolean) -> (),
}

local function buildFuda(stage: Stages.Stage, naka: Frame): Fuda
	local button, stroke = MakiKit.botan({
		Name = stage.id,
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = IRO.Ai,
		BackgroundTransparency = 0,
		SelectionImageObject = MakiKit.fokasu(),
		Parent = naka,
	})
	stroke.Enabled = false
	local e = MakiKit.kiri("E", button)
	if stage.eyecatch then
		local art = MakiKit.nuri({
			Name = "Art",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Parent = e,
		})
		StageEyecatch.add(art, stage.eyecatch)
	else
		-- 絵の無いステージの地
		local muji = MakiKit.asanoha(0.8)
		muji.haba(80)
		muji.image.Parent = e
	end
	local kage = MakiKit.kage("Kage", false, { { 0, 1 }, { 0.45, 1 }, { 1, 0.07 } })
	kage.ZIndex = 2
	kage.Parent = e
	local maku = MakiKit.nuri({
		Name = "Maku",
		ZIndex = 3,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = IRO.Men,
		BackgroundTransparency = 0.18,
		Parent = e,
	})
	local jo, joScale = MakiKit.jo(IRO.Usu)
	jo.ZIndex = 4
	jo.Parent = button
	local waku = MakiKit.uchiwaku("Waku", 6)
	waku.frame.Parent = button
	return {
		id = stage.id,
		button = button,
		ugoki = MakiKit.ugoki(button),
		maku = maku,
		kage = kage,
		ban = MakiKit.mincho({
			Name = "Ban",
			ZIndex = 5,
			BackgroundTransparency = 0,
			BackgroundColor3 = IRO.Ji,
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = button,
		}),
		na = MakiKit.mincho({
			Name = "Na",
			ZIndex = 5,
			AnchorPoint = Vector2.new(0, 1),
			Parent = button,
		}),
		jo = jo,
		joScale = joScale,
		shirushi = MakiKit.shirushi("Shirushi", button),
		waku = waku,
		myaku = MakiKit.myaku(waku),
	}
end

export type Bubun = MakiKit.Bubun & {
	-- ステージ id の札（キャラの画面へ進む時に、絵を飛ばす元）
	fudaOf: (id: string) -> GuiObject?,
}

function MakiStage.build(context: SectionKit.Context, naka: Frame): Bubun
	local hozon = Ui.text({
		Name = "Hozon",
		AnchorPoint = Vector2.new(1, 0.5),
		Font = Ui.Font.Bold,
		TextColor3 = Ui.Color.Accent,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextWrapped = true,
		Parent = naka,
	})
	local fudas: { Fuda } = {}
	local fudaClan: Characters.ClanId? = nil
	local sentaku: string? = nil
	-- 選べない理由と、開いていないステージの手前のステージの番号
	local riyu: { [string]: SelectionRules.Reject? } = {}

	local function osu(id: string, ban: number, button: GuiObject)
		local reject = riyu[id]
		if not reject then
			SoundPlayer.playUi("Confirm")
			context.send("SelectStage", id)
			return
		end
		SoundPlayer.playUi("Cancel")
		context.notify(
			if reject == "StageLocked" and ban > 1
				then Moji.get("Selection.Maki.Hirakikata", { n = ban - 1 })
				else RejectMessage.of(reject),
			button
		)
	end

	local function egaku(v: MakiKit.Egaku)
		local s = v.s
		sentaku = v.state.stage
		local requester: SelectionRules.Requester = {
			phase = v.state.phase,
			isLeader = v.leader,
			waiting = v.me ~= nil and v.me.waiting,
		}
		if fudaClan ~= v.clan then
			fudaClan = v.clan
			for _, fuda in fudas do
				fuda.button:Destroy()
			end
			table.clear(fudas)
			for index, stage in Stages.sentakuOf(v.clan) do
				local fuda = buildFuda(stage, naka)
				fuda.button.Activated:Connect(function()
					osu(fuda.id, index, fuda.button)
				end)
				table.insert(fudas, fuda)
			end
		end
		local atarashii = false
		for index, r in SentakuMaki.stageNarabi(s, #fudas) do
			local fuda = fudas[index]
			riyu[fuda.id] = SelectionRules.checkStage(requester, fuda.id, v.state.unlockedStages)
			local toji = SelectionRules.checkStageId(fuda.id, v.state.unlockedStages)
			local kachi = table.find(v.state.clearedStages, fuda.id) ~= nil
			local mine = toji == nil and fuda.id == sentaku
			local shirushi: ("Kachi" | "Atarashii")? = nil
			if kachi then
				shirushi = "Kachi"
			elseif toji == nil and not atarashii then
				-- 最初のステージだけの間は、ほかと比べるものが無いので付けない
				atarashii = true
				shirushi = if index > 1 then "Atarashii" else nil
			end
			fuda.ugoki.oku(r)
			if v.iri then
				fuda.ugoki.iri(index)
			end
			fuda.maku.Visible = toji ~= nil
			fuda.kage.Visible = toji == nil
			fuda.jo.Visible = toji ~= nil
			fuda.joScale.Scale = r.height * 0.24 / 20
			fuda.ban.Text = tostring(index)
			fuda.ban.TextSize = s.nf
			fuda.ban.TextColor3 = if toji then IRO.Waku else Color3.new(1, 1, 1)
			fuda.ban.Size = UDim2.fromOffset(s.no, s.no)
			fuda.na.Visible = toji == nil
			fuda.na.Text = Stages.nameOf(fuda.id)
			local hidari = if s.pc then 20 else 10
			fuda.na.Position = UDim2.new(0, hidari, 1, if s.pc then -14 else -7)
			fuda.na.Size = UDim2.new(1, -hidari * 2, 0, s.tf * 1.3)
			MakiKit.osameru(fuda.na, r.width - hidari * 2, math.floor(s.tf * (if v.eigo then EIGO else 1)))
			fuda.shirushi.egaku(shirushi, s)
			fuda.waku.set(
				if mine then (if s.pc then 7 else 4) else (if s.pc then 2 else 1),
				if mine then IRO.Kin elseif toji then IRO.TomariMoji else IRO.Moji
			)
			fuda.myaku(mine)
			fuda.button:SetAttribute("Sentaku", mine)
			fuda.button:SetAttribute("Toji", toji)
		end
		local shippai = Players.LocalPlayer:GetAttribute(Progress.MIHOZON_ATTRIBUTE) == true
		hozon.Visible = shippai
		hozon.Text = if shippai then Progress.hozonShippaiText() else ""
		hozon.TextSize = if s.pc then 23 else 16
		hozon.Position = UDim2.fromOffset(s.w - s.x, s.atama / 2)
		hozon.Size = UDim2.fromOffset(s.w * 0.28, s.atama)
	end

	return {
		egaku = egaku,
		saisho = function(): GuiObject?
			local hajime: GuiObject? = nil
			for _, fuda in fudas do
				if riyu[fuda.id] == nil then
					if fuda.id == sentaku then
						return fuda.button
					end
					hajime = hajime or fuda.button
				end
			end
			return hajime
		end,
		fudaOf = function(id: string): GuiObject?
			for _, fuda in fudas do
				if fuda.id == id then
					return fuda.button
				end
			end
			return nil
		end,
	}
end

return MakiStage
