--!strict
local Haichi = require("./Haichi")
local Stages = require("./Stages")
local Tochaku = require("./Tochaku")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local haichi = Haichi.get("Iga1") :: Haichi.Haichi
local joken = (Stages.get("Iga1") :: Stages.Stage).tochaku :: Stages.Tochaku

test(
	"伊賀1のアトザの到着は、風魔の本陣の隣の崖上・峠の中腹・水源のどれかの陥落かアウンの最終離脱（#184）",
	function()
		expect(joken.jonin).toBe("Atoza")
		expect(Tochaku.tonariOf(haichi)).toEqual({ Gakeue = true, Chufuku = true, Suigen = true })
	end
)

test("隣の拠点は味方軍の制圧でだけ着く", function()
	local tonari = Tochaku.tonariOf(haichi)
	expect(Tochaku.seiatsuDeTsuku(joken, tonari, "Gakeue", "Mikatagun")).toBe(true)
	expect(Tochaku.seiatsuDeTsuku(joken, tonari, "Suigen", "Mikatagun")).toBe(true)
	expect(Tochaku.seiatsuDeTsuku(joken, tonari, "Gakeue", "Tekigun")).toBe(false)
	expect(Tochaku.seiatsuDeTsuku(joken, tonari, "Fumoto", "Mikatagun")).toBe(false)
end)

test("最終離脱はアウンだけで着く", function()
	expect(Tochaku.taijoDeTsuku(joken, "Aun")).toBe(true)
	expect(Tochaku.taijoDeTsuku(joken, "Karma")).toBe(false)
end)

test(
	"途中で着くのは伊賀1と同じ決まりの帳簿の試作だけで、敗北確認は首領が開始からいる",
	function()
		expect((Stages.get("Iga1Gundan") :: Stages.Stage).tochaku).toEqual(joken)
		expect((Stages.get("Iga1Haiboku") :: Stages.Stage).tochaku).toBe(nil)
		expect((Stages.get("Test") :: Stages.Stage).tochaku).toBe(nil)
	end
)
