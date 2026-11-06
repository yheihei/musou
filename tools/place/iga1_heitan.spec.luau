--!strict
-- 伊賀1の仮版の実際の配置（iga1_kari.luau の位置と Haichi.luau の構成）で、兵站切断の分類（#101 の PM判断 2026-11-05 18:30。
-- src/shared/HeitanSetsudan.luau）を確かめる。左・中央・右それぞれの「通常の道・交差拠点・越えた直後・奥の拠点」と、占領による前線の移動・
-- 奪還・迂回・切断・分岐、本人の画面（18:25:58）の配置。Studio の能力値と表示の確かめの代わりにはしない
local Config = require("../../src/shared/Config")
local Haichi = require("../../src/shared/Haichi")
local Heitansen = require("../../src/shared/Heitansen")
local HeitanSetsudan = require("../../src/shared/HeitanSetsudan")
local Iga1Kari = require("./iga1_kari")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Point = { x: number, z: number }
type Senryo = { [string]: any }

local MIKATA: any = "Mikatagun"
local TEKI: any = "Tekigun"

-- 開始の占領に senryo を重ねた図。blocked はつながりのキー（"A-B"）から引く通れない軍、hyoroko は兵糧庫にした拠点
local function zuOf(
	senryo: Senryo?,
	blocked: { [string]: any }?,
	hyoroko: { [string]: boolean }?,
	shogai: { [string]: any }?,
	gyaku: boolean?
): HeitanSetsudan.Zu
	local haichi = Iga1Kari.HAICHI
	local kyoten = {}
	local jotai = {}
	for _, item in haichi.kyoten do
		local gun = if senryo and senryo[item.id] then senryo[item.id] else item.gun
		table.insert(kyoten, { id = item.id, gun = gun, x = item.x, z = item.z, sizeX = item.size, sizeZ = item.size })
		table.insert(jotai, {
			id = item.id,
			gun = gun,
			honjin = item.honjin,
			neverIsolated = if hyoroko and hyoroko[item.id] then true else nil,
		})
	end
	local michi = {}
	local tsuna = {}
	for index = 1, #haichi.tsunagari do
		local item = haichi.tsunagari[if gyaku then #haichi.tsunagari + 1 - index else index]
		local key = `{item.a}-{item.b}`
		local b = blocked and blocked[key]
		local ichi = shogai and shogai[key]
		table.insert(
			michi,
			{ kyotenA = item.a, kyotenB = item.b, keiyuten = item.keiyuten, blocked = b, shogai = ichi }
		)
		table.insert(tsuna, { kyotenA = item.a, kyotenB = item.b, blocked = b })
	end
	return HeitanSetsudan.zuOf(kyoten, michi, Heitansen.compute(jotai, tsuna))
end

local function sizeOf(id: string): number
	for _, item in Iga1Kari.HAICHI.kyoten do
		if item.id == id then
			return item.size
		end
	end
	error(`拠点 {id} が無い`)
end

local function centerOf(id: string): Point
	for _, item in Iga1Kari.HAICHI.kyoten do
		if item.id == id then
			return { x = item.x, z = item.z }
		end
	end
	error(`拠点 {id} が無い`)
end

-- 拠点 a の範囲を道に沿って出た、すぐ外の点（縁から 1 スタッド）。道の 0.1 % ずつ進めて探す
local function koetaChokugo(zu: HeitanSetsudan.Zu, a: string, b: string): Point
	local center = centerOf(a)
	local half = sizeOf(a) / 2
	for step = 1, 1000 do
		local point = HeitanSetsudan.michiTen(zu, a, b, step / 1000) :: Point
		if math.abs(point.x - center.x) > half + 1 or math.abs(point.z - center.z) > half + 1 then
			return point
		end
	end
	error(`{a} から {b} の道で範囲の外へ出ない`)
end

local function at(zu: HeitanSetsudan.Zu, gun: any, point: Point): HeitanSetsudan.Hantei
	return HeitanSetsudan.hanteiAt(zu, gun, point.x, point.z)
end

local function kyotenAt(zu: HeitanSetsudan.Zu, gun: any, id: string): HeitanSetsudan.Hantei
	return at(zu, gun, centerOf(id))
end

local function michiNaka(zu: HeitanSetsudan.Zu, gun: any, a: string, b: string): HeitanSetsudan.Hantei
	return at(zu, gun, HeitanSetsudan.michiTen(zu, a, b, 0.5) :: Point)
end

test("道具の位置と Haichi の構成が同じ拠点とつながりを指す", function()
	local haichi = Haichi.get("Iga1") :: Haichi.Haichi
	local gunOf = {}
	for _, item in haichi.kyoten do
		gunOf[item.id] = item.gun
	end
	expect(#Iga1Kari.HAICHI.kyoten).toBe(#haichi.kyoten)
	for _, item in Iga1Kari.HAICHI.kyoten do
		expect(item.gun).toBe(gunOf[item.id])
	end
	local keys = {}
	for _, item in haichi.tsunagari do
		keys[Haichi.pairKey(item.kyotenA, item.kyotenB)] = true
	end
	expect(#Iga1Kari.HAICHI.tsunagari).toBe(#haichi.tsunagari)
	for _, item in Iga1Kari.HAICHI.tsunagari do
		expect(keys[Haichi.pairKey(item.a, item.b)]).toBe(true)
	end
end)

-- 拠点 a の範囲を道に沿って出る手前の、まだ範囲の中の点（縁から 1 スタッド内）
local function deguchiMae(zu: HeitanSetsudan.Zu, a: string, b: string): Point
	local center = centerOf(a)
	local half = sizeOf(a) / 2
	local last = center
	for step = 1, 1000 do
		local point = HeitanSetsudan.michiTen(zu, a, b, step / 1000) :: Point
		if math.abs(point.x - center.x) > half - 1 or math.abs(point.z - center.z) > half - 1 then
			return last
		end
		last = point
	end
	error(`{a} から {b} の道で範囲の縁へ着かない`)
end

-- 筋ごとの「補給の拠点 → 交差拠点 → 奥の拠点」
local SUJI = {
	{ name = "左", gun = MIKATA, hokyu = "Chikurin", zensen = "Gakeshita", oku = "Gakeue" },
	{ name = "中央（竹林から）", gun = MIKATA, hokyu = "Chikurin", zensen = "Fumoto", oku = "Chufuku" },
	{ name = "中央（川辺から）", gun = MIKATA, hokyu = "Kawabe", zensen = "Fumoto", oku = "Chufuku" },
	{ name = "右", gun = MIKATA, hokyu = "Kawabe", zensen = "Kawakami", oku = "Suigen" },
	{
		name = "敵の左（崖下から竹林）",
		gun = TEKI,
		hokyu = "Gakeshita",
		zensen = "Chikurin",
		oku = "Monzen",
	},
	{
		name = "敵の中央（ふもとから竹林）",
		gun = TEKI,
		hokyu = "Fumoto",
		zensen = "Chikurin",
		oku = "Monzen",
	},
	{
		name = "敵の中央（ふもとから川辺）",
		gun = TEKI,
		hokyu = "Fumoto",
		zensen = "Kawabe",
		oku = "Monzen",
	},
	{ name = "敵の右（川上から川辺）", gun = TEKI, hokyu = "Kawakami", zensen = "Kawabe", oku = "Monzen" },
}

for _, suji in SUJI do
	test(
		`開始の占領。{suji.name}の筋は 通常の道・交差拠点まで通常、越えた直後と奥の拠点は切断`,
		function()
			local zu = zuOf()
			local michi = michiNaka(zu, suji.gun, suji.hokyu, suji.zensen)
			expect(michi.kubun).toBe("Zensen")
			expect(michi.setsudan).toBe(false)
			-- 交差拠点へ入る直前も通常
			local maeNo = at(zu, suji.gun, koetaChokugo(zu, suji.zensen, suji.hokyu))
			expect(maeNo.kubun).toBe("Zensen")
			expect(maeNo.setsudan).toBe(false)
			local kyoten = kyotenAt(zu, suji.gun, suji.zensen)
			expect(kyoten.kubun).toBe("Zensen")
			expect(kyoten.setsudan).toBe(false)
			-- 出口の手前（拠点の中）は通常、出た直後から切断
			local naka = at(zu, suji.gun, deguchiMae(zu, suji.zensen, suji.oku))
			expect(naka.kyoten).toBe(suji.zensen)
			expect(naka.setsudan).toBe(false)
			local chokugo = at(zu, suji.gun, koetaChokugo(zu, suji.zensen, suji.oku))
			expect(chokugo.kubun).toBe("Oku")
			expect(chokugo.setsudan).toBe(true)
			local oku = kyotenAt(zu, suji.gun, suji.oku)
			expect(oku.kubun).toBe("Oku")
			expect(oku.setsudan).toBe(true)
		end
	)
end

test("開始の占領。敵は竹林と川辺までが通常で、越えると切断（陣営の反転）", function()
	local zu = zuOf()
	for _, gawa in
		{ { "Fumoto", "Chikurin" }, { "Gakeshita", "Chikurin" }, { "Fumoto", "Kawabe" }, { "Kawakami", "Kawabe" } }
	do
		expect(michiNaka(zu, TEKI, gawa[1], gawa[2]).kubun).toBe("Zensen")
		expect(kyotenAt(zu, TEKI, gawa[2]).kubun).toBe("Zensen")
		expect(at(zu, TEKI, koetaChokugo(zu, gawa[2], "Monzen")).setsudan).toBe(true)
	end
	expect(kyotenAt(zu, TEKI, "Monzen").kubun).toBe("Oku")
	expect(kyotenAt(zu, TEKI, "IgaHonjin").kubun).toBe("Oku")
	-- 敵は自陣の奥では切断でない
	for _, id in { "Fumoto", "Gakeshita", "Kawakami", "Gakeue", "Chufuku", "Suigen", "FumaHonjin" } do
		expect(kyotenAt(zu, TEKI, id).kubun).toBe("Hokyu")
	end
	-- 開始の占領で孤立は無い
	expect(#HeitanSetsudan.koritsuOf(zu)).toBe(0)
end)

test("どの道も途中で区分が変わらず、旧案の半径の穴ができない", function()
	for _, senryo: Senryo in { {} :: Senryo, { Fumoto = MIKATA }, { Kawabe = TEKI }, { Monzen = TEKI } } do
		local zu = zuOf(senryo)
		for _, item in Iga1Kari.HAICHI.tsunagari do
			for _, gun in { MIKATA, TEKI } do
				local kubun: string? = nil
				for step = 1, 199 do
					local hantei = at(zu, gun, HeitanSetsudan.michiTen(zu, item.a, item.b, step / 200) :: Point)
					-- 拠点の範囲の外の道の上は、その道の区分だけ
					if hantei.michi then
						expect(hantei.michi).toBe(`{item.a}-{item.b}`)
						kubun = kubun or hantei.kubun
						expect(hantei.kubun).toBe(kubun)
					end
				end
				expect(kubun ~= nil).toBe(true)
			end
		end
	end
end)

test("占領で前線が動き、奪還で元の位置へ戻る（中央）", function()
	local mae = zuOf()
	expect(kyotenAt(mae, MIKATA, "Fumoto").kubun).toBe("Zensen")
	expect(michiNaka(mae, MIKATA, "Fumoto", "Chufuku").setsudan).toBe(true)
	-- 峠のふもとを取ると、峠の中腹までが通常で、その先が切断
	local ato = zuOf({ Fumoto = MIKATA })
	expect(kyotenAt(ato, MIKATA, "Fumoto").kubun).toBe("Hokyu")
	expect(michiNaka(ato, MIKATA, "Fumoto", "Chufuku").kubun).toBe("Zensen")
	expect(kyotenAt(ato, MIKATA, "Chufuku").kubun).toBe("Zensen")
	expect(at(ato, MIKATA, koetaChokugo(ato, "Chufuku", "FumaHonjin")).setsudan).toBe(true)
	-- 奪還で戻る
	local modori = zuOf({ Fumoto = TEKI })
	expect(kyotenAt(modori, MIKATA, "Fumoto").kubun).toBe("Zensen")
	expect(michiNaka(modori, MIKATA, "Fumoto", "Chufuku").setsudan).toBe(true)
end)

test("左の筋を順に取ると、本陣が交差拠点になるまで前線が進む", function()
	local zu = zuOf({ Gakeshita = MIKATA, Gakeue = MIKATA })
	expect(kyotenAt(zu, MIKATA, "FumaHonjin").kubun).toBe("Zensen")
	expect(michiNaka(zu, MIKATA, "Gakeue", "FumaHonjin").setsudan).toBe(false)
	-- 本陣を越えた中央と右の筋は切断
	expect(michiNaka(zu, MIKATA, "FumaHonjin", "Chufuku").setsudan).toBe(true)
	expect(kyotenAt(zu, MIKATA, "Suigen").setsudan).toBe(true)
	expect(kyotenAt(zu, MIKATA, "Chufuku").setsudan).toBe(true)
end)

test(
	"川辺が敵へ戻ると、取っていた川上と水源は孤立で切断。川辺は交差拠点で通常（右の切断）",
	function()
		local zu = zuOf({ Kawakami = MIKATA, Suigen = MIKATA, Kawabe = TEKI })
		expect(kyotenAt(zu, MIKATA, "Kawabe").kubun).toBe("Zensen")
		expect(michiNaka(zu, MIKATA, "Monzen", "Kawabe").setsudan).toBe(false)
		expect(kyotenAt(zu, MIKATA, "Kawakami").kubun).toBe("Koritsu")
		expect(kyotenAt(zu, MIKATA, "Suigen").kubun).toBe("Koritsu")
		expect(michiNaka(zu, MIKATA, "Kawabe", "Kawakami").kubun).toBe("Koritsu")
		expect(michiNaka(zu, MIKATA, "Kawakami", "Suigen").setsudan).toBe(true)
		-- 取り返すと全部戻る
		local modori = zuOf({ Kawakami = MIKATA, Suigen = MIKATA })
		expect(kyotenAt(modori, MIKATA, "Kawakami").kubun).toBe("Hokyu")
		expect(kyotenAt(modori, MIKATA, "Suigen").kubun).toBe("Hokyu")
		expect(michiNaka(modori, MIKATA, "Kawakami", "Suigen").setsudan).toBe(false)
	end
)

test(
	"門前を取られると竹林と川辺が孤立で切断し、敵の側は門前まで補給（切断）",
	function()
		local zu = zuOf({ Monzen = TEKI })
		expect(kyotenAt(zu, MIKATA, "IgaHonjin").kubun).toBe("Hokyu")
		expect(kyotenAt(zu, MIKATA, "Monzen").kubun).toBe("Zensen")
		expect(kyotenAt(zu, MIKATA, "Chikurin").kubun).toBe("Koritsu")
		expect(kyotenAt(zu, MIKATA, "Kawabe").kubun).toBe("Koritsu")
		-- 竹林と川辺が味方のままなので、門前は敵の本陣からも切れていて、敵の側は孤立
		expect(kyotenAt(zu, TEKI, "Monzen").kubun).toBe("Koritsu")
		expect(kyotenAt(zu, TEKI, "Chikurin").kubun).toBe("Zensen")
	end
)

test(
	"竹林への道を塞がれても、峠のふもとを持っていれば川辺の側から迂回で補給のまま",
	function()
		local blocked = { ["Monzen-Chikurin"] = { Mikatagun = true } }
		-- 迂回なしでは孤立
		local kire = zuOf(nil, blocked)
		expect(kyotenAt(kire, MIKATA, "Chikurin").kubun).toBe("Koritsu")
		expect(michiNaka(kire, MIKATA, "Chikurin", "Fumoto").kubun).toBe("Koritsu")
		-- 峠のふもとを取ると 門前 → 川辺 → 峠のふもと → 竹林 でつながる
		local ukai = zuOf({ Fumoto = MIKATA }, blocked)
		expect(kyotenAt(ukai, MIKATA, "Chikurin").kubun).toBe("Hokyu")
		expect(michiNaka(ukai, MIKATA, "Monzen", "Chikurin").setsudan).toBe(false)
		expect(kyotenAt(ukai, MIKATA, "Gakeshita").kubun).toBe("Zensen")
	end
)

test("交差拠点は枝ごとに3つあり、1つへ絞らない（分岐）", function()
	local zu = zuOf()
	expect(HeitanSetsudan.kubunListOf(zu, MIKATA).Zensen).toEqual({ "Fumoto", "Gakeshita", "Kawakami" })
	expect(HeitanSetsudan.kubunListOf(zu, TEKI).Zensen).toEqual({ "Chikurin", "Kawabe" })
	-- 片方の枝だけ進んでも、ほかの枝の前線はそのまま
	local hidari = zuOf({ Gakeshita = MIKATA })
	expect(HeitanSetsudan.kubunListOf(hidari, MIKATA).Zensen).toEqual({ "Fumoto", "Kawakami", "Gakeue" })
end)

test(
	"交差拠点どうしの道（崖上と風魔の本陣）は切断（未定義の配置の最小案）",
	function()
		local zu = zuOf({ Chufuku = MIKATA, Fumoto = MIKATA, Gakeshita = MIKATA })
		expect(kyotenAt(zu, MIKATA, "Gakeue").kubun).toBe("Zensen")
		expect(kyotenAt(zu, MIKATA, "FumaHonjin").kubun).toBe("Zensen")
		expect(michiNaka(zu, MIKATA, "Gakeue", "FumaHonjin").kubun).toBe("Oku")
	end
)

test(
	"本陣から切れた兵糧庫は支配エリアの円の中だけ通常（両軍。範囲の外の奥の道は切断）",
	function()
		local radius = Config.ShihaiArea.Radius
		local zu = zuOf({ Kawakami = MIKATA, Kawabe = TEKI }, nil, { Kawakami = true })
		expect(kyotenAt(zu, MIKATA, "Kawakami").kubun).toBe("Hyoroko")
		expect(kyotenAt(zu, MIKATA, "Kawakami").setsudan).toBe(false)
		-- 川上（280, -330）から水源（280, -550）へのまっすぐの道。水源の円と重なる所は中心が近い水源（敵）の支配エリアなので、ちょうど半分まで
		expect(at(zu, MIKATA, { x = 280, z = -439 }).kubun).toBe("Hyoroko")
		expect(at(zu, MIKATA, { x = 280, z = -439 }).setsudan).toBe(false)
		expect(at(zu, MIKATA, { x = 280, z = -441 }).setsudan).toBe(true)
		expect(kyotenAt(zu, MIKATA, "Suigen").setsudan).toBe(true)
		-- 川上から川辺へ戻る道（経由点 (330, -130) の向き）は重ならないので、円の縁まで
		local function kawabeGawa(kyori: number): Point
			local length = math.sqrt(50 * 50 + 200 * 200)
			return { x = 280 + 50 / length * kyori, z = -330 + 200 / length * kyori }
		end
		expect(at(zu, MIKATA, kawabeGawa(radius - 1)).setsudan).toBe(false)
		expect(at(zu, MIKATA, kawabeGawa(radius + 1)).setsudan).toBe(true)
		-- 敵の側（川辺を取って切れた兵糧庫。川上とふもとを味方が持つ）
		local teki = zuOf({ Kawabe = TEKI, Kawakami = MIKATA, Fumoto = MIKATA }, nil, { Kawabe = true })
		expect(kyotenAt(teki, TEKI, "Kawabe").kubun).toBe("Hyoroko")
		-- 川辺（300, 60）から川上へ。経由点（330, -130）までの道の、円の縁の前後
		local naka = HeitanSetsudan.michiTen(teki, "Kawabe", "Kawakami", 0.2) :: Point
		expect(math.sqrt((naka.x - 300) ^ 2 + (naka.z - 60) ^ 2) <= radius).toBe(true)
		expect(at(teki, TEKI, naka).setsudan).toBe(false)
		local soto = HeitanSetsudan.michiTen(teki, "Kawabe", "Kawakami", 0.35) :: Point
		expect(math.sqrt((soto.x - 300) ^ 2 + (soto.z - 60) ^ 2) > radius).toBe(true)
		expect(at(teki, TEKI, soto).setsudan).toBe(true)
	end
)

-- 落石地点の岩の位置（iga1_kari.luau の RAKUSEKI）
test("落石の岩の位置が塞がれた道の境目になり、解除で戻る（両軍）", function()
	local R1 = { ["Monzen-Chikurin"] = { [MIKATA] = { { x = -170, z = 230 } }, [TEKI] = { { x = -170, z = 230 } } } }
	-- 敵の落石が味方の兵站線を切る。竹林は孤立し、門前から岩までが補給の側、その先が遮断の側
	local mikata = zuOf(nil, { ["Monzen-Chikurin"] = { Mikatagun = true } }, nil, R1)
	expect(kyotenAt(mikata, MIKATA, "Chikurin").kubun).toBe("Koritsu")
	-- 岩は門前から道のりの 48 % の経由点。中点の仮置きなら補給の側になる 49 % も、岩の先
	expect(at(mikata, MIKATA, HeitanSetsudan.michiTen(mikata, "Monzen", "Chikurin", 0.47) :: Point).setsudan).toBe(
		false
	)
	expect(at(mikata, MIKATA, HeitanSetsudan.michiTen(mikata, "Monzen", "Chikurin", 0.49) :: Point).setsudan).toBe(true)
	-- 味方の落石が敵の兵站線を切る。門前と竹林を敵が持ち、竹林の側が補給
	local senryo = { Monzen = TEKI, Chikurin = TEKI }
	local teki = zuOf(senryo, { ["Monzen-Chikurin"] = { Tekigun = true } }, nil, R1)
	expect(kyotenAt(teki, TEKI, "Monzen").kubun).toBe("Koritsu")
	expect(kyotenAt(teki, TEKI, "Chikurin").kubun).toBe("Hokyu")
	expect(at(teki, TEKI, HeitanSetsudan.michiTen(teki, "Monzen", "Chikurin", 0.49) :: Point).setsudan).toBe(false)
	expect(at(teki, TEKI, HeitanSetsudan.michiTen(teki, "Monzen", "Chikurin", 0.47) :: Point).setsudan).toBe(true)
	-- 岩が消えると戻る
	local kieta = zuOf(senryo)
	expect(kyotenAt(kieta, TEKI, "Monzen").kubun).toBe("Hokyu")
	expect(michiNaka(kieta, TEKI, "Monzen", "Chikurin").kubun).toBe("Hokyu")
	expect(kyotenAt(zuOf(), MIKATA, "Chikurin").kubun).toBe("Hokyu")
end)

test("敵も占領で前線が動き、奪還で戻る", function()
	-- 敵が竹林を取ると、門前までが通常で、越えると切断
	local ato = zuOf({ Chikurin = TEKI })
	expect(kyotenAt(ato, TEKI, "Chikurin").kubun).toBe("Hokyu")
	expect(michiNaka(ato, TEKI, "Chikurin", "Monzen").kubun).toBe("Zensen")
	expect(kyotenAt(ato, TEKI, "Monzen").kubun).toBe("Zensen")
	expect(at(ato, TEKI, koetaChokugo(ato, "Monzen", "IgaHonjin")).setsudan).toBe(true)
	-- 味方はふもとを取ると、敵の交差拠点どうしの道（ふもとと竹林の間に別の補給の道は無い）が切断
	local fumoto = zuOf({ Fumoto = MIKATA })
	expect(kyotenAt(fumoto, TEKI, "Fumoto").kubun).toBe("Zensen")
	expect(kyotenAt(fumoto, TEKI, "Chikurin").kubun).toBe("Zensen")
	expect(michiNaka(fumoto, TEKI, "Fumoto", "Chikurin").kubun).toBe("Oku")
	-- 奪還で開始の分類に戻る
	local modori = zuOf({ Chikurin = MIKATA, Fumoto = TEKI })
	local kaishi = zuOf()
	for _, item in Iga1Kari.HAICHI.tsunagari do
		for _, gun in { MIKATA, TEKI } do
			expect(michiNaka(modori, gun, item.a, item.b).kubun).toBe(michiNaka(kaishi, gun, item.a, item.b).kubun)
		end
	end
end)

test(
	"道の一覧の順で判定が変わらない（占領と塞ぎと兵糧庫、両軍、地図の格子）",
	function()
		local R1 = { ["Monzen-Chikurin"] = { [MIKATA] = { { x = -170, z = 230 } } } }
		for _, jotai: any in
			{
				{},
				{ senryo = { Fumoto = MIKATA } },
				{ senryo = { Monzen = TEKI } },
				{ senryo = { Chufuku = MIKATA, Fumoto = MIKATA, Gakeshita = MIKATA } },
				{ blocked = { ["Monzen-Chikurin"] = { Mikatagun = true } }, shogai = R1 },
				{ senryo = { Kawakami = MIKATA, Kawabe = TEKI }, hyoroko = { Kawakami = true } },
			}
		do
			local mae = zuOf(jotai.senryo, jotai.blocked, jotai.hyoroko, jotai.shogai)
			local ato = zuOf(jotai.senryo, jotai.blocked, jotai.hyoroko, jotai.shogai, true)
			for x = -420, 420, 21 do
				for z = -820, 580, 21 do
					for _, gun in { MIKATA, TEKI } do
						local a, b = HeitanSetsudan.hanteiAt(mae, gun, x, z), HeitanSetsudan.hanteiAt(ato, gun, x, z)
						expect(a.setsudan).toBe(b.setsudan)
						expect(a.kubun).toBe(b.kubun)
						expect(a.michi).toBe(b.michi)
					end
				end
			end
		end
	end
)

test(
	"本人の画面（18:25:58）。峠の中腹と崖上が敵軍のままなら、刃はその奥で切断、周りの敵は切断でない",
	function()
		local zu = zuOf()
		for _, id in { "Chufuku", "Gakeue" } do
			-- 刃
			local jin = kyotenAt(zu, MIKATA, id)
			expect(jin.setsudan).toBe(true)
			expect(jin.kubun).toBe("Oku")
			-- 周りの敵（その拠点の守備）
			local teki = kyotenAt(zu, TEKI, id)
			expect(teki.setsudan).toBe(false)
			expect(teki.kubun).toBe("Hokyu")
		end
		-- 手前の道も同じ
		expect(michiNaka(zu, MIKATA, "Fumoto", "Chufuku").setsudan).toBe(true)
		expect(michiNaka(zu, MIKATA, "Gakeshita", "Gakeue").setsudan).toBe(true)
		expect(michiNaka(zu, TEKI, "Fumoto", "Chufuku").setsudan).toBe(false)
		expect(michiNaka(zu, TEKI, "Gakeshita", "Gakeue").setsudan).toBe(false)
		-- 峠のふもとと崖下を取った後なら、その2つは交差拠点で刃は通常（静止画では占領を確定できない）
		local ato = zuOf({ Fumoto = MIKATA, Gakeshita = MIKATA })
		expect(kyotenAt(ato, MIKATA, "Chufuku").setsudan).toBe(false)
		expect(kyotenAt(ato, MIKATA, "Gakeue").setsudan).toBe(false)
	end
)

-- 道 item の道筋（中心 → 経由点 → 中心）から地点までの距離
local function michiKyori(item: any, x: number, z: number): number
	local ten: { Point } = { centerOf(item.a) }
	for _, point in item.keiyuten do
		table.insert(ten, point)
	end
	table.insert(ten, centerOf(item.b))
	local best = math.huge
	for index = 1, #ten - 1 do
		local from, to = ten[index], ten[index + 1]
		local ex, ez = to.x - from.x, to.z - from.z
		local t = math.clamp(((x - from.x) * ex + (z - from.z) * ez) / (ex * ex + ez * ez), 0, 1)
		best = math.min(best, math.sqrt((x - from.x - ex * t) ^ 2 + (z - from.z - ez * t) ^ 2))
	end
	return best
end

-- 拠点 id の縁の外（soto スタッド）を、道 item が縁を横切る点から縁に沿って -30 〜 30 ずらした点
local function enNoSoto(item: any, id: string, soto: number): { Point }
	local center = centerOf(id)
	local half = sizeOf(id) / 2
	local ten: { Point } = { centerOf(item.a) }
	for _, point in item.keiyuten do
		table.insert(ten, point)
	end
	table.insert(ten, centerOf(item.b))
	local tonari = if item.a == id then ten[2] else ten[#ten - 1]
	local ux, uz = tonari.x - center.x, tonari.z - center.z
	local length = math.sqrt(ux * ux + uz * uz)
	ux, uz = ux / length, uz / length
	local s =
		math.min(if ux ~= 0 then half / math.abs(ux) else math.huge, if uz ~= 0 then half / math.abs(uz) else math.huge)
	local cx, cz = center.x + ux * s, center.z + uz * s
	-- 縁の外向き（nx, nz）と、縁に沿う向き（-nz, nx）
	local nx, nz = 0, 0
	if math.abs(math.abs(cx - center.x) - half) < 1e-6 then
		nx = if cx > center.x then 1 else -1
	else
		nz = if cz > center.z then 1 else -1
	end
	local list = {}
	for zure = -30, 30 do
		table.insert(list, { x = cx + nx * soto - nz * zure, z = cz + nz * soto + nx * zure })
	end
	return list
end

-- 交差拠点 id の縁の外 1・2 スタッドで、つながる道の通れる幅（MichiShoheki.MichiHaba）の中は、到達側の道（toutatsu）なら通常、
-- 越えた側の道なら切断で、その道の判定になる。オーラ（setsudan）と 4 能力の補正は同じ値から決まり、道の一覧の順によらない。
-- 通れる幅の外の縁は未定義（PM判断 2026-11-06 07:33）なので値は決めず、順によらないことだけを見る
local function kosaEnKensa(senryo: Senryo, gun: any, id: string, toutatsu: { [string]: boolean })
	local zu = zuOf(senryo)
	local gyaku = zuOf(senryo, nil, nil, nil, true)
	expect(HeitanSetsudan.kubunOf(zu, gun, id)).toBe("Zensen")
	local haba = Config.MichiShoheki.MichiHaba / 2
	local center = centerOf(id)
	local half = sizeOf(id) / 2
	local habaNoNaka = 0
	for _, item in Iga1Kari.HAICHI.tsunagari do
		if item.a == id or item.b == id then
			local name = `{item.a}-{item.b}`
			for _, soto in { 1, 2 } do
				for _, point in enNoSoto(item, id, soto) do
					local hantei = at(zu, gun, point)
					local hantei2 = at(gyaku, gun, point)
					expect(hantei2.setsudan).toBe(hantei.setsudan)
					expect(hantei2.kubun).toBe(hantei.kubun)
					expect(hantei2.michi).toBe(hantei.michi)
					expect(#HeitanSetsudan.modifiersOf(hantei.setsudan)).toBe(if hantei.setsudan then 4 else 0)
					local shikakuNoSoto = math.abs(point.x - center.x) > half or math.abs(point.z - center.z) > half
					if shikakuNoSoto and michiKyori(item, point.x, point.z) <= haba then
						habaNoNaka += 1
						expect(hantei.michi).toBe(name)
						expect(hantei.setsudan).toBe(not toutatsu[name])
						expect(hantei.kubun).toBe(if toutatsu[name] then "Zensen" else "Oku")
					end
				end
			end
		end
	end
	expect(habaNoNaka > 0).toBe(true)
end

test(
	"本陣が交差拠点。到達側の道の通れる幅は縁の外でも通常、越えた側は縁の外から切断（中央・左・右）",
	function()
		kosaEnKensa({ Fumoto = MIKATA, Chufuku = MIKATA }, MIKATA, "FumaHonjin", { ["Chufuku-FumaHonjin"] = true })
		kosaEnKensa({ Gakeshita = MIKATA, Gakeue = MIKATA }, MIKATA, "FumaHonjin", { ["Gakeue-FumaHonjin"] = true })
		kosaEnKensa({ Kawakami = MIKATA, Suigen = MIKATA }, MIKATA, "FumaHonjin", { ["Suigen-FumaHonjin"] = true })
		-- 2 本の筋から着けば、どちらも到達側
		kosaEnKensa(
			{ Fumoto = MIKATA, Chufuku = MIKATA, Kawakami = MIKATA, Suigen = MIKATA },
			MIKATA,
			"FumaHonjin",
			{ ["Chufuku-FumaHonjin"] = true, ["Suigen-FumaHonjin"] = true }
		)
	end
)

test(
	"#179 の自動通しの点（区画の座標。本物のプレースは x+3000）。中央では x=56 は水源へ越えた側、右では到達側",
	function()
		local chuo = zuOf({ Fumoto = MIKATA, Chufuku = MIKATA })
		local migi = zuOf({ Kawakami = MIKATA, Suigen = MIKATA })
		for _, zu in { chuo, migi } do
			local naka = HeitanSetsudan.hanteiAt(zu, MIKATA, 50, -729)
			expect(naka.kyoten).toBe("FumaHonjin")
			expect(naka.setsudan).toBe(false)
		end
		-- 縁の外 1（水源の道の中心から 19.1）と、水源の道の中心の上（縁の外 5）
		for _, point in { { x = 56, z = -752 }, { x = 60, z = -729 } } do
			local kire = at(chuo, MIKATA, point)
			expect(kire.michi).toBe("Suigen-FumaHonjin")
			expect(kire.kubun).toBe("Oku")
			expect(kire.setsudan).toBe(true)
			local tsujo = at(migi, MIKATA, point)
			expect(tsujo.michi).toBe("Suigen-FumaHonjin")
			expect(tsujo.kubun).toBe("Zensen")
			expect(tsujo.setsudan).toBe(false)
		end
		-- 中腹を取る前は本陣の中も切断で、取ると通常に変わる
		local mae = zuOf({ Fumoto = MIKATA })
		expect(HeitanSetsudan.hanteiAt(mae, MIKATA, 50, -729).kubun).toBe("Oku")
		expect(HeitanSetsudan.hanteiAt(mae, MIKATA, 50, -729).setsudan).toBe(true)
	end
)

test(
	"占領の前後で交差拠点が中腹から本陣へ移り、敵も陣営を反転して同じ（門前・伊賀の本陣）",
	function()
		kosaEnKensa({ Fumoto = MIKATA }, MIKATA, "Chufuku", { ["Fumoto-Chufuku"] = true })
		kosaEnKensa({ Chikurin = TEKI }, TEKI, "Monzen", { ["Monzen-Chikurin"] = true })
		kosaEnKensa({ Kawabe = TEKI }, TEKI, "Monzen", { ["Monzen-Kawabe"] = true })
		-- 伊賀の本陣は道が 1 本だけなので、越えた側の道が無い
		kosaEnKensa({ Chikurin = TEKI, Monzen = TEKI }, TEKI, "IgaHonjin", { ["IgaHonjin-Monzen"] = true })
	end
)

-- 柵の内の帯（PM判断 2026-11-06 13:45）。道の障壁の柵は拠点の範囲の縁から KyotenYoyu 外（MichiShoheki の拠点の四角）
local SAKU = Config.MichiShoheki.KyotenYoyu

local function atSaku(zu: HeitanSetsudan.Zu, gun: any, x: number, z: number): HeitanSetsudan.Hantei
	return HeitanSetsudan.hanteiAt(zu, gun, x, z, SAKU)
end

-- 地点がどれかの道の通れる幅の中か
local function michiHabaNai(x: number, z: number): boolean
	for _, item in Iga1Kari.HAICHI.tsunagari do
		if michiKyori(item, x, z) <= Config.MichiShoheki.MichiHaba / 2 then
			return true
		end
	end
	return false
end

test(
	"風魔の本陣の柵の内の帯。中腹から着いたら、南の x=40・北の x=45 の柵に触れて戻っても通常で、越えた道の口は切断",
	function()
		local zu = zuOf({ Fumoto = MIKATA, Chufuku = MIKATA })
		local center = centerOf("FumaHonjin")
		local half = sizeOf("FumaHonjin") / 2
		-- DEV 2026-11-06 12:40 の再現（本物は x+3000）。南の柵 z -703 に触れて本陣の中 -712 へ戻る、北の柵 -817 に触れて -808 へ戻る
		for _, item in { { x = 40, z1 = -703.2, z2 = -712 }, { x = 45, z1 = -816.8, z2 = -808 } } do
			local step = if item.z2 < item.z1 then -0.1 else 0.1
			for z = item.z1, item.z2, step do
				local hantei = atSaku(zu, MIKATA, item.x, z)
				expect(hantei.setsudan).toBe(false)
				expect(hantei.kyoten).toBe("FumaHonjin")
				expect(#HeitanSetsudan.modifiersOf(hantei.setsudan)).toBe(0)
			end
			-- 障壁なしの判定（今までの帯）は、越えた側の道の切断だった
			expect(at(zu, MIKATA, { x = item.x, z = item.z1 }).setsudan).toBe(true)
		end
		-- 南北の柵沿い（帯の真ん中）を端から端まで。道の通れる幅の外は本陣の区分、中は今までどおり道（越えた水源・崖上は切断）
		local obiKazu, kuchiKazu = 0, 0
		for _, z in { center.z + half + SAKU / 2, center.z - half - SAKU / 2 } do
			for x = center.x - half - SAKU, center.x + half + SAKU, 0.5 do
				local hantei = atSaku(zu, MIKATA, x, z)
				if michiHabaNai(x, z) then
					kuchiKazu += 1
					local mae = at(zu, MIKATA, { x = x, z = z })
					expect(hantei.michi).toBe(mae.michi)
					expect(hantei.setsudan).toBe(mae.setsudan)
					expect(hantei.setsudan).toBe(hantei.michi ~= "Chufuku-FumaHonjin")
				else
					obiKazu += 1
					expect(hantei.kyoten).toBe("FumaHonjin")
					expect(hantei.kubun).toBe("Zensen")
					expect(hantei.setsudan).toBe(false)
				end
			end
		end
		expect(obiKazu > 0).toBe(true)
		expect(kuchiKazu > 0).toBe(true)
		-- 柵の外は今までどおり（越えた道）
		expect(atSaku(zu, MIKATA, 40, center.z + half + SAKU + 0.5).setsudan).toBe(true)
	end
)

test(
	"柵の内の帯は未到達なら切断のまま、占領の前後・両軍・道の一覧の順の反転で整合する",
	function()
		local center = centerOf("FumaHonjin")
		local half = sizeOf("FumaHonjin") / 2
		local minami = center.z + half + SAKU / 2
		-- 中腹を取る前は本陣が前線の先で、帯も切断。取ると通常に変わる
		local mae = zuOf({ Fumoto = MIKATA })
		local ato = zuOf({ Fumoto = MIKATA, Chufuku = MIKATA })
		expect(atSaku(mae, MIKATA, 40, minami).kubun).toBe("Oku")
		expect(atSaku(mae, MIKATA, 40, minami).setsudan).toBe(true)
		expect(atSaku(ato, MIKATA, 40, minami).setsudan).toBe(false)
		-- 敵から見ると本陣は補給で、帯も補給
		expect(atSaku(ato, TEKI, 40, minami).kubun).toBe("Hokyu")
		-- 水源から着いても、到達した本陣の帯は通常
		local migi = zuOf({ Kawakami = MIKATA, Suigen = MIKATA })
		expect(atSaku(migi, MIKATA, 40, minami).setsudan).toBe(false)
		-- 道の一覧の順の反転で同じ（どの拠点の帯も、格子の点すべて、両軍）
		for _, senryo in
			{ { Fumoto = MIKATA }, { Fumoto = MIKATA, Chufuku = MIKATA }, { Kawakami = MIKATA, Suigen = MIKATA } }
		do
			local zu = zuOf(senryo)
			local gyaku = zuOf(senryo, nil, nil, nil, true)
			for _, kyoten in Iga1Kari.HAICHI.kyoten do
				local h = kyoten.size / 2 + SAKU / 2
				for _, gun: any in { MIKATA, TEKI } do
					for d = -h, h, 3 do
						for _, point in
							{
								{ x = kyoten.x + d, z = kyoten.z + h },
								{ x = kyoten.x + d, z = kyoten.z - h },
								{ x = kyoten.x + h, z = kyoten.z + d },
								{ x = kyoten.x - h, z = kyoten.z + d },
							}
						do
							local a, b = atSaku(zu, gun, point.x, point.z), atSaku(gyaku, gun, point.x, point.z)
							expect(a.setsudan).toBe(b.setsudan)
							expect(a.kubun).toBe(b.kubun)
							expect(a.michi).toBe(b.michi)
							expect(a.kyoten).toBe(b.kyoten)
						end
					end
				end
			end
		end
	end
)
