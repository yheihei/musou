--!strict
-- 出撃前の画面（巻物。#603）の、人数の面（#604）。募集の組のリーダーが、組の人数の上限を選ぶ（Remotes.SetKumiJogen）。
-- 変えられるかはサーバーが判定する。
--
-- - 開いた面: 1 から最大の人数までの縦の札。札には数字と、その人数ぶんの人（キャラクターを選んだ人は顔、ほかは人の形の印。
--   いる人は明るく、空きは暗い）。選んだ札は金の枠
-- - 今いる人数より少ない札は、暗くして押せない
-- - 畳んだ面と出撃の段: 選んだ数字だけ
-- - 確認用に、札の Attribute の Sentaku（選んでいるか）で読める

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local KaoGraphic = require(ReplicatedStorage.Shared.KaoGraphic)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Ui = require(script.Parent.Parent.Ui)
local MakiKit = require(script.Parent.MakiKit)
local SectionKit = require(script.Parent.SectionKit)

local MakiNinzu = {}

local IRO = MakiKit.IRO
-- 数字の大きさの、出撃の字に対する割合
local SUJI = 0.9
-- 人の印の大きさの上限の、下の帯の席に対する割合
local SEKI = 1.3
-- 札と札の間、面の端の余白（大きい画面と小さい画面）
local AIDA = { 14, 8 }
local YOHAKU = { 26, 10 }

type Seki = { frame: Frame, stroke: UIStroke, kao: ImageLabel, hito: { Frame } }
type Fuda = {
	button: TextButton,
	stroke: UIStroke,
	suji: TextLabel,
	sekis: { Seki },
}

