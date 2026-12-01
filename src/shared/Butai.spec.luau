--!strict
local Butai = require("./Butai")
local Config = require("./Config")
local Shiki = require("./Shiki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 士気を下げる量の倍率を固定する（Config.luau の値を調整してもテストが揺れないように）。TOBAI はどちらの軍も 1、
-- HANGEN は敵軍だけ半分（#233）
local function shikiParams(teki: number): Shiki.Params
	local params = table.clone(Config.Shiki)
	params.SageBairitsu = { Mikatagun = 1, Tekigun = teki }
	return params
end
local TOBAI, HANGEN = shikiParams(1), shikiParams(0.5)

local function newButai(position: Butai.Point): Butai.Butai
	return {
		id = "Teki1",
		gun = "Tekigun",
		position = position,
		heisu = 30,
		shiki = 50,
		shikiHosei = 0,
		jonin = nil,
		mokutekichi = nil,
		keiyuten = {},
		kyoten = "Chuo",
		mokutekiKyoten = nil,
	}
end

local function rounded(point: Butai.Point): { number }
	return { math.round(point.x * 1000) / 1000, math.round(point.z * 1000) / 1000 }
end

test("最初の点へ向けて距離の分だけまっすぐ進む", function()
	local position, rest = Butai.advance({ x = 0, z = 0 }, { { x = 10, z = 0 }, { x = 10, z = 10 } }, 4)
	expect(rounded(position)).toEqual({ 4, 0 })
	expect(#rest).toBe(2)
end)

test("点にたどり着いたら外し、余った距離で次の点へ進む", function()
	local position, rest = Butai.advance({ x = 0, z = 0 }, { { x = 10, z = 0 }, { x = 10, z = 10 } }, 13)
	expect(rounded(position)).toEqual({ 10, 3 })
	expect(#rest).toBe(1)
	expect(rest[1]).toEqual({ x = 10, z = 10 })
end)

test("最後の点に着いたら、距離が余っても行き過ぎずに止まる", function()
	local position, rest = Butai.advance({ x = 0, z = 0 }, { { x = 3, z = 4 } }, 100)
	expect(rounded(position)).toEqual({ 3, 4 })
	expect(rest).toEqual({})
end)

test("距離が 0 か、たどる点が無ければ動かない", function()
	local route = { { x = 10, z = 0 } }
	local position, rest = Butai.advance({ x = 1, z = 2 }, route, 0)
	expect(rounded(position)).toEqual({ 1, 2 })
	expect(#rest).toBe(1)
	local still, none = Butai.advance({ x = 1, z = 2 }, {}, 5)
	expect(rounded(still)).toEqual({ 1, 2 })
	expect(none).toEqual({})
end)

test("たどる点の一覧と位置の表は書き換えない", function()
	local start = { x = 0, z = 0 }
	local route = { { x = 10, z = 0 }, { x = 10, z = 10 } }
	Butai.advance(start, route, 15)
	expect(start).toEqual({ x = 0, z = 0 })
	expect(route).toEqual({ { x = 10, z = 0 }, { x = 10, z = 10 } })
end)

test(
	"部隊は経由点をたどって目的地へ進み、着いたら止まって目的の拠点を今の拠点にする",
	function()
		local butai = newButai({ x = 0, z = 0 })
		Butai.setMokutekichi(butai, { x = 10, z = 10 }, { { x = 10, z = 0 } }, "Higashi")
		expect(#Butai.routeOf(butai)).toBe(2)

		expect(Butai.step(butai, 4, 2)).toBe(true)
		expect(rounded(butai.position)).toEqual({ 8, 0 })
		expect(#butai.keiyuten).toBe(1)

		Butai.step(butai, 4, 1)
		expect(rounded(butai.position)).toEqual({ 10, 2 })
		expect(butai.keiyuten).toEqual({})
		expect(butai.mokutekichi).toEqual({ x = 10, z = 10 })
		expect(butai.kyoten).toBe("Chuo")

		Butai.step(butai, 4, 10)
		expect(rounded(butai.position)).toEqual({ 10, 10 })
		expect(butai.mokutekichi).toBe(nil)
		expect(butai.kyoten).toBe("Higashi")
		expect(butai.mokutekiKyoten).toBe(nil)

		expect(Butai.step(butai, 4, 1)).toBe(false)
		expect(rounded(butai.position)).toEqual({ 10, 10 })
	end
)

test("目的地を外すとその場で止まる", function()
	local butai = newButai({ x = 0, z = 0 })
	Butai.setMokutekichi(butai, { x = 10, z = 0 }, { { x = 5, z = 5 } }, "Higashi")
	Butai.setMokutekichi(butai, nil)
	expect(butai.keiyuten).toEqual({})
	expect(butai.mokutekiKyoten).toBe(nil)
	expect(Butai.step(butai, 4, 1)).toBe(false)
	expect(rounded(butai.position)).toEqual({ 0, 0 })
end)

test("兵数は整数で増減し、0 未満にはならない", function()
	local butai = newButai({ x = 0, z = 0 })
	expect(Butai.changeHeisu(butai, -12)).toBe(18)
	expect(Butai.changeHeisu(butai, 5)).toBe(23)
	expect(Butai.changeHeisu(butai, -100)).toBe(0)
	expect(butai.heisu).toBe(0)
end)

test(
	"つながりの経由点は、たどる向きに合わせて並べ、つながっていなければ nil",
	function()
		local tsunagari: { Butai.Tsunagari } = {
			{ kyotenA = "A", kyotenB = "B", keiyuten = { { x = 1, z = 0 }, { x = 2, z = 0 } } },
			{ kyotenA = "B", kyotenB = "C", keiyuten = {} },
		}
		expect(Butai.keiyutenBetween(tsunagari, "A", "B")).toEqual({ { x = 1, z = 0 }, { x = 2, z = 0 } })
		expect(Butai.keiyutenBetween(tsunagari, "B", "A")).toEqual({ { x = 2, z = 0 }, { x = 1, z = 0 } })
		expect(Butai.keiyutenBetween(tsunagari, "C", "B")).toEqual({})
		expect(Butai.keiyutenBetween(tsunagari, "A", "C")).toBe(nil)
	end
)

test("率いる上忍を失った部隊は残り、士気だけが下がる", function()
	local butai = newButai({ x = 0, z = 0 })
	butai.jonin = "ShikenJonin1"
	Butai.loseJonin(butai, 15, TOBAI)
	expect(butai.jonin).toBe(nil)
	expect(butai.shiki).toBe(35)
	expect(butai.shikiHosei).toBe(-15)
	expect(butai.heisu).toBe(30)
	Butai.loseJonin(butai, 100, TOBAI)
	expect(butai.shiki).toBe(0)
	expect(butai.shikiHosei).toBe(-115)
end)

test("奇襲などで士気をずっと下げると、部隊ごとの補正にも残る", function()
	local butai = newButai({ x = 0, z = 0 })
	expect(Butai.lowerShiki(butai, 15, TOBAI)).toBe(15)
	expect(butai.shiki).toBe(35)
	expect(butai.shikiHosei).toBe(-15)
	Butai.lowerShiki(butai, 100, TOBAI)
	expect(butai.shiki).toBe(0)
	expect(butai.shikiHosei).toBe(-115)
end)

test(
	"部隊の士気を下げる量は、敵軍の部隊だけ半分になる（奇襲・率いる上忍を失う・大喝の動揺）。味方軍の部隊は同じ",
	function()
		local teki = newButai({ x = 0, z = 0 })
		local mikata = newButai({ x = 0, z = 0 })
		mikata.gun = "Mikatagun"
		-- 奇襲
		expect(Butai.lowerShiki(teki, 15, HANGEN)).toBe(7.5)
		expect(teki.shiki).toBe(42.5)
		expect(teki.shikiHosei).toBe(-7.5)
		expect(Butai.lowerShiki(mikata, 15, HANGEN)).toBe(15)
		expect(mikata.shiki).toBe(35)
		expect(mikata.shikiHosei).toBe(-15)
		-- 率いる上忍を失う
		teki.jonin = "ShikenJonin1"
		Butai.loseJonin(teki, 15, HANGEN)
		expect(teki.jonin).toBe(nil)
		expect(teki.shiki).toBe(35)
		expect(teki.shikiHosei).toBe(-15)
		Butai.loseJonin(mikata, 15, HANGEN)
		expect(mikata.shiki).toBe(20)
		expect(mikata.shikiHosei).toBe(-30)
		-- 大喝の動揺。doyo に持つのは実際に引く量で、部隊の士気の式（Shiki.ofButai）はそれをそのまま引く
		Butai.setDoyo(teki, 15, HANGEN)
		expect(teki.doyo).toBe(7.5)
		Butai.setDoyo(mikata, 15, HANGEN)
		expect(mikata.doyo).toBe(15)
		local gun = Shiki.newGun(HANGEN)
		expect(Shiki.ofButai(gun, teki, {}, 0, HANGEN)).toBe(50 - 15 - 7.5)
		expect(Shiki.ofButai(gun, mikata, {}, 0, HANGEN)).toBe(50 - 30 - 15)
		Butai.setDoyo(teki, nil, HANGEN)
		expect(teki.doyo).toBe(nil)
		expect(Shiki.ofButai(gun, teki, {}, 0, HANGEN)).toBe(35)
	end
)

test(
	"引数を省くと Config.luau の倍率で下げる（敵軍の部隊は半分、味方軍の部隊は同じ）",
	function()
		local teki = newButai({ x = 0, z = 0 })
		local mikata = newButai({ x = 0, z = 0 })
		mikata.gun = "Mikatagun"
		Butai.lowerShiki(teki, 10)
		Butai.lowerShiki(mikata, 10)
		expect(teki.shikiHosei).toBe(-10 * Config.Shiki.SageBairitsu.Tekigun)
		expect(mikata.shikiHosei).toBe(-10 * Config.Shiki.SageBairitsu.Mikatagun)
		expect(Config.Shiki.SageBairitsu).toEqual({ Mikatagun = 1, Tekigun = 0.5 })
	end
)

test(
	"進める一歩が通る点は、step と同じ進み方でたどり着く経由点と止まる位置（今の位置は含まず、部隊は書き換えない。#99）",
	function()
		local butai = newButai({ x = 0, z = 0 })
		Butai.setMokutekichi(butai, { x = 10, z = 10 }, { { x = 10, z = 0 } }, "Higashi")
		-- 経由点を越えて進む一歩は、経由点と止まる位置を通る
		local path = Butai.stepPath(butai, 12, 1)
		expect(#path).toBe(2)
		expect(path[1]).toEqual({ x = 10, z = 0 })
		expect(rounded(path[2])).toEqual({ 10, 2 })
		expect(butai.position).toEqual({ x = 0, z = 0 })
		expect(#butai.keiyuten).toBe(1)
		-- 経由点の手前で止まる一歩は、止まる位置だけ。step と同じ位置
		local short = Butai.stepPath(butai, 4, 1)
		expect(#short).toBe(1)
		Butai.step(butai, 4, 1)
		expect(rounded(short[1])).toEqual(rounded(butai.position))
		-- 目的地にちょうど着く一歩は、目的地を2度入れない
		local goal = newButai({ x = 10, z = 4 })
		Butai.setMokutekichi(goal, { x = 10, z = 10 }, {}, nil)
		expect(Butai.stepPath(goal, 6, 1)).toEqual({ { x = 10, z = 10 } })
		-- 目的地が無ければ空
		expect(Butai.stepPath(newButai({ x = 0, z = 0 }), 12, 1)).toEqual({})
	end
)

test(
	"道の途中から道の先の拠点へ向かい直すときは、通り過ぎた経由点へ戻らない（拠点の近くなら経由点の写しのまま。#99）",
	function()
		local start, goal = { x = 0, z = 0 }, { x = 200, z = 0 }
		local keiyuten = { { x = 50, z = 30 }, { x = 100, z = 30 }, { x = 150, z = 30 } }
		-- 拠点の中心の近くにいれば、全部の経由点をたどる
		expect(Butai.keiyutenAhead(start, keiyuten, goal, { x = 5, z = 1 })).toEqual(keiyuten)
		-- 2つ目と3つ目の経由点の間にいれば、3つ目から
		expect(Butai.keiyutenAhead(start, keiyuten, goal, { x = 120, z = 32 })).toEqual({ { x = 150, z = 30 } })
		-- 最後の経由点を過ぎていれば、経由点は無い
		expect(Butai.keiyutenAhead(start, keiyuten, goal, { x = 180, z = 10 })).toEqual({})
		-- 経由点が無ければ空
		expect(Butai.keiyutenAhead(start, {}, goal, { x = 100, z = 0 })).toEqual({})
		-- 渡した表は書き換えない
		expect(#keiyuten).toBe(3)
	end
)
