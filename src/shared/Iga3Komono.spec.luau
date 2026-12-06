--!strict
-- 伊賀3 の陣・道・曲輪・本丸の小物（#347。Iga3Komono.luau）の検査。小物は城の見た目の並び（Iga3Shiro.buhinOf）の後ろへ足す。
-- 見通し（本陣から天守・投石機と櫓・段で燃える城の火と煙）は、Iga3Shiro.spec.luau が、小物を含む並びの全部を遮る物に数えて
-- 確かめる（背の高い屋敷・物見櫓・竹・岩場も入る）

local Config = require("./Config")
local Haichi = require("./Haichi")
local Heiki = require("./Heiki")
local Iga2ShinShiro = require("./Iga2ShinShiro")
local Iga3Komono = require("./Iga3Komono")
local Iga3Shiro = require("./Iga3Shiro")
local MichiShoheki = require("./MichiShoheki")
local Mon = require("./Mon")
local Okiba = require("./Okiba")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local STAGE = "Iga3"
-- 小物を足す前の版（2026-12-06.1）の部品の数
local MAE = 1584
local haichi = Haichi.get(STAGE) :: Haichi.Haichi
local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
local kosei = Iga3Shiro.koseiOf(haichi) :: Iga3Shiro.Kosei
local list = Iga3Shiro.buhinOf(kosei)

type Buhin = Iga3Shiro.Buhin

local function ue(buhin: Buhin): number
	local _, top = Iga3Shiro.takasaOf(buhin)
	return top
end

local function shita(buhin: Buhin): number
	local bottom = Iga3Shiro.takasaOf(buhin)
	return bottom
end

local function hiratai(buhin: Buhin): boolean
	return ue(buhin) <= Iga3Shiro.HIRATAI
end

local function shuruiOf(buhin: Buhin): string
	return Iga3Shiro.shuruiOf(buhin.group) or "Fumei"
end

