--!strict
-- 人物ごとの動き（#194 の PM追記 2026-11-23、本人の試遊「共通モーションを割り当てただけでなく、人物ごとの個別モーションを
-- 実際に組み込む」）。伊賀2 の 7 人（咲耶・狐白・岩爺・令・結・餡音・紫苑）のために新しく作った骨の動きを、公開したアニメーションの
-- ID ではなく、リポジトリの中の表（Ugoki<人物>.luau）から読んで骨に書く。新しい公開・アップロードは要らない。
-- Roblox の API は使わない（個体へ Attribute を書く関数は、渡された個体の SetAttribute を呼ぶだけ）。
--
-- - 動きは kensho/meshy-rig/tools/ugoki/hito_clips.py が人物ごとのリグで解いて書く。値は骨の体の Bone.Transform
--   （回転 22 本と Hips の位置）で、UgokiController が物理を進める前に全員の画面で骨へ書く（Transform は複製されない）
-- - サーバーは、動きの名前（MEI）と始めた時刻（AT。サーバーの時刻）を個体の Attribute に書くだけ。当たり・予兆・秒は変えない
--   （型は Config.luau の Kata 節の Kari、付いてくる人物の攻撃は Tsuiju 節の Kogeki。動きの長さと当たる時刻をそれに合わせて
--   作ってあり、Ugoki.spec.luau が確かめる）
-- - 伊賀2 の襲来側 3 人（咲耶・狐白・岩爺）は、通常の 3 段・チャージ・乱舞もこの動きで出す（2026-11-24。型は Kata 節の Kojin）。
--   動きの名前は 3 人の間で重ねない（ほかの人物の型 ID で自分の動きを引かない。Ugoki.spec.luau が確かめる）
-- - 付いてくる 4 人（令・結・餡音・紫苑）も、通常の 2 段とチャージを型の動きで出す（2026-11-29。#207・#208。型は Kata 節の
--   MikataKojin）。型を出さない設定（Tsuiju 節の Kata の Suru が false）の間は、前の単発の攻撃（KOGEKI）に戻る。
--   伊賀3 の部隊の将としても、同じ型の表・同じ動きを上忍の個体（JoninKotaiService）が出す（2026-12-05。#332）
-- - 型の動き（KATA の表）は上忍の個体（JoninKotaiService）と、型で戦う付いてくる人物（TsuijuService の kataGakari）が始める。
--   攻撃（KOGEKI）は付いてくる人物（TsuijuService）が始める。構え（KAMAE）は合図なしで、止まっている間だけ UgokiController がくり返す
-- - 伊賀3 の甲賀の敵将 5 人（於兎・宇迦・おえん・コンガ・イズナ）も、通常の 3 段・チャージ・乱舞をこの動きで出す
--   （2026-12-05。#294〜#298。型は Kata 節の Kojin。動きの名前は型 ID と同じ）
-- - 伊賀4 の雑賀の敵将（凪紗ほか。#463）も同じ作り。判定の無い型（影分身・忍びいろは・猫の目・鬼火・狙撃・祝詞）の動きは
--   utsu を持たない
-- - 操作キャラクターの攻撃も、公開したモーションの無い武器種はこの動きで出す（2026-12-22。#596）。表は SOSA（人物の HITO と
--   キャラクターの ID で分ける）で、合図は MEI・AT ではなく、ActionService が書く行動の Attribute（Action・ActionStep・
--   ActionStartedAt・ActionDuration）をそのまま読む（actionClipOf）。将の型の動き（HYO）には混ぜない
-- - イベントシーンの芝居（2026-12-29。#687）は、別の表 SHIBAI（キャラクターの ID で分ける）。台本の手順 Shibai・Move が、自分の画面の
--   役者の体にだけ MEI・AT を書いて出す。型・構えの表には混ぜない
-- - 人物と根拠（公式の設定と、解釈の資料）は docs/jinbutsu-ugoki.md

local UgokiAnne = require("./UgokiAnne")
local UgokiAtoza = require("./UgokiAtoza")
local UgokiAun = require("./UgokiAun")
local UgokiBenten = require("./UgokiBenten")
local UgokiGanzi = require("./UgokiGanzi")
local UgokiHayate = require("./UgokiHayate")
local UgokiIchiya = require("./UgokiIchiya")
local UgokiIzuna = require("./UgokiIzuna")
local UgokiJinTame = require("./UgokiJinTame")
local UgokiKanaOni = require("./UgokiKanaOni")
local UgokiKanaOniSosa = require("./UgokiKanaOniSosa")
local UgokiSekishusai = require("./UgokiSekishusai")
local UgokiKohaku = require("./UgokiKohaku")
local UgokiKonga = require("./UgokiKonga")
local UgokiKuon = require("./UgokiKuon")
local UgokiMagoichi = require("./UgokiMagoichi")
local UgokiNagisa = require("./UgokiNagisa")
local UgokiNemu = require("./UgokiNemu")
local UgokiNemuSosa = require("./UgokiNemuSosa")
local UgokiShaoran = require("./UgokiShaoran")
local UgokiShaoranSosa = require("./UgokiShaoranSosa")
local UgokiOen = require("./UgokiOen")
local UgokiOto = require("./UgokiOto")
local UgokiOtoSosa = require("./UgokiOtoSosa")
local UgokiRei = require("./UgokiRei")
local UgokiSakuya = require("./UgokiSakuya")
local UgokiSeori = require("./UgokiSeori")
local UgokiGoko = require("./UgokiGoko")
local UgokiShinra = require("./UgokiShinra")
local UgokiShion = require("./UgokiShion")
local UgokiTorikaTame = require("./UgokiTorikaTame")
local UgokiUka = require("./UgokiUka")
local UgokiUkaSosa = require("./UgokiUkaSosa")
local UgokiYui = require("./UgokiYui")
local UgokiGanziShibai = require("./UgokiGanziShibai")
local UgokiKohakuShibai = require("./UgokiKohakuShibai")
local UgokiKongaShibai = require("./UgokiKongaShibai")
local UgokiNeShinobiShibai = require("./UgokiNeShinobiShibai")
local UgokiOtoShibai = require("./UgokiOtoShibai")
local UgokiSakuyaShibai = require("./UgokiSakuyaShibai")
local UgokiSekishusaiSosa = require("./UgokiSekishusaiSosa")
local UgokiTorikaSosa = require("./UgokiTorikaSosa")
local UgokiUkaShibai = require("./UgokiUkaShibai")
-- 甲賀3 の勝った後（#699）
local UgokiAtozaShibai = require("./UgokiAtozaShibai")
local UgokiGeninShibai = require("./UgokiGeninShibai")
local UgokiHayateShibai = require("./UgokiHayateShibai")
local UgokiReiShibai = require("./UgokiReiShibai")

