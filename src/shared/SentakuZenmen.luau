--!strict
-- 出撃前の画面の全画面の配置の計算（#185）。Roblox の API は使わない。
-- 画面は安全な範囲（Roblox のトップバーとノッチを除いた範囲）に置き、基準の大きさで組んだ配置を 1 つの倍率で拡大・縮小する。
--
-- - 3 列（Pc）: 基準 1366 × 710（1366 × 768 の窓の安全な範囲）。左から人数と組の枠・ストーリーとステージ・キャラクターと秘計。
--   下の帯にキャンセルと出撃
-- - タブ（Tab）: 基準 740 × 360。上にタブ 3 つ（人数・ステージ / キャラクター / 秘計）、下の帯に選んだ内容と出撃
-- - 3 列を縮めると文字か押せる部品が下限を割る画面は、タブの配置にする（スマホ横・タブレット・小さい窓）
-- - ステージの札は本数で並べ方を変える（1〜2 本は大きな札、3〜6 本は 2 列の格子、7 本以上と狭い画面の 3 本以上は送る）

local Config = require("./Config")
local NinzuHyoji = require("./NinzuHyoji")
local RejectMessage = require("./RejectMessage")

local SentakuZenmen = {}

export type Kata = "Pc" | "Tab"

-- 配置の型と倍率、基準の大きさ
export type Haichi = {
	kata: Kata,
	scale: number,
	width: number,
	height: number,
}

-- ステージの札の並べ方。Ichi は 1 枚を欄いっぱい、Narabu は cols × rows に収める、OkuriTate・OkuriYoko は縦・横に送る
export type Narabi = {
	katachi: "Ichi" | "Narabu" | "OkuriTate" | "OkuriYoko",
	cols: number,
	rows: number,
}

-- 基準の大きさ（ピクセル）
SentakuZenmen.PC = { width = 1366, height = 710 }
SentakuZenmen.TAB = { width = 740, height = 360 }
-- 基準の配置の、いちばん小さい文字といちばん小さい押せる部品（ピクセル）
SentakuZenmen.KIJUN_MOJI = 14
SentakuZenmen.KIJUN_OSU = 44
-- 3 列の配置で、スクロールせずに並べるステージの本数の上限
SentakuZenmen.KOSHI_MAX = 6
-- 欄の見出しの行の高さ。3 列は右上の × と同じ高さ、タブは詰める
SentakuZenmen.MIDASHI = { Pc = 44, Tab = 22 }
-- 全画面の配置を出している間だけ true にする、Player の Attribute。幕の下に隠れる左上の非公式の表記（NoticeController）を
-- 消すのに使う（同じ表記は下の帯に出す）
SentakuZenmen.HIRAKI_ATTRIBUTE = "SentakuZenmenHiraki"

-- 場所と大きさ（基準の大きさのピクセル）
export type Rect = {
	x: number,
	y: number,
	width: number,
	height: number,
}

local function rect(x: number, y: number, width: number, height: number): Rect
	return { x = x, y = y, width = width, height = height }
end

-- 全画面の配置を使うか（Studio と本番で別の旗）
function SentakuZenmen.hata(isStudio: boolean): boolean
	return if isStudio then Config.SentakuZenmen.YukouStudio else Config.SentakuZenmen.Yukou
end

-- 3 列の配置を使ってよい倍率の下限。タッチは押せる部品、それ以外は文字の下限で決める
function SentakuZenmen.pcKagen(touch: boolean): number
	local moji = Config.SentakuZenmen.SaishoMoji / SentakuZenmen.KIJUN_MOJI
	if touch then
		return math.max(moji, Config.SentakuZenmen.SaishoOsu / SentakuZenmen.KIJUN_OSU)
	end
	return moji
end

local function bairitsu(width: number, height: number, kijun: { width: number, height: number }): number
	return math.min(width / kijun.width, height / kijun.height)
end

