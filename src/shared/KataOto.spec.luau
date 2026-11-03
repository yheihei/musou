--!strict
local Config = require("./Config")
local KataOto = require("./KataOto")
local Sounds = require("./Sounds")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local KARMA = (Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }).Karma

test("カルマの型はどれも振りの音を持ち、登録表にある名前だけを使う（#138）", function()
	for id, def in KARMA do
		local oto = def.Oto
		if not oto then
			error(`{id} に Oto が無い`)
		end
		for _, item in { oto.Furi, oto.Atari, oto.Saigo } :: { Config.KataOtoItem } do
			expect(Sounds.get(item.Sound) ~= nil).toBe(true)
			expect(item.Volume > 0 and item.Volume <= 1).toBe(true)
		end
	end
end)

test("Oto の無い型は Swing、Saigo は最後の判定だけ（#138）", function()
	expect(KataOto.furiOf(Config.Kata.Jonin.Kesagiri, false).Sound).toBe("Swing")
	expect(KataOto.furiOf(Config.Kata.Jonin.Kesagiri, true).Sound).toBe("Swing")
	expect(KataOto.atariOf(nil)).toBe(nil)
	local musou = KARMA.KarmaMusou
	local oto = musou.Oto :: Config.KataOtoDef
	expect(KataOto.furiOf(musou, false).Sound).toBe(oto.Furi.Sound)
	expect(KataOto.furiOf(musou, true).Sound).toBe((oto.Saigo :: Config.KataOtoItem).Sound)
end)

test("続けて当たる回しと無双は当たりの音を重ねない（#138）", function()
	expect(KataOto.atariOf(KARMA.KarmaMawashi)).toBe(nil)
	expect(KataOto.atariOf(KARMA.KarmaMusou)).toBe(nil)
	expect(Config.KataOto.AtariKankaku > 0).toBe(true)
end)
