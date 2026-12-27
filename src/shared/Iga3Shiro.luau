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
-- 拠点の陣の飾り（#351。本人 2026-12-05「伊賀1にあったような家紋とか幕とか欲しいね。味方拠点は味方拠点の。敵拠点は
-- 敵拠点の」。下の jin）
-- - 拠点 14 すべての柵の内の面のすぐ内（拠点の範囲の縁と柵の間の 2 と、範囲の縁から内へ 2 まで）に、陣幕・幟・小さな旗。
--   光らない（炎・明かりを足さない）
-- - 紋は伊賀1 の景色と同じ作り: 白い紋の画像を、布の前の見えない薄い正方形の板に Decal で貼る（板 1 枚の表と裏。
--   小さな旗だけは、正方形の布に直に貼る）
-- - 通常拠点 12 の布と紋の板は、部品の欄 kyotenIro（拠点 ID）を持ち、紋の面（mon）は空で置く。組む側
--   （Iga2ShinShiroKumitate.luau）が伊賀1 と同じ印（タグ KyotenIro と Attribute の Kyoten）を付け、出撃している間、
--   KyotenService が今の所属の軍の色に塗り、紋の面を今の所属の軍の紋（Kamon.luau の表）に張り替える
-- - 本陣 2 つの布は、クランの色と紋で置いて替えない（印を付けない）。連合の本陣は伊賀と風魔の紋を交互に並べた陣幕・大幟と
--   陣太鼓、本丸は甲賀の紋の陣幕と大幟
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
--   （範囲の縁から 2 までは、陣の飾りと本丸門の袖がかかる）
-- - 大きい物（天守・隅櫓・郭の壁・堀の岸・松）は、道の障壁の通れる範囲（拠点・道・足場。兵器と罠の置物の足場を含む）の外
-- - 拠点の中の物は、柵の内の面に沿う陣の飾り（#351）と道具（#347）だけ。家・物見櫓は通れる範囲の外、木戸は曲輪の口
--
-- 陣・道・曲輪・本丸の小物（#347。並べるのは Iga3Komono.luau。下の buhinOf が、陣の飾りの後に呼んで後ろへ足す）
-- - 拠点の柵の内と道の端の道具（床几・置き盾・竹束・俵・荷車・槍立て・井戸・逆茂木など）、通れる範囲の外の屋敷・長屋・蔵・
--   物見櫓・西の竹林の竹・東の沢の岩場と滝、曲輪の口の木戸、沢の流れ、櫓門の鯱と狭間
--
-- 罠の地域にかかる拠点の飾り（#373。並べるのは WanaKazari.luau。小物の後ろへ足す）。窮地の行（Dankai.luau の kyuchi）の見た目の
-- 種類から引き、おえんの糸の罠の奥曲輪の 3 拠点に蜘蛛の巣（透明な板に貼る画像）と糸。部品は WANA_KAZARI_YOSAN まで
--
-- 戦場に刺さった矢・刀・槍（#374。散らすのは共通の Sasarimono.chirasu。拠点の飾りの後ろへ足す）。濃さと予算は SASARI。塊ごとに
-- Model 1 つで、遠くでは粗い形（LevelOfDetail）
--
-- 模様の材質（#349。下の MOYO）。並べ終えた行に、材質と色と大きさで引いた MaterialVariant の名前（部品の欄
-- materialVariant）を付ける。行の順・位置・材質・色は変えない。MaterialVariant は MaterialService に、道具
-- tools/place/moyo.luau が置く（表は Moyo.luau。無ければ素の材質のまま見える）
--
-- 並びが読む物（#283）。拠点・つながり・門のほかに、サーバーが出撃のたびに置く物の場所も読む: 兵器と櫓（Heiki.luau）・
-- 罠の置物（Wana.luau）・ずれて出る将（配置の deruZure。3 つとも Okiba.luau の一覧）・出撃地点・大火計地域。これらを
-- 動かすと、堀の切れ目・道沿いの明かり・松の場所と部品の数が変わる。サーバーは置いてある城の版を照らさないので、動かしたら
-- 版（VERSION）を上げ、検査の数と docs/map/iga-3.md を直して、プレースへ置き直す

local Dankai = require("./Dankai")
local Haichi = require("./Haichi")
local Heiki = require("./Heiki")
local Iga2ShinShiro = require("./Iga2ShinShiro")
local Iga3Komono = require("./Iga3Komono")
local Mon = require("./Mon")
local Okiba = require("./Okiba")
local Sasarimono = require("./Sasarimono")
local OkimonoMitame = require("./OkimonoMitame")
local Wana = require("./Wana")
local WanaKazari = require("./WanaKazari")

local D = Iga2ShinShiro.dogu
local IRO = D.IRO

local Iga3Shiro = {}

