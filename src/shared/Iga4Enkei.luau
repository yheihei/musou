--!strict
-- 伊賀4「雑賀の山の決戦」（Iga4）の遠景の部品の並び（#401）。持ち方は伊賀3 の遠景（Iga3Enkei.luau。#350）と同じで、区画の
-- フォルダの下の Model 1 つ（MODEL）にまとめ、Persistent で読み込む。Roblox に依存しない（組む時だけ、呼ぶ側が Roblox の
-- 型を渡す）。
--
-- 何を置くか: 山並みの身代わりと、地形の下の下地。
-- - 伊賀4 の山は地形（Iga4Chikei.luau。#400）で描くが、地形の読み込みは操作キャラから 1024 まで。連合の本陣から北を見ると、
--   本山の背の峰（頂 400〜480。本陣から 1300〜1570）が読み込まれず、見えている稜線は仰角 7〜15 度で止まる（峰まで
--   読み込まれていれば 16 度前後）。西の尾根から東・東の山から西・本山の上から南も同じで、平野の向こうの山が欠ける。
-- - 身代わり（YAMA）: 区画の外の山並み（北の背の峰・東西の 2 層目の峰・南の丘）の稜線の真下に、横に長い楕円の体を
--   埋める。Persistent なので、地形が読み込まれていない遠くからも霞んだ稜線が見え、近づいて地形が読み込まれると、体は
--   地形の中に隠れる（どこも地形の上面より UMERU 以上低い。検査が地形の高さの図から確かめる）。置く場所と高さは、
--   地形の高さの図から組む時に決めるので、地形の版が変わっても地形から出ない
-- - 伊賀3 の #350 のくさびの山は「平らな板に見えた」ので使わない。体は丸い楕円（Part に球の SpecialMesh）で、見えるのは
--   読み込みの外の霞んだ稜線だけ
-- - 下地（SHITAJI）: 区画の外の地形の範囲の下（地形の底より下）に敷く平らな板。地形が読み込まれていない所で、足もとが
--   空に抜けない。地形が読み込まれると、地形の下に隠れる
-- - 雑賀の里の家と海は置かない。区画の外の里は三方の山の裏で、区画の中のどこからも見えない。海は 2000 より先になり、
--   霧（濃さ 0.14）でほぼ空の色になる
--
-- 決まり
-- - どの部品も区画の外（水平の箱が区画にかからない）で、地形の範囲（Iga4Chikei.HANI）の中。歩けない・当たりなし・影を
--   落とさない（kumu が、Anchored・CanCollide・CanTouch・CanQuery・CastShadow を切る）
-- - ほかの区画（伊賀3 は南へ 2400）の範囲から 1024 以上離す
-- - 低い画質（Level01）は 450〜500 より先を描かないので、遠景は写らない（高い画質向け。重さは部品 BUHIN_MAX まで）

local Iga2ShinShiro = require("./Iga2ShinShiro")
local Iga4Chikei = require("./Iga4Chikei")

local Iga4Enkei = {}

Iga4Enkei.VERSION = "2026-12-08.1"
Iga4Enkei.STAGE = "Iga4"
-- 区画のフォルダの下に置く Model の名前と、印の Attribute
Iga4Enkei.MODEL = "Enkei"
Iga4Enkei.MARK = "Iga4Enkei"
-- 部品の数の上限
Iga4Enkei.BUHIN_MAX = 40
-- 区画の大きさ（配置の構成 Haichi.luau の Iga4 の区画と同じ値。検査が照らす）
Iga4Enkei.KUKAKU = { sizeX = 1000, sizeZ = 1200 }
-- 楕円の体の形の名前（Buhin の shape。kumu が Part に球の SpecialMesh を付ける）
Iga4Enkei.DAEN = "Daen"
-- 身代わりの体を、地形の上面からどれだけ下に埋めるか（地形は 4 のマスで描かれ、遠くでは粗い形になるので余裕を取る）
Iga4Enkei.UMERU = 16
-- 体の足もとの地形を読む間隔
Iga4Enkei.KIZAMI = 16

