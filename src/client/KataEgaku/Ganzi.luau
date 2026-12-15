--!strict
-- 岩爺（数珠・幻術）の通常 3 段の見た目の描き手（#429 の本人の依頼 2026-12-08「エフェクトない場合はなんらか術っぽいエフェクトが
-- 出るようにしといて」）。種類（型の Enshutsu の Kind）→ 描き手の表を返す（形と道具は KataEgakuDogu.luau。呼ぶのは
-- KataEnshutsuController）。描くだけで、当たり判定・ダメージ・予兆の印には触らない。乱舞（幻術 漆黒。種類 Shikkoku）と
-- 試験用の術（Genjutsu）は KataEnshutsuController が描くので、ここには無い。
--
-- 見分けは「紫の念」。乱舞の漆黒と同じ紫（型の Iro）と、淡い藤色（Iro2）。素材は KataKazari の絵（弦の筋・かすれた筆の跡・
-- 波紋）と、珠・気の粒の小さな部品、組み込みの粒の絵（きらめき）。Neon の板を並べた弧と面はやめた（#557）。
-- ここの関数は乱舞（GanziShikkoku。KataEnshutsuController と GanziArashi.luau）からは呼ばれない。
-- - GanziHarai（通常 1 段目。払い）: 当たりの時刻に、紫の念の弦（細い筋 3 本の絵の帯。面はカメラへ向く）が体の前を右から左へ
--   走る。弧の上に、数珠の珠の残光が端から順に灯って消える（Kazu 粒）
-- - GanziKaeshi（通常 2 段目。返し）: 同じ弦が左から右へ、右上がりに走る
-- - GanziKatsu（通常 3 段目。喝）: 予備動作の間、両の掌に紫の気の小さな玉が育ち、箱の前のほうの左右から気の粒（Kazu 粒）が掌へ
--   吸い寄せられる。箱の両の縁の内側には、細い念の筋が体のそばから箱の先まで伸びる（当たる向きと幅が、当たりの前に読める。
--   頭より上の高さに出し、足元の予兆を覆わない）。当たりの時刻に、掌の先から衝撃の波（前へ反った絵の帯が 2 本）が広がりながら
--   箱の先まで走り、体の奥で念の波紋が広がり、念の筋がひらめいて消える
--
-- 水平の位置は全部 GanziEnshutsu.luau（Shared）が決める。判定の箱（前へ Range・幅 Width）の中に収まることは
-- GanziEnshutsu.spec.luau が確かめる。時刻は bamen.timeline（予備動作と判定の時刻）と、型の Enshutsu の Nobi・Nokori から読み、
-- 秒を決め打ちにしない（ステージが型を速くしても、同じ割合で進む）。
-- 予備動作の間の見た目は、型を出し始めてからの秒と体の今の位置だけで姿が決まる（途中から見え始めても同じ姿になる。向き直りにも
-- 付いていく）。のけぞって型をやめた時は bamen.jotai.kesu が片付ける。
-- 部品の数（dogu.buhin。#317 の重さの記録は 1 フレームに作った数の最大）: 払い・返しは当たりのフレームに 7（弦の台 1・
-- 珠 5・粒の元 1）。喝は出し始めのフレームに 10（玉 2・筋 2・気の粒 6）、当たりのフレームに 4（波の台 2・波紋の台 1・粒の元 1）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local GanziEnshutsu = require(ReplicatedStorage.Shared.GanziEnshutsu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen
type Hako = GanziEnshutsu.Hako
type Ten = GanziEnshutsu.Ten

local SHIRO = Color3.new(1, 1, 1)
local UE = Vector3.new(0, 1, 0)

-- 念の弦（細い筋 3 本の絵の帯）: 走り始めの端と走り終わりの端の幅、帯の節の数（走る先がなめらかに進む細かさ）、
-- いちばん濃いときの透明度、光の足し込み、紫（Iro）へ藤色（Iro2）を混ぜる割合。珠の数の上限
local GEN_HABA0 = 1
local GEN_HABA1 = 2.2
local GEN_FUSHI = 12
local GEN_TOUMEI = 0.1
local GEN_HIKARI = 0.5
local GEN_MAZE = 0.35
local TAMA_MAX = 8
-- 念の弧の高さ（足もとから。周りを囲む下忍の頭より上）。払いは右の端から左の端へ下がり、返しは左の端から右の端へ上がる
local HARAI_HAJIME = 4.6
local HARAI_OWARI = 4.0
local KAESHI_HAJIME = 4.0
local KAESHI_OWARI = 4.8

-- 喝の掌の玉: 出し始めと当たりの直前の直径（体を隠さない小ささ）、当たりの直前に藤色へ寄せる割合、掌の骨から前への寄せ。
-- 骨の読めない体での位置（体から前・左右・足もとからの高さ）
local TE_HAJIME = 0.3
local TE_OWARI = 0.8
local TE_MAZE = 0.35
local TE_SAKI = 0.5
local TE_MAE = 1.4
local TE_YOKO = 0.9
local TE_TAKASA = 3.2
-- 念の筋の高さ（足もとから。足元の予兆より上、頭より上）と、出し始めと当たりの直前の透明度
local SUJI_TAKASA = 3.8
local SUJI_USUI = 0.65
local SUJI_KOI = 0.25
-- 気の粒の出る高さ（足もとから）と数の上限
local KI_TAKASA = 4.6
local KI_MAX = 8
-- 衝撃の波（前へ反った絵の帯。面はカメラへ向く）: 真ん中の高さ（足もとから）、1 本目と 2 本目からの幅・透明度、光の
-- 足し込み、1 本目の色で紫（Iro）へ藤色（Iro2）を混ぜる割合。カメラから見て操作キャラの手前に重なる所の透明度と、重なりを
-- 見る幅に足す体の幅の半分（#307）
local NAMI_TAKASA = 4
local NAMI_HABA = 1.8
local NAMI_ATO_HABA = 1.2
local NAMI_TOUMEI = 0.1
local NAMI_ATO_TOUMEI = 0.4
local NAMI_HIKARI = 0.55
local NAMI_MAZE = 0.4
local NAMI_TEMAE = 0.88
local NAMI_KARADA = 1.6
-- 波の濃さを決める点の数（帯を等分する。両端は透明）
local NAMI_TEN = 4
-- 喝の当たりの念の波紋（広がる絵の札。体の真ん中の高さから、カメラから見て体の奥へずらして出す）: 始めの大きさ、広がりきった
-- 大きさの上限（箱の幅まで）、奥へずらす幅
local HAMON_HAJIME = 2.5
local HAMON_MAX = 8
local HAMON_OKU = 2

local KAKUSU = NumberSequence.new(1)

-- 体の向き（水平）と、その右
local function mukiOf(root: BasePart): (Vector3, Vector3)
	local look = root.CFrame.LookVector
	local muki = Vector3.new(look.X, 0, look.Z)
	muki = if muki.Magnitude > 0.01 then muki.Unit else Vector3.new(0, 0, -1)
	return muki, Vector3.new(-muki.Z, 0, muki.X)
end

-- 足もとの点 moto から見た水平の位置 ten（前と右）と、足もとからの高さ takasa の、ワールドの位置
local function ichiOf(moto: Vector3, muki: Vector3, migi: Vector3, ten: Ten, takasa: number): Vector3
	return moto + muki * ten.mae + migi * ten.yoko + UE * takasa
end

-- 立てた細い部品を a から b へ張る。atsusa は水平の厚み、takasa は高さ
local function haru(part: Part, a: Vector3, b: Vector3, atsusa: number, takasa: number, toumei: number)
	local sa = b - a
	local nagasa = sa.Magnitude
	if nagasa < 0.05 or toumei >= 0.99 then
		part.Transparency = 1
		return
	end
	part.Size = Vector3.new(atsusa, takasa, nagasa)
	part.CFrame = CFrame.lookAt((a + b) / 2, b, UE)
	part.Transparency = toumei
end

local function kakusu(parts: { Part })
	for _, part in parts do
		part.Transparency = 1
	end
end

-- 最初の判定の時刻（型を出し始めてからの秒）。判定の無い型は予備動作の終わり
local function atariNoToki(bamen: Bamen): number
	local hits = ActionState.hits(bamen.timeline)
	return if hits[1] then hits[1].at else bamen.timeline.Startup
end

-- 体の中の、右と左の手の関節（骨の体は骨、R15 の体は部品。無ければ nil。掌の位置を読む）と、その今の位置
local function teWoSagasu(model: Model): { Instance? }
	local migi: Instance? = nil
	local hidari: Instance? = nil
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Bone") then
			if descendant.Name == "RightHand" then
				migi = migi or descendant
			elseif descendant.Name == "LeftHand" then
				hidari = hidari or descendant
			end
		end
	end
	if not migi then
		local part = model:FindFirstChild("RightHand")
		migi = if part and part:IsA("BasePart") then part else nil
	end
	if not hidari then
		local part = model:FindFirstChild("LeftHand")
		hidari = if part and part:IsA("BasePart") then part else nil
	end
	return { migi, hidari }
end

local function teNoIchi(te: Instance?): Vector3?
	if te and te:IsA("Bone") then
		return te.TransformedWorldCFrame.Position
	elseif te and te:IsA("BasePart") then
		return te.Position
	end
	return nil
end

-- 念の弦（通常 1・2 段目の当たり）。体の前の弧の上を、細い筋 3 本の絵の帯が端から端へ走り、珠の残光が端から順に灯る。
-- hidariHe なら右から左へ（払い）。高さは走り始めの端 takasa0 から走り終わりの端 takasa1 へ（足もとから）
local function nenNoKo(dogu: Dogu, bamen: Bamen, hidariHe: boolean, takasa0: number, takasa1: number)
	local hakoAru = GanziEnshutsu.hakoOf(bamen.kata)
	if not hakoAru then
		return
	end
	local hako: Hako = hakoAru
	local def = bamen.def
	local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
	local here = bamen.root.Position
	local moto = Vector3.new(here.X, bamen.ashimoto, here.Z)
	local muki, migi = mukiOf(bamen.root)
	local ko = GanziEnshutsu.koOf(hako)
	local function tenOf(u: number): Vector3
		return ichiOf(moto, muki, migi, GanziEnshutsu.koTenOf(ko, u, hidariHe), takasa0 + (takasa1 - takasa0) * u)
	end
	-- 弦の帯は、体を中心にした円の弧（KataKazari.koObi は右の端から左の端へ張る）。右の端と左の端の高さの差だけ円の面を
	-- 傾け、返し（左から右へ）は面を裏返して左の端から走らせる
	local migiTakasa = if hidariHe then takasa0 else takasa1
	local hidariTakasa = if hidariHe then takasa1 else takasa0
	local yoko = ko.hankei * math.sin(ko.hiraki / 2)
	local katamuki = if yoko > 0.01 then math.asin(math.clamp((migiTakasa - hidariTakasa) / (2 * yoko), -1, 1)) else 0
	local chushin = moto + UE * ((takasa0 + takasa1) / 2)
	local gen = KataKazari.koObi(
		dogu,
		CFrame.lookAt(chushin, chushin + muki) * CFrame.Angles(0, 0, katamuki + (if hidariHe then 0 else math.pi)),
		ko.hankei,
		0,
		ko.hiraki,
		GEN_HABA0,
		GEN_HABA1,
		KataKazari.E.GEN,
		iro:Lerp(iro2, GEN_MAZE),
		GEN_HIKARI
	)
	gen.beam.FaceCamera = true
	gen.beam.Segments = GEN_FUSHI
	local kazu = math.clamp(math.floor(def.Kazu), 1, TAMA_MAX)
	local tama: { Part } = {}
	local tamaIro = iro2:Lerp(SHIRO, 0.4)
	for ban = 1, kazu do
		local part = dogu.buhin(Vector3.new(1, 1, 1), tamaIro, 1)
		part.Shape = Enum.PartType.Ball
		part.Position = tenOf((GanziEnshutsu.tamaOf(def, kazu, ban, 0)))
		tama[ban] = part
	end
	dogu.tasu({
		hajime = os.clock(),
		nagasa = def.Nobi + def.Nokori,
		koshin = function(t: number)
			local saki, kosa = GanziEnshutsu.hashiriOf(def, t)
			if not saki or not kosa then
				return
			end
			KataKazari.obiWoMiseru(gen, saki, dogu.toumeiOf(GEN_TOUMEI, kosa))
			for ban, part in tama do
				-- 灯った時がいちばん大きく明るく、縮みながら消える
				local _, tomori = GanziEnshutsu.tamaOf(def, kazu, ban, t)
				if tomori <= 0 then
					part.Transparency = 1
					continue
				end
				local okisa = GanziEnshutsu.TAMA_OKISA * (0.4 + 0.6 * tomori)
				part.Size = Vector3.new(okisa, okisa, okisa)
				part.Transparency = dogu.toumeiOf(0, tomori * 2)
			end
		end,
		kesu = function()
			gen.dai:Destroy()
			dogu.kesuAll(tama)
		end,
	})
	-- 弧の真ん中（いちばん前）に、念のきらめきを少し（散る速さは小さく。箱の中で消える）
	dogu.chirasu(tenOf(0.5), dogu.KIRAMEKI, iro2, 6, 0.55, 2)
end

-- 喝の予備動作: 両の掌の気の玉、掌へ寄る気の粒、箱の両の縁の内側を伸びる念の筋
local function katsuHajime(dogu: Dogu, bamen: Bamen)
	local hakoAru = GanziEnshutsu.hakoOf(bamen.kata)
	if not hakoAru then
		return
	end
	local hako: Hako = hakoAru
	local def = bamen.def
	local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
	local yobi = bamen.timeline.Startup
	local atariAt = atariNoToki(bamen)
	local kazu = math.clamp(math.floor(def.Kazu), 1, KI_MAX)
	local te = teWoSagasu(bamen.model)
	local tama: { Part } = {}
	local suji: { Part } = {}
	for index = 1, 2 do
		local part = dogu.buhin(Vector3.new(1, 1, 1), iro, 1)
		part.Shape = Enum.PartType.Ball
		tama[index] = part
		suji[index] = dogu.buhin(Vector3.new(GanziEnshutsu.SUJI_FUTOSA, GanziEnshutsu.SUJI_FUTOSA, 1), iro, 1)
	end
	local ki: { Part } = {}
	for ban = 1, kazu do
		local part = dogu.buhin(Vector3.new(1, 1, 1), iro2, 1)
		part.Shape = Enum.PartType.Ball
		ki[ban] = part
	end
	-- 当たりの時の足もと・向き（念の筋は、当たりの後は体の動きに付いていかず、当たった箱の所でひらめいて消える）
	local tometa: { moto: Vector3, muki: Vector3, migi: Vector3 }? = nil
	bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		local here = root.Position
		local moto = Vector3.new(here.X, ashimoto, here.Z)
		local muki, migi = mukiOf(root)
		local ato = t - atariAt
		if ato >= 0 then
			-- 玉と粒は当たりで消える（衝撃の波に替わる）。筋は当たりで濃くなり、Nokori 秒で消える
			kakusu(tama)
			kakusu(ki)
			local kosa = 1 - ato / def.Nokori
			if kosa <= 0 then
				kakusu(suji)
				return
			end
			local ba = tometa
			if not ba then
				ba = { moto = moto, muki = muki, migi = migi }
				tometa = ba
			end
			local s = GanziEnshutsu.sujiOf(hako, yobi, t)
			for index, part in suji do
				local yoko = if index == 1 then s.yoko else -s.yoko
				haru(
					part,
					ichiOf(ba.moto, ba.muki, ba.migi, { mae = s.moto, yoko = yoko }, SUJI_TAKASA),
					ichiOf(ba.moto, ba.muki, ba.migi, { mae = s.saki, yoko = yoko }, SUJI_TAKASA),
					GanziEnshutsu.SUJI_FUTOSA,
					GanziEnshutsu.SUJI_FUTOSA,
					dogu.toumeiOf(SUJI_KOI * 0.4, kosa)
				)
			end
			return
		end
		if t < 0 then
			kakusu(tama)
			kakusu(ki)
			kakusu(suji)
			return
		end
		-- 当たりへ向かう進み（0〜1）
		local a = if atariAt > 0 then math.clamp(t / atariAt, 0, 1) else 1
		-- 両の掌の気の玉。掌の骨の少し前に置き、箱の外へは出さない。だんだん大きく、少し藤色へ
		local okisa = TE_HAJIME + (TE_OWARI - TE_HAJIME) * a * a + math.sin(t * 30) * 0.06
		local takasaGokei = 0
		for index, part in tama do
			local gawa = if index == 1 then 1 else -1
			local ichi = teNoIchi(te[index])
			local sa = if ichi then ichi - moto else muki * TE_MAE + migi * (gawa * TE_YOKO) + UE * TE_TAKASA
			local ten = GanziEnshutsu.osameru(hako, { mae = sa:Dot(muki) + TE_SAKI, yoko = sa:Dot(migi) }, okisa / 2)
			takasaGokei += sa.Y
			part.Size = Vector3.new(okisa, okisa, okisa)
			part.Color = iro:Lerp(iro2, TE_MAZE * a * a)
			part.Position = ichiOf(moto, muki, migi, ten, sa.Y)
			part.Transparency = dogu.toumeiOf(0.2, a * 4)
		end
		-- 気の粒。箱の前のほうの左右から掌の高さへ下りながら寄り、小さくなって玉に吸われる
		local teTakasa = takasaGokei / #tama
		for ban, part in ki do
			local ten, yori = GanziEnshutsu.kiOf(hako, yobi, kazu, ban, t)
			local tsubu = GanziEnshutsu.KI_OKISA * (1 - 0.6 * yori)
			part.Size = Vector3.new(tsubu, tsubu, tsubu)
			part.Position = ichiOf(moto, muki, migi, ten, KI_TAKASA + (teTakasa - KI_TAKASA) * yori)
			part.Transparency = dogu.toumeiOf(0.1, math.min(yori * 8, 1))
		end
		-- 念の筋。体のそばから箱の先へ伸び、当たりが近づくほど濃くなる
		local s = GanziEnshutsu.sujiOf(hako, yobi, t)
		for index, part in suji do
			local yoko = if index == 1 then s.yoko else -s.yoko
			haru(
				part,
				ichiOf(moto, muki, migi, { mae = s.moto, yoko = yoko }, SUJI_TAKASA),
				ichiOf(moto, muki, migi, { mae = s.saki, yoko = yoko }, SUJI_TAKASA),
				GanziEnshutsu.SUJI_FUTOSA,
				GanziEnshutsu.SUJI_FUTOSA,
				SUJI_USUI + (SUJI_KOI - SUJI_USUI) * a
			)
		end
	end
	table.insert(bamen.jotai.kesu, function()
		dogu.kesuAll(tama)
		dogu.kesuAll(suji)
		dogu.kesuAll(ki)
	end)
end

-- 衝撃の波の帯（まだ透明。台は ichi に置く）。両端の位置と曲がりは、毎フレーム書く。mieru は今見せているか
type NamiObi =
	{ dai: Part, moto: Attachment, saki: Attachment, beam: Beam, haba: number, toumei: number, mieru: boolean }

local function namiWoTsukuru(
	dogu: Dogu,
	ichi: Vector3,
	image: string,
	color: Color3,
	haba: number,
	toumei: number
): NamiObi
	local dai = dogu.buhin(Vector3.new(0.2, 0.2, 0.2), color, 1)
	dai.Position = ichi
	local moto = Instance.new("Attachment")
	moto.Parent = dai
	local saki = Instance.new("Attachment")
	saki.Parent = dai
	local beam = Instance.new("Beam")
	beam.Attachment0 = moto
	beam.Attachment1 = saki
	beam.FaceCamera = true
	beam.Segments = 10
	beam.Width0 = haba
	beam.Width1 = haba
	beam.Texture = image
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureLength = 1
	beam.TextureSpeed = 0
	beam.Color = ColorSequence.new(color)
	beam.LightEmission = NAMI_HIKARI
	beam.LightInfluence = 0
	beam.Transparency = KAKUSU
	beam.Parent = dai
	return { dai = dai, moto = moto, saki = saki, beam = beam, haba = haba, toumei = toumei, mieru = false }
end

local function namiWoKakusu(obi: NamiObi)
	if obi.mieru then
		obi.mieru = false
		obi.beam.Transparency = KAKUSU
	end
end

-- 喝の当たり: 掌の先から箱の先へ、広がりながら走る衝撃の波（前へ反った絵の帯。1 本目は太いかすれで藤色寄り、後ろは
-- かすれた筆の跡で紫）と、体の奥で広がる念の波紋
local function katsuAtari(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local hakoAru = GanziEnshutsu.hakoOf(bamen.kata)
	if not hakoAru then
		return
	end
	local hako: Hako = hakoAru
	local def = bamen.def
	local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
	local here = bamen.root.Position
	local moto = Vector3.new(here.X, bamen.ashimoto, here.Z)
	local muki, migi = mukiOf(bamen.root)
	-- 帯の台は体の所に置く（世界の原点に置くと、遠い区画で描かれないことがある）
	local dai = moto + UE * NAMI_TAKASA
	local nami: { NamiObi } = {}
	for mai = 1, GanziEnshutsu.NAMI_MAI do
		nami[mai] = if mai == 1
			then namiWoTsukuru(dogu, dai, KataKazari.E.OMOI, iro:Lerp(iro2, NAMI_MAZE), NAMI_HABA, NAMI_TOUMEI)
			else namiWoTsukuru(dogu, dai, KataKazari.E.KASURE, iro, NAMI_ATO_HABA, NAMI_ATO_TOUMEI)
	end
	dogu.tasu({
		hajime = os.clock(),
		nagasa = def.Nobi + def.Nokori,
		koshin = function(t: number)
			for mai, obi in nami do
				local nAru = GanziEnshutsu.namiOf(hako, def, mai, t)
				if not nAru or nAru.kosa <= 0 then
					namiWoKakusu(obi)
					continue
				end
				local n: GanziEnshutsu.Nami = nAru
				-- 帯の幅の半分だけ手前に置く（帯の縁が、波の前の縁 = 箱の先を越えない）
				local hiku = obi.haba / 2
				local function tenOf(v: number): Vector3
					local ten = GanziEnshutsu.namiTenOf(n, v)
					return ichiOf(moto, muki, migi, { mae = ten.mae - hiku, yoko = ten.yoko }, NAMI_TAKASA)
				end
				-- 波の面は、両端と、真ん中の前に置く角の 3 点が決める放物線（Beam の曲がりで同じ形になる）
				local kado = ichiOf(moto, muki, migi, { mae = n.saki + n.sori - hiku, yoko = 0 }, NAMI_TAKASA)
				local hidari, migiHashi = tenOf(-1), tenOf(1)
				local a, b = kado - hidari, migiHashi - kado
				if a.Magnitude < 0.05 or b.Magnitude < 0.05 then
					namiWoKakusu(obi)
					continue
				end
				obi.mieru = true
				obi.moto.WorldCFrame = CFrame.fromMatrix(hidari, a.Unit, UE)
				obi.saki.WorldCFrame = CFrame.fromMatrix(migiHashi, b.Unit, UE)
				obi.beam.CurveSize0 = a.Magnitude * 2 / 3
				obi.beam.CurveSize1 = b.Magnitude * 2 / 3
				-- 両端は透明へ細る。操作キャラの手前に重なる所は透かす（体と足元の予兆を隠さない）
				local keys: { NumberSequenceKeypoint } = {}
				for index = 0, NAMI_TEN do
					local u = index / NAMI_TEN
					local toumei = 1
					if index > 0 and index < NAMI_TEN then
						local temae = dogu.temaeOf(tenOf(2 * u - 1), n.haba / NAMI_TEN + NAMI_KARADA)
						toumei = dogu.toumeiOf(obi.toumei + (NAMI_TEMAE - obi.toumei) * temae, n.kosa)
					end
					keys[index + 1] = NumberSequenceKeypoint.new(u, toumei)
				end
				obi.beam.Transparency = NumberSequence.new(keys)
			end
		end,
		kesu = function()
			for _, obi in nami do
				obi.dai:Destroy()
			end
		end,
	})
	-- 体の奥で広がる念の波紋（箱の幅まで。体は隠さない）
	KataKazari.hirogaru(
		dogu,
		moto + UE * NAMI_TAKASA,
		iro,
		HAMON_HAJIME,
		math.min(hako.width, HAMON_MAX),
		def.Nobi + def.Nokori,
		HAMON_OKU,
		KataKazari.E.HAMON,
		0
	)
	-- 掌の先で気がはじけるきらめき（散る速さは小さく。箱の中で消える）
	local hajime = GanziEnshutsu.namiOf(hako, def, 1, 0)
	if hajime then
		dogu.chirasu(
			ichiOf(moto, muki, migi, GanziEnshutsu.namiTenOf(hajime, 0), NAMI_TAKASA),
			dogu.KIRAMEKI,
			iro2,
			12,
			0.8,
			3
		)
	end
	dogu.shime(def, here, hako.range)
end

local egakite: { [string]: KataEgakuDogu.Egakite } = {}

-- 通常 1 段目（払い）。右から左へ、少し下がりながら
egakite.GanziHarai = {
	atari = function(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
		nenNoKo(dogu, bamen, true, HARAI_HAJIME, HARAI_OWARI)
	end,
}

-- 通常 2 段目（返し）。左から右へ、右上がりに
egakite.GanziKaeshi = {
	atari = function(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
		nenNoKo(dogu, bamen, false, KAESHI_HAJIME, KAESHI_OWARI)
	end,
}

-- 通常 3 段目（喝）
egakite.GanziKatsu = { hajime = katsuHajime, atari = katsuAtari }

return egakite
