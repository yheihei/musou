--!strict
-- 伊賀4 の遠景の部品の並び（#401。Iga4Enkei.luau。山並みの身代わりと下地）の検査。地形の高さの図（Iga4Chikei）から、
-- 身代わりが地形の中に埋まること・読み込みの外から稜線の上に見えることを確かめる。値の表は持たない（数と大小だけ）

local Haichi = require("./Haichi")
local Iga4Chikei = require("./Iga4Chikei")
local Iga4Enkei = require("./Iga4Enkei")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local list = Iga4Enkei.buhinOf()
local karada = Iga4Enkei.karadaOf()
local haichi = Haichi.get(Iga4Enkei.STAGE) :: Haichi.Haichi
local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
local HANI = Iga4Chikei.HANI

local function hakoOf(buhin: Iga4Enkei.Buhin): (number, number, number, number)
	return buhin.x - buhin.sx / 2, buhin.x + buhin.sx / 2, buhin.z - buhin.sz / 2, buhin.z + buhin.sz / 2
end

local function hajimari(text: string, prefix: string): boolean
	return string.sub(text, 1, #prefix) == prefix
end

test(
	"遠景は山並みの身代わり（楕円の体）と下地の板だけ。くさびの山・家・明かりは無く、数は上限の内で、部品は Roblox の大きさの上限に収まる",
	function()
		expect(Iga4Enkei.buhinOf()).toEqual(list)
		expect(#list <= Iga4Enkei.BUHIN_MAX).toBe(true)
		expect(#karada).toBe(#Iga4Enkei.YAMA)
		local names: { [string]: boolean } = {}
		local kazu: { [string]: number } = {}
		for _, buhin in list do
			expect(buhin.group).toBe(Iga4Enkei.MODEL)
			expect(names[buhin.name]).toBe(nil)
			names[buhin.name] = true
			expect(buhin.yaw).toBe(0)
			expect(buhin.pitch).toBe(nil)
			expect(buhin.roll).toBe(nil)
			expect(buhin.akari).toBe(nil)
			expect(buhin.honoo).toBe(nil)
			expect(buhin.kyotenIro).toBe(nil)
			expect(buhin.mon).toBe(nil)
			for _, okisa in { buhin.sx, buhin.sy, buhin.sz } do
				expect(okisa > 0 and okisa <= 2048).toBe(true)
			end
			local shu = string.match(buhin.name, "^(%a-)[NSEW]%d*$") :: string
			kazu[shu] = (kazu[shu] or 0) + 1
			-- 身代わりは楕円の体、下地は箱
			expect(buhin.shape).toBe(if shu == "Yama" then Iga4Enkei.DAEN else nil)
		end
		expect(kazu).toEqual({ Yama = #Iga4Enkei.YAMA, Shitaji = 6 })
		-- 四方に身代わりがある
		local gawa: { [string]: number } = {}
		for _, yama in Iga4Enkei.YAMA do
			gawa[yama.gawa] = (gawa[yama.gawa] or 0) + 1
		end
		for _, g in { "N", "S", "E", "W" } do
			expect((gawa[g] or 0) >= 4).toBe(true)
		end
	end
)

test(
	"どの部品も区画の外で、地形の範囲の中。身代わりの部品は体の並びと同じ場所と大きさ",
	function()
		expect(Iga4Enkei.KUKAKU).toEqual({ sizeX = mejirushi.kukakuSizeX, sizeZ = mejirushi.kukakuSizeZ })
		expect(Iga4Enkei.KUKAKU).toEqual(Iga4Chikei.KUKAKU)
		local hanX, hanZ = mejirushi.kukakuSizeX / 2, mejirushi.kukakuSizeZ / 2
		for _, buhin in list do
			local x0, x1, z0, z1 = hakoOf(buhin)
			if not (x0 >= hanX or x1 <= -hanX or z0 >= hanZ or z1 <= -hanZ) then
				error(`{buhin.name} が区画の中にかかる（{x0}〜{x1}, {z0}〜{z1}）`)
			end
			if x0 < HANI.minX or x1 > HANI.maxX or z0 < HANI.minZ or z1 > HANI.maxZ then
				error(`{buhin.name} が地形の範囲の外へ出る（{x0}〜{x1}, {z0}〜{z1}）`)
			end
		end
		for index, k in karada do
			local buhin = list[index]
			expect(hajimari(buhin.name, `Yama{k.gawa}`)).toBe(true)
			expect(buhin.x).toBeNear(k.x, 1e-3)
			expect(buhin.y).toBeNear(k.y, 1e-3)
			expect(buhin.z).toBeNear(k.z, 1e-3)
			expect(buhin.sx).toBeNear(k.hx * 2, 1e-3)
			expect(buhin.sy).toBeNear(k.hy * 2, 1e-3)
			expect(buhin.sz).toBeNear(k.hz * 2, 1e-3)
		end
	end
)

test(
	"身代わりは地形の中に埋まる: 体の上の面は、足もとのどこでも地形の上面より UMERU の半分以上低い（組む時と別の点で読む）。頂は稜線の半分より高い",
	function()
		local amari = Iga4Enkei.UMERU / 2
		for index, k in karada do
			local name = list[index].name
			-- 組む時の格子（KIZAMI）とずらした細かい格子で読む
			local x = k.x - k.hx + 3
			while x <= k.x + k.hx do
				local z = k.z - k.hz + 3
				while z <= k.z + k.hz do
					local ue = Iga4Enkei.ueOf(k, x, z)
					if ue then
						local chikei = Iga4Chikei.takasa(x, z)
						if ue > chikei - amari then
							error(`{name} が ({x}, {z}) で地形から出る（体 {ue}、地形 {chikei}）`)
						end
					end
					z += 8
				end
				x += 8
			end
			-- 体の頂は、真上の地形（稜線）の半分より高い（低すぎる体は稜線の代わりにならない）
			local itadaki = k.y + k.hy
			expect(Iga4Enkei.ueOf(k, k.x, k.z)).toBeNear(itadaki, 1e-9)
			expect(itadaki > Iga4Chikei.takasa(k.x, k.z) * 0.5).toBe(true)
			expect(Iga4Enkei.ueOf(k, k.x + k.hx * 2, k.z)).toBe(nil)
		end
	end
)

test(
	"高さは地形の高さの図から組む時に決まる: 図を一律に下げると体も同じだけ下がり、平らな図では頂が図より UMERU 低い",
	function()
		local sageta = Iga4Enkei.karadaOf(function(x: number, z: number): (number, number?)
			return Iga4Chikei.takasa(x, z) - 50, nil
		end)
		for index, k in karada do
			expect(sageta[index].x).toBe(k.x)
			expect(sageta[index].z).toBe(k.z)
			expect(sageta[index].y).toBeNear(k.y - 50, 1e-6)
		end
		local function tairaZu(): (number, number?)
			return 100, nil
		end
		for _, k in Iga4Enkei.karadaOf(tairaZu) do
			expect(k.y + k.hy).toBeNear(100 - Iga4Enkei.UMERU, 1e-6)
		end
		-- 部品の並びも、渡した図で組む（道具が、段の倍率を変えた地形の図を渡す）
		for index, buhin in Iga4Enkei.buhinOf(tairaZu) do
			if index <= #karada then
				expect(buhin.y + buhin.sy / 2).toBeNear(100 - Iga4Enkei.UMERU, 1e-3)
			else
				expect(buhin).toEqual(list[index])
			end
		end
	end
)

test(
	"下地は地形の底より下で、区画の外の地形の範囲を覆う（区画の中には敷かない）",
	function()
		local ita: { Iga4Enkei.Buhin } = {}
		for _, buhin in list do
			if hajimari(buhin.name, "Shitaji") then
				table.insert(ita, buhin)
				expect(buhin.y + buhin.sy / 2 < HANI.soko).toBe(true)
			end
		end
		local hanX, hanZ = mejirushi.kukakuSizeX / 2, mejirushi.kukakuSizeZ / 2
		-- 板の継ぎ目に当たらない点で読む
		local x = HANI.minX + 5
		while x < HANI.maxX do
			local z = HANI.minZ + 5
			while z < HANI.maxZ do
				local kazu = 0
				for _, buhin in ita do
					local x0, x1, z0, z1 = hakoOf(buhin)
					if x >= x0 and x <= x1 and z >= z0 and z <= z1 then
						kazu += 1
					end
				end
				local naka = math.abs(x) < hanX and math.abs(z) < hanZ
				if kazu ~= (if naka then 0 else 1) then
					error(`({x}, {z}) の下地が {kazu} 枚（区画の中か {tostring(naka)}）`)
				end
				z += 16
			end
			x += 16
		end
	end
)

-- (px, pz) の目の高さ eye から、北から東回りの向き yaw（度）を見た時の、kara〜made 先の地形のいちばん高い仰角（度）
local function chikeiGyokaku(px: number, pz: number, eye: number, yaw: number, kara: number, made: number): number
	local rad = math.rad(yaw)
	local dx, dz = math.sin(rad), -math.cos(rad)
	local best = -90
	local d = kara
	while d <= made do
		local x, z = px + dx * d, pz + dz * d
		if x < HANI.minX or x > HANI.maxX or z < HANI.minZ or z > HANI.maxZ then
			break
		end
		best = math.max(best, math.deg(math.atan2(Iga4Chikei.takasa(x, z) - eye, d)))
		d += 16
	end
	return best
end

-- 同じ向きの、読み込みの外（kara より先）の身代わりのいちばん高い仰角（度）
local function enkeiGyokaku(px: number, pz: number, eye: number, yaw: number, kara: number): number
	local rad = math.rad(yaw)
	local dx, dz = math.sin(rad), -math.cos(rad)
	local best = -90
	local d = kara
	while d <= 2800 do
		local x, z = px + dx * d, pz + dz * d
		for _, k in karada do
			local ue = Iga4Enkei.ueOf(k, x, z)
			if ue then
				best = math.max(best, math.deg(math.atan2(ue - eye, d)))
			end
		end
		d += 8
	end
	return best
end

test(
	"身代わりは、読み込み（操作キャラから 1000）の外の稜線として見える: 連合の本陣から北・西の尾根から東・東の山から西・本山の上から南の画で、左右 30 度の半分より多くの向きで、読み込まれた地形の稜線より 1 度以上高い",
	function()
		local yomikomi = Iga4Chikei.MIRU_KYORI.yomikomi
		local honjin: { name: string, x: number, z: number, yaw: number }? = nil
		for _, miru in Iga4Chikei.MIRU do
			if miru.name == "HonjinKita" then
				honjin = miru
			end
		end
		assert(honjin, "連合の本陣から北を見る所が無い")
		local dai: { [string]: Iga4Chikei.Dai } = {}
		for _, kyoten in Iga4Chikei.KYOTEN do
			dai[kyoten.id] = kyoten
		end
		local miruTokoro = {
			{ name = "HonjinKita", x = honjin.x, z = honjin.z, yaw = honjin.yaw },
			{ name = "OneHigashi", x = dai.OneToride.x, z = dai.OneToride.z, yaw = 90 },
			{ name = "KohakuNishi", x = dai.KohakuJin.x, z = dai.KohakuJin.z, yaw = -90 },
			{ name = "HonzanMinami", x = dai.SaikaHonjin.x, z = dai.SaikaHonjin.z, yaw = 180 },
		}
		for _, miru in miruTokoro do
			local eye = Iga4Chikei.takasa(miru.x, miru.z) + Iga4Chikei.MIRU_TAKASA
			local mieru, zenbu = 0, 0
			local agari = 0
			for zure = -30, 30, 3 do
				local yaw = miru.yaw + zure
				local yonda = chikeiGyokaku(miru.x, miru.z, eye, yaw, 16, yomikomi)
				local enkei = enkeiGyokaku(miru.x, miru.z, eye, yaw, yomikomi)
				zenbu += 1
				if enkei >= yonda + 1 then
					mieru += 1
					agari += enkei - yonda
				end
				-- 身代わりは、地形が全部読み込まれた時の稜線を越えない（地形の中に埋まっている）
				local subete = chikeiGyokaku(miru.x, miru.z, eye, yaw, 16, 4000)
				if enkei > subete + 0.5 then
					error(
						`{miru.name} の向き {yaw} で、身代わり（{enkei} 度）が地形の稜線（{subete} 度）を越える`
					)
				end
			end
			if mieru * 2 <= zenbu then
				error(`{miru.name}: 身代わりが見える向きが {mieru}/{zenbu}`)
			end
			-- 見える向きでは、稜線が平均 2 度以上高くなる
			expect(agari / mieru >= 2).toBe(true)
		end
	end
)

test(
	"遠景を包む箱は、ほかの区画（配置の構成に区画の中心を持つステージ）の範囲から 1024 以上離れる",
	function()
		local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
		for _, buhin in list do
			local a, b, c, d = hakoOf(buhin)
			x0, x1, z0, z1 = math.min(x0, a), math.max(x1, b), math.min(z0, c), math.max(z1, d)
		end
		local chushin = mejirushi.kariKukaku :: { x: number, z: number }
		expect({ chushin.x, chushin.z }).toEqual({ Iga4Chikei.CENTER.x, Iga4Chikei.CENTER.z })
		local kazu = 0
		for id, teigi in Haichi.definitions do
			local m = teigi.shikenMejirushi
			local c = if m then m.kariKukaku else nil
			if id == Iga4Enkei.STAGE or not m or not c then
				continue
			end
			local dx = math.max(c.x - m.kukakuSizeX / 2 - (chushin.x + x1), chushin.x + x0 - (c.x + m.kukakuSizeX / 2))
			local dz = math.max(c.z - m.kukakuSizeZ / 2 - (chushin.z + z1), chushin.z + z0 - (c.z + m.kukakuSizeZ / 2))
			local aida = math.floor(math.max(dx, dz))
			if aida < 1024 then
				error(`遠景が {id} の区画から {aida}`)
			end
			kazu += 1
		end
		expect(kazu >= 2).toBe(true)
	end
)

-- Roblox の型の代わり（kumu が書く値を覚えるだけの表）
local function niseApi(): (Iga4Enkei.Api, { any })
	local tsukutta: { any } = {}
	local function eda(path: string): any
		return setmetatable({ path = path }, {
			__index = function(self: any, key: string): any
				local ko = eda(`{path}.{key}`)
				rawset(self, key, ko)
				return ko
			end,
		})
	end
	local api: Iga4Enkei.Api = {
		Instance = {
			new = function(className: string): any
				local instance = { ClassName = className, attributes = {} }
				function instance.SetAttribute(self: any, name: string, value: any)
					self.attributes[name] = value
				end
				table.insert(tsukutta, instance)
				return instance
			end,
		},
		Vector3 = {
			new = function(x: number, y: number, z: number): any
				return { x = x, y = y, z = z }
			end,
		},
		CFrame = {
			new = function(x: number, y: number, z: number): any
				return { x = x, y = y, z = z }
			end,
		},
		Color3 = {
			fromRGB = function(r: number, g: number, b: number): any
				return { r = r, g = g, b = b }
			end,
		},
		Enum = eda("Enum"),
	}
	return api, tsukutta
end

test(
	"組み立て: Model 1 つ（Persistent）に、当たりなし・影なしの部品。身代わりには球の SpecialMesh が付き、区画の中心のぶんずれる",
	function()
		local api, tsukutta = niseApi()
		local chushin = { x = Iga4Chikei.CENTER.x, z = Iga4Chikei.CENTER.z }
		local model, kazu = Iga4Enkei.kumu(api, chushin, "Persistent")
		expect(kazu).toBe(#list)
		expect(model.ClassName).toBe("Model")
		expect(model.Name).toBe(Iga4Enkei.MODEL)
		expect(model.attributes[Iga4Enkei.MARK]).toBe(Iga4Enkei.VERSION)
		expect(model.attributes.Streaming).toBe("Persistent")
		expect(model.attributes.Kazu).toBe(#list)
		expect(model.ModelStreamingMode).toBe(api.Enum.ModelStreamingMode.Persistent)
		local parts, meshes = 0, 0
		for _, instance in tsukutta do
			if instance.ClassName == "Part" then
				parts += 1
				local buhin = list[parts]
				expect(instance.Name).toBe(buhin.name)
				expect(instance.Parent).toBe(model)
				expect(instance.Anchored).toBe(true)
				expect(instance.CanCollide).toBe(false)
				expect(instance.CanTouch).toBe(false)
				expect(instance.CanQuery).toBe(false)
				expect(instance.CastShadow).toBe(false)
				expect(instance.Size).toEqual({ x = buhin.sx, y = buhin.sy, z = buhin.sz })
				expect(instance.CFrame).toEqual({ x = chushin.x + buhin.x, y = buhin.y, z = chushin.z + buhin.z })
			elseif instance.ClassName == "SpecialMesh" then
				meshes += 1
				expect(instance.MeshType).toBe(api.Enum.MeshType.Sphere)
				expect(instance.Parent.ClassName).toBe("Part")
				expect(hajimari(instance.Parent.Name, "Yama")).toBe(true)
			end
		end
		expect(parts).toBe(#list)
		expect(meshes).toBe(#Iga4Enkei.YAMA)
		-- ほかの読み込み方
		local atomic = Iga4Enkei.kumu(api, chushin, "Atomic")
		expect(atomic.ModelStreamingMode).toBe(api.Enum.ModelStreamingMode.Atomic)
	end
)
