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
--   honoo と akari の両方を持つ部品は、PointLight を 1 つだけ付け、akari の値を使う。炎・煙・明かりの作りは ShiroHonoo.luau
--   （段で燃え広がる城の炎の描き手と同じ関数。#348。ここは色と量を渡さないので、今までと同じ炎）
-- - kyotenIro（拠点 ID）を持つ部品には、タグ KyotenIro と Attribute の Kyoten を付ける（#351。伊賀1 の景色の道具の拠点の布と
--   同じ印。出撃している間、KyotenService が拠点の今の所属の軍の色に塗る）
-- - materialVariant を持つ部品は、Part の MaterialVariant にその名前を入れる（#349。MaterialVariant は MaterialService に
--   道具 tools/place/moyo.luau が置く。無ければ素の材質のまま見える）
-- - mon を持つ部品には、紋の面（Decal。名前は Kamon.MEN、Color3 は Kamon.IRO。伊賀1 の景色の道具の紋の板と同じ作り）を、
--   面ごとに 1 つ付ける（#351）。mon.kamon（クラン）があれば、紋の表（Kamon.luau）の画像を貼る（替えない紋。画像の ID が
--   空なら空の面）。無ければ空の面で組み、KyotenService が色と同じ見回りで、今の所属の軍の紋を貼る
-- - lod を持つ部品のまとまりは、Model の LevelOfDetail を StreamingMesh にする（#374。遠くでは粗い形で見せる。Atomic のまま）
-- - hari を持つ部品には、並びの 1 枚ごとに、貼る画像（名前は HARI、画像は Config の ShiroHari 節の ID、Color3 は iro）を、面ごとに
--   1 つ付ける（#373。蜘蛛の巣）。tile のある 1 枚は Texture（くり返し。床を覆う大きな板）、無い 1 枚は Decal。ID が 0 の間は
--   付けない（部品は置く）
local Config = require("./Config")
local Kamon = require("./Kamon")
local Mejirushi = require("./Mejirushi")
local ShiroHonoo = require("./ShiroHonoo")
local ShiroHyo = require("./ShiroHyo")

local Iga2ShinShiroKumitate = {}

-- 貼る画像の Decal の名前（#373）
Iga2ShinShiroKumitate.HARI = "Hari"

-- Roblox の型と Instance（サーバーはグローバルを、道具の Lune の検査は @lune/roblox を渡す）
export type Api = ShiroHonoo.Api

-- 組んだ物の数。buhin は Part、matomari は Model、akari は PointLight、honoo は炎、kemuri は煙、tooku は Persistent の Model、
-- iro は拠点の所属で塗り替える印を付けた Part、mon は紋の面（Decal）、hari は貼る画像（Decal と Texture）
export type Naiyo = {
	buhin: number,
	matomari: number,
	akari: number,
	honoo: number,
	kemuri: number,
	tooku: number,
	iro: number,
	mon: number,
	hari: number,
}

local function rgb(api: Api, color: { number }): any
	return api.Color3.fromRGB(color[1], color[2], color[3])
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
	local naiyo: Naiyo =
		{ buhin = 0, matomari = 0, akari = 0, honoo = 0, kemuri = 0, tooku = 0, iro = 0, mon = 0, hari = 0 }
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
		if buhin.lod then
			group.LevelOfDetail = api.Enum.ModelLevelOfDetail.StreamingMesh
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
		if buhin.materialVariant then
			part.MaterialVariant = buhin.materialVariant
		end
		part.Transparency = transparency
		if buhin.reflectance then
			part.Reflectance = buhin.reflectance
		end
		part.TopSurface = api.Enum.SurfaceType.Smooth
		part.BottomSurface = api.Enum.SurfaceType.Smooth
		local honoo, akari = buhin.honoo, buhin.akari
		if honoo then
			naiyo.honoo += 1
			ShiroHonoo.honoo(api, part, honoo.okisa)
			if honoo.kemuri then
				naiyo.kemuri += 1
				ShiroHonoo.kemuri(api, part, math.clamp(honoo.okisa / 3, 0.6, 2))
			end
		end
		if akari then
			naiyo.akari += 1
			ShiroHonoo.akari(api, part, akari.range, akari.brightness, akari.color)
		elseif honoo then
			naiyo.akari += 1
			ShiroHonoo.akari(
				api,
				part,
				ShiroHonoo.AKARI_RANGE + ShiroHonoo.AKARI_RANGE_OKISA * honoo.okisa,
				ShiroHonoo.AKARI_BRIGHTNESS,
				ShiroHonoo.AKARI_IRO
			)
		end
		if buhin.kyotenIro then
			naiyo.iro += 1
			part:AddTag(Mejirushi.KYOTEN_IRO)
			part:SetAttribute(Mejirushi.KYOTEN_IRO_KYOTEN, buhin.kyotenIro)
		end
		local mon = buhin.mon
		if mon then
			for _, men in mon.men do
				naiyo.mon += 1
				local kamon = api.Instance.new("Decal")
				kamon.Name = Kamon.MEN
				kamon.Face = (api.Enum.NormalId :: any)[men]
				kamon.Texture = Kamon.gazoOf(mon.kamon)
				kamon.Color3 = rgb(api, Kamon.IRO)
				kamon.Parent = part
			end
		end
		for _, hari in buhin.hari or {} do
			local id = (Config.ShiroHari :: { [string]: number })[hari.gazo] or 0
			if id <= 0 then
				continue
			end
			local tile = hari.tile
			for _, men in hari.men do
				naiyo.hari += 1
				local gazo = api.Instance.new(if tile then "Texture" else "Decal")
				gazo.Name = Iga2ShinShiroKumitate.HARI
				gazo.Face = (api.Enum.NormalId :: any)[men]
				gazo.Texture = `rbxassetid://{id}`
				gazo.Color3 = rgb(api, hari.iro)
				if tile then
					gazo.StudsPerTileU = tile[1]
					gazo.StudsPerTileV = tile[2]
					gazo.OffsetStudsU = tile[3] or 0
					gazo.OffsetStudsV = tile[4] or 0
				end
				gazo.Parent = part
			end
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
