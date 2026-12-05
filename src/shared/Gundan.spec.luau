--!strict
local Config = require("./Config")
local Gun = require("./Gun")
local Gundan = require("./Gundan")
local Haichi = require("./Haichi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整しても変わらないよう、テストでは決まった値を使う
local PARAMS: Gundan.Params = {
	YobiheiRate = 2,
	KyotenHojuMugen = false,
	SaihenInterval = 5,
	SaihenHeisu = 5,
	SaikiDelay = 45,
	SaikiSonmo = 10,
	SaikiHealth = 0.5,
	ChudanKikenTime = 10,
	IdoKyori = 2,
	SeiatsuSaisetsuzoku = { Enabled = false },
}

-- 軍ごとの ID の頭（味方軍は M、敵軍は T）
local function prefixOf(gun: Gun.Gun): string
	return if gun == "Mikatagun" then "M" else "T"
end

-- 両軍に、上忍の軍団（部隊 30・予備兵 60）、首領の軍団（本陣の守備 40・予備兵 80）、
-- 守備の軍団（部隊なし・予備兵 90）を1つずつ置いた帳簿。上忍の軍団の ID と率いる部隊の ID は同じ（配置の部隊 ID）
local function newState(): Gundan.State
	local state = Gundan.new()
	for _, gun in Gun.list do
		local p = prefixOf(gun)
		assert(Gundan.add(state, {
			id = `{p}Jonin`,
			gun = gun,
			kind = "Jonin",
			jonin = `{p}JoninChara`,
			saihenMax = 30,
			heisu = { [`{p}Jonin`] = 30 },
			butai = `{p}Jonin`,
			yobihei = 60,
		}))
		assert(Gundan.add(state, {
			id = `{p}Shuryo`,
			gun = gun,
			kind = "Shuryo",
			jonin = `{p}ShuryoChara`,
			kyoten = `{p}Honjin`,
			saihenMax = 40,
			heisu = { [`{p}Shuryo`] = 40 },
			yobihei = 80,
		}))
		assert(Gundan.add(state, {
			id = `Shubi{p}Kyoten`,
			gun = gun,
			kind = "Shubi",
			kyoten = `{p}Kyoten`,
			saihenMax = 30,
			yobihei = 90,
		}))
	end
	return state
end

local function getOf(state: Gundan.State, id: string): Gundan.Gundan
	return Gundan.get(state, id) :: Gundan.Gundan
end

-- 両軍の総兵力
local function totalsOf(state: Gundan.State): { number }
	return { Gundan.soheiryokuOf(state, "Mikatagun"), Gundan.soheiryokuOf(state, "Tekigun") }
end

local function expectKensaOk(state: Gundan.State, actual: { [string]: number }?)
	local problems = Gundan.kensa(state, actual)
	if #problems > 0 then
		error(table.concat(problems, "、"), 2)
	end
end

-- 定義と合計

test("残兵力は現在兵と予備兵の合計で、現在兵は軍団の部隊の兵数の合計", function()
	local state = Gundan.new()
	local gundan = assert(Gundan.add(state, {
		id = "Kumi",
		gun = "Tekigun",
		kind = "Jonin",
		jonin = "Chara",
		saihenMax = 30,
		heisu = { Kumi = 25, Fukuhei1 = 12 },
		butai = "Kumi",
		yobihei = 40,
	}))
	expect(Gundan.genzaiheiOf(gundan)).toBe(37)
	expect(gundan.yobihei).toBe(40)
	expect(Gundan.zanheiryokuOf(gundan)).toBe(77)
	expect(gundan.shoki).toBe(77)
	expect(Gundan.sonmoOf(gundan)).toBe(0)
end)

test(
	"総兵力は軍の全軍団の残兵力の合計で、差は味方軍 − 敵軍（多い側の符号、同じなら 0）",
	function()
		local state = newState()
		expect(totalsOf(state)).toEqual({ 300, 300 })
		expect(Gundan.saOf(state)).toBe(0)
		expect(Gundan.saText(Gundan.saOf(state))).toBe("0")
		Gundan.sonmo(state, "TJonin", 12)
		expect(totalsOf(state)).toEqual({ 300, 288 })
		expect(Gundan.saOf(state)).toBe(12)
		expect(Gundan.saText(Gundan.saOf(state))).toBe("+12")
		Gundan.sonmo(state, "MShuryo", 20)
		expect(Gundan.saOf(state)).toBe(-8)
		expect(Gundan.saText(Gundan.saOf(state))).toBe("-8")
		for _, gun in Gun.list do
			local sum = 0
			for _, gundan in Gundan.list(state) do
				if gundan.gun == gun then
					sum += Gundan.zanheiryokuOf(gundan)
				end
			end
			expect(Gundan.soheiryokuOf(state, gun)).toBe(sum)
		end
	end
)

test("差の文は正に +、負に - を付け、同じなら 0（端数は 0 の側へ切り捨てる）", function()
	expect(Gundan.saText(1)).toBe("+1")
	expect(Gundan.saText(250)).toBe("+250")
	expect(Gundan.saText(-1)).toBe("-1")
	expect(Gundan.saText(-1234)).toBe("-1234")
	expect(Gundan.saText(0)).toBe("0")
	expect(Gundan.saText(0.6)).toBe("0")
	expect(Gundan.saText(-0.6)).toBe("0")
end)

test("軍団の ID・部隊は重ねて足さない（どの部隊も1つの軍団にだけ属する）", function()
	local state = newState()
	local again, problem = Gundan.add(state, {
		id = "MJonin",
		gun = "Mikatagun",
		kind = "Jonin",
		saihenMax = 30,
		yobihei = 0,
	})
	expect(again).toBe(nil)
	expect(problem ~= nil).toBe(true)
	-- 上忍が拠点に来ても、その拠点の守備の部隊を上忍の軍団に数えない
	expect(Gundan.addButai(state, "ShubiTKyoten", "ShubiTKyoten1", 30)).toBe(30)
	local double, doubleProblem = Gundan.add(state, {
		id = "Hoka",
		gun = "Tekigun",
		kind = "Jonin",
		saihenMax = 30,
		heisu = { ShubiTKyoten1 = 30 },
		yobihei = 0,
	})
	expect(double).toBe(nil)
	expect(doubleProblem ~= nil).toBe(true)
	expect(Gundan.addButai(state, "TJonin", "ShubiTKyoten1", 10)).toBe(0)
	expect((Gundan.ofButai(state, "ShubiTKyoten1") :: Gundan.Gundan).id).toBe("ShubiTKyoten")
	expect(getOf(state, "TJonin").yobihei).toBe(60)
	expectKensaOk(state)
end)

-- 所属（配置から作る開始時の帳簿）

test(
	"伊賀1の開始時の帳簿: 上忍の部隊は上忍の軍団、上忍のいない守備は拠点の守備の軍団、本陣は首領の軍団、"
		.. "守備の部隊が始まらない拠点にも部隊の無い守備の軍団",
	function()
		local state, problems = Gundan.forStage("Iga1")
		expect(problems).toEqual({})
		assert(state, "伊賀1の帳簿が作れない")
		-- 全軍団を数える総兵力を確かめる（拠点の兵を切り離す間は上忍の軍団だけ。下の「切り離した帳簿の総兵力」）
		state.kyotenMugen = false
		local rows = {}
		for _, gundan in Gundan.list(state) do
			rows[gundan.id] = { gundan.gun, gundan.kind, gundan.jonin or "-", gundan.kyoten or "-" }
		end
		expect(rows).toEqual({
			Mikata1 = { "Mikatagun", "Jonin", "ShikenJonin3", "-" },
			Mikata2 = { "Mikatagun", "Shuryo", "Hayate", "IgaHonjin" },
			Mikata3 = { "Mikatagun", "Jonin", "ShikenJonin6", "-" },
			Teki1 = { "Tekigun", "Jonin", "Aun", "-" },
			Teki2 = { "Tekigun", "Jonin", "Karma", "-" },
			Teki3 = { "Tekigun", "Shuryo", "Atoza", "FumaHonjin" },
			Teki4 = { "Tekigun", "Shubi", "-", "Gakeshita" },
			Teki5 = { "Tekigun", "Shubi", "-", "Kawakami" },
			Teki6 = { "Tekigun", "Jonin", "ShikenJonin4", "-" },
			Teki7 = { "Tekigun", "Shubi", "-", "Gakeue" },
			Teki8 = { "Tekigun", "Shubi", "-", "Chufuku" },
			Teki9 = { "Tekigun", "Shubi", "-", "Suigen" },
			ShubiMonzen = { "Mikatagun", "Shubi", "-", "Monzen" },
			ShubiChikurin = { "Mikatagun", "Shubi", "-", "Chikurin" },
			ShubiKawabe = { "Mikatagun", "Shubi", "-", "Kawabe" },
			ShubiFumoto = { "Tekigun", "Shubi", "-", "Fumoto" },
		})
		-- 配置の部隊は開始時の兵数（Haichi.heisuOf。ステージと軍の倍率を掛けた数）が現在兵、予備兵はその倍率。
		-- 部隊の無い守備の軍団は守備の上限 × (1 + 倍率) に、ステージと軍の倍率を掛けた数
		local rate = Config.Gundan.YobiheiRate
		local expected = { Mikatagun = 0, Tekigun = 0 }
		for butaiId in Config.Butai.Heisu.Iga1 do
			local gundan = getOf(state, butaiId)
			local value = Haichi.heisuOf("Iga1", butaiId) :: number
			expect(Gundan.genzaiheiOf(gundan)).toBe(value)
			expect(gundan.yobihei).toBe(math.floor(value * rate))
			expected[gundan.gun] += value + math.floor(value * rate)
		end
		for _, id in { "ShubiMonzen", "ShubiChikurin", "ShubiKawabe", "ShubiFumoto" } do
			local gundan = getOf(state, id)
			expect(Gundan.genzaiheiOf(gundan)).toBe(0)
			expect(gundan.yobihei).toBe(
				Haichi.shokiHeiryokuOf("Iga1", gundan.gun, math.floor(Config.Kyoten.Shubi.Kyoten * (1 + rate)))
			)
			expected[gundan.gun] += gundan.yobihei
		end
		expect(totalsOf(state)).toEqual({ expected.Mikatagun, expected.Tekigun })
		expect(Gundan.saOf(state)).toBe(expected.Mikatagun - expected.Tekigun)
		-- 伏兵の出所は、上忍ならその上忍の軍団、プレイヤー（キャラクター ID を渡さない）なら味方軍の首領の軍団
		expect((Gundan.fukuheiGundanOf(state, "Tekigun", "Aun") :: Gundan.Gundan).id).toBe("Teki1")
		expect((Gundan.fukuheiGundanOf(state, "Tekigun", "Atoza") :: Gundan.Gundan).id).toBe("Teki3")
		expect(Gundan.fukuheiGundanOf(state, "Mikatagun", "Jin")).toBe(nil)
		expect((Gundan.fukuheiGundanOf(state, "Mikatagun", nil) :: Gundan.Gundan).id).toBe("Mikata2")
		expectKensaOk(state)
	end
)

-- 開始時の帳簿の行（軍・種類・軍団長・守る拠点・現在兵・予備兵）
local function rowsOf(state: Gundan.State): { [string]: { any } }
	local rows = {}
	for _, gundan in Gundan.list(state) do
		rows[gundan.id] = {
			gundan.gun,
			gundan.kind,
			gundan.jonin or "-",
			gundan.kyoten or "-",
			Gundan.genzaiheiOf(gundan),
			gundan.yobihei,
		}
	end
	return rows
end

-- 軍ごとの開始時の配置兵（現在兵）と予備兵の合計
local function uchiwakeOf(state: Gundan.State): { [string]: { haichi: number, yobihei: number } }
	local result = { Mikatagun = { haichi = 0, yobihei = 0 }, Tekigun = { haichi = 0, yobihei = 0 } }
	for _, gundan in Gundan.list(state) do
		result[gundan.gun].haichi += Gundan.genzaiheiOf(gundan)
		result[gundan.gun].yobihei += gundan.yobihei
	end
	return result
end

test(
	"伊賀1の開始時の帳簿（#117 の PM判断 2026-11-04 09:02）: 敵軍は配置 519・予備 1173 の 1692（将の部隊 Teki1・2・6 は 68・136、"
		.. "首領の配下 Teki3 は 90・180、将のいない守備 Teki4・5・7・8・9 は 45・90、峠のふもとの部隊の無い守備は 0・135）で、味方軍は"
		.. "配置 120・予備 510 の 630（将の部隊 36・72、首領の配下 48・96、部隊の無い守備は 0・90）",
	function()
		local state, problems = Gundan.forStage("Iga1", PARAMS)
		expect(problems).toEqual({})
		assert(state, "伊賀1の帳簿が作れない")
		expect(rowsOf(state)).toEqual({
			Mikata1 = { "Mikatagun", "Jonin", "ShikenJonin3", "-", 36, 72 },
			Mikata2 = { "Mikatagun", "Shuryo", "Hayate", "IgaHonjin", 48, 96 },
			Mikata3 = { "Mikatagun", "Jonin", "ShikenJonin6", "-", 36, 72 },
			Teki1 = { "Tekigun", "Jonin", "Aun", "-", 68, 136 },
			Teki2 = { "Tekigun", "Jonin", "Karma", "-", 68, 136 },
			Teki3 = { "Tekigun", "Shuryo", "Atoza", "FumaHonjin", 90, 180 },
			Teki4 = { "Tekigun", "Shubi", "-", "Gakeshita", 45, 90 },
			Teki5 = { "Tekigun", "Shubi", "-", "Kawakami", 45, 90 },
			Teki6 = { "Tekigun", "Jonin", "ShikenJonin4", "-", 68, 136 },
			Teki7 = { "Tekigun", "Shubi", "-", "Gakeue", 45, 90 },
			Teki8 = { "Tekigun", "Shubi", "-", "Chufuku", 45, 90 },
			Teki9 = { "Tekigun", "Shubi", "-", "Suigen", 45, 90 },
			ShubiMonzen = { "Mikatagun", "Shubi", "-", "Monzen", 0, 90 },
			ShubiChikurin = { "Mikatagun", "Shubi", "-", "Chikurin", 0, 90 },
			ShubiKawabe = { "Mikatagun", "Shubi", "-", "Kawabe", 0, 90 },
			ShubiFumoto = { "Tekigun", "Shubi", "-", "Fumoto", 0, 135 },
		})
		expect(uchiwakeOf(state)).toEqual({
			Mikatagun = { haichi = 120, yobihei = 510 },
			Tekigun = { haichi = 519, yobihei = 1173 },
		})
		expect(totalsOf(state)).toEqual({ 630, 1692 })
		expect(Gundan.shokiOf(state, "Mikatagun")).toBe(630)
		expect(Gundan.shokiOf(state, "Tekigun")).toBe(1692)
		expect(Gundan.saText(Gundan.saOf(state))).toBe("-1062")
		-- 倍率を掛ける前（同じ構成の伊賀1・軍団の帳簿）の敵軍は 1125 で、将の部隊の 67.5 を 68 に丸めた分だけ 1.5 倍より多い。味方軍は同じ
		local mae = Gundan.forStage("Iga1Gundan", PARAMS) :: Gundan.State
		expect(Gundan.soheiryokuOf(mae, "Tekigun")).toBe(1125)
		expect(rowsOf(state).Mikata1).toEqual(rowsOf(mae).Mikata1)
		expect(rowsOf(state).Mikata2).toEqual(rowsOf(mae).Mikata2)
		-- 上忍の軍団の定員（増援が目指す数）は新しい開始時の兵数。部隊の無い守備の軍団は守備の上限のまま
		expect(getOf(state, "Teki1").saihenMax).toBe(68)
		expect(getOf(state, "Teki2").saihenMax).toBe(68)
		expect(getOf(state, "Mikata1").saihenMax).toBe(36)
		expect(getOf(state, "ShubiFumoto").saihenMax).toBe(Config.Kyoten.Shubi.Kyoten)
		-- 配置（戦場の部隊の兵数。ButaiService も Haichi.heisuOf で作る）と帳簿が合う
		local actual: { [string]: number } = {}
		for butaiId in Config.Butai.Heisu.Iga1 do
			actual[butaiId] = Haichi.heisuOf("Iga1", butaiId) :: number
		end
		expectKensaOk(state, actual)
	end
)

test(
	"伊賀1・敗北確認の開始時の帳簿: 試験の上忍4・5の部隊はそれぞれの上忍の軍団で、上忍の出た崖下と川上には部隊の無い守備の軍団を作る",
	function()
		local state, problems = Gundan.forStage("Iga1Haiboku", PARAMS)
		expect(problems).toEqual({})
		assert(state, "伊賀1・敗北確認の帳簿が作れない")
		expect(rowsOf(state)).toEqual({
			Mikata1 = { "Mikatagun", "Jonin", "ShikenJonin3", "-", 30, 60 },
			Mikata2 = { "Mikatagun", "Shuryo", "Hayate", "IgaHonjin", 40, 80 },
			Teki1 = { "Tekigun", "Jonin", "ShikenJonin1", "-", 30, 60 },
			Teki2 = { "Tekigun", "Jonin", "ShikenJonin2", "-", 30, 60 },
			Teki3 = { "Tekigun", "Shuryo", "ShikenShuryo", "FumaHonjin", 40, 80 },
			Teki4 = { "Tekigun", "Jonin", "ShikenJonin4", "-", 30, 60 },
			Teki5 = { "Tekigun", "Jonin", "ShikenJonin5", "-", 30, 60 },
			ShubiMonzen = { "Mikatagun", "Shubi", "-", "Monzen", 0, 90 },
			ShubiChikurin = { "Mikatagun", "Shubi", "-", "Chikurin", 0, 90 },
			ShubiKawabe = { "Mikatagun", "Shubi", "-", "Kawabe", 0, 90 },
			ShubiFumoto = { "Tekigun", "Shubi", "-", "Fumoto", 0, 90 },
			ShubiGakeshita = { "Tekigun", "Shubi", "-", "Gakeshita", 0, 90 },
			ShubiKawakami = { "Tekigun", "Shubi", "-", "Kawakami", 0, 90 },
			ShubiGakeue = { "Tekigun", "Shubi", "-", "Gakeue", 0, 90 },
			ShubiChufuku = { "Tekigun", "Shubi", "-", "Chufuku", 0, 90 },
			ShubiSuigen = { "Tekigun", "Shubi", "-", "Suigen", 0, 90 },
		})
		-- 敵軍は上忍4人の軍団と首領の軍団と守備の軍団6つ。味方軍は将2人だけの前の構成（通常の伊賀1の #117 の増量を受けない）
		expect(totalsOf(state)).toEqual({ 480, 1020 })
		-- 首領の伏兵は首領の軍団から、試験の上忍4・5の軍団はそれぞれの上忍が率いる
		expect((Gundan.fukuheiGundanOf(state, "Tekigun", "ShikenShuryo") :: Gundan.Gundan).id).toBe("Teki3")
		expect((Gundan.ofJonin(state, "ShikenJonin4") :: Gundan.Gundan).butai).toBe("Teki4")
		expect((Gundan.ofJonin(state, "ShikenJonin5") :: Gundan.Gundan).butai).toBe("Teki5")
		-- 崖下と川上の守備は、上忍の軍団でなく拠点の守備の軍団から作る（上忍の予備兵を拠点の守備に流用しない）
		expect((Gundan.shubiOf(state, "Gakeshita", "Tekigun") :: Gundan.Gundan).id).toBe("ShubiGakeshita")
		expect((Gundan.shubiOf(state, "Kawakami", "Tekigun") :: Gundan.Gundan).id).toBe("ShubiKawakami")
		expectKensaOk(state)
	end
)

test(
	"試験用ステージの開始時の帳簿: 拠点5つのどれにも開始時の軍の守備の軍団があり、東の防衛の上忍の部隊は上忍の軍団",
	function()
		local state, problems = Gundan.forStage("Test", PARAMS)
		expect(problems).toEqual({})
		assert(state, "試験用ステージの帳簿が作れない")
		expect(rowsOf(state)).toEqual({
			Mikata1 = { "Mikatagun", "Jonin", "ShikenJonin3", "-", 30, 60 },
			Mikata2 = { "Mikatagun", "Shuryo", "Hayate", "MikataHonjin", 40, 80 },
			Teki1 = { "Tekigun", "Jonin", "ShikenJonin1", "-", 30, 60 },
			Teki2 = { "Tekigun", "Jonin", "ShikenJonin2", "-", 30, 60 },
			Teki3 = { "Tekigun", "Shuryo", "ShikenShuryo", "TekiHonjin", 40, 80 },
			ShubiNishi = { "Mikatagun", "Shubi", "-", "Nishi", 0, 90 },
			ShubiChuo = { "Tekigun", "Shubi", "-", "Chuo", 0, 90 },
			ShubiHigashi = { "Tekigun", "Shubi", "-", "Higashi", 0, 90 },
		})
		expect(totalsOf(state)).toEqual({ 300, 480 })
		expect(Gundan.saText(Gundan.saOf(state))).toBe("-180")
		-- 首領の伏兵は首領の軍団から、プレイヤーの伏兵は味方軍の首領の軍団から
		expect((Gundan.fukuheiGundanOf(state, "Tekigun", "ShikenShuryo") :: Gundan.Gundan).id).toBe("Teki3")
		expect((Gundan.fukuheiGundanOf(state, "Mikatagun", nil) :: Gundan.Gundan).id).toBe("Mikata2")
		expectKensaOk(state)
	end
)

test(
	"配置のあるどのステージも、配置の部隊はどれも1つの軍団にだけ属し、どの拠点にも開始時の軍の守備の軍団があり、"
		.. "両軍の総兵力は全軍団の残兵力の合計",
	function()
		for stageId, haichi in Haichi.definitions do
			local state, problems = Gundan.forStage(stageId)
			expect(problems).toEqual({})
			assert(state, stageId)
			-- 全軍団を数える総兵力を確かめる（拠点の兵を切り離す間は上忍の軍団だけ。下の「切り離した帳簿の総兵力」）
			state.kyotenMugen = false
			for _, butai in haichi.butai do
				-- 段の効果で後から出す部隊（machi。#159）は、出るまで帳簿に無く、出たときに上忍の軍団として足す
				if butai.machi then
					expect(Gundan.ofButai(state, butai.id)).toBe(nil)
					local mae = Gundan.soheiryokuOf(state, butai.gun)
					expect(Gundan.dasuMachi(state, haichi, butai.id)).toBe(nil)
					expect(Gundan.soheiryokuOf(state, butai.gun) > mae).toBe(true)
					-- 2 度は足せない
					expect(Gundan.dasuMachi(state, haichi, butai.id) ~= nil).toBe(true)
				end
				local gundan = Gundan.ofButai(state, butai.id)
				assert(gundan, `{stageId} の部隊 {butai.id} が帳簿に無い`)
				expect(gundan.gun).toBe(butai.gun)
				if butai.jonin then
					expect(gundan.kind).toBe("Jonin")
					expect(gundan.jonin).toBe(butai.jonin)
					expect(gundan.butai).toBe(butai.id)
				else
					expect(gundan.kind ~= "Jonin").toBe(true)
					expect(gundan.kyoten).toBe(butai.kyoten)
				end
			end
			for _, kyoten in haichi.kyoten do
				local shubi = Gundan.shubiOf(state, kyoten.id, kyoten.gun)
				assert(shubi, `{stageId} の拠点 {kyoten.id} に守備の軍団が無い`)
				expect(shubi.kind).toBe(if kyoten.honjin then "Shuryo" else "Shubi")
			end
			local all = 0
			for _, gundan in Gundan.list(state) do
				all += Gundan.zanheiryokuOf(gundan)
				expect(gundan.jotai).toBe("Kenzai")
			end
			expect(Gundan.soheiryokuOf(state, "Mikatagun") + Gundan.soheiryokuOf(state, "Tekigun")).toBe(all)
			expectKensaOk(state)
		end
	end
)

test("配置の兵数が Config に無い部隊は帳簿に入れず、問題として返す", function()
	local haichi: Haichi.Haichi = {
		stageId = "GundanSpecNashi",
		kyoten = {
			{ id = "A", honjin = true, gun = "Mikatagun" },
			{ id = "B", honjin = true, gun = "Tekigun" },
		},
		tsunagari = { { kyotenA = "A", kyotenB = "B" } },
		butai = {
			{ id = "X", gun = "Tekigun", jonin = "Chara", hoshin = "Koryaku", kyoten = "B" },
		},
	}
	local state, problems = Gundan.fromHaichi(haichi, { Mikatagun = "Hayate" }, PARAMS)
	expect(#problems).toBe(1)
	expect(Gundan.ofButai(state, "X")).toBe(nil)
	-- 本陣には部隊の無い首領の軍団を作る（首領のいない軍は軍団長なし）
	local mikata = Gundan.shubiOf(state, "A", "Mikatagun") :: Gundan.Gundan
	expect(mikata.kind).toBe("Shuryo")
	expect(mikata.jonin).toBe("Hayate")
	expect(mikata.yobihei).toBe(Config.Kyoten.Shubi.Honjin * 3)
	expect((Gundan.shubiOf(state, "B", "Tekigun") :: Gundan.Gundan).jonin).toBe(nil)
end)

-- 補充・出し入れでは総兵力が変わらない

test(
	"補充は同じ軍団の予備兵から現在兵へ移すだけで、残兵力と総兵力は変わらない",
	function()
		local state = newState()
		Gundan.sonmo(state, "TShuryo", 10)
		local before = totalsOf(state)
		expect(Gundan.hoju(state, "TShuryo", 2)).toBe(2)
		local shuryo = getOf(state, "TShuryo")
		expect(shuryo.heisu.TShuryo).toBe(32)
		expect(shuryo.yobihei).toBe(78)
		expect(Gundan.zanheiryokuOf(shuryo)).toBe(110)
		expect(totalsOf(state)).toEqual(before)
		-- 補充で作る守備の部隊も、守備の軍団の予備兵から出す
		expect(Gundan.addButai(state, "ShubiTKyoten", "ShubiTKyoten1", 2)).toBe(2)
		expect(getOf(state, "ShubiTKyoten").yobihei).toBe(88)
		expect(totalsOf(state)).toEqual(before)
		expectKensaOk(state)
	end
)

test(
	"予備兵が足りなければある分だけ補充し、0 なら補充しない（部隊も作らない）",
	function()
		local state = newState()
		local shubi = getOf(state, "ShubiMKyoten")
		expect(Gundan.addButai(state, "ShubiMKyoten", "ShubiMKyoten1", 85)).toBe(85)
		expect(Gundan.hoju(state, "ShubiMKyoten1", 10)).toBe(5)
		expect(shubi.yobihei).toBe(0)
		expect(Gundan.hoju(state, "ShubiMKyoten1", 2)).toBe(0)
		expect(Gundan.addButai(state, "ShubiMKyoten", "ShubiMKyoten2", 2)).toBe(0)
		expect(Gundan.ofButai(state, "ShubiMKyoten2")).toBe(nil)
		expect(shubi.heisu.ShubiMKyoten1).toBe(90)
		-- 負の量や帳簿に無い部隊は動かさない
		expect(Gundan.hoju(state, "MJonin", -3)).toBe(0)
		expect(Gundan.hoju(state, "Nai", 3)).toBe(0)
		expectKensaOk(state)
	end
)

test(
	"別の軍団の予備兵は使わない（予備兵の無い軍団は、同じ軍のほかの軍団に予備兵があっても補充しない）",
	function()
		local state = newState()
		expect(Gundan.addButai(state, "ShubiMKyoten", "ShubiMKyoten1", 90)).toBe(90)
		local shuryoBefore = getOf(state, "MShuryo").yobihei
		local joninBefore = getOf(state, "MJonin").yobihei
		expect(Gundan.hoju(state, "ShubiMKyoten1", 2)).toBe(0)
		expect(getOf(state, "MShuryo").yobihei).toBe(shuryoBefore)
		expect(getOf(state, "MJonin").yobihei).toBe(joninBefore)
	end
)

test(
	"個体の出し入れでは帳簿を動かさず、倒れた分だけ1回減る（同じ兵数で何度同期しても二重に減らない）",
	function()
		local state = newState()
		local before = Gundan.soheiryokuOf(state, "Tekigun")
		-- 部隊 TJonin（30）から 12 体が個体として姿を現しても、部隊の兵数は 30 のまま
		expect(Gundan.douki(state, "TJonin", 30)).toBe(0)
		-- 3 体が倒れて部隊の兵数が 27 に
		expect(Gundan.douki(state, "TJonin", 27)).toBe(3)
		expect(Gundan.douki(state, "TJonin", 27)).toBe(0)
		-- 残りの 9 体が部隊へ戻っても 27 のまま
		expect(Gundan.douki(state, "TJonin", 27)).toBe(0)
		expect(Gundan.soheiryokuOf(state, "Tekigun")).toBe(before - 3)
		expect(getOf(state, "TJonin").sonmo.Sento).toBe(3)
	end
)

test(
	"伏兵部隊は出所の軍団の予備兵から出し、戦闘中に潜んだまま外したら同じ軍団の予備兵へ返す（総兵力は変わらない）",
	function()
		local state = newState()
		local before = totalsOf(state)
		local moto = Gundan.fukuheiGundanOf(state, "Tekigun", "TShuryoChara") :: Gundan.Gundan
		expect(moto.id).toBe("TShuryo")
		expect(Gundan.addButai(state, moto.id, "Fukuhei1", 20)).toBe(20)
		expect(moto.yobihei).toBe(60)
		expect(totalsOf(state)).toEqual(before)
		-- 大火計で潜んだまま 4 焼かれた分は出所の軍団の損耗
		expect(Gundan.douki(state, "Fukuhei1", 16)).toBe(4)
		expect(moto.sonmo.Sento).toBe(4)
		-- 潜んだまま外したら残り 16 を予備兵へ返す
		expect(Gundan.removeButai(state, "Fukuhei1", "Henkyaku")).toBe(16)
		expect(moto.yobihei).toBe(76)
		expect(Gundan.ofButai(state, "Fukuhei1")).toBe(nil)
		expect(totalsOf(state)).toEqual({ before[1], before[2] - 4 })
		-- もう一度外しても返さない（二重に返さない）
		expect(Gundan.removeButai(state, "Fukuhei1", "Henkyaku")).toBe(0)
		expect(moto.yobihei).toBe(76)
		expect(totalsOf(state)).toEqual({ before[1], before[2] - 4 })
		-- 奇襲した伏兵部隊は普通の部隊として出所の軍団に残り、倒れた分はその軍団の損耗
		expect(Gundan.addButai(state, moto.id, "Fukuhei2", 20)).toBe(20)
		expect(Gundan.sonmo(state, "Fukuhei2", 7)).toBe(7)
		expect(moto.sonmo.Sento).toBe(11)
		expectKensaOk(state)
	end
)

test(
	"潜んだまま決着した伏兵部隊は外さないので、残りは現在兵のまま予備兵へ戻らない（決着からロビーまでの一時の値。#181 の PM判断 2026-10-27）",
	function()
		local state = newState()
		local before = totalsOf(state)
		local moto = getOf(state, "TShuryo")
		expect(Gundan.addButai(state, moto.id, "Fukuhei1", 20)).toBe(20)
		-- 決着では呼ぶ側（ButaiService）が部隊を片付けるだけで removeButai を呼ばない
		expect(moto.yobihei).toBe(60)
		expect(Gundan.ofButai(state, "Fukuhei1")).toBe(moto)
		expect(totalsOf(state)).toEqual(before)
		expectKensaOk(state)
		-- 次の出撃では帳簿を新しく作るので、出した 20 は持ち越さない
		local again = newState()
		expect(getOf(again, "TShuryo").yobihei).toBe(80)
		expect(Gundan.ofButai(again, "Fukuhei1")).toBe(nil)
		expect(totalsOf(again)).toEqual(before)
	end
)

test(
	"プレイヤーの伏兵は味方軍の首領の軍団から、上忍の伏兵はその上忍の軍団から出し、予備兵が 0 なら出せない",
	function()
		local state = newState()
		expect((Gundan.fukuheiGundanOf(state, "Mikatagun", nil) :: Gundan.Gundan).id).toBe("MShuryo")
		expect((Gundan.fukuheiGundanOf(state, "Tekigun", "TJoninChara") :: Gundan.Gundan).id).toBe("TJonin")
		-- 所属の分からない上忍の ID と、相手の軍の上忍の ID では、首領の軍団へ振り替えず出所なし（所属不整合）
		expect(select(2, Gundan.fukuheiGundanOf(state, "Mikatagun", "Jin"))).toBe("Fuseigo")
		expect(select(2, Gundan.fukuheiGundanOf(state, "Mikatagun", "TJoninChara"))).toBe("Fuseigo")
		-- 予備兵が足りなければある分だけ、0 なら出せない
		expect(Gundan.hoju(state, "TJonin", 55)).toBe(55)
		expect(Gundan.addButai(state, "TJonin", "Fukuhei1", 20)).toBe(5)
		expect(Gundan.addButai(state, "TJonin", "Fukuhei2", 20)).toBe(0)
		expect(Gundan.ofButai(state, "Fukuhei2")).toBe(nil)
	end
)

-- 損耗の数え方（二重損耗・会計漏れなし）

test(
	"交戦の損害（近傍も遠方も部隊の兵数）・個体の撃破・秘計は1回だけ損耗にし、知らせの後に同期しても二重に減らない",
	function()
		local state = newState()
		local before = Gundan.soheiryokuOf(state, "Mikatagun")
		-- 交戦の損害 3（heisuLost で知らせた分を損耗にしてから、兵数を同期する）
		expect(Gundan.sonmo(state, "MJonin", 3)).toBe(3)
		expect(Gundan.douki(state, "MJonin", 27)).toBe(0)
		-- 前線の個体が損害の数だけ倒れる見た目は、帳簿を動かさない。個体の撃破 1 は同期で数える
		expect(Gundan.douki(state, "MJonin", 26)).toBe(1)
		-- 大火計の割合の減少 4
		expect(Gundan.sonmo(state, "MJonin", 4)).toBe(4)
		expect(Gundan.douki(state, "MJonin", 22)).toBe(0)
		expect(Gundan.soheiryokuOf(state, "Mikatagun")).toBe(before - 8)
		expect(getOf(state, "MJonin").sonmo.Sento).toBe(8)
		expectKensaOk(state, { MJonin = 22, MShuryo = 40, TJonin = 30, TShuryo = 40 })
	end
)

test("知らせの出ない兵数の減少（爆破罠）も、同期で1回だけ損耗にする", function()
	local state = newState()
	local before = Gundan.soheiryokuOf(state, "Tekigun")
	-- 爆破罠は拠点の耐久に数えないので heisuLost を出さないが、戦場の兵数は 40 から 34 に減る
	expect(Gundan.douki(state, "TShuryo", 34)).toBe(6)
	expect(Gundan.douki(state, "TShuryo", 34)).toBe(0)
	expect(Gundan.soheiryokuOf(state, "Tekigun")).toBe(before - 6)
end)

test(
	"帳簿より多い兵数（補充を通していない増加）と帳簿に無い部隊は合わせず、問題として返す",
	function()
		local state = newState()
		local before = totalsOf(state)
		local loss, problem = Gundan.douki(state, "TJonin", 33)
		expect(loss).toBe(0)
		expect(problem ~= nil).toBe(true)
		expect(getOf(state, "TJonin").heisu.TJonin).toBe(30)
		local noLoss, noProblem = Gundan.douki(state, "Nai", 3)
		expect(noLoss).toBe(0)
		expect(noProblem ~= nil).toBe(true)
		expect(totalsOf(state)).toEqual(before)
		expect(Gundan.sonmo(state, "Nai", 3)).toBe(0)
	end
)

test(
	"検査は、戦場の部隊と帳簿の食い違い（帳簿に無い部隊・兵数の違い・戦場に無い部隊）を返す",
	function()
		local state = newState()
		local actual = { MJonin = 30, MShuryo = 40, TJonin = 30, TShuryo = 40 }
		expectKensaOk(state, actual)
		local problems = Gundan.kensa(state, { MJonin = 29, MShuryo = 40, TJonin = 30, Madoguchi1 = 5 })
		expect(#problems).toBe(3)
	end
)

test(
	"拠点の陥落: 範囲の中の部隊の残りは敗走の損耗、守備の軍団の予備兵は陥落の損耗。外した部隊は後で二重に減らない",
	function()
		local state = newState()
		expect(Gundan.addButai(state, "ShubiTKyoten", "ShubiTKyoten1", 30)).toBe(30)
		expect(Gundan.addButai(state, "TShuryo", "Fukuhei1", 20)).toBe(20)
		Gundan.sonmo(state, "ShubiTKyoten1", 24)
		local before = totalsOf(state)
		-- 範囲の中にいたのは守備の部隊（残り 6）と上忍の部隊（30）。潜んでいる伏兵部隊は呼ぶ側が渡さない
		local lost = Gundan.kanraku(state, "TKyoten", "Tekigun", { "ShubiTKyoten1", "TJonin" })
		expect(lost).toBe(6 + 30 + 60)
		local shubi = getOf(state, "ShubiTKyoten")
		expect(shubi.sonmo.Haiso).toBe(6)
		expect(shubi.sonmo.Kanraku).toBe(60)
		expect(shubi.jotai).toBe("Taijo")
		local jonin = getOf(state, "TJonin")
		expect(jonin.sonmo.Haiso).toBe(30)
		-- 上忍の軍団の予備兵は残り、生きている上忍は部隊を失っても補充へ帰らずに増援へ（#181 の PM判断 2026-10-23 00:38）
		expect(jonin.yobihei).toBe(60)
		expect(jonin.jotai).toBe("Zoen")
		expect(Gundan.ofButai(state, "Fukuhei1") ~= nil).toBe(true)
		expect(totalsOf(state)).toEqual({ before[1], before[2] - 96 })
		-- 外した部隊を後で同期しても、損耗にしても減らない
		expect(Gundan.douki(state, "ShubiTKyoten1", 0)).toBe(0)
		expect(Gundan.sonmo(state, "TJonin", 5)).toBe(0)
		expect(totalsOf(state)).toEqual({ before[1], before[2] - 96 })
		-- 相手の軍の部隊を渡しても敗走させない
		expect(Gundan.kanraku(state, "TKyoten", "Tekigun", { "MJonin" })).toBe(0)
		expect(getOf(state, "MJonin").heisu.MJonin).toBe(30)
		expectKensaOk(state)
	end
)

test(
	"出来事をどの順に重ねても、総兵力の減りは損耗の増えと同じで、検査に問題が無い（上忍の軍団の今の状態をすべて通り、旧仕様の帰還・帰還不能・再編中断と、再起の後の再編には入らない）",
	function()
		-- 決まった種から、帳簿の出し入れ・損耗・陥落と状態の遷移を混ぜて 30 通り × 150 回流す
		local visited: { [string]: boolean } = {}
		for walk = 1, 30 do
			local state = newState()
			local seed = 20261020 + walk * 7919
			local function rand(n: number): number
				seed = (seed * 16807) % 2147483647
				return seed % n + 1
			end
			local function grand(): number
				return Gundan.soheiryokuOf(state, "Mikatagun") + Gundan.soheiryokuOf(state, "Tekigun")
			end
			local function sonmoTotal(): number
				local total = 0
				for _, gundan in Gundan.list(state) do
					total += Gundan.sonmoOf(gundan)
				end
				return total
			end
			-- 予備兵の残りを軍団ごとにばらつかせてから始める（予備兵の尽きた軍団の遷移も通す）
			for _, butaiId in { "MJonin", "MShuryo", "TJonin", "TShuryo" } do
				Gundan.hoju(state, butaiId, rand(81) - 1)
			end
			local now = 0
			local nextId = 0
			for step = 1, 150 do
				now += rand(10)
				local butaiIds = {}
				for butaiId in state.butaiOf do
					table.insert(butaiIds, butaiId)
				end
				table.sort(butaiIds)
				local gundanList = Gundan.list(state)
				local gundan = gundanList[rand(#gundanList)]
				local butaiId = if #butaiIds > 0 then butaiIds[rand(#butaiIds)] else nil
				local before, beforeSonmo = grand(), sonmoTotal()
				local kind = rand(24)
				if kind <= 2 and butaiId then
					Gundan.hoju(state, butaiId, rand(8) - 1)
				elseif kind == 3 and butaiId then
					Gundan.sonmo(state, butaiId, rand(6) - 1)
				elseif kind == 4 and butaiId then
					local current = (Gundan.ofButai(state, butaiId) :: Gundan.Gundan).heisu[butaiId]
					Gundan.douki(state, butaiId, current - (rand(3) - 1))
				elseif kind == 5 and butaiId then
					Gundan.removeButai(state, butaiId, if rand(2) == 1 then "Haiso" else "Henkyaku")
				elseif kind == 6 or kind == 7 then
					nextId += 1
					Gundan.addButai(state, gundan.id, `Tsuika{nextId}`, rand(12) - 1)
				elseif kind == 8 then
					Gundan.gekiha(state, gundan.id, now)
				elseif kind <= 10 then
					Gundan.saiki(state, gundan.id, if rand(4) == 1 then nil else "Kyoten1", now, "Kiken", PARAMS)
				elseif kind <= 12 then
					Gundan.setSaihensaki(state, gundan.id, if rand(4) == 1 then nil else `Kyoten{rand(2)}`, "NoRoute")
				elseif kind <= 14 then
					Gundan.tochaku(state, gundan.id, now)
				elseif kind <= 17 then
					Gundan.saihenStep(state, gundan.id, now, rand(4) > 1, PARAMS)
				elseif kind == 21 then
					-- 再編先を失った・孤立した・危険が続いた・道が切れた
					Gundan.chudan(state, gundan.id, Gundan.chudanReasonList[rand(#Gundan.chudanReasonList)], now)
				elseif kind == 22 then
					Gundan.mitooshi(
						state,
						gundan.id,
						{ mochi = rand(5) > 1, renketsu = rand(5) > 1, kiken = rand(2) == 1 },
						now,
						PARAMS
					)
				elseif kind == 23 then
					Gundan.tochaku(state, gundan.id, now, rand(2) == 1)
				elseif kind == 24 then
					-- 上忍の軍団の再編先（Kyoten1・Kyoten2）の陥落
					Gundan.kanraku(state, `Kyoten{rand(2)}`, gundan.gun, {}, now)
				elseif kind == 19 then
					-- 増援を出す（#181 の PM判断 2026-10-23 00:38）
					nextId += 1
					Gundan.zoen(state, gundan.id, `Zoen{nextId}`, rand(6) - 1)
				elseif kind == 20 and butaiId then
					-- 増援の合流（増援の部隊でなければ何もしない）
					Gundan.gouryu(state, butaiId)
				elseif kind == 18 and gundan.kyoten ~= nil and rand(3) == 1 then
					local kyoten = gundan.kyoten :: string
					local inside = {}
					for _, id in butaiIds do
						local owner = Gundan.ofButai(state, id) :: Gundan.Gundan
						if owner.gun == gundan.gun and rand(2) == 1 then
							table.insert(inside, id)
						end
					end
					Gundan.kanraku(state, kyoten, gundan.gun, inside)
				elseif butaiId then
					local current = (Gundan.ofButai(state, butaiId) :: Gundan.Gundan).heisu[butaiId]
					Gundan.douki(state, butaiId, current)
				end
				local after, afterSonmo = grand(), sonmoTotal()
				if before - after ~= afterSonmo - beforeSonmo then
					error(
						`{walk} 通り目の {step} 回目（種類 {kind}）: 総兵力が {before - after} 減ったのに、損耗は {afterSonmo - beforeSonmo} 増えた`
					)
				end
				local problems = Gundan.kensa(state)
				if #problems > 0 then
					error(`{walk} 通り目の {step} 回目（種類 {kind}）の後: {table.concat(problems, "、")}`)
				end
				for _, item in gundanList do
					if item.kind == "Jonin" then
						visited[item.jotai] = true
					end
				end
			end
		end
		-- 今の帳簿が入る状態はすべて通り、補充の帰還をやめた旧仕様の帰還・帰還不能・再編中断（#181 の PM判断 2026-10-23 00:38）と、
		-- 再起の後の再編（#181 の PM判断 2026-10-23 20:00「再起後も自然増援へ統一」。再起は増援か突撃に移る）には入らない
		local kyu = { Kikan = true, KikanFuno = true, SaihenChudan = true, Saihen = true }
		for _, jotai in Gundan.jotaiList do
			if kyu[jotai] then
				expect(visited[jotai] or false).toBe(false)
			else
				expect(visited[jotai] or jotai).toBe(true)
			end
		end
	end
)

-- 上忍の軍団の状態の遷移（両軍で分けて確かめる）

for _, gun in Gun.list do
	local p = prefixOf(gun)
	local id = `{p}Jonin`
	local kyoten = `{p}Kyoten`
	local opponent = Gun.opponentOf(gun)

	test(
		`{gun}: ① 上忍生存＋兵0＋予備兵0。部隊も予備兵も失った上忍は、補充を待たずに突撃に移り、退場しない（兵は増えない）`,
		function()
			local state = newState()
			local gundan = getOf(state, id)
			local before = Gundan.soheiryokuOf(state, gun)
			local other = Gundan.soheiryokuOf(state, opponent)
			-- 予備兵を補充で使い切ってから、部隊が尽きる
			expect(Gundan.hoju(state, id, 60)).toBe(60)
			expect(Gundan.douki(state, id, 0)).toBe(90)
			expect(Gundan.zanheiryokuOf(gundan)).toBe(0)
			expect(gundan.jotai).toBe("Kenzai")
			-- 兵数 0 の部隊を外すと、予備兵が無いので帰還でなく突撃へ（#181 の PM判断 2026-10-22 18:42。再編先は持たない）
			expect(Gundan.removeButai(state, id, "Haiso")).toBe(0)
			expect(gundan.jotai).toBe("Totsugeki")
			expect(gundan.saihensaki).toBe(nil)
			expect(gundan.butai).toBe(nil)
			-- 突撃の上忍に再編先を渡しても、着いたことにしても、再編を進めても、帰還・再編に戻らない（兵を足さない）
			expect(Gundan.setSaihensaki(state, id, kyoten, nil, 10)).toBe("Totsugeki")
			expect(Gundan.tochaku(state, id, 20)).toBe("Totsugeki")
			expect(Gundan.chudan(state, id, "Kiken", 21)).toBe("Totsugeki")
			expect(Gundan.mitooshi(state, id, { mochi = false, renketsu = false, kiken = true }, 22, PARAMS)).toBe(nil)
			expect(Gundan.saihenStep(state, id, 25, true, PARAMS)).toBe(nil)
			expect(gundan.jotai).toBe("Totsugeki")
			expect(gundan.saihensaki).toBe(nil)
			expect(Gundan.zanheiryokuOf(gundan)).toBe(0)
			-- 残兵力 0 だけでは退場しない（上忍が生きている）。総兵力は損耗の 90 だけ減り、相手の軍は変わらない
			expect(Gundan.soheiryokuOf(state, gun)).toBe(before - 90)
			expect(Gundan.soheiryokuOf(state, opponent)).toBe(other)
			expectKensaOk(state)
		end
	)

	test(
		`{gun}: ④ 兵力 0 の突撃の上忍が撃破されたら退場し、再起しない（無料で戻らない）。残った部隊があれば再起待ち・予備兵なし`,
		function()
			local state = newState()
			local gundan = getOf(state, id)
			expect(Gundan.sonmoYobihei(state, id, 60)).toBe(60)
			expect(Gundan.removeButai(state, id, "Haiso")).toBe(30)
			expect(gundan.jotai).toBe("Totsugeki")
			local jotai, counted = Gundan.gekiha(state, id, 100)
			expect(jotai).toBe("Taijo")
			expect(counted).toBe(true)
			-- 重ねての知らせは数えず、時間がたっても再起しない
			local again, recounted = Gundan.gekiha(state, id, 101)
			expect(again).toBe("Taijo")
			expect(recounted).toBe(false)
			local health, failure = Gundan.saiki(state, id, kyoten, 100 + PARAMS.SaikiDelay, nil, PARAMS)
			expect(health).toBe(nil)
			expect(failure).toBe("NotSaikimachi")
			expect(Gundan.zanheiryokuOf(gundan)).toBe(0)
			-- 上忍の撃破の後に残った部隊（伏兵部隊）がある突撃の上忍は、撃破で再起待ち・予備兵なし（退場しない。現役の兵を
			-- 予備兵へ移さない）
			local other = newState()
			local lone = getOf(other, id)
			expect(Gundan.addButai(other, id, "Nokori", 60)).toBe(60)
			expect(Gundan.removeButai(other, id, "Haiso")).toBe(30)
			expect(lone.jotai).toBe("Totsugeki")
			expect(Gundan.gekiha(other, id, 100)).toBe("Saikimachi")
			expect(lone.reason).toBe("NoYobihei")
			expect(lone.yobihei).toBe(0)
			expectKensaOk(state)
			expectKensaOk(other)
		end
	)

	test(
		`{gun}: 再起させない軍団（saikiNashi。#159）の上忍が撃破されたら、予備兵を敗走の損耗にして再起しない。残った部隊は戦い続け、尽きたら退場する`,
		function()
			local state = newState()
			local gundan = getOf(state, id)
			gundan.saikiNashi = true
			local before = Gundan.soheiryokuOf(state, gun)
			local jotai, counted = Gundan.gekiha(state, id, 100)
			expect(jotai).toBe("Saikimachi")
			expect(counted).toBe(true)
			expect(gundan.reason).toBe("NoYobihei")
			expect(gundan.yobihei).toBe(0)
			expect(gundan.sonmo.Haiso).toBe(60)
			-- 率いていた部隊は上忍なしで残る（現役の兵は減らさない）
			expect(gundan.heisu[id]).toBe(30)
			expect(Gundan.soheiryokuOf(state, gun)).toBe(before - 60)
			-- 時間がたっても再起しない
			expect(Gundan.isSaikiReady(gundan, 100 + PARAMS.SaikiDelay, PARAMS)).toBe(false)
			local health, failure = Gundan.saiki(state, id, kyoten, 100 + PARAMS.SaikiDelay, nil, PARAMS)
			expect(health).toBe(nil)
			expect(failure).toBe("NoYobihei")
			-- 残った部隊が尽きたら退場する
			expect(Gundan.removeButai(state, id, "Haiso")).toBe(30)
			expect(gundan.jotai).toBe("Taijo")
			expect(Gundan.zanheiryokuOf(gundan)).toBe(0)
			expectKensaOk(state)
			-- 率いる部隊を先に失っていれば、撃破でその場で退場する
			local other = newState()
			local lone = getOf(other, id)
			lone.saikiNashi = true
			expect(Gundan.removeButai(other, id, "Haiso")).toBe(30)
			expect(Gundan.gekiha(other, id, 100)).toBe("Taijo")
			expect(lone.yobihei).toBe(0)
			expect(lone.sonmo.Haiso).toBe(90)
			expectKensaOk(other)
			-- 印の無い軍団は今までどおり予備兵を残して再起を待つ
			local futsu = newState()
			expect(Gundan.gekiha(futsu, id, 100)).toBe("Saikimachi")
			expect(getOf(futsu, id).yobihei).toBe(60)
			expect(getOf(futsu, id).reason).toBe(nil)
		end
	)

	test(
		`{gun}: 再起してよい回数（saikiKaisu。#366）が 1 の軍団は、1 回目の撃破で再起を待ち、再起した後の撃破で予備兵を敗走の損耗にして再起しない`,
		function()
			local state = newState()
			local gundan = getOf(state, id)
			gundan.saikiKaisu = 1
			expect(Gundan.saikiJogenOf(gundan)).toBe(1)
			expect(Gundan.saikiNokoriOf(gundan)).toBe(1)
			expect(Gundan.taoretaKotoAru(gundan)).toBe(false)
			-- 1 回目の撃破: 予備兵を残して再起を待つ（印の無い軍団と同じ）
			local jotai, counted = Gundan.gekiha(state, id, 100)
			expect({ jotai, counted } :: { any }).toEqual({ "Saikimachi", true })
			expect(gundan.yobihei).toBe(60)
			expect(gundan.reason).toBe(nil)
			expect(gundan.sonmo.Haiso).toBe(0)
			expect(Gundan.modoruMachiKa(gundan)).toBe(true)
			expect(Gundan.taoretaKotoAru(gundan)).toBe(true)
			expect(gundan.gekihaKaisu).toBe(1)
			-- 重ねての知らせは数えない
			expect(select(2, Gundan.gekiha(state, id, 101))).toBe(false)
			expect(gundan.gekihaKaisu).toBe(1)
			-- 共通の秒で再起する（再起の損耗も共通の値）
			expect(Gundan.isSaikiReady(gundan, 144, PARAMS)).toBe(false)
			expect(Gundan.isSaikiReady(gundan, 145, PARAMS)).toBe(true)
			expect(Gundan.saiki(state, id, kyoten, 145, nil, PARAMS)).toBe(0.5)
			expect(gundan.jotai).toBe("Zoen")
			expect(gundan.saikiCount).toBe(1)
			expect(gundan.yobihei).toBe(50)
			expect(Gundan.saikiNokoriOf(gundan)).toBe(0)
			expect(Gundan.modoruMachiKa(gundan)).toBe(false)
			-- 戦場に戻っても「1 度倒れた」は覚えたまま
			expect(Gundan.taoretaKotoAru(gundan)).toBe(true)
			-- 再起した後の撃破: 再起させない軍団と同じ（予備兵を敗走の損耗にする。残った部隊は戦い続け、尽きたら退場）
			local before = Gundan.soheiryokuOf(state, gun)
			local jotai2, counted2 = Gundan.gekiha(state, id, 200)
			expect({ jotai2, counted2 } :: { any }).toEqual({ "Saikimachi", true })
			expect(gundan.reason).toBe("NoYobihei")
			expect(gundan.yobihei).toBe(0)
			expect(gundan.sonmo.Haiso).toBe(50)
			expect(gundan.gekihaKaisu).toBe(2)
			expect(Gundan.soheiryokuOf(state, gun)).toBe(before - 50)
			expect(Gundan.modoruMachiKa(gundan)).toBe(false)
			expect(Gundan.isSaikiReady(gundan, 200 + PARAMS.SaikiDelay, PARAMS)).toBe(false)
			local health, failure = Gundan.saiki(state, id, kyoten, 200 + PARAMS.SaikiDelay, nil, PARAMS)
			expect({ health, failure } :: { any }).toEqual({ nil, "NoYobihei" })
			expect(Gundan.removeButai(state, id, "Haiso")).toBe(30)
			expect(gundan.jotai).toBe("Taijo")
			expectKensaOk(state)
			local d = Gundan.describe(gundan)
			expect({ d.saikiCount, d.saikiJogen, d.saikiNokori, d.gekihaKaisu } :: { any }).toEqual({ 1, 1, 0, 2 })
			-- 率いる部隊を先に失っていれば、再起した後の撃破でその場で退場する
			local other = newState()
			local lone = getOf(other, id)
			lone.saikiKaisu = 1
			expect(Gundan.gekiha(other, id, 100)).toBe("Saikimachi")
			expect(Gundan.removeButai(other, id, "Haiso")).toBe(30)
			expect(Gundan.saiki(other, id, kyoten, 145, nil, PARAMS)).toBe(0.5)
			expect(Gundan.gekiha(other, id, 200)).toBe("Taijo")
			expect(lone.yobihei).toBe(0)
			expectKensaOk(other)
		end
	)

	test(
		`{gun}: 再起してよい回数が 0 の軍団は再起させない軍団（saikiNashi）と同じ。回数の無い軍団は今までどおり何度でも再起する`,
		function()
			-- 0 回: 最初の撃破で予備兵を敗走の損耗にする
			local state = newState()
			local zero = getOf(state, id)
			zero.saikiKaisu = 0
			expect(Gundan.saikiNokoriOf(zero)).toBe(0)
			expect(Gundan.gekiha(state, id, 100)).toBe("Saikimachi")
			expect({ zero.reason, zero.yobihei, zero.sonmo.Haiso } :: { any }).toEqual({ "NoYobihei", 0, 60 })
			expect(Gundan.modoruMachiKa(zero)).toBe(false)
			-- 再起させない印: 上限は 0、残りも 0（回数の欄が無くても）
			local nashi = getOf(newState(), id)
			nashi.saikiNashi = true
			expect({ Gundan.saikiJogenOf(nashi), Gundan.saikiNokoriOf(nashi) } :: { any }).toEqual({ 0, 0 })
			-- 残った兵が敗走する印（#212 の出し直し）: 残りは 0
			local haiso = getOf(newState(), id)
			haiso.gekihaHaiso = true
			expect(Gundan.saikiNokoriOf(haiso)).toBe(0)
			-- 欄なし: 上限なし（nil）。再起を重ねても予備兵を残して待つ
			local futsuState = newState()
			local futsu = getOf(futsuState, id)
			expect({ Gundan.saikiJogenOf(futsu), Gundan.saikiNokoriOf(futsu) } :: { any }).toEqual({ nil, nil })
			local now = 100
			for kaisu = 1, 3 do
				expect(Gundan.gekiha(futsuState, id, now)).toBe("Saikimachi")
				expect(futsu.reason).toBe(nil)
				expect(futsu.sonmo.Haiso).toBe(0)
				expect(Gundan.modoruMachiKa(futsu)).toBe(true)
				now += PARAMS.SaikiDelay
				expect(Gundan.saiki(futsuState, id, kyoten, now, nil, PARAMS)).toBe(0.5)
				expect(futsu.saikiCount).toBe(kaisu)
				expect(Gundan.saikiNokoriOf(futsu)).toBe(nil)
				now += 10
			end
			expect(futsu.yobihei).toBe(30)
			expect(futsu.gekihaKaisu).toBe(3)
			expectKensaOk(futsuState)
		end
	)

	test(
		`{gun}: 上忍撃破＋兵あり。再起待ちの後、予備兵から再起の損耗を払って再起先に戻り、再編に入らずに増援で進み、増援の合流で健在に戻る`,
		function()
			local state = newState()
			local gundan = getOf(state, id)
			local before = Gundan.soheiryokuOf(state, gun)
			local other = Gundan.soheiryokuOf(state, opponent)
			expect(Gundan.gekiha(state, id, 100)).toBe("Saikimachi")
			expect(gundan.butai).toBe(nil)
			-- 率いていた部隊は上忍なしで同じ軍団に残り、撃破では総兵力は変わらない
			expect(gundan.heisu[id]).toBe(30)
			expect(Gundan.soheiryokuOf(state, gun)).toBe(before)
			expect(Gundan.isSaikiReady(gundan, 144, PARAMS)).toBe(false)
			local early, earlyFailure = Gundan.saiki(state, id, kyoten, 144, nil, PARAMS)
			expect(early).toBe(nil)
			expect(earlyFailure).toBe("TooEarly")
			expect(Gundan.isSaikiReady(gundan, 145, PARAMS)).toBe(true)
			local health, failure = Gundan.saiki(state, id, kyoten, 145, nil, PARAMS)
			expect(health).toBe(0.5)
			expect(failure).toBe(nil)
			-- 再起先で再編せず、部隊を失った生存将と同じ増援に移る（#181 の PM判断 2026-10-23 20:00。再編先は持たない。
			-- 戻った拠点は記録に残す）
			expect(gundan.jotai).toBe("Zoen")
			expect(gundan.saihensaki).toBe(nil)
			expect(gundan.saihenAt).toBe(nil)
			local record = state.kiroku.saki[#state.kiroku.saki]
			expect(record.kyoten).toBe(kyoten)
			expect(record.saiki).toBe(true)
			expect(gundan.yobihei).toBe(50)
			expect(gundan.sonmo.Saiki).toBe(10)
			expect(gundan.saikiCount).toBe(1)
			expect(Gundan.soheiryokuOf(state, gun)).toBe(before - 10)
			-- 再編の帳簿は動かない（再編を進めても兵を移さない）
			expect(Gundan.saihenStep(state, id, 145, true, PARAMS)).toBe(nil)
			expect(gundan.yobihei).toBe(50)
			-- 増援: 1便 5 兵を予備兵から出し、合流で率いる部隊を作る。上忍なしで残った部隊とは別の部隊
			expect(Gundan.zoen(state, id, `{id}Zoen1`, 5)).toBe(5)
			expect(Gundan.gouryu(state, `{id}Zoen1`)).toEqual({
				butai = `{id}Saihen1`,
				zoen = `{id}Zoen1`,
				amount = 5,
				created = true,
			})
			for number = 2, 6 do
				expect(Gundan.zoen(state, id, `{id}Zoen{number}`, 5)).toBe(5)
				expect(Gundan.gouryu(state, `{id}Zoen{number}`)).toEqual({
					butai = `{id}Saihen1`,
					zoen = `{id}Zoen{number}`,
					amount = 5,
					created = false,
				})
			end
			expect(gundan.jotai).toBe("Kenzai")
			expect(gundan.butai).toBe(`{id}Saihen1`)
			expect(gundan.heisu[`{id}Saihen1`]).toBe(30)
			expect(gundan.heisu[id]).toBe(30)
			expect(gundan.yobihei).toBe(20)
			expect(gundan.saihensaki).toBe(nil)
			expect(Gundan.soheiryokuOf(state, gun)).toBe(before - 10)
			expect(Gundan.soheiryokuOf(state, opponent)).toBe(other)
			expectKensaOk(state)
		end
	)

	test(`{gun}: 両方0。残兵力 0 で上忍が撃破されたら退場し、再起しない`, function()
		local state = newState()
		local gundan = getOf(state, id)
		expect(Gundan.hoju(state, id, 60)).toBe(60)
		expect(Gundan.sonmo(state, id, 90)).toBe(90)
		expect(Gundan.gekiha(state, id, 0)).toBe("Taijo")
		expect(gundan.gekihaAt).toBe(nil)
		local health, failure = Gundan.saiki(state, id, kyoten, 1000, nil, PARAMS)
		expect(health).toBe(nil)
		expect(failure).toBe("NotSaikimachi")
		expect(Gundan.gekiha(state, id, 2000)).toBe("Taijo")
		expect(Gundan.setSaihensaki(state, id, kyoten)).toBe("Taijo")
		expect(Gundan.addButai(state, id, `{id}Saihen1`, 5)).toBe(0)
		expectKensaOk(state)
	end)

	test(
		`{gun}: 再起待ちで予備兵が無ければ再起せず、残った部隊が尽きたら退場する`,
		function()
			local state = newState()
			local gundan = getOf(state, id)
			-- 予備兵を伏兵で出し切ってから上忍が撃破される
			expect(Gundan.addButai(state, id, "Fukuhei1", 60)).toBe(60)
			expect(Gundan.gekiha(state, id, 0)).toBe("Saikimachi")
			-- 伏兵が奇襲して尽きても、上忍なしの部隊が残るので退場しない
			expect(Gundan.sonmo(state, "Fukuhei1", 60)).toBe(60)
			expect(Gundan.removeButai(state, "Fukuhei1", "Haiso")).toBe(0)
			local health, failure = Gundan.saiki(state, id, kyoten, 45, nil, PARAMS)
			expect(health).toBe(nil)
			expect(failure).toBe("NoYobihei")
			expect(gundan.reason).toBe("NoYobihei")
			expect(gundan.jotai).toBe("Saikimachi")
			expect(Gundan.sonmo(state, id, 30)).toBe(30)
			expect(gundan.jotai).toBe("Taijo")
			expect(gundan.reason).toBe(nil)
			expectKensaOk(state)
		end
	)

	test(
		`{gun}: 再起待ちの間に残った部隊の補充で予備兵が尽きたら再起できない理由（NoYobihei）を付け、伏兵の返却で戻れば外して再起する`,
		function()
			local state = newState()
			local gundan = getOf(state, id)
			local before = Gundan.soheiryokuOf(state, gun)
			-- 伏兵を出してから上忍が撃破される（予備兵 40 が残るので、再起を待つ）
			expect(Gundan.addButai(state, id, "Fukuhei1", 20)).toBe(20)
			expect(Gundan.gekiha(state, id, 0)).toBe("Saikimachi")
			expect(gundan.reason).toBe(nil)
			-- 上忍なしで残った部隊（拠点の補充を受ける防衛の部隊）を補充して予備兵を使い切る。待つ間に尽きても理由を付ける
			expect(Gundan.hoju(state, id, 40)).toBe(40)
			expect(gundan.yobihei).toBe(0)
			expect(gundan.reason).toBe("NoYobihei")
			expect(Gundan.isSaikiReady(gundan, 45, PARAMS)).toBe(false)
			local none, failure = Gundan.saiki(state, id, kyoten, 45, nil, PARAMS)
			expect(none).toBe(nil)
			expect(failure).toBe("NoYobihei")
			-- 戦闘中に潜んだまま外した伏兵を返すと、予備兵が戻って理由を外す（補充と返却では総兵力は変わらない）
			expect(Gundan.removeButai(state, "Fukuhei1", "Henkyaku")).toBe(20)
			expect(gundan.yobihei).toBe(20)
			expect(gundan.reason).toBe(nil)
			expect(Gundan.soheiryokuOf(state, gun)).toBe(before)
			expect(Gundan.saiki(state, id, kyoten, 46, nil, PARAMS)).toBe(PARAMS.SaikiHealth)
			expect(gundan.yobihei).toBe(10)
			expect(gundan.jotai).toBe("Zoen")
			expect(Gundan.soheiryokuOf(state, gun)).toBe(before - 10)
			-- 窓口で予備兵を損耗にして尽くしたときも、再起待ちなら理由を付ける
			expect(Gundan.gekiha(state, id, 100)).toBe("Saikimachi")
			expect(gundan.reason).toBe(nil)
			expect(Gundan.sonmoYobihei(state, id, 10)).toBe(10)
			expect(gundan.reason).toBe("NoYobihei")
			expectKensaOk(state)
		end
	)

	test(
		`{gun}: 再起先が無くて待つ間に予備兵が尽きたら、予備兵なしの理由を先に出す（戻れない上忍を戻るように見せない）`,
		function()
			local state = newState()
			local gundan = getOf(state, id)
			expect(Gundan.gekiha(state, id, 0)).toBe("Saikimachi")
			local none, failure = Gundan.saiki(state, id, nil, 45, "Kiken", PARAMS)
			expect(none).toBe(nil)
			expect(failure).toBe("NoDestination")
			expect(gundan.reason).toBe("Kiken")
			expect(Gundan.hoju(state, id, 60)).toBe(60)
			expect(gundan.reason).toBe("NoYobihei")
			expectKensaOk(state)
		end
	)
end

test(
	"再起した上忍は再編に入らない（着いたことの知らせ・再編を進める・再編先の指定・打ち切り・見直しを渡しても増援のまま、"
		.. "再編中断に数えず、すぐ増援を出せる）",
	function()
		local state = newState()
		local gundan = getOf(state, "TJonin")
		expect(Gundan.gekiha(state, "TJonin", 55)).toBe("Saikimachi")
		expect(Gundan.saiki(state, "TJonin", "TKyoten", 100, nil, PARAMS)).toBe(0.5)
		expect(gundan.jotai).toBe("Zoen")
		-- 旧仕様の再編の関数を渡しても、再起先にとどまって立て直す再編に入らない（#181 の PM判断 2026-10-23 20:00）
		expect(Gundan.tochaku(state, "TJonin", 101)).toBe("Zoen")
		expect(Gundan.saihenStep(state, "TJonin", 101, true, PARAMS)).toBe(nil)
		expect(Gundan.setSaihensaki(state, "TJonin", "TKyoten")).toBe("Zoen")
		expect(Gundan.chudan(state, "TJonin", "Kiken", 102)).toBe("Zoen")
		expect(Gundan.mitooshi(state, "TJonin", { mochi = false, renketsu = false, kiken = true }, 103, PARAMS)).toBe(
			nil
		)
		expect(gundan.jotai).toBe("Zoen")
		expect(gundan.saihensaki).toBe(nil)
		expect(gundan.yobihei).toBe(50)
		expect(state.kiroku.chudan.TJonin).toBe(nil)
		-- 安全な場所で待たずに、再起した時から増援を出せる
		expect(Gundan.zoen(state, "TJonin", "TJoninZoen1", 5)).toBe(5)
		-- 増援で進む間に再起はしない
		local health, failure = Gundan.saiki(state, "TJonin", "TKyoten", 1000, nil, PARAMS)
		expect(health).toBe(nil)
		expect(failure).toBe("NotSaikimachi")
		expectKensaOk(state)
	end
)

test(
	"再起の後の増援は予備兵を超えずに出し、予備兵が尽きたら途中の兵数で健在に戻る（合流中の増援がある間は突撃に移らない）",
	function()
		local state = newState()
		local gundan = getOf(state, "MJonin")
		expect(Gundan.addButai(state, "MJonin", "Fukuhei1", 42)).toBe(42)
		expect(Gundan.gekiha(state, "MJonin", -45)).toBe("Saikimachi")
		expect(Gundan.saiki(state, "MJonin", "MKyoten", 0, nil, PARAMS)).toBe(0.5)
		expect(gundan.yobihei).toBe(8)
		expect(gundan.jotai).toBe("Zoen")
		expect(Gundan.zoen(state, "MJonin", "MJoninZoen1", 5)).toBe(5)
		expect(Gundan.zoen(state, "MJonin", "MJoninZoen2", 5)).toBe(3)
		expect(gundan.yobihei).toBe(0)
		expect(gundan.jotai).toBe("Zoen")
		expect(Gundan.zoen(state, "MJonin", "MJoninZoen3", 5)).toBe(0)
		-- 上忍なしで残った部隊 MJonin とは別の部隊を作る
		expect(Gundan.gouryu(state, "MJoninZoen1")).toEqual({
			butai = "MJoninSaihen1",
			zoen = "MJoninZoen1",
			amount = 5,
			created = true,
		})
		expect(Gundan.gouryu(state, "MJoninZoen2")).toEqual({
			butai = "MJoninSaihen1",
			zoen = "MJoninZoen2",
			amount = 3,
			created = false,
		})
		expect(gundan.jotai).toBe("Kenzai")
		expect(gundan.heisu.MJoninSaihen1).toBe(8)
		expect(gundan.heisu.MJonin).toBe(30)
		expect(gundan.saihensaki).toBe(nil)
		expectKensaOk(state)
	end
)

test(
	"上忍だけ無限に再起しない（再起のたびに予備兵から損耗を払い、予備兵が尽きたら再起しない）",
	function()
		local state = newState()
		local gundan = getOf(state, "TJonin")
		local now = 0
		local count = 0
		while true do
			Gundan.gekiha(state, "TJonin", now)
			now += PARAMS.SaikiDelay
			local health = Gundan.saiki(state, "TJonin", "TKyoten", now, nil, PARAMS)
			if not health then
				break
			end
			count += 1
			assert(count <= 100, "再起が止まらない")
		end
		expect(count).toBe(6)
		expect(gundan.sonmo.Saiki).toBe(60)
		expect(gundan.yobihei).toBe(0)
		expect(gundan.jotai).toBe("Saikimachi")
		expect(gundan.reason).toBe("NoYobihei")
		-- 上忍なしで残った部隊が尽きたら退場
		Gundan.sonmo(state, "TJonin", 30)
		expect(gundan.jotai).toBe("Taijo")
		-- 予備兵が損耗に足りなければ残り全部を払って再起し、次は再起しない。損耗が 0 の値でも 1 として払う
		local zero = table.clone(PARAMS)
		zero.SaikiSonmo = 0
		local other = newState()
		local small = getOf(other, "MJonin")
		expect(Gundan.hoju(other, "MJonin", 57)).toBe(57)
		expect(Gundan.gekiha(other, "MJonin", 0)).toBe("Saikimachi")
		expect(Gundan.saiki(other, "MJonin", "MKyoten", 45, nil, PARAMS)).toBe(0.5)
		expect(small.sonmo.Saiki).toBe(3)
		-- 再起の損耗で予備兵が尽きたら、再起先にとどまらず突撃に移る（再起先の記録は残る）
		expect(small.jotai).toBe("Totsugeki")
		expect(small.saihensaki).toBe(nil)
		local record = other.kiroku.saki[#other.kiroku.saki]
		expect(record.kyoten).toBe("MKyoten")
		expect(record.saiki).toBe(true)
		Gundan.gekiha(other, "MJonin", 50)
		local again, failure = Gundan.saiki(other, "MJonin", "MKyoten", 95, nil, zero)
		expect(again).toBe(nil)
		expect(failure).toBe("NoYobihei")
		local third = newState()
		expect(Gundan.hoju(third, "MJonin", 58)).toBe(58)
		Gundan.gekiha(third, "MJonin", 0)
		expect(Gundan.saiki(third, "MJonin", "MKyoten", 45, nil, zero)).toBe(0.5)
		expect(getOf(third, "MJonin").sonmo.Saiki).toBe(1)
		expectKensaOk(state)
		expectKensaOk(other)
		expectKensaOk(third)
	end
)

test(
	"再起先が無ければ再起せず、理由を残す（次に再起先が決まれば再起する）",
	function()
		local state = newState()
		local gundan = getOf(state, "MJonin")
		Gundan.gekiha(state, "MJonin", 0)
		local health, failure = Gundan.saiki(state, "MJonin", nil, 60, "Kiken", PARAMS)
		expect(health).toBe(nil)
		expect(failure).toBe("NoDestination")
		expect(gundan.reason).toBe("Kiken")
		expect(gundan.yobihei).toBe(60)
		expect(Gundan.saiki(state, "MJonin", "MHonjin", 62, nil, PARAMS)).toBe(0.5)
		expect(gundan.reason).toBe(nil)
		-- 戻った拠点は記録に残し、再編先にはしない（増援で進む）
		expect(gundan.saihensaki).toBe(nil)
		expect(gundan.jotai).toBe("Zoen")
		local record = state.kiroku.saki[#state.kiroku.saki]
		expect(record.kyoten).toBe("MHonjin")
		expect(record.saiki).toBe(true)
	end
)

test(
	"撃破を二重に数えない（再起待ちの軍団にもう一度撃破を知らせても、待ちの始まりは変わらない）",
	function()
		local state = newState()
		local gundan = getOf(state, "TJonin")
		expect(Gundan.gekiha(state, "TJonin", 10)).toBe("Saikimachi")
		expect(Gundan.gekiha(state, "TJonin", 30)).toBe("Saikimachi")
		expect(gundan.gekihaAt).toBe(10)
		expect(Gundan.isSaikiReady(gundan, 55, PARAMS)).toBe(true)
		expect(Gundan.gekiha(state, "Nai", 0)).toBe(nil)
	end
)

test(
	"健在の上忍が率いる部隊を外すと、補充へ帰らずに増援（予備兵がある）。撃破の後に残った部隊を外しても状態は変わらない",
	function()
		local state = newState()
		local teki = getOf(state, "TJonin")
		-- 率いていない部隊（伏兵部隊）を外しても健在のまま
		expect(Gundan.addButai(state, "TJonin", "Fukuhei1", 10)).toBe(10)
		expect(Gundan.removeButai(state, "Fukuhei1", "Henkyaku")).toBe(10)
		expect(teki.jotai).toBe("Kenzai")
		-- 率いる部隊が尽きて外れたら、上忍は増援へ（予備兵はそのまま。#181 の PM判断 2026-10-23 00:38。前は帰還）
		expect(Gundan.douki(state, "TJonin", 0)).toBe(30)
		expect(Gundan.removeButai(state, "TJonin", "Haiso")).toBe(0)
		expect(teki.jotai).toBe("Zoen")
		expect(teki.butai).toBe(nil)
		expect(teki.saihensaki).toBe(nil)
		expect(teki.yobihei).toBe(60)
		-- 上忍が撃破された後に残った部隊は、外しても再起待ちのまま
		local mikata = getOf(state, "MJonin")
		Gundan.gekiha(state, "MJonin", 0)
		expect(Gundan.removeButai(state, "MJonin", "Haiso")).toBe(30)
		expect(mikata.jotai).toBe("Saikimachi")
		expect(mikata.sonmo.Haiso).toBe(30)
		expectKensaOk(state)
	end
)

test(
	"首領の軍団は首領の撃破でも状態を変えず、残兵力が 0 でも退場しない（総兵力 0 で勝敗を作らない）",
	function()
		local state = newState()
		local shuryo = getOf(state, "TShuryo")
		expect(Gundan.gekiha(state, "TShuryo", 0)).toBe("Kenzai")
		expect(shuryo.gekihaAt).toBe(nil)
		expect(Gundan.kanraku(state, "THonjin", "Tekigun", { "TShuryo" })).toBe(40 + 80)
		expect(Gundan.zanheiryokuOf(shuryo)).toBe(0)
		expect(shuryo.jotai).toBe("Kenzai")
		expect(Gundan.setSaihensaki(state, "TShuryo", "TKyoten")).toBe("Kenzai")
		expect(Gundan.saihenStep(state, "TShuryo", 0, true, PARAMS)).toBe(nil)
		-- 敵軍の全軍団を 0 にしても、帳簿は勝敗を返さない（状態が変わるだけ）
		Gundan.kanraku(state, "TKyoten", "Tekigun", {})
		Gundan.hoju(state, "TJonin", 60)
		Gundan.sonmo(state, "TJonin", 90)
		expect(Gundan.soheiryokuOf(state, "Tekigun")).toBe(0)
		expect(getOf(state, "TJonin").jotai).toBe("Kenzai")
		expectKensaOk(state)
	end
)

test(
	"守備の軍団は残兵力が 0 になったら退場し、上忍の軍団の状態には移らない",
	function()
		local state = newState()
		local shubi = getOf(state, "ShubiMKyoten")
		expect(Gundan.addButai(state, "ShubiMKyoten", "ShubiMKyoten1", 90)).toBe(90)
		expect(Gundan.removeButai(state, "ShubiMKyoten1", "Haiso")).toBe(90)
		expect(shubi.jotai).toBe("Taijo")
		expect(Gundan.gekiha(state, "ShubiMKyoten", 0)).toBe("Taijo")
		expect(Gundan.setSaihensaki(state, "ShubiMKyoten", "MKyoten")).toBe("Taijo")
		expect(Gundan.addButai(state, "ShubiMKyoten", "ShubiMKyoten2", 5)).toBe(0)
		expectKensaOk(state)
	end
)

test("様子（describe）は帳簿の数と状態をそのまま出す", function()
	local state = newState()
	Gundan.gekiha(state, "TJonin", 0)
	local description = Gundan.describe(getOf(state, "TJonin"))
	expect(description.genzaihei).toBe(30)
	expect(description.yobihei).toBe(60)
	expect(description.zanheiryoku).toBe(90)
	expect(description.shoki).toBe(90)
	expect(description.teiin).toBe(30)
	expect(description.jotai).toBe("Saikimachi")
	expect(description.hikiiru).toBe(nil)
	expect(description.butai).toEqual({ TJonin = 30 })
end)

test(
	"Config の Gundan 節: 再起の損耗と再編の兵数は 1 以上、間隔と待ち（再編中断の危険の秒数も）と動き出しの距離は正、体力の割合は 0 より大きく 1 以下",
	function()
		local params = Config.Gundan
		expect(params.YobiheiRate >= 0).toBe(true)
		expect(params.SaihenInterval > 0).toBe(true)
		expect(params.SaihenHeisu >= 1 and params.SaihenHeisu == math.floor(params.SaihenHeisu)).toBe(true)
		expect(params.SaikiDelay > 0).toBe(true)
		expect(params.SaikiSonmo >= 1 and params.SaikiSonmo == math.floor(params.SaikiSonmo)).toBe(true)
		expect(params.SaikiHealth > 0 and params.SaikiHealth <= 1).toBe(true)
		expect(params.ChudanKikenTime > 0).toBe(true)
		expect(params.IdoKyori > 0).toBe(true)
	end
)

test(
	"再起した上忍の体力は上限の 100%（Config の Gundan 節の SaikiHealth 1。#181 の PM判断 2026-10-21 20:14）で、兵数は満たさない",
	function()
		expect(Config.Gundan.SaikiHealth).toBe(1)
		local state = newState()
		local gundan = getOf(state, "TJonin")
		expect(Gundan.gekiha(state, "TJonin", 0)).toBe("Saikimachi")
		-- 待ちの秒数・損耗も Config の値（45 秒・最大 10）のまま
		expect(select(2, Gundan.saiki(state, "TJonin", "TKyoten", Config.Gundan.SaikiDelay - 1))).toBe("TooEarly")
		expect(Gundan.saiki(state, "TJonin", "TKyoten", Config.Gundan.SaikiDelay)).toBe(1)
		expect(gundan.sonmo.Saiki).toBe(Config.Gundan.SaikiSonmo)
		-- 戻った上忍は部隊を率いず、上忍なしで残った部隊も、新しい部隊も満たさない（兵は増援で予備兵から出す）
		expect(gundan.butai).toBe(nil)
		expect(gundan.heisu).toEqual({ TJonin = 30 })
		expect(gundan.jotai).toBe("Zoen")
		expectKensaOk(state)
	end
)

-- 最新の PM判断（2026-10-21・帳簿試作の次段階）の会計

test(
	"伏兵は同じ軍団の予備兵から最大 20 を出し、戦闘中に潜んだまま外したら生き残りだけを同じ軍団へ戻す（総兵力は損耗の分だけ減る）",
	function()
		local state = newState()
		local before = totalsOf(state)
		local moto = getOf(state, "TJonin")
		expect(Gundan.fukuhei(state, "Tekigun", "TJoninChara", "Fukuhei1", 20)).toBe(20)
		expect(moto.yobihei).toBe(40)
		expect(Gundan.ofButai(state, "Fukuhei1")).toBe(moto)
		expect(totalsOf(state)).toEqual(before)
		-- 潜んだまま 6 が倒れ、戦闘中に外したら残りの 14 だけを予備兵へ戻す
		expect(Gundan.douki(state, "Fukuhei1", 14)).toBe(6)
		expect(Gundan.removeButai(state, "Fukuhei1", "Henkyaku")).toBe(14)
		expect(moto.yobihei).toBe(54)
		expect(moto.sonmo.Sento).toBe(6)
		expect(totalsOf(state)).toEqual({ before[1], before[2] - 6 })
		-- 首領の軍団もほかの軍団も増えない
		expect(getOf(state, "TShuryo").yobihei).toBe(80)
		expect(state.kiroku.fuhatsu).toBe(0)
		expect(state.kiroku.fuseigo).toEqual({})
		expectKensaOk(state)
	end
)

test(
	"伏兵の出所の予備兵が 0 なら不発（NoYobihei）で、部隊を入れず、ほかの軍団から出さない。不発の回数を数える",
	function()
		local state = newState()
		expect(Gundan.hoju(state, "TJonin", 60)).toBe(60)
		local before = totalsOf(state)
		local moved, failure = Gundan.fukuhei(state, "Tekigun", "TJoninChara", "Fukuhei1", 20)
		expect(moved).toBe(0)
		expect(failure).toBe("NoYobihei")
		expect(Gundan.ofButai(state, "Fukuhei1")).toBe(nil)
		expect(getOf(state, "TShuryo").yobihei).toBe(80)
		expect(state.kiroku.fuhatsu).toBe(1)
		expect(totalsOf(state)).toEqual(before)
		-- 足りなければある分だけ出す
		local other = newState()
		expect(Gundan.hoju(other, "MShuryo", 75)).toBe(75)
		expect(Gundan.fukuhei(other, "Mikatagun", nil, "Fukuhei1", 20)).toBe(5)
		expect(getOf(other, "MShuryo").yobihei).toBe(0)
		expectKensaOk(state)
		expectKensaOk(other)
	end
)

test(
	"プレイヤーの伏兵は首領の軍団から出し、NPC の所属が分からないか退場していたら首領の軍団へ振り替えず、所属不整合として記録する",
	function()
		local state = newState()
		local before = totalsOf(state)
		-- プレイヤー（キャラクター ID なし）は味方軍の首領の軍団から
		expect(Gundan.fukuhei(state, "Mikatagun", nil, "Fukuhei1", 20)).toBe(20)
		expect(Gundan.ofButai(state, "Fukuhei1")).toBe(getOf(state, "MShuryo"))
		-- 帳簿に無い上忍は出さない
		local moved, failure = Gundan.fukuhei(state, "Tekigun", "Nazo", "Fukuhei2", 20)
		expect(moved).toBe(0)
		expect(failure).toBe("Fuseigo")
		expect(Gundan.ofButai(state, "Fukuhei2")).toBe(nil)
		-- 退場した上忍の軍団からも、首領の軍団からも出さない
		local tJonin = getOf(state, "TJonin")
		expect(Gundan.hoju(state, "TJonin", 60)).toBe(60)
		expect(Gundan.douki(state, "TJonin", 0)).toBe(90)
		expect(Gundan.gekiha(state, "TJonin", 0)).toBe("Taijo")
		expect(tJonin.jotai).toBe("Taijo")
		local tShuryo = getOf(state, "TShuryo").yobihei
		expect(select(2, Gundan.fukuhei(state, "Tekigun", "TJoninChara", "Fukuhei3", 20))).toBe("Fuseigo")
		expect(getOf(state, "TShuryo").yobihei).toBe(tShuryo)
		expect(#state.kiroku.fuseigo).toBe(2)
		expect(state.kiroku.fuhatsu).toBe(0)
		expect(totalsOf(state)).toEqual({ before[1], before[2] - 90 })
		expectKensaOk(state)
	end
)

for _, gun in Gun.list do
	local p = prefixOf(gun)
	local id = `{p}Jonin`

	test(
		`{gun}: 現在兵あり・予備兵 0 で上忍が倒れたら、退場にせず「再起待ち・予備兵なし」で、残った部隊は軍団に残る`,
		function()
			local state = newState()
			local gundan = getOf(state, id)
			-- 予備兵を補充で使い切る（部隊は 90）
			expect(Gundan.hoju(state, id, 60)).toBe(60)
			expect(Gundan.douki(state, id, 70)).toBe(20)
			local jotai, counted = Gundan.gekiha(state, id, 100)
			expect(jotai).toBe("Saikimachi")
			expect(counted).toBe(true)
			expect(gundan.reason).toBe("NoYobihei")
			-- 残った部隊は上忍なしで同じ軍団の現在兵に残り、予備兵へ移さない
			expect(gundan.butai).toBe(nil)
			expect(gundan.heisu[id]).toBe(70)
			expect(gundan.yobihei).toBe(0)
			expect(Gundan.zanheiryokuOf(gundan)).toBe(70)
			-- 45 秒たっても再起しない（予備兵が無い）
			expect(Gundan.isSaikiReady(gundan, 200, PARAMS)).toBe(false)
			expect(select(2, Gundan.saiki(state, id, `{p}Kyoten`, 200, nil, PARAMS))).toBe("NoYobihei")
			expect(gundan.jotai).toBe("Saikimachi")
			-- 予備兵なしの再起待ちの時間を記録する
			Gundan.kirokuStep(state, {}, 100)
			Gundan.kirokuStep(state, {}, 130)
			expect(state.kiroku.noYobihei[id]).toBe(30)
			-- 残った部隊が尽きたら退場し、記録はそこで止まる
			expect(Gundan.douki(state, id, 0)).toBe(70)
			expect(gundan.jotai).toBe("Taijo")
			Gundan.kirokuStep(state, {}, 160)
			expect(state.kiroku.noYobihei[id]).toBe(30)
			expectKensaOk(state)
		end
	)

	test(
		`{gun}: 撃破は実際の撃破ごとに1回だけ数え、重ねての知らせ・再起では数えない。再起の後も旧部隊は同じ軍団の内数`,
		function()
			local state = newState()
			local gundan = getOf(state, id)
			expect(Gundan.douki(state, id, 12)).toBe(18)
			local first, counted = Gundan.gekiha(state, id, 0)
			expect(first).toBe("Saikimachi")
			expect(counted).toBe(true)
			-- 二重の知らせは数えない
			expect(select(2, Gundan.gekiha(state, id, 1))).toBe(false)
			expect(select(2, Gundan.gekiha(state, id, 2))).toBe(false)
			-- 再起しても撃破には数えず、旧部隊の 12 は同じ軍団の現在兵に残る
			expect(Gundan.saiki(state, id, `{p}Kyoten`, 45, nil, PARAMS)).toBe(0.5)
			expect(gundan.heisu[id]).toBe(12)
			expect(gundan.yobihei).toBe(50)
			-- 増援は予備兵から出し、合流で作る部隊は旧部隊とは別の部隊 ID
			expect(Gundan.zoen(state, id, `{id}Zoen1`, 5)).toBe(5)
			local move = Gundan.gouryu(state, `{id}Zoen1`) :: Gundan.GouryuMove
			expect(move.created).toBe(true)
			expect(move.butai).toBe(`{id}Saihen1`)
			expect(Gundan.genzaiheiOf(gundan)).toBe(12 + 5)
			-- 再起した上忍が倒れたら、新しい撃破として数える
			local again, countedAgain = Gundan.gekiha(state, id, 60)
			expect(again).toBe("Saikimachi")
			expect(countedAgain).toBe(true)
			expect(gundan.saikiCount).toBe(1)
			expectKensaOk(state)
		end
	)
end

test(
	"陥落でまとめて減った量（敗走と陥落）と時刻を記録し、取った軍の守備は首領の軍団の予備兵から作り、尽きた間を守備を作れない時間に数える",
	function()
		local state = newState()
		-- 敵軍の守備の軍団の部隊 20 を拠点に置いてから陥落させる
		expect(Gundan.addButai(state, "ShubiTKyoten", "ShubiTKyoten1", 20)).toBe(20)
		expect(Gundan.canCreateShubi(state, "TKyoten", "Tekigun")).toBe(true)
		expect(Gundan.kanraku(state, "TKyoten", "Tekigun", { "ShubiTKyoten1" }, 30)).toBe(20 + 70)
		expect(state.kiroku.kanraku).toEqual({
			{ kyoten = "TKyoten", gun = "Tekigun", at = 30, haiso = 20, kanraku = 70 },
		})
		-- 取った味方軍は首領の軍団の予備兵から守備を作れる（#134 の PM判断 2026-10-24 JST）。敵軍の守備の軍団は予備兵を失った
		expect(Gundan.canCreateShubi(state, "TKyoten", "Mikatagun")).toBe(true)
		expect((Gundan.hojuMotoOf(state, "TKyoten", "Mikatagun") :: Gundan.Gundan).id).toBe("MShuryo")
		expect(Gundan.canCreateShubi(state, "TKyoten", "Tekigun")).toBe(false)
		-- 首領の軍団に予備兵がある間は数えず、尽きた間を数える。陥落したことの無い拠点は数えない
		Gundan.kirokuStep(state, { TKyoten = "Mikatagun", MKyoten = "Mikatagun" }, 30)
		Gundan.kirokuStep(state, { TKyoten = "Mikatagun", MKyoten = "Mikatagun" }, 50)
		expect(state.kiroku.shubiFuka).toEqual({})
		expect(Gundan.sonmoYobihei(state, "MShuryo", 80)).toBe(80)
		Gundan.kirokuStep(state, { TKyoten = "Mikatagun", MKyoten = "Mikatagun" }, 70)
		expect(state.kiroku.shubiFuka).toEqual({ TKyoten = 20 })
		-- 敵軍が取り返したら、敵軍の首領の軍団の予備兵から作れる（陥落で予備兵を失った守備の軍団には頼らない）
		Gundan.kanraku(state, "TKyoten", "Mikatagun", {}, 70)
		expect((Gundan.hojuMotoOf(state, "TKyoten", "Tekigun") :: Gundan.Gundan).id).toBe("TShuryo")
		Gundan.kirokuStep(state, { TKyoten = "Tekigun", MKyoten = "Mikatagun" }, 85)
		expect(state.kiroku.shubiFuka).toEqual({ TKyoten = 20 })
		-- 守備の軍団が残っている拠点は、その守備の軍団で作れる
		expect(Gundan.canCreateShubi(state, "MKyoten", "Mikatagun")).toBe(true)
		expect((Gundan.hojuMotoOf(state, "MKyoten", "Mikatagun") :: Gundan.Gundan).id).toBe("ShubiMKyoten")
		expectKensaOk(state)
	end
)

test(
	"取った拠点の守備は取った軍の首領の軍団の予備兵から移すだけで、総兵力は変わらず、元の所属の軍団の兵と予備兵に当てない（#134 の PM判断 2026-10-24 JST）",
	function()
		local state = newState()
		local before = totalsOf(state)
		-- 敵軍の守備の軍団の部隊 30 のうち 25 が範囲の中で敗走し、5 は範囲の外に残る
		expect(Gundan.addButai(state, "ShubiTKyoten", "ShubiTKyoten1", 25)).toBe(25)
		expect(Gundan.addButai(state, "ShubiTKyoten", "ShubiTKyotenSoto", 5)).toBe(5)
		expect(Gundan.kanraku(state, "TKyoten", "Tekigun", { "ShubiTKyoten1" }, 10)).toBe(25 + 60)
		local afterKanraku = totalsOf(state)
		expect(afterKanraku).toEqual({ before[1], before[2] - 85 })
		-- 味方軍が守備の部隊を作る。首領の軍団の予備兵から移すだけで、味方軍の総兵力は変わらない
		local moto = Gundan.hojuMotoOf(state, "TKyoten", "Mikatagun") :: Gundan.Gundan
		expect(moto.id).toBe("MShuryo")
		expect(Gundan.addButai(state, moto.id, "ShubiTKyoten2", 10)).toBe(10)
		expect(getOf(state, "MShuryo").yobihei).toBe(70)
		expect((Gundan.ofButai(state, "ShubiTKyoten2") :: Gundan.Gundan).id).toBe("MShuryo")
		-- 欠けた分の補充も首領の軍団の予備兵から
		expect(Gundan.sonmo(state, "ShubiTKyoten2", 3)).toBe(3)
		expect(Gundan.hoju(state, "ShubiTKyoten2", 3)).toBe(3)
		expect(getOf(state, "MShuryo").yobihei).toBe(67)
		expect(totalsOf(state)).toEqual({ before[1] - 3, afterKanraku[2] })
		-- 敵軍の元の守備の軍団は、範囲の外に残った 5 だけで予備兵は 0 のまま（取った軍へ移らない）
		local moto0 = getOf(state, "ShubiTKyoten")
		expect({ Gundan.genzaiheiOf(moto0), moto0.yobihei }).toEqual({ 5, 0 })
		expect(Gundan.canCreateShubi(state, "TKyoten", "Tekigun")).toBe(false)
		-- 首領の軍団の予備兵は、取った拠点を失っても陥落で失わない（範囲の中の守備の部隊の残りだけが敗走する）
		expect(Gundan.kanraku(state, "TKyoten", "Mikatagun", { "ShubiTKyoten2" }, 40)).toBe(10)
		expect(getOf(state, "MShuryo").yobihei).toBe(67)
		expect(getOf(state, "MShuryo").sonmo.Haiso).toBe(10)
		expect(getOf(state, "MShuryo").sonmo.Kanraku).toBe(0)
		expect(getOf(state, "MShuryo").jotai).toBe("Kenzai")
		-- 取り返した敵軍は、敵軍の首領の軍団の予備兵から作る
		expect((Gundan.hojuMotoOf(state, "TKyoten", "Tekigun") :: Gundan.Gundan).id).toBe("TShuryo")
		-- 手放した味方軍の首領の軍団は、その拠点の守備を出す軍団ではなくなる
		expect(Gundan.hojuMotoOf(state, "TKyoten", "Mikatagun")).toBe(nil)
		expectKensaOk(state)
	end
)

test(
	"首領の軍団の予備兵が尽きていれば、取った拠点の守備は作れない（無償の兵は出さない）",
	function()
		local state = newState()
		Gundan.kanraku(state, "TKyoten", "Tekigun", {}, 0)
		expect(Gundan.sonmoYobihei(state, "MShuryo", 80)).toBe(80)
		expect(Gundan.canCreateShubi(state, "TKyoten", "Mikatagun")).toBe(false)
		expect(Gundan.addButai(state, "MShuryo", "ShubiTKyoten1", 10)).toBe(0)
		expect(Gundan.ofButai(state, "ShubiTKyoten1")).toBe(nil)
		expectKensaOk(state)
	end
)

test(
	"再起先は、兵站線につながり安全な通常拠点のうち本陣に近いもの、無ければ安全な本陣、どちらも無ければ理由",
	function()
		local function kouho(
			id: string,
			gun: Gun.Gun,
			honjin: boolean,
			anzen: boolean,
			renketsu: boolean,
			kyori: number
		)
			return { id = id, gun = gun, honjin = honjin, anzen = anzen, renketsu = renketsu, kyori = kyori }
		end
		local list = {
			kouho("Honjin", "Tekigun", true, true, true, 0),
			kouho("Toi", "Tekigun", false, true, true, 300),
			kouho("Chikai", "Tekigun", false, true, true, 100),
			kouho("Kiken", "Tekigun", false, false, true, 50),
			kouho("Koritsu", "Tekigun", false, true, false, 40),
			kouho("Teki", "Mikatagun", false, true, true, 10),
		}
		expect(Gundan.saikisakiOf(list, "Tekigun")).toBe("Chikai")
		expect(Gundan.saikisakiOf({ list[1], list[4], list[5] }, "Tekigun")).toBe("Honjin")
		expect(select(2, Gundan.saikisakiOf({ list[4] }, "Tekigun"))).toBe("Kiken")
		expect(select(2, Gundan.saikisakiOf({ list[6] }, "Tekigun"))).toBe("NoCandidate")
		-- 再起先の候補の並び（#366）: 並びの先頭から、自分の軍のもので安全な最初の拠点。兵站線と本陣からの距離は見ない
		expect(Gundan.saikisakiOf(list, "Tekigun", { "Toi", "Chikai" })).toBe("Toi")
		expect(Gundan.saikisakiOf(list, "Tekigun", { "Koritsu", "Toi" })).toBe("Koritsu")
		-- 危険な拠点・相手の軍の拠点・一覧に無い拠点は飛ばして、次の候補
		expect(Gundan.saikisakiOf(list, "Tekigun", { "Kiken", "Teki", "Nai", "Toi" })).toBe("Toi")
		-- 本陣も候補にできる
		expect(Gundan.saikisakiOf(list, "Tekigun", { "Honjin", "Toi" })).toBe("Honjin")
		-- どれも使えなければ今までどおりの選び方に落ちる（理由も）。空の並びと並びなしは同じ
		expect(Gundan.saikisakiOf(list, "Tekigun", { "Kiken", "Teki" })).toBe("Chikai")
		expect(Gundan.saikisakiOf(list, "Tekigun", {})).toBe("Chikai")
		expect(select(2, Gundan.saikisakiOf({ list[4] }, "Tekigun", { "Kiken" }))).toBe("Kiken")
		expect(select(2, Gundan.saikisakiOf({ list[6] }, "Tekigun", { "Teki" }))).toBe("NoCandidate")
	end
)

test(
	"伊賀1・軍団の帳簿の開始時の帳簿は、伊賀1の敵軍の倍率（#134 の PM判断 2026-10-24）を掛けない前の値のまま"
		.. "（味方軍 630・敵軍 1125・差 -495）で、味方軍は通常の伊賀1と同じ",
	function()
		local iga1 = Gundan.forStage("Iga1", PARAMS) :: Gundan.State
		local state, problems = Gundan.forStage("Iga1Gundan", PARAMS)
		expect(problems).toEqual({})
		local gundan = state :: Gundan.State
		expect(totalsOf(gundan)).toEqual({ 630, 1125 })
		expect(Gundan.soheiryokuOf(gundan, "Mikatagun")).toBe(Gundan.soheiryokuOf(iga1, "Mikatagun"))
		expect(Gundan.saText(Gundan.saOf(gundan))).toBe("-495")
		expect(rowsOf(gundan)).toEqual({
			Mikata1 = { "Mikatagun", "Jonin", "ShikenJonin3", "-", 36, 72 },
			Mikata2 = { "Mikatagun", "Shuryo", "Hayate", "IgaHonjin", 48, 96 },
			Mikata3 = { "Mikatagun", "Jonin", "ShikenJonin6", "-", 36, 72 },
			Teki1 = { "Tekigun", "Jonin", "Aun", "-", 45, 90 },
			Teki2 = { "Tekigun", "Jonin", "Karma", "-", 45, 90 },
			Teki3 = { "Tekigun", "Shuryo", "Atoza", "FumaHonjin", 60, 120 },
			Teki4 = { "Tekigun", "Shubi", "-", "Gakeshita", 30, 60 },
			Teki5 = { "Tekigun", "Shubi", "-", "Kawakami", 30, 60 },
			Teki6 = { "Tekigun", "Jonin", "ShikenJonin4", "-", 45, 90 },
			Teki7 = { "Tekigun", "Shubi", "-", "Gakeue", 30, 60 },
			Teki8 = { "Tekigun", "Shubi", "-", "Chufuku", 30, 60 },
			Teki9 = { "Tekigun", "Shubi", "-", "Suigen", 30, 60 },
			ShubiMonzen = { "Mikatagun", "Shubi", "-", "Monzen", 0, 90 },
			ShubiChikurin = { "Mikatagun", "Shubi", "-", "Chikurin", 0, 90 },
			ShubiKawabe = { "Mikatagun", "Shubi", "-", "Kawabe", 0, 90 },
			ShubiFumoto = { "Tekigun", "Shubi", "-", "Fumoto", 0, 90 },
		})
		expect(uchiwakeOf(gundan)).toEqual({
			Mikatagun = { haichi = 120, yobihei = 510 },
			Tekigun = { haichi = 345, yobihei = 780 },
		})
		expect(getOf(gundan, "Teki1").saihenMax).toBe(45)
		expectKensaOk(gundan)
	end
)

test(
	"予備兵の損耗（窓口の確認用）は予備兵を超えず、損耗に数えて総兵力を減らす",
	function()
		local state = newState()
		local before = totalsOf(state)
		expect(Gundan.sonmoYobihei(state, "TJonin", 25)).toBe(25)
		expect(Gundan.sonmoYobihei(state, "TJonin", 100)).toBe(35)
		expect(Gundan.sonmoYobihei(state, "TJonin", 1)).toBe(0)
		expect(Gundan.sonmoYobihei(state, "Nai", 1)).toBe(0)
		expect(getOf(state, "TJonin").sonmo.Sento).toBe(60)
		expect(totalsOf(state)).toEqual({ before[1], before[2] - 60 })
		-- 部隊の無い守備の軍団は、予備兵が尽きたら退場する
		expect(Gundan.sonmoYobihei(state, "ShubiMKyoten", 90)).toBe(90)
		expect(getOf(state, "ShubiMKyoten").jotai).toBe("Taijo")
		expectKensaOk(state)
	end
)

test(
	"伊賀1・軍団の帳簿で、試験の上忍1の軍団が損耗→増援→合流→撃破→再起→増援→合流→退場と進み、総兵力は損耗でだけ減る",
	function()
		local state = Gundan.forStage("Iga1Gundan", PARAMS) :: Gundan.State
		local gundan = getOf(state, "Teki1")
		local tekigun = function()
			return Gundan.soheiryokuOf(state, "Tekigun")
		end
		-- 損耗（交戦で 20 減る）
		expect(Gundan.douki(state, "Teki1", 25)).toBe(20)
		expect(tekigun()).toBe(1105)
		-- 部隊喪失で、補充へ帰らずに増援（#181 の PM判断 2026-10-23 00:38）
		expect(Gundan.douki(state, "Teki1", 0)).toBe(25)
		expect(Gundan.removeButai(state, "Teki1", "Haiso")).toBe(0)
		expect(gundan.jotai).toBe("Zoen")
		expect(tekigun()).toBe(1080)
		-- 増援を 5 ずつ出して合流させ、定員の 45 まで立て直す。増援では総兵力は変わらない
		local bin = 0
		while Gundan.genzaiheiOf(gundan) < gundan.saihenMax do
			bin += 1
			local zoenId = `Teki1Zoen{bin}`
			expect(Gundan.zoen(state, "Teki1", zoenId, 5)).toBe(5)
			expect(tekigun()).toBe(1080)
			expect(Gundan.gouryu(state, zoenId) ~= nil).toBe(true)
		end
		expect(bin).toBe(9)
		expect(gundan.jotai).toBe("Kenzai")
		expect(gundan.heisu).toEqual({ Teki1 = 45 })
		expect(gundan.yobihei).toBe(45)
		expect(tekigun()).toBe(1080)
		-- 撃破で再起待ち（部隊 45 は上忍なしで残る）
		local jotai, counted = Gundan.gekiha(state, "Teki1", 100)
		expect(jotai).toBe("Saikimachi")
		expect(counted).toBe(true)
		-- 再起で予備兵から 10 の損耗
		expect(Gundan.saiki(state, "Teki1", "Fumoto", 145, nil, PARAMS)).toBe(0.5)
		expect(tekigun()).toBe(1070)
		-- 再起先で再編せず、増援で進む（#181 の PM判断 2026-10-23 20:00）。増援の合流で作る部隊は旧部隊と別の部隊で、
		-- 予備兵の 35 が尽きたところで健在のまま止まる
		expect(gundan.jotai).toBe("Zoen")
		local created: { string } = {}
		while gundan.yobihei > 0 do
			bin += 1
			local zoenId = `Teki1Zoen{bin}`
			expect(Gundan.zoen(state, "Teki1", zoenId, 5)).toBe(5)
			local move = Gundan.gouryu(state, zoenId) :: Gundan.GouryuMove
			if move.created then
				table.insert(created, move.butai)
			end
			expect(tekigun()).toBe(1070)
		end
		expect(created).toEqual({ "Teki1Saihen1" })
		expect(gundan.jotai).toBe("Kenzai")
		expect(gundan.heisu).toEqual({ Teki1 = 45, Teki1Saihen1 = 35 })
		expect(gundan.yobihei).toBe(0)
		expect(tekigun()).toBe(1070)
		-- 両方の部隊が尽き、予備兵も無いので上忍は突撃に移る。突撃の上忍が倒れたら退場
		expect(Gundan.douki(state, "Teki1", 0)).toBe(45)
		expect(Gundan.removeButai(state, "Teki1", "Haiso")).toBe(0)
		expect(Gundan.douki(state, "Teki1Saihen1", 0)).toBe(35)
		expect(Gundan.removeButai(state, "Teki1Saihen1", "Haiso")).toBe(0)
		expect(gundan.jotai).toBe("Totsugeki")
		expect(Gundan.gekiha(state, "Teki1", 300)).toBe("Taijo")
		expect(tekigun()).toBe(990)
		expect(gundan.sonmo).toEqual({ Sento = 125, Haiso = 0, Kanraku = 0, Saiki = 10 })
		expect(Gundan.sonmoOf(gundan)).toBe(135)
		expectKensaOk(state)
	end
)

-- 増援（#181 の PM判断 2026-10-23 00:38「補充へ帰らず、増援が将へ駆けつける」）。両軍で、部隊を失った生存将は補充へ帰らず、
-- 予備兵から出した増援が合流する。増援は出した時から現在兵の内数で、合流で数え直さず、合流する前に倒れた分だけ損耗で減る

for _, gun in Gun.list do
	local p = prefixOf(gun)
	local id = `{p}Jonin`
	local kyoten = `{p}Kyoten`

	test(
		`{gun}: ② 予備兵ありで部隊を失った上忍は、補充へ帰らずに増援になり、増援が合流したらその兵で率いる部隊を作り直して`
			.. "健在に戻る（予備兵の減りと現在兵の増えが一致し、総兵力は変わらない）",
		function()
			local state = newState()
			local gundan = getOf(state, id)
			expect(Gundan.douki(state, id, 0)).toBe(30)
			local before = Gundan.soheiryokuOf(state, gun)
			expect(Gundan.removeButai(state, id, "Haiso")).toBe(0)
			-- 帰還せず、再編先も持たない
			expect(gundan.jotai).toBe("Zoen")
			expect(gundan.saihensaki).toBe(nil)
			expect(gundan.butai).toBe(nil)
			-- 旧仕様の帰還の関数を呼んでも、帰還・再編に入らない
			expect(Gundan.setSaihensaki(state, id, kyoten, nil, 1)).toBe("Zoen")
			expect(Gundan.tochaku(state, id, 2)).toBe("Zoen")
			expect(Gundan.saihenStep(state, id, 2, true, PARAMS)).toBe(nil)
			expect(Gundan.chudan(state, id, "Kiken", 3)).toBe("Zoen")
			-- 増援の便を出す。予備兵から現在兵へ移すだけで、総兵力は変わらない
			expect(Gundan.zoen(state, id, `{id}Zoen1`, 5)).toBe(5)
			expect(gundan.yobihei).toBe(55)
			expect(Gundan.genzaiheiOf(gundan)).toBe(5)
			expect(Gundan.zoenHeisuOf(gundan)).toBe(5)
			expect(Gundan.isZoen(state, `{id}Zoen1`)).toBe(true)
			expect(gundan.jotai).toBe("Zoen")
			expect(Gundan.soheiryokuOf(state, gun)).toBe(before)
			expectKensaOk(state)
			-- 合流で、その兵から率いる部隊を作り直して健在に戻る（再編の部隊と同じ ID の決め方。配置の部隊 ID を使い直す）
			expect(Gundan.gouryu(state, `{id}Zoen1`)).toEqual({
				butai = id,
				zoen = `{id}Zoen1`,
				amount = 5,
				created = true,
			})
			expect(gundan.jotai).toBe("Kenzai")
			expect(gundan.butai).toBe(id)
			expect(gundan.heisu).toEqual({ [id] = 5 })
			expect(Gundan.zoenHeisuOf(gundan)).toBe(0)
			expect(Gundan.ofButai(state, `{id}Zoen1`)).toBe(nil)
			-- 次の便は率いる部隊へ移す（同じ兵を二重に数えない）
			expect(Gundan.zoen(state, id, `{id}Zoen2`, 5)).toBe(5)
			expect(Gundan.genzaiheiOf(gundan)).toBe(10)
			expect(Gundan.gouryu(state, `{id}Zoen2`)).toEqual({
				butai = id,
				zoen = `{id}Zoen2`,
				amount = 5,
				created = false,
			})
			expect(gundan.heisu[id]).toBe(10)
			expect(gundan.yobihei).toBe(50)
			expect(Gundan.soheiryokuOf(state, gun)).toBe(before)
			-- 合流した増援をもう一度合流させても増えない
			expect(Gundan.gouryu(state, `{id}Zoen2`)).toBe(nil)
			expect(gundan.heisu[id]).toBe(10)
			expectKensaOk(state)
		end
	)

	test(
		`{gun}: 増援の上忍の予備兵も合流中の増援も尽きたら突撃に移り、突撃の上忍に伏兵の返却で予備兵が戻れば増援に戻る`
			.. "（帰還に戻さない）",
		function()
			-- 部隊を失った上忍の予備兵を、上忍の撃破の後に残った部隊の補充で使い切った
			local hoju = newState()
			local a = getOf(hoju, id)
			expect(Gundan.addButai(hoju, id, "Nokori", 10)).toBe(10)
			expect(Gundan.removeButai(hoju, id, "Haiso")).toBe(30)
			expect(a.jotai).toBe("Zoen")
			expect(Gundan.hoju(hoju, "Nokori", 50)).toBe(50)
			expect(a.jotai).toBe("Totsugeki")
			-- 予備兵が尽きても、合流中の増援がある間は増援のまま。その増援が倒れ切ったら突撃
			local transit = newState()
			local b = getOf(transit, id)
			expect(Gundan.removeButai(transit, id, "Haiso")).toBe(30)
			expect(Gundan.zoen(transit, id, "Zoen1", 5)).toBe(5)
			expect(Gundan.sonmoYobihei(transit, id, 55)).toBe(55)
			expect(b.jotai).toBe("Zoen")
			expectKensaOk(transit)
			expect(Gundan.sonmo(transit, "Zoen1", 5)).toBe(5)
			expect(b.jotai).toBe("Totsugeki")
			expectKensaOk(transit)
			expect(Gundan.removeButai(transit, "Zoen1", "Haiso")).toBe(0)
			expect(b.jotai).toBe("Totsugeki")
			-- 予備兵の尽きた増援の上忍に最後の増援が合流したら、その兵で部隊を作って健在に戻り、その部隊も失えば突撃
			local last = newState()
			local c = getOf(last, id)
			expect(Gundan.removeButai(last, id, "Haiso")).toBe(30)
			expect(Gundan.zoen(last, id, "Zoen1", 5)).toBe(5)
			expect(Gundan.sonmoYobihei(last, id, 55)).toBe(55)
			expect(Gundan.gouryu(last, "Zoen1")).toEqual({ butai = id, zoen = "Zoen1", amount = 5, created = true })
			expect(c.jotai).toBe("Kenzai")
			expect(Gundan.removeButai(last, id, "Haiso")).toBe(5)
			expect(c.jotai).toBe("Totsugeki")
			-- 突撃の上忍に、伏兵の返却で予備兵が戻った（増援に戻る。帰還にはしない）
			local henkyaku = newState()
			local d = getOf(henkyaku, id)
			expect(Gundan.addButai(henkyaku, id, "Fukuhei1", 60)).toBe(60)
			expect(Gundan.removeButai(henkyaku, id, "Haiso")).toBe(30)
			expect(d.jotai).toBe("Totsugeki")
			expect(Gundan.removeButai(henkyaku, "Fukuhei1", "Henkyaku")).toBe(60)
			expect(d.jotai).toBe("Zoen")
			expect(d.saihensaki).toBe(nil)
			expect(d.yobihei).toBe(60)
			-- 再起の後に増援の合流で作った部隊を失い、予備兵も無い
			local saiki = newState()
			local e = getOf(saiki, id)
			expect(Gundan.gekiha(saiki, id, 0)).toBe("Saikimachi")
			expect(Gundan.saiki(saiki, id, kyoten, 45, nil, PARAMS)).toBe(0.5)
			expect(e.jotai).toBe("Zoen")
			expect(Gundan.zoen(saiki, id, "Zoen1", 5)).toBe(5)
			expect(Gundan.gouryu(saiki, "Zoen1")).toEqual({
				butai = `{id}Saihen1`,
				zoen = "Zoen1",
				amount = 5,
				created = true,
			})
			expect(Gundan.sonmoYobihei(saiki, id, 45)).toBe(45)
			expect(Gundan.removeButai(saiki, `{id}Saihen1`, "Haiso")).toBe(5)
			expect(e.jotai).toBe("Totsugeki")
			for _, state in { hoju, transit, last, henkyaku, saiki } do
				expectKensaOk(state)
			end
		end
	)

	test(
		`{gun}: 合流する前の増援が倒れたら損耗で減り、将の部隊へ移るのは生き残りだけ（二重に損耗しない・無料で増えない）。`
			.. "倒れ切った増援は合流せず、陥落の範囲の中にいた増援は敗走する",
		function()
			local state = newState()
			local gundan = getOf(state, id)
			expect(Gundan.douki(state, id, 20)).toBe(10)
			local before = Gundan.soheiryokuOf(state, gun)
			-- 健在の上忍の部隊（20）に増援を出す
			expect(Gundan.zoen(state, id, "Zoen1", 5)).toBe(5)
			expect(gundan.jotai).toBe("Kenzai")
			-- 合流する前に2人倒れた（戦場の兵数に合わせる）。同じ値をもう一度渡しても減らさない
			expect(Gundan.douki(state, "Zoen1", 3)).toBe(2)
			expect(Gundan.douki(state, "Zoen1", 3)).toBe(0)
			expect(Gundan.soheiryokuOf(state, gun)).toBe(before - 2)
			-- 将の部隊の兵数は合流するまで変わらない（先取りしない）
			expect(gundan.heisu[id]).toBe(20)
			expect(Gundan.gouryu(state, "Zoen1")).toEqual({ butai = id, zoen = "Zoen1", amount = 3, created = false })
			expect(gundan.heisu[id]).toBe(23)
			expect(Gundan.soheiryokuOf(state, gun)).toBe(before - 2)
			-- 合流した後に外しても、もう帳簿に無いので減らない
			expect(Gundan.removeButai(state, "Zoen1", "Haiso")).toBe(0)
			expect(Gundan.soheiryokuOf(state, gun)).toBe(before - 2)
			-- 倒れ切った増援は合流せず、敗走で外しても 0（二重に損耗しない）
			expect(Gundan.zoen(state, id, "Zoen2", 5)).toBe(5)
			expect(Gundan.sonmo(state, "Zoen2", 5)).toBe(5)
			expect(Gundan.gouryu(state, "Zoen2")).toBe(nil)
			expect(Gundan.removeButai(state, "Zoen2", "Haiso")).toBe(0)
			expect(gundan.heisu[id]).toBe(23)
			expect(Gundan.soheiryokuOf(state, gun)).toBe(before - 7)
			-- 陥落で範囲の中にいた合流する前の増援は、ほかの部隊と同じく敗走の損耗（守備の軍団の予備兵 90 は陥落の損耗）
			expect(Gundan.zoen(state, id, "Zoen3", 5)).toBe(5)
			expect(Gundan.kanraku(state, kyoten, gun, { "Zoen3" })).toBe(5 + 90)
			expect(Gundan.isZoen(state, "Zoen3")).toBe(false)
			expect(gundan.sonmo.Haiso).toBe(5)
			expect(gundan.jotai).toBe("Kenzai")
			expectKensaOk(state)
		end
	)

	test(
		`{gun}: 再起の後は再起先にとどまらないので、再起先を失った・孤立した・危険が続いても状態を変えず、再編中断に数えない`
			.. "（率いる部隊があれば健在、無ければ増援、予備兵も無ければ突撃のまま）",
		function()
			-- 増援の合流で部隊を作った後に再起先が陥落した。範囲の外にいた率いる部隊は残り、健在のまま
			local butai = newState()
			local a = getOf(butai, id)
			expect(Gundan.gekiha(butai, id, 0)).toBe("Saikimachi")
			expect(Gundan.saiki(butai, id, kyoten, 45, nil, PARAMS)).toBe(0.5)
			expect(Gundan.zoen(butai, id, "Zoen1", 5)).toBe(5)
			expect((Gundan.gouryu(butai, "Zoen1") :: Gundan.GouryuMove).butai).toBe(`{id}Saihen1`)
			expect(Gundan.kanraku(butai, kyoten, gun, {}, 50)).toBe(90)
			expect(a.jotai).toBe("Kenzai")
			expect(a.butai).toBe(`{id}Saihen1`)
			expect(a.saihensaki).toBe(nil)
			expect(butai.kiroku.chudan[id]).toBe(nil)
			local record = butai.kiroku.saki[#butai.kiroku.saki]
			expect(record.kyoten).toBe(kyoten)
			expect(record.chudan).toBe(nil)
			-- 増援が来る前に再起先が孤立した・危険が続いた。増援のまま（帰還しない）
			local nashi = newState()
			local b = getOf(nashi, id)
			expect(Gundan.gekiha(nashi, id, 0)).toBe("Saikimachi")
			expect(Gundan.saiki(nashi, id, kyoten, 45, nil, PARAMS)).toBe(0.5)
			expect(Gundan.mitooshi(nashi, id, { mochi = true, renketsu = false, kiken = false }, 46, PARAMS)).toBe(nil)
			local jokyo: Gundan.SakiJokyo = { mochi = true, renketsu = true, kiken = true }
			expect(Gundan.mitooshi(nashi, id, jokyo, 50, PARAMS)).toBe(nil)
			expect(Gundan.mitooshi(nashi, id, jokyo, 66, PARAMS)).toBe(nil)
			expect(b.jotai).toBe("Zoen")
			expect(b.saihensaki).toBe(nil)
			-- 再起の損耗の後に予備兵が 1 だけ残った。増援で、その予備兵を損耗で失ったら突撃（打ち切りを渡しても変わらない）
			local sukunai = newState()
			local d = getOf(sukunai, id)
			expect(Gundan.hoju(sukunai, id, 49)).toBe(49)
			expect(Gundan.gekiha(sukunai, id, 0)).toBe("Saikimachi")
			expect(Gundan.saiki(sukunai, id, kyoten, 45, nil, PARAMS)).toBe(0.5)
			expect(d.yobihei).toBe(1)
			expect(d.jotai).toBe("Zoen")
			expect(Gundan.sonmoYobihei(sukunai, id, 1)).toBe(1)
			expect(d.jotai).toBe("Totsugeki")
			expect(Gundan.chudan(sukunai, id, "Soshitsu", 46)).toBe("Totsugeki")
			for _, state in { butai, nashi, sukunai } do
				expectKensaOk(state)
			end
		end
	)

	test(
		`{gun}: 上忍が撃破されたら、合流する前の増援は増援の印を外して上忍なしの部隊として残り（現役の兵を予備兵へ戻さない）、`
			.. "合流しない。再起した上忍には、残った部隊と前の増援を数えずに予備兵から増援を出す（二重に数えない）",
		function()
			local state = newState()
			local gundan = getOf(state, id)
			local before = Gundan.soheiryokuOf(state, gun)
			expect(Gundan.douki(state, id, 25)).toBe(5)
			expect(Gundan.zoen(state, id, "Zoen1", 5)).toBe(5)
			expect(Gundan.gekiha(state, id, 10)).toBe("Saikimachi")
			expect(Gundan.isZoen(state, "Zoen1")).toBe(false)
			expect(Gundan.zoenListOf(gundan)).toEqual({})
			expect(gundan.heisu.Zoen1).toBe(5)
			expect(gundan.yobihei).toBe(55)
			expect(Gundan.gouryu(state, "Zoen1")).toBe(nil)
			expect(Gundan.soheiryokuOf(state, gun)).toBe(before - 5)
			-- 再起した上忍は、残った部隊と前の増援でなく予備兵から出す増援で立て直す（#181 の PM判断 2026-10-23 20:00）
			expect(Gundan.saiki(state, id, kyoten, 55, nil, PARAMS)).toBe(0.5)
			expect(gundan.jotai).toBe("Zoen")
			expect(gundan.heisu.Zoen1).toBe(5)
			expect(Gundan.zoenHeisuOf(gundan)).toBe(0)
			expect(Gundan.zoen(state, id, "Zoen2", 5)).toBe(5)
			expect(Gundan.zoenListOf(gundan)).toEqual({ "Zoen2" })
			expect(Gundan.gouryu(state, "Zoen1")).toBe(nil)
			expect(Gundan.soheiryokuOf(state, gun)).toBe(before - 5 - 10)
			expectKensaOk(state)
		end
	)
end

test(
	"増援は健在か増援の上忍の軍団の予備兵からだけ、予備兵を超えずに出し、部隊 ID を重ねない（首領・守備の軍団・再起待ち・"
		.. "退場からは出さない）",
	function()
		local state = newState()
		expect(Gundan.zoen(state, "TShuryo", "Z1", 5)).toBe(0)
		expect(Gundan.zoen(state, "ShubiTKyoten", "Z2", 5)).toBe(0)
		expect(Gundan.zoen(state, "TJonin", "TJonin", 5)).toBe(0)
		expect(Gundan.zoen(state, "TJonin", "Z3", 100)).toBe(60)
		expect(Gundan.zoen(state, "TJonin", "Z4", 5)).toBe(0)
		expect(Gundan.zoen(state, "Nai", "Z5", 5)).toBe(0)
		expect(Gundan.gekiha(state, "MJonin", 0)).toBe("Saikimachi")
		expect(Gundan.zoen(state, "MJonin", "Z6", 5)).toBe(0)
		expect(Gundan.ofButai(state, "Z1")).toBe(nil)
		expect(Gundan.ofButai(state, "Z6")).toBe(nil)
		-- 増援の部隊でない部隊は合流させない
		expect(Gundan.gouryu(state, "MShuryo")).toBe(nil)
		expect(Gundan.gouryu(state, "Nai")).toBe(nil)
		expect(Gundan.describe(getOf(state, "TJonin")).zoen).toEqual({ "Z3" })
		expect(Gundan.describe(getOf(state, "TJonin")).zoenHeisu).toBe(60)
		expectKensaOk(state)
	end
)

test(
	"検査は、増援なのに部隊を率いている・増援なのに予備兵も合流中の増援も無い・突撃なのに合流中の増援がある・率いる部隊に"
		.. "増援の印がある・軍団の部隊に無い増援の印がある軍団を返す",
	function()
		local state = newState()
		local gundan = getOf(state, "MJonin")
		gundan.jotai = "Zoen"
		expect(#Gundan.kensa(state)).toBe(1)
		gundan.butai = nil
		expectKensaOk(state)
		gundan.yobihei = 0
		gundan.shoki -= 60
		expect(#Gundan.kensa(state)).toBe(1)
		gundan.jotai = "Totsugeki"
		expectKensaOk(state)
		gundan.zoen.MJonin = true
		expect(#Gundan.kensa(state)).toBe(1)
		gundan.jotai = "Kenzai"
		gundan.butai = "MJonin"
		expect(#Gundan.kensa(state)).toBe(1)
		gundan.zoen = { Nai = true }
		expect(#Gundan.kensa(state)).toBe(1)
	end
)

test(
	"検査は、帰還・帰還不能なのに部隊を率いている軍団と、再編中断の状態と理由の食い違いを返す",
	function()
		local state = newState()
		local gundan = getOf(state, "MJonin")
		gundan.jotai = "Kikan"
		gundan.saihensaki = "MKyoten"
		expect(#Gundan.kensa(state)).toBe(1)
		gundan.jotai = "SaihenChudan"
		expect(#Gundan.kensa(state)).toBe(1)
		gundan.chudan = "Kiken"
		expect(Gundan.kensa(state)).toEqual({})
		gundan.jotai = "Saihen"
		expect(#Gundan.kensa(state)).toBe(1)
	end
)

test(
	"検査は、健在なのに部隊を率いていない上忍の軍団と、再起待ち・退場なのに部隊を率いている軍団を返す（表示はこの決まりで照らす）",
	function()
		local state = newState()
		local gundan = getOf(state, "MJonin")
		expectKensaOk(state)
		gundan.butai = nil
		expect(#Gundan.kensa(state)).toBe(1)
		gundan.butai = "MJonin"
		gundan.jotai = "Saikimachi"
		expect(#Gundan.kensa(state)).toBe(1)
		gundan.jotai = "Taijo"
		expect(#Gundan.kensa(state) >= 1).toBe(true)
		-- 撃破は率いる部隊を外す（残った部隊は上忍なしで軍団の部隊のまま）
		gundan.jotai = "Kenzai"
		expect(Gundan.gekiha(state, "MJonin", 0)).toBe("Saikimachi")
		expect(gundan.butai).toBe(nil)
		expect(gundan.heisu.MJonin).toBe(30)
		expectKensaOk(state)
		-- 首領と守備の軍団は、部隊を率いない健在のまま
		expect(getOf(state, "MShuryo").butai).toBe(nil)
		expect(getOf(state, "ShubiMKyoten").jotai).toBe("Kenzai")
	end
)

test(
	"予備兵 0 で補充か再編ができなかった秒数は、補充を求められて予備兵が 0 だった軍団と、率いる兵も予備兵も無く突撃している上忍の軍団で数える",
	function()
		local state = newState()
		-- 守備の軍団の予備兵を補充で使い切る
		expect(Gundan.addButai(state, "ShubiMKyoten", "ShubiMKyoten1", 90)).toBe(90)
		-- 率いる兵も予備兵も無い突撃の上忍
		expect(Gundan.hoju(state, "TJonin", 60)).toBe(60)
		expect(Gundan.removeButai(state, "TJonin", "Haiso")).toBe(90)
		expect(getOf(state, "TJonin").jotai).toBe("Totsugeki")
		local machi = { ShubiMKyoten = true, MShuryo = true }
		Gundan.kirokuStep(state, {}, 0, machi)
		Gundan.kirokuStep(state, {}, 12, machi)
		expect(state.kiroku.hojuFuka.ShubiMKyoten).toBe(12)
		expect(state.kiroku.hojuFuka.TJonin).toBe(12)
		-- 予備兵の残る軍団は、渡されても数えない
		expect(state.kiroku.hojuFuka.MShuryo).toBe(nil)
		-- 求められなくなれば数えない
		Gundan.kirokuStep(state, {}, 20)
		expect(state.kiroku.hojuFuka.ShubiMKyoten).toBe(12)
		expect(state.kiroku.hojuFuka.TJonin).toBe(20)
	end
)

test(
	"総兵力の減りの内訳は理由ごとの損耗の合計で、開始時の総兵力から引くと今の総兵力になる",
	function()
		local state = newState()
		Gundan.sonmo(state, "TJonin", 12)
		expect(Gundan.addButai(state, "ShubiTKyoten", "ShubiTKyoten1", 10)).toBe(10)
		Gundan.kanraku(state, "TKyoten", "Tekigun", { "ShubiTKyoten1" }, 5)
		Gundan.gekiha(state, "TJonin", 10)
		Gundan.saiki(state, "TJonin", "THonjin", 55, nil, PARAMS)
		expect(Gundan.gunSonmoOf(state, "Tekigun")).toEqual({ Sento = 12, Haiso = 10, Kanraku = 80, Saiki = 10 })
		expect(Gundan.gunSonmoOf(state, "Mikatagun")).toEqual({ Sento = 0, Haiso = 0, Kanraku = 0, Saiki = 0 })
		for _, gun in Gun.list do
			local total = 0
			for _, value in Gundan.gunSonmoOf(state, gun) do
				total += value
			end
			expect(Gundan.shokiOf(state, gun) - total).toBe(Gundan.soheiryokuOf(state, gun))
		end
		expect(Gundan.shokiOf(state, "Tekigun")).toBe(300)
		expectKensaOk(state)
	end
)

-- 拠点の兵を帳簿の予備兵から切り離した帳簿（本人 2026-11-14「拠点は無限に兵が出て良い」・2026-11-15「補充兵という概念がない」
-- 「総兵力は拠点の兵士数を入れない形に」）
local function newMugen(): Gundan.State
	local state = newState()
	state.kyotenMugen = true
	return state
end

test("拠点の補充は、切り離さなければ予備兵の分までで、尽きたら足さない", function()
	local state = newState()
	expect(Gundan.kyotenShubi(state, "TKyoten", "Tekigun", "ShubiTKyoten1", 10)).toBe(10)
	expect(getOf(state, "ShubiTKyoten").yobihei).toBe(80)
	Gundan.sonmoYobihei(state, "ShubiTKyoten", 80)
	Gundan.sonmo(state, "ShubiTKyoten1", 6)
	expect(Gundan.kyotenHoju(state, "ShubiTKyoten1", 6)).toBe(0)
	expect(getOf(state, "ShubiTKyoten").musho).toBe(0)
	expectKensaOk(state)
end)

test(
	"切り離した拠点の補充は、予備兵を使わずに拠点が無償で出し、いつも求めた数を足す",
	function()
		local state = newMugen()
		expect(Gundan.kyotenShubi(state, "TKyoten", "Tekigun", "ShubiTKyoten1", 10)).toBe(10)
		local gundan = getOf(state, "ShubiTKyoten")
		expect(gundan.yobihei).toBe(90)
		expect(gundan.musho).toBe(10)
		Gundan.sonmo(state, "ShubiTKyoten1", 6)
		expect(Gundan.kyotenHoju(state, "ShubiTKyoten1", 6)).toBe(6)
		expect(gundan.yobihei).toBe(90)
		expect(gundan.musho).toBe(16)
		expect(gundan.heisu.ShubiTKyoten1).toBe(10)
		-- 何度でも足す
		for _ = 1, 20 do
			Gundan.sonmo(state, "ShubiTKyoten1", 10)
			expect(Gundan.kyotenHoju(state, "ShubiTKyoten1", 10)).toBe(10)
		end
		expect(gundan.musho).toBe(216)
		expect(Gundan.describe(gundan).musho).toBe(216)
		-- 首領の軍団の部隊（本陣の守備）も無償
		Gundan.sonmo(state, "TShuryo", 30)
		expect(Gundan.kyotenHoju(state, "TShuryo", 30)).toBe(30)
		expect(getOf(state, "TShuryo").yobihei).toBe(80)
		expectKensaOk(state)
		-- 帳簿に無い部隊は足さない
		expect(Gundan.kyotenHoju(state, "Nai", 5)).toBe(0)
	end
)

test(
	"切り離しても、上忍の軍団の部隊への拠点の補充は予備兵の分まで（総兵力に数える兵は無償で増やさない）",
	function()
		local state = newMugen()
		Gundan.sonmo(state, "TJonin", 20)
		expect(Gundan.kyotenHoju(state, "TJonin", 20)).toBe(20)
		expect(getOf(state, "TJonin").yobihei).toBe(40)
		Gundan.sonmoYobihei(state, "TJonin", 40)
		Gundan.sonmo(state, "TJonin", 20)
		expect(Gundan.kyotenHoju(state, "TJonin", 20)).toBe(0)
		expect(getOf(state, "TJonin").musho).toBe(0)
		expectKensaOk(state)
	end
)

test(
	"切り離した拠点では、守備が全滅して退場した守備の軍団も、健在に戻って守備を出す。同じ部隊 ID では重ねて作らない",
	function()
		local state = newMugen()
		expect(Gundan.kyotenShubi(state, "TKyoten", "Tekigun", "ShubiTKyoten1", 10)).toBe(10)
		Gundan.sonmoYobihei(state, "ShubiTKyoten", 90)
		Gundan.sonmo(state, "ShubiTKyoten1", 10)
		Gundan.removeButai(state, "ShubiTKyoten1", "Haiso")
		local gundan = getOf(state, "ShubiTKyoten")
		expect(gundan.jotai).toBe("Taijo")
		expect(Gundan.canCreateShubi(state, "TKyoten", "Tekigun")).toBe(true)
		local moved, moto = Gundan.kyotenShubi(state, "TKyoten", "Tekigun", "ShubiTKyoten2", 10)
		expect(moved).toBe(10)
		expect((moto :: Gundan.Gundan).id).toBe("ShubiTKyoten")
		expect(gundan.jotai).toBe("Kenzai")
		expect((Gundan.ofButai(state, "ShubiTKyoten2") :: Gundan.Gundan).id).toBe("ShubiTKyoten")
		expect(Gundan.kyotenShubi(state, "TKyoten", "Tekigun", "ShubiTKyoten2", 10)).toBe(0)
		expectKensaOk(state)
		-- 切り離さない帳簿では、退場した守備の軍団からは作れない
		local kiri = newState()
		Gundan.sonmoYobihei(kiri, "ShubiTKyoten", 90)
		expect(getOf(kiri, "ShubiTKyoten").jotai).toBe("Taijo")
		expect(Gundan.canCreateShubi(kiri, "TKyoten", "Tekigun")).toBe(false)
		expect(Gundan.kyotenShubi(kiri, "TKyoten", "Tekigun", "ShubiTKyoten2", 10)).toBe(0)
	end
)

test(
	"切り離した拠点では、陥落の後に取った拠点の守備も取った軍の首領の軍団が無償で出し、守備を作れない時間を数えない。伏兵は予備兵からだけ",
	function()
		local state = newMugen()
		Gundan.kanraku(state, "TKyoten", "Tekigun", {}, 5)
		local moved, moto = Gundan.kyotenShubi(state, "TKyoten", "Mikatagun", "ShubiTKyoten", 10)
		expect(moved).toBe(10)
		expect((moto :: Gundan.Gundan).id).toBe("MShuryo")
		expect(getOf(state, "MShuryo").yobihei).toBe(80)
		expect(getOf(state, "MShuryo").musho).toBe(10)
		Gundan.sonmoYobihei(state, "MShuryo", 80)
		Gundan.kirokuStep(state, { TKyoten = "Mikatagun" }, 10)
		Gundan.kirokuStep(state, { TKyoten = "Mikatagun" }, 20)
		expect(state.kiroku.shubiFuka.TKyoten).toBe(nil)
		-- 予備兵 0 の首領の軍団は、部隊の追加（伏兵・再編）では今までどおり出せない
		expect(Gundan.addButai(state, "MShuryo", "Fukuhei1", 5)).toBe(0)
		expectKensaOk(state)
	end
)

test(
	"切り離した帳簿の総兵力・開始時の総兵力・損耗の内訳は上忍の軍団だけを数え、拠点の兵の増減で変わらない",
	function()
		local state = newMugen()
		-- 上忍の軍団 30 + 60。首領 120 と守備 90 は数えない
		expect(totalsOf(state)).toEqual({ 90, 90 })
		expect(Gundan.shokiOf(state, "Tekigun")).toBe(90)
		expect(Gundan.saOf(state)).toBe(0)
		-- 拠点の兵が倒れても、無償で戻っても、陥落しても変わらない
		expect(Gundan.kyotenShubi(state, "TKyoten", "Tekigun", "ShubiTKyoten1", 10)).toBe(10)
		Gundan.sonmo(state, "ShubiTKyoten1", 8)
		Gundan.kyotenHoju(state, "ShubiTKyoten1", 8)
		Gundan.sonmo(state, "TShuryo", 25)
		Gundan.kanraku(state, "TKyoten", "Tekigun", { "ShubiTKyoten1" }, 5)
		expect(totalsOf(state)).toEqual({ 90, 90 })
		expect(Gundan.gunSonmoOf(state, "Tekigun")).toEqual({ Sento = 0, Haiso = 0, Kanraku = 0, Saiki = 0 })
		-- 上忍の軍団の損耗だけで減り、開始時 − 損耗 ＝ 今
		Gundan.sonmo(state, "TJonin", 12)
		expect(totalsOf(state)).toEqual({ 90, 78 })
		expect(Gundan.gunSonmoOf(state, "Tekigun").Sento).toBe(12)
		expect(Gundan.saText(Gundan.saOf(state))).toBe("+12")
		expectKensaOk(state)
		-- 切り離さない帳簿は全軍団を数える
		expect(totalsOf(newState())).toEqual({ 300, 300 })
	end
)

test("配置から作る帳簿は、設定の KyotenHojuMugen を写す", function()
	local kiri = Gundan.forStage("Iga1", PARAMS)
	expect((kiri :: Gundan.State).kyotenMugen).toBe(false)
	local mugen: Gundan.Params = table.clone(PARAMS)
	mugen.KyotenHojuMugen = true
	local iri = Gundan.forStage("Iga1", mugen)
	expect((iri :: Gundan.State).kyotenMugen).toBe(true)
end)

test(
	"人数を渡して作る帳簿は、敵将の軍団だけ兵数・定員・予備兵が人数の倍率で増え、首領・守備・味方軍は変わらない（本人 2026-11-15）",
	function()
		local hitori = Gundan.forStage("Iga1", PARAMS, 1) :: Gundan.State
		for ninzu, bairitsu in Config.PartySize.JoninHeisu do
			local state = Gundan.forStage("Iga1", PARAMS, ninzu) :: Gundan.State
			for _, moto in Gundan.list(hitori) do
				local gundan = getOf(state, moto.id)
				local tekisho = moto.kind == "Jonin" and moto.gun == "Tekigun"
				if tekisho then
					local heisu = Haichi.heisuOf("Iga1", moto.id, ninzu) :: number
					expect(heisu).toBe(
						math.round(Config.Butai.Heisu.Iga1[moto.id] * Haichi.bairitsuOf("Iga1", "Tekigun") * bairitsu)
					)
					expect(Gundan.genzaiheiOf(gundan)).toBe(heisu)
					expect(gundan.saihenMax).toBe(heisu)
					expect(gundan.yobihei).toBe(heisu * PARAMS.YobiheiRate)
				else
					expect(gundan.shoki).toBe(moto.shoki)
					expect(gundan.heisu).toEqual(moto.heisu)
				end
			end
			expectKensaOk(state)
		end
	end
)

test(
	"伊賀2 の新しい配置: 最初の出会いの咲耶と狐白、五の砦の岩爺と上忍 2 人の部隊だけが再起させない印を持つ（追手と七の砦の出会いは今までどおり）",
	function()
		local haichi = Haichi.get("Iga2Shin") :: Haichi.Haichi
		local state = Gundan.forStage("Iga2Shin", PARAMS) :: Gundan.State
		local nashi = {}
		-- 印のある待つ部隊（段の効果で出す）
		local nashiMachi = {}
		for _, butai in haichi.butai do
			if butai.saikiNashi then
				table.insert(nashi, butai.id)
				if butai.machi then
					table.insert(nashiMachi, butai.id)
					-- 五の砦の 3 人と、十一の砦の罠の岩爺 3 人（2026-11-27）
					expect(butai.kyoten).toBe(
						if string.find(butai.id, "TekiWana", 1, true) then "Toride11" else "Toride5"
					)
				end
			end
		end
		table.sort(nashi)
		table.sort(nashiMachi)
		expect(nashi).toEqual({
			"TekiGanzi",
			"TekiGoei1",
			"TekiGoei2",
			"TekiKohaku",
			"TekiSakuya",
			"TekiWana1",
			"TekiWana2",
			"TekiWana3",
		})
		expect(nashiMachi).toEqual({ "TekiGanzi", "TekiGoei1", "TekiGoei2", "TekiWana1", "TekiWana2", "TekiWana3" })
		-- 開始時の帳簿にいるのは最初の出会いの 2 人だけ（待つ部隊は出るまで帳簿に無い）
		for _, gundan in Gundan.list(state) do
			expect(gundan.saikiNashi == true).toBe(gundan.id == "TekiSakuya" or gundan.id == "TekiKohaku")
		end
		-- 開始時の兵数は配置のとおり。このステージの敵軍は予備兵を持たない（Stages.luau の tekiHojuNashi。#159 の PM判断 2026-11-21）
		local sakuya = getOf(state, "TekiSakuya")
		local heisu = Haichi.heisuOf("Iga2Shin", "TekiSakuya") :: number
		expect(Gundan.genzaiheiOf(sakuya)).toBe(heisu)
		expect(sakuya.yobihei).toBe(0)
		expect(Gundan.gekiha(state, "TekiSakuya", 100)).toBe("Saikimachi")
		expect(sakuya.yobihei).toBe(0)
		expect(Gundan.isSaikiReady(sakuya, 100 + PARAMS.SaikiDelay, PARAMS)).toBe(false)
		-- 待つ部隊（七の砦の 2 度目の出会い）は、出したときも印が付かない
		expect(Gundan.dasuMachi(state, haichi, "TekiSakuyaAto", PARAMS)).toBe(nil)
		expect(getOf(state, "TekiSakuyaAto").saikiNashi).toBe(nil)
		expectKensaOk(state)
	end
)

test(
	"伊賀2 の新しい配置: 段の効果で出た将は、五の砦の 3 人も七の砦の 3 人も追手も、予備兵を持たず撃破されたら再起しない（#159 の PM判断 2026-11-21。本人「イベント以外で再出撃しない」）",
	function()
		local haichi = Haichi.get("Iga2Shin") :: Haichi.Haichi
		local state = Gundan.forStage("Iga2Shin", PARAMS) :: Gundan.State
		-- 再起できる時刻（撃破 100 から SaikiDelay 秒）と、その 20 秒後
		local saikiAt = 100 + PARAMS.SaikiDelay
		for _, id in { "TekiGanzi", "TekiGoei1", "TekiGoei2" } do
			-- 待つ部隊は出るまで帳簿に無い。出したら上忍の軍団で、印が付く
			expect(Gundan.get(state, id)).toBe(nil)
			expect(Gundan.dasuMachi(state, haichi, id, PARAMS)).toBe(nil)
			local gundan = getOf(state, id)
			local heisu = Haichi.heisuOf("Iga2Shin", id) :: number
			expect(gundan.kind).toBe("Jonin")
			expect(gundan.saikiNashi).toBe(true)
			-- 兵数は配置のとおりで、予備兵は初めから無い（増援も再起も無い）
			expect(Gundan.genzaiheiOf(gundan)).toBe(heisu)
			expect(gundan.yobihei).toBe(0)
			-- 撃破は数える（段の撃破の条件と撃破数はそのまま）。残った部隊は上忍なしで残る
			local jotai, counted = Gundan.gekiha(state, id, 100)
			expect(jotai).toBe("Saikimachi")
			expect(counted).toBe(true)
			expect(gundan.reason).toBe("NoYobihei")
			expect(gundan.yobihei).toBe(0)
			expect(gundan.sonmo.Haiso).toBe(0)
			expect(gundan.heisu[id]).toBe(heisu)
			-- 時間がたっても再起しない（再起の対象にならない）
			for _, now in { saikiAt, saikiAt + 20 } do
				expect(Gundan.isSaikiReady(gundan, now, PARAMS)).toBe(false)
				local health, failure = Gundan.saiki(state, id, "Toride6", now, nil, PARAMS)
				expect(health).toBe(nil)
				expect(failure).toBe("NoYobihei")
			end
			expect(gundan.saikiCount).toBe(0)
			expect(gundan.jotai).toBe("Saikimachi")
			-- 残った部隊が尽きたら退場する
			expect(Gundan.removeButai(state, id, "Haiso")).toBe(heisu)
			expect(gundan.jotai).toBe("Taijo")
			expect(Gundan.zanheiryokuOf(gundan)).toBe(0)
		end
		for _, id in { "TekiGanziAto", "TekiSakuyaAto", "TekiKohakuAto", "TekiOite1", "TekiOite2", "TekiOite3" } do
			expect(Gundan.dasuMachi(state, haichi, id, PARAMS)).toBe(nil)
			local gundan = getOf(state, id)
			-- 部隊の印（saikiNashi）は無いが、このステージの敵軍は予備兵を持たないので、同じく再起しない
			expect(gundan.saikiNashi).toBe(nil)
			expect(gundan.yobihei).toBe(0)
			expect(Gundan.gekiha(state, id, 100)).toBe("Saikimachi")
			expect(gundan.yobihei).toBe(0)
			expect(gundan.sonmo.Haiso).toBe(0)
			for _, now in { saikiAt, saikiAt + 20, saikiAt + 65 } do
				expect(Gundan.isSaikiReady(gundan, now, PARAMS)).toBe(false)
				local health, failure = Gundan.saiki(state, id, "Toride7", now, nil, PARAMS)
				expect(health).toBe(nil)
				expect(failure).toBe("NoYobihei")
			end
			expect(gundan.saikiCount).toBe(0)
		end
		expectKensaOk(state)
	end
)

test(
	"帳簿の外の部隊の兵は、軍ごとに今の兵数を足す。伊賀2 の味方軍は帳簿だけだと 0 で、人物の部隊とハヤテの直属隊の兵で数える（#200）",
	function()
		local mugen = table.clone(PARAMS)
		mugen.KyotenHojuMugen = true
		local state = Gundan.forStage("Iga2Shin", mugen) :: Gundan.State
		-- 伊賀2 の味方軍は上忍の軍団を持たない（本陣と味方拠点の守備だけ）ので、帳簿の総兵力は 0
		expect(Gundan.soheiryokuOf(state, "Mikatagun")).toBe(0)
		-- 令・結・餡音・紫苑・アトザの部隊とハヤテの直属隊（各 40。全員が戦場にいるときの数）
		local soto: { { gun: "Mikatagun" | "Tekigun", heisu: number, debanMae: boolean? } } = {}
		for _ = 1, 6 do
			table.insert(soto, { gun = "Mikatagun", heisu = Config.Tsuiju.Butai.Heisu })
		end
		expect(Gundan.sotoHeiOf(soto, "Mikatagun")).toBe(240)
		expect(Gundan.sotoHeiOf(soto, "Tekigun")).toBe(0)
		-- 減った分だけ減り、全滅した部隊は 0（負の数は足さない）
		soto[1].heisu = 12
		soto[2].heisu = 0
		soto[3].heisu = -3
		expect(Gundan.sotoHeiOf(soto, "Mikatagun")).toBe(12 + 40 * 3)
		-- まだ戦場に出ていない（出番の前の）人物の部隊は数えず、付いた時から足す（#200 の PM判断 2026-11-28）
		soto[6].debanMae = true
		expect(Gundan.sotoHeiOf(soto, "Mikatagun")).toBe(12 + 40 * 2)
		soto[6].debanMae = false
		expect(Gundan.sotoHeiOf(soto, "Mikatagun")).toBe(12 + 40 * 3)
		-- 帳簿の外の部隊が無いステージ（伊賀1）は 0 を足すだけで、総兵力は今までどおり
		expect(Gundan.sotoHeiOf({}, "Mikatagun")).toBe(0)
		local iga1 = Gundan.forStage("Iga1", mugen) :: Gundan.State
		expect(Gundan.soheiryokuOf(iga1, "Mikatagun") > 0).toBe(true)
	end
)

test(
	"伊賀2 の新しい配置: 敵軍の軍団は予備兵 0 で始まり、拠点の守備は伊賀1 と同じく無償で補充される。総兵力は将の軍団だけ。ほかのステージは今までどおり（#159）",
	function()
		-- 本番の設定と同じく、拠点の兵を帳簿から切り離す
		local mugen = table.clone(PARAMS)
		mugen.KyotenHojuMugen = true
		local state = Gundan.forStage("Iga2Shin", mugen) :: Gundan.State
		local shoHei, mikataYobihei = 0, 0
		for _, gundan in Gundan.list(state) do
			if gundan.gun == "Tekigun" then
				-- 将も守備も予備兵 0（将は再起・増援なし）
				expect(gundan.yobihei).toBe(0)
				if gundan.kind == "Jonin" then
					shoHei += Gundan.genzaiheiOf(gundan)
				end
			else
				mikataYobihei += gundan.yobihei
			end
		end
		-- 味方軍は予備兵を持ったまま
		expect(mikataYobihei > 0).toBe(true)
		-- 敵軍の総兵力は、伊賀1 と同じく将の軍団だけ（砦の守備は入れない）。開始時は咲耶と狐白
		expect(Gundan.soheiryokuOf(state, "Tekigun")).toBe(shoHei)
		expect(shoHei).toBe(
			(Haichi.heisuOf("Iga2Shin", "TekiSakuya") :: number) + (Haichi.heisuOf("Iga2Shin", "TekiKohaku") :: number)
		)
		-- 敵軍の砦の守備は、減ったら無償で補充される（本人 2026-11-21 夜「無限に出てほしい。じゃないと落とせない」）
		local teki3 = getOf(state, "Teki3")
		local mae = Gundan.genzaiheiOf(teki3)
		expect(Gundan.sonmo(state, "Teki3", 25)).toBe(25)
		expect(Gundan.kyotenHoju(state, "Teki3", 10)).toBe(10)
		expect(Gundan.genzaiheiOf(teki3)).toBe(mae - 25 + 10)
		expect(teki3.musho).toBe(10)
		expect(teki3.yobihei).toBe(0)
		-- 兵が尽きても、拠点を持っている間は出し続ける
		expect(Gundan.sonmo(state, "Teki3", mae)).toBe(mae - 15)
		expect(Gundan.kyotenHoju(state, "Teki3", 10)).toBe(10)
		-- 将の軍団は補充されない（予備兵 0）
		expect(Gundan.sonmo(state, "TekiSakuya", 20)).toBe(20)
		expect(Gundan.kyotenHoju(state, "TekiSakuya", 10)).toBe(0)
		-- 味方軍の拠点も無償で補充される
		expect(Gundan.sonmo(state, "Mikata2", 20)).toBe(20)
		expect(Gundan.kyotenHoju(state, "Mikata2", 10)).toBe(10)
		expectKensaOk(state)
		-- ほかのステージの敵軍は予備兵を持ち、拠点は無償で補充される
		for _, stageId in { "Iga1", "Test" } do
			local hoka = Gundan.forStage(stageId, PARAMS) :: Gundan.State
			expect(hoka.hojuNashi).toBe(nil)
			local yobihei = 0
			for _, gundan in Gundan.list(hoka) do
				if gundan.gun == "Tekigun" then
					yobihei += gundan.yobihei
				end
			end
			expect(yobihei > 0).toBe(true)
		end
	end
)

test(
	"無限の追手（#212）: 退場した上忍の軍団は、同じ部隊 ID で出し直せて、総兵力は出した分だけ増える。退場していなければ出し直せない",
	function()
		local haichi = Haichi.get("Iga2Shin") :: Haichi.Haichi
		local state = Gundan.forStage("Iga2Shin", PARAMS) :: Gundan.State
		-- 名の無い上忍の枠は待つ部隊で、最初は段の効果の部隊と同じく dasuMachi で出す。まだ帳簿に無い軍団は出し直せない
		expect(Gundan.dashinaosu(state, "TekiMugen1", "TekiMugen1", 100) ~= nil).toBe(true)
		expect(Gundan.dasuMachi(state, haichi, "TekiMugen1", PARAMS)).toBe(nil)
		local gundan = getOf(state, "TekiMugen1")
		expect(gundan.gekihaHaiso).toBe(nil)
		expect(Gundan.setGekihaHaiso(state, "TekiMugen1", true)).toBe(true)
		expect(gundan.gekihaHaiso).toBe(true)
		expect(Gundan.setGekihaHaiso(state, "Inai", true)).toBe(false)
		expect(Gundan.setGekihaHaiso(state, "Teki8", true)).toBe(false)
		local mae = Gundan.soheiryokuOf(state, "Tekigun")
		-- 健在の間は出し直せない
		expect(Gundan.dashinaosu(state, "TekiMugen1", "TekiMugen1", 100) ~= nil).toBe(true)
		-- 上忍が撃破されると、呼ぶ側が先に残った部隊を敗走で外す（GundanService.onDefeated）。軍団はその場で退場する
		expect(Gundan.removeButai(state, "TekiMugen1", "Haiso")).toBe(100)
		expect(gundan.jotai).toBe("Totsugeki")
		local jotai, counted = Gundan.gekiha(state, "TekiMugen1", 100)
		expect(jotai).toBe("Taijo")
		expect(counted).toBe(true)
		expect(Gundan.soheiryokuOf(state, "Tekigun")).toBe(mae - 100)
		expectKensaOk(state)
		-- 兵数が無ければ出し直せない
		expect(Gundan.dashinaosu(state, "TekiMugen1", "TekiMugen1", 0) ~= nil).toBe(true)
		-- 出し直す。健在で部隊を率い、予備兵は無く、開始時の残兵力が出した分だけ増える
		expect(Gundan.dashinaosu(state, "TekiMugen1", "TekiMugen1", 100)).toBe(nil)
		expect(gundan.jotai).toBe("Kenzai")
		expect(gundan.butai).toBe("TekiMugen1")
		expect(gundan.heisu).toEqual({ TekiMugen1 = 100 })
		expect(gundan.yobihei).toBe(0)
		expect(gundan.shoki).toBe(200)
		expect(gundan.sonmo.Haiso).toBe(100)
		expect(gundan.gekihaHaiso).toBe(true)
		expect(gundan.dashinaoshi).toBe(1)
		expect(Gundan.ofButai(state, "TekiMugen1")).toBe(gundan)
		expect(Gundan.ofJonin(state, "KariMugen1")).toBe(gundan)
		expect(Gundan.soheiryokuOf(state, "Tekigun")).toBe(mae)
		expectKensaOk(state, nil)
		-- 続けては出し直せない（もう健在）
		expect(Gundan.dashinaosu(state, "TekiMugen1", "TekiMugen1", 100) ~= nil).toBe(true)
		-- もう 1 度倒して出し直しても、帳簿は合ったまま
		expect(Gundan.removeButai(state, "TekiMugen1", "Haiso")).toBe(100)
		expect(Gundan.gekiha(state, "TekiMugen1", 200)).toBe("Taijo")
		expect(Gundan.dashinaosu(state, "TekiMugen1", "TekiMugen1", 100)).toBe(nil)
		expect(gundan.dashinaoshi).toBe(2)
		expect(gundan.shoki).toBe(300)
		expectKensaOk(state)
	end
)

test(
	"無限の追手（#212）: 最初の出会いの咲耶の軍団は、兵が残っている間は出し直せず、残りを敗走で外して退場した後に、別の兵数で出し直せる",
	function()
		local state = Gundan.forStage("Iga2Shin", PARAMS) :: Gundan.State
		local gundan = getOf(state, "TekiSakuya")
		local heisu = Haichi.heisuOf("Iga2Shin", "TekiSakuya") :: number
		-- 最初の出会いは今までどおり（印が無い）。撃破されても残った兵は戦い続け、軍団は予備兵なしの再起待ち
		expect(gundan.gekihaHaiso).toBe(nil)
		expect(Gundan.gekiha(state, "TekiSakuya", 100)).toBe("Saikimachi")
		expect(gundan.heisu.TekiSakuya).toBe(heisu)
		expect(Gundan.dashinaosu(state, "TekiSakuya", "TekiSakuya", 80) ~= nil).toBe(true)
		-- 残った兵を片付ける（敗走）と退場する
		expect(Gundan.removeButai(state, "TekiSakuya", "Haiso")).toBe(heisu)
		expect(gundan.jotai).toBe("Taijo")
		-- 出し直しは、配置の兵数（120）でなく渡した兵数（80）
		expect(Gundan.dashinaosu(state, "TekiSakuya", "TekiSakuya", 80)).toBe(nil)
		expect(gundan.jotai).toBe("Kenzai")
		expect(gundan.heisu).toEqual({ TekiSakuya = 80 })
		expect(gundan.saihenMax).toBe(80)
		expect(gundan.shoki).toBe(heisu + 80)
		expect(gundan.gekihaHaiso).toBe(true)
		expect(gundan.saikiNashi).toBe(true)
		expect(gundan.gekihaAt).toBe(nil)
		expect(gundan.reason).toBe(nil)
		expectKensaOk(state)
		-- 出し直した後の撃破: 残った部隊を敗走で外してから gekiha で、その場で退場（再起待ちにならない）
		expect(Gundan.removeButai(state, "TekiSakuya", "Haiso")).toBe(80)
		local jotai, counted = Gundan.gekiha(state, "TekiSakuya", 300)
		expect(jotai).toBe("Taijo")
		expect(counted).toBe(true)
		expectKensaOk(state)
		-- 首領・守備の軍団は出し直せない。ほかの軍団の部隊 ID も使えない
		expect(Gundan.dashinaosu(state, "Teki8", "Teki8", 45) ~= nil).toBe(true)
		expect(Gundan.dashinaosu(state, "TekiSakuya", "TekiKohaku", 80) ~= nil).toBe(true)
		expect(gundan.jotai).toBe("Taijo")
	end
)

test(
	"無限の追手（#212）: 残った兵が敗走する印のある軍団は、予備兵を持つ軍でも撃破で予備兵を損耗にして再起しない",
	function()
		local state = newState()
		local gundan = getOf(state, "TJonin")
		expect(gundan.yobihei).toBe(60)
		expect(Gundan.setGekihaHaiso(state, "TJonin", true)).toBe(true)
		expect(Gundan.removeButai(state, "TJonin", "Haiso")).toBe(30)
		-- 予備兵が残っているので増援
		expect(gundan.jotai).toBe("Zoen")
		expect(Gundan.gekiha(state, "TJonin", 10)).toBe("Taijo")
		expect(gundan.yobihei).toBe(0)
		expect(gundan.sonmo.Haiso).toBe(90)
		expect(Gundan.isSaikiReady(gundan, 10 + PARAMS.SaikiDelay, PARAMS)).toBe(false)
		expectKensaOk(state)
		-- 印を外せる
		expect(Gundan.setGekihaHaiso(state, "TJonin", false)).toBe(true)
		expect(gundan.gekihaHaiso).toBe(nil)
	end
)
