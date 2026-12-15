--!strict
-- コンガ（甲賀・拳・影分身。#297）の型の見た目の描き手。種類（型の Enshutsu の Kind）→ 描き手の表を返す。
-- 形と道具は KataEgakuDogu.luau、呼ぶのは KataEnshutsuController（種類で引くだけ）。描くだけで、判定・ダメージ・予兆には触らない。
--
-- 見分け方は「拳の衝撃」の形と、明るい紫・紫紺（影）・土の茶（地割れ）。於兎の白い兎と紙、宇迦の橙の火、おえんの光る糸、
-- イズナの青白い狐火と重ねない。通常とチャージの素材は、太いかすれ・地割れ・波紋・閃光の絵（KataKazari。#557。前は Neon の
-- 部品を並べた輪・弧・折れ線と光の玉で、仮の部品に見えた）と石のつぶて、組み込みの粒の絵。乱舞（KongaKagebunshin）は前のまま
-- - KongaKenatsu（剛拳）: 当たりで、拳の先から前へ抜ける拳圧の筋（太いかすれの帯）と、先で広がる拳圧の輪（波紋の絵）
-- - KongaKenko（返し拳）: 当たりで、体の左から右へ走る横の衝撃の帯（太いかすれの弧。判定の扇の開きまで）と、振り抜いた先の閃光
-- - KongaJiware（叩き割り）: 当たりで、叩いた所の閃光と、そこから前へ走る地割れ（Kazu 本）と、跳ね上がる土のつぶて
-- - KongaJihibiki（地響き）: 溜めの間、足元へ寄って浮く土のつぶてと、両の拳の奥の光。当たりで、足元の閃光と、足元から放射に
--   走る地割れ（Kazu 本。波と同じ速さで判定の半径まで）と、割れ目の上で跳ねる土のつぶて。輪そのものは判定の見た目（Funshutsu）が描く
-- - KongaKagebunshin（影分身・百烈突進）: 溜めの間、体の両脇（分身の出る所）に立ち上がる人影と足元の輪と影の煙。当たりごとに、
--   本体と左右の 3 本の残像の筋と楔が帯の上を前へ走る。締めは 3 本が帯の先で 1 つに重なり、衝撃の輪と柱と土のつぶて
-- 大きさは判定の形から決める（前へ届く長さは bamen.hankei、帯の幅は判定の Width、扇の開きは判定の Angle）。判定の外へは描かない

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bunshin = require(ReplicatedStorage.Shared.Bunshin)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

-- 地面の線の、足もとからの高さ
local JIMEN_UKI = 0.22
-- 飛ぶ物・弧・筋の、足もとからの高さ（周りを囲む下忍の頭より上）
local TAKASA = 4.2
-- 土のつぶての色（締めの衝撃で跳ねる土。地割れの型は型の Iro2 を使う）
local TSUCHI = Color3.fromRGB(150, 96, 52)
-- 土のつぶてを落とす強さ（スタッド/秒²）
local JURYOKU = 60
-- 残像の筋の先の楔の、1 本の長さと開き（ラジアン）
local KUSABI = 2.2
local KUSABI_HIRAKI = math.rad(35)
-- 溜めの間の人影の高さ
local KAGE_TAKASA = 4.6
-- 剛拳の拳圧の筋。体の真ん中から筋が始まる距離、根元の幅（先の幅に対する割合）、光の足し込み、いちばん濃いときの透明度、
-- 先の輪を出すまでの秒（Nobi に対する割合）
local KEN_HAJIME = 1.5
local KEN_MOTO = 0.45
local KEN_HIKARI = 0.6
local KEN_TOUMEI = 0.05
local KEN_WA_OKURE = 0.5
-- 波紋の絵の、外の輪の直径（絵の 1 辺に対する割合）
local HAMON_FUCHI = 0.88
-- 返し拳の衝撃の帯。真ん中を通す半径（扇の半径に対する割合。帯の幅を足しても扇の中）、幅（始め・終わり）、光の足し込み、
-- いちばん濃いときの透明度、振り抜いた先の閃光の大きさと秒
local KO_HANKEI = 0.62
local KO_HABA0 = 1.4
local KO_HABA1 = 3.6
local KO_HIKARI = 0.6
local KO_TOUMEI = 0.05
local KO_SENKO = 3
local KO_SENKO_BYO = 0.18
-- 地割れ。幅（太い始め・細い先。叩き割りの脇の割れ目は WARE_WAKI 倍）、地面から浮かす高さ、走り終えてから残る秒、
-- 走った瞬間の縁の光（光の足し込みと、消えるまでの秒）、1 フレームに作る帯の数とつぶての数
local WARE_HABA0 = 4
local WARE_HABA1 = 2
local WARE_WAKI = 0.8
local WARE_UKI = 0.12
local WARE_NOKORU = 0.3
-- 走った瞬間の光の足し込みは 0（絵が出遅れていた時に色の板に見え、足さずに確かめた形のまま。#557）
local WARE_HIKARI = 0
local WARE_HIKARU = 0.28
local WARE_KOMA = 4
-- 土のつぶて（石）の色。型の色（橙）へ、岩の暗い茶を ISHI_MAZE の割合で混ぜる（橙のままだと、仮の部品の立方体に見えた）
local ISHI_IRO = Color3.fromRGB(74, 56, 44)
local ISHI_MAZE = 0.65
local TSUBUTE_KOMA = 3
-- 叩いた所の閃光の大きさ・秒・カメラから見て奥へずらすスタッド。地響きの足元の閃光の大きさと奥
local UCHI_SENKO = 4.5
local UCHI_SENKO_BYO = 0.24
local UCHI_SENKO_OKU = 1.5
local JIHIBIKI_SENKO = 6.5
local JIHIBIKI_SENKO_OKU = 2.5
-- 地響きの溜めの拳の光。大きさ（始め・溜めきった時）、カメラから見て奥へずらすスタッド、いちばん濃いときの透明度、回る速さ（度/秒）
local TE_HIKARI0 = 1.4
local TE_HIKARI1 = 4.2
local TE_HIKARI_OKU = 1.2
local TE_HIKARI_TOUMEI = 0.1
local TE_HIKARI_MAWARI = 70

