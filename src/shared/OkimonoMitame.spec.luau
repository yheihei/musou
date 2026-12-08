--!strict
-- 置物の見た目の形の表（#303 #304）を確かめる: 兵器・櫓・罠の表の見た目の欄が形の表から引けること、状態ごとの姿、部品の数、動かす部品の数、
-- 節の値・飛ぶ物の弧・一度きりの動きを出す変わり目・狙う先
local Config = require("./Config")
local Haichi = require("./Haichi")
local Heiki = require("./Heiki")
local Iga2ShinShiro = require("./Iga2ShinShiro")
local OkimonoMitame = require("./OkimonoMitame")
local Sounds = require("./Sounds")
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

-- 兵器の見た目の種類（兵器の表の欄から。表の順。同じ種類は 1 回）。井楼の形（Seiro）は、伊賀3 の 6 段の兵器を衝車に替えて
-- どの行も使わなくなった（#344）が、ほかのステージで使えるよう残してあるので、ここで足して確かめる
local HEIKI: { string } = {}
for _, list in Heiki.definitions do
	for _, teigi in list do
		if not table.find(HEIKI, teigi.mitame) then
			table.insert(HEIKI, teigi.mitame)
		end
	end
end
if not table.find(HEIKI, "Seiro") then
	table.insert(HEIKI, "Seiro")
