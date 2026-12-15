--!strict
-- おえん（甲賀・笈・糸脈。#296）の型の見た目の描き手。種類（型の Enshutsu の Kind）→ 描き手の表を返す（形と道具は
-- KataEgakuDogu.luau。呼ぶのは KataEnshutsuController）。描くだけで、当たり判定・ダメージ・予兆の印には触らない。
--
-- 見分けは「光る糸の線の網」。面や柱を使わず、細い線（白銀。張りつめると淡い金）で描く（玉は、投げた糸の先の小さな
-- 結び目だけ）。乱舞の網は部品の色と組み込みの粒の絵（火花）、通常とチャージの糸は KataKazari の絵の帯（#557。前は Neon の
-- 細い部品で、白い棒に見えた）。
-- - OenSensuji（乱舞 OenIto。糸脈・千筋）: 予兆の間、足もとから糸が放射に判定の半径まで走り、同心の輪の糸が内から順に
--   張られて蜘蛛の巣になる（輪は糸と糸を結ぶまっすぐな線）。頭より上にも、頭上から外へ下りる斜めの糸を張る。1 回目の判定
--   （引き寄せ）で糸が白くひらめいて太く張りつめ（引き絞る合図。網の大きさは変えない）、2 回目（締め）の判定まで網は判定の
--   半径いっぱいに張ったまま（2 回目も同じ半径で当たる。#306）。2 回目の後に糸が弾けて跳ね上がりながら締まり、火花が散る
-- - OenWana（チャージ OenItowana。糸罠）: 同じ形の小さい網を、糸の絵の帯で張る（wana）。判定の時刻まで半径いっぱいで、
--   その後に締まりながら跳ね上がる
-- 網の見た目の半径（締まり方と放射の糸の伸び）は AmiEnshutsu.luau が決める（倍率と秒は型の Enshutsu の Shime・ShimeMachi）
-- - OenKarame（通常 3 段目 OenKarame。絡め取り）: 投げた糸の束が前の直線を先まで走り、届いた時刻に張りつめて手前へ縮む。
--   締めは、糸が右から左へ打ち払われる線の残像
-- - OenMuchi・OenKaeshi（通常 1・2 段目）: 当たりの時刻に、しなる糸が判定の箱を斜めに横切る（1 段目は右上から左下、
--   2 段目は左下から右上）。先の通った跡に細い弦の筋が残り、振り抜いた先で細かい閃光
-- 続く見た目（網・投げた糸）は、型を出し始めてからの秒だけで姿が決まる（途中から見え始めても同じ姿になる）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local AmiEnshutsu = require(ReplicatedStorage.Shared.AmiEnshutsu)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

-- 地面の糸の、地面からの高さと幅と厚み（細い線。予兆の印を覆わない）
local JI_UKI = 0.26
local JI_HABA = 0.3
local JI_ATSUSA = 0.1
-- 宙の糸の太さ
local SORA_FUTOSA = 0.16
-- 最初の判定の前の、糸が張りつめていく秒数（色が副の色へ寄る）
local HARI_BYO = 0.35
-- 引き絞る合図（続けて当たる網の、最初の判定から）: 糸が白くひらめく秒数と、糸の太さに足す割合
local AIZU_HIRAMEKI = 0.22
local AIZU_FUTORI = 0.9
local SHIRO = Color3.new(1, 1, 1)
-- 頭上から外へ下りる糸の、根元と先の高さ（足もとから）と、先の届く所（判定の半径に対する割合）
local SORA_MOTO = 7.4
local SORA_SAKI = 3.9
local SORA_WARIAI = 0.55
-- 通常とチャージの糸（#557。絵の帯）。糸の絵は、太さのある 3 本の筋（TSUME。1 本が帯の幅の 7〜10%。幅 1 の帯で糸 1 本が
-- 約 0.1 スタッド）。弦の絵（GEN）は 1 本が帯の幅の 1.2〜2% で、糸の幅の帯では画面の 1 点を割って写らないので、幅の広い
-- 残像（鞭の先の通った跡）にだけ使う。ITO_HIKARI は光の足し込み、ITO_FUSHI は曲がる糸の節の数
local ITO_E = KataKazari.E.TSUME
local ZAN_E = KataKazari.E.GEN
local ITO_HIKARI = 0.6
local ITO_FUSHI = 8
-- 投げた糸（絡め取り）: 投げ始めるのは届く時刻の何秒前か、手もとと先の高さ、縮みきった長さの割合と縮む秒数、糸 1 本の帯の幅と
-- いちばん濃い時の透明度
local NAGE_MAE = 0.2
local NAGE_MOTO = 4.3
local NAGE_SAKI = 3.6
local NAGE_NOKORI = 0.3
local NAGE_HIKU = 0.16
local NAGE_HABA = 0.8
local NAGE_TOUMEI = 0.05
-- 鞭: しなる糸の本数（1 本目が今の糸、後ろは遅れて薄い残像）と残像の遅れ（振りの進みに対する割合）、手もとの高さ、糸の帯の幅
-- （手もとと先）、今の糸のいちばん濃い時の透明度、先の通った跡（弦の筋）の幅といちばん濃い時の透明度
local MUCHI_ZAN = 3
local MUCHI_OKURE = 0.14
local MUCHI_MOTO = 4
local MUCHI_HABA0 = 1.1
local MUCHI_HABA1 = 0.7
local MUCHI_TOUMEI = 0
local MUCHI_ATO_HABA = 3
local MUCHI_ATO_TOUMEI = 0.15
-- 振り抜いた先で糸が鳴る細かい閃光（大きさ。締めは大きい）と、秒、カメラから見て奥へずらす長さ
local MUCHI_SENKO = 2.4
local MUCHI_SENKO_SHIME = 3.6
local MUCHI_SENKO_BYO = 0.2
local MUCHI_SENKO_OKU = 1
-- 糸罠（チャージ）の網: 地面からの高さ、放射の糸・輪の糸・頭上から下りる糸の帯の幅、張る前と張りつめた時の透明度、
-- 張りつめた時に幅へ足す割合、張りつめていく秒数とその段の数（色と幅は段が変わった時だけ書く）、1 コマに作る糸の数、
-- 放射の糸の帯の節の数（足もとから外へ走って見える細かさ。節が 1 つだと、走らずに全体が薄く出る）
local WANA_UKI = 0.26
local WANA_SUJI_HABA = 1
local WANA_WA_HABA = 0.8
local WANA_SORA_HABA = 0.7
local WANA_TOUMEI = 0.28
local WANA_TOUMEI_HARI = 0.04
local WANA_FUTORI = 0.4
local WANA_HARI_BYO = 0.35
local WANA_HARI_DAN = 8
local WANA_KOMA = 3
local WANA_FUSHI = 12
-- 糸罠の頭上から下りる糸の、根元と先の高さ（足もとから）と、先の届く所（判定の半径に対する割合）
local WANA_SORA_MOTO = 7.4
local WANA_SORA_SAKI = 3.9
local WANA_SORA_WARIAI = 0.55

