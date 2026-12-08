--!strict
-- PC の秘計の枚（HUDController。右下の一群の一番上）の中の並び（#182 の PM判断 2026-10-21 20:52。本人の資料の A「墨斬り」）。
-- Roblox の API は使わない。文の幅は BattleStatus.textWidth の見積もり（全角は文字の大きさ、半角は 0.66 倍）で数える。
--
-- - 名前（NAME_SIZE の太字。白）を主にし、切る入力の表記（KEY_SIZE。使えるときは金）を小さい札（キーの札）にして名前の隣に置く
-- - キーの札と名前が1行に入る表記（キーボードの 1・2・3）は、左にキーの札、右に名前を並べる（Yoko）。入らない表記（ゲームパッドの
--   「十字キー左」など）は、キーの札を上の段、名前を下の段に置く（Tate）。入力の表記は実際の入力の種類に合わせ、十字キーの
--   見本を全部の環境に固定しない
-- - 使用済みの枚は、キーの札に短い「済」の印を出す（使えないので入力の表記の代わり）。札の大きさは「済」でも入力の表記でも
--   同じにし、使用済みになっても並びを動かさない。地と縁を薄くして文字を灰色にし、枚を斜めに切る線は HUDController が出す
--   （色だけに頼らない）
-- - 自分の秘計を使った枚は、資料の A の秘計発動にそろえて、枚を金に光らせて HIKARI_TIME 秒で引き、キーの札の「済」を判子のように
--   広げてから戻す（sumiPopOf。#182 の PM判断 10/22 09:45 の原案比較）。使用済みはすぐ出す決まりのまま、出した瞬間に広げるだけ
-- - スマホの秘計の枚（TouchControlsController。名前だけの大きい枚）の使用済みも、名前の下に同じ短い「済」の印を小さい札で出す
--   （touchSumiOf。#182 の PM判断 10/22 朝に、原案との差として直した）。自分の秘計を使った枚は PC と同じく金に光らせて引き、
--   「済」を判子のように広げてから戻す（sumiPopOf に枚の大きさを渡す。枚の大きさと位置は変えない）
-- - スマホの秘計の枚の中の並び（名前の欄と「済」の札。touchNakamiOf）は、通常の枚では名前を上に大きく、「済」を下の真ん中に置く。
--   タブレットの小さい枚（TouchLayout の hikeiChiisai。#119 の PM判断 2026-10-31）は、同じ上下の並びのまま、名前と「済」の文字と
--   上下の余白を詰める（名前 20・「済」14 ピクセル。読める下限を下回らない）。使用済みの見分け（暗い地・灰色の名前・斜めの線・
--   「済」）は通常の枚と同じ
-- - タッチの配置で操作ボタンを出していない間（画面が小さい人がゲームパッドやキーボードで遊ぶ。#222 の PM判断 2026-12-03）は、
--   操作ボタンの秘計の枚が出ないので、PC の枚（キーの札つき）を、タッチの配置が秘計の枚に空けてある左上の範囲へ、縦横の比を
--   変えずに収めて出す（touchWakuOf。置き場所とほかの部品の避け方は、操作ボタンの枚と同じ TouchLayout の hikei）。縮めた分だけ
--   キーの札と名前の文字を大きくして、実際の画面で読める下限（Config.luau の SmallScreen 節の MinTextSize）を下回らないように
--   する（札と欄の大きさは変えない。haichiOf に文字の大きさを渡す。十字キーの表記が札に入る大きさまでで止めるので、
--   安全な範囲が幅 566・高さ 324 に満たない画面ではキーの札の文字が下限を少し下回る）

local BattleStatus = require("./BattleStatus")
local Config = require("./Config")
local HudKankaku = require("./HudKankaku")
local Moji = require("./Moji")
local MojiOsame = require("./MojiOsame")

export type Rect = {
	x: number,
	y: number,
	width: number,
	height: number,
}

-- Yoko はキーの札と名前を1行に並べる、Tate はキーの札を上、名前を下に置く
export type Kata = "Yoko" | "Tate"

