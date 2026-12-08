--!strict
local Config = require("./Config")
local MojiOsame = require("./MojiOsame")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 1 字が文字の大きさの半分の幅の文（測り方は呼ぶ側が渡す。ここは決め方だけを見る）
local function hanbun(text: string, size: number): number
	return #text * size / 2
end

test("欄に収まる文は、今の大きさのまま縮めない", function()
	-- 10 字 × 16 = 160。ちょうどの幅でも収まる
	expect({ MojiOsame.sizeOf(hanbun, "0123456789", 160, 32, 12) }).toEqual({ 32, true })
	expect({ MojiOsame.sizeOf(hanbun, "0123456789", 400, 32, 12) }).toEqual({ 32, true })
	-- 空の文
	expect({ MojiOsame.sizeOf(hanbun, "", 10, 32, 12) }).toEqual({ 32, true })
end)

test("収まらない文だけ、収まる一番大きい文字まで縮める", function()
	-- 10 字 × size / 2 <= 124 になる一番大きい size は 24
	expect({ MojiOsame.sizeOf(hanbun, "0123456789", 124, 32, 12) }).toEqual({ 24, true })
	-- 1 小さい幅では 1 段下がる（120 → 24、119 → 23）
	expect({ MojiOsame.sizeOf(hanbun, "0123456789", 120, 32, 12) }).toEqual({ 24, true })
	expect({ MojiOsame.sizeOf(hanbun, "0123456789", 119, 32, 12) }).toEqual({ 23, true })
	-- 測った幅は切り上げて比べる（5 字 × 13 / 2 = 32.5 は 33）
	expect({ MojiOsame.sizeOf(hanbun, "01234", 32, 13, 8) }).toEqual({ 12, true })
	expect({ MojiOsame.sizeOf(hanbun, "01234", 33, 13, 8) }).toEqual({ 13, true })
end)

test(
	"下限でも収まらない文は、下限の大きさのままにして収まらなかったと返す",
	function()
		expect({ MojiOsame.sizeOf(hanbun, "0123456789", 50, 32, 12) }).toEqual({ 12, false })
		-- 下限でちょうど収まる
		expect({ MojiOsame.sizeOf(hanbun, "0123456789", 60, 32, 12) }).toEqual({ 12, true })
		-- 下限が今の大きさより大きい欄は、今の大きさのまま（大きくはしない）
		expect({ MojiOsame.sizeOf(hanbun, "0123456789", 50, 20, 30) }).toEqual({ 20, false })
		expect({ MojiOsame.sizeOf(hanbun, "0123456789", 100, 20, 30) }).toEqual({ 20, true })
	end
)

test(
	"縮めて出す欄の下限は、画面で読める下限を下回らない一番小さい大きさで、今の大きさは超えない",
	function()
		local min = Config.SmallScreen.MinTextSize
		-- 縮めない欄は読める下限そのもの
		expect(MojiOsame.yomeruKagenOf(32, 1)).toBe(min)
		for _, scale in { 0.9, 0.75, 0.60625, 0.5, 0.4953125 } do
			local kagen = MojiOsame.yomeruKagenOf(32, scale)
			-- 画面では読める下限以上で、1 小さいと下回る
			expect(kagen * scale >= min - 1e-9).toBe(true)
			expect((kagen - 1) * scale < min).toBe(true)
			expect(kagen <= 32).toBe(true)
		end
		-- もう読める下限より小さく出ている欄は、それ以上縮めない
		expect(MojiOsame.yomeruKagenOf(32, 0.3)).toBe(32)
		expect(MojiOsame.yomeruKagenOf(10, 1)).toBe(10)
		-- 倍率が決まっていない間
		expect(MojiOsame.yomeruKagenOf(32, 0)).toBe(32)
	end
)
