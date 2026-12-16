--!strict
-- 重い武器で薙ぐ・叩く型の見た目の部品（#573。伊賀1 のアウン・アトザの棍棒、カルマ）。人物の描き手（KataEgaku）が種類ごとに
-- 引く。人物 ID の分岐は書かず、色・本数・秒は型の Enshutsu（bamen.def）、大きさは判定の形から決める。描くだけで、判定・
-- ダメージ・予兆には触らない
-- - hashiraseru: 地面を走る地割れ（絵の帯）と、跳ね上がる土のつぶて。作りはコンガの描き手（KataEgaku/Konga.luau の
--   wareWoHashiraseru。#557）と同じ。コンガは確定した見た目なので写しを持ったままにする
-- - harau: 体の右から左（左から右）へ走る太いかすれの弧と、振り抜いた先の閃光（払い・返し）
-- - tatakiWaru: 叩いた所の閃光と、前へ走る地割れ（Kazu 本）と土のつぶて（叩きつけ・衝撃）
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local ArashiDogu = require(script.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.KataKazari)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

local KataWare = {}

-- 地面の線の、足もとからの高さ
KataWare.JIMEN_UKI = 0.22
-- 地割れの幅（太い始め・細い先）、地面から浮かす高さ、走り終えてから残る秒、1 フレームに作る帯の数とつぶての数
KataWare.HABA0 = 4
KataWare.HABA1 = 2
local UKI = 0.12
KataWare.NOKORU = 0.3
-- 走った瞬間の光の足し込みは 0（絵が出遅れた時に色の板に見えるため。コンガと同じ）
local HIKARI = 0
local HIKARU = 0.28
local KOMA = 4
local TSUBUTE_KOMA = 3
-- 土のつぶて（石）の色。型の Iro2 へ岩の暗い茶を混ぜる。落とす強さ（スタッド/秒²）
local ISHI_IRO = Color3.fromRGB(74, 56, 44)
local ISHI_MAZE = 0.65
local JURYOKU = 60
-- 薙ぐ弧の高さ（足もとから。武器が通る胸の高さ）。真ん中を通す半径（前へ届く長さに対する割合）、幅（始め・終わり）、
-- 光の足し込み、いちばん濃いときの透明度、振り抜いた先の閃光の大きさと秒
KataWare.TAKASA = 3.2
local HARAI_HANKEI = 0.6
local HARAI_HABA0 = 2.2
local HARAI_HABA1 = 5.5
-- 払いの弧の傾き（度。高く構えて低く抜く振り。水平の帯は普段のカメラからほぼ真横に見えて細くなるため、面を起こす）
local HARAI_KATAMUKI = 28
KataWare.HIKARI = 0.6
KataWare.TOUMEI = 0.05
local HARAI_SENKO = 3.4
local HARAI_SENKO_BYO = 0.18
-- 叩いた所の閃光の大きさ・秒・カメラから見て奥へずらすスタッド。脇の割れ目の幅の割合
local UCHI_SENKO = 5
KataWare.SENKO_BYO = 0.24
local UCHI_SENKO_OKU = 1.5
local WARE_WAKI = 0.8

-- 地割れ 1 本（a が太い始め、b が細い先）と、割れ目の上で跳ねる土のつぶての種（okure 秒後に moto から跳ねる）
export type Ware = { a: Vector3, b: Vector3, haba0: number, haba1: number, image: string, obi: KataKazari.Obi? }
export type Tane = { moto: Vector3, hayasa: Vector3, okisa: number, okure: number, dashita: boolean }
type Tsubute = { part: Part, moto: Vector3, hayasa: Vector3, mawari: Vector3, okisa: number, okure: number }

-- 地面の点 ten の真下（真上）の地面の高さへ合わせた点
function KataWare.jimenE(jimenOf: (x: number, z: number) -> number, ten: Vector3): Vector3
	return Vector3.new(ten.X, jimenOf(ten.X, ten.Z), ten.Z)
