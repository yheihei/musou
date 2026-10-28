--!strict
local Config = require("./Config")
local Gun = require("./Gun")
local Kosen = require("./Kosen")
local Kotaisen = require("./Kotaisen")
local Tanki = require("./Tanki")
local TankiSenjo = require("./TankiSenjo")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、技の倍率を固定する
local PARAMS: Tanki.Params = { Power = 1.25, Kogekisha = 4, SemeBairitsu = 4 }
local KYORI = 30
local DT = 0.5

-- 単騎の上忍。能力値は Config.luau の Stats 節の Jonin（味方軍も倍率を掛けない）、士気は shiki
local function jonin(id: string, gun: Gun.Gun, x: number, z: number, shiki: number, health: number?): TankiSenjo.Jonin
	local stats = Config.Stats.Jonin
	return {
		id = id,
		side = {
			gun = gun,
			health = health or stats.MaxHealth,
			attack = stats.Attack,
			defense = stats.Defense,
			shiki = shiki,
		},
		position = { x = x, z = z },
	}
end

local function butai(id: string, gun: Gun.Gun, x: number, z: number, heisu: number, shiki: number): TankiSenjo.Butai
	return {
		id = id,
		gun = gun,
		position = { x = x, z = z },
		side = { heisu = heisu, shiki = shiki, strength = 1, shihaiArea = 1 },
	}
end

-- list と butaiList を seconds 秒、DT 秒ずつ戦わせ、上忍の記録・体力と部隊の兵数を次の間隔へ引き継ぐ（JoninService の
-- fightTanki と同じ）。間隔ごとの結果の並びを返す
local function tatakau(
	list: { TankiSenjo.Jonin },
	butaiList: { TankiSenjo.Butai },
	seconds: number
): { TankiSenjo.Result }
	local results: { TankiSenjo.Result } = {}
	for _ = 1, math.round(seconds / DT) do
		local result = TankiSenjo.step(list, butaiList, DT, KYORI, PARAMS)
		table.insert(results, result)
		for _, item in list do
			item.mae = result.aite[item.id]
			item.side.health = result.health[item.id] or item.side.health
		end
		for _, item in butaiList do
			item.side.heisu -= result.loss[item.id] or 0
		end
	end
	return results
end

local function find(list: { TankiSenjo.Jonin }, id: string): TankiSenjo.Jonin
	for _, item in list do
		if item.id == id then
			return item
		end
	end
	error(`{id} がいない`)
end

