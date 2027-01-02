--!strict
local Config = require("./Config")
local Hoshin = require("./Hoshin")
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

-- 待たずに攻める部隊の、戦線の並びを順に取り切る欄（torikiru。#709）。南から Ato・Mae・Oku の 3 つが、まっすぐ 1 本の道でつながる。
-- 隊は Mae の中にいて、戦線は Mae → Oku。将は、いれば Mae と Oku の間。向かう将か拠点を返す
local function ikisakiOf(torikiru: boolean?, mae: string, oku: string, shoAri: boolean): string?
	local function kyoten(id: string, gun: string, z: number): any
		return { id = id, gun = gun, x = 0, z = z, taikyuRate = 1, kogeki = false, koritsuNashi = true }
	end
	local function michi(a: string, b: string): any
		return { kyotenA = a, kyotenB = b, length = 100, blocked = {}, heitansen = {}, keiyuten = {} }
	end
	local tai: any = {
		id = "A",
		gun = "Mikatagun",
		position = { x = 0, z = 0 },
		hoshin = "Koryaku",
		tanto = "Mae",
		kyoten = "Mae",
		atKyoten = true,
		heisu = 100,
		sensen = { "Mae", "Oku" },
		matanai = true,
		torikiru = torikiru,
		shoMokuhyo = if shoAri then { { id = "Sho", position = { x = 0, z = -50 }, heisu = 0 } } else nil,
	}
	local handan = Hoshin.decide(
		tai,
		{ kyoten("Ato", "Tekigun", 100), kyoten("Mae", mae, 0), kyoten("Oku", oku, -100) },
		{ michi("Ato", "Mae"), michi("Mae", "Oku") },
		{}
	)
	return handan.sho or handan.kyoten
end

test(
	"並びを取り切る隊は、並びに敵の拠点が残る間は将より先に落とし、全部取ったら将へ向かう",
	function()
		expect(ikisakiOf(true, "Tekigun", "Tekigun", true)).toBe("Mae")
		expect(ikisakiOf(true, "Mikatagun", "Tekigun", true)).toBe("Oku")
		expect(ikisakiOf(true, "Mikatagun", "Mikatagun", true)).toBe("Sho")
		-- 欄の無い隊は、拠点が残っていても将へ向かう
		expect(ikisakiOf(nil, "Tekigun", "Tekigun", true)).toBe("Sho")
	end
)

test(
	"並びを取り切った隊は、後ろの敵の拠点へ引き返さず、並びの一番後ろの拠点にとどまる",
	function()
		expect(ikisakiOf(true, "Mikatagun", "Mikatagun", false)).toBe("Oku")
		-- 欄の無い隊は、並びの外の一番近い敵の拠点へ向かう
		expect(ikisakiOf(nil, "Mikatagun", "Mikatagun", false)).toBe("Ato")
	end
)

test(
	"並びの先へたどれない間は、近い拠点でなく、先への道をふさぐ拠点を落とす",
	function()
		-- 隊のいる Ima から、並びの先 Oku へは Naka を通る。逆の側の Ato のほうが近い
		local function kyoten(id: string, gun: string, x: number): any
			return { id = id, gun = gun, x = x, z = 0, taikyuRate = 1, kogeki = false, koritsuNashi = true }
		end
		local function michi(a: string, b: string, length: number): any
			return { kyotenA = a, kyotenB = b, length = length, blocked = {}, heitansen = {}, keiyuten = {} }
		end
		local function ikisaki(torikiru: boolean?, oku: string): string?
			local tai: any = {
				id = "A",
				gun = "Mikatagun",
				position = { x = 0, z = 0 },
				hoshin = "Koryaku",
				tanto = "Ima",
				kyoten = "Ima",
				atKyoten = true,
				heisu = 100,
				sensen = { "Oku" },
				matanai = true,
				torikiru = torikiru,
			}
			return Hoshin.decide(tai, {
				kyoten("Ato", "Tekigun", -50),
				kyoten("Ima", "Mikatagun", 0),
				kyoten("Naka", "Tekigun", 100),
				kyoten("Oku", oku, 200),
			}, { michi("Ato", "Ima", 50), michi("Ima", "Naka", 100), michi("Naka", "Oku", 100) }, {}).kyoten
		end
		expect(ikisaki(true, "Tekigun")).toBe("Naka")
		-- 並びを取り切った後に、道の途中だけを取り返された時も同じ
		expect(ikisaki(true, "Mikatagun")).toBe("Naka")
		expect(ikisaki(nil, "Tekigun")).toBe("Ato")
	end
)
