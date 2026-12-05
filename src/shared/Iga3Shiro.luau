--!strict
-- 伊賀3「甲賀の城 総攻め」（Iga3）の、甲賀の城の見た目の部品の並び（#240 の PM判断 2026-12-03 14:20・17:10、#283）。
-- Roblox に依存しない。伊賀2 の城の部品の表（Iga2ShinShiro.luau）と同じ仕組みで、登録簿（ShiroHyo.luau）からステージの
-- 定義の城の欄（Stages.luau の shiro = "Iga3Shiro"）で引く。組み立ては Iga2ShinShiroKumitate.luau（サーバーの
-- KukakuService.tsukuruShiro と、プレースへ置く道具 tools/place/iga3_kukaku.luau が同じ関数を呼ぶ）。
--
-- 部品の作り方と門の線の決まりは、共通の道具（Iga2ShinShiro.dogu）を使う。ここに持つのは、甲賀の城の置き方だけ
-- - 曲輪の地面: 門の線（同じ z に並ぶ門は 1 本）で仕切った帯ごとに、北から本丸（石畳）・二の丸（砂利）・三の丸（土）。
--   いちばん南の線より南（城の外）は、床の草のまま
-- - 道: つながりの線に沿う帯（門の口もくぐる）
-- - 城壁: 門のある壁の化粧。同じ線に並ぶ門（搦手門・大手門・水門）は、口の真ん中どうしの間で分けて 1 枚の壁に口が並ぶ
--   （Mon.hashiOf と同じ決まり。壁と扉は今までどおり MonService が置く）
-- - 櫓門: 門ごとに、口の両脇の袖と、扉の高さより上の櫓。口の中と扉の高さより下の口の上は空ける
-- - 隅櫓: 門の線が外周の壁に当たる東西の端（線 1 本に 2 つ）
-- - 外周の壁の化粧: 区画の縁の 4 辺
-- - 天守: 敵軍の本陣（本丸）の北東。拠点の範囲と道の外。遠くからも見せる（tooku）
--
-- 郭の南北の壁・堀・明かり・松（#283。伊賀2 の城と同じ道具で足す。伊賀2 に郭の壁と堀は無いので、壁は門の壁の化粧と同じ
-- 断面（D.kabeKesho）、堀は平たい水の板と低い岸の石で、ここで並べる）
-- - 郭の壁: 地図（docs/map/iga-3.md の「図」の郭）の東西の端に、南北に走る壁。本丸 x ±90・二の丸 x ±210・三の丸 x ±310。
--   南の端は自分の門の線（本丸門・二の丸門・外の門の線）の壁に突き当て、北は、三の丸が北の外周の壁まで、二の丸と本丸が
--   二の丸の北の壁（z -455。東西に 1 本。本丸の北の壁も兼ねる）まで。門のある壁と同じく見た目だけで、当たりは無い。
--   通れる範囲（拠点・道・足場）にはかからない
-- - 堀: 外の門の線の南（z 78〜104）に、三の丸の幅（x ±310）で東西に 1 本。床は平らなので掘らず、平たい水の板に低い岸の
--   石を回す。通れる範囲（門へ入る 3 本の道と足場）・サーバーが置く物・大火計地域の所は切って土橋にする（伊賀3 に大火計
--   地域は無くなったので、今の切れ目は門へ入る 3 本の道だけ。#342）
-- - 明かり: 門の両脇の篝火と石灯籠（D.monAkari）、道沿いの篝火・石灯籠・幟（D.michiAkari）。通路の中の小物なので細く低く、
--   道の中心から離す。サーバーが出撃のたびに置く物（兵器・櫓・罠の置物・出撃地点・ずれて出る将）の周りと大火計地域
--   （構成の sakeru）には置かない（伊賀3 の罠の置物と大火計地域は #342 で外した。表に戻せば、また空ける）。炎と明かりの数の上限は伊賀2 と同じ（AKARI_MAX・HONOO_MAX）。火事の炎と煙は無い
--   （攻められる前の城）
-- - 松: 通れる範囲の外の、塀から近い所（D.matsuNarabe）。天守・郭の壁・堀・櫓と、本陣から天守への見通しを避ける
--
-- 天守の見え方（#283。本陣から北を見て天守を見せる）
-- - 1 人で出た操作キャラは 1 番の出撃地点 (-18, 445) に立つ。そこと本陣の真ん中 (0, 445) から北を見ると、目の高さ 5 では、
--   本陣の北の柵の口（道の幅 40）と前線の陣の南北の口の間しか遠くが見えず、正面は大手門の櫓（上の端 44.7。距離 380）が
--   塞ぐ。大手門の櫓の東の端と前線の陣の北の柵（上の端 19。距離 222）の間を抜ける向き（北から東へ 6〜9 度）が、いちばん
--   低い所（仰角 3.6〜4.2 度）まで見える。前の版の天守（本丸の北西 (-110, -410)・高さ 73）は、1 番の出撃地点からは本陣の
--   柵の陰で全部隠れ、真ん中からも高さ 59 より上（最上重の屋根）しか見えなかった
-- - だから天守を本丸の北東 (114, -410) へ移し（東西を入れ替えて 4 だけ東。拠点・門は動かさない）、三段の高石垣（高さ 40）に
--   五重（上の端 115）を載せる。1 番・2 番の出撃地点と真ん中から、高さ 50〜69 より上（三重目から上と鯱。約 46 スタッド分）が
--   見える。3 番の出撃地点からは一部、4 番からは本陣の柵の陰で見えない（検査 Iga3Shiro.spec.luau が、部品の並びと道の障壁の
--   壁の高さから見通しを計算して固定する）
--
-- 灰箱の寸法と道筋を変えない（伊賀2 の表と同じ決まり）
-- - 床は平らなまま。拠点・つながり・門の位置は配置の構成（Haichi.luau の Iga3 の shikenMejirushi）から読み、ここには持たない
-- - 全部品が見た目だけ（組む側が Anchored にし、CanCollide・CanTouch・CanQuery を切る）。当たりは、サーバーが置く床・外周の
--   壁・門の壁と扉・道の障壁が受け持つ
-- - 門の口と道の上には、扉の高さより下に物を置かない。拠点の範囲の中には、平たい物（地面・道）のほか何も置かない
-- - 大きい物（天守・隅櫓・郭の壁・堀の岸・松）は、道の障壁の通れる範囲（拠点・道・足場。兵器と罠の置物の足場を含む）の外
-- - 家・物見櫓・木戸は無い
--
-- 並びが読む物（#283）。拠点・つながり・門のほかに、サーバーが出撃のたびに置く物の場所も読む: 兵器と櫓（Heiki.luau）・
-- 罠の置物（Wana.luau）・ずれて出る将（配置の deruZure。3 つとも Okiba.luau の一覧）・出撃地点・大火計地域。これらを
-- 動かすと、堀の切れ目・道沿いの明かり・松の場所と部品の数が変わる。サーバーは置いてある城の版を照らさないので、動かしたら
-- 版（VERSION）を上げ、検査の数と docs/map/iga-3.md を直して、プレースへ置き直す

