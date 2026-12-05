--!strict
-- 伊賀3「甲賀の城 総攻め」（Iga3）の遠景の部品の並び（#350。本人 2026-12-05「背景や小物等、限界までこだわってめっちゃ
-- きれいにして」）。Roblox に依存しない。区画（800 × 1000）の外に、北（城の後ろ）へ甲賀の山並み、南（本陣の後ろ）へ伊賀の山、
-- 東西へ里山と段々畑・城下の屋根・田畑を、部品だけで組む（絵・地形・空の箱は使わない）。
--
-- 城の見た目の表（Iga3Shiro.luau）とは別の表（城の部品は区画の中に収める決まりで、数と版の検査も別）。プレースへ置くのは
-- 道具 tools/place/iga3_kukaku.luau で、区画のフォルダの下に Model 1 つ（MODEL）にまとめる。サーバーが作る灰箱の区画には
-- 付けない（マップはプレースで持つ）。
--
-- 決まり
-- - どの部品も区画の外（水平の箱が区画にかからない）。歩けない・当たりなし・影を落とさない（置く道具が、Anchored・
--   CanCollide・CanTouch・CanQuery・CastShadow を切る）。夕暮れの低い日で、西の山の影が戦場を覆わないように
-- - ほかの区画（伊賀2 は南へ 2000、伊賀4 は北へ 2400）の範囲から 1024 以上離す（区画の縁から北へ HIROGARI.kita、
--   南へ HIROGARI.minami まで）
-- - 山は、くさび 2 枚（頂へ上がる左右の斜面）の重なり。近い層ほど濃い青緑、遠い層ほど淡い灰（Lighting の Atmosphere の霞と
--   空になじむ。昼 → 夕暮れは霞の色が替わる。#341）。層ごとに高さと奥行きを変え、頂を左右へずらして稜線を重ねる
-- - 歩く所からは、外周の壁（上の端 26.6）と柵（19）・城の建物の上に、山の上の方だけが見える。高さは、本陣から北・本丸から
--   南・西曲輪から西の画に稜線が入るように決めた（検査 Iga3Shiro.spec.luau が、城の部品と道の障壁を遮る物に数えて確かめる）
-- - 東西の里は、外周の壁の向こうで地面が見えないので、里山の斜面の段々畑と、その上の城下の屋根（壁の上に見える高さ）で
--   見せる。壁のすぐ外の田畑（平たい板）は、高い所から見た時のため

local Iga2ShinShiro = require("./Iga2ShinShiro")

local Iga3Enkei = {}

Iga3Enkei.VERSION = "2026-12-06.1"
Iga3Enkei.STAGE = "Iga3"
-- 区画のフォルダの下に置く Model の名前と、印の Attribute
Iga3Enkei.MODEL = "Enkei"
Iga3Enkei.MARK = "Iga3Enkei"
-- 部品の数の上限（#350 の目安）
Iga3Enkei.BUHIN_MAX = 150
-- 区画の大きさ（配置の構成 Haichi.luau の Iga3 の区画と同じ値。検査が照らす）
Iga3Enkei.KUKAKU = { sizeX = 800, sizeZ = 1000 }
-- 区画の縁から、遠景を置いてよい限り（北・南・東西）。ほかの区画の範囲から 1024 以上離れる（検査が配置の構成から確かめる）
Iga3Enkei.HIROGARI = { kita = 1300, minami = 1300, yoko = 1000 }
-- 山の足もとを床の上の面より下へ沈める深さ（高い所から見ても、足もとが浮いて見えない）
Iga3Enkei.SHIZUMI = 6

-- 層の色と材質（1 が近い）
Iga3Enkei.SO = {
	{ color = { 92, 118, 100 }, material = "Grass" },
	{ color = { 112, 136, 124 }, material = "Grass" },
	{ color = { 138, 156, 152 }, material = "Grass" },
} :: { { color: { number }, material: string } }

