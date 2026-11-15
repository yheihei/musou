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

return SentakuZenmen
