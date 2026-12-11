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
--   東の山は 東の麓 18 → 火薬蔵・東の山の門 26 → 狐白の陣 37 / 北の本山は 本山の木戸 40 → 鉄砲櫓 45・祝詞の陣 59 →
--   本陣の木戸 59 → 雑賀の本陣 66・絵巻蔵 95 / 雨乞いの祭壇は小山の上 12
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

local Iga4Chikei = {}

Iga4Chikei.VERSION = "2026-12-11.1"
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
export type Dai = { id: string, x: number, z: number, sizeX: number, sizeZ: number, takasa: number }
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
	{ id = "Norito", x = -200, z = -330, sizeX = 80, sizeZ = 80, takasa = 59 },
	{ id = "Yagura", x = 0, z = -300, sizeX = 90, sizeZ = 90, takasa = 45 },
	{ id = "Emakigura", x = 220, z = -500, sizeX = 80, sizeZ = 80, takasa = 95 },
	{ id = "SaikaHonjin", x = 0, z = -500, sizeX = 100, sizeZ = 100, takasa = 66 },
} :: { Dai }

-- 門（位置と幅は配置の構成の写し）。takasa は口の地面の高さ（門の壁の床）。obi は、門の線の帯のうち歩く面にする東西の範囲
-- （区画の中心からの x。省くと区画の縁の手前 OBI_HASHI まで全部）。その外の帯は、壁の下が空かないよう高さを口に留める
-- だけで、山肌はその上にも立ち上がる（壁の端は山に埋まる。本山の両の肩が木戸の線で切れない）
export type MonDan = { id: string, x: number, z: number, haba: number, takasa: number, obi: { number }? }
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
export type Tsunagari = {
	a: string,
	b: string,
	mon: string?,
	keiyu: { { x: number, z: number, takasa: number } }?,
	tochu: { { s: number, takasa: number } }?,
}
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
	{ a = "Yagura", b = "Norito" },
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
}

-- 鉄砲の陰になる物の置き場所（#402 の遮りの判定が読む。ここは見た目と置き場所）。yaw は長い辺の向き（北から東回りの度。0 は
-- 南北に長い。90 は東西に長い = 北の柵からの射線を遮る）、nagasa は長さ。Dorui は地形の盛り土（高さ DORUI.takasa）、
-- Takezaba は道具が置く部品（竹束を並べた盾）
export type Okimono = { kind: string, x: number, z: number, yaw: number, nagasa: number }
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

local nameraka = Hayashi.nameraka

-- 釣り鐘の形の峰（真ん中 c、裾までの半分の幅 w）
local function mine(d: number, c: number, w: number): number
	local t = (d - c) / w
	if math.abs(t) >= 1 then
		return 0
	end
	local u = 1 - t * t
	return u * u
end

-- 丸い丘（真ん中 cx・cz、裾までの半径 r）
local function maru(x: number, z: number, cx: number, cz: number, r: number): number
	return mine(math.sqrt((x - cx) ^ 2 + (z - cz) ^ 2), 0, r)
end

local function hanOf(): (number, number)
	return Iga4Chikei.KUKAKU.sizeX / 2, Iga4Chikei.KUKAKU.sizeZ / 2
end

-- 区画の中か
function Iga4Chikei.naka(x: number, z: number): boolean
	local hanX, hanZ = hanOf()
	return math.abs(x) <= hanX and math.abs(z) <= hanZ
end

-- 区画の縁からの距離（中なら 0）
function Iga4Chikei.kyori(x: number, z: number): number
	local hanX, hanZ = hanOf()
	local dx = math.max(math.abs(x) - hanX, 0)
	local dz = math.max(math.abs(z) - hanZ, 0)
	return math.sqrt(dx * dx + dz * dz)
end

----------------------------------------------------------------------------------------------------------------------
-- 折れ線

type Ten = { x: number, z: number, s: number }

-- 折れ線の点に、始めからの道のり s を付ける
local function senOf(ten: { { x: number, z: number } }): { Ten }
	local list: { Ten } = {}
	local s = 0
	for index, p in ten do
		if index > 1 then
			local q = ten[index - 1]
			s += math.sqrt((p.x - q.x) ^ 2 + (p.z - q.z) ^ 2)
		end
		table.insert(list, { x = p.x, z = p.z, s = s })
	end
	return list
end

-- 点から折れ線までの距離と、いちばん近い所の道のり
local function senKyori(sen: { Ten }, x: number, z: number): (number, number)
	local best, bestS = math.huge, 0
	for index = 1, #sen - 1 do
		local a, b = sen[index], sen[index + 1]
		local ax, az = b.x - a.x, b.z - a.z
		local nagasa = b.s - a.s
		local t = if nagasa > 0 then math.clamp(((x - a.x) * ax + (z - a.z) * az) / (nagasa * nagasa), 0, 1) else 0
		local dx, dz = x - (a.x + ax * t), z - (a.z + az * t)
		local d = dx * dx + dz * dz
		if d < best then
			best, bestS = d, a.s + nagasa * t
		end
	end
	return math.sqrt(best), bestS
end

-- 折れ線の道のり s の点
local function senTen(sen: { Ten }, s: number): (number, number)
	for index = 1, #sen - 1 do
		local a, b = sen[index], sen[index + 1]
		if s <= b.s or index == #sen - 1 then
			local t = if b.s > a.s then math.clamp((s - a.s) / (b.s - a.s), 0, 1) else 0
			return a.x + (b.x - a.x) * t, a.z + (b.z - a.z) * t
		end
	end
	return sen[1].x, sen[1].z
end

----------------------------------------------------------------------------------------------------------------------
-- 歩く面（台・道・門の線の帯・持ち場・平野の縁）

