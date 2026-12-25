--!strict
-- 敵将の討ち取りのカットインと、敵の首領の最後の一撃の表示（#635 の PM判断 2026-12-25）。墨の帯が左から走り、倒した敵将の公式の
-- 顔が斜めの一閃で上下に割れ、「討ち取り」を叩き付ける。出すかの判定・まとめ・置き場所・時刻ごとの見え方は
-- ReplicatedStorage.Shared.UchitoriMiseba、値は Config.luau の UchitoriEnshutsu 節にある。入力も戦闘も止めない。
--
-- - 討ち取り（自分が倒した敵将の最終撃破。倒した本人の画面だけ）は、HikeiNoticeController が撃破の札を出す前に uchitori を呼ぶ。
--   true ならカットインを出したので、呼ぶ側は札を出さず、SerifuController は「敵将、討ち取った」の台詞を出さない（serifuOsaeru）。
--   出せない時（戦闘のフェーズの外・置く所の無い画面）は false を返し、今までどおり札と台詞にする。札を送らない最終撃破（軍団の
--   帳簿に無い上忍）は、撃破の合図（Remotes.NotifyGundan の 4 つ目の値）を受けてここで出す
-- - 最後の一撃（敵の首領の撃破の勝ち。全員の画面）は、KetchakuController が決着の演出を受けた時に shuryo を呼ぶ。一回り大きい
-- - 続けての撃破は 1 枚にまとめる。出している間なら帯を残して中身を替え、画面の動きは重ねない
-- - 画角・鮮やかさ・一瞬の光・揺れ・手元の振動・曲の下げは、ふつうの出し方だけ（危機の間の短い版と、演出の軽減では出さない）
-- - 一閃と叩き付けの音（UchitoriIssen。#638）は、どの出し方でも 1 枚に 1 回。早める短い版では、早めた一閃に合う所から鳴らす
-- - 大演出の順番（DaiEnshutsuKanri）の一番上で、出し始めたら、出している下の大演出を打ち切る。危機で打ち切られたら、名を読ませる
--   秒（MijikaiTime）だけ見せてから薄く消す。首領の最後の一撃は、決着の後なので危機を見ない
-- - 撃破の歓声は、カットインが初めて見えたコマで HokokuOtoKanri.hyoji に鳴らさせる（見える前に消す時は、消す時に）。札を送らない
--   撃破と首領は、合図が届いた時に HokokuOtoKanri が鳴らしているので、KankiAida 秒の内なら重ねない
-- - 画像の素材は足さず、Frame・UIGradient・UIStroke と傾けた線と、登録済みの公式の顔で描く（墨帯の SumiobiHyoji と同じ作り方）。
--   傾けた枠には切り抜き（ClipsDescendants）が効かないので、割れた顔は、顔の画像を上下に切って出す 2 枚（ImageRect）にする
-- - 確認用に、ScreenGui（PlayerGui.UchitoriEnshutsu）の Attribute に、出した回数 Kaisu（最後に書く）、最後の 1 枚の SaigoShurui
--   （Uchitori・Shuryo）・SaigoKata（Futsu・Mijikai・Keigen）・SaigoName・SaigoKao（顔を出したか）・SaigoObi（帯の範囲。画面の
--   ピクセル）・SaigoMojiSize（「討ち取り」の字の大きさ。画面のピクセル）・SaigoMietaByo（出していた秒）と、まとめた回数
--   MatomeKaisu・途中で打ち切った回数 UchikiriKaisu・今出しているか Mieru を書く

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")

local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local GundanNotice = require(ReplicatedStorage.Shared.GundanNotice)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local HokokuOto = require(ReplicatedStorage.Shared.HokokuOto)
local KaoGraphic = require(ReplicatedStorage.Shared.KaoGraphic)
local Moji = require(ReplicatedStorage.Shared.Moji)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local SmallScreen = require(ReplicatedStorage.Shared.SmallScreen)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Sumiobi = require(ReplicatedStorage.Shared.Sumiobi)
local TouchLayout = require(ReplicatedStorage.Shared.TouchLayout)
local UchitoriMiseba = require(ReplicatedStorage.Shared.UchitoriMiseba)
local BgmOnryo = require(script.Parent.BgmOnryo)
local DaiEnshutsuKanri = require(script.Parent.DaiEnshutsuKanri)
local Gakaku = require(script.Parent.Gakaku)
local GamenIro = require(script.Parent.GamenIro)
local GekihaHyoji = require(script.Parent.GekihaHyoji)
local GengoKanri = require(script.Parent.GengoKanri)
local HokokuOtoKanri = require(script.Parent.HokokuOtoKanri)
local HudIsho = require(script.Parent.HudIsho)
local KameraYureController = require(script.Parent.Controllers.KameraYureController)
local PartyClient = require(script.Parent.PartyClient)
local Shindo = require(script.Parent.Shindo)
local Ui = require(script.Parent.Ui)

