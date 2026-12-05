--!strict
-- 置物の見た目の形の表（#303 #304）を確かめる: 兵器・櫓・罠の表の見た目の欄が形の表から引けること、状態ごとの姿、部品の数、動かす部品の数、
-- 節の値・飛ぶ物の弧・一度きりの動きを出す変わり目・狙う先
local Config = require("./Config")
local Haichi = require("./Haichi")
local Heiki = require("./Heiki")
local Iga2ShinShiro = require("./Iga2ShinShiro")
local OkimonoMitame = require("./OkimonoMitame")
local Wana = require("./Wana")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- クライアントの描き手が Enum.Material・Part の形へ直せる名前
local MATERIAL = {
	Wood = true,
	WoodPlanks = true,
	Fabric = true,
	Metal = true,
	Slate = true,
	Neon = true,
	SmoothPlastic = true,
	Cobblestone = true,
	Plaster = true,
}
local SHAPE = { Block = true, Wedge = true, Cylinder = true, Ball = true }

-- 兵器の見た目の種類（兵器の表の欄から。表の順）
local HEIKI: { string } = {}
for _, list in Heiki.definitions do
	for _, teigi in list do
		table.insert(HEIKI, teigi.mitame)
	end
end

local function katachi(shurui: string, jotai: string): OkimonoMitame.Katachi
	local result = OkimonoMitame.katachiOf(shurui, jotai)
	assert(result, `{shurui} の {jotai} の形が無い`)
	return result
end

local function tobuKazuOf(shurui: string): number
	local teigi = OkimonoMitame.get(shurui)
	local ichido = if teigi then teigi.ichido else nil
	local tobu = if ichido then ichido.tobu else nil
	return if tobu then tobu.kazu else 0
end

-- 並びの、いちばん高い上の端といちばん低い下の端
local function takasaOf(list: { OkimonoMitame.Buhin }): (number, number)
	local shita, ue = math.huge, -math.huge
	for _, buhin in list do
		local a, b = Iga2ShinShiro.takasaOf(buhin)
		shita, ue = math.min(shita, a), math.max(ue, b)
	end
	return shita, ue
end

