--!strict
-- アトザ（伊賀1 の首領。棍棒。#573）の通常 3 段とチャージの見た目の描き手。種類（型の Enshutsu の Kind）→ 描き手の表を返す。
-- 形と道具は KataEgakuDogu.luau、呼ぶのは KataEnshutsuController（種類で引くだけ）。描くだけで、判定・ダメージ・予兆には触らない。
-- 乱舞（AtozaArashi）は別の描き手で、ここでは触らない。伊賀3 の味方・伊賀2 の付いてくるアトザも同じ型なので同じに出る。
--
-- 見分けは「大きな金槌で豪快に殴る」青白い光と、割れて跳ねる土。前はサーバーの仮の見た目（橙の箱と、噴き上がる橙の板
-- Funshutsu）で、体と予兆を覆っていた。噴き上がりが示していた当たりの時刻と届く所は、当たりの瞬間に判定の端まで走る地割れと
-- 閃光で見せる。
-- - AtozaHarai（払い）: 当たりで、体の右から左へ走る太いかすれの弧と、振り抜いた先の閃光
-- - AtozaKachiage（振り上げ）: 当たりで、前の低い所から頭の上へ跳ね上がる縦の弧と、足もとの土煙
-- - AtozaTataki（叩き下ろし）: 当たりで、叩いた所の閃光と、前へ走る地割れ（Kazu 本。箱の先まで）と土のつぶて
-- - AtozaJiwari（地割り。チャージ）: 当たりで、足もとの大きな閃光と、周りへ放射に走る地割れ（Kazu 本。判定の半径まで）、
--   判定の半径まで地面を広がる輪、割れ目の上で跳ねる土のつぶて
-- - AtozaShogeki（衝撃。チャージ）: 当たりで、叩いた所から前へ走る地割れ（判定の長い箱の先まで）と、地割れを追って前へ走る土煙
-- 大きさは判定の形から決める（前へ届く長さと輪の半径は bamen.hankei、箱の幅は判定の Width）。判定の外へは描かない

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)
local KataWare = require(script.Parent.Parent.KataWare)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

-- 振り上げの縦の弧。中心の高さ（足もとから）、半径（前へ届く長さに対する割合）、真ん中の向き（前から上へ。度）、開き（度）、幅
local AGE_TAKASA = 2.5
local AGE_HANKEI = 0.6
local AGE_NAKA = 20
local AGE_HIRAKI = 100
local AGE_HABA0 = 1.4
local AGE_HABA1 = 4
-- 地割りの足もとの閃光の大きさと奥、地面を広がる輪の幅
local JIWARI_SENKO = 4.5
local JIWARI_SENKO_OKU = 2.5
local WA_HABA = 1.6
-- 輪と足もとの土煙を作るまでの秒（当たりの次のフレーム）
local OKURASU = 0.02
-- 衝撃の、地割れを追って走る土煙の数
local SHOGEKI_KEMURI = 6

local function harai(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	KataWare.harau(dogu, bamen, false)
end

-- 振り上げ: 前の低い所から頭の上へ、縦の面を跳ね上がる弧
local function kachiage(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local def = bamen.def
	local muki = KataWare.mukiOf(bamen.root)
	local here = bamen.root.Position
	local chushin = Vector3.new(here.X, bamen.ashimoto + AGE_TAKASA, here.Z)
	local akarui = dogu.iroOf(def.Iro)
	local r = math.max(bamen.hankei * AGE_HANKEI, 2)
	-- 前後の軸で -90 度回すと、弧の面が縦になり、開きの正の向きが上になる（弧が下から上へ走る）
	local base = CFrame.lookAt(chushin, chushin + muki) * CFrame.Angles(0, 0, -math.pi / 2)
	local obi = KataKazari.koObi(
		dogu,
		base,
		r,
		math.rad(AGE_NAKA),
		math.rad(AGE_HIRAKI),
		AGE_HABA0,
		AGE_HABA1,
		KataKazari.E.OMOI,
		akarui,
		KataWare.HIKARI
	)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local _, kosa = KataEnshutsu.hirogariOf(def, t)
			KataKazari.obiWoMiseru(obi, math.clamp(t / def.Nobi * 1.2, 0, 1), dogu.toumeiOf(KataWare.TOUMEI, kosa or 0))
		end,
		kesu = function()
			obi.dai:Destroy()
		end,
	})
	local jimenOf = ArashiDogu.jimenOf(bamen.ashimoto)
	local ashi = Vector3.new(here.X, bamen.ashimoto, here.Z)
	local saki = KataWare.jimenE(jimenOf, ashi + muki * math.min(r, bamen.hankei - 1))
	dogu.chirasu(saki + Vector3.new(0, 0.6, 0), dogu.KEMURI, dogu.iroOf(def.Iro2), 6, 1.6, 6)
end