-- 始めが速く、終わりがゆるい進み方（0〜1）
local function nameraka(a: number): number
	local c = math.clamp(a, 0, 1)
	return 1 - (1 - c) ^ 2
end

-- 体の向き（水平）
local function mukiOf(root: BasePart): Vector3
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	return if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
end

-- 向き muki を、上から見て右へ kakudo（ラジアン）回した向き
local function mawasu(muki: Vector3, kakudo: number): Vector3
	local c, s = math.cos(kakudo), math.sin(kakudo)
	return Vector3.new(muki.X * c - muki.Z * s, 0, muki.X * s + muki.Z * c)
end

-- 糸（細い部品）を a から b へ張る。haba は幅、atsusa は厚み
local function haru(part: Part, a: Vector3, b: Vector3, haba: number, atsusa: number, toumei: number)
	local sa = b - a
	local nagasa = sa.Magnitude
	if nagasa < 0.05 or toumei >= 0.99 then
		part.Transparency = 1
		return
	end
	local ue = if math.abs(sa.Y) > nagasa * 0.999 then Vector3.new(1, 0, 0) else Vector3.new(0, 1, 0)
	part.Size = Vector3.new(haba, atsusa, nagasa)
	part.CFrame = CFrame.lookAt((a + b) / 2, b, ue)
	part.Transparency = toumei
end

local function kesu(parts: { Part })
	for _, part in parts do
		part:Destroy()
	end
end

local function kakusu(parts: { Part })
	for _, part in parts do
		part.Transparency = 1
	end
end

-- 位置 ichi で、X 軸を muki へ向けた CFrame（Beam の曲がりは、Attachment の X 軸の向きへ膨らむ）
local function xMuki(ichi: Vector3, muki: Vector3): CFrame
	local nagasa = muki.Magnitude
	if nagasa < 0.01 then
		return CFrame.new(ichi)
	end
	local ue = if math.abs(muki.Y) > nagasa * 0.999 then Vector3.new(1, 0, 0) else Vector3.new(0, 1, 0)
	return CFrame.lookAt(ichi, ichi + muki, ue) * CFrame.Angles(0, math.pi / 2, 0)
end

-- 糸（絵の帯。通常とチャージ。#557）。moto・saki は両端の Attachment、haba0・haba1 は太らせる前の両端の幅、made・toumei は
-- 前に書いた濃さ（同じ値は書き直さない）
type Ito = {
	moto: Attachment,
	saki: Attachment,
	obi: KataKazari.Obi,
	haba0: number,
	haba1: number,
	made: number,
	toumei: number,
}

-- 台 dai の子に、糸の端の Attachment を作る（ichi は台の座標での位置）
local function hashiWoTsukuru(dai: Part, ichi: Vector3): Attachment
	local hashi = Instance.new("Attachment")
	hashi.Position = ichi
	hashi.Parent = dai
	return hashi
end

-- 台 dai の上の 2 つの端の間に、糸の帯を張る（まだ透明）。kamera なら面をカメラへ向ける（宙の糸）。そうでなければ面は端の
-- Y 軸の向き（台を水平に置けば地面に寝る）。fushi は帯の節の数（曲げる糸と、端から走らせて見せる糸は多くする）
local function itoWoTsukuru(
	dai: Part,
	moto: Attachment,
	saki: Attachment,
	haba0: number,
	haba1: number,
	image: string,
	color: Color3,
	kamera: boolean,
	fushi: number
): Ito
	local beam = Instance.new("Beam")
	beam.Attachment0 = moto
	beam.Attachment1 = saki
	beam.FaceCamera = kamera
	beam.Segments = fushi
	beam.Width0 = haba0
	beam.Width1 = haba1
	beam.Texture = image
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureLength = 1
	beam.TextureSpeed = 0
	beam.Color = ColorSequence.new(color)
	beam.LightEmission = ITO_HIKARI
	beam.LightInfluence = 0
	beam.Transparency = NumberSequence.new(1)
	beam.Parent = dai
	return {
		moto = moto,
		saki = saki,
		obi = { dai = dai, beam = beam },
		haba0 = haba0,
		haba1 = haba1,
		made = 0,
		toumei = 1,
	}
