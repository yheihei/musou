--!strict
-- シンラ（甲賀2 の橋を爆破する将。#662）の型の見た目の描き手。種類（型の Enshutsu の Kind）→ 描き手の表を返す（形と道具は
-- KataEgakuDogu.luau）。攻撃は全部、肩に浮いている鬼兜がするので、主役の絵は鬼兜そのもの。動きの表は ShinraEnshutsu.luau、動かすのは
-- Otomo.tanomu（呼ぶのをやめると、体の横へ戻る）。描くだけで、判定・ダメージ・予兆の印・本人の骨の動きには触らない。
--
-- - 頭突き・角の薙ぎ: 当たりの瞬間に、鬼兜の通った道へ太い筆を 1 本。本人の手には光も筆も付けない
-- - 落とし: 角が刺さった所から、筆の輪が判定の縁まで広がり、墨の切れ端が跳ねる
-- - 置き火薬: 火薬（黒い円柱・赤い蓋・導火線）を部品で組み、鬼兜の顎の下に吊るして運ぶ。当たりで 閃光 → 火の球 → 縁の炎 → 煙
-- - 乱舞: 鬼兜が火を噴き、体当たりのたびに炎が 1 枚上がる。締めは大きい鬼兜の後ろで、置き火薬と同じ爆発の大きい版
--
-- 煙は火の球のある技だけ。火の球と煙は鬼兜の奥に置き、主役を埋めない。札（BillboardGui）は初めて出してから約 0.4 秒写らないので、
-- 予備動作の間に見えない濃さで出しておく。型を途中でやめたら（のけぞり・撃破）、鬼兜は起き直りながら肩へ戻り、火薬は爆ぜずに消える

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ShinraEnshutsu = require(ReplicatedStorage.Shared.ShinraEnshutsu)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)
local Otomo = require(script.Parent.Parent.Otomo)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen
type Obi = KataKazari.Obi
type Fuda = ArashiDogu.Fuda
type Sugata = ShinraEnshutsu.Sugata

local MESH = "OniKabuto"
local UE = Vector3.new(0, 1, 0)
local SHIRO = Color3.new(1, 1, 1)

-- 型の始まりに、今いる所（浮いて揺れている・前の段の終わり）から表の道へ移る秒
local NORIUTSURU = 0.12
-- 地面の高さに合わせ始める、本人からの水平の離れ（始め・全部合わせる所）。肩の近くは本人の足もとから測る
local JIMEN_AWASE = { 2, 4 }
-- 途中でやめた時に、起き直りながら肩へ戻る秒
local YAMERU = 0.25
-- 溜めきった鬼兜の震え（スタッド・1 秒の回数）
local FURUE = 0.05
local FURUE_HAYASA = 90

-- 足もとを原点に、体の向き（水平）を前にした座標
local function kijunOf(root: BasePart, ashimoto: number): CFrame
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	local muki = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
	local ashi = Vector3.new(root.Position.X, ashimoto, root.Position.Z)
	return CFrame.lookAt(ashi, ashi + muki)
end

-- 表の姿 s の、足もとの座標 base での置き方（位置は別に渡す）
local function kakudoOf(s: Sugata): CFrame
	return CFrame.Angles(0, -math.rad(s.senkai), 0)
		* CFrame.Angles(-math.rad(s.zenkei), 0, 0)
		* CFrame.Angles(0, 0, -math.rad(s.migidaoshi))
end

-- 体ごとの、今の型の番（新しい型が始まったら、前の型の戻りをやめる）
local ima: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local kazoe = 0

type Kabuto = {
	-- 今の表の秒と、足もとの座標（留めていれば留めた所）
	byo: number,
	base: CFrame,
	ichi: Vector3,
	jimen: (x: number, z: number, moto: number?) -> number,
}

