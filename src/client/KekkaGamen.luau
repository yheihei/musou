--!strict
-- 結果の画面の見た目（#636 の PM判断 2026-12-25）。墨の地の左に、勝敗・撃破数・敵将と時間と傷・評価の印・仲間の撃破数・開放した
-- 戦の絵札を、右に使った人物の立ち絵を置き、順に出す。出撃前の画面（Selection/MakiKit）の墨と金と明朝と、右上の撃破数
-- （GekihaHyoji）の字の家族で組む。届き方・押し方・飛ばす入力は ResultController、並びと時刻は
-- ReplicatedStorage.Shared.KekkaNarabi、値は Config.luau の Kekka 節、評価の判定はサーバー（ReplicatedStorage.Shared.Hyoka）。
--
-- - 今の姿は、始めてからの秒（ima）だけで決める（egaku）。言語や画面の大きさが変わった時は同じ ima で書き直すので、数え上げが
--   二度流れない
-- - 演出の軽減（GekihaEnshutsu.isKeigen）の間は、順に出さず、終わりの姿をすぐ出す（動き・光・揺れなし）
-- - 音（#638）は、同じ ima が KekkaNarabi.otoOf の時刻に来た時に鳴らす。残りをまとめて出した時（飛ばした・演出の軽減）は、数え上げの
--   音を止め、残りの中のいちばん大事な 1 つ（MATOME_OTO）だけを鳴らす
-- - 立ち絵は公式原画の透過版（KaoGraphic.tachieOf）をそのまま置き、地は原画の地の色（KaoGraphic.jiOf）。胸から下の絵の切れ目は
--   下から上がる墨で隠す。敗北は、右の面の上に墨を重ねて沈める
-- - 確認用に、ScreenGui の Attribute で読める。Nagashi は始めから流した回数、Dan は今の段、Tobashita は残りを飛ばしたか、
--   Hyoka は出した印（S・A・B・C。出さなければ無し）、Kata と Bairitsu は配置の型と倍率

local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")

local Config = require(ReplicatedStorage.Shared.Config)
local GekihaEnshutsu = require(ReplicatedStorage.Shared.GekihaEnshutsu)
local KaoGraphic = require(ReplicatedStorage.Shared.KaoGraphic)
local KekkaNarabi = require(ReplicatedStorage.Shared.KekkaNarabi)
local Moji = require(ReplicatedStorage.Shared.Moji)
local MojiOsame = require(ReplicatedStorage.Shared.MojiOsame)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local ResultMessage = require(ReplicatedStorage.Shared.ResultMessage)
local SentakuMaki = require(ReplicatedStorage.Shared.SentakuMaki)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Stages = require(ReplicatedStorage.Shared.Stages)
local HudIsho = require(script.Parent.HudIsho)
local MakiKit = require(script.Parent.Selection.MakiKit)
local StageEyecatch = require(script.Parent.Selection.StageEyecatch)
local Ui = require(script.Parent.Ui)

local KekkaGamen = {}

local IRO = MakiKit.IRO
local SHIRO = Color3.new(1, 1, 1)
local K = Config.Kekka
local J = K.Jikan
-- 数え上げの音（長いので、途中で止められる鳴らし方にする）と、残りをまとめて出した時に鳴らす音の候補（先にあるほうを 1 つ）
local KAZOE_OTO = "KekkaKazoe"
local MATOME_OTO = { "KekkaHanko", "KekkaTome" }
local susumi = KekkaNarabi.susumi

-- 評価の印の字（英語の表示でも同じ字）と、印の一辺に対する字の大きさ（欧文の大文字は字の枠より小さいので、1 より大きい）、
-- 字を上げる分（欧文は枠の中で下に寄る）、傾き（度）
local HANKO_JI: { [string]: string } = { S = "S", A = "A", B = "B", C = "C" }
local HANKO_JI_BAI = 1.1
local HANKO_JI_AGE = 0.04
local HANKO_KATAMUKI = -6
-- 印の飛沫。中心からの向き（度）と、散る距離・大きさ（印の一辺に対する割合）
local SHIBUKI = {
	{ 8, 0.86, 0.06 },
	{ 38, 0.74, 0.035 },
	{ 71, 0.8, 0.05 },
	{ 112, 0.7, 0.03 },
	{ 146, 0.88, 0.055 },
	{ 171, 0.72, 0.035 },
	{ 204, 0.84, 0.045 },
	{ 239, 0.72, 0.03 },
	{ 268, 0.82, 0.055 },
	{ 301, 0.74, 0.035 },
	{ 332, 0.86, 0.045 },
}
-- 数字の書体と傾き、「撃破」の印の傾き（度）。右上の撃破数（GekihaHyoji）と同じ
local KAZU_FONT = Enum.Font.Bangers
local KAZU_KATAMUKI = -4
local GEKIHA_KATAMUKI = 5
-- 数え上げが着いた時に、数字と同じ形の光が後ろで広がる倍率と、出た時の透け具合
local HIKARI_BAI, HIKARI_TOUMEI = 1.3, 0.25
-- 敷く戦の絵の透け具合。上に字を直に置くので、出撃前の画面（0.8）より薄くし、敗北はさらに沈める
local HAIKEI, HAIKEI_MAKE = 0.88, 0.93
-- 幕の、ぼかした端が左の外から右の外へ走る位置（UIGradient の Offset）
local FUKI_HAJIME, FUKI_OWARI = -0.85, 0.5
-- 人物の面の傾き（度）と、麻の葉の透け具合・1 枚の幅（大きい画面と小さい画面）
local MEN_KATAMUKI = 8
local ASANOHA = 0.9
local ASANOHA_HABA = { Pc = 72, Tab = 44 }
-- 人物の面が現れる秒数と、立ち絵が右から滑り込む秒数・距離（面の幅に対する割合）
local MEN_BYO = 0.2
local TACHIE_BYO = 0.9
local TACHIE_SURI = 0.14
-- 立ち絵の下から上がる墨の高さ（立ち絵の一辺に対する割合）
local SUMI_TAKASA = 0.48
-- 敗北で、右の面に重ねる墨の透け具合
local SHIZUMI = 0.42
-- 絵札の中の絵の拡大（出撃前の画面の札と同じ）、縮んだ札でも題の字を保つ割合、開く端の軸の幅・上下の出っぱり
local FUDA_BAI = 1.28
local FUDA_JI_SAISHO = 0.8
local JIKU_HABA, JIKU_DEPPARI = 7, 4
-- 画面の外まで塗り足す長さ（ピクセル）
local HAMI = 400
-- 1 コマで進める秒の上限（読み込みで止まった後に、演出を飛ばさない）
local KOMA_MAX = 0.1