local Heiki = require("./Heiki")
local Iga2ShinShiro = require("./Iga2ShinShiro")
local Mon = require("./Mon")
local Okiba = require("./Okiba")
local OkimonoMitame = require("./OkimonoMitame")

local D = Iga2ShinShiro.dogu
local IRO = D.IRO

local Iga3Shiro = {}

Iga3Shiro.VERSION = "2026-12-05.5"
Iga3Shiro.STAGE = "Iga3"
Iga3Shiro.FOLDER = "Shiro"
Iga3Shiro.MARK = "Iga3Shiro"
-- 部品の数の上限（今は 1372。前は 1299。骨組み 752 から、天守 +16・郭の壁 48・堀 20・門の両脇と道沿いの明かり 303・松 160。
-- 版 2026-12-05.2 で、投石機を竹林の北の口の先へ動かし、置物の周りを空ける幅を模型の広がりに合わせたので、搦手門へ
-- 向かう道の石灯籠が 1 つ減った。版 2026-12-05.3 は、櫓 2 つを門の脇の壁の上へ動かした分（部品の数は同じ。櫓の周りの
-- 空けの場所が変わる）。#311。版 2026-12-05.4 は、古い罠と大火計地域を外した分（#342。罠の置物の足場と大火計地域の空けが
-- 無くなり、大手門と二の丸門の南に篝火、道沿いに明かりが増えて 1358。大手門の前の堀の切れ目は道の幅だけになった）。
-- 版 2026-12-05.5 は、奥曲輪の 3 拠点と道を足し、大手曲輪を南へ 15 寄せた分（#340。道の帯 18 → 25、道沿いの明かりと松の
-- 場所が変わって 1372。大手門の北の石灯籠は、大手曲輪の範囲が門の線から 15 になって置けなくなった）
Iga3Shiro.BUHIN_MAX = 2000
-- 明かり（PointLight）と炎の数の上限は、伊賀2 の表と同じ値（#283）。割り当ては下の HONOO_WARIATE・AKARI_WARIATE
Iga3Shiro.AKARI_MAX = Iga2ShinShiro.AKARI_MAX
Iga3Shiro.HONOO_MAX = Iga2ShinShiro.HONOO_MAX
-- 門の壁（Config.luau の Mon 節）と、平たい物の厚み（伊賀2 の表と同じ値）
Iga3Shiro.KABE_TAKASA = Iga2ShinShiro.KABE_TAKASA
Iga3Shiro.KABE_ATSUSA = Iga2ShinShiro.KABE_ATSUSA
Iga3Shiro.HIRATAI = Iga2ShinShiro.HIRATAI
-- 天守の台の一辺と、敵軍の本陣の範囲の角（北東）から天守の中心までの、東と北への距離
Iga3Shiro.TENSHU_HABA = 66
Iga3Shiro.TENSHU_HIGASHI = 69
Iga3Shiro.TENSHU_KITA = 10
-- 郭の南北の壁の x（東西に対称。地図の図の郭の端。図の x − 400）。北から数えた門の線の順（本丸門の線・二の丸門の線・
-- 外の門の線）で、その線の壁から北へ延びる。kita は北の端: Kabe は二の丸の北の壁に突き当たる、Kado は二の丸の北の壁の
-- 端を受ける角、Soto は北の外周の壁まで
Iga3Shiro.KURUWA = {
	{ name = "Honmaru", x = 90, kita = "Kabe" },
	{ name = "Ninomaru", x = 210, kita = "Kado" },
	{ name = "Sannomaru", x = 310, kita = "Soto" },
}
-- 二の丸の北の壁の z（図の y 45 − 500。本丸の北の壁も兼ねる。図の本丸の北は y 55）
Iga3Shiro.KURUWA_KITA = -455
-- 堀。外の門の線から堀の北の岸までの距離と、堀の幅（図の y 578〜604 − 500 = z 78〜104。外の門の線は z 65）。東西は
-- 三の丸の壁の x まで
Iga3Shiro.HORI_TEMAE = 13
Iga3Shiro.HORI_HABA = 26
-- 堀の岸の石の幅と高さ、水の板の上の面の高さ、堀を置く区間の長さの下限
Iga3Shiro.HORI_KISHI = 2.2
Iga3Shiro.HORI_KISHI_TAKASA = 1.4
Iga3Shiro.HORI_MIZU_UE = 0.1
Iga3Shiro.HORI_MIN = 12
-- 松の本数の上限
Iga3Shiro.MATSU_MAX = 40
-- 本陣から天守への見通し（出撃地点の並びから天守の体まで）を空ける帯の、片側の余裕と、区切る長さ
Iga3Shiro.MITOSHI_YOYU = 4
Iga3Shiro.MITOSHI_KIZAMI = 20
-- サーバーが出撃のたびに置く物の周りの、小物と松を置かない半分の幅（兵器・櫓・そのほか）。兵器と櫓は、この値と、模型の
-- 広がり（残骸を含む。OkimonoMitame.hankeiOf を切り上げた値。投石機 13・衝車 12・火矢台 8・井楼 16・壁の上の櫓 8。6 段の
-- 兵器は #344 で井楼から衝車に替えて 16 → 12。城の部品の並びは変わらなかったので、版は上げていない）の
-- 大きい方（#311。前は決め打ちの 10 と 8 で、井楼の残骸と投石機の腕がはみ出した。sakeruOf）。櫓は門の線の壁の上に載るので、
-- 足もとには壁の化粧がある（空けるのは小物と松だけ）
Iga3Shiro.SAKERU_HEIKI = 10
Iga3Shiro.SAKERU_YAGURA = 8
Iga3Shiro.SAKERU_HOKA = 6