end

-- 地割れの絵（奇数本目と偶数本目で替える）
function KataWare.eOf(index: number): string
	return if index % 2 == 1 then KataKazari.E.HIBI else KataKazari.E.HIBI2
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

-- 地割れを a から b へ hashiru 秒で走らせ、nokoru 秒残して kieru 秒で消す。土のつぶては跳ね始める時に石の部品で作り、
-- tsubuteByo 秒で消える。帯とつぶては 1 フレームに作る数を限る（当たりのフレームに重ねない）
function KataWare.hashiraseru(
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
			if not sorotta or t <= math.max(hashiruByo, HIKARU) + 0.05 or t >= hashiru + nokoru then
				local made = math.clamp(t / hashiruByo, 0, 1)
				local toumei = math.clamp((t - hashiru - nokoru) / math.max(kieru, 0.01), 0, 1)
				local hikari = HIKARI * (1 - math.clamp(t / HIKARU, 0, 1))
				local tsukutta = 0
				local nokori = false
				for _, item in list do
					if not item.obi then
						if tsukutta >= KOMA then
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
							UKI,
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
					local okisa = item.okisa
					local part = dogu.buhin(Vector3.new(okisa, okisa, okisa), tsuchi, 1)
					part.Material = Enum.Material.Slate
					part.Color = tsuchi:Lerp(ISHI_IRO, ISHI_MAZE)
					table.insert(tsubute, {
						part = part,
						moto = item.moto,
						hayasa = item.hayasa,
						mawari = Vector3.new(
							random:NextNumber(-9, 9),
							random:NextNumber(-9, 9),
							random:NextNumber(-9, 9)
						),
						okisa = okisa,
						okure = item.okure,
					})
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
			for _, item in tsubute do
				item.part:Destroy()
			end
		end,
	})
end

-- 体の向き（水平）と、体の右
function KataWare.mukiOf(root: BasePart): (Vector3, Vector3)
	local look = root.CFrame.LookVector
	local muki = Vector3.new(look.X, 0, look.Z)
	muki = if muki.Magnitude > 0.01 then muki.Unit else Vector3.new(0, 0, -1)
	return muki, Vector3.new(-muki.Z, 0, muki.X)
end

-- 判定の箱の幅（無ければ 6）
function KataWare.habaOf(bamen: Bamen): number
	local hit = bamen.kata.Hits[1]
	local haba = if hit then hit.Shape.Width else nil
	return if haba then haba else 6
end

-- 払いと返し。hidariE が真なら体の左から右へ（返し）、偽なら右から左へ（払い）走る弧。開きは、前の端で箱の幅に収まる角度と
-- def.Kazu 度の小さいほう
function KataWare.harau(dogu: Dogu, bamen: Bamen, hidariE: boolean)
	local def = bamen.def
	local muki = KataWare.mukiOf(bamen.root)
	local here = bamen.root.Position
	local chushin = Vector3.new(here.X, bamen.ashimoto + KataWare.TAKASA, here.Z)
	local akarui = dogu.iroOf(def.Iro)
	local r = math.max(bamen.hankei * HARAI_HANKEI, 2)
	local hiraki = math.min(2 * math.atan2(KataWare.habaOf(bamen) / 2, r), math.rad(def.Kazu))
	-- 振り始めの側が高く、振り抜く側が低い（前後の軸で傾ける）
	local base = CFrame.lookAt(chushin, chushin + muki) * CFrame.Angles(0, 0, math.rad(HARAI_KATAMUKI))
	if hidariE then
		-- 前後の軸で半回りさせると、弧が体の左から右へ走る（傾きも左右が入れ替わる）
		base = CFrame.lookAt(chushin, chushin + muki) * CFrame.Angles(0, 0, math.pi - math.rad(HARAI_KATAMUKI))
	end
	local obi =
		KataKazari.koObi(dogu, base, r, 0, hiraki, HARAI_HABA0, HARAI_HABA1, KataKazari.E.OMOI, akarui, KataWare.HIKARI)
	local owari = (base * CFrame.Angles(0, hiraki / 2, 0) * CFrame.new(0, 0, -r)).Position
	local todoita = false
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local _, kosa = KataEnshutsu.hirogariOf(def, t)
			local miseru = math.clamp(t / def.Nobi * 1.2, 0, 1)
			KataKazari.obiWoMiseru(obi, miseru, dogu.toumeiOf(KataWare.TOUMEI, kosa or 0))
			if miseru >= 1 and not todoita then
				todoita = true
				KataKazari.senko(dogu, owari, akarui, HARAI_SENKO, HARAI_SENKO_BYO, 0, KataKazari.E.SHOGEKI_HOSO)
			end
		end,
		kesu = function()
			obi.dai:Destroy()
		end,
	})
	dogu.chirasu(owari, dogu.KEMURI, dogu.iroOf(def.Iro2), 5, 1.4, 6)
