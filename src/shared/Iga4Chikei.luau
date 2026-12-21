--!strict
-- 伊賀4「雑賀の山の決戦」（Iga4）の地形と林の形（#400。本人 2026-12-07「マップの品質はこれまでと比べて最高潮に」「伊賀3 が
-- すごい良かった」）。Roblox に依存しない。描き方と林の組み立ては伊賀1・伊賀3 と同じ共通の部品（Chikei.luau・Hayashi.luau）で、
-- ここはステージの違い（範囲・高さの図・材質・木の種類の決め方・竹束と土塁の置き場所・印の名前）だけを持つ。プレースへ
-- 描くのは道具 tools/place/iga4_keshiki.luau。
--
-- 伊賀1・伊賀3 との違い: 地形を区画（1000 × 1200）の中にも描く。関ヶ原のように平野を三方の山が囲み、北の本山・西の尾根・
-- 東の山は登り坂にする。区画の中は床の下から詰めた Terrain で、歩く面は Terrain の上面（床の Part は Terrain の下に隠れる）。
-- 体・出撃地点・門の床は、どれも地面の高さの共通の口（Ground.luau。Terrain に当たる）で決まるので、ゲームの側は変えない。
--
-- 高さの図（x は東、z は南が +。区画の中心からのローカル座標。区画の床の上の面が 0）
-- - 歩く面: 拠点の台（範囲と、その外へ DAI_YOYU。平ら）・つながりの道（折れ線の左右 MICHI_HABA。横は平らで、縦は台と台の
--   間をまっすぐ登る。傾きは KATAMUKI_MAX まで）・門の線の帯（門の壁の下。壁は門ごとに 1 つの高さの板なので、線に沿って平ら。
--   本山の 2 つの木戸は、歩く帯を口のまわりだけにして、その外は高さの留めにする。MON の obi）・持ち場。間の地面は、近い歩く面の
--   高さを距離の重みでならした面（narasu）
-- - 段の高さ（DAN_BAIRITSU が 1 のとき）: 平野 4 / 西の尾根は 尾根口 16 → 鉄砲陣 24 → 火薬蔵・尾根の門 31 → 尾根の砦 38 /
--   東の山は 東の麓 18 → 火薬蔵・東の山の門 26 → 狐白の陣 37 / 北の本山は 本山の木戸 40 → 鉄砲櫓 45 →
--   本陣の木戸 59 → 雑賀の本陣 66・絵巻蔵 95 / 雨乞いの祭壇は小山の上 12（2026-12-11.2 で祝詞の陣の台 59 と鉄砲櫓からの道を
--   なくした。#501）
--   （2026-12-10.1 で本陣から尾根口への道の脇の山肌を離した。YAMA_HANARE。2026-12-08.2。前の版は本山の木戸 21 → 雑賀の本陣 47・絵巻蔵 58。PM判断 2026-12-08 07:15「本陣から本山を見上げる高さが
--   無い」。柵の拠点 3 つは柵の線の帯と同じ平野の高さで、台から次の門の線まで 59 しか無い。両翼の砦は柵の拠点から 114 の道で
--   結ぶので、傾きの上限で 4 + 33 が上限。本山は、中の柵から本山の木戸への道を折れ坂（経由点 3 つ）にして坂を 129 に延ばした）
-- - DAN_BAIRITSU: 歩く面の段の高さ（平野からの差）へ掛ける倍率。0 にすると歩く面は全部平野の高さになり、山肌だけが道の脇・
--   拠点の背後・区画の縁から立ち上がる（坂の上で体や見た目が乱れた時の戻り道。道具の DAN でも渡せる）
-- - 山肌: 歩く面から離れるほど立ち上がる（yamaHaba。高い山ほど裾を広く取る。YAMA_KATAMUKI）。本陣から本山を見上げる山は
--   区画の中に置く（読み込みは操作キャラから 1024 までで、連合の本陣からは z -500 のあたりまでしか読み込まれない）: 本山の
--   両の肩（柵の内の北から上の段の東西。頂は 300〜410）、雑賀の本陣の西の峰、鉄砲櫓の東の峰。両翼は、道の外（区画の縁）の
--   背の山（連合の本陣から西は 450 以内。低い画質 Level01 は約 450〜500 より先を描かないので、近い山で囲みを見せる。#376）と、
--   平野の側の肩、南西・南東の丘。平野は平ら（土塁の盛り土と沢の窪みだけ）
-- - 区画の外: 北に本山の背の峰 1 層（頂は 400〜480。区画の中の肩より高い。前の版は 3 層で、遠い 2 層は読み込みの外）、東西に 2 層、南に連合の
--   後ろの丘。縁からの距離をうねりでずらし、峰ごとに高さを変える（稜線がまっすぐに並ばない）。うねりは大きな波だけにする
--   （細かい凹凸を足さない）
-- - 沢: 東の山のふもとから東の沢の拠点の東を通って南へ流れる窪み（深さ 2）。水面は道具が置く見た目だけの部品（Terrain の
--   Water は、地面を探す光線に当たるので、区画の中に使わない）。道と交わる所は窪ませない（土の橋）
-- - 土塁: 鉄砲の陰になる盛り土（OKIMONO の Dorui の行。地形として描く）。竹束は道具が部品で置く（Takezaba の行）
--
-- 壁の決まり（急な斜面は通行止めにならない。Humanoid は 89 度まで登る）
-- - 門の壁（MonService。口の中心の地面から立つ、門ごとに 1 つの高さの板）と外周の壁（床から 24）は、地形が高い所では
--   埋まるか、下が空く。道具が、門の壁と外周の壁と同じ所に、見えない壁（y MIENAI_KABE。当たりあり・タグ NotGround）を
--   置いて塞ぐ（kabeOf・sotoKabeOf）

