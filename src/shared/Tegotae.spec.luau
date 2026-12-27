--!strict
local Config = require("./Config")
local Tegotae = require("./Tegotae")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local AIDA = Config.Tegotae.Aida

test("締めと奥義の最後の一段は重く、奥義の途中は軽い当たりにする", function()
	expect(Tegotae.omosaOf({ 0.1, 0.5 }, 0.5, 0.5, "Shime")).toBe("Shime")
	expect(Tegotae.omosaOf({ 0.1, 0.5 }, 0.5, 0.5, "Tame")).toBe("Tame")
	expect(Tegotae.omosaOf({ 0.1, 0.5 }, 0.1, 0.5, "Tame")).toBe("Karui")
	expect(Tegotae.omosaOf({ 0.1, 0.5 }, 0.5, 0.5, "Ougi")).toBe("Ougi")
	expect(Tegotae.omosaOf({ 0.1, 0.5 }, 0.1, 0.5, "Ougi")).toBe("Karui")
	-- 締めの直前に離れて出る当たりは締めに含め、連打の続きは含めない
	local mae = 0.5 - AIDA / 2
	expect(Tegotae.omosaOf({ mae, 0.5 }, mae, 0.5, "Shime")).toBe("Shime")
	expect(Tegotae.omosaOf({ mae - AIDA / 2, mae, 0.5 }, mae, 0.5, "Shime")).toBe(nil)
end)

test(
	"次の判定がすぐ来る途中の当たりは知らせず、間が空いていれば軽い当たりにする",
	function()
		expect(Tegotae.omosaOf({ 0.1, 0.1 + AIDA / 2 }, 0.1, nil, "Shime")).toBe(nil)
		expect(Tegotae.omosaOf({ 0.1, 0.1 + AIDA }, 0.1, nil, "Shime")).toBe("Karui")
		expect(Tegotae.omosaOf({ 0.1, 0.1 }, 0.1, nil, "Shime")).toBe("Karui")
		-- 攻撃が速くなって間が詰まっても、出る回数は変わらない
		expect(Tegotae.omosaOf({ 0.1, 0.1 + AIDA / 1.3 }, 0.1, nil, "Shime", 1.3)).toBe("Karui")
	end
)

test("Attribute の 1 行に書いた当たりを、同じ行動のものとして読み戻せる", function()
	local hajime = 1766650000.123456
	local aizu =
		Tegotae.yomu(Tegotae.kaku(7, { omosa = "Tame", kazu = 12, taoshita = 3, sho = true, hajime = hajime })) :: any
	expect(aizu.omosa).toBe("Tame")
	expect(aizu.kazu).toBe(12)
	expect(aizu.taoshita).toBe(3)
	expect(aizu.sho).toBe(true)
	expect(Tegotae.onajiKa(aizu.hajime, hajime)).toBe(true)
	local tomenai = Tegotae.yomu(
		Tegotae.kaku(8, { omosa = "Ougi", kazu = 1, taoshita = 0, sho = false, hajime = Tegotae.TOMENAI })
	) :: any
	expect(tomenai.hajime).toBe(Tegotae.TOMENAI)
end)

test("形の違う値は読まない", function()
	for _, value in { 1, "", "7:Shime:1:0:2:1.0", "7:Nani:1:0:1:1.0" } :: { any } do
		expect(Tegotae.yomu(value)).toBe(nil)
	end
end)

test("大勢に当てた締めは長く止め、軽い当たりは人数で変えない", function()
	local function tome(omosa: Tegotae.Omosa, kazu: number): number
		return Tegotae.tomeOf("Shuriken", { omosa = omosa, kazu = kazu, taoshita = 0, sho = false, hajime = 0 })
	end
	expect(tome("Shime", 30) > tome("Shime", 1)).toBe(true)
	expect(tome("Karui", 30)).toBe(tome("Karui", 1))
end)