-- 鬼兜を、型の間ずっと表のとおりに動かす。maikoma は動かした後に毎フレーム呼ぶ（byo は表の秒）
local function ugokasu(dogu: Dogu, bamen: Bamen, maikoma: ((kabuto: Kabuto) -> ())?): Kabuto
	local model, kind, timeline, kata = bamen.model, bamen.def.Kind, bamen.timeline, bamen.kata
	kazoe += 1
	local ban = kazoe
	ima[model] = ban
	local hyo = { yobi = kata.YobiDosa, active = kata.Active, recovery = kata.Recovery }
	local imaByo = { yobi = timeline.Startup, active = timeline.Active, recovery = timeline.Recovery }
	local jimen = ArashiDogu.jimenOf(bamen.ashimoto)
	local base = kijunOf(bamen.root, bamen.ashimoto)
	local kabuto: Kabuto = { byo = 0, base = base, ichi = base.Position, jimen = jimen }
	local tometa: CFrame? = nil
	local zure: Vector3? = nil
	local saigo: { cframe: CFrame, takasa: number, katachi: Vector3 }? = nil
	bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		local byo = ShinraEnshutsu.hyoNoByo(hyo, imaByo, t)
		local s = ShinraEnshutsu.sugataOf(kind, byo)
		if not s then
			return
		end
		local karada = kijunOf(root, ashimoto)
		local tomeru = ShinraEnshutsu.tomeruOf(kind, byo)
		if tomeru > 0 then
			tometa = tometa or karada
		end
		local koko = if tometa then karada:Lerp(tometa :: CFrame, tomeru) else karada
		local ichi = koko * Vector3.new(s.migi, s.ue, -s.mae)
		-- 肩の近くは本人の足もとから、離れたらその場所の地面から高さを測る
		local hanare = math.sqrt(s.mae * s.mae + s.migi * s.migi)
		local awase = math.clamp((hanare - JIMEN_AWASE[1]) / (JIMEN_AWASE[2] - JIMEN_AWASE[1]), 0, 1)
		if awase > 0 then
			ichi += UE * (jimen(ichi.X, ichi.Z) - koko.Position.Y) * awase
		end
		-- 始めは、今いる所からのずれを消しながら表の道に乗る
		if not zure then
			local moto = Otomo.ichiOf(model, MESH)
			zure = if moto and (moto - ichi).Magnitude < 8 then moto - ichi else Vector3.zero
		end
		if byo < NORIUTSURU then
			local u = byo / NORIUTSURU
			ichi += (zure :: Vector3) * (1 - u * u * (3 - 2 * u))
		end
		local furueru = ShinraEnshutsu.furueOf(kind, byo)
		if furueru > 0 then
			ichi += koko.RightVector * math.sin(t * FURUE_HAYASA) * FURUE * furueru
		end
		local cframe = CFrame.new(ichi) * koko.Rotation * kakudoOf(s)
		local katachi = Vector3.new(s.yoko, s.tate, s.oku)
		Otomo.tanomu(model, MESH, cframe, s.takasa, katachi)
		saigo = { cframe = cframe, takasa = s.takasa, katachi = katachi }
		kabuto.byo, kabuto.base, kabuto.ichi = byo, koko, ichi
		if maikoma then
			maikoma(kabuto)
		end
	end
	table.insert(bamen.jotai.kesu, function()
		local owari = saigo
		if not owari or kabuto.byo > ShinraEnshutsu.owariOf(kind) - 0.06 then
			return
		end
		-- 途中でやめた: 起き直って肩へ戻る（場所は Otomo が寄せるので、傾き・大きさ・潰れだけを合わせる）
		local futsu = Otomo.nagasaOf(model, MESH)
		local tatsu = CFrame.lookAlong(Vector3.zero, kabuto.base.LookVector)
		dogu.tasu({
			hajime = os.clock(),
			nagasa = YAMERU,
			koshin = function(t: number)
				local root = model:FindFirstChild("HumanoidRootPart")
				if ima[model] ~= ban or not root or not root:IsA("BasePart") then
					return
				end
				local u = 1 - (1 - math.clamp(t / YAMERU, 0, 1)) ^ 2
				local kata2 = ShinraEnshutsu.sugataOf(ShinraEnshutsu.ZUTSUKI, 0) :: Sugata
				local karada = kijunOf(root, kabuto.base.Position.Y)
				local moto = karada * Vector3.new(kata2.migi, kata2.ue, -kata2.mae)
				Otomo.tanomu(
					model,
					MESH,
					CFrame.new(owari.cframe.Position:Lerp(moto, u)) * owari.cframe.Rotation:Lerp(tatsu, u),
					owari.takasa + (futsu - owari.takasa) * u,
					owari.katachi:Lerp(Vector3.one, u)
				)
			end,
			kesu = function() end,
		})
	end)
	return kabuto
end

-- ----- 筆 -----