local Hayashi = require("./Hayashi")
local YamaChikei = require("./YamaChikei")

local Iga4Chikei = {}

Iga4Chikei.VERSION = "2026-12-11.2"
Iga4Chikei.STAGE = "Iga4"
-- Terrain の Attribute（塗った印。範囲は印 + Chikei.HANI）
Iga4Chikei.MARK = "Iga4KeshikiChikei"
-- 区画の中心（ワールド。配置の構成 Haichi.luau の Iga4 と同じ。検査が照らす）と大きさ
Iga4Chikei.CENTER = { x = 0, z = -11500 }
Iga4Chikei.KUKAKU = { sizeX = 1000, sizeZ = 1200 }
-- 描く範囲（ローカル。Chikei.CHUNK の倍数。1088 塊で、伊賀3 の 1350 塊より少ない）。南の端（ワールド z -10540）は伊賀3 の
-- 地形（北の端 z -9472）から 1068 離れる。北は本山の背の峰の裏まで（縁から 488。読み込みは操作キャラから 1024 までなので、
-- その先の峰は区画の中のどこからも見えない。前の版は z -1664 まで 3 層の峰を描いていた）、東西は 2 層目の峰まで
Iga4Chikei.HANI = { minX = -1088, maxX = 1088, minZ = -1088, maxZ = 960, soko = -12 }
-- 前の版（2026-12-08.1）が描いた範囲。今の範囲の外に前の地形が残らないよう、道具が描く前にここも消す（検査が、今の範囲を
-- 含むことを確かめる）
Iga4Chikei.MAE_NO_HANI = { minX = -1088, maxX = 1088, minZ = -1664, maxZ = 960, soko = -12 }
-- 平野の高さ（床の上の面から。Terrain の 1 マスぶん）
Iga4Chikei.HEIYA = 4
-- 歩く面の段の高さへ掛ける倍率（1 で段、0 で歩く面は全部平野の高さ）
Iga4Chikei.DAN_BAIRITSU = 1
-- 拠点の台を範囲の外へ延ばす幅、道の半分の幅、門の線の帯の半分の奥行き、道の傾きの上限（高さ / 水平）
Iga4Chikei.DAI_YOYU = 8
Iga4Chikei.MICHI_HABA = 12
Iga4Chikei.MON_OKU = 8
Iga4Chikei.KATAMUKI_MAX = 0.3
-- 歩く面の高さをならす重みの届く距離
Iga4Chikei.NARASU = 320
-- 山肌が立ち上がり始める・立ち上がり切る、歩く面からの距離。高い山（yamaHaba が大きい所）は、立ち上がり切る距離を
-- yamaHaba / YAMA_KATAMUKI まで延ばす（道と台のすぐ脇が崖にならない。山肌の傾きは 1.5 × YAMA_KATAMUKI 前後まで）
Iga4Chikei.YAMA_KARA = 3
Iga4Chikei.YAMA_MADE = 48
Iga4Chikei.YAMA_KATAMUKI = 1.5
-- 山肌を歩く面から離す所（本人 2026-12-10「味方本陣西側の道の山がめり込む」）。枠（x0〜x1・z0〜z1）の中では、山肌が立ち
-- 上がり始める距離に kara を足し、傾きを katamuki に寝かせる。枠の外へ hashi の幅で元の決まりへ戻す（継ぎ目の段を作らない）。
-- 連合の本陣から尾根口への道（x -400 を南北に通る区間と、本陣から西へ出る区間）は、西の背の山の裾と南西の丘に挟まれて、道の
-- 端から 8〜10 で 13〜30 も立ち上がり、体とカメラが山に埋まった
Iga4Chikei.YAMA_HANARE = {
	{ x0 = -470, x1 = -330, z0 = 250, z1 = 500, hashi = 60, kara = 22, katamuki = 1.2 },
	-- 本陣から西へ出る東西の区間（#496。道の北 24〜48 で 10 → 41 と立ち上がる山に、描いた地形の面が引き上げられ、体が
	-- 頭まで埋まって見えた。当たりの面は正しい。テストプレイの中で北の山を削ると描く面が当たりの面へ戻った）
	{ x0 = -340, x1 = -160, z0 = 440, z1 = 530, hashi = 60, kara = 22, katamuki = 1.2 },
}
-- 見えない壁の下と上の端（y）。地形のいちばん高い歩ける所（区画の縁）より上まで
Iga4Chikei.MIENAI_KABE = { shita = -10, ue = 520 }
-- 門の壁の厚み・高さ・沈み（Config.Mon。検査が照らす）
Iga4Chikei.KABE = { atsusa = 4, takasa = 24, shizumi = 3 }