local UchitoriEnshutsu = {}

local player = Players.LocalPlayer
local P = Config.UchitoriEnshutsu

local TEKI_GUN = "Tekigun"
-- 倒した人のキャラクターが言う「敵将、討ち取った」の台詞の ID（UchitoriService）
local SERIFU_ID = "Uchitori"
-- 画角・曲の下げと、画面の色・一瞬の光に付ける名前（色と光は別の動きなので分ける）
local NAME = "Uchitori"
local NAME_IRO = "UchitoriIro"
local NAME_HIKARI = "UchitoriHikari"
-- 一閃と叩き付けの音（Sounds.luau）
local OTO = "UchitoriIssen"

-- 色。墨と朱は墨帯の見本（#0d0a07・#c8321e）、光は少し黄みの白
local SUMI = Color3.fromRGB(13, 10, 7)
local SHU = Color3.fromRGB(200, 50, 30)
local HIKARI = Color3.fromRGB(255, 248, 225)
-- 帯の地と、左から薄れる朱のにじみの透明度（にじみは NIJIMI_KOI の割合から薄れる）。上の縁の金の線と、下の縁の朱の線の太さ
local CHI_TRANSPARENCY = 0.12
local NIJIMI_TRANSPARENCY = 0.62
local NIJIMI_KOI = 0.1
local KIN_FUTOSA = 2
local SHU_FUTOSA = 5
-- 顔の札の墨の縁、文字の縁取りと、下へずらす影
local FUDA_FUCHI = 3
local MIDASHI_FUCHI = 3
local NA_FUCHI = 2
local KAGE_Y = 4
local KAGE_TRANSPARENCY = 0.25
-- 一閃の頭が端まで届く進みと、尾が走り始める進み（0〜1）。外側のにじむ光の太さの倍率と透明度
local ISSEN_ATAMA = 0.55
local ISSEN_O = 0.3
local ISSEN_NIJIMI = 3
local ISSEN_NIJIMI_TRANSPARENCY = 0.65
-- 「討ち取り」の書体（出撃前の巻物・宙に書く字と同じ明朝の極太）と、幅を測る字の大きさ
local MINCHO = Font.new(Config.Kata.Moji.Shotai, Enum.FontWeight.Heavy, Enum.FontStyle.Normal)
local HAKARU = 50
-- 顔の画像を上下に切る行と、下を切る行（画像のピクセル）、画像の 1 ピクセルの大きさ（見本のピクセル）、割れ目の高さ（箱の中）
local WARE_ZU = math.round(KaoGraphic.SIZE * P.KaoWare)
local SHITA_ZU = math.round(KaoGraphic.SIZE * (1 - P.KaoKiri / P.KaoSize))
local ZU_PX = P.KaoSize / KaoGraphic.SIZE
local WARE_Y = WARE_ZU * ZU_PX
-- キーボードとゲームパッドの、スキップのボタンが占める範囲（画面の右上の角からの幅と高さ。SkipController）
local SKIP_HABA = 276
local SKIP_TAKASA = 60

type Fade = { object: Instance, prop: string, base: number }

type Gui = {
	root: Frame,
	scale: UIScale,
	-- 帯（左から見える窓と、中の部品。長さは置き場所で決まる）
	obiClip: Frame,
	chi: Frame,
	nijimi: Frame,
	kinSen: Frame,
	shuSen: Frame,
	-- 顔の札（割れる前の 1 枚と、割れた上下）
	kao: Frame,
	zen: ImageLabel,
	ue: ImageLabel,
	shita: ImageLabel,
	issen: Frame,
	issenNijimi: Frame,
	na: TextLabel,
	naKage: TextLabel,
	midashi: Frame,
	midashiScale: UIScale,
	midashiMoji: TextLabel,
	midashiKage: TextLabel,
	obiFades: { Fade },
	kaoFades: { Fade },
	naFades: { Fade },
	midashiFades: { Fade },
}

-- 出している 1 枚
type Play = {
	-- 敵の首領の最後の一撃か。その間、戦闘の HUD を隠しているか
	shuryo: boolean,
	hudNashi: boolean,
	kata: UchitoriMiseba.Kata,
	okiba: UchitoriMiseba.Okiba,
	-- 顔の画像（文字だけの形は nil）
	kao: string?,
	-- 見え方の時刻の始まり（まとめて流し直すと、後ろへずらす）と、出しておく秒
	startedAt: number,
	hold: number,
	-- まとめて流し直したか（帯は伸びきっている）
	nobita: boolean,
	-- 一閃の光と揺れを、まだ出していないか
	hikaru: boolean,
	-- 出し始めた時刻（確認用。まとめても変えない）
	dashitaAt: number,
	-- 一閃の真ん中（箱の中の位置）
	issenX: number,
	issenY: number,
}

