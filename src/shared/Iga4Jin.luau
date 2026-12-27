--!strict
-- 伊賀4「雑賀の山の決戦」（Iga4）の、陣・柵・櫓・蔵・祭壇の建物と門の見た目の部品の並び（#423。本人 2026-12-07「マップの
-- 品質はこれまでと比べて最高潮に」）。Roblox に依存しない。伊賀3 の甲賀の城の表（Iga3Shiro.luau）と同じ持ち方で、組み立ては
-- Iga2ShinShiroKumitate.luau、プレースへ置くのは道具 tools/place/iga4_kukaku.luau（区画の下の Folder「Jin」）。
--
-- 使い回す共通の部品
-- - 部品の作り方（箱・円柱・棒・屋根・裳階・篝火・石灯籠・木戸）と、構成の読み方・通れる範囲の四角: Iga2ShinShiro.dogu
-- - 陣の道具（床几・置き盾・竹束・俵・荷車・槍立て・木箱・桶・逆茂木・井戸など）: Iga3Komono.DOGU
-- - サーバーが出撃のたびに置く物（祭壇の灯・ずれて出る隊・出撃地点）の周りを空ける四角: Iga3Shiro.koseiOf（ステージ ID で引く）
-- - 紋の面と、拠点の所属で替える布の印: 部品の欄 mon・kyotenIro（組み立てが Kamon.luau と KyotenService の口に乗せる）
-- - 模様の材質: Iga3Shiro.moyoOf（Moyo.luau の MaterialVariant の名前）
-- - 門の扉は今までどおり MonService の門扉（Mon.MITAME の Monpi）。ここで置くのは、壁の化粧と口のまわりの構えだけ
--
-- 位置と高さを決め打ちしない
-- - 拠点・門・つながりの位置は、配置の構成（Haichi.luau の Iga4 の shikenMejirushi）から読む。ここには持たない
-- - 地面の高さは、地形の高さの関数（Iga4Chikei.takasaOf(段の倍率)。床の上の面が 0）から読む。buhinOf の 2 つ目の引数で
--   差し替えられる（道具の DAN と検査が使う）。部品は平らな地面（高さ 0）に組んでから、置く場所の地面の高さを足す
-- - 拠点の物は、拠点の台（範囲と、その外へ Iga4Chikei.DAI_YOYU 8。平ら）の内側だけに置く: 範囲の縁から 2 外の線（道の障壁の
--   柵と同じ線。伊賀4 は道の障壁を置かないが、道の口を空けた区間は同じ計算 MichiShoheki.build から読む）をはさんで、内へ
--   OBI.uchi・外へ OBI.soto の帯。斜面に土台で受ける物は作らない（地形の版が変わるたびに浮き・埋まりが出る）
-- - 門の壁の化粧は、門ごとに口の地面の高さから立つ（MonService の壁と同じ。Mon.kabeOf と同じ四角）。地形が壁の上の端より
--   高い所（山に埋まる所）には置かない
--
-- 灰箱の寸法と道筋を変えない（伊賀3 の表と同じ決まり）
-- - 全部品が見た目だけ（組む側が Anchored にし、CanCollide・CanTouch・CanQuery を切る）。兵と将の動きを止めない
-- - 道の口（幅は Config.MichiShoheki.MichiHaba）・門の口と扉の開く側・サーバーが置く物の周りには置かない。拠点の範囲の中へは
--   縁から OBI.uchi − 2 までしか入らない（戦う広さを削らない）
--
-- 雑賀の見分け（伊賀3 の甲賀の城 = 石垣・漆喰・瓦と緑の布）
-- - 板塀・板葺き・土塁と丸太の柵（漆喰と瓦は絵巻蔵だけ）。布は雑賀の橙に黒の二つ引き（替えない布: 雑賀の本陣・門・鉄砲櫓）
-- - 紋はクラン Saika の面で組む。Kamon.luau に画像の行が無い間は空の面（色と二つ引きだけ）。行を足したら置き直す
-- - 通常拠点の陣幕・幟・小さな旗は、伊賀3 と同じく拠点の所属の軍の色と紋に替わる（kyotenIro）
--
-- 本山の鉄砲櫓（Yagura）の屋根の下: 屋根付きの鉄砲櫓（TeppoYagura）ごとに、屋根の下の四角を yaneShitaOf が返し、同じ所に
-- 見えない板（名前 YaneShita）を置く（#407 の屋根の下の印が読める）
-- 撃ち口（#503）: 屋根付きの鉄砲櫓の胸壁の狭間（TeppoSama）の水平の位置を uchiguchiOf が返す（部品は足さない。配置の部隊の
-- 飛び道具の欄 uchiguchi へ写す。射線の帯の元になる点）。平野の柵の狭間（SakuSama。地面から 13.4）と雑賀の本陣の大櫓の窓
-- （20.6）は、兵の体が立てる高さでないので返さない
--
-- 本山（KARUI の 3 拠点と、Kido の門 2 つとその壁）は特に軽く作る（#423 の PM判断 2026-12-08。本山の櫓の前の描く数は、敵の
-- 体だけで伊賀3 の最大を超えている）
-- - 見える部品の材質を KARUI_ZAIRYO で 3 つ（WoodPlanks・Fabric・Cobblestone）にまとめる。色の違いは部品の Color だけで出す
--   （漆喰の白・瓦の灰も板の材質に塗る）。模様の材質と合わせた組も 3 つだけ（WoodPlanks + Ita・Cobblestone + Ishigaki・
--   Fabric。石は濃い石の色でいちばん長い辺 8 以上にそろえ、模様なしの Cobblestone を作らない）
-- - 炎・明かり・光る部品（Neon）を置かない（篝火・石灯籠は、両翼の山の門・連合の本陣・祭壇だけ）
-- - 道具の数を DOGU_KAZU.karui までにし、陣幕の白い帯・木の柵を省く。量は JIN の行と DOGU_KAZU・MAKU_KAZU で決める

local Iga2ShinShiro = require("./Iga2ShinShiro")
local Iga3Komono = require("./Iga3Komono")
local Iga3Shiro = require("./Iga3Shiro")
local Iga4Chikei = require("./Iga4Chikei")
local Mon = require("./Mon")

local D = Iga2ShinShiro.dogu
local IRO = D.IRO

type Kumi = Iga2ShinShiro.Kumi
type Waku = Iga2ShinShiro.Waku

local Iga4Jin = {}

Iga4Jin.VERSION = "2026-12-11.3"
Iga4Jin.STAGE = "Iga4"
Iga4Jin.FOLDER = "Jin"
Iga4Jin.MARK = "Iga4Jin"
-- 部品の数の上限（#423「部品は伊賀3 並み（約 4000）まで」。景色の Keshiki が 1967 なので、建物は 2030 まで）
Iga4Jin.BUHIN_MAX = 2030
-- 明かり（PointLight。炎を含む）と炎の数の上限（伊賀3 の 66・51 よりずっと少なく。スマホの重さ）。両翼の山の門の篝火 2 ずつ・
-- 連合の本陣の篝火 2・祭壇の篝火 2 と石灯籠 2 だけ。本山には置かない
Iga4Jin.AKARI_MAX = 10
Iga4Jin.HONOO_MAX = 8
-- 門の壁（Config.luau の Mon 節）と、平たい物の厚み（伊賀2・伊賀3 の表と同じ値）
Iga4Jin.KABE_TAKASA = Iga2ShinShiro.KABE_TAKASA
Iga4Jin.KABE_ATSUSA = Iga2ShinShiro.KABE_ATSUSA
Iga4Jin.HIRATAI = Iga2ShinShiro.HIRATAI
-- 拠点の物を置く帯: 範囲の縁から 2 外の線（SEN）をはさんで、内へ uchi・外へ soto。屋根の軒と物見櫓の脚は、線から NOKI まで
Iga4Jin.SEN = 2
Iga4Jin.OBI = { uchi = 4, soto = 4 }
Iga4Jin.NOKI = 5.9
-- 地面の下へ沈める深さ（Terrain は 4 刻みで、上面は図の高さから少しずれる）。組んだ物は地面からこの深さだけ下げて置き、
-- 柱・土台は、さらに NE だけ下から立てる
Iga4Jin.SHIZUMI = 0.4
Iga4Jin.NE = 1
-- 区間の端から空ける長さ（角・道の口）と、線に沿う柵を置かない門の線からの距離（伊賀3 の JIN.MON_AKI と同じ）
Iga4Jin.KADO = 5
Iga4Jin.KUCHI = 1.2
Iga4Jin.MON_AKI = 11.5
-- 陣幕（下の端の高さ・布の高さ・紋の板の一辺・紋の間隔・長さの上限と下限・幕串の間隔）。高さと紋は伊賀3 の JIN と同じ値。
-- 伊賀4 は道の障壁の柵が無いので、陣を長い幕で囲う（布は長さによらず部品 1 つ）
Iga4Jin.MAKU = { shita = 2.5, takasa = 8, mon = 5, kankaku = 40, nagasa = 36, mijikai = 12, kushi = 18 }
-- 通常拠点の陣幕の数（軽く作る拠点は karui）
Iga4Jin.MAKU_KAZU = { futsu = 3, karui = 2 }
-- 陣幕の前に置ける道具の高さの上限（陣幕の下の端より低い）
Iga4Jin.MAKU_MAE = 2.4
-- 本陣の奥の陣幕（1 枚の長さと枚数の上限）
Iga4Jin.OKU = { nagasa = 16, kazu = 4 }
-- 幟・本陣の大幟・小さな旗（竿の高さ、布の幅と長さ、紋の板の一辺）
Iga4Jin.NOBORI = { takasa = 27, haba = 3, nagasa = 9, mon = 2.6 }
Iga4Jin.ONOBORI = { takasa = 32, haba = 4, nagasa = 12, mon = 3.5 }
Iga4Jin.KOBATA = { takasa = 23, haba = 2.5 }
-- 門の袖の上の雑賀の幟（竿は壁の上の端から立つ）
Iga4Jin.MON_NOBORI = { takasa = 20, haba = 3.4, nagasa = 10, mon = 2.8 }
-- 門の壁の化粧: 1 区間の長さの上限（軽く作る壁は karui）、狭間の間隔（軽く作る壁は samaKarui）、平野の柵の上に雑賀の幟を
-- 立てる区間の長さの下限 hata、壁の上の端から deru より下に
-- 地面があれば露出とみなす、露出の区間を埋まる側へ延ばす長さ nobasu、地面を調べる刻み kizami と壁の真ん中からの距離 men
Iga4Jin.KABE =
	{ nagasa = 72, karui = 130, sama = 28, samaKarui = 60, hata = 20, deru = 1, nobasu = 4, kizami = 4, men = 4 }
-- 門の袖（口の端から壁の化粧が始まるまで）
Iga4Jin.SODE = 12.5

-- 門の構えの種類（門 ID → 種類。配置に無い門 ID は MON_KITEI）。Saku は平野の柵（土塁と丸太の柵、冠木門）、Yama は両翼の
-- 山の門（石垣と板塀、櫓門）、Kido は本山の木戸（石垣と板塀、櫓門に雑賀の幕と篝火）
Iga4Jin.MON = {
	OneMon = "Yama",
	HigashiMon = "Yama",
	SakuMonNishi = "Saku",
	SakuMonNaka = "Saku",
	SakuMonHigashi = "Saku",
	HonzanKido = "Kido",
	HonjinKido = "Kido",
} :: { [string]: string }
Iga4Jin.MON_KITEI = "Saku"

