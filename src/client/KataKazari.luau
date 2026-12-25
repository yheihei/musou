--!strict
-- 通常・チャージの型の見た目（#555）で使う、人物によらない飾りの道具。絵は計算で描いた白い形（色はここで掛ける。元の絵と
-- 描く道具は ~/musou-work/props/kata555/tsukuru.py）。描き手（KataEgaku）と共通の層（KataHadeKaki）、武器の軌跡
-- （UgokiController）が使う。描くだけで、判定・予兆の範囲・型の秒には触らない。
--
-- - senko: 放射の閃光の札（BillboardGui）。カメラから見て体の奥へずらして出すので、どの向きから見ても体と振りを隠さない
--   （前は体の所に白い玉を出していて、当たりの 0.2 秒の間、体がまるごと隠れた）。粒でなく札なので、画質の設定が低くても出る
-- - jimenObi: 地面に寝かせた絵の帯（Beam）。地割れ・縫い目・爪痕など、a から b へ走って残り、薄れて消える
-- - obi・koObi: 宙の絵の帯（カメラへ向く真っすぐな帯と、円弧の帯）。hirogaru: 広がる絵の札（波紋）
-- - wa: 輪の絵の帯（地面に広がる輪・回る陣。半径と向きを毎フレーム書ける）
-- - kisekiOf: 武器の軌跡（Trail）の人物ごとの見た目（Config.luau の KataHade 節の Jinbutsu の Kiseki）

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local HibanaHade = require(ReplicatedStorage.Shared.HibanaHade)
local KataEgakuDogu = require(script.Parent.KataEgakuDogu)

type Dogu = KataEgakuDogu.Dogu

local KataKazari = {}

-- 絵。帯（Beam・Trail）の絵は縦が長さの向きで、上下がつながる。HIBI・NUIME は芯が黒で縁が白（色を掛けると縁だけ色づく）
KataKazari.E = {
	-- 放射の閃光（針 15 本）と、細かい閃光（針 26 本。当たりの火花）
	SHOGEKI = "rbxassetid://71504875140159",
	SHOGEKI_HOSO = "rbxassetid://96618935176253",
	-- 銃口の閃き（長い十字）
	JUKO = "rbxassetid://81915902432844",
	-- 揺れる三重の輪（波紋。真ん中は空）
	HAMON = "rbxassetid://125311812818110",
	-- 筋: かすれた筆の跡、爪の 3 本、弦の 3 本、重い物の太いかすれ
	KASURE = "rbxassetid://131500334233997",
	TSUME = "rbxassetid://116530770842230",
	GEN = "rbxassetid://109943348079254",
	OMOI = "rbxassetid://102975053874534",
	-- 地割れ 2 種（下が太い始め、上が細い先）と縫い目
	HIBI = "rbxassetid://84810055683846",
	HIBI2 = "rbxassetid://96109140870939",
	NUIME = "rbxassetid://98072214893410",
	-- 呪符 4 種（2×2 の格子。色つきの絵なので白のまま出す）
	OFUDA = "rbxassetid://80976539337964",
	-- 字の書かれた巻物の帯（色つき。上下がつながる）
	KAMI = "rbxassetid://108677757096748",
	-- 筆で描いた、炎の舌のある狐の尾（下が付け根、上が先。縦:横 = 2:1。上下はつながらない。宇迦の奥義の尾と狐火。#634）
	KITSUNE_O = "rbxassetid://136334732392533",
	-- 命中の印（#632。HibanaController）。筆を叩きつけた飛沫（右上へ長く跳ねる）と、筆の輪（円相）
	SHIBUKI = "rbxassetid://122264424449819",
	ENSO = "rbxassetid://130107472086802",
	-- 軌跡の一筆（#649）。絵 1 枚が、入り（上。斜めに切り込む）から払い（下。毛がばらけて抜ける）までの一筆。上下はつながらない。
	-- 並の筆・重い武器の刷毛・刀の細い筆
	HITO = "rbxassetid://103716392412696",
	HITO_OMOI = "rbxassetid://84767843689831",
	HITO_YAIBA = "rbxassetid://108644989329050",
	-- 振り抜いた筆の先から、右へ開いて飛ぶ墨の払い（根もとは左の真ん中）と、ちぎれて飛ぶ墨の切れ端 4 種（2×2 の格子。上が進む向き）
	HARAI = "rbxassetid://79399297002564",
	CHIGIRE = "rbxassetid://122191472468820",
}

