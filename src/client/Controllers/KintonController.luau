--!strict
-- 金鬼の金遁の見た目（#107 #141 の PM判断 2026-11-02 17:53「今の周囲の棒状のものではなく、包丁と読める形・演出」）。判定の輪に合わせて
-- 包丁を内から外へ地面から抜き、締めの判定に合わせて大きな牛刀で1周払う。配置と動きの計算は KintonMitame.luau、値は Config.luau の
-- KintonMitame 節。判定と命中はサーバーだけが決め、ここは見た目だけ。サーバーは描かず（複製しない）、新しい Remote は使わず、プレイヤーの
-- キャラクターの行動の Attribute（Action・ActionDuration・ActionStartedAt）をサーバーの時間軸（GetServerTimeNow）で読む。
--
-- - 包丁と牛刀は Meshy のメッシュ（KataMesh の HOCHO・GYUTO。#583。前は部品の板を組んだ形で、白く光る板の列に見えた）。メッシュは
--   KataMesh の hosei で決まりの向きへそろえ、柄尻を原点に -Z が切っ先、+Y が峰の枠へ置く。届いていない時は 1 枚の板で代える
-- - 写しは奥義を始めた時（溜めの間）に少しずつ作って取っておき（TSUKURU_HITOKOMA）、終わったら取っておく所へ返して使い回す
-- - 自分とほかのプレイヤーのキャラクターを Heartbeat の接続1つで見回り、金遁を始めたら（ActionStartedAt が変わったら）予定を引く
-- - 判定の時刻に、そのときの体の位置を中心に輪の包丁を地面から抜く。抜けた瞬間は焼けた鉄の色で、短く冷めて貼り絵の鋼に戻る（鍛冶の
--   焼き入れ。焼けた色の出し方は NETSU_HOSHIKI）。根元の地面には光る地割れの絵を寝かせ、火花と土くれを散らす。カメラとプレイヤーの間の
--   包丁は透かし、カメラのすぐ前の包丁は隠す
-- - 判定の時刻を過ぎてから知った包丁は、抜け始めてからの秒の所から出し、終わっていれば出さない
-- - 大きな牛刀はカメラの向こう側に構え（刃の全面を見せる）、切っ先の星を光らせて1周払い、締めの判定の時刻に回り切る。払いの帯（Trail）は
--   刃の先の側を濃く、内の側を薄くして判定の円を塗り、払う間は切っ先から火花を出す。回り切った時刻に立っている輪の包丁は真上へ打ち上げる
-- - サーバーは判定の時刻までに行動が変わっていたら判定を出さない。ここも、締めの判定の前に行動が変わったか、体が無くなったか倒れたら、
--   次の輪と大きな牛刀を出さず、立っている包丁を沈める
-- - 部品は固定し、当たり判定・接触・空間クエリ（カメラの寄りを含む）・影から外す。同時に出す部品は BuhinJogen までで、超える包丁は出さない
-- - 将の型の金遁（#703）は、型の描き手（KataEgaku/KanaOni）が hajimeru で始め、止める時に tomeru を呼ぶ。描く仕組みは同じ
-- - 確かめる用に、workspace の Folder の KintonMitame（自分の画面にだけある）に輪の包丁を Hocho、大きな牛刀を Okina の名前で置き、
--   包丁の Attribute に、輪（Wa）・根元と切っ先の水平の距離（Moto・Saki）・全長（Nagasa）を、大きな牛刀の Attribute に、締めの判定の半径
--   （Saki）・全長（Nagasa）・今の切っ先の水平の距離（Ima）を、Folder の Attribute に、始めた奥義の数（Kaisu）・
--   出した包丁の数（Hocho）・大きな牛刀の数（Okina）・出さなかった包丁の数（Owatte は知ったときに終わっていた、Yameta は技が止まった、
--   Jogen は上限を超えた）・同時に出した部品の数の最大（BuhinSaidai）を書く。取っておく写しは Folder に入れない

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local KataMesh = require(ReplicatedStorage.Shared.KataMesh)
local KintonMitame = require(ReplicatedStorage.Shared.KintonMitame)
local KogekiYotei = require(ReplicatedStorage.Shared.KogekiYotei)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)

local KintonController = {}

local DEF = Config.KintonMitame
local FOLDER_NAME = "KintonMitame"
local HOCHO_NAME = "Hocho"
-- 大きな牛刀が手前に来たかを見る所（柄尻からの割合）と、払う間に透かす濃さの上限
local OKINA_TEN = { 0.1, 0.5, 0.95 }
local OKINA_HARAU_TEMAE = 0.5
local OKINA_NAME = "Okina"
local NETSU_NAME = "Netsu"
local WARE_NAME = "Ware"
local UP = Vector3.new(0, 1, 0)

