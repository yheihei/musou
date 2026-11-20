--!strict
-- 伊賀1の編集中のプレースに置いてある蔵と低い柵の位置（2026-11-20 に Studio の Edit で読んだ Stages.Iga1.Kura と
-- KariSenjo.Saku。版は Iga1Kura 2026-11-10.1・Iga1Kari 2026-11-04.1）で、置物の当たり（#129 の PM判断 2026-11-20。
-- src/shared/OkimonoAtari.luau）を作り、確認条件のうち位置だけで決まるものを確かめる。
-- 門の脇の柵と蔵を通り抜けられず、出撃地点から 11 拠点と 3 つの退避地点へ歩いて行けること。Studio の歩きの確かめの代わりにはしない
local Config = require("../../src/shared/Config")
local MichiShoheki = require("../../src/shared/MichiShoheki")
local OkimonoAtari = require("../../src/shared/OkimonoAtari")
local Iga1Kari = require("./iga1_kari")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 区画の中心（ワールドの x）。配置の構成は中心からの座標、プレースの部品はワールドの座標
local CENTER_X = 3000
-- プレースの出撃地点（2026-11-10 に伊賀の本陣の中へ移した。z = 532、x = -18・-6・6・18）
local SHUTSUGEKI = { { x = -18, z = 532 }, { x = -6, z = 532 }, { x = 6, z = 532 }, { x = 18, z = 532 } }
-- 体の半径（歩けるかを確かめるときに、当たりと範囲の縁から離す距離）
local KARADA = 1

