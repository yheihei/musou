--!strict
-- 伊賀4 の地形と林の形（#400。Iga4Chikei.luau）の検査。配置の構成との一致、範囲と 1024 の離れ、歩く面の決まり（拠点の台は
-- 平ら・道の傾き・門の口と壁の下）を段の倍率 1 と 0 の両方で、山並みと低い画質の囲み、沢・竹束・土塁・林の置き場所。
-- プレースへ描く道具の検査は tools/place/iga4_keshiki.spec.luau。Studio の見た目と、坂の上の体の動きの確かめの代わりにはしない
local Chikei = require("./Chikei")
local Config = require("./Config")
local Haichi = require("./Haichi")
local Hayashi = require("./Hayashi")
local Iga3Chikei = require("./Iga3Chikei")
local Iga4Chikei = require("./Iga4Chikei")
local Mon = require("./Mon")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local haichi = Haichi.get(Iga4Chikei.STAGE) :: Haichi.Haichi
local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
local def = Iga4Chikei.defOf()
local takasa = Iga4Chikei.takasa
local HEIYA = Iga4Chikei.HEIYA

local function daiOf(id: string): Iga4Chikei.Dai
	for _, dai in Iga4Chikei.KYOTEN do
		if dai.id == id then
			return dai
		end
	end
	error(`拠点 {id} は無い`)
end

