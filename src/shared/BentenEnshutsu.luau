--!strict
-- 弁天（KariBenten。三味線と撥）の型の見た目の計算（#488。わいへい 2026-12-10「楽器を弾いてそのおとが飛んでくる感じで」）。
-- 型の定義の Enshutsu（Config.luau の KataEnshutsuDef）と判定の形から、弾く手元の見た目の大きさと、音符の並びを決める。描くのは
-- クライアントの描き手（KataEgaku/Benten.luau と、飛ぶ音の波の Otonami.luau）。判定には関わらない（サーバーは読まない）。
--
-- - 飛ぶ音の波（#649。Mitame の Otonami）: 大きな音符の札の数・大きさ・置く所を、判定の直線の幅から決める（onpuOf。値は Config の
--   Kata 節の Otonami）。幅の外へ出さない
-- - 弾いた瞬間の、撥の一打の飛沫の大きさは、判定の直線の幅に対する割合（teWaOf。帯の外へ出さない）
-- - チャージ（弦波。#489）は、溜めの 1.2 秒の間、KAKINARASU 秒ごとにかき鳴らし、そのたびに小さな音符が三味線から左右の上へ昇る
--   （noboruOf）。締めの一撥でもう 2 つ昇り、カメラが揺れる
-- - 乱舞（弁財天の調べ。#490）は、当たり・秒・予兆を変えずに見た目だけを足す。6 回の当たりごとに足元から金と朱の音の輪が
--   交互に判定の半径まで広がり（waIroOf。輪の部品は 2 組を使い回す）、音符が四方八方へ飛んで円を埋め尽くす（ARASHI_*・fudaOf。#549）。
--   撥の手が光って軌跡を残す。締めの一撥で大きな輪と光の柱（hashiraOf）、カメラの揺れ（Enshutsu の Yure）

local Config = require("./Config")

local BentenEnshutsu = {}

export type Def = Config.KataEnshutsuDef

-- 型ごとの形（種類 = 型の Enshutsu の Kind → 形）。wa は弾いた瞬間に手元へ広がる飛沫の半径の、判定の直線の幅の半分に対する割合
-- （1 以下）、tomoshi は予備動作の間に撥の手に灯す光の大きさ（スタッド。乱舞だけ）、kakinarasu は予備動作の間にかき鳴らして音符を
-- 昇らせるか（チャージ）。ranbu は乱舞の描き方（足もとの輪・渦・柱）で描くか。乱舞は手元の飛沫を出さない（wa 0）
export type Katachi = { wa: number, tomoshi: number, kakinarasu: boolean, ranbu: boolean }
BentenEnshutsu.KATACHI = {
	BentenBachi = { wa = 0.92, tomoshi = 0, kakinarasu = false, ranbu = false },
	BentenKaeshi = { wa = 0.92, tomoshi = 0, kakinarasu = false, ranbu = false },
	BentenTsurune = { wa = 0.76, tomoshi = 0, kakinarasu = false, ranbu = false },
	BentenGenha = { wa = 0.6, tomoshi = 0, kakinarasu = true, ranbu = false },
	BentenRanbu = { wa = 0, tomoshi = 1.2, kakinarasu = false, ranbu = true },
} :: { [string]: Katachi }

-- 乱舞の足もとの輪 1 組の部品（dogu.buhin）の数（2 組を使い回す）
BentenEnshutsu.RANBU_WA_KAZU = 16