-- 低い柵の部品（名前、長さ、中心のワールドの x・z、長さの向き）。厚さ 0.8・高さ 3、下の端は床
local SAKU: { { any } } = {
	{ "IgaHonjin-Higashi-1", 112.0, 3056.0, 520.0, "Z" },
	{ "IgaHonjin-Kita-1", 46.0, 2967.0, 464.0, "X" },
	{ "IgaHonjin-Kita-2", 46.0, 3033.0, 464.0, "X" },
	{ "IgaHonjin-Minami-1", 112.0, 3000.0, 576.0, "X" },
	{ "IgaHonjin-Nishi-1", 112.0, 2944.0, 520.0, "Z" },
	{ "Monzen-Higashi-1", 11.7, 3041.0, 264.9, "Z" },
	{ "Monzen-Higashi-2", 50.3, 3041.0, 315.9, "Z" },
	{ "Monzen-Kita-1", 82.0, 3000.0, 259.0, "X" },
	{ "Monzen-Minami-1", 31.0, 2974.5, 341.0, "X" },
	{ "Monzen-Minami-2", 31.0, 3025.5, 341.0, "X" },
	{ "Monzen-Nishi-1", 14.1, 2959.0, 266.1, "Z" },
	{ "Monzen-Nishi-2", 47.9, 2959.0, 317.1, "Z" },
	{ "Chikurin-Higashi-1", 8.2, 2741.0, 43.1, "Z" },
	{ "Chikurin-Higashi-2", 53.8, 2741.0, 94.1, "Z" },
	{ "Chikurin-Kita-1", 24.9, 2671.4, 39.0, "X" },
	{ "Chikurin-Kita-2", 37.2, 2722.4, 39.0, "X" },
	{ "Chikurin-Minami-1", 66.5, 2692.3, 121.0, "X" },
	{ "Chikurin-Nishi-1", 82.0, 2659.0, 80.0, "Z" },
	{ "Kawabe-Higashi-1", 82.0, 3341.0, 60.0, "Z" },
	{ "Kawabe-Kita-1", 37.5, 3277.7, 19.0, "X" },
	{ "Kawabe-Kita-2", 24.5, 3328.7, 19.0, "X" },
	{ "Kawabe-Minami-1", 64.3, 3308.8, 101.0, "X" },
	{ "Kawabe-Nishi-1", 69.3, 3259.0, 66.4, "Z" },
	{ "Fumoto-Higashi-1", 63.8, 3041.0, -209.1, "Z" },
	{ "Fumoto-Kita-1", 45.3, 2981.6, -241.0, "X" },
	{ "Fumoto-Kita-2", 16.7, 3032.6, -241.0, "X" },
	{ "Fumoto-Minami-1", 3.7, 2960.8, -159.0, "X" },
	{ "Fumoto-Minami-2", 58.3, 3011.8, -159.0, "X" },
	{ "Fumoto-Nishi-1", 82.0, 2959.0, -200.0, "Z" },
	{ "Gakeshita-Higashi-1", 82.0, 2761.0, -330.0, "Z" },
	{ "Gakeshita-Kita-1", 31.0, 2694.5, -371.0, "X" },
	{ "Gakeshita-Kita-2", 31.0, 2745.5, -371.0, "X" },
	{ "Gakeshita-Minami-1", 21.2, 2689.6, -289.0, "X" },
	{ "Gakeshita-Minami-2", 40.8, 2740.6, -289.0, "X" },
	{ "Gakeshita-Nishi-1", 82.0, 2679.0, -330.0, "Z" },
	{ "Kawakami-Higashi-1", 82.0, 3321.0, -330.0, "Z" },
	{ "Kawakami-Kita-1", 31.0, 3254.5, -371.0, "X" },
	{ "Kawakami-Kita-2", 31.0, 3305.5, -371.0, "X" },
	{ "Kawakami-Minami-1", 41.2, 3259.6, -289.0, "X" },
	{ "Kawakami-Minami-2", 20.8, 3310.6, -289.0, "X" },
	{ "Kawakami-Nishi-1", 82.0, 3239.0, -330.0, "Z" },
	{ "Chufuku-Higashi-1", 82.0, 3041.0, -430.0, "Z" },
	{ "Chufuku-Kita-1", 47.4, 2982.7, -471.0, "X" },
	{ "Chufuku-Kita-2", 14.6, 3033.7, -471.0, "X" },
	{ "Chufuku-Minami-1", 45.3, 2981.6, -389.0, "X" },
	{ "Chufuku-Minami-2", 16.7, 3032.6, -389.0, "X" },
	{ "Chufuku-Nishi-1", 82.0, 2959.0, -430.0, "Z" },
	{ "Gakeue-Higashi-1", 82.0, 2761.0, -550.0, "Z" },
	{ "Gakeue-Kita-1", 68.6, 2713.3, -591.0, "X" },
	{ "Gakeue-Minami-1", 31.0, 2694.5, -509.0, "X" },
	{ "Gakeue-Minami-2", 31.0, 2745.5, -509.0, "X" },
	{ "Gakeue-Nishi-1", 82.0, 2679.0, -550.0, "Z" },
	{ "Suigen-Higashi-1", 82.0, 3321.0, -550.0, "Z" },
	{ "Suigen-Kita-1", 68.6, 3286.7, -591.0, "X" },
	{ "Suigen-Minami-1", 31.0, 3254.5, -509.0, "X" },
	{ "Suigen-Minami-2", 31.0, 3305.5, -509.0, "X" },
	{ "Suigen-Nishi-1", 82.0, 3239.0, -550.0, "Z" },
	{ "FumaHonjin-Higashi-1", 75.6, 3056.0, -778.2, "Z" },
	{ "FumaHonjin-Higashi-2", 16.4, 3056.0, -712.2, "Z" },
	{ "FumaHonjin-Kita-1", 112.0, 3000.0, -816.0, "X" },
	{ "FumaHonjin-Minami-1", 33.1, 2960.5, -704.0, "X" },
	{ "FumaHonjin-Minami-2", 58.9, 3026.5, -704.0, "X" },
	{ "FumaHonjin-Nishi-1", 75.6, 2944.0, -778.2, "Z" },
	{ "FumaHonjin-Nishi-2", 16.4, 2944.0, -712.2, "Z" },
}