-- 見た目の種類 mitame の置物の周りを空ける半分の幅（下限 saitei と、模型の広がりの大きい方）
function Iga3Shiro.sakeruOf(mitame: string, saitei: number): number
	return math.max(saitei, math.ceil(OkimonoMitame.hankeiOf(mitame)))
end

-- 炎（門の両脇と道沿いの篝火）と、炎のほかの明かり（道沿いの石灯籠）の数の割り当て。合わせて HONOO_MAX・AKARI_MAX の内
local HONOO_WARIATE: { [string]: number } = { Mon = 10, Michi = 12 }
local AKARI_WARIATE: { [string]: number } = { Toro = 20 }
-- 堀の水
local MIZU = { 44, 74, 88 }

export type Buhin = Iga2ShinShiro.Buhin
export type Kosei = Iga2ShinShiro.Kosei

-- 部品の水平の箱・高さ・数（伊賀2 の表と同じ数え方）
Iga3Shiro.hakoOf = Iga2ShinShiro.hakoOf
Iga3Shiro.takasaOf = Iga2ShinShiro.takasaOf
Iga3Shiro.kazuOf = Iga2ShinShiro.kazuOf
Iga3Shiro.shuruiOf = Iga2ShinShiro.shuruiOf

-- 曲輪の地面。北の外周の壁からいちばん北の門の線までが本丸、その南の帯が二の丸、その南が三の丸
local OBI = {
	{ name = "Honmaru", color = IRO.ISHIDATAMI, material = "Cobblestone" },
	{ name = "Ninomaru", color = IRO.JARI, material = "Pebble" },
	{ name = "Sannomaru", color = IRO.TSUCHI, material = "Ground" },
}