-- 安全な範囲の大きさ（width × height）とタッチで遊んでいるかから、配置の型と倍率を決める
function SentakuZenmen.haichiOf(width: number, height: number, touch: boolean): Haichi
	local pc = bairitsu(width, height, SentakuZenmen.PC)
	if pc >= SentakuZenmen.pcKagen(touch) then
		return { kata = "Pc", scale = pc, width = SentakuZenmen.PC.width, height = SentakuZenmen.PC.height }
	end
	return {
		kata = "Tab",
		scale = math.max(bairitsu(width, height, SentakuZenmen.TAB), 0.01),
		width = SentakuZenmen.TAB.width,
		height = SentakuZenmen.TAB.height,
	}
end

-- ステージの札 kazu 本の並べ方
function SentakuZenmen.narabiOf(kazu: number, kata: Kata): Narabi
	if kazu <= 1 then
		return { katachi = "Ichi", cols = 1, rows = 1 }
	end
	if kata == "Tab" then
		if kazu == 2 then
			return { katachi = "Narabu", cols = 2, rows = 1 }
		end
		return { katachi = "OkuriYoko", cols = kazu, rows = 1 }
	end
	if kazu == 2 then
		return { katachi = "Narabu", cols = 1, rows = 2 }
	end
	local rows = math.ceil(kazu / 2)
	if kazu <= SentakuZenmen.KOSHI_MAX then
		return { katachi = "Narabu", cols = 2, rows = rows }
	end
	return { katachi = "OkuriTate", cols = 2, rows = rows }
end

-- 画面の部品の置き場所。tabs・tojiru・tokugi・kikan・obi は画面（基準の大きさ）の左上から。
-- ninzu・stage・character・hikei は欄の枠（pages）の左上からで、枠は pageScale 倍に縮めて pages の x・y に置く
-- （pages の width・height は縮める前の大きさ）
export type Waku = {
	pages: Rect,
	pageScale: number,
	ninzu: Rect,
	stage: Rect,
	character: Rect,
	hikei: Rect,
	-- 「公開ロビーへ戻る」（戦闘のサーバーのロビーに残った人にだけ出る）の置き場。中身は下に寄せる（kikanJosetsu の間は上）
	kikan: Rect,
	-- 「公開ロビーへ戻る」を、タブに関係なく左に常設しているか（タブの配置で、着いたサーバーが出撃を中止した後だけ）。
	-- false の間、タブの配置では 1 つ目のタブと一緒に出す
	kikanJosetsu: boolean,
	-- タブ 3 つ（人数・ステージ / キャラクター / 秘計）。3 列の配置では空
	tabs: { Rect },
	-- 右上の × と、その左の特技ツリーの入口
	tojiru: Rect,
	tokugi: Rect,
	-- 下の帯
	obi: Rect,
}

-- 3 列の配置の寸法
local PC_HASHI = 24
local PC_UE = 8
local PC_RETSU = 16
local PC_NINZU = 280
local PC_STAGE = 400
local PC_OBI = 88
-- キャラクターの欄の高さ（見出し 44 と札 200）と、秘計の欄との間
local PC_CHARACTER = 244
local PC_CHARACTER_AIDA = 14
-- 「公開ロビーへ戻る」と人数の欄の間
local KIKAN_AIDA = 8
-- タブの配置の寸法
local TAB_HASHI = 16
local TAB_UE = 4
local TAB_TAKASA = 44
local TAB_HABA = 152
local TAB_AIDA = 6
local TAB_PAGE_UE = 60
local TAB_PAGE_TAKASA = 232
local TAB_NINZU = 240
local TAB_RETSU = 12
local TAB_OBI = 60

