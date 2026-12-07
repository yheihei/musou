--!strict
-- 墨帯のカットインの表示（#182 の PM判断 2026-10-22 15:37・15:47）。撃破の節目（GekihaHyoji が呼ぶ）と自分の秘計の発動
-- （PC は HUDController、タッチの配置は TouchControlsController が呼ぶ）に、本人提供の見本（HTML の A「墨斬り」の千人撃破・
-- 秘計発動と、本人の GIF）の、画面の上寄りを横切る短い墨の帯を出す。置き場所・大きさ・時刻ごとの見え方は
-- ReplicatedStorage.Shared.Sumiobi、値は Config.luau の Sumiobi 節にある。
--
-- - 節目は、墨の払い（両端が細い黒の帯と金の細線）が左から伸び、白から薄い金の大見出し（「千人撃破」「300撃破」など）が左から
--   現れて少し縮み、金の飛沫が広がる。出しておく秒数の後に少し上へ動かしながら薄く消す。顔は出さない
-- - 秘計は、画面の左端から右へ薄れる墨の帯（上に青緑の細線、下に金の細線）が伸び、左に操作キャラクターの顔（怒りの表情。
--   帯の上へはみ出す）が左から寄り、朱の縦長の「秘計」の印・秘計の名前・系統の札（堅牢など）が左から現れ、その下に説明が
--   現れる。出しておく秒数の後に右へ動かしながら薄く消す
-- - 画像の素材は足さず、Frame・UICorner・UIGradient・UIStroke と傾けた線（HudIsho と同じ作り方）と、顔グラフィックの画像で描く。
--   墨の払いの形は見本の SVG の道筋を縦に切った長方形の並びと、線と墨の粒で近づけた。筆の書体は無いので、大きい文字は
--   ほかの HUD と同じ太字（Ui.Font.Heavy）に白から薄い金の色と暗い縁取りと影を付ける
-- - 遅れて効く秘計（伏兵・爆破罠）の仕掛けが実際に決まったとき（実発火。#182 の PM判断 2026-10-22 18:47）も、設置した本人に
--   自分の秘計と同じ帯を出す（HikeiHakkaController が hakka を呼ぶ）。大きい文字は実発火の短文（「奇襲開始」「罠が炸裂」）、札は
--   秘計の名前、説明は何が起きたか（ReplicatedStorage.Shared.HikeiHakka）。設置の帯を薄れ始める前まで出していれば、2枚目の帯を
--   重ねず、帯と顔はそのまま名前の段と説明だけを替えて左から出し直し、出しておく秒数を替えた時から数え直す（つなぎ）
-- - 大演出は同時に1件で、危機を先にする（DaiEnshutsu）。呼ぶ側が DaiEnshutsuKanri で出せるかを決め、ここは出すだけ。上の大演出か
--   危機で打ち切られたら（DaiEnshutsuKanri.onUchikiri）、その時の見え方から短く薄くして消す
-- - 戦闘の出撃メンバーの間（GekihaHyoji.isActive）から外れたら（決着でリザルトへ・イベントシーン）、出している帯を節目も秘計も
--   すぐ隠す（GekihaHyoji.refreshActive が tomeru を呼ぶ。リザルトの幕の下へ持ち越さない）
-- - 入力を受け取らない（Active は false）。ミニマップより上、台詞と秘計の知らせより下に描く（Ui.Layer.Sumiobi）。出している間だけ
--   Heartbeat で見え方を進め（見本の時間指定をそのまま計算するため。出していない間は見回らない）、終わったら外す
-- - 画面の上部の会話の枠（Ui.kaiwaWaku。戦闘中の台詞と勝利の会話）を出している間は、枠に重ねない（#125 の PM判断 2026-11-10
--   18:03）。置き場所を決めるときに枠を避ける部品に足し（Sumiobi の pcOkibaOf・touchOkibaOf の kaiwa）、帯は枠の下へ寄る
--   （入らなければ縮む。置けなければ出さない）。枠を出していない間の置き場所は変えない。出している帯に後から出た・伸びた枠が
--   掛かったら（Sumiobi.kaiwaKakaruOf）、その場で枠を避けた置き場所へ置き直し（見え方の時刻は進めたまま）、置けなければ
--   大演出を打ち切って薄く消す（DaiEnshutsuKanri.uchikiru。節目は札に縮む）。枠が消えても、出している帯は元の高さへ戻さない
-- - 確認用に、PlayerGui.Sumiobi の Attribute に、出した回数（Kaisu。最後に書く）・最後の種類（SaigoShurui。Fushime か Hikei）・
--   大きい文字（SaigoMoji）・系統の札（SaigoFuda）・説明（SaigoSetsumei）・顔を出したか（SaigoKao）・演出の軽減（SaigoKeigen）・
--   消えきるまでの秒数（SaigoByo）・帯の範囲（SaigoObi。画面のピクセルの Rect）・大きい文字の画面での大きさ（SaigoMojiSize）・
--   倍率（SaigoScale）・会話の枠を避けて帯の上端が下へ寄った高さ（SaigoKaiwaOshi。画面のピクセル。枠を出していないか掛からなければ
--   0。縮めて枠の横に置いたときは負のことがある）・出している帯を枠の下へ置き直した回数（OkinaoshiKaisu）・実発火の種類（SaigoHakka。Kishu か Bakuhatsu。実発火でなければ空）・設置の帯からつないだか（SaigoTsunagi）と、
--   消えたときに書く、出していた秒数（SaigoMietaByo。つないだ帯は設置の帯を出し始めてから）・打ち切ったか（SaigoUchikiri）、
--   打ち切った回数（UchikiriKaisu）、今出しているか（Mieru）を書く
-- - 秘計の帯の説明は1行。読める下限の大きさでも入らない狭い画面（タッチの配置で帯が短くなる画面）だけ、末尾を省かずに折り返し、
--   帯と下の金の線を下へ伸ばして中に入れる（Sumiobi.setsumeiOkiOf。#144 の PM判断 2026-11-12）。確認用に、説明の行数
--   （SaigoSetsumeiGyo）と帯を伸ばした高さ（SaigoNobi。画面のピクセル）も書く。操作ボタンを出している配置では、伸ばした帯と
--   真下の押すボタンやほかの部品の間を Config の ButtonAida 以上あけ、下へ伸ばしきれない画面（会話の枠の下へ縮めて置いた
--   4:3 に近い小さい画面など）は、足りない分だけ帯・名前の段・説明を上へ寄せる（顔は動かさない。#144 の PM判断 2026-11-13。
--   SaigoNobiUe が上へ寄せた高さ。SaigoObi は伸ばす前の帯なので、伸ばした帯は上端から SaigoNobiUe を引き、高さに SaigoNobi
--   を足す）。上へ寄せても入らない画面は、全文が入る置き場所を選び直す（Sumiobi.touchHikeiOkibaOf。帯が少し小さく低くなる）。
--   どの候補でも入らないときだけ、今までどおり1行で末尾を省く（SaigoSetsumeiHabuku が true。総当たりでは 0 画面）。
--   間の計算の結果も書く（操作ボタンを出している配置だけ。ほかは消す）。SaigoHani は伸ばした帯の範囲（Rect）、
--   SaigoShitaBuhin は真下の一番近い部品の名前（Sumiobi.touchShitaOf。無ければ空）、SaigoShitaAida は帯の下端からその部品の
--   上端（整数へ切り下げ）までの間（小数2桁）。
-- - 操作ボタンを出している配置では、秘計の帯を消え際に右へ動かさず、その場で薄れて消す（Sumiobi.hikeiYokoNashiOf。#144 の
--   PM判断 2026-11-13 13:47。帯の右のガードなどに掛からない）。SaigoYokoNashi は、最後のコマで右へ動かさずに出していたか。
--   出している間にタッチの配置が変わったら（キーボードとタッチの切り替えで操作ボタンが出た・消えた、画面の大きさが
--   変わった）、帯を今の配置の置き場所へ置き直す（HaichiOkinaoshiKaisu。置けなければ打ち切る）。切り替えの途中は配置が
--   仮の大きさを通ることがあるので、最後に変わってから Config.Sumiobi.Hikei.HaichiMachi 秒は帯を隠して待ち、整った配置へ
--   1 度だけ置き直してから出す（Sumiobi.haichiMachiOf。#144 の PM判断 2026-11-13 15:46。仮の配置に帯を見せず、仮の配置で
--   置けないからと打ち切らない）。待っている間は HaichiMachi が true
--   操作ボタンの無い PC の配置は、下へだけ伸ばす 2026-11-12 の決まりのまま

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")

