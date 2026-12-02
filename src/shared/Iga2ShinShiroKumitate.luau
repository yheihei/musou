--!strict
-- 城の見た目の組み立て（#154）。部品の並び（部品の表の buhinOf。今は伊賀2 の新しい配置の Iga2ShinShiro.luau）から、Roblox の
-- Instance を組む。サーバー（KukakuService.tsukuruShiro）と、編集中のプレースへ置く道具（tools/place/iga2shin_kukaku.luau。
-- Lune の検査からも @lune/roblox で動く）が、同じこの関数を呼ぶ。Roblox の型と Instance は引数の表（Api）で受け取る。
-- Folder の名前・印・版と、平たい物の高さは、部品の表（ShiroHyo.luau の KumitateHyo の欄）を引数で受け取る（#159 の
-- PM判断 2026-12-02。どの部品の表を使うかは、呼ぶ側がステージの定義から引く。ここにはステージも表も直に書かない）。
--
-- 組み方
-- - まとまり（group）ごとに Model を 1 つ。ModelStreamingMode は Atomic（建物が欠けて届かない）。tooku の部品を持つまとまり
--   だけ Persistent（遠くからも見せる。天守）
-- - 部品 1 つが Part 1 つ（数は並びと同じ）。全部品が見た目だけ（Anchored。CanCollide・CanTouch・CanQuery を切る）
-- - Folder に、印（版）と、部品の数 Kazu・明かりの数 Akari・炎の数 Honoo の Attribute を書く
-- - 向きは CFrame.new(位置) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, roll) の順（度をラジアンに直す）
-- - shape は Part の Shape（Block・Wedge・Cylinder・Ball）。くさびはローカルの +Z の側が高い端、円柱の軸はローカルの X
-- - akari は PointLight（Shadows は false）。honoo は、伊賀1 の景色の火（tools/place/iga1_keshiki.luau の hi と kemuriOf）と
--   同じ作りの炎・火の粉の ParticleEmitter と PointLight。kemuri が true なら黒い煙の ParticleEmitter も付ける。
--   honoo と akari の両方を持つ部品は、PointLight を 1 つだけ付け、akari の値を使う
local ShiroHyo = require("./ShiroHyo")

local Iga2ShinShiroKumitate = {}

-- Roblox の型と Instance（サーバーはグローバルを、道具の Lune の検査は @lune/roblox を渡す）
export type Api = {
	Instance: any,
	Vector3: any,
	Vector2: any,
	CFrame: any,
	Color3: any,
	Enum: any,
	NumberRange: any,
	NumberSequence: any,
	NumberSequenceKeypoint: any,
	ColorSequence: any,
	ColorSequenceKeypoint: any,
}

-- 組んだ物の数。buhin は Part、matomari は Model、akari は PointLight、honoo は炎、kemuri は煙、tooku は Persistent の Model
export type Naiyo = {
	buhin: number,
	matomari: number,
	akari: number,
	honoo: number,
	kemuri: number,
	tooku: number,
}

-- 炎の明かりの色（伊賀1 の火と同じ）
local HONOO_AKARI = { 255, 150, 70 }
-- PointLight の Range の上限（Roblox の上限）
local RANGE_MAX = 60

local function rgb(api: Api, color: { number }): any
	return api.Color3.fromRGB(color[1], color[2], color[3])
end

local function seq(api: Api, a: number, b: number): any
	return api.NumberSequence.new({ api.NumberSequenceKeypoint.new(0, a), api.NumberSequenceKeypoint.new(1, b) })
end

local function akariOf(api: Api, part: any, range: number, brightness: number, color: { number })
	local light = api.Instance.new("PointLight")
	light.Color = rgb(api, color)
	light.Range = math.min(range, RANGE_MAX)
	light.Brightness = brightness
	light.Shadows = false
	light.Parent = part
end

-- 炎と火の粉（伊賀1 の hi と同じ作り。s は大きさ）
local function honooOf(api: Api, part: any, s: number)
	local honoo = api.Instance.new("ParticleEmitter")
	honoo.Name = "Honoo"
	honoo.Texture = "rbxasset://textures/particles/fire_main.dds"
	honoo.Rate = math.min(16 * s, 72)
	honoo.Lifetime = api.NumberRange.new(0.5, 1)
	honoo.Speed = api.NumberRange.new(2.5 * s, 5 * s)
	honoo.SpreadAngle = api.Vector2.new(10, 10)
	honoo.Acceleration = api.Vector3.new(0, 3 * s, 1.5)
	honoo.Size = seq(api, 2.2 * s, 0.3 * s)
	honoo.Transparency = api.NumberSequence.new({
		api.NumberSequenceKeypoint.new(0, 0.25),
		api.NumberSequenceKeypoint.new(0.7, 0.5),
		api.NumberSequenceKeypoint.new(1, 1),
	})
	honoo.Color = api.ColorSequence.new({
		api.ColorSequenceKeypoint.new(0, api.Color3.fromRGB(255, 214, 140)),
		api.ColorSequenceKeypoint.new(0.5, api.Color3.fromRGB(255, 120, 40)),
		api.ColorSequenceKeypoint.new(1, api.Color3.fromRGB(170, 40, 20)),
	})
	honoo.LightEmission = 1
	honoo.LightInfluence = 0
	honoo.Rotation = api.NumberRange.new(0, 360)
	honoo.RotSpeed = api.NumberRange.new(-60, 60)
	honoo.Parent = part
	local hinoko = api.Instance.new("ParticleEmitter")
	hinoko.Name = "Hinoko"
	hinoko.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	hinoko.Rate = math.min(4 * s, 20)
	hinoko.Lifetime = api.NumberRange.new(1.5, 3)
	hinoko.Speed = api.NumberRange.new(5, 9)
	hinoko.SpreadAngle = api.Vector2.new(25, 25)
	hinoko.Acceleration = api.Vector3.new(0, 1, 3)
	hinoko.Size = seq(api, 0.18 * math.max(s, 1), 0)
	hinoko.Color = api.ColorSequence.new(api.Color3.fromRGB(255, 160, 70))
	hinoko.LightEmission = 1
	hinoko.LightInfluence = 0
	hinoko.Parent = part
