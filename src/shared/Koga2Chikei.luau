--!strict
-- 甲賀2「岩爺の追撃」（Koga2）の地形と林の形（#659・#670）。Roblox に依存しない。高さの図の計算は共通の器 YamaChikei.luau で、
-- ここはステージの違い（範囲・拠点の台・道・川・尾根の形・材質・木の種類）だけを持つ。プレースへ描くのは道具
-- tools/place/koga2_keshiki.luau。決まりと高さの表は docs/map/koga-2.md の「地形」。
--
-- 国境の川と、その向こうの山あい。橋向こうの陣から、尾根で隔てた西・中・東の 3 本の谷を北へ上り、奥の敵の本陣で合う
-- - 谷: 道の平ら 40 と、その両脇の平ら 20 ずつ。その外は、登れる角度（Config.Appearance の MaxSlopeAngle 35 度）より急な
--   崖が立つ。谷をつなぐ横道は z 16 と z -196 の 2 本だけ
-- - 尾根: 谷の間に 6 つ（横道と本陣への斜めの道で切れる）。外側と本陣の背は、もっと高い山
-- - 夕陽: 橋と橋向こうの陣から見て、日が沈む向き（北から東へ 12 度まで）には、高い山も木も置かない（HI）。中と東の間の
--   尾根は、このために低い
-- - 川: 区画を東西に横切り、外の山あいまで続く（SAWA の soto）。水面は 1 枚の平らな板。渡れるのは橋だけ（配置の構成の kawa の壁）
-- - 橋: 道の土の橋は作らない（TSUNAGARI に川を渡る道を書かず、両岸の橋詰めを HIRABA の平らな所にする）。橋は部品で、
--   Koga2Jin.luau の hashiOf
-- - 退き道（#677・#684）: 橋向こうの陣から川の北岸を東へ進み、北の山道を上って峠を越え、渡し場へ下りる道（道のり約 1220）。拠点
--   3 つの手前ごとに関門（MON）が立ち、両脇を岩（SEKI）が狭める。谷との間と、上りと下りの間は、尾根（TASU_KABE の見えない
--   壁つき）で隔てる

local Hayashi = require("./Hayashi")
local YamaChikei = require("./YamaChikei")

local Koga2Chikei = {}

Koga2Chikei.VERSION = "2026-12-27.4"
Koga2Chikei.STAGE = "Koga2"
-- Terrain の Attribute（塗った印。範囲は印 + Chikei.HANI）
Koga2Chikei.MARK = "Koga2KeshikiChikei"
-- 区画の中心（ワールド）と大きさ（配置の構成 Haichi.luau の Koga2 と同じ。道具の check が照らす）
Koga2Chikei.CENTER = { x = 0, z = -17700 }
Koga2Chikei.KUKAKU = { sizeX = 1360, sizeZ = 1600 }
-- 描く範囲（ローカル。Chikei.CHUNK の倍数）。南の端（ワールド z -16676）は、甲賀1 の地形の北の端（z -15588）から 1088 離れる
-- （区画どうしの下限は 1024）
Koga2Chikei.HANI = { minX = -1088, maxX = 1088, minZ = -1280, maxZ = 1024, soko = -12 }
-- いちばん低い歩く面の高さ（両岸。床の上の面から）。川の底が床より上に残る高さ
Koga2Chikei.HEIYA = 12
-- 歩く面の段の高さへ掛ける倍率（1 で段、0 で歩く面は全部 HEIYA の高さ）
Koga2Chikei.DAN_BAIRITSU = 1
-- 欄の意味は Koga1Chikei.luau と同じ
Koga2Chikei.DAI_YOYU = 8
Koga2Chikei.MICHI_HABA = 20
Koga2Chikei.MON_OKU = 8
Koga2Chikei.KATAMUKI_MAX = 0.15
Koga2Chikei.MICHI_ZENHABA = true
Koga2Chikei.MEN_ZURE = 2
Koga2Chikei.NARASU = 560
-- 山肌が立ち上がり始める・立ち上がり切る、歩く面からの距離と、山肌の傾き。道の脇の平らな幅（20）は下げない（道のすぐ脇が
-- 盛り上がると、体が山に埋まって見える。#494・#496）。その外は、登れない急さで一気に立てる
Koga2Chikei.YAMA_KARA = 20
Koga2Chikei.YAMA_MADE = 28
Koga2Chikei.YAMA_KATAMUKI = 2
Koga2Chikei.YAMA_HANARE = {}
-- 見えない壁の下と上の端（y）
Koga2Chikei.MIENAI_KABE = { shita = -10, ue = 340 }
-- 尾根の背の見えない壁（谷から谷へ山を越えさせない。急な崖でも、跳び続けると少しずつ登れる）。横道で切れた尾根ごとに、背の
-- 線 x を、南の足もと z0 から北の足もと z1 まで塞ぐ。地形の形を変えたら、足もとの z も測り直す（平らな道へ出さない）
local function oneKabe(name: string, x: number, z0: number, z1: number): YamaChikei.TasuKabe
	return { name = name, x = x, z = (z0 + z1) / 2, sizeX = 4, sizeZ = z0 - z1 }
