--!strict
-- カルマ（伊賀1 の敵将。左手に鎌、右手に分銅。#573）の通常の鎌と蹴りの見た目の描き手。種類（型の Enshutsu の Kind）→
-- 描き手の表を返す。形と道具は KataEgakuDogu.luau、呼ぶのは KataEnshutsuController（種類で引くだけ）。描くだけで、判定・
-- ダメージ・予兆には触らない。鎖の型（薙ぎ・回し）と瞳術は KusariController が分銅と鎖・目の閃きを描き、乱舞（KarmaArashi）は
-- 別の描き手なので、ここでは触らない。味方として出る時も同じ型なので同じに出る。
--
-- 見分けは紫の鎌の爪痕と、足の衝撃の筋。前はサーバーの仮の見た目（橙の箱）だった。
-- - KarmaKama（鎌）: 当たりで、前の胸の高さを左上から右下へ裂く爪痕の帯（Kazu 本）と、真ん中の細かい閃光
-- - KarmaKeri（蹴り）: 当たりで、足の先から前へ抜ける衝撃の筋（太いかすれの帯）と、先で広がる波紋
-- 大きさは判定の形から決める（前へ届く長さは bamen.hankei、箱の幅は判定の Width）。判定の外へは描かない

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)
local KataWare = require(script.Parent.Parent.KataWare)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

-- 鎌の爪痕。裂く所（前へ届く長さに対する割合）、真ん中の高さ（足もとから）、斜めの長さ（箱の幅に対する割合）と傾き（度）、
-- 帯の間、幅（始め・終わり）、いちばん濃いときの透明度、真ん中の閃光の大きさと秒
local KAMA_MAE = 0.55
local KAMA_TAKASA = 3
local KAMA_NAGASA = 0.75
local KAMA_KATAMUKI = 35
local KAMA_AIDA = 0.7
local KAMA_HABA0 = 1.4
local KAMA_HABA1 = 0.5
local KAMA_TOUMEI = 0.05
local KAMA_SENKO = 3
local KAMA_SENKO_BYO = 0.18
-- 蹴りの衝撃の筋。高さ（足もとから。腰の高さ）、体の真ん中から始まる距離、根元の幅と先の幅、波紋の出る遅れ（Nobi に対する割合）、
-- 波紋の絵の外の輪の直径（絵の 1 辺に対する割合）
local KERI_TAKASA = 2.2
local KERI_HAJIME = 1.2
local KERI_HABA0 = 0.8
local KERI_HABA1 = 2.4
local KERI_WA_OKURE = 0.5
local HAMON_FUCHI = 0.88

-- 鎌: 前の胸の高さを、左上から右下へ裂く爪痕の帯（Kazu 本を少しずつずらして並べる）
local function kama(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local def = bamen.def
	local muki, migi = KataWare.mukiOf(bamen.root)
	local here = bamen.root.Position
	local akarui = dogu.iroOf(def.Iro)
	local naka = Vector3.new(here.X, bamen.ashimoto + KAMA_TAKASA, here.Z) + muki * (bamen.hankei * KAMA_MAE)
	local nagasa = KataWare.habaOf(bamen) * KAMA_NAGASA
	local katamuki = math.rad(KAMA_KATAMUKI)
	-- 左上から右下への向き（体の右と下の間）
	local naname = migi * math.cos(katamuki) - Vector3.new(0, math.sin(katamuki), 0)
	local hon = math.max(math.floor(def.Kazu), 1)
	local obis: { KataKazari.Obi } = {}
	for index = 1, hon do
		local zure = (index - (hon + 1) / 2) * KAMA_AIDA
		local chushin = naka + Vector3.new(0, zure, 0) + migi * zure * 0.3
		obis[index] = KataKazari.obi(
			dogu,
			chushin - naname * nagasa / 2,
			chushin + naname * nagasa / 2,
			KAMA_HABA0,
			KAMA_HABA1,
			KataKazari.E.TSUME,
			akarui,
			KataWare.HIKARI
		)
	end
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local _, kosa = KataEnshutsu.hirogariOf(def, t)
			local toumei = dogu.toumeiOf(KAMA_TOUMEI, kosa or 0)
			for index, obi in obis do
				-- 上の帯から少しずつ遅れて裂ける
				local okure = (index - 1) * def.Nobi * 0.2
				KataKazari.obiWoMiseru(obi, math.clamp((t - okure) / def.Nobi, 0, 1), toumei)
			end
		end,
		kesu = function()
			for _, obi in obis do
				obi.dai:Destroy()
			end
		end,
	})
	KataKazari.senko(dogu, naka, akarui, KAMA_SENKO, KAMA_SENKO_BYO, 0, KataKazari.E.SHOGEKI_HOSO)
end

-- 蹴り: 足の先から前へ抜ける衝撃の筋と、先で広がる波紋
local function keri(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local def = bamen.def
	local muki = KataWare.mukiOf(bamen.root)
	local here = bamen.root.Position
	local moto = Vector3.new(here.X, bamen.ashimoto + KERI_TAKASA, here.Z)
	local hankei = bamen.hankei
	local akarui = dogu.iroOf(def.Iro)
	local saki = math.max(hankei * 0.92, KERI_HAJIME + 0.5)
	local obi = KataKazari.obi(
		dogu,
		moto + muki * KERI_HAJIME,
		moto + muki * saki,
		KERI_HABA0,
		KERI_HABA1,
		KataKazari.E.OMOI,
		akarui,
		KataWare.HIKARI
	)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local _, kosa = KataEnshutsu.hirogariOf(def, t)
			KataKazari.obiWoMiseru(obi, math.clamp(t / def.Nobi, 0, 1), dogu.toumeiOf(KataWare.TOUMEI, kosa or 0))
		end,
		kesu = function()
			obi.dai:Destroy()
		end,
	})
	local okisa = KERI_HABA1 / HAMON_FUCHI
	KataKazari.hirogaru(
		dogu,
		moto + muki * math.max(saki - 1, KERI_HAJIME),
		akarui,
		okisa * 0.3,
		okisa * 1.4,
		KataEnshutsu.nagasaOf(def),
		0,
		KataKazari.E.HAMON,
		def.Nobi * KERI_WA_OKURE
	)
	dogu.chirasu(moto + muki * math.min(hankei * 0.7, hankei - 1), dogu.KIRAMEKI, akarui, 8, 0.6, hankei)
end

local Karma: { [string]: KataEgakuDogu.Egakite } = {
	KarmaKama = { atari = kama },
	KarmaKeri = { atari = keri },
}

return Karma
