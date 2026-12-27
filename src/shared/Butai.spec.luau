--!strict
local Butai = require("./Butai")
local Config = require("./Config")
local Shiki = require("./Shiki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 士気を下げる量の倍率を固定する（Config.luau の値を調整してもテストが揺れないように）。TOBAI はどちらの軍も 1
local function shikiParams(teki: number): Shiki.Params
	local params = table.clone(Config.Shiki)
	params.SageBairitsu = { Mikatagun = 1, Tekigun = teki }
	return params
end
local TOBAI = shikiParams(1)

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

test("点にたどり着いたら余った距離で次の点へ進み、最後の点では止まる", function()
	local position, rest = Butai.advance({ x = 0, z = 0 }, { { x = 10, z = 0 }, { x = 10, z = 10 } }, 13)
	expect(rounded(position)).toEqual({ 10, 3 })
	expect(#rest).toBe(1)
	expect(rest[1]).toEqual({ x = 10, z = 10 })
	local owari, nokori = Butai.advance({ x = 0, z = 0 }, { { x = 3, z = 4 } }, 100)
	expect(rounded(owari)).toEqual({ 3, 4 })
	expect(nokori).toEqual({})
end)

test("道に沿う経由点は、今いる道の途中から先だけで、道から離れていれば nil", function()
	-- 西の腕を上り、北で折れて、東の腕を下る U 字の道の、折り返しの後の拠点 (100, 100) へ。もう 1 本は東から来る道
	local goal = { x = 100, z = 100 }
	local michiList: { Butai.Michi } = {
		{ start = { x = 0, z = 100 }, keiyuten = { { x = 0, z = 0 }, { x = 100, z = 0 } } },
		{ start = { x = 300, z = 100 }, keiyuten = { { x = 200, z = 100 } } },
	}
	-- 西の腕の途中（拠点までまっすぐだと、間の尾根を越える）
	expect(Butai.michizoiOf(michiList, goal, { x = 5, z = 60 }, 30)).toEqual({ { x = 0, z = 0 }, { x = 100, z = 0 } })
	expect(Butai.michizoiOf(michiList, goal, { x = 50, z = 5 }, 30)).toEqual({ { x = 100, z = 0 } })
	expect(Butai.michizoiOf(michiList, goal, { x = 105, z = 40 }, 30)).toEqual({})
	expect(Butai.michizoiOf(michiList, goal, { x = 250, z = 90 }, 30)).toEqual({ { x = 200, z = 100 } })
	expect(Butai.michizoiOf(michiList, goal, { x = -40, z = 60 }, 30)).toBe(nil)
	expect(Butai.michizoiOf({}, goal, { x = 5, z = 60 }, 30)).toBe(nil)
end)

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

test(
	"士気の上がる量はステージと軍の表の倍率を掛け、表に無いステージ・軍は既定の倍率、0 以下はそのまま（#517）",
	function()
		local params = shikiParams(0.5)
		params.AgeBairitsu = { Mikatagun = 1, Tekigun = 1 }
		params.StageAgeBairitsu = { Iga4 = { Mikatagun = 0.5 } }
		expect(Shiki.ageRyo("Mikatagun", 6, "Iga4", params)).toBe(3)
		expect(Shiki.ageRyo("Tekigun", 6, "Iga4", params)).toBe(6)
		expect(Shiki.ageRyo("Mikatagun", 6, "Iga1", params)).toBe(6)
		expect(Shiki.ageRyo("Mikatagun", 6, nil, params)).toBe(6)
		expect(Shiki.ageRyo("Mikatagun", -4, "Iga4", params)).toBe(-4)
		-- 出来事では得をする軍の上がりにだけ掛かり、相手の軍の下がり（sageRyo）は変わらない
		local gunShiki = { Mikatagun = 50, Tekigun = 50 }
		Shiki.applyToGun(gunShiki, "JoninGekiha", "Mikatagun", params, "Iga4")
		local amount = params.Dekigoto.JoninGekiha.Gun
		expect(gunShiki.Mikatagun).toBe(50 + amount * 0.5)
		expect(gunShiki.Tekigun).toBe(50 - amount * 0.5)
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
	"相手の拠点の中にいる守備へは進み、手前まで来るか、外の相手が混じれば止まる",
	function()
		local naka = { position = { x = 0, z = 0 }, naka = true }
		local soto = { position = { x = 60, z = 0 }, naka = false }
		expect(Butai.semekomuKa({ x = 30, z = 0 }, { naka }, 10)).toBe(true)
		expect(Butai.semekomuKa({ x = 10, z = 0 }, { naka }, 10)).toBe(false)
		expect(Butai.semekomuKa({ x = 30, z = 0 }, { naka, soto }, 10)).toBe(false)
		expect(Butai.semekomuKa({ x = 30, z = 0 }, {}, 10)).toBe(false)
	end
)