end

-- 糸の濃さを書く（変わった時だけ）。made（0〜1）は手もとから見せる所まで、toumei は見せる所の透明度
local function itoWoMiseru(ito: Ito, made: number, toumei: number)
	if ito.made ~= made or ito.toumei ~= toumei then
		ito.made = made
		ito.toumei = toumei
		KataKazari.obiWoMiseru(ito.obi, made, toumei)
	end
end

-- 糸の幅を、元の幅の bai 倍にする
local function itoNoFutosa(ito: Ito, bai: number)
	ito.obi.beam.Width0 = ito.haba0 * bai
	ito.obi.beam.Width1 = ito.haba1 * bai
end

-- 糸を、4 つの点（手もと・1/3・2/3・先）を通る曲線に張る（しなる糸）
local function itoWoHaru(ito: Ito, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3)
	-- 4 つの点を通る 3 次の曲線の、両端の制御点
	local c1 = (p0 * -5 + p1 * 18 - p2 * 9 + p3 * 2) / 6
	local c2 = (p0 * 2 - p1 * 9 + p2 * 18 - p3 * 5) / 6
	local d0, d1 = c1 - p0, p3 - c2
	ito.moto.WorldCFrame = xMuki(p0, d0)
	ito.saki.WorldCFrame = xMuki(p3, d1)
	ito.obi.beam.CurveSize0 = d0.Magnitude
	ito.obi.beam.CurveSize1 = d1.Magnitude
end

-- 判定の時刻の並び（型を出し始めてからの秒。昇順）
local function atariNoToki(bamen: Bamen): { number }
	local times: { number } = {}
	for index, scheduled in ActionState.hits(bamen.timeline) do
		times[index] = scheduled.at
	end
	return times
end