local function jimen(k: Iga2ShinShiro.Kumi)
	local kosei = k.kosei
	local atsusa = Iga3Shiro.KABE_ATSUSA
	local sen = Mon.senOf(k.monList :: any)
	-- 帯の北の端（壁の内の面）。初めは北の外周の壁、次からは 1 つ北の門の線の壁
	local kita = -kosei.kukakuSizeZ / 2 + atsusa
	for index, item in OBI do
		local minami = sen[index]
		if not minami then
			break
		end
		local hashi = minami.z - atsusa / 2
		if hashi - kita > 1 then
			D.oku(
				k,
				"Jimen",
				item.name,
				0,
				D.JIMEN_UE - 0.1,
				(kita + hashi) / 2,
				kosei.kukakuSizeX - 2 * atsusa,
				0.2,
				hashi - kita,
				item.color,
				item.material
			)
		end
		kita = minami.z + atsusa / 2
	end
end

-- 城壁（門の壁の化粧・櫓門・隅櫓）と外周の壁の化粧。壁の受け持ちと隅櫓の端は、共通の門の線の決まり（D.monKabe・D.sumiMukiOf）
local function jouheki(k: Iga2ShinShiro.Kumi)
	local hanX = k.kosei.kukakuSizeX / 2
	local sumiBango = 0
	-- 北の線から、線の中は西の門から順（同じ線の門の順を、並べ替えの都合に任せない）
	for _, sen in Mon.senOf(k.monList :: any) do
		for _, mon in sen.mon do
			D.monKabe(k, mon, {})
			-- 櫓門。口の両脇の袖と、扉の高さより上の櫓
			local w = D.wakuOf(k, `Yaguramon{mon.id}`, mon.x, mon.z, 0)
			D.monSode(w, mon.haba / 2)
			D.monYagura(w, mon.haba, Iga3Shiro.KABE_TAKASA, false)
			-- 扉の両脇の篝火（攻め寄せる側）と、向こう側の石灯籠（#283）。大火計地域にかかる側は置かない（前は大手門と
			-- 二の丸門の南。地域を外した今は 5 つの門とも置く。#342）
			D.monAkari(k, mon)
			for _, muki in D.sumiMukiOf(k, mon) do
				sumiBango += 1
				local group = `Sumiyagura{mon.id}{if muki < 0 then "Nishi" else "Higashi"}`
				local mune = if sumiBango % 2 == 0 then 0 else 90
				D.sumiyagura(D.wakuOf(k, group, muki * (hanX - D.SUMI_OKU), mon.z, 0), false, false, mune)
			end
		end
	end
	D.sotoKabeMeguri(k)