local Config = require(ReplicatedStorage.Shared.Config)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local HikeiHakka = require(ReplicatedStorage.Shared.HikeiHakka)
local Sumiobi = require(ReplicatedStorage.Shared.Sumiobi)
local DaiEnshutsuKanri = require(script.Parent.DaiEnshutsuKanri)
local HudIsho = require(script.Parent.HudIsho)
local Ui = require(script.Parent.Ui)

local SumiobiHyoji = {}

local player = Players.LocalPlayer
local F = Config.Sumiobi.Fushime
local H = Config.Sumiobi.Hikei

-- 見本の色。墨（#0d0a07）、金の線（#ffc850）、薄い金（#ffe6a8）、帯の上の青緑の線（#3fc1a8）、朱の印（#c8321e・縁 #e0412e・
-- 文字 #fff6ec）、系統の札（文字 #9fe8da・縁 #3fc1a8）、説明（#f3eee4）
local SUMI = Color3.fromRGB(13, 10, 7)
local KIN = HudIsho.Color.Kin
local USU_KIN = HudIsho.Color.UsuKin
local AOMIDORI = Color3.fromRGB(63, 193, 168)
local SHU = Color3.fromRGB(200, 50, 30)
local SHU_FUCHI = Color3.fromRGB(224, 65, 46)
local IN_MOJI = Color3.fromRGB(255, 246, 236)
local FUDA_MOJI = Color3.fromRGB(159, 232, 218)
local SETSUMEI_MOJI = Color3.fromRGB(243, 238, 228)

-- 節目の墨の払いの形は、見本の SVG（1100×130）の道筋を縦に切った長方形の並び（Sumiobi.fushimeKatachiOf）。帯の長さが変わったら
-- 横だけ伸ばす。隣と重ねて置いて継ぎ目を見せないよう、横に KIRI_KASANE 広げ、地は不透明にする（見本の不透明度は 0.9）。
-- 薄くするのは入れ物の CanvasGroup ごと
local KATACHI = Sumiobi.fushimeKatachiOf()
local KIRI_KASANE = 1
local OBI_TRANSPARENCY = 0
-- 金の細線（見本の 12,68 から 1088,50 へ上へふくらむ曲線を 8本の直線に分けた）と太さ。傾けた細い線は画面で 2px を
-- 下回ると途切れて見えるので、縮めた画面では太くする
local KIN_SEN = Sumiobi.fushimeKinSenOf(8)
local KIN_SEN_THICKNESS = 2.5
local SEN_MIN = 2
-- 墨の払いの上下の薄い墨の線（上は細く、下は太い）。端の位置、太さ、透明度
local USU_SEN = { { 120, 28, 1010, 32, 2, 0.6 }, { 60, 110, 1040, 86, 4, 0.45 } }
-- 墨の粒（中心と半径と透明度）
local TSUBU = { { 1070, 96, 5, 0.15 }, { 1088, 82, 3, 0.15 }, { 24, 112, 4, 0.3 } }
-- 金の飛沫（見本の 6px の点と box-shadow の10個。大見出しの真ん中からの位置、大きさ、薄い金か）
local SHIBUKI: { { x: number, y: number, size: number, usuKin: boolean } } = {
	{ x = 0, y = 0, size = 6, usuKin = true },
	{ x = -300, y = -40, size = 8, usuKin = false },
	{ x = -250, y = 40, size = 6, usuKin = true },
	{ x = -190, y = -52, size = 4, usuKin = false },
	{ x = 210, y = -46, size = 8, usuKin = false },
	{ x = 270, y = 36, size = 6, usuKin = true },
	{ x = 330, y = -20, size = 8, usuKin = false },
	{ x = -360, y = 10, size = 6, usuKin = true },
	{ x = 380, y = 44, size = 4, usuKin = true },
	{ x = 120, y = 58, size = 6, usuKin = false },
	{ x = -120, y = 60, size = 6, usuKin = false },
}
-- 金の飛沫の中心（見本の箱の真ん中から右へ 3・下へ 3）
local SHIBUKI_ZURE = 3
-- 大見出しと秘計の名前の影（見本の drop-shadow の下 3px）と縁取りの太さ
local KAGE_Y = 3
local RINKAKU = 2
-- 秘計の帯の地の不透明度 0.88。見本の帯は左端 12%・右端 0% の台形（約 0.8 度）だが、傾けた細い線が画面で途切れて見えるので、
-- 傾けない長方形にする
local HIKEI_TRANSPARENCY = 0.12
-- 秘計の帯の上の青緑の線（帯の上の縁）と下の金の線（下の縁から 6 上）の、帯の上端からの位置と太さと透明度。画面で 1px を
-- 下回らない太さにする
local AO_SEN_Y, AO_SEN_THICKNESS = 0, 2
local KIN_SEN_Y, KIN_SEN_THICKNESS2, KIN_SEN_TRANSPARENCY = 121, 1.5, 0.15
-- 顔の後ろの青緑の淡い光（顔の中の位置と大きさ）と、一番濃いところの透明度
local KAO_HIKARI = { 20, 80, 160, 120 }
local KAO_HIKARI_TRANSPARENCY = 0.6
-- 系統の札の内側の余白（横と縦）
local FUDA_YOKO, FUDA_TATE = 7, 1

type Fade = { object: Instance, prop: string, base: number }

type FushimeGui = {
	root: Frame,
	scale: UIScale,
	obiClip: Frame,
	katachi: CanvasGroup,
	mojiClip: Frame,
	mojiWaku: Frame,
	mojiScale: UIScale,
	midashi: TextLabel,
	kage: TextLabel,
	shibuki: Frame,
	shibukiScale: UIScale,
	fades: { Fade },
	shibukiFades: { Fade },
}

type HikeiGui = {
	root: Frame,
	scale: UIScale,
	ugoki: Frame,
	obiClip: Frame,
	obi: Frame,
	aoSen: Frame,
	kinSen: Frame,
	kao: Frame,
	kaoImage: ImageLabel,
	meiClip: Frame,
	inFrame: Frame,
	mei: TextLabel,
	meiKage: TextLabel,
	fuda: TextLabel,
	setsumei: TextLabel,
	fades: { Fade },
	kaoFades: { Fade },
	setsumeiFades: { Fade },
}

-- 出している帯1つ
type Play = {
	shurui: Sumiobi.Shurui,
	okiba: Sumiobi.Okiba,
	-- 節目の格（秘計は nil）と、秘計の帯に出している文（節目は nil）。会話の枠を避けて置き直すときに使う
	kaku: number?,
	moji: Sumiobi.HikeiMoji?,
	-- 秘計の名前の段の切り抜きの幅（見本のピクセル。節目は 0）
	meiHaba: number,
	-- 秘計の帯を伸ばした高さ（見本のピクセル。説明を折り返した狭い画面だけ。ほかは 0）と、そのうち上へ伸ばした分
	nobi: number,
	ue: number,
	startedAt: number,
	hold: number,
	total: number,
	keigen: boolean,
	-- 打ち切った時刻（打ち切っていなければ nil）
	kirisuteAt: number?,
	-- 秘計の帯で、実発火の文に替えてつないだ時刻（出し始めてからの秒。つないでいなければ nil）
	tsunagi: number?,
	-- 秘計の帯を、右へ動かさずに出しているか（操作ボタンを出している配置。step が毎フレーム決める）
	yokoNashi: boolean?,
	-- 秘計の帯で、タッチの配置が整うのを隠して待っているか（整ったら今の配置へ置き直して出す。step が決める）
	haichiMachi: boolean?,
}

