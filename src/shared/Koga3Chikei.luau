--!strict
-- 甲賀3「望まぬ進軍」（Koga3）の地形と林の形（#695）。Roblox に依存しない。高さの図の計算は共通の器 YamaChikei.luau で、ここは
-- ステージの違い（範囲・拠点の台・道・小川・山の形・材質・木の種類）だけを持つ。プレースへ描くのは道具
-- tools/place/koga3_keshiki.luau。決まりは docs/map/koga-3.md の「区画」。
--
-- 伊賀2 と同じ城へ、南の野から攻め上がる。城の中と野は、全部同じ高さの平らな面
-- - 城の中（z -470〜440）: 山は無い。地面の色は、門の線の間ごと（三の丸は土と砂、二の丸は砂、本丸は石畳）
-- - 野（z 440 より南）: 東西の縁に低い山。拠点と道（外の陣どうしの横の道を含む）と、道の脇の平地のほかは、土手と林（#710）。道の障壁
--   （MichiShoheki）の見えない壁の外が、そのまま土手になる
-- - 小川は、地下道の口のあるくぼ地の脇から湧き、くぼ地へ入る細い道の東を下って、前の陣の西の脇で終わる（#710）。道を横切らせない。前の陣から
--   流れの脇をたどると、行き止まりに当たらずにくぼ地へ着く
-- - 地下道（#710）: 配置の欄 chika のとおりに、地面の下を掘る（Chika.luau）。高さの図には入らない
-- - 南の山: 甲賀の本陣のすぐ裏から立ち上がる尾根。段6a で松明の列が並ぶ所なので、七の砦から、城壁の上に見える高さがいる。
--   真ん中に、岩爺が歩いてくる切り通しが 1 本ある
-- - 北（z -480 より北）: 城の北の塀の裏からすぐ山。拠点も道も無い

local Haichi = require("./Haichi")
local Hayashi = require("./Hayashi")
local YamaChikei = require("./YamaChikei")

local Koga3Chikei = {}

Koga3Chikei.VERSION = "2027-01-02.1"
Koga3Chikei.STAGE = "Koga3"
-- Terrain の Attribute（塗った印。範囲は印 + Chikei.HANI）
Koga3Chikei.MARK = "Koga3KeshikiChikei"
-- 区画の中心（ワールド）と大きさ（配置の構成 Haichi.luau の Koga3 と同じ。道具の check が照らす）
Koga3Chikei.CENTER = { x = 0, z = -21800 }
Koga3Chikei.KUKAKU = { sizeX = 800, sizeZ = 2000 }
-- 描く範囲（ローカル。Chikei.CHUNK の倍数）。南の端（ワールド z -20264）は、甲賀2 の地形の北の端（z -18980）から 1284 離れる
-- （区画どうしの下限は 1024）
Koga3Chikei.HANI = { minX = -960, maxX = 960, minZ = -1088, maxZ = 1536, soko = -12 }
-- 歩く面の高さ（床の上の面から）。小川の底が床より上に残る高さ。城の建物（Koga3Shiro）と燃える場所の表も、この高さの上に立つ
Koga3Chikei.HEIYA = 4
Koga3Chikei.DAN_BAIRITSU = 1
-- 欄の意味は Koga1Chikei.luau と同じ
Koga3Chikei.DAI_YOYU = 8
Koga3Chikei.MICHI_HABA = 20
Koga3Chikei.MON_OKU = 8
Koga3Chikei.KATAMUKI_MAX = 0.05
Koga3Chikei.MICHI_ZENHABA = true
Koga3Chikei.MEN_ZURE = 2
Koga3Chikei.NARASU = 560
Koga3Chikei.YAMA_KARA = 20
Koga3Chikei.YAMA_MADE = 72
Koga3Chikei.YAMA_KATAMUKI = 1
Koga3Chikei.YAMA_HANARE = {}
-- 見えない壁の下と上の端（y）
Koga3Chikei.MIENAI_KABE = { shita = -10, ue = 300 }
-- 門の壁の厚み・高さ・沈み（Config.Mon と同じ）
Koga3Chikei.KABE = { atsusa = 4, takasa = 24, shizumi = 3 }

