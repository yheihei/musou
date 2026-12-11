--!strict
local ActionState = require("./ActionState")
local Config = require("./Config")
local Kata = require("./Kata")
local KataEnshutsu = require("./KataEnshutsu")
local SeoriEnshutsu = require("./SeoriEnshutsu")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local GOSA = 1e-9

local SEORI = (Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }).KariSeori
local KATA = { "SeoriUchi", "SeoriNagi", "SeoriKuiuchi", "SeoriHarae", "SeoriKugi", "SeoriRanbu" }

local function enshutsuOf(kataId: string): Config.KataEnshutsuDef
	local e = SEORI[kataId].Enshutsu
	if not e then
		error(`{kataId} に見た目（Enshutsu）が無い`)
	end
	return e
end

local function shapeOf(kataId: string): any
	return SEORI[kataId].Hits[1].Shape :: any
end

local function atariKazuOf(kataId: string): number
	return #ActionState.hits(Kata.timelineOf(SEORI[kataId], 1))
end

local function heimen(ten: SeoriEnshutsu.Ten): number
	return math.sqrt(ten.mae * ten.mae + ten.migi * ten.migi)
end

-- 体の向きを前とした位置（前・右）が、判定の形の水平の範囲に入っているか（箱は前 0〜Range・幅 Width、輪と扇は半径）
local function naka(shape: any, ten: SeoriEnshutsu.Ten): boolean
	if shape.Kind == "Box" then
		return ten.mae >= -GOSA and ten.mae <= shape.Range + GOSA and math.abs(ten.migi) <= shape.Width / 2 + GOSA
	end
	return heimen(ten) <= shape.Radius + GOSA
end

test(
	"瀬織の 6 つの型に見た目があり、種類は型と同じ名前で、値は決まりの範囲（#471）",
	function()
		for _, kataId in KATA do
			local e = enshutsuOf(kataId)
			expect({ kataId, e.Kind } :: { any }).toEqual({ kataId, kataId } :: { any })
			expect(table.find(SeoriEnshutsu.SHURUI, e.Kind) ~= nil).toBe(true)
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
			local kankaku = SEORI[kataId].Hits[1].Interval
			if kankaku then
				expect({ kataId, KataEnshutsu.nagasaOf(e) < kankaku } :: { any }).toEqual({ kataId, true } :: { any })
			end
			expect({ kataId, KataEnshutsu.hankeiOf(SEORI[kataId]) ~= nil } :: { any }).toEqual(
				{ kataId, true } :: { any }
			)
		end
		-- 呪いの釘の呪いは判定の欄 Noroi のまま（紫の見た目は WanaService）
		expect(SEORI.SeoriKugi.Hits[1].Noroi).toBe("Kugi")
	end
)

