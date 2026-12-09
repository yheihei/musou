--!strict
-- コンガ（甲賀・拳・影分身。#297）の型の見た目の描き手。種類（型の Enshutsu の Kind）→ 描き手の表を返す。
-- 形と道具は KataEgakuDogu.luau、呼ぶのは KataEnshutsuController（種類で引くだけ）。描くだけで、判定・ダメージ・予兆には触らない。
--
-- 見分け方は「拳の衝撃」の形と、明るい紫・紫紺（影）・土の茶（地割れ）。於兎の白い兎と紙、宇迦の橙の火、おえんの光る糸、
-- イズナの青白い狐火と重ねない。素材は部品の色と、エンジンの組み込みの粒の絵だけ
-- - KongaKenatsu（剛拳）: 当たりで、拳の先から前へ飛ぶ拳圧の輪（縦に立った輪が Kazu 個、後ろほど大きい）と芯の光
-- - KongaKenko（返し拳）: 当たりで、体の左から右へ走る横の弧（判定の扇の開きまで）と、弧の先を走る拳の光の玉
-- - KongaJiware（叩き割り）: 当たりで、叩いた所から前へ走る地割れの線（Kazu 本）と、跳ね上がる土のつぶて、叩いた所の輪
-- - KongaJihibiki（地響き）: 溜めの間、足元へ寄って浮く土のつぶてと、両の拳の光。当たりで、足元から放射に走る地割れの線
--   （Kazu 本。波と同じ速さで判定の半径まで）と、線の上で跳ねる土のつぶて。輪そのものは判定の見た目（Funshutsu）が描く
-- - KongaKagebunshin（影分身・百烈突進）: 溜めの間、体の両脇（分身の出る所）に立ち上がる人影と足元の輪と影の煙。当たりごとに、
--   本体と左右の 3 本の残像の筋と楔が帯の上を前へ走る。締めは 3 本が帯の先で 1 つに重なり、衝撃の輪と柱と土のつぶて
-- 大きさは判定の形から決める（前へ届く長さは bamen.hankei、帯の幅は判定の Width、扇の開きは判定の Angle）。判定の外へは描かない

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bunshin = require(ReplicatedStorage.Shared.Bunshin)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)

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

-- 縦に立った輪（面が base の前を向く）。部品 parts を、base を中心に半径 hankei で並べる
local function tateWa(parts: { Part }, base: CFrame, hankei: number, futosa: number, toumei: number)
	local kazu = #parts
	local nagasa = math.max(2 * math.pi * hankei / kazu * 1.1, 0.05)
	for index, part in parts do
		part.Size = Vector3.new(nagasa, futosa, futosa)
		part.CFrame = base * CFrame.Angles(0, 0, (index - 1) / kazu * math.pi * 2) * CFrame.new(0, hankei, 0)
		part.Transparency = toumei
	end
end

-- 地割れの線 1 本（折れ線）。moto から muki へ nagasa。yure は横へ折れる幅、tane は折れ方の種
type Hibi = {
	parts: { Part },
	moto: Vector3,
	muki: Vector3,
	migi: Vector3,
	nagasa: number,
	yure: number,
	tane: number,
	futosa: number,
}

local function hibiWoTsukuru(
	dogu: Dogu,
	color: Color3,
	kazu: number,
	moto: Vector3,
	saki: Vector3,
	yure: number,
	tane: number,
	futosa: number
): Hibi
	local sa = saki - moto
	local muki = if sa.Magnitude > 0.01 then sa.Unit else Vector3.new(0, 0, -1)
	local parts: { Part } = {}
	for index = 1, kazu do
		parts[index] = dogu.buhin(Vector3.new(futosa, 0.12, 0.1), color, 1)
	end
	return {
		parts = parts,
		moto = moto,
		muki = muki,
		migi = Vector3.new(-muki.Z, 0, muki.X),
		nagasa = sa.Magnitude,
		yure = yure,
		tane = tane,
		futosa = futosa,
	}
end

-- 折れ線の j 番目の節（0 が根元）
local function fushiOf(hibi: Hibi, j: number): Vector3
	local kazu = #hibi.parts
	-- 根元と先は折らない（先が判定の外へ出ない）
	local yoko = if j == 0 or j == kazu then 0 else hibi.yure * math.sin(hibi.tane + j * 2.4)
	return hibi.moto + hibi.muki * (hibi.nagasa * j / kazu) + hibi.migi * yoko
end