local screen: ScreenGui? = nil
local gui: Gui? = nil
local ima: Play? = nil
local connection: RBXScriptConnection? = nil
-- 今の 1 枚か、最後の 1 枚の中身（続けての撃破をまとめる）
local matome: UchitoriMiseba.Matome? = nil
-- 自分の討ち取りのカットインを最後に出した時刻（同じ撃破の台詞を出さない）
local uchitoriAt: number? = nil
-- 撃破の歓声を、見えたコマで鳴らすのを待っているか
local kankiMachi = false
-- 「討ち取り」の文と、測った幅の字の大きさに対する比（測り終えるまでは見積もりを使う）
local midashiHi: { text: string, hi: number }? = nil
local kaisu = { dashita = 0, matome = 0, uchikiri = 0 }

-- 透明度を、濃さ koi（0〜1）に合わせる
local function applyKoi(list: { Fade }, koi: number)
	for _, fade in list do
		(fade.object :: any)[fade.prop] = 1 - (1 - fade.base) * koi
	end
end

local function remember(list: { Fade }, object: Instance, prop: string)
	table.insert(list, { object = object, prop = prop, base = (object :: any)[prop] })
end

-- 帯の中の部品。左から、usureru の所まで濃く出して右の端へ薄れさせる
local function obiBuhin(name: string, color: Color3, transparency: number, usureru: number, zIndex: number): Frame
	return Ui.create("Frame", {
		Name = name,
		BackgroundColor3 = color,
		BackgroundTransparency = transparency,
		BorderSizePixel = 0,
		ZIndex = zIndex,
		Active = false,
	}, {
		Ui.create("UIGradient", {
			Name = "Usure",
			Transparency = HudIsho.sequence({ { 0, 0 }, { usureru, 0 }, { 1, 1 } }),
		}),
	})
end

-- 顔の画像の、上から ue〜shita の行（画像のピクセル）だけを出す 1 枚と、その縁
local function kaoGiri(name: string, ue: number, shita: number, fades: { Fade }): ImageLabel
	local fuchi = Ui.create("UIStroke", {
		Color = SUMI,
		Thickness = FUDA_FUCHI,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
	local label = Ui.create("ImageLabel", {
		Name = name,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, ue * ZU_PX),
		Size = UDim2.fromOffset(P.KaoSize, (shita - ue) * ZU_PX),
		ImageRectOffset = Vector2.new(0, ue),
		ImageRectSize = Vector2.new(KaoGraphic.SIZE, shita - ue),
		ScaleType = Enum.ScaleType.Stretch,
		Active = false,
	}, { fuchi }) :: ImageLabel
	remember(fades, label, "ImageTransparency")
	remember(fades, fuchi, "Transparency")
	return label
end

-- 1 行の文字と、その影。font は書体の欄
local function moji(name: string, font: { [string]: any }, fades: { Fade }): (TextLabel, TextLabel)
	local function label(labelName: string, color: Color3, transparency: number, zIndex: number): TextLabel
		local props: { [string]: any } = {
			Name = labelName,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0, 0.5),
			Text = "",
			TextColor3 = color,
			TextTransparency = transparency,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			ZIndex = zIndex,
			Active = false,
		}
		for key, value in font do
			props[key] = value
		end
		return Ui.create("TextLabel", props)
	end
	local omote = label(name, HudIsho.Color.UsuKin, 0, 2)
	local kage = label(`{name}Kage`, SUMI, KAGE_TRANSPARENCY, 1)
	remember(fades, omote, "TextTransparency")
	remember(fades, kage, "TextTransparency")
	return omote, kage
end

local function issenSen(name: string, transparency: number, zIndex: number): Frame
	return Ui.create("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = HIKARI,
		BackgroundTransparency = transparency,
		BorderSizePixel = 0,
		Rotation = P.IssenKaku,
		Visible = false,
		ZIndex = zIndex,
		Active = false,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		-- 両端を薄れさせて、棒に見せない
		Ui.create("UIGradient", { Transparency = HudIsho.sequence({ { 0, 1 }, { 0.6, 0 }, { 1, 1 } }) }),
	})
end