-- 焼けた色の出し方。"Kasane" は貼り絵を外した同じ形を Neon で少し大きく重ね、冷めるにつれ透かす（貼り絵のある MeshPart では
-- Color が色を掛けないとみて、重ねにした。画面では確かめていない）。"Highlight" は包丁ごとの Highlight の塗り（エンジンが同時に描ける Highlight には上限があり、敵の体の光と取り合う）
local NETSU_HOSHIKI: "Kasane" | "Highlight" = "Kasane"
-- 重ねを元の形より各辺どれだけ大きくするか（スタッド。刃の薄い向きでも元の面とちらつかない厚み）、熱さから重ねの濃さへの曲がり
-- （濃さ = 熱さ ^ これ。小さいほど長く光る）、いちばん熱い時の重ねの透明度（貼り絵の包丁の形を透かして見せる）
local KASANE_YOYU = 0.06
local ATSUI_KATA = 0.4
local ATSUI_TOUMEI = 0.35
-- 冷めた鋼の材質と照り
local MI_MATERIAL = Enum.Material.SmoothPlastic
local MI_HANSHA = 0.2
-- メッシュが届いていない時の代わりの板（全長に対する刃の幅と厚み）と色
local KARI_HABA = 0.22
local KARI_ATSUMI = 0.03
local KARI_IRO = Color3.fromRGB(150, 155, 165)
-- 牛刀の払いの帯の付け根（柄尻から全長の割合）、刃先と内の帯の境、刃先の帯の付く所（峰から刃の幅の割合）、切っ先の高さ（同じ）
local KISEKI_UCHI = 0.65
local KISEKI_NAKA = 0.88
local KISEKI_HASAKI = 0.85
local KISEKI_KISSAKI = 0.45
-- 地割れの板の厚みと地面からの浮き、焼ける円の直径の下限
local WARE_ATSUMI = 0.05
local WARE_UKI = 0.06
local NETSU_SAISHO = 0.2
-- 地割れの板を片付けるまでの秒（土と火花が落ち切る）
local WARE_NOKORU = 0.9
-- 1 フレームに前もって作る写しの数と、片付けて取っておく所へ返す写しの数
local TSUKURU_HITOKOMA = 6
local KAESU_HITOKOMA = 6
-- 取っておく写しの数の上限（包丁・牛刀は全長ごと、地割れの板は全部で）
local KATANA_JOGEN = 12
local WARE_JOGEN = 32
-- 地面を探す範囲（スタッド）
local JIMEN_ABOVE = 5
local JIMEN_BELOW = 50
-- 火花の秒と速さと広がり（度）と重力（スタッド/秒^2）と大きさ（スタッド）
local HIBANA_LIFETIME = NumberRange.new(0.25, 0.5)
local HIBANA_SPEED = NumberRange.new(10, 24)
local HIBANA_SPREAD = Vector2.new(35, 35)
local HIBANA_GRAVITY = Vector3.new(0, -60, 0)
local HIBANA_SIZE = 0.55
-- 土くれの秒と速さと広がり（度）と重力と大きさ（出始めと終わり）
local TSUCHI_LIFETIME = NumberRange.new(0.45, 0.8)
local TSUCHI_SPEED = NumberRange.new(10, 20)
local TSUCHI_SPREAD = Vector2.new(30, 30)
local TSUCHI_GRAVITY = Vector3.new(0, -70, 0)
local TSUCHI_SIZE = NumberSequence.new(1.2, 0.7)

-- 決まりの向き（切っ先 +Y・刃先 +X・刃の面の法線 Z。KataMesh の hosei）を、包丁の枠（柄尻が原点、-Z が切っ先、+Y が峰、-Y が刃）へ
-- 置く回転
local WAKU_KARA = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, -1, 0), Vector3.new(0, 0, -1), Vector3.new(1, 0, 0))

local function iroOf(name: string): Color3
	local iro = DEF.Iro[name]
	return Color3.fromRGB(iro[1], iro[2], iro[3])
end

-- 包丁か牛刀の写し 1 つ
type Katana = {
	key: string,
	model: Model,
	mi: BasePart,
	parts: { BasePart },
	atsui: BasePart?,
	highlight: Highlight?,
	-- メッシュが届く前の代わりの板か
	kari: boolean,
	-- 牛刀だけ。払いの帯と、切っ先の火花と星
	trails: { Trail },
	hibana: ParticleEmitter?,
	kirari: ParticleEmitter?,
	-- 焼けた色の重ねの今の透明度と、冷め切ったか
	netsuToumei: number,
	sameta: boolean,
}

-- 地面に寝かせた絵の板（地割れ・足元の焼ける円）
type Ware = {
	part: Part,
	label: ImageLabel,
	hibana: ParticleEmitter,
	tsuchi: ParticleEmitter,
}

type WareItem = {
	ware: Ware,
	-- 出したサーバーの時刻
	at: number,
}

type Okina = {
	katana: Katana,
	center: Vector3,
	kamae: number,
	-- 払う間の火花を出しているか
	hibanaDeteiru: boolean,
	-- カメラの手前に来て透かしている濃さ（LocalTransparencyModifier）
	temae: number,
}

type Kai = {
	character: Model,
	hajime: number,
	yotei: KintonMitame.Yotei,
	-- 次に出す輪の番号
	tsugi: number,
	yameta: boolean,
	uchiageta: boolean,
	netsu: Ware?,
	okina: Okina?,
	okinaDeta: boolean,
	kirari: number,
	hibanaDeta: boolean,
}

type Hocho = {
	kai: Kai,
	katana: Katana,
	-- 落ち着いた所
	sue: CFrame,
	-- 沈めている深さ（スタッド）
	takasa: number,
	-- 抜け始めるサーバーの時刻と、打ち上げる時刻、途中で沈め始める秒
	at: number,
	uchiage: number?,
	nokori: number?,
	zure: number,
	-- 透かしている濃さ（LocalTransparencyModifier）
	toumei: number,
}

local container: Folder? = nil
local genkei: { [string]: { model: Model, kari: boolean } } = {}
local wareGenkei: Part? = nil
local katanaOki: { [string]: { Katana } } = {}
-- 取っておく写しと、作るのを待っている写しの数（全長ごと）
local junbi: { [string]: number } = {}
local wareOki: { Ware } = {}
local wareJunbi = 0
local tsukuruMachi: { () -> () } = {}
local kaesuMachi: { Katana } = {}
local lastHajime: { [Model]: number } = {}
local kaiList: { Kai } = {}
local hochoList: { Hocho } = {}
local wareList: { WareItem } = {}
local kazu: { [string]: number } =
	{ Kaisu = 0, Hocho = 0, Okina = 0, Owatte = 0, Yameta = 0, Jogen = 0, BuhinSaidai = 0 }
-- 今出している部品の数
local ikiteiru = 0

local function folderOf(): Folder
	local folder = container
	if folder and folder.Parent then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	for name, value in kazu do
		created:SetAttribute(name, value)
	end
	created.Parent = workspace
	container = created
	return created
end

local function count(name: string, amount: number?)
	kazu[name] += amount or 1
	folderOf():SetAttribute(name, kazu[name])
end

local function saidaiWoKaku()
	count("BuhinSaidai", math.max(ikiteiru - kazu.BuhinSaidai, 0))