-- 体の向き（水平）と、体の右
local function mukiOf(root: BasePart): (Vector3, Vector3)
	local look = root.CFrame.LookVector
	local muki = Vector3.new(look.X, 0, look.Z)
	muki = if muki.Magnitude > 0.01 then muki.Unit else Vector3.new(0, 0, -1)
	return muki, Vector3.new(-muki.Z, 0, muki.X)
end

-- 判定の箱の幅（無ければ 6）
local function habaOf(bamen: Bamen): number
	local hit = bamen.kata.Hits[1]
	local haba = if hit then hit.Shape.Width else nil
	return if haba then haba else 6
end

-- 跳ね上がる土のつぶて。okure 秒後に moto から hayasa で跳ね、落ちながら小さくなって消える
type Tsubute = { part: Part, moto: Vector3, hayasa: Vector3, mawari: Vector3, okisa: number, okure: number }

local function tsubuteWoTsukuru(
	dogu: Dogu,
	color: Color3,
	moto: Vector3,
	hayasa: Vector3,
	okisa: number,
	okure: number,
	random: Random
): Tsubute
	local part = dogu.buhin(Vector3.new(okisa, okisa, okisa), color, 1)
	return {
		part = part,
		moto = moto,
		hayasa = hayasa,
		mawari = Vector3.new(random:NextNumber(-9, 9), random:NextNumber(-9, 9), random:NextNumber(-9, 9)),
		okisa = okisa,
		okure = okure,
	}
end

local function tsubuteWoOku(dogu: Dogu, list: { Tsubute }, t: number, nagasa: number)
	for _, item in list do
		local keika = t - item.okure
		if keika < 0 then
			item.part.Transparency = 1
			continue
		end
		local kosa = 1 - math.clamp(keika / math.max(nagasa - item.okure, 0.05), 0, 1)
		local ichi = item.moto + item.hayasa * keika - Vector3.new(0, JURYOKU * keika * keika / 2, 0)
		if ichi.Y < item.moto.Y then
			ichi = Vector3.new(ichi.X, item.moto.Y, ichi.Z)
		end
		local okisa = item.okisa * (0.4 + 0.6 * kosa)
		item.part.Size = Vector3.new(okisa, okisa, okisa)
		item.part.CFrame = CFrame.new(ichi)
			* CFrame.Angles(item.mawari.X * keika, item.mawari.Y * keika, item.mawari.Z * keika)
		item.part.Transparency = dogu.toumeiOf(0.05, kosa * 2.5)
	end
end

local function tsubuteWoKesu(list: { Tsubute })
	for _, item in list do
		item.part:Destroy()
	end
end

-- 地割れ 1 本（黒い芯に色の縁の絵の帯。a が太い始め、b が細い先）と、割れ目の上で跳ねる土のつぶての種（okure 秒後に moto から跳ねる）
type Ware = { a: Vector3, b: Vector3, haba0: number, haba1: number, image: string, obi: KataKazari.Obi? }
type Tane = { moto: Vector3, hayasa: Vector3, okisa: number, okure: number, dashita: boolean }

