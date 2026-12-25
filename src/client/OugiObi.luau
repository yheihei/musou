--!strict
-- 自分の奥義の発動のカットインの帯（#634 の PM判断 2026-12-25。本人「より爽快により派手に」）。画面の上寄りを、人物の地の色を
-- 差した墨の帯が左から横切り、立ち絵が左から滑り込み、奥義の名前を明朝の極太で叩き付ける。いつ・どの版で出すかは
-- OugiMisebaController（出した本人の画面だけ）、時刻ごとの見え方は ReplicatedStorage.Shared.OugiMiseba、値は Config.luau の
-- OugiMiseba 節。
--
-- - 置き場所と箱の大きさは秘計の帯と同じ（SumiobiHyoji.okibaOf。体力の枠・戦況・秘計の枚・操作ボタン・会話の枠を避ける）。
--   ミニマップに掛かる狭い窓では、その左で終わらせる（OugiMiseba.nagasaOf）
-- - 秘計の帯とは別の部品にする（秘計の帯の見た目とテンポを変えない）。同時には出さない（順番は DaiEnshutsuKanri）
-- - 短い版は名前だけで、墨の帯と立ち絵を出さない。演出の軽減の間は、名前を動かさずに薄く出し入れする
-- - 立ち絵は登録済みの絵をそのまま使い、人物ごとの目の高さをそろえる（KaoGraphic.meOf）。先に読むのは OugiMisebaController
-- - 出している間に会話の枠が掛かった・タッチの配置が変わったら置き直し、置けなければ打ち切る（DaiEnshutsuKanri.uchikiru）
-- - 入力を受け取らない（Active は false）。出している間だけ Heartbeat で見え方を進め、終わったら外す
-- - 確かめるための値を ScreenGui（OugiObi）の Attribute に書く。Kaisu は出した回数、SaigoMoji・SaigoByo・SaigoObi は最後に出した
--   名前・消えきるまでの秒・帯の範囲（画面のピクセル）、Mieru は今出しているか、UchikiriKaisu は途中で薄く消した回数。ほかは
--   OugiMisebaController が shirusu で書く

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local KaoGraphic = require(ReplicatedStorage.Shared.KaoGraphic)
local OugiMiseba = require(ReplicatedStorage.Shared.OugiMiseba)
local Sumiobi = require(ReplicatedStorage.Shared.Sumiobi)
local TouchLayout = require(ReplicatedStorage.Shared.TouchLayout)
local DaiEnshutsuKanri = require(script.Parent.DaiEnshutsuKanri)
local HudIsho = require(script.Parent.HudIsho)
local MakiKit = require(script.Parent.Selection.MakiKit)
local SumiobiHyoji = require(script.Parent.SumiobiHyoji)
local Ui = require(script.Parent.Ui)

local OugiObi = {}

local player = Players.LocalPlayer
local P = Config.OugiMiseba
-- 箱と帯の大きさは秘計の帯と同じ
local H = Config.Sumiobi.Hikei

-- 墨（秘計の帯と同じ #0d0a07）と、墨の帯の透明度
local SUMI = Color3.fromRGB(13, 10, 7)
local OBI_TRANSPARENCY = 0.12
-- 帯の上下の金の線の太さ。画面で 1px を下回らない太さにする
local SEN_THICKNESS = 2
-- 名前の縁取りの太さと、影を下へずらす距離
local RINKAKU = 2.5
local KAGE_Y = 4

-- 濃さを変える部品と、一番濃い時の透明度
type Fade = { object: Instance, prop: string, base: number }

type Gui = {
	root: Frame,
	scale: UIScale,
	-- 消え際に右へ動かす入れ物
	ugoki: Frame,
	-- 墨の帯（左から見せる切り抜き・地・地の色・上の線）と、立ち絵の前に描く下の線
	obi: Frame,
	ji: Frame,
	jiIro: UIGradient,
	ueSen: Frame,
	shitaKiri: Frame,
	shitaSen: Frame,
	-- 立ち絵（箱の下端で切る入れ物と絵）
	tachieWaku: Frame,
	tachie: ImageLabel,
	-- 名前（倍率を掛ける入れ物・字・影と、字の白から金への色）
	meiWaku: Frame,
	meiBai: UIScale,
	mei: TextLabel,
	meiKage: TextLabel,
	meiIro: UIGradient,
	obiFades: { Fade },
	tachieFades: { Fade },
	meiFades: { Fade },
}