end

-- 部品を固定し、当たり判定・接触・空間クエリ・影から外す
local function koteiSuru(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
end

local function hibanaOf(spread: Vector2?): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	emitter.Lifetime = HIBANA_LIFETIME
	emitter.Speed = HIBANA_SPEED
	emitter.SpreadAngle = spread or HIBANA_SPREAD
	emitter.Acceleration = HIBANA_GRAVITY
	emitter.Drag = 1
	emitter.Color = ColorSequence.new(iroOf("Hibana"), iroOf("HibanaSaki"))
	emitter.Size = NumberSequence.new(HIBANA_SIZE, 0.05)
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	emitter.EmissionDirection = Enum.NormalId.Top
	return emitter
end

-- ReplicatedStorage の KataMesh のメッシュの元（サーバーの KataMeshService が作る）。まだ無ければ nil
local function meshMotoOf(name: string): BasePart?
	local oki = ReplicatedStorage:FindFirstChild(KataMesh.FOLDER)
	local moto = if oki then oki:FindFirstChild(name) else nil
	return if moto and moto:IsA("BasePart") then moto else nil
end

-- hosei で決まりの向きへ回したときの、大きさ size の箱の X・Y・Z の幅
local function kimariSizeOf(hosei: CFrame, size: Vector3): Vector3
	return hosei:VectorToWorldSpace(Vector3.xAxis):Abs() * size.X
		+ hosei:VectorToWorldSpace(Vector3.yAxis):Abs() * size.Y
		+ hosei:VectorToWorldSpace(Vector3.zAxis):Abs() * size.Z
end

-- 牛刀の払いの帯 1 本（a から b へ。透明度 toumei で出し始め、消えていく）
local function kisekiOf(a: Attachment, b: Attachment, toumei: number, oya: Instance): Trail
	local def = DEF.Okina.Kiseki
	local trail = Instance.new("Trail")
	trail.Attachment0 = a
	trail.Attachment1 = b
	trail.Enabled = false
	trail.FaceCamera = false
	trail.Lifetime = def.Nokori
	trail.MinLength = 0
	trail.LightEmission = def.Hikari
	trail.LightInfluence = 0
	trail.Color = ColorSequence.new(Color3.fromRGB(def.Iro[1], def.Iro[2], def.Iro[3]))
	trail.Transparency = NumberSequence.new(toumei, 1)
	trail.Parent = oya
	return trail
end

-- 牛刀の写す元に、払いの帯と切っ先の火花と星を付ける。model はピボットが原点（枠の座標がそのまま世界の座標）
local function okinaKazari(mi: BasePart, nagasa: number, haba: number)
	local function tsukeru(name: string, wariai: number, takasa: number): Attachment
		local attachment = Instance.new("Attachment")
		attachment.Name = name
		attachment.CFrame = mi.CFrame:ToObjectSpace(CFrame.new(0, -haba * takasa, -nagasa * wariai))
		attachment.Parent = mi
		return attachment
	end
	local uchi = tsukeru("Uchi", KISEKI_UCHI, KISEKI_HASAKI)
	local naka = tsukeru("Naka", KISEKI_NAKA, KISEKI_HASAKI)
	local saki = tsukeru("Saki", 1, KISEKI_KISSAKI)
	local def = DEF.Okina
	kisekiOf(uchi, naka, def.Kiseki.UchiToumei, mi)
	kisekiOf(naka, saki, def.Kiseki.Toumei, mi)
	local hibana = hibanaOf(Vector2.new(70, 70))
	hibana.Name = "Hibana"
	hibana.Parent = saki
	local kirari = Instance.new("ParticleEmitter")
	kirari.Name = "Kirari"
	kirari.Rate = 0
	kirari.Lifetime = NumberRange.new(def.Kirari.Byo)
	kirari.Speed = NumberRange.new(0)
	kirari.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.35, def.Kirari.Okisa),
		NumberSequenceKeypoint.new(1, 0),
	})
	kirari.Rotation = NumberRange.new(0, 90)
	kirari.LightEmission = 1
	kirari.LightInfluence = 0
	kirari.Color = ColorSequence.new(iroOf("Kirari"))
	kirari.Parent = saki
end

-- 全長 nagasa の包丁（name は KataMesh の名前）の写す元。柄尻が Model のピボット。メッシュが届いていなければ代わりの板
local function genkeiOf(name: string, nagasa: number): { model: Model, kari: boolean }
	local moto = meshMotoOf(name)
	local key = `{name}:{nagasa}:{if moto then "mesh" else "kari"}`
	local cached = genkei[key]
	if cached then
		return cached
	end
	local model = Instance.new("Model")
	local mi: BasePart
	local haba: number
	if moto then
		local def = KataMesh.HYO[name]
		local hosei = def.hosei or CFrame.identity
		local motoNagasa = def.nagasa or kimariSizeOf(hosei, moto.Size).Y
		local copy = moto:Clone()
		copy.Size = moto.Size * (nagasa / math.max(motoNagasa, 1e-3))
		haba = kimariSizeOf(hosei, copy.Size).X
		copy.CFrame = CFrame.new(0, -haba / 2, -nagasa / 2) * WAKU_KARA * hosei
		copy.Material = MI_MATERIAL
		copy.Reflectance = MI_HANSHA
		mi = copy
	else
		haba = KARI_HABA * nagasa
		local part = Instance.new("Part")
		part.Size = Vector3.new(KARI_ATSUMI * nagasa, haba, nagasa)
		part.CFrame = CFrame.new(0, -haba / 2, -nagasa / 2)
		part.Color = KARI_IRO
		part.Material = Enum.Material.Metal
		mi = part
	end
	mi.Name = "Mi"
	mi.Transparency = 0
	koteiSuru(mi)
	mi.Parent = model
	if NETSU_HOSHIKI == "Kasane" then
		local atsui = mi:Clone()
		atsui.Name = "Atsui"
		if atsui:IsA("MeshPart") then
			atsui.TextureID = ""
		end
		atsui.Size = mi.Size + Vector3.one * KASANE_YOYU
		atsui.Material = Enum.Material.Neon
		atsui.Reflectance = 0
		atsui.Transparency = 1
		atsui.Parent = model
	else
		local highlight = Instance.new("Highlight")
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.OutlineTransparency = 1
		highlight.FillTransparency = 1
		highlight.Enabled = false
		highlight.Parent = model
	end
	if name == KataMesh.GYUTO then
		okinaKazari(mi, nagasa, haba)
	end
	model.WorldPivot = CFrame.identity
	local made = { model = model, kari = moto == nil }
	genkei[key] = made
	return made