end

-- 叩きつけ: 叩いた所（体の前）の閃光と、そこから前へ走る地割れ（def.Kazu 本。真ん中がいちばん長く、判定の箱の先まで）と、
-- 割れ目の上で跳ねる土のつぶて。地割れは def.Nobi 秒で走る
function KataWare.tatakiWaru(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local muki, migi = KataWare.mukiOf(bamen.root)
	local here = bamen.root.Position
	local ashi = Vector3.new(here.X, bamen.ashimoto, here.Z)
	local hankei = bamen.hankei
	local haba = KataWare.habaOf(bamen)
	local akarui = dogu.iroOf(def.Iro)
	local tsuchi = dogu.iroOf(def.Iro2)
	local random = Random.new()
	local jimenOf = ArashiDogu.jimenOf(bamen.ashimoto)
	-- 叩いた所（武器の頭が届く、体の前）
	local uchi = KataWare.jimenE(jimenOf, ashi + muki * math.min(3, hankei * 0.25))
	local hon = math.max(math.floor(def.Kazu), 1)
	local ware: { Ware } = {}
	local tane: { Tane } = {}
	for index = 1, hon do
		local yoko = (index - (hon + 1) / 2) * haba * 0.27
		local naka = math.abs(yoko) < 0.01
		local saki = KataWare.jimenE(jimenOf, ashi + muki * (hankei * (if naka then 0.97 else 0.84)) + migi * yoko)
		local bai = if naka then 1 else WARE_WAKI
		ware[index] = {
			a = uchi,
			b = saki,
			haba0 = KataWare.HABA0 * bai,
			haba1 = KataWare.HABA1 * bai,
			image = KataWare.eOf(index),
			obi = nil,
		}
		for _, wari in { 0.3, 0.6, 0.88 } do
			table.insert(tane, {
				moto = uchi:Lerp(saki, wari) + Vector3.new(0, KataWare.JIMEN_UKI, 0),
				hayasa = Vector3.new(0, random:NextNumber(13, 20), 0) + migi * random:NextNumber(-1.2, 1.2),
				okisa = random:NextNumber(0.5, 0.9),
				okure = wari * def.Nobi,
				dashita = false,
			})
		end
	end
	KataWare.hashiraseru(
		dogu,
		ware,
		tane,
		akarui,
		tsuchi,
		def.Nobi,
		KataWare.NOKORU,
		def.Nokori,
		KataEnshutsu.nagasaOf(def)
	)
	KataKazari.senko(
		dogu,
		uchi + Vector3.new(0, 0.5, 0),
		akarui,
		UCHI_SENKO,
		KataWare.SENKO_BYO,
		UCHI_SENKO_OKU,
		KataKazari.E.SHOGEKI
	)
	dogu.chirasu(uchi + Vector3.new(0, 0.8, 0), dogu.KEMURI, tsuchi, 12, 2.2, 7)
	dogu.shime(def, here, hankei)
end

return KataWare