-- 拠点の台（位置と範囲は配置の構成の写し。検査が照らす）。takasa は台の高さ
export type Dai = YamaChikei.Dai
Iga4Chikei.KYOTEN = {
	-- 連合の側
	{ id = "RengoJin", x = -110, z = 500, sizeX = 100, sizeZ = 100, takasa = 4 },
	{ id = "Saidan", x = 130, z = 520, sizeX = 80, sizeZ = 80, takasa = 12 },
	-- 平野
	{ id = "SekiJin", x = 0, z = 330, sizeX = 90, sizeZ = 90, takasa = 4 },
	{ id = "MonomiNishi", x = -180, z = 190, sizeX = 90, sizeZ = 90, takasa = 4 },
	{ id = "NakaHayashi", x = 0, z = 80, sizeX = 90, sizeZ = 90, takasa = 4 },
	{ id = "HigashiSawa", x = 180, z = 190, sizeX = 90, sizeZ = 90, takasa = 4 },
	{ id = "SakuNishi", x = -180, z = -100, sizeX = 90, sizeZ = 90, takasa = 4 },
	{ id = "SakuNaka", x = 0, z = -100, sizeX = 90, sizeZ = 90, takasa = 4 },
	{ id = "SakuHigashi", x = 180, z = -100, sizeX = 90, sizeZ = 90, takasa = 4 },
	-- 西の尾根
	{ id = "OneGuchi", x = -400, z = 260, sizeX = 90, sizeZ = 90, takasa = 16 },
	{ id = "OneTeppo", x = -400, z = 130, sizeX = 80, sizeZ = 80, takasa = 24 },
	{ id = "KuraNishi", x = -400, z = 10, sizeX = 80, sizeZ = 80, takasa = 31 },
	{ id = "OneToride", x = -400, z = -130, sizeX = 90, sizeZ = 90, takasa = 38 },
	-- 東の山
	{ id = "HigashiFumoto", x = 400, z = 150, sizeX = 90, sizeZ = 90, takasa = 18 },
	{ id = "KuraHigashi", x = 400, z = 20, sizeX = 80, sizeZ = 80, takasa = 26 },
	{ id = "KohakuJin", x = 400, z = -140, sizeX = 90, sizeZ = 90, takasa = 37 },
	-- 北の本山
	{ id = "Yagura", x = 0, z = -300, sizeX = 90, sizeZ = 90, takasa = 45 },
	{ id = "Emakigura", x = 220, z = -500, sizeX = 80, sizeZ = 80, takasa = 95 },
	{ id = "SaikaHonjin", x = 0, z = -500, sizeX = 100, sizeZ = 100, takasa = 66 },
} :: { Dai }

-- 門（位置と幅は配置の構成の写し）。takasa は口の地面の高さ（門の壁の床）。obi は、門の線の帯のうち歩く面にする東西の範囲
-- （区画の中心からの x。省くと区画の縁の手前 OBI_HASHI まで全部）。その外の帯は、壁の下が空かないよう高さを口に留める
-- だけで、山肌はその上にも立ち上がる（壁の端は山に埋まる。本山の両の肩が木戸の線で切れない）
export type MonDan = YamaChikei.MonDan
Iga4Chikei.MON = {
	{ id = "OneMon", x = -400, z = -40, haba = 40, takasa = 31 },
	{ id = "SakuMonNishi", x = -180, z = -40, haba = 40, takasa = 4 },
	{ id = "SakuMonNaka", x = 0, z = -40, haba = 40, takasa = 4 },
	{ id = "SakuMonHigashi", x = 180, z = -40, haba = 40, takasa = 4 },
	{ id = "HigashiMon", x = 400, z = -40, haba = 40, takasa = 26 },
	{ id = "HonzanKido", x = 0, z = -220, haba = 40, takasa = 40, obi = { -240, 240 } },
	{ id = "HonjinKido", x = 0, z = -410, haba = 40, takasa = 59, obi = { -80, 110 } },
} :: { MonDan }
-- 同じ線に高さの違う門の帯が隣り合う所: 高い帯を分け目から低い側へ延ばす幅と、低い帯が分け目から離れる幅（間は崖。低い側の
-- 壁の端が崖に埋まり、高い側の壁の下は空かない）
Iga4Chikei.OBI_NOBASU = 8
Iga4Chikei.OBI_HANASU = 24
-- 門の線の帯を、区画の東西の縁の手前で止める幅（その先は背の山が立ち上がり、壁の端は山肌に埋まる）
Iga4Chikei.OBI_HASHI = 40

