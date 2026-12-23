--!strict
-- ゴコウ（甲賀1 の百足の忍。両手の小刀。#591）の型の見た目の描き手。種類（型の Enshutsu の Kind）→ 描き手の表を返す（形と道具は
-- KataEgakuDogu.luau。呼ぶのは KataEnshutsuController で、種類で引くだけ）。置き場所と時刻の値は GokoEnshutsu.luau。描くだけで、
-- 判定・ダメージ・予兆の印・骨の動きには触らない。
--
-- - 通常 3 段（GokoKiri・GokoKoma・GokoTobi）: 当たりごとに、小刀の通り道を橙の三日月が走る。飛びかかりは 2 枚が交差し、地面に
--   爪痕の十文字が残る
-- - チャージ（GokoMukade。百足走り）: 溜めの間に地面から刃の脚がのぞき、走り出すと、予兆の箱の真ん中を刃の脚の百足が本人と一緒に
--   走る。当たりごとに低い三日月、締めは左右へ開く 2 枚
-- - 乱舞（GokoRanbu。千本百足）: 溜めの終わりに足もとから脚がのぞき、突き立てた瞬間から、百足が体の左右の地面を走っては消える。
--   5 回目は体の周りを回り、締めは全部の百足が現れて脚が刃の林のように立ち上がる。体のそば（UCHI の内）には描かない
--
-- 百足 1 匹は、部品 1 つに胴の帯（Beam。黒い甲羅の上に縫い目の絵）と、左右の刃の脚（弓なりの Beam）を並べたもの。脚は順に波打つ。
-- 部品の数（dogu.buhin）: 通常は当たりごとに三日月の台、チャージは百足 1 + 三日月、乱舞は百足の数 + 場の台 + 土煙の台

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GokoEnshutsu = require(ReplicatedStorage.Shared.GokoEnshutsu)
local ArashiBuhin = require(script.Parent.Parent.ArashiBuhin)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen
type Obi = KataKazari.Obi

local KAKUSU = NumberSequence.new(1)
local UE = Vector3.new(0, 1, 0)

-- 足もとを原点に、体の向き（水平）を前にした座標
local function kijunOf(root: BasePart, ashimoto: number): CFrame
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	local muki = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
	local ashi = Vector3.new(root.Position.X, ashimoto, root.Position.Z)
	return CFrame.lookAt(ashi, ashi + muki)
end

-- ----- 三日月 -----

-- 1 枚の帯で描ける開きの上限（度。これより大きければ 2 枚につなぐ）と、帯の濃さを決める点の数、頭と尾のぼかし
local HIRAKI_JOGEN = 170
local OBI_TEN = 8
local ATAMA = 0.16
local O = 0.35
-- 内の細い芯（絵なしの光る筋）の、外の帯に対する幅と、弧の外の縁へ寄せる割合
local SHIN_HABA = 0.16
local SHIN_YORI = 0.3
local SOTO_HIKARI = 0.45
local SHIN_HIKARI = 0.3

-- 帯の濃さ。通り道の全体のうち、この帯が受け持つ所は moto〜moto + wariai。頭は saki まで、尾は ato まで来ている。gyaku なら帯の
-- 終わりの端から走る
local function obiNoKosa(
	saki: number,
	ato: number,
	toumei: number,
	moto: number,
	wariai: number,
	gyaku: boolean
): NumberSequence
	if toumei >= 0.99 then
		return KAKUSU
	end
	local keys: { NumberSequenceKeypoint } = {}
	for index = 0, OBI_TEN do
		local v = index / OBI_TEN
		local u = moto + wariai * (if gyaku then 1 - v else v)
		local mieru = math.clamp(math.sin(math.pi * u) * 1.25, 0, 1) ^ 1.4
			* math.clamp((saki * (1 + ATAMA) - u) / ATAMA, 0, 1)
			* math.clamp((u - ato * (1 + O) + O) / O, 0, 1)
		keys[index + 1] = NumberSequenceKeypoint.new(v, 1 - (1 - toumei) * mieru)
	end
	return NumberSequence.new(keys)
end

