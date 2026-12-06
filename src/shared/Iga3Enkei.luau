--!strict
-- 伊賀3「甲賀の城 総攻め」（Iga3）の遠景の部品の並び（#350・#370）。区画（800 × 1000）の外の、東西の里の段々畑のいちばん上の
-- 段に並ぶ城下の家（体 1 と切妻の屋根 2）。
--
-- 山・丘・段々畑・田畑は、伊賀1 と同じ仕組みの地形と林（Iga3Chikei.luau。#370）で描く。#350 のくさびの山・段々畑の箱・
-- 田畑の板（部品 96）は外した（くさびの山は平らな板に見えた。本人 2026-12-06「背景の山がしょぼい」）。段々畑の形（TANADA）は
-- 地形の高さの図が読み、家はその上に載る。
--
-- 城の見た目の表（Iga3Shiro.luau）とは別の表（城の部品は区画の中に収める決まりで、数と版の検査も別）。プレースへ置くのは
-- 道具 tools/place/iga3_kukaku.luau（区画と一緒に置く）と tools/place/iga3_keshiki.luau（地形を描くときに前の遠景を控えへ
-- 移して置き直す）で、どちらも kumu で区画のフォルダの下に Model 1 つ（MODEL）にまとめる。サーバーが作る灰箱の区画には
-- 付けない（マップはプレースで持つ）。
--
-- 決まり
-- - どの部品も区画の外（水平の箱が区画にかからない）。歩けない・当たりなし・影を落とさない（kumu が、Anchored・
--   CanCollide・CanTouch・CanQuery・CastShadow を切る）
-- - ほかの区画（伊賀2 は南へ 2000、伊賀4 は北へ 2400）の範囲から 1024 以上離す
-- - 家は段々畑のいちばん上の段（地形の平らな所）の上。歩く所からは、外周の壁（上の端 24）の上に屋根が見える。西の段々畑は、
--   夕暮れの低い日で地形の影が戦場へ伸びないよう、東より低い（Iga3Chikei の影の上限）

local Iga2ShinShiro = require("./Iga2ShinShiro")

local Iga3Enkei = {}

Iga3Enkei.VERSION = "2026-12-06.2"
Iga3Enkei.STAGE = "Iga3"
-- 区画のフォルダの下に置く Model の名前と、印の Attribute
Iga3Enkei.MODEL = "Enkei"
Iga3Enkei.MARK = "Iga3Enkei"
-- 部品の数の上限
Iga3Enkei.BUHIN_MAX = 60
-- 区画の大きさ（配置の構成 Haichi.luau の Iga3 の区画と同じ値。検査が照らす）
Iga3Enkei.KUKAKU = { sizeX = 800, sizeZ = 1000 }
-- 区画の縁から、遠景を置いてよい限り（北・南・東西）。ほかの区画の範囲から 1024 以上離れる（検査が配置の構成から確かめる）
Iga3Enkei.HIROGARI = { kita = 1300, minami = 1300, yoko = 1000 }

-- 段々畑（東西の里山の手前の斜面。地形の高さの図 Iga3Chikei が段を描く）。ichi は真ん中の z、oku は区画の縁からいちばん手前の
-- 段の手前の縁までの距離、haba は幅、dan は段の数、takasa・okuyuki は 1 段の高さと奥行き。西は夕暮れの影のため低い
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
	{ muki = "W", ichi = -150, oku = 70, haba = 230, dan = 4, takasa = 7, okuyuki = 26 },
	{ muki = "W", ichi = 190, oku = 80, haba = 210, dan = 4, takasa = 7, okuyuki = 26 },
	{ muki = "E", ichi = -170, oku = 80, haba = 220, dan = 4, takasa = 12, okuyuki = 26 },
	{ muki = "E", ichi = 160, oku = 70, haba = 230, dan = 4, takasa = 13, okuyuki = 26 },
} :: { Tanada }

