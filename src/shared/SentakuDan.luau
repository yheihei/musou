--!strict
-- 出撃前の画面の、ゲームパッドで選ぶボタンのまとまり（段。SectionKit.Step）の順の決まり。
-- 画面は欄の段を上から並べ、決定の後に次の段へ進め、戻る（B）で前の段へ戻す（SelectionZenmenController。#131）。
-- 選べるボタンの無い段（出していない欄。公開ロビーでの「公開ロビーへ戻る」など）と、選ばなくてよい段（特技）は飛ばす。
-- Roblox の API は使わない。

-- 段の今の様子
export type Dan = {
	name: string,
	-- 進むときと戻るときに飛ばすか（選ばなくてよい欄）
	optional: boolean?,
	-- 今、選べるボタンがあるか
	aru: boolean,
}

local SentakuDan = {}

-- from の番号から muki（1 か -1）の向きにたどり、選べるボタンのある最初の段の番号。無ければ nil。
-- from は並びの外でもよい（0 から 1 の向きで、最初の段から探す）
function SentakuDan.tsugi(dan: { Dan }, from: number, muki: number): number?
	if muki ~= 1 and muki ~= -1 then
		return nil
	end
	local index = from + muki
	while index >= 1 and index <= #dan do
		local current = dan[index]
		if not current.optional and current.aru then
			return index
		end
		index += muki
	end
	return nil
end

-- 今、選んで移れる段の名前（上から順。確認用）。飛ばす段は入れない
function SentakuDan.ichiran(dan: { Dan }): { string }
	local list: { string } = {}
	for _, current in dan do
		if not current.optional and current.aru then
			table.insert(list, current.name)
		end
	end
	return list
end

return SentakuDan