-- 配置の型ごとの置き場所。kikan は「公開ロビーへ戻る」の今の高さ（出していなければ 0 か nil）、kotei は着いたサーバーが
-- 出撃を中止した後か（理由と帰還の入口を常設する間。KikanSection の Kotei）。
-- 出している間は、人数の欄をその分だけ低くして、同じ列の下に置く（タブの配置では 1 つ目のタブ。もう一度挑むで戻った
-- ロビーでも出るので、欄は縮めない）。タブの配置で中止の後だけは、左に常設し、欄の枠を右へ寄せて縮める
-- （どのタブでも理由と帰還の入口が見えるように。#190。その間はサーバーが出撃を断る）
function SentakuZenmen.wakuOf(kata: Kata, kikan: number?, kotei: boolean?): Waku
	local k = math.max(kikan or 0, 0)
	if kata == "Pc" then
		local w, h = SentakuZenmen.PC.width, SentakuZenmen.PC.height
		local main = h - PC_UE * 2 - PC_OBI
		local stageX = PC_HASHI + PC_NINZU + PC_RETSU
		local cX = stageX + PC_STAGE + PC_RETSU
		local cW = w - PC_HASHI - cX
		local hikeiY = PC_UE + PC_CHARACTER + PC_CHARACTER_AIDA
		local ninzu = if k > 0 then math.max(main - k - KIKAN_AIDA, 0) else main
		local tojiru = rect(w - 16 - 44, PC_UE, 44, 44)
		return {
			pages = rect(0, 0, w, h),
			pageScale = 1,
			ninzu = rect(PC_HASHI, PC_UE, PC_NINZU, ninzu),
			stage = rect(stageX, PC_UE, PC_STAGE, main),
			character = rect(cX, PC_UE, cW, PC_CHARACTER),
			hikei = rect(cX, hikeiY, cW, PC_UE + main - hikeiY),
			kikan = rect(PC_HASHI, PC_UE, PC_NINZU, main),
			kikanJosetsu = false,
			tabs = {},
			tojiru = tojiru,
			tokugi = rect(tojiru.x - 8 - 88, PC_UE, 88, 44),
			obi = rect(0, h - PC_OBI, w, PC_OBI),
		}
	end
	local w, h = SentakuZenmen.TAB.width, SentakuZenmen.TAB.height
	local pageW = w - TAB_HASHI * 2
	local stageX = TAB_NINZU + TAB_RETSU
	local tabs: { Rect } = {}
	for index = 1, 3 do
		tabs[index] = rect(TAB_HASHI + (index - 1) * (TAB_HABA + TAB_AIDA), TAB_UE, TAB_HABA, TAB_TAKASA)
	end
	local tojiru = rect(w - 12 - 48, TAB_UE, 48, TAB_TAKASA)
	local pages = rect(TAB_HASHI, TAB_PAGE_UE, pageW, TAB_PAGE_TAKASA)
	local scale = 1
	local josetsu = k > 0 and kotei == true
	local ninzu = TAB_PAGE_TAKASA
	if josetsu then
		scale = (pageW - stageX) / pageW
		pages = rect(
			TAB_HASHI + stageX,
			TAB_PAGE_UE + (TAB_PAGE_TAKASA - TAB_PAGE_TAKASA * scale) / 2,
			pageW,
			TAB_PAGE_TAKASA
		)
	elseif k > 0 then
		ninzu = math.max(TAB_PAGE_TAKASA - k - KIKAN_AIDA, 0)
	end
	return {
		pages = pages,
		pageScale = scale,
		ninzu = rect(0, 0, TAB_NINZU, ninzu),
		stage = rect(stageX, 0, pageW - stageX, TAB_PAGE_TAKASA),
		character = rect(0, 0, pageW, TAB_PAGE_TAKASA),
		hikei = rect(0, 0, pageW, TAB_PAGE_TAKASA),
		kikan = rect(TAB_HASHI, TAB_PAGE_UE, TAB_NINZU, TAB_PAGE_TAKASA),
		kikanJosetsu = josetsu,
		tabs = tabs,
		tojiru = tojiru,
		tokugi = rect(tojiru.x - 8 - 64, TAB_UE, 64, TAB_TAKASA),
		obi = rect(0, h - TAB_OBI, w, TAB_OBI),
	}
end

-- ストーリーとステージの欄の中の置き場所（欄の左上から）。高さ 0 の部品は出さない
export type StageUchi = {
	-- リーダーでない人への 1 行と、保存の失敗の 1 行
	note: Rect,
	stories: Rect,
	-- ステージの札を並べる範囲
	fuda: Rect,
	-- 開発確認用（試験用ステージ）の行
	shiken: Rect,
}

