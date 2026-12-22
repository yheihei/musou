--!strict
-- 出撃前の画面（巻物。#603）の、下の帯。左に戻る（最初の段は閉じる）、中に組の席、右に決定（出撃の段では出さない）。
--
-- - 席は組の人数の枠（NinzuHyoji.wakuOf）。メンバーは選んだキャラクターの顔（原画のまま）で、本人の席は白い枠、リーダーの席は
--   王冠。募集の組のリーダーは、「+」の席を押すとそこまで席を開け、空いた席を押すとそこから閉じる（Remotes.SetKumiJogen）。
--   募集の組でなければ、いる人の席だけを出す
-- - 決定は、今の段で選ぶものが決まるまで暗い。押せない間は送らない
-- - 知らせ（拒否の理由など）は席の場所に出し、出している間は席を隠す
-- - ゲームパッドでは、戻るは B、決定は Y。戻るは選ばせない
-- - 確認用に、席の Attribute の Jotai（Junbi・Sentaku・Aki・Toji）で読める

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local InputMap = require(ReplicatedStorage.Shared.InputMap)
local KaoGraphic = require(ReplicatedStorage.Shared.KaoGraphic)
local NinzuHyoji = require(ReplicatedStorage.Shared.NinzuHyoji)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local MenuHint = require(script.Parent.Parent.MenuHint)
local Ui = require(script.Parent.Parent.Ui)
local MakiKit = require(script.Parent.MakiKit)
local SectionKit = require(script.Parent.SectionKit)

local MakiObi = {}

local IRO = MakiKit.IRO
-- 知らせを出しておく秒数
local SHIRASE_TIME = 4
-- 名前の行の高さと、席と席の間に名前のためにあける幅（大きい画面だけ名前を出す）
local NAMAE_TAKASA = 18
local NAMAE_AIDA = 24
-- 決定・戻ると、中の部品の間
local AIDA = 16

type Seki = {
	button: TextButton,
	stroke: UIStroke,
	kao: ImageLabel,
	kanmuri: ImageLabel,
	namae: TextLabel,
}

-- 帯を描くのに要る様子
export type Obi = {
	-- 戻る先の段があるか（無ければ閉じる）
	modoreru: boolean,
	-- 決定を出すか、押せるか
	ketteiDasu: boolean,
	susumeru: boolean,
	-- 席を出すか
	sekiDasu: boolean,
	-- 「公開ロビーへ戻る」のためにあける幅（無ければ 0）
	kikan: number,
}

export type Bubun = {
	frame: Frame,
	egaku: (v: MakiKit.Egaku, obi: Obi) -> (),
	modoru: TextButton,
	kettei: TextButton,
	shirase: (text: string, seconds: number?) -> (),
	kesu: () -> (),
}

