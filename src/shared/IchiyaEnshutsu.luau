--!strict
-- イチヤ（KariIchiya。雑賀の伝令、大筆）の型の見た目の計算（#486。わいへい 2026-12-10「通常こうげきはその絵筆で空中に
-- 文字を書くような感じ」）。型の定義の Enshutsu（Config.luau の KataEnshutsuDef。字は Ji、画の色は IroNami）と判定の形から、
-- 宙に書く字の画の置き場所と、走る字の進み方を決める。字の形と画を出す順は、忍びいろはの光る字と同じ共通の表（MojiKaku.luau）。
-- 描くのはクライアントの描き手（KataEgaku/Ichiya.luau）。判定には関わらない（サーバーは読まない）。
--
-- - 字は前から読む向き（MojiKaku の kagami）で、体の前の宙に立てる。画の真ん中の高さは足もとから takasa、面は前へ mae
-- - 1 段目（筆払い）は字の横の 1 画、2 段目（撥ね筆）は縦の撥ねの 2 画を、当たりの瞬間に Nobi 秒で書いて Nokori 秒で薄れる
-- - 3 段目（一筆書き）は予備動作の間に字の全部の画を書き（kakuMae）、当たりで判定の直線に沿って Speed で前へ走る（hashiru）
-- - どの画も判定の形の中に収める（箱は幅と前の長さ、扇は半径と開き、直線は幅と長さ。IchiyaEnshutsu.spec.luau）

local Config = require("./Config")
local MojiKaku = require("./MojiKaku")

local IchiyaEnshutsu = {}

export type Def = Config.KataEnshutsuDef

-- 型ごとの形（種類 = 型の Enshutsu の Kind → 形）。kaku は書く画の番号（字の表の順。無ければ全部）、okisa は字の大きさ、
-- mae は字の面の前への距離、takasa は画の真ん中の高さ（足もとから）、kakuMae は予備動作の間に書くか、hashiru は当たりで
-- 判定の直線に沿って前へ走るか
export type Katachi = {
	kaku: { number }?,
	okisa: number,
	mae: number,
	takasa: number,
	kakuMae: boolean,
	hashiru: boolean,
}
IchiyaEnshutsu.KATACHI = {
	IchiyaHarai = { kaku = { 1 }, okisa = 6, mae = 4, takasa = 4.6, kakuMae = false, hashiru = false },
	IchiyaHane = { kaku = { 2, 3 }, okisa = 4.5, mae = 5, takasa = 4.6, kakuMae = false, hashiru = false },
	IchiyaHitofude = { okisa = 3.2, mae = 2.5, takasa = 4.6, kakuMae = true, hashiru = true },
} :: { [string]: Katachi }

-- 画の太さ（スタッド）と、現れた画の透明度
IchiyaEnshutsu.FUTOSA = 0.4
IchiyaEnshutsu.TOMEI = 0.1
-- 予備動作のうち、字を書き終えるまでの割合（残りは書いた字が止まって見える）
IchiyaEnshutsu.KAKU_WARIAI = 0.8
-- 走る字が止まる所の、直線の端からの手前（字の厚みの分）
local HASHI_TEMAE = 0.5

-- 置き方を決めた画（字の面の局所。真ん中が (0, takasa)）の写し（形 → 字 → 画の並び）
local narabeNoUtsushi: { [Katachi]: { [string]: { MojiKaku.Kaku } } } = setmetatable({}, { __mode = "k" }) :: any

-- 型の見た目の定義 def の、ban 回目の字（Ji の並びを順に回す）。無ければ nil
function IchiyaEnshutsu.jiOf(def: Def, ban: number): string?
	local list = def.Ji
	if not list or #list == 0 then
		return nil
	end
	return list[(math.max(ban, 1) - 1) % #list + 1]
end

-- 形 katachi で書く字 ji の画の並び（書く順）。書く画の枠の真ん中が字の真ん中に来るように寄せる。字が表に無ければ nil
function IchiyaEnshutsu.kakuOf(katachi: Katachi, ji: string?): { MojiKaku.Kaku }?
	local zenbu = MojiKaku.kakuOf(ji)
	if not zenbu or not ji then
		return nil
	end
	local hyo = narabeNoUtsushi[katachi]
	if not hyo then
		hyo = {}
		narabeNoUtsushi[katachi] = hyo
	end
	local cached = hyo[ji]
	if cached then
		return cached
	end
	local list: { MojiKaku.Kaku } = {}
	if katachi.kaku then
		for _, index in katachi.kaku do
			local kaku = zenbu[index]
			if kaku then
				table.insert(list, kaku)
			end
		end
	else
		list = table.clone(zenbu)
	end
	local cx, cy = MojiKaku.nakaOf(list)
	for index, kaku in list do
		list[index] = { x = kaku.x - cx, y = kaku.y - cy, nagasa = kaku.nagasa, katamuki = kaku.katamuki }
	end
	hyo[ji] = list
	return list
end

-- 画 kaku を、形 katachi の字の大きさで、前から読む向きに置く（MojiKaku.okiOf の kagami）。書けた割合 miseru
function IchiyaEnshutsu.okiOf(katachi: Katachi, kaku: MojiKaku.Kaku, miseru: number?): (number, number, number, number)
	return MojiKaku.okiOf(kaku, katachi.okisa, true, miseru)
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