-- 地割れの線を、根元から susumi（0〜1）まで見せる。先へ行くほど細い
local function hibiWoOku(hibi: Hibi, susumi: number, toumei: number)
	local kazu = #hibi.parts
	for index, part in hibi.parts do
		local kara = (index - 1) / kazu
		local a = fushiOf(hibi, index - 1)
		local saki = a:Lerp(fushiOf(hibi, index), math.clamp((susumi - kara) * kazu, 0, 1))
		local nagasa = (saki - a).Magnitude
		if susumi <= kara or nagasa < 0.05 then
			part.Transparency = 1
			continue
		end
		part.Size = Vector3.new(hibi.futosa * (1 - 0.6 * kara), 0.12, nagasa)
		part.CFrame = CFrame.lookAt((a + saki) / 2, saki)
		part.Transparency = toumei
	end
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

-- 剛拳: 拳の先から前へ飛ぶ拳圧の輪と芯の光
local function kenatsu(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local def = bamen.def
	local muki, _ = mukiOf(bamen.root)
	local here = bamen.root.Position
	local moto = Vector3.new(here.X, bamen.ashimoto + TAKASA, here.Z)
	local hankei = bamen.hankei
	-- 輪の半径は、箱の幅と、下忍の頭より上の帯（足もとから 2.8〜5.6）の中に収める
	local okisa = math.min(1.4, habaOf(bamen) / 2 - 0.4)
	local kazu = math.max(math.floor(def.Kazu), 1)
	local akarui = dogu.iroOf(def.Iro)
	local kurai = dogu.iroOf(def.Iro2)
	local wa: { { Part } } = {}
	for index = 1, kazu do
		wa[index] = dogu.waWoTsukuru(8, akarui:Lerp(kurai, (index - 1) / math.max(kazu, 2)))
	end
	local shin = dogu.buhin(Vector3.new(0.4, 0.4, 1), akarui, 1)
	local hajime = 1.5
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local hirogari, kosa = KataEnshutsu.hirogariOf(def, t)
			if not hirogari or not kosa then
				return
			end
			local saki = math.max(hankei * hirogari * 0.96, hajime + 0.2)
			for index, parts in wa do
				-- 先頭の輪が小さく明るく、後ろの輪ほど大きく淡い（衝撃の円すい）
				local wari = (index - 1) / kazu
				local kyori = hajime + (saki - hajime) * (1 - 0.3 * wari)
				local r = okisa * (0.45 + 0.55 * (index / kazu)) * (0.5 + 0.5 * hirogari)
				local chushin = moto + muki * kyori
				tateWa(parts, CFrame.lookAt(chushin, chushin + muki), r, 0.26, dogu.toumeiOf(0.05 + 0.25 * wari, kosa))
			end
			local naka = moto + muki * ((hajime + saki) / 2)
			shin.Size = Vector3.new(0.4, 0.4, saki - hajime)
			shin.CFrame = CFrame.lookAt(naka, naka + muki)
			shin.Transparency = dogu.toumeiOf(0.1, kosa)
		end,
		kesu = function()
			for _, parts in wa do
				dogu.kesuAll(parts)
			end
			shin:Destroy()
		end,
	})
	dogu.chirasu(moto + muki * math.min(hankei * 0.7, hankei - 1), dogu.KIRAMEKI, akarui, 10, 0.7, hankei)
end

-- 返し拳: 体の左から右へ走る横の弧と、弧の先を走る拳の光の玉
local function kenko(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local def = bamen.def
	local muki, _ = mukiOf(bamen.root)
	local here = bamen.root.Position
	local chushin = Vector3.new(here.X, bamen.ashimoto + TAKASA, here.Z)
	local hankei = bamen.hankei
	-- 弧の開きは Kazu 度。判定の扇の開きより広げない
	local hit = bamen.kata.Hits[1]
	local kakudo = if hit then hit.Shape.Angle else nil
	local hiraki = math.rad(math.min(def.Kazu, if kakudo then kakudo else def.Kazu))
	-- 前後の軸で半回りさせた向き（輪の部品が体の左から右へ並ぶ。左の拳が通る向き）
	local base = CFrame.lookAt(chushin, chushin + muki) * CFrame.Angles(0, 0, math.pi)
	local soto = dogu.waWoTsukuru(12, dogu.iroOf(def.Iro2))
	local uchi = dogu.waWoTsukuru(12, dogu.iroOf(def.Iro))
	local tama = dogu.buhin(Vector3.new(1.5, 1.5, 1.5), dogu.iroOf(def.Iro), 1)
	tama.Shape = Enum.PartType.Ball
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local hirogari, kosa = KataEnshutsu.hirogariOf(def, t)
			if not hirogari or not kosa then
				return
			end
			local miseru = math.clamp(t / def.Nobi * 1.2, 0, 1)
			local r = hankei * (0.7 + 0.27 * hirogari)
			dogu.waWoOku(soto, base, r, 0, hiraki, 0.3, 2.2, dogu.toumeiOf(0.35, kosa), true, miseru)
			dogu.waWoOku(uchi, base, r - 0.2, 0, hiraki, 0.36, 0.8, dogu.toumeiOf(0.02, kosa), true, miseru)
			-- 玉は弧の見えている端（拳の今いる所）
			local saki = base * CFrame.Angles(0, hiraki * (miseru - 0.5), 0) * CFrame.new(0, 0, -r)
			tama.Position = saki.Position
			tama.Transparency = dogu.toumeiOf(0.05, kosa * 1.5)
		end,
		kesu = function()
			dogu.kesuAll(soto)
			dogu.kesuAll(uchi)
			tama:Destroy()
		end,
	})