-- 軽く作る拠点（本山の 3 拠点。#423「本山はいま一番重い場所」）と、軽く作る門の構えの種類（本山の木戸 2 つと、その壁）
Iga4Jin.KARUI = { Yagura = true, Emakigura = true, SaikaHonjin = true } :: { [string]: boolean }
Iga4Jin.KARUI_MON = { Kido = true } :: { [string]: boolean }
Iga4Jin.DOGU_KAZU = { futsu = 5, karui = 2 }
-- 軽く作る所の、見える部品の材質の替え（元の材質 → 替える材質。無い材質はそのまま）。残るのは WoodPlanks・Fabric・Cobblestone
Iga4Jin.KARUI_ZAIRYO = {
	Wood = "WoodPlanks",
	Metal = "WoodPlanks",
	SmoothPlastic = "WoodPlanks",
	Plaster = "WoodPlanks",
	Slate = "WoodPlanks",
	Neon = "WoodPlanks",
} :: { [string]: string }
-- 軽く作る所（本山の 3 拠点と木戸 2 つとその壁）の、部品の数と（材質, 色）の種類の数の上限（検査が見張る。減らす時は JIN の
-- 行と DOGU_KAZU を変える）
Iga4Jin.KARUI_MAX = { buhin = 420, shurui = 22 }

-- 拠点ごとの並び（拠点 ID → 行。配置に無い拠点 ID は JIN_KITEI）
-- - honjin: 本陣の布と紋のクラン（替えない布。奥の陣幕にクランを交互に並べる）。省くと通常拠点（所属の軍の色と紋に替わる布）
-- - tatemono: 建物の並び（mono は下の TATEMONO の名前、hen は置きたい辺 N・S・E・W の並び。置けなければほかの辺）
-- - kido: 道の口（同じ辺で向かい合う柵の端）に木戸を立てる数
-- - saku: 残った線に木の柵を立てる長さの上限（0 は立てない）
-- - dogu: 道具の並び（Iga3Komono.DOGU の名前。DOGU_KAZU まで）。doguHen は置きたい辺
export type Chumon = { mono: string, hen: string? }
export type Gyo = {
	honjin: { string }?,
	tatemono: { Chumon }?,
	kido: number?,
	saku: number?,
	dogu: { string }?,
	doguHen: string?,
	-- 範囲の中に散らす枯れ草の株の数（#654。省くと無し）
	kusa: number?,
}
Iga4Jin.JIN = {
	-- 連合の本陣（伊賀・風魔・甲賀の紋を交互に）
	RengoJin = {
		honjin = { "Iga", "Fuma", "Koga" },
		tatemono = { { mono = "Bakusha", hen = "WE" } },
		dogu = { "KagaribiHi", "KagaribiHi", "Shogi", "Shogi", "Yaridate", "Tawara3" },
	},
	-- 雨乞いの祭壇（鳥居と祭壇、斎竹。灯 4 つはサーバーが置く要石）
	Saidan = {
		tatemono = { { mono = "Saidan", hen = "EN" }, { mono = "Imidake", hen = "N" }, { mono = "Imidake", hen = "S" } },
		dogu = { "KagaribiHi", "KagaribiHi", "ToroHi", "ToroHi" },
	},
	-- 関の陣（木戸と柵、物見櫓）
	SekiJin = {
		tatemono = { { mono = "Monomi", hen = "N" } },
		kido = 1,
		saku = 32,
		dogu = { "Tate", "Takataba", "Sakamogi", "Yaridate", "Tawara3", "Kibako" },
		doguHen = "S",
	},
	-- 西の物見台（物見の 3 拠点は大物見櫓。#508）
	MonomiNishi = {
		tatemono = { { mono = "MonomiOyagura", hen = "NE" }, { mono = "Bakusha", hen = "W" } },
		dogu = { "Tate", "Yaridate", "Maki", "Oke" },
	},
	-- 中の林（林の中の陣。逆茂木）
	NakaHayashi = {
		tatemono = { { mono = "MonomiOyagura", hen = "E" }, { mono = "Bakusha", hen = "N" } },
		dogu = { "Sakamogi", "Sakamogi", "Takataba", "Maki", "Iwa" },
		doguHen = "S",
	},
	-- 東の沢（水場の陣）
	HigashiSawa = {
		tatemono = { { mono = "MonomiOyagura", hen = "E" }, { mono = "Bakusha", hen = "N" } },
		dogu = { "Ido", "Oke", "Kuruma", "Tawara2", "Iwa" },
	},
	-- 柵の拠点 3 つ（鉄砲隊の陣。柵の線へ向く南に竹束と仕寄り）
	SakuNishi = { dogu = { "Takataba", "Shiyori", "Takataba", "Yaridate", "Tate" }, doguHen = "S" },
	SakuNaka = {
		tatemono = { { mono = "Bakusha", hen = "N" } },
		dogu = { "Takataba", "Shiyori", "Takataba", "Yaridate", "Tawara3" },
		doguHen = "S",
	},
	SakuHigashi = { dogu = { "Takataba", "Shiyori", "Takataba", "Yaridate", "Tate" }, doguHen = "S" },
	-- 尾根口（木戸と逆茂木）
	OneGuchi = {
		kido = 1,
		dogu = { "Sakamogi", "Sakamogi", "Tate", "Takataba" },
		doguHen = "S",
	},
	-- 尾根の鉄砲陣
	OneTeppo = { dogu = { "Takataba", "Shiyori", "Takataba", "Yaridate", "Kibako" }, doguHen = "SE" },
	-- 火薬蔵 2 つ（蔵 2 棟と火薬の樽、柵）
	KuraNishi = {
		tatemono = { { mono = "Kura", hen = "W" }, { mono = "Kura", hen = "N" }, { mono = "Taru", hen = "E" } },
		dogu = { "Kibako", "Tawara3", "Oke", "KurumaNi" },
	},
	KuraHigashi = {
		tatemono = { { mono = "Kura", hen = "E" }, { mono = "Kura", hen = "N" }, { mono = "Taru", hen = "W" } },
		dogu = { "Kibako", "Tawara3", "Oke", "KurumaNi" },
	},
	-- 尾根の砦（柵で囲い、物見櫓と小屋）
	OneToride = {
		tatemono = { { mono = "MonomiTakai", hen = "E" }, { mono = "Kura", hen = "W" } },
		kido = 1,
		saku = 44,
		dogu = { "Tate", "Yaridate", "Tawara3", "Takataba", "Maki" },
	},
	-- 東の麓
	HigashiFumoto = {
		tatemono = { { mono = "Bakusha", hen = "E" } },
		dogu = { "Tate", "Sakamogi", "Tawara2", "Oke" },
	},
	-- 狐白の陣（白い幕舎と物見櫓）
	KohakuJin = {
		tatemono = { { mono = "BakushaShiro", hen = "E" }, { mono = "Monomi", hen = "W" } },
		dogu = { "Shogi", "Yaridate", "Tate", "Kibako" },
	},
	-- 本山の鉄砲櫓（屋根付き。木戸へ向く南に 2 棟）
	Yagura = {
		tatemono = { { mono = "TeppoYagura", hen = "S" }, { mono = "TeppoYagura", hen = "S" } },
		dogu = { "Tate", "Kibako" },
	},
	-- 絵巻蔵（白い壁と灰の屋根の宝蔵）
	Emakigura = {
		tatemono = { { mono = "Hozo", hen = "NE" } },
		dogu = { "Kibako" },
	},
	-- 雑賀の本陣（雑賀の橙の陣幕と大幟、大櫓）
	SaikaHonjin = {
		honjin = { "Saika" },
		tatemono = { { mono = "Oyagura", hen = "S" }, { mono = "Bakusha", hen = "WE" } },
		dogu = { "Tate", "Kibako" },
	},
} :: { [string]: Gyo }
Iga4Jin.JIN_KITEI = { dogu = { "Tate", "Tawara3", "Maki" } } :: Gyo

-- 色（RGB）
local SAIKA_DAIDAI = { 200, 120, 40 } -- 雑賀の橙（Colors.luau の Clan.Saika と同じ値。検査が照らす）
local SAIKA_KURO = { 30, 28, 30 } -- 二つ引きの黒
local ITA = { 126, 96, 62 } -- 板（伊賀3 の小物の板と同じ）
local YANE = { 74, 60, 46 } -- 板葺きの屋根
local DORUI = { 112, 100, 74 } -- 土塁
local DORUI_UE = { 98, 104, 70 } -- 土塁の肩（草まじり）
local SHIRO_OBI = { 226, 220, 204 } -- 陣幕の上の白い帯
local SHIRO_NUNO = { 232, 228, 218 } -- 白い幕舎・紙垂
local NAWA = { 204, 186, 132 } -- 注連縄
local OKE = { 112, 84, 54 } -- 樽
local TAIKO_DO = { 140, 60, 40 }
local TAIKO_KAWA = { 222, 206, 172 }
-- 紋の板（見えない。伊賀3 の紋の板と同じ色と材質）と、紋を貼る面
local MON_ITA = { 232, 228, 218 }
local MON_MEN = { "Front", "Back" }

Iga4Jin.SAIKA_IRO = SAIKA_DAIDAI

-- 本陣の布（クランごと。伊賀・風魔・甲賀は伊賀3 の本陣の布と同じ値）。shima は幟の二つ引きと陣幕の帯の色
type Nuno = { color: { number }, kyotenIro: string?, kamon: string?, shima: { number }? }
local KURAN_NUNO: { [string]: Nuno } = {
	Iga = { color = { 36, 40, 60 }, kamon = "Iga" },
	Fuma = { color = { 92, 44, 110 }, kamon = "Fuma" },
	Koga = { color = { 58, 96, 48 }, kamon = "Koga" },
	Saika = { color = SAIKA_DAIDAI, kamon = "Saika", shima = SAIKA_KURO },
}
-- 拠点の布を置く時の色（開始時の軍。Colors.luau の Gun と同じ値。出撃している間は KyotenService が塗る）
local GUN_NUNO: { [string]: { number } } = {
	Mikatagun = { 60, 130, 230 },
	Tekigun = { 220, 60, 50 },
}
local NUNO_HOKA = { 200, 200, 200 }
-- 帯の色が無いクランの、垂れ幕と横幕の上の帯
local NUNO_FUCHI = { 30, 28, 30 }

export type Buhin = Iga2ShinShiro.Buhin
export type Kosei = Iga2ShinShiro.Kosei
-- 地面の高さ（区画の中心からの x・z → 床の上の面からの高さ）
export type Takasa = (x: number, z: number) -> number
-- 部品の数の内訳（拠点 ID・門 ID → 数。kabe は門の壁の化粧）
export type Uchiwake = { kyoten: { [string]: number }, mon: { [string]: number }, kabe: { [string]: number } }
-- 屋根の下の四角（区画の中心からの真ん中と、東西・南北の大きさ。shita・ue は床の上の面からの高さ）
export type YaneShita = {
	kyoten: string,
	x: number,
	z: number,
	sizeX: number,
	sizeZ: number,
	shita: number,
	ue: number,
}
-- 撃ち口（#503。鉄砲櫓の胸壁の狭間の、区画の中心からの水平の位置）
export type Uchiguchi = { kyoten: string, x: number, z: number }

-- 部品の水平の箱・高さ・数（伊賀2 の表と同じ数え方）
Iga4Jin.hakoOf = Iga2ShinShiro.hakoOf
Iga4Jin.takasaOf = Iga2ShinShiro.takasaOf
Iga4Jin.kazuOf = Iga2ShinShiro.kazuOf

-- 拠点の柵の線の区間（道の口で切れている）。始まり (ax, az) から向き (dx, dz) へ nagasa。(nx, nz) は範囲の外。hen は拠点の
-- どの辺か（N・S・E・W）。tsukatta は使った区間 { t0, t1, 種類 }（種類は 1 建物、2 陣幕、3 柵・竿、4 道具。okeru に渡す 5 は
-- 木戸の柱で、使った区間には 1 で書く）
type Saku = {
	ax: number,
	az: number,
	dx: number,
	dz: number,
	nx: number,
	nz: number,
	nagasa: number,
	kadoA: boolean,
	kadoB: boolean,
	hen: string,
	tsukatta: { { number } },
}
type Hashi = { saku: Saku, muki: number, x: number, z: number }

