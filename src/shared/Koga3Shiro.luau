--!strict
-- 甲賀3「望まぬ進軍」（Koga3）の城の部品の並び（#695）。伊賀2「燃える城」（Iga2ShinShiro.luau）と同じ城の、燃える前の姿。作り方は
-- 伊賀2 の表が貸す部品の作り手（Iga2ShinShiro.dogu）をそのまま使い、ここは置く場所の表と、甲賀3 だけの物（地下道・北の塀）を持つ。
-- Roblox に依存しない。陣と合わせて 1 つのフォルダに組むのは Koga3Jin.luau。
--
-- - 建物・隅櫓・天守の場所と向きは、伊賀2 の城と同じ。伊賀2 で燃えている建物も、ここでは焼けていない。火が回るのは
--   ShiroEnjo.luau の Koga3 の行（火をつけた所と、段の番）
-- - 門の線は、z 440・0・-200 の 3 本。伊賀2 では開かない門だった z 0 の西（x -120）も、ここでは開く門（八の砦へ）
-- - 地下道（CHIKADO。#710）: 穴は地形（Koga3Chikei の CHIKA）が持ち、ここは支えの木枠と行灯、両方の口の岩とやぶだけを置く。野の口は、
--   近づくまで分からないよう、灯を外に置かず、穴の奥の行灯の明かりが少しだけ漏れるようにする
-- - 北の塀（KITA_HEI）: 伊賀2 では延長の野へ出る門の線。ここでは塀だけで、門は無い
-- - 高さはどれも地面から。Koga3Jin が、地形の高さ（Koga3Chikei の HEIYA）を足す

local Chika = require("./Chika")
local Iga2ShinShiro = require("./Iga2ShinShiro")
local Koga3Chikei = require("./Koga3Chikei")
local Mon = require("./Mon")
local D = Iga2ShinShiro.dogu

local Koga3Shiro = {}

export type Buhin = Iga2ShinShiro.Buhin
type Kosei = Iga2ShinShiro.Kosei
type Kumi = Iga2ShinShiro.Kumi

-- 炎（門の両脇の篝火）と、灯る石灯籠の数の上限
Koga3Shiro.HONOO = { Mon = 14 }
Koga3Shiro.TORO = 10

-- 建物。mono は作り手の名前、x・z・yaw は枠の真ん中と向き（伊賀2 の城と同じ）
export type Tatemono = { group: string, mono: string, x: number, z: number, yaw: number }
Koga3Shiro.TATEMONO = {
	{ group = "Tenshu", mono = "Tenshu", x = -220, z = -370, yaw = 0 },
	{ group = "Monomi1", mono = "Monomi", x = 36, z = 412.167, yaw = -90 },
	{ group = "Monomi2", mono = "Monomi", x = -169.9, z = 64, yaw = 0 },
	{ group = "Monomi3", mono = "Monomi", x = 266, z = -39.75, yaw = -90 },
	{ group = "Monomi4", mono = "Monomi", x = 266, z = -169.5, yaw = -90 },
	{ group = "Monomi5", mono = "Monomi", x = -47.407, z = -381.909, yaw = -19.983 },
	{ group = "Nijuyagura1", mono = "Nijuyagura", x = 36, z = 167.5, yaw = -90 },
	{ group = "Nijuyagura2", mono = "Nijuyagura", x = 143.7, z = 136, yaw = -180 },
	{ group = "Nijuyagura3", mono = "Nijuyagura", x = -13.667, z = -136, yaw = 0 },
	{ group = "Nijuyagura4", mono = "Nijuyagura", x = 145, z = -136, yaw = -180 },
	{ group = "Nagaya1", mono = "Nagaya", x = -34.667, z = 32.5, yaw = 0 },
	{ group = "Nagaya2", mono = "Nagaya", x = 292.5, z = 68.667, yaw = -90 },
	{ group = "Nagaya3", mono = "Nagaya", x = -68.667, z = -37.5, yaw = -180 },
	{ group = "Kura2", mono = "Kura", x = 63, z = 318.667, yaw = -90 },
	{ group = "Kura3", mono = "Kura", x = -198.667, z = 163, yaw = -180 },
	{ group = "Kura4", mono = "Kura", x = 293, z = -131.333, yaw = -90 },
	{ group = "Kura6", mono = "Kura", x = -133.875, z = 64, yaw = 0 },
	{ group = "Kura7", mono = "Kura", x = 194, z = 35.333, yaw = 90 },
	{ group = "Yashiki2", mono = "Yashiki", x = 69, z = 198.667, yaw = -90 },
	{ group = "Yashiki3", mono = "Yashiki", x = 169, z = -321.333, yaw = -90 },
	{ group = "Yashiki4", mono = "Yashiki", x = 101.125, z = 142, yaw = -180 },
} :: { Tatemono }

