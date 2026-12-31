--!strict
-- 甲賀3「望まぬ進軍」（Koga3）の城の部品の並び（#695）。伊賀2「燃える城」（Iga2ShinShiro.luau）と同じ城の、燃える前の姿。作り方は
-- 伊賀2 の表が貸す部品の作り手（Iga2ShinShiro.dogu）をそのまま使い、ここは置く場所の表と、甲賀3 だけの物（水路・北の塀）を持つ。
-- Roblox に依存しない。陣と合わせて 1 つのフォルダに組むのは Koga3Jin.luau。
--
-- - 建物・隅櫓・天守の場所と向きは、伊賀2 の城と同じ。伊賀2 で燃えている建物も、ここでは焼けていない。火が回るのは
--   ShiroEnjo.luau の Koga3 の行（火をつけた所と、段の番）
-- - 門の線は、z 440・0・-200 の 3 本。伊賀2 では開かない門だった z 0 の西（x -120）も、ここでは開く門（八の砦へ）
-- - 水路（SUIRO）: z 440 の線の x -115 に、石の水門がある。中から浅い水が流れ出て、外の小川（Koga3Chikei の SAWA）へ続く。両脇の
--   篝火と葦で、外から口と分かる。まぐさの下は 16.5 で、目の高さ（10 前後）の普段のカメラが入る
-- - 北の塀（KITA_HEI）: 伊賀2 では延長の野へ出る門の線。ここでは塀だけで、門は無い
-- - 高さはどれも地面から。Koga3Jin が、地形の高さ（Koga3Chikei の HEIYA）を足す

local Iga2ShinShiro = require("./Iga2ShinShiro")
local Koga3Chikei = require("./Koga3Chikei")
local Mon = require("./Mon")
local D = Iga2ShinShiro.dogu

local Koga3Shiro = {}

export type Buhin = Iga2ShinShiro.Buhin
type Kosei = Iga2ShinShiro.Kosei
type Kumi = Iga2ShinShiro.Kumi

-- 炎（門の両脇の篝火と、水路の口の篝火 2 つ）と、灯る石灯籠の数の上限
Koga3Shiro.HONOO = { Mon = 14, Suiro = 2 }
Koga3Shiro.TORO = 10

-- 建物。mono は作り手の名前、x・z・yaw は枠の真ん中と向き（伊賀2 の城と同じ）
export type Tatemono = { group: string, mono: string, x: number, z: number, yaw: number }
Koga3Shiro.TATEMONO = {
	{ group = "Tenshu", mono = "Tenshu", x = -220, z = -370, yaw = 0 },
	{ group = "Monomi1", mono = "Monomi", x = 36, z = 412.167, yaw = -90 },
	{ group = "Monomi2", mono = "Monomi", x = -169.9, z = 64, yaw = 0 },
	{ group = "Monomi3", mono = "Monomi", x = 266, z = -39.75, yaw = -90 },
	{ group = "Monomi4", mono = "Monomi", x = 266, z = -169.5, yaw = -90 },
	{ group = "Monomi5", mono = "Monomi", x = -47.407, z = -381.909, yaw = -19.983 },
	{ group = "Nijuyagura1", mono = "Nijuyagura", x = 36, z = 167.5, yaw = -90 },
	{ group = "Nijuyagura2", mono = "Nijuyagura", x = 143.7, z = 136, yaw = -180 },
	{ group = "Nijuyagura3", mono = "Nijuyagura", x = -13.667, z = -136, yaw = 0 },
	{ group = "Nijuyagura4", mono = "Nijuyagura", x = 145, z = -136, yaw = -180 },
	{ group = "Nagaya1", mono = "Nagaya", x = -34.667, z = 32.5, yaw = 0 },
	{ group = "Nagaya2", mono = "Nagaya", x = 292.5, z = 68.667, yaw = -90 },
	{ group = "Nagaya3", mono = "Nagaya", x = -68.667, z = -37.5, yaw = -180 },
	{ group = "Kura2", mono = "Kura", x = 63, z = 318.667, yaw = -90 },
	{ group = "Kura3", mono = "Kura", x = -198.667, z = 163, yaw = -180 },
	{ group = "Kura4", mono = "Kura", x = 293, z = -131.333, yaw = -90 },
	{ group = "Kura6", mono = "Kura", x = -133.875, z = 64, yaw = 0 },
	{ group = "Kura7", mono = "Kura", x = 194, z = 35.333, yaw = 90 },
	{ group = "Yashiki2", mono = "Yashiki", x = 69, z = 198.667, yaw = -90 },
	{ group = "Yashiki3", mono = "Yashiki", x = 169, z = -321.333, yaw = -90 },
	{ group = "Yashiki4", mono = "Yashiki", x = 101.125, z = 142, yaw = -180 },
} :: { Tatemono }

