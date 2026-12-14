--!strict
-- イチヤ（KariIchiya。雑賀の伝令、大筆）の型の見た目の計算（#486。わいへい 2026-12-10「通常こうげきはその絵筆で空中に
-- 文字を書くような感じ」）。型の定義の Enshutsu（Config.luau の KataEnshutsuDef。字は Ji、画の色は IroNami）と判定の形から、
-- 宙に書く字の画の置き場所と、走る字の進み方を決める。字の形と画を出す順は、忍びいろはの光る字と同じ共通の表（MojiKaku.luau）。
-- 描くのはクライアントの描き手（KataEgaku/Ichiya.luau）。判定には関わらない（サーバーは読まない）。
--
-- - 字は前から読む向き（MojiKaku の kagami）で、体の前の宙に立てる。画の真ん中の高さは足もとから takasa、面は前へ mae
-- - 1 段目（筆払い）は字の横の 1 画、2 段目（撥ね筆）は縦の撥ねの 2 画を、当たりの瞬間に Nobi 秒で書いて Nokori 秒で薄れる
-- - 3 段目（一筆書き）は予備動作の間に字の全部の画を書き（kakuMae）、当たりで判定の直線に沿って Speed で前へ走る（hashiru）
-- - チャージ（大筆の一文字。#487）は予備動作の始めに判定の Ji の字を素早く書き（Kata 節の Moji の KakuHajime・KakuByo）、
--   当たりで飛ぶ字（判定の Mitame の Moji。NageShurikenController）に替わる（tobu）。書く所と大きさは飛ぶ字と同じ
-- - 乱舞（いろは歌。#470）は、当たりごとに周りの宙へ七色の字（Ji の「い」「ろ」「は」を順に）を 1 つずつ書き散らす。字は外を向いて
--   立ち（周りから読める）、置く向きは黄金角ずつずれ、距離は判定の半径の 35〜75%。締めは前に大きな字
-- - どの画も判定の形の中に収める（箱は幅と前の長さ、扇は半径と開き、直線は幅と長さ。IchiyaEnshutsu.spec.luau）

local Config = require("./Config")
local MojiKaku = require("./MojiKaku")

local IchiyaEnshutsu = {}

export type Def = Config.KataEnshutsuDef

-- 型ごとの形（種類 = 型の Enshutsu の Kind → 形）。kaku は書く画の番号（字の表の順。無ければ全部）、okisa は字の大きさ、
-- mae は字の面の前への距離、takasa は画の真ん中の高さ（足もとから）、kakuMae は予備動作の間に書くか、hashiru は当たりで
-- 判定の直線に沿って前へ走るか、chirasu は当たりごとに周りの宙へ字を書き散らすか（乱舞）、tobu は当たりで飛ぶ字（判定の Mitame の Moji。NageShurikenController）に替わるか
export type Katachi = {
	kaku: { number }?,
	okisa: number,
	mae: number,
	takasa: number,
	kakuMae: boolean,
	hashiru: boolean,
	tobu: boolean?,
	chirasu: boolean?,
}
IchiyaEnshutsu.KATACHI = {
	IchiyaHarai = { kaku = { 1 }, okisa = 6, mae = 4, takasa = 4.6, kakuMae = false, hashiru = false },
	IchiyaHane = { kaku = { 2, 3 }, okisa = 4.5, mae = 5, takasa = 4.6, kakuMae = false, hashiru = false },
	IchiyaHitofude = { okisa = 3.2, mae = 2.5, takasa = 4.6, kakuMae = true, hashiru = true },
	-- チャージ（#487）。書く所と大きさは飛ぶ字と同じ Kata 節の Moji（体の真ん中から前へ Mae・上へ Ue。takasa は使わない）
	IchiyaOmoji = {
		okisa = Config.Kata.Moji.Okisa,
		mae = Config.Kata.Moji.Mae,
		takasa = 0,
		kakuMae = true,
		hashiru = false,
		tobu = true,
	},
	-- 乱舞（いろは歌。#470）。当たりごとに周りの宙へ字を 1 つずつ書き散らす（chirasuOf）。締めは前に大きな字
	IchiyaRanbu = { okisa = 3.2, mae = 0, takasa = 4.6, kakuMae = false, hashiru = false, chirasu = true },
} :: { [string]: Katachi }

