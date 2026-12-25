--!strict
-- 敵将の技を派手にする共通の層（#506。わいへい 2026-12-11「伊賀4の敵武将の攻撃エフェクト、もっと派手にして。シンプル過ぎる」）の
-- 決め方。値は Config.luau の KataHade 節。描くのはクライアントの KataHadeKaki.luau、当たりの印を出すのはサーバーの
-- Combat/KataHadeAtari.luau。Roblox の API は使わない。
--
-- - 人物の行は、型 ID から型を持つキャラクター（Kata 節の Kojin・MikataKojin と、試験用の型の Kari）を引いて、KataHade 節の
--   Jinbutsu から読む。人物 ID・型 ID の分岐は書かない。行の無い人物の型には何も足さない。行の RanbuNashi が真の人物は、
--   乱舞の型に何も足さない（#557）
-- - 技の重さは型の欄から決める（MusouHatsudo が乱舞、Charge がチャージ、ほかは通常）

local Config = require("./Config")

local KataHade = {}

-- サーバーが当たりの印（Configuration）を置く workspace の Folder の名前と、印の Attribute・子の名前
KataHade.FOLDER = "KataHadeAtari"
KataHade.KATA = "Kata"
KataHade.ICHI = "Ichi"
KataHade.MOTO = "Moto"
KataHade.AITE = "Aite"

export type Dan = "Tsujo" | "Charge" | "Ranbu"

-- 節 → 型 ID → 行（初めて引いた時に、Jinbutsu の行のある人物の型を Kata 節の Kojin・MikataKojin から集めて作る）。
-- 同じ型を持つ人物が何人もいる（伊賀2 の仮の役の写しなど）ので、行のある人物から引く。行のある人物どうしで型が重なったら、
-- ID の順で先の人物の行
local hyoOf: { [Config.KataHadeSection]: { [string]: Config.KataHadeJinbutsuDef } } = setmetatable({}, { __mode = "k" }) :: any

local function hyoWo(section: Config.KataHadeSection): { [string]: Config.KataHadeJinbutsuDef }
	local found = hyoOf[section]
	if found then
		return found
	end
	local ids: { string } = {}
	for characterId in section.Jinbutsu do
		table.insert(ids, characterId)
	end
	table.sort(ids)
	local made: { [string]: Config.KataHadeJinbutsuDef } = {}
	local kari = Config.Kata.Kari
	for _, characterId in ids do
		local row = section.Jinbutsu[characterId]
		local hyo: { { [string]: Config.KataDef }? } = {
			(Config.Kata.Kojin or {})[characterId],
			(Config.Kata.MikataKojin or {})[characterId],
		}
		-- 試験用の型（咲耶の口寄せ・岩爺の術など。Kari の Yaku で人物から役を引く）
		local yaku = if kari then kari.Yaku[characterId] else nil
		if kari and yaku then
			table.insert(hyo, kari.Kata[yaku])
		end
		for _, kata in hyo do
			for id, def in kata or {} do
				if not made[id] and not (row.RanbuNashi and def.MusouHatsudo) then
					made[id] = row
				end
			end
		end
	end
	hyoOf[section] = made
	return made
end

-- 型 kataId を持つ人物の行。行の無い人物・人物の型でない型は nil
function KataHade.jinbutsuOf(kataId: string, section: Config.KataHadeSection?): Config.KataHadeJinbutsuDef?
	return hyoWo(section or Config.KataHade)[kataId]
end

-- 型 def の技の重さ
function KataHade.danOf(def: Config.KataDef): Dan
	if def.MusouHatsudo then
		return "Ranbu"
	end
	return if def.Charge then "Charge" else "Tsujo"
end

-- 技の重さ dan の値
function KataHade.danDefOf(dan: Dan, section: Config.KataHadeSection?): Config.KataHadeDanDef
	return (section or Config.KataHade).Dan[dan]
end

-- 行 row の人物の型 def の、技の重さ dan の値（行に DanBetsu の値があればそれ）。判定の無い型（影分身の術など）は、自分の絵を
-- 持たないので共通の値。通常の段の値は、待ち（Machi）のある忍術（呪いの釘など）には使わない
function KataHade.danWo(row: Config.KataHadeJinbutsuDef, def: Config.KataDef, dan: Dan): Config.KataHadeDanDef
	local jibun = #def.Hits > 0 and not (dan == "Tsujo" and def.Machi ~= nil)
	local betsu = if row.DanBetsu and jibun then row.DanBetsu[dan] else nil
	return betsu or KataHade.danDefOf(dan)
end

-- 行 row の人物の、技の重さ dan の型で、この層の発動と当たりの音を鳴らすか
function KataHade.otoAru(row: Config.KataHadeJinbutsuDef, dan: Dan): boolean
	return not (row.ChargeOtoNashi and dan == "Charge")
end

-- 行 row の ban 番目（1 から）の色（並びを順に回す）
function KataHade.iroOf(row: Config.KataHadeJinbutsuDef, ban: number): { number }
	local kazu = #row.Iro
	return row.Iro[(math.max(math.floor(ban), 1) - 1) % kazu + 1]
end

-- 予備動作 yobi 秒の型の、出し始めてから t 秒の溜まり具合（0〜1。終わりへ向けて速く増える）。予備動作の無い型は 1
function KataHade.tamariOf(yobi: number, t: number): number
	if yobi <= 0 then
		return 1
	end
	local a = math.clamp(t / yobi, 0, 1)
	return a * a
end

-- 前のフレームの秒 mae から今の秒 ima の間に、予備動作の明け yobi を越えたか（遅れて見え始めた型は okure 秒まで）
function KataHade.hatsudoKita(yobi: number, mae: number, ima: number, okure: number): boolean
	return mae < yobi and yobi <= ima and ima - yobi <= okure
end

-- 広がる見た目の、出してから t 秒の進み（0〜1。始めが速い）と濃さ（1 から 0 へ）。byo 秒で消える。消えた後は nil
function KataHade.hirogariOf(t: number, byo: number): (number?, number?)
	if t < 0 or t > byo or byo <= 0 then
		return nil, nil
	end
	local a = t / byo
	return 1 - (1 - a) ^ 3, 1 - a
end

-- 当たりのカメラの揺れの強さ。tsuyosa は技の重さと人物の強さを掛けた値、jibun は自分の体に当たったか、kyori は自分の体から
-- 当たりまでの距離（自分の体が無ければ nil）。自分に当たったらそのまま、ほかは kyoriMax までで 0 へ落とす
function KataHade.yureOf(tsuyosa: number, jibun: boolean, kyori: number?, kyoriMax: number): number
	if tsuyosa <= 0 then
		return 0
	end
	if jibun then
		return tsuyosa
	end
	if not kyori or kyoriMax <= 0 then
		return 0
	end
	return tsuyosa * math.clamp(1 - kyori / kyoriMax, 0, 1)
end

return KataHade
