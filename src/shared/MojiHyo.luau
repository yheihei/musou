--!strict
-- 画面の文字の表（言語 → キー → 文）。引くのは Moji だけ（#391）。
--
-- - キーは docs/i18n の「ID（仮）」の形（`画面.部品` か `データ.ID.項目`）。ja と en に同じキーを置く（Moji.spec が見張る）
-- - ja の文は、移す前の直書きと 1 文字も変えない（全角の空白もそのまま）
-- - en の文は docs/i18n の英訳案
-- - 差込は `{name}` の形。ja と en で同じ名前を使う（並ぶ順は違ってよい）

local ja: { [string]: string } = {
	-- リザルト（docs/i18n/result.md）
	["Result.Headline.Victory"] = "勝利",
	["Result.Headline.Defeat"] = "敗北",
	["Result.Elapsed"] = "経過時間　{time}",
}

local en: { [string]: string } = {
	["Result.Headline.Victory"] = "Victory",
	["Result.Headline.Defeat"] = "Defeat",
	["Result.Elapsed"] = "Time  {time}",
}

local hyo: { [string]: { [string]: string } } = {
	ja = ja,
	en = en,
}

return hyo
