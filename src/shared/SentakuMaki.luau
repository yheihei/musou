--!strict
-- 出撃前の画面（#647）の、進み方と置き場所の計算。Roblox の API は使わない。
-- 1 つの画面で 1 つだけ選ぶ。「人数 → シナリオ → ステージ → キャラ」の順に進み、キャラの画面で出撃する。忍計はキャラの画面から
-- 寄り道で開く。
-- 画面は安全な範囲（Roblox のトップバーとノッチを除いた範囲）に置き、基準の大きさで組んだ配置を 1 つの倍率で拡大・縮小する。
-- 配置の型と倍率（haichiOf）と絵の置き方（oouOf）は、結果の画面と出撃の一枚絵も使う。
--
-- - 大きい画面（Pc）: 基準 1366 × 710。小さい画面（Tab）: 基準 740 × 360。Pc を縮めると文字か押せる部品が下限を割る画面は Tab
--   （スマホ横・タブレット・小さい窓）。画面の比が基準と違う分は、上限まで広げて使う
-- - 人数の画面は、募集の組のリーダーにだけある（#604）。シナリオ（どのクランの編か）とステージはリーダーだけが選び、ほかの人は
--   キャラから始まる。シナリオは選べる編が 1 つでも飛ばさない（この先があることを見せる。本人 2026-12-25）
-- - 開くたびに最初の画面から始める（前回の選択は選ばれたまま残っているので、続けて押せば出撃まで進む）

local Config = require("./Config")
local Moji = require("./Moji")
local NinzuHyoji = require("./NinzuHyoji")
local RejectMessage = require("./RejectMessage")

local SentakuMaki = {}

-- 画面の番号
SentakuMaki.NINZU = 1
SentakuMaki.HEN = 2
SentakuMaki.SENJO = 3
SentakuMaki.CHARA = 4
SentakuMaki.NINKEI = 5

-- 進み方を決める、届いた選択の様子
export type Yosu = {
	leader: boolean,
	-- 人数の画面があるか（募集の組のリーダーだけ）
	ninzu: boolean,
	-- ステージが決まっているか
	stage: boolean,
	-- 本人がキャラクターを選んでいるか
	chara: boolean,
}

-- 最初の画面
function SentakuMaki.saishoOf(yosu: Yosu): number
	if yosu.ninzu then
		return SentakuMaki.NINZU
	end
	return if yosu.leader then SentakuMaki.HEN else SentakuMaki.CHARA
end

-- 今の選択のまま進む先。選ぶものが決まっていない時と、出撃するキャラの画面では nil
function SentakuMaki.tsugiOf(ima: number, yosu: Yosu): number?
	if ima == SentakuMaki.NINZU then
		return SentakuMaki.HEN
	elseif ima == SentakuMaki.HEN then
		return SentakuMaki.SENJO
	elseif ima == SentakuMaki.SENJO then
		return if yosu.stage then SentakuMaki.CHARA else nil
	elseif ima == SentakuMaki.NINKEI then
		return SentakuMaki.CHARA
	end
	return nil
end

-- 戻る先。最初の画面なら nil（閉じる）
function SentakuMaki.maeOf(ima: number, yosu: Yosu): number?
	return if ima > SentakuMaki.saishoOf(yosu) then ima - 1 else nil
end

-- 届いた選択に画面を合わせる（ステージが変わってキャラクターが外れた時や、リーダーが代わった時）
function SentakuMaki.awaseru(ima: number, yosu: Yosu): number
	if ima == SentakuMaki.NINKEI and not yosu.chara then
		ima = SentakuMaki.CHARA
	end
	if yosu.leader and not yosu.stage then
		ima = math.min(ima, SentakuMaki.SENJO)
	end
	return math.max(ima, SentakuMaki.saishoOf(yosu))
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

