--!strict
-- 甲賀3「望まぬ進軍」（Koga3）の建物と陣の並び（#695）。城（Koga3Shiro.luau。伊賀2 と同じ城の燃える前の姿）と、拠点 14 か所の陣を
-- 1 つにまとめる。陣の作り（陣幕・幟・建物・道具・木の柵）は伊賀4・甲賀1・甲賀2 と同じ共通の口（Iga4Jin.jinBuhinOf）で組み、ここは
-- 甲賀3 の拠点の表だけを持つ。Roblox に依存しない。置くのは道具 tools/place/koga3_kukaku.luau（プレースの Workspace.Stages.Koga3
-- の Jin）。
--
-- - 敵の陣の布は、拠点の所属の色と紋に替わる通常の布（取った拠点は甲賀の色になる）。甲賀の本陣だけは、始めから甲賀の緑の布
-- - 門は城の表の櫓門と壁を使う。陣の作りが組む木の門と柵は捨てる
-- - 城の中の拠点は、陣幕と道具だけの軽い陣にする（建物は城の側にある）。隊が横に広がれるよう、物は範囲の縁だけに置く
-- - 甲賀の本陣は、南の辺の真ん中を空ける（始まりのムービーで、岩爺が切り通しから歩いてくる道）

local Iga2ShinShiro = require("./Iga2ShinShiro")
local Iga4Jin = require("./Iga4Jin")
local Koga3Chikei = require("./Koga3Chikei")
local Koga3Shiro = require("./Koga3Shiro")

local Koga3Jin = {}

Koga3Jin.VERSION = "2027-01-01.1"
Koga3Jin.STAGE = "Koga3"
Koga3Jin.FOLDER = "Jin"
Koga3Jin.MARK = "Koga3Jin"
-- 組み立て（Iga2ShinShiroKumitate.kumu）へ渡す表の欄。伊賀4 の陣と同じ
Koga3Jin.HIRATAI = Iga4Jin.HIRATAI
Koga3Jin.takasaOf = Iga4Jin.takasaOf
Koga3Jin.kazuOf = Iga4Jin.kazuOf

-- 陣の炎と明かりの数の上限。炎は拠点 ID の順に配るので、篝火を置く拠点を足したら、上限も同じ数だけ上げる
Koga3Jin.JIN_HONOO = 15
-- 部品・明かり（炎を含む）・炎の数の上限（城と陣の合計）。炎は、段で燃える城の炎（ShiroEnjo.luau の Koga3）と合わせて
-- ShiroEnjo.HONOO_MAX に収める
Koga3Jin.BUHIN_MAX = 3000
Koga3Jin.AKARI_MAX = 42
Koga3Jin.HONOO_MAX = 32

-- 陣の物を置かない四角（区画の中心から）。甲賀の本陣の南の道と、水路の前後
Koga3Jin.AKERU = {
	{ x0 = -18, x1 = 18, z0 = 812, z1 = 960 },
	{ x0 = -128, x1 = -102, z0 = 380, z1 = 500 },
}
-- 城の建物の、地面に立つ部品のまわりを空ける幅
local TATEMONO_AKI = 2

-- 地面に立つ城の部品か（建物の台・足と、門の石の台）
local function daiKa(name: string): boolean
	local moto = string.match(name, "^(%a+)") or name
	return moto == Koga3Shiro.DAI or moto == Koga3Shiro.ASHI or moto == Koga3Shiro.MIKI
end

-- 配置の構成から、読む形を作る（伊賀4 と同じ読み方に、空けておく四角と、城の建物の足もとを足す）
function Koga3Jin.koseiOf(haichi: any): Iga4Jin.Kosei?
	local kosei = Iga4Jin.koseiOf(haichi)
	if not kosei then
		return nil
	end
	local sakeru = kosei.sakeru or {}
	for _, shikaku in Koga3Jin.AKERU do
		table.insert(sakeru, { shikaku.x0, shikaku.x1, shikaku.z0, shikaku.z1 })
	end
	kosei.sakeru = sakeru
	return kosei
end

-- 拠点ごとの並び（拠点 ID → 行。欄は Iga4Jin.Gyo）
Koga3Jin.JIN = {
	-- 甲賀の本陣（始まりのムービーの舞台。陣幕と幕舎、篝火 2 つ）
	KogaJin = {
		honjin = { "Koga" },
		tatemono = { { mono = "Bakusha", hen = "WE" }, { mono = "Bakusha", hen = "EW" } },
		dogu = { "KagaribiHi", "KagaribiHi", "Shogi", "Yaridate", "Tawara3" },
	},
	-- 城の外の陣 3 つ
	NishiBayashi = {
		tatemono = { { mono = "Bakusha", hen = "W" }, { mono = "Monomi", hen = "N" } },
		dogu = { "KagaribiHi", "Maki", "Sakamogi", "Tate", "Tawara2" },
		saku = 12,
	},
	MaeJin = {
		tatemono = { { mono = "Bakusha", hen = "E" }, { mono = "Bakusha", hen = "W" } },
		dogu = { "KagaribiHi", "Sakamogi", "Sakamogi", "Yaridate", "Tate" },
		doguHen = "SN",
		saku = 24,
	},
	HigashiNo = {
		tatemono = { { mono = "Bakusha", hen = "E" }, { mono = "Monomi", hen = "N" } },
		dogu = { "KagaribiHi", "KurumaNi", "Sakamogi", "Tate", "Tawara3" },
		saku = 12,
	},
	-- 番所 2 つ（門のすぐ内側）
	NishiBan = { dogu = { "KagaribiHi", "Yaridate", "Tate" } },
	HigashiBan = { dogu = { "KagaribiHi", "Yaridate", "Tate" } },
	-- 三の丸の砦
	Toride1 = { dogu = { "KagaribiHi", "Sakamogi", "Tate", "Yaridate" }, saku = 12 },
	Toride3 = { dogu = { "KagaribiHi", "Shogi", "Yaridate", "Kibako" }, saku = 12 },
	NakaToride = { dogu = { "KagaribiHi", "Tate", "Yaridate", "Tawara2" }, saku = 12 },
	Toride4 = { dogu = { "KagaribiHi", "Takataba", "Yaridate", "Tawara2" }, saku = 12 },
	-- 二の丸の砦
	Toride8 = { dogu = { "KagaribiHi", "Sakamogi", "Tate", "Yaridate" }, saku = 12 },
	Toride5 = { dogu = { "KagaribiHi", "Yaridate", "Tate", "Kibako" }, saku = 12 },
	-- 本丸
	Toride6 = { dogu = { "KagaribiHi", "Tate", "Yaridate", "Tawara2" }, saku = 12 },
	Toride7 = {
		honjin = { "Iga" },
		dogu = { "KagaribiHi", "Shogi", "Yaridate", "Tate" },
	},
} :: { [string]: Iga4Jin.Gyo }
-- 表に無い拠点の行
Koga3Jin.JIN_KITEI = { dogu = { "KagaribiHi", "Tate" } } :: Iga4Jin.Gyo

