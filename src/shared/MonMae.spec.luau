--!strict
local Config = require("./Config")
local MonMae = require("./MonMae")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local KYORI, KAN = Config.Hoshin.MonMaeKyori, Config.Hoshin.MonMaeKan

-- 南の陣 2 つ（味方）と、北の番所 2 つ（敵）の間に、z = 0 の門が 1 つずつ。kogeki は攻められている番所
local function kyotenOf(kogeki: string?): { [string]: MonMae.Kyoten }
	return {
		JinA = { gun = "Mikatagun", x = -100, z = 100, kogeki = false },
		JinB = { gun = "Mikatagun", x = 100, z = 100, kogeki = false },
		BanA = { gun = "Tekigun", x = -100, z = -100, kogeki = kogeki == "BanA" },
		BanB = { gun = "Tekigun", x = 100, z = -100, kogeki = kogeki == "BanB" },
	}
end
local TOJITA: { MonMae.Tojita } = {
	{ x = -100, z = 0, kyotenA = "JinA", kyotenB = "BanA", tojiTomeru = { "Mikatagun" } },
	-- 両端の書く順は逆でもよい
	{ x = 100, z = 0, kyotenA = "BanB", kyotenB = "JinB", tojiTomeru = { "Mikatagun" } },
}
local A, B, C =
	{ id = "A", sensen = { "JinA", "BanA" } },
	{ id = "B", sensen = { "JinB", "BanB" } },
	{ id = "C", sensen = { "JinB" } }
local TACHI = { A, B, C }
local REACH = { JinA = true, JinB = true }

test(
	"攻められている門が無い間は、自分の戦線の先を塞ぐ門の、自分の側で待つ",
	function()
		local a, semeru = MonMae.listOf(A, TACHI, "Mikatagun", kyotenOf(), TOJITA, nil)
		expect(semeru).toBe(nil)
		expect(MonMae.erabu(a, "BanA", REACH)).toEqual({
			temae = "JinA",
			saki = "BanA",
			position = { x = -100, z = KYORI },
		})
		local b = MonMae.listOf(B, TACHI, "Mikatagun", kyotenOf(), TOJITA, nil)
		expect((MonMae.erabu(b, "BanB", REACH) :: MonMae.Mae).position).toEqual({ x = 100, z = KYORI })
		-- 塞ぐ門の無い隊と、手前の陣へたどれない隊は、門の前へ出ない
		expect(MonMae.erabu(b, nil, REACH)).toBe(nil)
		expect(MonMae.erabu(b, "BanB", { JinA = true })).toBe(nil)
	end
)

test(
	"攻められている門へは、どの隊も集まり、その門の隊の後ろへ重ならずに並ぶ",
	function()
		local z = {}
		for _, tai in TACHI do
			local list, semeru = MonMae.listOf(tai, TACHI, "Mikatagun", kyotenOf("BanB"), TOJITA, nil)
			expect(semeru).toBe("BanB")
			local mae = MonMae.erabu(list, "BanA", REACH) :: MonMae.Mae
			expect(mae.saki).toBe("BanB")
			z[tai.id] = mae.position.z
		end
		expect(z).toEqual({ B = KYORI, A = KYORI + KAN, C = KYORI + KAN * 2 })
		-- 次に攻める先が同じ隊が 2 隊いれば、ID の順に前から並び、ほかの隊はその後ろ
		local D = { id = "D", sensen = { "BanB" } }
		local yon = {}
		for _, tai in { A, B, C, D } do
			local list = MonMae.listOf(tai, { A, B, C, D }, "Mikatagun", kyotenOf("BanB"), TOJITA, nil)
			yon[tai.id] = (MonMae.erabu(list, "BanB", REACH) :: MonMae.Mae).position.z
		end
		expect(yon).toEqual({ B = KYORI, D = KYORI + KAN, A = KYORI + KAN * 2, C = KYORI + KAN * 3 })
	end
)

test("集まる門は、攻めるのをやめても替えず、ほかの門が攻められたら替える", function()
	local _, yameta = MonMae.listOf(A, TACHI, "Mikatagun", kyotenOf(), TOJITA, "BanB")
	expect(yameta).toBe("BanB")
	local _, kaeta = MonMae.listOf(A, TACHI, "Mikatagun", kyotenOf("BanA"), TOJITA, "BanB")
	expect(kaeta).toBe("BanA")
	-- 2 つとも攻められている間は、前からの門のまま
	local ryoho = kyotenOf("BanA")
	ryoho.BanB.kogeki = true
	local _, mama = MonMae.listOf(A, TACHI, "Mikatagun", ryoho, TOJITA, "BanB")
	expect(mama).toBe("BanB")
end)

test("味方の軍を止めない門と、両側とも同じ軍の門の前では待たない", function()
	local tomenai = { { x = 0, z = 0, kyotenA = "JinA", kyotenB = "BanA", tojiTomeru = { "Tekigun" } } } :: { any }
	expect(#(MonMae.listOf(A, TACHI, "Mikatagun", kyotenOf(), tomenai, nil))).toBe(0)
	local toreta = kyotenOf()
	toreta.BanA.gun = "Mikatagun"
	expect(#(MonMae.listOf(A, TACHI, "Mikatagun", toreta, { TOJITA[1] }, nil))).toBe(0)
end)