end

-- 叩き割り: 叩いた所から前へ走る地割れの線と、跳ね上がる土のつぶて、叩いた所の輪
local function jiware(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local def = bamen.def
	local muki, migi = mukiOf(bamen.root)
	local here = bamen.root.Position
	local jimen = Vector3.new(here.X, bamen.ashimoto + JIMEN_UKI, here.Z)
	local hankei = bamen.hankei
	local haba = habaOf(bamen)
	local akarui = dogu.iroOf(def.Iro)
	local tsuchi = dogu.iroOf(def.Iro2)
	local random = Random.new()
	-- 叩いた所（体の少し前）
	local uchi = jimen + muki * math.min(1.8, hankei * 0.2)
	local hon = math.max(math.floor(def.Kazu), 1)
	local hibi: { Hibi } = {}
	local tsubute: { Tsubute } = {}
	for index = 1, hon do
		-- 先は箱の幅の中へ開く（真ん中の 1 本がいちばん長く太い）
		local yoko = (index - (hon + 1) / 2) * haba * 0.27
		local naka = math.abs(yoko) < 0.01
		local saki = jimen + muki * (hankei * (if naka then 0.97 else 0.84)) + migi * yoko
		local one = hibiWoTsukuru(dogu, akarui, 6, uchi, saki, 0.45, index * 1.9, if naka then 0.55 else 0.4)
		hibi[index] = one
		for _, wari in { 0.3, 0.6, 0.88 } do
			local moto = uchi + one.muki * (one.nagasa * wari)
			local hayasa = Vector3.new(0, random:NextNumber(13, 20), 0) + one.migi * random:NextNumber(-1.2, 1.2)
			table.insert(
				tsubute,
				tsubuteWoTsukuru(dogu, tsuchi, moto, hayasa, random:NextNumber(0.5, 0.9), wari * def.Nobi, random)
			)
		end
	end
	local wa = dogu.waWoTsukuru(12, akarui)
	local waHankei = math.max(haba / 2 - 0.4, 0.5)
	local nagasa = KataEnshutsu.nagasaOf(def)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = nagasa,
		koshin = function(t: number)
			local a = math.clamp(t / def.Nobi, 0, 1)
			local susumi = 1 - (1 - a) ^ 2
			local kosa = if t <= def.Nobi then 1 else 1 - math.clamp((t - def.Nobi) / def.Nokori, 0, 1)
			for _, one in hibi do
				hibiWoOku(one, susumi, dogu.toumeiOf(0.02, kosa))
			end
			tsubuteWoOku(dogu, tsubute, t, nagasa)
			dogu.waWoOku(
				wa,
				CFrame.new(uchi),
				waHankei * (0.3 + 0.7 * susumi),
				0,
				math.pi * 2,
				0.4,
				0.14,
				dogu.toumeiOf(0.1, kosa * (1 - a * 0.5)),
				false,
				1
			)
		end,
		kesu = function()
			for _, one in hibi do
				dogu.kesuAll(one.parts)
			end
			tsubuteWoKesu(tsubute)
			dogu.kesuAll(wa)
		end,
	})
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