end

-- 天守（三段の高石垣の台と五重。各重に腰板・窓・裳階の屋根、一番上に反りのある屋根と鯱。上の端 115）。遠くからも見せる
-- （tooku）。台は一辺 TENSHU_HABA から段ごとに hiki だけ細くなる。高さは、本陣から見て、手前の柵と門の櫓の上に三重目から上が
-- 出るように決めた（頭の「天守の見え方」。台の高さ 40 + 一重 14.7 + 二重 13.7 = 68.4 から三重目）
local TENSHU_DAI = {
	{ hiki = 0, takasa = 16, color = IRO.ISHI_KOI, material = "Cobblestone" },
	{ hiki = 6, takasa = 13, color = IRO.ISHI_KOI, material = "Cobblestone" },
	{ hiki = 12, takasa = 11, color = IRO.ISHI, material = "Slate" },
}
local TENSHU_KAI = {
	{ haba = 42, takasa = 14 },
	{ haba = 35, takasa = 13 },
	{ haba = 28, takasa = 12 },
	{ haba = 21, takasa = 11 },
	{ haba = 15, takasa = 10 },
}
-- 一番上の屋根の、軒から棟までの高さ
local TENSHU_YANE = 9

local function tenshu(k: Iga2ShinShiro.Kumi, tx: number, tz: number)
	local w = D.wakuOf(k, "Tenshu", tx, tz, 0, true)
	local y = 0
	for dan, item in TENSHU_DAI do
		local hb = Iga3Shiro.TENSHU_HABA - item.hiki
		D.hako(w, `Ishigaki{dan}`, 0, y, 0, hb, item.takasa, hb, item.color, item.material)
		y += item.takasa
	end
	for kai, item in TENSHU_KAI do
		local hb, tk = item.haba, item.takasa
		D.hako(w, `Kai{kai}`, 0, y, 0, hb, tk, hb, IRO.SHIKKUI, "Plaster")
		D.hako(w, `Kai{kai}Koshi`, 0, y, 0, hb + 0.5, tk * 0.4, hb + 0.5, IRO.KI_KOI, "WoodPlanks")
		D.mado(w, `Kai{kai}Mado`, hb / 2, y + tk * 0.55, hb * 0.5, 2.4, IRO.MADO, "SmoothPlastic")
		y += tk
		local soto = hb + 8
		D.hako(w, `Kai{kai}Noki`, 0, y, 0, soto, 0.7, soto, IRO.KAWARA, "Slate")
		D.sumiSori(w, `Kai{kai}Sori`, 0, y, 0, soto, soto, IRO.KAWARA, "Slate")
		local tsugi = TENSHU_KAI[kai + 1]
		if tsugi then
			D.koshiyane(w, `Kai{kai}Yane`, 0, y + 0.7, 0, soto, soto, tsugi.haba, tsugi.haba, 4, IRO.KAWARA, "Slate")
			y += 0.7
		else
			-- 棟は東西（南の本陣から、鯱の載る棟が横に見える）
			D.yane(w, "Yane", 0, y + 0.7, 0, soto + 1, soto, TENSHU_YANE, 0, IRO.KAWARA, "Slate", {
				sori = true,
				oni = true,
				tsuma = IRO.SHIKKUI,
			})
			for _, muki in { -1, 1 } do
				D.hako(
					w,
					"Shachi",
					muki * (soto / 2 - 1),
					y + TENSHU_YANE + 0.6,
					0,
					1.2,
					2.6,
					1.8,
					IRO.KIN,
					"Metal",
					{ roll = -muki * 16 }
				)
			end
		end
	end
end

-- 敵軍の本陣（一番北の本陣）。無ければ nil
local function tekiHonjinOf(k: Iga2ShinShiro.Kumi): Iga2ShinShiro.Kyoten?
	local best: Iga2ShinShiro.Kyoten? = nil
	for _, id in k.ids do
		local item = k.kosei.kyoten[id]
		if k.kosei.honjin[id] and k.kosei.gun[id] == "Tekigun" and (not best or item.z < best.z) then
			best = item
		end
	end
	return best
end