local function build(): Gui
	local obiFades: { Fade } = {}
	local kaoFades: { Fade } = {}
	local naFades: { Fade } = {}
	local midashiFades: { Fade } = {}
	local chi = obiBuhin("Chi", SUMI, CHI_TRANSPARENCY, P.ObiKoi, 1)
	local nijimi = obiBuhin("Nijimi", SHU, NIJIMI_TRANSPARENCY, NIJIMI_KOI, 2)
	local kinSen = obiBuhin("KinSen", HudIsho.Color.Kin, 0.1, P.ObiKoi, 3)
	local shuSen = obiBuhin("ShuSen", SHU, 0, P.ObiKoi, 3)
	for _, buhin in { chi, nijimi, kinSen, shuSen } do
		remember(obiFades, buhin, "BackgroundTransparency")
	end
	local obiClip = Ui.create("Frame", {
		Name = "Obi",
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Position = UDim2.fromOffset(0, P.ObiUe),
		Size = UDim2.fromOffset(0, P.ObiTakasa),
		ZIndex = 1,
		Active = false,
	}, { chi, nijimi, kinSen, shuSen }) :: Frame

	local zen = kaoGiri("Zen", 0, SHITA_ZU, kaoFades)
	local ue = kaoGiri("Ue", 0, WARE_ZU, kaoFades)
	local shita = kaoGiri("Shita", WARE_ZU, SHITA_ZU, kaoFades)
	local kao = Ui.create("Frame", {
		Name = "Kao",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(P.KaoSize, P.Takasa),
		ZIndex = 2,
		Active = false,
	}, { zen, ue, shita }) :: Frame

	local na, naKage = moji("Na", { Font = Ui.Font.Heavy }, naFades)
	na.ZIndex, naKage.ZIndex = 4, 3
	remember(naFades, HudIsho.rinkaku(na, NA_FUCHI), "Transparency")

	local midashiMoji, midashiKage = moji("Moji", { FontFace = MINCHO }, midashiFades)
	remember(midashiFades, HudIsho.kinMoji(midashiMoji, MIDASHI_FUCHI), "Transparency")
	for _, label in { midashiMoji, midashiKage } do
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.Size = UDim2.fromScale(1, 1)
	end
	midashiMoji.Position = UDim2.fromScale(0, 0.5)
	midashiKage.Position = UDim2.new(0, 0, 0.5, KAGE_Y)
	local midashiScale = Ui.create("UIScale", { Name = "Scale" }) :: UIScale
	local midashi = Ui.create("Frame", {
		Name = "Midashi",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		ZIndex = 5,
		Active = false,
	}, { midashiScale, midashiKage, midashiMoji }) :: Frame

	local issen = issenSen("Issen", 0, 7)
	local issenNijimi = issenSen("IssenNijimi", ISSEN_NIJIMI_TRANSPARENCY, 6)

	local scale = Ui.create("UIScale", { Name = "Scale" }) :: UIScale
	local root = Ui.create("Frame", {
		Name = "Uchitori",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(P.Haba, P.Takasa),
		Visible = false,
		Active = false,
	}, { scale, obiClip, kao, naKage, na, midashi, issenNijimi, issen }) :: Frame
	return {
		root = root,
		scale = scale,
		obiClip = obiClip,
		chi = chi,
		nijimi = nijimi,
		kinSen = kinSen,
		shuSen = shuSen,
		kao = kao,
		zen = zen,
		ue = ue,
		shita = shita,
		issen = issen,
		issenNijimi = issenNijimi,
		na = na,
		naKage = naKage,
		midashi = midashi,
		midashiScale = midashiScale,
		midashiMoji = midashiMoji,
		midashiKage = midashiKage,
		obiFades = obiFades,
		kaoFades = kaoFades,
		naFades = naFades,
		midashiFades = midashiFades,
	}
end

-- 「討ち取り」の幅を測っておく（測り終えるまで待つので、クラウドの書体もここで読み込まれる）
local function hakaru()
	local text = Moji.get("UchitoriEnshutsu.Midashi")
	task.spawn(function()
		local params = Instance.new("GetTextBoundsParams")
		params.Text = text
		params.Font = MINCHO
		params.Size = HAKARU
		params.Width = 1e5
		local ok, size = pcall(function()
			return TextService:GetTextBoundsAsync(params)
		end)
		if ok then
			midashiHi = { text = text, hi = size.X / HAKARU }
		end
	end)
end

-- 「討ち取り」の文と、幅 haba の 1 行に収まる字の大きさと、その幅
local function midashiOf(haba: number): (string, number, number)
	local text = Moji.get("UchitoriEnshutsu.Midashi")
	local hakatta = midashiHi
	local hi = if hakatta and hakatta.text == text then hakatta.hi else UchitoriMiseba.mojiHabaOf(text, 1)
	local size = math.min(P.MidashiSize, haba / hi)
	return text, size, size * hi