-- 出している 1 回
type Play = {
	han: OugiMiseba.Han,
	characterId: string,
	mei: string,
	keigen: boolean,
	hajime: number,
	okiba: Sumiobi.Okiba,
	nagasa: number,
	-- 打ち切った時刻
	kirisuteAt: number?,
	-- 立ち絵の大きさ（置き場所で決まる）
	tachie: OugiMiseba.Tachie,
}

local gui: Gui? = nil
local screen: ScreenGui? = nil
local play: Play? = nil
local connection: RBXScriptConnection? = nil
local kaisu, uchikiriKaisu = 0, 0

local function remember(list: { Fade }, object: Instance, prop: string)
	table.insert(list, { object = object, prop = prop, base = (object :: any)[prop] })
end

-- 部品の濃さを koi（0〜1）にする
local function applyKoi(list: { Fade }, koi: number)
	for _, fade in list do
		(fade.object :: any)[fade.prop] = 1 - (1 - fade.base) * koi
	end
end

-- 右の端へ薄れる色の並び（秘計の帯と同じ割合）
local function usure(name: string): UIGradient
	return Ui.create("UIGradient", {
		Name = name,
		Transparency = HudIsho.sequence({ { 0, 0 }, { H.ObiKoi, 0 }, { 1, 1 } }),
	})
end

local function ireru(name: string, props: { [string]: any }, children: { Instance }?): Frame
	local kihon: { [string]: any } = { Name = name, BackgroundTransparency = 1, BorderSizePixel = 0, Active = false }
	for key, value in props do
		kihon[key] = value
	end
	return Ui.create("Frame", kihon, children)
end

local function kinSen(name: string): Frame
	return ireru(name, { BackgroundTransparency = 0, BackgroundColor3 = HudIsho.Color.Kin }, { usure("Usure") })
end

local function build(): Gui
	local jiIro = usure("Iro")
	local ji = ireru("Ji", {
		BackgroundTransparency = OBI_TRANSPARENCY,
		BackgroundColor3 = Color3.new(1, 1, 1),
	}, { jiIro })
	local ueSen = kinSen("UeSen")
	ueSen.ZIndex = 2
	local obi = ireru("Obi", {
		ClipsDescendants = true,
		Position = UDim2.fromOffset(0, H.ObiUe),
	}, { ji, ueSen })

	local tachie = Ui.create("ImageLabel", {
		Name = "Tachie",
		BackgroundTransparency = 1,
		Active = false,
	}) :: ImageLabel
	local tachieWaku = ireru("Tachie", {
		ClipsDescendants = true,
		ZIndex = 2,
	}, { tachie })

	-- 下の線は立ち絵より前に描き、立ち絵の切り口を帯の縁に見せる
	local shitaSen = kinSen("ShitaSen")
	local shitaKiri = ireru("ShitaSen", { ClipsDescendants = true, ZIndex = 3 }, { shitaSen })

	local mei = MakiKit.mincho({ Name = "Mei", ZIndex = 2, Active = false })
	local rinkaku = HudIsho.kinMoji(mei, RINKAKU, HudIsho.Color.Kin)
	local meiKage = MakiKit.mincho({ Name = "MeiKage", TextColor3 = SUMI, Active = false })
	local meiBai = Ui.create("UIScale", { Name = "Bai" }) :: UIScale
	local meiWaku = ireru("Mei", {
		AnchorPoint = Vector2.new(0, 0.5),
		ZIndex = 4,
	}, { meiKage, mei, meiBai })

	local ugoki = ireru("Ugoki", { Size = UDim2.fromScale(1, 1) }, { obi, tachieWaku, shitaKiri, meiWaku })
	local scale = Ui.create("UIScale", { Name = "Scale" }) :: UIScale
	local root = ireru("Ougi", { ClipsDescendants = true, Visible = false }, { ugoki, scale })

	local obiFades: { Fade }, tachieFades: { Fade }, meiFades: { Fade } = {}, {}, {}
	for _, part in { ji, ueSen, shitaSen } do
		remember(obiFades, part, "BackgroundTransparency")
	end
	remember(tachieFades, tachie, "ImageTransparency")
	remember(meiFades, mei, "TextTransparency")
	remember(meiFades, meiKage, "TextTransparency")
	remember(meiFades, rinkaku, "Transparency")

	return {
		root = root,
		scale = scale,
		ugoki = ugoki,
		obi = obi,
		ji = ji,
		jiIro = jiIro,
		ueSen = ueSen,
		shitaKiri = shitaKiri,
		shitaSen = shitaSen,
		tachieWaku = tachieWaku,
		tachie = tachie,
		meiWaku = meiWaku,
		meiBai = meiBai,
		mei = mei,
		meiKage = meiKage,
		meiIro = mei:FindFirstChild("Kin") :: UIGradient,
		obiFades = obiFades,
		tachieFades = tachieFades,
		meiFades = meiFades,
	}