-- 組んでいる間の状態
type Ba = {
	k: Kumi,
	takasa: Takasa,
	sakeru: { { number } },
	uchiwake: Uchiwake,
	yaneShita: { YaneShita },
	uchiguchi: { Uchiguchi },
	honoo: number,
	akari: number,
	-- 軽く作るまとまりの名前
	karui: { [string]: boolean },
	-- 拠点ごとの並びの表と、表に無い拠点の行、軽く作る拠点（伊賀4 は JIN・JIN_KITEI・KARUI。ほかの区画は jinBuhinOf で渡す）
	hyo: { [string]: Gyo },
	kitei: Gyo,
	karuiHyo: { [string]: boolean },
	-- 門の構えの種類（門 ID → 種類）と、門と柵の幟・垂れ幕の布（伊賀4 は MON と雑賀の布）
	monHyo: { [string]: string },
	monNuno: Nuno,
	-- 門の布を、門の先の拠点の所属の色と紋に替える布にするか（JinSettei の monKyoten）
	monKyoten: boolean,
}

-- ほかの区画が、同じ陣の作り（陣幕・幟・建物・木戸・道具・木の柵）を自分の表で組むときに渡す物（jinBuhinOf）
export type JinSettei = {
	-- 拠点ごとの並び（拠点 ID → 行）と、表に無い拠点の行
	hyo: { [string]: Gyo },
	kitei: Gyo,
	-- 軽く作る拠点（省くと無し）
	karui: { [string]: boolean }?,
	-- 通れる範囲（MichiShoheki.build の結果）。渡すと、構成から作り直した範囲の代わりに使う（プレースの目印から作った範囲。
	-- 退避地点の通路で切れた柵の口まで、出撃の間の道の障壁と同じ線になる）
	hani: any?,
	-- 炎と明かりの数の上限（省くと伊賀4 の値）
	honoo: number?,
	akari: number?,
	-- 乱数の種（省くと伊賀4 と同じ）
	tane: number?,
	-- 門の構えの種類（門 ID → 種類。省いた門は MON_KITEI）と、門と大櫓の幟・垂れ幕のクラン（省くと雑賀）
	mon: { [string]: string }?,
	monKuran: string?,
	-- true なら、門の幟と垂れ幕を、クランの布の代わりに、門の先の拠点（kyotenB）の所属の軍の色と紋に替わる布にする（#677）
	monKyoten: boolean?,
}

local function marume(value: number): number
	return math.floor(value * 1000 + 0.5) / 1000
end

-- 点の地面の高さ（高さの関数は整数の点を覚えるので、整数へ丸めて読む）
local function jimenOf(ba: Ba, x: number, z: number): number
	-- 高さの関数が 2 つ目の値（水面）を返しても、1 つ目だけを使う
	local h = ba.takasa(math.floor(x + 0.5), math.floor(z + 0.5))
	return h
end

-- 並びの kara より後ろに足した部品を、高さ h だけ持ち上げる
local function noseru(ba: Ba, kara: number, h: number)
	local list = ba.k.list
	for index = kara + 1, #list do
		list[index].y = marume(list[index].y + h)
	end
end

----------------------------------------------------------------------------------------------------------------------
-- 布と旗

-- 紋の板（見えない薄い正方形の板。表と裏に紋の面）。(u, v) は板の真ん中、y は板の真ん中の高さ
local function monIta(w: Waku, name: string, u: number, y: number, v: number, okisa: number, nuno: Nuno)
	D.hako(w, name, u, y - okisa / 2, v, okisa, okisa, 0.5, MON_ITA, "SmoothPlastic", {
		transparency = 1,
		kyotenIro = nuno.kyotenIro,
		mon = { men = MON_MEN, kamon = nuno.kamon },
	})
end

-- 陣幕 1 面（枠の原点を真ん中に、u に沿って長さ nagasa。布は線の上、幕串は布の外の側）。obi は上の帯の色（省くと無し）
local function maku(w: Waku, nagasa: number, nuno: Nuno, obi: { number }?)
	local M = Iga4Jin.MAKU
	D.hako(w, "Maku", 0, M.shita, 0, nagasa, M.takasa, 0.2, nuno.color, "Fabric", { kyotenIro = nuno.kyotenIro })
	if obi then
		D.hako(w, "MakuObi", 0, M.shita + M.takasa - 1.5, 0, nagasa + 0.04, 1.1, 0.3, obi, "Fabric")
	end
	local n = math.max(1, math.floor(nagasa / M.kankaku))
	for index = 1, n do
		local u = (index - (n + 1) / 2) * nagasa / n
		monIta(w, "MakuMon", u, M.shita + M.takasa / 2 - 0.4, 0, M.mon, nuno)
	end
	local kushi = math.max(2, math.ceil(nagasa / M.kushi) + 1)
	for index = 0, kushi - 1 do
		local u = -nagasa / 2 + index * nagasa / (kushi - 1)
		D.tate(w, "MakuKushi", u, -Iga4Jin.NE, -0.4, 0.36, M.shita + M.takasa + 0.8 + Iga4Jin.NE, IRO.KI_KOI, "Wood")
	end
end

-- 幟（枠の原点が竿の足もと。布は muki（1 で +u、-1 で -u）へ出て、上の方に紋の板。shima があれば二つ引き）。y0 は竿の
-- 足もとの高さ（省くと地面。門の壁の上に立てる時に渡す）
local function nobori(w: Waku, muki: number, kata: any, nuno: Nuno, y0: number?)
	local shita = y0 or 0
	local u = muki * (0.2 + kata.haba / 2)
	local ue = shita + kata.takasa - 0.5
	D.tate(w, "NoboriSao", 0, shita - Iga4Jin.NE, 0, 0.4, kata.takasa + Iga4Jin.NE, IRO.KI_KOI, "Wood")
	D.hako(w, "NoboriNuno", u, ue - kata.nagasa, 0, kata.haba, kata.nagasa, 0.15, nuno.color, "Fabric", {
		kyotenIro = nuno.kyotenIro,
	})
	local shima = nuno.shima
	if shima then
		for index = 0, 1 do
			D.hako(w, "NoboriShima", u, ue - 1.3 - index * 1.5, 0, kata.haba + 0.04, 0.7, 0.22, shima, "Fabric")
		end
	end
	local monY = if shima then ue - 3.4 - kata.mon / 2 else ue - 0.5 - kata.haba / 2
	monIta(w, "NoboriMon", u, monY, 0, kata.mon, nuno)
end

-- 小さな旗（枠の原点が竿の足もと。正方形の布が muki へ出て、紋は布の表と裏に直に 1 つ）
local function kobata(w: Waku, muki: number, nuno: Nuno)
	local kata = Iga4Jin.KOBATA
	D.tate(w, "KobataSao", 0, -Iga4Jin.NE, 0, 0.3, kata.takasa + Iga4Jin.NE, IRO.KI_KOI, "Wood")
	D.hako(
		w,
		"KobataNuno",
		muki * (0.15 + kata.haba / 2),
		kata.takasa - 0.3 - kata.haba,
		0,
		kata.haba,
		kata.haba,
		0.15,
		nuno.color,
		"Fabric",
		{ kyotenIro = nuno.kyotenIro, mon = { men = MON_MEN, kamon = nuno.kamon } }
	)
end

-- 陣太鼓（胴の軸は u。台 1・胴 1・皮 2）。(u, v) は台の真ん中、y0 は台の下の端
local function taiko(w: Waku, u: number, y0: number, v: number)
	D.hako(w, "TaikoDai", u, y0, v, 2.2, 1.5, 2, IRO.KI_KOI, "Wood")
	D.bo(w, "TaikoDo", u - 1.3, y0 + 2.8, v, u + 1.3, y0 + 2.8, v, 2.8, TAIKO_DO, "Wood", "Cylinder")
	for _, muki in { -1, 1 } do
		local a = u + muki * 1.3
		D.bo(w, "TaikoKawa", a, y0 + 2.8, v, a + muki * 0.12, y0 + 2.8, v, 2.9, TAIKO_KAWA, "Fabric", "Cylinder")
	end
end

----------------------------------------------------------------------------------------------------------------------
-- 建物（枠の原点は線の上の真ん中。u は線に沿い、v は + が拠点の内。地面は高さ 0）

-- 板葺きの切妻の屋根と軒（棟は u）
local function itaYane(w: Waku, name: string, y0: number, nagasa: number, okuyuki: number, takasa: number)
	D.hako(w, `{name}Noki`, 0, y0, 0, nagasa, 0.45, okuyuki, IRO.KI_KOI, "WoodPlanks")
	D.yane(w, name, 0, y0 + 0.45, 0, nagasa + 0.4, okuyuki + 0.2, takasa, 0, YANE, "WoodPlanks")
end

-- 蔵（石の土台・土壁・腰板・板葺き。戸は拠点の内）。幅 13・奥行き 7.6
local function kura(w: Waku)
	D.hako(w, "KuraDai", 0, -Iga4Jin.NE, 0, 13, 1.2 + Iga4Jin.NE, 7.6, IRO.ISHI_KOI, "Cobblestone")
	D.hako(w, "KuraKabe", 0, 1.2, 0, 12, 8.3, 6.6, ITA, "WoodPlanks")
	D.hako(w, "KuraKoshi", 0, 1.2, 0, 12.3, 3.4, 6.9, IRO.KI_KOI, "WoodPlanks")
	D.hako(w, "KuraTo", 0, 1.2, 3.42, 3.2, 5.6, 0.3, IRO.KI_KOI, "WoodPlanks")
	for _, y in { 2.6, 5.2 } do
		D.hako(w, "KuraObi", 0, y, 3.5, 3.5, 0.4, 0.25, IRO.TETSU, "Metal")
	end
	itaYane(w, "KuraYane", 9.5, 14.4, 9, 3.6)
end

-- 火薬の樽 3 つ（幅 5.4）
local function taru(w: Waku)
	for index, ichi in { { -1.7, 1.4 }, { 0.2, 1.1 }, { 1.9, 1.7 } } do
		D.tate(w, "Taru", ichi[1], 0, ichi[2], 1.8, 2.3 + (index % 2) * 0.2, OKE, "WoodPlanks")
	end
	D.hako(w, "TaruFuda", 0.2, 2.5, 1.1, 0.9, 0.08, 0.9, SAIKA_DAIDAI, "Fabric")
end

-- 絵巻蔵（高い石の基壇・白い壁・海鼠壁・反りのある灰の屋根・金の金具）。幅 16・奥行き 8。本山の拠点なので、材質は置いた後に
-- KARUI_ZAIRYO で板にまとまる（白・灰・金は色だけ）
local function hozo(w: Waku)
	D.hako(w, "HozoDai", 0, -Iga4Jin.NE, 0, 16, 2.2 + Iga4Jin.NE, 8, IRO.ISHI_KOI, "Cobblestone")
	D.hako(w, "HozoKabe", 0, 2.2, 0, 14.4, 10, 6.8, IRO.SHIKKUI, "Plaster")
	D.hako(w, "HozoNamako", 0, 2.2, 0, 14.7, 3.6, 7.1, IRO.KAWARA, "Slate")
	D.hako(w, "HozoTo", 0, 2.2, 3.5, 3.6, 6.4, 0.3, IRO.KI_KOI, "WoodPlanks")
	for _, muki in { -1, 1 } do
		D.hako(w, "HozoKanagu", muki * 1.1, 5, 3.62, 0.7, 1.6, 0.2, IRO.KIN, "Metal")
	end
	D.hako(w, "HozoMado", 0, 10, 3.45, 2.4, 1.4, 0.3, IRO.MADO, "SmoothPlastic")
	D.hako(w, "HozoNoki", 0, 12.2, 0, 17.4, 0.5, 9.6, IRO.KAWARA, "Slate")
	D.yane(w, "HozoYane", 0, 12.7, 0, 17.8, 9.8, 4.4, 0, IRO.KAWARA, "Slate", { sori = true, oni = true })
end