end

-- 今の画面での置き場所。shuryo は敵の首領の最後の一撃（決着の演出の中。右上にスキップのボタンが出る）、hudNashi は戦闘の HUD を
-- 隠しているか（HUD の部品をよけずに、見本の高さへ大きく置く）。置けなければ nil
local function okibaIma(shuryo: boolean, hudNashi: boolean): UchitoriMiseba.Okiba?
	local bairitsu = (if shuryo then P.Shuryo else P.Futsu).Bairitsu
	local kaiwa = Ui.kaiwaWaku()
	local haichi = Ui.touchHaichi()
	if haichi then
		local s = haichi.scale
		local obstacles = if hudNashi then {} else Sumiobi.touchObstaclesOf(haichi)
		local function yokeru(r: TouchLayout.Rect)
			table.insert(obstacles, { x = r.x / s, y = r.y / s, width = r.width / s, height = r.height / s })
		end
		if kaiwa then
			yokeru(kaiwa)
		end
		if shuryo then
			yokeru(SmallScreen.skipOf(haichi.width * s, haichi.height * s))
		end
		local p = Config.TouchControls
		return UchitoriMiseba.okibaOf(haichi.width, haichi.height, obstacles, p.Gap, p.Margin, s, bairitsu)
	end
	local size = Ui.realSafeAreaSize()
	local hikeiCount = #Hikei.decodeList(player:GetAttribute(Hikei.MOCHIKOMI_ATTRIBUTE))
	local obstacles = if hudNashi then {} else Sumiobi.pcObstaclesOf(size.X, size.Y, hikeiCount)
	if kaiwa then
		table.insert(obstacles, kaiwa)
	end
	if shuryo then
		table.insert(obstacles, { x = size.X - SKIP_HABA, y = 0, width = SKIP_HABA, height = SKIP_TAKASA })
	end
	local p = Config.SmallScreen
	return UchitoriMiseba.okibaOf(size.X, size.Y, obstacles, p.Gap, p.Margin, 1, bairitsu)
end

-- 出している 1 枚 play の中身（顔・名・「討ち取り」）を、置き場所に合わせて並べる
local function narabu(g: Gui, play: Play)
	local okiba = play.okiba
	g.root.Position = UDim2.fromOffset(okiba.x, okiba.y)
	g.scale.Scale = okiba.scale
	local nagasa = okiba.nagasa
	-- 細い線は、縮めた画面でも 1 ピクセルを下回らない太さにする（UDim2 のピクセルは整数なので切り上げる）
	local kin = math.max(KIN_FUTOSA, math.ceil(1 / okiba.scale))
	g.chi.Size = UDim2.fromOffset(nagasa, P.ObiTakasa)
	g.nijimi.Size = UDim2.fromOffset(nagasa / 2, P.ObiTakasa)
	g.kinSen.Size = UDim2.fromOffset(nagasa, kin)
	g.shuSen.Position = UDim2.fromOffset(0, P.ObiTakasa - SHU_FUTOSA)
	g.shuSen.Size = UDim2.fromOffset(nagasa, SHU_FUTOSA)

	g.kao.Visible = play.kao ~= nil
	for _, label in { g.zen, g.ue, g.shita } do
		label.Image = play.kao or ""
	end

	local x, haba = UchitoriMiseba.mojiHaniOf(nagasa, play.kao ~= nil)
	local na, naSize = "", P.NaSize
	if matome then
		na, naSize = UchitoriMiseba.naOf(matome, haba, okiba.scale)
	end
	for _, label in { g.na, g.naKage } do
		label.Text = na
		label.TextSize = naSize
		label.Size = UDim2.fromOffset(haba, P.NaSize * 1.5)
	end
	g.na.Position = UDim2.fromOffset(x, P.NaY)
	g.naKage.Position = UDim2.fromOffset(x, P.NaY + KAGE_Y / 2)
	local midashi, midashiSize, midashiHaba = midashiOf(haba)
	for _, label in { g.midashiMoji, g.midashiKage } do
		label.Text = midashi
		label.TextSize = midashiSize
	end
	-- 真ん中から叩き付けるので、文字の真ん中に置く（左端は名とそろう）
	g.midashi.Position = UDim2.fromOffset(x + midashiHaba / 2, P.MidashiY)
	g.midashi.Size = UDim2.fromOffset(midashiHaba, P.MidashiSize)

	if play.kao then
		play.issenX, play.issenY = P.KaoX + P.KaoSize / 2, WARE_Y
	else
		play.issenX, play.issenY = x + midashiHaba / 2, (P.NaY + P.MidashiY) / 2
	end
	local s = screen
	if s then
		local obi = UchitoriMiseba.obiOf(okiba)
		s:SetAttribute("SaigoName", na)
		s:SetAttribute("SaigoObi", Rect.new(obi.x, obi.y, obi.x + obi.width, obi.y + obi.height))
		s:SetAttribute("SaigoMojiSize", math.round(midashiSize * okiba.scale * 10) / 10)
	end
