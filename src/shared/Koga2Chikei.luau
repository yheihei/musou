--!strict
-- 甲賀2「岩爺の追撃」（Koga2）の地形と林の形（#659）。Roblox に依存しない。高さの図の計算は共通の器 YamaChikei.luau で、ここは
-- ステージの違い（範囲・拠点の台・道・川・丘の形・材質・木の種類）だけを持つ。プレースへ描くのは道具
-- tools/place/koga2_keshiki.luau。決まりと高さの表は docs/map/koga-2.md の「地形」。
--
-- 国境の川と、その向こうの開けた枯れ野。南の甲賀の岸（高さ 12）から橋を渡り、平野は北の敵の本陣（26）へごく緩く上る。橋の
-- たもとから奥の大軍まで見通せるように、真ん中（東西 600）には山も木も置かない
-- - 川: 区画を東西に横切り、外の山あいまで続く（SAWA の soto）。水面は 1 枚の平らな板。渡れるのは橋だけ（配置の構成の kawa の壁）
-- - 橋: 道の土の橋は作らない（TSUNAGARI に川を渡る道を書かず、両岸の橋詰めを HIRABA の平らな所にする）。橋は部品で、
--   Koga2Jin.luau の hashiOf
-- - 平野の東西の縁だけ、低い丘に寝かせて区画の四角い縁を隠す

local Hayashi = require("./Hayashi")
local YamaChikei = require("./YamaChikei")

local Koga2Chikei = {}

Koga2Chikei.VERSION = "2026-12-26.1"
Koga2Chikei.STAGE = "Koga2"
-- Terrain の Attribute（塗った印。範囲は印 + Chikei.HANI）
Koga2Chikei.MARK = "Koga2KeshikiChikei"
-- 区画の中心（ワールド）と大きさ（配置の構成 Haichi.luau の Koga2 と同じ。道具の check が照らす）
Koga2Chikei.CENTER = { x = 0, z = -17500 }
Koga2Chikei.KUKAKU = { sizeX = 1000, sizeZ = 1200 }
-- 描く範囲（ローカル。Chikei.CHUNK の倍数。甲賀1 と同じ広さ）。南の端（ワールド z -16668）は、甲賀1 の地形の北の端（z -15588）から
-- 1080 離れる（区画どうしの下限は 1024）
Koga2Chikei.HANI = { minX = -1088, maxX = 1088, minZ = -1088, maxZ = 832, soko = -12 }
-- いちばん低い歩く面の高さ（両岸。床の上の面から）。川の底が床より上に残る高さ
Koga2Chikei.HEIYA = 12
-- 歩く面の段の高さへ掛ける倍率（1 で段、0 で歩く面は全部 HEIYA の高さ）
Koga2Chikei.DAN_BAIRITSU = 1
-- 欄の意味は Koga1Chikei.luau と同じ
Koga2Chikei.DAI_YOYU = 8
Koga2Chikei.MICHI_HABA = 20
Koga2Chikei.MON_OKU = 8
Koga2Chikei.KATAMUKI_MAX = 0.3
Koga2Chikei.MICHI_ZENHABA = true
Koga2Chikei.MEN_ZURE = 2
Koga2Chikei.NARASU = 560
-- 丘が立ち上がり始める・立ち上がり切る、歩く面からの距離と傾き。平野なので、道から広く離して寝かせる
Koga2Chikei.YAMA_KARA = 40
Koga2Chikei.YAMA_MADE = 150
Koga2Chikei.YAMA_KATAMUKI = 0.35
Koga2Chikei.YAMA_HANARE = {}
-- 見えない壁の下と上の端（y）
Koga2Chikei.MIENAI_KABE = { shita = -10, ue = 300 }
-- 門の壁の厚み・高さ・沈み（Config.Mon と同じ。甲賀2 に門は無い）
Koga2Chikei.KABE = { atsusa = 4, takasa = 24, shizumi = 3 }

