--!strict
local SentakuMaki = require("./SentakuMaki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local NINZU, SENJO, CHARA, NINKEI, SHUTSUGEKI =
	SentakuMaki.NINZU, SentakuMaki.SENJO, SentakuMaki.CHARA, SentakuMaki.NINKEI, SentakuMaki.SHUTSUGEKI

local function yosu(leader: boolean, stage: boolean, chara: boolean, ninzu: boolean?): SentakuMaki.Yosu
	return { leader = leader, ninzu = ninzu == true, stage = stage, chara = chara }
end

test("前回の選択が残っていれば出撃の段から、無ければ最初の段から始める", function()
	expect(SentakuMaki.hajimeOf(yosu(true, true, true)).ima).toBe(SentakuMaki.SHUTSUGEKI)
	expect(SentakuMaki.hajimeOf(yosu(true, true, false)).ima).toBe(SentakuMaki.SENJO)
	expect(SentakuMaki.hajimeOf(yosu(false, true, false)).ima).toBe(SentakuMaki.CHARA)
end)

test("決定は 1 段ずつ進み、選ぶものが決まるまで進まない", function()
	expect(SentakuMaki.tsugiOf({ ima = SENJO, todoku = SENJO }, yosu(true, false, false))).toBe(nil)
	expect(SentakuMaki.tsugiOf({ ima = SENJO, todoku = SENJO }, yosu(true, true, false))).toBe(CHARA)
	expect(SentakuMaki.tsugiOf({ ima = CHARA, todoku = CHARA }, yosu(true, true, false))).toBe(nil)
	expect(SentakuMaki.tsugiOf({ ima = CHARA, todoku = CHARA }, yosu(true, true, true))).toBe(NINKEI)
end)

test("一度出撃まで進んだら、直した段の決定で出撃へ戻る", function()
	expect(SentakuMaki.tsugiOf({ ima = SENJO, todoku = SHUTSUGEKI }, yosu(true, true, true))).toBe(SHUTSUGEKI)
	-- 戦場を変えてキャラクターが外れた時は、キャラクターだけを選び直す
	expect(SentakuMaki.tsugiOf({ ima = SENJO, todoku = SHUTSUGEKI }, yosu(true, true, false))).toBe(CHARA)
end)

test("押して移れるのは着いたことのある段だけで、戦場はリーダーだけ", function()
	expect(SentakuMaki.hirakeruKa({ ima = CHARA, todoku = CHARA }, NINKEI, yosu(true, true, true))).toBe(false)
	expect(SentakuMaki.hirakeruKa({ ima = SHUTSUGEKI, todoku = SHUTSUGEKI }, SENJO, yosu(true, true, true))).toBe(true)
	expect(SentakuMaki.hirakeruKa({ ima = SHUTSUGEKI, todoku = SHUTSUGEKI }, SENJO, yosu(false, true, true))).toBe(
		false
	)
end)

test(
	"キャラクターが外れたらキャラの段へ戻し、リーダーでなくなったら戦場から外す",
	function()
		local modori = SentakuMaki.awaseru({ ima = SHUTSUGEKI, todoku = SHUTSUGEKI }, yosu(true, true, false))
		expect(modori.ima).toBe(CHARA)
		expect(modori.todoku).toBe(SHUTSUGEKI)
		expect(SentakuMaki.awaseru({ ima = SENJO, todoku = SENJO }, yosu(false, true, false)).ima).toBe(CHARA)
	end
)

test(
	"人数の段がある人は、いつも人数から始め、前回の選択が残っていれば決定で出撃へ進む",
	function()
		local nokori = SentakuMaki.hajimeOf(yosu(true, true, true, true))
		expect(nokori.ima).toBe(NINZU)
		expect(SentakuMaki.tsugiOf(nokori, yosu(true, true, true, true))).toBe(SHUTSUGEKI)
		local hajimete = SentakuMaki.hajimeOf(yosu(true, false, false, true))
		expect(SentakuMaki.tsugiOf(hajimete, yosu(true, false, false, true))).toBe(SENJO)
		-- ステージが無くても人数の段に居られ、リーダーでなくなったら外す
		expect(SentakuMaki.awaseru(hajimete, yosu(true, false, false, true)).ima).toBe(NINZU)
		expect(SentakuMaki.awaseru(hajimete, yosu(false, true, false)).ima).toBe(CHARA)
		expect(SentakuMaki.maeOf({ ima = SENJO, todoku = SENJO }, yosu(true, true, false, true))).toBe(NINZU)
		expect(SentakuMaki.maeOf({ ima = SENJO, todoku = SENJO }, yosu(true, true, false))).toBe(nil)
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
		for _, ninzu in { true, false } do
			local s = SentakuMaki.sunpoOf(SentakuMaki.haichiOf(ookisa[1], ookisa[2], false), ninzu)
			for dan = if ninzu then NINZU else SENJO, SentakuMaki.KAZU do
				local kei = 0
				for _, men in SentakuMaki.menOf(s, dan) do
					kei += men.width
				end
				expect(kei).toBe(s.w)
			end
			expect(SentakuMaki.menOf(s, SHUTSUGEKI)[NINZU].width).toBe(if ninzu then s.c else 0)
			expect(s.chh > 0).toBe(true)
		end
	end
end)
