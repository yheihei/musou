--!strict
local BattleStatus = require("./BattleStatus")
local Characters = require("./Characters")
local Config = require("./Config")
local KaiwaWaku = require("./KaiwaWaku")
local SmallScreen = require("./SmallScreen")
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
		"本人の画像の大きさ（986×681）で、上部の戦況の帯の下・左端から置く。幅は画面の 7 割までの幅に枠を低くする倍率を掛け、本文は下限の 20（倍率の前は 24〜28）",
		function()
			local input = pcOf(986, 681)
			local waku = KaiwaWaku.kihonOf(input)
			equal(waku.x, HASHI)
			equal(waku.y, input.jokyo.y + input.jokyo.height + P.Aida)
			near(waku.width, (986 * P.MigiWariai - HASHI) * P.MotoBai, 1e-6)
			truthy(waku.x + waku.width <= input.minimap.x - P.Aida)
			equal(waku.moji, P.MojiMin)
			local mae = table.clone(P)
			mae.MotoBai = 1
			local moto = KaiwaWaku.kihonOf(input, mae)
			near(moto.x + moto.width, 986 * P.MigiWariai, 1e-6)
			truthy(moto.moji >= 24 and moto.moji <= 28)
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

	test(
		"広い窓は HabaMax（に枠を低くする倍率を掛けた幅）で止め、高い窓の本文は MojiMax で止める",
		function()
			local waku = KaiwaWaku.kihonOf(pcOf(2560, 1382))
			near(waku.width, P.HabaMax * P.MotoBai, 1e-6)
			equal(waku.moji, P.MojiMax)
		end
	)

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
		-- 本人の白枠の高さ（126）を約 85% に詰め（107）、枠を低くする倍率（0.78。#159 の 2026-11-24）を掛けた高さ（約 83）の近く
		truthy(takasa >= 72 and takasa <= 92)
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

	test(
		"PC 1366×763 相当の短い文は 137 から 116 へ（本文 29）、枠を低くする倍率でさらに 92 へ（本文 23。#159 の 2026-11-24）",
		function()
			local mae = table.clone(P)
			mae.MotoBai = 1
			local moto = KaiwaWaku.kihonOf(pcOf(1366, 763), mae)
			equal(moto.moji, 29)
			equal(KaiwaWaku.takasaOf(moto, moto.moji, moto.moji, true, mae), 116)
			local ima = KaiwaWaku.kihonOf(pcOf(1366, 763))
			equal(ima.moji, 23)
			equal(KaiwaWaku.takasaOf(ima, ima.moji, ima.moji, true), 92)
		end
	)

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
			local kitai = { { 20, 17 }, { 20, 20 }, { 23, 23 }, { 20, 20 } }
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

-- スマホの小さい画面のタッチの配置（#125・#126 の PM判断 2026-11-12 17:21。右上へ小さく置く）
local Sumiobi = require("./Sumiobi")

-- Roblox のトップバーの高さ（安全な範囲より上。今の Roblox は 58）
local TOPBAR = 58
-- PC 1920×1080 とタブレット 1180×820 の、今までの置き方の値（スマホの配置を足しても変わらないことを見る）
-- 枠を低くする倍率（MotoBai 0.78。#159 の 2026-11-24）の後の値。前は PC が幅 1040・本文 36・顔 119・高さ 142、
-- タブレットが本文 31・顔 102・高さ 122（タブレットの幅は隣の部品で決まるので変わらない）
local PC_1920 = { x = 24, y = 24, width = 1040 * P.MotoBai, moji = 32, kao = 106, takasa = 128 }
local TABLET_1180 = { x = 320, y = 84, width = 628, moji = 24, kao = 79, takasa = 97 }

type Sumaho = {
	input: KaiwaWaku.Input,
	layout: TouchLayout.Layout,
	-- ほかの部品の範囲（実際のピクセル）
	buhin: { [string]: KaiwaWaku.Rect },
}