-- 画の太さ（スタッド）と、現れた画の透明度
IchiyaEnshutsu.FUTOSA = 0.4
IchiyaEnshutsu.TOMEI = 0.1
-- 予備動作のうち、字を書き終えるまでの割合（残りは書いた字が止まって見える）
IchiyaEnshutsu.KAKU_WARIAI = 0.8
-- 走る字が止まる所の、直線の端からの手前（字の厚みの分）
local HASHI_TEMAE = 0.5

-- 型の見た目の定義 def の、ban 回目の字（Ji の並びを順に回す）。無ければ型 kata の最初の判定の飛ぶ字（判定の Ji。#487。
-- 飛ぶ字と同じ欄を読む）。どちらも無ければ nil
function IchiyaEnshutsu.jiOf(def: Def, ban: number, kata: Config.KataDef?): string?
	local list = def.Ji
	if not list or #list == 0 then
		local hit = if kata then kata.Hits[1] else nil
		return if hit then hit.Ji else nil
	end
	return list[(math.max(ban, 1) - 1) % #list + 1]
end

-- 形 katachi で書く字 ji の画の並び（書く順）。書く画の枠の真ん中が字の真ん中に来るように寄せる（MojiKaku.narabeOf）。
-- 字が表に無ければ nil
function IchiyaEnshutsu.kakuOf(katachi: Katachi, ji: string?): { MojiKaku.Kaku }?
	return MojiKaku.narabeOf(ji, katachi.kaku)
end

-- 画 kaku を、形 katachi の字の大きさで、前から読む向きに置く（MojiKaku.okiOf の kagami）。書けた割合 miseru
function IchiyaEnshutsu.okiOf(katachi: Katachi, kaku: MojiKaku.Kaku, miseru: number?): (number, number, number, number)
	return MojiKaku.okiOf(kaku, katachi.okisa, true, miseru)
end

-- 乱舞の字の向きを、当たりごとにずらす角度（黄金角）と、字を置く距離（判定の半径に対する割合の内と外）、締めの字の大きさの
-- 倍率と距離の割合
local OUGON = math.rad(137.5)
local CHIRASU_UCHI = 0.35
local CHIRASU_SOTO = 0.75
local SHIME_BAI = 1.6
local SHIME_KYORI = 0.3

export type Chirasu = { kakudo: number, kyori: number, okisa: number }

-- 乱舞の kazu 回のうち ban 回目に書き散らす字の置き場所。体の向きから右回りの角度 kakudo（ラジアン）、体の真ん中からの
-- 距離 kyori、字の大きさ okisa。判定の半径 hankei の中。締め（ban == kazu）は前に大きな字
function IchiyaEnshutsu.chirasuOf(katachi: Katachi, hankei: number, ban: number, kazu: number): Chirasu
	if ban >= kazu then
		return { kakudo = 0, kyori = hankei * SHIME_KYORI, okisa = katachi.okisa * SHIME_BAI }
	end
	local wariai = ((ban - 1) * 0.618) % 1
	return {
		kakudo = ((ban - 1) * OUGON) % (math.pi * 2),
		kyori = hankei * (CHIRASU_UCHI + (CHIRASU_SOTO - CHIRASU_UCHI) * wariai),
		okisa = katachi.okisa,
	}
end

-- 乱舞の文字の嵐（#549）。回る筒 1 つの、半径（判定の半径に対する割合）・高さ・回る速さ（ラジアン/秒）・字の大きさ・色の数・1 色の
-- 毎秒の数。内ほど速く回る
export type Sou = { hankei: number, takasa: number, hayasa: number, okisa: number, iro: number, rate: number }
IchiyaEnshutsu.ARASHI_SOU = {
	{ hankei = 0.4, takasa = 10, hayasa = math.rad(330), okisa = 1.3, iro = 2, rate = 16 },
	{ hankei = 0.72, takasa = 8, hayasa = math.rad(230), okisa = 1.6, iro = 3, rate = 20 },
	{ hankei = 0.96, takasa = 6.5, hayasa = math.rad(160), okisa = 1.9, iro = 4, rate = 22 },
} :: { Sou }
-- 嵐が起き始める、最初の当たりの前の秒
IchiyaEnshutsu.ARASHI_MAE = 0.35
-- 溜めの間に湧く字の割合（嵐の間に対する）
IchiyaEnshutsu.ARASHI_TAME = 0.12
-- 螺旋に昇る大きな字の札の数、1 周りで昇る秒、回る速さ（外・内）、高さ（下・上）、大きさ（下・上）、締めで外と上へ抜ける秒
IchiyaEnshutsu.ARASHI_FUDA = 22
local FUDA_BYO = 1.1
local FUDA_HAYASA = { math.rad(200), math.rad(330) }
local FUDA_TAKASA = { 1.2, 12 }
local FUDA_OKISA = { 2, 3.4 }
local FUDA_NUKERU = 0.45

-- 大きな字の札 index の、嵐が起きてから t 秒の様子（体の真ん中から x・z、足もとからの高さ takasa）。嵐の間 byo を過ぎたら、
-- 円の縁まで広がりながら空へ抜けて消える。消えた後は nil
export type Fuda = { x: number, z: number, takasa: number, okisa: number, toumei: number }
function IchiyaEnshutsu.arashiFudaOf(t: number, byo: number, index: number, hankei: number): Fuda?
	local nukeru = math.clamp((t - byo) / FUDA_NUKERU, 0, 1)
	if t < 0 or nukeru >= 1 then
		return nil
	end
	local a, b = (index * 0.618) % 1, (index * 0.414) % 1
	local ima = math.min(t, byo)
	local u = (ima / FUDA_BYO + a) % 1
	-- 上ほど広がる竜巻の形
	local r = hankei * (0.3 + 0.5 * b) * (0.75 + 0.3 * u)
	r += (hankei * 0.94 - r) * nukeru
	local kakudo = index * 2.4 + t * (FUDA_HAYASA[2] + (FUDA_HAYASA[1] - FUDA_HAYASA[2]) * b)
	local okisa = FUDA_OKISA[1] + (FUDA_OKISA[2] - FUDA_OKISA[1]) * u
	-- 現れる時と昇りきる時は薄い。嵐の起き始めは小さく湧く
	local toumei = math.max(1 - u / 0.12, (u - 0.85) / 0.15, 0)
	return {
		x = r * math.cos(kakudo),
		z = r * math.sin(kakudo),
		takasa = FUDA_TAKASA[1] + (FUDA_TAKASA[2] - FUDA_TAKASA[1]) * u + 8 * nukeru * nukeru,
		okisa = okisa * math.clamp(t / 0.3, 0.2, 1) * (1 + nukeru),
		toumei = math.clamp(math.max(toumei, nukeru), 0, 1),
	}
end

-- 走る字の、当たりから t 秒の前への距離（字の面の距離）。直線の判定 kata の Speed で進み、端の手前で止まる。
-- 直線でない型は動かない（mae のまま）
function IchiyaEnshutsu.hashiruOf(katachi: Katachi, kata: Config.KataDef, t: number): number
	local hit = kata.Hits[1]
	local shape = if hit then hit.Shape :: any else nil
	if not katachi.hashiru or not shape or shape.Kind ~= "Line" or not shape.Speed or shape.Speed <= 0 then
		return katachi.mae
	end
	local hashi = math.max(shape.Length - HASHI_TEMAE, katachi.mae)
	return math.clamp(katachi.mae + shape.Speed * math.max(t, 0), katachi.mae, hashi)
end

-- 走る字が端の手前に着くまでの秒（走らない型は 0）
function IchiyaEnshutsu.hashiruByoOf(katachi: Katachi, kata: Config.KataDef): number
	local hit = kata.Hits[1]
	local shape = if hit then hit.Shape :: any else nil
	if not katachi.hashiru or not shape or shape.Kind ~= "Line" or not shape.Speed or shape.Speed <= 0 then
		return 0
	end
	return math.max(shape.Length - HASHI_TEMAE - katachi.mae, 0) / shape.Speed
end

-- 形 katachi で字 ji を書いた時の、画の横の広がりの半分（太さ込み）と、上下の端の高さ（足もとから。太さ込み）
function IchiyaEnshutsu.hirogariOf(katachi: Katachi, ji: string): (number, number, number)
	local list = IchiyaEnshutsu.kakuOf(katachi, ji) or {}
	local yoko, shita, ue = 0, math.huge, -math.huge
	local han = IchiyaEnshutsu.FUTOSA / 2
	for _, kaku in list do
		local ax, ay, bx, by = MojiKaku.hashiOf(kaku, katachi.okisa, true)
		yoko = math.max(yoko, math.abs(ax) + han, math.abs(bx) + han)
		shita = math.min(shita, ay - han, by - han)
		ue = math.max(ue, ay + han, by + han)
	end
	return yoko, katachi.takasa + shita, katachi.takasa + ue
end

return IchiyaEnshutsu