-- 拠点の台（位置と範囲は配置の構成の写し）。高さはどれも平野
local function dai(id: string, x: number, z: number, okisa: number): YamaChikei.Dai
	return { id = id, x = x, z = z, sizeX = okisa, sizeZ = okisa, takasa = Koga3Chikei.HEIYA }
end
Koga3Chikei.KYOTEN = {
	dai("KogaJin", 0, 800, 100),
	dai("NishiBayashi", -240, 620, 90),
	dai("MaeJin", 0, 640, 90),
	dai("HigashiNo", 240, 620, 90),
	dai("NishiBan", -230, 372, 80),
	dai("Toride1", 0, 350, 90),
	dai("HigashiBan", 230, 372, 80),
	dai("Toride3", -230, 100, 90),
	dai("NakaToride", 0, 100, 100),
	dai("Toride4", 230, 100, 90),
	dai("Toride8", -100, -100, 90),
	dai("Toride5", 230, -100, 90),
	dai("Toride6", 100, -290, 90),
	dai("Toride7", -120, -370, 100),
}

-- 門（配置の構成の写し。並びの順も同じ。道具の check が照らす）
local function mon(id: string, x: number, z: number, haba: number): YamaChikei.MonDan
	return { id = id, x = x, z = z, haba = haba, takasa = Koga3Chikei.HEIYA }
end
Koga3Chikei.MON = {
	mon("NishiMon", -230, 440, 40),
	mon("IchiMon", 0, 440, 40),
	mon("HigashiMon", 230, 440, 40),
	mon("HachiMon", -120, 0, 40),
	mon("NiMon", 230, 0, 40),
	mon("NukeMon", -110, -200, 40),
	mon("SanMon", 100, -200, 40),
}
Koga3Chikei.OBI_NOBASU = 8
Koga3Chikei.OBI_HANASU = 24
Koga3Chikei.OBI_HASHI = 40

-- つながりの経由点
local function ten(x: number, z: number): { x: number, z: number, takasa: number }
	return { x = x, z = z, takasa = Koga3Chikei.HEIYA }
end
-- つながり（配置の構成の写し。地下道は、拠点のつながりではないので書かない）
Koga3Chikei.TSUNAGARI = {
	{ a = "KogaJin", b = "NishiBayashi" },
	{ a = "KogaJin", b = "MaeJin" },
	{ a = "KogaJin", b = "HigashiNo" },
	{ a = "NishiBayashi", b = "MaeJin" },
	{ a = "MaeJin", b = "HigashiNo" },
	{ a = "NishiBayashi", b = "NishiBan", mon = "NishiMon", keiyu = { ten(-230, 468) } },
	{ a = "MaeJin", b = "Toride1", mon = "IchiMon" },
	{ a = "HigashiNo", b = "HigashiBan", mon = "HigashiMon", keiyu = { ten(230, 468) } },
	{ a = "NishiBan", b = "Toride1" },
	{ a = "Toride1", b = "HigashiBan" },
	{ a = "NishiBan", b = "Toride3" },
	{ a = "Toride1", b = "NakaToride" },
	{ a = "HigashiBan", b = "Toride4" },
	{ a = "Toride3", b = "NakaToride" },
	{ a = "NakaToride", b = "Toride4" },
	{ a = "NakaToride", b = "Toride8", mon = "HachiMon", keiyu = { ten(-120, 28), ten(-120, -28) } },
	{ a = "Toride4", b = "Toride5", mon = "NiMon" },
	{ a = "Toride8", b = "Toride7", mon = "NukeMon", keiyu = { ten(-110, -172), ten(-110, -228) } },
	{ a = "Toride5", b = "Toride6", mon = "SanMon", keiyu = { ten(230, -172), ten(100, -172) } },
	{ a = "Toride6", b = "Toride7" },
} :: { YamaChikei.Tsunagari }

