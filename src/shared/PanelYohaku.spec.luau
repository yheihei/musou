--!strict
local PanelYohaku = require("./PanelYohaku")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("先頭と末尾の空きが同じなら、上下の余白は元のまま", function()
	local ue, shita = PanelYohaku.jogeOf(20, 6, 6)
	expect(ue).toBe(20)
	expect(shita).toBe(20)
end)

test("上下の余白の合計は変わらず、見た目の上下が 1px 以内でそろう", function()
	for _, case in { { 20, 16.8, 0 }, { 12, 12.8, 6.1 }, { 20, 0, 9 }, { 16, 3, 3.5 } } do
		local padding, ueAki, shitaAki = case[1], case[2], case[3]
		local ue, shita = PanelYohaku.jogeOf(padding, ueAki, shitaAki)
		expect(ue + shita).toBe(padding * 2)
		expect(math.abs((ue + ueAki) - (shita + shitaAki)) <= 1).toBe(true)
	end
end)

test("勝利のリザルト（見出し 64 を高さ 72 の行に、末尾はボタン）は上 12・下 28", function()
	local ue, shita = PanelYohaku.jogeOf(20, PanelYohaku.jiUeOf(72, 64), 0)
	expect(ue).toBe(12)
	expect(shita).toBe(28)
end)

test("空きの差が余白より大きいときは 0 で止め、合計を保つ", function()
	local ue, shita = PanelYohaku.jogeOf(4, 30, 0)
	expect(ue).toBe(0)
	expect(shita).toBe(8)
	local ue2, shita2 = PanelYohaku.jogeOf(4, 0, 30)
	expect(ue2).toBe(8)
	expect(shita2).toBe(0)
end)

test("文字の空きは、行の余りの半分と字の内側の空きの和", function()
	expect(PanelYohaku.jiUeOf(72, 64)).toBe(4 + 64 * PanelYohaku.JI_UE)
	expect(PanelYohaku.jiShitaOf(22, 14)).toBe(4 + 14 * PanelYohaku.JI_SHITA)
	-- 行が文字より低くても負にしない
	expect(PanelYohaku.jiUeOf(10, 20)).toBe(20 * PanelYohaku.JI_UE)
end)