-- つながり（拠点の並びと経由点は配置の構成の写し）。mon はくぐる門。keiyu の takasa は経由点の高さ。tochu は道の途中の
-- 高さ（s は a の中心からの道のり。祭壇の小山の坂を台の近くにまとめ、その先を平野の高さにする）
export type Tsunagari = YamaChikei.Tsunagari
Iga4Chikei.TSUNAGARI = {
	{ a = "RengoJin", b = "SekiJin" },
	{ a = "RengoJin", b = "Saidan", tochu = { { s = 162, takasa = 4 } } },
	-- 風魔の陽動の道。本陣から西へ出て（持ち場の前を通る間は平野の高さ）、尾根のふもとを北へ上る
	{ a = "RengoJin", b = "OneGuchi", keiyu = { { x = -400, z = 480, takasa = 4 } } },
	{ a = "Saidan", b = "HigashiSawa", tochu = { { s = 77, takasa = 4 } } },
	{ a = "SekiJin", b = "MonomiNishi" },
	{ a = "SekiJin", b = "NakaHayashi" },
	{ a = "SekiJin", b = "HigashiSawa" },
	{ a = "MonomiNishi", b = "NakaHayashi" },
	{ a = "HigashiSawa", b = "NakaHayashi" },
	{ a = "MonomiNishi", b = "OneGuchi" },
	{ a = "HigashiSawa", b = "HigashiFumoto" },
	{ a = "OneGuchi", b = "OneTeppo" },
	{ a = "OneTeppo", b = "KuraNishi" },
	{ a = "KuraNishi", b = "OneToride", mon = "OneMon" },
	{ a = "HigashiFumoto", b = "KuraHigashi" },
	{ a = "KuraHigashi", b = "KohakuJin", mon = "HigashiMon" },
	{ a = "MonomiNishi", b = "SakuNishi", mon = "SakuMonNishi" },
	{ a = "NakaHayashi", b = "SakuNaka", mon = "SakuMonNaka" },
	{ a = "HigashiSawa", b = "SakuHigashi", mon = "SakuMonHigashi" },
	{ a = "SakuNishi", b = "SakuNaka" },
	{ a = "SakuHigashi", b = "SakuNaka" },
	{ a = "OneToride", b = "SakuNishi" },
	{ a = "KohakuJin", b = "SakuHigashi" },
	-- 本山の木戸への坂は折れ坂（西へ振って登り、木戸の壁の下を東へ登り、口の前で北へ折れる）。まっすぐだと台の縁から
	-- 門の線の帯まで 59 しか無く、傾きの上限で 17 しか登れない。折れ坂は坂の長さ 129 で 36 登る。台を斜めに出るので、
	-- 道の幅がぜんぶ台を出る所（s 66）までは平野の高さのまま
	{
		a = "SakuNaka",
		b = "Yagura",
		mon = "HonzanKido",
		keiyu = {
			{ x = -104, z = -152, takasa = 14.4 },
			{ x = -104, z = -197, takasa = 19.2 },
			{ x = 0, z = -197, takasa = 40 },
		},
		tochu = { { s = 66, takasa = 4 } },
	},
	{ a = "Yagura", b = "SaikaHonjin", mon = "HonjinKido" },
	{ a = "SaikaHonjin", b = "Emakigura" },
} :: { Tsunagari }

-- そのほかの平らな所。西の陽動の 3 隊の持ち場（連合の本陣の西の外。配置の構成の deruZure。検査が照らす）
Iga4Chikei.HIRABA = {
	{ name = "Mochiba", x0 = -204, x1 = -176, z0 = 466, z1 = 544, takasa = 4 },
}

-- 平野の縁（山と丘のふもとの線。ここまで平野の高さ）。両翼の山の斜面と祭壇の小山が平野へ広がらないよう留める。沢の
-- 折れ線も、道から FUCHI_HANASU 離れた所は同じ留めになる（沢のまわりは平野の高さ）。留めは歩く面に数えない（山肌・土塁・
-- 沢の窪み・木は、留めの上にも掛かる）
Iga4Chikei.FUCHI = {
	{ { x = -284, z = -10 }, { x = -284, z = 150 } },
	{ { x = 284, z = -10 }, { x = 284, z = 70 } },
	{ { x = -250, z = 330 }, { x = -210, z = 420 } },
	{ { x = 40, z = 596 }, { x = 40, z = 432 }, { x = 226, z = 432 }, { x = 226, z = 596 } },
}
Iga4Chikei.FUCHI_HANASU = 26

-- 沢（東の山のふもとの湧き水から、東の沢の拠点の東を通って南の縁へ）。soko は底の半分の幅、kishi は岸までの半分の幅、
-- fukasa は平野からの底の深さ、mizu は平野から水面までの深さ、haba は水面の部品の幅
Iga4Chikei.SAWA = {
	ten = {
		{ x = 298, z = 104 },
		{ x = 272, z = 128 },
		{ x = 256, z = 168 },
		{ x = 252, z = 214 },
		{ x = 262, z = 262 },
		{ x = 284, z = 316 },
		{ x = 296, z = 380 },
		{ x = 286, z = 452 },
		{ x = 262, z = 520 },
		{ x = 256, z = 598 },
	},
	soko = 3,
	kishi = 9,
	fukasa = 2,
	mizu = 0.8,
	haba = 14,
	atsumi = 0.4,
	-- 沢を読む範囲（この外は沢から遠いとみなす）
	hani = { x0 = 200, x1 = 350, z0 = 60, z1 = math.huge },
}

