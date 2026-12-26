--!strict
-- 甲賀1「消えた咲耶」（Koga1）の建物と陣の並び（#592）。陣の作り（陣幕・幟・建物・木戸・道具・木の柵・門の構え・門の壁の
-- 化粧）は伊賀4 と同じ共通の口（Iga4Jin.jinBuhinOf）で組み、ここは甲賀1 の拠点と門の表だけを持つ。Roblox に依存しない。
-- 置くのは道具 tools/place/koga1_kukaku.luau（プレースの Workspace.Stages.Koga1.Jin）。
--
-- - 奥の砦は甲賀の忍の里の砦。門は石垣と板塀に櫓門（伊賀4 の両翼の山の門と同じ種類 Yama）で、甲賀の幟を立てる。門の口（幅 40）と、
--   扉の高さより下の口の上には何も置かない
-- - 敵の陣は、砦を囲む軍の陣。布はどれも拠点の所属の色と紋に替わる通常の布で、名を伏せた敵軍のクランの布は置かない
-- - 部品に当たりは付けない。出撃の間、陣幕・建物・道具と木に障害物の当たり（ShogaiService）が付く

local Iga4Jin = require("./Iga4Jin")

local Koga1Jin = {}

Koga1Jin.VERSION = "2026-12-26.3"
Koga1Jin.STAGE = "Koga1"
Koga1Jin.FOLDER = "Jin"
Koga1Jin.MARK = "Koga1Jin"
-- 組み立て（Iga2ShinShiroKumitate.kumu）へ渡す表の欄。伊賀4 の陣と同じ
Koga1Jin.HIRATAI = Iga4Jin.HIRATAI
Koga1Jin.takasaOf = Iga4Jin.takasaOf
Koga1Jin.kazuOf = Iga4Jin.kazuOf

-- 配置の構成から、読む形を作る。伊賀4 と同じ読み方に加えて、草の茂る拠点（kusa のある行）は拠点の全部が大火計地域（#654）なので、
-- 大火計地域を避ける四角のうち、拠点の範囲と同じものを外す（避けると、陣の建物も草も置けない）
function Koga1Jin.koseiOf(haichi: any): Iga4Jin.Kosei?
	local kosei = Iga4Jin.koseiOf(haichi)
	if not kosei then
		return nil
	end
	local sakeru: { { number } } = {}
	for _, s in kosei.sakeru or {} do
		local onaji = false
		for id, gyo in Koga1Jin.JIN do
			local kyoten = kosei.kyoten[id]
			if gyo.kusa and kyoten then
				onaji = onaji
					or (
						s[1] == kyoten.x - kyoten.sizeX / 2
						and s[2] == kyoten.x + kyoten.sizeX / 2
						and s[3] == kyoten.z - kyoten.sizeZ / 2
						and s[4] == kyoten.z + kyoten.sizeZ / 2
					)
			end
		end
		if not onaji then
			table.insert(sakeru, s)
		end
	end
	kosei.sakeru = sakeru
	return kosei
end

-- 部品の数の上限（伊賀1 の陣は 976、伊賀4 は 1883）と、明かり（PointLight。炎を含む）・炎の数の上限。朝の霧の中で、篝火が
-- 拠点の目印になる
Koga1Jin.BUHIN_MAX = 1500
Koga1Jin.AKARI_MAX = 16
Koga1Jin.HONOO_MAX = 14

