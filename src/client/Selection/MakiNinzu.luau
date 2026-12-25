--!strict
-- 出撃前の画面（#647）の、「何人であそぶ？」（#604）。募集の組のリーダーが、組の人数の上限を選ぶ（Remotes.SetKumiJogen）。押したら、
-- 届いたところで次の画面へ進む。変えられるかはサーバーが判定する。
--
-- - 1 から最大の人数までの大きな札。札には数字と、その人数ぶんの人の印（いる人は明るく、空きは暗い）。選んである札は金の枠
-- - 今いる人数より少ない札は暗くする。押すと理由を出す
-- - 確認用に、札の Attribute の Sentaku（選んでいるか）で読める

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local RejectMessage = require(ReplicatedStorage.Shared.RejectMessage)
local SentakuMaki = require(ReplicatedStorage.Shared.SentakuMaki)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Ui = require(script.Parent.Parent.Ui)
local MakiKit = require(script.Parent.MakiKit)
local SectionKit = require(script.Parent.SectionKit)

local MakiNinzu = {}

local IRO = MakiKit.IRO

type Fuda = {
	button: TextButton,
	ugoki: MakiKit.Ugoki,
	waku: MakiKit.Uchiwaku,
	myaku: (on: boolean) -> (),
	suji: TextLabel,
	-- 人の印（丸い頭と、下を切った肩）
	hito: { Frame },
}

local function buildHito(name: string): Frame
	local function maru(namae: string, y: number, haba: number, takasa: number): Frame
		return MakiKit.nuri({
			Name = namae,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, y),
			Size = UDim2.fromScale(haba, takasa),
		}, { Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	end
	return MakiKit.nuri(
		{ Name = name, BackgroundTransparency = 1, ClipsDescendants = true },
		{ maru("Atama", 0.04, 0.44, 0.44), maru("Karada", 0.54, 0.88, 0.9) }
	)
end

function MakiNinzu.build(context: SectionKit.Context, naka: Frame): MakiKit.Bubun
	local fudas: { Fuda } = {}
	local ninzuIma = 1
	for ninzu = 1, Config.Party.MaxMembers do
		local button, stroke = MakiKit.botan({
			Name = `Ninzu{ninzu}`,
			Text = "",
			BackgroundTransparency = 0,
			SelectionImageObject = MakiKit.fokasu(),
			Parent = naka,
		})
		stroke.Enabled = false
		local waku = MakiKit.uchiwaku("Waku", 4)
		waku.frame.Parent = button
		local suji = MakiKit.mincho({
			Name = "Suji",
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = tostring(ninzu),
			Parent = button,
		})
		local hito: { Frame } = {}
		for index = 1, ninzu do
			hito[index] = buildHito(`Hito{index}`)
			hito[index].Parent = button
		end
		button.Activated:Connect(function()
			if ninzu < ninzuIma then
				SoundPlayer.playUi("Cancel")
				context.notify(RejectMessage.of("NinzuChoka"), button)
				return
			end
			SoundPlayer.playUi("Confirm")
			context.send("SetKumiJogen", ninzu)
		end)
		table.insert(fudas, {
			button = button,
			ugoki = MakiKit.ugoki(button),
			waku = waku,
			myaku = MakiKit.myaku(waku),
			suji = suji,
			hito = hito,
		})
	end

	local erabi = 1
	return {
		egaku = function(v: MakiKit.Egaku)
			local s = v.s
			ninzuIma = #v.state.members
			erabi = v.state.jogen or 1
			for ninzu, r in SentakuMaki.yokoNarabi(s, #fudas) do
				local fuda = fudas[ninzu]
				local mine = ninzu == erabi
				local oseru = ninzu >= ninzuIma
				fuda.ugoki.oku(r)
				if v.iri then
					fuda.ugoki.iri(ninzu)
				end
				fuda.button.BackgroundColor3 = if oseru then IRO.Fuda else IRO.Tomari
				fuda.button.AutoButtonColor = false
				fuda.waku.set(
					if mine then (if s.pc then 6 else 4) else (if s.pc then 2 else 1),
					if mine then IRO.Kin elseif oseru then IRO.Moji else IRO.TomariMoji
				)
				fuda.myaku(mine)
				fuda.suji.TextSize = math.min(math.floor(r.height * 0.46), 136)
				fuda.suji.TextColor3 = if oseru then Color3.new(1, 1, 1) else IRO.TomariMoji
				MakiKit.oku(fuda.suji, 0, r.height * 0.08, r.width, r.height * 0.4)
				-- 人は 2 人ずつの段。3 人目からは下の段に立つ
				local z = math.min(r.width * 0.3, r.height * 0.24)
				for index, hito in fuda.hito do
					local shita = ninzu > 2 and index > 2
					local kono = if ninzu <= 2 then ninzu elseif shita then ninzu - 2 else 2
					local ban = if shita then index - 3 else index - 1
					local x = r.width / 2 - kono * z * 0.56 + ban * z * 1.12 + z * 0.06
					local y = r.height * (if ninzu > 2 then 0.5 else 0.58) + (if shita then z * 1.15 else 0)
					MakiKit.oku(hito, x, y, z, z)
					local color = if not oseru then IRO.TomariMoji elseif index <= ninzuIma then IRO.Kami else IRO.Waku
					for _, katachi in hito:GetChildren() do
						(katachi :: Frame).BackgroundColor3 = color
					end
				end
				fuda.button:SetAttribute("Sentaku", mine)
			end
		end,
		saisho = function(): GuiObject?
			local fuda = fudas[math.max(erabi, ninzuIma)]
			return if fuda then fuda.button else nil
		end,
	}
end

return MakiNinzu