-- 鉄砲の陰になる物の置き場所（#402 の遮りの判定が読む。ここは見た目と置き場所）。yaw は長い辺の向き（北から東回りの度。0 は
-- 南北に長い。90 は東西に長い = 北の柵からの射線を遮る）、nagasa は長さ。Dorui は地形の盛り土（高さ DORUI.takasa）、
-- Takezaba は道具が置く部品（竹束を並べた盾）
export type Okimono = YamaChikei.Okimono
Iga4Chikei.DORUI = { takasa = 4.5, kata = 1.5, suso = 6.5 }
Iga4Chikei.TAKEZABA = { takasa = 7, futosa = 2.4 }
Iga4Chikei.OKIMONO = {
	-- 平野（柵の線 z -40 の鉄砲から。関の陣から物見へ進む間の陰）
	{ kind = "Dorui", x = -92, z = 2, yaw = 90, nagasa = 34 },
	{ kind = "Dorui", x = 92, z = 2, yaw = 90, nagasa = 34 },
	{ kind = "Dorui", x = -244, z = 44, yaw = 80, nagasa = 30 },
	{ kind = "Dorui", x = 236, z = 30, yaw = 100, nagasa = 30 },
	{ kind = "Dorui", x = -60, z = 214, yaw = 90, nagasa = 30 },
	{ kind = "Dorui", x = 60, z = 214, yaw = 90, nagasa = 30 },
	{ kind = "Takezaba", x = -62, z = 152, yaw = 90, nagasa = 12 },
	{ kind = "Takezaba", x = 62, z = 152, yaw = 90, nagasa = 12 },
	{ kind = "Takezaba", x = -120, z = 62, yaw = 90, nagasa = 12 },
	{ kind = "Takezaba", x = 120, z = 62, yaw = 90, nagasa = 12 },
	{ kind = "Takezaba", x = -48, z = 4, yaw = 90, nagasa = 12 },
	{ kind = "Takezaba", x = 48, z = 4, yaw = 90, nagasa = 12 },
	{ kind = "Takezaba", x = -148, z = 4, yaw = 90, nagasa = 12 },
	{ kind = "Takezaba", x = 148, z = 4, yaw = 90, nagasa = 12 },
	{ kind = "Takezaba", x = -228, z = 110, yaw = 70, nagasa = 12 },
	{ kind = "Takezaba", x = 222, z = 96, yaw = 110, nagasa = 12 },
	{ kind = "Takezaba", x = -36, z = 262, yaw = 90, nagasa = 12 },
	{ kind = "Takezaba", x = 36, z = 262, yaw = 90, nagasa = 12 },
	-- 柵の内と、本山の木戸への折れ坂の脇（木戸の上の鉄砲から。土塁は柵の内の平らな所、竹束は坂の脇の土手）
	{ kind = "Dorui", x = -90, z = -68, yaw = 90, nagasa = 30 },
	{ kind = "Dorui", x = 90, z = -135, yaw = 90, nagasa = 30 },
	{ kind = "Takezaba", x = -52, z = -170, yaw = 90, nagasa = 12 },
	{ kind = "Takezaba", x = 28, z = -176, yaw = 90, nagasa = 12 },
	{ kind = "Takezaba", x = -140, z = -176, yaw = 90, nagasa = 12 },
	{ kind = "Takezaba", x = 60, z = -170, yaw = 90, nagasa = 12 },
	-- 西の尾根の坂（尾根の鉄砲陣・火薬蔵から）と東の山の坂
	{ kind = "Takezaba", x = -378, z = 194, yaw = 90, nagasa = 12 },
	{ kind = "Takezaba", x = -422, z = 194, yaw = 90, nagasa = 12 },
	{ kind = "Takezaba", x = -378, z = 72, yaw = 90, nagasa = 12 },
	{ kind = "Takezaba", x = -422, z = 72, yaw = 90, nagasa = 12 },
	{ kind = "Takezaba", x = 378, z = 84, yaw = 90, nagasa = 12 },
	{ kind = "Takezaba", x = 422, z = 84, yaw = 90, nagasa = 12 },
	-- 本山の中腹（本陣の木戸の上の鉄砲から）
	{ kind = "Takezaba", x = -30, z = -372, yaw = 90, nagasa = 12 },
	{ kind = "Takezaba", x = 30, z = -372, yaw = 90, nagasa = 12 },
} :: { Okimono }
-- 竹束・土塁・木を、歩く面（台・道・門の線の帯）から離す距離
Iga4Chikei.OKIMONO_YOYU = 4

-- 林の木の数の上限（合計 350 は伊賀3 の 390 本より少ない。前の版は 450。検査が照らす）と、歩く面・区画の外の壁から
-- 木を離す距離
Iga4Chikei.KI_KAZU = { Sugi = 140, Matsu = 110, Momiji = 50, Take = 50 }
Iga4Chikei.MORI_YOYU = 10
-- 区画の中の木の候補のうち、区画の外の木より先に取る割合（種類ごと。残りの上限は区画の外の山へ回す）
Iga4Chikei.KI_NAKA = { Sugi = 0.5, Matsu = 0.5, Momiji = 1, Take = 1 } :: { [string]: number }
Iga4Chikei.KI_TAKASA_MAX = 320
-- 本山（柵の内の北 z KI_KITA.z より北の山肌と、区画の外の北の峰）の木を薄くする倍率。本山の鉄砲櫓の前から北を見た時に
-- 一度に入る木を減らす（描く数。前の版は本山の山肌に 126 本、北の峰に 35 本）
Iga4Chikei.KI_KITA = { z = -205, naka = 0.4, soto = 0.3 }

-- 岩肌になる傾き（これより急な所は岩）と、岩が草に混じり始める傾き。山が高く急なので、伊賀3（1.05 より急なら岩）より
-- 草を残す（山が灰色の岩一色にならない）
Iga4Chikei.IWA = { zenbu = 2.1, majiru = 1.25, sukoshi = 0.7 }