export type Haichi = {
	kata: Kata,
	-- キーの札（入力の表記か「済」）
	key: Rect,
	-- 名前の欄
	name: Rect,
}

local HikeiMai = {}

-- 枚の大きさ（HUDController の HIKEI_WIDTH・HIKEI_HEIGHT と TouchLayout の PC_HIKEI_WIDTH・PC_HIKEI_HEIGHT と同じ値）
HikeiMai.WIDTH = 112
HikeiMai.HEIGHT = 58
-- 名前とキーの札の文字の大きさ（名前は資料の A の約 18px。キーの札は小さい文字の 14px）
HikeiMai.NAME_SIZE = 18
HikeiMai.KEY_SIZE = 14
-- 使用済みの印（文は文字の表の Hud.HikeiSumi。#392）
function HikeiMai.sumiText(): string
	return Moji.get("Hud.HikeiSumi")
end
-- 自分の秘計を使った枚の、「済」の判子を広げる倍率（資料の A の 1.6 倍。枚に収まらなければ収まる倍率まで下げる）と戻す秒数、
-- 枚を金に光らせて引く秒数（資料の A の 0.25 秒）
HikeiMai.SUMI_POP = 1.6
HikeiMai.SUMI_POP_TIME = 0.15
HikeiMai.HIKARI_TIME = 0.25
-- 枚を金に光らせるときの、一番明るいときの地の透明度（PC の枚とスマホの枚で同じ）
HikeiMai.HIKARI_TSUYOSA = 0.2

-- キーの札の高さと、一番狭い幅、文字の左右の余白の合計
local KEY_HEIGHT = 20
local KEY_MIN_WIDTH = 22
local KEY_PADDING = 8
-- 名前の欄の高さ
local NAME_HEIGHT = 24

-- スマホの秘計の枚の「済」の札の文字の大きさの基（縮めない画面での大きさ。前の「使用済み」の文字と同じ）と、枚の名前の欄の
-- 上端と高さと下端（札はこれより下に置く）と、名前の文字の大きさ（Ui.TextSize.Title と同じ値）
HikeiMai.TOUCH_SUMI_SIZE = 18
HikeiMai.TOUCH_NAME_Y = 10
HikeiMai.TOUCH_NAME_HEIGHT = 44
HikeiMai.TOUCH_NAME_BOTTOM = HikeiMai.TOUCH_NAME_Y + HikeiMai.TOUCH_NAME_HEIGHT
HikeiMai.TOUCH_NAME_SIZE = 32
-- スマホの「済」の札の、文字の左右と上下の余白と、枚の下端からの離れ
local TOUCH_SUMI_PADDING_X = 6
local TOUCH_SUMI_PADDING_Y = 2
local TOUCH_SUMI_BOTTOM = 6
-- タブレットの小さい枚（#119 の PM判断 2026-10-31）の名前の文字の大きさ・名前の欄の上端と高さ、「済」の札の文字の大きさの基と
-- 枚の下端からの離れ（実際の画面のピクセル。枚は縮めずに出す）。札の文字の左右と上下の余白は通常の枚と同じ
HikeiMai.CHIISAI_NAME_SIZE = 20
HikeiMai.CHIISAI_NAME_Y = 6
HikeiMai.CHIISAI_NAME_HEIGHT = 24
HikeiMai.CHIISAI_SUMI_SIZE = 14
local CHIISAI_SUMI_BOTTOM = 6

-- スマホの秘計の枚の中の並び（枚の中の位置。枚の UIScale を掛ける前）
export type TouchNakami = {
	-- 名前の欄と文字の大きさ
	name: Rect,
	nameSize: number,
	-- 名前が欄に収まらない時に縮める下限（#424。縮めた画面で読める下限を下回らない大きさ。MojiOsame.yomeruKagenOf。
	-- 欄に入る名前は nameSize のまま）
	nameKagen: number,
	-- 使用済みの「済」の札と文字の大きさ
	sumi: Rect,
	sumiSize: number,
	-- 使用済みの斜めの線の高さ（名前の欄の真ん中）
	senY: number,
}

