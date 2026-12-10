--!strict
local Config = require("./Config")
local JukoMitame = require("./JukoMitame")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local P = Config.Tobidogu.Juko

test("同じ斉射の帯は出どころの鍵が同じ。時刻か出どころが違えば別", function()
	expect(JukoMitame.motoKeyOf(10.04, -3, 100.5)).toBe(JukoMitame.motoKeyOf(10.01, -3.02, 100.501))
	expect(JukoMitame.motoKeyOf(10, -3, 100.5) == JukoMitame.motoKeyOf(10, -3, 104)).toBe(false)
	expect(JukoMitame.motoKeyOf(10, -3, 100.5) == JukoMitame.motoKeyOf(12, -3, 100.5)).toBe(false)
end)

test(
	"きらめきは撃つ時刻まで瞬き、残り 1 秒からは倍の速さで瞬く。撃つ時刻を過ぎたら消える",
	function()
		local function kazoeru(kara: number, made: number): number
			-- 明るくなった回数（大きさの割合が 0.99 を超えた山の数）
			local yama = 0
			local akarui = false
			local t = kara
			while t > made do
				local ookisa = JukoMitame.kiramekiOf(t) :: number
				expect(ookisa >= 0.5 and ookisa <= 1 + 1e-9).toBe(true)
				if ookisa > 0.99 and not akarui then
					yama += 1
				end
				akarui = ookisa > 0.99
				t -= 0.005
			end
			return yama
		end
		local osoi = kazoeru(3, 2)
		local hayai = kazoeru(1, 0.005)
		expect(hayai > osoi).toBe(true)
		expect(JukoMitame.kiramekiOf(0)).toBe(nil)
		expect(JukoMitame.kiramekiOf(-0.5)).toBe(nil)
		local _, toumei = JukoMitame.kiramekiOf(P.Kirameki.Kankaku)
		expect(toumei ~= nil and toumei >= P.Kirameki.Toumei - 1e-9 and toumei < 1).toBe(true)
	end
)

test("火は Byo 秒で伸びきってから透けて消える", function()
	local maeToumei = -1
	local t = 0
	while t < P.Hi.Byo do
		local nagasa, toumei = JukoMitame.hiOf(t)
		expect(nagasa ~= nil and toumei ~= nil).toBe(true)
		expect((toumei :: number) >= maeToumei).toBe(true)
		maeToumei = toumei :: number
		t += P.Hi.Byo / 20
	end
	expect(JukoMitame.hiOf(P.Hi.Byo * 0.5) :: number).toBe(1)
	expect(JukoMitame.hiOf(P.Hi.Byo)).toBe(nil)
	expect(JukoMitame.hiOf(-0.01)).toBe(nil)
	-- 秒を渡すとその秒で消える（孫市の型）
	expect(JukoMitame.hiOf(0.25, 0.3) ~= nil).toBe(true)
	expect(JukoMitame.hiOf(0.3, 0.3)).toBe(nil)
end)

test("弾の筋は出どころから先の端までの間だけを走り、走り終えたら消える", function()
	for _, kyori in { 5, 22, 90 } do
		local owari = JukoMitame.tamaByoOf(kyori)
		local t = 0
		while t < owari do
			local mae, ushiro = JukoMitame.tamaOf(kyori, t)
			expect(mae ~= nil and ushiro ~= nil).toBe(true)
			local m, u = mae :: number, ushiro :: number
			expect(u >= 0 and u <= m and m <= kyori).toBe(true)
			expect(m - u <= P.Tama.Nagasa + 1e-9).toBe(true)
			t += owari / 40
		end
		expect(JukoMitame.tamaOf(kyori, owari)).toBe(nil)
	end
	-- 速さと長さを渡すとその値で（孫市の型の判定の速さ）
	local mae = JukoMitame.tamaOf(22, 0.1, 140, 6)
	expect(math.abs((mae :: number) - 14) < 1e-9).toBe(true)
	expect(JukoMitame.tamaOf(0, 0.1)).toBe(nil)
	expect(JukoMitame.tamaByoOf(10, 0)).toBe(0)
end)