-- 松（x・z・高さ）。伊賀2 の城の松のうち、甲賀3 の道と拠点と火をつける所に掛からず、七の砦から南の山の灯を
-- 隠さない物
Koga3Shiro.MATSU = {
	{ 87.4, 29.0, 38.7 },
	{ -289.3, 197.5, 35.4 },
	{ 52.1, -396.8, 40.9 },
	{ 191.0, 181.0, 43.8 },
	{ 93.8, 239.1, 33.4 },
	{ -102.9, 310.8, 36.1 },
	{ -204.2, 27.5, 39.5 },
	{ 24.2, -260.7, 39.5 },
	{ 329.0, 115.6, 35.4 },
	{ -225.7, -434.6, 36.5 },
	{ 312.3, 66.6, 32.5 },
	{ 99.3, 289.3, 43.7 },
	{ -300.5, 58.4, 37.5 },
	{ 172.5, -32.2, 33.8 },
	{ 186.6, -231.3, 38.4 },
	{ -107.6, 277.6, 40.9 },
	{ 292.1, 186.7, 38.0 },
	{ 136.1, -358.0, 32.9 },
	{ 167.4, 32.0, 40.4 },
	{ -19.8, -30.1, 35.8 },
	{ -148.9, 193.6, 36.9 },
	{ 158.4, 62.0, 37.8 },
	{ 47.6, -143.3, 35.6 },
	{ -168.3, -101.0, 37.1 },
	{ 316.7, -95.3, 33.1 },
	{ -30.6, -61.7, 41.3 },
	{ -312.7, 112.2, 34.0 },
	{ -135.7, 155.3, 33.4 },
	{ 115.5, -390.7, 32.5 },
	{ -184.3, 203.3, 40.0 },
	{ -109.3, 247.8, 34.9 },
	{ -204.2, -46.6, 32.3 },
} :: { { number } }