-- 太い筆の、下に敷く濃い同じ形の幅の倍率・透明度と、上の筆の透明度
local KAGE_HABA = 1.25
local KAGE_TOUMEI = 0.25
local FUDE_TOUMEI = 0.05

-- 一筆を走らせて消す。list は下敷きと上の筆
local function hashiraseru(dogu: Dogu, def: KataEgakuDogu.Def, list: { { obi: Obi, toumei: number } })
	dogu.tasu({
		hajime = os.clock(),
		nagasa = def.Nobi + def.Nokori,
		koshin = function(t: number)
			local saki = math.clamp(t / def.Nobi, 0, 1)
			local ato = math.clamp((t - def.Nobi) / def.Nokori, 0, 1)
			for _, item in list do
				KataKazari.hitoWoMiseru(item.obi, 0, 1, saki, ato, { item.toumei })
			end
		end,
		kesu = function()
			for _, item in list do
				item.obi.dai:Destroy()
			end
		end,
	})
end

-- 2 枚重ねの筆（濃い下敷きと、上の色）を作る。tsukuru は幅の倍率と色から帯を 1 本作る
local function kasaneru(
	dogu: Dogu,
	def: KataEgakuDogu.Def,
	tsukuru: (bai: number, iro: Color3) -> Obi
): { { obi: Obi, toumei: number } }
	local shita = tsukuru(KAGE_HABA, dogu.iroOf(def.Iro2))
	shita.beam.ZOffset = -0.1
	return {
		{ obi = shita, toumei = KAGE_TOUMEI },
		{ obi = tsukuru(1, dogu.iroOf(def.Iro)), toumei = FUDE_TOUMEI },
	}
end

-- 地面に寝かせた筆の輪（円相）を 1 枚、中心 naka から半径 kara〜made へ byo 秒で広げ、nokori 秒で薄れさせる
local ENSO_UKI = 0.35
local function enso(dogu: Dogu, naka: Vector3, kara: number, made: number, iro: Color3, byo: number, nokori: number)
	local obi = KataKazari.jimenObi(dogu, Vector3.zero, -Vector3.zAxis, 1, 1, 0, KataKazari.E.ENSO, iro, 0)
	-- 帯の幅は Attachment の Y 軸へ広がるので、横へ倒すと地面に寝る
	local moto, saki = obi.beam.Attachment0 :: Attachment, obi.beam.Attachment1 :: Attachment
	local neru = CFrame.Angles(0, 0, math.pi / 2)
	obi.dai.CFrame = CFrame.new(naka + UE * ENSO_UKI) * CFrame.Angles(0, (os.clock() * 7) % (2 * math.pi), 0)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = byo + nokori,
		koshin = function(t: number)
			local u = 1 - (1 - math.clamp(t / byo, 0, 1)) ^ 2
			local hankei = kara + (made - kara) * u
			moto.CFrame = CFrame.new(0, 0, hankei) * neru
			saki.CFrame = CFrame.new(0, 0, -hankei) * neru
			obi.beam.Width0 = hankei * 2
			obi.beam.Width1 = hankei * 2
			obi.beam.Transparency = NumberSequence.new(math.clamp((t - byo) / nokori, 0, 1) ^ 1.4)
		end,
		kesu = function()
			obi.dai:Destroy()
		end,
	})
end

-- 墨の切れ端を、地面から上へ跳ねさせる
local CHIGIRE_OKISA = 0.8
local function chigire(dogu: Dogu, naka: Vector3, iro: Color3, kazu: number, hayasa: number)
	local dai = dogu.buhin(Vector3.one * 0.2, iro, 1)
	dai.Position = naka + UE * 0.4
	local emitter = ArashiDogu.tsubu(dai, {
		Texture = KataKazari.E.CHIGIRE,
		Color = ColorSequence.new(iro),
		Size = NumberSequence.new(CHIGIRE_OKISA, CHIGIRE_OKISA * 0.4),
		Transparency = NumberSequence.new(0, 0.6),
		Lifetime = NumberRange.new(0.35, 0.6),
		Speed = NumberRange.new(hayasa * 0.6, hayasa),
		SpreadAngle = Vector2.new(55, 55),
		EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, -70, 0),
		Rotation = NumberRange.new(-180, 180),
		RotSpeed = NumberRange.new(-300, 300),
	}, { image = KataKazari.E.CHIGIRE, koma = 2, layout = Enum.ParticleFlipbookLayout.Grid2x2 })
	emitter:Emit(kazu)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = 0.7,
		koshin = function() end,
		kesu = function()
			dai:Destroy()
		end,
	})
