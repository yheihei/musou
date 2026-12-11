--!strict
local Config = require("./Config")
local Hikei = require("./Hikei")
local Jukurendo = require("./Jukurendo")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 武勇・知略・堅牢の3つの系統。武勇は3枚、知略は2枚、堅牢は4枚
local PARAMS: Config.JukurendoSection = {
	Keito = {
		Buyu = {
			Hikei = {
				{ Id = "Kishinka", Jukurendo = 0 },
				{ Id = "Daikatsu", Jukurendo = 50 },
				{ Id = "Chohatsu", Jukurendo = 150 },
			},
			Rate = 0.1,
			Max = 30,
		},
		Chiryaku = {
			Hikei = {
				{ Id = "Rakuseki", Jukurendo = 0 },
				{ Id = "Daikakei", Jukurendo = 50 },
			},
			Rate = 10,
			Max = 30,
		},
		Kenro = {
			Hikei = {
				{ Id = "Fukuhei", Jukurendo = 0 },
				{ Id = "Hyoroko", Jukurendo = 50 },
				{ Id = "Zengunhokyu", Jukurendo = 100 },
				{ Id = "Bakuhawana", Jukurendo = 150 },
			},
			Rate = 1,
			Max = 30,
		},
	},
}

local function dataOf(jukurendo: { [string]: number }, hikei: { string }, m1Checked: boolean?): Jukurendo.Data
	return { version = Jukurendo.VERSION, jukurendo = jukurendo, hikei = hikei, m1Checked = m1Checked == true }
end

local function counts(gekihasu: number, seiatsusu: number, kyuensu: number): Jukurendo.Counts
	return { gekihasu = gekihasu, seiatsusu = seiatsusu, kyuensu = kyuensu }
end

test("秘計の系統と覚える熟練度を引き、どの系統にも無い秘計は nil", function()
	local keito, threshold = Jukurendo.keitoOf("Daikatsu", PARAMS)
	expect(keito).toBe("Buyu")
	expect(threshold).toBe(50)
	keito, threshold = Jukurendo.keitoOf("Fukuhei", PARAMS)
	expect(keito).toBe("Kenro")
	expect(threshold).toBe(0)
	keito, threshold = Jukurendo.keitoOf("Musou", PARAMS)
	expect(keito).toBe(nil)
	expect(threshold).toBe(nil)
end)

test(
	"熟練度が覚える値に達した秘計を覚え、覚えた秘計は設計の表の順に並べる",
	function()
		local data = dataOf({ Buyu = 50, Kenro = 149 }, {})
		expect(Jukurendo.learned(data, PARAMS)).toEqual({
			"Fukuhei",
			"Rakuseki",
			"Hyoroko",
			"Kishinka",
			"Daikatsu",
			"Zengunhokyu",
		})
		local all = dataOf({ Buyu = 150, Chiryaku = 50, Kenro = 150 }, {})
		expect(Jukurendo.learned(all, PARAMS)).toEqual(Hikei.selectable())
	end
)

test(
	"次に覚える秘計は、系統の中で覚える順に見て、まだ覚えていない最初の秘計",
	function()
		local data = dataOf({ Buyu = 45 }, {})
		local nextId, threshold = Jukurendo.nextOf(data, "Buyu", PARAMS)
		expect(nextId).toBe("Daikatsu")
		expect(threshold).toBe(50)
		-- 記録で覚えた秘計は飛ばす
		nextId, threshold = Jukurendo.nextOf(dataOf({ Buyu = 45 }, { "Daikatsu" }), "Buyu", PARAMS)
		expect(nextId).toBe("Chohatsu")
		expect(threshold).toBe(150)
		-- すべて覚えていれば nil
		nextId, threshold = Jukurendo.nextOf(dataOf({ Chiryaku = 80 }, {}), "Chiryaku", PARAMS)
		expect(nextId).toBe(nil)
		expect(threshold).toBe(nil)
		nextId = Jukurendo.nextOf(data, "Nowhere", PARAMS)
		expect(nextId).toBe(nil)
	end
)

test(
	"決着したときに足す熟練度は、戦い方の数に Rate を掛けて切り捨て、Max までにする",
	function()
		expect(Jukurendo.gainOf(counts(129, 1, 7), PARAMS)).toEqual({ Buyu = 12, Chiryaku = 10, Kenro = 7 })
		expect(Jukurendo.gainOf(counts(9, 0, 0), PARAMS)).toEqual({ Buyu = 0, Chiryaku = 0, Kenro = 0 })
		expect(Jukurendo.gainOf(counts(5000, 4, 31), PARAMS)).toEqual({ Buyu = 30, Chiryaku = 30, Kenro = 30 })
		expect(Jukurendo.gainOf(counts(300, 3, 30), PARAMS)).toEqual({ Buyu = 30, Chiryaku = 30, Kenro = 30 })
	end
)

