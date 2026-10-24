--!strict
local Config = require("./Config")
local Hikei = require("./Hikei")
local Shikake = require("./Shikake")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function sourceOf(path: string): string
	local source = testkit.readFile(path)
	if not source then
		error(`{path} が読めない`)
	end
	return source :: string
end

local function countOf(source: string, needle: string): number
	local count = 0
	local start = 1
	while true do
		local first, last = string.find(source, needle, start, true)
		if not first then
			return count
		end
		count += 1
		start = (last :: number) + 1
	end
end

local function namesOf(state: Shikake.State): { string }
	local names: { string } = {}
	for name in state.entries do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

local TIME = Config.Minimap.ShikakeKyochoTime
local SCALE = Config.Minimap.ShikakeKyochoScale

test(
	"×は味方軍の伏兵と爆破罠だけ帳簿に入れ、敵軍の伏兵と罠の位置は入れない（クライアントへ出さない）",
	function()
		local state = Shikake.newState()
		expect(Shikake.miseru("Mikatagun")).toBe(true)
		expect(Shikake.miseru("Tekigun")).toBe(false)
		local fukuhei = Shikake.oku(state, "Fukuhei", "Fukuhei1", "Mikatagun", 10, -20, 0)
		expect(fukuhei ~= nil).toBe(true)
		expect((fukuhei :: Shikake.Entry).name).toBe("Fukuhei_Fukuhei1")
		expect(Shikake.oku(state, "Bakuhawana", "Nishi", "Mikatagun", -220, 60, 0) ~= nil).toBe(true)
		expect(Shikake.oku(state, "Fukuhei", "Fukuhei2", "Tekigun", 0, -280, 0)).toBe(nil)
		expect(Shikake.oku(state, "Bakuhawana", "Higashi", "Tekigun", 220, -60, 0)).toBe(nil)
		expect(namesOf(state)).toEqual({ "Bakuhawana_Nishi", "Fukuhei_Fukuhei1" })
		-- 敵軍の仕掛けは外しても記録に残らない（帳簿に無い）
		expect(Shikake.hazusu(state, "Fukuhei", "Fukuhei2", "Kishu", 5)).toBe(nil)
		expect(#state.kiroku).toBe(0)
	end
)

test(
	"伏兵は期限が無く（Config.luau の Hikei 節の Duration に無い）、待っている時間では×が消えない",
	function()
		expect(Config.Hikei.Duration.Fukuhei).toBe(nil)
		expect(Hikei.durationOf("Fukuhei")).toBe(math.huge)
		-- 墨帯の短い説明と選択画面の説明に秒数を出さない
		expect(string.find(Hikei.describe("Fukuhei"), "秒", 1, true)).toBe(nil)
		expect(string.find(Hikei.tanbunOf("Fukuhei"), "秒", 1, true)).toBe(nil)
		local state = Shikake.newState()
		Shikake.oku(state, "Fukuhei", "Fukuhei1", "Mikatagun", 0, 0, 0)
		-- 前の期限の 120 秒を大きく過ぎても、強調の終わりの確かめでは外れない
		expect(Shikake.kyochoOwari(state, 1000)).toEqual({})
		expect(namesOf(state)).toEqual({ "Fukuhei_Fukuhei1" })
	end
)

test("伏兵の×は奇襲と撤去で強調せずに消え、2回目は何もしない", function()
	local state = Shikake.newState()
	Shikake.oku(state, "Fukuhei", "Fukuhei1", "Mikatagun", 0, 0, 10)
	Shikake.oku(state, "Fukuhei", "Fukuhei2", "Mikatagun", 50, 0, 20)
	local kishu = Shikake.hazusu(state, "Fukuhei", "Fukuhei1", "Kishu", 150)
	expect(kishu ~= nil and kishu.kyochoAt == nil).toBe(true)
	expect(Shikake.hazusu(state, "Fukuhei", "Fukuhei1", "Tekkyo", 151)).toBe(nil)
	expect(Shikake.hazusu(state, "Fukuhei", "Fukuhei2", "Tekkyo", 30) ~= nil).toBe(true)
	expect(namesOf(state)).toEqual({})
	expect(state.kiroku).toEqual({
		{
			name = "Fukuhei_Fukuhei1",
			hikei = "Fukuhei",
			target = "Fukuhei1",
			riyu = "Kishu",
			kyocho = false,
			byo = 140,
		},
		{
			name = "Fukuhei_Fukuhei2",
			hikei = "Fukuhei",
			target = "Fukuhei2",
			riyu = "Tekkyo",
			kyocho = false,
			byo = 10,
		},
	})
end)

test(
	"爆破罠の×は爆発で1回だけ強調し、撤去では打ち切らず、強調の秒数の後に消える",
	function()
		local state = Shikake.newState()
		Shikake.oku(state, "Bakuhawana", "Nishi", "Mikatagun", -220, 60, 0)
		local entry = Shikake.hazusu(state, "Bakuhawana", "Nishi", "Bakuhatsu", 30)
		expect(entry ~= nil and entry.kyochoAt == 30).toBe(true)
		-- 爆発した同じ瞬間の効果の終わり（撤去）と、2回目の爆発では何もしない
		expect(Shikake.hazusu(state, "Bakuhawana", "Nishi", "Tekkyo", 30)).toBe(nil)
		expect(Shikake.hazusu(state, "Bakuhawana", "Nishi", "Bakuhatsu", 30.1)).toBe(nil)
		expect(Shikake.kyochoOwari(state, 30 + TIME - 0.01)).toEqual({})
		expect(namesOf(state)).toEqual({ "Bakuhawana_Nishi" })
		local owari = Shikake.kyochoOwari(state, 30 + TIME + 0.01)
		expect(#owari).toBe(1)
		expect(owari[1].name).toBe("Bakuhawana_Nishi")
		expect(namesOf(state)).toEqual({})
		expect(state.kiroku).toEqual({
			{
				name = "Bakuhawana_Nishi",
				hikei = "Bakuhawana",
				target = "Nishi",
				riyu = "Bakuhatsu",
				kyocho = true,
				byo = 30,
			},
		})
	end
)

test("爆発せずに制圧されて外した爆破罠の×は強調しない", function()
	local state = Shikake.newState()
	Shikake.oku(state, "Bakuhawana", "Nishi", "Mikatagun", -220, 60, 0)
	local entry = Shikake.hazusu(state, "Bakuhawana", "Nishi", "Tekkyo", 12)
	expect(entry ~= nil and entry.kyochoAt == nil).toBe(true)
	expect(namesOf(state)).toEqual({})
	expect(state.kiroku[1].riyu).toBe("Tekkyo")
	expect(state.kiroku[1].kyocho).toBe(false)
end)

test(
	"戦闘の終わりでは強調している×も含めて全部消し、強調した×は記録を足し直さない",
	function()
		local state = Shikake.newState()
		Shikake.oku(state, "Fukuhei", "Fukuhei1", "Mikatagun", 0, 0, 0)
		Shikake.oku(state, "Bakuhawana", "Nishi", "Mikatagun", -220, 60, 0)
		Shikake.hazusu(state, "Bakuhawana", "Nishi", "Bakuhatsu", 40)
		local removed = Shikake.hazusuAll(state, 40.5)
		expect(#removed).toBe(2)
		expect(removed[1].name).toBe("Bakuhawana_Nishi")
		expect(removed[2].name).toBe("Fukuhei_Fukuhei1")
		expect(namesOf(state)).toEqual({})
		expect(#state.kiroku).toBe(2)
		expect(state.kiroku[1].riyu).toBe("Bakuhatsu")
		expect(state.kiroku[2].riyu).toBe("StageEnd")
		expect(state.kiroku[2].kyocho).toBe(false)
		expect(Shikake.hazusuAll(state, 41)).toEqual({})
	end
)

test(
	"潜んでいる伏兵部隊が動かされたら×も動き、同じ位置・帳簿に無い・強調している×は動かさない",
	function()
		local state = Shikake.newState()
		Shikake.oku(state, "Fukuhei", "Fukuhei1", "Mikatagun", 0, 0, 0)
		expect(Shikake.ugokasu(state, "Fukuhei", "Fukuhei1", 0, 0)).toBe(nil)
		local moved = Shikake.ugokasu(state, "Fukuhei", "Fukuhei1", 30, -40)
		expect(moved ~= nil and moved.x == 30 and moved.z == -40 and moved.okuAt == 0).toBe(true)
		expect(Shikake.ugokasu(state, "Fukuhei", "Fukuhei9", 1, 1)).toBe(nil)
		Shikake.oku(state, "Bakuhawana", "Nishi", "Mikatagun", -220, 60, 0)
		Shikake.hazusu(state, "Bakuhawana", "Nishi", "Bakuhatsu", 1)
		expect(Shikake.ugokasu(state, "Bakuhawana", "Nishi", 0, 0)).toBe(nil)
	end
)

test("同じ対象に置き直すと×を置き換え、記録は新しい 20 件まで", function()
	local state = Shikake.newState()
	Shikake.oku(state, "Bakuhawana", "Nishi", "Mikatagun", -220, 60, 0)
	Shikake.hazusu(state, "Bakuhawana", "Nishi", "Bakuhatsu", 5)
	local again = Shikake.oku(state, "Bakuhawana", "Nishi", "Mikatagun", -220, 60, 6)
	expect(again ~= nil and again.kyochoAt == nil).toBe(true)
	expect(Shikake.kyochoOwari(state, 100)).toEqual({})
	for index = 1, 25 do
		Shikake.oku(state, "Fukuhei", `Fukuhei{index}`, "Mikatagun", 0, 0, 0)
		Shikake.hazusu(state, "Fukuhei", `Fukuhei{index}`, "Kishu", 1)
	end
	expect(#state.kiroku).toBe(20)
	expect(state.kiroku[20].target).toBe("Fukuhei25")
end)

test(
	"強調は初めに×を倍率まで大きくし、大きくしたまま薄れさせ、強調の秒数で出さなくなる",
	function()
		local scale, transparency = Shikake.kyochoOf(0)
		expect(scale).toBe(1)
		expect(transparency).toBe(0)
		-- 負の時間（時計のずれ）は始めとみなす
		scale, transparency = Shikake.kyochoOf(-0.2)
		expect(scale).toBe(1)
		expect(transparency).toBe(0)
		scale, transparency = Shikake.kyochoOf(TIME * 0.3)
		expect(scale :: number).toBeNear(SCALE)
		expect(transparency :: number).toBeNear(0)
		scale, transparency = Shikake.kyochoOf(TIME * 0.65)
		expect(scale :: number).toBeNear(SCALE)
		expect(transparency :: number).toBeNear(0.5)
		local last = 0
		for step = 1, 99 do
			local s, tr = Shikake.kyochoOf(TIME * step / 100)
			expect(s ~= nil and s >= 1 and s <= SCALE + 1e-9).toBe(true)
			expect(tr ~= nil and (tr :: number) >= last).toBe(true)
			last = tr :: number
		end
		scale, transparency = Shikake.kyochoOf(TIME)
		expect(scale).toBe(nil)
		expect(transparency).toBe(nil)
		expect((Shikake.kyochoOf(TIME + 5))).toBe(nil)
	end
)

test("伏兵と爆破罠は世界に置物と札を出さず、×はミニマップの帳簿から出す", function()
	local fukuhei = sourceOf("src/server/Services/FukuheiService.luau")
	expect(countOf(fukuhei, 'Instance.new("Part")')).toBe(0)
	expect(countOf(fukuhei, 'Instance.new("BillboardGui")')).toBe(0)
	expect(countOf(fukuhei, "HikeiService.folderOf(")).toBe(0)
	expect(countOf(fukuhei, "MinimapService.setShikake(")).toBe(1)
	local bakuhawana = sourceOf("src/server/Services/BakuhawanaService.luau")
	expect(countOf(bakuhawana, 'Instance.new("BillboardGui")')).toBe(0)
	expect(countOf(bakuhawana, '"爆破罠"')).toBe(0)
	expect(countOf(bakuhawana, "MinimapService.setShikake(")).toBe(1)
	-- 強調するのは爆発の1か所だけ
	expect(countOf(bakuhawana, '"Bakuhatsu")')).toBe(1)
	-- 潜んでいる伏兵部隊は、どちらの軍でも ReplicatedStorage.Butai に複製しない
	local butai = sourceOf("src/server/Services/ButaiService.luau")
	expect(countOf(butai, 'SetAttribute("Fukuhei"')).toBe(0)
	local controller = sourceOf("src/client/Controllers/MinimapController.luau")
	expect(countOf(controller, 'GetAttribute("Fukuhei")')).toBe(0)
	expect(countOf(controller, "configsOf(Shikake.FOLDER)")).toBe(1)
end)
