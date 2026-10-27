--!strict
local Gun = require("./Gun")
local Haichi = require("./Haichi")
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

test(
	"孤立しない拠点はたどり着けなくても孤立せず、その先へは兵站線を延ばさない",
	function()
		local list = kyotenList()
		find(list, "A").neverIsolated = true
		local tsunagari = tsunagariList()
		tsunagari[1].blocked = { Mikatagun = true }
		local result = Heitansen.compute(list, tsunagari)
		expect(result.Mikatagun.connected).toEqual({ MikataHonjin = true, A = true })
		expect(result.Mikatagun.isolated).toEqual({ B = true, D = true })
	end
)

test("環を含むつながりでも止まり、片側を塞いでも反対側からつながる", function()
	local tsunagari = tsunagariList()
	table.insert(tsunagari, { kyotenA = "D", kyotenB = "B" })
	table.insert(tsunagari, { kyotenA = "D", kyotenB = "MikataHonjin" })
	local result = Heitansen.compute(kyotenList(), tsunagari)
	expect(result.Mikatagun.connected).toEqual({ MikataHonjin = true, A = true, B = true, D = true })

	tsunagari[1].blocked = { Mikatagun = true }
	tsunagari[2].blocked = { Mikatagun = true }
	local blocked = Heitansen.compute(kyotenList(), tsunagari)
	expect(blocked.Mikatagun.connected).toEqual({ MikataHonjin = true, A = true, B = true, D = true })
	expect(blocked.Mikatagun.isolated).toEqual({})
end)

test("本陣の無い軍の拠点はすべて孤立する", function()
	local list = kyotenList()
	find(list, "TekiHonjin").gun = "Mikatagun"
	find(list, "TekiHonjin").honjin = false
	local result = Heitansen.compute(list, tsunagariList())
	expect(result.Tekigun.connected).toEqual({})
	expect(result.Tekigun.isolated).toEqual({ C = true })
end)

test("どちらにも属さない拠点は結果に入らず、その先へは進まない", function()
	local list = kyotenList()
	find(list, "B").gun = nil
	local result = Heitansen.compute(list, tsunagariList())
	for _, gun in Gun.list do
		expect(result[gun].connected.B).toBe(nil)
		expect(result[gun].isolated.B).toBe(nil)
	end
	expect(result.Mikatagun.isolated).toEqual({})
	expect(result.Tekigun.connected).toEqual({ TekiHonjin = true, C = true })
end)

test("表に無い拠点を指すつながりは無視する", function()
	local tsunagari = tsunagariList()
	table.insert(tsunagari, { kyotenA = "A", kyotenB = "NoSuchKyoten" })
	local result = Heitansen.compute(kyotenList(), tsunagari)
	expect(result.Mikatagun.connected).toEqual({ MikataHonjin = true, A = true, B = true, D = true })
end)

