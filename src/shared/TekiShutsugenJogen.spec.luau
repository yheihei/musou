--!strict
local Config = require("./Config")
local TekiShutsugenJogen = require("./TekiShutsugenJogen")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、値を固定する
local PARAMS: TekiShutsugenJogen.Params = { Byo = 60, Kazu = 30 }

test("窓の中に出した数を数え、ちょうど Byo 秒前の記録は窓の外", function()
	local kiroku = TekiShutsugenJogen.new()
	TekiShutsugenJogen.record(kiroku, { "A" }, 5, 0, 60)
	TekiShutsugenJogen.record(kiroku, { "A" }, 3, 30, 60)
	expect(TekiShutsugenJogen.countOf(kiroku, { "A" }, 30, 60)).toBe(8)
	expect(TekiShutsugenJogen.countOf(kiroku, { "A" }, 59, 60)).toBe(8)
	-- 0 秒の 5 体は 60 秒でちょうど窓の外
	expect(TekiShutsugenJogen.countOf(kiroku, { "A" }, 60, 60)).toBe(3)
	expect(TekiShutsugenJogen.countOf(kiroku, { "A" }, 90, 60)).toBe(0)
end)

test("残りは Kazu − 窓の中の数で、0 より下にならない", function()
	local kiroku = TekiShutsugenJogen.new()
	expect(TekiShutsugenJogen.nokoriOf(kiroku, { "A" }, 0, PARAMS, 1)).toBe(30)
	TekiShutsugenJogen.record(kiroku, { "A" }, 25, 0, 60)
	expect(TekiShutsugenJogen.nokoriOf(kiroku, { "A" }, 10, PARAMS, 1)).toBe(5)
	TekiShutsugenJogen.record(kiroku, { "A" }, 10, 10, 60)
	expect(TekiShutsugenJogen.nokoriOf(kiroku, { "A" }, 20, PARAMS, 1)).toBe(0)
	-- 窓が進んで 0 秒の 25 体が外れると、残りが戻る
	expect(TekiShutsugenJogen.nokoriOf(kiroku, { "A" }, 60, PARAMS, 1)).toBe(20)
end)

test("Kazu が無ければ上限なし（数えるのは続ける）", function()
	local kiroku = TekiShutsugenJogen.new()
	TekiShutsugenJogen.record(kiroku, { "A" }, 500, 0, 60)
	expect(TekiShutsugenJogen.nokoriOf(kiroku, { "A" }, 1, { Byo = 60 }, 1)).toBe(math.huge)
	expect(TekiShutsugenJogen.countOf(kiroku, { "A" }, 1, 60)).toBe(500)
end)

test(
	"まとまりで出した数はメンバーへ少ない人から 1 体ずつ付け、まとまりの数はメンバーの和",
	function()
		local kiroku = TekiShutsugenJogen.new()
		TekiShutsugenJogen.record(kiroku, { "A" }, 4, 0, 60)
		-- A と B が合わさる。少ない B から付けるので、6 体のうち B に 5、A に 1
		TekiShutsugenJogen.record(kiroku, { "A", "B" }, 6, 10, 60)
		expect(TekiShutsugenJogen.countOf(kiroku, { "A" }, 10, 60)).toBe(5)
		expect(TekiShutsugenJogen.countOf(kiroku, { "B" }, 10, 60)).toBe(5)
		expect(TekiShutsugenJogen.countOf(kiroku, { "A", "B" }, 10, 60)).toBe(10)
		-- 2 人のまとまりの上限は Kazu × 2 = 60
		expect(TekiShutsugenJogen.nokoriOf(kiroku, { "A", "B" }, 10, PARAMS, 2)).toBe(50)
		-- 分かれても、それぞれが付けた分を持ち越す（分かれた途端に溜めて出さない）
		expect(TekiShutsugenJogen.nokoriOf(kiroku, { "A" }, 20, PARAMS, 1)).toBe(25)
		expect(TekiShutsugenJogen.nokoriOf(kiroku, { "B" }, 20, PARAMS, 1)).toBe(25)
	end
)

test("まとまりの上限は Kazu × 出撃メンバー数（1 人 490・2 人 980・4 人 1960）", function()
	local params: TekiShutsugenJogen.Params = { Byo = 60, Kazu = 490 }
	expect(TekiShutsugenJogen.kazuOf(params, 1)).toBe(490)
	expect(TekiShutsugenJogen.kazuOf(params, 2)).toBe(980)
	expect(TekiShutsugenJogen.kazuOf(params, 4)).toBe(1960)
	-- 人数は 1 人より少なくしない。Kazu が無ければ上限なし
	expect(TekiShutsugenJogen.kazuOf(params, 0)).toBe(490)
	expect(TekiShutsugenJogen.kazuOf({ Byo = 60 }, 4)).toBe(nil)
	local kiroku = TekiShutsugenJogen.new()
	local members = { "A", "B", "C", "D" }
	expect(TekiShutsugenJogen.nokoriOf(kiroku, { "A" }, 0, params, 1)).toBe(490)
	expect(TekiShutsugenJogen.nokoriOf(kiroku, { "A", "B" }, 0, params, 2)).toBe(980)
	expect(TekiShutsugenJogen.nokoriOf(kiroku, members, 0, params, 4)).toBe(1960)
	-- 4 人で 1000 体出しても、1 人ぶんの 490 を超えたところで止めない
	TekiShutsugenJogen.record(kiroku, members, 1000, 0, 60)
	expect(TekiShutsugenJogen.nokoriOf(kiroku, members, 10, params, 4)).toBe(960)
	TekiShutsugenJogen.record(kiroku, members, 1000, 10, 60)
	expect(TekiShutsugenJogen.nokoriOf(kiroku, members, 20, params, 4)).toBe(0)
	-- 既定の値でも同じ掛け方
	local kitei = Config.GeninKotai.TekiShutsugenJogen
	expect(TekiShutsugenJogen.kazuOf(kitei, 4)).toBe(kitei.Kazu * 4)
end)

test("窓の外の記録を捨て、記録の無くなったメンバーも外す", function()
	local kiroku = TekiShutsugenJogen.new()
	TekiShutsugenJogen.record(kiroku, { "A" }, 2, 0, 60)
	TekiShutsugenJogen.record(kiroku, { "B" }, 1, 0, 60)
	TekiShutsugenJogen.record(kiroku, { "B" }, 1, 50, 60)
	TekiShutsugenJogen.prune(kiroku, 70, 60)
	expect(kiroku.A).toBe(nil)
	expect(kiroku.B).toEqual({ 50 })
end)

test("上限で見送った数は、出しに行けた数のうち残りを超えた分", function()
	expect(TekiShutsugenJogen.miokuriOf(10, 4)).toBe(6)
	expect(TekiShutsugenJogen.miokuriOf(3, 4)).toBe(0)
	expect(TekiShutsugenJogen.miokuriOf(5, 0)).toBe(5)
	expect(TekiShutsugenJogen.miokuriOf(5, math.huge)).toBe(0)
	expect(TekiShutsugenJogen.miokuriOf(0, 0)).toBe(0)
end)

test("既定の値は全ステージで 1 つ（窓の秒数と数が正）", function()
	local jogen = Config.GeninKotai.TekiShutsugenJogen
	expect(jogen.Byo > 0).toBe(true)
	expect(jogen.Kazu >= 1).toBe(true)
	expect(jogen.Kazu).toBe(math.floor(jogen.Kazu))
end)
