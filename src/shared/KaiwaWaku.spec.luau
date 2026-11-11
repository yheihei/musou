--!strict
local BattleStatus = require("./BattleStatus")
local Characters = require("./Characters")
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
		truthy(takasa >= waku.kao + waku.yohaku + waku.yohakuShita)
		truthy(takasa >= math.ceil(waku.moji * P.GyoTakasa) * P.GyoMin + waku.yohaku + waku.yohakuShita)
		-- 本人の白枠の高さ（126）を約 85% に詰めた高さ（107）の近く
		truthy(takasa >= 95 and takasa <= 115)
	end)

	-- #125・#126 の PM判断 2026-11-10 22:42（本人「15%ぐらい高さを低く。位置は top を維持」）。詰める前の値と比べる
	test("短い文の枠は、上端と文字を変えずに、詰める前の約 85% の高さ", function()
		local mae = table.clone(P)
		mae.GyoTakasa = 1.25
		mae.NamaeTakasa = 1.2
		mae.NamaeAida = 4
		mae.KaoBai = 3.6
		mae.YohakuShitaBai = 1
		for _, gamen in { { 1366, 763 }, { 986, 681 }, { 1512, 986 }, { 1920, 1080 }, { 800, 500 } } do
			local input = pcOf(gamen[1], gamen[2])
			local ima = KaiwaWaku.kihonOf(input)
			local moto = KaiwaWaku.kihonOf(input, mae)
			equal(ima.x, moto.x)
			equal(ima.y, moto.y)
			equal(ima.width, moto.width)
			equal(ima.moji, moto.moji)
			for _, kaoAri in { true, false } do
				local wari = KaiwaWaku.takasaOf(ima, ima.moji, ima.moji, kaoAri)
					/ KaiwaWaku.takasaOf(moto, moto.moji, moto.moji, kaoAri, mae)
				truthy(wari >= 0.82 and wari <= 0.88)
			end
			-- 実際の1行は文字の大きさの 1.0 倍。2行と名前が、取っておいた高さに入る
			truthy(math.ceil(ima.moji * P.GyoTakasa) * P.GyoMin >= ima.moji * 2 + 2)
			truthy(ima.namaeTakasa >= ima.moji)
		end
	end)

	test("PC 1366×763 相当（本文 29）の短い文は 137 から 116 へ", function()
		local ima = KaiwaWaku.kihonOf(pcOf(1366, 763))
		equal(ima.moji, 29)
		equal(KaiwaWaku.takasaOf(ima, ima.moji, ima.moji, true), 116)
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

-- 話者の名前（#125 の side「話者名は本文と同じ大きさ・1 行で、折り返しも縮小も無い」。#162）。幅は文字の大きさで数える見積もり
-- （BattleStatus.textWidth。全角 1・半角 0.66・空白 0.32 倍。docs/i18n の太字の見積もり 0.6×1.075 より広め）で、実際の書体
-- （GothamBlack）の幅は Studio で読む
describe("KaiwaWaku.namaeAwaseOf", function()
	-- 日本語の一番長い名前は、戦場の首領の名前（Characters.senjoNameOf。「味方首領 ハヤテ」の形）
	local nihongo = ""
	for id in Characters.definitions do
		for _, gun in { "Mikatagun", "Tekigun" } :: { any } do
			local name = Characters.senjoNameOf(id, gun, true)
			if BattleStatus.textWidth(name, 100) > BattleStatus.textWidth(nihongo, 100) then
				nihongo = name
			end
		end
	end
	-- 英語の名前は src に無い（英訳案は docs/i18n/names.md。Senjo.Name は「{hyoki} {name}」、Senjo.Hyoki.Mikatagun.Shuryo は
	-- Allied Commander）。今の戦場に出る一番長い名前は Allied Commander Hayate、英訳案の全員では Allied Commander Sekishusai
	local EIGO = "Allied Commander Hayate"
	local EIGO_ZENIN = {}
	for _, name in { "Jin", "Torika", "Sekishusai", "Kana-Oni", "Hayate", "Karma", "Aum", "Atoza" } do
		table.insert(EIGO_ZENIN, `Allied Commander {name}`)
	end
	local measure = BattleStatus.textWidth
	-- 模擬 724×354（スマホ）・模擬 986×681（タブレット）・PC 1179×761・PC 986×681
	local GAMEN: { { name: string, input: KaiwaWaku.Input } } = {
		{ name = "模擬 724×354", input = touchOf(724, 354, true, false) },
		{ name = "模擬 986×681", input = touchOf(986, 681, false, true) },
		{ name = "PC 1179×761", input = pcOf(1179, 761) },
		{ name = "PC 986×681", input = pcOf(986, 681) },
	}

	test("日本語の一番長い名前は、どの画面でも本文と同じ大きさの1行のまま", function()
		-- 今の戦場の「味方首領 ハヤテ」と同じ幅（名前が3字のキャラクターはどれも同じ）
		equal(measure(nihongo, 100), measure("味方首領 ハヤテ", 100))
		for _, gamen in GAMEN do
			local waku = KaiwaWaku.kihonOf(gamen.input)
			local awase = KaiwaWaku.namaeAwaseOf(waku, nihongo, true, measure)
			equal(awase.namae, waku.moji)
			falsy(awase.namaeOri)
			equal(awase.namaeTakasa, waku.namaeTakasa)
			truthy(measure(nihongo, awase.namae) <= KaiwaWaku.honbunHabaOf(waku, true))
		end
	end)

	test(
		"英語の一番長い名前（Allied Commander Hayate）は、狭い画面だけ名前を小さくして1行に収め、本文と枠の高さは変えない",
		function()
			-- { 本文の文字, 名前の文字 }
			local kitai = { { 20, 17 }, { 26, 25 }, { 29, 29 }, { 26, 26 } }
			for index, gamen in GAMEN do
				local waku = KaiwaWaku.kihonOf(gamen.input)
				local awase = KaiwaWaku.namaeAwaseOf(waku, EIGO, true, measure)
				equal(awase.moji, kitai[index][1])
				equal(awase.namae, kitai[index][2])
				truthy(awase.namae >= P.NamaeMin)
				falsy(awase.namaeOri)
				truthy(measure(EIGO, awase.namae) <= KaiwaWaku.honbunHabaOf(awase, true))
				-- 名前だけを替える。本文の幅と枠の高さはそのまま
				equal(KaiwaWaku.honbunHabaOf(awase, true), KaiwaWaku.honbunHabaOf(waku, true))
				local honbun = math.ceil(waku.moji * P.GyoTakasa) * 2
				equal(
					KaiwaWaku.takasaOf(awase, honbun, awase.moji, true),
					KaiwaWaku.takasaOf(waku, honbun, waku.moji, true)
				)
				-- 元の枠は変えない
				equal(waku.namae, waku.moji)
			end
		end
	)

	test("顔の無い話者は本文の幅が広いので、その幅で名前を決める", function()
		local waku = KaiwaWaku.kihonOf(touchOf(724, 354, true, false))
		local ari = KaiwaWaku.namaeAwaseOf(waku, EIGO, true, measure)
		local nashi = KaiwaWaku.namaeAwaseOf(waku, EIGO, false, measure)
		truthy(nashi.namae > ari.namae)
		truthy(measure(EIGO, nashi.namae) <= KaiwaWaku.honbunHabaOf(waku, false))
	end)

	test(
		"下限まで小さくしても入らない名前は、下限のまま2行に折り返して名前の行を2行ぶんにする（枠が下へ伸び、名前は下限より小さくしない）",
		function()
			-- 一番狭い枠（タッチの 560×240。枠の幅 284）
			local waku = KaiwaWaku.kihonOf(touchOf(560, 240, true, false))
			local awase = KaiwaWaku.namaeAwaseOf(waku, EIGO, true, measure)
			equal(awase.namae, P.NamaeMin)
			truthy(awase.namaeOri)
			equal(awase.namaeTakasa, math.ceil(P.NamaeMin * P.GyoTakasa) * 2)
			local honbun = math.ceil(waku.moji * P.GyoTakasa) * 2
			equal(
				KaiwaWaku.takasaOf(awase, honbun, awase.moji, true) - KaiwaWaku.takasaOf(waku, honbun, waku.moji, true),
				awase.namaeTakasa - waku.namaeTakasa
			)
			-- 2行に分けた1行（Allied Commander）は本文の幅に入る
			truthy(measure("Allied Commander", awase.namae) <= KaiwaWaku.honbunHabaOf(waku, true))
		end
	)

	test(
		"どの大きさの画面でも、英訳案の全員の名前は下限以上で、1行に入るか2行に折り返す（1行のまま枠からはみ出さない）",
		function()
			local failures = {}
			local function check(label: string, input: KaiwaWaku.Input)
				local waku = KaiwaWaku.kihonOf(input)
				for _, kaoAri in { true, false } do
					local haba = KaiwaWaku.honbunHabaOf(waku, kaoAri)
					for _, name in EIGO_ZENIN do
						local awase = KaiwaWaku.namaeAwaseOf(waku, name, kaoAri, measure)
						if awase.namae < P.NamaeMin or awase.namae > waku.moji or awase.moji ~= waku.moji then
							table.insert(failures, `{label} {name}: 文字 {awase.namae}`)
						end
						if not awase.namaeOri and measure(name, awase.namae) > haba then
							table.insert(failures, `{label} {name}: 1行のままはみ出す`)
						end
						if awase.namaeOri and (awase.namae ~= P.NamaeMin or measure(name, awase.namae) <= haba) then
							table.insert(failures, `{label} {name}: 入るのに折り返す`)
						end
					end
					-- 日本語の一番長い名前はどの画面でも縮めない
					local awase = KaiwaWaku.namaeAwaseOf(waku, nihongo, kaoAri, measure)
					if awase.namae ~= waku.moji or awase.namaeOri then
						table.insert(failures, `{label} {nihongo}: 縮む`)
					end
				end
			end
			for width = 560, 2600, 60 do
				for height = 240, 1100, 30 do
					if width >= height then
						check(`タッチ {width}x{height}`, touchOf(width, height, height < 500, height >= 600))
					end
				end
			end
			for _, size in { { 800, 600 }, { 986, 681 }, { 1179, 761 }, { 1280, 662 }, { 1920, 1022 }, { 2560, 1382 } } do
				check(`PC {size[1]}x{size[2]}`, pcOf(size[1], size[2]))
			end
			equal(#failures, 0)
			expect(failures).toEqual({})
		end
	)
end)
