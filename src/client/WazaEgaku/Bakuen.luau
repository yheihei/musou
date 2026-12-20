--!strict
-- 刃の C4（煙玉の炸裂。判定の見た目 Bakuen。#579）と酉花の毒の C4（同じ見た目の判定で Doku。#581）の見た目。
-- 本人 2026-12-20「チャージ4のエフェクトをちゃんとした派手なものに」。動きは同じで、色と絵を様式（Yoshiki。JIN・DOKU）で分ける。
-- 毒は炎の代わりに毒液の筋と飛沫、火の粉の代わりに毒の泡、爆煙は紫と緑で低く重く広がる。
-- 案は Codex（gpt-6.3-astra medium）と相談して決めた。主になる動きは「地面すれすれを爆煙が四方へ走り、判定の縁で巻き上がる」。
--
-- - 溜め（当たりまで）: 手元に火種が灯り、周りから火の粉が吸い込まれる
-- - 当たりの瞬間: 体の後ろに爆発の芯の火球の札、火球の粒、地面の衝撃の輪（判定の縁まで広がる）、明かり、火花
-- - 中心から 16 方向へ、引き伸ばされた煙の筋と炎の筋が地面すれすれを走る（判定の縁で止まる速さと抵抗）
-- - 爆発の火球の札が中心から判定の縁へ炎の波として走る（低画質で粒が間引かれても、円いっぱいに広がる炎を残す）
-- - 爆煙が縁に着く時刻に、縁で大きな爆煙のかたまりが巻き上がる（粒と、低画質でも残る札）。内側にも少し
-- - 体のそばとカメラの側（手前）は ArashiDogu.herasu で減らし、自分の体と周りの敵を隠さない。芯の札は体の後ろに置く
-- 数・大きさ・秒はこのファイルの頭の定数。判定・威力・秒には触らない

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)
local WazaEgakuDogu = require(script.Parent.Parent.WazaEgakuDogu)

type Bamen = WazaEgakuDogu.Bamen
type Kai = WazaEgakuDogu.Kai
type Fuda = ArashiDogu.Fuda

local narabi = WazaEgakuDogu.narabi
local iroNarabi = WazaEgakuDogu.iroNarabi
local utsu = WazaEgakuDogu.utsu
local UP = Vector3.new(0, 1, 0)

local MITAME = "Bakuen"
-- 煙と炎の筋の向きの数と、1 向きに出す数（煙・炎）
local SUJI_HOKO = 12
local SUJI_KEMURI = 3
local SUJI_HONOO = 1.6
-- 粒を出す Attachment の数（1 フレームに出せる所の数。出しきれない分は次のフレーム）
local IKE = 10
-- 筋の絵は右が進む向き。VelocityParallel で上が進む向きになるので回す（度）
local SUJI_KAITEN = -90
-- 縁で巻き上がる爆煙の点の数と 1 点の数、内側の点の数、札の数
local MOKU_TEN = 18
local MOKU_KAZU = 1
local MOKU_UCHI = 3
local MOKU_FUDA = 8
-- 爆煙が縁に着くまでの秒（中心からの距離の割合に掛ける）と、着き始める秒
local MOKU_OKURE = 0.05
local MOKU_HAYASA = 0.13
-- 札の大きさ（出た時・広がりきった時）と秒
local MOKU_FUDA_OKISA = { 5.5, 9.5 }
local MOKU_FUDA_BYO = 1.1
-- 縁へ走る炎の波の札（数、大きさ、縁に着く秒、消えるまでの秒、走る先の割合）
local NAMI = 10
local NAMI_OKISA = { 3, 6.5 }
local NAMI_HASHIRU = 0.22
local NAMI_KIERU = 0.42
local NAMI_SAKI = 0.85
-- 火花と、縁から昇る火の粉の数
local HIBANA = 34
local HINOKO = 40
-- 芯の火球の札（体の後ろへずらす距離、大きさ、広がる秒、消える秒）
local SHIN_USHIRO = 1.6
local SHIN_OKISA = { 3.5, 9 }
local SHIN_HIROGARU = 0.18
local SHIN_KIERU = 0.42
-- 火球の粒の数
local KAKU = 5
-- 衝撃の輪（幅、広がる秒、消える秒）
local WA_HABA = 2.4
local WA_HIROGARU = 0.17
local WA_KIERU = 0.38
-- 明かり（明るさ、届く距離、消える秒）
local AKARI = 2.2
local AKARI_HANI = 15
local AKARI_BYO = 0.45
-- カメラの側へ向かう筋・爆煙・炎の波を減らす割合（自分の技、ほかのプレイヤーの技）。自分の技はカメラのすぐ前で画面を塞ぐ
local KAMERA_GAWA = { 0, 0.5 }
local KAMERA_GAWA_MOKU = { 0.1, 0.5 }
-- 溜めの火の粉（1 秒の数）と、全体の秒（当たりから）
local TAME_RATE = 60
local OWARI = 1.7

