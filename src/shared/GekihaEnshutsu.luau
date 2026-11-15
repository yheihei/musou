--!strict
-- 撃破の演出の判断（#182）。サーバーが決めた本人の撃破数（Player の Attribute の Gekihasu）の変化から、撃破の表示に添える
-- 加算・連続撃破・節目の飾りと音、節目の大見出しと連続撃破の札の置き場所を決める。Roblox の API は使わない。
-- 表示はクライアントの GekihaHyoji、仮の値は Config.luau の GekihaEnshutsu 節にある。
--
-- - 撃破数の数字はいつも実数をすぐ出す（ここで決めるのは飾りだけ）。増えた分（正の差分）だけを飾りにし、Matome 秒の窓に
--   入った増加を1つの加算にまとめる。1体は小さく広げ（Punch）、2体以上は「+N」のまとまり（MatomeFull 体で MatomePunch と
--   LandingMax まで強める）
-- - 連続撃破は、最後の撃破から RenzokuWindow 秒以内の本人の撃破を続けて数えた、表示だけの勢い。RenzokuDankai の区切りを
--   越えるたびに段階を上げて飾りと音を強め、途切れたら静かに消す。ダメージ・報酬・AI には使わない
-- - 節目は FushimeInterval ごと。FushimeStrong ごとは強め、FushimeMax ごとは最大（千人撃破）。1つの加算でいくつも越えたら
--   一番上の1件だけを出し、同じ節目は二度出さない
-- - 初めて読んだ値・減った値・同期（窓口の SetGekihasu と出撃の初期化。SYNC_ATTRIBUTE）と、止めている間（戦闘のフェーズの外・
--   イベントシーン・リザルト・出撃していない人）の増加は、加算も節目も出さずに基準にする。止めたら、まとめている途中の
--   加算と連続撃破も捨てる（戻ったときに古い祝賀を出さない）。基準にし直したら、続いていた連続撃破は途切れたとして札を消す
--   （同期の印が変わらない減少でも。observe の2つ目の返り値）
-- - 節目は、2026-10-22 15:37 の PM判断から画面の上寄りの墨帯のカットイン（Sumiobi・SumiobiHyoji）に出す。ここの節目の
--   大見出しの置き場所（fushime）は、前の右下の大見出しの置き場所で、画面には使わない。PC は計算を残している（PC の札は
--   撃破の直上の帯に置くので、大見出しの置き場所では動かない）。タッチの配置では求めず（いつも nil）、連続撃破の札もその場所を
--   避けない（#182 の PM判断 2026-10-28 朝。前は札の置き場所を変えないよう計算を残し、撃破の右に置いた大見出しの場所を札が
--   避けたので、空いていても札が知らせの並びの枠へ回った）。前の PC の置き場所の決まりは次のとおり。
--   節目の大見出しは、右下の撃破（と秘計の枚）の上の帯、入らなければ撃破の左に置く。ほかの画面の部品（TouchLayout の PC の
--   部品と、中にいる拠点の固定札・見ている味方部隊の詳細）と間をあけ、置けない画面と警告（isKeikoku）と危機（DaiEnshutsu）の
--   間は撃破の表示の端に縮める（文は連続撃破の札に出す）
-- - PC の右下は、秘計の枚・連続撃破の帯・撃破の合計を近い一群にする（#182 の PM判断 10/21 20:52。本人の資料の A「墨斬り」）。
--   連続撃破の札は撃破の直上に空けた帯（TouchLayout.pcScreensOf の Renzoku）に右端をそろえて置き、3/10/20 の段階で白から金へ、
--   墨の払い・短い朱の斬線・金の飛沫を足す（renzokuMieOf）。タッチの配置は撃破の右に置き、置けない画面（戦況の帯に掛かる
--   主なスマホとタブレット）では知らせの並びの先頭の枠を一時に使う（fudaOkibaOf。#182 の PM判断 2026-10-22 09:45。危機の
--   知らせを先にする決まりは DaiEnshutsu.gekihaWakuOf）
-- - 連続撃破の札の文字と並び（fudaMojiOf・fudaNarabiOf）。資料の A の大量撃破にそろえ、小さい「連続撃破」の見出しの右に、段階
--   ごとに大きくする数を出し、段階が上がったら数だけを 1.5 倍から戻す。札の下に、連続撃破が途切れるまでの窓の残りを金の細線で
--   減らして見せる（nokoriOf）。知らせの並びの先頭の枠も、見出しと数を分けて同じ強弱と動きにし（shiraseNarabiOf。広げた数は
--   枠からはみ出さない倍率まで）、段階が上がったときの払い・朱の斬線・金の飛沫は枠の中に収めて出す（shiraseKazariOf）
-- - 撃破の表示の枠の中の並び（wakuOf・suujiOf）。PC は数字の右に縦書きの「撃破」を寄せ、数字の右端を桁によらず動かさない。
--   タッチの配置は左に横書きの「撃破」（読める大きさ）、数字の左端を動かさない。琥珀の短い斜線は数字の動かない端に添える
-- - 演出の軽減（KEIGEN_ATTRIBUTE。Auto なら Roblox の設定のモーションの軽減）の間は、広げる・動かす・残像・閃光を抑える
--   （数と節目の文は出す）
-- - 節目の音は、祝賀・良報の短い歓声の場面 Fushime（Kanki.luau。#182 の PM判断 2026-10-31 09:24。kankiOf）。歓声の素材が無い間と
--   読み込めていない間だけ、今までの節目の音（otoOf。Config.luau の GekihaEnshutsu 節の Oto の Fushime）を鳴らす。加算の
--   まとまりと連続撃破の段階の音は歓声にしない

local BattleStatus = require("./BattleStatus")
local Config = require("./Config")
local HudKankaku = require("./HudKankaku")
local Kanki = require("./Kanki")
local TouchLayout = require("./TouchLayout")

export type Params = Config.GekihaEnshutsuSection
export type Rect = TouchLayout.Rect
export type Oto = Config.GekihaOto

-- 1つの加算（窓にまとめた増加）
export type Kasan = {
	-- まとめた増加の体数（1以上）
	count: number,
	-- 窓を閉じたときの撃破数
	value: number,
	-- 2体以上のまとまりか（「+N」を出す）
	matome: boolean,
	-- 数字を広げる倍率と、元の大きさへ着地するまでの秒数
	punch: number,
	landing: number,
}

-- 加算を出したときの連続撃破
export type Renzoku = {
	-- 続けて数えた撃破の体数
	count: number,
	-- 段階（RenzokuDankai の区切りをいくつ越えたか。0 は最初の区切りの手前で、札を出さない）
	dankai: number,
	-- この加算で段階が上がったか
	agatta: boolean,
}

-- 越えた節目
export type Fushime = {
	-- 節目の撃破数（FushimeInterval の倍数）
	value: number,
	-- 格。1 は FushimeInterval ごと、2 は FushimeStrong ごと（強め）、3 は FushimeMax ごと（最大）
	kaku: number,
	-- 大見出しの文
	text: string,
	-- 大見出しを出す秒数
	duration: number,
}

-- 窓を閉じたときに出す飾り
export type Flush = {
	kasan: Kasan,
	renzoku: Renzoku,
	-- 越えた節目のうち一番上の1件。越えていなければ nil
	fushime: Fushime?,
}

-- 演出の軽減の決め方。On は軽減する、Off はしない、Auto は Roblox の設定（モーションの軽減）に従う
export type KeigenMode = "On" | "Off" | "Auto"

-- 節目の大見出しの出し方。Midashi は置き場所に大見出しを出す、Hashi は撃破の表示の端に縮める
export type Katachi = "Midashi" | "Hashi"

-- 連続撃破の札の文字の色の段階。Shiro は白、UsuKin は薄い金、Kin は金
export type RenzokuIro = "Shiro" | "UsuKin" | "Kin"

-- 連続撃破の札の見た目（段階ごと）。iro は文字の色、harai は段階が上がったときの墨の払い、shuZan は短い朱の斬線、
-- kinShibuki は金の飛沫
export type RenzokuMie = {
	iro: RenzokuIro,
	harai: boolean,
	shuZan: boolean,
	kinShibuki: boolean,
}

