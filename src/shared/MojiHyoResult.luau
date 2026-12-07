--!strict
-- 画面の文字の表の領域: リザルト（docs/i18n/result.md）。
-- 1 行は「{ キー, 日本語, 英語 }」。まとめるのは MojiHyo、引くのは Moji（書き方の決まりは MojiHyo の頭）。

local gyo: { { string } } = {
	{ "Result.Headline.Victory", "勝利", "Victory" },
	{ "Result.Headline.Defeat", "敗北", "Defeat" },
	{ "Result.Elapsed", "経過時間　{time}", "Time  {time}" },
}

return gyo
