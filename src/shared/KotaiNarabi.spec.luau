--!strict
local KotaiNarabi = require("./KotaiNarabi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function wa(hankei: number, kazu: number): KotaiNarabi.Narabi
	return { shurui = "Wa", jonin = "Sho", hankei = hankei, kazu = kazu }
end

local function kyoriOf(a: KotaiNarabi.Point, b: KotaiNarabi.Point): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

test("輪の席は、中心から半径の円の上に、等しい角度で並ぶ（#356）", function()
	local narabi = wa(10, 14)
	local chushin = { x = 30, z = -50 }
	local mae: KotaiNarabi.Point? = nil
	for seki = 1, 14 do
		local ten = KotaiNarabi.tenOf(narabi, chushin, seki) :: KotaiNarabi.Point
		expect(math.abs(kyoriOf(ten, chushin) - 10) < 1e-9).toBe(true)
		if mae then
			-- 隣の席との間はどこも同じ（弦の長さ）
			expect(math.abs(kyoriOf(ten, mae) - KotaiNarabi.aidaOf(narabi)) < 1e-9).toBe(true)
		end
		mae = ten
	end
	-- 最後の席と 1 番の席の間も同じ（一周つながる）
	local ichi = KotaiNarabi.tenOf(narabi, chushin, 1) :: KotaiNarabi.Point
	expect(math.abs(kyoriOf(mae :: KotaiNarabi.Point, ichi) - KotaiNarabi.aidaOf(narabi)) < 1e-9).toBe(true)
end)

test("輪の 1 番の席は北（z の -）で、時計回りに東（x の +）へ進む", function()
	local narabi = wa(8, 4)
	local chushin = { x = 100, z = 200 }
	local kita = KotaiNarabi.tenOf(narabi, chushin, 1) :: KotaiNarabi.Point
	local higashi = KotaiNarabi.tenOf(narabi, chushin, 2) :: KotaiNarabi.Point
	local minami = KotaiNarabi.tenOf(narabi, chushin, 3) :: KotaiNarabi.Point
	local nishi = KotaiNarabi.tenOf(narabi, chushin, 4) :: KotaiNarabi.Point
	expect(math.abs(kita.x - 100) < 1e-9 and math.abs(kita.z - 192) < 1e-9).toBe(true)
	expect(math.abs(higashi.x - 108) < 1e-9 and math.abs(higashi.z - 200) < 1e-9).toBe(true)
	expect(math.abs(minami.x - 100) < 1e-9 and math.abs(minami.z - 208) < 1e-9).toBe(true)
	expect(math.abs(nishi.x - 92) < 1e-9 and math.abs(nishi.z - 200) < 1e-9).toBe(true)
end)

test("中心が動けば、席も同じだけ動く", function()
	local narabi = wa(10, 14)
	for seki = 1, 14 do
		local a = KotaiNarabi.tenOf(narabi, { x = 0, z = 0 }, seki) :: KotaiNarabi.Point
		local b = KotaiNarabi.tenOf(narabi, { x = 7, z = -3 }, seki) :: KotaiNarabi.Point
		expect(math.abs(b.x - a.x - 7) < 1e-9 and math.abs(b.z - a.z + 3) < 1e-9).toBe(true)
	end
end)

test("席の番号が外・整数でない・席の数 0 なら、場所は無い", function()
	local narabi = wa(10, 14)
	local chushin = { x = 0, z = 0 }
	expect(KotaiNarabi.tenOf(narabi, chushin, 0)).toBe(nil)
	expect(KotaiNarabi.tenOf(narabi, chushin, 15)).toBe(nil)
	expect(KotaiNarabi.tenOf(narabi, chushin, 1.5)).toBe(nil)
	expect(KotaiNarabi.tenOf(wa(10, 0), chushin, 1)).toBe(nil)
	expect(KotaiNarabi.zureOf(narabi, chushin, chushin, 15)).toBe(nil)
	-- 席の数は 0 以上の整数にする
	expect(KotaiNarabi.kazuOf(wa(10, 14.9))).toBe(14)
	expect(KotaiNarabi.kazuOf(wa(10, -3))).toBe(0)
end)

test(
	"席のずれは、部隊の位置に足すと席の場所になる（個体の戻る位置の持ち方）",
	function()
		local narabi = wa(10, 14)
		local chushin = { x = -260, z = 235 }
		-- 部隊の位置は中心から離れている（囲む部隊は将のそばの別の点に止まる）
		local moto = { x = -260, z = 228 }
		for seki = 1, 14 do
			local ten = KotaiNarabi.tenOf(narabi, chushin, seki) :: KotaiNarabi.Point
			local zure = KotaiNarabi.zureOf(narabi, chushin, moto, seki) :: KotaiNarabi.Point
			expect(math.abs(moto.x + zure.x - ten.x) < 1e-9 and math.abs(moto.z + zure.z - ten.z) < 1e-9).toBe(true)
		end
	end
)

test("空いている席は番号の小さい順で、埋まった席は入らない", function()
	local narabi = wa(10, 6)
	local aki = KotaiNarabi.akiOf(narabi, { [1] = true, [4] = true })
	expect(#aki).toBe(4)
	expect(aki[1]).toBe(2)
	expect(aki[2]).toBe(3)
	expect(aki[3]).toBe(5)
	expect(aki[4]).toBe(6)
	expect(#KotaiNarabi.akiOf(narabi, {})).toBe(6)
	local zenbu: { [number]: boolean } = {}
	for seki = 1, 6 do
		zenbu[seki] = true
	end
	expect(#KotaiNarabi.akiOf(narabi, zenbu)).toBe(0)
end)

test("隣の席との間は弦の長さ。席が 1 つ以下なら無限", function()
	expect(math.abs(KotaiNarabi.aidaOf(wa(10, 4)) - 10 * math.sqrt(2)) < 1e-9).toBe(true)
	expect(KotaiNarabi.aidaOf(wa(10, 1))).toBe(math.huge)
	expect(KotaiNarabi.aidaOf(wa(10, 0))).toBe(math.huge)
end)