-- 撃破の表示の枠の中の並び（枠の左上からのピクセル。設計の大きさ）
export type Waku = {
	-- 枠の大きさ（設計の大きさのピクセル）と、数字の平常の大きさ・縦の中心・箱の高さ
	width: number,
	height: number,
	countSize: number,
	countY: number,
	countHeight: number,
	-- 「撃破」を縦書きにするか（PC）。タッチの配置は横書き
	tate: boolean,
	-- 「撃破」の文字の大きさと箱
	labelSize: number,
	label: Rect,
	-- 数字の箱の左端と右端。PC は右端、タッチの配置は左端を桁によらず動かさない
	countLeft: number,
	countRight: number,
	-- 琥珀の短い斜線の中心と長さ
	kirikomiX: number,
	kirikomiY: number,
	kirikomiLength: number,
}

-- 数字の文字の大きさと、文の左端と右端（枠の中の位置）
export type Suuji = {
	size: number,
	left: number,
	right: number,
}

-- 節目の大見出しと連続撃破の札の置き場所。PC は安全な範囲のピクセル、タッチの配置は設計の大きさのピクセル。
-- scale は大見出し（FUSHIME_WIDTH x FUSHIME_HEIGHT）と札（RENZOKU_WIDTH x RENZOKU_HEIGHT）に掛ける倍率。
-- 置けなければ nil（大見出しは端に縮め、札は出さない）。大見出しは画面に使わない前の置き場所で、タッチの配置では求めない
-- （いつも nil）
export type Basho = {
	fushime: Rect?,
	fushimeScale: number,
	renzoku: Rect?,
	renzokuScale: number,
}

-- 連続撃破の札に出す中身。連続撃破（renzoku の体数と段階 dankai、途切れる時刻 made）か、端に縮めた節目の文
-- （fushime。renzoku は nil）
export type Fuda = {
	renzoku: number?,
	dankai: number,
	fushime: string?,
	made: number?,
}

-- 札の文字。見出し（「連続撃破」。節目の文では nil）と、大きく出す数（か節目の文）とその大きさと色
export type FudaMoji = {
	midashi: string?,
	suuji: string,
	suujiSize: number,
	iro: RenzokuIro,
}

-- 札の中の並び（札の左上からのピクセル。設計の大きさ）。数と見出しの箱（下端をそろえる。見出しが無ければ nil）と、窓の残りの
-- 細線（長さは一番長いとき）
export type FudaNarabi = {
	suuji: Rect,
	midashi: Rect?,
	nokori: Rect,
}

-- 連続撃破の札を出す場所。Fuda は撃破の表示の札（PC は撃破の直上の帯、タッチの配置は置ける画面だけ撃破の右）、Shirase は
-- 札を置けない画面で一時に使う知らせの並び（右上、ミニマップの左）の先頭の枠（#182 の PM判断 2026-10-22 09:45）
export type FudaOkiba = "Fuda" | "Shirase"

-- 知らせの並びの先頭の枠（HikeiNoticeController の Gekiha）の大きさ。並びの倍率で縮める前のピクセルで、obi は左端の帯の幅
export type ShiraseWaku = {
	width: number,
	height: number,
	obi: number,
}

-- 知らせの並びの枠の中の並び（枠の左上からのピクセル。並びの倍率で縮める前）。見出しと数（か節目の文）の箱（下端をそろえる。
-- 見出しが無ければ nil）と、窓の残りの細線（一番長いとき）と、出し直すときに数を広げる倍率（fudaPopOf を上限に、数の下の
-- 真ん中を要にして左の帯の右から枠の右端と上端までに収まる倍率。1 より小さくしない）
export type ShiraseNarabi = {
	midashi: Rect?,
	suuji: Rect,
	nokori: Rect,
	pop: number,
}

-- 枠の中の点（ピクセル）
export type Ten = {
	x: number,
	y: number,
}

-- 知らせの並びの枠の、段階が上がったときの飾りの置き場所（枠の左上からのピクセル）。墨の払いの帯（左の帯の右から枠の右端まで。
-- 右端を要に伸ばす）、短い朱の斬線の中心（数の真ん中。長さと傾きは札と同じ）、金の飛沫の出る点（数の右）と飛んだ先
-- （SHIRASE_SHIBUKI_MUKI の順）。斬線と飛沫は、枠の中（左の帯の右）に収まらなければ nil（出さない）
export type ShiraseKazari = {
	harai: Rect,
	shu: Ten?,
	shibuki: Ten?,
	shibukiSaki: { Ten },
}

-- まとめている途中の加算
type Matome = {
	count: number,
	-- 窓を閉じる時刻
	closesAt: number,
}

-- 続いている連続撃破
type RenzokuState = {
	count: number,
	-- 最後の撃破の時刻
	last: number,
	-- 出した段階
	dankai: number,
}

export type State = {
	params: Params,
	-- 基準の撃破数（最後に読んだ値）。まだ読んでいないか数でなければ nil
	value: number?,
	-- 演出してよいか（戦闘のフェーズの出撃メンバーで、イベントシーンを再生していない）
	active: boolean,
	matome: Matome?,
	renzoku: RenzokuState?,
	-- 出したか越えた一番上の節目。これ以下の節目は出さない
	fushime: number,
}

local GekihaEnshutsu = {}

-- 撃破数を加算でなく同期として読ませる印（Player の Attribute。同期した撃破数）。窓口の SetGekihasu と出撃の初期化が、
-- 撃破数を書いた後に同じ値を書く。クライアントは、印が変わったときと、撃破数が印と同じ値に変わったとき（撃破数と印の
-- どちらが先に届いても）、今の撃破数を飾りを出さずに基準にする
GekihaEnshutsu.SYNC_ATTRIBUTE = "GekihasuDoki"
-- 演出の軽減の決め方（Player の Attribute。On・Off。無ければ Auto）。窓口の SetEnshutsuKeigen が書く
GekihaEnshutsu.KEIGEN_ATTRIBUTE = "EnshutsuKeigen"

GekihaEnshutsu.keigenModes = { "On", "Off", "Auto" } :: { KeigenMode }

-- 撃破数の節目に鳴らす祝賀・良報の短い歓声の場面（Kanki.luau）
GekihaEnshutsu.KANKI_BAMEN = "Fushime" :: Kanki.Bamen