end

-- ----- 火 -----

-- 爆発 1 つの札と明かり。予備動作の間に作り、見えない濃さで出しておく
type Baku = { dai: Part, tama: Fuda, honoo: { Fuda }, kemuri: { Fuda }, light: PointLight, tsukatta: boolean }
-- 爆発の値: 火の球の幅、縁の炎の数・幅・縁までの割合、煙の数・幅
type BakuDef = { tama: number, honoo: number, honooHaba: number, kemuri: number, kemuriHaba: number }
local ATATAME = 0.98
local ATATAME_OKISA = 2
-- 秒: 閃光、火の球が広がる・消える、縁の炎が出始める・消える、煙が出始める・消える
local SENKO_BYO = 0.09
local TAMA_BYO = { 0.09, 0.34 }
local HONOO_BYO = { 0.03, 0.42 }
local KEMURI_BYO = { 0.12, 0.6 }
local KEMURI_IRO = Color3.fromRGB(122, 104, 104)
-- 噴き上がる炎（KATON）の中心の高さ（札の大きさとの比）。絵の下の端は切れているので、地面の下へ沈めて隠す
local HONOO_TAKASA = 0.24
local AKARI_IRO = Color3.fromRGB(255, 150, 80)

local function atatameru(fuda: Fuda)
	fuda.mieru = true
	fuda.toumei = ATATAME
	fuda.okisa = ATATAME_OKISA
	fuda.label.ImageTransparency = ATATAME
	fuda.gui.Size = UDim2.fromScale(ATATAME_OKISA, ATATAME_OKISA)
	fuda.gui.Enabled = true
end

local function bakuWoTsukuru(dogu: Dogu, naka: Vector3, atai: BakuDef): Baku
	local dai = dogu.buhin(Vector3.one * 0.2, AKARI_IRO, 1)
	dai.Position = naka + UE
	local honoo: { Fuda }, kemuri: { Fuda } = {}, {}
	for index = 1, atai.kemuri do
		kemuri[index] = ArashiDogu.fuda(dai, ArashiDogu.BAKUEN, index, KEMURI_IRO)
		atatameru(kemuri[index])
	end
	for index = 1, atai.honoo do
		honoo[index] = ArashiDogu.fuda(dai, ArashiDogu.KATON, index, SHIRO)
		atatameru(honoo[index])
	end
	local tama = ArashiDogu.fuda(dai, ArashiDogu.BAKUHATSU, 1, SHIRO)
	atatameru(tama)
	local light = Instance.new("PointLight")
	light.Color = AKARI_IRO
	light.Range = 18
	light.Brightness = 0
	light.Shadows = false
	light.Parent = dai
	return { dai = dai, tama = tama, honoo = honoo, kemuri = kemuri, light = light, tsukatta = false }
end

-- 使わずに型が終わった爆発を片付ける
local function bakuWoKesu(baku: Baku)
	if not baku.tsukatta then
		baku.tsukatta = true
		baku.dai:Destroy()
	end
end

local function toumeiOf(t: number, hajime: number, owari: number): number
	if t < hajime then
		return 1
	end
	return math.clamp((t - hajime) / (owari - hajime), 0, 1) ^ 1.8
end