-- 山。muki は区画から見た向き（N・S・E・W）。ichi は稜線に沿う位置（N・S は x、E・W は z）、oku は区画の縁から山の真ん中
-- までの距離、hidari・migi は頂から左右の裾までの幅（ichi の小さい側が hidari）、takasa は頂の高さ、okuyuki は奥行き、
-- so は層、mawashi は頂を軸に回す角度（度）
export type Yama = {
	muki: string,
	ichi: number,
	oku: number,
	hidari: number,
	migi: number,
	takasa: number,
	okuyuki: number,
	so: number,
	mawashi: number,
}
Iga3Enkei.YAMA = {
	-- 北: 甲賀の山並み（城の後ろ）。近い層・中の層・遠い層
	{ muki = "N", ichi = -560, oku = 120, hidari = 230, migi = 200, takasa = 150, okuyuki = 140, so = 1, mawashi = 8 },
	{ muki = "N", ichi = -250, oku = 110, hidari = 190, migi = 240, takasa = 185, okuyuki = 140, so = 1, mawashi = -6 },
	{ muki = "N", ichi = 60, oku = 130, hidari = 260, migi = 210, takasa = 165, okuyuki = 150, so = 1, mawashi = 4 },
	{ muki = "N", ichi = 360, oku = 115, hidari = 200, migi = 250, takasa = 195, okuyuki = 140, so = 1, mawashi = -10 },
	{ muki = "N", ichi = 660, oku = 125, hidari = 220, migi = 190, takasa = 150, okuyuki = 140, so = 1, mawashi = 7 },
	{ muki = "N", ichi = -700, oku = 330, hidari = 280, migi = 260, takasa = 230, okuyuki = 160, so = 2, mawashi = -5 },
	{ muki = "N", ichi = -330, oku = 350, hidari = 300, migi = 280, takasa = 270, okuyuki = 170, so = 2, mawashi = 6 },
	{ muki = "N", ichi = 40, oku = 340, hidari = 260, migi = 300, takasa = 250, okuyuki = 160, so = 2, mawashi = -4 },
	{ muki = "N", ichi = 420, oku = 350, hidari = 320, migi = 270, takasa = 285, okuyuki = 170, so = 2, mawashi = 5 },
	{ muki = "N", ichi = 760, oku = 330, hidari = 260, migi = 240, takasa = 225, okuyuki = 160, so = 2, mawashi = -7 },
	{ muki = "N", ichi = -930, oku = 560, hidari = 300, migi = 300, takasa = 290, okuyuki = 170, so = 3, mawashi = 5 },
	{ muki = "N", ichi = -520, oku = 560, hidari = 380, migi = 340, takasa = 330, okuyuki = 180, so = 3, mawashi = 3 },
	{ muki = "N", ichi = -60, oku = 580, hidari = 400, migi = 380, takasa = 360, okuyuki = 180, so = 3, mawashi = -3 },
	{ muki = "N", ichi = 420, oku = 560, hidari = 360, migi = 400, takasa = 340, okuyuki = 180, so = 3, mawashi = 4 },
	{ muki = "N", ichi = 860, oku = 560, hidari = 300, migi = 280, takasa = 300, okuyuki = 170, so = 3, mawashi = -4 },
	-- 南: 伊賀の山（本陣の後ろ）。本丸から南を見て、本丸門の線の壁の上に遠い層の稜線が出る高さ
	{ muki = "S", ichi = -760, oku = 120, hidari = 220, migi = 200, takasa = 150, okuyuki = 140, so = 1, mawashi = 5 },
	{ muki = "S", ichi = -420, oku = 110, hidari = 220, migi = 200, takasa = 160, okuyuki = 140, so = 1, mawashi = 6 },
	{ muki = "S", ichi = -60, oku = 120, hidari = 240, migi = 230, takasa = 190, okuyuki = 150, so = 1, mawashi = -5 },
	{ muki = "S", ichi = 330, oku = 110, hidari = 210, migi = 240, takasa = 170, okuyuki = 140, so = 1, mawashi = 8 },
	{ muki = "S", ichi = 680, oku = 120, hidari = 220, migi = 200, takasa = 150, okuyuki = 140, so = 1, mawashi = -6 },
	{ muki = "S", ichi = -620, oku = 320, hidari = 300, migi = 260, takasa = 270, okuyuki = 160, so = 2, mawashi = -4 },
	{ muki = "S", ichi = -200, oku = 340, hidari = 280, migi = 300, takasa = 300, okuyuki = 170, so = 2, mawashi = 5 },
	{ muki = "S", ichi = 240, oku = 330, hidari = 300, migi = 280, takasa = 285, okuyuki = 160, so = 2, mawashi = -5 },
	{ muki = "S", ichi = 650, oku = 330, hidari = 280, migi = 260, takasa = 265, okuyuki = 160, so = 2, mawashi = 4 },
	{ muki = "S", ichi = -640, oku = 540, hidari = 380, migi = 360, takasa = 390, okuyuki = 180, so = 3, mawashi = 3 },
	{ muki = "S", ichi = 60, oku = 560, hidari = 400, migi = 380, takasa = 400, okuyuki = 180, so = 3, mawashi = -3 },
	{ muki = "S", ichi = 700, oku = 540, hidari = 360, migi = 360, takasa = 385, okuyuki = 180, so = 3, mawashi = 4 },
	-- 西: 里山（段々畑と屋根の後ろ）
	{ muki = "W", ichi = -330, oku = 250, hidari = 190, migi = 170, takasa = 120, okuyuki = 130, so = 1, mawashi = 6 },
	{ muki = "W", ichi = -40, oku = 270, hidari = 200, migi = 210, takasa = 140, okuyuki = 140, so = 1, mawashi = -5 },
	{ muki = "W", ichi = 300, oku = 250, hidari = 190, migi = 200, takasa = 115, okuyuki = 130, so = 1, mawashi = 4 },
	{ muki = "W", ichi = -180, oku = 470, hidari = 300, migi = 280, takasa = 210, okuyuki = 160, so = 2, mawashi = -4 },
	{ muki = "W", ichi = 230, oku = 480, hidari = 280, migi = 300, takasa = 230, okuyuki = 160, so = 2, mawashi = 5 },
	-- 東: 里山
	{ muki = "E", ichi = -320, oku = 260, hidari = 180, migi = 190, takasa = 125, okuyuki = 130, so = 1, mawashi = -6 },
	{ muki = "E", ichi = 0, oku = 260, hidari = 210, migi = 200, takasa = 135, okuyuki = 140, so = 1, mawashi = 5 },
	{ muki = "E", ichi = 320, oku = 250, hidari = 200, migi = 180, takasa = 115, okuyuki = 130, so = 1, mawashi = -4 },
	{ muki = "E", ichi = -200, oku = 480, hidari = 280, migi = 300, takasa = 220, okuyuki = 160, so = 2, mawashi = 4 },
	{ muki = "E", ichi = 220, oku = 470, hidari = 300, migi = 280, takasa = 205, okuyuki = 160, so = 2, mawashi = -5 },
} :: { Yama }

