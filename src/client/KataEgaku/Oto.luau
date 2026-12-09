--!strict
-- 於兎（甲賀・巻物・口寄せ。兎を呼ぶ。#294）の型の見た目の描き手。種類（型の Enshutsu の Kind）→ 描き手の表を返す。
-- 形と道具は KataEgakuDogu.luau。描くだけで、当たり判定・ダメージ・予兆の印には触らない。素材は部品の色と組み込みの粒だけ。
--
-- - OtoHarai（通常 1。巻物払い）: 当たりで、紙の帯が前の箱の中を左から右へ走る（右上がりの弧。頭より上）
-- - OtoKaeshi（通常 2。巻物返し）: 当たりで、紙の帯が頭の上から前の地面へ落ちる（縦の弧）
-- - OtoKorogashi（通常 3。転がし巻）: 放した巻物が、判定の直線の上を判定の速さで跳ねながら転がり、通った所へ紙の帯を残す
-- - OtoHaneUsagi（チャージ。口寄せ・跳ね兎）: 溜めの間、足もとに小さな陣。当たりの少し前に陣から大兎が前へ弧を描いて跳び、
--   当たりの時刻に箱の中へ着地する（輪と粒）。もうひと跳ねして箱の先で消える
-- - OtoUsagi（乱舞。口寄せ・百兎走）: 予兆の間、頭の上に開いた紙の輪と、足もとに判定の半径まで広がる陣（外の輪と、兎の走る
--   向きの線）。当たりの時刻から、兎の群れが波の先（半径 × 経過 / bamen.namiByo）に合わせて放射に跳ねて走り、判定の端で消える。
--   群れが走り切る頃に、大兎が於兎の後ろへ落ちて白い粒を上げる。群れと大兎の部品は、予備動作の間に数フレームに分けて
--   先に作り、見えないまま置いておく（#317。当たりのフレームに作る重さを分ける。見た目は同じ）
--
-- 色は桜色（Iro か Iro2）と白と生成りの紙。陣・紙・輪は光る部品（Neon）。兎は光らせない（#308。昼の戦場で白く飛んで玉に
-- 見えた）。体・頭・耳・顔を色で分けた 12 部品で組む（下の USAGI_BUHIN）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

-- 生成りの紙の色（乱舞の頭の上の紙の輪。通常の 3 つの紙の帯は型の Iro）
local KAMI = Color3.fromRGB(255, 244, 214)
-- 地面の線の、地面からの高さ
local UKI = 0.22
-- チャージの陣の半径（陣は体の前に置く。箱は体から前だけなので、後ろへはみ出さない）と、陣の中心までの前への距離、
-- 大兎が跳び始める、当たりまでの秒数。着地する所と消える所（箱の長さに対する割合）
local HANE_JIN = 2.4
local HANE_JIN_MAE = 2.7
local HANE_TOBU = 0.42
local HANE_CHAKUCHI = 0.58
local HANE_SAKI = 0.74
-- 大兎の体の中心から一番下までの長さ（大きさ 1 の時）。地面に着く時（着地と、次のひと跳ねの始め）は跳ぶ向きへいっぱいに
-- 傾いていて、水平の時の 0.75 より腹と足が下がる
local HANE_SOKO = 0.88
-- 乱舞の兎が判定の端までに跳ねる回数と、跳ねる高さ（足もとから。下と上）
local HYAKU_HANE = 3
local HYAKU_SHITA = 2.4
local HYAKU_UE = 5.4
-- 乱舞の群れの兎の大きさ（1 で体の高さが 1.3、鼻の先から尾まで 2.7 スタッド）と、判定の端の手前で止める、体の中心から
-- 鼻と耳の先までの長さ（下りで前へ傾いた耳の先が 1.45 × 大きさ）
local HYAKU_OKISA = 1.6
local HYAKU_HANASAKI = 2.4
-- 乱舞の大兎が落ち始める、走り切るまでの秒数と、落ちた後に残る秒数、於兎の後ろへ離す距離
local OUSAGI_OCHIRU = 0.4
local OUSAGI_NOKORU = 0.75
-- （#308。光らない体にしたので、3.4 だと大兎の頭（中心から 4.0 前へ出る）が於兎の体に重なって隠した。重ならない距離へ離す）
local OUSAGI_USHIRO = 5.2
-- 乱舞の大兎の大きさ
local OUSAGI_OKISA = 3
-- 乱舞の兎（群れと大兎）を予備動作の間に先に作る、1 フレームの匹数（#317。1 匹 12 部品）
local HYAKU_TSUKURU = 2

