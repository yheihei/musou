--!strict
-- 渡し船（#668。甲賀2 で、コンガが探してきた船で撤退する）の計算。Roblox の API は使わない。動かすのは FuneService、
-- 数値は Config.luau の Fune 節。
--
-- - tsukuOf: 着く所と来る向き。川の四角（Haichi の kawa）と、岸の点（段の効果の欄 ichi）から決める。船は川に沿わせ、岸に横付けする。
--   来るのは、着く所から遠い側の川の端の方から
-- - nokoriOf: 動き出してから t 秒の、着く所までの残りの距離。着く所で止まるように、だんだん遅くなる
-- - buhinOf: 船の部品の並び。zaOf: 船の上の立ち位置
--
-- 船の座標は、真ん中の水面が (0, 0, 0)、舳先が -z、右舷が +x

local Butai = require("./Butai")
local Config = require("./Config")
local Kawa = require("./Kawa")

export type Tsuku = {
	-- 船の真ん中の着く所
	x: number,
	z: number,
	-- 着く所から見た、来る方の向き（長さ 1）と、来る方の川の端までに船が下がれる距離
	kuruX: number,
	kuruZ: number,
	kuruMax: number,
	-- 着く所から見た、横付けする岸の向き（長さ 1）
	kishiX: number,
	kishiZ: number,
}

-- 船の部品 1 つ。x・y・z は中心、pitch は横（x）の軸まわりの傾き（度。正で舳先側が上がる）
export type Buhin = {
	name: string,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	pitch: number,
	color: { number },
	material: string,
}

-- 船の上の立ち位置（足の裏）
export type Za = { x: number, y: number, z: number }

local Fune = {}

-- 点から四角までの距離（中なら 0）
local function kyoriOf(ten: Butai.Point, s: Kawa.Shikaku): number
	local dx = math.max(math.abs(ten.x - s.x) - s.sizeX / 2, 0)
	local dz = math.max(math.abs(ten.z - s.z) - s.sizeZ / 2, 0)
	return math.sqrt(dx * dx + dz * dz)
end

-- 岸の点 ichi にいちばん近い川の、着く所と来る向き。川が無ければ nil
function Fune.tsukuOf(ichi: Butai.Point, kawa: { Kawa.Shikaku }): Tsuku?
	local chikai: Kawa.Shikaku? = nil
	for _, shikaku in kawa do
		if not chikai or kyoriOf(ichi, shikaku) < kyoriOf(ichi, chikai) then
			chikai = shikaku
		end
	end
	if not chikai then
		return nil
	end
	local p = Config.Fune
	-- 川の長い方に沿う（a が川に沿う向き、b が岸から岸への向き）
	local yoko = chikai.sizeX >= chikai.sizeZ
	local a, b = ichi.x - chikai.x, ichi.z - chikai.z
	local nagasa, haba = chikai.sizeX, chikai.sizeZ
	if not yoko then
		a, b = b, a
		nagasa, haba = haba, nagasa
	end
	local hashi = math.max(nagasa / 2 - p.Nagasa / 2, 0)
	local ta = math.clamp(a, -hashi, hashi)
	local kishi = if b < 0 then -1 else 1
	local tb = kishi * math.max(haba / 2 - p.KishiSuki - p.Haba / 2, 0)
	-- 遠い方の端から来る（橋で切れた川なら、橋と反対の端。着く所がちょうど真ん中なら + の方）
	local kuru = if ta > 0 then -1 else 1
	local function modosu(va: number, vb: number): (number, number)
		if yoko then
			return va, vb
		end
		return vb, va
	end
	local x, z = modosu(ta, tb)
	local kuruX, kuruZ = modosu(kuru, 0)
	local kishiX, kishiZ = modosu(0, kishi)
	return {
		x = chikai.x + x,
		z = chikai.z + z,
		kuruX = kuruX,
		kuruZ = kuruZ,
		kuruMax = hashi + math.abs(ta),
		kishiX = kishiX,
		kishiZ = kishiZ,
	}
end

-- 船が来る距離（川の端からはみ出さない）
function Fune.kuruKyoriOf(tsuku: Tsuku): number
	return math.min(Config.Fune.Kuru, tsuku.kuruMax)
end

-- 動き出してから t 秒の、着く所までの残りの距離（始めが kyori、TsukuByo 秒で 0）
function Fune.nokoriOf(kyori: number, t: number): number
	local wari = math.clamp(t / Config.Fune.TsukuByo, 0, 1)
	return kyori * (1 - wari) * (1 - wari)