-- 幕舎（竿 4 本・布の屋根・奥と両脇の幕。拠点の内へ開く）。幅 10・奥行き 7
local function bakusha(w: Waku, iro: { number })
	for _, a in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
		D.tate(w, "BakuSao", a[1] * 4.6, -Iga4Jin.NE, a[2] * 3.1, 0.4, 6.8 + Iga4Jin.NE, IRO.KI_KOI, "Wood")
	end
	D.yane(w, "BakuYane", 0, 6.6, 0, 10.4, 7.4, 2.2, 0, iro, "Fabric")
	D.hako(w, "BakuOku", 0, 0.8, -3.1, 9.4, 5.8, 0.2, iro, "Fabric")
	for _, muki in { -1, 1 } do
		D.hako(w, "BakuWaki", muki * 4.6, 0.8, -0.6, 0.2, 5.8, 5, iro, "Fabric")
	end
	D.hako(w, "BakuShogi", 0, 0, -0.8, 1.6, 1.4, 1.1, IRO.KI_KOI, "Wood")
end

-- 祝詞の舞台（高い床・柱 4 本・反りのある板葺き・注連縄と紙垂・太鼓）。幅 14・奥行き 8
local function butai(w: Waku)
	D.hako(w, "ButaiYuka", 0, -Iga4Jin.NE, 0, 14, 2.2 + Iga4Jin.NE, 8, IRO.KI, "WoodPlanks")
	for _, a in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
		D.hako(w, "ButaiHashira", a[1] * 6.4, 2.2, a[2] * 3.4, 0.8, 8, 0.8, IRO.KI_KOI, "Wood")
	end
	D.hako(w, "ButaiKoran", 0, 2.2, -3.8, 14, 1.3, 0.3, IRO.KI_KOI, "Wood")
	D.hako(w, "ButaiNoki", 0, 10.2, 0, 16.4, 0.5, 10.4, IRO.KI_KOI, "WoodPlanks")
	D.yane(w, "ButaiYane", 0, 10.7, 0, 16.8, 10.6, 4.2, 0, YANE, "WoodPlanks", { sori = true })
	D.bo(w, "ButaiNawa", -6.4, 8.9, 3.4, 6.4, 8.9, 3.4, 0.45, NAWA, "Fabric", "Cylinder")
	for index = -1, 1 do
		D.hako(w, "ButaiShide", index * 3.6, 7.5, 3.4, 0.6, 1.2, 0.08, SHIRO_NUNO, "Fabric")
	end
	taiko(w, 0, 2.2, -1)
end

-- 雨乞いの祭壇（石の壇 2 段・白木の鳥居と注連縄・八足台・御幣 2 本）。幅 13・奥行き 7。鳥居は拠点の内の側
local function saidan(w: Waku)
	D.hako(w, "SaidanDan", 0, -Iga4Jin.NE, 0, 13, 0.9 + Iga4Jin.NE, 7, IRO.ISHI_KOI, "Cobblestone")
	D.hako(w, "SaidanDanUe", 0, 0.9, -0.6, 9.6, 0.8, 4.6, IRO.ISHI, "Slate")
	for _, muki in { -1, 1 } do
		D.tate(w, "ToriiHashira", muki * 4.6, 0.9, 2.6, 0.9, 8.4, IRO.KI, "Wood")
	end
	D.hako(w, "ToriiNuki", 0, 7.2, 2.6, 10.6, 0.55, 0.55, IRO.KI, "Wood")
	D.hako(w, "ToriiKasagi", 0, 9.1, 2.6, 12.6, 0.8, 1.1, IRO.KI_KOI, "Wood")
	D.bo(w, "ToriiNawa", -4.6, 6.6, 2.6, 4.6, 6.6, 2.6, 0.4, NAWA, "Fabric", "Cylinder")
	for index = -1, 1 do
		D.hako(w, "ToriiShide", index * 2.6, 5.3, 2.6, 0.6, 1.1, 0.08, SHIRO_NUNO, "Fabric")
	end
	D.hako(w, "HassokuIta", 0, 3.2, -1, 4.4, 0.25, 1.6, IRO.KI, "Wood")
	for _, muki in { -1, 1 } do
		D.hako(w, "HassokuAshi", muki * 1.8, 1.7, -1, 0.3, 1.5, 1.4, IRO.KI, "Wood")
		D.tate(w, "GoheiE", muki * 3.4, 1.7, -1.4, 0.16, 3.6, IRO.KI, "Wood")
		D.hako(w, "GoheiKami", muki * 3.4, 4.1, -1.4, 0.9, 1.3, 0.08, SHIRO_NUNO, "Fabric")
	end
end

-- 斎竹（祭壇の脇に立てる青竹 2 本と、間に渡す注連縄と紙垂）。幅 9
local function imidake(w: Waku)
	for _, muki in { -1, 1 } do
		D.tate(w, "ImidakeTake", muki * 4, -Iga4Jin.NE, 0, 0.4, 15 + Iga4Jin.NE, { 112, 148, 74 }, "Wood")
	end
	D.bo(w, "ImidakeNawa", -4, 9, 0, 4, 9, 0, 0.35, NAWA, "Fabric", "Cylinder")
	for index = -1, 1 do
		D.hako(w, "ImidakeShide", index * 2.4, 7.7, 0, 0.6, 1.1, 0.08, SHIRO_NUNO, "Fabric")
	end
end

-- 屋根付きの鉄砲櫓の胸壁と狭間の、枠の中の奥行きの位置（v）と、狭間の並び（幅に対する割合）
Iga4Jin.SAMA_V = -3.4
Iga4Jin.SAMA_U = { -0.3, 0, 0.3 }

-- 屋根付きの鉄砲櫓（柱 6 本・外の側の胸壁と狭間・桁・板葺きの屋根・雑賀の横幕。兵の立つ土間は空ける）。幅 nagasa・奥行き 8。
-- 屋根の下の四角を返す（枠の中の u・v の半分の幅と、下・上の高さ）
local function teppoYagura(w: Waku, nagasa: number): (number, number, number, number)
	local han = nagasa / 2
	for _, u in { -han + 0.6, 0, han - 0.6 } do
		for _, v in { -3.4, 3.4 } do
			D.hako(w, "TeppoHashira", u, -Iga4Jin.NE, v, 0.9, 13 + Iga4Jin.NE, 0.9, IRO.KI_KOI, "Wood")
		end
	end
	D.hako(w, "TeppoMune", 0, 0, Iga4Jin.SAMA_V, nagasa - 1.2, 4.6, 0.5, ITA, "WoodPlanks")
	for index = -1, 1 do
		D.hako(w, "TeppoSama", index * nagasa * 0.3, 2.4, Iga4Jin.SAMA_V, 0.8, 1.6, 0.7, IRO.MADO, "SmoothPlastic")
	end
	for _, v in { -3.4, 3.4 } do
		D.hako(w, "TeppoKeta", 0, 12, v, nagasa, 1, 1, IRO.KI_KOI, "Wood")
	end
	itaYane(w, "TeppoYane", 13, nagasa + 3, 11, 4)
	local saika = KURAN_NUNO.Saika
	D.hako(w, "TeppoMaku", 0, 9.8, 3.95, nagasa - 2, 2.2, 0.2, saika.color, "Fabric")
	D.hako(w, "TeppoMakuShima", 0, 11.2, 3.95, nagasa - 1.96, 0.5, 0.26, SAIKA_KURO, "Fabric")
	monIta(w, "TeppoMon", 0, 10.9, 3.95, 2, saika)
	-- 屋根の下の印（見えない板。軒の内）
	D.hako(w, "YaneShita", 0, 0, 0, nagasa + 3, 13, 11, MON_ITA, "SmoothPlastic", { transparency = 1 })
	return (nagasa + 3) / 2, 5.5, 0, 13
end

-- 本陣の大櫓（石の台・板の三重・裳階 2 段・反りのある板葺き・門と同じクランの垂れ幕。遠くからも見せる）。幅 9.4・奥行き 8.6
local function oyagura(w: Waku, ba: Ba)
	D.hako(w, "OyaguraDai", 0, -Iga4Jin.NE, 0, 9.4, 2 + Iga4Jin.NE, 8.6, IRO.ISHI_KOI, "Cobblestone")
	D.hako(w, "OyaguraIkkai", 0, 2, 0, 8.4, 9, 7.6, ITA, "WoodPlanks")
	D.hako(w, "OyaguraKoshi", 0, 2, 0, 8.7, 3, 7.9, IRO.KI_KOI, "WoodPlanks")
	D.koshiyane(w, "OyaguraHisashi", 0, 11, 0, 11.6, 10.8, 7, 6.2, 2.2, YANE, "WoodPlanks")
	D.hako(w, "OyaguraNikai", 0, 11, 0, 7, 7.5, 6.2, ITA, "WoodPlanks")
	D.koshiyane(w, "OyaguraHisashiUe", 0, 18.5, 0, 10, 9.2, 5.6, 5, 2, YANE, "WoodPlanks")
	D.hako(w, "OyaguraSankai", 0, 18.5, 0, 5.6, 6, 5, ITA, "WoodPlanks")
	for _, men in { -1, 1 } do
		D.hako(w, "OyaguraMado", 0, 20.6, men * 2.5, 3, 1.8, 0.3, IRO.MADO, "SmoothPlastic")
	end
	D.hako(w, "OyaguraNoki", 0, 24.5, 0, 8.8, 0.45, 8.2, IRO.KI_KOI, "WoodPlanks")
	D.yane(w, "OyaguraYane", 0, 24.95, 0, 9.2, 8.4, 4, 0, YANE, "WoodPlanks", { sori = true, oni = true })
	local nuno = ba.monNuno
	for _, men in { -1, 1 } do
		D.hako(w, "OyaguraTare", 0, 3.6, men * 3.92, 2.6, 7, 0.15, nuno.color, "Fabric")
		D.hako(w, "OyaguraTareShima", 0, 9.2, men * 3.92, 2.64, 0.6, 0.2, nuno.shima or NUNO_FUCHI, "Fabric")
		monIta(w, "OyaguraMon", 0, 7, men * 3.92, 2.2, nuno)
	end
end

-- 物見櫓（伊賀2 の城の物見櫓 D.monomi を、拠点の帯に収まる細い井楼にした形。脚 4 本・貫・筋交い・床・手すり・柱・板葺き）。
-- takasa は床の高さ。hiro は横の大きさの倍率（1 で幅 7.4・奥行き 7.4、屋根は 9.6）、ashi は脚の太さ、dan は貫の段の数
-- （省くと 1・0.9・1）
local function monomi(w: Waku, takasa: number, hiro: number?, ashi: number?, dan: number?)
	local h = hiro or 1
	local kado = { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }
	for _, a in kado do
		D.bo(
			w,
			"MonomiAshi",
			a[1] * 3.3 * h,
			0.06 - Iga4Jin.NE,
			a[2] * 3.3 * h,
			a[1] * 2.8 * h,
			takasa,
			a[2] * 2.8 * h,
			ashi or 0.9,
			IRO.KI,
			"Wood"
		)
	end
	local danKazu = dan or 1
	for index = 1, danKazu do
		-- 1 段なら床の 0.46。段を増やすと床の下を等分する
		local ny = if danKazu == 1 then takasa * 0.46 else takasa * index / (danKazu + 1)
		-- 脚は上へ細るので、段を増やした時は貫の長さもその高さの脚の間に合わせる（1 段は今までの寸法のまま）
		local hon = if danKazu == 1 then 3.3 * h else (3.3 - 0.5 * ny / takasa) * h
		local naga = if danKazu == 1 then 6.6 * h else hon * 2
		local soto = if danKazu == 1 then 3.05 * h else hon - 0.25
		for _, muki in { -1, 1 } do
			D.hako(w, "MonomiNuki", 0, ny, muki * soto, naga, 0.5, 0.5, IRO.KI, "Wood")
			D.hako(w, "MonomiNuki", muki * soto, ny, 0, 0.5, 0.5, naga, IRO.KI, "Wood")
		end
	end
	local ny = takasa * (if danKazu == 1 then 0.46 else 1 / (danKazu + 1))
	D.bo(w, "MonomiSujikai", -3.2 * h, 0.8, 3.35 * h, 2.9 * h, ny, 3.1 * h, 0.45, IRO.KI, "Wood")
	D.bo(w, "MonomiSujikai", 3.35 * h, 0.8, 3.2 * h, 3.1 * h, ny, -2.9 * h, 0.45, IRO.KI, "Wood")
	local yuka, te = 7.4 * h, 3.5 * h
	D.hako(w, "MonomiYuka", 0, takasa, 0, yuka, 0.7, yuka, IRO.KI, "WoodPlanks")
	for _, muki in { -1, 1 } do
		D.hako(w, "MonomiTe", 0, takasa + 0.7, muki * te, yuka, 2, 0.35, ITA, "WoodPlanks")
		D.hako(w, "MonomiTe", muki * te, takasa + 0.7, 0, 0.35, 2, yuka, ITA, "WoodPlanks")
	end
	for _, a in kado do
		D.hako(w, "MonomiBashira", a[1] * 3.3 * h, takasa + 0.7, a[2] * 3.3 * h, 0.45, 5, 0.45, IRO.KI, "Wood")
	end
	itaYane(w, "MonomiYane", takasa + 5.7, 9.6 * h, 9.6 * h, 3.2 * h)