end

-- 今の画面のミニマップの範囲（画面のピクセル）と、間にあける幅と、上の真ん中の戦況の左端（操作ボタンを出している配置では nil）
local function minimapOf(): (Sumiobi.Rect?, number, number?)
	local layout = Ui.touchLayout()
	local placement = layout.placement
	if layout.active and placement then
		local s = placement.scale
		local r = TouchLayout.screensOf(placement.width, placement.height, nil, s).Minimap
		return { x = r.x * s, y = r.y * s, width = r.width * s, height = r.height * s },
			Config.TouchControls.Gap * s,
			nil
	end
	local size = Ui.realSafeAreaSize()
	local maisu = #Hikei.decodeList(player:GetAttribute(Hikei.MOCHIKOMI_ATTRIBUTE))
	local screens = TouchLayout.pcScreensOf(size.X, size.Y, maisu)
	return screens.Minimap, Config.SmallScreen.Gap, screens.BattleStatus.x
end

-- 部品を、置き場所 okiba の長さ nagasa の箱に並べる
local function narabu(g: Gui, okiba: Sumiobi.Okiba, nagasa: number, tachie: OugiMiseba.Tachie)
	local sen = math.max(SEN_THICKNESS, 1 / okiba.scale)
	-- 箱は、立ち絵が帯の上へはみ出す分だけ上へ伸ばす
	g.root.Position = UDim2.fromOffset(okiba.x, okiba.y - tachie.Ue * okiba.scale)
	g.root.Size = UDim2.fromOffset(nagasa, H.Takasa + tachie.Ue)
	g.tachieWaku.Size = UDim2.fromOffset(tachie.Okisa, H.Takasa + tachie.Ue)
	g.tachie.Size = UDim2.fromOffset(tachie.Okisa, tachie.Okisa)
	g.scale.Scale = okiba.scale
	g.ji.Size = UDim2.fromOffset(nagasa, H.ObiTakasa)
	g.ueSen.Size = UDim2.fromOffset(nagasa, sen)
	g.shitaKiri.Position = UDim2.fromOffset(0, H.ObiUe + H.ObiTakasa - sen)
	g.shitaSen.Size = UDim2.fromOffset(nagasa, sen)
	-- 名前。長い名前は幅に収まる大きさへ縮める（影も同じ大きさになる）
	local haba = math.max(nagasa * P.Mei.Migi - tachie.MeiX, 1) / P.Mei.Kihon
	g.meiWaku.Position = UDim2.fromOffset(tachie.MeiX, P.Mei.Y)
	for _, label in { g.mei, g.meiKage } do
		MakiKit.osameru(label, haba, P.Mei.Size)
	end
	g.meiWaku.Size = UDim2.fromOffset(haba, g.mei.TextSize)
	g.mei.Size = UDim2.fromScale(1, 1)
	g.meiKage.Size = UDim2.fromScale(1, 1)
	g.meiKage.Position = UDim2.fromOffset(0, KAGE_Y)
