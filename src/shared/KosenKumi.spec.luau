--!strict
local Kosen = require("./Kosen")
local KosenKumi = require("./KosenKumi")
local Kotaisen = require("./Kotaisen")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、計算の引数を固定する
local KOSEN: Kosen.Params = {
	StartDistance = 30,
	Zensenhaba = 10,
	ReserveWeight = 0.5,
	ShikiEffect = 0.01,
	ShikiHoseiMin = 0.5,
	ShikiHoseiMax = 1.5,
	LossRate = 0.1,
	MaxStep = 0.5,
	GunStrength = { Mikatagun = 0.9, Tekigun = 1 },
	JoninPower = 0.5,
	JoninShikiThreshold = 20,
}

test(
	"組を始めると、交戦していなかった部隊は今の兵数で様子を作り、交戦中の部隊は様子のまま相手を足す",
	function()
		local state = KosenKumi.new()
		expect(KosenKumi.begin(state, "S", 20, "T", 30, 0)).toBe(true)
		expect(KosenKumi.aiteOf(state, "S")).toBe("T")
		expect(KosenKumi.aiteOf(state, "T")).toBe("S")
		local t = state.sento.T :: KosenKumi.Sento
		t.fraction = 0.6
		t.loss = 4
		-- 援軍 X が T の交戦に加わる。T の様子（端数・損害・始めたときの兵数）はそのまま、相手が2つになる
		expect(KosenKumi.begin(state, "T", 26, "X", 30, 5)).toBe(true)
		expect(KosenKumi.aiteListOf(state, "T")).toEqual({ "S", "X" })
		expect(KosenKumi.aiteOf(state, "T")).toBe("S")
		expect(t.fraction).toBe(0.6)
		expect(t.loss).toBe(4)
		expect(t.kaishi).toBe(30)
		expect(t.startedAt).toBe(0)
		local x = state.sento.X :: KosenKumi.Sento
		expect(x.kaishi).toBe(30)
		expect(x.startedAt).toBe(5)
		expect(x.aite).toEqual({ "T" })
		-- 同じ組は2回作らず、同じ部隊どうしも組にしない
		expect(KosenKumi.begin(state, "X", 30, "T", 26, 6)).toBe(false)
		expect(KosenKumi.begin(state, "T", 26, "T", 26, 6)).toBe(false)
		expect(#state.kumi).toBe(2)
		expect(KosenKumi.linked(state, "X", "T")).toBe(true)
		expect(KosenKumi.linked(state, "S", "X")).toBe(false)
		-- 写しを返す
		local list = KosenKumi.aiteListOf(state, "T")
		table.insert(list, "Z")
		expect(#(state.sento.T :: KosenKumi.Sento).aite).toBe(2)
		expect(KosenKumi.aiteListOf(state, "Nai")).toEqual({})
		expect(KosenKumi.aiteOf(state, "Nai")).toBe(nil)
	end
)

test(
	"撤退で離れた部隊の組だけを外し、相手の残る部隊は交戦を続ける（待機へ戻さない）",
	function()
		local state = KosenKumi.new()
		KosenKumi.begin(state, "S", 20, "T", 30, 0)
		KosenKumi.begin(state, "T", 30, "X", 30, 1)
		local t = state.sento.T :: KosenKumi.Sento
		t.fraction = 0.25
		-- X が撤退する。T は S との交戦を続け、様子もそのまま
		expect(KosenKumi.stop(state, "X")).toEqual({ "T" })
		expect(KosenKumi.isKosen(state, "X")).toBe(false)
		expect(KosenKumi.isKosen(state, "T")).toBe(true)
		expect(KosenKumi.isKosen(state, "S")).toBe(true)
		expect(KosenKumi.aiteListOf(state, "T")).toEqual({ "S" })
		expect(state.sento.T).toBe(t)
		expect(t.fraction).toBe(0.25)
		-- 最初の相手 S が離れたら、T は X が残っていれば X を最初の相手にする
		KosenKumi.begin(state, "T", 30, "X", 30, 2)
		expect(KosenKumi.stop(state, "S")).toEqual({ "T" })
		expect(KosenKumi.aiteOf(state, "T")).toBe("X")
		-- 相手が1つも残らなくなった部隊は交戦を終える
		expect(KosenKumi.stop(state, "X")).toEqual({ "T" })
		expect(KosenKumi.isKosen(state, "T")).toBe(false)
		expect(#state.kumi).toBe(0)
		expect(KosenKumi.stop(state, "Nai")).toEqual({})
	end
)

test(
	"兵数 0 の部隊の組だけを決着として外し、ほかの組は残す。いなくなった部隊の組は決着にせず外す",
	function()
		local state = KosenKumi.new()
		KosenKumi.begin(state, "S", 20, "T", 30, 0)
		KosenKumi.begin(state, "T", 30, "X", 30, 0)
		KosenKumi.begin(state, "M", 10, "U", 10, 0)
		local heisu: { [string]: number } = { S = 0, T = 12, X = 18, M = 4, U = 0 }
		local settled = KosenKumi.settle(state, function(id: string): number?
			return heisu[id]
		end)
		expect(settled).toEqual({ { a = "S", b = "T", winner = "B" }, { a = "M", b = "U", winner = "A" } })
		expect(KosenKumi.isKosen(state, "S")).toBe(false)
		expect(KosenKumi.aiteListOf(state, "T")).toEqual({ "X" })
		expect(KosenKumi.isKosen(state, "M")).toBe(false)
		-- 両方 0 なら引き分け。いなくなった部隊（nil）の組は決着に数えない
		KosenKumi.begin(state, "A", 1, "B", 1, 0)
		heisu.A, heisu.B = 0, 0
		heisu.X = nil :: any
		local rest = KosenKumi.settle(state, function(id: string): number?
			return heisu[id]
		end)
		expect(rest).toEqual({ { a = "A", b = "B", winner = "Draw" } })
		expect(#state.kumi).toBe(0)
		expect(next(state.sento)).toBe(nil)
		KosenKumi.clear(state)
		expect(#state.kumi).toBe(0)
	end
)

test(
	"組を1つだけ外すと（unlink。間に落石の岩が来た組）、ほかの組と様子は残り、相手の無くなった部隊だけが交戦を終える（#114 の"
		.. " PM判断 2026-10-24 15:45）",
	function()
		local state = KosenKumi.new()
		KosenKumi.begin(state, "S", 20, "T", 30, 0)
		KosenKumi.begin(state, "S", 20, "U", 25, 1)
		KosenKumi.begin(state, "V", 10, "W", 10, 2)
		local s = state.sento.S :: KosenKumi.Sento
		s.fraction = 0.4
		s.loss = 3
		-- 向きは問わない
		expect(KosenKumi.unlink(state, "T", "S")).toBe(true)
		expect(KosenKumi.isKosen(state, "T")).toBe(false)
		expect(KosenKumi.aiteListOf(state, "S")).toEqual({ "U" })
		expect(s.fraction).toBe(0.4)
		expect(s.loss).toBe(3)
		expect(state.sento.S).toBe(s)
		expect(KosenKumi.linked(state, "V", "W")).toBe(true)
		expect(#state.kumi).toBe(2)
		-- 組が無ければ外さない
		expect(KosenKumi.unlink(state, "S", "T")).toBe(false)
		expect(KosenKumi.unlink(state, "S", "W")).toBe(false)
		-- 最後の組を外すと、その部隊も交戦を終える
		expect(KosenKumi.unlink(state, "S", "U")).toBe(true)
		expect(KosenKumi.isKosen(state, "S")).toBe(false)
		expect(KosenKumi.isKosen(state, "U")).toBe(false)
		expect(#state.kumi).toBe(1)
	end
)

-- ButaiService の交戦の進め方の小さな模型。部隊の位置で match して組を始め（begin）、交戦中の全部隊をまとめて
-- Kotaisen.senjoStep で 0.5 秒ずつ進め、兵数 0 の部隊の組を決着として外す（settle）。個体戦の撃破はときどき1体ずつ
-- 兵数と様子の kotaiLoss に数える（GeninKotaiService の noteKotaisen と同じ）
type Unit = { id: string, gun: "Mikatagun" | "Tekigun", x: number, heisu: number }
type Model = {
	state: KosenKumi.State,
	units: { [string]: Unit },
	order: { string },
	-- 部隊ごとの、計算と個体戦の損害の合計（交戦の様子が無くなっても数え続ける）と、勝ち負けの記録
	lost: { [string]: number },
	settled: { KosenKumi.Kecchaku },
}

local function model(units: { Unit }): Model
	local byId: { [string]: Unit } = {}
	local order: { string } = {}
	local lost: { [string]: number } = {}
	for _, unit in units do
		byId[unit.id] = unit
		table.insert(order, unit.id)
		lost[unit.id] = 0
	end
	return { state = KosenKumi.new(), units = byId, order = order, lost = lost, settled = {} }
end

local function tick(m: Model, now: number, kotaiOf: ((id: string) -> Kotaisen.Kotai)?, gekiha: { string }?)
	-- 個体戦の撃破（兵数を1減らし、交戦中なら交戦の損害に数える）
	for _, id in gekiha or {} do
		local unit = m.units[id]
		local sento = m.state.sento[id]
		if unit and unit.heisu > 0 then
			unit.heisu -= 1
			m.lost[id] += 1
			if sento then
				sento.kotaiLoss += 1
			end
		end
	end
	-- 交戦中の全部隊をまとめて進める
	local sides: { [string]: Kosen.Side } = {}
	local kotai: { [string]: Kotaisen.Kotai } = {}
	local kumi: { Kosen.Pair } = {}
	for _, item in m.state.kumi do
		for _, id in { item.a, item.b } do
			local sento = m.state.sento[id] :: KosenKumi.Sento
			sides[id] = { heisu = m.units[id].heisu, fraction = sento.fraction, shiki = 50 }
			kotai[id] = if kotaiOf then kotaiOf(id) else { deteiru = 0, kirikomi = 0 }
		end
		table.insert(kumi, { a = item.a, b = item.b })
	end
	local result = Kotaisen.senjoStep(sides, kotai, kumi, 0.5, KOSEN)
	for id, item in result do
		local sento = m.state.sento[id] :: KosenKumi.Sento
		m.units[id].heisu = item.heisu
		sento.fraction = item.fraction
		sento.loss += item.loss
		m.lost[id] += item.loss
	end
	for _, item in
		KosenKumi.settle(m.state, function(id: string): number?
			local unit = m.units[id]
			return if unit then unit.heisu else nil
		end)
	do
		table.insert(m.settled, item)
	end
	-- 兵数 0 の部隊は消す
	for _, id in table.clone(m.order) do
		if m.units[id].heisu <= 0 then
			KosenKumi.stop(m.state, id)
			m.units[id] = nil :: any
			table.remove(m.order, table.find(m.order, id) :: number)
		end
	end
	-- 近づいた部隊に交戦を始めさせる（交戦中の相手にも加わる）
	local list: { Kosen.Unit } = {}
	local engaged: { [string]: boolean } = {}
	for _, id in m.order do
		local unit = m.units[id]
		table.insert(list, { id = id, gun = unit.gun, position = { x = unit.x, z = 0 } })
		if KosenKumi.isKosen(m.state, id) then
			engaged[id] = true
		end
	end
	for _, pair in Kosen.match(list, engaged, KOSEN.StartDistance).pairs do
		KosenKumi.begin(m.state, pair.a, m.units[pair.a].heisu, pair.b, m.units[pair.b].heisu, now)
	end
end

-- 交戦中の部隊の兵数が、交戦を始めたときの兵数 − 交戦の計算の損害 − 個体戦の損害か（二重に減らない・兵が増えない）
local function expectKanjo(m: Model)
	for id, sento in m.state.sento do
		expect(m.units[id].heisu).toBe(sento.kaishi - sento.loss - sento.kotaiLoss)
		expect(m.units[id].heisu >= 0).toBe(true)
	end
end

test(
	"守備と援軍の部隊が同じ敵の部隊を同時に攻め、援軍の途中参加と撤退でも残る交戦は続き、兵数は二重に減らない",
	function()
		-- 味方の守備 S（20）と敵 T（30）が交戦する。援軍 X（30）は遠くから近づいて途中で加わる
		local m = model({
			{ id = "S", gun = "Mikatagun", x = 0, heisu = 20 },
			{ id = "T", gun = "Tekigun", x = 20, heisu = 30 },
			{ id = "X", gun = "Mikatagun", x = 200, heisu = 30 },
		})
		local now = 0
		local function run(seconds: number, each: (() -> ())?)
			for _ = 1, math.floor(seconds / 0.5) do
				now += 0.5
				tick(m, now)
				if each then
					each()
				end
				expectKanjo(m)
			end
		end
		run(3)
		expect(KosenKumi.aiteListOf(m.state, "S")).toEqual({ "T" })
		expect(KosenKumi.isKosen(m.state, "X")).toBe(false)
		local sentoT = m.state.sento.T :: KosenKumi.Sento
		local lossBefore = sentoT.loss
		-- X が T の手前（距離 30 以内）に着く。手前で待たずに T の交戦に加わり、T は S と X の両方と交戦する
		m.units.X.x = 45
		run(0.5)
		expect(KosenKumi.aiteListOf(m.state, "T")).toEqual({ "S", "X" })
		expect(KosenKumi.aiteListOf(m.state, "X")).toEqual({ "T" })
		-- T の様子は続き（数え直さない）、S も交戦を続ける
		expect(m.state.sento.T).toBe(sentoT)
		expect(sentoT.kaishi).toBe(30)
		expect(sentoT.loss >= lossBefore).toBe(true)
		expect(KosenKumi.aiteListOf(m.state, "S")).toEqual({ "T" })
		-- 双方の友軍が同時に損害へ寄与する（S と X はどちらも T を削り、T の押す力は2つに分かれて S と X が受ける）
		local beforeS, beforeX = m.lost.S, m.lost.X
		local beforeT = m.lost.T
		run(5)
		expect(m.lost.T - beforeT >= 3).toBe(true)
		expect(m.lost.X > beforeX).toBe(true)
		expect(m.lost.S >= beforeS).toBe(true)
		-- X が撤退する（ButaiService.ridatsu と同じく X の組をすべて外し、遠くへ離す）。S と T の交戦は続く
		KosenKumi.stop(m.state, "X")
		m.units.X.x = 400
		local xAt = m.units.X.heisu
		run(0.5)
		expect(KosenKumi.isKosen(m.state, "S")).toBe(true)
		expect(KosenKumi.aiteListOf(m.state, "T")).toEqual({ "S" })
		expect(m.state.sento.T).toBe(sentoT)
		run(5)
		expect(m.units.X.heisu).toBe(xAt)
		-- 始めからの兵数の勘定（計算と個体戦の損害の合計）は、どの部隊も始めの兵数 − 損害
		for id, start in { S = 20, T = 30, X = 30 } do
			local unit = m.units[id]
			if unit then
				expect(unit.heisu).toBe(start - m.lost[id])
			end
		end
	end
)

test(
	"援軍が加わると、守備だけでは負ける敵の部隊にも勝ち、相手が倒れたら残った部隊は交戦を終える",
	function()
		local function battle(withEnkun: boolean): Model
			local units: { Unit } = {
				{ id = "S", gun = "Mikatagun", x = 0, heisu = 20 },
				{ id = "T", gun = "Tekigun", x = 20, heisu = 30 },
			}
			if withEnkun then
				table.insert(units, { id = "X", gun = "Mikatagun", x = 45, heisu = 20 })
			end
			local m = model(units)
			local now = 0
			for _ = 1, 400 do
				now += 0.5
				-- 1 秒ごとに、交戦中の部隊の出ている個体が1体ずつ個体戦で倒れる（相手を持つ個体は計算から除く）
				local gekiha: { string } = {}
				if math.floor(now) == now then
					for id in m.state.sento do
						table.insert(gekiha, id)
					end
					table.sort(gekiha)
				end
				tick(m, now, function(id: string): Kotaisen.Kotai
					local unit = m.units[id]
					local deteiru = math.min(unit.heisu, if unit.gun == "Mikatagun" then 4 else 8)
					return { deteiru = deteiru, kirikomi = math.min(deteiru, 3) }
				end, gekiha)
				expectKanjo(m)
				if #m.state.kumi == 0 and now > 1 then
					break
				end
			end
			return m
		end
		local alone = battle(false)
		expect(alone.units.S).toBe(nil)
		expect(alone.units.T ~= nil).toBe(true)
		local together = battle(true)
		expect(together.units.T).toBe(nil)
		expect(together.units.S ~= nil or together.units.X ~= nil).toBe(true)
		-- 決着は T の組ごとに記録され、交戦を続けていた味方は T が倒れたら交戦を終える
		for _, item in together.settled do
			expect(item.a == "T" or item.b == "T").toBe(true)
		end
		expect(next(together.state.sento)).toBe(nil)
		-- 兵数は始めの兵数 − 損害（架空の兵は増えない）
		for id, start in { S = 20, T = 30, X = 20 } do
			local unit = together.units[id]
			expect((if unit then unit.heisu else 0)).toBe(math.max(start - together.lost[id], 0))
		end
	end
)
