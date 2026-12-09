--!strict
-- 伊賀4 の遠景の部品の並び（#401。Iga4Enkei.luau。山並みの身代わりと下地）の検査。地形の高さの図（Iga4Chikei）から、
-- 手前の層が地形の中に埋まること・読み込みの外から稜線の上に見えること、奥の層がその上に重なること、遠い層ほど霧の
-- 色へ寄ることを確かめる。値の表は持たない（数と大小だけ）

local Config = require("./Config")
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

local function umeru(k: Iga4Enkei.Karada): boolean
	return Iga4Enkei.SO[k.so].umeru
end

-- 部品の水平の箱（塊は回した向きの外接の箱、下地は軸に平行な板）
local function hakoOf(index: number): (number, number, number, number)
	local buhin = list[index]
	local k = karada[index]
	if k then
		local hx, _, hz = Iga4Enkei.hanbunOf(k)
		return k.x - hx, k.x + hx, k.z - hz, k.z + hz
	end
	return buhin.x - buhin.sx / 2, buhin.x + buhin.sx / 2, buhin.z - buhin.sz / 2, buhin.z + buhin.sz / 2
end

local FUMOTO_KAZU = 0
for _, fumoto in Iga4Enkei.FUMOTO do
	FUMOTO_KAZU += fumoto.kazu
end