-- タッチの配置で操作ボタンを出していない間の、PC の枚（キーの札つき）の並べ方
export type TouchWaku = {
	-- 枚の並びを縮める倍率（1 より大きくしない）
	scale: number,
	-- 枚どうしの間（縮める前。縮めた後に、枚の左端がタッチの配置の枚の左端にそろう）
	aida: number,
	-- キーの札と名前の文字の大きさ（縮める前。haichiOf に渡す）
	keySize: number,
	nameSize: number,
}

local function rect(x: number, y: number, width: number, height: number): Rect
	return { x = x, y = y, width = width, height = height }
end

-- タッチの配置で操作ボタンを出していない間に大きくするキーの札の文字の上限。ゲームパッドの表記（「十字キー左」など全角 5 文字）が、
-- 2段の並びの札の幅（WIDTH から左右の HudKankaku.FudaYoko を引いた 96）に入る一番大きい文字
local TOUCH_KEY_MAX = 19

-- タッチの配置で操作ボタンを出していない間の、PC の枚（WIDTH x HEIGHT）の並べ方。slotWidth x slotHeight はタッチの配置が
-- 秘計の枚 1 つに空けてある範囲、pitch は枚の左端から次の枚の左端まで（どれも実際の画面のピクセル。TouchLayout の hikei に
-- 戦闘の画面の倍率を掛けた値）。枚を縦横の比を変えずに範囲へ収め（大きくはしない）、縮めた後の文字が読める下限
-- （Config.luau の SmallScreen 節の MinTextSize）を下回らないよう、キーの札と名前の文字を大きくする。キーの札の文字は
-- 十字キーの表記が札に入る TOUCH_KEY_MAX まで、名前は欄の高さ（NAME_HEIGHT）までで止める。通常の枚（140 x 96）の範囲では
-- 枚の倍率が戦闘の画面の倍率の 1.25 倍なので、キーの札の文字が下限に届くのは戦闘の画面の倍率 0.506（安全な範囲の幅 566・
-- 高さ 324）以上の画面。それより小さい画面（667 x 317 のスマホなど）は、TOUCH_KEY_MAX のまま下限を少し下回る（#222 の ask）
function HikeiMai.touchWakuOf(
	slotWidth: number,
	slotHeight: number,
	pitch: number,
	params: Config.SmallScreenSection?
): TouchWaku
	local p = params or Config.SmallScreen
	local scale = math.min(slotWidth / HikeiMai.WIDTH, slotHeight / HikeiMai.HEIGHT, 1)
	if scale <= 0 then
		scale = 1
	end
	local yomeru = math.ceil(p.MinTextSize / scale)
	return {
		scale = scale,
		aida = math.max(pitch / scale - HikeiMai.WIDTH, 0),
		keySize = math.clamp(yomeru, HikeiMai.KEY_SIZE, TOUCH_KEY_MAX),
		nameSize = math.clamp(yomeru, HikeiMai.NAME_SIZE, NAME_HEIGHT),
	}
end

-- キーの札の幅。入力の表記と「済」の広いほうに余白を足す（使用済みになっても札の幅を変えない）。keySize は文字の大きさ
-- （省くと KEY_SIZE）
function HikeiMai.keyWidthOf(keyText: string, keySize: number?): number
	local size = keySize or HikeiMai.KEY_SIZE
	local text = math.max(BattleStatus.textWidth(keyText, size), BattleStatus.textWidth(HikeiMai.sumiText(), size))
	return math.max(KEY_MIN_WIDTH, text + KEY_PADDING)
end

-- キーの札に出す文。使用済みなら「済」、使えるなら入力の表記
function HikeiMai.keyTextOf(keyText: string, used: boolean): string
	return if used then HikeiMai.sumiText() else keyText
end

