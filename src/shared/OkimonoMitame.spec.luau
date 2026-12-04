--!strict
-- 置物の見た目の形の表（#303）を確かめる: 兵器の表の見た目の欄が形の表から引けること、状態ごとの姿、部品の数、動かす部品の数、
-- 節の値・飛ぶ物の弧・一度きりの動きを出す変わり目・狙う先
local Config = require("./Config")
local Haichi = require("./Haichi")
local Heiki = require("./Heiki")
local Iga2ShinShiro = require("./Iga2ShinShiro")
local OkimonoMitame = require("./OkimonoMitame")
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
		for shurui in OkimonoMitame.definitions do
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
		for shurui in OkimonoMitame.definitions do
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
		for shurui in OkimonoMitame.definitions do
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
		for shurui in OkimonoMitame.definitions do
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
	for _, teigi in OkimonoMitame.definitions do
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
			Tosekiki = { { x = -173, z = -169 }, { x = 173, z = -169 } },
			Hiyadai = { { x = 260, z = 65 } },
			Seiro = { { x = 0, z = -155 } },
		})
		-- 衝車と井楼は真北の門へ、投石機は北東（櫓 2 つの真ん中）へ、火矢台は北西の水門へ
		expect(muki).toEqual({ Shosha = 0, Tosekiki = -29, Hiyadai = 21, Seiro = 0 })
		-- 引けない ID・狙う先の無い種類は並べない
		expect(OkimonoMitame.neraiOf("Shosha", { { shurui = "MonAkeru", mon = "Nai" } }, monOf, yaguraOf)).toEqual({})
		expect(OkimonoMitame.neraiOf("Nai", { { shurui = "MonAkeru", mon = "OteMon" } }, monOf, yaguraOf)).toEqual({})
		expect(OkimonoMitame.neraiMukiOf(0, 0, {})).toBe(0)
	end
)