-- 天守を、敵軍の本陣の範囲の北東の角から、東へ TENSHU_HIGASHI・北へ TENSHU_KITA の所に置く（範囲と、本陣へ入る道の外）。
-- 置いた中心を返す（敵軍の本陣が無ければ置かず nil）
local function tenshuOku(k: Iga2ShinShiro.Kumi): (number?, number?)
	local honjin = tekiHonjinOf(k)
	if not honjin then
		return nil, nil
	end
	local tx = honjin.x + honjin.sizeX / 2 + Iga3Shiro.TENSHU_HIGASHI
	local tz = honjin.z - honjin.sizeZ / 2 - Iga3Shiro.TENSHU_KITA
	tenshu(k, tx, tz)
	local han = Iga3Shiro.TENSHU_HABA / 2
	table.insert(k.sumi, { tx - han, tx + han, tz - han, tz + han })
	return tx, tz
end

-- 郭の南北の壁と、二の丸の北の壁（#283）。断面は門の壁の化粧と同じ（D.kabeKesho）。端は、突き当たる壁の真ん中まで延ばして
-- 相手の体の中へ隠す。天守の台にかかる所は切り、台の二段目へ 2 だけ食い込ませる（台が壁の角になる）
local function kuruwaKabe(k: Iga2ShinShiro.Kumi, tx: number?, tz: number?)
	local atsusa = Iga3Shiro.KABE_ATSUSA
	-- 壁の化粧の屋根の半分の幅
	local deru = (atsusa + 6.4) / 2
	local kita = Iga3Shiro.KURUWA_KITA
	local sen = Mon.senOf(k.monList :: any)
	local daiHan = (Iga3Shiro.TENSHU_HABA - TENSHU_DAI[2].hiki) / 2 - 2
	-- 壁の線（南北なら x、東西なら z）が天守の台を通るとき、線に沿って抜く区間
	local function nukiOf(sen1: number, chushin1: number?, chushin2: number?): { { number } }
		if chushin1 and chushin2 and math.abs(sen1 - chushin1) < daiHan then
			return { { chushin2 - daiHan, chushin2 + daiHan } }
		end
		return {}
	end
	local kitaHan = 0
	for index, item in Iga3Shiro.KURUWA do
		local minami = sen[index]
		if not minami then
			break
		end
		local z0 = kita
		if item.kita == "Soto" then
			z0 = -k.kosei.kukakuSizeZ / 2 + atsusa - 1
		elseif item.kita == "Kado" then
			z0 = kita - deru
		end
		if item.kita ~= "Soto" then
			kitaHan = math.max(kitaHan, item.x)
		end
		for _, muki in { -1, 1 } do
			local x = muki * item.x
			local group = `KabeKuruwa{item.name}{if muki < 0 then "Nishi" else "Higashi"}`
			for _, ku in D.kukanOf(z0, minami.z, nukiOf(x, tx, tz)) do
				D.kabeKesho(D.wakuOf(k, group, x, (ku[1] + ku[2]) / 2, 90), ku[2] - ku[1])
				table.insert(k.sumi, { x - deru, x + deru, ku[1], ku[2] })
			end
		end
	end
	if kitaHan > 0 then
		for _, ku in D.kukanOf(-kitaHan, kitaHan, nukiOf(kita, tz, tx)) do
			D.kabeKesho(D.wakuOf(k, "KabeKuruwaKita", (ku[1] + ku[2]) / 2, kita, 0), ku[2] - ku[1])
			table.insert(k.sumi, { ku[1], ku[2], kita - deru, kita + deru })
		end
	end
end

