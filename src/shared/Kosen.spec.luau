--!strict
local Config = require("./Config")
local Kosen = require("./Kosen")
local Kotaisen = require("./Kotaisen")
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

test("兵数は負にならず、0 になった側が負ける", function()
	local result = Kosen.step(side(1), side(50), 100, PARAMS)
	expect(result.a.heisu).toBe(0)
	expect(result.a.loss).toBe(1)
	expect(result.b.heisu > 0).toBe(true)
	expect(result.settled).toBe(true)
	expect(result.winner).toBe("B")
	expect(result.a.push).toBe(0)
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

test("距離が同じ組は部隊 ID の順に決める", function()
	local result = Kosen.match({
		unit("T2", "Tekigun", 10),
		unit("M1", "Mikatagun", 0),
		unit("T1", "Tekigun", -10),
	}, {}, 30)
	expect(result.pairs).toEqual({ { a = "M1", b = "T1" }, { a = "M1", b = "T2" } })
end)

-- 同時に交戦する部隊（senjoStep・senjoPush。#89 の PM判断 2026-10-22 18:41「複数軍団同時に戦ってほしい」）

local function sideWith(heisu: number, shiki: number?, fraction: number?, strength: number?): Kosen.Side
	return { heisu = heisu, shiki = shiki or 50, fraction = fraction, strength = strength }
end

test(
	"両軍の個体が出ている交戦では、出ている個体は計算で倒れず、出ていない兵だけが減る",
	function()
		local sides = { a = sideWith(400), b = sideWith(45) }
		local kumi = { { a = "a", b = "b" } }
		local a: Kotaisen.Kotai = { deteiru = 9, kirikomi = 5 }
		-- b は全員が出ていて、相手を持つのは 5 体だけ
		local subete = Kotaisen.senjoStep(sides, { a = a, b = { deteiru = 45, kirikomi = 5 } }, kumi, 10, PARAMS)
		expect(subete.b.heisu).toBe(45)
		local ichibu = Kotaisen.senjoStep(sides, { a = a, b = { deteiru = 40, kirikomi = 5 } }, kumi, 100, PARAMS)
		expect(ichibu.b.heisu).toBe(40)
		-- 相手の個体が 1 体も出ていなければ、相手を持たない個体も計算に入る
		local tooku = Kotaisen.senjoStep(sides, { b = { deteiru = 45, kirikomi = 0 } }, kumi, 10, PARAMS)
		expect(tooku.b.heisu < 45).toBe(true)
	end
)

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

test("上忍同士の狙い: 1対1 の交戦では、互いの部隊の上忍を狙い合う", function()
	local list: { Kosen.JoninKoho } = {
		{ id = "J1", aite = { "Mikata1" } },
		{ id = "J3", aite = { "Teki1" } },
	}
	local nerai = Kosen.joninNerai(list, leaders({ Teki1 = "J1", Mikata1 = "J3" }))
	expect(neraiText(nerai)).toBe("J1>J3,J3>J1")
end)

test(
	"個体の1撃の倍率は、見えている数でなく兵数の比で戦えるように上がり、上限で止まる",
	function()
		local zensen = table.clone(Config.Zensen)
		zensen.KaseiPerAite, zensen.HikaeKogekiMax = 3, 6
		zensen.Damage, zensen.AttackInterval, zensen.AttackRandom = 3, 1.5, 1
		local kosen = table.clone(PARAMS)
		kosen.LossRate = 0.02
		local function bai(heisu: number, deteiru: number, aiteHeisu: number, aiteDeteiru: number): number
			local a, b = { heisu = heisu, deteiru = deteiru }, { heisu = aiteHeisu, deteiru = aiteDeteiru }
			return math.round(Kotaisen.hikaeBai(a, b, zensen, kosen) * 100) / 100
		end
		-- 全員が出ていれば 1 倍。兵数が同じで見えている数が 9 と 100 なら、相手は 1 体に 3 体まで（27 体）なので 3 倍
		expect(bai(45, 45, 45, 45)).toBe(1)
		expect(bai(100, 9, 100, 100)).toBe(3)
		expect(bai(100, 100, 100, 9)).toBe(1)
		expect(bai(1000, 5, 10, 10)).toBe(6)
		-- 誰も出ていなければ 1 倍
		expect(bai(10, 0, 10, 10)).toBe(1)
	end
)

test(
	"上忍同士の攻撃: 体の出ている将への攻撃はデータで数えない。体力は 0 より下がらない",
	function()
		-- J3 だけ体が出ている。J3 への攻撃は数えず、体の出ていない J1 への J3 の攻撃は残す
		local function mieruKa(id: string): boolean
			return id == "J3"
		end
		local nerai = { { a = "J1", b = "J3" }, { a = "J3", b = "J1" }, { a = "J2", b = "J3" } }
		local data = Kosen.joninDataNerai(nerai, mieruKa)
		expect(neraiText(data)).toBe("J3>J1")
		expect(#nerai).toBe(3)
		local a, b = jonin("Mikatagun", 90), jonin("Tekigun", 50)
		local health = Kosen.joninSenjoStep({ J3 = a, J1 = b }, data, 10000, PARAMS)
		expect(health.J1).toBe(0)
		expect(health.J3).toBe(nil)
	end
)

test(
	"頭と囲まれた将の組: 相手のいない側だけに攻撃を足し、倒れた将の組は足さない",
	function()
		local function subete(_id: string): boolean
			return true
		end
		-- どちらの隊も尽きて組が無い。頭 2 人は将を攻め、将は ID の小さい頭を攻める
		expect(neraiText(Kosen.kumiTasu({}, { T2 = "J1", T1 = "J1" }, subete))).toBe("T1>J1,J1>T1,T2>J1")
		-- 部隊の交戦で相手がいる側は、その相手のまま
		local nerai = { { a = "J1", b = "T9" } }
		expect(neraiText(Kosen.kumiTasu(nerai, { T1 = "J1" }, subete))).toBe("J1>T9,T1>J1")
		expect(#nerai).toBe(1)
		local kekka = Kosen.kumiTasu({}, { T1 = "J1" }, function(id: string): boolean
			return id ~= "T1"
		end)
		expect(#kekka).toBe(0)
	end
)
