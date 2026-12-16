--!strict
-- 伊賀3「甲賀の城 総攻め」（Iga3）の、陣・道・曲輪・本丸の小物の並び（#347。本人 2026-12-05「背景や小物等、限界まで
-- こだわってめっちゃきれいにして」）。Roblox に依存しない。城の見た目の表（Iga3Shiro.luau の buhinOf）が、陣の飾り（#351）の
-- 後に呼んで、同じ並びの後ろへ足す（前の行の順と値は変えない。乱数・番号・炎の割り当ては、ここだけの物を使う）。
--
-- どれも見た目だけ（当たりは、床・外周の壁・門の壁と扉・道の障壁が受け持つ）。陣幕・幟・小さな旗・陣太鼓・紋（#351）は
-- 置かない。置く物は、歩く所からの見え方で 3 つの置き方に分ける（柵は上の端 19、道の岩壁は 21.25 まであり、その向こうの
-- 低い物は見えない）
-- - 柵の内の道具（まとまり Dogu<拠点 ID>）: 拠点の柵の内の面から OKU（4）以内。陣の飾りと同じ帯で、拠点の範囲の縁から内へ
--   2 までしか出ない（戦う広さを削らない）。床几・置き盾・竹束・俵・荷車・槍立て・木箱・天水桶・木の柵・薪・篝火・井戸・
--   石灯籠・岩。陣幕の前には、陣幕の下の端より低い物（床几）だけ置く。拠点ごとの並びは下の表 JIN
-- - 道の端の道具（まとまり DoguMichi<番号>）: 通れる範囲の中で、道の中心線から NAKA（10.5）以上。拠点・門の口・サーバーが
--   置く物の周り・門へ進む兵器の通り道・足場にかけない。本陣から天守への見通しの帯では、見通しの線より低い物だけ。
--   城の外（外の門の線より南。攻め手の道）は逆茂木・矢の刺さった盾・竹束の仕寄り・木の柵・倒れた荷車・矢・岩、城の中は
--   天水桶・木の柵・木箱・俵・槍立て・薪
-- - 通れる範囲の外の大きい物: 縁から D.OOKII_YOYU（6）以上。区画の縁と門の線から離し、ほかの部品と重ねない。
--   三の丸・奥曲輪・二の丸・本丸の武家屋敷・長屋・蔵・物見櫓（伊賀2 の城と同じ作りの、焼けていない姿。表 IE）、西の竹林の
--   竹（表 YABU。まとまり Take<番号>）、東の沢の岩場と滝（表 SAWA。まとまり Sawa）
-- ほかに
-- - 曲輪の口の木戸（まとまり Kiguchi<番号>。伊賀2 の木戸と同じ作り。表 KIDO の拠点の口。柱は道の端、貫と笠木は扉の高さより上）
-- - 沢の流れ（まとまり Sawa の平たい水の板。滝つぼから道を 2 度渡って南の外周の壁へ。道の上は浅瀬で、歩ける）
-- - 櫓門の鯱と狭間（まとまり Kazari<門 ID>。櫓門の屋根の棟の両端と、二階の窓の間）
-- 炎は篝火 HONOO 個だけ（連合の本陣と本丸）。ほかの篝火は炭だけ（炎・明かりなし）。明かりは、炎のほかに石灯籠 AKARI 個
-- （本丸）。段で燃える城（ShiroEnjo.luau）と合わせた数は、検査（ShiroEnjo.spec.luau）が上限の内か確かめる

local Config = require("./Config")
local Iga2ShinShiro = require("./Iga2ShinShiro")
local MichiShoheki = require("./MichiShoheki")
local Mon = require("./Mon")
local Sasarimono = require("./Sasarimono")

local D = Iga2ShinShiro.dogu
local IRO = D.IRO

type Kumi = Iga2ShinShiro.Kumi
type Waku = Iga2ShinShiro.Waku

local Iga3Komono = {}

-- 柵の内の面から、道具の奥（拠点の内の側の端）までの限りと、手前（柵の側の端）までの距離。角から空ける長さと、道具どうしの間
Iga3Komono.OKU = 4
Iga3Komono.TEMAE = 0.4
Iga3Komono.KADO = 2.2
Iga3Komono.AIDA = 0.9
-- 陣幕の前を空ける幅（陣幕の紋を隠さない）と、陣幕の前に置ける物の高さの上限（陣幕の下の端 2.5 より低い）
Iga3Komono.MAKU_AKI = 3.6
Iga3Komono.MAKU_MAE = 2.4
-- 門の線に沿う柵には置かない（陣の飾りと同じ。Iga3Shiro.JIN.MON_AKI）
Iga3Komono.MON_AKI = 11.5
-- 道の端の道具: 道の中心線から道具の真ん中までの距離、中心線から空ける距離（共通の決まりの MICHI_AKI 10 より広く）、
-- 置く間隔、拠点の範囲と門の口から空ける距離
Iga3Komono.MICHI = {
	HANARE = 15.5,
	NAKA = 10.5,
	KANKAKU = 34,
	KYOTEN_AKI = 8,
	MON_AKI = 16,
	-- 通れる範囲の縁（岩壁の面）から空ける距離
	FUCHI = 0.4,
}
-- 炎のある篝火と、明かりのある石灯籠の数の上限
Iga3Komono.HONOO = 4
Iga3Komono.AKARI = 2
-- 大きい物を、区画の縁・門の線から離す距離（伊賀2 の城の表と同じ値）
Iga3Komono.SOTO_AKI = 9
Iga3Komono.MON_SEN_AKI = 13

-- 色（RGB）
local ITA = { 126, 96, 62 } -- 板
local SAKU_KI = { 134, 104, 70 } -- 生木の杭
local WARA = { 188, 160, 104 } -- 俵
local NAWA = { 112, 92, 58 } -- 縄
local TAKE_KARE = { 166, 168, 104 } -- 枯れた竹（竹束）
local NUNO = { 208, 198, 172 } -- 床几の布
local YARI_E = { 74, 44, 34 } -- 槍の柄
local HAGANE = { 176, 180, 188 } -- 穂先
local YA_E = { 200, 180, 140 } -- 矢
local HANE = { 232, 228, 216 } -- 矢羽
local OKE = { 112, 84, 54 } -- 桶
local TAGA = { 66, 56, 40 } -- たが
local HAKO_A = { 134, 100, 62 }
local HAKO_B = { 116, 88, 58 }
local IWA_A = { 104, 108, 104 } -- 岩
local IWA_B = { 86, 92, 90 }
local IWA_KOKE = { 84, 104, 72 } -- 苔の岩
local IDO_MIZU = { 28, 44, 52 }
local KAN = { { 112, 148, 74 }, { 100, 138, 70 }, { 124, 156, 82 } } -- 竹の稈
local SASA = { { 104, 150, 66 }, { 122, 164, 74 }, { 92, 136, 62 }, { 132, 168, 84 } } -- 竹の葉
-- 沢の水と滝つぼ（本人 2026-12-16「伊賀4クオリティでもう少しリアルにして」。暗い青緑で川底の砂を透かし、空をほとんど
-- 映さない。滝つぼは深く暗い。Codex と 2 回相談した値）
local SAWA_MIZU = { 32, 72, 68 }
local TSUBO_MIZU = { 25, 57, 56 }
local TAKI = { 150, 192, 200 } -- 滝
local AWA = { 232, 240, 240 } -- 滝の白い泡

-- 道具の型。枠の原点は足もとの真ん中で、u（幅 haba）は柵・道に沿い、v（奥行き oku）は + が手前（拠点の内・道の中心の側）。
-- takasa は上の端の高さ（見通しと重なりに使う）
export type Dogu = {
	haba: number,
	oku: number,
	takasa: number,
	-- 内訳に数える名前
	shu: string,
	-- 炎を付ける篝火・明かりを付ける石灯籠か
	hi: boolean?,
	tsukuru: (w: Waku, hi: boolean) -> (),
}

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
	D.bo(w, name, u1, y1, v1, u2, y2, v2, futosa, color, material, shape)
end

-- 俵 1 つ（軸は v。真ん中 (u, y, v)）
local function tawaraHitotsu(w: Waku, u: number, y: number, v: number)
	bo(w, "Tawara", u, y, v - 1.1, u, y, v + 1.1, 1.4, WARA, "Fabric", "Cylinder")
end

-- 竹束 1 本（下の端 (u, v1) から上の端 (u, v2) へもたせ掛ける。縄 1 巻き）
local function tabaHitotsu(w: Waku, u: number, v1: number, v2: number, ue: number)
	bo(w, "TabaTake", u, 0.5, v1, u, ue, v2, 1.15, TAKE_KARE, "Wood", "Cylinder")
	local t = 0.62
	local y, v = 0.5 + (ue - 0.5) * t, v1 + (v2 - v1) * t
	local dy, dv = (ue - 0.5) * 0.03, (v2 - v1) * 0.03
	bo(w, "TabaNawa", u, y - dy, v - dv, u, y + dy, v + dv, 1.27, NAWA, "Fabric", "Cylinder")
end

-- 置き盾（板・桟・つっかい棒）。板の足もとは v0、上の端は手前から奥へ倒す
local function tateHitotsu(w: Waku, u: number, v0: number)
	D.hako(w, "TateIta", u, 0.07, v0 - 0.45, 2.6, 3.8, 0.25, ITA, "WoodPlanks", { pitch = -14 })
	D.hako(w, "TateSan", u, 1.75, v0 - 0.28, 2.7, 0.35, 0.12, IRO.KI_KOI, "Wood", { pitch = -14 })
	bo(w, "TateTsuka", u, 2.7, v0 - 0.7, u, 0.1, v0 - 1.85, 0.2, IRO.KI_KOI, "Wood")
end

local function kurumaNi(w: Waku, u0: number, y0: number)
	tawaraHitotsu(w, u0 - 1.5, y0 + 0.7, 0)
	tawaraHitotsu(w, u0, y0 + 0.7, 0)
	D.hako(w, "Kibako", u0 + 1.7, y0, 0, 1.4, 1.3, 1.6, HAKO_B, "WoodPlanks")
end

local DOGU: { [string]: Dogu } = {}

