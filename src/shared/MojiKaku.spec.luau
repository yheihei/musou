--!strict
local MojiKaku = require("./MojiKaku")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local GOSA = 1e-9

local function chikai(a: number, b: number)
	expect(math.abs(a - b) < 1e-6).toBe(true)
end

test(
	"忍びいろはの「い」は、共通の表に分けても前の SogekiMoji の画と書き方のまま（#486）",
	function()
		expect(MojiKaku.kakuOf("い")).toEqual({
			{ x = -0.25, y = 0.05, nagasa = 0.9, katamuki = 8 },
			{ x = -0.12, y = -0.42, nagasa = 0.22, katamuki = -50 },
			{ x = 0.28, y = 0.12, nagasa = 0.6, katamuki = -12 },
		})
		expect(MojiKaku.IROHA).toEqual({ futosa = 0.45, hikaruFutosa = 0.8, tomei = 0.1, kakiowari = 0.5 })
		-- 前の置き方: 字の大きさを掛けた真ん中、長さ、傾き（裏返さない）
		for _, kaku in MojiKaku.kakuOf("い") :: { MojiKaku.Kaku } do
			local x, y, nagasa, katamuki = MojiKaku.okiOf(kaku, 3, false)
			chikai(x, kaku.x * 3)
			chikai(y, kaku.y * 3)
			chikai(nagasa, kaku.nagasa * 3)
			chikai(katamuki, math.rad(kaku.katamuki))
		end
		-- 前の書き方: 狙う秒の前半で 1 画ずつ（遅れは 1 画の秒 × 前の画の数、長さは 0.05 秒より短くしない）
		for index = 1, 3 do
			local okure, nagasa = MojiKaku.dasuOf(index, 3, 1.8, 0.5)
			chikai(okure, 0.3 * (index - 1))
			chikai(nagasa, 0.3)
		end
		local _, mijikai = MojiKaku.dasuOf(1, 3, 0.1, 0.5)
		chikai(mijikai, 0.05)
	end
)

test("字の画は字の大きさの枠（-0.5〜0.5）の中に収まり、表に無い字は nil", function()
	for ji, list in MojiKaku.JI do
		expect(#list > 0).toBe(true)
		for _, kaku in list do
			local ax, ay, bx, by = MojiKaku.hashiOf(kaku, 1, false)
			for _, v in { ax, ay, bx, by } do
				expect(math.abs(v) <= 0.5 + 1e-6).toBe(true)
			end
			expect(kaku.nagasa > 0).toBe(true)
		end
		expect(MojiKaku.kakuOf(ji)).toBe(list)
	end
	expect(MojiKaku.kakuOf("無")).toBe(nil)
	expect(MojiKaku.kakuOf(nil)).toBe(nil)
	-- イチヤの字（#486・#487）
	expect(#(MojiKaku.kakuOf("力") :: { MojiKaku.Kaku })).toBe(4)
	expect(#(MojiKaku.kakuOf("伝") :: { MojiKaku.Kaku })).toBe(7)
end)

test(
	"前から読む字（kagami）は横と傾きを裏返し、書きかけの画は書き始めの端から伸びる",
	function()
		local kaku: MojiKaku.Kaku = { x = 0.2, y = 0.1, nagasa = 0.6, katamuki = 30 }
		local x, y, nagasa, katamuki = MojiKaku.okiOf(kaku, 2, false)
		local kx, ky, kn, ka = MojiKaku.okiOf(kaku, 2, true)
		chikai(kx, -x)
		chikai(ky, y)
		chikai(kn, nagasa)
		chikai(ka, -katamuki)
		-- 書き始めの端（棒の向き (-sin, cos) の先）は、書けた割合によらず同じ所
		local function kakihajime(m: number): (number, number)
			local cx, cy, n, a = MojiKaku.okiOf(kaku, 2, false, m)
			return cx - math.sin(a) * n / 2, cy + math.cos(a) * n / 2
		end
		local hx, hy = kakihajime(1)
		for _, m in { 0.25, 0.5, 0.75 } do
			local px, py = kakihajime(m)
			chikai(px, hx)
			chikai(py, hy)
			local _, _, n = MojiKaku.okiOf(kaku, 2, false, m)
			chikai(n, 1.2 * m)
		end
		-- 横の画（傾き 90）は左から右へ書く
		local yoko: MojiKaku.Kaku = { x = 0, y = 0, nagasa = 1, katamuki = 90 }
		local ax, _, bx = MojiKaku.hashiOf(yoko, 1, false)
		expect(ax < bx).toBe(true)
		expect(math.abs(ax + 0.5) < GOSA + 1e-6).toBe(true)
	end
)

test("画は書く順に 1 本ずつ書けて、書き終える秒に全部が書けている", function()
	chikai(MojiKaku.miseruOf(1, 4, 0, 1), 0)
	chikai(MojiKaku.miseruOf(1, 4, 0.125, 1), 0.5)
	chikai(MojiKaku.miseruOf(2, 4, 0.125, 1), 0)
	chikai(MojiKaku.miseruOf(2, 4, 0.375, 1), 0.5)
	for index = 1, 4 do
		chikai(MojiKaku.miseruOf(index, 4, 1, 1), 1)
	end
	-- 書く秒が 0 なら、すぐ全部
	chikai(MojiKaku.miseruOf(3, 4, 0, 0), 1)
	-- 枠の真ん中
	local cx, cy = MojiKaku.nakaOf({ { x = 0.2, y = 0.1, nagasa = 0.4, katamuki = 0 } })
	chikai(cx, 0.2)
	chikai(cy, 0.1)
end)