-- そのほかの平らな所は、配置の構成の平地（欄 hiroba。#710）。甲賀の本陣の南の Toori は、岩爺が歩いてくる切り通し（始まりのムービーの舞台）
local mejirushi = Haichi.definitions.Koga3.shikenMejirushi :: Haichi.ShikenMejirushi
Koga3Chikei.TOORI = { x0 = -20, x1 = 20, z0 = 846, z1 = 940 }
Koga3Chikei.HIRABA = {} :: { { name: string, x0: number, x1: number, z0: number, z1: number, takasa: number } }
for _, hiroba in mejirushi.hiroba or {} do
	table.insert(Koga3Chikei.HIRABA, {
		name = hiroba.id,
		x0 = hiroba.x - hiroba.sizeX / 2,
		x1 = hiroba.x + hiroba.sizeX / 2,
		z0 = hiroba.z - hiroba.sizeZ / 2,
		z1 = hiroba.z + hiroba.sizeZ / 2,
		takasa = Koga3Chikei.HEIYA,
	})
end
-- 地下道（配置の欄 chika）
Koga3Chikei.CHIKA = mejirushi.chika or {}
Koga3Chikei.FUCHI = {} :: { { YamaChikei.TomeTen } }
Koga3Chikei.FUCHI_HANASU = 22

-- 小川（くぼ地の南の脇で湧き、くぼ地へ入る細い道の東を下り、西の林と前の陣の間の道の北に沿って、前の陣の西の脇で終わる）。道は横切らない。
-- 流れは道と平地から 8 以上離す（離れないと水面を置かない。YamaChikei.sawaMizuOf）。欄の意味は YamaChikei.Sawa
Koga3Chikei.SAWA = {
	ten = {
		{ x = -125, z = 557 },
		{ x = -128, z = 574 },
		{ x = -126, z = 589 },
		{ x = -116, z = 598 },
		{ x = -100, z = 601 },
		{ x = -78, z = 602.5 },
	},
	soko = 3,
	kishi = 9,
	fukasa = 2.4,
	mizu = 0.9,
	haba = 13,
	atsumi = 0.4,
	hani = { x0 = -180, x1 = -40, z0 = 520, z1 = 640 },
}

-- 竹束と土塁（鉄砲の陰）は置かない（甲賀3 に鉄砲隊はいない）
Koga3Chikei.DORUI = { takasa = 4.5, kata = 1.5, suso = 6.5 }
Koga3Chikei.TAKEZABA = { takasa = 7, futosa = 2.4 }
Koga3Chikei.OKIMONO = {} :: { YamaChikei.Okimono }
Koga3Chikei.OKIMONO_YOYU = 4

-- 城の北の塀の線（z）。ここより北へは出さない（建物は Koga3Shiro の KitaHei）
Koga3Chikei.KITA_HEI = -470
-- 見えない壁の、足す分
-- - KitaHei: 城の北の塀。門の線ではないので、当たりのある壁が無い
-- - Suso: 門の線の壁の石垣と、門の口の両脇の石の台。当たりのある壁は厚み 4 で、見た目の石垣（厚み 10）と台（13）より薄い。体が
--   石に埋まって見えないよう、石の幅まで塞ぐ。hashi は口の端から石の台の外の端まで
Koga3Chikei.SUSO = { kabe = 10.4, dai = 13.4, hashi = 14.5, kuchi = 1 }
local function tasuKabe(): { YamaChikei.TasuKabe }
	local hanX = Koga3Chikei.KUKAKU.sizeX / 2
	local s = Koga3Chikei.SUSO
	local list: { YamaChikei.TasuKabe } = {
		{ name = "KitaHei", x = 0, z = Koga3Chikei.KITA_HEI, sizeX = hanX * 2, sizeZ = s.kabe },
	}
	local byZ: { [number]: { YamaChikei.MonDan } } = {}
	local zList: { number } = {}
	for _, item in Koga3Chikei.MON do
		if not byZ[item.z] then
			byZ[item.z] = {}
			table.insert(zList, item.z)
		end
		table.insert(byZ[item.z], item)
	end
	for _, z in zList do
		local narabi = byZ[z]
		table.sort(narabi, function(a, b)
			return a.x < b.x
		end)
		local hajime = -hanX
		for _, item in narabi do
			local nishi, higashi = item.x - item.haba / 2, item.x + item.haba / 2
			local owari = nishi - s.hashi
			table.insert(list, {
				name = `Suso{item.id}`,
				x = (hajime + owari) / 2,
				z = z,
				sizeX = owari - hajime,
				sizeZ = s.kabe,
			})
			for _, muki in { -1, 1 } do
				local uchi = (if muki < 0 then nishi else higashi) + muki * s.kuchi
				table.insert(list, {
					name = `SusoDai{item.id}`,
					x = uchi + muki * (s.hashi - s.kuchi) / 2,
					z = z,
					sizeX = s.hashi - s.kuchi,
					sizeZ = s.dai,
				})
			end
			hajime = higashi + s.hashi
		end
		table.insert(
			list,
			{ name = "SusoHashi", x = (hajime + hanX) / 2, z = z, sizeX = hanX - hajime, sizeZ = s.kabe }
		)
	end
	return list
