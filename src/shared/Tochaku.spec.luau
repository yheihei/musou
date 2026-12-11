--!strict
local Haichi = require("./Haichi")
local Stages = require("./Stages")
local Tochaku = require("./Tochaku")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local haichi = Haichi.get("Iga1") :: Haichi.Haichi
local joken = (Stages.get("Iga1") :: Stages.Stage).tochaku :: Stages.Tochaku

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