local WHITE = Color3.new(1, 1, 1)
-- 閃光の始めの白さ（人物の色へ混ぜる割合）と、白さが抜けきるまでの割合（消えるまでの秒に対して）
local SENKO_SHIRO = 0.55
local SENKO_SHIRO_MADE = 0.3

-- 放射の閃光を 1 つ出す。ichi は世界の位置、okisa は針の先までの幅（スタッド）、byo は消えるまでの秒、oku はカメラから見て
-- 奥へずらすスタッド（負なら手前）、image は絵。始めの 1/4 で広がり、後は薄れながら少し広がって回る
function KataKazari.senko(
	dogu: Dogu,
	ichi: Vector3,
	color: Color3,
	okisa: number,
	byo: number,
	oku: number,
	image: string
)
	local dai = dogu.buhin(Vector3.new(0.2, 0.2, 0.2), color, 1)
	dai.Position = ichi
	local gui = Instance.new("BillboardGui")
	gui.Adornee = dai
	gui.LightInfluence = 0
	gui.Brightness = 1.6
	gui.ResetOnSpawn = false
	gui.Size = UDim2.fromScale(okisa * 0.4, okisa * 0.4)
	-- StudsOffset はカメラの向きの座標（Z の正がカメラの側）
	gui.StudsOffset = Vector3.new(0, 0, -oku)
	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Image = image
	label.ImageColor3 = color:Lerp(WHITE, SENKO_SHIRO)
	label.Rotation = (os.clock() * 977) % 360
	label.Parent = gui
	gui.Parent = dai
	local hajimeKaku = label.Rotation
	dogu.tasu({
		hajime = os.clock(),
		nagasa = byo,
		koshin = function(t: number)
			local a = math.clamp(t / byo, 0, 1)
			local hirogari = if a < 0.25 then 0.4 + 0.6 * (a / 0.25) else 1 + 0.15 * (a - 0.25) / 0.75
			gui.Size = UDim2.fromScale(okisa * hirogari, okisa * hirogari)
			-- 白い山は始めだけ。すぐ人物の色へ落として薄れる（白い面が長く残ると、体と武器より光が目立つ）
			label.ImageColor3 = color:Lerp(WHITE, SENKO_SHIRO * (1 - math.clamp(a / SENKO_SHIRO_MADE, 0, 1)))
			label.ImageTransparency = if a < 0.2 then 0 else 0.25 + 0.75 * ((a - 0.2) / 0.8) ^ 1.2
			label.Rotation = hajimeKaku + 25 * a
		end,
		kesu = function()
			dai:Destroy()
		end,
	})
end

-- 墨の払い: 下に敷く濃い絵の大きさ（上の絵に対して）と暗さ、始めの大きさ、根もとから絵の真ん中までの割合と、飛んで進む割合、
-- 切れ端の数・大きさ（払いの幅に対して）・速さ（1 秒に、払いの幅の何倍）・散る角度（度）
local HARAI_SHITA = 1.1
local HARAI_KOSA = 0.5
local HARAI_HAJIME = 0.45
local HARAI_NAKA = 0.34
local HARAI_SUSUMU = 0.22
local HARAI_AKARUSA = 1.25
local CHIGIRE_KAZU = 5
local CHIGIRE_OKISA = 0.24
local CHIGIRE_HAYASA = NumberRange.new(2.2, 4.4)
local CHIGIRE_CHIRU = 26

