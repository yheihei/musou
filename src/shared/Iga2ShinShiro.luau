--!strict
-- 伊賀2 の新しい配置（Iga2Shin）「伊賀の城 炎上」の城の見た目の部品の並び（#154 の PM判断 2026-11-21。本人「仮で置いてる
-- マップを本格的な城に」「伊賀1くらいのクオリティで、城のディテールをめっちゃ頑張ってかっこよく。夜にして炎上をはっきり
-- 表現」）。Roblox に依存しない。組み立ては Iga2ShinShiroKumitate.luau（サーバーの KukakuService.tsukuruShiro と、プレースへ
-- 置く道具 tools/place/iga2shin_kukaku.luau が同じ関数を呼ぶ）。
--
-- 灰箱の寸法と道筋を変えない
-- - 床は平らなまま（高低差は付けない。門の壁・外周の壁・地面の高さを読む処理が平らな床を前提にしている）
-- - 拠点・つながり・門の位置は配置の構成（Haichi.luau の Iga2Shin の shikenMejirushi）から読み、ここには持たない
-- - 全部品が見た目だけ（組む側が Anchored にし、CanCollide・CanTouch・CanQuery を切る。当たりは、今までどおりサーバーが置く
--   床・外周の壁・門の壁と扉・道の障壁が受け持つ。地面の高さを読む光線にも掛からない）
--
-- 見え方の前提（出撃の間は道の障壁が立つ。MichiShoheki.luau）
-- - 歩けるのは、拠点の範囲と、つながりの道の幅 40 だけ。その縁に高さ 17（丸い頂まで 19）の柵と石垣が立つ。プレイヤーと
--   カメラは通路と拠点の中にいて、塀の上（高さ 19 より上）と、通路の中の物しか見えない
-- - だから、通路の外の物（櫓・屋敷・蔵・松）は塀のすぐ裏に高く作り、屋根と炎を塀の上に出す。通路の中の物（篝火・灯籠・幟・
--   木戸）は、歩く所なので低く細くする（当たりは無い）
--
-- 置き場所の決まり（検査 Iga2ShinShiro.spec.luau が固定する）
-- - 大きい物（天守・櫓・屋敷・蔵・長屋・松・隅櫓・開かない門）は、通れる範囲の外
-- - 通路の中の小物は、道の中心線から KOMONO_AKI 以上離し、太さを KOMONO_FUTOSA までにする。木戸の笠木は道の上を渡るので、
--   扉の高さ（KABE_TAKASA）より上に付ける
-- - 門の口（幅は構成の haba）と道の上（中心から MICHI_AKI）には、扉の高さより下に物を置かない
-- - 拠点の範囲の中には、その拠点の物見櫓・旗・篝火だけを、道から一番遠い角の近くに置く（戦う広さを残す）
-- - 一の砦と八の砦の兵站だけのつながり（構成の heitanTsunagari）が二の門の壁を越える所に、開かない門を付ける（口は開けない）
-- - 明かり（PointLight）は AKARI_MAX まで、炎（ParticleEmitter の組）は HONOO_MAX まで。種類ごとに割り当てて組む
--
-- 屋根のくさびは、必ず kusabi（向きの決まりはそこに書く）を通す。切妻は yane、裳階は koshiyane
--
-- 門の線の決まり（#240 の PM判断 2026-12-03 17:10。Mon.luau の hashiOf・hashiKa・senOf）
-- - 同じ線（同じ z）に並ぶ門は、1 枚の壁に口が並ぶ。門ごとの壁の化粧は、隣の口との真ん中までを受け持ち（kabeHashiOf）、
--   隣の門の口を横切らない。隅櫓は線の両端に 1 つずつ（sumiMukiOf）、外周の壁の切れ目と曲輪の地面の帯は線ごとに数える
-- - 伊賀2 は線 1 本に門 1 つなので、並びは前と 1 部品も変わらない（検査が並びの印で確かめる）
-- - 部品の作り方と上の決まりは、末尾の dogu で、ほかの城の部品の表（伊賀3 の Iga3Shiro.luau）にも貸す
--
-- 終盤の延長（2026-11-27。九〜十一の砦・五の門・六の門を足し、脱出地点を北へ移して、区画の南北を 1300 から 2000 へ）
-- - 本人が見て承認した版（2026-11-21.6。プレースに置いてある城）の範囲の見た目を動かさないため、2 回に分けて組む。
--   1 回目は、承認した版の構成（Kosei の moto。koseiOf が MOTO の差から作る）で、前と同じ手順・同じ乱数の並びで全部を組む。
--   2 回目（encho）は、今の構成に合わなくなったまとまり（延長の道・拠点・門にかかる物、無くなった北の外周の壁、場所や軍の
--   変わった拠点の物）だけを外し、延長の分（新しい門の壁と櫓門と隅櫓、北の外周の壁、道の帯、拠点の物見櫓と旗、木戸）を足す
-- - 延長の範囲には、松・家・櫓・道沿いの明かりを散らさない（部品と明かりの数を抑える。飾りは後から）。炎と明かりは、新しい門の
--   両脇の篝火（門 1 つに 2 つ）だけを足し、ほかは 1 回目の割り当ての残りで賄う（残りが無ければ炭だけ）
-- - 区画は原点対称に広げたので、南の縁も 650 から 1000 へ動いた。南の外周の壁の化粧と、東西の化粧の南の端は、承認した版の
--   線（z 650）に残す（ハヤテの陣から南を見た景色を変えない。当たりの壁は z 1000 で、その間は道の障壁の外の空き地）
--
-- 炎上の手直し（2026-12-03。#253。本人「前にあった天守の炎上が見えなくなった」「めっちゃ攻められてる城感を出してほしい」）
-- - 3 回目（enjo）。2 回目までの並び（版 2026-11-27.1。enchoMadeOf）は、火を付け替える部品のほかは動かさない
-- - 通常のカメラ（俯角 15 度。Studio の実測 2026-12-03）に写るのは、操作キャラからの水平の距離 d の所で、仰角 19 度ほど
--   （高さ 8 + d × 0.34）まで。仰角 13 度（高さ 8 + d / 4.3）より上は HUD の文字が重なるが、透けて見える。
--   柵（高さ 19）や門の壁（27）は、近いとその向こうを隠す。だから火は、門の櫓の表（扉の高さのすぐ上か、遠くの拠点から
--   見せる門は屋根の棟）・天守の本陣の側の面・道の突き当たりの柵のすぐ外に、幅を広げて置く（炎の出る部品を横に長くする。
--   炎の数は増えない）。門の表の火は口と道の上にかかるので、煙は道の外の袖か、門の無い所の火からだけ上げる
-- - 炎と明かりの数の上限は変えない。通常のカメラにほぼ写らない隅櫓（区画の東西の端。道から 136 スタッド以上。見積もりでは、
--   通れる範囲のどこから正面に見ても高さ 0〜5.6 度）の火 4 つを外して回す

-- - 天守の火の付け替え（2026-12-04。版 2026-12-04.1）。炎は光を足す描き方なので、白い壁の手前では写らない（Studio の実測。
--   本陣の側の面に沿わせた前の版の火は、本陣からも道からも見分けられなかった）。上の重の屋根の火は動かさず、残りの 2 つを
--   体の外の、暗い空を背にする所へ出して大きくする: 本陣へ入る道が来る側の脇（三重目の高さ。煙つき）と、その反対の側の
--   本陣寄りの角（四重目の軒）。六の砦 → 七の砦の道は天守へまっすぐ向き、距離 150〜270 で HUD の文字より下に写る

-- - 炎の形の光る部品（2026-12-04。版 2026-12-04.2。#273）。低い画質では炎の粒が間引かれるので、天守の火 3 か所に Neon の
--   細長い舌を 4 つずつ立て、クライアントが大きさと透明度を揺らす（HONOO_KATA。明かりは足さない）

-- - 抜け道（2026-12-05。版 2026-12-05.1。#334。本人「落石地点一個ぐらい設けたい。終盤に8の砦の増援を遠回りさせるような
--   ところに」）。八の砦 → 七の砦のつながりと、三の門の壁（同じ線）の西の門を足した。4 回目（encho をもう 1 度）。
--   3 回目までの並び（版 2026-12-04.2）は、抜け道を足す前の構成（Kosei の mae。koseiOf が NUKEMICHI の差から作る）で組み、
--   抜け道にかかる物（道の上の蔵と松、道が増えて角の変わった八の砦と七の砦の物見櫓・旗・篝火）だけを外すか組み直す。
--   三の門の壁の化粧は、抜け道の門の口との真ん中で分け直し（三の門の側は口の周りの並びを保つ）、抜け道の門の壁・櫓門・
--   両脇の篝火と石灯籠・道の帯・木戸を足す。隅櫓は線の両端に前からある物のまま。炎と明かりの数の上限は、延長の門と同じく、
--   抜け道の門の両脇の篝火の 2 つ分だけ上げた

local Config = require("./Config")
local MichiShoheki = require("./MichiShoheki")
-- 門の線の決まり（同じ z に並ぶ門は 1 枚の壁。Mon.luau の hashiOf・hashiKa・senOf）。型の Mon（下）と名前を分ける
local MonKeisan = require("./Mon")
local ShiroHonoo = require("./ShiroHonoo")

local Iga2ShinShiro = {}

Iga2ShinShiro.VERSION = "2026-12-05.1"
Iga2ShinShiro.STAGE = "Iga2Shin"
Iga2ShinShiro.FOLDER = "Shiro"
Iga2ShinShiro.MARK = "Iga2ShinShiro"
-- 部品の数の上限。終盤の延長（2026-11-27）で 2600 から上げた: 承認した版 2472 から、延長の道と拠点にかかる 103 を外し、
-- 足した門 2 つの壁・櫓門・隅櫓 4 つ・北の外周の壁・拠点 4 つの物見櫓と旗・木戸で 549 を足して 2918。炎上の手直し
-- （2026-12-03）で、火 6 つ（隅櫓 4・一の門の屋根の端・天守の西）を外し、門の櫓の表と天守の本陣の側の面の火と
-- 燃えさし 9、道の突き当たりの焼け落ちた建物 13、篝火の炎 1 を足して 2935。抜け道（2026-12-05。#334）で 3000 から上げた:
-- 版 2026-12-04.2 の 2948 から、抜け道にかかる蔵 1 と松 2（19）と三の門の西の壁の 6 を外し、分け直した三の門の壁 6・
-- 抜け道の門の壁 36・櫓門 52・両脇の篝火と石灯籠 26・木戸 12・道の帯 3 を足して 3058
Iga2ShinShiro.BUHIN_MAX = 3100
-- 明かり（akari と honoo の PointLight）と炎（honoo）の数の上限。延長で、足した門 2 つの両脇の篝火の 4 つ分だけ上げた
-- （前は 60 と 45。延長のほかの物には炎も明かりも足していない。延長まで（2026-11-27.1）は明かり 62、炎 48）。炎上の手直し
-- （2026-12-03）でも上げていない（隅櫓の火 4 つを外して 5 つ足し、明かり 63、炎 49）。抜け道（2026-12-05。#334）で、
-- 抜け道の門の両脇の篝火の 2 つ分だけ上げた（前は 64 と 49。明かり 65、炎 51）
Iga2ShinShiro.AKARI_MAX = 66
Iga2ShinShiro.HONOO_MAX = 51

-- 門の壁（Config.luau の Mon 節）
Iga2ShinShiro.KABE_TAKASA = Config.Mon.Takasa
Iga2ShinShiro.KABE_ATSUSA = Config.Mon.Atsusa
-- 道の幅と、道の上に物を置かない半幅（スタッド）
Iga2ShinShiro.MICHI_HABA = 16
Iga2ShinShiro.MICHI_AKI = 10
-- 通路の中の小物の、道の中心線からの距離の下限と、太さ（水平の箱の辺）の上限
Iga2ShinShiro.KOMONO_AKI = 11
Iga2ShinShiro.KOMONO_FUTOSA = 3
-- 平たい物（地面の色・道）の厚み。この高さまでの物は、門の口・道・拠点の検査で数えない
Iga2ShinShiro.HIRATAI = 0.5

-- 配置の構成から読む形（Haichi.luau の ShikenMejirushi と HeitanTsunagari の写し）
export type Kyoten = { x: number, z: number, sizeX: number, sizeZ: number }
export type Tsunagari = { kyotenA: string, kyotenB: string, keiyuten: { { x: number, z: number } }? }
export type Mon = { id: string, x: number, z: number, haba: number, kyotenA: string?, kyotenB: string? }
export type Kosei = {
	-- 承認した版の構成（先にこの構成で組む。延長が無ければ nil。koseiOf が作る）
	moto: Kosei?,
	-- 抜け道（#334）を足す前の構成（延長と炎上の手直しまでをこの構成で組み、抜け道の差だけを後から足す。抜け道が
	-- 無ければ nil。koseiOf が作る）
	mae: Kosei?,
	kukakuSizeX: number,
	kukakuSizeZ: number,
	kyoten: { [string]: Kyoten },
	tsunagari: { Tsunagari },
	mon: { Mon },
	heitanTsunagari: { Tsunagari },
	-- 出撃地点（道の障壁の足場になる。省ける）
	shutsugeki: { { x: number, z: number } }?,
	-- サーバーが置き、誰かが近づく物の場所（兵器・罠の置物・拠点の中心からずれて出る将。Okiba.luau。道の障壁の足場になる。
	-- #283。省くと無し。伊賀2 の構成には付けない）
	okimono: { { id: string, x: number, z: number } }?,
	-- 道の外へ広がる平地（配置の欄 hiroba。道の障壁の範囲に足す。#710。省くと無し）
	hiroba: { { id: string, x: number, z: number, sizeX: number, sizeZ: number } }?,
	-- 通路の中の小物を置かない四角（{ x0, x1, z0, z1 }。サーバーが出撃のたびに置く物の周りと大火計地域。#283。省くと無し）
	sakeru: { { number } }?,
	-- 拠点 ID から引く、開始時の軍（Mikatagun・Tekigun）と本陣か
	gun: { [string]: string },
	honjin: { [string]: boolean },
}

-- 明かり（PointLight。Shadows は false）
export type Akari = { range: number, brightness: number, color: { number } }
-- 炎（炎・火の粉の ParticleEmitter と明かり。kemuri が true なら黒い煙も）
export type Honoo = { okisa: number, kemuri: boolean }

-- 紋の面（#351。陣幕・幟・旗に貼る紋。組む側が、部品の子に名前が Kamon.MEN の Decal を面ごとに作る。伊賀1 の景色の道具の
-- 紋の板と同じ作りで、正方形の面いっぱいに紋 1 つ）
export type MonMen = {
	-- 貼る面（NormalId の名前。Front・Back は部品のローカルの -Z・+Z の面）
	men: { string },
	-- 紋のクラン（Kamon.luau の表の鍵）。置く時に決めて替えない紋に書く。省くと空の面で組み、出撃している間、サーバーが
	-- 拠点の今の所属の軍の紋を貼る（部品の kyotenIro と一緒に使う）
	kamon: string?,
}

-- 貼る画像の 1 枚（#373。蜘蛛の巣など）。組む側が、部品の子に名前が HARI の Decal（tile があれば Texture）を面ごとに作る。
-- gazo は Config の ShiroHari 節の名前で、その ID が 0 の間は作らない（部品の板は置く）。iro は Color3（RGB）。
-- tile は Texture のくり返し { StudsPerTileU, StudsPerTileV, OffsetStudsU, OffsetStudsV }（省くと Decal で面いっぱいに 1 枚）
export type Hari = {
	-- 貼る面（NormalId の名前）
	men: { string },
	gazo: string,
	iro: { number },
	tile: { number }?,
}

-- 部品。位置は区画の中心からの x（東が +）・z（南が +）と、床の上の面からの高さ y（部品の中心）。
-- 向きは、上から見た回転 yaw、続けてローカルの X 軸まわりの pitch、ローカルの Z 軸まわりの roll（どれも度。
-- CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, roll)）
export type Buhin = {
	group: string,
	name: string,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	yaw: number,
	color: { number },
	material: string,
	-- 模様の材質（MaterialVariant）の名前（#349。表は Moyo.luau。省くと素の材質のまま。今は伊賀3 の表だけが付ける）
	materialVariant: string?,
	-- 形（省くと Block）。Wedge はローカルの +Z の側が高い端、Cylinder の軸はローカルの X
	shape: string?,
	pitch: number?,
	roll: number?,
	transparency: number?,
	-- 反射（水面。省くと 0）
	reflectance: number?,
	akari: Akari?,
	honoo: Honoo?,
	-- 遠くからも見せるまとまりか（まとまりの Model を Persistent にする）
	tooku: boolean?,
	-- 拠点の所属の軍の色で塗り替える部品の、拠点 ID（#351。組む側がタグ KyotenIro と Attribute の Kyoten を付け、出撃して
	-- いる間は KyotenService が今の所属の軍の色に塗る。省くと塗り替えない）
	kyotenIro: string?,
	-- 紋の面（#351。省くと無し）
	mon: MonMen?,
	-- 貼る画像（#373。重ねる順に並べる。省くと無し）
	hari: { Hari }?,
	-- 遠くでは粗い形で見せるまとまりか（#374。組む側が、まとまりの Model の LevelOfDetail を StreamingMesh にする）
	lod: boolean?,
}

-- まとまりの種類。名前の頭で決める（shuruiOf）
export type Shurui =
	"Hiratai"
	| "Jouheki"
	| "Yaguramon"
	| "AkazuNoMon"
	| "Sumiyagura"
	| "Tenshu"
	| "Yagura"
	| "Ie"
	| "Ki"
	| "Komono"
	| "Toride"
	| "Taika"
	| "Hori"
	| "Jin"
	| "Dogu"
	| "Kazari"
	| "Kiguchi"
	| "Take"
	| "Sawa"
	| "Kumonosu"
	| "Sasari"

local SHURUI: { { string } } = {
	{ "Jimen", "Hiratai" },
	{ "Michi", "Hiratai" },
	{ "SotoKabe", "Jouheki" },
	{ "Kabe", "Jouheki" },
	{ "Yaguramon", "Yaguramon" },
	{ "AkazuNoMon", "AkazuNoMon" },
	{ "Sumiyagura", "Sumiyagura" },
	{ "Tenshu", "Tenshu" },
	{ "Monomi", "Yagura" },
	{ "Nijuyagura", "Yagura" },
	{ "Yashiki", "Ie" },
	{ "Kura", "Ie" },
	{ "Nagaya", "Ie" },
	{ "Matsu", "Ki" },
	{ "MonAkari", "Komono" },
	{ "Kagaribi", "Komono" },
	{ "Toro", "Komono" },
	{ "Nobori", "Komono" },
	{ "Kido", "Komono" },
	{ "Toride", "Toride" },
	{ "Taika", "Taika" },
	-- 堀（水の板と岸の石。伊賀3 の甲賀の城。#283）
	{ "Hori", "Hori" },
	-- 拠点の陣の飾り（陣幕・幟・旗・陣太鼓。伊賀3 の甲賀の城。#351）
	{ "Jin", "Jin" },
	-- 陣・道・曲輪の小物（伊賀3 の甲賀の城。#347。Iga3Komono.luau）: 柵の内の面のすぐ内と道の端の低い道具（床几・置き盾・
	-- 竹束・俵・荷車・槍立て・井戸・逆茂木など）、建物に付く飾り（櫓門の鯱・狭間）、曲輪の口の木戸、竹、沢（流れ・岩・滝）
	{ "Dogu", "Dogu" },
	{ "Kazari", "Kazari" },
	{ "Kiguchi", "Kiguchi" },
	{ "Take", "Take" },
	{ "Sawa", "Sawa" },
	-- 罠の地域にかかる拠点の飾り（#373。WanaKazari.luau。蜘蛛の巣と糸）
	{ "Kumonosu", "Kumonosu" },
	-- 戦場に刺さった矢・刀・槍の塊（#374。Sasarimono.luau）
	{ "Sasari", "Sasari" },
}

