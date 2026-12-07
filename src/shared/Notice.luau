--!strict
-- 画面に出す表記の文言。非公式ファンゲームである旨はここにだけ書き、
-- ロビーとタイトル画面（M3）はここから引く（ADR 0001）。

local Moji = require("./Moji")

local Notice = {}

-- 非公式ファンゲームの表記。見出しと本文の行
-- 文は文字の表にあり、読むたびに今の言語で引く（Moji.hyoOf。#392）。出したままの画面は GengoKanri で書き直す
Notice.unofficial = {
	lines = Moji.hyoOf({
		"Notice.Unofficial.Line1",
		"Notice.Unofficial.Line2",
		"Notice.Unofficial.Line3",
	}),
}

function Notice.unofficialTitle(): string
	return Moji.get("Notice.Unofficial.Title")
end

-- 本文の行を改行でつないだ文
function Notice.unofficialBody(): string
	local lines: { string } = {}
	for _, line in Notice.unofficial.lines do
		table.insert(lines, line)
	end
	return table.concat(lines, "\n")
end

-- 出撃中にサーバーへ入った人への表示
function Notice.waitingTitle(): string
	return Moji.get("Notice.Waiting.Title")
end

function Notice.waitingBody(): string
	return Moji.get("Notice.Waiting.Body")
end

return Notice
