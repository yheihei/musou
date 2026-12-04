--!strict
-- 伊賀3 の甲賀の城の部品の並び（Iga3Shiro.luau）の検査（#240）。配置の構成（Haichi.luau の Iga3）から組んだ部品が、灰箱の
-- 寸法と道筋を変えないこと（門の口・道・拠点の中を塞がない、区画の外へ出ない）、同じ線に並ぶ門が 1 枚の壁に口を並べること、
-- サーバーが出撃のたびに置く物（攻城兵器・罠の置物・出撃地点・部隊の出る場所）にかからないことを確かめる。
-- Studio の見た目の確かめの代わりにはしない
local Config = require("./Config")
local Haichi = require("./Haichi")
local Heiki = require("./Heiki")
local Iga2ShinShiro = require("./Iga2ShinShiro")
local Iga3Shiro = require("./Iga3Shiro")
local Mon = require("./Mon")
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

test(
	"同じ構成からは同じ部品が組め、数は上限の内。まとまりの中で名前が重ならず、床に埋まらず、区画の中に収まる",
	function()
		expect(Iga3Shiro.buhinOf(kosei)).toEqual(list)
		expect(Iga3Shiro.VERSION).toBe("2026-12-04.1")
		expect(#list).toBe(752)
		expect(#list <= Iga3Shiro.BUHIN_MAX).toBe(true)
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
				-- 地面の色と道の板は、上の面を床から 0.16 までにして残りを床の下へ沈める（伊賀2 の表と同じ作り。道の帯は
				-- 重なりがちらつかないよう 1 本ごとに 0.004 ずつ上げるので、18 本目が 0.152）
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
	"骨組みは、城壁 5・櫓門 5・隅櫓 6・外周の壁 4 辺・天守 1・地面 3 帯・道。炎・煙・明かりは無く、遠くから見せるのは天守だけ",
	function()
		local naiyo = Iga3Shiro.kazuOf(list)
		expect(naiyo.buhin).toBe(#list)
		expect({ naiyo.akari, naiyo.honoo, naiyo.kemuri }).toEqual({ 0, 0, 0 })
		expect(Iga3Shiro.AKARI_MAX).toBe(0)
		expect(Iga3Shiro.HONOO_MAX).toBe(0)
		expect(naiyo.shurui.Fumei).toBe(nil)
		expect(naiyo.shurui).toEqual({ Hiratai = 21, Jouheki = 238, Yaguramon = 260, Sumiyagura = 162, Tenshu = 71 })
		expect(groupNames("Kabe")).toEqual({
			"KabeHonmaruMon",
			"KabeKarameteMon",
			"KabeNinomaruMon",
			"KabeOteMon",
			"KabeSuiMon",
		})
		expect(#groupNames("Yaguramon")).toBe(5)
		expect(groupNames("SotoKabe")).toEqual({ "SotoKabeHigashi", "SotoKabeKita", "SotoKabeMinami", "SotoKabeNishi" })
		expect(groupNames("Tenshu")).toEqual({ "Tenshu" })
		for _, buhin in list do
			expect(buhin.tooku == true).toBe(buhin.group == "Tenshu")
			expect(buhin.honoo).toBe(nil)
			expect(buhin.akari).toBe(nil)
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
	"道（つながりの線）の上と拠点の範囲の中には、扉の高さより下に物を置かない。天守は拠点と道の外で、高さ 70 以上",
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
				-- 敵軍の本陣（本丸）の北西。本丸門の線より北
				local x0, x1, _, z1 = Iga3Shiro.hakoOf(buhin)
				expect(x1 < honmaru.x - honmaru.sizeX / 2).toBe(true)
				expect(z1 < -305 - 12).toBe(true)
				expect(x0 > -kosei.kukakuSizeX / 2 + 100).toBe(true)
				expect(michiKyori(buhin) > 40).toBe(true)
			end
		end
		expect(takasa >= 70).toBe(true)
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
		for _, heiki in Heiki.listOf(STAGE) do
			table.insert(mono, { `兵器 {heiki.id}`, heiki.x, heiki.z, 8 })
		end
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
	"二の丸の櫓 2 つ（サーバーの灰箱の塔。12 × 12、中心が二の丸門の線から北へ 8）にかかるのは、その線の壁の化粧だけ（石垣が 3、屋根の軒が 3.2 食い込む）",
	function()
		local yagura = Heiki.yaguraListOf(STAGE)
		expect(#yagura).toBe(2)
		for _, item in yagura do
			-- 塔の体は 12 × 12（HeikiService の YAGURA_SIZE）
			local kakaru: { [string]: boolean } = {}
			local fukasa = 0
			for _, buhin in list do
				if not hiratai(buhin) and kasanaru(buhin, item.x - 6, item.x + 6, item.z - 6, item.z + 6) then
					kakaru[buhin.group] = true
					local _, _, z0 = Iga3Shiro.hakoOf(buhin)
					fukasa = math.max(fukasa, item.z + 6 - z0)
				end
			end
			expect(kakaru).toEqual({ KabeNinomaruMon = true })
			expect(math.abs(fukasa - 3.2) < 0.001).toBe(true)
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
