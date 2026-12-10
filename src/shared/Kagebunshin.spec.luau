--!strict
local Config = require("./Config")
local HitShape = require("./HitShape")
local Kagebunshin = require("./Kagebunshin")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local DEF: Config.KagebunshinDef = {
	Kazu = 3,
	Yoko = 6,
	Tomei = 0.25,
	Nokoru = 12,
	Hankei = 2,
	Wa = 3,
	Iro = { 120, 200, 255 },
}

test("写しは右・左・右の順に Yoko ずつ並び、並べる右の向きへずれる（#411）", function()
	expect(Kagebunshin.yokoOf(DEF)).toEqual({ 6, -6, 12 })
	local x, z = Kagebunshin.ichiOf(DEF, 1, 10, 20, 1, 0)
	expect(x).toBe(16)
	expect(z).toBe(20)
	x, z = Kagebunshin.ichiOf(DEF, 2, 10, 20, 0, 1)
	expect(x).toBe(10)
	expect(z).toBe(14)
end)

test("写しは予備動作の終わりから Nokoru 秒の間だけ出る（#411）", function()
	local kara, made = Kagebunshin.aidaOf(DEF, 100, 1)
	expect(kara).toBe(101)
	expect(made).toBe(113)
end)

test("残っている写しを文字列で渡し、読み戻す（#411）", function()
	local nokori = Kagebunshin.zenbuOf(DEF)
	expect(Kagebunshin.mojiOf(nokori)).toBe("111")
	nokori[2] = false
	expect(Kagebunshin.mojiOf(nokori)).toBe("101")
	expect(Kagebunshin.nokoriOf(DEF, "101")).toEqual({ true, false, true })
	expect(Kagebunshin.nokoriOf(DEF, nil)).toEqual({ false, false, false })
	expect(Kagebunshin.kazuOf(Kagebunshin.nokoriOf(DEF, "101"))).toBe(2)
end)

test("攻撃が届いた写しだけが消え、本体に届けば全部消える（#411）", function()
	local shape = HitShape.fromDef({ Kind = "Sphere", Radius = 3 }, 5)
	local function at(x: number, z: number): HitShape.Origin
		return { position = vector.create(x, 0, z), look = vector.create(0, 0, -1) }
	end
	local zenbu = Kagebunshin.zenbuOf(DEF)
	-- 本体は原点、右は +X。写しは x = 6・-6・12
	local hontai, kieta = Kagebunshin.atariOf(DEF, shape, at(6, 0), 0, 0, 0, 1.5, 1, 0, zenbu)
	expect(hontai).toBe(false)
	expect(kieta).toEqual({ 1 })
	hontai, kieta = Kagebunshin.atariOf(DEF, shape, at(0, 0), 0, 0, 0, 1.5, 1, 0, zenbu)
	expect(hontai).toBe(true)
	expect(kieta).toEqual({})
	-- 届かない所
	hontai, kieta = Kagebunshin.atariOf(DEF, shape, at(30, 30), 0, 0, 0, 1.5, 1, 0, zenbu)
	expect(hontai).toBe(false)
	expect(kieta).toEqual({})
	-- 消えた写しには届かない。写しが無ければ本体に届いても何も起きない
	hontai, kieta = Kagebunshin.atariOf(DEF, shape, at(6, 0), 0, 0, 0, 1.5, 1, 0, { false, true, true })
	expect(kieta).toEqual({})
	hontai = Kagebunshin.atariOf(DEF, shape, at(0, 0), 0, 0, 0, 1.5, 1, 0, { false, false, false })
	expect(hontai).toBe(false)
end)