export type Gamen = {
	screen: ScreenGui,
	-- ロビーへ戻る
	botan: TextButton,
	-- 流している間の入力を受ける、画面全体の覆い
	ooi: TextButton,
	-- 受けた結果を書く。流している途中なら、同じ時刻のまま書き直す。stageId は敷く絵の戦、mihozon は進行を保存できていないか
	kaku: (kekka: RemoteSchema.StageResult, stageId: string?, mihozon: boolean) -> (),
	-- 始めから流す・残りをすぐ出す・途中で止める
	nagasu: () -> (),
	tobasu: () -> (),
	tomeru: () -> (),
	nagareteiru: () -> boolean,
	-- 右下に、リーダーならボタンを、ほかの人なら待ちの文 machi を出す。pending は押した後の待ちか
	tsugi: (leader: boolean, machi: string, pending: boolean) -> (),
	-- 使った人物の立ち絵を先に読み込む
	sakiyomi: (characterId: string) -> (),
}

type Komoku = { frame: Frame, scale: UIScale, na: TextLabel, kazu: TextLabel, key: string, dasu: boolean }
type Gyo = { frame: Frame, kao: ImageLabel, na: TextLabel, kazu: TextLabel, gekihasu: number }
type Fuda = {
	frame: Frame,
	clip: Frame,
	naka: Frame,
	e: ImageLabel,
	ban: TextLabel,
	na: TextLabel,
	jiku: Frame,
	fuchi: MakiKit.Uchiwaku,
	eyecatch: string?,
	haba: number,
	takasa: number,
}

-- 演出を軽減するか（窓口の SetEnshutsuKeigen。Auto なら Roblox の設定のモーションの軽減）
local function isKeigen(): boolean
	local ok, reduced = pcall(function(): any
		return (GuiService :: any).ReducedMotionEnabled
	end)
	local kotei = Players.LocalPlayer:GetAttribute(GekihaEnshutsu.KEIGEN_ATTRIBUTE)
	return GekihaEnshutsu.isKeigen(kotei, ok and reduced == true)
end

-- 数字の文の幅
local function hakaru(text: string, size: number): number
	return TextService:GetTextSize(text, size, KAZU_FONT, Vector2.new(4096, 4096)).X
end

-- 速く動き出し、ゆるやかに止まる進み
local function yurumu(p: number): number
	return 1 - (1 - p) ^ 3
end

-- bai 倍から 1 倍へ縮んで収まる倍率
local function osamaru(bai: number, p: number): number
	return 1 + (bai - 1) * (1 - yurumu(p))
end

-- 左の端の中央を軸に置く（出る時の拡大で、字の左端が動かないように）。軸を左の端にした部品に使う
local function okuHidari(object: GuiObject, r: KekkaNarabi.Rect)
	object.Position = UDim2.fromOffset(r.x, r.y + r.height / 2)
	object.Size = UDim2.fromOffset(r.width, r.height)
end

-- 絵札の番号。出撃前の画面の札と同じ、クランの中の並びの順（並ばないステージは番号なし）
local function banOf(stageId: string): string
	local stage = Stages.get(stageId)
	if stage then
		for index, item in Stages.sentakuOf(stage.clan) do
			if item.id == stageId then
				return tostring(index)
			end
		end
	end
	return ""
end

-- 敵将・時間・傷の 1 つ。名前を上に小さく、数を下に大きく置く
local function buildKomoku(name: string, key: string): Komoku
	local scale: UIScale = Ui.create("UIScale", {})
	local na = MakiKit.mincho({ Name = "Na", TextColor3 = IRO.Usu })
	local kazu = Ui.text({ Name = "Kazu", Font = KAZU_FONT, Text = "" })
	HudIsho.kinMoji(kazu, 2)
	local frame = MakiKit.nuri({
		Name = name,
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundTransparency = 1,
	}, { scale, na, kazu })
	return { frame = frame, scale = scale, na = na, kazu = kazu, key = key, dasu = false }
end

-- 仲間の 1 行。顔・名前・撃破数
local function buildGyo(index: number): Gyo
	local kao: ImageLabel = Ui.create("ImageLabel", { Name = "Kao", BorderSizePixel = 0 })
	local na = Ui.text({ Name = "Na", Font = Ui.Font.Bold, TextTruncate = Enum.TextTruncate.AtEnd, Text = "" })
	local kazu = Ui.text({
		Name = "Gekihasu",
		Font = KAZU_FONT,
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "",
	})
	HudIsho.kinMoji(kazu, 1.5)
	local frame = MakiKit.nuri({
		Name = `Member{index}`,
		BackgroundColor3 = IRO.Fuda,
		BackgroundTransparency = 0.25,
	}, { kao, na, kazu })
	return { frame = frame, kao = kao, na = na, kazu = kazu, gekihasu = 0 }
end