-- note は 1 行を出すか、shiken は開発確認用の行を出すか
function SentakuZenmen.stageUchiOf(kata: Kata, width: number, height: number, note: boolean, shiken: boolean): StageUchi
	local pc = kata == "Pc"
	local y = SentakuZenmen.MIDASHI[kata] + (if pc then 0 else 4)
	local noteRect = rect(0, y, width, if note then 20 else 0)
	if note then
		y += if pc then 22 else 20
	end
	local storyTakasa = if pc then 52 else 44
	local stories = rect(0, y, width, storyTakasa)
	y += storyTakasa + (if pc then 12 else 8)
	local bottom = height
	local shikenRect = rect(0, height, width, 0)
	if shiken then
		shikenRect = rect(0, height - 44, width, 44)
		bottom = height - 44 - (if pc then 8 else 6)
	end
	return {
		note = noteRect,
		stories = stories,
		fuda = rect(0, y, width, math.max(bottom - y, 0)),
		shiken = shikenRect,
	}
end

-- ステージの札の置き場所（札を並べる範囲の左上から）。送る並べ方では、送る中身の大きさ（canvas）が範囲より大きい
export type Fuda = {
	narabi: Narabi,
	rects: { Rect },
	canvasWidth: number,
	canvasHeight: number,
}

-- 送る並べ方の、札の高さ（縦送り）と幅（横送り）、範囲のふちにあける幅（選んだ札の太い枠が切れないように）
local OKURI_TATE_TAKASA = 158
local OKURI_YOKO_HABA = 196
local OKURI_FUCHI = 4
-- 縦送りのスクロールバーの分
local OKURI_BAR = 8

-- 札に出すステージの ID（#159 の PM判断 2026-11-17 22:58）。fudaId・fudaClan は札のステージとそのストーリー、maisu はその
-- ストーリーの札の枚数、sentaku は選んでいるステージ。ストーリーの札が 1 枚だけで、選んでいるのが同じストーリーの試験用
-- ステージ（開発確認用の行。Studio だけ）なら、札の名前を選んだ試験用ステージに替える（選んだものと違う名前を大きく出したままに
-- しない）。それ以外は札のステージのまま。替えている間も、札を押して選ぶのは札のステージ
function SentakuZenmen.fudaHyojiOf(
	fudaId: string,
	fudaClan: string,
	maisu: number,
	sentaku: { id: string, clan: string, shiken: boolean? }?
): string
	if maisu == 1 and sentaku and sentaku.shiken == true and sentaku.clan == fudaClan then
		return sentaku.id
	end
	return fudaId
end

-- ステージの絵を 1 枚ずつ送って見せる札（#159）の置き場所（札を並べる範囲の左上から）。絵は 16:9 のまま、切らずに見せる
export type Meguri = {
	-- 札の全体
	fuda: Rect,
	-- 絵と、名前の帯
	gazo: Rect,
	cap: Rect,
	-- 前へ・次へ。絵の左右の端に重ねる（押せる大きさ）
	mae: Rect,
	tsugi: Rect,
	-- 何枚目かの点の行（高さは点の直径）。yoko では左から、それ以外は真ん中に並べる
	ten: Rect,
	-- 絵を左、名前を右に並べる形か（タブの配置）
	yoko: boolean,
}

-- 札の枠と中身の間、絵の下に置く名前の帯の高さ、絵の右に置く名前の帯の幅の下限
local MEGURI_FUCHI = 3
local MEGURI_CAP = 76
local MEGURI_CAP_YOKO = 160
-- 点の直径と、札と点の行の間、絵の端と前へ・次への間、名前の帯の端と点の行の間
local MEGURI_TEN = 8
local MEGURI_TEN_AIDA = 10
local MEGURI_OSU_AIDA = 6
local MEGURI_CAP_HASHI = 14

