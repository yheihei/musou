--!strict
-- 欄に収まらない文だけ、字を縮めて収める（#424）。Roblox の API は使わない。
-- 文は言語で長さが変わる（「大火計」と「Great Fire」）。欄の大きさと訳は変えず、今の大きさで 1 行に入る文はそのまま、
-- 入らない文だけ、入る一番大きい文字まで縮める。言語では分けない（測るのは今出している文の幅だけ）。
--
-- - 文の幅は呼ぶ側が測る（measure(文, 文字の大きさ)。クライアントは TextService、Lune のテストは BattleStatus.textWidth の
--   見積もり。KoteiFuda.luau の Measure と同じ形）
-- - 縮めるのは下限まで。下限でも入らない文は下限の大きさのまま（呼ぶ側が末尾を省くか、はみ出したままにする）
-- - 使う所: 中にいる拠点の固定札の名前と 2 行目（KoteiFuda.kumiOf）、ミニマップの詳細の状態の行（ShosaiWaku.kumiOf）、
--   スマホの秘計の枚の名前（クライアントの Ui.osameru。TouchControlsController）。新しい欄に通すときも、この口を使う

local Config = require("./Config")

local MojiOsame = {}

-- 欄の倍率を掛ける前の大きさで決めた欄（固定札・ミニマップの詳細の状態の行）の、縮める文字の下限（#448 の PM判断。
-- #424 の Studio で英語の固定札の 2 行目「Allied Durability 120/120」が入った大きさ）。これでも入らない文は訳を短くする
MojiOsame.KAGEN = 11

-- 文の幅を測る関数。measure(文, 文字の大きさ) は、その大きさで 1 行に書いた文の幅（ピクセル）
export type Measure = (string, number) -> number

-- 文 text が幅 haba の欄に 1 行で入る、一番大きい文字の大きさ。今の大きさ saidai で入ればそのまま（縮めない）。
-- 入らなければ saidai から 1 ずつ下げ、下限 kagen でも入らなければ kagen と false を返す。
-- 測った幅は切り上げて比べる。kagen が saidai より大きければ、saidai のまま（大きくはしない）
function MojiOsame.sizeOf(
	measure: Measure,
	text: string,
	haba: number,
	saidai: number,
	kagen: number
): (number, boolean)
	local shita = math.min(kagen, saidai)
	for size = saidai, shita, -1 do
		if math.ceil(measure(text, size)) <= haba then
			return size, true
		end
	end
	return shita, false
end

-- 倍率 scale で縮めて出す欄の、文字の下限（縮める前の大きさ）。画面で読める下限（Config.luau の SmallScreen 節の MinTextSize）を
-- 下回らない一番小さい大きさ。今の大きさ saidai は超えない（もう読める下限より小さく出ている欄は、それ以上縮めない）
function MojiOsame.yomeruKagenOf(saidai: number, scale: number): number
	if scale <= 0 then
		return saidai
	end
	return math.min(saidai, math.ceil(Config.SmallScreen.MinTextSize / scale))
end

return MojiOsame