local Ugoki = {}

-- 動きの名前と始めた時刻（workspace:GetServerTimeNow()）を書く個体の Attribute
Ugoki.MEI = "UgokiMei"
Ugoki.AT = "UgokiAt"
-- 攻撃の速さで秒を割る型（Tosoku でない型。伊賀1 の人物の型など）の、攻撃の速さ（等倍なら書かない）。動きの表は割る前の秒で
-- 書き、UgokiController が実時間にこの値を掛けて表の時間にする（サーバーの判定と同じ秒で当たる）
Ugoki.BAI = "UgokiBai"

-- 付いてくる人物の攻撃と、止まっている間の構えの動きの名前
Ugoki.KOGEKI = "Kogeki"
Ugoki.KAMAE = "Kamae"

-- 骨の並び（koma の 1 行の中の順。hito.py の BONES と同じ）
Ugoki.BONES = {
	"Hips",
	"Spine02",
	"Spine01",
	"Spine",
	"neck",
	"Head",
	"LeftShoulder",
	"LeftArm",
	"LeftForeArm",
	"LeftHand",
	"RightShoulder",
	"RightArm",
	"RightForeArm",
	"RightHand",
	"LeftUpLeg",
	"LeftLeg",
	"LeftFoot",
	"LeftToeBase",
	"RightUpLeg",
	"RightLeg",
	"RightFoot",
	"RightToeBase",
}

-- 1 コマの値の数（回転 4 つ × 骨の数）と、その後ろに続く Hips の位置の 3 つ
Ugoki.KAITEN = #Ugoki.BONES * 4
Ugoki.ATAI = Ugoki.KAITEN + 3

-- 動きへ入る秒と、終わりで元の姿へ戻す秒（見た目のなじませ）。構えは止まってから KAMAE_IRI 秒で入る
Ugoki.IRI = 0.08
Ugoki.DE = 0.18
Ugoki.KAMAE_IRI = 0.3

-- 次の段へつなぐ動き（Clip の tsunagu。伊賀4 の敵将の通常の 1・2 段目。2026-12-14 本人の「つなぎも直す」）の見た目。終わりで
-- 構えへ戻さず、最後の姿のまま次の段を待つ（次の段の動きは、前の段の最後の姿から始まるように作ってある）。MACHI は次の段の合図を
-- 待つ上限の秒（合図は複製の遅れの分だけ後に届く）、MAZE は次の段へ移る時に前の姿を混ぜながら消す秒（遅れの間に進んだ分で
-- 跳ばないように）。続きが出なかった時は DE 秒で構えへ戻す。tsunagu の無い動きは今までどおり
Ugoki.TSUNAGI = {
	MACHI = 0.25,
	MAZE = 0.1,
}

-- 武器の刃の軌跡（#210 の PM判断 2026-11-29「振るたびに刃の軌跡（白い弧）を出し、チャージは円の軌跡にする」）。武器のモデルの
-- 刃の根元と切っ先の Attachment（Buki.KISEKI_MOTO・KISEKI_SAKI）の間に、動きの furi の間だけ各端末が Trail を引く
-- （UgokiController）。切っ先の側の Attachment は刃の先より少し外に置き、斬った跡の弧として太く見せる。JUMYO は帯の残る秒、TOUMEI は帯の始めの透明度（先へ行くほど薄れて消える）、HIKARI は光の強さ、
-- IRO は帯の色（始めと終わり。RGB）。見た目だけで、判定には関係しない
Ugoki.KISEKI = {
	JUMYO = 0.5,
	TOUMEI = 0.1,
	HIKARI = 0.9,
	IRO = { 255, 255, 255 },
	IRO2 = { 215, 205, 255 },
}

