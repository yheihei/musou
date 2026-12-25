--!strict
-- 出撃前の画面（#647）の、上の帯。左に戻る（最初の画面では閉じる）、その右に見出し、右端に選んだステージの小さい札と組の席。
--
-- - 見出しは 1 つだけで、その画面で何をするかを言い切る
-- - ステージの札はキャラの画面にだけ出し、リーダーが押すとステージの画面へ戻る
-- - 席は組の人数の枠（NinzuHyoji.wakuOf）で、キャラの画面にだけ出す。メンバーは選んだキャラクターの顔（原画のまま）で、本人の席は
--   白い枠、リーダーの席は王冠、待機中の人は顔を薄くする。見せるだけで、押せない（#607）。1 人の時は席を出さない
-- - ゲームパッドでは、戻るは B。戻るは選ばせない
-- - 確認用に、席の Attribute の Jotai（Junbi・Sentaku・Aki）で読める

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local InputMap = require(ReplicatedStorage.Shared.InputMap)
local KaoGraphic = require(ReplicatedStorage.Shared.KaoGraphic)
local Moji = require(ReplicatedStorage.Shared.Moji)
local NinzuHyoji = require(ReplicatedStorage.Shared.NinzuHyoji)
local SentakuMaki = require(ReplicatedStorage.Shared.SentakuMaki)
local Stages = require(ReplicatedStorage.Shared.Stages)
local MenuHint = require(script.Parent.Parent.MenuHint)
local Ui = require(script.Parent.Parent.Ui)
local MakiKit = require(script.Parent.MakiKit)
local StageEyecatch = require(script.Parent.StageEyecatch)

local MakiAtama = {}

local IRO = MakiKit.IRO
-- 画面ごとの見出し（SentakuMaki の画面の番号の順）
local MIDASHI = {
	"Selection.Maki.Ninzu",
	"Selection.Maki.Hen",
	"Selection.Maki.Senjo",
	"Selection.Maki.Chara",
	"Selection.Maki.Ninkei",
}
-- 英語の見出しの、日本語に対する大きさ
local EIGO = 0.86
-- 見出しの入りの動き
local IRI = TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
-- ゲームパッドのボタンの絵のために、戻るを広げる幅
local E_HABA = 28

type Seki = {
	frame: Frame,
	stroke: UIStroke,
	kao: ImageLabel,
	kanmuri: ImageLabel,
}

export type Atama = {
	frame: Frame,
	modoru: TextButton,
	-- 選んだステージの小さい札
	stage: TextButton,
	egaku: (v: MakiKit.Egaku, dan: number, modoreru: boolean) -> (),
}

