--!strict
-- 出撃前の画面（巻物。#603）の、段の進み方と置き場所の計算。Roblox の API は使わない。
-- 画面は左から「人数・戦場・キャラ・忍計・出撃」の面が並ぶ巻物で、今の段だけを大きく開く。済んだ段は選んだ絵を残して畳み、
-- 先の段は巻いたまま見せる。出撃の段では、戦場・キャラ・忍計の 3 つを並べて開き、右の面を出撃のボタンにする。
-- 画面は安全な範囲（Roblox のトップバーとノッチを除いた範囲）に置き、基準の大きさで組んだ配置を 1 つの倍率で拡大・縮小する。
--
-- - 大きい画面（Pc）: 基準 1366 × 710。小さい画面（Tab）: 基準 740 × 360。Pc を縮めると文字か押せる部品が下限を割る画面は Tab
--   （スマホ横・タブレット・小さい窓）。画面の比が基準と違う分は、上限まで巻物を広げて使う
-- - 人数の段は、募集の組のリーダーにだけある（#604）。無い人の画面には人数の面を出さない
-- - 段は最初の段から順に進む（募集の組のリーダーは人数、ほかのリーダーは戦場、リーダーでない人はキャラから）。一度出撃まで
--   進んだら（todoku が出撃）、畳んだ面を押して 1 つだけ直し、決定で出撃へ直接戻る

local Config = require("./Config")
local Moji = require("./Moji")
local NinzuHyoji = require("./NinzuHyoji")
local RejectMessage = require("./RejectMessage")

local SentakuMaki = {}

-- 段の番号
SentakuMaki.NINZU = 1
SentakuMaki.SENJO = 2
SentakuMaki.CHARA = 3
SentakuMaki.NINKEI = 4
SentakuMaki.SHUTSUGEKI = 5
SentakuMaki.KAZU = 5

-- 今の段と、着いたことのあるいちばん先の段
export type Dan = {
	ima: number,
	todoku: number,
}

-- 段の進み方を決める、届いた選択の様子
export type Yosu = {
	leader: boolean,
	-- 人数の段があるか（募集の組のリーダーだけ）
	ninzu: boolean,
	-- ステージが決まっているか
	stage: boolean,
	-- 本人がキャラクターを選んでいるか
	chara: boolean,
}

-- 最初の段。人数は募集の組のリーダー、戦場はリーダーだけが選ぶ
function SentakuMaki.saishoOf(yosu: Yosu): number
	if yosu.ninzu then
		return SentakuMaki.NINZU
	end
	return if yosu.leader then SentakuMaki.SENJO else SentakuMaki.CHARA
end

-- 画面を開いた時の段。前回の選択が残っていれば出撃から、無ければ最初の段から。人数は組を作るたびに選ぶので、人数の段がある人は
-- いつも人数から始める（前回の選択が残っていれば、決定で出撃へ直接進む）
function SentakuMaki.hajimeOf(yosu: Yosu): Dan
	local saisho = SentakuMaki.saishoOf(yosu)
	local todoku = if yosu.stage and yosu.chara then SentakuMaki.SHUTSUGEKI else saisho
	return { ima = if yosu.ninzu then saisho else todoku, todoku = todoku }
end

-- 決定で進む先。今の段で選ぶものが決まっていないか、出撃の段なら nil
function SentakuMaki.tsugiOf(dan: Dan, yosu: Yosu): number?
	if dan.ima >= SentakuMaki.SHUTSUGEKI or (dan.ima >= SentakuMaki.SENJO and not yosu.stage) then
		return nil
	end
	if dan.ima == SentakuMaki.CHARA and not yosu.chara then
		return nil
	end
	if dan.todoku >= SentakuMaki.SHUTSUGEKI then
		if not yosu.stage then
			return SentakuMaki.SENJO
		end
		return if yosu.chara then SentakuMaki.SHUTSUGEKI else SentakuMaki.CHARA
	end
	return dan.ima + 1
end

-- 戻る先。最初の段なら nil（閉じる）
function SentakuMaki.maeOf(dan: Dan, yosu: Yosu): number?
	return if dan.ima > SentakuMaki.saishoOf(yosu) then dan.ima - 1 else nil
end

-- 面 saki を押して、その段へ移れるか
function SentakuMaki.hirakeruKa(dan: Dan, saki: number, yosu: Yosu): boolean
	if saki == dan.ima or saki > dan.todoku or saki < SentakuMaki.saishoOf(yosu) then
		return false
	end
	return saki <= SentakuMaki.CHARA or yosu.chara
end

