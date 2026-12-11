--!strict
-- 弁天（KariBenten。三味線と撥）の型の見た目の計算（#488。わいへい 2026-12-10「楽器を弾いてそのおとが飛んでくる感じで」）。
-- 型の定義の Enshutsu（Config.luau の KataEnshutsuDef）と判定の形から、弾く手元の光の大きさを決める。描くのはクライアントの
-- 描き手（KataEgaku/Benten.luau）。飛ぶ音の波そのものは判定の見た目（Mitame の Otonami。NageShurikenController）が描く。
-- 判定には関わらない（サーバーは読まない）。
--
-- - 弾く手元の光: 予備動作（撥を振りかぶる間）に撥の手に灯る光と、弾いた瞬間に手元から前へ向いて広がる音の輪と光の粒。
--   輪の半径は判定の直線の幅の半分の内（帯の外へ出さない）
-- - 3 段目（弦音）は強くかき鳴らすので輪を大きく、粒を多くし、締めとしてカメラを少し揺らす
-- - チャージ（弦波。#489）は、溜めの 1.2 秒の間、撥の手に光を灯したまま、KAKINARASU 秒ごとに手元から粒を散らす（速くかき鳴らす）。
--   締めの一撥で大きな音の輪と粒、カメラの揺れ。飛ぶ大きな音の波は Mitame の Otonami（直線の幅 8 で大きくなる）
-- - 乱舞（弁財天の調べ。#490）は、当たり・秒・予兆を変えずに見た目だけを足す。6 回の当たりごとに足元から金と朱の音の輪が
--   交互に判定の半径まで広がり（waIroOf。輪の部品は 2 組を使い回す）、音符の字と光の粒が体の周りを渦を巻いて舞い上がる（uzuOf）。
--   撥の手が光って軌跡を残す。締めの一撥で大きな輪と光の柱（hashiraOf）、カメラの揺れ（Enshutsu の Yure）

local Config = require("./Config")

local BentenEnshutsu = {}

export type Def = Config.KataEnshutsuDef

-- 型ごとの形（種類 = 型の Enshutsu の Kind → 形）。wa は手元の音の輪の半径の、判定の直線の幅の半分に対する割合（1 以下）、
-- tomoshi は予備動作の間に撥の手に灯す光の大きさ（スタッド）、kakinarasu は予備動作の間にかき鳴らす粒を散らすか（チャージ）。
-- ranbu は乱舞の描き方（足もとの輪・渦・柱）で描くか。乱舞は手元の輪を出さない（wa 0）
export type Katachi = { wa: number, tomoshi: number, kakinarasu: boolean, ranbu: boolean }
BentenEnshutsu.KATACHI = {
	BentenBachi = { wa = 0.8, tomoshi = 0.5, kakinarasu = false, ranbu = false },
	BentenKaeshi = { wa = 0.8, tomoshi = 0.5, kakinarasu = false, ranbu = false },
	BentenTsurune = { wa = 0.95, tomoshi = 0.8, kakinarasu = false, ranbu = false },
	BentenGenha = { wa = 0.9, tomoshi = 1, kakinarasu = true, ranbu = false },
	BentenRanbu = { wa = 0, tomoshi = 1.2, kakinarasu = false, ranbu = true },
} :: { [string]: Katachi }

-- 描き手が作る部品（dogu.buhin）の数（描き手 KataEgaku/Benten.luau を変えたら合わせる。Studio の実測は workspace.KataOmosa）。
-- 弾く手元の音の輪の部品、乱舞の足もとの輪 1 組の部品（2 組を使い回す）、地面に広がる輪（dogu.hirogaruWa。KataEnshutsuController
-- の WA_KAZU）の部品
BentenEnshutsu.TE_WA_KAZU = 10
BentenEnshutsu.RANBU_WA_KAZU = 16
BentenEnshutsu.WA_BUHIN = 24

-- 乱舞の渦（音符の字と光の粒）の、体の真ん中からの半径（判定の半径に対する割合と上限）、舞い上がる高さ（足もとから。下と上）、
-- 回る速さ（ラジアン/秒）、1 周りで舞い上がる秒
local UZU_WARIAI = 0.18
local UZU_SAIDAI = 3.2
BentenEnshutsu.UZU_SHITA = 1.5
BentenEnshutsu.UZU_UE = 7.5
local UZU_HAYASA = math.rad(300)
local UZU_NOBORI = 1.1
-- 締めの光の柱の高さと、半径（判定の半径に対する割合と上限）
local HASHIRA_TAKASA = 18
local HASHIRA_WARIAI = 0.12
local HASHIRA_SAIDAI = 2.4

-- チャージのかき鳴らす間隔（秒）。この秒ごとに手元から粒を散らす
BentenEnshutsu.KAKINARASU = 0.15