-- 見え方を数える所（区画の中心からの x・z、目の高さは地面 + MIRU_TAKASA、向き yaw は北から東回りの度）。Studio で見る 3 つの
-- 画（本陣から本山を見上げる・柵の列・尾根の上から平野を見下ろす）と同じ所。HonjinKita は Studio の画の向き（本陣の
-- (-110, 512) から雑賀の本陣 (0, -500) へ。北から東へ 6 度）、HonjinNishi は本陣から西の尾根の背の山
Iga4Chikei.MIRU_TAKASA = 10.24
Iga4Chikei.MIRU = {
	{ name = "HonjinKita", x = -110, z = 512, yaw = 6 },
	{ name = "HonjinNishi", x = -110, z = 512, yaw = -70 },
	{ name = "SekiKita", x = 0, z = 342, yaw = 0 },
	{ name = "SakuMae", x = 0, z = 22, yaw = 0 },
	{ name = "SakuNishi", x = 0, z = 22, yaw = -90 },
	{ name = "SakuHigashi", x = 0, z = 22, yaw = 90 },
	{ name = "OneKara", x = -400, z = -118, yaw = 118 },
}
-- 見え方を数える左右の幅（度。横長の画面の画角の半分）と距離: 低い画質 Level01 の描く距離（約 450〜500 より先を描かない。
-- #376）と、読み込みの距離（StreamingEnabled。操作キャラから 1024 まで。本陣からは本山の上の段 z -500 のあたりまでしか
-- 読み込まれないので、本陣から見上げる山は区画の中に置く）
Iga4Chikei.MIRU_HABA = 45
Iga4Chikei.MIRU_KYORI = { chikai = 450, yomikomi = 1000 }

----------------------------------------------------------------------------------------------------------------------
-- 計算（共通の器 YamaChikei に、この表を設定として渡す。山の形・材質・木の種類の関数は下で入れる）

local U = YamaChikei.new(Iga4Chikei :: any)
local nameraka, mine, maru = Hayashi.nameraka, YamaChikei.mine, YamaChikei.maru

local function hanOf(): (number, number)
	return Iga4Chikei.KUKAKU.sizeX / 2, Iga4Chikei.KUKAKU.sizeZ / 2
end

Iga4Chikei.naka = U.naka
Iga4Chikei.kyori = U.kyori
Iga4Chikei.tokoroOf = U.tokoroOf
Iga4Chikei.narasu = U.narasu
Iga4Chikei.michiKyori = U.michiKyori
Iga4Chikei.kyotenNoNaka = U.kyotenNoNaka
Iga4Chikei.sawaKyori = U.sawaKyori
Iga4Chikei.doruiOf = U.doruiOf
Iga4Chikei.okimonoKyori = U.okimonoKyori
Iga4Chikei.yamaKaraOf = U.yamaKaraOf
Iga4Chikei.takasaOf = U.takasaOf
Iga4Chikei.takasa = U.takasa
Iga4Chikei.katamukiOf = U.katamukiOf
Iga4Chikei.kabeOf = U.kabeOf
Iga4Chikei.sotoKabeOf = U.sotoKabeOf
Iga4Chikei.mihari = U.mihari
Iga4Chikei.sawaMizuOf = U.sawaMizuOf
Iga4Chikei.defOf = U.defOf
Iga4Chikei.versionOf = U.versionOf
Iga4Chikei.moriDefOf = U.moriDefOf

----------------------------------------------------------------------------------------------------------------------
-- 山肌

function Iga4Chikei.yamaHaba(x: number, z: number): number
	local ax = math.abs(x)
	local a = 0
	-- 西の尾根・東の山の、平野の側の肩（平野から見上げる近い山。低い画質でも囲みが見える）
	-- 北の端（尾根の砦・狐白の陣の東西）は低くして、砦から平野を見下ろせるようにする
	local nishi = mine(x, -318, 34) * nameraka(-232, -190, z) * (1 - nameraka(330, 390, z))
	a = math.max(a, nishi * (14 + 28 * nameraka(20, 130, z) + 8 * math.noise(z / 55, 3.1, 0.4)))
	local higashi = mine(x, 318, 34) * nameraka(-232, -190, z) * (1 - nameraka(240, 300, z))
	a = math.max(a, higashi * (14 + 28 * nameraka(20, 130, z) + 8 * math.noise(z / 50, 5.2, 0.4)))
	-- 峰と鞍（大きな波。肩と背の山の頂が平らな台にならない）
	local mineKura = 0.82 + 0.36 * math.noise(x / 120, z / 120, 6.2)
	-- 東西の縁の背の山（両翼の道の外。区画の外の山並みへ続く。連合の本陣から西は 450 以内）
	a = math.max(a, 190 * mineKura * nameraka(360, 520, ax))
	-- 本山の両の肩（柵の内の北から、木戸の線をまたいで上の段の東西まで。連合の本陣から 1000 以内に見上げる山）
	a = math.max(a, 350 * mineKura * nameraka(230, 480, ax) * nameraka(-190, -330, z))
	-- 本山の背（上の段の北。区画の外の峰へ続く）
	a = math.max(a, (200 + 25 * math.noise(x / 100, 9.5, 0.4)) * nameraka(-480, -600, z))
	-- 雑賀の本陣の西の峰（鉄砲櫓の北西。本陣の木戸の壁は峰に埋まる）
	a = math.max(a, 300 * maru(x, z, -165, -490, 190))
	-- 鉄砲櫓の東の峰（本山の木戸と本陣の木戸の間。絵巻蔵の南）
	a = math.max(a, 240 * maru(x, z, 170, -318, 150))
	-- 南西（尾根の南の端）と南東（東の山の南の端）の丘
	a = math.max(a, 52 * maru(x, z, -300, 405, 100))
	a = math.max(a, 62 * maru(x, z, 412, 372, 128))
	return a
end

----------------------------------------------------------------------------------------------------------------------
-- 区画の外の山並み

