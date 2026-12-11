--!strict
local Heitansen = require("./Heitansen")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 試験用の戦場
--
--   MikataHonjin ─ A ─ B ─ C ─ TekiHonjin
--                  │
--                  D
--
-- A・B・D は味方軍、C は敵軍の拠点
local function kyotenList(): { Heitansen.Kyoten }
	return {
		{ id = "MikataHonjin", gun = "Mikatagun", honjin = true },
		{ id = "A", gun = "Mikatagun", honjin = false },
		{ id = "B", gun = "Mikatagun", honjin = false },
		{ id = "C", gun = "Tekigun", honjin = false },
		{ id = "D", gun = "Mikatagun", honjin = false },
		{ id = "TekiHonjin", gun = "Tekigun", honjin = true },
	}
end

local function tsunagariList(): { Heitansen.Tsunagari }
	return {
		{ kyotenA = "MikataHonjin", kyotenB = "A" },
		{ kyotenA = "A", kyotenB = "B" },
		{ kyotenA = "B", kyotenB = "C" },
		{ kyotenA = "C", kyotenB = "TekiHonjin" },
		{ kyotenA = "A", kyotenB = "D" },
	}
end

local function find(list: { Heitansen.Kyoten }, id: string): Heitansen.Kyoten
	for _, kyoten in list do
		if kyoten.id == id then
			return kyoten
		end
	end
	error(`拠点 {id} が無い`)
end

test("本陣から一続きの同じ軍の拠点は兵站線につながる", function()
	local result = Heitansen.compute(kyotenList(), tsunagariList())
	expect(result.Mikatagun.connected).toEqual({ MikataHonjin = true, A = true, B = true, D = true })
	expect(result.Mikatagun.isolated).toEqual({})
	expect(result.Tekigun.connected).toEqual({ TekiHonjin = true, C = true })
	expect(result.Tekigun.isolated).toEqual({})
	expect(Heitansen.isConnected(result, "Mikatagun", "B")).toBe(true)
	expect(Heitansen.isConnected(result, "Mikatagun", "C")).toBe(false)
end)

test("中間の拠点を相手の軍に取られると、その先の拠点は孤立する", function()
	local list = kyotenList()
	find(list, "A").gun = "Tekigun"
	local result = Heitansen.compute(list, tsunagariList())
	expect(result.Mikatagun.connected).toEqual({ MikataHonjin = true })
	expect(result.Mikatagun.isolated).toEqual({ B = true, D = true })
	-- 敵軍も味方軍の拠点 B を越えては A にたどり着けない
	expect(result.Tekigun.isolated).toEqual({ A = true })
end)

test("取り返すと孤立が解ける", function()
	local list = kyotenList()
	find(list, "A").gun = "Tekigun"
	Heitansen.compute(list, tsunagariList())
	find(list, "A").gun = "Mikatagun"
	local result = Heitansen.compute(list, tsunagariList())
	expect(result.Mikatagun.isolated).toEqual({})
end)

test("通れないつながりの先は、その軍にとってだけ孤立する", function()
	local tsunagari = tsunagariList()
	tsunagari[1].blocked = { Mikatagun = true }
	local result = Heitansen.compute(kyotenList(), tsunagari)
	expect(result.Mikatagun.connected).toEqual({ MikataHonjin = true })
	expect(result.Mikatagun.isolated).toEqual({ A = true, B = true, D = true })

	-- 敵軍だけを塞いだつながりは、味方軍には影響しない
	local forTekigun = tsunagariList()
	forTekigun[1].blocked = { Tekigun = true }
	local other = Heitansen.compute(kyotenList(), forTekigun)
	expect(other.Mikatagun.isolated).toEqual({})
end)

test("本陣の無い軍の拠点はすべて孤立する", function()
	local list = kyotenList()
	find(list, "TekiHonjin").gun = "Mikatagun"
	find(list, "TekiHonjin").honjin = false
	local result = Heitansen.compute(list, tsunagariList())
	expect(result.Tekigun.connected).toEqual({})
	expect(result.Tekigun.isolated).toEqual({ C = true })
end)

test("表に無い拠点を指すつながりは無視する", function()
	local tsunagari = tsunagariList()
	table.insert(tsunagari, { kyotenA = "A", kyotenB = "NoSuchKyoten" })
	local result = Heitansen.compute(kyotenList(), tsunagari)
	expect(result.Mikatagun.connected).toEqual({ MikataHonjin = true, A = true, B = true, D = true })
end)

test("両端が同じ軍の兵站線につながったつながりは、その軍の兵站線に入る", function()
	local result = Heitansen.compute(kyotenList(), tsunagariList())
	expect(Heitansen.gunOf(result, { kyotenA = "MikataHonjin", kyotenB = "A" })).toBe("Mikatagun")
	expect(Heitansen.gunOf(result, { kyotenA = "A", kyotenB = "D" })).toBe("Mikatagun")
	expect(Heitansen.gunOf(result, { kyotenA = "C", kyotenB = "TekiHonjin" })).toBe("Tekigun")
	-- 両軍の境目のつながりは、どちらの兵站線にも入らない
	expect(Heitansen.gunOf(result, { kyotenA = "B", kyotenB = "C" })).toBe(nil)
end)

test("通れないつながりと、孤立した拠点へのつながりは兵站線に入らない", function()
	local list = tsunagariList()
	list[1].blocked = { Mikatagun = true }
	local result = Heitansen.compute(kyotenList(), list)
	expect(Heitansen.gunOf(result, list[1])).toBe(nil)
	expect(Heitansen.gunOf(result, list[2])).toBe(nil)
	expect(Heitansen.isConnected(result, "Mikatagun", "B")).toBe(false)
end)

-- 拠点 id が、tsunagari のつながりで求めた兵站線の末端か
local function isMattan(list: { Heitansen.Kyoten }, tsunagari: { Heitansen.Tsunagari }, id: string): boolean
	return Heitansen.isMattan(Heitansen.compute(list, tsunagari), tsunagari, find(list, id))
end

test(
	"本陣でない拠点のうち、兵站線に入っているつながりが1本だけの拠点は末端",
	function()
		local list = kyotenList()
		-- B と C の間は両軍の境目で、どちらの兵站線にも入らない。B は A とだけ、C は敵軍の本陣とだけ結ばれる
		expect(isMattan(list, tsunagariList(), "B")).toBe(true)
		expect(isMattan(list, tsunagariList(), "D")).toBe(true)
		expect(isMattan(list, tsunagariList(), "C")).toBe(true)
		-- A は本陣・B・D と結ばれ、その先へ兵站線が延びている
		expect(isMattan(list, tsunagariList(), "A")).toBe(false)
		-- 本陣は兵站線の起点なので、1本だけで結ばれていても末端でない
		expect(isMattan(list, tsunagariList(), "MikataHonjin")).toBe(false)
		expect(isMattan(list, tsunagariList(), "TekiHonjin")).toBe(false)
	end
)

test("孤立した拠点と、どちらの軍にも属さない拠点は末端でない", function()
	local list = kyotenList()
	find(list, "A").gun = "Tekigun"
	expect(isMattan(list, tsunagariList(), "B")).toBe(false)
	expect(isMattan(list, tsunagariList(), "D")).toBe(false)
	-- 相手の軍に取られた A も、取った軍の兵站線から孤立している
	expect(isMattan(list, tsunagariList(), "A")).toBe(false)

	local neutral = kyotenList()
	find(neutral, "D").gun = nil
	expect(isMattan(neutral, tsunagariList(), "D")).toBe(false)
end)
