--!strict
local SentakuMaki = require("./SentakuMaki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function yosu(leader: boolean, stage: boolean, chara: boolean): SentakuMaki.Yosu
	return { leader = leader, stage = stage, chara = chara }
end

test("前回の選択が残っていれば出撃の段から、無ければ最初の段から始める", function()
	expect(SentakuMaki.hajimeOf(yosu(true, true, true)).ima).toBe(SentakuMaki.SHUTSUGEKI)
	expect(SentakuMaki.hajimeOf(yosu(true, true, false)).ima).toBe(SentakuMaki.SENJO)
	expect(SentakuMaki.hajimeOf(yosu(false, true, false)).ima).toBe(SentakuMaki.CHARA)
end)

test("決定は 1 段ずつ進み、選ぶものが決まるまで進まない", function()
	expect(SentakuMaki.tsugiOf({ ima = 1, todoku = 1 }, yosu(true, false, false))).toBe(nil)
	expect(SentakuMaki.tsugiOf({ ima = 1, todoku = 1 }, yosu(true, true, false))).toBe(2)
	expect(SentakuMaki.tsugiOf({ ima = 2, todoku = 2 }, yosu(true, true, false))).toBe(nil)
	expect(SentakuMaki.tsugiOf({ ima = 2, todoku = 2 }, yosu(true, true, true))).toBe(3)
end)

test("一度出撃まで進んだら、直した段の決定で出撃へ戻る", function()
	expect(SentakuMaki.tsugiOf({ ima = 1, todoku = 4 }, yosu(true, true, true))).toBe(4)
	-- 戦場を変えてキャラクターが外れた時は、キャラクターだけを選び直す
	expect(SentakuMaki.tsugiOf({ ima = 1, todoku = 4 }, yosu(true, true, false))).toBe(2)
end)

test("押して移れるのは着いたことのある段だけで、戦場はリーダーだけ", function()
	expect(SentakuMaki.hirakeruKa({ ima = 2, todoku = 2 }, 3, yosu(true, true, true))).toBe(false)
	expect(SentakuMaki.hirakeruKa({ ima = 4, todoku = 4 }, 1, yosu(true, true, true))).toBe(true)
	expect(SentakuMaki.hirakeruKa({ ima = 4, todoku = 4 }, 1, yosu(false, true, true))).toBe(false)
end)

test(
	"キャラクターが外れたらキャラの段へ戻し、リーダーでなくなったら戦場から外す",
	function()
		local modori = SentakuMaki.awaseru({ ima = 4, todoku = 4 }, yosu(true, true, false))
		expect(modori.ima).toBe(2)
		expect(modori.todoku).toBe(4)
		expect(SentakuMaki.awaseru({ ima = 1, todoku = 1 }, yosu(false, true, false)).ima).toBe(2)
	end
)

test("大きい画面は Pc、縮めると字か押せる部品が下限を割る画面は Tab", function()
	expect(SentakuMaki.haichiOf(1366, 710, false).kata).toBe("Pc")
	expect(SentakuMaki.haichiOf(1920, 1022, false).kata).toBe("Pc")
	expect(SentakuMaki.haichiOf(740, 360, true).kata).toBe("Tab")
	expect(SentakuMaki.haichiOf(1180, 762, true).kata).toBe("Tab")
end)

test("面の幅は、どの段でも合わせて巻物の幅になる", function()
	for _, ookisa in { { 1366, 710 }, { 1700, 760 }, { 740, 360 }, { 1024, 720 } } do
		local s = SentakuMaki.sunpoOf(SentakuMaki.haichiOf(ookisa[1], ookisa[2], false))
		for dan = 1, SentakuMaki.KAZU do
			local kei = 0
			for _, men in SentakuMaki.menOf(s, dan) do
				kei += men.width
			end
			expect(kei).toBe(s.w)
		end
		expect(s.chh > 0).toBe(true)
	end
end)