-- 開放した戦の絵札。左の端から、軸を引いて巻物のように開く
local function buildFuda(index: number): Fuda
	local e: ImageLabel = Ui.create("ImageLabel", { Name = "E", BackgroundTransparency = 1 })
	local kage = MakiKit.kage("Kage", false, { { 0, 1 }, { 0.35, 0.85 }, { 1, 0.05 } })
	kage.ZIndex = 2
	local ban = MakiKit.mincho({ Name = "Num", ZIndex = 3, AnchorPoint = Vector2.new(0, 1) })
	local na = MakiKit.mincho({
		Name = "Title",
		ZIndex = 3,
		AnchorPoint = Vector2.new(0, 1),
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Bottom,
	})
	local fuchi = MakiKit.uchiwaku("Fuchi", 4)
	local naka = MakiKit.nuri({ Name = "Naka", BackgroundColor3 = IRO.Fuda }, { e, kage, ban, na, fuchi.frame })
	local clip = MakiKit.nuri({ Name = "Waku", BackgroundTransparency = 1, ClipsDescendants = true }, { naka })
	local jiku = MakiKit.nuri({
		Name = "Jiku",
		ZIndex = 2,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = SHIRO,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 3) }),
		Ui.create("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, IRO.Jiku),
				ColorSequenceKeypoint.new(0.38, IRO.Ito),
				ColorSequenceKeypoint.new(1, IRO.Jiku),
			}),
		}),
	})
	local frame = MakiKit.nuri({ Name = `Stage{index}`, BackgroundTransparency = 1 }, { clip, jiku })
	return {
		frame = frame,
		clip = clip,
		naka = naka,
		e = e,
		ban = ban,
		na = na,
		jiku = jiku,
		fuchi = fuchi,
		eyecatch = nil,
		haba = 0,
		takasa = 0,
	}
end