-- 床几（交差した脚と布の座）
DOGU.Shogi = {
	haba = 1.6,
	oku = 1.1,
	takasa = 1.5,
	shu = "Shogi",
	tsukuru = function(w: Waku)
		D.hako(w, "ShogiAshi", 0, 0.6, 0, 1.9, 0.14, 0.9, IRO.KI_KOI, "Wood", { roll = 40 })
		D.hako(w, "ShogiAshi", 0, 0.6, 0, 1.9, 0.14, 0.9, IRO.KI_KOI, "Wood", { roll = -40 })
		D.hako(w, "ShogiZa", 0, 1.3, 0, 1.5, 0.18, 1, NUNO, "Fabric")
	end,
}
-- 置き盾
DOGU.Tate = {
	haba = 2.8,
	oku = 2.2,
	takasa = 4,
	shu = "Tate",
	tsukuru = function(w: Waku)
		tateHitotsu(w, 0, 1.05)
	end,
}
-- 矢の刺さった置き盾（道の端）
DOGU.TateYa = {
	haba = 2.8,
	oku = 3.4,
	takasa = 4,
	shu = "TateYa",
	tsukuru = function(w: Waku)
		tateHitotsu(w, 0, 0.45)
		for _, ya in { { -0.7, 2.6, 0.3 }, { 0.5, 1.7, -0.2 }, { 0.9, 3, 0.1 } } do
			bo(w, "TateYaE", ya[1], ya[2], 0.2, ya[1] + ya[3], ya[2] + 0.4, 1.6, 0.12, YA_E, "Wood")
			bo(
				w,
				"TateYaHane",
				ya[1] + ya[3] * 0.8,
				ya[2] + 0.32,
				1.32,
				ya[1] + ya[3],
				ya[2] + 0.4,
				1.6,
				0.3,
				HANE,
				"Fabric"
			)
		end
	end,
}
-- 竹束 3 本（柵へもたせ掛ける）
DOGU.Takataba = {
	haba = 4.1,
	oku = 2.7,
	takasa = 6.3,
	shu = "Takataba",
	tsukuru = function(w: Waku)
		for index = -1, 1 do
			tabaHitotsu(w, index * 1.3, 0.75, -0.75, 5.9)
		end
	end,
}
-- 竹束の仕寄り（竹束 3 本を支えの棒へ立て掛けた攻め手の盾。道の端）
DOGU.Shiyori = {
	haba = 4.2,
	oku = 3.4,
	takasa = 5.7,
	shu = "Shiyori",
	tsukuru = function(w: Waku)
		for index = -1, 1 do
			tabaHitotsu(w, index * 1.3, 1.05, 0, 5.3)
		end
		for _, muki in { -1, 1 } do
			bo(w, "TabaSasae", muki * 1.2, 0.1, -1.5, muki * 1.2, 4.3, 0.2, 0.3, IRO.KI_KOI, "Wood")
		end
	end,
}
-- 兵糧の俵（3 段の山）
DOGU.Tawara3 = {
	haba = 4.5,
	oku = 2.4,
	takasa = 3.9,
	shu = "Tawara",
	tsukuru = function(w: Waku)
		for _, ichi in { { -1.45, 0.72 }, { 0, 0.72 }, { 1.45, 0.72 }, { -0.72, 1.95 }, { 0.72, 1.95 }, { 0, 3.18 } } do
			tawaraHitotsu(w, ichi[1], ichi[2], 0)
		end
	end,
}
-- 俵（2 段）
DOGU.Tawara2 = {
	haba = 3,
	oku = 2.4,
	takasa = 2.7,
	shu = "Tawara",
	tsukuru = function(w: Waku)
		for _, ichi in { { -0.72, 0.72 }, { 0.72, 0.72 }, { 0, 1.95 } } do
			tawaraHitotsu(w, ichi[1], ichi[2], 0)
		end
	end,
}
-- 荷車（空）と、荷を積んだ荷車。台は u に沿い、轅を +u の地面へ下ろす
local function kuruma(w: Waku, ni: boolean)
	local u0 = -1.3
	D.hako(w, "KurumaDai", u0, 1.55, 0, 5.2, 0.3, 2.6, ITA, "WoodPlanks")
	for _, muki in { -1, 1 } do
		D.hako(w, "KurumaWaku", u0, 1.85, muki * 1.22, 5.2, 0.8, 0.16, IRO.KI, "Wood")
		bo(w, "KurumaWa", u0, 1.45, muki * 1.44, u0, 1.45, muki * 1.74, 2.9, IRO.KI_KOI, "Wood", "Cylinder")
		bo(w, "KurumaNagae", 1.3, 1.6, muki * 0.9, 3.9, 0.15, muki * 0.9, 0.25, IRO.KI, "Wood")
	end
	bo(w, "KurumaJiku", u0, 1.45, -1.74, u0, 1.45, 1.74, 0.3, IRO.KI_KOI, "Wood", "Cylinder")
	if ni then
		kurumaNi(w, u0, 1.85)
	end
end
DOGU.Kuruma = {
	haba = 8,
	oku = 3.6,
	takasa = 2.9,
	shu = "Kuruma",
	tsukuru = function(w: Waku)
		kuruma(w, false)
	end,
}
DOGU.KurumaNi = {
	haba = 8,
	oku = 3.6,
	takasa = 3.3,
	shu = "Kuruma",
	tsukuru = function(w: Waku)
		kuruma(w, true)
	end,
}
-- 倒れた荷車（横倒しの台、外れた車輪、こぼれた俵。道の端）
DOGU.KurumaTaore = {
	haba = 7.2,
	oku = 4.6,
	takasa = 4.1,
	shu = "KurumaTaore",
	tsukuru = function(w: Waku)
		D.hako(w, "KurumaDai", -0.5, 1.15, 0.5, 5.2, 0.3, 2.6, ITA, "WoodPlanks", { pitch = 72 })
		-- 外れた車輪は、地面に斜めに寝かせる
		bo(w, "KurumaWa", -0.6, 0.62, -0.8, -0.52, 0.94, -0.7, 2.9, IRO.KI_KOI, "Wood", "Cylinder")
		bo(w, "KurumaWa", -0.5, 2.5, 1.2, -0.5, 2.6, 1.5, 2.9, IRO.KI_KOI, "Wood", "Cylinder")
		bo(w, "KurumaNagae", 2.1, 0.9, 0.6, 3.4, 0.15, 1.6, 0.25, IRO.KI, "Wood")
		bo(w, "KurumaNagae", 2.1, 1.9, 0.4, 3.3, 2.9, 0, 0.25, IRO.KI, "Wood")
		bo(w, "Tawara", -3, 0.7, -1.2, -1.2, 0.7, -1.55, 1.4, WARA, "Fabric", "Cylinder")
		bo(w, "Tawara", 1.3, 0.7, -1.5, 3, 0.7, -0.9, 1.4, WARA, "Fabric", "Cylinder")
	end,
}
-- 篝火（伊賀2 の城と同じ作り。hi なら炎と明かり、そうでなければ炭だけ）
local function kagaribi(w: Waku, hi: boolean)
	w.k.honoo.Dogu = if hi then 1 else 0
	D.kagaribi(w, "Dogu")
	w.k.honoo.Dogu = 0
end
DOGU.Kagaribi = { haba = 2.4, oku = 2.4, takasa = 5, shu = "Kagaribi", tsukuru = kagaribi }
DOGU.KagaribiHi = { haba = 2.4, oku = 2.4, takasa = 5, shu = "Kagaribi", hi = true, tsukuru = kagaribi }
-- 薪
DOGU.Maki = {
	haba = 2.4,
	oku = 1.6,
	takasa = 1.2,
	shu = "Maki",
	tsukuru = function(w: Waku)
		for _, ichi in { { 0.3, -0.36 }, { 0.3, 0.36 }, { 0.82, 0 } } do
			bo(w, "Maki", -1.1, ichi[1], ichi[2], 1.1, ichi[1], ichi[2], 0.6, IRO.KI, "Wood", "Cylinder")
		end
	end,
}
-- 槍立て（柱 2 本と横木に、槍 4 本を立て掛ける）
DOGU.Yaridate = {
	haba = 4,
	oku = 1.9,
	takasa = 8.6,
	shu = "Yaridate",
	tsukuru = function(w: Waku)
		for _, muki in { -1, 1 } do
			D.tate(w, "YariHashira", muki * 1.7, 0, 0.2, 0.3, 3.2, IRO.KI_KOI, "Wood")
		end
		D.hako(w, "YariKake", 0, 2.95, 0.2, 3.9, 0.22, 0.22, IRO.KI_KOI, "Wood")
		for index = 0, 3 do
			local u = -1.2 + index * 0.8
			bo(w, "YariE", u, 0.05, 0.75, u, 7.4, -0.55, 0.16, YARI_E, "Wood", "Cylinder")
			bo(w, "YariHo", u, 7.4, -0.55, u, 8.4, -0.72, 0.2, HAGANE, "Metal")
		end
	end,
}
-- 木箱
DOGU.Kibako = {
	haba = 4.2,
	oku = 2.4,
	takasa = 3.4,
	shu = "Kibako",
	tsukuru = function(w: Waku)
		D.hako(w, "Kibako", -1, 0, 0, 1.9, 1.9, 1.9, HAKO_A, "WoodPlanks")
		D.hako(w, "Kibako", 1.05, 0, 0.1, 1.7, 1.6, 1.7, HAKO_B, "WoodPlanks")
		D.hako(w, "Kibako", -0.4, 1.9, 0, 1.5, 1.4, 1.5, HAKO_B, "WoodPlanks", { yaw = 18 })
	end,
}
-- 天水桶（桶・たが・ふた・手桶）
DOGU.Oke = {
	haba = 2.6,
	oku = 2.6,
	takasa = 3.1,
	shu = "Oke",
	tsukuru = function(w: Waku)
		D.tate(w, "OkeDo", 0, 0, 0, 2.1, 2.1, OKE, "WoodPlanks")
		D.tate(w, "OkeTaga", 0, 0.35, 0, 2.2, 0.16, TAGA, "Wood")
		D.tate(w, "OkeTaga", 0, 1.6, 0, 2.2, 0.16, TAGA, "Wood")
		D.hako(w, "OkeFuta", 0, 2.1, 0, 2.4, 0.14, 2.4, IRO.KI, "WoodPlanks")
		D.tate(w, "OkeTeoke", 0.3, 2.24, -0.2, 0.9, 0.8, OKE, "WoodPlanks")
	end,
}
-- 木の柵（杭 4 本と貫 2 本）
DOGU.Saku = {
	haba = 7.6,
	oku = 0.9,
	takasa = 4.4,
	shu = "Saku",
	tsukuru = function(w: Waku)
		for index = 0, 3 do
			D.tate(w, "SakuKui", -3.3 + index * 2.2, 0, -0.1, 0.45, 4.4, SAKU_KI, "Wood")
		end
		D.hako(w, "SakuNuki", 0, 1.3, 0.22, 7.4, 0.3, 0.25, SAKU_KI, "Wood")
		D.hako(w, "SakuNuki", 0, 3, 0.22, 7.4, 0.3, 0.25, SAKU_KI, "Wood")
	end,
}
-- 逆茂木（横木に、先を尖らせた杭を交差させて並べる。道の端）
DOGU.Sakamogi = {
	haba = 6.6,
	oku = 3.4,
	takasa = 3.5,
	shu = "Sakamogi",
	tsukuru = function(w: Waku)
		bo(w, "SakaJiku", -3, 1.55, 0, 3, 1.55, 0, 0.45, IRO.KI, "Wood", "Cylinder")
		for index = 0, 3 do
			local u = -2.6 + index * 1.6
			bo(w, "SakaKui", u, 0.1, -1.45, u, 3.2, 1.4, 0.34, SAKU_KI, "Wood")
			bo(w, "SakaKui", u + 0.45, 0.1, 1.45, u + 0.45, 3.2, -1.4, 0.34, SAKU_KI, "Wood")
		end
	end,
}
-- 地面に刺さった矢（共通の道具 Sasarimono.ya。#374）
DOGU.Ya = {
	haba = 2.6,
	oku = 2.6,
	takasa = 2.6,
	shu = "Ya",
	tsukuru = function(w: Waku)
		Sasarimono.ya(w, { { -0.8, -0.5, 0.25, 0.5 }, { 0.2, 0.6, -0.3, 0.45 }, { 0.8, -0.3, 0.2, 0.6 } }, true, 0, 2.2)
	end,
}
-- 岩
DOGU.Iwa = {
	haba = 4.2,
	oku = 3.2,
	takasa = 2.4,
	shu = "Iwa",
	tsukuru = function(w: Waku)
		D.hako(w, "Iwa", -0.6, 0, 0, 2.5, 2.1, 2.1, IWA_A, "Slate", { yaw = 20 })
		D.hako(w, "Iwa", 1.05, 0, 0.3, 1.7, 1.3, 1.5, IWA_B, "Slate", { yaw = -25 })
		D.tama(w, "Iwa", 0.9, 0.6, -0.8, 1.2, IWA_KOKE, "Slate")
	end,
}
-- 石灯籠（伊賀2 の城と同じ作り。hi なら明かりを付ける）
local function toro(w: Waku, hi: boolean)
	D.toro(w, hi)