-- 地割れを a から b へ hashiru 秒で走らせ、nokoru 秒残して kieru 秒で消す（前は Neon の部品をつないだ白い折れ線）。走った瞬間だけ
-- 縁が光る。土のつぶては、跳ね始める時に石の部品で作り、tsubuteByo 秒で消える。帯は 1 フレームに WARE_KOMA 本、つぶては
-- TSUBUTE_KOMA 個まで作る（当たりのフレームに重ねない）
local function wareWoHashiraseru(
	dogu: Dogu,
	list: { Ware },
	tane: { Tane },
	color: Color3,
	tsuchi: Color3,
	hashiru: number,
	nokoru: number,
	kieru: number,
	tsubuteByo: number
)
	local random = Random.new()
	local tsubute: { Tsubute } = {}
	local hashiruByo = math.max(hashiru, 0.01)
	local sorotta = false
	dogu.tasu({
		hajime = os.clock(),
		nagasa = math.max(hashiru + nokoru + kieru, tsubuteByo),
		koshin = function(t: number)
			-- 走り終えて光も消えた後、薄れ始めるまでは、帯に何も書かない
			if not sorotta or t <= math.max(hashiruByo, WARE_HIKARU) + 0.05 or t >= hashiru + nokoru then
				local made = math.clamp(t / hashiruByo, 0, 1)
				local toumei = math.clamp((t - hashiru - nokoru) / math.max(kieru, 0.01), 0, 1)
				local hikari = WARE_HIKARI * (1 - math.clamp(t / WARE_HIKARU, 0, 1))
				local tsukutta = 0
				local nokori = false
				for _, item in list do
					if not item.obi then
						if tsukutta >= WARE_KOMA then
							nokori = true
							continue
						end
						tsukutta += 1
						item.obi = KataKazari.jimenObi(
							dogu,
							item.a,
							item.b,
							item.haba0,
							item.haba1,
							WARE_UKI,
							item.image,
							color,
							hikari
						)
					end
					local obi = item.obi :: KataKazari.Obi
					obi.beam.LightEmission = hikari
					KataKazari.obiWoMiseru(obi, made, toumei)
				end
				sorotta = not nokori
			end
			local dashita = 0
			for _, item in tane do
				if not item.dashita and t >= item.okure and dashita < TSUBUTE_KOMA then
					item.dashita = true
					dashita += 1
					local made = tsubuteWoTsukuru(dogu, tsuchi, item.moto, item.hayasa, item.okisa, item.okure, random)
					-- 光る部品でなく、暗い色の石にする（前は橙に光る立方体で、仮の部品に見えた）
					made.part.Material = Enum.Material.Slate
					made.part.Color = tsuchi:Lerp(ISHI_IRO, ISHI_MAZE)
					table.insert(tsubute, made)
				end
			end
			tsubuteWoOku(dogu, tsubute, t, tsubuteByo)
		end,
		kesu = function()
			for _, item in list do
				if item.obi then
					item.obi.dai:Destroy()
				end
			end
			tsubuteWoKesu(tsubute)
		end,
	})
end

-- 地面の点 ten の真下（真上）の地面の高さへ合わせた点
local function jimenE(jimenOf: (x: number, z: number) -> number, ten: Vector3): Vector3
	return Vector3.new(ten.X, jimenOf(ten.X, ten.Z), ten.Z)
end

-- 剛拳: 拳の先から前へ抜ける拳圧の筋（太いかすれの帯。先ほど太い）と、先で広がる拳圧の輪（波紋の絵）。前は Neon の部品を
-- 並べた縦の輪 3 つと芯の棒
local function kenatsu(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local def = bamen.def
	local muki, _ = mukiOf(bamen.root)
	local here = bamen.root.Position
	local moto = Vector3.new(here.X, bamen.ashimoto + TAKASA, here.Z)
	local hankei = bamen.hankei
	local akarui = dogu.iroOf(def.Iro)
	-- 輪の半径は、箱の幅と、下忍の頭より上の帯（足もとから 2.8〜5.6）の中に収める
	local wa = math.min(1.4, habaOf(bamen) / 2 - 0.4)
	local saki = math.max(hankei * 0.96, KEN_HAJIME + 0.5)
	local obi = KataKazari.obi(
		dogu,
		moto + muki * KEN_HAJIME,
		moto + muki * saki,
		wa * 2 * KEN_MOTO,
		wa * 2,
		KataKazari.E.OMOI,
		akarui,
		KEN_HIKARI
	)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local _, kosa = KataEnshutsu.hirogariOf(def, t)
			KataKazari.obiWoMiseru(obi, math.clamp(t / def.Nobi, 0, 1), dogu.toumeiOf(KEN_TOUMEI, kosa or 0))
		end,
		kesu = function()
			obi.dai:Destroy()
		end,
	})
	-- 輪は、筋が届く頃に先の手前で広がる（絵の外の輪が、輪の半径まで）
	local okisa = wa * 2 / HAMON_FUCHI
	KataKazari.hirogaru(
		dogu,
		moto + muki * math.max(saki - wa, KEN_HAJIME),
		akarui,
		okisa * 0.3,
		okisa,
		KataEnshutsu.nagasaOf(def),
		0,
		KataKazari.E.HAMON,
		def.Nobi * KEN_WA_OKURE
	)
	dogu.chirasu(moto + muki * math.min(hankei * 0.7, hankei - 1), dogu.KIRAMEKI, akarui, 10, 0.7, hankei)
end