-- 堀（#283）。外の門の線の南に、三の丸の壁の x まで東西に 1 本。平たい水の板に、低い岸の石を回す。x を 1 ずつ見て、岸まで
-- 含めた帯のどこかが通れる範囲の縁から D.OOKII_YOYU より近い所と、サーバーが置く物の周り・大火計地域（構成の sakeru）に
-- かかる所は切る（門へ入る道は土橋で渡る）。短い切れ端（HORI_MIN 未満）は置かない
local function hori(k: Iga2ShinShiro.Kumi)
	local sen = Mon.senOf(k.monList :: any)
	local soto = sen[#sen]
	local hashi = Iga3Shiro.KURUWA[#Iga3Shiro.KURUWA].x
	if not soto then
		return
	end
	local kishi, takasa = Iga3Shiro.HORI_KISHI, Iga3Shiro.HORI_KISHI_TAKASA
	local z0 = soto.z + Iga3Shiro.HORI_TEMAE
	local z1 = z0 + Iga3Shiro.HORI_HABA
	local function okeru(x: number): boolean
		local z = z0 - kishi
		while z < z1 + kishi + 1 do
			if D.tsuroKyori(k, x, math.min(z, z1 + kishi)) < D.OOKII_YOYU then
				return false
			end
			z += 1
		end
		for _, s in k.kosei.sakeru or {} do
			if x > s[1] - 1 and x < s[2] + 1 and z0 - kishi < s[4] and z1 + kishi > s[3] then
				return false
			end
		end
		return true
	end
	local kukan: { { number } } = {}
	local hajime: number? = nil
	for x = -hashi, hashi + 1 do
		local ok = x <= hashi and okeru(x)
		if ok and not hajime then
			hajime = x
		elseif not ok and hajime then
			if x - 1 - hajime >= Iga3Shiro.HORI_MIN then
				table.insert(kukan, { hajime, x - 1 })
			end
			hajime = nil
		end
	end
	local haba = z1 - z0
	for index, ku in kukan do
		local nagasa = ku[2] - ku[1]
		local w = D.wakuOf(k, `Hori{index}`, (ku[1] + ku[2]) / 2, (z0 + z1) / 2, 0)
		-- 水の板。上の面を床から HORI_MIZU_UE にして、残りを床の下へ沈める（地面の色の板と同じ作り）
		D.oku(k, w.group, "Mizu", w.x, Iga3Shiro.HORI_MIZU_UE - 0.1, w.z, nagasa - 2 * kishi, 0.2, haba, MIZU, "Glass")
		for _, muki in { -1, 1 } do
			-- 南北の岸（区間の端から端まで）と、区間の東西の端の岸（土橋の際）
			D.hako(w, "Kishi", 0, 0, muki * (haba + kishi) / 2, nagasa, takasa, kishi, IRO.ISHI_KOI, "Cobblestone")
			D.hako(w, "KishiHashi", muki * (nagasa - kishi) / 2, 0, 0, kishi, takasa, haba, IRO.ISHI_KOI, "Cobblestone")
		end
		table.insert(k.sumi, { ku[1], ku[2], z0 - kishi, z1 + kishi })
	end
end

-- 本陣から天守への見通しの帯（出撃地点の並びから、天守の一重目の幅まで）を覆う四角の並び。道沿いの小物（幟は高さ 17 で、
-- 近くに立つと天守を隠す）と松を置かせない。帯は斜めなので、MITOSHI_KIZAMI ごとの軸に平行な箱で覆う
local function mitoshiOf(k: Iga2ShinShiro.Kumi, tx: number, tz: number): { { number } }
	local result: { { number } } = {}
	local shutsugeki = k.kosei.shutsugeki or {}
	if #shutsugeki == 0 then
		return result
	end
	local x0, x1, z = math.huge, -math.huge, 0
	for _, chiten in shutsugeki do
		x0, x1 = math.min(x0, chiten.x), math.max(x1, chiten.x)
		z += chiten.z / #shutsugeki
	end
	local han = TENSHU_KAI[1].haba / 2
	local yoyu = Iga3Shiro.MITOSHI_YOYU
	local n = math.max(1, math.ceil(math.abs(z - tz) / Iga3Shiro.MITOSHI_KIZAMI))
	for index = 1, n do
		local ta, tb = (index - 1) / n, index / n
		local a0, a1 = x0 + (tx - han - x0) * ta, x1 + (tx + han - x1) * ta
		local b0, b1 = x0 + (tx - han - x0) * tb, x1 + (tx + han - x1) * tb
		local za, zb = z + (tz - z) * ta, z + (tz - z) * tb
		table.insert(result, { math.min(a0, b0) - yoyu, math.max(a1, b1) + yoyu, math.min(za, zb), math.max(za, zb) })
	end
	return result
end

-- 部品の並びを組む（Roblox に依存しない。同じ構成からは同じ並びを返す。乱数は決め打ち）
function Iga3Shiro.buhinOf(kosei: Kosei): { Buhin }
	-- 小物を置かない四角は、途中で見通しの帯を足すので、構成の写しに持つ（渡された構成は書き換えない）
	local yomu = table.clone(kosei)
	local sakeru = table.clone(kosei.sakeru or {})
	yomu.sakeru = sakeru
	local k = D.kumiOf(yomu, 240)
	k.honoo, k.akari = table.clone(HONOO_WARIATE), table.clone(AKARI_WARIATE)
	-- 兵器・罠の置物・ずれて出る将へ寄る足場と通路（道の障壁が拠点と道に足す四角）にも、小物を置かない
	for _, shikaku in k.hani.shikaku do
		if shikaku.kind == "Ashiba" or shikaku.kind == "Tsuro" then
			local hx = math.abs(shikaku.ux) * shikaku.hu + math.abs(shikaku.uz) * shikaku.hv
			local hz = math.abs(shikaku.uz) * shikaku.hu + math.abs(shikaku.ux) * shikaku.hv
			table.insert(sakeru, { shikaku.x - hx, shikaku.x + hx, shikaku.z - hz, shikaku.z + hz })
		end
	end
	jimen(k)
	for _, suji in k.suji do
		D.michiOku(k, suji)
	end
	jouheki(k)
	local tx, tz = tenshuOku(k)
	kuruwaKabe(k, tx, tz)
	hori(k)
	-- 道沿いの明かりと松は、サーバーが置く物の周り・大火計地域に加えて、本陣から天守への見通しも避ける（門の両脇の明かりと
	-- 堀は見通しを塞がない高さなので、帯を足す前に置いてある）
	if tx and tz then
		for _, hako in mitoshiOf(k, tx, tz) do
			table.insert(sakeru, hako)
		end
	end
	D.michiAkari(k)
	for _, hako in sakeru do
		table.insert(k.sumi, hako)
	end
	D.matsuNarabe(k, Iga3Shiro.MATSU_MAX)
	return k.list
end

-- 配置の構成（Haichi.luau の定義）から、読む形を作る。サーバーが置く物の場所（Okiba.luau。道の障壁の足場になる）と、
-- 小物と松を置かない四角（兵器・櫓・罠の置物・ずれて出る将・出撃地点の周りと、大火計地域）を足す
function Iga3Shiro.koseiOf(haichi: any): Kosei?
	local kosei = D.koseiOf(haichi)
	if not kosei then
		return nil
	end
	local mejirushi = haichi.shikenMejirushi
	local stageId: string = haichi.stageId
	local okimono = Okiba.resolve(Okiba.listOf(stageId), { x = 0, z = 0 }, function(ref: string): Okiba.Point?
		local item = mejirushi.kyoten[ref]
		return if item then { x = item.x, z = item.z } else nil
	end, function(ref: string): Okiba.Point?
		for _, chiiki in mejirushi.daikakeiChiiki or {} do
			if chiiki.id == ref then
				return { x = chiiki.x, z = chiiki.z }
			end
		end
		return nil
	end)
	kosei.okimono = okimono
	local sakeru: { { number } } = {}
	local function mawari(x: number, z: number, han: number)
		table.insert(sakeru, { x - han, x + han, z - han, z + han })
	end
	for _, chiten in okimono do
		mawari(chiten.x, chiten.z, Iga3Shiro.SAKERU_HOKA)
	end
	for _, teigi in Heiki.listOf(stageId) do
		mawari(teigi.x, teigi.z, Iga3Shiro.sakeruOf(teigi.mitame, Iga3Shiro.SAKERU_HEIKI))
	end
	for _, yagura in Heiki.yaguraListOf(stageId) do
		mawari(yagura.x, yagura.z, Iga3Shiro.sakeruOf(yagura.mitame, Iga3Shiro.SAKERU_YAGURA))
	end
	for _, chiten in mejirushi.shutsugekiChiten or {} do
		mawari(chiten.x, chiten.z, Iga3Shiro.SAKERU_HOKA)
	end
	for _, chiiki in mejirushi.daikakeiChiiki or {} do
		table.insert(sakeru, {
			chiiki.x - chiiki.sizeX / 2,
			chiiki.x + chiiki.sizeX / 2,
			chiiki.z - chiiki.sizeZ / 2,
			chiiki.z + chiiki.sizeZ / 2,
		})
	end
	kosei.sakeru = sakeru
	return kosei
end

return Iga3Shiro