-- 爆発させる。naka は地面の中心、hankei は判定の半径（縁の炎はこの内に収める）
local function bakuhatsu(dogu: Dogu, baku: Baku, naka: Vector3, hankei: number, atai: BakuDef, enso1: { Color3 })
	baku.tsukatta = true
	local camera = workspace.CurrentCamera
	local kara = if camera then naka - camera.CFrame.Position else Vector3.new(0, 0, -1)
	-- 火の球と煙はカメラから見て鬼兜の奥へ
	local oku = Vector3.new(kara.X, 0, kara.Z)
	oku = if oku.Magnitude > 0.01 then oku.Unit else Vector3.new(0, 0, -1)
	baku.dai.Position = naka + UE * 2
	KataKazari.senko(dogu, naka + UE * 2, SHIRO, atai.tama * 1.3, SENKO_BYO, 0, KataKazari.E.SHOGEKI)
	enso(dogu, naka, hankei * 0.25, hankei * 0.96, enso1[1], 0.12, 0.35)
	local kaku: { number } = {}
	for index = 1, atai.honoo do
		kaku[index] = (index - 0.5 + 0.25 * math.sin(index * 7)) / atai.honoo * math.pi * 2
	end
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KEMURI_BYO[2],
		koshin = function(t: number)
			local tamaU = 1 - (1 - math.clamp(t / TAMA_BYO[1], 0, 1)) ^ 2
			ArashiDogu.fudaWoOku(
				dogu,
				baku.tama,
				naka + UE * atai.tama * 0.36 + oku * 1.2,
				atai.tama * (0.4 + 0.6 * tamaU + 0.1 * t / TAMA_BYO[2]),
				toumeiOf(t, TAMA_BYO[1], TAMA_BYO[2]),
				0
			)
			local honooU = 1 - (1 - math.clamp((t - HONOO_BYO[1]) / 0.16, 0, 1)) ^ 2
			for index, fuda in baku.honoo do
				local kyori = (hankei - atai.honooHaba * 0.4) * (0.35 + 0.65 * honooU)
				local okisa = atai.honooHaba * (0.5 + 0.5 * honooU)
				ArashiDogu.fudaWoOku(
					dogu,
					fuda,
					naka
						+ Vector3.new(
							math.cos(kaku[index]) * kyori,
							okisa * HONOO_TAKASA,
							math.sin(kaku[index]) * kyori
						),
					okisa,
					toumeiOf(t, HONOO_BYO[1], HONOO_BYO[2]),
					0
				)
			end
			local kemuriU = math.clamp((t - KEMURI_BYO[1]) / (KEMURI_BYO[2] - KEMURI_BYO[1]), 0, 1)
			for index, fuda in baku.kemuri do
				local yoko = (index - (#baku.kemuri + 1) / 2) * atai.kemuriHaba * 0.7
				ArashiDogu.fudaWoOku(
					dogu,
					fuda,
					naka + oku * 1.6 + oku:Cross(UE) * yoko + UE * (atai.kemuriHaba * 0.45 + atai.tama * 0.35 * kemuriU),
					atai.kemuriHaba * (0.7 + 0.5 * kemuriU),
					if t < KEMURI_BYO[1] then 1 else 0.25 + 0.75 * kemuriU ^ 1.5,
					index * 80 + 20 * kemuriU
				)
			end
			baku.light.Brightness = 3 * (1 - math.clamp(t / 0.35, 0, 1))
		end,
		kesu = function()
			baku.dai:Destroy()
		end,
	})
end

-- 当たりの番 ban の円の中心（足もとの座標 base から、判定の Yaw と Mae だけ離れた所。高さは地面）
local function nakaOf(
	bamen: Bamen,
	base: CFrame,
	jimen: (x: number, z: number) -> number,
	ban: number
): (Vector3, number)
	local hit = bamen.kata.Hits[ban]
	local ten = base * CFrame.Angles(0, -math.rad(hit.Yaw or 0), 0) * Vector3.new(0, 0, -(hit.Mae or 0))
	return Vector3.new(ten.X, jimen(ten.X, ten.Z), ten.Z), hit.Shape.Radius or bamen.hankei
end

-- ----- 型 -----

local egakite: { [string]: KataEgakuDogu.Egakite } = {}
-- 型を出している体の鬼兜（当たりの絵の置き場所に、留めた足もとの座標を使う）
local kabutoOf: { [Model]: Kabuto } = setmetatable({}, { __mode = "k" }) :: any

-- 予備動作の間に作っておいた、体ごとの爆発と、乱舞の体当たりの炎
local bakuNo: { [Model]: Baku } = setmetatable({}, { __mode = "k" }) :: any
local honooNo: { [Model]: { Fuda } } = setmetatable({}, { __mode = "k" }) :: any

local function kihonOf(bamen: Bamen): (CFrame, (x: number, z: number) -> number)
	local kabuto = kabutoOf[bamen.model]
	if kabuto then
		return kabuto.base, kabuto.jimen
	end
	return kijunOf(bamen.root, bamen.ashimoto), ArashiDogu.jimenOf(bamen.ashimoto)
end