function MakiObi.build(context: SectionKit.Context): Bubun
	local modoru, modoruStroke = MakiKit.botan({
		Name = "Modoru",
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = IRO.Tomari,
		BackgroundTransparency = 0,
		TextColor3 = Ui.Color.Text,
		Text = "",
		Selectable = false,
	})
	modoruStroke.Color = IRO.Waku
	local modoruJi = MenuHint.decorate(modoru, { binding = InputMap.Modoru, text = "Selection.Maki.Modoru" })
	local kettei, ketteiStroke = MakiKit.botan({
		Name = "Kettei",
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundTransparency = 0,
		Text = "",
	})
	kettei.FontFace = MakiKit.MINCHO
	MenuHint.decorate(kettei, { binding = InputMap.ShutsugekiHe, text = "Selection.Maki.Kettei" })
	local sekiRow = MakiKit.nuri({
		Name = "Seki",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	})
	local shirase = Ui.text({
		Name = "Shirase",
		ZIndex = 5,
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = IRO.Tomari,
		BackgroundTransparency = 0,
		Font = Ui.Font.Bold,
		TextColor3 = Ui.Color.HealthLow,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
	})
	Ui.create("UIPadding", {
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 12),
		Parent = shirase,
	})
	local frame = MakiKit.nuri({
		Name = "Obi",
		BackgroundTransparency = 1,
	}, { modoru, kettei, sekiRow, shirase })

	-- 席を押した時に変える人数（届いた様子で決める。押しても変わらない席は nil）
	local kaeruNinzu: { [number]: number } = {}
	local sekis: { Seki } = {}
	for index = 1, Config.Party.MaxMembers do
		local button, stroke = MakiKit.botan({
			Name = `Seki{index}`,
			Font = Ui.Font.Heavy,
			Parent = sekiRow,
		})
		local kao: ImageLabel = Ui.create("ImageLabel", {
			Name = "Kao",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Parent = button,
		})
		local kanmuri: ImageLabel = Ui.create("ImageLabel", {
			Name = "Kanmuri",
			ZIndex = 3,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.06, 0.02),
			Rotation = -14,
			BackgroundTransparency = 1,
			Image = MakiKit.KANMURI,
			Parent = button,
		})
		local namae = Ui.text({
			Name = "Namae",
			AnchorPoint = Vector2.new(0.5, 0),
			TextSize = Ui.TextSize.Small,
			TextColor3 = IRO.Usu,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = button,
		})
		button.Activated:Connect(function()
			local ninzu = kaeruNinzu[index]
			if ninzu then
				SoundPlayer.playUi("Confirm")
				context.send("SetKumiJogen", ninzu)
			end
		end)
		table.insert(sekis, { button = button, stroke = stroke, kao = kao, kanmuri = kanmuri, namae = namae })
	end

	local sekiDasu = true
	local function kousin()
		sekiRow.Visible = sekiDasu and not shirase.Visible
	end

	local function egakuSeki(v: MakiKit.Egaku, hidari: number, migi: number, chuo: number?)
		local s = v.s
		local state = v.state
		local jogen = state.jogen
		local kazu = if jogen then #sekis else math.min(#state.members, #sekis)
		local waku = NinzuHyoji.wakuOf(jogen or #state.members, state.members, #sekis)
		local aida = s.seatG + (if s.pc then NAMAE_AIDA else 0)
		local haba = kazu * s.seat + math.max(kazu - 1, 0) * aida
		-- 画面の真ん中に置く。帰還のボタンを出している間だけ、左へ寄せる
		local x = if chuo then math.clamp(chuo - haba / 2, hidari, math.max(migi - haba, hidari)) else hidari
		local y = (s.fh - s.seat - (if s.pc then NAMAE_TAKASA else 0)) / 2
		table.clear(kaeruNinzu)
		for index, seki in sekis do
			local jotai = waku[index]
			local member = state.members[index]
			seki.button.Visible = index <= kazu
			MakiKit.oku(seki.button, x + (index - 1) * (s.seat + aida), y, s.seat, s.seat)
			if v.leader and jogen and not member then
				kaeruNinzu[index] = if jotai == "Aki" then index - 1 else index
			end
			local oseru = kaeruNinzu[index] ~= nil
			local jibun = member ~= nil and member.userId == Players.LocalPlayer.UserId
			seki.button.Active = oseru
			seki.button.Selectable = oseru
			seki.button.AutoButtonColor = oseru
			local chara = if member then member.character else nil
			seki.button.BackgroundColor3 = if chara
				then Color3.fromHex(KaoGraphic.jiOf(chara))
				else if member then IRO.Erabi:Lerp(IRO.Fuda, 0.6) else IRO.Men
			seki.button.BackgroundTransparency = if member then 0 elseif jotai == "Aki" then 0.4 else 0.75
			seki.stroke.Thickness = if jibun then 3 else 2
			seki.stroke.Color = if jibun
				then IRO.Kami
				elseif member then IRO.Waku
				elseif jotai == "Aki" then IRO.Moji
				else IRO.TomariMoji
			seki.kao.Image = if chara then KaoGraphic.imageOf(chara, "Tsujo") or "" else ""
			seki.kao.ImageTransparency = if member and member.waiting then 0.6 else 0
			seki.kanmuri.Visible = member ~= nil and member.userId == state.leader and #state.members > 1
			seki.kanmuri.Size = UDim2.fromOffset(s.seat * 0.4, s.seat * 0.325)
			seki.button.Text = if jotai == "Toji" and v.leader and jogen then "+" else ""
			seki.button.TextSize = if s.pc then 24 else 18
			seki.button.TextColor3 = IRO.Usu
			seki.namae.Visible = s.pc and member ~= nil
			seki.namae.Text = if member then member.name else ""
			seki.namae.Position = UDim2.new(0.5, 0, 1, 4)
			seki.namae.Size = UDim2.new(1, NAMAE_AIDA + s.seatG - 6, 0, NAMAE_TAKASA)
			seki.button:SetAttribute("Jotai", jotai)
		end
	end

	local token = 0
	local function kesu()
		token += 1
		shirase.Text = ""
		shirase.Visible = false
		kousin()
	end

	return {
		frame = frame,
		modoru = modoru,
		kettei = kettei,
		egaku = function(v: MakiKit.Egaku, obi: Obi)
			local s = v.s
			local mannaka = s.fh / 2
			modoruJi(if obi.modoreru then "Selection.Maki.Modoru" else "LobbyWindow.Close")
			modoru.Position = UDim2.fromOffset(0, mannaka)
			modoru.Size = UDim2.fromOffset(s.bw, s.bh)
			modoru.TextSize = if s.pc then 18 else 15
			kettei.Visible = obi.ketteiDasu
			kettei.Position = UDim2.fromOffset(s.w, mannaka)
			kettei.Size = UDim2.fromOffset(s.gow, s.goh)
			kettei.TextSize = s.gof
			kettei.Selectable = obi.susumeru
			kettei.AutoButtonColor = obi.susumeru
			kettei.BackgroundColor3 = if obi.susumeru then IRO.Shu else IRO.Men
			kettei.BackgroundTransparency = if obi.susumeru then 0 else 0.4
			kettei.TextColor3 = if obi.susumeru then Color3.new(1, 1, 1) else IRO.Kurai
			ketteiStroke.Color = if obi.susumeru then IRO.ShuFuchi else IRO.Waku
			ketteiStroke.Thickness = if s.pc then 2 else 1
			kettei:SetAttribute("Dekiru", obi.susumeru)
			local hidari = s.bw + AIDA
			local migi = s.w - (if obi.ketteiDasu then s.gow + AIDA else 0)
			sekiDasu = obi.sekiDasu
			local kikanAri = obi.kikan > 0
			local sekiMigi = migi - (if kikanAri then obi.kikan + AIDA else 0)
			egakuSeki(v, hidari, sekiMigi, if kikanAri then nil else s.w / 2)
			shirase.TextSize = if s.pc then Ui.TextSize.Body else Ui.TextSize.Small
			shirase.Position = UDim2.fromOffset(hidari, mannaka)
			-- 席と同じ場所に出す。決定が無い段でも、帰還のボタンがなければ右へ広げない
			local shiraseMigi = if kikanAri then sekiMigi else s.w - s.gow - AIDA
			shirase.Size = UDim2.fromOffset(shiraseMigi - hidari, if s.pc then 64 else 56)
			kousin()
		end,
		shirase = function(text: string, seconds: number?)
			token += 1
			local ima = token
			shirase.Text = text
			shirase.Visible = text ~= ""
			kousin()
			task.delay(seconds or SHIRASE_TIME, function()
				if token == ima then
					kesu()
				end
			end)
		end,
		kesu = kesu,
	}
end

return MakiObi