-- 糸の網（乱舞と糸罠）。waWariai は同心の輪の半径（判定の半径に対する割合。内から）、soraKazu は頭上から下りる糸の数。
-- 網は最後の判定まで判定の半径いっぱいに張ったままで、その後に弾けて締まりながら跳ね上がる（半径の倍率は
-- AmiEnshutsu.bairitsuOf）。続けて当たる網（乱舞）は、最初の判定で糸がひらめいて太くなる（引き絞る合図）。
-- 放射の糸の数は型の Enshutsu の Kazu
local function ami(dogu: Dogu, bamen: Bamen, waWariai: { number }, soraKazu: number)
	local def = bamen.def
	local hankei = bamen.hankei
	local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
	local kazu = AmiEnshutsu.sujiKazuOf(def)
	local yobi = bamen.timeline.Startup
	local times = atariNoToki(bamen)
	local hajimeAt = times[1] or yobi
	local saigoAt = times[#times] or yobi
	local hajikuAt = AmiEnshutsu.shimeHajimeOf(def, saigoAt)
	local aizuAt: number? = if #times >= 2 then hajimeAt else nil
	local suji: { Part } = {}
	for index = 1, kazu do
		suji[index] = dogu.buhin(Vector3.new(JI_HABA, JI_ATSUSA, 1), iro, 1)
	end
	local wa: { { Part } } = {}
	for ban = 1, #waWariai do
		local parts: { Part } = {}
		for index = 1, kazu do
			parts[index] = dogu.buhin(Vector3.new(JI_HABA, JI_ATSUSA, 1), iro, 1)
		end
		wa[ban] = parts
	end
	local sora: { Part } = {}
	for index = 1, soraKazu do
		sora[index] = dogu.buhin(Vector3.new(SORA_FUTOSA, SORA_FUTOSA, 1), iro, 1)
	end
	local mukiRetsu: { Vector3 } = table.create(kazu, Vector3.new(0, 0, -1))
	local kizami = math.pi * 2 / kazu
	bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		-- 段: 張る（最初の判定まで）、引き絞る合図（乱舞の 1 回目の判定から）、弾けて締まる（最後の判定の後から。消えるまで）
		local shukushaku = AmiEnshutsu.bairitsuOf(def, saigoAt, t)
		local hari = math.clamp((t - (hajimeAt - HARI_BYO)) / HARI_BYO, 0, 1)
		local aizu, hirameki, hane, kosa = 0, 0, 0, 1
		if aizuAt and t >= aizuAt then
			aizu = nameraka((t - aizuAt) / def.Nobi)
			hirameki = 1 - math.clamp((t - aizuAt) / AIZU_HIRAMEKI, 0, 1)
		end
		if t >= hajikuAt then
			local u = t - hajikuAt
			hane = nameraka(u / def.Nobi)
			kosa = if u <= def.Nobi then 1 else 1 - (u - def.Nobi) / def.Nokori
		end
		if kosa <= 0 then
			kakusu(suji)
			for _, parts in wa do
				kakusu(parts)
			end
			kakusu(sora)
			return
		end
		local here = root.Position
		local ji = Vector3.new(here.X, ashimoto + JI_UKI, here.Z)
		local muki = mukiOf(root)
		for index = 1, kazu do
			mukiRetsu[index] = mawasu(muki, (index - 0.5) * kizami)
		end
		-- 張りつめるほど副の色（淡い金）へ寄り、線が濃く太くなる。引き絞る合図で白くひらめき、さらに太くなる
		local color = iro:Lerp(iro2, hari):Lerp(SHIRO, hirameki)
		local toumei = dogu.toumeiOf(0.28 - 0.24 * hari, kosa)
		local futori = 1 + AIZU_FUTORI * aizu
		local haba = JI_HABA * (1 + 0.4 * hari) * futori
		local soraFutosa = SORA_FUTOSA * futori
		-- 放射の糸。足もとから外へ、糸ごとに少しずつ遅れて走る。弾けたら外の端が跳ね上がる
		for index, part in suji do
			local r = hankei * AmiEnshutsu.sujiNobiOf(yobi, index, kazu, t) * shukushaku
			local saki = ji + mukiRetsu[index] * r
			if hane > 0 then
				local takasa = (3 + 3.2 * ((index * 3) % 5) / 4) * hane
				saki = ji + mukiRetsu[index] * (r * 0.92) + Vector3.new(0, takasa, 0)
			end
			part.Color = color
			haru(part, ji, saki, haba, JI_ATSUSA, toumei)
		end
		-- 同心の輪の糸。内の輪から順に、糸と糸の間をひと巡りして張られる。弾けたら浮き上がる
		for ban, parts in wa do
			local wariai = waWariai[ban]
			local susumi = (t - yobi * (0.15 + 0.47 * wariai)) / (yobi * 0.16)
			local r = hankei * wariai * shukushaku
			local uki = Vector3.new(0, hane * (1.2 + 0.9 * ban), 0)
			for index, part in parts do
				if susumi < (index - 0.5) / kazu then
					part.Transparency = 1
					continue
				end
				part.Color = color
				haru(
					part,
					ji + mukiRetsu[index] * r + uki,
					ji + mukiRetsu[index % kazu + 1] * r + uki,
					haba,
					JI_ATSUSA,
					toumei
				)
			end
		end
		-- 頭上から外へ下りる斜めの糸（人混みの中でも、網の中心と広がりが読める）
		local ue = Vector3.new(here.X, ashimoto + SORA_MOTO, here.Z)
		local soraNobi = nameraka((t - yobi * 0.3) / (yobi * 0.3))
		for index, part in sora do
			local d = mawasu(muki, (index - 0.5) * math.pi * 2 / soraKazu + kizami / 2)
			local r = hankei * SORA_WARIAI * soraNobi * shukushaku
			local takasa = SORA_MOTO + (SORA_SAKI - SORA_MOTO) * soraNobi + hane * 3
			part.Color = color
			haru(
				part,
				ue,
				Vector3.new(here.X, ashimoto + takasa, here.Z) + d * r,
				soraFutosa,
				soraFutosa,
				if soraNobi > 0 then dogu.toumeiOf(0.2 - 0.18 * hari, kosa) else 1
			)
		end
	end
	table.insert(bamen.jotai.kesu, function()
		kesu(suji)
		for _, parts in wa do
			kesu(parts)
		end
		kesu(sora)
	end)
end

-- 糸罠（チャージ）の網（#557）。形と秒は乱舞の網（ami）と同じ決まり（AmiEnshutsu）で、線を Neon の部品でなく糸の絵の帯で張る。
-- waWariai は同心の輪の半径（判定の半径に対する割合。内から）、soraKazu は頭上から下りる糸の数、放射の糸の数は型の Enshutsu の
-- Kazu。網は 1 つの台（足もとの見えない部品）の上に張る（糸の端は台の子の Attachment。体が動いたら台だけを動かす）。糸は、
-- 見え始めるコマに WANA_KOMA 本まで作る。張った後は、色・幅・濃さ・端の位置を、変わった時だけ書く。
-- 放射の糸は足もとから外へ走って見え、輪の糸は内の輪から順にひと巡りして張られる。最初の判定の前に張りつめて淡い金へ寄り、
-- 最後の判定の後に、弾けて締まりながら跳ね上がる（半径の倍率は AmiEnshutsu.bairitsuOf）
local function wana(dogu: Dogu, bamen: Bamen, waWariai: { number }, soraKazu: number)
	local def = bamen.def
	local hankei = bamen.hankei
	local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
	local kazu = AmiEnshutsu.sujiKazuOf(def)
	local yobi = bamen.timeline.Startup
	local times = atariNoToki(bamen)
	local hajimeAt = times[1] or yobi
	local saigoAt = times[#times] or yobi
	local hajikuAt = AmiEnshutsu.shimeHajimeOf(def, saigoAt)
	local kizami = math.pi * 2 / kazu
	-- 台の座標（前が -Z、右が +X）での、前から右へ kakudo（ラジアン）回した向き
	local function mukiNo(kakudo: number): Vector3
		return Vector3.new(math.sin(kakudo), 0, -math.cos(kakudo))
	end
	local sujiMuki: { Vector3 } = {}
	for index = 1, kazu do
		sujiMuki[index] = mukiNo((index - 0.5) * kizami)
	end
	local dai = dogu.buhin(Vector3.new(0.2, 0.2, 0.2), iro, 1)
	table.insert(bamen.jotai.kesu, function()
		dai:Destroy()
	end)
	local moto = bamen.root.Position
	local ji0 = Vector3.new(moto.X, bamen.ashimoto + WANA_UKI, moto.Z)
	dai.CFrame = CFrame.lookAt(ji0, ji0 + mukiOf(bamen.root))
	local chushin = hashiWoTsukuru(dai, Vector3.zero)
	local ue = hashiWoTsukuru(dai, Vector3.new(0, WANA_SORA_MOTO - WANA_UKI, 0))
	-- 糸（作った物だけが入る）。suji は放射、wa は輪（輪ごと）、sora は頭上から下りる糸。waHashi は輪の糸の端（隣の糸と共有）
	local suji: { [number]: Ito } = {}
	local wa: { { [number]: Ito } } = {}
	local waHashi: { { [number]: Attachment } } = {}
	for ban = 1, #waWariai do
		wa[ban] = {}
		waHashi[ban] = {}
	end
	local sora: { [number]: Ito } = {}
	local subete: { Ito } = {}
	-- 今の姿: 張り（0〜1 の段）、半径の倍率、跳ね上がり、頭上の糸の伸び、色、幅の倍率、面をカメラへ向けたか
	local hari = -1
	local shuku, hane, soraNobi = 1, 0, 0
	local color = iro
	local futori = 1
	local tatta = false
	-- このコマにまだ作れる糸の数
	local nokori = 0
	local maeJi: Vector3? = nil
	local maeMuki: Vector3? = nil
	local kieta = false

	-- 糸の端の位置（台の座標）。弾けたら、放射の糸の外の端が跳ね上がり、輪が浮き上がる
	local function sujiNoSaki(index: number): Vector3
		if hane > 0 then
			local takasa = (3 + 3.2 * ((index * 3) % 5) / 4) * hane
			return sujiMuki[index] * (hankei * shuku * 0.92) + Vector3.new(0, takasa, 0)
		end
		return sujiMuki[index] * (hankei * shuku)
	end
	local function waNoIchi(ban: number, index: number): Vector3
		return sujiMuki[index] * (hankei * waWariai[ban] * shuku) + Vector3.new(0, hane * (1.2 + 0.9 * ban), 0)
	end
	local function soraNoSaki(index: number): Vector3
		local d = mukiNo((index - 0.5) * math.pi * 2 / soraKazu + kizami / 2)
		local takasa = WANA_SORA_MOTO + (WANA_SORA_SAKI - WANA_SORA_MOTO) * soraNobi + hane * 3
		return d * (hankei * WANA_SORA_WARIAI * soraNobi * shuku) + Vector3.new(0, takasa - WANA_UKI, 0)
	end
	local function waNoHashi(ban: number, index: number): Attachment
		local hashi = waHashi[ban][index]
		if not hashi then
			hashi = hashiWoTsukuru(dai, waNoIchi(ban, index))
			waHashi[ban][index] = hashi
		end
		return hashi
	end
	-- 糸を 1 本作る（今の色と幅で）
	local function tsukuru(a: Attachment, b: Attachment, haba: number, kamera: boolean, fushi: number): Ito
		nokori -= 1
		local ito = itoWoTsukuru(dai, a, b, haba, haba, ITO_E, color, kamera or tatta, fushi)
		itoNoFutosa(ito, futori)
		table.insert(subete, ito)
		return ito
	end

	bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		-- 段: 張る（最初の判定まで）、弾けて締まる（最後の判定の後から。消えるまで）
		local shukuIma = AmiEnshutsu.bairitsuOf(def, saigoAt, t)
		local hariIma = math.floor(
			math.clamp((t - (hajimeAt - WANA_HARI_BYO)) / WANA_HARI_BYO, 0, 1) * WANA_HARI_DAN + 0.5
		) / WANA_HARI_DAN
		local haneIma, kosa = 0, 1
		if t >= hajikuAt then
			local u = t - hajikuAt
			haneIma = nameraka(u / def.Nobi)
			kosa = if u <= def.Nobi then 1 else 1 - (u - def.Nobi) / def.Nokori
		end
		if kosa <= 0 then
			if not kieta then
				kieta = true
				for _, ito in subete do
					itoWoMiseru(ito, 0, 1)
				end
			end
			return
		end
		-- 台を体の足もとへ（動いた時だけ）
		local here = root.Position
		local ji = Vector3.new(here.X, ashimoto + WANA_UKI, here.Z)
		local muki = mukiOf(root)
		if ji ~= maeJi or muki ~= maeMuki then
			maeJi, maeMuki = ji, muki
			dai.CFrame = CFrame.lookAt(ji, ji + muki)
		end
		-- 張りつめるほど副の色（淡い金）へ寄り、糸が濃く太くなる
		if hariIma ~= hari then
			hari = hariIma
			color = iro:Lerp(iro2, hari)
			futori = 1 + WANA_FUTORI * hari
			local iroRetsu = ColorSequence.new(color)
			for _, ito in subete do
				ito.obi.beam.Color = iroRetsu
				itoNoFutosa(ito, futori)
			end
		end
		-- 弾けて締まる間は、糸の端を動かす。頭上の糸は、伸びていく間も動かす
		local soraNobiIma = nameraka((t - yobi * 0.3) / (yobi * 0.3))
		local ugoita = shukuIma ~= shuku or haneIma ~= hane
		local soraUgoita = ugoita or soraNobiIma ~= soraNobi
		shuku, hane, soraNobi = shukuIma, haneIma, soraNobiIma
		if hane > 0 and not tatta then
			-- 跳ね上がる糸は、面をカメラへ向ける（地面に寝かせた向きのままだと、横から見て線が消える）
			tatta = true
			for _, ito in subete do
				ito.obi.beam.FaceCamera = true
			end
		end
		if ugoita then
			for index, ito in suji do
				ito.saki.Position = sujiNoSaki(index)
			end
			for ban, hashiRetsu in waHashi do
				for index, hashi in hashiRetsu do
					hashi.Position = waNoIchi(ban, index)
				end
			end
		end
		if soraUgoita then
			for index, ito in sora do
				ito.saki.Position = soraNoSaki(index)
			end
		end
		nokori = WANA_KOMA
		local toumei = dogu.toumeiOf(WANA_TOUMEI - (WANA_TOUMEI - WANA_TOUMEI_HARI) * hari, kosa)
		-- 放射の糸。足もとから外へ、糸ごとに少しずつ遅れて走る
		for index = 1, kazu do
			local nobi = AmiEnshutsu.sujiNobiOf(yobi, index, kazu, t)
			local ito = suji[index]
			if not ito and nobi > 0 and nokori > 0 then
				ito = tsukuru(chushin, hashiWoTsukuru(dai, sujiNoSaki(index)), WANA_SUJI_HABA, false, WANA_FUSHI)
				suji[index] = ito
			end
			if ito then
				itoWoMiseru(ito, nobi, toumei)
			end
		end
		-- 同心の輪の糸。内の輪から順に、糸と糸の間をひと巡りして張られる
		for ban, wariai in waWariai do
			local susumi = (t - yobi * (0.15 + 0.47 * wariai)) / (yobi * 0.16) * kazu
			for index = 1, kazu do
				local made = math.clamp(susumi - (index - 1), 0, 1)
				local ito = wa[ban][index]
				if not ito and made > 0 and nokori > 0 then
					ito = tsukuru(waNoHashi(ban, index), waNoHashi(ban, index % kazu + 1), WANA_WA_HABA, false, 2)
					wa[ban][index] = ito
				end
				if ito then
					itoWoMiseru(ito, made, toumei)
				end
			end
		end
		-- 頭上から外へ下りる斜めの糸（人混みの中でも、網の中心と広がりが読める）
		for index = 1, soraKazu do
			local ito = sora[index]
			if not ito and soraNobi > 0 and nokori > 0 then
				ito = tsukuru(ue, hashiWoTsukuru(dai, soraNoSaki(index)), WANA_SORA_HABA, true, 1)
				sora[index] = ito
			end
			if ito then
				itoWoMiseru(ito, 1, toumei)
			end
		end
	end
end

-- 網の判定の時刻の火花。締め（最後の判定）は、網の上の数か所と中心で糸が弾ける火花と、カメラの揺れ
local function amiNoAtari(dogu: Dogu, bamen: Bamen, ban: number, kazu: number, hibana: number)
	local def = bamen.def
	local here = bamen.root.Position
	local chushin = Vector3.new(here.X, bamen.ashimoto + 3.6, here.Z)
	local iro2 = dogu.iroOf(def.Iro2)
	if ban < kazu then
		-- 引き絞る合図（引き寄せの判定）: 中心で糸の擦れる光
		dogu.chirasu(chushin, dogu.KIRAMEKI, iro2, 14, 0.7, bamen.hankei * 0.5)
		return
	end
	local muki = mukiOf(bamen.root)
	for index = 1, hibana do
		local d = mawasu(muki, (index - 0.5) * math.pi * 2 / hibana)
		dogu.chirasu(chushin + d * (bamen.hankei * 0.6), dogu.KIRAMEKI, iro2, 8, 0.9, bamen.hankei * 0.5)
	end
	dogu.chirasu(chushin, dogu.KIRAMEKI, dogu.iroOf(def.Iro), 30, 1.1, bamen.hankei * 1.6)
	dogu.shime(def, here, bamen.hankei)
end

-- 糸の鞭。体の前の、長さ nagasa・幅 haba の箱の中を、しなる糸が端から端へ横切る。hidariHe なら右から左へ（そうで
-- なければ左から右へ）、先の高さは takasa0 から takasa1 へ（足もとから）。糸は絵の帯（#557）で、1 本目が今の糸、後ろは遅れて
-- 薄い残像。先の通った跡に細い弦の筋が残り、振り抜いた先で細かい閃光。締めなら火花を増やしてカメラを揺らす
local function muchi(
	dogu: Dogu,
	bamen: Bamen,
	nagasa: number,
	haba: number,
	hidariHe: boolean,
	takasa0: number,
	takasa1: number,
	saigo: boolean
)
	local def = bamen.def
	local here = bamen.root.Position
	local muki = mukiOf(bamen.root)
	local moto = Vector3.new(here.X, bamen.ashimoto + MUCHI_MOTO, here.Z) + muki
	local todoku = math.max(nagasa * 0.96 - 1, 1)
	-- 箱の幅に収まる、片側の開き（ラジアン）
	local hiraki = math.asin(math.clamp((haba / 2 - 0.3) / todoku, 0, 0.9))
	local kakudo0 = if hidariHe then hiraki else -hiraki
	local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
	-- 糸の上の点。susumi は端から端への進み（0〜1）、wariai は手もとから先への割合
	local function tenOf(susumi: number, wariai: number): Vector3
		local kakudo = kakudo0 * (1 - 2 * susumi)
		local takasa = MUCHI_MOTO + (takasa0 + (takasa1 - takasa0) * susumi - MUCHI_MOTO) * wariai
		return moto + mawasu(muki, kakudo) * (todoku * wariai) + Vector3.new(0, takasa - MUCHI_MOTO, 0)
	end
	-- 糸は全部 1 つの台の上に張る（端は毎コマ世界の位置で書く）
	local dai = dogu.buhin(Vector3.new(0.2, 0.2, 0.2), iro, 1)
	dai.Position = moto
	local ito: { Ito } = {}
	for index = 1, MUCHI_ZAN do
		ito[index] = itoWoTsukuru(
			dai,
			hashiWoTsukuru(dai, Vector3.zero),
			hashiWoTsukuru(dai, Vector3.zero),
			MUCHI_HABA0,
			MUCHI_HABA1,
			ITO_E,
			if index == 1 then iro else iro2,
			true,
			ITO_FUSHI
		)
	end
	-- 糸の先の通った跡（弦の細い筋。先へ広がる）。端から端への弧は動かないので、始めに 1 回張る
	local ato = itoWoTsukuru(
		dai,
		hashiWoTsukuru(dai, Vector3.zero),
		hashiWoTsukuru(dai, Vector3.zero),
		MUCHI_ATO_HABA * 0.4,
		MUCHI_ATO_HABA,
		ZAN_E,
		iro2,
		true,
		ITO_FUSHI
	)
	itoWoHaru(ato, tenOf(0, 1), tenOf(1 / 3, 1), tenOf(2 / 3, 1), tenOf(1, 1))
	-- 振り切って止まった糸は、張り直さない
	local tomatta: { boolean } = {}
	local natta = false
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local kosa = if t <= def.Nobi then 1 else 1 - (t - def.Nobi) / def.Nokori
			local a = t / def.Nobi * 1.3
			for index, one in ito do
				-- 糸は手もとが先に進み、先が遅れて追う（しなり）
				local susumi = a - (index - 1) * MUCHI_OKURE
				if not tomatta[index] then
					itoWoHaru(
						one,
						moto,
						tenOf(nameraka(susumi + 0.3), 1 / 3),
						tenOf(nameraka(susumi + 0.15), 2 / 3),
						tenOf(nameraka(susumi), 1)
					)
					tomatta[index] = susumi >= 1
				end
				itoWoMiseru(one, 1, dogu.toumeiOf(if index == 1 then MUCHI_TOUMEI else 0.3 + 0.14 * index, kosa))
			end
			itoWoMiseru(ato, nameraka(a), dogu.toumeiOf(MUCHI_ATO_TOUMEI, kosa))
			-- 先が端へ届いた時に、糸が鳴る細かい閃光（箱の外へ出ないよう、先から少し手前に置く）
			if not natta and t >= def.Nobi * 0.75 then
				natta = true
				KataKazari.senko(
					dogu,
					tenOf(1, 0.94),
					iro2,
					if saigo then MUCHI_SENKO_SHIME else MUCHI_SENKO,
					MUCHI_SENKO_BYO,
					MUCHI_SENKO_OKU,
					KataKazari.E.SHOGEKI_HOSO
				)
			end
		end,
		kesu = function()
			dai:Destroy()
		end,
	})
	-- 振り抜いた先で糸が鳴る火花
	dogu.chirasu(tenOf(1, 1), dogu.KIRAMEKI, iro2, if saigo then 16 else 6, if saigo then 0.9 else 0.6, 5)
	if saigo then
		dogu.shime(def, here, nagasa)
	end