-- 影縫いの影の輪（#207 の PM判断 2026-11-29 17:15「突き立てた足もとに影の輪を出す。暗い輪が広がって消える程度」）。DOSA の動きの
-- 当たる時刻（utsu）に、各端末が体の足もとの地面へ暗い輪を置き、JUMYO 秒で外側の半径を HANKEI0 から HANKEI まで広げながら
-- 消す（UgokiController。サーバーで作った直後の粒の Emit は端末に写らないので、粒は使わず端末が面を描く）。
-- HANKEI は型の判定の半径（Config.luau の Kata 節の MikataKojin の AnneKagenui。Ugoki.spec.luau が確かめる）、HABA は輪の幅、
-- TOUMEI は始めの透明度（終わりは 1）、IRO は輪の色、FUCHI は輪の外側に付ける縁の幅（0 なら付けない）で IRO_FUCHI はその色
-- （暗い地面でも輪の形が読めるよう少しだけ明るい紫）。OSOSUGI は、当たる時刻をこの秒より過ぎてから動きを知った端末は出さない秒。
-- 見た目だけで、判定には関係しない
Ugoki.KAGE_WA = {
	DOSA = { AnneKagenui = true } :: { [string]: boolean },
	JUMYO = 0.6,
	HANKEI0 = 1.5,
	HANKEI = 12,
	HABA = 1.6,
	TOUMEI = 0.2,
	IRO = { 22, 10, 40 },
	FUCHI = 0.25,
	IRO_FUCHI = { 120, 80, 190 },
	OSOSUGI = 0.25,
}

-- 持ち物を担いだまま動く人物（体の型紙の名前）と、担ぐ腕の骨（#207。餡音の団子の串は握りから先まで 2.8 あり、走りと歩きの
-- モーションの下げた腕のままだと、先と団子が地面に潜る。リグの走りで串の先が地面の下 0.8、歩きで 1.3）。構え（KAMAE）の姿の
-- うちこの骨だけは、歩いている・走っている間も UgokiController が書く（串を肩に担いだまま走る。足と左腕は走りのまま）
Ugoki.KATSUGU = {
	Anne = { RightShoulder = true, RightArm = true, RightForeArm = true, RightHand = true },
	-- 敵将の金鬼の牛刀（#703。刃の長さ 7.5。担ぐ姿は操作の金鬼と同じ）
	KanaOni = { RightShoulder = true, RightArm = true, RightForeArm = true, RightHand = true },
	-- 敵将の石舟斎の大典太（#708。刃の長さ 5.6）。走る時に切っ先を地面へ引きずらない
	Sekishusai = { RightShoulder = true, RightArm = true, RightForeArm = true, RightHand = true },
} :: { [string]: { [string]: boolean } }

-- 動きの表。fps は 1 秒のコマ数、length は秒、loop はくり返すか、utsu は当たる時刻（無い動きは nil）。
-- 続けて当たる動き（乱舞）は utsu が最初の時刻で、utsuRetsu に全部の時刻を持つ。
-- furi は武器の刃の軌跡を引く間（始めと終わりの秒。武器を振っている間。無い動きは引かない。#210）。
-- tsunagu は次の段へつなぐ動きか（終わりで構えへ戻さない。TSUNAGI）。
-- de は終わりで元の姿へ戻す秒（省くと DE。溜めの姿 TAME は短く抜ける）。
-- koshi は 1 コマに 3 つの Hips の位置、koma は 1 コマ 1 行の文字列（回転の値を 2 文字ずつ）
export type Clip = {
	fps: number,
	length: number,
	loop: boolean,
	utsu: number?,
	utsuRetsu: { number }?,
	furi: { number }?,
	tsunagu: boolean?,
	de: number?,
	koshi: { number },
	koma: { string },
}

-- 人物（体の型紙の名前）ごとの動き
Ugoki.HYO = {
	Sakuya = UgokiSakuya,
	Kohaku = UgokiKohaku,
	Ganzi = UgokiGanzi,
	Rei = UgokiRei,
	Yui = UgokiYui,
	Anne = UgokiAnne,
	Shion = UgokiShion,
	-- 伊賀3 の甲賀の敵将 5 人（#294〜#298。通常の 3 段・チャージ・乱舞と構え）
	Oto = UgokiOto,
	Uka = UgokiUka,
	Oen = UgokiOen,
	Konga = UgokiKonga,
	Izuna = UgokiIzuna,
	-- 伊賀4 の雑賀の敵将（#463。#408 の体が入った人物。通常の 3 段・チャージ・忍術・乱舞と構え）
	Nagisa = UgokiNagisa,
	Ichiya = UgokiIchiya,
	Kuon = UgokiKuon,
	Magoichi = UgokiMagoichi,
	Benten = UgokiBenten,
	Seori = UgokiSeori,
	Goko = UgokiGoko,
	Shinra = UgokiShinra,
	-- 甲賀3 の敵将の金鬼（#703）。操作キャラクターの金鬼（SOSA の KanaOni）とは別の動き
	KanaOni = UgokiKanaOni,
	-- 甲賀3 の敵将の石舟斎（#708）。操作キャラクターの石舟斎（SOSA の Sekishusai）とは別の動き
	Sekishusai = UgokiSekishusai,
	-- 操作キャラクターのネム（#600）。構えだけ
	Nemu = UgokiNemu,
	-- 操作キャラクターのシャオラン（#601）。構えだけ
	Shaoran = UgokiShaoran,
	-- 伊賀1 の将（#572。アウンとアトザは通常とチャージ、ハヤテはチャージだけ。乱舞・待機は公開したクリップのまま。型は攻撃の速さで秒を割るので Ugoki.BAI で直す）
	Aun = UgokiAun,
	Atoza = UgokiAtoza,
	Hayate = UgokiHayate,
} :: { [string]: { [string]: Clip } }