end

-- 物見の拠点の大物見櫓（#508 の本人の依頼 2026-12-11「目立つように高く作って欲しい」）。床の高さ・横の倍率・脚の太さ・
-- 貫の段・床の上の篝火と、屋根を抜く幟の形（幟は拠点の所属の軍の色と紋に替わる）
Iga4Jin.MONOMI_OYAGURA = {
	takasa = 50,
	hiro = 1.4,
	ashi = 1.6,
	dan = 4,
	nobori = { takasa = 18, haba = 3.6, nagasa = 10, mon = 3 },
}

-- 大物見櫓（#508）: 高い物見櫓の床の隅に篝火の籠（炭は Neon、明かりは付けない）、床から屋根を抜く幟 1 本
local function monomiOyagura(w: Waku, ba: Ba, kyoten: string)
	local M = Iga4Jin.MONOMI_OYAGURA
	monomi(w, M.takasa, M.hiro, M.ashi, M.dan)
	local yuka = M.takasa + 0.7
	local kago = 2.2 * M.hiro
	D.tate(w, "MonomiKagaribiAshi", -kago, yuka, -kago, 0.5, 1.6, IRO.KI_KOI, "Wood")
	D.hako(w, "MonomiKagaribiKago", -kago, yuka + 1.6, -kago, 1.8, 0.9, 1.8, { 40, 36, 34 }, "Metal")
	D.hako(w, "MonomiKagaribiHi", -kago, yuka + 2.5, -kago, 1.3, 0.6, 1.3, { 255, 140, 50 }, "Neon")
	local gun = ba.k.kosei.gun[kyoten]
	local nuno: Nuno = { color = GUN_NUNO[gun] or NUNO_HOKA, kyotenIro = kyoten }
	local saoW = D.wakuOf(ba.k, w.group, w.x + kago * w.c + kago * w.s, w.z - kago * w.s + kago * w.c, w.yaw, w.tooku)
	nobori(saoW, 1, M.nobori, nuno, yuka)
end

-- 建物の型（haba は線に沿う幅、soto・uchi は線から外・内への奥行き。tooku は遠くからも見せる別のまとまり）
type Tatemono = {
	haba: number,
	soto: number,
	uchi: number,
	tooku: boolean?,
	tsukuru: (w: Waku, ba: Ba, kyoten: string) -> (),
}
local TATEMONO: { [string]: Tatemono } = {
	Kura = { haba = 13, soto = 3.8, uchi = 3.8, tsukuru = kura },
	Taru = { haba = 5.4, soto = 0, uchi = 3, tsukuru = taru },
	Hozo = { haba = 16, soto = 4, uchi = 4, tsukuru = hozo },
	Bakusha = {
		haba = 10,
		soto = 3.5,
		uchi = 3.5,
		tsukuru = function(w: Waku)
			bakusha(w, { 150, 132, 100 })
		end,
	},
	BakushaShiro = {
		haba = 10,
		soto = 3.5,
		uchi = 3.5,
		tsukuru = function(w: Waku)
			bakusha(w, SHIRO_NUNO)
		end,
	},
	Butai = { haba = 14, soto = 4, uchi = 4, tsukuru = butai },
	Saidan = { haba = 13, soto = 3.5, uchi = 3.5, tsukuru = saidan },
	Imidake = { haba = 9, soto = 0.5, uchi = 0.5, tsukuru = imidake },
	Monomi = {
		haba = 8,
		soto = 4,
		uchi = 4,
		tsukuru = function(w: Waku)
			monomi(w, 13)
		end,
	},
	MonomiTakai = {
		haba = 8,
		soto = 4,
		uchi = 4,
		tsukuru = function(w: Waku)
			monomi(w, 19)
		end,
	},
	-- 物見の拠点の大物見櫓（#508。床 50。遠くから見えるまとまり）
	MonomiOyagura = { haba = 11, soto = 5.5, uchi = 5.5, tooku = true, tsukuru = monomiOyagura },
	TeppoYagura = {
		haba = 19,
		soto = 4,
		uchi = 4,
		tsukuru = function(w: Waku, ba: Ba, kyoten: string)
			local hu, hv, shita, ue = teppoYagura(w, 18)
			local sx = math.abs(w.c) * hu * 2 + math.abs(w.s) * hv * 2
			local sz = math.abs(w.s) * hu * 2 + math.abs(w.c) * hv * 2
			table.insert(ba.yaneShita, {
				kyoten = kyoten,
				x = marume(w.x),
				z = marume(w.z),
				sizeX = marume(sx),
				sizeZ = marume(sz),
				shita = shita,
				ue = ue,
			})
			-- 胸壁の狭間（#503。枠の中の (u, v) を世界の向きへ。D.hako と同じ回し方）
			for _, wari in Iga4Jin.SAMA_U do
				local u, v = wari * 18, Iga4Jin.SAMA_V
				table.insert(ba.uchiguchi, {
					kyoten = kyoten,
					x = marume(w.x + u * w.c + v * w.s),
					z = marume(w.z - u * w.s + v * w.c),
				})
			end
		end,
	},
	Oyagura = { haba = 9.4, soto = 4.3, uchi = 4.3, tooku = true, tsukuru = oyagura },
}
Iga4Jin.TATEMONO = TATEMONO

----------------------------------------------------------------------------------------------------------------------
-- 門の壁の化粧と、門の構え

-- 平野の柵の線の化粧（土塁に丸太の柵。高さ 26.5。長さ KABE.hata 以上の区間は、真ん中の柵の上に幟 1 本。伊賀4 は雑賀の布）。枠の u が
-- 壁に沿い、地面は高さ 0（口の地面）
local function sakuKesho(w: Waku, nagasa: number, nuno: Nuno)
	local atsusa = Iga4Jin.KABE_ATSUSA
	local takasa = Iga4Jin.KABE_TAKASA
	D.hako(w, "Dorui", 0, -3, 0, nagasa, 9, atsusa + 9, DORUI, "Ground")
	D.hako(w, "DoruiUe", 0, 6, 0, nagasa, 3, atsusa + 4.5, DORUI_UE, "Ground")
	D.hako(w, "SakuIta", 0, 9, 0, nagasa, takasa - 9.4, atsusa + 1.2, IRO.KI_KOI, "WoodPlanks")
	D.hako(w, "SakuKasagi", 0, takasa - 0.4, 0, nagasa, 0.9, atsusa + 2.4, IRO.KI, "Wood")
	for _, men in { -1, 1 } do
		D.hako(w, "SakuNuki", 0, 17.5, men * (atsusa / 2 + 0.75), nagasa, 0.7, 0.4, IRO.KI, "Wood")
	end
	-- 丸太の杭（壁を貫いて両面に見える）と、杭の間の鉄砲狭間
	local kazu = math.max(1, math.floor(nagasa / 16 + 0.5))
	for index = 1, kazu do
		local u = (index - (kazu + 1) / 2) * nagasa / kazu
		D.hako(w, "SakuKui", u, 6, 0, 1.3, takasa - 3.5, atsusa + 2.6, IRO.KI, "Wood")
		if index < kazu then
			local s = u + nagasa / kazu / 2
			D.hako(w, "SakuSama", s, 13.4, 0, 0.9, 2.4, atsusa + 1.5, IRO.MADO, "SmoothPlastic")
		end
	end
	if nagasa >= Iga4Jin.KABE.hata then
		nobori(w, 1, Iga4Jin.MON_NOBORI, nuno, takasa)
	end
end

-- 山の門・木戸の線の化粧（石垣に板塀と板葺きの屋根。高さ 26.6）。umaru は、この区間でいちばん低い地面の、口の地面からの
-- 高さ（山に埋まって見えない石垣は置かない）
local function yamaKesho(w: Waku, nagasa: number, umaru: number, karui: boolean)
	local atsusa = Iga4Jin.KABE_ATSUSA
	if umaru < 8 then
		D.hako(w, "Ishigaki", 0, -3, 0, nagasa, 11, atsusa + 6, IRO.ISHI_KOI, "Cobblestone")
	end
	if umaru < 13 then
		-- 軽く作る壁は、上の石垣も下と同じ材質と色（石垣の模様の材質 Ishigaki は、濃い石の色の行にだけ付く）
		if karui then
			D.hako(w, "IshigakiUe", 0, 8, 0, nagasa, 5, atsusa + 3.6, IRO.ISHI_KOI, "Cobblestone")
		else
			D.hako(w, "IshigakiUe", 0, 8, 0, nagasa, 5, atsusa + 3.6, IRO.ISHI, "Slate")
		end
	end
	D.hako(w, "Itabei", 0, 13, 0, nagasa, 9.8, atsusa + 1.2, ITA, "WoodPlanks")
	D.yane(w, "Yane", 0, 22.6, 0, nagasa, atsusa + 6.4, 4, 0, YANE, "WoodPlanks")
	local kazu = math.floor(nagasa / (if karui then Iga4Jin.KABE.samaKarui else Iga4Jin.KABE.sama))
	for index = 1, kazu do
		local u = (index - (kazu + 1) / 2) * nagasa / kazu
		D.hako(w, "Sama", u, 17, 0, 0.9, 2.2, atsusa + 1.5, IRO.MADO, "SmoothPlastic")
	end
end

-- 門 mon の幟と垂れ幕の布（クランの布か、門の先の拠点の所属に替わる布。JinSettei の monKyoten）
local function monNunoOf(ba: Ba, mon: Mon.Ichi): Nuno
	if not ba.monKyoten then
		return ba.monNuno
	end
	return { color = GUN_NUNO[ba.k.kosei.gun[mon.kyotenB]] or NUNO_HOKA, kyotenIro = mon.kyotenB }
end