-- 通れる範囲の外に置く、大きい物の種類
Iga2ShinShiro.OOKII = {
	AkazuNoMon = true,
	Sumiyagura = true,
	Tenshu = true,
	Yagura = true,
	Ie = true,
	Ki = true,
	Taika = true,
}

-- 炎の数の割り当て（種類ごと。合わせて HONOO_MAX 以内）と、炎のほかの明かりの数の割り当て（合わせて AKARI_MAX 以内）
local HONOO_WARIATE: { [string]: number } = {
	Tenshu = 3,
	Ie = 7,
	Sumiyagura = 4,
	Yagura = 5,
	Toride = 12,
	Mon = 9,
	Michi = 5,
}
local AKARI_WARIATE: { [string]: number } = {
	Toro = 12,
	Akazu = 2,
}

-- 色（RGB）
local ISHI = { 92, 92, 98 } -- 石垣
local ISHI_KOI = { 72, 72, 80 } -- 石垣の根（濃い）
local SHIKKUI = { 150, 152, 162 } -- 漆喰の壁（夜の露出で白く飛ばない明るさ。画面で合わせた）
local SHIKKUI_SUSU = { 104, 98, 94 } -- 煤けた漆喰
local KAWARA = { 52, 54, 60 } -- 瓦
local KI = { 96, 66, 42 } -- 木
local KI_KOI = { 62, 42, 30 } -- 濃い木
local KOGE = { 38, 30, 26 } -- 燃えた木（黒に近い茶）
local TETSU = { 30, 30, 34 } -- 鉄
local KIN = { 212, 170, 60 } -- 金（鯱・金具）
local MADO = { 24, 22, 26 } -- 狭間・暗い窓
local TOMOSHIBI = { 196, 92, 30 } -- 窓の灯り（Neon。明るい色は白い板に見える）
local OKIBI = { 226, 84, 26 } -- 炭・燃えさし（Neon）
local HI_AKARI = { 255, 150, 70 } -- 炎の明かり
local TORO_AKARI = { 255, 180, 110 } -- 灯籠の明かり
local MIKI = { 78, 58, 42 } -- 松の幹
local HA = { { 34, 66, 44 }, { 40, 78, 50 }, { 30, 58, 42 }, { 46, 72, 40 } } -- 松の葉
local TSUCHI = { 150, 126, 96 } -- 三の丸の土
local JARI = { 168, 162, 150 } -- 二の丸の砂利
local ISHIDATAMI = { 128, 128, 134 } -- 本丸の石畳
local MICHI = { 118, 102, 82 } -- 道
local HATA: { [string]: { number } } = { Mikatagun = { 60, 110, 200 }, Tekigun = { 190, 50, 45 } }
local HATA_HOKA = { 200, 200, 200 }

-- 道の障壁の寸法（Config.luau の MichiShoheki 節）
local SAKU_ATSUSA = Config.MichiShoheki.Atsusa
-- 大きい物を、通れる範囲の縁から離す距離（柵の厚みの外に隙間を残す）
local OOKII_YOYU = SAKU_ATSUSA + 2
-- 大きい物を、区画の縁（外周の壁の化粧の内側）と門の壁の線から離す距離
local SOTO_AKI = 9
local MON_AKI = 13
-- 櫓門の口の端から、袖の石の台の外の端までの幅
local MON_SODE = 14.5
-- 開かない門の扉の幅
local AKAZU_HABA = 36
-- 隅櫓の一辺と、区画の縁から中心までの距離
local SUMI_HABA = 24
local SUMI_OKU = 14

type Opt = {
	yaw: number?,
	pitch: number?,
	roll: number?,
	shape: string?,
	transparency: number?,
	reflectance: number?,
	akari: Akari?,
	honoo: Honoo?,
	tooku: boolean?,
	kyotenIro: string?,
	mon: MonMen?,
	hari: { Hari }?,
}

type Ten = { x: number, z: number }
type Sen = { ax: number, az: number, bx: number, bz: number }
type Michisuji = { a: string, b: string, ten: { Ten } }
type Ayumi = { x: number, z: number, dx: number, dz: number }

-- 組んでいる間の状態
export type Kumi = {
	list: { Buhin },
	kazu: { [string]: number },
	kosei: Kosei,
	ids: { string },
	monList: { Mon },
	hani: MichiShoheki.TsukoHani,
	sen: { Sen },
	suji: { Michisuji },
	-- 置いた大きい物の水平の箱（x0, x1, z0, z1）
	sumi: { { number } },
	rand: () -> number,
	-- 炎と明かりの、種類ごとの残りの数
	honoo: { [string]: number },
	akari: { [string]: number },
	-- まとまりの名前に付ける通し番号
	bango: { [string]: number },
	-- 敷いた道の帯の数（上の面の高さをずらす）
	michiKazu: number,
	-- 木戸のまとまりの名前から引く、その木戸の立つ道筋（sujiKeyOf）
	kidoSuji: { [string]: string },
}

-- 枠。水平の位置 (x, z) と向き yaw（度）を持つ局所の座標。u は枠の右（yaw 0 で東）、v は枠の手前（yaw 0 で南）
export type Waku = { k: Kumi, group: string, x: number, z: number, yaw: number, c: number, s: number, tooku: boolean }

local function round(value: number): number
	return math.floor(value * 1000 + 0.5) / 1000
end

-- 決め打ちの乱数（0 以上 1 未満）。Roblox の Random は Lune に無いので、同じ並びを両方で出せる線形合同法を使う
local function ransu(tane: number): () -> number
	local s = tane % 2147483647
	if s <= 0 then
		s += 2147483646
	end
	return function(): number
		s = (s * 48271) % 2147483647
		return (s - 1) / 2147483646
	end
end

-- 部品の向きの行列（3 × 3。列がローカルの X・Y・Z の向き）。Ry(yaw) · Rx(pitch) · Rz(roll)
local function kaitenOf(buhin: Buhin): (number, number, number, number, number, number, number, number, number)
	local a, b, c = math.rad(buhin.yaw), math.rad(buhin.pitch or 0), math.rad(buhin.roll or 0)
	local ca, sa = math.cos(a), math.sin(a)
	local cb, sb = math.cos(b), math.sin(b)
	local cc, sc = math.cos(c), math.sin(c)
	return ca * cc + sa * sb * sc,
		-ca * sc + sa * sb * cc,
		sa * cb,
		cb * sc,
		cb * cc,
		-sb,
		-sa * cc + ca * sb * sc,
		sa * sc + ca * sb * cc,
		ca * cb
end

-- 部品の水平の箱（軸に平行な外接の四角）。傾けた部品（pitch・roll）も外接の箱で数える
function Iga2ShinShiro.hakoOf(buhin: Buhin): (number, number, number, number)
	local r11, r12, r13, _, _, _, r31, r32, r33 = kaitenOf(buhin)
	local hx = (math.abs(r11) * buhin.sx + math.abs(r12) * buhin.sy + math.abs(r13) * buhin.sz) / 2
	local hz = (math.abs(r31) * buhin.sx + math.abs(r32) * buhin.sy + math.abs(r33) * buhin.sz) / 2
	return buhin.x - hx, buhin.x + hx, buhin.z - hz, buhin.z + hz
end

-- 部品の下の端と上の端の高さ（外接の箱）
function Iga2ShinShiro.takasaOf(buhin: Buhin): (number, number)
	local _, _, _, r21, r22, r23 = kaitenOf(buhin)
	local hy = (math.abs(r21) * buhin.sx + math.abs(r22) * buhin.sy + math.abs(r23) * buhin.sz) / 2
	return buhin.y - hy, buhin.y + hy
end

