--!strict
-- 伊賀4 の地形と林の形（#400。Iga4Chikei.luau）の検査。配置の構成との一致、範囲と 1024 の離れ、歩く面の決まり（拠点の台は
-- 平ら・道の傾き・門の口と壁の下）を段の倍率 1 と 0 の両方で、本山の高さと折れ坂、山並みと見え方（読み込みの内・低い画質の
-- 描く距離の内）、沢・竹束・土塁・林の置き場所。高さと角度は下限・上限で見る（照合値の表は持たない）。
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
		-- つながり 27（並びと経由点。経由点は 連合の本陣 — 尾根口 の 1 つと、中の柵 — 本山の鉄砲櫓 の折れ坂の 3 つ）
		local tsunagariList = mejirushi.tsunagari :: { any }
		expect(#Iga4Chikei.TSUNAGARI).toBe(#tsunagariList)
		local keiyuKazu = 0
		for index, tsunagari in tsunagariList do
			local row = Iga4Chikei.TSUNAGARI[index]
			expect({ row.a, row.b }).toEqual({ tsunagari.kyotenA, tsunagari.kyotenB })
			local keiyu = row.keiyu or {}
			expect(#keiyu).toBe(#tsunagari.keiyuten)
			for i, p in tsunagari.keiyuten do
				keiyuKazu += 1
				expect({ keiyu[i].x, keiyu[i].z }).toEqual({ p.x, p.z })
			end
		end
		expect(keiyuKazu).toBe(4)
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
	"描く範囲は 1088 塊（前の版の 1394 塊の内で、伊賀3 の塊より少ない）。ほかの区画・ロビー・伊賀1 と伊賀3 の地形から 1024 以上離れる。消す高さより低い",
	function()
		local hani = Iga4Chikei.HANI
		for _, v in { hani.minX, hani.maxX, hani.minZ, hani.maxZ } do
			expect(v % Chikei.CHUNK).toBe(0)
		end
		expect(#Chikei.chunkListOf(hani)).toBe(1088)
		expect(#Chikei.chunkListOf(hani) < #Chikei.chunkListOf(Iga3Chikei.HANI)).toBe(true)
		-- 前の版（2026-12-08.1）の範囲は今の範囲を含む（道具は描く前に前の範囲も消す。北の端の先に前の地形を残さない）
		local mae = Iga4Chikei.MAE_NO_HANI
		for _, v in { mae.minX, mae.maxX, mae.minZ, mae.maxZ } do
			expect(v % Chikei.CHUNK).toBe(0)
		end
		expect(#Chikei.chunkListOf(mae)).toBe(1394)
		expect(mae.minX <= hani.minX and mae.maxX >= hani.maxX and mae.minZ <= hani.minZ and mae.maxZ >= hani.maxZ).toBe(
			true
		)
		expect(mae.soko).toBe(hani.soko)
		-- 北の端は、区画の中のいちばん北（z -600）から読み込みの距離（1024）の内（その先を描いても、どこからも見えない）
		expect(-Iga4Chikei.KUKAKU.sizeZ / 2 - hani.minZ <= 1024).toBe(true)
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
			-- 道の傾きは上限まで。前の版のいちばん急な坂（0.293）より急にしない（PM判断 2026-12-08 07:15「0.29 前後を守る」）
			expect(m.michiKatamuki <= Iga4Chikei.KATAMUKI_MAX).toBe(true)
			expect(m.michiKatamuki <= 0.295).toBe(true)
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
		-- 本山を見上げる高さ（PM判断 2026-12-08 07:15。目安は本山の頂が平野より 60 以上）: 雑賀の本陣は平野より 60 以上、
		-- 絵巻蔵は 85 以上、本山の木戸は 30 以上。両翼の砦は 30 以上（柵の拠点から 114 の道で結ぶので、傾きの上限で 33 まで）
		expect(t("SaikaHonjin") - HEIYA >= 60).toBe(true)
		expect(t("Emakigura") - HEIYA >= 85).toBe(true)
		expect(t("OneToride") - HEIYA >= 30 and t("KohakuJin") - HEIYA >= 30).toBe(true)
		for _, mon in Iga4Chikei.MON do
			if mon.id == "HonzanKido" then
				expect(mon.takasa - HEIYA >= 30).toBe(true)
			end
		end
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
	"本山の木戸への折れ坂: 坂はまっすぐ登る時の 2 倍以上の長さ。折れる所は道の幅の内で高さが食い違わない角で、経由点は地形の上でその高さ",
	function()
		local michi: Iga4Chikei.Tokoro? = nil
		for _, tokoro in Iga4Chikei.tokoroOf(1) do
			if tokoro.shurui == "Michi" and tokoro.name == "SakuNaka-Yagura" then
				michi = tokoro
			end
		end
		assert(michi and michi.dan, "中の柵 — 本山の鉄砲櫓 の道が無い")
		local kido: Iga4Chikei.MonDan? = nil
		for _, mon in Iga4Chikei.MON do
			if mon.id == "HonzanKido" then
				kido = mon
			end
		end
		assert(kido, "本山の木戸が無い")
		-- 坂の長さ（高さが変わる区間の道のり）と登る高さ。中の柵の台を出てから本山の木戸の口まで
		local saka, noboru = 0, 0
		local dan = michi.dan
		for index = 2, #dan do
			local p, q = dan[index - 1], dan[index]
			if q.t ~= p.t and q.t <= kido.takasa then
				saka += q.s - p.s
				noboru += q.t - p.t
			end
		end
		local saku = daiOf("SakuNaka")
		-- まっすぐ登る時に取れる坂（台の縁から門の線の帯まで）
		local massugu = (saku.z - saku.sizeZ / 2 - Iga4Chikei.DAI_YOYU) - (kido.z + Iga4Chikei.MON_OKU)
		expect(massugu > 0 and saka >= 2 * massugu).toBe(true)
		expect(math.abs(noboru - (kido.takasa - saku.takasa)) < 1e-6).toBe(true)
		expect(noboru / saka <= Iga4Chikei.KATAMUKI_MAX).toBe(true)
		-- まっすぐ登る時の上限（傾きの上限 × 坂）より高く登る
		expect(noboru > Iga4Chikei.KATAMUKI_MAX * massugu * 1.8).toBe(true)
		-- 折れる所（どのつながりの経由点も）: 角の内側の道の縁が、経由点の前後の平らな所（MICHI_HABA + 2）に収まる
		local kado = 0
		for _, tsunagari in Iga4Chikei.TSUNAGARI do
			local keiyu = tsunagari.keiyu or {}
			local ten: { { x: number, z: number } } = { daiOf(tsunagari.a) }
			for _, p in keiyu do
				table.insert(ten, p)
				expect(math.abs(takasa(p.x, p.z) - p.takasa) < 1e-6).toBe(true)
				expect(Iga4Chikei.kyotenNoNaka(p.x, p.z)).toBe(nil)
			end
			table.insert(ten, daiOf(tsunagari.b))
			for index = 2, #ten - 1 do
				kado += 1
				local o, a, b = ten[index], ten[index - 1], ten[index + 1]
				local ax, az, bx, bz = a.x - o.x, a.z - o.z, b.x - o.x, b.z - o.z
				local cos = (ax * bx + az * bz) / (math.sqrt(ax * ax + az * az) * math.sqrt(bx * bx + bz * bz))
				local uchi = math.acos(math.clamp(cos, -1, 1))
				expect(Iga4Chikei.MICHI_HABA / math.tan(uchi / 2) <= Iga4Chikei.MICHI_HABA + 2).toBe(true)
			end
		end
		expect(kado).toBe(4)
	end
)

test(
	"三方の山: 区画の外は北に本山の背の峰（雑賀の本陣より 200 以上高い）、東西と南も縁から立ち上がる。虚空を見せず、Terrain の水は無い",
	function()
		local honjin = daiOf("SaikaHonjin").takasa
		for x = -800, 800, 100 do
			-- 北: 縁から 60〜450 に 300 より高い峰
			local best = 0
			for d = 60, 450, 10 do
				best = math.max(best, (takasa(x, -600 - d)))
			end
			expect(best > 300 and best > honjin + 200).toBe(true)
		end
		for z = -500, 500, 100 do
			-- 東西: 縁から 60〜250 に、平野より 120 以上高い峰
			for _, muki in { -1, 1 } do
				local best = 0
				for d = 60, 250, 10 do
					best = math.max(best, (takasa(muki * (500 + d), z)))
				end
				expect(best > HEIYA + 120).toBe(true)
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
	"見え方: 連合の本陣から、読み込みの内（1000）に本山を見上げ、低い画質の描く距離（450）の内に西の山。尾根の砦からは平野を見下ろす",
	function()
		local haba = Iga4Chikei.MIRU_HABA
		local chikai, yomikomi = Iga4Chikei.MIRU_KYORI.chikai, Iga4Chikei.MIRU_KYORI.yomikomi
		expect(chikai).toBe(450)
		expect(yomikomi < 1024).toBe(true)
		local function miage(x: number, z: number, yaw: number, hoi: number, kyori: number): number
			local me = takasa(x, z) + Iga4Chikei.MIRU_TAKASA
			-- 区画の中の地形も数える（Chikei.miage は床の上を数えないので、yuka が常に false の形を渡す）
			local kaku = Chikei.miage(def, x, me, z, yaw, hoi, kyori, 8)
			return kaku or -90
		end
		local function miruOf(name: string): { name: string, x: number, z: number, yaw: number }
			for _, m in Iga4Chikei.MIRU do
				if m.name == name then
					return m
				end
			end
			error(`見る所 {name} は無い`)
		end
		-- 連合の本陣から本山（Studio の画の向き。左右 45 度）: 読み込みの内に仰角 16 度以上（前の版は 9 度）。画の真ん中
		-- （左右 12 度。木戸と陣の並ぶ鞍）でも 9 度以上（前の版は 2.5 度）。低い画質の描く距離の内より高い
		local kita = miruOf("HonjinKita")
		local toi = miage(kita.x, kita.z, kita.yaw, haba, yomikomi)
		expect(toi >= 16).toBe(true)
		expect(miage(kita.x, kita.z, kita.yaw, 12, yomikomi) >= 9).toBe(true)
		expect(toi > miage(kita.x, kita.z, kita.yaw, haba, chikai)).toBe(true)
		-- 連合の本陣から西の尾根の背の山: 低い画質の描く距離の内に 15 度以上（平野の囲みが近くで分かる）
		local nishi = miruOf("HonjinNishi")
		expect(miage(nishi.x, nishi.z, nishi.yaw, haba, chikai) >= 15).toBe(true)
		-- 平野の真ん中（中の林の南）から西・東: 450 以内に仰角 5 度以上
		expect(miage(0, 150, -90, 30, chikai) >= 5).toBe(true)
		expect(miage(0, 150, 90, 30, chikai) >= 5).toBe(true)
		-- 柵の前から北: 450 以内に本山の木戸の上の峰（20 度以上）
		local saku = miruOf("SakuMae")
		expect(miage(saku.x, saku.z, saku.yaw, haba, chikai) >= 20).toBe(true)
		-- 尾根の砦から平野（東南東。左右 35 度）: 450 以内の地形は目の高さより下（平野の側の肩が視界を塞がない）
		local one = miruOf("OneKara")
		expect(miage(one.x, one.z, one.yaw, 35, chikai) < 0).toBe(true)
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
	"林は上限まで（合計は伊賀3 より少ない）。本山の山肌と北の峰は薄い。歩く面・沢・竹束と土塁・壁・門の線から離れ、足元は地形の高さ。同じ形からは同じ並び",
	function()
		local ki = Hayashi.moriOf(Iga4Chikei.moriDefOf())
		local goukei = 0
		for _, n in Iga4Chikei.KI_KAZU do
			goukei += n
		end
		expect(#ki <= goukei).toBe(true)
		-- 伊賀3 の林（同じ実行で数える）より少ない
		expect(goukei < #Hayashi.moriOf(Iga3Chikei.moriDefOf())).toBe(true)
		local shurui: { [string]: number } = {}
		local naka, soto = 0, 0
		-- 本山の鉄砲櫓の前から北に入る木: 本山の山肌（区画の中の z KI_KITA.z より北）と、区画の外の北の峰
		local honzan, kitaNoMine = 0, 0
		for _, m in ki do
			shurui[m.kind] = (shurui[m.kind] or 0) + 1
			expect(m.y).toBe((takasa(m.x, m.z)))
			if Iga4Chikei.naka(m.x, m.z) then
				naka += 1
				if m.z < Iga4Chikei.KI_KITA.z then
					honzan += 1
				end
				local _, e = Iga4Chikei.narasu(1, m.x, m.z)
				expect(e >= Iga4Chikei.MORI_YOYU).toBe(true)
				expect(Iga4Chikei.kyotenNoNaka(m.x, m.z)).toBe(nil)
				expect(Iga4Chikei.sawaKyori(m.x, m.z) > Iga4Chikei.SAWA.kishi).toBe(true)
				expect(Iga4Chikei.okimonoKyori(m.x, m.z) >= 6).toBe(true)
				expect(math.abs(m.x) <= 494 and math.abs(m.z) <= 594).toBe(true)
				-- 門の線（壁）から 8 以上
				for _, mon in Iga4Chikei.MON do
					expect(math.abs(m.z - mon.z) >= 8).toBe(true)
				end
			else
				soto += 1
				if m.z < -Iga4Chikei.KUKAKU.sizeZ / 2 then
					kitaNoMine += 1
				end
				expect(Iga4Chikei.kyori(m.x, m.z) >= 20).toBe(true)
			end
		end
		for kind, n in shurui do
			expect(n <= Iga4Chikei.KI_KAZU[kind]).toBe(true)
		end
		-- 杉と松は上限まで。区画の中（歩く所から見える木）が多く、外の山にも回る
		expect(shurui.Sugi).toBe(Iga4Chikei.KI_KAZU.Sugi)
		expect(shurui.Matsu).toBe(Iga4Chikei.KI_KAZU.Matsu)
		expect(naka >= 220 and soto >= 40).toBe(true)
		-- 本山の山肌は 45 本まで、北の峰は 15 本まで（前の版は 126 本と 35 本）
		expect(honzan <= 45 and kitaNoMine <= 15).toBe(true)
		-- 同じ並び
		local mou = Hayashi.moriOf(Iga4Chikei.moriDefOf())
		expect(#mou).toBe(#ki)
		for index, m in ki do
			expect({ mou[index].kind, mou[index].x, mou[index].z }).toEqual({ m.kind, m.x, m.z })
		end
	end
)

test(
	"連合の本陣から尾根口への道は、道の中心から 26 の内に山肌が立ち上がらない（本人 2026-12-10「味方本陣西側の道の山がめり込む」）",
	function()
		local saidai = 0
		-- x -400 を南北に通る区間（尾根口の台の南の縁から、本陣から西へ出る道の角まで）
		for z = 310, 470, 4 do
			local naka = takasa(-400, z)
			for _, dx in { -26, -20, -14, 14, 20, 26 } do
				saidai = math.max(saidai, math.abs(takasa(-400 + dx, z) - naka))
			end
		end
		expect(saidai <= 3).toBe(true)
		-- 枠の縁に段を作らない（12 離れた 2 点の差が、枠の外の同じ山肌の差の倍を超えない）
		local dan = 0
		for x = -500, -320, 10 do
			for z = 200, 580, 12 do
				dan = math.max(dan, math.abs(takasa(x, z + 12) - takasa(x, z)))
			end
		end
		expect(dan <= 45).toBe(true)
	end
)
