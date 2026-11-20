--!strict
local Config = require("./Config")
local Haichi = require("./Haichi")
local OiKyokai = require("./OiKyokai")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function chikai(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

test("軸の距離は、moto が 0 で saki の向きが正", function()
	local moto, saki = { x = 10, z = 20 }, { x = 110, z = 20 }
	expect(OiKyokai.jikuKyori(moto, saki, moto)).toBe(0)
	expect(chikai(OiKyokai.jikuKyori(moto, saki, saki), 100)).toBe(true)
	expect(chikai(OiKyokai.jikuKyori(moto, saki, { x = 60, z = 20 }), 50)).toBe(true)
	-- saki の先も、そのまま伸びる
	expect(chikai(OiKyokai.jikuKyori(moto, saki, { x = 160, z = 20 }), 150)).toBe(true)
end)

test("軸の距離は、軸に垂直な向きのずれを数えず、逆の向きは負", function()
	local moto, saki = { x = 0, z = 0 }, { x = 100, z = 0 }
	expect(chikai(OiKyokai.jikuKyori(moto, saki, { x = 30, z = 500 }), 30)).toBe(true)
	expect(chikai(OiKyokai.jikuKyori(moto, saki, { x = 30, z = -500 }), 30)).toBe(true)
	expect(chikai(OiKyokai.jikuKyori(moto, saki, { x = -40, z = 7 }), -40)).toBe(true)
end)

test("軸の距離は、斜めの軸でも単位ベクトルへの射影", function()
	-- 3:4:5 の向き
	local moto, saki = { x = 0, z = 0 }, { x = 30, z = 40 }
	expect(chikai(OiKyokai.jikuKyori(moto, saki, { x = 3, z = 4 }), 5)).toBe(true)
	-- 軸に垂直な点は 0
	expect(chikai(OiKyokai.jikuKyori(moto, saki, { x = -4, z = 3 }), 0)).toBe(true)
end)

test("moto と saki が同じ点なら、軸の距離は 0", function()
	local point = { x = 5, z = 5 }
	expect(OiKyokai.jikuKyori(point, { x = 5, z = 5 }, { x = 100, z = -30 })).toBe(0)
end)

test("中にいた相手は、Deru を超えたら外", function()
	expect(OiKyokai.soto(false, 119.9, 120, 105)).toBe(false)
	-- ちょうどはまだ中
	expect(OiKyokai.soto(false, 120, 120, 105)).toBe(false)
	expect(OiKyokai.soto(false, 120.1, 120, 105)).toBe(true)
	expect(OiKyokai.soto(false, -50, 120, 105)).toBe(false)
end)

test("外にいた相手は、Modoru を下回るまで外のまま", function()
	-- Deru と Modoru の間では、前の値のまま（ばたつかない）
	expect(OiKyokai.soto(true, 110, 120, 105)).toBe(true)
	expect(OiKyokai.soto(false, 110, 120, 105)).toBe(false)
	-- ちょうどはまだ外
	expect(OiKyokai.soto(true, 105, 120, 105)).toBe(true)
	expect(OiKyokai.soto(true, 104.9, 120, 105)).toBe(false)
end)

test("境界を行き来しても、Deru と Modoru の間では切り替わらない", function()
	local deru, modoru = 120, 105
	local soto = false
	local kiroku = {}
	for _, s in { 100, 118, 121, 119, 106, 121, 104, 119, 121 } do
		soto = OiKyokai.soto(soto, s, deru, modoru)
		table.insert(kiroku, soto)
	end
	expect(kiroku).toEqual({ false, false, true, true, true, true, false, false, true })
end)

test(
	"伊賀2 の新しい配置の灰箱で、境界（Deru）は七の砦の東の端より外、六の砦の西の角より手前にある",
	function()
		local kyokai = Config.Kata.OiKyokai
		assert(kyokai, "Config.Kata.OiKyokai が無い")
		local haichi = Haichi.get("Iga2Shin") :: Haichi.Haichi
		local mejirushi = haichi.shikenMejirushi
		assert(mejirushi, "Iga2Shin の shikenMejirushi が無い")
		local t7, t6 = mejirushi.kyoten.Toride7, mejirushi.kyoten.Toride6
		local moto, saki = { x = t7.x, z = t7.z }, { x = t6.x, z = t6.z }
		-- 七の砦の中心から六の砦の中心まで約 234
		expect(math.floor(OiKyokai.jikuKyori(moto, saki, saki) + 0.5)).toBe(234)
		-- 七の砦の東の辺（軸が出ていく辺）を軸が横切る点
		local katamuki = (t6.z - t7.z) / (t6.x - t7.x)
		local higashi = t7.sizeX / 2
		local hashi = OiKyokai.jikuKyori(moto, saki, { x = t7.x + higashi, z = t7.z + higashi * katamuki })
		expect(math.floor(hashi + 0.5)).toBe(53)
		-- 六の砦の西の辺（軸が入っていく辺）を軸が横切る点
		local nishi = t6.sizeX / 2
		local iriguchi = OiKyokai.jikuKyori(moto, saki, { x = t6.x - nishi, z = t6.z - nishi * katamuki })
		expect(math.floor(iriguchi + 0.5)).toBe(186)
		-- 六の砦の四隅のうち、軸の上で一番手前の角（北西）
		local kado = math.huge
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				local at = { x = t6.x + sx * t6.sizeX / 2, z = t6.z + sz * t6.sizeZ / 2 }
				kado = math.min(kado, OiKyokai.jikuKyori(moto, saki, at))
			end
		end
		expect(math.floor(kado + 0.5)).toBe(176)
		-- 七の砦の中では切り替わらず、六の砦へ入る前に外になる
		expect(hashi < kyokai.Modoru).toBe(true)
		expect(kyokai.Deru < kado).toBe(true)
	end
)

test("境界の外の相手は候補から外し、中の相手は外さない", function()
	expect(OiKyokai.hazusu(true, false, math.huge, 5)).toBe(true)
	expect(OiKyokai.hazusu(false, false, math.huge, 5)).toBe(false)
	expect(OiKyokai.hazusu(false, true, 0, 5)).toBe(false)
end)

test(
	"境界の外でも、この将を覚えている秒の内に攻撃した相手は外さず、過ぎたらまた外す",
	function()
		expect(OiKyokai.hazusu(true, true, 0, 5)).toBe(false)
		expect(OiKyokai.hazusu(true, true, 5, 5)).toBe(false)
		expect(OiKyokai.hazusu(true, true, 5.1, 5)).toBe(true)
		-- 最後に攻撃してきたのが別の相手なら、秒の内でも外す
		expect(OiKyokai.hazusu(true, false, 0, 5)).toBe(true)
	end
)
