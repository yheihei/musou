--!strict
local Config = require("./Config")
local TouchLayout = require("./TouchLayout")
local UtaretaMuki = require("./UtaretaMuki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local P = Config.UtaretaMuki

-- スマホの横画面の安全な範囲（iPhone 14 の幅・iPhone SE・いちばん低い横画面）
local GAMEN = { { 750, 381 }, { 667, 317 }, { 560, 240 } }

test(
	"知らせの文字列は読み戻せ、形の違う値は読まない。古い知らせは出さない",
	function()
		local text = UtaretaMuki.textOf(12, 1765432100.25, -301.26, 88)
		expect(text).toBe("12:1765432100.25:-301.3:88.0")
		expect(UtaretaMuki.shiraseOf(text)).toEqual({ kaisu = 12, at = 1765432100.25, x = -301.3, z = 88 })
		expect(UtaretaMuki.shiraseOf(nil)).toBe(nil)
		expect(UtaretaMuki.shiraseOf(5)).toBe(nil)
		expect(UtaretaMuki.shiraseOf("12:1:2")).toBe(nil)
		expect(UtaretaMuki.shiraseOf("a:1:2:3")).toBe(nil)
		local shirase = UtaretaMuki.shiraseOf(text) :: UtaretaMuki.Shirase
		expect(UtaretaMuki.dasuKa(shirase, 1765432100.25 + P.Furusa)).toBe(true)
		expect(UtaretaMuki.dasuKa(shirase, 1765432100.25 + P.Furusa + 0.1)).toBe(false)
	end
)

test("向きはカメラの見る向きから見た角度（前が 0、右が正、後ろが ±π）", function()
	local function chikai(a: number, b: number)
		expect(math.abs(a - b) < 1e-6).toBe(true)
	end
	-- 北（z の -）を見ている
	chikai(UtaretaMuki.kakudoOf(0, -1, 0, -50), 0)
	chikai(UtaretaMuki.kakudoOf(0, -1, 50, 0), math.pi / 2)
	chikai(UtaretaMuki.kakudoOf(0, -1, -50, 0), -math.pi / 2)
	chikai(math.abs(UtaretaMuki.kakudoOf(0, -1, 0, 50)), math.pi)
	-- 東（x の +）を見ている時、南は右
	chikai(UtaretaMuki.kakudoOf(1, 0, 0, 20), math.pi / 2)
	-- 長さの無い向きは前
	expect(UtaretaMuki.kakudoOf(0, 0, 1, 1)).toBe(0)
	expect(UtaretaMuki.kakudoOf(0, -1, 0, 0)).toBe(0)
end)

test(
	"スマホの幅（750×381・667×317・560×240）のどの向きでも、印は画面の中で、タッチの操作ボタンと Aida より離れ、指す向きは変えない",
	function()
		for _, gamen in GAMEN do
			local width, height = gamen[1], gamen[2]
			local layout = TouchLayout.compute(width, height, nil, true, false)
			local sakeru = UtaretaMuki.sakeruOf(layout)
			-- 操作ボタン 5 つと秘計の枚
			expect(#sakeru).toBe(5 + #layout.hikei)
			local yoseta = 0
			for do_ = -180, 175, 5 do
				local kakudo = math.rad(do_)
				local ichi = UtaretaMuki.ichiOf(width, height, kakudo, sakeru)
				local hanbun = P.Ookisa / 2
				local shikaku = { x = ichi.x - hanbun, y = ichi.y - hanbun, width = P.Ookisa, height = P.Ookisa }
				local basho = `{width}x{height} {do_}`
				-- 画面の中（端から Hashi の余白）
				expect({ basho, shikaku.x >= P.Hashi - 1e-6 and shikaku.y >= P.Hashi - 1e-6 } :: { any }).toEqual(
					{ basho, true } :: { any }
				)
				expect({
					basho,
					shikaku.x + P.Ookisa <= width - P.Hashi + 1e-6 and shikaku.y + P.Ookisa <= height - P.Hashi + 1e-6,
				} :: { any }).toEqual({ basho, true } :: { any })
				-- 操作ボタンと重ならない
				for _, rect in sakeru do
					expect({ basho, TouchLayout.overlaps(shikaku, rect, P.Aida) } :: { any }).toEqual(
						{ basho, false } :: { any }
					)
				end
				-- 真ん中から見て向きの線の上（横へずれない）にあり、向きの側にある
				local dx, dy = ichi.x - width / 2, ichi.y - height / 2
				local vx, vy = math.sin(kakudo), -math.cos(kakudo)
				expect({ basho, math.abs(dx * vy - dy * vx) < 1e-6 } :: { any }).toEqual({ basho, true } :: { any })
				expect({ basho, dx * vx + dy * vy > 0 } :: { any }).toEqual({ basho, true } :: { any })
				-- 避けなかった時の端の位置と比べて、寄せた向きを数える
				local hashi = UtaretaMuki.ichiOf(width, height, kakudo, {})
				if math.abs(hashi.x - ichi.x) + math.abs(hashi.y - ichi.y) > 1e-6 then
					yoseta += 1
				end
			end
			-- 右下のボタンの向きは、端から真ん中へ寄せている
			expect({ width, yoseta > 0 } :: { any }).toEqual({ width, true } :: { any })
			-- 真上（前）は寄せずに上の端
			local ue = UtaretaMuki.ichiOf(width, height, 0, sakeru)
			expect(math.abs(ue.x - width / 2) < 1e-6).toBe(true)
			expect(math.abs(ue.y - (P.Hashi + P.Ookisa / 2)) < 1e-6).toBe(true)
		end
	end
)

test("PC（避ける物が無い）では、向きの線が端の余白の四角に当たる所に置く", function()
	local function chikai(a: number, b: number)
		expect(math.abs(a - b) < 1e-6).toBe(true)
	end
	local ichi = UtaretaMuki.ichiOf(1600, 900, math.pi / 2)
	chikai(ichi.x, 1600 - P.Hashi - P.Ookisa / 2)
	chikai(ichi.y, 450)
	local shita = UtaretaMuki.ichiOf(1600, 900, math.pi)
	chikai(shita.x, 800)
	chikai(shita.y, 900 - P.Hashi - P.Ookisa / 2)
end)

test("印は Byo 秒出て、終わりの Kieru 秒で消えていく", function()
	expect(UtaretaMuki.toumeiOf(0)).toBe(0)
	expect(UtaretaMuki.toumeiOf(P.Byo - P.Kieru - 0.01)).toBe(0)
	local naka = UtaretaMuki.toumeiOf(P.Byo - P.Kieru / 2) :: number
	expect(naka > 0 and naka < 1).toBe(true)
	expect(UtaretaMuki.toumeiOf(P.Byo)).toBe(nil)
	expect(UtaretaMuki.toumeiOf(-0.1)).toBe(nil)
	expect(P.Kieru < P.Byo).toBe(true)
	expect(P.Max >= 1).toBe(true)
end)