-- 口寄せの兎（#308）。昼の明るい地面（草・土・白い石）でも形が読めるよう、光らない素材の色で体・頭・耳・顔を分ける。
-- 頭・耳の外・尾は白、体は頭より少し暗い薄い灰、下の側に濃い灰の腹と足（輪郭の代わり）、耳の内側に桃色、目は濃い赤、鼻は桃色
local USAGI_SHIRO = Color3.fromRGB(246, 244, 240)
local USAGI_KARADA = Color3.fromRGB(224, 220, 224)
local USAGI_HARA = Color3.fromRGB(158, 146, 156)
local USAGI_ASHI = Color3.fromRGB(112, 100, 112)
local USAGI_MIMI = Color3.fromRGB(235, 105, 150)
local USAGI_ME = Color3.fromRGB(176, 22, 48)
local USAGI_HANA = Color3.fromRGB(226, 92, 132)

-- 兎の部品 1 つ。katachi は Tama（球）・Daen（楕円の球。Part と球の SpecialMesh）・Tsutsu（円柱。軸は X）。
-- okisa と ichi は兎の大きさ 1 の時の値（兎の大きさを掛ける）。ichi は体の中心から（前が -Z、上が +Y）
type UsagiBuhin = { na: string, katachi: "Tama" | "Daen" | "Tsutsu", okisa: Vector3, ichi: CFrame, iro: Color3 }

-- 耳（長さ 1.5 = 頭の 1.5 倍）。付け根は頭の上の中、後ろへ 20 度倒し、外へ 12 度開く
local function mimiNoIchi(gawa: number): CFrame
	return CFrame.new(0.26 * gawa, 0.8, -0.73)
		* CFrame.Angles(math.rad(20), 0, math.rad(-12) * gawa)
		* CFrame.new(0, 0.66, 0)
end
-- 耳の内側（耳の前の面から少し出す）
local MIMI_UCHI = CFrame.new(0, -0.04, -0.08)

-- 兎 1 匹の部品（12）。一番下（足の裏・腹の下）は体の中心から 0.75 下（水平に立たせる時は、中心を足もと + 0.75 × 大きさ に
-- 置く。傾けて着地する跳ね兎は HANE_SOKO）。
-- 一番前は鼻の先の 1.35、一番後ろは尾の 1.37。体は前後に長い楕円、頭は体の前の端に半分出た別の球、耳は頭より長い
local USAGI_BUHIN: { UsagiBuhin } = {
	{
		na = "Karada",
		katachi = "Daen",
		okisa = Vector3.new(1.4, 1.3, 1.9),
		ichi = CFrame.new(0, 0.02, 0.15),
		iro = USAGI_KARADA,
	},
	-- 腹。体より下へずらした濃い灰の楕円（体の下の 3 割と後ろの下に、濃い縁として見える）
	{
		na = "Hara",
		katachi = "Daen",
		okisa = Vector3.new(1.3, 1.18, 1.8),
		ichi = CFrame.new(0, -0.16, 0.17),
		iro = USAGI_HARA,
	},
	{
		na = "Atama",
		katachi = "Tama",
		okisa = Vector3.new(1, 1, 1),
		ichi = CFrame.new(0, 0.42, -0.8),
		iro = USAGI_SHIRO,
	},
	{
		na = "MimiHidari",
		katachi = "Daen",
		okisa = Vector3.new(0.38, 1.5, 0.2),
		ichi = mimiNoIchi(-1),
		iro = USAGI_SHIRO,
	},
	{
		na = "MimiMigi",
		katachi = "Daen",
		okisa = Vector3.new(0.38, 1.5, 0.2),
		ichi = mimiNoIchi(1),
		iro = USAGI_SHIRO,
	},
	{
		na = "MimiUchiHidari",
		katachi = "Daen",
		okisa = Vector3.new(0.22, 1.12, 0.14),
		ichi = mimiNoIchi(-1) * MIMI_UCHI,
		iro = USAGI_MIMI,
	},
	{
		na = "MimiUchiMigi",
		katachi = "Daen",
		okisa = Vector3.new(0.22, 1.12, 0.14),
		ichi = mimiNoIchi(1) * MIMI_UCHI,
		iro = USAGI_MIMI,
	},
	-- 目。頭を横に貫く 1 本の円柱の両端が、頭の左右の前寄りに出る（横からは丸、前からは頭の両脇の濃い赤）
	{
		na = "Me",
		katachi = "Tsutsu",
		okisa = Vector3.new(0.96, 0.22, 0.22),
		ichi = CFrame.new(0, 0.5, -1.05),
		iro = USAGI_ME,
	},
	{
		na = "Hana",
		katachi = "Tama",
		okisa = Vector3.new(0.16, 0.16, 0.16),
		ichi = CFrame.new(0, 0.35, -1.265),
		iro = USAGI_HANA,
	},
	{
		na = "Shippo",
		katachi = "Tama",
		okisa = Vector3.new(0.5, 0.5, 0.5),
		ichi = CFrame.new(0, 0.2, 1.12),
		iro = USAGI_SHIRO,
	},
	-- 後ろ足。腹の両脇の下に、前へ長い濃い灰の楕円
	{
		na = "AshiHidari",
		katachi = "Daen",
		okisa = Vector3.new(0.42, 0.3, 1.25),
		ichi = CFrame.new(-0.5, -0.6, -0.1),
		iro = USAGI_ASHI,
	},
	{
		na = "AshiMigi",
		katachi = "Daen",
		okisa = Vector3.new(0.42, 0.3, 1.25),
		ichi = CFrame.new(0.5, -0.6, -0.1),
		iro = USAGI_ASHI,
	},
}