-- キャラクター ID から人物へ。上忍の仮の役は前と後の 2 つの ID が同じ人物
Ugoki.HITO = {
	KariSakuya = "Sakuya",
	KariSakuyaAto = "Sakuya",
	KariKohaku = "Kohaku",
	KariKohakuAto = "Kohaku",
	KariGanzi = "Ganzi",
	KariGanziAto = "Ganzi",
	KariGanziGen1 = "Ganzi",
	KariGanziGen2 = "Ganzi",
	KariGanziGen3 = "Ganzi",
	KariRei = "Rei",
	KariYui = "Yui",
	KariAnne = "Anne",
	KariShion = "Shion",
	-- 伊賀3 の甲賀軍の岩爺と咲耶（同じ人物の別の出会い。#159）
	KariGanziJo = "Ganzi",
	KariSakuyaJo = "Sakuya",
	-- 伊賀3 の 4 段の倒せない強敵（狐白の体。#249）
	KariKohakuJo = "Kohaku",
	-- 伊賀3 の甲賀の敵将 5 人（#294〜#298。於兎・宇迦・おえん・コンガ・イズナ）
	KariOto = "Oto",
	KariUka = "Uka",
	KariOen = "Oen",
	KariKogaBan2 = "Konga",
	KariKogaBan4 = "Izuna",
	-- 伊賀4 の連合軍の岩爺と咲耶（同じ人物の別の出会い。#362）と、雑賀の副将の狐白（#399）
	KariGanziRen = "Ganzi",
	KariSakuyaRen = "Sakuya",
	KariKohakuSai = "Kohaku",
	-- 9 段の裏切りで絵巻蔵に現れる狐白（#415）
	KariKohakuUra = "Kohaku",
	-- 甲賀1 の咲耶・於兎・宇迦・コンガ・狐白と狐白の分身（同じ人物の別の出会い。#586）
	KariSakuyaKo = "Sakuya",
	KariOtoKo = "Oto",
	KariUkaKo = "Uka",
	KariKongaKo = "Konga",
	KariIzunaKo = "Izuna",
	KariKohakuKo = "Kohaku",
	KariKohakuBun = "Kohaku",
	-- 甲賀2 の岩爺と、敵として出る咲耶・狐白（同じ人物の別の出会い。#658）
	KariGanziKo = "Ganzi",
	KariSakuyaNe = "Sakuya",
	KariKohakuNe = "Kohaku",
	KariKohakuBunNe1 = "Kohaku",
	KariKohakuBunNe2 = "Kohaku",
	-- 甲賀3 の敵として出る令・結・餡音・紫苑（同じ人物の別の出会い。#694。金鬼は #703）
	KariReiIga = "Rei",
	KariYuiIga = "Yui",
	KariAnneIga = "Anne",
	KariShionIga = "Shion",
	-- 伊賀4 の雑賀の敵将（#463）
	KariNagisa = "Nagisa",
	KariIchiya = "Ichiya",
	-- 最後の祈りで祭壇へ来るイチヤ（#505。同じ人物の別の出会い）
	KariIchiyaInori = "Ichiya",
	KariKuon = "Kuon",
	KariMagoichi = "Magoichi",
	KariBenten = "Benten",
	KariSeori = "Seori",
	KariGoko = "Goko",
	KariShinra = "Shinra",
	-- 甲賀2 の関で待つ、2 度目のゴコウとシンラ（同じ人物の別の出会い。#678）
	KariGokoSai = "Goko",
	KariShinraSai = "Shinra",
	-- 甲賀3 の金鬼（#703）。操作キャラクターの ID の KanaOni は、ここに入れない（構えは武器種の公開モーションのまま）
	KariKanaOniIga = "KanaOni",
	-- 甲賀3 の石舟斎（#708）。操作キャラクターの ID の Sekishusai は、ここに入れない
	KariSekishusaiIga = "Sekishusai",
	-- 伊賀1 の将（#572。伊賀3・4 の味方も同じ ID）
	Aun = "Aun",
	Atoza = "Atoza",
	Hayate = "Hayate",
	-- 操作キャラクター（#596・#597・#600・#601）。構えだけをここから読み、攻撃は SOSA から読む
	Oto = "Oto",
	Uka = "Uka",
	Nemu = "Nemu",
	Shaoran = "Shaoran",
} :: { [string]: string }

-- 操作キャラクターの攻撃の動き（キャラクター ID ごと。#596）。動きの名前は actionMeiOf（Attack1〜6・ChargeKogeki1〜6・Ougi・
-- GuardCounter。シャオランは Guard・GuardHit・Flinch も持つ。#601）。
-- 秒は攻撃の速さで割る前の Config.luau の Bukishu 節・Ougi 節と同じ長さで書いてある
Ugoki.SOSA = {
	Oto = UgokiOtoSosa,
	Uka = UgokiUkaSosa,
	Nemu = UgokiNemuSosa,
	Shaoran = UgokiShaoranSosa,
	-- 金鬼・石舟斎・酉花は通常攻撃だけ（#689。腕と胴は公開したクリップと同じキーで、足だけ組み直した）。チャージ・奥義は公開したモーションのまま
	KanaOni = UgokiKanaOniSosa,
	Sekishusai = UgokiSekishusaiSosa,
	Torika = UgokiTorikaSosa,
} :: { [string]: { [string]: Clip } }

-- 操作キャラクターのチャージ攻撃の溜めの姿（キャラクター ID ごと。2026-12-27 本人「発生前に溜めがあったり」「一旦刃で試してみて」）。
-- 攻撃の本体は公開したモーションのままで、振る前だけこの動きを全身に重ね、当たりの前の de 秒で本体へ溶けて抜ける。動きの名前は
-- ChargeKogeki1〜6（actionMeiOf）、長さは Config.luau の Bukishu 節の発生（Startup。攻撃の速さで割る前の秒）と同じ。
-- 本体も骨の表で動かすキャラクター（SOSA）は、溜めも SOSA の動きに書く
Ugoki.TAME = {
	Jin = UgokiJinTame,
	Torika = UgokiTorikaTame,
} :: { [string]: { [string]: Clip } }