-- 様式（色・絵・大きさの倍率）。honoo は地面を走る炎の筋（毒は毒液の筋）、kaku は芯の火球の粒（毒は飛沫）、hinoko は縁から
-- 昇る火の粉（毒は泡）。okisa は札の大きさの倍率（酉花は半径 11 なので小さめ）、agari は爆煙の昇る加速
type Yoshiki = {
	name: string,
	kemuri: ColorSequence,
	moku: ColorSequence,
	honoo: ColorSequence,
	honooE: any,
	honooKaiten: number,
	honooHikari: number,
	kaku: ColorSequence,
	kakuE: any,
	kakuHikari: number,
	hibana: ColorSequence,
	hibanaHikari: number,
	hinoko: ColorSequence,
	hinokoE: any?,
	hinokoOkisa: number,
	shinE: any,
	shinIro: Color3,
	namiE: any,
	namiIro: Color3,
	mokuFudaIro: Color3,
	waIro: Color3,
	akariIro: Color3,
	okisa: number,
	agari: number,
}

local KEMURI_IRO = iroNarabi({ { 0, { 214, 208, 220 } }, { 1, { 120, 114, 126 } } })
local HIBANA_IRO = iroNarabi({ { 0, { 255, 236, 160 } }, { 1, { 255, 120, 40 } } })

local JIN: Yoshiki = {
	name = "Jin",
	kemuri = KEMURI_IRO,
	moku = KEMURI_IRO,
	honoo = iroNarabi({ { 0, { 255, 255, 245 } }, { 0.5, { 255, 210, 160 } }, { 1, { 200, 110, 80 } } }),
	honooE = ArashiDogu.KATON,
	honooKaiten = 0,
	honooHikari = 0.3,
	kaku = iroNarabi({ { 0, { 255, 255, 255 } }, { 1, { 255, 150, 90 } } }),
	kakuE = ArashiDogu.BAKUHATSU,
	kakuHikari = 0.25,
	hibana = HIBANA_IRO,
	hibanaHikari = 1,
	hinoko = HIBANA_IRO,
	hinokoE = nil,
	hinokoOkisa = 0.14,
	shinE = ArashiDogu.BAKUHATSU,
	shinIro = Color3.new(1, 1, 1),
	namiE = ArashiDogu.BAKUHATSU,
	namiIro = Color3.new(1, 1, 1),
	mokuFudaIro = Color3.fromRGB(196, 190, 204),
	waIro = Color3.fromRGB(255, 236, 210),
	akariIro = Color3.fromRGB(255, 196, 140),
	okisa = 1,
	agari = 2.5,
}