test(
	"三者交戦: 部隊と戦う単騎の将を、相手の軍の単騎の将が片方向に攻める。部隊との戦いの記録と端数は替わらず、部隊の兵は減り続ける（#102 の PM判断 2026-10-28 09:45 の4）",
	function()
		-- 味方将 A の 30 の内に、敵の部隊 X（A に近い）と敵の単騎の将 B（A が一番近い相手）。士気は両軍 50
		local function scene(order: { string }): ({ TankiSenjo.Jonin }, { TankiSenjo.Butai })
			local all = {
				A = jonin("A", "Mikatagun", 0, 0, 50, 600),
				B = jonin("B", "Tekigun", 0, 20, 50),
			}
			local list: { TankiSenjo.Jonin } = {}
			for _, id in order do
				table.insert(list, all[id])
			end
			return list, { butai("X", "Tekigun", 10, 0, 30, 50) }
		end
		-- B がいないときの A と X
		local soloList, soloButai = scene({ "A" })
		local solo = tatakau(soloList, soloButai, 20)
		local soloA = find(soloList, "A").side.health
		local soloX = soloButai[1].side.heisu
		expect(soloX < 30).toBe(true)
		expect(soloA < 600).toBe(true)
		-- B の攻撃は1回の間隔に1回（味方将の防御で軽くする。敵軍の将に士気の条件は無い）
		local bSide = jonin("B", "Tekigun", 0, 20, 50).side
		local aSide = jonin("A", "Mikatagun", 0, 0, 50, 600).side
		local bDamage = Kosen.joninDamage(bSide, aSide) * DT
		expect(bDamage > 0).toBe(true)
		-- 並びが A・B でも B・A でも同じ
		for _, order in { { "A", "B" }, { "B", "A" } } do
			local list, butaiList = scene(order)
			local results = tatakau(list, butaiList, 20)
			for i, result in results do
				-- A の相手は X のまま（B に奪われない）で、端数は B がいないときと同じに続く
				expect(result.aite.A).toEqual(solo[i].aite.A)
				expect(result.aite.A.kind).toBe("Butai")
				expect(result.aite.A.id).toBe("X")
				-- B は A を片方向に攻め、A を攻めたのは B の1回だけ
				expect(result.aite.B).toEqual({ kind = "Jonin", id = "A", fraction = 0 })
				expect(result.kogekisha.A).toEqual({ "B" })
				expect(result.kogekisha.B).toBe(nil)
				-- X の兵の減りは B がいないときと同じ
				expect(result.loss.X).toBe(solo[i].loss.X)
			end
			-- X の兵は B がいないときと同じだけ減る（前は、6801ad3 より前は A の後の B に A の記録を上書きされ、6801ad3 の後も
			-- B が先の並びでは A が B と組まされて、どちらも 30 のまま）
			expect(butaiList[1].side.heisu).toBe(soloX)
			-- A は X に削られた分と B の攻撃の分を1回ずつ失う
			expect(find(list, "A").side.health).toBeNear(soloA - bDamage * #results, 1e-6)
			-- A は B へ反撃しない（同じ士気の味方将はもともと敵将を削れないので、次の件の敵将でも見る）
			expect(find(list, "B").side.health).toBe(Config.Stats.Jonin.MaxHealth)
		end
	end
)

test(
	"三者交戦: 部隊と戦う敵将は、片方向に攻めてくる味方将へ反撃せず、部隊への損害も二重に数えない",
	function()
		-- 敵将 A（士気 50）が味方の部隊 X（士気 80）と戦い、味方将 B（味方軍の士気 80。敵将を削れる）が A を攻める
		local function scene(withB: boolean): ({ TankiSenjo.Jonin }, { TankiSenjo.Butai })
			local list = { jonin("A", "Tekigun", 0, 0, 50) }
			if withB then
				table.insert(list, jonin("B", "Mikatagun", 0, 20, 80))
			end
			return list, { butai("X", "Mikatagun", 10, 0, 30, 80) }
		end
		local soloList, soloButai = scene(false)
		tatakau(soloList, soloButai, 20)
		local list, butaiList = scene(true)
		local results = tatakau(list, butaiList, 20)
		local bDamage = Kosen.joninDamage(jonin("B", "Mikatagun", 0, 20, 80).side, jonin("A", "Tekigun", 0, 0, 50).side)
			* DT
		expect(bDamage > 0).toBe(true)
		-- B は削られない（A の攻撃は X へだけ向く。X は B と戦っていない）
		expect(list[2].side.health).toBe(Config.Stats.Jonin.MaxHealth)
		expect(results[1].health.B).toBe(nil)
		-- X の兵は B がいないときと同じ
		expect(butaiList[1].side.heisu).toBe(soloButai[1].side.heisu)
		expect(butaiList[1].side.heisu < 30).toBe(true)
		-- A は X の分と B の分を1回ずつ失う
		expect(list[1].side.health).toBeNear(soloList[1].side.health - bDamage * #results, 1e-6)
	end
)

test(
	"攻める側は1回に1回、攻められる側の人数に上限は無い（2人の将が1人の将を同時に攻める。#89 と同じ）",
	function()
		local list = {
			jonin("A", "Mikatagun", 0, 0, 50, 600),
			jonin("B1", "Tekigun", 0, 20, 50),
			jonin("B2", "Tekigun", -20, 0, 50),
		}
		local butaiList = { butai("X", "Tekigun", 10, 0, 30, 50) }
		local result = TankiSenjo.step(list, butaiList, DT, KYORI, PARAMS)
		local alone = Tanki.step(list[1].side, butaiList[1].side, DT, PARAMS)
		local each = Kosen.joninDamage(list[2].side, list[1].side) * DT
		expect(result.aite.B1).toEqual({ kind = "Jonin", id = "A", fraction = 0 })
		expect(result.aite.B2).toEqual({ kind = "Jonin", id = "A", fraction = 0 })
		expect(result.kogekisha.A).toEqual({ "B1", "B2" })
		-- A は X の分と、B1・B2 の攻撃を1回ずつ失い、A の攻撃は X へだけ向く
		expect(result.health.A).toBeNear(alone.health - each * 2, 1e-9)
		expect(result.aite.A).toEqual({ kind = "Butai", id = "X", fraction = alone.fraction })
		expect(result.loss.X or 0).toBe(alone.loss)
		expect(result.health.B1).toBe(nil)
		expect(result.health.B2).toBe(nil)
	end
)

test(
	"互いに選び合う2人は、前の上忍同士の戦い（Kosen.joninStep）と同じ値。隙の間の側は相手を削らない",
	function()
		local a = jonin("A", "Tekigun", 0, 0, 50, 300)
		local b = jonin("B", "Mikatagun", 10, 0, 80, 300)
		local base = Kosen.joninStep(a.side, b.side, DT)
		expect(base.a < 300).toBe(true)
		expect(base.b < 300).toBe(true)
		local result = TankiSenjo.step({ a, b }, {}, DT, KYORI, PARAMS)
		expect(result.aite.A).toEqual({ kind = "Jonin", id = "B", fraction = 0 })
		expect(result.aite.B).toEqual({ kind = "Jonin", id = "A", fraction = 0 })
		expect(result.health.A).toBe(base.a)
		expect(result.health.B).toBe(base.b)
		expect(result.kogekisha.A).toEqual({ "B" })
		expect(result.kogekisha.B).toEqual({ "A" })
		-- 並びが逆でも同じ
		local gyaku = TankiSenjo.step({ b, a }, {}, DT, KYORI, PARAMS)
		expect(gyaku.health).toEqual(result.health)
		-- A が隙の間なら B は減らず、A は同じだけ減る（相手には選び続ける）
		a.tomaru = true
		local tomaru = TankiSenjo.step({ a, b }, {}, DT, KYORI, PARAMS)
		expect(tomaru.health.A).toBe(base.a)
		expect(tomaru.health.B).toBe(nil)
		expect(tomaru.aite.A).toEqual({ kind = "Jonin", id = "B", fraction = 0 })
		expect(tomaru.kogekisha.B).toBe(nil)
		-- B が隙の間なら A は減らない
		a.tomaru = nil
		b.tomaru = true
		local tomaruB = TankiSenjo.step({ a, b }, {}, DT, KYORI, PARAMS)
		expect(tomaruB.health.A).toBe(nil)
		expect(tomaruB.health.B).toBe(base.b)
		-- 隙の側が倒れるまで攻められても 0 で止まる
		b.tomaru = nil
		a.tomaru = true
		a.side.health = 1
		expect(TankiSenjo.step({ a, b }, {}, 60, KYORI, PARAMS).health.A).toBe(0)
	end
)

test(
	"選んだ相手は押し付けない: A が一番近い B を選んでも、B は B に一番近い部隊 Y と戦い続け、A は B を片方向に攻める",
	function()
		-- A（敵将）から B（味方将）は 10、B から部隊 Y（敵）は 5。前は並びで先の A が B と組み、B は Y と戦わなかった
		local a = jonin("A", "Tekigun", 0, 0, 50)
		local b = jonin("B", "Mikatagun", 10, 0, 50)
		local y = butai("Y", "Tekigun", 15, 0, 30, 50)
		local result = TankiSenjo.step({ a, b }, { y }, DT, KYORI, PARAMS)
		local alone = Tanki.step(b.side, y.side, DT, PARAMS)
		expect(result.aite.A).toEqual({ kind = "Jonin", id = "B", fraction = 0 })
		expect(result.aite.B).toEqual({ kind = "Butai", id = "Y", fraction = alone.fraction })
		expect(result.kogekisha.B).toEqual({ "A" })
		expect(result.kogekisha.A).toBe(nil)
		-- B は Y の分と A の攻撃の分を失い、A は削られない（同じ士気の味方将は敵将を削れないうえ、B は Y を攻めている）
		expect(result.health.B).toBeNear(alone.health - Kosen.joninDamage(a.side, b.side) * DT, 1e-9)
		expect(result.health.A).toBe(nil)
	end
)

test(
	"同じ部隊を2人が選ぶと、並びの順に前の上忍が減らした後の兵数で戦い、兵が尽きた部隊は後の上忍の候補に入れない",
	function()
		-- 兵 1 の部隊 Y を、端数 0.99 を持ち越した A1 が先に倒す。A2 の候補に Y は入らず、次に近い敵将 C を攻める
		local a1 = jonin("A1", "Mikatagun", 0, 0, 50)
		a1.mae = { kind = "Butai", id = "Y", fraction = 0.99 }
		local a2 = jonin("A2", "Mikatagun", 0, 10, 50)
		local c = jonin("C", "Tekigun", 0, 30, 50)
		local y = butai("Y", "Tekigun", 0, 5, 1, 50)
		local result = TankiSenjo.step({ a1, a2, c }, { y }, DT, KYORI, PARAMS)
		expect(result.loss.Y).toBe(1)
		expect(result.aite.A1).toEqual({ kind = "Butai", id = "Y", fraction = 0 })
		expect(result.aite.A2).toEqual({ kind = "Jonin", id = "C", fraction = 0 })
		-- 引数の表は書き換えない
		expect(y.side.heisu).toBe(1)
		expect(a1.mae).toEqual({ kind = "Butai", id = "Y", fraction = 0.99 })
	end
)

test(
	"前の相手と違う相手を選んだら端数は 0 から。間を壁が隔てる相手は選ばず、隔てられた相手を返す",
	function()
		local a = jonin("A", "Mikatagun", 0, 0, 50)
		a.mae = { kind = "Butai", id = "Z", fraction = 0.5 }
		local y = butai("Y", "Tekigun", 10, 0, 30, 50)
		local alone = Tanki.step(a.side, y.side, DT, PARAMS)
		local result = TankiSenjo.step({ a }, { y }, DT, KYORI, PARAMS)
		expect(result.aite.A).toEqual({ kind = "Butai", id = "Y", fraction = alone.fraction })
		-- x = 5 に壁があるとみなすと、Y も選ばない
		a.kabe = function(ax: number, _az: number, bx: number, _bz: number): boolean
			return not ((ax < 5) ~= (bx < 5))
		end
		local hedate = TankiSenjo.step({ a }, { y }, DT, KYORI, PARAMS)
		expect(hedate.aite.A).toBe(nil)
		expect(hedate.saegirare.A).toEqual({ { kind = "Butai", id = "Y", saegirare = "Kabe" } })
		expect(hedate.loss.Y).toBe(nil)
		expect(hedate.health.A).toBe(nil)
		-- 経った時間が 0 なら何もしない
		a.kabe = nil
		expect(TankiSenjo.step({ a }, { y }, 0, KYORI, PARAMS)).toEqual({
			aite = {},
			saegirare = {},
			health = {},
			loss = {},
			kogekisha = {},
			wariai = {},
			kirikomi = {},
		})
	end
)

test(
	"撤退か突破で歩く単騎の将と、戦いから離れた相手（hanare）は、どちらからも戦う相手に選ばず、削り合わない。離れていない相手とは戦う（#102 の PM判断 2026-10-28 09:45 の2）",
	function()
		-- 撤退する敵将 A が、元の攻め先の守備 X と、後ろの味方将 B から離れる。前の Y（帰り道を塞ぐ部隊）からは離れない
		local ridatsu: { [string]: { [string]: boolean } } = { A = { X = true, B = true } }
		local function hanareOf(id: string): (aiteId: string) -> boolean
			return function(aiteId: string): boolean
				local fromA, fromB = ridatsu[id], ridatsu[aiteId]
				return (fromA ~= nil and fromA[aiteId] == true) or (fromB ~= nil and fromB[id] == true)
			end
		end
		local function scene(withY: boolean): ({ TankiSenjo.Jonin }, { TankiSenjo.Butai })
			local a = jonin("A", "Tekigun", 0, 0, 50, 600)
			local b = jonin("B", "Mikatagun", 0, 10, 50)
			a.mae = { kind = "Butai", id = "X", fraction = 0.2 }
			a.hanare = hanareOf("A")
			b.hanare = hanareOf("B")
			local butaiList = { butai("X", "Mikatagun", 5, 0, 30, 50) }
			if withY then
				table.insert(butaiList, butai("Y", "Mikatagun", 0, -25, 30, 50))
			end
			return { a, b }, butaiList
		end

		local list, butaiList = scene(false)
		local results = tatakau(list, butaiList, 5)
		for _, result in results do
			expect(result.aite.A).toBe(nil)
			expect(result.aite.B).toBe(nil)
			expect(result.kogekisha.A).toBe(nil)
		end
		expect(find(list, "A").side.health).toBe(600)
		expect(butaiList[1].side.heisu).toBe(30)

		-- 離れていない前の部隊 Y とは戦う（帰り道を塞ぐ相手）。X の兵は減らない
		list, butaiList = scene(true)
		results = tatakau(list, butaiList, 5)
		expect(results[#results].aite.A.id).toBe("Y")
		expect(butaiList[1].side.heisu).toBe(30)
		expect(butaiList[2].side.heisu < 30).toBe(true)
		expect(find(list, "A").side.health < 600).toBe(true)

		-- 離れた記録が無ければ、今までどおり一番近い相手（B）と戦う
		list, butaiList = scene(false)
		find(list, "A").hanare = nil
		find(list, "B").hanare = nil
		results = tatakau(list, butaiList, 1)
		expect(results[1].aite.A.id).toBe("X")
		expect(results[1].aite.B.id).toBe("A")
	end
)

-- 部隊の押す力の分け方（#102 の PM判断 2026-10-28 11:45「同じ部隊の同じ時間分の攻撃能力を複製しない」）

-- 上忍 id が1回の間隔に失った体力
local function hidan(list: { TankiSenjo.Jonin }, result: TankiSenjo.Result, id: string): number
	local item = find(list, id)
	return item.side.health - (result.health[id] or item.side.health)
end

test(
	"同じ部隊を2人の単騎の将が選ぶと、部隊の押す力を2人で分け、2人が失う体力の和は1人のときと同じ。2人の攻撃は分けない",
	function()
		local function scene(withB: boolean): ({ TankiSenjo.Jonin }, { TankiSenjo.Butai })
			local list = { jonin("A", "Mikatagun", 0, 0, 50) }
			if withB then
				table.insert(list, jonin("B", "Mikatagun", 20, 0, 50))
			end
			return list, { butai("X", "Tekigun", 10, 0, 30, 50) }
		end
		-- 1人なら今までと同じ値（Tanki.step）で、割合は出さない
		local soloList, soloButai = scene(false)
		local solo = TankiSenjo.step(soloList, soloButai, DT, KYORI, PARAMS)
		local alone = Tanki.step(soloList[1].side, soloButai[1].side, DT, PARAMS)
		expect(solo.health.A).toBe(alone.health)
		expect(solo.aite.A).toEqual({ kind = "Butai", id = "X", fraction = alone.fraction })
		expect(solo.wariai).toEqual({})
		-- 2人なら、それぞれ1人のときの半分を失う（前はどちらも1人のときと同じだけ失い、部隊の押す力が2つ分になった）
		local list, butaiList = scene(true)
		local result = TankiSenjo.step(list, butaiList, DT, KYORI, PARAMS)
		expect(hidan(list, result, "A")).toBeNear(alone.damage / 2, 1e-9)
		expect(hidan(list, result, "B")).toBeNear(alone.damage / 2, 1e-9)
		expect(hidan(list, result, "A") + hidan(list, result, "B")).toBeNear(alone.damage, 1e-9)
		expect(result.wariai).toEqual({ A = 0.5, B = 0.5 })
		-- 将の攻撃は選んだ相手へ1回ずつ向き、分けない（それぞれの端数は1人のときと同じ）
		expect(result.aite.A).toEqual({ kind = "Butai", id = "X", fraction = alone.fraction })
		expect(result.aite.B).toEqual({ kind = "Butai", id = "X", fraction = alone.fraction })
	end
)

test(
	"部隊どうしの交戦の相手がいる部隊（kosenSu）を選んだ単騎の将は、部隊の押す力を交戦の相手の部隊と分ける",
	function()
		local a = jonin("A", "Mikatagun", 0, 0, 50)
		local b = jonin("B", "Mikatagun", 20, 0, 50)
		local x = butai("X", "Tekigun", 10, 0, 30, 50)
		local alone = Tanki.step(a.side, x.side, DT, PARAMS)
		-- 交戦の相手の部隊が1つなら半分、2つなら 1/3（前は交戦の相手に関わらず満額）
		x.kosenSu = 1
		local one = TankiSenjo.step({ a }, { x }, DT, KYORI, PARAMS)
		expect(hidan({ a }, one, "A")).toBeNear(alone.damage / 2, 1e-9)
		expect(one.wariai.A).toBe(0.5)
		x.kosenSu = 2
		expect(hidan({ a }, TankiSenjo.step({ a }, { x }, DT, KYORI, PARAMS), "A")).toBeNear(alone.damage / 3, 1e-9)
		-- 交戦の相手の部隊1つと将2人なら、将1人に 1/3
		x.kosenSu = 1
		local both = TankiSenjo.step({ a, b }, { x }, DT, KYORI, PARAMS)
		expect(both.wariai).toEqual({ A = 1 / 3, B = 1 / 3 })
		expect(hidan({ a, b }, both, "B")).toBeNear(alone.damage / 3, 1e-9)
		-- 部隊の兵は将の攻撃で今までどおり減る
		expect(both.aite.A).toEqual({ kind = "Butai", id = "X", fraction = alone.fraction })
		-- 0 なら今までと同じ値
		x.kosenSu = 0
		expect(TankiSenjo.step({ a }, { x }, DT, KYORI, PARAMS).health.A).toBe(alone.health)
	end
)

test(
	"伏兵の追撃で追う将（oikake）も分ける数に入れる。追う将がその部隊を選んでいれば重ねて数えない（kazuOf）",
	function()
		local aite: { [string]: TankiSenjo.Kiroku } = {
			A = { kind = "Butai", id = "F", fraction = 0.1 },
			B = { kind = "Jonin", id = "A", fraction = 0 },
			D = { kind = "Butai", id = "W", fraction = 0 },
		}
		expect(TankiSenjo.kazuOf(aite, "F", nil)).toBe(1)
		expect(TankiSenjo.kazuOf(aite, "F", "C")).toBe(2)
		expect(TankiSenjo.kazuOf(aite, "F", "A")).toBe(1)
		expect(TankiSenjo.kazuOf(aite, "W", "A")).toBe(2)
		expect(TankiSenjo.kazuOf({}, "F", "C")).toBe(1)
		expect(TankiSenjo.kazuOf({}, "F", nil)).toBe(0)
		-- 敵将 A が味方の伏兵部隊 F を選び、F は別の敵将 C を追って加勢で削る: A へ向くのは半分
		local a = jonin("A", "Tekigun", 0, 0, 50)
		local f = butai("F", "Mikatagun", 10, 0, 30, 50)
		local alone = Tanki.step(a.side, f.side, DT, PARAMS)
		f.oikake = "C"
		local result = TankiSenjo.step({ a }, { f }, DT, KYORI, PARAMS)
		expect(hidan({ a }, result, "A")).toBeNear(alone.damage / 2, 1e-9)
		expect(result.wariai.A).toBe(0.5)
		-- F が追う将が A 本人なら、A は1人に数えて満額（加勢は呼ぶ側が削らない）
		f.oikake = "A"
		expect(TankiSenjo.step({ a }, { f }, DT, KYORI, PARAMS).health.A).toBe(alone.health)
	end
)

test(
	"3例で、同じ部隊の押す力は合わせて1つ分（部隊対将1人・同じ部隊対将2人・部隊どうしの交戦＋将）。1対1 は今までと同じ値",
	function()
		-- 敵の部隊 X（兵 30）と味方将 A・B、味方の部隊 Y（兵 30）。士気は両軍 50。JoninService の fightTanki と ButaiService の
		-- fightAll と同じく、将の側は kosenSu、部隊どうしの交戦の側は kazuOf で数えた tankiSu を渡す
		local strength = Config.Kosen.GunStrength
		local function xSide(): Kosen.Side
			return { heisu = 30, shiki = 50, strength = strength.Tekigun, shihaiArea = 1 }
		end
		local ySide: Kosen.Side = { heisu = 30, shiki = 50, strength = strength.Mikatagun, shihaiArea = 1 }
		local function scene(ids: { string }, kosenSu: number): ({ TankiSenjo.Jonin }, { TankiSenjo.Butai })
			local all = { A = jonin("A", "Mikatagun", 0, 0, 50), B = jonin("B", "Mikatagun", 20, 0, 50) }
			local list = {}
			for _, id in ids do
				table.insert(list, all[id])
			end
			return list,
				{ { id = "X", gun = "Tekigun", position = { x = 10, z = 0 }, side = xSide(), kosenSu = kosenSu } }
		end
		-- X が将1人を満額で削る1回の間隔の体力と、Y を満額で押す力
		local fullHidan = Tanki.hidanRate(jonin("A", "Mikatagun", 0, 0, 50).side, xSide()) * DT
		local fullPush = Kosen.push(xSide(), ySide)
		-- X の押す力のうち、将たちと Y へ向いた分の合計（満額を 1 とする）
		local function goukei(
			ids: { string },
			kosen: boolean
		): (number, TankiSenjo.Result, { [string]: { [string]: number } }?)
			local list, butaiList = scene(ids, if kosen then 1 else 0)
			local result = TankiSenjo.step(list, butaiList, DT, KYORI, PARAMS)
			local total = 0
			for _, id in ids do
				total += hidan(list, result, id) / fullHidan
			end
			local push: { [string]: { [string]: number } }? = nil
			if kosen then
				local x = xSide()
				x.tankiSu = TankiSenjo.kazuOf(result.aite, "X", nil)
				push = Kosen.senjoPush({ X = x, Y = ySide }, { { a = "X", b = "Y" } })
				total += (push :: any).X.Y / fullPush
			end
			return total, result, push
		end
		-- 部隊対将1人: 満額のまま（今までと同じ値）
		local one, oneResult = goukei({ "A" }, false)
		expect(one).toBeNear(1, 1e-9)
		expect(oneResult.wariai).toEqual({})
		-- 同じ部隊対将2人: 半分ずつで合わせて1つ分（前は2つ分）
		expect((goukei({ "A", "B" }, false))).toBeNear(1, 1e-9)
		-- 部隊どうしの交戦＋将1人: Y へ半分、A へ半分で1つ分（前は Y へ満額、A へ満額で2つ分）
		local three, _, push = goukei({ "A" }, true)
		expect(three).toBeNear(1, 1e-9)
		-- Y が X を押す力は変わらない（Y は将を削っていない）
		expect((push :: any).Y.X).toBe(Kosen.push(ySide, xSide()))
		-- 部隊どうしの交戦＋将2人も1つ分
		expect((goukei({ "A", "B" }, true))).toBeNear(1, 1e-9)
		-- 部隊どうし1対1（将なし）は今までと同じ値
		local x = xSide()
		x.tankiSu = TankiSenjo.kazuOf({}, "X", nil)
		expect(Kosen.senjoPush({ X = x, Y = ySide }, { { a = "X", b = "Y" } }).X.Y).toBe(fullPush)
	end
)

-- 敵の部隊 X（兵 heisu）の側。kirikomi は個体戦の担当の兵の数
local function xSide(heisu: number, kirikomi: number?): Kosen.Side
	return {
		heisu = heisu,
		shiki = 50,
		strength = Config.Kosen.GunStrength.Tekigun,
		shihaiArea = 1,
		kirikomi = kirikomi,
	}
end

test(
	"代表比較: 部隊どうしの交戦の最中の部隊 X（兵 30）を単騎の将 A が選ぶとき、X の兵のうち相手の部隊 Y の個体と斬り合う個体戦の担当は A を削る力に入れない（個体戦なし・一部 10 人・全兵 30 人。#102 の PM判断 2026-10-28 13:45）",
	function()
		local ySide = function(heisu: number): Kosen.Side
			return { heisu = heisu, shiki = 50, strength = Config.Kosen.GunStrength.Mikatagun, shihaiArea = 1 }
		end
		-- X と Y は互いの個体 k 体ずつで斬り合う。JoninService の fightTanki と ButaiService の fightAll と同じく、将の側は個体戦の
		-- 担当（kirikomi）と、計算の担当（Kotaisen.tantoOf）が両方 1 以上なら 1 の kosenSu を、部隊どうしの側は計算の担当どうしで
		-- 将の数（kazuOf）の tankiSu を渡す。A が失う体力・X が Y を押す力・X の計算の担当の兵数を返す
		local function kumi(k: number): (number, TankiSenjo.Result, number, number)
			local kotai = { deteiru = math.max(k, 10), kirikomi = k }
			local tantoX, tantoY = Kotaisen.tantoOf(30, kotai), Kotaisen.tantoOf(30, kotai)
			local a = jonin("A", "Mikatagun", 0, 0, 50)
			local x: TankiSenjo.Butai = {
				id = "X",
				gun = "Tekigun",
				position = { x = 10, z = 0 },
				side = xSide(30, 30 - tantoX),
				kosenSu = if tantoX >= 1 and tantoY >= 1 then 1 else 0,
			}
			local result = TankiSenjo.step({ a }, { x }, DT, KYORI, PARAMS)
			local xs = xSide(tantoX)
			xs.tankiSu = TankiSenjo.kazuOf(result.aite, "X", nil)
			local push = Kosen.senjoPush({ X = xs, Y = ySide(tantoY) }, { { a = "X", b = "Y" } })
			return hidan({ a }, result, "A"), result, if push.X then push.X.Y else 0, tantoX
		end
		local aSide = jonin("A", "Mikatagun", 0, 0, 50).side
		-- 個体戦なし: 前と同じ値（交戦の相手 Y と半分ずつ）
		local nashi, nashiResult = kumi(0)
		expect(nashi).toBeNear(Tanki.hidanRate(aSide, xSide(30)) * DT / 2, 1e-9)
		expect(nashiResult.wariai).toEqual({ A = 0.5 })
		expect(nashiResult.kirikomi).toEqual({})
		-- 一部（10 人）: 計算の担当 20 人の押す力を Y と半分ずつ（前は 30 人の押す力の半分）
		local ichibu, ichibuResult = kumi(10)
		expect(ichibu).toBeNear(Tanki.hidanRate(aSide, xSide(20)) * DT / 2, 1e-9)
		expect(ichibu < nashi).toBe(true)
		expect(ichibuResult.wariai).toEqual({ A = 0.5 })
		expect(ichibuResult.kirikomi).toEqual({ A = 10 })
		-- 全兵（30 人）: A を削らない（前は X の計算の担当が 0 で交戦の相手を分ける数に入らず、A へ 30 人の満額が向いた）
		local zenhei, zenheiResult, zenheiY = kumi(30)
		expect(zenhei).toBe(0)
		expect(zenheiY).toBe(0)
		expect(zenheiResult.health).toEqual({})
		expect(zenheiResult.kirikomi).toEqual({ A = 30 })
		-- 計算の担当のいる2例で、X の押す力の行き先（A と Y）の和は計算の担当の満額の1つ分
		for _, k in { 0, 10, 20 } do
			local toA, _, toY, tantoX = kumi(k)
			local full = xSide(tantoX)
			local share = toA / (Tanki.hidanRate(aSide, full) * DT) + toY / Kosen.push(full, ySide(30 - k))
			expect(share).toBeNear(1, 1e-9)
		end
		-- 将が部隊に与える損害（端数）は個体戦の有無で同じ
		expect(ichibuResult.aite.A).toEqual(nashiResult.aite.A)
		expect(zenheiResult.aite.A).toEqual(nashiResult.aite.A)
	end
)

test(
	"個体戦の無い遠くの1対1は前と同じ値。個体戦が終われば次の間隔で担当が戻り、個体戦の担当のいない別の部隊と戦う将は変わらない",
	function()
		-- 遠くの1対1（個体の出ていない部隊）は Tanki.step と同じ値で、除いた数を返さない
		local far = jonin("A", "Mikatagun", 0, 0, 50)
		local farX: TankiSenjo.Butai = { id = "X", gun = "Tekigun", position = { x = 10, z = 0 }, side = xSide(30) }
		local farResult = TankiSenjo.step({ far }, { farX }, DT, KYORI, PARAMS)
		expect(farResult.health.A).toBe(Tanki.step(far.side, xSide(30), DT, PARAMS).health)
		expect(farResult.kirikomi).toEqual({})
		-- X は兵 10 人が個体戦の担当、Z は個体戦なし。A は X を、B は Z を選ぶ
		local a = jonin("A", "Mikatagun", 0, 0, 50)
		local b = jonin("B", "Mikatagun", 100, 0, 50)
		local x: TankiSenjo.Butai = { id = "X", gun = "Tekigun", position = { x = 10, z = 0 }, side = xSide(30, 10) }
		local z: TankiSenjo.Butai = { id = "Z", gun = "Tekigun", position = { x = 110, z = 0 }, side = xSide(30) }
		local first = TankiSenjo.step({ a, b }, { x, z }, DT, KYORI, PARAMS)
		expect(hidan({ a }, first, "A")).toBeNear(Tanki.hidanRate(a.side, xSide(20)) * DT, 1e-9)
		expect(hidan({ b }, first, "B")).toBe(hidan({ far }, farResult, "A"))
		expect(first.kirikomi).toEqual({ A = 10 })
		-- 次の間隔で個体戦が終わる（担当 0）と、X の全兵で削る
		a.mae = first.aite.A
		a.side.health = first.health.A
		x.side = xSide(30)
		local second = TankiSenjo.step({ a }, { x }, DT, KYORI, PARAMS)
		expect(hidan({ a }, second, "A")).toBeNear(Tanki.hidanRate(a.side, xSide(30)) * DT, 1e-9)
		expect(second.kirikomi).toEqual({})
	end
)

test(
	"同じ部隊を2人の将が選び、前の将が兵を減らしても、後の将の戦いで除く個体戦の担当の数は変わらない（損害は出ていない兵から先に受ける）",
	function()
		local a = jonin("A", "Mikatagun", 0, 0, 50)
		local b = jonin("B", "Mikatagun", 20, 0, 50)
		-- A は前の間隔の端数 0.9 を持ち越していて、この間隔に X の兵を 1 人減らす
		a.mae = { kind = "Butai", id = "X", fraction = 0.9 }
		local x: TankiSenjo.Butai = { id = "X", gun = "Tekigun", position = { x = 10, z = 0 }, side = xSide(30, 10) }
		local result = TankiSenjo.step({ a, b }, { x }, DT, KYORI, PARAMS)
		expect(result.loss.X).toBe(1)
		expect(result.kirikomi).toEqual({ A = 10, B = 10 })
		-- A は兵 30 のうち計算の担当 20、B は A が減らした後の兵 29 のうち計算の担当 19 の押す力を、2人で半分ずつ
		expect(hidan({ a }, result, "A")).toBeNear(Tanki.hidanRate(a.side, xSide(20)) * DT / 2, 1e-9)
		expect(hidan({ b }, result, "B")).toBeNear(Tanki.hidanRate(b.side, xSide(19)) * DT / 2, 1e-9)
	end
)

test(
	"伏兵部隊 P に追われる将 C が、並びの前の将が倒した相手から P へ選び直しても、P が削る将の数は1人のまま（追う将として数えた分と重ねない。#102・#113）",
	function()
		-- 敵将 B・C の近くに、味方の部隊 Q（兵 1）と、C を追う味方の伏兵部隊 P。B と C は Q が一番近い
		local b = jonin("B", "Tekigun", 0, 0, 50)
		local c = jonin("C", "Tekigun", 10, 0, 50)
		-- B は前の間隔の端数 0.9 を持ち越していて、この間隔に Q の兵 1 人を倒す
		b.mae = { kind = "Butai", id = "Q", fraction = 0.9 }
		local q = butai("Q", "Mikatagun", 5, 0, 1, 50)
		local p = butai("P", "Mikatagun", 25, 0, 30, 50)
		p.oikake = "C"
		local result = TankiSenjo.step({ b, c }, { q, p }, DT, KYORI, PARAMS)
		expect(result.loss.Q).toBe(1)
		expect(result.aite.C).toEqual({
			kind = "Butai",
			id = "P",
			fraction = Tanki.step(c.side, p.side, DT, PARAMS).fraction,
		})
		-- P が削る将は C だけなので満額（前は選び直しの数と追う将の数が重なって 0.5）
		expect(result.wariai.C).toBe(nil)
		expect(hidan({ c }, result, "C")).toBe(Tanki.step(c.side, p.side, DT, PARAMS).damage)
		-- 次の間隔に初めから P を選ぶときと同じ
		local tsugi = TankiSenjo.step({ c }, { p }, DT, KYORI, PARAMS)
		expect(hidan({ c }, result, "C")).toBe(hidan({ c }, tsugi, "C"))
	end
)
