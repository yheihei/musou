--!strict
local ActionState = require("./ActionState")
local Config = require("./Config")
local Kata = require("./Kata")
local KataEnshutsu = require("./KataEnshutsu")
local KuonEnshutsu = require("./KuonEnshutsu")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local GOSA = 1e-9

local KUON = (Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }).KariKuon
-- 見た目を足した型（猫の目 KuonNekonome と鬼火 KuonOnibi は判定を持たないので、印・火の玉・炎は KataOkiService）
local KATA = { "KuonTsume", "KuonHarai", "KuonHaze", "KuonOnibiWa", "KuonRanbu" }

local function enshutsuOf(kataId: string): Config.KataEnshutsuDef
	local e = KUON[kataId].Enshutsu
	if not e then
		error(`{kataId} に見た目（Enshutsu）が無い`)
	end
	return e
end

local function shapeOf(kataId: string): any
	return KUON[kataId].Hits[1].Shape :: any
end

local function atariKazuOf(kataId: string): number
	return #ActionState.hits(Kata.timelineOf(KUON[kataId], 1))
end

local function heimen(ten: KuonEnshutsu.Ten): number
	return math.sqrt(ten.mae * ten.mae + ten.migi * ten.migi)
end

test(
	"久遠の 5 つの型に見た目があり、種類は型と同じ名前で、値は決まりの範囲。猫の目と鬼火には付けない（#471）",
	function()
		for _, kataId in KATA do
			local e = enshutsuOf(kataId)
			expect({ kataId, e.Kind } :: { any }).toEqual({ kataId, kataId } :: { any })
			expect(table.find(KuonEnshutsu.SHURUI, e.Kind) ~= nil).toBe(true)
			for _, iro in { e.Iro, e.Iro2 } do
				expect(#iro).toBe(3)
				for _, value in iro do
					expect(value >= 0 and value <= 255).toBe(true)
				end
			end
			expect(e.Kazu >= 1).toBe(true)
			expect(e.Nobi > 0 and e.Nokori > 0).toBe(true)
			-- 画面の色は替えない
			expect(e.Gamen).toBe(0)
			expect(e.Yure >= 0 and e.Yure <= 0.5).toBe(true)
			-- 続けて当たる型は、見た目が次の当たりまでに消える
			local kankaku = KUON[kataId].Hits[1].Interval
			if kankaku then
				expect({ kataId, KataEnshutsu.nagasaOf(e) < kankaku } :: { any }).toEqual({ kataId, true } :: { any })
			end
			expect({ kataId, KataEnshutsu.hankeiOf(KUON[kataId]) ~= nil } :: { any }).toEqual(
				{ kataId, true } :: { any }
			)
		end
		-- 鬼火の色は、鬼火の火の玉（Oki.Tama.Iro）と同じ
		local tama = (KUON.KuonOnibi.Oki :: any).Tama.Iro
		expect(enshutsuOf("KuonOnibiWa").Iro).toEqual(tama)
		-- 猫の目と鬼火は判定を持たず、描き手は呼ばれない
		for _, kataId in { "KuonNekonome", "KuonOnibi" } do
			expect(KUON[kataId].Enshutsu).toBe(nil)
			expect(KataEnshutsu.hankeiOf(KUON[kataId])).toBe(nil)
		end
	end
)

test(
	"猫の爪の三本の筋は、判定の箱（前 Range・幅 Width）の中で、右上から左下へ平行に走る",
	function()
		local shape = shapeOf("KuonTsume")
		local list = KuonEnshutsu.tsumeOf(KUON.KuonTsume) :: { KuonEnshutsu.Suji }
		expect(list ~= nil).toBe(true)
		expect(#list).toBe(KuonEnshutsu.TSUME_HON)
		for _, suji in list do
			for _, ten in { suji.hajime, suji.owari } do
				expect(ten.mae > 0 and ten.mae <= shape.Range + GOSA).toBe(true)
				expect(math.abs(ten.migi) <= shape.Width / 2 + GOSA).toBe(true)
				expect(ten.takasa > 0).toBe(true)
			end
			expect(suji.hajime.migi > suji.owari.migi).toBe(true)
			expect(suji.hajime.takasa > suji.owari.takasa).toBe(true)
		end
		-- 平行（筋の向きがそろう）で、重ならない
		local d1 = list[1].owari.takasa - list[1].hajime.takasa
		for index = 2, #list do
			expect(math.abs((list[index].owari.takasa - list[index].hajime.takasa) - d1) < GOSA).toBe(true)
			expect(list[index].hajime.takasa > list[index - 1].hajime.takasa).toBe(true)
		end
		-- 箱でない型には出さない
		expect(KuonEnshutsu.tsumeOf(KUON.KuonHarai)).toBe(nil)
	end
)

test("鬼火払いの弧は、判定の扇（半径・開き）の内", function()
	local shape = shapeOf("KuonHarai")
	local harai = KuonEnshutsu.haraiOf(KUON.KuonHarai) :: KuonEnshutsu.Harai
	expect(harai ~= nil).toBe(true)
	expect(harai.hankei > 0 and harai.hankei <= shape.Radius + GOSA).toBe(true)
	expect(harai.hiraki > 0 and harai.hiraki <= math.rad(shape.Angle) + GOSA).toBe(true)
	expect(KuonEnshutsu.haraiOf(KUON.KuonTsume)).toBe(nil)
end)

test("鬼火爆ぜの鬼火は手から足もとへ落ち、落ちる所は判定の輪の内", function()
	local radius = shapeOf("KuonHaze").Radius
	local mae = math.huge
	for step = 0, 10 do
		local ten = KuonEnshutsu.hazeTamaOf(step / 10)
		expect(ten.takasa <= mae + GOSA).toBe(true)
		expect(heimen(ten) <= radius).toBe(true)
		mae = ten.takasa
	end
	expect(KuonEnshutsu.hazeTamaOf(1).takasa < 1).toBe(true)
	expect(KuonEnshutsu.hazeTamaOf(0).takasa > 3).toBe(true)
end)

test(
	"鬼火の輪の巡る鬼火と弾けた先は、判定の輪の内。弾けた先は巡っていた向きのまま外",
	function()
		local def = KUON.KuonOnibiWa
		local e = enshutsuOf("KuonOnibiWa")
		local radius = shapeOf("KuonOnibiWa").Radius
		local yobi = Kata.timelineOf(def, 1).Startup
		local kazu = math.floor(e.Kazu)
		for step = 0, 12 do
			local t = yobi * step / 12
			for index = 1, kazu do
				local ten = KuonEnshutsu.wakaOf(radius, yobi, t, index, kazu)
				expect(heimen(ten) <= radius * 0.5 + GOSA).toBe(true)
				local saki = KuonEnshutsu.tobuOf(ten, radius)
				expect(heimen(saki) <= radius + GOSA).toBe(true)
				expect(heimen(saki) >= heimen(ten) - GOSA).toBe(true)
			end
		end
	end
)

test("乱舞の降る鬼火は、締めの前の当たりごとに判定の輪の内へ落ちる", function()
	local radius = shapeOf("KuonRanbu").Radius
	local kazu = atariKazuOf("KuonRanbu")
	expect(kazu).toBe(6)
	for ban = 1, kazu - 1 do
		local ame = KuonEnshutsu.ameOf(KUON.KuonRanbu, ban)
		expect(#ame).toBe(KuonEnshutsu.AME_KAZU)
		for _, ten in ame do
			expect(heimen(ten) <= radius + GOSA).toBe(true)
			expect(heimen(ten) > 0).toBe(true)
		end
	end
	-- 頭上の鬼火は体の上に浮かぶ（判定の輪の内）
	local zujo = KuonEnshutsu.zujoOf(0.5, 1, 6)
	expect(heimen(zujo) <= radius).toBe(true)
	expect(zujo.takasa > 5).toBe(true)
end)

test(
	"当たりの見た目は、型が片付く前（硬直の終わり + 0.5 秒）に消えきる。部品は重さの上限（Config.Omosa.Buhin）まで",
	function()
		for _, kataId in KATA do
			local e = enshutsuOf(kataId)
			local timeline = Kata.timelineOf(KUON[kataId], 1)
			local saigo = 0
			for _, scheduled in ActionState.hits(timeline) do
				saigo = math.max(saigo, scheduled.at)
			end
			expect({ kataId, saigo + KataEnshutsu.nagasaOf(e) <= ActionState.duration(timeline) + 0.5 } :: { any }).toEqual(
				{ kataId, true } :: { any }
			)
			local buhin = KuonEnshutsu.buhinKazuOf(e.Kind, e.Kazu, atariKazuOf(kataId))
			expect({ kataId, buhin > 0 and buhin <= Config.Omosa.Buhin } :: { any }).toEqual(
				{ kataId, true } :: { any }
			)
		end
	end
)
