--!strict
local Characters = require("./Characters")
local Config = require("./Config")
local Dankai = require("./Dankai")
local Haichi = require("./Haichi")
local Kyoteki = require("./Kyoteki")
local OiteMugen = require("./OiteMugen")
local Serifu = require("./Serifu")
local Shohai = require("./Shohai")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local TAI = { "Ichi", "Ni", "San" }

-- 隊の今の様子（書いていない隊は、拠点の外で将が立っている）
local function imaOf(hyo: { [string]: Dankai.TaiIma }): (string) -> Dankai.TaiIma
	return function(id: string): Dankai.TaiIma
		return hyo[id] or { naka = false, taoreta = false }
	end
end

test("拠点の中にいる隊と、将が倒れた隊だけが着いたことになる", function()
	local ima = imaOf({ Ichi = { naka = true, taoreta = false }, San = { naka = false, taoreta = true } })
	expect(Dankai.tochakuHandan(TAI, {}, ima, false)).toEqual({ "Ichi", "San" })
	expect(Dankai.tochakuHandan(TAI, {}, imaOf({}), false)).toEqual({})
end)

test("1 度着いた隊は、離れても着いたままで、重ねて数えない", function()
	expect(Dankai.tochakuHandan(TAI, { Ichi = true }, imaOf({}), false)).toEqual({})
	local ima = imaOf({ Ichi = { naka = true, taoreta = false }, Ni = { naka = true, taoreta = false } })
	expect(Dankai.tochakuHandan(TAI, { Ichi = true }, ima, false)).toEqual({ "Ni" })
end)

test("保険の秒が過ぎたら、残りの隊が全部着いたことになる", function()
	expect(Dankai.tochakuHandan(TAI, { Ni = true }, imaOf({}), true)).toEqual({ "Ichi", "San" })
end)

test("到達の条件の待つ秒の間は、着いても数えない", function()
	local joken: Dankai.Joken = { shurui = "Totatsu", kyoten = "A", matsuByo = 9 }
	expect(Dankai.totatsuMachiKa(joken, 100, 100)).toBe(true)
	expect(Dankai.totatsuMachiKa(joken, 100, 108.9)).toBe(true)
	expect(Dankai.totatsuMachiKa(joken, 100, 109)).toBe(false)
	expect(Dankai.totatsuMachiKa(joken, 100, nil)).toBe(false)
	expect(Dankai.totatsuMachiKa({ shurui = "Totatsu", kyoten = "A" }, 100, 100)).toBe(false)
end)

test("到達の条件の欄 zure の分だけ、着く所が拠点の中心からずれる", function()
	local center = { x = 100, z = 440 }
	local ten = Dankai.totatsuTenOf({ shurui = "Totatsu", kyoten = "A", zure = { x = 75, z = -20 } }, center)
	expect(ten).toEqual({ x = 175, z = 420 })
	expect(Dankai.totatsuTenOf({ shurui = "Totatsu", kyoten = "A" }, center)).toEqual(center)
	expect(Dankai.totatsuNai(175 + Config.Dankai.TotatsuHankei, 420, ten.x, ten.z)).toBe(true)
	expect(Dankai.totatsuNai(center.x, center.z + Config.Dankai.TotatsuHankei, ten.x, ten.z)).toBe(false)
end)

test("残りの隊の数の文は、1 以上の数の時だけ作る", function()
	expect(Dankai.nokoriTaiFugoOf(0)).toBe(nil)
	expect(Dankai.nokoriTaiFugoOf(nil)).toBe(nil)
	expect(Dankai.nokoriTaiFugoOf(2) ~= nil).toBe(true)
end)

