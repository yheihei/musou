--!strict
local ActionState = require("./ActionState")
local Config = require("./Config")
local HitShape = require("./HitShape")
local Kata = require("./Kata")
local KataEnshutsu = require("./KataEnshutsu")
local KohakuZan = require("./KohakuZan")
local NagisaEnshutsu = require("./NagisaEnshutsu")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local NAGISA = (Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }).KariNagisa
-- 見た目を足した型（影分身の術 NagisaKagebunshin は判定を持たないので、写しの見た目だけ。BunshinController）
local KATA = { "NagisaUchi", "NagisaHarai", "NagisaMakiuchi", "NagisaKagenui", "NagisaRanbu" }
-- 帯を描く型
local OBI = { "NagisaUchi", "NagisaHarai", "NagisaMakiuchi", "NagisaRanbu" }

local function enshutsuOf(kataId: string): Config.KataEnshutsuDef
	local e = NAGISA[kataId].Enshutsu
	if not e then
		error(`{kataId} に見た目（Enshutsu）が無い`)
	end
	return e
end

local function atariKazuOf(kataId: string): number
	return #ActionState.hits(Kata.timelineOf(NAGISA[kataId], 1))
end

local function koOf(kataId: string, ban: number): NagisaEnshutsu.Ko
	local e = enshutsuOf(kataId)
	local ko = NagisaEnshutsu.koOf(e.Kind, NAGISA[kataId].Hits[1].Shape, e.Kazu, ban, atariKazuOf(kataId))
	if not ko then
		error(`{kataId} の帯が決まらない`)
	end
	return ko
end

-- 判定の原点（体の位置。前は -Z、右は +X）と、体の向きを前とした位置（前・右）が判定の形の水平の範囲に入っているか
local ORIGIN: HitShape.Origin = { position = vector.create(0, 0, 0), look = vector.create(0, 0, -1) }

local function nakaKa(kataId: string, mae: number, migi: number): boolean
	local shape = HitShape.fromDef(NAGISA[kataId].Hits[1].Shape, Config.Hitbox.Height)
	return (HitShape.test(shape, ORIGIN, vector.create(migi, 0, -mae)))
end

local function vecOf(ten: NagisaEnshutsu.Ten): vector
	return vector.create(ten.migi, ten.takasa, -ten.mae)
end