end
-- 東西に延びる尾根の背の見えない壁（z の線に、西の端 x0 から東の端 x1 まで）
local function yokoKabe(name: string, z: number, x0: number, x1: number): YamaChikei.TasuKabe
	return { name = name, x = (x0 + x1) / 2, z = z, sizeX = x1 - x0, sizeZ = 4 }
end
-- 関門の口（幅 40）の上の見えない壁。下の端は、口の地面 jimen + 扉の高さ 24 より 1 低くして、扉に重ねる。tate は東西に抜ける門
local function sekiUe(name: string, x: number, z: number, jimen: number, tate: boolean): YamaChikei.TasuKabe
	return {
		name = name,
		x = x,
		z = z,
		sizeX = if tate then 4 else 40,
		sizeZ = if tate then 40 else 4,
		shita = jimen + 23,
	}
end
Koga2Chikei.TASU_KABE = {
	oneKabe("OneNishi1", -96, 289, 58),
	oneKabe("OneNishi2", -96, -26, -147),
	oneKabe("OneNishi3", -96, -238, -478),
	oneKabe("OneHigashi1", 96, 289, 60),
	oneKabe("OneHigashi2", 96, -33, -154),
	oneKabe("OneHigashi3", 96, -238, -478),
	-- 退き道と東の陣の谷を隔てる尾根。橋向こうの陣の側の端から、背の高い所を段々に北東へたどり、峠の北を区画の東の端まで塞ぐ
	yokoKabe("KawaOne1", 387, 130, 154),
	oneKabe("KawaOne2", 152, 389, 373),
	yokoKabe("KawaOne3", 375, 150, 208),
	oneKabe("KawaOne4", 206, 377, 335),
	yokoKabe("KawaOne5", 337, 204, 336),
	oneKabe("KawaOne6", 334, 352, 74),
	yokoKabe("KawaOne7", 76, 332, 680),
	-- 上りの山道と下りの山道を隔てる尾根と、その南の、川へ落ちる崖（川沿いを渡し場へ抜けさせない）
	oneKabe("NakaOne", 500, 527, 188),
	-- 関門の壁（配置の構成の kabeHani）の端から、両脇の尾根の壁まで。岩の上を回って関門を越えさせない
	oneKabe("SekiWaki1", 132, 404, 385),
	yokoKabe("SekiWaki2Nishi", 350, 332, 361),
	yokoKabe("SekiWaki2Higashi", 350, 469, 502),
	yokoKabe("SekiWaki3Nishi", 250, 498, 531),
	yokoKabe("SekiWaki3Higashi", 250, 639, 680),
	-- 関門の扉の上（扉の上の端から上だけ。口は空ける）。両脇の岩に登っても、扉の上を跳び越えさせない
	sekiUe("SekiUe1", 132, 458, 12, true),
	sekiUe("SekiUe2", 415, 350, 21, false),
	sekiUe("SekiUe3", 585, 250, 33, false),
}
-- 門の壁の厚み・高さ・沈み（Config.Mon と同じ）
Koga2Chikei.KABE = { atsusa = 4, takasa = 24, shizumi = 3 }

-- 拠点の台（位置と範囲は配置の構成の写し）。takasa は台の高さ。岸から敵の本陣まで、列ごとにごく緩く上る
Koga2Chikei.KYOTEN = {
	{ id = "KogaKishi", x = 0, z = 680, sizeX = 110, sizeZ = 110, takasa = 12 },
	{ id = "HashiMukou", x = 0, z = 440, sizeX = 110, sizeZ = 110, takasa = 12 },
	{ id = "NishiJin", x = -230, z = 228, sizeX = 90, sizeZ = 90, takasa = 15 },
	{ id = "NakaJin", x = 0, z = 228, sizeX = 80, sizeZ = 80, takasa = 15 },
	{ id = "HigashiJin", x = 230, z = 228, sizeX = 90, sizeZ = 90, takasa = 15 },
	{ id = "NishiYaei", x = -230, z = 16, sizeX = 80, sizeZ = 80, takasa = 18 },
	{ id = "NakaYaei", x = 0, z = 16, sizeX = 80, sizeZ = 80, takasa = 18 },
	{ id = "HigashiYaei", x = 230, z = 16, sizeX = 80, sizeZ = 80, takasa = 18 },
	{ id = "NishiTani", x = -230, z = -196, sizeX = 80, sizeZ = 80, takasa = 21 },
	{ id = "NakaTani", x = 0, z = -196, sizeX = 80, sizeZ = 80, takasa = 21 },
	{ id = "HigashiTani", x = 230, z = -196, sizeX = 80, sizeZ = 80, takasa = 21 },
	{ id = "NishiOku", x = -230, z = -408, sizeX = 80, sizeZ = 80, takasa = 25 },
	{ id = "HigashiOku", x = 230, z = -408, sizeX = 80, sizeZ = 80, takasa = 25 },
	{ id = "OkuHonjin", x = 0, z = -620, sizeX = 120, sizeZ = 120, takasa = 28 },
	-- 退き道（#677）。川辺と渡し場は岸と同じ高さ、岩間は峠の手前
	{ id = "Kawa1", x = 250, z = 466, sizeX = 84, sizeZ = 72, takasa = 12 },
	{ id = "Kawa2", x = 415, z = 152, sizeX = 72, sizeZ = 72, takasa = 34 },
	{ id = "Kawa3", x = 585, z = 466, sizeX = 72, sizeZ = 72, takasa = 12 },
} :: { YamaChikei.Dai }

