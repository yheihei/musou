--!strict
local Kawa = require("./Kawa")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 東西に流れる川。真ん中の幅 40 に橋（四角を分けて空けてある）
local KAWA: { Kawa.Shikaku } = {
	{ x = -120, z = 0, sizeX = 200, sizeZ = 60 },
	{ x = 120, z = 0, sizeX = 200, sizeZ = 60 },
}
local HASHI: { Kawa.Michi } = {
	{ start = { x = 0, z = -120 }, keiyuten = { { x = 0, z = -40 }, { x = 0, z = 40 } } },
}
local MINAMI = { x = 0, z = 120 }

test("川の中と、橋の上・岸を見分ける", function()
	expect(Kawa.naka(KAWA, 50, 0)).toBe(true)
	expect(Kawa.naka(KAWA, 0, 0)).toBe(false)
	expect(Kawa.naka(KAWA, 50, 31)).toBe(false)
end)

test("まっすぐの道が川に掛かるか。橋を渡る道と岸に沿う道は掛からない", function()
	expect(Kawa.kakaru(KAWA, { x = 50, z = -60 }, { x = 50, z = 60 })).toBe(true)
	expect(Kawa.kakaru(KAWA, { x = 0, z = -60 }, { x = 0, z = 60 })).toBe(false)
	expect(Kawa.kakaru(KAWA, { x = -200, z = 30 }, { x = 200, z = 30 })).toBe(false)
end)

test("川の中の点は、いちばん近い岸か橋へ寄せる。外の点は動かさない", function()
	expect({ Kawa.soto(KAWA, 100, 20, 2) }).toEqual({ 100, 32 })
	expect({ Kawa.soto(KAWA, 25, 0, 2) }).toEqual({ 18, 0 })
	expect({ Kawa.soto(KAWA, 0, 0, 2) }).toEqual({ 0, 0 })
end)

test(
	"向こう岸へは、橋の手前と先をたどる。川に掛からなければ、まっすぐ向かう",
	function()
		expect(Kawa.michi(KAWA, HASHI, MINAMI, { x = 90, z = -50 })).toEqual({ { x = 0, z = -40 }, { x = 0, z = 40 } })
		expect(Kawa.michi(KAWA, HASHI, MINAMI, { x = 90, z = 50 })).toEqual({})
		expect(Kawa.michi(KAWA, {}, MINAMI, { x = 90, z = -50 })).toEqual({})
	end
)

test(
	"橋に近い区間からでも、次の点へ川に掛かるなら、手前の点へ戻ってから渡る",
	function()
		-- 岸のすぐそばの、橋の区間がいちばん近い点
		expect(Kawa.michi(KAWA, HASHI, MINAMI, { x = 60, z = -31 })).toEqual({ { x = 0, z = -40 }, { x = 0, z = 40 } })
	end
)

test("橋の所で分けた川を 1 枚につなぐ。並んで流れる別の川とはつながない", function()
	local betsu = { x = 0, z = 200, sizeX = 440, sizeZ = 40 }
	expect(Kawa.tsunagu({ KAWA[1], betsu, KAWA[2] })).toEqual({ betsu, { x = 0, z = 0, sizeX = 440, sizeZ = 60 } })
	expect(Kawa.tsunagu({})).toEqual({})
end)

test("つないだ川から見て、橋の上・同じ岸・向こう岸を見分ける", function()
	local kawa = Kawa.tsunagu(KAWA)
	expect(Kawa.doko(kawa, MINAMI, 0, 10)).toBe("Kawa")
	expect(Kawa.doko(kawa, MINAMI, 90, 40)).toBe("Kochira")
	expect(Kawa.doko(kawa, MINAMI, 90, -40)).toBe("Mukou")
end)

test("川を渡る道筋は岸の手前で切る。渡らない道筋はそのまま", function()
	local kawa = Kawa.tsunagu(KAWA)
	local michi = { { x = 0, z = -120 }, { x = 0, z = -40 }, { x = 0, z = 40 }, MINAMI }
	expect(Kawa.temae(kawa, michi, 5)).toEqual({ { x = 0, z = -120 }, { x = 0, z = -40 }, { x = 0, z = -35 } })
	expect(Kawa.temae(kawa, { michi[1], michi[2] }, 5)).toEqual({ michi[1], michi[2] })
end)