-- イベントシーンの芝居の動き（キャラクター ID ごと。#687）。台本の手順 Shibai と Move の mei だけが、名前を直に書いて出す。型・構えの表
-- （HYO）とは別の表なので、戦闘の動きは変わらない。HITO に無い人物（根の国の忍。下忍の体）も、ここにあれば書ける
Ugoki.SHIBAI = {
	KariGanziKo = UgokiGanziShibai,
	KariSakuyaNe = UgokiSakuyaShibai,
	KariSakuyaKo = UgokiSakuyaShibai,
	KariKohakuNe = UgokiKohakuShibai,
	KariKongaKo = UgokiKongaShibai,
	KariOtoKo = UgokiOtoShibai,
	KariUkaKo = UgokiUkaShibai,
	KariNeJin1 = UgokiNeShinobiShibai,
	KariNeJin2 = UgokiNeShinobiShibai,
	KariNeJin3 = UgokiNeShinobiShibai,
	-- 甲賀3 の勝った後（#699）
	KariReiIga = UgokiReiShibai,
	Atoza = UgokiAtozaShibai,
	Hayate = UgokiHayateShibai,
	-- 下忍の体の役者（EventScenes の hei）。型紙の ID（Karada.geninIdOf）で引く。どのクランの体も同じ骨
	GeninIga = UgokiGeninShibai,
	GeninKoga = UgokiGeninShibai,
	GeninFuma = UgokiGeninShibai,
	GeninSaika = UgokiGeninShibai,
} :: { [string]: { [string]: Clip } }