-- 退き道の関門 3 つ（#677。位置と壁の範囲は配置の構成の写し）。関1 は川沿いを東西に抜け、壁は川の水ぎわまで。関2 は上りの
-- 山道、関3 は下りの山道を南北に抜け、壁は両脇の崖まで
Koga2Chikei.MON = {
	{
		id = "Seki1",
		x = 132,
		z = 458,
		haba = 40,
		tate = true,
		kabeHani = { hajime = 400, owari = 527 },
		takasa = 12,
		obi = { 436, 480 },
	},
	{
		id = "Seki2",
		x = 415,
		z = 350,
		haba = 40,
		kabeHani = { hajime = 359, owari = 471 },
		takasa = 21,
		obi = { 393, 437 },
	},
	{
		id = "Seki3",
		x = 585,
		z = 250,
		haba = 40,
		kabeHani = { hajime = 529, owari = 641 },
		takasa = 33,
		obi = { 563, 607 },
	},
} :: { YamaChikei.MonDan }
Koga2Chikei.OBI_NOBASU = 8
Koga2Chikei.OBI_HANASU = 24
Koga2Chikei.OBI_HASHI = 40

-- つながり（拠点の並びは配置の構成の写し）。川を渡る KogaKishi ― HashiMukou は書かない（書くと、川に土の橋ができる）
Koga2Chikei.TSUNAGARI = {
	{ a = "HashiMukou", b = "NishiJin" },
	{ a = "HashiMukou", b = "NakaJin" },
	{ a = "HashiMukou", b = "HigashiJin" },
	{ a = "NishiJin", b = "NishiYaei" },
	{ a = "NakaJin", b = "NakaYaei" },
	{ a = "HigashiJin", b = "HigashiYaei" },
	{ a = "NishiYaei", b = "NishiTani" },
	{ a = "NakaYaei", b = "NakaTani" },
	{ a = "HigashiYaei", b = "HigashiTani" },
	{ a = "NishiYaei", b = "NakaYaei" },
	{ a = "NakaYaei", b = "HigashiYaei" },
	{ a = "NishiTani", b = "NakaTani" },
	{ a = "NakaTani", b = "HigashiTani" },
	{ a = "NishiTani", b = "NishiOku" },
	{ a = "HigashiTani", b = "HigashiOku" },
	{ a = "NakaTani", b = "OkuHonjin" },
	{ a = "NishiOku", b = "OkuHonjin" },
	{ a = "HigashiOku", b = "OkuHonjin" },
	{
		a = "HashiMukou",
		b = "Kawa1",
		mon = "Seki1",
		keiyu = { { x = 110, z = 458, takasa = 12 }, { x = 160, z = 458, takasa = 12 } },
	},
	{
		a = "Kawa1",
		b = "Kawa2",
		mon = "Seki2",
		keiyu = { { x = 350, z = 462, takasa = 12 }, { x = 412, z = 416, takasa = 16.5 } },
	},
	{
		a = "Kawa2",
		b = "Kawa3",
		mon = "Seki3",
		keiyu = {
			{ x = 502, z = 126, takasa = 36.5 },
			{ x = 576, z = 164, takasa = 33 },
			{ x = 585, z = 214, takasa = 33 },
		},
	},
} :: { YamaChikei.Tsunagari }