end

local function katanaWoTsukuru(name: string, nagasa: number): Katana
	local moto = genkeiOf(name, nagasa)
	local model = moto.model:Clone()
	local parts: { BasePart } = {}
	local trails: { Trail } = {}
	for _, child in model:GetDescendants() do
		if child:IsA("BasePart") then
			table.insert(parts, child)
		elseif child:IsA("Trail") then
			table.insert(trails, child)
		end
	end
	return {
		key = `{name}:{nagasa}`,
		model = model,
		mi = model:FindFirstChild("Mi") :: BasePart,
		parts = parts,
		atsui = model:FindFirstChild("Atsui") :: BasePart?,
		highlight = model:FindFirstChildOfClass("Highlight"),
		kari = moto.kari,
		trails = trails,
		hibana = model:FindFirstChild("Hibana", true) :: ParticleEmitter?,
		kirari = model:FindFirstChild("Kirari", true) :: ParticleEmitter?,
		netsuToumei = 1,
		sameta = true,
	}
end

-- 取っておいた写しを 1 つ取る。無ければ今作る
local function toru(name: string, nagasa: number): Katana
	local key = `{name}:{nagasa}`
	local list = katanaOki[key]
	while list and #list > 0 do
		local katana = table.remove(list) :: Katana
		junbi[key] -= 1
		-- 代わりの板を取っておいた後にメッシュが届いたら、作り直す
		if katana.kari and meshMotoOf(name) then
			katana.model:Destroy()
			continue
		end
		return katana
	end
	return katanaWoTsukuru(name, nagasa)
end

-- 全長 nagasa の写しを hoshii 個まで取っておくよう、作る仕事を並べる（溜めの間に少しずつ作る）
local function junbiSuru(name: string, nagasa: number, hoshii: number)
	local key = `{name}:{nagasa}`
	while (junbi[key] or 0) < hoshii do
		junbi[key] = (junbi[key] or 0) + 1
		table.insert(tsukuruMachi, function()
			local list = katanaOki[key]
			if not list then
				list = {}
				katanaOki[key] = list
			end
			table.insert(list, katanaWoTsukuru(name, nagasa))
		end)
	end
end

-- 写しを取っておく所へ返す（多ければ消す）
local function kaesu(katana: Katana)
	katana.model.Parent = nil
	local list = katanaOki[katana.key]
	if not list then
		list = {}
		katanaOki[katana.key] = list
	end
	if #list < KATANA_JOGEN then
		table.insert(list, katana)
		junbi[katana.key] = (junbi[katana.key] or 0) + 1
	else
		katana.model:Destroy()
	end
end

-- 写しを出す前に、見た目を出し始めの様子へ戻す（焼けた色で、透かす濃さ toumei）
local function hajimeru(katana: Katana, toumei: number)
	for _, part in katana.parts do
		part.LocalTransparencyModifier = toumei
	end
	katana.mi.Transparency = 0
	katana.netsuToumei = ATSUI_TOUMEI
	katana.sameta = false
	local atsui = katana.atsui
	if atsui then
		atsui.Color = iroOf("Atsui")
		atsui.Transparency = ATSUI_TOUMEI
	end
	local highlight = katana.highlight
	if highlight then
		highlight.FillColor = iroOf("Atsui")
		highlight.FillTransparency = ATSUI_TOUMEI
		highlight.Enabled = true
	end
	for _, trail in katana.trails do
		trail.Enabled = false
		trail:Clear()
	end
end

-- 熱さ atsusa（1 で焼けた鉄、0 で冷めた鋼）の色。赤橙 → 橙 → 暗い赤
local function netsuIroOf(atsusa: number): Color3
	if atsusa > 0.5 then
		return iroOf("Daidai"):Lerp(iroOf("Atsui"), (atsusa - 0.5) * 2)
	end
	return iroOf("Akai"):Lerp(iroOf("Daidai"), atsusa * 2)
end

-- 抜け始めてから t 秒の熱さで、焼けた色を替える。冷め切ったら、次のコマから触らない
local function samasu(katana: Katana, t: number, bai: number)
	if katana.sameta then
		return
	end
	local atsusa = KintonMitame.atsusaOf(t, bai)
	local iro = netsuIroOf(atsusa)
	local toumei = ATSUI_TOUMEI + (1 - ATSUI_TOUMEI) * (1 - atsusa ^ ATSUI_KATA)
	katana.netsuToumei = toumei
	katana.sameta = atsusa <= 0
	local atsui = katana.atsui
	if atsui then
		atsui.Color = iro
		atsui.Transparency = toumei
	end
	local highlight = katana.highlight
	if highlight then
		highlight.FillColor = iro
		highlight.FillTransparency = toumei
		highlight.Enabled = not katana.sameta
	end
end

-- 写しの全体の透明度（打ち上げ・消える時）。焼けた色の重ねは、冷めた分の透明度より濃くしない
local function sukasu(katana: Katana, toumei: number)
	katana.mi.Transparency = toumei
	local atsui = katana.atsui
	if atsui then
		atsui.Transparency = math.max(toumei, katana.netsuToumei)
	end
end