-- 地下道の木枠の並び（最初の口からの水平の道のり）。akari は行灯を下げるか。0〜41 と 274〜316 は空の見える坂なので置かない。途中の岩の門
-- （道のり 97）の前後と、城の石垣の下の石組み（ISHIGUMI）も空ける
Koga3Shiro.CHIKADO = {
	{ s = 43 },
	{ s = 66, akari = true },
	{ s = 118, akari = true },
	{ s = 142 },
	{ s = 166, akari = true },
	{ s = 222, akari = true },
	{ s = 262, akari = true },
	{ s = 273 },
} :: { { s: number, akari: boolean? } }
-- 地下道のうち、城の石垣（門の線 z 440）の真下をくぐる所。ここだけ岩肌を石組みに替えて、城の下へ入ったことを見せる。s は真ん中の道のり、
-- nagasa は長さ。石の面 men は道の真ん中から（描かれる岩の面は約 7）
Koga3Shiro.ISHIGUMI = { s = 192, nagasa = 24, men = 6 }
-- 地下道のまわりを包む、岩の色の板の厚み。岩の塊の地形は面しか描かれず、カメラが岩に寄ると面の裏から空が見える。箱（配置の欄 chika の
-- hako）の横と底と、天井の土の中に板を入れて塞ぐ。sora は、空の見える掘り割りなので天井の板を入れない四角
Koga3Shiro.TSUTSUMI = {
	atsusa = 2,
	sora = { { x0 = -152, x1 = -88, z0 = 497, z1 = 527 }, { x0 = -152, x1 = -88, z0 = 397, z1 = 427 } },
}
-- 両方の口のまわりと、小川の両端の岩とやぶ。欄は、名前、位置 x・z（区画の中心から）、下の端の高さ、大きさ（x・高さ・z）、色（IWA_IRO）、yaw・pitch・roll。
-- 岩は穴の縁（野の口 x -144〜-94・z 503〜521、城の口 x -147〜-97・z 403〜421）の外に置く
Koga3Shiro.IWA = {
	-- 野の口。坂の奥の、穴の上にかぶさる岩とやぶ
	{ "Iwa", -89, 512, -1.5, 9, 6.5, 19, "Naka", 8, 6, -7 },
	{ "Iwa", -90, 523.5, -1.5, 11, 8, 8, "Usui", -24, 8, 6 },
	{ "Iwa", -91, 500, -1.5, 10, 7, 8, "Koi", 31, -7, 9 },
	{ "Iwa", -104, 525.5, -1.2, 8, 4.4, 6, "Naka", 12, 10, -6 },
	{ "Iwa", -108, 499, -1.2, 9, 4.8, 6, "Usui", -17, -8, 8 },
	{ "Iwa", -122, 526, -1, 5, 3, 4.4, "Koi", 40, 9, 5 },
	{ "Yabu", -93.5, 517, 3.6, 7, 4, 7, "Yabu", 22, 8, -10 },
	{ "Yabu", -94, 506, 3.4, 6, 4.4, 7, "Koke", -30, -6, 9 },
	{ "Yabu", -100, 524, 2, 7, 4.6, 6, "Yabu", 48, 6, 8 },
	{ "Yabu", -113, 526, -0.6, 8, 4.4, 5.6, "Koke", 14, 4, -6 },
	{ "Yabu", -115, 498, -0.6, 8, 4.8, 5.6, "Yabu", -21, 5, 7 },
	{ "Yabu", -130, 526, -0.6, 7, 3.6, 5, "Yabu", 33, 3, 5 },
	{ "Yabu", -132, 498, -0.6, 6, 3.8, 5, "Koke", -12, -4, 4 },
	-- 城の口。崩れた石が散るだけ
	{ "Iwa", -151, 412, -1.5, 8, 5.5, 18, "Naka", -6, 5, 6 },
	{ "Iwa", -146, 400, -1.2, 7, 3.6, 5, "Koi", 20, -8, 5 },
	{ "Iwa", -144, 424, -1.2, 8, 4, 5, "Usui", -15, 7, -6 },
	{ "Yabu", -139, 400.5, -0.6, 6, 3.2, 4.6, "Koke", 28, 4, 6 },
	{ "Yabu", -134, 424.5, -0.6, 7, 3.4, 4.4, "Yabu", -14, 5, -5 },
	-- 小川の湧き口（くぼ地の南の縁）
	{ "Iwa", -125, 552, -1.8, 9, 7, 6, "Naka", 12, 7, -6 },
	{ "Iwa", -118, 551.5, -1.5, 6, 4.8, 5, "Koi", -28, -6, 8 },
	{ "Yabu", -134, 551, -1, 6, 4.2, 5, "Koke", 20, 4, 6 },
	-- 流れの終わり（前の陣の西の脇の水たまり）
	{ "Iwa", -73, 603, -2.2, 8, 6.4, 7, "Naka", 18, 6, 7 },
	{ "Iwa", -79, 594, -2, 7, 5.4, 5, "Koi", -24, -7, 5 },
	{ "Yabu", -72, 596, -1, 7, 4.8, 6, "Koke", 12, 5, -6 },
	{ "Yabu", -80, 609.5, -1.6, 6, 3.6, 4, "Yabu", 5, 4, 5 },
} :: { { any } }

-- 城の旗の色（伊賀の紺。陣の布 Iga4Jin の Iga と同じ）
local HATA_IGA = { 36, 40, 60 }
-- 口のまわりの岩の色（明るさ 3 つ）と、草の色 2 つ
local IWA_IRO: { [string]: { number } } = {
	Usui = { 112, 108, 98 },
	Naka = { 92, 89, 82 },
	Koi = { 74, 72, 68 },
	Koke = { 78, 96, 58 },
	Yabu = { 64, 84, 46 },
}
-- 地下道を包む板の色（行灯の当たらない岩の暗さ）
local URA_IRO = { 44, 35, 29 }
-- 草の質感にする色（ほかは岩の質感）
local KUSA: { [string]: boolean } = { Koke = true, Yabu = true }
-- 行灯の紙の色と、明かり（穴の中だけを照らす）
local ANDON = { 255, 196, 120 }
local ANDON_AKARI = { range = 24, brightness = 1.1, color = { 255, 176, 104 } }