-- そのほかの平らな所。両岸の橋詰め（川の真ん中 z 560 から、掘る所の端 SAWA.kishi と、掘りが深くなりきる 10 より離す）、両岸の
-- 退避地点 3 つずつ、渡し船の着く岸（渡し場の陣の南）、コンガが船を探しに出る岸（橋向こうの陣の南東）、大軍が出てくる敵の本陣の北
Koga2Chikei.HIRABA = {
	{ name = "KitaDzume", x0 = -26, x1 = 26, z0 = 490, z1 = 515, takasa = 12 },
	{ name = "MinamiDzume", x0 = -26, x1 = 26, z0 = 605, z1 = 630, takasa = 12 },
	{ name = "Taihi", x0 = -112, x1 = 112, z0 = 740, z1 = 790, takasa = 12 },
	{ name = "TaihiKita", x0 = -64, x1 = 64, z0 = 490, z1 = 512, takasa = 12 },
	{ name = "Funatsuki", x0 = 549, x1 = 621, z0 = 486, z1 = 515, takasa = 12 },
	{ name = "KishiHigashi", x0 = 40, x1 = 112, z0 = 486, z1 = 516, takasa = 12 },
	{ name = "Taigun", x0 = -110, x1 = 110, z0 = -790, z1 = -670, takasa = 28 },
}

-- 高さを留める線。両岸を、区画の東西の端まで岸の高さにそろえる（平らな水面が岸を越えない）
Koga2Chikei.FUCHI = {
	{ { x = -680, z = 512 }, { x = -90, z = 512 } },
	{ { x = 90, z = 512 }, { x = 680, z = 512 } },
	{ { x = -680, z = 608 }, { x = -90, z = 608 } },
	{ { x = 90, z = 608 }, { x = 680, z = 608 } },
} :: { { YamaChikei.TomeTen } }
Koga2Chikei.FUCHI_HANASU = 22

-- 国境の川（欄の意味は YamaChikei.Sawa）。区画の中では配置の構成の kawa（z 525〜595）から外れない幅でゆるく曲がり、外では
-- 山あいへ曲がって消える
Koga2Chikei.SAWA = {
	ten = {
		{ x = -1080, z = 450 },
		{ x = -900, z = 518 },
		{ x = -720, z = 572 },
		{ x = -640, z = 564 },
		{ x = -480, z = 560 },
		{ x = -360, z = 563 },
		{ x = -230, z = 557 },
		{ x = -110, z = 561 },
		{ x = -40, z = 560 },
		{ x = 40, z = 560 },
		{ x = 120, z = 558 },
		{ x = 250, z = 563 },
		{ x = 380, z = 558 },
		{ x = 480, z = 560 },
		{ x = 585, z = 560 },
		{ x = 680, z = 557 },
		{ x = 800, z = 532 },
		{ x = 920, z = 582 },
		{ x = 1080, z = 650 },
	},
	soko = 22,
	kishi = 33,
	fukasa = 8,
	mizu = 2.5,
	haba = 66,
	atsumi = 0.4,
	-- 山を寝かせる幅（KAWA_AKE）より、川の真ん中から離す。狭いと、縁で山の高さが急に跳ぶ
	hani = { x0 = -1088, x1 = 1088, z0 = 290, z1 = 800 },
	soto = true,
}
-- 水面の板の南北の範囲（岸と山の下へ隠れる所まで。川の曲がりを板の継ぎ目にしない）
Koga2Chikei.MIZU_HANI = { z0 = 405, z1 = 685 }

-- 竹束と土塁（鉄砲の陰）は置かない（甲賀2 に鉄砲隊はいない）
Koga2Chikei.DORUI = { takasa = 4.5, kata = 1.5, suso = 6.5 }
Koga2Chikei.TAKEZABA = { takasa = 7, futosa = 2.4 }
Koga2Chikei.OKIMONO = {} :: { YamaChikei.Okimono }
Koga2Chikei.OKIMONO_YOYU = 4

-- 林の木の数の上限（合計 320。甲賀1 は 350）。尾根の上は低い松と紅葉をまばらに、外の高い山は杉と松
Koga2Chikei.KI_KAZU = { Sugi = 112, Matsu = 112, Momiji = 84, Take = 12 }
-- 木は、道の脇の平らな所の外の縁から先にだけ置く
Koga2Chikei.MORI_YOYU = 20
Koga2Chikei.KI_NAKA = { Sugi = 0.6, Matsu = 0.75, Momiji = 1, Take = 1 } :: { [string]: number }
Koga2Chikei.KI_TAKASA_MAX = 240
-- 種類ごとの、木の高さのいちばん高い値（Hayashi.okisaOf の上の端）
Koga2Chikei.KI_OKISA = { Sugi = 50, Matsu = 27, Momiji = 20, Take = 36 } :: { [string]: number }