-- 拠点の台（位置と範囲は配置の構成の写し）。takasa は台の高さ。北へ行くほどごく緩く高い（奥の大軍が手前の兵に隠れない）
Koga2Chikei.KYOTEN = {
	{ id = "KogaKishi", x = 0, z = 480, sizeX = 110, sizeZ = 110, takasa = 12 },
	{ id = "HashiMukou", x = 0, z = 240, sizeX = 110, sizeZ = 110, takasa = 12 },
	{ id = "NakaJin", x = 0, z = 0, sizeX = 80, sizeZ = 80, takasa = 15 },
	{ id = "HigashiJin", x = 190, z = 0, sizeX = 90, sizeZ = 90, takasa = 17 },
	{ id = "NishiJin", x = -190, z = 0, sizeX = 90, sizeZ = 90, takasa = 17 },
	{ id = "HigashiYaei", x = 190, z = -240, sizeX = 80, sizeZ = 80, takasa = 21 },
	{ id = "NishiYaei", x = -190, z = -240, sizeX = 80, sizeZ = 80, takasa = 21 },
	{ id = "OkuHonjin", x = 0, z = -420, sizeX = 120, sizeZ = 120, takasa = 26 },
} :: { YamaChikei.Dai }

-- 門は無い
Koga2Chikei.MON = {} :: { YamaChikei.MonDan }
Koga2Chikei.OBI_NOBASU = 8
Koga2Chikei.OBI_HANASU = 24
Koga2Chikei.OBI_HASHI = 40

-- つながり（拠点の並びは配置の構成の写し）。川を渡る KogaKishi ― HashiMukou は書かない（書くと、川に土の橋ができる）
Koga2Chikei.TSUNAGARI = {
	{ a = "HashiMukou", b = "NakaJin" },
	{ a = "HashiMukou", b = "HigashiJin" },
	{ a = "HashiMukou", b = "NishiJin" },
	{ a = "NakaJin", b = "HigashiJin" },
	{ a = "NakaJin", b = "NishiJin" },
	{ a = "NakaJin", b = "OkuHonjin" },
	{ a = "HigashiJin", b = "HigashiYaei" },
	{ a = "NishiJin", b = "NishiYaei" },
	{ a = "HigashiYaei", b = "OkuHonjin" },
	{ a = "NishiYaei", b = "OkuHonjin" },
} :: { YamaChikei.Tsunagari }

-- そのほかの平らな所。両岸の橋詰め（川の真ん中 z 360 から、掘る所の端 SAWA.kishi と、掘りが深くなりきる 10 より離す）、甲賀の
-- 岸の南の退避地点 3 つ、大軍が出てくる敵の本陣の北
Koga2Chikei.HIRABA = {
	{ name = "KitaDzume", x0 = -26, x1 = 26, z0 = 290, z1 = 315, takasa = 12 },
	{ name = "MinamiDzume", x0 = -26, x1 = 26, z0 = 405, z1 = 430, takasa = 12 },
	{ name = "Taihi", x0 = -112, x1 = 112, z0 = 540, z1 = 590, takasa = 12 },
	{ name = "Taigun", x0 = -110, x1 = 110, z0 = -590, z1 = -470, takasa = 26 },
}

-- 高さを留める線。両岸を、区画の東西の端まで平野の高さにそろえる（平らな水面が岸を越えない）
Koga2Chikei.FUCHI = {
	{ { x = -500, z = 312 }, { x = -90, z = 312 } },
	{ { x = 90, z = 312 }, { x = 500, z = 312 } },
	{ { x = -500, z = 408 }, { x = -90, z = 408 } },
	{ { x = 90, z = 408 }, { x = 500, z = 408 } },
} :: { { YamaChikei.TomeTen } }
Koga2Chikei.FUCHI_HANASU = 22

