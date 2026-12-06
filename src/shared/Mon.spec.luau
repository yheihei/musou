--!strict
local Config = require("./Config")
local Haichi = require("./Haichi")
local Mon = require("./Mon")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local MON1: Mon.Ichi = { id = "Mon1", x = 0, z = 440, haba = 40, kyotenA = "HayateJin", kyotenB = "Toride1" }
local KYOTEN = {
	HayateJin = { x = 0, z = 540 },
	Toride1 = { x = 0, z = 350 },
}

test("Mon: 節の値は、跳び越えられない高さと、移した先が B の側になる距離", function()
	local settei = Config.Mon
	-- ほかのプレイヤーの頭の上から跳んだ体の中心の一番上（MichiShoheki 節の記録で 16.99）より高い
	expect(settei.Takasa > Config.MichiShoheki.Takasa).toBe(true)
	expect(settei.Takasa > Config.Jump.Height * 2).toBe(true)
	expect(settei.Atsusa >= 4).toBe(true)
	expect(settei.UtsusuKyori > settei.Atsusa / 2 + settei.GawaYoyu + 2).toBe(true)
	expect(settei.Kankaku).toBe(0.5)
	expect(settei.UtsusuKankaku > 2).toBe(true)
	expect(settei.TobiraAkiTransparency > 0.5).toBe(true)
	expect(settei.KirokuMax >= 1).toBe(true)
end)

test("Mon: 向きは kyotenA の拠点のある側。無いか線の上なら kyotenB の反対", function()
	expect(Mon.mukiOf(MON1, KYOTEN)).toBe(1)
	local gyaku: Mon.Ichi = { id = "M", x = 0, z = 440, haba = 40, kyotenA = "Toride1", kyotenB = "HayateJin" }
	expect(Mon.mukiOf(gyaku, KYOTEN)).toBe(-1)
	expect(Mon.mukiOf(MON1, { Toride1 = { x = 0, z = 350 } })).toBe(1)
	expect(Mon.mukiOf(MON1, { HayateJin = { x = 0, z = 440 }, Toride1 = { x = 0, z = 500 } })).toBe(-1)
	expect(Mon.mukiOf(MON1, {})).toBe(1)
end)

