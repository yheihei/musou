--!strict
-- 伊賀1 の拠点の陣の見た目の表（本人 2026-12-15「伊賀1 を伊賀4 ぐらいのクオリティのマップにしてほしい。見た目の話」）。
-- 陣の作り（陣幕・幟・建物・木戸・道具・木の柵）は伊賀4 と同じ共通の口（Iga4Jin.jinBuhinOf）で組み、ここは伊賀1 の拠点ごとの
-- 並びだけを持つ。Roblox に依存しない。置くのは道具 tools/place/iga1_keshiki.luau（プレースの Workspace.Stages.Iga1.Keshiki.Jin）。
--
-- - 道の障壁の壁は伊賀1 では見せない（Stages.luau の michiShohekiKakusu）。拠点の縁は、ここで置く木の柵・陣幕・建物が見せる
--   （柵は拠点の柵の線の残りすべてに立てる。行の saku）
-- - 地面は平ら（高さ 0）。建物と柵に当たりは付けない（当たりは道の障壁の見えない壁と、蔵・仮の柵の今までの当たりのまま）
-- - 拠点の布は、出撃している間、サーバーが今の所属の軍の色と紋に替える（本陣の布はクランの色と紋で替えない）

local Iga4Jin = require("./Iga4Jin")

local Iga1Jin = {}

Iga1Jin.VERSION = "2026-12-15.1"
Iga1Jin.FOLDER = "Jin"
Iga1Jin.MARK = "Iga1Jin"
-- 組み立て（Iga2ShinShiroKumitate.kumu）へ渡す表の欄。伊賀4 の陣と同じ
Iga1Jin.HIRATAI = Iga4Jin.HIRATAI
Iga1Jin.takasaOf = Iga4Jin.takasaOf

-- 炎（篝火）と明かりの数の上限。夜明け前の暗い時刻なので、拠点 1 つに炎 2 つまで
Iga1Jin.HONOO_MAX = 16
Iga1Jin.AKARI_MAX = 24

-- 柵の線の残りすべてに木の柵を立てる長さ（線の長さより大きい値）
local SAKU_ZENBU = 600

-- 拠点ごとの並び（拠点 ID → 行。欄は Iga4Jin.Gyo）。南の伊賀の里の入口から、北の峠の風魔の本陣へ登る
Iga1Jin.JIN = {
	-- 伊賀の本陣（伊賀の紺の陣幕と大幟、幕舎と物見櫓）
	IgaHonjin = {
		honjin = { "Iga" },
		tatemono = {
			{ mono = "Bakusha", hen = "WE" },
			{ mono = "Bakusha", hen = "EW" },
			{ mono = "Monomi", hen = "N" },
		},
		saku = SAKU_ZENBU,
		dogu = { "KagaribiHi", "KagaribiHi", "Shogi", "Shogi", "Yaridate", "Tawara3" },
	},
	-- 門前（里の入口の関。木戸と物見櫓、置き盾と竹束）。北の辺は行き止まりに見えないよう、櫓は東西へ寄せる
	Monzen = {
		tatemono = { { mono = "Monomi", hen = "EW" }, { mono = "Bakusha", hen = "S" } },
		kido = 1,
		saku = SAKU_ZENBU,
		dogu = { "KagaribiHi", "KagaribiHi", "Tate", "Takataba", "Yaridate", "Tawara3" },
	},
	-- 竹林（竹束と薪）
	Chikurin = {
		tatemono = { { mono = "Bakusha", hen = "W" } },
		saku = SAKU_ZENBU,
		dogu = { "KagaribiHi", "Takataba", "Takataba", "Maki", "Oke" },
	},
	-- 川辺（水場の陣。井戸と荷車）
	Kawabe = {
		tatemono = { { mono = "Bakusha", hen = "E" } },
		saku = SAKU_ZENBU,
		dogu = { "KagaribiHi", "Ido", "Oke", "Kuruma", "Tawara2" },
	},
	-- 峠のふもと（戦場の真ん中。遠くから見える大物見櫓）
	Fumoto = {
		tatemono = { { mono = "MonomiOyagura", hen = "EW" }, { mono = "Bakusha", hen = "WE" } },
		saku = SAKU_ZENBU,
		dogu = { "KagaribiHi", "Sakamogi", "Tate", "Yaridate", "Tawara3" },
		doguHen = "S",
	},
	-- 崖下（逆茂木と岩）
	Gakeshita = {
		tatemono = { { mono = "Monomi", hen = "W" } },
		saku = SAKU_ZENBU,
		dogu = { "KagaribiHi", "Sakamogi", "Iwa", "Maki", "Tate" },
		doguHen = "S",
	},
	-- 川上（兵糧の荷）
	Kawakami = {
		tatemono = { { mono = "Bakusha", hen = "E" } },
		saku = SAKU_ZENBU,
		dogu = { "KagaribiHi", "Ido", "Tawara2", "KurumaNi", "Oke" },
	},
	-- 峠の中腹（木戸と高い物見櫓。峠道の関）
	Chufuku = {
		tatemono = { { mono = "MonomiTakai", hen = "EW" }, { mono = "Bakusha", hen = "WE" } },
		kido = 1,
		saku = SAKU_ZENBU,
		dogu = { "KagaribiHi", "Tate", "Sakamogi", "Takataba", "Yaridate" },
		doguHen = "S",
	},
	-- 崖上（崖の上の見張り。大物見櫓）
	Gakeue = {
		tatemono = { { mono = "MonomiOyagura", hen = "W" } },
		saku = SAKU_ZENBU,
		dogu = { "KagaribiHi", "Tate", "Yaridate", "Iwa" },
	},
	-- 水源（水場）
	Suigen = {
		tatemono = { { mono = "Bakusha", hen = "E" } },
		saku = SAKU_ZENBU,
		dogu = { "KagaribiHi", "Ido", "Oke", "Maki" },
	},
	-- 風魔の本陣（風魔の紫の陣幕と大幟、幕舎と高い物見櫓）
	FumaHonjin = {
		honjin = { "Fuma" },
		tatemono = {
			{ mono = "Bakusha", hen = "WE" },
			{ mono = "Bakusha", hen = "EW" },
			{ mono = "MonomiTakai", hen = "S" },
		},
		saku = SAKU_ZENBU,
		dogu = { "KagaribiHi", "KagaribiHi", "Shogi", "Tate", "Kibako", "Yaridate" },
	},
} :: { [string]: Iga4Jin.Gyo }
-- 表に無い拠点の行
Iga1Jin.JIN_KITEI = { saku = SAKU_ZENBU, dogu = { "KagaribiHi", "Tate", "Tawara3", "Maki" } } :: Iga4Jin.Gyo

-- 陣の部品の並び。kosei は拠点・つながり・開始時の軍（道具がプレースの目印から作る。座標は区画のローカル）、hani は同じ目印
-- から作った通れる範囲（MichiShoheki.build。出撃の間の見えない壁と同じ柵の線になる）
function Iga1Jin.buhinOf(kosei: Iga4Jin.Kosei, hani: any): { Iga4Jin.Buhin }
	return Iga4Jin.jinBuhinOf(kosei, function(_x: number, _z: number): number
		return 0
	end, {
		hyo = Iga1Jin.JIN,
		kitei = Iga1Jin.JIN_KITEI,
		hani = hani,
		honoo = Iga1Jin.HONOO_MAX,
		akari = Iga1Jin.AKARI_MAX,
		tane = 1215,
	})
end

return Iga1Jin
