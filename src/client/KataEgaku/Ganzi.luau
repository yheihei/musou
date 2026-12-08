--!strict
-- 岩爺（数珠・幻術）の通常 3 段の見た目の描き手（#429 の本人の依頼 2026-12-08「エフェクトない場合はなんらか術っぽいエフェクトが
-- 出るようにしといて」）。種類（型の Enshutsu の Kind）→ 描き手の表を返す（形と道具は KataEgakuDogu.luau。呼ぶのは
-- KataEnshutsuController）。描くだけで、当たり判定・ダメージ・予兆の印には触らない。乱舞（幻術 漆黒。種類 Shikkoku）と
-- 試験用の術（Genjutsu）は KataEnshutsuController が描くので、ここには無い。
--
-- 見分けは「紫の念」。乱舞の漆黒と同じ紫（型の Iro）と、淡い藤色（Iro2）。素材は部品の色と、組み込みの粒の絵（きらめき）だけ。
-- - GanziHarai（通常 1 段目。払い）: 当たりの時刻に、紫の念の弧が体の前を右から左へ走る（立てた帯と、その真ん中の明るい芯）。
--   弧の上に、数珠の珠の残光が端から順に灯って消える（Kazu 粒）
-- - GanziKaeshi（通常 2 段目。返し）: 同じ弧が左から右へ、右上がりに走る
-- - GanziKatsu（通常 3 段目。喝）: 予備動作の間、両の掌に紫の気の玉が育ち、箱の前のほうの左右から気の粒（Kazu 粒）が掌へ
--   吸い寄せられる。箱の両の縁の内側には、細い念の筋が体のそばから箱の先まで伸びる（当たる向きと幅が、当たりの前に読める。
--   頭より上の高さに出し、足元の予兆を覆わない）。当たりの時刻に、掌の先から衝撃の波（前へ反った面が 2 枚）が広がりながら
--   箱の先まで走り、念の筋が明るくひらめいて消える
--
-- 水平の位置は全部 GanziEnshutsu.luau（Shared）が決める。判定の箱（前へ Range・幅 Width）の中に収まることは
-- GanziEnshutsu.spec.luau が確かめる。時刻は bamen.timeline（予備動作と判定の時刻）と、型の Enshutsu の Nobi・Nokori から読み、
-- 秒を決め打ちにしない（ステージが型を速くしても、同じ割合で進む）。
-- 予備動作の間の見た目は、型を出し始めてからの秒と体の今の位置だけで姿が決まる（途中から見え始めても同じ姿になる。向き直りにも
-- 付いていく）。のけぞって型をやめた時は bamen.jotai.kesu が片付ける。
-- 部品の数（dogu.buhin。#317 の重さの記録は 1 フレームに作った数の最大）: 払い・返しは当たりのフレームに 18（帯 6・芯 6・
-- 珠 5・粒の元 1）。喝は出し始めのフレームに 10（玉 2・筋 2・気の粒 6）、当たりのフレームに 13（波 12・粒の元 1）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local GanziEnshutsu = require(ReplicatedStorage.Shared.GanziEnshutsu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen
type Hako = GanziEnshutsu.Hako
type Ten = GanziEnshutsu.Ten

local SHIRO = Color3.new(1, 1, 1)
local UE = Vector3.new(0, 1, 0)

-- 念の弧: 節の数、帯の高さ（真ん中。両端は細る）と厚みと透明度、芯の高さ（帯に対する割合）、珠の数の上限
local KO_FUSHI = 6
local OBI_TAKASA = 1.3
local OBI_ATSUSA = 0.14
local OBI_TOUMEI = 0.3
local SHIN_WARIAI = 0.18
local TAMA_MAX = 8
-- 念の弧の高さ（足もとから。周りを囲む下忍の頭より上）。払いは右の端から左の端へ下がり、返しは左の端から右の端へ上がる
local HARAI_HAJIME = 4.6
local HARAI_OWARI = 4.0
local KAESHI_HAJIME = 4.0
local KAESHI_OWARI = 4.8

-- 喝の掌の玉: 出し始めと当たりの直前の直径、掌の骨から前への寄せ。骨の読めない体での位置（体から前・左右・足もとからの高さ）
local TE_HAJIME = 0.4
local TE_OWARI = 1.5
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
-- 衝撃の波: 1 枚の節の数、真ん中の高さ（足もとから）、面の高さ（1 枚目。真ん中。両端は細る）、2 枚目からの高さの割合、
-- 1 枚目と 2 枚目からの透明度、カメラから見て操作キャラの手前に重なる所の透明度と、重なりを見る幅に足す体の幅の半分（#307）
local NAMI_FUSHI = 6
local NAMI_TAKASA = 4
local NAMI_MEN = 2.4
local NAMI_ATO = 0.7
local NAMI_TOUMEI = 0.15
local NAMI_ATO_TOUMEI = 0.45
local NAMI_TEMAE = 0.88
local NAMI_KARADA = 1.6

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

-- 念の弧（通常 1・2 段目の当たり）。体の前の弧の上を、立てた帯と明るい芯が端から端へ走り、珠の残光が端から順に灯る。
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
	local fushi: { Vector3 } = {}
	for index = 0, KO_FUSHI do
		fushi[index + 1] = tenOf(index / KO_FUSHI)
	end
	local obi: { Part } = {}
	local shin: { Part } = {}
	for index = 1, KO_FUSHI do
		obi[index] = dogu.buhin(Vector3.new(OBI_ATSUSA, 0.1, 1), iro, 1)
		shin[index] = dogu.buhin(Vector3.new(GanziEnshutsu.KO_FUTOSA, 0.1, 1), iro2, 1)
	end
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
			for index = 1, KO_FUSHI do
				-- 帯の先が届いた節だけ見せる。両端は細る（数珠の通った跡の形）
				local u = (index - 0.5) / KO_FUSHI
				if u > saki then
					obi[index].Transparency = 1
					shin[index].Transparency = 1
					continue
				end
				local takasa = math.max(OBI_TAKASA * math.sin(math.pi * u), 0.1)
				local a, b = fushi[index], fushi[index + 1]
				haru(obi[index], a, b, OBI_ATSUSA, takasa, dogu.toumeiOf(OBI_TOUMEI, kosa))
				haru(
					shin[index],
					a,
					b,
					GanziEnshutsu.KO_FUTOSA,
					math.max(takasa * SHIN_WARIAI, 0.1),
					dogu.toumeiOf(0, kosa)
				)
			end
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
			dogu.kesuAll(obi)
			dogu.kesuAll(shin)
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
			-- 玉と粒は当たりで消える（衝撃の波に替わる）。筋は Nokori 秒で消える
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
				part.Color = iro2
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
		-- 両の掌の気の玉。掌の骨の少し前に置き、箱の外へは出さない。だんだん大きく、明るい藤色へ
		local okisa = TE_HAJIME + (TE_OWARI - TE_HAJIME) * a * a + math.sin(t * 30) * 0.06
		local takasaGokei = 0
		for index, part in tama do
			local gawa = if index == 1 then 1 else -1
			local ichi = teNoIchi(te[index])
			local sa = if ichi then ichi - moto else muki * TE_MAE + migi * (gawa * TE_YOKO) + UE * TE_TAKASA
			local ten = GanziEnshutsu.osameru(hako, { mae = sa:Dot(muki) + TE_SAKI, yoko = sa:Dot(migi) }, okisa / 2)
			takasaGokei += sa.Y
			part.Size = Vector3.new(okisa, okisa, okisa)
			part.Color = iro:Lerp(iro2, a * a)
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
			part.Color = iro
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

-- 喝の当たり: 掌の先から箱の先へ、広がりながら走る衝撃の波（前へ反った面。1 枚目は明るい藤色、後ろは紫）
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
	local nami: { { Part } } = {}
	for mai = 1, GanziEnshutsu.NAMI_MAI do
		local parts: { Part } = {}
		for index = 1, NAMI_FUSHI do
			parts[index] = dogu.buhin(Vector3.new(GanziEnshutsu.NAMI_ATSUMI, 0.1, 1), if mai == 1 then iro2 else iro, 1)
		end
		nami[mai] = parts
	end
	dogu.tasu({
		hajime = os.clock(),
		nagasa = def.Nobi + def.Nokori,
		koshin = function(t: number)
			for mai, parts in nami do
				local n = GanziEnshutsu.namiOf(hako, def, mai, t)
				if not n then
					kakusu(parts)
					continue
				end
				local men = NAMI_MEN * (if mai == 1 then 1 else NAMI_ATO)
				local usui = if mai == 1 then NAMI_TOUMEI else NAMI_ATO_TOUMEI
				for index, part in parts do
					local a = ichiOf(
						moto,
						muki,
						migi,
						GanziEnshutsu.namiTenOf(n, -1 + 2 * (index - 1) / NAMI_FUSHI),
						NAMI_TAKASA
					)
					local b =
						ichiOf(moto, muki, migi, GanziEnshutsu.namiTenOf(n, -1 + 2 * index / NAMI_FUSHI), NAMI_TAKASA)
					-- 真ん中が高く、両端は細る。操作キャラの手前に重なる所は透かす（体と足元の予兆を隠さない）
					local takasa = men * (0.3 + 0.7 * math.sin(math.pi * (index - 0.5) / NAMI_FUSHI))
					local temae = dogu.temaeOf((a + b) / 2, n.haba / NAMI_FUSHI + NAMI_KARADA)
					haru(
						part,
						a,
						b,
						GanziEnshutsu.NAMI_ATSUMI,
						takasa,
						dogu.toumeiOf(usui + (NAMI_TEMAE - usui) * temae, n.kosa)
					)
				end
			end
		end,
		kesu = function()
			for _, parts in nami do
				dogu.kesuAll(parts)
			end
		end,
	})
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