-- 北（本山の背の峰）。dN は北の縁からの距離。峰は 1 層（その先は読み込みの外で、峰の裏は区画の中から見えない）
local function kitaOf(x: number, dN: number): number
	local c1 = 260 + 30 * math.noise(x / 260, 1.1, 0.4)
	local a1 = 470 + 60 * math.noise(x / 190, 2.2, 0.4)
	return math.max(a1 * mine(dN, c1, 330), 0.16 * dN)
end

-- 東西（両翼の背の山）。d は東西の縁からの距離、along は z
local function yokoOf(muki: string, along: number, d: number): number
	local tane = if muki == "W" then 12.3 else 14.5
	local c1 = 170 + 22 * math.noise(along / 240, tane, 0.4)
	local a1 = 240 + 50 * math.noise(along / 170, tane + 1.1, 0.4)
	local c2 = 410 + 35 * math.noise(along / 280, tane + 2.2, 0.4)
	local a2 = 370 + 60 * math.noise(along / 210, tane + 3.3, 0.4)
	return math.max(a1 * mine(d, c1, 220), a2 * mine(d, c2, 240), 0.15 * d)
end

-- 南（連合の後ろの丘）。dS は南の縁からの距離
local function minamiOf(x: number, dS: number): number
	local c1 = 135 + 22 * math.noise(x / 240, 7.7, 0.4)
	local a1 = 62 + 30 * math.noise(x / 180, 8.8, 0.4)
	local c2 = 300 + 25 * math.noise(x / 280, 9.9, 0.4)
	local a2 = 150 + 50 * math.noise(x / 220, 10.1, 0.4)
	return math.max(a1 * mine(dS, c1, 130), a2 * mine(dS, c2, 170), 0.12 * dS)
end

-- 区画の外の山並みの高さ。縁からの距離を大きなうねりでずらし（稜線がまっすぐに並ばない）、峰ごとに高さを変える。うねりは
-- 大きな波だけ（細かい凹凸を足さない）
function Iga4Chikei.sotoOf(x: number, z: number): number
	local hanX, hanZ = hanOf()
	local uneri = 85 * math.noise(x / 200, z / 200, 71.3)
	local mine2 = 0.88 + 0.3 * math.noise(x / 150, z / 150, 74.1)
	local h = 0
	local dN, dS = -z - hanZ, z - hanZ
	if dN > 0 then
		h = math.max(h, kitaOf(x, math.max(dN + uneri * 0.5, 0)) * mine2)
	end
	if dS > 0 then
		h = math.max(h, minamiOf(x, math.max(dS + uneri * 0.5, 0)) * mine2)
	end
	local dx = math.abs(x) - hanX
	if dx > 0 then
		h = math.max(h, yokoOf(if x < 0 then "W" else "E", z, math.max(dx + uneri * 0.7, 0)) * mine2)
	end
	return h
end

----------------------------------------------------------------------------------------------------------------------
-- 材質

-- 林の地面か（中の林・沢の岸・祭壇の小山のまわり）。木の置き場所と同じ形
local function hayashiNoJimen(x: number, z: number): string?
	-- 中の林は拠点のまわりの輪。柵の線の前（z 0 より北）は開ける
	local rNaka = math.sqrt(x * x + (z - 80) ^ 2)
	if z > 0 and rNaka < 112 + 12 * math.noise(x / 40, z / 40, 43.7) then
		return "Naka"
	end
	local ds = U.sawaKyori(x, z)
	if ds < 44 then
		return "Sawa"
	end
	local rSaidan = math.sqrt((x - 130) ^ 2 + (z - 520) ^ 2)
	if rSaidan < 98 then
		return "Saidan"
	end
	return nil
end

-- 田畑の区切り（平野の、道と林の外。升は 32 × 28、畦は 1 マス）。田畑でなければ nil、畦なら 0、田なら升の番号（1〜）
local function taOf(x: number, z: number): number?
	if math.abs(x) > 272 or z < -24 or z > 446 then
		return nil
	end
	if math.noise(x / 150, z / 150, 47.3) < -0.22 then
		return nil
	end
	local ux, uz = (x + 1024) % 32, (z + 1024) % 28
	if ux < 4 or uz < 4 then
		return 0
	end
	local gx, gz = math.floor((x + 1024) / 32), math.floor((z + 1024) / 28)
	return 1 + (gx * 7 + gz * 13 + (gx * gz) % 5) % 6
end

local TA_ZAIRYO = { "LeafyGrass", "Grass", "LeafyGrass", "Mud", "Grass", "Sand" }