-- 三日月を 1 枚走らせる。base は足もとの座標
local function kiru(dogu: Dogu, def: KataEgakuDogu.Def, base: CFrame, kiri: GokoEnshutsu.Kiri)
	local men = base
		* CFrame.new(0, kiri.takasa, -kiri.mae)
		* CFrame.Angles(0, 0, math.rad(kiri.katamuki))
		* CFrame.Angles(-math.rad(kiri.utsubuse), 0, 0)
	local hiraki = math.abs(kiri.made - kiri.kara)
	local maisu = if hiraki > HIRAKI_JOGEN then 2 else 1
	-- 帯の角度は左が正なので、右から左へ走る時が帯の始めの端から
	local gyaku = kiri.made > kiri.kara
	local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
	local list: { { obi: Obi, moto: number, shin: boolean } } = {}
	for ban = 1, maisu do
		local moto = (ban - 1) / maisu
		local naka = kiri.kara + (kiri.made - kiri.kara) * (moto + 0.5 / maisu)
		-- 通り道の始めは細く、終わりへ太らせる
		local futoi0, futoi1 = 0.35 + 0.65 * moto, 0.35 + 0.65 * (moto + 1 / maisu)
		if gyaku then
			futoi0, futoi1 = futoi1, futoi0
		end
		for _, shin in { false, true } do
			local haba = kiri.haba * (if shin then SHIN_HABA else 1)
			table.insert(list, {
				obi = KataKazari.koObi(
					dogu,
					men,
					kiri.hankei + (if shin then kiri.haba * SHIN_YORI else 0),
					-math.rad(naka),
					math.rad(hiraki / maisu),
					haba * futoi0,
					haba * futoi1,
					if shin then "" else KataKazari.E.OMOI,
					if shin then iro:Lerp(iro2, 0.25) else iro2,
					if shin then SHIN_HIKARI else SOTO_HIKARI
				),
				moto = moto,
				shin = shin,
			})
		end
	end
	dogu.tasu({
		hajime = os.clock(),
		nagasa = def.Nobi + def.Nokori,
		koshin = function(t: number)
			local saki = math.clamp(t / def.Nobi, 0, 1)
			local ato = math.clamp((t - def.Nobi * 0.7) / (def.Nokori * 1.2), 0, 1)
			local toumei = 1 - math.clamp(1 - (t - def.Nobi) / def.Nokori, 0, 1) * 0.95
			for _, item in list do
				item.obi.beam.Transparency = obiNoKosa(saki, ato, toumei, item.moto, 1 / maisu, gyaku)
			end
		end,
		kesu = function()
			for _, item in list do
				item.obi.dai:Destroy()
			end
		end,
	})
end