-- 夕陽を残す扇。日は段が進むほど沈みながら、真北へ寄る（Config の景色の Koga2 の式の値で、段1 は高さ 9.5 度・東へ 9.7 度、
-- 段6 は高さ 3.6 度・東へ 3.6 度）。見る所 MIRU から、北より東へ nishi〜higashi 度の間は、地形も木も、目（地面 + me）から見た
-- 仰角 gyokaku 度より上へ出さない。扇の外は、1 度離れるごとに hiraku 度ずつ高くしてよい。MIRU の行に me（岸の高さから目まで）・
-- higashi・gyokaku を書くと、その点だけの値になる
Koga2Chikei.HI = {
	MIRU = {
		{ x = 0, z = 560 },
		{ x = -50, z = 500 },
		{ x = 75, z = 515 },
		{ x = 0, z = 440 },
		{ x = 50, z = 470 },
		-- 退き道の上りの山道。峠の北に低い崖を残し、その上に日が見える
		{ x = 415, z = 420, me = 15, higashi = 7, gyokaku = 3 },
		{ x = 415, z = 300, me = 21, higashi = 7, gyokaku = 3 },
	} :: { { x: number, z: number, me: number?, higashi: number?, gyokaku: number? } },
	me = 10,
	nishi = -1,
	higashi = 12,
	gyokaku = 2.3,
	hiraku = 2.5,
}

-- 落石の口（西の谷。落石地点と同じ所）。ここだけ、道の両脇の岩肌が谷へせり出し、落ちた岩の並び（差し渡し約 31）で道が塞がる。
-- haba は口の半分の幅、atsusa は南北の半分の長さ、suso は谷の幅へ戻りきる所、takasa は岩肌の高さ、hirogari は口から離れる
-- ほど広がる割合、kabe は谷の崖と重ねる所までの東西の幅
Koga2Chikei.RAKUSEKI_GUCHI =
	{ x = -230, z = 130, haba = 13.5, atsusa = 11, suso = 20, takasa = 22, hirogari = 0.7, kabe = 60 }

-- 渡し船が着く岸。渡し場の陣の南の岸を、水ぎわまで緩く下ろす（人が立つ所は平らな所 Funatsuki）。z0〜z1 で岸の高さから川の底へ
-- 下り、東西は hashi の幅で元の岸へ戻す。船は西から川べりに沿って来るので（Fune.tsukuOf）、x0・x1 の外の mizuX0 から mizuX1
-- までは、川の見えない壁の線 mizuZ より川の側だけを同じ深さに掘る（船底が岸に当たらない）
Koga2Chikei.HAMA = { x0 = 553, x1 = 617, z0 = 517, z1 = 544, hashi = 14, mizuX0 = 465, mizuX1 = 643, mizuZ = 526 }

-- 関門の両脇の岩（#677）。関門の線の前後 atsusa まで、道の両脇を塞ぐ。x・z は口の真ん中、hajime〜owari は岩の並ぶ範囲（門と
-- 同じく、tate の門は z、ほかは x）、soko は道の高さ。kuchi は口の真ん中から岩が立ち上がり始める・立ち上がり切る距離、takasa は
-- 道からの高さ、minami は川の水ぎわ（ここより南へは岩を出さない）
Koga2Chikei.SEKI = {
	{ x = 132, z = 458, tate = true, hajime = 382, owari = 527, soko = 12 },
	{ x = 415, z = 350, tate = false, hajime = 351, owari = 479, soko = 21 },
	{ x = 585, z = 250, tate = false, hajime = 521, owari = 649, soko = 33 },
}
Koga2Chikei.SEKI_IWA = { takasa = 26, kuchi = { 21, 29 }, atsusa = { 8, 19 }, minami = { 519, 527 } }

-- 川沿いの道の先を塞ぐ崖（上りの山道と渡し場の間で、尾根が川へ落ちる所）。x は真ん中、haba は東西の半分の幅（頂・裾）、
-- takasa は岸からの高さ、z は北の端（尾根に重ねる所）と、水ぎわで落ち始める・落ち切る所
Koga2Chikei.GAKE = { x = 500, haba = { 22, 36 }, takasa = 44, kita = { 440, 470 }, minami = { 517, 527 } }

Koga2Chikei.IWA = { zenbu = 1.8, majiru = 1.2, sukoshi = 0.85 }

-- 見え方を数える所（欄の意味は Koga1Chikei.luau）
Koga2Chikei.MIRU_TAKASA = 10.24
Koga2Chikei.MIRU = {
	{ name = "Shutsugeki", x = 0, z = 615, yaw = 0 },
	{ name = "HashiMukou", x = 0, z = 440, yaw = 0 },
	{ name = "Funatsuki", x = 585, z = 515, yaw = 0 },
	{ name = "Yamamichi", x = 415, z = 300, yaw = 0 },
	{ name = "Touge", x = 576, z = 170, yaw = 180 },
	{ name = "NakaYaei", x = 0, z = 16, yaw = 0 },
	{ name = "NishiYaei", x = -230, z = 16, yaw = 0 },
	{ name = "HigashiYaei", x = 230, z = 16, yaw = 0 },
	{ name = "OkuKaraMinami", x = 0, z = -620, yaw = 180 },
}
Koga2Chikei.MIRU_HABA = 45
Koga2Chikei.MIRU_KYORI = { chikai = 450, yomikomi = 1000 }