-- 頭突き: 通った道に太い筆を 1 本（始め・終わりの前、高さ、幅）、鼻先に放射の閃光
local ZUTSUKI_FUDE = { kara = 1.6, made = 8.4, takasa = 3.1, haba = 2.4 }
local ZUTSUKI_SENKO = { mae = 8.8, okisa = 5 }
egakite[ShinraEnshutsu.ZUTSUKI] = {
	hajime = function(dogu: Dogu, bamen: Bamen)
		kabutoOf[bamen.model] = ugokasu(dogu, bamen)
	end,
	atari = function(dogu: Dogu, bamen: Bamen)
		local base = kihonOf(bamen)
		local a = base * Vector3.new(0.7, ZUTSUKI_FUDE.takasa + 0.3, -ZUTSUKI_FUDE.kara)
		local b = base * Vector3.new(0, ZUTSUKI_FUDE.takasa, -ZUTSUKI_FUDE.made)
		hashiraseru(
			dogu,
			bamen.def,
			kasaneru(dogu, bamen.def, function(bai: number, iro: Color3)
				local haba = ZUTSUKI_FUDE.haba * bai
				return KataKazari.obi(dogu, a, b, haba, haba, KataKazari.E.HITO_OMOI, iro, 0)
			end)
		)
		KataKazari.senko(
			dogu,
			base * Vector3.new(0, ZUTSUKI_FUDE.takasa, -ZUTSUKI_SENKO.mae),
			dogu.iroOf(bamen.def.Iro),
			ZUTSUKI_SENKO.okisa,
			0.1,
			0,
			KataKazari.E.SHOGEKI_HOSO
		)
	end,
}

-- 角の薙ぎ: 右から左へ、角の通った弧に太い筆を 1 本（半径、右の端と左の端の角度、高さ、幅、面の傾き）
local NAGI_FUDE = { hankei = 6, migi = 72, hidari = 64, takasa = 3.1, haba = 3.4, katamuki = 7 }
egakite[ShinraEnshutsu.NAGI] = {
	hajime = function(dogu: Dogu, bamen: Bamen)
		kabutoOf[bamen.model] = ugokasu(dogu, bamen)
	end,
	atari = function(dogu: Dogu, bamen: Bamen)
		local base = kihonOf(bamen)
			* CFrame.new(0, NAGI_FUDE.takasa, 0)
			* CFrame.Angles(0, 0, math.rad(NAGI_FUDE.katamuki))
		-- 弧の角度は左が正。始めの端（右）から走る
		local naka = math.rad((NAGI_FUDE.hidari - NAGI_FUDE.migi) / 2)
		local hiraki = math.rad(NAGI_FUDE.hidari + NAGI_FUDE.migi)
		hashiraseru(
			dogu,
			bamen.def,
			kasaneru(dogu, bamen.def, function(bai: number, iro: Color3)
				local haba = NAGI_FUDE.haba * bai
				local obi = KataKazari.koObi(
					dogu,
					base,
					NAGI_FUDE.hankei,
					naka,
					hiraki,
					haba,
					haba,
					KataKazari.E.HITO_OMOI,
					iro,
					0
				)
				obi.beam.FaceCamera = true
				obi.beam.Segments = 30
				return obi
			end)
		)
	end,
}

-- 落とし: 筆の輪と墨の切れ端
egakite[ShinraEnshutsu.OTOSHI] = {
	hajime = function(dogu: Dogu, bamen: Bamen)
		kabutoOf[bamen.model] = ugokasu(dogu, bamen)
	end,
	atari = function(dogu: Dogu, bamen: Bamen, ban: number)
		local def = bamen.def
		local base, jimen = kihonOf(bamen)
		local naka, hankei = nakaOf(bamen, base, jimen, ban)
		enso(dogu, naka, hankei * 0.3, hankei * 0.96, dogu.iroOf(def.Iro2), def.Nobi, def.Nokori)
		chigire(dogu, naka, dogu.iroOf(def.Iro2), def.Kazu, 24)
		dogu.shime(def, naka, hankei)
	end,
}

