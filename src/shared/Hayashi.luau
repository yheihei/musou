--!strict
-- 区画の外の林（杉・松・紅葉・竹）の、置く所の決め方の枠と木の組み立ての共通の部品（#370）。ステージに依らない。伊賀1
-- （tools/place/iga1_keshiki.luau）と伊賀3（tools/place/iga3_keshiki.luau。置く所は Iga3Chikei.luau）の道具が、Shared の写しから
-- 読んで使う。ゲームは使わない。
--
-- - 置く所: 範囲を 13 四方の升に分け、升ごとに決まった種の乱数で 1 点を取る。ステージの関数（MoriDef）が、置けない所と
--   木の種類（erabu）を決める。傾きが急な所には置かない。種類ごとに、区画に近い（見える）木から上限まで（取る順は jun で
--   替えられる）
-- - 組み立て: 1 本を 1 つの Model（呼ぶ側が作る）の下に、当たり判定・接触・空間クエリの無い部品で組む。杉の葉は円錐の笠
--   （kasa。Studio ではメッシュ、Lune では四角の部品で代える）
-- - Roblox の型は api で渡す（Iga2ShinShiroKumitate.kumu と同じ）

local Hayashi = {}

-- 木の種類
Hayashi.SHURUI = { "Sugi", "Matsu", "Momiji", "Take" }

-- 色（RGB）
Hayashi.IRO = {
	Ki = { 66, 48, 34 },
	MatsuMiki = { 78, 58, 42 },
	MomijiMiki = { 70, 50, 40 },
	Sugi = { { 58, 86, 56 }, { 52, 78, 54 }, { 64, 92, 58 } },
	Matsu = { { 60, 90, 56 }, { 68, 98, 60 } },
	Momiji = { { 176, 52, 34 }, { 204, 96, 40 }, { 150, 38, 30 }, { 214, 140, 52 } },
	Take = { { 128, 150, 74 }, { 112, 136, 66 } },
	TakeHa = { 98, 132, 62 },
}

-- 置く木 1 本。x・z はローカル座標、y は足元の高さ、yaw は向き、s は高さの目安、seed は形の乱数の種
export type Ki = { kind: string, x: number, z: number, y: number, yaw: number, s: number, seed: number }

-- ステージごとの置き方。x・z は区画の中心からのローカル座標
export type MoriDef = {
	-- 升を取る範囲（ローカル。端の 2 升は使わない）
	hani: { minX: number, maxX: number, minZ: number, maxZ: number },
	-- 種類ごとの上限（無い種類は置かない）
	kazu: { [string]: number },
	-- 通れる範囲（区画）からの距離。これが yoyu より近い所には置かない
	kyori: (x: number, z: number) -> number,
	yoyu: number,
	-- 地形の高さと水面。水の中と、takasaMax より高い所には置かない
	takasa: (x: number, z: number) -> (number, number?),
	takasaMax: number,
	-- 足元の高さと傾き（katamukiMax より急な所には置かない）
	jimen: (x: number, z: number) -> number,
	katamuki: (x: number, z: number) -> number,
	katamukiMax: number,
	-- そのほかの置けない所（川・建物の周りなど）
	okenai: ((x: number, z: number) -> boolean)?,
	-- 木の種類を決める。roll は 0〜1 の乱数（升ごとに 1 つ）。置かないなら nil
	erabu: (x: number, z: number, d: number, roll: number) -> string?,
	-- 升の一辺と乱数の種（省くと 13 と 23）
	cell: number?,
	seed: number?,
	-- 上限まで取る順（小さい順。省くと区画に近い順。同じなら seed の順）
	jun: ((m: Ki, d: number) -> number)?,
}

-- Roblox の型（呼ぶ側が渡す）
export type Api = { Instance: any, Vector3: any, CFrame: any, Color3: any, Enum: any }

----------------------------------------------------------------------------------------------------------------------
-- 数の道具