end
DOGU.Toro = { haba = 3.2, oku = 3.2, takasa = 8.3, shu = "Toro", tsukuru = toro }
DOGU.ToroHi = { haba = 3.2, oku = 3.2, takasa = 8.3, shu = "Toro", hi = true, tsukuru = toro }
-- 井戸（石の井筒・水・柱・梁・屋根・釣瓶）
DOGU.Ido = {
	haba = 5.6,
	oku = 3.5,
	takasa = 6.4,
	shu = "Ido",
	tsukuru = function(w: Waku)
		for _, muki in { -1, 1 } do
			D.hako(w, "IdoIzutsu", 0, 0, muki * 1.25, 3, 1.3, 0.5, IRO.ISHI, "Slate")
			D.hako(w, "IdoIzutsu", muki * 1.25, 0, 0, 0.5, 1.3, 2, IRO.ISHI, "Slate")
			D.tate(w, "IdoHashira", muki * 1.9, 0, 0, 0.36, 5.2, IRO.KI_KOI, "Wood")
		end
		D.hako(w, "IdoMizu", 0, 0.8, 0, 2, 0.15, 2, IDO_MIZU, "Glass")
		D.hako(w, "IdoHari", 0, 4.6, 0, 4.2, 0.36, 0.36, IRO.KI_KOI, "Wood")
		D.yane(w, "IdoYane", 0, 5.1, 0, 4.6, 3.4, 1.2, 0, IRO.KAWARA, "Slate")
		D.tate(w, "IdoTsurube", 0.6, 1.3, 1.25, 0.7, 0.6, OKE, "WoodPlanks")
		bo(w, "IdoNawa", 0.6, 1.9, 1.25, 0.2, 4.6, 0, 0.1, NAWA, "Fabric")
	end,
}

Iga3Komono.DOGU = DOGU

-- 拠点の柵の内の道具の並び（拠点 ID → 柵の辺 → 道具の名前の並び）。辺は柵の外への向き（N は北の柵）。並びは、辺の両端
-- （西と東、北と南）から交互に、角から真ん中へ詰める。naka は、辺の真ん中からの位置を決めて置く物（陣幕の前の床几）
export type Narabi = { [string]: { string } }
export type Naka = { hen: string, dogu: string, ichi: { number }, temae: number }
Iga3Komono.JIN = {
	-- 連合の本陣（南の奥に陣幕と陣太鼓。#351）。太鼓の両脇に床几、奥の両端に槍・盾・兵糧、東西に荷車と篝火
	RengoJin = {
		S = { "Yaridate", "Tawara3", "Tate", "Kibako", "Tate", "Tawara2" },
		W = { "KagaribiHi", "Takataba", "Maki" },
		E = { "KagaribiHi", "KurumaNi", "Oke" },
		N = { "Takataba", "Tate", "Tate", "Takataba" },
	},
	-- 前線の陣（開始時は甲賀の守り）
	ZensenJin = {
		W = { "Saku", "Yaridate", "Tate", "Kagaribi" },
		E = { "Takataba", "Tawara2", "Maki", "Kibako" },
		N = { "Tate", "Tate" },
		S = { "Saku", "Saku" },
	},
	-- 西の竹林
	NishiTake = {
		W = { "Takataba", "Takataba", "Maki", "Kagaribi" },
		E = { "Takataba", "Saku", "Tate" },
		N = { "Tate", "Yaridate" },
		S = { "Oke", "Kibako" },
	},
	-- 東の沢
	HigashiSawa = {
		W = { "Oke", "Kagaribi", "Tate" },
		E = { "Iwa", "Oke", "Iwa", "Saku" },
		N = { "Tate", "Takataba" },
		S = { "Iwa", "Kibako" },
	},
	-- 三の丸の曲輪
	NishiKuruwa = {
		W = { "Ido", "Oke", "Yaridate" },
		E = { "Tate", "Kibako" },
		N = { "Saku", "Tawara2" },
		S = { "Kagaribi", "Maki" },
	},
	OteKuruwa = {
		W = { "Yaridate", "Kagaribi", "Tate" },
		E = { "Oke", "Tate", "Kibako" },
		N = { "Saku", "Saku" },
		S = { "Saku", "Saku" },
	},
	-- 東曲輪（兵糧庫）
	HigashiKuruwa = {
		W = { "Tawara3", "Kibako" },
		E = { "Ido", "Tawara3", "Kuruma", "Tawara3" },
		N = { "Tawara3", "Oke" },
		S = { "KurumaNi", "Kagaribi" },
	},
	-- 奥曲輪（西の馬出し・中の櫓台・東の蔵屋敷）
	OkuNishi = {
		W = { "Saku", "Yaridate" },
		N = { "Ido", "Tate", "Kagaribi" },
		S = { "Maki", "Oke" },
		E = { "Tate" },
	},
	OkuNaka = {
		N = { "Tate", "Tate" },
		W = { "Yaridate", "Kagaribi" },
		E = { "Yaridate", "Oke" },
		S = { "Saku", "Saku" },
	},
	OkuHigashi = {
		E = { "Tawara3", "Kibako", "Oke" },
		N = { "Ido", "Kibako", "Tawara2" },
		S = { "Kuruma", "Kagaribi" },
		W = { "Kibako" },
	},
	-- 二の丸
	Ninomaru = {
		W = { "Yaridate", "Toro" },
		E = { "Yaridate", "Toro" },
		N = { "Kagaribi", "Tate" },
		S = { "Tate", "Kagaribi" },
	},
	NinoNishi = {
		W = { "Toro", "Yaridate", "Oke" },
		N = { "Tate", "Kagaribi" },
		S = { "Saku", "Kibako" },
		E = { "Tate" },
	},
	NinoHigashi = {
		E = { "Toro", "Yaridate", "Oke" },
		N = { "Tate", "Kagaribi" },
		S = { "Saku", "Tawara2" },
		W = { "Tate" },
	},
	-- 本丸（北の奥に甲賀の陣幕。#351）。陣幕の前に床几、奥の両端と東西に石灯籠・槍・篝火
	Honmaru = {
		N = { "ToroHi", "ToroHi", "Yaridate", "Yaridate" },
		W = { "KagaribiHi", "Toro", "Tate" },
		E = { "KagaribiHi", "Toro", "Tate" },
	},
} :: { [string]: Narabi }
Iga3Komono.NAKA = {
	RengoJin = { hen = "S", dogu = "Shogi", ichi = { -8.5, -5.5, 5.5, 8.5 }, temae = 2.2 },
	Honmaru = { hen = "N", dogu = "Shogi", ichi = { -3, 0, 3 }, temae = 1.6 },
} :: { [string]: Naka }

-- 道の端の道具の順（城の外 = 外の門の線より南の攻め手の道、城の中）
Iga3Komono.MICHI_SOTO =
	{ "Sakamogi", "TateYa", "Shiyori", "Ya", "Saku", "KurumaTaore", "Tate", "Iwa", "Sakamogi", "Shiyori", "Ya" }
Iga3Komono.MICHI_NAKA = { "Oke", "Saku", "Kibako", "Tawara2", "Yaridate", "Maki", "Sakamogi" }

