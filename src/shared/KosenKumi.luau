--!strict
-- 交戦中の組（2つの部隊の交戦）と、交戦中の部隊ごとの様子を持つ帳簿（ButaiService が使う）。Roblox の API は使わない。
-- 1つの部隊が同時にいくつもの組に入れる（#89 の PM判断 2026-10-22 18:41「複数軍団同時に戦ってほしい」。守備と援軍の部隊が
-- 同じ敵の部隊を同時に攻める）。前は1つの部隊の組は1つで、組ごとに端数と損害を持っていた。
--
-- - 組は、部隊 ID の組と始めた時刻。同じ2つの部隊の組は1つだけ
-- - 交戦中の部隊の様子（Sento）は、組が1つでもある間だけ持つ。交戦の相手（組を始めた順）、交戦の計算の端数、交戦を始めてからの
--   交戦の計算の損害と個体戦で倒された数、交戦を始めたときの兵数、最後の計算の出ている個体の数。損害は受けた部隊の兵数に1回だけ
--   反映するので、端数と損害は組ごとでなく部隊ごと（Kotaisen.senjoStep）
-- - 交戦の相手が加わっても、倒れても、撤退で離れても、間に落石の岩が来て組を解いても（stop・settle・unlink）、相手の残る部隊は
--   交戦を続け、様子（端数・損害・始めたときの兵数）もそのまま。相手が1つも残らなくなった部隊だけが交戦を終える（様子を捨てる）
-- - 最初の相手（aiteOf）は、交戦の相手を1つだけ扱う処理（Attribute の Kosen・苦戦の基準・台詞）が使う。
--   最初の相手が外れたら、次に組を始めた相手が最初の相手になる。上忍同士の戦いは、上忍ごとに最初の相手の上忍を先に、引けなければ
--   交戦の相手すべて（aiteListOf）から攻撃する相手を1人選ぶ（Kosen.joninNerai。#89）

local KosenKumi = {}

-- 交戦する部隊の片側の、出ている個体の数と、そのうち個体戦の相手を持つ数（Kotaisen.Kotai と同じ形）
export type Kotai = { deteiru: number, kirikomi: number }

-- 交戦中の組。a と b は部隊 ID
export type Kumi = {
	a: string,
	b: string,
	-- 組を始めた時刻（呼ぶ側の時計の秒）
	startedAt: number,
}

-- 交戦中の部隊の様子
export type Sento = {
	-- 交戦の相手の部隊 ID（組を始めた順）
	aite: { string },
	-- 次の計算へ持ち越す交戦の計算の損害の端数
	fraction: number,
	-- 交戦を始めてからの交戦の計算で減った兵数の合計
	loss: number,
	-- 交戦を始めてから、個体戦で相手の個体に倒された個体の数
	kotaiLoss: number,
	-- 交戦を始めたときの兵数
	kaishi: number,
	-- 最後の計算の、出ている個体の数と、そのうち個体戦の相手を持つ数
	kotai: Kotai,
	-- 交戦を始めた時刻（呼ぶ側の時計の秒）
	startedAt: number,
}

export type State = {
	-- 交戦中の組（始めた順）
	kumi: { Kumi },
	-- 部隊 ID から引く、交戦中の部隊の様子
	sento: { [string]: Sento },
}

-- 決着した組と勝者（A は a、B は b。両方 0 なら Draw）
export type Kecchaku = { a: string, b: string, winner: "A" | "B" | "Draw" }

function KosenKumi.new(): State
	return { kumi = {}, sento = {} }
end

-- 帳簿を空にする
function KosenKumi.clear(state: State)
	table.clear(state.kumi)
	table.clear(state.sento)
end

-- 部隊 id が交戦中か
function KosenKumi.isKosen(state: State, id: string): boolean
	return state.sento[id] ~= nil
end

-- 部隊 id の最初の交戦の相手（組を始めた順で一番前）。交戦していなければ nil
function KosenKumi.aiteOf(state: State, id: string): string?
	local sento = state.sento[id]
	return if sento then sento.aite[1] else nil
end

-- 部隊 id の交戦の相手（組を始めた順の写し）。交戦していなければ空
function KosenKumi.aiteListOf(state: State, id: string): { string }
	local sento = state.sento[id]
	return if sento then table.clone(sento.aite) else {}
end