local function hajimari(text: string, prefix: string): boolean
	return string.sub(text, 1, #prefix) == prefix
end

test(
	"遠景は角を上へ回した塊の山並み（3 つの層と奥の裾）と下地の板だけ。楕円・家・明かりは無く、数は上限 92 の内で、部品は Roblox の大きさの上限に収まる",
	function()
		expect(Iga4Enkei.buhinOf()).toEqual(list)
		-- 描く数を伊賀3 の本陣から北の最大（153）の 1.2 倍の内に収める見込みの数（#401）
		expect(Iga4Enkei.BUHIN_MAX <= 92).toBe(true)
		expect(#list <= Iga4Enkei.BUHIN_MAX).toBe(true)
		local zenbu = 0
		for _, nami in Iga4Enkei.NAMI do
			zenbu += nami.kazu
		end
		expect(#karada).toBe(zenbu + FUMOTO_KAZU)
		local names: { [string]: boolean } = {}
		local kazu: { [string]: number } = {}
		for index, buhin in list do
			expect(buhin.group).toBe(Iga4Enkei.MODEL)
			expect(names[buhin.name]).toBe(nil)
			names[buhin.name] = true
			-- 形は箱だけ（楕円の SpecialMesh も、くさびも使わない）
			expect(buhin.shape).toBe(nil)
			expect(buhin.akari).toBe(nil)
			expect(buhin.honoo).toBe(nil)
			expect(buhin.kyotenIro).toBe(nil)
			expect(buhin.mon).toBe(nil)
			for _, okisa in { buhin.sx, buhin.sy, buhin.sz } do
				expect(okisa > 0 and okisa <= 2048).toBe(true)
			end
			local shu = string.match(buhin.name, "^(%a-)[NSEW]%d*$") :: string
			kazu[shu] = (kazu[shu] or 0) + 1
			local k = karada[index]
			if hajimari(shu, "Yama") then
				expect(shu).toBe(`Yama{k.so}`)
				-- 見る向きの面の中で角が上に来る（左右の斜面が 25〜65 度）
				expect(k.roll >= 25 and k.roll <= 65).toBe(true)
			elseif shu == "Fumoto" then
				expect(k.fumoto).toBe(true)
			end
		end
		local yama = { Mae = 0, Naka = 0, Oku = 0 }
		for _, nami in Iga4Enkei.NAMI do
			yama[nami.so] += nami.kazu
		end
		expect(kazu).toEqual({
			YamaMae = yama.Mae,
			YamaNaka = yama.Naka,
			YamaOku = yama.Oku,
			Fumoto = FUMOTO_KAZU,
			Shitaji = 6,
		})
		-- 四方に手前と奥の層があり、北（本陣から見上げる向き）は 3 層
		local so: { [string]: { [string]: boolean } } = {}
		for _, k in karada do
			so[k.gawa] = so[k.gawa] or {}
			so[k.gawa][k.so] = true
		end
		for _, g in { "N", "S", "E", "W" } do
			expect(so[g].Mae and so[g].Oku).toBe(true)
		end
		expect(so.N.Naka).toBe(true)
		-- 隣どうしで、回す角と大きさが変わる（同じ形の繰り返しにしない）
		for index = 2, #karada do
			local a, b = karada[index - 1], karada[index]
			if a.so == b.so and a.gawa == b.gawa and not a.fumoto and not b.fumoto then
				expect(a.roll ~= b.roll and a.sx ~= b.sx).toBe(true)
			end
		end
	end
)

test(
	"どの部品も区画の外。手前の層と下地は地形の範囲の中、奥の層は範囲の外で、区画から OKU_HANARE 以上離れる。部品は塊の並びと同じ場所と大きさ",
	function()
		expect(Iga4Enkei.KUKAKU).toEqual({ sizeX = mejirushi.kukakuSizeX, sizeZ = mejirushi.kukakuSizeZ })
		expect(Iga4Enkei.KUKAKU).toEqual(Iga4Chikei.KUKAKU)
		expect(Iga4Enkei.OKU_HANARE > Iga4Chikei.MIRU_KYORI.chikai).toBe(true)
		local hanX, hanZ = mejirushi.kukakuSizeX / 2, mejirushi.kukakuSizeZ / 2
		for index, buhin in list do
			local x0, x1, z0, z1 = hakoOf(index)
			if not (x0 >= hanX or x1 <= -hanX or z0 >= hanZ or z1 <= -hanZ) then
				error(`{buhin.name} が区画の中にかかる（{x0}〜{x1}, {z0}〜{z1}）`)
			end
			local k = karada[index]
			local naka = x0 >= HANI.minX and x1 <= HANI.maxX and z0 >= HANI.minZ and z1 <= HANI.maxZ
			if k and not umeru(k) then
				if not (x0 >= HANI.maxX or x1 <= HANI.minX or z0 >= HANI.maxZ or z1 <= HANI.minZ) then
					error(`{buhin.name} が地形の範囲にかかる（{x0}〜{x1}, {z0}〜{z1}）`)
				end
				local hanare = math.max(x0 - hanX, -hanX - x1, z0 - hanZ, -hanZ - z1)
				if hanare < Iga4Enkei.OKU_HANARE then
					error(`{buhin.name} が区画から {hanare}`)
				end
			elseif not naka then
				error(`{buhin.name} が地形の範囲の外へ出る（{x0}〜{x1}, {z0}〜{z1}）`)
			end
		end
		for index, k in karada do
			local buhin = list[index]
			expect({ buhin.x, buhin.y, buhin.z, buhin.sx, buhin.sy, buhin.sz }).toEqual({
				k.x,
				k.y,
				k.z,
				k.sx,
				k.sy,
				k.sz,
			})
			expect({ buhin.yaw, buhin.pitch, buhin.roll }).toEqual({ k.yaw, k.pitch, k.roll })
		end
	end
)

test(
	"手前の層は地形の中に埋まる: 塊の上の面は、足もとのどこでも地形の上面より UMERU の半分以上低い（組む時と別の点で読む）。頂は稜線の半分より高い",
	function()
		local amari = Iga4Enkei.UMERU / 2
		local kazu = 0
		for index, k in karada do
			if not umeru(k) then
				continue
			end
			kazu += 1
			local name = list[index].name
			local hx, hy, hz = Iga4Enkei.hanbunOf(k)
			-- 組む時の格子（KIZAMI）とずらした細かい格子で読む
			local x = k.x - hx + 3
			while x <= k.x + hx do
				local z = k.z - hz + 3
				while z <= k.z + hz do
					local ue = Iga4Enkei.ueOf(k, x, z)
					if ue then
						local chikei = Iga4Chikei.takasa(x, z)
						if ue > chikei - amari then
							error(`{name} が ({x}, {z}) で地形から出る（塊 {ue}、地形 {chikei}）`)
						end
					end
					z += 6
				end
				x += 6
			end
			-- 塊の頂は、真ん中の地形（稜線）の半分より高い（低すぎる塊は稜線の代わりにならない）
			expect(k.y + hy > Iga4Chikei.takasa(k.x, k.z) * 0.5).toBe(true)
			expect(Iga4Enkei.ueOf(k, k.x + hx + 1, k.z)).toBe(nil)
		end
		expect(kazu > 0).toBe(true)
	end
)

test(
	"手前の層の高さは地形の高さの図から組む時に決まる: 図を一律に下げると塊も同じだけ下がり、平らな図では頂が図より UMERU 低い。奥の層は図によらない",
	function()
		local sageta = Iga4Enkei.karadaOf(function(x: number, z: number): (number, number?)
			return Iga4Chikei.takasa(x, z) - 50, nil
		end)
		for index, k in karada do
			expect(sageta[index].x).toBe(k.x)
			expect(sageta[index].z).toBe(k.z)
			expect(sageta[index].y).toBeNear(if umeru(k) then k.y - 50 else k.y, 1e-2)
		end
		local function tairaZu(): (number, number?)
			return 100, nil
		end
		local taira = Iga4Enkei.karadaOf(tairaZu)
		for index, k in taira do
			if umeru(k) then
				local _, hy = Iga4Enkei.hanbunOf(k)
				expect(k.y + hy).toBeNear(100 - Iga4Enkei.UMERU, 1e-2)
			else
				expect(k.y).toBe(karada[index].y)
			end
		end
		-- 部品の並びも、渡した図で組む（道具が、段の倍率を変えた地形の図を渡す）
		for index, buhin in Iga4Enkei.buhinOf(tairaZu) do
			local k = taira[index]
			if k then
				expect(buhin.y).toBe(k.y)
			else
				expect(buhin).toEqual(list[index])
			end
		end
	end
)

test(
	"奥の層の峰の下は裾が埋める: 裾（側ごとに 1 行）は地形の底より下まで下り、同じ側の峰の下の端より上で、峰より低い。峰は裾の長さの内",
	function()
		local fumotoOf: { [string]: Iga4Enkei.Fumoto } = {}
		for _, fumoto in Iga4Enkei.FUMOTO do
			if fumoto.sagasu == nil then
				expect(fumotoOf[fumoto.gawa]).toBe(nil)
				fumotoOf[fumoto.gawa] = fumoto
			end
		end
		local okuKazu = 0
		local kazu = 0
		for _, k in karada do
			if k.so ~= "Oku" then
				continue
			end
			local _, hy = Iga4Enkei.hanbunOf(k)
			local fumoto = fumotoOf[k.gawa]
			if k.fumoto then
				kazu += 1
				expect(k.y - hy < HANI.soko).toBe(true)
				expect(k.y + hy).toBeNear(fumoto.ue :: number, 1e-2)
			else
				-- 峰の下の端は裾の稜より下（峰の間の下に空が抜けない）、頂は裾の稜より 100 以上高い
				local ue = fumoto.ue :: number
				expect(k.y - hy < ue - 50).toBe(true)
				expect(k.y + hy > ue + 100).toBe(true)
				local ichi = if k.gawa == "N" or k.gawa == "S" then k.x else k.z
				expect(ichi >= fumoto.kara and ichi <= fumoto.made).toBe(true)
			end
		end
		for _, fumoto in fumotoOf do
			okuKazu += fumoto.kazu
		end
		expect(kazu).toBe(okuKazu)
	end
)

test(
	"下地は地形の底より下で、区画の外の地形の範囲を覆う（区画の中には敷かない）",
	function()
		local ita: { number } = {}
		for index, buhin in list do
			if hajimari(buhin.name, "Shitaji") then
				table.insert(ita, index)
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
				for _, index in ita do
					local x0, x1, z0, z1 = hakoOf(index)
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

-- 遠い層ほど霧の奥の色へ寄る（空気遠近）
local function akarusa(rgb: { number }): number
	return 0.299 * rgb[1] + 0.587 * rgb[2] + 0.114 * rgb[3]
end
local function saido(rgb: { number }): number
	local ue, shita = math.max(rgb[1], rgb[2], rgb[3]), math.min(rgb[1], rgb[2], rgb[3])
	return (ue - shita) / ue
end
local function hanare(a: { number }, b: { number }): number
	return math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2)
end

test(
	"層の色: 遠い層ほど霧の奥の色（青灰）に近く・明るく、森の色は彩度が低い。手前は濃い森の緑と岩の色を混ぜ、奥は青みの灰",
	function()
		expect(Iga4Enkei.KASUMI).toEqual(Config.Keshiki.Iga4.Hajime.Kiri.Decay)
		expect(Iga4Enkei.SO_JUN).toEqual({ "Mae", "Naka", "Oku" })
		for _, iro in { "mori", "iwa" } do
			for i = 2, #Iga4Enkei.SO_JUN do
				local mae = (Iga4Enkei.SO :: any)[Iga4Enkei.SO_JUN[i - 1]][iro] :: { number }
				local oku = (Iga4Enkei.SO :: any)[Iga4Enkei.SO_JUN[i]][iro] :: { number }
				expect(hanare(oku, Iga4Enkei.KASUMI) < hanare(mae, Iga4Enkei.KASUMI)).toBe(true)
				expect(akarusa(oku) > akarusa(mae)).toBe(true)
				if iro == "mori" then
					expect(saido(oku) < saido(mae)).toBe(true)
				end
			end
		end
		local mae, oku = Iga4Enkei.SO.Mae, Iga4Enkei.SO.Oku
		-- 手前の森は緑、岩は森より明るく彩度が低い
		expect(mae.mori[2] > mae.mori[1] and mae.mori[2] > mae.mori[3]).toBe(true)
		expect(akarusa(mae.iwa) > akarusa(mae.mori) and saido(mae.iwa) < saido(mae.mori)).toBe(true)
		-- 奥は青みの灰（青 > 緑 > 赤）
		for _, rgb in { oku.mori, oku.iwa } do
			expect(rgb[3] > rgb[2] and rgb[2] > rgb[1]).toBe(true)
		end
		-- どの層・側にも森と岩の両方がある（裾は森の色）
		local aru: { [string]: { [string]: boolean } } = {}
		for index, k in karada do
			local buhin = list[index]
			local so = Iga4Enkei.SO[k.so]
			expect(buhin.color).toEqual(so[k.iro])
			expect(buhin.material).toBe(so.zairyo[k.iro])
			if not k.fumoto then
				local key = `{k.so}{k.gawa}`
				aru[key] = aru[key] or {}
				aru[key][k.iro] = true
			end
		end
		for key, iro in aru do
			if not (iro.mori and iro.iwa) then
				error(`{key} に森と岩の両方が無い`)
			end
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

-- 同じ向きの、読み込みの外（kara より先）の塊（erabu が選ぶ物）のいちばん高い仰角（度）
local function enkeiGyokaku(
	px: number,
	pz: number,
	eye: number,
	yaw: number,
	kara: number,
	erabu: (k: Iga4Enkei.Karada) -> boolean
): number
	local rad = math.rad(yaw)
	local dx, dz = math.sin(rad), -math.cos(rad)
	local best = -90
	local erabareta: { Iga4Enkei.Karada } = {}
	for _, k in karada do
		if erabu(k) then
			table.insert(erabareta, k)
		end
	end
	local d = kara
	while d <= 3200 do
		local x, z = px + dx * d, pz + dz * d
		for _, k in erabareta do
			local ue = Iga4Enkei.ueOf(k, x, z)
			if ue then
				best = math.max(best, math.deg(math.atan2(ue - eye, d)))
			end
		end
		d += 8
	end
	return best
end

-- 見る所（連合の本陣から北・西の尾根から東・東の山から西・本山の上から南）
local function miruTokoroOf(): { { name: string, x: number, z: number, yaw: number } }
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
	return {
		{ name = "HonjinKita", x = honjin.x, z = honjin.z, yaw = honjin.yaw },
		{ name = "OneHigashi", x = dai.OneToride.x, z = dai.OneToride.z, yaw = 90 },
		{ name = "KohakuNishi", x = dai.KohakuJin.x, z = dai.KohakuJin.z, yaw = -90 },
		{ name = "HonzanMinami", x = dai.SaikaHonjin.x, z = dai.SaikaHonjin.z, yaw = 180 },
	}
end

test(
	"手前の層は、読み込み（操作キャラから 1000）の外の稜線として見える: 本陣から北・西の尾根から東・東の山から西・本山の上から南の画で、左右 30 度の半分より多くの向きで、読み込まれた地形の稜線より 1 度以上高い。地形の稜線は越えない",
	function()
		local yomikomi = Iga4Chikei.MIRU_KYORI.yomikomi
		for _, miru in miruTokoroOf() do
			local eye = Iga4Chikei.takasa(miru.x, miru.z) + Iga4Chikei.MIRU_TAKASA
			local mieru, zenbu = 0, 0
			local agari = 0
			for zure = -30, 30, 3 do
				local yaw = miru.yaw + zure
				local yonda = chikeiGyokaku(miru.x, miru.z, eye, yaw, 16, yomikomi)
				local enkei = enkeiGyokaku(miru.x, miru.z, eye, yaw, yomikomi, umeru)
				zenbu += 1
				if enkei >= yonda + 1 then
					mieru += 1
					agari += enkei - yonda
				end
				-- 手前の層は、地形が全部読み込まれた時の稜線を越えない（地形の中に埋まっている）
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
	"奥の層は、手前の稜線（読み込まれた地形と手前の層）の上に重なる: 4 つの画で、左右 30 度の半分より多くの向きで 0.5 度以上高い",
	function()
		local yomikomi = Iga4Chikei.MIRU_KYORI.yomikomi
		for _, miru in miruTokoroOf() do
			local eye = Iga4Chikei.takasa(miru.x, miru.z) + Iga4Chikei.MIRU_TAKASA
			local mieru, zenbu = 0, 0
			for zure = -30, 30, 3 do
				local yaw = miru.yaw + zure
				local temae = math.max(
					chikeiGyokaku(miru.x, miru.z, eye, yaw, 16, yomikomi),
					enkeiGyokaku(miru.x, miru.z, eye, yaw, yomikomi, umeru)
				)
				local oku = enkeiGyokaku(miru.x, miru.z, eye, yaw, 16, function(k: Iga4Enkei.Karada): boolean
					return not umeru(k)
				end)
				zenbu += 1
				if oku >= temae + 0.5 then
					mieru += 1
				end
			end
			if mieru * 2 <= zenbu then
				error(`{miru.name}: 奥の層が見える向きが {mieru}/{zenbu}`)
			end
		end
	end
)

-- 向き (dx, dy, dz)（長さ 1）へ (px, py, pz) から出した線が塊 k に入る距離。入らなければ nil。向きの行列は
-- CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, roll)（組み立ての検査が照らす形）
local function senOf(k: Iga4Enkei.Karada, p: { number }, d: { number }): number?
	local a, b, c = math.rad(k.yaw), math.rad(k.pitch), math.rad(k.roll)
	local ca, sa = math.cos(a), math.sin(a)
	local cb, sb = math.cos(b), math.sin(b)
	local cc, sc = math.cos(c), math.sin(c)
	local r = {
		ca * cc + sa * sb * sc,
		-ca * sc + sa * sb * cc,
		sa * cb,
		cb * sc,
		cb * cc,
		-sb,
		-sa * cc + ca * sb * sc,
		sa * sc + ca * sb * cc,
		ca * cb,
	}
	local ox, oy, oz = p[1] - k.x, p[2] - k.y, p[3] - k.z
	local e = { k.sx / 2, k.sy / 2, k.sz / 2 }
	local t0, t1 = -math.huge, math.huge
	for i = 1, 3 do
		local o = r[i] * ox + r[i + 3] * oy + r[i + 6] * oz
		local v = r[i] * d[1] + r[i + 3] * d[2] + r[i + 6] * d[3]
		if math.abs(v) < 1e-12 then
			if math.abs(o) > e[i] then
				return nil
			end
		else
			local u0, u1 = (-e[i] - o) / v, (e[i] - o) / v
			t0 = math.max(t0, math.min(u0, u1))
			t1 = math.min(t1, math.max(u0, u1))
		end
	end
	if t0 > t1 or t1 < 0 then
		return nil
	end
	return t0
end

test(
	"東・西の手前の層の裾と峰の間: 西の尾根から東・東の山から西の画で、裾が手前の層の稜線になる向きは 5 度より続かず、手前の層の下から稜線までに 2 度より大きな抜けが無い（#401）",
	function()
		-- 埋める裾の 1 本ずつ（縁に沿って並ぶ順）。少し傾き（向きは地形で決まる）、隣と隙間なく重なる
		for _, fumoto in Iga4Enkei.FUMOTO do
			if fumoto.sagasu == nil then
				continue
			end
			local hon: { Iga4Enkei.Karada } = {}
			for _, k in karada do
				if k.fumoto and k.so == "Mae" and k.gawa == fumoto.gawa then
					table.insert(hon, k)
				end
			end
			expect(#hon).toBe(fumoto.kazu)
			for _, k in hon do
				expect(k.roll ~= 0 and math.abs(k.roll) <= 10).toBe(true)
			end
			for index = 2, #hon do
				local a, b = hon[index - 1], hon[index]
				local aida = math.abs(if fumoto.gawa == "N" or fumoto.gawa == "S" then b.x - a.x else b.z - a.z)
				expect(aida < (a.sx + b.sx) / 2).toBe(true)
			end
		end
		local dai: { [string]: Iga4Chikei.Dai } = {}
		for _, kyoten in Iga4Chikei.KYOTEN do
			dai[kyoten.id] = kyoten
		end
		local yomikomi = Iga4Chikei.MIRU_KYORI.yomikomi
		for _, miru in { { id = "OneToride", gawa = "E", yaw = 90 }, { id = "KohakuJin", gawa = "W", yaw = -90 } } do
			local p = dai[miru.id]
			local me = { p.x, Iga4Chikei.takasa(p.x, p.z) + Iga4Chikei.MIRU_TAKASA, p.z }
			local erabareta: { Iga4Enkei.Karada } = {}
			for _, k in karada do
				if k.so == "Mae" and k.gawa == miru.gawa then
					table.insert(erabareta, k)
				end
			end
			local tsuzuki, saichou, mieru = 0, 0, 0
			for zure = -40, 40, 0.5 do
				local yaw = math.rad(miru.yaw + zure)
				-- 仰角を 0.1 度ずつ上げて、読み込みの外（水平に yomikomi より先）の手前の層に当たるか
				local atari: { boolean } = {}
				local ue: number? = nil
				local ueFumoto = false
				local shita: number? = nil
				for kizami = 0, 250 do
					local kaku = math.rad(-5 + kizami * 0.1)
					local d = { math.sin(yaw) * math.cos(kaku), math.sin(kaku), -math.cos(yaw) * math.cos(kaku) }
					local ataru, fumoto = false, false
					for _, k in erabareta do
						local t = senOf(k, me, d)
						if t and t * math.cos(kaku) >= yomikomi then
							ataru = true
							fumoto = k.fumoto == true
						end
					end
					atari[kizami] = ataru
					if ataru then
						shita = shita or kizami
						ue, ueFumoto = kizami, fumoto
					end
				end
				if ue then
					mieru += 1
					-- 手前の層の下の端から稜線までに、当たらない仰角（奥の山や空が抜けて、塊の下の角が浮いて見える）
					local nuke = 0
					for kizami = shita :: number, ue do
						if not atari[kizami] then
							nuke += 1
						end
					end
					if nuke * 0.1 > 2 then
						error(
							`{miru.id} の向き {miru.yaw + zure} で、手前の層の下に {nuke * 0.1} 度の抜け`
						)
					end
				end
				-- 稜線が裾の向きが続く長さ
				if ue and ueFumoto then
					tsuzuki += 1
					saichou = math.max(saichou, tsuzuki)
				else
					tsuzuki = 0
				end
			end
			expect(mieru > 0).toBe(true)
			if saichou * 0.5 >= 5 then
				error(`{miru.id}: 裾が稜線の向きが {saichou * 0.5} 度続く（平らな帯に見える）`)
			end
		end
	end
)

test(
	"遠景を包む箱は、ほかの区画（配置の構成に区画の中心を持つステージ）の範囲から 1024 以上離れる",
	function()
		local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
		for index in list do
			local a, b, c, d = hakoOf(index)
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

-- Roblox の型の代わり（kumu が書く値を覚えるだけの表。CFrame は位置と回した角の並びを覚える）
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
	local cframeMeta = {}
	local function cframe(x: number, y: number, z: number, kaiten: { { number } }): any
		return setmetatable({ x = x, y = y, z = z, kaiten = kaiten }, cframeMeta)
	end
	cframeMeta.__mul = function(a: any, b: any): any
		local kaiten = table.clone(a.kaiten)
		for _, k in b.kaiten do
			table.insert(kaiten, k)
		end
		return cframe(a.x, a.y, a.z, kaiten)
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
				return cframe(x, y, z, {})
			end,
			Angles = function(a: number, b: number, c: number): any
				return cframe(0, 0, 0, { { a, b, c } })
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
	"組み立て: Model 1 つ（Persistent）に、当たりなし・影なしの部品。塊は yaw・pitch・roll で回り、区画の中心のぶんずれる",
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
		local parts = 0
		for _, instance in tsukutta do
			expect(instance.ClassName == "Model" or instance.ClassName == "Part").toBe(true)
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
				expect({ instance.CFrame.x, instance.CFrame.y, instance.CFrame.z }).toEqual({
					chushin.x + buhin.x,
					buhin.y,
					chushin.z + buhin.z,
				})
				expect(instance.CFrame.kaiten).toEqual({
					{ 0, math.rad(buhin.yaw), 0 },
					{ math.rad(buhin.pitch or 0), 0, math.rad(buhin.roll or 0) },
				})
			end
		end
		expect(parts).toBe(#list)
		-- ほかの読み込み方
		local atomic = Iga4Enkei.kumu(api, chushin, "Atomic")
		expect(atomic.ModelStreamingMode).toBe(api.Enum.ModelStreamingMode.Atomic)
	end
)

test(
	"塊の上の面の高さ: 回していない箱は上の面、45 度回した菱形は頂で高く、外は nil",
	function()
		local hako: Iga4Enkei.Karada = {
			so = "Mae",
			gawa = "N",
			iro = "mori",
			x = 0,
			y = 10,
			z = 0,
			sx = 20,
			sy = 4,
			sz = 6,
			yaw = 0,
			pitch = 0,
			roll = 0,
		}
		expect(Iga4Enkei.ueOf(hako, 9, 2)).toBeNear(12, 1e-9)
		expect(Iga4Enkei.ueOf(hako, 11, 0)).toBe(nil)
		local hishi = table.clone(hako)
		hishi.sx, hishi.sy, hishi.roll = 10, 10, 45
		expect(Iga4Enkei.ueOf(hishi, 0, 0)).toBeNear(10 + 5 * math.sqrt(2), 1e-9)
		expect(Iga4Enkei.ueOf(hishi, 2, 0)).toBeNear(10 + 5 * math.sqrt(2) - 2, 1e-9)
		expect(Iga4Enkei.ueOf(hishi, 8, 0)).toBe(nil)
		local _, hy = Iga4Enkei.hanbunOf(hishi)
		expect(hy).toBeNear(5 * math.sqrt(2), 1e-9)
	end
)
