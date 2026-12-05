--!strict
-- 段で燃え広がる城の炎の表（#348）。段ごとの燃える場所が表から決まること、場所が城の建物の上にあること、炎と明かりの数が
-- 置いてある城と合わせて上限の内にあることを確かめる。戦う場所からの見え方（通常のカメラの画の中の位置）は、城の部品と
-- 道の障壁の並びを持つ Iga3Shiro.spec.luau が計算する。

local Config = require("./Config")
local Dankai = require("./Dankai")
local Haichi = require("./Haichi")
local Iga3Shiro = require("./Iga3Shiro")
local Keshiki = require("./Keshiki")
local ShiroEnjo = require("./ShiroEnjo")
local ShiroHonoo = require("./ShiroHonoo")
local ShiroHyo = require("./ShiroHyo")
local Stages = require("./Stages")
local roblox = require("@lune/roblox")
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
			-- 3 段: 外の門の線のすぐ内側から細めの黒い煙の柱 3 本と、水門の櫓と壁の小さな火
			Kojo = { "KojoKemuriNishi", "KojoKemuriKaramete", "KojoKemuriOte", "KojoSuiMonYagura", "KojoSuiMonKabe" },
			-- 4 段: 門の脇の土煙 3 つ、搦手門・大手門の櫓の火、二の丸門の線の壁の火と黒い煙の柱 3 つ
			Sannomaru = {
				"MonTsuchiKaramete",
				"MonTsuchiOte",
				"MonTsuchiSui",
				"SannomaruKarameteYagura",
				"SannomaruOteYagura",
				"SannomaruNinoKabeNishi",
				"SannomaruNinoKabeNaka",
				"SannomaruNinoKabeHigashi",
			},
			-- 5 段: 奥曲輪のすぐ北の、二の丸門の線の壁の大きな火 3 つと櫓。天守から黒い煙
			Okukuruwa = {
				"OkuNinoKabeNishi",
				"OkuNinoKabeNaka",
				"OkuNinoKabeHigashi",
				"OkuNinoMonYagura",
				"TenshuKemuri",
			},
			-- 6 段: 二の丸のすぐ北の、本丸門の線の壁の大きな火 3 つと本丸の東の郭の壁。天守に小さな火
			Ninomaru = {
				"NinoHonKabeNishi",
				"NinoHonKabeNaka",
				"NinoHonKabeHigashi",
				"NinoHonKuruwaHigashi",
				"TenshuKobi",
			},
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
			-- 外の門の線のすぐ内側の煙の柱は、門が破れた段で消える（土煙と、二の丸門の線の火と煙の柱に替わる）
			Sannomaru = { "KojoKemuriNishi", "KojoKemuriKaramete", "KojoKemuriOte" },
			Okukuruwa = { "MonTsuchiKaramete", "MonTsuchiOte", "MonTsuchiSui" },
			-- 天守の煙と小さな火は、天守炎上の行に替わる
			Honmaru = { "TenshuKemuri", "TenshuKobi" },
		}
		local ima: { [string]: boolean } = {}
		local mae = { hi = 0, honoo = 0, akari = 0, kata = 0 }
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
			-- 火の行・炎・照り返し・炎の形の数は、段が進んでも減らない（煙は、土煙と白い煙が消えるので見ない）
			local kazu = ShiroEnjo.kazuOf(teigi, bango)
			expect(kazu.hi >= mae.hi).toBe(true)
			expect(kazu.honoo >= mae.honoo).toBe(true)
			expect(kazu.akari >= mae.akari).toBe(true)
			expect(kazu.kata >= mae.kata).toBe(true)
			mae = { hi = kazu.hi, honoo = kazu.honoo, akari = kazu.akari, kata = kazu.kata }
		end
		-- 表の行は、どれかの段で出る（上の一覧と同じ数）
		local kazu = 0
		for _, list in deru do
			kazu += #list
		end
		expect(#teigi.hi).toBe(kazu)
		-- 段ごとの数（#348 の PM判断 2026-12-06 で 3〜6 段の行を戦う場所から見える所へ動かした後）。4 段からは、炎の数が
		-- 段ごとに増える
		local kitaiKazu = {
			{ hi = 0, honoo = 0, akari = 0, kemuri = 0, kata = 0, ya = 0 },
			{ hi = 0, honoo = 0, akari = 0, kemuri = 0, kata = 0, ya = 0 },
			{ hi = 5, honoo = 2, akari = 1, kemuri = 4, kata = 1, ya = 2 },
			{ hi = 10, honoo = 7, akari = 2, kemuri = 7, kata = 1, ya = 2 },
			{ hi = 12, honoo = 11, akari = 4, kemuri = 6, kata = 2, ya = 2 },
			{ hi = 17, honoo = 16, akari = 6, kemuri = 8, kata = 4, ya = 2 },
			-- 7 段の火の行・炎・照り返し・炎の形の数は、動かす前と同じ（21・21・9・7）。煙は 10 → 11
			{ hi = 21, honoo = 21, akari = 9, kemuri = 11, kata = 7, ya = 2 },
		}
		for bango, kitai in kitaiKazu do
			expect(ShiroEnjo.kazuOf(teigi, bango)).toEqual(kitai)
			if bango >= 4 then
				expect(kitai.honoo > kitaiKazu[bango - 1].honoo).toBe(true)
			end
		end
		-- 3 段は煙が主で、炎は小さい 2 つだけ（火矢台の火矢が着く水門の櫓と袖の壁）。煙は、どれも細めの黒い煙の柱
		-- （#348 の PM判断 2026-12-06。Studio の画で、白い細い煙は昼の空で読めなかった）。炎の無い柱が 3 本
		local hashira = 0
		for _, row in ShiroEnjo.hiOf(teigi, 3) do
			if row.honoo then
				expect(row.honoo <= 2).toBe(true)
			else
				hashira += 1
			end
			if row.kemuri then
				expect(row.kemuri.shurui).toBe("Hashira")
				expect(row.kemuri.okisa < 1).toBe(true)
			end
		end
		expect(hashira).toBe(3)
		-- 城の煙は、どの段も黒い煙か黒い煙の柱（土煙は門の脇だけ。白い煙を使う行は無い）
		for _, row in teigi.hi do
			if row.kemuri and row.kemuri.shurui ~= "Tsuchi" then
				expect(row.kemuri.shurui == "Kuro" or row.kemuri.shurui == "Hashira").toBe(true)
			end
		end
		-- 黒い煙と煙の柱の頂（見える見積もりの終わり）は、手前の壁（27）と門の櫓の屋根（46）より 20 以上高い
		local yagura = tatemonoOf("Iga3").YaguramonNinomaruMon.ue
		for _, row in teigi.hi do
			if row.kemuri and row.kemuri.shurui ~= "Tsuchi" then
				local itadaki = ShiroEnjo.kemuriItadakiOf(row)
				assert(itadaki, `{row.id} の煙の頂が読めない`)
				expect(itadaki >= yagura + 20).toBe(true)
			end
		end
		-- 段の外の番号
		expect(#ShiroEnjo.hiOf(teigi, 0)).toBe(0)
		expect(idsOf(ShiroEnjo.hiOf(teigi, 99))).toEqual(idsOf(ShiroEnjo.hiOf(teigi, #dankai.dan)))
	end
)

-- 段の番号 bango のときに出ている、天守の行
local function tenshuNo(teigi: ShiroEnjo.Teigi, bango: number): { ShiroEnjo.Hi }
	local result = {}
	for _, row in ShiroEnjo.hiOf(teigi, bango) do
		if row.tatemono == "Tenshu" then
			table.insert(result, row)
		end
	end
	return result
end

test(
	"天守は 5 段から太い黒い煙の柱、6 段から小さな火、7 段で炎上（#348 の PM判断 2026-12-06）。煙と小さな火は、天守炎上の行に替わって消える",
	function()
		local teigi, dankai = teigiOf("Iga3")
		expect(dankai.dan[5].id).toBe("Okukuruwa")
		expect(dankai.dan[6].id).toBe("Ninomaru")
		expect(dankai.dan[7].id).toBe("Honmaru")
		-- 4 段までは、天守に何も無い
		for bango = 1, 4 do
			expect(#tenshuNo(teigi, bango)).toBe(0)
		end
		local hako = tatemonoOf("Iga3").Tenshu
		-- 5 段: 煙だけ。三重目の足もと（二重目の屋根の上。高さ 68.4）から、壁と門の屋根の上へ抜ける太い柱で、天守の
		-- 鯱（上の端 115）よりずっと上まで届く
		local go = tenshuNo(teigi, 5)
		expect(idsOf(go)).toEqual({ "TenshuKemuri" })
		local kemuri = go[1]
		expect(kemuri.honoo).toBe(nil)
		assert(kemuri.kemuri, "天守の煙の行に煙が無い")
		expect(kemuri.kemuri.shurui).toBe("Hashira")
		expect(kemuri.kemuri.okisa >= 1.8).toBe(true)
		expect(kemuri.y >= 68 and kemuri.y <= 70).toBe(true)
		local itadaki = ShiroEnjo.kemuriItadakiOf(kemuri)
		assert(itadaki, "天守の煙の頂が読めない")
		expect(itadaki > hako.ue + 100).toBe(true)
		-- 6 段: 煙に、小さな火が加わる。火は台の上（一重目の足もと。高さ 40）で、7 段の天守のどの炎よりも小さい。
		-- 低い画質でも炎に見えるよう、小さい炎の形の光る部品と照り返しを付ける
		local roku = tenshuNo(teigi, 6)
		expect(idsOf(roku)).toEqual({ "TenshuKemuri", "TenshuKobi" })
		local kobi = roku[2]
		expect(kobi.id).toBe("TenshuKobi")
		assert(kobi.honoo and kobi.kata, "天守の小さな火に炎か炎の形が無い")
		expect(kobi.akari).toBe(true)
		expect(kobi.kemuri).toBe(nil)
		expect(kobi.y >= 40 and kobi.y <= 42).toBe(true)
		-- 7 段: 天守炎上の 4 行だけ（煙と小さな火は消える）
		local nana = tenshuNo(teigi, 7)
		expect(idsOf(nana)).toEqual({ "TenshuMune", "TenshuNiju", "TenshuSanju", "TenshuYonju" })
		for _, row in nana do
			assert(row.honoo, "天守の行に炎が無い")
			expect(kobi.honoo < row.honoo).toBe(true)
			if row.kata then
				expect(kobi.kata.takasa < row.kata.takasa and kobi.kata.futosa < row.kata.futosa).toBe(true)
			end
		end
		-- 天守の行の根もとは、どの段も南（戦う側）の面か棟。天守の中心より南
		for bango = 5, 7 do
			for _, row in tenshuNo(teigi, bango) do
				expect(row.z >= (hako.z0 + hako.z1) / 2).toBe(true)
			end
		end
	end
)

test(
	"7 段（本丸）で出る行は、3〜6 段の行を動かす前と同じ（#348 の PM判断 2026-12-06 の keep。天守炎上・本丸門の櫓・本丸の郭の壁）",
	function()
		local teigi = teigiOf("Iga3")
		local honmaru = {}
		for _, row in teigi.hi do
			if row.dan == "Honmaru" then
				table.insert(honmaru, row)
			end
		end
		expect(honmaru).toEqual({
			{
				id = "TenshuMune",
				dan = "Honmaru",
				tatemono = "Tenshu",
				x = 114,
				y = 103,
				z = -408,
				honoo = 9,
				akari = true,
				kemuri = { shurui = "Kuro", okisa = 2 },
				kata = { takasa = 28, futosa = 5 },
			},
			{
				id = "TenshuYonju",
				dan = "Honmaru",
				tatemono = "Tenshu",
				x = 103,
				y = 81,
				z = -395,
				honoo = 6,
				akari = true,
				kemuri = { shurui = "Kuro", okisa = 1.5 },
				kata = { takasa = 22, futosa = 4 },
			},
			{
				id = "TenshuSanju",
				dan = "Honmaru",
				tatemono = "Tenshu",
				x = 128,
				y = 68,
				z = -391,
				honoo = 5,
				akari = true,
				kata = { takasa = 18, futosa = 3.6 },
			},
			{ id = "TenshuNiju", dan = "Honmaru", tatemono = "Tenshu", x = 97, y = 55, z = -388, honoo = 3.8 },
			{
				id = "HonmaruMonYagura",
				dan = "Honmaru",
				tatemono = "YaguramonHonmaruMon",
				x = -24,
				y = 45,
				z = -305,
				honoo = 3,
				akari = true,
				kemuri = { shurui = "Kuro", okisa = 1 },
				kata = { takasa = 12, futosa = 2.2 },
			},
			{
				id = "HonmaruKuruwaNishi",
				dan = "Honmaru",
				tatemono = "KabeKuruwaHonmaruNishi",
				x = -90,
				y = 27,
				z = -360,
				honoo = 2.4,
				kemuri = { shurui = "Kuro", okisa = 0.8 },
			},
		} :: { any })
	end
)

test(
	"本丸の段で天守が炎上する。本陣から見える高さに、照り返しと炎の形つきの大きな炎が 3 つ（低い画質でも炎に見える）",
	function()
		local teigi, dankai = teigiOf("Iga3")
		local saigo = #dankai.dan
		expect(dankai.dan[saigo].id).toBe("Honmaru")
		local list = tenshuNo(teigi, saigo)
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
			-- 炎は建物の上のほう（壁・櫓の上の端から 3 以内か、天守の重の上）。足もとの高さの火は土煙だけ。
			-- 火矢台の火矢が着く水門の櫓の火だけは、櫓の体の南の面の足もと（扉の高さ 24 の上の床。軒の下の白い壁の前。
			-- 火矢台から見える。#348 の PM判断 2026-12-06）で、口の真ん中から東西 30（体の幅の半分）の内・箱の南の端から 4 以内
			if row.honoo then
				expect(row.y >= 20).toBe(true)
				if row.id == "KojoSuiMonYagura" then
					expect(row.tatemono).toBe("YaguramonSuiMon")
					expect(row.y >= Iga3Shiro.KABE_TAKASA + 3.5 and row.y <= Iga3Shiro.KABE_TAKASA + 5).toBe(true)
					expect(math.abs(row.x - (hako.x0 + hako.x1) / 2) <= 30).toBe(true)
					expect(hako.z1 - row.z >= 2 and hako.z1 - row.z <= 4).toBe(true)
				elseif row.tatemono ~= "Tenshu" then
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
		-- 置いてある城（炎 24・明かり 44。小物 #347 で、連合の本陣と本丸の篝火の炎 4・本丸の石灯籠の明かり 2 が増えた。前は
		-- 20 と 38）と合わせた数。7 段は炎 45/49・明かり 53/66（前は 41/49・47/66。段で燃える行は変えていない）
		expect({ oita.honoo, oita.akari }).toEqual({ 24, 44 })
		expect(Iga3Shiro.AKARI_MAX).toBe(66)
		local awase = {}
		for bango = 1, #dankai.dan do
			local kazu = ShiroEnjo.kazuOf(teigi, bango)
			table.insert(awase, { oita.honoo + kazu.honoo, oita.akari + kazu.akari })
		end
		expect(awase).toEqual({ { 24, 44 }, { 24, 44 }, { 26, 45 }, { 31, 46 }, { 35, 48 }, { 40, 50 }, { 45, 53 } })
		-- 最後の段がいちばん多い
		local saigo = ShiroEnjo.kazuOf(teigi, #dankai.dan)
		expect(saigo.honoo).toBe(saidai.honoo)
		expect(saigo.akari).toBe(saidai.akari)
		expect(saigo.honoo >= 15).toBe(true)
	end
)

test(
	"白い煙・黒い煙・黒い煙の柱・土煙の作り。火矢は門の櫓の上を越え、城壁より高い所で消える",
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
		-- 黒い煙の柱（#348 の PM判断 2026-12-06）は、黒い煙より色が濃く、速く上がり、南へ流れにくく、粒が多い。
		-- いちばん濃い時が長い（Studio の画 2026-12-06 で、140〜200 先の柱が薄くて読めなかった）。
		-- 同じ大きさなら、南への流れは黒い煙の半分より短い
		local hashira = ShiroEnjo.KEMURI.Hashira
		local kitei = ShiroHonoo.KEMURI_KITEI
		assert(
			hashira.iro and hashira.hayasa and hashira.kaze and hashira.toumei and hashira.rate and hashira.tamotsu,
			"煙の柱の作りに欄が無い"
		)
		for index, value in hashira.iro do
			expect(value < kitei.iro[index] / 2).toBe(true)
		end
		expect(hashira.hayasa[1] > kitei.hayasa[2]).toBe(true)
		expect(hashira.kaze[3] < kitei.kaze[3] / 2).toBe(true)
		expect(hashira.toumei <= 0.15).toBe(true)
		expect(hashira.tamotsu >= 0.4 and hashira.tamotsu <= 0.6).toBe(true)
		expect(hashira.rate > kitei.rate and hashira.rate <= 6).toBe(true)
		expect(ShiroEnjo.KEMURI.Kuro.tamotsu).toBe(nil)
		local function mihon(shurui: string): ShiroEnjo.Hi
			return {
				id = "Mihon",
				dan = "Kojo",
				tatemono = "KabeNinomaruMon",
				x = 0,
				y = 27,
				z = -156,
				kemuri = { shurui = shurui, okisa = 1 },
			}
		end
		local kuroUe, kuroMinami = ShiroEnjo.kemuriItadakiOf(mihon("Kuro"))
		local hashiraUe, hashiraMinami = ShiroEnjo.kemuriItadakiOf(mihon("Hashira"))
		assert(kuroUe and hashiraUe, "煙の頂が読めない")
		expect(kuroUe).toBeNear(124.47, 0.01)
		expect(kuroMinami).toBeNear(114.24, 0.01)
		expect(hashiraUe).toBeNear(117.46, 0.01)
		expect(hashiraMinami).toBeNear(23.96, 0.01)
		expect(ShiroEnjo.kemuriItadakiOf({
			id = "Mihon",
			dan = "Kojo",
			tatemono = "KabeNinomaruMon",
			x = 0,
			y = 27,
			z = -156,
			honoo = 2,
		})).toBe(nil)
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
	"窓口の読み出しは、段で出ている行の ID と数、行ごとの場所と煙の頂の高さ。表の無い区画と段の無い間は nil",
	function()
		local stage = Stages.get("Iga3")
		assert(stage, "伊賀3 のステージが無い")
		expect(ShiroEnjo.dumpOf(stage.kukaku, "")).toBe(nil)
		expect(ShiroEnjo.dumpOf(stage.kukaku, nil)).toBe(nil)
		expect(ShiroEnjo.dumpOf("Iga1", "Kojo")).toBe(nil)
		local kaisen = ShiroEnjo.dumpOf(stage.kukaku, "Kaisen")
		assert(kaisen, "開戦の段の読み出しが無い")
		expect(kaisen).toEqual({ bango = 1, hi = {}, ya = {}, honoo = 0, akari = 0, kemuri = 0, kata = 0, basho = {} })
		local kojo = ShiroEnjo.dumpOf(stage.kukaku, "Kojo")
		assert(kojo, "攻城の段の読み出しが無い")
		expect(kojo.bango).toBe(3)
		expect(kojo.hi).toEqual({
			"KojoKemuriNishi",
			"KojoKemuriKaramete",
			"KojoKemuriOte",
			"KojoSuiMonYagura",
			"KojoSuiMonKabe",
		})
		expect(kojo.ya).toEqual({ "YaNishi", "YaHigashi" })
		expect(kojo.honoo).toBe(2)
		expect(kojo.akari).toBe(1)
		expect(kojo.kemuri).toBe(4)
		expect(kojo.kata).toBe(1)
		-- 行ごとの場所は表の順。原点を渡さなければ、区画の中心からの位置だけ（煙の無い行に煙の頂は無い）
		expect(#kojo.basho).toBe(5)
		expect(kojo.basho[1]).toEqual({
			id = "KojoKemuriNishi",
			dan = 3,
			x = -310,
			y = 26,
			z = 0,
			kemuriUe = 100,
			kemuriMinami = 24,
		})
		expect(kojo.basho[4]).toEqual({ id = "KojoSuiMonYagura", dan = 3, x = 236, y = 28, z = 72, honoo = 2 })
		-- 原点（区画の床の真ん中の上の面。伊賀3 の区画の中心は (0, -8000)）を渡すと、ワールド座標も付く
		local rokudan = ShiroEnjo.dumpOf(stage.kukaku, "Ninomaru", { x = 0, y = 0.5, z = -8000 })
		assert(rokudan, "二の丸の段の読み出しが無い")
		expect(rokudan.bango).toBe(6)
		expect(#rokudan.basho).toBe(#rokudan.hi)
		local mitsuketa = 0
		for index, item in rokudan.basho do
			expect(item.id).toBe(rokudan.hi[index])
			expect(item.wx).toBe(item.x)
			expect(item.wy).toBe(item.y + 0.5)
			expect(item.wz).toBe(item.z - 8000)
			if item.id == "NinoHonKabeNaka" then
				mitsuketa += 1
				expect({ item.dan, item.x, item.y, item.z, item.honoo }).toEqual({ 6, -50, 27, -306, 3 })
				expect(item.kemuriUe).toBe(117)
				expect(item.kemuriMinami).toBe(24)
			elseif item.id == "TenshuKemuri" then
				mitsuketa += 1
				expect(item.dan).toBe(5)
				expect(item.honoo).toBe(nil)
			end
		end
		expect(mitsuketa).toBe(2)
	end
)

test(
	"煙の作りの省いた欄の値は、伊賀2 の天守の炎上の黒い煙のまま（#348 で値を表へ出しただけ。伊賀2 の城の煙は変わらない）。煙の柱は表の値で付く",
	function()
		expect(ShiroHonoo.KEMURI_KITEI).toEqual({
			iro = { 62, 58, 56 },
			rate = 2.4,
			jumyo = { 10, 16 },
			hayasa = { 7, 11 },
			okisa = { 9, 44 },
			toumei = 0.45,
			kaze = { 0, 0.6, 3.2 },
			hirogari = 8,
		})
		local api: ShiroHonoo.Api = {
			Instance = roblox.Instance,
			Vector3 = roblox.Vector3,
			Vector2 = roblox.Vector2,
			CFrame = roblox.CFrame,
			Color3 = roblox.Color3,
			Enum = roblox.Enum,
			NumberRange = roblox.NumberRange,
			NumberSequence = roblox.NumberSequence,
			NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
			ColorSequence = roblox.ColorSequence,
			ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
		}
		-- 省いた時（伊賀2 の城の組み立てと、表の Kuro）。大きさ 1.5 は速さと粒の大きさに掛かる
		local part: any = roblox.Instance.new("Part")
		ShiroHonoo.kemuri(api, part, 1.5)
		local kuro = part:FindFirstChild("Kemuri")
		expect(kuro.Texture).toBe("rbxasset://textures/particles/smoke_main.dds")
		expect(kuro.Rate).toBeNear(2.4, 1e-4)
		expect({ kuro.Lifetime.Min, kuro.Lifetime.Max }).toEqual({ 10, 16 })
		expect({ kuro.Speed.Min, kuro.Speed.Max }).toEqual({ 10.5, 16.5 })
		expect(kuro.SpreadAngle.X).toBe(8)
		expect(kuro.Acceleration.X).toBe(0)
		expect(kuro.Acceleration.Y).toBeNear(0.6, 1e-4)
		expect(kuro.Acceleration.Z).toBeNear(3.2, 1e-4)
		expect({ kuro.Size.Keypoints[1].Value, kuro.Size.Keypoints[2].Value }).toEqual({ 13.5, 66 })
		expect(kuro.Transparency.Keypoints[2].Value).toBeNear(0.45, 1e-4)
		local iro = kuro.Color.Keypoints[1].Value
		expect(iro.R * 255).toBeNear(62, 0.01)
		expect(iro.G * 255).toBeNear(58, 0.01)
		expect(iro.B * 255).toBeNear(56, 0.01)
		-- 表の Kuro は何も渡さないので、上と同じ煙
		local part2: any = roblox.Instance.new("Part")
		ShiroHonoo.kemuri(api, part2, 1.5, ShiroEnjo.KEMURI.Kuro)
		local kuro2 = part2:FindFirstChild("Kemuri")
		expect({ kuro2.Speed.Min, kuro2.Speed.Max, kuro2.Lifetime.Min, kuro2.Lifetime.Max }).toEqual({
			10.5,
			16.5,
			10,
			16,
		})
		expect(kuro2.Rate).toBeNear(2.4, 1e-4)
		-- 省いた時の透明度は 3 点（出た時は透明・いちばん濃い時・消える時）。濃いままの欄（tamotsu）は無い
		expect(#kuro.Transparency.Keypoints).toBe(3)
		-- 煙の柱。透明度は 4 点で、いちばん濃い時（0.1）を寿命の 0.45 まで保つ
		local part3: any = roblox.Instance.new("Part")
		ShiroHonoo.kemuri(api, part3, 2, ShiroEnjo.KEMURI.Hashira)
		local hashira = part3:FindFirstChild("Kemuri")
		expect({ hashira.Speed.Min, hashira.Speed.Max, hashira.Lifetime.Min, hashira.Lifetime.Max }).toEqual({
			24,
			32,
			8,
			10,
		})
		expect({ hashira.Size.Keypoints[1].Value, hashira.Size.Keypoints[2].Value }).toEqual({ 28, 92 })
		expect(hashira.Rate).toBe(5)
		expect(hashira.Acceleration.Z).toBeNear(1.4, 1e-4)
		expect(hashira.Color.Keypoints[1].Value.R * 255).toBeNear(28, 0.01)
		local toumei = hashira.Transparency.Keypoints
		expect(#toumei).toBe(4)
		expect(toumei[1].Value).toBe(1)
		expect(toumei[2].Value).toBeNear(0.1, 1e-4)
		expect(toumei[3].Time).toBeNear(0.45, 1e-4)
		expect(toumei[3].Value).toBeNear(0.1, 1e-4)
		expect(toumei[4].Value).toBe(1)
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
