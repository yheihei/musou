--!strict
local Config = require("./Config")
local Taigun = require("./Taigun")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local BANGO = { A = 1, B = 2, C = 3 }

local function retsu(id: string, dan: string, owari: string?): Taigun.Retsu
	return { id = id, dan = dan, owari = owari, x = 0, z = 0, haba = 60, ninzu = 8, shurui = "Jin" }
end

local function eranda(list: { Taigun.Retsu }, ima: number, jogen: number): { string }
	local ids = {}
	for _, item in
		Taigun.erabu(list, BANGO, ima, jogen, function(): boolean
			return true
		end)
	do
		table.insert(ids, item.id)
	end
	return ids
end

local function dashita(list: { Taigun.Retsu }, me: Taigun.Me, shotMita: ((string) -> boolean)?): { string }
	local ids = {}
	for _, item in
		Taigun.dasuOf(
			list,
			"Shiin",
			{ bango = BANGO, ima = 3, scene = "Kachi", shotMita = shotMita, me = me },
			function(): boolean
				return false
			end
		)
	do
		table.insert(ids, item.id)
	end
	return ids
end

test("出る段から消える段の手前まで出す。段の並びに無い段の列は出さない", function()
	local list = { retsu("a", "A", "C"), retsu("b", "B"), retsu("mada", "Mada") }
	expect(eranda(list, 0, 1000)).toEqual({})
	expect(eranda(list, 1, 1000)).toEqual({ "a" })
	expect(eranda(list, 2, 1000)).toEqual({ "b", "a" })
	expect(eranda(list, 3, 1000)).toEqual({ "b" })
end)

test("部品の合計が上限を超えるときは、後の段の列を残す", function()
	local list = { retsu("a", "A"), retsu("b", "B") }
	expect(eranda(list, 2, Taigun.buhinOf(list[1]) * 2 - 1)).toEqual({ "b" })
end)

test("列の部品の数は、数えた数と同じ", function()
	local item = retsu("a", "A")
	expect(#Taigun.katachiOf(item)).toBe(Taigun.buhinOf(item))
end)

test("列の正面の側へ離れた所からだけ見える。正面の向きは muki で回る", function()
	local c = Config.Taigun
	local item = retsu("a", "A")
	expect(Taigun.mieruKa(item, 0, c.Chikai, true)).toBe(true)
	expect(Taigun.mieruKa(item, 0, c.Chikai, false)).toBe(false)
	expect(Taigun.mieruKa(item, 0, -200, true)).toBe(false)
	expect(Taigun.mieruKa(item, 0, c.Tooi + 1, true)).toBe(false)
	item.muki = 90
	expect(Taigun.mieruKa(item, 200, 0, false)).toBe(true)
	expect(Taigun.mieruKa(item, 0, 200, true)).toBe(false)
end)

test("tooi を書いた列は、その遠さまで見える", function()
	local item = retsu("a", "A")
	item.tooi = 1400
	expect(Taigun.mieruKa(item, 0, 1400, true)).toBe(true)
	expect(Taigun.mieruKa(item, 0, 1401, true)).toBe(false)
end)

test(
	"シーンの間は、そのシーンの列だけを段によらず出す。シーンの列が無ければ何も出さない",
	function()
		local dake = retsu("dake", "A")
		dake.dan, dake.scene = nil, "Kachi"
		local mo = retsu("mo", "C")
		mo.scene = "Kachi"
		local list = { retsu("a", "A"), dake, mo }
		expect(Taigun.bamenOf(list, "EventScene", "Kachi")).toBe("Shiin")
		expect(Taigun.bamenOf(list, "EventScene", "Hoka")).toBe(nil)
		expect(Taigun.bamenOf(list, "Ketchaku", nil)).toBe("Sento")
		expect(eranda(list, 3, 1000)).toEqual({ "mo", "a" })
		-- 列の正面 300 から、列の方（北）を見る
		local me = { x = 0, z = 300, kamera = { mukiX = 0, mukiZ = -1, yokoTan = 1 } }
		expect(dashita(list, me)).toEqual({ "dake", "mo" })
		me.z = -300
		expect(dashita(list, me)).toEqual({})
	end
)

test("shot を書いた列は、カメラがそのショットへ動き始めてから出す", function()
	local itsumo, ato = retsu("itsumo", "A"), retsu("ato", "A")
	itsumo.scene, ato.scene, ato.shot = "Kachi", "Kachi", "Kita"
	local me = { x = 0, z = 300 }
	local mita: { [string]: boolean } = { Minami = true }
	local function shotMita(shot: string): boolean
		return mita[shot] == true
	end
	expect(dashita({ itsumo, ato }, me)).toEqual({ "itsumo" })
	expect(dashita({ itsumo, ato }, me, shotMita)).toEqual({ "itsumo" })
	mita.Kita = true
	expect(dashita({ itsumo, ato }, me, shotMita)).toEqual({ "itsumo", "ato" })
end)

test("シーンの間に上限を超えるときは、カメラの画に入る列を先に取る", function()
	-- 上限に収まる数だけ画の外の列（左右の両側）を並べ、その後ろに画に入る 2 列を書く
	local list: { Taigun.Retsu }, soto: { string } = {}, {}
	local function tasu(id: string, x: number)
		local item = retsu(id, "A")
		item.scene, item.x, item.tooi = "Kachi", x, 2000
		table.insert(list, item)
	end
	local hairu = math.floor(Config.Taigun.GokeiJogen / Taigun.buhinOf(retsu("a", "A")))
	for index = 1, hairu do
		tasu(`soto{index}`, if index % 2 == 0 then 600 else -600)
		table.insert(soto, `soto{index}`)
	end
	tasu("naka", 0)
	tasu("hashi", 290)
	-- 横の画角 90 度で 300 先を見ると、画に入るのは x -300〜300。290 の列は端だけが入る
	local me = { x = 0, z = 300, kamera = { mukiX = 0, mukiZ = -1, yokoTan = 1 } }
	expect(dashita(list, me)).toEqual({ "naka", "hashi", table.unpack(soto, 1, hairu - 2) })
end)

test("表に書き間違いが無い", function()
	expect(Taigun.check()).toEqual({})
end)