-- 通れる範囲の外の建物（区画の中心からの x・z、枠の向き yaw。屋敷・長屋・蔵の戸口は枠の +v の側: yaw 0 で南、90 で東、
-- -90 で西、180 で北を向く。基地の柵の向こうに屋根が見える所へ置く。置けない所（通れる範囲・門の線・ほかの部品）は置かない）
export type Ie = { shu: string, x: number, z: number, yaw: number, takasa: number? }
Iga3Komono.IE = {
	-- 三の丸: 西曲輪の西の長屋、外の門の線の内側の武家屋敷と蔵、東曲輪（兵糧庫）の東の長屋と南の蔵
	{ shu = "Nagaya", x = -291, z = -30, yaw = 90 },
	{ shu = "Yashiki", x = -125, z = 36, yaw = 180 },
	{ shu = "Kura", x = -82, z = 40, yaw = 180 },
	{ shu = "Monomi", x = -156, z = 40, yaw = 0, takasa = 22 },
	{ shu = "Nagaya", x = 288.5, z = -30, yaw = -90 },
	{ shu = "Kura", x = 200, z = 39, yaw = 180 },
	{ shu = "Kura", x = 173, z = 39, yaw = 180 },
	{ shu = "Yashiki", x = 110, z = 36, yaw = 180 },
	{ shu = "Monomi", x = 146, z = 40, yaw = 0, takasa = 22 },
	-- 奥曲輪: 北西・北東の武家屋敷と物見櫓
	{ shu = "Yashiki", x = -282, z = -120, yaw = 90 },
	{ shu = "Monomi", x = -258, z = -132, yaw = 0, takasa = 24 },
	{ shu = "Yashiki", x = 282, z = -120, yaw = -90 },
	{ shu = "Monomi", x = 258, z = -132, yaw = 0, takasa = 24 },
	-- 二の丸: 二の丸門の線の内側の武家屋敷、二の丸西・二の丸東の外の蔵
	{ shu = "Yashiki", x = -150, z = -184, yaw = 0 },
	{ shu = "Yashiki", x = 120, z = -184, yaw = 0 },
	{ shu = "Kura", x = -194, z = -250, yaw = 90 },
	{ shu = "Kura", x = 194, z = -250, yaw = -90 },
	-- 本丸: 北の御殿（武家屋敷）、西の蔵、東の長屋
	{ shu = "Yashiki", x = 0, z = -427, yaw = 0 },
	{ shu = "Kura", x = -70, z = -376, yaw = 90 },
	{ shu = "Nagaya", x = 71, z = -349, yaw = -90 },
} :: { Ie }
-- 物見櫓の足もとの一辺（屋根の軒）
Iga3Komono.MONOMI_HABA = 12.6

-- 曲輪の口の木戸を立てる拠点（三の丸の曲輪と奥曲輪）と、木戸どうしの間の下限（隣り合う拠点の口には 1 つだけ）
Iga3Komono.KIDO = { "NishiKuruwa", "OteKuruwa", "HigashiKuruwa", "OkuNishi", "OkuNaka", "OkuHigashi" }
Iga3Komono.KIDO_AIDA = 24

-- 西の竹林の竹。四角（x0, x1, z0, z1）ごとに株（竹の集まり）を kabu 個まで、株ごとに竹を HON 本。高さは TAKASA の間。
-- 竹林の拠点の北（投石機と搦手門の櫓の向き）には置かない
Iga3Komono.YABU = {
	-- 柵のすぐ外（拠点の中から、柵の上に稈と葉が見える）: 西・東・南の西寄り・南の東寄り
	{ x0 = -334, x1 = -316, z0 = 140, z1 = 228, kabu = 4 },
	{ x0 = -203, x1 = -186, z0 = 140, z1 = 228, kabu = 3 },
	{ x0 = -310, x1 = -290, z0 = 236, z1 = 262, kabu = 2 },
	{ x0 = -230, x1 = -206, z0 = 236, z1 = 262, kabu = 2 },
	-- その奥の林
	{ x0 = -392, x1 = -336, z0 = 140, z1 = 228, kabu = 4 },
	{ x0 = -186, x1 = -150, z0 = 140, z1 = 232, kabu = 2 },
	{ x0 = -392, x1 = -290, z0 = 262, z1 = 330, kabu = 4 },
	{ x0 = -230, x1 = -150, z0 = 262, z1 = 300, kabu = 2 },
}
Iga3Komono.TAKE = {
	HON = 5,
	HIROGARI = 7,
	TAKASA = { 36, 48 },
	-- 葉の茂み（高さ・直径・傾きの掛け方・横への振り。どれも竹の高さに掛ける。傾きは稈の先のずれに掛ける）
	HA = { { 0.68, 0.12, 0.72, 0.035 }, { 0.82, 0.11, 0.9, 0.03 }, { 0.95, 0.08, 1.25, 0.015 } },
	-- 根もとの空け（一辺）と、邪魔になる箱へ足す根もとの高さ、試す回数
	NEMOTO = 2.4,
	NEMOTO_TAKASA = 12,
	TAMESHI = 60,
	TANE = 347,
}

-- 東の沢。岩場（滝の岩）の真ん中と大きさ、滝の落ちる面（西）、流れの通る点（滝つぼから南の外周の壁へ。区画の中心からの
-- x・z）と幅。流れは道を 2 度渡る（東の沢の南の口の先と、本陣から来る斜めの道）
Iga3Komono.SAWA = {
	IWABA = { x = 378, z = 198, sizeX = 24, sizeZ = 46, takasa = 42 },
	TAKI_HABA = 7,
	-- haba は水面の幅（直線 12、曲がり 15〜17、滝つぼの近く 18。点の間は直線でつなぐ。地形の窪みも同じ幅）。始まりは
	-- 滝つぼの縁の少し内（水面の板を滝つぼの板と重ねすぎない）
	NAGARE = {
		{ x = 361, z = 204, haba = 18 },
		{ x = 361, z = 250, haba = 16 },
		{ x = 340, z = 262, haba = 15 },
		{ x = 276, z = 262, haba = 15 },
		{ x = 252, z = 292, haba = 16 },
		{ x = 226, z = 340, haba = 15 },
		{ x = 206, z = 404, haba = 13 },
		{ x = 200, z = 494, haba = 12 },
	},
	-- 点の haba を省いた時の幅
	HABA = 14,
	-- 水の板の厚み・透明・反射と、滝つぼの透明・反射
	ATSUMI = 0.4,
	TOUMEI = 0.4,
	HANSHA = 0.02,
	TSUBO_TOUMEI = 0.3,
	TSUBO_HANSHA = 0.02,
	-- 水面の板の幅（どの区間も同じ。点の haba のいちばん広い所より広い。水面は岸より低いので、見える川の幅は地形の岸が
	-- 決め、はみ出した所は地形に隠れる。幅が同じなので、区間は四角 1 つと両端の直角三角形で組める）
	MIZU_HABA = 19,
	-- 滝つぼ（滝の西の面の前。水面の半径・深さ。地形の窪みは Iga3Chikei.NAKA の sawa が同じ値で掘る）
	TSUBO = { x = 358, z = 198, hankei = 8, fukasa = 3 },
	-- 岸の岩（流れの区間ごとに、左右交互に岸へ半分沈めて置く。曲がりの外の岸にも置く。通れる範囲の近くには置かない）
	KISHI_IWA = { TANE = 1216, KAZU = 1, OOKISA = { 2.6, 5.2 }, MAGARI = { 3.2, 6 } },
	-- 滝の岩場の輪郭を崩す岩（岩場の枠の u・高さ y・v・大きさ・向き。u は西の面の側が負）
	TAKI_IWA = {
		{ u = -11, y = 0, v = -8.5, sx = 7, sy = 10, sz = 6, yaw = 20, roll = 8 },
		{ u = -11, y = 0, v = 9, sx = 8, sy = 12, sz = 7, yaw = -15, pitch = 6 },
		{ u = -9.5, y = 18, v = -9.5, sx = 6, sy = 6, sz = 5, yaw = 35, pitch = 10 },
		{ u = -9.5, y = 20, v = 9.5, sx = 5, sy = 5, sz = 6, yaw = -25, roll = 12 },
	},
	-- 水面の上の面の高さ（歩く面 0 より少し下。岸より低く見せる。浅瀬を渡る人の足は水面の少し上に見える）。滝つぼの板は
	-- 0.01 下げて、重なりがちらつかないようにする
	MIZU_UE = -0.15,
	-- 浅瀬の岩（道の端）
	ISHI = {
		{ x = 289.5, z = 254 },
		{ x = 320.5, z = 254 },
		{ x = 289.5, z = 270 },
		{ x = 320.5, z = 270 },
	},
}

-- 櫓門の飾り: 鯱（棟の端からの距離）と、狭間（二階の体の真ん中からの位置・下の端の高さ）
Iga3Komono.KAZARI = {
	SHACHI_HASHI = 2.4,
	HAZAMA = { -27.3, -9.1, 9.1, 27.3 },
	HAZAMA_TAKASA = 30.9,
}

-- 内訳（場所 → 種類 → 数）。場所は、拠点 ID・Michi（道の端）・Soto（通れる範囲の外）
export type Uchiwake = { [string]: { [string]: number } }

-- 決め打ちの乱数（伊賀2 の城の表と同じ線形合同法）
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

type Saku = {
	ax: number,
	az: number,
	dx: number,
	dz: number,
	nx: number,
	nz: number,
	nagasa: number,
	-- 辺の上の位置（N・S の辺は x、E・W の辺は z）の小さい端と大きい端
	p0: number,
	p1: number,
}
-- 邪魔になる箱（x0, x1, z0, z1, y0, y1, 陣幕なら 1）
type Jama = { number }