-- 自分の秘計を使った枚の「済」の札 key（PC はキーの札、スマホは touchSumiOf の札）を、札の真ん中を要にして広げる倍率。
-- SUMI_POP まで広げ、札が枚（cardWidth x cardHeight。省くと PC の枚の WIDTH x HEIGHT）からはみ出すなら、はみ出さない倍率まで
-- 下げる（ゲームパッドの長い表記の札と、スマホの枚の下に寄せた札も枚の内で広げる）。1 より小さくはしない
function HikeiMai.sumiPopOf(key: Rect, cardWidth: number?, cardHeight: number?): number
	local width, height = cardWidth or HikeiMai.WIDTH, cardHeight or HikeiMai.HEIGHT
	local cx, cy = key.x + key.width / 2, key.y + key.height / 2
	local fitX = if key.width > 0 then math.min(cx, width - cx) * 2 / key.width else HikeiMai.SUMI_POP
	local fitY = if key.height > 0 then math.min(cy, height - cy) * 2 / key.height else HikeiMai.SUMI_POP
	return math.max(1, math.min(HikeiMai.SUMI_POP, fitX, fitY))
end

-- スマホの枚の「済」の札の文の幅（文字の大きさ size）。今の言語の文の幅（BattleStatus.textWidth の見積もり）で、日本語の
-- 1 字ぶん（size）より狭くはせず、枚（cardWidth）の左右の余白（HudKankaku.FudaYoko）の内に収める（#392。日本語の札は
-- 今までと同じ。英語の「Used」は 1 字ぶんに入らない）。言語では分けず、文の幅だけを今の言語で測る
local function sumiHabaOf(size: number, cardWidth: number): number
	local haba = math.max(size, BattleStatus.textWidth(HikeiMai.sumiText(), size))
	return math.max(size, math.min(haba, cardWidth - (HudKankaku.FudaYoko + TOUCH_SUMI_PADDING_X) * 2))
end

-- スマホの秘計の枚（設計の大きさ cardWidth x cardHeight を戦闘の画面の倍率 layoutScale で縮めて出す）の「済」の札の文字の大きさと
-- 範囲（枚の中の位置）。文字は TOUCH_SUMI_SIZE を基に、縮めた画面でも読める下限（Config.luau の SmallScreen 節の MinTextSize）を
-- 下回らない大きさまで上げ、札は枚の下の真ん中に置く（前の「使用済み」の 18px は、一番小さいスマホで約 7px だった）
function HikeiMai.touchSumiOf(cardWidth: number, cardHeight: number, layoutScale: number): (number, Rect)
	local size = HikeiMai.TOUCH_SUMI_SIZE
	if layoutScale > 0 then
		size = math.max(size, math.ceil(Config.SmallScreen.MinTextSize / layoutScale))
	end
	local width = sumiHabaOf(size, cardWidth) + TOUCH_SUMI_PADDING_X * 2
	local height = size + TOUCH_SUMI_PADDING_Y * 2
	return size, rect((cardWidth - width) / 2, cardHeight - TOUCH_SUMI_BOTTOM - height, width, height)
end

