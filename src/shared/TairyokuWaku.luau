--!strict
-- 左下の体力と奥義の枠（HUDController の Status）の大きさと中の並びと、地の薄れ方（#178・#182）。Roblox の API は使わない
-- （クライアントの HUDController と配置の計算の TouchLayout が読み、並びの収まりを Lune で確かめる）。
--
-- - #182 の PM判断 2026-10-22 18:46（常時 HUD の引き算）で、枠の左の人物の丸い絵（0a35a4a）と、枠の上の横長の操作の案内を
--   消し、枠を組み直した。顔は秘計の発動の墨帯のカットイン（SumiobiHyoji）にだけ出す
-- - 枠は右下の撃破の表示と左右で対になる墨の帯にする（見本の A「墨斬り」の左下の、右へ薄れる地と上の縁の細線）。地は左を濃く
--   右へ薄れさせ（OBI_USURE）、上の縁に右へ薄れる金属の色の細線を引く。四角い縁取り・角の丸み・右上の斜めの切り込みは使わない
--   （縁と切り込みが重なった飾りを減らし、通常の画面を静かにする）
-- - 高さは右下の撃破の表示の枠（GekihaEnshutsu.WAKU_HEIGHT の 72）とそろえ、画面の下の2つの帯の上端を同じ高さにする
-- - 1行目に体力の長いゲージと数、2行目に奥義の細いゲージとストックの丸。行の箱（ROW_HEIGHT）は上下の余白（WakuTate）の内に
--   置く。見出し（体力・奥義）は左の余白から、ゲージは見出しの右に Kumi あけ、体力の数の欄とストックの丸は右の余白（migi）に
--   右端をそろえ、ゲージは数の欄の左に Retsu あけて止める（#178）
-- - タッチの配置で縮めると、読める下限を下回る見出しと「/ 上限」を出さず、体力の数を下限まで大きくする（hyojiOf。#178）
-- - 枠の上の再出撃の保護の表示も同じ下限を守る。説明の 2 行目を隠し、残りの秒数の文を読める大きさにする（hogoHyojiOf。#178）
-- - 地は数とストックの丸の後ろでも薄れきらない濃さを残す（obiKoisaOf。明るい地面の上でも読めるように）

local BattleStatus = require("./BattleStatus")
local Config = require("./Config")
local HudKankaku = require("./HudKankaku")
local Moji = require("./Moji")

export type Rect = {
	x: number,
	y: number,
	width: number,
	height: number,
}

export type Narabi = {
	-- 1行目（体力）と2行目（奥義）の縦の中心
	row1Y: number,
	row2Y: number,
	-- 見出し（体力・奥義）の左端と欄の幅（今の言語の見出しの幅。midashiWidth）
	midashiX: number,
	midashiWidth: number,
	-- 体力と奥義のゲージの左端と長さ
	gaugeX: number,
	gaugeWidth: number,
	-- 体力の数とストックの丸の右端（枠の右の余白の内）
	migi: number,
}

-- 枠を倍率で縮めたときの中の出し方（hyojiOf）
export type Hyoji = {
	-- 体力の数の文字の大きさと、数の欄の高さ（枠の中のピクセル。倍率を掛ける前）
	suuSize: number,
	suuHeight: number,
	-- 見出し（体力・奥義）と「/ 上限」を出すか
	hojo: boolean,
	-- 体力と奥義のゲージの左端と長さ
	gaugeX: number,
	gaugeWidth: number,
}

-- 再出撃の保護の表示を倍率で縮めたときの中の出し方（hogoHyojiOf）
export type HogoHyoji = {
	-- 1行目（残りの秒数の文）の文字の大きさと、行の縦の位置と高さ（表示の中のピクセル。倍率を掛ける前）
	jikanSize: number,
	jikanY: number,
	jikanHeight: number,
	-- 2行目（外れる条件の説明）を出すか
	kaijo: boolean,
	-- 1行目を短い文（Saishutsugeki.hogoTextOf の tanbun）にするか
	tanbun: boolean,
}

local TairyokuWaku = {}