end

-- 判定の箱の幅（無ければ既定）
local function habaOf(bamen: Bamen, ban: number, kitei: number): number
	local hit = bamen.kata.Hits[ban]
	local haba = if hit then hit.Shape.Width else nil
	return haba or kitei
end

local egakite: { [string]: KataEgakuDogu.Egakite } = {}

-- 乱舞（OenIto。糸脈・千筋）
egakite.OenSensuji = {
	hajime = function(dogu: Dogu, bamen: Bamen)
		ami(dogu, bamen, { 0.38, 0.68, 0.97 }, 6)
	end,
	atari = function(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
		amiNoAtari(dogu, bamen, ban, kazu, 6)
	end,
}

-- チャージ（OenItowana。糸罠）
egakite.OenWana = {
	hajime = function(dogu: Dogu, bamen: Bamen)
		wana(dogu, bamen, { 0.5, 0.97 }, 4)
	end,
	atari = function(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
		amiNoAtari(dogu, bamen, ban, kazu, 4)
	end,
}

-- 通常 3 段目（OenKarame。絡め取り）
egakite.OenKarame = {
	hajime = function(dogu: Dogu, bamen: Bamen)
		local def = bamen.def
		local hankei = bamen.hankei
		local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
		local hon = math.clamp(math.floor(def.Kazu), 1, 5)
		local times = atariNoToki(bamen)
		local todokuAt = times[1] or bamen.timeline.Startup
		local utsuAt = times[#times] or todokuAt
		local nageAt = math.max(todokuAt - NAGE_MAE, 0)
		-- 束の先の左右の開き（判定の箱の幅に収める）
		local hiraki = math.max(habaOf(bamen, 1, 4) / 2 - 0.9, 0)
		-- 糸は 1 本ずつ、しなる絵の帯（#557）。全部 1 つの台の上に張る（端は毎コマ世界の位置で書く）
		local dai = dogu.buhin(Vector3.new(0.2, 0.2, 0.2), iro, 1)
		dai.Position = bamen.root.Position
		local ito: { Ito } = {}
		for ban = 1, hon do
			ito[ban] = itoWoTsukuru(
				dai,
				hashiWoTsukuru(dai, Vector3.zero),
				hashiWoTsukuru(dai, Vector3.zero),
				NAGE_HABA,
				NAGE_HABA,
				ITO_E,
				iro,
				true,
				ITO_FUSHI
			)
		end
		local tama = dogu.buhin(Vector3.new(0.5, 0.5, 0.5), iro2, 1)
		tama.Shape = Enum.PartType.Ball
		local mieru = false
		local maeHari = -1
		bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
			-- 打ち払う時刻に消える（その後は鞭の糸が描く）
			local kosa = math.clamp((utsuAt - t) / 0.08, 0, 1)
			if t < nageAt or kosa <= 0 then
				if mieru then
					mieru = false
					for _, one in ito do
						itoWoMiseru(one, 0, 1)
					end
					tama.Transparency = 1
				end
				return
			end
			mieru = true
			-- 届くまでは波打ちながら先へ走り、届いたら張りつめて手前へ縮む
			local todoku, hari
			if t < todokuAt then
				todoku = hankei * nameraka((t - nageAt) / math.max(todokuAt - nageAt, 0.01))
				hari = 0
			else
				local hiku = nameraka((t - todokuAt) / NAGE_HIKU)
				todoku = hankei * (1 - (1 - NAGE_NOKORI) * hiku)
				hari = 1
			end
			local here = root.Position
			local muki = mukiOf(root)
			local yoko = mawasu(muki, math.pi / 2)
			local moto = Vector3.new(here.X, ashimoto, here.Z) + muki * 1.2
			local toumei = dogu.toumeiOf(NAGE_TOUMEI, kosa)
			-- 張りつめたら副の色（淡い金）へ寄り、太くなる（変わった時だけ書く）
			if hari ~= maeHari then
				maeHari = hari
				local iroRetsu = ColorSequence.new(iro:Lerp(iro2, hari))
				for _, one in ito do
					one.obi.beam.Color = iroRetsu
					itoNoFutosa(one, 1 + 0.5 * hari)
				end
			end
			local function tenOf(ban: number, wariai: number): Vector3
				local zure = if hon > 1 then (ban - (hon + 1) / 2) / ((hon - 1) / 2) * hiraki else 0
				local nami = (1 - hari) * math.sin(wariai * math.pi * 2 + t * 22 + ban * 2) * 0.5
				local yama = (1 - hari) * math.sin(wariai * math.pi) * 0.7
				local takasa = NAGE_MOTO + (NAGE_SAKI - NAGE_MOTO) * wariai + yama
				return moto
					+ muki * (math.max(todoku - 1.2, 0.1) * wariai)
					+ yoko * ((zure + nami) * wariai)
					+ Vector3.new(0, takasa, 0)
			end
			for ban, one in ito do
				itoWoHaru(one, tenOf(ban, 0), tenOf(ban, 1 / 3), tenOf(ban, 2 / 3), tenOf(ban, 1))
				itoWoMiseru(one, 1, toumei)
			end
			-- 束の真ん中の先に、糸の結び目の光
			tama.Position = tenOf((hon + 1) / 2, 1)
			tama.Transparency = toumei
		end
		table.insert(bamen.jotai.kesu, function()
			dai:Destroy()
			tama:Destroy()
		end)
	end,
	atari = function(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
		if ban < kazu then
			-- 糸が届いた先で絡む火花
			local here = bamen.root.Position
			local saki = Vector3.new(here.X, bamen.ashimoto + NAGE_SAKI, here.Z) + mukiOf(bamen.root) * bamen.hankei
			dogu.chirasu(saki, dogu.KIRAMEKI, dogu.iroOf(bamen.def.Iro2), 10, 0.7, 5)
			return
		end
		-- 締め: 手繰った糸を右から左へ水平に打ち払う（締めの判定の箱の中）
		local hit = bamen.kata.Hits[kazu]
		local nagasa = if hit then hit.Shape.Range else nil
		muchi(dogu, bamen, nagasa or bamen.hankei, habaOf(bamen, kazu, 6), true, 4.8, 4.4, true)
	end,
}

-- 通常 1 段目（OenItomuchi。糸鞭）。右上から左下へ
egakite.OenMuchi = {
	atari = function(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
		muchi(dogu, bamen, bamen.hankei, habaOf(bamen, 1, 6), true, 5.5, 4.2, false)
	end,
}

-- 通常 2 段目（OenKaeshi。返し糸）。左下から右上へ
egakite.OenKaeshi = {
	atari = function(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
		muchi(dogu, bamen, bamen.hankei, habaOf(bamen, 1, 7), false, 4.2, 5.5, false)
	end,
}

return egakite