-- onOwari は、出し終わった時に呼ぶ（tobashita は、途中で残りを飛ばしたか）
function KekkaGamen.build(onOwari: (tobashita: boolean) -> ()): Gamen
	-- 幕。後ろの戦場と HUD を隠し、クリックとタッチを後ろへ通さない
	local haikei: ImageLabel = Ui.create("ImageLabel", {
		Name = "Haikei",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ImageTransparency = 1,
		ScaleType = Enum.ScaleType.Crop,
	})
	local fuki: UIGradient = Ui.create("UIGradient", {
		Name = "Fuki",
		Transparency = HudIsho.sequence({ { 0, 0 }, { 0.5, 0 }, { 0.85, 1 }, { 1, 1 } }),
	})
	local maku: TextButton = Ui.create("TextButton", {
		Name = "Maku",
		AutoButtonColor = false,
		BackgroundColor3 = IRO.Ji,
		BorderSizePixel = 0,
		Selectable = false,
		Text = "",
	}, { fuki, haikei })

	-- 右の、人物の面と立ち絵
	local asa = MakiKit.asanoha(ASANOHA)
	-- 左の端を墨へ溶かす。面・麻の葉・敗北の墨で同じ溶け方にする
	local function tokasu(parent: GuiObject)
		Ui.create("UIGradient", {
			Name = "Tokasu",
			Transparency = HudIsho.sequence({ { 0, 1 }, { 0.12, 0.55 }, { 0.28, 0.05 }, { 0.4, 0 }, { 1, 0 } }),
			Parent = parent,
		})
	end
	tokasu(asa.image)
	local men = MakiKit.nuri({
		Name = "Men",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Rotation = MEN_KATAMUKI,
	}, { asa.image })
	tokasu(men)
	local tachie: ImageLabel = Ui.create("ImageLabel", {
		Name = "Tachie",
		ZIndex = 2,
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = 1,
	})
	local shizumi = MakiKit.nuri({
		Name = "Shizumi",
		ZIndex = 3,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Rotation = MEN_KATAMUKI,
		BackgroundColor3 = IRO.Ji,
		BackgroundTransparency = SHIZUMI,
	})
	tokasu(shizumi)
	local sumi = MakiKit.kage("Sumi", false, { { 0, 1 }, { 0.45, 0.5 }, { 0.88, 0 }, { 1, 0 } })
	sumi.ZIndex = 4
	sumi.BackgroundColor3 = IRO.Ji
	sumi.AnchorPoint = Vector2.new(0, 1)
	local shita = MakiKit.nuri({ Name = "Shita", ZIndex = 4, BackgroundColor3 = IRO.Ji })
	local migi = MakiKit.nuri({
		Name = "Migi",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, { men, tachie, shizumi, sumi, shita })

	-- 左の列
	local midashiScale: UIScale = Ui.create("UIScale", {})
	local midashi = MakiKit.mincho({ Name = "Headline", AnchorPoint = Vector2.new(0, 0.5) })
	local midashiFuchi = HudIsho.kinMoji(midashi, 2.5, IRO.Kin)
	midashiScale.Parent = midashi
	local riyu = Ui.text({ Name = "Reason", Font = Ui.Font.Bold, TextColor3 = IRO.Usu, Text = "" })

	-- 撃破の組（右上の撃破数と同じ字の家族。帯と斜線は付けない）
	local kazuScale: UIScale = Ui.create("UIScale", {})
	local kazu = Ui.text({
		Name = "Gekihasu",
		ZIndex = 2,
		AnchorPoint = Vector2.new(1, 0.5),
		Font = KAZU_FONT,
		Rotation = KAZU_KATAMUKI,
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "0",
	})
	HudIsho.kinMoji(kazu, 2.5)
	kazuScale.Parent = kazu
	local gekihaJi = Ui.text({
		Name = "Label",
		ZIndex = 2,
		Font = Ui.Font.Heavy,
		Rotation = GEKIHA_KATAMUKI,
		TextXAlignment = Enum.TextXAlignment.Center,
		LineHeight = 1,
		MojiKey = "Hud.GekihasuTate",
	})
	HudIsho.rinkaku(gekihaJi, 1.5)
	gekihaJi.BackgroundColor3 = HudIsho.Color.Shu
	gekihaJi.BackgroundTransparency = 0.05
	gekihaJi.BorderSizePixel = 0
	Ui.create("UICorner", { CornerRadius = UDim.new(0, 4), Parent = gekihaJi })
	local hikariScale: UIScale = Ui.create("UIScale", {})
	local hikari = Ui.text({
		Name = "Hikari",
		Font = KAZU_FONT,
		Rotation = KAZU_KATAMUKI,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = HudIsho.Color.Kohaku,
		TextTransparency = 1,
		Text = "",
	})
	hikariScale.Parent = hikari
	local kumiScale: UIScale = Ui.create("UIScale", {})
	local kumi = MakiKit.nuri({
		Name = "Gekiha",
		BackgroundTransparency = 1,
	}, { kumiScale, hikari, kazu, gekihaJi })

	local sho = buildKomoku("Taishosu", "Result.Komoku.Sho")
	local toki = buildKomoku("Elapsed", "Result.Komoku.Toki")
	local kizu = buildKomoku("Hidan", "Result.Komoku.Kizu")
	local komoku = { sho, toki, kizu }

	-- 評価の印。朱の角印に白抜きの 1 字と、捺した時の光と飛沫
	local hankoScale: UIScale = Ui.create("UIScale", {})
	local hankoJi = MakiKit.tate("Ji")
	hankoJi.frame.Position = UDim2.fromScale(0, -HANKO_JI_AGE)
	hankoJi.frame.Size = UDim2.fromScale(1, 1)
	hankoJi.frame.ZIndex = 2
	local hankoWaFuchi = MakiKit.fuchi(4, IRO.Kami)
	local hankoWa = MakiKit.nuri({
		Name = "Wa",
		Position = UDim2.fromScale(0.08, 0.08),
		Size = UDim2.fromScale(0.84, 0.84),
		BackgroundTransparency = 1,
	}, { hankoWaFuchi })
	local hankoHikari = MakiKit.nuri({
		Name = "Hikari",
		ZIndex = 3,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, { Ui.create("UICorner", { CornerRadius = UDim.new(0, 6) }) })
	local hanko = MakiKit.nuri({
		Name = "Hyoka",
		ZIndex = 4,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Rotation = HANKO_KATAMUKI,
		BackgroundColor3 = IRO.Shu,
	}, {
		hankoScale,
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 6) }),
		hankoWa,
		hankoJi.frame,
		hankoHikari,
	})
	local shibuki = MakiKit.nuri({ Name = "Shibuki", ZIndex = 3, BackgroundTransparency = 1 })
	local tsubu: { Frame } = {}
	for index = 1, #SHIBUKI do
		tsubu[index] = MakiKit.nuri({
			Name = `Tsubu{index}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Parent = shibuki,
		}, { Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	end

	local dai = Ui.text({
		Name = "UnlockedTitle",
		Font = Ui.Font.Bold,
		TextColor3 = IRO.Usu,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = "",
	})
	local gyoList: { Gyo } = {}
	local fudaList: { Fuda } = {}
	local retsuScale: UIScale = Ui.create("UIScale", {})
	local retsu = MakiKit.nuri({
		Name = "Retsu",
		ZIndex = 2,
		BackgroundTransparency = 1,
	}, { retsuScale, midashi, riyu, kumi, sho.frame, toki.frame, kizu.frame, shibuki, hanko, dai })

	-- 右下。リーダーのボタンと、ほかの人の待ちの文（立ち絵の上に掛かるので、墨の地に置く）
	local botan, botanFuchi = MakiKit.botan({ Name = "ReturnToLobby", ZIndex = 3, MojiKey = "Result.ReturnToLobby" })
	botan.FontFace = MakiKit.MINCHO
	local machi = Ui.text({
		Name = "Waiting",
		ZIndex = 3,
		Font = Ui.Font.Bold,
		TextColor3 = IRO.Moji,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextWrapped = true,
		BackgroundColor3 = IRO.Men,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Text = "",
	})
	Ui.create("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), Parent = machi })

	local scaler: UIScale = Ui.create("UIScale", { Name = "Bairitsu" })
	local root = MakiKit.nuri({
		Name = "Kekka",
		ZIndex = 2,
		BackgroundTransparency = 1,
	}, { scaler, migi, retsu, botan, machi })
	local ooi: TextButton = Ui.create("TextButton", {
		Name = "Ooi",
		ZIndex = 3,
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Selectable = false,
		Text = "",
		Visible = false,
	})
	local screen = Ui.screenGui("Result", Ui.Layer.Result, { maku, root, ooi })
	-- 中身は安全な範囲に置き、幕と覆いは画面の外まで広げて全体を覆う
	Ui.useSafeArea(screen, maku, true)
	ooi.Position = maku.Position
	ooi.Size = maku.Size
	screen.Enabled = false

	-- 出すものと、その並びと時刻
	local mono: KekkaNarabi.Mono = {
		gekihasu = 0,
		sho = false,
		kizu = false,
		hanko = false,
		nakama = 0,
		fuda = 0,
	}
	local jikan = KekkaNarabi.jikanOf(mono)
	local narabi: KekkaNarabi.Narabi? = nil
	-- 出している印（Ten・Chi・Jin）
	local hyoka: string? = nil
	-- 敷く戦の絵の透け具合（勝敗で決まる）
	local haikeiToumei = HAIKEI
	-- 始めてからの秒と、流している間の接続
	local ima = 0
	local nagare: RBXScriptConnection? = nil
	local kaisu = 0
	-- この回に鳴らす音と、次に鳴らす番号
	local otoList: { KekkaNarabi.Oto } = {}
	local otoTsugi = 1
	-- 右下に出すもの
	local isLeader = false
	local isPending = false

	-- ボタンの塗り。出撃前の画面の決定と同じ
	local function nuruBotan()
		local fokasu = GuiService.SelectedObject == botan
		botan.AutoButtonColor = not isPending and not fokasu
		botan.BackgroundColor3 = if isPending then IRO.Men elseif fokasu then IRO.ShuAkari else IRO.Shu
		botan.BackgroundTransparency = if isPending then 0.4 else 0
		botan.TextColor3 = if isPending then IRO.Kurai else SHIRO
		botanFuchi.Color = if isPending then IRO.Waku else IRO.ShuFuchi
	end

	-- 部品を、今の画面の大きさと出すものに合わせて置く
	local function narabe()
		local size = Ui.safeAreaSize()
		local h = SentakuMaki.haichiOf(size.X, size.Y, Ui.isTouchInput())
		local amari = math.max(size.Y / h.scale - h.height, 0) / 2
		local n = KekkaNarabi.narabiOf(h, mono, amari)
		local s = n.sunpo
		local pc = h.kata == "Pc"
		narabi = n
		scaler.Scale = h.scale
		root.Size = UDim2.fromOffset(h.width, h.height)
		root.Position = UDim2.fromOffset(
			math.floor((size.X - h.width * h.scale) / 2),
			math.floor((size.Y - h.height * h.scale) / 2)
		)
		screen:SetAttribute("Kata", h.kata)
		screen:SetAttribute("Bairitsu", h.scale)

		-- 右の面。右と上下は画面の外まで塗る。敗北の墨は、立ち絵の左の端まで届くよう広く置く
		men.Position = UDim2.fromOffset(n.men.x + s.Men * 0.95, h.height / 2)
		men.Size = UDim2.fromOffset(s.Men * 2, h.height + HAMI * 2)
		shizumi.Position = UDim2.fromOffset(n.men.x + s.Men * 0.6, h.height / 2)
		shizumi.Size = UDim2.fromOffset(s.Men * 2.6, h.height + HAMI * 2)
		asa.haba(if pc then ASANOHA_HABA.Pc else ASANOHA_HABA.Tab)
		tachie.Size = UDim2.fromOffset(n.tachie.width, n.tachie.height)
		local shitaY = n.tachie.y + n.tachie.height
		sumi.Position = UDim2.fromOffset(-HAMI, shitaY)
		sumi.Size = UDim2.fromOffset(h.width + HAMI * 2, n.tachie.height * SUMI_TAKASA)
		shita.Position = UDim2.fromOffset(-HAMI, shitaY)
		shita.Size = UDim2.fromOffset(h.width + HAMI * 2, HAMI)

		-- 左の列（中は列の倍率を掛ける前のピクセル）
		retsuScale.Scale = n.retsuBai
		retsu.Size = UDim2.fromOffset(n.retsu.width / n.retsuBai, n.retsu.height / n.retsuBai)
		okuHidari(midashi, n.midashi)
		midashi.TextSize = s.Midashi
		MakiKit.oku(riyu, n.riyu.x, n.riyu.y, n.riyu.width, n.riyu.height)
		Ui.osameru(riyu, n.riyu.width, s.Riyu, math.floor(s.Riyu * 0.7))

		-- 撃破の組。最後の数の左端を列の左端にそろえ、数字と「撃破」の印は数え上げの間も動かさない
		local waku = GekihaEnshutsu.wakuOf(h.scale * n.retsuBai * s.Gekiha)
		local suuji = GekihaEnshutsu.suujiOf(GekihaEnshutsu.countText(mono.gekihasu), waku, hakaru)
		kumi.AnchorPoint = Vector2.new(suuji.left / waku.width, 0.5)
		kumi.Position = UDim2.fromOffset(n.gekiha.x, n.gekiha.y + n.gekiha.height / 2)
		kumi.Size = UDim2.fromOffset(waku.width, waku.height)
		kazu.TextSize = suuji.size
		kazu.Position = UDim2.fromOffset(waku.countRight, waku.countY)
		kazu.Size = UDim2.fromOffset(waku.countRight - waku.countLeft, waku.countHeight)
		gekihaJi.TextSize = waku.labelSize
		MakiKit.oku(gekihaJi, waku.label.x, waku.label.y, waku.label.width, waku.label.height)
		-- 光は数字と同じ所に置き、字の並びの真ん中から広げる
		local hako = waku.countRight - waku.countLeft
		local naka = (suuji.left + suuji.right) / 2
		hikari.Text = GekihaEnshutsu.countText(mono.gekihasu)
		hikari.TextSize = suuji.size
		hikari.AnchorPoint = Vector2.new((naka - waku.countLeft) / hako, 0.5)
		hikari.Position = UDim2.fromOffset(naka, waku.countY)
		hikari.Size = UDim2.fromOffset(hako, waku.countHeight)

		local index = 0
		for _, item in komoku do
			if item.dasu then
				index += 1
				okuHidari(item.frame, n.komoku[index])
				item.na.TextSize = s.Na
				item.na.Size = UDim2.new(1, 0, 0, s.NaTakasa)
				item.kazu.TextSize = s.Kazu
				item.kazu.Position = UDim2.fromOffset(0, s.NaTakasa)
				item.kazu.Size = UDim2.new(1, 0, 0, s.KazuTakasa)
			end
		end

		local ippen = n.hanko.width
		local hankoX, hankoY = n.hanko.x + ippen / 2, n.hanko.y + ippen / 2
		hanko.Position = UDim2.fromOffset(hankoX, hankoY)
		hanko.Size = UDim2.fromOffset(ippen, ippen)
		hankoWaFuchi.Thickness = if pc then 4 else 2
		shibuki.Position = UDim2.fromOffset(hankoX, hankoY)
		local ji = if hyoka then HANKO_JI[hyoka] else nil
		if ji then
			hankoJi.kaku(ji, math.floor(ippen * HANKO_JI_BAI), IRO.Kami)
		end

		for i, r in n.gyo do
			local gyo = gyoList[i]
			MakiKit.oku(gyo.frame, r.x, r.y, r.width, r.height)
			MakiKit.oku(gyo.kao, 0, 0, r.height, r.height)
			local kazuHaba = r.width * 0.3
			gyo.na.TextSize = s.Gyo.Na
			MakiKit.oku(
				gyo.na,
				r.height + s.Gyo.Aida * 1.5,
				0,
				r.width - r.height - s.Gyo.Aida * 3 - kazuHaba,
				r.height
			)
			gyo.kazu.TextSize = s.Gyo.Kazu
			MakiKit.oku(gyo.kazu, r.width - kazuHaba - s.Gyo.Aida * 1.5, 0, kazuHaba, r.height)
		end

		MakiKit.oku(dai, n.dai.x, n.dai.y, n.dai.width, n.dai.height)
		Ui.osameru(dai, n.dai.width, s.Fuda.Dai, math.floor(s.Fuda.Dai * 0.7))
		-- 絵札の題の字の下限。画面と列の倍率を掛けた後に読める大きさ（題の元の大きさは超えない）
		local naKagen = MojiOsame.yomeruKagenOf(s.Fuda.Na, h.scale * n.retsuBai)
		for i, r in n.fuda do
			local fuda = fudaList[i]
			fuda.haba, fuda.takasa = r.width, r.height
			MakiKit.oku(fuda.frame, r.x, r.y, r.width, r.height)
			fuda.naka.Size = UDim2.fromOffset(r.width, r.height)
			local mie = StageEyecatch.mieOf(fuda.eyecatch, "Fuda")
			local e = SentakuMaki.oouOf(16, 9, r.width, r.height, mie.X, mie.Y, FUDA_BAI)
			MakiKit.oku(fuda.e, e.x, e.y, e.width, e.height)
			fuda.fuchi.set(if pc then 3 else 2, IRO.Kin)
			-- 縮んだ札は、番号と余白も同じ割合で縮める。題の字だけは FUDA_JI_SAISHO までで止め、英語の割合を掛けた後も
			-- naKagen より小さくしない
			local bai = r.width / s.Fuda.Haba
			local ban = s.Fuda.Ban * bai
			local yohaku = (if pc then 10 else 7) * bai
			fuda.ban.TextSize = ban
			fuda.ban.Position = UDim2.new(0, yohaku, 1, -yohaku * 0.5)
			fuda.ban.Size = UDim2.fromOffset(ban, ban)
			local naX = if fuda.ban.Text ~= "" then yohaku * 1.6 + ban * 0.75 else yohaku
			local naBai = math.max(bai, FUDA_JI_SAISHO) * (if Moji.gengo() == "en" then 0.82 else 1)
			fuda.na.TextSize = math.max(s.Fuda.Na * naBai, naKagen)
			fuda.na.Position = UDim2.new(0, naX, 1, -yohaku)
			fuda.na.Size = UDim2.new(1, -naX - yohaku, 1, -yohaku * 2)
			fuda.jiku.Size = UDim2.fromOffset(JIKU_HABA, r.height + JIKU_DEPPARI * 2)
		end

		botan.TextSize = s.Botan.Ji
		botan.Size = UDim2.fromOffset(n.botan.width, n.botan.height)
		botanFuchi.Thickness = if pc then 2 else 1
		machi.TextSize = s.Machi
		machi.Size = UDim2.fromOffset(n.machi.width, n.machi.height)
	end

	-- 時刻 t の段の名前（確認用）
	local function danOf(t: number): string
		local hankoAt, fudaAt = jikan.hanko, jikan.fuda
		if t >= jikan.owari then
			return "Owari"
		elseif t >= jikan.botan then
			return "Botan"
		elseif fudaAt and t >= fudaAt then
			return "Fuda"
		elseif hankoAt and t >= hankoAt then
			return "Hanko"
		elseif t >= jikan.toki then
			return "Toki"
		elseif t >= jikan.kazoeOwari then
			return "Sho"
		elseif t >= jikan.kazoe then
			return "Kazoe"
		end
		return if t >= jikan.midashi then "Midashi" else "Maku"
	end

	-- 時刻 ima の姿にする
	local function egaku()
		local n = narabi
		if not n then
			return
		end
		local t = ima
		local maPu = susumi(t, 0, J.Maku)
		fuki.Enabled = maPu < 1
		fuki.Offset = Vector2.new(FUKI_HAJIME + (FUKI_OWARI - FUKI_HAJIME) * maPu, 0)
		haikei.ImageTransparency = 1 - (1 - haikeiToumei) * susumi(t, J.Maku, MEN_BYO)
		root.Visible = t >= J.Maku

		-- 人物の面と立ち絵は、見出しと一緒に出す
		local mieru = susumi(t, J.Maku, MEN_BYO)
		men.BackgroundTransparency = 1 - mieru
		asa.image.ImageTransparency = 1 - (1 - ASANOHA) * mieru
		tachie.ImageTransparency = 1 - mieru
		local suri = n.men.width * TACHIE_SURI * (1 - yurumu(susumi(t, J.Maku, TACHIE_BYO)))
		tachie.Position = UDim2.fromOffset(n.tachie.x + n.tachie.width / 2 + suri, n.tachie.y + n.tachie.height)

		local midashiP = susumi(t, jikan.midashi, J.Midashi)
		midashi.Visible = t >= jikan.midashi
		midashiScale.Scale = osamaru(K.MidashiBai, midashiP)
		local midashiToumei = 1 - math.min(midashiP * 2.5, 1)
		midashi.TextTransparency = midashiToumei
		midashiFuchi.Transparency = midashiToumei
		riyu.Visible = t >= jikan.kazoe

		-- 撃破数と仲間の行を数え上げ、着いたら弾んで光る
		local kazoeP = susumi(t, jikan.kazoe, jikan.kazoeOwari - jikan.kazoe)
		local hazumi = susumi(t, jikan.kazoeOwari, J.Hikari)
		local tsuita = t >= jikan.kazoeOwari and mono.gekihasu > 0
		kumi.Visible = t >= jikan.kazoe
		kumiScale.Scale = n.sunpo.Gekiha * osamaru(K.KomokuBai, susumi(t, jikan.kazoe, J.Deru))
		kazu.Text = GekihaEnshutsu.countText(KekkaNarabi.kazoeOf(mono.gekihasu, kazoeP))
		kazuScale.Scale = if tsuita then osamaru(K.KazuBai, hazumi) else 1
		hikari.Visible = tsuita and hazumi < 1
		hikari.TextTransparency = HIKARI_TOUMEI + (1 - HIKARI_TOUMEI) * hazumi
		hikariScale.Scale = 1 + (HIKARI_BAI - 1) * yurumu(hazumi)
		for index = 1, mono.nakama do
			local gyo = gyoList[index]
			gyo.frame.Visible = t >= jikan.kazoe
			gyo.kazu.Text = GekihaEnshutsu.countText(KekkaNarabi.kazoeOf(gyo.gekihasu, kazoeP))
		end

		for _, item in komoku do
			local at = if item == sho then jikan.sho or jikan.toki else jikan.toki
			item.frame.Visible = item.dasu and t >= at
			item.scale.Scale = osamaru(K.KomokuBai, susumi(t, at, J.Deru))
		end

		-- 印を捺す。着いた時に光と飛沫が散り、左の列が短く揺れる
		local yureX, yureY = 0, 0
		local hankoAt = jikan.hanko
		hanko.Visible = hankoAt ~= nil and t >= hankoAt
		shibuki.Visible = false
		if hankoAt then
			local p = susumi(t, hankoAt, J.Hanko)
			hankoScale.Scale = 1 + (K.HankoBai - 1) * (1 - p * p)
			local q = susumi(t, hankoAt + J.Hanko, J.Hikari)
			hankoHikari.BackgroundTransparency = if p < 1 then 1 else 0.1 + 0.9 * q
			if p >= 1 and q < 1 then
				shibuki.Visible = true
				local ippen = n.hanko.width
				for index, item in SHIBUKI do
					local muki = math.rad(item[1])
					local kyori = ippen * (0.4 + (item[2] - 0.4) * yurumu(q))
					local okisa = ippen * item[3]
					tsubu[index].Position = UDim2.fromOffset(math.cos(muki) * kyori, math.sin(muki) * kyori)
					tsubu[index].Size = UDim2.fromOffset(okisa, okisa)
					tsubu[index].BackgroundTransparency = q * q
				end
				local yure = K.Yure * (1 - q) * math.cos(q * math.pi * 5)
				yureX, yureY = yure * 0.4, yure
			end
		end
		retsu.Position = UDim2.fromOffset(n.retsu.x + yureX, n.retsu.y + yureY)

		local fudaAt = jikan.fuda
		dai.Visible = fudaAt ~= nil and t >= fudaAt
		if fudaAt then
			local p = yurumu(susumi(t, fudaAt, J.Deru))
			for index = 1, mono.fuda do
				local fuda = fudaList[index]
				fuda.frame.Visible = t >= fudaAt
				fuda.clip.Size = UDim2.fromOffset(fuda.haba * p, fuda.takasa)
				fuda.jiku.Position = UDim2.fromOffset(fuda.haba * p, fuda.takasa / 2)
			end
		end

		local botanP = yurumu(susumi(t, jikan.botan, J.Deru))
		local botanY = n.botan.height * 0.25 * (1 - botanP)
		botan.Visible = isLeader and t >= jikan.botan
		botan.Position = UDim2.fromOffset(n.botan.x, n.botan.y + botanY)
		machi.Visible = not isLeader and t >= jikan.botan
		machi.Position = UDim2.fromOffset(n.machi.x, n.machi.y + botanY)

		screen:SetAttribute("Dan", danOf(t))
	end

	-- 出す画像を読み込む（透明のままの画像は、画面に出るまで読み込まれないので、部品を渡して読ませる）
	local function yomu(list: { Instance })
		task.spawn(function()
			pcall(function()
				ContentProvider:PreloadAsync(list)
			end)
		end)
	end

	local function kakuTachie(characterId: string)
		local id = KaoGraphic.tachieOf(characterId)
		local image = if id then `rbxassetid://{id}` else KaoGraphic.imageOf(characterId, "Tsujo") or ""
		men.BackgroundColor3 = Color3.fromHex(KaoGraphic.jiOf(characterId))
		if tachie.Image ~= image then
			tachie.Image = image
			yomu({ tachie })
		end
	end

	local function kaku(kekka: RemoteSchema.StageResult, stageId: string?, mihozon: boolean)
		local myId = Players.LocalPlayer.UserId
		local me: RemoteSchema.MemberResult? = nil
		local nakama: { RemoteSchema.MemberResult } = {}
		for _, member in kekka.members do
			if member.userId == myId then
				me = member
			else
				table.insert(nakama, member)
			end
		end
		local taishosu = if me then me.taishosu else nil
		local hidan = if me then me.hidan else nil
		-- 印と絵札は勝った時だけ。知らない印は出さない
		hyoka = if kekka.victory and me and me.hyoka and HANKO_JI[me.hyoka] then me.hyoka else nil
		local kaiho: { string } = if kekka.victory and me then me.newlyUnlocked else {}
		mono = {
			gekihasu = if me then math.max(math.floor(me.gekihasu), 0) else 0,
			sho = taishosu ~= nil,
			kizu = hidan ~= nil,
			hanko = hyoka ~= nil,
			nakama = #nakama,
			fuda = #kaiho,
		}
		jikan = KekkaNarabi.jikanOf(mono)
		screen:SetAttribute("Hyoka", hyoka)

		local stage = if stageId then Stages.get(stageId) else nil
		haikei.Image = StageEyecatch.imageOf(if stage then stage.eyecatch else nil) or ""
		haikeiToumei = if kekka.victory then HAIKEI else HAIKEI_MAKE
		if me then
			kakuTachie(me.character)
		end
		shizumi.Visible = not kekka.victory
		midashi.Text = ResultMessage.headline(kekka.victory)
		midashi.TextColor3 = if kekka.victory then SHIRO else IRO.Kurai
		local kin = midashi:FindFirstChild("Kin")
		if kin and kin:IsA("UIGradient") then
			kin.Enabled = kekka.victory
		end
		riyu.Text = ResultMessage.riyuOf(kekka.reason, kekka.victory, stageId)

		sho.dasu, toki.dasu, kizu.dasu = mono.sho, true, mono.kizu
		for _, item in komoku do
			item.na.Text = Moji.get(item.key)
		end
		sho.kazu.Text = tostring(taishosu or 0)
		toki.kazu.Text = ResultMessage.formatElapsed(kekka.elapsed)
		kizu.kazu.Text = tostring(math.floor((hidan or 0) + 0.5))
		-- 印の光と飛沫は、S だけ金にする
		local saijo = hyoka == "S"
		hankoHikari.BackgroundColor3 = if saijo then IRO.Kin else IRO.Kami
		for _, item in tsubu do
			item.BackgroundColor3 = if saijo then IRO.Kin else IRO.Shu
		end

		local images: { Instance } = { haikei }
		for index, member in nakama do
			local gyo = gyoList[index]
			if not gyo then
				gyo = buildGyo(index)
				gyo.frame.Parent = retsu
				gyoList[index] = gyo
			end
			gyo.gekihasu = math.max(math.floor(member.gekihasu), 0)
			gyo.na.Text = member.name
			gyo.kao.Image = KaoGraphic.imageOf(member.character, "Tsujo") or ""
			gyo.kao.BackgroundColor3 = Color3.fromHex(KaoGraphic.jiOf(member.character))
			table.insert(images, gyo.kao)
		end
		for index = #nakama + 1, #gyoList do
			gyoList[index].frame.Visible = false
		end
		dai.Text = ResultMessage.unlockedTitleOf(me ~= nil and me.unlockedMikakunin == true, mihozon)
		for index, id in kaiho do
			local fuda = fudaList[index]
			if not fuda then
				fuda = buildFuda(index)
				fuda.frame.Parent = retsu
				fudaList[index] = fuda
			end
			local item = Stages.get(id)
			fuda.eyecatch = if item then item.eyecatch else nil
			fuda.e.Image = StageEyecatch.imageOf(fuda.eyecatch) or ""
			fuda.ban.Text = banOf(id)
			fuda.na.Text = Stages.nameOf(id)
			table.insert(images, fuda.e)
		end
		for index = #kaiho + 1, #fudaList do
			fudaList[index].frame.Visible = false
		end
		yomu(images)
		narabe()
		egaku()
	end

	-- 時刻 t までに来た音を鳴らす
	local function narasu(t: number)
		while otoTsugi <= #otoList and otoList[otoTsugi].at <= t do
			local name = otoList[otoTsugi].name
			otoTsugi += 1
			SoundPlayer.playUi(name, name == KAZOE_OTO)
		end
	end

	-- 残りをまとめて出す時の音。まだ鳴らしていない中の、いちばん大事な 1 つだけを鳴らす
	local function narasuMatome()
		local nokori: { [string]: boolean } = {}
		for index = otoTsugi, #otoList do
			nokori[otoList[index].name] = true
		end
		otoTsugi = #otoList + 1
		for _, name in MATOME_OTO do
			if nokori[name] then
				SoundPlayer.playUi(name)
				return
			end
		end
	end

	local function tomeru()
		if nagare then
			nagare:Disconnect()
			nagare = nil
		end
		SoundPlayer.stopUi(KAZOE_OTO)
	end

	local function owaru(tobashita: boolean)
		tomeru()
		ima = jikan.owari
		egaku()
		screen:SetAttribute("Tobashita", tobashita)
		onOwari(tobashita)
	end

	local function nagasu()
		tomeru()
		kaisu += 1
		screen:SetAttribute("Nagashi", kaisu)
		screen:SetAttribute("Tobashita", nil)
		otoList, otoTsugi = KekkaNarabi.otoOf(jikan, mono), 1
		if isKeigen() then
			narasuMatome()
			owaru(false)
			return
		end
		ima = 0
		egaku()
		nagare = RunService.RenderStepped:Connect(function(dt: number)
			ima += math.min(dt, KOMA_MAX)
			narasu(ima)
			if ima >= jikan.owari then
				owaru(false)
			else
				egaku()
			end
		end)
	end

	GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(nuruBotan)
	Ui.onSafeAreaChanged(function()
		narabe()
		egaku()
	end)
	nuruBotan()
	narabe()

	return {
		screen = screen,
		botan = botan,
		ooi = ooi,
		kaku = kaku,
		nagasu = nagasu,
		tobasu = function()
			if nagare then
				narasuMatome()
				owaru(true)
			end
		end,
		tomeru = tomeru,
		nagareteiru = function(): boolean
			return nagare ~= nil
		end,
		tsugi = function(leader: boolean, text: string, pending: boolean)
			isLeader, isPending = leader, pending
			machi.Text = text
			nuruBotan()
			egaku()
		end,
		sakiyomi = kakuTachie,
	}
end

return KekkaGamen