-- 乱舞の音符の嵐（#549。わいへい 2026-12-15「もっと音符を四方八方に嵐のように出してそれが攻撃範囲を埋め尽くす感じ」）。円いっぱいに
-- 舞う粒の区画の数・1 区画 1 色の毎秒の数・区画の回る速さ（ラジアン/秒）、弾くたびに噴く数（1 色）、大きな音符の札の数
BentenEnshutsu.ARASHI_KUKAKU = 8
BentenEnshutsu.ARASHI_RATE = 13
BentenEnshutsu.ARASHI_MAWARI = math.rad(70)
BentenEnshutsu.ARASHI_FUKU = 9
-- 三味線から絶えず噴く毎秒の数（1 色。弾く間・溜めの間）
BentenEnshutsu.ARASHI_WAKU = 26
BentenEnshutsu.ARASHI_TAME = 4
BentenEnshutsu.ARASHI_FUDA = 18
-- 大きな音符が体から円の縁まで飛ぶ秒、飛ぶ間に回る角度、大きさ（始め・終わり）、高さ（下・上）
local FUDA_BYO = 0.8
local FUDA_MAWARI = math.rad(110)
local FUDA_OKISA = { 1.4, 4 }
local FUDA_TAKASA = { 2, 7.5 }
-- 締めの光の柱の高さと、半径（判定の半径に対する割合と上限）
local HASHIRA_TAKASA = 18
local HASHIRA_WARIAI = 0.12
local HASHIRA_SAIDAI = 2.4

-- チャージのかき鳴らす間隔（秒）。この秒ごとに小さな音符が 1 つ昇る
BentenEnshutsu.KAKINARASU = 0.15
-- 昇る小さな音符: 締めの一撥で足す数、見えている秒、薄れ始める割合、体の真ん中からの横の離れ（始め・終わり）、昇る高さ（いちばん
-- 低い物・高い物）、大きさ（始め・終わり）。後ろのカメラで、操作キャラの頭より上・弁天の左右に見える
local NOBORU_SHIME = 2
local NOBORU_BYO = 0.5
local NOBORU_KIERU = 0.6
local NOBORU_YOKO = { 0.9, 2.8 }
local NOBORU_UE = { 2, 2.9 }
BentenEnshutsu.NOBORU_OKISA = { 1.1, 2.1 }

-- 音符の絵（ArashiDogu.ONPU）のコマごとの、絵の幅と高さ（コマの一辺に対する割合。四分・八分・連桁・連桁 2 本）
local E_HABA = { 0.324, 0.484, 0.715, 0.715 }
local E_TAKASA = 0.76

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

-- 種類 kind の型の、弾いた瞬間に手元へ広がる飛沫の半径。判定の直線の幅の半分 × 形の wa（帯の内）。形か直線が無ければ 0
function BentenEnshutsu.teWaOf(kind: string, kata: Config.KataDef): number
	local katachi = BentenEnshutsu.KATACHI[kind]
	local haba = BentenEnshutsu.habaOf(kata)
	if not katachi or not haba then
		return 0
	end
	return haba / 2 * math.clamp(katachi.wa, 0, 1)
end

-- 予備動作 yobi 秒の型の、始めから t 秒の撥の手の光の濃さ（0〜1。乱舞）。振りかぶるにつれて濃くなり、弾く時刻（yobi）で消える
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

-- 予備動作 yobi 秒の型で昇る小さな音符の数（かき鳴らすたびに 1 つと、締めの一撥の NOBORU_SHIME）
function BentenEnshutsu.noboruKazuOf(yobi: number): number
	return BentenEnshutsu.kakinarashiOf(yobi, yobi) + NOBORU_SHIME
end

-- ban 番目の昇る音符の、型の始めから t 秒の様子（体の真ん中から右へ yoko・上へ ue、大きさ okisa、透明度）。左右へ交互に昇って
-- 薄れて消える。まだ鳴らしていない・消えた音符は nil
export type Noboru = { yoko: number, ue: number, okisa: number, toumei: number }
function BentenEnshutsu.noboruOf(t: number, yobi: number, ban: number): Noboru?
	local u = (t - math.min(ban * BentenEnshutsu.KAKINARASU, yobi)) / NOBORU_BYO
	if u < 0 or u >= 1 then
		return nil
	end
	local susumi = 1 - (1 - u) ^ 1.8
	local okisa = BentenEnshutsu.NOBORU_OKISA
	local takame = NOBORU_UE[1] + (NOBORU_UE[2] - NOBORU_UE[1]) * ((ban * 0.414) % 1)
	return {
		yoko = (if ban % 2 == 1 then 1 else -1) * (NOBORU_YOKO[1] + (NOBORU_YOKO[2] - NOBORU_YOKO[1]) * susumi),
		ue = takame * susumi,
		okisa = okisa[1] + (okisa[2] - okisa[1]) * susumi,
		toumei = math.clamp((u - NOBORU_KIERU) / (1 - NOBORU_KIERU), 0, 1),
	}