----------------------------------------------------------------------------------------------------------------------
-- 計算（共通の器 YamaChikei に、この表を設定として渡す。山の形・材質・木の種類の関数は下で入れる）

local U = YamaChikei.new(Koga2Chikei :: any)
local nameraka, mine = Hayashi.nameraka, YamaChikei.mine

-- 落石の口の岩肌の、道の高さからの高さ（口から離れた所は 0）
local function rakusekiGuchiOf(x: number, z: number): number
	local g = Koga2Chikei.RAKUSEKI_GUCHI
	local dx, dz = math.abs(x - g.x), math.abs(z - g.z)
	if dz >= g.suso or dx >= g.kabe then
		return 0
	end
	local han = g.haba + math.max(dz - g.atsusa / 2, 0) * g.hirogari
	return g.takasa * nameraka(han, han + 9, dx) * (1 - nameraka(g.atsusa, g.suso, dz))
end

-- 関門の両脇の岩の高さ（岩の無い所は 0）
local function sekiOf(x: number, z: number): number
	local iwa = Koga2Chikei.SEKI_IWA
	local ue = 0
	for _, g in Koga2Chikei.SEKI do
		-- 門の線に沿う距離と、線からの距離
		local sou = if g.tate then z else x
		local yoko = math.abs(if g.tate then z - g.z else x - g.x)
		local hanare = math.abs(if g.tate then x - g.x else z - g.z)
		if hanare < iwa.atsusa[2] and sou > g.hajime and sou < g.owari then
			local iwaTakasa = iwa.takasa
				* nameraka(iwa.kuchi[1], iwa.kuchi[2], yoko)
				* (1 - nameraka(iwa.atsusa[1], iwa.atsusa[2], hanare))
				* (1 - nameraka(iwa.minami[1], iwa.minami[2], z))
			if iwaTakasa > 0 then
				ue = math.max(ue, g.soko + iwaTakasa)
			end
		end
	end
	return ue
end

-- 川沿いの道の先を塞ぐ崖の、岸からの高さ（崖の無い所は 0）
local function gakeOf(x: number, z: number): number
	local g = Koga2Chikei.GAKE
	local dx = math.abs(x - g.x)
	if dx >= g.haba[2] or z <= g.kita[1] or z >= g.minami[2] then
		return 0
	end
	return g.takasa
		* (0.9 + 0.2 * math.noise(x / 23, z / 23, 52.4))
		* (1 - nameraka(g.haba[1], g.haba[2], dx))
		* nameraka(g.kita[1], g.kita[2], z)
		* (1 - nameraka(g.minami[1], g.minami[2], z))
end

-- 器の高さの図へ、落石の口・関門の岩・船の着く岸を足す（器のほかの関数も、この図を読む）
local moto = U.takasaOf
U.takasaOf = function(k: number): (x: number, z: number) -> (number, number?)
	local takasa = moto(k)
	return function(x: number, z: number): (number, number?)
		local h, mizu = takasa(x, z)
		local iwa = rakusekiGuchiOf(x, z)
		if iwa > 0 then
			-- 谷の崖が道より高く立っている所は、崖のまま
			h = math.max(h, (takasa(Koga2Chikei.RAKUSEKI_GUCHI.x, z)) + iwa)
		end
		local seki = sekiOf(x, z)
		if seki > 0 then
			h = math.max(h, seki)
		end
		local gake = gakeOf(x, z)
		if gake > 0 then
			h = math.max(h, Koga2Chikei.HEIYA + gake)
		end
		local hama = Koga2Chikei.HAMA
		local hidari = if z >= hama.mizuZ then hama.mizuX0 else hama.x0
		local migi = if z >= hama.mizuZ then hama.mizuX1 else hama.x1
		local soto = math.max(hidari - x, x - migi, 0)
		if z > hama.z0 and z < hama.z1 + 8 and soto < hama.hashi then
			local shita = Koga2Chikei.HEIYA - Koga2Chikei.SAWA.fukasa * nameraka(hama.z0, hama.z1, z)
			h += (shita - h) * (1 - nameraka(0, hama.hashi, soto))
		end
		return h, mizu
	end
end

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
-- 山

-- 日を隠さない高さの上限（床の上の面から。HI の扇。どこからも北に無い所は math.huge）
function Koga2Chikei.hiUe(x: number, z: number): number
	local hi = Koga2Chikei.HI
	local ue = math.huge
	for _, p in hi.MIRU do
		local dz = p.z - z
		if dz > 0 then
			local dx = x - p.x
			local muki = math.deg(math.atan2(dx, dz))
			local kaku = (p.gyokaku or hi.gyokaku)
				+ hi.hiraku * math.max(hi.nishi - muki, muki - (p.higashi or hi.higashi), 0)
			if kaku < 60 then
				local kyori = math.sqrt(dx * dx + dz * dz)
				ue = math.min(ue, Koga2Chikei.HEIYA + (p.me or hi.me) + kyori * math.tan(math.rad(kaku)))
			end
		end
	end
	return ue