-- 置き火薬: 火薬の大きさ（直径・厚み）、鬼兜の顎の下に吊るす離れ、導火線の長さ
local KAYAKU = { haba = 1.7, atsusa = 1, sage = 1.35, sen = 0.9 }
local KAYAKU_KURO = Color3.fromRGB(34, 26, 30)
local KAYAKU_AKA = Color3.fromRGB(214, 36, 26)
local KAYAKU_SEN = Color3.fromRGB(230, 196, 120)
local KAYAKU_BAKU: BakuDef = { tama = 8.5, honoo = 4, honooHaba = 4.8, kemuri = 2, kemuriHaba = 4.5 }
egakite[ShinraEnshutsu.KAYAKU] = {
	hajime = function(dogu: Dogu, bamen: Bamen)
		-- 円柱は X 軸の向きに立つので、立てて置く
		local tateru = CFrame.Angles(0, 0, math.pi / 2)
		local function buhin(size: Vector3, iro: Color3): Part
			local part = dogu.buhin(size, iro, 1)
			part.Shape = Enum.PartType.Cylinder
			part.Material = Enum.Material.SmoothPlastic
			return part
		end
		local tai = buhin(Vector3.new(KAYAKU.atsusa, KAYAKU.haba, KAYAKU.haba), KAYAKU_KURO)
		local futa = buhin(Vector3.new(0.16, KAYAKU.haba * 0.62, KAYAKU.haba * 0.62), KAYAKU_AKA)
		local sen = buhin(Vector3.new(KAYAKU.sen, 0.16, 0.16), KAYAKU_SEN)
		local hi = ArashiDogu.tsubu(sen, {
			Texture = dogu.KIRAMEKI,
			Color = ColorSequence.new(Color3.fromRGB(255, 236, 170), Color3.fromRGB(255, 110, 40)),
			Size = NumberSequence.new(0.7, 0),
			Lifetime = NumberRange.new(0.12, 0.28),
			Speed = NumberRange.new(3, 8),
			SpreadAngle = Vector2.new(180, 180),
			LightEmission = 1,
			Rate = 60,
		})
		local parts = { tai, futa, sen }
		local base = kijunOf(bamen.root, bamen.ashimoto)
		local jimen = ArashiDogu.jimenOf(bamen.ashimoto)
		local naka = nakaOf(bamen, base, jimen, 1)
		local baku = bakuWoTsukuru(dogu, naka, KAYAKU_BAKU)
		local nokoru = true
		local function kesu()
			if nokoru then
				nokoru = false
				dogu.kesuAll(parts)
			end
		end
		table.insert(bamen.jotai.kesu, function()
			kesu()
			bakuWoKesu(baku)
		end)
		local oita: CFrame? = nil
		kabutoOf[bamen.model] = ugokasu(dogu, bamen, function(kabuto: Kabuto)
			local byo = kabuto.byo
			if not nokoru or byo < ShinraEnshutsu.KAYAKU_TORU then
				return
			end
			if byo >= bamen.kata.YobiDosa then
				kesu()
				return
			end
			for _, part in parts do
				part.Transparency = 0
			end
			-- 置くまでは鬼兜の顎の下、置いたら予兆の円の真ん中
			local ichi = if byo < ShinraEnshutsu.KAYAKU_OKU
				then CFrame.new(kabuto.ichi - UE * KAYAKU.sage) * kabuto.base.Rotation
				else CFrame.new(naka + UE * KAYAKU.atsusa / 2) * kabuto.base.Rotation
			if byo >= ShinraEnshutsu.KAYAKU_OKU then
				oita = oita or ichi
				ichi = oita :: CFrame
			end
			-- 火が点いたら、導火線が縮んでいく
			local moeru = math.clamp(
				(byo - ShinraEnshutsu.KAYAKU_TENKA) / (bamen.kata.YobiDosa - ShinraEnshutsu.KAYAKU_TENKA),
				0,
				1
			)
			local nagasa = KAYAKU.sen * (1 - 0.8 * moeru)
			tai.CFrame = ichi * tateru
			futa.CFrame = ichi * CFrame.new(0, KAYAKU.atsusa / 2 + 0.06, 0) * tateru
			sen.Size = Vector3.new(nagasa, 0.16, 0.16)
			sen.CFrame = ichi * CFrame.new(0, KAYAKU.atsusa / 2 + nagasa / 2, 0) * tateru
			hi.Enabled = moeru > 0
		end)
		bakuNo[bamen.model] = baku
	end,
	atari = function(dogu: Dogu, bamen: Bamen, ban: number)
		local def = bamen.def
		local base, jimen = kihonOf(bamen)
		local naka, hankei = nakaOf(bamen, base, jimen, ban)
		local baku = bakuNo[bamen.model]
		if baku and not baku.tsukatta then
			bakuhatsu(dogu, baku, naka, hankei, KAYAKU_BAKU, { dogu.iroOf(def.Iro) })
		end
		dogu.shime(def, naka, hankei)
	end,
}