-- 松（x・z・高さ）。伊賀2 の城の松のうち、甲賀3 の道と拠点と火をつける所に掛からず、七の砦から南の山の灯を
-- 隠さない物
Koga3Shiro.MATSU = {
	{ 87.4, 29.0, 38.7 },
	{ -289.3, 197.5, 35.4 },
	{ 52.1, -396.8, 40.9 },
	{ 191.0, 181.0, 43.8 },
	{ 93.8, 239.1, 33.4 },
	{ -102.9, 310.8, 36.1 },
	{ -204.2, 27.5, 39.5 },
	{ 24.2, -260.7, 39.5 },
	{ 329.0, 115.6, 35.4 },
	{ -225.7, -434.6, 36.5 },
	{ 312.3, 66.6, 32.5 },
	{ 99.3, 289.3, 43.7 },
	{ -300.5, 58.4, 37.5 },
	{ 172.5, -32.2, 33.8 },
	{ 186.6, -231.3, 38.4 },
	{ -107.6, 277.6, 40.9 },
	{ 292.1, 186.7, 38.0 },
	{ 136.1, -358.0, 32.9 },
	{ 167.4, 32.0, 40.4 },
	{ -19.8, -30.1, 35.8 },
	{ -148.9, 193.6, 36.9 },
	{ 158.4, 62.0, 37.8 },
	{ 47.6, -143.3, 35.6 },
	{ -168.3, -101.0, 37.1 },
	{ 316.7, -95.3, 33.1 },
	{ -30.6, -61.7, 41.3 },
	{ -312.7, 112.2, 34.0 },
	{ -135.7, 155.3, 33.4 },
	{ 115.5, -390.7, 32.5 },
	{ -184.3, 203.3, 40.0 },
	{ -109.3, 247.8, 34.9 },
	{ -204.2, -46.6, 32.3 },
} :: { { number } }

-- 水路。moku は奥の水の湧く所の z、soto は外の小川へ落ちる所の z、haba は水の幅、ue は水の面の高さ、magusa はまぐさの下の端
Koga3Shiro.SUIRO = { mon = "SuiroMon", oku = 398, soto = 492, haba = 10, ue = 0.3, magusa = 16.5 }

-- 城の旗の色（伊賀の紺。陣の布 Iga4Jin の Iga と同じ）
local HATA_IGA = { 36, 40, 60 }
local MIZU = { 52, 88, 96 }
local AWA = { 176, 196, 198 }
local KOKE = { 66, 82, 52 }
local ASHI = { { 118, 112, 62 }, { 96, 104, 54 }, { 134, 118, 70 } }