-- スマホの材料。realWidth x realHeight は安全な範囲の大きさ、bar はトップバーの高さ、sukippu は右上のスキップのボタンを出すか
local function sumahoOf(realWidth: number, realHeight: number, bar: number, sukippu: boolean): Sumaho
	local layout = TouchLayout.compute(realWidth, realHeight, nil, true, false)
	local s = layout.scale
	local screens = TouchLayout.screensOf(layout.width, layout.height, nil, s)
	local function real(r: TouchLayout.Rect): KaiwaWaku.Rect
		return { x = r.x * s, y = r.y * s, width = r.width * s, height = r.height * s }
	end
	local input = touchOf(realWidth, realHeight, true, false)
	input.sumaho = true
	input.topbar = { height = bar, left = 0, right = realWidth }
	local buhin: { [string]: KaiwaWaku.Rect } = {
		Jokyo = input.jokyo,
		Minimap = input.minimap,
		Gekihasu = real(screens.Gekihasu),
		HikeiNotice = real(screens.HikeiNotice),
		Status = real(screens.Status),
		Attack = real(layout.attack),
		ChargeKogeki = real(layout.chargeKogeki),
		Guard = real(layout.guard),
		Ougi = real(layout.ougi),
		Jump = real(layout.jump),
		Thumbstick = real(TouchLayout.thumbstickOf(layout.width, layout.height)),
	}
	for slot, mai in layout.hikei do
		buhin[`Hikei{slot}`] = real(mai)
	end
	local fuda = layout.koteiFuda
	if fuda then
		buhin.KoteiFuda = real(fuda)
		input.yokeru = { real(fuda) }
	end
	if sukippu then
		local skip = SmallScreen.skipOf(realWidth, realHeight)
		input.migiue = skip
		buhin.Skip = skip
	end
	return { input = input, layout = layout, buhin = buhin }
end

-- スマホの小さい枠の範囲（高さは文によらない）
local function sumahoRectOf(waku: KaiwaWaku.Waku): KaiwaWaku.Rect
	return KaiwaWaku.rectOf(waku, KaiwaWaku.takasaOf(waku, 0, waku.moji, false))
end

-- 安全な範囲の大きさ（端末の大きさからトップバーの 58 を引いた高さ）。667×375・740×360・844×390・932×430 と、
-- ノッチで左右が狭い 844×390（左右 47・下 21）
local SUMAHO = { { 667, 317 }, { 740, 302 }, { 844, 332 }, { 932, 372 }, { 750, 311 } }