-- 蔵の胴（白壁 Do の中心のワールドの x・z。0.1 の丸めで読んだ値。戸は南北のどちらかを向き、胴の形は向きで変わらない）
local KURA: { { any } } = {
	{ "Monzen", 2972.5, 326.5 },
	{ "Suigen", 3307.5, -576.5 },
	{ "Chikurin", 2672.5, 106.5 },
	{ "Fumoto", 2972.5, -226.5 },
	{ "Kawabe", 3327.5, 86.5 },
	{ "IgaHonjin", 2957.5, 478.5 },
	{ "Kawakami", 3252.5, -303.5 },
	{ "Chufuku", 2972.5, -456.5 },
	{ "Gakeshita", 2747.5, -303.5 },
	{ "Gakeue", 2692.5, -576.5 },
	{ "FumaHonjin", 2957.5, -801.5 },
}

local function hakoOf(cx: number, cy: number, cz: number, sx: number, sy: number, sz: number): OkimonoAtari.Hako
	return {
		c = { x = cx, y = cy, z = cz },
		x = { x = 1, y = 0, z = 0 },
		y = { x = 0, y = 1, z = 0 },
		z = { x = 0, y = 0, z = 1 },
		h = { x = sx / 2, y = sy / 2, z = sz / 2 },
	}
end

local function hani(): MichiShoheki.TsukoHani
	local haichi = Iga1Kari.HAICHI
	local kyoten, tsunagari, shutsugeki, taihi, rakuseki = {}, {}, {}, {}, {}
	for _, item in haichi.kyoten do
		table.insert(kyoten, { id = item.id, x = item.x, z = item.z, sizeX = item.size, sizeZ = item.size })
	end
	for _, item in haichi.tsunagari do
		table.insert(tsunagari, { kyotenA = item.a, kyotenB = item.b, keiyuten = item.keiyuten })
	end
	for index, chiten in SHUTSUGEKI do
		table.insert(shutsugeki, { id = tostring(index), x = chiten.x, z = chiten.z })
	end
	for _, item in haichi.taihi do
		table.insert(taihi, { id = item.id, x = item.x, z = item.z })
	end
	for _, item in haichi.rakuseki do
		table.insert(rakuseki, { id = item.id, kyotenA = item.a, kyotenB = item.b, x = item.x, z = item.z })
	end
	return MichiShoheki.build({
		kyoten = kyoten,
		tsunagari = tsunagari,
		shutsugeki = shutsugeki,
		taihi = taihi,
		rakuseki = rakuseki,
	})
end

local HANI = hani()

local function naka(x: number, z: number): boolean
	return MichiShoheki.contains(HANI, x - CENTER_X, z, 0)
end

local function sakuBuhin(): { OkimonoAtari.Saku }
	local list: { OkimonoAtari.Saku } = {}
	for _, item in SAKU do
		local nagasa, x, z = item[2], item[3], item[4]
		table.insert(list, {
			name = item[1],
			hako = if item[5] == "X" then hakoOf(x, 1.5, z, nagasa, 3, 0.8) else hakoOf(x, 1.5, z, 0.8, 3, nagasa),
		})
	end
	return list
end

local function kyotenList(): { OkimonoAtari.Kyoten }
	local list: { OkimonoAtari.Kyoten } = {}
	for _, item in Iga1Kari.HAICHI.kyoten do
		table.insert(list, { id = item.id, x = item.x + CENTER_X, z = item.z, hx = item.size / 2, hz = item.size / 2 })
	end
	return list
end

local KEKKA = OkimonoAtari.sakuKukan(sakuBuhin(), kyotenList(), naka, Config.OkimonoAtari.Saku)
-- 口の区間で切る見える柵（#129 の PM判断 2026-11-20 11:45）
local KITTA = OkimonoAtari.kittaSaku(sakuBuhin(), KEKKA)

-- 蔵の胴の箱（腰板 12.5 × 3.4 × 14.5 と白壁 12 × 7.2 × 14 をまとめる）
local function kuraHako(): { OkimonoAtari.Hako }
	local list = {}
	for _, item in KURA do
		local x, z = item[2], item[3]
		table.insert(
			list,
			OkimonoAtari.matome({ hakoOf(x, 6.4, z, 12, 7.2, 14), hakoOf(x, 1.1, z, 12.5, 3.4, 14.5) }) :: OkimonoAtari.Hako
		)
	end
	return list