test("相手の軍は Gun.opponentOf で引ける", function()
	expect(Gun.opponentOf("Mikatagun")).toBe("Tekigun")
	expect(Gun.opponentOf("Tekigun")).toBe("Mikatagun")
	expect(Gun.isGun("Mikatagun")).toBe(true)
	expect(Gun.isGun("mikatagun")).toBe(false)
	expect(Gun.isGun(nil)).toBe(false)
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

test(
	"通れないつながりは数えないので、その先が孤立すると手前の拠点が末端になる",
	function()
		local tsunagari = tsunagariList()
		-- A-B と A-D を味方軍にとって通れなくする
		tsunagari[2].blocked = { Mikatagun = true }
		tsunagari[5].blocked = { Mikatagun = true }
		expect(isMattan(kyotenList(), tsunagari, "A")).toBe(true)
		expect(isMattan(kyotenList(), tsunagari, "B")).toBe(false)
		-- 敵軍だけが通れないつながりは、味方軍の末端を変えない
		local forTekigun = tsunagariList()
		forTekigun[2].blocked = { Tekigun = true }
		expect(isMattan(kyotenList(), forTekigun, "A")).toBe(false)
		expect(isMattan(kyotenList(), forTekigun, "B")).toBe(true)
	end
)

test("環の上の拠点は、2本で結ばれているので末端でない", function()
	local tsunagari = tsunagariList()
	table.insert(tsunagari, { kyotenA = "D", kyotenB = "B" })
	expect(isMattan(kyotenList(), tsunagari, "B")).toBe(false)
	expect(isMattan(kyotenList(), tsunagari, "D")).toBe(false)
end)

test(
	"試験用ステージの開始時は、敵軍の東と味方軍の西が末端で、中央を制圧すると東は孤立して末端でなくなる",
	function()
		local haichi = Haichi.get("Test") :: Haichi.Haichi
		local list: { Heitansen.Kyoten } = {}
		for _, kyoten in haichi.kyoten do
			table.insert(list, { id = kyoten.id, gun = kyoten.gun, honjin = kyoten.honjin })
		end
		expect(isMattan(list, haichi.tsunagari, "Higashi")).toBe(true)
		expect(isMattan(list, haichi.tsunagari, "Nishi")).toBe(true)
		expect(isMattan(list, haichi.tsunagari, "Chuo")).toBe(false)
		find(list, "Chuo").gun = "Mikatagun"
		expect(isMattan(list, haichi.tsunagari, "Higashi")).toBe(false)
	end
)

-- 兵糧庫（孤立しない拠点）の3つの形で、線（gunOf）・末端（isMattan）・自拠点の保護（孤立しない）・先への補給
-- （その先の拠点が兵站線につながるか）を確かめる（#134 の PM判断 2026-10-28 朝の3）。
-- 拠点 ids を兵糧庫にし、blockHonjinA なら本陣と A の間を味方軍にとって通れなくする
local function hyoroko(
	ids: { string },
	blockHonjinA: boolean
): ({ Heitansen.Kyoten }, { Heitansen.Tsunagari }, Heitansen.Result)
	local list = kyotenList()
	for _, id in ids do
		find(list, id).neverIsolated = true
	end
	local tsunagari = tsunagariList()
	if blockHonjinA then
		tsunagari[1].blocked = { Mikatagun = true }
	end
	return list, tsunagari, Heitansen.compute(list, tsunagari)
end

test(
	"本陣へつながった兵糧庫は、ふつうの拠点と同じく兵站線を先へ延ばし、線と末端もふつうの拠点と同じ",
	function()
		local list, tsunagari, result = hyoroko({ "A" }, false)
		expect(result.Mikatagun.connected).toEqual({ MikataHonjin = true, A = true, B = true, D = true })
		expect(result.Mikatagun.honjinConnected).toEqual({ MikataHonjin = true, A = true, B = true, D = true })
		expect(result.Mikatagun.isolated).toEqual({})
		-- 線: 本陣-A・A-B・A-D は味方軍の兵站線
		expect(Heitansen.gunOf(result, tsunagari[1])).toBe("Mikatagun")
		expect(Heitansen.gunOf(result, tsunagari[2])).toBe("Mikatagun")
		expect(Heitansen.gunOf(result, tsunagari[5])).toBe("Mikatagun")
		-- 末端: A は3本で結ばれ末端でなく、その先の B・D が末端
		expect(Heitansen.isMattan(result, tsunagari, find(list, "A"))).toBe(false)
		expect(Heitansen.isMattan(result, tsunagari, find(list, "B"))).toBe(true)
		expect(Heitansen.isMattan(result, tsunagari, find(list, "D"))).toBe(true)

		-- 端の B も兵糧庫にしても、本陣へつながっていれば線は味方軍の兵站線で、B は末端のまま
		local list2, tsunagari2, result2 = hyoroko({ "A", "B" }, false)
		expect(Heitansen.gunOf(result2, tsunagari2[2])).toBe("Mikatagun")
		expect(Heitansen.isMattan(result2, tsunagari2, find(list2, "B"))).toBe(true)
	end
)

test(
	"本陣から切れた兵糧庫が2つ隣り合っても、その間は兵站線に入らず、どちらも末端でなく、孤立もせず、先へは延ばさない",
	function()
		local list, tsunagari, result = hyoroko({ "A", "B" }, true)
		-- 自拠点の保護: A・B は孤立しない（つながった拠点に入る）
		expect(result.Mikatagun.connected).toEqual({ MikataHonjin = true, A = true, B = true })
		expect(Heitansen.isConnected(result, "Mikatagun", "A")).toBe(true)
		expect(Heitansen.isConnected(result, "Mikatagun", "B")).toBe(true)
		-- 本陣からたどり着いたのは本陣だけ
		expect(result.Mikatagun.honjinConnected).toEqual({ MikataHonjin = true })
		-- 先への補給: A の先の D は孤立する（兵糧庫は兵站線を先へ延ばさない）
		expect(result.Mikatagun.isolated).toEqual({ D = true })
		-- 線: A-B は味方軍の兵站線に入らない（前は両端がつながった拠点なので味方軍の色で引いていた）
		expect(Heitansen.gunOf(result, tsunagari[2])).toBe(nil)
		expect(Heitansen.gunOf(result, tsunagari[1])).toBe(nil)
		expect(Heitansen.gunOf(result, tsunagari[5])).toBe(nil)
		-- 末端: A・B とも兵站線に入っているつながりが無いので末端でない（前はどちらも末端だった）
		expect(Heitansen.isMattan(result, tsunagari, find(list, "A"))).toBe(false)
		expect(Heitansen.isMattan(result, tsunagari, find(list, "B"))).toBe(false)
		expect(Heitansen.isMattan(result, tsunagari, find(list, "D"))).toBe(false)

		-- 3つ並んでも同じ（真ん中も端も、兵站線と末端に入らない）
		local list3, tsunagari3, result3 = hyoroko({ "A", "B", "D" }, true)
		expect(result3.Mikatagun.isolated).toEqual({})
		-- 味方軍の拠点どうしのつながり（本陣-A・A-B・A-D）。B-C は両軍の境目、C-敵軍の本陣は敵軍の兵站線
		for _, index in { 1, 2, 5 } do
			expect(Heitansen.gunOf(result3, tsunagari3[index])).toBe(nil)
		end
		for _, id in { "A", "B", "D" } do
			expect(Heitansen.isMattan(result3, tsunagari3, find(list3, id))).toBe(false)
		end
	end
)

test(
	"本陣から切れた兵糧庫が1つだけなら、孤立せず、線も末端も無く、先の拠点は孤立する",
	function()
		local list, tsunagari, result = hyoroko({ "A" }, true)
		expect(result.Mikatagun.connected).toEqual({ MikataHonjin = true, A = true })
		expect(result.Mikatagun.honjinConnected).toEqual({ MikataHonjin = true })
		expect(result.Mikatagun.isolated).toEqual({ B = true, D = true })
		-- 味方軍の拠点どうしのつながり（本陣-A・A-B・A-D）は、どれも兵站線に入らない
		for _, index in { 1, 2, 5 } do
			expect(Heitansen.gunOf(result, tsunagari[index])).toBe(nil)
		end
		expect(Heitansen.isMattan(result, tsunagari, find(list, "A"))).toBe(false)
		expect(Heitansen.isMattan(result, tsunagari, find(list, "B"))).toBe(false)
	end
)

test(
	"試験用ステージで、敵軍の本陣から切れた中央と東を兵糧庫にすると、中央-東の線は兵站線に入らず、どちらも末端でない",
	function()
		local haichi = Haichi.get("Test") :: Haichi.Haichi
		local list: { Heitansen.Kyoten } = {}
		for _, kyoten in haichi.kyoten do
			table.insert(list, { id = kyoten.id, gun = kyoten.gun, honjin = kyoten.honjin })
		end
		local tsunagari: { Heitansen.Tsunagari } = {}
		local chuoHigashi: Heitansen.Tsunagari? = nil
		for _, item in haichi.tsunagari do
			local copy: Heitansen.Tsunagari = { kyotenA = item.kyotenA, kyotenB = item.kyotenB }
			local key = Haichi.pairKey(item.kyotenA, item.kyotenB)
			if key == "Chuo-TekiHonjin" then
				copy.blocked = { Tekigun = true }
			elseif key == "Chuo-Higashi" then
				chuoHigashi = copy
			end
			table.insert(tsunagari, copy)
		end
		local line = chuoHigashi :: Heitansen.Tsunagari

		-- 兵糧庫が無ければ、中央と東は孤立する
		local plain = Heitansen.compute(list, tsunagari)
		expect(plain.Tekigun.isolated).toEqual({ Chuo = true, Higashi = true })

		-- 中央だけ兵糧庫: 中央は孤立せず、東は孤立する。中央-東は兵站線に入らず、中央は末端でない
		find(list, "Chuo").neverIsolated = true
		local single = Heitansen.compute(list, tsunagari)
		expect(single.Tekigun.isolated).toEqual({ Higashi = true })
		expect(Heitansen.gunOf(single, line)).toBe(nil)
		expect(Heitansen.isMattan(single, tsunagari, find(list, "Chuo"))).toBe(false)

		-- 中央と東を兵糧庫: どちらも孤立しないが、中央-東は兵站線に入らず、どちらも末端でない
		find(list, "Higashi").neverIsolated = true
		local both = Heitansen.compute(list, tsunagari)
		expect(both.Tekigun.isolated).toEqual({})
		expect(both.Tekigun.connected).toEqual({ TekiHonjin = true, Chuo = true, Higashi = true })
		expect(Heitansen.gunOf(both, line)).toBe(nil)
		expect(Heitansen.isMattan(both, tsunagari, find(list, "Chuo"))).toBe(false)
		expect(Heitansen.isMattan(both, tsunagari, find(list, "Higashi"))).toBe(false)

		-- 中央-敵軍の本陣を戻すと、中央-東は敵軍の兵站線に入り、東が末端になる
		for _, item in tsunagari do
			item.blocked = nil
		end
		local back = Heitansen.compute(list, tsunagari)
		expect(Heitansen.gunOf(back, line)).toBe("Tekigun")
		expect(Heitansen.isMattan(back, tsunagari, find(list, "Higashi"))).toBe(true)
		expect(Heitansen.isMattan(back, tsunagari, find(list, "Chuo"))).toBe(false)
	end
)