-- 体の向き（水平）
local function mukiOf(root: BasePart): Vector3
	local look = root.CFrame.LookVector
	local muki = Vector3.new(look.X, 0, look.Z)
	return if muki.Magnitude > 0.01 then muki.Unit else Vector3.new(0, 0, -1)
end

-- 兎（部品）。parts は USAGI_BUHIN と同じ並び。oki は今の大きさでの部品の置き場所（体の中心から）
type Usagi = { parts: { Part }, oki: { CFrame }, okisa: number, toumei: number }

-- 兎を作る（見えないまま。usagiWoOku で置く）。dogu.buhin の光る素材（Neon）を、光らない素材に替える
local function usagiWoTsukuru(dogu: Dogu): Usagi
	local usagi: Usagi = { parts = {}, oki = {}, okisa = 0, toumei = 1 }
	for index, buhin in USAGI_BUHIN do
		local part = dogu.buhin(buhin.okisa, buhin.iro, 1)
		part.Name = "Usagi" .. buhin.na
		part.Material = Enum.Material.SmoothPlastic
		if buhin.katachi == "Tama" then
			part.Shape = Enum.PartType.Ball
		elseif buhin.katachi == "Tsutsu" then
			part.Shape = Enum.PartType.Cylinder
		else
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		usagi.parts[index] = part
		usagi.oki[index] = buhin.ichi
	end
	return usagi
end

-- 兎の大きさを okisa にする（変わった時だけ書く）
local function usagiNoOkisa(usagi: Usagi, okisa: number)
	if usagi.okisa ~= okisa then
		usagi.okisa = okisa
		for index, buhin in USAGI_BUHIN do
			usagi.parts[index].Size = buhin.okisa * okisa
			usagi.oki[index] = CFrame.new(buhin.ichi.Position * okisa) * buhin.ichi.Rotation
		end
	end
end

-- 兎を置く場所を、まとめて書く並び（parts と cframes。同じ番号が組）へ足す。cframe は体の中心と向き（前が -Z）、okisa は
-- 大きさ（1 で体の高さが 1.3、足の裏から耳の先まで 2.85、鼻の先から尾まで 2.7 スタッド）。大きさと透明度は変わった時だけ
-- 書き、見えない間は足さない（動かさない）。並びは workspace:BulkMoveTo で 1 回に書く（#317。部品ごとに CFrame を書くと、
-- 群れの約 170 部品で 1 フレーム 2 ms を超えた）
local function usagiWoAtsumeru(
	usagi: Usagi,
	cframe: CFrame,
	okisa: number,
	toumei: number,
	parts: { BasePart },
	cframes: { CFrame }
)
	if usagi.toumei ~= toumei then
		usagi.toumei = toumei
		for _, part in usagi.parts do
			part.Transparency = toumei
		end
	end
	if toumei >= 1 then
		return
	end
	usagiNoOkisa(usagi, okisa)
	for index, part in usagi.parts do
		local n = #parts + 1
		parts[n] = part
		cframes[n] = cframe * usagi.oki[index]
	end
end

-- まとめた並びを 1 回に書いて、並びを空にする（次のフレームも同じ表を使う）
local function matometeOku(parts: { BasePart }, cframes: { CFrame })
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(parts)
		table.clear(cframes)
	end
end

-- 1 匹の兎を置く（usagiWoAtsumeru と同じ。並びはこの関数の中だけで使い回す）
local okuParts: { BasePart } = {}
local okuCframes: { CFrame } = {}
local function usagiWoOku(usagi: Usagi, cframe: CFrame, okisa: number, toumei: number)
	usagiWoAtsumeru(usagi, cframe, okisa, toumei, okuParts, okuCframes)
	matometeOku(okuParts, okuCframes)
end

local function usagiWoKesu(usagi: Usagi)
	for _, part in usagi.parts do
		part:Destroy()
	end
end

-- 乱舞の当たりで走らせる兎（群れと大兎）。予備動作の間に先に作って隠しておき、当たりで受け取る（#317。当たりのフレームに
-- まとめて作ると、1 フレームに部品 181 で、上限の部品 120・2 ms を超えた）。型ごとの見た目（bamen.jotai）で引く
type Junbi = { mure: { Usagi }, ousagi: Usagi?, kai: number }
local junbiOf: { [KataEgakuDogu.Jotai]: Junbi } = {}

