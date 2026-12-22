--!strict
-- 出撃前の画面（巻物。#603）の、下の帯。左に戻る（最初の段は閉じる）、中に組の席、右に決定（出撃の段では出さない）。
--
-- - 席は組の人数の枠（NinzuHyoji.wakuOf）。メンバーは選んだキャラクターの顔（原画のまま）で、本人の席は白い枠、リーダーの席は
--   王冠。見せるだけで、押せない（人数を変えるのは人数の面だけ。本人 2026-12-22。#607）。1 人の時は席を出さない
-- - 決定は、今の段で選ぶものが決まるまで暗い。押せない間は送らない
-- - 知らせ（拒否の理由など）は席の場所に出し、出している間は席を隠す
-- - ゲームパッドでは、戻るは B、決定は Y。戻るは選ばせない
-- - 決定にフォーカスがある間は、朱を明るくして水色の枠を明滅させる。札を選んで決定へ移す時（nerau）は、選んだ札から枠が飛んできて、
--   着いたら光る。フォーカスの無いタッチでは、着いて光った後に枠を消す（本人 2026-12-23。#608）
-- - 確認用に、席の Attribute の Jotai（Junbi・Sentaku・Aki）で読める

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local InputMap = require(ReplicatedStorage.Shared.InputMap)
local KaoGraphic = require(ReplicatedStorage.Shared.KaoGraphic)
local NinzuHyoji = require(ReplicatedStorage.Shared.NinzuHyoji)
local MenuHint = require(script.Parent.Parent.MenuHint)
local Ui = require(script.Parent.Parent.Ui)
local MakiKit = require(script.Parent.MakiKit)

local MakiObi = {}

local IRO = MakiKit.IRO
-- 知らせを出しておく秒数
local SHIRASE_TIME = 4
-- 名前の行の高さと、席と席の間に名前のためにあける幅（大きい画面だけ名前を出す）
local NAMAE_TAKASA = 18
local NAMAE_AIDA = 24
-- 決定・戻ると、中の部品の間
local AIDA = 16
-- 決定のフォーカスの枠の、太さとボタンからの離れ
local NERAI_FUTOSA = 4
local NERAI_HANARE = 6
local NERAI_BASHO = UDim2.fromOffset(-NERAI_HANARE, -NERAI_HANARE)
local NERAI_OKISA = UDim2.new(1, NERAI_HANARE * 2, 1, NERAI_HANARE * 2)
-- 枠が札から飛んでくる動き、着いた時の光、選んでいる間の明滅、タッチで枠を消す動き
local TOBU = TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local HIKARU = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local MYAKU = TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
local KIERU = TweenInfo.new(0.5)

type Seki = {
	frame: Frame,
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
	-- 選んだ札 moto から決定へ、枠を飛ばす
	nerau: (moto: GuiObject?) -> (),
	shirase: (text: string, seconds: number?) -> (),
	kesu: () -> (),
}