-- 門 mon の壁の化粧（Mon.kabeOf と同じ範囲。口と袖は空ける）。地形が壁の上の端より高い所には置かない
local function kabeNarabe(ba: Ba, mon: Mon.Ichi, kata: string)
	local k = ba.k
	local K = Iga4Jin.KABE
	local yuka = jimenOf(ba, mon.x, mon.z)
	local ue = yuka + Iga4Jin.KABE_TAKASA - K.deru
	-- 壁に沿う向きの座標（Mon.kyokuOf）で区間を切り、置く時に区画の位置へ戻す
	local nishi, higashi = Mon.hashiOf(mon, k.kosei, k.monList :: any)
	local kuchi, sen = Mon.kyokuOf(mon, mon.x, mon.z)
	-- 壁に沿う sou の所の、壁の両面の地面の低い方
	local function menJimen(sou: number): number
		local ax, az = Mon.kukakuOf(mon, sou, sen - K.men)
		local bx, bz = Mon.kukakuOf(mon, sou, sen + K.men)
		return math.min(jimenOf(ba, ax, az), jimenOf(ba, bx, bz))
	end
	local sode = mon.haba / 2 + Iga4Jin.SODE - 0.5
	local group = `Kabe{mon.id}`
	ba.karui[group] = Iga4Jin.KARUI_MON[kata] == true
	local kara = #k.list
	for _, ku in D.kukanOf(nishi, higashi, { { kuchi - sode, kuchi + sode } }) do
		-- 露出の区間（壁のどちらかの面の地面が、壁の上の端より低い）を、端から KABE.kizami おきに調べる
		local ten: { number } = {}
		local sx = ku[1]
		while sx < ku[2] do
			table.insert(ten, sx)
			sx += K.kizami
		end
		table.insert(ten, ku[2])
		local deru: { { number } } = {}
		local hajime: number? = nil
		local mae = ku[1]
		for index, sou in ten do
			local mieru = menJimen(sou) < ue
			if mieru and not hajime then
				hajime = sou
			end
			if hajime and (not mieru or index == #ten) then
				local owari = if mieru then sou else mae
				table.insert(deru, { math.max(ku[1], hajime - K.nobasu), math.min(ku[2], owari + K.nobasu) })
				hajime = nil
			end
			mae = sou
		end
		for _, item in deru do
			local nagasa = item[2] - item[1]
			if nagasa < 2 then
				continue
			end
			local karui = Iga4Jin.KARUI_MON[kata] == true
			local mai = math.ceil(nagasa / (if karui then K.karui else K.nagasa))
			for index = 1, mai do
				local naka = item[1] + (index - 0.5) * nagasa / mai
				local cx, cz = Mon.kukakuOf(mon, naka, sen)
				local w = D.wakuOf(k, group, cx, cz, Mon.yawOf(mon))
				if kata == "Saku" then
					sakuKesho(w, nagasa / mai, monNunoOf(ba, mon))
				else
					-- この区間でいちばん低い地面（壁の両面を KABE.kizami おきに）
					local hikui = math.huge
					local han = nagasa / mai / 2
					local n = math.max(1, math.ceil(han * 2 / K.kizami))
					for step = 0, n do
						hikui = math.min(hikui, menJimen(naka - han + step * han * 2 / n))
					end
					yamaKesho(w, nagasa / mai, hikui - yuka, karui)
				end
			end
		end
	end
	noseru(ba, kara, yuka)
	ba.uchiwake.kabe[mon.id] = #k.list - kara
end

-- 篝火（炎の割り当てが残っていれば炎と明かり、無ければ炭だけ）
local function kagaribi(ba: Ba, w: Waku)
	local hi = ba.honoo > 0
	if hi then
		ba.honoo -= 1
	end
	ba.k.honoo.Jin = if hi then 1 else 0
	D.kagaribi(w, "Jin")
	ba.k.honoo.Jin = 0
end

-- 門 mon の構え（口の両脇の袖と柱、口の上の冠木。Yama と Kido は櫓を載せる）。口の中と、扉の高さより下の口の上は空ける
local function monKamae(ba: Ba, mon: Mon.Ichi, kata: string)
	local k = ba.k
	local atsusa = Iga4Jin.KABE_ATSUSA
	local takasa = Iga4Jin.KABE_TAKASA
	local han = mon.haba / 2
	local sodeHaba = Iga4Jin.SODE
	local group = `Mon{mon.id}`
	ba.karui[group] = Iga4Jin.KARUI_MON[kata] == true
	local kara = #k.list
	-- 口の中心から (u, v) の所の枠（u は壁に沿い、v は口を抜ける向き。Mon.wakuIchiOf）
	local function wakuDe(u: number, v: number): Waku
		return D.wakuOf(k, group, Mon.wakuIchiOf(mon, u, v))
	end
	local w = wakuDe(0, 0)
	local saku = kata == "Saku"
	local nuno = monNunoOf(ba, mon)
	-- 攻め寄せる側（kyotenA の側）の、枠の v の向き
	local temae = Mon.mukiOf(mon, k.kosei.kyoten)
	for _, muki in { -1, 1 } do
		local u = muki * (han + sodeHaba / 2)
		if saku then
			D.hako(w, "SodeDorui", u, -3, 0, sodeHaba, 12, atsusa + 9, DORUI, "Ground")
			D.hako(w, "SodeIta", u, 9, 0, sodeHaba, takasa - 8.8, atsusa + 1.6, IRO.KI_KOI, "WoodPlanks")
		else
			-- 幅 12.5 で、石垣の模様の材質（いちばん長い辺 8 以上）が付く
			D.hako(w, "SodeIshigaki", u, -3, 0, sodeHaba, 14, atsusa + 7, IRO.ISHI_KOI, "Cobblestone")
			D.hako(w, "SodeItabei", u, 11, 0, sodeHaba, takasa - 10.8, atsusa + 1.6, ITA, "WoodPlanks")
		end
		for _, men in { -1, 1 } do
			D.hako(
				w,
				"Hashira",
				muki * (han + 1.4),
				-Iga4Jin.NE,
				men * 3.3,
				2.6,
				takasa + 2 + Iga4Jin.NE,
				2.6,
				IRO.KI_KOI,
				"Wood"
			)
		end
	end
	D.hako(w, "Kabuki", 0, takasa + 0.3, 0, mon.haba + 10, 2.6, 5.4, IRO.KI_KOI, "Wood")
	if saku then
		-- 冠木門: 冠木の上に小さな板葺きの屋根
		itaYane(w, "MonYane", takasa + 2.9, mon.haba + 13, 8, 3)
	else
		-- 櫓門: 板の櫓と板葺きの屋根。狭間は櫓を貫いて両面に見せる
		local yb = takasa + 2.9
		local habaB = mon.haba + 18
		D.hako(w, "YaguraYuka", 0, yb, 0, mon.haba + 24, 0.8, 12, IRO.KI, "WoodPlanks")
		D.hako(w, "Yagura", 0, yb + 0.8, 0, habaB, 8, 9, ITA, "WoodPlanks")
		D.hako(w, "YaguraKoshi", 0, yb + 0.8, 0, habaB + 0.4, 2.6, 9.4, IRO.KI_KOI, "WoodPlanks")
		for index = -1, 1 do
			D.hako(w, "YaguraSama", index * habaB / 3.3, yb + 4.6, 0, 5, 1.6, 9.5, IRO.MADO, "SmoothPlastic")
		end
		itaYane(w, "YaguraYane", yb + 8.8, mon.haba + 25, 15, 6)
		if kata == "Kido" then
			-- 本山の木戸: 攻め寄せる側に雑賀の横幕と紋（炎と明かりは置かない。本山は軽く作る）
			D.hako(w, "MonMaku", 0, yb + 1.2, temae * 4.75, habaB - 6, 3, 0.2, nuno.color, "Fabric")
			D.hako(
				w,
				"MonMakuShima",
				0,
				yb + 3.3,
				temae * 4.75,
				habaB - 5.96,
				0.6,
				0.26,
				nuno.shima or NUNO_FUCHI,
				"Fabric"
			)
			monIta(w, "MonMon", 0, yb + 2.5, temae * 4.75, 2.6, nuno)
		else
			-- 両翼の山の門: 攻め寄せる側の口の両脇に篝火
			for _, muki in { -1, 1 } do
				kagaribi(ba, wakuDe(muki * (han + 4.5), temae * 6.6))
			end
		end
	end
	-- 袖の上に幟 2 本（壁の上に立て、攻める側からも守る側からも見せる。櫓門は屋根の外）
	local hataU = if saku then han + 7 else han + 15
	for _, muki in { -1, 1 } do
		nobori(wakuDe(muki * hataU, 0), muki, Iga4Jin.MON_NOBORI, nuno, takasa)
	end
	noseru(ba, kara, jimenOf(ba, mon.x, mon.z))
	ba.uchiwake.mon[mon.id] = #k.list - kara
end

----------------------------------------------------------------------------------------------------------------------
-- 拠点の陣

-- 柵の線の区間 saku の上の、始まりから t・内へ v の点
local function tenOf(saku: Saku, t: number, v: number): (number, number)
	return saku.ax + saku.dx * t - saku.nx * v, saku.az + saku.dz * t - saku.nz * v
end

-- 枠。原点は区間の上の t から内へ v、u は区間の向き、v は拠点の内
local function wakuOf(ba: Ba, group: string, saku: Saku, t: number, v: number, tooku: boolean?): Waku
	local x, z = tenOf(saku, t, v)
	return D.wakuOf(ba.k, group, x, z, math.deg(math.atan2(-saku.dz, saku.dx)), tooku)
end

-- 点が、道の帯・足場・通路の中（縁から 0.3 外まで）か
local function michiNaka(ba: Ba, x: number, z: number): boolean
	for _, shikaku in ba.k.hani.shikaku do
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

-- 区間 saku の t0〜t1 の、内へ v0〜v1 の帯に、種類 shurui の物（道具は高さ takasa）を置けるか: 端から空け、使った区間・
-- サーバーが置く物の周り・道の帯にかからない
local function okeru(
	ba: Ba,
	saku: Saku,
	t0: number,
	t1: number,
	v0: number,
	v1: number,
	shurui: number,
	takasa: number?
): boolean
	local lo = if saku.kadoA then Iga4Jin.KADO else Iga4Jin.KUCHI
	local hi = saku.nagasa - (if saku.kadoB then Iga4Jin.KADO else Iga4Jin.KUCHI)
	if shurui == 3 then
		-- 竿と柵は細いので、角のすぐ内にも置ける
		lo, hi = Iga4Jin.KUCHI, saku.nagasa - Iga4Jin.KUCHI
	elseif shurui == 5 then
		-- 木戸の柱は口の端に立てる
		lo, hi = 0, saku.nagasa
	end
	if t0 < lo - 0.001 or t1 > hi + 0.001 then
		return false
	end
	for _, item in saku.tsukatta do
		if t0 < item[2] + 0.5 and t1 > item[1] - 0.5 then
			local aite = item[3]
			if shurui == 4 then
				if aite == 1 or aite == 4 or (aite == 2 and (takasa or 99) > Iga4Jin.MAKU_MAE) then
					return false
				end
			elseif aite ~= 4 or shurui == 1 then
				return false
			end
		end
	end
	local ax, az = tenOf(saku, t0, v0)
	local bx, bz = tenOf(saku, t1, v1)
	local x0, x1, z0, z1 = math.min(ax, bx), math.max(ax, bx), math.min(az, bz), math.max(az, bz)
	for _, s in ba.sakeru do
		if x0 < s[2] and x1 > s[1] and z0 < s[4] and z1 > s[3] then
			return false
		end
	end
	local n = math.max(1, math.ceil((t1 - t0) / 2))
	for index = 0, n do
		local t = t0 + (t1 - t0) * index / n
		for _, v in { v0, v1 } do
			local x, z = tenOf(saku, t, v)
			if michiNaka(ba, x, z) then
				return false
			end
		end
	end
	return true
end

-- 幅 haba の物を置く所を探す（hen の辺を先に、区間の真ん中から 2 ずつ両側へ）。置ければ使った区間に足して、区間と真ん中の t を返す
local function sagasu(
	ba: Ba,
	list: { Saku },
	haba: number,
	v0: number,
	v1: number,
	shurui: number,
	hen: string?,
	takasa: number?
): (Saku?, number)
	local jun: { Saku } = {}
	if hen then
		for index = 1, #hen do
			local moji = string.sub(hen, index, index)
			for _, saku in list do
				if saku.hen == moji then
					table.insert(jun, saku)
				end
			end
		end
	end
	for _, saku in list do
		if not table.find(jun, saku) then
			table.insert(jun, saku)
		end
	end
	for _, saku in jun do
		local naka = saku.nagasa / 2
		local zure = 0
		while zure <= naka do
			for _, muki in { 1, -1 } do
				local t = naka + muki * zure
				if (zure > 0 or muki == 1) and okeru(ba, saku, t - haba / 2, t + haba / 2, v0, v1, shurui, takasa) then
					table.insert(saku.tsukatta, { t - haba / 2, t + haba / 2, shurui })
					return saku, t
				end
			end
			zure += 2
		end
	end
	return nil, 0
end

-- 拠点 id の柵の線の区間（長い順）。門の線に沿って近い区間は外す
local function sakuListOf(ba: Ba, id: string): { Saku }
	local k = ba.k
	local kyoten = k.kosei.kyoten[id]
	local list: { Saku } = {}
	for _, kabe in k.hani.kabe do
		if kabe.kind ~= "Saku" or kabe.shikaku ~= `Kyoten:{id}` then
			continue
		end
		local dx, dz = kabe.bx - kabe.ax, kabe.bz - kabe.az
		local nagasa = math.sqrt(dx * dx + dz * dz)
		local chikai = false
		for _, mon in k.monList do
			chikai = chikai or Mon.chikaiHeikoKa(mon :: any, kabe.ax, kabe.az, kabe.bx, kabe.bz, Iga4Jin.MON_AKI)
		end
		if nagasa < 0.5 or chikai then
			continue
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
			hen = if kabe.nz < -0.5 then "N" elseif kabe.nz > 0.5 then "S" elseif kabe.nx > 0.5 then "E" else "W",
			tsukatta = {},
		})
	end
	-- 長い順。同じ長さは、拠点の中心の真北・真南の区間、北、西の順（伊賀3 の陣の飾りと同じ）
	table.sort(list, function(a, b)
		if math.abs(a.nagasa - b.nagasa) > 0.01 then
			return a.nagasa > b.nagasa
		end
		local axn, azn = tenOf(a, a.nagasa / 2, 0)
		local bxn, bzn = tenOf(b, b.nagasa / 2, 0)
		local da, db = math.abs(axn - kyoten.x), math.abs(bxn - kyoten.x)
		if math.abs(da - db) > 0.01 then
			return da < db
		end
		if math.abs(azn - bzn) > 0.01 then
			return azn < bzn
		end
		return axn < bxn
	end)
	return list
