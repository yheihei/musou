--!strict
-- 士気の上下の記録（#281）。軍全体の士気（ShikiService）と部隊ごとの士気の補正（ButaiService の奇襲・上忍を失う・動揺）が
-- 実際に動いた量（後 − 前。上限・下限と軍の倍率を掛けた後）を、秒・軍・戦線・出来事の種類と一緒に起きた順に残す。
-- 窓口の DumpShikiRireki が、種類ごとの合計（goukei）と一覧を返す。出撃のたびに空にする。動かなかった（量 0）ものも残す

local ShikiRireki = {}

export type Kiroku = {
	-- 出撃からの秒
	byo: number,
	gun: string,
	-- 部隊の補正なら部隊 ID、軍全体なら出来事の位置にいちばん近いその軍の部隊 ID。位置の無いものは "-"
	sensen: string,
	kind: string,
	ryo: number,
}

export type Rireki = {
	list: { Kiroku },
	-- 残す数の上限。超えたら古いものから捨てる（合計には残す）
	max: number,
	-- 軍 → 種類 → 回数と量の合計
	goukei: { [string]: { [string]: { kaisu: number, ryo: number } } },
}

function ShikiRireki.new(max: number?): Rireki
	return { list = {}, max = max or 2000, goukei = {} }
end

function ShikiRireki.add(rireki: Rireki, kiroku: Kiroku)
	table.insert(rireki.list, kiroku)
	if #rireki.list > rireki.max then
		table.remove(rireki.list, 1)
	end
	local gun = rireki.goukei[kiroku.gun]
	if not gun then
		gun = {}
		rireki.goukei[kiroku.gun] = gun
	end
	local kind = gun[kiroku.kind]
	if not kind then
		kind = { kaisu = 0, ryo = 0 }
		gun[kiroku.kind] = kind
	end
	kind.kaisu += 1
	kind.ryo += kiroku.ryo
end

-- 軍 gun の量の合計（すべての種類）
function ShikiRireki.sumOf(rireki: Rireki, gun: string): number
	local total = 0
	for _, kind in rireki.goukei[gun] or {} do
		total += kind.ryo
	end
	return total
end

-- 種類ごとの合計を 1 行の文字にする（量の小さい順 = 大きく下げたものが先）。例 "Wana:Kakatta x3 -9.0, KyotenKanraku x1 -10.0"
function ShikiRireki.gyoOf(rireki: Rireki, gun: string): string
	local items = {}
	for kind, v in rireki.goukei[gun] or {} do
		table.insert(items, { kind = kind, kaisu = v.kaisu, ryo = v.ryo })
	end
	table.sort(items, function(a, b)
		if a.ryo ~= b.ryo then
			return a.ryo < b.ryo
		end
		return a.kind < b.kind
	end)
	local parts = {}
	for _, item in items do
		table.insert(parts, string.format("%s x%d %+.1f", item.kind, item.kaisu, item.ryo))
	end
	return table.concat(parts, ", ")
end

return ShikiRireki