-- 城の見た目の並び k（陣の飾りまで組んだ後）の後ろへ、小物を足す。sakeru は小物を置かない四角（サーバーが置く物の周り・
-- 足場・門へ進む兵器の通り道。5 つ目に高さを持つ箱は本陣から天守への見通しの帯で、その高さより低い物は置ける）。
-- 内訳を返す
function Iga3Komono.narabe(k: Kumi, sakeru: { { number } }): Uchiwake
	local uchiwake: Uchiwake = {}
	local function kazoeru(basho: string, shu: string)
		local t = uchiwake[basho]
		if not t then
			t = {}
			uchiwake[basho] = t
		end
		t[shu] = (t[shu] or 0) + 1
	end
	local sen = Mon.senOf(k.monList :: any)
	local hanX, hanZ = k.kosei.kukakuSizeX / 2, k.kosei.kukakuSizeZ / 2
	local honoo, akari = Iga3Komono.HONOO, Iga3Komono.AKARI

	------------------------------------------------------------------------------------------------------------
	-- 邪魔になる箱（今ある部品と、置いた小物）。升目で引く
	------------------------------------------------------------------------------------------------------------
	local MASU = 40
	local masu: { [number]: { Jama } } = {}
	local function jamaTasu(x0: number, x1: number, z0: number, z1: number, y0: number, y1: number, maku: boolean?)
		local jama: Jama = { x0, x1, z0, z1, y0, y1, if maku then 1 else 0 }
		local f = if maku then Iga3Komono.MAKU_AKI else 0
		for ix = math.floor((x0 - f) / MASU), math.floor((x1 + f) / MASU) do
			for iz = math.floor((z0 - f) / MASU), math.floor((z1 + f) / MASU) do
				local key = ix * 4096 + iz
				local list = masu[key]
				if not list then
					list = {}
					masu[key] = list
				end
				table.insert(list, jama)
			end
		end
	end
	-- 箱が、邪魔になる箱と重なるか。hikui は陣幕の前に置ける低い物（陣幕の前の空けを見ない）
	local function jamaAru(
		x0: number,
		x1: number,
		z0: number,
		z1: number,
		y0: number,
		y1: number,
		hikui: boolean?
	): boolean
		for ix = math.floor(x0 / MASU), math.floor(x1 / MASU) do
			for iz = math.floor(z0 / MASU), math.floor(z1 / MASU) do
				for _, j in masu[ix * 4096 + iz] or {} do
					local f = if j[7] == 1 and not hikui then Iga3Komono.MAKU_AKI else 0
					if
						x0 < j[2] + f
						and x1 > j[1] - f
						and z0 < j[4] + f
						and z1 > j[3] - f
						and y0 < j[6]
						and y1 > j[5]
					then
						return true
					end
				end
			end
		end
		return false
	end
	for _, buhin in k.list do
		local x0, x1, z0, z1 = Iga2ShinShiro.hakoOf(buhin)
		local y0, y1 = Iga2ShinShiro.takasaOf(buhin)
		local shurui = Iga2ShinShiro.shuruiOf(buhin.group)
		if y1 > Iga2ShinShiro.HIRATAI then
			jamaTasu(x0, x1, z0, z1, y0, y1, shurui == "Jin" and string.sub(buhin.name, 1, 4) == "Maku")
		elseif shurui == "Hori" then
			-- 堀の水（平たい）の上には、大きい物を置かない
			jamaTasu(x0, x1, z0, z1, 0, 3)
		end
	end
	-- 小物を置かない四角にかかるか。ue は物の上の端の高さ（nil は柵より低い物で、見通しの帯を見ない）
	local function sakeruKakaru(x0: number, x1: number, z0: number, z1: number, ue: number?): boolean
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
	-- 点が、道の帯・足場・通路の中（縁から yoyu 外まで）か
	local function shikakuNaka(x: number, z: number, michi: boolean, yoyu: number): boolean
		for _, shikaku in k.hani.shikaku do
			if (michi and shikaku.kind == "Michi") or shikaku.kind == "Ashiba" or shikaku.kind == "Tsuro" then
				local px, pz = x - shikaku.x, z - shikaku.z
				local u, v = px * shikaku.ux + pz * shikaku.uz, -px * shikaku.uz + pz * shikaku.ux
				if math.abs(u) < shikaku.hu + yoyu and math.abs(v) < shikaku.hv + yoyu then
					return true
				end
			end
		end
		return false
	end
	-- 四角が、門の口（幅と、線から aki）にかかるか
	local function monKakaru(x0: number, x1: number, z0: number, z1: number, yoko: number, aki: number): boolean
		for _, mon in k.monList do
			local han = mon.haba / 2 + yoko
			if x0 < mon.x + han and x1 > mon.x - han and z0 < mon.z + aki and z1 > mon.z - aki then
				return true
			end
		end
		return false
	end

	------------------------------------------------------------------------------------------------------------
	-- 柵の内の道具
	------------------------------------------------------------------------------------------------------------
	local function henOf(nx: number, nz: number): string
		if nz < -0.5 then
			return "N"
		elseif nz > 0.5 then
			return "S"
		end
		return if nx < 0 then "W" else "E"
	end
	-- 拠点ごと・辺ごとの柵の区間（門の線に沿う区間を除く）
	local sakuOf: { [string]: { [string]: { Saku } } } = {}
	for _, kabe in k.hani.kabe do
		local id = string.match(kabe.shikaku, "^Kyoten:(.+)$")
		if kabe.kind ~= "Saku" or not id then
			continue
		end
		local dx, dz = kabe.bx - kabe.ax, kabe.bz - kabe.az
		local nagasa = math.sqrt(dx * dx + dz * dz)
		if nagasa < 4 or (math.abs(dx) > 0.01 and math.abs(dz) > 0.01) then
			continue
		end
		local monChikai = false
		for _, item in sen do
			monChikai = monChikai or (math.abs(dz) < 0.01 and math.abs(kabe.az - item.z) < Iga3Komono.MON_AKI)
		end
		if monChikai then
			continue
		end
		local hen = henOf(kabe.nx, kabe.nz)
		local yoko = hen == "N" or hen == "S"
		local pa, pb = if yoko then kabe.ax else kabe.az, if yoko then kabe.bx else kabe.bz
		local henList = sakuOf[id]
		if not henList then
			henList = {}
			sakuOf[id] = henList
		end
		local list = henList[hen]
		if not list then
			list = {}
			henList[hen] = list
		end
		table.insert(list, {
			ax = kabe.ax,
			az = kabe.az,
			dx = dx / nagasa,
			dz = dz / nagasa,
			nx = kabe.nx,
			nz = kabe.nz,
			nagasa = nagasa,
			p0 = math.min(pa, pb),
			p1 = math.max(pa, pb),
		})
	end
	-- 辺の上の位置 p を真ん中に、柵の内の面から temae 離して、道具 dogu を置く。置けなければ false
	local function sakuOku(id: string, list: { Saku }, p: number, name: string, temae: number): boolean
		local dogu = DOGU[name]
		local han = dogu.haba / 2
		local saku: Saku? = nil
		for _, item in list do
			if p - han >= item.p0 + 0.5 and p + han <= item.p1 - 0.5 then
				saku = item
			end
		end
		if not saku or temae + dogu.oku > Iga3Komono.OKU + 1e-6 then
			return false
		end
		if dogu.hi and ((dogu.shu == "Toro" and akari <= 0) or (dogu.shu ~= "Toro" and honoo <= 0)) then
			return false
		end
		local yoko = math.abs(saku.dx) > 0.5
		local t = math.abs(p - (if yoko then saku.ax else saku.az))
		local function tenOf(tt: number, oku: number): (number, number)
			return saku.ax + saku.dx * tt - saku.nx * oku, saku.az + saku.dz * tt - saku.nz * oku
		end
		local ax, az = tenOf(t - han, temae)
		local bx, bz = tenOf(t + han, temae + dogu.oku)
		local x0, x1, z0, z1 = math.min(ax, bx), math.max(ax, bx), math.min(az, bz), math.max(az, bz)
		local hikui = dogu.takasa <= Iga3Komono.MAKU_MAE
		if
			sakeruKakaru(x0, x1, z0, z1, nil)
			or monKakaru(x0, x1, z0, z1, 0, 12)
			or jamaAru(x0, x1, z0, z1, 0, dogu.takasa, hikui)
		then
			return false
		end
		local n = math.max(1, math.ceil(dogu.haba))
		for index = 0, n do
			for _, oku in { temae, temae + dogu.oku } do
				local x, z = tenOf(t - han + dogu.haba * index / n, oku)
				if shikakuNaka(x, z, true, 0.3) or not MichiShoheki.contains(k.hani, x, z, 0) then
					return false
				end
			end
		end
		local cx, cz = tenOf(t, temae + dogu.oku / 2)
		-- 枠の u は区間の向き、v は拠点の内
		local w = D.wakuOf(k, `Dogu{id}`, cx, cz, math.deg(math.atan2(-saku.dz, saku.dx)))
		dogu.tsukuru(w, dogu.hi == true)
		if dogu.hi then
			if dogu.shu == "Toro" then
				akari -= 1
			else
				honoo -= 1
			end
		end
		jamaTasu(x0, x1, z0, z1, 0, dogu.takasa)
		kazoeru(id, dogu.shu)
		return true
	end
	for _, id in k.ids do
		local henList = sakuOf[id]
		if not henList then
			continue
		end
		-- 陣幕の前の物（位置を決めて置く）
		local naka = Iga3Komono.NAKA[id]
		local nakaList = if naka then henList[naka.hen] else nil
		if naka and nakaList then
			local p0, p1 = math.huge, -math.huge
			for _, saku in nakaList do
				p0, p1 = math.min(p0, saku.p0), math.max(p1, saku.p1)
			end
			for _, ichi in naka.ichi do
				sakuOku(id, nakaList, (p0 + p1) / 2 + ichi, naka.dogu, naka.temae)
			end
		end
		local narabi = Iga3Komono.JIN[id]
		for _, hen in { "N", "E", "S", "W" } do
			local list = henList[hen]
			local names = if narabi then narabi[hen] else nil
			if not list or not names then
				continue
			end
			local p0, p1 = math.huge, -math.huge
			for _, saku in list do
				p0, p1 = math.min(p0, saku.p0), math.max(p1, saku.p1)
			end
			-- 両端から交互に、角から真ん中へ詰める
			local lo, hi = p0 + Iga3Komono.KADO, p1 - Iga3Komono.KADO
			for index, name in names do
				local dogu = DOGU[name]
				local han = dogu.haba / 2
				if index % 2 == 1 then
					local p = lo + han
					while p + han <= hi do
						if sakuOku(id, list, p, name, Iga3Komono.TEMAE) then
							lo = p + han + Iga3Komono.AIDA
							break
						end
						p += 0.5
					end
				else
					local p = hi - han
					while p - han >= lo do
						if sakuOku(id, list, p, name, Iga3Komono.TEMAE) then
							hi = p - han - Iga3Komono.AIDA
							break
						end
						p -= 0.5
					end
				end
			end
		end
	end

	------------------------------------------------------------------------------------------------------------
	-- 道の端の道具
	------------------------------------------------------------------------------------------------------------
	local M = Iga3Komono.MICHI
	-- 枠（原点 (cx, cz)、手前 +v が (vx, vz) を向く）の四角 haba × oku を、道の端に置けるか（ue は上の端の高さ）
	local function michiOkeru(
		cx: number,
		cz: number,
		vx: number,
		vz: number,
		haba: number,
		oku: number,
		ue: number
	): (boolean, number, number, number, number)
		local yaw = math.deg(math.atan2(vx, vz))
		local x0, x1, z0, z1 = D.sotoHako(cx, cz, haba, oku, yaw)
		if sakeruKakaru(x0, x1, z0, z1, ue) or monKakaru(x0, x1, z0, z1, 4, M.MON_AKI) then
			return false, x0, x1, z0, z1
		end
		for _, id in k.ids do
			local item = k.kosei.kyoten[id]
			local hx, hz = item.sizeX / 2 + M.KYOTEN_AKI, item.sizeZ / 2 + M.KYOTEN_AKI
			if x0 < item.x + hx and x1 > item.x - hx and z0 < item.z + hz and z1 > item.z - hz then
				return false, x0, x1, z0, z1
			end
		end
		-- 外接の箱のどこも、道の中心線から NAKA 以上（検査は部品の外接の箱で測る）
		local nx, nz = math.max(1, math.ceil((x1 - x0) / 2)), math.max(1, math.ceil((z1 - z0) / 2))
		for ix = 0, nx do
			for iz = 0, nz do
				local x, z = x0 + (x1 - x0) * ix / nx, z0 + (z1 - z0) * iz / nz
				if D.senKyori(k, x, z) < M.NAKA or shikakuNaka(x, z, false, 0.3) then
					return false, x0, x1, z0, z1
				end
			end
		end
		-- 向きのある四角の角と真ん中が、通れる範囲の中（岩壁に埋まらない）
		local ux, uz = vz, -vx
		for _, ten in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 }, { 0, 0 }, { 0, -1 } } do
			local x = cx + ux * ten[1] * haba / 2 + vx * ten[2] * oku / 2
			local z = cz + uz * ten[1] * haba / 2 + vz * ten[2] * oku / 2
			if not MichiShoheki.contains(k.hani, x, z, M.FUCHI) then
				return false, x0, x1, z0, z1
			end
		end
		if jamaAru(x0, x1, z0, z1, 0, ue) then
			return false, x0, x1, z0, z1
		end
		return true, x0, x1, z0, z1
	end
	local function michiOku(
		group: string,
		x: number,
		z: number,
		dx: number,
		dz: number,
		gawa: number,
		name: string
	): boolean
		local dogu = DOGU[name]
		-- 道の外への向き（進む向きの左が gawa 1）と、枠の手前（道の中心の側）
		local nx, nz = -dz * gawa, dx * gawa
		local cx, cz = x + nx * M.HANARE, z + nz * M.HANARE
		local ok, x0, x1, z0, z1 = michiOkeru(cx, cz, -nx, -nz, dogu.haba, dogu.oku, dogu.takasa)
		if not ok then
			return false
		end
		dogu.tsukuru(D.wakuOf(k, group, cx, cz, math.deg(math.atan2(-nx, -nz))), false)
		jamaTasu(x0, x1, z0, z1, 0, dogu.takasa)
		kazoeru("Michi", dogu.shu)
		return true
	end
	local sotoZ = if #sen > 0 then sen[#sen].z else -math.huge
	local banme: { [string]: number } = { Soto = 0, Naka = 0 }
	local michiBango = 0
	for _, suji in k.suji do
		local ayumi = D.ayumu(suji.ten, 1)
		local tsugi = M.KANKAKU / 2
		local index = 1
		while index <= #ayumi do
			if index < tsugi then
				index += 1
				continue
			end
			local oita = false
			-- その場で置けなければ、3 ずつ先へ 4 回まで、左右を替えながら試す
			for zure = 0, 4 do
				local s = ayumi[index + zure * 3]
				if not s then
					break
				end
				local doko = if s.z > sotoZ then "Soto" else "Naka"
				local jun = if doko == "Soto" then Iga3Komono.MICHI_SOTO else Iga3Komono.MICHI_NAKA
				local name = jun[banme[doko] % #jun + 1]
				for _, gawa in if (banme.Soto + banme.Naka) % 2 == 0 then { 1, -1 } else { -1, 1 } do
					if michiOku(`DoguMichi{michiBango + 1}`, s.x, s.z, s.dx, s.dz, gawa, name) then
						michiBango += 1
						banme[doko] += 1
						oita = true
						index += zure * 3
						break
					end
				end
				if oita then
					break
				end
			end
			tsugi = index + (if oita then M.KANKAKU else M.KANKAKU / 2)
			index += 1
		end
	end

	------------------------------------------------------------------------------------------------------------
	-- 通れる範囲の外の大きい物
	------------------------------------------------------------------------------------------------------------
	-- 向きのある四角（中心 (x, z)、yaw、枠の u の幅 su・v の幅 sv、上の端 ue）を、通れる範囲の外に置けるか。
	-- 置けたら邪魔になる箱に足す
	local function sotoOkeru(
		x: number,
		z: number,
		su: number,
		sv: number,
		yaw: number,
		ue: number,
		jamaUe: number?
	): boolean
		local x0, x1, z0, z1 = D.sotoHako(x, z, su, sv, yaw)
		local aki = Iga3Komono.SOTO_AKI
		if x0 < -hanX + aki or x1 > hanX - aki or z0 < -hanZ + aki or z1 > hanZ - aki then
			return false
		end
		for _, item in sen do
			if z0 < item.z + Iga3Komono.MON_SEN_AKI and z1 > item.z - Iga3Komono.MON_SEN_AKI then
				return false
			end
		end
		if sakeruKakaru(x0, x1, z0, z1, ue) or jamaAru(x0, x1, z0, z1, 0, ue) then
			return false
		end
		local rad = math.rad(yaw)
		local c, s = math.cos(rad), math.sin(rad)
		local nu, nv = math.max(1, math.ceil(su / 2.5)), math.max(1, math.ceil(sv / 2.5))
		for i = 0, nu do
			for j = 0, nv do
				local u, v = su * (i / nu - 0.5), sv * (j / nv - 0.5)
				if D.tsuroKyori(k, x + u * c + v * s, z - u * s + v * c) < D.OOKII_YOYU then
					return false
				end
			end
		end
		jamaTasu(x0, x1, z0, z1, 0, jamaUe or ue)
		return true
	end

	-- 建物
	for _, ie in Iga3Komono.IE do
		if ie.shu == "Monomi" then
			local takasa = ie.takasa or 22
			local haba = Iga3Komono.MONOMI_HABA
			if sotoOkeru(ie.x, ie.z, haba, haba, ie.yaw, takasa + 10.2) then
				local w = D.wakuOf(k, `Monomi{D.bangoOf(k, "Monomi")}`, ie.x, ie.z, ie.yaw)
				D.monomi(w, takasa, false, "Dogu", false)
				kazoeru("Soto", "Monomi")
			end
		else
			local soto = D.IE_SOTO[ie.shu]
			if sotoOkeru(ie.x, ie.z, soto[1], soto[2], ie.yaw, 29) then
				local w = D.wakuOf(k, `{ie.shu}{D.bangoOf(k, ie.shu)}`, ie.x, ie.z, ie.yaw)
				if ie.shu == "Yashiki" then
					D.yashiki(w, false, false, false)
				elseif ie.shu == "Nagaya" then
					D.nagaya(w, false, false, false)
				else
					D.kura(w, false, false, false)
				end
				kazoeru("Soto", ie.shu)
			end
		end
	end

	-- 東の沢: 岩場と滝、流れ、浅瀬の岩
	local S = Iga3Komono.SAWA
	local iwaba = S.IWABA
	if sotoOkeru(iwaba.x, iwaba.z, iwaba.sizeX, iwaba.sizeZ, 0, iwaba.takasa) then
		local w = D.wakuOf(k, "Sawa", iwaba.x, iwaba.z, 0)
		local hx, hz, t = iwaba.sizeX / 2, iwaba.sizeZ / 2, iwaba.takasa
		-- 岩の重なり（西の面が切り立つ。真ん中が高く、南北へ段と斜面で下がる。上は苔）
		D.hako(w, "Iwaba", 1, 0, 0, iwaba.sizeX - 2, t * 0.78, iwaba.sizeZ * 0.46, IWA_A, "Slate")
		D.hako(
			w,
			"Iwaba",
			-1.5,
			0,
			-hz * 0.52,
			iwaba.sizeX - 5,
			t * 0.58,
			iwaba.sizeZ * 0.34,
			IWA_B,
			"Slate",
			{ yaw = 6 }
		)
		D.hako(
			w,
			"Iwaba",
			-1,
			0,
			hz * 0.54,
			iwaba.sizeX - 4,
			t * 0.66,
			iwaba.sizeZ * 0.32,
			IWA_B,
			"Slate",
			{ yaw = -5 }
		)
		D.hako(w, "Iwaba", 2, t * 0.78, 1, iwaba.sizeX * 0.62, t * 0.22, iwaba.sizeZ * 0.24, IWA_KOKE, "Slate", {
			shape = "Wedge",
			yaw = 180,
		})
		D.hako(w, "Iwaba", 2, t * 0.78, -4, iwaba.sizeX * 0.5, t * 0.14, iwaba.sizeZ * 0.16, IWA_B, "Slate", {
			shape = "Wedge",
		})
		D.hako(w, "Iwaba", -1, t * 0.58, -hz * 0.6, iwaba.sizeX * 0.7, t * 0.12, iwaba.sizeZ * 0.2, IWA_KOKE, "Slate", {
			shape = "Wedge",
		})
		D.hako(w, "Iwaba", -1, t * 0.66, hz * 0.6, iwaba.sizeX * 0.7, t * 0.1, iwaba.sizeZ * 0.2, IWA_KOKE, "Slate", {
			shape = "Wedge",
			yaw = 180,
		})
		D.hako(w, "Iwaba", hx - 4, 0, hz - 5, 7, t * 0.36, 8, IWA_A, "Slate", { yaw = 15 })
		D.hako(w, "Iwaba", hx - 4, 0, -hz + 5, 7, t * 0.3, 8, IWA_A, "Slate", { yaw = -12 })
		-- 滝（西の面を落ちる水と、落ち口・滝つぼの白い泡）
		local taki = t * 0.78
		D.hako(w, "Taki", -hx + 0.75, 0.2, 0, 0.5, taki - 0.2, S.TAKI_HABA, TAKI, "Glass", { transparency = 0.35 })
		D.hako(w, "TakiAwa", -hx + 1.6, taki - 0.3, 0, 2.6, 0.6, S.TAKI_HABA + 0.6, AWA, "SmoothPlastic", {
			transparency = 0.1,
		})
		-- 滝つぼの白い泡（平たい円い板を、落ちる所から流れの側へずらして重ねる。外ほど薄い）
		for index, awa in { { -3, 0, 9, 0.45 }, { -6, 1.2, 6.5, 0.62 } } do
			D.hako(
				w,
				"TakiAwa",
				-hx + awa[1],
				-- 枠の高さは部品の下の端で数えるが、立てた円い板は立てる前の大きさ（直径）の半分を足されるので引く
				S.MIZU_UE - 0.06 + 0.02 * index - awa[3] / 2,
				awa[2],
				0.2,
				awa[3],
				awa[3],
				AWA,
				"SmoothPlastic",
				{
					shape = "Cylinder",
					roll = 90,
					transparency = awa[4],
				}
			)
		end
		-- 岩場の輪郭を崩す岩（滝の左右と、段の上）
		for index, iwa in S.TAKI_IWA do
			D.hako(
				w,
				"Iwaba",
				-hx + iwa.u + 11,
				iwa.y,
				iwa.v,
				iwa.sx,
				iwa.sy,
				iwa.sz,
				if index % 3 == 0 then IWA_KOKE elseif index % 2 == 0 then IWA_A else IWA_B,
				"Slate",
				{ yaw = iwa.yaw, pitch = iwa.pitch, roll = iwa.roll }
			)
		end
		kazoeru("Soto", "Iwaba")
	end
	-- 滝つぼ（平たい円い水の板。流れの板より上の面を少し下げて、重なりをちらつかせない）
	local tsubo = S.TSUBO
	D.oku(
		k,
		"Sawa",
		"Tsubo",
		tsubo.x,
		S.MIZU_UE - 0.010 - S.ATSUMI / 2,
		tsubo.z,
		S.ATSUMI,
		tsubo.hankei * 2,
		tsubo.hankei * 2,
		TSUBO_MIZU,
		"SmoothPlastic",
		{ shape = "Cylinder", roll = 90, transparency = S.TSUBO_TOUMEI, reflectance = S.TSUBO_HANSHA }
	)
	-- 流れ（地形の谷に沈めた平たい水の面。川底の砂を透かす）。区間ごとに、曲がりの継ぎ目の線（前後の区間の二等分の向き）で
	-- 切った台形にし、四角 1 つと両端の直角三角形（くさび形の部品）で組む。隣の区間と重ならない（半透明が重なって濃い斑に
	-- ならない）
	local mizu = { transparency = S.TOUMEI, reflectance = S.HANSHA }
	local nagareTen = S.NAGARE
	local hidariTen: { { number } } = {}
	local migiTen: { { number } } = {}
	local hw = S.MIZU_HABA / 2
	-- 区間の左手の向き（進む向きを 90 度回した向き）
	local function hidariOf(a: any, b: any): (number, number)
		local dx, dz = b.x - a.x, b.z - a.z
		local nagasa = math.sqrt(dx * dx + dz * dz)
		return -dz / nagasa, dx / nagasa
	end
	for index, p in nagareTen do
		local nx, nz, bai = 0, 0, 1
		if index == 1 then
			nx, nz = hidariOf(p, nagareTen[2])
		elseif index == #nagareTen then
			nx, nz = hidariOf(nagareTen[index - 1], p)
		else
			local ax, az = hidariOf(nagareTen[index - 1], p)
			local bx, bz = hidariOf(p, nagareTen[index + 1])
			local mx, mz = ax + bx, az + bz
			local m = math.sqrt(mx * mx + mz * mz)
			nx, nz = mx / m, mz / m
			bai = 1 / (nx * ax + nz * az)
		end
		hidariTen[index] = { p.x + nx * hw * bai, p.z + nz * hw * bai }
		migiTen[index] = { p.x - nx * hw * bai, p.z - nz * hw * bai }
	end
	-- 直角三角形 1 つ（直角の点 f、辺の先 p と r）をくさび形の部品 1 つで置く。くさびの厚みの向き（ローカルの X）を上へ
	-- 向け（roll ±90）、ローカルの -Z を f → p、+Y を f → r に合わせる
	local function chokkaku(f: { number }, p: { number }, r: { number })
		local zx, zz = f[1] - p[1], f[2] - p[2]
		local d = math.sqrt(zx * zx + zz * zz)
		local yx, yz = r[1] - f[1], r[2] - f[2]
		local h = math.sqrt(yx * yx + yz * yz)
		if d < 0.05 or h < 0.05 then
			return
		end
		local yaw = math.atan2(zx / d, zz / d)
		-- roll 90 なら +Y は (-cos yaw, sin yaw)、roll -90 なら逆
		local roll = if (yx / h) * -math.cos(yaw) + (yz / h) * math.sin(yaw) > 0 then 90 else -90
		D.oku(
			k,
			"Sawa",
			"Nagare",
			(p[1] + r[1]) / 2,
			S.MIZU_UE - S.ATSUMI / 2,
			(p[2] + r[2]) / 2,
			S.ATSUMI,
			h,
			d,
			SAWA_MIZU,
			"SmoothPlastic",
			{
				shape = "Wedge",
				yaw = math.deg(yaw),
				roll = roll,
				transparency = mizu.transparency,
				reflectance = mizu.reflectance,
			}
		)
	end
	for index = 1, #nagareTen - 1 do
		local a, b = nagareTen[index], nagareTen[index + 1]
		local ux, uz = b.x - a.x, b.z - a.z
		local nagasa = math.sqrt(ux * ux + uz * uz)
		ux, uz = ux / nagasa, uz / nagasa
		local nx, nz = -uz, ux
		-- 区間に沿った位置（a から）と、左右の縁の点
		local function sOf(t: { number }): number
			return (t[1] - a.x) * ux + (t[2] - a.z) * uz
		end
		local function heri(s0: number, hidari: boolean): { number }
			local h = if hidari then hw else -hw
			return { a.x + ux * s0 + nx * h, a.z + uz * s0 + nz * h }
		end
		local l0, r0, l1, r1 = hidariTen[index], migiTen[index], hidariTen[index + 1], migiTen[index + 1]
		local sl0, sr0, sl1, sr1 = sOf(l0), sOf(r0), sOf(l1), sOf(r1)
		local s0, s1 = math.max(sl0, sr0), math.min(sl1, sr1)
		-- 真ん中の四角
		D.oku(
			k,
			"Sawa",
			"Nagare",
			a.x + ux * (s0 + s1) / 2,
			S.MIZU_UE - S.ATSUMI / 2,
			a.z + uz * (s0 + s1) / 2,
			s1 - s0,
			S.ATSUMI,
			S.MIZU_HABA,
			SAWA_MIZU,
			"SmoothPlastic",
			{
				yaw = math.deg(math.atan2(-uz, ux)),
				transparency = mizu.transparency,
				reflectance = mizu.reflectance,
			}
		)
		-- 始まりと終わりの斜めの切り口の三角（直角は、遠い方の角から区間に直角に引いた線が反対の縁と交わる点）
		if math.abs(sl0 - sr0) > 0.05 then
			if sl0 > sr0 then
				chokkaku(heri(sl0, false), r0, l0)
			else
				chokkaku(heri(sr0, true), l0, r0)
			end
		end
		if math.abs(sl1 - sr1) > 0.05 then
			if sl1 < sr1 then
				chokkaku(heri(sl1, false), r1, l1)
			else
				chokkaku(heri(sr1, true), l1, r1)
			end
		end
		local dx, dz = b.x - a.x, b.z - a.z
		local haba = math.max(a.haba or S.HABA, b.haba or S.HABA)
		local x0, x1 = math.min(a.x, b.x) - haba / 2, math.max(a.x, b.x) + haba / 2
		local z0, z1 = math.min(a.z, b.z) - haba / 2, math.max(a.z, b.z) + haba / 2
		if math.abs(dx) < 0.01 or math.abs(dz) < 0.01 then
			-- 軸に沿う区間の上には、後から竹を置かない
			jamaTasu(x0, x1, z0, z1, 0, 3)
		end
	end
	kazoeru("Soto", "Nagare")
	-- 岸の岩（区間ごとに KAZU 個、左右交互に岸へ半分沈める。苔の岩を混ぜる）
	local kiRand = ransu(S.KISHI_IWA.TANE)
	local hidari = true
	for index = 1, #S.NAGARE - 1 do
		local a, b = S.NAGARE[index], S.NAGARE[index + 1]
		local dx, dz = b.x - a.x, b.z - a.z
		local nagasa = math.sqrt(dx * dx + dz * dz)
		local ux, uz = dx / nagasa, dz / nagasa
		for n = 1, S.KISHI_IWA.KAZU do
			local t = (n - 0.5 + (kiRand() - 0.5) * 0.5) / S.KISHI_IWA.KAZU
			local hou = if hidari then 1 else -1
			hidari = not hidari
			local lo, hi = S.KISHI_IWA.OOKISA[1], S.KISHI_IWA.OOKISA[2]
			local ookisa = lo + (hi - lo) * kiRand()
			local haba = (a.haba or S.HABA) + ((b.haba or S.HABA) - (a.haba or S.HABA)) * t
			local yoko = haba / 2 + ookisa * 0.15
			local x = a.x + dx * t - uz * hou * yoko
			local z = a.z + dz * t + ux * hou * yoko
			local yaw = kiRand() * 360
			local sx, sz = ookisa * (0.9 + kiRand() * 0.5), ookisa * (0.7 + kiRand() * 0.4)
			local sy = ookisa * (0.55 + kiRand() * 0.3)
			if sotoOkeru(x, z, sx, sz, yaw, sy) then
				local iro = if kiRand() < 0.35 then IWA_KOKE elseif kiRand() < 0.5 then IWA_A else IWA_B
				D.oku(k, "Sawa", "KishiIwa", x, sy * 0.3, z, sx, sy, sz, iro, "Slate", {
					yaw = yaw,
					pitch = (kiRand() - 0.5) * 16,
					roll = (kiRand() - 0.5) * 16,
				})
				kazoeru("Soto", "KishiIwa")
			end
		end
	end
	-- 曲がりの外の岸の岩（流れが当たる側。大きめ）
	for index = 2, #S.NAGARE - 1 do
		local a, p, b = S.NAGARE[index - 1], S.NAGARE[index], S.NAGARE[index + 1]
		-- 曲がる向き（外積が正なら左へ曲がるので、外は右 = 右手の点の側）
		local kosa = (p.x - a.x) * (b.z - p.z) - (p.z - a.z) * (b.x - p.x)
		local soto = if kosa > 0 then migiTen[index] else hidariTen[index]
		local vx, vz = soto[1] - p.x, soto[2] - p.z
		local v = math.sqrt(vx * vx + vz * vz)
		local lo, hi = S.KISHI_IWA.MAGARI[1], S.KISHI_IWA.MAGARI[2]
		local ookisa = lo + (hi - lo) * kiRand()
		local x, z = soto[1] + vx / v * ookisa * 0.25, soto[2] + vz / v * ookisa * 0.25
		local yaw = kiRand() * 360
		local sx, sz = ookisa * (0.9 + kiRand() * 0.4), ookisa * (0.7 + kiRand() * 0.3)
		local sy = ookisa * (0.6 + kiRand() * 0.3)
		if sotoOkeru(x, z, sx, sz, yaw, sy) then
			D.oku(
				k,
				"Sawa",
				"KishiIwa",
				x,
				sy * 0.3,
				z,
				sx,
				sy,
				sz,
				if index % 2 == 0 then IWA_KOKE else IWA_A,
				"Slate",
				{
					yaw = yaw,
					pitch = (kiRand() - 0.5) * 14,
					roll = (kiRand() - 0.5) * 14,
				}
			)
			kazoeru("Soto", "KishiIwa")
		end
	end
	-- 浅瀬の岩（道の端。岩の面は道の中心を向く）
	for _, ishi in S.ISHI do
		local dogu = DOGU.Iwa
		-- いちばん近い道の中心線の側を手前にする
		local best, vx, vz = math.huge, 0, 1
		for _, s in k.sen do
			local dx, dz = s.bx - s.ax, s.bz - s.az
			local nagasa2 = dx * dx + dz * dz
			local t = if nagasa2 > 0
				then math.clamp(((ishi.x - s.ax) * dx + (ishi.z - s.az) * dz) / nagasa2, 0, 1)
				else 0
			local px, pz = s.ax + dx * t - ishi.x, s.az + dz * t - ishi.z
			local kyori = math.sqrt(px * px + pz * pz)
			if kyori < best and kyori > 1e-6 then
				best, vx, vz = kyori, px / kyori, pz / kyori
			end
		end
		local ok, x0, x1, z0, z1 = michiOkeru(ishi.x, ishi.z, vx, vz, dogu.haba, dogu.oku, dogu.takasa)
		if ok then
			dogu.tsukuru(D.wakuOf(k, "SawaIshi", ishi.x, ishi.z, math.deg(math.atan2(vx, vz))), false)
			jamaTasu(x0, x1, z0, z1, 0, dogu.takasa)
			kazoeru("Michi", "SawaIshi")
		end
	end

	-- 西の竹林の竹
	local T = Iga3Komono.TAKE
	local rand = ransu(T.TANE)
	local takeBango = 0
	for _, yabu in Iga3Komono.YABU do
		local kabu = 0
		for _ = 1, T.TAMESHI do
			if kabu >= yabu.kabu then
				break
			end
			local kx = yabu.x0 + rand() * (yabu.x1 - yabu.x0)
			local kz = yabu.z0 + rand() * (yabu.z1 - yabu.z0)
			local hon = 0
			local group = `Take{takeBango + 1}`
			for _ = 1, T.HON * 3 do
				if hon >= T.HON then
					break
				end
				local kaku, kyori = rand() * math.pi * 2, rand() * T.HIROGARI
				local x, z = kx + math.cos(kaku) * kyori, kz + math.sin(kaku) * kyori
				local takasa = T.TAKASA[1] + rand() * (T.TAKASA[2] - T.TAKASA[1])
				local muki, katamuki = rand() * math.pi * 2, takasa * (0.04 + rand() * 0.07)
				local iro = 1 + math.floor(rand() * #KAN)
				local lu, lv = math.cos(muki) * katamuki, math.sin(muki) * katamuki
				-- 葉の広がり（傾いた先まで）が、松・建物・岩場と重ならない。竹どうしの葉は重なってよいので、邪魔になる箱へは
				-- 根もとの低い所だけを足す
				local ha = takasa * 0.12
				local hx0, hx1 = math.min(0, lu * 1.4) - ha, math.max(0, lu * 1.4) + ha
				local hz0, hz1 = math.min(0, lv * 1.4) - ha, math.max(0, lv * 1.4) + ha
				if
					x < yabu.x0
					or x > yabu.x1
					or z < yabu.z0
					or z > yabu.z1
					or jamaAru(x + hx0, x + hx1, z + hz0, z + hz1, takasa * 0.6, takasa * 1.1)
					or not sotoOkeru(x, z, T.NEMOTO, T.NEMOTO, 0, takasa, T.NEMOTO_TAKASA)
				then
					continue
				end
				hon += 1
				local w = D.wakuOf(k, group, x, z, 0)
				bo(
					w,
					"Kan",
					0,
					0,
					0,
					lu,
					takasa * 0.97,
					lv,
					0.8 + takasa * 0.008,
					KAN[iro],
					"SmoothPlastic",
					"Cylinder"
				)
				-- 葉（稈の上の方に、小さな茂みを左右へ振って重ねる。先ほど小さく、傾いた側へ垂れる）
				local yx, yz = -math.sin(muki), math.cos(muki)
				for ban, ha2 in T.HA do
					local yoko = (if ban % 2 == 0 then 1 else -1) * takasa * ha2[4]
					D.tama(
						w,
						"Ha",
						lu * ha2[3] + yx * yoko,
						takasa * ha2[1],
						lv * ha2[3] + yz * yoko,
						takasa * ha2[2],
						SASA[(iro + ban) % #SASA + 1],
						"LeafyGrass"
					)
				end
			end
			if hon > 0 then
				kabu += 1
				takeBango += 1
				uchiwake.Soto = uchiwake.Soto or {}
				uchiwake.Soto.Take = (uchiwake.Soto.Take or 0) + hon
			end
		end
	end

	------------------------------------------------------------------------------------------------------------
	-- 曲輪の口の木戸
	------------------------------------------------------------------------------------------------------------
	local kidoAru: { [string]: boolean } = {}
	for _, id in Iga3Komono.KIDO do
		kidoAru[id] = true
	end
	-- 柱は道の端から 2.5 内（伊賀2 の木戸と同じ）
	local KIDO_HAN = Config.MichiShoheki.MichiHaba / 2 - 2.5
	local kabeUe = Iga2ShinShiro.KABE_TAKASA
	local kidoIchi: { { number } } = {}
	for _, suji in k.suji do
		for hashi = 1, 2 do
			local id = if hashi == 1 then suji.a else suji.b
			local item = k.kosei.kyoten[id]
			if not kidoAru[id] or not item then
				continue
			end
			local ten = table.clone(suji.ten)
			if hashi == 2 then
				for index = 1, #ten // 2 do
					ten[index], ten[#ten + 1 - index] = ten[#ten + 1 - index], ten[index]
				end
			end
			local deta: number? = nil
			for banme2, s in D.ayumu(ten, 0.5) do
				-- 柵の線（範囲の縁から 2 外）を出た所から、道に沿って 10 まで
				if
					not deta
					and (math.abs(s.x - item.x) >= item.sizeX / 2 + 2 or math.abs(s.z - item.z) >= item.sizeZ / 2 + 2)
				then
					deta = banme2
				end
				if not deta then
					continue
				end
				if banme2 - deta > 20 then
					break
				end
				local yaw = math.deg(math.atan2(-s.dx, -s.dz))
				local ok = true
				for _, ichi in kidoIchi do
					ok = ok and math.sqrt((ichi[1] - s.x) ^ 2 + (ichi[2] - s.z) ^ 2) >= Iga3Komono.KIDO_AIDA
				end
				if not ok then
					-- 近くに木戸がある口には立てない（先へずらして立てることもしない）
					break
				end
				-- 柱（根巻きの直径 2.8）は、道の端の通れる範囲の中で、中心線から NAKA 以上。ほかの部品と重ならない
				for _, muki in { -1, 1 } do
					local px, pz = s.x - s.dz * muki * KIDO_HAN, s.z + s.dx * muki * KIDO_HAN
					ok = ok
						and D.senKyori(k, px, pz) >= M.NAKA + 1.4
						and MichiShoheki.contains(k.hani, px, pz, 1.5)
						and not sakeruKakaru(px - 1.4, px + 1.4, pz - 1.4, pz + 1.4, kabeUe + 3.7)
						and not jamaAru(px - 1.4, px + 1.4, pz - 1.4, pz + 1.4, 0, kabeUe + 2.2)
				end
				-- 笠木と貫（道の上を渡る。扉の高さより上）は、どの拠点の範囲にもかからず、ほかの部品と重ならない
				local x0, x1, z0, z1 = D.sotoHako(s.x, s.z, KIDO_HAN * 2 + 6, 2.4, yaw)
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
				ok = ok
					and not sakeruKakaru(x0, x1, z0, z1, kabeUe + 3.7)
					and not monKakaru(x0, x1, z0, z1, 20, 30)
					and not jamaAru(x0, x1, z0, z1, kabeUe + 0.3, kabeUe + 3.7)
				if ok then
					local group = `Kiguchi{D.bangoOf(k, "Kiguchi")}`
					D.kido(D.wakuOf(k, group, s.x, s.z, yaw), KIDO_HAN)
					for _, muki in { -1, 1 } do
						local px, pz = s.x - s.dz * muki * KIDO_HAN, s.z + s.dx * muki * KIDO_HAN
						jamaTasu(px - 1.4, px + 1.4, pz - 1.4, pz + 1.4, 0, kabeUe + 2.2)
					end
					jamaTasu(x0, x1, z0, z1, kabeUe + 0.3, kabeUe + 3.7)
					table.insert(kidoIchi, { s.x, s.z })
					kazoeru(id, "Kido")
					break
				end
			end
		end
	end

	------------------------------------------------------------------------------------------------------------
	-- 櫓門の鯱と狭間
	------------------------------------------------------------------------------------------------------------
	local Z = Iga3Komono.KAZARI
	for _, mon in k.monList do
		local mune: Iga2ShinShiro.Buhin? = nil
		local karada: Iga2ShinShiro.Buhin? = nil
		for _, buhin in k.list do
			if buhin.group == `Yaguramon{mon.id}` then
				if buhin.name == "YaneMune" then
					mune = buhin
				elseif buhin.name == "Yagura" then
					karada = buhin
				end
			end
		end
		if not mune or not karada then
			continue
		end
		local group = `Kazari{mon.id}`
		local w = D.wakuOf(k, group, mune.x, mune.z, mune.yaw)
		local ue = mune.y + mune.sy / 2
		-- 鯱（棟の両端。尾を上げて向かい合う）
		for _, muki in { -1, 1 } do
			local u = muki * (mune.sx / 2 - Z.SHACHI_HASHI)
			D.hako(w, "Shachi", u, ue - 0.2, 0, 1.3, 2.8, 1.9, IRO.KIN, "Metal", { roll = muki * 16 })
			D.hako(w, "ShachiO", u + muki * 0.5, ue + 2.3, 0, 0.7, 1.6, 1.5, IRO.KIN, "Metal", { roll = muki * -32 })
		end
		-- 狭間（二階の体の南北の面。窓の間に、四角と縦長を交互に）
		local kw = D.wakuOf(k, group, karada.x, karada.z, karada.yaw)
		for _, men in { -1, 1 } do
			for index, u in Z.HAZAMA do
				local tate = index % 2 == 0
				D.hako(
					kw,
					"Hazama",
					u,
					Z.HAZAMA_TAKASA,
					men * (karada.sz / 2 + 0.05),
					if tate then 0.7 else 1,
					if tate then 1.7 else 1,
					0.3,
					IRO.MADO,
					"SmoothPlastic"
				)
			end
		end
		kazoeru("Soto", "Shachi")
	end

	return uchiwake
end

return Iga3Komono