-- 筆を振り抜いた墨の払いを 1 つ出す（#649）。ichi は筆の先の世界の位置、muki は払った向き、okisa は払いの幅（スタッド）、byo は
-- 消えるまでの秒、oku はカメラから見て奥へずらす長さ。白く光って出て、色になり、先へ進みながら消える。下に濃い同じ形を敷くので、
-- 明るい景色の前でも読める
function KataKazari.harai(
	dogu: Dogu,
	ichi: Vector3,
	muki: Vector3,
	color: Color3,
	okisa: number,
	byo: number,
	oku: number
)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local cf = camera.CFrame
	-- 絵は右を向いているので、画面の上での払った向きまで回す
	local kaiten = math.deg(math.atan2(muki:Dot(cf.RightVector), muki:Dot(cf.UpVector))) - 90
	local dai = dogu.buhin(Vector3.new(0.2, 0.2, 0.2), color, 1)
	dai.CFrame = CFrame.lookAt(ichi, ichi + muki)
	local gui = Instance.new("BillboardGui")
	gui.Adornee = dai
	gui.LightInfluence = 0
	gui.Brightness = HARAI_AKARUSA
	gui.ResetOnSpawn = false
	gui.StudsOffset = Vector3.new(0, 0, -oku)
	local function eOf(iro: Color3, wari: number, zIndex: number): ImageLabel
		local label = Instance.new("ImageLabel")
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 0.5)
		label.Size = UDim2.fromScale(wari, wari)
		label.BackgroundTransparency = 1
		label.Image = KataKazari.E.HARAI
		label.ImageColor3 = iro
		label.Rotation = kaiten
		label.ZIndex = zIndex
		label.Parent = gui
		return label
	end
	local shita = eOf(Color3.new():Lerp(color, HARAI_KOSA / HARAI_AKARUSA), HARAI_SHITA, 1)
	local ue = eOf(WHITE, 1, 2)
	local function oku1(a: number)
		local hirogari, akarui, koi, shiro = HibanaHade.hamonOf(a)
		local ima = okisa * (HARAI_HAJIME + (1 - HARAI_HAJIME) * hirogari)
		gui.Size = UDim2.fromScale(ima, ima)
		gui.StudsOffsetWorldSpace = muki * (ima * HARAI_NAKA + okisa * HARAI_SUSUMU * a)
		ue.ImageColor3 = color:Lerp(WHITE, shiro)
		ue.ImageTransparency = akarui
		shita.ImageTransparency = koi
	end
	oku1(0)
	gui.Parent = dai
	local chigire = Instance.new("ParticleEmitter")
	chigire.Texture = KataKazari.E.CHIGIRE
	chigire.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
	chigire.FlipbookMode = Enum.ParticleFlipbookMode.Random
	chigire.FlipbookFramerate = NumberRange.new(0)
	chigire.FlipbookStartRandom = true
	chigire.Orientation = Enum.ParticleOrientation.VelocityParallel
	chigire.EmissionDirection = Enum.NormalId.Front
	chigire.SpreadAngle = Vector2.new(CHIGIRE_CHIRU, CHIGIRE_CHIRU)
	chigire.Speed = NumberRange.new(CHIGIRE_HAYASA.Min * okisa, CHIGIRE_HAYASA.Max * okisa)
	chigire.Drag = 5
	chigire.Acceleration = Vector3.new(0, -18, 0)
	chigire.Lifetime = NumberRange.new(byo * 0.9, byo * 1.7)
	chigire.Size = NumberSequence.new(okisa * CHIGIRE_OKISA, okisa * CHIGIRE_OKISA * 0.35)
	chigire.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.6, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	chigire.Color = ColorSequence.new(color)
	chigire.LightEmission = 0.15
	chigire.LightInfluence = 0
	chigire.Rate = 0
	chigire.Parent = dai
	chigire:Emit(CHIGIRE_KAZU)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = byo * 1.8,
		koshin = function(t: number)
			if t < byo then
				oku1(t / byo)
			elseif gui.Enabled then
				gui.Enabled = false
			end
		end,
		kesu = function()
			dai:Destroy()
		end,
	})