local function tataki(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	KataWare.tatakiWaru(dogu, bamen)
end

-- 地割り: 足もとの閃光と、周りへ放射に走る地割れ（長い割れ目と短い割れ目を交互に）、判定の半径まで地面を広がる輪
local function jiwari(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local def = bamen.def
	local here = bamen.root.Position
	local ashi = Vector3.new(here.X, bamen.ashimoto, here.Z)
	local hankei = bamen.hankei
	local akarui = dogu.iroOf(def.Iro)
	local tsuchi = dogu.iroOf(def.Iro2)
	local random = Random.new()
	local jimenOf = ArashiDogu.jimenOf(bamen.ashimoto)
	local muki = KataWare.mukiOf(bamen.root)
	local moto = math.atan2(muki.X, muki.Z)
	local hon = math.max(math.floor(def.Kazu), 1)
	local ware: { KataWare.Ware } = {}
	local tane: { KataWare.Tane } = {}
	for index = 1, hon do
		local kakudo = moto + (index - 0.5) / hon * math.pi * 2
		local soto = Vector3.new(math.sin(kakudo), 0, math.cos(kakudo))
		local todoku = hankei * (if index % 2 == 1 then 0.96 else 0.78)
		local a = KataWare.jimenE(jimenOf, ashi + soto * 1.2)
		local b = KataWare.jimenE(jimenOf, ashi + soto * todoku)
		ware[index] = {
			a = a,
			b = b,
			haba0 = KataWare.HABA0,
			haba1 = KataWare.HABA1,
			image = KataWare.eOf(index),
			obi = nil,
		}
		local wari = random:NextNumber(0.45, 0.9)
		table.insert(tane, {
			moto = a:Lerp(b, wari) + Vector3.new(0, KataWare.JIMEN_UKI, 0),
			hayasa = Vector3.new(0, random:NextNumber(14, 22), 0) + soto * random:NextNumber(0, 2),
			okisa = random:NextNumber(0.6, 1),
			okure = wari * def.Nobi,
			dashita = false,
		})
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
	-- 判定の半径まで地面を広がる輪（かすれの帯）。割れ目と同じ秒で縁へ届き、残りの秒で薄れる。輪と足もとの土煙は、当たりの
	-- フレームに重ねず次のフレームで作る（重さの山が当たりのフレームで、低画質で 2 ms を超えた回があったため）
	local wa: KataKazari.Wa? = nil
	local waBase = CFrame.new(ashi + Vector3.new(0, KataWare.JIMEN_UKI, 0))
	local hiroge = math.max(def.Nobi, 0.01)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = def.Nobi + def.Nokori,
		koshin = function(t: number)
			if not wa then
				if t < OKURASU then
					return
				end
				wa = KataKazari.wa(dogu, WA_HABA, KataKazari.E.KASURE, akarui, KataWare.HIKARI)
				dogu.chirasu(ashi + Vector3.new(0, KataWare.JIMEN_UKI + 1, 0), dogu.KEMURI, tsuchi, 16, 2.6, 9)
			end
			local made = wa :: KataKazari.Wa
			local a = math.clamp(t / hiroge, 0, 1)
			KataKazari.waWoOku(made, waBase, hankei * (0.12 + 0.86 * (1 - (1 - a) ^ 3)))
			local kieru = math.clamp((t - def.Nobi) / math.max(def.Nokori, 0.01), 0, 1)
			KataKazari.waWoMiseru(made, dogu.toumeiOf(KataWare.TOUMEI, 1 - kieru))
		end,
		kesu = function()
			if wa then
				wa.dai:Destroy()
			end
		end,
	})
	KataKazari.senko(
		dogu,
		ashi + Vector3.new(0, 0.8, 0),
		akarui,
		JIWARI_SENKO,
		KataWare.SENKO_BYO,
		JIWARI_SENKO_OKU,
		KataKazari.E.SHOGEKI
	)
	dogu.shime(def, here, hankei)
end

-- 衝撃: 前へ走る地割れ（叩きつけと同じ）と、地割れの先を追って前へ走る土煙
local function shogeki(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	KataWare.tatakiWaru(dogu, bamen)
	local def = bamen.def
	local muki = KataWare.mukiOf(bamen.root)
	local here = bamen.root.Position
	local ashi = Vector3.new(here.X, bamen.ashimoto, here.Z)
	local hankei = bamen.hankei
	local tsuchi = dogu.iroOf(def.Iro2)
	local jimenOf = ArashiDogu.jimenOf(bamen.ashimoto)
	for index = 1, SHOGEKI_KEMURI do
		local wari = index / SHOGEKI_KEMURI
		local ten = KataWare.jimenE(jimenOf, ashi + muki * (hankei * 0.92 * wari))
		task.delay(def.Nobi * wari, function()
			dogu.chirasu(ten + Vector3.new(0, 0.8, 0), dogu.KEMURI, tsuchi, 5, 2, 6)
		end)
	end
end

local Atoza: { [string]: KataEgakuDogu.Egakite } = {
	AtozaHarai = { atari = harai },
	AtozaKachiage = { atari = kachiage },
	AtozaTataki = { atari = tataki },
	AtozaJiwari = { atari = jiwari },
	AtozaShogeki = { atari = shogeki },
}

return Atoza