-- 山並みの身代わりの行。gawa は区画のどの側か（N・S・E・W）、ichi は縁に沿った位置（N・S は x、E・W は z。区画の中心から）、
-- sagasu は稜線を探す、縁からの距離の範囲、nagasa は稜線に沿った半分の長さ、haba は稜線を横切る半分の幅、takasa は体の
-- 縦の半分の長さ（大きいほど体の肩が立ち、稜線の近くまで届く）
export type Yama = {
	gawa: string,
	ichi: number,
	sagasu: { number },
	nagasa: number,
	haba: number,
	takasa: number,
}
Iga4Enkei.YAMA = {
	-- 北の本山の背の峰（頂 400〜480。連合の本陣・平野から北を見上げた時の、いちばん奥の稜線）。体は稜線を横切る幅を
	-- 狭く、縦に長くする（肩が立ち、頂が稜線の 9 割まで届く。幅 140・縦 300 では 8 割に届かなかった）
	{ gawa = "N", ichi = -860, sagasu = { 180, 330 }, nagasa = 300, haba = 100, takasa = 380 },
	{ gawa = "N", ichi = -500, sagasu = { 180, 330 }, nagasa = 320, haba = 100, takasa = 380 },
	{ gawa = "N", ichi = -130, sagasu = { 180, 330 }, nagasa = 300, haba = 100, takasa = 380 },
	{ gawa = "N", ichi = 220, sagasu = { 180, 330 }, nagasa = 320, haba = 100, takasa = 380 },
	{ gawa = "N", ichi = 570, sagasu = { 180, 330 }, nagasa = 300, haba = 100, takasa = 380 },
	{ gawa = "N", ichi = 880, sagasu = { 180, 330 }, nagasa = 280, haba = 100, takasa = 380 },
	-- 西の 2 層目の峰（頂 310〜430。東の山から平野ごしに西を見た時の稜線）
	{ gawa = "W", ichi = -450, sagasu = { 340, 470 }, nagasa = 240, haba = 90, takasa = 340 },
	{ gawa = "W", ichi = -130, sagasu = { 340, 470 }, nagasa = 240, haba = 90, takasa = 340 },
	{ gawa = "W", ichi = 180, sagasu = { 340, 470 }, nagasa = 240, haba = 90, takasa = 340 },
	{ gawa = "W", ichi = 470, sagasu = { 340, 470 }, nagasa = 240, haba = 90, takasa = 340 },
	{ gawa = "W", ichi = 740, sagasu = { 340, 470 }, nagasa = 240, haba = 90, takasa = 340 },
	-- 東の 2 層目の峰（西の尾根から平野ごしに東を見た時の稜線）
	{ gawa = "E", ichi = -450, sagasu = { 340, 470 }, nagasa = 240, haba = 90, takasa = 340 },
	{ gawa = "E", ichi = -130, sagasu = { 340, 470 }, nagasa = 240, haba = 90, takasa = 340 },
	{ gawa = "E", ichi = 180, sagasu = { 340, 470 }, nagasa = 240, haba = 90, takasa = 340 },
	{ gawa = "E", ichi = 470, sagasu = { 340, 470 }, nagasa = 240, haba = 90, takasa = 340 },
	{ gawa = "E", ichi = 740, sagasu = { 340, 470 }, nagasa = 240, haba = 90, takasa = 340 },
	-- 南の連合の後ろの丘（頂 110〜220。本山の上から平野ごしに南を振り返った時の稜線）
	{ gawa = "S", ichi = -825, sagasu = { 250, 300 }, nagasa = 230, haba = 44, takasa = 200 },
	{ gawa = "S", ichi = -495, sagasu = { 250, 300 }, nagasa = 230, haba = 44, takasa = 200 },
	{ gawa = "S", ichi = -165, sagasu = { 250, 300 }, nagasa = 230, haba = 44, takasa = 200 },
	{ gawa = "S", ichi = 165, sagasu = { 250, 300 }, nagasa = 230, haba = 44, takasa = 200 },
	{ gawa = "S", ichi = 495, sagasu = { 250, 300 }, nagasa = 230, haba = 44, takasa = 200 },
	{ gawa = "S", ichi = 825, sagasu = { 250, 300 }, nagasa = 230, haba = 44, takasa = 200 },
} :: { Yama }
-- 身代わりの色と材質（霞の向こうの杉の山。近くでは地形の中に隠れる）
Iga4Enkei.YAMA_IRO = { 62, 82, 72 }
Iga4Enkei.YAMA_ZAIRYO = "Grass"

-- 下地（地形の範囲の下に敷く板）。地形の底（Iga4Chikei.HANI.soko）から上の面までの間と、厚み
Iga4Enkei.SHITAJI = { shita = 1, atsusa = 4 }
Iga4Enkei.SHITAJI_IRO = { 58, 74, 62 }
Iga4Enkei.SHITAJI_ZAIRYO = "Grass"