-- 段 saki へ移る
function SentakuMaki.utsuru(dan: Dan, saki: number): Dan
	return { ima = saki, todoku = math.max(dan.todoku, saki) }
end

-- 届いた選択に段を合わせる（ステージが変わってキャラクターが外れた時や、リーダーが代わった時）。todoku は残すので、
-- 選び直して決定すると元の段へ戻る
function SentakuMaki.awaseru(dan: Dan, yosu: Yosu): Dan
	local ima = dan.ima
	if ima > SentakuMaki.CHARA and not yosu.chara then
		ima = SentakuMaki.CHARA
	end
	if yosu.leader and not yosu.stage then
		ima = math.min(ima, SentakuMaki.SENJO)
	end
	ima = math.max(ima, SentakuMaki.saishoOf(yosu))
	return { ima = ima, todoku = math.max(dan.todoku, ima) }
end

export type Kata = "Pc" | "Tab"

-- 配置の型と倍率、組む大きさ（倍率を掛ける前）
export type Haichi = {
	kata: Kata,
	scale: number,
	width: number,
	height: number,
}

type Kijun = { width: number, height: number, widthMax: number, heightMax: number }

-- 基準の大きさと、画面の比に合わせて広げる上限（ピクセル）
SentakuMaki.PC = { width = 1366, height = 710, widthMax = 1560, heightMax = 800 } :: Kijun
SentakuMaki.TAB = { width = 740, height = 360, widthMax = 860, heightMax = 500 } :: Kijun
-- 基準の配置の、いちばん小さい文字といちばん小さい押せる部品（ピクセル）
SentakuMaki.KIJUN_MOJI = 14
SentakuMaki.KIJUN_OSU = 44

-- Pc の配置を使ってよい倍率の下限。タッチは押せる部品、それ以外は文字の下限で決める
function SentakuMaki.pcKagen(touch: boolean): number
	local moji = Config.SentakuMaki.SaishoMoji / SentakuMaki.KIJUN_MOJI
	if touch then
		return math.max(moji, Config.SentakuMaki.SaishoOsu / SentakuMaki.KIJUN_OSU)
	end
	return moji
end

-- 安全な範囲の大きさ（width × height）とタッチで遊んでいるかから、配置の型と倍率を決める
function SentakuMaki.haichiOf(width: number, height: number, touch: boolean): Haichi
	local function au(kata: Kata, kijun: Kijun): Haichi
		local scale = math.max(math.min(width / kijun.width, height / kijun.height), 0.01)
		return {
			kata = kata,
			scale = scale,
			width = math.floor(math.clamp(width / scale, kijun.width, kijun.widthMax)),
			height = math.floor(math.clamp(height / scale, kijun.height, kijun.heightMax)),
		}
	end
	local pc = au("Pc", SentakuMaki.PC)
	if pc.scale >= SentakuMaki.pcKagen(touch) then
		return pc
	end
	return au("Tab", SentakuMaki.TAB)
end

-- 場所と大きさ（組む大きさのピクセル）
export type Rect = {
	x: number,
	y: number,
	width: number,
	height: number,
}

local function rect(x: number, y: number, width: number, height: number): Rect
	return { x = x, y = y, width = width, height = height }
end

-- 配置の型ごとの寸法（ピクセル）。承認された見本（#603 のキャンバス）の値
export type Sunpo = {
	pc: boolean,
	-- 巻物の左端・上端・幅・高さと、畳んだ面の幅、出撃の段の面の幅（人数の面は畳んだ幅。無ければ 0）
	x: number,
	y: number,
	w: number,
	h: number,
	c: number,
	fin: { number },
	-- 題の札の左端・幅・高さ・字
	tagX: number,
	tagW: number,
	tagH: number,
	tagF: number,
	-- 戦場: 題字（開いた面・出撃の段）、敵の行の字、題字の下端
	ttl: number,
	ttlF: number,
	ene: number,
	ttlShita: number,
	-- 戦場: 4 戦の札の幅・高さ・間・左右の余白・下端、番号と「勝」の印、畳んだ面の番号
	thW: number,
	thH: number,
	thG: number,
	thX: number,
	thB: number,
	num: number,
	seal: number,
	slN: number,
	-- 戦場: クランのタブの幅・高さ・字
	tabW: number,
	tabH: number,
	tabF: number,
	-- キャラ: 選んだ面の幅の、ほかの面に対する倍率、立ち絵（選んだ・ほか・畳んだ・出撃の段）と下端、名前と奥義の字
	csBai: number,
	tS: number,
	tO: number,
	tC: number,
	tF: number,
	tShita: number,
	nmS: number,
	nmO: number,
	ou: number,
	-- 忍計: 右の余白、枠の上端・高さ・左端、間、札の上端・高さ、名前と説明の字
	hx: number,
	sy: number,
	sh: number,
	sx: number,
	gap: number,
	cy: number,
	chh: number,
	hn: number,
	hd: number,
	-- 下の帯: 上端・高さ、戻る、席、決定
	fy: number,
	fh: number,
	bw: number,
	bh: number,
	seat: number,
	seatG: number,
	gow: number,
	goh: number,
	gof: number,
	nf: number,
	-- 出撃の字、麻の葉の 1 枚の幅、巻いた面の上下の軸の幅と出っぱり
	big: number,
	a: number,
	kw: number,
	knob: number,
}