end
-- 要石の形（Kanameishi。#362）も、伊賀4 の骨組みを置き換えて（#399）どの行も使わなくなったが、祭壇の灯に使えるよう残して
-- あるので、ここで足して確かめる
if not table.find(HEIKI, "Kanameishi") then
	table.insert(HEIKI, "Kanameishi")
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
		-- 伊賀3 の 4 つと、伊賀4 の祭壇の灯 4 つ（#405。見た目は要石）
		expect(kazu).toBe(8)
		-- 要石（#362）は、伊賀4 の祭壇の灯の見た目（#405）。形と秒の行がある
		expect((OkimonoMitame.get("Kanameishi") :: any).shurui).toBe("Kanameishi")
		for _, jotai in { "Mamoru", "Hataraita", "Kowasareta" } do
			expect(#katachi("Kanameishi", jotai).buhin > 0).toBe(true)
		end
		expect(Config.OkimonoMitame.Kanameishi ~= nil).toBe(true)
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
			-- 衝車は、車輪 4 つと桟 8 本（#312。転がる節）を動かす。残骸は桟を入れない（前のまま 26）
			Shosha = { 34, 34, 26, 17, 17, 0 },
			Tosekiki = { 24, 23, 24, 5, 4, 2 },
			Hiyadai = { 39, 19, 28, 2, 2, 10 },
			Seiro = { 55, 55, 30, 7, 7, 8 },
			-- 要石（#362）。動かすのは光の玉だけ。働いた後は光の柱が 1 つ増え、残骸に光る玉は残らない
			Kanameishi = { 14, 15, 13, 1, 1, 0 },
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
		-- 飛ぶ物の無い種類は、節の動きの長さ
		local kabeyagura = OkimonoMitame.get("Kabeyagura") :: OkimonoMitame.Teigi
		expect(OkimonoMitame.ichidoByoOf(kabeyagura, Config.OkimonoMitame.Kabeyagura)).toBe(
			Config.OkimonoMitame.Kabeyagura.IchidoByo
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
	"狙う先は表から引く: 衝車 2 つ・火矢台は働きの門、投石機は働きの櫓 2 つ（伊賀3）",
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
		-- 門を狙う先には、門の ID が付く（描き手が、打つたびにその門の扉を揺らす。#312）
		expect(nerai).toEqual({
			Shosha = { { x = 0, z = 65, mon = "OteMon" } },
			Tosekiki = { { x = -198, z = 65 }, { x = -42, z = 65 } },
			Hiyadai = { { x = 260, z = 65, mon = "SuiMon" } },
			Seiro = { { x = 0, z = -155, mon = "NinomaruMon" } },
		})
		-- 衝車 2 つは真北の門へ、投石機は東北東（櫓 2 つの真ん中。#311 で櫓を外の門の線の壁の上へ動かした）へ、火矢台は北西の水門へ
		expect(muki).toEqual({ Shosha = 0, Tosekiki = -70, Hiyadai = 21, Seiro = 0 })
		-- 働いてから門が開くまでサーバーが待つ秒（#312。兵器から 1 つ目の狙う先までの距離から。HeikiService と同じ測り方）。
		-- 衝車は大手門まで 60 スタッド: 進む (60 − 16) ÷ 9 = 4.89 秒 + 止まってから最後の一打まで 2.31 秒。6 段の衝車（ID は
		-- Seiro。#344）は二の丸門まで 43 スタッド: 進む (43 − 16) ÷ 9 = 3 秒 + 2.31 秒。同じ見た目の種類でも、秒は行の場所と
		-- 門から決まる。進む動きの無い見た目の兵器は待たない
		local machi: { [string]: number } = {}
		for _, teigi in Heiki.listOf("Iga3") do
			local ten = nerai[teigi.id][1]
			local dx, dz = ten.x - teigi.x, ten.z - teigi.z
			local byo = OkimonoMitame.monAkeruMachiOf(teigi.mitame, math.sqrt(dx * dx + dz * dz))
			machi[teigi.id] = math.floor(byo * 100 + 0.5) / 100
		end
		expect(machi).toEqual({ Shosha = 7.2, Tosekiki = 0, Hiyadai = 0, Seiro = 5.31 })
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
							-- 兵器が向きを変える秒（#345。MukiByo）+ 石が出るまで + 飛ぶ秒
							local ugoki = OkimonoMitame.ugokiOf(heiki.mitame)
							local _, tsuku = OkimonoMitame.tobuByoOf(ugoki, 1)
							expect(math.abs(OkimonoMitame.ugokiOf(shurui).Okure - (ugoki.MukiByo + tsuku)) < 1e-9).toBe(
								true
							)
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
				-- 立った形の上の端は、操作キャラの背（全高 5）の 1.5〜2 倍（#313。通常のカメラの距離で形が読める大きさ。前は
				-- 錨の箱と札の下に収まる 2.4〜5.9 で、落石と油の沢は札を読まないと種類が分からなかった）
				local shita, ue = takasaOf(kakatte.buhin)
				-- 斜めの脚の角は、地面に少し埋まる
				expect(shita > -0.6).toBe(true)
				expect(ue >= OkimonoMitame.WANA_TAKASA_MIN and ue <= OkimonoMitame.WANA_TAKASA_MAX).toBe(true)
				expect(OkimonoMitame.WANA_TAKASA_MIN).toBe(5 * 1.5)
				expect(OkimonoMitame.WANA_TAKASA_MAX).toBe(5 * 2)
				-- 倒れた形は低い残骸（兵器の壊れた姿と同じ上限）
				local _, taore = takasaOf(hazure.buhin)
				expect(taore <= OkimonoMitame.ZANGAI_TAKASA).toBe(true)
				expect(#hazure.buhin <= OkimonoMitame.ZANGAI_MAX).toBe(true)
				-- 残骸を含む広がりは、道の障壁の足場の半分の幅の内（足場で範囲へ入れた置物が、自分の足場からはみ出さない）
				expect(OkimonoMitame.hankeiOf(teigi.mitame) <= Config.MichiShoheki.AshibaYoyu).toBe(true)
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
		-- （#313 の前は 13/13・15/15・12/11・13/12）
		expect(kazu).toEqual({
			Rakuseki = { 16, 16, 0, 0 },
			AburaTsubo = { 14, 14, 0, 0 },
			Kagari = { 12, 11, 0, 0 },
			KayakuTaru = { 22, 21, 0, 0 },
		})
		-- 炎は篝の火と、爆破罠の導火線の先の火花だけ
		for shurui in kazu do
			local honoo = 0
			for _, buhin in katachi(shurui, Wana.KAKATTE).buhin do
				if buhin.honoo then
					honoo += 1
				end
			end
			expect(honoo).toBe(if shurui == "Kagari" or shurui == "KayakuTaru" then 1 else 0)
		end
		-- 残骸を含む広がり（切り上げ。城の表が置物の周りを空ける幅 Iga3Shiro.sakeruOf に使う）
		local hankei: { [string]: number } = {}
		for shurui in kazu do
			hankei[shurui] = math.ceil(OkimonoMitame.hankeiOf(shurui))
		end
		expect(hankei).toEqual({ Rakuseki = 7, AburaTsubo = 6, Kagari = 6, KayakuTaru = 6 })
		-- 描き手が見張るフォルダに、罠のフォルダがある
		expect(table.find(OkimonoMitame.FOLDERS, Wana.FOLDER) ~= nil).toBe(true)
	end
)

test(
	"罠の置物は遠目に形で種類が読める（#313）: 落石は高い木組みの上の大きな岩、油の沢は大きな甕と琥珀色の油、火の堀は高い篝の火、爆破罠は樽の山と導火線の火花",
	function()
		-- 名前 name の部品（2 つ目からは名前に番号が付く）
		local function bubun(shurui: string, name: string): { OkimonoMitame.Buhin }
			local result: { OkimonoMitame.Buhin } = {}
			for _, buhin in katachi(shurui, Wana.KAKATTE).buhin do
				if string.match(buhin.name, `^{name}%d*$`) then
					table.insert(result, buhin)
				end
			end
			return result
		end
		local function shitaOf(buhin: OkimonoMitame.Buhin): number
			return (Iga2ShinShiro.takasaOf(buhin))
		end
		local function ueOf(buhin: OkimonoMitame.Buhin): number
			local _, ue = Iga2ShinShiro.takasaOf(buhin)
			return ue
		end
		-- 落石: 4 本柱の木組みの棚（地面から 6 より上）に、直径 3 以上の岩が載る
		expect(#bubun("Rakuseki", "Hashira")).toBe(4)
		local iwa = bubun("Rakuseki", "Iwa")
		expect(#iwa).toBe(2)
		expect(iwa[1].sx >= 3 and shitaOf(iwa[1]) > 6).toBe(true)
		expect(bubun("Rakuseki", "Tana")[1].y > 6).toBe(true)
		-- 油の沢: 大きな甕の肩は操作キャラの背（5）より高い。油（垂れた筋と溜まり）は琥珀色（赤と緑が明るく、青が暗い）で、
		-- 甕と違う色
		local kata = bubun("AburaTsubo", "Kata")
		expect(ueOf(kata[1]) > 7).toBe(true)
		local abura = bubun("AburaTsubo", "Abura")
		local tare = bubun("AburaTsubo", "Tare")
		expect(#abura + #tare).toBe(2)
		for _, buhin in { abura[1], tare[1] } do
			expect(buhin.color[1] > 150 and buhin.color[2] > 100 and buhin.color[3] < 80).toBe(true)
			expect(table.concat(buhin.color, ",") ~= table.concat(kata[1].color, ",")).toBe(true)
		end
		-- 火の堀: 炎の玉の真ん中は地面から 7 より上（高い篝の籠の上）
		local hi = bubun("Kagari", "Hi")
		expect(#hi == 1 and hi[1].honoo ~= nil and hi[1].y > 7).toBe(true)
		-- 爆破罠: 樽 6 つを 3 段に積む（いちばん上の樽の下の端は 2 段ぶんの高さ）。導火線の先に火花
		local taru = bubun("KayakuTaru", "Taru")
		expect(#taru).toBe(6)
		local ue = 0
		for _, buhin in taru do
			ue = math.max(ue, shitaOf(buhin))
		end
		expect(ue > 5).toBe(true)
		expect(#bubun("KayakuTaru", "Dokasen")).toBe(2)
		local hibana = bubun("KayakuTaru", "Hibana")
		expect(#hibana == 1 and hibana[1].honoo ~= nil and hibana[1].material == "Neon").toBe(true)
	end
)

test(
	"表に無い種類・見た目の欄や状態の無い置物は、形も広がりも無い（描き手は、置物の無いステージや Mitame の無い Model で何も組まない）",
	function()
		expect(OkimonoMitame.get(nil)).toBe(nil)
		expect(OkimonoMitame.get(12)).toBe(nil)
		expect(OkimonoMitame.katachiOf(nil, nil)).toBe(nil)
		expect(OkimonoMitame.katachiOf("Nai", Wana.KAKATTE)).toBe(nil)
		expect(OkimonoMitame.katachiOf("Rakuseki", nil)).toBe(nil)
		expect(OkimonoMitame.katachiOf("Rakuseki", "Nai")).toBe(nil)
		expect(OkimonoMitame.hankeiOf(nil)).toBe(0)
		expect(OkimonoMitame.ugokiOf("Nai").IchidoByo).toBe(0)
		expect(OkimonoMitame.ugokiOf((nil :: any) :: string).Okure).toBe(0)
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
		-- 要石（#362）で 11。呪いの釘（#407）で 12
		expect(shuruiKazu).toBe(12)
	end
)

--------------------------------------------------------------------------------------------------------------------
-- 門の前まで進んで打つ動き（#312）
--------------------------------------------------------------------------------------------------------------------

local function chikai(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

test(
	"進む動き: 進む秒・打つ秒・門が開く秒は表（形の表の欄 susumu・utsu と Config）と門までの距離から決まり、門が開くのは最後の一打",
	function()
		local shosha = OkimonoMitame.get("Shosha") :: OkimonoMitame.Teigi
		local susumu = shosha.susumu :: OkimonoMitame.Susumu
		local ichido = shosha.ichido :: OkimonoMitame.Ichido
		local ugoki = Config.OkimonoMitame.Shosha
		expect(ugoki.SusumuHayasa > 0 and ugoki.YoseByo > 0).toBe(true)
		-- 打つ時は、丸太の節がいちばん前へ出る時（3 回）と同じ
		local utsu = ichido.utsu :: { number }
		expect(#utsu).toBe(3)
		local maruta = katachi("Shosha", "Hataraita").fushi.Maruta
		for _, toki in utsu do
			expect(OkimonoMitame.fushiAtai(maruta, ugoki, false, 0, toki)).toBe(-5)
		end
		-- 音は登録表にある名前
		expect(Sounds.get(ichido.oto :: string) ~= nil).toBe(true)
		for _, kyori in { 60, 43, 200 } do
			local jikoku = OkimonoMitame.susumuJikokuOf(shosha, ugoki, kyori) :: OkimonoMitame.SusumuJikoku
			-- 進む秒 = 止まる所までの距離 ÷ 速さ
			expect(chikai(jikoku.tomaru, (kyori - susumu.temae) / ugoki.SusumuHayasa)).toBe(true)
			expect(#jikoku.utsu).toBe(3)
			for i, toki in utsu do
				expect(chikai(jikoku.utsu[i], jikoku.tomaru + toki * ugoki.IchidoByo)).toBe(true)
				-- 門が開くのは、どの一打より前にならない
				expect(jikoku.akeru >= jikoku.utsu[i]).toBe(true)
			end
			expect(jikoku.akeru).toBe(jikoku.utsu[3])
			expect(jikoku.akeru > jikoku.tomaru and jikoku.akeru < jikoku.yoseru).toBe(true)
			expect(chikai(jikoku.yoseru, jikoku.tomaru + ugoki.IchidoByo)).toBe(true)
			expect(chikai(jikoku.owari, jikoku.yoseru + ugoki.YoseByo)).toBe(true)
			-- サーバーが門を開けるまで待つ秒は、最後の一打（見た目を替えるまでの待ち Okure を足す）
			expect(OkimonoMitame.monAkeruMachiOf("Shosha", kyori)).toBe(ugoki.Okure + jikoku.akeru)
			-- 一度きりの動きの全部の長さは、寄せ終わりまで
			expect(OkimonoMitame.ichidoByoOf(shosha, ugoki, kyori)).toBe(jikoku.owari)
		end
		-- 止まる所より近くに置いた時は進まず、すぐ打つ
		local chikaku = OkimonoMitame.susumuJikokuOf(shosha, ugoki, susumu.temae - 3) :: OkimonoMitame.SusumuJikoku
		expect(chikaku.tomaru).toBe(0)
		expect(chikai(chikaku.akeru, utsu[3] * ugoki.IchidoByo)).toBe(true)
		-- Config の値を変えると秒が変わる（表から引いている）
		local hayai = table.clone(Config.OkimonoMitame)
		hayai.Shosha = table.clone(ugoki)
		hayai.Shosha.SusumuHayasa = ugoki.SusumuHayasa * 2
		hayai.Shosha.Okure = 1
		local moto = OkimonoMitame.susumuJikokuOf(shosha, ugoki, 60) :: OkimonoMitame.SusumuJikoku
		expect(chikai(OkimonoMitame.monAkeruMachiOf("Shosha", 60, hayai), 1 + moto.akeru - moto.tomaru / 2)).toBe(true)
		-- 進む動きの無い種類・表に無い種類は待たない（今までどおり、働いた時に門が開く）
		for _, shurui in { "Tosekiki", "Hiyadai", "Seiro", "Kabeyagura", "Nai" } do
			expect(OkimonoMitame.monAkeruMachiOf(shurui, 60)).toBe(0)
			local teigi = OkimonoMitame.get(shurui)
			if teigi then
				expect(OkimonoMitame.susumuJikokuOf(teigi, OkimonoMitame.ugokiOf(shurui), 60)).toBe(nil)
				expect({ OkimonoMitame.susumuIchiOf(teigi, OkimonoMitame.ugokiOf(shurui), 60, 3) }).toEqual({
					0,
					0,
					0,
					0,
				})
			end
			expect({ OkimonoMitame.atoIchiOf(shurui, "Hataraita", 60) }).toEqual({ 0, 0 })
		end
	end
)

test(
	"進む動きの場所: 置いた所から門の前（止まる所）へ進み、打つ間は止まり、門の脇（寄せる所）へ下がって止まる。車輪は進んだ分だけ転がる",
	function()
		local shosha = OkimonoMitame.get("Shosha") :: OkimonoMitame.Teigi
		local susumu = shosha.susumu :: OkimonoMitame.Susumu
		local ugoki = Config.OkimonoMitame.Shosha
		local kyori = 60
		local jikoku = OkimonoMitame.susumuJikokuOf(shosha, ugoki, kyori) :: OkimonoMitame.SusumuJikoku
		local tomaru = kyori - susumu.temae
		expect({ OkimonoMitame.susumuIchiOf(shosha, ugoki, kyori, 0) }).toEqual({ 0, 0, 0, 0 })
		-- 進む間は、前へだけ（戻らない）
		local mae = 0
		for i = 1, 20 do
			local m, yoko, muki, korogari = OkimonoMitame.susumuIchiOf(shosha, ugoki, kyori, jikoku.tomaru * i / 20)
			expect(m >= mae and m <= tomaru + 1e-9).toBe(true)
			expect(yoko == 0 and muki == 0 and korogari == m).toBe(true)
			mae = m
		end
		expect(chikai(mae, tomaru)).toBe(true)
		-- 打つ間（最後の一打 = 門が開く時も）は止まる所
		for _, t in { jikoku.tomaru, jikoku.utsu[1], jikoku.akeru, jikoku.yoseru - 0.01 } do
			expect({ OkimonoMitame.susumuIchiOf(shosha, ugoki, kyori, t) }).toEqual({ tomaru, 0, 0, tomaru })
		end
		-- 寄せる間は下がりながら右へ寄り、鼻を左へ振って戻す
		local m1, y1, muki1, k1 = OkimonoMitame.susumuIchiOf(shosha, ugoki, kyori, jikoku.yoseru + ugoki.YoseByo / 2)
		expect(m1 < tomaru and m1 > kyori - susumu.yoseTemae).toBe(true)
		expect(y1 > 0 and y1 < susumu.yoseYoko).toBe(true)
		expect(chikai(muki1, susumu.furu)).toBe(true)
		expect(k1 < tomaru).toBe(true)
		-- 終わり（と、その後）は寄せる所。働いた後の止まった姿を描く所（途中参加の画面）と同じ
		local saki = { kyori - susumu.yoseTemae, susumu.yoseYoko }
		for _, t in { jikoku.owari, jikoku.owari + 10 } do
			local m, yoko, muki = OkimonoMitame.susumuIchiOf(shosha, ugoki, kyori, t)
			expect(chikai(m, saki[1]) and chikai(yoko, saki[2]) and chikai(muki, 0)).toBe(true)
		end
		expect({ OkimonoMitame.atoIchiOf("Shosha", "Hataraita", kyori) }).toEqual(saki)
		-- 守っている間と壊れた後は、置いた所
		expect({ OkimonoMitame.atoIchiOf("Shosha", "Mamoru", kyori) }).toEqual({ 0, 0 })
		expect({ OkimonoMitame.atoIchiOf("Shosha", "Kowasareta", kyori) }).toEqual({ 0, 0 })
		-- 寄せる所は、止まる所より門から遠い（下がる）。道の幅 40 の内
		expect(susumu.yoseTemae > susumu.temae).toBe(true)
		expect(math.abs(susumu.yoseYoko) + 4.6 < 20).toBe(true)
	end
)

test(
	"車輪の節は、模型が前へ転がった距離 ÷ 半径だけ回る（状態と一度きりの動きを見ない）",
	function()
		local ugoki = Config.OkimonoMitame.Shosha
		for _, jotai in { "Mamoru", "Hataraita" } do
			local fushi = katachi("Shosha", jotai).fushi
			for _, name in { "SharinMae", "SharinUshiro" } do
				local sharin = fushi[name]
				local hankei = sharin.korogaru :: number
				expect(hankei > 0).toBe(true)
				-- 軸は車輪の真ん中の高さ
				expect(sharin.shurui).toBe("MawasuX")
				expect(sharin.y).toBe(hankei)
				expect(OkimonoMitame.fushiAtai(sharin, ugoki, true, 5, nil)).toBe(0)
				expect(OkimonoMitame.fushiAtai(sharin, ugoki, false, 5, 0.5, 0)).toBe(0)
				-- 半径ぶん進むと 1 ラジアン。前へ進むと上の端が前へ（X 軸まわりに負）
				expect(chikai(OkimonoMitame.fushiAtai(sharin, ugoki, false, 5, 0.5, hankei), -math.deg(1))).toBe(true)
				expect(chikai(OkimonoMitame.fushiAtai(sharin, ugoki, false, 5, nil, -hankei), math.deg(1))).toBe(true)
			end
		end
		-- 車輪と桟は同じ節（一緒に回る）
		local kazu: { [string]: number } = {}
		for _, buhin in katachi("Shosha", "Mamoru").buhin do
			kazu[buhin.group] = (kazu[buhin.group] or 0) + 1
		end
		expect(kazu.SharinMae).toBe(6)
		expect(kazu.SharinUshiro).toBe(6)
	end
)

test("土煙の粒は、低い画質の設定と重い端末で減らす（1 つは出す）", function()
	expect(OkimonoMitame.tsubuKazuOf(10, false)).toBe(10)
	expect(OkimonoMitame.tsubuKazuOf(10, true)).toBe(5)
	expect(OkimonoMitame.tsubuKazuOf(5, true)).toBe(3)
	expect(OkimonoMitame.tsubuKazuOf(1, true)).toBe(1)
	expect(OkimonoMitame.HIKUI_TSUBU > 0 and OkimonoMitame.HIKUI_TSUBU < 1).toBe(true)
end)

--------------------------------------------------------------------------------------------------------------------
-- 守っている間に撃ち続ける動き（#345）
--------------------------------------------------------------------------------------------------------------------

test(
	"撃ち続ける動き: 放す秒と着く秒は、兵器の表の行（1 発目の秒・間隔）と Config の飛ぶ秒から決まる。守っている間に放した発だけを数える",
	function()
		local ugoki = Config.OkimonoMitame.Tosekiki
		expect(ugoki.UtsuTobuByo > 0).toBe(true)
		expect({ OkimonoMitame.utsuByoOf(ugoki, 2, 6, 1) }).toEqual({ 2, 2 + ugoki.UtsuTobuByo })
		expect({ OkimonoMitame.utsuByoOf(ugoki, 2, 6, 4) }).toEqual({ 20, 20 + ugoki.UtsuTobuByo })
		-- 飛ぶ秒を変えると、着く秒だけが変わる
		local osoi = table.clone(ugoki)
		osoi.UtsuTobuByo = 5
		expect({ OkimonoMitame.utsuByoOf(osoi, 2, 6, 4) }).toEqual({ 20, 25 })
		-- 放した数: 1 発目の秒の前は 0、ちょうどで 1、間隔ごとに増える
		expect(OkimonoMitame.utsuKazuOf(2, 6, 0)).toBe(0)
		expect(OkimonoMitame.utsuKazuOf(2, 6, 1.99)).toBe(0)
		expect(OkimonoMitame.utsuKazuOf(2, 6, 2)).toBe(1)
		expect(OkimonoMitame.utsuKazuOf(2, 6, 7.99)).toBe(1)
		expect(OkimonoMitame.utsuKazuOf(2, 6, 8)).toBe(2)
		expect(OkimonoMitame.utsuKazuOf(2, 6, 59.9)).toBe(10)
		expect(OkimonoMitame.utsuKazuOf(2, 0, 30)).toBe(0)
		-- 守っている間が 21 秒で終わったら（壊された）、放したのは 4 発まで。4 発目（20 秒）は、その後に着く
		local kazu = OkimonoMitame.utsuKazuOf(2, 6, 21)
		expect(kazu).toBe(4)
		local hanatsu, tsuku = OkimonoMitame.utsuByoOf(ugoki, 2, 6, kazu)
		expect(hanatsu <= 21 and tsuku > 21).toBe(true)
		local tsugi = OkimonoMitame.utsuByoOf(ugoki, 2, 6, kazu + 1)
		expect(tsugi > 21).toBe(true)
	end
)

test(
	"着弾のずれは、発の番号から決め打ち（サーバーと描き手で同じ）で、散らばりの四角の中。発ごとに違う",
	function()
		local mita: { [string]: boolean } = {}
		for n = 1, 20 do
			local x, z = OkimonoMitame.utsuZureOf(n, 8)
			local x2, z2 = OkimonoMitame.utsuZureOf(n, 8)
			expect(x == x2 and z == z2).toBe(true)
			expect(math.abs(x) <= 4 and math.abs(z) <= 4).toBe(true)
			mita[`{math.floor(x * 100)},{math.floor(z * 100)}`] = true
		end
		local kazu = 0
		for _ in mita do
			kazu += 1
		end
		expect(kazu >= 18).toBe(true)
		expect({ OkimonoMitame.utsuZureOf(3, 0) }).toEqual({ 0, 0 })
	end
)

test(
	"発ごとの着く所（#345）: サーバーが放す時に書く値は、発の番号と場所が 1 つ。描き手は、その発の番号の値だけを読む（前の発の値・無い値・形の違う値は、まだ届いていない扱い）",
	function()
		expect(OkimonoMitame.UTSU_MATO_ATTRIBUTE).toBe("UtsuMato")
		local text = OkimonoMitame.utsuMatoTextOf(3, -241.25, 12.5, 80)
		expect(text).toBe("3:-241.25:12.50:80.00")
		expect({ OkimonoMitame.utsuMatoOf(text, 3) }).toEqual({ -241.25, 12.5, 80 })
		-- 前の発（3 発目）の値のままなら、4 発目はまだ届いていない
		expect({ OkimonoMitame.utsuMatoOf(text, 4) }).toEqual({})
		expect({ OkimonoMitame.utsuMatoOf(text, 2) }).toEqual({})
		expect({ OkimonoMitame.utsuMatoOf(nil, 1) }).toEqual({})
		expect({ OkimonoMitame.utsuMatoOf(12, 1) }).toEqual({})
		expect({ OkimonoMitame.utsuMatoOf("", 1) }).toEqual({})
		expect({ OkimonoMitame.utsuMatoOf("1:2:3", 1) }).toEqual({})
		expect({ OkimonoMitame.utsuMatoOf("1:a:3:4", 1) }).toEqual({})
		expect({ OkimonoMitame.utsuMatoOf("1:1.2.3:3:4", 1) }).toEqual({})
		-- 0.01 に丸めた値は、書いて読んでも同じ値（サーバーの当たりと描き手の弧が同じ所になる）
		for _, atai in { 0, -0.004, 300.126, -243.995, 1234.5, 77.77 } do
			local marume = OkimonoMitame.utsuMatoMarumeOf(atai)
			expect(math.abs(marume - atai) <= 0.005 + 1e-9).toBe(true)
			local x, y, z = OkimonoMitame.utsuMatoOf(OkimonoMitame.utsuMatoTextOf(15, marume, marume, marume), 15)
			expect(x == marume and y == marume and z == marume).toBe(true)
		end
	end
)

test(
	"撃つ動き: 投石機の腕は、放す UtsuMae 秒前から振り始めて放す時に振り切り、巻き下ろして構えへ戻る。動きの外と、撃たない間は守っている間の小さな動き",
	function()
		local ugoki = Config.OkimonoMitame.Tosekiki
		local ude = katachi("Tosekiki", "Mamoru").fushi.Ude
		local narabi = ude.utsu :: { { number } }
		-- 始めと終わりは構えの値（つなぎ目で跳ばない）。秒は昇る順
		expect(narabi[1]).toEqual({ 0, ude.naka })
		expect(narabi[#narabi][2]).toBe(ude.naka)
		for i = 2, #narabi do
			expect(narabi[i][1] > narabi[i - 1][1]).toBe(true)
		end
		-- 放す時（動きの始めから UtsuMae 秒）に、腕が前へ振れている
		expect(OkimonoMitame.fushiAtai(ude, ugoki, true, 0, nil, nil, ugoki.UtsuMae) < -60).toBe(true)
		expect(OkimonoMitame.fushiAtai(ude, ugoki, true, 0, nil, nil, 0)).toBe(ude.naka)
		expect(OkimonoMitame.fushiAtai(ude, ugoki, true, 0, nil, nil, narabi[#narabi][1])).toBe(ude.naka)
		-- 動きの外（巻き下ろした後）と、撃たない間（nil）は、守っている間の小さな動き
		local kamae = OkimonoMitame.fushiAtai(ude, ugoki, true, 0.7, nil)
		expect(OkimonoMitame.fushiAtai(ude, ugoki, true, 0.7, nil, nil, narabi[#narabi][1] + 0.5)).toBe(kamae)
		expect(OkimonoMitame.fushiAtai(ude, ugoki, true, 0.7, nil, nil, nil)).toBe(kamae)
		-- 守っていない姿（働いた後）と一度きりの動きの間は、撃つ動きを見ない
		expect(OkimonoMitame.fushiAtai(ude, ugoki, false, 0, nil, nil, 0.3)).toBe(ude.ato)
		expect(OkimonoMitame.fushiAtai(ude, ugoki, false, 0, 0, nil, 0.3)).toBe(40)
		-- 撃つ動きの秒: 1 発目の動きを始める前は nil。放す時に UtsuMae。次の発の動きが始まると 0 へ戻る
		expect(OkimonoMitame.utsuUgokiByoOf(ugoki, 2, 6, 1)).toBe(nil)
		expect(math.abs((OkimonoMitame.utsuUgokiByoOf(ugoki, 2, 6, 2 - ugoki.UtsuMae) :: number) - 0) < 1e-9).toBe(true)
		expect(math.abs((OkimonoMitame.utsuUgokiByoOf(ugoki, 2, 6, 2) :: number) - ugoki.UtsuMae) < 1e-9).toBe(true)
		expect(math.abs((OkimonoMitame.utsuUgokiByoOf(ugoki, 2, 6, 7) :: number) - (5 + ugoki.UtsuMae)) < 1e-9).toBe(
			true
		)
		expect(math.abs((OkimonoMitame.utsuUgokiByoOf(ugoki, 2, 6, 8) :: number) - ugoki.UtsuMae) < 1e-9).toBe(true)
	end
)

test(
	"兵器の表の撃ち続ける行（#345）には、見た目の種類に撃つ動きがあり、秒が間隔に収まる。撃たない行の種類は撃つ動きを使わない",
	function()
		local mita = 0
		for _, list in Heiki.definitions do
			for _, heiki in list do
				local utsu = heiki.utsu
				local teigi = OkimonoMitame.get(heiki.mitame) :: OkimonoMitame.Teigi
				local ugoki = OkimonoMitame.ugokiOf(heiki.mitame)
				if utsu then
					mita += 1
					local mitame = teigi.utsu :: OkimonoMitame.Utsu
					expect(mitame ~= nil).toBe(true)
					-- 1 発目の動きは出た後に始まり、放した物は次の発を放す前に着く
					expect(ugoki.UtsuMae >= 0 and ugoki.UtsuMae <= utsu.hajime).toBe(true)
					expect(ugoki.UtsuTobuByo > 0 and ugoki.UtsuTobuByo < utsu.kankaku).toBe(true)
					expect(ugoki.UtsuTakasa > 0).toBe(true)
					-- 節の撃つ動きと、隠した部品を戻す秒は、次の発の動きが始まる前に終わる
					for _, fushi in katachi(heiki.mitame, "Mamoru").fushi do
						local narabi = fushi.utsu
						if narabi then
							expect(narabi[#narabi][1] <= utsu.kankaku).toBe(true)
						end
					end
					expect(mitame.kakusuByo + ugoki.UtsuMae <= utsu.kankaku).toBe(true)
					-- 隠す部品は、守っている間の姿にある
					if mitame.kakusu then
						local aru = false
						for _, buhin in katachi(heiki.mitame, "Mamoru").buhin do
							aru = aru or buhin.name == mitame.kakusu
						end
						expect(aru).toBe(true)
					end
					-- 飛ぶ物は 1 つ以上で、部品の数の上限の内。音は登録表にある名前
					expect(mitame.tobu.kazu >= 1).toBe(true)
					expect(#katachi(heiki.mitame, "Mamoru").buhin + mitame.tobu.kazu * 2 <= OkimonoMitame.BUHIN_MAX).toBe(
						true
					)
					expect(MATERIAL[mitame.tobu.material]).toBe(true)
					expect(SHAPE[mitame.tobu.shape]).toBe(true)
					for _, oto in { mitame.hanatsuOto, mitame.chakudanOto } do
						expect(Sounds.get(oto :: string) ~= nil).toBe(true)
					end
					-- 飛ぶ物は見やすく: 大きさの倍率 1 以上、尾を引く（#345 の PM判断 2026-12-05 20:20）
					expect(ugoki.TobuOkisa >= 1 and ugoki.TobuO > 0).toBe(true)
				end
			end
		end
		expect(mita).toBe(2)
		-- 投石機: 石は大きく（倍率 1.5 以上）、着弾で土煙と音、放した石を隠す。火矢台: 束で放ち、着いた所に火が数秒
		local tosekiki = (OkimonoMitame.get("Tosekiki") :: OkimonoMitame.Teigi).utsu :: OkimonoMitame.Utsu
		expect(Config.OkimonoMitame.Tosekiki.TobuOkisa >= 1.5).toBe(true)
		expect(tosekiki.tobu.kazu).toBe(1)
		expect(tosekiki.kemuriKazu > 0 and tosekiki.chakudanOto ~= nil and tosekiki.kakusu == "Ishi").toBe(true)
		local hiyadai = (OkimonoMitame.get("Hiyadai") :: OkimonoMitame.Teigi).utsu :: OkimonoMitame.Utsu
		expect(hiyadai.tobu.kazu > 1 and hiyadai.tobu.hi).toBe(true)
		expect(hiyadai.hiByo >= 2 and hiyadai.hiByo <= 5).toBe(true)
		-- 一度きりの飛ぶ物（働いた時の石と火矢）にも尾の色がある
		for _, shurui in { "Tosekiki", "Hiyadai" } do
			local ichido = (OkimonoMitame.get(shurui) :: OkimonoMitame.Teigi).ichido :: OkimonoMitame.Ichido
			expect((ichido.tobu :: OkimonoMitame.Tobu).o ~= nil).toBe(true)
		end
		-- 撃つ動きの無い種類の Config は、撃つ秒が 0・倍率 1
		for _, shurui in { "Shosha", "Seiro", "Sumiyagura", "Kabeyagura" } do
			local ugoki = OkimonoMitame.ugokiOf(shurui)
			expect((OkimonoMitame.get(shurui) :: OkimonoMitame.Teigi).utsu).toBe(nil)
			expect({ ugoki.UtsuMae, ugoki.UtsuTobuByo, ugoki.UtsuTakasa, ugoki.MukiByo, ugoki.TobuO }).toEqual({
				0,
				0,
				0,
				0,
				0,
			})
			expect(ugoki.TobuOkisa).toBe(1)
		end
		expect(OkimonoMitame.ugokiOf("Nai").TobuOkisa).toBe(1)
	end
)

test(
	"向きを変える: 守っている間は撃ち続ける先を向き、働いた時に MukiByo 秒で狙う先へ近い回りで回す。一度きりの動きの長さは、その秒だけ延びる",
	function()
		expect(OkimonoMitame.mukiHokanOf(10, -70, 0)).toBe(10)
		expect(OkimonoMitame.mukiHokanOf(10, -70, 1)).toBe(-70)
		expect(OkimonoMitame.mukiHokanOf(10, -70, 0.5)).toBe(-30)
		expect(OkimonoMitame.mukiHokanOf(10, -70, 2)).toBe(-70)
		expect(OkimonoMitame.mukiHokanOf(10, -70, -1)).toBe(10)
		-- 近い回り（170 → −170 は 20 度だけ）
		expect(OkimonoMitame.mukiHokanOf(170, -170, 0.5)).toBe(180)
		local tosekiki = OkimonoMitame.get("Tosekiki") :: OkimonoMitame.Teigi
		local ugoki = Config.OkimonoMitame.Tosekiki
		expect(ugoki.MukiByo > 0).toBe(true)
		local _, tsuku = OkimonoMitame.tobuByoOf(ugoki, (tosekiki.ichido :: any).tobu.kazu)
		expect(OkimonoMitame.ichidoByoOf(tosekiki, ugoki)).toBe(ugoki.MukiByo + math.max(ugoki.IchidoByo, tsuku))
	end
)

-- 向きのずれ（度）を -180 以上 180 未満に直す
local function zure(muki: number): number
	return (muki + 180) % 360 - 180
end

test(
	"向きを変える秒は始めの向きに依らない（#345）: 最後の発の向きがどこでも MukiByo 秒で狙う先を向き終え、石の着く秒は櫓の Okure と同じ",
	function()
		local ugoki = Config.OkimonoMitame.Tosekiki
		local byo = ugoki.MukiByo
		local _, tsuku = OkimonoMitame.tobuByoOf(ugoki, 1)
		-- 始めの向きのずれ（狙う先 = 置物の Muki 0 から。守っている間の向きは撃つたびに変わる）
		for _, utsuMuki in { 0, 25, -60, 90, 135, 179, 180, -170, 350, 725 } do
			local kara = OkimonoMitame.mawasuKaraOf(utsuMuki, 0)
			expect(kara >= -180 and kara < 180).toBe(true)
			expect(math.abs(zure(kara - utsuMuki)) < 1e-9).toBe(true)
			-- 始めは守っている間の向き
			local hajime = OkimonoMitame.mawasuOf(kara, byo, 0)
			expect(math.abs(zure(hajime - utsuMuki)) < 1e-9).toBe(true)
			-- 変え終える前は、まだ一度きりの動きを数えない
			local mae, maeT = OkimonoMitame.mawasuOf(kara, byo, byo - 0.05)
			expect(maeT < 0).toBe(true)
			if math.abs(kara) > 1 then
				expect(math.abs(zure(mae)) > 1e-6).toBe(true)
			end
			-- byo 秒で狙う先を向き終え（その後も動かない）、一度きりの動きはそこから数える
			for _, ato in { 0, 0.5, 3 } do
				local muki, t = OkimonoMitame.mawasuOf(kara, byo, byo + ato)
				expect(math.abs(zure(muki)) < 1e-9).toBe(true)
				expect(math.abs(t - ato) < 1e-9).toBe(true)
			end
			-- 石が着くのは、向き終えてから tsuku 秒。変わり目から数えると、櫓が崩れる Okure と同じ
			for _, shurui in { "Sumiyagura", "Kabeyagura" } do
				expect(math.abs(byo + tsuku - OkimonoMitame.ugokiOf(shurui).Okure) < 1e-9).toBe(true)
			end
		end
		-- 置物の向きが 0 でない時も、ずれは狙う先から数える
		expect(OkimonoMitame.mawasuKaraOf(100, 90)).toBe(10)
		expect(OkimonoMitame.mawasuKaraOf(-170, 170)).toBe(20)
		-- 守っている間の向きが無い（撃ち続ける先が無い）時は回さずに、同じ秒だけ待つ
		expect(OkimonoMitame.mawasuKaraOf(nil, 90)).toBe(0)
		local muki, t = OkimonoMitame.mawasuOf(0, byo, byo)
		expect(muki).toBe(0)
		expect(t).toBe(0)
		-- 向きを変えない種類は待たない
		expect(select(2, OkimonoMitame.mawasuOf(30, 0, 1.5))).toBe(1.5)
		expect((OkimonoMitame.mawasuOf(30, 0, 1.5))).toBe(0)
	end
)

test(
	"衝車は、守っている間、丸太を引いて構える（#345）。働いたら、引いたまま進んで打つ",
	function()
		local ugoki = Config.OkimonoMitame.Shosha
		local maruta = katachi("Shosha", "Mamoru").fushi.Maruta
		-- 引いた位置（+）の前後に小さく揺れる
		expect(maruta.naka >= 2.5).toBe(true)
		for _, t in { 0, 0.4, 1.1, 2 } do
			local atai = OkimonoMitame.fushiAtai(maruta, ugoki, true, t, nil)
			expect(atai >= maruta.naka - maruta.haba and atai <= maruta.naka + maruta.haba).toBe(true)
		end
		-- 一度きりの動きの始め（門の前へ進む間）は、守っている間の引いた位置から
		expect(OkimonoMitame.fushiAtai(maruta, ugoki, false, 0, 0)).toBe(maruta.naka)
		expect((maruta.ichido :: { { number } })[1]).toEqual({ 0, maruta.naka })
		-- 撃ち続ける動きは無い
		expect(maruta.utsu).toBe(nil)
		expect((OkimonoMitame.get("Shosha") :: OkimonoMitame.Teigi).utsu).toBe(nil)
	end
)

test(
	"呪いの釘（#407。伊賀4 の罠の置物の見た目替え）: ほかの罠の置物と同じ決まり（立った形の上の端は操作キャラの背の 1.5〜2 倍、倒れた形は低い残骸、動かす部品も炎も光る部品も無い、広がりは足場の半分の幅の内、土煙は倒れる変わり目だけ）。高い杭と藁人形・五寸釘・足もとの釘がある",
	function()
		local shurui = "NoroiKugi"
		local row = OkimonoMitame.get(shurui) :: OkimonoMitame.Teigi
		local kakatte, hazure = katachi(shurui, Wana.KAKATTE), katachi(shurui, Wana.HAZURE)
		expect({ kakatte.ugoku, hazure.ugoku, kakatte.ugokuKazu, hazure.ugokuKazu } :: { any }).toEqual(
			{ false, false, 0, 0 } :: { any }
		)
		local shita, ue = takasaOf(kakatte.buhin)
		expect(shita > -0.6).toBe(true)
		expect(ue >= OkimonoMitame.WANA_TAKASA_MIN and ue <= OkimonoMitame.WANA_TAKASA_MAX).toBe(true)
		local _, taore = takasaOf(hazure.buhin)
		expect(taore <= OkimonoMitame.ZANGAI_TAKASA).toBe(true)
		expect(#hazure.buhin <= OkimonoMitame.ZANGAI_MAX).toBe(true)
		expect(#kakatte.buhin <= OkimonoMitame.BUHIN_MAX).toBe(true)
		expect(OkimonoMitame.hankeiOf(shurui) <= Config.MichiShoheki.AshibaYoyu).toBe(true)
		for _, sugata in { kakatte, hazure } do
			for _, buhin in sugata.buhin do
				expect(buhin.honoo).toBe(nil)
				expect(buhin.material ~= "Neon").toBe(true)
			end
		end
		local namae: { [string]: number } = {}
		for _, buhin in kakatte.buhin do
			local moto = string.match(buhin.name, "^(%a+)%d*$") :: string
			namae[moto] = (namae[moto] or 0) + 1
		end
		expect({ namae.Kui, namae.WaraDo, namae.Gosunkugi, namae.Fuda, namae.Kugi } :: { any }).toEqual(
			{ 1, 1, 1, 1, 6 } :: { any }
		)
		expect(OkimonoMitame.ichidoKa(row, Wana.KAKATTE, Wana.HAZURE)).toBe(true)
		expect(OkimonoMitame.ichidoKa(row, Wana.HAZURE, Wana.KAKATTE)).toBe(false)
		-- 罠の表の行の見た目の欄は、全部この表にある
		for _, stage in Wana.definitions do
			for _, teigi in stage.list do
				expect({ teigi.id, OkimonoMitame.get(teigi.mitame) ~= nil } :: { any }).toEqual(
					{ teigi.id, true } :: { any }
				)
			end
		end
	end
)