function SentakuZenmen.meguriOf(kata: Kata, width: number, height: number): Meguri
	local osu = SentakuZenmen.KIJUN_OSU
	local yoko = kata == "Tab"
	local gw: number, gh: number
	local fuda: Rect, cap: Rect, ten: Rect
	if yoko then
		gh = math.max(height - MEGURI_FUCHI * 2, 0)
		gw = math.min(gh * 16 / 9, math.max(width - MEGURI_FUCHI * 3 - MEGURI_CAP_YOKO, 0))
		fuda = rect(0, 0, width, height)
		cap = rect(MEGURI_FUCHI * 2 + gw, MEGURI_FUCHI, math.max(width - gw - MEGURI_FUCHI * 3, 0), gh)
		ten = rect(
			cap.x + MEGURI_CAP_HASHI,
			cap.y + MEGURI_CAP_HASHI,
			math.max(cap.width - MEGURI_CAP_HASHI * 2, 0),
			MEGURI_TEN
		)
	else
		gw = math.max(width - MEGURI_FUCHI * 2, 0)
		gh = math.min(gw * 9 / 16, math.max(height - MEGURI_FUCHI * 2 - MEGURI_CAP - MEGURI_TEN_AIDA - MEGURI_TEN, 0))
		fuda = rect(0, 0, width, gh + MEGURI_CAP + MEGURI_FUCHI * 2)
		cap = rect(MEGURI_FUCHI, MEGURI_FUCHI + gh, gw, MEGURI_CAP)
		ten = rect(0, fuda.height + MEGURI_TEN_AIDA, width, MEGURI_TEN)
	end
	local osuY = MEGURI_FUCHI + (gh - osu) / 2
	return {
		fuda = fuda,
		gazo = rect(MEGURI_FUCHI, MEGURI_FUCHI, gw, gh),
		cap = cap,
		mae = rect(MEGURI_FUCHI + MEGURI_OSU_AIDA, osuY, osu, osu),
		tsugi = rect(MEGURI_FUCHI + gw - MEGURI_OSU_AIDA - osu, osuY, osu, osu),
		ten = ten,
		yoko = yoko,
	}
end