test(
	"区画・拠点・門・つながり・持ち場は配置の構成と、壁の形は Config.Mon と Mon.kabeOf と同じ",
	function()
		local c = mejirushi.kariKukaku :: { x: number, z: number }
		expect({ c.x, c.z }).toEqual({ Iga4Chikei.CENTER.x, Iga4Chikei.CENTER.z })
		expect({ mejirushi.kukakuSizeX, mejirushi.kukakuSizeZ }).toEqual({
			Iga4Chikei.KUKAKU.sizeX,
			Iga4Chikei.KUKAKU.sizeZ,
		})
		-- 拠点 20
		local kazu = 0
		for id, ichi in mejirushi.kyoten do
			kazu += 1
			local dai = daiOf(id)
			expect({ dai.x, dai.z, dai.sizeX, dai.sizeZ }).toEqual({ ichi.x, ichi.z, ichi.sizeX, ichi.sizeZ })
		end
		expect(kazu).toBe(20)
		expect(#Iga4Chikei.KYOTEN).toBe(20)
		-- 門 7（位置・幅・くぐるつながり）
		local monList = mejirushi.mon :: { any }
		expect(#Iga4Chikei.MON).toBe(#monList)
		for index, mon in monList do
			local dan = Iga4Chikei.MON[index]
			expect({ dan.id, dan.x, dan.z, dan.haba }).toEqual({ mon.id, mon.x, mon.z, mon.haba })
			local aru = false
			for _, tsunagari in Iga4Chikei.TSUNAGARI do
				if tsunagari.mon == mon.id then
					aru = true
					expect({ tsunagari.a, tsunagari.b }).toEqual({ mon.kyotenA, mon.kyotenB })
				end
			end
			expect(aru).toBe(true)
		end
		-- つながり 27（並びと経由点）
		local tsunagariList = mejirushi.tsunagari :: { any }
		expect(#Iga4Chikei.TSUNAGARI).toBe(#tsunagariList)
		for index, tsunagari in tsunagariList do
			local row = Iga4Chikei.TSUNAGARI[index]
			expect({ row.a, row.b }).toEqual({ tsunagari.kyotenA, tsunagari.kyotenB })
			local keiyu = row.keiyu or {}
			expect(#keiyu).toBe(#tsunagari.keiyuten)
			for i, p in tsunagari.keiyuten do
				expect({ keiyu[i].x, keiyu[i].z }).toEqual({ p.x, p.z })
			end
		end
		-- 出撃地点は連合の本陣の範囲の中、西の陽動の持ち場（本陣の中心からのずれ）は平らな所の中
		local honjin = daiOf("RengoJin")
		for _, p in mejirushi.shutsugekiChiten do
			expect(Iga4Chikei.kyotenNoNaka(p.x, p.z)).toBe("RengoJin")
		end
		local mochiba = Iga4Chikei.HIRABA[1]
		local mochibaKazu = 0
		for _, butai in haichi.butai do
			local zure = (butai :: any).deruZure
			if (butai :: any).mochiba and zure then
				mochibaKazu += 1
				local x, z = honjin.x + zure.x, honjin.z + zure.z
				expect(x >= mochiba.x0 + 8 and x <= mochiba.x1 - 8 and z >= mochiba.z0 + 8 and z <= mochiba.z1 - 8).toBe(
					true
				)
			end
		end
		expect(mochibaKazu).toBe(3)
		-- 門の壁
		expect(Iga4Chikei.KABE).toEqual({
			atsusa = Config.Mon.Atsusa,
			takasa = Config.Mon.Takasa,
			shizumi = Config.Mon.Shizumi,
		})
		local kabe = Iga4Chikei.kabeOf(1)
		local index = 0
		for _, mon in monList do
			for _, shikaku in Mon.kabeOf(mon, mejirushi.kukakuSizeX, monList) do
				index += 1
				local k = kabe[index]
				expect({ k.mon, k.x, k.z, k.sizeX, k.sizeZ }).toEqual({
					mon.id,
					shikaku.x,
					shikaku.z,
					shikaku.sizeX,
					shikaku.sizeZ,
				})
			end
		end
		expect(#kabe).toBe(index)
		expect(#Iga4Chikei.sotoKabeOf()).toBe(4)
	end
)

test(
	"描く範囲は 1394 塊で、ほかの区画・ロビー・伊賀1 と伊賀3 の地形から 1024 以上離れる。消す高さより低い",
	function()
		local hani = Iga4Chikei.HANI
		for _, v in { hani.minX, hani.maxX, hani.minZ, hani.maxZ } do
			expect(v % Chikei.CHUNK).toBe(0)
		end
		expect(#Chikei.chunkListOf(hani)).toBe(1394)
		local jibun = Chikei.haniOf(def)
		for id, teigi in Haichi.definitions do
			local m = teigi.shikenMejirushi
			local c = if m then m.kariKukaku else nil
			if id == Iga4Chikei.STAGE or not m or not c then
				continue
			end
			local aida = Chikei.aida(jibun, {
				name = id,
				x0 = c.x - m.kukakuSizeX / 2,
				x1 = c.x + m.kukakuSizeX / 2,
				z0 = c.z - m.kukakuSizeZ / 2,
				z1 = c.z + m.kukakuSizeZ / 2,
			})
			if aida < 1024 then
				error(`地形が {id} の区画から {aida}`)
			end
		end
		local lobby = { name = "Lobby", x0 = -100, x1 = 100, z0 = -100, z1 = 100 }
		expect(Chikei.aida(jibun, lobby) >= 1024).toBe(true)
		local iga1 = (Chikei.haniListOf({ Iga1KeshikiChikei = "v" }))[1]
		expect(Chikei.aida(jibun, iga1) >= 1024).toBe(true)
		-- 伊賀3 の地形の北の端から 1068
		expect(Chikei.aida(jibun, Chikei.haniOf(Iga3Chikei.defOf()))).toBe(1068)
		expect(Iga4Chikei.MARK ~= Iga3Chikei.MARK).toBe(true)
		-- 塊はどれも地形があり（区画の中も詰める）、消す高さ・見えない壁の上の端より低い
		local kazu = Chikei.kazoeru(def)
		expect(kazu.kaku).toBe(kazu.chunks)
		expect(kazu.ue < Chikei.UE).toBe(true)
	end
)

test(
	"歩く面の決まり（段の倍率 1 と 0）: 拠点の範囲と持ち場は平ら、道の傾きは上限まで、門の口は平らで壁の下は空かない",
	function()
		for _, k in { 1, 0 } do
			local m = Iga4Chikei.mihari(k)
			expect(m.daiZure < 1e-6).toBe(true)
			expect(m.monZure < 1e-6).toBe(true)
			expect(m.michiKatamuki <= Iga4Chikei.KATAMUKI_MAX).toBe(true)
			-- 道の左右（真ん中から 10）は真ん中とほぼ同じ高さ。歩く面どうしの重なりも食い違わない
			expect(m.michiYoko < 0.5).toBe(true)
			expect(m.kasanari < 0.6).toBe(true)
			-- 平野の縁の留めは、高さの違う歩く面（坂の道・山の台）から 16 以上離れる（道に溝を作らない）
			expect(m.fuchiHanare >= 16).toBe(true)
			expect(m.kabeSukima <= 0).toBe(true)
			-- 竹束・土塁・沢は、台・道・門の線に掛からない
			expect(m.okimonoHanare >= Iga4Chikei.OKIMONO_YOYU).toBe(true)
			expect(m.sawaHanare >= 4).toBe(true)
			-- 区画の中のいちばん高い所は見えない壁の上の端より低い（上を越えない）
			expect(m.ue + 60 < Iga4Chikei.MIENAI_KABE.ue).toBe(true)
			if k == 0 then
				expect(m.michiKatamuki).toBe(0)
			else
				-- 坂がある（尾根と本山の道）
				expect(m.michiKatamuki > 0.2).toBe(true)
			end
		end
		-- 倍率 0 は、台も門の口も全部平野の高さ
		local hira = Iga4Chikei.takasaOf(0)
		for _, dai in Iga4Chikei.KYOTEN do
			expect((hira(dai.x, dai.z))).toBe(HEIYA)
		end
		for _, mon in Iga4Chikei.MON do
			expect((hira(mon.x, mon.z))).toBe(HEIYA)
		end
		expect(Iga4Chikei.versionOf(1)).toBe(Iga4Chikei.VERSION)
		expect(Iga4Chikei.versionOf(0) ~= Iga4Chikei.VERSION).toBe(true)
	end
)

test(
	"段の並び: 平野は平ら、西の尾根と東の山は北へ登り、北の本山は木戸ごとに段が上がる。台と門の口はその高さ",
	function()
		for _, dai in Iga4Chikei.KYOTEN do
			expect((takasa(dai.x, dai.z))).toBe(dai.takasa)
			expect(dai.takasa >= HEIYA).toBe(true)
		end
		for _, mon in Iga4Chikei.MON do
			expect((takasa(mon.x, mon.z))).toBe(mon.takasa)
		end
		local function t(id: string): number
			return daiOf(id).takasa
		end
		for _, id in
			{
				"RengoJin",
				"SekiJin",
				"MonomiNishi",
				"NakaHayashi",
				"HigashiSawa",
				"SakuNishi",
				"SakuNaka",
				"SakuHigashi",
			}
		do
			expect(t(id)).toBe(HEIYA)
		end
		expect(t("OneGuchi") < t("OneTeppo") and t("OneTeppo") < t("KuraNishi") and t("KuraNishi") < t("OneToride")).toBe(
			true
		)
		expect(t("HigashiFumoto") < t("KuraHigashi") and t("KuraHigashi") < t("KohakuJin")).toBe(true)
		expect(t("SakuNaka") < t("Yagura") and t("Yagura") < t("SaikaHonjin") and t("SaikaHonjin") < t("Emakigura")).toBe(
			true
		)
		expect(t("Saidan") > HEIYA).toBe(true)
		-- 平野（道と林の間も）は平野の高さ。土塁と沢の所だけ違う
		local hazure = 0
		for x = -200, 200, 20 do
			for z = 0, 360, 20 do
				local h = takasa(x, z)
				if math.abs(h - HEIYA) > 0.5 then
					local dorui = Iga4Chikei.doruiOf(x, z) > 0
					local sawa = Iga4Chikei.sawaKyori(x, z) < Iga4Chikei.SAWA.kishi
					if not dorui and not sawa then
						hazure += 1
					end
				end
			end
		end
		expect(hazure).toBe(0)
		-- 門の線の帯: 壁の下は門の口と同じ高さ（区画の縁の手前まで）
		for _, kabe in Iga4Chikei.kabeOf(1) do
			local x = kabe.x
			if math.abs(x) < 400 then
				local h = takasa(x, kabe.z)
				expect(h >= kabe.yuka - 0.01).toBe(true)
			end
		end
	end
)

test(
	"三方の山: 区画の外は北が 3 層（近い峰 < 中の峰 < 遠い峰）で、東西と南も縁から立ち上がる。虚空を見せず、Terrain の水は無い",
	function()
		for x = -800, 800, 100 do
			local function saikou(d0: number, d1: number): number
				local best = 0
				for d = d0, d1, 10 do
					best = math.max(best, (takasa(x, -600 - d)))
				end
				return best
			end
			local a, b, c = saikou(60, 300), saikou(330, 600), saikou(680, 1000)
			expect(a > 110 and a < b and b < c).toBe(true)
		end
		for z = -500, 500, 100 do
			-- 東西: 縁から 60〜250 に、平野より 100 以上高い峰
			for _, muki in { -1, 1 } do
				local best = 0
				for d = 60, 250, 10 do
					best = math.max(best, (takasa(muki * (500 + d), z)))
				end
				expect(best > HEIYA + 100).toBe(true)
			end
		end
		for x = -400, 400, 100 do
			local best = 0
			for d = 60, 340, 10 do
				best = math.max(best, (takasa(x, 600 + d)))
			end
			expect(best > HEIYA + 60).toBe(true)
		end
		local hani = Iga4Chikei.HANI
		for x = hani.minX + 2, hani.maxX, 48 do
			for z = hani.minZ + 2, hani.maxZ, 48 do
				local h, mizu = takasa(x, z)
				expect(h >= 1.5).toBe(true)
				expect(mizu).toBe(nil)
			end
		end
	end
)

test(
	"低い画質（描く距離 450）でも、平野の真ん中から東西に近い山の肩が見える。本陣からは北の山並みを見上げる",
	function()
		local function miage(x: number, z: number, yaw: number, kyori: number): number
			local me = takasa(x, z) + Iga4Chikei.MIRU_TAKASA
			-- 区画の中の地形も数える（Chikei.miage は床の上を数えないので、yuka が常に false の形を渡す）
			local kaku = Chikei.miage(def, x, me, z, yaw, 30, kyori, 8)
			return kaku or -90
		end
		-- 平野の真ん中（中の林の南）から西・東: 450 以内に仰角 3 度以上
		expect(miage(0, 150, -90, 450) > 3).toBe(true)
		expect(miage(0, 150, 90, 450) > 3).toBe(true)
		-- 柵の前から北: 450 以内に本山の段
		expect(miage(0, 22, 0, 450) > 3).toBe(true)
		-- 連合の本陣から北: 全部描くと、450 以内より高く見上げる（遠い山並み）
		local chikai, zenbu = miage(-110, 512, 0, 450), miage(-110, 512, 0, 3000)
		expect(zenbu > chikai and zenbu > 8).toBe(true)
		for _, m in Iga4Chikei.MIRU do
			expect(Iga4Chikei.naka(m.x, m.z)).toBe(true)
		end
	end
)

test(
	"沢・竹束・土塁: 区画の中で、拠点の範囲と道に掛からない。土塁は盛り土、沢は窪みで水面は部品",
	function()
		local dorui, takezaba = 0, 0
		for _, okimono in Iga4Chikei.OKIMONO do
			expect(okimono.kind == "Dorui" or okimono.kind == "Takezaba").toBe(true)
			if okimono.kind == "Dorui" then
				dorui += 1
				-- 盛り土の真ん中は、まわり（横へ 12 の両側の平均。坂の上にも置く）より 3.5 以上高い
				local rad = math.rad(okimono.yaw)
				local yokoX, yokoZ = -math.cos(rad), -math.sin(rad)
				local naka = takasa(okimono.x, okimono.z)
				local soto = (
					takasa(okimono.x + yokoX * 12, okimono.z + yokoZ * 12)
					+ takasa(okimono.x - yokoX * 12, okimono.z - yokoZ * 12)
				) / 2
				expect(naka - soto > 3.5).toBe(true)
			else
				takezaba += 1
			end
			expect(math.abs(okimono.x) < 480 and math.abs(okimono.z) < 580).toBe(true)
			expect(Iga4Chikei.kyotenNoNaka(okimono.x, okimono.z)).toBe(nil)
			expect(Iga4Chikei.michiKyori(okimono.x, okimono.z) > Iga4Chikei.MICHI_HABA).toBe(true)
			expect(Iga4Chikei.sawaKyori(okimono.x, okimono.z) > 20).toBe(true)
		end
		expect(dorui).toBe(8)
		expect(takezaba).toBe(24)
		-- 沢の水面の部品: 区画の中、水面は平野より低く底より高い。拠点の範囲と道の上に無い
		local sawa = Iga4Chikei.SAWA
		local mizu = Iga4Chikei.sawaMizuOf(1)
		expect(#mizu >= 6 and #mizu <= 16).toBe(true)
		for _, m in mizu do
			expect(Iga4Chikei.naka(m.x, m.z)).toBe(true)
			expect(m.y).toBe(HEIYA - sawa.mizu)
			expect((takasa(math.floor(m.x), math.floor(m.z))) < m.y).toBe(true)
			expect(Iga4Chikei.kyotenNoNaka(m.x, m.z)).toBe(nil)
			expect(Iga4Chikei.michiKyori(m.x, m.z) > Iga4Chikei.MICHI_HABA).toBe(true)
		end
		-- 沢の底は平野から fukasa 下（床より上）
		local p = sawa.ten[5]
		expect(math.abs(takasa(p.x, p.z) - (HEIYA - sawa.fukasa)) < 0.01).toBe(true)
		expect(HEIYA - sawa.fukasa > 0).toBe(true)
	end
)

test("材質は色の表にある名前だけ。道は土、沢の底は砂", function()
	local katamuki = Iga4Chikei.katamukiOf(1)
	local hani = Iga4Chikei.HANI
	local kazu: { [string]: number } = {}
	for x = hani.minX + 2, hani.maxX, 16 do
		for z = hani.minZ + 2, hani.maxZ, 16 do
			local name = Iga4Chikei.zairyo(x, z, (takasa(x, z)), katamuki(x, z), nil)
			if Chikei.IRO[name] == nil then
				error(`材質 {name} は色の表に無い`)
			end
			kazu[name] = (kazu[name] or 0) + 1
		end
	end
	-- 草・土・岩・田の泥がそろう（塗り分け）
	for _, name in { "Grass", "LeafyGrass", "Ground", "Rock", "Slate", "Mud", "Sand" } do
		expect((kazu[name] or 0) > 0).toBe(true)
	end
	expect(Iga4Chikei.zairyo(0, 200, HEIYA, 0, nil)).toBe("Ground")
	local p = Iga4Chikei.SAWA.ten[5]
	expect(Iga4Chikei.zairyo(p.x, p.z, HEIYA - 2, 0, nil)).toBe("Sand")
end)

test(
	"林は上限まで（合計は伊賀3 の 1.2 倍以内、伊賀1 の 475 以下）。歩く面・沢・竹束と土塁・壁から離れ、足元は地形の高さ。同じ形からは同じ並び",
	function()
		local ki = Hayashi.moriOf(Iga4Chikei.moriDefOf())
		local goukei = 0
		for _, n in Iga4Chikei.KI_KAZU do
			goukei += n
		end
		expect(#ki <= goukei).toBe(true)
		expect(goukei <= 475).toBe(true)
		expect(goukei <= 1.2 * #Hayashi.moriOf(Iga3Chikei.moriDefOf())).toBe(true)
		local shurui: { [string]: number } = {}
		local naka, soto = 0, 0
		for _, m in ki do
			shurui[m.kind] = (shurui[m.kind] or 0) + 1
			expect(m.y).toBe((takasa(m.x, m.z)))
			if Iga4Chikei.naka(m.x, m.z) then
				naka += 1
				local _, e = Iga4Chikei.narasu(1, m.x, m.z)
				expect(e >= Iga4Chikei.MORI_YOYU).toBe(true)
				expect(Iga4Chikei.kyotenNoNaka(m.x, m.z)).toBe(nil)
				expect(Iga4Chikei.sawaKyori(m.x, m.z) > Iga4Chikei.SAWA.kishi).toBe(true)
				expect(Iga4Chikei.okimonoKyori(m.x, m.z) >= 6).toBe(true)
				expect(math.abs(m.x) <= 494 and math.abs(m.z) <= 594).toBe(true)
			else
				soto += 1
				expect(Iga4Chikei.kyori(m.x, m.z) >= 20).toBe(true)
			end
		end
		for kind, n in shurui do
			expect(n <= Iga4Chikei.KI_KAZU[kind]).toBe(true)
		end
		-- 杉と松は上限まで。区画の中（歩く所から見える木）が多く、外の山にも回る
		expect(shurui.Sugi).toBe(Iga4Chikei.KI_KAZU.Sugi)
		expect(shurui.Matsu).toBe(Iga4Chikei.KI_KAZU.Matsu)
		expect(naka >= 220 and soto >= 80).toBe(true)
		-- 同じ並び
		local mou = Hayashi.moriOf(Iga4Chikei.moriDefOf())
		expect(#mou).toBe(#ki)
		for index, m in ki do
			expect({ mou[index].kind, mou[index].x, mou[index].z }).toEqual({ m.kind, m.x, m.z })
		end
	end
)
