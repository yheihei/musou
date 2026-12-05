--!strict
-- 段で燃え広がる城の炎の表（#348）。段ごとの燃える場所が表から決まること、場所が城の建物の上にあること、炎と明かりの数が
-- 置いてある城と合わせて上限の内にあることを確かめる。

local Config = require("./Config")
local Dankai = require("./Dankai")
local Haichi = require("./Haichi")
local Iga3Shiro = require("./Iga3Shiro")
local Keshiki = require("./Keshiki")
local ShiroEnjo = require("./ShiroEnjo")
local ShiroHonoo = require("./ShiroHonoo")
local ShiroHyo = require("./ShiroHyo")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function teigiOf(stageId: string): (ShiroEnjo.Teigi, Dankai.Teigi)
	local stage = Stages.get(stageId)
	assert(stage, `{stageId} のステージが無い`)
	local teigi = ShiroEnjo.of(stage.kukaku)
	local dankai = Dankai.get(stageId)
	assert(teigi and dankai, `{stageId} の燃える城の表か段の表が無い`)
	return teigi, dankai
end

local function idsOf(list: { any }): { string }
	local result = {}
	for _, row in list do
		table.insert(result, row.id)
	end
	table.sort(result)
	return result
end

type Hako = { x0: number, x1: number, z0: number, z1: number, ue: number }

-- 置いてある城の部品の並びから、まとまりごとの水平の箱と上の端
local function tatemonoOf(stageId: string): ({ [string]: Hako }, { buhin: number, akari: number, honoo: number })
	local hyo = ShiroHyo.get(Stages.shiroOf(stageId))
	assert(hyo, `{stageId} の城の部品の表が無い`)
	local kosei = hyo.koseiOf(Haichi.definitions[stageId])
	assert(kosei, `{stageId} の配置の構成が読めない`)
	local list = hyo.buhinOf(kosei)
	local result: { [string]: Hako } = {}
	for _, buhin in list do
		local x0, x1, z0, z1 = Iga3Shiro.hakoOf(buhin)
		local _, ue = hyo.takasaOf(buhin)
		local hako = result[buhin.group]
		if not hako then
			result[buhin.group] = { x0 = x0, x1 = x1, z0 = z0, z1 = z1, ue = ue }
		else
			hako.x0, hako.x1 = math.min(hako.x0, x0), math.max(hako.x1, x1)
			hako.z0, hako.z1 = math.min(hako.z0, z0), math.max(hako.z1, z1)
			hako.ue = math.max(hako.ue, ue)
		end
	end
	return result, Iga3Shiro.kazuOf(list) :: any
end

test(
	"表に誤りが無い。表のある区画は伊賀3 だけ（伊賀2 の城は、置いてある炎のまま）",
	function()
		expect(ShiroEnjo.check()).toEqual({})
		expect(ShiroEnjo.kukakuList()).toEqual({ "Iga3" })
		expect(ShiroEnjo.of("Iga1")).toBe(nil)
		expect(ShiroEnjo.of("Iga2Shin")).toBe(nil)
		expect(ShiroEnjo.of("Test")).toBe(nil)
		expect(ShiroEnjo.of(nil)).toBe(nil)
		expect(ShiroEnjo.of(3)).toBe(nil)
		local teigi = teigiOf("Iga3")
		expect(teigi.stage).toBe("Iga3")
	end
)