-- 先に作る兎を、1 フレームに HYAKU_TSUKURU 匹まで作る（群れ kazu 匹、次に大兎）。大きさも先に合わせておく（当たりの
-- フレームに書かない）
local function usagiWoJunbi(dogu: Dogu, junbi: Junbi, kazu: number)
	for _ = 1, HYAKU_TSUKURU do
		if #junbi.mure < kazu then
			local usagi = usagiWoTsukuru(dogu)
			usagiNoOkisa(usagi, HYAKU_OKISA)
			table.insert(junbi.mure, usagi)
		elseif not junbi.ousagi then
			local ousagi = usagiWoTsukuru(dogu)
			usagiNoOkisa(ousagi, OUSAGI_OKISA)
			junbi.ousagi = ousagi
		else
			return
		end
	end
end

local function kakusu(parts: { Part })
	for _, part in parts do
		part.Transparency = 1
	end
end

-- 通常 1・2 の紙の帯。base の水平の円の上の弧を、端から端へ走らせて見せる（広がりと濃さは KataEnshutsu.hirogariOf）。
-- hirogaru が false なら半径は変えず、走らせるだけ。owari は帯が届き切った時に 1 回呼ぶ
local function kamiNoObi(
	dogu: Dogu,
	bamen: Bamen,
	base: CFrame,
	hankei: number,
	naka: number,
	hiraki: number,
	haba: number,
	hirogaru: boolean,
	owari: (() -> ())?
)
	local def = bamen.def
	local kami = dogu.waWoTsukuru(12, dogu.iroOf(def.Iro))
	local sen = dogu.waWoTsukuru(12, dogu.iroOf(def.Iro2))
	local todoita = false
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local hirogari, kosa = KataEnshutsu.hirogariOf(def, t)
			if not hirogari or not kosa then
				return
			end
			local miseru = math.clamp(t / def.Nobi * 1.25, 0, 1)
			local r = if hirogaru then hankei * hirogari else hankei
			-- 立てた紙の面（生成り）と、その真ん中を通る桜色の筋。筋は紙より厚くして、表からも裏からも見える
			dogu.waWoOku(kami, base, r, naka, hiraki, 0.14, haba, dogu.toumeiOf(0.08, kosa), false, miseru)
			dogu.waWoOku(sen, base, r, naka, hiraki, 0.3, haba * 0.16, dogu.toumeiOf(0, kosa), false, miseru)
			if owari and not todoita and t >= def.Nobi then
				todoita = true
				owari()
			end
		end,
		kesu = function()
			dogu.kesuAll(kami)
			dogu.kesuAll(sen)
		end,
	})
end