-- 型 ID から動きの名前へ。前の 4 つは Config.luau の Kata 節の Kari の型、次は Kojin の 3 人の通常の 3 段・チャージ・乱舞
-- （#194 の本人の試遊 2026-11-24「通常攻撃とチャージが既製品のまま」「無双乱舞を撃ってこない」）。
-- 終わりの 13 は付いてくる 4 人（令・結・餡音・紫苑）の通常の 2 段（紫苑は 3 段）とチャージ（Kata 節の MikataKojin。#207・#208 の
-- 本人の試遊 2026-11-29「モーションもしょぼい」「扇子をつかって花吹雪で攻撃する感じ」）。動きの名前は型 ID と同じ
Ugoki.KATA = {
	KariSakuyaNage = "Nage",
	KariSakuyaKuchiyose = "Kuchiyose",
	KariGanziJutsu = "Jutsu",
	KariKohakuKawarimi = "Kawarimi",
	SakuyaUchi = "Uchi",
	SakuyaKaeshi = "Kaeshi",
	SakuyaTobi = "Tobi",
	SakuyaRanbu = "Ranbu",
	KohakuKesa = "Kesa",
	KohakuNagi = "Nagi",
	KohakuOroshi = "Oroshi",
	KohakuIai = "Iai",
	KohakuRanbu = "Midare",
	GanziHarai = "Harai",
	GanziKaeshi = "Uchikaeshi",
	GanziKatsu = "Katsu",
	GanziShikkoku = "Shikkoku",
	ReiNagi = "ReiNagi",
	ReiKaeshi = "ReiKaeshi",
	ReiMawari = "ReiMawari",
	YuiAogi = "YuiAogi",
	YuiKaeshi = "YuiKaeshi",
	YuiHanafubuki = "YuiHanafubuki",
	AnneTsuki = "AnneTsuki",
	AnneHarai = "AnneHarai",
	AnneKagenui = "AnneKagenui",
	ShionKaki = "ShionKaki",
	ShionKaeshi = "ShionKaeshi",
	ShionKosa = "ShionKosa",
	ShionAzami = "ShionAzami",
	-- 無双乱舞（#696・#697。甲賀3 の敵として出る時だけ）
	ReiRanbu = "ReiRanbu",
	YuiRanbu = "YuiRanbu",
	AnneRanbu = "AnneRanbu",
	ShionRanbu = "ShionRanbu",
	-- 伊賀3 の甲賀の敵将 5 人（#294〜#298）。通常の 3 段・チャージ・乱舞。型は Kata 節の Kojin、動きの名前は型 ID と同じ
	OtoHarai = "OtoHarai",
	OtoKaeshi = "OtoKaeshi",
	OtoKorogashi = "OtoKorogashi",
	OtoHaneUsagi = "OtoHaneUsagi",
	OtoUsagi = "OtoUsagi",
	UkaFudaUchi = "UkaFudaUchi",
	UkaNimai = "UkaNimai",
	UkaKitsunebi = "UkaKitsunebi",
	UkaHomuraOgi = "UkaHomuraOgi",
	UkaKyubi = "UkaKyubi",
	OenItomuchi = "OenItomuchi",
	OenKaeshi = "OenKaeshi",
	OenKarame = "OenKarame",
	OenItowana = "OenItowana",
	OenIto = "OenIto",
	KongaGoken = "KongaGoken",
	KongaKaeshi = "KongaKaeshi",
	KongaTatakiwari = "KongaTatakiwari",
	KongaJihibiki = "KongaJihibiki",
	KongaTosshin = "KongaTosshin",
	IzunaKami = "IzunaKami",
	IzunaNihiki = "IzunaNihiki",
	IzunaKitsunebi = "IzunaKitsunebi",
	IzunaMadoibi = "IzunaMadoibi",
	IzunaKudagitsune = "IzunaKudagitsune",
	-- 伊賀4 の雑賀の敵将（#463）。型は Kata 節の Kojin、動きの名前は型 ID と同じ
	NagisaUchi = "NagisaUchi",
	NagisaHarai = "NagisaHarai",
	NagisaMakiuchi = "NagisaMakiuchi",
	NagisaKagenui = "NagisaKagenui",
	NagisaKagebunshin = "NagisaKagebunshin",
	NagisaRanbu = "NagisaRanbu",
	IchiyaHarai = "IchiyaHarai",
	IchiyaHane = "IchiyaHane",
	IchiyaHitofude = "IchiyaHitofude",
	IchiyaOmoji = "IchiyaOmoji",
	IchiyaIroha = "IchiyaIroha",
	IchiyaRanbu = "IchiyaRanbu",
	KuonTsume = "KuonTsume",
	KuonHarai = "KuonHarai",
	KuonHaze = "KuonHaze",
	KuonOnibiWa = "KuonOnibiWa",
	KuonNekonome = "KuonNekonome",
	KuonOnibi = "KuonOnibi",
	KuonRanbu = "KuonRanbu",
	MagoichiJudai = "MagoichiJudai",
	MagoichiNicho = "MagoichiNicho",
	MagoichiRensha = "MagoichiRensha",
	MagoichiKomeuchi = "MagoichiKomeuchi",
	MagoichiSogeki = "MagoichiSogeki",
	MagoichiRanbu = "MagoichiRanbu",
	BentenBachi = "BentenBachi",
	BentenKaeshi = "BentenKaeshi",
	BentenTsurune = "BentenTsurune",
	BentenGenha = "BentenGenha",
	BentenNorito = "BentenNorito",
	BentenRanbu = "BentenRanbu",
	SeoriUchi = "SeoriUchi",
	SeoriNagi = "SeoriNagi",
	SeoriKuiuchi = "SeoriKuiuchi",
	SeoriHarae = "SeoriHarae",
	SeoriKugi = "SeoriKugi",
	SeoriRanbu = "SeoriRanbu",
	-- ゴコウ（甲賀1。#591）
	GokoKiri = "GokoKiri",
	GokoKoma = "GokoKoma",
	GokoTobi = "GokoTobi",
	GokoMukade = "GokoMukade",
	GokoRanbu = "GokoRanbu",
	-- 甲賀2 のシンラ（#662）
	ShinraZutsuki = "ShinraZutsuki",
	ShinraNagi = "ShinraNagi",
	ShinraOtoshi = "ShinraOtoshi",
	ShinraKayaku = "ShinraKayaku",
	ShinraRanbu = "ShinraRanbu",
	-- 甲賀3 の金鬼（#703）
	KanaOniTsuchiuchi = "KanaOniTsuchiuchi",
	KanaOniYakiire = "KanaOniYakiire",
	KanaOniTogiage = "KanaOniTogiage",
	KanaOniKitaenaoshi = "KanaOniKitaenaoshi",
	KanaOniKinton = "KanaOniKinton",
	-- 甲賀3 の石舟斎（#708）
	SekishusaiUkashi = "SekishusaiUkashi",
	SekishusaiMarobashi = "SekishusaiMarobashi",
	SekishusaiKatatezuki = "SekishusaiKatatezuki",
	SekishusaiDaikaiten = "SekishusaiDaikaiten",
	SekishusaiOdentaRanbu = "SekishusaiOdentaRanbu",
	-- 伊賀1 の将の通常の 3 段（#689。棍棒の振りは金鬼のクリップの写しで、足だけ組み直した）とチャージ（#572）
	AunHarai = "AunHarai",
	AunKaeshi = "AunKaeshi",
	AunTataki = "AunTataki",
	AunSenpu = "AunSenpu",
	AtozaHarai = "AtozaHarai",
	AtozaKachiage = "AtozaKachiage",
	AtozaTataki = "AtozaTataki",
	AtozaJiwari = "AtozaJiwari",
	AtozaShogeki = "AtozaShogeki",
	-- ハヤテは上忍・首領の共通の型を出す。共通の型 ID でも、動きを持つ人物（HYO に同じ名前の動きのある人物）にだけ効く
	-- 前蹴りと連打（#689）は、公開したクリップの写しで、足だけ組み直した
	Kesagiri = "Kesagiri",
	Renzan = "Renzan",
	Senpu = "Senpu",
	Daichiwari = "Daichiwari",
	Shogekiha = "Shogekiha",
} :: { [string]: string }

-- 文字から値へ（0〜61）。hito_clips.py の ALPHA と同じ並び
local ALPHA = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
local KIZAMI = 1900
local atai: { [number]: number } = {}
for index = 1, #ALPHA do
	atai[string.byte(ALPHA, index)] = index - 1
end

-- 読んだコマ（動き → コマの番号 → 値の列）。1 回読めば使い回す
local yonda: { [Clip]: { [number]: { number } } } = {}

function Ugoki.hitoOf(characterId: string): string?
	return Ugoki.HITO[characterId]
end

-- キャラクター characterId が持ち物を担ぐ腕の骨（骨の名前 → true）。担がない人物は nil
function Ugoki.katsuguOf(characterId: string): { [string]: boolean }?
	local hito = Ugoki.HITO[characterId]
	return if hito then Ugoki.KATSUGU[hito] else nil
end