end

-- 黒い煙（伊賀1 の kemuriOf と同じ作り。s は大きさ）
local function kemuriOf(api: Api, part: any, s: number)
	local kemuri = api.Instance.new("ParticleEmitter")
	kemuri.Name = "Kemuri"
	kemuri.Texture = "rbxasset://textures/particles/smoke_main.dds"
	kemuri.Rate = 2.4
	kemuri.Lifetime = api.NumberRange.new(10, 16)
	kemuri.Speed = api.NumberRange.new(7 * s, 11 * s)
	kemuri.SpreadAngle = api.Vector2.new(8, 8)
	kemuri.Acceleration = api.Vector3.new(0, 0.6, 3.2)
	kemuri.Size = seq(api, 9 * s, 44 * s)
	kemuri.Transparency = api.NumberSequence.new({
		api.NumberSequenceKeypoint.new(0, 1),
		api.NumberSequenceKeypoint.new(0.08, 0.45),
		api.NumberSequenceKeypoint.new(1, 1),
	})
	kemuri.Color = api.ColorSequence.new(api.Color3.fromRGB(62, 58, 56))
	kemuri.LightInfluence = 1
	kemuri.Rotation = api.NumberRange.new(0, 360)
	kemuri.RotSpeed = api.NumberRange.new(-15, 15)
	kemuri.Parent = part
end

-- 部品の並びを組んで、親なしの Folder（名前は hyo.FOLDER。印 hyo.MARK に版 hyo.VERSION と、数の Attribute つき）で返す。
-- hyo は部品の表（その並びを作った表のモジュール）。(cx, cz) は区画の中心、ue は床の上の面の高さ（道具は 0、サーバーは
-- 床の上の面）
function Iga2ShinShiroKumitate.kumu(
	api: Api,
	hyo: ShiroHyo.KumitateHyo,
	list: { ShiroHyo.Buhin },
	cx: number,
	ue: number,
	cz: number
): (any, Naiyo)
	local naiyo: Naiyo = { buhin = 0, matomari = 0, akari = 0, honoo = 0, kemuri = 0, tooku = 0 }
	local folder = api.Instance.new("Folder")
	folder.Name = hyo.FOLDER
	local groups: { [string]: any } = {}
	local tooku: { [string]: boolean } = {}
	for _, buhin in list do
		local group = groups[buhin.group]
		if not group then
			group = api.Instance.new("Model")
			group.Name = buhin.group
			group.ModelStreamingMode = api.Enum.ModelStreamingMode.Atomic
			group.Parent = folder
			groups[buhin.group] = group
			naiyo.matomari += 1
		end
		if buhin.tooku and not tooku[buhin.group] then
			tooku[buhin.group] = true
			group.ModelStreamingMode = api.Enum.ModelStreamingMode.Persistent
			naiyo.tooku += 1
		end
		local part = api.Instance.new("Part")
		part.Name = buhin.name
		if buhin.shape and buhin.shape ~= "Block" then
			part.Shape = (api.Enum.PartType :: any)[buhin.shape]
		end
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		local transparency = buhin.transparency or 0
		local _, top = hyo.takasaOf(buhin)
		-- 影は、平たい物・見えない物・光る物（Neon）・細かい物（狭間・鋲・格子）には落とさせない
		part.CastShadow = top > hyo.HIRATAI
			and transparency < 1
			and buhin.material ~= "Neon"
			and math.max(buhin.sx, buhin.sy, buhin.sz) >= 2.5
		part.Size = api.Vector3.new(buhin.sx, buhin.sy, buhin.sz)
		part.CFrame = api.CFrame.new(cx + buhin.x, ue + buhin.y, cz + buhin.z)
			* api.CFrame.Angles(0, math.rad(buhin.yaw), 0)
			* api.CFrame.Angles(math.rad(buhin.pitch or 0), 0, math.rad(buhin.roll or 0))
		part.Color = rgb(api, buhin.color)
		part.Material = (api.Enum.Material :: any)[buhin.material]
		part.Transparency = transparency
		part.TopSurface = api.Enum.SurfaceType.Smooth
		part.BottomSurface = api.Enum.SurfaceType.Smooth
		local honoo, akari = buhin.honoo, buhin.akari
		if honoo then
			naiyo.honoo += 1
			honooOf(api, part, honoo.okisa)
			if honoo.kemuri then
				naiyo.kemuri += 1
				kemuriOf(api, part, math.clamp(honoo.okisa / 3, 0.6, 2))
			end
		end
		if akari then
			naiyo.akari += 1
			akariOf(api, part, akari.range, akari.brightness, akari.color)
		elseif honoo then
			naiyo.akari += 1
			akariOf(api, part, 14 + 12 * honoo.okisa, 2, HONOO_AKARI)
		end
		part.Parent = group
		naiyo.buhin += 1
	end
	folder:SetAttribute(hyo.MARK, hyo.VERSION)
	folder:SetAttribute("Kazu", naiyo.buhin)
	folder:SetAttribute("Akari", naiyo.akari)
	folder:SetAttribute("Honoo", naiyo.honoo)
	return folder, naiyo
end

return Iga2ShinShiroKumitate