local DOKU_MIDORI = { 175, 245, 80 }
local DOKU: Yoshiki = {
	name = "Doku",
	kemuri = iroNarabi({ { 0, { 175, 120, 205 } }, { 1, { 80, 55, 100 } } }),
	moku = iroNarabi({ { 0, { 150, 215, 95 } }, { 0.3, { 140, 95, 180 } }, { 1, { 75, 50, 95 } } }),
	honoo = iroNarabi({ { 0, { 225, 255, 150 } }, { 0.5, DOKU_MIDORI }, { 1, { 80, 150, 40 } } }),
	honooE = ArashiDogu.DOKU_EKI,
	honooKaiten = -90,
	honooHikari = 0.3,
	kaku = iroNarabi({ { 0, { 215, 255, 130 } }, { 1, { 110, 185, 50 } } }),
	kakuE = ArashiDogu.DOKU_SHIBUKI,
	kakuHikari = 0.3,
	hibana = iroNarabi({ { 0, { 210, 255, 120 } }, { 1, { 120, 200, 50 } } }),
	hibanaHikari = 0.4,
	hinoko = iroNarabi({ { 0, { 165, 240, 70 } }, { 1, { 140, 90, 190 } } }),
	hinokoE = ArashiDogu.DOKU_AWA,
	hinokoOkisa = 0.9,
	shinE = ArashiDogu.DOKU_SHIBUKI,
	shinIro = Color3.fromRGB(180, 245, 95),
	namiE = ArashiDogu.DOKU_SHIBUKI,
	namiIro = Color3.fromRGB(175, 245, 85),
	mokuFudaIro = Color3.fromRGB(150, 115, 185),
	waIro = Color3.fromRGB(190, 250, 120),
	akariIro = Color3.fromRGB(150, 255, 110),
	okisa = 1.05,
	agari = 1,
}

type Kit = {
	dai: Part,
	light: PointLight,
	-- 粒の元の束（suji・honoo・moku・kaku・hibana・hinoko・tame）
	ike: WazaEgakuDogu.Ike,
	shin: Fuda,
	mokuFuda: { Fuda },
	nami: { Fuda },
	wa: KataKazari.Wa,
	-- 今このキットを使っている回（新しい回が使い始めたら、古い回は札を動かさない）
	kai: number,
	yoshiki: Yoshiki,
}

-- 体と様式ごとのキット 2 つ（続けて出した C4 が前の煙を切らないよう、交互に使う）
local kits: { [Model]: { [string]: { list: { Kit }, tsugi: number } } } = {}
local kaisu = 0

