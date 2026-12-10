--!strict
-- 伊賀4 の名前のある敵将と首領の孫市の強さの組（#483）。伊賀3 と同じ組 Binsoku を表に書くだけで、新しい組やステージの
-- 分かれ道は作らない。名前の無い役（鉄砲頭・窮地の頭・灯を壊しに来る隊）には付けない
local Config = require("./Config")
local Haichi = require("./Haichi")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local NAMAE_ARU = {
	TekiKohaku = true,
	TekiBenten = true,
	TekiNagisa = true,
	TekiIchiya = true,
	TekiKuon = true,
	TekiSeori = true,
}

test(
	"伊賀4 の名前のある敵将 6 人の部隊と首領の孫市は Binsoku、ほかの敵軍の部隊には強さの組が無い",
	function()
		local haichi = Haichi.get("Iga4") :: Haichi.Haichi
		local kazu = 0
		for _, butai in haichi.butai do
			if butai.gun ~= "Tekigun" then
				continue
			end
			if NAMAE_ARU[butai.id] then
				kazu += 1
				expect({ butai.id, butai.tsuyosa } :: { any }).toEqual({ butai.id, "Binsoku" } :: { any })
			else
				expect({ butai.id, butai.tsuyosa } :: { any }).toEqual({ butai.id } :: { any })
			end
		end
		expect(kazu).toBe(6)
		local stage = Stages.get("Iga4") :: Stages.Stage
		expect(stage.shuryoTsuyosa).toEqual({ tekigun = "Binsoku" })
		-- 組の値は伊賀3 と同じ表（移動・型の速さ 1.2 倍）
		expect((Stages.get("Iga3") :: Stages.Stage).shuryoTsuyosa).toEqual(stage.shuryoTsuyosa)
		expect(Config.Stats.TsuyosaKumi.Binsoku ~= nil).toBe(true)
	end
)