test("戦い方の数が負か数でないか無限大のときは、0 か上限にする", function()
	expect(Jukurendo.gainOf(counts(-100, -1, 0 / 0), PARAMS)).toEqual({ Buyu = 0, Chiryaku = 0, Kenro = 0 })
	expect(Jukurendo.gainOf(counts(math.huge, 0, 0), PARAMS)).toEqual({ Buyu = 30, Chiryaku = 0, Kenro = 0 })
end)

test(
	"変更は熟練度を足し、覚えた秘計を加え、熟練度で覚えた秘計も記録に加える。引数は書き換えない",
	function()
		local data = dataOf({ Buyu = 40 }, { "Fukuhei", "Kishinka", "Rakuseki" })
		local next = Jukurendo.apply(data, { jukurendo = { Buyu = 12, Kenro = 3 } }, PARAMS)
		expect(next.jukurendo).toEqual({ Buyu = 52, Kenro = 3 })
		expect(next.hikei).toEqual({ "Daikatsu", "Fukuhei", "Kishinka", "Rakuseki" })
		expect(next.m1Checked).toBe(false)
		expect(data).toEqual(dataOf({ Buyu = 40 }, { "Fukuhei", "Kishinka", "Rakuseki" }))
		local learned = Jukurendo.apply(next, { hikei = { "Hyoroko" } }, PARAMS)
		expect(learned.hikei).toEqual({ "Daikatsu", "Fukuhei", "Hyoroko", "Kishinka", "Rakuseki" })
	end
)

test(
	"1 未満と端数の熟練度は捨て、覚えた秘計を重ねても、確かめ済みを重ねても変わらない",
	function()
		local data = dataOf({ Buyu = 10 }, { "Fukuhei", "Kishinka", "Rakuseki" }, true)
		expect(Jukurendo.apply(data, { jukurendo = { Buyu = 0 } }, PARAMS)).toBe(data)
		expect(Jukurendo.apply(data, { jukurendo = { Buyu = -5 } }, PARAMS)).toBe(data)
		expect(Jukurendo.apply(data, { jukurendo = { Buyu = 0 / 0 } }, PARAMS)).toBe(data)
		expect(Jukurendo.apply(data, { jukurendo = { Buyu = math.huge } }, PARAMS)).toBe(data)
		expect(Jukurendo.apply(data, { hikei = { "Kishinka" } }, PARAMS)).toBe(data)
		expect(Jukurendo.apply(data, { m1Checked = true }, PARAMS)).toBe(data)
		expect(Jukurendo.apply(data, { jukurendo = { Buyu = 2.7 } }, PARAMS).jukurendo.Buyu).toBe(12)
	end
)

test("DataStore から読んだ値が表でなければ新規として扱う", function()
	expect(Jukurendo.normalize(nil)).toBe(nil)
	expect(Jukurendo.normalize("Buyu")).toBe(nil)
	expect(Jukurendo.normalize(3)).toBe(nil)
end)

test(
	"読んだ値の欠けた項目と形の違う項目は空にし、文字列でない秘計とキーが文字列でない熟練度は捨てる",
	function()
		local data = Jukurendo.normalize({
			jukurendo = { Buyu = 12.7, Chiryaku = -3, Kenro = "x", [2] = 5 },
			hikei = { "Kishinka", 4, "Daikatsu", "Kishinka" },
			m1Checked = "yes",
		}) :: Jukurendo.Data
		expect(data).toEqual({
			version = Jukurendo.VERSION,
			jukurendo = { Buyu = 12, Chiryaku = 0, Kenro = 0 },
			hikei = { "Daikatsu", "Kishinka" },
			m1Checked = false,
		})
		expect(Jukurendo.normalize({}) :: Jukurendo.Data).toEqual(Jukurendo.new())
	end
)

test("届いた JukurendoState を読み、形が違えば nil", function()
	local state =
		Jukurendo.normalizeState({ loaded = true, data = dataOf({ Buyu = 3 }, { "Kishinka" }) }) :: Jukurendo.State
	expect(state.loaded).toBe(true)
	expect(state.unsaved).toBe(false)
	expect(state.data.jukurendo).toEqual({ Buyu = 3 })
	local notLoaded = Jukurendo.normalizeState({ loaded = "yes", unsaved = true, data = {} }) :: Jukurendo.State
	expect(notLoaded.loaded).toBe(false)
	expect(notLoaded.unsaved).toBe(true)
	expect(Jukurendo.normalizeState(nil)).toBe(nil)
	expect(Jukurendo.normalizeState({ loaded = true })).toBe(nil)
end)
