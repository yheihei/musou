--!strict
local Config = require("./Config")
local HonjinBunri = require("./HonjinBunri")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 伊賀1の仮版の風魔の本陣（中心 (3000, -540)、110 四方）と、本陣へ着く3本の道の本陣の側の最後の経由点
-- （峠のふもと (2970, -400)、崖下 (2830, -450)、川上 (3170, -450)）
local CENTER = { x = 3000, z = -540 }
local TOCHAKU = { { x = 2970, z = -400 }, { x = 2830, z = -450 }, { x = 3170, z = -450 } }

test(
	"入口の向きは、本陣へ着く道の向きを長さ 1 にして足した向き（伊賀1の風魔の本陣はほぼ南）",
	function()
		local muki = HonjinBunri.iriguchiMuki(CENTER, TOCHAKU, { x = 3000, z = 520 })
		expect(muki.x).toBeNear(-0.1088, 1e-3)
		expect(muki.z).toBeNear(0.9941, 1e-3)
		expect(math.sqrt(muki.x * muki.x + muki.z * muki.z)).toBeNear(1, 1e-9)
	end
)

test("道が無いか打ち消し合うときは相手の本陣への向き、それも無ければ南", function()
	local aite = { x = 3000, z = 520 }
	expect(HonjinBunri.iriguchiMuki(CENTER, {}, aite)).toEqual({ x = 0, z = 1 })
	local hantai = { { x = 3100, z = -540 }, { x = 2900, z = -540 } }
	expect(HonjinBunri.iriguchiMuki(CENTER, hantai, { x = 3200, z = -540 })).toEqual({ x = 1, z = 0 })
	expect(HonjinBunri.iriguchiMuki(CENTER, {}, nil)).toEqual({ x = 0, z = 1 })
	-- 中心と同じ点は向きに数えない
	expect(HonjinBunri.iriguchiMuki(CENTER, { CENTER, { x = 3000, z = -440 } }, nil)).toEqual({ x = 0, z = 1 })
end)

test("守備の部隊は入口側、首領は奥側に、中心から半分ずつ離す", function()
	local okiba = HonjinBunri.okibaOf({ x = 0, z = 1 }, 30)
	expect(okiba).toEqual({ shubi = { x = 0, z = 30 }, shuryo = { x = 0, z = -30 }, kyori = 60 })
end)

test("範囲の縁から Fuchi の内に収まるよう、両方とも同じだけ縮める", function()
	-- 110 四方で縁から 10 空けると、中心から南へ 45 まで
	expect(HonjinBunri.hanbunOf(110, 110, { x = 0, z = 1 }, 60, 10)).toBe(30)
	local hanbun, chijimeta = HonjinBunri.hanbunOf(110, 110, { x = 0, z = 1 }, 120, 10)
	expect(hanbun).toBe(45)
	expect(chijimeta).toBe(true)
	-- 斜めの向きは、先に縁に着く軸で縮める
	local muki = HonjinBunri.unit(1, 1) :: HonjinBunri.Point
	expect(HonjinBunri.maxHanbun(110, 110, muki, 10)).toBeNear(45 * math.sqrt(2), 1e-9)
	expect(HonjinBunri.maxHanbun(110, 60, { x = 0.6, z = 0.8 }, 10)).toBeNear(20 / 0.8, 1e-9)
	-- 縁から空ける距離が範囲の半分以上なら離さない
	expect(HonjinBunri.hanbunOf(20, 20, { x = 0, z = 1 }, 60, 10)).toBe(0)
	-- 伊賀1の向きと既定の値で、両方の位置が縁から Fuchi の内に入る
	local iriguchi = HonjinBunri.iriguchiMuki(CENTER, TOCHAKU, nil)
	local within = HonjinBunri.hanbunOf(110, 110, iriguchi, Config.HonjinBunri.Kyori, Config.HonjinBunri.Fuchi)
	local okiba = HonjinBunri.okibaOf(iriguchi, within)
	for _, point in { okiba.shubi, okiba.shuryo } do
		expect(math.abs(point.x) <= 55 - Config.HonjinBunri.Fuchi).toBe(true)
		expect(math.abs(point.z) <= 55 - Config.HonjinBunri.Fuchi).toBe(true)
	end
	expect(okiba.kyori).toBeNear(Config.HonjinBunri.Kyori, 1e-9)
end)

test("足場が無いときの候補は、Step ずつ縮めて最後に 0（中心）", function()
	expect(HonjinBunri.kohoList(30, 5)).toEqual({ 30, 25, 20, 15, 10, 5, 0 })
	expect(HonjinBunri.kohoList(12, 5)).toEqual({ 12, 7, 2, 0 })
	expect(HonjinBunri.kohoList(0, 5)).toEqual({ 0 })
	expect(HonjinBunri.kohoList(10, 0)).toEqual({ 10, 0 })
end)

test("既定は今の配置（A）で、比べる起点の距離は 60", function()
	expect(Config.HonjinBunri.Enabled).toBe(false)
	expect(Config.HonjinBunri.Kyori).toBe(60)
	-- 縁から空ける距離は、部隊の広がりの中に個体を出しても範囲に収まる距離
	expect(Config.HonjinBunri.Fuchi >= Config.GeninKotai.Spread).toBe(true)
	expect(Config.HonjinBunri.Step > 0).toBe(true)
end)