-- 節目の大見出しと連続撃破の札の大きさ（倍率 1 のピクセル。GekihaHyoji の部品と同じ大きさ）
GekihaEnshutsu.FUSHIME_WIDTH = 320
GekihaEnshutsu.FUSHIME_HEIGHT = 80
GekihaEnshutsu.RENZOKU_WIDTH = 168
GekihaEnshutsu.RENZOKU_HEIGHT = 28
-- 大見出しの格ごとの文字の大きさ（100ごと・500ごと・1000ごと）
GekihaEnshutsu.FUSHIME_TEXT_SIZES = { 40, 48, 56 }
-- 連続撃破の札の文字（資料の A「墨斬り」の大量撃破にそろえ、見出しを小さく、数を大きく出す。#182 の PM判断 10/22 09:45 の
-- 原案比較）。「連続撃破」の見出しは項目の名前と同じ大きさ（Ui.TextSize.Small。縮めた画面でも読める下限を下回らない）、数は
-- 段階（3/10/20 体）ごとに資料の A の 20・24・28px、端に縮めた節目の文は数の一番小さい大きさ
GekihaEnshutsu.RENZOKU_MIDASHI = "連続撃破"
GekihaEnshutsu.RENZOKU_MIDASHI_SIZE = 14
GekihaEnshutsu.RENZOKU_SUUJI_SIZES = { 20, 24, 28 }
GekihaEnshutsu.RENZOKU_FUSHIME_SIZE = 20
-- 段階が上がったときに札の数を広げる倍率（資料の A の 1.5 倍から 0.25 秒で戻す。数だけを広げ、札は動かさない）と、
-- 戻すまでの秒数
GekihaEnshutsu.RENZOKU_SUUJI_POP = 1.5
GekihaEnshutsu.RENZOKU_SUUJI_POP_TIME = 0.25
-- 端に縮めた節目の文を札に出すときに、文を少しだけ広げる倍率（数だけを広げる連続撃破より弱く）
GekihaEnshutsu.RENZOKU_FUSHIME_POP = 1.18
-- 段階が上がったときの札の飾り。墨の払いが伸びる秒数と、短い朱の斬線の長さ・太さ・傾き（度）・出しておく秒数
-- （撃破の表示の札 GekihaHyoji と、知らせの並びの枠 HikeiNoticeController で同じ値）
GekihaEnshutsu.RENZOKU_HARAI_TIME = 0.12
GekihaEnshutsu.RENZOKU_SHU_LENGTH = 56
GekihaEnshutsu.RENZOKU_SHU_THICKNESS = 3
GekihaEnshutsu.RENZOKU_SHU_ANGLE = -18
GekihaEnshutsu.RENZOKU_SHU_TIME = 0.3
-- 知らせの並びの枠の金の飛沫の大きさ（菱形の一辺）と飛ぶ向き（ピクセル。拠点制圧の知らせの飛沫と同じ向き）
GekihaEnshutsu.SHIRASE_SHIBUKI_SIZE = 6
GekihaEnshutsu.SHIRASE_SHIBUKI_MUKI = {
	{ x = 30, y = -14 },
	{ x = 46, y = 4 },
	{ x = 20, y = 18 },
} :: { Ten }
-- 知らせの並びの枠の見出しの箱に、測った文字の幅（設計の大きさ）より足す幅。並びは読める下限の倍率（12/14 = 0.857）まで縮め、
-- 縮めた大きさで描く字は1字ごとに幅が整数へ丸まるので、測った幅を倍率で縮めた箱より広くなることがある（10/22 の Studio で
-- 「連続撃破」は 14px で測って 40、0.857 で描いた字の幅が 36、箱が 34 で TextFits が false）。足した幅は数との間（Kumi）の中に
-- 取り、数の左端と見出しの字の位置は変えない
GekihaEnshutsu.SHIRASE_MIDASHI_YOYU = 6
-- 札の窓の残りの細線（資料の A の「窓の残りを金の細線で減らす」）の長さと太さ。数の右端から左へ引き、連続撃破が途切れる
-- まで（RenzokuWindow 秒）で 0 まで縮める
GekihaEnshutsu.RENZOKU_NOKORI_LENGTH = 140
GekihaEnshutsu.RENZOKU_NOKORI_THICKNESS = 2
-- 札の右の余白と、細線の上に空ける高さ
local RENZOKU_PADDING = 10
local RENZOKU_NOKORI_SPACE = 4
-- 知らせの並びの枠の、左の帯の右と枠の右の余白、窓の残りの細線の中心の枠の下端からの高さ（HikeiNoticeController の SEN_BOTTOM と
-- 同じ値）、墨の払いの上下の余白の合計（拠点制圧の知らせの払いと同じ）、金の飛沫の出る点の数の右端からの離れ
local SHIRASE_PADDING = 10
local SHIRASE_NOKORI_BOTTOM = 5
local SHIRASE_HARAI_INSET = 8
local SHIRASE_SHIBUKI_GAP = 6

-- 撃破の表示の枠（設計の大きさ。TouchLayout の GEKIHASU_WIDTH・GEKIHASU_HEIGHT と同じ値）と、数字の文字の大きさ（平常時と、
-- 桁が多くて枠に入らないときに縮める下限。タッチの一番小さい倍率 0.375 でも 12 ピクセル）、数字の縦の中心
GekihaEnshutsu.WAKU_WIDTH = 240
GekihaEnshutsu.WAKU_HEIGHT = 72
GekihaEnshutsu.COUNT_SIZE = 64
GekihaEnshutsu.COUNT_MIN_SIZE = 32
GekihaEnshutsu.COUNT_Y = 36
-- PC の撃破の表示の枠と数字（#182 の本人の指定 2026-11-07。右上で大きく目立たせる。TouchLayout の PC_GEKIHASU_WIDTH・
-- PC_GEKIHASU_HEIGHT と同じ値）。「撃破」は数字の右の朱の印に縦書きで置く
GekihaEnshutsu.PC_WAKU_WIDTH = 280
GekihaEnshutsu.PC_WAKU_HEIGHT = 96
GekihaEnshutsu.PC_COUNT_SIZE = 96
GekihaEnshutsu.PC_COUNT_HEIGHT = 96
GekihaEnshutsu.PC_COUNT_Y = 48
GekihaEnshutsu.PC_LABEL_SIZE = 30
-- 「撃破」の文字の大きさ。PC は数字の右の縦書き（資料の A の 22px）、タッチの配置は数字の左の横書き（実際の画面で読める下限を
-- 下回らない大きさまで上げる。小さい画面は今までの読める横書きを残す）
GekihaEnshutsu.LABEL_TATE_SIZE = 22
GekihaEnshutsu.LABEL_YOKO_SIZE = 20
-- 琥珀の短い斜線の長さ（PC・タッチの配置）と、中心の高さ
-- タッチの配置の数字の箱の高さ（GekihaHyoji の今までの値）
local TOUCH_COUNT_HEIGHT = 64
local KIRIKOMI_TOUCH_LENGTH = 160
local KIRIKOMI_Y = 66
-- PC の琥珀の斜線の長さと中心の高さ、「撃破」の印の幅と高さ
local PC_KIRIKOMI_LENGTH = 168
local PC_KIRIKOMI_Y = 88
local PC_LABEL_WIDTH = 38
local PC_LABEL_HEIGHT = 72
-- 横書きの「撃破」の下端の、枠の下端からの余白
local LABEL_BOTTOM = 6

-- 大見出し（PC）と札（タッチの配置）を縮めて試す倍率（大きい順）
local FUSHIME_SCALES = { 1, 0.85, 0.7 }
local RENZOKU_SCALES = { 1, 0.85 }
-- PC での、ほかの部品との間（ピクセル。HUD の間隔の決まりの撃破の飾りとほかの部品の間）
local PC_GAP = HudKankaku.TonariKazari
-- PC で大見出しを上へずらしてよい上端（画面の高さの割合）。右の帯と、撃破の左
local PC_MIGI_TOP = 0.4
local PC_HIDARI_TOP = 0.5
-- PC の画面の端と右下の撃破の表示の余白（HUD の間隔の決まり。HUDController の MARGIN・TouchLayout の SCREEN_MARGIN も読む）
local SCREEN_MARGIN = HudKankaku.Hashi
-- 再出撃の保護の表示（左下の枠の上に間をあけて出す）。大きさは HUDController の HOGO_WIDTH・HOGO_HEIGHT と同じ値で、
-- 枠との間は HUD の間隔の決まり（HUDController の HOGO_GAP と同じ値）
local HOGO_WIDTH = 300
local HOGO_HEIGHT = 46
local HOGO_GAP = HudKankaku.TsumiHogo
-- ちょうど間をあけて並ぶ部品どうしを、計算の誤差で重なるとみなさないための許し（ピクセル）
local GAP_TOLERANCE = 1e-6

-- 漢数字の 1〜9 と、位（千・百・十）
local KANJI_DIGITS = { "一", "二", "三", "四", "五", "六", "七", "八", "九" }
local KANJI_UNITS = { 1000, 100, 10 }
local KANJI_UNIT_NAMES = { "千", "百", "十" }

local function rect(x: number, y: number, width: number, height: number): Rect
	return { x = x, y = y, width = width, height = height }
end

-- 読んだ値を撃破数にする。数でない値（NaN・無限）と負の値は nil
local function valueOf(raw: unknown): number?
	if type(raw) ~= "number" or raw ~= raw or raw < 0 or raw == math.huge then
		return nil
	end
	return math.floor(raw)
end

-- n 以下で一番大きい step の倍数
local function floorTo(n: number, step: number): number
	return math.floor(n / step) * step
end

-- 撃破数の数字の文
function GekihaEnshutsu.countText(raw: unknown): string
	return tostring(valueOf(raw) or 0)
end

-- 加算のまとまりの文
function GekihaEnshutsu.kasanText(count: number): string
	return `+{count}`
end

-- 連続撃破の札の文
function GekihaEnshutsu.renzokuText(count: number): string
	return `{GekihaEnshutsu.RENZOKU_MIDASHI} {count}`
end