end

-- 画角・鮮やかさ・曲を動かす。一瞬の光と揺れは、一閃のコマで出す（step）
local function ugokasu(oshi: Config.UchitoriKata)
	local g, s, k = oshi.Gakaku, oshi.Saido, oshi.Kyoku
	Gakaku.osu(NAME, g.Atai, g.Iri, g.Tamotsu, g.Modoshi)
	GamenIro.osu(NAME_IRO, { Saido = s.Atai }, s.Iri, s.Tamotsu, s.Modoshi)
	BgmOnryo.sageru(NAME, k.Atai, k.Iri, k.Tamotsu, k.Modoshi)
end

-- 途中でやめる時に、画角と鮮やかさを早く戻す（動いていなければ何もしない）
local function hayakuModosu()
	Gakaku.oku(NAME, 0, P.KikiModoshi)
	GamenIro.modosu(NAME_IRO, P.KikiModoshi)
end

-- 待っている撃破の歓声を鳴らす。同じ撃破の歓声を鳴らしたばかりなら重ねない
local function narasu()
	if not kankiMachi then
		return
	end
	kankiMachi = false
	if not HokokuOtoKanri.gekihaNattaKa(P.KankiAida) then
		HokokuOtoKanri.hyoji(HokokuOto.otoOf("Gekiha"))
	end
end

-- 出している 1 枚を片付ける
local function owaru()
	local play, g, s = ima, gui, screen
	if not play or not g or not s then
		return
	end
	ima = nil
	if connection then
		connection:Disconnect()
		connection = nil
	end
	g.root.Visible = false
	narasu()
	DaiEnshutsuKanri.owaru("Uchitori")
	s:SetAttribute("SaigoMietaByo", math.round((os.clock() - play.dashitaAt) * 100) / 100)
	s:SetAttribute("Mieru", false)
end

-- 斜めの一閃を、進み u（0〜1。走っていない間は nil）に合わせる
local function issenWoOku(g: Gui, play: Play, u: number?)
	g.issen.Visible = u ~= nil
	g.issenNijimi.Visible = u ~= nil
	if not u then
		return
	end
	local atama = math.min(u / ISSEN_ATAMA, 1)
	local o = math.max((u - ISSEN_O) / (1 - ISSEN_O), 0)
	local kaku = math.rad(P.IssenKaku)
	local zure = P.IssenNagasa * ((atama + o) / 2 - 0.5)
	local position = UDim2.fromOffset(play.issenX + math.cos(kaku) * zure, play.issenY + math.sin(kaku) * zure)
	local nagasa, futosa = P.IssenNagasa * (atama - o), P.IssenFutosa * (1 - u * u)
	g.issen.Position = position
	g.issen.Size = UDim2.fromOffset(nagasa, futosa)
	g.issenNijimi.Position = position
	g.issenNijimi.Size = UDim2.fromOffset(nagasa, futosa * ISSEN_NIJIMI)
end

-- 出している 1 枚の見え方を、時刻 now に合わせる。消えきったら片付ける
local function step(now: number)
	local play, g = ima, gui
	if not play or not g then
		return
	end
	local jotai = UchitoriMiseba.jotaiOf(now - play.startedAt, play.hold, play.kata, play.nobita)
	if not jotai.mieru then
		owaru()
		return
	end
	local koi = jotai.koi
	g.obiClip.Size = UDim2.fromOffset(play.okiba.nagasa * jotai.obi, P.ObiTakasa)
	applyKoi(g.obiFades, koi)
	if play.kao then
		g.kao.Position = UDim2.fromOffset(P.KaoX + jotai.kaoX, 0)
		g.zen.Visible = not jotai.wareta
		g.ue.Visible = jotai.wareta
		g.shita.Visible = jotai.wareta
		-- 割れた上は一閃の向き（右上）へ、下は逆へずれる
		local dx, dy = jotai.ware, jotai.ware * math.tan(math.rad(P.IssenKaku))
		g.ue.Position = UDim2.fromOffset(dx, dy)
		g.shita.Position = UDim2.fromOffset(-dx, WARE_Y - dy)
		applyKoi(g.kaoFades, jotai.kao * koi)
	end
	issenWoOku(g, play, jotai.issen)
	g.midashiScale.Scale = jotai.midashiScale
	applyKoi(g.midashiFades, jotai.midashi * koi)
	applyKoi(g.naFades, jotai.na * koi)
	if jotai.wareta and play.hikaru then
		play.hikaru = false
		local oshi = if play.shuryo then P.Shuryo else P.Futsu
		GamenIro.hikari(NAME_HIKARI, oshi.Hikari.Tsuyosa, oshi.Hikari.Byo)
		KameraYureController.kasaneru(oshi.Yure)
		Shindo.narasu(NAME)
	end
	if koi > 0 and jotai.obi > 0 then
		narasu()
	end
