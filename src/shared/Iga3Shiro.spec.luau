--!strict
-- 伊賀3 の甲賀の城の部品の並び（Iga3Shiro.luau）の検査（#240・#283）。配置の構成（Haichi.luau の Iga3）から組んだ部品が、灰箱の
-- 寸法と道筋を変えないこと（門の口・道・拠点の中を塞がない、区画の外へ出ない）、同じ線に並ぶ門が 1 枚の壁に口を並べること、
-- サーバーが出撃のたびに置く物（攻城兵器・罠の置物・出撃地点・部隊の出る場所）にかからないこと、郭の壁・堀・松が道の障壁の
-- 通れる範囲の外で、明かりが通路の脇にあること、本陣の出撃地点から天守の上の重が見通せること、拠点 14 の陣の飾り（陣幕・
-- 幟・小さな旗。#351）が柵の内の面に沿い、通常拠点の布と紋の板が所属で替える印と紋の面を持つことを確かめる。
-- Studio の見た目の確かめの代わりにはしない
local Config = require("./Config")
local Dankai = require("./Dankai")
local Haichi = require("./Haichi")
local Heiki = require("./Heiki")
local Iga2ShinShiro = require("./Iga2ShinShiro")
local Iga3Chikei = require("./Iga3Chikei")
local Iga3Shiro = require("./Iga3Shiro")
local Kamon = require("./Kamon")
local MichiShoheki = require("./MichiShoheki")
local Mon = require("./Mon")
local Moyo = require("./Moyo")
local Okiba = require("./Okiba")
local Sasarimono = require("./Sasarimono")
local OkimonoMitame = require("./OkimonoMitame")
local ShiroEnjo = require("./ShiroEnjo")
local Wana = require("./Wana")
local WanaKazari = require("./WanaKazari")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local STAGE = "Iga3"
local haichi = Haichi.get(STAGE) :: Haichi.Haichi
local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
local kosei = Iga3Shiro.koseiOf(haichi) :: Iga3Shiro.Kosei
local list = Iga3Shiro.buhinOf(kosei)

local function ue(buhin: Iga3Shiro.Buhin): number
	local _, top = Iga3Shiro.takasaOf(buhin)
	return top
end

local function shita(buhin: Iga3Shiro.Buhin): number
	local bottom = Iga3Shiro.takasaOf(buhin)
	return bottom
end

-- 平たい物（地面の色・道）
local function hiratai(buhin: Iga3Shiro.Buhin): boolean
	return ue(buhin) <= Iga3Shiro.HIRATAI
end

-- 部品の水平の箱が、四角 (minX, maxX, minZ, maxZ) と重なるか
local function kasanaru(buhin: Iga3Shiro.Buhin, minX: number, maxX: number, minZ: number, maxZ: number): boolean
	local x0, x1, z0, z1 = Iga3Shiro.hakoOf(buhin)
	return x0 < maxX and x1 > minX and z0 < maxZ and z1 > minZ
end

-- 点 (x, z) から線分 (ax, az)-(bx, bz) までの距離
local function senKyori(x: number, z: number, ax: number, az: number, bx: number, bz: number): number
	local dx, dz = bx - ax, bz - az
	local nagasa2 = dx * dx + dz * dz
	local t = if nagasa2 > 0 then math.clamp(((x - ax) * dx + (z - az) * dz) / nagasa2, 0, 1) else 0
	local px, pz = ax + dx * t - x, az + dz * t - z
	return math.sqrt(px * px + pz * pz)
end

-- つながりの道の区間（中心線）
local kukan: { { number } } = {}
for _, tsunagari in mejirushi.tsunagari do
	local a, b = mejirushi.kyoten[tsunagari.kyotenA], mejirushi.kyoten[tsunagari.kyotenB]
	local points = { { x = a.x, z = a.z } }
	for _, point in tsunagari.keiyuten or {} do
		table.insert(points, { x = point.x, z = point.z })
	end
	table.insert(points, { x = b.x, z = b.z })
	for index = 1, #points - 1 do
		table.insert(kukan, { points[index].x, points[index].z, points[index + 1].x, points[index + 1].z })
	end
end

-- 部品の水平の箱（2 スタッド以下の間隔の点）から、道の中心線までのいちばん近い距離
local function michiKyori(buhin: Iga3Shiro.Buhin): number
	local x0, x1, z0, z1 = Iga3Shiro.hakoOf(buhin)
	local nx = math.max(1, math.ceil((x1 - x0) / 2))
	local nz = math.max(1, math.ceil((z1 - z0) / 2))
	local best = math.huge
	for ix = 0, nx do
		for iz = 0, nz do
			local x, z = x0 + (x1 - x0) * ix / nx, z0 + (z1 - z0) * iz / nz
			for _, k in kukan do
				best = math.min(best, senKyori(x, z, k[1], k[2], k[3], k[4]))
			end
		end
	end
	return best
end