-- 地割れの板の写す元。上の面に絵（SurfaceGui）を貼り、真ん中から火花と土くれを散らす
local function wareGenkeiOf(): Part
	local cached = wareGenkei
	if cached then
		return cached
	end
	local part = Instance.new("Part")
	part.Name = WARE_NAME
	part.Size = Vector3.new(1, WARE_ATSUMI, 1)
	part.Transparency = 1
	koteiSuru(part)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.LightInfluence = 0
	gui.Brightness = DEF.Ware.Hikari
	gui.ResetOnSpawn = false
	local label = Instance.new("ImageLabel")
	label.Name = "E"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Image = ArashiDogu.KINTON_WARE.image
	label.ImageRectSize = Vector2.one * (ArashiDogu.KINTON_WARE.px or 256)
	label.ImageTransparency = 1
	label.Parent = gui
	gui.Parent = part
	local kuchi = Instance.new("Attachment")
	kuchi.Name = "Kuchi"
	kuchi.Parent = part
	local hibana = hibanaOf()
	hibana.Name = "Hibana"
	hibana.Parent = kuchi
	local tsuchi = ArashiDogu.tsubu(kuchi, {
		Name = "Tsuchi",
		Rate = 0,
		Color = ColorSequence.new(iroOf("Tsuchi")),
		LightInfluence = 1,
		Lifetime = TSUCHI_LIFETIME,
		Speed = TSUCHI_SPEED,
		SpreadAngle = TSUCHI_SPREAD,
		Acceleration = TSUCHI_GRAVITY,
		Size = TSUCHI_SIZE,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-240, 240),
		EmissionDirection = Enum.NormalId.Top,
	}, ArashiDogu.TSUCHI)
	tsuchi.Enabled = true
	wareGenkei = part
	return part
end

local function wareWoTsukuru(): Ware
	local part = wareGenkeiOf():Clone()
	local kuchi = part:FindFirstChild("Kuchi") :: Attachment
	return {
		part = part,
		label = (part:FindFirstChildOfClass("SurfaceGui") :: SurfaceGui):FindFirstChild("E") :: ImageLabel,
		hibana = kuchi:FindFirstChild("Hibana") :: ParticleEmitter,
		tsuchi = kuchi:FindFirstChild("Tsuchi") :: ParticleEmitter,
	}
end

local function wareJunbiSuru(hoshii: number)
	while wareJunbi < hoshii do
		wareJunbi += 1
		table.insert(tsukuruMachi, function()
			table.insert(wareOki, wareWoTsukuru())
		end)
	end
end

-- 地割れの絵の ban 番目のコマを、地面の位置 position に、外への向き soto へ向けて 1 辺 okisa で寝かせる。火花と土くれを散らす
local function wareWoDasu(
	position: Vector3,
	soto: Vector3,
	okisa: number,
	ban: number,
	hibana: number,
	tsuchi: number
): Ware
	local ware = table.remove(wareOki)
	if ware then
		wareJunbi -= 1
	else
		ware = wareWoTsukuru()
	end
	local at = position + UP * WARE_UKI
	ware.part.Name = WARE_NAME
	ware.part.Size = Vector3.new(okisa, WARE_ATSUMI, okisa)
	ware.part.CFrame = CFrame.lookAt(at, at + soto)
	ArashiDogu.komaWoKaeru(ware.label, ArashiDogu.KINTON_WARE, ban)
	ware.label.ImageColor3 = iroOf("Ware")
	ware.label.ImageTransparency = DEF.Ware.Toumei
	ware.part.Parent = folderOf()
	if hibana > 0 then
		ware.hibana:Emit(hibana)
	end
	if tsuchi > 0 then
		ware.tsuchi:Emit(tsuchi)
	end
	ikiteiru += 1
	return ware
end

local function wareWoKaesu(ware: Ware)
	ikiteiru -= 1
	ware.part.Parent = nil
	if #wareOki < WARE_JOGEN then
		table.insert(wareOki, ware)
		wareJunbi += 1
	else
		ware.part:Destroy()
	end
end

-- 今のカメラから見た、位置 position の包丁の透かす濃さ。fallback は見ている人の体が無いときの奥行きの基準の位置
local function temaeNow(position: Vector3, fallback: Vector3): number
	local camera = workspace.CurrentCamera
	if not camera then
		return 0
	end
	local cf = camera.CFrame
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local kara = position - cf.Position
	local look = cf.LookVector
	return KintonMitame.temaeOf(
		kara:Dot(look),
		((if root then root.Position else fallback) - cf.Position):Dot(look),
		kara:Dot(cf.RightVector)
	)
end

-- (x, z) の地面の高さ。無ければ体の高さから JimenSage だけ下げる
local function jimenOf(x: number, y: number, z: number, excluded: { Instance }): number
	local hit = Ground.raycast(Vector3.new(x, y + JIMEN_ABOVE, z), Vector3.new(0, -JIMEN_BELOW, 0), excluded)
	return if hit then hit.Position.Y else y - DEF.JimenSage
end

