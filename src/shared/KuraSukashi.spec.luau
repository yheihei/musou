--!strict
local Config = require("./Config")
local KuraSukashi = require("./KuraSukashi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Vec = KuraSukashi.Vec
type Hako = KuraSukashi.Hako

local HYO: KuraSukashi.Hyo = { Tomeido = 0.7, Hayasa = 4, ModoshiMachi = 0.3 }

local function v(x: number, y: number, z: number): Vec
	return { x = x, y = y, z = z }
end

-- ワールドの軸に沿う箱
local function hako(cx: number, cy: number, cz: number, sx: number, sy: number, sz: number): Hako
	return {
		c = v(cx, cy, cz),
		x = v(1, 0, 0),
		y = v(0, 1, 0),
		z = v(0, 0, 1),
		h = v(sx / 2, sy / 2, sz / 2),
	}
end

-- Y 軸の周りに kaku（ラジアン）回した箱
local function mawashita(cx: number, cy: number, cz: number, sx: number, sy: number, sz: number, kaku: number): Hako
	local c, s = math.cos(kaku), math.sin(kaku)
	return {
		c = v(cx, cy, cz),
		x = v(c, 0, -s),
		y = v(0, 1, 0),
		z = v(s, 0, c),
		h = v(sx / 2, sy / 2, sz / 2),
	}
end

-- 蔵の胴（tools/place/iga1_kura.luau の Do。幅 12・高さ 7.2・奥行き 14、中心の高さ 6.4）
local DO = hako(0, 6.4, 0, 12, 7.2, 14)
local KOSHI = hako(0, 1.1, 0, 12.5, 3.4, 14.5)
local YANE = hako(3.75, 12.75, 0, 7.5, 5.5, 16)

local function muneOf(buhin: { Hako }, yobi: { n: number }?): KuraSukashi.Mune
	return {
		soto = KuraSukashi.matomeru(buhin, 1) :: Hako,
		buhin = function()
			if yobi then
				yobi.n += 1
			end
			return buhin
		end,
	}
end

test("点が箱の中かを、箱の向きで確かめる", function()
	expect(KuraSukashi.tenNaka(DO, v(0, 6, 0))).toBe(true)
	expect(KuraSukashi.tenNaka(DO, v(6, 6, 0))).toBe(true)
	expect(KuraSukashi.tenNaka(DO, v(6.1, 6, 0))).toBe(false)
	expect(KuraSukashi.tenNaka(DO, v(0, 2, 0))).toBe(false)
	-- 45 度回した 10×2×2 の箱は、対角の向きへ長い
	local naname = mawashita(0, 0, 0, 10, 2, 2, math.pi / 4)
	expect(KuraSukashi.tenNaka(naname, v(3, 0, -3))).toBe(true)
	expect(KuraSukashi.tenNaka(naname, v(3, 0, 3))).toBe(false)
	expect(KuraSukashi.tenNaka(naname, v(4.5, 0, 0))).toBe(false)
end)

test("線分が箱を貫くと交わる", function()
	expect(KuraSukashi.senbunKosa(DO, v(0, 6, 30), v(0, 6, -30))).toBe(true)
	expect(KuraSukashi.senbunKosa(DO, v(-30, 9, 20), v(30, 5, -20))).toBe(true)
	-- 横を通り抜ける
	expect(KuraSukashi.senbunKosa(DO, v(7, 6, 30), v(7, 6, -30))).toBe(false)
	-- 上を越える
	expect(KuraSukashi.senbunKosa(DO, v(0, 11, 30), v(0, 11, -30))).toBe(false)
end)

test("線分の端が箱の中にあっても交わる", function()
	-- 体が中（終点が中）
	expect(KuraSukashi.senbunKosa(DO, v(0, 9, 20), v(0, 6, 0))).toBe(true)
	-- カメラが中（始点が中）
	expect(KuraSukashi.senbunKosa(DO, v(0, 6, 0), v(0, 6, -20))).toBe(true)
	-- 両方が中
	expect(KuraSukashi.senbunKosa(DO, v(1, 6, 2), v(-1, 7, -2))).toBe(true)
	-- 長さ 0 の線分
	expect(KuraSukashi.senbunKosa(DO, v(0, 6, 0), v(0, 6, 0))).toBe(true)
	expect(KuraSukashi.senbunKosa(DO, v(0, 20, 0), v(0, 20, 0))).toBe(false)
end)

test("箱に届かない線分と、体の後ろの箱は交わらない", function()
	-- 箱の手前で止まる
	expect(KuraSukashi.senbunKosa(DO, v(0, 6, 30), v(0, 6, 7.5))).toBe(false)
	-- 体が蔵の手前に立ち、カメラがその後ろ（蔵は体の向こう）。壁から 0.2 でも透かさない
	expect(KuraSukashi.senbunKosa(DO, v(0, 9, 21), v(0, 6, 7.2))).toBe(false)
	-- 箱の向こうから始まり、反対へ離れる
	expect(KuraSukashi.senbunKosa(DO, v(0, 6, -8), v(0, 6, -30))).toBe(false)
end)

test("軸に平行な線分は、0 で割らずに厚みで確かめる", function()
	expect(KuraSukashi.senbunKosa(DO, v(-20, 6, 0), v(20, 6, 0))).toBe(true)
	expect(KuraSukashi.senbunKosa(DO, v(-20, 6, 7.5), v(20, 6, 7.5))).toBe(false)
	expect(KuraSukashi.senbunKosa(DO, v(0, -20, 0), v(0, 40, 0))).toBe(true)
	expect(KuraSukashi.senbunKosa(DO, v(6.5, -20, 0), v(6.5, 40, 0))).toBe(false)
end)

test("回した箱は、箱の向きで線分を確かめる", function()
	local naname = mawashita(0, 0, 0, 10, 2, 2, math.pi / 4)
	-- 長い向き（x と -z の対角）の先を横切る
	expect(KuraSukashi.senbunKosa(naname, v(3, 0, 3), v(3, 0, -10))).toBe(true)
	-- 短い向きの対角は外れる
	expect(KuraSukashi.senbunKosa(naname, v(3, 0, 10), v(3, 0, 1))).toBe(false)
end)

test("部品をまとめた箱は、回した部品の角まで入れて余裕だけ広げる", function()
	expect(KuraSukashi.matomeru({}, 1)).toBe(nil)
	local soto = KuraSukashi.matomeru({ DO, KOSHI, YANE }, 1) :: Hako
	-- X は腰板の -6.25 から屋根の 7.5、Y は腰板の -0.6 から屋根の 15.5、Z は屋根の ±8
	expect(soto.c.x).toBeNear(0.625, 1e-6)
	expect(soto.h.x).toBeNear(6.875 + 1, 1e-6)
	expect(soto.c.y).toBeNear(7.45, 1e-6)
	expect(soto.h.y).toBeNear(8.05 + 1, 1e-6)
	expect(soto.h.z).toBeNear(8 + 1, 1e-6)
	-- 45 度回した 10×2×2 は、X と Z に (10 + 2) / 2 / √2 ずつ広がる
	local naname = KuraSukashi.matomeru({ mawashita(0, 0, 0, 10, 2, 2, math.pi / 4) }, 0) :: Hako
	expect(naname.h.x).toBeNear(6 / math.sqrt(2), 1e-6)
	expect(naname.h.z).toBeNear(6 / math.sqrt(2), 1e-6)
	expect(naname.h.y).toBeNear(1, 1e-6)
end)

test("体の点は、体の中心からカメラの右と高さへ置く", function()
	local ten = KuraSukashi.tenOf(v(10, 3, 20), v(0, 0, -1), {
		{ Yoko = 0, Takasa = 2 },
		{ Yoko = 1, Takasa = 0.5 },
		{ Yoko = -1, Takasa = -2 },
	})
	expect(#ten).toBe(3)
	expect(ten[1].x).toBe(10)
	expect(ten[1].y).toBe(5)
	expect(ten[1].z).toBe(20)
	expect(ten[2].y).toBe(3.5)
	expect(ten[2].z).toBe(19)
	expect(ten[3].y).toBe(1)
	expect(ten[3].z).toBe(21)
end)

test("遮る棟だけ部品を確かめ、遮る部品だけを返す", function()
	local yobi = { n = 0 }
	local mune = muneOf({ KOSHI, DO, YANE }, yobi)
	-- 蔵の向こうに体、手前にカメラ。胴と腰板を通り、屋根は通らない
	local kekka = KuraSukashi.saegiru(mune, v(0, 8, 25), { v(0, 5, -12), v(0, 1, -12) })
	expect(kekka ~= nil).toBe(true)
	if kekka then
		expect(kekka[1]).toBe(true)
		expect(kekka[2]).toBe(true)
		expect(kekka[3]).toBe(false)
	end
	expect(yobi.n).toBe(1)
	-- 離れた場所の線分は、まとめた箱で落とし、部品の箱を作らない
	expect(KuraSukashi.saegiru(mune, v(40, 8, 25), { v(40, 5, -12), v(41, 3, -12) })).toBe(nil)
	expect(yobi.n).toBe(1)
	-- まとめた箱の余裕にだけ触れる線分は、部品を確かめて全部が偽になる
	local soba = KuraSukashi.saegiru(mune, v(0, 8, 25), { v(0, 5, 8.5) })
	expect(soba ~= nil).toBe(true)
	if soba then
		expect(soba[1] or soba[2] or soba[3]).toBe(false)
	end
end)

test("体が蔵の中にいると、カメラとの間の部品を遮ると数える", function()
	local mune = muneOf({ KOSHI, DO, YANE })
	-- 体の中心は胴の中、足元は腰板の中。カメラは外の斜め上
	local kekka = KuraSukashi.saegiru(mune, v(0, 10, 20), { v(0, 5, 0), v(0, 1, 0) })
	expect(kekka ~= nil).toBe(true)
	if kekka then
		expect(kekka[1]).toBe(true)
		expect(kekka[2]).toBe(true)
		expect(kekka[3]).toBe(false)
	end
	expect(KuraSukashi.naka(mune, v(0, 5, 0))).toBe(true)
	-- 蔵のすぐ外（まとめた箱の余裕の中）と、離れた場所は中でない
	expect(KuraSukashi.naka(mune, v(0, 5, 7.6))).toBe(false)
	expect(KuraSukashi.naka(mune, v(30, 5, 0))).toBe(false)
end)

test("体の手前に蔵が無ければ透かさない", function()
	local mune = muneOf({ KOSHI, DO, YANE })
	-- 体は蔵の手前（カメラの側）に立つ。壁のすぐ前でも透かさない
	local kekka = KuraSukashi.saegiru(mune, v(0, 9, 22), { v(0, 5, 7.6), v(-1, 3, 7.6), v(1, 3, 7.6) })
	if kekka then
		expect(kekka[1] or kekka[2] or kekka[3]).toBe(false)
	end
end)

test("遮る間は Hayasa で Tomeido まで薄くする", function()
	local ima, machi = KuraSukashi.susumu(0, 0, true, 0.1, HYO)
	expect(ima).toBeNear(0.4, 1e-6)
	expect(machi).toBe(0.3)
	ima, machi = KuraSukashi.susumu(ima, machi, true, 0.1, HYO)
	expect(ima).toBeNear(0.7, 1e-6)
	ima, machi = KuraSukashi.susumu(ima, machi, true, 0.1, HYO)
	expect(ima).toBe(0.7)
	expect(machi).toBe(0.3)
end)

test("遮らなくなっても ModoshiMachi 秒は薄いまま待ち、その後に戻す", function()
	local ima, machi = KuraSukashi.susumu(0.7, 0.3, false, 0.1, HYO)
	expect(ima).toBe(0.7)
	expect(machi).toBeNear(0.2, 1e-6)
	ima, machi = KuraSukashi.susumu(ima, machi, false, 0.1, HYO)
	expect(ima).toBe(0.7)
	-- 待ちが切れたフレームから戻り始める
	ima, machi = KuraSukashi.susumu(ima, machi, false, 0.15, HYO)
	expect(machi).toBe(0)
	expect(ima).toBeNear(0.1, 1e-6)
	ima, machi = KuraSukashi.susumu(ima, machi, false, 0.1, HYO)
	expect(ima).toBe(0)
	expect(machi).toBe(0)
end)

test(
	"待つ間にまた遮ると、待ちを戻して薄いままにする（出入りでちらつかない）",
	function()
		local ima, machi = KuraSukashi.susumu(0.7, 0.3, false, 0.2, HYO)
		expect(ima).toBe(0.7)
		ima, machi = KuraSukashi.susumu(ima, machi, true, 0.1, HYO)
		expect(ima).toBe(0.7)
		expect(machi).toBe(0.3)
		-- 薄くなる途中で遮らなくなっても、待つ間は Tomeido へ進む
		ima, machi = KuraSukashi.susumu(0.2, 0.3, false, 0.05, HYO)
		expect(ima).toBeNear(0.4, 1e-6)
		expect(machi).toBeNear(0.25, 1e-6)
	end
)

test("Config の値は、半透明で、判定の間より長く待つ", function()
	local hyo = Config.KuraSukashi
	expect(hyo.Tomeido > 0 and hyo.Tomeido < 1).toBe(true)
	expect(hyo.Hayasa > 0).toBe(true)
	expect(hyo.Kankaku > 0).toBe(true)
	expect(hyo.ModoshiMachi > hyo.Kankaku).toBe(true)
	expect(hyo.SotoYoyu >= 0).toBe(true)
	expect(#hyo.Ten >= 1).toBe(true)
end)