-- 歩く面 1 つ。箱（x0〜z1。t は高さ）か、折れ線（sen。左右 haba の中が面で、高さは道のりごとの dan をまっすぐ結ぶ）
export type Tokoro = {
	shurui: string,
	name: string,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	t: number,
	haba: number,
	sen: { Ten }?,
	dan: { { s: number, t: number } }?,
}

local function kyotenOf(id: string): Dai
	for _, dai in Iga4Chikei.KYOTEN do
		if dai.id == id then
			return dai
		end
	end
	error(`拠点 {id} は無い`)
end

local function monOf(id: string): MonDan
	for _, mon in Iga4Chikei.MON do
		if mon.id == id then
			return mon
		end
	end
	error(`門 {id} は無い`)
end

-- 拠点の台の箱（範囲の外へ DAI_YOYU）
local function daiHakoOf(dai: Dai): (number, number, number, number)
	local yoyu = Iga4Chikei.DAI_YOYU
	return dai.x - dai.sizeX / 2 - yoyu,
		dai.x + dai.sizeX / 2 + yoyu,
		dai.z - dai.sizeZ / 2 - yoyu,
		dai.z + dai.sizeZ / 2 + yoyu
end

-- 門 mon の壁が受け持つ東西の範囲（Mon.hashiOf と同じ決まり。同じ線の隣の門とは、向かい合う口の端の真ん中で分ける。
-- 検査が Mon.kabeOf と照らす）
local function hashiOf(mon: MonDan): (number, number)
	local hanX = hanOf()
	local nishi, higashi = -hanX, hanX
	for _, tonari in Iga4Chikei.MON do
		if tonari.id ~= mon.id and tonari.z == mon.z then
			if tonari.x < mon.x then
				nishi = math.max(nishi, (tonari.x + tonari.haba / 2 + mon.x - mon.haba / 2) / 2)
			else
				higashi = math.min(higashi, (mon.x + mon.haba / 2 + tonari.x - tonari.haba / 2) / 2)
			end
		end
	end
	return nishi, higashi
end

-- 同じ線で門 mon の西・東に隣り合う門（無ければ nil）
local function tonariOf(mon: MonDan): (MonDan?, MonDan?)
	local nishi: MonDan? = nil
	local higashi: MonDan? = nil
	for _, tonari in Iga4Chikei.MON do
		if tonari.id ~= mon.id and tonari.z == mon.z then
			if tonari.x < mon.x and (nishi == nil or tonari.x > nishi.x) then
				nishi = tonari
			elseif tonari.x > mon.x and (higashi == nil or tonari.x < higashi.x) then
				higashi = tonari
			end
		end
	end
	return nishi, higashi
end

-- 段の高さ t を倍率 k で縮めた高さ
local function danTakasa(t: number, k: number): number
	return Iga4Chikei.HEIYA + (t - Iga4Chikei.HEIYA) * k
end