-- 城下の家（段々畑のいちばん上の段に並ぶ。体 1 と切妻の屋根 2）。ZURE は家の真ん中の z を、段々畑の真ん中からずらす値
Iga3Enkei.IE = {
	ZURE = { -70, -24, 30, 78 },
	HABA = { 34, 28, 36, 30 },
	KARADA = 9,
	YANE = 9,
	OKUYUKI = 20,
	KARADA_IRO = { 172, 168, 158 },
	YANE_IRO = { 86, 90, 98 },
}

export type Buhin = Iga2ShinShiro.Buhin

local function round(value: number): number
	return math.floor(value * 1000 + 0.5) / 1000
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

	-- 段々畑のいちばん上の段の上の家。棟は東西の壁に沿い、切妻の流れは区画の側と外の側へ下がる
	local I = Iga3Enkei.IE
	local hanX = Iga3Enkei.KUKAKU.sizeX / 2
	for _, tanada in Iga3Enkei.TANADA do
		local ox = if tanada.muki == "W" then -1 else 1
		local y0 = tanada.dan * tanada.takasa
		local x = ox * (hanX + tanada.oku + (tanada.dan - 0.5) * tanada.okuyuki)
		for index, zure in I.ZURE do
			local haba = I.HABA[index]
			local z = tanada.ichi + zure
			oku(`Ie{tanada.muki}`, x, y0 + I.KARADA / 2, z, I.OKUYUKI, I.KARADA, haba, 0, I.KARADA_IRO, "Plaster")
			-- 切妻の屋根 2 枚（くさびの高い端を棟へ）
			local yawOku = math.deg(math.atan2(ox, 0))
			for _, gawa in { -1, 1 } do
				local nagare = I.OKUYUKI / 2 + 2
				oku(
					`Yane{tanada.muki}`,
					x + ox * gawa * nagare / 2,
					y0 + I.KARADA + I.YANE / 2,
					z,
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
	return list
end

-- Roblox の型（呼ぶ側が渡す）
export type Api = { Instance: any, Vector3: any, CFrame: any, Color3: any, Enum: any }

-- 遠景を親なしの Model で組む。chushin は区画の中心（ワールド）、streaming は読み込み方（"Persistent"・"LevelOfDetail"・
-- "Atomic"）。部品の数も返す。どの部品も見た目だけで、影を落とさない
function Iga3Enkei.kumu(api: Api, chushin: { x: number, z: number }, streaming: string): (any, number)
	local Enum = api.Enum
	local model = api.Instance.new("Model")
	model.Name = Iga3Enkei.MODEL
	model:SetAttribute(Iga3Enkei.MARK, Iga3Enkei.VERSION)
	model:SetAttribute("Streaming", streaming)
	model.ModelStreamingMode = if streaming == "Persistent"
		then Enum.ModelStreamingMode.Persistent
		else Enum.ModelStreamingMode.Atomic
	if streaming == "LevelOfDetail" then
		model.LevelOfDetail = Enum.ModelLevelOfDetail.StreamingMesh
	end
	local kazu = 0
	for _, buhin in Iga3Enkei.buhinOf() do
		local part = api.Instance.new("Part")
		part.Name = buhin.name
		if buhin.shape and buhin.shape ~= "Block" then
			part.Shape = (Enum.PartType :: any)[buhin.shape]
		end
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Size = api.Vector3.new(buhin.sx, buhin.sy, buhin.sz)
		part.CFrame = api.CFrame.new(chushin.x + buhin.x, buhin.y, chushin.z + buhin.z)
			* api.CFrame.Angles(0, math.rad(buhin.yaw), 0)
		part.Color = api.Color3.fromRGB(buhin.color[1], buhin.color[2], buhin.color[3])
		part.Material = (Enum.Material :: any)[buhin.material]
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = model
		kazu += 1
	end
	model:SetAttribute("Kazu", kazu)
	return model, kazu
end

return Iga3Enkei