-- 建物の、地面に立つ部品の名前の付け替え（Config の Shogai の Tatemono の城の行。当たりを置く部品だけが、この名前になる）
Koga3Shiro.DAI = "ShiroDai"
Koga3Shiro.ASHI = "ShiroAshi"
Koga3Shiro.MIKI = "ShiroMiki"
local TSUKEKAE: { [string]: { [string]: string } } = {
	Monomi = { Ashi = "ShiroAshi", Nuki = "ShiroAshi" },
	Nijuyagura = { Ishigaki = "ShiroDai" },
	Sumiyagura = { Ishigaki = "ShiroDai" },
	Kura = { Ishizue = "ShiroDai" },
	Yashiki = { Ishizue = "ShiroDai" },
	Nagaya = { Ishizue = "ShiroDai" },
	Tenshu = { Ishigaki = "ShiroDai" },
	Matsu = { Miki = "ShiroMiki" },
}
-- まとまりの名前から、末尾の番号や門の名前を除いた種類
local function shuruiOf(group: string): string?
	for shurui in TSUKEKAE do
		if string.sub(group, 1, #shurui) == shurui then
			return shurui
		end
	end
	return nil
end

-- 水路の口（石の水門）と、浅い水
local function suiro(k: Kumi, mon: any)
	local s = Koga3Shiro.SUIRO
	local ishi, ishiKoi = D.IRO.ISHI, D.IRO.ISHI_KOI
	local w = D.wakuOf(k, `Suiro{mon.id}`, mon.x, mon.z, 0)
	D.monSode(w, mon.haba / 2)
	-- まぐさの石と、その上の壁。壁の屋根は、両脇の塀の屋根とつながる高さ
	local haba = mon.haba + 15.5
	D.hako(w, "Magusa", 0, s.magusa, 0, haba, 3, 12, ishiKoi, "Cobblestone")
	D.hako(w, "MagusaUe", 0, s.magusa + 3, 0, haba, 3.1, 7.6, ishi, "Slate")
	D.yane(w, "Yane", 0, 22.6, 0, mon.haba + 29, 10.4, 4, 0, D.IRO.KAWARA, "Slate")
	-- 引き上げた格子の先（まぐさの下に覗く）
	for index = 0, 4 do
		D.hako(w, "Koushi", -5.6 + 2.8 * index, s.magusa - 1.5, 0, 0.5, 1.6, 0.5, D.IRO.TETSU, "Metal")
	end
	-- 石の脇の、水の跡の苔
	for _, muki in { -1, 1 } do
		D.hako(w, "Koke", muki * (mon.haba / 2 + 0.95), 0, 0, 0.3, 2.2, 13.2, KOKE, "Slate")
	end
	-- 水。奥の湧く所から外の小川まで、口をまたぐ 1 枚の板
	local nagasa = s.soto - s.oku
	local naka = (s.oku + s.soto) / 2 - mon.z
	D.hako(w, "Mizu", 0, s.ue - 0.2, naka, s.haba, 0.2, nagasa, MIZU, "SmoothPlastic", {
		transparency = 0.35,
		reflectance = 0.18,
	})
	-- 流れの筋（白い泡の細い板。流れの向きにそろえ、小川へ落ちる所で横に渡す）
	for index, ten in
		{ { -2.6, -26, 9 }, { 1.8, -12, 7 }, { -1.2, 6, 10 }, { 3, 20, 8 }, { -3, 32, 9 }, { 0.8, 42, 7 } }
	do
		D.hako(w, "Awa", ten[1], s.ue, ten[2], 0.35 + 0.1 * (index % 2), 0.05, ten[3], AWA, "SmoothPlastic", {
			transparency = 0.45,
		})
	end
	D.hako(
		w,
		"AwaOchi",
		0,
		s.ue,
		s.soto - mon.z - 0.6,
		s.haba - 1,
		0.06,
		0.8,
		AWA,
		"SmoothPlastic",
		{ transparency = 0.3 }
	)
	-- 岸の石。口の中（壁の厚みの前後 8）は、石の台が岸になるので置かない
	for _, muki in { -1, 1 } do
		for _, kukan in { { s.oku - mon.z, -8 }, { 8, s.soto - mon.z - 3 } } do
			local kazu = math.floor((kukan[2] - kukan[1]) / 6 + 0.5)
			local aida = (kukan[2] - kukan[1]) / kazu
			for index = 1, kazu do
				local okisa = 1 + 0.35 * ((index * 5 + muki) % 3)
				D.hako(
					w,
					"KishiIshi",
					muki * (s.haba / 2 + 0.4 + 0.25 * (index % 2)),
					-0.3,
					kukan[1] + aida * (index - 0.5),
					1.5 + 0.2 * (index % 3),
					okisa,
					aida * 0.92,
					if index % 3 == 0 then ishi else ishiKoi,
					"Slate",
					{ yaw = muki * (index % 4 - 1.5) * 5 }
				)
			end
		end
	end
	-- 奥の石組みの升（水が湧く所）
	D.hako(w, "Masu", 0, -0.3, s.oku - mon.z - 1, s.haba + 3.4, 1.9, 2, ishiKoi, "Cobblestone")
	-- 口の両脇の篝火と、外の葦
	for _, muki in { -1, 1 } do
		D.kagaribi(
			D.wakuOf(k, `SuiroAkari{if muki < 0 then "Nishi" else "Higashi"}`, mon.x + muki * 14, mon.z + 15, 0),
			"Suiro"
		)
	end
	for _, kabu in { { -9.4, 40 }, { 9.2, 37 }, { -8.8, 27 }, { 9.6, 47 } } do
		for index = 1, 5 do
			local kaku = index * 2.4 + kabu[2]
			local u, v = kabu[1] + 1.1 * math.cos(kaku), kabu[2] + 1.4 * math.sin(kaku)
			local takasa = 3.6 + 0.6 * ((index * 7 + kabu[2]) % 4)
			D.bo(
				w,
				"Yoshi",
				u,
				-0.2,
				v,
				u + 0.7 * math.cos(kaku),
				takasa,
				v + 0.7 * math.sin(kaku),
				0.22,
				ASHI[1 + (index + kabu[2]) % #ASHI],
				"Grass"
			)
		end
	end
end

-- 門の線ごとの壁・櫓門・篝火・隅櫓と、北の塀・東西の外周の塀
local function jouheki(k: Kumi)
	local hanX = k.kosei.kukakuSizeX / 2
	local sumiBango = 0
	local function sumi(id: string, muki: number, z: number)
		sumiBango += 1
		local group = `Sumiyagura{id}{if muki < 0 then "Nishi" else "Higashi"}`
		D.sumiyagura(
			D.wakuOf(k, group, muki * (hanX - D.SUMI_OKU), z, 0),
			false,
			false,
			if sumiBango % 2 == 0 then 0 else 90
		)
	end
	local kita = Koga3Chikei.KITA_HEI
	local zList = { kita }
	for _, sen in Mon.senOf(k.monList :: any) do
		table.insert(zList, sen.z)
		for _, mon in sen.mon :: { any } do
			D.monKabe(k, mon, {})
			if mon.id == Koga3Shiro.SUIRO.mon then
				suiro(k, mon)
			else
				local w = D.wakuOf(k, `Yaguramon{mon.id}`, mon.x, mon.z, 0)
				D.monSode(w, mon.haba / 2)
				D.monYagura(w, mon.haba, Iga2ShinShiro.KABE_TAKASA, false)
				D.monAkari(k, mon)
			end
		end
		sumi(tostring(#zList - 1), -1, sen.z)
		sumi(tostring(#zList - 1), 1, sen.z)
	end
	-- 北の塀
	sumi("Kita", -1, kita)
	sumi("Kita", 1, kita)
	local hashi = hanX - D.SUMI_OKU - 11.5
	for index = 1, 4 do
		local nagasa = hashi * 2 / 4
		D.kabeKesho(D.wakuOf(k, "KabeKitaHei", -hashi + nagasa * (index - 0.5), kita, 0), nagasa)
	end
	-- 東西の外周の塀（隅櫓の間）。野の側には置かない
	table.sort(zList)
	for index = 1, #zList - 1 do
		local z0, z1 = zList[index] + 11.5, zList[index + 1] - 11.5
		local chushin, nagasa = (z0 + z1) / 2, z1 - z0
		D.sotoKabe(k, "SotoKabeHigashi", hanX - 2, chushin, -90, nagasa)
		D.sotoKabe(k, "SotoKabeNishi", -hanX + 2, chushin, 90, nagasa)
	end
end

local function tatemono(k: Kumi)
	for _, t in Koga3Shiro.TATEMONO do
		if t.mono == "Tenshu" then
			D.tenshu(k, t.x, t.z, true)
			continue
		end
		local w = D.wakuOf(k, t.group, t.x, t.z, t.yaw)
		if t.mono == "Monomi" then
			D.monomi(w, 27, false, "Yagura", false)
		elseif t.mono == "Nijuyagura" then
			D.nijuyagura(w, false, false, 0)
		elseif t.mono == "Kura" then
			D.kura(w, false, false, false)
		elseif t.mono == "Yashiki" then
			D.yashiki(w, false, false, false)
		else
			D.nagaya(w, false, false, false)
		end
	end
	for index, m in Koga3Shiro.MATSU do
		D.matsu(D.wakuOf(k, `Matsu{index}`, m[1], m[2], 0), m[3], k.rand)
	end
end

-- 城の中の道の石灯籠と幟（野の道には置かない）
local function michi(k: Kumi)
	local moto = k.suji
	local naka: { any } = {}
	for _, suji in moto do
		local soto = false
		for _, ten in suji.ten do
			soto = soto or ten.z > 440
		end
		if not soto then
			table.insert(naka, suji)
		end
	end
	k.suji = naka
	D.michiAkari(k)
	k.suji = moto
	-- 灯らない石灯籠は外す（部品の数を減らす）
	local tomoru: { [string]: boolean } = {}
	for _, buhin in k.list do
		if buhin.akari then
			tomoru[buhin.group] = true
		end
	end
	local nokori: { Buhin } = {}
	for _, buhin in k.list do
		if string.sub(buhin.group, 1, 4) ~= "Toro" or tomoru[buhin.group] then
			table.insert(nokori, buhin)
		end
	end
	k.list = nokori
end

-- 城の部品の並び（高さは地面から）
function Koga3Shiro.buhinOf(kosei: Kosei): { Buhin }
	local k = D.kumiOf(kosei, 695)
	k.honoo = table.clone(Koga3Shiro.HONOO) :: any
	k.akari = { Toro = Koga3Shiro.TORO }
	jouheki(k)
	tatemono(k)
	michi(k)
	for _, buhin in k.list do
		local shurui = shuruiOf(buhin.group)
		local tsukekae = if shurui then TSUKEKAE[shurui] else nil
		if tsukekae then
			-- 同じ名前の 2 つ目からは、末尾に番号が付いている
			local moto, bango = string.match(buhin.name, "^(%a+)(%d*)$")
			local atarashii = if moto then tsukekae[moto] else nil
			if atarashii then
				buhin.name = atarashii .. (bango or "")
			end
		elseif buhin.name == "Nuno" then
			buhin.color = HATA_IGA
		end
	end
	return k.list
end

return Koga3Shiro