-- 手元の光の、足もとからの高さの下限（周りを囲む下忍の頭より上には上げない。撥の手が低い時の下限）
BentenEnshutsu.TE_SHITA = 2.4

local function lineOf(kata: Config.KataDef): any
	local hit = kata.Hits[1]
	local shape = if hit then hit.Shape :: any else nil
	return if shape and shape.Kind == "Line" then shape else nil
end

-- 判定の直線の幅（スタッド）。直線でなければ nil
function BentenEnshutsu.habaOf(kata: Config.KataDef): number?
	local line = lineOf(kata)
	local width = if line then line.Width else nil
	return if type(width) == "number" and width > 0 then width else nil
end

-- 種類 kind の型の、弾いた瞬間に手元から広がる音の輪の半径。判定の直線の幅の半分 × 形の wa（帯の内）。形か直線が無ければ 0
function BentenEnshutsu.teWaOf(kind: string, kata: Config.KataDef): number
	local katachi = BentenEnshutsu.KATACHI[kind]
	local haba = BentenEnshutsu.habaOf(kata)
	if not katachi or not haba then
		return 0
	end
	return haba / 2 * math.clamp(katachi.wa, 0, 1)
end

-- 予備動作 yobi 秒の型の、始めから t 秒の撥の手の光の濃さ（0〜1）。振りかぶるにつれて濃くなり、弾く時刻（yobi）で消える
-- （その先は飛ぶ音の波が描かれる）
function BentenEnshutsu.tomoshiOf(t: number, yobi: number): number
	if t < 0 or t >= yobi or yobi <= 0 then
		return 0
	end
	local a = t / yobi
	return 1 - (1 - a) ^ 2
end

-- 予備動作 yobi 秒の型の、始めから t 秒までにかき鳴らした回数（KAKINARASU 秒ごと。弾く時刻 yobi より前だけ数える）
function BentenEnshutsu.kakinarashiOf(t: number, yobi: number): number
	if t <= 0 or yobi <= 0 then
		return 0
	end
	local made = math.min(t, yobi - 1e-6)
	return math.max(math.floor(made / BentenEnshutsu.KAKINARASU), 0)
end

-- 種類 kind の型 1 回で作る部品のいちばん多い数。弾く型は撥の手の光 1 つ + 当たりごとの手元の輪、乱舞は撥の手の光・渦・
-- 音符の台の 3 つ + 足もとの輪 2 組 + 締めの広がる輪と光の柱（輪は使い回すので当たりの数で増えない）
function BentenEnshutsu.buhinKazuOf(kind: string, kazu: number): number
	local katachi = BentenEnshutsu.KATACHI[kind]
	if not katachi then
		return 0
	end
	if katachi.ranbu then
		return 3 + BentenEnshutsu.RANBU_WA_KAZU * 2 + BentenEnshutsu.WA_BUHIN + 1
	end
	return 1 + BentenEnshutsu.TE_WA_KAZU * math.max(math.floor(kazu), 1)
end

-- 乱舞の ban 回目の当たりの輪の色と、使い回す輪の組（1 = 金の Iro、2 = 朱の Iro2。交互）
function BentenEnshutsu.waIroOf(ban: number): number
	return if math.max(math.floor(ban), 1) % 2 == 1 then 1 else 2
end

-- 乱舞の渦の kazu 個のうち index 個目の、型を出し始めてから t 秒の位置（体の真ん中から、前 mae・右 yoko・足もとからの高さ takasa）。
-- 半径 hankei の判定の内で、体の周りを回りながら下から上へ舞い上がり、上に着いたら下から繰り返す
export type Uzu = { mae: number, yoko: number, takasa: number }
function BentenEnshutsu.uzuOf(t: number, index: number, kazu: number, hankei: number): Uzu
	local n = math.max(math.floor(kazu), 1)
	local zure = (index - 1) / n
	local nobori = (math.max(t, 0) / UZU_NOBORI + zure) % 1
	local r = math.min(hankei * UZU_WARIAI, UZU_SAIDAI) * (0.55 + 0.45 * nobori)
	local kakudo = math.max(t, 0) * UZU_HAYASA + zure * math.pi * 2
	return {
		mae = r * math.cos(kakudo),
		yoko = r * math.sin(kakudo),
		takasa = BentenEnshutsu.UZU_SHITA + (BentenEnshutsu.UZU_UE - BentenEnshutsu.UZU_SHITA) * nobori,
	}
end

-- 乱舞の締めの光の柱の高さと半径（判定の半径 hankei の内）
function BentenEnshutsu.hashiraOf(hankei: number): (number, number)
	return HASHIRA_TAKASA, math.min(hankei * HASHIRA_WARIAI, HASHIRA_SAIDAI)
end

return BentenEnshutsu
