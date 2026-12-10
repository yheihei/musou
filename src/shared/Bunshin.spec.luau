--!strict
local Bunshin = require("./Bunshin")
local Config = require("./Config")
local Kata = require("./Kata")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config の中で分身の決まり（Bunshin）を持つ型の場所を集める
local function collect(value: any, path: string, found: { [string]: boolean })
	if type(value) ~= "table" then
		return
	end
	if type(value.Bunshin) == "table" and value.Hits ~= nil then
		found[path] = true
	end
	for key, child in value do
		collect(child, `{path}.{key}`, found)
	end
end

test("分身はコンガの突進と凪紗の乱舞に付き、判定・秒・予兆は変えない", function()
	local found = {}
	collect(Config, "Config", found)
	-- 凪紗の乱舞（#411）は判定の間に左右へ分身を並べる見た目だけ
	expect(found).toEqual({
		["Config.Kata.Kojin.KariKogaBan2.KongaTosshin"] = true,
		["Config.Kata.Kojin.KariNagisa.NagisaRanbu"] = true,
	})

	local def = (Kata.get("KongaTosshin", Config.Kata) :: Kata.Entry).def
	expect(def.Bunshin).toEqual({ Kazu = 2, Yoko = 3, Tomei = 0.6 })
	expect(def.YobiDosa).toBe(1.2)
	expect(def.Active).toBe(0.5)
	expect(def.Recovery).toBe(1.6)
	expect(def.Fumikomi).toBe(6)
	expect(def.Hits[1].Shape).toEqual({ Kind = "Box", Range = 26, Width = 9 })
	expect(def.Hits[1].Repeat).toBe(3)
	expect(def.Hits[1].Interval).toBe(0.15)
	expect(def.Hits[1].Mitame).toBe("Funshutsu")
end)

test("写しは体の右と左に 1 体ずつ、帯の幅の中に並ぶ", function()
	local def = (Kata.get("KongaTosshin", Config.Kata) :: Kata.Entry).def
	local bunshin = def.Bunshin :: Bunshin.Def
	expect(Bunshin.yokoOf(bunshin)).toEqual({ 3, -3 })
	expect(Bunshin.habaOf(bunshin)).toBe(6)
	-- 写しの中心は判定の帯（体の中心から左右に幅の半分）の中
	local haba = def.Hits[1].Shape.Width :: number
	for _, yoko in Bunshin.yokoOf(bunshin) do
		expect(math.abs(yoko) < haba / 2).toBe(true)
	end
	expect(bunshin.Tomei > 0 and bunshin.Tomei < 1).toBe(true)
end)

test("写しは右・左・右…の順に、隣との間隔ずつ外へ並ぶ", function()
	expect(Bunshin.yokoOf({ Kazu = 0, Yoko = 3, Tomei = 0.5 })).toEqual({})
	expect(Bunshin.yokoOf({ Kazu = 1, Yoko = 3, Tomei = 0.5 })).toEqual({ 3 })
	expect(Bunshin.yokoOf({ Kazu = 4, Yoko = 2, Tomei = 0.5 })).toEqual({ 2, -2, 4, -4 })
	expect(Bunshin.yokoOf({ Kazu = 5, Yoko = 2, Tomei = 0.5 })).toEqual({ 2, -2, 4, -4, 6 })
	expect(Bunshin.habaOf({ Kazu = 0, Yoko = 3, Tomei = 0.5 })).toBe(0)
	expect(Bunshin.habaOf({ Kazu = 1, Yoko = 3, Tomei = 0.5 })).toBe(3)
	expect(Bunshin.habaOf({ Kazu = 5, Yoko = 2, Tomei = 0.5 })).toBe(10)
end)

test(
	"分身が出るのは判定の出ている間（Active）だけで、攻撃の速さで一緒に縮む",
	function()
		local def = (Kata.get("KongaTosshin", Config.Kata) :: Kata.Entry).def
		local kara, made = Bunshin.aidaOf(Kata.timelineOf(def, 1))
		expect(kara).toBeNear(1.2)
		expect(made).toBeNear(1.7)
		-- 突進は人物の動きの秒に合わせて、攻撃の速さで割らない（Tosoku。#297）。割る型なら一緒に縮む（欄を外した写しで確かめる）
		expect(def.Tosoku).toBe(true)
		local onajiKara, onajiMade = Bunshin.aidaOf(Kata.timelineOf(def, 2))
		expect(onajiKara).toBeNear(1.2)
		expect(onajiMade).toBeNear(1.7)
		local waru = table.clone(def)
		waru.Tosoku = nil
		local hayaiKara, hayaiMade = Bunshin.aidaOf(Kata.timelineOf(waru, 2))
		expect(hayaiKara).toBeNear(0.6)
		expect(hayaiMade).toBeNear(0.85)

		-- 予兆の間は出ず、判定の始まりに出て、判定の終わりに消える（後隙には残らない）
		expect(Bunshin.deteiruOf(100 + kara, 100 + made, 100)).toBe(false)
		expect(Bunshin.deteiruOf(100 + kara, 100 + made, 100 + kara - 0.01)).toBe(false)
		expect(Bunshin.deteiruOf(100 + kara, 100 + made, 100 + kara)).toBe(true)
		expect(Bunshin.deteiruOf(100 + kara, 100 + made, 100 + made - 0.01)).toBe(true)
		expect(Bunshin.deteiruOf(100 + kara, 100 + made, 100 + made)).toBe(false)
		expect(Bunshin.deteiruOf(100 + kara, 100 + made, 100 + made + 1)).toBe(false)
	end
)

test("写しの部品は写しの透明度より濃くならず、見えない部品は見えないまま", function()
	local def: Bunshin.Def = { Kazu = 2, Yoko = 3, Tomei = 0.6 }
	expect(Bunshin.tomeiOf(def, 0)).toBe(0.6)
	expect(Bunshin.tomeiOf(def, 0.3)).toBe(0.6)
	expect(Bunshin.tomeiOf(def, 0.8)).toBe(0.8)
	expect(Bunshin.tomeiOf(def, 1)).toBe(1)
	expect(Bunshin.tomeiOf({ Kazu = 2, Yoko = 3, Tomei = 1.5 }, 0)).toBe(1)
end)

test("個体の Attribute の名前は重ならない", function()
	expect(Bunshin.KATA).toBe("BunshinKata")
	expect(Bunshin.KARA).toBe("BunshinKara")
	expect(Bunshin.MADE).toBe("BunshinMade")
end)