end

-- 人物の絵・地の色・奥義の名前を入れておく
local function ireteOku(g: Gui, characterId: string, mei: string, tachie: OugiMiseba.Tachie)
	local id = KaoGraphic.tachieOf(characterId)
	g.tachie.Image = if id then `rbxassetid://{id}` else ""
	g.tachie.Position = UDim2.fromOffset(0, tachie.Ue + tachie.MeY - KaoGraphic.meOf(characterId) * tachie.Okisa)
	local iro = SUMI:Lerp(Color3.fromHex(KaoGraphic.jiOf(characterId)), P.Obi.Ji)
	g.jiIro.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, iro),
		ColorSequenceKeypoint.new(P.Obi.JiNagasa, SUMI),
		ColorSequenceKeypoint.new(1, SUMI),
	})
	g.mei.Text = mei
	g.meiKage.Text = mei
end

local function shirusu(name: string, value: any)
	local s = screen
	if s then
		s:SetAttribute(name, value)
	end
end

-- 確かめるための値を書く（OugiMisebaController も使う）
OugiObi.shirusu = shirusu

-- 出している帯をすぐ隠す（奥義が途中で止まった・戦闘の外に出た）。出していなければ何もしない
function OugiObi.kesu()
	local g = gui
	if not g or not play then
		return
	end
	play = nil
	g.root.Visible = false
	shirusu("Mieru", false)
	if connection then
		connection:Disconnect()
		connection = nil
	end
end

-- 出している帯の見え方を、今の時刻に合わせる。消えきったら隠す
local function step()
	local g, p = gui, play
	if not g or not p then
		return
	end
	local now = os.clock()
	local jotai = OugiMiseba.jotaiOf(p.han, now - p.hajime, p.keigen)
	local koi = jotai.koi
	if p.kirisuteAt then
		koi *= Sumiobi.uchikiriOf(now - p.kirisuteAt)
	end
	if not jotai.mieru or koi <= 0 then
		OugiObi.kesu()
		return
	end
	-- 操作ボタンを出している配置では、消え際に右へ動かさない（帯の右のボタンに掛けない。秘計の帯と同じ）
	local haichi = Ui.touchLayout()
	local yoko = if haichi.active and haichi.placement then 0 else jotai.zureX
	g.ugoki.Position = UDim2.fromOffset(yoko, p.tachie.Ue)
	local haba = p.nagasa * jotai.obi
	g.obi.Size = UDim2.fromOffset(haba, H.ObiTakasa)
	g.shitaKiri.Size = UDim2.fromOffset(haba, g.shitaSen.Size.Y.Offset)
	applyKoi(g.obiFades, koi)
	g.tachieWaku.Position = UDim2.fromOffset(p.tachie.X + jotai.tachieX, -p.tachie.Ue)
	applyKoi(g.tachieFades, jotai.tachie * koi)
	g.meiBai.Scale = jotai.meiBai * P.Mei.Kihon
	-- 白から金への色を下へずらしておき、着いてから戻す（白く光って着き、下から金へ冷める）。色は縦に並ぶので横の分は見え方を
	-- 変えないが、ずらす向きが回した後の向きで数えられても同じになるよう、両方に入れる
	g.meiIro.Offset = Vector2.new(jotai.hikari, jotai.hikari)
	applyKoi(g.meiFades, jotai.mei * koi)
	g.root.Visible = true
end

-- 今の画面での置き場所と帯の長さと立ち絵の大きさ。置けなければ nil
local function okibaOf(): (Sumiobi.Okiba?, number, OugiMiseba.Tachie)
	local okiba = SumiobiHyoji.okibaOf("Hikei")
	if not okiba then
		return nil, 0, P.Tachie.Chiisai
	end
	local minimap, aida, jokyoX = minimapOf()
	return okiba, OugiMiseba.nagasaOf(okiba, minimap, aida), OugiMiseba.tachieOf(okiba, jokyoX)