describe("KaiwaWaku.kihonOf（スマホの右上）", function()
	test(
		"スマホの代表の画面で、上部の戦況の帯の右・ミニマップの上に置き、どの部品にも掛からない",
		function()
			local failures = {}
			for _, size in SUMAHO do
				local label = `{size[1]}x{size[2]}`
				local sumaho = sumahoOf(size[1], size[2], TOPBAR, false)
				local input = sumaho.input
				local waku = KaiwaWaku.kihonOf(input)
				local rect = sumahoRectOf(waku)
				equal(waku.basho, "Ue")
				-- 上端はトップバーの空きの中、右端はミニマップの右端、下端はミニマップの上
				equal(rect.y, P.SumahoUe - TOPBAR)
				near(rect.x + rect.width, input.minimap.x + input.minimap.width, 1e-6)
				truthy(rect.x + rect.width <= size[1])
				truthy(rect.y + rect.height <= input.minimap.y - P.Aida)
				truthy(rect.x >= input.jokyo.x + input.jokyo.width + P.Aida - 1e-6)
				-- 画面の右 4 割の中に収まる小さい枠
				truthy(rect.x >= size[1] * 0.6)
				truthy(rect.width >= P.SumahoHabaMin)
				truthy(rect.width <= math.max(size[1] * P.SumahoHabaWariai, P.SumahoHabaMin) + 1e-6)
				for name, buhin in sumaho.buhin do
					if TouchLayout.overlaps(rect, buhin) then
						table.insert(failures, `{label}: {name} に掛かる`)
					end
				end
				-- 秘計の知らせと固定札を下へ寄せない（中央へ積み上げない）
				equal(KaiwaWaku.oshiOf(rect, sumaho.buhin.HikeiNotice), 0)
				if sumaho.buhin.KoteiFuda then
					equal(KaiwaWaku.oshiOf(rect, sumaho.buhin.KoteiFuda), 0)
				end
				-- 墨帯の置き場所も、枠を出していないときと同じ
				for _, shurui in { "Fushime", "Hikei" } :: { Sumiobi.Shurui } do
					expect(Sumiobi.touchOkibaOf(shurui, sumaho.layout, nil, rect)).toEqual(
						Sumiobi.touchOkibaOf(shurui, sumaho.layout, nil, nil)
					)
				end
			end
			expect(failures).toEqual({})
		end
	)

	test(
		"本文は下限の 20 のまま、枠の高さは名前の行と本文 2 行で固定し、顔は幅が無ければ出さない",
		function()
			for _, size in SUMAHO do
				local waku = KaiwaWaku.kihonOf(sumahoOf(size[1], size[2], TOPBAR, false).input)
				equal(waku.moji, P.MojiMin)
				equal(waku.namae, P.MojiMin)
				equal(waku.gyoMax, P.SumahoGyo)
				equal(KaiwaWaku.honbunTakasaOf(waku, waku.moji), math.ceil(P.MojiMin * P.GyoTakasa) * P.SumahoGyo)
				-- 長い文でも枠は伸びない
				equal(KaiwaWaku.takasaOf(waku, 0, waku.moji, true), KaiwaWaku.takasaOf(waku, 999, waku.moji, true))
				-- 本文の1行に 8 文字以上
				truthy(KaiwaWaku.honbunHabaOf(waku, true) >= waku.moji * 8)
				if waku.kaoNashi then
					equal(waku.kao, 0)
					equal(KaiwaWaku.honbunHidariOf(waku, true), waku.yohaku)
					equal(KaiwaWaku.honbunHabaOf(waku, true), KaiwaWaku.honbunHabaOf(waku, false))
				else
					truthy(waku.kao >= P.SumahoKaoMin)
					truthy(KaiwaWaku.honbunHabaOf(waku, true) >= waku.moji * P.SumahoMojiRetsu)
				end
			end
			-- 代表の画面の右上は、顔を出す幅が無い
			truthy(KaiwaWaku.kihonOf(sumahoOf(667, 317, TOPBAR, false).input).kaoNashi)
			truthy(KaiwaWaku.kihonOf(sumahoOf(932, 372, TOPBAR, false).input).kaoNashi)
			-- 幅のある置き場所（戦況の帯の下）では、顔を小さくして出す
			local yoko = KaiwaWaku.kihonOf(sumahoOf(932, 372, TOPBAR, true).input)
			falsy(yoko.kaoNashi)
			truthy(yoko.kao >= P.SumahoKaoMin and yoko.kao <= math.round(yoko.moji * P.KaoBai))
			equal(KaiwaWaku.takasaOf(yoko, 0, yoko.moji, true), KaiwaWaku.takasaOf(yoko, 0, yoko.moji, false))
		end
	)

	test(
		"右上のスキップのボタンを出している間（勝利の会話）は、同じ小さい枠を戦況の帯の下・スキップとミニマップの左に置く",
		function()
			local failures = {}
			for _, size in SUMAHO do
				local label = `{size[1]}x{size[2]}`
				local sumaho = sumahoOf(size[1], size[2], TOPBAR, true)
				local input = sumaho.input
				local waku = KaiwaWaku.kihonOf(input)
				local rect = sumahoRectOf(waku)
				equal(waku.basho, "Yoko")
				equal(waku.moji, P.MojiMin)
				equal(waku.gyoMax, P.SumahoGyo)
				truthy(rect.width >= P.SumahoHabaMin)
				truthy(rect.x >= 0 and rect.y >= P.Aida)
				for _, name in
					{ "Skip", "Minimap", "Jokyo", "Gekihasu", "Hikei1", "Hikei2", "Hikei3", "Attack", "Guard" }
				do
					local buhin = sumaho.buhin[name]
					if buhin and TouchLayout.overlaps(rect, buhin, P.Aida - 1e-6) then
						table.insert(failures, `{label}: {name} に掛かる`)
					end
				end
			end
			expect(failures).toEqual({})
		end
	)

	test(
		"トップバーの空きが足りない画面と、右上に固定札のある画面は、戦況の帯の下へ置く（ミニマップに掛けない）",
		function()
			for _, bar in { 0, 36 } do
				local sumaho = sumahoOf(844, 332, bar, false)
				local waku = KaiwaWaku.kihonOf(sumaho.input)
				equal(waku.basho, "Yoko")
				falsy(TouchLayout.overlaps(sumahoRectOf(waku), sumaho.buhin.Minimap, P.Aida - 1e-6))
				falsy(TouchLayout.overlaps(sumahoRectOf(waku), sumaho.buhin.Jokyo, P.Aida - 1e-6))
			end
			-- 右上に固定札を置く画面（高さのある小さい画面）
			local fuda = sumahoOf(724, 354, TOPBAR, false)
			equal(fuda.layout.koteiFudaBasho, "TopRight")
			equal(KaiwaWaku.kihonOf(fuda.input).basho, "Yoko")
			-- 固定札が無ければ右上
			fuda.input.yokeru = nil
			equal(KaiwaWaku.kihonOf(fuda.input).basho, "Ue")
			-- トップバーの空きの右端が狭ければ、その中に収める
			local semai = sumahoOf(844, 332, TOPBAR, false)
			semai.input.topbar = { height = TOPBAR, left = 0, right = 800 }
			local waku = KaiwaWaku.kihonOf(semai.input)
			equal(waku.basho, "Ue")
			truthy(waku.x + waku.width <= 800)
		end
	)

	test(
		"トップバーの空きの高さ（0〜100）と横の範囲がどの値でも、右上の枠は空きの中からミニマップの上までに収まり、収まらなければ戦況の帯の下へ逃がす（58 の決め打ちにしない。#125 の PM判断 2026-11-12）",
		function()
			local failures = {}
			local kazu = { Ue = 0, Yoko = 0, Moto = 0 }
			for _, size in SUMAHO do
				for bar = 0, 100, 2 do
					-- 使ってよい横の範囲（左は Roblox のボタンの右、右は画面の右端か、それより狭い端末）
					for _, yoko in { { 0, size[1] }, { 120, size[1] }, { 0, size[1] - 60 }, { 0, size[1] - 200 } } do
						local sumaho = sumahoOf(size[1], size[2], bar, false)
						local input = sumaho.input
						input.topbar = { height = bar, left = yoko[1], right = yoko[2] }
						local waku = KaiwaWaku.kihonOf(input)
						local basho = waku.basho or "Moto"
						kazu[basho] += 1
						local label = `{size[1]}x{size[2]} 帯{bar} 横{yoko[1]}〜{yoko[2]} {basho}`
						if basho == "Moto" then
							continue
						end
						local rect = sumahoRectOf(waku)
						if basho == "Ue" then
							-- 画面の上端（空きの上端）より上へ出ず、使ってよい横の範囲の中で、下端はミニマップの上
							if rect.y < -bar or rect.x < yoko[1] or rect.x + rect.width > yoko[2] + 1e-6 then
								table.insert(failures, `{label}: トップバーの空きの外`)
							end
							if rect.y + rect.height > input.minimap.y - P.Aida + 1e-6 then
								table.insert(failures, `{label}: ミニマップに届く`)
							end
						elseif rect.y < P.Aida then
							-- 戦況の帯の下の枠は、安全な範囲の中（トップバーの空きを使わない）
							table.insert(failures, `{label}: 安全な範囲の外`)
						end
						for _, name in { "Jokyo", "Minimap" } do
							if TouchLayout.overlaps(rect, sumaho.buhin[name]) then
								table.insert(failures, `{label}: {name} に掛かる`)
							end
						end
						if rect.width < P.SumahoHabaMin or rect.x < 0 or rect.x + rect.width > size[1] + 1e-6 then
							table.insert(failures, `{label}: 幅`)
						end
					end
				end
			end
			expect(failures).toEqual({})
			-- 空きが足りる値では右上、足りない値では戦況の帯の下になっている（両方を調べている）
			truthy(kazu.Ue > 0 and kazu.Yoko > 0)
			-- 右上に置ける空きの高さの下限は、667×317 で 49、740×302 で 51、844×332 で 47、932×372 で 42。それより低いと
			-- 下端がミニマップに届くので戦況の帯の下
			for _, c in { { 667, 317, 49 }, { 740, 302, 51 }, { 844, 332, 47 }, { 932, 372, 42 } } do
				equal(KaiwaWaku.kihonOf(sumahoOf(c[1], c[2], c[3], false).input).basho, "Ue")
				equal(KaiwaWaku.kihonOf(sumahoOf(c[1], c[2], c[3] - 1, false).input).basho, "Yoko")
			end
		end
	)

	test(
		"スマホのどの大きさでも、小さい枠は戦況の帯・ミニマップ・スキップに掛からず、画面の中に収まる",
		function()
			local failures = {}
			for width = 560, 1000, 20 do
				-- 安全な範囲の高さ 260 から（端末の高さ 318 から。それより低い画面は、今までの置き方でも操作ボタンに掛かる）
				for height = 260, 470, 10 do
					for _, sukippu in { false, true } do
						local sumaho = sumahoOf(width, height, TOPBAR, sukippu)
						local waku = KaiwaWaku.kihonOf(sumaho.input)
						if waku.basho == "Ue" or waku.basho == "Yoko" then
							local rect = sumahoRectOf(waku)
							local label = `{width}x{height} {waku.basho}`
							for _, name in { "Jokyo", "Minimap", "Skip", "Attack", "Guard", "ChargeKogeki", "Ougi" } do
								local buhin = sumaho.buhin[name]
								if buhin and TouchLayout.overlaps(rect, buhin) then
									table.insert(failures, `{label}: {name} に掛かる`)
								end
							end
							if rect.x < 0 or rect.x + rect.width > width or rect.y < P.SumahoUe - TOPBAR then
								table.insert(failures, `{label}: 画面の外`)
							end
							if waku.moji < P.MojiMin or rect.width < P.SumahoHabaMin then
								table.insert(failures, `{label}: 小さすぎる`)
							end
						else
							-- 置けない画面は今までの置き方のまま
							local moto = table.clone(sumaho.input)
							moto.sumaho = nil
							expect(waku).toEqual(KaiwaWaku.kihonOf(moto))
						end
					end
				end
			end
			expect(failures).toEqual({})
		end
	)

	test(
		"勝利の会話の間（タッチの配置を出していない PC の配置の材料）も、スマホでスキップのボタンを出していれば小さい枠にする",
		function()
			-- 端末の大きさ 667×375・740×360・844×390・932×430 からトップバーを引いた安全な範囲
			for _, size in { { 667, 317 }, { 740, 302 }, { 844, 332 }, { 932, 372 } } do
				local input = pcOf(size[1], size[2])
				local skip = SmallScreen.skipOf(size[1], size[2])
				input.migiue = skip
				local moto = KaiwaWaku.kihonOf(input)
				input.sumaho = true
				local waku = KaiwaWaku.kihonOf(input)
				local rect = sumahoRectOf(waku)
				equal(waku.basho, "Yoko")
				equal(waku.moji, P.MojiMin)
				equal(waku.gyoMax, P.SumahoGyo)
				truthy(rect.width >= P.SumahoHabaMin)
				truthy(rect.width <= math.max(size[1] * P.SumahoHabaWariai, P.SumahoHabaMin) + 1e-6)
				-- 今までの枠より狭く、スキップ・ミニマップ・戦況の帯に掛からず、画面の中
				truthy(rect.width < moto.width)
				falsy(TouchLayout.overlaps(rect, skip, P.Aida - 1e-6))
				falsy(TouchLayout.overlaps(rect, input.minimap, P.Aida - 1e-6))
				falsy(TouchLayout.overlaps(rect, input.jokyo, P.Aida - 1e-6))
				truthy(rect.x >= 0 and rect.x + rect.width <= size[1] and rect.y >= P.Aida)
			end
		end
	)

	test("右上の枠は、長い名前を2行に折り返しても、ミニマップに掛からない", function()
		for _, size in SUMAHO do
			local sumaho = sumahoOf(size[1], size[2], TOPBAR, false)
			local waku = KaiwaWaku.kihonOf(sumaho.input)
			-- どの大きさでも入らない名前
			local awase = KaiwaWaku.namaeAwaseOf(waku, "Allied Commander Hayate", false, function(): number
				return 9999
			end)
			truthy(awase.namaeOri)
			equal(awase.namae, P.NamaeMin)
			local rect = KaiwaWaku.rectOf(awase, KaiwaWaku.takasaOf(awase, 0, awase.moji, false))
			falsy(TouchLayout.overlaps(rect, sumaho.buhin.Minimap))
			falsy(TouchLayout.overlaps(rect, sumaho.buhin.Jokyo))
		end
	end)

	test(
		"PC・タブレット・スマホにゲームパッドの配置（sumaho を渡さない）は、トップバーの値を渡しても今までの置き方のまま",
		function()
			local bar = { height = TOPBAR, left = 0, right = 4000 }
			local function onaji(input: KaiwaWaku.Input)
				local moto = KaiwaWaku.kihonOf(input)
				local watashi = table.clone(input)
				watashi.topbar = bar
				watashi.sumaho = false
				expect(KaiwaWaku.kihonOf(watashi)).toEqual(moto)
				equal(moto.basho, nil)
				equal(moto.gyoMax, nil)
				equal(moto.kaoNashi, nil)
			end
			onaji(pcOf(1920, 1080))
			onaji(pcOf(1179, 761))
			onaji(touchOf(1180, 820, false, true))
			-- スマホにゲームパッド（タッチの配置を出していないので、PC の配置の材料）
			onaji(pcOf(844, 332))
			-- PC 1920×1080 とタブレット 1180×820 の今までの値
			local pc = KaiwaWaku.kihonOf(pcOf(1920, 1080))
			equal(pc.x, PC_1920.x)
			equal(pc.y, PC_1920.y)
			equal(pc.width, PC_1920.width)
			equal(pc.moji, PC_1920.moji)
			equal(pc.kao, PC_1920.kao)
			equal(KaiwaWaku.takasaOf(pc, 0, pc.moji, true), PC_1920.takasa)
			local tablet = KaiwaWaku.kihonOf(touchOf(1180, 820, false, true))
			near(tablet.x, TABLET_1180.x, 0.5)
			near(tablet.y, TABLET_1180.y, 0.5)
			near(tablet.width, TABLET_1180.width, 0.5)
			equal(tablet.moji, TABLET_1180.moji)
			equal(tablet.kao, TABLET_1180.kao)
			equal(KaiwaWaku.takasaOf(tablet, 0, tablet.moji, true), TABLET_1180.takasa)
		end
	)
end)

