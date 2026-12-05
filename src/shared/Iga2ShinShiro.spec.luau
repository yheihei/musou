--!strict
-- 伊賀2 の新しい配置の城の部品の並び（Iga2ShinShiro.luau）の検査（#154）。配置の構成（Haichi.luau の Iga2Shin）から組んだ
-- 部品が、灰箱の寸法と道筋を変えないこと（門の口・道・拠点の中を塞がない、区画の外へ出ない）、置き場所の決まり（大きい物は
-- 通れる範囲の外、通路の中の小物は道の中心から離して細く）、明かりと炎の数の上限、屋根のくさびの向きを確かめる。
-- Studio の見た目の確かめの代わりにはしない
local Config = require("./Config")
local Haichi = require("./Haichi")
local Iga2ShinShiro = require("./Iga2ShinShiro")
local MichiShoheki = require("./MichiShoheki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local haichi = Haichi.get("Iga2Shin") :: Haichi.Haichi
local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
local kosei = Iga2ShinShiro.koseiOf(haichi) :: Iga2ShinShiro.Kosei
local list = Iga2ShinShiro.buhinOf(kosei)
-- 抜け道（#334。八の砦 → 七の砦のつながりと、三の門の壁の西の門）を足す前の構成と並び（版 2026-12-04.2。2026-12-05 の
-- 時点でプレースに置いてある城）。延長と炎上の手直しの検査は、この並びで確かめる
local maeKosei = kosei.mae :: Iga2ShinShiro.Kosei
local maeList = Iga2ShinShiro.buhinOf(maeKosei)
-- 炎上の手直し（2026-12-03。#253）の前までの並び（版 2026-11-27.1。2026-12-03 の時点でプレースに置いてある城）
local enchoMade = Iga2ShinShiro.enchoMadeOf(kosei)

-- 道の障壁の通れる範囲（Iga2ShinMichi.spec.luau の nyuryoku と同じ作り方）
local function nyuryoku(): MichiShoheki.Nyuryoku
	local kyoten = {}
	for id, item in mejirushi.kyoten do
		table.insert(kyoten, { id = id, x = item.x, z = item.z, sizeX = item.sizeX, sizeZ = item.sizeZ })
	end
	table.sort(kyoten, function(a, b)
		return a.id < b.id
	end)
	local tsunagari = {}
	for _, item in mejirushi.tsunagari do
		table.insert(tsunagari, { kyotenA = item.kyotenA, kyotenB = item.kyotenB, keiyuten = item.keiyuten })
	end
	local shutsugeki = {}
	for index, chiten in mejirushi.shutsugekiChiten or {} do
		table.insert(shutsugeki, { id = tostring(index), x = chiten.x, z = chiten.z })
	end
	local rakuseki = {}
	for _, chiten in mejirushi.rakusekiChiten do
		table.insert(
			rakuseki,
			{ id = chiten.id, kyotenA = chiten.kyotenA, kyotenB = chiten.kyotenB, x = chiten.x, z = chiten.z }
		)
	end
	return { kyoten = kyoten, tsunagari = tsunagari, shutsugeki = shutsugeki, taihi = {}, rakuseki = rakuseki }
end

local hani = MichiShoheki.build(nyuryoku())

-- 部品の下の端と上の端
local function shita(buhin: Iga2ShinShiro.Buhin): number
	return (Iga2ShinShiro.takasaOf(buhin))
end

-- 通常のカメラ（俯角 15 度。Studio の実測 2026-12-03）で、操作キャラからの水平の距離 kyori の所に写る高さの上端
local function utsuruUe(kyori: number): number
	return 8 + kyori / 4.3
end

local function ue(buhin: Iga2ShinShiro.Buhin): number
	local _, top = Iga2ShinShiro.takasaOf(buhin)
	return top
end

-- 平たい物（地面の色・道）か
local function hiratai(buhin: Iga2ShinShiro.Buhin): boolean
	return ue(buhin) <= Iga2ShinShiro.HIRATAI
end

-- 部品の水平の箱が、四角 (minX, maxX, minZ, maxZ) と重なるか
local function kasanaru(buhin: Iga2ShinShiro.Buhin, minX: number, maxX: number, minZ: number, maxZ: number): boolean
	local x0, x1, z0, z1 = Iga2ShinShiro.hakoOf(buhin)
	return x0 < maxX and x1 > minX and z0 < maxZ and z1 > minZ
end

-- 部品の水平の箱の四隅と中心
local function kadoOf(buhin: Iga2ShinShiro.Buhin): { { number } }
	local x0, x1, z0, z1 = Iga2ShinShiro.hakoOf(buhin)
	return { { x0, z0 }, { x1, z0 }, { x1, z1 }, { x0, z1 }, { buhin.x, buhin.z } }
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
for _, tsunagari in kosei.tsunagari do
	local a, b = kosei.kyoten[tsunagari.kyotenA], kosei.kyoten[tsunagari.kyotenB]
	local points = { { x = a.x, z = a.z } }
	for _, point in tsunagari.keiyuten or {} do
		table.insert(points, { x = point.x, z = point.z })
	end
	table.insert(points, { x = b.x, z = b.z })
	for index = 1, #points - 1 do
		table.insert(kukan, { points[index].x, points[index].z, points[index + 1].x, points[index + 1].z })
	end
end

-- 点から、道の中心線までの距離
local function michiKyori(x: number, z: number): number
	local best = math.huge
	for _, k in kukan do
		best = math.min(best, senKyori(x, z, k[1], k[2], k[3], k[4]))
	end
	return best
end

local function shuruiOf(buhin: Iga2ShinShiro.Buhin): string
	return Iga2ShinShiro.shuruiOf(buhin.group) or "Fumei"
end

local function groupKazu(prefix: string): number
	local found: { [string]: boolean } = {}
	local kazu = 0
	for _, buhin in list do
		if string.sub(buhin.group, 1, #prefix) == prefix and not found[buhin.group] then
			found[buhin.group] = true
			kazu += 1
		end
	end
	return kazu
end

-- まとまりごとの、一番上の高さ
local function takasaOfGroup(): { [string]: number }
	local result: { [string]: number } = {}
	for _, buhin in list do
		result[buhin.group] = math.max(result[buhin.group] or 0, ue(buhin))
	end
	return result
end

test(
	"門の壁の寸法は Config の Mon 節と同じで、構成は拠点 14・門 7・つながり 14・兵站だけのつながり 2。抜け道を足す前の構成（mae）は門 6・つながり 13、承認した版の構成（moto）は拠点 11・門 4・つながり 10",
	function()
		expect(Iga2ShinShiro.KABE_TAKASA).toBe(Config.Mon.Takasa)
		expect(Iga2ShinShiro.KABE_ATSUSA).toBe(Config.Mon.Atsusa)
		local kyoten = 0
		for _ in kosei.kyoten do
			kyoten += 1
		end
		expect(kyoten).toBe(14)
		expect(#kosei.mon).toBe(7)
		expect(#kosei.tsunagari).toBe(14)
		expect(#kosei.heitanTsunagari).toBe(2)
		-- 抜け道（#334）を足す前の構成。抜け道のつながりと門だけが無く、拠点・区画・承認した版の構成は同じ
		expect(maeKosei.mae).toBe(nil)
		expect(#maeKosei.mon).toBe(6)
		expect(#maeKosei.tsunagari).toBe(13)
		expect(maeKosei.kyoten).toBe(kosei.kyoten)
		expect(maeKosei.moto).toBe(kosei.moto)
		for _, mon in maeKosei.mon do
			expect(mon.id ~= "NukeMon").toBe(true)
		end
		for _, item in maeKosei.tsunagari do
			expect(item.kyotenA == "Toride8" and item.kyotenB == "Toride7").toBe(false)
		end
		expect(Iga2ShinShiro.buhinOf(maeKosei)).toEqual(maeList)
		expect(kosei.kukakuSizeX).toBe(800)
		expect(kosei.kukakuSizeZ).toBe(2000)
		-- 承認した版（2026-11-21.6）の構成。脱出地点は今の九の砦の場所にあり、区画の南北は 1300
		local moto = kosei.moto :: Iga2ShinShiro.Kosei
		expect(moto.moto).toBe(nil)
		local motoKyoten = 0
		for _ in moto.kyoten do
			motoKyoten += 1
		end
		expect(motoKyoten).toBe(11)
		expect(#moto.mon).toBe(4)
		expect(#moto.tsunagari).toBe(10)
		expect(moto.kukakuSizeX).toBe(800)
		expect(moto.kukakuSizeZ).toBe(1300)
		expect(moto.kyoten.DasshutsuChi).toEqual({ x = -120, z = -560, sizeX = 80, sizeZ = 80 })
		expect(moto.kyoten.Toride9).toBe(nil)
		expect(moto.kyoten.Toride7).toBe(kosei.kyoten.Toride7)
		expect(moto.tsunagari[10].kyotenA).toBe("Toride7")
		expect(moto.tsunagari[10].kyotenB).toBe("DasshutsuChi")
		-- 構成の表（Haichi の持ち物）は書き換えない
		expect(mejirushi.kyoten.DasshutsuChi.z).toBe(-930)
	end
)

test("外接の箱は、回した部品と傾けた部品（pitch・roll）も数える", function()
	local function buhin(yaw: number, pitch: number?, roll: number?): Iga2ShinShiro.Buhin
		return {
			group = "T",
			name = "T",
			x = 0,
			y = 10,
			z = 0,
			sx = 10,
			sy = 2,
			sz = 4,
			yaw = yaw,
			pitch = pitch,
			roll = roll,
			color = { 0, 0, 0 },
			material = "Wood",
		}
	end
	local function chikai(a: number, b: number): boolean
		return math.abs(a - b) < 1e-6
	end
	local function miru(b: Iga2ShinShiro.Buhin, hx: number, hy: number, hz: number)
		local x0, x1, z0, z1 = Iga2ShinShiro.hakoOf(b)
		local y0, y1 = Iga2ShinShiro.takasaOf(b)
		expect(chikai(x1, hx) and chikai(x0, -hx)).toBe(true)
		expect(chikai(y1, 10 + hy) and chikai(y0, 10 - hy)).toBe(true)
		expect(chikai(z1, hz) and chikai(z0, -hz)).toBe(true)
	end
	miru(buhin(0), 5, 1, 2)
	miru(buhin(90), 2, 1, 5)
	-- roll 90 でローカルの X（長さ 10）が上を向く（縦の円柱の立て方）
	miru(buhin(0, nil, 90), 1, 5, 2)
	-- pitch 90 でローカルの Z（長さ 4）が縦になる
	miru(buhin(0, 90), 5, 2, 1)
	-- yaw 90 の後の roll 90: 長さは上、ローカルの Z は東西
	miru(buhin(90, nil, 90), 2, 5, 1)
	local s = math.sin(math.rad(30))
	local c = math.cos(math.rad(30))
	miru(buhin(0, nil, 30), 5 * c + 1 * s, 5 * s + 1 * c, 2)
end)

test(
	"同じ構成からは同じ部品が組め、数は上限の内。まとまりの中で名前が重ならず、形と寸法が正しい",
	function()
		expect(Iga2ShinShiro.buhinOf(kosei)).toEqual(list)
		expect(Iga2ShinShiro.VERSION).toBe("2026-12-05.1")
		expect(Iga2ShinShiro.BUHIN_MAX <= 3100).toBe(true)
		expect(#list > 1500).toBe(true)
		expect(#list <= Iga2ShinShiro.BUHIN_MAX).toBe(true)
		local katachi = { Block = true, Wedge = true, Cylinder = true, Ball = true }
		local names: { [string]: boolean } = {}
		for _, buhin in list do
			local key = `{buhin.group}/{buhin.name}`
			expect(names[key]).toBe(nil)
			names[key] = true
			expect(buhin.sx >= 0.1 and buhin.sy >= 0.1 and buhin.sz >= 0.1).toBe(true)
			expect(buhin.sx <= 2048 and buhin.sy <= 2048 and buhin.sz <= 2048).toBe(true)
			expect(#buhin.color).toBe(3)
			for _, iro in buhin.color do
				expect(iro >= 0 and iro <= 255).toBe(true)
			end
			expect(buhin.shape == nil or katachi[buhin.shape] == true).toBe(true)
			if buhin.shape == "Ball" then
				expect(buhin.sx == buhin.sy and buhin.sy == buhin.sz).toBe(true)
			elseif buhin.shape == "Cylinder" then
				expect(buhin.sy).toBe(buhin.sz)
			end
			expect(buhin.transparency == nil or (buhin.transparency >= 0 and buhin.transparency <= 1)).toBe(true)
			-- 床に埋めない。地面の色と道の板だけは、上の面を床から 0.15 までにして残りを床の下へ沈める（当たりの無い板に
			-- 足が埋まって見える分を、伊賀1 の広場と道の板と同じ高さまでにする）
			if hiratai(buhin) then
				expect(ue(buhin) > 0 and ue(buhin) <= 0.15).toBe(true)
			else
				-- 傾けた材（足・筋交い・落ちた梁）は、角が床へ少し沈むのを許す
				local yurushi = if buhin.pitch or buhin.roll then -0.6 else -0.001
				if shita(buhin) < yurushi then
					error(`{key} が床に埋まっている（{shita(buhin)}）`)
				end
			end
		end
	end
)

test(
	"承認した版（2026-11-21.6）の構成で先に組んだ部品は、延長にかかる物のほかは動かさない。延長の範囲には松・家・櫓を散らさない",
	function()
		local moto = kosei.moto :: Iga2ShinShiro.Kosei
		local motoList = Iga2ShinShiro.buhinOf(moto)
		-- プレースに置いてある版の部品の数・明かり・炎
		local motoKazu = Iga2ShinShiro.kazuOf(motoList)
		expect({ motoKazu.buhin, motoKazu.akari, motoKazu.honoo }).toEqual({ 2472, 59, 45 })
		-- 延長までの並び（炎上の手直しの前。手直しで動く物は、次の検査で数える）と比べる
		local ima: { [string]: Iga2ShinShiro.Buhin } = {}
		for _, buhin in enchoMade do
			ima[`{buhin.group}/{buhin.name}`] = buhin
		end
		-- 同じまとまり・同じ名前で、位置・大きさ・向き・色・炎がそのまま残った数と、そうでない部品のまとまり
		local nokotta = 0
		local kawatta: { [string]: boolean } = {}
		for _, buhin in motoList do
			local now = ima[`{buhin.group}/{buhin.name}`]
			local onaji = false
			if now then
				onaji = pcall(function()
					expect(now).toEqual(buhin)
				end)
			end
			if onaji then
				nokotta += 1
			else
				kawatta[buhin.group] = true
			end
		end
		local names: { string } = {}
		for group in kawatta do
			table.insert(names, group)
		end
		table.sort(names)
		-- 外れるのは、前の脱出地点（今の九の砦。範囲が 80 から 90 へ、味方軍から敵軍へ）の物見櫓と旗、七の砦から前の脱出地点への
		-- 道の帯と両端の木戸（同じ道へ組み直す。北の端の木戸は九の砦の縁へ 5 ずれる）、九の砦の範囲の柵にかかる二重櫓、
		-- 九の砦から十の砦への道にかかる屋敷、前の北の外周の壁（五の門の壁に替わる）
		expect(names).toEqual({
			"Kido19",
			"Kido20",
			"Michi",
			"Nijuyagura5",
			"SotoKabeKita",
			"TorideDasshutsuChi",
			"Yashiki1",
		})
		expect(nokotta).toBe(2363)
		-- 七の砦より南は、何も変わらない
		for _, buhin in motoList do
			if kawatta[buhin.group] and buhin.group ~= "Michi" then
				expect(buhin.z < -400).toBe(true)
			end
		end
		-- 延長の範囲（承認した版の北の縁より北）に、松・家・通路の脇の櫓は無い
		local kita = -moto.kukakuSizeZ / 2
		for _, buhin in list do
			local shurui = shuruiOf(buhin)
			if shurui == "Ki" or shurui == "Ie" or shurui == "Yagura" then
				local _, _, z0 = Iga2ShinShiro.hakoOf(buhin)
				expect(z0 >= kita).toBe(true)
			end
		end
	end
)

test(
	"炎上の手直し（2026-12-03・12-04）は、延長までの並び（版 2026-11-27.1。部品 2918・明かり 62・炎 48）から火 7 つだけを外すか付け替え、ほかの 2911 部品は動かさない",
	function()
		local maeKazu = Iga2ShinShiro.kazuOf(enchoMade)
		expect({ maeKazu.buhin, maeKazu.akari, maeKazu.honoo, maeKazu.kemuri }).toEqual({ 2918, 62, 48, 15 })
		expect(Iga2ShinShiro.enchoMadeOf(kosei)).toEqual(enchoMade)
		local ima: { [string]: Iga2ShinShiro.Buhin } = {}
		for _, buhin in maeList do
			ima[`{buhin.group}/{buhin.name}`] = buhin
		end
		local mae: { [string]: boolean } = {}
		local maeHi: Iga2ShinShiro.Buhin? = nil
		local nokotta = 0
		local kawatta: { string } = {}
		for _, buhin in enchoMade do
			local key = `{buhin.group}/{buhin.name}`
			mae[key] = true
			if key == "Tenshu/Hi" then
				maeHi = buhin
			end
			local now = ima[key]
			local onaji = now ~= nil and pcall(function()
				expect(now).toEqual(buhin)
			end)
			if onaji then
				nokotta += 1
			else
				-- 動くのは炎の部品（見えない部品）だけ
				expect(buhin.honoo ~= nil and buhin.transparency == 1).toBe(true)
				table.insert(kawatta, key)
			end
		end
		table.sort(kawatta)
		-- 隅櫓の火 4 つは外した（区画の東西の端で、通常のカメラにほぼ写らない）。一の門の屋根の端の火は、同じ名前のまま、
		-- 写る高さへ下ろして幅を広げた。天守は、上の重の屋根の火のほかの 2 つを、体の外の空を背にする所へ出した（2026-12-04）
		expect(kawatta).toEqual({
			"SumiyaguraMon1Nishi/Hi",
			"SumiyaguraMon2Higashi/Hi",
			"SumiyaguraMon3Nishi/Hi",
			"SumiyaguraMon4Higashi/Hi",
			"Tenshu/Hi2",
			"Tenshu/Hi3",
			"YaguramonMon1/Hi",
		})
		expect(nokotta).toBe(2911)
		expect(ima["Tenshu/Hi"]).toEqual(maeHi)
		expect(ima["Tenshu/Hi3"] ~= nil and ima["YaguramonMon1/Hi"] ~= nil).toBe(true)
		expect(ima["SumiyaguraMon1Nishi/Hi"]).toBe(nil)
		-- 足した部品は、門の櫓の表（火と燃えさし）・天守の足元の燃えさし・道の突き当たりの焼け落ちた建物・脱出地点の篝火の炎
		local tashita: { [string]: number } = {}
		for _, buhin in maeList do
			if not mae[`{buhin.group}/{buhin.name}`] then
				tashita[buhin.group] = (tashita[buhin.group] or 0) + 1
			end
		end
		expect(tashita).toEqual({
			YaguramonMon1 = 2,
			YaguramonMon3 = 2,
			YaguramonMon6 = 2,
			-- 天守は燃えさし 2 と、炎の形の光る部品 12（#273）
			Tenshu = 14,
			TaikaDasshutsuChi = 13,
			TorideDasshutsuChi = 1,
		})
		expect(#maeList).toBe(2948)
	end
)

test("どの部品も区画の中に収まる", function()
	local hanX, hanZ = kosei.kukakuSizeX / 2, kosei.kukakuSizeZ / 2
	for _, buhin in list do
		local x0, x1, z0, z1 = Iga2ShinShiro.hakoOf(buhin)
		if not (x0 >= -hanX and x1 <= hanX and z0 >= -hanZ and z1 <= hanZ) then
			error(`{buhin.group}/{buhin.name} が区画の外へ出ている（{x0}, {x1}, {z0}, {z1}）`)
		end
	end
end)

test(
	"どのまとまりも種類が決まる。櫓門 7・開かない門 1・隅櫓 12・天守 1、通路の脇の櫓と家と松がある",
	function()
		local kazu: { [string]: number } = {}
		local found: { [string]: boolean } = {}
		for _, buhin in list do
			local shurui = Iga2ShinShiro.shuruiOf(buhin.group)
			if shurui == nil then
				error(`{buhin.group} の種類が決まらない`)
			end
			if not found[buhin.group] then
				found[buhin.group] = true
				kazu[shurui :: string] = (kazu[shurui :: string] or 0) + 1
			end
		end
		-- 一〜六の門と抜け道の門（#334）。隅櫓は線の両端なので、同じ線に門を足しても増えない
		expect(kazu.Yaguramon).toBe(7)
		expect(kazu.AkazuNoMon).toBe(1)
		expect(kazu.Sumiyagura).toBe(12)
		expect(kazu.Tenshu).toBe(1)
		expect(kazu.Toride).toBe(14)
		-- 道の突き当たりの焼け落ちた建物（炎上の手直し 2026-12-03）
		expect(kazu.Taika).toBe(1)
		expect(kazu.Yagura >= 8).toBe(true)
		expect(kazu.Ie >= 10 and kazu.Ie <= 16).toBe(true)
		expect(kazu.Ki >= 40 and kazu.Ki <= 70).toBe(true)
		-- 数の内訳は部品の数と合う
		local naiyo = Iga2ShinShiro.kazuOf(list)
		local goukei = 0
		for _, n in naiyo.shurui do
			goukei += n
		end
		expect(goukei).toBe(#list)
		expect(naiyo.shurui.Fumei).toBe(nil)
	end
)

test(
	"門の口には、扉の高さより下に物を置かない（道と地面の色を除く）。口の上を櫓が渡る",
	function()
		for _, mon in kosei.mon do
			local han = mon.haba / 2
			local watari = false
			for _, buhin in list do
				if hiratai(buhin) or not kasanaru(buhin, mon.x - han, mon.x + han, mon.z - 12, mon.z + 12) then
					continue
				end
				-- 口の上にあるのは、扉の高さより上の物だけ
				if shita(buhin) < Iga2ShinShiro.KABE_TAKASA then
					error(`{buhin.group}/{buhin.name} が {mon.id} の口にかかる（下の端 {shita(buhin)}）`)
				end
				watari = true
			end
			expect(watari).toBe(true)
		end
		expect(groupKazu("Yaguramon")).toBe(7)
	end
)

test(
	"道（つながりの線）の上には、扉の高さより下に物を置かない。道の帯はつながりの区間の数だけある",
	function()
		for _, k in kukan do
			for _, buhin in list do
				if hiratai(buhin) or shita(buhin) >= Iga2ShinShiro.KABE_TAKASA then
					continue
				end
				-- 箱の四隅と中心のどれも、道の中心線から MICHI_AKI より離れている
				local x0, x1, z0, z1 = Iga2ShinShiro.hakoOf(buhin)
				local chikai = math.huge
				for _, kado in kadoOf(buhin) do
					chikai = math.min(chikai, senKyori(kado[1], kado[2], k[1], k[2], k[3], k[4]))
				end
				-- 道が箱を横切る場合（四隅が両側に離れている長い壁など）も拾う: 道の両端と中点から箱までの距離
				for _, ten in { { k[1], k[2] }, { k[3], k[4] }, { (k[1] + k[3]) / 2, (k[2] + k[4]) / 2 } } do
					local dx = math.max(x0 - ten[1], 0, ten[1] - x1)
					local dz = math.max(z0 - ten[2], 0, ten[2] - z1)
					chikai = math.min(chikai, math.sqrt(dx * dx + dz * dz))
				end
				if chikai < Iga2ShinShiro.MICHI_AKI then
					error(`{buhin.group}/{buhin.name} が道にかかる（{chikai}）`)
				end
			end
		end
		local michi = 0
		for _, buhin in list do
			if buhin.group == "Michi" then
				michi += 1
				expect(hiratai(buhin)).toBe(true)
				expect(buhin.sx).toBe(Iga2ShinShiro.MICHI_HABA)
			end
		end
		expect(michi).toBe(#kukan)
	end
)

test(
	"拠点の範囲の中に立つのは、その拠点の物見櫓・旗・篝火だけで、道から一番遠い角の近くに寄せてある（広さを残す）",
	function()
		for id, item in kosei.kyoten do
			local yuka = 0
			-- その拠点のまとまりの箱の広がり
			local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
			for _, buhin in list do
				if buhin.group == `Toride{id}` then
					if buhin.name == "Yuka" then
						yuka += 1
					end
					-- 道の障壁の柵と二重になる柵は置かない
					expect(string.sub(buhin.name, 1, 4) == "Saku").toBe(false)
					local x0, x1, z0, z1 = Iga2ShinShiro.hakoOf(buhin)
					minX, maxX = math.min(minX, x0), math.max(maxX, x1)
					minZ, maxZ = math.min(minZ, z0), math.max(maxZ, z1)
					continue
				end
				if hiratai(buhin) then
					continue
				end
				-- 範囲の縁から 1 だけ内側の四角と重ならない
				local naka = kasanaru(
					buhin,
					item.x - item.sizeX / 2 + 1,
					item.x + item.sizeX / 2 - 1,
					item.z - item.sizeZ / 2 + 1,
					item.z + item.sizeZ / 2 - 1
				)
				if naka then
					error(`{buhin.group}/{buhin.name} が拠点 {id} の範囲の中にある`)
				end
			end
			-- 物見櫓は拠点ごとに 1 つ
			expect(yuka).toBe(1)
			-- 範囲の中にあり、1 つの角から 24 スタッドの四角に収まる
			local hx, hz = item.sizeX / 2, item.sizeZ / 2
			expect(minX >= item.x - hx and maxX <= item.x + hx and minZ >= item.z - hz and maxZ <= item.z + hz).toBe(
				true
			)
			expect(maxX - minX <= 24 and maxZ - minZ <= 24).toBe(true)
			expect(math.min(minX - (item.x - hx), item.x + hx - maxX) <= 4).toBe(true)
			expect(math.min(minZ - (item.z - hz), item.z + hz - maxZ) <= 4).toBe(true)
		end
	end
)

test(
	"大きい物（天守・櫓・屋敷・蔵・長屋・松・隅櫓・開かない門）は、水平の箱の四隅と中心がどれも通れる範囲の外（柵の厚みより外）",
	function()
		local kazu = 0
		for _, buhin in list do
			if not Iga2ShinShiro.OOKII[shuruiOf(buhin)] then
				continue
			end
			kazu += 1
			for _, kado in kadoOf(buhin) do
				if MichiShoheki.contains(hani, kado[1], kado[2], 0) then
					error(`{buhin.group}/{buhin.name} が通れる範囲の中にある（{kado[1]}, {kado[2]}）`)
				end
				if MichiShoheki.contains(hani, kado[1], kado[2], -Config.MichiShoheki.Atsusa) then
					error(`{buhin.group}/{buhin.name} が道の障壁の柵にかかる（{kado[1]}, {kado[2]}）`)
				end
			end
		end
		expect(kazu > 800).toBe(true)
		-- 塀（丸い頂まで 19）の上に見える高さ
		local takasa = takasaOfGroup()
		for group, top in takasa do
			local shurui = Iga2ShinShiro.shuruiOf(group)
			if shurui == "Yagura" or shurui == "Sumiyagura" then
				expect(top >= 30 and top <= 46).toBe(true)
			elseif shurui == "Ie" then
				expect(top >= 22 and top <= 30).toBe(true)
			elseif shurui == "Ki" then
				expect(top >= 28).toBe(true)
			end
		end
	end
)

test(
	"通路の中の小物（篝火・石灯籠・幟・木戸）は通れる範囲の中で、道の中心線から KOMONO_AKI 以上離れ、太さが KOMONO_FUTOSA 以下。木戸の笠木は扉の高さより上を渡る",
	function()
		local hikui, takai = 0, 0
		for _, buhin in list do
			if shuruiOf(buhin) ~= "Komono" then
				continue
			end
			if shita(buhin) >= Iga2ShinShiro.KABE_TAKASA then
				-- 道の上を渡る材（木戸の貫と笠木）
				expect(string.sub(buhin.group, 1, 4)).toBe("Kido")
				takai += 1
				continue
			end
			hikui += 1
			local x0, x1, z0, z1 = Iga2ShinShiro.hakoOf(buhin)
			if x1 - x0 > Iga2ShinShiro.KOMONO_FUTOSA + 1e-6 or z1 - z0 > Iga2ShinShiro.KOMONO_FUTOSA + 1e-6 then
				error(`{buhin.group}/{buhin.name} が太い（{x1 - x0} × {z1 - z0}）`)
			end
			for _, kado in kadoOf(buhin) do
				if not MichiShoheki.contains(hani, kado[1], kado[2], 0) then
					error(`{buhin.group}/{buhin.name} が通れる範囲の外にある`)
				end
				if michiKyori(kado[1], kado[2]) < Iga2ShinShiro.KOMONO_AKI then
					error(`{buhin.group}/{buhin.name} が道の中心に近い（{michiKyori(kado[1], kado[2])}）`)
				end
			end
		end
		expect(hikui > 100).toBe(true)
		-- 木戸は、つながりの両端の入口に 1 つずつ。貫と笠木が 1 本ずつ
		expect(groupKazu("Kido")).toBe(2 * #kosei.tsunagari)
		expect(takai).toBe(2 * groupKazu("Kido"))
		-- 門の扉の両脇に篝火
		for _, mon in kosei.mon do
			local hi = 0
			for _, buhin in list do
				if buhin.group == `MonAkari{mon.id}` and buhin.honoo then
					hi += 1
					expect(math.abs(buhin.x - mon.x) < mon.haba / 2).toBe(true)
					expect(math.abs(buhin.z - mon.z) > 12 and math.abs(buhin.z - mon.z) < 20).toBe(true)
				end
			end
			expect(hi).toBe(2)
		end
		expect(groupKazu("Kagaribi") + groupKazu("Toro") >= 12).toBe(true)
		expect(groupKazu("Nobori") >= 8).toBe(true)
	end
)

test("城壁の化粧は門の壁と外周の壁の線の上にあり、道の障壁の通路へ出ない", function()
	local atsusa = Iga2ShinShiro.KABE_ATSUSA
	local hanX, hanZ = kosei.kukakuSizeX / 2, kosei.kukakuSizeZ / 2
	-- 南の外周の壁の化粧は、承認した版の線（z 650）に残してある（ハヤテの陣から南を見た景色を変えない）
	local motoHanZ = (kosei.moto :: Iga2ShinShiro.Kosei).kukakuSizeZ / 2
	local kazu = 0
	for _, buhin in list do
		local shurui = shuruiOf(buhin)
		if shurui ~= "Jouheki" and shurui ~= "Yaguramon" then
			continue
		end
		kazu += 1
		local x0, x1, z0, z1 = Iga2ShinShiro.hakoOf(buhin)
		-- 門の壁の線（南北へ 12 まで。櫓門の屋根の出を含む）か、外周の壁（内へ 8 まで）の上
		local sen = false
		for _, mon in kosei.mon do
			sen = sen or (z0 >= mon.z - 12 and z1 <= mon.z + 12)
		end
		sen = sen
			or x0 >= hanX - atsusa - 8
			or x1 <= -hanX + atsusa + 8
			or (z0 >= motoHanZ - atsusa - 8 and z1 <= motoHanZ)
			or z1 <= -hanZ + atsusa + 8
		if not sen then
			error(`{buhin.group}/{buhin.name} が壁の線から離れている`)
		end
		-- 扉の高さより下の部品は、通れる範囲の中へ出ない（口の両脇の柵の厚みの中まで）
		if shita(buhin) < Iga2ShinShiro.KABE_TAKASA then
			for _, kado in kadoOf(buhin) do
				if MichiShoheki.contains(hani, kado[1], kado[2], 0.2) then
					error(`{buhin.group}/{buhin.name} が通路へ出ている（{kado[1]}, {kado[2]}）`)
				end
			end
		end
	end
	expect(kazu > 300).toBe(true)
end)

test(
	"開かない門は、兵站だけのつながりが二の門の壁を越える (-120, 0) に 1 つ。口は開けず、扉が壁の両面を塞ぐ",
	function()
		expect(groupKazu("AkazuNoMon")).toBe(1)
		local tobira = {}
		local top = 0
		for _, buhin in list do
			if buhin.group == "AkazuNoMonMon2" then
				top = math.max(top, ue(buhin))
				if buhin.name:sub(1, 6) == "Tobira" then
					table.insert(tobira, buhin)
				end
			end
		end
		expect(#tobira).toBe(2)
		local kita, minami = false, false
		for _, buhin in tobira do
			expect(buhin.x).toBe(-120)
			-- 地面から扉の高さの近くまで塞ぐ
			expect(buhin.y - buhin.sy / 2).toBe(0)
			expect(buhin.y + buhin.sy / 2 >= 20).toBe(true)
			-- 石垣（壁の中心から厚みの半分 + 2）より外の面にある
			expect(math.abs(buhin.z) - buhin.sz / 2 >= Iga2ShinShiro.KABE_ATSUSA / 2 + 2).toBe(true)
			kita = kita or buhin.z < 0
			minami = minami or buhin.z > 0
		end
		expect(kita and minami).toBe(true)
		-- 塀越しに櫓の上が見える高さ（遊べる門の櫓門より高い）
		expect(top >= 50).toBe(true)
		local takasa = takasaOfGroup()
		for _, mon in kosei.mon do
			expect(takasa[`Yaguramon{mon.id}`] >= 40).toBe(true)
			expect(takasa[`Yaguramon{mon.id}`] < top).toBe(true)
			-- 遊べる門（二の門の口は x 230）とは離れている
			expect(math.abs(mon.x - -120) > mon.haba or mon.z ~= 0).toBe(true)
		end
		-- 兵站だけのつながりには道の帯を敷かない
		for _, buhin in list do
			if buhin.group == "Michi" then
				expect(buhin.name == "Toride1_Toride8" or buhin.name == "Toride3_Toride8").toBe(false)
			end
		end
	end
)

test(
	"天守は 1 つで高さ 70 以上、遠くからも見せる（tooku）。敵軍の本陣の西にあり、上の重の屋根と、体の外の脇 2 か所（空を背にする）が燃えている。脇の火は、六の砦から来る道の HUD の文字より下に写る",
	function()
		local top = 0
		local hi, kemuri, waki = 0, 0, 0
		local minX, maxX = math.huge, -math.huge
		local minZ, maxZ = math.huge, -math.huge
		local wakiHi: { Iga2ShinShiro.Buhin } = {}
		local yaneY = -math.huge
		for _, buhin in list do
			if buhin.group == "Tenshu" then
				top = math.max(top, ue(buhin))
				expect(buhin.tooku).toBe(true)
				local x0, x1, z0, z1 = Iga2ShinShiro.hakoOf(buhin)
				if buhin.honoo then
					hi += 1
					yaneY = math.max(yaneY, buhin.y)
					table.insert(wakiHi, buhin)
					if buhin.honoo.kemuri then
						kemuri += 1
					end
				elseif buhin.name ~= "Okibi4" and buhin.name ~= "Okibi5" then
					minX, maxX = math.min(minX, x0), math.max(maxX, x1)
					minZ, maxZ = math.min(minZ, z0), math.max(maxZ, z1)
				end
			else
				expect(buhin.tooku).toBe(nil)
			end
		end
		local toride6, toride7 = kosei.kyoten.Toride6, kosei.kyoten.Toride7
		local tx, tz = (minX + maxX) / 2, (minZ + maxZ) / 2
		for _, buhin in wakiHi do
			if buhin.y < yaneY then
				waki += 1
				-- 1 スタッドの部品で、承認した版の火（大きさ 7 まで）より大きい。上の重の体（四重目から上。幅 26）の外で、
				-- 高さは三重目〜四重目の軒（40〜50）
				expect({ buhin.sx, buhin.sz }).toEqual({ 1, 1 })
				expect((buhin.honoo :: Iga2ShinShiro.Honoo).okisa).toBe(9)
				expect(math.abs(buhin.z - tz) >= 20).toBe(true)
				expect(buhin.y >= 40 and buhin.y <= 50).toBe(true)
				-- 本陣（東）の側へ寄せてある
				expect(buhin.x > tx and buhin.x < toride7.x - toride7.sizeX / 2).toBe(true)
				-- 六の砦と七の砦の中ほど（道の上）から、HUD の文字より下（高さ 8 + 距離 / 4.3）に炎の根元が写る
				local mx, mz = (toride6.x + toride7.x) / 2, (toride6.z + toride7.z) / 2
				local kyori = math.sqrt((mx - buhin.x) ^ 2 + (mz - buhin.z) ^ 2)
				expect(kyori > 150 and kyori < 270).toBe(true)
				expect(buhin.y <= utsuruUe(kyori)).toBe(true)
			end
		end
		expect(top >= 70 and top <= 90).toBe(true)
		expect(hi).toBe(3)
		expect(kemuri).toBe(2)
		expect(waki).toBe(2)
		-- 道の来る側（六の砦は天守より南）の脇の火が煙つき。反対の側の角の火は煙なし
		for _, buhin in wakiHi do
			if buhin.y < yaneY then
				expect((buhin.honoo :: Iga2ShinShiro.Honoo).kemuri).toBe((buhin.z > tz) == (toride6.z > tz))
			end
		end
		-- 七の砦（敵軍の本陣）の範囲の西
		local honjin = kosei.kyoten.Toride7
		expect(kosei.honjin.Toride7 and kosei.gun.Toride7 == "Tekigun").toBe(true)
		expect(maxX < honjin.x - honjin.sizeX / 2).toBe(true)
		expect(honjin.x - honjin.sizeX / 2 - maxX <= 40).toBe(true)
	end
)

test(
	"明かり（PointLight）は 66 個まで、炎は 51 個まで（承認した版の 60 と 45 に、延長の門 2 つと抜け道の門の両脇の篝火 6 つ。炎上の手直しでも上げない）。炎は見えない部品に付き、城の中の味方拠点の物見櫓が燃えている",
	function()
		expect(Iga2ShinShiro.AKARI_MAX <= 66).toBe(true)
		expect(Iga2ShinShiro.HONOO_MAX <= 51).toBe(true)
		local naiyo = Iga2ShinShiro.kazuOf(list)
		expect(naiyo.akari <= Iga2ShinShiro.AKARI_MAX).toBe(true)
		expect(naiyo.honoo <= Iga2ShinShiro.HONOO_MAX).toBe(true)
		expect({ naiyo.buhin, naiyo.akari, naiyo.honoo, naiyo.kemuri }).toEqual({ 3058, 65, 51, 12 })
		-- 抜け道を足す前（版 2026-12-04.2）
		local maeNaiyo = Iga2ShinShiro.kazuOf(maeList)
		expect({ maeNaiyo.buhin, maeNaiyo.akari, maeNaiyo.honoo, maeNaiyo.kemuri }).toEqual({ 2948, 63, 49, 12 })
		local shuruiGoto: { [string]: number } = {}
		local mikata, hiroi = 0, 0
		for _, buhin in list do
			local honoo, akari = buhin.honoo, buhin.akari
			if honoo then
				expect(buhin.transparency).toBe(1)
				-- 1 スタッドの部品。幅のある炎（炎上の手直し 2026-12-03）だけ、厚み 1 のまま横に長い
				expect(buhin.sy).toBe(1)
				if buhin.sx ~= 1 or buhin.sz ~= 1 then
					hiroi += 1
					local shurui = shuruiOf(buhin)
					expect(shurui == "Yaguramon" or shurui == "Tenshu" or shurui == "Taika").toBe(true)
					expect(math.max(buhin.sx, buhin.sz) <= 70 and math.min(buhin.sx, buhin.sz) <= 4).toBe(true)
				end
				-- 天守の脇の火（2026-12-04）だけ 9。ほかは 8 まで
				expect(honoo.okisa > 0 and honoo.okisa <= (if shuruiOf(buhin) == "Tenshu" then 9 else 8)).toBe(true)
				shuruiGoto[shuruiOf(buhin)] = (shuruiGoto[shuruiOf(buhin)] or 0) + 1
				if buhin.group == "TorideMikataKyoten" and buhin.y > 14 then
					mikata += 1
				end
			end
			if akari then
				expect(akari.range > 0 and akari.range <= 60).toBe(true)
				expect(akari.brightness > 0).toBe(true)
				expect(#akari.color).toBe(3)
			end
			-- Neon は炭・燃えさしと、窓・灯籠・提灯の灯りと、炎の形の光る部品（#273）だけ
			if buhin.material == "Neon" then
				local ok = false
				for _, word in { "Okibi", "Sumi", "Mado", "Hibukuro", "Chochin", "HonooKata" } do
					ok = ok or string.find(buhin.name, word, 1, true) ~= nil
				end
				if not ok then
					error(`{buhin.group}/{buhin.name} が Neon`)
				end
			end
		end
		-- 城の中の味方拠点（攻められている側）の物見櫓の上の炎
		expect(mikata).toBe(1)
		-- 燃えているのは、天守・家・櫓・門の櫓の表・道の突き当たりの焼け落ちた建物と、拠点と通路の篝火。隅櫓の火は、
		-- 炎上の手直し（2026-12-03）で外して門と突き当たりへ回した（焼けた姿と燃えさしは残る）
		expect(shuruiGoto.Tenshu).toBe(3)
		expect(shuruiGoto.Ie).toBe(6)
		expect(shuruiGoto.Yagura).toBe(5)
		expect(shuruiGoto.Sumiyagura).toBe(nil)
		expect(shuruiGoto.Yaguramon).toBe(4)
		expect(shuruiGoto.Taika).toBe(1)
		expect(shuruiGoto.Toride).toBe(13)
		-- 拠点と通路の篝火 17 に、抜け道の門の両脇の篝火 2（#334）
		expect(shuruiGoto.Komono).toBe(19)
		-- 幅のある炎は、門の櫓の表 3 つと一の門の東の袖・天守の本陣の側の面・突き当たり
		expect(hiroi).toBe(5)
		-- 延長の範囲（承認した版の北の縁より北）の炎と明かりは、六の門の両脇の篝火と、六の門の櫓の表・脱出地点の先の
		-- 焼け落ちた建物・脱出地点の篝火（五の門の両脇の篝火は、縁のすぐ南）
		local kita = -(kosei.moto :: Iga2ShinShiro.Kosei).kukakuSizeZ / 2
		local encho: { string } = {}
		for _, buhin in list do
			if (buhin.honoo or buhin.akari) and buhin.z < kita then
				table.insert(encho, buhin.group)
			end
		end
		table.sort(encho)
		expect(encho).toEqual({
			"MonAkariMon6",
			"MonAkariMon6",
			"TaikaDasshutsuChi",
			"TorideDasshutsuChi",
			"YaguramonMon6",
		})
	end
)

test(
	"開幕の正面（出撃地点にいちばん近い一の門）は、櫓の表が端から端まで燃えている。出撃地点から写る高さで、扉の高さより上。煙は道の外の東の袖から上がる",
	function()
		local saisho = (kosei.shutsugeki :: { { x: number, z: number } })[1]
		local mon = kosei.mon[1]
		for _, hoka in kosei.mon do
			if math.abs(hoka.z - saisho.z) < math.abs(mon.z - saisho.z) then
				mon = hoka
			end
		end
		expect(mon.id).toBe("Mon1")
		local zenbu, sode = 0, 0
		for _, buhin in list do
			local honoo = buhin.honoo
			if buhin.group == `Yaguramon{mon.id}` and honoo then
				-- 出撃地点の側の面（壁の中心から軒の先まで）
				expect(buhin.z > mon.z and buhin.z - mon.z <= 12).toBe(true)
				-- 扉の高さより上で、出撃地点から写る高さ（前は屋根の端の高さ 47 で、画面の上へ切れていた）
				expect(shita(buhin) >= Iga2ShinShiro.KABE_TAKASA).toBe(true)
				expect(buhin.y <= utsuruUe(saisho.z - buhin.z)).toBe(true)
				expect(utsuruUe(saisho.z - mon.z) < 47).toBe(true)
				expect(honoo.okisa >= 6).toBe(true)
				local x0, x1 = Iga2ShinShiro.hakoOf(buhin)
				if honoo.kemuri then
					-- 東の袖: 口（幅 haba）の外
					sode += 1
					expect(x0 >= mon.x + mon.haba / 2 and x1 <= mon.x + mon.haba / 2 + 15).toBe(true)
				else
					-- 表の端から端まで（口の上も含む）。炎の粒（直径 2.2 × 大きさ）の下の端も扉の高さより上
					zenbu += 1
					expect(buhin.x).toBe(mon.x)
					expect(buhin.sx >= mon.haba + 20).toBe(true)
					expect(buhin.y - 1.1 * honoo.okisa >= Iga2ShinShiro.KABE_TAKASA).toBe(true)
				end
			end
		end
		expect({ zenbu, sode }).toEqual({ 1, 1 })
	end
)

test(
	"北へ進む間の正面に、大きな火が 2 か所以上ある（六の門の櫓の表と、煙も上がる脱出地点の先）。三の門は、五の砦の中心から写る屋根の棟が燃えている",
	function()
		local moto = kosei.moto :: Iga2ShinShiro.Kosei
		local kita = -moto.kukakuSizeZ / 2
		local ookii: { [string]: Iga2ShinShiro.Buhin } = {}
		local kazu = 0
		for _, buhin in list do
			local honoo = buhin.honoo
			if honoo and honoo.okisa >= 4 and math.max(buhin.sx, buhin.sz) >= 10 and buhin.z < kita then
				ookii[buhin.group] = buhin
				kazu += 1
			end
		end
		expect(kazu).toBe(2)
		-- 六の門: 十一の砦の側の面の端から端まで。口の上にかかるので、炎の粒の下の端も扉の高さより上で、煙は付けない
		local mon6 = ookii.YaguramonMon6
		local mon, toride11, dasshutsu = kosei.mon[6], kosei.kyoten.Toride11, kosei.kyoten.DasshutsuChi
		expect(mon.id).toBe("Mon6")
		expect(mon6.x).toBe(mon.x)
		expect(mon6.z > mon.z and mon6.z - mon.z <= 12).toBe(true)
		expect(mon6.sx >= mon.haba + 20).toBe(true)
		local mon6Honoo = mon6.honoo :: Iga2ShinShiro.Honoo
		expect(mon6.y - 1.1 * mon6Honoo.okisa >= Iga2ShinShiro.KABE_TAKASA).toBe(true)
		expect(mon6Honoo.kemuri).toBe(false)
		-- 十一の砦の中心から、仰角 19 度（画面の上端の近く）より下
		expect(math.deg(math.atan2(mon6.y - 8, toride11.z - mon6.z)) <= 19).toBe(true)
		-- 脱出地点の先: 道の向き（北）の柵のすぐ外。柵（高さ 19）より低い所から燃え上がり、脱出地点の南の縁から写る
		local saki = ookii.TaikaDasshutsuChi
		expect(saki.x).toBe(dasshutsu.x)
		expect(saki.z < dasshutsu.z - dasshutsu.sizeZ / 2).toBe(true)
		expect(dasshutsu.z - dasshutsu.sizeZ / 2 - saki.z <= 20).toBe(true)
		expect(saki.sx >= 20 and (saki.honoo :: Iga2ShinShiro.Honoo).okisa >= 6).toBe(true)
		expect((saki.honoo :: Iga2ShinShiro.Honoo).kemuri).toBe(true)
		expect(saki.y < 19 and saki.y <= utsuruUe(dasshutsu.z + dasshutsu.sizeZ / 2 - saki.z)).toBe(true)
		-- 脱出地点の中心から北を向くと、柵が画面の上端まで届いて外の物は写らない。写るのは範囲の中の篝火の炎だけ
		expect(utsuruUe(dasshutsu.sizeZ / 2 + Config.MichiShoheki.KyotenYoyu) < 19).toBe(true)
		local kagaribi = 0
		for _, buhin in list do
			if buhin.group == "TorideDasshutsuChi" and buhin.honoo then
				kagaribi += 1
				expect(buhin.z < dasshutsu.z and buhin.y < 10).toBe(true)
			end
		end
		expect(kagaribi).toBe(1)
		-- 三の門: 屋根の棟の端から端まで（煙なし）。五の砦の中心から約 164 離れ、砦の柵と手前の塀の上（仰角 14 度より上。
		-- Studio の実測 2026-12-03）に炎が出る高さ。炎の中心は画面の上端（仰角 19 度）より下
		local mon3, toride5 = kosei.mon[3], kosei.kyoten.Toride5
		expect(mon3.id).toBe("Mon3")
		local omote = 0
		for _, buhin in list do
			local honoo = buhin.honoo
			if buhin.group == "YaguramonMon3" and honoo then
				omote += 1
				expect(buhin.x).toBe(mon3.x)
				expect(buhin.sx >= mon3.haba + 20 and honoo.kemuri == false).toBe(true)
				expect(buhin.y >= 40).toBe(true)
				local kyori = math.sqrt((toride5.x - buhin.x) ^ 2 + (toride5.z - buhin.z) ^ 2)
				-- 炎の上の端（中心 + 4.5 × 大きさ）は高さ 55 より上で、画面の上端（仰角 19 度）まで届く
				expect(buhin.y + 4.5 * honoo.okisa >= 55).toBe(true)
				expect(math.deg(math.atan2(buhin.y + 4.5 * honoo.okisa - 8, kyori)) >= 19).toBe(true)
				expect(math.deg(math.atan2(buhin.y - 8, kyori)) <= 19).toBe(true)
			end
		end
		expect(omote).toBe(1)
	end
)

test(
	"煙の根元は、道と拠点の範囲の上に無い（煙で敵・味方・予兆・道を隠さない）。通れる範囲の上の炎は、篝火と味方拠点の物見櫓の上と、扉の高さより上の門の櫓の表だけ",
	function()
		local kemuri, monOmote = 0, 0
		for _, buhin in list do
			local honoo = buhin.honoo
			if not honoo then
				continue
			end
			local x0, x1, z0, z1 = Iga2ShinShiro.hakoOf(buhin)
			local naka = false
			for _, ten in { { x0, z0 }, { x1, z0 }, { x1, z1 }, { x0, z1 }, { buhin.x, buhin.z } } do
				naka = naka or MichiShoheki.contains(hani, ten[1], ten[2], 0)
			end
			if honoo.kemuri then
				kemuri += 1
			end
			if naka and honoo.kemuri then
				error(`{buhin.group}/{buhin.name} の煙の根元が、通れる範囲の上にある`)
			elseif naka and shuruiOf(buhin) == "Yaguramon" then
				-- 門の櫓の表の端から端までの火。炎の粒の下の端も扉の高さより上
				monOmote += 1
				expect(buhin.y - 1.1 * honoo.okisa >= Iga2ShinShiro.KABE_TAKASA).toBe(true)
			elseif naka then
				-- 通れる範囲の中の炎は、拠点と門と道の脇の篝火（大きさ 1）と、城の中の味方拠点の物見櫓の上
				local shurui = shuruiOf(buhin)
				expect(shurui == "Komono" or shurui == "Toride").toBe(true)
				expect(honoo.okisa <= 2.6).toBe(true)
			end
		end
		expect(kemuri).toBe(12)
		expect(monOmote).toBe(3)
	end
)

test(
	"屋根のくさびは立てたまま使い、切妻の 2 枚は高い端が棟で合う。裳階の 4 枚は高い端を体へ向ける",
	function()
		-- くさびはローカルの +Z の側が高い端。高い端の真ん中と、高い端の向く向き
		local function takaiHashi(buhin: Iga2ShinShiro.Buhin): (number, number, number, number)
			local rad = math.rad(buhin.yaw)
			local sx, sz = math.sin(rad), math.cos(rad)
			return buhin.x + sx * buhin.sz / 2, buhin.z + sz * buhin.sz / 2, sx, sz
		end
		local byName: { [string]: Iga2ShinShiro.Buhin } = {}
		local kusabi = 0
		for _, buhin in list do
			if buhin.shape == "Wedge" then
				kusabi += 1
				expect(buhin.pitch).toBe(nil)
				expect(buhin.roll).toBe(nil)
				byName[`{buhin.group}/{buhin.name}`] = buhin
			end
		end
		expect(kusabi > 300).toBe(true)
		local tsui, mokoshi = 0, 0
		for key, a in byName do
			-- 切妻の組（…A と …B）
			local base = string.match(key, "^(.*)A$")
			local b = if base then byName[`{base}B`] else nil
			if b then
				tsui += 1
				local ax, az, adx, adz = takaiHashi(a)
				local bx, bz, bdx, bdz = takaiHashi(b)
				if math.abs(ax - bx) > 0.01 or math.abs(az - bz) > 0.01 then
					error(`{key} と B の高い端が棟で合わない`)
				end
				-- 向きは逆で、下の端と高さと幅が同じ
				expect(math.abs(adx + bdx) < 1e-6 and math.abs(adz + bdz) < 1e-6).toBe(true)
				expect({ a.y, a.sx, a.sy, a.sz }).toEqual({ b.y, b.sx, b.sy, b.sz })
				-- 2 枚の中心は棟を挟んで反対側にある
				expect((a.x - ax) * adx + (a.z - az) * adz < 0).toBe(true)
				expect((b.x - bx) * bdx + (b.z - bz) * bdz < 0).toBe(true)
			end
			-- 裳階の組（…Mae・…Ushiro・…Migi・…Hidari）
			local moto = string.match(key, "^(.*)Mae$")
			if moto then
				local kumi = { a, byName[`{moto}Ushiro`], byName[`{moto}Migi`], byName[`{moto}Hidari`] }
				expect(#kumi).toBe(4)
				mokoshi += 1
				local cx, cz = 0, 0
				for _, item in kumi do
					cx += item.x / 4
					cz += item.z / 4
				end
				for _, item in kumi do
					local _, _, dx, dz = takaiHashi(item)
					-- 高い端は、4 枚の真ん中（体）の側を向く
					expect((cx - item.x) * dx + (cz - item.z) * dz > 0).toBe(true)
					expect(item.y).toBe(a.y)
				end
			end
		end
		expect(tsui > 60).toBe(true)
		expect(mokoshi > 20).toBe(true)
	end
)

-- 部品の並びの印（部品の数だけでは気づけない、位置・寸法・名前・順のずれを見つける）。全部の欄を順に文字へ直して畳む
local SHIRUSHI_RAN = {
	"group",
	"name",
	"x",
	"y",
	"z",
	"sx",
	"sy",
	"sz",
	"yaw",
	"material",
	"shape",
	"pitch",
	"roll",
	"transparency",
	"tooku",
}
local function shirushiOf(narabi: { Iga2ShinShiro.Buhin }): number
	local h = 7
	for _, buhin in narabi do
		local parts = {}
		for _, ran in SHIRUSHI_RAN do
			table.insert(parts, tostring((buhin :: any)[ran]))
		end
		table.insert(parts, table.concat(buhin.color, ","))
		local a, f = buhin.akari, buhin.honoo
		table.insert(parts, if a then `{a.range},{a.brightness},{table.concat(a.color, ",")}` else "-")
		table.insert(parts, if f then `{f.okisa},{f.kemuri}` else "-")
		local s = table.concat(parts, "|")
		for index = 1, #s do
			h = (h * 131 + string.byte(s, index)) % 4294967291
		end
	end
	return h
end

test(
	"門の線の決まりを共通にしても（#240。同じ線に並ぶ門は 1 枚の壁に口が並ぶ）、伊賀2 の並びは 1 部品も変わらない（008af67d の並びの印）",
	function()
		-- 印は、決まりを入れる前の main（008af67d。版 2026-12-04.2）で取った値。部品の並びをわざと変えたら、版と一緒に取り直す。
		-- 抜け道（#334。版 2026-12-05.1）を足す前の構成で組んだ並びは、この印のまま
		expect(#maeList).toBe(2948)
		expect(shirushiOf(maeList)).toBe(4145631365)
		expect(#enchoMade).toBe(2918)
		expect(shirushiOf(enchoMade)).toBe(1666548355)
		-- 抜け道を足す前は、線 1 本に門 1 つ。隅櫓は門ごとに東西の 2 つ。抜け道の門は三の門と同じ線なので、隅櫓は増えない
		expect(groupKazu("Sumiyagura")).toBe(#maeKosei.mon * 2)
	end
)

test(
	"同じ線に並ぶ門のある配置（伊賀3）をこの表で組んでも、隣の門の壁が口を横切らず、隅櫓は線の両端に 1 つずつ（#243 の done 4）",
	function()
		local iga3 = Iga2ShinShiro.koseiOf(Haichi.get("Iga3")) :: Iga2ShinShiro.Kosei
		local narabi = Iga2ShinShiro.buhinOf(iga3)
		expect(#narabi > 0 and #narabi <= Iga2ShinShiro.BUHIN_MAX).toBe(true)
		-- 口（幅 haba、壁の線の前後 12）には、扉の高さより下に物を置かない（前は、隣の門の壁の化粧 6 部品が横切った）
		local yokogiru = 0
		for _, mon in iga3.mon do
			local han = mon.haba / 2
			for _, buhin in narabi do
				local _, top = Iga2ShinShiro.takasaOf(buhin)
				local bottom = Iga2ShinShiro.takasaOf(buhin)
				local x0, x1, z0, z1 = Iga2ShinShiro.hakoOf(buhin)
				if
					top > Iga2ShinShiro.HIRATAI
					and bottom < Iga2ShinShiro.KABE_TAKASA
					and x0 < mon.x + han
					and x1 > mon.x - han
					and z0 < mon.z + 12
					and z1 > mon.z - 12
				then
					yokogiru += 1
				end
			end
		end
		expect(yokogiru).toBe(0)
		-- 隅櫓は、線 3 本の両端に 1 つずつ（門 5 つ × 2 ではない）。同じ場所に重ねない
		local sumi: { [string]: string } = {}
		local kazu = 0
		for _, buhin in narabi do
			if Iga2ShinShiro.shuruiOf(buhin.group) == "Sumiyagura" and buhin.name == "Ishigaki" then
				local key = `{buhin.x},{buhin.z}`
				expect(sumi[key]).toBe(nil)
				sumi[key] = buhin.group
				kazu += 1
			end
		end
		expect(kazu).toBe(6)
		-- 門ごとの壁の化粧は、その門の受け持ち（隣の口との真ん中まで）の中。屋根の棟だけ、端から 0.4 出る（同じ色・同じ
		-- 高さの棟どうしが分け目で 0.8 重なる）
		local Mon = require("./Mon")
		for _, mon in iga3.mon do
			local nishi, higashi = Mon.hashiOf(mon :: any, iga3.kukakuSizeX, iga3.mon :: any)
			for _, buhin in narabi do
				if buhin.group == `Kabe{mon.id}` then
					local x0, x1 = Iga2ShinShiro.hakoOf(buhin)
					if x0 < nishi - 0.41 or x1 > higashi + 0.41 then
						error(
							`{buhin.group}/{buhin.name} が受け持ち（{nishi}〜{higashi}）の外（{x0}〜{x1}）`
						)
					end
				end
			end
		end
	end
)

test(
	"抜け道（#334。版 2026-12-05.1）は、版 2026-12-04.2 の並びから、抜け道にかかる蔵 1・松 2 と三の門の西の壁だけを外し、ほかの 2923 部品は動かさない。足すのは抜け道の門の壁・櫓門・両脇の篝火と石灯籠・木戸・道の帯と、分け直した三の門の壁",
	function()
		local ima: { [string]: Iga2ShinShiro.Buhin } = {}
		for _, buhin in list do
			ima[`{buhin.group}/{buhin.name}`] = buhin
		end
		local mae: { [string]: Iga2ShinShiro.Buhin } = {}
		local nokotta = 0
		local hazureta: { [string]: number } = {}
		for _, buhin in maeList do
			local key = `{buhin.group}/{buhin.name}`
			mae[key] = buhin
			local now = ima[key]
			local onaji = now ~= nil and pcall(function()
				expect(now).toEqual(buhin)
			end)
			if onaji then
				nokotta += 1
			else
				hazureta[buhin.group] = (hazureta[buhin.group] or 0) + 1
			end
		end
		expect(nokotta).toBe(2923)
		-- 蔵と松は抜け道の上にあった。三の門の壁は、西の端から口までの 1 区間（6 部品）を、抜け道の門の口との真ん中で分け直した
		expect(hazureta).toEqual({ Kura5 = 11, Matsu17 = 4, Matsu23 = 4, KabeMon3 = 6 })
		for _, group in { "Kura5", "Matsu17", "Matsu23" } do
			expect(groupKazu(group)).toBe(0)
		end
		local tashita: { [string]: number } = {}
		for _, buhin in list do
			local old = mae[`{buhin.group}/{buhin.name}`]
			local kawatta = old == nil or not pcall(function()
				expect(buhin).toEqual(old)
			end)
			if kawatta then
				tashita[buhin.group] = (tashita[buhin.group] or 0) + 1
			end
		end
		expect(tashita).toEqual({
			KabeMon3 = 6,
			KabeNukeMon = 36,
			YaguramonNukeMon = 52,
			MonAkariNukeMon = 26,
			Kido29 = 6,
			Kido30 = 6,
			Michi = 3,
		})
		expect(#list).toBe(3058)
		-- 三の門の壁は、三の門の口の周り（東の端まで）を動かさない。西は、抜け道の門の口との真ん中（x -5）まで
		local nuke: Iga2ShinShiro.Mon? = nil
		local mon3: Iga2ShinShiro.Mon? = nil
		for _, mon in kosei.mon do
			if mon.id == "NukeMon" then
				nuke = mon
			elseif mon.id == "Mon3" then
				mon3 = mon
			end
		end
		local nk, m3 = nuke :: Iga2ShinShiro.Mon, mon3 :: Iga2ShinShiro.Mon
		local sakai = (nk.x + m3.x) / 2
		for _, buhin in list do
			local x0, x1 = Iga2ShinShiro.hakoOf(buhin)
			if buhin.group == "KabeMon3" then
				expect(x0 >= sakai - 0.5).toBe(true)
			elseif buhin.group == "KabeNukeMon" then
				expect(x1 <= sakai + 0.5).toBe(true)
				expect(math.abs(buhin.z - nk.z) < 12).toBe(true)
			end
		end
		-- 隅櫓は、三の門の線の両端に前からある 2 つのまま（抜け道の門の名前の隅櫓は無い）
		expect(groupKazu("SumiyaguraNukeMon")).toBe(0)
		expect(groupKazu("SumiyaguraMon3")).toBe(2)
	end
)

test(
	"抜け道の門の口・抜け道の上・落石地点の岩の並びに、扉の高さより下の物が無い。天守は抜け道から離れている",
	function()
		local nuke: Iga2ShinShiro.Mon? = nil
		for _, mon in kosei.mon do
			if mon.id == "NukeMon" then
				nuke = mon
			end
		end
		local nk = nuke :: Iga2ShinShiro.Mon
		local r1 = mejirushi.rakusekiChiten[1]
		-- 抜け道の道筋（八の砦の北の縁 → 経由点 → 七の砦の南の縁）と、落石の岩の並び（幅 32・奥行き 14 を囲む円）
		local toride8, toride7 = mejirushi.kyoten.Toride8, mejirushi.kyoten.Toride7
		local michi = {
			{ toride8.x, toride8.z - toride8.sizeZ / 2 },
			{ nk.x, nk.z + 28 },
			{ nk.x, nk.z - 28 },
			{ toride7.x, toride7.z + toride7.sizeZ / 2 },
		}
		local function michiKara(x: number, z: number): number
			local best = math.huge
			for index = 1, #michi - 1 do
				local a, b = michi[index], michi[index + 1]
				local dx, dz = b[1] - a[1], b[2] - a[2]
				local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz), 0, 1)
				best = math.min(best, math.sqrt((x - a[1] - dx * t) ^ 2 + (z - a[2] - dz * t) ^ 2))
			end
			return best
		end
		local tenshuHigashi = -math.huge
		for _, buhin in list do
			local x0, x1, z0, z1 = Iga2ShinShiro.hakoOf(buhin)
			if shuruiOf(buhin) == "Tenshu" then
				tenshuHigashi = math.max(tenshuHigashi, x1)
			end
			if hiratai(buhin) or shita(buhin) >= Iga2ShinShiro.KABE_TAKASA then
				continue
			end
			-- 岩の並び（中心から 18 の円）にかかる物は無い
			local cx, cz = math.clamp(r1.x, x0, x1), math.clamp(r1.z, z0, z1)
			if math.sqrt((cx - r1.x) ^ 2 + (cz - r1.z) ^ 2) < 18 then
				error(`{buhin.group}/{buhin.name} が落石地点 {r1.id} の岩の並びにかかる`)
			end
			-- 道の中心線の上（小物の決まりより内）に物は無い
			for _, ten in { { x0, z0 }, { x1, z0 }, { x0, z1 }, { x1, z1 }, { (x0 + x1) / 2, (z0 + z1) / 2 } } do
				if michiKara(ten[1], ten[2]) < Iga2ShinShiro.MICHI_AKI - 0.01 and shuruiOf(buhin) ~= "Komono" then
					error(`{buhin.group}/{buhin.name} が抜け道の上にある`)
				end
			end
		end
		-- 天守（七の砦の西）のいちばん東の端は、抜け道の西の縁（道の中心から 20）より 30 以上西
		expect(tenshuHigashi < nk.x - 20 - 30).toBe(true)
	end
)