Iga3Shiro.VERSION = "2026-12-16.1"
Iga3Shiro.STAGE = "Iga3"
Iga3Shiro.FOLDER = "Shiro"
Iga3Shiro.MARK = "Iga3Shiro"
-- 部品の数の上限（今は 3991。前は 3955。その前は 3576。その前は 1584。その前は 1372。その前は 1299。骨組み 752 から、天守 +16・郭の壁 48・堀 20・門の両脇と道沿いの明かり 303・松 160。
-- 版 2026-12-05.2 で、投石機を竹林の北の口の先へ動かし、置物の周りを空ける幅を模型の広がりに合わせたので、搦手門へ
-- 向かう道の石灯籠が 1 つ減った。版 2026-12-05.3 は、櫓 2 つを門の脇の壁の上へ動かした分（部品の数は同じ。櫓の周りの
-- 空けの場所が変わる）。#311。版 2026-12-05.4 は、古い罠と大火計地域を外した分（#342。罠の置物の足場と大火計地域の空けが
-- 無くなり、大手門と二の丸門の南に篝火、道沿いに明かりが増えて 1358。大手門の前の堀の切れ目は道の幅だけになった）。
-- 版 2026-12-05.5 は、奥曲輪の 3 拠点と道を足し、大手曲輪を南へ 15 寄せた分（#340。道の帯 18 → 25、道沿いの明かりと松の
-- 場所が変わって 1372。大手門の北の石灯籠は、大手曲輪の範囲が門の線から 15 になって置けなくなった）。
-- 版 2026-12-06.1 は、拠点 14 の陣の飾り（陣幕・幟・小さな旗・陣太鼓。#351）212 を並びの後ろへ足した分（前の 1372 の
-- 行の順と値は同じ）。
-- 版 2026-12-06.2 は、陣・道・曲輪・本丸の小物（#347。Iga3Komono.luau）を並びの後ろへ足した分（前の 1584 の行の順と値は
-- 同じ）。上限は #347 の本文の 4000。
-- 版 2026-12-06.3 は、行に模様の材質（#349。下の MOYO）を付けた分（行の順・数・位置・材質・色は同じ）
-- 版 2026-12-06.4 は、罠の地域にかかる拠点の飾り 87（#373。WanaKazari.luau）と戦場に刺さった矢・刀・槍 292（#374。
-- Sasarimono.luau）を並びの後ろへ足した分（前の 3576 の行の順と値は同じ。上限 4000 は変えない）
-- 版 2026-12-06.5 は、罠の地域の飾りの平たい網 3 枚を、拠点の床を覆う大きな板 1 枚（くり返しの巣の画像を重ねる）に替え、
-- 柵の巣と垂れ糸を増やした分（本人 2026-12-06「床につけるイメージでもっとべたべたにしよか」。飾り 87 → 123、部品 3991）
-- 版 2026-12-07.1 は、管狐の部隊（イズナの TekiBan4）の持ち場の中の櫓台の床の巣を外した分（本人 2026-12-07「いずなが
-- 出てくる拠点、蜘蛛の糸の床なくしとくか」「管狐が見にくいからさ」。WanaKazari.YUKA_NUKI_KARADA）。空いた 1 つは垂れ糸。
-- 飾り 123 → 124、部品 3991 → 3992
Iga3Shiro.BUHIN_MAX = 4000
-- 模様の材質（#349。表は Moyo.luau）。並べ終えた行を上から順に照らし、初めに合った行の MaterialVariant の名前を付ける。
-- material は行の材質、color は行の色（省くとその材質のどの色にも合う）、saitei は行のいちばん長い辺の下限（省くと 0。
-- 灯籠・道具・鬼瓦のような小さな物に、大きな模様の一部だけが載って汚く見えるのを避ける）。どれにも合わない行は素の材質のまま
Iga3Shiro.MOYO = {
	-- 石垣（門の壁・外周の壁・郭の壁の根の石垣、隅櫓と天守の台、堀の岸、建物の礎石と櫓門の石台）
	{ material = "Cobblestone", color = IRO.ISHI_KOI, saitei = 8, moyo = "Ishigaki" },
	{ material = "Slate", color = IRO.ISHI, saitei = 8, moyo = "IshigakiSlate" },
	-- 本丸の石畳
	{ material = "Cobblestone", color = IRO.ISHIDATAMI, moyo = "Ishidatami" },
	-- 瓦（屋根・軒・棟・海鼠壁。鬼瓦・軒の反りの小さな板・井戸の屋根には付けない）
	{ material = "Slate", color = IRO.KAWARA, saitei = 8, moyo = "Kawara" },
	-- 漆喰の壁
	{ material = "Plaster", moyo = "Shikkui" },
	-- 木の板（櫓門の扉・物見櫓・長屋・屋敷・道具の板。色はどれも行の色のまま）
	{ material = "WoodPlanks", moyo = "Ita" },
	-- 三の丸の土と道
	{ material = "Ground", moyo = "Tsuchi" },
	-- 二の丸の砂利
	{ material = "Pebble", moyo = "Jari" },
} :: { { material: string, color: { number }?, saitei: number?, moyo: string } }
-- 罠の地域にかかる拠点の飾り（#373。WanaKazari.luau。奥曲輪の 3 拠点のおえんの糸の蜘蛛の巣）の部品の数の上限（#373 の
-- PM判断 2026-12-06 13:45「90 以内」を、本人 2026-12-06「床につけるイメージでもっとべたべたにしよか」で広げた。城の上限 4000 の内）
Iga3Shiro.WANA_KAZARI_YOSAN = 126
-- 戦場に刺さった矢・刀・槍の濃さと予算（#374。散らすのは Sasarimono.chirasu。予算は #374 の PM判断「300 以内」）。深さは出撃地点の
-- 側から越えた門の線の数（城の外 0・三の丸と奥曲輪 1・二の丸 2・本丸 3）。michi は道の端の塊の間隔（0 は置かない）、monMae は
-- 門の前の塊の数、kabe は門の櫓に刺さった矢の塊の数。城の外の攻め手の道と門の前に厚く、三の丸・奥曲輪の道に中くらい、
-- 二の丸・本丸は門の前だけ
Iga3Shiro.SASARI = {
	yosan = 300,
	michi = { 32, 44, 0, 0 },
	monMae = { 4, 3, 2 },
	kabe = { 3, 2, 2 },
} :: Sasarimono.Hyo
-- 区画の床（草。並びの外で、置く道具 tools/place/iga3_kukaku.luau が作る）に付ける模様の材質の名前
Iga3Shiro.YUKA_MOYO = "Kusa"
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
-- 見通しの線の両端の高さ（出撃地点の目の高さと、天守の見せたい所のいちばん下。頭の「天守の見え方」の 50〜69 の低い方）。
-- 帯の中でも、上の端がこの線より低い物は天守を隠さない（#351。拠点の幟と小さな旗が使う。道沿いの小物と松は帯の全部を避ける）
Iga3Shiro.MITOSHI_ME = 5
Iga3Shiro.MITOSHI_SHITA = 50
-- サーバーが出撃のたびに置く物の周りの、小物と松を置かない半分の幅（兵器・櫓・そのほか）。兵器と櫓は、この値と、模型の
-- 広がり（残骸を含む。OkimonoMitame.hankeiOf を切り上げた値。投石機 13・衝車 12・火矢台 8・井楼 16・壁の上の櫓 8。6 段の
-- 兵器は #344 で井楼から衝車に替えて 16 → 12。城の部品の並びは変わらなかったので、版は上げていない）の
-- 大きい方（#311。前は決め打ちの 10 と 8 で、井楼の残骸と投石機の腕がはみ出した。sakeruOf）。櫓は門の線の壁の上に載るので、
-- 足もとには壁の化粧がある（空けるのは小物と松だけ）。罠の置物も、SAKERU_HOKA と模型の広がり（#313 で操作キャラの背の
-- 1.5〜2 倍に大きくした。落石 7・油の沢 6・火の堀 6・爆破罠 6）の大きい方（前は SAKERU_HOKA だけ。大きくした落石の残骸
-- 約 6.6 は 6 を超える。伊賀3 の罠の行は #342 で外したので、今は空けが無い）
Iga3Shiro.SAKERU_HEIKI = 10
Iga3Shiro.SAKERU_YAGURA = 8
Iga3Shiro.SAKERU_HOKA = 6