end

-- 飛ぶ音の波の音符の札の並び（#649）。判定の直線の幅 haba から、数と大きさと置く所を決める。yoko は波の真ん中から右へ、ue は上へ
-- （スタッド）、okisa は札の一辺、hanhaba は傾けた絵の半分の幅（札はこの分だけ内へ寄せて、判定の幅の外へ出さない）、shu は朱か
export type Onpu = {
	koma: number,
	yoko: number,
	ue: number,
	okisa: number,
	hanhaba: number,
	katamuki: number,
	shu: boolean,
}
function BentenEnshutsu.onpuOf(haba: number): { Onpu }
	local hyo = Config.Kata.Otonami.Onpu.Kumi
	local kumi = hyo[1]
	for _, one in hyo do
		if haba >= one.Haba then
			kumi = one
		end
	end
	local moto = kumi.Okisa * haba / kumi.Haba
	local list: { Onpu } = {}
	for index, one in kumi.Narabi do
		local okisa = moto * (one.Bai or 1)
		local kakudo = math.rad(math.abs(one.Katamuki))
		local hanhaba = okisa * (E_HABA[one.Koma] * math.cos(kakudo) + E_TAKASA * math.sin(kakudo)) / 2
		list[index] = {
			koma = one.Koma,
			yoko = one.Yoko * math.max(haba / 2 - hanhaba, 0),
			ue = one.Ue * moto,
			okisa = okisa,
			hanhaba = hanhaba,
			katamuki = one.Katamuki,
			shu = one.Shu == true,
		}
	end
	return list
end

-- 乱舞の ban 回目の当たりの輪の色と、使い回す輪の組（1 = 金の Iro、2 = 朱の Iro2。交互）
function BentenEnshutsu.waIroOf(ban: number): number
	return if math.max(math.floor(ban), 1) % 2 == 1 then 1 else 2
end

-- 乱舞で四方八方へ飛び交う大きな音符の札 index の、弾き始めてから t 秒の様子（体の真ん中から x・z、足もとからの高さ takasa）。体から
-- 弧を描いて判定の半径 hankei の縁まで飛び、着いたら体から繰り返す。弾く間 byo を過ぎたら新しく出さない。出ていない時は nil
export type Fuda = { x: number, z: number, takasa: number, okisa: number, toumei: number }
function BentenEnshutsu.fudaOf(t: number, byo: number, index: number, hankei: number): Fuda?
	local zure = (index * 0.618) % 1
	local kazoe = t / FUDA_BYO - zure
	if kazoe < 0 then
		return nil
	end
	local kai = math.floor(kazoe)
	-- 飛び始めた時刻が弾く間を過ぎていたら出さない
	if (kai + zure) * FUDA_BYO >= byo then
		return nil
	end
	local u = kazoe - kai
	local susumi = 1 - (1 - u) ^ 1.6
	local kakudo = (index * 137.5 + kai * 71) * math.pi / 180 + FUDA_MAWARI * u
	local r = 1.5 + (hankei - 2.5) * susumi
	local takame = ((index * 0.414) % 1)
	return {
		x = r * math.cos(kakudo),
		z = r * math.sin(kakudo),
		takasa = 3 + (FUDA_TAKASA[1] + (FUDA_TAKASA[2] - FUDA_TAKASA[1]) * takame - 3) * susumi,
		okisa = FUDA_OKISA[1] + (FUDA_OKISA[2] - FUDA_OKISA[1]) * susumi,
		toumei = math.clamp((u - 0.8) / 0.2, 0, 1),
	}
end

-- 乱舞の締めの光の柱の高さと半径（判定の半径 hankei の内）
function BentenEnshutsu.hashiraOf(hankei: number): (number, number)
	return HASHIRA_TAKASA, math.min(hankei * HASHIRA_WARIAI, HASHIRA_SAIDAI)
end

return BentenEnshutsu