end

-- 広がる絵の札を 1 つ出す（波紋・輪）。okisa0 から okisa1 へ広がりながら薄れる（回さない）。okure は出すまでの秒。
-- ほかの引数は senko と同じ
function KataKazari.hirogaru(
	dogu: Dogu,
	ichi: Vector3,
	color: Color3,
	okisa0: number,
	okisa1: number,
	byo: number,
	oku: number,
	image: string,
	okure: number
)
	local dai = dogu.buhin(Vector3.new(0.2, 0.2, 0.2), color, 1)
	dai.Position = ichi
	local gui = Instance.new("BillboardGui")
	gui.Adornee = dai
	gui.LightInfluence = 0
	gui.Brightness = 2
	gui.ResetOnSpawn = false
	gui.Size = UDim2.fromScale(okisa0, okisa0)
	gui.StudsOffset = Vector3.new(0, 0, -oku)
	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Image = image
	label.ImageColor3 = color:Lerp(WHITE, 0.3)
	label.ImageTransparency = 1
	label.Parent = gui
	gui.Parent = dai
	dogu.tasu({
		hajime = os.clock(),
		nagasa = okure + byo,
		koshin = function(t: number)
			local a = math.clamp((t - okure) / byo, 0, 1)
			if t < okure then
				return
			end
			local hirogari = 1 - (1 - a) ^ 2
			local okisa = okisa0 + (okisa1 - okisa0) * hirogari
			gui.Size = UDim2.fromScale(okisa, okisa)
			label.ImageTransparency = if a < 0.3 then 0 else ((a - 0.3) / 0.7) ^ 1.3
		end,
		kesu = function()
			dai:Destroy()
		end,
	})
end

export type Obi = {
	-- 帯の台（a の所に置いた見えない部品）。消す時はこれを Destroy する
	dai: Part,
	beam: Beam,
}

-- 地面に寝かせた絵の帯を a から b へ張る（まだ透明。濃さは obiWoMiseru で書く）。haba0・haba1 は a・b の側の幅、uki は地面から
-- 浮かす高さ。絵は a の側が下（HIBI は太い始め）。hikari は光の足し込み（0 なら絵の色のまま。芯の黒が残る）
function KataKazari.jimenObi(
	dogu: Dogu,
	a: Vector3,
	b: Vector3,
	haba0: number,
	haba1: number,
	uki: number,
	image: string,
	color: Color3,
	hikari: number
): Obi
	local dai = dogu.buhin(Vector3.new(0.2, 0.2, 0.2), color, 1)
	local ue = Vector3.new(0, uki, 0)
	-- 台は a の所で b を向く。Beam は Attachment の Y 軸を面の向きにするので、向きを回さなければ地面に寝る
	dai.CFrame = if (b - a).Magnitude > 0.05
		then CFrame.lookAt(a + ue, Vector3.new(b.X, a.Y + uki, b.Z))
		else CFrame.new(a + ue)
	local moto = Instance.new("Attachment")
	moto.Parent = dai
	local saki = Instance.new("Attachment")
	saki.Parent = dai
	saki.WorldPosition = b + ue
	local beam = Instance.new("Beam")
	beam.Attachment0 = moto
	beam.Attachment1 = saki
	beam.FaceCamera = false
	beam.Segments = 1
	beam.Width0 = haba0
	beam.Width1 = haba1
	beam.Texture = image
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureLength = 1
	beam.TextureSpeed = 0
	beam.Color = ColorSequence.new(color)
	beam.LightEmission = hikari
	beam.LightInfluence = 0
	beam.Transparency = NumberSequence.new(1)
	beam.Parent = dai
	return { dai = dai, beam = beam }
end