describe(
	"KaiwaWaku.kihonOf の枠を低くする倍率（#159 の本人の決定 2026-11-24「B 枠を低く」。どのステージも共通）",
	function()
		local mae = table.clone(P)
		mae.MotoBai = 1

		test("倍率は 0.78 の 1 つだけで、ステージごとの値は無い", function()
			equal(P.MotoBai, 0.78)
			equal((Config :: any).GamenChosei, nil)
		end)

		test(
			"PC の置き方は、左上はそのまま、幅・文字・顔・余白・高さがそろって小さくなり、ミニマップには掛からない",
			function()
				for _, size in { { 1179, 761 }, { 1366, 763 }, { 1468, 688 }, { 1920, 1022 } } do
					local input = pcOf(size[1], size[2])
					local moto = KaiwaWaku.kihonOf(input, mae)
					local waku = KaiwaWaku.kihonOf(input)
					equal(waku.x, moto.x)
					equal(waku.y, moto.y)
					near(waku.width, moto.width * P.MotoBai, 1e-6)
					truthy(waku.moji < moto.moji)
					truthy(waku.moji >= P.MojiMin)
					truthy(waku.kao < moto.kao)
					truthy(waku.yohaku <= moto.yohaku)
					truthy(waku.x + waku.width <= input.minimap.x - P.Aida)
					-- 短い文の枠の高さが、2 割ほど低くなる
					local takasaMoto = KaiwaWaku.takasaOf(moto, 0, moto.moji, true, mae)
					local takasa = KaiwaWaku.takasaOf(waku, 0, waku.moji, true)
					truthy(takasa < takasaMoto)
					truthy(takasa > takasaMoto * 0.7)
					-- 本文の 1 行に MojiRetsu 文字は入る
					truthy(KaiwaWaku.honbunHabaOf(waku, true) >= waku.moji * P.MojiRetsu)
				end
			end
		)

		test(
			"小さい窓では、文字は下限より小さくならず、幅は HabaSaishou より狭くならない",
			function()
				local waku = KaiwaWaku.kihonOf(pcOf(800, 600))
				equal(waku.moji, P.MojiMin)
				truthy(waku.width >= P.HabaSaishou)
			end
		)

		test(
			"タッチの配置（左上の部品の右に置く画面）は、幅を変えずに文字だけ小さくする。文字が下限の狭い画面は、今までとまったく同じ枠",
			function()
				-- タブレット: 文字が小さくなって枠が低くなる。幅はミニマップの左まで
				local tablet = touchOf(1180, 820, false, true)
				local motoT = KaiwaWaku.kihonOf(tablet, mae)
				local imaT = KaiwaWaku.kihonOf(tablet)
				equal(imaT.x, motoT.x)
				equal(imaT.width, motoT.width)
				truthy(imaT.moji < motoT.moji)
				-- 狭い画面（文字が下限）は変わらない
				for _, c in { { 724, 354 }, { 812, 375 }, { 560, 240 } } do
					local input = touchOf(c[1], c[2], true, false)
					expect(KaiwaWaku.kihonOf(input)).toEqual(KaiwaWaku.kihonOf(input, mae))
				end
			end
		)

		test("スマホの右上の小さい枠には掛けない（今のスマホの枠のまま）", function()
			for _, size in SUMAHO do
				local sumaho = sumahoOf(size[1], size[2], TOPBAR, false)
				local waku = KaiwaWaku.kihonOf(sumaho.input)
				expect(waku).toEqual(KaiwaWaku.kihonOf(sumaho.input, mae))
				truthy(waku.basho ~= nil)
				equal(waku.moji, P.MojiMin)
			end
		end)
	end
)