-- 見た目の種類 mitame の置物の周りを空ける半分の幅（下限 saitei と、模型の広がりの大きい方）
function Iga3Shiro.sakeruOf(mitame: string, saitei: number): number
	return math.max(saitei, math.ceil(OkimonoMitame.hankeiOf(mitame)))
end

-- 拠点の陣の飾り（#351。陣幕・幟・小さな旗・陣太鼓。置き方は下の jin）。長さはスタッド
Iga3Shiro.JIN = {
	-- 柵の内の面から、陣幕の布の真ん中・竿の真ん中までの距離（柵は拠点の範囲の縁から KyotenYoyu 2 だけ外。どれも範囲の外）
	MAKU_OKU = 0.6,
	SAO_OKU = 1,
	-- 陣幕の下の端の高さ・布の高さと、紋の板の一辺（伊賀1 の陣幕は高さ 7 に紋 4）。紋は MAKU_MON_KANKAKU ごとに 1 つ
	-- （それより短い陣幕は真ん中に 1 つ）
	MAKU_SHITA = 2.5,
	MAKU_TAKASA = 8,
	MAKU_MON = 5,
	MAKU_MON_KANKAKU = 20,
	-- 通常拠点の陣幕の数と、1 枚の長さの上限・下限。柵の区間の端から空ける長さ
	MAKU_KAZU = 2,
	MAKU_NAGASA = 24,
	MAKU_MIJIKAI = 12,
	MAKU_HASHI = 3,
	-- 本陣の奥の陣幕（いちばん長い柵）の、1 枚の長さと枚数の上限。ほかの柵の陣幕の長さの上限
	OKU_NAGASA = 16,
	OKU_KAZU = 4,
	WAKI_NAGASA = 24,
	-- 幟（竿の高さ、布の幅と長さ、紋の板の一辺）。紋は柵の上の端（19）より上に出る
	NOBORI = { takasa = 27, haba = 3, nagasa = 9, mon = 2.6 },
	-- 本陣の大幟
	ONOBORI = { takasa = 32, haba = 4, nagasa = 12, mon = 3.5 },
	-- 通常拠点の幟の数（口の両脇）と、口の端から竿までの距離
	NOBORI_KAZU = 2,
	NOBORI_HASHI = 1.2,
	-- 口の端・角のすぐ内に立てられない時（斜めに入る道の帯にかかる）、区間の中へ寄せる長さの上限
	NOBORI_YOSE = 6,
	-- 小さな旗（通常拠点の、柵の角。竿の高さと、正方形の布の一辺。紋は布に直に貼る）と、その数
	KOBATA = { takasa = 23, haba = 2.5 },
	KOBATA_KAZU = 2,
	-- 門の線（門の壁の真ん中）からこの距離より近い、線に沿う柵には置かない（門の壁の化粧と袖に埋まる。本丸の南の柵）
	MON_AKI = 11.5,
}
-- 本陣の陣幕と幟の紋のクラン（開始時の軍ごと。色も紋も替えない。伊賀1 の本陣と同じ扱い）。味方軍の本陣は伊賀と、連合の
-- 風魔（アトザ・アウン・カルマ）を交互に並べる。敵軍の本陣（本丸）は甲賀
Iga3Shiro.HONJIN_KAMON = {
	Mikatagun = { "Iga", "Fuma" },
	Tekigun = { "Koga" },
} :: { [string]: { string } }
-- 陣太鼓を置く本陣の軍（連合の本陣）
Iga3Shiro.TAIKO_GUN = "Mikatagun"