-- 輪 wa の包丁を地面から抜く。now はサーバーの時刻
local function waWoDasu(kai: Kai, wa: KintonMitame.WaYotei, root: BasePart, now: number)
	local bai = kai.yotei.bai
	local at = kai.hajime + wa.at
	local center = root.Position
	local excluded = Ground.excludedOf()
	local camera = workspace.CurrentCamera
	local cameraCFrame = if camera then camera.CFrame else nil
	local nagasa = wa.nagasa
	local takasaBun = nagasa * math.sin(KintonMitame.mizuheiOf())
	local wareOkisa = math.min(DEF.Ware.Okisa * nagasa, DEF.Ware.Saidai)
	for index, haichi in KintonMitame.haichiOf(wa) do
		if ikiteiru + KintonMitame.HOCHO_BUHIN > DEF.BuhinJogen then
			count("Jogen")
			continue
		end
		local soto: Vector3 = KintonMitame.sotoOf(haichi.kaku) :: any
		local x = center.X + soto.X * haichi.moto
		local z = center.Z + soto.Z * haichi.moto
		local jimen = jimenOf(x, center.Y, z, excluded)
		local position = Vector3.new(x, jimen + DEF.Uki, z)
		local toCamera = if cameraCFrame then cameraCFrame.Position - position else Vector3.zero
		local right, up, back = KintonMitame.jikuOf(haichi.kaku, haichi.mizuhei, toCamera :: any)
		local sue = CFrame.fromMatrix(position, right :: any, up :: any, back :: any)
		local toumei = temaeNow(position, center)
		local katana = toru(KataMesh.HOCHO, nagasa)
		local model = katana.model
		model.Name = HOCHO_NAME
		model:SetAttribute("Wa", wa.bango)
		model:SetAttribute("Moto", haichi.moto)
		model:SetAttribute("Saki", haichi.saki)
		model:SetAttribute("Nagasa", nagasa)
		hajimeru(katana, toumei)
		local takasa = takasaBun + DEF.Uki
		local zure = KintonMitame.ageOf(now - at, takasa, bai)
		model:PivotTo(sue + Vector3.new(0, zure, 0))
		model.Parent = folderOf()
		local ware =
			wareWoDasu(Vector3.new(x, jimen, z), soto, wareOkisa, wa.bango + index, DEF.Ware.Hibana, DEF.Ware.Tsuchi)
		table.insert(wareList, { ware = ware, at = now })
		ikiteiru += #katana.parts
		count("Hocho")
		table.insert(hochoList, {
			kai = kai,
			katana = katana,
			sue = sue,
			takasa = takasa,
			at = at,
			uchiage = nil,
			nokori = nil,
			zure = zure,
			toumei = toumei,
		})
	end
	saidaiWoKaku()
end

-- 輪の包丁を今の時刻 now へ動かす。終わったら false
local function hochoWoUgokasu(item: Hocho, now: number): boolean
	local katana = item.katana
	local model = katana.model
	if model.Parent == nil then
		return false
	end
	local bai = item.kai.yotei.bai
	local t = now - item.at
	samasu(katana, t, bai)
	local uchiage = item.uchiage
	if uchiage and now >= uchiage then
		local age, kaiten, toumei, owari = KintonMitame.tobiOf(now - uchiage, bai)
		if owari then
			return false
		end
		model:PivotTo(
			CFrame.new(item.sue.Position + Vector3.new(0, age, 0)) * CFrame.Angles(0, kaiten, 0) * item.sue.Rotation
		)
		sukasu(katana, toumei)
		return true
	end
	local zure, owari = KintonMitame.ageOf(t, item.takasa, bai, item.nokori)
	if owari then
		return false
	end
	if zure ~= item.zure then
		item.zure = zure
		model:PivotTo(item.sue + Vector3.new(0, zure, 0))
	end
	-- 奥義の途中でカメラを回しても、すぐ前に来た包丁で画面を塞がない
	local toumei = temaeNow(item.sue.Position, item.sue.Position)
	if toumei ~= item.toumei then
		item.toumei = toumei
		for _, part in katana.parts do
			part.LocalTransparencyModifier = toumei
		end
	end
	return true
end

-- 地割れの板を、出してからの秒で薄くし、土と火花が落ち切ったら返す。終わったら false
local function wareWoUgokasu(item: WareItem, now: number): boolean
	local t = now - item.at
	if t >= WARE_NOKORU then
		wareWoKaesu(item.ware)
		return false
	end
	local def = DEF.Ware
	local u = math.clamp(t / def.Byo, 0, 1)
	local label = item.ware.label
	if label.ImageTransparency < 1 then
		label.ImageTransparency = def.Toumei + (1 - def.Toumei) * u * u
		label.ImageColor3 = iroOf("Akai"):Lerp(iroOf("Ware"), 1 - u)
	end
	return true
end

-- 足元の地面が焼ける地割れの絵を、行動の開始から t 秒の大きさと濃さにする
local function netsuWoUgokasu(kai: Kai, root: BasePart, t: number)
	local yotei = kai.yotei
	local def = DEF.Netsu
	if t < yotei.netsuKara or t >= yotei.netsuKie then
		local netsu = kai.netsu
		if netsu then
			kai.netsu = nil
			wareWoKaesu(netsu)
		end
		return
	end
	local ware = kai.netsu
	if not ware then
		local position = root.Position
		local look = root.CFrame.LookVector
		local jimen = jimenOf(position.X, position.Y, position.Z, Ground.excludedOf())
		ware = wareWoDasu(
			Vector3.new(position.X, jimen, position.Z),
			Vector3.new(look.X, 0, look.Z + 1e-3).Unit,
			NETSU_SAISHO,
			math.floor(kai.hajime * 7),
			0,
			0
		)
		ware.part.Name = NETSU_NAME
		kai.netsu = ware
		saidaiWoKaku()
	end
	local hiro = math.clamp((t - yotei.netsuKara) / math.max(yotei.netsuMade - yotei.netsuKara, 1e-3), 0, 1)
	local kie = math.clamp((t - yotei.netsuMade) / math.max(yotei.netsuKie - yotei.netsuMade, 1e-3), 0, 1)
	local chokkei = math.max(def.Hankei * 2 * (1 - (1 - hiro) ^ 2), NETSU_SAISHO)
	ware.part.Size = Vector3.new(chokkei, WARE_ATSUMI, chokkei)
	ware.label.ImageTransparency = def.Toumei + (1 - def.Toumei) * kie
end

-- 大きな牛刀を出す。カメラの向こう側に構える
local function okinaWoDasu(kai: Kai, root: BasePart): Okina?
	local yotei = kai.yotei.okina
	if ikiteiru + KintonMitame.OKINA_BUHIN > DEF.BuhinJogen then
		count("Jogen")
		return nil
	end
	local camera = workspace.CurrentCamera
	local look = if camera then camera.CFrame.LookVector else root.CFrame.LookVector
	local kamae = math.atan2(look.Z, look.X) + math.rad(DEF.Okina.KamaeKaku)
	local katana = toru(KataMesh.GYUTO, yotei.nagasa)
	local model = katana.model
	model.Name = OKINA_NAME
	model:SetAttribute("Saki", yotei.hankei)
	model:SetAttribute("Nagasa", yotei.nagasa)
	hajimeru(katana, 0)
	local kirari = katana.kirari
	if kirari then
		kirari.Lifetime = NumberRange.new(DEF.Okina.Kirari.Byo * kai.yotei.bai)
	end
	local hibana = katana.hibana
	if hibana then
		hibana.Rate = 0
	end
	model.Parent = folderOf()
	ikiteiru += #katana.parts
	count("Okina")
	saidaiWoKaku()
	return { katana = katana, center = root.Position, kamae = kamae, hibanaDeteiru = false, temae = 0 }