-- スマホの秘計の枚（中の大きさ cardWidth x cardHeight を、枚の倍率 cardScale で縮めて出す）の、名前の欄と「済」の札の並び。
-- chiisai（TouchLayout の hikeiChiisai。タブレットの小さい枚）でなければ、名前を上端 TOUCH_NAME_Y から高さ TOUCH_NAME_HEIGHT の
-- 欄に TOUCH_NAME_SIZE で、「済」の札を touchSumiOf で置く（今までの並び）。chiisai なら、名前を CHIISAI_NAME_SIZE で
-- CHIISAI_NAME_Y からの欄に、「済」の札を CHIISAI_SUMI_SIZE を基に（読める下限を下回らない大きさまで上げて）枚の下の真ん中に
-- 置き、上下の余白を詰める。名前の欄の左右の余白は小さい札の余白（HudKankaku.FudaYoko）。
-- nameKagen は、名前が欄に収まらない時だけ字を縮める下限（#424。画面で読める下限を下回らない大きさ。日本語の名前は
-- 欄に入るので nameSize のまま。縮めるのはクライアントの Ui.osameru）
function HikeiMai.touchNakamiOf(cardWidth: number, cardHeight: number, cardScale: number, chiisai: boolean): TouchNakami
	local padX = HudKankaku.FudaYoko
	if not chiisai then
		local sumiSize, sumi = HikeiMai.touchSumiOf(cardWidth, cardHeight, cardScale)
		return {
			name = rect(padX, HikeiMai.TOUCH_NAME_Y, cardWidth - padX * 2, HikeiMai.TOUCH_NAME_HEIGHT),
			nameSize = HikeiMai.TOUCH_NAME_SIZE,
			nameKagen = MojiOsame.yomeruKagenOf(HikeiMai.TOUCH_NAME_SIZE, cardScale),
			sumi = sumi,
			sumiSize = sumiSize,
			senY = HikeiMai.TOUCH_NAME_Y + HikeiMai.TOUCH_NAME_HEIGHT / 2,
		}
	end
	local sumiSize = HikeiMai.CHIISAI_SUMI_SIZE
	if cardScale > 0 then
		sumiSize = math.max(sumiSize, math.ceil(Config.SmallScreen.MinTextSize / cardScale))
	end
	local sumiWidth = sumiHabaOf(sumiSize, cardWidth) + TOUCH_SUMI_PADDING_X * 2
	local sumiHeight = sumiSize + TOUCH_SUMI_PADDING_Y * 2
	return {
		name = rect(padX, HikeiMai.CHIISAI_NAME_Y, cardWidth - padX * 2, HikeiMai.CHIISAI_NAME_HEIGHT),
		nameSize = HikeiMai.CHIISAI_NAME_SIZE,
		nameKagen = MojiOsame.yomeruKagenOf(HikeiMai.CHIISAI_NAME_SIZE, cardScale),
		sumi = rect((cardWidth - sumiWidth) / 2, cardHeight - CHIISAI_SUMI_BOTTOM - sumiHeight, sumiWidth, sumiHeight),
		sumiSize = sumiSize,
		senY = HikeiMai.CHIISAI_NAME_Y + HikeiMai.CHIISAI_NAME_HEIGHT / 2,
	}
end

-- 入力の表記 keyText と名前 nameText の枚の並び。枚の内側の余白は小さい札の余白（HudKankaku.FudaYoko・FudaTate）、
-- キーの札と名前の間は HudKankaku.Kumi（1行）か Dan（2段）。keySize と nameSize は文字の大きさ（省くと KEY_SIZE・NAME_SIZE。
-- touchWakuOf が大きくした文字で並べるときに渡す。札と欄の高さは変えない）
function HikeiMai.haichiOf(keyText: string, nameText: string, keySize: number?, nameSize: number?): Haichi
	local padX, padY = HudKankaku.FudaYoko, HudKankaku.FudaTate
	local keyWidth = HikeiMai.keyWidthOf(keyText, keySize)
	local nameX = padX + keyWidth + HudKankaku.Kumi
	local nameWidth = HikeiMai.WIDTH - padX - nameX
	if BattleStatus.textWidth(nameText, nameSize or HikeiMai.NAME_SIZE) <= nameWidth then
		return {
			kata = "Yoko",
			key = rect(padX, (HikeiMai.HEIGHT - KEY_HEIGHT) / 2, keyWidth, KEY_HEIGHT),
			name = rect(nameX, (HikeiMai.HEIGHT - NAME_HEIGHT) / 2, nameWidth, NAME_HEIGHT),
		}
	end
	local nameY = padY + KEY_HEIGHT + HudKankaku.Dan
	return {
		kata = "Tate",
		key = rect(padX, padY, math.min(keyWidth, HikeiMai.WIDTH - padX * 2), KEY_HEIGHT),
		name = rect(padX, nameY, HikeiMai.WIDTH - padX * 2, NAME_HEIGHT),
	}
end

return HikeiMai