-- 地響きの溜め: 足元へ寄って浮く土のつぶてと、両の拳の光（予備動作の間だけ）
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
		tsubu[index] = {
			part = dogu.buhin(Vector3.new(okisa, okisa, okisa), tsuchi, 1),
			kakudo = index / 10 * math.pi * 2 + random:NextNumber(-0.2, 0.2),
			soto = hankei * random:NextNumber(0.45, 0.7),
			okisa = okisa,
			okure = random:NextNumber(0, 0.25),
		}
	end
	local te = { teWoSagasu(bamen.model, "RightHand"), teWoSagasu(bamen.model, "LeftHand") }
	local hikari: { Part } = {}
	for index = 1, 2 do
		local tama = dogu.buhin(Vector3.new(1, 1, 1), akarui, 1)
		tama.Shape = Enum.PartType.Ball
		hikari[index] = tama
	end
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
		for index, tama in hikari do
			-- 拳の骨が読めない体では、頭の上の左右
			local ichi = ichiOf(te[index])
				or Vector3.new(here.X, ashimoto + 5.6, here.Z) + migi * (if index == 1 then 1.6 else -1.6)
			local okisa = 0.6 + 1.5 * a * a + math.sin(t * 30) * 0.08
			tama.Size = Vector3.new(okisa, okisa, okisa)
			tama.Position = ichi
			tama.Transparency = if deru then dogu.toumeiOf(0.15, a * 3) else 1
		end
	end
	table.insert(bamen.jotai.kesu, function()
		for _, item in tsubu do
			item.part:Destroy()
		end
		dogu.kesuAll(hikari)
	end)
end

-- 地響き: 足元から放射に走る地割れの線と、線の上で跳ねる土のつぶて、足元の閃き
local function jihibiki(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local def = bamen.def
	-- 線の先とつぶては、判定の衝撃の輪（波）と同じ速さで外へ走る。波が外周へ着く秒はサーバーと同じ写しの Active（型の表では
	-- Enshutsu の Nobi と同じ。#426 で型が速い個体は、Nobi を縮めないので、波に合わせて Active から読む）
	local nami = math.max(bamen.timeline.Active, 0.01)
	local here = bamen.root.Position
	local jimen = Vector3.new(here.X, bamen.ashimoto + JIMEN_UKI, here.Z)
	local hankei = bamen.hankei
	local akarui = dogu.iroOf(def.Iro)
	local tsuchi = dogu.iroOf(def.Iro2)
	local random = Random.new()
	local muki, _ = mukiOf(bamen.root)
	local moto = math.atan2(muki.X, muki.Z)
	local hon = math.max(math.floor(def.Kazu), 1)
	local hibi: { Hibi } = {}
	local tsubute: { Tsubute } = {}
	for index = 1, hon do
		local kakudo = moto + (index - 0.5) / hon * math.pi * 2
		local soto = Vector3.new(math.sin(kakudo), 0, math.cos(kakudo))
		-- 長い線と短い線を交互に（どれも判定の半径の中）
		local todoku = hankei * (if index % 2 == 1 then 0.96 else 0.78)
		local one = hibiWoTsukuru(dogu, akarui, 5, jimen + soto * 1.2, jimen + soto * todoku, 0.7, index * 2.3, 0.55)
		hibi[index] = one
		local wari = random:NextNumber(0.45, 0.9)
		local hayasa = Vector3.new(0, random:NextNumber(14, 22), 0) + soto * random:NextNumber(0, 2)
		table.insert(
			tsubute,
			tsubuteWoTsukuru(
				dogu,
				tsuchi,
				one.moto + one.muki * (one.nagasa * wari),
				hayasa,
				random:NextNumber(0.6, 1),
				wari * nami,
				random
			)
		)
	end
	local hirameki = dogu.buhin(Vector3.new(1, 1, 1), akarui, 1)
	hirameki.Shape = Enum.PartType.Ball
	local nagasa = KataEnshutsu.nagasaOf(def)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = nagasa,
		koshin = function(t: number)
			local susumi = math.clamp(t / nami, 0, 1)
			local kosa = if t <= nami then 1 else 1 - math.clamp((t - nami) / def.Nokori, 0, 1)
			for _, one in hibi do
				hibiWoOku(one, susumi, dogu.toumeiOf(0.02, kosa))
			end
			tsubuteWoOku(dogu, tsubute, t, nagasa)
			-- 足元の閃きは、すぐ広がってすぐ消える
			local b = math.clamp(t / 0.18, 0, 1)
			local okisa = 1 + 4.5 * b
			hirameki.Size = Vector3.new(okisa, okisa, okisa)
			hirameki.Position = jimen + Vector3.new(0, 0.6, 0)
			hirameki.Transparency = dogu.toumeiOf(0.3, 1 - b)
		end,
		kesu = function()
			for _, one in hibi do
				dogu.kesuAll(one.parts)
			end
			tsubuteWoKesu(tsubute)
			hirameki:Destroy()
		end,
	})
	dogu.chirasu(jimen + Vector3.new(0, 1, 0), dogu.KEMURI, tsuchi, 16, 2.6, 9)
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