-- 宙の絵の帯を a から b へ張る（まだ透明）。面はカメラへ向く。爪痕・筆の跡など、宙を走る筋に使う
function KataKazari.obi(
	dogu: Dogu,
	a: Vector3,
	b: Vector3,
	haba0: number,
	haba1: number,
	image: string,
	color: Color3,
	hikari: number
): Obi
	local made = KataKazari.jimenObi(dogu, a, b, haba0, haba1, 0, image, color, hikari)
	made.dai.CFrame = CFrame.new(a)
	local saki = made.beam.Attachment1
	if saki then
		saki.WorldPosition = b
	end
	made.beam.FaceCamera = true
	return made
end

-- 弧の絵の帯を張る（まだ透明）。中心と向き base の水平の円（base が傾いていれば、その面）の上の、半径 hankei、真ん中の向き naka
-- （ラジアン。0 が base の前、正が左）から開き hiraki の弧。帯の面は円の面。haba0・haba1 は始め（naka - hiraki / 2 の側）と
-- 終わりの幅。衝撃の走る跡・薙いだ風の帯に使う（前は Neon の部品を並べた弧で、白い棒に見えた）
function KataKazari.koObi(
	dogu: Dogu,
	base: CFrame,
	hankei: number,
	naka: number,
	hiraki: number,
	haba0: number,
	haba1: number,
	image: string,
	color: Color3,
	hikari: number
): Obi
	local dai = dogu.buhin(Vector3.new(0.2, 0.2, 0.2), color, 1)
	dai.CFrame = base
	local function tanOf(kakudo: number): CFrame
		-- 円の上の点で、X 軸を進む向き（接線）、Y 軸を円の面の向きにする
		return base * CFrame.Angles(0, kakudo, 0) * CFrame.new(0, 0, -hankei) * CFrame.Angles(0, math.pi, 0)
	end
	local moto = Instance.new("Attachment")
	moto.Parent = dai
	moto.WorldCFrame = tanOf(naka - hiraki / 2)
	local saki = Instance.new("Attachment")
	saki.Parent = dai
	saki.WorldCFrame = tanOf(naka + hiraki / 2)
	-- 円弧に近い曲線になる、端から制御点までの長さ
	local magari = 4 / 3 * math.tan(hiraki / 4) * hankei
	local beam = Instance.new("Beam")
	beam.Attachment0 = moto
	beam.Attachment1 = saki
	beam.CurveSize0 = magari
	beam.CurveSize1 = magari
	beam.FaceCamera = false
	beam.Segments = math.clamp(math.ceil(math.deg(hiraki) / 12), 4, 24)
	beam.Width0 = haba0
	beam.Width1 = haba1
	beam.Texture = image
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureLength = 1
	beam.TextureSpeed = 0
	beam.Color = ColorSequence.new(color)
	beam.LightEmission = hikari
	beam.LightInfluence = 0
	beam.Transparency = NumberSequence.new(1)
	beam.Parent = dai
	return { dai = dai, beam = beam }
end

export type Wa = {
	-- 輪の台（輪の中心に置く見えない部品）。消す時はこれを Destroy する
	dai: Part,
	tsuke: { Attachment },
	beams: { Beam },
	hankei: number,
	toumei: number,
	neru: boolean,
}

-- 輪を何本の弧でつなぐか（3 本なら、1 本が 120 度の弧で、ほぼ真円になる）
local WA_BUN = 3

