--!strict
-- 伊賀1の仮版の実際の配置（iga1_kari.luau の位置と Haichi.luau の構成）で、兵站切断の分類（#101 の PM判断 2026-11-05 18:30。
-- src/shared/HeitanSetsudan.luau）を確かめる。左・中央・右それぞれの「通常の道・交差拠点・越えた直後・奥の拠点」と、占領による前線の移動・
-- 奪還・迂回・切断・分岐、本人の画面（18:25:58）の配置。Studio の能力値と表示の確かめの代わりにはしない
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
local function zuOf(senryo: Senryo?, blocked: { [string]: any }?, hyoroko: { [string]: boolean }?): HeitanSetsudan.Zu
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
	for _, item in haichi.tsunagari do
		local b = blocked and blocked[`{item.a}-{item.b}`]
		table.insert(michi, { kyotenA = item.a, kyotenB = item.b, keiyuten = item.keiyuten, blocked = b })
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

-- 筋ごとの「補給の拠点 → 交差拠点 → 奥の拠点」
local SUJI = {
	{ name = "左", hokyu = "Chikurin", zensen = "Gakeshita", oku = "Gakeue" },
	{ name = "中央（竹林から）", hokyu = "Chikurin", zensen = "Fumoto", oku = "Chufuku" },
	{ name = "中央（川辺から）", hokyu = "Kawabe", zensen = "Fumoto", oku = "Chufuku" },
	{ name = "右", hokyu = "Kawabe", zensen = "Kawakami", oku = "Suigen" },
}

for _, suji in SUJI do
	test(
		`開始の占領。{suji.name}の筋は 通常の道・交差拠点まで通常、越えた直後と奥の拠点は切断`,
		function()
			local zu = zuOf()
			local michi = michiNaka(zu, MIKATA, suji.hokyu, suji.zensen)
			expect(michi.kubun).toBe("Zensen")
			expect(michi.setsudan).toBe(false)
			local kyoten = kyotenAt(zu, MIKATA, suji.zensen)
			expect(kyoten.kubun).toBe("Zensen")
			expect(kyoten.setsudan).toBe(false)
			local chokugo = at(zu, MIKATA, koetaChokugo(zu, suji.zensen, suji.oku))
			expect(chokugo.kubun).toBe("Oku")
			expect(chokugo.setsudan).toBe(true)
			local oku = kyotenAt(zu, MIKATA, suji.oku)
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

test("本陣から切れた兵糧庫は範囲の中だけ通常", function()
	local zu = zuOf({ Kawakami = MIKATA, Kawabe = TEKI }, nil, { Kawakami = true })
	expect(kyotenAt(zu, MIKATA, "Kawakami").kubun).toBe("Hyoroko")
	expect(kyotenAt(zu, MIKATA, "Kawakami").setsudan).toBe(false)
	expect(michiNaka(zu, MIKATA, "Kawakami", "Suigen").setsudan).toBe(true)
	expect(kyotenAt(zu, MIKATA, "Suigen").setsudan).toBe(true)
end)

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