-- 人の形の印（丸い頭と、下を切った肩）
local function buildHito(): { Frame }
	local function maru(name: string, y: number, haba: number, takasa: number): Frame
		return MakiKit.nuri({
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, y),
			Size = UDim2.fromScale(haba, takasa),
		}, { Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	end
	return { maru("Atama", 0.06, 0.42, 0.42), maru("Karada", 0.54, 0.84, 0.9) }
end

local function buildFuda(ninzu: number, onPress: () -> ()): Fuda
	local button, stroke = MakiKit.botan({
		Name = `Ninzu{ninzu}`,
		Text = "",
		BackgroundTransparency = 0,
	})
	local suji = MakiKit.mincho({
		Name = "Suji",
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = tostring(ninzu),
		Parent = button,
	})
	local sekis: { Seki } = {}
	for index = 1, ninzu do
		local kao: ImageLabel = Ui.create("ImageLabel", {
			Name = "Kao",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
		})
		local sekiStroke = MakiKit.fuchi(2, IRO.Moji)
		local hito = buildHito()
		local frame = MakiKit.nuri(
			{ Name = `Seki{index}`, ClipsDescendants = true, Parent = button },
			{ kao, sekiStroke, hito[1], hito[2] }
		)
		table.insert(sekis, { frame = frame, stroke = sekiStroke, kao = kao, hito = hito })
	end
	button.Activated:Connect(onPress)
	return { button = button, stroke = stroke, suji = suji, sekis = sekis }
end

function MakiNinzu.build(
	context: SectionKit.Context,
	naka: Frame
): { egaku: (v: MakiKit.Egaku) -> (), saisho: () -> GuiObject? }
	local jimon = MakiKit.asanoha(0.9)
	jimon.image.Parent = naka
	local row = MakiKit.nuri({
		Name = "Fudas",
		ZIndex = 2,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Parent = naka,
	})
	-- 畳んだ面の数字
	local hosoi = MakiKit.mincho({
		Name = "HosoiSuji",
		ZIndex = 2,
		AnchorPoint = Vector2.new(0, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = naka,
	})
	local fudas: { Fuda } = {}
	for ninzu = 1, Config.Party.MaxMembers do
		local fuda = buildFuda(ninzu, function()
			SoundPlayer.playUi("Confirm")
			context.send("SetKumiJogen", ninzu)
		end)
		fuda.button.Parent = row
		table.insert(fudas, fuda)
	end

	local erabi = 1
	local function egaku(v: MakiKit.Egaku)
		local s = v.s
		local members = v.state.members
		erabi = v.state.jogen or 1
		local hiraku = v.mitame == "Hiraku"
		jimon.haba(s.a * 2)
		row.Visible = hiraku
		hosoi.Visible = v.mitame == "Tatamu" or v.mitame == "Narabu"
		hosoi.Text = tostring(erabi)
		hosoi.TextSize = s.slN
		hosoi.Position = UDim2.new(0, 0, 1, if s.pc then -10 else -4)
		hosoi.Size = UDim2.fromOffset(s.c, s.slN * 1.1)
		if not hiraku then
			return
		end

		local aida = if s.pc then AIDA[1] else AIDA[2]
		local yohaku = if s.pc then YOHAKU[1] else YOHAKU[2]
		-- 札は、題の札の右から面の右の端まで
		local hidari = s.tagX * 2 + s.tagW
		local haba = (v.width - hidari - yohaku - aida * (#fudas - 1)) / #fudas
		local takasa = s.h - yohaku * 2
		local suji = math.floor(s.big * SUJI)
		-- 人は 2 列。下の端をそろえ、3 人目からは上の段に立つ
		local sekiAida = if s.pc then 14 else 8
		local shita = if s.pc then 34 else 14
		local seki = math.min(s.seat * SEKI, (haba - sekiAida * 3) / 2)
		local sekiUe = takasa - shita - seki * 2 - sekiAida
		for ninzu, fuda in fudas do
			local mine = ninzu == erabi
			local oseru = ninzu >= #members
			MakiKit.oku(fuda.button, hidari + (ninzu - 1) * (haba + aida), yohaku, haba, takasa)
			fuda.button.BackgroundColor3 = if mine then IRO.Erabi else IRO.Fuda
			fuda.button.Active = oseru
			fuda.button.Selectable = oseru
			fuda.button.AutoButtonColor = oseru
			fuda.stroke.Thickness = if mine then (if s.pc then 4 else 3) else (if s.pc then 2 else 1)
			fuda.stroke.Color = if mine then IRO.Kin elseif oseru then IRO.FudaWaku else IRO.TomariMoji
			fuda.suji.TextSize = suji
			fuda.suji.TextColor3 = if mine then Color3.new(1, 1, 1) elseif oseru then IRO.Usu else IRO.TomariMoji
			MakiKit.oku(fuda.suji, 0, 0, haba, sekiUe)
			for index, item in fuda.sekis do
				local member = members[index]
				local kazu = #fuda.sekis
				local ue = math.max(kazu - 2, 0)
				local kono = if index <= ue then ue else kazu - ue
				local ban = if index <= ue then index else index - ue
				local x = (haba - kono * seki - (kono - 1) * sekiAida) / 2 + (ban - 1) * (seki + sekiAida)
				local y = sekiUe + (if index <= ue then 0 else seki + sekiAida)
				MakiKit.oku(item.frame, x, y, seki, seki)
				local chara = if member then member.character else nil
				item.frame.BackgroundTransparency = if chara then (if oseru then 0 else 0.7) else 1
				if chara then
					item.frame.BackgroundColor3 = Color3.fromHex(KaoGraphic.jiOf(chara))
				end
				item.stroke.Enabled = chara ~= nil
				item.stroke.Color = if oseru then IRO.Kami else IRO.TomariMoji
				item.kao.Image = if chara then KaoGraphic.imageOf(chara, "Tsujo") or "" else ""
				item.kao.ImageTransparency = if oseru then 0 else 0.7
				for _, katachi in item.hito do
					katachi.Visible = chara == nil
					katachi.BackgroundColor3 = if not oseru
						then IRO.Tomari:Lerp(IRO.TomariMoji, 0.5)
						elseif member then IRO.Kami
						elseif mine then IRO.Waku
						else IRO.TomariMoji
				end
			end
			fuda.button:SetAttribute("Sentaku", mine)
		end
	end

	return {
		egaku = egaku,
		saisho = function(): GuiObject?
			local fuda = fudas[erabi]
			return if fuda then fuda.button else nil
		end,
	}
end

return MakiNinzu
