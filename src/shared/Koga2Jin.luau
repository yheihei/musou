--!strict
-- 甲賀2「岩爺の追撃」（Koga2）の建物と陣と橋の並び（#659）。陣の作り（陣幕・幟・建物・木戸・道具・木の柵）は伊賀4・甲賀1 と同じ
-- 共通の口（Iga4Jin.jinBuhinOf）で組み、ここは甲賀2 の拠点の表と、国境の橋の形だけを持つ。Roblox に依存しない。置くのは道具
-- tools/place/koga2_kukaku.luau（プレースの Workspace.Stages.Koga2 の Jin と Hashi）。
--
-- - 敵の陣の布は、甲賀1 と同じく拠点の所属の色と紋に替わる通常の布。名を伏せた敵軍のクランの布は置かない
-- - 橋向こうの陣は、段1 で落とし段4 で守る。逆茂木と楯を、橋の側（南）と谷の側（北）の両方に置く
-- - 谷の拠点（野営・谷・奥）は、谷の幅に収まる小さな陣。中の列は、夕陽を塞がないように低い建物だけにする（#670）
-- - 川沿いの退き道（#677）は、関門 3 つと、その先の小さな陣 3 つ。渡し場の陣は、船の着く南の岸を空けておく

local Iga4Jin = require("./Iga4Jin")

local Koga2Jin = {}

Koga2Jin.VERSION = "2026-12-27.3"
Koga2Jin.STAGE = "Koga2"
Koga2Jin.FOLDER = "Jin"
Koga2Jin.MARK = "Koga2Jin"
-- 組み立て（Iga2ShinShiroKumitate.kumu）へ渡す表の欄。伊賀4 の陣と同じ
Koga2Jin.HIRATAI = Iga4Jin.HIRATAI
Koga2Jin.takasaOf = Iga4Jin.takasaOf
Koga2Jin.kazuOf = Iga4Jin.kazuOf

-- 部品の数の上限（橋は含まない）と、明かり（PointLight。炎を含む）・炎の数の上限。暮れていく谷で、篝火が拠点の目印になる。
-- 炎は拠点 ID の順に配るので、篝火を置く拠点を足したら、上限も同じ数だけ上げる（足りないと、後の順の敵の本陣と谷の炎が消える）
Koga2Jin.BUHIN_MAX = 1900
Koga2Jin.AKARI_MAX = 19
Koga2Jin.HONOO_MAX = 19

-- 陣の物を置かない四角（区画の中心から）。渡し場の陣の南の辺と、その先の岸（船に乗る人の通り道と、勝った後のシーンの場所）
Koga2Jin.AKERU = { { x0 = 545, x1 = 627, z0 = 482, z1 = 530 } }

-- 配置の構成から、読む形を作る（伊賀4 と同じ読み方に、空けておく四角を足す）
function Koga2Jin.koseiOf(haichi: any): Iga4Jin.Kosei?
	local kosei = Iga4Jin.koseiOf(haichi)
	if not kosei then
		return nil
	end
	local sakeru = kosei.sakeru or {}
	for _, shikaku in Koga2Jin.AKERU do
		table.insert(sakeru, { shikaku.x0, shikaku.x1, shikaku.z0, shikaku.z1 })
	end
	kosei.sakeru = sakeru
	return kosei
end