end

-- 川のまわりの開け方。崖は、区画の中では川の見えない壁の線（配置の構成の kawa。z kita・minami）から atsusa で立ち上がり、岸に
-- 沿って谷の裏へ回れない。区画の外では、曲がる川の真ん中からの距離 kara〜made で立ち上がる
Koga2Chikei.KAWA_AKE = { kita = 526, minami = 594, atsusa = 15, kara = 22, made = 40 }
local function kawaAke(x: number, z: number): number
	local ake = Koga2Chikei.KAWA_AKE
	local soto = nameraka(610, 680, math.abs(x))
	local naka = if soto < 1 then nameraka(0, ake.atsusa, math.max(ake.kita - z, z - ake.minami)) else 0
	return naka + (nameraka(ake.kara, ake.made, U.sawaKyori(x, z)) - naka) * soto
end

-- 谷に挟まれた所（尾根）か。両端の谷と、橋向こうの陣から 1 列目へ・4 列目から敵の本陣への斜めの道の、内側
local function oneKa(ax: number, z: number): boolean
	if z >= 440 or z <= -620 then
		return false
	end
	local yoko = if z > 228 then 230 * (440 - z) / 212 elseif z < -408 then 230 * (z + 620) / 212 else 230
	return ax < yoko
end

-- 尾根の南と北の先を、道の間が狭くなりきる手前で断つ所（z。外の値で 0、内の値で 1）。くさび形の先を残すと、背を伝って登れる。
-- 南は地形を描く点の列（4 刻みの 2・6・10…）2 つで立てきる（間に点が入ると、低い東の尾根に跳んで乗れる段ができる）
Koga2Chikei.ONE_SAKI = { minami = { soto = 290, uchi = 286 }, kita = { soto = -486, uchi = -478 } }

function Koga2Chikei.yamaHaba(x: number, z: number): number
	local s, e = U.narasu(Koga2Chikei.DAN_BAIRITSU, x, z)
	if e <= Koga2Chikei.YAMA_KARA then
		return 0
	end
	-- 縁を大きなうねりでずらす
	local ax = math.abs(x + 46 * math.noise(x / 130, z / 88, 21.3))
	-- 峰と鞍（大きな波。頂が平らな台にならない）
	local mineKura = 0.84 + 0.42 * math.noise(x / 78, z / 78, 26.2)
	local a
	local saki, deiri = 1, 13
	if z > 560 then
		-- 甲賀の岸の両脇と背（甲賀の山の裾）。橋の南は広く開ける
		a = 66 * mineKura
		saki = nameraka(142, 166, ax)
	elseif oneKa(math.abs(x), z) then
		-- 谷を隔てる尾根。西は切り立って高く、東は日の線（hiUe）の下
		local minami, kita = Koga2Chikei.ONE_SAKI.minami, Koga2Chikei.ONE_SAKI.kita
		a = 62 * mineKura
		saki = (1 - nameraka(minami.uchi, minami.soto, z)) * nameraka(kita.soto, kita.uchi, z)
		-- 先の細い所は、出入りさせると低い背だけが残る
		deiri *= nameraka(10, 70, math.min(minami.uchi - z, z - kita.uchi))
	else
		-- 西の谷の西・東の谷の東・敵の本陣の背。外へ行くほど高い。退き道の山道のまわりは、狭い尾根が切り立つ高さにとどめる
		local yamamichi = if x > 0 then nameraka(-10, 90, z) else 0
		a = (88 + 74 * nameraka(320, 480, ax)) * (1 - yamamichi) + 66 * yamamichi
		a *= mineKura
	end
	-- 日を隠さない（山肌のうねりの分も引く）。上限いっぱいの平らな面にせず、下へ波打たせる
	local ue = math.max(Koga2Chikei.hiUe(x, z) - s - 1, 0)
	a = math.min(a, ue * (0.9 + 0.2 * math.noise(x / 36, z / 36, 27.6)), ue)
	-- 崖の足もとを出入りさせる（道に沿った、まっすぐな壁に見えない）。落石の口のまわりは出入りさせない
	local guchi = Koga2Chikei.RAKUSEKI_GUCHI
	local ireru = deiri
		* nameraka(-0.05, 0.4, math.noise(x / 34, z / 34, 28.4))
		* nameraka(60, 90, math.sqrt((x - guchi.x) ^ 2 + (z - guchi.z) ^ 2))
	if ireru > 0 then
		saki = math.min(saki, nameraka(Koga2Chikei.YAMA_KARA + ireru - 5, Koga2Chikei.YAMA_KARA + ireru + 3, e))
	end
	return a * saki * kawaAke(x, z)
end

----------------------------------------------------------------------------------------------------------------------
-- 区画の外の山並み

