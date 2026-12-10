--!strict
local Config = require("./Config")
local Kata = require("./Kata")
local MusouOto = require("./MusouOto")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test(
	"試す音があればそれを、無ければ登録した素材を返し、どちらも無ければ nil",
	function()
		expect(MusouOto.idOf(nil, nil)).toBe(nil)
		expect(MusouOto.idOf(123, nil)).toBe(123)
		expect(MusouOto.idOf(nil, 456)).toBe(456)
		expect(MusouOto.idOf(123, 456)).toBe(456)
		expect(MusouOto.idOf(0, 1.5)).toBe(nil)
	end
)

test("素材は本人の添付音で、登録したアセットを鳴らす（#138）", function()
	expect(MusouOto.SOZAI.file).toBe("Onoma-Syakiin04-2(Short).mp3")
	expect(MusouOto.SOZAI.license).toBe("CC BY 4.0")
	expect(Config.MusouOto.Id).toBe(87007318225151)
	expect(Config.MusouOto.Volume > 0).toBe(true)
end)

test(
	"発動音を鳴らす敵将の型はカルマの無双・アウンの巨人の一撃・アトザの逢魔刻と、伊賀2 の襲来側 3 人の乱舞だけ（#138・#194）",
	function()
		local kojin = Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }
		local found = {}
		for _, kata in kojin do
			for id, def in kata do
				if def.MusouHatsudo then
					found[id] = true
				end
			end
		end
		expect(found).toEqual({
			KarmaMusou = true,
			AunKyojin = true,
			AtozaOmagatoki = true,
			SakuyaRanbu = true,
			KohakuRanbu = true,
			GanziShikkoku = true,
			-- 伊賀3 の甲賀の敵将（#251）
			OtoUsagi = true,
			UkaKyubi = true,
			OenIto = true,
			-- コンガ・イズナ（#279）
			KongaTosshin = true,
			IzunaKudagitsune = true,
			-- 伊賀4 のイチヤ（#412）
			IchiyaRanbu = true,
			-- 伊賀4 の瀬織（#414）
			SeoriRanbu = true,
			-- 伊賀4 の孫市（#409）
			MagoichiRanbu = true,
			-- 伊賀4 の弁天（#410）
			BentenRanbu = true,
			-- 伊賀4 の凪紗（#411）・久遠（#413）
			NagisaRanbu = true,
			KuonRanbu = true,
		})
		for id in found do
			expect((Kata.get(id) :: Kata.Entry).def.MusouHatsudo).toBe(true)
		end
	end
)