end

-- 区間の端（角と、道の口の端）。同じ角は 1 つに数える
local function hashiOf(list: { Saku }): ({ Hashi }, { Hashi })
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
			local aru = false
			for _, item in kado do
				aru = aru or (math.abs(item.x - x) < 4 and math.abs(item.z - z) < 4)
			end
			if not aru then
				table.insert(kado, hashi)
			end
		end
	end
	return kado, kuchi
end

-- 区間の端 hashi から hanare の所に、竿（幟・小さな旗。布は区間の中へ haba）を立てられる t。立てられなければ nil
local function saoT(ba: Ba, hashi: Hashi, hanare: number, haba: number): number?
	for yose = 0, 6 do
		local t = if hashi.muki == 1 then hanare + yose else hashi.saku.nagasa - hanare - yose
		local saki = t + hashi.muki * (0.4 + haba)
		local t0, t1 = math.min(t - 0.2, saki), math.max(t + 0.2, saki)
		if okeru(ba, hashi.saku, t0, t1, -0.4, 0.4, 3) then
			table.insert(hashi.saku.tsukatta, { t0, t1, 3 })
			return t
		end
	end
	return nil
end

-- 木の柵（杭と貫 2 本）を、区間 saku の t0〜t1 に立てる
local function mokusaku(ba: Ba, group: string, saku: Saku, t0: number, t1: number)
	local nagasa = t1 - t0
	local w = wakuOf(ba, group, saku, (t0 + t1) / 2, 0)
	local kazu = math.max(2, math.floor(nagasa / 5 + 0.5) + 1)
	for index = 0, kazu - 1 do
		local u = -nagasa / 2 + index * nagasa / (kazu - 1)
		D.tate(w, "SakuKui", u, -Iga4Jin.NE, -0.1, 0.55, 6.4 + Iga4Jin.NE, IRO.KI, "Wood")
	end
	for _, y in { 2.2, 4.6 } do
		D.hako(w, "SakuNuki", 0, y, 0.25, nagasa, 0.35, 0.3, IRO.KI, "Wood")
	end
end

-- 拠点 id の陣を並べる
-- 枯れ草の株（#654）。葉の数・厚み・根元の幅・高さ・外への傾き（度）と、範囲の縁から空ける幅、葉の色。葉は先の細い薄いくさび。
-- 当たりは付かない（ShogaiService は名前で選ぶ）
local KUSA = {
	ha = 5,
	atsusa = 0.16,
	haba = 0.7,
	takasa = { 3.4, 5.4 },
	katamuki = { 8, 26 },
	fuchi = 7,
	iro = { { 196, 168, 96 }, { 172, 142, 76 }, { 150, 136, 70 } },
}

