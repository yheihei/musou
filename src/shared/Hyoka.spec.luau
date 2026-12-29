--!strict
local Hyoka = require("./Hyoka")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 計算を確かめるための境目（Config の値とは別）
local SETSU = {
	Bu = { 10, 20 },
	SaishoByo = 60,
	ShoNinzu = 1,
	ShoWariai = 0.5,
	Soku = { 0.5, 0.2 },
	Kizu = { 2 },
	S = 5,
	A = 3,
	B = 2,
	Stage = { Kari = { Bu = { 100 }, S = 4 } },
}

-- どの点も付かない数に、moto の値を重ねる
local function kazuOf(moto: { [string]: number }): Hyoka.Kazu
	local kazu: { [string]: number } =
		{ gekihasu = 0, elapsed = 600, seigen = 600, taishosu = 0, deta = 4, hidan = 1000, saidai = 100 }
	for key, value in moto do
		kazu[key] = value
	end
	return kazu :: any
end

local function tenOf(moto: { [string]: number }): Hyoka.Ten
	return Hyoka.tenOf(kazuOf(moto), SETSU)
end

test("武は 1 分あたりの撃破数で数え、境目ちょうどから点が付く", function()
	expect(tenOf({ gekihasu = 99 }).bu).toBe(0)
	expect(tenOf({ gekihasu = 100 }).bu).toBe(1)
	expect(tenOf({ gekihasu = 200 }).bu).toBe(2)
end)

test("1 分に満たない決着は 1 分かかったとみなす", function()
	expect(tenOf({ gekihasu = 9, elapsed = 0 }).bu).toBe(0)
	expect(tenOf({ gekihasu = 10, elapsed = 0 }).bu).toBe(1)
end)

test(
	"将は 1 人で 1 点、戦場に出た敵将の半分で 2 点。敵将の出ない戦いでは割合の点を付けない",
	function()
		expect(tenOf({ taishosu = 0 }).sho).toBe(0)
		expect(tenOf({ taishosu = 1 }).sho).toBe(1)
		expect(tenOf({ taishosu = 2 }).sho).toBe(2)
		expect(tenOf({ taishosu = 0, deta = 0 }).sho).toBe(0)
		expect(tenOf({ taishosu = 1, deta = 0 }).sho).toBe(1)
	end
)

test("速と傷は小さいほど点が付く。割る数が 0 なら付けない", function()
	expect(tenOf({ elapsed = 301 }).soku).toBe(0)
	expect(tenOf({ elapsed = 300 }).soku).toBe(1)
	expect(tenOf({ elapsed = 120 }).soku).toBe(2)
	expect(tenOf({ elapsed = 0, seigen = 0 }).soku).toBe(0)
	expect(tenOf({ hidan = 201 }).kizu).toBe(0)
	expect(tenOf({ hidan = 200 }).kizu).toBe(1)
	expect(tenOf({ hidan = 0, saidai = 0 }).kizu).toBe(0)
end)

test("点の合計で S・A・B・C を分ける", function()
	-- 速 1
	expect(Hyoka.inOf(kazuOf({ elapsed = 300 }), SETSU)).toBe("C")
	-- 速 2
	expect(Hyoka.inOf(kazuOf({ elapsed = 60 }), SETSU)).toBe("B")
	-- 速 2・将 1
	expect(Hyoka.inOf(kazuOf({ elapsed = 60, taishosu = 1 }), SETSU)).toBe("A")
	-- 速 2・将 1・傷 1
	expect(Hyoka.inOf(kazuOf({ elapsed = 60, taishosu = 1, hidan = 0 }), SETSU)).toBe("A")
	-- 速 2・傷 1・武 1・将 1
	expect(Hyoka.inOf(kazuOf({ elapsed = 60, hidan = 0, gekihasu = 10, taishosu = 1 }), SETSU)).toBe("S")
end)

test("敵将の出た戦いで 1 人も討ち取らなければ、点が足りても B で止まる", function()
	-- 速 2・傷 1・武 2（合計は S の境目）
	local ten = { elapsed = 60, hidan = 0, gekihasu = 20 }
	expect(Hyoka.inOf(kazuOf(ten), SETSU)).toBe("B")
	-- 敵将の出ない戦いでは止めない
	expect(Hyoka.inOf(kazuOf({ elapsed = 60, hidan = 0, gekihasu = 20, deta = 0 }), SETSU)).toBe("S")
	-- 止めるだけで、点の足りない人を B に上げない
	expect(Hyoka.inOf(kazuOf({ elapsed = 300 }), SETSU)).toBe("C")
end)

test("ステージの上書きは、書いた値だけを替える", function()
	local kijun = Hyoka.kijunOf("Kari", SETSU)
	expect(kijun.Bu).toEqual({ 100 })
	expect(kijun.S).toBe(4)
	expect(kijun.A).toBe(3)
	expect(SETSU.S).toBe(5)
	expect(Hyoka.kijunOf("Nai", SETSU).S).toBe(5)
end)
