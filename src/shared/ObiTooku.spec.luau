--!strict
local GundanNotice = require("./GundanNotice")
local ObiTooku = require("./ObiTooku")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("消える距離より遠ければ遠い。位置が分からなければ近い扱い", function()
	expect(ObiTooku.tookuKa({ x = 0, z = 0 }, { x = 0, z = 160 }, 160)).toBe(false)
	expect(ObiTooku.tookuKa({ x = 0, z = 0 }, { x = 120, z = 120 }, 160)).toBe(true)
	expect(ObiTooku.tookuKa(nil, { x = 999, z = 0 }, 160)).toBe(false)
	expect(ObiTooku.tookuKa({ x = 999, z = 0 }, nil, 160)).toBe(false)
end)

test("遠い再出撃と士気は出さず、退避と予備兵なしはまとめ、ほかは出す", function()
	expect(ObiTooku.gundanOf("Saishutsugeki", true)).toBe("Dasanai")
	expect(ObiTooku.gundanOf("Taihi", true)).toBe("Matomeru")
	expect(ObiTooku.gundanOf("Fuka", true)).toBe("Matomeru")
	expect(ObiTooku.gundanOf("Uchitori", true)).toBe("Dasu")
	expect(ObiTooku.gundanOf("Kyuchi", true)).toBe("Dasu")
	expect(ObiTooku.gundanOf("Saishutsugeki", false)).toBe("Dasu")
	expect(ObiTooku.shikiOf(true)).toBe("Dasanai")
	expect(ObiTooku.shikiOf(false)).toBe("Dasu")
end)

test("届いた位置の形を確かめる", function()
	expect(ObiTooku.isPoint({ x = 1, z = 2 })).toBe(true)
	expect(ObiTooku.isPoint({ x = 1 })).toBe(false)
	expect(ObiTooku.isPoint({ x = 0 / 0, z = 0 })).toBe(false)
	expect(ObiTooku.isPoint("1,2")).toBe(false)
end)

test(
	"遠い退避をまとめる。同じ将は後のものだけ、2 人から ID と添え書きを持たない",
	function()
		local function taihi(id: string, name: string): GundanNotice.Notice
			return { kind = "Taihi", name = name, gun = "Mikatagun", yobihei = 3, saki = nil, id = id, jonin = id }
		end
		local hitori = GundanNotice.tookuMatomeOf({ taihi("a", "令"), taihi("a", "令") })
		expect(hitori.id).toBe("a")
		expect(hitori.ninzu).toBe(nil)
		local futari = GundanNotice.tookuMatomeOf({ taihi("a", "令"), taihi("b", "結") })
		expect(futari.ninzu).toBe(2)
		expect(futari.id).toBe(nil)
		expect(futari.jonin).toBe(nil)
		expect(GundanNotice.detailOf(futari)).toBe("")
		expect(futari.name ~= "令").toBe(true)
	end
)