end

local function okinaWoKesu(kai: Kai)
	local okina = kai.okina
	if okina then
		kai.okina = nil
		ikiteiru -= #okina.katana.parts
		for _, trail in okina.katana.trails do
			trail.Enabled = false
		end
		kaesu(okina.katana)
	end
end

-- 大きな牛刀を行動の開始から t 秒の所へ動かす
local function okinaWoUgokasu(kai: Kai, okina: Okina, t: number)
	local yotei = kai.yotei.okina
	local katana = okina.katana
	local jotai = KintonMitame.okinaOf(yotei, t, okina.kamae)
	if not jotai or katana.model.Parent == nil then
		okinaWoKesu(kai)
		return
	end
	samasu(katana, t - yotei.deru, kai.yotei.bai)
	local soto: Vector3 = KintonMitame.sotoOf(jotai.kaku) :: any
	local position = okina.center + soto * DEF.Okina.Hankei + Vector3.new(0, jotai.age, 0)
	local right, up, back = KintonMitame.jikuOf(jotai.kaku, jotai.mizuhei)
	katana.model:PivotTo(CFrame.fromMatrix(position, right :: any, up :: any, back :: any))
	katana.model:SetAttribute("Ima", jotai.saki)
	-- 刃が画面と体を塞ぐ間は透かす（柄・中ほど・切っ先のどれかが手前に来たら）。払う一瞬は、軌跡と一緒に刃が見えるように薄く残す
	local temae = 0
	for _, wari in OKINA_TEN do
		temae = math.max(temae, temaeNow(position + (-back :: any) * (yotei.nagasa * wari), okina.center))
	end
	temae = math.min(temae, if jotai.harau then OKINA_HARAU_TEMAE else DEF.Temae.Toumei)
	if temae ~= okina.temae then
		okina.temae = temae
		for _, part in katana.parts do
			part.LocalTransparencyModifier = temae
		end
	end
	for _, trail in katana.trails do
		trail.Enabled = jotai.harau
	end
	-- 払う間は切っ先から火花を出し続ける
	local hibana = katana.hibana
	if hibana and okina.hibanaDeteiru ~= jotai.harau then
		okina.hibanaDeteiru = jotai.harau
		hibana.Rate = if jotai.harau then DEF.Okina.HibanaRate else 0
	end
	if jotai.toumei > 0 then
		sukasu(katana, jotai.toumei)
	end
	-- 切っ先の星は、払う直前と余韻の終わりに1回ずつ
	local kirari = katana.kirari
	local kirariMae = DEF.Okina.Kirari.Mae * kai.yotei.bai
	if kai.kirari == 0 and t >= yotei.harai - kirariMae then
		kai.kirari = 1
		if kirari then
			kirari:Emit(1)
		end
	elseif kai.kirari == 1 and t >= yotei.yoin - kirariMae then
		kai.kirari = 2
		if kirari then
			kirari:Emit(1)
		end
	end
	if not kai.hibanaDeta and t >= yotei.shime then
		kai.hibanaDeta = true
		if hibana then
			hibana:Emit(DEF.Okina.Hibana)
		end
	end
end

-- 締めの判定の前に技が止まった。次の輪と大きな牛刀を出さず、立っている包丁を沈める
local function yameru(kai: Kai, now: number)
	if kai.yameta then
		return
	end
	kai.yameta = true
	for index = kai.tsugi, #kai.yotei.wa do
		count("Yameta", kai.yotei.wa[index].kazu)
	end
	kai.tsugi = #kai.yotei.wa + 1
	okinaWoKesu(kai)
	local netsu = kai.netsu
	if netsu then
		kai.netsu = nil
		wareWoKaesu(netsu)
	end
	for _, item in hochoList do
		if item.kai == kai and not item.uchiage then
			local t = now - item.at
			if t < DEF.Nokori * kai.yotei.bai then
				item.nokori = t
			end
		end
	end
end

-- キャラクターの ID。見た目を当てた後はキャラクターの Attribute に、その前は Player の Attribute にある
local function characterIdOf(character: Model, player: Player): string
	for _, source in { character, player } :: { Instance } do
		local id = source:GetAttribute("CharacterId")
		if type(id) == "string" and Characters.get(id) then
			return id
		end
	end
	return Characters.DEFAULT_ID
end

-- 体 character が時刻 hajime（サーバーの時間軸）に始めた、予定 yotei の金遁を描き始める
local function kaiWoHajimeru(character: Model, hajime: number, yotei: KintonMitame.Yotei): Kai
	count("Kaisu")
	-- 溜めの間に、この奥義で出す写しを作っておく
	local wareKazu = 1
	for _, wa in yotei.wa do
		junbiSuru(KataMesh.HOCHO, wa.nagasa, wa.kazu)
		wareKazu += wa.kazu
	end
	junbiSuru(KataMesh.GYUTO, yotei.okina.nagasa, 1)
	wareJunbiSuru(math.min(wareKazu, WARE_JOGEN))
	local kai: Kai = {
		character = character,
		hajime = hajime,
		yotei = yotei,
		tsugi = 1,
		yameta = false,
		uchiageta = false,
		netsu = nil,
		okina = nil,
		okinaDeta = false,
		kirari = 0,
		hibanaDeta = false,
	}
	table.insert(kaiList, kai)
	return kai
end

