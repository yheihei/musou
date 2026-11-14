--!strict
local SentakuWaku = require("./SentakuWaku")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 窓は 100〜300、枠は外へ 8
local function input(top: number, bottom: number): SentakuWaku.Input
	return { top = top, bottom = bottom, madoTop = 100, madoBottom = 300, soto = 8 }
end

test("枠が窓に収まっていれば、寄せず、隠さない（窓の上端から 8px 以上内側）", function()
	expect(SentakuWaku.yose(input(108, 160))).toBe(0)
	expect(SentakuWaku.kakusu(input(108, 160))).toBe(false)
	expect(SentakuWaku.yose(input(240, 292))).toBe(0)
	expect(SentakuWaku.hamidashi(input(150, 200))).toBe(0)
	-- 端数は出ていると数えない
	expect(SentakuWaku.kakusu(input(107.6, 160))).toBe(false)
	expect(SentakuWaku.yose(input(107.6, 160))).toBe(0)
end)

test("欄の上の余白 4px に置いたボタンは、枠が 4px 帯へ出るので、上へ 4px 戻す", function()
	expect(SentakuWaku.hamidashi(input(104, 160))).toBe(4)
	expect(SentakuWaku.kakusu(input(104, 160))).toBe(true)
	expect(SentakuWaku.yose(input(104, 160))).toBe(-4)
	-- 窓の上端ちょうど（自動のスクロールが合わせた位置）は 8px
	expect(SentakuWaku.yose(input(100, 160))).toBe(-8)
end)

test("下へ出ていれば下へ送る。窓より高いボタンは、上端を外へ出さない", function()
	expect(SentakuWaku.yose(input(250, 300))).toBe(8)
	expect(SentakuWaku.kakusu(input(250, 300))).toBe(true)
	-- 上に 4px しか空きが無い
	expect(SentakuWaku.yose(input(112, 310))).toBe(4)
	expect(SentakuWaku.yose(input(108, 310))).toBe(0)
end)

test("手で送って窓の外へ出たボタンの枠は隠し、戻ったら出す", function()
	expect(SentakuWaku.kakusu(input(20, 72))).toBe(true)
	expect(SentakuWaku.kakusu(input(320, 372))).toBe(true)
	expect(SentakuWaku.kakusu(input(120, 172))).toBe(false)
end)

test("寄せた後の送りは、0 と送れる上限の間", function()
	expect(SentakuWaku.okuri(2, -4, 500)).toBe(0)
	expect(SentakuWaku.okuri(100, -8, 500)).toBe(92)
	expect(SentakuWaku.okuri(496, 8, 500)).toBe(500)
	expect(SentakuWaku.okuri(0, 8, -20)).toBe(0)
end)