-- 返し拳: 体の左から右へ走る横の衝撃の帯（太いかすれの弧）と、振り抜いた先の細かい閃光。前は Neon の部品を並べた弧 2 本と光の玉
local function kenko(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local def = bamen.def
	local muki, _ = mukiOf(bamen.root)
	local here = bamen.root.Position
	local chushin = Vector3.new(here.X, bamen.ashimoto + TAKASA, here.Z)
	local hankei = bamen.hankei
	local akarui = dogu.iroOf(def.Iro)
	-- 弧の開きは Kazu 度。判定の扇の開きより広げない
	local hit = bamen.kata.Hits[1]
	local kakudo = if hit then hit.Shape.Angle else nil
	local hiraki = math.rad(math.min(def.Kazu, if kakudo then kakudo else def.Kazu))
	-- 前後の軸で半回りさせた向き（弧が体の左から右へ走る。左の拳が通る向き）
	local base = CFrame.lookAt(chushin, chushin + muki) * CFrame.Angles(0, 0, math.pi)
	local r = hankei * KO_HANKEI
	local obi = KataKazari.koObi(dogu, base, r, 0, hiraki, KO_HABA0, KO_HABA1, KataKazari.E.OMOI, akarui, KO_HIKARI)
	-- 弧の終わり（拳を振り抜いた所）
	local owari = (base * CFrame.Angles(0, hiraki / 2, 0) * CFrame.new(0, 0, -r)).Position
	local todoita = false
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local _, kosa = KataEnshutsu.hirogariOf(def, t)
			local miseru = math.clamp(t / def.Nobi * 1.2, 0, 1)
			KataKazari.obiWoMiseru(obi, miseru, dogu.toumeiOf(KO_TOUMEI, kosa or 0))
			if miseru >= 1 and not todoita then
				todoita = true
				KataKazari.senko(dogu, owari, akarui, KO_SENKO, KO_SENKO_BYO, 0, KataKazari.E.SHOGEKI_HOSO)
			end
		end,
		kesu = function()
			obi.dai:Destroy()
		end,
	})
end