local function groupNames(prefix: string): { string }
	local found: { [string]: boolean } = {}
	local names = {}
	for _, buhin in list do
		if string.sub(buhin.group, 1, #prefix) == prefix and not found[buhin.group] then
			found[buhin.group] = true
			table.insert(names, buhin.group)
		end
	end
	table.sort(names)
	return names
end

local function shuruiOf(buhin: Iga3Shiro.Buhin): string
	return Iga3Shiro.shuruiOf(buhin.group) or "Fumei"
end

local function hajimari(text: string, prefix: string): boolean
	return string.sub(text, 1, #prefix) == prefix
end

-- 道の障壁の通れる範囲。部品の表とは別に、目印の表と置物の表（Okiba.luau）から作る（Okiba.spec.luau の nyuryokuOf と同じ入力。
-- MichiShohekiService が出撃のたびに作る範囲と同じ四角になる。兵器・罠の置物・ずれて出る将の足場を含む）
local function haniOf(): MichiShoheki.TsukoHani
	local kyoten = {}
	for id, item in mejirushi.kyoten do
		table.insert(kyoten, { id = id, x = item.x, z = item.z, sizeX = item.sizeX, sizeZ = item.sizeZ })
	end
	table.sort(kyoten, function(a, b)
		return a.id < b.id
	end)
	local tsunagari = {}
	for _, item in mejirushi.tsunagari do
		table.insert(tsunagari, { kyotenA = item.kyotenA, kyotenB = item.kyotenB, keiyuten = item.keiyuten or {} })
	end
	local shutsugeki = {}
	for index, chiten in mejirushi.shutsugekiChiten or {} do
		table.insert(shutsugeki, { id = tostring(index), x = chiten.x, z = chiten.z })
	end
	local taihi = {}
	for _, chiten in mejirushi.taihiChiten or {} do
		table.insert(taihi, { id = chiten.id, x = chiten.x, z = chiten.z })
	end
	local rakuseki = {}
	for _, chiten in mejirushi.rakusekiChiten do
		table.insert(
			rakuseki,
			{ id = chiten.id, kyotenA = chiten.kyotenA, kyotenB = chiten.kyotenB, x = chiten.x, z = chiten.z }
		)
	end
	local okimono, mondai = Okiba.resolve(Okiba.listOf(STAGE), { x = 0, z = 0 }, function(ref)
		local item = mejirushi.kyoten[ref]
		return if item then { x = item.x, z = item.z } else nil
	end, function(ref)
		for _, chiiki in mejirushi.daikakeiChiiki do
			if chiiki.id == ref then
				return { x = chiiki.x, z = chiiki.z }
			end
		end
		return nil
	end)
	expect(mondai).toEqual({})
	return MichiShoheki.build({
		kyoten = kyoten,
		tsunagari = tsunagari,
		shutsugeki = shutsugeki,
		taihi = taihi,
		rakuseki = rakuseki,
		okimono = okimono,
	})
end

local hani = haniOf()

-- 部品の水平の箱を、2 スタッド以下の間隔で覆う点
local function hakoTen(buhin: Iga3Shiro.Buhin): { { number } }
	local x0, x1, z0, z1 = Iga3Shiro.hakoOf(buhin)
	local nx = math.max(1, math.ceil((x1 - x0) / 2))
	local nz = math.max(1, math.ceil((z1 - z0) / 2))
	local result = {}
	for ix = 0, nx do
		for iz = 0, nz do
			table.insert(result, { x0 + (x1 - x0) * ix / nx, z0 + (z1 - z0) * iz / nz })
		end
	end
	return result
end

test(
	"同じ構成からは同じ部品が組め、数は上限の内。まとまりの中で名前が重ならず、床に埋まらず、区画の中に収まる",
	function()
		expect(Iga3Shiro.buhinOf(kosei)).toEqual(list)
		expect(Iga3Shiro.VERSION).toBe("2026-12-07.1")
		-- 拠点の陣の飾り 212 を足した（#351。前は 1372）。陣・道・曲輪・本丸の小物 1992 を足した（#347。前は 1584。
		-- 内訳は Iga3Komono.spec.luau）
		-- 罠の地域にかかる拠点の飾り 87 を足した（#373。前は 3576。下の「罠の地域にかかる拠点の飾り」）。戦場に刺さった矢・刀・槍
		-- 292 を足した（#374。下の「戦場に刺さった矢・刀・槍」）
		-- 罠の地域の飾りを、床を覆う巣と柵の巣の増しで 123 にした（2026-12-06.5。前は 87 で 3955）
		-- 管狐の部隊の持ち場（中の櫓台）の床の巣を外し、空いた 1 つを垂れ糸に回して 124（2026-12-07.1）
		expect(#list).toBe(3992)
		expect(#list <= Iga3Shiro.BUHIN_MAX).toBe(true)
		-- 上限は #347 の本文の 4000（前は 2000）
		expect(Iga3Shiro.BUHIN_MAX).toBe(4000)
		-- 構成は書き換えない（小物を置かない四角に、組む間だけ足す分がある）
		local sakeru = #(kosei.sakeru :: { { number } })
		Iga3Shiro.buhinOf(kosei)
		expect(#(kosei.sakeru :: { { number } })).toBe(sakeru)
		local hanX, hanZ = kosei.kukakuSizeX / 2, kosei.kukakuSizeZ / 2
		local katachi = { Block = true, Wedge = true, Cylinder = true, Ball = true }
		local names: { [string]: boolean } = {}
		for _, buhin in list do
			local key = `{buhin.group}/{buhin.name}`
			expect(names[key]).toBe(nil)
			names[key] = true
			expect(buhin.sx >= 0.1 and buhin.sy >= 0.1 and buhin.sz >= 0.1).toBe(true)
			expect(buhin.shape == nil or katachi[buhin.shape] == true).toBe(true)
			if hiratai(buhin) then
				-- 地面の色と道の板と堀の水は、上の面を床から 0.19 までにして残りを床の下へ沈める（伊賀2 の表と同じ作り。
				-- 道の帯は重なりがちらつかないよう 1 本ごとに 0.004 ずつ上げるので、25 本目が 0.18。奥曲輪の道を足す前は
				-- 18 本で 0.152 だった。#340）
				-- 罠の地域の床の巣（#373）だけは、道の帯と曲輪の地面よりはっきり上の 0.3（ちらつかない）
				local jogen = if shuruiOf(buhin) == "Kumonosu" then WanaKazari.KUMONOSU.YUKA_UE else 0.19
				expect(ue(buhin) > 0 and ue(buhin) <= jogen).toBe(true)
			elseif shita(buhin) < (if buhin.pitch or buhin.roll then -0.6 else -0.001) then
				error(`{key} が床に埋まっている（{shita(buhin)}）`)
			end
			local x0, x1, z0, z1 = Iga3Shiro.hakoOf(buhin)
			if not (x0 >= -hanX and x1 <= hanX and z0 >= -hanZ and z1 <= hanZ) then
				error(`{key} が区画の外へ出ている（{x0}, {x1}, {z0}, {z1}）`)
			end
		end
	end
)

test(
	"城壁 5・櫓門 5・隅櫓 6・外周の壁 4 辺・天守 1・地面 3 帯・道に、郭の壁 7・堀 4 区間・明かり・松 40、それに小物（#347）。炎と明かりは伊賀2 の上限の内で、煙は無く、遠くから見せるのは天守だけ",
	function()
		local naiyo = Iga3Shiro.kazuOf(list)
		expect(naiyo.buhin).toBe(#list)
		-- 古い罠と大火計地域を外して、大手門と二の丸門の南の篝火 4・道沿いの篝火 2・石灯籠 2 が増えた（#342。前は 28 と 15）。
		-- 奥曲輪の 3 拠点と道 7 本を足して、道沿いの篝火が 1 つ減り、石灯籠が 3 つ増えた（#340。前は 36 と 21）
		-- 小物（#347）で、連合の本陣と本丸の篝火の炎 4・本丸の石灯籠の明かり 2 が増えた（前は 38 と 20）
		expect({ naiyo.akari, naiyo.honoo, naiyo.kemuri }).toEqual({ 44, 24, 0 })
		-- 上限は伊賀2 の表と同じ値（#283）
		-- 伊賀2 の上限は、抜け道の門の両脇の篝火の 2 つ分だけ上がった（#334。前は 64 と 49）。伊賀3 の割り当てと並びは変えていない
		expect({ Iga3Shiro.AKARI_MAX, Iga3Shiro.HONOO_MAX }).toEqual({ 66, 51 })
		expect({ Iga3Shiro.AKARI_MAX, Iga3Shiro.HONOO_MAX }).toEqual({
			Iga2ShinShiro.AKARI_MAX,
			Iga2ShinShiro.HONOO_MAX,
		})
		expect(naiyo.akari <= Iga3Shiro.AKARI_MAX and naiyo.honoo <= Iga3Shiro.HONOO_MAX).toBe(true)
		expect(naiyo.shurui.Fumei).toBe(nil)
		expect(naiyo.shurui).toEqual({
			Hiratai = 28,
			Jouheki = 286,
			Yaguramon = 260,
			Sumiyagura = 162,
			Tenshu = 87,
			Komono = 369,
			Ki = 160,
			Hori = 20,
			-- 拠点の陣の飾り（#351）
			Jin = 212,
			-- 陣・道・曲輪・本丸の小物（#347。Iga3Komono.spec.luau）: 柵の内と道の端の道具・屋敷と長屋と蔵・物見櫓・竹・
			-- 沢・木戸・櫓門の鯱と狭間
			Dogu = 1061,
			Ie = 306,
			Yagura = 92,
			Take = 372,
			Sawa = 35,
			Kiguchi = 66,
			Kazari = 60,
			-- 罠の地域にかかる拠点の飾り（#373。WanaKazari.luau）
			Kumonosu = 124,
			-- 戦場に刺さった矢・刀・槍（#374。Sasarimono.luau）
			Sasari = 292,
		})
		expect(groupNames("Kabe")).toEqual({
			"KabeHonmaruMon",
			"KabeKarameteMon",
			"KabeKuruwaHonmaruHigashi",
			"KabeKuruwaHonmaruNishi",
			"KabeKuruwaKita",
			"KabeKuruwaNinomaruHigashi",
			"KabeKuruwaNinomaruNishi",
			"KabeKuruwaSannomaruHigashi",
			"KabeKuruwaSannomaruNishi",
			"KabeNinomaruMon",
			"KabeOteMon",
			"KabeSuiMon",
		})
		expect(#groupNames("Yaguramon")).toBe(5)
		expect(groupNames("SotoKabe")).toEqual({ "SotoKabeHigashi", "SotoKabeKita", "SotoKabeMinami", "SotoKabeNishi" })
		expect(groupNames("Tenshu")).toEqual({ "Tenshu" })
		expect(groupNames("Hori")).toEqual({ "Hori1", "Hori2", "Hori3", "Hori4" })
		expect(#groupNames("Matsu")).toBe(40)
		expect(#groupNames("Matsu") <= Iga3Shiro.MATSU_MAX).toBe(true)
		expect({ #groupNames("MonAkari"), #groupNames("Kagaribi"), #groupNames("Toro"), #groupNames("Nobori") }).toEqual({
			5,
			10,
			18,
			27,
		})
		-- 屋敷 7・蔵 6・長屋 3・物見櫓 4 は、通れる範囲の外（#347。焼けていない姿。前は家も物見櫓も無かった）。二重櫓・
		-- 砦の物・開かない門・火事の物と、道沿いの小物の種類の木戸は無い（曲輪の口の木戸は Kiguchi。#347）。拠点の中の物は、
		-- 柵の内の面に沿う陣の飾りと道具だけ
		expect({ #groupNames("Yashiki"), #groupNames("Kura"), #groupNames("Nagaya"), #groupNames("Monomi") }).toEqual({
			7,
			6,
			3,
			4,
		})
		for _, prefix in { "Nijuyagura", "Kido", "Toride", "Taika", "AkazuNoMon" } do
			expect(groupNames(prefix)).toEqual({})
		end
		for _, buhin in list do
			expect(buhin.tooku == true).toBe(buhin.group == "Tenshu")
			-- 炎は篝火（門の両脇と道沿い、連合の本陣と本丸の柵の内。#347）の見えない部品だけで、煙は上げない。炎のほかの
			-- 明かりは石灯籠の火袋だけ（道沿いと、本丸の柵の内）
			if buhin.honoo then
				expect(
					hajimari(buhin.group, "MonAkari")
						or hajimari(buhin.group, "Kagaribi")
						or buhin.group == "DoguRengoJin"
						or buhin.group == "DoguHonmaru"
				).toBe(true)
				expect(hajimari(buhin.name, "Hi")).toBe(true)
				expect(buhin.transparency).toBe(1)
				expect(buhin.honoo.kemuri).toBe(false)
			elseif buhin.akari then
				expect(hajimari(buhin.group, "Toro") or buhin.group == "DoguHonmaru").toBe(true)
				expect(hajimari(buhin.name, "Hibukuro")).toBe(true)
			end
			-- 所属で替える印と紋の面を持つのは、陣の飾りだけ
			if buhin.kyotenIro or buhin.mon then
				expect(shuruiOf(buhin)).toBe("Jin")
			end
		end
		-- 地面は北から、本丸（北の外周の壁〜本丸門の線）・二の丸（〜二の丸門の線）・三の丸（〜外の門の線）。その南は床のまま
		local obi = {}
		for _, buhin in list do
			if buhin.group == "Jimen" then
				table.insert(obi, { buhin.name, buhin.z - buhin.sz / 2, buhin.z + buhin.sz / 2, buhin.sx })
			end
		end
		expect(obi).toEqual({
			{ "Honmaru", -496, -307, 792 },
			{ "Ninomaru", -303, -157, 792 },
			{ "Sannomaru", -153, 63, 792 },
		})
		-- 道の帯は、つながりの区間の数だけ
		local michi = 0
		for _, buhin in list do
			if buhin.group == "Michi" then
				michi += 1
			end
		end
		expect(michi).toBe(#kukan)
	end
)

test(
	"同じ線に並ぶ搦手門・大手門・水門は、1 枚の壁に口が並ぶ。門ごとの壁の化粧は隣の口との真ん中（x -120 と 130）で分かれ、すき間も重なりも無い",
	function()
		local mon = mejirushi.mon :: { Haichi.MonIchi }
		local sen = Mon.senOf(mon)
		expect(#sen).toBe(3)
		for _, item in sen do
			-- 線ごとに、石垣の区間（西の端〜東の端）を西から並べる
			local kukanList: { { number } } = {}
			for _, m in item.mon do
				local nishi, higashi = Mon.hashiOf(m, kosei.kukakuSizeX, mon)
				for _, buhin in list do
					if buhin.group == `Kabe{m.id}` then
						local x0, x1 = Iga3Shiro.hakoOf(buhin)
						-- 受け持ちの外へ出ない（屋根の棟だけ、端から 0.4 出る）
						if x0 < nishi - 0.41 or x1 > higashi + 0.41 then
							error(
								`{buhin.group}/{buhin.name} が受け持ち（{nishi}〜{higashi}）の外（{x0}〜{x1}）`
							)
						end
						expect(math.abs(buhin.z - m.z) <= 8).toBe(true)
						if string.match(buhin.name, "^Ishigaki%d*$") then
							table.insert(kukanList, { x0, x1 })
						end
					end
				end
			end
			table.sort(kukanList, function(a, b)
				return a[1] < b[1]
			end)
			-- 期待する区間: 隅櫓に食い込む端（±374.5）から、口と袖（口の端から 14.5）を除いて、分け目でつながる
			local kitai: { { number } } = {}
			local hajime = -374.5
			for index, m in item.mon do
				local _, higashi = Mon.hashiOf(m, kosei.kukakuSizeX, mon)
				table.insert(kitai, { hajime, m.x - m.haba / 2 - 14.5 })
				table.insert(kitai, { m.x + m.haba / 2 + 14.5, if index == #item.mon then 374.5 else higashi })
				hajime = higashi
			end
			expect(kukanList).toEqual(kitai)
		end
		-- 外の門の線（z 65）の分け目
		local soto = sen[3]
		expect(soto.z).toBe(65)
		expect({ Mon.hashiOf(soto.mon[1], 800, mon) }).toEqual({ -400, -120 })
		expect({ Mon.hashiOf(soto.mon[2], 800, mon) }).toEqual({ -120, 130 })
		expect({ Mon.hashiOf(soto.mon[3], 800, mon) }).toEqual({ 130, 400 })
		-- 隅櫓は、線の両端（区画の縁から 14）に 1 つずつ。同じ線の間の門（大手門）には無い
		expect(groupNames("Sumiyagura")).toEqual({
			"SumiyaguraHonmaruMonHigashi",
			"SumiyaguraHonmaruMonNishi",
			"SumiyaguraKarameteMonNishi",
			"SumiyaguraNinomaruMonHigashi",
			"SumiyaguraNinomaruMonNishi",
			"SumiyaguraSuiMonHigashi",
		})
		for _, buhin in list do
			if Iga3Shiro.shuruiOf(buhin.group) == "Sumiyagura" and buhin.name == "Ishigaki" then
				expect(math.abs(buhin.x)).toBe(386)
			end
		end
	end
)

test(
	"門の口には、扉の高さより下に物を置かない（道と地面の色を除く）。口の上を櫓が渡り、口の両脇に袖が立つ",
	function()
		for _, mon in mejirushi.mon :: { Haichi.MonIchi } do
			local han = mon.haba / 2
			local watari = false
			for _, buhin in list do
				if hiratai(buhin) or not kasanaru(buhin, mon.x - han, mon.x + han, mon.z - 12, mon.z + 12) then
					continue
				end
				if shita(buhin) < Iga3Shiro.KABE_TAKASA then
					error(`{buhin.group}/{buhin.name} が {mon.id} の口にかかる（下の端 {shita(buhin)}）`)
				end
				watari = true
			end
			expect(watari).toBe(true)
		end
		expect(Iga3Shiro.KABE_TAKASA).toBe(Config.Mon.Takasa)
	end
)

test(
	"道（つながりの線）の上と拠点の範囲の中には、扉の高さより下に物を置かない。天守は拠点と道の外の本丸の北東で、上の端 110 以上",
	function()
		for _, buhin in list do
			if hiratai(buhin) then
				continue
			end
			local key = `{buhin.group}/{buhin.name}`
			for id, item in mejirushi.kyoten do
				-- 範囲の縁から 2 までは許す。本丸の範囲（90 × 90）の南の縁は本丸門の線から 5 しか無く、門の袖の石の台
				-- （線から 6.5。高さ 6）が 1.5、壁の化粧の屋根の軒が 0.2 かかる。ほかの拠点は門の線から 30 以上離れている
				local hx, hz = item.sizeX / 2 - 2, item.sizeZ / 2 - 2
				-- 扉の高さより上の物（本丸門の櫓の床と軒）は、頭の上を渡るだけ
				if
					shita(buhin) < Iga3Shiro.KABE_TAKASA
					and kasanaru(buhin, item.x - hx, item.x + hx, item.z - hz, item.z + hz)
				then
					error(`{key} が拠点 {id} の範囲にかかる`)
				end
			end
			if shita(buhin) < Iga3Shiro.KABE_TAKASA and michiKyori(buhin) < Iga2ShinShiro.MICHI_AKI then
				error(`{key} が道の上にかかる（中心線まで {michiKyori(buhin)}）`)
			end
		end
		local takasa = 0
		local honmaru = mejirushi.kyoten.Honmaru
		for _, buhin in list do
			if buhin.group == "Tenshu" then
				takasa = math.max(takasa, ue(buhin))
				-- 敵軍の本陣（本丸）の北東（#283。前は北西）。本丸門の線より北で、北の外周の壁と二の丸の北の壁（z -455）より南
				local x0, x1, z0, z1 = Iga3Shiro.hakoOf(buhin)
				expect(x0 > honmaru.x + honmaru.sizeX / 2 + 20).toBe(true)
				expect(z1 < -305 - 12).toBe(true)
				expect(z0 > Iga3Shiro.KURUWA_KITA + 5.2).toBe(true)
				expect(x1 < kosei.kukakuSizeX / 2 - 100).toBe(true)
				expect(michiKyori(buhin) > 40).toBe(true)
			end
		end
		-- 三段の高石垣（高さ 40）に五重。鯱の上の端が 115
		expect(takasa >= 110 and takasa <= 120).toBe(true)
	end
)

test(
	"サーバーが出撃のたびに置く物（出撃地点・攻城兵器・部隊の出る場所。罠の置物と大火計地域は #342 で外して無い）に、平たい物のほかの部品がかからない",
	function()
		-- { 名前, x, z, 半分の幅 }
		local mono: { { any } } = {}
		for index, chiten in mejirushi.shutsugekiChiten :: { Haichi.ShutsugekiIchi } do
			table.insert(mono, { `出撃地点 {index}`, chiten.x, chiten.z, 4 })
		end
		-- 兵器の周りは、模型の広がり（残骸を含む。#311。前は決め打ちの 8 で、井楼の残骸 約 16・投石機の腕 約 13 がはみ出した）
		local haba: { [string]: number } = {}
		for _, heiki in Heiki.listOf(STAGE) do
			haba[heiki.id] = Iga3Shiro.sakeruOf(heiki.mitame, Iga3Shiro.SAKERU_HEIKI)
			expect(haba[heiki.id] >= OkimonoMitame.hankeiOf(heiki.mitame)).toBe(true)
			table.insert(mono, { `兵器 {heiki.id}`, heiki.x, heiki.z, haba[heiki.id] })
		end
		-- 6 段の兵器（ID は Seiro）は、井楼（16）から衝車（12）に替えた（#344）。空けが狭くなっても、城の部品の並びは
		-- 変わらない（下の数と版が前のまま）
		expect(haba).toEqual({ Tosekiki = 13, Shosha = 12, Hiyadai = 10, Seiro = 12 })
		expect(#Heiki.listOf(STAGE)).toBe(4)
		local chiiki: { [string]: Haichi.DaikakeiIchi } = {}
		for _, item in mejirushi.daikakeiChiiki do
			chiiki[item.id] = item
		end
		-- 罠の表に行があれば、その置物も、模型の広がり（残骸を含む。#313 で大きくした）まで見る（伊賀3 は行が無い。#342）
		local wana = Wana.get(STAGE)
		expect(wana).toBe(nil)
		expect(next(chiiki)).toBe(nil)
		for _, teigi in if wana then wana.list else {} do
			local c = chiiki[teigi.chiiki]
			local han = Iga3Shiro.sakeruOf(teigi.mitame, Iga3Shiro.SAKERU_HOKA)
			expect(han >= OkimonoMitame.hankeiOf(teigi.mitame)).toBe(true)
			table.insert(mono, { `罠の置物 {teigi.id}`, c.x + teigi.okimono.x, c.z + teigi.okimono.z, han })
		end
		-- 罠の置物 4 種の空けは、模型の広がり（残骸を含む）を覆う（前のこの検査は決め打ちの 4 で、篝のほかの残骸 4.1〜4.9 が
		-- はみ出していた。#304 の side 2）
		local wanaHaba: { [string]: number } = {}
		for _, mitame in { "Rakuseki", "AburaTsubo", "Kagari", "KayakuTaru" } do
			wanaHaba[mitame] = Iga3Shiro.sakeruOf(mitame, Iga3Shiro.SAKERU_HOKA)
			expect(wanaHaba[mitame] >= OkimonoMitame.hankeiOf(mitame)).toBe(true)
		end
		expect(wanaHaba).toEqual({ Rakuseki = 7, AburaTsubo = 6, Kagari = 6, KayakuTaru = 6 })
		for _, butai in haichi.butai do
			local kyoten = mejirushi.kyoten[butai.kyoten]
			local zure = butai.deruZure
			if zure then
				table.insert(mono, { `部隊 {butai.id} の出る場所`, kyoten.x + zure.x, kyoten.z + zure.z, 4 })
			end
		end
		expect(#mono).toBe(4 + 4 + 5)
		for _, buhin in list do
			if hiratai(buhin) then
				continue
			end
			for _, item in mono do
				local x, z, han = item[2], item[3], item[4]
				if kasanaru(buhin, x - han, x + han, z - han, z + han) then
					error(`{buhin.group}/{buhin.name} が {item[1]}（{x}, {z}）にかかる`)
				end
			end
			-- 大火計地域（地面の枠）の中に、扉の高さより下の物を置かない
			for id, c in chiiki do
				if
					shita(buhin) < Iga3Shiro.KABE_TAKASA
					and kasanaru(buhin, c.x - c.sizeX / 2, c.x + c.sizeX / 2, c.z - c.sizeZ / 2, c.z + c.sizeZ / 2)
				then
					error(`{buhin.group}/{buhin.name} が大火計地域 {id} にかかる`)
				end
			end
		end
	end
)

local function maru(value: number): number
	return math.floor(value * 10 + 0.5) / 10
end

-- 櫓 → 脇に立つ門と、門の中心から見た側（+1 は東、-1 は西）
local YAGURA_MON: { [string]: { mon: string, muki: number } } = {
	NinoYaguraNishi = { mon = "KarameteMon", muki = 1 },
	NinoYaguraHigashi = { mon = "OteMon", muki = -1 },
}

-- 見た目の種類 mitame の、状態 jotai の模型の箱（足もとの真ん中から。x0, x1, z0, z1, 下の端, 上の端）
local function mokeiHakoOf(mitame: string, jotai: string): (number, number, number, number, number, number)
	local katachi = OkimonoMitame.katachiOf(mitame, jotai) :: OkimonoMitame.Katachi
	local x0, x1, z0, z1, y0, y1 = math.huge, -math.huge, math.huge, -math.huge, math.huge, -math.huge
	for _, buhin in katachi.buhin do
		local a, b, c, d = Iga3Shiro.hakoOf(buhin)
		local lo, hi = Iga3Shiro.takasaOf(buhin)
		x0, x1, z0, z1 = math.min(x0, a), math.max(x1, b), math.min(z0, c), math.max(z1, d)
		y0, y1 = math.min(y0, lo), math.max(y1, hi)
	end
	return x0, x1, z0, z1, y0, y1
end

-- まとまり group の部品のうち、名前が prefix で始まるものの箱（x0, x1, z0, z1, 下の端, 上の端）
local function groupHakoOf(group: string, prefix: string): (number, number, number, number, number, number)
	local x0, x1, z0, z1, y0, y1 = math.huge, -math.huge, math.huge, -math.huge, math.huge, -math.huge
	for _, buhin in list do
		if buhin.group == group and hajimari(buhin.name, prefix) then
			local a, b, c, d = Iga3Shiro.hakoOf(buhin)
			x0, x1, z0, z1 = math.min(x0, a), math.max(x1, b), math.min(z0, c), math.max(z1, d)
			y0, y1 = math.min(y0, shita(buhin)), math.max(y1, ue(buhin))
		end
	end
	return x0, x1, z0, z1, y0, y1
end

test(
	"櫓 2 つ（サーバーが置く）は、外の門の線の壁の上に台なしで載る。搦手門の東脇と大手門の西脇の、櫓門の屋根の端のすぐ外（門の中心から 42。30 以内は櫓門の体の中）。屋根は櫓門の屋根の棟より低い。通れる範囲の外で、小物と松は瓦礫の広がりの外（#311）",
	function()
		local yagura = Heiki.yaguraListOf(STAGE)
		expect(#yagura).toBe(2)
		local sen = Mon.senOf(mejirushi.mon :: any)
		local soto = sen[#sen].z
		local mon: { [string]: Haichi.MonIchi } = {}
		for _, item in mejirushi.mon :: { Haichi.MonIchi } do
			mon[item.id] = item
		end
		for _, item in yagura do
			expect(item.mitame).toBe("Kabeyagura")
			local x0, x1, z0, z1, y0, y1 = mokeiHakoOf(item.mitame, "Tatsu")
			-- 足もとは 10.1 四方で、壁の化粧の屋根の幅（壁の厚み + 6.4 = 10.4）に収まる
			local han = math.max(-x0, x1, -z0, z1)
			expect(han > 5 and han <= (Iga3Shiro.KABE_ATSUSA + 6.4) / 2).toBe(true)
			-- 壁の線の上
			expect(item.z).toBe(soto)
			local waki = YAGURA_MON[item.id]
			local m = mon[waki.mon]
			expect(m.z).toBe(soto)
			-- 門の中心から 42。櫓門の体（漆喰の体）は口の真ん中から 30 まであり、屋根の端（鬼瓦）は 36.2 まで。30 以内には置けない
			local dx = (item.x - m.x) * waki.muki
			expect(dx).toBe(42)
			local group = `Yaguramon{m.id}`
			local tx0, tx1 = groupHakoOf(group, "Yagura")
			expect({ maru(tx0 - m.x), maru(tx1 - m.x) }).toEqual({ -30, 30 })
			local gx0, gx1 = groupHakoOf(group, "")
			local yaneHan = math.max(m.x - gx0, gx1 - m.x)
			expect(maru(yaneHan)).toBe(36.2)
			-- 櫓門の屋根の端とのすき間は 0.5〜1.5（食い込まず、離れすぎない）
			local sukima = dx - han - yaneHan
			expect(sukima > 0.5 and sukima < 1.5).toBe(true)
			-- 足もとの下に、その門の壁の漆喰が端から端まであり、漆喰の上の端から積む（台なし）
			local kabe = false
			for _, buhin in list do
				if buhin.group == `Kabe{m.id}` and hajimari(buhin.name, "Shikkui") then
					local a, b = Iga3Shiro.hakoOf(buhin)
					if a <= item.x - han and b >= item.x + han then
						kabe = true
						expect(maru(ue(buhin))).toBe(OkimonoMitame.KABEYAGURA_NORI)
					end
				end
			end
			expect(kabe).toBe(true)
			expect(maru(y0)).toBe(OkimonoMitame.KABEYAGURA_NORI)
			-- 屋根は櫓門の屋根の棟（44.7）より低く、壁の屋根（26.6）より 15 以上高い
			local _, _, _, _, _, mune = groupHakoOf(group, "YaneA")
			expect(maru(mune)).toBe(44.7)
			local _, _, _, _, _, kabeUe = groupHakoOf(`Kabe{m.id}`, "YaneA")
			expect(maru(kabeUe)).toBe(26.6)
			expect(y1 < mune and y1 > kabeUe + 15).toBe(true)
			-- 石垣の根の 2 段（合わせて高さ 5.3）が壁の屋根を包む
			local katachi = OkimonoMitame.katachiOf(item.mitame, "Tatsu") :: OkimonoMitame.Katachi
			local _, neUe = Iga3Shiro.takasaOf(katachi.buhin[2])
			expect({ katachi.buhin[1].name, katachi.buhin[2].name }).toEqual({ "Ishigaki", "Ishigaki2" })
			expect(neUe > kabeUe).toBe(true)
			local sakeru = Iga3Shiro.sakeruOf(item.mitame, Iga3Shiro.SAKERU_YAGURA)
			for _, buhin in list do
				if hiratai(buhin) then
					continue
				end
				-- 足もとにかかる城の部品は、その門の壁だけ（櫓門・隅櫓・松は食い込まない）
				if kasanaru(buhin, item.x - han, item.x + han, item.z - han, item.z + han) then
					expect(buhin.group).toBe(`Kabe{m.id}`)
				end
				-- 小物と松は、瓦礫の広がり（模型の広がり）の外
				local shurui = shuruiOf(buhin)
				if shurui == "Komono" or shurui == "Ki" then
					expect(kasanaru(buhin, item.x - sakeru, item.x + sakeru, item.z - sakeru, item.z + sakeru)).toBe(
						false
					)
				end
			end
			-- 通れる範囲（拠点・道・足場）の外。足もとの四隅と辺の真ん中のどこも入らない
			for _, ten in
				{ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 }, { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 }, { 0, 0 } }
			do
				expect(MichiShoheki.contains(hani, item.x + ten[1] * han, item.z + ten[2] * han, -2)).toBe(false)
			end
		end
		expect(Iga3Shiro.sakeruOf("Kabeyagura", Iga3Shiro.SAKERU_YAGURA)).toBe(8)
	end
)

test(
	"郭の南北の壁は、地図の郭の東西の端（本丸 x ±90・二の丸 x ±210・三の丸 x ±310）を自分の門の線から北へ走り、二の丸の北の壁（z -455）が東西に閉じる。断面は門の壁の化粧と同じで、端は突き当たる壁か天守の台の中に隠れる（#283）",
	function()
		-- まとまりの石垣の箱（x0, x1, z0, z1）。北から
		local function ishigakiOf(group: string): { { number } }
			local result = {}
			for _, buhin in list do
				if buhin.group == group and string.match(buhin.name, "^Ishigaki%d*$") then
					local x0, x1, z0, z1 = Iga3Shiro.hakoOf(buhin)
					table.insert(result, { maru(x0), maru(x1), maru(z0), maru(z1) })
				end
			end
			table.sort(result, function(a, b)
				return a[3] < b[3]
			end)
			return result
		end
		local sen = Mon.senOf(mejirushi.mon :: { Haichi.MonIchi })
		expect({ sen[1].z, sen[2].z, sen[3].z }).toEqual({ -305, -155, 65 })
		expect(Iga3Shiro.KURUWA).toEqual({
			{ name = "Honmaru", x = 90, kita = "Kabe" },
			{ name = "Ninomaru", x = 210, kita = "Kado" },
			{ name = "Sannomaru", x = 310, kita = "Soto" },
		})
		expect(Iga3Shiro.KURUWA_KITA).toBe(-455)
		-- 本丸: 本丸門の線（壁の真ん中）から二の丸の北の壁の真ん中まで。東は天守の台で切れる
		expect(ishigakiOf("KabeKuruwaHonmaruNishi")).toEqual({ { -95, -85, -455, -305 } })
		expect(ishigakiOf("KabeKuruwaHonmaruHigashi")).toEqual({ { 85, 95, -455, -438 }, { 85, 95, -382, -305 } })
		-- 二の丸: 二の丸門の線から、北の壁の端を受ける角（屋根の半分の幅 5.2 だけ北へ出す）まで
		expect(ishigakiOf("KabeKuruwaNinomaruNishi")).toEqual({ { -215, -205, -460.2, -155 } })
		expect(ishigakiOf("KabeKuruwaNinomaruHigashi")).toEqual({ { 205, 215, -460.2, -155 } })
		-- 三の丸: 外の門の線から、北の外周の壁の化粧の中（区画の縁から 3）まで
		expect(ishigakiOf("KabeKuruwaSannomaruNishi")).toEqual({ { -315, -305, -497, 65 } })
		expect(ishigakiOf("KabeKuruwaSannomaruHigashi")).toEqual({ { 305, 315, -497, 65 } })
		expect(ishigakiOf("KabeKuruwaKita")).toEqual({ { -210, 210, -460, -450 } })
		-- 断面（石垣・石垣の上・漆喰の高さと厚み、屋根の上の端）は、門の壁の化粧と同じ
		local function danmenOf(group: string): { any }
			local result: { any } = {}
			local top = 0
			for _, name in { "Ishigaki", "IshigakiUe", "Shikkui" } do
				for _, buhin in list do
					if buhin.group == group and buhin.name == name then
						table.insert(result, { name, shita(buhin), buhin.sy, buhin.sz, buhin.material })
					end
				end
			end
			for _, buhin in list do
				if buhin.group == group and hajimari(buhin.name, "Yane") then
					top = math.max(top, ue(buhin))
				end
			end
			table.insert(result, maru(top))
			return result
		end
		local moto = danmenOf("KabeOteMon")
		expect(#moto).toBe(4)
		for _, group in groupNames("KabeKuruwa") do
			expect(danmenOf(group)).toEqual(moto)
		end
		-- 天守の台の二段目（一辺 60・上の端 29）が、切れた本丸の東の壁の端を、幅ごと包む
		local dai: Iga3Shiro.Buhin? = nil
		for _, buhin in list do
			if buhin.group == "Tenshu" and buhin.name == "Ishigaki2" then
				dai = buhin
			end
		end
		local x0, x1, z0, z1 = Iga3Shiro.hakoOf(dai :: Iga3Shiro.Buhin)
		expect({ x0, x1, z0, z1 }).toEqual({ 84, 144, -440, -380 })
		expect(ue(dai :: Iga3Shiro.Buhin) > 27.1).toBe(true)
		expect(x0 <= 90 - 5.2 and x1 >= 90 + 5.2).toBe(true)
		expect(z0 < -438 and z1 > -382).toBe(true)
	end
)

test(
	"堀は外の門の線の南（z 78〜104）に、三の丸の幅で東西に 1 本。平たい水の板に低い岸の石を回し、門へ入る 3 本の道の所は切れて土橋になる（#283。大手門の前は、火の堀の地域と罠の置物の足場を外して、道の幅だけの切れ目になった。#342）",
	function()
		local soto = Mon.senOf(mejirushi.mon :: { Haichi.MonIchi })[3]
		local z0 = soto.z + Iga3Shiro.HORI_TEMAE
		local z1 = z0 + Iga3Shiro.HORI_HABA
		expect({ z0, z1 }).toEqual({ 78, 104 })
		local hashi = Iga3Shiro.KURUWA[3].x
		local kishi = Iga3Shiro.HORI_KISHI
		local mizu: { { number } } = {}
		local ishi = 0
		for _, buhin in list do
			if shuruiOf(buhin) ~= "Hori" then
				continue
			end
			local x0, x1, bz0, bz1 = Iga3Shiro.hakoOf(buhin)
			expect(x0 >= -hashi and x1 <= hashi).toBe(true)
			if buhin.name == "Mizu" then
				expect(hiratai(buhin)).toBe(true)
				expect(maru(ue(buhin))).toBe(Iga3Shiro.HORI_MIZU_UE)
				expect({ bz0, bz1 }).toEqual({ z0, z1 })
				table.insert(mizu, { maru(x0), maru(x1) })
			else
				-- 岸の石は低い（跳ばずに越えられる高さ。通れる範囲の外なので、歩く所からは柵の向こう）
				ishi += 1
				expect({ shita(buhin), ue(buhin) }).toEqual({ 0, Iga3Shiro.HORI_KISHI_TAKASA })
				expect(Iga3Shiro.HORI_KISHI_TAKASA <= 1.5).toBe(true)
				expect(bz0 >= z0 - kishi - 1e-6 and bz1 <= z1 + kishi + 1e-6).toBe(true)
			end
		end
		table.sort(mizu, function(a, b)
			return a[1] < b[1]
		end)
		expect(mizu).toEqual({ { -307.8, -272.2 }, { -211.8, -28.2 }, { 28.2, 231.8 }, { 297.2, 307.8 } })
		expect(ishi).toBe(4 * #mizu)
		-- 門の口の前（口の幅）は空いている
		for _, mon in soto.mon do
			for _, item in mizu do
				expect(item[2] < mon.x - mon.haba / 2 or item[1] > mon.x + mon.haba / 2).toBe(true)
			end
		end
	end
)

test(
	"郭の壁・堀・松・天守・隅櫓は、水平の箱のどこも道の障壁の通れる範囲（拠点・道・足場）の外で、柵と岩壁の厚みにもかからない（食い込み 0。#283）",
	function()
		expect(hani.mondai).toEqual({})
		-- 足場と通路（拠点と道の外に置く物へ寄る四角）も範囲に入っている。今は出撃地点の足場だけ（兵器とずれて出る将は
		-- 拠点か道の中。罠の置物 4 つの足場は #342 で外した。前は 8 以上）
		local ashiba: { string } = {}
		for _, shikaku in hani.shikaku do
			if shikaku.kind == "Ashiba" or shikaku.kind == "Tsuro" then
				table.insert(ashiba, shikaku.id)
			end
		end
		expect(ashiba).toEqual({ "Ashiba:Shutsugeki" })
		local atsusa = Config.MichiShoheki.Atsusa
		local kazu: { [string]: number } = {}
		for _, buhin in list do
			local shurui = shuruiOf(buhin)
			local kuruwa = hajimari(buhin.group, "KabeKuruwa")
			if not (kuruwa or shurui == "Hori" or shurui == "Ki" or shurui == "Tenshu" or shurui == "Sumiyagura") then
				continue
			end
			local key = if kuruwa then "Kuruwa" else shurui
			kazu[key] = (kazu[key] or 0) + 1
			for _, ten in hakoTen(buhin) do
				-- 範囲の中か、範囲の縁から柵の厚み（4）までの内
				if MichiShoheki.contains(hani, ten[1], ten[2], -atsusa) then
					error(
						`{buhin.group}/{buhin.name} が通れる範囲か道の障壁の壁にかかる（{ten[1]}, {ten[2]}）`
					)
				end
			end
		end
		expect(kazu).toEqual({ Kuruwa = 48, Hori = 20, Ki = 160, Tenshu = 87, Sumiyagura = 162 })
	end
)

test(
	"松は高さ 28 以上で、天守・城壁・櫓門・隅櫓・堀と、サーバーが置く櫓（壁の上。模型の広がり）に重ならない（#283・#311）",
	function()
		local yagura = Heiki.yaguraListOf(STAGE)
		local takasa: { [string]: number } = {}
		for _, matsu in list do
			if shuruiOf(matsu) ~= "Ki" then
				continue
			end
			takasa[matsu.group] = math.max(takasa[matsu.group] or 0, ue(matsu))
			local x0, x1, z0, z1 = Iga3Shiro.hakoOf(matsu)
			for _, buhin in list do
				local shurui = shuruiOf(buhin)
				if shurui == "Ki" or shurui == "Komono" or hiratai(buhin) then
					continue
				end
				if kasanaru(buhin, x0, x1, z0, z1) then
					error(`{matsu.group}/{matsu.name} が {buhin.group}/{buhin.name} に重なる`)
				end
			end
			for _, item in yagura do
				local han = OkimonoMitame.hankeiOf(item.mitame)
				expect(x0 < item.x + han and x1 > item.x - han and z0 < item.z + han and z1 > item.z - han).toBe(false)
			end
		end
		local kazu = 0
		for _, top in takasa do
			kazu += 1
			expect(top >= 28 and top <= 46).toBe(true)
		end
		expect(kazu).toBe(40)
	end
)

test(
	"通路の中の小物（門の両脇と道沿いの篝火・石灯籠・幟）は通れる範囲の中で、道の中心線から KOMONO_AKI 以上離れ、太さが KOMONO_FUTOSA 以下。拠点の中と、兵器・罠の置物へ寄る足場と通路には無い（#283）",
	function()
		local kazu = 0
		for _, buhin in list do
			if shuruiOf(buhin) ~= "Komono" then
				continue
			end
			kazu += 1
			local key = `{buhin.group}/{buhin.name}`
			-- 道の上を渡る材（木戸）は無い
			expect(ue(buhin) < Iga3Shiro.KABE_TAKASA).toBe(true)
			local x0, x1, z0, z1 = Iga3Shiro.hakoOf(buhin)
			if x1 - x0 > Iga2ShinShiro.KOMONO_FUTOSA + 1e-6 or z1 - z0 > Iga2ShinShiro.KOMONO_FUTOSA + 1e-6 then
				error(`{key} が太い（{x1 - x0} × {z1 - z0}）`)
			end
			if michiKyori(buhin) < Iga2ShinShiro.KOMONO_AKI then
				error(`{key} が道の中心に近い（{michiKyori(buhin)}）`)
			end
			for _, ten in { { x0, z0 }, { x1, z0 }, { x1, z1 }, { x0, z1 }, { buhin.x, buhin.z } } do
				if not MichiShoheki.contains(hani, ten[1], ten[2], 0) then
					error(`{key} が通れる範囲の外にある（{ten[1]}, {ten[2]}）`)
				end
				for _, s in hani.shikaku do
					if s.kind == "Ashiba" or s.kind == "Tsuro" then
						local dx, dz = ten[1] - s.x, ten[2] - s.z
						local u, v = dx * s.ux + dz * s.uz, -dx * s.uz + dz * s.ux
						if math.abs(u) < s.hu and math.abs(v) < s.hv then
							error(`{key} が足場 {s.id} の中にある`)
						end
					end
				end
			end
		end
		expect(kazu).toBe(369)
		-- 門の扉の両脇の篝火は、攻め寄せる側（南）の、口の幅の内。5 つの門とも 2 つ（前は、大手門と二の丸門の南が大火計地域
		-- （火の堀・爆破罠）で置けなかった。#342）。本丸門の北は本丸の範囲なので、南の篝火だけ
		local hi: { [string]: number } = {}
		for _, mon in mejirushi.mon :: { Haichi.MonIchi } do
			hi[mon.id] = 0
			for _, buhin in list do
				if buhin.group == `MonAkari{mon.id}` and buhin.honoo then
					hi[mon.id] += 1
					expect(math.abs(buhin.x - mon.x) < mon.haba / 2).toBe(true)
					expect(buhin.z - mon.z > 12 and buhin.z - mon.z < 20).toBe(true)
				end
			end
		end
		expect(hi).toEqual({ KarameteMon = 2, OteMon = 2, SuiMon = 2, NinomaruMon = 2, HonmaruMon = 2 })
	end
)

-- 見通しを遮る箱（向きのある水平の四角と、下の端・上の端の高さ）: 道の障壁の壁（柵は上の端 19、岩壁は 21.25 まで）、天守の
-- ほかの城の部品（外接の箱。屋根のくさびも箱で数えるので、実際より少し広く遮る）、閉じた門の扉
type Saegiri = {
	x: number,
	z: number,
	ux: number,
	uz: number,
	hu: number,
	hv: number,
	y0: number,
	y1: number,
	-- 城の部品のまとまりの名前（道の障壁の壁と門の扉は nil）
	group: string?,
}

local function saegiriOf(): { Saegiri }
	local result: { Saegiri } = {}
	for _, kabe in MichiShoheki.kabeBuhinOf(hani) do
		table.insert(result, {
			x = kabe.x,
			z = kabe.z,
			ux = kabe.ux,
			uz = kabe.uz,
			hu = kabe.nagasa / 2 + 0.3,
			hv = kabe.atsusa / 2,
			y0 = 0,
			y1 = kabe.ue,
		})
	end
	for _, buhin in list do
		if buhin.group ~= "Tenshu" and not hiratai(buhin) then
			local x0, x1, z0, z1 = Iga3Shiro.hakoOf(buhin)
			table.insert(result, {
				x = (x0 + x1) / 2,
				z = (z0 + z1) / 2,
				ux = 1,
				uz = 0,
				hu = (x1 - x0) / 2,
				hv = (z1 - z0) / 2,
				y0 = shita(buhin),
				y1 = ue(buhin),
				group = buhin.group,
			})
		end
	end
	for _, mon in mejirushi.mon :: { Haichi.MonIchi } do
		table.insert(result, {
			x = mon.x,
			z = mon.z,
			ux = 1,
			uz = 0,
			hu = mon.haba / 2,
			hv = Config.Mon.Atsusa / 2,
			y0 = 0,
			y1 = Config.Mon.Takasa,
		})
	end
	return result
end

-- 目 (ex, ey, ez) から点 (tx, ty, tz) への線分が、遮る箱のどれかを通るか。nozoku は数えないまとまり（点の載っている建物）
local function saegiru(
	saegiri: { Saegiri },
	ex: number,
	ey: number,
	ez: number,
	tx: number,
	ty: number,
	tz: number,
	nozoku: string?
): boolean
	local dx, dy, dz = tx - ex, ty - ey, tz - ez
	for _, o in saegiri do
		if nozoku and o.group == nozoku then
			continue
		end
		local px, pz = ex - o.x, ez - o.z
		local s0, s1 = 0, 0.999
		local soto = false
		for _, jiku in
			{
				{ px * o.ux + pz * o.uz, dx * o.ux + dz * o.uz, o.hu },
				{ -px * o.uz + pz * o.ux, -dx * o.uz + dz * o.ux, o.hv },
			}
		do
			local p, d, h = jiku[1], jiku[2], jiku[3]
			if math.abs(d) < 1e-9 then
				soto = soto or math.abs(p) > h
			else
				local a, b = (-h - p) / d, (h - p) / d
				s0, s1 = math.max(s0, math.min(a, b)), math.min(s1, math.max(a, b))
			end
		end
		if not soto and s0 <= s1 then
			local ya, yb = ey + dy * s0, ey + dy * s1
			if math.min(ya, yb) < o.y1 and math.max(ya, yb) > o.y0 then
				return true
			end
		end
	end
	return false
end

test(
	"本陣の 1 番・2 番の出撃地点と真ん中から北を見ると、目の高さ 5 で、天守の三重目から上の南の面の 9 割以上と鯱が、手前の柵・岩壁・門の櫓・城壁・松の上に見える（#283）",
	function()
		-- 操作キャラの目の高さ（全高 5）。カメラは体の後ろの高い所にあるので、実際はこれより下の重まで写る
		local ME = 5
		local chiten = mejirushi.shutsugekiChiten :: { Haichi.ShutsugekiIchi }
		-- 1 人で出た操作キャラは 1 番の出撃地点（いちばん西）に立つ。天守は、そこから大手門の櫓の東を抜ける向きにある
		expect({ chiten[1].x, chiten[1].z }).toEqual({ -18, 445 })
		expect({ chiten[2].x, chiten[2].z }).toEqual({ -6, 445 })
		local honjin = mejirushi.kyoten.RengoJin
		local me = { { chiten[1].x, chiten[1].z }, { chiten[2].x, chiten[2].z }, { honjin.x, chiten[1].z } }
		local saegiri = saegiriOf()
		expect(#saegiri > 1000).toBe(true)
		local kai: { [string]: Iga3Shiro.Buhin } = {}
		local shachi: { Iga3Shiro.Buhin } = {}
		local dai = 0
		for _, buhin in list do
			if buhin.group == "Tenshu" then
				if string.match(buhin.name, "^Kai%d$") then
					kai[buhin.name] = buhin
				elseif hajimari(buhin.name, "Shachi") then
					table.insert(shachi, buhin)
				elseif hajimari(buhin.name, "Ishigaki") then
					dai = math.max(dai, ue(buhin))
				end
			end
		end
		-- 台（三段の高石垣）の上の端 40 に五重。三重目は高さ 68.4 から
		expect(dai).toBe(40)
		expect(maru(shita(kai.Kai3))).toBe(68.4)
		expect(kai.Kai6).toBe(nil)
		expect(#shachi).toBe(2)
		for _, m in me do
			for _, name in { "Kai3", "Kai4", "Kai5" } do
				local buhin = kai[name]
				local x0, x1, _, z1 = Iga3Shiro.hakoOf(buhin)
				local zenbu, mieru = 0, 0
				local y = shita(buhin) + 0.5
				while y < ue(buhin) do
					local x = x0 + 0.5
					while x < x1 do
						zenbu += 1
						-- 南の面（本陣の側）
						if not saegiru(saegiri, m[1], ME, m[2], x, y, z1) then
							mieru += 1
						end
						x += 1
					end
					y += 1
				end
				if mieru < zenbu * 0.9 then
					error(`({m[1]}, {m[2]}) から天守の {name} が {mieru} / {zenbu} しか見えない`)
				end
			end
			for _, buhin in shachi do
				expect(saegiru(saegiri, m[1], ME, m[2], buhin.x, buhin.y, buhin.z)).toBe(false)
			end
		end
	end
)

-- 兵器 id を護衛する隊が止まる所（手前の拠点の中心から来て、兵器の OkimonoTemae 手前。Hoshin.okimonoTemaeOf と同じ）
local function goeiIchiOf(id: string): (number, number)
	local heiki = Heiki.get(STAGE, id) :: Heiki.Teigi
	local kyoten = mejirushi.kyoten[heiki.kyoten]
	local dx, dz = kyoten.x - heiki.x, kyoten.z - heiki.z
	local kyori = math.sqrt(dx * dx + dz * dz)
	local temae = Config.Hoshin.OkimonoTemae
	return heiki.x + dx / kyori * temae, heiki.z + dz / kyori * temae
end

test(
	"投石機は、西の竹林の拠点の中心・拠点の中の東西の端寄り・通常のカメラの位置（中心の 12.5 南）から北を見て、模型の足もとから上の端まで全部見える（#311。前は壁に囲まれた足場で、どこからも見えなかった）",
	function()
		-- 操作キャラの目の高さ（全高 5）と、体の後ろの高い所のカメラ（後ろ 12.5・高さ 11 の見積もり）
		local ME = 5
		local tosekiki = Heiki.get(STAGE, "Tosekiki") :: Heiki.Teigi
		expect({ tosekiki.x, tosekiki.z }).toEqual({ -244, 110 })
		local take = mejirushi.kyoten.NishiTake
		-- 拠点の範囲の外（北）。拠点の中心から 80 以内
		expect(tosekiki.z < take.z - take.sizeZ / 2).toBe(true)
		expect(math.sqrt((tosekiki.x - take.x) ^ 2 + (tosekiki.z - take.z) ^ 2) < 80).toBe(true)
		local saegiri = saegiriOf()
		local katachi = OkimonoMitame.katachiOf(tosekiki.mitame, "Mamoru") :: OkimonoMitame.Katachi
		local ue0 = 0
		for _, buhin in katachi.buhin do
			local _, top = Iga3Shiro.takasaOf(buhin)
			ue0 = math.max(ue0, top)
		end
		expect(ue0 > 9 and ue0 < 11).toBe(true)
		local me = {
			{ take.x, ME, take.z },
			{ take.x, 11, take.z + 12.5 },
			{ take.x, ME, take.z + 40 },
			{ take.x - 20, ME, take.z - 20 },
			{ take.x + 30, ME, take.z + 20 },
		}
		for _, m in me do
			-- 模型の真ん中の柱（足もとから上の端）と、広がりの半分だけ東西にずらした柱
			for _, zure in { 0, -6, 6 } do
				local y = 0.5
				while y < ue0 do
					if saegiru(saegiri, m[1], m[2], m[3], tosekiki.x + zure, y, tosekiki.z) then
						error(`({m[1]}, {m[2]}, {m[3]}) から投石機の高さ {y}（ずれ {zure}）が見えない`)
					end
					y += 1
				end
			end
		end
		-- 前の場所（図の -235, 260）は、同じ所から見えなかった（道の障壁の壁の陰）
		expect(saegiru(saegiri, take.x, ME, take.z, -235, 5, 260)).toBe(true)
	end
)

-- 通常のカメラ（Roblox 標準のカメラ。操作キャラの後ろ・北向き）で、画面の中の位置を計算する（#311 の PM判断 2026-12-05 17:15
-- 「置く前に、立っている櫓と投石機が 1 画面に入り、左上の拠点の札と右上のミニマップに隠れないことを数で確かめる」）。
-- - 表示域は 1179 × 819（Studio の端末の模擬 ipad_10th_generation。画 docs/shots/311/2026-12-05-tosekiki-take-chushin.jpg を
--   撮った環境。画は 983 × 683 に縮めてある）。縦の画角は Config の CameraView 節の FallbackFov（70 度。Roblox の既定）
-- - カメラは、注視点（操作キャラの位置の高さ CHUSHI_TAKASA）から後ろへ ZOOM、俯角 fukaku 度。俯角は、出現した時の
--   SpawnPitch（15 度）と、上の画に合う 13 度の両方で見る
-- - HUD の領域は、上の画から測った四角（表示域のピクセル。x0, x1, y0, y1）。拠点の札は拠点の中にいる間だけ出る
local GAMEN_W, GAMEN_H = 1179, 819
local CHUSHI_TAKASA = 7
local ZOOM = 12.5
local FUKAKU = { 13, Config.CameraView.SpawnPitch }
local HUD = {
	-- 左上の拠点の札（「西の竹林 味方軍 耐久 56/60」）
	Fuda = { 309, 510, 138, 191 },
	-- 右上のミニマップ
	Minimap = { 953, 1156, 141, 342 },
	-- 上の真ん中の戦況の帯（総兵力・時間・士気）と、その下の目標の文
	Senkyo = { 318, 864, 6, 98 },
	-- 右上の撃破の数の帯（左へ薄れる。数字と札は x 1068 から右）
	Gekiha = { 870, 1160, 6, 100 },
}
local GEKIHA_KOI = 1068

type Kamera = { x: number, y: number, z: number, sin: number, cos: number }

-- 操作キャラが (px, pz) に立って北を向いている時の、通常のカメラ
local function kameraOf(px: number, pz: number, fukaku: number): Kamera
	local kaku = math.rad(fukaku)
	return {
		x = px,
		y = CHUSHI_TAKASA + ZOOM * math.sin(kaku),
		z = pz + ZOOM * math.cos(kaku),
		sin = math.sin(kaku),
		cos = math.cos(kaku),
	}
end

-- 点 (x, y, z) の画面の中の位置（ピクセル。左上が 0, 0）と、カメラの向きに沿った奥行き
local function gamenOf(k: Kamera, x: number, y: number, z: number): (number, number, number)
	local f = GAMEN_H / 2 / math.tan(math.rad(Config.CameraView.FallbackFov / 2))
	local dx, dy, dz = x - k.x, y - k.y, z - k.z
	local oku = -dy * k.sin - dz * k.cos
	local ue0 = dy * k.cos - dz * k.sin
	return GAMEN_W / 2 + f * dx / oku, GAMEN_H / 2 - f * ue0 / oku, oku
end

-- 箱（x0, x1, y0, y1, z0, z1）の 8 つの角を包む、画面の中の四角（x0, x1, y0, y1）
local function gamenHakoOf(
	k: Kamera,
	x0: number,
	x1: number,
	y0: number,
	y1: number,
	z0: number,
	z1: number
): { number }
	local sx0, sx1, sy0, sy1 = math.huge, -math.huge, math.huge, -math.huge
	for _, x in { x0, x1 } do
		for _, y in { y0, y1 } do
			for _, z in { z0, z1 } do
				local sx, sy, oku = gamenOf(k, x, y, z)
				expect(oku > 1).toBe(true)
				sx0, sx1, sy0, sy1 = math.min(sx0, sx), math.max(sx1, sx), math.min(sy0, sy), math.max(sy1, sy)
			end
		end
	end
	return { sx0, sx1, sy0, sy1 }
end

-- 2 つの四角（x0, x1, y0, y1）の重なりの面積
local function kasanariOf(a: { number }, b: { number }): number
	local w = math.min(a[2], b[2]) - math.max(a[1], b[1])
	local h = math.min(a[4], b[4]) - math.max(a[3], b[3])
	return if w > 0 and h > 0 then w * h else 0
end

local function menseki(a: { number }): number
	return (a[2] - a[1]) * (a[4] - a[3])
end

local function gamenNoNaka(a: { number }): boolean
	return a[1] >= 0 and a[2] <= GAMEN_W and a[3] >= 0 and a[4] <= GAMEN_H
end

test(
	"通常のカメラ（北向き。表示域 1179 × 819・俯角 13 度と 15 度）で、西の竹林の拠点の中心から、立っている搦手門の櫓と投石機が 1 画面に入り、左上の拠点の札と右上のミニマップにかからない。西脇に置くと拠点の札の下になる（#311）",
	function()
		local saegiri = saegiriOf()
		local take = mejirushi.kyoten.NishiTake
		local tosekiki = Heiki.get(STAGE, "Tosekiki") :: Heiki.Teigi
		local yagura = Heiki.yaguraListOf(STAGE)[1]
		expect(yagura.id).toBe("NinoYaguraNishi")
		local mon = (mejirushi.mon :: { Haichi.MonIchi })[1]
		expect(mon.id).toBe("KarameteMon")
		local x0, x1, z0, z1, _, y1 = mokeiHakoOf(yagura.mitame, "Tatsu")
		local _, _, _, _, _, kabeUe = groupHakoOf(`Kabe{mon.id}`, "Yane")
		-- 計算の当て方: 俯角 13 度で、画（983 × 683 に縮めてある）の扉の上の両端 (490, 171)・(655, 171)、扉の下 y 272、櫓門の棟
		-- y 75 と 8 ピクセル以内で合う
		local shuku = GAMEN_W / 983
		local k13 = kameraOf(take.x, take.z, 13)
		local lx, ly = gamenOf(k13, mon.x - mon.haba / 2, Iga3Shiro.KABE_TAKASA, mon.z)
		local rx, ry = gamenOf(k13, mon.x + mon.haba / 2, Iga3Shiro.KABE_TAKASA, mon.z)
		local _, shitaY = gamenOf(k13, mon.x, 0, mon.z)
		local _, muneY = gamenOf(k13, mon.x, 44.7, mon.z)
		for _, pair in
			{
				{ lx, 490 * shuku },
				{ ly, 171 * shuku },
				{ rx, 655 * shuku },
				{ ry, 171 * shuku },
				{ shitaY, 272 * shuku },
				{ muneY, 75 * shuku },
			}
		do
			expect(math.abs(pair[1] - pair[2]) < 8).toBe(true)
		end
		local han = OkimonoMitame.hankeiOf(tosekiki.mitame)
		local _, _, _, _, _, tosekikiUe = mokeiHakoOf(tosekiki.mitame, "Mamoru")
		local kiroku: { any } = {}
		for _, fukaku in FUKAKU do
			local k = kameraOf(take.x, take.z, fukaku)
			-- 櫓の、壁の屋根より上の体（壁の上に見える分）
			local hako = gamenHakoOf(k, yagura.x + x0, yagura.x + x1, kabeUe, y1, yagura.z + z0, yagura.z + z1)
			expect(gamenNoNaka(hako)).toBe(true)
			expect(kasanariOf(hako, HUD.Fuda)).toBe(0)
			expect(kasanariOf(hako, HUD.Minimap)).toBe(0)
			-- 上の端（屋根）は、撃破の数の帯の左へ薄れた所と戦況の帯の右の端に少しかかる（俯角 15 度で櫓の 1/4。数字と札の
			-- ある x 1068 から右にはかからない）
			local obi = kasanariOf(hako, HUD.Gekiha) + kasanariOf(hako, HUD.Senkyo)
			expect(obi < menseki(hako) * 0.3).toBe(true)
			expect(hako[2] < GEKIHA_KOI).toBe(true)
			-- 手前の柵・岩壁・櫓門の軒の上に、二階（高さ 32.3 から）より上が見える（真ん中と東西 4 の柱）。岩壁の上の端は
			-- 部品ごとに 19〜21.25 で、拠点や道を足すと並びが変わる。いちばん高い 21.25 でも、陰になるのは高さ 31.5 まで
			for _, zure in { -4, 0, 4 } do
				local y = 32.5
				while y < y1 do
					if saegiru(saegiri, k.x, k.y, k.z, yagura.x + zure, y, yagura.z + z1) then
						error(`俯角 {fukaku} 度で、搦手門の櫓の高さ {y}（ずれ {zure}）が見えない`)
					end
					y += 0.5
				end
			end
			-- 投石機（広がりの箱）は同じ画面の中で、HUD のどれにもかからない
			local heiki =
				gamenHakoOf(k, tosekiki.x - han, tosekiki.x + han, 0, tosekikiUe, tosekiki.z - han, tosekiki.z + han)
			expect(gamenNoNaka(heiki)).toBe(true)
			for _, hud in HUD do
				expect(kasanariOf(heiki, hud)).toBe(0)
			end
			-- 門の西脇（同じ距離）に置くと、拠点の札が櫓の 3 割以上を隠す
			local nishi = mon.x - (yagura.x - mon.x)
			local hakoNishi = gamenHakoOf(k, nishi + x0, nishi + x1, kabeUe, y1, yagura.z + z0, yagura.z + z1)
			expect(kasanariOf(hakoNishi, HUD.Fuda) > menseki(hakoNishi) * 0.3).toBe(true)
			table.insert(kiroku, {
				fukaku,
				math.floor(hako[1] + 0.5),
				math.floor(hako[2] + 0.5),
				math.floor(hako[3] + 0.5),
				math.floor(hako[4] + 0.5),
				math.floor(heiki[1] + 0.5),
				math.floor(heiki[2] + 0.5),
				math.floor(heiki[3] + 0.5),
				math.floor(heiki[4] + 0.5),
			})
		end
		-- 俯角・櫓の四角（x0, x1, y0, y1）・投石機の四角。ミニマップの左の端は x 953
		expect(kiroku).toEqual({
			{ 13, 856, 941, 98, 191, 610, 838, 276, 359 },
			{ 15, 860, 948, 74, 170, 610, 840, 257, 342 },
		})
		-- 崩れた後の残骸（石垣の根・瓦礫・傾いた屋根）は、壁の屋根の棟（27.1）の上に 3 ほど出るだけ
		local _, _, _, _, _, zangai = mokeiHakoOf(yagura.mitame, "Kuzureta")
		expect(zangai < 30 and zangai < y1 - 12).toBe(true)
	end
)

test(
	"大手門の櫓は、衝車を護衛する隊が止まる所から、通常のカメラ（北向き）で二階と三階（高さ 33〜39）が岩壁の上・画の上の端の下に見え、ミニマップと撃破の数にかからない。屋根は画の上の端で切れ、12 南へ下がると全部入る。東脇に置くと撃破の数の帯が半分を隠す（#311）",
	function()
		local saegiri = saegiriOf()
		local yagura = Heiki.yaguraListOf(STAGE)[2]
		expect(yagura.id).toBe("NinoYaguraHigashi")
		local mon = (mejirushi.mon :: { Haichi.MonIchi })[2]
		expect(mon.id).toBe("OteMon")
		local x0, x1, z0, z1, _, y1 = mokeiHakoOf(yagura.mitame, "Tatsu")
		local _, _, _, _, _, kabeUe = groupHakoOf(`Kabe{mon.id}`, "Yane")
		local gx, gz = goeiIchiOf("Shosha")
		expect({ gx, gz }).toEqual({ 0, 137 })
		-- 衝車のそばは前線の陣の範囲の外（拠点の札は出ない）
		local zensen = mejirushi.kyoten.ZensenJin
		expect(gz < zensen.z - zensen.sizeZ / 2).toBe(true)
		local kiroku: { any } = {}
		for _, fukaku in FUKAKU do
			local k = kameraOf(gx, gz, fukaku)
			local hako = gamenHakoOf(k, yagura.x + x0, yagura.x + x1, kabeUe, y1, yagura.z + z0, yagura.z + z1)
			-- 左右と下は画面の中。上は画の上の端で切れる
			expect(hako[1] >= 0 and hako[2] <= GAMEN_W and hako[4] <= GAMEN_H).toBe(true)
			expect(hako[3] < 0).toBe(true)
			expect(kasanariOf(hako, HUD.Minimap)).toBe(0)
			expect(kasanariOf(hako, HUD.Gekiha)).toBe(0)
			-- 戦況の帯の左の端に少しかかる
			expect(kasanariOf(hako, HUD.Senkyo) < menseki(hako) * 0.06).toBe(true)
			-- 見えるいちばん低い高さ（道の岩壁の上）と、画の上の端で切れる高さ（櫓の真ん中の柱）
			local hikui, kireru = math.huge, math.huge
			local y = kabeUe
			while y < y1 do
				if hikui == math.huge and not saegiru(saegiri, k.x, k.y, k.z, yagura.x, y, yagura.z + z1) then
					hikui = y
				end
				local _, sy = gamenOf(k, yagura.x, y, yagura.z + z1)
				if kireru == math.huge and sy < 0 then
					kireru = y
				end
				y += 0.5
			end
			expect(hikui <= 33).toBe(true)
			expect(kireru >= 39).toBe(true)
			y = 33
			while y < 39 do
				expect(saegiru(saegiri, k.x, k.y, k.z, yagura.x, y, yagura.z + z1)).toBe(false)
				y += 0.5
			end
			-- 12 南へ下がる（衝車から 24 南）と、屋根まで画面に入る
			local ushiro = kameraOf(gx, gz + 12, fukaku)
			expect(
				gamenNoNaka(gamenHakoOf(ushiro, yagura.x + x0, yagura.x + x1, kabeUe, y1, yagura.z + z0, yagura.z + z1))
			).toBe(true)
			-- 門の東脇（同じ距離）に置くと、撃破の数の帯が櫓の 4 割以上を隠す
			local higashi = mon.x - (yagura.x - mon.x)
			local hakoHigashi = gamenHakoOf(k, higashi + x0, higashi + x1, kabeUe, y1, yagura.z + z0, yagura.z + z1)
			expect(kasanariOf(hakoHigashi, HUD.Gekiha) > menseki(hakoHigashi) * 0.4).toBe(true)
			table.insert(kiroku, {
				fukaku,
				math.floor(hako[1] + 0.5),
				math.floor(hako[2] + 0.5),
				math.floor(hako[3] + 0.5),
				math.floor(hako[4] + 0.5),
				math.floor(kireru * 10) / 10,
			})
		end
		-- 俯角・櫓の四角（x0, x1, y0, y1）・画の上の端で切れる高さ。見えるいちばん低い高さは 29〜33（道の岩壁の上の端が
		-- 部品ごとに 19〜21.25 で、拠点や道を足すと並びが変わる）
		expect(kiroku).toEqual({
			{ 13, 195, 329, -7, 149, 42.1 },
			{ 15, 185, 325, -35, 127, 39.1 },
		})
	end
)

test(
	"投石機の石の弧の頂点は、どちらの櫓へ飛ぶ石も櫓門の屋根の棟（44.7）より低い。搦手門の櫓へ飛ぶ石は、西の竹林の拠点の中心からの通常のカメラで、出てから着くまで画面の中で、拠点の札とミニマップにかからない（#311）",
	function()
		local take = mejirushi.kyoten.NishiTake
		local tosekiki = Heiki.get(STAGE, "Tosekiki") :: Heiki.Teigi
		local nerai: { OkimonoMitame.Ten } = {}
		for _, item in Heiki.yaguraListOf(STAGE) do
			table.insert(nerai, { x = item.x, z = item.z })
		end
		local _, _, _, _, _, mune = groupHakoOf("YaguramonKarameteMon", "YaneA")
		local yaw = math.rad(OkimonoMitame.neraiMukiOf(tosekiki.x, tosekiki.z, nerai))
		local teigi = OkimonoMitame.get(tosekiki.mitame) :: OkimonoMitame.Teigi
		local tobu = (teigi.ichido :: OkimonoMitame.Ichido).tobu :: OkimonoMitame.Tobu
		local ugoki = OkimonoMitame.ugokiOf(tosekiki.mitame)
		expect(tobu.sakiTakasa).toBe(OkimonoMitame.KABEYAGURA_MATO)
		expect(tobu.kazu).toBe(#nerai)
		local itadaki: { number } = {}
		for bango, ten in nerai do
			-- 出る所（模型の局所を、模型の向きで回す。描き手 OkimonoEgakuController と同じ）
			local kx, ky, kz = OkimonoMitame.tobuKaraOf(tobu, bango)
			local wx = tosekiki.x + kx * math.cos(yaw) + kz * math.sin(yaw)
			local wz = tosekiki.z - kx * math.sin(yaw) + kz * math.cos(yaw)
			local top = 0
			for i = 0, 100 do
				local x, y, z =
					OkimonoMitame.tobuIchiOf(i / 100, ugoki.TobuTakasa, wx, ky, wz, ten.x, tobu.sakiTakasa, ten.z)
				top = math.max(top, y)
				if bango == 1 then
					for _, fukaku in FUKAKU do
						local sx, sy = gamenOf(kameraOf(take.x, take.z, fukaku), x, y, z)
						expect(sx > 0 and sx < GAMEN_W and sy > 0 and sy < GAMEN_H).toBe(true)
						for _, hud in { HUD.Fuda, HUD.Minimap } do
							expect(sx > hud[1] and sx < hud[2] and sy > hud[3] and sy < hud[4]).toBe(false)
						end
					end
				end
			end
			expect(top < mune and top > mune - 3).toBe(true)
			table.insert(itadaki, maru(top))
		end
		expect(maru(mune)).toBe(44.7)
		expect(itadaki).toEqual({ 43.7, 43.7 })
	end
)

test(
	"屋根のくさびは立てたまま使う（共通の道具の yane・koshiyane を通す。向きの検査は Iga2ShinShiro.spec.luau）",
	function()
		local kusabi = 0
		for _, buhin in list do
			if buhin.shape == "Wedge" then
				kusabi += 1
				expect(buhin.pitch).toBe(nil)
				expect(buhin.roll).toBe(nil)
			end
		end
		expect(kusabi > 100).toBe(true)
	end
)

test(
	"門の前まで進んで打つ兵器（#312。衝車）の通り道・打つ所・寄せる所に、平たい物のほかの城の部品がかからず、寄せた所は道の幅の内",
	function()
		-- 模型の足もとの箱（局所。右へ ±4.6、前へ 9.5 = 丸太の頭の先、後ろへ 6.6）と、見る高さ（屋根の棟と旗まで）
		local HABA, MAE, USHIRO, TAKASA = 4.6, 9.5, 6.6, 15
		local hikui: { Iga3Shiro.Buhin } = {}
		for _, buhin in list do
			if not hiratai(buhin) and shita(buhin) < TAKASA then
				table.insert(hikui, buhin)
			end
		end
		local mon: { [string]: Haichi.MonIchi } = {}
		for _, ichi in mejirushi.mon :: { Haichi.MonIchi } do
			mon[ichi.id] = ichi
		end
		local mita = 0
		for _, heiki in Heiki.listOf(STAGE) do
			local teigi = OkimonoMitame.get(heiki.mitame) :: OkimonoMitame.Teigi
			local susumu = teigi.susumu
			if susumu then
				mita += 1
				-- 狙う先は、働きの門（兵器の ID では決めない）
				local saki: Haichi.MonIchi? = nil
				for _, hataraki in heiki.hataraki do
					if hataraki.shurui == "MonAkeru" then
						saki = mon[hataraki.mon :: string]
					end
				end
				assert(saki, `兵器 {heiki.id} に門を開ける働きが無い`)
				local dx, dz = saki.x - heiki.x, saki.z - heiki.z
				local kyori = math.sqrt(dx * dx + dz * dz)
				-- 前（門の方）と右の向き
				local fx, fz = dx / kyori, dz / kyori
				local rx, rz = -fz, fx
				local ugoki = OkimonoMitame.ugokiOf(heiki.mitame)
				local jikoku = OkimonoMitame.susumuJikokuOf(teigi, ugoki, kyori) :: OkimonoMitame.SusumuJikoku
				-- 止まる所は置いた所より門に近く（進む）、打った丸太の頭の先は扉の手前の面（門の線から厚みの半分）に届く
				expect(kyori > susumu.temae).toBe(true)
				expect(susumu.temae - (MAE - 0.1) - 5 <= Config.Mon.Atsusa / 2 + 0.5).toBe(true)
				local t = 0
				while t <= jikoku.owari + 0.1 do
					local mae, yoko, muki = OkimonoMitame.susumuIchiOf(teigi, ugoki, kyori, t)
					local cx, cz = heiki.x + fx * mae + rx * yoko, heiki.z + fz * mae + rz * yoko
					local c, sn = math.cos(math.rad(muki)), math.sin(math.rad(muki))
					-- 左へ muki 度回した前と右
					local f2x, f2z = fx * c - rx * sn, fz * c - rz * sn
					local r2x, r2z = rx * c + fx * sn, rz * c + fz * sn
					for yokoZure = -HABA, HABA, 1.15 do
						for maeZure = -USHIRO, MAE, 1.15 do
							local x, z = cx + r2x * yokoZure + f2x * maeZure, cz + r2z * yokoZure + f2z * maeZure
							for _, buhin in hikui do
								if kasanaru(buhin, x, x, z, z) then
									error(
										`兵器 {heiki.id} の {t} 秒目の模型が、城の部品 {buhin.group}/{buhin.name} にかかる`
									)
								end
							end
						end
					end
					t += 0.1
				end
				-- 寄せた所は、門の口（道の幅）の内で、門の線から止まる所より遠い
				local mae, yoko = OkimonoMitame.atoIchiOf(heiki.mitame, "Hataraita", kyori)
				local ax, az = heiki.x + fx * mae + rx * yoko, heiki.z + fz * mae + rz * yoko
				expect(math.abs(ax - saki.x) + HABA < saki.haba / 2).toBe(true)
				expect(math.abs(az - saki.z) > susumu.temae).toBe(true)
			end
		end
		-- 伊賀3 は、3 段の大手門の衝車と 6 段の二の丸門の衝車（#344）
		expect(mita).toBe(2)
	end
)

-- 段で燃え広がる城の炎（#348。表は ShiroEnjo.luau）の行 row が、通常のカメラ k の画に入る点の数（炎, 煙）。
-- - 炎は、根もとの 1 上から炎の高さ（大きさの 4 倍か、炎の形の光る部品の高さ）まで 1 おきの点。煙は、粒が出てから 0.25 秒おきの
--   場所（見える見積もりの終わりまで。南へ流れる。ShiroEnjo.kemuriIchiOf）
-- - 数えるのは、画の中にあり、HUD の四角（拠点の札は fuda のときだけ）にかからず、手前の柵・岩壁・城の部品・閉じた門の扉に
--   遮られない点（行の載っている建物も遮る。棟の向こう側の火は見えない。天守は saegiriOf に入っていない。サーバーが
--   置く櫓と兵器の模型は入っていない）
local function enjoMieruOf(saegiri: { Saegiri }, k: Kamera, row: ShiroEnjo.Hi, fuda: boolean): (number, number)
	local function mieru(x: number, y: number, z: number): boolean
		local sx, sy, oku = gamenOf(k, x, y, z)
		if oku <= 1 or sx < 0 or sx > GAMEN_W or sy < 0 or sy > GAMEN_H then
			return false
		end
		for name, shikaku in HUD do
			if
				(name ~= "Fuda" or fuda)
				and sx >= shikaku[1]
				and sx <= shikaku[2]
				and sy >= shikaku[3]
				and sy <= shikaku[4]
			then
				return false
			end
		end
		return not saegiru(saegiri, k.x, k.y, k.z, x, y, z)
	end
	local honoo, kemuri = 0, 0
	if row.honoo then
		local takasa = math.max(4 * row.honoo, if row.kata then row.kata.takasa else 0)
		for y = 1, math.floor(takasa) do
			if mieru(row.x, row.y + y, row.z) then
				honoo += 1
			end
		end
	end
	local byo = ShiroEnjo.kemuriByoOf(row)
	if byo then
		local t = 0.25
		while t <= byo do
			local dx, dy, dz = ShiroEnjo.kemuriIchiOf(row, t)
			if dx and mieru(row.x + dx, row.y + dy, row.z + dz) then
				kemuri += 1
			end
			t += 0.25
		end
	end
	return honoo, kemuri
end

test(
	"段で燃える城の火と煙は、その段で戦う場所から北を向いた通常のカメラ（俯角 13 度と 15 度）の画に入る: 3 段は兵器のそば、4 段は三の丸の曲輪、5 段は奥曲輪、6 段は二の丸。その段で出た行が、HUD の外・手前の柵と壁の上に見える（#348 の PM判断 2026-12-06）",
	function()
		local teigi = ShiroEnjo.of(STAGE) :: ShiroEnjo.Teigi
		local saegiri = saegiriOf()
		local kyoten = mejirushi.kyoten
		local shoshaX, shoshaZ = goeiIchiOf("Shosha")
		local tosekikiX, tosekikiZ = goeiIchiOf("Tosekiki")
		-- 衝車を護衛する隊が止まる所 (0, 137) は、道の両脇の岩壁・大手門の櫓門・立っている櫓で空がほとんど見えない
		-- （画の左上の隅だけ）。道の東寄りへ 12 寄った所 (12, 137) から見る
		expect({ maru(shoshaX), maru(shoshaZ) }).toEqual({ 0, 137 })
		expect(maru(tosekikiX) < -244 and maru(tosekikiZ) > 110 and maru(tosekikiZ) < 135).toBe(true)
		local hiyadai = Heiki.get(STAGE, "Hiyadai") :: Heiki.Teigi
		expect({ hiyadai.x, hiyadai.z }).toEqual({ 312, 200 })
		-- 段の番号・立つ所（x, z）・その画に入る、その段で出た行（炎か煙の点が 2 つ以上）。真ん中の行は Studio で撮る所
		-- （docs/map/iga-3.md の「景色と燃える城」）
		local basho: { { bango: number, x: number, z: number, hi: { string } } } = {
			-- 3 段: 火矢台のそば（東の沢の拠点の中。火矢台から 23）・衝車のそば（護衛する隊が止まる所の 12 東。道の東寄り）・
			-- 投石機を護衛する隊が止まる所・西の竹林の拠点の中心
			{ bango = 3, x = 300, z = 180, hi = { "KojoSuiMonYagura", "KojoSuiMonKabe" } },
			{ bango = 3, x = shoshaX + 12, z = shoshaZ, hi = { "KojoKemuriOte" } },
			{ bango = 3, x = tosekikiX, z = tosekikiZ, hi = { "KojoKemuriNishi" } },
			{ bango = 3, x = kyoten.NishiTake.x, z = kyoten.NishiTake.z, hi = { "KojoKemuriKaramete" } },
			-- 4 段: 西曲輪（西寄り）と、三の丸の 3 曲輪の中心、大手曲輪の西寄り
			{ bango = 4, x = -240, z = -30, hi = { "SannomaruNinoKabeNishi" } },
			{ bango = 4, x = kyoten.NishiKuruwa.x, z = kyoten.NishiKuruwa.z, hi = { "SannomaruNinoKabeNishi" } },
			{ bango = 4, x = kyoten.OteKuruwa.x, z = kyoten.OteKuruwa.z, hi = { "SannomaruNinoKabeNaka" } },
			{ bango = 4, x = -20, z = 10, hi = { "SannomaruNinoKabeNaka" } },
			{ bango = 4, x = kyoten.HigashiKuruwa.x, z = kyoten.HigashiKuruwa.z, hi = { "SannomaruNinoKabeHigashi" } },
			-- 5 段: 中の櫓台（南寄り。天守の煙も入る）と、奥曲輪の 3 拠点の中心
			{ bango = 5, x = 10, z = -60, hi = { "OkuNinoKabeNaka", "OkuNinoKabeHigashi", "TenshuKemuri" } },
			{ bango = 5, x = kyoten.OkuNishi.x, z = kyoten.OkuNishi.z, hi = { "OkuNinoKabeNishi", "OkuNinoKabeNaka" } },
			{ bango = 5, x = kyoten.OkuNaka.x, z = kyoten.OkuNaka.z, hi = { "OkuNinoKabeNaka", "OkuNinoKabeHigashi" } },
			{ bango = 5, x = kyoten.OkuHigashi.x, z = kyoten.OkuHigashi.z, hi = { "OkuNinoKabeHigashi" } },
			-- 6 段: 二の丸（南寄り。天守の小さな火も入る）と、二の丸の 3 拠点の中心
			{ bango = 6, x = 10, z = -205, hi = { "NinoHonKabeNaka", "NinoHonKabeHigashi", "TenshuKobi" } },
			{ bango = 6, x = kyoten.Ninomaru.x, z = kyoten.Ninomaru.z, hi = { "NinoHonKabeNaka", "TenshuKobi" } },
			{ bango = 6, x = kyoten.NinoNishi.x, z = kyoten.NinoNishi.z, hi = { "NinoHonKabeNishi" } },
			{ bango = 6, x = kyoten.NinoHigashi.x, z = kyoten.NinoHigashi.z, hi = { "NinoHonKabeHigashi" } },
		}
		local mita: { [number]: number } = {}
		for _, item in basho do
			mita[item.bango] = (mita[item.bango] or 0) + 1
			-- 立つ所は通れる範囲の中（柵から 4 以上）
			expect(MichiShoheki.contains(hani, item.x, item.z, -4)).toBe(true)
			local fuda = false
			for _, k in kyoten :: { [string]: any } do
				fuda = fuda or (math.abs(item.x - k.x) <= k.sizeX / 2 and math.abs(item.z - k.z) <= k.sizeZ / 2)
			end
			local gyo: { [string]: ShiroEnjo.Hi } = {}
			for _, row in ShiroEnjo.hiOf(teigi, item.bango) do
				gyo[row.id] = row
			end
			for _, id in item.hi do
				local row = gyo[id]
				assert(row, `{item.bango} 段に行 {id} が出ていない`)
				-- その段で出た行（前の段から燃えている行では、段の進みが画に出ない）
				expect(ShiroEnjo.danBangoOf(teigi, row.dan)).toBe(item.bango)
				for _, fukaku in FUKAKU do
					local honoo, kemuri = enjoMieruOf(saegiri, kameraOf(item.x, item.z, fukaku), row, fuda)
					if honoo + kemuri < 2 then
						error(
							`{item.bango} 段の ({item.x}, {item.z}) から、俯角 {fukaku} 度で {id} が見えない（炎 {honoo}・煙 {kemuri}）`
						)
					end
				end
			end
		end
		expect(mita).toEqual({ [3] = 4, [4] = 5, [5] = 4, [6] = 4 })
		-- 動かす前の場所（破った後ろの線。4 段の大手門の櫓の火は大手曲輪の南、5 段の外の線の隅櫓は奥曲輪の南）は、
		-- 北を向いたカメラの後ろで、画に入らなかった
		local k = kameraOf(kyoten.OteKuruwa.x, kyoten.OteKuruwa.z, 13)
		local _, _, oku = gamenOf(k, -24, 45, 64)
		expect(oku < 0).toBe(true)
		-- 4 段に出る門の櫓の火（振り返ると見える北の端）は、今も北を向いた画には入らない
		for _, row in ShiroEnjo.hiOf(teigi, 4) do
			if row.id == "SannomaruOteYagura" or row.id == "SannomaruKarameteYagura" then
				expect(row.z < 65).toBe(true)
				local honoo, kemuri = enjoMieruOf(saegiri, k, row, true)
				expect(honoo + kemuri).toBe(0)
			end
		end
	end
)

-- 行 row の煙の粒（出てから 0.25 秒おきの場所と太さ。ShiroEnjo.kemuriIchiOf）が、目 (ex, ME, ez) から的 (tx, ty, tz) への
-- 見通しの線に、粒の半分の太さ + Iga3Shiro.MITOSHI_YOYU より近づくか
local function kemuriKakaru(
	row: ShiroEnjo.Hi,
	me: number,
	ex: number,
	ez: number,
	tx: number,
	ty: number,
	tz: number
): boolean
	local byo = ShiroEnjo.kemuriByoOf(row)
	local t = 0.25
	while byo and t <= byo do
		local dx, dy, dz, futosa = ShiroEnjo.kemuriIchiOf(row, t)
		local s = (row.z + dz - ez) / (tz - ez)
		if dx and s > 0 and s < 1 then
			local hankei = futosa / 2 + Iga3Shiro.MITOSHI_YOYU
			local lx, ly = ex + (tx - ex) * s, me + (ty - me) * s
			if math.abs(row.x + dx - lx) < hankei and math.abs(row.y + dy - ly) < hankei then
				return true
			end
		end
		t += 0.25
	end
	return false
end

test(
	"段で燃える城の煙（土煙と天守の行のほか）は、本陣の 1 番・2 番の出撃地点と真ん中から、天守の三重目から上の南の面への見通しにかからない（7 段の天守炎上を本陣から見せる。#283・#348）",
	function()
		local ME = 5
		local teigi = ShiroEnjo.of(STAGE) :: ShiroEnjo.Teigi
		local chiten = mejirushi.shutsugekiChiten :: { Haichi.ShutsugekiIchi }
		local honjin = mejirushi.kyoten.RengoJin
		local me = { { chiten[1].x, chiten[1].z }, { chiten[2].x, chiten[2].z }, { honjin.x, chiten[1].z } }
		-- 的: 三重目・四重目・五重目の南の面の、東西の端と真ん中 × 下の端と上の端
		local mato: { { number } } = {}
		for _, buhin in list do
			if buhin.group == "Tenshu" and (buhin.name == "Kai3" or buhin.name == "Kai4" or buhin.name == "Kai5") then
				local x0, x1, _, z1 = Iga3Shiro.hakoOf(buhin)
				for _, x in { x0, (x0 + x1) / 2, x1 } do
					for _, y in { shita(buhin), ue(buhin) } do
						table.insert(mato, { x, y, z1 })
					end
				end
			end
		end
		expect(#mato).toBe(18)
		local function kakaru(row: ShiroEnjo.Hi): boolean
			for _, m in me do
				for _, ten in mato do
					if kemuriKakaru(row, ME, m[1], m[2], ten[1], ten[2], ten[3]) then
						return true
					end
				end
			end
			return false
		end
		local mita = 0
		for _, row in teigi.hi do
			if row.kemuri and row.kemuri.shurui ~= "Tsuchi" and row.tatemono ~= "Tenshu" then
				mita += 1
				if kakaru(row) then
					error(`{row.id} の煙が、本陣から天守への見通しにかかる`)
				end
			end
		end
		expect(mita).toBe(12)
		-- 見通しの下の壁の火（二の丸門の線の x 70・本丸門の線の x 80）に煙の柱を付けると、かかる（だから付けていない）
		for _, id in { "OkuNinoKabeHigashi", "NinoHonKabeHigashi" } do
			local moto: ShiroEnjo.Hi? = nil
			for _, row in teigi.hi do
				if row.id == id then
					moto = row
				end
			end
			assert(moto, `行 {id} が無い`)
			expect(moto.kemuri).toBe(nil)
			local tameshi = table.clone(moto)
			tameshi.kemuri = { shurui = "Hashira", okisa = 1 }
			expect(kakaru(tameshi)).toBe(true)
		end
	end
)

--------------------------------------------------------------------------------------------------------------------
-- 拠点の陣の飾り（#351）
--------------------------------------------------------------------------------------------------------------------

local JIN_KAZU = 212

local function jinKa(buhin: Iga3Shiro.Buhin): boolean
	return shuruiOf(buhin) == "Jin"
end

-- 部品の名前から通し番号を除いた種類（Maku・MakuMon・NoboriSao…）
local function jinShuOf(buhin: Iga3Shiro.Buhin): string
	return string.match(buhin.name, "^(%a-)%d*$") :: string
end

-- 拠点 id の陣の飾りのうち、種類が shu の部品（shu を省くと全部）
local function jinOf(id: string, shu: string?): { Iga3Shiro.Buhin }
	local result = {}
	for _, buhin in list do
		if buhin.group == `Jin{id}` and (not shu or jinShuOf(buhin) == shu) then
			table.insert(result, buhin)
		end
	end
	return result
end

local kyotenIds: { string } = {}
for id in mejirushi.kyoten do
	table.insert(kyotenIds, id)
end
table.sort(kyotenIds)

test(
	"陣の飾りは前の版（2026-12-05.5）の 1372 の後ろに足してあり、その後ろに小物（#347）が続く。光らず、遠くから見せず、平たくない。見えないのは紋の板だけ",
	function()
		local mae, jin, ato = 0, 0, 0
		for index, buhin in list do
			if index > 1372 + JIN_KAZU then
				-- 陣・道・曲輪・本丸の小物（#347。Iga3Komono.spec.luau）
				ato += 1
				expect(jinKa(buhin)).toBe(false)
			elseif jinKa(buhin) then
				jin += 1
				-- 前の版の行の間には挟まない（前の版の行の順と値を変えない）
				expect(index > 1372).toBe(true)
				expect(buhin.honoo).toBe(nil)
				expect(buhin.akari).toBe(nil)
				expect(buhin.tooku).toBe(nil)
				expect(buhin.material ~= "Neon").toBe(true)
				expect(hiratai(buhin)).toBe(false)
				local ita = string.find(buhin.name, "Mon") ~= nil
				expect(buhin.transparency).toBe(if ita then 1 else nil)
			else
				mae += 1
				expect(index <= 1372).toBe(true)
			end
		end
		expect({ mae, jin, ato }).toEqual({ 1372, JIN_KAZU, #list - 1372 - JIN_KAZU })
		-- まとまりは拠点ごとに 1 つ（14）
		expect(#groupNames("Jin")).toBe(14)
		for index, id in kyotenIds do
			expect(groupNames("Jin")[index]).toBe(`Jin{id}`)
		end
		-- 内訳: 陣幕 35（紋の板 37）、幟 30 本（竿・布・紋の板）、小さな旗 23 本（竿・布）、陣太鼓 1（台・胴・皮 2）
		local kazu: { [string]: number } = {}
		for _, buhin in list do
			if jinKa(buhin) then
				local shu = jinShuOf(buhin)
				kazu[shu] = (kazu[shu] or 0) + 1
			end
		end
		expect(kazu).toEqual({
			Maku = 35,
			MakuMon = 37,
			NoboriSao = 30,
			NoboriNuno = 30,
			NoboriMon = 30,
			KobataSao = 23,
			KobataNuno = 23,
			TaikoDai = 1,
			TaikoDo = 1,
			TaikoKawa = 2,
		})
	end
)

test(
	"拠点 14 すべてに陣幕と幟がある。通常拠点 12 は陣幕 2・幟 2・小さな旗（前線の陣は見通しの帯で 1、ほかは 2）で、布は開始時の軍の色。布と紋の板が所属で替える印（拠点 ID）を持ち、紋の面は空",
	function()
		local J = Iga3Shiro.JIN
		expect(#kyotenIds).toBe(14)
		local tsujo = 0
		for _, id in kyotenIds do
			local maku, sao, nuno = jinOf(id, "Maku"), jinOf(id, "NoboriSao"), jinOf(id, "NoboriNuno")
			if #maku < 2 or #nuno < 2 or #sao ~= #nuno or #jinOf(id, "NoboriMon") ~= #nuno then
				error(`{id} の陣幕 {#maku}・幟の竿 {#sao}・幟の布 {#nuno}`)
			end
			-- どの陣幕にも紋の板が 1 つ以上
			expect(#jinOf(id, "MakuMon") >= #maku).toBe(true)
			if kosei.honjin[id] then
				continue
			end
			tsujo += 1
			local kobata = jinOf(id, "KobataNuno")
			expect({ id, #maku, #jinOf(id, "MakuMon"), #nuno, #kobata, #jinOf(id, "KobataSao") }).toEqual({
				id,
				J.MAKU_KAZU,
				J.MAKU_KAZU,
				J.NOBORI_KAZU,
				if id == "ZensenJin" then 1 else J.KOBATA_KAZU,
				#kobata,
			} :: { any })
			expect(#jinOf(id, "TaikoDo")).toBe(0)
			-- 置く時の色は開始時の軍（Colors.luau の Gun と同じ値）。出撃している間は KyotenService が塗る
			local iro = if kosei.gun[id] == "Mikatagun" then { 60, 130, 230 } else { 220, 60, 50 }
			for _, buhin in jinOf(id) do
				local shu = jinShuOf(buhin)
				if shu == "NoboriSao" or shu == "KobataSao" then
					-- 竿は塗り替えない
					expect(buhin.kyotenIro).toBe(nil)
					expect(buhin.mon).toBe(nil)
					continue
				end
				expect(buhin.kyotenIro).toBe(id)
				local mon = buhin.mon
				if shu == "Maku" or shu == "NoboriNuno" then
					-- 布は色だけ（紋は前の板）
					expect(buhin.material).toBe("Fabric")
					expect(buhin.color).toEqual(iro)
					expect(mon).toBe(nil)
				else
					-- 紋の板と小さな旗の布。紋は空で置き、サーバーが今の所属の軍の紋を貼る
					expect((mon :: Iga2ShinShiro.MonMen).kamon).toBe(nil)
					expect((mon :: Iga2ShinShiro.MonMen).men).toEqual({ "Front", "Back" })
					if shu == "KobataNuno" then
						expect(buhin.color).toEqual(iro)
					end
				end
			end
		end
		expect(tsujo).toBe(12)
		expect(kosei.gun.ZensenJin).toBe("Tekigun")
	end
)

test(
	"紋の面は、布の前の見えない正方形の薄い板（伊賀1 の景色の紋の板と同じ作り）の表と裏。板は自分の布の中に収まり、布より厚い。小さな旗は正方形の布に直に貼る。幟と小さな旗の紋は柵の上の端（19）より上に出る",
	function()
		local J = Iga3Shiro.JIN
		local SAKU_UE = Config.MichiShoheki.Takasa + Config.MichiShoheki.Atsusa / 2
		expect(SAKU_UE).toBe(19)
		-- 板の相手の布（同じまとまりで、板の真ん中を含む布）
		local function nunoOf(ita: Iga3Shiro.Buhin, shu: string): Iga3Shiro.Buhin
			for _, buhin in list do
				if
					buhin.group == ita.group
					and jinShuOf(buhin) == shu
					and buhin.yaw == ita.yaw
					and kasanaru(buhin, ita.x - 0.01, ita.x + 0.01, ita.z - 0.01, ita.z + 0.01)
				then
					return buhin
				end
			end
			error(`{ita.group}/{ita.name} の布が無い`)
		end
		local men, ita = 0, 0
		for _, buhin in list do
			local mon = buhin.mon
			if not mon then
				continue
			end
			men += #mon.men
			expect(mon.men).toEqual({ "Front", "Back" })
			-- 立てた薄い正方形（ローカルの Z が厚み。表と裏は Front・Back）
			expect(buhin.pitch).toBe(nil)
			expect(buhin.roll).toBe(nil)
			expect(buhin.shape).toBe(nil)
			expect(buhin.sx).toBe(buhin.sy)
			expect(buhin.sz <= 0.5).toBe(true)
			-- 替えない紋（クランを書いた面）か、所属で替える紋（印つきの空の面）のどちらか
			expect((mon.kamon ~= nil) ~= (buhin.kyotenIro ~= nil)).toBe(true)
			local shu = jinShuOf(buhin)
			if shu == "KobataNuno" then
				expect(buhin.transparency).toBe(nil)
				expect(buhin.sx).toBe(J.KOBATA.haba)
				expect(shita(buhin) >= SAKU_UE).toBe(true)
				continue
			end
			ita += 1
			expect(buhin.transparency).toBe(1)
			local nuno = nunoOf(buhin, if shu == "MakuMon" then "Maku" else "NoboriNuno")
			-- 板は布と同じ向き・同じ印で、布の面の中に収まり、布の両側へ出る
			expect(buhin.kyotenIro).toBe(nuno.kyotenIro)
			expect(buhin.sz >= nuno.sz + 0.3).toBe(true)
			expect(buhin.sx <= nuno.sx and ue(buhin) < ue(nuno) and shita(buhin) > shita(nuno)).toBe(true)
			local x0, x1, z0, z1 = Iga3Shiro.hakoOf(nuno)
			local a0, a1, b0, b1 = Iga3Shiro.hakoOf(buhin)
			expect(a0 >= x0 - 0.2 and a1 <= x1 + 0.2 and b0 >= z0 - 0.2 and b1 <= z1 + 0.2).toBe(true)
			if shu == "MakuMon" then
				expect(buhin.sx).toBe(J.MAKU_MON)
				expect({ nuno.sy, shita(nuno) }).toEqual({ J.MAKU_TAKASA, J.MAKU_SHITA })
				-- 陣幕は柵より低い
				expect(ue(nuno) < SAKU_UE).toBe(true)
			else
				expect(shu).toBe("NoboriMon")
				expect(shita(buhin) >= SAKU_UE).toBe(true)
			end
		end
		-- 紋の板 67 枚（陣幕 37・幟 30）と小さな旗の布 23 枚の、表と裏
		expect(ita).toBe(67)
		expect(men).toBe(180)
	end
)

test(
	"本陣の布は替えない（印なし）。連合の本陣は伊賀と風魔の紋を交互に並べた奥の陣幕・大幟 4 本と陣太鼓、本丸は甲賀の紋の陣幕と大幟 2 本。紋のクランは紋の表（Kamon.luau）の行",
	function()
		expect(Iga3Shiro.HONJIN_KAMON).toEqual({ Mikatagun = { "Iga", "Fuma" }, Tekigun = { "Koga" } })
		-- 布の色（クランごと）
		local nunoIro = { Iga = { 36, 40, 60 }, Fuma = { 92, 44, 110 }, Koga = { 58, 96, 48 } }
		local honjin = 0
		for _, id in kyotenIds do
			if not kosei.honjin[id] then
				continue
			end
			honjin += 1
			local aru: { [string]: boolean } = {}
			for _, clan in Iga3Shiro.HONJIN_KAMON[kosei.gun[id]] do
				aru[clan] = true
				-- 表に行がある（行の画像の ID が空なら、紋なしで色だけ）
				expect(Kamon.GAZO[clan] ~= nil).toBe(true)
			end
			local dete: { [string]: { [string]: number } } = { MakuMon = {}, NoboriMon = {} }
			for _, buhin in jinOf(id) do
				expect(buhin.kyotenIro).toBe(nil)
				local mon = buhin.mon
				if mon then
					local clan = mon.kamon :: string
					expect(aru[clan]).toBe(true)
					local shu = jinShuOf(buhin)
					dete[shu][clan] = (dete[shu][clan] or 0) + 1
					-- 紋の板の後ろの布は、そのクランの色
					for _, nuno in jinOf(id, if shu == "MakuMon" then "Maku" else "NoboriNuno") do
						if
							nuno.yaw == buhin.yaw
							and kasanaru(nuno, buhin.x - 0.01, buhin.x + 0.01, buhin.z - 0.01, buhin.z + 0.01)
						then
							expect(nuno.color).toEqual(nunoIro[clan])
						end
					end
				end
			end
			expect(#jinOf(id, "KobataNuno")).toBe(0)
			if id == "RengoJin" then
				expect(kosei.gun[id]).toBe("Mikatagun")
				-- 奥（南の柵）に 4 枚を交互、東西と北の柵に 1 面ずつ
				expect(dete).toEqual({ MakuMon = { Iga = 4, Fuma = 4 }, NoboriMon = { Iga = 2, Fuma = 2 } })
				local oku = {}
				for _, buhin in jinOf(id, "MakuMon") do
					if buhin.z > 470 then
						table.insert(oku, { buhin.x, (buhin.mon :: Iga2ShinShiro.MonMen).kamon } :: { any })
					end
				end
				expect(oku).toEqual({ { -24, "Iga" }, { -8, "Fuma" }, { 8, "Iga" }, { 24, "Fuma" } } :: { any })
				-- 西の物は伊賀、東の物は風魔
				for _, buhin in jinOf(id) do
					local mon = buhin.mon
					if mon and buhin.z < 470 then
						expect(mon.kamon).toBe(if buhin.x < 0 then "Iga" else "Fuma")
					end
				end
				expect({ #jinOf(id, "TaikoDai"), #jinOf(id, "TaikoDo"), #jinOf(id, "TaikoKawa") }).toEqual({ 1, 1, 2 })
			else
				expect(id).toBe("Honmaru")
				expect(kosei.gun[id]).toBe("Tekigun")
				expect(dete).toEqual({ MakuMon = { Koga = 5 }, NoboriMon = { Koga = 2 } })
				-- 奥（北の柵）の陣幕は 1 枚に紋が 3 つ並ぶ。大幟はその両端
				local oku = jinOf(id, "Maku")[1]
				expect({ oku.x, oku.sx, oku.z < -400 } :: { any }).toEqual({ 0, 64, true } :: { any })
				expect(#jinOf(id, "TaikoDo")).toBe(0)
			end
			-- 大幟（竿 32）は通常拠点の幟（27）より高い
			for _, buhin in jinOf(id, "NoboriSao") do
				expect(ue(buhin)).toBe(Iga3Shiro.JIN.ONOBORI.takasa)
			end
		end
		expect(honjin).toBe(2)
		for _, buhin in jinOf("ZensenJin", "NoboriSao") do
			expect(ue(buhin)).toBe(Iga3Shiro.JIN.NOBORI.takasa)
		end
	end
)

test(
	"陣の飾りは、自分の拠点の柵の内の面から 4 以内（範囲の縁から内へ 2 まで）の通れる範囲の中。道の帯・足場・通路・門の口と、ほかの城の部品にかからない",
	function()
		local michi: { MichiShoheki.Shikaku } = {}
		for _, shikaku in hani.shikaku do
			if shikaku.kind == "Michi" or shikaku.kind == "Ashiba" or shikaku.kind == "Tsuro" then
				table.insert(michi, shikaku)
			end
		end
		expect(#michi > 25).toBe(true)
		local hoka: { Iga3Shiro.Buhin } = {}
		for _, buhin in list do
			if not jinKa(buhin) and not hiratai(buhin) then
				table.insert(hoka, buhin)
			end
		end
		local kazu = 0
		for _, buhin in list do
			if not jinKa(buhin) then
				continue
			end
			kazu += 1
			local key = `{buhin.group}/{buhin.name}`
			local id = string.sub(buhin.group, 4)
			local kyoten = mejirushi.kyoten[id]
			expect(kyoten ~= nil).toBe(true)
			-- 拠点の範囲の縁から内へ 2 より先（戦う広さ）には出ない
			local hx, hz = kyoten.sizeX / 2 - 2, kyoten.sizeZ / 2 - 2
			if kasanaru(buhin, kyoten.x - hx, kyoten.x + hx, kyoten.z - hz, kyoten.z + hz) then
				error(`{key} が拠点 {id} の範囲の縁から 2 より内へ出ている`)
			end
			for _, ten in hakoTen(buhin) do
				-- 通れる範囲の中（柵の体に埋まらない）で、いちばん近い壁は自分の拠点の柵
				if not MichiShoheki.contains(hani, ten[1], ten[2], 0) then
					error(`{key} が通れる範囲の外（{ten[1]}, {ten[2]}）`)
				end
				local kyori, kabe = MichiShoheki.nearestKabe(hani, ten[1], ten[2])
				if
					not (kyori and kabe and kabe.kind == "Saku" and kabe.shikaku == `Kyoten:{id}` and kyori <= 4.001)
				then
					error(`{key} が自分の拠点の柵から離れている（{kyori}）`)
				end
				-- 道の帯（拠点の中心まで延びる）・出撃地点と置物の足場・通路の中に無い
				for _, shikaku in michi do
					local px, pz = ten[1] - shikaku.x, ten[2] - shikaku.z
					local u, v = px * shikaku.ux + pz * shikaku.uz, -px * shikaku.uz + pz * shikaku.ux
					if math.abs(u) < shikaku.hu and math.abs(v) < shikaku.hv then
						error(`{key} が {shikaku.kind} {shikaku.id} の中（{ten[1]}, {ten[2]}）`)
					end
				end
			end
			-- 門の口（幅と、線から 12）にかからない
			for _, mon in mejirushi.mon :: { Haichi.MonIchi } do
				local han = mon.haba / 2
				expect(kasanaru(buhin, mon.x - han, mon.x + han, mon.z - 12, mon.z + 12)).toBe(false)
			end
			-- ほかの城の部品（門の壁の化粧・袖・郭の壁・明かり・松など）と体が重ならない
			local x0, x1, z0, z1 = Iga3Shiro.hakoOf(buhin)
			for _, aite in hoka do
				if kasanaru(aite, x0, x1, z0, z1) and shita(aite) < ue(buhin) and ue(aite) > shita(buhin) then
					error(`{key} が {aite.group}/{aite.name} と重なる`)
				end
			end
		end
		expect(kazu).toBe(JIN_KAZU)
	end
)

test(
	"本陣から天守への見通しの帯の箱は、5 つ目に見通しの線の高さ（目の高さ 5 から、天守の見せたい所の下 50 へ）を持つ。帯の中でも、線より低い幟と小さな旗は置ける（前線の陣の口の両脇と北東の角は線より高いので置かない）",
	function()
		expect({ Iga3Shiro.MITOSHI_ME, Iga3Shiro.MITOSHI_SHITA }).toEqual({ 5, 50 })
		-- 前線の陣（出撃地点から 128〜222）: 幟は口の両脇でなく南の角、小さな旗は北西の角だけ
		local zensen = mejirushi.kyoten.ZensenJin
		for _, buhin in jinOf("ZensenJin", "NoboriSao") do
			expect(math.abs(buhin.x - zensen.x) > 40 and buhin.z > zensen.z + 40).toBe(true)
		end
		local kobata = jinOf("ZensenJin", "KobataSao")
		expect(#kobata).toBe(1)
		expect(kobata[1].x < zensen.x - 40 and kobata[1].z < zensen.z - 40).toBe(true)
		-- 帯の中でも遠い拠点（二の丸東。出撃地点から 650 以上で、線の高さ 39 以上）は、幟が口の両脇に立つ
		local nino = mejirushi.kyoten.NinoHigashi
		for _, buhin in jinOf("NinoHigashi", "NoboriSao") do
			expect(buhin.x < nino.x - 40).toBe(true)
		end
	end
)

test(
	"区画の外の地形（#370）の稜線は、通常のカメラ（操作キャラの後ろ 12.5・俯角 15 度）で、前線の陣から北・本陣から北・本丸から南・西曲輪から西・東曲輪から東の画に入る: 画の左右の向きごとに、地形がいちばん高く見える所（その 3 下）が、手前の柵・城壁・櫓・屋敷の上、画の上の端（仰角 20 度）の下に見える向きを数える。読み込み（操作キャラから 1024）の内と、読み込まれたままのとき（範囲全体）",
	function()
		local saegiri = saegiriOf()
		local kyoten = mejirushi.kyoten
		local def = Iga3Chikei.defOf()
		local ushiro = ZOOM * math.cos(math.rad(Config.CameraView.SpawnPitch))
		local takasa = CHUSHI_TAKASA + ZOOM * math.sin(math.rad(Config.CameraView.SpawnPitch))
		-- 画の左右の端（横の画角の半分）と、上の端の仰角（縦の画角の半分 − 俯角）
		local tate = Config.CameraView.FallbackFov / 2
		local yoko = math.deg(math.atan(math.tan(math.rad(tate)) * GAMEN_W / GAMEN_H))
		local ue0 = tate - Config.CameraView.SpawnPitch
		expect(maru(ue0)).toBe(20)
		-- { 名前, 操作キャラの x・z, 向き（北から東回りの度） }
		local basho: { { any } } = {
			{ "前線の陣から北", kyoten.ZensenJin.x, kyoten.ZensenJin.z, 0 },
			{ "本陣から北", kyoten.RengoJin.x, 445, 0 },
			{ "本丸から南", kyoten.Honmaru.x, kyoten.Honmaru.z - 17, 180 },
			{ "西曲輪から西", kyoten.NishiKuruwa.x, kyoten.NishiKuruwa.z, -90 },
			{ "東曲輪から東", kyoten.HigashiKuruwa.x, kyoten.HigashiKuruwa.z, 90 },
		}
		local kazu: { [string]: { number } } = {}
		for _, item in basho do
			local muki = math.rad(item[4])
			local fx, fz = math.sin(muki), -math.cos(muki)
			local ex, ez = item[2] - fx * ushiro, item[3] - fz * ushiro
			local mieru = {}
			for index, kyoriMax in { 1024, 3200 } do
				mieru[index] = 0
				for hoi = -yoko + 2, yoko - 2, 3 do
					local rad = muki + math.rad(hoi)
					local rx, rz = math.sin(rad), -math.cos(rad)
					local best, bx, by, bz = -math.huge, 0, 0, 0
					for s = 8, kyoriMax, 8 do
						local px, pz = ex + rx * s, ez + rz * s
						-- 読み込みは操作キャラから測る
						local naka = px >= def.hani.minX
							and px <= def.hani.maxX
							and pz >= def.hani.minZ
							and pz <= def.hani.maxZ
						if
							naka
							and not def.yuka(px, pz)
							and (px - item[2]) ^ 2 + (pz - item[3]) ^ 2 <= kyoriMax ^ 2
						then
							local h = Iga3Chikei.takasa(px, pz)
							local gyokaku = math.deg(math.atan2(h - 3 - takasa, s))
							if gyokaku > best then
								best, bx, by, bz = gyokaku, px, h - 3, pz
							end
						end
					end
					if best > 0 and best < ue0 and not saegiru(saegiri, ex, takasa, ez, bx, by, bz) then
						mieru[index] += 1
					end
				end
			end
			kazu[item[1]] = mieru
		end
		-- 北は城の後ろの山並みが、東は里山が、読み込みの内でも見える。西は夕暮れの影の上限（Iga3Chikei.kageNoUe）で低く、
		-- 外周の壁と屋敷の下に隠れる（城下の家の屋根は遠景の部品）
		-- 画の向き 29 のうち。本丸から南は、本丸門の線の壁と櫓の上に南の遠い峰が出る（読み込まれたままのとき。出撃した南の
		-- 本陣のあたりで読み込まれる）。西曲輪から西は、北西の角の山並みだけ
		expect(kazu).toEqual({
			["前線の陣から北"] = { 9, 27 },
			["本陣から北"] = { 4, 24 },
			["本丸から南"] = { 0, 2 },
			["西曲輪から西"] = { 1, 1 },
			["東曲輪から東"] = { 27, 27 },
		})
	end
)

test(
	"模様の材質（#349）: 行に付ける MaterialVariant は模様の表（Moyo.luau）にあり、元の材質が行の材質と同じ。付ける行の数は決まった数で、小さな石と瓦には付けない（木の板は大きさを問わない）。伊賀2 の並びには付けない",
	function()
		local kazu: { [string]: number } = {}
		local nashi = 0
		for _, buhin in list do
			local name = buhin.materialVariant
			if name then
				local moyo = Moyo.get(name)
				expect(moyo ~= nil).toBe(true)
				expect((moyo :: Moyo.Moyo).base).toBe(buhin.material)
				kazu[name] = (kazu[name] or 0) + 1
			else
				nashi += 1
			end
		end
		expect(kazu).toEqual({
			Ishigaki = 78,
			IshigakiSlate = 45,
			Ishidatami = 1,
			Kawara = 367,
			Shikkui = 134,
			Ita = 197,
			Tsuchi = 26,
			Jari = 1,
		})
		expect(nashi).toBe(3992 - 849)
		-- 表の行はどれも模様の表にあり、元の材質が行の材質と同じ
		for _, item in Iga3Shiro.MOYO do
			local moyo = Moyo.get(item.moyo) :: Moyo.Moyo
			expect(moyo ~= nil).toBe(true)
			expect(moyo.base).toBe(item.material)
		end
		local yuka = Moyo.get(Iga3Shiro.YUKA_MOYO) :: Moyo.Moyo
		expect(yuka.base).toBe("Grass")
		-- 地面（本丸の石畳・二の丸の砂利・三の丸の土）と道
		local jimen: { [string]: string? } = {}
		for _, buhin in list do
			if buhin.group == "Jimen" then
				jimen[buhin.name] = buhin.materialVariant
			end
		end
		expect(jimen).toEqual({ Honmaru = "Ishidatami", Ninomaru = "Jari", Sannomaru = "Tsuchi" })
		-- 灯籠・鬼瓦・軒の反りの板（いちばん長い辺が 8 より短い石と瓦）には付けない
		for _, buhin in list do
			local nagasa = math.max(buhin.sx, buhin.sy, buhin.sz)
			if (buhin.material == "Slate" or buhin.material == "Cobblestone") and nagasa < 8 then
				expect(buhin.materialVariant).toBe(nil)
			end
		end
		-- 伊賀2 の城の並びは模様の欄を持たない（今までどおり）
		local iga2 = Haichi.get("Iga2Shin") :: Haichi.Haichi
		local iga2Kosei = Iga2ShinShiro.koseiOf(iga2)
		expect(iga2Kosei ~= nil).toBe(true)
		for _, buhin in Iga2ShinShiro.buhinOf(iga2Kosei :: any) do
			expect(buhin.materialVariant).toBe(nil)
		end
	end
)

test(
	"罠の地域にかかる拠点の飾り（#373）: 窮地の行の見た目（糸）から、奥曲輪の 3 拠点に蜘蛛の巣と糸。部品は予算 126 の内。床の巣は範囲と柵の帯・柵の外のすぐ（範囲から 10）を覆う大きな板 1 枚（くり返しの画像を重ねる）、ほかは柵の内の面から 4 以内（範囲の縁から内へ 2 まで）の通れる範囲の中で、道の帯・足場・通路・門の口にかけず、ほかの城の部品と体が重ならない",
	function()
		-- 飾る拠点は、窮地の行の罠の地域から決まる（行の見た目が糸の 3 行。伏兵・狐火の行は飾らない）
		local mato = WanaKazari.kyotenOf(Dankai.kyuchiOf(STAGE), kosei.kyoten, kyotenIds)
		expect(mato).toEqual({
			{ kyoten = "OkuHigashi", shu = "Kumonosu" },
			{ kyoten = "OkuNaka", shu = "Kumonosu" },
			{ kyoten = "OkuNishi", shu = "Kumonosu" },
		})
		expect(Iga3Shiro.WANA_KAZARI_YOSAN).toBe(126)
		expect(#list <= Iga3Shiro.BUHIN_MAX).toBe(true)
		local oen = (Config.Kata :: any).Kojin.KariOen.OenIto.Enshutsu
		local kazari: { Iga3Shiro.Buhin } = {}
		local hoka: { Iga3Shiro.Buhin } = {}
		for _, buhin in list do
			if shuruiOf(buhin) == "Kumonosu" then
				table.insert(kazari, buhin)
			elseif not hiratai(buhin) then
				table.insert(hoka, buhin)
			end
		end
		expect(#kazari <= Iga3Shiro.WANA_KAZARI_YOSAN).toBe(true)
		expect(#kazari).toBe(124)
		-- 小物（#347）の後ろに、ひと続きで並ぶ
		local hajime = table.find(list, kazari[1]) :: number
		expect(hajime > 1584 and shuruiOf(list[hajime - 1]) ~= "Kumonosu").toBe(true)
		for index = hajime, hajime + #kazari - 1 do
			expect(shuruiOf(list[index])).toBe("Kumonosu")
		end
		local michi: { MichiShoheki.Shikaku } = {}
		for _, shikaku in hani.shikaku do
			if shikaku.kind == "Michi" or shikaku.kind == "Ashiba" or shikaku.kind == "Tsuro" then
				table.insert(michi, shikaku)
			end
		end
		local uchiwake: { [string]: { [string]: number } } = {}
		for _, buhin in kazari do
			local key = `{buhin.group}/{buhin.name}`
			local id = string.sub(buhin.group, #"Kumonosu" + 1)
			local kyoten = mejirushi.kyoten[id]
			expect(kyoten ~= nil).toBe(true)
			local shu = string.match(buhin.name, "^(%a+)") :: string
			local t = uchiwake[id] or {}
			uchiwake[id] = t
			t[shu] = (t[shu] or 0) + 1
			-- 見た目だけ: 光らず、遠くから見せず、所属で替える印・紋・模様を持たない
			expect(buhin.akari == nil and buhin.honoo == nil and buhin.tooku == nil).toBe(true)
			expect(buhin.kyotenIro == nil and buhin.mon == nil and buhin.materialVariant == nil).toBe(true)
			local hari = buhin.hari
			if hari then
				-- 巣は透明な板 1 枚に、Config の ShiroHari 節の画像。色はおえんの糸
				expect(buhin.transparency).toBe(1)
				expect(#hari >= 1).toBe(true)
				for _, item in hari do
					expect((Config.ShiroHari :: any)[item.gazo] ~= nil).toBe(true)
					expect(item.iro).toEqual(oen.Iro)
					-- くり返す（Texture）のは床の巣だけ
					expect(item.tile ~= nil).toBe(shu == "SuYuka")
				end
				expect(math.min(buhin.sx, buhin.sy, buhin.sz)).toBe(0.1)
			else
				-- 糸はおえんの糸と同じ色の Neon
				expect(buhin.material).toBe("Neon")
				expect(buhin.color).toEqual(oen.Iro)
			end
			if hiratai(buhin) then
				-- 床の巣は、範囲から YUKA_HAMIDASHI（10。柵の内の帯 2・柵の厚み 4・外のすぐ 4）までを覆う板 1 枚。上の面は道の帯の
				-- いちばん上（0.18）より 0.1 以上上
				local m = WanaKazari.KUMONOSU.YUKA_HAMIDASHI
				expect(m).toBe(10)
				expect(shu).toBe("SuYuka")
				expect({ buhin.x, buhin.z, buhin.sx, buhin.sz }).toEqual({
					kyoten.x,
					kyoten.z,
					kyoten.sizeX + 2 * m,
					kyoten.sizeZ + 2 * m,
				})
				expect(ue(buhin) - 0.18 >= 0.1).toBe(true)
				for _, michiBuhin in list do
					if michiBuhin.group == "Michi" or michiBuhin.group == "Jimen" then
						expect(ue(michiBuhin) <= ue(buhin) - 0.1).toBe(true)
					end
				end
				local hariKazu = 0
				for _, item in buhin.hari :: { any } do
					hariKazu += #item.men
					expect(item.men).toEqual({ "Top" })
				end
				expect(hariKazu).toBe(3)
				continue
			end
			local hx, hz = kyoten.sizeX / 2 - 2, kyoten.sizeZ / 2 - 2
			if kasanaru(buhin, kyoten.x - hx, kyoten.x + hx, kyoten.z - hz, kyoten.z + hz) then
				error(`{key} が拠点 {id} の範囲の縁から 2 より内へ出ている`)
			end
			for _, ten in hakoTen(buhin) do
				if not MichiShoheki.contains(hani, ten[1], ten[2], 0) then
					error(`{key} が通れる範囲の外（{ten[1]}, {ten[2]}）`)
				end
				local kyori, kabe = MichiShoheki.nearestKabe(hani, ten[1], ten[2])
				if
					not (kyori and kabe and kabe.kind == "Saku" and kabe.shikaku == `Kyoten:{id}` and kyori <= 4.001)
				then
					error(`{key} が自分の拠点の柵から離れている（{kyori}）`)
				end
				for _, shikaku in michi do
					local px, pz = ten[1] - shikaku.x, ten[2] - shikaku.z
					local u, v = px * shikaku.ux + pz * shikaku.uz, -px * shikaku.uz + pz * shikaku.ux
					if math.abs(u) < shikaku.hu and math.abs(v) < shikaku.hv then
						error(`{key} が {shikaku.kind} {shikaku.id} の中（{ten[1]}, {ten[2]}）`)
					end
				end
			end
			for _, mon in mejirushi.mon :: { Haichi.MonIchi } do
				local han = mon.haba / 2
				expect(kasanaru(buhin, mon.x - han, mon.x + han, mon.z - 12, mon.z + 12)).toBe(false)
			end
			-- 柵の切り立った面の上の端（17）より上へ出ない
			expect(ue(buhin) <= Config.MichiShoheki.Takasa + 0.5).toBe(true)
			local x0, x1, z0, z1 = Iga3Shiro.hakoOf(buhin)
			for _, aite in hoka do
				if kasanaru(aite, x0, x1, z0, z1) and shita(aite) < ue(buhin) and ue(aite) > shita(buhin) then
					error(`{key} が {aite.group}/{aite.name} と重なる`)
				end
			end
		end
		-- 拠点ごとに、床の巣 1・角の巣・面の巣 14・渡し糸・垂れ糸（予算 42 の残り）。管狐の部隊（イズナの TekiBan4）の持ち場の
		-- 中の櫓台は床の巣を張らず（WanaKazari.YUKA_NUKI_KARADA。本人 2026-12-07）、空いた 1 つを垂れ糸に回す
		local hitotsu = { SuYuka = 1, SuKado = 2, SuMen = 14, Watashi = 4, Tare = 20 }
		expect(uchiwake).toEqual({
			OkuHigashi = hitotsu,
			OkuNaka = { SuKado = 2, SuMen = 14, Watashi = 4, Tare = 22 },
			OkuNishi = hitotsu,
		})
	end
)

-- 棒の部品（Iga2ShinShiro.dogu の bo）の両端
local function boHashiOf(buhin: Iga3Shiro.Buhin): ({ number }, { number })
	local yaw, roll = math.rad(buhin.yaw), math.rad(buhin.roll or 0)
	local dx, dy, dz = math.cos(roll) * math.cos(yaw), math.sin(roll), -math.cos(roll) * math.sin(yaw)
	local h = buhin.sx / 2
	return { buhin.x - dx * h, buhin.y - dy * h, buhin.z - dz * h }, {
		buhin.x + dx * h,
		buhin.y + dy * h,
		buhin.z + dz * h,
	}
end

test(
	"戦場に刺さった矢・刀・槍（#374）: 共通の散らし方で、予算 300 の内。城の外の道と門の前に厚く、三の丸・奥曲輪の道に中くらい、二の丸・本丸は門の前だけ。塊は Model 1 つ（LevelOfDetail）。地面の物は通れる範囲の中で道の中心線・拠点・門の口から離れ、ほかの部品と重ならない。壁の矢は根が門の櫓の中、先が外",
	function()
		local hyo = Iga3Shiro.SASARI
		expect(hyo).toEqual({ yosan = 300, michi = { 32, 44, 0, 0 }, monMae = { 4, 3, 2 }, kabe = { 3, 2, 2 } })
		local sasari: { Iga3Shiro.Buhin } = {}
		local hoka: { Iga3Shiro.Buhin } = {}
		local yagura: { Iga3Shiro.Buhin } = {}
		local hori: { Iga3Shiro.Buhin } = {}
		for _, buhin in list do
			local shu = shuruiOf(buhin)
			if shu == "Sasari" then
				table.insert(sasari, buhin)
			elseif not hiratai(buhin) then
				table.insert(hoka, buhin)
			end
			if shu == "Yaguramon" then
				table.insert(yagura, buhin)
			elseif shu == "Hori" then
				table.insert(hori, buhin)
			end
		end
		expect(#sasari <= hyo.yosan).toBe(true)
		expect(#sasari).toBe(292)
		-- 罠の地域にかかる拠点の飾り（#373）の後ろに続く
		expect(shuruiOf(list[#list - #sasari]) ~= "Sasari").toBe(true)
		-- 場所ごとの内訳（深さ: 城の外 0・三の丸と奥曲輪 1・二の丸 2）。二の丸と本丸の道（Michi2・Michi3）には無い。門の前は、
		-- 大手門の前が衝車の通り道、二の丸門の前が奥曲輪の中の櫓台の範囲で、置ける所だけ
		local uchiwake = Iga3Shiro.sasariUchiwakeOf(kosei)
		expect(uchiwake).toEqual({
			Kabe0 = { katamari = 9, buhin = 36 },
			Kabe1 = { katamari = 2, buhin = 8 },
			Kabe2 = { katamari = 2, buhin = 8 },
			MonMae0 = { katamari = 7, buhin = 33 },
			MonMae2 = { katamari = 1, buhin = 6 },
			Michi0 = { katamari = 28, buhin = 135 },
			Michi1 = { katamari = 14, buhin = 66 },
		})
		local katamari = 0
		for _, item in uchiwake do
			katamari += item.katamari
		end
		expect(#groupNames("Sasari")).toBe(katamari)
		local function naka(hako: Iga3Shiro.Buhin, p: { number }): boolean
			local x0, x1, z0, z1 = Iga3Shiro.hakoOf(hako)
			return p[1] > x0 and p[1] < x1 and p[3] > z0 and p[3] < z1 and p[2] > shita(hako) and p[2] < ue(hako)
		end
		local kabeYa = 0
		for _, buhin in sasari do
			local key = `{buhin.group}/{buhin.name}`
			-- 見た目だけ: 光らず、遠くから見せず、印・紋・模様を持たない。塊ごとに遠くでは粗い形
			expect(buhin.lod).toBe(true)
			expect(buhin.akari == nil and buhin.honoo == nil and buhin.tooku == nil).toBe(true)
			expect(buhin.kyotenIro == nil and buhin.mon == nil and buhin.hari == nil and buhin.materialVariant == nil).toBe(
				true
			)
			if hajimari(buhin.name, "KabeYa") then
				kabeYa += 1
				expect(shita(buhin) >= Iga3Shiro.KABE_TAKASA).toBe(true)
				local a, b = boHashiOf(buhin)
				local aNaka, bNaka = false, false
				for _, hako in yagura do
					aNaka = aNaka or naka(hako, a)
					bNaka = bNaka or naka(hako, b)
				end
				if aNaka == bNaka then
					error(`{key} の根と先が、どちらも門の櫓の{if aNaka then "中" else "外"}`)
				end
				continue
			end
			expect(hiratai(buhin)).toBe(false)
			if michiKyori(buhin) < Sasarimono.OKI.NAKA then
				error(`{key} が道の中心線に近い（{michiKyori(buhin)}）`)
			end
			for _, ten in hakoTen(buhin) do
				if not MichiShoheki.contains(hani, ten[1], ten[2], 0) then
					error(`{key} が通れる範囲の外（{ten[1]}, {ten[2]}）`)
				end
			end
			for id, item in mejirushi.kyoten do
				local aki = Sasarimono.OKI.KYOTEN_AKI
				local hx, hz = item.sizeX / 2 + aki, item.sizeZ / 2 + aki
				if kasanaru(buhin, item.x - hx, item.x + hx, item.z - hz, item.z + hz) then
					error(`{key} が拠点 {id} の範囲に近い`)
				end
			end
			for _, mon in mejirushi.mon :: { Haichi.MonIchi } do
				local han = mon.haba / 2 + Sasarimono.OKI.MON_YOKO
				expect(kasanaru(buhin, mon.x - han, mon.x + han, mon.z - 16, mon.z + 16)).toBe(false)
			end
			for _, mizu in hori do
				local x0, x1, z0, z1 = Iga3Shiro.hakoOf(mizu)
				expect(kasanaru(buhin, x0, x1, z0, z1)).toBe(false)
			end
			local x0, x1, z0, z1 = Iga3Shiro.hakoOf(buhin)
			for _, aite in hoka do
				if kasanaru(aite, x0, x1, z0, z1) and shita(aite) < ue(buhin) and ue(aite) > shita(buhin) then
					error(`{key} が {aite.group}/{aite.name} と重なる`)
				end
			end
			-- 刺さった物は低い（槍の穂先まで 7.4）
			expect(ue(buhin) <= 7.5).toBe(true)
		end
		expect(kabeYa).toBe(52)
	end
)