end

-- 撃破 notice を 1 枚にまとめて出す。shuryo は敵の首領の最後の一撃（いつも頭から大きく出し、顔は首領にする）、hudNashi は
-- その間に戦闘の HUD を隠しているか。置く所が無ければ false（何も変えない）
local function dasu(notice: GundanNotice.Notice, shuryo: boolean, hudNashi: boolean): boolean
	local g, s = gui, screen
	local okiba = if g then okibaIma(shuryo, hudNashi) else nil
	if not g or not s or not okiba then
		return false
	end
	local now = os.clock()
	local matometa, fueta = UchitoriMiseba.matomeru(matome, notice, now)
	matome = matometa
	if shuryo then
		matometa.jonin = notice.jonin
		matometa.na = notice.name
	elseif not fueta then
		-- 同じ将の 2 回目は、もう出した 1 枚で伝わっている
		return true
	end
	local kiki = not shuryo and DaiEnshutsuKanri.katachiOf("Uchitori") == "Hashi"
	local kata = UchitoriMiseba.kataOf(kiki, GekihaHyoji.isKeigen())
	local hold, zentai = UchitoriMiseba.jikanOf(kiki)
	-- 出している間の討ち取りは、帯を残して続ける
	local mae = if shuryo then nil else ima
	local hajime, nobita = 0, false
	if mae then
		local t = now - mae.startedAt
		hajime = UchitoriMiseba.tsuzukiOf(t, kata)
		nobita = mae.nobita or hajime < t
	end
	local play: Play = {
		shuryo = shuryo,
		hudNashi = hudNashi,
		kata = kata,
		okiba = okiba,
		kao = if kata == "Keigen" then nil else UchitoriMiseba.kaoOf(matometa.jonin),
		startedAt = now - hajime,
		hold = hold,
		nobita = nobita,
		hikaru = kata == "Futsu" and (mae == nil or mae.hikaru),
		dashitaAt = if mae then mae.dashitaAt else now,
		issenX = 0,
		issenY = 0,
	}
	ima = play
	kankiMachi = true
	DaiEnshutsuKanri.hajimeru("Uchitori", zentai - hajime)
	if kata == "Futsu" and not mae then
		ugokasu(if shuryo then P.Shuryo else P.Futsu)
	end
	if not mae then
		SoundPlayer.playUi(OTO, true, UchitoriMiseba.otoKaraOf(kata))
	end
	narabu(g, play)
	g.root.Visible = true
	step(now)
	if not connection then
		connection = RunService.Heartbeat:Connect(function()
			step(os.clock())
		end)
	end
	if mae then
		kaisu.matome += 1
		s:SetAttribute("MatomeKaisu", kaisu.matome)
	end
	s:SetAttribute("SaigoShurui", if shuryo then "Shuryo" else "Uchitori")
	s:SetAttribute("SaigoKata", kata)
	s:SetAttribute("SaigoKao", play.kao ~= nil)
	s:SetAttribute("SaigoMietaByo", nil)
	s:SetAttribute("Mieru", true)
	kaisu.dashita += 1
	s:SetAttribute("Kaisu", kaisu.dashita)
	return true
end

-- 敵将の撃破の知らせ notice（名前は今の言語に解いたもの）を、カットインで出したか。自分が倒した撃破で、戦闘のフェーズの間だけ
-- 出す。出せなければ false（呼ぶ側は今までどおり札を出す）
function UchitoriEnshutsu.uchitori(notice: GundanNotice.Notice): boolean
	local play, dashiteru = ima, matome
	if play and dashiteru and notice.kind == "Uchitori" and UchitoriMiseba.haitteruKa(dashiteru, notice) then
		-- 出している 1 枚にもう入っている将の札（残った兵が尽きた時の 2 回目・首領の最後の一撃の後に届いた札）は重ねない
		return true
	end
	-- 首領の最後の一撃を出している間は、ほかの将の撃破は札のまま
	if play and play.shuryo or not UchitoriMiseba.dasuKa(notice, player.UserId) or not GekihaHyoji.isActive() then
		return false
	end
	local dashita = dasu(notice, false, false)
	if dashita then
		uchitoriAt = os.clock()
	end
	return dashita
end

