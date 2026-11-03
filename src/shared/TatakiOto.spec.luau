--!strict
local Config = require("./Config")
local Sounds = require("./Sounds")
local TatakiOto = require("./TatakiOto")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test(
	"試す音があればそれを、無ければ登録した素材を返し、どちらも無ければ nil",
	function()
		expect(TatakiOto.idOf(nil, nil)).toBe(nil)
		expect(TatakiOto.idOf(123, nil)).toBe(123)
		expect(TatakiOto.idOf(123, 456)).toBe(456)
	end
)

test("素材は本人の添付音で、登録の前は登録済みの打撃音で代える（#138）", function()
	expect(TatakiOto.SOZAI.file).toBe("Cannon01-1.mp3")
	expect(Config.TatakiOto.Id).toBe(nil)
	expect(Sounds.get(Config.TatakiOto.Daiyaku) ~= nil).toBe(true)
end)

test("接地音を鳴らす型は棍棒を地面へ叩きつける 6 つだけ（#138）", function()
	local kojin = Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }
	local found = {}
	for _, kata in kojin do
		for id, def in kata do
			if def.Settchi then
				found[id] = true
			end
		end
	end
	expect(found).toEqual({
		AunTataki = true,
		AunKyojin = true,
		AtozaTataki = true,
		AtozaJiwari = true,
		AtozaShogeki = true,
		AtozaOmagatoki = true,
	})
end)
