--!strict
local Config = require("./Config")
local GeninKotai = require("./GeninKotai")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 割合を書いたステージ Ari だけが 0.5、ほかは 0.2 の作り物の値
local function paramsOf(): Config.GeninKotaiSection
	local params = table.clone(Config.GeninKotai)
	params.MaxKotai = 100
	params.MaxKotaiStage = {}
	params.MikataRate = 0.2
	params.MikataRateStage = { Ari = 0.5 }
	return params
end

test(
	"味方軍の割合は、書いたステージだけその値で、ほかとステージが無いときは既定の値",
	function()
		local params = paramsOf()
		expect(GeninKotai.mikataRateOf("Ari", params)).toBe(0.5)
		expect(GeninKotai.mikataRateOf("Nai", params)).toBe(0.2)
		expect(GeninKotai.mikataRateOf(nil, params)).toBe(0.2)
	end
)

test("味方軍の割合の欄を省くと、どのステージも既定の値", function()
	local params = paramsOf()
	params.MikataRateStage = nil
	expect(GeninKotai.mikataRateOf("Ari", params)).toBe(0.2)
end)

test("体のプールは、割合を書いたステージの味方軍だけ、割合の比で増える", function()
	local params = paramsOf()
	local pool: Config.KotaiPoolSection = {
		Prewarm = { Mikatagun = 20, Tekigun = 100 },
		MaxIdle = { Mikatagun = 30, Tekigun = 150 },
		PrewarmPerFrame = 2,
	}
	local function kazu(stageId: string, gun: "Mikatagun" | "Tekigun"): { number }
		local prewarm, maxIdle = GeninKotai.poolOf(stageId, gun, params, pool)
		return { prewarm, maxIdle }
	end
	expect(kazu("Ari", "Mikatagun")).toEqual({ 50, 75 })
	expect(kazu("Ari", "Tekigun")).toEqual({ 100, 150 })
	expect(kazu("Nai", "Mikatagun")).toEqual({ 20, 30 })
end)