-- 送った先のステージの ID。ids は送って見せるステージの並び、ima は今出しているステージ、muki は正なら次へ、負なら前へ。
-- 端では nil（回り込まない）。並びに無いステージ（窓口で選んだ内部の試験用ステージ）を出している間は、端から入る
function SentakuZenmen.meguriSakiOf(ids: { string }, ima: string?, muki: number): string?
	local index = if ima then table.find(ids, ima) else nil
	if not index then
		return if muki > 0 then ids[1] else ids[#ids]
	end
	return ids[index + (if muki > 0 then 1 else -1)]
end

-- ステージの札 kazu 本を、width × height の範囲に並べる
function SentakuZenmen.fudaOf(kazu: number, kata: Kata, width: number, height: number): Fuda
	local narabi = SentakuZenmen.narabiOf(kazu, kata)
	local aida = if kata == "Pc" then 10 else 8
	local rects: { Rect } = {}
	if kazu <= 0 then
		return { narabi = narabi, rects = rects, canvasWidth = 0, canvasHeight = 0 }
	end
	if narabi.katachi == "OkuriTate" then
		local w = (width - OKURI_FUCHI * 2 - OKURI_BAR - aida) / 2
		for index = 1, kazu do
			local col = (index - 1) % 2
			local row = math.floor((index - 1) / 2)
			rects[index] = rect(
				OKURI_FUCHI + col * (w + aida),
				OKURI_FUCHI + row * (OKURI_TATE_TAKASA + aida),
				w,
				OKURI_TATE_TAKASA
			)
		end
		local rows = narabi.rows
		return {
			narabi = narabi,
			rects = rects,
			canvasWidth = 0,
			canvasHeight = OKURI_FUCHI * 2 + rows * OKURI_TATE_TAKASA + (rows - 1) * aida,
		}
	end
	if narabi.katachi == "OkuriYoko" then
		local h = math.max(height - OKURI_FUCHI * 2 - OKURI_BAR, 0)
		for index = 1, kazu do
			rects[index] = rect(OKURI_FUCHI + (index - 1) * (OKURI_YOKO_HABA + aida), OKURI_FUCHI, OKURI_YOKO_HABA, h)
		end
		return {
			narabi = narabi,
			rects = rects,
			canvasWidth = OKURI_FUCHI * 2 + kazu * OKURI_YOKO_HABA + (kazu - 1) * aida,
			canvasHeight = 0,
		}
	end
	local w = (width - aida * (narabi.cols - 1)) / narabi.cols
	local h = (height - aida * (narabi.rows - 1)) / narabi.rows
	for index = 1, kazu do
		local col = (index - 1) % narabi.cols
		local row = math.floor((index - 1) / narabi.cols)
		rects[index] = rect(col * (w + aida), row * (h + aida), w, h)
	end
	return { narabi = narabi, rects = rects, canvasWidth = 0, canvasHeight = 0 }
end

-- 下の帯の中の置き場所（帯の左上から）
export type Obi = {
	-- キャンセル（3 列だけ）
	cancel: Rect?,
	go: Rect,
	-- 待ちの文。3 列は出撃ボタンの左に右寄せ、タブは選んだ内容の下
	machi: Rect,
	-- 選んだ内容の小さな並び（タブだけ）。待ちの文を出している間は sumNidan の高さへ上げる
	sum: Rect,
	sumNidan: number,
	-- 非公式の表記
	notice: Rect,
}

function SentakuZenmen.obiOf(kata: Kata): Obi
	if kata == "Pc" then
		local w = SentakuZenmen.PC.width
		local go = rect(w - PC_HASHI - 240, 14, 240, 60)
		return {
			cancel = rect(PC_HASHI, 18, 168, 52),
			go = go,
			machi = rect(go.x - 20 - 420, 0, 420, PC_OBI),
			sum = rect(0, 0, 0, 0),
			sumNidan = 0,
			notice = rect(PC_HASHI + 168 + 16, 8, 440, 72),
		}
	end
	local w = SentakuZenmen.TAB.width
	local go = rect(w - 12 - 164, 6, 164, 48)
	return {
		cancel = nil,
		go = go,
		machi = rect(TAB_HASHI, 35, 322, 20),
		sum = rect(TAB_HASHI, 15, 322, 30),
		sumNidan = 3,
		notice = rect(TAB_HASHI + 322 + 8, 0, go.x - 12 - (TAB_HASHI + 322 + 8), TAB_OBI),
	}
end

-- 断りの知らせ（「リーダーだけができます」など）の置き場所（画面の基準の大きさの左上から）。押せる部品に掛けないよう、
-- 下の帯の待ちの文の場所に重ねる（3 列は待ちの文の枠、タブは選んだ内容と待ちの文の枠。出している間だけ待ちの文を隠す）。
-- キャンセル・出撃・非公式の表記・欄・タブ・× には掛からない（#185 の 2026-11-16 の PM判断）
local PC_SHIRASE_UE = 12
local TAB_SHIRASE_UE = 4

function SentakuZenmen.shiraseOf(kata: Kata): Rect
	local obi = SentakuZenmen.wakuOf(kata).obi
	local o = SentakuZenmen.obiOf(kata)
	if kata == "Pc" then
		return rect(obi.x + o.machi.x, obi.y + PC_SHIRASE_UE, o.machi.width, obi.height - PC_SHIRASE_UE * 2)
	end
	return rect(obi.x + o.machi.x, obi.y + TAB_SHIRASE_UE, o.machi.width, obi.height - TAB_SHIRASE_UE * 2)
end

-- 下の帯に出す待ちの文。自分では変えられない待ちだけを出し、次に選ぶものの案内は出さない（本人 2026-11-13）
export type Machi = {
	-- 着いたサーバーが出撃を断っている理由（ShutsugekiIdo.shutsugekiTome）
	tome: string?,
	leader: boolean,
	-- 設定人数まであと何人か（人数の検査が無効なら 0）
	fusoku: number,
	-- 本人のほかに、キャラクターを選んでいないメンバーがいるか
	hokaMisentaku: boolean,
}

SentakuZenmen.LEADER_MACHI = "リーダーの出撃を待つ"

function SentakuZenmen.machiOf(v: Machi): string?
	if v.tome == "TochakuChushi" then
		-- 理由と帰還の入口を常設している（KikanSection）
		return nil
	elseif v.tome then
		return RejectMessage.of(v.tome)
	elseif not v.leader then
		return SentakuZenmen.LEADER_MACHI
	elseif v.fusoku > 0 then
		return NinzuHyoji.machiText(v.fusoku)
	elseif v.hokaMisentaku then
		return RejectMessage.of("MembersNotReady")
	end
	return nil
end

return SentakuZenmen