local function kitWoTsukuru(y: Yoshiki): Kit
	local dogu = WazaEgakuDogu.dogu
	local dai = WazaEgakuDogu.dai("Bakuen")
	local light = Instance.new("PointLight")
	light.Color = y.akariIro
	light.Range = AKARI_HANI
	light.Brightness = 0
	light.Shadows = false
	light.Parent = dai
	local ike = WazaEgakuDogu.ike(dai, IKE, {
		suji = {
			atai = {
				Color = y.kemuri,
				Size = narabi({ { 0, 2 }, { 0.3, 3.6 }, { 1, 4.6 } }),
				Transparency = narabi({ { 0, 0.2 }, { 0.4, 0.4 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.35, 0.55),
				Speed = NumberRange.new(70, 95),
				Drag = 5.5,
				SpreadAngle = Vector2.new(5, 3),
				EmissionDirection = Enum.NormalId.Front,
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Rotation = NumberRange.new(SUJI_KAITEN),
			},
			e = ArashiDogu.KEMURI_SUJI,
		},
		honoo = {
			atai = {
				Color = y.honoo,
				Size = narabi({ { 0, 1.2 }, { 0.3, 3.2 }, { 1, 0.6 } }),
				Transparency = narabi({ { 0, 0.1 }, { 0.5, 0.25 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.16, 0.28),
				Speed = NumberRange.new(55, 80),
				Drag = 6,
				SpreadAngle = Vector2.new(6, 4),
				EmissionDirection = Enum.NormalId.Front,
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Rotation = NumberRange.new(y.honooKaiten),
				LightEmission = y.honooHikari,
			},
			e = y.honooE,
		},
		moku = {
			atai = {
				Color = y.moku,
				Size = narabi({ { 0, 3.5 * y.okisa }, { 0.2, 6.5 * y.okisa }, { 1, 8 * y.okisa } }),
				Transparency = narabi({ { 0, 0.6 }, { 0.08, 0.25 }, { 0.6, 0.55 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.7, 1.05),
				Speed = NumberRange.new(3, 7),
				Drag = 1.2,
				Acceleration = Vector3.new(0, y.agari, 0),
				SpreadAngle = Vector2.new(30, 30),
				EmissionDirection = Enum.NormalId.Front,
				Rotation = NumberRange.new(-180, 180),
				RotSpeed = NumberRange.new(-35, 35),
			},
			e = ArashiDogu.BAKUEN,
		},
		kaku = {
			atai = {
				Color = y.kaku,
				Size = narabi({ { 0, 2.5 }, { 0.4, 6 }, { 1, 7.5 } }),
				Transparency = narabi({ { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.25, 0.42),
				Speed = NumberRange.new(3, 9),
				SpreadAngle = Vector2.new(180, 180),
				EmissionDirection = Enum.NormalId.Front,
				Rotation = NumberRange.new(-180, 180),
				RotSpeed = NumberRange.new(-60, 60),
				LightEmission = y.kakuHikari,
			},
			e = y.kakuE,
		},
		hibana = {
			atai = {
				Texture = dogu.KIRAMEKI,
				Color = y.hibana,
				Size = narabi({ { 0, 0.28 }, { 1, 0 } }),
				Lifetime = NumberRange.new(0.45, 0.85),
				Speed = NumberRange.new(35, 70),
				Drag = 1.5,
				Acceleration = Vector3.new(0, -55, 0),
				-- 真上から 80 度まで開いて、四方の斜め上へ飛ぶ
				SpreadAngle = Vector2.new(80, 80),
				EmissionDirection = Enum.NormalId.Front,
				-- 星の形でなく、飛ぶ向きへ伸びた筋に見せる（Squash は負で速さの向きへ伸びる）
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Squash = NumberSequence.new(-2.2),
				LightEmission = y.hibanaHikari,
			},
		},
		hinoko = {
			atai = {
				Texture = if y.hinokoE then nil else dogu.KIRAMEKI,
				Color = y.hinoko,
				Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, y.hinokoOkisa, y.hinokoOkisa * 0.4),
					NumberSequenceKeypoint.new(1, 0),
				}),
				Lifetime = NumberRange.new(0.8, 1.4),
				Speed = NumberRange.new(2, 6),
				Acceleration = Vector3.new(0, 6, 0),
				SpreadAngle = Vector2.new(40, 40),
				EmissionDirection = Enum.NormalId.Front,
				LightEmission = y.hibanaHikari,
			},
			e = y.hinokoE,
		},
		tame = {
			atai = {
				Texture = dogu.KIRAMEKI,
				Color = y.hibana,
				Size = narabi({ { 0, 0.55 }, { 1, 0.15 } }),
				Lifetime = NumberRange.new(0.18, 0.22),
				Speed = NumberRange.new(22, 28),
				EmissionDirection = Enum.NormalId.Front,
				LightEmission = 1,
			},
		},
	})
	local mokuFuda: { Fuda } = {}
	for index = 1, MOKU_FUDA do
		mokuFuda[index] = ArashiDogu.fuda(dai, ArashiDogu.BAKUEN, index, y.mokuFudaIro)
	end
	local nami: { Fuda } = {}
	for index = 1, NAMI do
		nami[index] = ArashiDogu.fuda(dai, y.namiE, index, y.namiIro)
	end
	return {
		dai = dai,
		nami = nami,
		light = light,
		ike = ike,
		shin = ArashiDogu.fuda(dai, y.shinE, 1, y.shinIro),
		mokuFuda = mokuFuda,
		wa = KataKazari.wa(dogu, WA_HABA, KataKazari.E.OMOI, y.waIro, 0.6),
		kai = 0,
		yoshiki = y,
	}
end

local function kitOf(character: Model, y: Yoshiki): Kit
	local byYoshiki = kits[character]
	if not byYoshiki then
		byYoshiki = {}
		kits[character] = byYoshiki
	end
	local item = byYoshiki[y.name]
	if not item then
		item = { list = {}, tsugi = 0 }
		byYoshiki[y.name] = item
	end
	item.tsugi = item.tsugi % 2 + 1
	local kit = item.list[item.tsugi]
	if not kit or kit.dai.Parent == nil then
		kit = kitWoTsukuru(y)
		item.list[item.tsugi] = kit
	end
	return kit
end

local function kitWoKakusu(kit: Kit)
	ArashiDogu.fudaWoKakusu(kit.shin)
	for _, fuda in kit.mokuFuda do
		ArashiDogu.fudaWoKakusu(fuda)
	end
	for _, fuda in kit.nami do
		ArashiDogu.fudaWoKakusu(fuda)
	end
	KataKazari.waWoMiseru(kit.wa, 1)
	kit.light.Brightness = 0
end

-- 縁の札の透明度（u は出てからの割合。出てすぐ濃く、後半で薄れる）
local function fudaToumeiOf(u: number): number
	if u < 0.08 then
		return 1 - u / 0.08 * 0.85
	end
	return 0.15 + 0.85 * math.clamp((u - 0.35) / 0.65, 0, 1) ^ 1.3
end

-- 判定の Bakuen の時刻と半径と様式（毒の判定なら DOKU）
local function hitOf(timeline: ActionState.Timeline): (number?, number, Yoshiki)
	for _, scheduled in ActionState.hits(timeline) do
		if scheduled.hit.Mitame == MITAME then
			return scheduled.at, scheduled.hit.Shape.Radius or 11, if scheduled.hit.Doku then DOKU else JIN
		end
	end
	return nil, 11, JIN
end

local function joken(bamen: Bamen): boolean
	if bamen.action ~= "ChargeKogeki" then
		return false
	end
	local at = hitOf(bamen.timeline)
	return at ~= nil
end

local function hajime(bamen: Bamen): Kai
	local dogu = WazaEgakuDogu.dogu
	local at, hankei, y = hitOf(bamen.timeline)
	local t1 = at or 0
	local kit = kitOf(bamen.character, y)
	kaisu += 1
	local kono = kaisu
	kit.kai = kono
	local maeT = 0
	local deta = false
	local tasha = if bamen.character == Players.LocalPlayer.Character then 1 else 2
	local naka = Vector3.zero
	local ushiro = Vector3.zero
	-- 縁と内側で巻き上がる点（中心からの前・右、着く時刻）と札の点
	type Ten = { x: number, z: number, y: number, at: number, kazu: number, deta: boolean }
	local tenList: { Ten } = {}
	local fudaTen: { Ten } = {}
	-- 炎の波の向き（ラジアン）
	local namiKaku: { number } = {}

	local function bakuhatsu(root: BasePart)
		deta = true
		local ashimoto = WazaEgakuDogu.ashimotoOf(bamen.character, root)
		local jimen = ArashiDogu.jimenOf(ashimoto)
		local p = root.Position
		naka = Vector3.new(p.X, jimen(p.X, p.Z), p.Z)
		local camera = workspace.CurrentCamera
		local kara = if camera then naka - camera.CFrame.Position else -root.CFrame.LookVector
		kara = Vector3.new(kara.X, 0, kara.Z)
		ushiro = if kara.Magnitude > 1e-3 then kara.Unit else Vector3.zero
		local mae = WazaEgakuDogu.mukiOf(root)
		kit.dai.Position = naka
		-- 火球の粒
		utsu(kit.ike, "kaku", naka + UP * 2.2 + ushiro * 0.8, UP, KAKU)
		-- 地面を走る煙と炎の筋
		local zure = math.random() * math.pi * 2
		for index = 1, SUJI_HOKO do
			local kakudo = zure + (index + (math.random() - 0.5) * 0.5) / SUJI_HOKO * math.pi * 2
			local muki = WazaEgakuDogu.katamukeru(mae, kakudo, math.rad(2 + math.random() * 5))
			local hira = Vector3.new(muki.X, 0, muki.Z).Unit
			local saki = naka + hira * hankei * 0.6
			local bai = ArashiDogu.herasu(dogu, saki, 3) * WazaEgakuDogu.kameraGawaOf(naka, saki, KAMERA_GAWA[tasha])
			local moto = naka + UP * 1.1 + hira
			utsu(kit.ike, "suji", moto, muki, SUJI_KEMURI * bai)
			utsu(kit.ike, "honoo", moto, muki, SUJI_HONOO * bai)
		end
		-- 火花
		utsu(kit.ike, "hibana", naka + UP * 1.5, UP, HIBANA)
		-- 巻き上がる点（縁は判定の縁の少し内、内側は半分の所）
		local function tenWoTasu(list: { Ten }, kazu: number, uchi: number, soto: number, ikutsu: number)
			local hajimari = math.random() * math.pi * 2
			for index = 1, kazu do
				local kakudo = hajimari + (index + (math.random() - 0.5) * 0.6) / kazu * math.pi * 2
				local r = hankei * (uchi + (soto - uchi) * math.random())
				local x, z = naka.X + math.cos(kakudo) * r, naka.Z + math.sin(kakudo) * r
				table.insert(list, {
					x = x,
					z = z,
					y = jimen(x, z),
					at = t1 + MOKU_OKURE + MOKU_HAYASA * r / hankei,
					kazu = ikutsu,
					deta = false,
				})
			end
		end
		for index = 1, NAMI do
			namiKaku[index] = zure + (index + (math.random() - 0.5) * 0.5) / NAMI * math.pi * 2
		end
		tenWoTasu(tenList, MOKU_TEN, 0.72, 0.98, MOKU_KAZU)
		tenWoTasu(tenList, MOKU_UCHI, 0.35, 0.6, 1)
		tenWoTasu(fudaTen, MOKU_FUDA, 0.78, 0.95, 1)
	end

	local function koshin(t: number, root: BasePart): boolean
		local dt = math.clamp(t - maeT, 0, 0.1)
		maeT = t
		if kit.kai ~= kono or kit.dai.Parent == nil then
			return false
		end
		if not deta then
			if t >= t1 then
				bakuhatsu(root)
			else
				-- 溜め: 手元へ火の粉が吸い込まれ、火種が灯る
				local mae = WazaEgakuDogu.mukiOf(root)
				local te = root.Position + mae * 0.9 + UP * 0.4
				for _ = 1, math.max(1, math.floor(TAME_RATE * dt + 0.5)) do
					local soto =
						WazaEgakuDogu.katamukeru(mae, math.random() * math.pi * 2, math.rad(math.random() * 60))
					utsu(kit.ike, "tame", te + soto * 5, -soto, 1)
				end
				local u = math.clamp(t / math.max(t1, 0.05), 0, 1)
				ArashiDogu.fudaWoOku(dogu, kit.shin, te, 0.8 + 1.6 * u, 0.25, 0, true)
				return true
			end
		end
		local s = t - t1
		-- 芯の火球の札（体の後ろ）
		if s < SHIN_KIERU then
			local hiro = 1 - (1 - math.clamp(s / SHIN_HIROGARU, 0, 1)) ^ 2
			local okisa = (SHIN_OKISA[1] + (SHIN_OKISA[2] - SHIN_OKISA[1]) * hiro) * y.okisa
			ArashiDogu.fudaWoOku(
				dogu,
				kit.shin,
				naka + UP * (okisa * 0.42 + 0.6) + ushiro * SHIN_USHIRO,
				okisa,
				math.clamp(s / SHIN_KIERU, 0, 1) ^ 1.5,
				s * 40,
				true
			)
		else
			ArashiDogu.fudaWoKakusu(kit.shin)
		end
		-- 縁へ走る炎の波（カメラの側は薄く）
		local nu = math.clamp(s / NAMI_HASHIRU, 0, 1)
		for index, fuda in kit.nami do
			local kakudo = namiKaku[index]
			if not kakudo or s >= NAMI_KIERU then
				ArashiDogu.fudaWoKakusu(fuda)
				continue
			end
			local r = 1.5 + (hankei * NAMI_SAKI - 1.5) * (1 - (1 - nu) ^ 2)
			local x, z = naka.X + math.cos(kakudo) * r, naka.Z + math.sin(kakudo) * r
			local okisa = (NAMI_OKISA[1] + (NAMI_OKISA[2] - NAMI_OKISA[1]) * nu) * y.okisa
			local ichi = Vector3.new(x, naka.Y + okisa * 0.4, z)
			local gawa = WazaEgakuDogu.kameraGawaOf(naka, ichi, KAMERA_GAWA[tasha])
			local kie = math.clamp((s - NAMI_KIERU * 0.5) / (NAMI_KIERU * 0.5), 0, 1)
			ArashiDogu.fudaWoOku(dogu, fuda, ichi, okisa, 1 - (1 - kie) * (0.95 * gawa), index * 37 + s * 60)
		end
		-- 衝撃の輪
		local w = math.clamp(s / WA_HIROGARU, 0, 1)
		KataKazari.waWoOku(kit.wa, CFrame.new(naka + UP * 0.35), 1.5 + (hankei - 1.5) * (1 - (1 - w) ^ 2))
		KataKazari.waWoMiseru(kit.wa, math.clamp(0.05 + s / WA_KIERU, 0, 1))
		-- 明かり
		kit.light.Brightness = AKARI * math.clamp(1 - s / AKARI_BYO, 0, 1) ^ 2
		-- 縁と内側で巻き上がる爆煙と、縁から昇る火の粉
		for _, ten in tenList do
			if not ten.deta and t >= ten.at then
				ten.deta = true
				local ichi = Vector3.new(ten.x, ten.y + 0.6, ten.z)
				local bai = ArashiDogu.herasu(dogu, ichi, 4)
					* WazaEgakuDogu.kameraGawaOf(naka, ichi, KAMERA_GAWA_MOKU[tasha])
				utsu(kit.ike, "moku", ichi, UP, ten.kazu * bai)
				utsu(kit.ike, "hinoko", ichi, UP, HINOKO / #tenList * 1.5)
			end
		end
		-- 縁の札（低画質で粒が間引かれても形を残す）
		for index, ten in fudaTen do
			local fuda = kit.mokuFuda[index]
			local u = (t - ten.at) / MOKU_FUDA_BYO
			if u <= 0 or u >= 1 then
				ArashiDogu.fudaWoKakusu(fuda)
				continue
			end
			local hiro = 1 - (1 - u) ^ 2
			local okisa = (MOKU_FUDA_OKISA[1] + (MOKU_FUDA_OKISA[2] - MOKU_FUDA_OKISA[1]) * hiro) * y.okisa
			ArashiDogu.fudaWoOku(
				dogu,
				fuda,
				Vector3.new(ten.x, ten.y + okisa * 0.35 + 1.5 * hiro, ten.z),
				okisa,
				fudaToumeiOf(u),
				(index * 47) % 360 - 180 + u * 20
			)
		end
		if s >= OWARI then
			kitWoKakusu(kit)
			return false
		end
		return true
	end

	return {
		koshin = function(t: number, root: BasePart): boolean
			local tsuzuku = koshin(t, root)
			WazaEgakuDogu.susumeru(kit.ike)
			return tsuzuku
		end,
		yameru = function()
			if kit.kai == kono then
				kitWoKakusu(kit)
				kit.kai = 0
			end
		end,
		tsuzukuKara = t1,
	}
end

local function wasureru(character: Model)
	local item = kits[character]
	if not item then
		return
	end
	kits[character] = nil
	for _, byYoshiki in item do
		for _, kit in byYoshiki.list do
			kit.wa.dai:Destroy()
			kit.dai:Destroy()
		end
	end
end

return { joken = joken, hajime = hajime, wasureru = wasureru } :: WazaEgakuDogu.Egakite
