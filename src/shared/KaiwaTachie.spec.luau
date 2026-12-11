--!strict
local Config = require("./Config")
local KaiwaTachie = require("./KaiwaTachie")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 値は Config に依らない仮の値で決める
local P: Config.KaiwaTachieSection = table.clone(Config.KaiwaTachie)
P.Aida = 6
P.KaoWariai = 0.4
P.KaoSemaiWariai = 0.3
P.HamidashiWariai = 0.05
P.KasaneWariai = 0.25
P.HabaWariai = 0.7
P.TateYohakuBai = 0.5
P.YokoYohakuBai = 0.5
local O: Config.KaiwaObiSection = table.clone(Config.KaiwaObi)
O.MojiWariai = 0.03
O.MojiMin = 20
O.MojiMax = 30
O.KaoBai = 2
O.GyoMax = 2
O.HabaMin = 400
O.HabaMax = 900
O.NakaAida = 10

local function input(width: number, height: number, yokeru: { any }?, lift: number?, tanmatsu: string?)
	return {
		width = width,
		height = height,
		tairyoku = { x = 20, y = height - 100, width = 400, height = 80 },
		yokeru = yokeru or {},
		lift = lift,
		tanmatsu = tanmatsu,
	}
end

test("立ち絵は左へはみ出して体力の枠の上に立ち、帯はその右下に重なる", function()
	local o = KaiwaTachie.okibaOf(input(1600, 1000), "Tachie", P, O)
	assert(o, "okiba")
	expect(o.tachie).toBe(400)
	expect(o.tachieX).toBe(-50)
	expect(o.tachieShita).toBe(900)
	expect(o.x).toBe(-50 + 400 - 100)
	expect(o.width).toBe(700)
	expect(o.shita).toBe(894)
	expect(o.moji).toBe(30)
end)

test(
	"立ち絵の無い話者は帯を体力の枠の左端へ寄せ、四角い顔の話者は帯の中に顔を置く",
	function()
		local nashi = KaiwaTachie.okibaOf(input(1600, 1000), "Nashi", P, O)
		local kao = KaiwaTachie.okibaOf(input(1600, 1000), "Kao", P, O)
		assert(nashi and kao, "okiba")
		expect(nashi.x).toBe(20)
		expect(nashi.tachie).toBe(0)
		expect(nashi.kao).toBe(0)
		expect(kao.kao).toBe(60)
		expect(KaiwaTachie.narabiOf(kao, 50).honbunX).toBe(15 + 60 + 10 + 50 + 10)
	end
)

test(
	"狭い画面は帯の幅を下限まで広げ、入らなければ立ち絵を縮め、それでも入らなければ nil",
	function()
		local sumaho = KaiwaTachie.okibaOf(input(844, 390), "Tachie", P, O)
		assert(sumaho, "okiba")
		expect(sumaho.width).toBe(400)
		expect(sumaho.tachie).toBe(156)
		local semai = KaiwaTachie.okibaOf(input(500, 390), "Tachie", P, O)
		assert(semai, "okiba")
		expect(semai.tachie).toBe(117)
		expect(KaiwaTachie.okibaOf(input(400, 390), "Tachie", P, O)).toBe(nil)
	end
)

test("帯の高さに掛かる右下の部品をよけ、保護の表示の高さだけ上げる", function()
	local o =
		KaiwaTachie.okibaOf(input(1600, 1000, { { x = 800, y = 850, width = 200, height = 100 } }, 30), "Tachie", P, O)
	assert(o, "okiba")
	expect(o.width).toBe(800 - 6 - 250)
	expect(o.shita).toBe(864)
	expect(o.tachieShita).toBe(870)
end)

test("Tsukau で使わない端末の種類は置かない（スマホは足元の帯へ落ちる。#518）", function()
	local q = table.clone(P)
	q.Tsukau = { Pc = true, Tablet = true, Sumaho = false }
	expect(KaiwaTachie.okibaOf(input(1600, 1000, nil, nil, "Sumaho"), "Tachie", q, O)).toBe(nil)
	expect(KaiwaTachie.okibaOf(input(1600, 1000, nil, nil, "Tablet"), "Tachie", q, O) ~= nil).toBe(true)
end)