local function shiru(character: Model, player: Player, hajime: number)
	if character:GetAttribute("Action") ~= "Ougi" then
		return
	end
	local id = characterIdOf(character, player)
	local definition = Characters.get(id)
	if not definition or definition.ougi ~= KintonMitame.OUGI then
		return
	end
	local duration = character:GetAttribute("ActionDuration")
	local timeline = KogekiYotei.of(id, "Ougi", nil, if type(duration) == "number" then duration else nil)
	local yotei = timeline and KintonMitame.yoteiOf(timeline)
	if not yotei then
		return
	end
	kaiWoHajimeru(character, hajime, yotei)
end

-- プレイヤーのキャラクターの ActionStartedAt の変化を見る
local function mimawaru(now: number)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local hajime = character and character:GetAttribute("ActionStartedAt")
		if character and character.Parent and type(hajime) == "number" and lastHajime[character] ~= hajime then
			local previous = lastHajime[character]
			lastHajime[character] = hajime
			if previous then
				for _, kai in kaiList do
					if kai.character == character and hajime < kai.hajime + kai.yotei.okina.shime then
						yameru(kai, now)
					end
				end
			end
			shiru(character, player, hajime)
		end
	end
	-- 消えたキャラクター（出現し直した前の体・退出した人・読み込みから外れた体）は忘れる
	for character in lastHajime do
		if character.Parent == nil then
			lastHajime[character] = nil
		end
	end
end

-- 奥義1回を今の時刻 now へ進める。終わったら false
local function kaiWoSusumeru(kai: Kai, now: number): boolean
	local t = now - kai.hajime
	local yotei = kai.yotei
	local character = kai.character
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if character.Parent == nil or not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		yameru(kai, now)
		return false
	end
	if kai.yameta then
		return false
	end
	netsuWoUgokasu(kai, root, t)
	while kai.tsugi <= #yotei.wa and t >= yotei.wa[kai.tsugi].at do
		local wa = yotei.wa[kai.tsugi]
		kai.tsugi += 1
		if t - wa.at < (DEF.Nokori + DEF.Shizumi) * yotei.bai then
			waWoDasu(kai, wa, root, now)
		else
			count("Owatte", wa.kazu)
		end
	end
	local okinaYotei = yotei.okina
	if not kai.okinaDeta and t >= okinaYotei.deru and t < okinaYotei.owari then
		kai.okinaDeta = true
		kai.okina = okinaWoDasu(kai, root)
	end
	local okina = kai.okina
	if okina then
		okinaWoUgokasu(kai, okina, t)
	end
	-- 回り切った時刻に立っている輪の包丁を打ち上げる
	if not kai.uchiageta and t >= okinaYotei.shime then
		kai.uchiageta = true
		for _, item in hochoList do
			-- 締めの判定の時刻より前に沈み始めた包丁は沈むまま（コマの遅れで結果を変えないよう、締めの判定の時刻で比べる）
			local uchiage = kai.hajime + okinaYotei.shime
			if item.kai == kai and uchiage - item.at < DEF.Nokori * yotei.bai then
				item.uchiage = uchiage
			end
		end
	end
	return t < okinaYotei.owari or kai.netsu ~= nil
end

-- 作る仕事と、返す写しを、1 フレームに決まった数だけ進める（打ち上げの終わりに一度に外すと、そのフレームだけ重い）
local function machiWoSusumeru()
	for _ = 1, TSUKURU_HITOKOMA do
		local shigoto = table.remove(tsukuruMachi, 1)
		if not shigoto then
			break
		end
		shigoto()
	end
	for _ = 1, KAESU_HITOKOMA do
		local katana = table.remove(kaesuMachi, 1)
		if not katana then
			break
		end
		kaesu(katana)
	end
end

local function update()
	local now = workspace:GetServerTimeNow()
	mimawaru(now)
	if #kaiList > 0 then
		local nokori: { Kai } = {}
		for _, kai in kaiList do
			if kaiWoSusumeru(kai, now) then
				table.insert(nokori, kai)
			end
		end
		kaiList = nokori
	end
	if #hochoList > 0 then
		local nokori: { Hocho } = {}
		for _, item in hochoList do
			if hochoWoUgokasu(item, now) then
				table.insert(nokori, item)
			else
				-- 返すまでの間も見えないよう、透かしておく
				ikiteiru -= #item.katana.parts
				for _, part in item.katana.parts do
					part.LocalTransparencyModifier = 1
				end
				table.insert(kaesuMachi, item.katana)
			end
		end
		hochoList = nokori
	end
	if #wareList > 0 then
		local nokori: { WareItem } = {}
		for _, item in wareList do
			if wareWoUgokasu(item, now) then
				table.insert(nokori, item)
			end
		end
		wareList = nokori
	end
	machiWoSusumeru()
end

-- 将の体 character が時刻 hajime（サーバーの時間軸）に始めた型 timeline の金遁を描き始める。描けない型なら nil
function KintonController.hajimeru(character: Model, hajime: number, timeline: ActionState.Timeline): Kai?
	local yotei = KintonMitame.yoteiOf(timeline, KintonMitame.kataBaiOf(timeline))
	return if yotei then kaiWoHajimeru(character, hajime, yotei) else nil
end

-- 将の型が終わった・止まった。締めの判定の前なら、次の輪と大きな牛刀を出さず、立っている包丁を沈める（締めの後なら、そのまま最後まで描く）
function KintonController.tomeru(kai: Kai)
	local now = workspace:GetServerTimeNow()
	if now < kai.hajime + kai.yotei.okina.shime then
		yameru(kai, now)
	end
end

-- 確かめる用に、1 フレームに掛かった秒の最大（ms）を Folder の Attribute の SaidaiMs に書く（重さ。Config.Omosa の Ms と比べる）
local saidaiMs = 0

function KintonController.start()
	folderOf()
	RunService.Heartbeat:Connect(function()
		local hajime = os.clock()
		update()
		local ms = (os.clock() - hajime) * 1000
		if ms > saidaiMs and ms > 0.05 then
			saidaiMs = ms
			folderOf():SetAttribute("SaidaiMs", math.floor(ms * 100) / 100)
		end
	end)
end

return KintonController