-- 地形の上面の材質（Chikei.IRO の表の名前。色はどの区画も同じ）
function Iga4Chikei.zairyo(x: number, z: number, h: number, katamuki: number, _mizu: number?): string
	if not U.naka(x, z) then
		return U.sotoZairyo(x, z, h, katamuki)
	end
	-- 沢の底は砂、岸は石と泥
	local sawa = Iga4Chikei.SAWA
	local ds = U.sawaKyori(x, z)
	local dm = U.michiKyori(x, z)
	if ds < sawa.kishi + 2 and dm > Iga4Chikei.MICHI_HABA + 2 then
		if ds < sawa.soko + 1.5 then
			return "Sand"
		end
		return if math.noise(x / 9, z / 9, 51.7) > 0 then "Rock" else "Mud"
	end
	-- 土塁
	if U.doruiOf(x, z) > 0.6 then
		return if math.noise(x / 7, z / 7, 53.3) > 0.15 then "Mud" else "Ground"
	end
	-- 道（踏み固めた土）と拠点の中
	if dm < 5 + 2 * math.noise(x / 14, z / 14, 55.1) then
		return "Ground"
	end
	if U.kyotenNoNaka(x, z) then
		return if math.noise(x / 11, z / 11, 57.9) > 0.3 then "Sand" else "Ground"
	end
	if katamuki > Iga4Chikei.IWA.zenbu then
		return if math.noise(x / 40, z / 40, 31.3) > 0 then "Rock" else "Slate"
	end
	-- 本山の木戸・本陣の木戸の下の土手（歩く帯の幅の中だけ。その外は山肌）。壁のすぐ下は石垣ふう、その下は草に岩が混じる
	if katamuki > 0.16 and math.abs(x) < 470 then
		for _, mon in Iga4Chikei.MON do
			local dz = z - mon.z
			local obi = mon.obi
			local haba = obi == nil or (x > obi[1] - 10 and x < obi[2] + 10)
			if mon.z < -100 and haba and dz > Iga4Chikei.MON_OKU - 2 and dz < 66 then
				local n = math.noise(x / 10, z / 10, 59.3)
				if dz < 30 + 6 * n then
					return if n > -0.3 then "Slate" else "Rock"
				end
				return if n > 0.25 then "Rock" elseif n < -0.3 then "Ground" else "Grass"
			end
		end
	end
	local iwa = U.iwaOf(x, z, katamuki)
	if iwa then
		return iwa
	end
	local hayashi = hayashiNoJimen(x, z)
	if math.abs(h - Iga4Chikei.HEIYA) < 0.2 and hayashi == nil and dm > 18 then
		local ta = taOf(x, z)
		if ta == 0 then
			return "Ground"
		elseif ta then
			return TA_ZAIRYO[ta]
		end
	end
	if hayashi then
		return if math.noise(x / 18, z / 18, 39.3) > 0.35 then "Grass" else "LeafyGrass"
	end
	if math.noise(x / 45, z / 45, 37.9) < -0.2 then
		return "LeafyGrass"
	end
	return "Grass"
end

----------------------------------------------------------------------------------------------------------------------
-- 林

-- 木の種類の決め方。区画の中は、中の林（杉と紅葉）・沢の岸（竹と紅葉）・祭壇の小山（紅葉と松）・両翼の肩と丘（松と杉）・
-- 背の山と本山の肩（杉）。本山の中腹と上の段はまばら（陣が隠れない）。平野の田畑には置かない。区画の外は北と東西の山に杉、
-- 松が混じる。遠いほど薄くする
function Iga4Chikei.erabu(x: number, z: number, d: number, roll: number): string?
	if U.naka(x, z) then
		local hayashi = hayashiNoJimen(x, z)
		if hayashi == "Naka" then
			local r = math.sqrt(x * x + (z - 80) ^ 2)
			if r < 58 then
				return nil
			end
			if roll < 0.3 then
				return "Sugi"
			elseif roll < 0.42 then
				return "Momiji"
			elseif roll < 0.5 then
				return "Matsu"
			end
			return nil
		elseif hayashi == "Sawa" then
			if roll < 0.42 then
				return "Take"
			elseif roll < 0.56 then
				return "Momiji"
			end
			return nil
		elseif hayashi == "Saidan" then
			if roll < 0.3 then
				return "Momiji"
			elseif roll < 0.42 then
				return "Matsu"
			end
			return nil
		end
		local a = Iga4Chikei.yamaHaba(x, z)
		-- 本山の山肌は薄く
		local usui = if z < Iga4Chikei.KI_KITA.z then Iga4Chikei.KI_KITA.naka else 1
		if a >= 40 then
			return if roll < 0.5 * usui then "Sugi" elseif roll < 0.58 * usui then "Matsu" else nil
		elseif a >= 12 then
			return if roll < 0.34 * usui
				then "Matsu"
				elseif roll < 0.54 * usui then "Sugi"
				elseif roll < 0.6 * usui then "Momiji"
				else nil
		elseif a > 0 then
			return if roll < 0.1 * usui then "Matsu" elseif roll < 0.14 * usui then "Sugi" else nil
		end
		-- 柵の内の平野と本山の斜面にまばらな松
		if z < -24 and roll < 0.035 then
			return "Matsu"
		end
		-- 平野の道ばたの松（道の真ん中から 22〜34。低い画質でも平野の奥行きが分かる）
		local dm = U.michiKyori(x, z)
		if z > 0 and dm > 22 and dm < 34 and roll < 0.16 then
			return "Matsu"
		end
		-- 沢の東と平野の南の端に竹やぶ
		if z > 450 and math.abs(x) < 300 and roll < 0.1 then
			return "Take"
		end
		return nil
	end
	local hanZ = Iga4Chikei.KUKAKU.sizeZ / 2
	local cluster = 0.3 + 1.5 * nameraka(-0.15, 0.3, math.noise(x / 110, z / 110, 41.3))
	local usui = 1 - 0.8 * nameraka(200, 600, d)
	-- 南（本陣の後ろ）と北（本山の背の峰。櫓の前から一度に入る）は、東西（平野からよく見る向き）より薄く
	local muki = if z > hanZ then 0.4 elseif z < -hanZ then Iga4Chikei.KI_KITA.soto else 1
	if roll < 0.26 * cluster * usui * muki then
		return "Sugi"
	elseif roll < 0.34 * cluster * usui * muki then
		return "Matsu"
	end
	return nil
end

return Iga4Chikei
