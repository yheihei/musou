--!strict
local ShikiRireki = require("./ShikiRireki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("ShikiRireki.add は種類ごとに回数と量を合計し、軍ごとに分ける", function()
	local r = ShikiRireki.new()
	ShikiRireki.add(r, { byo = 1, gun = "Mikatagun", sensen = "W", kind = "Wana:Kakatta", ryo = -3 })
	ShikiRireki.add(r, { byo = 2, gun = "Mikatagun", sensen = "E", kind = "Wana:Kakatta", ryo = -3 })
	ShikiRireki.add(r, { byo = 3, gun = "Mikatagun", sensen = "-", kind = "Dankai", ryo = 5 })
	ShikiRireki.add(r, { byo = 3, gun = "Tekigun", sensen = "-", kind = "Dankai", ryo = -1 })
	expect(r.goukei.Mikatagun["Wana:Kakatta"].kaisu).toBe(2)
	expect(r.goukei.Mikatagun["Wana:Kakatta"].ryo).toBe(-6)
	expect(ShikiRireki.sumOf(r, "Mikatagun")).toBe(-1)
	expect(ShikiRireki.sumOf(r, "Tekigun")).toBe(-1)
	expect(ShikiRireki.gyoOf(r, "Mikatagun")).toBe("Wana:Kakatta x2 -6.0, Dankai x1 +5.0")
end)

test("ShikiRireki.add は上限を超えたら古いものを捨てるが、合計には残す", function()
	local r = ShikiRireki.new(2)
	for i = 1, 3 do
		ShikiRireki.add(r, { byo = i, gun = "Mikatagun", sensen = "-", kind = "Kishu", ryo = -1 })
	end
	expect(#r.list).toBe(2)
	expect(r.list[1].byo).toBe(2)
	expect(r.goukei.Mikatagun.Kishu.kaisu).toBe(3)
end)
