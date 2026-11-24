--!strict
-- ステージごとの画面の調整（#159 の本人の決定 2026-11-24。同じ台詞・同じ構図の 6 案の比較から「D（注視点を上へ）＋B（枠を
-- 低く）」）。値は Config.luau の GamenChosei 節で、ステージ ID から引く。表に無いステージは何も変えない（伊賀1 は今までどおり）。
--
-- - クライアントは今のステージの ID を持たないので、サーバー（GamenChoseiService）が出撃のときに workspace の Attribute へ
--   値を書き、ロビーへ戻ったら消す。クライアントは Attribute を読むだけ
-- - 注視点（CHUSHI_ATTRIBUTE）: 自分の体の Humanoid.CameraOffset の Y に入れる高さ（ChushiController）
-- - 会話の枠（WAKU_ATTRIBUTE）: PC・タブレットの置き方の枠の大きさに掛ける倍率（KaiwaMado が KaiwaWaku.kihonOf へ渡す）。
--   スマホの右上の小さい枠には掛けない（KaiwaWaku.luau）

local Config = require("./Config")

local GamenChosei = {}

GamenChosei.CHUSHI_ATTRIBUTE = "GamenChushiUe"
GamenChosei.WAKU_ATTRIBUTE = "GamenKaiwaWakuBai"

-- ステージ stageId の、注視点を上へ寄せる高さ。表に無ければ 0（寄せない）
function GamenChosei.chushiUeOf(stageId: string?): number
	local value = if stageId then Config.GamenChosei.ChushiUe[stageId] else nil
	return GamenChosei.chushiUeYomu(value)
end

-- ステージ stageId の、会話の枠の倍率。表に無ければ 1（変えない）
function GamenChosei.wakuBaiOf(stageId: string?): number
	local value = if stageId then Config.GamenChosei.KaiwaWakuBai[stageId] else nil
	return GamenChosei.wakuBaiYomu(value)
end

-- Attribute の値から読む、注視点を上へ寄せる高さ（0 から ChushiUeMax まで）。数でなければ 0
function GamenChosei.chushiUeYomu(value: unknown): number
	if type(value) ~= "number" or value ~= value then
		return 0
	end
	return math.clamp(value, 0, Config.GamenChosei.ChushiUeMax)
end

-- Attribute の値から読む、会話の枠の倍率（KaiwaWakuBaiMin から 1 まで）。数でなければ 1
function GamenChosei.wakuBaiYomu(value: unknown): number
	if type(value) ~= "number" or value ~= value then
		return 1
	end
	return math.clamp(value, Config.GamenChosei.KaiwaWakuBaiMin, 1)
end

return GamenChosei
