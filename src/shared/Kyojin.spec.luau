--!strict
-- 型の間の体の大きさ（#108）。アウンの巨人の一撃の予備動作と倍率を確かめる。

local ActionState = require("./ActionState")
local Config = require("./Config")
local Kata = require("./Kata")
local Kyojin = require("./Kyojin")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local AUN = (Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }).Aun
local DEF = AUN.AunKyojin.Kyojin :: Config.KyojinDef

test("型の外は元の大きさで、Nobi 秒で大きくなり切り、終わりの Modori 秒で戻る", function()
	local owari = ActionState.duration(Kata.timelineOf(AUN.AunKyojin))
	expect(Kyojin.baiOf(DEF, -1, owari)).toBe(1)
	expect(Kyojin.baiOf(DEF, 0, owari)).toBe(1)
	expect(Kyojin.baiOf(DEF, DEF.Nobi, owari)).toBe(DEF.Bai)
	expect(Kyojin.baiOf(DEF, owari - DEF.Modori - 0.01, owari)).toBe(DEF.Bai)
	expect(Kyojin.baiOf(DEF, owari, owari)).toBe(1)
	expect(Kyojin.baiOf(DEF, owari + 1, owari)).toBe(1)
	local naka = Kyojin.baiOf(DEF, DEF.Nobi / 2, owari)
	expect(naka > 1 and naka < DEF.Bai).toBe(true)
end)

test(
	"叩きつけの判定の時刻には大きくなり切っていて、後隙の途中まで大きいまま",
	function()
		local timeline = Kata.timelineOf(AUN.AunKyojin)
		expect(DEF.Nobi < timeline.Startup).toBe(true)
		expect(DEF.Modori < timeline.Recovery).toBe(true)
	end
)

test("やめられた型は、その大きさから戻る", function()
	expect(Kyojin.yameBaiOf(1.8, 0, 0.3)).toBe(1.8)
	expect(Kyojin.yameBaiOf(1.8, 0.3, 0.3)).toBe(1)
	local naka = Kyojin.yameBaiOf(1.8, 0.15, 0.3)
	expect(naka > 1 and naka < 1.8).toBe(true)
end)

test(
	"巨人の一撃は、攻撃の残りと反応の後に中心の近くから歩いて円の外へ出られる（#108）",
	function()
		-- 一番遅い金鬼の歩く速さ 22。攻撃の残り 0.5 秒と反応 0.3 秒。間合いの一番近い 5 スタッドから出る
		local radius = (AUN.AunKyojin.Hits[1].Shape :: any).Radius :: number
		local aruki = (radius - 5) / 22
		expect(0.5 + 0.3 + aruki < AUN.AunKyojin.YobiDosa).toBe(true)
	end
)

test("大振りも、反応の後に円の外へ歩いて出られる（#108）", function()
	local radius = (AUN.AunSenpu.Hits[1].Shape :: any).Radius :: number
	expect(0.3 + (radius - 5) / 22 < AUN.AunSenpu.YobiDosa).toBe(true)
end)