-- 国境の川（欄の意味は YamaChikei.Sawa）。区画の中では配置の構成の kawa（z 325〜395）から外れない幅でゆるく曲がり、外では
-- 山あいへ曲がって消える
Koga2Chikei.SAWA = {
	ten = {
		{ x = -1080, z = 250 },
		{ x = -900, z = 318 },
		{ x = -720, z = 372 },
		{ x = -560, z = 366 },
		{ x = -480, z = 360 },
		{ x = -360, z = 363 },
		{ x = -230, z = 357 },
		{ x = -110, z = 361 },
		{ x = -40, z = 360 },
		{ x = 40, z = 360 },
		{ x = 120, z = 358 },
		{ x = 250, z = 363 },
		{ x = 380, z = 358 },
		{ x = 480, z = 360 },
		{ x = 580, z = 352 },
		{ x = 740, z = 330 },
		{ x = 920, z = 372 },
		{ x = 1080, z = 440 },
	},
	soko = 22,
	kishi = 33,
	fukasa = 8,
	mizu = 2.5,
	haba = 66,
	atsumi = 0.4,
	-- 丘を寝かせる幅（kawaAke の 150）より、川の真ん中から離す。狭いと、縁で丘の高さが急に跳ぶ
	hani = { x0 = -1088, x1 = 1088, z0 = 90, z1 = 600 },
	soto = true,
}
-- 水面の板の南北の範囲（岸と丘の下へ隠れる所まで。川の曲がりを板の継ぎ目にしない）
Koga2Chikei.MIZU_HANI = { z0 = 205, z1 = 485 }

-- 竹束と土塁（鉄砲の陰）は置かない（甲賀2 に鉄砲隊はいない）
Koga2Chikei.DORUI = { takasa = 4.5, kata = 1.5, suso = 6.5 }
Koga2Chikei.TAKEZABA = { takasa = 7, futosa = 2.4 }
Koga2Chikei.OKIMONO = {} :: { YamaChikei.Okimono }
Koga2Chikei.OKIMONO_YOYU = 4

-- 林の木の数の上限（合計 270。甲賀1 は 350）。甲賀の岸は松と杉、平野の縁は松と紅葉
Koga2Chikei.KI_KAZU = { Sugi = 104, Matsu = 104, Momiji = 44, Take = 18 }
Koga2Chikei.MORI_YOYU = 10
Koga2Chikei.KI_NAKA = { Sugi = 0.35, Matsu = 0.6, Momiji = 1, Take = 1 } :: { [string]: number }
Koga2Chikei.KI_TAKASA_MAX = 220
-- 木を置かない眺め（橋のたもとから、平野の真ん中と奥の本陣まで）
Koga2Chikei.NAGAME = {
	{ x0 = -300, x1 = 300, z0 = -600, z1 = 412 },
}

Koga2Chikei.IWA = { zenbu = 1.8, majiru = 1.2, sukoshi = 0.85 }

-- 見え方を数える所（欄の意味は Koga1Chikei.luau）
Koga2Chikei.MIRU_TAKASA = 10.24
Koga2Chikei.MIRU = {
	{ name = "Shutsugeki", x = 0, z = 415, yaw = 0 },
	{ name = "HashiKita", x = 0, z = 312, yaw = 0 },
	{ name = "Naka", x = 0, z = 0, yaw = 0 },
	{ name = "OkuKaraMinami", x = 0, z = -420, yaw = 180 },
	{ name = "HashiHigashi", x = 0, z = 360, yaw = 90 },
}
Koga2Chikei.MIRU_HABA = 45
Koga2Chikei.MIRU_KYORI = { chikai = 450, yomikomi = 1000 }

----------------------------------------------------------------------------------------------------------------------
-- 計算（共通の器 YamaChikei に、この表を設定として渡す。丘の形・材質・木の種類の関数は下で入れる）

local U = YamaChikei.new(Koga2Chikei :: any)
local nameraka, mine = Hayashi.nameraka, YamaChikei.mine

Koga2Chikei.naka = U.naka
Koga2Chikei.kyori = U.kyori
Koga2Chikei.tokoroOf = U.tokoroOf
Koga2Chikei.narasu = U.narasu
Koga2Chikei.michiKyori = U.michiKyori
Koga2Chikei.kyotenNoNaka = U.kyotenNoNaka
Koga2Chikei.sawaKyori = U.sawaKyori
Koga2Chikei.takasaOf = U.takasaOf
Koga2Chikei.takasa = U.takasa
Koga2Chikei.katamukiOf = U.katamukiOf
Koga2Chikei.kabeOf = U.kabeOf
Koga2Chikei.sotoKabeOf = U.sotoKabeOf
Koga2Chikei.mihari = U.mihari
Koga2Chikei.defOf = U.defOf
Koga2Chikei.versionOf = U.versionOf
Koga2Chikei.moriDefOf = U.moriDefOf