test(
	"伊賀3 は段が進むほど燃え広がる。段ごとの燃える場所（行と建物）は表から決まる",
	function()
		local teigi, dankai = teigiOf("Iga3")
		-- 段の並び（奥曲輪を足した 7 段。#340）
		expect(idsOf(dankai.dan)).toEqual(idsOf({
			{ id = "Kaisen" },
			{ id = "Kishu" },
			{ id = "Kojo" },
			{ id = "Sannomaru" },
			{ id = "Okukuruwa" },
			{ id = "Ninomaru" },
			{ id = "Honmaru" },
		}))
		-- 段ごとに、新しく出る行と消える行
		local deru: { [string]: { string } } = {
			Kaisen = {},
			Kishu = {},
			-- 3 段: 城の中から細い煙 3 本と、水門の櫓と壁の小さな火
			Kojo = { "KojoKemuriNishi", "KojoKemuriHigashi", "KojoKemuriOku", "KojoSuiMonYagura", "KojoSuiMonKabe" },
			-- 4 段: 門の脇の土煙 3 つと、搦手門・大手門の櫓の火
			Sannomaru = {
				"MonTsuchiKaramete",
				"MonTsuchiOte",
				"MonTsuchiSui",
				"SannomaruKarameteYagura",
				"SannomaruOteYagura",
			},
			-- 5 段: 外の線の隅櫓・城壁・三の丸の郭の壁
			Okukuruwa = {
				"OkuSumiNishi",
				"OkuSumiHigashi",
				"OkuKabeKaramete",
				"OkuKabeSui",
				"OkuKuruwaNishi",
				"OkuKuruwaHigashi",
			},
			-- 6 段: 二の丸門の櫓と壁、二の丸の線の隅櫓
			Ninomaru = { "NinoMonYagura", "NinoKabeNishi", "NinoKabeHigashi", "NinoSumiNishi", "NinoSumiHigashi" },
			-- 7 段: 天守炎上と、本丸門の櫓・本丸の郭の壁
			Honmaru = {
				"TenshuMune",
				"TenshuYonju",
				"TenshuSanju",
				"TenshuNiju",
				"HonmaruMonYagura",
				"HonmaruKuruwaNishi",
			},
		}
		local kieru: { [string]: { string } } = {
			Okukuruwa = { "MonTsuchiKaramete", "MonTsuchiOte", "MonTsuchiSui" },
			Ninomaru = { "KojoKemuriNishi", "KojoKemuriHigashi" },
			Honmaru = { "KojoKemuriOku" },
		}
		local ima: { [string]: boolean } = {}
		local maeHonoo = 0
		for bango, dan in dankai.dan do
			for _, id in kieru[dan.id] or {} do
				expect(ima[id]).toBe(true)
				ima[id] = nil
			end
			for _, id in deru[dan.id] do
				ima[id] = true
			end
			local kitai = {}
			for id in ima do
				table.insert(kitai, id)
			end
			table.sort(kitai)
			expect(idsOf(ShiroEnjo.hiOf(teigi, bango))).toEqual(kitai)
			-- 炎の数は、段が進んでも減らない
			local kazu = ShiroEnjo.kazuOf(teigi, bango)
			expect(kazu.honoo >= maeHonoo).toBe(true)
			maeHonoo = kazu.honoo
		end
		-- 表の行は、どれかの段で出る（上の一覧と同じ数）
		local kazu = 0
		for _, list in deru do
			kazu += #list
		end
		expect(#teigi.hi).toBe(kazu)
		-- 1・2 段は何も燃えていない（攻められる前の城）。3 段は煙が主で、炎は小さい 2 つだけ
		expect(ShiroEnjo.kazuOf(teigi, 1)).toEqual({ hi = 0, honoo = 0, akari = 0, kemuri = 0, kata = 0, ya = 0 })
		expect(ShiroEnjo.kazuOf(teigi, 2)).toEqual({ hi = 0, honoo = 0, akari = 0, kemuri = 0, kata = 0, ya = 0 })
		local kojo = ShiroEnjo.kazuOf(teigi, 3)
		expect(kojo.honoo).toBe(2)
		expect(kojo.kemuri).toBe(3)
		for _, row in ShiroEnjo.hiOf(teigi, 3) do
			if row.kemuri then
				-- 昼の煙は白い
				expect(row.kemuri.shurui).toBe("Shiro")
			end
			if row.honoo then
				expect(row.honoo <= 2).toBe(true)
			end
		end
		-- 段の外の番号
		expect(#ShiroEnjo.hiOf(teigi, 0)).toBe(0)
		expect(idsOf(ShiroEnjo.hiOf(teigi, 99))).toEqual(idsOf(ShiroEnjo.hiOf(teigi, #dankai.dan)))
	end
)

test(
	"本丸の段で天守が炎上する。本陣から見える高さに、照り返しと炎の形つきの大きな炎が 3 つ（低い画質でも炎に見える）",
	function()
		local teigi, dankai = teigiOf("Iga3")
		local saigo = #dankai.dan
		expect(dankai.dan[saigo].id).toBe("Honmaru")
		local function tenshuNo(bango: number): { ShiroEnjo.Hi }
			local result = {}
			for _, row in ShiroEnjo.hiOf(teigi, bango) do
				if row.tatemono == "Tenshu" then
					table.insert(result, row)
				end
			end
			return result
		end
		-- 本丸の段の前には、天守は燃えていない
		for bango = 1, saigo - 1 do
			expect(#tenshuNo(bango)).toBe(0)
		end
		local list = tenshuNo(saigo)
		expect(#list).toBe(4)
		local ookii = 0
		local ichiban = 0
		for _, row in list do
			assert(row.honoo, "天守の行に炎が無い")
			ichiban = math.max(ichiban, row.honoo)
			-- 本陣の 1 番・2 番の出撃地点から見えるのは、高さ 50〜69 より上（Iga3Shiro.luau の「天守の見え方」）
			if row.y >= 68 then
				expect(row.akari).toBe(true)
				assert(row.kata, "本陣から見える天守の炎に、炎の形の光る部品が無い")
				-- 約 860 スタッド先から見るので、伊賀2 の天守の舌（高さ 11〜14・太さ 2〜2.4）より大きい
				expect(row.kata.takasa >= 18 and row.kata.futosa >= 3.6).toBe(true)
				expect(row.honoo >= 5).toBe(true)
				ookii += 1
			end
		end
		expect(ookii).toBe(3)
		-- いちばん大きい炎（棟）は、伊賀2 の天守のいちばん大きい炎（7）より大きい。舌の広がりは一番上の屋根の幅（25）の内
		expect(ichiban).toBe(9)
		for _, row in list do
			if row.kata then
				local hirogari = 0
				for _, shita in ShiroHonoo.shitaOf(row.kata.takasa, row.kata.futosa) do
					hirogari = math.max(hirogari, math.abs(shita.dx) + shita.futosa / 2)
				end
				expect(hirogari * 2 <= 25).toBe(true)
			end
		end
		-- 天守の炎の根もとは、南（本陣の側）の面か棟。天守の中心より南
		local hako = tatemonoOf("Iga3").Tenshu
		for _, row in list do
			expect(row.z >= (hako.z0 + hako.z1) / 2).toBe(true)
		end
	end
)

test(
	"今の段の番号は、読めない値では前のまま（勝った後も燃え続ける）。新しい戦闘の最初の段で 1 に戻る",
	function()
		local teigi, dankai = teigiOf("Iga3")
		for index, dan in dankai.dan do
			expect(ShiroEnjo.danBangoOf(teigi, dan.id)).toBe(index)
			expect(ShiroEnjo.bangoOf(teigi, dan.id, 0)).toBe(index)
		end
		expect(ShiroEnjo.danBangoOf(teigi, "Nai")).toBe(nil)
		local saigo = #dankai.dan
		-- 全部の段が済んだ後（空の文字列）・並びに無い ID・文字列でない値
		expect(ShiroEnjo.bangoOf(teigi, "", saigo)).toBe(saigo)
		expect(ShiroEnjo.bangoOf(teigi, "Nai", 4)).toBe(4)
		expect(ShiroEnjo.bangoOf(teigi, nil, 4)).toBe(4)
		expect(ShiroEnjo.bangoOf(teigi, 5, 4)).toBe(4)
		expect(ShiroEnjo.bangoOf(teigi, "", 0)).toBe(0)
		-- やり直し・次の出撃
		expect(ShiroEnjo.bangoOf(teigi, dankai.dan[1].id, saigo)).toBe(1)
		-- 出ているか: 出る段から、消える段の前まで
		expect(ShiroEnjo.deteiruKa(teigi, "Kojo", nil, 2)).toBe(false)
		expect(ShiroEnjo.deteiruKa(teigi, "Kojo", nil, 3)).toBe(true)
		expect(ShiroEnjo.deteiruKa(teigi, "Kojo", nil, 7)).toBe(true)
		expect(ShiroEnjo.deteiruKa(teigi, "Sannomaru", "Okukuruwa", 4)).toBe(true)
		expect(ShiroEnjo.deteiruKa(teigi, "Sannomaru", "Okukuruwa", 5)).toBe(false)
		expect(ShiroEnjo.deteiruKa(teigi, "Nai", nil, 7)).toBe(false)
	end
)

test(
	"火の場所は、行の建物（置いてある城のまとまり）の箱の中で、上の端より上に浮かない。低い所の火は拠点と門の口にかからない",
	function()
		local teigi = teigiOf("Iga3")
		local tatemono = tatemonoOf("Iga3")
		local mejirushi = Haichi.definitions.Iga3.shikenMejirushi
		assert(mejirushi, "伊賀3 の配置の目印が無い")
		for _, row in teigi.hi do
			local hako = tatemono[row.tatemono]
			assert(hako, `{row.id} の建物 {row.tatemono} が、城の部品の並びに無い`)
			expect(row.x >= hako.x0 - 1 and row.x <= hako.x1 + 1).toBe(true)
			expect(row.z >= hako.z0 - 1 and row.z <= hako.z1 + 1).toBe(true)
			expect(row.y >= 0 and row.y <= hako.ue + 1).toBe(true)
			-- 炎は建物の上のほう（壁・櫓の上の端から 3 以内か、天守の重の上）。足もとの高さの火は土煙だけ
			if row.honoo then
				expect(row.y >= 20).toBe(true)
				if row.tatemono ~= "Tenshu" then
					expect(hako.ue - row.y <= 3).toBe(true)
				end
			end
			if row.y < 20 then
				assert(row.kemuri, `{row.id} は低い所にあるのに煙でない`)
				expect(row.kemuri.shurui).toBe("Tsuchi")
				for _, kyoten in mejirushi.kyoten :: { [string]: any } do
					local naka = math.abs(row.x - kyoten.x) <= kyoten.sizeX / 2
						and math.abs(row.z - kyoten.z) <= kyoten.sizeZ / 2
					expect(naka).toBe(false)
				end
				for _, mon in mejirushi.mon :: { any } do
					-- 門の口（道の通る幅）の中には置かない。口の脇の袖の所
					local kuchi = math.abs(row.x - mon.x) <= mon.haba / 2 + 2 and math.abs(row.z - mon.z) <= 12
					expect(kuchi).toBe(false)
				end
			end
		end
		-- 大手門の火と煙は、本陣から天守への見通し（大手門の櫓の東を抜ける。北から東へ 6〜9 度）の西
		for _, row in teigi.hi do
			if row.tatemono == "YaguramonOteMon" then
				expect(row.x < 0).toBe(true)
			end
		end
	end
)

test(
	"炎と明かりの数は、置いてある城の篝火・石灯籠と合わせて、どの段でも上限の内（炎 49・明かりは城の表の上限）",
	function()
		local teigi, dankai = teigiOf("Iga3")
		local _, oita = tatemonoOf("Iga3")
		expect(ShiroEnjo.HONOO_MAX).toBe(49)
		expect(ShiroEnjo.HONOO_MAX <= Iga3Shiro.HONOO_MAX).toBe(true)
		local saidai = { honoo = 0, akari = 0, kata = 0 }
		for bango = 1, #dankai.dan do
			local kazu = ShiroEnjo.kazuOf(teigi, bango)
			saidai.honoo = math.max(saidai.honoo, kazu.honoo)
			saidai.akari = math.max(saidai.akari, kazu.akari)
			saidai.kata = math.max(saidai.kata, kazu.kata)
			expect(oita.honoo + kazu.honoo <= ShiroEnjo.HONOO_MAX).toBe(true)
			expect(oita.akari + kazu.akari <= Iga3Shiro.AKARI_MAX).toBe(true)
			expect(kazu.kata <= ShiroEnjo.KATA_MAX).toBe(true)
			-- 照り返しは炎のある行にだけ付く
			expect(kazu.akari <= kazu.honoo).toBe(true)
		end
		-- 最後の段がいちばん多い
		local saigo = ShiroEnjo.kazuOf(teigi, #dankai.dan)
		expect(saigo.honoo).toBe(saidai.honoo)
		expect(saigo.akari).toBe(saidai.akari)
		expect(saigo.honoo >= 15).toBe(true)
	end
)

test(
	"煙は昼に白く、燃える建物は黒い。火矢は門の櫓の上を越え、城壁より高い所で消える",
	function()
		local teigi, dankai = teigiOf("Iga3")
		local shiro, kuro, tsuchi = ShiroEnjo.KEMURI.Shiro, ShiroEnjo.KEMURI.Kuro, ShiroEnjo.KEMURI.Tsuchi
		assert(shiro.iro and tsuchi.iro, "白い煙と土煙に色が無い")
		-- 白い煙は白に近い（どの成分も 220 以上）。黒い煙は色を渡さない（伊賀2 と同じ作り）
		for _, value in shiro.iro do
			expect(value >= 220).toBe(true)
		end
		expect(kuro.iro).toBe(nil)
		expect(next(kuro :: any)).toBe(nil)
		-- 土煙は土の色（赤 > 緑 > 青）で、すぐ消える
		expect(tsuchi.iro[1] > tsuchi.iro[2] and tsuchi.iro[2] > tsuchi.iro[3]).toBe(true)
		assert(tsuchi.jumyo, "土煙に寿命が無い")
		expect(tsuchi.jumyo[2] <= 6).toBe(true)
		-- 火矢は 3 段（攻城）から最後まで飛ぶ
		expect(#teigi.ya >= 2).toBe(true)
		expect(#ShiroEnjo.yaOf(teigi, 2)).toBe(0)
		expect(#ShiroEnjo.yaOf(teigi, 3)).toBe(#teigi.ya)
		expect(#ShiroEnjo.yaOf(teigi, #dankai.dan)).toBe(#teigi.ya)
		local tatemono = tatemonoOf("Iga3")
		local yagura = tatemono.YaguramonOteMon.ue
		local kabe = tatemono.KabeOteMon.ue
		local t = teigi.yaTsukuri
		for _, row in teigi.ya do
			local dx, dy, dz = ShiroEnjo.yaMukiOf(row)
			expect(dx * dx + dy * dy + dz * dz).toBeNear(1, 1e-9)
			-- 城（北）へ向けて撃つ。区画の外へは出ない向き（西から撃つ矢は東へ、東から撃つ矢は西へ）
			expect(dz < 0).toBe(true)
			expect(dx * row.x < 0).toBe(true)
			-- 遅い矢でも弧の頂は門の櫓の上、速くて長く飛ぶ矢でも、消える所は城壁より高い
			local osoi = t.hayasa[1] * dy
			expect(row.y + osoi * osoi / (2 * t.ochiru) > yagura + 3).toBe(true)
			for _, hayasa in t.hayasa do
				for _, jumyo in t.jumyo do
					local takasa = row.y + hayasa * dy * jumyo - t.ochiru * jumyo * jumyo / 2
					expect(takasa > kabe).toBe(true)
				end
			end
		end
		expect(t.rate > 0 and t.rate <= 2).toBe(true)
	end
)

test(
	"窓口の読み出しは、段で出ている行の ID と数。表の無い区画と段の無い間は nil",
	function()
		local stage = Stages.get("Iga3")
		assert(stage, "伊賀3 のステージが無い")
		expect(ShiroEnjo.dumpOf(stage.kukaku, "")).toBe(nil)
		expect(ShiroEnjo.dumpOf(stage.kukaku, nil)).toBe(nil)
		expect(ShiroEnjo.dumpOf("Iga1", "Kojo")).toBe(nil)
		local kaisen = ShiroEnjo.dumpOf(stage.kukaku, "Kaisen")
		assert(kaisen, "開戦の段の読み出しが無い")
		expect(kaisen).toEqual({ bango = 1, hi = {}, ya = {}, honoo = 0, akari = 0, kemuri = 0 })
		local kojo = ShiroEnjo.dumpOf(stage.kukaku, "Kojo")
		assert(kojo, "攻城の段の読み出しが無い")
		expect(kojo.bango).toBe(3)
		expect(kojo.hi).toEqual({
			"KojoKemuriNishi",
			"KojoKemuriHigashi",
			"KojoKemuriOku",
			"KojoSuiMonYagura",
			"KojoSuiMonKabe",
		})
		expect(kojo.ya).toEqual({ "YaNishi", "YaHigashi" })
		expect(kojo.honoo).toBe(2)
		expect(kojo.akari).toBe(1)
		expect(kojo.kemuri).toBe(3)
	end
)

test(
	"炎の形の光る部品の並びと色は、伊賀2 の天守の舌と同じ（#273）。区画の炎の基準の色を渡すと、その色になる",
	function()
		expect(ShiroHonoo.KATA_NAME).toBe("HonooKata")
		local shita = ShiroHonoo.shitaOf(12, 2.2)
		expect(#shita).toBe(4)
		expect(shita[1]).toEqual({ dx = 0, dz = 0, futosa = 2.2, takasa = 12, roll = 0, color = { 255, 110, 30 } })
		expect(shita[2].dx).toBeNear(1.5 * 2.2, 1e-9)
		expect(shita[2].dz).toBeNear(0.8 * 2.2, 1e-9)
		expect(shita[2].takasa).toBeNear(12 * 0.7, 1e-9)
		expect(shita[2].roll).toBe(14)
		expect(shita[3].color).toEqual({ 255, 150, 40 })
		expect(shita[4].takasa).toBeNear(12 * 0.55, 1e-9)
		expect(ShiroHonoo.KATA_YAW).toBe(45)
		expect(ShiroHonoo.KATA_TOUMEI).toBe(0.35)
		-- 色を渡さないときの明かりは、今までの炎の明かり（伊賀1 の火と同じ色。届く距離は 14 + 12 × 大きさ、明るさ 2）
		expect(ShiroHonoo.AKARI_IRO).toEqual({ 255, 150, 70 })
		expect(ShiroHonoo.AKARI_RANGE).toBe(14)
		expect(ShiroHonoo.AKARI_RANGE_OKISA).toBe(12)
		expect(ShiroHonoo.AKARI_BRIGHTNESS).toBe(2)
		expect(ShiroHonoo.RANGE_MAX).toBe(60)
		-- 伊賀3 の区画の炎の基準（#341）の舌の色
		local honoo = Keshiki.honooOf("Iga3")
		assert(honoo, "伊賀3 の炎の基準が無い")
		local iro = ShiroHonoo.shitaOf(12, 2.2, honoo.Kata)
		for index = 1, 4 do
			expect(iro[index].color).toBe(Config.Keshiki.Iga3.Honoo.Kata[index])
			expect(iro[index].takasa).toBe(shita[index].takasa)
		end
	end
)