export type Buhin = Iga2ShinShiro.Buhin

local function round(value: number): number
	return math.floor(value * 1000 + 0.5) / 1000
end

-- 身代わりの体の置き場所と大きさ（区画の中心からの x・z、体の中心の高さ y、半分の大きさ hx・hy・hz）
export type Karada = { gawa: string, x: number, y: number, z: number, hx: number, hy: number, hz: number }

-- 体 k の、水平の点 (x, z) での上の面の高さ。体の水平の形（楕円）の外は nil
function Iga4Enkei.ueOf(k: Karada, x: number, z: number): number?
	local ex, ez = (x - k.x) / k.hx, (z - k.z) / k.hz
	local naka = 1 - ex * ex - ez * ez
	if naka < 0 then
		return nil
	end
	return k.y + k.hy * math.sqrt(naka)
end

-- 山並みの身代わりの体の並び（行の順）。takasa は地形の高さの図（Iga4Chikei.takasa と同じ形の関数。検査が別の図を渡せる）。
-- 行ごとに、縁に沿った位置で稜線（いちばん高い所）を探して体の真ん中を置き、体の足もとの地形を KIZAMI の間隔で読んで、
-- どこも地形の上面より UMERU 低くなる高さまで体を沈める
function Iga4Enkei.karadaOf(takasa: ((x: number, z: number) -> (number, number?))?): { Karada }
	local h = takasa or Iga4Chikei.takasa
	local hani = Iga4Chikei.HANI
	local hanX, hanZ = Iga4Enkei.KUKAKU.sizeX / 2, Iga4Enkei.KUKAKU.sizeZ / 2
	local kizami = Iga4Enkei.KIZAMI
	local list: { Karada } = {}
	for _, yama in Iga4Enkei.YAMA do
		local tate = yama.gawa == "N" or yama.gawa == "S"
		-- 縁からの距離 d の点
		local function tenOf(d: number): (number, number)
			if yama.gawa == "N" then
				return yama.ichi, -hanZ - d
			elseif yama.gawa == "S" then
				return yama.ichi, hanZ + d
			elseif yama.gawa == "W" then
				return -hanX - d, yama.ichi
			end
			return hanX + d, yama.ichi
		end
		-- 稜線を探す
		local cx, cz = tenOf(yama.sagasu[1])
		local itadaki = -math.huge
		local d = yama.sagasu[1]
		while d <= yama.sagasu[2] do
			local x, z = tenOf(d)
			local t = h(x, z)
			if t > itadaki then
				itadaki, cx, cz = t, x, z
			end
			d += 8
		end
		local hx = if tate then yama.nagasa else yama.haba
		local hz = if tate then yama.haba else yama.nagasa
		-- 体を地形の範囲の中に収める
		cx = math.clamp(cx, hani.minX + hx + kizami, hani.maxX - hx - kizami)
		cz = math.clamp(cz, hani.minZ + hz + kizami, hani.maxZ - hz - kizami)
		-- 足もとの地形から、体の中心の高さを決める（体の真ん中を通る格子で、楕円の縁の外の 1 マスまで読む）
		local y = math.huge
		local nx, nz = math.ceil(hx / kizami) + 1, math.ceil(hz / kizami) + 1
		for ix = -nx, nx do
			for iz = -nz, nz do
				local x, z = cx + ix * kizami, cz + iz * kizami
				local ex, ez = (x - cx) / hx, (z - cz) / hz
				local naka = 1 - ex * ex - ez * ez
				-- 縁の外の点は、体の縁（ふくらみ 0）として読む
				local fukurami = if naka > 0 then yama.takasa * math.sqrt(naka) else 0
				y = math.min(y, h(x, z) - Iga4Enkei.UMERU - fukurami)
			end
		end
		table.insert(list, { gawa = yama.gawa, x = cx, y = y, z = cz, hx = hx, hy = yama.takasa, hz = hz })
	end
	return list
end