test("Mon: 壁は口の左右の 2 枚で、区画の端から口の端まで", function()
	local kabe = Mon.kabeOf(MON1, 800)
	expect(kabe).toEqual({
		{ x = -210, z = 440, sizeX = 380, sizeZ = Config.Mon.Atsusa },
		{ x = 210, z = 440, sizeX = 380, sizeZ = Config.Mon.Atsusa },
	})
	-- 口が中心から外れていても、壁と口で区画の東西を端から端まで埋める
	local mon2: Mon.Ichi = { id = "Mon2", x = 230, z = 0, haba = 40, kyotenA = "Toride4", kyotenB = "Toride5" }
	local kabe2 = Mon.kabeOf(mon2, 800)
	expect(kabe2).toEqual({
		{ x = -95, z = 0, sizeX = 610, sizeZ = Config.Mon.Atsusa },
		{ x = 325, z = 0, sizeX = 150, sizeZ = Config.Mon.Atsusa },
	})
	expect(kabe2[1].x - kabe2[1].sizeX / 2).toBe(-400)
	expect(kabe2[1].x + kabe2[1].sizeX / 2).toBe(210)
	expect(kabe2[2].x - kabe2[2].sizeX / 2).toBe(250)
	expect(kabe2[2].x + kabe2[2].sizeX / 2).toBe(400)
	-- 口が区画の端に届く側には置かない
	local hashi: Mon.Ichi = { id = "M", x = 380, z = 0, haba = 40, kyotenA = "A", kyotenB = "B" }
	expect(#Mon.kabeOf(hashi, 800)).toBe(1)
end)

test(
	"Mon: 同じ z に並べた門は 1 枚の壁に口が並び、門ごとの壁は隣の口との真ん中で分ける。z の違う門と自分は数えない（#159 の伊賀3）",
	function()
		local nishi: Mon.Ichi = { id = "Nishi", x = -240, z = 65, haba = 40, kyotenA = "A1", kyotenB = "B1" }
		local naka: Mon.Ichi = { id = "Naka", x = 0, z = 65, haba = 60, kyotenA = "A2", kyotenB = "B2" }
		local higashi: Mon.Ichi = { id = "Higashi", x = 260, z = 65, haba = 40, kyotenA = "A3", kyotenB = "B3" }
		local betsu: Mon.Ichi = { id = "Betsu", x = 100, z = -155, haba = 40, kyotenA = "B2", kyotenB = "C" }
		local narabi = { nishi, naka, higashi, betsu }
		expect(Mon.onajiSen(nishi, naka)).toBe(true)
		expect(Mon.onajiSen(naka, naka)).toBe(false)
		expect(Mon.onajiSen(naka, betsu)).toBe(false)
		-- 分け目は、向かい合う口の端（-220 と -30、30 と 240）の真ん中
		expect({ Mon.hashiOf(nishi, 800, narabi) }).toEqual({ -400, -125 })
		expect({ Mon.hashiOf(naka, 800, narabi) }).toEqual({ -125, 135 })
		expect({ Mon.hashiOf(higashi, 800, narabi) }).toEqual({ 135, 400 })
		expect({ Mon.hashiOf(betsu, 800, narabi) }).toEqual({ -400, 400 })
		expect(Mon.kabeOf(naka, 800, narabi)).toEqual({
			{ x = -77.5, z = 65, sizeX = 95, sizeZ = Config.Mon.Atsusa },
			{ x = 82.5, z = 65, sizeX = 105, sizeZ = Config.Mon.Atsusa },
		})
		expect(Mon.kabeOf(nishi, 800, narabi)).toEqual({
			{ x = -330, z = 65, sizeX = 140, sizeZ = Config.Mon.Atsusa },
			{ x = -172.5, z = 65, sizeX = 95, sizeZ = Config.Mon.Atsusa },
		})
		-- 並びを渡さなければ、今までどおり区画の端から端まで。z の違う門は、並びを渡しても同じ
		expect({ Mon.hashiOf(naka, 800) }).toEqual({ -400, 400 })
		expect(Mon.kabeOf(betsu, 800, narabi)).toEqual(Mon.kabeOf(betsu, 800))
		expect(Mon.kabeOf(MON1, 800, { MON1 })).toEqual(Mon.kabeOf(MON1, 800))
	end
)

test(
	"Mon: 門の線は同じ z の門をまとめて北から並べ、線の中は西から。区画の端に届くのは、線のいちばん西といちばん東の門だけ（#240）",
	function()
		local nishi: Mon.Ichi = { id = "Nishi", x = -240, z = 65, haba = 40, kyotenA = "A1", kyotenB = "B1" }
		local naka: Mon.Ichi = { id = "Naka", x = 0, z = 65, haba = 60, kyotenA = "A2", kyotenB = "B2" }
		local higashi: Mon.Ichi = { id = "Higashi", x = 260, z = 65, haba = 40, kyotenA = "A3", kyotenB = "B3" }
		local betsu: Mon.Ichi = { id = "Betsu", x = 100, z = -155, haba = 40, kyotenA = "B2", kyotenB = "C" }
		-- 並びの順によらない
		for _, narabi in { { nishi, naka, higashi, betsu }, { higashi, betsu, naka, nishi } } do
			local sen = Mon.senOf(narabi)
			expect(#sen).toBe(2)
			expect(sen[1].z).toBe(-155)
			expect(sen[1].mon).toEqual({ betsu })
			expect(sen[2].z).toBe(65)
			expect(sen[2].mon).toEqual({ nishi, naka, higashi })
			expect({ Mon.hashiKa(nishi, 800, narabi) }).toEqual({ true, false })
			expect({ Mon.hashiKa(naka, 800, narabi) }).toEqual({ false, false })
			expect({ Mon.hashiKa(higashi, 800, narabi) }).toEqual({ false, true })
			expect({ Mon.hashiKa(betsu, 800, narabi) }).toEqual({ true, true })
		end
		-- 並びを渡さなければ、門が 1 つの線と同じ
		expect({ Mon.hashiKa(naka, 800) }).toEqual({ true, true })
		expect(Mon.senOf({})).toEqual({})
		-- 伊賀2 は、三の門の壁にだけ門が 2 つ並ぶ（西の抜け道の門。#334）。ほかの線は門が 1 つで、両端に届く
		local iga2 = (
				(Haichi.get("Iga2Shin") :: Haichi.Haichi).shikenMejirushi :: Haichi.ShikenMejirushi
			).mon :: { Haichi.MonIchi }
		expect(#Mon.senOf(iga2)).toBe(#iga2 - 1)
		for _, mon in iga2 do
			local hashi = if mon.id == "NukeMon"
				then { true, false }
				elseif mon.id == "Mon3" then { false, true }
				else { true, true }
			expect({ Mon.hashiKa(mon, 800, iga2) }).toEqual(hashi)
		end
		-- 伊賀3 は門 5 つで線 3 本（本丸門・二の丸門・外の門 3 つ）
		local iga3 = (
				(Haichi.get("Iga3") :: Haichi.Haichi).shikenMejirushi :: Haichi.ShikenMejirushi
			).mon :: { Haichi.MonIchi }
		local sen3 = Mon.senOf(iga3)
		expect(#iga3).toBe(5)
		expect(#sen3).toBe(3)
		local ids = {}
		for _, mon in sen3[3].mon do
			table.insert(ids, mon.id)
		end
		expect(ids).toEqual({ "KarameteMon", "OteMon", "SuiMon" })
	end
)

test("Mon: 扉は口と同じ幅で、壁と同じ厚み", function()
	expect(Mon.tobiraOf(MON1)).toEqual({ x = 0, z = 440, sizeX = 40, sizeZ = Config.Mon.Atsusa })
end)

test(
	"Mon: 門の線と扉の中は kyotenA の側、扉の内側の面に付いて立つ人は kyotenB の側",
	function()
		local settei = Config.Mon
		expect(Mon.gawaOf(MON1, 1, 540)).toBe("A")
		expect(Mon.gawaOf(MON1, 1, 440)).toBe("A")
		expect(Mon.gawaOf(MON1, 1, 440 - settei.Atsusa / 2)).toBe("A")
		-- 体の中心は扉の面から約 1
		expect(Mon.gawaOf(MON1, 1, 440 - settei.Atsusa / 2 - 1)).toBe("B")
		expect(Mon.gawaOf(MON1, 1, 350)).toBe("B")
		-- 向きが逆の門
		expect(Mon.gawaOf(MON1, -1, 350)).toBe("A")
		expect(Mon.gawaOf(MON1, -1, 540)).toBe("B")
	end
)

test("Mon: 移す先は kyotenB の側の口の内側で、出撃の順番ごとに重ならない", function()
	local settei = Config.Mon
	local mita: { [string]: boolean } = {}
	for bango = 1, Config.Party.MaxMembers do
		for _, muki in { 1, -1 } do
			local x, z = Mon.utsusuSakiOf(MON1, muki, bango)
			-- 移した先でもう一度移さない
			expect(Mon.gawaOf(MON1, muki, z)).toBe("B")
			expect(math.abs(z - MON1.z)).toBe(settei.UtsusuKyori)
			expect(math.abs(x - MON1.x) <= MON1.haba / 2 - settei.UtsusuFuchi).toBe(true)
			if muki == 1 then
				expect(mita[tostring(x)]).toBe(nil)
				mita[tostring(x)] = true
			end
		end
	end
	local x1, z1 = Mon.utsusuSakiOf(MON1, 1, 1)
	expect(x1).toBe(0)
	expect(z1).toBe(440 - settei.UtsusuKyori)
	-- 口が狭ければ、口の内側に収める
	local semai: Mon.Ichi = { id = "M", x = 10, z = 0, haba = 10, kyotenA = "A", kyotenB = "B" }
	local x4 = Mon.utsusuSakiOf(semai, 1, 4)
	expect(math.abs(x4 - 10) <= 1).toBe(true)
end)

test(
	"Mon: 配置の門は、両端の拠点が門の線を挟み、移す先が kyotenB の側の口の内側",
	function()
		local kazu = 0
		for stageId, haichi in Haichi.definitions do
			local mejirushi = haichi.shikenMejirushi
			local mon = if mejirushi then mejirushi.mon else nil
			if not mejirushi or not mon then
				continue
			end
			local ids: { [string]: boolean } = {}
			for _, ichi in mon do
				kazu += 1
				expect(ids[ichi.id]).toBe(nil)
				ids[ichi.id] = true
				local a, b = mejirushi.kyoten[ichi.kyotenA], mejirushi.kyoten[ichi.kyotenB]
				if not a or not b then
					error(`{stageId} の門 {ichi.id} の両端の拠点が配置に無い`)
				end
				local muki = Mon.mukiOf(ichi, mejirushi.kyoten)
				expect(Mon.gawaOf(ichi, muki, a.z)).toBe("A")
				expect(Mon.gawaOf(ichi, muki, b.z)).toBe("B")
				-- 口は区画の中にあり、壁は 2 枚
				expect(#Mon.kabeOf(ichi, mejirushi.kukakuSizeX)).toBe(2)
				expect(math.abs(ichi.z) < mejirushi.kukakuSizeZ / 2).toBe(true)
				for bango = 1, Config.Party.MaxMembers do
					local _, z = Mon.utsusuSakiOf(ichi, muki, bango)
					expect(Mon.gawaOf(ichi, muki, z)).toBe("B")
				end
			end
		end
		expect(kazu >= 4).toBe(true)
	end
)

-- 浮動小数の回転の誤差の許し
local EPS = 1e-6

-- 配置のある全部のステージの門（ステージ ID・門・向き）
local function subeteNoMon(): { { stageId: string, ichi: Haichi.MonIchi, muki: number } }
	local result = {}
	for stageId, haichi in Haichi.definitions do
		local mejirushi = haichi.shikenMejirushi
		for _, ichi in if mejirushi then mejirushi.mon or {} else {} do
			table.insert(result, { stageId = stageId, ichi = ichi, muki = Mon.mukiOf(ichi, mejirushi.kyoten) })
		end
	end
	return result
end

test(
	"Mon: 見た目の種類は配置の欄 mitame で、省くと門扉。門扉にしない門は Ita（#371）",
	function()
		local monpi = Config.Mon.Monpi
		expect(monpi.Kitei).toBe("Monpi")
		expect(Mon.MITAME[monpi.Kitei]).toBe(true)
		expect(Mon.mitameOf(MON1)).toBe("Monpi")
		expect(Mon.monpiKa(MON1)).toBe(true)
		local ita = table.clone(MON1)
		ita.mitame = "Ita"
		expect(Mon.mitameOf(ita)).toBe("Ita")
		expect(Mon.monpiKa(ita)).toBe(false)
		expect(Mon.monpiNameOf("OteMon")).toBe("OteMonMonpi")
		-- どの配置の門も、表にある種類。門扉にしない門は欄に書いた門だけ（伊賀4 の結界の門と岩戸）
		local itaNoMon: { string } = {}
		local kazu: { [string]: number } = {}
		for _, item in subeteNoMon() do
			local mitame = Mon.mitameOf(item.ichi)
			expect(Mon.MITAME[mitame]).toBe(true)
			expect(item.ichi.mitame == nil or item.ichi.mitame ~= monpi.Kitei).toBe(true)
			if mitame == "Ita" then
				table.insert(itaNoMon, `{item.stageId}.{item.ichi.id}`)
			else
				kazu[item.stageId] = (kazu[item.stageId] or 0) + 1
			end
		end
		expect(itaNoMon).toEqual({ "Iga4.KekkaiMon", "Iga4.IwatoMon" })
		expect(kazu.Iga2Shin).toBe(7)
		expect(kazu.Iga3).toBe(5)
		expect(kazu.Iga4).toBe(3)
	end
)

test(
	"Mon: 門扉の部品は門 1 つ 30 以下で、閉じた姿は口の幅と扉の高さの中。扉板は当たりの扉と同じ箱（#371）",
	function()
		local settei = Config.Mon
		local monpi = settei.Monpi
		local kazu = 0
		for _, item in subeteNoMon() do
			local ichi, muki = item.ichi, item.muki
			local katachi = Mon.monpiOf(ichi, muki)
			expect(#katachi.ha).toBe(2)
			expect(#katachi.buhin <= 30).toBe(true)
			local shurui: { [string]: number } = {}
			local tobira = Mon.tobiraOf(ichi)
			for _, buhin in katachi.buhin do
				shurui[buhin.shurui] = (shurui[buhin.shurui] or 0) + 1
				-- 口の幅の中、地面の下の沈みから扉の上の端までの中
				expect(buhin.x - buhin.sizeX / 2 >= ichi.x - ichi.haba / 2 - EPS).toBe(true)
				expect(buhin.x + buhin.sizeX / 2 <= ichi.x + ichi.haba / 2 + EPS).toBe(true)
				expect(buhin.y - buhin.sizeY / 2 >= -settei.Shizumi - EPS).toBe(true)
				expect(buhin.y + buhin.sizeY / 2 <= settei.Takasa + EPS).toBe(true)
				expect(buhin.sizeX > 0 and buhin.sizeY > 0 and buhin.sizeZ > 0).toBe(true)
				-- 西の扉の部品は口の西半分、東の扉の部品は東半分
				if buhin.ha == 1 then
					expect(buhin.x + buhin.sizeX / 2 <= ichi.x + EPS).toBe(true)
				elseif buhin.ha == 2 then
					expect(buhin.x - buhin.sizeX / 2 >= ichi.x - EPS).toBe(true)
				end
				local kita, minami = buhin.z - buhin.sizeZ / 2, buhin.z + buhin.sizeZ / 2
				local tKita, tMinami = tobira.z - tobira.sizeZ / 2, tobira.z + tobira.sizeZ / 2
				if buhin.shurui == "Ita" then
					-- 扉板は、当たりの扉の半分と同じ箱（閉じている間は当たりの扉が板に見え、開くと扉板に替わる）
					expect(math.abs(kita - tKita) < EPS and math.abs(minami - tMinami) < EPS).toBe(true)
					expect(math.abs(buhin.sizeX - ichi.haba / 2) < EPS).toBe(true)
					expect(math.abs(buhin.y - buhin.sizeY / 2 + settei.Shizumi) < EPS).toBe(true)
				elseif buhin.shurui == "Kannuki" then
					-- 閂は扉に付かず、B の側の面から出る
					expect(buhin.ha).toBe(0)
					local uchi = if muki > 0 then minami else kita
					local bMen = if muki > 0 then tKita else tMinami
					expect(math.abs(uchi - bMen) < EPS).toBe(true)
					expect(math.abs(buhin.x - ichi.x) < EPS).toBe(true)
				else
					-- 飾りは扉の両面から出る（面と重なってちらつかない）
					expect(kita < tKita - EPS and minami > tMinami + EPS).toBe(true)
				end
			end
			expect(shurui).toEqual({
				Ita = 2,
				Tetsu = 2 * #monpi.TetsuTakasa,
				Obi = 2,
				Byo = 2 * #monpi.TetsuTakasa * monpi.ByoKazu,
				Awase = 1,
				Kannuki = 1,
			})
			kazu += 1
		end
		expect(kazu >= 16).toBe(true)
		-- 赤い帯は、プレイヤーの体（高さ約 5）より上。閂は扉の高さの中
		expect(monpi.ObiTakasa - monpi.ObiHaba / 2 > 6).toBe(true)
		expect(monpi.KannukiNagasa > 0 and monpi.KannukiNagasa < 1).toBe(true)
		expect(monpi.ByoDeppari > monpi.Deppari).toBe(true)
	end
)

test(
	"Mon: 開いた門扉は B の側へ回り、口の端の内側に沿う（通り道は扉の厚みの分だけ狭まる。#371）",
	function()
		local settei = Config.Mon
		local monpi = settei.Monpi
		expect(monpi.AkuKakudo).toBe(90)
		expect(monpi.AkuByo > 0).toBe(true)
		local itaMon: Mon.Ichi = { id = "M", x = 30, z = -100, haba = 60, kyotenA = "A", kyotenB = "B" }
		local list: { { ichi: Mon.Ichi, muki: number } } = { { ichi = itaMon, muki = 1 }, { ichi = itaMon, muki = -1 } }
		for _, item in subeteNoMon() do
			table.insert(list, { ichi = item.ichi, muki = item.muki })
		end
		for _, item in list do
			local ichi, muki = item.ichi, item.muki
			local katachi = Mon.monpiOf(ichi, muki)
			local nishiHashi, higashiHashi = ichi.x - ichi.haba / 2, ichi.x + ichi.haba / 2
			-- 2 枚は逆の向きに回り、蝶番は口の両端
			expect(katachi.ha[1].kakudo).toBe(-katachi.ha[2].kakudo)
			expect(katachi.ha[1].jikuX).toBe(nishiHashi)
			expect(katachi.ha[2].jikuX).toBe(higashiHashi)
			for _, buhin in katachi.buhin do
				if buhin.ha == 0 then
					continue
				end
				-- 閉じた姿は回さない
				local n0, h0, k0, m0 = Mon.monpiKakomiOf(katachi, buhin, 0)
				expect(math.abs(n0 - (buhin.x - buhin.sizeX / 2)) < EPS).toBe(true)
				expect(math.abs(h0 - (buhin.x + buhin.sizeX / 2)) < EPS).toBe(true)
				expect(math.abs(k0 - (buhin.z - buhin.sizeZ / 2)) < EPS).toBe(true)
				expect(math.abs(m0 - (buhin.z + buhin.sizeZ / 2)) < EPS).toBe(true)
				local nishi, higashi, kita, minami = Mon.monpiKakomiOf(katachi, buhin, 1)
				-- 口の端の内側に沿う（扉の厚みの分だけ口に入り、外へは外の面の乳鋲の分しか出ない。袖の石垣に埋まらない）
				local deru = math.max(monpi.ByoDeppari, monpi.Deppari)
				local atsumi = deru + settei.Atsusa
				if buhin.ha == 1 then
					expect(higashi <= nishiHashi + atsumi + EPS).toBe(true)
					expect(nishi >= nishiHashi - monpi.ByoDeppari - EPS).toBe(true)
				else
					expect(nishi >= higashiHashi - atsumi - EPS).toBe(true)
					expect(higashi <= higashiHashi + monpi.ByoDeppari + EPS).toBe(true)
				end
				-- 開いた扉は B の側（A の側へは蝶番の厚みより出ない）
				local aGawa = if muki > 0 then minami else -kita
				expect(aGawa <= ichi.z * muki + settei.Atsusa / 2 + monpi.ByoDeppari + EPS).toBe(true)
				if buhin.shurui == "Ita" then
					local bGawa = if muki > 0 then kita else -minami
					expect(math.abs(bGawa - (ichi.z * muki - settei.Atsusa / 2 - ichi.haba / 2)) < EPS).toBe(true)
				end
			end
		end
	end
)