-- つながり 1 本の折れ線と、道のりごとの高さ（台を出る所・経由点・門の線の前後・台へ入る所）
local function michiOf(tsunagari: Tsunagari, k: number): ({ Ten }, { { s: number, t: number } })
	local a, b = kyotenOf(tsunagari.a), kyotenOf(tsunagari.b)
	local ten: { { x: number, z: number } } = { { x = a.x, z = a.z } }
	for _, p in tsunagari.keiyu or {} do
		table.insert(ten, { x = p.x, z = p.z })
	end
	table.insert(ten, { x = b.x, z = b.z })
	local sen = senOf(ten)
	local zenbu = sen[#sen].s
	local dan: { { s: number, t: number } } = {}
	-- 台を出る所・入る所（0.5 刻みでたどる）
	local function fuchi(dai: Dai, kara: number, muki: number): number
		local x0, x1, z0, z1 = daiHakoOf(dai)
		local s = kara
		while s >= 0 and s <= zenbu do
			local x, z = senTen(sen, s)
			if x < x0 or x > x1 or z < z0 or z > z1 then
				-- 台の中の最後の点（坂は台の縁の内から始まる）
				return s - muki * 0.5
			end
			s += muki * 0.5
		end
		return math.clamp(s, 0, zenbu)
	end
	table.insert(dan, { s = fuchi(a, 0, 1), t = danTakasa(a.takasa, k) })
	-- 経由点（折れる所）は、前後 MICHI_HABA + 2 を同じ高さにする（曲がり角の内と外で高さが違わない）
	for index, p in tsunagari.keiyu or {} do
		local s = sen[index + 1].s
		local t = danTakasa(p.takasa, k)
		table.insert(dan, { s = s - Iga4Chikei.MICHI_HABA - 2, t = t })
		table.insert(dan, { s = s + Iga4Chikei.MICHI_HABA + 2, t = t })
	end
	for _, p in tsunagari.tochu or {} do
		table.insert(dan, { s = p.s, t = danTakasa(p.takasa, k) })
	end
	if tsunagari.mon then
		local mon = monOf(tsunagari.mon)
		-- 門の線をまたぐ所の道のり
		for index = 1, #sen - 1 do
			local p, q = sen[index], sen[index + 1]
			if (p.z - mon.z) * (q.z - mon.z) < 0 then
				local s = p.s + (q.s - p.s) * (mon.z - p.z) / (q.z - p.z)
				local t = danTakasa(mon.takasa, k)
				table.insert(dan, { s = s - Iga4Chikei.MON_OKU, t = t })
				table.insert(dan, { s = s + Iga4Chikei.MON_OKU, t = t })
			end
		end
	end
	table.insert(dan, { s = fuchi(b, zenbu, -1), t = danTakasa(b.takasa, k) })
	table.sort(dan, function(p, q)
		return p.s < q.s
	end)
	return sen, dan
end

-- 道のり s の高さ（dan をまっすぐ結ぶ）
local function danOf(dan: { { s: number, t: number } }, s: number): number
	if s <= dan[1].s then
		return dan[1].t
	end
	for index = 2, #dan do
		local p, q = dan[index - 1], dan[index]
		if s <= q.s then
			return if q.s > p.s then p.t + (q.t - p.t) * (s - p.s) / (q.s - p.s) else q.t
		end
	end
	return dan[#dan].t
end

-- 点から歩く面 tokoro までの距離（面の中は 0）と、その面のいちばん近い所の高さ。箱で届かない（距離が todoku 以上）なら nil
local function tokoroKyori(tokoro: Tokoro, x: number, z: number, todoku: number): (number?, number)
	local bx = math.max(tokoro.x0 - x, x - tokoro.x1, 0)
	local bz = math.max(tokoro.z0 - z, z - tokoro.z1, 0)
	if bx >= todoku or bz >= todoku then
		return nil, 0
	end
	local sen = tokoro.sen
	if sen then
		local d, s = senKyori(sen, x, z)
		return math.max(d - tokoro.haba, 0), danOf(tokoro.dan :: { { s: number, t: number } }, s)
	end
	return math.sqrt(bx * bx + bz * bz), tokoro.t
end

local tokoroCache: { [number]: { Tokoro } } = {}

-- 歩く面の並び（段の倍率 k ごとに 1 回だけ組む）
function Iga4Chikei.tokoroOf(k: number): { Tokoro }
	local cached = tokoroCache[k]
	if cached then
		return cached
	end
	local list: { Tokoro } = {}
	for _, dai in Iga4Chikei.KYOTEN do
		local x0, x1, z0, z1 = daiHakoOf(dai)
		table.insert(list, {
			shurui = "Dai",
			name = dai.id,
			x0 = x0,
			x1 = x1,
			z0 = z0,
			z1 = z1,
			t = danTakasa(dai.takasa, k),
			haba = 0,
		})
	end
	for _, hira in Iga4Chikei.HIRABA do
		table.insert(list, {
			shurui = "Hira",
			name = hira.name,
			x0 = hira.x0,
			x1 = hira.x1,
			z0 = hira.z0,
			z1 = hira.z1,
			t = danTakasa(hira.takasa, k),
			haba = 0,
		})
	end
	-- 門の線の帯。高さの違う隣の門との分け目では、高い帯を低い側へ延ばし、低い帯を分け目から離す
	for _, mon in Iga4Chikei.MON do
		local nishi, higashi = hashiOf(mon)
		local tn, th = tonariOf(mon)
		local t = danTakasa(mon.takasa, k)
		if tn then
			local tt = danTakasa(tn.takasa, k)
			nishi += if t > tt then -Iga4Chikei.OBI_NOBASU elseif t < tt then Iga4Chikei.OBI_HANASU else 0
		end
		if th then
			local tt = danTakasa(th.takasa, k)
			higashi += if t > tt then Iga4Chikei.OBI_NOBASU elseif t < tt then -Iga4Chikei.OBI_HANASU else 0
		end
		local hanX = hanOf()
		local x0 = math.max(nishi, -hanX + Iga4Chikei.OBI_HASHI)
		local x1 = math.min(higashi, hanX - Iga4Chikei.OBI_HASHI)
		local function obi(shurui: string, name: string, a: number, b: number)
			if b > a then
				table.insert(list, {
					shurui = shurui,
					name = name,
					x0 = a,
					x1 = b,
					z0 = mon.z - Iga4Chikei.MON_OKU,
					z1 = mon.z + Iga4Chikei.MON_OKU,
					t = t,
					haba = 0,
				})
			end
		end
		local hani = mon.obi
		if hani then
			-- 歩く面は口のまわりだけ。その外は高さの留め（山肌が上に立ち上がる）
			local a, b = math.max(x0, hani[1]), math.min(x1, hani[2])
			obi("Obi", mon.id, a, b)
			obi("ObiTome", `{mon.id}Nishi`, x0, a)
			obi("ObiTome", `{mon.id}Higashi`, b, x1)
		else
			obi("Obi", mon.id, x0, x1)
		end
	end
	for _, tsunagari in Iga4Chikei.TSUNAGARI do
		local sen, dan = michiOf(tsunagari, k)
		local haba = Iga4Chikei.MICHI_HABA
		local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
		for _, p in sen do
			x0, x1 = math.min(x0, p.x - haba), math.max(x1, p.x + haba)
			z0, z1 = math.min(z0, p.z - haba), math.max(z1, p.z + haba)
		end
		table.insert(list, {
			shurui = "Michi",
			name = `{tsunagari.a}-{tsunagari.b}`,
			x0 = x0,
			x1 = x1,
			z0 = z0,
			z1 = z1,
			t = 0,
			haba = haba,
			sen = sen,
			dan = dan,
		})
	end
	-- 平野の縁の留め。沢の折れ線は、歩く面（台・道・門の線の帯）から FUCHI_HANASU 離れた所だけを、4 刻みの点でつないで足す
	local fuchiList: { { { x: number, z: number } } } = table.clone(Iga4Chikei.FUCHI)
	do
		local aruku = table.clone(list)
		local sawa = senOf(Iga4Chikei.SAWA.ten)
		local ima: { { x: number, z: number } } = {}
		local s = 0
		while s <= sawa[#sawa].s do
			local x, z = senTen(sawa, s)
			local hanare = math.huge
			for _, tokoro in aruku do
				local e = tokoroKyori(tokoro, x, z, Iga4Chikei.FUCHI_HANASU)
				if e then
					hanare = math.min(hanare, e)
				end
			end
			if hanare >= Iga4Chikei.FUCHI_HANASU then
				table.insert(ima, { x = x, z = z })
			else
				if #ima >= 2 then
					table.insert(fuchiList, ima)
				end
				ima = {}
			end
			s += 4
		end
		if #ima >= 2 then
			table.insert(fuchiList, ima)
		end
	end
	for index, fuchi in fuchiList do
		local sen = senOf(fuchi)
		local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
		for _, p in sen do
			x0, x1 = math.min(x0, p.x), math.max(x1, p.x)
			z0, z1 = math.min(z0, p.z), math.max(z1, p.z)
		end
		table.insert(list, {
			shurui = "Fuchi",
			name = `Fuchi{index}`,
			x0 = x0,
			x1 = x1,
			z0 = z0,
			z1 = z1,
			t = Iga4Chikei.HEIYA,
			haba = 0,
			sen = sen,
			dan = { { s = 0, t = Iga4Chikei.HEIYA } },
		})
	end
	tokoroCache[k] = list
	return list
end

-- 高さを留めるだけで、歩く面に数えない面か（平野の縁の留めと、門の線の帯の外の留め）
local function tomeKa(shurui: string): boolean
	return shurui == "Fuchi" or shurui == "ObiTome"
end

-- 区画の中の点の、ならした歩く面の高さと、いちばん近い歩く面（留めは数えない）までの距離（面の中は 0）。高さは、
-- 届く距離 NARASU の内の面と留めの高さを、距離の 2 乗の逆数の重みで混ぜる（面の中は、その面の高さそのもの）
function Iga4Chikei.narasu(k: number, x: number, z: number): (number, number)
	local todoku = Iga4Chikei.NARASU
	local chikai = math.huge
	local omomi, wa = 0, 0
	local nakaKazu, nakaWa = 0, 0
	for _, tokoro in Iga4Chikei.tokoroOf(k) do
		local e, t = tokoroKyori(tokoro, x, z, todoku)
		if e == nil then
			continue
		end
		if e < chikai and not tomeKa(tokoro.shurui) then
			chikai = e
		end
		if e < 1e-6 then
			nakaKazu += 1
			nakaWa += t
		elseif e < todoku then
			local w = 1 - e / todoku
			local u = w * w / (e * e)
			omomi += u
			wa += u * t
		end
	end
	if nakaKazu > 0 then
		return nakaWa / nakaKazu, chikai
	end
	if omomi <= 0 then
		return Iga4Chikei.HEIYA, chikai
	end
	return wa / omomi, chikai
end

-- 点から、いちばん近いつながりの道の真ん中までの距離
function Iga4Chikei.michiKyori(x: number, z: number): number
	local best = math.huge
	for _, tokoro in Iga4Chikei.tokoroOf(1) do
		if tokoro.shurui == "Michi" then
			local haba = tokoro.haba
			if
				x > tokoro.x0 - 40 + haba
				and x < tokoro.x1 + 40 - haba
				and z > tokoro.z0 - 40 + haba
				and z < tokoro.z1 + 40 - haba
			then
				local d = senKyori(tokoro.sen :: { Ten }, x, z)
				best = math.min(best, d)
			end
		end
	end
	return best
end

-- 点のある拠点の範囲（台の外へ延ばした分は含まない）。無ければ nil
function Iga4Chikei.kyotenNoNaka(x: number, z: number): string?
	for _, dai in Iga4Chikei.KYOTEN do
		if math.abs(x - dai.x) <= dai.sizeX / 2 and math.abs(z - dai.z) <= dai.sizeZ / 2 then
			return dai.id
		end
	end
	return nil
end

----------------------------------------------------------------------------------------------------------------------
-- 沢・土塁・山肌

local sawaSen = senOf(Iga4Chikei.SAWA.ten)

-- 点から沢の真ん中までの距離（遠ければ大きな値）
function Iga4Chikei.sawaKyori(x: number, z: number): number
	if x < 200 or x > 350 or z < 60 then
		return 1000
	end
	return (senKyori(sawaSen, x, z))
end

-- 置き物 okimono の長い辺に沿った位置 u と、横の位置 v
local function okimonoZahyo(okimono: Okimono, x: number, z: number): (number, number)
	local rad = math.rad(okimono.yaw)
	-- 長い辺の向き（北から東回り。北は -Z）
	local fx, fz = math.sin(rad), -math.cos(rad)
	local dx, dz = x - okimono.x, z - okimono.z
	return dx * fx + dz * fz, dx * fz - dz * fx
end

-- 土塁の盛り土の高さ
function Iga4Chikei.doruiOf(x: number, z: number): number
	local dorui = Iga4Chikei.DORUI
	local h = 0
	for _, okimono in Iga4Chikei.OKIMONO do
		if
			okimono.kind == "Dorui"
			and math.abs(x - okimono.x) < okimono.nagasa
			and math.abs(z - okimono.z) < okimono.nagasa
		then
			local u, v = okimonoZahyo(okimono, x, z)
			local han = okimono.nagasa / 2
			local yoko = 1 - nameraka(dorui.kata, dorui.suso, math.abs(v))
			local tate = 1 - nameraka(han - 5, han, math.abs(u))
			h = math.max(h, dorui.takasa * yoko * tate)
		end
	end
	return h
end

-- 点から、いちばん近い竹束・土塁までの距離（長い辺と横の幅 3 の箱から）
function Iga4Chikei.okimonoKyori(x: number, z: number): number
	local best = math.huge
	for _, okimono in Iga4Chikei.OKIMONO do
		if math.abs(x - okimono.x) < 80 and math.abs(z - okimono.z) < 80 then
			local u, v = okimonoZahyo(okimono, x, z)
			local du = math.max(math.abs(u) - okimono.nagasa / 2, 0)
			local dv = math.max(math.abs(v) - 3, 0)
			best = math.min(best, math.sqrt(du * du + dv * dv))
		end
	end
	return best
end

-- 区画の中の山肌の高さの上限（歩く面から十分に離れた所で、ならした面からこれだけ立ち上がる）。平野は 0。高さの大きい所は
-- 裾を広く取る（マスクの幅 ÷ 高さを 1.5 前後までにして、歩く面から遠い所も崖にしない）
-- 山肌が立ち上がり始める歩く面からの距離と、山肌の傾き（YAMA_HANARE の枠の中は離して寝かせる）
function Iga4Chikei.yamaKaraOf(x: number, z: number): (number, number)
	local kara, katamuki = Iga4Chikei.YAMA_KARA, Iga4Chikei.YAMA_KATAMUKI
	for _, w in Iga4Chikei.YAMA_HANARE do
		local dx = math.max(w.x0 - x, x - w.x1, 0)
		local dz = math.max(w.z0 - z, z - w.z1, 0)
		local omomi = 1 - nameraka(0, w.hashi, math.max(dx, dz))
		if omomi > 0 then
			kara = math.max(kara, Iga4Chikei.YAMA_KARA + (w.kara - Iga4Chikei.YAMA_KARA) * omomi)
			katamuki = math.min(katamuki, Iga4Chikei.YAMA_KATAMUKI + (w.katamuki - Iga4Chikei.YAMA_KATAMUKI) * omomi)
		end
	end
	return kara, katamuki
end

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
	-- 雑賀の本陣の西の峰（祝詞の陣の北。本陣の木戸の壁は峰に埋まる）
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
local function sotoOf(x: number, z: number): number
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
-- 高さの図

-- 区画の中の高さ
local function nakaTakasa(k: number, x: number, z: number): number
	local s, e = Iga4Chikei.narasu(k, x, z)
	local h = s
	local a = Iga4Chikei.yamaHaba(x, z)
	local kara, katamuki = Iga4Chikei.yamaKaraOf(x, z)
	if a > 0 and e > kara then
		local made = math.max(Iga4Chikei.YAMA_MADE + (kara - Iga4Chikei.YAMA_KARA), kara + a / katamuki)
		local g = nameraka(kara, made, e)
		-- 山肌のうねりは大きな波だけ（細かい凹凸を足さない。面を粗くして描く三角を増やさない）
		h += a * g + math.noise(x / 110, z / 110, 9.1) * (1.2 + 0.03 * a) * g
	end
	if e > 2 then
		local hanareru = nameraka(2, 10, e)
		local dorui = Iga4Chikei.doruiOf(x, z)
		if dorui > 0 then
			h += dorui * hanareru
		end
		local sawa = Iga4Chikei.SAWA
		local ds = Iga4Chikei.sawaKyori(x, z)
		if ds < sawa.kishi then
			h -= sawa.fukasa * (1 - nameraka(sawa.soko, sawa.kishi, ds)) * hanareru
		end
	end
	return h
end

local takasaCache: { [number]: { [number]: number } } = {}

-- 段の倍率 k の、地形の上面の高さ（Terrain の水は無い）。整数の点は覚えておく（描く・数える・検査で同じ点を何度も読む）
function Iga4Chikei.takasaOf(k: number): (x: number, z: number) -> (number, number?)
	local cache = takasaCache[k]
	if not cache then
		cache = {}
		takasaCache[k] = cache
	end
	local hanX, hanZ = hanOf()
	local function keisan(x: number, z: number): number
		local d = Iga4Chikei.kyori(x, z)
		if d <= 0 then
			return nakaTakasa(k, x, z)
		end
		-- 区画の外: 縁の高さを 260 までに平野の高さへ戻し、山並みを縁から 110 までに立ち上げる
		local base = Iga4Chikei.HEIYA
		if d < 260 then
			local fuchi = nakaTakasa(k, math.clamp(x, -hanX, hanX), math.clamp(z, -hanZ, hanZ))
			base += (fuchi - Iga4Chikei.HEIYA) * (1 - nameraka(40, 260, d))
		end
		local h = math.max(base, sotoOf(x, z) * nameraka(0, 110, d))
		h += math.noise(x / 110, z / 110, 9.1) * (1.5 + 0.03 * h) * nameraka(0, 30, d)
		return math.max(h, 1.5)
	end
	return function(x: number, z: number): (number, number?)
		if x % 1 ~= 0 or z % 1 ~= 0 then
			return keisan(x, z), nil
		end
		local key = (x + 4096) * 8192 + (z + 4096)
		local h = cache[key]
		if h == nil then
			h = keisan(x, z)
			cache[key] = h
		end
		return h, nil
	end
end

-- 既定の倍率の高さ
function Iga4Chikei.takasa(x: number, z: number): (number, number?)
	return Iga4Chikei.takasaOf(Iga4Chikei.DAN_BAIRITSU)(x, z)
end

-- 足元の傾き（4 離れた高さの差。地形を描くときと同じ）
function Iga4Chikei.katamukiOf(k: number): (x: number, z: number) -> number
	local takasa = Iga4Chikei.takasaOf(k)
	return function(x: number, z: number): number
		local ax = takasa(x + 4, z) - takasa(x - 4, z)
		local az = takasa(x, z + 4) - takasa(x, z - 4)
		return math.sqrt(ax * ax + az * az) / 8
	end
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
	local ds = Iga4Chikei.sawaKyori(x, z)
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

-- 岩肌になる傾き（これより急な所は岩）と、岩が草に混じり始める傾き。山が高く急なので、伊賀3（1.05 より急なら岩）より
-- 草を残す（山が灰色の岩一色にならない）
Iga4Chikei.IWA = { zenbu = 2.1, majiru = 1.25, sukoshi = 0.7 }

-- 急な斜面の材質（岩か、草のままなら nil）。岩の混じり方は大きなまだら
local function iwaOf(x: number, z: number, katamuki: number): string?
	local iwa = Iga4Chikei.IWA
	if katamuki > iwa.zenbu then
		return if math.noise(x / 40, z / 40, 31.3) > 0 then "Rock" else "Slate"
	end
	local madara = math.noise(x / 46, z / 46, 35.7)
	if katamuki > iwa.majiru and madara > 0 then
		return if math.noise(x / 40, z / 40, 31.3) > -0.2 then "Rock" else "Slate"
	end
	if katamuki > iwa.sukoshi and madara > 0.25 then
		return "Rock"
	end
	return nil
end

-- 区画の外の材質（高い峰の頂は岩、急な斜面は岩が混じる）
local function sotoZairyo(x: number, z: number, h: number, katamuki: number): string
	if katamuki <= Iga4Chikei.IWA.zenbu and h > 330 then
		return if math.noise(x / 60, z / 60, 33.1) > 0.15 then "Grass" else "Rock"
	end
	local iwa = iwaOf(x, z, katamuki)
	if iwa then
		return iwa
	end
	if math.noise(x / 45, z / 45, 37.9) < -0.2 then
		return "LeafyGrass"
	end
	return "Grass"
end

-- 地形の上面の材質（Chikei.IRO の表の名前。色はどの区画も同じ）
function Iga4Chikei.zairyo(x: number, z: number, h: number, katamuki: number, _mizu: number?): string
	if not Iga4Chikei.naka(x, z) then
		return sotoZairyo(x, z, h, katamuki)
	end
	-- 沢の底は砂、岸は石と泥
	local sawa = Iga4Chikei.SAWA
	local ds = Iga4Chikei.sawaKyori(x, z)
	local dm = Iga4Chikei.michiKyori(x, z)
	if ds < sawa.kishi + 2 and dm > Iga4Chikei.MICHI_HABA + 2 then
		if ds < sawa.soko + 1.5 then
			return "Sand"
		end
		return if math.noise(x / 9, z / 9, 51.7) > 0 then "Rock" else "Mud"
	end
	-- 土塁
	if Iga4Chikei.doruiOf(x, z) > 0.6 then
		return if math.noise(x / 7, z / 7, 53.3) > 0.15 then "Mud" else "Ground"
	end
	-- 道（踏み固めた土）と拠点の中
	if dm < 5 + 2 * math.noise(x / 14, z / 14, 55.1) then
		return "Ground"
	end
	if Iga4Chikei.kyotenNoNaka(x, z) then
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
	local iwa = iwaOf(x, z, katamuki)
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
-- 門の壁・外周の壁（見えない壁の置き場所）

-- 門の壁の四角（口の左右。Mon.kabeOf と同じ形。検査が照らす）と、その門の口の地面の高さ（段の倍率 k）
function Iga4Chikei.kabeOf(
	k: number
): { { mon: string, x: number, z: number, sizeX: number, sizeZ: number, yuka: number } }
	local list = {}
	for _, mon in Iga4Chikei.MON do
		local nishiHashi, higashiHashi = hashiOf(mon)
		local nishi, higashi = mon.x - mon.haba / 2, mon.x + mon.haba / 2
		local yuka = danTakasa(mon.takasa, k)
		if nishi > nishiHashi then
			table.insert(list, {
				mon = mon.id,
				x = (nishiHashi + nishi) / 2,
				z = mon.z,
				sizeX = nishi - nishiHashi,
				sizeZ = Iga4Chikei.KABE.atsusa,
				yuka = yuka,
			})
		end
		if higashi < higashiHashi then
			table.insert(list, {
				mon = mon.id,
				x = (higashi + higashiHashi) / 2,
				z = mon.z,
				sizeX = higashiHashi - higashi,
				sizeZ = Iga4Chikei.KABE.atsusa,
				yuka = yuka,
			})
		end
	end
	return list
end

-- 外周の壁の四角（区画の道具 iga4_kukaku.luau の SotoKabe と同じ所。検査が照らす）
function Iga4Chikei.sotoKabeOf(): { { name: string, x: number, z: number, sizeX: number, sizeZ: number } }
	local sizeX, sizeZ = Iga4Chikei.KUKAKU.sizeX, Iga4Chikei.KUKAKU.sizeZ
	local atsusa = Iga4Chikei.KABE.atsusa
	local hanX, hanZ = sizeX / 2 - atsusa / 2, sizeZ / 2 - atsusa / 2
	return {
		{ name = "Kita", x = 0, z = -hanZ, sizeX = sizeX, sizeZ = atsusa },
		{ name = "Minami", x = 0, z = hanZ, sizeX = sizeX, sizeZ = atsusa },
		{ name = "Higashi", x = hanX, z = 0, sizeX = atsusa, sizeZ = sizeZ },
		{ name = "Nishi", x = -hanX, z = 0, sizeX = atsusa, sizeZ = sizeZ },
	}
end

----------------------------------------------------------------------------------------------------------------------
-- 見張り（歩く面の決まりを数える。検査と道具の check が読む）

export type Mihari = {
	-- 拠点の範囲・持ち場の中の、台の高さからのずれの最大
	daiZure: number,
	-- つながりの道の真ん中の、縦の傾きの最大（2 刻み）と、その道の名前
	michiKatamuki: number,
	michiNamae: string,
	-- 道の真ん中と、左右 MICHI_HABA - 2 の所の高さの差の最大
	michiYoko: number,
	-- 門の口（幅と、線の前後 MON_OKU - 2）の中の、口の高さからのずれの最大
	monZure: number,
	-- 門の壁の四角の下（壁の真ん中の線。2 刻み）の、地形が壁の下の端（口の高さ - shizumi）より低い深さの最大
	kabeSukima: number,
	-- 竹束・土塁・沢が歩く面（台・道・門の線の帯・持ち場）から離れている距離の最小
	okimonoHanare: number,
	sawaHanare: number,
	-- 区画の中のいちばん高い所
	ue: number,
	-- 歩く面どうしが重なる所（4 刻み）の、面の高さの食い違いの最大
	kasanari: number,
	-- 平野の縁の留め（4 刻みの点）のうち、平野の高さでない歩く面にいちばん近い点の、その面までの距離
	fuchiHanare: number,
}

function Iga4Chikei.mihari(k: number): Mihari
	local takasa = Iga4Chikei.takasaOf(k)
	local result: Mihari = {
		daiZure = 0,
		michiKatamuki = 0,
		michiNamae = "",
		michiYoko = 0,
		monZure = 0,
		kabeSukima = 0,
		okimonoHanare = math.huge,
		sawaHanare = math.huge,
		ue = 0,
		kasanari = 0,
		fuchiHanare = math.huge,
	}
	for _, dai in Iga4Chikei.KYOTEN do
		local t = danTakasa(dai.takasa, k)
		for x = dai.x - dai.sizeX / 2, dai.x + dai.sizeX / 2, 2 do
			for z = dai.z - dai.sizeZ / 2, dai.z + dai.sizeZ / 2, 2 do
				result.daiZure = math.max(result.daiZure, math.abs(takasa(x, z) - t))
			end
		end
	end
	for _, hira in Iga4Chikei.HIRABA do
		local t = danTakasa(hira.takasa, k)
		for x = hira.x0, hira.x1, 2 do
			for z = hira.z0, hira.z1, 2 do
				result.daiZure = math.max(result.daiZure, math.abs(takasa(x, z) - t))
			end
		end
	end
	for _, tokoro in Iga4Chikei.tokoroOf(k) do
		local sen = tokoro.sen
		if tokoro.shurui ~= "Michi" or not sen then
			continue
		end
		local zenbu = sen[#sen].s
		local yoko = tokoro.haba - 2
		local s = 0
		while s + 2 <= zenbu do
			local x0, z0 = senTen(sen, s)
			local x1, z1 = senTen(sen, s + 2)
			local h0, h1 = takasa(x0, z0), takasa(x1, z1)
			local katamuki = math.abs(h1 - h0) / 2
			if katamuki > result.michiKatamuki then
				result.michiKatamuki, result.michiNamae = katamuki, tokoro.name
			end
			-- 進む向きに直角の左右
			local fx, fz = (x1 - x0) / 2, (z1 - z0) / 2
			for _, gawa in { -1, 1 } do
				local hy = takasa(x0 - fz * yoko * gawa, z0 + fx * yoko * gawa)
				result.michiYoko = math.max(result.michiYoko, math.abs(hy - h0))
			end
			s += 2
		end
	end
	for _, mon in Iga4Chikei.MON do
		local t = danTakasa(mon.takasa, k)
		local oku = Iga4Chikei.MON_OKU - 2
		for x = mon.x - mon.haba / 2, mon.x + mon.haba / 2, 2 do
			for z = mon.z - oku, mon.z + oku, 2 do
				result.monZure = math.max(result.monZure, math.abs(takasa(x, z) - t))
			end
		end
	end
	for _, kabe in Iga4Chikei.kabeOf(k) do
		local shita = kabe.yuka - Iga4Chikei.KABE.shizumi
		for x = kabe.x - kabe.sizeX / 2 + 1, kabe.x + kabe.sizeX / 2 - 1, 2 do
			result.kabeSukima = math.max(result.kabeSukima, shita - takasa(x, kabe.z))
		end
	end
	for _, okimono in Iga4Chikei.OKIMONO do
		local han = okimono.nagasa / 2
		local rad = math.rad(okimono.yaw)
		local fx, fz = math.sin(rad), -math.cos(rad)
		for u = -han, han, 2 do
			local _, e = Iga4Chikei.narasu(k, okimono.x + fx * u, okimono.z + fz * u)
			result.okimonoHanare = math.min(result.okimonoHanare, e)
		end
	end
	local sawa = Iga4Chikei.SAWA
	local zenbu = sawaSen[#sawaSen].s
	local s = 0
	while s <= zenbu do
		local x, z = senTen(sawaSen, s)
		-- 道と交わる所（土の橋）は数えない。台・門の線の帯・持ち場からの距離だけ
		for _, tokoro in Iga4Chikei.tokoroOf(k) do
			if tokoro.shurui == "Dai" or tokoro.shurui == "Obi" or tokoro.shurui == "Hira" then
				local e = tokoroKyori(tokoro, x, z, 200)
				if e then
					result.sawaHanare = math.min(result.sawaHanare, e - sawa.kishi)
				end
			end
		end
		s += 2
	end
	local hanX, hanZ = hanOf()
	local list = Iga4Chikei.tokoroOf(k)
	for _, fuchi in list do
		local sen = fuchi.sen
		if fuchi.shurui ~= "Fuchi" or not sen then
			continue
		end
		local fs = 0
		while fs <= sen[#sen].s do
			local x, z = senTen(sen, fs)
			for _, tokoro in list do
				if not tomeKa(tokoro.shurui) then
					local e, t = tokoroKyori(tokoro, x, z, 60)
					if e and math.abs(t - fuchi.t) > 0.01 then
						result.fuchiHanare = math.min(result.fuchiHanare, e)
					end
				end
			end
			fs += 4
		end
	end
	for x = -hanX + 2, hanX, 4 do
		for z = -hanZ + 2, hanZ, 4 do
			result.ue = math.max(result.ue, (takasa(x, z)))
			local hikui, takai = math.huge, -math.huge
			for _, tokoro in list do
				local e, t = tokoroKyori(tokoro, x, z, 1)
				if e and e < 1e-6 then
					hikui, takai = math.min(hikui, t), math.max(takai, t)
				end
			end
			if takai > hikui then
				result.kasanari = math.max(result.kasanari, takai - hikui)
			end
		end
	end
	return result
end

-- 沢の水面の部品の並び（道具が置く。折れ線の 1 区間に 1 枚。道と台に掛かる区間は、掛からない所まで縮める）。x・z は真ん中、
-- y は上の面、yaw は長い辺の向き（北から東回りの度）
function Iga4Chikei.sawaMizuOf(
	k: number
): { { x: number, z: number, y: number, yaw: number, nagasa: number, haba: number } }
	local sawa = Iga4Chikei.SAWA
	local list = {}
	-- 歩く面から 6 以上離れた道のりの区間（2 刻み）をつなぐ
	local zenbu = sawaSen[#sawaSen].s
	local kara: number? = nil
	local function oku(s0: number, s1: number)
		-- 折れ線の点ごとに切る
		for index = 1, #sawaSen - 1 do
			local a, b = sawaSen[index], sawaSen[index + 1]
			local t0, t1 = math.max(s0, a.s), math.min(s1, b.s)
			if t1 - t0 >= 4 then
				local x0, z0 = senTen(sawaSen, t0)
				local x1, z1 = senTen(sawaSen, t1)
				table.insert(list, {
					x = (x0 + x1) / 2,
					z = (z0 + z1) / 2,
					y = Iga4Chikei.HEIYA - sawa.mizu,
					yaw = math.deg(math.atan2(x1 - x0, -(z1 - z0))),
					nagasa = t1 - t0 + 3,
					haba = sawa.haba,
				})
			end
		end
	end
	local s = 0
	while s <= zenbu do
		local x, z = senTen(sawaSen, s)
		local _, e = Iga4Chikei.narasu(k, x, z)
		if e >= 8 and Iga4Chikei.naka(x, z) then
			kara = kara or s
		elseif kara then
			oku(kara, s - 2)
			kara = nil
		end
		s += 2
	end
	if kara then
		oku(kara, zenbu)
	end
	return list
end

----------------------------------------------------------------------------------------------------------------------
-- 見え方を数える所と、共通の部品へ渡す形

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

-- 共通の部品（Chikei）へ渡す形。区画の中も床の下から詰める（yuka は常に false）
function Iga4Chikei.defOf(k: number?): any
	return {
		mark = Iga4Chikei.MARK,
		center = Iga4Chikei.CENTER,
		hani = Iga4Chikei.HANI,
		takasa = Iga4Chikei.takasaOf(k or Iga4Chikei.DAN_BAIRITSU),
		zairyo = Iga4Chikei.zairyo,
		yuka = function(_x: number, _z: number): boolean
			return false
		end,
	}
end

-- 塗った印に書く版（段の倍率が既定でなければ後ろに付ける）
function Iga4Chikei.versionOf(k: number?): string
	local dan = k or Iga4Chikei.DAN_BAIRITSU
	return if dan == 1 then Iga4Chikei.VERSION else `{Iga4Chikei.VERSION}-dan{dan}`
end

----------------------------------------------------------------------------------------------------------------------
-- 林

-- 木の種類の決め方。区画の中は、中の林（杉と紅葉）・沢の岸（竹と紅葉）・祭壇の小山（紅葉と松）・両翼の肩と丘（松と杉）・
-- 背の山と本山の肩（杉）。本山の中腹と上の段はまばら（陣が隠れない）。平野の田畑には置かない。区画の外は北と東西の山に杉、
-- 松が混じる。遠いほど薄くする
local function erabu(x: number, z: number, d: number, roll: number): string?
	if Iga4Chikei.naka(x, z) then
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
		local dm = Iga4Chikei.michiKyori(x, z)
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

-- 共通の部品（Hayashi.moriOf）へ渡す形。kyori は、区画の中では歩く面・沢・竹束と土塁からの距離、区画の外では縁からの距離
-- （外周の壁から 20 離す）
function Iga4Chikei.moriDefOf(k: number?): any
	local dan = k or Iga4Chikei.DAN_BAIRITSU
	local takasa = Iga4Chikei.takasaOf(dan)
	local sawa = Iga4Chikei.SAWA
	return {
		hani = Iga4Chikei.HANI,
		kazu = Iga4Chikei.KI_KAZU,
		kyori = function(x: number, z: number): number
			if not Iga4Chikei.naka(x, z) then
				return Iga4Chikei.kyori(x, z) - 10
			end
			local _, e = Iga4Chikei.narasu(dan, x, z)
			local hanX, hanZ = hanOf()
			local fuchi = math.min(hanX - math.abs(x), hanZ - math.abs(z)) + Iga4Chikei.MORI_YOYU - 6
			-- 門の線（壁は区画の幅いっぱい。歩く帯の外では山肌が壁を埋める）から 8 離す
			local kabe = math.huge
			for _, mon in Iga4Chikei.MON do
				kabe = math.min(kabe, math.abs(z - mon.z) + Iga4Chikei.MORI_YOYU - 8)
			end
			return math.min(
				e,
				fuchi,
				kabe,
				Iga4Chikei.sawaKyori(x, z) - sawa.kishi + Iga4Chikei.MORI_YOYU - 3,
				Iga4Chikei.okimonoKyori(x, z) + Iga4Chikei.MORI_YOYU - 6
			)
		end,
		yoyu = Iga4Chikei.MORI_YOYU,
		takasa = takasa,
		takasaMax = Iga4Chikei.KI_TAKASA_MAX,
		jimen = function(x: number, z: number): number
			return (takasa(x, z))
		end,
		katamuki = Iga4Chikei.katamukiOf(dan),
		katamukiMax = 1.25,
		erabu = erabu,
		-- 上限まで取る順: 区画の中（歩く所から見える木）は乱数の順で、種類ごとに候補の KI_NAKA の割合までを先に取る（上限で
		-- 削るときに片寄らない）。その後に区画の外を、縁に近い順に乱数で 250 までの幅を足した順で取る
		jun = function(m: any, _d: number): number
			if Iga4Chikei.naka(m.x, m.z) then
				return m.seed / 1e6
			end
			return (Iga4Chikei.KI_NAKA[m.kind] or 1) + (Iga4Chikei.kyori(m.x, m.z) + 250 * m.seed / 1e6) / 1e5
		end,
	}
end

return Iga4Chikei
