--!strict
local HikeiNoticeShikai = require("./HikeiNoticeShikai")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function chikai(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

test("カメラの正面の点は画面の中央へ映る。カメラの後ろの点は映らない", function()
	local x, y, mae = HikeiNoticeShikai.toeiOf({ x = 0, y = 0, z = -10 }, 70, 480, 410)
	expect(mae).toBe(true)
	expect(chikai(x, 240)).toBe(true)
	expect(chikai(y, 205)).toBe(true)
	local _, _, ushiro = HikeiNoticeShikai.toeiOf({ x = 0, y = 0, z = 10 }, 70, 480, 410)
	expect(ushiro).toBe(false)
	local _, _, zero = HikeiNoticeShikai.toeiOf({ x = 0, y = 0, z = 0 }, 70, 480, 410)
	expect(zero).toBe(false)
end)

test(
	"縦の画角の端の点は画面の上端・下端へ映る。横は画面の縦横の比で決まり、同じ点でも幅の違う画面では横の位置の割合は変わるが、縦の割合は変わらない",
	function()
		local t = math.tan(math.rad(35))
		-- 距離 10 で、縦の画角 70 度の上端は高さ 10 * tan(35°)
		local _, ue = HikeiNoticeShikai.toeiOf({ x = 0, y = 10 * t, z = -10 }, 70, 480, 410)
		expect(chikai(ue, 0)).toBe(true)
		local _, shita = HikeiNoticeShikai.toeiOf({ x = 0, y = -10 * t, z = -10 }, 70, 480, 410)
		expect(chikai(shita, 410)).toBe(true)
		-- 右へ、縦の半分と同じ長さだけ寄った点: 中央から高さの半分（205px）右
		local migi = HikeiNoticeShikai.toeiOf({ x = 10 * t, y = 0, z = -10 }, 70, 480, 410)
		expect(chikai(migi, 240 + 205)).toBe(true)
		local hiroi, hiroiY = HikeiNoticeShikai.toeiOf({ x = 10 * t, y = 5 * t, z = -10 }, 70, 1120, 410)
		expect(chikai(hiroi, 560 + 205)).toBe(true)
		expect(chikai(hiroiY, 102.5)).toBe(true)
	end
)

test(
	"箱の角を囲む範囲: 画面の中へ切る。画面の外・カメラの後ろは nil。カメラの前と後ろにまたがる箱は画面ぜんぶ（小さく見積もらない）",
	function()
		local t = math.tan(math.rad(35))
		local function hako(cx: number, cy: number, cz: number, sx: number, sy: number, sz: number)
			local ten = HikeiNoticeShikai.kadoOf(sx, sy, sz)
			expect(#ten).toBe(8)
			for _, each in ten do
				each.x += cx
				each.y += cy
				each.z += cz
			end
			return ten
		end
		-- 正面・距離 10〜12 の、幅 4・高さ 6 の箱: 近い面（距離 10）が画面でいちばん大きい
		local r = HikeiNoticeShikai.haniOf(hako(0, 0, -11, 4, 6, 2), 70, 480, 410) :: HikeiNoticeShikai.Rect
		local hanbun = 205 / (10 * t)
		expect(chikai(r.x, 240 - 2 * hanbun)).toBe(true)
		expect(chikai(r.width, 4 * hanbun)).toBe(true)
		expect(chikai(r.y, 205 - 3 * hanbun)).toBe(true)
		expect(chikai(r.height, 6 * hanbun)).toBe(true)
		-- 画面の左へはみ出す箱は、画面の端で切る
		local kiru =
			HikeiNoticeShikai.haniOf(hako(-10 * t - 1, 0, -11, 4, 6, 2), 70, 480, 410) :: HikeiNoticeShikai.Rect
		expect(kiru.x).toBe(0)
		expect(kiru.width > 0).toBe(true)
		-- 画面の外
		expect(HikeiNoticeShikai.haniOf(hako(100, 0, -11, 4, 6, 2), 70, 480, 410)).toBe(nil)
		-- カメラの後ろ
		expect(HikeiNoticeShikai.haniOf(hako(0, 0, 11, 4, 6, 2), 70, 480, 410)).toBe(nil)
		-- またがる
		local matagu = HikeiNoticeShikai.haniOf(hako(0, 0, 0, 4, 6, 2), 70, 480, 410) :: HikeiNoticeShikai.Rect
		expect(matagu.x).toBe(0)
		expect(matagu.width).toBe(480)
		expect(matagu.height).toBe(410)
	end
)

test(
	"記録: 取れた種類は数、取れなかった種類は -。照準・予兆は今のゲームに表示が無いので取れない側に残る。1 種類でも取れていなければ、ぜんぶ取れたとは言わない",
	function()
		expect(HikeiNoticeShikai.kirokuOf({ Jibun = 1, Teki = 3, Hikei = 0 }, false)).toBe(
			"toreta=Jibun:1,Teki:3,Hikei:0 torenai=Shojun,Yocho giji=0"
		)
		expect(HikeiNoticeShikai.kirokuOf({ Teki = 0 }, true)).toBe(
			"toreta=Jibun:-,Teki:0,Hikei:- torenai=Shojun,Yocho giji=1"
		)
		expect(HikeiNoticeShikai.zenbuOf({ Jibun = 1, Teki = 0, Hikei = 0 })).toBe(true)
		expect(HikeiNoticeShikai.zenbuOf({ Jibun = 1, Teki = 0 })).toBe(false)
		expect(HikeiNoticeShikai.zenbuOf({})).toBe(false)
	end
)