test(
	"兵器の表の全部の行に見た目の欄があり、形の表から 3 つの状態の姿が引ける",
	function()
		local kazu = 0
		for stageId, list in Heiki.definitions do
			for _, teigi in list do
				kazu += 1
				local mitame = OkimonoMitame.get(teigi.mitame)
				assert(
					mitame,
					`{stageId} の兵器 {teigi.id} の見た目 {tostring(teigi.mitame)} が形の表に無い`
				)
				expect(mitame.shurui).toBe(teigi.mitame)
				for _, jotai in { "Mamoru", "Hataraita", "Kowasareta" } do
					expect(#katachi(teigi.mitame, jotai).buhin > 0).toBe(true)
				end
				-- 出ていない間（Machi・Owari）は、サーバーが Model ごと消すので姿は無い
				expect(OkimonoMitame.katachiOf(teigi.mitame, "Machi")).toBe(nil)
				expect(OkimonoMitame.katachiOf(teigi.mitame, "Owari")).toBe(nil)
				-- 秒と振れ幅の行がある
				expect(Config.OkimonoMitame[teigi.mitame] ~= nil).toBe(true)
			end
		end
		expect(kazu).toBe(4)
		expect(OkimonoMitame.get("Nai")).toBe(nil)
		expect(OkimonoMitame.get(nil)).toBe(nil)
		expect(OkimonoMitame.katachiOf("Nai", "Mamoru")).toBe(nil)
		expect(OkimonoMitame.katachiOf("Shosha", nil)).toBe(nil)
		-- 描き手が見張るフォルダに、兵器のフォルダがある
		expect(table.find(OkimonoMitame.FOLDERS, Heiki.FOLDER) ~= nil).toBe(true)
	end
)

test(
	"兵器 4 種の部品の数と動かす部品の数（状態ごと。飛ぶ物を含めて 1 種 80 まで）",
	function()
		local kazu: { [string]: { number } } = {}
		for _, shurui in HEIKI do
			local mamoru, hataraita, koware =
				katachi(shurui, "Mamoru"), katachi(shurui, "Hataraita"), katachi(shurui, "Kowasareta")
			kazu[shurui] = {
				#mamoru.buhin,
				#hataraita.buhin,
				#koware.buhin,
				mamoru.ugokuKazu,
				hataraita.ugokuKazu,
				tobuKazuOf(shurui),
			}
			for _, item in { mamoru, hataraita, koware } do
				expect(#item.buhin + tobuKazuOf(shurui) <= OkimonoMitame.BUHIN_MAX).toBe(true)
			end
			-- 守っている間だけ、節を動かし続ける
			expect(mamoru.ugoku).toBe(true)
			expect(hataraita.ugoku).toBe(false)
			expect(koware.ugoku).toBe(false)
			expect(koware.ugokuKazu).toBe(0)
			expect(next(koware.fushi)).toBe(nil)
			-- 同じ引数には同じ表
			expect(OkimonoMitame.katachiOf(shurui, "Mamoru")).toBe(mamoru)
		end
		-- { 守っている, 働いた後, 壊れた, 守っている間に動かす, 働いた後に動かす（一度きりの動きの間）, 飛ぶ物 }
		expect(kazu).toEqual({
			Shosha = { 26, 26, 26, 5, 5, 0 },
			Tosekiki = { 24, 23, 24, 5, 4, 2 },
			Hiyadai = { 39, 19, 28, 2, 2, 10 },
			Seiro = { 55, 55, 30, 7, 7, 8 },
		})
	end
)

test(
	"部品は地面より上にあり、名前が重ならず、素材と形が描き手の知っている名前で、節のまとまりが節の表にある",
	function()
		for shurui, teigi in OkimonoMitame.definitions do
			for jotai in teigi.sugata do
				local item = katachi(shurui, jotai)
				local names: { [string]: boolean } = {}
				for _, buhin in item.buhin do
					local key = `{buhin.group}/{buhin.name}`
					expect(names[key]).toBe(nil)
					names[key] = true
					expect(MATERIAL[buhin.material]).toBe(true)
					expect(SHAPE[buhin.shape or "Block"]).toBe(true)
					expect(buhin.sx > 0 and buhin.sy > 0 and buhin.sz > 0).toBe(true)
					if buhin.group ~= OkimonoMitame.KARADA then
						expect(item.fushi[buhin.group] ~= nil).toBe(true)
					end
				end
				local shita = takasaOf(item.buhin)
				expect(shita > -0.6).toBe(true)
			end
		end
	end
)

test(
	"一目で種類が分かる形: 衝車の丸太・投石機の腕と錘と石・火矢台の矢と火・井楼の高い塔と兵",
	function()
		local function aru(shurui: string, jotai: string, group: string, name: string): boolean
			for _, buhin in katachi(shurui, jotai).buhin do
				if buhin.group == group and buhin.name == name then
					return true
				end
			end
			return false
		end
		expect(aru("Shosha", "Mamoru", "Maruta", "Maruta")).toBe(true)
		expect(aru("Shosha", "Mamoru", "Karada", "Yane")).toBe(true)
		expect(aru("Tosekiki", "Mamoru", "Ude", "Ude")).toBe(true)
		expect(aru("Tosekiki", "Mamoru", "Ude", "Omori")).toBe(true)
		-- 石は、働いた後の腕には無い（飛んでいった）
		expect(aru("Tosekiki", "Mamoru", "Ude", "Ishi")).toBe(true)
		expect(aru("Tosekiki", "Hataraita", "Ude", "Ishi")).toBe(false)
		-- 矢は、働いた後の棚には無い。火種は残る
		expect(aru("Hiyadai", "Mamoru", "Karada", "Ya")).toBe(true)
		expect(aru("Hiyadai", "Hataraita", "Karada", "Ya")).toBe(false)
		expect(aru("Hiyadai", "Hataraita", "Hi", "Hi")).toBe(true)
		expect(aru("Seiro", "Mamoru", "Hei1", "Do")).toBe(true)
		expect(aru("Seiro", "Mamoru", "Hei2", "Atama")).toBe(true)
		-- 井楼は高い塔（屋根の上の端が 26 より上）、ほかは頭上の帯（地面から 16）より低い体
		local _, seiro = takasaOf(katachi("Seiro", "Mamoru").buhin)
		expect(seiro > 26).toBe(true)
		-- 炎は火矢台の火種だけ
		local honoo = 0
		for _, shurui in HEIKI do
			for _, buhin in katachi(shurui, "Mamoru").buhin do
				if buhin.honoo then
					honoo += 1
					expect(shurui).toBe("Hiyadai")
				end
			end
		end
		expect(honoo).toBe(1)
	end
)

test(
	"壊れた姿は低い残骸: 光る部品と炎を残さず、暗い色で、上の端が ZANGAI_TAKASA まで",
	function()
		for _, shurui in HEIKI do
			local koware = katachi(shurui, "Kowasareta")
			expect(#koware.buhin <= OkimonoMitame.ZANGAI_MAX).toBe(true)
			local _, ue = takasaOf(koware.buhin)
			expect(ue <= OkimonoMitame.ZANGAI_TAKASA).toBe(true)
			for _, buhin in koware.buhin do
				expect(buhin.material ~= "Neon").toBe(true)
				expect(buhin.honoo).toBe(nil)
				expect(buhin.group).toBe(OkimonoMitame.KARADA)
			end
		end
		-- 決め打ち（同じ並びからは同じ残骸）
		local moto = katachi("Shosha", "Mamoru").buhin
		expect(OkimonoMitame.zangaiOf(moto)).toEqual(OkimonoMitame.zangaiOf(moto))
	end
)

test(
	"節の値: 守っている間は小さく揺れ、ほかは止まった値、一度きりの動きの間は値の並びをたどる",
	function()
		local ugoki = Config.OkimonoMitame.Tosekiki
		local ude = katachi("Tosekiki", "Mamoru").fushi.Ude
		-- 守っている間は構えの 40 度の周りで ±1.5 度
		expect(OkimonoMitame.fushiAtai(ude, ugoki, true, 0, nil)).toBe(40)
		local yon = OkimonoMitame.fushiAtai(ude, ugoki, true, ugoki.KamaeShuki / 4, nil)
		expect(math.abs(yon - 41.5) < 1e-6).toBe(true)
		-- 働いた後は腕が立つ
		expect(OkimonoMitame.fushiAtai(ude, ugoki, false, 3, nil)).toBe(-90)
		-- 一度きりの動き: 構えから振れて、立って終わる
		expect(OkimonoMitame.fushiAtai(ude, ugoki, false, 0, 0)).toBe(40)
		expect(OkimonoMitame.fushiAtai(ude, ugoki, false, 0, 0.05)).toBe(-15)
		expect(OkimonoMitame.fushiAtai(ude, ugoki, false, 0, 1)).toBe(-90)
		expect(OkimonoMitame.fushiAtai(ude, ugoki, false, 0, 2)).toBe(-90)
		-- 衝車の丸太は 3 回打つ（前へ −5）。終わりは元の位置
		local maruta = katachi("Shosha", "Hataraita").fushi.Maruta
		local shosha = Config.OkimonoMitame.Shosha
		local utsu = 0
		for _, ten in maruta.ichido or {} do
			if ten[2] < 0 then
				utsu += 1
			end
		end
		expect(utsu).toBe(3)
		expect(OkimonoMitame.fushiAtai(maruta, shosha, false, 0, 0.27)).toBe(-5)
		expect(OkimonoMitame.fushiAtai(maruta, shosha, false, 0, 1)).toBe(0)
		-- 値の並びの無い節（旗）は、一度きりの動きの間も止まった値
		local hata = katachi("Shosha", "Hataraita").fushi.Hata
		expect(OkimonoMitame.fushiAtai(hata, shosha, false, 0, 0.5)).toBe(0)
		-- 振れ幅の倍率を 0 にすると止まる
		local tomeru = table.clone(ugoki)
		tomeru.KamaeHaba = 0
		expect(OkimonoMitame.fushiAtai(ude, tomeru, true, 1, nil)).toBe(40)
		-- 値の並びの秒の割合は 0 から 1 へ昇る
		for _, shurui in HEIKI do
			for _, fushi in katachi(shurui, "Mamoru").fushi do
				local mae = -1
				for _, ten in fushi.ichido or {} do
					expect(ten[1] > mae and ten[1] <= 1).toBe(true)
					mae = ten[1]
				end
			end
		end
	end
)

test("一度きりの動きは、守っている → 働いた の変わり目を見た時だけ", function()
	for _, shurui in HEIKI do
		local teigi = OkimonoMitame.get(shurui) :: OkimonoMitame.Teigi
		expect(OkimonoMitame.ichidoKa(teigi, "Mamoru", "Hataraita")).toBe(true)
		-- 初めから働いた後（途中参加・描き手が後から起きた時）は出さない
		expect(OkimonoMitame.ichidoKa(teigi, nil, "Hataraita")).toBe(false)
		expect(OkimonoMitame.ichidoKa(teigi, nil, "Mamoru")).toBe(false)
		expect(OkimonoMitame.ichidoKa(teigi, "Mamoru", "Kowasareta")).toBe(false)
		expect(OkimonoMitame.ichidoKa(teigi, "Kowasareta", "Mamoru")).toBe(false)
		expect(OkimonoMitame.ichidoKa(teigi, "Hataraita", "Hataraita")).toBe(false)
	end
end)

test(
	"飛ぶ物: 出る秒と着く秒、弧（始点から終点へ。真ん中でいちばん高い）、出る所と散らばり",
	function()
		local ugoki = Config.OkimonoMitame.Hiyadai
		local hajime, tsuku = OkimonoMitame.tobuByoOf(ugoki, 1)
		expect(hajime).toBe(ugoki.TobuHajime)
		expect(tsuku).toBe(ugoki.TobuHajime + ugoki.TobuByo)
		local hajime3 = OkimonoMitame.tobuByoOf(ugoki, 3)
		expect(math.abs(hajime3 - (ugoki.TobuHajime + 2 * ugoki.TobuKankaku)) < 1e-9).toBe(true)
		-- 一度きりの動きの全部の長さは、最後の飛ぶ物が着くまで
		local hiyadai = OkimonoMitame.get("Hiyadai") :: OkimonoMitame.Teigi
		local _, saigo = OkimonoMitame.tobuByoOf(ugoki, 10)
		expect(OkimonoMitame.ichidoByoOf(hiyadai, ugoki)).toBe(saigo)
		local shosha = OkimonoMitame.get("Shosha") :: OkimonoMitame.Teigi
		expect(OkimonoMitame.ichidoByoOf(shosha, Config.OkimonoMitame.Shosha)).toBe(
			Config.OkimonoMitame.Shosha.IchidoByo
		)
		-- 弧
		local x0, y0, z0 = OkimonoMitame.tobuIchiOf(0, 70, 1, 18, 2, 101, 22, -398)
		expect({ x0, y0, z0 }).toEqual({ 1, 18, 2 })
		local x1, y1, z1 = OkimonoMitame.tobuIchiOf(1, 70, 1, 18, 2, 101, 22, -398)
		expect({ x1, y1, z1 }).toEqual({ 101, 22, -398 })
		local xm, ym, zm = OkimonoMitame.tobuIchiOf(0.5, 70, 1, 18, 2, 101, 22, -398)
		expect({ xm, ym, zm }).toEqual({ 51, 90, -198 })
		local _, yOver = OkimonoMitame.tobuIchiOf(1.5, 70, 1, 18, 2, 101, 22, -398)
		expect(yOver).toBe(22)
		-- 出る所は左右に均等、散らばりは chirashi の四角の中で決め打ち
		local tobu = (hiyadai.ichido :: OkimonoMitame.Ichido).tobu :: OkimonoMitame.Tobu
		local hidari = OkimonoMitame.tobuKaraOf(tobu, 1)
		local migi = OkimonoMitame.tobuKaraOf(tobu, tobu.kazu)
		expect(math.abs(hidari + tobu.karaHaba / 2) < 1e-9).toBe(true)
		expect(math.abs(migi - tobu.karaHaba / 2) < 1e-9).toBe(true)
		for bango = 1, tobu.kazu do
			local _, _, _, zx, zz = OkimonoMitame.tobuKaraOf(tobu, bango)
			expect(math.abs(zx) <= tobu.chirashi / 2 and math.abs(zz) <= tobu.chirashi / 2).toBe(true)
			local _, _, _, zx2, zz2 = OkimonoMitame.tobuKaraOf(tobu, bango)
			expect({ zx2, zz2 }).toEqual({ zx, zz })
		end
		-- 投石機の石は、腕が振れ切る前（一度きりの動きの中）に出る
		local tosekiki = Config.OkimonoMitame.Tosekiki
		expect(tosekiki.TobuHajime > 0 and tosekiki.TobuHajime < tosekiki.IchidoByo).toBe(true)
	end
)

test("向き: 模型の正面（局所の −z）を狙う先へ向ける yaw", function()
	expect(OkimonoMitame.mukiOf(0, -10)).toBe(0)
	expect(OkimonoMitame.mukiOf(0, 0)).toBe(0)
	expect(math.abs(OkimonoMitame.mukiOf(-10, 0) - 90) < 1e-9).toBe(true)
	expect(math.abs(OkimonoMitame.mukiOf(10, 0) + 90) < 1e-9).toBe(true)
	expect(math.abs(math.abs(OkimonoMitame.mukiOf(0, 10)) - 180) < 1e-9).toBe(true)
end)

test(
	"狙う先は表から引く: 衝車・火矢台・井楼は働きの門、投石機は働きの櫓 2 つ（伊賀3）",
	function()
		local haichi = Haichi.get("Iga3")
		local shiken = if haichi then haichi.shikenMejirushi else nil
		local function monOf(id: string): OkimonoMitame.Ten?
			for _, mon in if shiken then shiken.mon or {} else {} do
				if mon.id == id then
					return { x = mon.x, z = mon.z }
				end
			end
			return nil
		end
		local function yaguraOf(id: string): OkimonoMitame.Ten?
			for _, yagura in Heiki.yaguraListOf("Iga3") do
				if yagura.id == id then
					return { x = yagura.x, z = yagura.z }
				end
			end
			return nil
		end
		local nerai: { [string]: { OkimonoMitame.Ten } } = {}
		local muki: { [string]: number } = {}
		for _, teigi in Heiki.listOf("Iga3") do
			local list = OkimonoMitame.neraiOf(teigi.mitame, teigi.hataraki, monOf, yaguraOf)
			nerai[teigi.id] = list
			muki[teigi.id] = math.floor(OkimonoMitame.neraiMukiOf(teigi.x, teigi.z, list) + 0.5)
			-- 飛ぶ物のある兵器には、狙う先がある
			expect(#list > 0).toBe(true)
		end
		expect(nerai).toEqual({
			Shosha = { { x = 0, z = 65 } },
			Tosekiki = { { x = -198, z = 65 }, { x = -42, z = 65 } },
			Hiyadai = { { x = 260, z = 65 } },
			Seiro = { { x = 0, z = -155 } },
		})
		-- 衝車と井楼は真北の門へ、投石機は東北東（櫓 2 つの真ん中。#311 で櫓を外の門の線の壁の上へ動かした）へ、火矢台は北西の水門へ
		expect(muki).toEqual({ Shosha = 0, Tosekiki = -70, Hiyadai = 21, Seiro = 0 })
		-- 引けない ID・狙う先の無い種類は並べない
		expect(OkimonoMitame.neraiOf("Shosha", { { shurui = "MonAkeru", mon = "Nai" } }, monOf, yaguraOf)).toEqual({})
		expect(OkimonoMitame.neraiOf("Nai", { { shurui = "MonAkeru", mon = "OteMon" } }, monOf, yaguraOf)).toEqual({})
		expect(OkimonoMitame.neraiMukiOf(0, 0, {})).toBe(0)
	end
)

test(
	"櫓の表の全部の行に見た目の欄があり、立っている姿と崩れた後の姿が引ける。Sumiyagura は、城の隅櫓を高い石垣の台（一辺 17・高さ 26）に載せた姿（#304・#311）",
	function()
		local kazu = 0
		for _, list in Heiki.yaguraDefinitions do
			for _, yagura in list do
				kazu += 1
				expect(OkimonoMitame.get(yagura.mitame) ~= nil).toBe(true)
				expect(OkimonoMitame.katachiOf(yagura.mitame, "Tatsu") ~= nil).toBe(true)
				expect(OkimonoMitame.katachiOf(yagura.mitame, "Kuzureta") ~= nil).toBe(true)
			end
		end
		expect(kazu).toBe(2)
		local tatsu, kuzureta = katachi("Sumiyagura", "Tatsu"), katachi("Sumiyagura", "Kuzureta")
		expect({ #tatsu.buhin, #kuzureta.buhin, tatsu.ugokuKazu, kuzureta.ugokuKazu }).toEqual({ 29, 18, 0, 0 })
		expect(tatsu.ugoku).toBe(false)
		-- 立っている姿は、台の 2 段（Dai・Dai2）の上に、城の隅櫓（Iga3Shiro と同じ組み立て）と同じ部品の名前・色・素材。
		-- 足もとは台の 17 × 17（櫓の表の場所は、この大きさで門の線の壁と櫓門に食い込まないよう決めてある。Iga3Shiro.spec）、
		-- 上の端は約 71（道の障壁の壁と門の線の壁の上に、屋根と上の階が見える高さ。見通しの検査は Iga3Shiro.spec）
		local DAI = 2
		expect({ tatsu.buhin[1].name, tatsu.buhin[2].name }).toEqual({ "Dai", "Dai2" })
		expect({ kuzureta.buhin[1].name, kuzureta.buhin[2].name }).toEqual({ "Dai", "Dai2" })
		local k = Iga2ShinShiro.dogu.kumiOf({
			kukakuSizeX = 0,
			kukakuSizeZ = 0,
			kyoten = {},
			tsunagari = {},
			mon = {},
			heitanTsunagari = {},
			gun = {},
			honjin = {},
		}, 1)
		Iga2ShinShiro.dogu.sumiyagura(Iga2ShinShiro.dogu.wakuOf(k, "Moto", 0, 0, 0), false, false, 0)
		expect(#k.list).toBe(#tatsu.buhin - DAI)
		for index, moto in k.list do
			local buhin = tatsu.buhin[index + DAI]
			expect({ buhin.name, buhin.material, buhin.shape, buhin.yaw }).toEqual({
				moto.name,
				moto.material,
				moto.shape,
				moto.yaw,
			})
			expect(buhin.color).toEqual(moto.color)
			-- 水平と縦を別の倍率で縮めても崩れない向き（yaw だけ。90 度刻み）
			expect(moto.pitch).toBe(nil)
			expect(moto.roll).toBe(nil)
			expect(moto.yaw % 90).toBe(0)
			expect(math.abs(buhin.sy - moto.sy * OkimonoMitame.YAGURA_TATE) < 1e-3).toBe(true)
			expect(math.abs(buhin.sx - moto.sx * OkimonoMitame.YAGURA_YOKO) < 1e-3).toBe(true)
			-- 台の高さだけ持ち上げる
			expect(math.abs(buhin.y - (moto.y * OkimonoMitame.YAGURA_TATE + OkimonoMitame.YAGURA_DAI)) < 1e-3).toBe(
				true
			)
		end
		-- 台は地面から台の高さまでを隙間なく積み、上の段を絞る。色と素材は櫓の石垣の根と同じ
		local dai1, dai2 = tatsu.buhin[1], tatsu.buhin[2]
		expect({ dai1.sx, dai1.sz }).toEqual({ OkimonoMitame.YAGURA_DAI_HABA, OkimonoMitame.YAGURA_DAI_HABA })
		expect(dai2.sx < dai1.sx and dai2.sx >= tatsu.buhin[3].sx).toBe(true)
		expect(math.abs((dai1.y - dai1.sy / 2) - 0) < 1e-3).toBe(true)
		expect(math.abs((dai1.y + dai1.sy / 2) - (dai2.y - dai2.sy / 2)) < 1e-3).toBe(true)
		expect(math.abs((dai2.y + dai2.sy / 2) - OkimonoMitame.YAGURA_DAI) < 1e-3).toBe(true)
		expect({ dai1.material, dai2.material }).toEqual({ tatsu.buhin[3].material, tatsu.buhin[4].material })
		local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
		for _, buhin in tatsu.buhin do
			local a, b, c, d = Iga2ShinShiro.hakoOf(buhin)
			x0, x1, z0, z1 = math.min(x0, a), math.max(x1, b), math.min(z0, c), math.max(z1, d)
		end
		-- 丸めの分（0.001）だけ余裕を見る
		local han = OkimonoMitame.YAGURA_DAI_HABA / 2 + 0.001
		expect(x0 >= -han and x1 <= han and z0 >= -han and z1 <= han).toBe(true)
		expect(x1 - x0 > 16.9 and z1 - z0 > 16.9).toBe(true)
		local _, ue = takasaOf(tatsu.buhin)
		expect(ue > 70 and ue < 73).toBe(true)
		-- 崩れた後は、台と石垣の根と瓦礫の残骸に、傾いた屋根が載る。立っている姿の二階（高さ 48 から）より低い
		local _, zangai = takasaOf(kuzureta.buhin)
		expect(zangai < OkimonoMitame.YAGURA_DAI + 16).toBe(true)
		-- 崩れる土煙の 1 つ目は、台の上の櫓の二階あたり
		local sumi = OkimonoMitame.get("Sumiyagura") :: OkimonoMitame.Teigi
		local kemuri = (sumi.ichido :: OkimonoMitame.Ichido).kemuri
		expect(kemuri[1].y).toBe(OkimonoMitame.YAGURA_DAI + 24)
		expect(kemuri[1].y > OkimonoMitame.YAGURA_DAI and kemuri[1].y < ue).toBe(true)
		-- 広がり（どの状態・どの向きでも収まる半径。城の見た目の表が周りを空ける幅に使う。#311）
		expect(math.ceil(OkimonoMitame.hankeiOf("Sumiyagura"))).toBe(13)
		expect(math.ceil(OkimonoMitame.hankeiOf("Tosekiki"))).toBe(13)
		expect(math.ceil(OkimonoMitame.hankeiOf("Shosha"))).toBe(12)
		expect(math.ceil(OkimonoMitame.hankeiOf("Hiyadai"))).toBe(8)
		expect(math.ceil(OkimonoMitame.hankeiOf("Seiro"))).toBe(16)
		expect(OkimonoMitame.hankeiOf("Nai")).toBe(0)
		local katamuki = 0
		for _, buhin in kuzureta.buhin do
			if string.sub(buhin.name, 1, 4) == "Yane" then
				katamuki += 1
				expect((buhin.pitch or 0) ~= 0 or (buhin.roll or 0) ~= 0).toBe(true)
			end
		end
		expect(katamuki).toBe(7)
		-- 一度きりの動き（土煙）は、立っている → 崩れた の変わり目だけ。見た目を替えるのは、櫓を崩す兵器の石が着く時
		for _, shurui in { "Sumiyagura", "Kabeyagura" } do
			local teigi = OkimonoMitame.get(shurui) :: OkimonoMitame.Teigi
			expect(OkimonoMitame.ichidoKa(teigi, "Tatsu", "Kuzureta")).toBe(true)
			expect(OkimonoMitame.ichidoKa(teigi, nil, "Kuzureta")).toBe(false)
			for _, list in Heiki.definitions do
				for _, heiki in list do
					for _, hataraki in heiki.hataraki do
						if hataraki.shurui == "YaguraKuzusu" then
							local _, tsuku = OkimonoMitame.tobuByoOf(OkimonoMitame.ugokiOf(heiki.mitame), 1)
							expect(OkimonoMitame.ugokiOf(shurui).Okure).toBe(tsuku)
						end
					end
				end
			end
		end
	end
)

test(
	"Kabeyagura は、城の隅櫓を水平 0.42・縦 0.44 に縮めて、台なしで壁の漆喰の上の端（22.6）から積んだ姿。足もと 10.1 四方・上の端 約 42.6。崩れた後は石垣の根と瓦礫と傾いた屋根が、壁の上に 3 ほど残る。投石機の石は二階のあたりへ飛ぶ（#311）",
	function()
		for _, list in Heiki.yaguraDefinitions do
			for _, yagura in list do
				expect(yagura.mitame).toBe("Kabeyagura")
			end
		end
		local tatsu, kuzureta = katachi("Kabeyagura", "Tatsu"), katachi("Kabeyagura", "Kuzureta")
		-- 台の 2 段が無いので、Sumiyagura より 2 つずつ少ない
		expect({ #tatsu.buhin, #kuzureta.buhin, tatsu.ugokuKazu, kuzureta.ugokuKazu }).toEqual({ 27, 16, 0, 0 })
		expect(tatsu.ugoku).toBe(false)
		local yoko, tate = OkimonoMitame.KABEYAGURA_YOKO, OkimonoMitame.KABEYAGURA_TATE
		local nori = OkimonoMitame.KABEYAGURA_NORI
		expect({ yoko, tate, nori }).toEqual({ 0.42, 0.44, 22.6 })
		local k = Iga2ShinShiro.dogu.kumiOf({
			kukakuSizeX = 0,
			kukakuSizeZ = 0,
			kyoten = {},
			tsunagari = {},
			mon = {},
			heitanTsunagari = {},
			gun = {},
			honjin = {},
		}, 1)
		Iga2ShinShiro.dogu.sumiyagura(Iga2ShinShiro.dogu.wakuOf(k, "Moto", 0, 0, 0), false, false, 0)
		expect(#k.list).toBe(#tatsu.buhin)
		for index, moto in k.list do
			local buhin = tatsu.buhin[index]
			expect({ buhin.name, buhin.material, buhin.shape, buhin.yaw }).toEqual({
				moto.name,
				moto.material,
				moto.shape,
				moto.yaw,
			})
			expect(buhin.color).toEqual(moto.color)
			expect(math.abs(buhin.sy - moto.sy * tate) < 1e-3).toBe(true)
			expect(math.abs(buhin.sx - moto.sx * yoko) < 1e-3).toBe(true)
			-- 壁の上の高さだけ持ち上げる（台は無い）
			expect(math.abs(buhin.y - (moto.y * tate + nori)) < 1e-3).toBe(true)
		end
		local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
		for _, buhin in tatsu.buhin do
			local a, b, c, d = Iga2ShinShiro.hakoOf(buhin)
			x0, x1, z0, z1 = math.min(x0, a), math.max(x1, b), math.min(z0, c), math.max(z1, d)
		end
		-- 足もとは 10.08 四方（壁の化粧の屋根の幅 10.4 の内）
		expect({ x0, x1, z0, z1 }).toEqual({ -5.04, 5.04, -5.04, 5.04 })
		local shita, ue = takasaOf(tatsu.buhin)
		expect(shita).toBe(nori)
		expect(ue > 42 and ue < 43).toBe(true)
		-- 崩れた後: 残骸は足もとの外へ出ず（壁の体の中や地面へ落とさない）、上の端は立っている姿の一階（27.9 から）のあたりまで
		local zshita, zangai = takasaOf(kuzureta.buhin)
		expect(zshita).toBe(nori)
		expect(zangai > 27.1 and zangai < 30).toBe(true)
		for _, buhin in kuzureta.buhin do
			local a, b, c, d = Iga2ShinShiro.hakoOf(buhin)
			expect(a >= -5.2 and b <= 5.2 and c >= -5.2 and d <= 5.2).toBe(true)
		end
		expect(math.ceil(OkimonoMitame.hankeiOf("Kabeyagura"))).toBe(8)
		-- 投石機の石は二階（32.3〜35.8）のあたりへ飛ぶ。崩れる土煙の 1 つ目も同じ高さ
		local tosekiki = OkimonoMitame.get("Tosekiki") :: OkimonoMitame.Teigi
		local tobu = (tosekiki.ichido :: OkimonoMitame.Ichido).tobu :: OkimonoMitame.Tobu
		expect(tobu.sakiTakasa).toBe(OkimonoMitame.KABEYAGURA_MATO)
		expect(tobu.sakiTakasa > 32.3 and tobu.sakiTakasa < 35.8).toBe(true)
		local teigi = OkimonoMitame.get("Kabeyagura") :: OkimonoMitame.Teigi
		expect((teigi.ichido :: OkimonoMitame.Ichido).kemuri[1].y).toBe(OkimonoMitame.KABEYAGURA_MATO)
	end
)

test("mawasu: 並びをひとかたまりのまま回して動かす（位置と向き）", function()
	local moto: { OkimonoMitame.Buhin } = {
		{
			group = "A",
			name = "Bo",
			x = 2,
			y = 0,
			z = 0,
			sx = 4,
			sy = 1,
			sz = 1,
			yaw = 0,
			color = { 1, 2, 3 },
			material = "Wood",
		},
	}
	-- roll 90 で、右（+x）にあった部品が真上へ立つ
	local tatta = OkimonoMitame.mawasu(moto, 0, 0, 90, 0, 1, 0)[1]
	expect({ tatta.x, tatta.y, tatta.z }).toEqual({ 0, 3, 0 })
	local shita, ue = Iga2ShinShiro.takasaOf(tatta)
	expect({ math.floor(shita * 100 + 0.5) / 100, math.floor(ue * 100 + 0.5) / 100 }).toEqual({ 1, 5 })
	-- yaw 90 で、右にあった部品が北（−z）へ回る。元の並びは書き換えない
	local mawatta = OkimonoMitame.mawasu(moto, 90, 0, 0, 0, 0, 0)[1]
	expect({ mawatta.x, mawatta.y, mawatta.z, mawatta.yaw }).toEqual({ 0, 0, -2, 90 })
	expect(moto[1].x).toBe(2)
	expect(mawatta.group).toBe(OkimonoMitame.KARADA)
end)

test(
	"罠の置物の見た目の種類（落石・油壺・篝・火薬樽）は、掛かっている間の形と、外れている間の倒れた形が引ける。罠の表の全部の行の見た目の欄も引ける（#304。伊賀3 の罠の行は #342 で外したので、前の行を見本に使う）",
	function()
		local kazu: { [string]: { number } } = {}
		local mitame: { [string]: string } = {}
		for _, stage in Wana.definitions do
			for _, teigi in stage.list do
				expect(OkimonoMitame.get(teigi.mitame) ~= nil).toBe(true)
			end
		end
		local mihon = {
			{ id = "Rakuseki", mitame = "Rakuseki" },
			{ id = "AburaNoSawa", mitame = "AburaTsubo" },
			{ id = "HiNoHori", mitame = "Kagari" },
			{ id = "Bakuha", mitame = "KayakuTaru" },
		}
		for _, stage in { { list = mihon } } do
			for _, teigi in stage.list do
				mitame[teigi.id] = teigi.mitame
				expect(OkimonoMitame.get(teigi.mitame) ~= nil).toBe(true)
				local kakatte, hazure = katachi(teigi.mitame, Wana.KAKATTE), katachi(teigi.mitame, Wana.HAZURE)
				kazu[teigi.mitame] = { #kakatte.buhin, #hazure.buhin, kakatte.ugokuKazu, hazure.ugokuKazu }
				-- 動かす部品は無い（Heartbeat を回さない）
				expect(kakatte.ugoku).toBe(false)
				expect(hazure.ugoku).toBe(false)
				-- 立った形は、錨の箱（6 × 4 × 6）と札（地面から 7）に収まる大きさ。倒れた形はそれより低い
				local shita, ue = takasaOf(kakatte.buhin)
				-- 斜めの脚の角は、地面に少し埋まる
				expect(shita > -0.6 and ue <= 6).toBe(true)
				for _, buhin in kakatte.buhin do
					local x0, x1, z0, z1 = Iga2ShinShiro.hakoOf(buhin)
					expect(x0 >= -3.5 and x1 <= 3.5 and z0 >= -3.5 and z1 <= 3.5).toBe(true)
				end
				local _, taore = takasaOf(hazure.buhin)
				expect(taore <= 3.5).toBe(true)
				for _, buhin in hazure.buhin do
					expect(buhin.honoo).toBe(nil)
					expect(buhin.material ~= "Neon").toBe(true)
				end
				-- 土煙は、掛かっている → 外れた の変わり目だけ（戻った時・初めから外れている時は出さない）
				local row = OkimonoMitame.get(teigi.mitame) :: OkimonoMitame.Teigi
				expect(OkimonoMitame.ichidoKa(row, Wana.KAKATTE, Wana.HAZURE)).toBe(true)
				expect(OkimonoMitame.ichidoKa(row, Wana.HAZURE, Wana.KAKATTE)).toBe(false)
				expect(OkimonoMitame.ichidoKa(row, nil, Wana.HAZURE)).toBe(false)
			end
		end
		-- 落石 = 岩を支える木組みと綱、油の沢 = 油壺の台、火の堀 = 火種の篝、爆破罠 = 火薬樽と導火線
		expect(mitame).toEqual({
			Rakuseki = "Rakuseki",
			AburaNoSawa = "AburaTsubo",
			HiNoHori = "Kagari",
			Bakuha = "KayakuTaru",
		})
		-- { 掛かっている, 外れている, 動かす部品（掛かっている・外れている） }
		expect(kazu).toEqual({
			Rakuseki = { 13, 13, 0, 0 },
			AburaTsubo = { 15, 15, 0, 0 },
			Kagari = { 12, 11, 0, 0 },
			KayakuTaru = { 13, 12, 0, 0 },
		})
		-- 炎は篝だけ
		for shurui in kazu do
			local honoo = 0
			for _, buhin in katachi(shurui, Wana.KAKATTE).buhin do
				if buhin.honoo then
					honoo += 1
				end
			end
			expect(honoo).toBe(if shurui == "Kagari" then 1 else 0)
		end
		-- 描き手が見張るフォルダに、罠のフォルダがある
		expect(table.find(OkimonoMitame.FOLDERS, Wana.FOLDER) ~= nil).toBe(true)
	end
)

test(
	"形の表の全部の種類の全部の姿が、部品の数の上限（飛ぶ物を含めて 80）の内",
	function()
		local shuruiKazu = 0
		for shurui, teigi in OkimonoMitame.definitions do
			shuruiKazu += 1
			expect(teigi.shurui).toBe(shurui)
			for jotai in teigi.sugata do
				expect(#katachi(shurui, jotai).buhin + tobuKazuOf(shurui) <= OkimonoMitame.BUHIN_MAX).toBe(true)
			end
			local ichido = teigi.ichido
			if ichido then
				expect(teigi.sugata[ichido.mae] ~= nil and teigi.sugata[ichido.ato] ~= nil).toBe(true)
			end
		end
		expect(shuruiKazu).toBe(10)
	end
)
