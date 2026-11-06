--!strict
-- 保存をやり直しても、同じ変更を一度だけ当てるための短い履歴（#150 の PM判断 2026-11-05 20:08）。Roblox の API は使わない。
--
-- UpdateAsync が書き終えた後にエラーを返すと、書けたかどうかサーバーには分からない。当て直すと加算の変更（巻物・熟練度）が2回入る。
-- そこで「どの入室の何件目まで当てたか」を保存データの rireki に入れ、変更と同じ1回の書き込みで書く。書けていれば履歴も書けている。
--
-- - 入室（PlayerStore の記録）ごとに ID を1つ作り、受けた変更に 1 から番号を付ける。変更は受けた順に書くので、入室ごとに当てた件数1つで足りる
-- - 履歴は最近書いた入室から limit 件まで。やり直しがあるのはサーバーが動いている入室だけなので短くてよい。
--   やり直す前に同じ鍵へ limit 件以上の別の入室が書くと履歴から落ち、その変更はもう一度当たる（limit − 1 件までなら 1 回）
-- - rireki を知らない前の版のサーバーが間に書くと履歴が消え、やり直した変更はもう一度当たる。どちらも防げない
--   （PlayerStoreGenkai.spec.luau。#150 の PM判断 2026-11-06 07:33）
-- - rireki の無い記録（今までの記録）は何も当てていないとして読み、次に書くときに rireki が増える。ほかの項目は変えない
-- - 記録の normalize は rireki を読まないので、rireki は本人の記録にも画面にも出ない

local HozonRireki = {}

-- 保存データの項目の名前
HozonRireki.KEY = "rireki"

export type Entry = {
	-- 入室の ID
	id: string,
	-- 当てた件数
	n: number,
}

export type Spec<Data, Change> = {
	new: () -> Data,
	normalize: (raw: unknown) -> Data?,
	apply: (data: Data, change: Change) -> Data,
}

-- 読んだ値の履歴（古い順）。無い・形の違うものは捨てる
function HozonRireki.read(raw: unknown): { Entry }
	local entries: { Entry } = {}
	if type(raw) ~= "table" then
		return entries
	end
	local list = (raw :: { [string]: any })[HozonRireki.KEY]
	if type(list) ~= "table" then
		return entries
	end
	for _, item in list :: { any } do
		if type(item) == "table" and type(item.id) == "string" and type(item.n) == "number" then
			table.insert(entries, { id = item.id, n = item.n })
		end
	end
	return entries
end

-- 読んだ値に、入室 id の変更を何件目まで当ててあるか
function HozonRireki.appliedOf(raw: unknown, id: string): number
	for _, entry in HozonRireki.read(raw) do
		if entry.id == id then
			return entry.n
		end
	end
	return 0
end

-- 入室 id を最近書いた入室にした履歴を返す。limit 件を超える分は古い方から落とす。引数は書き換えない
function HozonRireki.remember(entries: { Entry }, id: string, n: number, limit: number): { Entry }
	local result: { Entry } = {}
	for _, entry in entries do
		if entry.id ~= id then
			table.insert(result, entry)
		end
	end
	table.insert(result, { id = id, n = n })
	local over = #result - limit
	return if over > 0 then table.move(result, over + 1, #result, 1, {}) else result
end

-- UpdateAsync の中で、読んだ値 raw に変更を当てて書く値を返す。changes は入室 id の from + 1 件目からの変更で、
-- 当ててある分は飛ばす。引数は書き換えない（同じ UpdateAsync の中で呼び直されてもよい）
function HozonRireki.applyOnce<Data, Change>(
	spec: Spec<Data, Change>,
	raw: unknown,
	id: string,
	from: number,
	changes: { Change },
	limit: number
): any
	local applied = HozonRireki.appliedOf(raw, id)
	local data = spec.normalize(raw) or spec.new()
	for index, change in changes do
		if from + index > applied then
			data = spec.apply(data, change)
		end
	end
	local written: any = table.clone(data :: any)
	written[HozonRireki.KEY] =
		HozonRireki.remember(HozonRireki.read(raw), id, math.max(applied, from + #changes), limit)
	return written
end

return HozonRireki