-- 本陣の布の色（クランごと。伊賀と風魔は伊賀1 の景色の道具の本陣の布と同じ値）
local KURAN_NUNO: { [string]: { number } } = {
	Iga = { 36, 40, 60 },
	Fuma = { 92, 44, 110 },
	Koga = { 58, 96, 48 },
}
-- 拠点の布を置く時の色（開始時の軍。Colors.luau の Gun と同じ値。出撃している間は KyotenService が今の所属の軍の色に塗る）
local GUN_NUNO: { [string]: { number } } = {
	Mikatagun = { 60, 130, 230 },
	Tekigun = { 220, 60, 50 },
}
local NUNO_HOKA = { 200, 200, 200 }
-- 紋を貼る面（板・布の表と裏。陣幕は拠点の中心を向く面と柵を向く面）
local MON_MEN = { "Front", "Back" }
-- 紋の板（見えない。伊賀1 の景色の道具の紋の板と同じ色と材質）
local MON_ITA = { 232, 228, 218 }
local TAIKO_DO = { 140, 60, 40 }
local TAIKO_KAWA = { 222, 206, 172 }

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
-- 近くに立つと天守を隠す）と松を置かせない。帯は斜めなので、MITOSHI_KIZAMI ごとの軸に平行な箱で覆う。
-- 箱の 5 つ目は、その箱の出撃地点に近い端での見通しの線の高さ（MITOSHI_ME から MITOSHI_SHITA へ上がる線。#351）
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
		table.insert(result, {
			math.min(a0, b0) - yoyu,
			math.max(a1, b1) + yoyu,
			math.min(za, zb),
			math.max(za, zb),
			Iga3Shiro.MITOSHI_ME + (Iga3Shiro.MITOSHI_SHITA - Iga3Shiro.MITOSHI_ME) * ta,
		})
	end
	return result
end

-- 拠点の陣の飾り（#351）。拠点ごとに 1 つのまとまり（Jin<拠点 ID>）で、どれも柵の内の面のすぐ内（拠点の範囲の縁と柵の間）
-- に置く。柵の区間は道の障壁の壁（k.hani.kabe の Saku）から読むので、道の口・足場の口には置かれない
-- - 通常拠点: 陣幕 MAKU_KAZU 面（長い柵から）、幟 NOBORI_KAZU 本（いちばん南の口の両脇）、小さな旗 KOBATA_KAZU 本（北の角）。
--   布は開始時の軍の色で置き、布と紋の板に印 kyotenIro（拠点 ID）、紋の面は空。出撃している間、KyotenService が今の所属の
--   軍の色と紋に替える
-- - 本陣: いちばん長い柵に、クランを交互に並べた奥の陣幕と、その両端の大幟。ほかの柵に陣幕を 1 面ずつ、奥から遠い角に
--   大幟。布はクランの色と紋で、印を付けない（替えない）。連合の本陣（TAIKO_GUN）には、奥の陣幕の前に陣太鼓
-- - 小物を置かない四角（sakeru。サーバーが置く物の周り・足場）にかかる物と、門の線に沿う柵には置かない。本陣から天守への
--   見通しの帯（箱の 5 つ目に見通しの線の高さを持つ四角）は、上の端が線より高い物だけ置かない（柵より低い陣幕と陣太鼓は、
--   柵が隠す分より多くは隠さないので、帯を見ない）
type Saku = {
	ax: number,
	az: number,
	dx: number,
	dz: number,
	nx: number,
	nz: number,
	nagasa: number,
	-- 両端が柵の角か（角でなければ口の端）
	kadoA: boolean,
	kadoB: boolean,
}
type Nuno = { color: { number }, kyotenIro: string?, kamon: string? }
-- 柵の区間の端。muki は端から区間の中への向き（1 は始まりの端、-1 は終わりの端）
type Hashi = { saku: Saku, muki: number, x: number, z: number }