test(
	"振り下ろす弧は頭上から前の地面へ下り、判定の形の中。打った所の衝撃の輪も判定の形の中",
	function()
		for kataId in SeoriEnshutsu.FURU do
			local shape = shapeOf(kataId)
			local furi = SeoriEnshutsu.furiOf(SEORI[kataId]) :: SeoriEnshutsu.Furi
			expect(furi ~= nil).toBe(true)
			local mae = math.huge
			for step = 0, 10 do
				local kakudo = furi.ue + (furi.shita - furi.ue) * step / 10
				local ten = SeoriEnshutsu.furiTenOf(furi, kakudo)
				expect({ kataId, step, naka(shape, ten), ten.takasa > 0 } :: { any }).toEqual(
					{ kataId, step, true, true } :: { any }
				)
				expect(ten.takasa <= mae + GOSA).toBe(true)
				mae = ten.takasa
			end
			-- 始めは頭上、終わりは地面の近く
			expect(SeoriEnshutsu.furiTenOf(furi, furi.ue).takasa > 5).toBe(true)
			expect(SeoriEnshutsu.furiTenOf(furi, furi.shita).takasa < 1).toBe(true)
			local uchi = SeoriEnshutsu.uchiOf(SEORI[kataId]) :: SeoriEnshutsu.Uchi
			expect(uchi ~= nil and uchi.hankei > 0).toBe(true)
			-- 輪の縁の前後左右
			local c = uchi.chushin
			for _, ten in
				{
					{ mae = c.mae + uchi.hankei, migi = 0, takasa = 0 },
					{ mae = c.mae - uchi.hankei, migi = 0, takasa = 0 },
					{ mae = c.mae, migi = uchi.hankei, takasa = 0 },
					{ mae = c.mae, migi = -uchi.hankei, takasa = 0 },
				}
			do
				expect({ kataId, naka(shape, ten) } :: { any }).toEqual({ kataId, true } :: { any })
			end
			-- 走る土煙（祓え打ち）も箱の中
			for _, ten in SeoriEnshutsu.hashiruOf(SEORI[kataId]) do
				expect({ kataId, naka(shape, ten) } :: { any }).toEqual({ kataId, true } :: { any })
			end
		end
		expect(#SeoriEnshutsu.hashiruOf(SEORI.SeoriHarae) > 0).toBe(true)
		expect(#SeoriEnshutsu.hashiruOf(SEORI.SeoriKuiuchi)).toBe(0)
		-- 杭打ちの輪は体を中心に判定の半径
		expect((SeoriEnshutsu.uchiOf(SEORI.SeoriKuiuchi) :: SeoriEnshutsu.Uchi).hankei).toBe(
			shapeOf("SeoriKuiuchi").Radius
		)
	end
)

test("横薙ぎの弧は、判定の扇（半径・開き）の内", function()
	local shape = shapeOf("SeoriNagi")
	local nagi = SeoriEnshutsu.nagiOf(SEORI.SeoriNagi) :: SeoriEnshutsu.Nagi
	expect(nagi ~= nil).toBe(true)
	expect(nagi.hankei > 0 and nagi.hankei <= shape.Radius + GOSA).toBe(true)
	expect(nagi.hiraki > 0 and nagi.hiraki <= math.rad(shape.Angle) + GOSA).toBe(true)
	expect(SeoriEnshutsu.nagiOf(SEORI.SeoriUchi)).toBe(nil)
end)

test(
	"呪いの釘は予備動作の間に 3 度打ち、当たりで飛ぶ釘は判定の輪の内に届く",
	function()
		local yobi = Kata.timelineOf(SEORI.SeoriKugi, 1).Startup
		local jikoku = SeoriEnshutsu.kugiUchiOf(yobi)
		expect(#jikoku).toBe(3)
		for index, t in jikoku do
			expect(t > 0 and t < yobi).toBe(true)
			if index > 1 then
				expect(t > jikoku[index - 1]).toBe(true)
			end
		end
		local e = enshutsuOf("SeoriKugi")
		local shape = shapeOf("SeoriKugi")
		local list = SeoriEnshutsu.kugiTobuOf(SEORI.SeoriKugi, e.Kazu)
		expect(#list).toBe(math.floor(e.Kazu))
		for _, ten in list do
			expect(naka(shape, ten)).toBe(true)
			expect(heimen(ten) > heimen(SeoriEnshutsu.MUNE)).toBe(true)
		end
		expect(naka(shape, SeoriEnshutsu.MUNE)).toBe(true)
	end
)

test("乱舞の釘は、締めの前の当たりごとに判定の輪の内へ打ち込まれる", function()
	local shape = shapeOf("SeoriRanbu")
	local kazu = atariKazuOf("SeoriRanbu")
	expect(kazu).toBe(6)
	for ban = 1, kazu - 1 do
		local ame = SeoriEnshutsu.ameOf(SEORI.SeoriRanbu, ban)
		expect(#ame).toBe(SeoriEnshutsu.AME_KAZU)
		for _, ten in ame do
			expect(naka(shape, ten) and heimen(ten) > 0).toBe(true)
		end
	end
end)

test(
	"当たりの見た目は、型が片付く前（硬直の終わり + 0.5 秒）に消えきる。部品は重さの上限（Config.Omosa.Buhin）まで",
	function()
		for _, kataId in KATA do
			local e = enshutsuOf(kataId)
			local timeline = Kata.timelineOf(SEORI[kataId], 1)
			local saigo = 0
			for _, scheduled in ActionState.hits(timeline) do
				saigo = math.max(saigo, scheduled.at)
			end
			expect({ kataId, saigo + KataEnshutsu.nagasaOf(e) <= ActionState.duration(timeline) + 0.5 } :: { any }).toEqual(
				{ kataId, true } :: { any }
			)
			local buhin = SeoriEnshutsu.buhinKazuOf(e.Kind, e.Kazu, atariKazuOf(kataId))
			expect({ kataId, buhin > 0 and buhin <= Config.Omosa.Buhin } :: { any }).toEqual(
				{ kataId, true } :: { any }
			)
		end
	end
)
