--!strict
-- 伊賀3 の区画の外の地形と林の形（#370。Iga3Chikei.luau）の検査。範囲と 1024 の離れ、床に描かないこと、山の層、段々畑、
-- 夕暮れの影（日の向きは見込み）、林の数と置き場所。プレースへ描く道具の検査は tools/place/iga3_keshiki.spec.luau、
-- 歩く所からの見え方（城に遮られるか）は Iga3Shiro.spec.luau
local Chikei = require("./Chikei")
local Config = require("./Config")
local Haichi = require("./Haichi")
local Hayashi = require("./Hayashi")
local Iga3Chikei = require("./Iga3Chikei")
local Keshiki = require("./Keshiki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local def = Iga3Chikei.defOf()
local haichi = Haichi.get(Iga3Chikei.STAGE) :: Haichi.Haichi
local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi

test("区画の中心・大きさは配置の構成と、日と壁の高さは Config と同じ", function()
	local c = mejirushi.kariKukaku :: { x: number, z: number }
	expect({ c.x, c.z }).toEqual({ Iga3Chikei.CENTER.x, Iga3Chikei.CENTER.z })
	expect({ mejirushi.kukakuSizeX, mejirushi.kukakuSizeZ }).toEqual({
		Iga3Chikei.KUKAKU.sizeX,
		Iga3Chikei.KUKAKU.sizeZ,
	})
	expect(Iga3Chikei.KABE).toBe(Config.Mon.Takasa)
	local keshiki = Config.Keshiki.Iga3
	expect(Iga3Chikei.IDO).toBe(keshiki.Hajime.GeographicLatitude)
	expect(Iga3Chikei.IDO).toBe(keshiki.Owari.GeographicLatitude)
	local hyo = keshiki.DanSusumi :: { [string]: number }
	local kazu = 0
	for _ in hyo do
		kazu += 1
	end
	expect(#Iga3Chikei.HI).toBe(kazu)
	local mae = -1
	for _, hi in Iga3Chikei.HI do
		local clock = Keshiki.mazeru(keshiki.Hajime, keshiki.Owari, hyo[hi.dan]).ClockTime
		expect(math.abs(clock - hi.clock) < 1e-6).toBe(true)
		expect(hi.clock > mae).toBe(true)
		mae = hi.clock
	end
end)

test(
	"描く範囲は伊賀1 と同じくらい（1350 塊）で、ほかの区画（伊賀2 は南へ 1092、伊賀4 は北へ 1428）・ロビー・伊賀1 の地形から 1024 以上離れる",
	function()
		local hani = Iga3Chikei.HANI
		for _, v in { hani.minX, hani.maxX, hani.minZ, hani.maxZ } do
			expect(v % Chikei.CHUNK).toBe(0)
		end
		expect(#Chikei.chunkListOf(hani)).toBe(1350)
		local jibun = Chikei.haniOf(def)
		local aida: { [string]: number } = {}
		for id, teigi in Haichi.definitions do
			local m = teigi.shikenMejirushi
			local c = if m then m.kariKukaku else nil
			if id == Iga3Chikei.STAGE or not m or not c then
				continue
			end
			aida[id] = Chikei.aida(jibun, {
				name = id,
				x0 = c.x - m.kukakuSizeX / 2,
				x1 = c.x + m.kukakuSizeX / 2,
				z0 = c.z - m.kukakuSizeZ / 2,
				z1 = c.z + m.kukakuSizeZ / 2,
			})
			if aida[id] < 1024 then
				error(`地形が {id} の区画から {aida[id]}`)
			end
		end
		expect(aida.Iga2Shin).toBe(1092)
		expect(aida.Iga4).toBe(1428)
		-- ロビー（原点のまわり ±100）と伊賀1 の地形（印の表）
		local lobby = { name = "Lobby", x0 = -100, x1 = 100, z0 = -100, z1 = 100 }
		expect(Chikei.aida(jibun, lobby) >= 1024).toBe(true)
		local iga1 = (Chikei.haniListOf({ Iga1KeshikiChikei = "v" }))[1]
		expect(Chikei.aida(jibun, iga1) >= 1024).toBe(true)
		-- 消す高さは描く高さより上
		expect(Chikei.kazoeru(def).ue < Chikei.UE).toBe(true)
	end
)

test("床の上には描かず、床の外は虚空を見せない。壁のすぐ外は低い", function()
	for x = -396, 396, 24 do
		for z = -496, 496, 24 do
			expect((Iga3Chikei.takasa(x, z))).toBe(0)
		end
	end
	for x = -956, 956, 40 do
		for z = -1468, 1404, 40 do
			if not Iga3Chikei.yuka(x, z) then
				local h, mizu = Iga3Chikei.takasa(x, z)
				expect(h >= 1.5).toBe(true)
				expect(mizu).toBe(nil)
				-- 壁（高さ 24）のすぐ外は壁より低い
				if Iga3Chikei.kyori(x, z) < 20 then
					expect(h < 24).toBe(true)
				end
			end
		end
	end
end)

test(
	"北は 3 層の山並み（近い峰 < 中の峰 < 遠い峰で、層の間は谷）。南は伊賀の山、東は里山。高さはいちばん高い所でも 400 未満",
	function()
		-- x ごとに、北の縁からの距離の帯でいちばん高い所と、帯の間の谷
		for x = -720, 720, 80 do
			local function saikou(d0: number, d1: number): number
				local h = 0
				for d = d0, d1, 8 do
					h = math.max(h, (Iga3Chikei.takasa(x, -500 - d)))
				end
				return h
			end
			local function saitei(d0: number, d1: number): number
				local h = math.huge
				for d = d0, d1, 8 do
					h = math.min(h, (Iga3Chikei.takasa(x, -500 - d)))
				end
				return h
			end
			local chikai, naka, toi = saikou(80, 220), saikou(380, 520), saikou(700, 900)
			expect(chikai > 80).toBe(true)
			expect(naka > chikai).toBe(true)
			expect(toi > naka - 20).toBe(true)
			expect(saitei(220, 380) < math.min(chikai, naka) - 20).toBe(true)
			expect(saitei(520, 700) < math.min(naka, toi) - 20).toBe(true)
		end
		local kazu = Chikei.kazoeru(def)
		expect(kazu.ue < 400).toBe(true)
		-- 南の峰と東の里山
		local minami, higashi = 0, 0
		for x = -600, 600, 40 do
			for d = 100, 900, 20 do
				minami = math.max(minami, (Iga3Chikei.takasa(x, 500 + d)))
			end
		end
		for z = -480, 480, 40 do
			for d = 200, 560, 20 do
				higashi = math.max(higashi, (Iga3Chikei.takasa(400 + d, z)))
			end
		end
		expect(minami > 300).toBe(true)
		expect(higashi > 150).toBe(true)
	end
)

test(
	"東西の壁のすぐ外は平らな田畑、その先の段々畑は段ごとに平らで、遠景の家の高さと同じ",
	function()
		local hanX = Iga3Chikei.KUKAKU.sizeX / 2
		for _, x in { -hanX - 30, hanX + 30 } do
			for z = -480, 480, 40 do
				expect(Iga3Chikei.tokoroOf(x, z)).toBe("Ta")
				expect((Iga3Chikei.takasa(x, z))).toBe(1.8)
			end
		end
		local Iga3Enkei = require("./Iga3Enkei")
		for _, tanada in Iga3Enkei.TANADA do
			local ox = if tanada.muki == "W" then -1 else 1
			for dan = 1, tanada.dan do
				-- 段の真ん中の帯（端のなじませる所を除く）
				local d = hanX + tanada.oku + (dan - 0.5) * tanada.okuyuki
				for z = tanada.ichi - tanada.haba / 2 + 12, tanada.ichi + tanada.haba / 2 - 12, 10 do
					expect((Iga3Chikei.takasa(ox * d, z))).toBe(dan * tanada.takasa)
				end
			end
		end
	end
)

test(
	"夕暮れの影: どの段の日でも、地形の影は外周の壁の影の外の戦場を覆わない（日の向きは見込み）。本丸の段は壁の影だけで半ばを覆う",
	function()
		local kekka = Iga3Chikei.kageKazoeru(20)
		expect(#kekka).toBe(#Iga3Chikei.HI)
		local kabe: { [string]: number } = {}
		for _, item in kekka do
			if item.dake > 0 then
				error(
					`{item.dan}（{item.clock} 時、日の高さ {item.kaku} 度）で地形の影だけに入る戦場の点が {item.dake}`
				)
			end
			kabe[item.dan] = item.kabe
			expect(item.ten).toBe(2000)
		end
		-- 本丸の段（日の高さ約 3 度）は、外周の壁の影が戦場の 57%
		expect(kabe.Honmaru).toBe(1136)
		-- 日の見込み: 日の出 6 時・日の入り 18 時、正午は南（+Z）、午後は西（-X）
		local x, y, z = Chikei.hiNoMuki(12, 55)
		expect(math.abs(x) < 1e-9 and y > 0 and z > 0).toBe(true)
		x, y, z = Chikei.hiNoMuki(18, 55)
		expect(x < -0.999 and math.abs(y) < 1e-9 and math.abs(z) < 1e-9).toBe(true)
		-- 地形は影の上限より低い
		for px = -956, 956, 24 do
			for pz = -1468, 1404, 24 do
				if not Iga3Chikei.yuka(px, pz) then
					expect(Iga3Chikei.takasa(px, pz) <= math.max(Iga3Chikei.kageNoUe(px, pz), 1.5) + 1e-9).toBe(true)
				end
			end
		end
	end
)

test(
	"林は杉 260・松 130（伊賀1 の 475 以下）。区画から 20 以上離れた山の斜面だけで、足元は地形の高さ。同じ形からは同じ並び",
	function()
		local ki = Hayashi.moriOf(Iga3Chikei.moriDefOf())
		expect(Hayashi.moriOf(Iga3Chikei.moriDefOf())).toEqual(ki)
		local kazu: { [string]: number } = {}
		local muki: { [string]: number } = {}
		local hanX, hanZ = Iga3Chikei.KUKAKU.sizeX / 2, Iga3Chikei.KUKAKU.sizeZ / 2
		for _, m in ki do
			kazu[m.kind] = (kazu[m.kind] or 0) + 1
			expect(Iga3Chikei.kyori(m.x, m.z) >= Iga3Chikei.MORI_YOYU).toBe(true)
			expect(Iga3Chikei.tokoroOf(m.x, m.z)).toBe("Yama")
			expect(m.y).toBe((Iga3Chikei.takasa(m.x, m.z)))
			expect(Iga3Chikei.katamuki(m.x, m.z) <= 1.25).toBe(true)
			local w = if m.z < -hanZ then "N" elseif m.z > hanZ then "S" elseif m.x < -hanX then "W" else "E"
			muki[w] = (muki[w] or 0) + 1
		end
		expect(kazu).toEqual(Iga3Chikei.KI_KAZU)
		expect(#ki <= 475).toBe(true)
		-- 上の端が夕暮れの影の上限より高い木（西と南の壁の近く。置く道具が影を切る）
		local kagenashi: { [string]: number } = {}
		for _, m in ki do
			if Iga3Chikei.kiNoKage(m) then
				local w = if m.z > hanZ then "S" elseif m.x < -hanX then "W" else "hoka"
				kagenashi[w] = (kagenashi[w] or 0) + 1
			end
		end
		expect(kagenashi).toEqual({ S = 53, W = 60 })
		-- 城の後ろ（北）がいちばん多い
		expect(muki.N > muki.S and muki.S > muki.W and muki.W > muki.E).toBe(true)
	end
)
