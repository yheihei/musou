--!strict
local Config = require("./Config")
local Tomeru = require("./Tomeru")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、割合を固定する
local PARAMS: Tomeru.Params = { TomeruOi = 0.75 }
local MOCHIBA = { x = 130, z = -11000 }

test(
	"番の始め（#447 の PM判断 2026-12-09 13:09）: 留め始めの 1 回で持ち場から hankei より遠ければ移す。近ければ移さず、2 回目からは遠くても移さない",
	function()
		-- 64〜77 離れて付いて来ていた将は、歩かせずに移す
		expect((Tomeru.kimeru(true, false, 77, 8, PARAMS))).toBe("Utsusu")
		expect((Tomeru.kimeru(true, false, 8.5, 8, PARAMS))).toBe("Utsusu")
		-- 縁の内なら移さずに迎え撃つ
		expect((Tomeru.kimeru(true, false, 8, 8, PARAMS))).toBe("Tatakau")
		expect((Tomeru.kimeru(true, false, 2, 8, PARAMS))).toBe("Tatakau")
		-- 番の中（移すかを決めた後）に外へ出たら、移さずに歩いて戻る
		local kime, modoru = Tomeru.kimeru(false, false, 25, 8, PARAMS)
		expect(kime).toBe("Modoru")
		expect(modoru).toBe(true)
	end
)

test(
	"番の中: hankei の外へ出たら持ち場へ歩いて戻り、追いかける範囲（hankei × TomeruOi）の中へ入るまで戻り続ける。中では迎え撃つ",
	function()
		-- 中で戦っている将は、縁の内（6〜8）でも戻らない
		expect(Tomeru.modoruKa(false, 7.5, 8, PARAMS)).toBe(false)
		expect(Tomeru.modoruKa(false, 8, 8, PARAMS)).toBe(false)
		-- 外へ出たら戻り始める
		expect(Tomeru.modoruKa(false, 8.1, 8, PARAMS)).toBe(true)
		-- 戻っている間は 6 を切るまで戻り続ける
		expect(Tomeru.modoruKa(true, 7.5, 8, PARAMS)).toBe(true)
		expect(Tomeru.modoruKa(true, 6.01, 8, PARAMS)).toBe(true)
		expect(Tomeru.modoruKa(true, 6, 8, PARAMS)).toBe(false)
		expect(Tomeru.modoruKa(true, 1, 8, PARAMS)).toBe(false)
		-- 吹き飛ばされて 25 → 歩いて 18 → 7 → 5 と戻る間の扱い
		local mae = false
		local narabi = {}
		for _, kyori in { 5, 25, 18, 7, 5, 7 } do
			local kime
			kime, mae = Tomeru.kimeru(false, mae, kyori, 8, PARAMS)
			table.insert(narabi, kime)
		end
		expect(narabi).toEqual({ "Tatakau", "Modoru", "Modoru", "Modoru", "Tatakau", "Tatakau" })
		-- 既定の値でも、戻り終える距離は hankei の内
		expect(Config.Kata.TomeruOi > 0 and Config.Kata.TomeruOi <= 1).toBe(true)
		expect(Tomeru.modoruKa(true, 8, 8)).toBe(8 > 8 * Config.Kata.TomeruOi)
	end
)

test("踏み込み・横へかわす動きは、持ち場から hankei の中の点だけを通る", function()
	expect(Tomeru.toreruKa(MOCHIBA, 8, 130, -11000)).toBe(true)
	expect(Tomeru.toreruKa(MOCHIBA, 8, 138, -11000)).toBe(true)
	expect(Tomeru.toreruKa(MOCHIBA, 8, 136, -10994)).toBe(false)
	expect(Tomeru.toreruKa(MOCHIBA, 8, 130, -10980)).toBe(false)
end)

test("hankei の外へ出た時と戻った時だけを記録に残す（出入りの変わり目）", function()
	expect(Tomeru.koeOf(false, 5, 8)).toBe(nil)
	expect(Tomeru.koeOf(false, 8.2, 8)).toBe("Deta")
	expect(Tomeru.koeOf(true, 25, 8)).toBe(nil)
	expect(Tomeru.koeOf(true, 8, 8)).toBe("Modotta")
end)

test(
	"窓口の距離（#447 の do②）: 体が出ていない時は nil（データの位置の 6 を返さない）。出ていれば持ち場からの距離を小数 1 桁",
	function()
		expect(Tomeru.dumpKyoriOf(MOCHIBA, { x = 136, z = -11000 }, false)).toBe(nil)
		expect(Tomeru.dumpKyoriOf(MOCHIBA, { x = 136, z = -11000 }, true)).toBe(6)
		expect(Tomeru.dumpKyoriOf(MOCHIBA, { x = 133, z = -10996 }, true)).toBe(5)
		expect(Tomeru.dumpKyoriOf(MOCHIBA, { x = 131.23, z = -11000 }, true)).toBe(1.2)
		expect(Tomeru.dumpKyoriOf(nil, { x = 136, z = -11000 }, true)).toBe(nil)
		expect(Tomeru.dumpKyoriOf(MOCHIBA, nil, true)).toBe(nil)
	end
)
