--!strict
local JoninHidame = require("./JoninHidame")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("名札ごとに、回数と減った体力の合計を足す", function()
	local kiroku = JoninHidame.new()
	JoninHidame.kaku(kiroku, "Hito:KariRei", 2.5, 1, 97.5, false)
	JoninHidame.kaku(kiroku, "Hito:KariRei", 2.5, 2, 95, false)
	JoninHidame.kaku(kiroku, "Hei:Tsuika1", 1, 3, 94, false)
	expect(kiroku.moto["Hito:KariRei"].kazu).toBe(2)
	expect(kiroku.moto["Hito:KariRei"].ryo).toBe(5)
	expect(kiroku.moto["Hei:Tsuika1"].kazu).toBe(1)
	expect(kiroku.moto["Hei:Tsuika1"].ryo).toBe(1)
	expect(kiroku.todome).toBe(nil)
end)

test("減っていない当たり（0 以下）は足さない", function()
	local kiroku = JoninHidame.new()
	JoninHidame.kaku(kiroku, "Player:Player1", 0, 1, 100, false)
	JoninHidame.kaku(kiroku, "Player:Player1", -3, 1, 100, false)
	expect(kiroku.moto["Player:Player1"]).toBe(nil)
	expect(#kiroku.saikin).toBe(0)
end)

test("体力を 0 にした当たりの名札・秒・量を、止めとして残す", function()
	local kiroku = JoninHidame.new()
	JoninHidame.kaku(kiroku, "Player:Player1", 90, 10, 10, false)
	JoninHidame.kaku(kiroku, "Jonin:Hayate", 10, 48.26, 0, true)
	local todome = kiroku.todome
	expect(todome ~= nil).toBe(true)
	if todome then
		expect(todome.moto).toBe("Jonin:Hayate")
		expect(todome.byo).toBe(48.26)
		expect(todome.ryo).toBe(10)
	end
	local matome = JoninHidame.matome(kiroku)
	local m = matome.todome
	expect(m ~= nil).toBe(true)
	if m then
		expect(m.moto).toBe("Jonin:Hayate")
		expect(m.kubun).toBe("Jonin")
		expect(m.byo).toBe(48.3)
	end
end)

test(
	"直近の当たりは [秒, 名札, 量, 残りの体力] で、決まった数を超えたら古い順に捨てる",
	function()
		local kiroku = JoninHidame.new()
		for i = 1, JoninHidame.SAIKIN + 3 do
			JoninHidame.kaku(kiroku, "Hei:Tsuika1", 1, i, 100 - i, false)
		end
		expect(#kiroku.saikin).toBe(JoninHidame.SAIKIN)
		expect(kiroku.saikin[1][1]).toBe(4)
		local saigo = kiroku.saikin[JoninHidame.SAIKIN]
		expect(saigo[1]).toBe(JoninHidame.SAIKIN + 3)
		expect(saigo[2]).toBe("Hei:Tsuika1")
		expect(saigo[3]).toBe(1)
		expect(saigo[4]).toBe(100 - (JoninHidame.SAIKIN + 3))
	end
)

test(
	"データの計算の同じ名札が続く間は、直近の当たりを 1 行にまとめる（回数は間隔ごとに数える）",
	function()
		local kiroku = JoninHidame.new()
		local moto = JoninHidame.keisanOf(nil, { "Hayate" })
		JoninHidame.kaku(kiroku, moto, 0.5, 1, 99.5, false)
		JoninHidame.kaku(kiroku, moto, 0.5, 2, 99, false)
		JoninHidame.kaku(kiroku, "Hei:Tsuika1", 1, 2.5, 98, false)
		JoninHidame.kaku(kiroku, moto, 0.5, 3, 97.5, false)
		expect(kiroku.moto[moto].kazu).toBe(3)
		expect(kiroku.moto[moto].ryo).toBe(1.5)
		expect(#kiroku.saikin).toBe(3)
		expect(kiroku.saikin[1][1]).toBe(2)
		expect(kiroku.saikin[1][3]).toBe(1)
		expect(kiroku.saikin[1][4]).toBe(99)
		expect(kiroku.saikin[3][3]).toBe(0.5)
	end
)

test("個体の当たりは、同じ名札が続いても 1 行ずつ残す", function()
	local kiroku = JoninHidame.new()
	JoninHidame.kaku(kiroku, "Hito:KariYui", 2, 1, 98, false)
	JoninHidame.kaku(kiroku, "Hito:KariYui", 2, 2, 96, false)
	expect(#kiroku.saikin).toBe(2)
end)

test("データの計算の名札は、削った部隊と上忍を名前の順に + でつなぐ", function()
	expect(JoninHidame.keisanOf(nil, { "Hayate" })).toBe("Keisan:Jonin:Hayate")
	expect(JoninHidame.keisanOf("Tsuika2", nil)).toBe("Keisan:Butai:Tsuika2")
	expect(JoninHidame.keisanOf("Tsuika2", { "Hayate", "Aun" })).toBe("Keisan:Butai:Tsuika2+Jonin:Aun+Jonin:Hayate")
	expect(JoninHidame.keisanOf(nil, {})).toBe("Keisan:-")
	expect(JoninHidame.keisanOf(nil, nil)).toBe("Keisan:-")
end)

test("区分は最初の : の前", function()
	expect(JoninHidame.kubunOf("Player:Player1")).toBe("Player")
	expect(JoninHidame.kubunOf("Keisan:Butai:Tsuika2+Jonin:Hayate")).toBe("Keisan")
	expect(JoninHidame.kubunOf(JoninHidame.FUMEI)).toBe("Sonota")
	expect(JoninHidame.kubunOf("Nanika")).toBe("Nanika")
end)

test(
	"まとめは区分ごとの合計を付け、量を小数 1 桁に丸める。記録は書き換えない",
	function()
		local kiroku = JoninHidame.new()
		JoninHidame.kaku(kiroku, "Hito:KariRei", 2.66, 1, 97.34, false)
		JoninHidame.kaku(kiroku, "Hito:KariYui", 2.66, 2, 94.68, false)
		JoninHidame.kaku(kiroku, "Hito:KariYui", 2.66, 3, 92.02, false)
		JoninHidame.kaku(kiroku, "Sonota:Doku", 1, 4, 91.02, false)
		local matome = JoninHidame.matome(kiroku)
		expect(matome.moto["Hito:KariRei"].kazu).toBe(1)
		expect(matome.moto["Hito:KariRei"].ryo).toBe(2.7)
		expect(matome.moto["Hito:KariYui"].ryo).toBe(5.3)
		expect(matome.kubun.Hito.kazu).toBe(3)
		expect(matome.kubun.Hito.ryo).toBe(8)
		expect(matome.kubun.Sonota.kazu).toBe(1)
		expect(matome.saikin[1][3]).toBe(2.7)
		expect(matome.saikin[1][4]).toBe(97.3)
		expect(matome.todome).toBe(nil)
		expect(kiroku.moto["Hito:KariRei"].ryo).toBe(2.66)
		expect(kiroku.saikin[1][3]).toBe(2.66)
	end
)

test("まとめの名札は ASCII だけにする（ほかの文字は ?）", function()
	expect(JoninHidame.ascii("Hei:Tsuika1")).toBe("Hei:Tsuika1")
	expect(JoninHidame.ascii("Hei:a b")).toBe("Hei:a?b")
	local kiroku = JoninHidame.new()
	JoninHidame.kaku(kiroku, "Hei:隊", 1, 1, 0, true)
	local matome = JoninHidame.matome(kiroku)
	expect(matome.moto["Hei:???"].kazu).toBe(1)
	expect(matome.saikin[1][2]).toBe("Hei:???")
	local todome = matome.todome
	expect(todome ~= nil).toBe(true)
	if todome then
		expect(todome.moto).toBe("Hei:???")
		expect(todome.kubun).toBe("Hei")
	end
end)
