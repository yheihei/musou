--!strict
local Config = require("./Config")
local Kata = require("./Kata")
local KosenFuri = require("./KosenFuri")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local PARAMS: KosenFuri.Params = { Enabled = true, Ma = 1, MaRandom = 1 }

local function idsOf(entries: { Kata.Entry }): { [string]: boolean }
	local ids: { [string]: boolean } = {}
	for _, entry in entries do
		ids[entry.id] = true
	end
	return ids
end

test("上忍の型は、近くで振る袈裟斬りと連斬だけを見た目に出す", function()
	local ids = idsOf(KosenFuri.kohoOf(Kata.musouNashi(Kata.listOf(false))))
	expect(ids.Kesagiri).toBe(true)
	expect(ids.Renzan).toBe(true)
	-- ためる旋風と、投げる手裏剣打ちは出さない
	expect(ids.Senpu).toBe(nil)
	expect(ids.Shurikenuchi).toBe(nil)
end)

test("キャラクターごとの型は、分銅・接地・遠くへ届く型・ためる型を除く", function()
	local karma = idsOf(KosenFuri.kohoOf(Kata.musouNashi(Kata.listOf(false, nil, "Karma"))))
	expect(karma.KarmaKama).toBe(true)
	expect(karma.KarmaKeri).toBe(true)
	expect(karma.KarmaNage).toBe(nil)
	expect(karma.KarmaMawashi).toBe(nil)
	expect(karma.KarmaHitomi).toBe(nil)
	local aun = idsOf(KosenFuri.kohoOf(Kata.musouNashi(Kata.listOf(false, nil, "Aun"))))
	expect(aun.AunHarai).toBe(true)
	expect(aun.AunKaeshi).toBe(true)
	expect(aun.AunTataki).toBe(nil)
	expect(aun.AunSenpu).toBe(nil)
	local atoza = idsOf(KosenFuri.kohoOf(Kata.musouNashi(Kata.listOf(false, nil, "Atoza"))))
	expect(atoza.AtozaHarai).toBe(true)
	expect(atoza.AtozaKachiage).toBe(true)
	expect(atoza.AtozaTataki).toBe(nil)
	expect(atoza.AtozaShogeki).toBe(nil)
end)

test("間合いの外の相手には出す型が無い（向くだけになる）", function()
	local koho = KosenFuri.kohoOf(Kata.musouNashi(Kata.listOf(false, nil, "Karma")))
	-- 11/12 の観察の 20 スタッドでは、投げる型を除いたので選べない
	expect(Kata.choose(koho, 20, 0)).toBe(nil)
	-- 蹴りは続きだけで出す型（重み 0）なので、蹴りの間合い 9 の中でも選ばず、鎌の間合い 7 の中で鎌を選ぶ
	expect(Kata.choose(koho, 8, 0)).toBe(nil)
	expect(Kata.choose(koho, 7, 0)).toBe("KarmaKama")
	expect(Kata.choose(koho, 5, 0.999)).toBe("KarmaKama")
end)

test("判定に見た目を持つ型は出さない", function()
	local def = table.clone(Config.Kata.Jonin.Kesagiri)
	expect(KosenFuri.daseru(def)).toBe(true)
	local hit = table.clone(def.Hits[1])
	hit.Mitame = "Shuriken"
	def.Hits = { hit }
	expect(KosenFuri.daseru(def)).toBe(false)
end)

test("次の型は、終わってから 1〜2 秒の間を置く", function()
	expect(KosenFuri.tsugiOf(10, 0, PARAMS)).toBe(11)
	expect(KosenFuri.tsugiOf(10, 0.5, PARAMS)).toBe(11.5)
	expect(KosenFuri.tsugiOf(10, 0.999, PARAMS) < 12).toBe(true)
end)

test("最初の型は 0〜2 秒ずらし、全員が同時に振らない", function()
	expect(KosenFuri.hajimeOf(10, 0, PARAMS)).toBe(10)
	expect(KosenFuri.hajimeOf(10, 0.25, PARAMS)).toBe(10.5)
	expect(KosenFuri.hajimeOf(10, 0.999, PARAMS) < 12).toBe(true)
end)

test("Config の間は PM判断の 1〜2 秒", function()
	expect(Config.KosenFuri.Ma).toBe(1)
	expect(Config.KosenFuri.Ma + Config.KosenFuri.MaRandom).toBe(2)
end)