end

local ITA = { 126, 94, 60 }
local ITA_KOI = { 108, 78, 49 }
local KI = { 84, 60, 40 }
local FUNABERI = { 142, 108, 70 }

-- 敷板（立つ面）の、水面からの高さ
Fune.YUKA = 0.7

-- 船の部品の並び（平たい木の和船。岸の人がひっかからないよう、当たりはどれにも付けない）
function Fune.buhinOf(): { Buhin }
	local nagasa, haba = Config.Fune.Nagasa, Config.Fune.Haba
	local list: { Buhin } = {}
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
		pitch: number?
	)
		table.insert(list, {
			name = name,
			x = x,
			y = y,
			z = z,
			sx = sx,
			sy = sy,
			sz = sz,
			pitch = pitch or 0,
			color = color,
			material = material,
		})
	end
	-- 胴（まっすぐな所）と、反り上がる舳先・艫
	local sori = 6
	local dou = nagasa - sori * 2
	local yuka = Fune.YUKA
	oku("Soko", 0, yuka - 0.9, 0, haba - 1, 0.8, dou, KI, "Wood")
	local kazu = 4
	local w = (haba - 1) / kazu
	for index = 1, kazu do
		oku(
			"Shikiita",
			-(haba - 1) / 2 + w * (index - 0.5),
			yuka - 0.25,
			0,
			w - 0.08,
			0.5,
			dou,
			if index % 2 == 0 then ITA_KOI else ITA,
			"WoodPlanks"
		)
	end
	for _, gawa in { -1, 1 } do
		local x = gawa * (haba / 2 - 0.35)
		oku("Tana", x, yuka + 0.45, 0, 0.7, 2.3, dou, ITA_KOI, "WoodPlanks")
		oku("Funaberi", x, yuka + 1.7, 0, 1.1, 0.35, dou + 0.6, FUNABERI, "Wood")
	end
	-- 舳先は長く、艫は短く反る
	for _, hashi in { { muki = -1, kaku = 17, takasa = 1.1 }, { muki = 1, kaku = -11, takasa = 0.7 } } do
		local z = hashi.muki * (dou / 2 + sori / 2 - 0.2)
		oku("SoriIta", 0, yuka - 0.35 + hashi.takasa, z, haba - 1.6, 0.7, sori + 0.6, ITA, "WoodPlanks", hashi.kaku)
		for _, gawa in { -1, 1 } do
			oku(
				"SoriTana",
				gawa * (haba / 2 - 0.75),
				yuka + 0.7 + hashi.takasa,
				z,
				0.7,
				1.9,
				sori + 0.6,
				ITA_KOI,
				"WoodPlanks",
				hashi.kaku
			)
		end
	end
	oku("Miyoshi", 0, yuka + 2.3, -(nagasa / 2 - 0.3), haba - 2.4, 1.3, 0.9, KI, "Wood", 17)
	oku("Todate", 0, yuka + 1.5, nagasa / 2 - 0.3, haba - 1.6, 1.5, 0.7, KI, "Wood", -11)
	-- 船梁（舷から舷へ渡した木。立ち位置の間に置く）
	for _, z in { -10.5, 0, 9 } do
		oku("Funabari", 0, yuka + 1.25, z, haba - 0.8, 0.5, 0.8, KI, "Wood")
	end
	-- 艫の櫓（水へ斜めに入る）
	oku("Ro", haba / 2 - 2.2, yuka + 1.6, nagasa / 2 + 1.5, 0.45, 0.45, 13, FUNABERI, "Wood", 24)
	oku("RoHa", haba / 2 - 2.2, yuka - 1.6, nagasa / 2 + 8.4, 1.3, 0.25, 4.5, ITA, "Wood", 24)
	return list
end

-- 乗った順の立ち位置。1 人目（船を連れてきた将）が艫の櫓のそばに立つ。定員を超えた分は、前の人の間へ順に重ねる
local ZA = { { 2, 11 }, { -2.8, -6.5 }, { 2.8, -4 }, { -2.8, 4 }, { 2.8, 5.5 } }
Fune.TEIIN = #ZA

function Fune.zaOf(ban: number): Za
	local za = ZA[(ban - 1) % #ZA + 1]
	return { x = za[1], y = Fune.YUKA, z = za[2] }
end

return Fune
