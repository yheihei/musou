--!strict
local ActionState = require("./ActionState")
local Config = require("./Config")
local OugiMiseba = require("./OugiMiseba")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local P = Config.OugiMiseba

-- 判定の時刻だけを読むための、仮のタイムライン
local function timelineOf(hits: { any }): ActionState.Timeline
	return { Startup = 0.5, Active = 1, Recovery = 0.3, CancelFrom = 1.8, Advance = 0, Hits = hits } :: any
end

test("続けて出した時と、危機・軽減・上の大演出の間は見せ場を出さない", function()
	expect(OugiMiseba.miseruKa(nil, false, false, false)).toBe(true)
	expect(OugiMiseba.miseruKa(P.Aida, false, false, false)).toBe(true)
	expect(OugiMiseba.miseruKa(P.Aida - 0.01, false, false, false)).toBe(false)
	expect(OugiMiseba.miseruKa(nil, true, false, false)).toBe(false)
	expect(OugiMiseba.miseruKa(nil, false, true, false)).toBe(false)
	expect(OugiMiseba.miseruKa(nil, false, false, true)).toBe(false)
end)

test("当たりの時刻は最初と最後の判定から読み、判定の無い技では決めない", function()
	local yotei = OugiMiseba.yoteiOf(timelineOf({
		{ Shape = { Kind = "Sphere", Radius = 5 }, Delay = 0.6 },
		{ Shape = { Kind = "Sphere", Radius = 5 }, Repeat = 2, Interval = 0.2 },
	})) :: OugiMiseba.Yotei
	expect(math.abs(yotei.saisho - 0.5) < 1e-6).toBe(true)
	expect(math.abs(yotei.saigo - 1.1) < 1e-6).toBe(true)
	expect(yotei.tobu).toBe(0)
	-- 前へ飛ぶ判定は、最後の一撃の時だけ、届くまでの秒を持つ
	local tobi = { Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 }, Delay = 0.4 }
	local mae = { Shape = { Kind = "Line", Length = 60, Width = 3, Speed = 60 } }
	expect((OugiMiseba.yoteiOf(timelineOf({ mae, tobi })) :: OugiMiseba.Yotei).tobu).toBe(0.25)
	expect(OugiMiseba.yoteiOf(timelineOf({}))).toBe(nil)
end)

test("溜めの寄りは最初の当たりの前に終わり、残りが無ければ寄らない", function()
	local iri, tamotsu = OugiMiseba.yoseOf(0.9, 0.1)
	expect(iri).toBe(P.Gakaku.Iri)
	expect(math.abs(0.1 + (iri :: number) + tamotsu + P.Gakaku.Mae - 0.9) < 1e-6).toBe(true)
	-- 短い溜めでは、寄せる秒のほうを縮める
	local mijikai, nashi = OugiMiseba.yoseOf(P.Gakaku.Mae + P.Gakaku.IriMin, 0)
	expect(mijikai :: number <= P.Gakaku.Iri).toBe(true)
	expect(nashi).toBe(0)
	expect((OugiMiseba.yoseOf(P.Gakaku.Mae + P.Gakaku.IriMin, 0.01))).toBe(nil)
end)

test(
	"ゲージの合図は増えた時だけで、一度に増えても一番新しい丸の 1 つにする",
	function()
		expect({ OugiMiseba.aizuOf(nil, 4, 4) }).toEqual({ nil :: any, false })
		expect({ OugiMiseba.aizuOf(1, 2, 4) }).toEqual({ 2 :: any, false })
		expect({ OugiMiseba.aizuOf(1, 4, 4) }).toEqual({ 4 :: any, true })
		expect({ OugiMiseba.aizuOf(3, 2, 4) }).toEqual({ nil :: any, false })
	end
)