-- 配置の型ごとの寸法（ピクセル）。承認された見本（#647）の値
export type Sunpo = {
	pc: boolean,
	-- 組む大きさ（「公開ロビーへ戻る」の帯を除く）
	w: number,
	h: number,
	-- 見出しの帯の高さ、左右の余白、戻る（幅・高さ・字）、見出しの字
	atama: number,
	x: number,
	bw: number,
	bh: number,
	bf: number,
	hf: number,
	-- ステージの札: 間、番号の四角と字、題の字、印の字、札の横縦比の上限
	g: number,
	no: number,
	nf: number,
	tf: number,
	seal: number,
	hi: number,
	-- キャラの札: 間、名前と奥義の字
	cg: number,
	nm: number,
	ou: number,
	-- 下の帯: 高さ、出撃の字、忍計のボタンの幅
	bar: number,
	gf: number,
	nk: number,
	-- 右上: 席の 1 辺と間、選んだステージの札の幅
	seat: number,
	seatG: number,
	chip: number,
	-- 麻の葉の 1 枚の幅
	a: number,
}

local PC: { [string]: any } = {
	pc = true,
	atama = 92,
	x = 40,
	bw = 132,
	bh = 52,
	bf = 25,
	hf = 62,
	g = 20,
	no = 62,
	nf = 52,
	tf = 46,
	seal = 27,
	hi = 1.9,
	cg = 14,
	nm = 48,
	ou = 23,
	bar = 112,
	gf = 86,
	nk = 360,
	seat = 52,
	seatG = 12,
	chip = 250,
	a = 80,
}
local TAB: { [string]: any } = {
	pc = false,
	atama = 48,
	x = 10,
	bw = 78,
	bh = 44,
	bf = 18,
	hf = 33,
	g = 8,
	no = 34,
	nf = 28,
	tf = 25,
	seal = 17,
	hi = 2.1,
	cg = 8,
	nm = 28,
	ou = 16,
	bar = 58,
	gf = 46,
	nk = 190,
	seat = 34,
	seatG = 6,
	chip = 150,
	a = 56,
}

-- 組む大きさに合わせた寸法。amari は、下に「公開ロビーへ戻る」のためにあける高さ（無ければ 0）
function SentakuMaki.sunpoOf(haichi: Haichi, amari: number): Sunpo
	local s: { [string]: any } = table.clone(if haichi.kata == "Pc" then PC else TAB)
	s.w = haichi.width
	s.h = haichi.height - amari
	return s :: any
end

-- 人数とシナリオの札 kazu 枚。横 1 列
function SentakuMaki.yokoNarabi(s: Sunpo, kazu: number): { Rect }
	local y = s.atama + (if s.pc then 20 else 6)
	local takasa = s.h - y - (if s.pc then 36 else 12)
	local haba = (s.w - s.x * 2 - s.g * (kazu - 1)) / kazu
	local list: { Rect } = {}
	for index = 1, kazu do
		list[index] = rect(s.x + (index - 1) * (haba + s.g), y, haba, takasa)
	end
	return list
end

-- ステージの札 kazu 枚。4 枚までは 2 列、2 枚は横並び、1 枚は大きく 1 枚。範囲の真ん中に置く
function SentakuMaki.stageNarabi(s: Sunpo, kazu: number): { Rect }
	local list: { Rect } = {}
	if kazu <= 0 then
		return list
	end
	local retsu = if kazu < 3 then kazu elseif kazu <= 4 then 2 else 3
	local gyo = math.ceil(kazu / retsu)
	local ue = s.atama + (if s.pc then 8 else 2)
	local hh = s.h - ue - (if s.pc then 34 else 12)
	local ww = s.w - s.x * 2
	local h = (hh - s.g * (gyo - 1)) / gyo
	local w = h * s.hi
	if kazu == 1 then
		h = hh * 0.86
		w = h * 16 / 9
	end
	local saidai = (ww - s.g * (retsu - 1)) / retsu
	if w > saidai then
		w = saidai
		h = math.min(h, w * 9 / 16)
	end
	local x0 = (s.w - w * retsu - s.g * (retsu - 1)) / 2
	local y0 = ue + (hh - h * gyo - s.g * (gyo - 1)) / 2
	for index = 1, kazu do
		local x, y = (index - 1) % retsu, (index - 1) // retsu
		list[index] = rect(x0 + x * (w + s.g), y0 + y * (h + s.g), w, h)
	end
	return list