end
Koga3Chikei.TASU_KABE = tasuKabe()

-- 林の木の数の上限（合計 300。甲賀1 は 350、甲賀2 は 320）
Koga3Chikei.KI_KAZU = { Sugi = 176, Matsu = 84, Momiji = 24, Take = 16 }
Koga3Chikei.MORI_YOYU = 16
Koga3Chikei.KI_NAKA = { Sugi = 0.4, Matsu = 0.6, Momiji = 1, Take = 1 } :: { [string]: number }
Koga3Chikei.KI_TAKASA_MAX = 260
-- 種類ごとの、木の高さのいちばん高い値（Hayashi.okisaOf の上の端）
Koga3Chikei.KI_OKISA = { Sugi = 50, Matsu = 27, Momiji = 20, Take = 36 } :: { [string]: number }
-- 松明の列（Config の Taigun の Koga3 の、南の山の列）を隠さない範囲。木を植えないのは、七の砦の目 me から、列の高さ shita を結ぶ
-- 線より上へ梢が出る所
Koga3Chikei.TAIMATSU = { me = { x = -120, z = -380, y = 18 }, x0 = -720, x1 = 640, z0 = 860, z = 1090, shita = 146 }

Koga3Chikei.IWA = { zenbu = 1.8, majiru = 1.2, sukoshi = 0.85 }

-- 見え方を数える所（欄の意味は Koga1Chikei.luau）
Koga3Chikei.MIRU_TAKASA = 10.24
Koga3Chikei.MIRU = {
	{ name = "Shutsugeki", x = 0, z = 780, yaw = 0 },
	{ name = "MaeJin", x = 0, z = 640, yaw = 0 },
	{ name = "NishiBayashi", x = -240, z = 620, yaw = 40 },
	{ name = "HonjinMinami", x = 0, z = 800, yaw = 180 },
	{ name = "NakaToride", x = 0, z = 100, yaw = 0 },
	{ name = "Toride7Minami", x = -120, z = -370, yaw = 180 },
}
Koga3Chikei.MIRU_HABA = 45
Koga3Chikei.MIRU_KYORI = { chikai = 450, yomikomi = 1000 }

----------------------------------------------------------------------------------------------------------------------
-- 計算（共通の器 YamaChikei に、この表を設定として渡す。山の形・材質・木の種類の関数は下で入れる）

local U = YamaChikei.new(Koga3Chikei :: any)
local nameraka, mine = Hayashi.nameraka, YamaChikei.mine

Koga3Chikei.naka = U.naka
Koga3Chikei.kyori = U.kyori
Koga3Chikei.tokoroOf = U.tokoroOf
Koga3Chikei.narasu = U.narasu
Koga3Chikei.michiKyori = U.michiKyori
Koga3Chikei.kyotenNoNaka = U.kyotenNoNaka
Koga3Chikei.sawaKyori = U.sawaKyori
Koga3Chikei.takasaOf = U.takasaOf
Koga3Chikei.takasa = U.takasa
Koga3Chikei.katamukiOf = U.katamukiOf
Koga3Chikei.kabeOf = U.kabeOf
Koga3Chikei.sotoKabeOf = U.sotoKabeOf
Koga3Chikei.mihari = U.mihari
Koga3Chikei.sawaMizuOf = U.sawaMizuOf
Koga3Chikei.defOf = U.defOf
Koga3Chikei.versionOf = U.versionOf
Koga3Chikei.moriDefOf = U.moriDefOf