-- まとまりの種類（名前の頭で決める。どれにも当たらなければ nil）
function Iga2ShinShiro.shuruiOf(group: string): Shurui?
	for _, item in SHURUI do
		if string.sub(group, 1, #item[1]) == item[1] then
			return item[2] :: any
		end
	end
	return nil
end

-- 部品の数（全体・種類ごと）と、明かり・炎・煙の数
function Iga2ShinShiro.kazuOf(list: { Buhin }): {
	buhin: number,
	akari: number,
	honoo: number,
	kemuri: number,
	shurui: { [string]: number },
}
	local result = { buhin = #list, akari = 0, honoo = 0, kemuri = 0, shurui = {} :: { [string]: number } }
	for _, buhin in list do
		local shurui = Iga2ShinShiro.shuruiOf(buhin.group) or "Fumei"
		result.shurui[shurui] = (result.shurui[shurui] or 0) + 1
		if buhin.honoo or buhin.akari then
			result.akari += 1
		end
		if buhin.honoo then
			result.honoo += 1
			if buhin.honoo.kemuri then
				result.kemuri += 1
			end
		end
	end
	return result
end

--------------------------------------------------------------------------------------------------------------------
-- 置く
--------------------------------------------------------------------------------------------------------------------

-- 部品を 1 つ足す。y は部品の中心の高さ。同じまとまりの同じ名前には、2 つ目から番号を付ける
local function oku(
	k: Kumi,
	group: string,
	name: string,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	color: { number },
	material: string,
	opt: Opt?
)
	local key = `{group}/{name}`
	local n = (k.kazu[key] or 0) + 1
	k.kazu[key] = n
	local o: Opt = opt or {}
	table.insert(k.list, {
		group = group,
		name = if n > 1 then `{name}{n}` else name,
		x = round(x),
		y = round(y),
		z = round(z),
		sx = round(sx),
		sy = round(sy),
		sz = round(sz),
		yaw = round(o.yaw or 0),
		color = color,
		material = material,
		shape = o.shape,
		pitch = if o.pitch and o.pitch ~= 0 then round(o.pitch) else nil,
		roll = if o.roll and o.roll ~= 0 then round(o.roll) else nil,
		transparency = o.transparency,
		reflectance = o.reflectance,
		akari = o.akari,
		honoo = o.honoo,
		tooku = o.tooku,
		kyotenIro = o.kyotenIro,
		mon = o.mon,
		hari = o.hari,
	})
end

local function wakuOf(k: Kumi, group: string, x: number, z: number, yaw: number, tooku: boolean?): Waku
	local rad = math.rad(yaw)
	return { k = k, group = group, x = x, z = z, yaw = yaw, c = math.cos(rad), s = math.sin(rad), tooku = tooku == true }
end

-- 枠の中の (u, v) の、区画の中の位置
local function sekai(w: Waku, u: number, v: number): (number, number)
	return w.x + u * w.c + v * w.s, w.z - u * w.s + v * w.c
end

-- 同じまとまりの中で重ならない名前（屋根の組に使う）
local function namaeOf(w: Waku, name: string): string
	local key = `{w.group}/#{name}`
	local n = (w.k.kazu[key] or 0) + 1
	w.k.kazu[key] = n
	return if n > 1 then `{name}{n}` else name
end

-- 箱。枠の中の (u, v) を中心に、下の端 y0 から高さ sy。opt.yaw は枠の中での回転
local function hako(
	w: Waku,
	name: string,
	u: number,
	y0: number,
	v: number,
	su: number,
	sy: number,
	sv: number,
	color: { number },
	material: string,
	opt: Opt?
)
	local x, z = sekai(w, u, v)
	local o: Opt = opt or {}
	oku(w.k, w.group, name, x, y0 + sy / 2, z, su, sy, sv, color, material, {
		yaw = w.yaw + (o.yaw or 0),
		pitch = o.pitch,
		roll = o.roll,
		shape = o.shape,
		transparency = o.transparency,
		reflectance = o.reflectance,
		akari = o.akari,
		honoo = o.honoo,
		tooku = if w.tooku then true else nil,
		kyotenIro = o.kyotenIro,
		mon = o.mon,
		hari = o.hari,
	})
end

-- 縦の円柱（下の端 y0 から高さ takasa、直径 d）。円柱の軸はローカルの X なので、roll 90 で立てる
local function tate(
	w: Waku,
	name: string,
	u: number,
	y0: number,
	v: number,
	d: number,
	takasa: number,
	color: { number },
	material: string
)
	local x, z = sekai(w, u, v)
	oku(w.k, w.group, name, x, y0 + takasa / 2, z, takasa, d, d, color, material, {
		shape = "Cylinder",
		roll = 90,
		tooku = if w.tooku then true else nil,
	})
end

-- 球（中心の高さ y、直径 d）
local function tama(
	w: Waku,
	name: string,
	u: number,
	y: number,
	v: number,
	d: number,
	color: { number },
	material: string
)
	local x, z = sekai(w, u, v)
	oku(w.k, w.group, name, x, y, z, d, d, d, color, material, {
		shape = "Ball",
		tooku = if w.tooku then true else nil,
	})
end

-- 2 点を結ぶ棒（太さ futosa。shape を省くと角材、"Cylinder" で丸太）。部品のローカルの X を 2 点の向きに合わせる:
-- Ry(yaw) · Rz(roll) でローカルの X は (cos roll · cos yaw, sin roll, -cos roll · sin yaw) を向く
local function bo(
	w: Waku,
	name: string,
	u1: number,
	y1: number,
	v1: number,
	u2: number,
	y2: number,
	v2: number,
	futosa: number,
	color: { number },
	material: string,
	shape: string?
)
	local x1, z1 = sekai(w, u1, v1)
	local x2, z2 = sekai(w, u2, v2)
	local dx, dy, dz = x2 - x1, y2 - y1, z2 - z1
	local yoko = math.sqrt(dx * dx + dz * dz)
	local nagasa = math.sqrt(yoko * yoko + dy * dy)
	oku(w.k, w.group, name, (x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2, nagasa, futosa, futosa, color, material, {
		yaw = if yoko > 1e-6 then math.deg(math.atan2(-dz, dx)) else 0,
		roll = math.deg(math.atan2(dy, yoko)),
		shape = shape,
		tooku = if w.tooku then true else nil,
	})
end

-- くさび（屋根の片流れ 1 枚）。全部の屋根がここを通る。
-- 向きの決まり: Part の Shape = Wedge は、ローカルの +Z の側が高い端で、-Z へ向かって下がる（幅はローカルの X、高さは Y）。
-- 伊賀1 の民家の屋根（tools/place/iga1_keshiki.luau の minkaOf）と同じ。CFrame.Angles(0, yaw, 0) でローカルの +Z は
-- (sin yaw, 0, cos yaw) を向く。
-- muki（度）は、枠の中で高い端が向く向き: 0 で +v、90 で +u、180 で -v、-90 で -u。
-- (u, v) はくさびの中心、y0 は下の端、haba は高い端に沿った幅、okuyuki は流れの向きの長さ
local function kusabi(
	w: Waku,
	name: string,
	u: number,
	y0: number,
	v: number,
	haba: number,
	takasa: number,
	okuyuki: number,
	muki: number,
	color: { number },
	material: string
)
	hako(w, name, u, y0, v, haba, takasa, okuyuki, color, material, { yaw = muki, shape = "Wedge" })
end

type YaneOpt = {
	-- 反り（裾の緩い流れに、棟の側の急な流れを重ねる）
	sori: boolean?,
	-- 片側だけ残す（1 は流れの + の側の A、-1 は - の側の B。焼け落ちた屋根）
	kata: number?,
	-- 妻（三角の壁）の色。付ける端は tsumaHashi（1 は棟の + の端、-1 は - の端、省くと両端）
	tsuma: { number }?,
	tsumaHashi: number?,
	-- 棟の両端の鬼瓦
	oni: boolean?,
}

-- 切妻の屋根。(u, v) は棟の真ん中の真下、y0 は軒の高さ、nagasa は棟に沿った長さ、okuyuki は両方の流れを合わせた奥行き、
-- takasa は軒から棟までの高さ。mune（度）は棟の向き: 0 で枠の u、90 で枠の v に沿う。
-- 棟の向きは (cos mune, -sin mune)、流れの + の側は (sin mune, cos mune)。+ の側のくさび（A）は高い端を - へ（muki = mune + 180）、
-- - の側のくさび（B）は高い端を + へ（muki = mune）向け、2 枚の高い端が棟で合う
local function yane(
	w: Waku,
	name: string,
	u: number,
	y0: number,
	v: number,
	nagasa: number,
	okuyuki: number,
	takasa: number,
	mune: number,
	color: { number },
	material: string,
	opt: YaneOpt?
)
	local o: YaneOpt = opt or {}
	local base = namaeOf(w, name)
	local rad = math.rad(mune)
	local cm, sm = math.cos(rad), math.sin(rad)
	local tsumaNamae = ""
	local function tsui(
		nm: string,
		du: number,
		ng: number,
		ok: number,
		tk: number,
		yy: number,
		iro: { number },
		mat: string
	)
		for _, gawa in { 1, -1 } do
			-- 片側だけ残すのは流れ（棟の側と裾）。妻の三角の壁は両側とも残す
			if nm == tsumaNamae or o.kata == nil or o.kata == gawa then
				kusabi(
					w,
					nm .. (if gawa > 0 then "A" else "B"),
					u + du * cm + gawa * (ok / 4) * sm,
					yy,
					v - du * sm + gawa * (ok / 4) * cm,
					ng,
					tk,
					ok / 2,
					mune + (if gawa > 0 then 180 else 0),
					iro,
					mat
				)
			end
		end
	end
	if o.sori then
		-- 裾（緩い流れ）。片側だけ残すときは裾も落とす（焼け落ちた側に、垂木と燃えさしが見える）
		tsui(`{base}Suso`, 0, nagasa, okuyuki, takasa * 0.5, y0, color, material)
		tsui(base, 0, nagasa, okuyuki * 0.66, takasa, y0, color, material)
	else
		tsui(base, 0, nagasa, okuyuki, takasa, y0, color, material)
	end
	hako(w, `{base}Mune`, u, y0 + takasa - 0.35, v, nagasa + 0.8, 0.9, 1.2, color, material, { yaw = mune })
	if o.oni then
		for _, hashi in { 1, -1 } do
			local d = hashi * (nagasa / 2 + 0.3)
			hako(
				w,
				`{base}Oni`,
				u + d * cm,
				y0 + takasa - 0.4,
				v - d * sm,
				0.8,
				1.9,
				1.7,
				color,
				material,
				{ yaw = mune }
			)
		end
	end
	local tsuma = o.tsuma
	if tsuma then
		for _, hashi in { 1, -1 } do
			if o.tsumaHashi == nil or o.tsumaHashi == hashi then
				tsumaNamae = `{base}Tsuma{if hashi > 0 then "P" else "M"}`
				tsui(
					tsumaNamae,
					hashi * (nagasa / 2 + 0.05),
					0.4,
					okuyuki * 0.6,
					takasa * 0.6,
					y0 + takasa * 0.1,
					tsuma,
					"Plaster"
				)
			end
		end
	end
end

-- 裳階（体の四方へ流れる屋根）。(u, v) は体の中心、y0 は軒の高さ。外の縁は sotoU × sotoV、内（上の体）は uchiU × uchiV。
-- 手前（+v）と奥（-v）のくさびが幅いっぱいに渡り、右（+u）と左（-u）のくさびがその間に入る。どれも高い端を体へ向ける
local function koshiyane(
	w: Waku,
	name: string,
	u: number,
	y0: number,
	v: number,
	sotoU: number,
	sotoV: number,
	uchiU: number,
	uchiV: number,
	takasa: number,
	color: { number },
	material: string
)
	local base = namaeOf(w, name)
	-- 体へ 0.6 だけ食い込ませる
	local okuU = (sotoU - uchiU) / 2 + 0.6
	local okuV = (sotoV - uchiV) / 2 + 0.6
	kusabi(w, `{base}Mae`, u, y0, v + sotoV / 2 - okuV / 2, sotoU, takasa, okuV, 180, color, material)
	kusabi(w, `{base}Ushiro`, u, y0, v - sotoV / 2 + okuV / 2, sotoU, takasa, okuV, 0, color, material)
	local yoko = sotoV - 2 * okuV + 0.4
	kusabi(w, `{base}Migi`, u + sotoU / 2 - okuU / 2, y0, v, yoko, takasa, okuU, -90, color, material)
	kusabi(w, `{base}Hidari`, u - sotoU / 2 + okuU / 2, y0, v, yoko, takasa, okuU, 90, color, material)
end

-- 軒の四隅の反り（隅を少し持ち上げた薄い板）。(u, v) は軒の中心、y0 は軒の板の下の端。板の内の角は軒の板の中に
-- 収め（下へはみ出さない）、外の角だけを軒の上へ 1.4 ほど持ち上げる
local function sumiSori(
	w: Waku,
	name: string,
	u: number,
	y0: number,
	v: number,
	sotoU: number,
	sotoV: number,
	color: { number },
	material: string
)
	local okisa = math.min(5, sotoU / 3, sotoV / 3)
	for _, kado in { { 1, 1 }, { 1, -1 }, { -1, -1 }, { -1, 1 } } do
		-- roll + で +u の側が上がり、pitch - で +v の側が上がる
		hako(
			w,
			name,
			u + kado[1] * (sotoU / 2 - okisa / 2 + 0.4),
			y0 + 0.9,
			v + kado[2] * (sotoV / 2 - okisa / 2 + 0.4),
			okisa,
			0.5,
			okisa,
			color,
			material,
			{ roll = kado[1] * 11, pitch = -kado[2] * 11 }
		)
	end
end

-- 炎を 1 つ足す（見えない 1 スタッドの部品に honoo）。種類ごとの割り当てが残っていなければ足さずに false
local function hiOku(
	w: Waku,
	shurui: string,
	u: number,
	y: number,
	v: number,
	okisa: number,
	kemuri: boolean,
	akari: Akari?
): boolean
	local nokori = w.k.honoo[shurui] or 0
	if nokori <= 0 then
		return false
	end
	w.k.honoo[shurui] = nokori - 1
	hako(w, "Hi", u, y - 0.5, v, 1, 1, 1, OKIBI, "SmoothPlastic", {
		transparency = 1,
		honoo = { okisa = okisa, kemuri = kemuri },
		akari = akari,
	})
	return true
end

--------------------------------------------------------------------------------------------------------------------
-- 通れる範囲と置き場所
--------------------------------------------------------------------------------------------------------------------

-- 点から、つながりの道の中心線までの距離
local function senKyori(k: Kumi, x: number, z: number): number
	local best = math.huge
	for _, s in k.sen do
		local dx, dz = s.bx - s.ax, s.bz - s.az
		local nagasa2 = dx * dx + dz * dz
		local t = if nagasa2 > 0 then math.clamp(((x - s.ax) * dx + (z - s.az) * dz) / nagasa2, 0, 1) else 0
		local px, pz = s.ax + dx * t - x, s.az + dz * t - z
		best = math.min(best, math.sqrt(px * px + pz * pz))
	end
	return best
end

-- 点から、通れる範囲（道の障壁の四角の和）までの距離（中なら 0）
local function tsuroKyori(k: Kumi, x: number, z: number): number
	local best = math.huge
	for _, s in k.hani.shikaku do
		local dx, dz = x - s.x, z - s.z
		local du = math.max(math.abs(dx * s.ux + dz * s.uz) - s.hu, 0)
		local dv = math.max(math.abs(-dx * s.uz + dz * s.ux) - s.hv, 0)
		best = math.min(best, math.sqrt(du * du + dv * dv))
	end
	return best
end

-- 向きのある四角（中心 (x, z)、yaw、枠の u の幅 su・v の幅 sv）の水平の外接の箱
local function sotoHako(x: number, z: number, su: number, sv: number, yaw: number): (number, number, number, number)
	local rad = math.rad(yaw)
	local c, s = math.abs(math.cos(rad)), math.abs(math.sin(rad))
	local hx, hz = (su * c + sv * s) / 2, (su * s + sv * c) / 2
	return x - hx, x + hx, z - hz, z + hz
end

-- 大きい物（中心 (x, z)、yaw、枠の u の幅 su・v の幅 sv の四角）を置けるか: 外接の箱が区画の縁と門の壁の線から離れ、
-- 置いた物の箱と sukima より近く重ならず、四角のどこも通れる範囲から yoyu 以上離れている（四角の縁と中を 2.5 スタッド
-- おきに測る）。置けたら外接の箱を覚える
local function okeru(
	k: Kumi,
	x: number,
	z: number,
	su: number,
	sv: number,
	yaw: number,
	yoyu: number,
	sukima: number
): boolean
	local x0, x1, z0, z1 = sotoHako(x, z, su, sv, yaw)
	local hanX, hanZ = k.kosei.kukakuSizeX / 2, k.kosei.kukakuSizeZ / 2
	if x0 < -hanX + SOTO_AKI or x1 > hanX - SOTO_AKI or z0 < -hanZ + SOTO_AKI or z1 > hanZ - SOTO_AKI then
		return false
	end
	for _, mon in k.monList do
		if z0 < mon.z + MON_AKI and z1 > mon.z - MON_AKI then
			return false
		end
	end
	for _, s in k.sumi do
		if x0 < s[2] + sukima and x1 > s[1] - sukima and z0 < s[4] + sukima and z1 > s[3] - sukima then
			return false
		end
	end
	local rad = math.rad(yaw)
	local c, s = math.cos(rad), math.sin(rad)
	local nu = math.max(1, math.ceil(su / 2.5))
	local nv = math.max(1, math.ceil(sv / 2.5))
	for i = 0, nu do
		for j = 0, nv do
			if i == 0 or i == nu or j == 0 or j == nv or (i % 2 == 0 and j % 2 == 0) then
				local u, v = su * (i / nu - 0.5), sv * (j / nv - 0.5)
				if tsuroKyori(k, x + u * c + v * s, z - u * s + v * c) < yoyu then
					return false
				end
			end
		end
	end
	table.insert(k.sumi, { x0, x1, z0, z1 })
	return true
end

-- 通路の中の小物（半径 hankei）を置けるか: 通れる範囲の中（縁から離れている）、道の中心線から KOMONO_AKI 以上、
-- どの拠点の範囲の中でもなく、門の口の前後でもない
local function komonoOk(k: Kumi, x: number, z: number, hankei: number): boolean
	if senKyori(k, x, z) < Iga2ShinShiro.KOMONO_AKI + hankei + 0.2 then
		return false
	end
	if not MichiShoheki.contains(k.hani, x, z, hankei + 0.5) then
		return false
	end
	for _, id in k.ids do
		local item = k.kosei.kyoten[id]
		if math.abs(x - item.x) < item.sizeX / 2 + hankei and math.abs(z - item.z) < item.sizeZ / 2 + hankei then
			return false
		end
	end
	for _, mon in k.monList do
		if math.abs(x - mon.x) < mon.haba / 2 + hankei and math.abs(z - mon.z) < 12 + hankei then
			return false
		end
	end
	-- サーバーが出撃のたびに置く物の周りと大火計地域（構成の sakeru。#283）
	for _, s in k.kosei.sakeru or {} do
		if x > s[1] - hankei and x < s[2] + hankei and z > s[3] - hankei and z < s[4] + hankei then
			return false
		end
	end
	return true
end

local function bangoOf(k: Kumi, name: string): number
	local n = (k.bango[name] or 0) + 1
	k.bango[name] = n
	return n
end

-- 道筋の見分け（両端の拠点と、通る点）
local function sujiKeyOf(suji: Michisuji): string
	local ten: { string } = {}
	for _, p in suji.ten do
		table.insert(ten, `{p.x},{p.z}`)
	end
	return `{suji.a}_{suji.b}:{table.concat(ten, ";")}`
end

-- 道筋を kankaku おきに歩いた点（位置と進む向き）
local function ayumu(ten: { Ten }, kankaku: number): { Ayumi }
	local result: { Ayumi } = {}
	local amari = 0
	for index = 1, #ten - 1 do
		local p, q = ten[index], ten[index + 1]
		local dx, dz = q.x - p.x, q.z - p.z
		local nagasa = math.sqrt(dx * dx + dz * dz)
		if nagasa > 1e-6 then
			local ux, uz = dx / nagasa, dz / nagasa
			local t = amari
			while t <= nagasa do
				table.insert(result, { x = p.x + ux * t, z = p.z + uz * t, dx = ux, dz = uz })
				t += kankaku
			end
			amari = t - nagasa
		end
	end
	return result
end

--------------------------------------------------------------------------------------------------------------------
-- 通路の中の小物
--------------------------------------------------------------------------------------------------------------------

-- 篝火（三脚の鉄の足・籠・炭・炎）。枠の原点が足元。炎の割り当てが無ければ炭だけ
local function kagaribi(w: Waku, shurui: string)
	for index = 0, 2 do
		local kaku = index * math.pi * 2 / 3 + 0.5
		bo(w, "Ashi", math.cos(kaku) * 1.05, 0, math.sin(kaku) * 1.05, 0, 3.9, 0, 0.28, TETSU, "Metal", "Cylinder")
	end
	tate(w, "Kago", 0, 3.6, 0, 2.2, 1.2, TETSU, "Metal")
	tate(w, "Sumi", 0, 4.7, 0, 1.8, 0.3, OKIBI, "Neon")
	hiOku(w, shurui, 0, 5.7, 0, 1, false, { range = 28, brightness = 2, color = HI_AKARI })
end

-- 石灯籠。枠の原点が足元。tomosu なら PointLight を付ける（付けなくても火袋は Neon で光る）
local function toro(w: Waku, tomosu: boolean)
	hako(w, "Dai", 0, 0, 0, 2.6, 1, 2.6, ISHI, "Slate")
	tate(w, "Sao", 0, 1, 0, 1.2, 3.2, ISHI, "Slate")
	hako(w, "Chudai", 0, 4.2, 0, 2.8, 0.6, 2.8, ISHI, "Slate")
	hako(w, "Hibukuro", 0, 4.8, 0, 1.8, 1.6, 1.8, TOMOSHIBI, "Neon", {
		transparency = 0.15,
		akari = if tomosu then { range = 20, brightness = 1.4, color = TORO_AKARI } else nil,
	})
	hako(w, "Kasa", 0, 6.4, 0, 3, 0.6, 3, ISHI_KOI, "Slate")
	hako(w, "Kasa", 0, 7, 0, 1.9, 0.5, 1.9, ISHI_KOI, "Slate")
	tama(w, "Hoju", 0, 7.85, 0, 0.7, ISHI, "Slate")
end

-- 幟。枠の原点が竿の足元。布は +u の側へ出る
local function nobori(w: Waku, takasa: number, iro: { number })
	local nuno = takasa * 0.52
	tate(w, "Sao", 0, 0, 0, 0.4, takasa, KI_KOI, "Wood")
	hako(w, "Yoko", 1.25, takasa - 0.7, 0, 2.9, 0.25, 0.25, KI_KOI, "Wood")
	hako(w, "Nuno", 1.45, takasa - 0.8 - nuno, 0, 2.5, nuno, 0.15, iro, "Fabric")
end

-- 拠点の入口の木戸（道の両脇の柱と、道の上を渡る貫と笠木。扉は付けない）。枠の u が道を横切る向き。
-- 貫と笠木は道の上を渡るので、扉の高さより上に付ける
local function kido(w: Waku, hanHaba: number)
	local ue = Iga2ShinShiro.KABE_TAKASA
	for _, muki in { -1, 1 } do
		tate(w, "Hashira", muki * hanHaba, 0, 0, 2, ue + 2.2, KI_KOI, "Wood")
		tate(w, "Nemaki", muki * hanHaba, 0, 0, 2.8, 1.4, ISHI, "Slate")
	end
	hako(w, "Nuki", 0, ue + 0.3, 0, hanHaba * 2 + 3, 1.1, 1.2, KI, "Wood")
	hako(w, "Kasagi", 0, ue + 2.2, 0, hanHaba * 2 + 6, 1.5, 2.4, KI_KOI, "Wood")
end

--------------------------------------------------------------------------------------------------------------------
-- 櫓
--------------------------------------------------------------------------------------------------------------------

-- 木の物見櫓。枠の原点が足元の真ん中、takasa は床の高さ。yake なら焼けて傾き、屋根が落ちている
local function monomi(w: Waku, takasa: number, yake: boolean, shurui: string, moeru: boolean)
	local ki = if yake then KOGE else KI
	-- 傾き（床の高さでの、上の端のずれ）
	local zu, zv = if yake then takasa * 0.09 else 0, if yake then takasa * 0.05 else 0
	for _, a in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
		bo(w, "Ashi", a[1] * 4.3, 0, a[2] * 4.3, a[1] * 3.5 + zu, takasa, a[2] * 3.5 + zv, 1.1, ki, "Wood")
	end
	local ny = takasa * 0.46
	local nu, nv = zu * 0.46, zv * 0.46
	for _, muki in { -1, 1 } do
		hako(w, "Nuki", nu, ny, nv + muki * 3.95, 8.2, 0.6, 0.6, ki, "Wood")
		hako(w, "Nuki", nu + muki * 3.95, ny, nv, 8.2, 0.6, 0.6, ki, "Wood", { yaw = 90 })
	end
	bo(w, "Sujikai", -4.2, 0.8, 4.35, 3.7 + nu, ny, 4 + nv, 0.5, ki, "Wood")
	bo(w, "Sujikai", 4.35, 0.8, 4.2, 4 + nu, ny, -3.7 + nv, 0.5, ki, "Wood")
	if not yake then
		hako(w, "Yuka", 0, takasa, 0, 9.4, 0.8, 9.4, ki, "WoodPlanks")
		for _, muki in { -1, 1 } do
			hako(w, "Te", 0, takasa + 0.8, muki * 4.5, 9.4, 2.2, 0.4, ki, "WoodPlanks")
			hako(w, "Te", muki * 4.5, takasa + 0.8, 0, 0.4, 2.2, 9.4, ki, "WoodPlanks")
		end
		for _, a in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
			hako(w, "Bashira", a[1] * 4.2, takasa + 0.8, a[2] * 4.2, 0.5, 5.2, 0.5, ki, "Wood")
		end
		hako(w, "Noki", 0, takasa + 6, 0, 12.6, 0.4, 12.6, KI_KOI, "WoodPlanks")
		yane(w, "Yane", 0, takasa + 6.4, 0, 12.6, 12.6, 3.8, 0, KAWARA, "Slate")
		return
	end
	-- 焼けた姿: 傾いた床、残った手すりと柱、落ちた梁、燃えさし
	local roll = -math.deg(math.atan2(zu, takasa))
	local pitch = math.deg(math.atan2(zv, takasa))
	hako(w, "Yuka", zu, takasa, zv, 9.4, 0.8, 9.4, KOGE, "WoodPlanks", { roll = roll, pitch = pitch })
	hako(w, "Te", zu, takasa + 0.8, zv - 4.5, 9.4, 2.2, 0.4, KOGE, "WoodPlanks", { roll = roll, pitch = pitch })
	bo(w, "Bashira", zu - 4.2, takasa + 0.8, zv - 4.2, zu - 3.4, takasa + 5.6, zv - 4.8, 0.5, KOGE, "Wood")
	bo(w, "Bashira", zu + 4.2, takasa + 0.6, zv - 4.2, zu + 5.4, takasa + 4.4, zv - 3.6, 0.5, KOGE, "Wood")
	bo(w, "Ochi", 5.2, 0.5, -4, -1.5, 0.5, 5.4, 0.9, KOGE, "Wood")
	bo(w, "Ochi", -5, 0.4, -2, 0.5, 3.6, -5.2, 0.8, KOGE, "Wood")
	hako(w, "Okibi", zu + 1, takasa + 0.8, zv + 0.6, 3.4, 0.4, 2.6, OKIBI, "Neon", { roll = roll, pitch = pitch })
	if moeru then
		hiOku(w, shurui, zu, takasa + 2.6, zv, 2.6, shurui ~= "Toride")
	end
end

-- 漆喰の体の四面の窓。(u, v) は体の中心、han は体の半分の幅、y0 は窓の下の端
local function mado(
	w: Waku,
	name: string,
	han: number,
	y0: number,
	haba: number,
	takasa: number,
	color: { number },
	material: string
)
	for _, muki in { -1, 1 } do
		hako(w, name, 0, y0, muki * (han + 0.08), haba, takasa, 0.3, color, material)
		hako(w, name, muki * (han + 0.08), y0, 0, 0.3, takasa, haba, color, material)
	end
end

-- 石垣の上の二重櫓（高さ 36）。枠の原点が足元の真ん中、一辺 18。mune は一番上の屋根の棟の向き
local function nijuyagura(w: Waku, yake: boolean, moeru: boolean, mune: number)
	hako(w, "Ishigaki", 0, 0, 0, 17, 7, 17, ISHI_KOI, "Cobblestone")
	hako(w, "Ishigaki", 0, 7, 0, 15, 7, 15, ISHI, "Slate")
	hako(w, "Ikkai", 0, 14, 0, 13, 9, 13, if yake then SHIKKUI_SUSU else SHIKKUI, "Plaster")
	hako(w, "Koshi", 0, 14, 0, 13.4, 3, 13.4, if yake then KOGE else KI_KOI, "WoodPlanks")
	hako(w, "Noki", 0, 23, 0, 18, 0.6, 18, KAWARA, "Slate")
	koshiyane(w, "Koshiyane", 0, 23.6, 0, 18, 18, 9.5, 9.5, 3, KAWARA, "Slate")
	hako(w, "Nikai", 0, 23.6, 0, 9.5, 8, 9.5, if yake then KOGE else SHIKKUI, "Plaster", {
		roll = if yake then 5 else nil,
	})
	if yake then
		mado(w, "Mado", 4.75, 26.6, 4, 1.8, OKIBI, "Neon")
	else
		mado(w, "Mado", 4.75, 26.6, 4, 1.8, TOMOSHIBI, "Neon")
	end
	hako(w, "Noki", 0, 31.6, 0, 14, 0.5, 14, KAWARA, "Slate")
	yane(w, "Yane", 0, 32.1, 0, 14.5, 14, 5.6, mune, if yake then KOGE else KAWARA, "Slate", {
		sori = true,
		oni = true,
		kata = if yake then 1 else nil,
	})
	if yake then
		bo(w, "Taruki", -3, 32.3, -6.4, -2.4, 37, -0.4, 0.5, KOGE, "Wood")
		bo(w, "Taruki", 3.4, 32.3, -6.2, 2.6, 36.6, -0.6, 0.5, KOGE, "Wood")
		hako(w, "Okibi", 0, 31.9, -2.6, 6, 0.4, 3, OKIBI, "Neon")
		if moeru then
			hiOku(w, "Yagura", 0, 34.5, -1.5, 3.4, true)
		end
	end
end

-- 隅櫓（石垣の上の三重。高さ 44）。枠の原点が足元の真ん中、一辺 SUMI_HABA
local function sumiyagura(w: Waku, yake: boolean, moeru: boolean, mune: number)
	hako(w, "Ishigaki", 0, 0, 0, SUMI_HABA, 6, SUMI_HABA, ISHI_KOI, "Cobblestone")
	hako(w, "Ishigaki", 0, 6, 0, SUMI_HABA - 2.5, 6, SUMI_HABA - 2.5, ISHI, "Slate")
	hako(w, "Ikkai", 0, 12, 0, 17, 9.5, 17, SHIKKUI, "Plaster")
	hako(w, "Noki", 0, 21.5, 0, SUMI_HABA, 0.6, SUMI_HABA, KAWARA, "Slate")
	koshiyane(w, "Koshiyane", 0, 22.1, 0, SUMI_HABA, SUMI_HABA, 12.5, 12.5, 3.6, KAWARA, "Slate")
	hako(w, "Nikai", 0, 22.1, 0, 12.5, 8, 12.5, if yake then SHIKKUI_SUSU else SHIKKUI, "Plaster")
	hako(w, "Noki", 0, 30.1, 0, 18.5, 0.5, 18.5, KAWARA, "Slate")
	koshiyane(w, "Koshiyane", 0, 30.6, 0, 18.5, 18.5, 9, 9, 3, KAWARA, "Slate")
	hako(w, "Sankai", 0, 30.6, 0, 9, 7, 9, if yake then KOGE else SHIKKUI, "Plaster", {
		roll = if yake then -5 else nil,
	})
	if yake then
		mado(w, "Mado", 4.5, 33.2, 3.6, 1.8, OKIBI, "Neon")
	else
		mado(w, "Mado", 4.5, 33.2, 3.6, 1.8, TOMOSHIBI, "Neon")
	end
	hako(w, "Noki", 0, 37.6, 0, 14, 0.5, 14, KAWARA, "Slate")
	yane(w, "Yane", 0, 38.1, 0, 14.5, 14, 5.8, mune, if yake then KOGE else KAWARA, "Slate", {
		sori = true,
		oni = true,
		kata = if yake then -1 else nil,
	})
	if yake then
		bo(w, "Taruki", -3, 38.3, 6.4, -2.4, 43.2, 0.4, 0.5, KOGE, "Wood")
		bo(w, "Taruki", 3.2, 38.3, 6.2, 2.6, 42.8, 0.6, 0.5, KOGE, "Wood")
		hako(w, "Okibi", 0, 37.9, 2.6, 6, 0.4, 3, OKIBI, "Neon")
		if moeru then
			hiOku(w, "Sumiyagura", 0, 41, 1.5, 4.2, true)
		end
	end
end

--------------------------------------------------------------------------------------------------------------------
-- 門
--------------------------------------------------------------------------------------------------------------------

-- 門の上の櫓（冠木・床・漆喰の体・格子窓・反りのある屋根）。枠の原点が口の真ん中、u が壁に沿う。y0 は冠木の下の端
-- （扉の高さ）。nikai なら二重にして高くする。屋根の一番上の高さを返す
local function monYagura(w: Waku, haba: number, y0: number, nikai: boolean): number
	hako(w, "Kabuki", 0, y0, 0, haba + 12, 2.6, 5, KI_KOI, "Wood")
	for _, muki in { -1, 1 } do
		hako(w, "Kanagu", muki * haba * 0.3, y0 + 0.3, 0, 1.2, 2, 5.3, TETSU, "Metal")
		hako(w, "Monsho", 0, y0 + 0.4, muki * 2.6, 2.2, 1.8, 0.3, KIN, "Metal")
	end
	hako(w, "Yuka", 0, y0 + 2.6, 0, haba + 26, 0.9, 15, KI, "WoodPlanks")
	local yb = y0 + 3.5
	local habaB = haba + 20
	hako(w, "Yagura", 0, yb, 0, habaB, 9, 11, SHIKKUI, "Plaster")
	hako(w, "Koshi", 0, yb, 0, habaB + 0.4, 2.8, 11.4, KI_KOI, "WoodPlanks")
	-- 格子窓（灯りの板と、縦の格子）
	for _, men in { -1, 1 } do
		for narabi = -1, 1 do
			local mu = narabi * habaB / 3.3
			hako(w, "Mado", mu, yb + 4.3, men * 5.55, 7, 2.6, 0.3, TOMOSHIBI, "Neon")
			for _, koshi in { -1.5, 1.5 } do
				hako(w, "Renji", mu + koshi, yb + 4.1, men * 5.7, 0.5, 3, 0.3, MADO, "Wood")
			end
		end
	end
	local yn = yb + 9
	hako(w, "Noki", 0, yn, 0, haba + 30, 0.7, 19, KAWARA, "Slate")
	sumiSori(w, "Sori", 0, yn, 0, haba + 30, 19, KAWARA, "Slate")
	if not nikai then
		yane(
			w,
			"Yane",
			0,
			yn + 0.7,
			0,
			haba + 31,
			19.5,
			7.5,
			0,
			KAWARA,
			"Slate",
			{ sori = true, oni = true, tsuma = SHIKKUI }
		)
		return yn + 8.2
	end
	-- 二重目
	local habaN = haba * 0.5 + 8
	koshiyane(w, "Koshiyane", 0, yn + 0.7, 0, haba + 30, 19, habaN, 8.5, 3.4, KAWARA, "Slate")
	hako(w, "Nikai", 0, yn + 0.7, 0, habaN, 8.5, 8.5, SHIKKUI, "Plaster")
	for _, men in { -1, 1 } do
		for _, narabi in { -1, 1 } do
			hako(w, "MadoNikai", narabi * habaN / 4, yn + 4.6, men * 4.3, 5, 2.4, 0.3, TOMOSHIBI, "Neon")
		end
	end
	local ym = yn + 9.2
	hako(w, "NokiNikai", 0, ym, 0, habaN + 9, 0.6, 16, KAWARA, "Slate")
	sumiSori(w, "SoriNikai", 0, ym, 0, habaN + 9, 16, KAWARA, "Slate")
	yane(
		w,
		"Yane",
		0,
		ym + 0.6,
		0,
		habaN + 10,
		16.5,
		7.5,
		0,
		KAWARA,
		"Slate",
		{ sori = true, oni = true, tsuma = SHIKKUI }
	)
	for _, muki in { -1, 1 } do
		hako(w, "Shachi", muki * (habaN / 2 + 4.4), ym + 8, 0, 1.2, 2.4, 1.6, KIN, "Metal", { roll = -muki * 16 })
	end
	return ym + 8.1
end

-- 門の袖（口の両脇の石の台と袖の壁、口の端の太い柱）。han は口の半分の幅
local function monSode(w: Waku, han: number)
	local takasa = Iga2ShinShiro.KABE_TAKASA
	for _, muki in { -1, 1 } do
		hako(w, "Ishidai", muki * (han + 7.75), 0, 0, 13.5, 6, 13, ISHI_KOI, "Cobblestone")
		hako(w, "Ishidai", muki * (han + 8), 6, 0, 12, 6.5, 11.6, ISHI, "Slate")
		hako(w, "Sode", muki * (han + 8), 12.5, 0, 10.5, takasa - 12.5, 7, SHIKKUI, "Plaster")
		for _, men in { -1, 1 } do
			hako(w, "Hashira", muki * (han + 1.7), 0, men * 3.4, 2.6, takasa, 2.6, KI_KOI, "Wood")
		end
	end
end

-- 出撃地点にいちばん近い門（開幕の正面に見える門）。出撃地点か門が無ければ nil
local function saishoNoMon(k: Kumi): Mon?
	local saisho = (k.kosei.shutsugeki or {})[1]
	local chikai: Mon? = nil
	if saisho then
		for _, mon in k.monList do
			if
				not chikai
				or (mon.x - saisho.x) ^ 2 + (mon.z - saisho.z) ^ 2 < (chikai.x - saisho.x) ^ 2 + (chikai.z - saisho.z) ^ 2
			then
				chikai = mon
			end
		end
	end
	return chikai
end

-- 門の、攻め寄せる側（構成の kyotenA の側）の向き。南なら 1、北なら -1
local function temaeOf(k: Kumi, mon: Mon): number
	local a = if mon.kyotenA then k.kosei.kyoten[mon.kyotenA] else nil
	return if a and a.z < mon.z then -1 else 1
end

-- 扉の両脇の篝火（攻め寄せる側）と、向こう側の石灯籠
local function monAkari(k: Kumi, mon: Mon)
	local a = if mon.kyotenA then k.kosei.kyoten[mon.kyotenA] else nil
	local temae = if a and a.z < mon.z then -1 else 1
	for _, muki in { -1, 1 } do
		local x = mon.x + muki * (mon.haba / 2 - 6)
		if komonoOk(k, x, mon.z + temae * 14.5, 1.3) then
			kagaribi(wakuOf(k, `MonAkari{mon.id}`, x, mon.z + temae * 14.5, 0), "Mon")
		end
		if komonoOk(k, x, mon.z - temae * 14.5, 1.5) then
			toro(wakuOf(k, `MonAkari{mon.id}`, x, mon.z - temae * 14.5, 0), false)
		end
	end
end

-- 櫓門（遊べる門）。口の中と、扉の高さより下の口の上は空ける
local function yaguramon(k: Kumi, mon: Mon)
	local w = wakuOf(k, `Yaguramon{mon.id}`, mon.x, mon.z, 0)
	monSode(w, mon.haba / 2)
	monYagura(w, mon.haba, Iga2ShinShiro.KABE_TAKASA, false)
	-- 出撃地点にいちばん近い門だけ、櫓の屋根の端が燃えている。開幕の正面に火と煙を見せる（#154 の PM判断 2026-11-21「開幕」）。
	-- 扉の高さより上なので、口と開閉の見え方には掛からない
	local saisho = (k.kosei.shutsugeki or {})[1]
	if saisho then
		local chikai = mon
		for _, hoka in k.monList do
			if
				(hoka.x - saisho.x) ^ 2 + (hoka.z - saisho.z) ^ 2
				< (chikai.x - saisho.x) ^ 2 + (chikai.z - saisho.z) ^ 2
			then
				chikai = hoka
			end
		end
		if chikai == mon then
			hiOku(w, "Mon", mon.haba / 2 + 6, Iga2ShinShiro.KABE_TAKASA + 23, 0, 6, true, {
				range = 46,
				brightness = 2.4,
				color = HI_AKARI,
			})
		end
	end
	monAkari(k, mon)
end

-- 開かない門（兵站だけのつながりが門の壁を越える所）。太い木の扉・鉄の帯・閂・鋲を壁の両面に付け、上に二重の櫓を載せる。
-- 口は開けない（壁はサーバーが置いたまま）。通路の外なので、塀越しに櫓の上が見える
local function akazuNoMon(k: Kumi, px: number, mon: Mon)
	local atsusa = Iga2ShinShiro.KABE_ATSUSA
	local w = wakuOf(k, `AkazuNoMon{mon.id}`, px, mon.z, 0)
	local haba = AKAZU_HABA
	monSode(w, haba / 2)
	for _, men in { -1, 1 } do
		-- 扉は石垣（壁の中心から厚みの半分 + 2）より外の面に付ける
		local v = men * (atsusa / 2 + 2.8)
		hako(w, "Tobira", 0, 0, v, haba, 20, 1.2, KI_KOI, "WoodPlanks")
		hako(w, "Awase", 0, 0, v + men * 0.65, 0.5, 20, 0.3, TETSU, "Metal")
		for _, y in { 3.6, 9.6, 15.6 } do
			hako(w, "Obi", 0, y, v + men * 0.7, haba, 0.8, 0.5, TETSU, "Metal")
		end
		for _, y in { 4, 16 } do
			for narabi = 1, 6 do
				tama(w, "Byo", (narabi - 3.5) * haba / 6.4, y, v + men * 1, 0.9, TETSU, "Metal")
			end
		end
		hako(w, "Kannuki", 0, 7.2, v + men * 1.5, haba + 2, 1.6, 1.6, KI, "Wood")
		for _, muki in { -1, 1 } do
			hako(w, "Kasugai", muki * haba * 0.28, 6.7, v + men * 1.5, 1.2, 2.6, 2.2, TETSU, "Metal")
		end
	end
	hako(w, "Kamoi", 0, 20, 0, haba + 0.8, 4, 12.4, KI_KOI, "Wood")
	local ue = monYagura(w, haba, Iga2ShinShiro.KABE_TAKASA, true)
	-- 軒の提灯（櫓を夜に浮かび上がらせる）
	for _, muki in { -1, 1 } do
		local nokori = k.akari.Akazu or 0
		local tomosu = nokori > 0
		if tomosu then
			k.akari.Akazu = nokori - 1
		end
		hako(
			w,
			"Chochin",
			muki * (haba / 2 + 12),
			Iga2ShinShiro.KABE_TAKASA + 9.6,
			0,
			1.6,
			2.6,
			1.6,
			TOMOSHIBI,
			"Neon",
			{
				akari = if tomosu then { range = 34, brightness = 1.6, color = TORO_AKARI } else nil,
			}
		)
	end
	-- 屋根の上の旗（遠くからの目印）
	for _, muki in { -1, 1 } do
		local nw = wakuOf(k, w.group, px + muki * 6, mon.z, if muki > 0 then 0 else 180)
		tate(nw, "HataSao", 0, ue - 1, 0, 0.4, 9, KI_KOI, "Wood")
		hako(nw, "Hata", 1.6, ue + 4.4, 0, 2.8, 3.4, 0.15, HATA.Tekigun, "Fabric")
	end
end

--------------------------------------------------------------------------------------------------------------------
-- 城壁
--------------------------------------------------------------------------------------------------------------------

-- 区間 [x0, x1] から、抜く区間（nuki）を除いた残り
local function kukanOf(x0: number, x1: number, nuki: { { number } }): { { number } }
	local sorted = table.clone(nuki)
	table.sort(sorted, function(a, b)
		return a[1] < b[1]
	end)
	local result: { { number } } = {}
	local hajime = x0
	for _, item in sorted do
		if item[1] - hajime > 0.5 then
			table.insert(result, { hajime, math.min(item[1], x1) })
		end
		hajime = math.max(hajime, item[2])
	end
	if x1 - hajime > 0.5 then
		table.insert(result, { hajime, x1 })
	end
	return result
end

-- 門 mon の壁の化粧が受け持つ東西の範囲（西の端と東の端の x）。門の壁（MonService）と同じ決まり（Mon.hashiOf）で、
-- 同じ線（同じ z）に並ぶ門とは、2 つの口の真ん中で分ける（合わせて 1 枚の壁に口が並ぶ。#240）。区画の端に届く側は、
-- 隅櫓の石垣に少し食い込む所まで。門が 1 つの線は、今までどおり両端とも隅櫓まで
local function kabeHashiOf(k: Kumi, mon: Mon): (number, number)
	local sumi = k.kosei.kukakuSizeX / 2 - SUMI_OKU - SUMI_HABA / 2 + 0.5
	local nishi, higashi = MonKeisan.hashiOf(mon :: any, k.kosei, k.monList :: any)
	local nishiHashi, higashiHashi = MonKeisan.hashiKa(mon :: any, k.kosei, k.monList :: any)
	return if nishiHashi then -sumi else nishi, if higashiHashi then sumi else higashi
end

-- 門 mon の壁が区画の端（外周の壁）に当たる側（-1 は西、1 は東。西から順）。隅櫓を立てる所。門が 1 つの線は両方。
-- 同じ線に並ぶ門は、いちばん西の門が西だけ、いちばん東の門が東だけ、間の門は無し（線 1 本に隅櫓は 2 つ）
local function sumiMukiOf(k: Kumi, mon: Mon): { number }
	local nishi, higashi = MonKeisan.hashiKa(mon :: any, k.kosei, k.monList :: any)
	local result = {}
	if nishi then
		table.insert(result, -1)
	end
	if higashi then
		table.insert(result, 1)
	end
	return result
end

-- 壁の化粧の 1 区間（勾配のある石垣・漆喰・瓦の屋根。高さ 26.6）。枠の u が壁に沿う向きで、nagasa はその長さ。門の壁の
-- 化粧（monKabe）と、門の無い郭の壁（伊賀3 の甲賀の城。#283）が同じ断面で使う
local function kabeKesho(w: Waku, nagasa: number)
	local atsusa = Iga2ShinShiro.KABE_ATSUSA
	hako(w, "Ishigaki", 0, 0, 0, nagasa, 5, atsusa + 6, ISHI_KOI, "Cobblestone")
	hako(w, "IshigakiUe", 0, 5, 0, nagasa, 5, atsusa + 3.6, ISHI, "Slate")
	hako(w, "Shikkui", 0, 10, 0, nagasa, 12.6, atsusa + 1.2, SHIKKUI, "Plaster")
	yane(w, "Yane", 0, 22.6, 0, nagasa, atsusa + 6.4, 4, 0, KAWARA, "Slate")
end

-- 門の壁の化粧（サーバーが置く厚み 4・高さ 24 の灰色の板を、勾配のある石垣・漆喰・瓦の屋根で包む）と、門の近くの狭間と
-- 控え柱。門の口と開かない門の所は空ける。akazu は、この壁にある開かない門の x。受け持つ範囲は kabeHashiOf（同じ線の
-- ほかの門の口は、その門の壁が受け持つ。隣の門の口を横切らない）
local function monKabe(k: Kumi, mon: Mon, akazu: { number })
	local atsusa = Iga2ShinShiro.KABE_ATSUSA
	local group = `Kabe{mon.id}`
	local nuki = { { mon.x - mon.haba / 2 - MON_SODE, mon.x + mon.haba / 2 + MON_SODE } }
	for _, px in akazu do
		table.insert(nuki, { px - AKAZU_HABA / 2 - MON_SODE, px + AKAZU_HABA / 2 + MON_SODE })
	end
	-- 区画の端に届く側は、隅櫓の石垣に少し食い込ませる
	local nishi, higashi = kabeHashiOf(k, mon)
	local kukan = kukanOf(nishi, higashi, nuki)
	for _, item in kukan do
		local nagasa = item[2] - item[1]
		kabeKesho(wakuOf(k, group, (item[1] + item[2]) / 2, mon.z, 0), nagasa)
	end
	-- 門の両脇の狭間（壁の両面）と控え柱（城の内の面 = 北）
	local w = wakuOf(k, group, 0, mon.z, 0)
	for _, item in nuki do
		for _, muki in { -1, 1 } do
			for narabi = 1, 4 do
				local x = (if muki < 0 then item[1] else item[2]) + muki * (6 + (narabi - 1) * 13)
				local naka = false
				for _, ku in kukan do
					naka = naka or (x > ku[1] + 3 and x < ku[2] - 3)
				end
				if naka then
					for _, men in { -1, 1 } do
						if narabi % 2 == 1 then
							hako(w, "Sama", x, 14.6, men * (atsusa / 2 + 0.62), 0.8, 2.2, 0.2, MADO, "SmoothPlastic")
						else
							hako(w, "Sama", x, 15, men * (atsusa / 2 + 0.62), 1.3, 1.3, 0.2, MADO, "SmoothPlastic")
						end
					end
					if narabi % 2 == 0 and tsuroKyori(k, x + 4, mon.z - 7.5) >= OOKII_YOYU then
						hako(w, "Hikae", x + 4, 0, -7, 0.8, 10, 0.8, KI, "Wood")
						bo(w, "HikaeNuki", x + 4, 9.4, -7, x + 4, 15.5, -2.8, 0.6, KI, "Wood")
					end
				end
			end
		end
	end
end

-- 外周の壁の化粧。壁の外の面が区画の縁なので、内の面と上だけを包む（外へは出さない）。枠の v が区画の内を向く
local function sotoKabe(k: Kumi, name: string, x: number, z: number, yaw: number, nagasa: number)
	local w = wakuOf(k, name, x, z, yaw)
	local takasa = Iga2ShinShiro.KABE_TAKASA
	hako(w, "Ishigaki", 0, 0, 1.9, nagasa, 5, 5.8, ISHI_KOI, "Cobblestone")
	hako(w, "IshigakiUe", 0, 5, 1.2, nagasa, 5, 4.4, ISHI, "Slate")
	hako(w, "Shikkui", 0, 10, 0.7, nagasa, takasa - 10, 3.4, SHIKKUI, "Plaster")
	yane(w, "Yane", 0, takasa, 0.8, nagasa, 5.4, 3.4, 0, KAWARA, "Slate")
end

--------------------------------------------------------------------------------------------------------------------
-- 天守
--------------------------------------------------------------------------------------------------------------------

-- 天守（石垣の台と五重。各重に裳階の屋根・千鳥破風・窓、一番上に鯱）。上の二重が燃えていて、一番上の屋根の西の半分が
-- 落ちている。高さ 82。遠くからも見せる（tooku）。yakenai なら、同じ形の燃える前の姿（甲賀3 の、火を付けられる前の同じ城。#695）
local function tenshu(k: Kumi, tx: number, tz: number, yakenai: boolean?)
	local w = wakuOf(k, "Tenshu", tx, tz, 0, true)
	hako(w, "Ishigaki", 0, 0, 0, 70, 6, 70, ISHI_KOI, "Cobblestone")
	hako(w, "Ishigaki", 0, 6, 0, 66, 6, 66, ISHI, "Slate")
	hako(w, "Ishigaki", 0, 12, 0, 62, 6, 62, ISHI, "Slate")
	local haba = { 50, 42, 34, 26, 19 }
	local taka = { 11, 10, 9, 9, 8 }
	local yuka: { number } = {}
	local y = 18
	for kai = 1, 5 do
		local hb, tk = haba[kai], taka[kai]
		local moeru = kai >= 4 and not yakenai
		yuka[kai] = y
		hako(
			w,
			`Kai{kai}`,
			0,
			y,
			0,
			hb,
			tk,
			hb,
			if moeru then (if kai == 5 then KOGE else SHIKKUI_SUSU) else SHIKKUI,
			"Plaster"
		)
		hako(w, `Kai{kai}Koshi`, 0, y, 0, hb + 0.5, 3, hb + 0.5, if moeru then KOGE else KI_KOI, "WoodPlanks")
		-- 窓（下の三重は半分に灯り、上の二重は中の火）
		for _, men in { -1, 1 } do
			for _, yoko in { -1, 1 } do
				for muki = 0, 1 do
					local tomoru = moeru or (kai + (men + 1) / 2 + (yoko + 1) / 2 + muki) % 2 == 0
					local iro = if moeru then OKIBI elseif tomoru then TOMOSHIBI else MADO
					local mat = if tomoru then "Neon" else "SmoothPlastic"
					if muki == 0 then
						hako(
							w,
							`Kai{kai}Mado`,
							yoko * hb * 0.25,
							y + tk * 0.5,
							men * (hb / 2 + 0.1),
							hb * 0.2,
							2.6,
							0.3,
							iro,
							mat
						)
					else
						hako(
							w,
							`Kai{kai}Mado`,
							men * (hb / 2 + 0.1),
							y + tk * 0.5,
							yoko * hb * 0.25,
							0.3,
							2.6,
							hb * 0.2,
							iro,
							mat
						)
					end
				end
			end
		end
		y += tk
		if kai < 5 then
			local soto, uchi = hb + 8, haba[kai + 1]
			hako(w, `Kai{kai}Noki`, 0, y, 0, soto, 0.7, soto, KAWARA, "Slate")
			sumiSori(w, `Kai{kai}Sori`, 0, y, 0, soto, soto, KAWARA, "Slate")
			koshiyane(
				w,
				`Kai{kai}Yane`,
				0,
				y + 0.7,
				0,
				soto,
				soto,
				uchi,
				uchi,
				if kai <= 2 then 4.4 else 3.8,
				KAWARA,
				"Slate"
			)
			-- 千鳥破風（重ごとに、東西の面と南北の面を入れ替える）
			local deha = (soto - uchi) / 2
			for _, men in { -1, 1 } do
				local chushin = men * (uchi / 2 + deha / 2 - 0.3)
				if kai % 2 == 1 then
					yane(
						w,
						`Kai{kai}Hafu`,
						chushin,
						y + 0.7,
						0,
						deha + 0.6,
						hb * 0.3,
						hb * 0.07 + 2.2,
						0,
						KAWARA,
						"Slate",
						{
							tsuma = SHIKKUI,
							tsumaHashi = men,
						}
					)
				else
					yane(
						w,
						`Kai{kai}Hafu`,
						0,
						y + 0.7,
						chushin,
						deha + 0.6,
						hb * 0.3,
						hb * 0.07 + 2.2,
						90,
						KAWARA,
						"Slate",
						{
							tsuma = SHIKKUI,
							tsumaHashi = -men,
						}
					)
				end
			end
			y += 0.7
		end
	end
	-- 一番上の屋根。棟は南北（東の本陣から、鯱の載る棟が横に見える）。西の流れは焼け落ちて垂木だけ
	local soto = haba[5] + 8
	hako(w, "TopNoki", 0, y, 0, soto, 0.7, soto, KAWARA, "Slate")
	sumiSori(w, "TopSori", 0, y, 0, soto, soto, KAWARA, "Slate")
	local yn = y + 0.7
	yane(
		w,
		"TopYane",
		0,
		yn,
		0,
		soto + 1,
		soto - 1,
		9,
		90,
		KAWARA,
		"Slate",
		{ sori = true, kata = if yakenai then nil else 1, tsuma = if yakenai then SHIKKUI else SHIKKUI_SUSU }
	)
	for _, muki in { -1, 1 } do
		hako(w, "Shachi", 0, yn + 9.3, muki * (soto / 2 - 0.6), 1.4, 2.8, 2, KIN, "Metal")
		hako(w, "ShachiO", 0, yn + 11.6, muki * (soto / 2 - 0.2), 1.1, 2, 1.2, KIN, "Metal", { pitch = muki * 28 })
	end
	if yakenai then
		return
	end
	for _, v in { -9, -3, 3, 9 } do
		bo(w, "Taruki", -soto / 2 + 1.4, yn + 0.3, v, -0.6, yn + 8.4, v, 0.6, KOGE, "Wood")
	end
	hako(w, "Okibi", -5, yn, 0, 7, 0.5, 16, OKIBI, "Neon")
	hako(w, "Okibi", haba[4] / 2 + 2.4, yuka[5] + 0.8, 4, 3, 0.5, 9, OKIBI, "Neon")
	hako(w, "Okibi", -haba[3] / 2 - 2.6, yuka[4] + 0.8, -5, 3, 0.5, 8, OKIBI, "Neon")
	hiOku(w, "Tenshu", -3, yn + 3, 0, 7, true, { range = 60, brightness = 3, color = HI_AKARI })
	hiOku(
		w,
		"Tenshu",
		haba[4] / 2 + 2.4,
		yuka[5] + 2.4,
		4,
		4.6,
		true,
		{ range = 60, brightness = 2.4, color = HI_AKARI }
	)
	hiOku(w, "Tenshu", -haba[3] / 2 - 2.6, yuka[4] + 2.4, -5, 3.8, false)
end

--------------------------------------------------------------------------------------------------------------------
-- 屋敷・蔵・長屋・松
--------------------------------------------------------------------------------------------------------------------

-- 家の種類ごとの、枠の中の外形（u × v。屋根の出を含む）
local IE_SOTO: { [string]: { number } } = {
	Kura = { 23, 18 },
	Yashiki = { 38, 30 },
	Nagaya = { 46, 17 },
}

-- 焼け落ちた屋根の下に見せる、垂木・落ちた梁・燃えさし・炎。枠の +v（通路の側）の流れが落ちている。
-- haba は棟に沿った長さ、nagare は流れ 1 枚の奥行き、y0 は軒の高さ、takasa は軒から棟まで
local function yakeato(
	w: Waku,
	haba: number,
	nagare: number,
	y0: number,
	takasa: number,
	moeru: boolean,
	kemuri: boolean
)
	for _, yoko in { -0.34, 0, 0.34 } do
		bo(w, "Taruki", yoko * haba, y0 + 0.2, nagare - 0.6, yoko * haba, y0 + takasa - 0.6, 0.4, 0.6, KOGE, "Wood")
	end
	bo(
		w,
		"Hari",
		-haba * 0.3,
		y0 + 0.3,
		nagare * 0.7,
		haba * 0.24,
		y0 + takasa * 0.45,
		nagare * 0.15,
		0.9,
		KOGE,
		"Wood"
	)
	hako(w, "Okibi", haba * 0.1, y0 - 0.2, nagare * 0.4, haba * 0.3, 0.4, nagare * 0.4, OKIBI, "Neon")
	hako(w, "Okibi", -haba * 0.22, y0 - 0.2, nagare * 0.25, haba * 0.16, 0.4, nagare * 0.3, OKIBI, "Neon")
	if moeru then
		hiOku(w, "Ie", 0, y0 + takasa * 0.4, nagare * 0.3, 3.8, kemuri)
	end
end

-- 蔵（漆喰の厚い壁・なまこ壁の腰・切妻の瓦屋根。棟 28）。枠の u が棟、+v が通路の側
local function kura(w: Waku, yake: boolean, moeru: boolean, kemuri: boolean)
	local kabe = if yake then SHIKKUI_SUSU else SHIKKUI
	hako(w, "Ishizue", 0, 0, 0, 20, 1.2, 15, ISHI_KOI, "Cobblestone")
	hako(w, "Kabe", 0, 1.2, 0, 19, 19, 14, kabe, "Plaster")
	hako(w, "Namako", 0, 1.2, 0, 19.4, 5.5, 14.4, if yake then KOGE else KAWARA, "Slate")
	hako(w, "To", -3, 1.2, 7.25, 4, 7.5, 0.4, KI_KOI, "WoodPlanks")
	hako(w, "Mado", 4.5, 13, 7.1, 2.2, 2.4, 0.4, if yake then OKIBI else MADO, if yake then "Neon" else "SmoothPlastic")
	hako(w, "Noki", 0, 20.2, 0, 22, 0.5, 17.5, KAWARA, "Slate")
	yane(w, "Yane", 0, 20.7, 0, 22.5, 17.5, 7.3, 0, if yake then KOGE else KAWARA, "Slate", {
		kata = if yake then -1 else nil,
		oni = true,
	})
	if yake then
		yakeato(w, 22.5, 8.75, 20.7, 7.3, moeru, kemuri)
	end
end

-- 屋敷（一階は木、二階は漆喰。裳階と、反りのある大屋根。棟 28）
local function yashiki(w: Waku, yake: boolean, moeru: boolean, kemuri: boolean)
	hako(w, "Ishizue", 0, 0, 0, 33, 1.2, 23, ISHI_KOI, "Cobblestone")
	hako(w, "Ikkai", 0, 1.2, 0, 31, 8, 21, if yake then KOGE else KI, "WoodPlanks")
	for _, a in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
		hako(w, "Hashira", a[1] * 16, 1.2, a[2] * 11, 0.9, 8, 0.9, KI_KOI, "Wood")
	end
	hako(w, "Noki", 0, 9.2, 0, 37, 0.4, 29, KAWARA, "Slate")
	koshiyane(w, "Hisashi", 0, 9.6, 0, 37, 29, 27, 17, 2.8, KAWARA, "Slate")
	hako(w, "Nikai", 0, 9.6, 0, 27, 8, 17, if yake then SHIKKUI_SUSU else SHIKKUI, "Plaster")
	for narabi = -1, 1 do
		hako(w, "Mado", narabi * 8, 12.4, 8.55, 4.6, 2.6, 0.3, if yake then OKIBI else TOMOSHIBI, "Neon")
	end
	hako(w, "NokiNikai", 0, 17.6, 0, 32, 0.5, 22, KAWARA, "Slate")
	yane(w, "Yane", 0, 18.1, 0, 33, 23, 10, 0, if yake then KOGE else KAWARA, "Slate", {
		sori = true,
		oni = true,
		tsuma = if yake then SHIKKUI_SUSU else SHIKKUI,
		kata = if yake then -1 else nil,
	})
	if yake then
		yakeato(w, 33, 7.6, 18.3, 9.6, moeru, kemuri)
	end
end

-- 長屋（腰は板、上は漆喰の長い二階屋。棟 26.5）
local function nagaya(w: Waku, yake: boolean, moeru: boolean, kemuri: boolean)
	hako(w, "Ishizue", 0, 0, 0, 43, 1.2, 13, ISHI_KOI, "Cobblestone")
	hako(w, "Kabe", 0, 1.2, 0, 42, 16, 12, if yake then SHIKKUI_SUSU else SHIKKUI, "Plaster")
	hako(w, "Koshi", 0, 1.2, 0, 42.4, 7, 12.4, if yake then KOGE else KI, "WoodPlanks")
	for _, u in { -15, -5, 5, 15 } do
		hako(w, "To", u, 1.2, 6.25, 2.6, 6.2, 0.3, KI_KOI, "WoodPlanks")
		hako(w, "Mado", u, 11.4, 6.05, 3, 2, 0.3, if yake then OKIBI else TOMOSHIBI, "Neon")
	end
	hako(w, "Noki", 0, 17.2, 0, 45, 0.5, 16, KAWARA, "Slate")
	yane(w, "Yane", 0, 17.7, 0, 45.5, 16, 8.8, 0, if yake then KOGE else KAWARA, "Slate", {
		kata = if yake then -1 else nil,
		oni = true,
	})
	if yake then
		yakeato(w, 45.5, 8, 17.7, 8.8, moeru, kemuri)
	end
end

-- 松（傾いた幹と、球を重ねた葉）。枠の原点が根元、takasa は木の高さ。外形は一辺 takasa × 0.56 の四角に収まる
local function matsu(w: Waku, takasa: number, rand: () -> number)
	local kaku = rand() * math.pi * 2
	local katamuki = takasa * (0.02 + rand() * 0.04)
	local lu, lv = math.cos(kaku) * katamuki, math.sin(kaku) * katamuki
	bo(w, "Miki", 0, 0, 0, lu, takasa * 0.68, lv, 1.4 + takasa * 0.012, MIKI, "Wood", "Cylinder")
	local iro = HA[1 + math.floor(rand() * #HA)]
	for index, ha in { { 0.66, 0.26, 0, 0 }, { 0.8, 0.22, 0.07, 0.03 }, { 0.92, 0.17, -0.05, -0.04 } } do
		tama(
			w,
			"Ha",
			lu + ha[3] * takasa,
			takasa * ha[1],
			lv + ha[4] * takasa,
			takasa * ha[2],
			{ iro[1] + index * 2, iro[2] + index * 3, iro[3] },
			"LeafyGrass"
		)
	end
end

--------------------------------------------------------------------------------------------------------------------
-- 並べる
--------------------------------------------------------------------------------------------------------------------

-- 地面の色と道の板の、床からの上の面の高さ。当たりの無い板で、体はその下の床に立つので、板の分だけ足が埋まって見える。伊賀1 の
-- 広場と道の板（下げた後の上面 0.05・0.08。Config の Kyoten.YukaSage）と同じ高さにする。厚みの残りは床の下へ沈める
local JIMEN_UE = 0.05
local MICHI_UE = 0.08

-- 道筋 1 本の道の帯（土の色。門の口もくぐる）
local function michiOku(k: Kumi, suji: Michisuji)
	for index = 1, #suji.ten - 1 do
		local p, q = suji.ten[index], suji.ten[index + 1]
		local dx, dz = q.x - p.x, q.z - p.z
		local nagasa = math.sqrt(dx * dx + dz * dz)
		if nagasa > 0.5 then
			-- 重なる道どうしの上の面がちらつかないよう、1 本ごとにわずかに高さをずらす
			k.michiKazu += 1
			oku(
				k,
				"Michi",
				`{suji.a}_{suji.b}`,
				(p.x + q.x) / 2,
				MICHI_UE - 0.15 + k.michiKazu * 0.004,
				(p.z + q.z) / 2,
				Iga2ShinShiro.MICHI_HABA,
				0.3,
				nagasa,
				MICHI,
				"Ground",
				{ yaw = math.deg(math.atan2(dx, dz)) }
			)
		end
	end
end

-- 曲輪の地面の色と、道の帯
local function jimenToMichi(k: Kumi)
	local kosei = k.kosei
	local atsusa = Iga2ShinShiro.KABE_ATSUSA
	-- 曲輪の地面の色。門の壁で仕切った帯ごとに、外・三の丸・二の丸・本丸と奥へ進むほど硬い地面にする
	local obi = {
		{ name = "Honmaru", color = ISHIDATAMI, material = "Cobblestone" },
		{ name = "Ninomaru", color = JARI, material = "Pebble" },
		{ name = "Sannomaru", color = TSUCHI, material = "Ground" },
	}
	-- 帯は門の線（同じ z に並ぶ門は 1 本）で数える
	local sen = MonKeisan.senOf(k.monList :: any)
	for index, item in obi do
		local kita, minami = sen[index], sen[index + 1]
		if kita and minami then
			oku(
				k,
				"Jimen",
				item.name,
				0,
				JIMEN_UE - 0.1,
				(kita.z + minami.z) / 2,
				kosei.kukakuSizeX - 2 * atsusa,
				0.2,
				minami.z - kita.z - atsusa,
				item.color,
				item.material
			)
		end
	end
	-- 道。つながりの線に沿って、土の色の帯を敷く（門の口もくぐる）
	for _, suji in k.suji do
		michiOku(k, suji)
	end
end

-- 開かない門の場所（門の ID から引く x の並び）。兵站だけのつながりが門の壁を越える所（経由点の z が門の壁の z に重なる点）
local function akazuOf(k: Kumi): { [string]: { number } }
	local akazu: { [string]: { number } } = {}
	for _, mon in k.monList do
		akazu[mon.id] = {}
	end
	for _, tsunagari in k.kosei.heitanTsunagari do
		for _, point in tsunagari.keiyuten or {} do
			for _, mon in k.monList do
				-- 同じ線に並ぶ門では、その x を受け持つ門の壁にだけ付ける（1 か所に 1 つ）
				local nishi, higashi = MonKeisan.hashiOf(mon :: any, k.kosei, k.monList :: any)
				if
					math.abs(point.z - mon.z) < 0.5
					and point.x >= nishi
					and point.x <= higashi
					and not table.find(akazu[mon.id], point.x)
				then
					table.insert(akazu[mon.id], point.x)
					break
				end
			end
		end
	end
	return akazu
end

-- 外周の壁の化粧を 4 辺に巡らせる。北と南は端から端まで、東と西は隅櫓の所（門の線ごとに 1 か所）で切る
local function sotoKabeMeguri(k: Kumi)
	local kosei = k.kosei
	local hanX, hanZ = kosei.kukakuSizeX / 2, kosei.kukakuSizeZ / 2
	local soto = Iga2ShinShiro.KABE_ATSUSA / 2
	sotoKabe(k, "SotoKabeKita", 0, -hanZ + soto, 0, kosei.kukakuSizeX - 1)
	sotoKabe(k, "SotoKabeMinami", 0, hanZ - soto, 180, kosei.kukakuSizeX - 1)
	local nuki: { { number } } = {}
	for _, sen in MonKeisan.senOf(k.monList :: any) do
		table.insert(nuki, { sen.z - SUMI_HABA / 2 + 0.5, sen.z + SUMI_HABA / 2 - 0.5 })
	end
	for _, item in kukanOf(-hanZ + 6, hanZ - 6, nuki) do
		local chushin, nagasa = (item[1] + item[2]) / 2, item[2] - item[1]
		sotoKabe(k, "SotoKabeHigashi", hanX - soto, chushin, -90, nagasa)
		sotoKabe(k, "SotoKabeNishi", -hanX + soto, chushin, 90, nagasa)
	end
end

-- 城壁（門の壁と外周の壁の化粧）・櫓門・開かない門・隅櫓
local function jouheki(k: Kumi)
	local hanX = k.kosei.kukakuSizeX / 2
	local akazu = akazuOf(k)
	local sumiBango = 0
	for _, mon in k.monList do
		monKabe(k, mon, akazu[mon.id])
		yaguramon(k, mon)
		for _, px in akazu[mon.id] do
			akazuNoMon(k, px, mon)
		end
		-- 隅櫓。門の壁が外周の壁に当たる東西の端（同じ線に並ぶ門は、線の両端だけ。sumiMukiOf）。半分は焼けている
		for _, muki in sumiMukiOf(k, mon) do
			sumiBango += 1
			local yake = sumiBango % 4 == 2 or sumiBango % 4 == 3
			local group = `Sumiyagura{mon.id}{if muki < 0 then "Nishi" else "Higashi"}`
			local mune = if yake or sumiBango % 2 == 0 then 0 else 90
			sumiyagura(wakuOf(k, group, muki * (hanX - SUMI_OKU), mon.z, 0), yake, yake, mune)
		end
	end
	sotoKabeMeguri(k)
end

-- 敵軍の本陣（一番北の本陣）。無ければ nil
-- 炎の形の光る部品（#273 の PM判断 2026-12-04 17:10）。炎の粒は低い画質（スマホ実機を含む）で間引かれてまばらになるので、
-- 天守の火 3 か所に Neon の細長い舌を 4 つずつ（計 12）立てる。明かりは足さない。大きさと透明度をゆっくり揺らすのは
-- クライアントの ShiroHonooController（名前が HonooKata の部品）。舌の並びと色は ShiroHonoo.luau（段で燃え広がる城の炎と
-- 同じ並び。#348）
-- 炎の形の光る部品を 4 つ立てる（#273）。(u, v) を中心に、下の端 y0 から高さ takasa、太さ futosa
local function honooKata(w: Waku, u: number, y0: number, v: number, takasa: number, futosa: number)
	for _, shita in ShiroHonoo.shitaOf(takasa, futosa) do
		hako(
			w,
			ShiroHonoo.KATA_NAME,
			u + shita.dx,
			y0,
			v + shita.dz,
			shita.futosa,
			shita.takasa,
			shita.futosa,
			shita.color,
			"Neon",
			{ yaw = ShiroHonoo.KATA_YAW, roll = shita.roll, transparency = ShiroHonoo.KATA_TOUMEI }
		)
	end
end

local function tekiHonjinOf(k: Kumi): (Kyoten?, string?)
	local honjinId: string? = nil
	for _, id in k.ids do
		if k.kosei.honjin[id] and k.kosei.gun[id] == "Tekigun" then
			local best = if honjinId then k.kosei.kyoten[honjinId] else nil
			if not best or k.kosei.kyoten[id].z < best.z then
				honjinId = id
			end
		end
	end
	return if honjinId then k.kosei.kyoten[honjinId] else nil, honjinId
end

-- 天守。敵軍の本陣（一番北の本陣）の西の、通路と拠点の外。置けなければ西へずらして探す
local function tenshuOku(k: Kumi)
	local honjin = tekiHonjinOf(k)
	if not honjin then
		return
	end
	local han = 36
	for zure = 0, 6 do
		for _, dz in { 0, -24, 24 } do
			local x = honjin.x - honjin.sizeX / 2 - Config.MichiShoheki.KyotenYoyu - SAKU_ATSUSA - 8 - han - zure * 12
			local z = honjin.z + dz
			if okeru(k, x, z, han * 2, han * 2, 0, OOKII_YOYU, 4) then
				tenshu(k, x, z)
				return
			end
		end
	end
end

-- 道の障壁の縁（壁の区間）に沿って、塀のすぐ裏の置き場所を順に試す。kind は縁の種類（Saku は拠点の縁、Iwakabe は道の縁）、
-- kankaku は縁に沿った間隔、okuyuki は置く物の奥行き。tameshi が true を返したら置けた。1 つの四角（拠点 1 つ・道の区間
-- 1 つ）の縁には hitotsu 個まで置く（区画の全体へ散らす）
local function fuchiNarabe(
	k: Kumi,
	kind: string,
	kankaku: number,
	okuyuki: number,
	hitotsu: number,
	tameshi: (x: number, z: number, yaw: number) -> boolean
)
	local oita: { [string]: number } = {}
	for _, kabe in k.hani.kabe do
		if kabe.kind == kind then
			local dx, dz = kabe.bx - kabe.ax, kabe.bz - kabe.az
			local nagasa = math.sqrt(dx * dx + dz * dz)
			local n = math.floor(nagasa / kankaku)
			-- 枠の u を縁に沿わせる。縁は範囲の内を左に見る向きなので、枠の +v が通路の側、-v が外を向く
			local yaw = math.deg(math.atan2(-dz, dx))
			local fukasa = SAKU_ATSUSA + 3 + okuyuki / 2
			for index = 1, n do
				local t = (index - 0.5) / n
				if
					(oita[kabe.shikaku] or 0) < hitotsu
					and tameshi(kabe.ax + dx * t + kabe.nx * fukasa, kabe.az + dz * t + kabe.nz * fukasa, yaw)
				then
					oita[kabe.shikaku] = (oita[kabe.shikaku] or 0) + 1
				end
			end
		end
	end
end

-- 通路の脇の櫓（物見櫓と二重櫓を交互に。半分は焼けている）。道の区間ごとに 1 つずつ置き、残りを拠点の縁へ置く
local function wakiYagura(k: Kumi)
	local oita: { Ten } = {}
	local MAX, HANARE = 12, 90
	local function tameshi(x: number, z: number, yaw: number): boolean
		if #oita >= MAX then
			return false
		end
		for _, ten in oita do
			if math.sqrt((ten.x - x) ^ 2 + (ten.z - z) ^ 2) < HANARE then
				return false
			end
		end
		local niju = #oita % 2 == 1
		local soto = if niju then 18 else 14
		if not okeru(k, x, z, soto, soto, yaw, OOKII_YOYU, 4) then
			return false
		end
		table.insert(oita, { x = x, z = z })
		-- 1 つ目（一の門のすぐ内側）も燃やす。出撃地点から門の壁ごしに火と煙が見える（開幕から炎上が分かるように。#154）
		local yake = #oita == 1 or #oita % 4 == 2 or #oita % 4 == 3
		if niju then
			nijuyagura(wakuOf(k, `Nijuyagura{bangoOf(k, "Nijuyagura")}`, x, z, yaw), yake, yake, 0)
		else
			monomi(wakuOf(k, `Monomi{bangoOf(k, "Monomi")}`, x, z, yaw), 27, yake, "Yagura", yake)
		end
		return true
	end
	fuchiNarabe(k, "Iwakabe", 26, 18, 1, tameshi)
	fuchiNarabe(k, "Saku", 26, 18, 1, tameshi)
end

-- 燃える屋敷・蔵・長屋。拠点ごとに 1 棟ずつ柵の裏へ置き、残りを道の縁へ置く。半分は焼けていて、屋根から炎が上がる
local function ieNarabe(k: Kumi)
	local oita: { Ten } = {}
	local MAX, HANARE = 14, 70
	local junban = { "Yashiki", "Kura", "Nagaya", "Kura" }
	local function tameshi(x: number, z: number, yaw: number): boolean
		if #oita >= MAX then
			return false
		end
		for _, ten in oita do
			if math.sqrt((ten.x - x) ^ 2 + (ten.z - z) ^ 2) < HANARE then
				return false
			end
		end
		local shurui = junban[#oita % #junban + 1]
		local soto = IE_SOTO[shurui]
		-- 置き場所は奥行き 18（蔵）で出しているので、奥行きの差だけ外へずらす
		local rad = math.rad(yaw)
		local zure = (soto[2] - 18) / 2
		local cx, cz = x - math.sin(rad) * zure, z - math.cos(rad) * zure
		if not okeru(k, cx, cz, soto[1], soto[2], yaw, OOKII_YOYU, 5) then
			-- 入らなければ蔵で試す
			shurui, soto, cx, cz = "Kura", IE_SOTO.Kura, x, z
			if not okeru(k, cx, cz, soto[1], soto[2], yaw, OOKII_YOYU, 5) then
				return false
			end
		end
		table.insert(oita, { x = x, z = z })
		local yake = #oita % 2 == 1
		local kemuri = #oita % 4 == 1
		local w = wakuOf(k, `{shurui}{bangoOf(k, shurui)}`, cx, cz, yaw)
		if shurui == "Yashiki" then
			yashiki(w, yake, yake, kemuri)
		elseif shurui == "Nagaya" then
			nagaya(w, yake, yake, kemuri)
		else
			kura(w, yake, yake, kemuri)
		end
		return true
	end
	fuchiNarabe(k, "Saku", 30, 18, 1, tameshi)
	fuchiNarabe(k, "Iwakabe", 30, 18, 1, tameshi)
end

-- 松。通路の外の、塀から近い所（塀越しに梢が見える）へ決め打ちの乱数で散らす。max は本数の上限（省くと 52。伊賀2）
local function matsuNarabe(k: Kumi, max: number?)
	local hanX, hanZ = k.kosei.kukakuSizeX / 2, k.kosei.kukakuSizeZ / 2
	local MAX = max or 52
	local kazu = 0
	for _ = 1, 3000 do
		if kazu >= MAX then
			break
		end
		local x = (k.rand() * 2 - 1) * (hanX - SOTO_AKI)
		local z = (k.rand() * 2 - 1) * (hanZ - SOTO_AKI)
		local takasa = 32 + k.rand() * 12
		local han = takasa * 0.28
		local kyori = tsuroKyori(k, x, z)
		if kyori >= OOKII_YOYU + han and kyori <= 64 and okeru(k, x, z, han * 2, han * 2, 0, OOKII_YOYU, 1) then
			kazu += 1
			matsu(wakuOf(k, `Matsu{bangoOf(k, "Matsu")}`, x, z, 0), takasa, k.rand)
		end
	end
end

-- 拠点の中（集団戦の場所）。広さを残すため、物見櫓 1 つと旗・篝火を、範囲の四隅のうち道から一番遠い角の近くにだけ置く。
-- 城の中（一番北と一番南の門の壁の間）の味方軍の拠点は攻められている側なので、物見櫓が燃えている
local function toride(k: Kumi, id: string)
	local item = k.kosei.kyoten[id]
	local group = `Toride{id}`
	local hx, hz = item.sizeX / 2, item.sizeZ / 2
	local bestX, bestZ, bestKyori = 1, 1, -1
	for _, kado in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
		local kyori = senKyori(k, item.x + kado[1] * (hx - 9), item.z + kado[2] * (hz - 9))
		if kyori > bestKyori then
			bestX, bestZ, bestKyori = kado[1], kado[2], kyori
		end
	end
	local tx, tz = item.x + bestX * (hx - 9), item.z + bestZ * (hz - 9)
	local monList = k.monList
	local naka = #monList > 0 and item.z > monList[1].z and item.z < monList[#monList].z
	local yake = naka and k.kosei.gun[id] == "Mikatagun"
	monomi(wakuOf(k, group, tx, tz, 0), 15, yake, "Toride", yake)
	local iro = HATA[k.kosei.gun[id]] or HATA_HOKA
	-- 旗は柵に沿って 2 本、篝火は櫓の内側。道から離れている所にだけ置く
	local AKI = Iga2ShinShiro.MICHI_AKI + 4
	local hata = {
		{ x = item.x + bestX * (hx - 19), z = item.z + bestZ * (hz - 3), yaw = if bestX > 0 then 180 else 0 },
		{ x = item.x + bestX * (hx - 3), z = item.z + bestZ * (hz - 19), yaw = if bestZ > 0 then 90 else -90 },
	}
	for _, h in hata do
		if senKyori(k, h.x, h.z) >= AKI + 3 then
			nobori(wakuOf(k, group, h.x, h.z, h.yaw), 21, iro)
		end
	end
	local kx, kz = item.x + bestX * (hx - 18.5), item.z + bestZ * (hz - 18.5)
	if senKyori(k, kx, kz) >= AKI then
		kagaribi(wakuOf(k, group, kx, kz, 0), "Toride")
	end
end

-- 拠点の入口の木戸。つながりの道が拠点の柵（範囲の縁 + 余裕）を出る所に、道を横切る向きで立てる。柱が拠点の範囲に
-- かかる（道が斜めに出る）ときは、道に沿って外へずらす
local function kidoNarabe(k: Kumi, sujiList: { Michisuji })
	local yoyu = Config.MichiShoheki.KyotenYoyu
	local hanHaba = Config.MichiShoheki.MichiHaba / 2 - 2.5
	for _, suji in sujiList do
		for hashi = 1, 2 do
			local id = if hashi == 1 then suji.a else suji.b
			local item = k.kosei.kyoten[id]
			local ten = table.clone(suji.ten)
			if hashi == 2 then
				for index = 1, #ten // 2 do
					ten[index], ten[#ten + 1 - index] = ten[#ten + 1 - index], ten[index]
				end
			end
			local deta = false
			for _, s in ayumu(ten, 0.5) do
				deta = deta
					or math.abs(s.x - item.x) >= item.sizeX / 2 + yoyu
					or math.abs(s.z - item.z) >= item.sizeZ / 2 + yoyu
				if deta then
					-- 道を横切る向き（枠の u）は (-dz, dx)
					local yaw = math.deg(math.atan2(-s.dx, -s.dz))
					local ok = true
					for _, muki in { -1, 1 } do
						ok = ok and komonoOk(k, s.x - s.dz * muki * hanHaba, s.z + s.dx * muki * hanHaba, 1.5)
					end
					-- 笠木（道の上を渡る長い材）が、どの拠点の範囲にもかからない
					local x0, x1, z0, z1 = sotoHako(s.x, s.z, hanHaba * 2 + 14, 3, yaw)
					for _, other in k.ids do
						local o = k.kosei.kyoten[other]
						ok = ok
							and not (
								x0 < o.x + o.sizeX / 2
								and x1 > o.x - o.sizeX / 2
								and z0 < o.z + o.sizeZ / 2
								and z1 > o.z - o.sizeZ / 2
							)
					end
					if ok then
						local group = `Kido{bangoOf(k, "Kido")}`
						k.kidoSuji[group] = sujiKeyOf(suji)
						kido(wakuOf(k, group, s.x, s.z, yaw), hanHaba)
						break
					end
					if
						math.abs(s.x - item.x) >= item.sizeX / 2 + yoyu + 30
						or math.abs(s.z - item.z) >= item.sizeZ / 2 + yoyu + 30
					then
						break
					end
				end
			end
		end
	end
end

-- 道沿いの明かり。拠点と門から離れた道の区間に、およそ 40 スタッドおきに、片側へ篝火か石灯籠、反対側へ幟を、左右を
-- 入れ替えながら置く（明かりの数の上限の中で、道のどこにも明かりが届くように）
local function michiAkari(k: Kumi)
	local banme = 0
	local function aki(s: Ayumi): boolean
		for _, id in k.ids do
			local item = k.kosei.kyoten[id]
			if math.abs(s.x - item.x) < item.sizeX / 2 + 10 and math.abs(s.z - item.z) < item.sizeZ / 2 + 10 then
				return false
			end
		end
		for _, mon in k.monList do
			if math.sqrt((s.x - mon.x) ^ 2 + (s.z - mon.z) ^ 2) < 30 then
				return false
			end
		end
		return true
	end
	for _, suji in k.suji do
		local ayumi = ayumu(suji.ten, 1)
		local hajime: number? = nil
		for index = 1, #ayumi + 1 do
			local hiraku = index <= #ayumi and aki(ayumi[index])
			if hiraku and not hajime then
				hajime = index
			elseif not hiraku and hajime then
				local nagasa = index - hajime
				local n = math.floor((nagasa + 20) / 40)
				for j = 1, n do
					local at = hajime + math.floor((j - 0.5) * nagasa / n)
					local s = ayumi[at]
					banme += 1
					local gawa = if banme % 2 == 0 then 1 else -1
					-- 道の左（進む向きの左）は (-dz, dx)… の符号はどちらでもよい（左右を入れ替えながら置く）
					local nx, nz = -s.dz * gawa, s.dx * gawa
					local ax, az = s.x + nx * 15, s.z + nz * 15
					if komonoOk(k, ax, az, 1.5) then
						if banme % 3 == 1 and (k.honoo.Michi or 0) > 0 then
							kagaribi(wakuOf(k, `Kagaribi{bangoOf(k, "Kagaribi")}`, ax, az, 0), "Michi")
						else
							local nokori = k.akari.Toro or 0
							if nokori > 0 then
								k.akari.Toro = nokori - 1
							end
							toro(wakuOf(k, `Toro{bangoOf(k, "Toro")}`, ax, az, 0), nokori > 0)
						end
					end
					-- 幟は、近い方の拠点の開始時の軍の色。布を道の側へ出す
					local bx, bz = s.x - nx * 16, s.z - nz * 16
					if komonoOk(k, bx, bz, 0.4) and komonoOk(k, bx + nx * 2.8, bz + nz * 2.8, 0.2) then
						local gun = k.kosei.gun[if at <= #ayumi / 2 then suji.a else suji.b]
						local yaw = math.deg(math.atan2(-nz, nx))
						nobori(wakuOf(k, `Nobori{bangoOf(k, "Nobori")}`, bx, bz, yaw), 17, HATA[gun] or HATA_HOKA)
					end
				end
				hajime = nil
			end
		end
	end
end

-- 組んでいる間の状態を、構成から作る（tane は決め打ちの乱数の種）
local function kumiOf(kosei: Kosei, tane: number): Kumi
	local ids: { string } = {}
	for id in kosei.kyoten do
		table.insert(ids, id)
	end
	table.sort(ids)
	-- 門の壁は北（z が小さい方）から順に並べる
	local monList = table.clone(kosei.mon)
	table.sort(monList, function(a, b)
		return a.z < b.z
	end)
	-- つながりの道筋と、道の中心線
	local suji: { Michisuji } = {}
	local sen: { Sen } = {}
	local nyuryokuTsunagari: { MichiShoheki.NyuryokuTsunagari } = {}
	for _, tsunagari in kosei.tsunagari do
		local a, b = kosei.kyoten[tsunagari.kyotenA], kosei.kyoten[tsunagari.kyotenB]
		if a and b then
			local ten: { Ten } = { { x = a.x, z = a.z } }
			local keiyuten: { Ten } = {}
			for _, point in tsunagari.keiyuten or {} do
				table.insert(ten, { x = point.x, z = point.z })
				table.insert(keiyuten, { x = point.x, z = point.z })
			end
			table.insert(ten, { x = b.x, z = b.z })
			table.insert(suji, { a = tsunagari.kyotenA, b = tsunagari.kyotenB, ten = ten })
			for index = 1, #ten - 1 do
				table.insert(
					sen,
					{ ax = ten[index].x, az = ten[index].z, bx = ten[index + 1].x, bz = ten[index + 1].z }
				)
			end
			table.insert(
				nyuryokuTsunagari,
				{ kyotenA = tsunagari.kyotenA, kyotenB = tsunagari.kyotenB, keiyuten = keiyuten }
			)
		end
	end
	-- 通れる範囲（道の障壁と同じ作り方。MichiShohekiService が目印から作る範囲と同じ四角になる）
	local nyuryokuKyoten: { MichiShoheki.NyuryokuKyoten } = {}
	for _, id in ids do
		local item = kosei.kyoten[id]
		table.insert(nyuryokuKyoten, { id = id, x = item.x, z = item.z, sizeX = item.sizeX, sizeZ = item.sizeZ })
	end
	local shutsugeki: { MichiShoheki.NyuryokuChiten } = {}
	for index, chiten in kosei.shutsugeki or {} do
		table.insert(shutsugeki, { id = tostring(index), x = chiten.x, z = chiten.z })
	end
	return {
		list = {},
		kazu = {},
		kosei = kosei,
		ids = ids,
		monList = monList,
		hani = MichiShoheki.build({
			kyoten = nyuryokuKyoten,
			tsunagari = nyuryokuTsunagari,
			shutsugeki = shutsugeki,
			taihi = {},
			rakuseki = {},
			okimono = kosei.okimono,
			hiroba = kosei.hiroba,
		}),
		sen = sen,
		suji = suji,
		sumi = {},
		rand = ransu(tane),
		honoo = table.clone(HONOO_WARIATE),
		akari = table.clone(AKARI_WARIATE),
		bango = {},
		michiKazu = 0,
		kidoSuji = {},
	}
end

--------------------------------------------------------------------------------------------------------------------
-- 終盤の延長（承認した版の構成で組んだ並びへ、今の構成との差だけを足す）
--------------------------------------------------------------------------------------------------------------------

-- 部品の水平の箱を、2.5 スタッド以下の間隔で測る点
local function hakoTen(x0: number, x1: number, z0: number, z1: number): { Ten }
	local nx = math.max(1, math.ceil((x1 - x0) / 2.5))
	local nz = math.max(1, math.ceil((z1 - z0) / 2.5))
	local result: { Ten } = {}
	for i = 0, nx do
		for j = 0, nz do
			table.insert(result, { x = x0 + (x1 - x0) * i / nx, z = z0 + (z1 - z0) * j / nz })
		end
	end
	return result
end

-- 承認した版の構成で組んだ部品が、今の構成（k）に合わないか。置き場所の決まり（冒頭）を、今の通れる範囲・道・拠点と、
-- 延長で足した門（tashitaMon）に当てる:
-- - 拠点の範囲の中にかかる（その拠点のまとまりのほか）
-- - 大きい物が、通れる範囲か道の障壁の柵にかかる、または足した門の壁の線に近い
-- - 扉の高さより下の物が、道の上（小物は KOMONO_AKI、ほかは MICHI_AKI）か、足した門の口にかかる。城壁は通路へ出る
-- motoSen は、前の構成にもある門の線（z）。その線へ足した門は、壁の線が前からあるので「壁の線に近い大きい物」を見ない
-- （線の両端の隅櫓を外さない。口にかかる物は見る）
local function awanai(k: Kumi, buhin: Buhin, tashitaMon: { Mon }, motoSen: { [number]: boolean }): boolean
	local shita, ue = Iga2ShinShiro.takasaOf(buhin)
	if ue <= Iga2ShinShiro.HIRATAI then
		return false
	end
	local shurui = Iga2ShinShiro.shuruiOf(buhin.group)
	local x0, x1, z0, z1 = Iga2ShinShiro.hakoOf(buhin)
	if shurui ~= "Toride" then
		for _, id in k.ids do
			local item = k.kosei.kyoten[id]
			local hx, hz = item.sizeX / 2 - 1, item.sizeZ / 2 - 1
			if x0 < item.x + hx and x1 > item.x - hx and z0 < item.z + hz and z1 > item.z - hz then
				return true
			end
		end
	end
	local ookii = shurui ~= nil and Iga2ShinShiro.OOKII[shurui] == true
	local hikui = shita < Iga2ShinShiro.KABE_TAKASA
	for _, mon in tashitaMon do
		if ookii and not motoSen[mon.z] and z0 < mon.z + MON_AKI and z1 > mon.z - MON_AKI then
			return true
		end
		local han = mon.haba / 2
		if hikui and x0 < mon.x + han and x1 > mon.x - han and z0 < mon.z + 12 and z1 > mon.z - 12 then
			return true
		end
	end
	if not ookii and not hikui then
		return false
	end
	local aki = if shurui == "Komono" then Iga2ShinShiro.KOMONO_AKI else Iga2ShinShiro.MICHI_AKI
	local kabe = shurui == "Jouheki" or shurui == "Yaguramon"
	for _, ten in hakoTen(x0, x1, z0, z1) do
		if ookii and tsuroKyori(k, ten.x, ten.z) < SAKU_ATSUSA then
			return true
		end
		if hikui and senKyori(k, ten.x, ten.z) < aki then
			return true
		end
		if hikui and kabe and MichiShoheki.contains(k.hani, ten.x, ten.z, 0.2) then
			return true
		end
	end
	return false
end

-- 外す部品の炎と明かりを、種類ごとの割り当てへ戻す
local function wariateModosu(k: Kumi, buhin: Buhin)
	local shurui = Iga2ShinShiro.shuruiOf(buhin.group)
	if buhin.honoo then
		local key = if string.sub(buhin.group, 1, 8) == "MonAkari" or shurui == "Yaguramon"
			then "Mon"
			elseif shurui == "Komono" then "Michi"
			else shurui or ""
		if HONOO_WARIATE[key] then
			k.honoo[key] = (k.honoo[key] or 0) + 1
		end
	elseif buhin.akari then
		local key = if shurui == "AkazuNoMon" then "Akazu" else "Toro"
		k.akari[key] = (k.akari[key] or 0) + 1
	end
end

-- 延長で足す門 1 つの両脇の篝火の、炎の割り当て
local ENCHO_MON_HI = 2
-- 延長の乱数の種（今は使っていない。延長で乱数を使うようになっても、承認した版の並びをずらさないよう分けてある）
local ENCHO_TANE = 1127

-- 承認した版の構成で組んだ状態（k1）から、今の構成の並びを作る（冒頭の「終盤の延長」）。組んだ状態を返す。
-- 抜け道（#334。冒頭の「抜け道」）も、同じ手順で前の構成との差だけを足す。前の構成にもある線（同じ z）へ足した門は、
-- その線の前からの門の壁の化粧を受け持ちの区間ごと組み直し（隣の口との真ん中で分け直す）、隅櫓は足さない（線の両端の
-- 隅櫓は前からある）。今の構成に合わずに外れた拠点の物（道が増えて、道から一番遠い角が変わった拠点）は組み直す
local function encho(k1: Kumi, kosei: Kosei): Kumi
	local moto = k1.kosei
	local k = kumiOf(kosei, ENCHO_TANE)
	-- 名前の番号・置いた大きい物・炎と明かりの割り当ての残り・通し番号は、1 回目から引き継ぐ
	k.kazu, k.sumi, k.honoo, k.akari, k.bango, k.michiKazu =
		k1.kazu, k1.sumi, k1.honoo, k1.akari, k1.bango, k1.michiKazu
	local hanX, hanZ = kosei.kukakuSizeX / 2, kosei.kukakuSizeZ / 2
	local motoHanZ = moto.kukakuSizeZ / 2

	-- 足した門（南から、進む順）・足した道筋・足したか変わった拠点（道筋をたどる順）
	local motoMon: { [string]: boolean } = {}
	for _, mon in moto.mon do
		motoMon[mon.id] = true
	end
	local tashitaMon: { Mon } = {}
	for index = #k.monList, 1, -1 do
		if not motoMon[k.monList[index].id] then
			table.insert(tashitaMon, k.monList[index])
		end
	end
	-- 前の構成にもある線（同じ z）と、その線へ門を足したので壁の化粧を組み直す、前からの門
	local motoSen: { [number]: boolean } = {}
	for _, mon in moto.mon do
		motoSen[mon.z] = true
	end
	local naosuMon: { Mon } = {}
	for _, mon in k.monList do
		if motoMon[mon.id] then
			for _, tashita in tashitaMon do
				if tashita.z == mon.z and not table.find(naosuMon, mon) then
					table.insert(naosuMon, mon)
				end
			end
		end
	end
	local motoSuji: { [string]: boolean } = {}
	for _, suji in k1.suji do
		motoSuji[sujiKeyOf(suji)] = true
	end
	local imaSuji: { [string]: boolean } = {}
	local tashitaSuji: { Michisuji } = {}
	for _, suji in k.suji do
		imaSuji[sujiKeyOf(suji)] = true
		if not motoSuji[sujiKeyOf(suji)] then
			table.insert(tashitaSuji, suji)
		end
	end
	local function onaji(id: string): boolean
		local a, b = moto.kyoten[id], kosei.kyoten[id]
		return a ~= nil
			and b ~= nil
			and a.x == b.x
			and a.z == b.z
			and a.sizeX == b.sizeX
			and a.sizeZ == b.sizeZ
			and moto.gun[id] == kosei.gun[id]
	end
	local tashitaKyoten: { string } = {}
	local function kyotenTasu(id: string)
		if kosei.kyoten[id] and not onaji(id) and not table.find(tashitaKyoten, id) then
			table.insert(tashitaKyoten, id)
		end
	end
	for _, suji in k.suji do
		kyotenTasu(suji.a)
		kyotenTasu(suji.b)
	end
	for _, id in k.ids do
		kyotenTasu(id)
	end

	-- 外すまとまり: 場所や軍の変わった拠点の物、無くなった道筋の木戸、動いた北の縁の外周の壁、今の構成に合わない物。
	-- 南の縁が動いても、南の外周の壁の化粧は承認した版の線に残す（冒頭）
	local hazusu: { [string]: boolean } = {}
	for _, id in k1.ids do
		if not onaji(id) then
			hazusu[`Toride{id}`] = true
		end
	end
	for group, key in k1.kidoSuji do
		if imaSuji[key] then
			k.kidoSuji[group] = key
		else
			hazusu[group] = true
		end
	end
	if hanZ ~= motoHanZ then
		hazusu.SotoKabeKita = true
	end
	for _, mon in naosuMon do
		hazusu[`Kabe{mon.id}`] = true
	end
	for _, buhin in k1.list do
		if not hazusu[buhin.group] and awanai(k, buhin, tashitaMon, motoSen) then
			hazusu[buhin.group] = true
		end
	end
	-- 場所も軍も変わっていないのに、今の構成に合わずに外れた拠点の物は、組み直す
	for _, id in k1.ids do
		if hazusu[`Toride{id}`] and onaji(id) and not table.find(tashitaKyoten, id) then
			table.insert(tashitaKyoten, id)
		end
	end
	-- 外す道の帯（無くなった道筋。まとまり Michi の中の、道筋の名前の部品）
	local hazusuMichi: { [string]: boolean } = {}
	for _, suji in k1.suji do
		if not imaSuji[sujiKeyOf(suji)] then
			hazusuMichi[`{suji.a}_{suji.b}`] = true
		end
	end
	for _, buhin in k1.list do
		local michi = buhin.group == "Michi" and hazusuMichi[(string.gsub(buhin.name, "%d+$", ""))] == true
		if hazusu[buhin.group] or michi then
			wariateModosu(k, buhin)
		else
			table.insert(k.list, buhin)
		end
	end
	-- 外したまとまりの名前の番号を戻す（組み直す物の名前が 1 から始まる）
	for key in k.kazu do
		local group, name = string.match(key, "^([^/]+)/#?(.*)$")
		if group and (hazusu[group] or (group == "Michi" and hazusuMichi[name])) then
			k.kazu[key] = nil
		end
	end

	-- 足した門の壁の化粧・櫓門・開かない門・隅櫓（燃やさない）。門の両脇の篝火の分だけ、炎の割り当てを足す
	local akazu = akazuOf(k)
	for _, mon in naosuMon do
		monKabe(k, mon, akazu[mon.id])
	end
	for index, mon in tashitaMon do
		k.honoo.Mon = (k.honoo.Mon or 0) + ENCHO_MON_HI
		monKabe(k, mon, akazu[mon.id])
		yaguramon(k, mon)
		for _, px in akazu[mon.id] do
			akazuNoMon(k, px, mon)
		end
		for _, muki in if motoSen[mon.z] then {} else sumiMukiOf(k, mon) do
			local group = `Sumiyagura{mon.id}{if muki < 0 then "Nishi" else "Higashi"}`
			local mune = if (index + (muki + 1) / 2) % 2 == 0 then 0 else 90
			sumiyagura(wakuOf(k, group, muki * (hanX - SUMI_OKU), mon.z, 0), false, false, mune)
		end
	end
	-- 外周の壁。北へ広がった分だけ足す（北の壁と、東西の壁の、承認した版の北の端から先。足した門の隅櫓の所で切る）
	if hanZ > motoHanZ then
		local soto = Iga2ShinShiro.KABE_ATSUSA / 2
		sotoKabe(k, "SotoKabeKita", 0, -hanZ + soto, 0, kosei.kukakuSizeX - 1)
		local nuki: { { number } } = {}
		for _, mon in tashitaMon do
			table.insert(nuki, { mon.z - SUMI_HABA / 2 + 0.5, mon.z + SUMI_HABA / 2 - 0.5 })
		end
		for _, item in kukanOf(-hanZ + 6, -motoHanZ + 6, nuki) do
			local chushin, nagasa = (item[1] + item[2]) / 2, item[2] - item[1]
			sotoKabe(k, "SotoKabeHigashi", hanX - soto, chushin, -90, nagasa)
			sotoKabe(k, "SotoKabeNishi", -hanX + soto, chushin, 90, nagasa)
		end
	end
	-- 足した道筋の道の帯、足したか変わった拠点の物見櫓・旗・篝火、足した道筋の木戸。松・家・櫓・道沿いの明かりは散らさない
	for _, suji in tashitaSuji do
		michiOku(k, suji)
	end
	for _, id in tashitaKyoten do
		toride(k, id)
	end
	kidoNarabe(k, tashitaSuji)
	return k
end

--------------------------------------------------------------------------------------------------------------------
-- 炎上の手直し（延長までの並びへ、通常のカメラに写る火を足す。冒頭の「炎上の手直し」）
--------------------------------------------------------------------------------------------------------------------

local ENJO = {
	-- 櫓の表（攻め寄せる側）が、端から端まで燃える門。値は炎の出る高さ: "noki" は扉の高さのすぐ上（櫓の床の縁。門の正面の
	-- 100 スタッド前後から写る）、"yane" は屋根の棟（手前の柵や塀の上に出る。150 スタッド以上離れた拠点から写る）。口と道の
	-- 上にかかるので煙は付けない。出撃地点にいちばん近い門（開幕の正面）は、ここに書かなくても "noki" で燃え、東の袖
	-- （口と道の幅の外）から煙も上がる。三の門は、五の砦の中心から約 164 離れ、砦の柵と手前の塀の上に出る高さが要るので棟
	mon = { Mon3 = "yane", Mon6 = "noki" } :: { [string]: string },
	-- 道の突き当たり（その拠点の、道と反対の側の柵のすぐ外）に、焼け落ちた建物と大きな火を置く拠点
	saki = { "DasshutsuChi" },
	-- 篝火に炎を足す拠点（延長で炎の割り当てが尽きて、炭だけになっていた拠点のうち）
	kagaribi = { "DasshutsuChi" },
}
-- 門の櫓の表の火: 扉の高さからの高さ、壁の中心から表へ出す距離（軒の先）、袖の火の幅と大きさ、表の全部の火の大きさ
local MON_HI_TAKASA = 5
local MON_HI_DE = 10
local MON_HI_SODE_HABA = 13
local MON_HI_SODE_OKISA = 7
-- 表の端から端までの火: 扉の高さからの高さと大きさ（軒の下と、屋根の棟）。軒の下は、炎の粒の下の端が扉の高さより上
local MON_HI_NOKI_TAKASA = 7
local MON_HI_NOKI_OKISA = 6
local MON_HI_YANE_TAKASA = 22
local MON_HI_YANE_OKISA = 8
-- 天守の脇の火（体の外。暗い空を背にする）: 大きさ、道の来る側の脇の火（天守の中心からの本陣寄りのずれ・脇への出・石垣の上
-- からの高さ）、反対の側の本陣寄りの角の火（中心からの出・石垣の上からの高さ）。六の砦 → 七の砦の道（距離 150〜270）から
-- HUD の文字より下（高さ 8 + 距離 / 4.3）に炎の根元が写る高さ（Studio の実測 2026-12-04）
local TENSHU_HI_OKISA = 9
local TENSHU_HI_WAKI = { yori = 6, de = 23, takasa = 25 }
local TENSHU_HI_KADO = { de = 21, takasa = 30 }
-- 道の突き当たりの焼け落ちた建物: 柵に沿った幅、奥行き、柱の高さ、火の大きさ
local SAKI_HABA = 34
local SAKI_OKUYUKI = 10
local SAKI_TAKASA = 15
local SAKI_OKISA = 8

-- 幅のある炎を 1 つ足す（見えない横長の部品に honoo。炎は部品の幅いっぱいから上がる）。(u, v) は部品の中心、y は中心の高さ、
-- su・sv は枠の u・v の向きの幅。数の割り当ては見ない（enjo が、外した数と足した数を合わせる）
local function hiHiroku(
	w: Waku,
	u: number,
	y: number,
	v: number,
	su: number,
	sv: number,
	okisa: number,
	kemuri: boolean,
	akari: Akari?
)
	hako(w, "Hi", u, y - 0.5, v, su, 1, sv, OKIBI, "SmoothPlastic", {
		transparency = 1,
		honoo = { okisa = okisa, kemuri = kemuri },
		akari = akari,
	})
end

-- まとまり group の炎の部品のうち erabu が true を返した物を並びから外し、外した数を返す。同じまとまりへ足し直す炎の名前が
-- 前と同じ番号から続くように、名前の番号も戻す
local function hiHazusu(k: Kumi, group: string, erabu: (buhin: Buhin) -> boolean): number
	local nokoru: { Buhin } = {}
	local kazu = 0
	for _, buhin in k.list do
		if buhin.group == group and buhin.honoo and erabu(buhin) then
			kazu += 1
		else
			table.insert(nokoru, buhin)
		end
	end
	k.list = nokoru
	local key = `{group}/Hi`
	if kazu > 0 and k.kazu[key] then
		k.kazu[key] = if k.kazu[key] > kazu then k.kazu[key] - kazu else nil
	end
	return kazu
end

-- 門の櫓の表の、端から端までの火（口の上も含む。煙は付けない）。doko は "noki"（櫓の床の縁。扉の高さのすぐ上）か
-- "yane"（屋根の棟）。櫓の床の縁の燃えさしも足す。扉の高さより上なので、口と開閉の見え方には掛からない
local function monHiZenbu(k: Kumi, mon: Mon, doko: string)
	local w = wakuOf(k, `Yaguramon{mon.id}`, mon.x, mon.z, 0)
	local temae = temaeOf(k, mon)
	local haba = mon.haba + 26
	local akari = { range = 46, brightness = 2.4, color = HI_AKARI }
	hako(w, "Okibi", 0, Iga2ShinShiro.KABE_TAKASA + 3.5, temae * 6.6, haba - 4, 0.4, 1.4, OKIBI, "Neon")
	if doko == "yane" then
		hiHiroku(w, 0, Iga2ShinShiro.KABE_TAKASA + MON_HI_YANE_TAKASA, 0, haba, 2, MON_HI_YANE_OKISA, false, akari)
	else
		local y = Iga2ShinShiro.KABE_TAKASA + MON_HI_NOKI_TAKASA
		hiHiroku(w, 0, y, temae * MON_HI_DE, haba, 2, MON_HI_NOKI_OKISA, false, akari)
	end
end

-- 門の櫓の表の、袖（口と道の幅の外）の火。muki は 1 で東、-1 で西。通れる範囲の上にかからなければ煙も上げる
local function monHiSode(k: Kumi, mon: Mon, muki: number)
	local w = wakuOf(k, `Yaguramon{mon.id}`, mon.x, mon.z, 0)
	local temae = temaeOf(k, mon)
	local y = Iga2ShinShiro.KABE_TAKASA + MON_HI_TAKASA
	local u = muki * (mon.haba / 2 + 1 + MON_HI_SODE_HABA / 2)
	local kemuri = true
	for _, hashi in { -1, 0, 1 } do
		for _, zure in { -1, 1 } do
			local x, z = sekai(w, u + hashi * MON_HI_SODE_HABA / 2, temae * MON_HI_DE + zure)
			kemuri = kemuri and not MichiShoheki.contains(k.hani, x, z, 0)
		end
	end
	hiHiroku(w, u, y, temae * MON_HI_DE, MON_HI_SODE_HABA, 2, MON_HI_SODE_OKISA, kemuri, {
		range = 46,
		brightness = 2.4,
		color = HI_AKARI,
	})
end

-- 焼け落ちた建物（石の土台・焦げて傾いた柱と梁・燃えさし）と、幅のある大きな炎と煙。枠の u が棟、+v が見る側
local function yakeochi(w: Waku, haba: number, okuyuki: number, takasa: number, okisa: number)
	hako(w, "Dodai", 0, 0, 0, haba, 1.2, okuyuki, ISHI_KOI, "Cobblestone")
	local ushiro, mae = -okuyuki / 2 + 1.4, okuyuki / 2 - 1.4
	-- 奥の列の柱（傾いて残る）と、その頭をつなぐ梁
	local narabi = { -0.44, -0.16, 0.14, 0.42 }
	local nobi = { 1, 0.78, 1.08, 0.7 }
	for index, yoko in narabi do
		local u = yoko * haba
		local katamuki = (index % 2 * 2 - 1) * 1.1
		bo(w, "Hashira", u, 1.2, ushiro, u + katamuki, takasa * nobi[index], ushiro + 0.6, 1.3, KOGE, "Wood")
	end
	bo(
		w,
		"Hari",
		narabi[1] * haba - 1,
		takasa * 0.96,
		ushiro + 0.5,
		narabi[3] * haba + 2,
		takasa * 1.02,
		ushiro + 0.5,
		1.1,
		KOGE,
		"Wood"
	)
	-- 手前へ落ちた梁と、手前の列の焼け残り
	bo(w, "Ochi", narabi[2] * haba, takasa * 0.74, ushiro + 0.4, narabi[2] * haba + 3, 1.7, mae, 1, KOGE, "Wood")
	bo(w, "Ochi", narabi[4] * haba, takasa * 0.66, ushiro + 0.4, narabi[3] * haba, 1.7, mae - 1, 1, KOGE, "Wood")
	for _, yoko in { -0.36, 0.3 } do
		bo(w, "Kui", yoko * haba, 1.2, mae, yoko * haba + 0.5, takasa * 0.34, mae - 0.4, 1.2, KOGE, "Wood")
	end
	hako(w, "Okibi", -haba * 0.2, 1.2, 0, haba * 0.34, 0.4, okuyuki * 0.5, OKIBI, "Neon")
	hako(w, "Okibi", haba * 0.24, 1.2, 0.6, haba * 0.26, 0.4, okuyuki * 0.4, OKIBI, "Neon")
	hiHiroku(w, 0, takasa * 0.8, 0, haba * 0.7, okuyuki * 0.4, okisa, true, {
		range = 60,
		brightness = 3,
		color = HI_AKARI,
	})
end

-- 延長まで組んだ状態（k）へ、炎上の手直しを足す。外す火と足す火の数は、上限の中で合わせてある（検査が数を固定する）
local function enjo(k: Kumi)
	-- 隅櫓の火を外す（区画の東西の端で、道の障壁の柵に隠れて通常のカメラにほぼ写らない。焼けた姿と燃えさしは残す）
	local nokoru: { Buhin } = {}
	for _, buhin in k.list do
		if not (buhin.honoo and Iga2ShinShiro.shuruiOf(buhin.group) == "Sumiyagura") then
			table.insert(nokoru, buhin)
		end
	end
	k.list = nokoru

	-- 門の櫓の表。開幕の正面の門は、屋根の端の火（高くて、出撃地点からは画面の上へ切れる）を外して、表の端から端までへ
	-- 下ろし、煙は東の袖から上げる
	local saisho = saishoNoMon(k)
	if saisho then
		hiHazusu(k, `Yaguramon{saisho.id}`, function()
			return true
		end)
		monHiZenbu(k, saisho, "noki")
		monHiSode(k, saisho, 1)
	end
	for _, mon in k.monList do
		local doko = ENJO.mon[mon.id]
		if doko and mon ~= saisho then
			monHiZenbu(k, mon, doko)
		end
	end

	-- 天守。上の重の屋根の火（いちばん高い火。煙つき）は動かさない。残りの 2 つ（五重目の脇の煙つきの火と、本陣と反対の側の
	-- 煙の無い火）を外し、体の外の空を背にする所へ大きくして出す（冒頭の「天守の火の付け替え」）。根元の軒に燃えさし
	local tenshuX: number?, tenshuZ: number? = nil, nil
	local tenshuUe = 0
	local ichiban = -math.huge
	for _, buhin in k.list do
		if buhin.group == "Tenshu" then
			if string.sub(buhin.name, 1, 8) == "Ishigaki" then
				tenshuX, tenshuZ = buhin.x, buhin.z
				tenshuUe = math.max(tenshuUe, buhin.y + buhin.sy / 2)
			end
			if buhin.honoo then
				ichiban = math.max(ichiban, buhin.y)
			end
		end
	end
	local honjin, honjinId = tekiHonjinOf(k)
	if tenshuX and tenshuZ and honjin then
		local hazushita = hiHazusu(k, "Tenshu", function(buhin)
			return buhin.y < ichiban
		end)
		if hazushita > 0 then
			-- 本陣へ入る道が来る側（南北）。道が無ければ南
			local michi = 1
			for _, suji in k.suji do
				local mae: Ten? = nil
				if suji.b == honjinId then
					mae = suji.ten[#suji.ten - 1]
				elseif suji.a == honjinId then
					mae = suji.ten[2]
				end
				if mae and mae.x * (honjin.x - tenshuX) > honjin.x * (honjin.x - tenshuX) then
					michi = if mae.z >= tenshuZ then 1 else -1
				end
			end
			local higashi = if honjin.x >= tenshuX then 1 else -1
			local w = wakuOf(k, "Tenshu", tenshuX, tenshuZ, 0, true)
			local akari = { range = 60, brightness = 2.4, color = HI_AKARI }
			local waki, kado = TENSHU_HI_WAKI, TENSHU_HI_KADO
			hako(
				w,
				"Okibi",
				higashi * waki.yori,
				tenshuUe + waki.takasa - 3,
				michi * (waki.de - 1),
				12,
				0.5,
				3,
				OKIBI,
				"Neon"
			)
			hiHiroku(
				w,
				higashi * waki.yori,
				tenshuUe + waki.takasa,
				michi * waki.de,
				1,
				1,
				TENSHU_HI_OKISA,
				true,
				akari
			)
			if hazushita > 1 then
				hako(
					w,
					"Okibi",
					higashi * (kado.de - 1.5),
					tenshuUe + kado.takasa - 0.5,
					-michi * (kado.de - 1.5),
					4,
					0.5,
					4,
					OKIBI,
					"Neon"
				)
				hiHiroku(
					w,
					higashi * kado.de,
					tenshuUe + kado.takasa,
					-michi * kado.de,
					1,
					1,
					TENSHU_HI_OKISA,
					false,
					akari
				)
				honooKata(w, higashi * kado.de, tenshuUe + kado.takasa - 2, -michi * kado.de, 12, 2.2)
			end
			honooKata(w, higashi * waki.yori, tenshuUe + waki.takasa - 3, michi * waki.de, 14, 2.4)
		end
		-- 上の重の屋根の火（動かさない火）にも炎の形を立てる（#273）
		for _, buhin in table.clone(k.list) do
			if buhin.group == "Tenshu" and buhin.honoo and buhin.y >= ichiban then
				honooKata(wakuOf(k, "Tenshu", buhin.x, buhin.z, 0, true), 0, buhin.y - 3, 0, 11, 2)
				break
			end
		end
	end

	-- 道の突き当たり。拠点へ入る道の向きの先（柵のすぐ外）へ、柵に沿って置く。置けなければ置かない
	for _, id in ENJO.saki do
		local item = k.kosei.kyoten[id]
		local mae: Ten? = nil
		for _, suji in k.suji do
			if suji.b == id then
				mae = suji.ten[#suji.ten - 1]
			elseif suji.a == id then
				mae = suji.ten[2]
			end
		end
		if item and mae then
			local dx, dz = item.x - mae.x, item.z - mae.z
			-- 道は東西か南北のどちらかへ寄せて見る（拠点の範囲は軸に平行な四角）
			local nx, nz, han = 0, 0, 0
			if math.abs(dx) > math.abs(dz) then
				nx, han = if dx > 0 then 1 else -1, item.sizeX / 2
			else
				nz, han = if dz > 0 then 1 else -1, item.sizeZ / 2
			end
			local hanare = han + Config.MichiShoheki.KyotenYoyu + OOKII_YOYU + SAKI_OKUYUKI / 2 + 0.5
			local x, z = item.x + nx * hanare, item.z + nz * hanare
			-- 枠の +v（見る側）を拠点へ向ける
			local yaw = math.deg(math.atan2(-nx, -nz))
			if okeru(k, x, z, SAKI_HABA, SAKI_OKUYUKI, yaw, OOKII_YOYU, 4) then
				yakeochi(wakuOf(k, `Taika{id}`, x, z, yaw), SAKI_HABA, SAKI_OKUYUKI, SAKI_TAKASA, SAKI_OKISA)
			end
		end
	end

	-- 篝火の炎（炭の上。kagaribi と同じ大きさと明かり）
	for _, id in ENJO.kagaribi do
		local group = `Toride{id}`
		local sumi: Buhin? = nil
		local hi = false
		for _, buhin in k.list do
			if buhin.group == group then
				if buhin.name == "Sumi" then
					sumi = buhin
				end
				hi = hi or buhin.honoo ~= nil
			end
		end
		if sumi and not hi then
			k.honoo.Toride = (k.honoo.Toride or 0) + 1
			hiOku(wakuOf(k, group, sumi.x, sumi.z, 0), "Toride", 0, 5.7, 0, 1, false, {
				range = 28,
				brightness = 2,
				color = HI_AKARI,
			})
		end
	end
end

-- 部品の並びを組む。承認した版の構成（moto）があれば、先にその構成で組み、今の構成との差だけを足す（冒頭の「終盤の延長」）。
-- enjoSuru なら、その後に炎上の手直しを足す（冒頭の「炎上の手直し」。延長のある構成だけ）
local function narabiOf(ima: Kosei, enjoSuru: boolean): { Buhin }
	-- 抜け道（#334）のある構成は、足す前の構成（mae）で延長と炎上の手直しまでを組み、最後に抜け道の差を足す
	local kosei = ima.mae or ima
	local moto = kosei.moto
	local k = kumiOf(moto or kosei, 154)
	jimenToMichi(k)
	jouheki(k)
	tenshuOku(k)
	wakiYagura(k)
	ieNarabe(k)
	matsuNarabe(k)
	for _, id in k.ids do
		toride(k, id)
	end
	kidoNarabe(k, k.suji)
	michiAkari(k)
	if moto then
		local k2 = encho(k, kosei)
		if enjoSuru then
			enjo(k2)
			if ima.mae then
				-- 抜け道の道の帯は、今までの帯より下の高さに置く（道の帯は 1 本ごとに 0.004 ずつ高くしてあり、続きの番号だと
				-- 上の面が床から 0.15 を超える。区間は 3 つ。重なる帯どうしの高さは今までどおり違う）
				k2.michiKazu = -4
				return encho(k2, ima).list
			end
		end
		return k2.list
	end
	return k.list
end

-- 城の道具（ここと Iga3Shiro.luau）は、東西に抜ける門（Mon.luau の tate）を組めない。門の並び mon に混ざっていたら止める（止めないと、
-- その門だけ黙って抜ける）。組めるのは陣の道具（Iga4Jin.luau）
function Iga2ShinShiro.tateTomeru(mon: { any })
	for _, item in mon do
		assert(not item.tate, `門 {item.id}: 城の道具は東西に抜ける門を組めない`)
	end
end

-- 部品の並びを組む（Roblox に依存しない。同じ構成からは同じ並びを返す）
function Iga2ShinShiro.buhinOf(kosei: Kosei): { Buhin }
	Iga2ShinShiro.tateTomeru(kosei.mon)
	return narabiOf(kosei, true)
end

-- 炎上の手直しの前までの並び（版 2026-11-27.1。2026-12-03 の時点でプレースに置いてある城）。検査が、動いた部品を数えるのに使う
function Iga2ShinShiro.enchoMadeOf(kosei: Kosei): { Buhin }
	return narabiOf(kosei, false)
end

-- 承認した版（2026-11-21.6）の構成と、今の構成（終盤の延長。Haichi.luau の Iga2Shin の 2026-11-27 の節）との差
local MOTO = {
	-- 区画の南北の大きさ（原点対称）
	kukakuSizeZ = 1300,
	-- 延長で足した拠点（通るつながりごと除く）
	tashita = { "Toride10", "Toride11" },
	-- 延長で ID の変わった拠点（今の ID から引く、承認した版の ID）。九の砦は、前の脱出地点の場所に置いた
	yomikae = { Toride9 = "DasshutsuChi" } :: { [string]: string },
	-- 承認した版での位置と大きさ（今の構成と違う拠点だけ）
	kyoten = { DasshutsuChi = { x = -120, z = -560, sizeX = 80, sizeZ = 80 } } :: { [string]: Kyoten },
	-- 延長で足した門
	mon = { "Mon5", "Mon6" },
}

-- 承認した版の構成（今の構成から MOTO の差を引く）。延長の無い構成（足した拠点が無い、区画が広がっていない）なら nil
local function motoOf(kosei: Kosei): Kosei?
	if kosei.kukakuSizeZ <= MOTO.kukakuSizeZ then
		return nil
	end
	for _, id in MOTO.tashita do
		if not kosei.kyoten[id] then
			return nil
		end
	end
	for id in MOTO.yomikae do
		if not kosei.kyoten[id] then
			return nil
		end
	end
	local kyoten: { [string]: Kyoten } = {}
	for id, item in kosei.kyoten do
		if not table.find(MOTO.tashita, id) and not MOTO.yomikae[id] then
			kyoten[id] = item
		end
	end
	for id, item in MOTO.kyoten do
		kyoten[id] = item
	end
	local tsunagari: { Tsunagari } = {}
	for _, item in kosei.tsunagari do
		if not table.find(MOTO.tashita, item.kyotenA) and not table.find(MOTO.tashita, item.kyotenB) then
			table.insert(tsunagari, {
				kyotenA = MOTO.yomikae[item.kyotenA] or item.kyotenA,
				kyotenB = MOTO.yomikae[item.kyotenB] or item.kyotenB,
				keiyuten = item.keiyuten,
			})
		end
	end
	local mon: { Mon } = {}
	for _, item in kosei.mon do
		if not table.find(MOTO.mon, item.id) then
			table.insert(mon, item)
		end
	end
	return {
		kukakuSizeX = kosei.kukakuSizeX,
		kukakuSizeZ = MOTO.kukakuSizeZ,
		kyoten = kyoten,
		tsunagari = tsunagari,
		mon = mon,
		heitanTsunagari = kosei.heitanTsunagari,
		shutsugeki = kosei.shutsugeki,
		gun = kosei.gun,
		honjin = kosei.honjin,
	}
end

-- 配置の構成（Haichi.luau の定義）から、読む形を作る（承認した版の構成 moto は付けない。どの城の部品の表も同じ形を読む）
local function kihonKoseiOf(haichi: any): Kosei?
	local mejirushi = haichi and haichi.shikenMejirushi
	if not mejirushi or not mejirushi.mon then
		return nil
	end
	local gun, honjin = {}, {}
	for _, kyoten in haichi.kyoten do
		gun[kyoten.id] = kyoten.gun
		honjin[kyoten.id] = kyoten.honjin == true
	end
	return {
		kukakuSizeX = mejirushi.kukakuSizeX,
		kukakuSizeZ = mejirushi.kukakuSizeZ,
		kyoten = mejirushi.kyoten,
		tsunagari = mejirushi.tsunagari,
		mon = mejirushi.mon,
		heitanTsunagari = haichi.heitanTsunagari or {},
		shutsugeki = mejirushi.shutsugekiChiten,
		hiroba = mejirushi.hiroba,
		gun = gun,
		honjin = honjin,
	}
end

-- 抜け道（#334。本人の依頼 2026-12-05。Haichi.luau の Iga2Shin の八の砦 → 七の砦のつながりと、三の門の壁の西の門）で
-- 足したつながり（両端の拠点 ID）と門。版 2026-12-04.2 までの並びは、これを除いた構成で組む
local NUKEMICHI = {
	tsunagari = { { "Toride8", "Toride7" } },
	mon = { "NukeMon" },
}

-- 抜け道を足す前の構成（今の構成から NUKEMICHI の差を引く）。抜け道の無い構成なら nil
local function maeOf(kosei: Kosei): Kosei?
	local function nuke(item: Tsunagari): boolean
		for _, pair in NUKEMICHI.tsunagari do
			if
				(item.kyotenA == pair[1] and item.kyotenB == pair[2])
				or (item.kyotenA == pair[2] and item.kyotenB == pair[1])
			then
				return true
			end
		end
		return false
	end
	local tsunagari: { Tsunagari } = {}
	for _, item in kosei.tsunagari do
		if not nuke(item) then
			table.insert(tsunagari, item)
		end
	end
	local mon: { Mon } = {}
	for _, item in kosei.mon do
		if not table.find(NUKEMICHI.mon, item.id) then
			table.insert(mon, item)
		end
	end
	if #tsunagari == #kosei.tsunagari and #mon == #kosei.mon then
		return nil
	end
	local mae = table.clone(kosei)
	mae.tsunagari = tsunagari
	mae.mon = mon
	mae.mae = nil
	return mae
end

-- 配置の構成（Haichi.luau の定義）から、この道具の読む形を作る
function Iga2ShinShiro.koseiOf(haichi: any): Kosei?
	local kosei = kihonKoseiOf(haichi)
	if kosei then
		local mae = maeOf(kosei)
		kosei.moto = motoOf(mae or kosei)
		if mae then
			mae.moto = kosei.moto
			kosei.mae = mae
		end
	end
	return kosei
end

-- 共通の組み立ての道具（#240 の PM判断 2026-12-03 17:10）。ほかの城の部品の表（Iga3Shiro.luau）が、同じ部品の作り方・
-- 同じ門の線の決まりで自分の並びを組むのに使う。置き方（どこに何を置くか・火と明かりの割り当て）は、表ごとに持つ。
-- 道具の中身は今はこのモジュールにある（部品の作り方を別のモジュールへ移すのは後。伊賀2 の並びを動かさないため）
-- - kumiOf・koseiOf: 組んでいる間の状態と、配置の構成から読む形。wakuOf・oku・hako・yane・koshiyane・sumiSori・mado:
--   部品を足す（屋根のくさびは yane・koshiyane を通す）
-- - monKabe・sumiMukiOf・sotoKabeMeguri: 門の線の決まりを持つ物（同じ線に並ぶ門は 1 枚の壁に口が並び、隅櫓と外周の壁の
--   切れ目は線ごと）。monSode・monYagura・sumiyagura・michiOku: 門の袖と櫓・隅櫓・道の帯
-- - IRO: 色。JIMEN_UE: 曲輪の地面の上の面の高さ。SUMI_OKU: 区画の縁から隅櫓の中心までの距離
-- - 郭の壁・堀・明かり・松（#283）: kabeKesho（壁の化粧の 1 区間）・kukanOf（区間から抜く）・tsuroKyori（点から通れる範囲
--   までの距離）と OOKII_YOYU（大きい物を通れる範囲の縁から離す距離）・monAkari と michiAkari（門の両脇と道沿いの篝火・
--   石灯籠・幟。通路の中の小物で、構成の sakeru を避ける。数は Kumi の honoo・akari の割り当てまで）・matsuNarabe（松。
--   置いた大きい物の箱 Kumi の sumi を避ける）
Iga2ShinShiro.dogu = {
	kabeKesho = kabeKesho,
	kukanOf = kukanOf,
	tsuroKyori = tsuroKyori,
	monAkari = monAkari,
	michiAkari = michiAkari,
	matsuNarabe = matsuNarabe,
	OOKII_YOYU = OOKII_YOYU,
	kumiOf = kumiOf,
	koseiOf = kihonKoseiOf,
	wakuOf = wakuOf,
	oku = oku,
	hako = hako,
	yane = yane,
	koshiyane = koshiyane,
	sumiSori = sumiSori,
	mado = mado,
	monKabe = monKabe,
	sumiMukiOf = sumiMukiOf,
	sotoKabeMeguri = sotoKabeMeguri,
	monSode = monSode,
	monYagura = monYagura,
	sumiyagura = sumiyagura,
	michiOku = michiOku,
	-- 伊賀3 の小物（#347。Iga3Komono.luau）が使う分。どれも今までの関数をそのまま出すだけ
	tate = tate,
	tama = tama,
	bo = bo,
	senKyori = senKyori,
	sotoHako = sotoHako,
	bangoOf = bangoOf,
	ayumu = ayumu,
	kagaribi = kagaribi,
	toro = toro,
	kido = kido,
	monomi = monomi,
	kura = kura,
	yashiki = yashiki,
	nagaya = nagaya,
	-- 甲賀3 の城（#695。Koga3Shiro.luau）が使う分。燃える前の同じ城を、同じ作り方で組む
	nijuyagura = nijuyagura,
	tenshu = tenshu,
	matsu = matsu,
	sotoKabe = sotoKabe,
	IE_SOTO = IE_SOTO,
	IRO = {
		ISHI = ISHI,
		ISHI_KOI = ISHI_KOI,
		SHIKKUI = SHIKKUI,
		KAWARA = KAWARA,
		KI = KI,
		KI_KOI = KI_KOI,
		TETSU = TETSU,
		KIN = KIN,
		MADO = MADO,
		TSUCHI = TSUCHI,
		JARI = JARI,
		ISHIDATAMI = ISHIDATAMI,
	},
	JIMEN_UE = JIMEN_UE,
	SUMI_OKU = SUMI_OKU,
}

return Iga2ShinShiro