-- 当たりの番 ban の三日月を全部走らせる
local function kiruAll(dogu: Dogu, bamen: Bamen, ban: number)
	local hyo = GokoEnshutsu.KIRI_HYO[bamen.def.Kind]
	local list = if hyo then hyo[math.min(ban, #hyo)] else nil
	if not list then
		return
	end
	local base = kijunOf(bamen.root, bamen.ashimoto)
	for _, kiri in list do
		kiru(dogu, bamen.def, base, kiri)
	end
end

-- ----- 百足 -----

-- 脚の色（根元の黒 → 橙 → 刃先の黄白）と太さ・弓なりの高さ
local ASHI_NE = Color3.fromRGB(58, 24, 8)
local ASHI_SAKI = Color3.fromRGB(255, 246, 205)
local ASHI_HABA = 0.62
local ASHI_SAKI_HABA = 0.05
local ASHI_HIKARI = 0.1
-- 脚の根元の高さと、波打つ速さ（ラジアン/秒）・隣の脚との遅れ・前後の振れ（ラジアン）・浮く高さ
local NE_TAKASA = 0.55
local NAMI = 26
local OKURE = 0.95
local FURE = 0.5
local UKU = 0.55
-- 胴の帯の幅・地面からの高さ・絵 1 枚の長さ（スタッド）
local DO_HABA = 1.5
local DO_UKI = 0.35
local DO_NAGASA = 2.6
-- 胴の下に敷く、黒い甲羅の帯の色と幅
local KORA_IRO = Color3.fromRGB(44, 18, 10)
local KORA_HABA = 0.95
-- 牙と触角の長さ
local KIBA = 1.3
local SHOKKAKU = 2.4

type Ashi = {
	u: number,
	gawa: number,
	ban: number,
	ne: Vector3,
	yoko: Vector3,
	mae: Vector3,
	saki: Attachment,
	beam: Beam,
	mieru: boolean,
	toumei: number,
}
type Mukade = {
	dai: Part,
	michi: GokoEnshutsu.Michi,
	doTai: Beam,
	kora: Beam,
	ashi: { Ashi },
	atama: { { moto: Attachment, saki: Attachment, beam: Beam, gawa: number, kiba: boolean } },
	nagasa: number,
	takasaOf: (migi: number, mae: number) -> number,
	doMieru: boolean,
}

-- 道の点（右・前）を、台から見た位置にする
local function daiKara(ten: GokoEnshutsu.Ten, takasa: number): Vector3
	return Vector3.new(ten.migi, takasa, -ten.mae)
end

-- 位置 ichi で、X 軸を向き muki にした座標（Beam の曲がりは X 軸へ伸びる）。tatsu は面の向き（Y 軸）のおおよそ
local function mukiNo(ichi: Vector3, muki: Vector3, tatsu: Vector3): CFrame
	local x = muki.Unit
	local z = x:Cross(tatsu)
	z = if z.Magnitude > 0.01 then z.Unit else x:Cross(Vector3.new(0, 0, 1)).Unit
	return CFrame.fromMatrix(ichi, x, z:Cross(x), z)
end

local function ashiBeam(oya: Part, moto: Attachment, saki: Attachment, haba: number, iro: ColorSequence): Beam
	local beam = Instance.new("Beam")
	beam.Attachment0 = moto
	beam.Attachment1 = saki
	beam.FaceCamera = true
	beam.Segments = 6
	beam.Width0 = haba
	beam.Width1 = ASHI_SAKI_HABA
	beam.Color = iro
	beam.LightEmission = ASHI_HIKARI
	beam.LightInfluence = 0
	beam.Transparency = NumberSequence.new(0)
	beam.Enabled = false
	beam.Parent = oya
	return beam
end

-- 百足を作る（まだ見えない）。michi は台から見た道、ashiKazu は片側の脚の数、ashiNagasa は脚の長さ、takasaOf は台から見た地面の
-- 高さ。脚は shigoto へ積む（まとめて作ると、そのフレームが重い）。返すのは、できた百足を引く関数
local function mukadeWoTsumu(
	dogu: Dogu,
	shigoto: { () -> () },
	michi: GokoEnshutsu.Michi,
	ashiKazu: number,
	ashiNagasa: number,
	iro: Color3,
	takasaOf: (migi: number, mae: number) -> number
): () -> Mukade?
	local made: Mukade? = nil
	local iroAshi = ColorSequence.new({
		ColorSequenceKeypoint.new(0, ASHI_NE),
		ColorSequenceKeypoint.new(0.28, iro),
		ColorSequenceKeypoint.new(0.72, iro:Lerp(ASHI_SAKI, 0.12)),
		ColorSequenceKeypoint.new(0.86, ASHI_SAKI),
		ColorSequenceKeypoint.new(1, ASHI_SAKI),
	})
	table.insert(shigoto, function()
		local dai = dogu.buhin(Vector3.one * 0.2, iro, 1)
		local function takai(ten: GokoEnshutsu.Ten): number
			return takasaOf(ten.migi, ten.mae)
		end
		local a, b, c, d = michi[1], michi[2], michi[3], michi[4]
		local pa, pb = daiKara(a, takai(a) + DO_UKI), daiKara(b, takai(b) + DO_UKI)
		local pc, pd = daiKara(c, takai(c) + DO_UKI), daiKara(d, takai(d) + DO_UKI)
		local moto = Instance.new("Attachment")
		moto.CFrame = mukiNo(pa, pb - pa, UE)
		moto.Parent = dai
		local saki = Instance.new("Attachment")
		saki.CFrame = mukiNo(pd, pd - pc, UE)
		saki.Parent = dai
		local doTai = Instance.new("Beam")
		doTai.Attachment0 = moto
		doTai.Attachment1 = saki
		doTai.CurveSize0 = (pb - pa).Magnitude
		doTai.CurveSize1 = (pd - pc).Magnitude
		doTai.FaceCamera = false
		doTai.Segments = 16
		doTai.Width0 = DO_HABA
		doTai.Width1 = DO_HABA
		doTai.Texture = KataKazari.E.NUIME
		doTai.TextureMode = Enum.TextureMode.Wrap
		doTai.TextureLength = DO_NAGASA
		doTai.TextureSpeed = 0
		doTai.Color = ColorSequence.new(iro)
		doTai.LightEmission = 0
		doTai.LightInfluence = 0
		doTai.Transparency = KAKUSU
		doTai.Parent = dai
		local kora = doTai:Clone()
		kora.Texture = ""
		kora.Width0 = KORA_HABA
		kora.Width1 = KORA_HABA
		kora.Color = ColorSequence.new(KORA_IRO)
		kora.ZOffset = -0.1
		kora.Parent = dai
		made = {
			dai = dai,
			michi = michi,
			doTai = doTai,
			kora = kora,
			ashi = {},
			atama = {},
			nagasa = ashiNagasa,
			takasaOf = takasaOf,
			doMieru = false,
		}
	end)
	for ban = 1, ashiKazu do
		table.insert(shigoto, function()
			local mukade = made
			if not mukade then
				return
			end
			local u = (ban - 0.5) / ashiKazu
			local ten, muki = GokoEnshutsu.tenOf(michi, u)
			local ne = daiKara(ten, takasaOf(ten.migi, ten.mae) + NE_TAKASA)
			local mae = Vector3.new(muki.migi, 0, -muki.mae)
			for _, gawa in { 1, -1 } do
				local yoko = mae:Cross(UE) * gawa
				local moto = Instance.new("Attachment")
				moto.CFrame = mukiNo(ne, yoko + UE * 1.1, mae)
				moto.Parent = mukade.dai
				local saki = Instance.new("Attachment")
				saki.Parent = mukade.dai
				local beam = ashiBeam(mukade.dai, moto, saki, ASHI_HABA, iroAshi)
				beam.CurveSize0 = ashiNagasa * 0.55
				beam.CurveSize1 = ashiNagasa * 0.4
				table.insert(mukade.ashi, {
					u = u,
					gawa = gawa,
					ban = ban,
					ne = ne,
					yoko = yoko,
					mae = mae,
					saki = saki,
					beam = beam,
					mieru = false,
					toumei = 0,
				})
			end
		end)
	end
	-- 頭の牙 2 本と触角 2 本
	table.insert(shigoto, function()
		local mukade = made
		if not mukade then
			return
		end
		for _, kiba in { true, false } do
			for _, gawa in { 1, -1 } do
				local moto = Instance.new("Attachment")
				moto.Parent = mukade.dai
				local saki = Instance.new("Attachment")
				saki.Parent = mukade.dai
				local beam = ashiBeam(mukade.dai, moto, saki, if kiba then 0.55 else 0.2, iroAshi)
				beam.CurveSize0 = if kiba then 0.7 else 1.1
				beam.CurveSize1 = if kiba then 0.5 else 0.7
				table.insert(mukade.atama, { moto = moto, saki = saki, beam = beam, gawa = gawa, kiba = kiba })
			end
		end
	end)
	return function(): Mukade?
		return made
	end
end

-- 百足 1 匹は帯とその端で約 80 個あるので、終わりは 1 フレームに 1 匹ずつ消す（場の一覧 kesuList に入れると 1 フレームに 8 匹
-- 消えて 2.2 ms かかった）
local MUKADE_KATAZUKE_BYO = 1

local function mukadeWoKakusu(mukade: Mukade)
	if mukade.doMieru then
		mukade.doMieru = false
		mukade.doTai.Transparency = KAKUSU
		mukade.kora.Transparency = KAKUSU
	end
	for _, ashi in mukade.ashi do
		if ashi.mieru then
			ashi.mieru = false
			ashi.beam.Enabled = false
		end
	end
	for _, item in mukade.atama do
		item.beam.Enabled = false
	end
end

-- 型の終わり（途中でやめた時も）に、百足をすぐ隠してから少しずつ片付ける
local function mukadeWoKatazukeru(dogu: Dogu, bamen: Bamen, list: { () -> Mukade? })
	local function kesu(ban: number)
		local mukade = list[ban]()
		if mukade then
			mukade.dai:Destroy()
		end
	end
	table.insert(bamen.jotai.kesu, function()
		for _, hiku in list do
			local mukade = hiku()
			if mukade then
				mukadeWoKakusu(mukade)
			end
		end
		local tsugi = 1
		dogu.tasu({
			hajime = os.clock(),
			nagasa = MUKADE_KATAZUKE_BYO,
			koshin = function()
				if tsugi <= #list then
					tsugi += 1
					kesu(tsugi - 1)
				end
			end,
			kesu = function()
				for ban = tsugi, #list do
					kesu(ban)
				end
			end,
		})
	end)
end

-- 百足を描く。o〜atama（道の割合 0〜1）の間が見える。t は波の時刻、tatsu（0〜1）は脚が立ち上がる度合い、toumei は全体の透明度
local function mukadeWoKaku(mukade: Mukade, o: number, atama: number, t: number, tatsu: number, toumei: number)
	if atama <= o + 0.001 or toumei >= 0.99 then
		mukadeWoKakusu(mukade)
		return
	end
	-- 胴: 見える所の外は消す
	mukade.doMieru = true
	local keys = { NumberSequenceKeypoint.new(0, if o <= 0.02 then toumei else 1) }
	if o > 0.02 then
		table.insert(keys, NumberSequenceKeypoint.new(math.max(o - 0.015, 0.001), 1))
		table.insert(keys, NumberSequenceKeypoint.new(math.min(o + 0.03, 0.99), toumei))
	end
	if atama < 0.97 then
		local tsugi = math.max(atama, keys[#keys].Time + 0.001)
		table.insert(keys, NumberSequenceKeypoint.new(tsugi, toumei))
		table.insert(keys, NumberSequenceKeypoint.new(math.min(tsugi + 0.02, 0.999), 1))
		table.insert(keys, NumberSequenceKeypoint.new(1, 1))
	else
		table.insert(keys, NumberSequenceKeypoint.new(1, toumei))
	end
	local doKosa = NumberSequence.new(keys)
	mukade.doTai.Transparency = doKosa
	mukade.kora.Transparency = doKosa
	-- 脚: 順に前後へ振れながら浮く。立ち上がる時は刃先を上へ
	local L = mukade.nagasa
	for _, ashi in mukade.ashi do
		local mieru = ashi.u >= o and ashi.u <= atama
		if mieru ~= ashi.mieru then
			ashi.mieru = mieru
			ashi.beam.Enabled = mieru
		end
		if not mieru then
			continue
		end
		if math.abs(ashi.toumei - toumei) > 0.06 then
			ashi.toumei = toumei
			ashi.beam.Transparency = NumberSequence.new(toumei)
		end
		local nami = t * NAMI - ashi.ban * OKURE + (if ashi.gawa > 0 then 0 else math.pi)
		local fure = math.sin(nami) * FURE * (1 - tatsu)
		local uku = math.max(math.cos(nami), 0) * UKU * (1 - tatsu)
		local yoko = L * math.cos(fure) * (1 - 0.45 * tatsu)
		local ichi = ashi.ne
			+ ashi.yoko * yoko
			+ ashi.mae * (L * math.sin(fure))
			+ UE * (uku - NE_TAKASA + (NE_TAKASA + L * 1.25) * tatsu)
		-- 刃先へ入る向き: 走る間は下へ、立つ時は上へ
		ashi.saki.CFrame = mukiNo(ichi, ashi.yoko * 0.35 + UE * (tatsu * 2 - 1), ashi.mae)
	end
	-- 頭: 牙は前で閉じ、触角は前の上へ
	local miseru = atama < 0.985 and toumei < 0.5
	if miseru then
		local ten, muki = GokoEnshutsu.tenOf(mukade.michi, atama)
		local ne = daiKara(ten, mukade.takasaOf(ten.migi, ten.mae) + NE_TAKASA)
		local mae = Vector3.new(muki.migi, 0, -muki.mae)
		local kami = 0.25 + 0.25 * math.sin(t * NAMI)
		for _, item in mukade.atama do
			local yoko = mae:Cross(UE) * item.gawa
			item.moto.CFrame = mukiNo(ne + yoko * 0.35, yoko + mae * 0.5 + UE * 0.2, UE)
			if item.kiba then
				item.saki.CFrame = mukiNo(ne + mae * KIBA + yoko * kami, mae - yoko, UE)
			else
				item.saki.CFrame = mukiNo(ne + mae * SHOKKAKU + yoko * 1.1 + UE * 0.9, mae + UE * 0.4, UE)
			end
		end
	end
	for _, item in mukade.atama do
		item.beam.Enabled = miseru
	end
end

-- ----- 型 -----

local egakite: { [string]: KataEgakuDogu.Egakite } = {}

local function tsujo(dogu: Dogu, bamen: Bamen, ban: number, _kazu: number)
	kiruAll(dogu, bamen, ban)
end
egakite[GokoEnshutsu.KIRI] = { atari = tsujo }
egakite[GokoEnshutsu.KOMA] = { atari = tsujo }

-- 飛びかかり: 叩き落とした前の地面に、爪痕の十文字
local TSUME_MAE = 3.6
local TSUME_NAGASA = 2.7
local TSUME_HABA = 1.7
egakite[GokoEnshutsu.TOBI] = {
	atari = function(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
		tsujo(dogu, bamen, ban, kazu)
		local def = bamen.def
		local base = kijunOf(bamen.root, bamen.ashimoto)
		local iro2 = dogu.iroOf(def.Iro2)
		local list: { Obi } = {}
		for index, gawa in { 1, -1 } do
			local muki = Vector3.new(gawa, 0, 1).Unit * TSUME_NAGASA
			local naka = Vector3.new(0, 0, -TSUME_MAE)
			list[index] = KataKazari.jimenObi(
				dogu,
				base * (naka + muki),
				base * (naka - muki),
				TSUME_HABA,
				TSUME_HABA * 0.5,
				0.2,
				KataKazari.E.TSUME,
				iro2,
				0.4
			)
		end
		local nagasa = def.Nobi + def.Nokori * 2
		dogu.tasu({
			hajime = os.clock(),
			nagasa = nagasa,
			koshin = function(t: number)
				for _, obi in list do
					KataKazari.obiWoMiseru(obi, math.clamp(t / def.Nobi, 0, 1), math.clamp(t / nagasa, 0, 1) ^ 2)
				end
			end,
			kesu = function()
				for _, obi in list do
					obi.dai:Destroy()
				end
			end,
		})
		dogu.chirasu(base * Vector3.new(0, 0.8, -TSUME_MAE), dogu.KIRAMEKI, dogu.iroOf(def.Iro), 10, 0.9, 9)
		dogu.shime(def, bamen.root.Position, bamen.hankei)
	end,
}

-- 百足走り: 百足の頭は本人の少し前、尾は本人の後ろ。片側の脚の数・脚の長さ（予兆の箱の幅の内）・頭が前へ出る距離（判定の長さに対する
-- 割合）・後ろへ残す胴の長さ、溜めの間にのぞく脚の範囲（スタッド）
local HASHIRI_ASHI = 22
local HASHIRI_ASHI_HABA = 0.4
local HASHIRI_MAE = 0.85
local HASHIRI_ATO = 7
local HASHIRI_NOZOKI = 3
egakite[GokoEnshutsu.MUKADE] = {
	hajime = function(dogu: Dogu, bamen: Bamen)
		local ba = ArashiBuhin.ba(dogu, bamen)
		local hit = bamen.kata.Hits[1]
		local habaHako = if hit and hit.Shape.Width then hit.Shape.Width else 6
		local range = if hit and hit.Shape.Range then hit.Shape.Range else 8
		local utsu = ba.jikoku[1] or ba.yobi
		-- 走り抜ける先まで（踏み込みの合計 + 判定の長さ）の真っすぐな道
		local nagasa = (bamen.kata.Fumikomi or 0) * #ba.jikoku + range
		local michi: GokoEnshutsu.Michi = {}
		for index = 0, 3 do
			michi[index + 1] = { migi = 0, mae = nagasa * index / 3 }
		end
		local tsukutta = mukadeWoTsumu(
			dogu,
			ba.shigoto,
			michi,
			HASHIRI_ASHI,
			habaHako * HASHIRI_ASHI_HABA,
			dogu.iroOf(bamen.def.Iro2),
			function()
				return 0
			end
		)
		mukadeWoKatazukeru(dogu, bamen, { tsukutta })
		local kemuri = ArashiBuhin.funki(ba, 6, {
			{
				kazu = 4,
				atai = {
					Texture = dogu.KEMURI,
					Color = ColorSequence.new(Color3.fromRGB(176, 150, 120)),
					Size = NumberSequence.new(1.4, 4),
					Transparency = NumberSequence.new(0.45, 1),
					Lifetime = NumberRange.new(0.3, 0.6),
					Speed = NumberRange.new(3, 8),
					SpreadAngle = Vector2.new(70, 70),
				},
			},
		})
		local moto: CFrame? = nil
		local tsugiKemuri = 0
		local susunda = 0
		ArashiBuhin.hajimeru(ba, function(t: number, naka: Vector3)
			kemuri.susumeru()
			local mukade = tsukutta()
			if not mukade then
				return
			end
			-- 走り出すまでは本人に付いて向きも変わる。走り出したら地面に残す
			if t < utsu - 0.13 or not moto then
				moto = kijunOf(bamen.root, naka.Y)
				mukade.dai.CFrame = moto
			end
			local kara = moto :: CFrame
			susunda = math.max(susunda, -kara:PointToObjectSpace(naka).Z)
			if t < utsu - 0.13 then
				local deru = math.clamp((t - ba.yobi * 0.4) / (ba.yobi * 0.3), 0, 1)
				mukadeWoKaku(mukade, 0, HASHIRI_NOZOKI / nagasa * deru, t * 0.5, 0, 0.35)
				return
			end
			local mae = range * HASHIRI_MAE * math.clamp((t - utsu + 0.13) / 0.16, 0, 1)
			local atama = math.clamp((susunda + math.max(mae, HASHIRI_NOZOKI)) / nagasa, 0, 1)
			local owari = math.clamp((t - ba.saigo - 0.12) / 0.4, 0, 1)
			local o = math.clamp((susunda - HASHIRI_ATO) / nagasa, 0, 1)
			mukadeWoKaku(mukade, o + (atama - o) * owari, atama, t, 0, owari * 0.6)
			if t >= tsugiKemuri and t < ba.saigo + 0.05 then
				tsugiKemuri = t + 0.05
				kemuri.deru(naka)
			end
		end)
	end,
	atari = function(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
		kiruAll(dogu, bamen, ban)
		if ban == kazu then
			local base = kijunOf(bamen.root, bamen.ashimoto)
			dogu.chirasu(base * Vector3.new(0, 1.4, -3), dogu.KIRAMEKI, dogu.iroOf(bamen.def.Iro), 10, 0.9, 10)
			dogu.shime(bamen.def, bamen.root.Position, bamen.hankei)
		end
	end,
}

-- 千本百足: 片側の脚の数・脚の長さ、締めに出す斬撃の札の数・大きさ・置く範囲、溜めの間に足もとからのぞく胴の割合
local RANBU_ASHI = 11
local RANBU_ASHI_NAGASA = 2.5
local RANBU_FUDA = 12
local RANBU_FUDA_OKISA = { 5, 8 }
local RANBU_NOZOKI = 0.2
-- 溜めの間に、頭の上で刃を擦り合わせて散る火花の秒（予備動作に対する割合）と高さ
local SURU = { 0.63, 0.75 }
local SURU_TAKASA = 7.4
egakite[GokoEnshutsu.RANBU] = {
	hajime = function(dogu: Dogu, bamen: Bamen)
		local ba = ArashiBuhin.ba(dogu, bamen)
		local def = bamen.def
		local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
		local kijun = kijunOf(bamen.root, bamen.ashimoto)
		local list: { { hashiri: GokoEnshutsu.Hashiri, at: number, mukade: () -> Mukade? } } = {}
		for index, hashiri in GokoEnshutsu.HASHIRI do
			list[index] = {
				hashiri = hashiri,
				at = ba.jikoku[math.min(hashiri.ban, #ba.jikoku)] or ba.yobi,
				mukade = mukadeWoTsumu(
					dogu,
					ba.shigoto,
					GokoEnshutsu.michiOf(hashiri, ba.hankei),
					RANBU_ASHI,
					RANBU_ASHI_NAGASA,
					if index % 2 == 0 then iro2 else iro2:Lerp(iro, 0.35),
					function(migi: number, mae: number): number
						local ichi = kijun * Vector3.new(migi, 0, -mae)
						return ba.jimen(ichi.X, ichi.Z) - bamen.ashimoto
					end
				),
			}
		end
		local mukadeList: { () -> Mukade? } = {}
		for index, item in list do
			mukadeList[index] = item.mukade
		end
		mukadeWoKatazukeru(dogu, bamen, mukadeList)
		local fudaList = ArashiBuhin.fudaList(ba, ArashiDogu.ZAN_SEISAI, RANBU_FUDA, function(index: number): number
			return index
		end, function(index: number): Color3
			return if index % 2 == 0 then iro else iro2
		end)
		local fudaTen = ArashiBuhin.ten(ba, RANBU_FUDA, ba.hankei * 0.4, ba.hankei * 0.85, 3)
		local kemuri = ArashiBuhin.funki(ba, 8, {
			{
				kazu = 3,
				atai = {
					Texture = dogu.KEMURI,
					Color = ColorSequence.new(Color3.fromRGB(176, 150, 120)),
					Size = NumberSequence.new(1.4, 4.4),
					Transparency = NumberSequence.new(0.5, 1),
					Lifetime = NumberRange.new(0.3, 0.7),
					Speed = NumberRange.new(3, 9),
					SpreadAngle = Vector2.new(60, 60),
				},
			},
			{
				kazu = 3,
				atai = {
					Texture = dogu.KIRAMEKI,
					Color = ColorSequence.new(iro, iro2),
					Size = NumberSequence.new(0.8, 0),
					Transparency = NumberSequence.new(0, 1),
					Lifetime = NumberRange.new(0.2, 0.45),
					Speed = NumberRange.new(10, 22),
					SpreadAngle = Vector2.new(50, 50),
					LightEmission = 0.7,
				},
			},
		})
		local suru = 1
		local tsugiKemuri = 0
		local oita = false
		local shimeNoTeruAt = ba.saigo + GokoEnshutsu.DERU
		ArashiBuhin.hajimeru(ba, function(t: number, naka: Vector3)
			kemuri.susumeru()
			-- 刃を擦り合わせる火花
			if suru <= #SURU and t >= ba.yobi * SURU[suru] then
				suru += 1
				local ue = naka + Vector3.new(0, SURU_TAKASA, 0)
				dogu.chirasu(ue, dogu.KIRAMEKI, iro, 7, 0.7, 8)
				KataKazari.senko(dogu, ue, iro, 3.4, 0.22, 0, KataKazari.E.SHOGEKI_HOSO)
			end
			-- 突き立てる直前に、台を今の足もとと向きへ合わせる（溜めの間に動いた時）
			if not oita then
				kijun = kijunOf(bamen.root, naka.Y)
				for _, item in list do
					local mukade = item.mukade()
					if mukade then
						mukade.dai.CFrame = kijun
					end
				end
				oita = t >= ba.yobi + GokoEnshutsu.DERU
			end
			local shime = t - shimeNoTeruAt
			local hashitteiru = 0
			for _, item in list do
				local mukade = item.mukade()
				if not mukade then
					continue
				end
				if shime >= 0 then
					-- 締め: 全部の百足が現れ、脚が立ち上がって、薄れて消える
					local tatsu = math.clamp(shime / GokoEnshutsu.TATSU, 0, 1)
					local kieru = (shime - GokoEnshutsu.TATSU - GokoEnshutsu.TATTEIRU) / GokoEnshutsu.KIERU
					mukadeWoKaku(mukade, 0, 1, t, 1 - (1 - tatsu) ^ 2, math.clamp(kieru, 0, 1))
					continue
				end
				local s = t - item.at - GokoEnshutsu.DERU
				if s < 0 then
					-- 1 回目に走る 2 匹は、溜めの終わりに足もとからのぞく
					local deru = math.clamp((t - ba.yobi * 0.55) / (ba.yobi * 0.25), 0, 1)
					if item.hashiri.ban == 1 and deru > 0 then
						mukadeWoKaku(mukade, 0, RANBU_NOZOKI * deru, t * 0.5, 0, 0.3)
					end
					continue
				end
				local atama = math.clamp(s / GokoEnshutsu.HASHIRU, 0, 1)
				local o = math.clamp((s - GokoEnshutsu.O_MACHI) / GokoEnshutsu.O_BYO, 0, 1)
				local hajimeMade = if item.hashiri.ban == 1 then RANBU_NOZOKI else 0
				mukadeWoKaku(mukade, o, math.max(atama, hajimeMade), t, 0, 0)
				if atama < 1 and t >= tsugiKemuri then
					hashitteiru += 1
					local ten = GokoEnshutsu.tenOf(mukade.michi, atama)
					kemuri.deru(kijun * daiKara(ten, mukade.takasaOf(ten.migi, ten.mae)))
				end
			end
			if hashitteiru > 0 then
				tsugiKemuri = t + 0.06
			end
			-- 締めの斬撃の札
			for index, fuda in fudaList do
				local s = (t - ba.saigo - 0.03 * (index % 4)) / 0.34
				if s <= 0 or s >= 1 then
					ArashiDogu.fudaWoKakusu(fuda)
					continue
				end
				local b = ArashiBuhin.baratsuki(index, 2)
				local okisa = (RANBU_FUDA_OKISA[1] + (RANBU_FUDA_OKISA[2] - RANBU_FUDA_OKISA[1]) * b) * (0.7 + 0.4 * s)
				local ten = fudaTen[index]
				ArashiDogu.fudaWoOku(
					dogu,
					fuda,
					naka + ten + Vector3.new(0, 1.8 + 1.6 * b, 0),
					okisa,
					ArashiBuhin.toumeiOf(s, 0.12, 0.6),
					index * 77 % 180 - 90
				)
			end
		end)
	end,
	atari = function(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
		if ban == kazu then
			dogu.shime(bamen.def, bamen.root.Position, bamen.hankei)
		end
	end,
}

return egakite