function MakiAtama.build(): Atama
	local modoru, modoruStroke = MakiKit.botan({
		Name = "Modoru",
		BackgroundColor3 = IRO.Tomari,
		BackgroundTransparency = 0,
		Text = "",
		Selectable = false,
	})
	modoruStroke.Color = IRO.Waku
	modoruStroke.Thickness = 2
	local modoruJi = MenuHint.decorate(modoru, { binding = InputMap.Modoru, text = "Selection.Maki.Modoru" })
	-- 左向きの矢印（2 本の棒）
	local yaBo: { Frame } = {}
	local ya =
		MakiKit.nuri({ Name = "Ya", AnchorPoint = Vector2.new(0, 0.5), BackgroundTransparency = 1, Parent = modoru })
	for index = 1, 2 do
		yaBo[index] = MakiKit.nuri({
			Name = `Bo{index}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, if index == 1 then 0.29 else 0.71),
			Size = UDim2.fromScale(0.8, 0.2),
			Rotation = if index == 1 then -45 else 45,
			BackgroundColor3 = Ui.Color.Text,
			Parent = ya,
		})
	end
	local midashi = MakiKit.mincho({ Name = "Midashi" })

	local stage, stageStroke = MakiKit.botan({
		Name = "Stage",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = IRO.Ai,
		BackgroundTransparency = 0,
		SelectionImageObject = MakiKit.fokasu(),
	})
	stageStroke.Enabled = false
	local e = MakiKit.kiri("E", stage)
	local art: ImageLabel = Ui.create("ImageLabel", {
		Name = "Art",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Crop,
		Parent = e,
	})
	local kage = MakiKit.kage("Kage", true, { { 0, 0.08 }, { 0.2, 0.1 }, { 1, 0.62 } })
	kage.ZIndex = 2
	kage.Parent = e
	local ban = MakiKit.mincho({ Name = "Ban", ZIndex = 3, Parent = stage })
	local na = MakiKit.mincho({ Name = "Na", ZIndex = 3, TextWrapped = true, Parent = stage })
	local waku = MakiKit.uchiwaku("Waku", 4)
	waku.frame.Parent = stage
	local stageUgoki = MakiKit.ugoki(stage)

	local sekiRow = MakiKit.nuri({ Name = "Seki", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local sekis: { Seki } = {}
	for index = 1, Config.Party.MaxMembers do
		local stroke = MakiKit.fuchi(2, IRO.Moji)
		local seki = MakiKit.nuri({ Name = `Seki{index}`, Parent = sekiRow }, { stroke })
		table.insert(sekis, {
			frame = seki,
			stroke = stroke,
			kao = Ui.create("ImageLabel", {
				Name = "Kao",
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Parent = seki,
			}) :: ImageLabel,
			kanmuri = Ui.create("ImageLabel", {
				Name = "Kanmuri",
				ZIndex = 3,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.06, 0.02),
				Size = UDim2.fromScale(0.46, 0.37),
				Rotation = -14,
				BackgroundTransparency = 1,
				Image = MakiKit.KANMURI,
				Parent = seki,
			}) :: ImageLabel,
		})
	end

	-- 席を並べ、使った幅を返す。migi は右端
	local function egakuSeki(v: MakiKit.Egaku, migi: number): number
		local s = v.s
		local jotaiList = NinzuHyoji.wakuOf(v.state.jogen, v.state.members)
		local kazu = math.min(#jotaiList, #sekis)
		local haba = if kazu > 0 then kazu * s.seat + (kazu - 1) * s.seatG else 0
		for index, seki in sekis do
			local member = v.state.members[index]
			seki.frame.Visible = index <= kazu
			MakiKit.oku(
				seki.frame,
				migi - haba + (index - 1) * (s.seat + s.seatG),
				(s.atama - s.seat) / 2,
				s.seat,
				s.seat
			)
			local jibun = member ~= nil and member.userId == Players.LocalPlayer.UserId
			local chara = if member then member.character else nil
			seki.frame.BackgroundColor3 = if chara
				then Color3.fromHex(KaoGraphic.jiOf(chara))
				else if member then IRO.Fuda else IRO.Men
			seki.frame.BackgroundTransparency = if member then 0 else 0.5
			seki.stroke.Thickness = if jibun then 3 else 2
			seki.stroke.Color = if jibun then IRO.Kami elseif member then IRO.Waku else IRO.TomariMoji
			seki.kao.Image = if chara then KaoGraphic.imageOf(chara, "Tsujo") or "" else ""
			seki.kao.ImageTransparency = if member and member.waiting then 0.6 else 0
			seki.kanmuri.Visible = member ~= nil and member.userId == v.state.leader and #v.state.members > 1
			seki.frame:SetAttribute("Jotai", jotaiList[index])
		end
		return haba
	end

	return {
		frame = MakiKit.nuri(
			{ Name = "Atama", ZIndex = 3, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 },
			{ modoru, midashi, sekiRow, stage }
		),
		modoru = modoru,
		stage = stage,
		egaku = function(v: MakiKit.Egaku, dan: number, modoreru: boolean)
			local s = v.s
			modoruJi(if modoreru then "Selection.Maki.Modoru" else "Selection.Maki.Tojiru")
			local pad = Ui.inputKind() == "Gamepad"
			local bw = s.bw + (if pad and not s.pc then E_HABA else 0)
			MakiKit.oku(modoru, s.x, (s.atama - s.bh) / 2, bw, s.bh)
			modoru.TextSize = s.bf
			-- 矢印のぶん、字を右へ寄せる。ボタンの絵が右に出ている時は、寄せない
			ya.Visible = modoreru
			local yaOkisa = s.bf * 0.6
			ya.Position = UDim2.new(0, if s.pc then 18 else 6, 0.5, 0)
			ya.Size = UDim2.fromOffset(yaOkisa, yaOkisa)

			local chara = dan == SentakuMaki.CHARA
			local migi = s.w - s.x
			stage.Visible = chara and v.stage ~= nil
			if v.stage then
				local r = SentakuMaki.chipOf(s)
				stageUgoki.oku(r)
				stage.Selectable = v.leader
				art.Image = StageEyecatch.imageOf(v.stage.eyecatch) or ""
				local list = Stages.sentakuOf(v.stage.clan)
				local jun = 0
				for index, item in list do
					if item.id == v.stage.id then
						jun = index
					end
				end
				local banMoji = if s.pc then 43 else 26
				local hidari = if s.pc then 14 else 8
				ban.Text = if jun > 0 then tostring(jun) else ""
				ban.TextSize = banMoji
				MakiKit.oku(ban, hidari, 0, banMoji * 0.7, r.height)
				na.Text = Stages.nameOf(v.stage.id)
				local naX = hidari + (if jun > 0 then banMoji * 0.7 else 0)
				MakiKit.oku(na, naX, 0, r.width - naX - 6, r.height)
				local moji = if s.pc then 28 else 18
				if v.eigo then
					-- 英語の題は長いので、2 行に折り返す
					na.TextSize = math.floor(moji * 0.8)
				else
					MakiKit.osameru(na, r.width - naX - 8, moji)
				end
				waku.set(if s.pc then 2 else 1, IRO.Moji)
				if stage.Visible then
					migi = r.x - (if s.pc then 26 else 12)
				end
			end
			sekiRow.Visible = chara
			local sekiHaba = egakuSeki(v, migi)
			if chara and sekiHaba > 0 then
				migi -= sekiHaba + s.seatG * 2
			end

			local mx = s.x + bw + (if s.pc then 28 else 12)
			midashi.Text = Moji.get(MIDASHI[dan])
			MakiKit.osameru(midashi, migi - mx, math.floor(s.hf * (if v.eigo then EIGO else 1)))
			local basho = UDim2.fromOffset(mx, 0)
			midashi.Size = UDim2.fromOffset(migi - mx, s.atama)
			if v.iri then
				midashi.Position = UDim2.fromOffset(mx - 40, 0)
				midashi.TextTransparency = 1
				TweenService:Create(midashi, IRI, { Position = basho, TextTransparency = 0 }):Play()
			else
				midashi.Position = basho
			end
		end,
	}
end

return MakiAtama