test(
	"将の欄のある制圧の段は、制圧と撃破の両方がそろうまで済まず、残っている方だけを示す",
	function()
		Dankai.definitions.TameshiSeiatsu = {
			dan = {
				{ id = "Seki", mokuhyo = "X", joken = { shurui = "Seiatsu", kyotenList = { "A" }, jonin = "Sho" } },
			},
			shori = "Dasshutsu",
		}
		local state = Dankai.new("TameshiSeiatsu") :: Dankai.State
		expect(Dankai.nokoriOf(state)).toEqual({ "Sho", "A" })
		local hajimete = Dankai.seiatsu(state, "A")
		expect(Dankai.susumu(state, false).sunda).toEqual({})
		expect(Dankai.nokoriOf(state)).toEqual({ "Sho" })
		expect(Dankai.nokoriJoninOf(state)).toEqual({ "Sho" })
		expect(Dankai.shimeshiNaosuOf(state, "A", hajimete)).toBe(true)
		Dankai.okiru(state, "Sho")
		expect(Dankai.susumu(state, false).sunda).toEqual({ "Seki" })
		-- 将だけを先に倒しても、陣が残る
		local saki = Dankai.new("TameshiSeiatsu") :: Dankai.State
		Dankai.okiru(saki, "Sho")
		expect(Dankai.susumu(saki, false).sunda).toEqual({})
		expect(Dankai.nokoriOf(saki)).toEqual({ "A" })
		expect(Dankai.nokoriJoninOf(saki)).toEqual({})
		Dankai.definitions.TameshiSeiatsu = nil :: any
	end
)

test(
	"火をつける段は、守る将（joninList）のうち倒していない将だけを、味方の隊が向かう将に返す",
	function()
		Dankai.definitions.TameshiHi = {
			dan = {
				{
					id = "Hi",
					mokuhyo = "X",
					joken = { shurui = "HiTsuke", hiList = { "A" }, joninList = { "Ko", "Otsu" } },
				},
				{ id = "Ato", mokuhyo = "Y", joken = { shurui = "HiTsuke", hiList = { "B" } } },
			},
			shori = "Dasshutsu",
		}
		local state = Dankai.new("TameshiHi") :: Dankai.State
		Dankai.okiru(state, "Ko")
		expect(Dankai.nokoriJoninOf(state)).toEqual({ "Otsu" })
		-- 火は将を残していてもつく
		Dankai.hiTsuita(state, "A")
		expect(Dankai.susumu(state, false).sunda).toEqual({ "Hi" })
		expect(Dankai.nokoriJoninOf(state)).toEqual({})
		Dankai.definitions.TameshiHi = nil :: any
	end
)

test("段の効果 Seiatsu の遅れ（okure）は、0 以上の数だけを受け付ける", function()
	local function mondaiOf(okure: number?): number
		Dankai.definitions.TameshiOkure = {
			dan = {
				{
					id = "Hitotsu",
					mokuhyo = "X",
					joken = { shurui = "Totatsu", kyoten = "A" },
					koka = { { shurui = "Seiatsu", kyoten = "A", gun = "Tekigun", okure = okure } },
				},
			},
			shori = "Dasshutsu",
		}
		local function aru(): boolean
			return true
		end
		local function kara()
			return {}
		end
		local kazu = 0
		for _, problem in
			Dankai.check(kara, function(): { [string]: boolean }?
				return { A = true }
			end, aru, aru, kara, kara, aru)
		do
			kazu += if string.find(problem, "TameshiOkure", 1, true) then 1 else 0
		end
		Dankai.definitions.TameshiOkure = nil :: any
		return kazu
	end
	expect(mondaiOf(nil)).toBe(0)
	expect(mondaiOf(0)).toBe(0)
	expect(mondaiOf(-1)).toBe(1)
	expect(mondaiOf(0 / 0)).toBe(1)
end)

test("守る将を省いた耐える段は、秒が過ぎれば済み、失敗しない", function()
	local dan: Dankai.Dan = {
		id = "Machi",
		mokuhyo = "X",
		joken = { shurui = "Taeru", kyoten = "A", byo = 180 },
		nokoriByo = true,
	}
	Dankai.definitions.TameshiTaeru = { dan = { dan }, shori = "Dasshutsu" }
	local state = Dankai.new("TameshiTaeru") :: Dankai.State
	local function taoreteiru(): boolean
		return true
	end
	expect(Dankai.susumu(state, false, 100, taoreteiru).sunda).toEqual({})
	expect(Dankai.susumu(state, false, 279.9, taoreteiru).sunda).toEqual({})
	local kekka = Dankai.susumu(state, false, 280, taoreteiru)
	expect(kekka.sunda).toEqual({ "Machi" })
	expect(kekka.shippai).toEqual({})
	expect(Dankai.kekkaOf(state, "Machi")).toBe(nil)
	Dankai.definitions.TameshiTaeru = nil :: any
end)