-- 部品の並びを組む（Roblox に依存しない。位置は区画の中心からの x・z と、床の上の面からの高さ y）。takasa は地形の高さの図
-- （省くと Iga4Chikei.takasa。地形を段の倍率を変えて描く時は、道具がその図を渡す）
function Iga4Enkei.buhinOf(takasa: ((x: number, z: number) -> (number, number?))?): { Buhin }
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
		color: { number },
		material: string,
		shape: string?
	)
		local n = (kazu[name] or 0) + 1
		kazu[name] = n
		table.insert(list, {
			group = Iga4Enkei.MODEL,
			name = if n > 1 then `{name}{n}` else name,
			x = round(x),
			y = round(y),
			z = round(z),
			sx = round(sx),
			sy = round(sy),
			sz = round(sz),
			yaw = 0,
			color = color,
			material = material,
			shape = shape,
		})
	end

	-- 山並みの身代わり
	for _, k in Iga4Enkei.karadaOf(takasa) do
		oku(
			`Yama{k.gawa}`,
			k.x,
			k.y,
			k.z,
			k.hx * 2,
			k.hy * 2,
			k.hz * 2,
			Iga4Enkei.YAMA_IRO,
			Iga4Enkei.YAMA_ZAIRYO,
			Iga4Enkei.DAEN
		)
	end

	-- 下地。区画のまわりの地形の範囲を、北・南（東西に 2 枚ずつ。部品の大きさの上限 2048 に収める）と東・西の帯で覆う
	local hani = Iga4Chikei.HANI
	local hanX, hanZ = Iga4Enkei.KUKAKU.sizeX / 2, Iga4Enkei.KUKAKU.sizeZ / 2
	local s = Iga4Enkei.SHITAJI
	local y = hani.soko - s.shita - s.atsusa / 2
	local function ita(name: string, x0: number, x1: number, z0: number, z1: number)
		oku(
			name,
			(x0 + x1) / 2,
			y,
			(z0 + z1) / 2,
			x1 - x0,
			s.atsusa,
			z1 - z0,
			Iga4Enkei.SHITAJI_IRO,
			Iga4Enkei.SHITAJI_ZAIRYO
		)
	end
	ita("ShitajiN", hani.minX, 0, hani.minZ, -hanZ)
	ita("ShitajiN", 0, hani.maxX, hani.minZ, -hanZ)
	ita("ShitajiS", hani.minX, 0, hanZ, hani.maxZ)
	ita("ShitajiS", 0, hani.maxX, hanZ, hani.maxZ)
	ita("ShitajiW", hani.minX, -hanX, -hanZ, hanZ)
	ita("ShitajiE", hanX, hani.maxX, -hanZ, hanZ)
	return list
end

-- Roblox の型（呼ぶ側が渡す）
export type Api = { Instance: any, Vector3: any, CFrame: any, Color3: any, Enum: any }

-- 遠景を親なしの Model で組む（口は Iga3Enkei.kumu と同じ）。chushin は区画の中心（ワールド）、streaming は読み込み方
-- （"Persistent"・"LevelOfDetail"・"Atomic"。山並みの身代わりは読み込みの外から見せる物なので、Persistent で置く）。
-- 部品の数も返す。どの部品も見た目だけで、影を落とさない。takasa は地形の高さの図（省くと Iga4Chikei.takasa）
function Iga4Enkei.kumu(
	api: Api,
	chushin: { x: number, z: number },
	streaming: string,
	takasa: ((x: number, z: number) -> (number, number?))?
): (any, number)
	local Enum = api.Enum
	local model = api.Instance.new("Model")
	model.Name = Iga4Enkei.MODEL
	model:SetAttribute(Iga4Enkei.MARK, Iga4Enkei.VERSION)
	model:SetAttribute("Streaming", streaming)
	model.ModelStreamingMode = if streaming == "Persistent"
		then Enum.ModelStreamingMode.Persistent
		else Enum.ModelStreamingMode.Atomic
	if streaming == "LevelOfDetail" then
		model.LevelOfDetail = Enum.ModelLevelOfDetail.StreamingMesh
	end
	local kazu = 0
	for _, buhin in Iga4Enkei.buhinOf(takasa) do
		local part = api.Instance.new("Part")
		part.Name = buhin.name
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Size = api.Vector3.new(buhin.sx, buhin.sy, buhin.sz)
		part.CFrame = api.CFrame.new(chushin.x + buhin.x, buhin.y, chushin.z + buhin.z)
		part.Color = api.Color3.fromRGB(buhin.color[1], buhin.color[2], buhin.color[3])
		part.Material = (Enum.Material :: any)[buhin.material]
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		if buhin.shape == Iga4Enkei.DAEN then
			-- 楕円の体（Part の大きさいっぱいの球の SpecialMesh）
			local mesh = api.Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		part.Parent = model
		kazu += 1
	end
	model:SetAttribute("Kazu", kazu)
	return model, kazu
end

return Iga4Enkei