local screen: ScreenGui? = nil
local fushimeGui: FushimeGui? = nil
local hikeiGui: HikeiGui? = nil
local plays: { [Sumiobi.Shurui]: Play } = {}
local connection: RBXScriptConnection? = nil
local kaisu = 0
local uchikiriKaisu = 0
local okinaoshiKaisu = 0

-- 透明度を、濃さ koi（0〜1）に合わせる。元の透明度 base の部品を、koi が 0 なら見えなくする
local function applyKoi(list: { Fade }, koi: number)
	for _, fade in list do
		(fade.object :: any)[fade.prop] = 1 - (1 - fade.base) * koi
	end
end

local function remember(list: { Fade }, object: Instance, prop: string)
	table.insert(list, { object = object, prop = prop, base = (object :: any)[prop] })
end

-- 中心線の両端と太さから、帯か線（丸い端なら round）を置く。stretch は帯の横の伸び（帯の長さ / 見本の長さ）
local function placeSen(
	frame: GuiObject,
	x1: number,
	y1: number,
	x2: number,
	y2: number,
	thickness: number,
	stretch: number
)
	local dx, dy = (x2 - x1) * stretch, y2 - y1
	local length = math.sqrt(dx * dx + dy * dy)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromOffset((x1 + x2) / 2 * stretch, (y1 + y2) / 2)
	frame.Size = UDim2.fromOffset(length, thickness)
	frame.Rotation = math.deg(math.atan2(dy, dx))
end

local function sen(name: string, color: Color3, transparency: number, round: boolean): Frame
	local children: { Instance } = {}
	if round then
		table.insert(children, Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }))
	end
	return Ui.create("Frame", {
		Name = name,
		BackgroundColor3 = color,
		BackgroundTransparency = transparency,
		BorderSizePixel = 0,
		Active = false,
	}, children)
end

-- 大きい文字（白から薄い金、暗い縁取り）と、その影（下へ KAGE_Y ずらした墨の文字）と、縁取り
local function ookiiMoji(name: string, size: number): (TextLabel, TextLabel, UIStroke)
	local label = Ui.text({
		Name = name,
		Font = Ui.Font.Heavy,
		TextSize = size,
		TextXAlignment = Enum.TextXAlignment.Center,
		Active = false,
		ZIndex = 3,
	})
	local rinkaku = HudIsho.kinMoji(label, RINKAKU, USU_KIN)
	local kage = Ui.text({
		Name = `{name}Kage`,
		Font = Ui.Font.Heavy,
		TextSize = size,
		TextColor3 = SUMI,
		TextXAlignment = Enum.TextXAlignment.Center,
		Active = false,
		ZIndex = 2,
	})
	return label, kage, rinkaku
end

