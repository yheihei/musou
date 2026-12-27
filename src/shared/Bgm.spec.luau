--!strict
local Bgm = require("./Bgm")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local NARABI = { "A", "B", "C", "D" }
local HYO: { [string]: Bgm.DanKyoku } = {
	B = { kyoku = "Iga1" },
	D = { kyoku = Bgm.KITEI, muon = 1 },
	Mada = { kyoku = "Iga3" },
}

test("段の曲は、書いた段から次に書いた段までつづく", function()
	expect(Bgm.danKyokuOf(HYO, NARABI, "A", nil)).toBe(nil)
	expect(Bgm.danKyokuOf(HYO, NARABI, "B", nil)).toBe(HYO.B)
	expect(Bgm.danKyokuOf(HYO, NARABI, "C", nil)).toBe(HYO.B)
	expect(Bgm.danKyokuOf(HYO, NARABI, "D", HYO.B)).toBe(HYO.D)
	-- 段の番号だけで決まる（前の出撃の曲を引きずらない）
	expect(Bgm.danKyokuOf(HYO, NARABI, "A", HYO.D)).toBe(nil)
end)

test(
	"段が分からない間は前の曲のまま。表の無いステージは、いつもステージの曲",
	function()
		expect(Bgm.danKyokuOf(HYO, NARABI, "", HYO.D)).toBe(HYO.D)
		expect(Bgm.danKyokuOf(HYO, NARABI, nil, HYO.B)).toBe(HYO.B)
		-- 表にだけあって、段の並びに無い ID
		expect(Bgm.danKyokuOf(HYO, NARABI, "Mada", HYO.B)).toBe(HYO.B)
		expect(Bgm.danKyokuOf(nil, NARABI, "B", HYO.D)).toBe(nil)
	end
)

test("段で替わる曲の行は、鳴らせる曲と、0 以上の秒を指す", function()
	for _, hyo in Bgm.battleByDan do
		for _, gyo in hyo do
			expect(gyo.kyoku == Bgm.KITEI or Bgm.battleByStage[gyo.kyoku] ~= nil).toBe(true)
			expect((gyo.sage or 0) >= 0 and (gyo.muon or 0) >= 0).toBe(true)
		end
	end
end)