-- キャラクター characterId の動き mei。型・構えの表に無ければ、芝居の表から引く。どちらにも無ければ nil
function Ugoki.clipOf(characterId: string, mei: string): Clip?
	local hito = Ugoki.HITO[characterId]
	local hyo = if hito then Ugoki.HYO[hito] else nil
	local shibai = Ugoki.SHIBAI[characterId]
	return (if hyo then hyo[mei] else nil) or (if shibai then shibai[mei] else nil)
end

-- キャラクター characterId が、骨の表で書く動きを持つか（UgokiController が毎フレーム見る体か）
function Ugoki.kakuKa(characterId: string): boolean
	return Ugoki.HITO[characterId] ~= nil or Ugoki.SHIBAI[characterId] ~= nil
end

-- 操作キャラクターの行動 action（段 step）の動きの名前。段で分かれる行動は、名前の後ろに段を付ける
function Ugoki.actionMeiOf(action: string, step: number?): string
	return if step and (action == "Attack" or action == "ChargeKogeki") then `{action}{step}` else action
end

-- 操作キャラクター characterId の、行動 action（段 step）の動き。その段の動きがまだ無ければ 1 段目の動きで代える（棒立ちにしない）。
-- 骨の表で動かさないキャラクターと、表に無い行動（回避・被弾など）は nil（公開したモーションのまま）
function Ugoki.actionClipOf(characterId: string, action: string, step: number?): Clip?
	local hyo = Ugoki.SOSA[characterId]
	if not hyo then
		return nil
	end
	return hyo[Ugoki.actionMeiOf(action, step)] or (if step then hyo[Ugoki.actionMeiOf(action, 1)] else nil)
end

-- 操作キャラクター characterId の、行動 action（段 step）の溜めの姿（TAME）。無ければ nil。公開したモーションは止めない
function Ugoki.tameClipOf(characterId: string, action: string, step: number?): Clip?
	local hyo = Ugoki.TAME[characterId]
	return if hyo then hyo[Ugoki.actionMeiOf(action, step)] else nil
end

-- 操作キャラクター characterId が、骨の表で動く所を持つか（UgokiController が毎フレーム見る体か）
function Ugoki.sosaKa(characterId: string): boolean
	return Ugoki.HITO[characterId] ~= nil or Ugoki.SOSA[characterId] ~= nil or Ugoki.TAME[characterId] ~= nil
end

-- キャラクター characterId が型 kataId で流す動きの名前。無ければ nil
function Ugoki.kataMeiOf(characterId: string, kataId: string): string?
	local mei = Ugoki.KATA[kataId]
	return if mei and Ugoki.clipOf(characterId, mei) then mei else nil
end

-- 個体 model に、動き mei を時刻 now（サーバーの時刻）に始めたと書く
local function kaku(model: any, mei: string, now: number)
	model:SetAttribute(Ugoki.MEI, mei)
	model:SetAttribute(Ugoki.AT, now)
end

-- 型 kataId の動きがあれば個体に書いて true（JoninKotaiService・TsuijuService が型の始めに呼ぶ）。無ければ何も書かず false。
-- bai は型の秒を割った攻撃の速さ（割らない型は nil。Ugoki.BAI）
function Ugoki.kataWo(model: any, characterId: string, kataId: string, now: number, bai: number?): boolean
	local mei = Ugoki.kataMeiOf(characterId, kataId)
	if not mei then
		return false
	end
	model:SetAttribute(Ugoki.BAI, if bai and bai ~= 1 then bai else nil)
	kaku(model, mei, now)
	return true
end

-- 攻撃の動きがあれば個体に書いて true（TsuijuService が攻撃の始めに呼ぶ）。無ければ何も書かず false
function Ugoki.kogekiWo(model: any, characterId: string, now: number): boolean
	if not Ugoki.clipOf(characterId, Ugoki.KOGEKI) then
		return false
	end
	model:SetAttribute(Ugoki.BAI, nil)
	kaku(model, Ugoki.KOGEKI, now)
	return true
end

-- 個体の動きをやめる（型をやめた・終えた）
function Ugoki.kesu(model: any)
	model:SetAttribute(Ugoki.AT, nil)
end

-- 動き clip のコマの数
function Ugoki.komaKazuOf(clip: Clip): number
	return #clip.koma
end

-- 動き clip の番号 index（1 から）のコマの値の列。回転（x・y・z・w）が骨の順に並び、最後の 3 つが Hips の位置
function Ugoki.komaOf(clip: Clip, index: number): { number }
	local list = yonda[clip]
	if not list then
		list = {}
		yonda[clip] = list
	end
	local koma = list[index]
	if koma then
		return koma
	end
	local text = clip.koma[index]
	local values = table.create(Ugoki.ATAI, 0)
	for i = 1, Ugoki.KAITEN do
		local hi, lo = string.byte(text, i * 2 - 1, i * 2)
		values[i] = (atai[hi] * 62 + atai[lo]) / KIZAMI - 1
	end
	for i = 1, 3 do
		values[Ugoki.KAITEN + i] = clip.koshi[(index - 1) * 3 + i]
	end
	list[index] = values
	return values
end

-- 動き clip の秒 t の、前後のコマの番号と混ぜる割合（0 で前、1 で後）。くり返す動きは長さで折り返し、くり返さない動きは端で止まる
function Ugoki.ichiOf(clip: Clip, t: number): (number, number, number)
	local kazu = #clip.koma
	if clip.loop then
		t %= clip.length
	else
		t = math.clamp(t, 0, clip.length)
	end
	local at = t * clip.fps
	local mae = math.floor(at)
	local wari = at - mae
	if mae >= kazu - 1 then
		return kazu, kazu, 0
	end
	return mae + 1, mae + 2, wari
end