-- 輪の絵の帯を作る（まだ透明で、置いていない）。弧 3 本をつないだ輪で、置く所・半径は waWoOku、濃さは waWoMiseru で毎フレーム
-- 書ける。広がる輪・回る陣に使う（前は Neon の部品を並べた輪で、角ばった白い棒に見えた。#557）。haba は帯の幅。
-- 絵は弧 1 本に 1 枚（輪 1 周に 3 枚）。帯は円の面に垂直に立つ（低い筒の形）。neru なら円の面に寝かせる（地面の陣。#634）
function KataKazari.wa(dogu: Dogu, haba: number, image: string, color: Color3, hikari: number, neru: boolean?): Wa
	local dai = dogu.buhin(Vector3.new(0.2, 0.2, 0.2), color, 1)
	local tsuke: { Attachment } = {}
	for index = 1, WA_BUN do
		local attachment = Instance.new("Attachment")
		attachment.Parent = dai
		tsuke[index] = attachment
	end
	local beams: { Beam } = {}
	for index = 1, WA_BUN do
		local beam = Instance.new("Beam")
		beam.Attachment0 = tsuke[index]
		beam.Attachment1 = tsuke[index % WA_BUN + 1]
		beam.FaceCamera = false
		beam.Segments = 12
		beam.Width0 = haba
		beam.Width1 = haba
		beam.Texture = image
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureLength = 1
		beam.TextureSpeed = 0
		beam.Color = ColorSequence.new(color)
		beam.LightEmission = hikari
		beam.LightInfluence = 0
		beam.Transparency = NumberSequence.new(1)
		beam.Parent = dai
		beams[index] = beam
	end
	return { dai = dai, tsuke = tsuke, beams = beams, hankei = -1, toumei = 1, neru = neru == true }
end

-- 輪 wa を、中心と向き base の面の上に、半径 hankei で置く（base を回せば輪の絵も回る）
function KataKazari.waWoOku(wa: Wa, base: CFrame, hankei: number)
	wa.dai.CFrame = base
	if math.abs(hankei - wa.hankei) < 0.01 then
		return
	end
	wa.hankei = hankei
	local hiraki = math.pi * 2 / WA_BUN
	-- 円弧に近い曲線になる、端から制御点までの長さ
	local magari = 4 / 3 * math.tan(hiraki / 4) * hankei
	-- 帯の幅は Attachment の Y 軸の向きに広がるので、寝かせる時は進む向き（X 軸）のまわりに倒す
	local taosu = if wa.neru then CFrame.Angles(math.pi / 2, 0, 0) else CFrame.identity
	for index, attachment in wa.tsuke do
		-- 円の上の点で、X 軸を進む向き（接線）、Y 軸を円の面の向きにする（koObi と同じ）
		attachment.CFrame = CFrame.Angles(0, hiraki * (index - 1), 0)
			* CFrame.new(0, 0, -hankei)
			* CFrame.Angles(0, math.pi, 0)
			* taosu
	end
	for _, beam in wa.beams do
		beam.CurveSize0 = magari
		beam.CurveSize1 = magari
	end
end

-- 輪 wa の透明度を書く（同じ値は書き直さない）
function KataKazari.waWoMiseru(wa: Wa, toumei: number)
	if math.abs(toumei - wa.toumei) < 0.005 then
		return
	end
	wa.toumei = toumei
	local narabi = NumberSequence.new(math.clamp(toumei, 0, 1))
	for _, beam in wa.beams do
		beam.Transparency = narabi
	end
end