-- 部隊 a と b が交戦の組か
function KosenKumi.linked(state: State, a: string, b: string): boolean
	local sento = state.sento[a]
	return sento ~= nil and table.find(sento.aite, b) ~= nil
end

local function join(state: State, id: string, heisu: number, aite: string, now: number)
	local sento = state.sento[id]
	if not sento then
		sento = {
			aite = {},
			fraction = 0,
			loss = 0,
			kotaiLoss = 0,
			kaishi = heisu,
			kotai = { deteiru = 0, kirikomi = 0 },
			startedAt = now,
		}
		state.sento[id] = sento
	end
	table.insert(sento.aite, aite)
end

-- 部隊 a（兵数 heisuA）と b（兵数 heisuB）の組を始める。交戦していなかった部隊は、今の兵数を交戦を始めたときの兵数にして
-- 様子を作り、交戦中の部隊は様子をそのまま相手を足す（交戦に加わる）。同じ部隊どうしか、もう組なら始めずに false
function KosenKumi.begin(state: State, a: string, heisuA: number, b: string, heisuB: number, now: number): boolean
	if a == b or KosenKumi.linked(state, a, b) then
		return false
	end
	join(state, a, heisuA, b, now)
	join(state, b, heisuB, a, now)
	table.insert(state.kumi, { a = a, b = b, startedAt = now })
	return true
end

local function leave(state: State, id: string, aite: string)
	local sento = state.sento[id]
	if not sento then
		return
	end
	local index = table.find(sento.aite, aite)
	if index then
		table.remove(sento.aite, index)
	end
	if #sento.aite == 0 then
		state.sento[id] = nil
	end
end

-- 組 state.kumi[index] を外す。相手の残る部隊は交戦を続け、相手の無くなった部隊は交戦を終える
local function removeAt(state: State, index: number): Kumi
	local kumi = table.remove(state.kumi, index) :: Kumi
	leave(state, kumi.a, kumi.b)
	leave(state, kumi.b, kumi.a)
	return kumi
end

-- 部隊 id の組をすべて外し（撤退で離れる・部隊を外す・拠点へ移す）、組を外した相手の部隊 ID を組を始めた順に返す。
-- 相手は、ほかの組が残れば交戦を続ける
function KosenKumi.stop(state: State, id: string): { string }
	local others: { string } = {}
	local index = 1
	while index <= #state.kumi do
		local kumi = state.kumi[index]
		if kumi.a == id or kumi.b == id then
			removeAt(state, index)
			table.insert(others, if kumi.a == id then kumi.b else kumi.a)
		else
			index += 1
		end
	end
	state.sento[id] = nil
	return others
end

-- 部隊 a と b の組だけを外す（向きは問わない。#114 の PM判断 2026-10-24 15:45。間に落石の岩が来た組を解く）。ほかの組は残し、
-- 相手の残る部隊は交戦を続け、相手の無くなった部隊は交戦を終える。組が無ければ false
function KosenKumi.unlink(state: State, a: string, b: string): boolean
	for index, kumi in state.kumi do
		if (kumi.a == a and kumi.b == b) or (kumi.a == b and kumi.b == a) then
			removeAt(state, index)
			return true
		end
	end
	return false
end

-- 兵数が 0 以下の部隊（heisuOf が 0 以下を返す）の組を決着として外し、決着した組を組を始めた順に返す。heisuOf が nil を返す
-- 部隊（もういない）の組は、決着にせずに外す。ほかの組は残し、相手の残る部隊は交戦を続ける
function KosenKumi.settle(state: State, heisuOf: (id: string) -> number?): { Kecchaku }
	local result: { Kecchaku } = {}
	local index = 1
	while index <= #state.kumi do
		local kumi = state.kumi[index]
		local heisuA, heisuB = heisuOf(kumi.a), heisuOf(kumi.b)
		if heisuA == nil or heisuB == nil then
			removeAt(state, index)
		elseif heisuA <= 0 or heisuB <= 0 then
			removeAt(state, index)
			local winner: "A" | "B" | "Draw" = if heisuA <= 0 and heisuB <= 0
				then "Draw"
				elseif heisuB <= 0 then "A"
				else "B"
			table.insert(result, { a = kumi.a, b = kumi.b, winner = winner })
		else
			index += 1
		end
	end
	return result
end

return KosenKumi