-- 枠の大きさ（HUDController の PANEL_WIDTH・PANEL_HEIGHT。TouchLayout の STATUS_WIDTH・STATUS_HEIGHT もここを読む）
TairyokuWaku.WIDTH = 460
TairyokuWaku.HEIGHT = 72
-- 行の箱の高さ（見出しと体力の数の欄）と、体力の長いゲージと奥義の細いゲージの太さ
TairyokuWaku.ROW_HEIGHT = 24
TairyokuWaku.HEALTH_BAR_HEIGHT = 20
TairyokuWaku.GAUGE_HEIGHT = 12
-- 見出し（体力・奥義）の文字の大きさ（Ui.TextSize.Small）と、欄の幅の下限（日本語の 2 字ぶん。今の言語の幅は midashiWidth）
TairyokuWaku.MIDASHI_SIZE = 14
TairyokuWaku.MIDASHI_WIDTH = TairyokuWaku.MIDASHI_SIZE * 2
-- 体力の数の欄の幅（「360 / 360」が右の余白の内に入る幅。HUDController の HEALTH_TEXT_WIDTH）
TairyokuWaku.SUU_WIDTH = 96
-- 体力の数の文字の大きさ（HUDController の HEALTH_TEXT_SIZE）
TairyokuWaku.SUU_SIZE = 20
-- ストックの丸の大きさと間（HUDController の PIP_SIZE・PIP_GAP）
TairyokuWaku.MARU = 18
TairyokuWaku.MARU_KAN = 6
-- 地の透明度（左の一番濃い所。前の四角い枠と同じ）と、左から右への薄れ方（UIGradient の Transparency の { 位置, 値 }）。
-- 見本の A は右端で消えるが、体力の数とストックの丸を右の余白にそろえて置くので、右端にも少し残す
TairyokuWaku.OBI_TRANSPARENCY = 0.3
TairyokuWaku.OBI_USURE = { { 0, 0 }, { 0.7, 0.1 }, { 1, 0.7 } }
-- 数とストックの丸の後ろに残す地の濃さの下限（不透明度。obiKoisaOf）
TairyokuWaku.KOISA_MIN = 0.25

-- 再出撃の保護の表示（HUDController の Hogo）。大きさは HUDController の HOGO_WIDTH・HOGO_HEIGHT と同じ値。
-- 1行目の文字（Ui.TextSize.Body）と 2行目の文字（Ui.TextSize.Small）、1行目の行の位置と高さ
TairyokuWaku.HOGO_WIDTH = 300
TairyokuWaku.HOGO_HEIGHT = 46
TairyokuWaku.HOGO_JIKAN_SIZE = 18
TairyokuWaku.HOGO_JIKAN_Y = 3
TairyokuWaku.HOGO_JIKAN_HEIGHT = 22
TairyokuWaku.HOGO_KAIJO_SIZE = 14
-- 1行目の文の幅の見積もり（字の大きさを 1 とする）。漢字 7 字と「 3.0」。「再出撃保護中 3.0秒」と「保護中 3.0秒」
TairyokuWaku.HOGO_NAGABUN_EM = 8.8
TairyokuWaku.HOGO_TANBUN_EM = 5.8

-- 倍率がちょうど読める下限のときに、割り算の誤差で下回るとみなさないための余裕
local YOMERU_GOSA = 1e-6
-- 枠の中の、体力の数とストックの丸の右端（右の余白の内）
local MIGI = TairyokuWaku.WIDTH - HudKankaku.WakuYoko

-- 見出し（体力・奥義）の文字の表のキー
local MIDASHI_KEY = { "Hud.HealthLabel", "Hud.OugiLabel" }

-- 見出しの欄の幅。今の言語の見出しの文の幅（BattleStatus.textWidth の見積もり。長いほう）で、日本語の 2 字ぶん
-- （MIDASHI_WIDTH）より狭くはしない（#392。日本語の並びは今までと同じ。英語の「Ougi」は 2 字ぶんに入らない）。
-- 言語では分けず、文の幅だけを今の言語で測る
function TairyokuWaku.midashiWidth(): number
	local width = TairyokuWaku.MIDASHI_WIDTH
	for _, key in MIDASHI_KEY do
		width = math.max(width, BattleStatus.textWidth(Moji.get(key), TairyokuWaku.MIDASHI_SIZE))
	end
	return width
end

-- 枠の中の並び（見出しの欄は今の言語の幅。ゲージは見出しの右から）
function TairyokuWaku.narabi(): Narabi
	local left = HudKankaku.WakuYoko
	local midashiWidth = TairyokuWaku.midashiWidth()
	local gaugeX = left + midashiWidth + HudKankaku.Kumi
	local half = TairyokuWaku.ROW_HEIGHT / 2
	return {
		row1Y = HudKankaku.WakuTate + half,
		row2Y = TairyokuWaku.HEIGHT - HudKankaku.WakuTate - half,
		midashiX = left,
		midashiWidth = midashiWidth,
		gaugeX = gaugeX,
		gaugeWidth = MIGI - TairyokuWaku.SUU_WIDTH - HudKankaku.Retsu - gaugeX,
		migi = MIGI,
	}