-- 帯の濃さを書く。made（0〜1）は a の側から見せる所まで（走って伸びる）、toumei は見せる所の透明度
function KataKazari.obiWoMiseru(obi: Obi, made: number, toumei: number)
	if made >= 0.999 then
		obi.beam.Transparency = NumberSequence.new(toumei)
		return
	end
	if made <= 0.001 or toumei >= 0.999 then
		obi.beam.Transparency = NumberSequence.new(1)
		return
	end
	local saki = math.min(made + 0.06, 1)
	obi.beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, toumei),
		NumberSequenceKeypoint.new(made, toumei),
		NumberSequenceKeypoint.new(saki, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
end

-- 端から端までを 1 枚の絵で描く一筆の、受け持ちの帯の濃さを書く（#649）。この帯は、一筆の長さの a〜b（0〜1）を受け持つ。saki は筆が
-- 走った所、ato は後ろから消えていく所（0 で消えていない、1 で払いまで消えた）、toumei は見せる所の透明度を、帯の始めから終わりへ
-- 等間隔に並べた物（1 つなら帯の全体で同じ）。後ろの縁は KIERU_HABA の長さでやわらかく消える。tsunagi は、
-- 始めと終わりが隣の帯に重なるか（重なる端は消えて、隣の帯と入れ替わる）
local KIERU_HABA = 0.45
local SAKI_HABA = 0.05
local KIZAMI = 8
function KataKazari.hitoWoMiseru(
	obi: Obi,
	a: number,
	b: number,
	saki: number,
	ato: number,
	toumei: { number },
	tsunagi: { boolean }?
)
	if saki <= a + 0.001 or ato >= 0.999 then
		obi.beam.Transparency = NumberSequence.new(1)
		return
	end
	local fuchi = ato * (1 + KIERU_HABA)
	local narabi = {}
	for index = 0, KIZAMI do
		local wari = index / KIZAMI
		local p = a + (b - a) * wari
		local mieru = math.clamp((saki - p) / SAKI_HABA, 0, 1)
		if ato > 0 then
			mieru *= math.clamp((p - (fuchi - KIERU_HABA)) / KIERU_HABA, 0, 1)
		end
		if tsunagi and (index == 0 and tsunagi[1] or index == KIZAMI and tsunagi[2]) then
			mieru = 0
		end
		local ban = wari * (#toumei - 1) + 1
		local mae = toumei[math.floor(ban)]
		local koko = mae + ((toumei[math.floor(ban) + 1] or mae) - mae) * (ban % 1)
		narabi[index + 1] = NumberSequenceKeypoint.new(wari, 1 - (1 - koko) * mieru)
	end
	obi.beam.Transparency = NumberSequence.new(narabi)
end

-- 人物 characterId の武器の軌跡の見た目（Config の KataHade 節の Jinbutsu の Kiseki）。行か欄が無ければ nil（白い帯のまま）。
-- 同じ人物の別の出会いの ID は、最初の出会いの行を読む（Characters.honninOf）
function KataKazari.kisekiOf(characterId: string): Config.KataHadeKisekiDef?
	local row = Config.KataHade.Jinbutsu[Characters.honninOf(characterId)]
	return if row then row.Kiseki else nil
end

-- 軌跡の絵の名前（Kiseki の E）から絵
function KataKazari.eOf(name: string): string?
	return (KataKazari.E :: { [string]: string })[name]
end

-- 絵を貼った見えない帯を、消さずに持っておく。取っておいただけの絵は、帯（Beam）に初めて貼ってから約 0.3 秒のあいだ絵にならず、
-- 地面の帯が色の板に見えた（コンガの地割れ。#557）。粒（ParticleEmitter）の絵も、持っておかないと初めの約 0.4 秒はぼける（#634）
function KataKazari.motsu(name: string, images: { string }): Part
	local dai = Instance.new("Part")
	dai.Name = name
	dai.Anchored = true
	dai.CanCollide = false
	dai.CanQuery = false
	dai.CanTouch = false
	dai.Transparency = 1
	dai.Size = Vector3.new(0.2, 0.2, 0.2)
	local moto = Instance.new("Attachment")
	moto.Parent = dai
	local saki = Instance.new("Attachment")
	saki.Position = Vector3.new(0, 0, -1)
	saki.Parent = dai
	for _, image in images do
		local beam = Instance.new("Beam")
		beam.Attachment0 = moto
		beam.Attachment1 = saki
		beam.Segments = 1
		beam.Texture = image
		beam.Transparency = NumberSequence.new(1)
		beam.Parent = dai
	end
	dai.Parent = workspace
	return dai
end

-- 絵を先に読む（初めて出す時に、灰色やぼやけた絵で出るのを防ぐ）
function KataKazari.yomu()
	local list: { Instance } = {}
	local images: { string } = {}
	for _, image in KataKazari.E :: { [string]: string } do
		local label = Instance.new("ImageLabel")
		label.Image = image
		table.insert(list, label)
		table.insert(images, image)
	end
	ContentProvider:PreloadAsync(list)
	for _, instance in list do
		instance:Destroy()
	end
	KataKazari.motsu("KataKazariE", images)
end

return KataKazari