local function jin(k: Iga2ShinShiro.Kumi, sakeru: { { number } })
	local J = Iga3Shiro.JIN
	local sen = Mon.senOf(k.monList :: any)
	-- 四角が、小物を置かない四角にかかるか。ue は物の上の端の高さ（nil は柵より低い物で、見通しの帯を見ない）
	local function kakaru(x0: number, x1: number, z0: number, z1: number, ue: number?): boolean
		for _, s in sakeru do
			local mitoshi = s[5]
			if mitoshi and (not ue or ue <= mitoshi) then
				continue
			end
			if x0 < s[2] and x1 > s[1] and z0 < s[4] and z1 > s[3] then
				return true
			end
		end
		return false
	end
	local function monChikai(z: number): boolean
		for _, item in sen do
			if math.abs(z - item.z) < J.MON_AKI then
				return true
			end
		end
		return false
	end
	-- 点が、道の帯・足場・通路の中（縁から 0.3 外まで）か。柵の区間は道の口で切れているが、斜めに入る道の帯は、口の端の
	-- すぐ内で柵の内の面にかかる
	local function michiNaka(x: number, z: number): boolean
		for _, shikaku in k.hani.shikaku do
			if shikaku.kind == "Michi" or shikaku.kind == "Ashiba" or shikaku.kind == "Tsuro" then
				local px, pz = x - shikaku.x, z - shikaku.z
				local u, v = px * shikaku.ux + pz * shikaku.uz, -px * shikaku.uz + pz * shikaku.ux
				if math.abs(u) < shikaku.hu + 0.3 and math.abs(v) < shikaku.hv + 0.3 then
					return true
				end
			end
		end
		return false
	end
	-- 柵の区間の上の、始まりから t・内へ oku の点
	local function tenOf(saku: Saku, t: number, oku: number): (number, number)
		return saku.ax + saku.dx * t - saku.nx * oku, saku.az + saku.dz * t - saku.nz * oku
	end
	-- 柵の区間の t0〜t1 の、内へ 0〜oku の帯が置けるか（ue は物の上の端の高さ。nil は柵より低い物）
	local function okeru(saku: Saku, t0: number, t1: number, oku: number, ue: number?): boolean
		if t0 < 0 or t1 > saku.nagasa then
			return false
		end
		local ax, az = tenOf(saku, t0, 0)
		local bx, bz = tenOf(saku, t1, oku)
		if kakaru(math.min(ax, bx), math.max(ax, bx), math.min(az, bz), math.max(az, bz), ue) then
			return false
		end
		local n = math.max(1, math.ceil((t1 - t0) / 2))
		for index = 0, n do
			local x, z = tenOf(saku, t0 + (t1 - t0) * index / n, oku)
			if michiNaka(x, z) then
				return false
			end
		end
		return true
	end
	-- 枠。原点は柵の区間の上の t、u は区間の向き、v は拠点の内
	local function wakuOf(group: string, saku: Saku, t: number): Iga2ShinShiro.Waku
		local x, z = tenOf(saku, t, 0)
		return D.wakuOf(k, group, x, z, math.deg(math.atan2(-saku.dz, saku.dx)))
	end
	-- 紋の板（見えない薄い正方形の板。表と裏に紋の面。布の厚み atsusa より 0.3 厚くして、布の両側へ出す）。
	-- (u, v) は板の真ん中、y は板の真ん中の高さ
	local function monIta(
		w: Iga2ShinShiro.Waku,
		name: string,
		u: number,
		y: number,
		v: number,
		okisa: number,
		atsusa: number,
		nuno: Nuno
	)
		D.hako(w, name, u, y - okisa / 2, v, okisa, okisa, atsusa + 0.3, MON_ITA, "SmoothPlastic", {
			transparency = 1,
			kyotenIro = nuno.kyotenIro,
			mon = { men = MON_MEN, kamon = nuno.kamon },
		})
	end
	-- 陣幕 1 面（区間の t を真ん中に、長さ nagasa）。紋は MAKU_MON_KANKAKU ごとに 1 つ
	local function maku(group: string, saku: Saku, t: number, nagasa: number, nuno: Nuno)
		local w = wakuOf(group, saku, t)
		D.hako(w, "Maku", 0, J.MAKU_SHITA, J.MAKU_OKU, nagasa, J.MAKU_TAKASA, 0.2, nuno.color, "Fabric", {
			kyotenIro = nuno.kyotenIro,
		})
		local n = math.max(1, math.floor(nagasa / J.MAKU_MON_KANKAKU))
		for index = 1, n do
			local u = (index - (n + 1) / 2) * nagasa / n
			monIta(w, "MakuMon", u, J.MAKU_SHITA + J.MAKU_TAKASA / 2, J.MAKU_OKU, J.MAKU_MON, 0.2, nuno)
		end
	end
	-- 区間 saku に掛けられる陣幕の長さ（2 の倍数。max まで。短すぎれば 0）
	local function makuNagasaOf(saku: Saku, max: number): number
		local nagasa = math.min(max, math.floor((saku.nagasa - 2 * J.MAKU_HASHI) / 2) * 2)
		return if nagasa >= J.MAKU_MIJIKAI then nagasa else 0
	end
	-- 竿（縦の円柱。軸はローカルの X なので roll 90 で立てる）
	local function sao(group: string, name: string, saku: Saku, t: number, takasa: number, futosa: number)
		local x, z = tenOf(saku, t, J.SAO_OKU)
		D.oku(k, group, name, x, takasa / 2, z, takasa, futosa, futosa, IRO.KI_KOI, "Wood", {
			shape = "Cylinder",
			roll = 90,
		})
	end
	-- 幟（竿は区間の t。布は muki（1 で区間の終わりの側、-1 で始まりの側）へ出て、上の方に紋の板）
	local function nobori(group: string, saku: Saku, t: number, muki: number, kata: any, nuno: Nuno)
		local w = wakuOf(group, saku, t)
		local u = muki * (0.2 + kata.haba / 2)
		local ue = kata.takasa - 0.5
		sao(group, "NoboriSao", saku, t, kata.takasa, 0.4)
		D.hako(w, "NoboriNuno", u, ue - kata.nagasa, J.SAO_OKU, kata.haba, kata.nagasa, 0.15, nuno.color, "Fabric", {
			kyotenIro = nuno.kyotenIro,
		})
		monIta(w, "NoboriMon", u, ue - 0.5 - kata.haba / 2, J.SAO_OKU, kata.mon, 0.15, nuno)
	end
	local function noboriOkeru(saku: Saku, t: number, muki: number, kata: any): boolean
		local hashi = t + muki * (0.4 + kata.haba)
		return okeru(saku, math.min(t - 0.2, hashi), math.max(t + 0.2, hashi), J.SAO_OKU + 0.3, kata.takasa)
	end
	-- 区間の端から hashi の所に幟の竿を立てる。置けなければ 1 ずつ区間の中へ寄せる（NOBORI_YOSE まで）。竿の t を返す
	-- （置けなければ nil）
	local function noboriT(hashi: Hashi, kata: any, hanare: number): number?
		for yose = 0, J.NOBORI_YOSE do
			local t = if hashi.muki == 1 then hanare + yose else hashi.saku.nagasa - hanare - yose
			if noboriOkeru(hashi.saku, t, hashi.muki, kata) then
				return t
			end
		end
		return nil
	end
	-- 小さな旗（竿は区間の t。正方形の布が muki へ出て、紋は布の表と裏に直に 1 つ）
	local function kobata(group: string, saku: Saku, t: number, muki: number, nuno: Nuno)
		local w = wakuOf(group, saku, t)
		local kata = J.KOBATA
		local u = muki * (0.15 + kata.haba / 2)
		sao(group, "KobataSao", saku, t, kata.takasa, 0.3)
		D.hako(
			w,
			"KobataNuno",
			u,
			kata.takasa - 0.3 - kata.haba,
			J.SAO_OKU,
			kata.haba,
			kata.haba,
			0.15,
			nuno.color,
			"Fabric",
			{
				kyotenIro = nuno.kyotenIro,
				mon = { men = MON_MEN, kamon = nuno.kamon },
			}
		)
	end
	local function kobataOkeru(saku: Saku, t: number, muki: number): boolean
		local hashi = t + muki * (0.3 + J.KOBATA.haba)
		return okeru(saku, math.min(t - 0.2, hashi), math.max(t + 0.2, hashi), J.SAO_OKU + 0.3, J.KOBATA.takasa)
	end
	-- 陣太鼓（胴の軸は柵に沿う。台 1・胴 1・皮 2。柵の内の面から 1〜4 に収める）
	local function taiko(group: string, saku: Saku, t: number)
		local w = wakuOf(group, saku, t)
		local oku, takasa = 2.5, 2.8
		D.hako(w, "TaikoDai", 0, 0, oku, 2.2, 1.5, 2, IRO.KI_KOI, "Wood")
		local x, z = tenOf(saku, t, oku)
		D.oku(k, group, "TaikoDo", x, takasa, z, 2.6, 2.8, 2.8, TAIKO_DO, "Wood", { shape = "Cylinder", yaw = w.yaw })
		-- 皮は、胴の両端に被せる薄い円柱（胴より少し大きい）
		for _, muki in { -1, 1 } do
			local kx, kz = tenOf(saku, t + muki * 1.32, oku)
			D.oku(k, group, "TaikoKawa", kx, takasa, kz, 0.12, 2.9, 2.9, TAIKO_KAWA, "Fabric", {
				shape = "Cylinder",
				yaw = w.yaw,
			})
		end
	end

	-- 拠点ごとの柵の区間（門の線に沿う区間を除く）
	local sakuOf: { [string]: { Saku } } = {}
	for _, kabe in k.hani.kabe do
		local id = string.match(kabe.shikaku, "^Kyoten:(.+)$")
		if kabe.kind ~= "Saku" or not id then
			continue
		end
		local dx, dz = kabe.bx - kabe.ax, kabe.bz - kabe.az
		local nagasa = math.sqrt(dx * dx + dz * dz)
		-- 外すのは、門の線に沿う柵（東西に走る）だけ。線へ突き当たる南北の柵は、角に置く物を下で外す
		if nagasa < 0.5 or (math.abs(dz) < 0.01 and monChikai(kabe.az)) then
			continue
		end
		local list = sakuOf[id]
		if not list then
			list = {}
			sakuOf[id] = list
		end
		table.insert(list, {
			ax = kabe.ax,
			az = kabe.az,
			dx = dx / nagasa,
			dz = dz / nagasa,
			nx = kabe.nx,
			nz = kabe.nz,
			nagasa = nagasa,
			kadoA = kabe.nobashiA > 0,
			kadoB = kabe.nobashiB > 0,
		})
	end
	for _, id in k.ids do
		local kyoten = k.kosei.kyoten[id]
		local list = sakuOf[id]
		if not list then
			continue
		end
		local function nakaOf(saku: Saku): (number, number)
			return tenOf(saku, saku.nagasa / 2, 0)
		end
		-- 長い順。同じ長さは、拠点の中心の真北・真南の柵、北、西の順
		table.sort(list, function(a, b)
			if math.abs(a.nagasa - b.nagasa) > 0.01 then
				return a.nagasa > b.nagasa
			end
			local axn, azn = nakaOf(a)
			local bxn, bzn = nakaOf(b)
			local da, db = math.abs(axn - kyoten.x), math.abs(bxn - kyoten.x)
			if math.abs(da - db) > 0.01 then
				return da < db
			end
			if math.abs(azn - bzn) > 0.01 then
				return azn < bzn
			end
			return axn < bxn
		end)
		local group = `Jin{id}`
		local gun = k.kosei.gun[id]
		-- 柵の角（区間の端のうち角のもの。同じ角は 1 つに数える。門の線に近い角は外す）と、口の端
		local kado: { Hashi } = {}
		local kuchi: { Hashi } = {}
		for _, saku in list do
			if saku.nagasa < 6 then
				continue
			end
			for _, muki in { 1, -1 } do
				local x, z = tenOf(saku, if muki == 1 then 0 else saku.nagasa, 0)
				local hashi: Hashi = { saku = saku, muki = muki, x = x, z = z }
				if not (if muki == 1 then saku.kadoA else saku.kadoB) then
					table.insert(kuchi, hashi)
					continue
				end
				local aru = monChikai(z)
				for _, item in kado do
					aru = aru or (math.abs(item.x - x) < 4 and math.abs(item.z - z) < 4)
				end
				if not aru then
					table.insert(kado, hashi)
				end
			end
		end

		if k.kosei.honjin[id] then
			local kuran = Iga3Shiro.HONJIN_KAMON[gun] or {}
			if #kuran == 0 then
				continue
			end
			local function nunoOf(index: number): Nuno
				local clan = kuran[(index - 1) % #kuran + 1]
				return { color = KURAN_NUNO[clan] or NUNO_HOKA, kamon = clan }
			end
			-- 奥の陣幕: いちばん長い柵に、クランを交互に。クランが 1 つなら 1 枚にまとめる
			local oku = list[1]
			local mai = math.min(J.OKU_KAZU, math.floor((oku.nagasa - 2 * J.MAKU_HASHI - 8) / J.OKU_NAGASA))
			local zen = mai * J.OKU_NAGASA
			local hajime = (oku.nagasa - zen) / 2
			-- 区間の向きは範囲の内を左に見る向き。西から東（北から南）へ並ぶように、端から数える
			local gyaku = oku.dx < -0.5 or oku.dz < -0.5
			if mai >= 1 then
				if #kuran == 1 then
					maku(group, oku, oku.nagasa / 2, zen, nunoOf(1))
				else
					for index = 1, mai do
						local t = hajime + (index - 0.5) * J.OKU_NAGASA
						maku(group, oku, if gyaku then oku.nagasa - t else t, J.OKU_NAGASA, nunoOf(index))
					end
				end
				-- 奥の陣幕の両端の大幟（布は外へ出す）
				for index, muki in { -1, 1 } do
					local t = if muki < 0 then hajime - 2 else hajime + zen + 2
					local jitsu = if gyaku then oku.nagasa - t else t
					local jitsuMuki = if gyaku then -muki else muki
					if noboriOkeru(oku, jitsu, jitsuMuki, J.ONOBORI) then
						nobori(group, oku, jitsu, jitsuMuki, J.ONOBORI, nunoOf(if index == 1 then 1 else #kuran))
					end
				end
				if gun == Iga3Shiro.TAIKO_GUN and okeru(oku, oku.nagasa / 2 - 2, oku.nagasa / 2 + 2, 4) then
					taiko(group, oku, oku.nagasa / 2)
				end
			end
			-- ほかの柵に 1 面ずつ（拠点の中心より西・北の柵は 1 つ目のクラン、東・南は最後のクラン）
			for index = 2, #list do
				local saku = list[index]
				local nagasa = makuNagasaOf(saku, J.WAKI_NAGASA)
				local naka = saku.nagasa / 2
				if nagasa > 0 and okeru(saku, naka - nagasa / 2, naka + nagasa / 2, 1) then
					local x, z = nakaOf(saku)
					local nishi = if math.abs(x - kyoten.x) > 0.5 then x < kyoten.x else z < kyoten.z
					maku(group, saku, naka, nagasa, nunoOf(if nishi then 1 else #kuran))
				end
			end
			-- 奥の柵からいちばん遠い角 2 つに大幟（布は角から区間の中へ）
			local ox, oz = nakaOf(oku)
			local function tosaOf(hashi: Hashi): number
				return math.abs(hashi.x - ox) + math.abs(hashi.z - oz)
			end
			table.sort(kado, function(a, b)
				local da, db = tosaOf(a), tosaOf(b)
				if math.abs(da - db) > 0.01 then
					return da > db
				end
				return a.x < b.x
			end)
			local tooi: number? = nil
			local kazu = 0
			for _, hashi in kado do
				local tosa = tosaOf(hashi)
				if kazu >= 2 or tosa < oku.nagasa * 0.75 or (tooi and math.abs(tosa - tooi) > 0.01) then
					break
				end
				local t = noboriT(hashi, J.ONOBORI, 1.5)
				if t then
					tooi = tosa
					kazu += 1
					local nuno = nunoOf(if hashi.x < kyoten.x then 1 else #kuran)
					nobori(group, hashi.saku, t, hashi.muki, J.ONOBORI, nuno)
				end
			end
			continue
		end

		local nuno: Nuno = { color = GUN_NUNO[gun] or NUNO_HOKA, kyotenIro = id }
		-- 陣幕: 長い柵から MAKU_KAZU 面
		local makuKazu = 0
		for _, saku in list do
			if makuKazu >= J.MAKU_KAZU then
				break
			end
			local nagasa = makuNagasaOf(saku, J.MAKU_NAGASA)
			local naka = saku.nagasa / 2
			if nagasa > 0 and okeru(saku, naka - nagasa / 2, naka + nagasa / 2, 1) then
				makuKazu += 1
				maku(group, saku, naka, nagasa, nuno)
			end
		end
		-- 幟: 口の両脇（口の端どうしが道の幅ほど離れた 2 つ）。いちばん南の口から。布は口から離れる向きへ出す
		local kumi: { { any } } = {}
		for i = 1, #kuchi do
			for j = i + 1, #kuchi do
				local a, b = kuchi[i], kuchi[j]
				local kyori = math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
				if a.saku ~= b.saku and kyori >= 30 and kyori <= 60 then
					table.insert(kumi, { a, b, a.z + b.z, math.abs((a.x + b.x) / 2 - kyoten.x), a.x + b.x })
				end
			end
		end
		table.sort(kumi, function(a, b)
			for index = 3, 5 do
				if math.abs(a[index] - b[index]) > 0.01 then
					return if index == 3 then a[index] > b[index] else a[index] < b[index]
				end
			end
			return false
		end)
		local noboriKazu = 0
		for _, item in kumi do
			local a, b = item[1] :: Hashi, item[2] :: Hashi
			local ta = noboriT(a, J.NOBORI, J.NOBORI_HASHI)
			local tb = noboriT(b, J.NOBORI, J.NOBORI_HASHI)
			if ta and tb and J.NOBORI_KAZU >= 2 then
				nobori(group, a.saku, ta, a.muki, J.NOBORI, nuno)
				nobori(group, b.saku, tb, b.muki, J.NOBORI, nuno)
				noboriKazu = 2
				break
			end
		end
		-- どの口の両脇にも置けなければ（前線の陣。口が本陣から天守への見通しの帯の中）、南の角から（布は角から区間の中へ）
		local tsukatta: { [number]: boolean } = {}
		table.sort(kado, function(a, b)
			if math.abs(a.z - b.z) > 0.01 then
				return a.z > b.z
			end
			return a.x < b.x
		end)
		for index, hashi in kado do
			if noboriKazu >= J.NOBORI_KAZU then
				break
			end
			local t = noboriT(hashi, J.NOBORI, 1.5)
			if t then
				noboriKazu += 1
				tsukatta[index] = true
				nobori(group, hashi.saku, t, hashi.muki, J.NOBORI, nuno)
			end
		end
		-- 小さな旗: 北の角から KOBATA_KAZU 本（布は角から区間の中へ。幟を立てた角には置かない）
		local kobataKazu = 0
		for index = #kado, 1, -1 do
			if kobataKazu >= J.KOBATA_KAZU then
				break
			end
			local hashi = kado[index]
			local t = if hashi.muki == 1 then 1 else hashi.saku.nagasa - 1
			if not tsukatta[index] and kobataOkeru(hashi.saku, t, hashi.muki) then
				kobataKazu += 1
				kobata(group, hashi.saku, t, hashi.muki, nuno)
			end
		end
	end
end

-- 門の前まで進んで打つ兵器（OkimonoMitame.luau の種類の行の欄 susumu。#312。今は衝車）の通り道: 置いた所から狙う門まで、
-- 道の幅いっぱいの四角（働いた後は道の端へ寄せて止まる）。道の端の小物（#347）を置かない
local function heikiMichiOf(k: Iga2ShinShiro.Kumi): { { number } }
	local result: { { number } } = {}
	local mon: { [string]: Iga2ShinShiro.Mon } = {}
	for _, item in k.monList do
		mon[item.id] = item
	end
	for _, teigi in Heiki.listOf(Iga3Shiro.STAGE) do
		local mitame = OkimonoMitame.get(teigi.mitame)
		if not mitame or not mitame.susumu then
			continue
		end
		for _, hataraki in teigi.hataraki do
			local saki = if hataraki.shurui == "MonAkeru" and hataraki.mon then mon[hataraki.mon] else nil
			if saki then
				local han = saki.haba / 2
				local yoyu = Iga3Shiro.sakeruOf(teigi.mitame, Iga3Shiro.SAKERU_HEIKI)
				table.insert(result, {
					math.min(teigi.x, saki.x) - han,
					math.max(teigi.x, saki.x) + han,
					math.min(teigi.z, saki.z) - yoyu,
					math.max(teigi.z, saki.z) + yoyu,
				})
			end
		end
	end
	return result
end

-- 部品の並びと、小物（#347）の内訳を組む
local function kumu(kosei: Kosei): ({ Buhin }, Iga3Komono.Uchiwake, Sasarimono.Uchiwake)
	Iga2ShinShiro.tateTomeru(kosei.mon)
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
	-- 拠点の陣の飾り（#351）は、ほかの並びを動かさないよう、いちばん後に足す（乱数と、置いた大きい物の箱を使わない）
	jin(k, sakeru)
	-- 陣・道・曲輪・本丸の小物（#347。Iga3Komono.luau）も、前の並びを動かさないよう、その後に足す
	local komonoSakeru = table.clone(sakeru)
	for _, hako in heikiMichiOf(k) do
		table.insert(komonoSakeru, hako)
	end
	local uchiwake = Iga3Komono.narabe(k, komonoSakeru)
	-- 罠の地域にかかる拠点の飾り（#373。WanaKazari.luau。窮地の行の見た目の種類から引く）も、その後に足す
	local mato = WanaKazari.kyotenOf(Dankai.kyuchiOf(Iga3Shiro.STAGE), k.kosei.kyoten, k.ids)
	-- 管狐の部隊の持ち場（イズナの中の櫓台）は床の巣を張らない（WanaKazari.YUKA_NUKI_KARADA。本人 2026-12-07）
	local haichi = Haichi.get(Iga3Shiro.STAGE)
	local yukaNuki = WanaKazari.yukaNukiOf(if haichi then haichi.butai :: any else {})
	WanaKazari.narabe(k, komonoSakeru, mato, Iga3Shiro.WANA_KAZARI_YOSAN, yukaNuki)
	-- 戦場に刺さった矢・刀・槍（#374。Sasarimono.luau の共通の散らし方。濃さと予算は SASARI）も、その後に足す
	local sasari = Sasarimono.chirasu(k, komonoSakeru, Iga3Shiro.SASARI)
	return k.list, uchiwake, sasari
end

-- 部品の並びを組む（Roblox に依存しない。同じ構成からは同じ並びを返す。乱数は決め打ち）
function Iga3Shiro.buhinOf(kosei: Kosei): { Buhin }
	local list = kumu(kosei)
	for _, buhin in list do
		buhin.materialVariant = Iga3Shiro.moyoOf(buhin)
	end
	return list
end

-- 行 buhin に付ける模様の材質の名前（MOYO で引く。合わなければ nil）
function Iga3Shiro.moyoOf(buhin: Buhin): string?
	local nagasa = math.max(buhin.sx, buhin.sy, buhin.sz)
	for _, item in Iga3Shiro.MOYO do
		local color = item.color
		if
			item.material == buhin.material
			and (not color or (color[1] == buhin.color[1] and color[2] == buhin.color[2] and color[3] == buhin.color[3]))
			and nagasa >= (item.saitei or 0)
		then
			return item.moyo
		end
	end
	return nil
end

-- 小物（#347）の内訳（場所 → 種類 → 数。場所は拠点 ID・Michi（道の端）・Soto（通れる範囲の外））
function Iga3Shiro.komonoUchiwakeOf(kosei: Kosei): Iga3Komono.Uchiwake
	local _, uchiwake = kumu(kosei)
	return uchiwake
end

-- 戦場に刺さった矢・刀・槍（#374）の内訳（場所 Michi<深さ>・MonMae<深さ>・Kabe<深さ> → 塊の数と部品の数）
function Iga3Shiro.sasariUchiwakeOf(kosei: Kosei): Sasarimono.Uchiwake
	local _, _, sasari = kumu(kosei)
	return sasari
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
	-- 罠の置物（場所は罠の地域の中心から。上の置物の一覧にも SAKERU_HOKA で入っている）は、模型の広がりまで空ける（#313）
	local wana = Wana.get(stageId)
	for _, teigi in if wana then wana.list else {} do
		for _, chiiki in mejirushi.daikakeiChiiki or {} do
			if chiiki.id == teigi.chiiki then
				local han = Iga3Shiro.sakeruOf(teigi.mitame, Iga3Shiro.SAKERU_HOKA)
				mawari(chiiki.x + teigi.okimono.x, chiiki.z + teigi.okimono.z, han)
			end
		end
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