end

-- キャラの札 kazu 枚と、立ち絵の 1 辺、目をそろえる高さ（札の上端から）。meHikui は並ぶ絵のうち目がいちばん低い絵の、
-- 目の高さ（絵の上端から 0〜1）
export type CharaNarabi = { fuda: { Rect }, okisa: number, me: number }
function SentakuMaki.charaNarabi(s: Sunpo, kazu: number, meHikui: number): CharaNarabi
	local y = s.atama + (if s.pc then 10 else 3)
	local h = s.h - y - s.bar - (if s.pc then 18 else 8)
	local nin = math.max(kazu, 1)
	-- 人数が少ない時に、札を横長にしない
	local w = math.min((s.w - s.x * 2 - s.cg * (nin - 1)) / nin, h * 0.9)
	local x0 = (s.w - w * nin - s.cg * (nin - 1)) / 2
	local fuda: { Rect } = {}
	for index = 1, kazu do
		fuda[index] = rect(x0 + (index - 1) * (w + s.cg), y, w, h)
	end
	local okisa = math.min(h * 0.95, w * 1.5)
	local me = h - h * (if s.pc then 0.09 else 0.07) - okisa * (1 - meHikui) - math.max(h * 0.9 - okisa, 0) * 0.45
	return { fuda = fuda, okisa = okisa, me = me }
end

-- 忍計の画面。上に持ち込む枠 waku、下に札（列 retsu × 行 gyo。fuda[列][行]）
export type NinkeiNarabi = { waku: { Rect }, fuda: { { Rect } } }
function SentakuMaki.ninkeiNarabi(s: Sunpo, kazu: number, retsu: number, gyo: number): NinkeiNarabi
	local aida = if s.pc then 14 else 7
	local y = s.atama + (if s.pc then 6 else 2)
	local sh = if s.pc then 70 else 40
	local haba = s.w - s.x * 2
	local waku: { Rect } = {}
	local wh = (haba - aida * (kazu - 1)) / kazu
	for index = 1, kazu do
		waku[index] = rect(s.x + (index - 1) * (wh + aida), y, wh, sh)
	end
	local cy = y + sh + (if s.pc then 20 else 8)
	local w = (haba - aida * (retsu - 1)) / retsu
	local h = (s.h - cy - s.bar - aida * (gyo - 1) - (if s.pc then 8 else 6)) / gyo
	local fuda: { { Rect } } = {}
	for x = 1, retsu do
		fuda[x] = {}
		for y2 = 1, gyo do
			fuda[x][y2] = rect(s.x + (x - 1) * (w + aida), cy + (y2 - 1) * (h + aida), w, h)
		end
	end
	return { waku = waku, fuda = fuda }
end

-- 下の帯の部品。左に忍計のボタン、右に出撃の帯（画面の右端まで）、忍計の画面では右に決定
export type ObiNarabi = { ninkei: Rect, shutsugeki: Rect, kettei: Rect }
function SentakuMaki.obiNarabi(s: Sunpo): ObiNarabi
	local y = s.h - s.bar - (if s.pc then 4 else 3)
	local h = s.bar - (if s.pc then 10 else 5)
	local x = s.x + s.nk + (if s.pc then 14 else 6)
	local kettei = if s.pc then 300 else 170
	return {
		ninkei = rect(s.x, y, s.nk, h),
		shutsugeki = rect(x, y, s.w - x, h),
		kettei = rect(s.w - s.x - kettei, y, kettei, h),
	}
end

-- 右上の、選んだステージの小さい札
function SentakuMaki.chipOf(s: Sunpo): Rect
	local h = math.floor(s.chip * 0.293)
	return rect(s.w - s.x - s.chip, (s.atama - h) / 2, s.chip, h)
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

-- 出撃の帯に出す待ちの文。自分では変えられない待ちだけを出し、次に選ぶものの案内は出さない（本人 2026-11-13）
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