local function buildFushime(): FushimeGui
	local fades: { Fade } = {}
	-- 墨の払いの切れ端と線は1枚の絵（CanvasGroup）にまとめて薄くする（切れ端の重なりを薄くしたときに縦の筋に見せない）
	local katachi = Ui.create("CanvasGroup", {
		Name = "Katachi",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(F.Haba, F.ObiTakasa),
		Active = false,
	}) :: CanvasGroup
	remember(fades, katachi, "GroupTransparency")
	for index in KATACHI do
		local part = sen(`Obi{index}`, SUMI, OBI_TRANSPARENCY, false)
		part.Parent = katachi
	end
	for index in KIN_SEN do
		local part = sen(`KinSen{index}`, KIN, 0, false)
		part.ZIndex = 2
		part.Parent = katachi
	end
	for index, spec in USU_SEN do
		local part = sen(`UsuSen{index}`, SUMI, spec[6], true)
		part.Parent = katachi
	end
	for index, spec in TSUBU do
		local part = sen(`Tsubu{index}`, SUMI, spec[4], true)
		part.AnchorPoint = Vector2.new(0.5, 0.5)
		part.Size = UDim2.fromOffset(spec[3] * 2, spec[3] * 2)
		part.Parent = katachi
	end
	local obiClip = Ui.create("Frame", {
		Name = "Obi",
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Position = UDim2.fromOffset(0, F.ObiUe),
		Size = UDim2.fromOffset(0, F.ObiTakasa),
		Active = false,
	}, { katachi }) :: Frame

	local midashi, kage, midashiRinkaku = ookiiMoji("Midashi", F.MojiSize)
	midashi.Size = UDim2.fromScale(1, 1)
	kage.Size = UDim2.fromScale(1, 1)
	kage.Position = UDim2.fromOffset(0, KAGE_Y)
	remember(fades, midashi, "TextTransparency")
	remember(fades, midashiRinkaku, "Transparency")
	remember(fades, kage, "TextTransparency")
	local mojiScale = Ui.create("UIScale", { Name = "Scale" }) :: UIScale
	local mojiWaku = Ui.create("Frame", {
		Name = "Waku",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(F.Haba, F.Takasa),
		Position = UDim2.fromOffset(F.Haba / 2, F.Takasa / 2),
		Active = false,
	}, { mojiScale, kage, midashi }) :: Frame
	local mojiClip = Ui.create("Frame", {
		Name = "Moji",
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Size = UDim2.fromOffset(0, F.Takasa),
		ZIndex = 2,
		Active = false,
	}, { mojiWaku }) :: Frame

	local shibukiFades: { Fade } = {}
	local shibukiScale = Ui.create("UIScale", { Name = "Scale" }) :: UIScale
	local shibukiChildren: { Instance } = { shibukiScale }
	for index, spec in SHIBUKI do
		local dot = Ui.create("Frame", {
			Name = `Shibuki{index}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(spec.x, spec.y),
			Size = UDim2.fromOffset(spec.size, spec.size),
			BackgroundColor3 = if spec.usuKin then USU_KIN else KIN,
			BorderSizePixel = 0,
			Active = false,
		}, { Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
		remember(shibukiFades, dot, "BackgroundTransparency")
		table.insert(shibukiChildren, dot)
	end
	local shibuki = Ui.create("Frame", {
		Name = "Shibuki",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, 0),
		ZIndex = 4,
		Active = false,
	}, shibukiChildren) :: Frame

	local scale = Ui.create("UIScale", { Name = "Scale" }) :: UIScale
	local root = Ui.create("Frame", {
		Name = "Fushime",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(F.Haba, F.Takasa),
		Visible = false,
		Active = false,
	}, { scale, obiClip, mojiClip, shibuki }) :: Frame
	return {
		root = root,
		scale = scale,
		obiClip = obiClip,
		katachi = katachi,
		mojiClip = mojiClip,
		mojiWaku = mojiWaku,
		mojiScale = mojiScale,
		midashi = midashi,
		kage = kage,
		shibuki = shibuki,
		shibukiScale = shibukiScale,
		fades = fades,
		shibukiFades = shibukiFades,
	}
end

local function buildHikei(): HikeiGui
	local fades: { Fade } = {}
	local kaoFades: { Fade } = {}
	local setsumeiFades: { Fade } = {}
	-- 帯（右へ薄れる）と上下の線
	local migiUsure = function(): UIGradient
		return Ui.create("UIGradient", {
			Name = "Usure",
			Transparency = HudIsho.sequence({ { 0, 0 }, { H.ObiKoi, 0 }, { 1, 1 } }),
		})
	end
	local obi = Ui.create("Frame", {
		Name = "Chi",
		BackgroundColor3 = SUMI,
		BackgroundTransparency = HIKEI_TRANSPARENCY,
		BorderSizePixel = 0,
		Active = false,
	}, { migiUsure() }) :: Frame
	local aoSen = Ui.create("Frame", {
		Name = "AoSen",
		BackgroundColor3 = AOMIDORI,
		BorderSizePixel = 0,
		ZIndex = 2,
		Active = false,
	}, { migiUsure() }) :: Frame
	local kinSen = Ui.create("Frame", {
		Name = "KinSen",
		BackgroundColor3 = KIN,
		BackgroundTransparency = KIN_SEN_TRANSPARENCY,
		BorderSizePixel = 0,
		ZIndex = 2,
		Active = false,
	}, { migiUsure() }) :: Frame
	for _, part in { obi, aoSen, kinSen } do
		remember(fades, part, "BackgroundTransparency")
	end
	local obiClip = Ui.create("Frame", {
		Name = "Obi",
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Position = UDim2.fromOffset(0, H.ObiUe),
		Size = UDim2.fromOffset(0, H.ObiTakasa),
		Active = false,
	}, { obi, aoSen, kinSen }) :: Frame

	-- 朱の「秘計」の印・名前・系統の札（左から現れる）
	local inMoji = Ui.text({
		Name = "Moji",
		MojiBun = Sumiobi.inMoji,
		Font = Ui.Font.Heavy,
		TextSize = H.InSize,
		TextColor3 = IN_MOJI,
		LineHeight = 1.05,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.fromScale(1, 1),
		Active = false,
	})
	local inFuchi = Ui.create("UIStroke", {
		Color = SHU_FUCHI,
		Thickness = Sumiobi.IN_FUCHI,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}) :: UIStroke
	local inFrame = Ui.create("Frame", {
		Name = "In",
		BackgroundColor3 = SHU,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, (H.MeiTakasa - H.InTakasa) / 2),
		Size = UDim2.fromOffset(H.InHaba, H.InTakasa),
		Active = false,
	}, { Ui.create("UICorner", { CornerRadius = UDim.new(0, 3) }), inFuchi, inMoji }) :: Frame
	remember(fades, inFrame, "BackgroundTransparency")
	remember(fades, inFuchi, "Transparency")
	remember(fades, inMoji, "TextTransparency")
	local mei, meiKage, meiRinkaku = ookiiMoji("Mei", H.MeiSize)
	mei.TextXAlignment = Enum.TextXAlignment.Left
	meiKage.TextXAlignment = Enum.TextXAlignment.Left
	remember(fades, mei, "TextTransparency")
	remember(fades, meiRinkaku, "Transparency")
	remember(fades, meiKage, "TextTransparency")
	local fudaFuchi = Ui.create("UIStroke", {
		Color = AOMIDORI,
		Thickness = Sumiobi.FUDA_FUCHI,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}) :: UIStroke
	local fuda = Ui.text({
		Name = "Fuda",
		Font = Ui.Font.Heavy,
		TextSize = H.FudaSize,
		TextColor3 = FUDA_MOJI,
		TextXAlignment = Enum.TextXAlignment.Center,
		Active = false,
	})
	Ui.create("UICorner", { CornerRadius = UDim.new(0, 2), Parent = fuda })
	fudaFuchi.Parent = fuda
	remember(fades, fuda, "TextTransparency")
	remember(fades, fudaFuchi, "Transparency")
	local meiClip = Ui.create("Frame", {
		Name = "Mei",
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Position = UDim2.fromOffset(H.MeiX, H.MeiY),
		Size = UDim2.fromOffset(0, H.MeiTakasa),
		ZIndex = 3,
		Active = false,
	}, { inFrame, meiKage, mei, fuda }) :: Frame
	local setsumei = Ui.text({
		Name = "Setsumei",
		Font = Ui.Font.Bold,
		TextSize = H.SetsumeiSize,
		TextColor3 = SETSUMEI_MOJI,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(H.MeiX, H.SetsumeiY),
		ZIndex = 3,
		Active = false,
	})
	remember(setsumeiFades, setsumei, "TextTransparency")
	local ugoki = Ui.create("Frame", {
		Name = "Ugoki",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Active = false,
	}, { obiClip, meiClip, setsumei }) :: Frame

	-- 顔（帯の上へはみ出し、下を KaoKiri 切る）と、後ろの青緑の淡い光
	local kaoHikari = Ui.create("Frame", {
		Name = "Hikari",
		BackgroundColor3 = AOMIDORI,
		BackgroundTransparency = KAO_HIKARI_TRANSPARENCY,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(KAO_HIKARI[1], KAO_HIKARI[2]),
		Size = UDim2.fromOffset(KAO_HIKARI[3], KAO_HIKARI[4]),
		Active = false,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		Ui.create("UIGradient", { Transparency = HudIsho.sequence({ { 0, 1 }, { 0.5, 0 }, { 1, 1 } }) }),
	}) :: Frame
	local kaoImage = Ui.create("ImageLabel", {
		Name = "Image",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(H.KaoSize, H.KaoSize),
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 2,
		Active = false,
	}) :: ImageLabel
	remember(kaoFades, kaoHikari, "BackgroundTransparency")
	remember(kaoFades, kaoImage, "ImageTransparency")
	local kao = Ui.create("Frame", {
		Name = "Kao",
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Size = UDim2.fromOffset(H.KaoSize, H.Takasa),
		ZIndex = 4,
		Active = false,
	}, { kaoHikari, kaoImage }) :: Frame

	local scale = Ui.create("UIScale", { Name = "Scale" }) :: UIScale
	local root = Ui.create("Frame", {
		Name = "Hikei",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(H.Haba, H.Takasa),
		Visible = false,
		Active = false,
	}, { scale, ugoki, kao }) :: Frame
	return {
		root = root,
		scale = scale,
		ugoki = ugoki,
		obiClip = obiClip,
		obi = obi,
		aoSen = aoSen,
		kinSen = kinSen,
		kao = kao,
		kaoImage = kaoImage,
		meiClip = meiClip,
		inFrame = inFrame,
		mei = mei,
		meiKage = meiKage,
		fuda = fuda,
		setsumei = setsumei,
		fades = fades,
		kaoFades = kaoFades,
		setsumeiFades = setsumeiFades,
	}
end

local function measure(text: string, size: number, font: Enum.Font): number
	return TextService:GetTextSize(text, size, font, Vector2.new(8192, 8192)).X
end

-- 帯を置いた位置を見本のピクセルの箱に合わせて並べる（帯の長さ nagasa で横を伸ばす）
local function layoutFushime(g: FushimeGui, okiba: Sumiobi.Okiba)
	local stretch = okiba.nagasa / Sumiobi.OBI_SVG_HABA
	g.root.Size = UDim2.fromOffset(okiba.nagasa, F.Takasa)
	g.katachi.Size = UDim2.fromOffset(okiba.nagasa, F.ObiTakasa)
	for index, kiri in KATACHI do
		local part = g.katachi:FindFirstChild(`Obi{index}`) :: Frame
		part.Position = UDim2.fromOffset(kiri.x * stretch - KIRI_KASANE / 2, kiri.top)
		part.Size = UDim2.fromOffset(kiri.width * stretch + KIRI_KASANE, kiri.bottom - kiri.top)
	end
	local thickness = math.max(KIN_SEN_THICKNESS, SEN_MIN / okiba.scale)
	for index, spec in KIN_SEN do
		-- つなぎ目にすき間が出ないよう、線の長さに太さの分を足す
		local line = g.katachi:FindFirstChild(`KinSen{index}`) :: Frame
		placeSen(line, spec[1], spec[2], spec[3], spec[4], thickness, stretch)
		line.Size += UDim2.fromOffset(thickness, 0)
	end
	for index, spec in USU_SEN do
		placeSen(
			g.katachi:FindFirstChild(`UsuSen{index}`) :: Frame,
			spec[1],
			spec[2],
			spec[3],
			spec[4],
			spec[5],
			stretch
		)
	end
	for index, spec in TSUBU do
		local dot = g.katachi:FindFirstChild(`Tsubu{index}`) :: Frame
		dot.Position = UDim2.fromOffset(spec[1] * stretch, spec[2])
	end
	g.mojiWaku.Size = UDim2.fromOffset(okiba.nagasa, F.Takasa)
	g.mojiWaku.Position = UDim2.fromOffset(okiba.nagasa / 2, F.Takasa / 2)
	g.shibuki.Position = UDim2.fromOffset(okiba.nagasa / 2 + SHIBUKI_ZURE, F.Takasa / 2 + SHIBUKI_ZURE)
end

-- 説明の幅と、折り返した説明の高さを測る（Sumiobi.setsumeiOkiOf・touchHikeiOkibaOf に渡す）
local function setsumeiHabaOf(bun: string, s: number): number
	return measure(bun, s, Ui.Font.Bold)
end

local function setsumeiTakasaOf(bun: string, s: number, haba: number): number
	return TextService:GetTextSize(bun, s, Ui.Font.Bold, Vector2.new(haba, 8192)).Y
end

-- タッチの配置（okibaAt と同じ判定。Ui.touchLayout の active。操作ボタンを出している間と、画面が小さい人の戦闘の画面。
-- 後者は操作ボタンを出していないが、配置は同じなので操作ボタンの範囲を避けたままにする。#222 の PM判断 2026-12-03）なら、
-- その配置の結果。PC の配置は nil
local function touchPlacement()
	local layout = Ui.touchLayout()
	return if layout.active then layout.placement else nil
end

-- 置き場所 okiba の秘計の帯の説明 text の置き方（okibaAt と同じ材料から。今出している会話の枠も避ける）。操作ボタンを
-- 出している配置だけ、ButtonAida と上へ寄せる決まりを使う（Sumiobi.touchSetsumeiOkiOf）。操作ボタンの無い PC の配置は、
-- 下へだけ伸ばす
local function setsumeiOkiOf(okiba: Sumiobi.Okiba, text: string): Sumiobi.SetsumeiOki
	local placement = touchPlacement()
	if placement then
		return Sumiobi.touchSetsumeiOkiOf(text, okiba, placement, Ui.kaiwaWaku(), setsumeiHabaOf, setsumeiTakasaOf)
	end
	local size = Ui.realSafeAreaSize()
	local hikeiCount = #Hikei.decodeList(player:GetAttribute(Hikei.MOCHIKOMI_ATTRIBUTE))
	local yochi, yochiUe = Sumiobi.pcNobiYochiOf(okiba, size.X, size.Y, hikeiCount, Ui.kaiwaWaku())
	return Sumiobi.setsumeiOkiOf(text, okiba.nagasa, okiba.scale, setsumeiHabaOf, setsumeiTakasaOf, yochi, yochiUe)
end

-- 間の計算の結果を書く（操作ボタンを出している配置だけ。ほかは消す）。nobi と ue は帯を伸ばした高さと上へ寄せた高さ
local function recordAida(okiba: Sumiobi.Okiba, nobi: number, ue: number)
	local s = screen
	if not s then
		return
	end
	local placement = touchPlacement()
	if not placement then
		s:SetAttribute("SaigoHani", nil)
		s:SetAttribute("SaigoShitaBuhin", nil)
		s:SetAttribute("SaigoShitaAida", nil)
		return
	end
	local hani = Sumiobi.nobiObiOf(okiba, nobi, ue)
	local name, aida = Sumiobi.touchShitaOf(okiba, placement, Ui.kaiwaWaku(), nobi, ue)
	s:SetAttribute("SaigoHani", Rect.new(hani.x, hani.y, hani.x + hani.width, hani.y + hani.height))
	s:SetAttribute("SaigoShitaBuhin", name or "")
	s:SetAttribute("SaigoShitaAida", if aida then math.round(aida * 100) / 100 else nil)
end

-- 秘計の帯を並べる。名前の段の切り抜きの幅と、帯を伸ばした高さ（見本のピクセル。説明を折り返さなければ 0）と、そのうち上へ
-- 伸ばした分を返す
local function layoutHikei(g: HikeiGui, okiba: Sumiobi.Okiba, moji: Sumiobi.HikeiMoji): (number, number, number)
	local nagasa = okiba.nagasa
	local hitoPx = 1 / okiba.scale
	g.root.Size = UDim2.fromOffset(nagasa, H.Takasa)
	g.obi.Position = UDim2.fromOffset(0, 0)
	g.aoSen.Size = UDim2.fromOffset(nagasa, math.max(AO_SEN_THICKNESS, hitoPx))
	g.aoSen.Position = UDim2.fromOffset(0, AO_SEN_Y)
	g.kinSen.Size = UDim2.fromOffset(nagasa, math.max(KIN_SEN_THICKNESS2, hitoPx))
	g.mei.Text = moji.mei
	g.meiKage.Text = moji.mei
	-- 印・名前・札の並びと、印と札の縁を切らない切り抜き（Sumiobi.meiDanOf）
	local meiHaba = measure(moji.mei, H.MeiSize, Ui.Font.Heavy) + RINKAKU * 2
	local fuda = moji.fuda
	local fudaHaba = if fuda then measure(fuda, H.FudaSize, Ui.Font.Heavy) + FUDA_YOKO * 2 else nil
	local dan = Sumiobi.meiDanOf(meiHaba, fudaHaba, okiba.scale)
	g.inFrame.Position = UDim2.fromOffset(dan.inX, (H.MeiTakasa - H.InTakasa) / 2)
	-- 印の幅は今の言語の文の幅（Sumiobi.inHabaOf。#392。名前と札はその右から。dan.meiX）
	g.inFrame.Size = UDim2.fromOffset(Sumiobi.inHabaOf(), H.InTakasa)
	g.mei.Position = UDim2.fromOffset(dan.meiX, 0)
	g.mei.Size = UDim2.fromOffset(meiHaba, H.MeiTakasa)
	g.meiKage.Position = UDim2.fromOffset(dan.meiX, KAGE_Y)
	g.meiKage.Size = g.mei.Size
	g.fuda.Visible = fuda ~= nil
	local fudaX = dan.fudaX
	if fuda and fudaHaba and fudaX then
		local fudaHeight = H.FudaSize + FUDA_TATE * 2
		g.fuda.Text = fuda
		g.fuda.Size = UDim2.fromOffset(fudaHaba, fudaHeight)
		g.fuda.Position = UDim2.fromOffset(fudaX, H.MeiTakasa - H.FudaShita - fudaHeight)
	end
	-- 説明。1行に入らない狭い画面では折り返し、帯と下の金の線を下へ伸ばして中に入れる（Sumiobi.setsumeiOkiOf）。真下の押す
	-- ボタンやほかの部品との間（ButtonAida）が足りない画面では、足りない分だけ帯・名前の段・説明を上へ寄せる（顔は動かさない）。
	-- それでも入らなければ伸ばさず、今までどおり1行で末尾を省く
	local oki = setsumeiOkiOf(okiba, moji.setsumei)
	g.obiClip.Position = UDim2.fromOffset(0, H.ObiUe - oki.ue)
	g.meiClip.Position = UDim2.fromOffset(H.MeiX + dan.kiriX, H.MeiY - oki.ue)
	g.setsumei.Position = UDim2.fromOffset(H.MeiX, H.SetsumeiY - oki.ue)
	g.setsumei.Text = moji.setsumei
	g.setsumei.TextSize = oki.size
	g.setsumei.TextWrapped = oki.orikaeshi
	g.setsumei.TextYAlignment = if oki.orikaeshi then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center
	-- 折り返した説明の欄は、帯の下端まで取っておく（縮めた描画で行の高さが端数だけ増えても、2行目を切らない）
	g.setsumei.Size = UDim2.fromOffset(oki.box, oki.takasa + (if oki.orikaeshi then H.SetsumeiShita else 0))
	g.obi.Size = UDim2.fromOffset(nagasa, H.ObiTakasa + oki.nobi)
	g.kinSen.Position = UDim2.fromOffset(0, KIN_SEN_Y + oki.nobi)
	-- 帯の下端を伸ばす前より上げた画面（上へ寄せた高さが伸ばした高さを超える）は、顔の下もその分だけ切り、帯の下へ出さない
	g.kao.Size = UDim2.fromOffset(H.KaoSize, H.Takasa - math.max(oki.ue - oki.nobi, 0))
	local s = screen
	if s then
		s:SetAttribute("SaigoSetsumeiGyo", math.max(math.round(oki.takasa / oki.size), 1))
		s:SetAttribute("SaigoNobi", math.round(oki.nobi * okiba.scale * 10) / 10)
		s:SetAttribute("SaigoNobiUe", math.round(oki.ue * okiba.scale * 10) / 10)
		s:SetAttribute("SaigoSetsumeiHabuku", oki.habuku)
	end
	recordAida(okiba, oki.nobi, oki.ue)
	return dan.kiriHaba, oki.nobi, oki.ue
end

local function getScreen(): ScreenGui
	return screen :: ScreenGui
end

local function anyPlaying(): boolean
	return next(plays) ~= nil
end

-- 帯を消して、出していた秒数と打ち切ったかを書く
local function finish(shurui: Sumiobi.Shurui, now: number)
	local play = plays[shurui]
	if not play then
		return
	end
	plays[shurui] = nil
	local root = if shurui == "Fushime" then (fushimeGui :: FushimeGui).root else (hikeiGui :: HikeiGui).root
	root.Visible = false
	local s = getScreen()
	s:SetAttribute("SaigoMietaByo", math.round((now - play.startedAt) * 100) / 100)
	s:SetAttribute("SaigoUchikiri", play.kirisuteAt ~= nil)
	if shurui == "Hikei" then
		s:SetAttribute("HaichiMachi", false)
	end
	s:SetAttribute("Mieru", anyPlaying())
end

-- 出している秘計の帯を、今の配置で置き直す（下で決める。step が、出している間にタッチの配置が変わったときに呼ぶ）
local hikeiOkikae: ((Play) -> ())? = nil

-- タッチの配置（Ui.touchLayout の表。変わるたびに新しい表になる）が最後に変わった時刻を覚え、時刻 now に、配置が整うのを
-- 待っている間かを返す（Sumiobi.haichiMachiOf）。帯を出していない間に変わった分も数える（start が変わるたびに呼ぶ）
local mitaHaichi: any? = nil
local haichiKawattaAt: number? = nil
local function haichiMatsu(now: number): boolean
	local haichi = Ui.touchLayout()
	if haichi ~= mitaHaichi then
		if mitaHaichi ~= nil then
			haichiKawattaAt = now
		end
		mitaHaichi = haichi
	end
	local kawattaAt = haichiKawattaAt
	return Sumiobi.haichiMachiOf(if kawattaAt then now - kawattaAt else nil)
end

-- 出している帯の見え方を、時刻 now に合わせる。消えきった帯は隠す
local function step(now: number)
	for shurui, play in plays do
		local t = now - play.startedAt
		local wari = if play.kirisuteAt then Sumiobi.uchikiriOf(now - play.kirisuteAt) else 1
		if shurui == "Fushime" then
			local g = fushimeGui :: FushimeGui
			local jotai = Sumiobi.fushimeJotaiOf(t, play.hold, play.keigen)
			if not jotai.mieru or wari <= 0 then
				finish(shurui, now)
				continue
			end
			local okiba = play.okiba
			g.root.Position = UDim2.fromOffset(okiba.x, okiba.y + jotai.zureY * okiba.scale)
			g.obiClip.Size = UDim2.fromOffset(okiba.nagasa * jotai.obi, F.ObiTakasa)
			g.mojiClip.Size = UDim2.fromOffset(okiba.nagasa * jotai.moji, F.Takasa)
			g.mojiScale.Scale = jotai.mojiScale
			applyKoi(g.fades, jotai.koi * wari)
			g.shibuki.Visible = jotai.shibuki > 0
			g.shibukiScale.Scale = jotai.shibukiScale
			applyKoi(g.shibukiFades, jotai.shibuki * wari)
		else
			local g = hikeiGui :: HikeiGui
			local tsunagi = play.tsunagi
			local jotai = if tsunagi
				then HikeiHakka.tsunagiJotaiOf(t, play.hold, tsunagi)
				else Sumiobi.hikeiJotaiOf(t, play.hold)
			if not jotai.mieru or wari <= 0 then
				finish(shurui, now)
				continue
			end
			-- 操作ボタンを出している配置では、消え際に右へ動かさず、その場で薄れて消す（帯の右のガードなどに掛からない。
			-- #144 の PM判断 2026-11-13 13:47）。毎フレーム今の配置で決めるので、出している間に操作ボタンが出たら（キーボード
			-- からタッチへの切り替え）、その場へ戻る。操作ボタンの無い PC の配置は今までどおり右へ流す
			local haichi = Ui.touchLayout()
			local yokoNashi = haichi.active and haichi.placement ~= nil
			if yokoNashi then
				jotai = Sumiobi.hikeiYokoNashiOf(jotai)
			end
			if yokoNashi ~= play.yokoNashi then
				play.yokoNashi = yokoNashi
				getScreen():SetAttribute("SaigoYokoNashi", yokoNashi)
			end
			-- 出している間にタッチの配置が変わったら（操作ボタンが出た・消えた、画面の大きさや端末の判断が変わった）、帯を
			-- 今の配置の置き場所へ置き直す（前の置き場所のままだと、動いた秘計の枚や操作ボタンに掛かる。置けなければ
			-- 打ち切って薄く消す）。切り替えの途中の仮の配置には置かず、整うまで隠して待つ（haichiMatsu）
			local miseru = 1
			if haichiMatsu(now) then
				play.haichiMachi = true
			elseif play.haichiMachi then
				play.haichiMachi = nil
				if not play.kirisuteAt and hikeiOkikae then
					hikeiOkikae(play)
				end
			end
			if play.haichiMachi then
				miseru = 0
			end
			if (play.haichiMachi == true) ~= (getScreen():GetAttribute("HaichiMachi") == true) then
				getScreen():SetAttribute("HaichiMachi", play.haichiMachi == true)
			end
			g.ugoki.Position = UDim2.fromOffset(jotai.zureX, 0)
			g.obiClip.Size = UDim2.fromOffset(play.okiba.nagasa * jotai.obi, H.ObiTakasa + play.nobi)
			g.meiClip.Size = UDim2.fromOffset(play.meiHaba * jotai.mei, H.MeiTakasa)
			g.kao.Position = UDim2.fromOffset(H.KaoX + jotai.kaoX, 0)
			applyKoi(g.fades, jotai.koi * wari * miseru)
			applyKoi(g.kaoFades, jotai.kao * wari * miseru)
			applyKoi(g.setsumeiFades, jotai.setsumei * jotai.koi * wari * miseru)
		end
	end
	if not anyPlaying() and connection then
		connection:Disconnect()
		connection = nil
	end
end

local function ensureStepping()
	if connection then
		return
	end
	connection = RunService.Heartbeat:Connect(function()
		step(os.clock())
	end)
end

-- 会話の枠の範囲が kaiwa のとき（出していなければ nil）の帯の置き場所（タッチの配置は配置の結果から、PC は安全な範囲の実際の
-- 大きさと秘計の枚の数から）。置けなければ nil
local function okibaAt(shurui: Sumiobi.Shurui, kaku: number?, kaiwa: Sumiobi.Rect?): Sumiobi.Okiba?
	local layout = Ui.touchLayout()
	local placement = layout.placement
	if layout.active and placement then
		return Sumiobi.touchOkibaOf(shurui, placement, kaku, kaiwa)
	end
	local size = Ui.realSafeAreaSize()
	local hikeiCount = #Hikei.decodeList(player:GetAttribute(Hikei.MOCHIKOMI_ATTRIBUTE))
	return Sumiobi.pcOkibaOf(shurui, size.X, size.Y, hikeiCount, kaku, kaiwa)
end

-- 帯の範囲・大きい文字の大きさ・倍率と、会話の枠を避けて下へ寄った高さを書く
local function recordOkiba(shurui: Sumiobi.Shurui, okiba: Sumiobi.Okiba, kaku: number?)
	local s = getScreen()
	local obi = Sumiobi.obiOf(shurui, okiba)
	local moto = if Ui.kaiwaWaku() then okibaAt(shurui, kaku, nil) else nil
	s:SetAttribute("SaigoObi", Rect.new(obi.x, obi.y, obi.x + obi.width, obi.y + obi.height))
	s:SetAttribute("SaigoMojiSize", math.round(Sumiobi.mojiSizeOf(shurui) * okiba.scale * 10) / 10)
	s:SetAttribute("SaigoScale", math.round(okiba.scale * 1000) / 1000)
	s:SetAttribute("SaigoKaiwaOshi", if moto then math.round(Sumiobi.kaiwaOshiOf(shurui, okiba, moto)) else 0)
end

-- 出し始めたことを書く（回数は最後に書く。その変化を見張れば、ほかの値はもう書けている）。kaku は節目の格（秘計は nil）
local function record(
	shurui: Sumiobi.Shurui,
	okiba: Sumiobi.Okiba,
	kaku: number?,
	moji: string,
	fuda: string?,
	setsumei: string?,
	kao: boolean,
	keigen: boolean,
	total: number,
	hakka: string?,
	tsunagi: boolean?
)
	local s = getScreen()
	s:SetAttribute("SaigoHakka", hakka or "")
	s:SetAttribute("SaigoTsunagi", tsunagi == true)
	s:SetAttribute("SaigoShurui", shurui)
	s:SetAttribute("SaigoMoji", moji)
	s:SetAttribute("SaigoFuda", fuda or "")
	s:SetAttribute("SaigoSetsumei", setsumei or "")
	s:SetAttribute("SaigoKao", kao)
	s:SetAttribute("SaigoKeigen", keigen)
	s:SetAttribute("SaigoByo", total)
	recordOkiba(shurui, okiba, kaku)
	s:SetAttribute("SaigoMietaByo", nil)
	s:SetAttribute("SaigoUchikiri", nil)
	s:SetAttribute("Mieru", true)
	kaisu += 1
	s:SetAttribute("Kaisu", kaisu)
end

-- 今の画面での帯の置き場所。画面の上部の会話の枠を出している間は、枠を避けた置き場所（枠の下へ寄る）。置けなければ nil
function SumiobiHyoji.okibaOf(shurui: Sumiobi.Shurui, kaku: number?): Sumiobi.Okiba?
	return okibaAt(shurui, kaku, Ui.kaiwaWaku())
end

-- 今の画面での、説明 setsumei を出す秘計の帯の置き場所。操作ボタンを出している配置では、いつもの置き場所で全文が入らない
-- 画面（会話の枠 4 行と通常攻撃に挟まれる画面など）だけ、全文が入る置き場所を選び直す（Sumiobi.touchHikeiOkibaOf。#144 の
-- PM判断 2026-11-13 13:47）。操作ボタンの無い PC の配置は、いつもの置き場所。置けなければ nil
local function hikeiOkibaOf(setsumei: string): Sumiobi.Okiba?
	local placement = touchPlacement()
	if placement then
		return Sumiobi.touchHikeiOkibaOf(setsumei, placement, Ui.kaiwaWaku(), setsumeiHabaOf, setsumeiTakasaOf)
	end
	return SumiobiHyoji.okibaOf("Hikei")
end

-- 出している秘計の帯を、今の配置（操作ボタンを出しているか）の置き場所へ置き直す（見え方の時刻は進めたまま。出した回数は
-- 増やさない。置き直した回数は HaichiOkinaoshiKaisu）。置けなければ打ち切る
local haichiOkinaoshiKaisu = 0
hikeiOkikae = function(play: Play)
	local g = hikeiGui
	local moji = play.moji
	if not g or not moji then
		return
	end
	local okiba = hikeiOkibaOf(moji.setsumei)
	if not okiba then
		DaiEnshutsuKanri.uchikiru("Hikei")
		return
	end
	play.okiba = okiba
	play.meiHaba, play.nobi, play.ue = layoutHikei(g, okiba, moji)
	g.root.Position = UDim2.fromOffset(okiba.x, okiba.y)
	g.scale.Scale = okiba.scale
	recordOkiba("Hikei", okiba, nil)
	haichiOkinaoshiKaisu += 1
	getScreen():SetAttribute("HaichiOkinaoshiKaisu", haichiOkinaoshiKaisu)
end

-- 出している帯に、後から出た・伸びた会話の枠が掛かったら、枠を避けた置き場所へ置き直す（見え方の時刻は進めたまま。出した回数は
-- 増やさない）。置けなければ大演出を打ち切る（薄く消す。節目の文は出し直さない）。枠に掛からない帯は動かさない
local function okinaosu()
	local kaiwa = Ui.kaiwaWaku()
	for shurui, play in plays do
		-- 伸ばした帯で確かめるのは、操作ボタンを出している配置だけ（操作ボタンの無い PC の配置は 2026-11-12 のまま、伸ばす前の帯）
		local nobi = if Ui.touchLayout().active then play.nobi else nil
		if play.kirisuteAt or not Sumiobi.kaiwaKakaruOf(shurui, play.okiba, kaiwa, nobi, play.ue) then
			continue
		end
		-- タッチの配置が整うのを待っている間の秘計の帯は、ここで仮の配置へ置き直さない（置けずに打ち切らない）。整ったら
		-- step が会話の枠も見て置き直す
		if shurui == "Hikei" and haichiMatsu(os.clock()) then
			play.haichiMachi = true
			continue
		end
		local moji = play.moji
		local okiba = if shurui == "Hikei" and moji
			then hikeiOkibaOf(moji.setsumei)
			else SumiobiHyoji.okibaOf(shurui, play.kaku)
		if not okiba then
			DaiEnshutsuKanri.uchikiru(shurui)
			continue
		end
		play.okiba = okiba
		if shurui == "Fushime" then
			local g = fushimeGui :: FushimeGui
			layoutFushime(g, okiba)
			g.scale.Scale = okiba.scale
		else
			local g = hikeiGui :: HikeiGui
			if moji then
				play.meiHaba, play.nobi, play.ue = layoutHikei(g, okiba, moji)
			end
			g.root.Position = UDim2.fromOffset(okiba.x, okiba.y)
			g.scale.Scale = okiba.scale
		end
		recordOkiba(shurui, okiba, play.kaku)
		okinaoshiKaisu += 1
		getScreen():SetAttribute("OkinaoshiKaisu", okinaoshiKaisu)
	end
	if anyPlaying() then
		step(os.clock())
	end
end

-- 節目の帯を出す（text は大見出しの文、kaku は格、keigen は演出の軽減の間か）。置けなければ出さずに false
function SumiobiHyoji.fushime(text: string, kaku: number, keigen: boolean): boolean
	local g = fushimeGui
	local okiba = SumiobiHyoji.okibaOf("Fushime", kaku)
	if not g or not okiba then
		return false
	end
	local hold, total = Sumiobi.jikanOf("Fushime", kaku)
	g.midashi.Text = text
	g.kage.Text = text
	layoutFushime(g, okiba)
	g.root.Position = UDim2.fromOffset(okiba.x, okiba.y)
	g.scale.Scale = okiba.scale
	g.obiClip.Size = UDim2.fromOffset(0, F.ObiTakasa)
	g.mojiClip.Size = UDim2.fromOffset(0, F.Takasa)
	applyKoi(g.fades, 0)
	applyKoi(g.shibukiFades, 0)
	g.root.Visible = true
	plays.Fushime = {
		shurui = "Fushime",
		okiba = okiba,
		kaku = kaku,
		meiHaba = 0,
		nobi = 0,
		ue = 0,
		startedAt = os.clock(),
		hold = hold,
		total = total,
		keigen = keigen,
	}
	record("Fushime", okiba, kaku, text, nil, nil, false, keigen, total)
	step(os.clock())
	ensureStepping()
	return true
end

-- 自分の秘計 id の帯を出す。消えきるまでの秒数を返す（置けなければ出さずに nil）
function SumiobiHyoji.hikei(id: string): number?
	local g = hikeiGui
	local moji = Sumiobi.hikeiMojiOf(id)
	local okiba = if moji then hikeiOkibaOf(moji.setsumei) else nil
	if not g or not moji or not okiba then
		return nil
	end
	local hold, total = Sumiobi.jikanOf("Hikei")
	local rowWidth, nobi, ue = layoutHikei(g, okiba, moji)
	local image = Sumiobi.kaoOf(player:GetAttribute("CharacterId"))
	g.kaoImage.Image = image or ""
	g.kao.Visible = image ~= nil
	g.root.Position = UDim2.fromOffset(okiba.x, okiba.y)
	g.scale.Scale = okiba.scale
	g.obiClip.Size = UDim2.fromOffset(0, H.ObiTakasa + nobi)
	g.meiClip.Size = UDim2.fromOffset(0, H.MeiTakasa)
	applyKoi(g.fades, 0)
	applyKoi(g.kaoFades, 0)
	applyKoi(g.setsumeiFades, 0)
	g.root.Visible = true
	plays.Hikei = {
		shurui = "Hikei",
		okiba = okiba,
		moji = moji,
		meiHaba = rowWidth,
		nobi = nobi,
		ue = ue,
		startedAt = os.clock(),
		hold = hold,
		total = total,
		keigen = false,
	}
	record("Hikei", okiba, nil, moji.mei, moji.fuda, moji.setsumei, image ~= nil, false, total)
	step(os.clock())
	ensureStepping()
	return total
end

-- 遅れて効く秘計の実発火（伏兵の奇襲・爆破罠の爆発。#182 の PM判断 2026-10-22 18:47）の帯を出す。kind は実発火の種類、moji は
-- 帯に出す文（HikeiHakka.mojiOf）。顔は操作キャラクター（設置した本人）。自分の秘計の帯を薄れ始める前まで出していれば（打ち切って
-- いなければ）、2枚目を重ねず、帯と顔はそのまま名前の段と説明だけを替えて左から出し直し、出しておく秒数を替えた時から数え直す
-- （つなぎ。HikeiHakka.tsunagiJotaiOf）。出していなければ、自分の秘計の帯と同じ見え方で出す。今から消えきるまでの秒数と、つないだ
-- なら設置の帯を出し始めてからの秒を返す（置けなければ出さずに nil）
function SumiobiHyoji.hakka(kind: string, moji: Sumiobi.HikeiMoji): (number?, number?)
	local g = hikeiGui
	if not g then
		return nil, nil
	end
	local hold, total = Sumiobi.jikanOf("Hikei")
	local now = os.clock()
	local play = plays.Hikei
	if play and not play.kirisuteAt and HikeiHakka.tsunaguOf(now - play.startedAt, play.hold) then
		local elapsed = now - play.startedAt
		-- 替える文が今の置き場所に全文入らなければ（操作ボタンを出している配置だけ）、全文が入る置き場所へ移す
		if touchPlacement() and setsumeiOkiOf(play.okiba, moji.setsumei).habuku then
			local erabi = hikeiOkibaOf(moji.setsumei)
			if erabi then
				play.okiba = erabi
				g.root.Position = UDim2.fromOffset(erabi.x, erabi.y)
				g.scale.Scale = erabi.scale
			end
		end
		play.meiHaba, play.nobi, play.ue = layoutHikei(g, play.okiba, moji)
		play.moji = moji
		play.tsunagi = elapsed
		play.hold = elapsed + hold
		play.total = elapsed + total
		record(
			"Hikei",
			play.okiba,
			nil,
			moji.mei,
			moji.fuda,
			moji.setsumei,
			g.kao.Visible,
			false,
			play.total,
			kind,
			true
		)
		step(now)
		return total, elapsed
	end
	local okiba = hikeiOkibaOf(moji.setsumei)
	if not okiba then
		return nil, nil
	end
	local rowWidth, nobi, ue = layoutHikei(g, okiba, moji)
	local image = Sumiobi.kaoOf(player:GetAttribute("CharacterId"))
	g.kaoImage.Image = image or ""
	g.kao.Visible = image ~= nil
	g.root.Position = UDim2.fromOffset(okiba.x, okiba.y)
	g.scale.Scale = okiba.scale
	g.obiClip.Size = UDim2.fromOffset(0, H.ObiTakasa + nobi)
	g.meiClip.Size = UDim2.fromOffset(0, H.MeiTakasa)
	applyKoi(g.fades, 0)
	applyKoi(g.kaoFades, 0)
	applyKoi(g.setsumeiFades, 0)
	g.root.Visible = true
	plays.Hikei = {
		shurui = "Hikei",
		okiba = okiba,
		moji = moji,
		meiHaba = rowWidth,
		nobi = nobi,
		ue = ue,
		startedAt = now,
		hold = hold,
		total = total,
		keigen = false,
		tsunagi = nil,
	}
	record("Hikei", okiba, nil, moji.mei, moji.fuda, moji.setsumei, image ~= nil, false, total, kind, false)
	step(os.clock())
	ensureStepping()
	return total, nil
end

-- 出している帯を打ち切る（上の大演出か危機が始まった）。その時の見え方から短く薄くして消す
function SumiobiHyoji.uchikiri(shurui: Sumiobi.Shurui)
	local play = plays[shurui]
	if not play or play.kirisuteAt then
		return
	end
	play.kirisuteAt = os.clock()
	uchikiriKaisu += 1
	getScreen():SetAttribute("UchikiriKaisu", uchikiriKaisu)
end

-- 出している帯をすぐ隠す（戦闘の外に出た・配置を替えたなど）。shurui を省くと両方
function SumiobiHyoji.tomeru(shurui: Sumiobi.Shurui?)
	local now = os.clock()
	for _, each in { "Fushime", "Hikei" } :: { Sumiobi.Shurui } do
		if shurui == nil or shurui == each then
			finish(each, now)
		end
	end
	if not anyPlaying() and connection then
		connection:Disconnect()
		connection = nil
	end
end

-- 出している帯の種類があるか
function SumiobiHyoji.isPlaying(shurui: Sumiobi.Shurui): boolean
	return plays[shurui] ~= nil
end

function SumiobiHyoji.start()
	if screen then
		return
	end
	local fushime = buildFushime()
	local hikei = buildHikei()
	fushimeGui = fushime
	hikeiGui = hikei
	local created = Ui.screenGui("Sumiobi", Ui.Layer.Sumiobi, { fushime.root, hikei.root })
	created:SetAttribute("Kaisu", 0)
	created:SetAttribute("UchikiriKaisu", 0)
	created:SetAttribute("OkinaoshiKaisu", 0)
	created:SetAttribute("HaichiOkinaoshiKaisu", 0)
	created:SetAttribute("HaichiMachi", false)
	created:SetAttribute("Mieru", false)
	screen = created
	-- 帯を出していない間に変わったタッチの配置も覚える（次の帯を、ずっと前の切り替えのせいで隠して待たせない）
	haichiMatsu(os.clock())
	Ui.onTouchLayoutChanged(function()
		haichiMatsu(os.clock())
	end)
	-- 操作キャラクターの顔の画像を先に読み込んでおく（初めて出す帯で顔が読み込み待ちで欠けないように）
	local function preloadKao()
		local image = Sumiobi.kaoOf(player:GetAttribute("CharacterId"))
		if not image or plays.Hikei then
			return
		end
		hikei.kaoImage.Image = image
		task.spawn(function()
			pcall(function()
				ContentProvider:PreloadAsync({ hikei.kaoImage })
			end)
		end)
	end
	player:GetAttributeChangedSignal("CharacterId"):Connect(preloadKao)
	preloadKao()
	DaiEnshutsuKanri.onUchikiri("Fushime", function()
		SumiobiHyoji.uchikiri("Fushime")
	end)
	DaiEnshutsuKanri.onUchikiri("Hikei", function()
		SumiobiHyoji.uchikiri("Hikei")
	end)
	Ui.onKaiwaWakuChanged(okinaosu)
end

return SumiobiHyoji