test(
	"攻めて来る将の欄のある耐える段は、倒し切れば秒を待たずに済み、守る将が倒れていれば失敗が先",
	function()
		Dankai.definitions.TameshiTaosu = {
			dan = {
				{ id = "Mae", mokuhyo = "X", joken = { shurui = "Seiatsu", kyotenList = { "A" } } },
				{
					id = "Inori",
					mokuhyo = "X",
					joken = {
						shurui = "Taeru",
						jonin = "Mamoru",
						byo = 120,
						joninList = { "Ichi", "Ni" },
						nokoriList = { "Mae" },
					},
				},
			},
			shori = "Dasshutsu",
		}
		local tatsu = true
		local function tatteiru(): boolean
			return tatsu
		end
		local function hajimeru(): Dankai.State
			local state = Dankai.new("TameshiTaosu") :: Dankai.State
			Dankai.seiatsu(state, "A")
			-- 番が来たのと同じ評価では、まだ誰も倒していないので済まない
			expect(Dankai.susumu(state, false, 0, nil, tatteiru).sunda).toEqual({ "Mae" })
			Dankai.okiru(state, "Ichi")
			expect(Dankai.susumu(state, false, 1, nil, tatteiru).sunda).toEqual({})
			Dankai.okiru(state, "Ni")
			return state
		end
		local state = hajimeru()
		-- 前の段から残る将が立っている間は済まない
		expect(Dankai.susumu(state, false, 2, nil, tatteiru).sunda).toEqual({})
		tatsu = false
		expect(Dankai.susumu(state, false, 3, nil, tatteiru).sunda).toEqual({ "Inori" })
		expect(Dankai.kekkaOf(state, "Inori")).toBe("Seiko")
		local make = hajimeru()
		Dankai.okiru(make, "Mamoru")
		expect(Dankai.susumu(make, false, 2, nil, tatteiru).shippai).toEqual({ "Inori" })
		Dankai.definitions.TameshiTaosu = nil :: any
	end
)

test("戦場を止めていた秒だけ、今の段の残りの秒が減らない", function()
	local joken: Dankai.Joken = { shurui = "Taeru", kyoten = "A", byo = 180 }
	Dankai.definitions.TameshiTome =
		{ dan = { { id = "Machi", mokuhyo = "X", joken = joken, nokoriByo = true } }, shori = "Dasshutsu" }
	local state = Dankai.new("TameshiTome") :: Dankai.State
	-- 番の時刻をまだ覚えていない間は、ずらさない
	expect(Dankai.zurasu(state, 3)).toBe(false)
	expect(state.banAt).toBe(nil)
	Dankai.susumu(state, false, 100)
	expect(Dankai.zurasu(state, 3)).toBe(true)
	expect(Dankai.nokoriByoOf(state, 113)).toBe(170)
	expect(Dankai.susumu(state, false, 282).sunda).toEqual({})
	expect(Dankai.susumu(state, false, 283).sunda).toEqual({ "Machi" })
	Dankai.definitions.TameshiTome = nil :: any
end)

test("目標の行に残りを出す秒は、制限時間のある段と、欄のある耐える段だけ", function()
	local taeru: Dankai.Joken = { shurui = "Taeru", kyoten = "A", byo = 180 }
	expect(Dankai.gyoByoOf({ id = "A", mokuhyo = "X", joken = taeru })).toBe(nil)
	expect(Dankai.gyoByoOf({ id = "A", mokuhyo = "X", joken = taeru, nokoriByo = true })).toBe(180)
	expect(Dankai.gyoByoOf({ id = "A", mokuhyo = "X", joken = taeru, nokoriByo = true, nokoriTasu = 120 })).toBe(300)
	local totatsu: Dankai.Joken = { shurui = "Totatsu", kyoten = "A" }
	expect(Dankai.gyoByoOf({ id = "A", mokuhyo = "X", joken = totatsu, seigenByo = 60 })).toBe(60)
	expect(Dankai.gyoByoOf(nil)).toBe(nil)
end)