end

local function atariAll(): { OkimonoAtari.Hako }
	local list = kuraHako()
	for _, item in KEKKA.saku do
		for _, hako in item.atari do
			table.insert(list, hako)
		end
	end
	return list
end

local ATARI = atariAll()

local function kyoriOf(x: number, z: number): number
	local kyori = math.huge
	for _, hako in ATARI do
		kyori = math.min(kyori, OkimonoAtari.suiheiKyori(hako, x, z))
	end
	return kyori
end

local function kekkaOf(name: string): OkimonoAtari.SakuKekka
	for _, item in KEKKA.saku do
		if item.name == name then
			return item
		end
	end
	error(`柵 {name} が無い`)
end

local function round1(value: number): number
	return math.round(value * 10) / 10
end

test("柵の 64 部品は、どれも 11 拠点のどれかを囲む柵として読める", function()
	expect(#KEKKA.saku).toBe(64)
	local kazu: { [string]: number } = {}
	for _, item in KEKKA.saku do
		expect(item.kyoten ~= nil).toBe(true)
		-- 部品の名前の頭は拠点 ID
		expect(string.sub(item.name, 1, #(item.kyoten :: string) + 1)).toBe(`{item.kyoten}-`)
		kazu[item.kyoten :: string] = (kazu[item.kyoten :: string] or 0) + 1
	end
	local kyoten = 0
	for _ in kazu do
		kyoten += 1
	end
	expect(kyoten).toBe(11)
end)

test(
	"当たりにしないのは、伊賀の本陣の退避地点への通路 3 本が柵を横切る所だけ（柵に門が無い）",
	function()
		local nuke: { [string]: { { number } } } = {}
		for _, item in KEKKA.saku do
			for _, kukan in item.nuke do
				nuke[item.name] = nuke[item.name] or {}
				table.insert(nuke[item.name], { round1(kukan.a), round1(kukan.b) })
			end
		end
		expect(nuke).toEqual({
			-- 南の柵（z 576）: 西の角（T2 への通路）、真ん中の幅 24（T1 への通路）、東の角（T3 への通路）
			["IgaHonjin-Minami-1"] = { { 2944, 2955 }, { 2988, 3012 }, { 3045, 3056 } },
			-- 東西の柵の南の端（T3・T2 への通路）
			["IgaHonjin-Higashi-1"] = { { 565, 576 } },
			["IgaHonjin-Nishi-1"] = { { 565, 576 } },
		})
		local nukeKuchi = 0
		for _, kuchi in KEKKA.kuchi do
			if kuchi.nuke then
				nukeKuchi += 1
				expect(kuchi.kyoten).toBe("IgaHonjin")
				expect(kuchi.aki).toBe(0)
			else
				-- 門のある口は、今の門（柱の間で幅 12.7〜20）が残る
				expect(kuchi.aki >= 12).toBe(true)
			end
		end
		expect(nukeKuchi).toBe(3)
		-- 口は、13 本のつながりの両端 26 と、出撃・退避の通路
		expect(#KEKKA.kuchi).toBe(26 + 3)
	end
)

-- 出撃の間に見える柵の箱（切った柵は残した区間、ほかは元の部品）
local function mieruAll(): { OkimonoAtari.Hako }
	local kitta: { [number]: OkimonoAtari.Kitta } = {}
	for _, item in KITTA do
		kitta[item.index] = item
	end
	local list = {}
	for index, item in sakuBuhin() do
		if kitta[index] then
			for _, hako in kitta[index].mieru do
				table.insert(list, hako)
			end
		else
			table.insert(list, item.hako)
		end
	end
	return list
end

-- 箱の、長さの向き jiku の範囲（0.1 の丸め）
local function hanniOf(hako: OkimonoAtari.Hako, jiku: "X" | "Z"): { number }
	local naga = if jiku == "X" then hako.c.x else hako.c.z
	local han = math.max(hako.h.x, hako.h.z)
	return { round1(naga - han), round1(naga + han) }
end

test(
	"見える柵は、本陣の南と東西の 3 部品を 4 つに切り、口を 3 本の退避の通路に合わせる（南の真ん中・南西の角・南東の角）",
	function()
		local mieru: { [string]: { { number } } } = {}
		local oku = 0
		for _, item in KITTA do
			mieru[item.name] = {}
			local atari = kekkaOf(item.name).atari
			expect(#item.mieru).toBe(#atari)
			for index, hako in item.mieru do
				oku += 1
				table.insert(mieru[item.name], hanniOf(hako, item.jiku))
				-- 見える区間は当たりの区間と同じで、見える箱は当たりの箱の中（見える柵はすり抜けず、見えない壁も無い）
				expect(hanniOf(atari[index], item.jiku)).toEqual(hanniOf(hako, item.jiku))
				local _, _, _, yoko, atsusa = OkimonoAtari.nagateOf(hako)
				local _, _, _, atariYoko, atariAtsusa = OkimonoAtari.nagateOf(atari[index])
				expect(yoko).toBe(atariYoko)
				expect(atsusa <= atariAtsusa).toBe(true)
				-- 厚み 0.8・高さ 3・下の端は床（元の部品のまま）
				expect(round1(atsusa * 2)).toBe(0.8)
				expect(hako.c.y - hako.h.y).toBe(0)
				expect(hako.c.y + hako.h.y).toBe(3)
			end
		end
		-- 隠す元の部品は 3、置く見える部品は 4。ほかの 61 部品は切らない
		expect(#KITTA).toBe(3)
		expect(oku).toBe(4)
		expect(mieru).toEqual({
			["IgaHonjin-Minami-1"] = { { 2955, 2988 }, { 3012, 3045 } },
			["IgaHonjin-Higashi-1"] = { { 464, 565 } },
			["IgaHonjin-Nishi-1"] = { { 464, 565 } },
		})
		expect(#mieruAll()).toBe(64 - 3 + 4)

		local all = mieruAll()
		local function mieruKyori(x: number, z: number): number
			local kyori = math.huge
			for _, hako in all do
				kyori = math.min(kyori, OkimonoAtari.suiheiKyori(hako, x, z))
			end
			return kyori
		end
		-- 南の真ん中の口は幅 24（T1 の正面）。角の口は、南の柵の端 11 と東西の柵の端 11 がどちらも無く、ひと続き
		expect(round1(mieruKyori(3000, 576))).toBe(12)
		expect(round1(mieruKyori(2944, 576))).toBe(11)
		expect(round1(mieruKyori(3056, 576))).toBe(11)
		-- 北の門（幅 20）と北の角は変わらない
		expect(round1(mieruKyori(3000, 464))).toBe(10)
		expect(mieruKyori(2944, 464)).toBe(0)
		expect(mieruKyori(3056, 464)).toBe(0)

		-- 本陣の中から退避地点まで、口を通って端から端まで歩く線は、見える柵にも当たりにも触れず、通れる範囲の中
		local michi: { { any } } = {
			{ "T1", { { 3000, 520 }, { 3000, 615 } } },
			{ "T2", { { 3000, 520 }, { 2950, 570 }, { 2890, 580 } } },
			{ "T3", { { 3000, 520 }, { 3050, 570 }, { 3110, 580 } } },
		}
		for _, item in michi do
			local ten = item[2]
			local saishou = math.huge
			local nakaDa = true
			for i = 1, #ten - 1 do
				local ax, az, bx, bz = ten[i][1], ten[i][2], ten[i + 1][1], ten[i + 1][2]
				for step = 0, 200 do
					local x, z = ax + (bx - ax) * step / 200, az + (bz - az) * step / 200
					saishou = math.min(saishou, mieruKyori(x, z), kyoriOf(x, z))
					nakaDa = nakaDa and MichiShoheki.contains(HANI, x - CENTER_X, z, KARADA)
				end
			end
			expect({ item[1], saishou >= KARADA, nakaDa } :: { any }).toEqual({ item[1], true, true } :: { any })
		end
		-- 切らなければ（Config の Saku の Kiru が false）、同じ線は見える柵を横切る
		local moto = sakuBuhin()
		for _, item in michi do
			local ten = item[2]
			local yokogiru = false
			for i = 1, #ten - 1 do
				local ax, az, bx, bz = ten[i][1], ten[i][2], ten[i + 1][1], ten[i + 1][2]
				for step = 0, 200 do
					local x, z = ax + (bx - ax) * step / 200, az + (bz - az) * step / 200
					for _, saku in moto do
						yokogiru = yokogiru or OkimonoAtari.suiheiKyori(saku.hako, x, z) < 0.5
					end
				end
			end
			expect({ item[1], yokogiru } :: { any }).toEqual({ item[1], true } :: { any })
		end
	end
)

test(
	"プレースの本陣の柵 3 部品を 4 部品に置き換えて恒久の門にすると、実行時は何も切らず、当たりは今と同じ",
	function()
		-- 置き換える部品（名前、長さ、中心のワールドの x・z、長さの向き。厚さ 0.8・高さ 3・中心の高さ 1.5 は今のまま）
		local OKIKAE: { { any } } = {
			{ "IgaHonjin-Higashi-1", 101.0, 3056.0, 514.5, "Z" },
			{ "IgaHonjin-Minami-1", 33.0, 2971.5, 576.0, "X" },
			{ "IgaHonjin-Minami-2", 33.0, 3028.5, 576.0, "X" },
			{ "IgaHonjin-Nishi-1", 101.0, 2944.0, 514.5, "Z" },
		}
		local list: { OkimonoAtari.Saku } = {}
		for _, item in sakuBuhin() do
			if
				item.name ~= "IgaHonjin-Higashi-1"
				and item.name ~= "IgaHonjin-Minami-1"
				and item.name ~= "IgaHonjin-Nishi-1"
			then
				table.insert(list, item)
			end
		end
		expect(#list).toBe(61)
		for _, item in OKIKAE do
			local nagasa, x, z = item[2], item[3], item[4]
			table.insert(list, {
				name = item[1],
				hako = if item[5] == "X" then hakoOf(x, 1.5, z, nagasa, 3, 0.8) else hakoOf(x, 1.5, z, 0.8, 3, nagasa),
			})
		end
		expect(#list).toBe(65)
		local kekka = OkimonoAtari.sakuKukan(list, kyotenList(), naka, Config.OkimonoAtari.Saku)
		-- 当たりにしない区間は無く、見える柵も切らない（元の部品をそのまま見せる）
		for _, item in kekka.saku do
			expect({ item.name, #item.nuke, #item.atari } :: { any }).toEqual({ item.name, 0, 1 } :: { any })
		end
		expect(OkimonoAtari.kittaSaku(list, kekka)).toEqual({})
		-- 本陣の退避の通路の 3 つの口は、門のある口になる（真ん中は幅 24、角は 11 + 11）
		local aki = {}
		for _, kuchi in kekka.kuchi do
			expect(kuchi.nuke).toBe(false)
			if kuchi.kyoten == "IgaHonjin" and kuchi.kara.z > 500 then
				table.insert(aki, round1(kuchi.aki))
			end
		end
		table.sort(aki)
		expect(aki).toEqual({ 22, 22, 24 })
		expect(#kekka.kuchi).toBe(#KEKKA.kuchi)
		-- 当たりの箱は、今（実行時に切る）と同じ並び（歩ける所も同じ）
		local function narabi(saku: { OkimonoAtari.SakuKekka }): { string }
			local out = {}
			for _, item in saku do
				for _, hako in item.atari do
					table.insert(
						out,
						`{round1(hako.c.x)},{round1(hako.c.y)},{round1(hako.c.z)},{round1(hako.h.x)},{round1(hako.h.y)},{round1(
							hako.h.z
						)}`
					)
				end
			end
			table.sort(out)
			return out
		end
		expect(narabi(kekka.saku)).toEqual(narabi(KEKKA.saku))
	end
)

test(
	"当たりは蔵 11 と柵 65（切った柵は本陣の南が 2 つ）で、厚みは下限、高さは見える柵のまま",
	function()
		local saku = 0
		for _, item in KEKKA.saku do
			saku += #item.atari
			for _, hako in item.atari do
				local _, _, _, _, atsusa = OkimonoAtari.nagateOf(hako)
				expect(atsusa * 2).toBe(Config.OkimonoAtari.Saku.AtsusaMin)
				expect(hako.c.y - hako.h.y).toBe(0)
				expect(hako.c.y + hako.h.y).toBe(3)
			end
		end
		expect(saku).toBe(65)
		expect(#kekkaOf("IgaHonjin-Minami-1").atari).toBe(2)
		expect(#kekkaOf("IgaHonjin-Higashi-1").atari).toBe(1)
		expect(#kekkaOf("IgaHonjin-Nishi-1").atari).toBe(1)
		expect(#kuraHako()).toBe(11)
		expect(#ATARI).toBe(76)
	end
)

test("門の脇の柵（道の障壁の口の中に残る柵）と蔵の中は、当たりの中", function()
	-- 門前の南の門（x 2990〜3010）の脇。道の障壁の口は x 2980〜3020
	expect(naka(2985, 343.5) and naka(2985, 338.5)).toBe(true)
	expect(kyoriOf(2985, 341)).toBe(0)
	expect(kyoriOf(3015, 341)).toBe(0)
	-- 門の中は当たりが無い（門の幅 20 から、両脇の当たりまで）
	expect(round1(kyoriOf(3000, 341))).toBe(10)
	-- 風魔の本陣の南の門の脇、中腹の北の門の脇
	expect(kyoriOf(2972, -704)).toBe(0)
	expect(kyoriOf(3001, -471)).toBe(0)
	-- 蔵の胴の中と、胴の壁のすぐ外
	for _, item in KURA do
		expect(kyoriOf(item[2], item[3])).toBe(0)
		expect(kyoriOf(item[2] + 6.2, item[3])).toBe(0)
	end
	-- 退避地点 T1 への通路（本陣の南の柵の真ん中）は当たりが無い
	expect(round1(kyoriOf(3000, 576))).toBe(12)
end)

test(
	"蔵の周りは歩ける（胴と柵の当たりの間が体の幅より広い）し、出撃地点・拠点の中心・退避地点は当たりから離れている",
	function()
		local kura = kuraHako()
		for index, hako in kura do
			local chikai = math.huge
			for _, item in KEKKA.saku do
				for _, saku in item.atari do
					-- 柵の当たりの真ん中の線から胴までの距離（柵は胴の辺と平行）
					local jiku, naga, han, yoko, atsusa = OkimonoAtari.nagateOf(saku)
					for step = 0, 20 do
						local t = naga - han + han * 2 * step / 20
						local x, z = if jiku == "X" then t else yoko, if jiku == "X" then yoko else t
						chikai = math.min(chikai, OkimonoAtari.suiheiKyori(hako, x, z) - atsusa)
					end
				end
			end
			-- 2026-11-11 の #184 の計測（蔵の壁と柵のすき間は約 6〜7）と同じ
			expect({ KURA[index][1], chikai > 6 and chikai < 7.5 } :: { any }).toEqual(
				{ KURA[index][1], true } :: { any }
			)
		end
		local ten: { { any } } = {}
		for index, chiten in SHUTSUGEKI do
			table.insert(ten, { `Shutsugeki{index}`, chiten.x + CENTER_X, chiten.z })
		end
		for _, item in Iga1Kari.HAICHI.kyoten do
			table.insert(ten, { item.id, item.x + CENTER_X, item.z })
		end
		for _, item in Iga1Kari.HAICHI.taihi do
			table.insert(ten, { item.id, item.x + CENTER_X, item.z })
		end
		expect(#ten).toBe(4 + 11 + 3)
		for _, item in ten do
			expect({ item[1], kyoriOf(item[2], item[3]) > 20 } :: { any }).toEqual({ item[1], true } :: { any })
		end
	end
)

test(
	"当たりを置いても、出撃地点から 11 拠点の中心と 3 つの退避地点へ歩いて行ける（当たりと範囲の縁から体の半径だけ離れて）",
	function()
		-- 2 スタッドの格子で、通れる範囲の中を出撃地点から塗り広げる
		local KOSHI = 2
		local function arukeru(x: number, z: number): boolean
			return MichiShoheki.contains(HANI, x - CENTER_X, z, KARADA) and kyoriOf(x, z) >= KARADA
		end
		-- mita は確かめたマス、tsuita は歩いて着いたマス
		local mita: { [string]: boolean } = {}
		local tsuita: { [string]: boolean } = {}
		local function keyOf(x: number, z: number): string
			return `{x},{z}`
		end
		local machi = { { SHUTSUGEKI[1].x + CENTER_X, SHUTSUGEKI[1].z } }
		mita[keyOf(machi[1][1], machi[1][2])] = true
		tsuita[keyOf(machi[1][1], machi[1][2])] = true
		expect(arukeru(machi[1][1], machi[1][2])).toBe(true)
		local atama = 1
		while atama <= #machi do
			local x, z = machi[atama][1], machi[atama][2]
			atama += 1
			for _, d in { { KOSHI, 0 }, { -KOSHI, 0 }, { 0, KOSHI }, { 0, -KOSHI } } do
				local nx, nz = x + d[1], z + d[2]
				local key = keyOf(nx, nz)
				if not mita[key] then
					mita[key] = true
					if arukeru(nx, nz) then
						tsuita[key] = true
						table.insert(machi, { nx, nz })
					end
				end
			end
		end
		-- 点を囲む格子のマスのどれかに着いたか（格子に乗らない地点は、隣のマスで確かめる）
		local function todoita(x: number, z: number): boolean
			local x0, z0 = x - x % KOSHI, z - z % KOSHI
			for _, dx in { 0, KOSHI } do
				for _, dz in { 0, KOSHI } do
					local gx, gz = x0 + dx, z0 + dz
					if math.abs(gx - x) < KOSHI and math.abs(gz - z) < KOSHI and tsuita[keyOf(gx, gz)] then
						return true
					end
				end
			end
			return false
		end
		local todoku: { [string]: boolean } = {}
		local kitai: { [string]: boolean } = {}
		for _, item in Iga1Kari.HAICHI.kyoten do
			todoku[item.id] = todoita(item.x + CENTER_X, item.z)
			kitai[item.id] = true
		end
		for _, item in Iga1Kari.HAICHI.taihi do
			todoku[item.id] = todoita(item.x + CENTER_X, item.z)
			kitai[item.id] = true
		end
		expect(todoku).toEqual(kitai)
		-- 蔵と柵の間（門前の蔵の西と南）も歩ける
		expect(todoita(2962, 326)).toBe(true)
		expect(todoita(2972, 338)).toBe(true)
		-- 門の脇の柵の上と蔵の中には入れない
		expect(todoita(2984, 340)).toBe(false)
		expect(todoita(2972, 326)).toBe(false)

		-- 比べる: 本陣の柵をそのまま全部当たりにすると、退避地点へ行けなくなる
		local zenbu = kuraHako()
		for _, item in sakuBuhin() do
			table.insert(zenbu, item.hako)
		end
		local function fusagu(x: number, z: number): boolean
			for _, hako in zenbu do
				if OkimonoAtari.suiheiKyori(hako, x, z) < KARADA then
					return true
				end
			end
			return false
		end
		-- 本陣の中から T1（南の外）へまっすぐ南へ歩く線は、柵の当たりに止まる
		local tomaru = false
		for z = 540, 610, 0.5 do
			tomaru = tomaru or fusagu(3000, z)
		end
		expect(tomaru).toBe(true)
		local tomaranai = true
		for z = 540, 610, 0.5 do
			tomaranai = tomaranai and kyoriOf(3000, z) >= KARADA
		end
		expect(tomaranai).toBe(true)
	end
)