-- 拠点ごとの並び（拠点 ID → 行。欄は Iga4Jin.Gyo）
Koga2Jin.JIN = {
	-- 甲賀の岸（甲賀の本陣。幕舎と物見櫓）
	KogaKishi = {
		honjin = { "Koga" },
		tatemono = {
			{ mono = "Bakusha", hen = "WE" },
			{ mono = "Bakusha", hen = "EW" },
			{ mono = "Monomi", hen = "WE" },
		},
		dogu = { "KagaribiHi", "KagaribiHi", "Shogi", "Yaridate", "Tawara3" },
	},
	-- 橋向こうの陣（橋の口を押さえる陣）
	HashiMukou = {
		tatemono = { { mono = "Monomi", hen = "WE" }, { mono = "Bakusha", hen = "EW" } },
		kido = 1,
		saku = 32,
		dogu = { "KagaribiHi", "KagaribiHi", "Sakamogi", "Sakamogi", "Tate" },
		doguHen = "SN",
	},
	-- 中の陣（中の谷の入口の小さな陣。奥の本陣への眺めを塞がないよう、高い建物を置かない）
	NakaJin = {
		tatemono = { { mono = "Bakusha", hen = "WE" } },
		dogu = { "KagaribiHi", "Tate", "Yaridate", "Tawara2", "Kibako" },
	},
	-- 東の陣・西の陣
	HigashiJin = {
		tatemono = { { mono = "Monomi", hen = "E" }, { mono = "Bakusha", hen = "N" } },
		dogu = { "KagaribiHi", "Takataba", "Yaridate", "Tate", "KurumaNi" },
		kusa = 10,
	},
	NishiJin = {
		tatemono = { { mono = "Bakusha", hen = "W" }, { mono = "Bakusha", hen = "N" } },
		dogu = { "KagaribiHi", "Sakamogi", "Yaridate", "Tate", "Kibako" },
		kusa = 10,
	},
	-- 1 本目の横道の野営（幕舎と焚き火の薪）
	HigashiYaei = {
		tatemono = { { mono = "Bakusha", hen = "E" }, { mono = "Bakusha", hen = "N" } },
		dogu = { "KagaribiHi", "Maki", "Oke", "Kuruma", "Tawara2" },
		kusa = 12,
	},
	NishiYaei = {
		tatemono = { { mono = "Bakusha", hen = "W" }, { mono = "MonomiTakai", hen = "N" } },
		dogu = { "KagaribiHi", "Maki", "Ido", "Oke", "Tawara2" },
		kusa = 12,
	},
	NakaYaei = {
		tatemono = { { mono = "Bakusha", hen = "W" } },
		dogu = { "KagaribiHi", "Maki", "Tate", "Tawara2", "Kibako" },
		saku = 12,
		kusa = 4,
	},
	-- 2 本目の横道の谷の陣（西は落石の口の奥の見張り、東は荷を積んだ陣）
	NishiTani = {
		tatemono = { { mono = "Monomi", hen = "W" } },
		dogu = { "KagaribiHi", "Sakamogi", "Tate", "Yaridate", "Tawara2" },
		saku = 12,
	},
	NakaTani = {
		tatemono = { { mono = "Bakusha", hen = "W" } },
		dogu = { "Maki", "Tate", "Yaridate", "Oke", "Tawara3" },
		saku = 12,
		kusa = 3,
	},
	HigashiTani = {
		tatemono = { { mono = "Bakusha", hen = "E" } },
		dogu = { "KagaribiHi", "KurumaNi", "Kibako", "Oke", "Tawara2" },
		saku = 12,
		kusa = 3,
	},
	-- 谷の奥の陣（敵の本陣の手前の備え）
	NishiOku = {
		tatemono = { { mono = "Bakusha", hen = "W" } },
		dogu = { "KagaribiHi", "Takataba", "Sakamogi", "Yaridate", "Kibako" },
		saku = 12,
		kusa = 1,
	},
	HigashiOku = {
		tatemono = { { mono = "Monomi", hen = "E" } },
		dogu = { "KagaribiHi", "Sakamogi", "Tate", "Tawara2", "Maki" },
		saku = 12,
		kusa = 1,
	},
	-- 敵の本陣（大櫓。谷の奥の目印）
	OkuHonjin = {
		tatemono = {
			{ mono = "Oyagura", hen = "WE" },
			{ mono = "Bakusha", hen = "EW" },
			{ mono = "Bakusha", hen = "WE" },
		},
		dogu = { "KagaribiHi", "KagaribiHi", "Shogi", "Yaridate", "Takataba" },
	},
	-- 川沿いの退き道（#677）。川辺の陣は兵の多い見張り、岩間の陣は幕舎（北の峠の夕陽を塞がないよう西に置く）、渡し場の陣は荷を積んだ小さな陣
	Kawa1 = {
		tatemono = { { mono = "Monomi", hen = "N" } },
		dogu = { "KagaribiHi", "Sakamogi", "Tate", "Yaridate" },
		saku = 12,
	},
	Kawa2 = {
		tatemono = { { mono = "Bakusha", hen = "W" } },
		dogu = { "KagaribiHi", "Sakamogi", "Tate", "Tawara2" },
		saku = 12,
	},
	Kawa3 = {
		tatemono = { { mono = "Bakusha", hen = "N" } },
		dogu = { "KagaribiHi", "Tate", "Kibako", "Oke" },
		doguHen = "EN",
		saku = 12,
	},
} :: { [string]: Iga4Jin.Gyo }
-- 表に無い拠点の行
Koga2Jin.JIN_KITEI = { dogu = { "KagaribiHi", "Tate", "Tawara3" } } :: Iga4Jin.Gyo