function Hayashi.nameraka(e0: number, e1: number, x: number): number
	local t = math.clamp((x - e0) / (e1 - e0), 0, 1)
	return t * t * (3 - 2 * t)
end

-- 決まった種から同じ並びを返す乱数（Lune と Studio で同じ配置にする。bit32 だけで 32 ビットに収める）
function Hayashi.randOf(a: number, b: number, c: number): () -> number
	local s = bit32.bxor(
		(math.floor(a) * 374761393) % 4294967296,
		(math.floor(b) * 668265263) % 4294967296,
		(math.floor(c) * 2246822519) % 4294967296
	)
	if s == 0 then
		s = 0x9E3779B9
	end
	return function(): number
		s = bit32.bxor(s, bit32.lshift(s, 13))
		s = bit32.bxor(s, bit32.rshift(s, 17))
		s = bit32.bxor(s, bit32.lshift(s, 5))
		return s / 4294967296
	end
end

-- 種類ごとの高さの目安（乱数を 1 つ使う）
function Hayashi.okisaOf(kind: string, rand: () -> number): number
	if kind == "Sugi" then
		return 30 + rand() * 20
	elseif kind == "Matsu" then
		return 18 + rand() * 9
	elseif kind == "Momiji" then
		return 14 + rand() * 6
	end
	return 26 + rand() * 10
end

-- 1 本あたりの部品の数（竹は 5〜7 本の幹と葉 2 つ）
function Hayashi.buhinKazuOf(kind: string): (number, number)
	if kind == "Sugi" then
		return 4, 4
	elseif kind == "Matsu" then
		return 5, 5
	elseif kind == "Momiji" then
		return 4, 4
	end
	return 7, 9
end

----------------------------------------------------------------------------------------------------------------------
-- 置く所（Roblox に依存しない。同じ形からは毎回同じ並び）