-- 1〜9999 を漢数字にする（千・百・十の位の 1 には「一」を付けない）
local function kanjiOf(n: number): string
	local text = ""
	for index, unit in KANJI_UNITS do
		local digit = (n // unit) % 10
		if digit > 0 then
			text ..= (if digit == 1 then "" else KANJI_DIGITS[digit]) .. KANJI_UNIT_NAMES[index]
		end
	end
	local ones = n % 10
	if ones > 0 then
		text ..= KANJI_DIGITS[ones]
	end
	return text
end

-- 節目の大見出しの文。最大の格（1000ごと）は「千人撃破」「二千人撃破」「一万人撃破」のように漢数字で書き、
-- ほかは「100撃破」のように数字で書く
function GekihaEnshutsu.fushimeText(value: number, kaku: number): string
	if kaku >= 3 and value % 1000 == 0 and value < 100000000 then
		local man = value // 10000
		local sen = (value % 10000) // 1000
		local text = if man > 0 then kanjiOf(man) .. "万" else ""
		if sen > 0 then
			-- 千の位だけなら「千」、万に続くなら「一千」と書く
			text ..= (if sen == 1 and man == 0 then "" else KANJI_DIGITS[sen]) .. "千"
		end
		return text .. "人撃破"
	end
	return `{value}撃破`
end

-- 節目の格。1 は FushimeInterval ごと、2 は FushimeStrong ごと、3 は FushimeMax ごと
function GekihaEnshutsu.kakuOf(value: number, params: Params?): number
	local p = params or Config.GekihaEnshutsu
	if value % p.FushimeMax == 0 then
		return 3
	elseif value % p.FushimeStrong == 0 then
		return 2
	end
	return 1
end

-- 撃破数が from（含めない）から to（含める）まで増えたときに越えた節目のうち、一番上の1件（格の高い順、同じ格なら大きい順）。
-- 越えていなければ nil
function GekihaEnshutsu.fushimeOf(from: number, to: number, params: Params?): Fushime?
	local p = params or Config.GekihaEnshutsu
	for _, step in { p.FushimeMax, p.FushimeStrong, p.FushimeInterval } do
		local top = floorTo(to, step)
		if top > from and top > 0 then
			local kaku = GekihaEnshutsu.kakuOf(top, p)
			return {
				value = top,
				kaku = kaku,
				text = GekihaEnshutsu.fushimeText(top, kaku),
				duration = p.FushimeTime[kaku],
			}
		end
	end
	return nil
end

-- 連続撃破の段階。count 以下の区切り（RenzokuDankai）の数。0 は最初の区切りの手前
function GekihaEnshutsu.dankaiOf(count: number, params: Params?): number
	local p = params or Config.GekihaEnshutsu
	local dankai = 0
	for index, threshold in p.RenzokuDankai do
		if count >= threshold then
			dankai = index
		end
	end
	return dankai
end

-- 連続撃破の段階 dankai の札の見た目（#182 の PM判断 10/21 20:52）。1段階（3体）は白い文字と墨の払い、2段階（10体）は
-- 薄い金の文字に短い朱の斬線を足し、3段階（20体）は金の文字に金の飛沫も足す。段階の手前（0）は札を出さない（白のまま）
function GekihaEnshutsu.renzokuMieOf(dankai: number): RenzokuMie
	return {
		iro = if dankai >= 3 then "Kin" elseif dankai >= 2 then "UsuKin" else "Shiro",
		harai = dankai >= 1,
		shuZan = dankai >= 2,
		kinShibuki = dankai >= 3,
	}
end

-- 札の文（確認用の Attribute と、知らせの並びの枠の文）。節目なら節目の文、連続撃破なら「連続撃破 N」
function GekihaEnshutsu.fudaTextOf(fuda: Fuda): string
	local fushime = fuda.fushime
	if fushime then
		return fushime
	end
	return GekihaEnshutsu.renzokuText(fuda.renzoku or 0)
end

-- 札の文字の色。端に縮めた節目は金、連続撃破は段階の色（renzokuMieOf）
function GekihaEnshutsu.fudaIroOf(fuda: Fuda): RenzokuIro
	if fuda.fushime then
		return "Kin"
	end
	return GekihaEnshutsu.renzokuMieOf(fuda.dankai).iro
end

-- 札の文字（資料の A の大量撃破の連続撃破の帯）。連続撃破は小さい「連続撃破」の見出しと、段階ごとに大きくする数（段階の色）。
-- 端に縮めた節目は見出しを出さず、節目の文を金で出す
function GekihaEnshutsu.fudaMojiOf(fuda: Fuda): FudaMoji
	local fushime = fuda.fushime
	if fushime then
		return { midashi = nil, suuji = fushime, suujiSize = GekihaEnshutsu.RENZOKU_FUSHIME_SIZE, iro = "Kin" }
	end
	local sizes = GekihaEnshutsu.RENZOKU_SUUJI_SIZES
	return {
		midashi = GekihaEnshutsu.RENZOKU_MIDASHI,
		suuji = tostring(fuda.renzoku or 0),
		suujiSize = sizes[math.clamp(fuda.dankai, 1, #sizes)],
		iro = GekihaEnshutsu.fudaIroOf(fuda),
	}
end

-- 札の中の並び。suujiWidth は数（か節目の文）の幅、midashiWidth は見出しの幅（見出しが無ければ nil）。数は札の右の余白の内に
-- 右寄せ、見出しは数の左に HUD の間隔の決まりの Kumi をあけて置き、どちらも細線の上に下端をそろえる（大きさの違う文字の
-- 下をそろえる）。細線は数の右端から左へ RENZOKU_NOKORI_LENGTH 引く
function GekihaEnshutsu.fudaNarabiOf(suujiWidth: number, midashiWidth: number?): FudaNarabi
	local right = GekihaEnshutsu.RENZOKU_WIDTH - RENZOKU_PADDING
	local height = GekihaEnshutsu.RENZOKU_HEIGHT - RENZOKU_NOKORI_SPACE
	local suuji = rect(right - suujiWidth, 0, suujiWidth, height)
	local midashi = if midashiWidth
		then rect(suuji.x - HudKankaku.Kumi - midashiWidth, 0, midashiWidth, height)
		else nil
	local length = GekihaEnshutsu.RENZOKU_NOKORI_LENGTH
	local thickness = GekihaEnshutsu.RENZOKU_NOKORI_THICKNESS
	local nokori = rect(right - length, GekihaEnshutsu.RENZOKU_HEIGHT - thickness, length, thickness)
	return { suuji = suuji, midashi = midashi, nokori = nokori }
end

-- 連続撃破の数（か端に縮めた節目の文）の部品の箱に、測った文字の幅（設計の大きさ）より足す幅。1字ごとに SUUJI_YOYU_JI、
-- ほかに SUUJI_YOYU（箱の端の丸めの分）。知らせの並びの枠とタッチの配置の撃破の表示の札は読める下限の倍率（12/14 = 0.857）
-- まで縮め、縮めた大きさで描く字は1字ごとに幅が整数へ丸まるので、測った幅を倍率で縮めた箱より広くなることがある（10/22 の
-- Studio で並びの倍率 0.857 の「20」は箱 25.7 に字 26、「100」は箱 36 に字 37 で TextFits が false。数は真ん中寄せなので
-- 左右に 0.5 ずつ出る）。丸めは字の数だけ重なるので、足す幅は字数に比例させる（1字は、見込みの一番大きい広がり約 1.43 の
-- 切り上げ。PC の札は縮めないので、広げても字の位置と見え方は変わらない）
GekihaEnshutsu.SUUJI_YOYU_JI = 1.5
GekihaEnshutsu.SUUJI_YOYU = 1

-- 並び（fudaNarabiOf・shiraseNarabiOf）の数の箱 suuji（測った文字の幅）に文 text を出す部品の箱。真ん中と下端は変えず、
-- 左右に同じだけ広げる（数は真ん中寄せなので字の位置は動かない）。並びの数の箱と、それで決める飾りと広げる倍率は測った幅のまま。
-- 部品の Size の Offset は整数で、幅の端数は落ちる（10/22 の Studio で「100」は 42 + 5.5 が 47）ので、幅を整数へ切り上げる。
-- 文字の大きさ size を渡すと、箱の高さが size より低いときは、下端を変えずに上へ size まで広げる（数は下寄せなので字の位置は
-- 動かない）。撃破の表示の札の数の箱は札の高さ 28 − 細線の上の 4 = 24 で、28px の数は TextBounds の高さが 28 になり、
-- 10/22 の Studio で TextFits が false だった（#182 の PM判断 2026-10-22 17:45「字を小さくせず箱の上下余白を最小限直す」）
function GekihaEnshutsu.suujiHakoOf(suuji: Rect, text: string, size: number?): Rect
	local yoyu = GekihaEnshutsu.SUUJI_YOYU_JI * (utf8.len(text) or #text) + GekihaEnshutsu.SUUJI_YOYU
	local width = math.ceil(suuji.width + yoyu)
	local height = math.max(suuji.height, size or 0)
	return rect(suuji.x + (suuji.width - width) / 2, suuji.y + suuji.height - height, width, height)
end

-- 時刻 now の窓の残りの割合（細線の長さの割合）。made は連続撃破が途切れる時刻（無ければ 0）
function GekihaEnshutsu.nokoriOf(made: number?, now: number, params: Params?): number
	local p = params or Config.GekihaEnshutsu
	if not made or p.RenzokuWindow <= 0 then
		return 0
	end
	return math.clamp((made - now) / p.RenzokuWindow, 0, 1)
end

-- 連続撃破の札（端に縮めた節目も）を出す場所。置き場所 basho に札の場所があれば撃破の表示の札、無ければ（タッチの配置の主な
-- スマホとタブレット）知らせの並びの先頭の枠。PC は札の帯をいつも空けているので、いつも撃破の表示の札（PC の配置は変えない）
function GekihaEnshutsu.fudaOkibaOf(basho: Basho): FudaOkiba
	return if basho.renzoku then "Fuda" else "Shirase"
end

-- 札の中身 fuda を出すか（#182 の PM判断 2026-11-15。本人「スマホ表示時の連続撃破数表示やめて欲しい。邪魔だから。」）。sumaho は
-- スマホの小さい画面か（SmallScreen.isSumaho。クライアントの Ui.isSumaho）で、スマホでは「連続撃破 N」を、撃破の表示の札にも
-- 知らせの並びの先頭の枠（fudaOkibaOf の Shirase）にも出さない（置き場所で決めないので、スマホにゲームパッドをつないで札を
-- 置ける配置になっても出さない）。端に縮めた節目の文（fuda.fushime）は今までどおり出す。タブレットと PC は変えない。
-- 連続撃破の数え方・段階・斬線・音（flush・otoOf）はここを通さず、今までどおり
function GekihaEnshutsu.fudaDasuOf(fuda: Fuda, sumaho: boolean): boolean
	return fuda.fushime ~= nil or not sumaho
end

-- 札の中身 fuda を出し直すとき（段階が上がったか節目）に、数（か節目の文）を広げる倍率。連続撃破は資料の A の 1.5 倍、
-- 端に縮めた節目の文は少しだけ（RENZOKU_FUSHIME_POP）
function GekihaEnshutsu.fudaPopOf(fuda: Fuda): number
	return if fuda.fushime then GekihaEnshutsu.RENZOKU_FUSHIME_POP else GekihaEnshutsu.RENZOKU_SUUJI_POP
end

-- 知らせの並びの先頭の枠 waku に札の中身 fuda を出すときの並び（#182 の PM判断 10/22 09:45 の狭い画面の枠を、撃破の表示の札と
-- 同じ強弱にする）。suujiWidth は数（か節目の文）の幅、midashiWidth は見出しの幅（見出しが無ければ nil）。左の帯の右に余白を
-- あけて、小さい見出しの右に HUD の間隔の決まりの Kumi をあけて数を置き（数の左端は桁によらず動かさない）、どちらも枠の高さの
-- 真ん中に一番大きい数（28px）が来る線に下端をそろえる。窓の残りの細線は下の縁の上に、左の余白から右の余白まで引く。
-- 見出しの箱は、並びの倍率で縮めて描いた字の幅の丸めでも字が収まるよう、測った幅に SHIRASE_MIDASHI_YOYU を足す（数との間の中）。
-- 段階が上がったら数だけを fudaPopOf の倍率まで広げるが、数の下の真ん中を要にして枠からはみ出すなら、はみ出さない倍率まで下げる
function GekihaEnshutsu.shiraseNarabiOf(
	waku: ShiraseWaku,
	fuda: Fuda,
	suujiWidth: number,
	midashiWidth: number?
): ShiraseNarabi
	local moji = GekihaEnshutsu.fudaMojiOf(fuda)
	local sizes = GekihaEnshutsu.RENZOKU_SUUJI_SIZES
	local bottom = waku.height / 2 + sizes[#sizes] / 2
	local left = waku.obi + SHIRASE_PADDING
	local x = left
	local midashi: Rect? = nil
	if moji.midashi and midashiWidth then
		local size = GekihaEnshutsu.RENZOKU_MIDASHI_SIZE
		midashi = rect(left, bottom - size, midashiWidth + GekihaEnshutsu.SHIRASE_MIDASHI_YOYU, size)
		x = left + midashiWidth + HudKankaku.Kumi
	end
	local suuji = rect(x, bottom - moji.suujiSize, suujiWidth, moji.suujiSize)
	local thickness = GekihaEnshutsu.RENZOKU_NOKORI_THICKNESS
	local nokori =
		rect(left, waku.height - SHIRASE_NOKORI_BOTTOM - thickness / 2, waku.width - left - SHIRASE_PADDING, thickness)
	local cx = suuji.x + suuji.width / 2
	local pop = GekihaEnshutsu.fudaPopOf(fuda)
	if suuji.width > 0 then
		pop = math.min(pop, (cx - waku.obi) * 2 / suuji.width, (waku.width - cx) * 2 / suuji.width)
	end
	if suuji.height > 0 then
		pop = math.min(pop, bottom / suuji.height)
	end
	return { midashi = midashi, suuji = suuji, nokori = nokori, pop = math.max(1, pop) }
end

-- 点 (x, y) を中心にした幅 halfX*2・高さ halfY*2 の範囲が、枠 waku の中（左の帯の右）に収まるか
local function inShirase(waku: ShiraseWaku, x: number, y: number, halfX: number, halfY: number): boolean
	return x - halfX >= waku.obi and x + halfX <= waku.width and y - halfY >= 0 and y + halfY <= waku.height
end

-- 知らせの並びの先頭の枠 waku の、段階が上がったときの飾りの置き場所（並びは shiraseNarabiOf）。撃破の表示の札の飾り
-- （renzokuMieOf）を枠の中に移し、墨の払いは左の帯の右から枠の右端までの帯、短い朱の斬線は数の真ん中を斜めに切り、金の飛沫は
-- 数の右から飛ばす。斬線と飛沫は、傾けた線と飛んだ菱形が枠の中に収まらなければ出さない（枠の外の操作ボタンやミニマップへ
-- 掛けない）
function GekihaEnshutsu.shiraseKazariOf(waku: ShiraseWaku, narabi: ShiraseNarabi): ShiraseKazari
	local suuji = narabi.suuji
	local harai = rect(waku.obi, SHIRASE_HARAI_INSET / 2, waku.width - waku.obi, waku.height - SHIRASE_HARAI_INSET)
	-- 傾けた斬線を囲む範囲の半分
	local angle = math.rad(GekihaEnshutsu.RENZOKU_SHU_ANGLE)
	local half = GekihaEnshutsu.RENZOKU_SHU_LENGTH / 2
	local thick = GekihaEnshutsu.RENZOKU_SHU_THICKNESS / 2
	local shuHalfX = half * math.abs(math.cos(angle)) + thick * math.abs(math.sin(angle))
	local shuHalfY = half * math.abs(math.sin(angle)) + thick * math.abs(math.cos(angle))
	local shuX, shuY = suuji.x + suuji.width / 2, suuji.y + suuji.height / 2
	local shu: Ten? = if inShirase(waku, shuX, shuY, shuHalfX, shuHalfY) then { x = shuX, y = shuY } else nil
	-- 45 度に傾けた菱形を囲む範囲の半分
	local dot = GekihaEnshutsu.SHIRASE_SHIBUKI_SIZE * math.sqrt(2) / 2
	local origin = { x = suuji.x + suuji.width + SHIRASE_SHIBUKI_GAP, y = suuji.y + suuji.height / 2 }
	local saki: { Ten } = {}
	local fits = inShirase(waku, origin.x, origin.y, dot, dot)
	for _, muki in GekihaEnshutsu.SHIRASE_SHIBUKI_MUKI do
		local to = { x = origin.x + muki.x, y = origin.y + muki.y }
		fits = fits and inShirase(waku, to.x, to.y, dot, dot)
		table.insert(saki, to)
	end
	return {
		harai = harai,
		shu = shu,
		shibuki = if fits then origin else nil,
		shibukiSaki = if fits then saki else {},
	}
end

-- 撃破の表示の枠の中の並び。touch はタッチの配置か、touchScale はその倍率（横書きの「撃破」を読める大きさにする）。
-- PC は数字の右に縦書きの「撃破」を、数字の右端から HUD の間隔の決まりの Kumi だけあけて寄せる（数字と見出しを1つのまとまりに
-- 見せる）。琥珀の短い斜線は、数字の動かない端（PC は右端）から伸ばす
function GekihaEnshutsu.wakuOf(touch: boolean, touchScale: number?): Waku
	local width, height = GekihaEnshutsu.WAKU_WIDTH, GekihaEnshutsu.WAKU_HEIGHT
	if touch then
		local scale = touchScale or 1
		local size = math.max(
			GekihaEnshutsu.LABEL_YOKO_SIZE,
			math.ceil(Config.SmallScreen.MinTextSize / (if scale > 0 then scale else 1))
		)
		local labelWidth = size * 2 + 4
		return {
			tate = false,
			width = width,
			height = height,
			countSize = GekihaEnshutsu.COUNT_SIZE,
			countY = GekihaEnshutsu.COUNT_Y,
			countHeight = TOUCH_COUNT_HEIGHT,
			labelSize = size,
			label = rect(0, height - LABEL_BOTTOM - (size + 4), labelWidth, size + 4),
			countLeft = labelWidth + HudKankaku.Kumi,
			countRight = width,
			kirikomiX = labelWidth + 4 + KIRIKOMI_TOUCH_LENGTH / 2,
			kirikomiY = KIRIKOMI_Y,
			kirikomiLength = KIRIKOMI_TOUCH_LENGTH,
		}
	end
	local pcWidth = GekihaEnshutsu.PC_WAKU_WIDTH
	local labelX = pcWidth - PC_LABEL_WIDTH
	local countRight = labelX - HudKankaku.Kumi
	return {
		tate = true,
		width = pcWidth,
		height = GekihaEnshutsu.PC_WAKU_HEIGHT,
		countSize = GekihaEnshutsu.PC_COUNT_SIZE,
		countY = GekihaEnshutsu.PC_COUNT_Y,
		countHeight = GekihaEnshutsu.PC_COUNT_HEIGHT,
		labelSize = GekihaEnshutsu.PC_LABEL_SIZE,
		label = rect(labelX, GekihaEnshutsu.PC_COUNT_Y - PC_LABEL_HEIGHT / 2, PC_LABEL_WIDTH, PC_LABEL_HEIGHT),
		countLeft = 0,
		countRight = countRight,
		kirikomiX = countRight - PC_KIRIKOMI_LENGTH / 2,
		kirikomiY = PC_KIRIKOMI_Y,
		kirikomiLength = PC_KIRIKOMI_LENGTH,
	}
end

-- 撃破数の文 text の文字の大きさと、文の左端と右端。measure(文, 文字の大きさ) は文の幅（クライアントは TextService で測る）。
-- 平常は COUNT_SIZE で、数字の箱に入らない桁数では入る大きさまで（COUNT_MIN_SIZE まで）小さくする。PC は右端、タッチの配置は
-- 左端を、桁によらず枠の同じ位置にする（桁が増えても枠と基準の位置を跳ねさせない）
function GekihaEnshutsu.suujiOf(text: string, waku: Waku, measure: (string, number) -> number): Suuji
	local box = waku.countRight - waku.countLeft
	local size = waku.countSize
	local full = measure(text, size)
	if full > box and full > 0 then
		size = math.max(GekihaEnshutsu.COUNT_MIN_SIZE, math.floor(size * box / full))
	end
	local width = math.min(measure(text, size), box)
	if waku.tate then
		return { size = size, left = waku.countRight - width, right = waku.countRight }
	end
	return { size = size, left = waku.countLeft, right = waku.countLeft + width }
end

-- count 体をまとめた加算。1体は Punch と LandingMin、2体以上はまとまりで、MatomeFull 体まで MatomePunch と LandingMax へ伸ばす
function GekihaEnshutsu.kasanOf(count: number, value: number, params: Params?): Kasan
	local p = params or Config.GekihaEnshutsu
	if count <= 1 then
		return { count = count, value = value, matome = false, punch = p.Punch, landing = p.LandingMin }
	end
	local t = math.clamp((count - 1) / math.max(p.MatomeFull - 1, 1), 0, 1)
	return {
		count = count,
		value = value,
		matome = true,
		punch = p.Punch + (p.MatomePunch - p.Punch) * t,
		landing = p.LandingMin + (p.LandingMax - p.LandingMin) * t,
	}
end

-- 演出の判断の状態を作る。まだ撃破数を読んでおらず、止めている
function GekihaEnshutsu.new(params: Params?): State
	return {
		params = params or Config.GekihaEnshutsu,
		value = nil,
		active = false,
		matome = nil,
		renzoku = nil,
		fushime = 0,
	}
end

-- 撃破数 raw を飾りを出さずに基準にする。まとめている途中の加算と連続撃破は捨て、raw 以下の節目は越えたことにする
function GekihaEnshutsu.sync(state: State, raw: unknown)
	local value = valueOf(raw)
	state.value = value
	state.matome = nil
	state.renzoku = nil
	state.fushime = if value then floorTo(value, state.params.FushimeInterval) else 0
end

-- 演出してよいかを切り替える。切り替えたら、今の撃破数 raw を基準にする（止めるときは途中の加算と連続撃破を捨て、
-- 戻ったときは止めている間に増えた分と越えた節目を出さない）
function GekihaEnshutsu.setActive(state: State, active: boolean, raw: unknown)
	if state.active == active then
		return
	end
	state.active = active
	GekihaEnshutsu.sync(state, raw)
end

-- 時刻 now（秒）に撃破数 raw を読む。増えていれば加算の窓に入れ、連続撃破を数える。新しく窓を開けたら、窓を閉じる時刻
-- （この時刻に flush を呼ぶ）を返す。初めて読んだ値・減った値・数でない値・同期の印 syncRaw（SYNC_ATTRIBUTE の値）と
-- 同じ値と、止めている間は基準にするだけ。
-- 2つ目は、続いていた連続撃破がこの読みで途切れたか（札を静かに消す）。基準にし直したとき（同期の印が変わらない減少。
-- 出撃の印 0 のままの窓口の SetGekihasu 0 など）と、最後の撃破から RenzokuWindow 秒を過ぎてから増えたとき（途切れたかの
-- 確かめ expire より先に届いた撃破）は、expire が前の連続撃破を見なくなるので、ここで途切れたと返す
function GekihaEnshutsu.observe(state: State, raw: unknown, now: number, syncRaw: unknown?): (number?, boolean)
	local value = valueOf(raw)
	local base = state.value
	local synced = value ~= nil and value ~= base and valueOf(syncRaw) == value
	if value == nil or base == nil or value < base or synced or not state.active then
		local kireta = state.renzoku ~= nil
		GekihaEnshutsu.sync(state, raw)
		return nil, kireta
	end
	if value == base then
		return nil, false
	end
	local p = state.params
	local delta = value - base
	state.value = value
	local renzoku = state.renzoku
	local kireta = false
	if renzoku and now - renzoku.last <= p.RenzokuWindow then
		renzoku.count += delta
		renzoku.last = now
	else
		kireta = renzoku ~= nil
		state.renzoku = { count = delta, last = now, dankai = 0 }
	end
	local matome = state.matome
	if matome then
		matome.count += delta
		return nil, kireta
	end
	local closesAt = now + p.Matome
	state.matome = { count = delta, closesAt = closesAt }
	return closesAt, kireta
end

-- 加算の窓を閉じて、出す飾りを返す。窓が無いか止めていれば nil
function GekihaEnshutsu.flush(state: State): Flush?
	local matome = state.matome
	local value = state.value
	state.matome = nil
	if not matome or not value or not state.active then
		return nil
	end
	local p = state.params
	local renzokuState = state.renzoku
	local renzoku: Renzoku = { count = matome.count, dankai = 0, agatta = false }
	if renzokuState then
		local dankai = GekihaEnshutsu.dankaiOf(renzokuState.count, p)
		renzoku = { count = renzokuState.count, dankai = dankai, agatta = dankai > renzokuState.dankai }
		renzokuState.dankai = math.max(renzokuState.dankai, dankai)
	end
	local fushime = GekihaEnshutsu.fushimeOf(state.fushime, value, p)
	state.fushime = math.max(state.fushime, floorTo(value, p.FushimeInterval))
	return {
		kasan = GekihaEnshutsu.kasanOf(matome.count, value, p),
		renzoku = renzoku,
		fushime = fushime,
	}
end

-- 連続撃破が途切れる時刻（最後の撃破から RenzokuWindow 秒）。続いていなければ nil
function GekihaEnshutsu.renzokuDeadline(state: State): number?
	local renzoku = state.renzoku
	return if renzoku then renzoku.last + state.params.RenzokuWindow else nil
end

-- 時刻 now に連続撃破が途切れていれば片付けて true（札を静かに消す）
function GekihaEnshutsu.expire(state: State, now: number): boolean
	local renzoku = state.renzoku
	if renzoku and now - renzoku.last > state.params.RenzokuWindow then
		state.renzoku = nil
		return true
	end
	return false
end

-- 窓口に渡された文字列（on・off・auto。大文字と小文字は問わない）を演出の軽減の決め方にする。どれでもなければ nil
function GekihaEnshutsu.parseKeigenMode(text: unknown): KeigenMode?
	if type(text) ~= "string" then
		return nil
	end
	local lower = string.lower(text)
	for _, mode in GekihaEnshutsu.keigenModes do
		if string.lower(mode) == lower then
			return mode
		end
	end
	return nil
end

-- Attribute の値を演出の軽減の決め方にする。On と Off 以外（無いときを含む）は Auto
function GekihaEnshutsu.keigenModeOf(value: unknown): KeigenMode
	if value == "On" or value == "Off" then
		return value :: KeigenMode
	end
	return "Auto"
end

-- 演出を軽減するか。Attribute の値 value が On なら軽減し、Off ならしない。Auto なら reducedMotion（Roblox の設定の
-- モーションの軽減。GuiService.ReducedMotionEnabled）に従う
function GekihaEnshutsu.isKeigen(value: unknown, reducedMotion: boolean): boolean
	local mode = GekihaEnshutsu.keigenModeOf(value)
	if mode == "On" then
		return true
	elseif mode == "Off" then
		return false
	end
	return reducedMotion
end

-- 警告の間か（節目の大見出しを端に縮める）。今は画面上部の戦況で残り時間を危険の赤で出している間
-- （BattleStatus.remainingEmphasis が Danger）。remaining は戦闘の残り時間（秒）。戦闘の外は nil。
-- 兵力 0 の赤は戦闘の間ずっと続くことがあるので含めない。本陣の危機の警告は、まだ画面に無い
function GekihaEnshutsu.isKeikoku(remaining: number?): boolean
	return BattleStatus.remainingEmphasis(remaining) == "Danger"
end

-- 節目の大見出しの出し方。警告の間と、置き場所が無い画面では端に縮める
function GekihaEnshutsu.katachiOf(keikoku: boolean, placed: boolean): Katachi
	return if keikoku or not placed then "Hashi" else "Midashi"
end

-- 窓の飾りに添える撃破の音と、節目の音か。節目があれば格の音（OtoMax 音まで）、なければ段階が上がったときの段階の音、
-- それもなければ OtoMatome 体以上のまとまりの音。どれでもなければ鳴らさない（1〜2体は命中の音に任せる）
function GekihaEnshutsu.otoOf(flush: Flush, params: Params?): ({ Oto }, boolean)
	local p = params or Config.GekihaEnshutsu
	local fushime = flush.fushime
	if fushime then
		local list = p.Oto.Fushime[math.clamp(fushime.kaku, 1, #p.Oto.Fushime)] or {}
		return table.move(list, 1, math.min(#list, p.OtoMax), 1, {}), true
	end
	local renzoku = flush.renzoku
	if renzoku.agatta and renzoku.dankai > 0 and #p.Oto.Dankai > 0 then
		return { p.Oto.Dankai[math.min(renzoku.dankai, #p.Oto.Dankai)] }, false
	end
	if flush.kasan.count >= p.OtoMatome then
		return { p.Oto.Matome }, false
	end
	return {}, false
end

-- 窓の飾りに添える祝賀・良報の短い歓声の場面。節目を越えた窓（一度にいくつ越えても一番上の1件だけの窓1つ）は KANKI_BAMEN、
-- ほかは nil（加算のまとまりと連続撃破の段階は歓声にしない）。歓声を鳴らせなかった（素材が無いか読み込めていない）ときは、
-- 呼ぶ側が otoOf の今までの節目の音を鳴らす
function GekihaEnshutsu.kankiOf(flush: Flush): Kanki.Bamen?
	return if flush.fushime then GekihaEnshutsu.KANKI_BAMEN else nil
end

-- 撃破の音を今鳴らしてよいか。節目の音はいつも鳴らす（鳴っているほかの撃破の音を止めて空ける）。ほかの音は、空き（free）が
-- あり、前に鳴らした時刻 lastAt から OtoInterval 秒以上たっていれば鳴らす
function GekihaEnshutsu.otoKyoka(lastAt: number?, now: number, free: number, fushime: boolean, params: Params?): boolean
	if fushime then
		return true
	end
	local p = params or Config.GekihaEnshutsu
	if free <= 0 then
		return false
	end
	return lastAt == nil or now - lastAt >= p.OtoInterval
end

-- r が画面（幅 width、高さ height。左右と下は edge の内）に収まり、obstacles のどれとも gap 以上あいているか
local function fits(r: Rect, width: number, height: number, edge: number, obstacles: { Rect }, gap: number): boolean
	if r.x < edge or r.y < 0 or r.x + r.width > width - edge or r.y + r.height > height - edge then
		return false
	end
	for _, obstacle in obstacles do
		if TouchLayout.overlaps(r, obstacle, gap - GAP_TOLERANCE) then
			return false
		end
	end
	return true
end

-- 横の範囲が x から x + w の、高さ h の四角を置ける一番下の位置。上端 preferred に置けなければ、横の範囲に掛かる部品の
-- すぐ上（部品の上端から gap と h だけ上）へずらして試す。上端は minY より上にしない。置けなければ nil
local function columnSlot(
	x: number,
	w: number,
	h: number,
	preferred: number,
	minY: number,
	width: number,
	height: number,
	edge: number,
	obstacles: { Rect },
	gap: number
): Rect?
	local ys = { preferred }
	for _, obstacle in obstacles do
		if obstacle.x < x + w + gap and x < obstacle.x + obstacle.width + gap then
			local y = obstacle.y - gap - h
			if y < preferred and y >= minY then
				table.insert(ys, y)
			end
		end
	end
	table.sort(ys, function(a, b)
		return a > b
	end)
	for _, y in ys do
		local candidate = rect(x, y, w, h)
		if fits(candidate, width, height, edge, obstacles, gap) then
			return candidate
		end
	end
	return nil
end

-- r を高さ lift だけ上へ寄せた範囲
local function lifted(r: Rect, lift: number): Rect
	return rect(r.x, r.y - lift, r.width, r.height)
end

-- 再出撃の保護の表示の範囲。左下の体力と奥義ゲージの枠（status）の上に出す
local function hogoOf(status: Rect): Rect
	return rect(status.x, status.y - HOGO_GAP - HOGO_HEIGHT, HOGO_WIDTH, HOGO_HEIGHT)
end

-- PC の窓で、大見出しが避ける部品。PC の部品（TouchLayout.pcScreensOf。右下の一群の連続撃破の帯も）、見ている味方部隊の詳細、
-- 中にいる拠点の固定札。lift が 0 より大きければ（再出撃の保護の間）、保護の表示と、上へ寄せた台詞も避ける。sumaho
-- （SmallScreen.isSumaho。スマホの小さい画面）なら、出さない詳細は避けない（#119 の PM判断 2026-10-24 13:41）。
-- タブレット（SmallScreen.isTablet）は詳細を出さなくても渡さず、今までどおり詳細の範囲を避ける（消した詳細の空白を大見出しで
-- 埋めない。#119 の PM判断 2026-10-31）
function GekihaEnshutsu.pcObstaclesOf(
	width: number,
	height: number,
	hikeiCount: number,
	lift: number?,
	sumaho: boolean?,
	topbar: TouchLayout.Topbar?
): { Rect }
	local screens = TouchLayout.pcScreensOf(width, height, hikeiCount, topbar)
	local obstacles: { Rect } = {}
	for _, screen in screens do
		table.insert(obstacles, screen)
	end
	local up = lift or 0
	if up > 0 then
		table.insert(obstacles, hogoOf(screens.Status))
		table.insert(obstacles, lifted(screens.Serifu, up))
	end
	local shosai = TouchLayout.pcButaiShosaiOf(width, height, hikeiCount, sumaho)
	if shosai then
		table.insert(obstacles, shosai)
	end
	local kotei = TouchLayout.pcKoteiFudaOf(width, height, hikeiCount, nil, sumaho)
	if kotei then
		table.insert(obstacles, kotei)
	end
	return obstacles
end

-- PC の窓（安全な範囲の実際の大きさ width x height）での、節目の大見出しと連続撃破の札の置き場所。hikeiCount は右下に出している
-- 秘計の枚の数、lift は再出撃の保護の間に左下の HUD の上の台詞を上へ寄せる高さ（Ui.hudLift。省くと 0）。
-- 札は撃破の直上に空けた帯（TouchLayout.pcScreensOf の Renzoku。撃破の表示と秘計の枚と同じく、いつも空けておく右下の一群）に
-- 右端をそろえて置く。大見出しは右下の一群（秘計の枚を出していればその上端、なければ帯の上端）の上に右端をそろえて置き、
-- 入らなければ撃破の左に置く。大見出しは縮めて試し（0.7 倍まで）、置けなければ nil。sumaho（スマホの小さい画面）なら、
-- 出さない詳細を避けない
function GekihaEnshutsu.pcBashoOf(
	width: number,
	height: number,
	hikeiCount: number,
	lift: number?,
	sumaho: boolean?,
	topbar: TouchLayout.Topbar?
): Basho
	local obstacles = GekihaEnshutsu.pcObstaclesOf(width, height, hikeiCount, lift, sumaho, topbar)
	local screens = TouchLayout.pcScreensOf(width, height, hikeiCount, topbar)
	local obi = screens.Renzoku
	-- 撃破の表示を右上へ移した窓は、右下の空いた場所を大見出しの定位置の基準にする（右上の連続撃破の帯からは決めない）
	local migiue = TouchLayout.pcGekihasuOf(width, height, topbar).migiue
	local gekihasu = if migiue then TouchLayout.pcMigishitaOf(width, height) else screens.Gekihasu
	local edge = Config.SmallScreen.Margin
	local result: Basho = {
		fushime = nil,
		fushimeScale = 1,
		renzoku = rect(
			obi.x + obi.width - GekihaEnshutsu.RENZOKU_WIDTH,
			obi.y,
			GekihaEnshutsu.RENZOKU_WIDTH,
			GekihaEnshutsu.RENZOKU_HEIGHT
		),
		renzokuScale = 1,
	}

	-- 右の一群の上端（秘計の枚を出していればその上端、なければ連続撃破の帯の上端）と、撃破の左の下端。
	-- 下端に置けなければ、掛かる部品（左下の体力の枠など）の上へずらす。真ん中のプレイヤーと近くの敵を隠さないよう、
	-- 右の帯は画面の上から PC_MIGI_TOP、撃破の左は PC_HIDARI_TOP の割合より上へはずらさない
	local hikei = screens.Hikei
	local stackTop = if hikei then hikei.y elseif migiue then gekihasu.y else obi.y
	local leftBottom = gekihasu.y + gekihasu.height
	for _, migi in { true, false } do
		for _, k in FUSHIME_SCALES do
			local w, h = GekihaEnshutsu.FUSHIME_WIDTH * k, GekihaEnshutsu.FUSHIME_HEIGHT * k
			local candidate = if migi
				then columnSlot(
					width - SCREEN_MARGIN - w,
					w,
					h,
					stackTop - PC_GAP - h,
					height * PC_MIGI_TOP,
					width,
					height,
					edge,
					obstacles,
					PC_GAP
				)
				else columnSlot(
					gekihasu.x - PC_GAP - w,
					w,
					h,
					leftBottom - h,
					height * PC_HIDARI_TOP,
					width,
					height,
					edge,
					obstacles,
					PC_GAP
				)
			if candidate then
				result.fushime, result.fushimeScale = candidate, k
				return result
			end
		end
	end
	return result
end

-- タッチの配置で、連続撃破の札が避ける部品（設計の大きさ）。ボタン・秘計の枚・ジャンプボタン（右下の角まで）・ほかの戦闘の
-- 画面の部品・台詞・見ている味方部隊の詳細・中にいる拠点の固定札・移動のサムスティックの範囲。lift が 0 より大きければ
-- （再出撃の保護の間）、保護の表示と上へ寄せた台詞も避ける
function GekihaEnshutsu.touchObstaclesOf(layout: TouchLayout.Layout, lift: number?): { Rect }
	local jump = layout.jump
	local obstacles: { Rect } = {
		layout.attack,
		layout.chargeKogeki,
		layout.guard,
		layout.ougi,
		layout.serifu,
		rect(jump.x, jump.y, layout.width - jump.x, layout.height - jump.y),
		TouchLayout.thumbstickOf(layout.width, layout.height),
	}
	for _, card in layout.hikei do
		table.insert(obstacles, card)
	end
	local screens = TouchLayout.screensOf(layout.width, layout.height, nil, layout.scale)
	-- 秘計の知らせの並びは、左の秘計の枚の大きさで幅が変わる（タブレットの小さい枚。#119 の PM判断 2026-10-31）ので、配置の値を使う
	screens.HikeiNotice = layout.hikeiNotice
	for _, screen in screens do
		table.insert(obstacles, screen)
	end
	local shosai = layout.butaiShosai
	if shosai then
		table.insert(obstacles, shosai)
	end
	local kotei = layout.koteiFuda
	if kotei then
		table.insert(obstacles, kotei)
	end
	local up = lift or 0
	if up > 0 then
		table.insert(obstacles, lifted(layout.serifu, up))
		table.insert(obstacles, hogoOf(screens.Status))
	end
	return obstacles
end

-- タッチの配置で、文字の大きさ textSize の部品に試す倍率（大きい順）。倍率 scales を、実際の画面の文字が読める下限
-- （Config.luau の SmallScreen 節の MinTextSize）を下回らないところまで上げる
local function touchScalesOf(scales: { number }, textSize: number, layoutScale: number): { number }
	local floor = Config.SmallScreen.MinTextSize / (textSize * layoutScale)
	local list: { number } = {}
	for _, k in scales do
		local s = math.max(k, floor)
		if list[#list] ~= s then
			table.insert(list, s)
		end
	end
	return list
end

-- タッチの配置（TouchLayout.compute の結果）での、連続撃破の札の置き場所（設計の大きさ）。lift は再出撃の保護の間に台詞を
-- 上へ寄せる高さ（設計の大きさ。省くと 0）。札は撃破の右（下端をそろえる）に、実際の画面で文字が読める下限を下回らない倍率で、
-- ほかの部品（touchObstaclesOf）と Config.luau の TouchControls 節の Gap 以上あけて置き、置けなければ nil（主なスマホと
-- タブレットは戦況の帯に掛かるので置けない）。節目は墨帯（Sumiobi.touchOkibaOf）に出すので、前の節目の大見出しの置き場所は
-- 求めず（fushime はいつも nil）、札もその場所を避けない（#182 の PM判断 2026-10-28 朝）
function GekihaEnshutsu.touchBashoOf(layout: TouchLayout.Layout, lift: number?): Basho
	local p = Config.TouchControls
	local gap = p.Gap
	local obstacles = GekihaEnshutsu.touchObstaclesOf(layout, lift)
	local gekihasu = TouchLayout.screensOf(layout.width, layout.height, nil, layout.scale).Gekihasu
	local result: Basho = { fushime = nil, fushimeScale = 1, renzoku = nil, renzokuScale = 1 }
	for _, k in touchScalesOf(RENZOKU_SCALES, GekihaEnshutsu.RENZOKU_MIDASHI_SIZE, layout.scale) do
		local w, h = GekihaEnshutsu.RENZOKU_WIDTH * k, GekihaEnshutsu.RENZOKU_HEIGHT * k
		local candidate = rect(gekihasu.x + gekihasu.width + gap, gekihasu.y + gekihasu.height - h, w, h)
		if fits(candidate, layout.width, layout.height, p.Margin, obstacles, gap) then
			result.renzoku, result.renzokuScale = candidate, k
			break
		end
	end
	return result
end

return GekihaEnshutsu