-- 段々畑（東西の里山の手前の斜面）。ichi は真ん中の z、oku は区画の縁からいちばん手前の段の手前の面までの距離、haba は幅、
-- dan は段の数、takasa・okuyuki は 1 段の高さと奥行き
export type Tanada = {
	muki: string,
	ichi: number,
	oku: number,
	haba: number,
	dan: number,
	takasa: number,
	okuyuki: number,
}
Iga3Enkei.TANADA = {
	{ muki = "W", ichi = -150, oku = 70, haba = 230, dan = 4, takasa = 13, okuyuki = 26 },
	{ muki = "W", ichi = 190, oku = 80, haba = 210, dan = 4, takasa = 12, okuyuki = 26 },
	{ muki = "E", ichi = -170, oku = 80, haba = 220, dan = 4, takasa = 12, okuyuki = 26 },
	{ muki = "E", ichi = 160, oku = 70, haba = 230, dan = 4, takasa = 13, okuyuki = 26 },
} :: { Tanada }
-- 段々畑の段の色（下から順に繰り返す。稲田の黄緑・畑の緑・刈り田の枯れ色）
Iga3Enkei.TANADA_IRO = { { 150, 158, 96 }, { 126, 146, 96 }, { 170, 160, 112 } }

-- 城下の屋根（段々畑のいちばん上の段に並ぶ家。体 1 と切妻の屋根 2）。ichi は家の真ん中の z を、段々畑の真ん中からずらす値
Iga3Enkei.IE = {
	ZURE = { -70, -24, 30, 78 },
	HABA = { 34, 28, 36, 30 },
	KARADA = 9,
	YANE = 9,
	OKUYUKI = 20,
	KARADA_IRO = { 172, 168, 158 },
	YANE_IRO = { 86, 90, 98 },
}

