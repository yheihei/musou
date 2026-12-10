--!strict
-- 敵軍の個体を出す速さの上限（#481）。出撃メンバーのまとまりごとに、直近 Byo 秒に新しく出した敵軍の個体を Kazu 体までにする。
-- まとまりの番号は判断ごとに変わり、まとまりは合わさったり分かれたりするので、出した記録はメンバーの名前ごとに持つ。
-- まとまりで出した個体は、そのまとまりのメンバーのうち窓の中の数が少ない人へ 1 体ずつ付け（同じなら名前の順）、
-- まとまりの窓の中の数はメンバーの数の和にする。まとまりの上限は Kazu × まとまりの出撃メンバー数（#481 の PM判断
-- 2026-12-10 20:10。複数人で湧きが減らないように）。値は Config.luau の GeninKotai 節の TekiShutsugenJogen

export type Params = {
	-- 数える窓の秒数
	Byo: number,
	-- 窓の中で出してよい数（出撃メンバー 1 人あたり。まとまりはこれに人数を掛ける）。nil なら上限なし
	Kazu: number?,
}

-- メンバーの名前ごとの、出した個体の時刻（os.clock。1 体 1 つ、古い順）
export type Kiroku = { [string]: { number } }

local TekiShutsugenJogen = {}

function TekiShutsugenJogen.new(): Kiroku
	return {}
end

-- 窓の中か（今から byo 秒より前の記録は窓の外。ちょうど byo 秒前も外）
local function madoNoNaka(at: number, now: number, byo: number): boolean
	return now - at < byo
end

-- 窓の外になった記録を捨てる（記録の無くなったメンバーも外す）
function TekiShutsugenJogen.prune(kiroku: Kiroku, now: number, byo: number)
	for name, times in kiroku do
		local kept = {}
		for _, at in times do
			if madoNoNaka(at, now, byo) then
				table.insert(kept, at)
			end
		end
		if #kept > 0 then
			kiroku[name] = kept
		else
			kiroku[name] = nil
		end
	end
end

local function memberCount(kiroku: Kiroku, name: string, now: number, byo: number): number
	local count = 0
	for _, at in kiroku[name] or {} do
		if madoNoNaka(at, now, byo) then
			count += 1
		end
	end
	return count
end

-- まとまりの、窓の中に出した数（メンバーの数の和）
function TekiShutsugenJogen.countOf(kiroku: Kiroku, members: { string }, now: number, byo: number): number
	local count = 0
	for _, name in members do
		count += memberCount(kiroku, name, now, byo)
	end
	return count
end

-- 出撃メンバー ninzu 人のまとまりが、窓の中で出してよい数（Kazu × 人数。人数は 1 人より少なくしない）。Kazu が無ければ nil
function TekiShutsugenJogen.kazuOf(params: Params, ninzu: number): number?
	local kazu = params.Kazu
	if kazu == nil then
		return nil
	end
	local hito = math.floor(ninzu)
	if hito < 1 then
		hito = 1
	end
	return math.floor(kazu) * hito
end

-- 出撃メンバー ninzu 人のまとまりが、今の窓でまだ出してよい数（0 以上の整数）。Kazu が無ければ math.huge
function TekiShutsugenJogen.nokoriOf(
	kiroku: Kiroku,
	members: { string },
	now: number,
	params: Params,
	ninzu: number
): number
	local kazu = TekiShutsugenJogen.kazuOf(params, ninzu)
	if kazu == nil then
		return math.huge
	end
	local count = TekiShutsugenJogen.countOf(kiroku, members, now, params.Byo)
	return math.max(kazu - count, 0)
end

-- まとまりで amount 体を出したことを記録する。1 体ずつ、窓の中の数が一番少ないメンバーへ付ける（同じなら名前の順）
function TekiShutsugenJogen.record(kiroku: Kiroku, members: { string }, amount: number, now: number, byo: number)
	if #members == 0 then
		return
	end
	local counts: { [string]: number } = {}
	for _, name in members do
		counts[name] = memberCount(kiroku, name, now, byo)
	end
	for _ = 1, math.max(math.floor(amount), 0) do
		local pick = members[1]
		for _, name in members do
			if counts[name] < counts[pick] or (counts[name] == counts[pick] and name < pick) then
				pick = name
			end
		end
		counts[pick] += 1
		local times = kiroku[pick]
		if times == nil then
			times = {}
			kiroku[pick] = times
		end
		table.insert(times, now)
	end
end

-- 上限が無ければ出しに行けた数 fusoku のうち、残り nokori を超えた分（上限で見送った数。0 以上）
function TekiShutsugenJogen.miokuriOf(fusoku: number, nokori: number): number
	return math.max(math.floor(fusoku) - math.max(math.floor(math.min(nokori, fusoku)), 0), 0)
end

return TekiShutsugenJogen