----------------------------------------------------------------------------------------------------------------------
-- 山

-- 城の中（北の塀から、一番南の門の壁まで）か
local function shiroKa(z: number): boolean
	return z > Koga3Chikei.KITA_HEI - 12 and z < 452
end

-- 切り通しの真ん中の線（南へ行くほど西へ曲がり、先が見えない）と、線からの距離で山を下げる割合（0 で谷の底、1 で山のまま）
local function kiritooshi(x: number, z: number): number
	local naka = -70 * nameraka(930, 1160, z)
	return nameraka(24, 74, math.abs(x - naka))
end

function Koga3Chikei.yamaHaba(x: number, z: number): number
	if shiroKa(z) then
		return 0
	end
	local mineKura = 0.86 + 0.4 * math.noise(x / 104, z / 104, 41.2)
	if z < 0 then
		-- 城の裏の山
		return 135 * mineKura * nameraka(Koga3Chikei.KITA_HEI - 16, Koga3Chikei.KITA_HEI - 190, z)
	end
	-- 山の縁を大きなうねりでずらす
	local ax = math.abs(x + 40 * math.noise(x / 130, z / 88, 43.3))
	local zw = z + 24 * math.noise(x / 96, z / 130, 44.7)
	-- 東西の縁の低い山（城壁の外の角までは立てない）
	local a = 58 * mineKura * nameraka(300, 396, ax) * nameraka(462, 540, z)
	-- 南の山
	local minami = 116 * mineKura * nameraka(866, 985, zw)
	a = math.max(a, minami * (0.12 + 0.88 * kiritooshi(x, z)))
	return a * nameraka(12, 48, U.sawaKyori(x, z))
end

-- 野の、道と平地の縁の土手（#710。ならした面からの高さ）。道の障壁の見えない壁（通れる範囲の縁）のすぐ外から立ち上がり、肩から先は
-- ゆるくうねる。形は伊賀2 の野の土手（ShiroChikei.doteOf）と同じ。門の線の前と小川の岸では低くする
function Koga3Chikei.dote(x: number, z: number, e: number): number
	if shiroKa(z) or z < 0 then
		return 0
	end
	local s = e - 2 - 3 * nameraka(-0.3, 0.45, math.noise(x / 29, z / 29, 45.5))
	if s <= 0 then
		return 0
	end
	local takasa = 7.5 + math.noise(x / 37, z / 37, 43.1) * 2 + math.noise(x / 90, z / 90, 47.7) * 1.2
	local katamuki = 1.5 + 0.6 * nameraka(-0.2, 0.3, math.noise(x / 70, z / 70, 41.7))
	local h = math.min(s * katamuki, takasa) + 4 * nameraka(12, 44, e) * (0.5 + math.noise(x / 46, z / 46, 49.3))
	local kishi = Koga3Chikei.SAWA.kishi
	return h * nameraka(452, 468, z) * nameraka(kishi - 1, kishi + 10, U.sawaKyori(x, z))
end

----------------------------------------------------------------------------------------------------------------------
-- 区画の外の山並み

-- 北（城の裏の山の続き）。d は縁からの距離。描く範囲が 88 しか無いので、上がり続ける形
local function kitaOf(x: number, d: number): number
	return 175 + 45 * math.noise(x / 170, 51.9, 0.6) + 0.3 * d
end

