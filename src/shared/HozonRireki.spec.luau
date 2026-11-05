--!strict
-- 保存のやり直しで同じ変更を一度だけ当てる履歴の計算（#150 の PM判断 2026-11-05 20:08）

local HozonRireki = require("./HozonRireki")
local Jukurendo = require("./Jukurendo")
local Tokugi = require("./Tokugi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local SPEC = { new = Tokugi.new, normalize = Tokugi.normalize, apply = Tokugi.apply }
local MAKI = { character = "Jin", makimono = 4 }
local LIMIT = 3

local function jin(raw: any): number
	return Tokugi.recordOf(Tokugi.normalize(raw) :: Tokugi.Data, "Jin").makimono
end

local function saved(makimono: number): Tokugi.Data
	return { version = Tokugi.VERSION, characters = { Jin = { makimono = makimono, tokugi = { "Goriki1" } } } }
end

test(
	"履歴の無い今までの記録は何も当てていないとして読み、ほかの項目は変えない",
	function()
		expect(HozonRireki.read(saved(5))).toEqual({})
		expect(HozonRireki.appliedOf(saved(5), "a")).toBe(0)
		local written = HozonRireki.applyOnce(SPEC, saved(5), "a", 0, { MAKI }, LIMIT)
		expect(jin(written)).toBe(9)
		expect(written.version).toBe(Tokugi.VERSION)
		expect(written.characters.Jin.tokugi).toEqual({ "Goriki1" })
		expect(written.rireki).toEqual({ { id = "a", n = 1 } })
	end
)

test("書いた値を読み直して同じ変更を当てても、二度は入らない", function()
	local once = HozonRireki.applyOnce(SPEC, saved(5), "a", 0, { MAKI }, LIMIT)
	local twice = HozonRireki.applyOnce(SPEC, once, "a", 0, { MAKI }, LIMIT)
	expect(jin(twice)).toBe(9)
	expect(twice.rireki).toEqual({ { id = "a", n = 1 } })
end)

test("やり直しで増えた変更は、当ててない分だけ当てる", function()
	local once = HozonRireki.applyOnce(SPEC, saved(5), "a", 0, { MAKI }, LIMIT)
	local more = HozonRireki.applyOnce(SPEC, once, "a", 0, { MAKI, { character = "Jin", makimono = 1 } }, LIMIT)
	expect(jin(more)).toBe(10)
	expect(more.rireki).toEqual({ { id = "a", n = 2 } })
end)

test("書けた後の次の変更は、番号が続いて当たる", function()
	local once = HozonRireki.applyOnce(SPEC, saved(5), "a", 0, { MAKI }, LIMIT)
	local next = HozonRireki.applyOnce(SPEC, once, "a", 1, { MAKI }, LIMIT)
	expect(jin(next)).toBe(13)
	expect(next.rireki).toEqual({ { id = "a", n = 2 } })
end)

test("別の入室の変更は別に数える", function()
	local a = HozonRireki.applyOnce(SPEC, saved(5), "a", 0, { MAKI }, LIMIT)
	local b = HozonRireki.applyOnce(SPEC, a, "b", 0, { MAKI }, LIMIT)
	expect(jin(b)).toBe(13)
	expect(b.rireki).toEqual({ { id = "a", n = 1 }, { id = "b", n = 1 } })
	-- a のやり直しは b の後でも二度入らない
	local again = HozonRireki.applyOnce(SPEC, b, "a", 0, { MAKI }, LIMIT)
	expect(jin(again)).toBe(13)
end)

test("履歴は最近書いた入室から上限まで。書いた入室は一番新しくする", function()
	local entries = {}
	for _, id in { "a", "b", "c", "d" } do
		entries = HozonRireki.remember(entries, id, 1, LIMIT)
	end
	expect(entries).toEqual({ { id = "b", n = 1 }, { id = "c", n = 1 }, { id = "d", n = 1 } })
	entries = HozonRireki.remember(entries, "b", 2, LIMIT)
	expect(entries).toEqual({ { id = "c", n = 1 }, { id = "d", n = 1 }, { id = "b", n = 2 } })
end)

test("形の違う履歴は捨てて読み、記録は残す", function()
	local broken: any = saved(5)
	broken.rireki = { "x", { id = 1, n = 1 }, { id = "a" }, { id = "b", n = 2 } }
	expect(HozonRireki.read(broken)).toEqual({ { id = "b", n = 2 } })
	broken.rireki = "x"
	expect(HozonRireki.read(broken)).toEqual({})
	local written = HozonRireki.applyOnce(SPEC, broken, "a", 0, { MAKI }, LIMIT)
	expect(jin(written)).toBe(9)
	-- 表でない値は新規の記録として書く
	expect(jin(HozonRireki.applyOnce(SPEC, "x", "a", 0, { MAKI }, LIMIT))).toBe(4)
	expect(jin(HozonRireki.applyOnce(SPEC, nil, "a", 0, { MAKI }, LIMIT))).toBe(4)
end)

test("読んだ値も渡した変更も書き換えない", function()
	local raw = saved(5)
	local changes = { MAKI }
	HozonRireki.applyOnce(SPEC, raw, "a", 0, changes, LIMIT)
	expect(raw).toEqual(saved(5))
	expect(changes).toEqual({ MAKI })
end)

test("特技と熟練度の normalize は履歴を読まず、記録に出さない", function()
	local written = HozonRireki.applyOnce(SPEC, saved(5), "a", 0, { MAKI }, LIMIT)
	expect((Tokugi.normalize(written) :: any).rireki).toBe(nil)
	local jukurendoSpec = {
		new = Jukurendo.new,
		normalize = Jukurendo.normalize,
		apply = function(data: Jukurendo.Data, change: Jukurendo.Change): Jukurendo.Data
			return Jukurendo.apply(data, change)
		end,
	}
	local learned = HozonRireki.applyOnce(jukurendoSpec, nil, "a", 0, { { jukurendo = { Buyu = 5 } } }, LIMIT)
	expect(learned.rireki).toEqual({ { id = "a", n = 1 } })
	expect((Jukurendo.normalize(learned) :: any).rireki).toBe(nil)
	expect((Jukurendo.normalize(learned) :: any).jukurendo.Buyu).toBe(5)
end)