-- 水面の部品の並び。川は平ら（岸の高さが 1 つ）なので、描く範囲の東西いっぱいの板 2 枚にし、継ぎ目を橋の下に置く。幅は
-- 川より広く、はみ出す所は地形の下に隠れる
function Koga2Chikei.sawaMizuOf(_k: number): { YamaChikei.MizuIta }
	local sawa, hani, mizu = Koga2Chikei.SAWA, Koga2Chikei.HANI, Koga2Chikei.MIZU_HANI
	local function ita(x0: number, x1: number): YamaChikei.MizuIta
		return {
			x = (x0 + x1) / 2,
			z = (mizu.z0 + mizu.z1) / 2,
			y = Koga2Chikei.HEIYA - sawa.mizu,
			yaw = 90,
			pitch = 0,
			nagasa = x1 - x0,
			haba = mizu.z1 - mizu.z0,
		}
	end
	return { ita(hani.minX, 0), ita(0, hani.maxX) }
end

----------------------------------------------------------------------------------------------------------------------
-- 丘

-- 眺めの帯の中か（木を置かない）
local function nagameKa(x: number, z: number): boolean
	for _, w in Koga2Chikei.NAGAME do
		if x > w.x0 and x < w.x1 and z > w.z0 and z < w.z1 then
			return true
		end
	end
	return false
end

-- 川のまわりは開ける（区画の中も外も同じ）
local function kawaAke(x: number, z: number): number
	return nameraka(Koga2Chikei.SAWA.kishi + 12, 150, U.sawaKyori(x, z))
end

function Koga2Chikei.yamaHaba(x: number, z: number): number
	-- 縁を大きなうねりでずらす
	local ax = math.abs(x + 46 * math.noise(x / 130, z / 88, 21.3))
	local zw = z + 40 * math.noise(x / 88, z / 130, 23.7)
	local mineKura = 0.8 + 0.5 * math.noise(x / 100, z / 100, 26.2)
	-- 平野の東西の縁の低い丘（区画の外の丘へ続く）
	local a = 30 * mineKura * nameraka(330, 500, ax)
	-- 甲賀の岸の両脇と背（甲賀の山の裾。出撃の向きの反対なので、少し高い）
	a = math.max(a, 58 * mineKura * nameraka(120, 420, ax) * nameraka(440, 560, zw))
	return a * kawaAke(x, z)
end

----------------------------------------------------------------------------------------------------------------------
-- 区画の外の山並み

-- 北（平野の先の低い丘。空を広く残す）。d は縁からの距離
local function kitaOf(x: number, d: number): number
	local c = 390 + 30 * math.noise(x / 250, 31.7, 0.6)
	local a = 92 + 46 * math.noise(x / 170, 32.9, 0.6)
	return math.max(a * mine(d, c, 330), 0.03 * d)
end

-- 東西の 2 層
local function yokoOf(muki: string, along: number, d: number): number
	local tane = if muki == "W" then 42.3 else 44.5
	local c1 = 190 + 25 * math.noise(along / 220, tane, 0.6)
	local a1 = 84 + 40 * math.noise(along / 150, tane + 1.1, 0.6)
	local c2 = 430 + 35 * math.noise(along / 260, tane + 2.2, 0.6)
	local a2 = 170 + 60 * math.noise(along / 190, tane + 3.3, 0.6)
	return math.max(a1 * mine(d, c1, 210), a2 * mine(d, c2, 250), 0.06 * d)
end

-- 南（甲賀の山。描く範囲が 232 しか無いので 1 層）
local function minamiOf(x: number, d: number): number
	local c = 150 + 18 * math.noise(x / 230, 37.7, 0.6)
	local a = 165 + 50 * math.noise(x / 160, 38.8, 0.6)
	return math.max(a * mine(d, c, 150), 0.1 * d)
end

