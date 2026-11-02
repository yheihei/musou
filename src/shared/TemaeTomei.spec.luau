--!strict
local Config = require("./Config")
local TemaeTomei = require("./TemaeTomei")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local HYO: TemaeTomei.Hyo = { Kin = 7, En = 11, Mae = 2, Tomeido = 0.8, Hayasa = 4 }

test("プレイヤーより手前で近い下忍だけ薄くする", function()
	-- カメラのすぐ前
	expect(TemaeTomei.mokuhyoOf(5, 5, 13, HYO)).toBe(0.8)
	-- Kin と En の間は距離で比べる
	expect(TemaeTomei.mokuhyoOf(9, 9, 13, HYO)).toBeNear(0.4, 1e-6)
	-- En より遠い
	expect(TemaeTomei.mokuhyoOf(10, 11, 13, HYO)).toBe(0)
	-- プレイヤーの隣（Mae より手前でない）は近くても薄くしない
	expect(TemaeTomei.mokuhyoOf(11.5, 11.5, 13, HYO)).toBe(0)
	expect(TemaeTomei.mokuhyoOf(6, 6, 7, HYO)).toBe(0)
	-- カメラの後ろは見えないので触らない
	expect(TemaeTomei.mokuhyoOf(-1, 3, 13, HYO)).toBe(0)
end)

test("薄さは 1 秒に Hayasa ずつ目標へ進み、目標を越えない", function()
	expect(TemaeTomei.susumu(0, 0.8, 0.1, HYO)).toBeNear(0.4, 1e-6)
	expect(TemaeTomei.susumu(0.7, 0.8, 0.1, HYO)).toBe(0.8)
	expect(TemaeTomei.susumu(0.8, 0, 0.1, HYO)).toBeNear(0.4, 1e-6)
	expect(TemaeTomei.susumu(0.1, 0, 0.1, HYO)).toBe(0)
end)

test("Config の TemaeTomei 節は計算に渡せる形で、芯が縁より内にある", function()
	local hyo = Config.TemaeTomei
	expect(hyo.Kin < hyo.En).toBe(true)
	expect(hyo.Tomeido > 0 and hyo.Tomeido < 1).toBe(true)
	expect(hyo.Hayasa > 0).toBe(true)
end)