-- 通常 1（巻物払い）。前の箱の中を、紙の帯が左から右へ右上がりに走る
local function haraiAtari(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local shape = bamen.kata.Hits[1].Shape
	local haba = shape.Width or 8
	local here = bamen.root.Position
	local chushin = Vector3.new(here.X, bamen.ashimoto + 4.4, here.Z)
	local saki = bamen.hankei * 0.86
	-- 弧の両端が箱の幅の中に収まる開き
	local hiraki = 2 * math.asin(math.clamp((haba / 2 - 0.4) / saki, 0, 1))
	-- 向きの軸で裏返して左から右へ走らせ、右を少し高くする
	local base = CFrame.lookAt(chushin, chushin + mukiOf(bamen.root)) * CFrame.Angles(0, 0, math.pi + math.rad(10))
	kamiNoObi(dogu, bamen, base, saki, 0, hiraki, 1.5, true, nil)
end

-- 通常 2（巻物返し）。紙の帯が頭の上から前の地面へ落ちる（体の向きに立てた縦の弧）
local function kaeshiAtari(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local def = bamen.def
	local here = bamen.root.Position
	local muki = mukiOf(bamen.root)
	local chushin = Vector3.new(here.X, bamen.ashimoto + 1.2, here.Z)
	local hankei = math.min(bamen.hankei * 0.8, 7.2)
	-- 向きの軸で 90 度倒すと、円が体の向きに立つ（負の角度が上、0 が前）。真上の少し前から、前の地面の少し上まで
	local base = CFrame.lookAt(chushin, chushin + muki) * CFrame.Angles(0, 0, math.pi / 2)
	local ue, shita = math.rad(-80), math.rad(5)
	local ochiru = chushin + muki * hankei
	kamiNoObi(dogu, bamen, base, hankei, (ue + shita) / 2, shita - ue, 2.4, false, function()
		dogu.chirasu(ochiru, dogu.KIRAMEKI, dogu.iroOf(def.Iro), 10, 0.7, 9)
	end)
end

-- 通常 3（転がし巻）。放した巻物が判定の直線の上を判定の速さで跳ねながら転がり、通った所へ紙の帯を残す
local function korogashiAtari(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local def = bamen.def
	local shape = bamen.kata.Hits[1].Shape
	local nagasa = shape.Length or bamen.hankei
	local hayasa = shape.Speed or 60
	local haba = (shape.Width or 4) * 0.7
	local muki = mukiOf(bamen.root)
	local here = bamen.root.Position
	local moto = Vector3.new(here.X, bamen.ashimoto, here.Z)
	local kamiIro = dogu.iroOf(def.Iro)
	local momo = dogu.iroOf(def.Iro2)
	local kazu = math.max(math.floor(def.Kazu), 1)
	local kizami = nagasa / kazu
	-- 3 回跳ねる（地面の近くから、下忍の頭より上まで）
	local function ichiOf(x: number): Vector3
		local takasa = 1 + 3.4 * math.abs(math.sin(math.pi * x / (nagasa / 3)))
		return moto + muki * x + Vector3.new(0, takasa, 0)
	end
	local obi: { Part } = {}
	for index = 1, kazu do
		obi[index] = dogu.buhin(Vector3.new(haba, 0.12, 1), kamiIro, 1)
	end
	-- 巻物の巻き（円柱の軸は X = 体の横）と、真ん中の紐
	local maki = dogu.buhin(Vector3.new(haba + 0.4, 1.5, 1.5), kamiIro, 1)
	maki.Shape = Enum.PartType.Cylinder
	local himo = dogu.buhin(Vector3.new(0.5, 1.7, 1.7), momo, 1)
	himo.Shape = Enum.PartType.Cylinder
	local todoku = nagasa / hayasa
	-- 巻きと帯は、巻きの太さの分だけ直線の先の手前で止める
	local owari = nagasa - 0.8
	local todoita = false
	dogu.tasu({
		hajime = os.clock(),
		nagasa = todoku + def.Nokori,
		koshin = function(t: number)
			local x = math.min(t * hayasa, owari)
			local kosa = if t <= todoku then 1 else 1 - (t - todoku) / def.Nokori
			-- 巻きは、ほどけるほど細くなる
			local futosa = 1.5 - 0.7 * x / nagasa
			local ichi = ichiOf(x)
			local muku = CFrame.lookAt(ichi, ichi + muki)
			maki.Size = Vector3.new(haba + 0.4, futosa, futosa)
			maki.CFrame = muku
			himo.Size = Vector3.new(0.5, futosa + 0.2, futosa + 0.2)
			himo.CFrame = muku
			local makiToumei = if t <= todoku then 0 else 1
			maki.Transparency = makiToumei
			himo.Transparency = makiToumei
			for index, part in obi do
				local x0 = (index - 1) * kizami
				local x1 = math.min(index * kizami, x)
				if x1 - x0 < 0.05 then
					part.Transparency = 1
					continue
				end
				local p0, p1 = ichiOf(x0), ichiOf(x1)
				part.Size = Vector3.new(haba, 0.12, (p1 - p0).Magnitude * 1.04)
				part.CFrame = CFrame.lookAt((p0 + p1) / 2, p1)
				part.Transparency = dogu.toumeiOf(0.08, kosa)
			end
			if not todoita and t >= todoku then
				todoita = true
				dogu.chirasu(ichiOf(owari), dogu.KIRAMEKI, momo, 16, 0.8, 10)
			end
		end,
		kesu = function()
			dogu.kesuAll(obi)
			maki:Destroy()
			himo:Destroy()
		end,
	})
	dogu.shime(def, here, nagasa)
end

-- チャージ（口寄せ・跳ね兎）。溜めの間の足もとの陣と、陣から前へ跳ぶ大兎
local function haneUsagiHajime(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local nagasa = bamen.hankei
	local yobi = bamen.timeline.Startup
	local momo = dogu.iroOf(def.Iro)
	local soto = dogu.waWoTsukuru(16, momo)
	-- 内の輪は 6 つの辺（六角。外の輪と逆に回る）
	local uchi = dogu.waWoTsukuru(6, momo)
	local usagi = usagiWoTsukuru(dogu)
	local okisa = 2.6
	local hankeiUsagi = HANE_SOKO * okisa
	local chakuchi = nagasa * HANE_CHAKUCHI
	local saki = nagasa * HANE_SAKI
	bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		local here = root.Position
		local muki = mukiOf(root)
		local ato = math.max(t - yobi, 0)
		-- 陣は予備動作の 4 割で広がりきり、当たりの後に薄れて消える
		local a = math.clamp(t / (yobi * 0.4), 0, 1)
		local hirogari = 1 - (1 - a) ^ 2
		local kosa = 1 - math.clamp(ato / def.Nokori, 0, 1)
		if kosa <= 0 then
			kakusu(soto)
			kakusu(uchi)
		else
			local base = CFrame.new(Vector3.new(here.X, ashimoto + UKI, here.Z) + muki * HANE_JIN_MAE)
			local r = math.max(HANE_JIN * hirogari, 0.1)
			dogu.waWoOku(
				soto,
				base * CFrame.Angles(0, t * 1.2, 0),
				r,
				0,
				math.pi * 2,
				0.3,
				0.12,
				dogu.toumeiOf(0.1, kosa),
				false,
				1
			)
			dogu.waWoOku(
				uchi,
				base * CFrame.Angles(0, -t * 2, 0),
				r * 0.62,
				0,
				math.pi * 2,
				0.25,
				0.12,
				dogu.toumeiOf(0.2, kosa),
				false,
				1
			)
		end
		-- 大兎。当たりの HANE_TOBU 秒前に陣から出て、当たりの時刻に着地する。もうひと跳ねして箱の先で消える
		local s = t - (yobi - HANE_TOBU)
		local nokoru = def.Nokori
		if s < 0 or ato > nokoru then
			usagiWoOku(usagi, CFrame.new(here), okisa, 1)
			return
		end
		local mae: number, takasa: number, noboru: number, toumei: number, bai: number
		if ato <= 0 then
			local u = s / HANE_TOBU
			mae = HANE_JIN_MAE + (chakuchi - HANE_JIN_MAE) * u
			takasa = 5.2 * 4 * u * (1 - u)
			noboru = 5.2 * 4 * (1 - 2 * u) / (chakuchi - HANE_JIN_MAE)
			toumei = 0
			-- 陣から出る間に大きくなる
			bai = 0.35 + 0.65 * math.clamp(u / 0.3, 0, 1)
		else
			local u = ato / nokoru
			mae = chakuchi + (saki - chakuchi) * u
			takasa = 2 * 4 * u * (1 - u)
			noboru = 2 * 4 * (1 - 2 * u) / (saki - chakuchi)
			toumei = u
			bai = 1
		end
		local ichi = Vector3.new(here.X, ashimoto + hankeiUsagi * bai + takasa, here.Z) + muki * mae
		-- 跳ぶ向きへ少しだけ傾ける（傾けすぎると、下りで耳が頭の前へ倒れて箱の先へ出る）
		local muku = CFrame.lookAt(ichi, ichi + muki + Vector3.new(0, math.clamp(noboru, -0.45, 0.45), 0))
		usagiWoOku(usagi, muku, okisa * bai, toumei)
	end
	table.insert(bamen.jotai.kesu, function()
		dogu.kesuAll(soto)
		dogu.kesuAll(uchi)
		usagiWoKesu(usagi)
	end)
end

-- チャージの当たり。大兎の着地の輪と粒（箱の幅の中）
local function haneUsagiAtari(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local def = bamen.def
	local shape = bamen.kata.Hits[1].Shape
	local haba = shape.Width or 9
	local here = bamen.root.Position
	local chakuchi = Vector3.new(here.X, bamen.ashimoto, here.Z) + mukiOf(bamen.root) * bamen.hankei * HANE_CHAKUCHI
	local momo = dogu.iroOf(def.Iro)
	dogu.hirogaruWa(def, CFrame.new(chakuchi + Vector3.new(0, UKI, 0)), haba / 2 * 0.92, momo, 0.5, 0.1)
	dogu.chirasu(chakuchi + Vector3.new(0, 1.5, 0), dogu.KEMURI, dogu.iroOf(def.Iro2), 16, 3, 16)
	dogu.chirasu(chakuchi + Vector3.new(0, 3.6, 0), dogu.KIRAMEKI, momo, 20, 1, 22)
	dogu.shime(def, chakuchi, bamen.hankei)
end

-- 型の向きを、輪の角度（ラジアン）にする
local function kakudoOf(root: BasePart): number
	local muki = mukiOf(root)
	return math.atan2(-muki.X, -muki.Z)
end

-- 乱舞（口寄せ・百兎走）の予兆。頭の上に開いた紙の輪と、足もとに判定の半径まで広がる陣（外の輪と、兎の走る向きの線）
local function hyakuHajime(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local hankei = bamen.hankei
	local yobi = bamen.timeline.Startup
	local momo = dogu.iroOf(def.Iro)
	local kazu = math.max(math.floor(def.Kazu), 1)
	local soto = dogu.waWoTsukuru(20, momo)
	local sen: { Part } = {}
	for index = 1, kazu do
		sen[index] = dogu.buhin(Vector3.new(0.22, 0.12, 1), momo, 1)
	end
	local kami = dogu.waWoTsukuru(12, KAMI)
	local kamiSen = dogu.waWoTsukuru(12, momo)
	local senParts: { BasePart } = {}
	local senCframes: { CFrame } = {}
	local senNagasa = -1
	local senToumei = -1
	local kieta = false
	local kamiKieta = false
	-- 当たりで走らせる兎は、陣と紙を作ったフレームの次から、当たりの前までに先に作る（見えないまま。#317）
	local jotai = bamen.jotai
	local junbi: Junbi = { mure = {}, ousagi = nil, kai = 0 }
	junbiOf[jotai] = junbi
	jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		junbi.kai += 1
		if junbi.kai >= 2 and t < yobi and junbiOf[jotai] == junbi then
			usagiWoJunbi(dogu, junbi, kazu)
		end
		if kieta then
			return
		end
		local here = root.Position
		local ato = math.max(t - yobi, 0)
		local kosa = 1 - math.clamp(ato / def.Nokori, 0, 1)
		if kosa <= 0 then
			-- 群れが走り出したら、陣と紙は片付ける（部品を残さない）
			kieta = true
			dogu.kesuAll(soto)
			dogu.kesuAll(sen)
			return
		end
		-- 陣は予備動作の 6 割で判定の半径へ届き、当たりまでその大きさで回る
		local a = math.clamp(t / (yobi * 0.6), 0, 1)
		local hirogari = 1 - (1 - a) ^ 2
		local base = CFrame.new(here.X, ashimoto + UKI, here.Z)
		local r = math.max((hankei - 0.5) * hirogari, 0.2)
		dogu.waWoOku(
			soto,
			base * CFrame.Angles(0, t * 0.6, 0),
			r,
			0,
			math.pi * 2,
			0.35,
			0.12,
			dogu.toumeiOf(0.1, kosa),
			false,
			1
		)
		-- 兎の走る向きの細い線（中心の近くから輪の手前まで）
		local moto = kakudoOf(root)
		local uchi = hankei * 0.1
		local nagasa = math.max(r * 0.96 - uchi, 0.1)
		-- 長さと透明度は変わった時だけ書き、置き場所は BulkMoveTo で 1 回に書く（#317。当たりの後は群れと重なって続く）
		local senKaeru = nagasa ~= senNagasa
		senNagasa = nagasa
		local toumei = dogu.toumeiOf(0.35, kosa)
		local toumeiKaeru = toumei ~= senToumei
		senToumei = toumei
		for index, part in sen do
			if senKaeru then
				part.Size = Vector3.new(0.22, 0.12, nagasa)
			end
			if toumeiKaeru then
				part.Transparency = toumei
			end
			senParts[index] = part
			senCframes[index] = base
				* CFrame.Angles(0, moto + (index - 1) * math.pi * 2 / kazu, 0)
				* CFrame.new(0, 0, -(uchi + nagasa / 2))
		end
		matometeOku(senParts, senCframes)
		-- 頭の上の紙の輪（巻物を掲げた頃から開き、回る）。叩きつけた後は粒になって散る（hyakuAtari）
		if t >= yobi then
			if not kamiKieta then
				kamiKieta = true
				dogu.kesuAll(kami)
				dogu.kesuAll(kamiSen)
			end
		elseif t < 0.15 then
			kakusu(kami)
			kakusu(kamiSen)
		else
			local hiraku = math.clamp((t - 0.15) / 0.3, 0, 1)
			local kamiBase = CFrame.new(here.X, ashimoto + 6.9, here.Z) * CFrame.Angles(0, -t * 2.4, 0)
			local kamiHankei = 0.6 + 2.8 * hiraku
			dogu.waWoOku(kami, kamiBase, kamiHankei, 0, math.pi * 2, 0.12, 1.2, 0.08, false, 1)
			dogu.waWoOku(kamiSen, kamiBase, kamiHankei, 0, math.pi * 2, 0.26, 0.2, 0, false, 1)
		end
	end
	table.insert(jotai.kesu, function()
		if not kieta then
			kieta = true
			dogu.kesuAll(soto)
			dogu.kesuAll(sen)
		end
		if not kamiKieta then
			kamiKieta = true
			dogu.kesuAll(kami)
			dogu.kesuAll(kamiSen)
		end
		-- 当たりの前にやめた時は、先に作った兎を片付ける（当たりで受け取った兎は、当たりの見た目が片付ける）
		if junbiOf[jotai] == junbi then
			junbiOf[jotai] = nil
			for _, usagi in junbi.mure do
				usagiWoKesu(usagi)
			end
			local ousagi = junbi.ousagi
			if ousagi then
				usagiWoKesu(ousagi)
			end
		end
	end)
end

-- 乱舞の当たり。兎の群れが波の先に合わせて放射に走り、走り切る頃に大兎が於兎の後ろへ落ちる
local function hyakuAtari(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local def = bamen.def
	local hankei = bamen.hankei
	-- 兎の群れと大兎の落ちる秒は、判定の衝撃の輪（波）が外周へ着く秒（型の速さを掛ける前の Active。bamen.namiByo。#451）
	local active = math.max(bamen.namiByo, 0.1)
	local root = bamen.root
	local here = root.Position
	local ashimoto = bamen.ashimoto
	local muki = mukiOf(root)
	local moto = kakudoOf(root)
	local momo = dogu.iroOf(def.Iro)
	local shiro = dogu.iroOf(def.Iro2)
	local kazu = math.max(math.floor(def.Kazu), 1)
	-- 紙の輪が散る
	dogu.chirasu(Vector3.new(here.X, ashimoto + 6.6, here.Z), dogu.KIRAMEKI, KAMI, 24, 0.9, 16)
	-- 予備動作の間に先に作った兎を受け取り、足りない分だけここで作る（#317）
	local junbi = junbiOf[bamen.jotai]
	junbiOf[bamen.jotai] = nil
	local mure: { Usagi } = if junbi then junbi.mure else {}
	for index = #mure + 1, kazu do
		mure[index] = usagiWoTsukuru(dogu)
	end
	-- 群れの全部の部品の置き場所を、1 フレームに 1 回の BulkMoveTo で書く（#317）
	local mureParts: { BasePart } = {}
	local mureCframes: { CFrame } = {}
	dogu.tasu({
		hajime = os.clock(),
		nagasa = active + 0.05,
		koshin = function(t: number)
			-- 波の先 = 半径 × 経過 / namiByo。終わりの 15% で薄れて、判定の端で消える
			local susumi = math.clamp(t / active, 0, 1)
			local kyori = math.max((hankei - HYAKU_HANASAKI) * susumi, 1.2)
			local toumei = dogu.toumeiOf(0, (1 - susumi) / 0.15)
			for index, usagi in mure do
				local kakudo = moto + (index - 1) * math.pi * 2 / kazu
				local saki = Vector3.new(-math.sin(kakudo), 0, -math.cos(kakudo))
				-- 隣の兎と跳ねる拍子を半分ずらす（いつもどれかが頭の上に見える）
				local iso = math.pi * (susumi * HYAKU_HANE + (if index % 2 == 0 then 0.5 else 0))
				local nami = math.sin(iso)
				local takasa = HYAKU_SHITA + (HYAKU_UE - HYAKU_SHITA) * math.abs(nami)
				local noboru = math.cos(iso) * (if nami >= 0 then 0.7 else -0.7)
				local ichi = Vector3.new(here.X, ashimoto + takasa, here.Z) + saki * kyori
				usagiWoAtsumeru(
					usagi,
					CFrame.lookAt(ichi, ichi + saki + Vector3.new(0, noboru, 0)),
					HYAKU_OKISA,
					toumei,
					mureParts,
					mureCframes
				)
			end
			matometeOku(mureParts, mureCframes)
		end,
		kesu = function()
			for _, usagi in mure do
				usagiWoKesu(usagi)
			end
		end,
	})
	-- 大兎
	local ousagi = if junbi and junbi.ousagi then junbi.ousagi else usagiWoTsukuru(dogu)
	local okisa = OUSAGI_OKISA
	local tatsu = Vector3.new(here.X, ashimoto + 0.75 * okisa, here.Z) - muki * OUSAGI_USHIRO
	local ochiru = active - OUSAGI_OCHIRU
	local ochita = false
	dogu.tasu({
		hajime = os.clock(),
		nagasa = active + OUSAGI_NOKORU,
		koshin = function(t: number)
			if t < ochiru then
				usagiWoOku(ousagi, CFrame.new(tatsu), okisa, 1)
				return
			end
			local ato = t - active
			local takasa = 0
			local toumei = 0
			if ato < 0 then
				-- 速くなりながら落ちる
				local u = (t - ochiru) / OUSAGI_OCHIRU
				takasa = 14 * (1 - u * u)
				toumei = 0.6 * (1 - u)
			else
				if not ochita then
					ochita = true
					dogu.chirasu(tatsu + Vector3.new(0, -0.5, 0), dogu.KEMURI, shiro, 22, 3.4, 18)
					dogu.chirasu(tatsu + Vector3.new(0, 2.5, 0), dogu.KIRAMEKI, momo, 26, 1.1, 24)
				end
				-- 着地で小さく弾み、後半で薄れる
				takasa = 0.9 * math.abs(math.sin(ato * 9)) * math.max(1 - ato / 0.5, 0)
				toumei = math.clamp((ato - 0.35) / (OUSAGI_NOKORU - 0.35), 0, 1)
			end
			local ichi = tatsu + Vector3.new(0, takasa, 0)
			usagiWoOku(ousagi, CFrame.lookAt(ichi, ichi + muki), okisa, toumei)
		end,
		kesu = function()
			usagiWoKesu(ousagi)
		end,
	})
	dogu.shime(def, here, hankei)
end

local egakite: { [string]: KataEgakuDogu.Egakite } = {
	OtoHarai = { atari = haraiAtari },
	OtoKaeshi = { atari = kaeshiAtari },
	OtoKorogashi = { atari = korogashiAtari },
	OtoHaneUsagi = { hajime = haneUsagiHajime, atari = haneUsagiAtari },
	OtoUsagi = { hajime = hyakuHajime, atari = hyakuAtari },
}

return egakite