end

local function oku(g: Gui, p: Play)
	narabu(g, p.okiba, p.nagasa, p.tachie)
	local s = p.okiba.scale
	local ue = p.okiba.y + H.ObiUe * s
	shirusu("SaigoObi", Rect.new(p.okiba.x, ue, p.okiba.x + p.nagasa * s, ue + H.ObiTakasa * s))
end

-- 出している帯を、今の画面の置き場所へ置き直す（見え方の時刻は進めたまま）。置けなければ打ち切る
local function okinaosu()
	local g, p = gui, play
	if not g or not p or p.kirisuteAt then
		return
	end
	local okiba, nagasa, tachie = okibaOf()
	if not okiba then
		DaiEnshutsuKanri.uchikiru("Ougi")
		return
	end
	p.okiba = okiba
	p.nagasa = nagasa
	if tachie ~= p.tachie then
		p.tachie = tachie
		ireteOku(g, p.characterId, p.mei, tachie)
	end
	oku(g, p)
	step()
end

-- 人物 characterId の絵と、奥義の名前 mei を先に入れておく（初めて出す帯で絵が欠けず、名前の大きさが途中で変わらないように）。
-- 出している間は替えない
function OugiObi.junbi(characterId: string, mei: string)
	local g = gui
	if not g or play then
		return
	end
	local _, _, tachie = okibaOf()
	ireteOku(g, characterId, mei, tachie)
	MakiKit.osameru(g.mei, (H.Haba * P.Mei.Migi - tachie.MeiX) / P.Mei.Kihon, P.Mei.Size)
end

-- 帯を出し始める。han は版、mei は奥義の名前、keigen は演出の軽減の間か。置けない画面では出さずに false を返す
function OugiObi.dasu(han: OugiMiseba.Han, characterId: string, mei: string, keigen: boolean): boolean
	local g = gui
	if not g then
		return false
	end
	local okiba, nagasa, tachie = okibaOf()
	if not okiba then
		return false
	end
	ireteOku(g, characterId, mei, tachie)
	local p: Play = {
		han = han,
		characterId = characterId,
		mei = mei,
		keigen = keigen,
		hajime = os.clock(),
		okiba = okiba,
		nagasa = nagasa,
		tachie = tachie,
		kirisuteAt = nil,
	}
	play = p
	oku(g, p)
	local _, total = OugiMiseba.jikanOf(han)
	shirusu("SaigoMoji", mei)
	shirusu("SaigoByo", total)
	shirusu("Mieru", true)
	kaisu += 1
	shirusu("Kaisu", kaisu)
	if not connection then
		connection = RunService.Heartbeat:Connect(step)
	end
	step()
	return true
end

-- 出している帯を、今の見え方から短く薄くして消す（上の大演出か危機。DaiEnshutsuKanri.onUchikiri）
function OugiObi.uchikiri()
	local p = play
	if not p or p.kirisuteAt then
		return
	end
	p.kirisuteAt = os.clock()
	uchikiriKaisu += 1
	shirusu("UchikiriKaisu", uchikiriKaisu)
end

function OugiObi.start()
	if screen then
		return
	end
	local created = build()
	gui = created
	screen = Ui.screenGui("OugiObi", Ui.Layer.Sumiobi, { created.root })
	shirusu("Kaisu", 0)
	shirusu("UchikiriKaisu", 0)
	shirusu("Mieru", false)
	Ui.onTouchLayoutChanged(okinaosu)
	-- 後から出た・伸びた会話の枠が掛かる時だけ置き直す
	Ui.onKaiwaWakuChanged(function()
		local p = play
		if p and Sumiobi.kaiwaKakaruOf("Hikei", p.okiba, Ui.kaiwaWaku()) then
			okinaosu()
		end
	end)
end

return OugiObi
