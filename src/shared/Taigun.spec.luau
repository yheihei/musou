--!strict
local Config = require("./Config")
local Taigun = require("./Taigun")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local BANGO = { A = 1, B = 2, C = 3 }

local function retsu(id: string, dan: string, owari: string?): Taigun.Retsu
	return { id = id, dan = dan, owari = owari, x = 0, z = 0, haba = 60, ninzu = 8, shurui = "Jin" }
end

local function eranda(list: { Taigun.Retsu }, ima: number, jogen: number): { string }
	local ids = {}
	for _, item in
		Taigun.erabu(list, BANGO, ima, jogen, function(): boolean
			return true
		end)
	do
		table.insert(ids, item.id)
	end
	return ids
end

test("出る段から消える段の手前まで出す。段の並びに無い段の列は出さない", function()
	local list = { retsu("a", "A", "C"), retsu("b", "B"), retsu("mada", "Mada") }
	expect(eranda(list, 0, 1000)).toEqual({})
	expect(eranda(list, 1, 1000)).toEqual({ "a" })
	expect(eranda(list, 2, 1000)).toEqual({ "b", "a" })
	expect(eranda(list, 3, 1000)).toEqual({ "b" })
end)

test("部品の合計が上限を超えるときは、後の段の列を残す", function()
	local list = { retsu("a", "A"), retsu("b", "B") }
	expect(eranda(list, 2, Taigun.buhinOf(list[1]) * 2 - 1)).toEqual({ "b" })
end)

test("列の部品の数は、数えた数と同じ", function()
	local item = retsu("a", "A")
	expect(#Taigun.katachiOf(item)).toBe(Taigun.buhinOf(item))
end)

test("列の正面の側へ離れた所からだけ見える。正面の向きは muki で回る", function()
	local c = Config.Taigun
	local item = retsu("a", "A")
	expect(Taigun.mieruKa(item, 0, c.Chikai, true)).toBe(true)
	expect(Taigun.mieruKa(item, 0, c.Chikai, false)).toBe(false)
	expect(Taigun.mieruKa(item, 0, -200, true)).toBe(false)
	expect(Taigun.mieruKa(item, 0, c.Tooi + 1, true)).toBe(false)
	item.muki = 90
	expect(Taigun.mieruKa(item, 200, 0, false)).toBe(true)
	expect(Taigun.mieruKa(item, 0, 200, true)).toBe(false)
end)

test("表に書き間違いが無い", function()
	expect(Taigun.check()).toEqual({})
end)
