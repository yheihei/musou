--!strict
local Config = require("./Config")
local KaiwaWaku = require("./KaiwaWaku")
local TouchLayout = require("./TouchLayout")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function equal(actual: any, expected: any)
	expect(actual).toBe(expected)
end

local function near(actual: number, expected: number, tolerance: number)
	expect(actual).toBeNear(expected, tolerance)
end

local function truthy(value: any)
	expect(value == true).toBe(true)
end

local function falsy(value: any)
	expect(value == false).toBe(true)
end

local function describe(_name: string, fn: () -> ())
	fn()
end

local P = Config.KaiwaWaku
local HASHI = 24

-- PC の窓の材料（トップバーは既定の仮の値）
local function pcOf(width: number, height: number): KaiwaWaku.Input
	local screens = TouchLayout.pcScreensOf(width, height, 3)
	return {
		width = width,
		height = height,
		jokyo = screens.BattleStatus,
		minimap = screens.Minimap,
		hashi = HASHI,
	}
end

-- タッチの配置の材料（実際の大きさ realWidth x realHeight。左上に撃破数と秘計の枚 3 枚）
local function touchOf(realWidth: number, realHeight: number, sumaho: boolean, tablet: boolean): KaiwaWaku.Input
	local layout = TouchLayout.compute(realWidth, realHeight, nil, sumaho, tablet)
	local s = layout.scale
	local screens = TouchLayout.screensOf(layout.width, layout.height, nil, s)
	local function real(r: TouchLayout.Rect): KaiwaWaku.Rect
		return { x = r.x * s, y = r.y * s, width = r.width * s, height = r.height * s }
	end
	local saigo = layout.hikei[#layout.hikei]
	local hidari = screens.Gekihasu
	return {
		width = realWidth,
		height = realHeight,
		jokyo = real(screens.BattleStatus),
		minimap = real(screens.Minimap),
		hidariue = real({
			x = hidari.x,
			y = hidari.y,
			width = math.max(hidari.x + hidari.width, saigo.x + saigo.width) - hidari.x,
			height = saigo.y + saigo.height - hidari.y,
		}),
		hashi = HASHI * s,
	}
end

describe("KaiwaWaku.kihonOf", function()
	test(
		"本人の画像の大きさ（986×681）で、上部の戦況の帯の下・左端から画面の 7 割までに置き、本文は 24〜28",
		function()
			local input = pcOf(986, 681)
			local waku = KaiwaWaku.kihonOf(input)
			equal(waku.x, HASHI)
			equal(waku.y, input.jokyo.y + input.jokyo.height + P.Aida)
			near(waku.x + waku.width, 986 * P.MigiWariai, 1e-6)
			truthy(waku.x + waku.width <= input.minimap.x - P.Aida)
			truthy(waku.moji >= 24 and waku.moji <= 28)
			falsy(waku.shita)
		end
	)

	test(
		"どの大きさの窓でも、ミニマップと上部の戦況の帯に掛からず、本文は下限以上",
		function()
			for _, size in { { 800, 600 }, { 986, 681 }, { 1280, 662 }, { 1512, 986 }, { 1920, 1022 }, { 2560, 1382 } } do
				local input = pcOf(size[1], size[2])
				local waku = KaiwaWaku.kihonOf(input)
				truthy(waku.x + waku.width <= input.minimap.x - P.Aida + 1e-6)
				truthy(waku.y >= input.jokyo.y + input.jokyo.height + P.Aida - 1e-6)
				truthy(waku.y >= P.Aida)
				truthy(waku.width <= P.HabaMax)
				truthy(waku.width >= P.HabaMin)
				truthy(waku.moji >= P.MojiMin and waku.moji <= P.MojiMax)
				truthy(waku.kao >= P.KaoMin)
			end
		end
	)

	test("広い窓は HabaMax で止め、高い窓の本文は MojiMax で止める", function()
		local waku = KaiwaWaku.kihonOf(pcOf(2560, 1382))
		equal(waku.width, P.HabaMax)
		equal(waku.moji, P.MojiMax)
	end)

	test(
		"タッチの配置では、左上の撃破数と秘計の枚の右・ミニマップの左に置き、本文は 20 以上のまま",
		function()
			for _, c in
				{
					{ 724, 354, true, false },
					{ 812, 375, true, false },
					{ 986, 681, false, true },
					{ 1180, 820, false, true },
				}
			do
				local input = touchOf(c[1], c[2], c[3], c[4])
				local waku = KaiwaWaku.kihonOf(input)
				local hidariue = input.hidariue :: KaiwaWaku.Rect
				falsy(waku.shita)
				near(waku.x, hidariue.x + hidariue.width + P.Aida, 1e-6)
				-- 割合で止めず、ミニマップの左まで使う
				near(waku.x + waku.width, input.minimap.x - P.Aida, 1e-6)
				truthy(waku.width >= P.HabaSaishou)
				truthy(waku.moji >= P.MojiMin)
				-- 本文の1行に 10 文字以上入る
				truthy(KaiwaWaku.honbunHabaOf(waku, true) >= waku.moji * 10)
			end
		end
	)

	test("左上の部品の右に幅が取れない画面は、その下へ回す", function()
		local input = touchOf(724, 354, true, false)
		local hidariue = input.hidariue :: KaiwaWaku.Rect
		hidariue.width = input.minimap.x - hidariue.x - 100
		local waku = KaiwaWaku.kihonOf(input)
		truthy(waku.shita)
		equal(waku.x, input.hashi)
		near(waku.y, hidariue.y + hidariue.height + P.Aida, 1e-6)
	end)

	test("右上のスキップのボタンに横が掛かる画面では、その下へ下げる", function()
		local input = touchOf(724, 354, true, false)
		local mae = KaiwaWaku.kihonOf(input)
		input.migiue = { x = 724 - 8 - 220, y = 8, width = 220, height = 52 }
		local waku = KaiwaWaku.kihonOf(input)
		truthy(waku.x + waku.width > 724 - 8 - 220)
		equal(waku.y, math.max(mae.y, 8 + 52 + P.Aida))
		-- 掛からない画面（PC の広い窓）では下げない
		local pc = pcOf(1512, 986)
		local pcMae = KaiwaWaku.kihonOf(pc)
		pc.migiue = { x = 1512 - 8 - 220, y = 8, width = 220, height = 52 }
		equal(KaiwaWaku.kihonOf(pc).y, pcMae.y)
	end)

	test("幅が狭いときは顔を先に小さくし、本文の文字は変えない", function()
		local input = touchOf(724, 354, true, false)
		local waku = KaiwaWaku.kihonOf(input)
		equal(waku.moji, P.MojiMin)
		truthy(waku.kao < math.round(waku.moji * P.KaoBai))
		truthy(waku.kao >= P.KaoMin)
	end)
end)

describe("KaiwaWaku.takasaOf", function()
	local waku = KaiwaWaku.kihonOf(pcOf(986, 681))

	test("短い文でも GyoMin 行ぶんと顔の高さを取る", function()
		local takasa = KaiwaWaku.takasaOf(waku, waku.moji, waku.moji, true)
		truthy(takasa >= waku.kao + waku.yohaku * 2)
		truthy(takasa >= math.ceil(waku.moji * P.GyoTakasa) * P.GyoMin + waku.yohaku * 2)
		-- 本人の白枠の高さ（126）の近く
		truthy(takasa >= 100 and takasa <= 140)
	end)

	test("行が増えると枠が伸びる", function()
		local gyo = math.ceil(waku.moji * P.GyoTakasa)
		local ni = KaiwaWaku.takasaOf(waku, gyo * 2, waku.moji, false)
		local yon = KaiwaWaku.takasaOf(waku, gyo * 4, waku.moji, false)
		equal(yon - ni, gyo * 2)
	end)

	test("顔の無い話者は本文を左へ広げる", function()
		truthy(KaiwaWaku.honbunHabaOf(waku, false) > KaiwaWaku.honbunHabaOf(waku, true))
		equal(KaiwaWaku.honbunHidariOf(waku, false), waku.yohaku)
		equal(KaiwaWaku.honbunHidariOf(waku, true) + KaiwaWaku.honbunHabaOf(waku, true) + waku.yohaku, waku.width)
	end)
end)

describe("KaiwaWaku.oshiOf", function()
	local kaiwa: KaiwaWaku.Rect = { x = 24, y = 84, width = 666, height = 120 }

	test("枠を出していなければ寄せない", function()
		equal(KaiwaWaku.oshiOf(nil, { x = 430, y = 84, width = 320, height = 248 }), 0)
	end)

	test("横と縦が掛かる部品は、枠の下に Aida あくまで寄せる", function()
		-- 986×681 の秘計の知らせの並び
		equal(KaiwaWaku.oshiOf(kaiwa, { x = 430, y = 84, width = 320, height = 248 }), 204 + P.Aida - 84)
		-- 上部の戦況の左端そろえの固定札
		equal(KaiwaWaku.oshiOf(kaiwa, { x = 213, y = 82, width = 200, height = 50 }), 204 + P.Aida - 82)
	end)

	test("横が掛からない部品と、枠より上か下にある部品は寄せない", function()
		equal(KaiwaWaku.oshiOf(kaiwa, { x = 762, y = 84, width = 200, height = 200 }), 0)
		equal(KaiwaWaku.oshiOf(kaiwa, { x = 100, y = 8, width = 200, height = 50 }), 0)
		equal(KaiwaWaku.oshiOf(kaiwa, { x = 100, y = 400, width = 200, height = 50 }), 0)
	end)
end)
