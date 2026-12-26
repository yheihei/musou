--!strict
local Dankai = require("./Dankai")
local OiteMugen = require("./OiteMugen")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 名の無い枠 4 つ（Ichi は 1 度だけ）から、常に 3 体を出しておく表
local TEIGI: Dankai.OiteMugen = {
	kyoten = "A",
	hajime = "Dan",
	mumei = { "Ichi", "Ni", "San", "Yon" },
	namae = {},
	doji = 3,
	akiByo = 5,
	ichidoKiri = { "Ichi" },
	kyotenList = { "A", "B", "C" },
}

local function wakuOf(id: string): OiteMugen.Waku
	return { butai = id, jonin = "Sho" .. id, honnin = "Sho" .. id, gun = "Tekigun", namae = false }
end

local HYO: OiteMugen.WakuHyo = { mumei = { wakuOf("Ichi"), wakuOf("Ni"), wakuOf("San"), wakuOf("Yon") }, namae = {} }

local function jokyoOf(waku: { [string]: OiteMugen.WakuJotai }, sentoChu: boolean?): OiteMugen.Jokyo
	return { sentoChu = sentoChu ~= false, kyotenAri = true, kirikae = false, waku = waku, ikiteru = {} }
end

-- 1 刻み（0.5 秒）進め、出す枠があれば出したことにして、その部隊 ID を返す
local function kizamu(state: OiteMugen.State, waku: { [string]: OiteMugen.WakuJotai }): string?
	local handan = OiteMugen.susumu(TEIGI, HYO, state, 0.5, jokyoOf(waku))
	local dasu = if handan then handan.dasu else nil
	if not dasu then
		return nil
	end
	waku[dasu.butai] = "Deteiru"
	OiteMugen.dashita(HYO, state, dasu)
	return dasu.butai
end

test("始まったら決めた数まで続けて出し、先に出ている枠も数に入れる", function()
	local state = OiteMugen.new()
	local waku: { [string]: OiteMugen.WakuJotai } = { Ichi = "Deteiru", Ni = "Machi", San = "Machi", Yon = "Machi" }
	expect(kizamu(state, waku)).toBe(nil)
	OiteMugen.hajimeru(state)
	expect(kizamu(state, waku)).toBe("Ni")
	expect(kizamu(state, waku)).toBe("San")
	expect(kizamu(state, waku)).toBe(nil)
	-- 戦闘のフェーズの外では数えない
	expect(OiteMugen.susumu(TEIGI, HYO, state, 100, jokyoOf({}, false))).toBe(nil)
end)

test("空いたら決めた秒の後に次を出し、1 度だけの枠は 2 度出さない", function()
	local state = OiteMugen.new()
	OiteMugen.hajimeru(state)
	local waku: { [string]: OiteMugen.WakuJotai } = { Ichi = "Deteiru", Ni = "Deteiru", San = "Deteiru", Yon = "Aki" }
	expect(kizamu(state, waku)).toBe(nil)
	waku.Ichi = "Aki"
	-- 空きに気づいた刻みから 5 秒（10 刻み）
	for _ = 1, 10 do
		expect(kizamu(state, waku)).toBe(nil)
	end
	expect(kizamu(state, waku)).toBe("Yon")
	-- 残りの枠が 1 度だけの枠しか無ければ出さない
	waku.Ni = "Katazuke"
	for _ = 1, 20 do
		expect(kizamu(state, waku)).toBe(nil)
	end
	waku.Ni = "Aki"
	expect(kizamu(state, waku)).toBe("Ni")
end)

test("終わりの段が済んだら、空いても出さない", function()
	local state = OiteMugen.new()
	OiteMugen.hajimeru(state)
	OiteMugen.owaru(state)
	expect(kizamu(state, { Ni = "Machi", San = "Machi" })).toBe(nil)
end)

test("出す拠点は並びの順に回し、枠の軍の物でない拠点は飛ばす", function()
	local state = OiteMugen.new()
	local function jibun(id: string): boolean
		return id ~= "B"
	end
	expect(OiteMugen.kyotenOf(TEIGI, state, jibun)).toBe("A")
	OiteMugen.tsugiKyoten(TEIGI, state, "A")
	expect(OiteMugen.kyotenOf(TEIGI, state, jibun)).toBe("C")
	OiteMugen.tsugiKyoten(TEIGI, state, "C")
	expect(OiteMugen.kyotenOf(TEIGI, state, jibun)).toBe("A")
	expect(OiteMugen.kyotenOf(TEIGI, state, function()
		return false
	end)).toBe(nil)
	local dareNoDemo = table.clone(TEIGI)
	dareNoDemo.dareNoKyotenDemo = true
	OiteMugen.tsugiKyoten(TEIGI, state, "A")
	expect(OiteMugen.kyotenOf(dareNoDemo, state, jibun)).toBe("B")
end)

test(
	"狙う将は 1 人に 1 体ずつ付き、余りには付けず、狙えない将は飛ばして付け直す",
	function()
		local taoreta: { [string]: boolean } = {}
		local function neraeru(id: string): boolean
			return not taoreta[id]
		end
		local nerai = { "Ganzi", "Uka", "Oto" }
		local hajime = OiteMugen.neraiWariate({ "a", "b", "c", "d" }, {}, nerai, neraeru)
		expect(hajime).toEqual({ a = "Ganzi", b = "Uka", c = "Oto" })
		taoreta.Uka = true
		expect(OiteMugen.neraiWariate({ "a", "b", "c" }, hajime, nerai, neraeru)).toEqual({ a = "Ganzi", c = "Oto" })
		-- 追手 a が倒れて d が出たら、空いた将に d が付く（残っている割り当ては動かさない）
		expect(OiteMugen.neraiWariate({ "c", "d" }, hajime, nerai, neraeru)).toEqual({ c = "Oto", d = "Ganzi" })
	end
)