-- 乱舞: 体当たりの炎（幅・秒）、鬼兜が噴く火の粒、締めの爆発
local RANBU_HONOO = { haba = 6.5, byo = 0.3 }
local RANBU_FUKU_RATE = 34
local RANBU_BAKU: BakuDef = { tama = 14, honoo = 6, honooHaba = 7, kemuri = 3, kemuriHaba = 6.5 }
egakite[ShinraEnshutsu.RANBU] = {
	hajime = function(dogu: Dogu, bamen: Bamen)
		local base = kijunOf(bamen.root, bamen.ashimoto)
		local jimen = ArashiDogu.jimenOf(bamen.ashimoto)
		local kazu = #bamen.kata.Hits
		local dai = dogu.buhin(Vector3.one * 0.2, AKARI_IRO, 1)
		dai.Position = base.Position + UE * 3
		local fudaList: { Fuda } = {}
		for index = 1, kazu - 1 do
			local fuda = ArashiDogu.fuda(dai, ArashiDogu.KATON, index, SHIRO)
			fuda.basho.WorldPosition = nakaOf(bamen, base, jimen, index) + UE
			atatameru(fuda)
			fudaList[index] = fuda
		end
		local fuku = ArashiDogu.tsubu(dai, {
			Color = ColorSequence.new(SHIRO),
			Size = NumberSequence.new(1.6, 0.4),
			Transparency = NumberSequence.new(0.1, 1),
			Lifetime = NumberRange.new(0.18, 0.3),
			Speed = NumberRange.new(2, 6),
			SpreadAngle = Vector2.new(60, 60),
			Rotation = NumberRange.new(-40, 40),
			LightEmission = 0.3,
			Rate = RANBU_FUKU_RATE,
		}, ArashiDogu.HONOO_AKA)
		local baku = bakuWoTsukuru(dogu, nakaOf(bamen, base, jimen, kazu), RANBU_BAKU)
		table.insert(bamen.jotai.kesu, function()
			dai:Destroy()
			bakuWoKesu(baku)
		end)
		kabutoOf[bamen.model] = ugokasu(dogu, bamen, function(kabuto: Kabuto)
			dai.Position = kabuto.ichi
			local hi = ShinraEnshutsu.RANBU_HI
			local moeru = kabuto.byo >= hi[1] and kabuto.byo <= hi[2]
			if fuku.Enabled ~= moeru then
				fuku.Enabled = moeru
			end
		end)
		honooNo[bamen.model] = fudaList
		bakuNo[bamen.model] = baku
	end,
	atari = function(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
		local def = bamen.def
		local base, jimen = kihonOf(bamen)
		local naka, hankei = nakaOf(bamen, base, jimen, ban)
		if ban == kazu then
			local baku = bakuNo[bamen.model]
			if baku and not baku.tsukatta then
				bakuhatsu(dogu, baku, naka, hankei, RANBU_BAKU, { dogu.iroOf(def.Iro) })
			end
			dogu.shime(def, naka, hankei)
			return
		end
		local fuda = (honooNo[bamen.model] or {})[ban]
		if not fuda then
			return
		end
		dogu.tasu({
			hajime = os.clock(),
			nagasa = RANBU_HONOO.byo,
			koshin = function(t: number)
				if not fuda.gui.Parent then
					return
				end
				local u = math.clamp(t / RANBU_HONOO.byo, 0, 1)
				local hiraku = 1 - (1 - math.min(u / 0.35, 1)) ^ 2
				local okisa = RANBU_HONOO.haba * (0.45 + 0.55 * hiraku)
				ArashiDogu.fudaWoOku(
					dogu,
					fuda,
					naka + UE * okisa * HONOO_TAKASA,
					okisa,
					math.clamp((u - 0.35) / 0.65, 0, 1) ^ 1.3,
					0
				)
			end,
			kesu = function()
				if fuda.gui.Parent then
					ArashiDogu.fudaWoKakusu(fuda)
				end
			end,
		})
	end,
}

return egakite