local function hajimari(text: string, prefix: string): boolean
	return string.sub(text, 1, #prefix) == prefix
end

local function kasanaru(buhin: Buhin, minX: number, maxX: number, minZ: number, maxZ: number): boolean
	local x0, x1, z0, z1 = Iga3Shiro.hakoOf(buhin)
	return x0 < maxX and x1 > minX and z0 < maxZ and z1 > minZ
end

-- 2 つの部品の外接の箱が、立体で重なるか
local function butsukaru(a: Buhin, b: Buhin): boolean
	local x0, x1, z0, z1 = Iga3Shiro.hakoOf(b)
	return kasanaru(a, x0, x1, z0, z1) and shita(a) < ue(b) and ue(a) > shita(b)
end

-- 部品の水平の箱を、2 スタッド以下の間隔で覆う点
local function hakoTen(buhin: Buhin): { { number } }
	local x0, x1, z0, z1 = Iga3Shiro.hakoOf(buhin)
	local nx = math.max(1, math.ceil((x1 - x0) / 2))
	local nz = math.max(1, math.ceil((z1 - z0) / 2))
	local result = {}
	for ix = 0, nx do
		for iz = 0, nz do
			table.insert(result, { x0 + (x1 - x0) * ix / nx, z0 + (z1 - z0) * iz / nz })
		end
	end
	return result
end

-- 道の障壁の通れる範囲（Iga3Shiro.spec.luau の haniOf と同じ入力）
local function haniOf(): MichiShoheki.TsukoHani
	local kyoten = {}
	for id, item in mejirushi.kyoten do
		table.insert(kyoten, { id = id, x = item.x, z = item.z, sizeX = item.sizeX, sizeZ = item.sizeZ })
	end
	table.sort(kyoten, function(a, b)
		return a.id < b.id
	end)
	local tsunagari = {}
	for _, item in mejirushi.tsunagari do
		table.insert(tsunagari, { kyotenA = item.kyotenA, kyotenB = item.kyotenB, keiyuten = item.keiyuten or {} })
	end
	local shutsugeki = {}
	for index, chiten in mejirushi.shutsugekiChiten or {} do
		table.insert(shutsugeki, { id = tostring(index), x = chiten.x, z = chiten.z })
	end
	local okimono = Okiba.resolve(Okiba.listOf(STAGE), { x = 0, z = 0 }, function(ref)
		local item = mejirushi.kyoten[ref]
		return if item then { x = item.x, z = item.z } else nil
	end, function()
		return nil
	end)
	return MichiShoheki.build({
		kyoten = kyoten,
		tsunagari = tsunagari,
		shutsugeki = shutsugeki,
		taihi = {},
		rakuseki = {},
		okimono = okimono,
	})
end

local hani = haniOf()

-- つながりの道の区間（中心線）と、点から中心線までのいちばん近い距離
local kukan: { { number } } = {}
for _, tsunagari in mejirushi.tsunagari do
	local a, b = mejirushi.kyoten[tsunagari.kyotenA], mejirushi.kyoten[tsunagari.kyotenB]
	local points = { { x = a.x, z = a.z } }
	for _, point in tsunagari.keiyuten or {} do
		table.insert(points, { x = point.x, z = point.z })
	end
	table.insert(points, { x = b.x, z = b.z })
	for index = 1, #points - 1 do
		table.insert(kukan, { points[index].x, points[index].z, points[index + 1].x, points[index + 1].z })
	end
end
local function michiKyori(x: number, z: number): number
	local best = math.huge
	for _, k in kukan do
		local dx, dz = k[3] - k[1], k[4] - k[2]
		local nagasa2 = dx * dx + dz * dz
		local t = if nagasa2 > 0 then math.clamp(((x - k[1]) * dx + (z - k[2]) * dz) / nagasa2, 0, 1) else 0
		local px, pz = k[1] + dx * t - x, k[2] + dz * t - z
		best = math.min(best, math.sqrt(px * px + pz * pz))
	end
	return best
end

-- 小物（前の版より後ろの行。罠の地域にかかる拠点の飾り #373 と戦場に刺さった物 #374 は除く）と、前の版の行
local komono: { Buhin } = {}
local mae: { Buhin } = {}
for index, buhin in list do
	if index <= MAE then
		table.insert(mae, buhin)
	elseif Iga3Shiro.shuruiOf(buhin.group) ~= "Kumonosu" and Iga3Shiro.shuruiOf(buhin.group) ~= "Sasari" then
		table.insert(komono, buhin)
	end
end

-- 種類が shurui の小物
local function komonoOf(shurui: string): { Buhin }
	local result = {}
	for _, buhin in komono do
		if shuruiOf(buhin) == shurui then
			table.insert(result, buhin)
		end
	end
	return result
end

-- 部品の並びの 1 行を、欄の順を決めた文字列にする（並びの照らし合わせに使う）
local function gyoOf(b: Buhin): string
	local akari, honoo, mon = b.akari, b.honoo, b.mon
	return table.concat(
		{
			b.group,
			b.name,
			b.x,
			b.y,
			b.z,
			b.sx,
			b.sy,
			b.sz,
			b.yaw,
			b.pitch or 0,
			b.roll or 0,
			b.shape or "",
			b.material,
			b.color[1],
			b.color[2],
			b.color[3],
			b.transparency or 0,
			if akari then `{akari.range}/{akari.brightness}/{akari.color[1]}/{akari.color[2]}/{akari.color[3]}` else "",
			if honoo then `{honoo.okisa}/{honoo.kemuri}` else "",
			tostring(b.tooku or false),
			b.kyotenIro or "",
			if mon then `{table.concat(mon.men, "+")}/{mon.kamon or ""}` else "",
		} :: { any },
		","
	)
end

test(
	"小物は並びの後ろへ足してあり、前の版（2026-12-06.1）の 1584 行は順も値も同じ（行を文字列にして畳んだ数が、足す前の main の並びと同じ）。伊賀2 の城の並びも変わらない",
	function()
		expect(#list > MAE).toBe(true)
		local h = 7
		for index = 1, MAE do
			local gyo = gyoOf(list[index])
			for i = 1, #gyo do
				h = (h * 31 + string.byte(gyo, i)) % 2147483647
			end
		end
		-- 足す前の main（203672df）の並び 1584 行を同じ畳み方で数えた値
		expect(h).toBe(1178836049)
		for index, buhin in list do
			local shurui = shuruiOf(buhin)
			local atarashii = shurui == "Dogu"
				or shurui == "Kazari"
				or shurui == "Kiguchi"
				or shurui == "Take"
				or shurui == "Sawa"
				or shurui == "Ie"
				or shurui == "Yagura"
				-- 小物の後ろの、罠の地域にかかる拠点の飾り（#373）
				or shurui == "Kumonosu"
				-- その後ろの、戦場に刺さった矢・刀・槍（#374）
				or shurui == "Sasari"
			expect(atarashii).toBe(index > MAE)
		end
		-- 共通の道具（Iga2ShinShiro.dogu）へは関数を出しただけなので、伊賀2 の城の数は前のまま
		local iga2 =
			Iga2ShinShiro.buhinOf(Iga2ShinShiro.koseiOf(Haichi.get("Iga2Shin") :: Haichi.Haichi) :: Iga2ShinShiro.Kosei)
		expect(#iga2).toBe(3058)
	end
)

test(
	"部品の合計は 4000 以内。種類ごとの数と、場所ごとの内訳（拠点の柵の内・道の端・通れる範囲の外）",
	function()
		expect(Iga3Shiro.BUHIN_MAX).toBe(4000)
		expect(#list <= Iga3Shiro.BUHIN_MAX).toBe(true)
		-- 小物の後ろに、罠の地域にかかる拠点の飾り 123（#373）と戦場に刺さった矢・刀・槍 292（#374）
		expect(#list).toBe(3576 + 124 + 292)
		expect(#komono).toBe(3576 - MAE)
		local kazu: { [string]: number } = {}
		for _, buhin in komono do
			local shurui = shuruiOf(buhin)
			kazu[shurui] = (kazu[shurui] or 0) + 1
		end
		expect(kazu).toEqual({
			-- 柵の内の道具 773 と、道の端の道具 288
			Dogu = 1061,
			-- 武家屋敷 7（27 ずつ）・蔵 6（11 ずつ）・長屋 3（17 ずつ）
			Ie = 306,
			-- 物見櫓 4（23 ずつ）
			Yagura = 92,
			-- 竹 93 本（稈 1・葉 3）
			Take = 372,
			-- 岩場 9・滝 3・流れ 7 区間と継ぎ目 7・浅瀬の岩 9（3 か所）
			Sawa = 35,
			-- 木戸 11（6 ずつ）
			Kiguchi = 66,
			-- 櫓門 5 つの鯱 2（2 ずつ）と狭間 8
			Kazari = 60,
		})
		expect(Iga3Shiro.komonoUchiwakeOf(kosei)).toEqual({
			RengoJin = {
				Kagaribi = 2,
				Kibako = 1,
				Kuruma = 1,
				Maki = 1,
				Oke = 1,
				Shogi = 4,
				Takataba = 1,
				Tate = 2,
				Tawara = 1,
				Yaridate = 1,
			},
			ZensenJin = {
				Kagaribi = 1,
				Kibako = 1,
				Maki = 1,
				Saku = 3,
				Takataba = 1,
				Tate = 3,
				Tawara = 1,
				Yaridate = 1,
			},
			NishiTake = {
				Kagaribi = 1,
				Kibako = 1,
				Maki = 1,
				Oke = 1,
				Saku = 1,
				Takataba = 3,
				Tate = 2,
				Yaridate = 1,
			},
			HigashiSawa = { Iwa = 3, Kagaribi = 1, Kibako = 1, Oke = 2, Saku = 1, Takataba = 1, Tate = 2 },
			NishiKuruwa = {
				Ido = 1,
				Kagaribi = 1,
				Kibako = 1,
				Kido = 3,
				Maki = 1,
				Oke = 1,
				Saku = 1,
				Tate = 1,
				Tawara = 1,
				Yaridate = 1,
			},
			OteKuruwa = { Kagaribi = 1, Kibako = 1, Kido = 2, Oke = 1, Saku = 4, Tate = 2, Yaridate = 1 },
			HigashiKuruwa = { Ido = 1, Kagaribi = 1, Kibako = 1, Kido = 2, Kuruma = 2, Oke = 1, Tawara = 4 },
			OkuNishi = { Ido = 1, Kagaribi = 1, Kido = 2, Maki = 1, Oke = 1, Saku = 1, Tate = 2, Yaridate = 1 },
			OkuNaka = { Kagaribi = 1, Oke = 1, Saku = 2, Tate = 2, Yaridate = 2 },
			OkuHigashi = { Ido = 1, Kagaribi = 1, Kibako = 3, Kido = 2, Kuruma = 1, Oke = 1, Tawara = 2 },
			Ninomaru = { Kagaribi = 2, Tate = 2, Toro = 2, Yaridate = 2 },
			NinoNishi = { Kagaribi = 1, Kibako = 1, Oke = 1, Saku = 1, Tate = 2, Toro = 1, Yaridate = 1 },
			NinoHigashi = { Kagaribi = 1, Oke = 1, Saku = 1, Tate = 2, Tawara = 1, Toro = 1, Yaridate = 1 },
			Honmaru = { Kagaribi = 2, Shogi = 3, Tate = 2, Toro = 4, Yaridate = 2 },
			Michi = {
				Iwa = 2,
				Kibako = 3,
				KurumaTaore = 2,
				Maki = 3,
				Oke = 4,
				Sakamogi = 8,
				Saku = 6,
				SawaIshi = 3,
				Shiyori = 4,
				Tate = 2,
				TateYa = 2,
				Tawara = 3,
				Ya = 4,
				Yaridate = 3,
			},
			Soto = { Iwaba = 1, Kura = 6, Monomi = 4, Nagare = 1, Nagaya = 3, Shachi = 5, Take = 93, Yashiki = 7 },
		})
		-- 表の道具の名前は、どれも道具の型にある
		for _, narabi in Iga3Komono.JIN do
			for _, names in narabi do
				for _, name in names do
					expect(Iga3Komono.DOGU[name] ~= nil).toBe(true)
				end
			end
		end
		for _, jun in { Iga3Komono.MICHI_SOTO, Iga3Komono.MICHI_NAKA } do
			for _, name in jun do
				expect(Iga3Komono.DOGU[name] ~= nil).toBe(true)
			end
		end
	end
)

test(
	"小物は見た目だけの部品: 遠くから見せる印・所属で替える印・紋の面を持たず、区画の中に収まり、床に埋まらない。平たいのは沢の流れだけ",
	function()
		local hanX, hanZ = kosei.kukakuSizeX / 2, kosei.kukakuSizeZ / 2
		for _, buhin in komono do
			local key = `{buhin.group}/{buhin.name}`
			expect(buhin.tooku).toBe(nil)
			expect(buhin.kyotenIro).toBe(nil)
			expect(buhin.mon).toBe(nil)
			local x0, x1, z0, z1 = Iga3Shiro.hakoOf(buhin)
			if not (x0 >= -hanX and x1 <= hanX and z0 >= -hanZ and z1 <= hanZ) then
				error(`{key} が区画の外へ出ている`)
			end
			if hiratai(buhin) then
				expect(buhin.group).toBe("Sawa")
				expect(hajimari(buhin.name, "Nagare")).toBe(true)
			end
		end
	end
)

test(
	"陣の飾り（#351 の陣幕・幟・小さな旗・陣太鼓・紋の板）を重ねて置かない: 小物に同じ種類の物が無く、陣の飾りと体が重ならず、陣幕の前には陣幕の下の端より低い物（床几）だけ",
	function()
		local jin: { Buhin } = {}
		for _, buhin in mae do
			if shuruiOf(buhin) == "Jin" then
				table.insert(jin, buhin)
			end
		end
		expect(#jin).toBe(212)
		for _, buhin in komono do
			for _, na in { "Maku", "Nobori", "Kobata", "Taiko" } do
				if hajimari(buhin.name, na) then
					error(`{buhin.group}/{buhin.name} は陣の飾りの種類`)
				end
			end
		end
		expect(Iga3Komono.MAKU_MAE < Iga3Shiro.JIN.MAKU_SHITA).toBe(true)
		local aki = Iga3Komono.MAKU_AKI
		local mae2 = 0
		for _, buhin in komonoOf("Dogu") do
			local key = `{buhin.group}/{buhin.name}`
			for _, aite in jin do
				if butsukaru(buhin, aite) then
					error(`{key} が陣の飾り {aite.group}/{aite.name} と重なる`)
				end
				-- 陣幕の前（陣幕の箱を MAKU_AKI 広げた所）
				if hajimari(aite.name, "Maku") then
					local x0, x1, z0, z1 = Iga3Shiro.hakoOf(aite)
					if kasanaru(buhin, x0 - aki, x1 + aki, z0 - aki, z1 + aki) and shita(buhin) < ue(aite) then
						mae2 += 1
						if ue(buhin) > Iga3Komono.MAKU_MAE or not hajimari(buhin.name, "Shogi") then
							error(`{key} が陣幕 {aite.group}/{aite.name} の前にある（上の端 {ue(buhin)}）`)
						end
					end
				end
			end
		end
		-- 連合の本陣の床几 4 と本丸の床几 3（1 つ 3 部品。隣り合う陣幕 2 枚の前にかかる床几がある）
		expect(mae2 >= 21).toBe(true)
	end
)

test(
	"柵の内の道具（Dogu<拠点 ID>）は、自分の拠点の柵の内の面から 4 以内（範囲の縁から内へ 2 まで）の通れる範囲の中。道の帯・足場・門の口と、前の版の部品にかからない。14 拠点すべてにある",
	function()
		local michi: { MichiShoheki.Shikaku } = {}
		for _, shikaku in hani.shikaku do
			if shikaku.kind == "Michi" or shikaku.kind == "Ashiba" or shikaku.kind == "Tsuro" then
				table.insert(michi, shikaku)
			end
		end
		local takai: { Buhin } = {}
		for _, buhin in mae do
			if not hiratai(buhin) then
				table.insert(takai, buhin)
			end
		end
		expect(Iga3Komono.OKU).toBe(4)
		local kazu: { [string]: number } = {}
		for _, buhin in komonoOf("Dogu") do
			local id = string.sub(buhin.group, 5)
			local kyoten = mejirushi.kyoten[id]
			if not kyoten then
				continue
			end
			kazu[id] = (kazu[id] or 0) + 1
			local key = `{buhin.group}/{buhin.name}`
			-- 拠点の範囲の縁から内へ 2 より先（戦う広さ）には出ない
			local hx, hz = kyoten.sizeX / 2 - 2, kyoten.sizeZ / 2 - 2
			if kasanaru(buhin, kyoten.x - hx, kyoten.x + hx, kyoten.z - hz, kyoten.z + hz) then
				error(`{key} が拠点 {id} の範囲の縁から 2 より内へ出ている`)
			end
			-- 柵より低い
			expect(ue(buhin) < Config.MichiShoheki.Takasa).toBe(true)
			for _, ten in hakoTen(buhin) do
				if not MichiShoheki.contains(hani, ten[1], ten[2], 0) then
					error(`{key} が通れる範囲の外（{ten[1]}, {ten[2]}）`)
				end
				local kyori, kabe = MichiShoheki.nearestKabe(hani, ten[1], ten[2])
				if
					not (kyori and kabe and kabe.kind == "Saku" and kabe.shikaku == `Kyoten:{id}` and kyori <= 4.001)
				then
					error(`{key} が自分の拠点の柵から離れている（{kyori}）`)
				end
				for _, shikaku in michi do
					local px, pz = ten[1] - shikaku.x, ten[2] - shikaku.z
					local u, v = px * shikaku.ux + pz * shikaku.uz, -px * shikaku.uz + pz * shikaku.ux
					if math.abs(u) < shikaku.hu and math.abs(v) < shikaku.hv then
						error(`{key} が {shikaku.kind} {shikaku.id} の中（{ten[1]}, {ten[2]}）`)
					end
				end
			end
			for _, mon in mejirushi.mon :: { Haichi.MonIchi } do
				local han = mon.haba / 2
				expect(kasanaru(buhin, mon.x - han, mon.x + han, mon.z - 12, mon.z + 12)).toBe(false)
			end
			for _, aite in takai do
				if butsukaru(buhin, aite) then
					error(`{key} が {aite.group}/{aite.name} と重なる`)
				end
			end
		end
		local ids = 0
		for id in mejirushi.kyoten do
			ids += 1
			if (kazu[id] or 0) < 30 then
				error(`拠点 {id} の柵の内の道具が {kazu[id] or 0} 部品`)
			end
		end
		expect(ids).toBe(14)
	end
)

test(
	"道の端の道具（DoguMichi<番号>・浅瀬の岩）は通れる範囲の中で、道の中心線から 10.5 以上。拠点の範囲から 8・門の口から離れ、サーバーが置く物の周りと門へ進む兵器の通り道に無い。城の外と中の両方にある",
	function()
		local M = Iga3Komono.MICHI
		expect(M.NAKA > Iga2ShinShiro.MICHI_AKI).toBe(true)
		-- サーバーが置く物の周り（Iga3Shiro.koseiOf の四角）と、衝車が門へ進む道
		local sakeru = table.clone(kosei.sakeru :: { { number } })
		local mon: { [string]: Haichi.MonIchi } = {}
		for _, ichi in mejirushi.mon :: { Haichi.MonIchi } do
			mon[ichi.id] = ichi
		end
		local susumu = 0
		for _, heiki in Heiki.listOf(STAGE) do
			for _, hataraki in heiki.hataraki do
				local saki = if hataraki.shurui == "MonAkeru" then mon[hataraki.mon :: string] else nil
				if saki and heiki.x == saki.x and math.abs(heiki.z - saki.z) < 80 then
					susumu += 1
					table.insert(sakeru, {
						saki.x - saki.haba / 2,
						saki.x + saki.haba / 2,
						math.min(heiki.z, saki.z),
						math.max(heiki.z, saki.z),
					})
				end
			end
		end
		expect(susumu).toBe(2)
		local sotoZ = 65
		local soto, naka = 0, 0
		local groups: { [string]: boolean } = {}
		for _, buhin in komonoOf("Dogu") do
			if not hajimari(buhin.group, "DoguMichi") then
				continue
			end
			groups[buhin.group] = true
			if buhin.z > sotoZ then
				soto += 1
			else
				naka += 1
			end
		end
		for _, buhin in komono do
			if not (hajimari(buhin.group, "DoguMichi") or buhin.group == "SawaIshi") then
				continue
			end
			local key = `{buhin.group}/{buhin.name}`
			expect(ue(buhin) < 9).toBe(true)
			if not MichiShoheki.contains(hani, buhin.x, buhin.z, 0) then
				error(`{key} が通れる範囲の外`)
			end
			for _, ten in hakoTen(buhin) do
				if michiKyori(ten[1], ten[2]) < M.NAKA - 0.01 then
					error(`{key} が道の中心に近い（{michiKyori(ten[1], ten[2])}）`)
				end
			end
			for id, item in mejirushi.kyoten do
				local hx, hz = item.sizeX / 2 + M.KYOTEN_AKI - 0.01, item.sizeZ / 2 + M.KYOTEN_AKI - 0.01
				if kasanaru(buhin, item.x - hx, item.x + hx, item.z - hz, item.z + hz) then
					error(`{key} が拠点 {id} に近い`)
				end
			end
			for _, ichi in mejirushi.mon :: { Haichi.MonIchi } do
				local han = ichi.haba / 2
				expect(kasanaru(buhin, ichi.x - han, ichi.x + han, ichi.z - 14, ichi.z + 14)).toBe(false)
			end
			for _, s in sakeru do
				if kasanaru(buhin, s[1], s[2], s[3], s[4]) then
					error(`{key} がサーバーの置く物の周りか兵器の通り道にかかる`)
				end
			end
		end
		local kazu = 0
		for _ in groups do
			kazu += 1
		end
		-- 道の端の道具は 46 か所（1 か所が 1 まとまり）。ほかに浅瀬の岩 3 か所
		expect(kazu).toBe(46)
		expect(soto > 100 and naka > 60).toBe(true)
	end
)

test(
	"屋敷・長屋・蔵・物見櫓・岩場・竹の根もとは、通れる範囲の縁から 6 以上の外（柵と岩壁にかからない）。前の版の部品（城壁・櫓・天守・松・堀）と重ならず、門の線から 13 離れる。竹の葉は柵の上の端より上",
	function()
		local atsusa = Config.MichiShoheki.Atsusa
		local takai: { Buhin } = {}
		for _, buhin in mae do
			if not hiratai(buhin) or shuruiOf(buhin) == "Hori" then
				table.insert(takai, buhin)
			end
		end
		local sen = Mon.senOf(mejirushi.mon :: { Haichi.MonIchi })
		local kazu: { [string]: number } = {}
		for _, buhin in komono do
			local shurui = shuruiOf(buhin)
			local key = `{buhin.group}/{buhin.name}`
			local ookii = shurui == "Ie" or shurui == "Yagura" or (buhin.group == "Sawa" and not hiratai(buhin))
			local take = shurui == "Take"
			if not ookii and not take then
				continue
			end
			kazu[shurui] = (kazu[shurui] or 0) + 1
			if take and hajimari(buhin.name, "Ha") then
				-- 葉は柵（上の端 19）より上で、通れる範囲へ張り出しても頭の上
				expect(shita(buhin) > Config.MichiShoheki.Takasa + atsusa / 2).toBe(true)
			else
				for _, ten in hakoTen(buhin) do
					-- 屋根の軒と稈の傾きの分を除いて、縁から柵の厚み（4）より外
					if MichiShoheki.contains(hani, ten[1], ten[2], -atsusa) then
						error(`{key} が通れる範囲か道の障壁の壁にかかる（{ten[1]}, {ten[2]}）`)
					end
				end
			end
			if ookii then
				for _, aite in takai do
					if butsukaru(buhin, aite) or (hiratai(aite) and kasanaru(buhin, Iga3Shiro.hakoOf(aite))) then
						error(`{key} が {aite.group}/{aite.name} と重なる`)
					end
				end
				local _, _, z0, z1 = Iga3Shiro.hakoOf(buhin)
				for _, item in sen do
					-- 屋根の鬼瓦の分だけ箱から出る
					expect(z0 < item.z + 12 and z1 > item.z - 12).toBe(false)
				end
			end
		end
		expect(kazu).toEqual({ Ie = 306, Yagura = 92, Sawa = 12, Take = 372 })
		-- 建物は焼けていない姿（炎・煙・燃えさしなし）
		for _, buhin in komono do
			local shurui = shuruiOf(buhin)
			if shurui == "Ie" or shurui == "Yagura" then
				expect(buhin.honoo).toBe(nil)
				expect(hajimari(buhin.name, "Okibi")).toBe(false)
			end
		end
	end
)

test(
	"小物のある 6 か所: 連合の本陣・前線の陣・西の竹林（竹が拠点の西・東・南を囲む）・東の沢（岩場と滝が拠点の東、流れが道を 2 度渡る）・三の丸（曲輪 3 つの道具と木戸、屋敷・長屋・蔵・物見櫓）・本丸（石灯籠・床几・御殿）",
	function()
		local function doguKazu(id: string): number
			local kazu = 0
			for _, buhin in komono do
				if buhin.group == `Dogu{id}` then
					kazu += 1
				end
			end
			return kazu
		end
		local kyoten = mejirushi.kyoten
		expect(doguKazu("RengoJin") >= 60).toBe(true)
		expect(doguKazu("ZensenJin") >= 40).toBe(true)
		-- 西の竹林: 竹が、拠点の中心の西・東・南のどれにも 10 本以上。北（投石機と搦手門の櫓の向き）には無い
		local take = kyoten.NishiTake
		local nishi, higashi, minami = 0, 0, 0
		for _, buhin in komonoOf("Take") do
			if hajimari(buhin.name, "Kan") then
				expect(buhin.z > take.z - take.sizeZ / 2).toBe(true)
				expect(ue(buhin) >= 30).toBe(true)
				if buhin.z > take.z + take.sizeZ / 2 then
					minami += 1
				elseif buhin.x < take.x then
					nishi += 1
				else
					higashi += 1
				end
			end
		end
		expect(nishi >= 10 and higashi >= 10 and minami >= 10).toBe(true)
		expect(nishi + higashi + minami).toBe(93)
		expect(doguKazu("NishiTake") >= 40).toBe(true)
		-- 東の沢: 岩場は拠点の東の柵の外で、柵より 15 以上高い。滝は岩場の西の面（拠点の側）
		local sawa = kyoten.HigashiSawa
		local iwabaUe, taki = 0, 0
		for _, buhin in komonoOf("Sawa") do
			if hajimari(buhin.name, "Iwaba") then
				iwabaUe = math.max(iwabaUe, ue(buhin))
				local x0 = Iga3Shiro.hakoOf(buhin)
				expect(x0 > sawa.x + sawa.sizeX / 2 + 6).toBe(true)
				expect(math.abs(buhin.z - sawa.z) < sawa.sizeZ / 2).toBe(true)
			elseif buhin.name == "Taki" then
				taki += 1
				expect(ue(buhin) > 30).toBe(true)
				expect(buhin.x < Iga3Komono.SAWA.IWABA.x - Iga3Komono.SAWA.IWABA.sizeX / 2 + 1.5).toBe(true)
			end
		end
		expect(iwabaUe > 34).toBe(true)
		expect(taki).toBe(1)
		expect(doguKazu("HigashiSawa") >= 40).toBe(true)
		-- 三の丸（外の門の線 z 65 から二の丸門の線 z -155 まで）: 曲輪 3 つと奥曲輪 3 つの道具、屋敷・長屋・蔵・物見櫓
		for _, id in { "NishiKuruwa", "OteKuruwa", "HigashiKuruwa", "OkuNishi", "OkuNaka", "OkuHigashi" } do
			expect(doguKazu(id) >= 40).toBe(true)
		end
		local ie: { [string]: boolean } = {}
		local honmaruIe: { [string]: boolean } = {}
		for _, buhin in komono do
			local shurui = shuruiOf(buhin)
			if (shurui == "Ie" and buhin.name == "Ishizue") or (shurui == "Yagura" and buhin.name == "Yuka") then
				if buhin.z < 65 and buhin.z > -155 then
					ie[buhin.group] = true
				elseif buhin.z < -305 then
					honmaruIe[buhin.group] = true
				end
			end
		end
		local ieKazu, honmaruKazu = 0, 0
		for _ in ie do
			ieKazu += 1
		end
		for _ in honmaruIe do
			honmaruKazu += 1
		end
		-- 三の丸と奥曲輪に、屋敷 4・長屋 2・蔵 3・物見櫓 4。本丸に、御殿（屋敷）・蔵・長屋
		expect(ieKazu).toBe(13)
		expect(honmaruKazu).toBe(3)
		expect(doguKazu("Honmaru") >= 60).toBe(true)
	end
)

test(
	"炎は連合の本陣と本丸の篝火 2 つずつ、炎のほかの明かりは本丸の石灯籠 2 つだけ。ほかの篝火は炭だけ（炎・明かりなし）で、建物・竹・沢・木戸は光らない",
	function()
		expect({ Iga3Komono.HONOO, Iga3Komono.AKARI }).toEqual({ 4, 2 })
		local honoo: { [string]: number } = {}
		local akari: { [string]: number } = {}
		local kago = 0
		for _, buhin in komono do
			if buhin.honoo then
				honoo[buhin.group] = (honoo[buhin.group] or 0) + 1
				expect(hajimari(buhin.name, "Hi")).toBe(true)
				expect(buhin.transparency).toBe(1)
				expect(buhin.honoo.kemuri).toBe(false)
			elseif buhin.akari then
				akari[buhin.group] = (akari[buhin.group] or 0) + 1
				expect(hajimari(buhin.name, "Hibukuro")).toBe(true)
			end
			if shuruiOf(buhin) == "Dogu" and hajimari(buhin.name, "Kago") then
				kago += 1
			end
		end
		expect(honoo).toEqual({ DoguRengoJin = 2, DoguHonmaru = 2 })
		expect(akari).toEqual({ DoguHonmaru = 2 })
		-- 篝火は 17（拠点の柵の内）。うち炎は 4
		expect(kago).toBe(17)
		local naiyo = Iga3Shiro.kazuOf(list)
		-- 前の版は炎 20・明かり 38
		expect({ naiyo.honoo, naiyo.akari, naiyo.kemuri }).toEqual({ 24, 44, 0 })
	end
)

test(
	"木戸は三の丸の曲輪と奥曲輪の口に 11。柱は道の端（中心線から 17.5）で拠点の範囲の外、貫と笠木は扉の高さより上で道を渡る。木戸どうしは 24 以上離れ、門の櫓の前には立てない",
	function()
		local groups: { [string]: { Buhin } } = {}
		local kazu = 0
		for _, buhin in komonoOf("Kiguchi") do
			if not groups[buhin.group] then
				groups[buhin.group] = {}
				kazu += 1
			end
			table.insert(groups[buhin.group], buhin)
		end
		expect(kazu).toBe(11)
		local aru: { [string]: boolean } = {}
		for _, id in Iga3Komono.KIDO do
			aru[id] = true
		end
		local naka: { { number } } = {}
		for group, parts in groups do
			expect(#parts).toBe(6)
			local cx, cz = 0, 0
			for _, buhin in parts do
				local key = `{group}/{buhin.name}`
				if hajimari(buhin.name, "Hashira") or hajimari(buhin.name, "Nemaki") then
					cx += buhin.x / 4
					cz += buhin.z / 4
					expect(math.abs(michiKyori(buhin.x, buhin.z) - (Config.MichiShoheki.MichiHaba / 2 - 2.5)) < 0.6).toBe(
						true
					)
					expect(MichiShoheki.contains(hani, buhin.x, buhin.z, 0)).toBe(true)
					for id, item in mejirushi.kyoten do
						if
							kasanaru(
								buhin,
								item.x - item.sizeX / 2,
								item.x + item.sizeX / 2,
								item.z - item.sizeZ / 2,
								item.z + item.sizeZ / 2
							)
						then
							error(`{key} が拠点 {id} の範囲にかかる`)
						end
					end
				else
					expect(shita(buhin) >= Iga3Shiro.KABE_TAKASA).toBe(true)
				end
			end
			-- 表の拠点の柵の線（範囲の縁から 2）の近く
			local chikai = false
			for id, item in mejirushi.kyoten do
				local dx = math.abs(cx - item.x) - item.sizeX / 2
				local dz = math.abs(cz - item.z) - item.sizeZ / 2
				if aru[id] and math.max(dx, dz) > 0 and math.max(dx, dz) < 14 then
					chikai = true
				end
			end
			expect(chikai).toBe(true)
			for _, mon in mejirushi.mon :: { Haichi.MonIchi } do
				expect(math.abs(cx - mon.x) < 40 and math.abs(cz - mon.z) < 30).toBe(false)
			end
			table.insert(naka, { cx, cz })
		end
		for i = 1, #naka do
			for j = i + 1, #naka do
				local kyori = math.sqrt((naka[i][1] - naka[j][1]) ^ 2 + (naka[i][2] - naka[j][2]) ^ 2)
				expect(kyori >= Iga3Komono.KIDO_AIDA).toBe(true)
			end
		end
	end
)

test(
	"沢の流れは平たい水の板（上の面 0.19 以下）で、岩場の足もとから南の外周の壁まで続き、道の帯を 2 か所で渡る（浅瀬。東の沢の南の口の先と、本陣から来る斜めの道。同じつながりの別の区間）。拠点の範囲は通らない。浅瀬の岩は道の端",
	function()
		local S = Iga3Komono.SAWA
		expect(S.MIZU_UE <= 0.19).toBe(true)
		local nagare: { Buhin } = {}
		for _, buhin in komonoOf("Sawa") do
			if hajimari(buhin.name, "Nagare") then
				table.insert(nagare, buhin)
				expect(hiratai(buhin)).toBe(true)
				expect(ue(buhin) > 0.15 and ue(buhin) <= 0.19).toBe(true)
			end
		end
		expect(#nagare).toBe(2 * (#S.NAGARE - 1))
		-- 始まりは岩場の西の足もと、終わりは南の外周の壁のすぐ内
		local hajime, owari = S.NAGARE[1], S.NAGARE[#S.NAGARE]
		expect(math.abs(hajime.x - (S.IWABA.x - S.IWABA.sizeX / 2)) <= S.HABA / 2).toBe(true)
		expect(owari.z > kosei.kukakuSizeZ / 2 - 10).toBe(true)
		-- 流れの中心線が渡る道（道の帯の四角の中を通る点がある道）
		local wataru: { [string]: boolean } = {}
		for index = 1, #S.NAGARE - 1 do
			local a, b = S.NAGARE[index], S.NAGARE[index + 1]
			for step = 0, 40 do
				local x, z = a.x + (b.x - a.x) * step / 40, a.z + (b.z - a.z) * step / 40
				for _, shikaku in hani.shikaku do
					if shikaku.kind == "Michi" then
						local px, pz = x - shikaku.x, z - shikaku.z
						local u, v = px * shikaku.ux + pz * shikaku.uz, -px * shikaku.uz + pz * shikaku.ux
						if math.abs(u) < shikaku.hu and math.abs(v) < shikaku.hv then
							wataru[shikaku.id] = true
						end
					elseif shikaku.kind == "Kyoten" then
						-- 拠点の範囲の中は通らない
						local px, pz = x - shikaku.x, z - shikaku.z
						expect(math.abs(px) < shikaku.hu and math.abs(pz) < shikaku.hv).toBe(false)
					end
				end
			end
		end
		local kazu = 0
		for _ in wataru do
			kazu += 1
		end
		expect(kazu).toBe(2)
		local ishi = 0
		for _, buhin in komono do
			if buhin.group == "SawaIshi" then
				ishi += 1
			end
		end
		expect(ishi).toBe(9)
	end
)

test(
	"櫓門 5 つの屋根の棟の両端に鯱（棟より上・金）、二階の体の南北の面に狭間 8 つ（扉の高さより上で、窓にかからない）",
	function()
		for _, mon in mejirushi.mon :: { Haichi.MonIchi } do
			local mune: Buhin? = nil
			local mado: { Buhin } = {}
			for _, buhin in mae do
				if buhin.group == `Yaguramon{mon.id}` then
					if buhin.name == "YaneMune" then
						mune = buhin
					elseif hajimari(buhin.name, "Mado") then
						table.insert(mado, buhin)
					end
				end
			end
			assert(mune, `{mon.id} の櫓門の棟が無い`)
			local shachi, hazama = 0, 0
			for _, buhin in komono do
				if buhin.group ~= `Kazari{mon.id}` then
					continue
				end
				if buhin.name == "Shachi" or buhin.name == "Shachi2" then
					shachi += 1
					expect(buhin.color).toEqual({ 212, 170, 60 })
					expect(ue(buhin) > ue(mune)).toBe(true)
					expect(math.abs(math.abs(buhin.x - mune.x) - (mune.sx / 2 - Iga3Komono.KAZARI.SHACHI_HASHI)) < 0.01).toBe(
						true
					)
				elseif hajimari(buhin.name, "Hazama") then
					hazama += 1
					expect(shita(buhin) > Iga3Shiro.KABE_TAKASA).toBe(true)
					for _, aite in mado do
						expect(butsukaru(buhin, aite)).toBe(false)
					end
				end
			end
			expect({ mon.id, shachi, hazama } :: { any }).toEqual({ mon.id, 2, 8 } :: { any })
		end
	end
)