-- 北（敵の本陣の背。日の沈む所は低い丘で、西と東は高い）。d は縁からの距離
local function kitaOf(x: number, d: number): number
	local c = 300 + 30 * math.noise(x / 250, 31.7, 0.6)
	local a = 190 + 60 * math.noise(x / 170, 32.9, 0.6)
	return math.max(a * mine(d, c, 290), 0.06 * d)
end

-- 東西の 2 層
local function yokoOf(muki: string, along: number, d: number): number
	local tane = if muki == "W" then 42.3 else 44.5
	local c1 = 150 + 25 * math.noise(along / 220, tane, 0.6)
	local a1 = 180 + 50 * math.noise(along / 150, tane + 1.1, 0.6)
	local c2 = 410 + 35 * math.noise(along / 260, tane + 2.2, 0.6)
	local a2 = 260 + 70 * math.noise(along / 190, tane + 3.3, 0.6)
	return math.max(a1 * mine(d, c1, 210), a2 * mine(d, c2, 250), 0.1 * d)
end

-- 南（甲賀の山。描く範囲が 224 しか無いので 1 層）
local function minamiOf(x: number, d: number): number
	local c = 145 + 18 * math.noise(x / 230, 37.7, 0.6)
	local a = 165 + 50 * math.noise(x / 160, 38.8, 0.6)
	return math.max(a * mine(d, c, 145), 0.1 * d)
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
	-- 日を隠さない（足されるうねりの分も引き、下へ波打たせる）
	local ue = math.max(Koga2Chikei.hiUe(x, z) - 5, 0)
	h = math.min(h, ue * (0.82 + 0.36 * math.noise(x / 90, z / 90, 96.7)), ue)
	return h * kawaAke(x, z)
end

----------------------------------------------------------------------------------------------------------------------
-- 材質（Chikei.IRO の表の名前。色はどの区画も同じ）

function Koga2Chikei.zairyo(x: number, z: number, h: number, katamuki: number, _mizu: number?): string
	local sawa, hama = Koga2Chikei.SAWA, Koga2Chikei.HAMA
	local ds = U.sawaKyori(x, z)
	-- 船の着く岸は砂の浜
	if x > hama.x0 - 4 and x < hama.x1 + 4 and z > hama.z0 - 3 and z < hama.z1 + 8 then
		return if math.noise(x / 10, z / 10, 70.3) > 0.35 then "Mud" else "Sand"
	end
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
	local iwa = U.iwaOf(x, z, katamuki)
	if iwa then
		return iwa
	end
	if ds < sawa.kishi + 9 and math.noise(x / 12, z / 12, 73.7) > 0.12 then
		return "Sand"
	end
	-- 橋詰め（踏み固めた土）
	if math.abs(x) < 24 + 4 * math.noise(x / 9, z / 9, 74.7) and z > 480 and z < 640 then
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
	if math.abs(x) < 120 and z < -670 and math.noise(x / 13, z / 13, 79.3) > -0.1 then
		return "Ground"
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

-- 木の種類の決め方。谷の底には置かない。尾根の上と崖の際は松と紅葉をまばらに、外の高い山は杉と松。日の線に掛かる木は
-- 置かない（種類ごとのいちばん高い木で比べる）
function Koga2Chikei.erabu(x: number, z: number, d: number, roll: number): string?
	local kind: string? = nil
	if U.naka(x, z) then
		if z > 605 then
			kind = if roll < 0.12
				then "Matsu"
				elseif roll < 0.24 then "Sugi"
				elseif roll < 0.28 then "Take"
				elseif roll < 0.33 then "Momiji"
				else nil
		else
			-- 谷から見える、崖の上の縁を濃く
			local koi = 1 - 0.75 * nameraka(70, 130, d)
			if oneKa(math.abs(x), z) then
				kind = if roll < 0.24 then "Matsu" elseif roll < 0.48 then "Momiji" else nil
			else
				kind = if roll < 0.1 * koi
					then "Momiji"
					elseif roll < 0.22 * koi then "Matsu"
					elseif roll < 0.42 * koi then "Sugi"
					else nil
			end
		end
	else
		local hanZ = Koga2Chikei.KUKAKU.sizeZ / 2
		local cluster = 0.3 + 1.5 * nameraka(-0.15, 0.3, math.noise(x / 110, z / 110, 95.3))
		local usui = 1 - 0.8 * nameraka(200, 600, d)
		local muki = if z > hanZ then 1 elseif z < -hanZ then 0.35 else 0.7
		local koi = 0.3 * cluster * usui * muki
		kind = if roll < koi * 0.6 then "Sugi" elseif roll < koi then "Matsu" else nil
	end
	if kind and (U.takasa(x, z)) + Koga2Chikei.KI_OKISA[kind] > Koga2Chikei.hiUe(x, z) then
		return nil
	end
	return kind
end

return Koga2Chikei