function Hayashi.moriOf(def: MoriDef): { Ki }
	local candidates: { [string]: { { m: Ki, d: number } } } = { Sugi = {}, Matsu = {}, Momiji = {}, Take = {} }
	local cell = def.cell or 13
	local seed = def.seed or 23
	for gx = math.floor(def.hani.minX / cell) + 2, math.floor(def.hani.maxX / cell) - 2 do
		for gz = math.floor(def.hani.minZ / cell) + 2, math.floor(def.hani.maxZ / cell) - 2 do
			local rand = Hayashi.randOf(gx, gz, seed)
			local x = gx * cell + rand() * cell
			local z = gz * cell + rand() * cell
			local d = def.kyori(x, z)
			if d < def.yoyu then
				continue
			end
			local h, mizu = def.takasa(x, z)
			if mizu or h > def.takasaMax then
				continue
			end
			if def.okenai and def.okenai(x, z) then
				continue
			end
			local kind = def.erabu(x, z, d, rand())
			if kind and def.katamuki(x, z) > def.katamukiMax then
				kind = nil
			end
			if kind then
				local list = candidates[kind]
				assert(list, `木の種類 {kind} は無い`)
				local size = Hayashi.okisaOf(kind, rand)
				local m: Ki = {
					kind = kind,
					x = x,
					z = z,
					y = def.jimen(x, z),
					yaw = rand() * math.pi * 2,
					s = size,
					seed = math.floor(rand() * 1e6),
				}
				table.insert(list, { m = m, d = if def.jun then def.jun(m, d) else d })
			end
		end
	end
	-- 区画に近い（見える）木から上限まで（jun があれば、その小さい順）
	local result: { Ki } = {}
	for kind, items in candidates do
		table.sort(items, function(p, q)
			if p.d ~= q.d then
				return p.d < q.d
			end
			return p.m.seed < q.m.seed
		end)
		for index = 1, math.min(#items, def.kazu[kind] or 0) do
			table.insert(result, items[index].m)
		end
	end
	return result
end

----------------------------------------------------------------------------------------------------------------------
-- 組み立て（Roblox の型を api で渡す）

local function rgb(api: Api, t: { number }): any
	return api.Color3.fromRGB(t[1], t[2], t[3])
end

local function newPart(
	api: Api,
	parent: any,
	name: string,
	size: any,
	cframe: any,
	color: { number },
	material: any,
	shape: any?
): any
	local part = api.Instance.new("Part")
	part.Name = name
	if shape then
		part.Shape = shape
	end
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Size = size
	part.CFrame = cframe
	part.Color = rgb(api, color)
	part.Material = material
	part.TopSurface = api.Enum.SurfaceType.Smooth
	part.BottomSurface = api.Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- 縦の円柱（p.Y から y1）
local function tate(
	api: Api,
	parent: any,
	name: string,
	p: any,
	y1: number,
	d: number,
	color: { number },
	material: any
): any
	local length = y1 - p.Y
	return newPart(
		api,
		parent,
		name,
		api.Vector3.new(length, d, d),
		api.CFrame.new(p.X, p.Y + length / 2, p.Z) * api.CFrame.Angles(0, 0, math.pi / 2),
		color,
		material,
		api.Enum.PartType.Cylinder
	)
end

-- 円錐の笠。底の中心 p、直径 d、高さ h。kasa が無ければ四角の部品で代える
local function kasaOf(
	api: Api,
	kasa: (() -> any)?,
	parent: any,
	name: string,
	p: any,
	d: number,
	h: number,
	color: { number },
	material: any
): any
	local cframe = api.CFrame.new(p.X, p.Y + h / 2, p.Z)
	if kasa then
		local part = kasa()
		part.Name = name
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Size = api.Vector3.new(d, h, d)
		part.CFrame = cframe
		part.Color = rgb(api, color)
		part.Material = material
		part.Parent = parent
		return part
	end
	return newPart(api, parent, name, api.Vector3.new(d, h, d), cframe, color, material)
end

local KUMU: { [string]: (api: Api, model: any, m: Ki, base: any, kasa: (() -> any)?) -> () } = {}

KUMU.Sugi = function(api, model, m, base, kasa)
	local IRO = Hayashi.IRO
	local h = m.s
	local rand = Hayashi.randOf(m.seed, 3, 1)
	local trunkTop = base + api.Vector3.new(0, h * 0.42, 0)
	tate(
		api,
		model,
		"Miki",
		base - api.Vector3.new(0, 1, 0),
		trunkTop.Y,
		math.max(h * 0.06, 1.6),
		IRO.Ki,
		api.Enum.Material.Wood
	)
	local green = IRO.Sugi[1 + math.floor(rand() * #IRO.Sugi)]
	for index, tier in { { 0.18, 0.46, 0.44 }, { 0.42, 0.38, 0.33 }, { 0.64, 0.36, 0.22 } } do
		local tint = { green[1] + index * 3, green[2] + index * 4, green[3] + index * 2 }
		kasaOf(
			api,
			kasa,
			model,
			`Ha{index}`,
			base + api.Vector3.new(0, h * tier[1], 0),
			h * tier[3],
			h * tier[2],
			tint,
			api.Enum.Material.Grass
		)
	end
end

KUMU.Matsu = function(api, model, m, base, _kasa)
	local IRO = Hayashi.IRO
	local h = m.s
	local rand = Hayashi.randOf(m.seed, 5, 2)
	local lean = 0.06 + rand() * 0.14
	local dx, dz = math.cos(m.yaw) * lean, math.sin(m.yaw) * lean
	local top = base + api.Vector3.new(dx * h * 0.55, h * 0.62, dz * h * 0.55)
	local mid = (base + top) / 2
	local length = (top - base).Magnitude
	newPart(
		api,
		model,
		"Miki",
		api.Vector3.new(length + 1, 1.5, 1.5),
		api.CFrame.lookAt(mid, top) * api.CFrame.Angles(0, math.pi / 2, 0),
		IRO.MatsuMiki,
		api.Enum.Material.Wood,
		api.Enum.PartType.Cylinder
	)
	local green = IRO.Matsu[1 + math.floor(rand() * #IRO.Matsu)]
	for index, pad in
		{ { 0.62, 0.62, 0, 0 }, { 0.8, 0.46, 0.18, 0.1 }, { 0.95, 0.32, -0.12, -0.08 }, { 0.5, 0.4, -0.25, 0.2 } }
	do
		local p = base + api.Vector3.new(dx * h * pad[1] + pad[3] * h, h * pad[1], dz * h * pad[1] + pad[4] * h)
		newPart(
			api,
			model,
			`Ha{index}`,
			api.Vector3.new(h * 0.13, h * pad[2], h * pad[2]),
			api.CFrame.new(p) * api.CFrame.Angles(0, 0, math.pi / 2),
			{ green[1] + index * 2, green[2] + index * 3, green[3] },
			api.Enum.Material.LeafyGrass,
			api.Enum.PartType.Cylinder
		)
	end
end

KUMU.Momiji = function(api, model, m, base, _kasa)
	local IRO = Hayashi.IRO
	local h = m.s
	local rand = Hayashi.randOf(m.seed, 7, 3)
	tate(
		api,
		model,
		"Miki",
		base - api.Vector3.new(0, 1, 0),
		base.Y + h * 0.55,
		1.3,
		IRO.MomijiMiki,
		api.Enum.Material.Wood
	)
	for index, ball in { { 0, 0.72, 0, 0.6 }, { 0.2, 0.62, 0.1, 0.42 }, { -0.18, 0.64, -0.12, 0.44 } } do
		local color = IRO.Momiji[1 + math.floor(rand() * #IRO.Momiji)]
		newPart(
			api,
			model,
			`Ha{index}`,
			api.Vector3.one * h * ball[4],
			api.CFrame.new(base + api.Vector3.new(ball[1] * h, ball[2] * h, ball[3] * h)),
			color,
			api.Enum.Material.LeafyGrass,
			api.Enum.PartType.Ball
		)
	end
end

KUMU.Take = function(api, model, m, base, _kasa)
	local IRO = Hayashi.IRO
	local rand = Hayashi.randOf(m.seed, 11, 4)
	local count = 5 + math.floor(rand() * 3)
	local tops = {}
	for index = 1, count do
		local angle = rand() * math.pi * 2
		local r = rand() * 3.6
		local foot = base + api.Vector3.new(math.cos(angle) * r, -1, math.sin(angle) * r)
		local h = m.s * (0.8 + rand() * 0.3)
		local lean = api.Vector3.new((rand() - 0.5) * 0.12, 1, (rand() - 0.5) * 0.12).Unit
		local top = foot + lean * h
		local mid = (foot + top) / 2
		newPart(
			api,
			model,
			`Kan{index}`,
			api.Vector3.new(h, 0.8 + rand() * 0.3, 0.8 + rand() * 0.3),
			api.CFrame.lookAt(mid, top) * api.CFrame.Angles(0, math.pi / 2, 0),
			IRO.Take[1 + math.floor(rand() * #IRO.Take)],
			api.Enum.Material.SmoothPlastic,
			api.Enum.PartType.Cylinder
		)
		table.insert(tops, top)
	end
	for index = 1, 2 do
		local top = tops[index]
		newPart(
			api,
			model,
			`Ha{index}`,
			api.Vector3.one * (6 + rand() * 3),
			api.CFrame.new(top - api.Vector3.new(0, 3, 0)),
			IRO.TakeHa,
			api.Enum.Material.LeafyGrass,
			api.Enum.PartType.Ball
		)
	end
end

----------------------------------------------------------------------------------------------------------------------
-- メッシュの木（#468）。種類 → 形の並び（Roblox に上げた Model のアセット ID。Meshy で作った木）。形は種（seed）で選ぶ。
-- 表が空の種類と、読めなかった形は、上の部品の組み立てに戻る

Hayashi.MESH = {
	Sugi = { 109184097169526, 87142145060693 } :: { number },
	Matsu = { 78975217975034, 109959055728841 } :: { number },
	-- 79500060070002（橙）は Studio で色の貼り絵 88034959545980 が読めず白く写るので外した（#468）
	Momiji = { 138500870423015 } :: { number },
	Take = { 117809000762054, 116793445905482 } :: { number },
}

-- 地面へ沈める深さ（斜面の谷側で根元が浮かないように。高さに比べた割合）
Hayashi.MESH_SHIZUMU = 0.05

-- 種類 kind・種 seed の木の形の番号（1 から。形が無ければ nil）
function Hayashi.katachiOf(kind: string, seed: number): number?
	local list = (Hayashi.MESH :: any)[kind]
	if not list or #list == 0 then
		return nil
	end
	return 1 + math.floor(Hayashi.randOf(seed, 11, 7)() * #list) % #list
end

-- 木の形の写す元を返す関数を作る。load はアセット ID から Model を読む関数（Studio の InsertService:LoadAsset）。
-- 写す元は、部品を当たり・接触・空間クエリなしにし、足元の真ん中を軸（Pivot）にした Model。読めない形は nil
export type KiMoto = (kind: string, seed: number) -> any?

function Hayashi.motoOf(api: Api, load: (assetId: number) -> any?): KiMoto
	local cache: { [number]: any } = {}
	local dame: { [number]: boolean } = {}
	return function(kind: string, seed: number): any?
		local index = Hayashi.katachiOf(kind, seed)
		if not index then
			return nil
		end
		local id = (Hayashi.MESH :: any)[kind][index]
		if dame[id] then
			return nil
		end
		local moto = cache[id]
		if not moto then
			local loaded = load(id)
			if not loaded then
				dame[id] = true
				return nil
			end
			moto = api.Instance.new("Model")
			moto.Name = `Ki{kind}{index}`
			for _, d in loaded:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide = false
					d.CanTouch = false
					d.CanQuery = false
					d.CastShadow = true
				end
			end
			for _, child in loaded:GetChildren() do
				child.Parent = moto
			end
			local cframe, size = moto:GetBoundingBox()
			if size.Y <= 0 then
				dame[id] = true
				return nil
			end
			moto.WorldPivot = api.CFrame.new(cframe.Position - api.Vector3.new(0, size.Y / 2, 0))
			moto:SetAttribute("Takasa", size.Y)
			cache[id] = moto
		end
		return moto:Clone()
	end
end

-- 木 m を、足元 base（ワールド）から model の下に組む。kasa は杉の葉の笠を作る関数（Studio のメッシュ。無ければ四角）。
-- moto（Hayashi.motoOf）があり、その種類の形が読めれば、メッシュの木を高さ m.s に合わせて置く
function Hayashi.kumu(api: Api, model: any, m: Ki, base: any, kasa: (() -> any)?, moto: KiMoto?)
	local ki = if moto then moto(m.kind, m.seed) else nil
	if ki then
		local takasa = ki:GetAttribute("Takasa")
		ki:ScaleTo(m.s / takasa)
		ki:PivotTo(
			api.CFrame.new(base - api.Vector3.new(0, m.s * Hayashi.MESH_SHIZUMU, 0)) * api.CFrame.Angles(0, m.yaw, 0)
		)
		for _, child in ki:GetChildren() do
			child.Parent = model
		end
		ki:Destroy()
		return
	end
	local kumu = KUMU[m.kind]
	assert(kumu, `木の種類 {m.kind} は無い`)
	kumu(api, model, m, base, kasa)
end

return Hayashi
