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

local BattleStatus = require("./BattleStatus")
local Config = require("./Config")
local HudKankaku = require("./HudKankaku")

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
-- 使用済みの印
HikeiMai.SUMI_TEXT = "済"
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

-- スマホの秘計の枚の「済」の札の文字の大きさの基（縮めない画面での大きさ。前の「使用済み」の文字と同じ）と、枚の名前の欄の下端
-- （TouchControlsController の HIKEI_NAME_Y + HIKEI_NAME_HEIGHT。札はこれより下に置く）
HikeiMai.TOUCH_SUMI_SIZE = 18
HikeiMai.TOUCH_NAME_BOTTOM = 54
-- スマホの「済」の札の、文字の左右と上下の余白と、枚の下端からの離れ
local TOUCH_SUMI_PADDING_X = 6
local TOUCH_SUMI_PADDING_Y = 2
local TOUCH_SUMI_BOTTOM = 6

local function rect(x: number, y: number, width: number, height: number): Rect
	return { x = x, y = y, width = width, height = height }
end

-- キーの札の幅。入力の表記と「済」の広いほうに余白を足す（使用済みになっても札の幅を変えない）
function HikeiMai.keyWidthOf(keyText: string): number
	local text = math.max(
		BattleStatus.textWidth(keyText, HikeiMai.KEY_SIZE),
		BattleStatus.textWidth(HikeiMai.SUMI_TEXT, HikeiMai.KEY_SIZE)
	)
	return math.max(KEY_MIN_WIDTH, text + KEY_PADDING)
end

-- キーの札に出す文。使用済みなら「済」、使えるなら入力の表記
function HikeiMai.keyTextOf(keyText: string, used: boolean): string
	return if used then HikeiMai.SUMI_TEXT else keyText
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

-- スマホの秘計の枚（設計の大きさ cardWidth x cardHeight を戦闘の画面の倍率 layoutScale で縮めて出す）の「済」の札の文字の大きさと
-- 範囲（枚の中の位置）。文字は TOUCH_SUMI_SIZE を基に、縮めた画面でも読める下限（Config.luau の SmallScreen 節の MinTextSize）を
-- 下回らない大きさまで上げ、札は枚の下の真ん中に置く（前の「使用済み」の 18px は、一番小さいスマホで約 7px だった）
function HikeiMai.touchSumiOf(cardWidth: number, cardHeight: number, layoutScale: number): (number, Rect)
	local size = HikeiMai.TOUCH_SUMI_SIZE
	if layoutScale > 0 then
		size = math.max(size, math.ceil(Config.SmallScreen.MinTextSize / layoutScale))
	end
	local width = size + TOUCH_SUMI_PADDING_X * 2
	local height = size + TOUCH_SUMI_PADDING_Y * 2
	return size, rect((cardWidth - width) / 2, cardHeight - TOUCH_SUMI_BOTTOM - height, width, height)
end

-- 入力の表記 keyText と名前 nameText の枚の並び。枚の内側の余白は小さい札の余白（HudKankaku.FudaYoko・FudaTate）、
-- キーの札と名前の間は HudKankaku.Kumi（1行）か Dan（2段）
function HikeiMai.haichiOf(keyText: string, nameText: string): Haichi
	local padX, padY = HudKankaku.FudaYoko, HudKankaku.FudaTate
	local keyWidth = HikeiMai.keyWidthOf(keyText)
	local nameX = padX + keyWidth + HudKankaku.Kumi
	local nameWidth = HikeiMai.WIDTH - padX - nameX
	if BattleStatus.textWidth(nameText, HikeiMai.NAME_SIZE) <= nameWidth then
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