end

-- 枠を倍率 scale で縮めたときの中の出し方（#178 の PM判断 2026-10-20 の文字の下限。枠の大きさと位置は変えない）。
-- 体力の数は縮めた後も読める下限（Config.luau の SmallScreen 節の MinTextSize）を下回らない大きさにする。ただし枠の上と 2 行目に
-- 掛からない大きさまで。見出しと「/ 上限」は下限を下回るなら出さず（ゲージの色と長さで読める）、見出しの分だけゲージを左へ伸ばす
function TairyokuWaku.hyojiOf(scale: number, params: Config.SmallScreenSection?): Hyoji
	local minText = (params or Config.SmallScreen).MinTextSize
	local narabi = TairyokuWaku.narabi()
	local hojo = TairyokuWaku.MIDASHI_SIZE * scale >= minText - YOMERU_GOSA
	local suuMax = 2 * math.min(narabi.row1Y, narabi.row2Y - TairyokuWaku.MARU / 2 - narabi.row1Y)
	local suuSize = math.clamp(math.ceil(minText / scale), TairyokuWaku.SUU_SIZE, suuMax)
	local nobi = if hojo then 0 else narabi.gaugeX - narabi.midashiX
	return {
		suuSize = suuSize,
		suuHeight = math.max(TairyokuWaku.ROW_HEIGHT, suuSize),
		hojo = hojo,
		gaugeX = narabi.gaugeX - nobi,
		gaugeWidth = narabi.gaugeWidth + nobi,
	}
end

-- 再出撃の保護の表示を倍率 scale で縮めたときの中の出し方（#178 の PM判断 2026-11-05 15:45。表示の大きさと位置は変えない）。
-- 残りの秒数の文は縮めた後も読める下限（Config.luau の SmallScreen 節の MinTextSize）を下回らない大きさにする。外れる条件の説明は
-- 下限を下回るなら出さず、文を表示の高さの中央へ寄せる。文が表示の幅に入らなければ短い文にする
function TairyokuWaku.hogoHyojiOf(scale: number, params: Config.SmallScreenSection?): HogoHyoji
	local minText = (params or Config.SmallScreen).MinTextSize
	local kaijo = TairyokuWaku.HOGO_KAIJO_SIZE * scale >= minText - YOMERU_GOSA
	if kaijo then
		return {
			jikanSize = TairyokuWaku.HOGO_JIKAN_SIZE,
			jikanY = TairyokuWaku.HOGO_JIKAN_Y,
			jikanHeight = TairyokuWaku.HOGO_JIKAN_HEIGHT,
			kaijo = true,
			tanbun = false,
		}
	end
	local jikanSize = math.clamp(math.ceil(minText / scale), TairyokuWaku.HOGO_JIKAN_SIZE, TairyokuWaku.HOGO_HEIGHT)
	local haba = TairyokuWaku.HOGO_WIDTH - 2 * HudKankaku.WakuYoko
	return {
		jikanSize = jikanSize,
		jikanY = 0,
		jikanHeight = TairyokuWaku.HOGO_HEIGHT,
		kaijo = false,
		tanbun = TairyokuWaku.HOGO_NAGABUN_EM * jikanSize > haba,
	}
end

-- ストックの丸の並びの幅（丸が maxStock 個）
function TairyokuWaku.stockWidthOf(maxStock: number): number
	return TairyokuWaku.MARU * maxStock + TairyokuWaku.MARU_KAN * math.max(maxStock - 1, 0)
end

-- 枠の左端から x（ピクセル）の所の、地の不透明度（地の透明度と薄れ方を掛けたもの。0 なら透明、1 なら不透明）
function TairyokuWaku.obiKoisaOf(x: number): number
	local t = math.clamp(x / TairyokuWaku.WIDTH, 0, 1)
	local points = TairyokuWaku.OBI_USURE
	local usure = points[#points][2]
	for index = 1, #points - 1 do
		local a, b = points[index], points[index + 1]
		if t <= b[1] then
			local span = b[1] - a[1]
			usure = if span > 0 then a[2] + (b[2] - a[2]) * (t - a[1]) / span else b[2]
			break
		end
	end
	return (1 - TairyokuWaku.OBI_TRANSPARENCY) * (1 - usure)
end

return TairyokuWaku
