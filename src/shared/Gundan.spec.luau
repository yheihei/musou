--!strict
local Config = require("./Config")
local Gun = require("./Gun")
local Gundan = require("./Gundan")
local Haichi = require("./Haichi")
local Hoshin = require("./Hoshin")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整しても変わらないよう、テストでは決まった値を使う
local PARAMS: Gundan.Params = {
	YobiheiRate = 2,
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
		local rows = {}
		for _, gundan in Gundan.list(state) do
			rows[gundan.id] = { gundan.gun, gundan.kind, gundan.jonin or "-", gundan.kyoten or "-" }
		end
		expect(rows).toEqual({
			Mikata1 = { "Mikatagun", "Jonin", "ShikenJonin3", "-" },
			Mikata2 = { "Mikatagun", "Shuryo", "Hayate", "IgaHonjin" },
			Teki1 = { "Tekigun", "Jonin", "ShikenJonin1", "-" },
			Teki2 = { "Tekigun", "Jonin", "ShikenJonin2", "-" },
			Teki3 = { "Tekigun", "Shuryo", "ShikenShuryo", "FumaHonjin" },
			Teki4 = { "Tekigun", "Shubi", "-", "Gakeshita" },
			Teki5 = { "Tekigun", "Shubi", "-", "Kawakami" },
			ShubiMonzen = { "Mikatagun", "Shubi", "-", "Monzen" },
			ShubiChikurin = { "Mikatagun", "Shubi", "-", "Chikurin" },
			ShubiKawabe = { "Mikatagun", "Shubi", "-", "Kawabe" },
			ShubiFumoto = { "Tekigun", "Shubi", "-", "Fumoto" },
		})
		-- 配置の部隊は開始時の兵数が現在兵、予備兵はその倍率。部隊の無い守備の軍団は守備の上限 × (1 + 倍率)
		local rate = Config.Gundan.YobiheiRate
		local expected = { Mikatagun = 0, Tekigun = 0 }
		for butaiId, value in Config.Butai.Heisu.Iga1 do
			local gundan = getOf(state, butaiId)
			expect(Gundan.genzaiheiOf(gundan)).toBe(value)
			expect(gundan.yobihei).toBe(math.floor(value * rate))
			expected[gundan.gun] += value + math.floor(value * rate)
		end
		for _, id in { "ShubiMonzen", "ShubiChikurin", "ShubiKawabe", "ShubiFumoto" } do
			local gundan = getOf(state, id)
			expect(Gundan.genzaiheiOf(gundan)).toBe(0)
			expect(gundan.yobihei).toBe(math.floor(Config.Kyoten.Shubi.Kyoten * (1 + rate)))
			expected[gundan.gun] += gundan.yobihei
		end
		expect(totalsOf(state)).toEqual({ expected.Mikatagun, expected.Tekigun })
		expect(Gundan.saOf(state)).toBe(expected.Mikatagun - expected.Tekigun)
		-- 伏兵の出所は、上忍ならその上忍の軍団、プレイヤー（キャラクター ID を渡さない）なら味方軍の首領の軍団
		expect((Gundan.fukuheiGundanOf(state, "Tekigun", "ShikenJonin1") :: Gundan.Gundan).id).toBe("Teki1")
		expect((Gundan.fukuheiGundanOf(state, "Tekigun", "ShikenShuryo") :: Gundan.Gundan).id).toBe("Teki3")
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
		})
		-- 敵軍は上忍4人の軍団と首領の軍団と守備の軍団3つ。味方軍は伊賀1と同じ
		expect(totalsOf(state)).toEqual({ 480, 750 })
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
			for _, butai in haichi.butai do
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
	"伏兵部隊は出所の軍団の予備兵から出し、潜んだまま期限が切れたら同じ軍団の予備兵へ返す（総兵力は変わらない）",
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
		-- 期限が切れたら残り 16 を予備兵へ返す
		expect(Gundan.removeButai(state, "Fukuhei1", "Henkyaku")).toBe(16)
		expect(moto.yobihei).toBe(76)
		expect(Gundan.ofButai(state, "Fukuhei1")).toBe(nil)
		expect(totalsOf(state)).toEqual({ before[1], before[2] - 4 })
		-- 奇襲した伏兵部隊は普通の部隊として出所の軍団に残り、倒れた分はその軍団の損耗
		expect(Gundan.addButai(state, moto.id, "Fukuhei2", 20)).toBe(20)
		expect(Gundan.sonmo(state, "Fukuhei2", 7)).toBe(7)
		expect(moto.sonmo.Sento).toBe(11)
		expectKensaOk(state)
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
		-- 上忍の軍団の予備兵は残り、生きている上忍は部隊を失って帰還へ
		expect(jonin.yobihei).toBe(60)
		expect(jonin.jotai).toBe("Kikan")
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
	"出来事をどの順に重ねても、総兵力の減りは損耗の増えと同じで、検査に問題が無い（上忍の軍団の状態をすべて通る）",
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
		for _, jotai in Gundan.jotaiList do
			expect(visited[jotai] or jotai).toBe(true)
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
		`{gun}: ② 予備兵ありで部隊を失った上忍は帰還し、再編先に着いたら同じ予備兵から再編する（再編できる帰還は残す）`,
		function()
			local state = newState()
			local gundan = getOf(state, id)
			local before = Gundan.soheiryokuOf(state, gun)
			expect(Gundan.douki(state, id, 0)).toBe(30)
			expect(Gundan.removeButai(state, id, "Haiso")).toBe(0)
			expect(gundan.jotai).toBe("Kikan")
			expect(gundan.yobihei).toBe(60)
			-- 再編先が決まるまでは着いたことにしない
			expect(Gundan.tochaku(state, id, 10)).toBe("Kikan")
			expect(Gundan.setSaihensaki(state, id, kyoten, nil, 11)).toBe("Kikan")
			expect(Gundan.tochaku(state, id, 20)).toBe("Saihen")
			local move = Gundan.saihenStep(state, id, 20, true, PARAMS) :: Gundan.SaihenMove
			expect(move.amount).toBe(5)
			expect(gundan.yobihei).toBe(55)
			-- 再編は予備兵から現在兵へ移すだけで、総兵力は損耗の 30 だけ減ったまま
			expect(Gundan.soheiryokuOf(state, gun)).toBe(before - 30)
			expectKensaOk(state)
		end
	)

	test(
		`{gun}: 帰還・帰還不能・再編中断・再編の上忍の予備兵が尽きたら突撃に移り、突撃の上忍に伏兵の返却で予備兵が戻れば帰還に戻る`,
		function()
			-- 帰還の間に、上忍の撃破の後に残った部隊の補充で予備兵が尽きた
			local kikan = newState()
			local a = getOf(kikan, id)
			expect(Gundan.addButai(kikan, id, "Nokori", 10)).toBe(10)
			expect(Gundan.removeButai(kikan, id, "Haiso")).toBe(30)
			expect(Gundan.setSaihensaki(kikan, id, kyoten, nil, 1)).toBe("Kikan")
			expect(Gundan.hoju(kikan, "Nokori", 50)).toBe(50)
			expect(a.jotai).toBe("Totsugeki")
			expect(a.saihensaki).toBe(nil)
			-- 帰還不能（経路なしの待ち）の間に予備兵を損耗で失った。待ちの記録は突撃で閉じる
			local funo = newState()
			local b = getOf(funo, id)
			expect(Gundan.removeButai(funo, id, "Haiso")).toBe(30)
			expect(Gundan.setSaihensaki(funo, id, nil, "NoRoute", 5)).toBe("KikanFuno")
			expect(Gundan.sonmoYobihei(funo, id, 60)).toBe(60)
			expect(b.jotai).toBe("Totsugeki")
			expect(b.reason).toBe(nil)
			expect((funo.kiroku.keiro[1] :: Gundan.KeiroKiroku).owari).toBe("Totsugeki")
			-- 再編中断（上忍だけ）の間に予備兵が尽きた
			local chudan = newState()
			local c = getOf(chudan, id)
			expect(Gundan.removeButai(chudan, id, "Haiso")).toBe(30)
			expect(Gundan.setSaihensaki(chudan, id, kyoten, nil, 1)).toBe("Kikan")
			expect(Gundan.chudan(chudan, id, "Soshitsu", 2)).toBe("SaihenChudan")
			expect(Gundan.sonmoYobihei(chudan, id, 60)).toBe(60)
			expect(c.jotai).toBe("Totsugeki")
			expect(c.chudan).toBe(nil)
			-- 再編の途中で率いる部隊を失い、予備兵も無い
			local saihen = newState()
			local d = getOf(saihen, id)
			expect(Gundan.removeButai(saihen, id, "Haiso")).toBe(30)
			expect(Gundan.setSaihensaki(saihen, id, kyoten, nil, 1)).toBe("Kikan")
			expect(Gundan.tochaku(saihen, id, 2)).toBe("Saihen")
			expect(Gundan.saihenStep(saihen, id, 2, true, PARAMS)).toEqual({ butai = id, amount = 5, created = true })
			expect(Gundan.sonmoYobihei(saihen, id, 55)).toBe(55)
			expect(Gundan.removeButai(saihen, id, "Haiso")).toBe(5)
			expect(d.jotai).toBe("Totsugeki")
			-- 再編中断で部隊を率いたまま予備兵が尽き、その部隊も失った
			local butai = newState()
			local e = getOf(butai, id)
			expect(Gundan.douki(butai, id, 0)).toBe(30)
			expect(Gundan.removeButai(butai, id, "Haiso")).toBe(0)
			expect(Gundan.setSaihensaki(butai, id, kyoten, nil, 1)).toBe("Kikan")
			expect(Gundan.tochaku(butai, id, 2)).toBe("Saihen")
			expect(Gundan.saihenStep(butai, id, 2, true, PARAMS)).toEqual({ butai = id, amount = 5, created = true })
			expect(Gundan.chudan(butai, id, "Kiken", 3)).toBe("SaihenChudan")
			expect(Gundan.sonmoYobihei(butai, id, 55)).toBe(55)
			-- 率いる兵が残る間は再編中断のまま（率いる部隊ごと選び直す）
			expect(e.jotai).toBe("SaihenChudan")
			expect(Gundan.removeButai(butai, id, "Haiso")).toBe(5)
			expect(e.jotai).toBe("Totsugeki")
			-- 突撃の上忍に、伏兵の返却で予備兵が戻った（帰還に戻り、再編先は呼ぶ側が選び直す）
			local henkyaku = newState()
			local f = getOf(henkyaku, id)
			expect(Gundan.addButai(henkyaku, id, "Fukuhei1", 60)).toBe(60)
			expect(Gundan.removeButai(henkyaku, id, "Haiso")).toBe(30)
			expect(f.jotai).toBe("Totsugeki")
			expect(Gundan.removeButai(henkyaku, "Fukuhei1", "Henkyaku")).toBe(60)
			expect(f.jotai).toBe("Kikan")
			expect(f.saihensaki).toBe(nil)
			expect(f.yobihei).toBe(60)
			for _, state in { kikan, funo, chudan, saihen, butai, henkyaku } do
				expectKensaOk(state)
			end
		end
	)

	test(
		`{gun}: 上忍撃破＋兵あり。再起待ちの後、予備兵から再起の損耗を払って再起先で再編し、健在に戻る`,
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
			expect(gundan.jotai).toBe("Saihen")
			expect(gundan.saihensaki).toBe(kyoten)
			expect(gundan.yobihei).toBe(50)
			expect(gundan.sonmo.Saiki).toBe(10)
			expect(gundan.saikiCount).toBe(1)
			expect(Gundan.soheiryokuOf(state, gun)).toBe(before - 10)
			-- 再編: 5 秒ごとに 5 ずつ。上忍なしで残った部隊とは別の部隊を立て直す
			expect(Gundan.saihenStep(state, id, 145, true, PARAMS)).toEqual({
				butai = `{id}Saihen1`,
				amount = 5,
				created = true,
			})
			for t = 150, 170, 5 do
				expect(Gundan.saihenStep(state, id, t, true, PARAMS)).toEqual({
					butai = `{id}Saihen1`,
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
			-- 伏兵が潜んだまま期限で戻ると、予備兵が戻って理由を外す（補充と返却では総兵力は変わらない）
			expect(Gundan.removeButai(state, "Fukuhei1", "Henkyaku")).toBe(20)
			expect(gundan.yobihei).toBe(20)
			expect(gundan.reason).toBe(nil)
			expect(Gundan.soheiryokuOf(state, gun)).toBe(before)
			expect(Gundan.saiki(state, id, kyoten, 46, nil, PARAMS)).toBe(PARAMS.SaikiHealth)
			expect(gundan.yobihei).toBe(10)
			expect(gundan.jotai).toBe("Saihen")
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

	test(
		`{gun}: 帰路切断。帰還中に再編先へ行けなくなったら理由を持って帰還不能になり、新しい再編先で帰還に戻る`,
		function()
			local state = newState()
			local gundan = getOf(state, id)
			expect(Gundan.sonmo(state, id, 20)).toBe(20)
			-- 残り 10 の部隊が拠点の陥落でなく敗走して消えた（敗走の損耗）
			expect(Gundan.removeButai(state, id, "Haiso")).toBe(10)
			expect(gundan.jotai).toBe("Kikan")
			expect(Gundan.setSaihensaki(state, id, "Saki1")).toBe("Kikan")
			-- 落石や拠点の陥落で道が切れ、ほかに向かえる再編先も無い
			expect(Gundan.setSaihensaki(state, id, nil, "NoRoute")).toBe("KikanFuno")
			expect(gundan.reason).toBe("NoRoute")
			expect(gundan.saihensaki).toBe(nil)
			expect(Gundan.tochaku(state, id, 30)).toBe("KikanFuno")
			-- 道が戻って再判定で別の再編先が決まった
			expect(Gundan.setSaihensaki(state, id, "Saki2")).toBe("Kikan")
			expect(gundan.reason).toBe(nil)
			expect(gundan.saihensaki).toBe("Saki2")
			expect(Gundan.tochaku(state, id, 40)).toBe("Saihen")
			expect(Gundan.saihenStep(state, id, 40, true, PARAMS)).toEqual({ butai = id, amount = 5, created = true })
			expect(gundan.sonmo.Haiso).toBe(10)
			expectKensaOk(state)
		end
	)

	test(
		`{gun}: 再編中に拠点喪失。再編していた部隊は敗走で失い、上忍は再編先を外して再編中断（拠点喪失）にする`,
		function()
			local state = newState()
			local gundan = getOf(state, id)
			local other = Gundan.soheiryokuOf(state, opponent)
			expect(Gundan.removeButai(state, id, "Haiso")).toBe(30)
			expect(Gundan.setSaihensaki(state, id, kyoten)).toBe("Kikan")
			expect(Gundan.tochaku(state, id, 0)).toBe("Saihen")
			expect(Gundan.saihenStep(state, id, 0, true, PARAMS)).toEqual({ butai = id, amount = 5, created = true })
			expect(Gundan.saihenStep(state, id, 5, true, PARAMS)).toEqual({ butai = id, amount = 5, created = false })
			-- 同じ拠点の守備の部隊もいる
			local shubiId = `Shubi{p}Kyoten`
			expect(Gundan.addButai(state, shubiId, `{shubiId}1`, 12)).toBe(12)
			local before = Gundan.soheiryokuOf(state, gun)
			local lost = Gundan.kanraku(state, kyoten, gun, { id, `{shubiId}1` })
			-- 再編していた 10 と守備の 12 は敗走、守備の軍団の予備兵 78 は陥落の損耗
			expect(lost).toBe(10 + 12 + 78)
			expect(Gundan.soheiryokuOf(state, gun)).toBe(before - 100)
			expect(gundan.jotai).toBe("SaihenChudan")
			expect(gundan.chudan).toBe("Soshitsu")
			expect(gundan.saihensaki).toBe(nil)
			expect(gundan.butai).toBe(nil)
			expect(gundan.yobihei).toBe(50)
			expect(getOf(state, shubiId).jotai).toBe("Taijo")
			-- 相手の軍の帳簿は変わらない
			expect(Gundan.soheiryokuOf(state, opponent)).toBe(other)
			-- 選び直した再編先へ向かう間も再編中断のまま。着いて安全を確かめたら、残りの予備兵から立て直す
			expect(Gundan.setSaihensaki(state, id, "Saki2")).toBe("SaihenChudan")
			expect(Gundan.tochaku(state, id, 100)).toBe("Saihen")
			expect(gundan.chudan).toBe(nil)
			expectKensaOk(state)
		end
	)
end

test(
	"再編は重ねて始めない（着いたことの二重の知らせ、同じ時刻の二度の進め、同じ再編先の指定し直し）",
	function()
		local state = newState()
		local gundan = getOf(state, "TJonin")
		expect(Gundan.removeButai(state, "TJonin", "Haiso")).toBe(30)
		expect(Gundan.setSaihensaki(state, "TJonin", "TKyoten")).toBe("Kikan")
		expect(Gundan.tochaku(state, "TJonin", 100)).toBe("Saihen")
		expect(Gundan.tochaku(state, "TJonin", 101)).toBe("Saihen")
		expect(gundan.saihenAt).toBe(100)
		expect(Gundan.saihenStep(state, "TJonin", 101, true, PARAMS)).toEqual({
			butai = "TJonin",
			amount = 5,
			created = true,
		})
		expect(Gundan.saihenStep(state, "TJonin", 101, true, PARAMS)).toBe(nil)
		expect(Gundan.saihenStep(state, "TJonin", 105, true, PARAMS)).toBe(nil)
		-- 同じ再編先を指定し直しても、再編を始め直さない
		expect(Gundan.setSaihensaki(state, "TJonin", "TKyoten")).toBe("Saihen")
		expect(gundan.saihenAt).toBe(106)
		expect(Gundan.saihenStep(state, "TJonin", 106, true, PARAMS)).toEqual({
			butai = "TJonin",
			amount = 5,
			created = false,
		})
		expect(gundan.heisu.TJonin).toBe(10)
		expect(gundan.yobihei).toBe(50)
		-- 再編中に再起はしない
		local health, failure = Gundan.saiki(state, "TJonin", "TKyoten", 1000, nil, PARAMS)
		expect(health).toBe(nil)
		expect(failure).toBe("NotSaikimachi")
		expectKensaOk(state)
	end
)

test("再編は進めてよい間だけ移し、予備兵が尽きたら途中の兵数で健在に戻る", function()
	local state = newState()
	local gundan = getOf(state, "MJonin")
	expect(Gundan.addButai(state, "MJonin", "Fukuhei1", 52)).toBe(52)
	expect(Gundan.removeButai(state, "MJonin", "Haiso")).toBe(30)
	expect(Gundan.setSaihensaki(state, "MJonin", "MKyoten")).toBe("Kikan")
	expect(Gundan.tochaku(state, "MJonin", 0)).toBe("Saihen")
	-- 交戦中か近くに敵がいる間は移さず、移すのを次の間隔まで延ばす
	expect(Gundan.saihenStep(state, "MJonin", 0, false, PARAMS)).toBe(nil)
	expect(gundan.saihenAt).toBe(5)
	expect(Gundan.saihenStep(state, "MJonin", 3, true, PARAMS)).toBe(nil)
	expect(Gundan.saihenStep(state, "MJonin", 5, true, PARAMS)).toEqual({
		butai = "MJonin",
		amount = 5,
		created = true,
	})
	-- 残りの予備兵 3 を移したら、上限の 30 に届かなくても健在に戻る
	expect(Gundan.saihenStep(state, "MJonin", 10, true, PARAMS)).toEqual({
		butai = "MJonin",
		amount = 3,
		created = false,
	})
	expect(gundan.jotai).toBe("Kenzai")
	expect(gundan.heisu.MJonin).toBe(8)
	expect(gundan.saihensaki).toBe(nil)
	expectKensaOk(state)
end)

test(
	"突撃の上忍は、伏兵の返却で予備兵が戻れば帰還に戻り、選び直した再編先に着いてから再編する",
	function()
		local state = newState()
		local gundan = getOf(state, "TJonin")
		expect(Gundan.addButai(state, "TJonin", "Fukuhei1", 60)).toBe(60)
		expect(Gundan.removeButai(state, "TJonin", "Haiso")).toBe(30)
		expect(gundan.jotai).toBe("Totsugeki")
		expect(Gundan.removeButai(state, "Fukuhei1", "Henkyaku")).toBe(60)
		expect(gundan.yobihei).toBe(60)
		expect(gundan.jotai).toBe("Kikan")
		-- 着く前は兵を移さない
		expect(Gundan.saihenStep(state, "TJonin", 10, true, PARAMS)).toBe(nil)
		expect(Gundan.setSaihensaki(state, "TJonin", "TKyoten")).toBe("Kikan")
		expect(Gundan.tochaku(state, "TJonin", 50)).toBe("Saihen")
		expect(Gundan.saihenStep(state, "TJonin", 50, true, PARAMS)).toEqual({
			butai = "TJonin",
			amount = 5,
			created = true,
		})
		expect(gundan.jotai).toBe("Saihen")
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
		expect(gundan.saihensaki).toBe("MHonjin")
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
	"健在の上忍が率いる部隊を外すと帰還（部隊喪失）。撃破の後に残った部隊を外しても状態は変わらない",
	function()
		local state = newState()
		local teki = getOf(state, "TJonin")
		-- 率いていない部隊（伏兵部隊）を外しても健在のまま
		expect(Gundan.addButai(state, "TJonin", "Fukuhei1", 10)).toBe(10)
		expect(Gundan.removeButai(state, "Fukuhei1", "Henkyaku")).toBe(10)
		expect(teki.jotai).toBe("Kenzai")
		-- 率いる部隊が尽きて外れたら、上忍は帰還へ（予備兵はそのまま）
		expect(Gundan.douki(state, "TJonin", 0)).toBe(30)
		expect(Gundan.removeButai(state, "TJonin", "Haiso")).toBe(0)
		expect(teki.jotai).toBe("Kikan")
		expect(teki.butai).toBe(nil)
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
		-- 戻った上忍は部隊を率いず、上忍なしで残った部隊も、新しい部隊も満たさない（兵は再編で予備兵から移す）
		expect(gundan.butai).toBe(nil)
		expect(gundan.heisu).toEqual({ TJonin = 30 })
		expect(gundan.jotai).toBe("Saihen")
		expectKensaOk(state)
	end
)

-- 最新の PM判断（2026-10-21・帳簿試作の次段階）の会計

test(
	"伏兵は同じ軍団の予備兵から最大 20 を出し、期限の終わりには生き残りだけを同じ軍団へ戻す（総兵力は損耗の分だけ減る）",
	function()
		local state = newState()
		local before = totalsOf(state)
		local moto = getOf(state, "TJonin")
		expect(Gundan.fukuhei(state, "Tekigun", "TJoninChara", "Fukuhei1", 20)).toBe(20)
		expect(moto.yobihei).toBe(40)
		expect(Gundan.ofButai(state, "Fukuhei1")).toBe(moto)
		expect(totalsOf(state)).toEqual(before)
		-- 潜んだまま 6 が倒れ、期限で残りの 14 だけを予備兵へ戻す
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
			-- 再編の部隊は予備兵から作り、旧部隊とは別の部隊 ID
			local move = Gundan.saihenStep(state, id, 45, true, PARAMS) :: Gundan.SaihenMove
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
	"陥落でまとめて減った量（敗走と陥落）と時刻を記録し、取った側と取り返した側が守備を作れない時間を数える",
	function()
		local state = newState()
		-- 敵軍の守備の軍団の部隊 20 を拠点に置いてから陥落させる
		expect(Gundan.addButai(state, "ShubiTKyoten", "ShubiTKyoten1", 20)).toBe(20)
		expect(Gundan.canCreateShubi(state, "TKyoten", "Tekigun")).toBe(true)
		expect(Gundan.kanraku(state, "TKyoten", "Tekigun", { "ShubiTKyoten1" }, 30)).toBe(20 + 70)
		expect(state.kiroku.kanraku).toEqual({
			{ kyoten = "TKyoten", gun = "Tekigun", at = 30, haiso = 20, kanraku = 70 },
		})
		-- 取った味方軍には守備の軍団が無く、敵軍の守備の軍団は予備兵を失った
		expect(Gundan.canCreateShubi(state, "TKyoten", "Mikatagun")).toBe(false)
		expect(Gundan.canCreateShubi(state, "TKyoten", "Tekigun")).toBe(false)
		-- 陥落したことの無い拠点は数えない
		Gundan.kirokuStep(state, { TKyoten = "Mikatagun", MKyoten = "Mikatagun" }, 30)
		Gundan.kirokuStep(state, { TKyoten = "Mikatagun", MKyoten = "Mikatagun" }, 50)
		expect(state.kiroku.shubiFuka).toEqual({ TKyoten = 20 })
		-- 取り返しても作れない（陥落で予備兵を失っている）
		Gundan.kirokuStep(state, { TKyoten = "Tekigun", MKyoten = "Mikatagun" }, 65)
		expect(state.kiroku.shubiFuka).toEqual({ TKyoten = 35 })
		-- 守備の軍団が残っている拠点は作れる
		expect(Gundan.canCreateShubi(state, "MKyoten", "Mikatagun")).toBe(true)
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
	end
)

test(
	"伊賀1・軍団の帳簿の開始時の帳簿は通常の伊賀1と同じ（味方軍 480・敵軍 570・差 -90）",
	function()
		local iga1 = Gundan.forStage("Iga1", PARAMS) :: Gundan.State
		local state, problems = Gundan.forStage("Iga1Gundan", PARAMS)
		expect(problems).toEqual({})
		local gundan = state :: Gundan.State
		expect(totalsOf(gundan)).toEqual(totalsOf(iga1))
		expect(totalsOf(gundan)).toEqual({ 480, 570 })
		expect(Gundan.saText(Gundan.saOf(gundan))).toBe("-90")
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
	"伊賀1・軍団の帳簿で、試験の上忍1の軍団が損耗→帰還→再編→撃破→再起→再編→退場と進み、総兵力は損耗でだけ減る",
	function()
		local state = Gundan.forStage("Iga1Gundan", PARAMS) :: Gundan.State
		local gundan = getOf(state, "Teki1")
		local tekigun = function()
			return Gundan.soheiryokuOf(state, "Tekigun")
		end
		-- 損耗（交戦で 20 減る）
		expect(Gundan.douki(state, "Teki1", 10)).toBe(20)
		expect(tekigun()).toBe(550)
		-- 部隊喪失で帰還
		expect(Gundan.douki(state, "Teki1", 0)).toBe(10)
		expect(Gundan.removeButai(state, "Teki1", "Haiso")).toBe(0)
		expect(gundan.jotai).toBe("Kikan")
		expect(tekigun()).toBe(540)
		-- 合流先（再編先）に実際に着いてから再編
		expect(Gundan.setSaihensaki(state, "Teki1", "Fumoto")).toBe("Kikan")
		expect(Gundan.tochaku(state, "Teki1", 10)).toBe("Saihen")
		local now = 10
		local created: { string } = {}
		while gundan.jotai == "Saihen" do
			local move = Gundan.saihenStep(state, "Teki1", now, true, PARAMS)
			if move and move.created then
				table.insert(created, move.butai)
			end
			now += PARAMS.SaihenInterval
		end
		expect(created).toEqual({ "Teki1" })
		expect(gundan.jotai).toBe("Kenzai")
		expect(gundan.heisu.Teki1).toBe(30)
		expect(gundan.yobihei).toBe(30)
		-- 再編では総兵力は変わらない
		expect(tekigun()).toBe(540)
		-- 撃破で再起待ち（旧部隊 30 は上忍なしで残る）
		local jotai, counted = Gundan.gekiha(state, "Teki1", 100)
		expect(jotai).toBe("Saikimachi")
		expect(counted).toBe(true)
		-- 再起で予備兵から 10 の損耗
		expect(Gundan.saiki(state, "Teki1", "Fumoto", 145, nil, PARAMS)).toBe(0.5)
		expect(tekigun()).toBe(530)
		-- 再編は旧部隊と別の部隊で、予備兵の 20 が尽きたところで健在に戻る
		now = 145
		while gundan.jotai == "Saihen" do
			local move = Gundan.saihenStep(state, "Teki1", now, true, PARAMS)
			if move and move.created then
				table.insert(created, move.butai)
			end
			now += PARAMS.SaihenInterval
		end
		expect(created).toEqual({ "Teki1", "Teki1Saihen1" })
		expect(gundan.jotai).toBe("Kenzai")
		expect(gundan.heisu).toEqual({ Teki1 = 30, Teki1Saihen1 = 20 })
		expect(gundan.yobihei).toBe(0)
		expect(tekigun()).toBe(530)
		-- 両方の部隊が尽き、予備兵も無いので上忍は突撃に移る。突撃の上忍が倒れたら退場
		expect(Gundan.douki(state, "Teki1", 0)).toBe(30)
		expect(Gundan.removeButai(state, "Teki1", "Haiso")).toBe(0)
		expect(Gundan.douki(state, "Teki1Saihen1", 0)).toBe(20)
		expect(Gundan.removeButai(state, "Teki1Saihen1", "Haiso")).toBe(0)
		expect(gundan.jotai).toBe("Totsugeki")
		expect(Gundan.gekiha(state, "Teki1", 300)).toBe("Taijo")
		expect(tekigun()).toBe(480)
		expect(gundan.sonmo).toEqual({ Sento = 80, Haiso = 0, Kanraku = 0, Saiki = 10 })
		expect(Gundan.sonmoOf(gundan)).toBe(90)
		expectKensaOk(state)
	end
)

-- 再編中断（PM判断 2026-10-21・統合試作の次段階）。両軍で、状態と記録が一致し、同じ兵を二重に数えない

local ANZEN: Gundan.SakiJokyo = { mochi = true, renketsu = true, kiken = false }
local KIKEN: Gundan.SakiJokyo = { mochi = true, renketsu = true, kiken = true }
local KORITSU: Gundan.SakiJokyo = { mochi = true, renketsu = false, kiken = false }
local SOSHITSU: Gundan.SakiJokyo = { mochi = false, renketsu = true, kiken = false }

for _, gun in Gun.list do
	local p = prefixOf(gun)
	local id = `{p}Jonin`
	local kyoten = `{p}Kyoten`

	-- 部隊を失った上忍が再編先 kyoten に着き、予備兵から 5 ずつ times 回移した帳簿（時刻 0 に着き、5 秒ごとに移す）
	local function saihenState(times: number): (Gundan.State, Gundan.Gundan)
		local state = newState()
		local gundan = getOf(state, id)
		expect(Gundan.removeButai(state, id, "Haiso")).toBe(30)
		expect(Gundan.setSaihensaki(state, id, kyoten, nil, 0)).toBe("Kikan")
		expect(Gundan.tochaku(state, id, 0)).toBe("Saihen")
		for index = 1, times do
			expect(Gundan.saihenStep(state, id, (index - 1) * PARAMS.SaihenInterval, true, PARAMS) ~= nil).toBe(true)
		end
		return state, gundan
	end

	test(
		`{gun}: ① 少数の兵を再編した直後に再編先が孤立したら、率いる部隊ごと再編中断（孤立）にし、選び直した先に着いて`
			.. "安全を確かめてから、同じ予備兵で再編を再開する",
		function()
			local state, gundan = saihenState(2)
			expect(gundan.heisu[id]).toBe(10)
			expect(gundan.yobihei).toBe(50)
			local before = totalsOf(state)
			-- 孤立はすぐ中断。率いる 10 の部隊と予備兵 50 はそのまま
			expect(Gundan.mitooshi(state, id, KORITSU, 6, PARAMS)).toBe("Koritsu")
			expect(gundan.jotai).toBe("SaihenChudan")
			expect(gundan.chudan).toBe("Koritsu")
			expect(gundan.saihensaki).toBe(nil)
			expect(gundan.butai).toBe(id)
			expect(gundan.heisu[id]).toBe(10)
			expect(gundan.yobihei).toBe(50)
			-- 中断の間は兵を移さない（自動で再編を成功にしない）
			expect(Gundan.saihenStep(state, id, 10, true, PARAMS)).toBe(nil)
			expect(gundan.jotai).toBe("SaihenChudan")
			-- 選び直した先へ、再編中断のまま向かう
			expect(Gundan.setSaihensaki(state, id, "Saki2", nil, 8)).toBe("SaihenChudan")
			expect(gundan.saihensaki).toBe("Saki2")
			expect(gundan.chudan).toBe("Koritsu")
			-- 着いても安全でなければ再開しない
			expect(Gundan.tochaku(state, id, 30, false)).toBe("SaihenChudan")
			expect(Gundan.tochaku(state, id, 32, true)).toBe("Saihen")
			expect(gundan.chudan).toBe(nil)
			-- 同じ予備兵から、率いている部隊へ移す（新しい部隊を作らない）
			expect(Gundan.saihenStep(state, id, 32, true, PARAMS)).toEqual({ butai = id, amount = 5, created = false })
			expect(gundan.heisu[id]).toBe(15)
			expect(gundan.yobihei).toBe(45)
			expect(totalsOf(state)).toEqual(before)
			expect(state.kiroku.chudan[id]).toBe(1)
			expect(state.kiroku.saki).toEqual({
				{ gundan = id, kyoten = kyoten, at = 0, tochakuAt = 0, chudan = "Koritsu", chudanAt = 6 },
				{ gundan = id, kyoten = "Saki2", at = 8, tochakuAt = 32 },
			})
			expectKensaOk(state)
		end
	)

	test(
		`{gun}: ① 再編先が陥落しても、範囲の外にいた率いる部隊は残り、率いたまま再編中断（拠点喪失）で選び直す`,
		function()
			local state, gundan = saihenState(1)
			local before = Gundan.soheiryokuOf(state, gun)
			-- 率いる部隊（5）は範囲の外にいた。守備の軍団の予備兵 90 は陥落で失う
			expect(Gundan.kanraku(state, kyoten, gun, {}, 7)).toBe(90)
			expect(Gundan.soheiryokuOf(state, gun)).toBe(before - 90)
			expect(gundan.jotai).toBe("SaihenChudan")
			expect(gundan.chudan).toBe("Soshitsu")
			expect(gundan.butai).toBe(id)
			expect(gundan.heisu[id]).toBe(5)
			expect(gundan.yobihei).toBe(55)
			expect(Gundan.setSaihensaki(state, id, "Saki2", nil, 8)).toBe("SaihenChudan")
			expect(Gundan.tochaku(state, id, 20, true)).toBe("Saihen")
			expect(state.kiroku.saki[1].chudan).toBe("Soshitsu")
			expect(state.kiroku.saki[1].chudanAt).toBe(7)
			expectKensaOk(state)
		end
	)

	test(
		`{gun}: 再編先の危険が ChudanKikenTime 秒続いたら再編中断（危険）。途切れたら数え直し、選び直した先も見直す`,
		function()
			local state, gundan = saihenState(0)
			expect(Gundan.mitooshi(state, id, KIKEN, 0, PARAMS)).toBe(nil)
			expect(Gundan.mitooshi(state, id, KIKEN, 9, PARAMS)).toBe(nil)
			-- 危険が途切れたら数え直す
			expect(Gundan.mitooshi(state, id, ANZEN, 9.5, PARAMS)).toBe(nil)
			expect(gundan.kikenAt).toBe(nil)
			expect(Gundan.mitooshi(state, id, KIKEN, 10, PARAMS)).toBe(nil)
			expect(Gundan.mitooshi(state, id, KIKEN, 19.5, PARAMS)).toBe(nil)
			expect(gundan.jotai).toBe("Saihen")
			expect(Gundan.mitooshi(state, id, KIKEN, 20, PARAMS)).toBe("Kiken")
			expect(gundan.jotai).toBe("SaihenChudan")
			expect(gundan.chudan).toBe("Kiken")
			-- 再編先が無い間（選び直す前・待つ間）は見直さない
			expect(Gundan.mitooshi(state, id, SOSHITSU, 21, PARAMS)).toBe(nil)
			-- 選び直した先を失ったら、再編中断のまま理由を替えて選び直す（中断の回数は増やさない）
			expect(Gundan.setSaihensaki(state, id, "Saki2", nil, 22)).toBe("SaihenChudan")
			expect(Gundan.mitooshi(state, id, SOSHITSU, 23, PARAMS)).toBe("Soshitsu")
			expect(gundan.chudan).toBe("Soshitsu")
			expect(gundan.saihensaki).toBe(nil)
			expect(state.kiroku.chudan[id]).toBe(1)
			expect(#state.kiroku.saki).toBe(2)
			expect(state.kiroku.saki[2].chudan).toBe("Soshitsu")
			-- 健在の軍団は見直さない
			local other = newState()
			expect(Gundan.mitooshi(other, id, SOSHITSU, 0, PARAMS)).toBe(nil)
			expect(getOf(other, id).jotai).toBe("Kenzai")
			expectKensaOk(state)
		end
	)

	test(
		`{gun}: 帰還中（再編先へ歩いている間）に再編先を失っても再編中断。部隊を失った上忍だけで選び直す`,
		function()
			local state = newState()
			local gundan = getOf(state, id)
			expect(Gundan.removeButai(state, id, "Haiso")).toBe(30)
			expect(Gundan.setSaihensaki(state, id, kyoten, nil, 0)).toBe("Kikan")
			expect(Gundan.chudan(state, id, "Kiken", 3)).toBe("SaihenChudan")
			expect(gundan.butai).toBe(nil)
			expect(gundan.yobihei).toBe(60)
			-- 健在・帰還不能（再編先なし）の軍団は中断しない
			local other = newState()
			expect(Gundan.chudan(other, id, "Kiken", 0)).toBe("Kenzai")
			expect(Gundan.removeButai(other, id, "Haiso")).toBe(30)
			expect(Gundan.setSaihensaki(other, id, nil, "NoRoute")).toBe("KikanFuno")
			expect(Gundan.chudan(other, id, "Kiken", 0)).toBe("KikanFuno")
			expect(other.kiroku.chudan[id]).toBe(nil)
			expectKensaOk(state)
			expectKensaOk(other)
		end
	)

	test(
		`{gun}: ② 再編中に道が全部閉じたら、再編中断のまま理由（帰り道なし）を持って待ち、道が戻って選び直したら再開する`,
		function()
			local state, gundan = saihenState(1)
			expect(Gundan.mitooshi(state, id, KORITSU, 6, PARAMS)).toBe("Koritsu")
			-- 向かえる先が無い（帰り道なし）
			expect(Gundan.setSaihensaki(state, id, nil, "NoRoute", 8)).toBe("SaihenChudan")
			expect(gundan.reason).toBe("NoRoute")
			expect(gundan.chudan).toBe("Koritsu")
			-- 待つ間は兵を移さず、着いたことにもしない。判断し直しても道が無ければ待ったまま（帰還不能にしない）
			expect(Gundan.saihenStep(state, id, 10, true, PARAMS)).toBe(nil)
			expect(Gundan.tochaku(state, id, 10, true)).toBe("SaihenChudan")
			expect(Gundan.setSaihensaki(state, id, nil, "NoRoute", 12)).toBe("SaihenChudan")
			expect(gundan.heisu[id]).toBe(5)
			-- 道が戻った（解除）。元の再編先を選び直し、そこにいるので安全を確かめて再開
			expect(Gundan.setSaihensaki(state, id, kyoten, nil, 14)).toBe("SaihenChudan")
			expect(gundan.reason).toBe(nil)
			expect(Gundan.tochaku(state, id, 14, true)).toBe("Saihen")
			expect(Gundan.saihenStep(state, id, 14, true, PARAMS)).toEqual({ butai = id, amount = 5, created = false })
			expect(gundan.heisu[id]).toBe(10)
			expect(gundan.yobihei).toBe(50)
			expect(state.kiroku.chudan[id]).toBe(1)
			expect(#state.kiroku.saki).toBe(2)
			expectKensaOk(state)
		end
	)

	test(
		`{gun}: ③ 予備兵 0 で再編中断した上忍は、率いる部隊があれば着いたら今の兵数のまま健在、無ければ待たずに突撃に移る`,
		function()
			local state, gundan = saihenState(2)
			expect(Gundan.mitooshi(state, id, SOSHITSU, 6, PARAMS)).toBe("Soshitsu")
			-- 中断の間に予備兵が尽きた
			expect(Gundan.sonmoYobihei(state, id, 50)).toBe(50)
			expect(Gundan.setSaihensaki(state, id, "Saki2", nil, 7)).toBe("SaihenChudan")
			expect(Gundan.tochaku(state, id, 20, true)).toBe("Kenzai")
			expect(gundan.heisu[id]).toBe(10)
			expect(gundan.saihensaki).toBe(nil)
			expect(gundan.chudan).toBe(nil)
			-- 部隊を失った上忍は、予備兵 0 なら再編先へ帰らずに突撃に移る（再編先を選ばせても、着いたことにしても変わらない）
			local other = newState()
			local lone = getOf(other, id)
			expect(Gundan.hoju(other, id, 60)).toBe(60)
			expect(Gundan.removeButai(other, id, "Haiso")).toBe(90)
			expect(lone.jotai).toBe("Totsugeki")
			expect(Gundan.setSaihensaki(other, id, kyoten, nil, 0)).toBe("Totsugeki")
			expect(Gundan.mitooshi(other, id, SOSHITSU, 1, PARAMS)).toBe(nil)
			expect(Gundan.tochaku(other, id, 3, true)).toBe("Totsugeki")
			expect(lone.jotai).toBe("Totsugeki")
			expect(Gundan.zanheiryokuOf(lone)).toBe(0)
			expectKensaOk(state)
			expectKensaOk(other)
		end
	)

	test(
		`{gun}: ④ 再編中・再編中断の上忍が撃破されたら再起待ちになり、率いていた部隊は上忍なしで同じ軍団に残る`,
		function()
			for _, chudan in { false, true } do
				local state, gundan = saihenState(1)
				if chudan then
					expect(Gundan.mitooshi(state, id, KORITSU, 6, PARAMS)).toBe("Koritsu")
					expect(Gundan.setSaihensaki(state, id, "Saki2", nil, 7)).toBe("SaihenChudan")
				end
				local before = totalsOf(state)
				local jotai, counted = Gundan.gekiha(state, id, 8)
				expect(jotai).toBe("Saikimachi")
				expect(counted).toBe(true)
				expect(gundan.chudan).toBe(nil)
				expect(gundan.saihensaki).toBe(nil)
				expect(gundan.butai).toBe(nil)
				expect(gundan.heisu[id]).toBe(5)
				expect(gundan.yobihei).toBe(55)
				-- 撃破では総兵力は変わらず、重ねての知らせは数えない
				expect(totalsOf(state)).toEqual(before)
				expect(select(2, Gundan.gekiha(state, id, 9))).toBe(false)
				-- 再起待ちの時間の合計を数える
				Gundan.kirokuStep(state, {}, 8)
				Gundan.kirokuStep(state, {}, 38)
				expect(state.kiroku.saikiMachi[id]).toBe(30)
				-- 再起先は、戻った時刻で着いたことにする
				expect(Gundan.saiki(state, id, "Saki3", 53, nil, PARAMS)).toBe(0.5)
				expect(gundan.jotai).toBe("Saihen")
				local last = state.kiroku.saki[#state.kiroku.saki]
				expect(last).toEqual({ gundan = id, kyoten = "Saki3", at = 53, tochakuAt = 53, saiki = true })
				expect(state.kiroku.chudan[id]).toBe(if chudan then 1 else nil)
				-- 再起の損耗の分だけ総兵力が減る
				expect(Gundan.soheiryokuOf(state, gun)).toBe(before[if gun == "Mikatagun" then 1 else 2] - 10)
				expectKensaOk(state)
			end
		end
	)
end

test(
	"率いる部隊のある再編・防備の再編先は、再編中断を通さずに替えない（帰還と帰還不能は部隊を失った上忍だけ）",
	function()
		local state = newState()
		local gundan = getOf(state, "TJonin")
		expect(Gundan.removeButai(state, "TJonin", "Haiso")).toBe(30)
		expect(Gundan.setSaihensaki(state, "TJonin", "TKyoten")).toBe("Kikan")
		expect(Gundan.tochaku(state, "TJonin", 0)).toBe("Saihen")
		expect(Gundan.saihenStep(state, "TJonin", 0, true, PARAMS) ~= nil).toBe(true)
		expect(Gundan.setSaihensaki(state, "TJonin", "Saki2")).toBe("Saihen")
		expect(Gundan.setSaihensaki(state, "TJonin", nil, "NoRoute")).toBe("Saihen")
		expect(gundan.saihensaki).toBe("TKyoten")
		expect(gundan.reason).toBe(nil)
		expectKensaOk(state)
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

test(
	"伊賀1・軍団の帳簿で、両軍の上忍が再編中に再編先を失い、選び直した先で同じ予備兵から再編を終える（総兵力は損耗でだけ減る）",
	function()
		local state = Gundan.forStage("Iga1Gundan", PARAMS) :: Gundan.State
		for _, case in
			{
				{ gundan = "Mikata1", saki = "Monzen", gun = "Mikatagun" :: Gun.Gun, next = "IgaHonjin" },
				{ gundan = "Teki2", saki = "Fumoto", gun = "Tekigun" :: Gun.Gun, next = "Gakeshita" },
			}
		do
			local gundan = getOf(state, case.gundan)
			local before = Gundan.soheiryokuOf(state, case.gun)
			expect(Gundan.removeButai(state, case.gundan, "Haiso")).toBe(30)
			expect(Gundan.setSaihensaki(state, case.gundan, case.saki, nil, 0)).toBe("Kikan")
			expect(Gundan.tochaku(state, case.gundan, 10)).toBe("Saihen")
			expect(Gundan.saihenStep(state, case.gundan, 10, true, PARAMS)).toEqual({
				butai = case.gundan,
				amount = 5,
				created = true,
			})
			-- 再編先が陥落。立て直した 5 は範囲の中で敗走し、守備の軍団は予備兵を失う
			local shubi = Gundan.shubiOf(state, case.saki, case.gun) :: Gundan.Gundan
			local shubiYobihei = shubi.yobihei
			local lost = Gundan.kanraku(state, case.saki, case.gun, { case.gundan }, 12)
			expect(lost).toBe(5 + shubiYobihei)
			expect(gundan.jotai).toBe("SaihenChudan")
			expect(gundan.chudan).toBe("Soshitsu")
			expect(gundan.yobihei).toBe(55)
			-- 選び直した先へ歩いて着き、安全を確かめて再開。残りの予備兵 55 のうち 30 で立て直す
			expect(Gundan.setSaihensaki(state, case.gundan, case.next, nil, 13)).toBe("SaihenChudan")
			expect(Gundan.tochaku(state, case.gundan, 40, true)).toBe("Saihen")
			local now = 40
			while gundan.jotai == "Saihen" do
				Gundan.saihenStep(state, case.gundan, now, true, PARAMS)
				now += PARAMS.SaihenInterval
			end
			expect(gundan.jotai).toBe("Kenzai")
			expect(Gundan.genzaiheiOf(gundan)).toBe(30)
			expect(gundan.yobihei).toBe(25)
			expect(Gundan.soheiryokuOf(state, case.gun)).toBe(before - 30 - 5 - shubiYobihei)
			expect(state.kiroku.chudan[case.gundan]).toBe(1)
		end
		expectKensaOk(state)
	end
)

-- 経路なしの待ち（PM判断 2026-10-21 朝・経路なしの次の確認）。切れた・戻った・選んだ・動き出した・着いた・再開した時刻と、
-- 待つ間の交戦と会計を1つの記録に残し、再開できた回だけを成功に数える

for _, gun in Gun.list do
	local p = prefixOf(gun)
	local id = `{p}Jonin`
	local kyoten = `{p}Kyoten`

	-- 部隊を失った上忍が再編先 kyoten に着き、予備兵から 5 ずつ times 回移した帳簿（時刻 0 に着き、5 秒ごとに移す）
	local function saihenState(times: number): (Gundan.State, Gundan.Gundan)
		local state = newState()
		local gundan = getOf(state, id)
		expect(Gundan.removeButai(state, id, "Haiso")).toBe(30)
		expect(Gundan.setSaihensaki(state, id, kyoten, nil, 0)).toBe("Kikan")
		expect(Gundan.tochaku(state, id, 0)).toBe("Saihen")
		for index = 1, times do
			expect(Gundan.saihenStep(state, id, (index - 1) * PARAMS.SaihenInterval, true, PARAMS) ~= nil).toBe(true)
		end
		return state, gundan
	end

	local function kansoku(state: Gundan.State, now: number, value: Gundan.KeiroKansoku)
		Gundan.keiroKansoku(state, id, now, value, PARAMS)
	end

	test(
		`{gun}: 経路なしの待ち（残った部隊あり）。切れて待ち、戻って次の判断で選び、動き出し、着いて同じ予備兵から再開するまでの`
			.. "時刻・待つ間の交戦・会計を1つの記録に残す",
		function()
			local state, gundan = saihenState(2)
			expect(Gundan.mitooshi(state, id, KORITSU, 6, PARAMS)).toBe("Koritsu")
			-- 再編中断の直後（選び直す前）は、まだ待ちではない
			expect(Gundan.keiroOpenOf(state, id)).toBe(nil)
			expect(Gundan.setSaihensaki(state, id, nil, "NoRoute", 8)).toBe("SaihenChudan")
			local record = Gundan.keiroOpenOf(state, id) :: Gundan.KeiroKiroku
			expect(record ~= nil).toBe(true)
			expect(record.jotai).toBe("SaihenChudan")
			expect(record.chudan).toBe("Koritsu")
			-- 再編先を諦めた（中断した）時刻と、待ちに入った時刻
			expect(record.chudanAt).toBe(6)
			expect(record.butai).toBe(true)
			expect(record.riyu).toBe("NoRoute")
			expect(record.kiretaAt).toBe(8)
			local kouho = { [kyoten] = "Koritsu", Honjin = "Tsukodome" }
			kansoku(state, 8, { kireta = true, bamen = "Tsukodome", kouho = kouho, torikaeshi = {}, kosen = false })
			-- 待つ間に 10 秒から 13 秒まで交戦した。同じ判断が繰り返し渡されても記録は1つのまま
			kansoku(state, 10, { kireta = true, bamen = "Tsukodome", kosen = true })
			kansoku(state, 12, { kireta = true, bamen = "Tsukodome", kosen = true })
			kansoku(state, 13, { kireta = true, bamen = "Tsukodome", kosen = false })
			expect(Gundan.setSaihensaki(state, id, nil, "NoRoute", 14)).toBe("SaihenChudan")
			expect(#state.kiroku.keiro).toBe(1)
			-- 道が戻った（診断で向かえる先がある）
			kansoku(state, 20, { kireta = false, saki = "Saki2", position = { x = 0, z = 0 } })
			-- 次の判断で選び、道に沿って動き出す（IdoKyori 2 より動いたら）
			expect(Gundan.setSaihensaki(state, id, "Saki2", nil, 21.5)).toBe("SaihenChudan")
			kansoku(state, 21.5, { position = { x = 0, z = 0 }, idochu = true })
			kansoku(state, 22, { position = { x = 1, z = 0 }, idochu = true })
			expect(record.idoAt).toBe(nil)
			kansoku(state, 22.5, { position = { x = 6, z = 0 }, idochu = true })
			expect(record.idoAt).toBe(22.5)
			-- 着いて安全を確かめ、同じ予備兵から再開した
			expect(Gundan.tochaku(state, id, 40, true)).toBe("Saihen")
			expect(record.owari).toBe(nil)
			expect(Gundan.saihenStep(state, id, 40, true, PARAMS)).toEqual({ butai = id, amount = 5, created = false })
			expect(record.owari).toBe("Saikai")
			expect(record.owariAt).toBe(40)
			expect(Gundan.keiroOpenOf(state, id)).toBe(nil)
			expect(Gundan.keiroJikanOf(record)).toEqual({
				machi = 12,
				handan = 1.5,
				ido = 1,
				tochaku = 18.5,
				saihen = 0,
				zentai = 32,
			})
			expect(record.bamen).toBe("Tsukodome")
			expect(record.kouho).toEqual(kouho)
			expect(record.rireki).toEqual({ { at = 8, bamen = "Tsukodome" }, { at = 20, bamen = "Fukkyu" } })
			expect(record.fukkyuSaki).toBe("Saki2")
			expect(record.fukkyuKaisu).toBe(1)
			expect(record.saki).toBe("Saki2")
			expect(record.sentaku).toBe(1)
			expect(record.ofuku).toBe(0)
			expect(record.saisetsudan).toBe(0)
			expect(record.kosenKaisu).toBe(1)
			expect(record.kosenByo).toBe(3)
			-- 待つ間は兵を移さない。再開の最初の 5 だけが予備兵から移る（総兵力は変わらない）
			expect(record.kaikeiMae).toEqual({ genzaihei = 10, yobihei = 50, sonmo = 30 })
			expect(record.kaikeiAto).toEqual({ genzaihei = 15, yobihei = 45, sonmo = 30 })
			expect(record.mondai).toEqual({})
			expect(gundan.yobihei).toBe(45)
			expectKensaOk(state)
		end
	)

	test(
		`{gun}: 経路なしの待ち。選んだ先もまた切れたら同じ記録で待ち直し（数える）、前に諦めた先をまた選んだら往復に数える`,
		function()
			local state = saihenState(1)
			expect(Gundan.mitooshi(state, id, KORITSU, 6, PARAMS)).toBe("Koritsu")
			expect(Gundan.setSaihensaki(state, id, nil, "NoRoute", 7)).toBe("SaihenChudan")
			local record = Gundan.keiroOpenOf(state, id) :: Gundan.KeiroKiroku
			kansoku(state, 7, { kireta = true, bamen = "Seiatsu", torikaeshi = { "Aite1" } })
			kansoku(state, 9, { kireta = false, saki = "Saki2" })
			expect(Gundan.setSaihensaki(state, id, "Saki2", nil, 10)).toBe("SaihenChudan")
			expect(record.handanAt).toBe(10)
			-- 着く前に選んだ先への道も切れて、向かえる先が無くなった
			expect(Gundan.chudan(state, id, "NoRoute", 12)).toBe("SaihenChudan")
			expect(Gundan.setSaihensaki(state, id, nil, "NoRoute", 12)).toBe("SaihenChudan")
			expect(record.saisetsudan).toBe(1)
			expect(record.handanAt).toBe(nil)
			expect(record.saki).toBe(nil)
			kansoku(state, 12, { kireta = true, bamen = "Seiatsu" })
			kansoku(state, 15, { kireta = false, saki = "Saki2" })
			expect(Gundan.setSaihensaki(state, id, "Saki2", nil, 16)).toBe("SaihenChudan")
			expect(Gundan.tochaku(state, id, 16, true)).toBe("Saihen")
			expect(Gundan.saihenStep(state, id, 16, true, PARAMS) ~= nil).toBe(true)
			expect(record.owari).toBe("Saikai")
			expect(record.sentaku).toBe(2)
			expect(record.ofuku).toBe(1)
			expect(record.fukkyuKaisu).toBe(2)
			expect(record.torikaeshi).toEqual({ "Aite1" })
			expect(record.rireki).toEqual({
				{ at = 7, bamen = "Seiatsu" },
				{ at = 9, bamen = "Fukkyu" },
				{ at = 12, bamen = "Seiatsu" },
				{ at = 15, bamen = "Fukkyu" },
			})
			-- 待ちに入ってから最後に戻るまで 8 秒、最後に選んでから着くまで 0 秒（もう中にいた）
			expect(Gundan.keiroJikanOf(record)).toEqual({
				machi = 8,
				handan = 1,
				ido = nil,
				tochaku = 0,
				saihen = 0,
				zentai = 9,
			})
			expect(#state.kiroku.keiro).toBe(1)
			expectKensaOk(state)
		end
	)

	test(
		`{gun}: 経路なしの待ち（上忍だけ）。帰還不能で待ち、選んで着いたら部隊を作って再開。予備兵が尽きたら突撃、撃破・決着でも`
			.. "閉じ、再開の成功に数えるのは再開できた回だけ",
		function()
			local state = newState()
			expect(Gundan.removeButai(state, id, "Haiso")).toBe(30)
			expect(Gundan.setSaihensaki(state, id, nil, "NoRoute", 0)).toBe("KikanFuno")
			local record = Gundan.keiroOpenOf(state, id) :: Gundan.KeiroKiroku
			expect(record.jotai).toBe("KikanFuno")
			expect(record.butai).toBe(false)
			-- 再編先を選ぶ前に待ちに入ったので、諦めた時刻は無い
			expect(record.chudanAt).toBe(nil)
			kansoku(state, 0, { kireta = true, bamen = "Tsukodome", position = { x = 0, z = 0 } })
			kansoku(state, 4, { kireta = false, saki = kyoten, position = { x = 0, z = 0 } })
			expect(Gundan.setSaihensaki(state, id, kyoten, nil, 5)).toBe("Kikan")
			kansoku(state, 5, { position = { x = 0, z = 0 }, idochu = true })
			-- 歩いていない間の位置の揺れは数えない
			kansoku(state, 5.5, { position = { x = 0, z = 9 }, idochu = false })
			expect(record.idoAt).toBe(nil)
			kansoku(state, 6, { position = { x = 0, z = 9 }, idochu = true })
			expect(record.idoAt).toBe(6)
			expect(Gundan.tochaku(state, id, 30)).toBe("Saihen")
			expect(Gundan.saihenStep(state, id, 30, true, PARAMS)).toEqual({ butai = id, amount = 5, created = true })
			expect(record.owari).toBe("Saikai")
			expect(record.saihenAt).toBe(30)
			-- 待つ間に予備兵が尽きたら、待ち続けずに突撃に移って閉じる（再開ではない）
			local totsugeki = newState()
			expect(Gundan.removeButai(totsugeki, id, "Haiso")).toBe(30)
			expect(Gundan.setSaihensaki(totsugeki, id, nil, "Kiken", 0)).toBe("KikanFuno")
			expect(Gundan.sonmoYobihei(totsugeki, id, 1000)).toBe(60)
			expect(getOf(totsugeki, id).jotai).toBe("Totsugeki")
			expect((totsugeki.kiroku.keiro[1] :: Gundan.KeiroKiroku).owari).toBe("Totsugeki")
			expect(Gundan.keiroMatome(totsugeki)[1].totsugeki).toBe(1)
			-- 待つ間に撃破された回と、決着で打ち切られた回
			local gekiha = newState()
			expect(Gundan.removeButai(gekiha, id, "Haiso")).toBe(30)
			expect(Gundan.setSaihensaki(gekiha, id, nil, "NoRoute", 0)).toBe("KikanFuno")
			Gundan.keiroKansoku(gekiha, id, 0, { kireta = true, bamen = "Seiatsu" }, PARAMS)
			expect(Gundan.gekiha(gekiha, id, 7)).toBe("Saikimachi")
			expect((gekiha.kiroku.keiro[1] :: Gundan.KeiroKiroku).owari).toBe("Gekiha")
			local other = if gun == "Mikatagun" then "TJonin" else "MJonin"
			expect(Gundan.removeButai(gekiha, other, "Haiso")).toBe(30)
			expect(Gundan.setSaihensaki(gekiha, other, nil, "Kiken", 8)).toBe("KikanFuno")
			Gundan.keiroKansoku(gekiha, other, 8, { kireta = true, bamen = "Kiken" }, PARAMS)
			Gundan.keiroUchikiri(gekiha, 20)
			local uchikiri = gekiha.kiroku.keiro[2] :: Gundan.KeiroKiroku
			expect(uchikiri.owari).toBe("Uchikiri")
			expect(uchikiri.owariAt).toBe(20)
			expect(Gundan.keiroMatome(gekiha)).toEqual({
				{
					bamen = "Seiatsu",
					butai = false,
					kaisu = 1,
					saikai = 0,
					kenzai = 0,
					totsugeki = 0,
					gekiha = 1,
					uchikiri = 0,
					keizoku = 0,
				},
				{
					bamen = "Kiken",
					butai = false,
					kaisu = 1,
					saikai = 0,
					kenzai = 0,
					totsugeki = 0,
					gekiha = 0,
					uchikiri = 1,
					keizoku = 0,
				},
			})
			expectKensaOk(state)
			expectKensaOk(totsugeki)
			expectKensaOk(gekiha)
		end
	)

	test(
		`{gun}: 再編中断の間は拠点の補充も受けず、待つ間に現在兵か予備兵が増えたら会計の問題にする。予備兵 0 で着いたら健在で閉じる`,
		function()
			local state, gundan = saihenState(1)
			expect(Gundan.mitooshi(state, id, KORITSU, 6, PARAMS)).toBe("Koritsu")
			expect(Gundan.setSaihensaki(state, id, nil, "NoRoute", 7)).toBe("SaihenChudan")
			local record = Gundan.keiroOpenOf(state, id) :: Gundan.KeiroKiroku
			-- 配置の防衛の部隊と同じ ID で作り直した部隊が、拠点の補充を受ける部隊に当たっていても補充しない
			expect(Gundan.hoju(state, id, 2)).toBe(0)
			expect(gundan.heisu[id]).toBe(5)
			kansoku(state, 8, { kireta = true, bamen = "Tsukodome" })
			expect(record.mondai).toEqual({})
			-- 帳簿の外から兵が増えたら（ここでは同じ軍団の予備兵から別の部隊を出した）、問題に残す
			expect(Gundan.addButai(state, id, "Hoka", 10)).toBe(10)
			kansoku(state, 9, { kireta = true, bamen = "Tsukodome" })
			expect(record.mondai).toEqual({ "待つ間に現在兵が 5 から 15 に増えた" })
			-- 率いる部隊を返却で予備兵へ戻すと、予備兵が増え、部隊を失った時刻も残す
			expect(Gundan.removeButai(state, id, "Henkyaku")).toBe(5)
			expect(Gundan.removeButai(state, "Hoka", "Henkyaku")).toBe(10)
			kansoku(state, 10, { kireta = true, bamen = "Tsukodome" })
			expect(record.butaiUshinaiAt).toBe(10)
			expect(record.mondai).toEqual({
				"待つ間に現在兵が 5 から 15 に増えた",
				"待つ間に予備兵が 55 から 60 に増えた",
			})
			-- 再編中（中断していない）の部隊は今までどおり補充を受ける
			local saihen = saihenState(1)
			expect(Gundan.hoju(saihen, id, 2)).toBe(2)
			-- 予備兵 0 の率いる部隊は、着いたら今の兵数のまま健在に戻って閉じる
			local kenzai, lead = saihenState(2)
			expect(Gundan.mitooshi(kenzai, id, KORITSU, 6, PARAMS)).toBe("Koritsu")
			expect(Gundan.setSaihensaki(kenzai, id, nil, "NoRoute", 7)).toBe("SaihenChudan")
			expect(Gundan.sonmoYobihei(kenzai, id, 1000)).toBe(50)
			expect(Gundan.setSaihensaki(kenzai, id, "Saki2", nil, 9)).toBe("SaihenChudan")
			expect(Gundan.tochaku(kenzai, id, 20, true)).toBe("Kenzai")
			expect(lead.heisu[id]).toBe(10)
			local closed = kenzai.kiroku.keiro[1] :: Gundan.KeiroKiroku
			expect(closed.owari).toBe("Kenzai")
			expect(closed.tochakuAt).toBe(20)
			expect(closed.kaikeiAto).toEqual({ genzaihei = 10, yobihei = 0, sonmo = 80 })
			expectKensaOk(state)
			expectKensaOk(kenzai)
		end
	)

	-- 相手の制圧で切れた後の再接続（PM判断 2026-10-21 09:52。比べる設定）。再接続を選んだ・動き出した・拠点に入った・
	-- 取り返した時刻と、戦力不足で下がった時刻、往復と選び直しの回数を、経路なしの待ちの記録に残す

	test(
		`{gun}: 制圧の後の再接続。選んだ・動き出した・拠点に入った・取り返した時刻を残し、取り返した後に選んで着いたら同じ予備兵から`
			.. "再開する。待つ間は兵を移さず、交戦の損耗だけを数える",
		function()
			local state, gundan = saihenState(2)
			expect(Gundan.mitooshi(state, id, KORITSU, 6, PARAMS)).toBe("Koritsu")
			expect(Gundan.setSaihensaki(state, id, nil, "NoRoute", 7)).toBe("SaihenChudan")
			local record = Gundan.keiroOpenOf(state, id) :: Gundan.KeiroKiroku
			local kireta = { kireta = true, bamen = "Seiatsu", torikaeshi = { "Aite1" }, kosen = false }
			kansoku(state, 7, kireta)
			expect(record.saisetsuzoku).toBe(nil)
			-- 再接続を選び、道に沿って動き出し（IdoKyori 2 より動いたら）、相手の拠点の範囲に入って交戦する
			local function mukau(at: number, x: number, idochu: boolean, naka: boolean, kosen: boolean)
				kansoku(state, at, {
					kireta = true,
					bamen = "Seiatsu",
					position = { x = x, z = 0 },
					idochu = idochu,
					kosen = kosen,
					saisetsuzoku = { riyu = "Saisetsuzoku", saki = "Aite1", naka = naka },
				})
			end
			mukau(8, 0, true, false, false)
			mukau(8.5, 1, true, false, false)
			mukau(9, 5, true, false, false)
			mukau(30, 300, false, true, true)
			-- 交戦の損耗は戦闘として1回だけ数える。待つ間（再編中断）は拠点の補充も受けない
			expect(Gundan.douki(state, id, 7)).toBe(3)
			expect(Gundan.hoju(state, id, 2)).toBe(0)
			mukau(36, 300, false, true, false)
			-- 取り返した（相手の軍の制圧では数えない）
			local other: Gun.Gun = if gun == "Mikatagun" then "Tekigun" else "Mikatagun"
			expect(Gundan.keiroTorikaeshi(state, "Aite1", other, 39)).toEqual({})
			expect(Gundan.keiroTorikaeshi(state, "Aite1", gun, 40)).toEqual({ id })
			-- 次の判断で取り返した拠点を選んで着き、安全を確かめて同じ予備兵から再開する
			kansoku(state, 41, { kireta = false, saki = "Aite1", position = { x = 300, z = 0 } })
			expect(Gundan.setSaihensaki(state, id, "Aite1", nil, 42)).toBe("SaihenChudan")
			expect(Gundan.tochaku(state, id, 42, true)).toBe("Saihen")
			expect(Gundan.saihenStep(state, id, 42, true, PARAMS)).toEqual({ butai = id, amount = 5, created = false })
			expect(record.owari).toBe("Saikai")
			expect(record.saisetsuzoku).toEqual({
				riyu = nil,
				naka = false,
				sentakuAt = 8,
				kaisu = 1,
				saki = "Aite1",
				ichi = { x = 0, z = 0 },
				idoAt = 9,
				tochakuAt = 30,
				torikaeshiAt = 40,
				torikaeshiKaisu = 1,
				torikaeshiNaka = true,
				taikyakuAt = nil,
				taikyakuKaisu = 0,
				taikyakuSaki = nil,
				taikyakuTochakuAt = nil,
				ofuku = 0,
				erabinaoshi = 0,
			})
			-- 待つ間の交戦は再接続の戦いも数える
			expect(record.kosenKaisu).toBe(1)
			expect(record.kosenByo).toBe(6)
			-- 会計は、待つ間に増えず、交戦の 3 を損耗にし、再開の最初の 5 だけが予備兵から移る
			expect(record.kaikeiMae).toEqual({ genzaihei = 10, yobihei = 50, sonmo = 30 })
			expect(record.kaikeiAto).toEqual({ genzaihei = 12, yobihei = 45, sonmo = 33 })
			expect(record.mondai).toEqual({})
			expect(gundan.yobihei).toBe(45)
			expect(Gundan.saisetsuzokuMatome(state)).toEqual({
				kiroku = 1,
				saisetsuzoku = 1,
				taikyaku = 0,
				torikaeshi = 1,
				naka = 1,
				saikai = 1,
				ofuku = 0,
				erabinaoshi = 0,
				saisetsudan = 0,
				mondai = 0,
			})
			expectKensaOk(state)
		end
	)

	test(
		`{gun}: 制圧の後の再接続。戦力不足で下がって待ち、守備が減ったらまた再接続を選ぶ（往復に数える）。同じ判断のまま先を替えたら`
			.. "選び直しに数え、前の再接続の拠点を取っても取り返したことにしない",
		function()
			local state = saihenState(2)
			expect(Gundan.mitooshi(state, id, KORITSU, 6, PARAMS)).toBe("Koritsu")
			expect(Gundan.setSaihensaki(state, id, nil, "NoRoute", 7)).toBe("SaihenChudan")
			local record = Gundan.keiroOpenOf(state, id) :: Gundan.KeiroKiroku
			local function handan(at: number, riyu: string?, saki: string?, naka: boolean?)
				kansoku(state, at, {
					kireta = true,
					bamen = "Seiatsu",
					position = { x = 0, z = 0 },
					saisetsuzoku = if riyu then { riyu = riyu, saki = saki, naka = naka } else nil,
				})
			end
			handan(7, "Kikan", "Jibun1", false)
			handan(8, "Kikan", "Jibun1", false)
			handan(20, "Senryoku", "Jibun1", true)
			handan(30, "Saisetsuzoku", "Aite1", false)
			handan(32, "Saisetsuzoku", "Aite2", false)
			handan(34, "Senryoku", "Jibun1", true)
			handan(36, nil)
			local kiroku = record.saisetsuzoku :: Gundan.SaisetsuzokuKiroku
			expect(kiroku.taikyakuAt).toBe(7)
			expect(kiroku.taikyakuKaisu).toBe(2)
			expect(kiroku.taikyakuSaki).toBe("Jibun1")
			expect(kiroku.taikyakuTochakuAt).toBe(20)
			expect(kiroku.sentakuAt).toBe(30)
			expect(kiroku.kaisu).toBe(1)
			expect(kiroku.saki).toBe("Aite2")
			expect(kiroku.ofuku).toBe(1)
			expect(kiroku.erabinaoshi).toBe(1)
			expect(kiroku.riyu).toBe(nil)
			-- 先を替えた後に、前の再接続の拠点を取っても数えない
			expect(Gundan.keiroTorikaeshi(state, "Aite1", gun, 40)).toEqual({})
			expect(kiroku.torikaeshiKaisu).toBe(0)
			-- 下がっている間も兵は移さない（会計の問題なし）
			expect(record.mondai).toEqual({})
			expect(record.kaikeiAto).toEqual(record.kaikeiMae)
			Gundan.keiroUchikiri(state, 50)
			expect(Gundan.saisetsuzokuMatome(state)).toEqual({
				kiroku = 1,
				saisetsuzoku = 1,
				taikyaku = 2,
				torikaeshi = 0,
				naka = 0,
				saikai = 0,
				ofuku = 1,
				erabinaoshi = 1,
				saisetsudan = 0,
				mondai = 0,
			})
			expectKensaOk(state)
		end
	)
end

-- 伊賀第1ステージの仮版の拠点とつながりを、合流先の判断（Hoshin）に渡す形にする。位置と道のりは配置図
-- （docs/map/iga-1.md の仮版。Hoshin.spec.luau の iga1 と同じ値）
local function iga1World(): ({ Hoshin.Kyoten }, { Hoshin.Tsunagari })
	local ichi: { [string]: { x: number, z: number } } = {
		IgaHonjin = { x = 0, z = 520 },
		Monzen = { x = 0, z = 300 },
		Chikurin = { x = -300, z = 80 },
		Kawabe = { x = 300, z = 60 },
		Fumoto = { x = 0, z = -200 },
		Gakeshita = { x = -280, z = -330 },
		Kawakami = { x = 280, z = -330 },
		FumaHonjin = { x = 0, z = -540 },
	}
	local haichi = Haichi.get("Iga1") :: Haichi.Haichi
	local kyotenList: { Hoshin.Kyoten } = {}
	for _, item in haichi.kyoten do
		local at = ichi[item.id]
		table.insert(kyotenList, {
			id = item.id,
			gun = item.gun,
			x = at.x,
			z = at.z,
			taikyuRate = 1,
			kogeki = false,
			honjin = item.honjin,
		})
	end
	local tsunagariList: { Hoshin.Tsunagari } = {}
	for _, item in haichi.tsunagari do
		table.insert(tsunagariList, { kyotenA = item.kyotenA, kyotenB = item.kyotenB })
	end
	return kyotenList, tsunagariList
end

test(
	"伊賀1・軍団の帳簿で、試験の上忍3の軍団が3つの場面（通れない道・相手の制圧・候補が全部危険）で待ち、戻した次の判断で"
		.. "選び直して着き、同じ予備兵から再開する（診断の場面と候補を外した理由を記録に渡す）",
	function()
		local id = "Mikata1"
		-- 上忍（率いる部隊があれば部隊）を拠点の中に置いた、合流の判断の入力
		local function inputAt(
			kyotenList: { Hoshin.Kyoten },
			kyotenId: string,
			previous: Hoshin.JoninDecision?
		): Hoshin.Jonin
			local at: Hoshin.Kyoten? = nil
			for _, item in kyotenList do
				if item.id == kyotenId then
					at = item
				end
			end
			local center = at :: Hoshin.Kyoten
			return {
				id = id,
				gun = "Mikatagun",
				position = { x = center.x, z = center.z },
				kyoten = kyotenId,
				mokutekiKyoten = nil,
				atKyoten = true,
				previous = previous,
			}
		end
		-- 診断を観測として渡す（GundanService の observeKeiro と同じ形）
		local function observe(state: Gundan.State, now: number, shindan: Hoshin.KeiroShindan, input: Hoshin.Jonin)
			Gundan.keiroKansoku(state, id, now, {
				kireta = if shindan.bamen then true elseif shindan.decision.kind == "Kyoten" then false else nil,
				bamen = shindan.bamen,
				kouho = shindan.kouho,
				torikaeshi = shindan.torikaeshi,
				saki = shindan.decision.kyoten,
				position = input.position,
				idochu = false,
			}, PARAMS)
		end

		-- ① 通れない道・残った部隊あり。門前で 10 まで立て直したところで、伊賀の本陣と門前の間を塞ぐ
		do
			local kyotenList, tsunagariList = iga1World()
			local state = Gundan.forStage("Iga1Gundan", PARAMS) :: Gundan.State
			local gundan = getOf(state, id)
			expect(Gundan.removeButai(state, id, "Haiso")).toBe(30)
			expect(Gundan.setSaihensaki(state, id, "Monzen", nil, 0)).toBe("Kikan")
			expect(Gundan.tochaku(state, id, 0)).toBe("Saihen")
			expect(Gundan.saihenStep(state, id, 0, true, PARAMS) ~= nil).toBe(true)
			expect(Gundan.saihenStep(state, id, 5, true, PARAMS) ~= nil).toBe(true)
			for _, item in tsunagariList do
				if Haichi.pairKey(item.kyotenA, item.kyotenB) == Haichi.pairKey("IgaHonjin", "Monzen") then
					item.blocked = { Mikatagun = true }
				end
			end
			expect(Gundan.mitooshi(state, id, KORITSU, 6, PARAMS)).toBe("Koritsu")
			local input = inputAt(kyotenList, "Monzen")
			local cut = Hoshin.keiroShindan(input, kyotenList, tsunagariList, {})
			expect(cut.decision.riyu).toBe("KeiroNashi")
			expect(Gundan.setSaihensaki(state, id, nil, "NoRoute", 8)).toBe("SaihenChudan")
			observe(state, 8, cut, input)
			for _, item in tsunagariList do
				item.blocked = nil
			end
			local reopened =
				Hoshin.keiroShindan(inputAt(kyotenList, "Monzen", cut.decision), kyotenList, tsunagariList, {})
			observe(state, 20, reopened, input)
			expect(reopened.decision).toEqual({ kind = "Kyoten", kyoten = "Monzen", next = nil, riyu = "Bobi" })
			expect(Gundan.setSaihensaki(state, id, "Monzen", nil, 21)).toBe("SaihenChudan")
			observe(state, 21, reopened, input)
			-- もう門前の中にいるので歩かずに着き、安全を確かめて再開する
			expect(Gundan.tochaku(state, id, 21, true)).toBe("Saihen")
			expect(Gundan.saihenStep(state, id, 21, true, PARAMS)).toEqual({ butai = id, amount = 5, created = false })
			local record = state.kiroku.keiro[1] :: Gundan.KeiroKiroku
			expect(record.bamen).toBe("Tsukodome")
			expect(record.butai).toBe(true)
			expect(record.kouho).toEqual({
				Monzen = "Koritsu",
				Chikurin = "Koritsu",
				Kawabe = "Koritsu",
				IgaHonjin = "Tsukodome",
			})
			expect(record.owari).toBe("Saikai")
			expect(record.idoAt).toBe(nil)
			expect(gundan.heisu[id]).toBe(15)
			expect(gundan.yobihei).toBe(45)
			expectKensaOk(state)
		end

		-- ② 相手の制圧・上忍だけ。川辺で部隊を失い門前へ歩く途中で、門前を奪われる
		do
			local kyotenList, tsunagariList = iga1World()
			local state = Gundan.forStage("Iga1Gundan", PARAMS) :: Gundan.State
			local gundan = getOf(state, id)
			expect(Gundan.removeButai(state, id, "Haiso")).toBe(30)
			expect(Gundan.setSaihensaki(state, id, "Monzen", nil, 0)).toBe("Kikan")
			for _, item in kyotenList do
				if item.id == "Monzen" then
					item.gun = "Tekigun"
				end
			end
			Gundan.kanraku(state, "Monzen", "Mikatagun", {}, 5)
			expect(gundan.jotai).toBe("SaihenChudan")
			expect(gundan.chudan).toBe("Soshitsu")
			local input = inputAt(kyotenList, "Kawabe")
			local cut = Hoshin.keiroShindan(input, kyotenList, tsunagariList, {})
			expect(Gundan.setSaihensaki(state, id, nil, "NoRoute", 6)).toBe("SaihenChudan")
			observe(state, 6, cut, input)
			for _, item in kyotenList do
				if item.id == "Monzen" then
					item.gun = "Mikatagun"
				end
			end
			local reopened =
				Hoshin.keiroShindan(inputAt(kyotenList, "Kawabe", cut.decision), kyotenList, tsunagariList, {})
			expect(reopened.decision).toEqual({ kind = "Kyoten", kyoten = "Monzen", next = "Monzen", riyu = "Gouryu" })
			observe(state, 30, reopened, input)
			expect(Gundan.setSaihensaki(state, id, "Monzen", nil, 31)).toBe("SaihenChudan")
			Gundan.keiroKansoku(state, id, 31, { position = { x = 300, z = 60 }, idochu = true }, PARAMS)
			Gundan.keiroKansoku(state, id, 31.5, { position = { x = 295, z = 66 }, idochu = true }, PARAMS)
			expect(Gundan.tochaku(state, id, 64, true)).toBe("Saihen")
			expect(Gundan.saihenStep(state, id, 64, true, PARAMS)).toEqual({ butai = id, amount = 5, created = true })
			local record = state.kiroku.keiro[1] :: Gundan.KeiroKiroku
			expect(record.bamen).toBe("Seiatsu")
			expect(record.butai).toBe(false)
			expect(record.chudan).toBe("Soshitsu")
			expect(record.torikaeshi).toEqual({ "Monzen" })
			expect(record.kouho).toEqual({ Chikurin = "Koritsu", Kawabe = "Koritsu", IgaHonjin = "Seiatsu" })
			expect(Gundan.keiroJikanOf(record)).toEqual({
				machi = 24,
				handan = 1,
				ido = 0.5,
				tochaku = 33,
				saihen = 0,
				zentai = 58,
			})
			expect(record.owari).toBe("Saikai")
			expectKensaOk(state)
		end

		-- ③ 候補が全部危険・上忍だけ。川辺が攻められ、門前の近くに相手の部隊がいる間に部隊を失う
		do
			local kyotenList, tsunagariList = iga1World()
			local state = Gundan.forStage("Iga1Gundan", PARAMS) :: Gundan.State
			local tekiList: { Hoshin.Teki } = { { id = "Teki1", gun = "Tekigun", position = { x = 0, z = 250 } } }
			for _, item in kyotenList do
				if item.id == "Kawabe" then
					item.kogeki = true
				end
			end
			expect(Gundan.removeButai(state, id, "Haiso")).toBe(30)
			local input = inputAt(kyotenList, "Kawabe")
			local cut = Hoshin.keiroShindan(input, kyotenList, tsunagariList, tekiList)
			expect(cut.decision.riyu).toBe("Kiken")
			expect(Gundan.setSaihensaki(state, id, nil, "Kiken", 1)).toBe("KikanFuno")
			observe(state, 1, cut, input)
			for _, item in kyotenList do
				item.kogeki = false
			end
			local reopened =
				Hoshin.keiroShindan(inputAt(kyotenList, "Kawabe", cut.decision), kyotenList, tsunagariList, {})
			observe(state, 12, reopened, input)
			expect(Gundan.setSaihensaki(state, id, reopened.decision.kyoten, nil, 13)).toBe("Kikan")
			expect(Gundan.tochaku(state, id, 46)).toBe("Saihen")
			expect(Gundan.saihenStep(state, id, 46, true, PARAMS) ~= nil).toBe(true)
			local record = state.kiroku.keiro[1] :: Gundan.KeiroKiroku
			expect(record.jotai).toBe("KikanFuno")
			expect(record.riyu).toBe("Kiken")
			expect(record.bamen).toBe("Kiken")
			expect(record.kouho).toEqual({
				Monzen = "Kiken",
				Kawabe = "Kiken",
				Chikurin = "KikenKeiyu",
				IgaHonjin = "KikenKeiyu",
			})
			expect(record.owari).toBe("Saikai")
			expect(Gundan.keiroMatome(state)).toEqual({
				{
					bamen = "Kiken",
					butai = false,
					kaisu = 1,
					saikai = 1,
					kenzai = 0,
					totsugeki = 0,
					gekiha = 0,
					uchikiri = 0,
					keizoku = 0,
				},
			})
			expectKensaOk(state)
		end
	end
)

test(
	"伊賀1・軍団の帳簿で、制圧の後の再接続（両軍）: 相手の制圧で待つ部隊が取り返しに向かい、取り返した後に今の選び方で選んだ先へ"
		.. "着いて同じ予備兵から再開する。戦力不足の間は下がって待ち、待つ間は兵を移さない",
	function()
		-- Config.luau の値を調整しても変わらないよう、合流先と再接続の判断の値も決めておく
		local hoshinParams: Hoshin.Params = {
			Interval = 2,
			GeigekiDistance = 100,
			KyuenRate = 0.8,
			SaisetsuzokuRate = 1,
			AnzenDistance = 90,
			RidatsuTime = 6,
			TettaiGun = { Tekigun = true },
		}
		for _, case in
			{
				-- 味方軍: 試験の上忍3（Mikata1）が川辺で 10 まで立て直したところで門前を奪われ、川辺が孤立する
				{
					gundan = "Mikata1",
					gun = "Mikatagun" :: Gun.Gun,
					saki = "Kawabe",
					ubau = { "Monzen" },
					aite = "Monzen",
					next = "Monzen",
				},
				-- 敵軍: 川辺を取った試験の上忍1（Teki1）が川辺で 10 まで立て直したところで峠のふもとと川上を奪い返され、川辺が孤立する。
				-- 峠のふもとを取り返した後の再編先は、今の選び方で本陣から一番近い峠のふもと（ここでは中心の距離で測る）
				{
					gundan = "Teki1",
					gun = "Tekigun" :: Gun.Gun,
					saki = "Kawabe",
					ubau = { "Fumoto", "Kawakami" },
					aite = "Fumoto",
					next = "Fumoto",
				},
			}
		do
			local kyotenList, tsunagariList = iga1World()
			local state = Gundan.forStage("Iga1Gundan", PARAMS) :: Gundan.State
			local id = case.gundan
			local gundan = getOf(state, id)
			local opponent: Gun.Gun = if case.gun == "Mikatagun" then "Tekigun" else "Mikatagun"
			local byId: { [string]: Hoshin.Kyoten } = {}
			for _, item in kyotenList do
				byId[item.id] = item
			end
			local function seiatsu(kyotenId: string, gun: Gun.Gun, now: number)
				local previous = byId[kyotenId].gun :: Gun.Gun
				byId[kyotenId].gun = gun
				Gundan.kanraku(state, kyotenId, previous, {}, now)
				Gundan.keiroTorikaeshi(state, kyotenId, gun, now)
			end
			if case.gun == "Tekigun" then
				seiatsu("Kawabe", "Tekigun", 0)
			end
			-- 川辺で部隊を失い、川辺で 10 まで立て直す
			expect(Gundan.removeButai(state, id, "Haiso")).toBe(30)
			expect(Gundan.setSaihensaki(state, id, case.saki, nil, 0)).toBe("Kikan")
			expect(Gundan.tochaku(state, id, 0)).toBe("Saihen")
			expect(Gundan.saihenStep(state, id, 0, true, PARAMS) ~= nil).toBe(true)
			expect(Gundan.saihenStep(state, id, 5, true, PARAMS) ~= nil).toBe(true)
			for _, kyotenId in case.ubau do
				seiatsu(kyotenId, opponent, 6)
			end
			-- 切れた後の総兵力（陥落した拠点の守備の軍団の予備兵は、陥落の損耗でもう減っている）
			local before = Gundan.soheiryokuOf(state, case.gun)
			-- 川辺が孤立して再編中断し、向かえる先が無いので待つ
			expect(Gundan.mitooshi(state, id, KORITSU, 6, PARAMS)).toBe("Koritsu")
			local center = byId[case.saki]
			local walker: Hoshin.Jonin = {
				id = id,
				gun = case.gun,
				position = { x = center.x, z = center.z },
				kyoten = case.saki,
				mokutekiKyoten = nil,
				atKyoten = true,
			}
			local previous: Hoshin.Decision? = nil
			-- 1回の判断（HoshinService の applyGouryu と GundanService の stepChudanButai・observeKeiro と同じ流れ）
			local function step(now: number): Hoshin.SeiatsuSaisetsuzoku
				local handan = Hoshin.decideSeiatsuSaisetsuzoku(
					walker,
					gundan.heisu[id],
					previous,
					kyotenList,
					tsunagariList,
					{},
					hoshinParams
				)
				previous = handan.saisetsuzoku
				local decision = handan.shindan.decision
				local target = if decision.kind == "Kyoten" then decision.kyoten else nil
				Gundan.setSaihensaki(state, id, target, if target then nil else "NoRoute", now)
				local saisetsuzoku = handan.saisetsuzoku
				local naka = saisetsuzoku ~= nil and saisetsuzoku.kyoten == walker.kyoten and walker.atKyoten
				Gundan.keiroKansoku(state, id, now, {
					kireta = if handan.shindan.bamen then true elseif target then false else nil,
					bamen = handan.shindan.bamen,
					kouho = handan.shindan.kouho,
					torikaeshi = handan.shindan.torikaeshi,
					saki = target,
					position = walker.position,
					idochu = walker.mokutekiKyoten ~= nil,
					saisetsuzoku = if saisetsuzoku and saisetsuzoku.riyu
						then { riyu = saisetsuzoku.riyu, saki = saisetsuzoku.kyoten, naka = naka }
						else nil,
				}, PARAMS)
				return handan
			end
			-- 取り返す拠点の守備が多い間は、川辺で待つ（戦力不足。敵軍は峠のふもとも川上も多い）
			for _, kyotenId in case.ubau do
				byId[kyotenId].shubiHeisu = 20
			end
			local weak = step(8)
			expect(weak.shindan.bamen).toBe("Seiatsu")
			expect(weak.saisetsuzoku and weak.saisetsuzoku.riyu).toBe("Senryoku")
			expect(gundan.jotai).toBe("SaihenChudan")
			expect(gundan.saihensaki).toBe(nil)
			-- 守備が減ったら取り返しに向かう（往復 1）
			byId[case.aite].shubiHeisu = 0
			local go = step(10)
			expect(go.saisetsuzoku).toEqual({
				kind = "Kyoten",
				kyoten = case.aite,
				next = case.aite,
				riyu = "Saisetsuzoku",
			})
			-- 道の途中（川辺から動き出した）
			walker.atKyoten = false
			walker.mokutekiKyoten = case.aite
			walker.position = {
				x = center.x + (byId[case.aite].x - center.x) * 0.1,
				z = center.z + (byId[case.aite].z - center.z) * 0.1,
			}
			local onTheWay = step(12)
			expect(onTheWay.saisetsuzoku and onTheWay.saisetsuzoku.kyoten).toBe(case.aite)
			-- 着いて攻める（中にいる拠点から出られる決まりで通り抜けず、待つのまま）
			local aite = byId[case.aite]
			walker.kyoten = case.aite
			walker.mokutekiKyoten = nil
			walker.atKyoten = true
			walker.position = { x = aite.x, z = aite.z }
			byId[case.aite].shubiHeisu = 30
			local attacking = step(45)
			expect(attacking.shindan.decision.kind).toBe("Stay")
			expect(attacking.saisetsuzoku and attacking.saisetsuzoku.next).toBe(nil)
			-- 攻めている間の損耗は戦闘として数え、補充は受けない
			expect(Gundan.douki(state, id, 6)).toBe(4)
			expect(Gundan.hoju(state, id, 2)).toBe(0)
			-- 取り返した
			byId[case.aite].shubiHeisu = 0
			seiatsu(case.aite, case.gun, 60)
			local record = state.kiroku.keiro[1] :: Gundan.KeiroKiroku
			local kiroku = record.saisetsuzoku :: Gundan.SaisetsuzokuKiroku
			expect(kiroku.torikaeshiAt).toBe(60)
			expect(kiroku.torikaeshiNaka).toBe(true)
			-- 次の判断で、今の選び方の再編先へ向かう（再接続はやめる）
			local back = step(61)
			expect(back.saisetsuzoku).toBe(nil)
			expect(back.shindan.decision.kyoten).toBe(case.next)
			expect(gundan.saihensaki).toBe(case.next)
			-- 着いて安全を確かめ、同じ予備兵から再開する
			expect(Gundan.tochaku(state, id, 90, true)).toBe("Saihen")
			expect(Gundan.saihenStep(state, id, 90, true, PARAMS)).toEqual({ butai = id, amount = 5, created = false })
			expect(record.owari).toBe("Saikai")
			expect(record.bamen).toBe("Seiatsu")
			expect(kiroku.taikyakuKaisu).toBe(1)
			expect(kiroku.taikyakuTochakuAt).toBe(8)
			expect(kiroku.kaisu).toBe(1)
			expect(kiroku.sentakuAt).toBe(10)
			expect(kiroku.idoAt).toBe(12)
			expect(kiroku.tochakuAt).toBe(45)
			expect(kiroku.ofuku).toBe(1)
			expect(kiroku.erabinaoshi).toBe(0)
			expect(record.mondai).toEqual({})
			-- 総兵力は損耗（攻めた 4）でだけ減り、予備兵は再開の 5 だけ減る
			expect(Gundan.soheiryokuOf(state, case.gun)).toBe(before - 4)
			expect(gundan.yobihei).toBe(45)
			expect(Gundan.genzaiheiOf(gundan)).toBe(11)
			expectKensaOk(state)
		end
	end
)