-- 建物の、地面に立つ部品の名前の付け替え（Config の Shogai の Tatemono の城の行。当たりを置く部品だけが、この名前になる）
Koga3Shiro.DAI = "ShiroDai"
Koga3Shiro.ASHI = "ShiroAshi"
Koga3Shiro.MIKI = "ShiroMiki"
local TSUKEKAE: { [string]: { [string]: string } } = {
	Monomi = { Ashi = "ShiroAshi", Nuki = "ShiroAshi" },
	Nijuyagura = { Ishigaki = "ShiroDai" },
	Sumiyagura = { Ishigaki = "ShiroDai" },
	Kura = { Ishizue = "ShiroDai" },
	Yashiki = { Ishizue = "ShiroDai" },
	Nagaya = { Ishizue = "ShiroDai" },
	Tenshu = { Ishigaki = "ShiroDai" },
	Matsu = { Miki = "ShiroMiki" },
}
-- まとまりの名前から、末尾の番号や門の名前を除いた種類
local function shuruiOf(group: string): string?
	for shurui in TSUKEKAE do
		if string.sub(group, 1, #shurui) == shurui then
			return shurui
		end
	end
	return nil
end

-- 地下道の、城の石垣の真下の石組み（両脇の 2 段の石と、天井の石の梁 3 本）
local function ishigumi(k: Kumi, chika: Chika.Ichi)
	local i = Koga3Shiro.ISHIGUMI
	local x, y, z, ux, uz = Chika.tenOf(chika, i.s)
	local w = D.wakuOf(k, "ChikadoIshigumi", x, z, math.deg(math.atan2(-ux, -uz)))
	local soko = y - Koga3Chikei.HEIYA
	local iro = { IWA_IRO.Usui, IWA_IRO.Naka, IWA_IRO.Koi }
	-- 石の長さの割り（段ごとに目地をずらす）と、段の下の端・高さ
	local dan = {
		{ shita = -1, takasa = 6.6, wari = { 0.29, 0.21, 0.28, 0.22 } },
		{ shita = 5.5, takasa = 6, wari = { 0.2, 0.3, 0.22, 0.28 } },
	}
	for _, muki in { -1, 1 } do
		for danBan, d in dan do
			local v = -i.nagasa / 2
			for ban, wari in d.wari do
				local nagasa = i.nagasa * wari
				local deru = ((ban + danBan) % 2) * 0.3
				D.hako(
					w,
					"Ishi",
					muki * (i.men + 1.5 - deru),
					soko + d.shita,
					v + nagasa / 2,
					3,
					d.takasa,
					nagasa - 0.15,
					iro[(ban * 2 + danBan + muki) % 3 + 1],
					"Slate"
				)
				v += nagasa
			end
		end
	end
	for ban = -1, 1 do
		D.hako(
			w,
			"IshiHari",
			0,
			soko + chika.takasa - Chika.ARCH - 0.8,
			ban * i.nagasa * 0.36,
			i.men * 2 + 3,
			2.6,
			3.2,
			iro[ban + 2],
			"Slate"
		)
	end
end

-- 地下道のまわりを包む板（カメラが岩に寄った時に、空を見せない）
local function tsutsumi(k: Kumi, chika: Chika.Ichi)
	local h, t = chika.hako, Koga3Shiro.TSUTSUMI
	local w = D.wakuOf(k, "ChikadoTsutsumi", 0, 0, 0)
	local shita = h.soko - Koga3Chikei.HEIYA
	local function ita(x0: number, x1: number, z0: number, z1: number, y0: number, takasa: number)
		if x1 - x0 > 0 and z1 - z0 > 0 then
			D.hako(w, "Ura", (x0 + x1) / 2, y0, (z0 + z1) / 2, x1 - x0, takasa, z1 - z0, URA_IRO, "Slate")
		end
	end
	-- 天井の板の上の端は、区画の床の上の面（地面から HEIYA 下）より少し下
	local ue = -Koga3Chikei.HEIYA - 0.5
	ita(h.x0, h.x0 + t.atsusa, h.z0, h.z1, shita, ue - shita)
	ita(h.x1 - t.atsusa, h.x1, h.z0, h.z1, shita, ue - shita)
	ita(h.x0, h.x1, h.z0, h.z0 + t.atsusa, shita, ue - shita)
	ita(h.x0, h.x1, h.z1 - t.atsusa, h.z1, shita, ue - shita)
	ita(h.x0, h.x1, h.z0, h.z1, shita, t.atsusa)
	-- 天井: 空の見える四角を避けて、南北の帯に分ける
	local sora = table.clone(t.sora)
	table.sort(sora, function(a, b)
		return a.z0 < b.z0
	end)
	local z = h.z0
	for _, s in sora do
		ita(h.x0, h.x1, z, s.z0, ue - 1, 1)
		ita(h.x0, s.x0, s.z0, s.z1, ue - 1, 1)
		ita(s.x1, h.x1, s.z0, s.z1, ue - 1, 1)
		z = s.z1
	end
	ita(h.x0, h.x1, z, h.z1, ue - 1, 1)
end

-- 地下道の支えの木枠・行灯と、両方の口の岩・やぶ
local function chikado(k: Kumi)
	local ki, kiKoi = D.IRO.KI, D.IRO.KI_KOI
	for _, chika in Koga3Chikei.CHIKA do
		-- 柱は岩の面の内に立てる（描かれる穴の幅は、計算の幅 18 より狭い約 14）
		local han = chika.haba / 2 - 3
		for index, waku in Koga3Shiro.CHIKADO do
			local x, y, z, ux, uz = Chika.tenOf(chika, waku.s)
			-- 枠の u が道を横切る向き。高さは地面（Koga3Chikei.HEIYA）から
			local w = D.wakuOf(k, `Chikado{index}`, x, z, math.deg(math.atan2(-ux, -uz)))
			local soko = y - Koga3Chikei.HEIYA
			local ue = soko + chika.takasa - Chika.ARCH
			for _, muki in { -1, 1 } do
				D.bo(w, "Hashira", muki * han, soko - 1, 0, muki * (han - 0.7), ue + 0.4, 0, 1.1, kiKoi, "Wood")
			end
			D.hako(
				w,
				"Hari",
				0,
				ue,
				0,
				han * 2 + 1.6,
				1.1,
				1.3,
				ki,
				"Wood",
				{ roll = if index % 2 == 0 then 1.5 else -1.5 }
			)
			if waku.akari then
				local muki = if index % 2 == 0 then 1 else -1
				local u = muki * (han - 2)
				D.hako(w, "Tsurushi", u, ue - 2.2, 0, 0.15, 2.2, 0.15, kiKoi, "Wood")
				D.hako(
					w,
					"Andon",
					u,
					ue - 4,
					0,
					1.2,
					1.8,
					1.2,
					ANDON,
					"Neon",
					{ transparency = 0.1, akari = ANDON_AKARI }
				)
				D.hako(w, "AndonWaku", u, ue - 2.3, 0, 1.5, 0.25, 1.5, kiKoi, "Wood")
				D.hako(w, "AndonWaku", u, ue - 4.2, 0, 1.5, 0.25, 1.5, kiKoi, "Wood")
			end
		end
	end
	local w = D.wakuOf(k, "ChikadoKuchi", 0, 0, 0)
	for _, chika in Koga3Chikei.CHIKA do
		ishigumi(k, chika)
		tsutsumi(k, chika)
	end
	for _, i in Koga3Shiro.IWA do
		D.hako(w, i[1], i[2], i[4], i[3], i[5], i[6], i[7], IWA_IRO[i[8]], if KUSA[i[8]] then "Grass" else "Slate", {
			yaw = i[9],
			pitch = i[10],
			roll = i[11],
		})
	end
end

-- 門の線ごとの壁・櫓門・篝火・隅櫓と、北の塀・東西の外周の塀
local function jouheki(k: Kumi)
	local hanX = k.kosei.kukakuSizeX / 2
	local sumiBango = 0
	local function sumi(id: string, muki: number, z: number)
		sumiBango += 1
		local group = `Sumiyagura{id}{if muki < 0 then "Nishi" else "Higashi"}`
		D.sumiyagura(
			D.wakuOf(k, group, muki * (hanX - D.SUMI_OKU), z, 0),
			false,
			false,
			if sumiBango % 2 == 0 then 0 else 90
		)
	end
	local kita = Koga3Chikei.KITA_HEI
	local zList = { kita }
	for _, sen in Mon.senOf(k.monList :: any) do
		table.insert(zList, sen.z)
		for _, mon in sen.mon :: { any } do
			D.monKabe(k, mon, {})
			local w = D.wakuOf(k, `Yaguramon{mon.id}`, mon.x, mon.z, 0)
			D.monSode(w, mon.haba / 2)
			D.monYagura(w, mon.haba, Iga2ShinShiro.KABE_TAKASA, false)
			D.monAkari(k, mon)
		end
		sumi(tostring(#zList - 1), -1, sen.z)
		sumi(tostring(#zList - 1), 1, sen.z)
	end
	-- 北の塀
	sumi("Kita", -1, kita)
	sumi("Kita", 1, kita)
	local hashi = hanX - D.SUMI_OKU - 11.5
	for index = 1, 4 do
		local nagasa = hashi * 2 / 4
		D.kabeKesho(D.wakuOf(k, "KabeKitaHei", -hashi + nagasa * (index - 0.5), kita, 0), nagasa)
	end
	-- 東西の外周の塀（隅櫓の間）。野の側には置かない
	table.sort(zList)
	for index = 1, #zList - 1 do
		local z0, z1 = zList[index] + 11.5, zList[index + 1] - 11.5
		local chushin, nagasa = (z0 + z1) / 2, z1 - z0
		D.sotoKabe(k, "SotoKabeHigashi", hanX - 2, chushin, -90, nagasa)
		D.sotoKabe(k, "SotoKabeNishi", -hanX + 2, chushin, 90, nagasa)
	end
end

local function tatemono(k: Kumi)
	for _, t in Koga3Shiro.TATEMONO do
		if t.mono == "Tenshu" then
			D.tenshu(k, t.x, t.z, true)
			continue
		end
		local w = D.wakuOf(k, t.group, t.x, t.z, t.yaw)
		if t.mono == "Monomi" then
			D.monomi(w, 27, false, "Yagura", false)
		elseif t.mono == "Nijuyagura" then
			D.nijuyagura(w, false, false, 0)
		elseif t.mono == "Kura" then
			D.kura(w, false, false, false)
		elseif t.mono == "Yashiki" then
			D.yashiki(w, false, false, false)
		else
			D.nagaya(w, false, false, false)
		end
	end
	for index, m in Koga3Shiro.MATSU do
		D.matsu(D.wakuOf(k, `Matsu{index}`, m[1], m[2], 0), m[3], k.rand)
	end
end

-- 城の中の道の石灯籠と幟（野の道には置かない）
local function michi(k: Kumi)
	local moto = k.suji
	local naka: { any } = {}
	for _, suji in moto do
		local soto = false
		for _, ten in suji.ten do
			soto = soto or ten.z > 440
		end
		if not soto then
			table.insert(naka, suji)
		end
	end
	k.suji = naka
	D.michiAkari(k)
	k.suji = moto
	-- 灯らない石灯籠は外す（部品の数を減らす）
	local tomoru: { [string]: boolean } = {}
	for _, buhin in k.list do
		if buhin.akari then
			tomoru[buhin.group] = true
		end
	end
	local nokori: { Buhin } = {}
	for _, buhin in k.list do
		if string.sub(buhin.group, 1, 4) ~= "Toro" or tomoru[buhin.group] then
			table.insert(nokori, buhin)
		end
	end
	k.list = nokori
end

-- 城の部品の並び（高さは地面から）
function Koga3Shiro.buhinOf(kosei: Kosei): { Buhin }
	local k = D.kumiOf(kosei, 695)
	k.honoo = table.clone(Koga3Shiro.HONOO) :: any
	k.akari = { Toro = Koga3Shiro.TORO }
	jouheki(k)
	chikado(k)
	tatemono(k)
	michi(k)
	for _, buhin in k.list do
		local shurui = shuruiOf(buhin.group)
		local tsukekae = if shurui then TSUKEKAE[shurui] else nil
		if tsukekae then
			-- 同じ名前の 2 つ目からは、末尾に番号が付いている
			local moto, bango = string.match(buhin.name, "^(%a+)(%d*)$")
			local atarashii = if moto then tsukekae[moto] else nil
			if atarashii then
				buhin.name = atarashii .. (bango or "")
			end
		elseif buhin.name == "Nuno" then
			buhin.color = HATA_IGA
		end
	end
	return k.list
end

return Koga3Shiro