function MakiObi.build(): Bubun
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
		-- 枠は下の Nerai で出す
		SelectionImageObject = MakiKit.nuri({ Name = "SelectionFrame", BackgroundTransparency = 1 }),
	})
	kettei.FontFace = MakiKit.MINCHO
	MenuHint.decorate(kettei, { binding = InputMap.ShutsugekiHe, text = "Selection.Maki.Kettei" })
	local hikari = MakiKit.nuri({
		Name = "Hikari",
		ZIndex = 3,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		Parent = kettei,
	})
	local neraiFuchi = MakiKit.fuchi(NERAI_FUTOSA, Ui.Color.Focus)
	local nerai = MakiKit.nuri({
		Name = "Nerai",
		ZIndex = 4,
		Position = NERAI_BASHO,
		Size = NERAI_OKISA,
		BackgroundTransparency = 1,
		Visible = false,
		Parent = kettei,
	}, { neraiFuchi })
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
		-- 札から飛んでくる枠を、面（Men）の上に描く
		ZIndex = 3,
		BackgroundTransparency = 1,
	}, { modoru, kettei, sekiRow, shirase })

	local sekis: { Seki } = {}
	for index = 1, Config.Party.MaxMembers do
		local stroke = MakiKit.fuchi(2, IRO.Moji)
		local seki = MakiKit.nuri({ Name = `Seki{index}`, Parent = sekiRow }, { stroke })
		local kao: ImageLabel = Ui.create("ImageLabel", {
			Name = "Kao",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Parent = seki,
		})
		local kanmuri: ImageLabel = Ui.create("ImageLabel", {
			Name = "Kanmuri",
			ZIndex = 3,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.06, 0.02),
			Rotation = -14,
			BackgroundTransparency = 1,
			Image = MakiKit.KANMURI,
			Parent = seki,
		})
		local namae = Ui.text({
			Name = "Namae",
			AnchorPoint = Vector2.new(0.5, 0),
			TextSize = Ui.TextSize.Small,
			TextColor3 = IRO.Usu,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = seki,
		})
		table.insert(sekis, { frame = seki, stroke = stroke, kao = kao, kanmuri = kanmuri, namae = namae })
	end

	local sekiDasu = true
	local function kousin()
		sekiRow.Visible = sekiDasu and not shirase.Visible
	end

	local function egakuSeki(v: MakiKit.Egaku, hidari: number, migi: number, chuo: number?)
		local s = v.s
		local state = v.state
		local waku = NinzuHyoji.wakuOf(state.jogen, state.members)
		local kazu = math.min(#waku, #sekis)
		local aida = s.seatG + (if s.pc then NAMAE_AIDA else 0)
		local haba = kazu * s.seat + math.max(kazu - 1, 0) * aida
		-- 画面の真ん中に置く。帰還のボタンを出している間だけ、左へ寄せる
		local x = if chuo then math.clamp(chuo - haba / 2, hidari, math.max(migi - haba, hidari)) else hidari
		local y = (s.fh - s.seat - (if s.pc then NAMAE_TAKASA else 0)) / 2
		for index, seki in sekis do
			local jotai = waku[index]
			local member = state.members[index]
			seki.frame.Visible = index <= kazu
			MakiKit.oku(seki.frame, x + (index - 1) * (s.seat + aida), y, s.seat, s.seat)
			local jibun = member ~= nil and member.userId == Players.LocalPlayer.UserId
			local chara = if member then member.character else nil
			seki.frame.BackgroundColor3 = if chara
				then Color3.fromHex(KaoGraphic.jiOf(chara))
				else if member then IRO.Erabi:Lerp(IRO.Fuda, 0.6) else IRO.Men
			seki.frame.BackgroundTransparency = if member then 0 else 0.4
			seki.stroke.Thickness = if jibun then 3 else 2
			seki.stroke.Color = if jibun then IRO.Kami elseif member then IRO.Waku else IRO.Moji
			seki.kao.Image = if chara then KaoGraphic.imageOf(chara, "Tsujo") or "" else ""
			seki.kao.ImageTransparency = if member and member.waiting then 0.6 else 0
			seki.kanmuri.Visible = member ~= nil and member.userId == state.leader and #state.members > 1
			seki.kanmuri.Size = UDim2.fromOffset(s.seat * 0.4, s.seat * 0.325)
			seki.namae.Visible = s.pc and member ~= nil
			seki.namae.Text = if member then member.name else ""
			seki.namae.Position = UDim2.new(0.5, 0, 1, 4)
			seki.namae.Size = UDim2.new(1, NAMAE_AIDA + s.seatG - 6, 0, NAMAE_TAKASA)
			seki.frame:SetAttribute("Jotai", jotai)
		end
	end

	-- 決定を押せるか、決定にフォーカスがあるか
	local susumeru = false
	local fokasu = false
	local function nuru()
		-- 選んだボタンを暗くする標準の色は、押せないように見えるので使わない
		kettei.AutoButtonColor = susumeru and not fokasu
		kettei.BackgroundColor3 = if not susumeru then IRO.Men elseif fokasu then IRO.ShuAkari else IRO.Shu
	end

	local ugoki: { Tween } = {}
	local function ugokasu(object: Instance, info: TweenInfo, saki: { [string]: any }): Tween
		local tween = TweenService:Create(object, info, saki)
		table.insert(ugoki, tween)
		tween:Play()
		return tween
	end
	-- 動きを止め、枠を決定の周りに置いた元の姿に戻す
	local function modosu()
		for _, tween in ugoki do
			tween:Cancel()
		end
		table.clear(ugoki)
		hikari.BackgroundTransparency = 1
		neraiFuchi.Transparency = 0
		nerai.Position = NERAI_BASHO
		nerai.Size = NERAI_OKISA
		nerai.Visible = fokasu
	end
	local function awaseruFokasu()
		local ima = GuiService.SelectedObject == kettei
		if ima == fokasu then
			return
		end
		fokasu = ima
		nuru()
		modosu()
		if ima then
			ugokasu(neraiFuchi, MYAKU, { Transparency = 0.65 })
		end
	end
	GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(awaseruFokasu)

	local function nerau(moto: GuiObject?)
		-- フォーカスの知らせは遅れて届くので、先に合わせる（後から届くと、飛ばした枠が元の場所へ戻る）
		awaseruFokasu()
		modosu()
		nerai.Visible = true
		-- 画面の倍率（UIScale）を外した大きさで置く
		local bai = kettei.AbsoluteSize.X / math.max(kettei.Size.X.Offset, 1)
		if moto and bai > 0 then
			local basho = (moto.AbsolutePosition - kettei.AbsolutePosition) / bai
			local okisa = moto.AbsoluteSize / bai
			nerai.Position = UDim2.fromOffset(basho.X, basho.Y)
			nerai.Size = UDim2.fromOffset(okisa.X, okisa.Y)
		end
		ugokasu(nerai, TOBU, { Position = NERAI_BASHO, Size = NERAI_OKISA }).Completed:Once(function(jotai)
			if jotai ~= Enum.PlaybackState.Completed then
				return
			end
			hikari.BackgroundTransparency = 0.35
			ugokasu(hikari, HIKARU, { BackgroundTransparency = 1 })
			if fokasu then
				ugokasu(neraiFuchi, MYAKU, { Transparency = 0.65 })
			else
				ugokasu(neraiFuchi, KIERU, { Transparency = 1 })
			end
		end)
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
		nerau = nerau,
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
			susumeru = obi.susumeru
			nuru()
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