-- 陣の作りへ渡す設定
local SETTEI: Iga4Jin.JinSettei = {
	hyo = Koga2Jin.JIN,
	kitei = Koga2Jin.JIN_KITEI,
	honoo = Koga2Jin.HONOO_MAX,
	akari = Koga2Jin.AKARI_MAX,
	tane = 659,
	-- 大櫓の垂れ幕（区画のほかの幕と同じ甲賀の緑）
	monKuran = "Koga",
	-- 関門は、炎の無い軽い櫓門。布は、先の拠点を取った軍の色と紋に替わる
	mon = { Seki1 = "Kido", Seki2 = "Kido", Seki3 = "Kido" },
	monKyoten = true,
}

-- 部品の並び。kosei は配置の構成（koseiOf）、takasa は地面の高さ（Koga2Chikei.takasaOf(段の倍率)）
function Koga2Jin.buhinOf(kosei: Iga4Jin.Kosei, takasa: Iga4Jin.Takasa): { Iga4Jin.Buhin }
	return Iga4Jin.jinBuhinOf(kosei, takasa, SETTEI)
end

-- 部品の数の内訳（拠点ごと・関門ごと）
function Koga2Jin.uchiwakeOf(kosei: Iga4Jin.Kosei, takasa: Iga4Jin.Takasa): Iga4Jin.Uchiwake
	return Iga4Jin.uchiwakeOf(kosei, takasa, SETTEI)
end

-- 屋根の下の四角（屋根付きの鉄砲櫓は無い）
function Koga2Jin.yaneShitaOf(_kosei: Iga4Jin.Kosei, _takasa: Iga4Jin.Takasa): { Iga4Jin.YaneShita }
	return {}
end

----------------------------------------------------------------------------------------------------------------------
-- 国境の橋（丸太の欄干の、広い板橋）

-- 橋の部品 1 つ。x・z は区画の中心から、y は床の上の面から（どれも部品の真ん中）。ataru は体の当たりがある部品（歩く面の板）
export type HashiBuhin = {
	name: string,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	color: { number },
	material: string,
	ataru: boolean?,
}

-- 橋の寸法。z0〜z1 は板の南北の端（岸へ 7 ずつ掛かる）、haba は歩ける幅（配置の構成の kawa の、空けた所と同じ）、ita は板 1 枚の
-- 南北の長さ（段の効果 HashiOchi で 1 枚ずつ落ちる）、uki は板の上の面を岸の地面から上げる高さ（地面とちらつかない）
Koga2Jin.HASHI = {
	x = 0,
	z0 = 518,
	z1 = 602,
	haba = 40,
	ita = 6,
	atsumi = 1.2,
	uki = 0.15,
	-- 欄干: 柱の間隔・太さ・高さと、横木の高さ（板の上から）
	hashira = { aida = 12, futosa = 1.7, takasa = 5.4 },
	yokogi = { 2.2, 4.1 },
	-- 橋脚の列の z と、1 列の柱の数・太さ
	kyaku = { z = { 539, 560, 581 }, kazu = 4, futosa = 2.2 },
}
local HASHI_ITA = { { 112, 82, 54 }, { 102, 74, 48 }, { 120, 88, 58 } }
local HASHI_KI = { 84, 60, 40 }
local HASHI_KOGUCHI = { 134, 100, 64 }
local HASHI_ISHI = { 108, 102, 94 }

