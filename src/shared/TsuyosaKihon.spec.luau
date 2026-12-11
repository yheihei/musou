--!strict
-- 敵軍の名前のある将と首領の既定の強さの組（#483。Config.luau の Stats 節の TsuyosaKihon。Jonin.kihonTsuyosaOf）。
-- 部隊にもステージにも組を書かない敵軍の将は既定の組 Binsoku、名前の無い役（Characters.luau の yaku）と味方軍の将は組なし、
-- 違う組（Oite・Kyoteki・Doko）を書いた将はその組のまま
local Characters = require("./Characters")
local Config = require("./Config")
local Haichi = require("./Haichi")
local Kata = require("./Kata")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local KIHON = "Binsoku"

test("既定の組は TsuyosaKumi にある Binsoku（移動・型の速さ 1.2 倍、型の間隔 1/1.2）", function()
	expect(Config.Stats.TsuyosaKihon).toBe(KIHON)
	expect(Config.Stats.TsuyosaKumi[KIHON] ~= nil).toBe(true)
	expect(Kata.hayasaOf(KIHON)).toBeNear(1.2, 1e-9)
	expect(Kata.kankakuBairitsuOf(KIHON)).toBeNear(1 / 1.2, 1e-9)
end)

test(
	"既定と同じ組は部隊にもステージにも書かない。試験の上忍は名前の無い役",
	function()
		for haichiId, haichi in Haichi.definitions do
			for _, butai in haichi.butai do
				expect({ haichiId, butai.id, butai.tsuyosa == KIHON } :: { any }).toEqual(
					{ haichiId, butai.id, false } :: { any }
				)
			end
		end
		for stageId, stage in Stages.definitions do
			local kumi = stage.shuryoTsuyosa
			expect({ stageId, kumi ~= nil and kumi.tekigun == KIHON } :: { any }).toEqual({ stageId, false } :: { any })
		end
		for id, character in Characters.definitions do
			if character.shiken then
				expect({ id, Characters.yakuKa(id) } :: { any }).toEqual({ id, true } :: { any })
			end
		end
	end
)
