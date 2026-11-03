--!strict
local Config = require("./Config")
local KaradaKao = require("./KaradaKao")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("顔を上げるのは決めたキャラクターだけ", function()
	expect(KaradaKao.kakudoOf("Karma")).toBe(math.rad(Config.Appearance.BoneKaoAge.Kakudo.Karma))
	expect(KaradaKao.kakudoOf("Jin")).toBe(math.rad(Config.Appearance.BoneKaoAge.Kakudo.Jin))
	expect(KaradaKao.kakudoOf("Nobody")).toBe(0)
end)

test("立っている体は上げ、寝ている体は上げない", function()
	-- カルマと刃の待機の頭の骨の +Y の高さ成分は 0.82〜0.85（2026-11-03 の Studio）
	expect(KaradaKao.tachiOf(0.82)).toBe(1)
	expect(KaradaKao.tachiOf(0)).toBe(0)
	local c = Config.Appearance.BoneKaoAge
	local naka = KaradaKao.tachiOf((c.Neru + c.Tatsu) / 2)
	expect(naka > 0 and naka < 1).toBe(true)
end)

test("度合いは一気に変えず、Byo 秒で 0 から 1 まで寄せる", function()
	local byo = Config.Appearance.BoneKaoAge.Byo
	expect(KaradaKao.yoseOf(0, 1, byo / 2) > 0.49 and KaradaKao.yoseOf(0, 1, byo / 2) < 0.51).toBe(true)
	expect(KaradaKao.yoseOf(0, 1, byo * 2)).toBe(1)
	expect(KaradaKao.yoseOf(1, 0, byo * 2)).toBe(0)
	expect(KaradaKao.yoseOf(0.5, 0.5, byo)).toBe(0.5)
end)

test("打つ瞬間だけ顔を前へ向ける。向けるのはアウンとアトザだけ（#108）", function()
	local c = Config.Appearance.BoneKaoUchi
	expect(KaradaKao.uchiOf("Karma", 10, 10)).toBe(0)
	expect(KaradaKao.uchiOf("Aun", 10, nil)).toBe(0)
	expect(KaradaKao.uchiOf("Aun", 10, 10)).toBe(1)
	expect(KaradaKao.uchiOf("Atoza", 10 + c.Ato, 10)).toBe(1)
	expect(KaradaKao.uchiOf("Aun", 10 - c.Mae - 0.01, 10)).toBe(0)
	expect(KaradaKao.uchiOf("Aun", 10 + c.Ato + c.Modori + 0.01, 10)).toBe(0)
	local mae = KaradaKao.uchiOf("Aun", 10 - c.Mae / 2, 10)
	expect(mae > 0 and mae < 1).toBe(true)
end)

test(
	"判定の後は型の終わりまで前を向いたままで、終わったら戻す（本人 2026-11-04）",
	function()
		local c = Config.Appearance.BoneKaoUchi
		-- 判定から 2 秒後に終わる型
		expect(KaradaKao.uchiOf("Atoza", 11.9, 10, 12)).toBe(1)
		expect(KaradaKao.uchiOf("Atoza", 12, 10, 12)).toBe(1)
		local modori = KaradaKao.uchiOf("Atoza", 12 + c.Modori / 2, 10, 12)
		expect(modori > 0 and modori < 1).toBe(true)
		expect(KaradaKao.uchiOf("Atoza", 12 + c.Modori + 0.01, 10, 12)).toBe(0)
		-- 前の型の終わりの時刻が残っていても、次の型の判定より前（振りかぶり）は向けない
		expect(KaradaKao.uchiOf("Atoza", 20, 21, 12)).toBe(0)
		-- 前の型の終わりは次の型の判定より前なので、次の型の Ato で見る
		expect(KaradaKao.uchiOf("Atoza", 21, 21, 12)).toBe(1)
	end
)