-- 橋の部品の並び。kishi は岸の地面の高さ、soko は川の底の高さ
function Koga2Jin.hashiOf(takasa: Iga4Jin.Takasa): { HashiBuhin }
	local h = Koga2Jin.HASHI
	local kishi = takasa(h.x, h.z0)
	local soko = takasa(h.x, (h.z0 + h.z1) / 2)
	local ue = kishi + h.uki
	local list: { HashiBuhin } = {}
	local function oku(
		name: string,
		x: number,
		y: number,
		z: number,
		sx: number,
		sy: number,
		sz: number,
		color: { number },
		material: string,
		ataru: boolean?
	)
		table.insert(list, {
			name = name,
			x = h.x + x,
			y = y,
			z = z,
			sx = sx,
			sy = sy,
			sz = sz,
			color = color,
			material = material,
			ataru = ataru,
		})
	end
	-- 歩く面の板。欄干の柱の外まで届く幅
	local hanX = h.haba / 2 + h.hashira.futosa / 2
	local kazu = math.floor((h.z1 - h.z0) / h.ita + 0.5)
	for index = 1, kazu do
		oku(
			"Ita",
			0,
			ue - h.atsumi / 2,
			h.z0 + h.ita * (index - 0.5),
			hanX * 2 + 1.2,
			h.atsumi,
			h.ita,
			HASHI_ITA[(index - 1) % #HASHI_ITA + 1],
			"WoodPlanks",
			true
		)
	end
	-- 欄干（柱・小口の頭・横木 2 段）。横木は柱の間ごとに切る（落ちる時にばらける）
	local hashira = h.hashira
	local aidaKazu = math.floor((h.z1 - h.z0) / hashira.aida + 0.5)
	for _, gawa in { -1, 1 } do
		for index = 0, aidaKazu do
			local z = h.z0 + hashira.aida * index
			oku(
				"Hashira",
				hanX * gawa,
				ue + hashira.takasa / 2 - 0.4,
				z,
				hashira.futosa,
				hashira.takasa + 0.8,
				hashira.futosa,
				HASHI_KI,
				"Wood"
			)
			oku(
				"Koguchi",
				hanX * gawa,
				ue + hashira.takasa + 0.2,
				z,
				hashira.futosa + 0.3,
				0.5,
				hashira.futosa + 0.3,
				HASHI_KOGUCHI,
				"Wood"
			)
			if index < aidaKazu then
				for _, takasaYoko in h.yokogi do
					oku(
						"Yokogi",
						hanX * gawa,
						ue + takasaYoko,
						z + hashira.aida / 2,
						0.7,
						0.8,
						hashira.aida - hashira.futosa,
						HASHI_KI,
						"Wood"
					)
				end
			end
		end
	end
	-- 桁（板の下の太い木）と橋脚
	for _, x in { -14, 0, 14 } do
		for index = 1, 3 do
			local nagasa = (h.z1 - h.z0) / 3
			oku("Keta", x, ue - h.atsumi - 0.8, h.z0 + nagasa * (index - 0.5), 1.8, 1.6, nagasa, HASHI_KI, "Wood")
		end
	end
	local kyaku = h.kyaku
	local ketaShita = ue - h.atsumi - 1.6
	for _, z in kyaku.z do
		oku("Hari", 0, ketaShita - 0.8, z, h.haba + 2, 1.6, 1.8, HASHI_KI, "Wood")
		for index = 1, kyaku.kazu do
			local x = -h.haba / 2 + 2 + (h.haba - 4) * (index - 1) / (kyaku.kazu - 1)
			-- 底へ 2 埋める
			oku(
				"Kyaku",
				x,
				(ketaShita + soko - 2) / 2,
				z,
				kyaku.futosa,
				ketaShita - soko + 2,
				kyaku.futosa,
				HASHI_KI,
				"Wood"
			)
		end
	end
	-- 両岸の石の橋台
	for _, z in { h.z0 + 6, h.z1 - 6 } do
		oku("Ishi", 0, (ketaShita + soko - 1) / 2 + 0.6, z, h.haba + 6, ketaShita - soko + 2.2, 6, HASHI_ISHI, "Slate")
	end
	return list
end

return Koga2Jin
