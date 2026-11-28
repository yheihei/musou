--!strict
local Config = require("./Config")
local YochoRireki = require("./YochoRireki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function kiroku(jonin: string, at: number, gun: any?): YochoRireki.Kiroku
	return { jonin = jonin, gun = gun or "Tekigun", kata = "Ranbu", at = at, nagasa = 2, active = 1, x = 0, z = 0 }
end

local function atOf(list: { YochoRireki.Kiroku }): { number }
	local result = {}
	for _, item in list do
		table.insert(result, item.at)
	end
	return result
end

test("上限を超えたら古いものから捨て、直近の件数を古い順に返す", function()
	local rireki = YochoRireki.new(3)
	for at = 1, 5 do
		YochoRireki.kaku(rireki, kiroku("A", at))
	end
	expect(atOf(YochoRireki.chokkin(rireki))).toEqual({ 3, 4, 5 })
	expect(atOf(YochoRireki.chokkin(rireki, 2))).toEqual({ 4, 5 })
	expect(atOf(YochoRireki.chokkin(rireki, 10))).toEqual({ 3, 4, 5 })
	expect(atOf(YochoRireki.chokkin(rireki, 0))).toEqual({})
	-- 返した表は写し
	table.clear(YochoRireki.chokkin(rireki))
	expect(#rireki.list).toBe(3)
	YochoRireki.kesu(rireki)
	expect(#YochoRireki.chokkin(rireki)).toBe(0)
end)

test("残す件数は Config の値で、0 なら残さない", function()
	expect(YochoRireki.new().max).toBe(Config.Kata.YochoRirekiMax)
	expect((Config.Kata.YochoRirekiMax :: number) >= 3).toBe(true)
	local rireki = YochoRireki.new(0)
	YochoRireki.kaku(rireki, kiroku("A", 1))
	expect(#rireki.list).toBe(0)
end)

test(
	"重なりは、ほかの将の大技と時間が重なっている数（予兆どうしと、判定の終わりまでどうし）",
	function()
		-- A 0〜2（判定 〜3）、B 1〜3（判定 〜4）、C 2.5〜4.5（判定 〜5.5）、A 10〜12
		local list = { kiroku("A", 0), kiroku("B", 1), kiroku("C", 2.5), kiroku("A", 10) }
		local kasanari = YochoRireki.kasanariOf(list)
		-- A の予兆は B とだけ重なる。判定の終わりまでなら C とも重なる
		expect(kasanari[1]).toEqual({ yocho = 1, atari = 2 })
		expect(kasanari[2]).toEqual({ yocho = 2, atari = 2, kankaku = 1 })
		expect(kasanari[3]).toEqual({ yocho = 1, atari = 2, kankaku = 1.5 })
		expect(kasanari[4]).toEqual({ yocho = 0, atari = 0, kankaku = 7.5 })
	end
)

test("同じ将の大技どうしと、ちょうど終わりに始まる大技は重なりに数えない", function()
	local kasanari = YochoRireki.kasanariOf({ kiroku("A", 0), kiroku("A", 1), kiroku("B", 3) })
	expect(kasanari[1].yocho).toBe(0)
	expect(kasanari[1].atari).toBe(0)
	expect(kasanari[2].yocho).toBe(0)
	-- A の 2 つ目は 1〜3（判定 〜4）。B は 3 に始まるので、予兆どうしは重ならず、判定の終わりまでは重なる
	expect(kasanari[2].atari).toBe(1)
	expect(kasanari[3].yocho).toBe(0)
	expect(kasanari[3].atari).toBe(1)
	expect(#YochoRireki.kasanariOf({})).toBe(0)
end)

test("相手の軍の将の大技は、重なりにも 1 つ前からの秒にも数えない", function()
	-- 敵軍の A と B の間に、味方軍の M（駆けつけた将）が大技を出す
	local kasanari = YochoRireki.kasanariOf({
		kiroku("A", 0),
		kiroku("M", 0.5, "Mikatagun"),
		kiroku("B", 1),
		kiroku("N", 1.5, "Mikatagun"),
	})
	expect(kasanari[1]).toEqual({ yocho = 1, atari = 1 })
	expect(kasanari[2]).toEqual({ yocho = 1, atari = 1 })
	expect(kasanari[3]).toEqual({ yocho = 1, atari = 1, kankaku = 1 })
	expect(kasanari[4]).toEqual({ yocho = 1, atari = 1, kankaku = 1 })
end)