-- 東西。城の横は、壁の外の野が広がってから低い山（城の中から壁の上に稜線が見える）
local function yokoOf(muki: string, along: number, d: number): number
	local tane = if muki == "W" then 62.3 else 64.5
	local c1 = 190 + 25 * math.noise(along / 220, tane, 0.6)
	local a1 = 130 + 45 * math.noise(along / 150, tane + 1.1, 0.6)
	local c2 = 440 + 35 * math.noise(along / 260, tane + 2.2, 0.6)
	local a2 = 220 + 60 * math.noise(along / 190, tane + 3.3, 0.6)
	return math.max(a1 * mine(d, c1, 170), a2 * mine(d, c2, 270), 0.1 * d)
end

-- 南の山。手前の稜線（松明の列が並ぶ）と、その奥の一段高い峰
local function minamiOf(x: number, d: number): number
	local c = 150 + 14 * math.noise(x / 230, 57.7, 0.6)
	local a = 236 + 18 * math.noise(x / 170, 58.8, 0.6)
	local c2 = 400 + 24 * math.noise(x / 240, 59.4, 0.6)
	local a2 = 250 + 60 * math.noise(x / 180, 60.2, 0.6)
	local kiri = 0.34 + 0.66 * kiritooshi(x, 1000 + d)
	return math.max(a * mine(d, c, 230) * kiri, a2 * mine(d, c2, 215), 0.1 * d)
end

function Koga3Chikei.sotoOf(x: number, z: number): number
	local hanX, hanZ = Koga3Chikei.KUKAKU.sizeX / 2, Koga3Chikei.KUKAKU.sizeZ / 2
	local uneri = 85 * math.noise(x / 200, z / 200, 191.3)
	local mine2 = 0.88 + 0.28 * math.noise(x / 140, z / 140, 194.1)
	local h = 0
	local dN, dS, dx = -z - hanZ, z - hanZ, math.abs(x) - hanX
	if dN > 0 then
		h = math.max(h, kitaOf(x, dN) * mine2)
	end
	if dS > 0 then
		-- 松明の列の高さが、うねりで大きく変わらないようにする
		h = math.max(
			h,
			minamiOf(x, math.max(dS + uneri * 0.25, 0)) * (0.94 + 0.14 * math.noise(x / 140, z / 140, 194.1))
		)
	end
	if dx > 0 then
		h = math.max(h, yokoOf(if x < 0 then "W" else "E", z, math.max(dx + uneri * 0.7, 0)) * mine2)
	end
	return h
end

----------------------------------------------------------------------------------------------------------------------
-- 材質（Chikei.IRO の表の名前。色はどの区画も同じ）

-- 城の中の地面。伊賀2 の城（ShiroChikei.zairyo）と同じ分け方で、三の丸は土と砂、二の丸は砂、本丸は石畳。道は踏み固めた土と敷石
local function shiroZairyo(x: number, z: number): string
	local n = math.noise(x / 23, z / 23, 51.3)
	local m = math.noise(x / 9, z / 9, 53.9)
	local r = U.michiKyori(x, z)
	local michi = r < 6.5 + n * 3
	-- 通れる所から離れるほど苔と草が混じる
	local hanare = if U.kyotenNoNaka(x, z) then 0 else r - 20
	local koke = hanare > 8 and n < -0.2 - 0.2 * (1 - nameraka(8, 36, hanare))
	if z < -200 then
		if koke then
			return "LeafyGrass"
		end
		return if michi then "Slate" else "Cobblestone"
	elseif z < 0 then
		if michi then
			return "Ground"
		end
		if koke then
			return "LeafyGrass"
		end
		return if m > 0.4 then "Ground" else "Sand"
	end
	if r < 2.2 + n * 1.5 then
		return "Mud"
	end
	if michi then
		return "Ground"
	end
	if koke then
		return "LeafyGrass"
	end
	return if math.noise(x / 41, z / 41, 57.1) + m * 0.35 > -0.02 then "Sand" else "Ground"
end