-- 叩き割り: 叩いた所の閃光と、そこから前へ走る地割れ（絵の帯）、跳ね上がる土のつぶて。前は Neon の折れ線と白い輪
local function jiware(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local def = bamen.def
	local muki, migi = mukiOf(bamen.root)
	local here = bamen.root.Position
	local ashi = Vector3.new(here.X, bamen.ashimoto, here.Z)
	local hankei = bamen.hankei
	local haba = habaOf(bamen)
	local akarui = dogu.iroOf(def.Iro)
	local tsuchi = dogu.iroOf(def.Iro2)
	local random = Random.new()
	local jimenOf = ArashiDogu.jimenOf(bamen.ashimoto)
	-- 叩いた所（体の少し前）
	local uchi = jimenE(jimenOf, ashi + muki * math.min(1.8, hankei * 0.2))
	local hon = math.max(math.floor(def.Kazu), 1)
	local ware: { Ware } = {}
	local tane: { Tane } = {}
	for index = 1, hon do
		-- 先は箱の幅の中へ開く（真ん中の 1 本がいちばん長く太い）
		local yoko = (index - (hon + 1) / 2) * haba * 0.27
		local naka = math.abs(yoko) < 0.01
		local saki = jimenE(jimenOf, ashi + muki * (hankei * (if naka then 0.97 else 0.84)) + migi * yoko)
		local bai = if naka then 1 else WARE_WAKI
		ware[index] = {
			a = uchi,
			b = saki,
			haba0 = WARE_HABA0 * bai,
			haba1 = WARE_HABA1 * bai,
			image = if index % 2 == 1 then KataKazari.E.HIBI else KataKazari.E.HIBI2,
			obi = nil,
		}
		for _, wari in { 0.3, 0.6, 0.88 } do
			table.insert(tane, {
				moto = uchi:Lerp(saki, wari) + Vector3.new(0, JIMEN_UKI, 0),
				hayasa = Vector3.new(0, random:NextNumber(13, 20), 0) + migi * random:NextNumber(-1.2, 1.2),
				okisa = random:NextNumber(0.5, 0.9),
				okure = wari * def.Nobi,
				dashita = false,
			})
		end
	end
	wareWoHashiraseru(dogu, ware, tane, akarui, tsuchi, def.Nobi, WARE_NOKORU, def.Nokori, KataEnshutsu.nagasaOf(def))
	-- 叩いた所の閃光（カメラから見て拳の奥へ出す）
	KataKazari.senko(
		dogu,
		uchi + Vector3.new(0, 0.5, 0),
		akarui,
		UCHI_SENKO,
		UCHI_SENKO_BYO,
		UCHI_SENKO_OKU,
		KataKazari.E.SHOGEKI
	)
	dogu.chirasu(uchi + Vector3.new(0, 0.8, 0), dogu.KEMURI, tsuchi, 12, 2.2, 7)
	dogu.shime(def, here, hankei)
end

-- 体の中の、名前 name の骨か部品（拳の位置を読む）
local function teWoSagasu(model: Model, name: string): Instance?
	local found = model:FindFirstChild(name, true)
	return if found and (found:IsA("Bone") or found:IsA("BasePart")) then found else nil
end

local function ichiOf(te: Instance?): Vector3?
	if te and te:IsA("Bone") then
		return te.TransformedWorldCFrame.Position
	elseif te and te:IsA("BasePart") then
		return te.Position
	end
	return nil
end

-- 拳の光（細かい閃光の絵の札。カメラから見て拳の奥へ出すので、拳と顔を隠さない。前は拳の所の Neon の白い玉）
type TeHikari = { dai: Part, gui: BillboardGui, label: ImageLabel }

local function teHikariWoTsukuru(dogu: Dogu, color: Color3): TeHikari
	local dai = dogu.buhin(Vector3.new(0.2, 0.2, 0.2), color, 1)
	local gui = Instance.new("BillboardGui")
	gui.Adornee = dai
	gui.LightInfluence = 0
	gui.Brightness = 1.6
	gui.ResetOnSpawn = false
	gui.Size = UDim2.fromScale(TE_HIKARI0, TE_HIKARI0)
	-- StudsOffset はカメラの向きの座標（Z の正がカメラの側）
	gui.StudsOffset = Vector3.new(0, 0, -TE_HIKARI_OKU)
	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Image = KataKazari.E.SHOGEKI_HOSO
	label.ImageColor3 = color
	label.ImageTransparency = 1
	label.Parent = gui
	gui.Parent = dai
	return { dai = dai, gui = gui, label = label }
end

-- 地響きの溜め: 足元へ寄って浮く土のつぶて（石）と、両の拳の光（予備動作の間だけ）
local function jihibikiTame(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local hankei = bamen.hankei
	local yobi = bamen.timeline.Startup
	local akarui = dogu.iroOf(def.Iro)
	local tsuchi = dogu.iroOf(def.Iro2)
	local random = Random.new()
	local tsubu: { { part: Part, kakudo: number, soto: number, okisa: number, okure: number } } = {}
	for index = 1, 10 do
		local okisa = random:NextNumber(0.45, 0.85)
		local part = dogu.buhin(Vector3.new(okisa, okisa, okisa), tsuchi, 1)
		-- 光る部品でなく、暗い色の石にする（前は橙に光る立方体で、仮の部品に見えた）
		part.Material = Enum.Material.Slate
		part.Color = tsuchi:Lerp(ISHI_IRO, ISHI_MAZE)
		tsubu[index] = {
			part = part,
			kakudo = index / 10 * math.pi * 2 + random:NextNumber(-0.2, 0.2),
			soto = hankei * random:NextNumber(0.45, 0.7),
			okisa = okisa,
			okure = random:NextNumber(0, 0.25),
		}
	end
	local te = { teWoSagasu(bamen.model, "RightHand"), teWoSagasu(bamen.model, "LeftHand") }
	local hikari: { TeHikari } = {}
	for index = 1, 2 do
		hikari[index] = teHikariWoTsukuru(dogu, akarui)
	end
	local maeOkisa, maeToumei = -1, -1
	bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		local here = root.Position
		local a = math.clamp(t / yobi, 0, 1)
		local deru = t < yobi
		for _, item in tsubu do
			-- 外の地面から、回りながら足元へ寄って浮き上がる
			local b = math.clamp((a - item.okure) / (1 - item.okure), 0, 1)
			local r = item.soto + (2 - item.soto) * (b * b)
			local kakudo = item.kakudo + b * 2.4
			item.part.CFrame = CFrame.new(
				here.X + math.cos(kakudo) * r,
				ashimoto + 0.3 + 2.6 * b * b + math.sin(t * 9 + item.kakudo) * 0.15,
				here.Z + math.sin(kakudo) * r
			) * CFrame.Angles(t * 3, t * 2 + item.kakudo, 0)
			item.part.Transparency = if deru and b > 0 then dogu.toumeiOf(0.05, b * 4) else 1
		end
		local _, migi = mukiOf(root)
		-- 拳の光は、溜めるほど大きくなる。大きさと濃さは、変わった時だけ書く
		local okisa = TE_HIKARI0 + (TE_HIKARI1 - TE_HIKARI0) * a * a
		local okisaKawatta = math.abs(okisa - maeOkisa) > 0.03
		if okisaKawatta then
			maeOkisa = okisa
		end
		local toumei = if deru then dogu.toumeiOf(TE_HIKARI_TOUMEI, a * 3) else 1
		local toumeiKawatta = math.abs(toumei - maeToumei) > 0.01 or (toumei >= 1 and maeToumei < 1)
		if toumeiKawatta then
			maeToumei = toumei
		end
		for index, item in hikari do
			-- 拳の骨が読めない体では、頭の上の左右
			item.dai.Position = ichiOf(te[index])
				or Vector3.new(here.X, ashimoto + 5.6, here.Z) + migi * (if index == 1 then 1.6 else -1.6)
			if okisaKawatta then
				item.gui.Size = UDim2.fromScale(okisa, okisa)
			end
			if toumeiKawatta then
				item.label.ImageTransparency = toumei
			end
			if deru then
				item.label.Rotation = (t * TE_HIKARI_MAWARI + index * 40) % 360
			end
		end
	end
	table.insert(bamen.jotai.kesu, function()
		for _, item in tsubu do
			item.part:Destroy()
		end
		for _, item in hikari do
			item.dai:Destroy()
		end
	end)
end

-- 地響き: 足元の閃光と、足元から放射に走る地割れ（絵の帯）、割れ目の上で跳ねる土のつぶて。前は Neon の折れ線と白い玉。
-- 波の輪そのものは判定の見た目（Funshutsu）が描くので、ここでは輪を描かない
local function jihibiki(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local def = bamen.def
	-- 割れ目の先とつぶては、判定の衝撃の輪（波）と同じ速さで外へ走る。波が外周へ着く秒はサーバーと同じ、型の速さを掛ける前の Active
	-- （bamen.namiByo。型の表では Enshutsu の Nobi と同じ。#451 で型が速い個体でも波は速くしない）
	local nami = math.max(bamen.namiByo, 0.01)
	local here = bamen.root.Position
	local ashi = Vector3.new(here.X, bamen.ashimoto, here.Z)
	local hankei = bamen.hankei
	local akarui = dogu.iroOf(def.Iro)
	local tsuchi = dogu.iroOf(def.Iro2)
	local random = Random.new()
	local jimenOf = ArashiDogu.jimenOf(bamen.ashimoto)
	local muki, _ = mukiOf(bamen.root)
	local moto = math.atan2(muki.X, muki.Z)
	local hon = math.max(math.floor(def.Kazu), 1)
	local ware: { Ware } = {}
	local tane: { Tane } = {}
	for index = 1, hon do
		local kakudo = moto + (index - 0.5) / hon * math.pi * 2
		local soto = Vector3.new(math.sin(kakudo), 0, math.cos(kakudo))
		-- 長い割れ目と短い割れ目を交互に（どれも判定の半径の中）
		local todoku = hankei * (if index % 2 == 1 then 0.96 else 0.78)
		local a = jimenE(jimenOf, ashi + soto * 1.2)
		local b = jimenE(jimenOf, ashi + soto * todoku)
		ware[index] = {
			a = a,
			b = b,
			haba0 = WARE_HABA0,
			haba1 = WARE_HABA1,
			image = if index % 2 == 1 then KataKazari.E.HIBI else KataKazari.E.HIBI2,
			obi = nil,
		}
		local wari = random:NextNumber(0.45, 0.9)
		table.insert(tane, {
			moto = a:Lerp(b, wari) + Vector3.new(0, JIMEN_UKI, 0),
			hayasa = Vector3.new(0, random:NextNumber(14, 22), 0) + soto * random:NextNumber(0, 2),
			okisa = random:NextNumber(0.6, 1),
			okure = wari * nami,
			dashita = false,
		})
	end
	wareWoHashiraseru(dogu, ware, tane, akarui, tsuchi, nami, WARE_NOKORU, def.Nokori, KataEnshutsu.nagasaOf(def))
	-- 足元の閃光（カメラから見て体の奥へ出す。前は足元の白い玉で、脚を隠した）
	KataKazari.senko(
		dogu,
		ashi + Vector3.new(0, 0.8, 0),
		akarui,
		JIHIBIKI_SENKO,
		UCHI_SENKO_BYO,
		JIHIBIKI_SENKO_OKU,
		KataKazari.E.SHOGEKI
	)
	dogu.chirasu(ashi + Vector3.new(0, JIMEN_UKI + 1, 0), dogu.KEMURI, tsuchi, 16, 2.6, 9)
	dogu.shime(def, here, hankei)
end

-- 分身の並ぶ横のずれ（体の右が正）。帯の幅の中に収める
local function yokoListOf(bamen: Bamen, yohaku: number): { number }
	local bunshin = bamen.kata.Bunshin
	local hashi = math.max(habaOf(bamen) / 2 - yohaku, 0)
	local list: { number } = {}
	for _, yoko in if bunshin then Bunshin.yokoOf(bunshin) else { 3, -3 } do
		table.insert(list, math.clamp(yoko, -hashi, hashi))
	end
	return list
end

type Kage = { yoko: number, dou: Part, atama: Part, me: Part, wa: { Part }, moto: Part, kemuri: ParticleEmitter }

-- 影分身の溜め: 体の両脇（分身の出る所）に立ち上がる人影と、足元の輪と、影の煙（予備動作の間だけ。判定の始まりからは
-- 体の写し（BunshinController）が出る）
local function kageWoTateru(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local yobi = bamen.timeline.Startup
	local akarui = dogu.iroOf(def.Iro)
	local kurai = dogu.iroOf(def.Iro2)
	local kage: { Kage } = {}
	for index, yoko in yokoListOf(bamen, 1.4) do
		local atama = dogu.buhin(Vector3.new(1.5, 1.5, 1.5), kurai, 1)
		atama.Shape = Enum.PartType.Ball
		local moto = dogu.buhin(Vector3.new(1.6, 0.4, 1.6), kurai, 1)
		local kemuri = Instance.new("ParticleEmitter")
		kemuri.Texture = dogu.KEMURI
		kemuri.Color = ColorSequence.new(kurai, Color3.new(0, 0, 0))
		kemuri.LightEmission = 0.2
		kemuri.LightInfluence = 0
		kemuri.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 2.4) })
		kemuri.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, 0.4),
			NumberSequenceKeypoint.new(1, 1),
		})
		kemuri.Lifetime = NumberRange.new(0.5, 0.8)
		kemuri.Speed = NumberRange.new(5, 8)
		kemuri.Rotation = NumberRange.new(0, 360)
		kemuri.RotSpeed = NumberRange.new(-80, 80)
		kemuri.EmissionDirection = Enum.NormalId.Top
		kemuri.SpreadAngle = Vector2.new(8, 8)
		kemuri.Rate = 16
		kemuri.Enabled = false
		kemuri.Parent = moto
		kage[index] = {
			yoko = yoko,
			dou = dogu.buhin(Vector3.new(1.7, 0.2, 1.1), kurai, 1),
			atama = atama,
			me = dogu.buhin(Vector3.new(0.9, 0.16, 0.12), akarui, 1),
			wa = dogu.waWoTsukuru(8, akarui),
			moto = moto,
			kemuri = kemuri,
		}
	end
	bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		local muki, migi = mukiOf(root)
		local here = root.Position
		-- 予備動作の 7 割までに地面から立ち上がり、判定の始まりで消える
		local a = math.clamp(t / (yobi * 0.7), 0, 1)
		local nobi = 1 - (1 - a) ^ 2
		local deru = t < yobi
		local kosa = if deru then math.clamp(t / 0.2, 0, 1) else 0
		for index, item in kage do
			local ashi = Vector3.new(here.X, ashimoto, here.Z) + migi * item.yoko
			local takasa = math.max(KAGE_TAKASA * nobi, 0.2)
			-- 揺らぐ影（幅が細かく震える）
			local yure = math.sin(t * 22 + index * 1.7) * 0.08
			local naka = ashi + Vector3.new(0, takasa / 2, 0)
			item.dou.Size = Vector3.new(1.7 + yure, takasa, 1.1)
			item.dou.CFrame = CFrame.lookAt(naka, naka + muki)
			item.dou.Transparency = dogu.toumeiOf(0.4, kosa)
			local kubi = ashi + Vector3.new(0, takasa + 0.55, 0)
			item.atama.Position = kubi
			item.atama.Transparency = dogu.toumeiOf(0.35, kosa * nobi)
			-- 立ち上がりきる頃に、目が光る
			item.me.CFrame = CFrame.lookAt(kubi + muki * 0.74, kubi + muki * 2)
			item.me.Transparency = dogu.toumeiOf(0, kosa * nobi ^ 4)
			dogu.waWoOku(
				item.wa,
				CFrame.new(ashi + Vector3.new(0, JIMEN_UKI, 0))
					* CFrame.Angles(0, t * (if index % 2 == 1 then 3 else -3), 0),
				1.3,
				0,
				math.pi * 2,
				0.22,
				0.1,
				dogu.toumeiOf(0.1, kosa),
				false,
				1
			)
			item.moto.Position = ashi + Vector3.new(0, 0.3, 0)
			item.kemuri.Enabled = deru and t > 0.1
		end
	end
	table.insert(bamen.jotai.kesu, function()
		for _, item in kage do
			item.dou:Destroy()
			item.atama:Destroy()
			item.me:Destroy()
			dogu.kesuAll(item.wa)
			item.kemuri.Enabled = false
			-- 出ていた煙が消えてから片付ける
			local moto = item.moto
			task.delay(1, function()
				moto:Destroy()
			end)
		end
	end)