-- 壁のすぐ外の田畑（平たい板）。区画の縁から oku 離れた所から、幅 haba の帯を、南北に 3 枚（色を替える）
Iga3Enkei.TA = { oku = 6, haba = 60, ue = 0.2 }

export type Buhin = Iga2ShinShiro.Buhin

local function round(value: number): number
	return math.floor(value * 1000 + 0.5) / 1000
end

-- 向き muki の、区画の縁（中心からの距離）・稜線に沿う向き (lx, lz)・区画から離れる向き (ox, oz)・左の斜面のくさびの yaw
-- （高い端が頂を向く。くさびはローカルの +Z の側が高い端で、Ry(yaw) でローカルの +Z は (sin yaw, 0, cos yaw) を向く）
local function mukiOf(muki: string): (number, number, number, number, number, number)
	local hanX, hanZ = Iga3Enkei.KUKAKU.sizeX / 2, Iga3Enkei.KUKAKU.sizeZ / 2
	if muki == "N" then
		return hanZ, 1, 0, 0, -1, 90
	elseif muki == "S" then
		return hanZ, 1, 0, 0, 1, 90
	elseif muki == "W" then
		return hanX, 0, 1, -1, 0, 0
	end
	return hanX, 0, 1, 1, 0, 0
end

-- 部品の並びを組む（Roblox に依存しない。位置は区画の中心からの x・z と、床の上の面からの高さ y）
function Iga3Enkei.buhinOf(): { Buhin }
	local list: { Buhin } = {}
	local kazu: { [string]: number } = {}
	local function oku(
		name: string,
		x: number,
		y: number,
		z: number,
		sx: number,
		sy: number,
		sz: number,
		yaw: number,
		color: { number },
		material: string,
		shape: string?
	)
		local n = (kazu[name] or 0) + 1
		kazu[name] = n
		table.insert(list, {
			group = Iga3Enkei.MODEL,
			name = if n > 1 then `{name}{n}` else name,
			x = round(x),
			y = round(y),
			z = round(z),
			sx = round(sx),
			sy = round(sy),
			sz = round(sz),
			yaw = round(yaw),
			color = color,
			material = material,
			shape = shape,
		})
	end
	local shizumi = Iga3Enkei.SHIZUMI

	-- 山: 頂へ上がる左右のくさび 2 枚。頂を軸に mawashi だけ回す
	for _, yama in Iga3Enkei.YAMA do
		local fuchi, lx, lz, ox, oz, yawHidari = mukiOf(yama.muki)
		local so = Iga3Enkei.SO[yama.so]
		-- 頂の真下
		local px = lx * yama.ichi + ox * (fuchi + yama.oku)
		local pz = lz * yama.ichi + oz * (fuchi + yama.oku)
		local rad = math.rad(yama.mawashi)
		local c, s = math.cos(rad), math.sin(rad)
		for _, gawa in { -1, 1 } do
			local haba = if gawa < 0 then yama.hidari else yama.migi
			-- 頂から斜面の真ん中へ（稜線に沿って gawa の側へ haba の半分）。Ry(mawashi) で回す
			local dx, dz = lx * gawa * haba / 2, lz * gawa * haba / 2
			local rx, rz = dx * c + dz * s, -dx * s + dz * c
			oku(
				`Yama{yama.muki}`,
				px + rx,
				(yama.takasa + shizumi) / 2 - shizumi,
				pz + rz,
				yama.okuyuki,
				yama.takasa + shizumi,
				haba,
				(if gawa < 0 then yawHidari else yawHidari + 180) + yama.mawashi,
				so.color,
				so.material,
				"Wedge"
			)
		end
	end

	-- 段々畑と、その上の城下の屋根
	local I = Iga3Enkei.IE
	for _, tanada in Iga3Enkei.TANADA do
		local fuchi, lx, lz, ox, oz = mukiOf(tanada.muki)
		for dan = 1, tanada.dan do
			local d = fuchi + tanada.oku + (dan - 0.5) * tanada.okuyuki
			local takasa = dan * tanada.takasa
			local iro = Iga3Enkei.TANADA_IRO[(dan - 1) % #Iga3Enkei.TANADA_IRO + 1]
			oku(
				`Tanada{tanada.muki}`,
				lx * tanada.ichi + ox * d,
				(takasa + shizumi) / 2 - shizumi,
				lz * tanada.ichi + oz * d,
				if lx ~= 0 then tanada.haba else tanada.okuyuki,
				takasa + shizumi,
				if lx ~= 0 then tanada.okuyuki else tanada.haba,
				0,
				iro,
				"Grass"
			)
		end
		-- 屋根（いちばん上の段の上。棟は稜線に沿い、手前の流れが区画を向く）
		local y0 = tanada.dan * tanada.takasa
		local d = fuchi + tanada.oku + (tanada.dan - 0.5) * tanada.okuyuki
		for index, zure in I.ZURE do
			local haba = I.HABA[index]
			local x, z = lx * (tanada.ichi + zure) + ox * d, lz * (tanada.ichi + zure) + oz * d
			oku(
				`Ie{tanada.muki}`,
				x,
				y0 + I.KARADA / 2,
				z,
				if lx ~= 0 then haba else I.OKUYUKI,
				I.KARADA,
				if lx ~= 0 then I.OKUYUKI else haba,
				0,
				I.KARADA_IRO,
				"Plaster"
			)
			-- 切妻の屋根 2 枚（高い端を棟へ。手前の流れは区画から離れる向きが高い端）
			local yawOku = math.deg(math.atan2(ox, oz))
			for _, gawa in { -1, 1 } do
				local nagare = I.OKUYUKI / 2 + 2
				oku(
					`Yane{tanada.muki}`,
					x + ox * gawa * nagare / 2,
					y0 + I.KARADA + I.YANE / 2,
					z + oz * gawa * nagare / 2,
					haba + 4,
					I.YANE,
					nagare,
					if gawa < 0 then yawOku else yawOku + 180,
					I.YANE_IRO,
					"Slate",
					"Wedge"
				)
			end
		end
	end

	-- 壁のすぐ外の田畑（東西。平たい板を南北に 3 枚）
	local T = Iga3Enkei.TA
	local hanZ = Iga3Enkei.KUKAKU.sizeZ / 2
	for _, muki in { "W", "E" } do
		local fuchi, _, _, ox = mukiOf(muki)
		for index = 1, 3 do
			local nagasa = hanZ * 2 / 3
			oku(
				`Ta{muki}`,
				ox * (fuchi + T.oku + T.haba / 2),
				T.ue - 0.5,
				-hanZ + (index - 0.5) * nagasa,
				T.haba,
				1,
				nagasa,
				0,
				Iga3Enkei.TANADA_IRO[(index + (if muki == "W" then 0 else 1)) % #Iga3Enkei.TANADA_IRO + 1],
				"Grass"
			)
		end
	end
	return list
end

return Iga3Enkei