test(
	"凪紗の 5 つの型に見た目があり、種類は型と同じ名前で、値は決まりの範囲（#470）",
	function()
		for _, kataId in KATA do
			local e = enshutsuOf(kataId)
			expect({ kataId, e.Kind } :: { any }).toEqual({ kataId, kataId } :: { any })
			for _, iro in { e.Iro, e.Iro2 } do
				expect(#iro).toBe(3)
				for _, value in iro do
					expect(value >= 0 and value <= 255).toBe(true)
				end
			end
			expect(e.Nobi > 0 and e.Nokori > 0).toBe(true)
			-- 画面の色は替えない。カメラを揺らすのは吹き飛ばす型（巻き打ち・影縫い・乱舞）だけで、小さく
			expect(e.Gamen).toBe(0)
			expect(e.GamenByo).toBe(0)
			local futtobi = NAGISA[kataId].Hits[1].Futtobi == true or NAGISA[kataId].Hits[1].Saigo ~= nil
			expect({ kataId, e.Yure > 0 } :: { any }).toEqual({ kataId, futtobi } :: { any })
			expect(e.Yure <= 0.5).toBe(true)
			-- 見た目の大きさの基準が引ける
			expect({ kataId, KataEnshutsu.hankeiOf(NAGISA[kataId]) ~= nil } :: { any }).toEqual(
				{ kataId, true } :: { any }
			)
		end
		-- 帯の型の Kazu は節の数（下限と上限の中）、影縫いの Kazu は影の線の数
		for _, kataId in OBI do
			local e = enshutsuOf(kataId)
			expect(NagisaEnshutsu.fushiOf(e.Kazu)).toBe(e.Kazu)
		end
		local kagenui = enshutsuOf("NagisaKagenui")
		expect(NagisaEnshutsu.kageKazuOf(kagenui.Kazu)).toBe(kagenui.Kazu)
		-- 影分身の術は見た目の欄を持たない（判定が無く、描き手は呼ばれない）
		expect(NAGISA.NagisaKagebunshin.Enshutsu).toBe(nil)
		expect(KataEnshutsu.hankeiOf(NAGISA.NagisaKagebunshin)).toBe(nil)
		-- 乱舞の帯は次の当たりまでに消える
		local ranbu = NAGISA.NagisaRanbu
		expect(KataEnshutsu.nagasaOf(enshutsuOf("NagisaRanbu")) < (ranbu.Hits[1].Interval :: number)).toBe(true)
	end
)

test("見た目を足しても、判定の形・威力・秒・続きは前のまま", function()
	local function hantei(def: Config.KataDef): { any }
		local hit = def.Hits[1]
		local shape = hit.Shape
		return {
			#def.Hits,
			shape.Kind,
			shape.Range or shape.Radius,
			shape.Width or shape.Angle or 0,
			hit.Power,
			hit.Reaction,
			hit.Knockback,
			hit.Repeat or 1,
			def.YobiDosa,
			def.Active,
			def.Recovery,
			def.Maai,
			def.Weight,
			def.Tsugi or "",
		}
	end
	expect(hantei(NAGISA.NagisaUchi)).toEqual({ 1, "Box", 8, 6, 1, "Flinch", 6, 1, 0.4, 0.1, 0.25, 8, 5, "NagisaHarai" })
	expect(hantei(NAGISA.NagisaHarai)).toEqual({
		1,
		"Sector",
		10,
		140,
		1.1,
		"Flinch",
		8,
		1,
		0.35,
		0.1,
		0.3,
		10,
		0,
		"NagisaMakiuchi",
	})
	expect(hantei(NAGISA.NagisaMakiuchi)).toEqual({ 1, "Box", 13, 4, 1.2, "Knockback", 55, 1, 0.6, 0.1, 0.9, 12, 0, "" })
	expect(hantei(NAGISA.NagisaKagenui)).toEqual({ 1, "Ring", 12, 0, 1.5, "Knockback", 55, 1, 1.2, 0.1, 1.1, 10, 3, "" })
	expect(hantei(NAGISA.NagisaRanbu)).toEqual({ 1, "Ring", 20, 0, 0.7, "Flinch", 4, 6, 2, 1.8, 2, 18, 1.5, "" })
	expect(#NAGISA.NagisaKagebunshin.Hits).toBe(0)
end)

test(
	"帯は、高さ・厚み・重ねの分を含めて判定の形の中に収まり、足もとより上・判定の高さより下にある（乱舞は当たりごと）",
	function()
		for _, kataId in OBI do
			local e = enshutsuOf(kataId)
			for ban = 1, atariKazuOf(kataId) do
				local ko = koOf(kataId, ban)
				local kazu = #ko.ten - 1
				expect(kazu).toBe(e.Kazu)
				local tatsu = vecOf(ko.tatsu)
				expect(math.abs(vector.magnitude(tatsu) - 1) < 1e-6).toBe(true)
				expect(ko.obi.uchiTakasa < ko.obi.sotoTakasa).toBe(true)
				for index = 1, kazu do
					local a, b = vecOf(ko.ten[index]), vecOf(ko.ten[index + 1])
					local nagasa = vector.magnitude(b - a)
					expect(nagasa > 0.05).toBe(true)
					local muki = vector.normalize(b - a)
					-- 帯は通り道の面に垂直に立つ（通り道の向きと直角）
					expect(math.abs(vector.dot(muki, tatsu)) < 1e-6).toBe(true)
					local yoko = vector.cross(muki, tatsu)
					local hosori = if ko.hosoru then KohakuZan.hosoriOf((index - 0.5) / kazu) else 1
					local tate = math.max(ko.obi.sotoTakasa * hosori, 0.05) / 2
					local atsusa = math.max(ko.obi.sotoAtsusa, ko.obi.uchiAtsusa) / 2
					for step = 0, 4 do
						local naka = a + muki * (-KohakuZan.KASANE / 2 + (nagasa + KohakuZan.KASANE) * step / 4)
						for _, ue in { -1, 1 } do
							for _, soto in { -1, 1 } do
								local kado = naka + tatsu * (tate * ue) + yoko * (atsusa * soto)
								local label = `{kataId} {ban} 節{index} {step} {ue} {soto}`
								expect({ label, nakaKa(kataId, -kado.z, kado.x) } :: { any }).toEqual(
									{ label, true } :: { any }
								)
								expect({ label, kado.y > 0 and kado.y < Config.Hitbox.Height } :: { any }).toEqual(
									{ label, true } :: { any }
								)
							end
						end
					end
				end
			end
		end
	end
)

test(
	"帯の先は判定の縁の近くまで届く。払いは扇を右から左へ、乱舞は回るたびに向きを替え、締めは前の地面へ",
	function()
		-- 巻物打ちと巻き打ちは箱の先の 9 割より先まで
		for _, kataId in { "NagisaUchi", "NagisaMakiuchi" } do
			local ten = koOf(kataId, 1).ten
			expect(ten[#ten].mae >= (NAGISA[kataId].Hits[1].Shape.Range :: number) * 0.9).toBe(true)
			expect(ten[#ten].mae > ten[1].mae).toBe(true)
		end
		-- 巻物打ちは右の腰から寄る
		local uchi = koOf("NagisaUchi", 1).ten
		expect(uchi[1].migi > 0).toBe(true)
		expect(math.abs(uchi[#uchi].migi) < 1e-6).toBe(true)
		-- 払いは扇の縁の内側を、右の端から左の端へ、扇の開きの 9 割より広く
		local ogi = NAGISA.NagisaHarai.Hits[1].Shape
		local harai = koOf("NagisaHarai", 1).ten
		for _, ten in harai do
			local kyori = math.sqrt(ten.mae * ten.mae + ten.migi * ten.migi)
			expect(kyori >= (ogi.Radius :: number) * 0.9 and kyori < (ogi.Radius :: number)).toBe(true)
		end
		expect(harai[1].migi > 0 and harai[#harai].migi < 0).toBe(true)
		local hiraki = math.deg(math.atan2(harai[1].migi, harai[1].mae)) * 2
		expect(hiraki >= (ogi.Angle :: number) * 0.9 and hiraki < (ogi.Angle :: number)).toBe(true)
		-- 乱舞: 締めの前の薙ぎは、真ん中の向きが当たりごとに違う。締めは縦の帯（右に立てる）で、前の地面の近くで終わる
		local kazu = atariKazuOf("NagisaRanbu")
		expect(kazu).toBe(6)
		local mita: { [string]: boolean } = {}
		for ban = 1, kazu - 1 do
			local ten = koOf("NagisaRanbu", ban).ten
			local naka = ten[math.floor(#ten / 2) + 1]
			local kagi = `{math.floor(naka.mae + 0.5)}:{math.floor(naka.migi + 0.5)}`
			expect(mita[kagi]).toBe(nil)
			mita[kagi] = true
			expect(koOf("NagisaRanbu", ban).tatsu.takasa).toBe(1)
		end
		local shime = koOf("NagisaRanbu", kazu)
		expect(shime.tatsu.migi).toBe(1)
		local owari = shime.ten[#shime.ten]
		expect(owari.mae > 0 and owari.takasa < 1).toBe(true)
	end
)

test(
	"影縫いの影の線と噴き上がる影は、判定の円の中にあり、線は円の縁の近くまで届く",
	function()
		local e = enshutsuOf("NagisaKagenui")
		local shape = NAGISA.NagisaKagenui.Hits[1].Shape
		local senList = NagisaEnshutsu.senOf(shape, e.Kazu)
		expect(#senList).toBe(e.Kazu)
		local futosa = NagisaEnshutsu.SEN_FUTOSA / 2
		for index, one in senList do
			expect(one.moto.takasa).toBe(0)
			expect(one.saki.takasa).toBe(0)
			local kyori = math.sqrt(one.saki.mae ^ 2 + one.saki.migi ^ 2)
			expect(kyori >= (shape.Radius :: number) * 0.9).toBe(true)
			for _, ten in { one.moto, one.saki } do
				for _, soto in { -1, 1 } do
					local label = `線{index} {soto}`
					expect({ label, nakaKa("NagisaKagenui", ten.mae, ten.migi + soto * futosa) } :: { any }).toEqual(
						{ label, true } :: { any }
					)
				end
			end
			local toge = NagisaEnshutsu.togeOf(one)
			local han = NagisaEnshutsu.TOGE_FUTOSA / 2
			expect(nakaKa("NagisaKagenui", toge.mae + han, toge.migi + han)).toBe(true)
			expect(nakaKa("NagisaKagenui", toge.mae - han, toge.migi - han)).toBe(true)
		end
		-- 1 本目は前
		expect(senList[1].saki.mae > 0 and math.abs(senList[1].saki.migi) < 1e-6).toBe(true)
		-- 噴き上がる影は判定の高さより低く、Nobi で伸びきる
		expect(NagisaEnshutsu.TOGE_TAKASA < Config.Hitbox.Height).toBe(true)
		expect(NagisaEnshutsu.nobiOf(e, 0)).toBe(0)
		expect(NagisaEnshutsu.nobiOf(e, e.Nobi)).toBe(1)
	end
)

test(
	"当たりの見た目は、型が片付く前（硬直の終わり + 0.5 秒）に消えきる。部品は重さの上限（Config.Omosa.Buhin）まで",
	function()
		for _, kataId in KATA do
			local e = enshutsuOf(kataId)
			local timeline = Kata.timelineOf(NAGISA[kataId], 1)
			local saigo = 0
			for _, scheduled in ActionState.hits(timeline) do
				saigo = math.max(saigo, scheduled.at)
			end
			expect({ kataId, saigo + KataEnshutsu.nagasaOf(e) <= ActionState.duration(timeline) + 0.5 } :: { any }).toEqual(
				{ kataId, true } :: { any }
			)
			expect(NagisaEnshutsu.buhinKazuOf(e.Kind, e.Kazu) <= Config.Omosa.Buhin).toBe(true)
		end
	end
)
