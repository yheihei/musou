--!strict
local Kosen = require("./Kosen")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、計算の引数を固定する
local PARAMS: Kosen.Params = {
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

local function side(heisu: number, shiki: number?): Kosen.Side
	return { heisu = heisu, shiki = shiki or 50 }
end

test("同じ条件の部隊は損害が等しい", function()
	local result = Kosen.step(side(30), side(30), 5, PARAMS)
	expect(result.a.loss > 0).toBe(true)
	expect(result.a.loss).toBe(result.b.loss)
	expect(result.a.heisu).toBe(result.b.heisu)
	expect(result.a.push).toBeNear(result.b.push)
end)

test("士気の高い側は損害が少ない", function()
	local result = Kosen.step(side(30, 70), side(30, 50), 5, PARAMS)
	expect(result.a.loss < result.b.loss).toBe(true)
	expect(result.a.push > result.b.push).toBe(true)
end)

test("士気の差による倍率は下限と上限で止まる", function()
	expect(Kosen.shikiHosei(50, 50, PARAMS)).toBe(1)
	expect(Kosen.shikiHosei(70, 50, PARAMS)).toBeNear(1.2)
	expect(Kosen.shikiHosei(200, 0, PARAMS)).toBe(1.5)
	expect(Kosen.shikiHosei(0, 200, PARAMS)).toBe(0.5)
end)

test("強さの倍率と支配エリアの倍率が高い側は損害が少ない", function()
	local strong = side(30)
	strong.strength = 1.2
	local result = Kosen.step(strong, side(30), 5, PARAMS)
	expect(result.a.loss < result.b.loss).toBe(true)

	local inArea = side(30)
	inArea.shihaiArea = 1.2
	local areaResult = Kosen.step(inArea, side(30), 5, PARAMS)
	expect(areaResult.a.loss < areaResult.b.loss).toBe(true)
end)

test("前線の後ろに控える兵の多い側は損害が少ない", function()
	local result = Kosen.step(side(40), side(20), 5, PARAMS)
	expect(result.a.push > result.b.push).toBe(true)
	expect(result.a.loss < result.b.loss).toBe(true)
end)

test("前線幅までは押す力が兵数に比例する", function()
	local enemy = side(10)
	expect(Kosen.push(side(10), enemy, PARAMS)).toBeNear(Kosen.push(side(5), enemy, PARAMS) * 2)
end)

test("前線幅を超えた兵数では、兵数を倍にしても相手の損害は倍にならない", function()
	-- 相手は兵数が多く、こちらをほとんど削らない部隊にする
	local enemy = side(1000)
	enemy.strength = 0.0001
	local double = Kosen.step(side(20), enemy, 10, PARAMS).b.loss
	local quadruple = Kosen.step(side(40), enemy, 10, PARAMS).b.loss
	expect(double).toBe(15)
	expect(quadruple).toBe(25)
	expect(quadruple < double * 2).toBe(true)
	-- 押す力は 10 + 控え × 0.5 なので、20人は 15、40人は 25
	expect(Kosen.push(side(20), enemy, PARAMS)).toBeNear(15)
	expect(Kosen.push(side(40), enemy, PARAMS)).toBeNear(25)
end)

test("兵数は負にならず、0 になった側が負ける", function()
	local result = Kosen.step(side(1), side(50), 100, PARAMS)
	expect(result.a.heisu).toBe(0)
	expect(result.a.loss).toBe(1)
	expect(result.b.heisu > 0).toBe(true)
	expect(result.settled).toBe(true)
	expect(result.winner).toBe("B")
	expect(result.a.push).toBe(0)
end)

test("両方同時に 0 になったら引き分け", function()
	local result = Kosen.step(side(3), side(3), 1000, PARAMS)
	expect(result.a.heisu).toBe(0)
	expect(result.b.heisu).toBe(0)
	expect(result.winner).toBe("Draw")
end)

test("決着していなければ勝者はいない", function()
	local result = Kosen.step(side(30), side(30), 1, PARAMS)
	expect(result.settled).toBe(false)
	expect(result.winner).toBe(nil)
end)

test("1人に満たない損害は端数として持ち越す", function()
	-- 押す力 10 × 0.1 = 1秒に1人。0.3秒では1人に満たない
	local first = Kosen.step(side(10), side(10), 0.3, PARAMS)
	expect(first.a.loss).toBe(0)
	expect(first.a.fraction).toBeNear(0.3)

	local carried = side(10)
	carried.fraction = first.a.fraction
	local second = Kosen.step(carried, side(10), 0.8, PARAMS)
	expect(second.a.loss).toBe(1)
	expect(second.a.fraction).toBeNear(0.1)
end)

test("長い経過時間を一度に計算しても、刻んで計算した結果と同じになる", function()
	local once = Kosen.step(side(30, 60), side(25, 50), 6, PARAMS)

	local a, b = side(30, 60), side(25, 50)
	for _ = 1, 12 do
		local r = Kosen.step(a, b, 0.5, PARAMS)
		a = { heisu = r.a.heisu, fraction = r.a.fraction, shiki = 60 }
		b = { heisu = r.b.heisu, fraction = r.b.fraction, shiki = 50 }
	end
	expect(once.a.heisu).toBe(a.heisu)
	expect(once.b.heisu).toBe(b.heisu)
	expect(once.a.fraction).toBeNear(a.fraction :: number)
end)

test("経過時間が 0 なら何も変わらず、引数の表も書き換えない", function()
	local a = side(30)
	local result = Kosen.step(a, side(30), 0, PARAMS)
	expect(result.a.heisu).toBe(30)
	expect(result.a.loss).toBe(0)
	expect(result.settled).toBe(false)
	Kosen.step(a, side(30), 10, PARAMS)
	expect(a.heisu).toBe(30)
	expect(a.fraction).toBe(nil)
end)

test("引数を省くと Config.luau の値で計算する", function()
	local result = Kosen.step(side(30), side(30), 5)
	expect(result.a.loss).toBe(result.b.loss)
end)

local function unit(id: string, gun: "Mikatagun" | "Tekigun", x: number, z: number?): Kosen.Unit
	return { id = id, gun = gun, position = { x = x, z = z or 0 } }
end

test("距離以内の敵味方の部隊は交戦を始め、離れているか同じ軍なら始めない", function()
	local near = Kosen.match({ unit("M1", "Mikatagun", 0), unit("T1", "Tekigun", 20) }, {}, 30)
	expect(near.pairs).toEqual({ { a = "M1", b = "T1" } })

	local far = Kosen.match({ unit("M1", "Mikatagun", 0), unit("T1", "Tekigun", 31) }, {}, 30)
	expect(far.pairs).toEqual({})

	local same = Kosen.match({ unit("M1", "Mikatagun", 0), unit("M2", "Mikatagun", 5) }, {}, 30)
	expect(same.pairs).toEqual({})
end)

test(
	"3つ目の部隊は待たずに、一番近い敵の交戦に加わる（#89 の PM判断 2026-10-22 18:41。前は手前で待った）",
	function()
		local result = Kosen.match({
			unit("M1", "Mikatagun", 0),
			unit("T1", "Tekigun", 25),
			unit("T2", "Tekigun", 20),
		}, {}, 30)
		-- 近い組（M1・T2）から始め、T1 はその M1 の交戦に加わる
		expect(result.pairs).toEqual({ { a = "M1", b = "T2" }, { a = "M1", b = "T1" } })
		expect((result :: any).waiting).toBe(nil)
	end
)

test("交戦中の敵の部隊に近づいた部隊は、待たずにその交戦に加わる", function()
	local result = Kosen.match({
		unit("M1", "Mikatagun", 0),
		unit("T1", "Tekigun", 10),
		unit("T2", "Tekigun", -20),
	}, { M1 = true, T1 = true }, 30)
	expect(result.pairs).toEqual({ { a = "M1", b = "T2" } })
end)

test(
	"交戦中の味方の近くにいるだけの部隊は組を作らず、交戦中の部隊どうしも組を足さない",
	function()
		local result = Kosen.match({
			unit("M1", "Mikatagun", 0),
			unit("T1", "Tekigun", 10),
			unit("M2", "Mikatagun", -50),
		}, { M1 = true, T1 = true }, 30)
		expect(result.pairs).toEqual({})
		-- 別の組で交戦中の M1 と T2 が近くても、組を足さない（交戦していない部隊が加わるときだけ組を足す）
		local both = Kosen.match({
			unit("M1", "Mikatagun", 0),
			unit("T1", "Tekigun", 10),
			unit("T2", "Tekigun", -10),
			unit("M2", "Mikatagun", -20),
		}, { M1 = true, T1 = true, T2 = true, M2 = true }, 30)
		expect(both.pairs).toEqual({})
	end
)

test(
	"交戦していない部隊が足す組は1回に1つ（一番近い敵）で、互いに一番近い部隊どうしは1つの組にする",
	function()
		-- M1 は T1（交戦中）と T2（交戦していない）のどちらにも近い。一番近い T1 の交戦に加わるだけで、T2 とは組まない。
		-- T2 は、一番近い敵の M1 がもう組を決めたので、M1 の交戦に加わる（M1 の相手は T1 と T2 の2つになる）
		local result = Kosen.match({
			unit("M1", "Mikatagun", 0),
			unit("T1", "Tekigun", 10),
			unit("T2", "Tekigun", -15),
			unit("M9", "Mikatagun", 12),
		}, { T1 = true, M9 = true }, 30)
		expect(result.pairs).toEqual({ { a = "M1", b = "T1" }, { a = "M1", b = "T2" } })
		-- 互いに一番近い交戦していない部隊どうしは、2つでなく1つの組
		local mutual = Kosen.match({ unit("M1", "Mikatagun", 0), unit("T1", "Tekigun", 5) }, {}, 30)
		expect(#mutual.pairs).toBe(1)
	end
)

test("離れた場所の2組は同時に交戦を始める", function()
	local result = Kosen.match({
		unit("M1", "Mikatagun", 0),
		unit("T1", "Tekigun", 10),
		unit("M2", "Mikatagun", 500),
		unit("T2", "Tekigun", 520),
	}, {}, 30)
	expect(result.pairs).toEqual({ { a = "M1", b = "T1" }, { a = "M2", b = "T2" } })
end)

test("距離が同じ組は部隊 ID の順に決める", function()
	local result = Kosen.match({
		unit("T2", "Tekigun", 10),
		unit("M1", "Mikatagun", 0),
		unit("T1", "Tekigun", -10),
	}, {}, 30)
	expect(result.pairs).toEqual({ { a = "M1", b = "T1" }, { a = "M1", b = "T2" } })
end)

test(
	"離れている組（撤退で交戦から離れた部隊と、離れた相手）は交戦を始めず、その相手の交戦にも加わらない。ほかの相手とは組む",
	function()
		-- T1 は M1 から離れている。M1 とは組まず、もっと遠い M2 と組む
		local result = Kosen.match({
			unit("T1", "Tekigun", 0),
			unit("M1", "Mikatagun", 10),
			unit("M2", "Mikatagun", -20),
		}, {}, 30, { T1 = { M1 = true } })
		expect(result.pairs).toEqual({ { a = "M2", b = "T1" } })
		-- 離れた相手（M1）が交戦中でも、その交戦に加わらない
		local busy = Kosen.match({
			unit("T1", "Tekigun", 0),
			unit("M1", "Mikatagun", 10),
			unit("T9", "Tekigun", 15),
		}, { M1 = true, T9 = true }, 30, { M1 = { T1 = true } })
		expect(busy.pairs).toEqual({})
		-- 離れていない交戦中の相手（M2）の交戦には加わる（前はその手前で待った）
		local joined = Kosen.match({
			unit("T1", "Tekigun", 0),
			unit("M2", "Mikatagun", -10),
			unit("T9", "Tekigun", -15),
		}, { M2 = true, T9 = true }, 30, { T1 = { M1 = true } })
		expect(joined.pairs).toEqual({ { a = "M2", b = "T1" } })
	end
)

-- 同時に交戦する部隊（senjoStep・senjoPush。#89 の PM判断 2026-10-22 18:41「複数軍団同時に戦ってほしい」）

local function sideWith(heisu: number, shiki: number?, fraction: number?, strength: number?): Kosen.Side
	return { heisu = heisu, shiki = shiki or 50, fraction = fraction, strength = strength }
end

test("組が1つ（1対1）なら、senjoStep は step と同じ値になる", function()
	local cases: { { Kosen.Side } } = {
		{ sideWith(30), sideWith(30) },
		{ sideWith(30, 70), sideWith(25, 50) },
		{ sideWith(40, 50, 0.4), sideWith(20, 60, 0.9) },
		{ sideWith(30, 50, 0, 0.9), sideWith(30, 50, 0, 1) },
		{ sideWith(3), sideWith(3) },
		{ sideWith(1), sideWith(50) },
		{ sideWith(12.7, 55, 1.6), sideWith(30) },
	}
	for _, case in cases do
		for _, dt in { 0, 0.3, 0.5, 1.7, 6, 1000 } do
			local one = Kosen.step(case[1], case[2], dt, PARAMS)
			local many = Kosen.senjoStep({ A = case[1], B = case[2] }, { { a = "A", b = "B" } }, dt, PARAMS)
			expect(many.A.heisu).toBe(one.a.heisu)
			expect(many.B.heisu).toBe(one.b.heisu)
			expect(many.A.loss).toBe(one.a.loss)
			expect(many.B.loss).toBe(one.b.loss)
			expect(many.A.fraction).toBe(one.a.fraction)
			expect(many.B.fraction).toBe(one.b.fraction)
		end
	end
	-- 押す力も push と同じ（相手の兵数の比は 1）
	local push = Kosen.senjoPush({ A = sideWith(30, 70), B = sideWith(25) }, { { a = "A", b = "B" } }, PARAMS)
	expect(push.A.B).toBe(Kosen.push(sideWith(30, 70), sideWith(25), PARAMS))
	expect(push.B.A).toBe(Kosen.push(sideWith(25), sideWith(30, 70), PARAMS))
end)

test(
	"2対1では、1つの部隊の押す力を相手の兵数の比で分け、相手の数だけ増やさない。2つの部隊から受ける損害は和になる",
	function()
		-- 敵の部隊 T（30）が、味方の守備 S（20）と援軍 X（30）に同時に攻められる
		local sides = { T = sideWith(30), S = sideWith(20), X = sideWith(30) }
		local kumi = { { a = "S", b = "T" }, { a = "T", b = "X" } }
		local push = Kosen.senjoPush(sides, kumi, PARAMS)
		-- T の押す力は1回だけ（10 + 20 × 0.5 = 20）で、兵数の比 20:30 で S と X に分ける
		expect(push.T.S).toBeNear(20 * 20 / 50)
		expect(push.T.X).toBeNear(20 * 30 / 50)
		expect(push.T.S + push.T.X).toBeNear(Kosen.push(sides.T, sides.S, PARAMS))
		-- S と X は相手が T だけなので、それぞれの押す力を全部 T へ向ける
		expect(push.S.T).toBe(Kosen.push(sides.S, sides.T, PARAMS))
		expect(push.X.T).toBe(Kosen.push(sides.X, sides.T, PARAMS))
		-- 1秒の損害は、T は S と X の和、S と X は T の分けた分（MaxStep の刻みで兵数が減る前の最初の 0.5 秒で見る）
		local result = Kosen.senjoStep(sides, kumi, 0.5, PARAMS)
		local lossT = (push.S.T + push.X.T) * PARAMS.LossRate * 0.5
		expect(result.T.loss).toBe(math.floor(lossT))
		expect(result.T.fraction).toBeNear(lossT - math.floor(lossT))
		expect(result.S.fraction).toBeNear(push.T.S * PARAMS.LossRate * 0.5)
		expect(result.X.fraction).toBeNear(push.T.X * PARAMS.LossRate * 0.5)
		-- 同じ組を2回渡しても、押す力を2回数えない
		local twice = Kosen.senjoPush(sides, { kumi[1], kumi[2], { a = "T", b = "S" } }, PARAMS)
		expect(twice.T.S).toBeNear(push.T.S)
		expect(twice.S.T).toBe(push.S.T)
	end
)

test(
	"押す力の分け方: 相手の部隊1つと単騎の上忍1人を同じ1つに数え、数で等しく分ける（#102 の PM判断 2026-10-28 11:45）",
	function()
		local function wariai(butaiSu: number, tankiSu: number): { number }
			local butai, hitori = Kosen.wariaiOf(butaiSu, tankiSu)
			return { butai, hitori }
		end
		-- 相手が部隊だけ・将1人だけなら今までと同じ（1）
		expect(wariai(1, 0)).toEqual({ 1, 1 })
		expect(wariai(3, 0)[1]).toBe(1)
		expect(wariai(0, 1)).toEqual({ 0, 1 })
		-- 将2人なら1人に半分、部隊1つと将1人なら半分ずつ、部隊2つと将1人なら部隊の側に 2/3（兵数の比で分ける前）
		expect(wariai(0, 2)).toEqual({ 0, 0.5 })
		expect(wariai(1, 1)).toEqual({ 0.5, 0.5 })
		expect(wariai(2, 1)).toEqual({ 2 / 3, 1 / 3 })
		expect(wariai(1, 2)).toEqual({ 1 / 3, 1 / 3 })
		-- 相手がいなければ 0 と 1。負と端数は切り捨てる
		expect(wariai(0, 0)).toEqual({ 0, 1 })
		expect(wariai(-1, 1.9)).toEqual({ 0, 1 })
	end
)

test(
	"単騎の上忍も削る部隊（tankiSu）は、押す力を相手の部隊と将の数で分けた残りを相手の部隊へ向け、相手の部隊からの押す力は変わらない（#102 の PM判断 2026-10-28 11:45）",
	function()
		-- 敵の部隊 T（30）が味方の部隊 S（20）と交戦しながら、単騎の将1人にも削る相手に選ばれている
		local function sidesWith(tankiSu: number?): { [string]: Kosen.Side }
			local t = sideWith(30)
			t.tankiSu = tankiSu
			return { T = t, S = sideWith(20) }
		end
		local kumi = { { a = "S", b = "T" } }
		local full = Kosen.push(sideWith(30), sideWith(20), PARAMS)
		-- 将がいなければ（nil・0）今までと同じ値
		expect(Kosen.senjoPush(sidesWith(nil), kumi, PARAMS).T.S).toBe(full)
		expect(Kosen.senjoPush(sidesWith(0), kumi, PARAMS).T.S).toBe(full)
		-- 将1人なら半分、2人なら 1/3（前は将の数に関わらず満額）。S が T を押す力は変わらない
		local one = Kosen.senjoPush(sidesWith(1), kumi, PARAMS)
		expect(one.T.S).toBeNear(full / 2)
		expect(one.S.T).toBe(Kosen.push(sideWith(20), sideWith(30), PARAMS))
		expect(Kosen.senjoPush(sidesWith(2), kumi, PARAMS).T.S).toBeNear(full / 3)
		-- 相手の部隊が2つなら、部隊の側の 2/3 を相手の兵数の比で分ける
		local three = sidesWith(1)
		three.X = sideWith(30)
		local push = Kosen.senjoPush(three, { kumi[1], { a = "T", b = "X" } }, PARAMS)
		expect(push.T.S + push.T.X).toBeNear(Kosen.push(sideWith(30), sideWith(20), PARAMS) * 2 / 3)
		expect(push.T.S / push.T.X).toBeNear(20 / 30)
		-- 損害も分けた押す力で数える（最初の 0.5 秒）
		local result = Kosen.senjoStep(sidesWith(1), kumi, 0.5, PARAMS)
		expect(result.S.fraction).toBeNear(full / 2 * PARAMS.LossRate * 0.5)
		local lossT = Kosen.push(sideWith(20), sideWith(30), PARAMS) * PARAMS.LossRate * 0.5
		expect(result.T.loss).toBe(math.floor(lossT))
		expect(result.T.fraction).toBeNear(lossT - math.floor(lossT))
	end
)

-- 決着まで dt 秒ずつ戦わせ、組を外しながら（兵数 0 の部隊の組）、部隊ごとの兵数と、決着までの秒数を返す。
-- join は秒数から引く、その秒に足す組、leave は秒数から引く、その秒に外す部隊（撤退）
local function fight(
	start: { [string]: number },
	kumi: { Kosen.Pair },
	seconds: number,
	join: { [number]: Kosen.Pair }?,
	leave: { [number]: string }?
): ({ [string]: number }, { [string]: number })
	local heisu = table.clone(start)
	local fraction: { [string]: number } = {}
	local lost: { [string]: number } = {}
	for id in start do
		fraction[id] = 0
		lost[id] = 0
	end
	local active = table.clone(kumi)
	local dt = 0.5
	for step = 1, math.floor(seconds / dt) do
		local t = step * dt
		if join and join[t] then
			table.insert(active, join[t])
		end
		if leave and leave[t] then
			for index = #active, 1, -1 do
				if active[index].a == leave[t] or active[index].b == leave[t] then
					table.remove(active, index)
				end
			end
		end
		local sides: { [string]: Kosen.Side } = {}
		for id, value in heisu do
			sides[id] = { heisu = value, fraction = fraction[id], shiki = 50 }
		end
		local result = Kosen.senjoStep(sides, active, dt, PARAMS)
		for id, item in result do
			-- 兵数は増えず、受けた損害は兵数を超えない
			expect(item.heisu <= heisu[id]).toBe(true)
			expect(item.loss).toBe(heisu[id] - item.heisu)
			heisu[id] = item.heisu
			fraction[id] = item.fraction
			lost[id] += item.loss
		end
		for index = #active, 1, -1 do
			if heisu[active[index].a] <= 0 or heisu[active[index].b] <= 0 then
				table.remove(active, index)
			end
		end
	end
	return heisu, lost
end

test(
	"守備と援軍が同時に攻めると、守備だけのときより早く敵の部隊を削り、勝てない守備も勝てる",
	function()
		-- 守備 S（20）だけでは敵 T（30）に負ける
		local alone = fight({ S = 20, T = 30 }, { { a = "S", b = "T" } }, 120)
		expect(alone.S).toBe(0)
		expect(alone.T > 0).toBe(true)
		-- 援軍 X（20）も同時に攻めると勝ち、守備も残る
		local together = fight({ S = 20, T = 30, X = 20 }, { { a = "S", b = "T" }, { a = "T", b = "X" } }, 120)
		expect(together.T).toBe(0)
		expect(together.S > 0).toBe(true)
		expect(together.X > 0).toBe(true)
		-- 10 秒の時点の T の減りも、守備だけより多い
		local aloneT = fight({ S = 20, T = 30 }, { { a = "S", b = "T" } }, 10).T
		local togetherT = fight({ S = 20, T = 30, X = 20 }, { { a = "S", b = "T" }, { a = "T", b = "X" } }, 10).T
		expect(togetherT < aloneT).toBe(true)
	end
)

test(
	"援軍が途中で加わっても、それまでの交戦の兵数と端数を続け、加わった後に減りが速くなる",
	function()
		local before = fight({ S = 30, T = 30, X = 30 }, { { a = "S", b = "T" } }, 5)
		-- 5 秒までは S と T だけ（X は加わる前なので減らない）
		expect(before.X).toBe(30)
		local joined, lost = fight(
			{ S = 30, T = 30, X = 30 },
			{ { a = "S", b = "T" } },
			10,
			{ [5.5] = { a = "T", b = "X" } }
		)
		local alone = fight({ S = 30, T = 30, X = 30 }, { { a = "S", b = "T" } }, 10)
		-- 加わった後は T の減りが速く、S の減りは遅い（T の押す力が X にも分かれる）
		expect(joined.T < alone.T).toBe(true)
		expect(joined.S >= alone.S).toBe(true)
		expect(joined.X < 30).toBe(true)
		-- 兵数は始めの兵数 − 受けた損害で、二重に減らない
		for id, value in joined do
			expect(value).toBe(30 - lost[id])
		end
	end
)

test(
	"援軍が途中で撤退しても、残る守備と敵の交戦は続き、撤退した援軍は減らなくなる",
	function()
		local leftAt, leftLost = fight({ S = 30, T = 40, X = 30 }, { { a = "S", b = "T" }, { a = "T", b = "X" } }, 6)
		local after, lost = fight({ S = 30, T = 40, X = 30 }, { { a = "S", b = "T" }, { a = "T", b = "X" } }, 12, nil, {
			[6.5] = "X",
		})
		-- 撤退した X は 6 秒の兵数のまま、S と T は減り続ける
		expect(after.X).toBe(leftAt.X)
		expect(lost.X).toBe(leftLost.X)
		expect(after.S < leftAt.S).toBe(true)
		expect(after.T < leftAt.T).toBe(true)
		for id, value in after do
			expect(value).toBe((if id == "T" then 40 else 30) - lost[id])
		end
	end
)

test(
	"相手の1つが倒れても、ほかの組は同じ刻みから続ける。どの組にも入らない部隊は兵数も端数も変えない",
	function()
		-- S（1、端数 0.95）は最初の刻みで倒れる（T の押す力は兵数の比で S に 1/31 しか向かないが、端数と足して 1 を超える）。
		-- X と T の組はそのまま続く
		local sides = {
			S = sideWith(1, 50, 0.95),
			T = sideWith(30),
			X = sideWith(30),
			Y = sideWith(30, 50, 0.7),
		}
		local result = Kosen.senjoStep(sides, { { a = "S", b = "T" }, { a = "T", b = "X" } }, 3, PARAMS)
		expect(result.S.heisu).toBe(0)
		expect(result.S.fraction).toBe(0)
		expect(result.X.loss > 0).toBe(true)
		expect(result.T.loss > 0).toBe(true)
		expect(result.Y.heisu).toBe(30)
		expect(result.Y.loss).toBe(0)
		expect(result.Y.fraction).toBe(0.7)
		-- 引数の表は書き換えない
		expect(sides.T.heisu).toBe(30)
		expect(sides.S.fraction).toBe(0.95)
	end
)

local function jonin(gun: "Mikatagun" | "Tekigun", shiki: number, scale: number?): Kosen.JoninSide
	local k = scale or 1
	return { gun = gun, health = 600 * k, attack = 14 * k, defense = 12 * k, shiki = shiki }
end

-- 決着するまで 0.5 秒ずつ戦わせ、勝者と両方の体力を返す
local function fightJonin(a: Kosen.JoninSide, b: Kosen.JoninSide): (Kosen.Winner?, number, number)
	local sideA, sideB = table.clone(a), table.clone(b)
	for _ = 1, 2000 do
		local result = Kosen.joninStep(sideA, sideB, 0.5, PARAMS)
		sideA.health, sideB.health = result.a, result.b
		if result.winner then
			return result.winner, result.a, result.b
		end
	end
	return nil, sideA.health, sideB.health
end

test("士気の差がしきい値未満なら、味方軍の上忍は敵の上忍を削れない", function()
	local mikata = jonin("Mikatagun", 65, 0.9)
	local teki = jonin("Tekigun", 50)
	local result = Kosen.joninStep(mikata, teki, 10, PARAMS)
	expect(result.b).toBe(600)
	expect(result.a < mikata.health).toBe(true)
	expect(Kosen.joninDamage(mikata, teki, PARAMS)).toBe(0)
	local winner = fightJonin(mikata, teki)
	expect(winner).toBe("B")
end)

test("士気の差がしきい値以上なら、味方軍の上忍が敵の上忍を倒せる", function()
	local mikata = jonin("Mikatagun", 80, 0.9)
	local teki = jonin("Tekigun", 50)
	expect(Kosen.joninDamage(mikata, teki, PARAMS) > 0).toBe(true)
	local winner, healthA, healthB = fightJonin(mikata, teki)
	expect(winner).toBe("A")
	expect(healthA > 0).toBe(true)
	expect(healthB).toBe(0)
end)

test("同じ能力値と士気なら、敵軍の上忍が勝つ", function()
	local winner, healthA, healthB = fightJonin(jonin("Mikatagun", 50), jonin("Tekigun", 50))
	expect(winner).toBe("B")
	expect(healthA).toBe(0)
	expect(healthB).toBe(600)
	-- 敵軍の上忍は士気で負けていても味方を削る
	local behind = jonin("Tekigun", 20)
	expect(Kosen.joninDamage(behind, jonin("Mikatagun", 80), PARAMS) > 0).toBe(true)
end)

test(
	"上忍同士の戦いは、経過時間が 0 なら体力が変わらず、引数の表も書き換えない",
	function()
		local a, b = jonin("Mikatagun", 90), jonin("Tekigun", 50)
		local still = Kosen.joninStep(a, b, 0, PARAMS)
		expect(still.a).toBe(600)
		expect(still.b).toBe(600)
		expect(still.winner).toBe(nil)
		Kosen.joninStep(a, b, 30, PARAMS)
		expect(a.health).toBe(600)
		expect(b.health).toBe(600)
	end
)

-- 部隊 ID から、率いて戦える上忍を引く関数（表に無い部隊は上忍がいないか、倒れているか離れている）
local function leaders(map: { [string]: string }): (butaiId: string) -> string?
	return function(butaiId: string): string?
		return map[butaiId]
	end
end

local function neraiText(pairs: { Kosen.Pair }): string
	local list = {}
	for _, pair in pairs do
		table.insert(list, `{pair.a}>{pair.b}`)
	end
	return table.concat(list, ",")
end

local function count(map: { [string]: number }): number
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

test("上忍同士の狙い: 1対1 の交戦では、互いの部隊の上忍を狙い合う", function()
	local list: { Kosen.JoninKoho } = {
		{ id = "J1", aite = { "Mikata1" } },
		{ id = "J3", aite = { "Teki1" } },
	}
	local nerai = Kosen.joninNerai(list, leaders({ Teki1 = "J1", Mikata1 = "J3" }))
	expect(neraiText(nerai)).toBe("J1>J3,J3>J1")
end)

test(
	"上忍同士の狙い: 交戦の相手が無いか、相手の部隊に戦える上忍がいなければ狙わない",
	function()
		expect(#Kosen.joninNerai({}, leaders({}))).toBe(0)
		local list: { Kosen.JoninKoho } = {
			{ id = "J1", aite = {} },
			-- 相手の守備（上忍なし）とだけ交戦している
			{ id = "J3", aite = { "Shubi" } },
		}
		expect(#Kosen.joninNerai(list, leaders({ Teki1 = "J1", Mikata1 = "J3" }))).toBe(0)
	end
)

test(
	"上忍同士の狙い: 最初の相手の上忍を先に、いなければ相手の一覧の順で次の相手の上忍を狙う",
	function()
		-- Teki1（J1）は守備 Mikata2（上忍なし）と Mikata1（J3）、Mikata1 は Teki3（上忍が倒れたか離れた）と Teki1
		local list: { Kosen.JoninKoho } = {
			{ id = "J1", aite = { "Mikata2", "Mikata1" } },
			{ id = "J3", aite = { "Teki3", "Teki1" } },
		}
		expect(neraiText(Kosen.joninNerai(list, leaders({ Teki1 = "J1", Mikata1 = "J3" })))).toBe("J1>J3,J3>J1")
		-- 最初の相手に上忍がいれば、2番目の相手の上忍は狙わない
		local first: { Kosen.JoninKoho } = {
			{ id = "J1", aite = { "Mikata1", "Mikata2" } },
		}
		expect(neraiText(Kosen.joninNerai(first, leaders({ Mikata1 = "J3", Mikata2 = "J2" })))).toBe("J1>J3")
		-- 引数の表は書き換えない
		expect(#list[1].aite).toBe(2)
		expect(list[1].aite[1]).toBe("Mikata2")
	end
)

test(
	"上忍同士の狙い: 2人の上忍が1人の上忍を同時に狙ってよく、狙われた上忍は自分の最初の相手の1人だけを狙う",
	function()
		-- Mikata1（J3）と Mikata2（J2）が同じ Teki1（J1）と交戦している
		local list: { Kosen.JoninKoho } = {
			{ id = "J3", aite = { "Teki1" } },
			{ id = "J2", aite = { "Teki1" } },
			{ id = "J1", aite = { "Mikata1", "Mikata2" } },
		}
		local nerai = Kosen.joninNerai(list, leaders({ Teki1 = "J1", Mikata2 = "J2", Mikata1 = "J3" }))
		expect(neraiText(nerai)).toBe("J3>J1,J2>J1,J1>J3")
	end
)

test(
	"上忍同士の狙い: 狙っていた上忍が倒れたら、交戦の相手のうち残る上忍を狙う",
	function()
		local list: { Kosen.JoninKoho } = {
			{ id = "J2", aite = { "Teki1" } },
			{ id = "J1", aite = { "Mikata1", "Mikata2" } },
		}
		-- Mikata1 の上忍 J3 は倒れた（joninOf が引かない）
		local nerai = Kosen.joninNerai(list, leaders({ Teki1 = "J1", Mikata2 = "J2" }))
		expect(neraiText(nerai)).toBe("J2>J1,J1>J2")
	end
)

test("上忍同士の攻撃: 互いを狙い合う1対1なら joninStep と同じ値", function()
	local a, b = jonin("Mikatagun", 90), jonin("Tekigun", 50)
	local sides = { J3 = a, J1 = b }
	local health = Kosen.joninSenjoStep(sides, { { a = "J3", b = "J1" }, { a = "J1", b = "J3" } }, 2, PARAMS)
	local step = Kosen.joninStep(a, b, 2, PARAMS)
	expect(health.J3).toBe(step.a)
	expect(health.J1).toBe(step.b)
	expect(count(health)).toBe(2)
end)

test(
	"上忍同士の攻撃: 2人が1人を攻めると、攻めた2人の攻撃は1回ずつ数え、攻められた上忍の攻撃は狙った1人へ1回だけ向く",
	function()
		local mikata1, mikata2, teki = jonin("Mikatagun", 90), jonin("Mikatagun", 90, 0.9), jonin("Tekigun", 50)
		local sides = { J3 = mikata1, J2 = mikata2, J1 = teki }
		local nerai = { { a = "J3", b = "J1" }, { a = "J2", b = "J1" }, { a = "J1", b = "J3" } }
		local health = Kosen.joninSenjoStep(sides, nerai, 2, PARAMS)
		local damageToTeki = (Kosen.joninDamage(mikata1, teki, PARAMS) + Kosen.joninDamage(mikata2, teki, PARAMS)) * 2
		expect(math.abs(health.J1 - (teki.health - damageToTeki)) < 1e-9).toBe(true)
		-- 1対1 の J3 と同じだけ削られ、J2 は攻められない
		expect(health.J3).toBe(Kosen.joninStep(mikata1, teki, 2, PARAMS).a)
		expect(health.J2).toBe(nil)
		-- 1対1 より敵の上忍が早く削れる
		expect(health.J1 < Kosen.joninStep(mikata1, teki, 2, PARAMS).b).toBe(true)
	end
)

test(
	"上忍同士の攻撃: 経過時間が 0 なら体力が変わらず、表に無い上忍の攻撃は数えず、引数の表も書き換えない",
	function()
		local a, b = jonin("Mikatagun", 90), jonin("Tekigun", 50)
		local sides = { J3 = a, J1 = b }
		local nerai = { { a = "J3", b = "J1" }, { a = "J1", b = "J3" }, { a = "X", b = "J1" }, { a = "J1", b = "Y" } }
		local still = Kosen.joninSenjoStep(sides, nerai, 0, PARAMS)
		expect(still.J3).toBe(600)
		expect(still.J1).toBe(600)
		local health = Kosen.joninSenjoStep(sides, nerai, 2, PARAMS)
		local step = Kosen.joninStep(a, b, 2, PARAMS)
		expect(health.J1).toBe(step.b)
		expect(health.J3).toBe(step.a)
		expect(health.Y).toBe(nil)
		expect(a.health).toBe(600)
		expect(b.health).toBe(600)
		expect(#nerai).toBe(4)
	end
)

test("上忍同士の攻撃: 体力は 0 より下がらない", function()
	local a, b = jonin("Mikatagun", 90), jonin("Tekigun", 50)
	local health = Kosen.joninSenjoStep({ J3 = a, J1 = b }, { { a = "J1", b = "J3" } }, 10000, PARAMS)
	expect(health.J3).toBe(0)
	expect(health.J1).toBe(nil)
end)