-- 拠点の範囲の中に、枯れ草の株を kazu 個散らす。升目に 1 つずつ、升の中でずらして置き、道の踏み跡とサーバーが置く物の周りは空ける
local function kusaChirasu(
	ba: Ba,
	group: string,
	kyoten: { x: number, z: number, sizeX: number, sizeZ: number },
	kazu: number
)
	local hx, hz = kyoten.sizeX / 2 - KUSA.fuchi, kyoten.sizeZ / 2 - KUSA.fuchi
	local n = math.max(1, math.ceil(math.sqrt(kazu)))
	local masuX, masuZ = hx * 2 / n, hz * 2 / n
	local tane = 654 + math.abs(kyoten.x) * 7 + math.abs(kyoten.z)
	local function ran(): number
		tane = (tane * 1103 + 12345) % 65536
		return tane / 65536
	end
	local nokori = kazu
	for index = 0, n * n - 1 do
		local x = kyoten.x - hx + (index % n + 0.2 + 0.6 * ran()) * masuX
		local z = kyoten.z - hz + (index // n + 0.2 + 0.6 * ran()) * masuZ
		local akeru = nokori <= 0
		for _, s in ba.sakeru do
			akeru = akeru or (x > s[1] - 1 and x < s[2] + 1 and z > s[3] - 1 and z < s[4] + 1)
		end
		if akeru then
			continue
		end
		nokori -= 1
		for ha = 1, KUSA.ha do
			local muki = 360 * (ha + 0.5 * ran()) / KUSA.ha
			local takasa = KUSA.takasa[1] + (KUSA.takasa[2] - KUSA.takasa[1]) * ran()
			local katamuki = KUSA.katamuki[1] + (KUSA.katamuki[2] - KUSA.katamuki[1]) * ran()
			-- 根元を株の真ん中に寄せ、+Z の側（muki の向き）へ倒す
			local soto = 0.2 + math.sin(math.rad(katamuki)) * takasa / 2
			local u, v = math.sin(math.rad(muki)) * soto, math.cos(math.rad(muki)) * soto
			local y = math.cos(math.rad(katamuki)) * takasa / 2 - 0.2
			local iro = KUSA.iro[1 + math.floor(ran() * #KUSA.iro)]
			D.oku(ba.k, group, "KusaHa", x + u, y, z + v, KUSA.atsusa, takasa, KUSA.haba, iro, "Fabric", {
				yaw = muki,
				pitch = katamuki,
				shape = "Wedge",
			})
		end
	end
end

local function jin(ba: Ba, id: string)
	local k = ba.k
	local kyoten = k.kosei.kyoten[id]
	local gyo: Gyo = ba.hyo[id] or ba.kitei
	local karui = ba.karuiHyo[id] == true
	local list = sakuListOf(ba, id)
	local group = `Jin{id}`
	ba.karui[group] = karui
	local kara = #k.list
	local uchi = Iga4Jin.OBI.uchi
	local kado, kuchi = hashiOf(list)
	local gun = k.kosei.gun[id]

	-- 本陣の布（クランを交互に）か、通常拠点の布（所属の軍の色と紋に替わる）
	local kuran = gyo.honjin
	local function nunoOf(index: number): Nuno
		if kuran and #kuran > 0 then
			return KURAN_NUNO[kuran[(index - 1) % #kuran + 1]] or { color = NUNO_HOKA }
		end
		return { color = GUN_NUNO[gun] or NUNO_HOKA, kyotenIro = id }
	end
	local obi: { number }? = if kuran then nunoOf(1).shima elseif karui then nil else SHIRO_OBI

	-- 本陣の奥の陣幕: いちばん長い区間に、クランを交互に。両端に大幟、真ん中の前に陣太鼓
	local okuSaku = list[1]
	if kuran and okuSaku then
		local O = Iga4Jin.OKU
		local mai = math.min(O.kazu, math.floor((okuSaku.nagasa - 2 * Iga4Jin.KADO - 10) / O.nagasa))
		local zen = mai * O.nagasa
		local hajime = (okuSaku.nagasa - zen) / 2
		-- 区間の向きは範囲の内を左に見る向き。西から東（北から南）へ並ぶように、端から数える
		local gyaku = okuSaku.dx < -0.5 or okuSaku.dz < -0.5
		if mai >= 1 and okeru(ba, okuSaku, hajime, hajime + zen, -0.5, 0.5, 2) then
			table.insert(okuSaku.tsukatta, { hajime, hajime + zen, 2 })
			if #kuran == 1 then
				maku(wakuOf(ba, group, okuSaku, okuSaku.nagasa / 2, 0), zen, nunoOf(1), obi)
			else
				for index = 1, mai do
					local t = hajime + (index - 0.5) * O.nagasa
					local jitsu = if gyaku then okuSaku.nagasa - t else t
					maku(wakuOf(ba, group, okuSaku, jitsu, 0), O.nagasa, nunoOf(index), nil)
				end
			end
			for index, muki in { -1, 1 } do
				local t = if muki < 0 then hajime - 2.4 else hajime + zen + 2.4
				local jitsu = if gyaku then okuSaku.nagasa - t else t
				local jitsuMuki = if gyaku then -muki else muki
				local saki = jitsu + jitsuMuki * (0.4 + Iga4Jin.ONOBORI.haba)
				local t0, t1 = math.min(jitsu - 0.2, saki), math.max(jitsu + 0.2, saki)
				if okeru(ba, okuSaku, t0, t1, -0.4, 0.4, 3) then
					table.insert(okuSaku.tsukatta, { t0, t1, 3 })
					local nuno = nunoOf(if index == 1 then 1 else #kuran)
					nobori(wakuOf(ba, group, okuSaku, jitsu, 0), jitsuMuki, Iga4Jin.ONOBORI, nuno)
				end
			end
			local naka = okuSaku.nagasa / 2
			if okeru(ba, okuSaku, naka - 2, naka + 2, 1, 4, 4, 0) then
				table.insert(okuSaku.tsukatta, { naka - 2, naka + 2, 4 })
				taiko(wakuOf(ba, group, okuSaku, naka, 0), 0, 0, 2.5)
			end
		end
	end

	-- 建物
	for _, chumon in gyo.tatemono or {} do
		local kata = TATEMONO[chumon.mono]
		if not kata then
			continue
		end
		local saku, t = sagasu(ba, list, kata.haba, -math.max(kata.soto, 0.3), kata.uchi, 1, chumon.hen)
		if saku then
			local tatemonoGroup = if kata.tooku then `{chumon.mono}{id}` else group
			ba.karui[tatemonoGroup] = karui
			kata.tsukuru(wakuOf(ba, tatemonoGroup, saku, t, 0, kata.tooku), ba, id)
		end
	end

	-- 道の口の木戸（同じ辺で向かい合う口の端。南の口から）
	local kidoKazu = gyo.kido or 0
	if kidoKazu > 0 then
		local kumi: { { any } } = {}
		for i = 1, #kuchi do
			for j = i + 1, #kuchi do
				local a, b = kuchi[i], kuchi[j]
				local kyori = math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
				-- 向かい合う端（片方は区間の終わり、片方は始まり）で、間にほかの口の端が無い
				local aida = false
				for _, c in kuchi do
					if c ~= a and c ~= b and c.saku.hen == a.saku.hen then
						local t = ((c.x - a.x) * (b.x - a.x) + (c.z - a.z) * (b.z - a.z)) / (kyori * kyori)
						aida = aida or (t > 0.01 and t < 0.99)
					end
				end
				if
					a.saku ~= b.saku
					and a.saku.hen == b.saku.hen
					and a.muki ~= b.muki
					and not aida
					and kyori >= 30
					and kyori <= 60
				then
					table.insert(kumi, { a, b, kyori })
				end
			end
		end
		table.sort(kumi, function(a, b)
			local az, bz = a[1].z + a[2].z, b[1].z + b[2].z
			if math.abs(az - bz) > 0.01 then
				return az > bz
			end
			return a[1].x + a[2].x < b[1].x + b[2].x
		end)
		local tateta = 0
		for _, item in kumi do
			if tateta >= kidoKazu then
				break
			end
			local a, b = item[1] :: Hashi, item[2] :: Hashi
			-- 柱は口の端から 1.4 外（区間の端の 0.4〜2.4）。斜めに入る道の帯やサーバーが置く物にかかる口には立てない
			local function hashiraT(hashi: Hashi): (number, number)
				if hashi.muki == 1 then
					return 0.4, 2.4
				end
				return hashi.saku.nagasa - 2.4, hashi.saku.nagasa - 0.4
			end
			local a0, a1 = hashiraT(a)
			local b0, b1 = hashiraT(b)
			if
				a.saku.nagasa < 3
				or b.saku.nagasa < 3
				or not okeru(ba, a.saku, a0, a1, -1, 1, 5)
				or not okeru(ba, b.saku, b0, b1, -1, 1, 5)
			then
				continue
			end
			tateta += 1
			local yaw = if a.saku.hen == "N" or a.saku.hen == "S" then 0 else 90
			D.kido(D.wakuOf(k, group, (a.x + b.x) / 2, (a.z + b.z) / 2, yaw), item[3] / 2 + 1.4)
			table.insert(a.saku.tsukatta, { a0 - 0.4, a1 + 0.6, 1 })
			table.insert(b.saku.tsukatta, { b0 - 0.6, b1 + 0.4, 1 })
		end
	end

	-- 陣幕（本陣は奥のほかの区間に 1 面ずつ、通常拠点は長い区間から 2 面）
	local M = Iga4Jin.MAKU
	local makuKazu = if kuran
		then math.min(3, #list - 1)
		elseif karui then Iga4Jin.MAKU_KAZU.karui
		else Iga4Jin.MAKU_KAZU.futsu
	local makuBango = 0
	for _ = 1, makuKazu do
		local nagasa = M.nagasa
		while nagasa >= M.mijikai do
			local saku, t = sagasu(ba, list, nagasa, -0.5, 0.5, 2, nil)
			if saku then
				makuBango += 1
				local x, z = tenOf(saku, t, 0)
				-- 本陣は、拠点の中心より西・北の区間が 1 つ目のクラン、東・南が最後のクラン
				local nishi = if math.abs(x - kyoten.x) > 0.5 then x < kyoten.x else z < kyoten.z
				local nuno = nunoOf(if not kuran or nishi then 1 else #kuran)
				maku(wakuOf(ba, group, saku, t, 0), nagasa, nuno, obi)
				break
			end
			nagasa -= 4
		end
	end

	-- 幟: 道の口の端に 2 本（南の口から。布は口から離れる向き）。本陣は角に大幟 2 本
	local noboriKata = if kuran then Iga4Jin.ONOBORI else Iga4Jin.NOBORI
	local hashiList = if kuran then kado else kuchi
	table.sort(hashiList, function(a, b)
		if math.abs(a.z - b.z) > 0.01 then
			return a.z > b.z
		end
		return a.x < b.x
	end)
	local noboriKazu = 0
	for _, hashi in hashiList do
		if noboriKazu >= 2 then
			break
		end
		local t = saoT(ba, hashi, 1.5, noboriKata.haba)
		if t then
			noboriKazu += 1
			local nuno = nunoOf(if hashi.x < kyoten.x then 1 else (if kuran then #kuran else 1))
			nobori(wakuOf(ba, group, hashi.saku, t, 0), hashi.muki, noboriKata, nuno)
		end
	end
	-- 小さな旗: 北の角から 2 本（通常拠点だけ。軽く作る拠点は 1 本）
	if not kuran then
		table.sort(kado, function(a, b)
			if math.abs(a.z - b.z) > 0.01 then
				return a.z < b.z
			end
			return a.x < b.x
		end)
		local kobataKazu = 0
		for _, hashi in kado do
			if kobataKazu >= (if karui then 1 else 2) then
				break
			end
			local t = saoT(ba, hashi, 1.5, Iga4Jin.KOBATA.haba)
			if t then
				kobataKazu += 1
				kobata(wakuOf(ba, group, hashi.saku, t, 0), hashi.muki, nunoOf(1))
			end
		end
	end

	-- 道具（線のすぐ内。陣幕の前には低い物だけ）
	local doguMax = if karui then Iga4Jin.DOGU_KAZU.karui else Iga4Jin.DOGU_KAZU.futsu
	local doguKazu = 0
	for _, name in gyo.dogu or {} do
		local dogu = Iga3Komono.DOGU[name]
		if not dogu or doguKazu >= doguMax then
			continue
		end
		local temae = math.min(0.6, uchi - dogu.oku)
		local saku, t = sagasu(ba, list, dogu.haba, temae, temae + dogu.oku, 4, gyo.doguHen, dogu.takasa)
		if saku then
			doguKazu += 1
			local hi = false
			if dogu.hi then
				if dogu.shu == "Kagaribi" then
					hi = ba.honoo > 0
					ba.honoo -= if hi then 1 else 0
				else
					hi = ba.akari > 0
					ba.akari -= if hi then 1 else 0
				end
			end
			dogu.tsukuru(wakuOf(ba, group, saku, t, temae + dogu.oku / 2), hi)
		end
	end

	-- 木の柵: 残った線（長い区間から）に、合わせて saku まで
	local nokori = if karui then 0 else (gyo.saku or 0)
	for _, saku in list do
		if nokori < 6 then
			break
		end
		-- 区間の中の、線の上が空いている所（使った区間を除く）
		local nuki: { { number } } = {}
		for _, item in saku.tsukatta do
			if item[3] ~= 4 then
				table.insert(nuki, { item[1] - 0.6, item[2] + 0.6 })
			end
		end
		for _, ku in D.kukanOf(Iga4Jin.KUCHI, saku.nagasa - Iga4Jin.KUCHI, nuki) do
			local nagasa = math.min(ku[2] - ku[1], nokori)
			if nagasa >= 6 and okeru(ba, saku, ku[1], ku[1] + nagasa, -0.4, 0.4, 3) then
				table.insert(saku.tsukatta, { ku[1], ku[1] + nagasa, 3 })
				mokusaku(ba, group, saku, ku[1], ku[1] + nagasa)
				nokori -= nagasa
			end
		end
	end
	if gyo.kusa then
		kusaChirasu(ba, group, kyoten, gyo.kusa)
	end
	noseru(ba, kara, jimenOf(ba, kyoten.x, kyoten.z) - Iga4Jin.SHIZUMI)
	ba.uchiwake.kyoten[id] = #k.list - kara
end

----------------------------------------------------------------------------------------------------------------------

-- 既定の地面の高さ（地形の既定の段の倍率）
local function kiteiTakasa(): Takasa
	local takasa = Iga4Chikei.takasaOf(Iga4Chikei.DAN_BAIRITSU)
	return function(x: number, z: number): number
		return (takasa(x, z))
	end
end

-- 部品の並び・数の内訳・屋根の下の四角を組む
local function kumu(
	kosei: Kosei,
	takasa: Takasa?,
	settei: JinSettei?
): ({ Buhin }, Uchiwake, { YaneShita }, { Uchiguchi })
	local k = D.kumiOf(kosei, if settei and settei.tane then settei.tane else 423)
	k.honoo = { Jin = 0, Dogu = 0 }
	k.akari = {}
	if settei and settei.hani then
		k.hani = settei.hani
	end
	local honooMax = if settei and settei.honoo then settei.honoo else Iga4Jin.HONOO_MAX
	local akariMax = if settei and settei.akari then settei.akari else Iga4Jin.AKARI_MAX
	local ba: Ba = {
		k = k,
		takasa = takasa or kiteiTakasa(),
		sakeru = kosei.sakeru or {},
		uchiwake = { kyoten = {}, mon = {}, kabe = {} },
		yaneShita = {},
		uchiguchi = {},
		honoo = honooMax,
		akari = akariMax - honooMax,
		karui = {},
		hyo = if settei then settei.hyo else Iga4Jin.JIN,
		kitei = if settei then settei.kitei else Iga4Jin.JIN_KITEI,
		karuiHyo = if settei then settei.karui or {} else Iga4Jin.KARUI,
		monHyo = if settei then settei.mon or {} else Iga4Jin.MON,
		monNuno = KURAN_NUNO[if settei and settei.monKuran then settei.monKuran else "Saika"],
		monKyoten = settei ~= nil and settei.monKyoten == true,
	}
	-- 門は西から東、北から南の順。東西に抜ける門はその後（Mon.junOf）
	for _, mon in Mon.junOf(k.monList :: any) do
		local kata = ba.monHyo[mon.id] or Iga4Jin.MON_KITEI
		kabeNarabe(ba, mon, kata)
		monKamae(ba, mon, kata)
	end
	for _, id in k.ids do
		jin(ba, id)
	end
	-- 軽く作るまとまりの、見える部品の材質をまとめる
	for _, buhin in k.list do
		if ba.karui[buhin.group] and (buhin.transparency or 0) < 1 then
			buhin.material = Iga4Jin.KARUI_ZAIRYO[buhin.material] or buhin.material
		end
	end
	return k.list, ba.uchiwake, ba.yaneShita, ba.uchiguchi
end

-- 部品の並びを組む（Roblox に依存しない。同じ構成と同じ地面の高さからは同じ並びを返す）。takasa は地面の高さ（省くと、
-- 地形の既定の段の倍率の高さ Iga4Chikei.takasaOf(Iga4Chikei.DAN_BAIRITSU)）
function Iga4Jin.buhinOf(kosei: Kosei, takasa: Takasa?): { Buhin }
	local list = kumu(kosei, takasa)
	for _, buhin in list do
		buhin.materialVariant = Iga3Shiro.moyoOf(buhin)
	end
	return list
end

-- ほかの区画の陣の部品の並びを組む（伊賀1。本人 2026-12-15「伊賀1 を伊賀4 ぐらいのクオリティのマップに」）。伊賀4 と同じ
-- 陣の作りを、渡した表 settei と地面の高さ takasa で組む（Roblox に依存しない）
function Iga4Jin.jinBuhinOf(kosei: Kosei, takasa: Takasa, settei: JinSettei): { Buhin }
	local list = kumu(kosei, takasa, settei)
	for _, buhin in list do
		buhin.materialVariant = Iga3Shiro.moyoOf(buhin)
	end
	return list
end

-- 部品の数の内訳（拠点ごと・門の構えごと・門の壁の化粧ごと）。settei はほかの区画の表（jinBuhinOf と同じ）
function Iga4Jin.uchiwakeOf(kosei: Kosei, takasa: Takasa?, settei: JinSettei?): Uchiwake
	local _, uchiwake = kumu(kosei, takasa, settei)
	return uchiwake
end

-- 屋根の下の四角（屋根付きの鉄砲櫓ごと。#407 の屋根の下の印）
function Iga4Jin.yaneShitaOf(kosei: Kosei, takasa: Takasa?): { YaneShita }
	local t = takasa or kiteiTakasa()
	local _, _, yaneShita = kumu(kosei, t)
	for _, item in yaneShita do
		local kyoten = kosei.kyoten[item.kyoten]
		local jimen = t(math.floor(kyoten.x + 0.5), math.floor(kyoten.z + 0.5)) - Iga4Jin.SHIZUMI
		item.shita = marume(item.shita + jimen)
		item.ue = marume(item.ue + jimen)
	end
	return yaneShita
end

-- 撃ち口（#503。屋根付きの鉄砲櫓ごとの胸壁の狭間 3 つの水平の位置。区画の中心から）
function Iga4Jin.uchiguchiOf(kosei: Kosei, takasa: Takasa?): { Uchiguchi }
	local _, _, _, uchiguchi = kumu(kosei, takasa)
	return uchiguchi
end

-- 配置の構成（Haichi.luau の定義）から、読む形を作る。サーバーが置く物の場所と、その周りを空ける四角は、伊賀3 の表と同じ
-- 読み方（ステージ ID で Okiba・Heiki・Wana を引く。祭壇の灯 4 つ・ずれて出る隊・出撃地点）
function Iga4Jin.koseiOf(haichi: any): Kosei?
	return Iga3Shiro.koseiOf(haichi)
end

return Iga4Jin
