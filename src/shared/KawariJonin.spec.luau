--!strict
local Haichi = require("./Haichi")
local KawariJonin = require("./KawariJonin")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 味方の宇迦と於兎の隊、名前の無い守備、敵の於兎の隊
local HAICHI = {
	stageId = "X",
	kyoten = {},
	tsunagari = {},
	butai = {
		{ id = "Honjin", gun = "Mikatagun", jonin = nil, hoshin = "Boei", kyoten = "A" },
		{ id = "Uka", gun = "Mikatagun", jonin = "KariUkaKo", hoshin = "Koryaku", kyoten = "A" },
		{ id = "Oto", gun = "Mikatagun", jonin = "KariOtoKo", hoshin = "Koryaku", kyoten = "A" },
		{ id = "Teki", gun = "Tekigun", jonin = "KariOto", hoshin = "Boei", kyoten = "B" },
	},
} :: any

test("選ばれた人物と同じ味方の将だけを、別々の名前の無い上忍に代える", function()
	expect(KawariJonin.hyoOf(HAICHI, { "Jin", "Oto" })).toEqual({ KariOtoKo = "KawariKoga1" })
	-- 何人が選んでも、選ばれた人物の将をみな代える
	expect(KawariJonin.hyoOf(HAICHI, { "Oto", "KariUka" })).toEqual({
		KariUkaKo = "KawariKoga1",
		KariOtoKo = "KawariKoga2",
	})
	expect(KawariJonin.hyoOf(HAICHI, { "Jin" })).toEqual({})
	expect(KawariJonin.hyoOf(nil, { "Oto" })).toEqual({})
end)

test("代えた配置は将だけが変わり、元の配置は書き換えない", function()
	local result: Haichi.Haichi = KawariJonin.haichiOf(HAICHI, { KariOtoKo = "KawariKoga1" })
	expect(result.butai[3]).toEqual({
		id = "Oto",
		gun = "Mikatagun",
		jonin = "KawariKoga1",
		hoshin = "Koryaku",
		kyoten = "A",
	})
	expect(HAICHI.butai[3].jonin).toBe("KariOtoKo")
	-- 代える将がいなければ、同じ表をそのまま返す
	expect(KawariJonin.haichiOf(HAICHI, {}) == HAICHI).toBe(true)
end)