local PC: { [string]: any } = {
	pc = true,
	x = 40,
	y = 14,
	c = 104,
	fin = { 0, 470, 290, 250, 276 },
	tagX = 22,
	tagW = 54,
	tagH = 128,
	tagF = 26,
	ttl = 58,
	ttlF = 40,
	ene = 17,
	ttlShita = 146,
	thW = 218,
	thH = 96,
	thG = 10,
	thX = 36,
	thB = 24,
	num = 42,
	seal = 46,
	slN = 52,
	tabW = 92,
	tabH = 46,
	tabF = 19,
	csBai = 1.87,
	tS = 470,
	tO = 380,
	tC = 322,
	tF = 390,
	tShita = 58,
	nmS = 44,
	nmO = 26,
	ou = 17,
	hx = 36,
	sy = 26,
	sh = 78,
	sx = 104,
	gap = 14,
	cy = 132,
	hn = 25,
	hd = 16,
	fh = 100,
	bw = 150,
	bh = 56,
	seat = 60,
	seatG = 14,
	gow = 280,
	goh = 64,
	gof = 26,
	nf = 14,
	big = 124,
	a = 40,
	kw = 62,
	knob = 12,
}
local TAB: { [string]: any } = {
	pc = false,
	x = 10,
	y = 12,
	c = 56,
	fin = { 0, 250, 150, 140, 180 },
	tagX = 9,
	tagW = 34,
	tagH = 58,
	tagF = 16,
	ttl = 30,
	ttlF = 21,
	ene = 13,
	ttlShita = 72,
	thW = 126,
	thH = 54,
	thG = 8,
	thX = 12,
	thB = 12,
	num = 24,
	seal = 28,
	slN = 28,
	tabW = 64,
	tabH = 44,
	tabF = 14,
	csBai = 1.84,
	tS = 236,
	tO = 196,
	tC = 174,
	tF = 206,
	tShita = 26,
	nmS = 26,
	nmO = 17,
	ou = 13,
	hx = 12,
	sy = 10,
	sh = 44,
	sx = 46,
	gap = 8,
	cy = 64,
	hn = 17,
	hd = 13,
	fh = 56,
	bw = 92,
	bh = 48,
	seat = 44,
	seatG = 8,
	gow = 164,
	goh = 48,
	gof = 19,
	nf = 12,
	big = 64,
	a = 26,
	kw = 34,
	knob = 7,
}
-- 下の帯の下端の余白、巻物と帯の間、忍計の札の下にあける高さ（小さい画面は、触れた札の説明の行）
local OBI_SHITA = 8
local OBI_AIDA = { Pc = 14, Tab = 10 }
local FUDA_SHITA = { Pc = 30, Tab = 44 }
-- 人数の面がある時の、小さい画面の畳んだ面の幅。面が 1 つ増える分だけ細くして、開いた面の幅を残す
local TAB_C_NINZU = 50
-- 基準の高さの巻物より高い時に、立ち絵を大きくする上限
local TACHIE_MAX = 1.35