function Koga2Chikei.sotoOf(x: number, z: number): number
	local hanX, hanZ = Koga2Chikei.KUKAKU.sizeX / 2, Koga2Chikei.KUKAKU.sizeZ / 2
	local uneri = 85 * math.noise(x / 200, z / 200, 91.3)
	local mine2 = 0.86 + 0.34 * math.noise(x / 140, z / 140, 94.1)
	local h = 0
	local dN, dS, dx = -z - hanZ, z - hanZ, math.abs(x) - hanX
	if dN > 0 then
		h = math.max(h, kitaOf(x, math.max(dN + uneri * 0.5, 0)) * mine2)
	end
	if dS > 0 then
		h = math.max(h, minamiOf(x, math.max(dS + uneri * 0.4, 0)) * mine2)
	end
	if dx > 0 then
		h = math.max(h, yokoOf(if x < 0 then "W" else "E", z, math.max(dx + uneri * 0.7, 0)) * mine2)
	end
	return h * kawaAke(x, z)
end

----------------------------------------------------------------------------------------------------------------------
-- 材質（Chikei.IRO の表の名前。色はどの区画も同じ）

function Koga2Chikei.zairyo(x: number, z: number, h: number, katamuki: number, _mizu: number?): string
	local sawa = Koga2Chikei.SAWA
	local ds = U.sawaKyori(x, z)
	-- 川の底は砂と泥、岸の斜面は石と泥、岸の上は砂利まじりの草
	if ds < sawa.kishi + 2 then
		if ds < sawa.soko + 2 then
			return if math.noise(x / 26, z / 26, 71.7) > 0.1 then "Mud" else "Sand"
		end
		return if math.noise(x / 13, z / 13, 72.7) > -0.05 then "Rock" else "Mud"
	end
	if not U.naka(x, z) then
		return U.sotoZairyo(x, z, h, katamuki)
	end
	if ds < sawa.kishi + 9 and math.noise(x / 12, z / 12, 73.7) > 0.12 then
		return "Sand"
	end
	-- 橋詰め（踏み固めた土）
	if math.abs(x) < 24 + 4 * math.noise(x / 9, z / 9, 74.7) and z > 280 and z < 440 then
		return "Ground"
	end
	-- 道（踏み固めた土。縁はむら）と拠点の中
	if U.michiKyori(x, z) < 8 + 3 * math.noise(x / 14, z / 14, 75.1) then
		return "Ground"
	end
	if U.kyotenNoNaka(x, z) then
		return if math.noise(x / 11, z / 11, 77.9) > 0.3 then "Mud" else "Ground"
	end
	-- 大軍が踏み荒らした本陣の北
	if math.abs(x) < 120 and z < -470 and math.noise(x / 13, z / 13, 79.3) > -0.1 then
		return "Ground"
	end
	local iwa = U.iwaOf(x, z, katamuki)
	if iwa then
		return iwa
	end
	-- 枯れ野。背の高い草（Grass）と刈れた草（LeafyGrass）が大きなまだらで続き、所々に土が見える
	local mura = math.noise(x / 52, z / 38, 83.3)
	if mura > 0.4 then
		return "Ground"
	end
	return if mura > -0.12 then "LeafyGrass" else "Grass"
end

----------------------------------------------------------------------------------------------------------------------
-- 林

-- 木の種類の決め方。平野の真ん中には置かず、東西の縁にまばらな松と紅葉。甲賀の岸は松と杉。区画の外は杉と松で、北は少なく、
-- 遠いほど薄くする
function Koga2Chikei.erabu(x: number, z: number, d: number, roll: number): string?
	if U.naka(x, z) then
		if nagameKa(x, z) then
			return nil
		end
		if z > 405 then
			return if roll < 0.2
				then "Matsu"
				elseif roll < 0.42 then "Sugi"
				elseif roll < 0.47 then "Take"
				elseif roll < 0.52 then "Momiji"
				else nil
		end
		return if roll < 0.045 then "Matsu" elseif roll < 0.075 then "Momiji" else nil
	end
	local hanZ = Koga2Chikei.KUKAKU.sizeZ / 2
	local cluster = 0.3 + 1.5 * nameraka(-0.15, 0.3, math.noise(x / 110, z / 110, 95.3))
	local usui = 1 - 0.8 * nameraka(200, 600, d)
	local muki = if z > hanZ then 1 elseif z < -hanZ then 0.35 else 0.7
	local koi = 0.3 * cluster * usui * muki
	return if roll < koi * 0.6 then "Sugi" elseif roll < koi then "Matsu" else nil
end

return Koga2Chikei