-- 段の表と配置の検査は、誤りがあってもゲームが警告だけで進み、部隊が出ずに段が止まる（将の撃破を待つ段の、将の部隊に兵数が無い時
-- など）ので、全部のステージで流す。値は確かめない
test("どのステージの段の表・配置・追手・強敵にも、検査の誤りが無い", function()
	local function atsumeru(butaiKa: (butai: Haichi.Butai) -> any): (stageId: string) -> { [string]: any }
		return function(stageId: string): { [string]: any }
			local haichi = Haichi.get(stageId)
			local result: { [string]: any } = {}
			for _, butai in if haichi then haichi.butai else {} do
				result[butai.id] = butaiKa(butai)
			end
			return result
		end
	end
	local function joninOf(stageId: string): { [string]: boolean }?
		local haichi = Haichi.get(stageId)
		local result: { [string]: boolean } = {}
		for _, butai in if haichi then haichi.butai else {} do
			if butai.jonin then
				result[butai.jonin] = true
			end
		end
		return if haichi then result else nil
	end
	local function kyotenOf(stageId: string): { [string]: boolean }?
		local haichi = Haichi.get(stageId)
		local result: { [string]: boolean } = {}
		for _, kyoten in if haichi then haichi.kyoten else {} do
			result[kyoten.id] = true
		end
		return if haichi then result else nil
	end
	local function monOf(stageId: string): { [string]: boolean }
		local haichi = Haichi.get(stageId)
		local mejirushi = if haichi then haichi.shikenMejirushi else nil
		local result: { [string]: boolean } = {}
		for _, mon in if mejirushi then Haichi.monOf(mejirushi) else {} do
			result[mon.id] = true
		end
		return result
	end
	expect(Dankai.check(
		joninOf,
		kyotenOf,
		function(id)
			return Serifu.textOf(id) ~= nil
		end,
		Shohai.isVictory,
		monOf,
		atsumeru(function(butai)
			return if butai.machi then butai.jonin or "" else nil
		end),
		function(id)
			return Characters.get(id) ~= nil
		end,
		function(stageId)
			local stage = Stages.get(stageId)
			return if stage then stage.shuryo.tekigun else nil
		end,
		Haichi.mochikomiOf,
		atsumeru(function(butai)
			return if butai.mochiba then true else nil
		end),
		atsumeru(function()
			return true
		end),
		atsumeru(function(butai)
			return if butai.tobidogu then true else nil
		end),
		function(stageId)
			local stage = Stages.get(stageId)
			return if stage then stage.shuryo.mikatagun else nil
		end
	)).toEqual({})
	for stageId, haichi in Haichi.definitions do
		expect({ stageId, Haichi.validate(haichi, Stages.definitions[stageId]) } :: { any }).toEqual(
			{ stageId, {} } :: { any }
		)
	end
	expect(OiteMugen.check()).toEqual({})
	for stageId, def in Dankai.definitions do
		local danIds = {}
		for _, dan in def.dan do
			table.insert(danIds, dan.id)
		end
		local stage = Stages.get(stageId)
		local mikata: { [string]: boolean } = {}
		for _, butai in if Haichi.get(stageId) then (Haichi.get(stageId) :: any).butai else {} do
			if butai.jonin and butai.gun == "Mikatagun" then
				mikata[butai.jonin] = true
			end
		end
		if stage then
			mikata[stage.shuryo.mikatagun] = true
		end
		local mondai = Kyoteki.kensa(def.kyoteki or {}, danIds, { kyoten = kyotenOf(stageId) or {}, mikata = mikata })
		expect({ stageId, mondai } :: { any }).toEqual({ stageId, {} } :: { any })
	end
end)