-- 拠点ごとの並び（拠点 ID → 行。欄は Iga4Jin.Gyo）
Koga1Jin.JIN = {
	-- 谷の入口（甲賀の本陣。幕舎と物見櫓）
	TaniIriguchi = {
		honjin = { "Koga" },
		tatemono = {
			{ mono = "Bakusha", hen = "WE" },
			{ mono = "Bakusha", hen = "EW" },
			{ mono = "Monomi", hen = "WE" },
		},
		dogu = { "KagaribiHi", "KagaribiHi", "Shogi", "Yaridate", "Tawara3" },
	},
	-- 谷口の陣（谷を塞ぐ関。木戸と逆茂木）
	TaniguchiJin = {
		tatemono = { { mono = "Monomi", hen = "WE" }, { mono = "Bakusha", hen = "N" } },
		kido = 1,
		saku = 32,
		dogu = { "KagaribiHi", "Sakamogi", "Sakamogi", "Tate", "Takataba" },
		doguHen = "S",
	},
	-- 東の沢（水場の陣）。東の沢と西の林は、中に枯れ草が茂る（大火計地域。#654）
	HigashiSawa = {
		tatemono = { { mono = "Bakusha", hen = "E" } },
		dogu = { "KagaribiHi", "Ido", "Oke", "Kuruma", "Tawara2" },
		kusa = 42,
	},
	-- 西の林（杉を伐り出した陣）
	NishiHayashi = {
		tatemono = { { mono = "Bakusha", hen = "W" } },
		dogu = { "KagaribiHi", "Maki", "Maki", "Sakamogi", "KurumaNi" },
		kusa = 42,
	},
	-- 東の陣（狐白の分身。白い幕舎と高い物見櫓）
	HigashiJin = {
		tatemono = { { mono = "BakushaShiro", hen = "E" }, { mono = "MonomiTakai", hen = "N" } },
		dogu = { "KagaribiHi", "Shogi", "Yaridate", "Tate", "Kibako" },
	},
	-- 西の陣（ゴコウ。高台の大物見櫓。砦前の陣を見下ろす）
	NishiJin = {
		tatemono = { { mono = "MonomiOyagura", hen = "NW" }, { mono = "Bakusha", hen = "W" } },
		dogu = { "KagaribiHi", "Shogi", "Yaridate", "Tate", "Iwa" },
	},
	-- 東の柵・西の柵（#652。砦を囲む軍が、砦前の陣への道を塞ぐ柵。木戸と木の柵。西は西の陣から砦前の陣を見下ろす眺めを
	-- 塞がないよう、高い建物を置かない）
	HigashiSaku = {
		tatemono = { { mono = "Monomi", hen = "N" } },
		kido = 1,
		saku = 32,
		dogu = { "KagaribiHi", "Sakamogi", "Tate", "Yaridate" },
		doguHen = "E",
	},
	NishiSaku = {
		tatemono = { { mono = "Bakusha", hen = "N" } },
		kido = 1,
		saku = 32,
		dogu = { "KagaribiHi", "Sakamogi", "Tate", "Takataba" },
		doguHen = "W",
	},
	-- 砦前の陣（囲む軍の本陣。門へ向く北に竹束と仕寄り）
	ToridMae = {
		tatemono = { { mono = "Bakusha", hen = "SW" }, { mono = "Bakusha", hen = "SE" } },
		dogu = { "KagaribiHi", "Takataba", "Shiyori", "Takataba", "Yaridate" },
		doguHen = "N",
	},
	-- 奥の砦（甲賀の里の砦。大櫓・蔵・井戸）
	OkuToride = {
		honjin = { "Koga" },
		tatemono = {
			{ mono = "Oyagura", hen = "N" },
			{ mono = "Kura", hen = "W" },
			{ mono = "Kura", hen = "E" },
			{ mono = "Monomi", hen = "EW" },
		},
		dogu = { "KagaribiHi", "KagaribiHi", "Ido", "Tawara3", "Tate" },
	},
} :: { [string]: Iga4Jin.Gyo }
-- 表に無い拠点の行
Koga1Jin.JIN_KITEI = { dogu = { "KagaribiHi", "Tate", "Tawara3" } } :: Iga4Jin.Gyo

-- 陣の作りへ渡す設定
local SETTEI: Iga4Jin.JinSettei = {
	hyo = Koga1Jin.JIN,
	kitei = Koga1Jin.JIN_KITEI,
	honoo = Koga1Jin.HONOO_MAX,
	akari = Koga1Jin.AKARI_MAX,
	tane = 592,
	mon = { ToridMon = "Yama" },
	monKuran = "Koga",
}

-- 部品の並び。kosei は配置の構成（koseiOf）、takasa は地面の高さ（Koga1Chikei.takasaOf(段の倍率)）
function Koga1Jin.buhinOf(kosei: Iga4Jin.Kosei, takasa: Iga4Jin.Takasa): { Iga4Jin.Buhin }
	return Iga4Jin.jinBuhinOf(kosei, takasa, SETTEI)
end

-- 部品の数の内訳（拠点ごと・門の構えごと・門の壁の化粧ごと）
function Koga1Jin.uchiwakeOf(kosei: Iga4Jin.Kosei, takasa: Iga4Jin.Takasa): Iga4Jin.Uchiwake
	return Iga4Jin.uchiwakeOf(kosei, takasa, SETTEI)
end

-- 屋根の下の四角（屋根付きの鉄砲櫓は無い）
function Koga1Jin.yaneShitaOf(_kosei: Iga4Jin.Kosei, _takasa: Iga4Jin.Takasa): { Iga4Jin.YaneShita }
	return {}
end

return Koga1Jin