end

type Suji = { yoko: number, shin: Part, kage: Part, hidari: Part, migi: Part }

-- 影分身・百烈突進: 当たりごとに、本体と左右の残像の筋と楔が帯の上を前へ走る。締めは帯の先で 1 つに重なる衝撃
local function tosshin(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
	local def = bamen.def
	local muki, migi = mukiOf(bamen.root)
	local here = bamen.root.Position
	local jimen = Vector3.new(here.X, bamen.ashimoto, here.Z)
	local hankei = bamen.hankei
	local saigo = ban >= kazu
	local akarui = dogu.iroOf(def.Iro)
	local kurai = dogu.iroOf(def.Iro2)
	-- 筋の高さは回ごとに少し替える（重なって 1 本に見えない）
	local takasa = TAKASA + (if ban % 2 == 0 then 0.7 else 0)
	local yokoList = yokoListOf(bamen, KUSABI * math.sin(KUSABI_HIRAKI) + 0.2)
	table.insert(yokoList, 1, 0)
	local suji: { Suji } = {}
	for index, yoko in yokoList do
		suji[index] = {
			yoko = yoko,
			shin = dogu.buhin(Vector3.new(0.32, 0.32, 1), akarui, 1),
			kage = dogu.buhin(Vector3.new(1.2, 0.18, 1), kurai, 1),
			hidari = dogu.buhin(Vector3.new(0.34, 0.34, KUSABI), akarui, 1),
			migi = dogu.buhin(Vector3.new(0.34, 0.34, KUSABI), akarui, 1),
		}
	end
	local hajime = 1.5
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local hirogari, kosa = KataEnshutsu.hirogariOf(def, t)
			if not hirogari or not kosa then
				return
			end
			local saki = math.max(hankei * hirogari * 0.97, hajime + 0.5)
			-- 締めは、左右の筋の先が真ん中へ寄って 1 つに重なる
			local yoru = if saigo then math.clamp((hirogari - 0.3) / 0.7, 0, 1) else 0
			for _, item in suji do
				local a = jimen + muki * hajime + migi * item.yoko + Vector3.new(0, takasa, 0)
				local b = jimen + muki * saki + migi * (item.yoko * (1 - yoru)) + Vector3.new(0, takasa, 0)
				local naka = (a + b) / 2
				local nagasa = (b - a).Magnitude
				local futosa = if saigo then 0.5 else 0.32
				item.shin.Size = Vector3.new(futosa, futosa, nagasa)
				item.shin.CFrame = CFrame.lookAt(naka, b)
				item.shin.Transparency = dogu.toumeiOf(0.05, kosa)
				-- 残像（暗い幅広の帯）は芯の少し下
				item.kage.Size = Vector3.new(1.2, 0.18, nagasa)
				item.kage.CFrame = CFrame.lookAt(naka - Vector3.new(0, 0.5, 0), b - Vector3.new(0, 0.5, 0))
				item.kage.Transparency = dogu.toumeiOf(0.45, kosa)
				-- 先の楔（前を指す山形）
				local sakiMuki = CFrame.lookAt(b, b + (b - a))
				item.hidari.CFrame = sakiMuki * CFrame.Angles(0, KUSABI_HIRAKI, 0) * CFrame.new(0, 0, KUSABI / 2)
				item.migi.CFrame = sakiMuki * CFrame.Angles(0, -KUSABI_HIRAKI, 0) * CFrame.new(0, 0, KUSABI / 2)
				item.hidari.Transparency = dogu.toumeiOf(0, kosa)
				item.migi.Transparency = dogu.toumeiOf(0, kosa)
			end
		end,
		kesu = function()
			for _, item in suji do
				item.shin:Destroy()
				item.kage:Destroy()
				item.hidari:Destroy()
				item.migi:Destroy()
			end
		end,
	})
	if not saigo then
		return
	end
	-- 締め: 帯の先（帯の中に収まる所）に、広がる輪と立ち上がる衝撃の柱と土のつぶて
	local waHankei = math.max(habaOf(bamen) / 2 - 0.5, 0.5)
	local chushin = jimen + muki * math.max(hankei - waHankei - 0.4, 0)
	local random = Random.new()
	local wa = dogu.waWoTsukuru(16, akarui)
	local hashira = dogu.buhin(Vector3.new(1, 1, 1), akarui, 1)
	local tsubute: { Tsubute } = {}
	for index = 1, 10 do
		local kakudo = index / 10 * math.pi * 2
		local soto = Vector3.new(math.cos(kakudo), 0, math.sin(kakudo))
		local hayasa = Vector3.new(0, random:NextNumber(16, 24), 0) + soto * random:NextNumber(0, 2)
		table.insert(
			tsubute,
			tsubuteWoTsukuru(
				dogu,
				TSUCHI,
				chushin + soto * (waHankei * 0.4) + Vector3.new(0, JIMEN_UKI, 0),
				hayasa,
				random:NextNumber(0.6, 1.1),
				def.Nobi * 0.8,
				random
			)
		)
	end
	local okure = def.Nobi * 0.8
	local nagasa = okure + 0.7
	dogu.tasu({
		hajime = os.clock(),
		nagasa = nagasa,
		koshin = function(t: number)
			tsubuteWoOku(dogu, tsubute, t, nagasa)
			-- 筋が先へ届いてから弾ける
			local keika = t - okure
			if keika < 0 then
				return
			end
			local a = math.clamp(keika / 0.16, 0, 1)
			local kosa = 1 - math.clamp((keika - 0.16) / 0.4, 0, 1)
			local hirogari = 1 - (1 - a) ^ 2
			dogu.waWoOku(
				wa,
				CFrame.new(chushin + Vector3.new(0, JIMEN_UKI, 0)),
				waHankei * (0.3 + 0.7 * hirogari),
				0,
				math.pi * 2,
				0.55,
				0.14,
				dogu.toumeiOf(0.05, kosa),
				false,
				1
			)
			local nobi = math.max(7 * hirogari, 0.2)
			local futosa = 1.6 * (0.3 + 0.7 * kosa)
			hashira.Size = Vector3.new(futosa, nobi, futosa)
			hashira.Position = chushin + Vector3.new(0, nobi / 2, 0)
			hashira.Transparency = dogu.toumeiOf(0.25, kosa)
		end,
		kesu = function()
			tsubuteWoKesu(tsubute)
			dogu.kesuAll(wa)
			hashira:Destroy()
		end,
	})
	dogu.chirasu(chushin + Vector3.new(0, 1.2, 0), dogu.KEMURI, TSUCHI, 16, 2.6, 8)
	dogu.chirasu(chushin + Vector3.new(0, TAKASA, 0), dogu.KIRAMEKI, akarui, 20, 0.9, 10)
	dogu.shime(def, here, hankei)
end

local Konga: { [string]: KataEgakuDogu.Egakite } = {
	KongaKenatsu = { atari = kenatsu },
	KongaKenko = { atari = kenko },
	KongaJiware = { atari = jiware },
	KongaJihibiki = { hajime = jihibikiTame, atari = jihibiki },
	KongaKagebunshin = { hajime = kageWoTateru, atari = tosshin },
}

return Konga
