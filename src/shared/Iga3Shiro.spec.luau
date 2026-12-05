--!strict
-- 伊賀3 の甲賀の城の部品の並び（Iga3Shiro.luau）の検査（#240・#283）。配置の構成（Haichi.luau の Iga3）から組んだ部品が、灰箱の
-- 寸法と道筋を変えないこと（門の口・道・拠点の中を塞がない、区画の外へ出ない）、同じ線に並ぶ門が 1 枚の壁に口を並べること、
-- サーバーが出撃のたびに置く物（攻城兵器・罠の置物・出撃地点・部隊の出る場所）にかからないこと、郭の壁・堀・松が道の障壁の
-- 通れる範囲の外で、明かりが通路の脇にあること、本陣の出撃地点から天守の上の重が見通せることを確かめる。
-- Studio の見た目の確かめの代わりにはしない
local Config = require("./Config")
local Haichi = require("./Haichi")
local Heiki = require("./Heiki")
local Iga2ShinShiro = require("./Iga2ShinShiro")
local Iga3Shiro = require("./Iga3Shiro")
local MichiShoheki = require("./MichiShoheki")
local Mon = require("./Mon")
local Okiba = require("./Okiba")
local OkimonoMitame = require("./OkimonoMitame")
local Wana = require("./Wana")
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
		expect(Iga3Shiro.VERSION).toBe("2026-12-05.2")
		expect(#list).toBe(1299)
		expect(#list <= Iga3Shiro.BUHIN_MAX).toBe(true)
		expect(Iga3Shiro.BUHIN_MAX).toBe(2000)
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
				-- 地面の色と道の板と堀の水は、上の面を床から 0.16 までにして残りを床の下へ沈める（伊賀2 の表と同じ作り。
				-- 道の帯は重なりがちらつかないよう 1 本ごとに 0.004 ずつ上げるので、18 本目が 0.152）
				expect(ue(buhin) > 0 and ue(buhin) <= 0.16).toBe(true)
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
	"城壁 5・櫓門 5・隅櫓 6・外周の壁 4 辺・天守 1・地面 3 帯・道に、郭の壁 7・堀 4 区間・明かり・松 40。炎と明かりは伊賀2 の上限の内で、煙は無く、遠くから見せるのは天守だけ",
	function()
		local naiyo = Iga3Shiro.kazuOf(list)
		expect(naiyo.buhin).toBe(#list)
		-- 石灯籠は、投石機を搦手門へ向かう道の上へ動かして 1 つ減った（#311。前は 29）
		expect({ naiyo.akari, naiyo.honoo, naiyo.kemuri }).toEqual({ 28, 15, 0 })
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
			Hiratai = 21,
			Jouheki = 286,
			Yaguramon = 260,
			Sumiyagura = 162,
			Tenshu = 87,
			Komono = 303,
			Ki = 160,
			Hori = 20,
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
			9,
			13,
			22,
		})
		-- 家・物見櫓・木戸・拠点の中の物は無い
		for _, prefix in
			{ "Monomi", "Nijuyagura", "Yashiki", "Kura", "Nagaya", "Kido", "Toride", "Taika", "AkazuNoMon" }
		do
			expect(groupNames(prefix)).toEqual({})
		end
		for _, buhin in list do
			expect(buhin.tooku == true).toBe(buhin.group == "Tenshu")
			-- 炎は篝火（門の両脇と道沿い）の見えない部品だけで、煙は上げない。炎のほかの明かりは石灯籠の火袋だけ
			if buhin.honoo then
				expect(hajimari(buhin.group, "MonAkari") or hajimari(buhin.group, "Kagaribi")).toBe(true)
				expect(hajimari(buhin.name, "Hi")).toBe(true)
				expect(buhin.transparency).toBe(1)
				expect(buhin.honoo.kemuri).toBe(false)
			elseif buhin.akari then
				expect(hajimari(buhin.group, "Toro")).toBe(true)
				expect(hajimari(buhin.name, "Hibukuro")).toBe(true)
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
	"サーバーが出撃のたびに置く物（出撃地点・攻城兵器・罠の置物・大火計地域・部隊の出る場所）に、平たい物のほかの部品がかからない",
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
		expect(haba).toEqual({ Tosekiki = 13, Shosha = 12, Hiyadai = 10, Seiro = 16 })
		expect(#Heiki.listOf(STAGE)).toBe(4)
		local chiiki: { [string]: Haichi.DaikakeiIchi } = {}
		for _, item in mejirushi.daikakeiChiiki do
			chiiki[item.id] = item
		end
		local wana = Wana.get(STAGE) :: Wana.StageTeigi
		for _, teigi in wana.list do
			local c = chiiki[teigi.chiiki]
			table.insert(mono, { `罠の置物 {teigi.id}`, c.x + teigi.okimono.x, c.z + teigi.okimono.z, 4 })
		end
		for _, butai in haichi.butai do
			local kyoten = mejirushi.kyoten[butai.kyoten]
			local zure = butai.deruZure
			if zure then
				table.insert(mono, { `部隊 {butai.id} の出る場所`, kyoten.x + zure.x, kyoten.z + zure.z, 4 })
			end
		end
		expect(#mono >= 4 + 4 + 4 + 4).toBe(true)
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

test(
	"櫓 2 つ（サーバーが置く。高い石垣の台の一辺 17。搦手門と大手門の東脇の、外の門の線の内側）に、城の部品は食い込まない。通れる範囲の外で、小物と松は瓦礫の広がりの外（#282・#311）",
	function()
		local yagura = Heiki.yaguraListOf(STAGE)
		expect(#yagura).toBe(2)
		local han = OkimonoMitame.YAGURA_DAI_HABA / 2
		local sen = Mon.senOf(mejirushi.mon :: any)
		local soto = sen[#sen].z
		for _, item in yagura do
			-- 台の体（立っている姿の足もと）
			local kakaru: { [string]: boolean } = {}
			local chikai = math.huge
			for _, buhin in list do
				if hiratai(buhin) then
					continue
				end
				if kasanaru(buhin, item.x - han, item.x + han, item.z - han, item.z + han) then
					kakaru[buhin.group] = true
				end
				-- 台の周り 1 より近い部品も無い（壁の屋根・櫓門の屋根とすき間がある）
				if kasanaru(buhin, item.x - han - 1, item.x + han + 1, item.z - han - 1, item.z + han + 1) then
					chikai = 0
				end
				-- 小物と松は、瓦礫の広がり（模型の広がり）の外
				local shurui = shuruiOf(buhin)
				if shurui == "Komono" or shurui == "Ki" then
					local sakeru = Iga3Shiro.sakeruOf(item.mitame, Iga3Shiro.SAKERU_YAGURA)
					expect(kasanaru(buhin, item.x - sakeru, item.x + sakeru, item.z - sakeru, item.z + sakeru)).toBe(
						false
					)
				end
			end
			expect(kakaru).toEqual({})
			expect(chikai).toBe(math.huge)
			-- 外の門の線（いちばん南の線）のすぐ内側（北）で、線の壁の厚みの外
			expect(item.z < soto - Iga3Shiro.KABE_ATSUSA / 2 - han).toBe(true)
			expect(soto - item.z < 20).toBe(true)
			-- 通れる範囲（拠点・道・足場）の外。台の四隅と辺の真ん中のどこも入らない
			for _, ten in
				{ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 }, { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 }, { 0, 0 } }
			do
				expect(MichiShoheki.contains(hani, item.x + ten[1] * han, item.z + ten[2] * han, -2)).toBe(false)
			end
		end
		expect(Iga3Shiro.sakeruOf("Sumiyagura", Iga3Shiro.SAKERU_YAGURA)).toBe(13)
	end
)

local function maru(value: number): number
	return math.floor(value * 10 + 0.5) / 10
end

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
	"堀は外の門の線の南（z 78〜104）に、三の丸の幅で東西に 1 本。平たい水の板に低い岸の石を回し、門へ入る 3 本の道・足場・大火計地域の所は切れて土橋になる（#283）",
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
		expect(mizu).toEqual({ { -307.8, -272.2 }, { -211.8, -33.2 }, { 60.2, 231.8 }, { 297.2, 307.8 } })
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
	"郭の壁・堀・松・天守・隅櫓は、水平の箱のどこも道の障壁の通れる範囲（拠点・道・兵器と罠の置物の足場）の外で、柵と岩壁の厚みにもかからない（食い込み 0。#283）",
	function()
		expect(hani.mondai).toEqual({})
		-- 足場と通路（兵器・罠の置物・ずれて出る将・出撃地点）も範囲に入っている
		local ashiba = 0
		for _, shikaku in hani.shikaku do
			if shikaku.kind == "Ashiba" or shikaku.kind == "Tsuro" then
				ashiba += 1
			end
		end
		expect(ashiba >= 8).toBe(true)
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
	"松は高さ 28 以上で、天守・城壁・櫓門・隅櫓・堀と、サーバーが置く櫓（台の一辺 17）に重ならない（#283・#311）",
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
			local han = OkimonoMitame.YAGURA_DAI_HABA / 2
			for _, item in yagura do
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
		expect(kazu).toBe(303)
		-- 門の扉の両脇の篝火は、攻め寄せる側（南）の、口の幅の内。大手門と二の丸門の南は大火計地域（火の堀・爆破罠）なので
		-- 置かず、北の石灯籠だけ。本丸門の北は本丸の範囲なので、南の篝火だけ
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
		expect(hi).toEqual({ KarameteMon = 2, OteMon = 0, SuiMon = 2, NinomaruMon = 0, HonmaruMon = 2 })
	end
)

-- 見通しを遮る箱（向きのある水平の四角と、下の端・上の端の高さ）: 道の障壁の壁（柵は上の端 19、岩壁は 21.25 まで）、天守の
-- ほかの城の部品（外接の箱。屋根のくさびも箱で数えるので、実際より少し広く遮る）、閉じた門の扉
type Saegiri = { x: number, z: number, ux: number, uz: number, hu: number, hv: number, y0: number, y1: number }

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

-- 目 (ex, ey, ez) から点 (tx, ty, tz) への線分が、遮る箱のどれかを通るか
local function saegiru(
	saegiri: { Saegiri },
	ex: number,
	ey: number,
	ez: number,
	tx: number,
	ty: number,
	tz: number
): boolean
	local dx, dy, dz = tx - ex, ty - ey, tz - ez
	for _, o in saegiri do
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

test(
	"櫓は、3 段で兵器を守る所（搦手門の櫓は投石機のそば、大手門の櫓は衝車のそば。護衛の隊が止まる所と兵器の場所）から、目の高さ 5 で、二階の真ん中から上（屋根と上の階）が道の障壁の壁と門の線の壁の上に見える。崩れた後は見えなくなる（#311）",
	function()
		local ME = 5
		local saegiri = saegiriOf()
		local tatsu = OkimonoMitame.katachiOf("Sumiyagura", "Tatsu") :: OkimonoMitame.Katachi
		local kuzureta = OkimonoMitame.katachiOf("Sumiyagura", "Kuzureta") :: OkimonoMitame.Katachi
		local nikai: OkimonoMitame.Buhin? = nil
		local ue0, zangai = 0, 0
		for _, buhin in tatsu.buhin do
			local _, top = Iga3Shiro.takasaOf(buhin)
			ue0 = math.max(ue0, top)
			if buhin.name == "Nikai" then
				nikai = buhin
			end
		end
		for _, buhin in kuzureta.buhin do
			local _, top = Iga3Shiro.takasaOf(buhin)
			zangai = math.max(zangai, top)
		end
		local nikaiShita, nikaiUe = Iga3Shiro.takasaOf(nikai :: OkimonoMitame.Buhin)
		expect(nikaiShita > 47 and nikaiShita < 49).toBe(true)
		expect(ue0 > 70).toBe(true)
		-- 二階の真ん中（高さ約 52）。カメラは体の後ろの高い所にあるので、実際はこれより下（一階）まで写る
		local kara = (nikaiShita + nikaiUe) / 2
		-- 櫓 → 見る兵器
		local miru = { NinoYaguraNishi = "Tosekiki", NinoYaguraHigashi = "Shosha" }
		local mita = 0
		for _, yagura in Heiki.yaguraListOf(STAGE) do
			local heiki = Heiki.get(STAGE, miru[yagura.id]) :: Heiki.Teigi
			local gx, gz = goeiIchiOf(heiki.id)
			mita += 1
			for _, m in { { gx, gz }, { heiki.x, heiki.z } } do
				-- 櫓の真ん中の柱で、見えるいちばん低い高さ
				local hikui = math.huge
				local y = 0.5
				while y < ue0 do
					if not saegiru(saegiri, m[1], ME, m[2], yagura.x, y, yagura.z) then
						hikui = y
						break
					end
					y += 1
				end
				-- 二階の真ん中から上が、柱の全部見える（二階の上半分・三階・屋根）
				if hikui > kara then
					error(`({m[1]}, {m[2]}) から櫓 {yagura.id} は高さ {hikui} より上しか見えない`)
				end
				y = kara
				while y < ue0 do
					expect(saegiru(saegiri, m[1], ME, m[2], yagura.x, y, yagura.z)).toBe(false)
					y += 1
				end
				-- 崩れた後の残骸（台と石垣の根と瓦礫）は、同じ所から見えない（櫓が無くなったと分かる）
				expect(zangai < hikui).toBe(true)
			end
		end
		expect(mita).toBe(2)
		-- 前の場所（二の丸門の東西 ±173, -169）は、同じ所から、高さ 120 でも見えなかった（見えるのは 131 から上）
		for _, id in { "Tosekiki", "Shosha" } do
			local gx, gz = goeiIchiOf(id)
			for _, x in { -173, 173 } do
				for _, takasa in { ue0, 100, 120 } do
					expect(saegiru(saegiri, gx, ME, gz, x, takasa, -169)).toBe(true)
				end
			end
		end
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