-- 門の構えはどれも、炎を使わない木の柵で組んで捨てる（城の表の門を使う）
local MON_SHURUI: { [string]: string } = {}
for _, mon in Koga3Chikei.MON do
	MON_SHURUI[mon.id] = "Saku"
end
-- 陣の作りへ渡す設定
local SETTEI: Iga4Jin.JinSettei = {
	hyo = Koga3Jin.JIN,
	kitei = Koga3Jin.JIN_KITEI,
	honoo = Koga3Jin.JIN_HONOO,
	akari = Koga3Jin.JIN_HONOO,
	tane = 695,
	monKuran = "Iga",
	mon = MON_SHURUI,
}

-- 城の並びを、地面の高さへ上げる（城の中は平らなので、部品の真ん中の地面で足りる）
local function shiroOf(kosei: Iga4Jin.Kosei, takasa: Iga4Jin.Takasa): { Iga4Jin.Buhin }
	local list = Koga3Shiro.buhinOf(kosei)
	local jimen = (takasa(0, 0))
	for _, buhin in list do
		buhin.y += jimen
	end
	return list
end

-- 城の建物の足もとを、陣の物を置かない四角に足した構成
local function jinKoseiOf(kosei: Iga4Jin.Kosei, shiro: { Iga4Jin.Buhin }): Iga4Jin.Kosei
	local atarashii = table.clone(kosei) :: any
	local sakeru = table.clone(kosei.sakeru or {})
	for _, buhin in shiro do
		if daiKa(buhin.name) then
			local x0, x1, z0, z1 = Iga2ShinShiro.hakoOf(buhin)
			table.insert(sakeru, { x0 - TATEMONO_AKI, x1 + TATEMONO_AKI, z0 - TATEMONO_AKI, z1 + TATEMONO_AKI })
		end
	end
	atarashii.sakeru = sakeru
	return atarashii
end

-- 陣の作りが組んだ、捨てる門のまとまりの名前
local function suteruOf(kosei: Iga4Jin.Kosei): { [string]: boolean }
	local suteru: { [string]: boolean } = {}
	for _, mon in kosei.mon do
		suteru[`Kabe{mon.id}`] = true
		suteru[`Mon{mon.id}`] = true
	end
	return suteru
end

-- 部品の並び。kosei は配置の構成（koseiOf）、takasa は地面の高さ（Koga3Chikei.takasaOf(段の倍率)）
function Koga3Jin.buhinOf(kosei: Iga4Jin.Kosei, takasa: Iga4Jin.Takasa): { Iga4Jin.Buhin }
	local list = shiroOf(kosei, takasa)
	local suteru = suteruOf(kosei)
	for _, buhin in Iga4Jin.jinBuhinOf(jinKoseiOf(kosei, list), takasa, SETTEI) do
		if not suteru[buhin.group] then
			table.insert(list, buhin)
		end
	end
	return list
end

-- 部品の数の内訳（拠点ごと・門ごと・壁ごと。門は両脇の篝火と石灯籠を含む）
function Koga3Jin.uchiwakeOf(kosei: Iga4Jin.Kosei, takasa: Iga4Jin.Takasa): Iga4Jin.Uchiwake
	local shiro = shiroOf(kosei, takasa)
	local uchiwake = Iga4Jin.uchiwakeOf(jinKoseiOf(kosei, shiro), takasa, SETTEI)
	for _, mon in kosei.mon do
		uchiwake.mon[mon.id] = 0
		uchiwake.kabe[mon.id] = 0
	end
	for _, buhin in shiro do
		for _, mon in kosei.mon do
			if buhin.group == `Kabe{mon.id}` then
				uchiwake.kabe[mon.id] += 1
			elseif
				buhin.group == `Yaguramon{mon.id}`
				or buhin.group == `MonAkari{mon.id}`
				or buhin.group == `Suiro{mon.id}`
			then
				uchiwake.mon[mon.id] += 1
			end
		end
	end
	return uchiwake
end

-- 屋根の下の四角（屋根付きの鉄砲櫓は無い）
function Koga3Jin.yaneShitaOf(_kosei: Iga4Jin.Kosei, _takasa: Iga4Jin.Takasa): { Iga4Jin.YaneShita }
	return {}
end

return Koga3Jin