-- 組む大きさに合わせた寸法。高さが余る分は巻物を高くし、立ち絵と忍計の札を大きくする。ninzu は人数の面があるか
function SentakuMaki.sunpoOf(haichi: Haichi, ninzu: boolean): Sunpo
	local kihon = if haichi.kata == "Pc" then PC else TAB
	local kijun = if haichi.kata == "Pc" then SentakuMaki.PC else SentakuMaki.TAB
	local s: { [string]: any } = table.clone(kihon)
	if ninzu and haichi.kata == "Tab" then
		s.tagX -= (s.c - TAB_C_NINZU) / 2
		s.c = TAB_C_NINZU
	end
	s.w = haichi.width - s.x * 2
	s.fy = haichi.height - OBI_SHITA - s.fh
	s.h = s.fy - OBI_AIDA[haichi.kata] - s.y
	s.chh = (s.h - s.cy - s.gap * 2 - FUDA_SHITA[haichi.kata]) / 3
	local bai = math.clamp(s.h / (s.h - haichi.height + kijun.height), 1, TACHIE_MAX)
	for _, key in { "tS", "tO", "tF" } do
		s[key] = math.floor(s[key] * bai)
	end
	-- 出撃の段の戦場・キャラ・忍計・出撃の面は、巻物の幅（人数の面を除く）を基準の割合で分ける
	local kei = 0
	for _, haba in kihon.fin do
		kei += haba
	end
	local fin: { number } = {}
	fin[SentakuMaki.NINZU] = if ninzu then s.c else 0
	local haba = s.w - fin[SentakuMaki.NINZU]
	local nokori = haba
	for index = SentakuMaki.KAZU, SentakuMaki.CHARA, -1 do
		fin[index] = math.floor(kihon.fin[index] * haba / kei)
		nokori -= fin[index]
	end
	fin[SentakuMaki.SENJO] = nokori
	s.fin = fin
	return s :: any
end

-- 面の、巻物の左端からの場所と幅。人数の面が無ければ、その幅は 0
function SentakuMaki.menOf(s: Sunpo, ima: number): { Rect }
	local list: { Rect } = {}
	local ninzu = s.fin[SentakuMaki.NINZU] > 0
	local kazu = if ninzu then SentakuMaki.KAZU else SentakuMaki.KAZU - 1
	local x = 0
	for index = 1, SentakuMaki.KAZU do
		local haba = if index == SentakuMaki.NINZU and not ninzu
			then 0
			elseif ima == SentakuMaki.SHUTSUGEKI then s.fin[index]
			elseif index == ima then s.w - s.c * (kazu - 1)
			else s.c
		list[index] = rect(x, 0, haba, s.h)
		x += haba
	end
	return list
end

-- 横に並べる札 kazu 枚の 1 枚の幅。基準の幅 haba で入り切らなければ、範囲 hanni に収まる幅にする
function SentakuMaki.fudaHaba(kazu: number, haba: number, aida: number, hanni: number): number
	return math.min(haba, (hanni - aida * (math.max(kazu, 1) - 1)) / math.max(kazu, 1))
end

-- 縦の面を並べるキャラクター kazu 人の、面の幅。erabi は選んだ人がいるか（いれば、その面を bai 倍に広げる）。
-- 返すのは、選んだ面の幅と、ほかの面の幅
function SentakuMaki.charaHaba(kazu: number, hanni: number, bai: number, erabi: boolean): (number, number)
	if kazu <= 0 then
		return hanni, hanni
	end
	if not erabi or kazu == 1 then
		return hanni / kazu, hanni / kazu
	end
	local hoka = hanni / (kazu - 1 + bai)
	return hoka * bai, hoka
end

-- 絵（横 gw × 縦 gh の比）で、枠（width × height）をすき間なく覆う場所と大きさ。fx・fy は絵のどこを見せるか（0〜1）、
-- bai は覆う大きさからさらに拡大する倍率
function SentakuMaki.oouOf(
	gw: number,
	gh: number,
	width: number,
	height: number,
	fx: number,
	fy: number,
	bai: number
): Rect
	local scale = math.max(width / gw, height / gh) * bai
	local w, h = gw * scale, gh * scale
	return rect((width - w) * fx, (height - h) * fy, w, h)
end

-- 出撃の面に出す待ちの文。自分では変えられない待ちだけを出し、次に選ぶものの案内は出さない（本人 2026-11-13）
export type Machi = {
	-- 着いたサーバーが出撃を断っている理由（ShutsugekiIdo.shutsugekiTome）
	tome: string?,
	leader: boolean,
	-- 設定人数まであと何人か（人数の検査が無効なら 0）
	fusoku: number,
	-- 本人のほかに、キャラクターを選んでいないメンバーがいるか
	hokaMisentaku: boolean,
}

function SentakuMaki.machiOf(v: Machi): string?
	if v.tome == "TochakuChushi" then
		-- 理由と帰還の入口を常設している（KikanSection）
		return nil
	elseif v.tome then
		return RejectMessage.of(v.tome :: any)
	elseif not v.leader then
		return Moji.get("Selection.Shutsugeki.WaitLeader")
	elseif v.fusoku > 0 then
		return NinzuHyoji.machiText(v.fusoku)
	elseif v.hokaMisentaku then
		return RejectMessage.of("MembersNotReady")
	end
	return nil
end

return SentakuMaki