-- 動き clip の秒 t の姿を out に書く（komaOf と同じ並び。回転は前後のコマを混ぜて長さ 1 に直す）
function Ugoki.yomu(clip: Clip, t: number, out: { number })
	local mae, ato, wari = Ugoki.ichiOf(clip, t)
	local a, b = Ugoki.komaOf(clip, mae), Ugoki.komaOf(clip, ato)
	for hone = 0, #Ugoki.BONES - 1 do
		local i = hone * 4
		local ax, ay, az, aw = a[i + 1], a[i + 2], a[i + 3], a[i + 4]
		local bx, by, bz, bw = b[i + 1], b[i + 2], b[i + 3], b[i + 4]
		-- 近い側の向きで混ぜる（書き出しで符号は続けてあるが、くり返しの継ぎ目のために見る）
		if ax * bx + ay * by + az * bz + aw * bw < 0 then
			bx, by, bz, bw = -bx, -by, -bz, -bw
		end
		local x, y, z, w = ax + (bx - ax) * wari, ay + (by - ay) * wari, az + (bz - az) * wari, aw + (bw - aw) * wari
		local nagasa = math.sqrt(x * x + y * y + z * z + w * w)
		if nagasa < 1e-6 then
			x, y, z, w, nagasa = 0, 0, 0, 1, 1
		end
		out[i + 1], out[i + 2], out[i + 3], out[i + 4] = x / nagasa, y / nagasa, z / nagasa, w / nagasa
	end
	for i = Ugoki.KAITEN + 1, Ugoki.ATAI do
		out[i] = a[i] + (b[i] - a[i]) * wari
	end
end

-- 動き clip を始めてから t 秒が、刃の軌跡を引く間（furi）の中か
function Ugoki.furiChuka(clip: Clip, t: number): boolean
	local furi = clip.furi
	return furi ~= nil and t >= furi[1] and t <= furi[2]
end

-- 動き mei（clip）を始めてから t 秒が、影の輪を出す時か（当たる時刻から OSOSUGI 秒の間。出すのは 1 回の動きに 1 度で、
-- 数えるのは UgokiController）
function Ugoki.kageWaNoToki(mei: string, clip: Clip, t: number): boolean
	local utsu = clip.utsu
	return Ugoki.KAGE_WA.DOSA[mei] == true and utsu ~= nil and t >= utsu and t <= utsu + Ugoki.KAGE_WA.OSOSUGI
end

-- 影の輪を出してから keika 秒の、外側の半径・内側の半径・透明度。消えた後は nil。
-- 半径は始めに速く広がって終わりで緩み、透明度は終わりへ向けて速く上がる
function Ugoki.kageWaOf(keika: number): (number?, number?, number?)
	local def = Ugoki.KAGE_WA
	if keika < 0 or keika >= def.JUMYO then
		return nil, nil, nil
	end
	local wari = keika / def.JUMYO
	local soto = def.HANKEI0 + (def.HANKEI - def.HANKEI0) * (1 - (1 - wari) * (1 - wari))
	local uchi = math.max(soto - def.HABA, 0)
	local toumei = def.TOUMEI + (1 - def.TOUMEI) * wari * wari
	return soto, uchi, toumei
end

-- 姿 out に、姿 mae を割合 wari（0〜1）だけ混ぜて out に書く（どちらも yomu の並び。段のつなぎで使う）
function Ugoki.mazeru(out: { number }, mae: { number }, wari: number)
	for hone = 0, #Ugoki.BONES - 1 do
		local i = hone * 4
		local ax, ay, az, aw = out[i + 1], out[i + 2], out[i + 3], out[i + 4]
		local bx, by, bz, bw = mae[i + 1], mae[i + 2], mae[i + 3], mae[i + 4]
		if ax * bx + ay * by + az * bz + aw * bw < 0 then
			bx, by, bz, bw = -bx, -by, -bz, -bw
		end
		local x, y, z, w = ax + (bx - ax) * wari, ay + (by - ay) * wari, az + (bz - az) * wari, aw + (bw - aw) * wari
		local nagasa = math.sqrt(x * x + y * y + z * z + w * w)
		if nagasa > 1e-6 then
			out[i + 1], out[i + 2], out[i + 3], out[i + 4] = x / nagasa, y / nagasa, z / nagasa, w / nagasa
		end
	end
	for i = Ugoki.KAITEN + 1, Ugoki.ATAI do
		out[i] += (mae[i] - out[i]) * wari
	end
end

-- 動き clip を始めてから t 秒の重み（0〜1）。IRI 秒で入り、終わりの DE 秒（clip の de があればその秒）で抜ける。範囲の外は 0。
-- tsuzuki は前の段から続けて始めたか（入りの溶かし込みをしない）。次の段へつなぐ動き（tsunagu）は終わりで抜けず、合図を待つ間
-- （TSUNAGI.MACHI）も 1 のまま。くり返す動き（ガード）は、行動が続く間ずっと 1 のまま
function Ugoki.omomiOf(clip: Clip, t: number, tsuzuki: boolean?): number
	local iri = if tsuzuki then 1 else math.clamp(t / Ugoki.IRI, 0, 1)
	if clip.loop then
		return if t < 0 then 0 else iri
	end
	if clip.tsunagu then
		return if t < 0 or t > clip.length + Ugoki.TSUNAGI.MACHI then 0 else iri
	end
	if t < 0 or t > clip.length then
		return 0
	end
	local de = math.clamp((clip.length - t) / (clip.de or Ugoki.DE), 0, 1)
	return math.min(iri, de)
end

return Ugoki