function Koga3Chikei.zairyo(x: number, z: number, h: number, katamuki: number, _mizu: number?): string
	local sawa = Koga3Chikei.SAWA
	local ds = U.sawaKyori(x, z)
	if ds < sawa.kishi and U.naka(x, z) then
		if ds < sawa.soko + 1 then
			return if math.noise(x / 26, z / 26, 71.7) > 0.1 then "Mud" else "Sand"
		end
		return if math.noise(x / 13, z / 13, 72.7) > 0.05 then "Rock" else "Mud"
	end
	if U.naka(x, z) and shiroKa(z) then
		return shiroZairyo(x, z)
	end
	-- 区画の外と、城の裏の山と、野の縁（外の山と境目が見えないように、縁をむらにして外の材質へ替える）
	if not U.naka(x, z) or z < 0 or math.abs(x) + 26 * math.noise(x / 21, z / 21, 70.3) > 366 then
		return U.sotoZairyo(x, z, h, katamuki)
	end
	local iwa = U.iwaOf(x, z, katamuki)
	if iwa then
		return iwa
	end
	if ds < sawa.kishi + 8 and math.noise(x / 12, z / 12, 73.7) > 0.12 then
		return "Sand"
	end
	-- 道（踏み固めた土。縁はむら）・切り通し・拠点の中
	if U.michiKyori(x, z) < 8 + 3 * math.noise(x / 14, z / 14, 75.1) then
		return "Ground"
	end
	local toori = Koga3Chikei.TOORI
	if z > toori.z0 - 10 and math.abs(x) < 9 + 4 * math.noise(x / 9, z / 9, 74.7) and h < 12 then
		return "Ground"
	end
	if U.kyotenNoNaka(x, z) then
		return if math.noise(x / 11, z / 11, 77.9) > 0.3 then "Mud" else "Ground"
	end
	-- 城壁の前の、踏み荒らした地面
	if z < 476 and math.noise(x / 15, z / 15, 79.3) > -0.1 then
		return if math.noise(x / 9, z / 9, 80.1) > 0.2 then "Sand" else "Ground"
	end
	-- 野。刈れた草に、背の高い草と土が大きなまだらで混じる
	local mura = math.noise(x / 52, z / 38, 83.3)
	if mura > 0.4 then
		return "Ground"
	end
	return if mura > -0.18 or U.michiKyori(x, z) < 34 then "LeafyGrass" else "Grass"
end

----------------------------------------------------------------------------------------------------------------------
-- 林

-- 松明の列を隠さない、梢の高さの上限（南の山のほかは math.huge）
function Koga3Chikei.kozueUe(x: number, z: number): number
	local t = Koga3Chikei.TAIMATSU
	if z < t.z0 or z > t.z + 8 or x < t.x0 or x > t.x1 then
		return math.huge
	end
	return t.me.y + (t.shita - t.me.y) * (z - t.me.z) / (t.z - t.me.z)
end

-- 木の種類の決め方。城の中には置かない（城の松は建物の表 Koga3Shiro が持つ）。西の林の拠点の裏は濃い
function Koga3Chikei.erabu(x: number, z: number, d: number, roll: number): string?
	if U.naka(x, z) and shiroKa(z) then
		return nil
	end
	local kind: string? = nil
	if U.naka(x, z) and z > 0 then
		if z < 486 then
			return nil
		end
		local nishi = x < -120 and z < 760
		if nishi then
			kind = if roll < 0.34
				then "Sugi"
				elseif roll < 0.42 then "Take"
				elseif roll < 0.48 then "Matsu"
				elseif roll < 0.53 then "Momiji"
				else nil
		else
			kind = if roll < 0.14 then "Matsu" elseif roll < 0.24 then "Sugi" elseif roll < 0.3 then "Momiji" else nil
		end
	else
		local cluster = 0.3 + 1.5 * nameraka(-0.15, 0.3, math.noise(x / 110, z / 110, 195.3))
		local usui = 1 - 0.8 * nameraka(200, 600, d)
		local koi = 0.3 * cluster * usui * (if z > 860 then 0.8 elseif z < Koga3Chikei.KITA_HEI then 0.9 else 0.5)
		kind = if roll < koi * 0.68 then "Sugi" elseif roll < koi then "Matsu" else nil
	end
	if kind and (U.takasa(x, z)) + Koga3Chikei.KI_OKISA[kind] > Koga3Chikei.kozueUe(x, z) then
		return nil
	end
	return kind
end

return Koga3Chikei