-- 敵の首領の最後の一撃を出す（決着の演出の頭で、KetchakuController が呼ぶ）。hudNashi は、その間に戦闘の HUD を隠しているか。
-- 置く所が無ければ何もせず false
function UchitoriEnshutsu.shuryo(shuryo: RemoteSchema.KetchakuShuryo, hudNashi: boolean): boolean
	return dasu({
		kind = "Uchitori",
		name = Moji.toku(shuryo.name),
		gun = TEKI_GUN,
		yobihei = 0,
		jonin = shuryo.id,
		by = shuryo.by,
	}, true, hudNashi)
end

-- 戦闘中の台詞 serifuId（話者 speaker）を、討ち取りのカットインを出したので出さないか（倒した本人の「敵将、討ち取った」だけ）
function UchitoriEnshutsu.serifuOsaeru(speaker: string, serifuId: string): boolean
	local at = uchitoriAt
	return serifuId == SERIFU_ID
		and at ~= nil
		and os.clock() - at <= P.SerifuOsaeByo
		and speaker == player:GetAttribute("CharacterId")
end

-- カットインを出している間か
function UchitoriEnshutsu.isMieru(): boolean
	return ima ~= nil
end

-- 出しているカットインをすぐ閉じる（勝敗の帯を出す・全員がスキップした・決着の演出を抜けた時）。出していなければ何もしない
function UchitoriEnshutsu.tomeru()
	if ima then
		owaru()
		hayakuModosu()
	end
end

-- 出している 1 枚を、今の画面の置き場所へ置き直す（置けなければそのまま。短い間なので消さない）
local function okinaosu()
	local play, g = ima, gui
	local okiba = if play then okibaIma(play.shuryo, play.hudNashi) else nil
	if play and g and okiba then
		play.okiba = okiba
		narabu(g, play)
	end
end

function UchitoriEnshutsu.start()
	if screen then
		return
	end
	local g = build()
	gui = g
	-- 重なりは秘計の墨帯のすぐ上（台詞と知らせより下）
	local created = Ui.screenGui("UchitoriEnshutsu", Ui.Layer.Sumiobi + 1, { g.root })
	created:SetAttribute("Kaisu", 0)
	created:SetAttribute("MatomeKaisu", 0)
	created:SetAttribute("UchikiriKaisu", 0)
	created:SetAttribute("Mieru", false)
	screen = created
	hakaru()
	GengoKanri.onKawatta(hakaru)
	Ui.onTouchLayoutChanged(okinaosu)
	Ui.onKaiwaWakuChanged(function()
		local play, kaiwa = ima, Ui.kaiwaWaku()
		if
			play
			and kaiwa
			and (
				TouchLayout.overlaps(UchitoriMiseba.obiOf(play.okiba), kaiwa)
				or TouchLayout.overlaps(UchitoriMiseba.kaoHaniOf(play.okiba), kaiwa)
			)
		then
			okinaosu()
		end
	end)
	DaiEnshutsuKanri.onUchikiri("Uchitori", function()
		local play, s = ima, screen
		if not play or not s or play.shuryo then
			return
		end
		play.hold = math.min(play.hold, math.max(os.clock() - play.startedAt, P.MijikaiTime))
		play.hikaru = false
		hayakuModosu()
		kaisu.uchikiri += 1
		s:SetAttribute("UchikiriKaisu", kaisu.uchikiri)
	end)
	-- 戦闘から外れたら消す（イベントシーン・リザルト・ロビー）。決着では出しきり、勝敗の帯の前に KetchakuController が閉じる
	GekihaHyoji.onHazureru(function()
		local party = PartyClient.get()
		if not party or party.phase ~= "Ketchaku" then
			UchitoriEnshutsu.tomeru()
		end
	end)
	task.spawn(function()
		local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("NotifyGundan") :: RemoteEvent
		remote.OnClientEvent:Connect(function(_notice: unknown, aizu: unknown, fuda: unknown, shosai: unknown)
			-- 札を送った撃破は、HikeiNoticeController が札の代わりに uchitori を呼ぶ
			if not GundanNotice.isGekihaAizu(aizu) or GundanNotice.gekihaFudaOf(fuda) then
				return
			end
			local gekiha = RemoteSchema.gekihaShosaiOf(shosai)
			if gekiha and gekiha.shurui == "Saishu" then
				UchitoriEnshutsu.uchitori({
					kind = "Uchitori",
					name = Characters.senjoNameOf(gekiha.jonin, TEKI_GUN, false),
					gun = TEKI_GUN,
					yobihei = 0,
					jonin = gekiha.jonin,
					by = gekiha.by,
				})
			end
		end)
	end)
end

return UchitoriEnshutsu
