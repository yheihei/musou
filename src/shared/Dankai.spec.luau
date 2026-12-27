--!strict
local Config = require("./Config")
local Dankai = require("./Dankai")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local TAI = { "Ichi", "Ni", "San" }

-- 隊の今の様子（書いていない隊は、拠点の外で将が立っている）
local function imaOf(hyo: { [string]: Dankai.TaiIma }): (string) -> Dankai.TaiIma
	return function(id: string): Dankai.TaiIma
		return hyo[id] or { naka = false, taoreta = false }
	end
end

test("拠点の中にいる隊と、将が倒れた隊だけが着いたことになる", function()
	local ima = imaOf({ Ichi = { naka = true, taoreta = false }, San = { naka = false, taoreta = true } })
	expect(Dankai.tochakuHandan(TAI, {}, ima, false)).toEqual({ "Ichi", "San" })
	expect(Dankai.tochakuHandan(TAI, {}, imaOf({}), false)).toEqual({})
end)

test("1 度着いた隊は、離れても着いたままで、重ねて数えない", function()
	expect(Dankai.tochakuHandan(TAI, { Ichi = true }, imaOf({}), false)).toEqual({})
	local ima = imaOf({ Ichi = { naka = true, taoreta = false }, Ni = { naka = true, taoreta = false } })
	expect(Dankai.tochakuHandan(TAI, { Ichi = true }, ima, false)).toEqual({ "Ni" })
end)

test("保険の秒が過ぎたら、残りの隊が全部着いたことになる", function()
	expect(Dankai.tochakuHandan(TAI, { Ni = true }, imaOf({}), true)).toEqual({ "Ichi", "San" })
end)

test("到達の条件の待つ秒の間は、着いても数えない", function()
	local joken: Dankai.Joken = { shurui = "Totatsu", kyoten = "A", matsuByo = 9 }
	expect(Dankai.totatsuMachiKa(joken, 100, 100)).toBe(true)
	expect(Dankai.totatsuMachiKa(joken, 100, 108.9)).toBe(true)
	expect(Dankai.totatsuMachiKa(joken, 100, 109)).toBe(false)
	expect(Dankai.totatsuMachiKa(joken, 100, nil)).toBe(false)
	expect(Dankai.totatsuMachiKa({ shurui = "Totatsu", kyoten = "A" }, 100, 100)).toBe(false)
end)

test("到達の条件の欄 zure の分だけ、着く所が拠点の中心からずれる", function()
	local center = { x = 100, z = 440 }
	local ten = Dankai.totatsuTenOf({ shurui = "Totatsu", kyoten = "A", zure = { x = 75, z = -20 } }, center)
	expect(ten).toEqual({ x = 175, z = 420 })
	expect(Dankai.totatsuTenOf({ shurui = "Totatsu", kyoten = "A" }, center)).toEqual(center)
	expect(Dankai.totatsuNai(175 + Config.Dankai.TotatsuHankei, 420, ten.x, ten.z)).toBe(true)
	expect(Dankai.totatsuNai(center.x, center.z + Config.Dankai.TotatsuHankei, ten.x, ten.z)).toBe(false)
end)

test("残りの隊の数の文は、1 以上の数の時だけ作る", function()
	expect(Dankai.nokoriTaiFugoOf(0)).toBe(nil)
	expect(Dankai.nokoriTaiFugoOf(nil)).toBe(nil)
	expect(Dankai.nokoriTaiFugoOf(2) ~= nil).toBe(true)
end)

test("守る将を省いた耐える段は、秒が過ぎれば済み、失敗しない", function()
	local dan: Dankai.Dan = {
		id = "Machi",
		mokuhyo = "X",
		joken = { shurui = "Taeru", kyoten = "A", byo = 180 },
		nokoriByo = true,
	}
	Dankai.definitions.TameshiTaeru = { dan = { dan }, shori = "Dasshutsu" }
	local state = Dankai.new("TameshiTaeru") :: Dankai.State
	local function taoreteiru(): boolean
		return true
	end
	expect(Dankai.susumu(state, false, 100, taoreteiru).sunda).toEqual({})
	expect(Dankai.susumu(state, false, 279.9, taoreteiru).sunda).toEqual({})
	local kekka = Dankai.susumu(state, false, 280, taoreteiru)
	expect(kekka.sunda).toEqual({ "Machi" })
	expect(kekka.shippai).toEqual({})
	expect(Dankai.kekkaOf(state, "Machi")).toBe(nil)
	Dankai.definitions.TameshiTaeru = nil :: any
end)

test("目標の行に残りを出す秒は、制限時間のある段と、欄のある耐える段だけ", function()
	local taeru: Dankai.Joken = { shurui = "Taeru", kyoten = "A", byo = 180 }
	expect(Dankai.gyoByoOf({ id = "A", mokuhyo = "X", joken = taeru })).toBe(nil)
	expect(Dankai.gyoByoOf({ id = "A", mokuhyo = "X", joken = taeru, nokoriByo = true })).toBe(180)
	expect(Dankai.gyoByoOf({ id = "A", mokuhyo = "X", joken = taeru, nokoriByo = true, nokoriTasu = 120 })).toBe(300)
	local totatsu: Dankai.Joken = { shurui = "Totatsu", kyoten = "A" }
	expect(Dankai.gyoByoOf({ id = "A", mokuhyo = "X", joken = totatsu, seigenByo = 60 })).toBe(60)
	expect(Dankai.gyoByoOf(nil)).toBe(nil)
end)
