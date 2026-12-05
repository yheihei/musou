--!strict
local Butai = require("./Butai")
local Config = require("./Config")
local Gundan = require("./Gundan")
local Haichi = require("./Haichi")
local Heitansen = require("./Heitansen")
local Hoshin = require("./Hoshin")
local Kosen = require("./Kosen")
local MichiShoheki = require("./MichiShoheki")
local Rakuseki = require("./Rakuseki")
local Tanki = require("./Tanki")
local Zoen = require("./Zoen")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、距離と割合を固定する
local PARAMS: Hoshin.Params = {
	Interval = 2,
	GeigekiDistance = 100,
	ShoMokuhyoDistance = 160,
	ShoMokuhyoHeiHi = 1.0,
	KyuenRate = 0.8,
	SaisetsuzokuRate = 1,
	AnzenDistance = 90,
	RidatsuTime = 6,
	TettaiGun = { Tekigun = true },
}

local function kyoten(id: string, gun: any, x: number, z: number): Hoshin.Kyoten
	return { id = id, gun = gun, x = x, z = z, taikyuRate = 1, kogeki = false }
end

-- 拠点 kyotenId の中にとどまっている部隊
local function butai(hoshin: Haichi.Hoshin, gun: any, kyotenId: string, tanto: string?): Hoshin.Butai
	return {
		id = "B",
		gun = gun,
		position = { x = 0, z = 0 },
		hoshin = hoshin,
		tanto = tanto or kyotenId,
		kyoten = kyotenId,
		mokutekiKyoten = nil,
		atKyoten = true,
	}
end

-- 配置（Haichi.luau）の拠点とつながり。ichi は拠点の中心、michi はつながりの道のり（Haichi.pairKey から引く。無ければ中心の距離）
local function fromHaichi(
	stageId: string,
	ichi: { [string]: { x: number, z: number } },
	michi: { [string]: number }?
): ({ Hoshin.Kyoten }, { Hoshin.Tsunagari })
	local haichi = Haichi.get(stageId) :: Haichi.Haichi
	local kyotenList = {}
	for _, item in haichi.kyoten do
		local at = ichi[item.id]
		local entry = kyoten(item.id, item.gun, at.x, at.z)
		entry.honjin = item.honjin
		table.insert(kyotenList, entry)
	end
	local tsunagariList: { Hoshin.Tsunagari } = {}
	for _, item in haichi.tsunagari do
		local length = if michi then michi[Haichi.pairKey(item.kyotenA, item.kyotenB)] else nil
		table.insert(tsunagariList, { kyotenA = item.kyotenA, kyotenB = item.kyotenB, length = length })
	end
	return kyotenList, tsunagariList
end

-- 試験用ステージの配置（Haichi.luau の Test）の拠点とつながり。つながりには目印の道の経由点も渡す（HoshinService と同じ）
local function shiken(): ({ Hoshin.Kyoten }, { Hoshin.Tsunagari })
	local mejirushi = (Haichi.get("Test") :: Haichi.Haichi).shikenMejirushi :: Haichi.ShikenMejirushi
	local ichi = {}
	for id, item in mejirushi.kyoten do
		ichi[id] = { x = item.x, z = item.z }
	end
	local kyotenList, tsunagariList = fromHaichi("Test", ichi)
	for _, tsunagari in tsunagariList do
		for _, michi in mejirushi.tsunagari do
			if Haichi.pairKey(michi.kyotenA, michi.kyotenB) == Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB) then
				local keiyuten = {}
				for _, point in michi.keiyuten do
					table.insert(keiyuten, { x = point.x, z = point.z })
				end
				-- 経由点は kyotenA から kyotenB の順に並べる
				if michi.kyotenA ~= tsunagari.kyotenA then
					local reversed = {}
					for index = #keiyuten, 1, -1 do
						table.insert(reversed, keiyuten[index])
					end
					keiyuten = reversed
				end
				tsunagari.keiyuten = keiyuten
			end
		end
	end
	return kyotenList, tsunagariList
end

-- 伊賀第1ステージの仮版（Haichi.luau の Iga1）の拠点とつながり。位置と道のりは配置図（docs/map/iga-1.md の仮版）の値
local function iga1(): ({ Hoshin.Kyoten }, { Hoshin.Tsunagari })
	return fromHaichi("Iga1", {
		IgaHonjin = { x = 0, z = 520 },
		Monzen = { x = 0, z = 300 },
		Chikurin = { x = -300, z = 80 },
		Kawabe = { x = 300, z = 60 },
		Fumoto = { x = 0, z = -200 },
		Gakeshita = { x = -280, z = -330 },
		Kawakami = { x = 280, z = -330 },
		Gakeue = { x = -280, z = -550 },
		Chufuku = { x = 0, z = -430 },
		Suigen = { x = 280, z = -550 },
		FumaHonjin = { x = 0, z = -760 },
	}, {
		[Haichi.pairKey("IgaHonjin", "Monzen")] = 220,
		[Haichi.pairKey("Monzen", "Chikurin")] = 382,
		[Haichi.pairKey("Monzen", "Kawabe")] = 394,
		[Haichi.pairKey("Chikurin", "Fumoto")] = 422,
		[Haichi.pairKey("Kawabe", "Fumoto")] = 397,
		[Haichi.pairKey("Chikurin", "Gakeshita")] = 418,
		[Haichi.pairKey("Kawabe", "Kawakami")] = 399,
		[Haichi.pairKey("Gakeshita", "Gakeue")] = 220,
		[Haichi.pairKey("Fumoto", "Chufuku")] = 244,
		[Haichi.pairKey("Kawakami", "Suigen")] = 220,
		[Haichi.pairKey("Gakeue", "FumaHonjin")] = 355,
		[Haichi.pairKey("Chufuku", "FumaHonjin")] = 363,
		[Haichi.pairKey("Suigen", "FumaHonjin")] = 355,
	})
end

local function find(kyotenList: { Hoshin.Kyoten }, id: string): Hoshin.Kyoten
	for _, item in kyotenList do
		if item.id == id then
			return item
		end
	end
	error(`拠点 {id} が無い`)
end

-- 拠点の所属を書き換える（制圧したことにする）
local function setGun(kyotenList: { Hoshin.Kyoten }, id: string, gun: any)
	find(kyotenList, id).gun = gun
end

-- つながりを軍 gun にとって通れなくする（落石）
local function block(tsunagariList: { Hoshin.Tsunagari }, a: string, b: string, gun: any)
	for _, item in tsunagariList do
		if Haichi.pairKey(item.kyotenA, item.kyotenB) == Haichi.pairKey(a, b) then
			item.blocked = { [gun] = true }
		end
	end
end

-- 位置を拠点の中心にした部隊（拠点の中にとどまっている）
local function butaiIn(
	kyotenList: { Hoshin.Kyoten },
	hoshin: Haichi.Hoshin,
	gun: any,
	kyotenId: string,
	tanto: string?
): Hoshin.Butai
	local item = butai(hoshin, gun, kyotenId, tanto)
	local at = find(kyotenList, kyotenId)
	item.position = { x = at.x, z = at.z }
	return item
end

-- 拠点の中にいる、部隊を失った上忍
local function joninIn(kyotenList: { Hoshin.Kyoten }, gun: any, kyotenId: string): Hoshin.Jonin
	local at = find(kyotenList, kyotenId)
	return {
		id = "ShikenJonin3",
		gun = gun,
		position = { x = at.x, z = at.z },
		kyoten = kyotenId,
		mokutekiKyoten = nil,
		atKyoten = true,
	}
end

test(
	"道のりは自分の軍の拠点からだけ先へ延び、相手の軍の拠点には入るが先へは進まない",
	function()
		local kyotenList = {
			kyoten("A", "Mikatagun", 0, 0),
			kyoten("B", "Mikatagun", 100, 0),
			kyoten("C", "Tekigun", 200, 0),
			kyoten("D", "Tekigun", 300, 0),
		}
		local reach = Hoshin.reach(kyotenList, {
			{ kyotenA = "A", kyotenB = "B" },
			{ kyotenA = "B", kyotenB = "C" },
			{ kyotenA = "C", kyotenB = "D" },
		}, "Mikatagun", "A")
		expect(reach.A).toEqual({ distance = 0, next = nil })
		expect(reach.B).toEqual({ distance = 100, next = "B" })
		expect(reach.C).toEqual({ distance = 200, next = "B" })
		expect(reach.D).toBe(nil)
	end
)

test("出発する拠点は相手の軍の拠点でも先へ進める", function()
	local kyotenList = {
		kyoten("A", "Tekigun", 0, 0),
		kyoten("B", "Mikatagun", 100, 0),
	}
	local reach = Hoshin.reach(kyotenList, { { kyotenA = "A", kyotenB = "B" } }, "Mikatagun", "A")
	expect(reach.B).toEqual({ distance = 100, next = "B" })
end)

test("その軍が通れないつながりは通らず、道のりを渡されたらそれで測る", function()
	local kyotenList = {
		kyoten("A", "Mikatagun", 0, 0),
		kyoten("B", "Mikatagun", 100, 0),
		kyoten("C", "Mikatagun", 50, 80),
	}
	local tsunagariList: { Hoshin.Tsunagari } = {
		{ kyotenA = "A", kyotenB = "B", blocked = { Mikatagun = true } },
		{ kyotenA = "A", kyotenB = "C", length = 120 },
		{ kyotenA = "C", kyotenB = "B", length = 130 },
	}
	local reach = Hoshin.reach(kyotenList, tsunagariList, "Mikatagun", "A")
	expect(reach.B).toEqual({ distance = 250, next = "C" })
	local other = Hoshin.reach(kyotenList, tsunagariList, "Tekigun", "A")
	expect(other.B).toEqual({ distance = 100, next = "B" })
end)

test(
	"試験用ステージの攻略の部隊は、つながりの先の一番近い相手の拠点を目指す",
	function()
		local kyotenList, tsunagariList = shiken()
		local teki = Hoshin.decide(butai("Koryaku", "Tekigun", "Chuo"), kyotenList, tsunagariList, {}, PARAMS)
		expect(teki).toEqual({
			kind = "Kyoten",
			kyoten = "Nishi",
			next = "Nishi",
			butai = nil,
			position = nil,
			riyu = "Koryaku",
		})
		local mikata = Hoshin.decide(butai("Koryaku", "Mikatagun", "Nishi"), kyotenList, tsunagariList, {}, PARAMS)
		expect(mikata.kyoten).toBe("Chuo")
		expect(mikata.next).toBe("Chuo")
		expect(mikata.riyu).toBe("Koryaku")
	end
)

test("攻略は相手の軍の拠点を越えた先を目指さない", function()
	-- C は A から真っすぐなら近いが、つながりでは相手の軍の B の先にある
	local kyotenList = {
		kyoten("A", "Mikatagun", 0, 0),
		kyoten("B", "Tekigun", 300, 0),
		kyoten("C", "Tekigun", 0, 100),
	}
	local decision = Hoshin.decide(butai("Koryaku", "Mikatagun", "A"), kyotenList, {
		{ kyotenA = "A", kyotenB = "B" },
		{ kyotenA = "B", kyotenB = "C" },
	}, {}, PARAMS)
	expect(decision.kyoten).toBe("B")
end)

test("攻略は塞がれたつながりを避け、自分の軍の拠点を回って向かう", function()
	local kyotenList = {
		kyoten("A", "Mikatagun", 0, 0),
		kyoten("M", "Mikatagun", 0, 200),
		kyoten("T", "Tekigun", 200, 0),
	}
	local decision = Hoshin.decide(butai("Koryaku", "Mikatagun", "A"), kyotenList, {
		{ kyotenA = "A", kyotenB = "T", blocked = { Mikatagun = true } },
		{ kyotenA = "A", kyotenB = "M" },
		{ kyotenA = "M", kyotenB = "T" },
	}, {}, PARAMS)
	expect(decision).toEqual({
		kind = "Kyoten",
		kyoten = "T",
		next = "M",
		butai = nil,
		position = nil,
		riyu = "Koryaku",
	})
end)

test("攻略の部隊が相手の軍の拠点に着いたら、落とすまでそこにとどまる", function()
	local kyotenList, tsunagariList = shiken()
	local decision =
		Hoshin.decide(butai("Koryaku", "Mikatagun", "Chuo", "Nishi"), kyotenList, tsunagariList, {}, PARAMS)
	expect(decision).toEqual({
		kind = "Kyoten",
		kyoten = "Chuo",
		next = nil,
		butai = nil,
		position = nil,
		riyu = "Koryaku",
	})
end)

test("攻略で目指せる相手の拠点が無ければ、担当の拠点へ戻る", function()
	local kyotenList = {
		kyoten("A", "Mikatagun", 0, 0),
		kyoten("B", "Mikatagun", 100, 0),
		kyoten("T", "Tekigun", 500, 0),
	}
	local decision = Hoshin.decide(butai("Koryaku", "Mikatagun", "B", "A"), kyotenList, {
		{ kyotenA = "A", kyotenB = "B" },
	}, {}, PARAMS)
	expect(decision).toEqual({
		kind = "Kyoten",
		kyoten = "A",
		next = "A",
		butai = nil,
		position = nil,
		riyu = "Kikan",
	})
end)

test(
	"防衛の部隊は、担当の拠点に近づいた相手の部隊のうち拠点に一番近いものを迎え撃つ",
	function()
		local kyotenList = { kyoten("A", "Tekigun", 0, 0) }
		local tekiList: { Hoshin.Teki } = {
			{ id = "Far", gun = "Mikatagun", position = { x = 90, z = 0 } },
			{ id = "Near", gun = "Mikatagun", position = { x = 0, z = 60 } },
			{ id = "Ally", gun = "Tekigun", position = { x = 10, z = 0 } },
			{ id = "Outside", gun = "Mikatagun", position = { x = 101, z = 0 } },
		}
		local decision = Hoshin.decide(butai("Boei", "Tekigun", "A"), kyotenList, {}, tekiList, PARAMS)
		expect(decision).toEqual({
			kind = "Butai",
			kyoten = nil,
			next = nil,
			butai = "Near",
			position = { x = 0, z = 60 },
			riyu = "Geigeki",
		})
	end
)

test("防衛の部隊は、近づいた相手がいなければ担当の拠点へ戻ってとどまる", function()
	local kyotenList = {
		kyoten("A", "Tekigun", 0, 0),
		kyoten("B", "Tekigun", 200, 0),
	}
	local tekiList: { Hoshin.Teki } = {
		{ id = "Outside", gun = "Mikatagun", position = { x = 150, z = 0 } },
	}
	local tsunagariList = { { kyotenA = "A", kyotenB = "B" } }
	local away = Hoshin.decide(butai("Boei", "Tekigun", "B", "A"), kyotenList, tsunagariList, tekiList, PARAMS)
	expect(away).toEqual({ kind = "Kyoten", kyoten = "A", next = "A", butai = nil, position = nil, riyu = "Kikan" })
	local home = Hoshin.decide(butai("Boei", "Tekigun", "A"), kyotenList, tsunagariList, tekiList, PARAMS)
	expect(home).toEqual({ kind = "Kyoten", kyoten = "A", next = nil, butai = nil, position = nil, riyu = "Shubi" })
end)

test(
	"救援の部隊は、耐久が減って攻められている自分の軍の拠点のうち、道のりが一番近い拠点へ向かう",
	function()
		local kyotenList = {
			kyoten("Home", "Mikatagun", 0, 0),
			kyoten("Damaged", "Mikatagun", 100, 0),
			kyoten("Attacked", "Mikatagun", 0, 100),
			kyoten("Both", "Mikatagun", 0, 300),
			kyoten("Both2", "Mikatagun", 0, 400),
		}
		kyotenList[2].taikyuRate = 0.5
		kyotenList[3].kogeki = true
		kyotenList[4].taikyuRate = 0.8
		kyotenList[4].kogeki = true
		kyotenList[5].taikyuRate = 0.1
		kyotenList[5].kogeki = true
		local tsunagariList = {
			{ kyotenA = "Home", kyotenB = "Damaged" },
			{ kyotenA = "Home", kyotenB = "Attacked" },
			{ kyotenA = "Attacked", kyotenB = "Both" },
			{ kyotenA = "Both", kyotenB = "Both2" },
		}
		local decision = Hoshin.decide(butai("Kyuen", "Mikatagun", "Home"), kyotenList, tsunagariList, {}, PARAMS)
		expect(decision).toEqual({
			kind = "Kyoten",
			kyoten = "Both",
			next = "Attacked",
			butai = nil,
			position = nil,
			riyu = "Kyuen",
		})
	end
)

test(
	"救援が要る拠点は、自分の軍の拠点で、耐久が KyuenRate 以下に減り、攻める軍が範囲の中にいるもの",
	function()
		local function state(gun: any, taikyuRate: number, kogeki: boolean)
			return { gun = gun, taikyuRate = taikyuRate, kogeki = kogeki }
		end
		expect(Hoshin.needsKyuen(state("Mikatagun", 0.8, true), "Mikatagun", PARAMS)).toBe(true)
		expect(Hoshin.needsKyuen(state("Mikatagun", 0.1, true), "Mikatagun", PARAMS)).toBe(true)
		-- 耐久が割合より多い、攻める軍がいない、相手の軍の拠点、どちらにも属さない拠点は救援が要らない
		expect(Hoshin.needsKyuen(state("Mikatagun", 0.81, true), "Mikatagun", PARAMS)).toBe(false)
		expect(Hoshin.needsKyuen(state("Mikatagun", 0.5, false), "Mikatagun", PARAMS)).toBe(false)
		expect(Hoshin.needsKyuen(state("Tekigun", 0.5, true), "Mikatagun", PARAMS)).toBe(false)
		expect(Hoshin.needsKyuen(state(nil, 0.5, true), "Mikatagun", PARAMS)).toBe(false)
		expect(Hoshin.needsKyuen(state("Tekigun", 0.5, true), "Tekigun", PARAMS)).toBe(true)
	end
)

test("救援の部隊は、向かう拠点が無ければ担当の拠点にとどまる", function()
	local kyotenList = {
		kyoten("Home", "Mikatagun", 0, 0),
		kyoten("Teki", "Tekigun", 100, 0),
	}
	kyotenList[2].taikyuRate = 0.1
	kyotenList[2].kogeki = true
	local decision = Hoshin.decide(
		butai("Kyuen", "Mikatagun", "Home"),
		kyotenList,
		{ { kyotenA = "Home", kyotenB = "Teki" } },
		{},
		PARAMS
	)
	expect(decision).toEqual({
		kind = "Kyoten",
		kyoten = "Home",
		next = nil,
		butai = nil,
		position = nil,
		riyu = "Shubi",
	})
end)

test(
	"防衛の部隊は、担当の拠点を相手の軍に取られたら奪回に向かい、中で攻め続ける（帰還・守備・迎撃と書かない）。"
		.. "取り返したら今までどおり守る",
	function()
		-- 伊賀1で峠のふもとを味方軍に取られた Teki2（防衛）。#102 の 10/28 08:14 の報告で、前は外で「帰還 → 峠のふもと」、
		-- 中で「守備」、中に味方軍の守備がいれば「迎撃」だった（PM判断 2026-10-28 09:45 の1）
		local kyotenList, tsunagariList = iga1()
		setGun(kyotenList, "Fumoto", "Mikatagun")
		local shubi = { { id = "FumotoShubi", gun = "Mikatagun" :: any, position = { x = 0, z = -200 } } }
		-- 風魔の本陣から峠のふもとへ向かう道の途中
		local soto = butai("Boei", "Tekigun", "FumaHonjin", "Fumoto")
		soto.atKyoten = false
		soto.mokutekiKyoten = "Fumoto"
		soto.position = { x = 0, z = -400 }
		local naka = butaiIn(kyotenList, "Boei", "Tekigun", "Fumoto")
		for _, tekiList in { {}, shubi } do
			expect(Hoshin.decide(soto, kyotenList, tsunagariList, tekiList, PARAMS)).toEqual({
				kind = "Kyoten",
				kyoten = "Fumoto",
				next = "Fumoto",
				butai = nil,
				position = nil,
				riyu = "Dakkai",
			})
			expect(Hoshin.decide(naka, kyotenList, tsunagariList, tekiList, PARAMS)).toEqual({
				kind = "Kyoten",
				kyoten = "Fumoto",
				next = nil,
				butai = nil,
				position = nil,
				riyu = "Dakkai",
			})
		end
		-- 風魔の本陣の中からも、峠のふもとへ奪回に向かう
		local honjin = butaiIn(kyotenList, "Boei", "Tekigun", "FumaHonjin", "Fumoto")
		local fromHonjin = Hoshin.decide(honjin, kyotenList, tsunagariList, {}, PARAMS)
		expect(fromHonjin.kyoten).toBe("Fumoto")
		expect(fromHonjin.next).toBe("Chufuku")
		expect(fromHonjin.riyu).toBe("Dakkai")
		-- 味方軍の防衛の部隊も同じ（川辺を敵軍に取られたら、門前から奪回に向かう）
		setGun(kyotenList, "Kawabe", "Tekigun")
		local mikata = Hoshin.decide(
			butaiIn(kyotenList, "Boei", "Mikatagun", "Monzen", "Kawabe"),
			kyotenList,
			tsunagariList,
			{},
			PARAMS
		)
		expect(mikata.kyoten).toBe("Kawabe")
		expect(mikata.next).toBe("Kawabe")
		expect(mikata.riyu).toBe("Dakkai")
		-- 取り返したら、今までどおり中で守り、近づいた相手を迎え撃つ
		setGun(kyotenList, "Fumoto", "Tekigun")
		expect(Hoshin.decide(naka, kyotenList, tsunagariList, {}, PARAMS).riyu).toBe("Shubi")
		local geigeki = Hoshin.decide(naka, kyotenList, tsunagariList, shubi, PARAMS)
		expect(geigeki.kind).toBe("Butai")
		expect(geigeki.riyu).toBe("Geigeki")
		expect(Hoshin.decide(soto, kyotenList, tsunagariList, {}, PARAMS).riyu).toBe("Kikan")
	end
)

test(
	"救援の部隊も、担当の拠点を相手の軍に取られたら奪回に向かう。救援が要る自分の軍の拠点があれば、そちらが先",
	function()
		local kyotenList, tsunagariList = iga1()
		setGun(kyotenList, "Fumoto", "Mikatagun")
		local item = butaiIn(kyotenList, "Kyuen", "Tekigun", "FumaHonjin", "Fumoto")
		local dakkai = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(dakkai.kyoten).toBe("Fumoto")
		expect(dakkai.next).toBe("Chufuku")
		expect(dakkai.riyu).toBe("Dakkai")
		local kawakami = find(kyotenList, "Kawakami")
		kawakami.taikyuRate = 0.5
		kawakami.kogeki = true
		local kyuen = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(kyuen.kyoten).toBe("Kawakami")
		expect(kyuen.riyu).toBe("Kyuen")
	end
)

test(
	"取られた担当の拠点へたどれなければ、取られた拠点のそばの相手を迎え撃たずに、道のりが一番近い自分の軍の拠点へ下がる",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 峠の中腹と風魔の本陣の間の道を落石で塞ぐ。崖下・川上・竹林・川辺は伊賀のまま、峠のふもとも伊賀に取られている
		setGun(kyotenList, "Fumoto", "Mikatagun")
		setGun(kyotenList, "Gakeshita", "Mikatagun")
		setGun(kyotenList, "Kawakami", "Mikatagun")
		block(tsunagariList, "Chufuku", "FumaHonjin", "Tekigun")
		local teki = { { id = "FumotoShubi", gun = "Mikatagun" :: any, position = { x = 0, z = -200 } } }
		local item = butai("Boei", "Tekigun", "FumaHonjin", "Fumoto")
		item.atKyoten = false
		item.position = { x = 0, z = -680 }
		local decision = Hoshin.decide(item, kyotenList, tsunagariList, teki, PARAMS)
		expect(decision).toEqual({
			kind = "Kyoten",
			kyoten = "FumaHonjin",
			next = "FumaHonjin",
			butai = nil,
			position = nil,
			riyu = "Kikan",
		})
	end
)

test(
	"奪回の部隊も攻略の部隊と同じ兵站の決まりが先: 敵軍は後方を失えば突破か経路なしで待ち、後方が戻れば奪回に戻る。"
		.. "味方軍は孤立すれば再接続か戦力不足で待つ（取られた拠点に居座らない）",
	function()
		local kyotenList, tsunagariList = shiken()
		-- 試験用ステージの Teki2（防衛、担当の拠点は東）。東を味方軍に取られた
		setGun(kyotenList, "Higashi", "Mikatagun")
		local chuo = butaiIn(kyotenList, "Boei", "Tekigun", "Chuo", "Higashi")
		local first = Hoshin.decide(chuo, kyotenList, tsunagariList, {}, PARAMS)
		expect(first.kyoten).toBe("Higashi")
		expect(first.next).toBe("Higashi")
		expect(first.riyu).toBe("Dakkai")
		local naka = butaiIn(kyotenList, "Boei", "Tekigun", "Higashi")
		naka.prevKyoten = "Chuo"
		naka.previous = first
		local staying = Hoshin.decide(naka, kyotenList, tsunagariList, {}, PARAMS)
		expect(staying.next).toBe(nil)
		expect(staying.riyu).toBe("Dakkai")
		-- 中央も取られて後方を失った。東に居座らず、帰り道を開く中央を突破する（前は東で守備のまま）
		setGun(kyotenList, "Chuo", "Mikatagun")
		naka.previous = staying
		local toppa = Hoshin.decide(naka, kyotenList, tsunagariList, {}, PARAMS)
		expect(toppa).toEqual({
			kind = "Kyoten",
			kyoten = "Chuo",
			next = "Chuo",
			butai = nil,
			position = nil,
			riyu = "Toppa",
			tettai = true,
			semesaki = "Higashi",
		})
		-- 中央に着いて攻めている間は突破の続き
		local inChuo = butaiIn(kyotenList, "Boei", "Tekigun", "Chuo", "Higashi")
		inChuo.prevKyoten = "Higashi"
		inChuo.previous = toppa
		local tsuzuki = Hoshin.decide(inChuo, kyotenList, tsunagariList, {}, PARAMS)
		expect(tsuzuki.riyu).toBe("Toppa")
		expect(tsuzuki.kyoten).toBe("Chuo")
		expect(tsuzuki.next).toBe(nil)
		-- 中央を取り返したら、つながった中央から東の奪回に戻り、東の中では奪回のまま（同じ拠点の間を行き来しない）
		setGun(kyotenList, "Chuo", "Tekigun")
		inChuo.previous = tsuzuki
		local again = Hoshin.decide(inChuo, kyotenList, tsunagariList, {}, PARAMS)
		expect(again.kyoten).toBe("Higashi")
		expect(again.next).toBe("Higashi")
		expect(again.riyu).toBe("Dakkai")
		expect(again.tettai).toBe(nil)
		naka.previous = again
		expect(Hoshin.decide(naka, kyotenList, tsunagariList, {}, PARAMS).riyu).toBe("Dakkai")

		-- 帰り道を開く拠点も無ければ（中央と西から敵本陣への道も塞がれた）経路なしで待ち、後方が戻れば攻略でなく奪回で攻め続ける
		local machiList, machiTsunagari = shiken()
		setGun(machiList, "Higashi", "Mikatagun")
		setGun(machiList, "Chuo", "Mikatagun")
		block(machiTsunagari, "Chuo", "TekiHonjin", "Tekigun")
		block(machiTsunagari, "Nishi", "TekiHonjin", "Tekigun")
		local machi = butaiIn(machiList, "Boei", "Tekigun", "Higashi")
		machi.prevKyoten = "Chuo"
		local keiroNashi = Hoshin.decide(machi, machiList, machiTsunagari, {}, PARAMS)
		expect(keiroNashi.kind).toBe("Stay")
		expect(keiroNashi.riyu).toBe("KeiroNashi")
		expect(keiroNashi.tettai).toBe(true)
		expect(keiroNashi.semesaki).toBe("Higashi")
		setGun(machiList, "Chuo", "Tekigun")
		local _, akeTsunagari = shiken()
		block(akeTsunagari, "Nishi", "TekiHonjin", "Tekigun")
		machi.previous = keiroNashi
		local modori = Hoshin.decide(machi, machiList, akeTsunagari, {}, PARAMS)
		expect(modori.kind).toBe("Kyoten")
		expect(modori.kyoten).toBe("Higashi")
		expect(modori.next).toBe(nil)
		expect(modori.riyu).toBe("Dakkai")
		expect(modori.tettai).toBe(nil)

		-- 味方軍の防衛の部隊（担当の拠点は西）。西を敵軍に取られ、中にいる間に本陣との間を塞がれて孤立した
		local mikataList, mikataTsunagari = shiken()
		setGun(mikataList, "Nishi", "Tekigun")
		block(mikataTsunagari, "Nishi", "MikataHonjin", "Mikatagun")
		local mikata = butaiIn(mikataList, "Boei", "Mikatagun", "Nishi")
		mikata.heisu = 30
		local saisetsuzoku = Hoshin.decide(mikata, mikataList, mikataTsunagari, {}, PARAMS)
		expect(saisetsuzoku.kyoten).toBe("Chuo")
		expect(saisetsuzoku.riyu).toBe("Saisetsuzoku")
		-- 中央の守備が多くて攻められなければ、戦力不足で待つ（下がれる自分の軍の拠点も無い）
		find(mikataList, "Chuo").shubiHeisu = 60
		local senryoku = Hoshin.decide(mikata, mikataList, mikataTsunagari, {}, PARAMS)
		expect(senryoku.kind).toBe("Stay")
		expect(senryoku.riyu).toBe("Senryoku")
	end
)

test(
	"増援を待つ防衛の上忍も、担当の拠点を取られたら奪回に向かい、動きのコードと詳細の2行目は「奪回 → {拠点}」になる",
	function()
		local ButaiJotai = require("./ButaiJotai")
		local kyotenList, tsunagariList = iga1()
		setGun(kyotenList, "Fumoto", "Mikatagun")
		local boei: Hoshin.TankiHoshin = { hoshin = "Boei", tanto = "Fumoto" }
		local teki = { { id = "FumotoShubi", gun = "Mikatagun" :: any, position = { x = 0, z = -200 } } }
		for _, case in
			{
				{ from = "FumaHonjin", next = "Chufuku" :: string? },
				{ from = "Fumoto", next = nil :: string? },
			}
		do
			for _, tekiList in { {}, teki } do
				local decision = Hoshin.decideTanki(
					joninIn(kyotenList, "Tekigun", case.from),
					"Zoen",
					nil,
					kyotenList,
					tsunagariList,
					tekiList,
					PARAMS,
					boei
				)
				expect(decision.kind).toBe("Kyoten")
				expect(decision.kyoten).toBe("Fumoto")
				expect(decision.next).toBe(case.next)
				expect(decision.riyu).toBe("Dakkai")
				local jotai = ButaiJotai.joninJotaiCodeOf(decision.riyu)
				expect(jotai).toBe("Dakkai")
				local text = ButaiJotai.joninShosaiOf({
					name = "上忍2",
					jotai = jotai,
					riyu = decision.riyu,
					ikisaki = "峠のふもと",
					health = 300,
					gundan = { yobihei = 25, zanheiryoku = 30, jotai = "Zoen" },
				})
				expect(text.jotai).toBe("奪回 → 峠のふもと")
				expect(text.taiki).toBe(false)
			end
		end
	end
)

test(
	"相手の拠点の中で攻め続ける攻略の部隊と単騎の上忍の詳細の2行目は「攻略 → {拠点}」、"
		.. "経路なし・戦力不足で待つ部隊は待つ理由のまま",
	function()
		-- #102 の PM判断 2026-10-28 11:45。判断を、サーバーが複製する形（中にとどまれば目的地が無いので待機、理由は判断の理由、
		-- 目指す拠点は判断の拠点の名前。HoshinService の decideButai・applyTanki）にして2行目を作る
		local ButaiJotai = require("./ButaiJotai")
		local names =
			{ MikataHonjin = "味方本陣", Nishi = "西", Chuo = "中央", Higashi = "東", TekiHonjin = "敵本陣" }
		local function butaiJotai(decision: Hoshin.Decision, name: string): string?
			local kyotenId = if decision.kind == "Kyoten" then decision.kyoten else nil
			return ButaiJotai.shosaiOf({
				name = name,
				jotai = if decision.next then "Shingun" else "Taiki",
				junban = false,
				fukuhei = false,
				ikisaki = if decision.next then names[decision.next] else nil,
				geigeki = false,
				heisu = 30,
				kusen = false,
				owari = false,
				shiki = 50,
				joninHealth = 540,
				riyu = decision.riyu,
				mokuhyo = if kyotenId then names[kyotenId] else nil,
			}).jotai
		end
		local kyotenList, tsunagariList = shiken()
		-- 試験用ステージの Mikata1（攻略）が西から中央へ向かう間と、中央の中にとどまって攻める間（前は中で「待機」）
		local nishi = butaiIn(kyotenList, "Koryaku", "Mikatagun", "Nishi")
		nishi.heisu = 30
		local mukau = Hoshin.decide(nishi, kyotenList, tsunagariList, {}, PARAMS)
		expect(mukau.kyoten).toBe("Chuo")
		expect(mukau.next).toBe("Chuo")
		expect(butaiJotai(mukau, "上忍3の部隊")).toBe("攻略 → 中央")
		local chuo = butaiIn(kyotenList, "Koryaku", "Mikatagun", "Chuo", "Nishi")
		chuo.prevKyoten = "Nishi"
		chuo.heisu = 30
		chuo.previous = mukau
		local seme = Hoshin.decide(chuo, kyotenList, tsunagariList, {}, PARAMS)
		expect(seme.kind).toBe("Kyoten")
		expect(seme.kyoten).toBe("Chuo")
		expect(seme.next).toBe(nil)
		expect(seme.riyu).toBe("Koryaku")
		expect(butaiJotai(seme, "上忍3の部隊")).toBe("攻略 → 中央")
		-- 敵軍の Teki1（攻略）が西の中で攻める間も同じ
		local teki = butaiIn(kyotenList, "Koryaku", "Tekigun", "Nishi", "Chuo")
		teki.prevKyoten = "Chuo"
		teki.heisu = 30
		local tekiSeme = Hoshin.decide(teki, kyotenList, tsunagariList, {}, PARAMS)
		expect(tekiSeme.kyoten).toBe("Nishi")
		expect(tekiSeme.next).toBe(nil)
		expect(tekiSeme.riyu).toBe("Koryaku")
		expect(butaiJotai(tekiSeme, "上忍1の部隊")).toBe("攻略 → 西")
		-- 部隊を失って単騎で突撃する敵将1も、西の中で攻める間は「攻略 → 西」（前から同じ。HoshinService.applyTanki が中にいても
		-- 拠点の名前を渡す）
		local jonin = joninIn(kyotenList, "Tekigun", "Nishi")
		jonin.prevKyoten = "Chuo"
		local tanki = Hoshin.decideTanki(jonin, "Totsugeki", nil, kyotenList, tsunagariList, {}, PARAMS)
		expect(tanki.kind).toBe("Kyoten")
		expect(tanki.kyoten).toBe("Nishi")
		expect(tanki.next).toBe(nil)
		expect(tanki.riyu).toBe("Koryaku")
		local joninText = ButaiJotai.joninShosaiOf({
			name = "上忍1",
			jotai = ButaiJotai.joninJotaiCodeOf(tanki.riyu),
			riyu = tanki.riyu,
			ikisaki = names[tanki.kyoten :: string],
			health = 300,
			gundan = { yobihei = 0, zanheiryoku = 0, jotai = "Totsugeki" },
		})
		expect(joninText.jotai).toBe("攻略 → 西")
		expect(joninText.taiki).toBe(false)

		-- 西の中の Teki1 が後方の中央を取られ、中央と西から敵本陣への道も塞がれた。攻め先の中でも経路なしで待つので、
		-- 「待機（帰り道なし）」のまま
		local machiList, machiTsunagari = shiken()
		setGun(machiList, "Chuo", "Mikatagun")
		block(machiTsunagari, "Chuo", "TekiHonjin", "Tekigun")
		block(machiTsunagari, "Nishi", "TekiHonjin", "Tekigun")
		local machi = butaiIn(machiList, "Koryaku", "Tekigun", "Nishi", "Chuo")
		machi.prevKyoten = "Chuo"
		machi.heisu = 30
		local keiroNashi = Hoshin.decide(machi, machiList, machiTsunagari, {}, PARAMS)
		expect(keiroNashi.kind).toBe("Stay")
		expect(keiroNashi.riyu).toBe("KeiroNashi")
		expect(keiroNashi.semesaki).toBe("Nishi")
		expect(butaiJotai(keiroNashi, "上忍1の部隊")).toBe("待機（帰り道なし）")

		-- 西の Mikata1 が本陣との間を塞がれて孤立し、つなぎ直す中央の守備より兵が少ない。西で戦力不足で待つので「待機（戦力不足）」のまま
		local senryokuList, senryokuTsunagari = shiken()
		block(senryokuTsunagari, "MikataHonjin", "Nishi", "Mikatagun")
		find(senryokuList, "Chuo").shubiHeisu = 10
		local yowai = butaiIn(senryokuList, "Koryaku", "Mikatagun", "Nishi")
		yowai.heisu = 5
		local senryoku = Hoshin.decide(yowai, senryokuList, senryokuTsunagari, {}, PARAMS)
		expect(senryoku.kyoten).toBe("Nishi")
		expect(senryoku.next).toBe(nil)
		expect(senryoku.riyu).toBe("Senryoku")
		expect(butaiJotai(senryoku, "上忍3の部隊")).toBe("待機（戦力不足）")
	end
)

test(
	"救援が要る自分の軍の拠点の中で救援を続ける部隊の詳細の2行目は「救援 → {拠点}」、"
		.. "救援が終わった後は判断が替えた守備・帰還で書く",
	function()
		-- #102 の PM判断 2026-10-28 13:45 の4。判断を、サーバーが複製する形（中にとどまれば目的地が無いので待機、理由は判断の理由、
		-- 目指す拠点は判断の拠点の名前。HoshinService の decideButai）にして2行目を作る
		local ButaiJotai = require("./ButaiJotai")
		local names =
			{ MikataHonjin = "味方本陣", Nishi = "西", Chuo = "中央", Higashi = "東", TekiHonjin = "敵本陣" }
		local function butaiJotai(decision: Hoshin.Decision, name: string): string?
			local kyotenId = if decision.kind == "Kyoten" then decision.kyoten else nil
			return ButaiJotai.shosaiOf({
				name = name,
				jotai = if decision.next then "Shingun" else "Taiki",
				junban = false,
				fukuhei = false,
				ikisaki = if decision.next then names[decision.next] else nil,
				geigeki = false,
				heisu = 30,
				kusen = false,
				owari = false,
				shiki = 50,
				joninHealth = 600,
				riyu = decision.riyu,
				mokuhyo = if kyotenId then names[kyotenId] else nil,
			}).jotai
		end
		-- 試験用ステージの Teki2 を救援（担当の拠点は東）にし、中央の耐久を半分に減らして攻める軍がいることにする（窓口の
		-- SetHoshin Teki2 Kyuen Higashi・SetKyotenTaikyu Chuo 30 と、中央の中のプレイヤー）
		local kyotenList, tsunagariList = shiken()
		local chuo = find(kyotenList, "Chuo")
		chuo.taikyuRate = 0.5
		chuo.kogeki = true
		local higashi = butaiIn(kyotenList, "Kyuen", "Tekigun", "Higashi")
		local mukau = Hoshin.decide(higashi, kyotenList, tsunagariList, {}, PARAMS)
		expect(mukau.kyoten).toBe("Chuo")
		expect(mukau.next).toBe("Chuo")
		expect(mukau.riyu).toBe("Kyuen")
		expect(butaiJotai(mukau, "上忍2の部隊")).toBe("救援 → 中央")
		-- 中央に着いて、中にとどまって救援を続ける間（前は「待機」）
		local naka = butaiIn(kyotenList, "Kyuen", "Tekigun", "Chuo", "Higashi")
		naka.prevKyoten = "Higashi"
		naka.previous = mukau
		local kyuen = Hoshin.decide(naka, kyotenList, tsunagariList, {}, PARAMS)
		expect(kyuen.kind).toBe("Kyoten")
		expect(kyuen.kyoten).toBe("Chuo")
		expect(kyuen.next).toBe(nil)
		expect(kyuen.riyu).toBe("Kyuen")
		expect(butaiJotai(kyuen, "上忍2の部隊")).toBe("救援 → 中央")

		-- 中央の耐久が戻って救援が要らなくなった（SetKyotenTaikyu Chuo 60）。判断は救援を返さず、担当の東へ帰還する
		chuo.taikyuRate = 1
		naka.previous = kyuen
		local owari = Hoshin.decide(naka, kyotenList, tsunagariList, {}, PARAMS)
		expect(owari.kyoten).toBe("Higashi")
		expect(owari.next).toBe("Higashi")
		expect(owari.riyu).toBe("Kikan")
		expect(butaiJotai(owari, "上忍2の部隊")).toBe("帰還 → 東")
		-- 担当の拠点が中央なら、救援が終わった後も中央にとどまる守備（救援と書かない）
		local tanto = butaiIn(kyotenList, "Kyuen", "Tekigun", "Chuo")
		tanto.previous = kyuen
		local shubi = Hoshin.decide(tanto, kyotenList, tsunagariList, {}, PARAMS)
		expect(shubi.kyoten).toBe("Chuo")
		expect(shubi.next).toBe(nil)
		expect(shubi.riyu).toBe("Shubi")
		expect(butaiJotai(shubi, "上忍2の部隊")).toBe("守備（中央）")
		-- 攻める軍が中央からいなくなっても（プレイヤーが離れた）同じ
		chuo.taikyuRate = 0.5
		chuo.kogeki = false
		expect(Hoshin.decide(tanto, kyotenList, tsunagariList, {}, PARAMS).riyu).toBe("Shubi")
		-- 救援がまた要るようになれば、同じ拠点の中で「救援 → 中央」に戻る
		chuo.kogeki = true
		local mata = Hoshin.decide(tanto, kyotenList, tsunagariList, {}, PARAMS)
		expect(mata.riyu).toBe("Kyuen")
		expect(butaiJotai(mata, "上忍2の部隊")).toBe("救援 → 中央")

		-- 味方軍の救援の部隊（担当の拠点は味方本陣）が、攻められている西の中で救援を続ける間も同じ
		local mikataList, mikataTsunagari = shiken()
		local nishi = find(mikataList, "Nishi")
		nishi.taikyuRate = 0.5
		nishi.kogeki = true
		local mikata = butaiIn(mikataList, "Kyuen", "Mikatagun", "Nishi", "MikataHonjin")
		local mikataKyuen = Hoshin.decide(mikata, mikataList, mikataTsunagari, {}, PARAMS)
		expect(mikataKyuen.kyoten).toBe("Nishi")
		expect(mikataKyuen.next).toBe(nil)
		expect(mikataKyuen.riyu).toBe("Kyuen")
		expect(butaiJotai(mikataKyuen, "上忍3の部隊")).toBe("救援 → 西")
		-- 西の攻める軍がいなくなれば、担当の味方本陣へ帰還する
		nishi.kogeki = false
		local mikataOwari = Hoshin.decide(mikata, mikataList, mikataTsunagari, {}, PARAMS)
		expect(mikataOwari.riyu).toBe("Kikan")
		expect(butaiJotai(mikataOwari, "上忍3の部隊")).toBe("帰還 → 味方本陣")
	end
)

test(
	"最後に着いた拠点が分からなければ、今いる道の両端から測る（近い東の中心へ寄らずに、道に沿って中央へ向かう）",
	function()
		local kyotenList, tsunagariList = shiken()
		local item = butai("Koryaku", "Tekigun", "Chuo")
		item.kyoten = nil
		item.atKyoten = false
		item.position = { x = 210, z = -50 }
		local decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		-- 中央と東の間の道の上。東の中心へ戻らず（#113 の PM判断 2026-10-21 21:35 の前は東へ戻っていた）、道に沿って中央を通り、
		-- 一番近い西を目指す
		expect(decision.kyoten).toBe("Nishi")
		expect(decision.next).toBe("Chuo")
	end
)

test(
	"拠点の間を進む部隊は、最後にいた拠点が落とされても、近い行き先へそのまま進む",
	function()
		local kyotenList, tsunagariList = shiken()
		setGun(kyotenList, "Chuo", "Mikatagun")
		local item = butai("Koryaku", "Tekigun", "Chuo")
		item.atKyoten = false
		item.mokutekiKyoten = "Nishi"
		-- 中央（0, 0）から西（-220, 60）へ向かい、西の手前 20 スタッドにいる
		item.position = { x = -201, z = 55 }
		local decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		-- 中央を落とされて攻め先（西）の後方を失った。帰り道を開く拠点のうち一番近い西（敵軍の本陣とつながりで結ばれた拠点）を
		-- 突破する（#102 の 10/21 19:51 の PM判断の前は、孤立の再接続として攻めていた。どちらも引き返さない）
		expect(decision).toEqual({
			kind = "Kyoten",
			kyoten = "Nishi",
			next = "Nishi",
			butai = nil,
			position = nil,
			riyu = "Toppa",
			tettai = true,
			semesaki = "Nishi",
		})
		-- 撤退しない味方軍の部隊（TettaiGun に無い軍）は、今までどおり孤立の再接続で攻める
		setGun(kyotenList, "Chuo", "Tekigun")
		setGun(kyotenList, "Nishi", "Tekigun")
		local mikata = butai("Koryaku", "Mikatagun", "Chuo")
		mikata.atKyoten = false
		mikata.mokutekiKyoten = "Nishi"
		mikata.position = { x = -201, z = 55 }
		mikata.heisu = 30
		local saisetsuzoku = Hoshin.decide(mikata, kyotenList, tsunagariList, {}, PARAMS)
		expect(saisetsuzoku.kyoten).toBe("Nishi")
		expect(saisetsuzoku.riyu).toBe("Saisetsuzoku")
		expect(saisetsuzoku.tettai).toBe(nil)
	end
)

test(
	"担当の拠点へたどれなければ、塞がれた道を通らずに道のりが一番近い自分の軍の拠点にとどまる",
	function()
		local kyotenList, tsunagariList = shiken()
		block(tsunagariList, "Chuo", "Higashi", "Tekigun")
		local decision =
			Hoshin.decide(butai("Kyuen", "Tekigun", "Higashi", "Chuo"), kyotenList, tsunagariList, {}, PARAMS)
		expect(decision).toEqual({
			kind = "Kyoten",
			kyoten = "Higashi",
			next = nil,
			butai = nil,
			position = nil,
			riyu = "Shubi",
		})
	end
)

test("迎え撃った帰りは、担当の拠点へまっすぐ戻る", function()
	local kyotenList = {
		kyoten("A", "Tekigun", 0, 0),
		kyoten("B", "Tekigun", 300, 0),
	}
	local item = butai("Boei", "Tekigun", "A")
	item.atKyoten = false
	item.position = { x = 90, z = 40 }
	local decision = Hoshin.decide(item, kyotenList, { { kyotenA = "A", kyotenB = "B" } }, {}, PARAMS)
	expect(decision).toEqual({ kind = "Kyoten", kyoten = "A", next = "A", butai = nil, position = nil, riyu = "Kikan" })
end)

test("範囲の外の位置は範囲の縁へ寄せ、中はそのまま", function()
	local x, z = Hoshin.clampToRange(80, -10, 100, 60)
	expect(x).toBe(50)
	expect(z).toBe(-10)
	local insideX, insideZ = Hoshin.clampToRange(-20, 25, 100, 60)
	expect(insideX).toBe(-20)
	expect(insideZ).toBe(25)
end)

test(
	"進んでいる道が塞がれたら、向かっていた拠点へ岩を越えて進まず、最後にいた拠点へ引き返す",
	function()
		local kyotenList, tsunagariList = shiken()
		local higashi = find(kyotenList, "Higashi")
		higashi.taikyuRate = 0.5
		higashi.kogeki = true
		local blocked: { Hoshin.Tsunagari } = {}
		for _, item in tsunagariList do
			table.insert(blocked, table.clone(item))
		end
		block(blocked, "Chuo", "Higashi", "Tekigun")
		local item = butai("Kyuen", "Tekigun", "Chuo")
		item.atKyoten = false
		item.mokutekiKyoten = "Higashi"
		-- 中央（0, 0）から東（220, -60）へ向かう道の途中
		item.position = { x = 45, z = -12 }
		local decision = Hoshin.decide(item, kyotenList, blocked, {}, PARAMS)
		expect(decision).toEqual({
			kind = "Kyoten",
			kyoten = "Chuo",
			next = "Chuo",
			butai = nil,
			position = nil,
			riyu = "Kikan",
		})
		-- 塞がれていなければ、そのまま東の救援へ進む
		local open = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(open).toEqual({
			kind = "Kyoten",
			kyoten = "Higashi",
			next = "Higashi",
			butai = nil,
			position = nil,
			riyu = "Kyuen",
		})
	end
)

-- 孤立・撤退・部隊を失った上忍（#102）

test(
	"本陣へつながった拠点は、本陣からたどる。兵糧庫の「孤立しない」は数えず、本陣の無い軍は判断しない",
	function()
		local kyotenList = {
			kyoten("H", "Mikatagun", 0, 0),
			kyoten("A", "Mikatagun", 100, 0),
			kyoten("T", "Tekigun", 200, 0),
			kyoten("Hyoroko", "Mikatagun", 300, 0),
		}
		kyotenList[1].honjin = true
		local tsunagariList: { Hoshin.Tsunagari } = {
			{ kyotenA = "H", kyotenB = "A" },
			{ kyotenA = "A", kyotenB = "T" },
			{ kyotenA = "T", kyotenB = "Hyoroko" },
		}
		local connected = Hoshin.honjinConnected(kyotenList, tsunagariList, "Mikatagun") :: { [string]: boolean }
		expect(connected).toEqual({ H = true, A = true })
		-- 兵站線の計算では、兵糧庫は孤立しない（つながった拠点に数える）が、本陣へのつながりには数えない
		local heitansen = Heitansen.compute({
			{ id = "H", gun = "Mikatagun", honjin = true },
			{ id = "A", gun = "Mikatagun", honjin = false },
			{ id = "T", gun = "Tekigun", honjin = false },
			{ id = "Hyoroko", gun = "Mikatagun", honjin = false, neverIsolated = true },
		}, tsunagariList)
		expect(Heitansen.isConnected(heitansen, "Mikatagun", "Hyoroko")).toBe(true)
		expect(connected.Hyoroko).toBe(nil)
		expect(Hoshin.honjinConnected(kyotenList, tsunagariList, "Tekigun")).toBe(nil)
	end
)

test(
	"孤立だけ: 部隊の残る攻略の部隊は、孤立したら、つなぎ直す相手の拠点（門前）を攻める",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 敵軍が門前を落とし、味方軍の川辺と竹林が本陣から切れた
		setGun(kyotenList, "Monzen", "Tekigun")
		local item = butaiIn(kyotenList, "Koryaku", "Mikatagun", "Kawabe", "Monzen")
		item.heisu = 30
		local decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision).toEqual({
			kind = "Kyoten",
			kyoten = "Monzen",
			next = "Monzen",
			butai = nil,
			position = nil,
			riyu = "Saisetsuzoku",
		})
		-- つながっていれば、ふだんどおり一番近い相手の拠点（峠のふもと）を攻める
		setGun(kyotenList, "Monzen", "Mikatagun")
		local normal = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(normal.kyoten).toBe("Fumoto")
		expect(normal.riyu).toBe("Koryaku")
	end
)

test(
	"部隊喪失だけ: 部隊を失った上忍は、本陣からの道のりが一番近い安全な通常拠点（門前）へ歩いて合流し、着いたら防備する",
	function()
		local kyotenList, tsunagariList = iga1()
		local jonin = joninIn(kyotenList, "Mikatagun", "Kawabe")
		local decision = Hoshin.decideJonin(jonin, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision).toEqual({ kind = "Kyoten", kyoten = "Monzen", next = "Monzen", riyu = "Gouryu" })
		local arrived = joninIn(kyotenList, "Mikatagun", "Monzen")
		arrived.previous = decision
		expect(Hoshin.decideJonin(arrived, kyotenList, tsunagariList, {}, PARAMS)).toEqual({
			kind = "Kyoten",
			kyoten = "Monzen",
			next = nil,
			riyu = "Bobi",
		})
	end
)

test(
	"両方: 孤立した場所で部隊を失った上忍は、相手の拠点を通り抜けて帰らず、理由（経路なし）を付けて待つ",
	function()
		local kyotenList, tsunagariList = iga1()
		setGun(kyotenList, "Monzen", "Tekigun")
		local decision =
			Hoshin.decideJonin(joninIn(kyotenList, "Mikatagun", "Kawabe"), kyotenList, tsunagariList, {}, PARAMS)
		expect(decision).toEqual({ kind = "Stay", kyoten = nil, next = nil, riyu = "KeiroNashi" })
		-- 門前を取り返したら、次の判断で合流へ動く
		setGun(kyotenList, "Monzen", "Mikatagun")
		local again =
			Hoshin.decideJonin(joninIn(kyotenList, "Mikatagun", "Kawabe"), kyotenList, tsunagariList, {}, PARAMS)
		expect(again.riyu).toBe("Gouryu")
	end
)

test(
	"低HPだけ: 上忍の体力は判断に使わない。つながった部隊はふだんどおり攻め、待たない",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 率いる上忍の体力がいくら減っていても、判断に渡すのは部隊の位置・兵数・拠点だけ
		local item = butaiIn(kyotenList, "Koryaku", "Mikatagun", "Kawabe", "Monzen")
		item.heisu = 30
		local decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kind).toBe("Kyoten")
		expect(decision.kyoten).toBe("Fumoto")
		expect(decision.riyu).toBe("Koryaku")
	end
)

test(
	"攻める先が相手の拠点なのは孤立に数えない（相手の拠点の中でも、向かう途中でも、ふだんどおり攻める）",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 峠のふもとから川辺を攻めている敵軍の部隊
		local inside = butaiIn(kyotenList, "Koryaku", "Tekigun", "Kawabe", "Fumoto")
		inside.prevKyoten = "Fumoto"
		inside.heisu = 1
		expect(Hoshin.decide(inside, kyotenList, tsunagariList, {}, PARAMS)).toEqual({
			kind = "Kyoten",
			kyoten = "Kawabe",
			next = nil,
			butai = nil,
			position = nil,
			riyu = "Koryaku",
		})
		local onTheWay = butaiIn(kyotenList, "Koryaku", "Tekigun", "Fumoto")
		onTheWay.atKyoten = false
		onTheWay.mokutekiKyoten = "Kawabe"
		onTheWay.position = { x = 150, z = -80 }
		local decision = Hoshin.decide(onTheWay, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kyoten).toBe("Kawabe")
		expect(decision.riyu).toBe("Koryaku")
	end
)

test(
	"再接続で救える経路: 相手の拠点で孤立した部隊は、つなぎ直す拠点へ自分の軍の拠点を通って向かう。兵数が足りなければ下がって待ち、足りたら攻める",
	function()
		local kyotenList, tsunagariList = iga1()
		setGun(kyotenList, "Monzen", "Tekigun")
		-- 峠のふもとを攻めていた味方軍の部隊。後ろの門前を落とされた
		local item = butaiIn(kyotenList, "Koryaku", "Mikatagun", "Fumoto", "Monzen")
		item.heisu = 30
		local decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kyoten).toBe("Monzen")
		expect(decision.next).toBe("Kawabe")
		expect(decision.riyu).toBe("Saisetsuzoku")
		-- 門前の守備が兵数より多ければ、道のりが一番近い自分の軍の拠点（川辺）へ下がる
		find(kyotenList, "Monzen").shubiHeisu = 40
		local weak = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(weak).toEqual({
			kind = "Kyoten",
			kyoten = "Kawabe",
			next = "Kawabe",
			butai = nil,
			position = nil,
			riyu = "Kikan",
		})
		-- 川辺に着いたら、理由（戦力不足）を付けて待つ
		local waiting = butaiIn(kyotenList, "Koryaku", "Mikatagun", "Kawabe", "Monzen")
		waiting.heisu = 30
		waiting.previous = weak
		expect(Hoshin.decide(waiting, kyotenList, tsunagariList, {}, PARAMS)).toEqual({
			kind = "Kyoten",
			kyoten = "Kawabe",
			next = nil,
			butai = nil,
			position = nil,
			riyu = "Senryoku",
		})
		-- 門前の守備が減ったら（戦力の変化）、次の判断で攻める
		find(kyotenList, "Monzen").shubiHeisu = 20
		local retry = Hoshin.decide(waiting, kyotenList, tsunagariList, {}, PARAMS)
		expect(retry.kyoten).toBe("Monzen")
		expect(retry.riyu).toBe("Saisetsuzoku")
	end
)

test("再接続の拠点に着いたら、中で攻め続ける（落とすまで再接続のまま）", function()
	local kyotenList, tsunagariList = iga1()
	setGun(kyotenList, "Monzen", "Tekigun")
	local item = butaiIn(kyotenList, "Koryaku", "Mikatagun", "Monzen")
	item.heisu = 30
	item.previous = {
		kind = "Kyoten",
		kyoten = "Monzen",
		next = "Monzen",
		butai = nil,
		position = nil,
		riyu = "Saisetsuzoku",
	}
	expect(Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)).toEqual({
		kind = "Kyoten",
		kyoten = "Monzen",
		next = nil,
		butai = nil,
		position = nil,
		riyu = "Saisetsuzoku",
	})
end)

test(
	"通れる帰り道が無いとき: 孤立した部隊は相手の拠点を飛び越えず、最初の相手の拠点から攻める。落石が解けたら門前へ戻る",
	function()
		local kyotenList, tsunagariList = iga1()
		setGun(kyotenList, "Monzen", "Tekigun")
		block(tsunagariList, "Monzen", "Kawabe", "Mikatagun")
		local item = butaiIn(kyotenList, "Koryaku", "Mikatagun", "Kawabe", "Monzen")
		item.heisu = 30
		-- 川辺から門前へは通れない。峠のふもと → 竹林 → 門前と2つの相手の拠点を通る道の、最初の峠のふもとを攻める
		local decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kyoten).toBe("Fumoto")
		expect(decision.riyu).toBe("Saisetsuzoku")
		-- 峠のふもとの守備が多ければ、川辺で待つ
		find(kyotenList, "Fumoto").shubiHeisu = 60
		local held = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(held.kyoten).toBe("Kawabe")
		expect(held.next).toBe(nil)
		expect(held.riyu).toBe("Senryoku")
		-- 川辺から出る道が全部塞がれたら、つなぎ直す拠点も無いので、理由（経路なし）を付けて待つ
		block(tsunagariList, "Kawabe", "Fumoto", "Mikatagun")
		block(tsunagariList, "Kawabe", "Kawakami", "Mikatagun")
		item.previous = held
		local stuck = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(stuck.kyoten).toBe("Kawabe")
		expect(stuck.riyu).toBe("KeiroNashi")
		-- 落石が解けたら（門前と川辺の間）、次の判断で門前を攻める
		for _, tsunagari in tsunagariList do
			tsunagari.blocked = nil
		end
		item.previous = stuck
		local reopened = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(reopened.kyoten).toBe("Monzen")
		expect(reopened.riyu).toBe("Saisetsuzoku")
	end
)

test(
	"通れる帰り道あり／なし: 部隊を失った上忍は、相手の拠点の中からでも自分の軍の拠点を通って合流し、道を塞がれたら待つ",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 峠のふもと（相手の拠点）で部隊を失った
		local jonin = joninIn(kyotenList, "Mikatagun", "Fumoto")
		local decision = Hoshin.decideJonin(jonin, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision).toEqual({ kind = "Kyoten", kyoten = "Monzen", next = "Kawabe", riyu = "Gouryu" })
		-- 峠のふもとから自分の軍の拠点へ出る道が塞がれた（落石）
		block(tsunagariList, "Fumoto", "Kawabe", "Mikatagun")
		block(tsunagariList, "Fumoto", "Chikurin", "Mikatagun")
		jonin.previous = decision
		local stuck = Hoshin.decideJonin(jonin, kyotenList, tsunagariList, {}, PARAMS)
		expect(stuck).toEqual({ kind = "Stay", kyoten = nil, next = nil, riyu = "KeiroNashi" })
		-- 落石が解けたら、次の判断で合流へ動く
		for _, tsunagari in tsunagariList do
			tsunagari.blocked = nil
		end
		jonin.previous = stuck
		local reopened = Hoshin.decideJonin(jonin, kyotenList, tsunagariList, {}, PARAMS)
		expect(reopened.kyoten).toBe("Monzen")
		expect(reopened.riyu).toBe("Gouryu")
	end
)

test(
	"今いる道が落石で塞がれた上忍は、岩を越えずに向かえる拠点（hashi）があればそこから測り、岩の向こうの最後に着いた拠点へ"
		.. "引き返すとみなさない。道が塞がれていなければ hashi を使わない（#129 の PM判断 2026-10-22 09:45）",
	function()
		local kyotenList, tsunagariList = iga1()
		block(tsunagariList, "Chufuku", "FumaHonjin", "Tekigun")
		-- 峠の中腹から風魔の本陣へ歩く途中で、岩の向こう（風魔の本陣の側）にいる上忍
		local function tochu(): Hoshin.Jonin
			return {
				id = "ShikenJonin2",
				gun = "Tekigun",
				position = { x = 0, z = -700 },
				kyoten = "Chufuku",
				mokutekiKyoten = "FumaHonjin",
				atKyoten = false,
			}
		end
		local jonin = tochu()
		-- 今までどおりなら峠の中腹へ引き返すとみなし、峠の中腹は本陣へつながらないので待つ
		expect(Hoshin.decideJonin(jonin, kyotenList, tsunagariList, {}, PARAMS)).toEqual({
			kind = "Stay",
			kyoten = nil,
			next = nil,
			riyu = "KeiroNashi",
		})
		-- 岩を越えずに向かえるのは風魔の本陣だけ。風魔の本陣を通って、本陣に一番近い通常拠点（崖上・水源は同じ道のりで、
		-- 一覧の先の崖上）へ合流する
		jonin.hashi = { FumaHonjin = 70 }
		expect(Hoshin.decideJonin(jonin, kyotenList, tsunagariList, {}, PARAMS)).toEqual({
			kind = "Kyoten",
			kyoten = "Gakeue",
			next = "FumaHonjin",
			riyu = "Gouryu",
		})
		-- 道が塞がれていなければ、hashi は使わず今までどおり測る
		local open = tochu()
		open.hashi = { Gakeue = 1 }
		local _, unblocked = iga1()
		expect(Hoshin.decideJonin(open, kyotenList, unblocked, {}, PARAMS)).toEqual(
			Hoshin.decideJonin(tochu(), kyotenList, unblocked, {}, PARAMS)
		)
	end
)

test(
	"部隊を失った上忍は、危険な拠点を合流先にせず通り抜けもしない。どこも危険なら理由（危険）を付けて待つ",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 門前の近くに敵軍の部隊がいる
		local tekiList: { Hoshin.Teki } = {
			{ id = "Teki1", gun = "Tekigun", position = { x = 0, z = 250 } },
		}
		local jonin = joninIn(kyotenList, "Mikatagun", "Kawabe")
		-- 門前を通らないと竹林と本陣へは行けないので、今いる川辺で防備する
		expect(Hoshin.decideJonin(jonin, kyotenList, tsunagariList, tekiList, PARAMS)).toEqual({
			kind = "Kyoten",
			kyoten = "Kawabe",
			next = nil,
			riyu = "Bobi",
		})
		-- 川辺も攻められていれば、理由（危険）を付けて待つ
		find(kyotenList, "Kawabe").kogeki = true
		expect(Hoshin.decideJonin(jonin, kyotenList, tsunagariList, tekiList, PARAMS)).toEqual({
			kind = "Stay",
			kyoten = nil,
			next = nil,
			riyu = "Kiken",
		})
	end
)

test("通常拠点に合流できなければ、安全な本陣へ向かう", function()
	local kyotenList, tsunagariList = iga1()
	-- 竹林と川辺は敵軍のもの。門前は攻められている
	setGun(kyotenList, "Chikurin", "Tekigun")
	setGun(kyotenList, "Kawabe", "Tekigun")
	find(kyotenList, "Monzen").kogeki = true
	local jonin = joninIn(kyotenList, "Mikatagun", "Monzen")
	expect(Hoshin.decideJonin(jonin, kyotenList, tsunagariList, {}, PARAMS)).toEqual({
		kind = "Kyoten",
		kyoten = "IgaHonjin",
		next = "IgaHonjin",
		riyu = "Gouryu",
	})
end)

test(
	"挑発の解除: 誘い出されている間は判断せず、外れたら今の位置から最新の兵站で選び直す",
	function()
		local kyotenList, tsunagariList = iga1()
		local jonin = joninIn(kyotenList, "Mikatagun", "Fumoto")
		local before = Hoshin.decideJonin(jonin, kyotenList, tsunagariList, {}, PARAMS)
		expect(before.next).toBe("Kawabe")
		-- 挑発で竹林の近くへ誘い出された（誘い出されている間は前の判断を持たない）
		jonin.override = true
		jonin.atKyoten = false
		jonin.position = { x = -280, z = 60 }
		expect(Hoshin.decideJonin(jonin, kyotenList, tsunagariList, {}, PARAMS)).toEqual({
			kind = "Stay",
			kyoten = nil,
			next = nil,
			riyu = "Chohatsu",
		})
		-- 外れたら、今の位置（竹林の近く）から門前へ向かう
		jonin.override = nil
		expect(Hoshin.decideJonin(jonin, kyotenList, tsunagariList, {}, PARAMS)).toEqual({
			kind = "Kyoten",
			kyoten = "Monzen",
			next = "Chikurin",
			riyu = "Gouryu",
		})
	end
)

test(
	"首領の例外: 首領は部隊を持たなくても合流の判断をしない（本陣の範囲にとどまる）",
	function()
		local kyotenList, tsunagariList = iga1()
		local shuryo = joninIn(kyotenList, "Mikatagun", "IgaHonjin")
		shuryo.shuryo = true
		-- 本陣が攻められていても動かない
		find(kyotenList, "IgaHonjin").kogeki = true
		expect(Hoshin.decideJonin(shuryo, kyotenList, tsunagariList, {}, PARAMS)).toEqual({
			kind = "Stay",
			kyoten = nil,
			next = nil,
			riyu = nil,
		})
	end
)

test(
	"本陣攻撃中の兵站切断: 後方（門前）がつながっていればふだんどおり本陣を攻め、奪い返されたら門前を突破しに戻る",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 敵軍が竹林と門前を落とし、伊賀の本陣を攻めている
		setGun(kyotenList, "Chikurin", "Tekigun")
		setGun(kyotenList, "Monzen", "Tekigun")
		local item = butaiIn(kyotenList, "Koryaku", "Tekigun", "IgaHonjin", "Fumoto")
		item.prevKyoten = "Monzen"
		item.heisu = 30
		expect(Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)).toEqual({
			kind = "Kyoten",
			kyoten = "IgaHonjin",
			next = nil,
			butai = nil,
			position = nil,
			riyu = "Koryaku",
		})
		-- 門前を奪い返された。迂回路は無いので、帰り道を開く門前を突破する（戦力は比べない）
		setGun(kyotenList, "Monzen", "Mikatagun")
		find(kyotenList, "Monzen").shubiHeisu = 40
		expect(Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)).toEqual({
			kind = "Kyoten",
			kyoten = "Monzen",
			next = "Monzen",
			butai = nil,
			position = nil,
			riyu = "Toppa",
			tettai = true,
			semesaki = "IgaHonjin",
		})
		-- 本陣へ向かう途中で門前を奪い返されても、引き返して門前を突破する
		local onTheWay = butaiIn(kyotenList, "Koryaku", "Tekigun", "Monzen", "Fumoto")
		onTheWay.atKyoten = false
		onTheWay.mokutekiKyoten = "IgaHonjin"
		onTheWay.position = { x = 0, z = 410 }
		local turned = Hoshin.decide(onTheWay, kyotenList, tsunagariList, {}, PARAMS)
		expect(turned.kyoten).toBe("Monzen")
		expect(turned.next).toBe("Monzen")
		expect(turned.riyu).toBe("Toppa")
	end
)

test(
	"本陣攻撃中の兵站切断（迂回あり）: 本陣へつながった自分の軍の拠点へ、相手の拠点を通らずに行ければそこへ撤退する",
	function()
		local kyotenList, tsunagariList = shiken()
		-- 敵軍が西を落としていて（敵軍の本陣とつながる）、中央から味方軍の本陣を攻めている。中央を奪い返された
		setGun(kyotenList, "Nishi", "Tekigun")
		setGun(kyotenList, "Chuo", "Mikatagun")
		local item = butaiIn(kyotenList, "Koryaku", "Tekigun", "MikataHonjin", "Chuo")
		item.prevKyoten = "Chuo"
		expect(Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)).toEqual({
			kind = "Kyoten",
			kyoten = "Nishi",
			next = "Nishi",
			butai = nil,
			position = nil,
			riyu = "Tettai",
			tettai = true,
			semesaki = "MikataHonjin",
		})
	end
)

test(
	"本陣攻撃中の兵站切断: 本陣へ向かう途中で後方を失ったら、本陣の中へは進まず（本陣は突破の拠点にしない）後方へ引き返す",
	function()
		local kyotenList, tsunagariList = shiken()
		-- 西は敵軍の拠点（敵軍の本陣とつながる）。中央から味方軍の本陣へ向かう途中で、中央を奪い返された
		setGun(kyotenList, "Nishi", "Tekigun")
		setGun(kyotenList, "Chuo", "Mikatagun")
		local item = butai("Koryaku", "Tekigun", "Chuo")
		item.atKyoten = false
		item.mokutekiKyoten = "MikataHonjin"
		item.position = { x = 0, z = 220 }
		local decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kyoten).toBe("Chuo")
		expect(decision.next).toBe("Chuo")
		expect(decision.riyu).toBe("Toppa")
	end
)

test(
	"本陣攻撃中の兵站切断（帰れない）: 落石で帰り道も突破もできなければ理由を付けて待ち、落石が解けたら突破する",
	function()
		local kyotenList, tsunagariList = iga1()
		setGun(kyotenList, "Chikurin", "Tekigun")
		local item = butaiIn(kyotenList, "Koryaku", "Tekigun", "IgaHonjin", "Fumoto")
		item.prevKyoten = "Monzen"
		block(tsunagariList, "IgaHonjin", "Monzen", "Tekigun")
		local stuck = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(stuck).toEqual({
			kind = "Stay",
			kyoten = nil,
			next = nil,
			butai = nil,
			position = nil,
			riyu = "KeiroNashi",
			tettai = true,
			semesaki = "IgaHonjin",
		})
		-- 落石が解けた。門前は味方軍のままなので突破する
		for _, tsunagari in tsunagariList do
			tsunagari.blocked = nil
		end
		item.previous = stuck
		local reopened = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(reopened.kyoten).toBe("Monzen")
		expect(reopened.riyu).toBe("Toppa")
		-- 待っている間に門前を取り返していたら（後方が戻った）、撤退をやめて本陣を攻め続ける
		setGun(kyotenList, "Monzen", "Tekigun")
		block(tsunagariList, "IgaHonjin", "Monzen", "Tekigun")
		local stillStuck = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(stillStuck.riyu).toBe("KeiroNashi")
		for _, tsunagari in tsunagariList do
			tsunagari.blocked = nil
		end
		item.previous = stillStuck
		local resumed = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(resumed.kyoten).toBe("IgaHonjin")
		expect(resumed.riyu).toBe("Koryaku")
		expect(resumed.tettai).toBe(nil)
	end
)

test(
	"本陣攻撃中の兵站切断: 突破へ戻る途中で落石に道を塞がれて止まっても、後方が戻ったら本陣攻めへ戻る（後方へ下がり続けない）",
	function()
		local kyotenList, tsunagariList = iga1()
		setGun(kyotenList, "Chikurin", "Tekigun")
		-- 伊賀の本陣から門前の突破へ戻る途中で、道を塞がれた
		block(tsunagariList, "IgaHonjin", "Monzen", "Tekigun")
		local item = butaiIn(kyotenList, "Koryaku", "Tekigun", "IgaHonjin", "Fumoto")
		item.atKyoten = false
		item.mokutekiKyoten = "Monzen"
		item.prevKyoten = "Monzen"
		item.position = { x = 0, z = 450 }
		item.previous = {
			kind = "Kyoten",
			kyoten = "Monzen",
			next = "Monzen",
			butai = nil,
			position = nil,
			riyu = "Toppa",
			tettai = true,
			semesaki = "IgaHonjin",
		}
		local stuck = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(stuck.kind).toBe("Stay")
		expect(stuck.riyu).toBe("KeiroNashi")
		expect(stuck.semesaki).toBe("IgaHonjin")
		-- 止まった（向かう拠点が消えた）。落石が解け、門前も取り返して後方が戻った
		item.mokutekiKyoten = nil
		item.previous = stuck
		for _, tsunagari in tsunagariList do
			tsunagari.blocked = nil
		end
		setGun(kyotenList, "Monzen", "Tekigun")
		local resumed = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(resumed.kyoten).toBe("IgaHonjin")
		expect(resumed.riyu).toBe("Koryaku")
		expect(resumed.tettai).toBe(nil)
	end
)

test(
	"撤退は TettaiGun の軍だけ。味方軍の部隊は、相手の本陣で孤立したら再接続で決める",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 味方軍が峠のふもとを落として風魔の本陣を攻めていたが、峠のふもとを奪い返された
		local item = butaiIn(kyotenList, "Koryaku", "Mikatagun", "FumaHonjin", "Monzen")
		item.prevKyoten = "Fumoto"
		item.heisu = 30
		local decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.riyu).toBe("Saisetsuzoku")
		expect(decision.tettai).toBe(nil)
		-- TettaiGun に味方軍を入れたときだけ、撤退の決め方（突破）になる
		local both: Hoshin.Params = table.clone(PARAMS)
		both.TettaiGun = { Tekigun = true, Mikatagun = true }
		local symmetric = Hoshin.decide(item, kyotenList, tsunagariList, {}, both)
		expect(symmetric.riyu).toBe("Toppa")
		expect(symmetric.tettai).toBe(true)
	end
)

-- 通常拠点を攻める間の兵站切断（#102 の PM判断 2026-10-21 19:51）

-- 伊賀第1ステージの仮版のつながり a-b の塞ぎを外す
local function unblock(tsunagariList: { Hoshin.Tsunagari }, a: string, b: string)
	for _, item in tsunagariList do
		if Haichi.pairKey(item.kyotenA, item.kyotenB) == Haichi.pairKey(a, b) then
			item.blocked = nil
		end
	end
end

test(
	"通常拠点攻撃中の兵站切断: 後方（川辺）がつながっていればふだんどおり門前を攻め、奪い返されたら門前を離れて帰り道を開く拠点を突破する",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 峠のふもとから川辺を落とし、川辺から門前を攻めている敵軍の部隊
		setGun(kyotenList, "Kawabe", "Tekigun")
		local item = butaiIn(kyotenList, "Koryaku", "Tekigun", "Monzen", "Fumoto")
		item.prevKyoten = "Kawabe"
		item.heisu = 30
		expect(Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)).toEqual({
			kind = "Kyoten",
			kyoten = "Monzen",
			next = nil,
			butai = nil,
			position = nil,
			riyu = "Koryaku",
		})
		-- 中継の川辺を奪い返された。迂回路は無いので、帰り道を開く拠点（峠のふもとと隣り合う竹林と川辺）のうち、
		-- 門前から道のりが一番近い竹林を突破する（戦力は比べない。門前の中で攻め続けない）
		setGun(kyotenList, "Kawabe", "Mikatagun")
		find(kyotenList, "Chikurin").shubiHeisu = 40
		expect(Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)).toEqual({
			kind = "Kyoten",
			kyoten = "Chikurin",
			next = "Chikurin",
			butai = nil,
			position = nil,
			riyu = "Toppa",
			tettai = true,
			semesaki = "Monzen",
		})
	end
)

test(
	"通常拠点攻撃中の兵站切断（迂回あり）: 隣に本陣へつながった自分の軍の拠点があれば、門前の中で攻め続けずにそこへ撤退する",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 竹林から門前を攻めていて、竹林を奪い返された。川辺は敵軍の拠点で、峠のふもとで本陣へつながる
		setGun(kyotenList, "Kawabe", "Tekigun")
		local item = butaiIn(kyotenList, "Koryaku", "Tekigun", "Monzen", "Fumoto")
		item.prevKyoten = "Chikurin"
		expect(Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)).toEqual({
			kind = "Kyoten",
			kyoten = "Kawabe",
			next = "Kawabe",
			butai = nil,
			position = nil,
			riyu = "Tettai",
			tettai = true,
			semesaki = "Monzen",
		})
	end
)

test(
	"通常拠点攻撃中でも、後方がつながっていれば撤退しない（攻める先が相手の拠点なことや、ほかの道の拠点を奪われたことでは下がらない）",
	function()
		local kyotenList, tsunagariList = iga1()
		setGun(kyotenList, "Kawabe", "Tekigun")
		-- 川辺から門前へ向かう途中（道の経由点）
		local onTheWay = butaiIn(kyotenList, "Koryaku", "Tekigun", "Kawabe", "Fumoto")
		onTheWay.atKyoten = false
		onTheWay.mokutekiKyoten = "Monzen"
		onTheWay.position = { x = 170, z = 220 }
		local going = Hoshin.decide(onTheWay, kyotenList, tsunagariList, {}, PARAMS)
		expect(going.kyoten).toBe("Monzen")
		expect(going.next).toBe("Monzen")
		expect(going.riyu).toBe("Koryaku")
		expect(going.tettai).toBe(nil)
		-- 別の道の川上を奪われても、後方の川辺が峠のふもとで本陣へつながっていれば、門前の中で攻め続ける
		setGun(kyotenList, "Kawakami", "Mikatagun")
		local inside = butaiIn(kyotenList, "Koryaku", "Tekigun", "Monzen", "Fumoto")
		inside.prevKyoten = "Kawabe"
		local kept = Hoshin.decide(inside, kyotenList, tsunagariList, {}, PARAMS)
		expect(kept.kyoten).toBe("Monzen")
		expect(kept.next).toBe(nil)
		expect(kept.riyu).toBe("Koryaku")
		expect(kept.tettai).toBe(nil)
	end
)

test(
	"通常拠点へ向かう途中で後方を失ったら、攻め先へは進まず引き返して後方を突破する。攻め先が帰り道を開く一番近い拠点なら、そのまま突破する",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 川辺から門前へ向かう途中（門前の手前 45 スタッド）で、川辺を奪い返された
		local item = butaiIn(kyotenList, "Koryaku", "Tekigun", "Kawabe", "Fumoto")
		item.atKyoten = false
		item.mokutekiKyoten = "Monzen"
		item.position = { x = 40, z = 280 }
		expect(Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)).toEqual({
			kind = "Kyoten",
			kyoten = "Kawabe",
			next = "Kawabe",
			butai = nil,
			position = nil,
			riyu = "Toppa",
			tettai = true,
			semesaki = "Monzen",
		})
		-- 竹林が敵軍の拠点（本陣へつながる）なら、門前は帰り道を開く拠点で、一番近いのでそのまま突破する
		-- （すぐ近くの行き先を捨てて引き返さない）
		setGun(kyotenList, "Chikurin", "Tekigun")
		local ahead = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(ahead.kyoten).toBe("Monzen")
		expect(ahead.next).toBe("Monzen")
		expect(ahead.riyu).toBe("Toppa")
		expect(ahead.semesaki).toBe("Monzen")
	end
)

test(
	"通常拠点攻撃中の兵站切断（帰れない）: 落石で出る道が全部塞がれたら理由（経路なし）を付けて待ち、判断ごとに判断し直す。解ければ突破し、後方が戻れば攻め続ける",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 川辺から門前を攻めていて、川辺を奪い返され、門前から竹林と川辺へ出る道を落石で塞がれた
		local item = butaiIn(kyotenList, "Koryaku", "Tekigun", "Monzen", "Fumoto")
		item.prevKyoten = "Kawabe"
		block(tsunagariList, "Monzen", "Chikurin", "Tekigun")
		block(tsunagariList, "Monzen", "Kawabe", "Tekigun")
		local stuck = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(stuck).toEqual({
			kind = "Stay",
			kyoten = nil,
			next = nil,
			butai = nil,
			position = nil,
			riyu = "KeiroNashi",
			tettai = true,
			semesaki = "Monzen",
		})
		-- 塞がれている間は、何度判断し直しても理由を付けて待つ（落石が残る長さによらない）
		for _ = 1, 3 do
			item.previous = stuck
			stuck = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
			expect(stuck.riyu).toBe("KeiroNashi")
			expect(stuck.semesaki).toBe("Monzen")
		end
		-- 塞ぎが解けた。川辺は味方軍のままなので、帰り道を開く竹林を突破する
		unblock(tsunagariList, "Monzen", "Chikurin")
		unblock(tsunagariList, "Monzen", "Kawabe")
		item.previous = stuck
		local reopened = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(reopened.kyoten).toBe("Chikurin")
		expect(reopened.riyu).toBe("Toppa")
		-- 待っている間に川辺をほかの部隊が取り返しても、門前と川辺の間が塞がれていれば待ち続け、解けたら門前を攻め続ける
		block(tsunagariList, "Monzen", "Chikurin", "Tekigun")
		block(tsunagariList, "Monzen", "Kawabe", "Tekigun")
		setGun(kyotenList, "Kawabe", "Tekigun")
		item.previous = stuck
		local still = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(still.riyu).toBe("KeiroNashi")
		unblock(tsunagariList, "Monzen", "Kawabe")
		item.previous = still
		local resumed = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(resumed.kyoten).toBe("Monzen")
		expect(resumed.riyu).toBe("Koryaku")
		expect(resumed.tettai).toBe(nil)
		-- 待っている間に門前を落とした（攻め先が相手の拠点でなくなった）ら、撤退をやめてふだんの判断（伊賀の本陣を攻める）へ戻る
		setGun(kyotenList, "Monzen", "Tekigun")
		unblock(tsunagariList, "Monzen", "Chikurin")
		item.previous = still
		local taken = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(taken.kyoten).toBe("IgaHonjin")
		expect(taken.riyu).toBe("Koryaku")
		expect(taken.tettai).toBe(nil)
	end
)

test(
	"通常拠点からの突破の途中は、兵が減っても、近くに相手の部隊がいても、元の攻め先（門前）へ戻らない",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 川辺を奪い返されて門前を離れ、竹林の突破へ向かっている途中（門前の守備と、横から来た味方軍の部隊がすぐ近くにいる）
		local item = butaiIn(kyotenList, "Koryaku", "Tekigun", "Monzen", "Fumoto")
		item.prevKyoten = "Kawabe"
		item.atKyoten = false
		item.mokutekiKyoten = "Chikurin"
		item.position = { x = -100, z = 262 }
		item.heisu = 3
		item.previous = {
			kind = "Kyoten",
			kyoten = "Chikurin",
			next = "Chikurin",
			butai = nil,
			position = nil,
			riyu = "Toppa",
			tettai = true,
			semesaki = "Monzen",
		}
		local tekiList: { Hoshin.Teki } = {
			{ id = "ShubiMonzen", gun = "Mikatagun", position = { x = 0, z = 300 } },
			{ id = "Mikata1", gun = "Mikatagun", position = { x = -90, z = 270 } },
		}
		local decision = Hoshin.decide(item, kyotenList, tsunagariList, tekiList, PARAMS)
		expect(decision.kyoten).toBe("Chikurin")
		expect(decision.next).toBe("Chikurin")
		expect(decision.riyu).toBe("Toppa")
		expect(decision.semesaki).toBe("Monzen")
	end
)

test(
	"撤退は TettaiGun の軍だけ（通常拠点も）。味方軍の部隊は、峠のふもとを攻める間に川辺を奪われても、竹林がつながっていれば攻め続ける",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 味方軍が川辺から峠のふもとを攻めていて、川辺を奪い返された（竹林は味方軍で本陣へつながる）
		setGun(kyotenList, "Kawabe", "Tekigun")
		local item = butaiIn(kyotenList, "Koryaku", "Mikatagun", "Fumoto", "Monzen")
		item.prevKyoten = "Kawabe"
		item.heisu = 30
		local decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kyoten).toBe("Fumoto")
		expect(decision.riyu).toBe("Koryaku")
		expect(decision.tettai).toBe(nil)
		-- TettaiGun に味方軍を入れたときだけ、本陣攻めと同じく撤退する（隣の竹林へ）
		local both: Hoshin.Params = table.clone(PARAMS)
		both.TettaiGun = { Tekigun = true, Mikatagun = true }
		local symmetric = Hoshin.decide(item, kyotenList, tsunagariList, {}, both)
		expect(symmetric.kyoten).toBe("Chikurin")
		expect(symmetric.riyu).toBe("Tettai")
		expect(symmetric.tettai).toBe(true)
	end
)

test(
	"孤立してつなぎ直す拠点へ向かう敵軍の部隊は、撤退にしない（再接続のまま。戦力が足りなければ今までどおり下がる）",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 敵軍の川辺が、峠のふもとと川上を味方軍に奪われて孤立した
		setGun(kyotenList, "Kawabe", "Tekigun")
		setGun(kyotenList, "Fumoto", "Mikatagun")
		setGun(kyotenList, "Kawakami", "Mikatagun")
		local item = butaiIn(kyotenList, "Koryaku", "Tekigun", "Kawabe")
		item.heisu = 30
		local decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kyoten).toBe("Fumoto")
		expect(decision.riyu).toBe("Saisetsuzoku")
		expect(decision.tettai).toBe(nil)
		-- 峠のふもとへ向かう途中も再接続のまま（突破にしない）
		local going = butaiIn(kyotenList, "Koryaku", "Tekigun", "Kawabe")
		going.atKyoten = false
		going.mokutekiKyoten = "Fumoto"
		going.position = { x = 150, z = -70 }
		going.heisu = 30
		going.previous = decision
		local still = Hoshin.decide(going, kyotenList, tsunagariList, {}, PARAMS)
		expect(still.kyoten).toBe("Fumoto")
		expect(still.riyu).toBe("Saisetsuzoku")
		expect(still.tettai).toBe(nil)
		-- 峠のふもとと川上の守備が兵数より多くなったら、今までどおり川辺へ下がる
		find(kyotenList, "Fumoto").shubiHeisu = 60
		find(kyotenList, "Kawakami").shubiHeisu = 60
		local weak = Hoshin.decide(going, kyotenList, tsunagariList, {}, PARAMS)
		expect(weak.kyoten).toBe("Kawabe")
		expect(weak.riyu).toBe("Kikan")
		expect(weak.tettai).toBe(nil)
		-- 着いて攻めている再接続の拠点も、落とすまで再接続のまま
		local inside = butaiIn(kyotenList, "Koryaku", "Tekigun", "Fumoto", "Kawabe")
		inside.prevKyoten = "Kawabe"
		inside.heisu = 30
		inside.previous = decision
		local holding = Hoshin.decide(inside, kyotenList, tsunagariList, {}, PARAMS)
		expect(holding.kyoten).toBe("Fumoto")
		expect(holding.next).toBe(nil)
		expect(holding.riyu).toBe("Saisetsuzoku")
		expect(holding.tettai).toBe(nil)
	end
)

test(
	"往復しないこと: 撤退は行き先に着くまで続け、途中で近い本陣へ引き返さない。着いたら次の相手の拠点を選び直す",
	function()
		local kyotenList, tsunagariList = shiken()
		setGun(kyotenList, "Nishi", "Tekigun")
		setGun(kyotenList, "Chuo", "Mikatagun")
		-- 味方軍の本陣（0, 280）から西（-220, 60）へ撤退している途中
		local item = butai("Koryaku", "Tekigun", "MikataHonjin", "Chuo")
		item.atKyoten = false
		item.mokutekiKyoten = "Nishi"
		item.prevKyoten = "Chuo"
		item.position = { x = -110, z = 170 }
		-- 前の判断が無ければ、本陣攻めでも孤立でもないので、一番近い相手の拠点（味方軍の本陣）へ引き返してしまう
		local fresh = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(fresh.kyoten).toBe("MikataHonjin")
		-- 撤退の続きなら、西へ進み続ける
		item.previous = {
			kind = "Kyoten",
			kyoten = "Nishi",
			next = "Nishi",
			butai = nil,
			position = nil,
			riyu = "Tettai",
			tettai = true,
		}
		expect(Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)).toEqual({
			kind = "Kyoten",
			kyoten = "Nishi",
			next = "Nishi",
			butai = nil,
			position = nil,
			riyu = "Tettai",
			tettai = true,
		})
		-- 西に着いたら撤退を終え、西から一番近い相手の拠点（中央）を攻める
		local arrived = butaiIn(kyotenList, "Koryaku", "Tekigun", "Nishi", "Chuo")
		arrived.prevKyoten = "MikataHonjin"
		arrived.previous = item.previous
		local next = Hoshin.decide(arrived, kyotenList, tsunagariList, {}, PARAMS)
		expect(next.kyoten).toBe("Chuo")
		expect(next.riyu).toBe("Koryaku")
		expect(next.tettai).toBe(nil)
	end
)

test(
	"往復しないこと: 撤退の途中で行き先を奪われても、撤退を続けて選び直す（本陣へ引き返さない）",
	function()
		local kyotenList, tsunagariList = shiken()
		setGun(kyotenList, "Chuo", "Mikatagun")
		-- 西へ撤退している途中で、西も奪い返された
		setGun(kyotenList, "Nishi", "Mikatagun")
		local item = butai("Koryaku", "Tekigun", "MikataHonjin", "Chuo")
		item.atKyoten = false
		item.mokutekiKyoten = "Nishi"
		item.prevKyoten = "Chuo"
		item.position = { x = -110, z = 170 }
		item.previous = {
			kind = "Kyoten",
			kyoten = "Nishi",
			next = "Nishi",
			butai = nil,
			position = nil,
			riyu = "Tettai",
			tettai = true,
		}
		local decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		-- 西は敵軍の本陣とつながりで結ばれているので、帰り道を開く拠点として突破する
		expect(decision.kyoten).toBe("Nishi")
		expect(decision.riyu).toBe("Toppa")
		expect(decision.tettai).toBe(true)
	end
)

test(
	"往復しないこと: 突破は門前を落とすまで続け、途中で本陣へ引き返さない。落としたら本陣攻めへ戻る",
	function()
		local kyotenList, tsunagariList = iga1()
		setGun(kyotenList, "Chikurin", "Tekigun")
		local toppa: Hoshin.Decision = {
			kind = "Kyoten",
			kyoten = "Monzen",
			next = "Monzen",
			butai = nil,
			position = nil,
			riyu = "Toppa",
			tettai = true,
		}
		-- 伊賀の本陣から門前へ戻る途中（本陣の方が近い）
		local item = butaiIn(kyotenList, "Koryaku", "Tekigun", "IgaHonjin", "Fumoto")
		item.atKyoten = false
		item.mokutekiKyoten = "Monzen"
		item.prevKyoten = "Monzen"
		item.position = { x = 0, z = 450 }
		item.previous = toppa
		local going = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(going.kyoten).toBe("Monzen")
		expect(going.riyu).toBe("Toppa")
		-- 門前に着いても、落とすまでは突破のまま中にとどまる
		local inside = butaiIn(kyotenList, "Koryaku", "Tekigun", "Monzen", "Fumoto")
		inside.prevKyoten = "IgaHonjin"
		inside.previous = going
		local holding = Hoshin.decide(inside, kyotenList, tsunagariList, {}, PARAMS)
		expect(holding.kyoten).toBe("Monzen")
		expect(holding.next).toBe(nil)
		expect(holding.riyu).toBe("Toppa")
		-- 門前を落としたら（後方がつながった）、本陣攻めへ戻る
		setGun(kyotenList, "Monzen", "Tekigun")
		inside.previous = holding
		local resumed = Hoshin.decide(inside, kyotenList, tsunagariList, {}, PARAMS)
		expect(resumed.kyoten).toBe("IgaHonjin")
		expect(resumed.riyu).toBe("Koryaku")
	end
)

test(
	"往復しないこと: 部隊を失った上忍は、選んだ合流先が使えるうちは、近い候補が安全になっても変えない",
	function()
		local kyotenList, tsunagariList = iga1()
		local jonin = joninIn(kyotenList, "Mikatagun", "Kawabe")
		jonin.atKyoten = false
		jonin.mokutekiKyoten = "Chikurin"
		jonin.position = { x = -100, z = 250 }
		jonin.kyoten = "Monzen"
		-- 門前が危険だったので竹林を選んで歩いている
		jonin.previous = { kind = "Kyoten", kyoten = "Chikurin", next = "Chikurin", riyu = "Gouryu" }
		-- 門前が安全になっても、竹林へ向かい続ける
		local decision = Hoshin.decideJonin(jonin, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision).toEqual({ kind = "Kyoten", kyoten = "Chikurin", next = "Chikurin", riyu = "Gouryu" })
		-- 竹林が危険になったら選び直す（本陣からの道のりが一番近い門前）
		local tekiList: { Hoshin.Teki } = {
			{ id = "Teki1", gun = "Tekigun", position = { x = -300, z = 40 } },
		}
		local switched = Hoshin.decideJonin(jonin, kyotenList, tsunagariList, tekiList, PARAMS)
		expect(switched.kyoten).toBe("Monzen")
		expect(switched.riyu).toBe("Gouryu")
	end
)

test(
	"往復しないこと: 再接続の拠点は、使えるうちは近い候補ができても変えない",
	function()
		local kyotenList, tsunagariList = iga1()
		setGun(kyotenList, "Monzen", "Tekigun")
		-- 川辺と峠のふもとの間を、門前の再接続へ向かっている（峠のふもとの方が近い）
		local item = butaiIn(kyotenList, "Koryaku", "Mikatagun", "Kawabe", "Monzen")
		item.heisu = 30
		item.atKyoten = false
		item.position = { x = 200, z = -40 }
		item.mokutekiKyoten = "Kawabe"
		item.previous = {
			kind = "Kyoten",
			kyoten = "Monzen",
			next = "Kawabe",
			butai = nil,
			position = nil,
			riyu = "Saisetsuzoku",
		}
		local decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kyoten).toBe("Monzen")
		expect(decision.riyu).toBe("Saisetsuzoku")
	end
)

-- 実移動の確かめ。HoshinService の判断（2 秒ごと）と ButaiService・JoninService の移動（0.5 秒ごと）をまねて動かす

-- 拠点の範囲（中心から半分の大きさの四角。本陣は 110、通常拠点は 80）の中か
local function inside(item: Hoshin.Kyoten, point: Hoshin.Point): boolean
	local half = if item.honjin then 55 else 40
	return math.abs(point.x - item.x) <= half and math.abs(point.z - item.z) <= half
end

-- 伊賀第1ステージの仮版の、確かめに使う道の経由点（配置図の値。kyotenA から kyotenB へ）
local IGA1_MICHI: { Butai.Tsunagari } = {
	{ kyotenA = "IgaHonjin", kyotenB = "Monzen", keiyuten = {} },
	{ kyotenA = "Monzen", kyotenB = "Chikurin", keiyuten = { { x = -170, z = 230 } } },
	{ kyotenA = "Monzen", kyotenB = "Kawabe", keiyuten = { { x = 170, z = 220 } } },
}

-- 試験用ステージの道の経由点（Haichi.luau の Test の目印）
local function shikenMichi(): { Butai.Tsunagari }
	local mejirushi = (Haichi.get("Test") :: Haichi.Haichi).shikenMejirushi :: Haichi.ShikenMejirushi
	local result: { Butai.Tsunagari } = {}
	for _, item in mejirushi.tsunagari do
		local keiyuten = {}
		for _, point in item.keiyuten do
			table.insert(keiyuten, { x = point.x, z = point.z })
		end
		table.insert(result, { kyotenA = item.kyotenA, kyotenB = item.kyotenB, keiyuten = keiyuten })
	end
	return result
end

-- 拠点の中心に置いた部隊のデータ
local function butaiData(kyotenList: { Hoshin.Kyoten }, gun: any, kyotenId: string): Butai.Butai
	local at = find(kyotenList, kyotenId)
	return {
		id = "B",
		gun = gun,
		position = { x = at.x, z = at.z },
		heisu = 30,
		shiki = 50,
		shikiHosei = 0,
		mokutekichi = nil,
		keiyuten = {},
		kyoten = kyotenId,
		mokutekiKyoten = nil,
	}
end

-- 攻略の部隊を seconds 秒動かし、判断と、0.5 秒ごとの位置と、最後に着いた拠点の移り変わりを返す。
-- 最後に着いた拠点の無い部隊（拠点の外に置いた伏兵部隊）は、HoshinService と同じく担当の拠点から来たものとして判断に渡す。
-- iwa は部隊の軍を止める落石の岩（HoshinService と同じく判断に渡す。#99）
local function simulate(
	kyotenList: { Hoshin.Kyoten },
	tsunagariList: { Hoshin.Tsunagari },
	michi: { Butai.Tsunagari },
	data: Butai.Butai,
	tanto: string,
	prevKyoten: string?,
	seconds: number,
	iwa: { Rakuseki.Fusagi }?
): ({ Hoshin.Decision }, { Hoshin.Point }, { string })
	-- ButaiService.moveToKyoten と同じ（道の途中からは、通り過ぎた経由点へ戻らない。#99）
	local function moveTo(kyotenId: string)
		local center = find(kyotenList, kyotenId)
		local from = data.kyoten
		local keiyuten = if from then Butai.keiyutenBetween(michi, from, kyotenId) else nil
		if keiyuten and #keiyuten > 0 and from then
			local start = find(kyotenList, from)
			keiyuten = Butai.keiyutenAhead(
				{ x = start.x, z = start.z },
				keiyuten,
				{ x = center.x, z = center.z },
				data.position
			)
		end
		Butai.setMokutekichi(data, { x = center.x, z = center.z }, keiyuten or {}, kyotenId)
	end
	local previous: Hoshin.Decision? = nil
	local last = data.kyoten
	local prev = prevKyoten
	local decisions: { Hoshin.Decision } = {}
	local track: { Hoshin.Point } = {}
	local arrived: { string } = {}
	for _ = 1, math.floor(seconds / 2) do
		if data.kyoten ~= last then
			prev = last
			last = data.kyoten
			table.insert(arrived, data.kyoten :: string)
		end
		local kitenKyoten = data.kyoten or tanto
		local here = find(kyotenList, kitenKyoten)
		local decision = Hoshin.decide({
			id = data.id,
			gun = data.gun,
			position = { x = data.position.x, z = data.position.z },
			hoshin = "Koryaku",
			tanto = tanto,
			kyoten = kitenKyoten,
			mokutekiKyoten = data.mokutekiKyoten,
			atKyoten = inside(here, data.position),
			heisu = data.heisu,
			prevKyoten = prev,
			previous = previous,
			iwa = iwa,
		}, kyotenList, tsunagariList, {}, PARAMS)
		previous = decision
		table.insert(decisions, decision)
		-- HoshinService の apply と同じ決め方
		if decision.kind == "Kyoten" then
			local target = decision.kyoten :: string
			local hop = decision.next
			if hop then
				if data.mokutekiKyoten ~= hop then
					moveTo(hop)
				end
			elseif not inside(find(kyotenList, target), data.position) then
				if data.mokutekiKyoten ~= target then
					moveTo(target)
				end
			elseif data.mokutekichi then
				Butai.setMokutekichi(data, nil)
			end
		elseif data.mokutekichi then
			Butai.setMokutekichi(data, nil)
		end
		for _ = 1, 4 do
			Butai.step(data, 12, 0.5)
			table.insert(track, { x = data.position.x, z = data.position.z })
		end
	end
	return decisions, track, arrived
end

local function gap(a: Hoshin.Point, b: Hoshin.Kyoten): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

-- 0.5 秒ごとの位置のどれかが、点 (x, z) から limit（0.5 秒で進む距離）以内にあるか（経由点を通ったか）
local function passes(track: { Hoshin.Point }, x: number, z: number, limit: number): boolean
	for _, point in track do
		if math.sqrt((point.x - x) ^ 2 + (point.z - z) ^ 2) <= limit then
			return true
		end
	end
	return false
end

test(
	"実移動: 門前を奪い返されたら、本陣を攻めていた敵軍の部隊は実際に門前へ下がり、途中で本陣へ戻らない",
	function()
		local kyotenList, tsunagariList = iga1()
		setGun(kyotenList, "Chikurin", "Tekigun")
		local data = butaiData(kyotenList, "Tekigun", "IgaHonjin")
		local decisions, track, arrived = simulate(kyotenList, tsunagariList, IGA1_MICHI, data, "Fumoto", "Monzen", 30)
		for _, decision in decisions do
			expect(decision.riyu).toBe("Toppa")
			expect(decision.kyoten).toBe("Monzen")
		end
		-- 北（z の -）へ進み続け、本陣の方へ戻らない
		local honjin = find(kyotenList, "IgaHonjin")
		for index = 2, #track do
			expect(gap(track[index], honjin) >= gap(track[index - 1], honjin) - 1e-6).toBe(true)
		end
		expect(arrived).toEqual({ "Monzen" })
		expect(data.position).toEqual({ x = 0, z = 300 })
	end
)

test(
	"実移動: 迂回路のある撤退は、経由点に沿って西まで下がり、着いてから次の相手の拠点（中央）へ向かう",
	function()
		local kyotenList, tsunagariList = shiken()
		setGun(kyotenList, "Nishi", "Tekigun")
		setGun(kyotenList, "Chuo", "Mikatagun")
		local data = butaiData(kyotenList, "Tekigun", "MikataHonjin")
		local decisions, track, arrived = simulate(kyotenList, tsunagariList, shikenMichi(), data, "Chuo", "Chuo", 40)
		expect(arrived[1]).toBe("Nishi")
		-- 西に着くまでは撤退のまま、本陣から離れ続ける
		local honjin = find(kyotenList, "MikataHonjin")
		local tettai = 0
		for _, decision in decisions do
			if decision.riyu ~= "Tettai" then
				break
			end
			tettai += 1
		end
		for index = 2, tettai * 4 do
			expect(gap(track[index], honjin) >= gap(track[index - 1], honjin) - 1e-6).toBe(true)
		end
		-- 経由点 (-150, 220) を通る（0.5 秒で 6 スタッド進む）
		expect(passes(track, -150, 220, 6)).toBe(true)
		-- 着いた後は、西から一番近い相手の拠点（中央）を攻める
		local after = decisions[tettai + 1]
		expect(after.riyu).toBe("Koryaku")
		expect(after.kyoten).toBe("Chuo")
	end
)

test(
	"実移動: 門前を攻めていた敵軍の部隊は、中継の川辺を奪い返されたら門前を離れ、竹林の突破へ実際に下がる。途中で門前へ戻らない",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 川辺から門前を攻めていた（川辺は奪い返されて味方軍）
		local data = butaiData(kyotenList, "Tekigun", "Monzen")
		local decisions, track, arrived = simulate(kyotenList, tsunagariList, IGA1_MICHI, data, "Fumoto", "Kawabe", 40)
		-- 最初の判断（判断の間隔の内）から竹林の突破で、着いた後も落とすまで突破のまま
		for _, decision in decisions do
			expect(decision.riyu).toBe("Toppa")
			expect(decision.kyoten).toBe("Chikurin")
			expect(decision.semesaki).toBe("Monzen")
		end
		-- 門前から離れ続け、経由点 (-170, 230) を通って竹林に着く
		local monzen = find(kyotenList, "Monzen")
		for index = 2, #track do
			expect(gap(track[index], monzen) >= gap(track[index - 1], monzen) - 1e-6).toBe(true)
		end
		expect(passes(track, -170, 230, 6)).toBe(true)
		expect(arrived).toEqual({ "Chikurin" })
		expect(data.position).toEqual({ x = -300, z = 80 })
	end
)

test(
	"実移動: 迂回路のある撤退は、門前から川辺へ下がって着き、つながった川辺から門前を攻め直す。撤退と攻めを行き来しない",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 竹林から門前を攻めていて、竹林を奪い返された。川辺は敵軍の拠点で本陣へつながる
		setGun(kyotenList, "Kawabe", "Tekigun")
		local data = butaiData(kyotenList, "Tekigun", "Monzen")
		local decisions, track, arrived =
			simulate(kyotenList, tsunagariList, IGA1_MICHI, data, "Fumoto", "Chikurin", 80)
		local tettai = 0
		for _, decision in decisions do
			if decision.riyu ~= "Tettai" then
				break
			end
			expect(decision.kyoten).toBe("Kawabe")
			tettai += 1
		end
		expect(tettai > 0).toBe(true)
		-- 川辺に着くまでは門前から離れ続け、経由点 (170, 220) を通る
		local monzen = find(kyotenList, "Monzen")
		for index = 2, tettai * 4 do
			expect(gap(track[index], monzen) >= gap(track[index - 1], monzen) - 1e-6).toBe(true)
		end
		expect(passes(track, 170, 220, 6)).toBe(true)
		-- 着いた後は、後方（川辺）がつながったまま門前を攻め、撤退し直さない
		for index = tettai + 1, #decisions do
			expect(decisions[index].riyu).toBe("Koryaku")
			expect(decisions[index].kyoten).toBe("Monzen")
			expect(decisions[index].tettai).toBe(nil)
		end
		expect(arrived).toEqual({ "Kawabe", "Monzen" })
	end
)

-- 落石の岩（#99 の PM判断 2026-10-23 15:45）

-- RakusekiService と同じ形の、区間 a-b の落石地点 (x, z) の岩の並び（左右の岩の外の端まで 16、真ん中の岩の太さの半分 7。
-- 並ぶ向きは、区間の両端の拠点の中心を結ぶ向きに直角）
local function iwaOf(
	kyotenList: { Hoshin.Kyoten },
	chiten: string,
	a: string,
	b: string,
	x: number,
	z: number
): Rakuseki.Fusagi
	local ka, kb = find(kyotenList, a), find(kyotenList, b)
	local dx, dz = kb.x - ka.x, kb.z - ka.z
	local length = math.sqrt(dx * dx + dz * dz)
	local ux, uz = dx / length, dz / length
	return {
		chiten = chiten,
		kyotenA = a,
		kyotenB = b,
		narabi = { x = x, z = z, ux = -uz, uz = ux, hu = 16, hv = 7 },
	}
end

-- 試験用ステージの R1（中央と東の間）
local function shikenR1(kyotenList: { Hoshin.Kyoten }): Rakuseki.Fusagi
	return iwaOf(kyotenList, "R1", "Chuo", "Higashi", 110, -30)
end

-- 点の、岩の並びの真ん中の線から区間の向き（kyotenA から kyotenB）への距離
local function gawaKyori(fusagi: Rakuseki.Fusagi, point: Hoshin.Point): number
	local narabi = fusagi.narabi
	return (point.x - narabi.x) * narabi.uz - (point.z - narabi.z) * narabi.ux
end

test(
	"道の障壁なしで今いる道が落石で塞がれた上忍は、岩（iwa）を渡すと、部隊と同じく道に沿って岩を越えずに向かえる端の拠点から"
		.. "測り、岩の向こうの最後に着いた拠点へ向かわない（#114 の PM判断 2026-10-27 11:46 の4。データの歩きが岩の手前で止まるので、"
		.. "前の測り方では岩の手前で待ち続けた）",
	function()
		local kyotenList, tsunagariList = iga1()
		block(tsunagariList, "Chufuku", "FumaHonjin", "Tekigun")
		-- 峠の中腹から風魔の本陣へ歩く途中で、岩（(0, -630)）の向こう（風魔の本陣の側）にいる、部隊を失った上忍
		local iwa = { iwaOf(kyotenList, "Rx", "Chufuku", "FumaHonjin", 0, -630) }
		local function tochu(item: { Rakuseki.Fusagi }?): Hoshin.Jonin
			return {
				id = "ShikenJonin2",
				gun = "Tekigun",
				position = { x = 0, z = -700 },
				kyoten = "Chufuku",
				mokutekiKyoten = "FumaHonjin",
				atKyoten = false,
				iwa = item,
			}
		end
		expect(gawaKyori(iwa[1], { x = 0, z = -700 }) > 0).toBe(true)
		-- 岩を渡さなければ（前の測り方）、岩の向こうの峠の中腹へ引き返すとみなして待つ
		expect(Hoshin.decideJonin(tochu(nil), kyotenList, tsunagariList, {}, PARAMS)).toEqual({
			kind = "Stay",
			kyoten = nil,
			next = nil,
			riyu = "KeiroNashi",
		})
		-- 岩を渡すと、岩を越えずに向かえる風魔の本陣から測り、障壁ありの hashi と同じ合流先（崖上）へ風魔の本陣を通って向かう
		local withIwa = Hoshin.decideJonin(tochu(iwa), kyotenList, tsunagariList, {}, PARAMS)
		expect(withIwa).toEqual({ kind = "Kyoten", kyoten = "Gakeue", next = "FumaHonjin", riyu = "Gouryu" })
		local withHashi = tochu(nil)
		withHashi.hashi = { FumaHonjin = 70 }
		expect(Hoshin.decideJonin(withHashi, kyotenList, tsunagariList, {}, PARAMS)).toEqual(withIwa)
		-- 岩が上忍より風魔の本陣の側（上忍は峠の中腹の側）なら、峠の中腹からだけ測る（峠の中腹は本陣へつながらないので待つ）
		local mae = { iwaOf(kyotenList, "Rx", "Chufuku", "FumaHonjin", 0, -730) }
		expect(Hoshin.decideJonin(tochu(mae), kyotenList, tsunagariList, {}, PARAMS)).toEqual({
			kind = "Stay",
			kyoten = nil,
			next = nil,
			riyu = "KeiroNashi",
		})
		-- 今いる道に岩が無ければ（離れた門前と川辺の間の岩だけ）、岩を渡さないときと同じ
		local _, unblocked = iga1()
		local tooku = { iwaOf(kyotenList, "Ry", "Monzen", "Kawabe", 150, 180) }
		expect(Hoshin.decideJonin(tochu(tooku), kyotenList, unblocked, {}, PARAMS)).toEqual(
			Hoshin.decideJonin(tochu(nil), kyotenList, unblocked, {}, PARAMS)
		)
	end
)

-- 道の障壁なしの、部隊を失った上忍のデータの歩き（#114 の PM判断 2026-10-27 13:51 の4「部隊を失った将が障壁なしの岩前で止まり
-- 続けうる件」）。HoshinService の判断（2 秒ごと。applyJonin・applyTanki・walkJonin・routeOf）と JoninService の歩き（0.5 秒ごと。
-- walkKikan）をまねる。最後に着いた拠点の範囲の中からは道の経由点をたどり、外からは次の拠点の中心へまっすぐ歩き（上忍の歩く速さ
-- 14 × 0.5 秒）、MichiShoheki.aruku（障壁なし）で自分の軍を止める落石の岩の手前で止まる

-- 試験用ステージの R2（味方軍の本陣と西の間の道の曲がり角の経由点 (-150, 220)）に岩を落とし、区間を両軍とも通れなくする。
-- 兵站線を切るのは発動者の相手の軍 heitansen
local function shikenR2(
	kyotenList: { Hoshin.Kyoten },
	tsunagariList: { Hoshin.Tsunagari },
	heitansen: any
): Rakuseki.Fusagi
	for _, item in tsunagariList do
		if Haichi.pairKey(item.kyotenA, item.kyotenB) == Haichi.pairKey("MikataHonjin", "Nishi") then
			item.blocked = { Mikatagun = true, Tekigun = true }
			item.heitansen = { [heitansen] = true }
		end
	end
	return iwaOf(kyotenList, "R2", "MikataHonjin", "Nishi", -150, 220)
end

-- 判断（decideJonin の JoninDecision と decideTanki の Decision の、歩かせるのに使う所）
type Handan = { kind: string, kyoten: string?, next: string?, riyu: string? }

-- 部隊を失った上忍（軍 gun。最後に着いた拠点 tsuita）を、start から seconds 秒、判断（decideJonin。mode を渡すと単騎の decideTanki）で
-- 決めた拠点へ歩かせる。最後の判断と、0.5 秒ごとの位置、最後に着いた拠点、歩いている拠点（歩いていなければ nil）、岩の線を越えたかを返す
local function joninAruki(
	kyotenList: { Hoshin.Kyoten },
	tsunagariList: { Hoshin.Tsunagari },
	iwa: Rakuseki.Fusagi,
	gun: any,
	start: Hoshin.Point,
	tsuita: string?,
	seconds: number,
	mode: string?
): (Handan, { Hoshin.Point }, string?, string?, boolean)
	local n = iwa.narabi
	local kisei: MichiShoheki.Kisei = {
		fusagi = {
			{
				id = `Fusagi:{iwa.chiten}`,
				kind = "Fusagi",
				x = n.x,
				z = n.z,
				ux = n.ux,
				uz = n.uz,
				hu = n.hu,
				hv = n.hv,
				ref = iwa.chiten,
			},
		},
	}
	local position = { x = start.x, z = start.z }
	local last = tsuita
	local kikan: { kyoten: string, points: { Hoshin.Point } }? = nil
	local previous: any = nil
	local handan: Handan = { kind = "Stay" }
	local walkGap: number? = nil
	local track: { Hoshin.Point } = {}
	local koeta = false
	-- HoshinService の routeOf と同じ（最後に着いた拠点の範囲の中なら道の経由点をたどり、外なら拠点の中心へまっすぐ）
	local function routeOf(hop: string): { Hoshin.Point }
		local points: { Hoshin.Point } = {}
		if last and inside(find(kyotenList, last), position) then
			for _, item in tsunagariList do
				local keiyuten = item.keiyuten or {}
				if item.kyotenA == last and item.kyotenB == hop then
					for _, point in keiyuten do
						table.insert(points, { x = point.x, z = point.z })
					end
				elseif item.kyotenA == hop and item.kyotenB == last then
					for index = #keiyuten, 1, -1 do
						table.insert(points, { x = keiyuten[index].x, z = keiyuten[index].z })
					end
				end
			end
		end
		local center = find(kyotenList, hop)
		table.insert(points, { x = center.x, z = center.z })
		return points
	end
	for step = 0, math.floor(seconds / 0.5) - 1 do
		if step % 4 == 0 then
			local input: Hoshin.Jonin = {
				id = "ShikenJonin3",
				gun = gun,
				position = { x = position.x, z = position.z },
				kyoten = last,
				mokutekiKyoten = if kikan then kikan.kyoten else nil,
				atKyoten = last ~= nil and inside(find(kyotenList, last), position),
				previous = if mode then nil else previous,
				iwa = { iwa },
			}
			if mode then
				handan = Hoshin.decideTanki(input, mode, previous, kyotenList, tsunagariList, {}, PARAMS) :: any
			else
				handan = Hoshin.decideJonin(input, kyotenList, tsunagariList, {}, PARAMS) :: any
			end
			previous = handan
			-- HoshinService の walkJonin と同じ（同じ拠点へ歩いている間は道筋をたどり直さない。範囲に入って中心へ近づかなければ着いた
			-- ことにする）
			local target = handan.kyoten
			if handan.kind ~= "Kyoten" or not target then
				kikan = nil
			elseif handan.next or not inside(find(kyotenList, target), position) then
				local hop = handan.next or target
				local current = kikan
				if not current or current.kyoten ~= hop then
					walkGap = nil
					kikan = { kyoten = hop, points = routeOf(hop) }
				elseif inside(find(kyotenList, hop), position) then
					local center = find(kyotenList, hop)
					local before = walkGap
					walkGap = math.sqrt((position.x - center.x) ^ 2 + (position.z - center.z) ^ 2)
					if before and (walkGap :: number) >= before - 1 then
						walkGap = nil
						last = hop
						kikan = nil
					end
				else
					walkGap = nil
				end
			end
		end
		local current = kikan
		if current then
			local x, z, rest = position.x, position.z, 7
			while current.points[1] and rest > 0 do
				local point = current.points[1]
				local arrived
				x, z, arrived, rest = MichiShoheki.aruku(nil, x, z, point.x, point.z, rest, 0, nil, kisei)
				if not arrived then
					break
				end
				table.remove(current.points, 1)
			end
			if MichiShoheki.iwaKoeru(nil, position.x, position.z, x, z, kisei) then
				koeta = true
			end
			position = { x = x, z = z }
			if #current.points == 0 then
				last = current.kyoten
				kikan = nil
			end
		end
		table.insert(track, { x = position.x, z = position.z })
	end
	return handan, track, last, if kikan then kikan.kyoten else nil, koeta
end

-- 0.5 秒ごとの位置の、最後の kazu 個が同じ位置か（止まっている）
local function tomatteiru(track: { Hoshin.Point }, kazu: number): boolean
	local last = track[#track]
	for index = math.max(#track - kazu + 1, 1), #track do
		local point = track[index]
		if math.abs(point.x - last.x) > 1e-6 or math.abs(point.z - last.z) > 1e-6 then
			return false
		end
	end
	return true
end

test(
	"道の障壁なしで、曲がった道の角の岩（試験用ステージの R2）の並びの端の外にいる部隊を失った上忍は、道に沿えば岩の手前の側の"
		.. "端でも、まっすぐ歩く道筋が岩の並びにかかる拠点から測らない（#114 の PM判断 2026-10-27 13:51 の4。角の外では、道に沿った"
		.. "位置が岩と同じ所になって両端から測り、岩の端にかかる西へまっすぐ歩いて岩の手前で止まり続けた）",
	function()
		local kyotenList, tsunagariList = shiken()
		local iwa = shikenR2(kyotenList, tsunagariList, "Tekigun")
		local mikataHonjin, nishi = find(kyotenList, "MikataHonjin"), find(kyotenList, "Nishi")
		-- 岩の並びの北西の端の外（並びの真ん中から並ぶ向きに 21.2）で、並びの真ん中の線より本陣の側（区間の向きに -7.1）
		local here = { x = -160, z = 240 }
		expect(gawaKyori(iwa, here) < 0).toBe(true)
		expect(Rakuseki.yokogiru({ iwa.narabi }, here.x, here.z, nishi.x, nishi.z, 0)).toBe(true)
		expect(Rakuseki.yokogiru({ iwa.narabi }, here.x, here.z, mikataHonjin.x, mikataHonjin.z, 0)).toBe(false)
		local walker: Hoshin.Butai = {
			id = "ShikenJonin3",
			gun = "Mikatagun",
			position = here,
			hoshin = "Boei",
			tanto = "MikataHonjin",
			kyoten = "MikataHonjin",
			mokutekiKyoten = nil,
			atKyoten = false,
			iwa = { iwa },
		}
		-- 道に沿って歩く部隊（massugu なし。今までどおり）は、角の外では岩の真ん中の線の上とみなして両端から測る
		local michi = Hoshin.kitenOf(walker, kyotenList, tsunagariList)
		expect(michi.michi).toBe("MikataHonjin-Nishi")
		expect(michi.kiten.Nishi ~= nil and michi.kiten.MikataHonjin ~= nil).toBe(true)
		-- まっすぐ歩く上忍は、岩の端にかかる西から測らない
		walker.massugu = true
		local massugu = Hoshin.kitenOf(walker, kyotenList, tsunagariList)
		expect(massugu.kiten.Nishi).toBe(nil)
		expect(massugu.kiten.MikataHonjin).toBe(michi.kiten.MikataHonjin)
		-- 最後に着いた拠点の範囲の中にいれば（道の経由点をたどる）見ない
		walker.position = { x = mikataHonjin.x - 50, z = mikataHonjin.z }
		walker.atKyoten = true
		walker.mokutekiKyoten = "Nishi"
		walker.massugu = nil
		local naka = Hoshin.kitenOf(walker, kyotenList, tsunagariList).kiten
		walker.massugu = true
		expect(Hoshin.kitenOf(walker, kyotenList, tsunagariList).kiten).toEqual(naka)
		-- 判断も同じ。中央が味方軍の拠点なら、西を通らずに本陣を通って中央へ合流する（前は西を通る道筋を選んだ）
		local function jonin(tsuita: string): Hoshin.Jonin
			return {
				id = "ShikenJonin3",
				gun = "Mikatagun",
				position = here,
				kyoten = tsuita,
				mokutekiKyoten = nil,
				atKyoten = false,
				iwa = { iwa },
			}
		end
		setGun(kyotenList, "Chuo", "Mikatagun")
		expect(Hoshin.decideJonin(jonin("MikataHonjin"), kyotenList, tsunagariList, {}, PARAMS)).toEqual({
			kind = "Kyoten",
			kyoten = "Chuo",
			next = "MikataHonjin",
			riyu = "Gouryu",
		})
		-- 突撃も（中央は敵軍の拠点）、本陣を通って中央を攻める（前は西を通る道筋を選んだ）
		setGun(kyotenList, "Chuo", "Tekigun")
		local totsugeki = Hoshin.decideTanki(jonin("Nishi"), "Totsugeki", nil, kyotenList, tsunagariList, {}, PARAMS)
		expect({ totsugeki.kind, totsugeki.kyoten, totsugeki.next, totsugeki.riyu }).toEqual({
			"Kyoten",
			"Chuo",
			"MikataHonjin",
			"Koryaku",
		})
	end
)

test(
	"実移動: 道の障壁なしで、R2 の岩の並びの北西の端の外から歩く部隊を失った上忍は、岩の手前で止まり続けず、本陣を通って中央へ着く。"
		.. "岩の並びの西の側にいれば西を通って着くか、行ける合流先が無ければ拠点へ歩くとせずにその場で待つ。岩の線は越えない"
		.. "（#114 の PM判断 2026-10-27 13:51 の4。前は西か本陣へまっすぐ向かって岩の端の手前で止まり、拠点へ歩く判断のまま動かなかった）",
	function()
		local kyotenList, tsunagariList = shiken()
		local iwa = shikenR2(kyotenList, tsunagariList, "Tekigun")
		-- 突撃（中央は敵軍の拠点）は本陣を通って中央を攻め、中にとどまる
		local handan, track, last, walking, koeta =
			joninAruki(kyotenList, tsunagariList, iwa, "Mikatagun", { x = -160, z = 240 }, "Nishi", 60, "Totsugeki")
		expect({ handan.kind, handan.kyoten, handan.riyu, last, walking, koeta }).toEqual({
			"Kyoten",
			"Chuo",
			"Koryaku",
			"Chuo",
			nil,
			false,
		})
		expect(passes(track, 0, 280, 7)).toBe(true)
		-- 合流（中央は味方軍の拠点）も、本陣を通って中央へ着いて防備する
		setGun(kyotenList, "Chuo", "Mikatagun")
		handan, track, last, walking, koeta =
			joninAruki(kyotenList, tsunagariList, iwa, "Mikatagun", { x = -160, z = 240 }, "MikataHonjin", 60)
		expect({ handan.kind, handan.kyoten, handan.riyu, last, walking, koeta }).toEqual({
			"Kyoten",
			"Chuo",
			"Bobi",
			"Chuo",
			nil,
			false,
		})
		expect(passes(track, 0, 280, 7)).toBe(true)
		-- 岩の並びの西の側（区間の向きに +7）の北西の端の外。突撃は西を通って中央を攻める
		setGun(kyotenList, "Chuo", "Tekigun")
		local nishiGawa = { x = -170, z = 230 }
		expect(gawaKyori(iwa, nishiGawa) > 0).toBe(true)
		handan, track, last, walking, koeta =
			joninAruki(kyotenList, tsunagariList, iwa, "Mikatagun", nishiGawa, "Nishi", 60, "Totsugeki")
		expect({ handan.kyoten, last, walking, koeta }).toEqual({ "Chuo", "Chuo", nil, false })
		expect(passes(track, -220, 60, 7)).toBe(true)
		-- 合流は、西が本陣から道でたどれず（岩で塞がれ、中央は敵軍）、本陣へは岩の端にかかるので、拠点へ歩くとせずにその場で待つ
		-- （前は本陣へまっすぐ向かって岩の端の手前で止まり、合流の判断のまま動かなかった）
		handan, track, last, walking, koeta =
			joninAruki(kyotenList, tsunagariList, iwa, "Mikatagun", nishiGawa, "MikataHonjin", 20)
		expect({ handan.kind, walking, koeta }).toEqual({ "Stay", nil, false })
		expect(track[#track]).toEqual(nishiGawa)
	end
)

test(
	"実移動: 道の障壁なしで、R2 の曲がり角の近く（岩の中心から縦横 36 以内）のどこから歩き始めても、部隊を失った上忍（合流・突撃、"
		.. "両軍、中央の所属の2通り、最後に着いた拠点の2通り）は、拠点へ歩く判断のまま岩の手前で止まり続けず、岩の線を越えない"
		.. "（#114 の PM判断 2026-10-27 13:51 の4）",
	function()
		local bad: { string } = {}
		for _, gun in { "Mikatagun", "Tekigun" } do
			for _, chuo in { "Tekigun", "Mikatagun" } do
				local kyotenList, tsunagariList = shiken()
				setGun(kyotenList, "Chuo", chuo)
				-- 岩は相手の軍が落とした（自分の軍の兵站線を切る）
				local iwa = shikenR2(kyotenList, tsunagariList, gun)
				for _, mode in { "Gouryu", "Totsugeki" } do
					for _, tsuita in { "MikataHonjin", "Nishi" } do
						for dx = -36, 36, 4 do
							for dz = -36, 36, 4 do
								local start = { x = -150 + dx, z = 220 + dz }
								if Rakuseki.narabiNoNaka(iwa.narabi, start.x, start.z, 0) then
									continue
								end
								local _, track, _, walking, koeta = joninAruki(
									kyotenList,
									tsunagariList,
									iwa,
									gun,
									start,
									tsuita,
									40,
									if mode == "Totsugeki" then mode else nil
								)
								if koeta or (walking ~= nil and tomatteiru(track, 40)) then
									table.insert(bad, `{gun} {chuo} {mode} {tsuita} ({start.x}, {start.z}) {walking}`)
								end
							end
						end
					end
				end
			end
		end
		expect(bad).toEqual({})
	end
)

test(
	"実移動: 岩を越えた所で道を塞がれた部隊は、岩の向こうの最後にいた拠点（中央）へ引き返さず、今いる側（東）で待ち、"
		.. "行き先が判断ごとに入れ替わらない（#99 の PM判断 2026-10-23 15:45。前は中央へ岩を通り抜けて引き返した）",
	function()
		local kyotenList, tsunagariList = shiken()
		-- 味方軍が中央を落とし、中央から東へ向かう途中で岩（R1 の (110, -30)）を越えた所で、中央と東の間を落石で塞がれた
		setGun(kyotenList, "Chuo", "Mikatagun")
		block(tsunagariList, "Chuo", "Higashi", "Mikatagun")
		local r1 = shikenR1(kyotenList)
		local data = butaiData(kyotenList, "Mikatagun", "Chuo")
		local higashi = find(kyotenList, "Higashi")
		Butai.setMokutekichi(data, { x = higashi.x, z = higashi.z }, {}, "Higashi")
		data.position = { x = 155, z = -42 }
		expect(gawaKyori(r1, data.position) > 0).toBe(true)
		local decisions, track = simulate(kyotenList, tsunagariList, shikenMichi(), data, "Nishi", nil, 12, { r1 })
		-- 今いる側の東は敵軍の拠点で、東から先は塞がれた中央への道だけ（孤立して、つなぎ直す拠点も無い）なので、岩を越えずに
		-- その場で待つ（経路なし）。判断し直しても変わらない
		for _, decision in decisions do
			expect(decision.kind).toBe("Stay")
			expect(decision.riyu).toBe("KeiroNashi")
		end
		-- 岩の向こう（中央の側）へ一度も出ない
		for _, point in track do
			expect(gawaKyori(r1, point) > 0).toBe(true)
		end
		-- 岩を渡さなければ（前の判断）、中央へまっすぐ引き返す
		local before = Hoshin.decide({
			id = "B",
			gun = "Mikatagun",
			position = { x = 155, z = -42 },
			hoshin = "Koryaku",
			tanto = "Nishi",
			kyoten = "Chuo",
			mokutekiKyoten = "Higashi",
			atKyoten = false,
		}, kyotenList, tsunagariList, {}, PARAMS)
		expect(before.next).toBe("Chuo")
	end
)

test(
	"実移動（伊賀1の代表の道）: 竹林から門前へ攻める敵軍の部隊は、R1 の岩（道の曲がり角）を越えた所で岩を落とされたら竹林へ"
		.. "引き返さずに門前を突破しに行き、岩の手前で落とされたら竹林へ下がる。どちらも岩を横切らない（#99 の PM判断 2026-10-23 15:45）",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 竹林を落として門前へ向かう敵軍の攻略の部隊。門前と竹林の間を、R1（道の経由点 (-170, 230) の曲がり角）の岩で塞がれた
		setGun(kyotenList, "Chikurin", "Tekigun")
		block(tsunagariList, "Monzen", "Chikurin", "Tekigun")
		-- 判断に渡すつながりにも、道の経由点を渡す（HoshinService と同じ。今いる道と道に沿った位置を測る）
		for _, tsunagari in tsunagariList do
			for _, michi in IGA1_MICHI do
				if
					Haichi.pairKey(michi.kyotenA, michi.kyotenB) == Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)
				then
					tsunagari.keiyuten = michi.keiyuten
				end
			end
		end
		local r1 = iwaOf(kyotenList, "R1", "Monzen", "Chikurin", -170, 230)
		local monzen = find(kyotenList, "Monzen")
		for _, item in
			{
				{ x = -120, z = 250.6, saki = "Monzen", gawa = -1 },
				{ x = -200, z = 195.4, saki = "Chikurin", gawa = 1 },
			}
		do
			local data = butaiData(kyotenList, "Tekigun", "Chikurin")
			Butai.setMokutekichi(data, { x = monzen.x, z = monzen.z }, {}, "Monzen")
			if item.gawa > 0 then
				-- 曲がり角の手前（竹林の側）は、曲がり角を通って門前へ向かう道筋
				Butai.setMokutekichi(data, { x = monzen.x, z = monzen.z }, { { x = -170, z = 230 } }, "Monzen")
			end
			data.position = { x = item.x, z = item.z }
			expect(gawaKyori(r1, data.position) * item.gawa > 0).toBe(true)
			local decisions, track = simulate(kyotenList, tsunagariList, IGA1_MICHI, data, "Fumoto", nil, 12, { r1 })
			for _, decision in decisions do
				expect(decision.kyoten).toBe(item.saki)
			end
			for _, point in track do
				expect(gawaKyori(r1, point) * item.gawa > 0).toBe(true)
			end
		end
		-- 岩を渡さなければ（前の判断）、岩を越えた所からも竹林へまっすぐ引き返す
		local before = Hoshin.decide({
			id = "B",
			gun = "Tekigun",
			position = { x = -120, z = 250.6 },
			hoshin = "Koryaku",
			tanto = "Fumoto",
			kyoten = "Chikurin",
			mokutekiKyoten = "Monzen",
			atKyoten = false,
		}, kyotenList, tsunagariList, {}, PARAMS)
		expect(before.kyoten).toBe("Chikurin")
		expect(before.next).toBe("Chikurin")
	end
)

test(
	"今いる道に自分の軍を止める岩があれば、道に沿って岩を越えずに向かえる端の拠点から測る。岩の手前なら最後にいた拠点、"
		.. "岩を越えた所なら向かっていた拠点（#99 の PM判断 2026-10-23 15:45）",
	function()
		local kyotenList, tsunagariList = shiken()
		block(tsunagariList, "Chuo", "Higashi", "Tekigun")
		local r1 = shikenR1(kyotenList)
		-- 東から中央へ向かう敵軍の防衛の部隊（担当は東）
		local function at(x: number, z: number): Hoshin.Butai
			local item = butai("Boei", "Tekigun", "Higashi")
			item.atKyoten = false
			item.mokutekiKyoten = "Chuo"
			item.position = { x = x, z = z }
			item.iwa = { r1 }
			return item
		end
		-- 岩を越えた所（中央の側）。中央へ向かい、東へは岩を越えて戻らない
		local koeta = at(98, -27)
		expect(gawaKyori(r1, koeta.position) < 0).toBe(true)
		local kiten = Hoshin.kitenOf(koeta, kyotenList, tsunagariList)
		expect(kiten.michi).toBe("Chuo-Higashi")
		expect(kiten.kiten.Higashi).toBe(nil)
		expect(kiten.kiten.Chuo ~= nil).toBe(true)
		local decision = Hoshin.decide(koeta, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kind).toBe("Kyoten")
		expect(decision.kyoten).toBe("Chuo")
		expect(decision.next).toBe("Chuo")
		expect(decision.riyu).toBe("Kikan")
		-- 岩の手前（東の側）。東へ戻る
		local mae = at(125, -34)
		expect(gawaKyori(r1, mae.position) > 0).toBe(true)
		local back = Hoshin.decide(mae, kyotenList, tsunagariList, {}, PARAMS)
		expect(back.kyoten).toBe("Higashi")
		expect(back.next).toBe("Higashi")
		expect(Hoshin.kitenOf(mae, kyotenList, tsunagariList).kiten.Chuo).toBe(nil)
		-- 窓口の確かめ用の、岩の並びの真ん中の線からの距離
		local kyori = Hoshin.iwaKyoriOf(koeta) :: { [string]: number }
		expect(kyori.R1).toBeNear(gawaKyori(r1, koeta.position))
		expect(Hoshin.iwaKyoriOf(butai("Boei", "Tekigun", "Higashi"))).toBe(nil)
	end
)

test(
	"今いる道の両側に岩があれば、向かえる端が無いのでその場で待つ（経路なし。岩を越えず、ワープもしない。#99）",
	function()
		local kyotenList, tsunagariList = shiken()
		block(tsunagariList, "Chuo", "Higashi", "Tekigun")
		local item = butai("Boei", "Tekigun", "Higashi")
		item.atKyoten = false
		item.mokutekiKyoten = "Chuo"
		item.position = { x = 110, z = -30 }
		item.iwa = {
			iwaOf(kyotenList, "R1a", "Chuo", "Higashi", 60, -16.4),
			iwaOf(kyotenList, "R1b", "Chuo", "Higashi", 160, -43.6),
		}
		expect(Hoshin.kitenOf(item, kyotenList, tsunagariList).kiten).toEqual({})
		local decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kind).toBe("Stay")
		expect(decision.riyu).toBe("KeiroNashi")
	end
)

test(
	"岩を渡さない部隊と、今いる道に岩の無い部隊は、今までと同じ判断（#99。通れる軍の決まりは変えない）",
	function()
		local kyotenList, tsunagariList = shiken()
		block(tsunagariList, "Chuo", "Higashi", "Tekigun")
		local r1 = shikenR1(kyotenList)
		-- 敵軍を止める岩の東の、味方軍の救援の部隊（岩は渡さない）は、中央と東の間を今までどおり通る
		setGun(kyotenList, "Chuo", "Mikatagun")
		local chuo = find(kyotenList, "Chuo")
		chuo.taikyuRate = 0.5
		chuo.kogeki = true
		local mikata = butai("Kyuen", "Mikatagun", "Higashi", "Nishi")
		mikata.atKyoten = false
		mikata.mokutekiKyoten = "Chuo"
		mikata.position = { x = 125, z = -34 }
		local decision = Hoshin.decide(mikata, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kyoten).toBe("Chuo")
		expect(decision.next).toBe("Chuo")
		mikata.iwa = {}
		expect(Hoshin.decide(mikata, kyotenList, tsunagariList, {}, PARAMS)).toEqual(decision)
		-- 敵軍の部隊でも、今いる道（西と中央の間）に岩が無ければ、岩を渡しても今までと同じ
		local teki = butai("Koryaku", "Tekigun", "Chuo")
		teki.atKyoten = false
		teki.mokutekiKyoten = "Nishi"
		teki.position = { x = -120, z = 34 }
		local plain = Hoshin.decide(teki, kyotenList, tsunagariList, {}, PARAMS)
		teki.iwa = { r1 }
		expect(Hoshin.decide(teki, kyotenList, tsunagariList, {}, PARAMS)).toEqual(plain)
	end
)

test(
	"防衛の部隊は、まっすぐ向かう道筋が自分の軍を止める岩を横切る相手を迎え撃たない。岩のこちら側の相手は今までどおり迎え撃つ（#99）",
	function()
		local kyotenList, tsunagariList = shiken()
		block(tsunagariList, "Chuo", "Higashi", "Tekigun")
		local r1 = shikenR1(kyotenList)
		local params = table.clone(PARAMS)
		params.GeigekiDistance = 150
		-- 東にとどまる敵軍の防衛の部隊と、岩の向こう（中央の側）の味方軍の部隊
		local item = butaiIn(kyotenList, "Boei", "Tekigun", "Higashi")
		local mukou: Hoshin.Teki = { id = "Mikata1", gun = "Mikatagun", position = { x = 90, z = -25 } }
		expect(gawaKyori(r1, mukou.position) < 0).toBe(true)
		-- 岩を渡さなければ（前の判断）、岩の向こうへまっすぐ迎え撃ちに行く
		expect(Hoshin.decide(item, kyotenList, tsunagariList, { mukou }, params).kind).toBe("Butai")
		item.iwa = { r1 }
		local decision = Hoshin.decide(item, kyotenList, tsunagariList, { mukou }, params)
		expect(decision.kind).toBe("Kyoten")
		expect(decision.kyoten).toBe("Higashi")
		expect(decision.riyu).toBe("Shubi")
		-- 岩のこちら側の相手は迎え撃つ（岩の向こうの相手の方が担当の拠点に近くても選ばない）
		local kocchi: Hoshin.Teki = { id = "Mikata2", gun = "Mikatagun", position = { x = 175, z = 40 } }
		local geigeki = Hoshin.decide(item, kyotenList, tsunagariList, { mukou, kocchi }, params)
		expect(geigeki.kind).toBe("Butai")
		expect(geigeki.butai).toBe("Mikata2")
		-- 道筋を見る関数を渡せば、それで決める（HoshinService は道の障壁を置いている間、範囲の中の道筋で見る）
		item.yokogiru = function(to: Hoshin.Point): boolean
			return to.z > 0
		end
		local kansu = Hoshin.decide(item, kyotenList, tsunagariList, { mukou, kocchi }, params)
		expect(kansu.kind).toBe("Butai")
		expect(kansu.butai).toBe("Mikata1")
	end
)

test(
	"迎え撃った帰りに担当の拠点へまっすぐ向かう道筋が自分の軍を止める岩を横切るなら、まっすぐは向かわず、通れる道を回る（#99）",
	function()
		-- 敵軍の拠点 A・B・E。A と B の間を (100, 0) の岩で塞がれた。担当の B から A の近くまで迎え撃ちに出た防衛の部隊が、
		-- A と E の間の道の近くにいる
		local kyotenList = {
			kyoten("A", "Tekigun", 0, 0),
			kyoten("B", "Tekigun", 200, 0),
			kyoten("E", "Tekigun", 100, 150),
		}
		local tsunagariList: { Hoshin.Tsunagari } = {
			{ kyotenA = "A", kyotenB = "B" },
			{ kyotenA = "A", kyotenB = "E" },
			{ kyotenA = "E", kyotenB = "B" },
		}
		block(tsunagariList, "A", "B", "Tekigun")
		local item = butai("Boei", "Tekigun", "B")
		item.atKyoten = false
		item.position = { x = 30, z = 25 }
		-- 岩を渡さなければ、B へまっすぐ戻る（岩の上を通る）
		local plain = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(plain.kyoten).toBe("B")
		expect(plain.next).toBe("B")
		item.iwa = { iwaOf(kyotenList, "R", "A", "B", 100, 0) }
		local kiten = Hoshin.kitenOf(item, kyotenList, tsunagariList)
		expect(kiten.michi).toBe("A-E")
		expect(kiten.kiten.B).toBe(nil)
		-- E を回って B へ戻る
		local decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kyoten).toBe("B")
		expect(decision.next).toBe("E")
		expect(decision.riyu).toBe("Kikan")
	end
)

-- 拠点の外で戦い終えた伏兵部隊の道筋（#113 の PM判断 2026-10-21 21:35）。10/21 の Studio の報告と同じ、試験用ステージの
-- 西と中央の間の道の上（西の中心から 103、中央の中心から 125）で戦い終えた味方軍の伏兵部隊。最後に着いた拠点は無く、
-- 担当の拠点は西（HoshinService が担当の拠点から来たものとして判断に渡す）

local FUKUHEI_ICHI: Hoshin.Point = { x = -120, z = 34 }

-- 戦い終えた伏兵部隊のデータ（最後に着いた拠点なし）
local function fukuheiData(): Butai.Butai
	return {
		id = "Fukuhei1",
		gun = "Mikatagun",
		position = { x = FUKUHEI_ICHI.x, z = FUKUHEI_ICHI.z },
		heisu = 13,
		shiki = 50,
		shikiHosei = 0,
		mokutekichi = nil,
		keiyuten = {},
		kyoten = nil,
		mokutekiKyoten = nil,
	}
end

-- 戦い終えた伏兵部隊の判断の入力（HoshinService と同じく、最後に着いた拠点の代わりに担当の拠点の西を渡す）
local function fukuheiButai(heisu: number): Hoshin.Butai
	return {
		id = "Fukuhei1",
		gun = "Mikatagun",
		position = { x = FUKUHEI_ICHI.x, z = FUKUHEI_ICHI.z },
		hoshin = "Koryaku",
		tanto = "Nishi",
		kyoten = "Nishi",
		mokutekiKyoten = nil,
		atKyoten = false,
		heisu = heisu,
	}
end

test(
	"伏兵（#113）: 西 103・中央 125 の道の上で戦い終えた伏兵部隊は、西の中心へ戻らず、道に沿って中央を攻めに行く",
	function()
		local kyotenList, tsunagariList = shiken()
		local nishi, chuo = find(kyotenList, "Nishi"), find(kyotenList, "Chuo")
		expect(math.round(gap(FUKUHEI_ICHI, nishi))).toBe(103)
		expect(math.round(gap(FUKUHEI_ICHI, chuo))).toBe(125)
		-- 今いる道は西と中央の間で、両端まで道に沿って 104.5 と 125.9（道へ出る 1.2 を含む）
		local kiten = Hoshin.kitenOf(fukuheiButai(13), kyotenList, tsunagariList)
		expect(kiten.michi).toBe("Nishi-Chuo")
		expect(math.abs(kiten.kiten.Nishi - 104.5) < 0.1).toBe(true)
		expect(math.abs(kiten.kiten.Chuo - 125.9) < 0.1).toBe(true)
		local data = fukuheiData()
		local decisions, track, arrived = simulate(kyotenList, tsunagariList, shikenMichi(), data, "Nishi", nil, 14)
		-- 最初の判断から、中央へまっすぐ向かう（前は西を次に向かう拠点にして、西の中心をまわっていた）
		expect(decisions[1]).toEqual({
			kind = "Kyoten",
			kyoten = "Chuo",
			next = "Chuo",
			butai = nil,
			position = nil,
			riyu = "Koryaku",
		})
		for _, decision in decisions do
			expect(decision.kyoten).toBe("Chuo")
		end
		-- 西から離れ続け、125 を 12 の速さで約 10.4 秒で着く（西の中心をまわると 103 + 228 で約 28 秒）
		for index = 2, #track do
			expect(gap(track[index], nishi) >= gap(track[index - 1], nishi) - 1e-6).toBe(true)
		end
		local tsuita = nil
		for index, point in track do
			if gap(point, chuo) < 1e-6 then
				tsuita = index
				break
			end
		end
		expect(tsuita ~= nil and tsuita <= 21).toBe(true)
		expect(arrived).toEqual({ "Chuo" })
	end
)

test(
	"伏兵（#113）: 西を通る道筋が要るときと、孤立から帰るときは、今までどおり西へ向かう",
	function()
		-- 中央と東を取り、中央と敵軍の本陣の間を塞いだ。残る敵軍の本陣へは西からの道しか無いので、西を通る
		local kyotenList, tsunagariList = shiken()
		setGun(kyotenList, "Chuo", "Mikatagun")
		setGun(kyotenList, "Higashi", "Mikatagun")
		block(tsunagariList, "Chuo", "TekiHonjin", "Mikatagun")
		local route = Hoshin.decide(fukuheiButai(13), kyotenList, tsunagariList, {}, PARAMS)
		expect(route.kyoten).toBe("TekiHonjin")
		expect(route.next).toBe("Nishi")
		expect(route.riyu).toBe("Koryaku")
		-- 味方軍の本陣と西の間を塞がれ、西が孤立した。中央の守備（30）より兵数（13）が少なければ、西へ下がって待つ（帰還）
		local koritsu, koritsuTsunagari = shiken()
		find(koritsu, "Chuo").shubiHeisu = 30
		block(koritsuTsunagari, "MikataHonjin", "Nishi", "Mikatagun")
		local kikan = Hoshin.decide(fukuheiButai(13), koritsu, koritsuTsunagari, {}, PARAMS)
		expect(kikan).toEqual({
			kind = "Kyoten",
			kyoten = "Nishi",
			next = "Nishi",
			butai = nil,
			position = nil,
			riyu = "Kikan",
		})
		-- 兵数が足りれば、つなぎ直す中央へ道に沿ってまっすぐ向かう（西の中心をまわらない）
		local saisetsuzoku = Hoshin.decide(fukuheiButai(40), koritsu, koritsuTsunagari, {}, PARAMS)
		expect(saisetsuzoku.kyoten).toBe("Chuo")
		expect(saisetsuzoku.next).toBe("Chuo")
		expect(saisetsuzoku.riyu).toBe("Saisetsuzoku")
		-- 今いる道（西と中央の間）を塞がれたら、塞がれた道の先の中央を測り始めに入れず、西へ戻って西からの道で敵軍の本陣を目指す
		local fusagi, fusagiTsunagari = shiken()
		block(fusagiTsunagari, "Nishi", "Chuo", "Mikatagun")
		local kiten = Hoshin.kitenOf(fukuheiButai(13), fusagi, fusagiTsunagari)
		expect(kiten.michi).toBe("Nishi-Chuo")
		expect(kiten.kiten.Chuo).toBe(nil)
		local modoru = Hoshin.decide(fukuheiButai(13), fusagi, fusagiTsunagari, {}, PARAMS)
		expect(modoru.kyoten).toBe("TekiHonjin")
		expect(modoru.next).toBe("Nishi")
	end
)

test(
	"伏兵（#113）: 中央を取って東へ向かう途中で中央と東の間を塞がれたら、塞いでいる間は行き先が往復せず、解いたら東へ進み直す",
	function()
		local kyotenList, tsunagariList = shiken()
		local michi = shikenMichi()
		local higashi = find(kyotenList, "Higashi")
		local data = fukuheiData()
		-- 中央へ着いて攻める
		simulate(kyotenList, tsunagariList, michi, data, "Nishi", nil, 14)
		expect(data.kyoten).toBe("Chuo")
		-- 中央を取ると、東へ向かう（10 秒で中央から 120 進む）
		setGun(kyotenList, "Chuo", "Mikatagun")
		local toHigashi = simulate(kyotenList, tsunagariList, michi, data, "Nishi", nil, 10)
		for _, decision in toHigashi do
			expect(decision.kyoten).toBe("Higashi")
			expect(decision.next).toBe("Higashi")
		end
		-- 中央と東の間を塞ぐ。中央へ引き返して敵軍の本陣を目指し続け、東へ向き直らない（判断 4 回）
		block(tsunagariList, "Chuo", "Higashi", "Mikatagun")
		local blocked, blockedTrack = simulate(kyotenList, tsunagariList, michi, data, "Nishi", nil, 8)
		expect(#blocked).toBe(4)
		for _, decision in blocked do
			expect(decision.kyoten).toBe("TekiHonjin")
			expect(decision.next).toBe("Chuo")
		end
		for index = 2, #blockedTrack do
			expect(gap(blockedTrack[index], higashi) >= gap(blockedTrack[index - 1], higashi) - 1e-6).toBe(true)
		end
		-- 塞ぎを解くと、次の判断で東へ進み直す
		unblock(tsunagariList, "Chuo", "Higashi")
		local reopened, reopenedTrack = simulate(kyotenList, tsunagariList, michi, data, "Nishi", nil, 6)
		for _, decision in reopened do
			expect(decision.kyoten).toBe("Higashi")
			expect(decision.next).toBe("Higashi")
		end
		for index = 2, #reopenedTrack do
			expect(gap(reopenedTrack[index], higashi) < gap(reopenedTrack[index - 1], higashi)).toBe(true)
		end
	end
)

test(
	"実移動: 川辺から門前へ向かう途中で川辺を奪い返されたら、門前へ進まずに川辺へ引き返して突破する",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 川辺から門前へ向かう道の経由点 (170, 220) を過ぎた所
		local data = butaiData(kyotenList, "Tekigun", "Kawabe")
		local monzen = find(kyotenList, "Monzen")
		Butai.setMokutekichi(data, { x = monzen.x, z = monzen.z }, {}, "Monzen")
		data.position = { x = 120, z = 245 }
		local decisions, track = simulate(kyotenList, tsunagariList, IGA1_MICHI, data, "Fumoto", nil, 30)
		for _, decision in decisions do
			expect(decision.riyu).toBe("Toppa")
			expect(decision.kyoten).toBe("Kawabe")
			expect(decision.semesaki).toBe("Monzen")
		end
		for index = 2, #track do
			expect(gap(track[index], monzen) >= gap(track[index - 1], monzen) - 1e-6).toBe(true)
		end
		expect(data.position).toEqual({ x = 300, z = 60 })
	end
)

test(
	"実移動: 部隊を失った上忍は、川辺から道の経由点に沿って門前へ歩いて着き、防備する",
	function()
		local kyotenList, tsunagariList = iga1()
		local jonin = joninIn(kyotenList, "Mikatagun", "Kawabe")
		-- JoninService の歩き方をまねる（上忍の歩く速さ 14、0.5 秒ごと）
		local route: { Hoshin.Point } = {}
		local track: { Hoshin.Point } = {}
		local riyuList: { string } = {}
		for _ = 1, 20 do
			local here = if jonin.kyoten then find(kyotenList, jonin.kyoten) else nil
			jonin.atKyoten = here ~= nil and inside(here, jonin.position)
			local decision = Hoshin.decideJonin(jonin, kyotenList, tsunagariList, {}, PARAMS)
			jonin.previous = decision
			table.insert(riyuList, decision.riyu :: string)
			local hop = decision.next
			if hop and jonin.mokutekiKyoten ~= hop then
				local keiyuten = if jonin.atKyoten and jonin.kyoten
					then Butai.keiyutenBetween(IGA1_MICHI, jonin.kyoten, hop)
					else nil
				route = keiyuten or {}
				local center = find(kyotenList, hop)
				table.insert(route, { x = center.x, z = center.z })
				jonin.mokutekiKyoten = hop
			end
			for _ = 1, 4 do
				if #route > 0 then
					local position, rest = Butai.advance(jonin.position, route, 14 * 0.5)
					jonin.position = position
					route = rest
					if #route == 0 then
						jonin.kyoten = jonin.mokutekiKyoten
						jonin.mokutekiKyoten = nil
					end
				end
				table.insert(track, { x = jonin.position.x, z = jonin.position.z })
			end
		end
		expect(riyuList[1]).toBe("Gouryu")
		expect(riyuList[#riyuList]).toBe("Bobi")
		expect(jonin.kyoten).toBe("Monzen")
		expect(jonin.position).toEqual({ x = 0, z = 300 })
		-- 門前へ近づき続け（離れない）、経由点 (170, 220) を通る
		local monzen = find(kyotenList, "Monzen")
		for index = 2, #track do
			expect(gap(track[index], monzen) <= gap(track[index - 1], monzen) + 1e-6).toBe(true)
		end
		-- 経由点 (170, 220) を通る（0.5 秒で 7 スタッド進む）
		expect(passes(track, 170, 220, 7)).toBe(true)
	end
)

test(
	"撤退する部隊は、離れる拠点の中か後ろ・横の相手からは離れ、進む向きの前の相手（帰り道を塞ぐ相手）とは戦う",
	function()
		local here = { x = 0, z = 0 }
		local north = { x = 0, z = -100 }
		-- 離れる拠点の中の相手（本陣の守備）は、前にいても離れる
		expect(Hoshin.canRidatsu(here, north, { x = 0, z = -20 }, true)).toBe(true)
		-- 後ろと真横は離れる
		expect(Hoshin.canRidatsu(here, north, { x = 0, z = 25 }, false)).toBe(true)
		expect(Hoshin.canRidatsu(here, north, { x = 25, z = 0 }, false)).toBe(true)
		-- 前にいる相手とは戦う
		expect(Hoshin.canRidatsu(here, north, { x = 10, z = -20 }, false)).toBe(false)
	end
)

test(
	"離脱の相手: 攻め先の中か後ろ・横の交戦の相手から離れ、攻め先の中の相手も足して撤退の間は離れたままにする。前の相手とは戦う",
	function()
		local north = { x = 0, z = -1000 }
		-- 攻め先（門前）の中の交戦の相手からは前にいても離れ、攻め先の中のほかの相手（補充の守備）も離れたままにする
		local first = Hoshin.ridatsuAite(
			{ x = 0, z = 0 },
			north,
			{ { id = "Shubi", position = { x = 0, z = -20 }, inSemesaki = true } },
			{ "Hoju" },
			nil
		)
		expect(first.hanareru).toBe(true)
		expect(first.aite).toEqual({ Shubi = true, Hoju = true })
		-- 次の判断で交戦していなくても、前に離れた相手は離れたまま（元の交戦の相手に捕まり直さない）
		local kept = Hoshin.ridatsuAite({ x = 0, z = -24 }, north, {}, {}, first.aite)
		expect(kept.hanareru).toBe(false)
		expect(kept.aite).toEqual({ Shubi = true, Hoju = true })
		-- 後ろから追ってきて交戦した別の相手からも離れ、離れたままの相手に足す
		local behind = Hoshin.ridatsuAite(
			{ x = 0, z = -48 },
			north,
			{ { id = "Oute", position = { x = 0, z = -30 }, inSemesaki = false } },
			{},
			kept.aite
		)
		expect(behind.hanareru).toBe(true)
		expect(behind.aite).toEqual({ Shubi = true, Hoju = true, Oute = true })
		-- 前にいる相手（帰り道を塞ぐ相手）とは戦う（離れない）。前に離れた相手は離れたまま
		local blocked = Hoshin.ridatsuAite(
			{ x = 0, z = -60 },
			north,
			{ { id = "Fusagu", position = { x = 5, z = -80 }, inSemesaki = false } },
			{},
			behind.aite
		)
		expect(blocked.hanareru).toBe(false)
		expect(blocked.aite).toEqual({ Shubi = true, Hoju = true, Oute = true })
		-- 渡した表は書き換えない
		expect(first.aite).toEqual({ Shubi = true, Hoju = true })
	end
)

test(
	"離脱中は、追ってくる元の交戦の相手に捕まり直さず、猶予（RidatsuTime）が切れただけで止まらない。帰り道を塞ぐ相手とは交戦する",
	function()
		-- HoshinService（判断の間隔 2 秒ごとに、離れたままの間を RidatsuTime 延ばす）と、ButaiService（0.5 秒ごとに交戦の相手を
		-- 決めてから進める。速さ 12）をまねる。撤退する部隊は北へ進み、元の交戦の相手（攻め先の守備）は 20 後ろから同じ速さで追う
		local function run(enchou: boolean): (boolean, boolean)
			local nige = { x = 0, z = 0 }
			local oute = { x = 0, z = 20 }
			local fusagu = { x = 0, z = -150 }
			local ahead = { x = 0, z = -1000 }
			local kept =
				Hoshin.ridatsuAite(nige, ahead, { { id = "Oute", position = oute, inSemesaki = true } }, {}, nil).aite
			local untilTime = PARAMS.RidatsuTime
			for step = 0, 39 do
				local now = step * 0.5
				if enchou and step > 0 and step % 4 == 0 then
					kept = Hoshin.ridatsuAite(nige, ahead, {}, {}, kept).aite
					untilTime = now + PARAMS.RidatsuTime
				end
				local apart = if now < untilTime then { Nige = kept } else nil
				local match = Kosen.match({
					{ id = "Nige", gun = "Tekigun", position = nige },
					{ id = "Oute", gun = "Mikatagun", position = oute },
					{ id = "Fusagu", gun = "Mikatagun", position = fusagu },
				}, {}, 30, apart)
				for _, pair in match.pairs do
					if pair.a == "Nige" or pair.b == "Nige" then
						local aite = if pair.a == "Nige" then pair.b else pair.a
						return aite == "Oute", aite == "Fusagu"
					end
				end
				nige = { x = 0, z = nige.z - 6 }
				local dz = nige.z - oute.z
				oute = { x = 0, z = oute.z + math.sign(dz) * math.min(6, math.abs(dz)) }
			end
			return false, false
		end
		local recaptured, fought = run(true)
		expect(recaptured).toBe(false)
		expect(fought).toBe(true)
		-- 延ばさなければ（10/20 の決まり）、猶予が切れた 6 秒後に、追ってきた元の相手に捕まる
		local old = run(false)
		expect(old).toBe(true)
	end
)

test(
	"護衛する部隊は、兵器のそばに着くまでどの相手とも交戦せず（交戦していたら切り上げる）、着いたらとどまって、兵器に近づいた相手と交戦を始める（#346）",
	function()
		-- 半径 25・兵器に近づいた相手の距離 30・止まる場所 12 に固定する（Config.luau の値を調整してもテストが揺れない）
		local p = table.clone(PARAMS)
		p.OkimonoTemae = 12
		p.GoeiHankei = 25
		p.GoeiAiteKyori = 30
		local heiki = { x = 0, z = 125 }
		-- 兵器から遠い所（手前の拠点の南）で、拠点の守備の残りと交戦している護衛の隊。壊しに来る隊は兵器の北 12 にいる
		local tooi = { x = 0, z = 330 }
		local aite: { Hoshin.GoeiAite } = {
			{ id = "Zansen", position = { x = 0, z = 300 }, kosen = true },
			{ id = "Kowashi", position = { x = 0, z = 113 }, kosen = false },
		}
		local mukau = Hoshin.goeiOf(tooi, heiki, aite, p)
		expect(mukau.soba).toBe(false)
		-- 交戦を切り上げ、着くまでどの相手とも交戦を始めない（壊しに来る隊とも、着いてから）
		expect(mukau.hanareru).toBe(true)
		expect(mukau.hanarete).toEqual({ "Zansen", "Kowashi" })
		expect(mukau.hajimeru).toEqual({})
		-- 交戦していなければ切り上げるものは無いが、向かう間は同じく交戦を始めない
		local aruku = Hoshin.goeiOf(tooi, heiki, {
			{ id = "Zansen", position = { x = 0, z = 300 }, kosen = false },
		}, p)
		expect(aruku.hanareru).toBe(false)
		expect(aruku.hanarete).toEqual({ "Zansen" })
		-- 半径のちょうど外はまだ向かう間、ちょうど上からはそば
		expect(Hoshin.goeiOf({ x = 0, z = 125 + p.GoeiHankei + 0.5 }, heiki, aite, p).soba).toBe(false)
		local soba = Hoshin.goeiOf({ x = 0, z = 125 + p.GoeiHankei }, heiki, aite, p)
		expect(soba.soba).toBe(true)
		-- そばでは交戦を切り上げず、離したままの相手も無い（とどまって戦う）。兵器の向こう側（交戦を始める距離の外）でも、
		-- 兵器に近づいた壊しに来る隊とは交戦を始める
		expect(soba.hanareru).toBe(false)
		expect(soba.hanarete).toEqual({})
		expect(soba.hajimeru).toEqual({ "Kowashi" })
		-- （壊しに来る隊は兵器の 12 手前で止まる。25 + 12 は交戦を始める距離 30 より遠い）
		-- もう交戦している相手は足さない。兵器から GoeiAiteKyori より遠い相手とは、こちらからは始めない（そばを離れて追わない）
		local temae = { x = 0, z = 125 + p.OkimonoTemae }
		local tatakau = Hoshin.goeiOf(temae, heiki, {
			{ id = "Kowashi", position = { x = 0, z = 113 }, kosen = true },
			{ id = "Chikai", position = { x = p.GoeiAiteKyori, z = 125 }, kosen = false },
			{ id = "Tooi", position = { x = p.GoeiAiteKyori + 1, z = 125 }, kosen = false },
		}, p)
		expect(tatakau.hanareru).toBe(false)
		expect(tatakau.hanarete).toEqual({})
		expect(tatakau.hajimeru).toEqual({ "Chikai" })
		-- 相手がいなければ何もしない
		local hitori = Hoshin.goeiOf(tooi, heiki, {}, p)
		expect(hitori.hanareru).toBe(false)
		expect(hitori.hanarete).toEqual({})
		expect(hitori.hajimeru).toEqual({})
		-- 値を渡せば、その半径で決める
		local hiroi = table.clone(p)
		hiroi.GoeiHankei = 300
		expect(Hoshin.goeiOf(tooi, heiki, aite, hiroi).soba).toBe(true)
	end
)

test(
	"護衛の判断は、外からの位置の差し替え（倒せない強敵の足止め）より先。護衛でない判断は差し替えが先（#346）",
	function()
		-- A（自分の軍の本陣）— B（落とした自分の戦線の拠点）— C（相手の拠点。B—C は門が閉じていて通れない）
		local kyotenList: { Hoshin.Kyoten } = {
			{ id = "A", gun = "Mikatagun", honjin = true, x = 0, z = 400, taikyuRate = 1, kogeki = false },
			{ id = "B", gun = "Mikatagun", honjin = false, x = 0, z = 270, taikyuRate = 1, kogeki = false },
			{ id = "C", gun = "Tekigun", honjin = true, x = 0, z = 0, taikyuRate = 1, kogeki = false },
		}
		local toji = { Mikatagun = true }
		local tsunagari: { Hoshin.Tsunagari } = {
			{ kyotenA = "A", kyotenB = "B" },
			{ kyotenA = "B", kyotenB = "C", blocked = toji, heitansen = toji },
		}
		local mamorite: Hoshin.Butai = {
			id = "Mikata",
			gun = "Mikatagun",
			position = { x = 0, z = 270 },
			hoshin = "Koryaku",
			tanto = "A",
			kyoten = "B",
			atKyoten = true,
			sensen = { "B", "C" },
		}
		expect(Hoshin.SASHIKAE_YORI_SAKI).toEqual({ "Goei" })
		-- 守られている兵器が無い間は、差し替えが先（判断もしない）
		expect(Hoshin.sashikaeYoriSakiOf(mamorite, kyotenList, tsunagari, {})).toBe(nil)
		-- 自分の戦線の兵器が守られていれば、護衛が先
		mamorite.heikiMachi = { B = { x = 0, z = 125, name = "衝車" } }
		local goei = Hoshin.sashikaeYoriSakiOf(mamorite, kyotenList, tsunagari, {}) :: Hoshin.Decision
		expect(goei.riyu).toBe("Goei")
		expect(Hoshin.sashikaeYoriSakiKa(goei)).toBe(true)
		-- ほかの戦線の兵器だけが守られている間（判断は守備）は、差し替えが先
		mamorite.heikiMachi = { A = { x = 0, z = 330, name = "投石機" } }
		expect(Hoshin.sashikaeYoriSakiOf(mamorite, kyotenList, tsunagari, {})).toBe(nil)
		expect(Hoshin.sashikaeYoriSakiKa({ kind = "Kyoten", kyoten = "B", riyu = "Shubi" })).toBe(false)
		expect(Hoshin.sashikaeYoriSakiKa({ kind = "Stay" })).toBe(false)
		-- 表の理由は、理由の一覧にある
		for _, riyu in Hoshin.SASHIKAE_YORI_SAKI do
			expect(table.find(Hoshin.riyuList, riyu) ~= nil).toBe(true)
		end
	end
)

test(
	"差し替えと判断の先後は 1 か所: 窮地の差し替え（saisaki）は護衛の判断より先、護衛の判断はほかの差し替えより先（#339 #346）",
	function()
		-- 窮地の差し替えは、今の判断が護衛でも護衛でなくても使う
		expect(Hoshin.sashikaeTsukauKa(true, true)).toBe(true)
		expect(Hoshin.sashikaeTsukauKa(true, false)).toBe(true)
		-- ほかの差し替え（足止め・追手）は、護衛の判断には譲る
		expect(Hoshin.sashikaeTsukauKa(false, true)).toBe(false)
		expect(Hoshin.sashikaeTsukauKa(false, false)).toBe(true)
	end
)

test("理由の一覧は重ならない", function()
	local seen: { [string]: boolean } = {}
	for _, riyu in Hoshin.riyuList do
		expect(seen[riyu]).toBe(nil)
		seen[riyu] = true
	end
	local joninSeen: { [string]: boolean } = {}
	for _, riyu in Hoshin.joninRiyuList do
		expect(joninSeen[riyu]).toBe(nil)
		joninSeen[riyu] = true
	end
end)

test(
	"目的地の差し替えを外した部隊は、次の判断まで選び直し（判断を止めていれば停止）。方針で動かさない部隊は理由を外す",
	function()
		expect(Hoshin.releasedRiyuOf(true, true)).toBe("Erabinaoshi")
		expect(Hoshin.releasedRiyuOf(true, false)).toBe("Teishi")
		expect(Hoshin.releasedRiyuOf(false, true)).toBe(nil)
		expect(Hoshin.releasedRiyuOf(false, false)).toBe(nil)
		-- 選び直しは理由の一覧にあり、再編・再編中断（外した差し替えの理由）を残さない
		expect(table.find(Hoshin.riyuList, "Erabinaoshi") ~= nil).toBe(true)
		for _, hoshin in { true, false } do
			for _, enabled in { true, false } do
				local riyu = Hoshin.releasedRiyuOf(hoshin, enabled)
				expect(riyu ~= "Saihen" and riyu ~= "SaihenChudan" and riyu ~= "Sashikae").toBe(true)
			end
		end
	end
)

-- 経路なしの診断（#181 の PM判断 10/21 朝。向かえる合流先が無いときの場面と、候補を外した理由）

test(
	"経路なしの診断: 物理的に通れない道（門前と本陣の間を塞いだ）。候補は孤立と通れない道の先で、塞ぎを戻すと門前を選び直す",
	function()
		local kyotenList, tsunagariList = iga1()
		block(tsunagariList, "IgaHonjin", "Monzen", "Mikatagun")
		local jonin = joninIn(kyotenList, "Mikatagun", "Monzen")
		local shindan = Hoshin.keiroShindan(jonin, kyotenList, tsunagariList, {}, PARAMS)
		expect(shindan.decision).toEqual(Hoshin.decideJonin(jonin, kyotenList, tsunagariList, {}, PARAMS))
		expect(shindan.decision).toEqual({ kind = "Stay", kyoten = nil, next = nil, riyu = "KeiroNashi" })
		expect(shindan.bamen).toBe("Tsukodome")
		expect(shindan.kouho).toEqual({
			Monzen = "Koritsu",
			Chikurin = "Koritsu",
			Kawabe = "Koritsu",
			IgaHonjin = "Tsukodome",
		})
		expect(shindan.torikaeshi).toEqual({})
		-- 塞ぎを戻した次の判断で、今いる門前を選び直す（向かえる先があるので場面は無い）
		for _, tsunagari in tsunagariList do
			tsunagari.blocked = nil
		end
		jonin.previous = shindan.decision
		local reopened = Hoshin.keiroShindan(jonin, kyotenList, tsunagariList, {}, PARAMS)
		expect(reopened.decision).toEqual({ kind = "Kyoten", kyoten = "Monzen", next = nil, riyu = "Bobi" })
		expect(reopened.bamen).toBe(nil)
		expect(reopened.kouho).toEqual({})
	end
)

test(
	"経路なしの診断: 相手の制圧で届かない（門前を奪われた川辺）。取り返す拠点は門前で、取り返すと門前へ歩いて合流する",
	function()
		local kyotenList, tsunagariList = iga1()
		setGun(kyotenList, "Monzen", "Tekigun")
		local jonin = joninIn(kyotenList, "Mikatagun", "Kawabe")
		local shindan = Hoshin.keiroShindan(jonin, kyotenList, tsunagariList, {}, PARAMS)
		expect(shindan.decision.riyu).toBe("KeiroNashi")
		expect(shindan.bamen).toBe("Seiatsu")
		expect(shindan.kouho).toEqual({ Chikurin = "Koritsu", Kawabe = "Koritsu", IgaHonjin = "Seiatsu" })
		-- 峠のふもとなどを取り返しても、門前が相手の拠点のままでは本陣へつながらない
		expect(shindan.torikaeshi).toEqual({ "Monzen" })
		setGun(kyotenList, "Monzen", "Mikatagun")
		jonin.previous = shindan.decision
		local reopened = Hoshin.keiroShindan(jonin, kyotenList, tsunagariList, {}, PARAMS)
		expect(reopened.decision).toEqual({ kind = "Kyoten", kyoten = "Monzen", next = "Monzen", riyu = "Gouryu" })
		expect(reopened.bamen).toBe(nil)
	end
)

test(
	"経路なしの診断: 候補が全部危険。危険な門前の先の竹林と本陣は「危険な拠点の先」で、危険が去ると門前を選び直す",
	function()
		local kyotenList, tsunagariList = iga1()
		local tekiList: { Hoshin.Teki } = {
			{ id = "Teki1", gun = "Tekigun", position = { x = 0, z = 250 } },
		}
		find(kyotenList, "Kawabe").kogeki = true
		local jonin = joninIn(kyotenList, "Mikatagun", "Kawabe")
		local shindan = Hoshin.keiroShindan(jonin, kyotenList, tsunagariList, tekiList, PARAMS)
		expect(shindan.decision).toEqual({ kind = "Stay", kyoten = nil, next = nil, riyu = "Kiken" })
		expect(shindan.bamen).toBe("Kiken")
		-- 竹林は峠のふもと（相手の拠点）を通っても行けるが、門前を通る道のほうが短い
		expect(shindan.kouho).toEqual({
			Monzen = "Kiken",
			Kawabe = "Kiken",
			Chikurin = "KikenKeiyu",
			IgaHonjin = "KikenKeiyu",
		})
		find(kyotenList, "Kawabe").kogeki = false
		jonin.previous = shindan.decision
		local reopened = Hoshin.keiroShindan(jonin, kyotenList, tsunagariList, {}, PARAMS)
		expect(reopened.decision.kyoten).toBe("Monzen")
		expect(reopened.bamen).toBe(nil)
	end
)

test(
	"経路なしの診断: 通れない道と相手の拠点の両方を戻さないと向かえなければ Fukugo、本陣が無ければ Nashi",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 崖下（相手の拠点）にいる味方軍の上忍。竹林も奪われ、竹林から門前・峠のふもとへの道が塞がれた
		setGun(kyotenList, "Chikurin", "Tekigun")
		block(tsunagariList, "Chikurin", "Monzen", "Mikatagun")
		block(tsunagariList, "Chikurin", "Fumoto", "Mikatagun")
		local jonin = joninIn(kyotenList, "Mikatagun", "Gakeshita")
		local shindan = Hoshin.keiroShindan(jonin, kyotenList, tsunagariList, {}, PARAMS)
		expect(shindan.decision.riyu).toBe("KeiroNashi")
		expect(shindan.bamen).toBe("Fukugo")
		expect(shindan.kouho).toEqual({ Monzen = "Fukugo", Kawabe = "Fukugo", IgaHonjin = "Fukugo" })
		-- 本陣が一覧に無い（孤立を判断できない）
		local noHonjin = {}
		for _, item in kyotenList do
			if item.id ~= "IgaHonjin" then
				table.insert(noHonjin, item)
			end
		end
		local nashi = Hoshin.keiroShindan(joninIn(noHonjin, "Mikatagun", "Kawabe"), noHonjin, {}, {}, PARAMS)
		expect(nashi.decision.riyu).toBe("KeiroNashi")
		expect(nashi.bamen).toBe("Nashi")
	end
)

test(
	"経路なしの診断: 向かえる先があれば場面は無く、判断は decideJonin と同じ。挑発と首領には場面も理由も付けない",
	function()
		local kyotenList, tsunagariList = iga1()
		local tekiList: { Hoshin.Teki } = {
			{ id = "Teki1", gun = "Tekigun", position = { x = 0, z = 250 } },
		}
		for _, at in { "Kawabe", "Monzen", "Fumoto", "Chikurin" } do
			local jonin = joninIn(kyotenList, "Mikatagun", at)
			local shindan = Hoshin.keiroShindan(jonin, kyotenList, tsunagariList, tekiList, PARAMS)
			expect(shindan.decision).toEqual(Hoshin.decideJonin(jonin, kyotenList, tsunagariList, tekiList, PARAMS))
			expect(shindan.decision.kind).toBe("Kyoten")
			expect(shindan.bamen).toBe(nil)
		end
		local lured = joninIn(kyotenList, "Mikatagun", "Kawabe")
		lured.override = true
		find(kyotenList, "Kawabe").kogeki = true
		local chohatsu = Hoshin.keiroShindan(lured, kyotenList, tsunagariList, tekiList, PARAMS)
		expect(chohatsu.decision.riyu).toBe("Chohatsu")
		expect(chohatsu.bamen).toBe(nil)
		expect(chohatsu.kouho).toEqual({})
		local shuryo = joninIn(kyotenList, "Mikatagun", "IgaHonjin")
		shuryo.shuryo = true
		expect(Hoshin.keiroShindan(shuryo, kyotenList, tsunagariList, {}, PARAMS).bamen).toBe(nil)
	end
)

test(
	"経路なしの診断: 部隊（再編中断で合流先と同じ選び方で向かう部隊）が道の途中で前を塞がれたら、最後にいた拠点から測る",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 敵軍の部隊が崖上から風魔の本陣へ向かう途中。風魔の本陣と崖上の間を塞ぐと、崖上へ戻れても崖上と崖下は孤立する
		local walker: Hoshin.Jonin = {
			id = "Teki2",
			gun = "Tekigun",
			position = { x = -140, z = -655 },
			kyoten = "Gakeue",
			mokutekiKyoten = "FumaHonjin",
			atKyoten = false,
		}
		block(tsunagariList, "Gakeue", "FumaHonjin", "Tekigun")
		local shindan = Hoshin.keiroShindan(walker, kyotenList, tsunagariList, {}, PARAMS)
		expect(shindan.decision.riyu).toBe("KeiroNashi")
		expect(shindan.bamen).toBe("Tsukodome")
		expect(shindan.kouho).toEqual({
			Gakeue = "Koritsu",
			Gakeshita = "Koritsu",
			Fumoto = "Tsukodome",
			Chufuku = "Tsukodome",
			Kawakami = "Tsukodome",
			Suigen = "Tsukodome",
			FumaHonjin = "Tsukodome",
		})
		for _, tsunagari in tsunagariList do
			tsunagari.blocked = nil
		end
		walker.previous = shindan.decision
		local reopened = Hoshin.keiroShindan(walker, kyotenList, tsunagariList, {}, PARAMS)
		expect(reopened.decision.kind).toBe("Kyoten")
		expect(reopened.bamen).toBe(nil)
	end
)

test("診断の場面と候補の理由の一覧は重ならない", function()
	for _, list in { Hoshin.bamenList, Hoshin.kouhoRiyuList } do
		local seen: { [string]: boolean } = {}
		for _, item in list :: { string } do
			expect(seen[item]).toBe(nil)
			seen[item] = true
		end
	end
end)

-- 相手の制圧で切れた後の再接続（#181 の PM判断 2026-10-21 09:52。比べる設定）。再編中断で合流先と同じ選び方で向かう部隊が、
-- 相手の制圧で向かえる合流先を失って待つ間だけ、#102 の孤立の判断（再接続・戦力不足）で動かす

-- 拠点の間を進んでいる部隊（上忍と同じ形）。from から to へ向かっていて、位置は (x, z)
local function walkerOnTheWay(gun: any, from: string, to: string, x: number, z: number): Hoshin.Jonin
	return {
		id = "Mikata1",
		gun = gun,
		position = { x = x, z = z },
		kyoten = from,
		mokutekiKyoten = to,
		atKyoten = false,
	}
end

test(
	"制圧の後の再接続（味方軍）: 門前を奪われて川辺で待つ部隊は、兵数が守備以上なら門前を取り返しに向かい、足りなければ"
		.. "川辺で待つ。道の途中なら川辺へ下がり、守備が減ったらまた攻める",
	function()
		local kyotenList, tsunagariList = iga1()
		setGun(kyotenList, "Monzen", "Tekigun")
		local walker = joninIn(kyotenList, "Mikatagun", "Kawabe")
		local handan = Hoshin.decideSeiatsuSaisetsuzoku(walker, 10, nil, kyotenList, tsunagariList, {}, PARAMS)
		-- 合流先の判断は待つのまま（帳簿の再編先は決めない）
		expect(handan.shindan.decision).toEqual({ kind = "Stay", kyoten = nil, next = nil, riyu = "KeiroNashi" })
		expect(handan.shindan.bamen).toBe("Seiatsu")
		expect(handan.shindan.torikaeshi).toEqual({ "Monzen" })
		expect(handan.saisetsuzoku).toEqual({
			kind = "Kyoten",
			kyoten = "Monzen",
			next = "Monzen",
			riyu = "Saisetsuzoku",
		})
		-- 門前の守備が兵数より多ければ、川辺（たどれる一番近い自分の軍の拠点）で待つ
		find(kyotenList, "Monzen").shubiHeisu = 20
		local weak = Hoshin.decideSeiatsuSaisetsuzoku(walker, 10, nil, kyotenList, tsunagariList, {}, PARAMS)
		expect(weak.saisetsuzoku).toEqual({ kind = "Kyoten", kyoten = "Kawabe", next = nil, riyu = "Senryoku" })
		-- 門前へ向かう途中なら、川辺へ下がる（帰還）
		local onTheWay = walkerOnTheWay("Mikatagun", "Kawabe", "Monzen", 150, 180)
		local back = Hoshin.decideSeiatsuSaisetsuzoku(onTheWay, 10, nil, kyotenList, tsunagariList, {}, PARAMS)
		expect(back.shindan.bamen).toBe("Seiatsu")
		expect(back.saisetsuzoku).toEqual({ kind = "Kyoten", kyoten = "Kawabe", next = "Kawabe", riyu = "Kikan" })
		-- 守備が減ったら、次の判断でまた攻める
		find(kyotenList, "Monzen").shubiHeisu = 5
		local retry =
			Hoshin.decideSeiatsuSaisetsuzoku(walker, 10, weak.saisetsuzoku, kyotenList, tsunagariList, {}, PARAMS)
		expect(retry.saisetsuzoku and retry.saisetsuzoku.kyoten).toBe("Monzen")
		expect(retry.saisetsuzoku and retry.saisetsuzoku.riyu).toBe("Saisetsuzoku")
		-- 兵数の倍率は Hoshin 節の SaisetsuzokuRate（守備のちょうど倍率倍なら攻める）
		find(kyotenList, "Monzen").shubiHeisu = 10
		local even = Hoshin.decideSeiatsuSaisetsuzoku(walker, 10, nil, kyotenList, tsunagariList, {}, PARAMS)
		expect(even.saisetsuzoku and even.saisetsuzoku.riyu).toBe("Saisetsuzoku")
	end
)

test(
	"制圧の後の再接続: 着いて攻めている相手の拠点は、守備が多くても落とすまで攻め続け、取り返す前にその拠点を通り抜けて本陣へ"
		.. "合流しない。取り返したら、その拠点を合流先にして再接続をやめる",
	function()
		local kyotenList, tsunagariList = iga1()
		setGun(kyotenList, "Monzen", "Tekigun")
		find(kyotenList, "Monzen").shubiHeisu = 30
		local walker = joninIn(kyotenList, "Mikatagun", "Monzen")
		-- 前に再接続を選んでいなければ、中にいる拠点から出られる決まりで本陣へ合流する（今の決まり）
		local passing = Hoshin.decideSeiatsuSaisetsuzoku(walker, 10, nil, kyotenList, tsunagariList, {}, PARAMS)
		expect(passing.shindan.decision).toEqual({
			kind = "Kyoten",
			kyoten = "IgaHonjin",
			next = "IgaHonjin",
			riyu = "Gouryu",
		})
		expect(passing.saisetsuzoku).toBe(nil)
		-- 再接続で着いて攻めている間は、門前の中にいないものとして測るので待つのまま、落とすまで攻め続ける
		local previous: Hoshin.Decision = { kind = "Kyoten", kyoten = "Monzen", next = "Monzen", riyu = "Saisetsuzoku" }
		local attacking = Hoshin.decideSeiatsuSaisetsuzoku(walker, 10, previous, kyotenList, tsunagariList, {}, PARAMS)
		expect(attacking.shindan.decision.kind).toBe("Stay")
		expect(attacking.shindan.bamen).toBe("Seiatsu")
		expect(attacking.saisetsuzoku).toEqual({ kind = "Kyoten", kyoten = "Monzen", next = nil, riyu = "Saisetsuzoku" })
		-- 取り返したら（門前が自分の軍の拠点）、門前を合流先にする（再編先として帳簿に渡す）
		setGun(kyotenList, "Monzen", "Mikatagun")
		find(kyotenList, "Monzen").shubiHeisu = 0
		local retaken =
			Hoshin.decideSeiatsuSaisetsuzoku(walker, 10, attacking.saisetsuzoku, kyotenList, tsunagariList, {}, PARAMS)
		expect(retaken.shindan.decision).toEqual({ kind = "Kyoten", kyoten = "Monzen", next = nil, riyu = "Bobi" })
		expect(retaken.shindan.bamen).toBe(nil)
		expect(retaken.saisetsuzoku).toBe(nil)
	end
)

test(
	"制圧の後の再接続（敵軍）: 川辺を持つ敵軍の部隊が峠のふもとと川上を奪い返されたら、近い峠のふもとを取り返しに向かう。"
		.. "峠のふもとの守備が多ければ川上を、どちらも多ければ川辺で待つ",
	function()
		local kyotenList, tsunagariList = iga1()
		setGun(kyotenList, "Kawabe", "Tekigun")
		setGun(kyotenList, "Fumoto", "Mikatagun")
		setGun(kyotenList, "Kawakami", "Mikatagun")
		local walker = joninIn(kyotenList, "Tekigun", "Kawabe")
		local handan = Hoshin.decideSeiatsuSaisetsuzoku(walker, 10, nil, kyotenList, tsunagariList, {}, PARAMS)
		expect(handan.shindan.decision.riyu).toBe("KeiroNashi")
		expect(handan.shindan.bamen).toBe("Seiatsu")
		expect(handan.shindan.torikaeshi).toEqual({ "Fumoto", "Kawakami" })
		expect(handan.saisetsuzoku).toEqual({
			kind = "Kyoten",
			kyoten = "Fumoto",
			next = "Fumoto",
			riyu = "Saisetsuzoku",
		})
		find(kyotenList, "Fumoto").shubiHeisu = 40
		local other = Hoshin.decideSeiatsuSaisetsuzoku(walker, 10, nil, kyotenList, tsunagariList, {}, PARAMS)
		expect(other.saisetsuzoku and other.saisetsuzoku.kyoten).toBe("Kawakami")
		find(kyotenList, "Kawakami").shubiHeisu = 40
		local weak = Hoshin.decideSeiatsuSaisetsuzoku(walker, 10, nil, kyotenList, tsunagariList, {}, PARAMS)
		expect(weak.saisetsuzoku).toEqual({ kind = "Kyoten", kyoten = "Kawabe", next = nil, riyu = "Senryoku" })
	end
)

test(
	"制圧の後の再接続: 相手の拠点が2つ続くときは、帰り道で最初に通る相手の拠点を攻める（#102 の再接続と同じ。飛び越えない）",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 川上を取った味方軍の部隊。後ろの川辺と門前を奪われた
		setGun(kyotenList, "Kawakami", "Mikatagun")
		setGun(kyotenList, "Kawabe", "Tekigun")
		setGun(kyotenList, "Monzen", "Tekigun")
		local walker = joninIn(kyotenList, "Mikatagun", "Kawakami")
		local handan = Hoshin.decideSeiatsuSaisetsuzoku(walker, 10, nil, kyotenList, tsunagariList, {}, PARAMS)
		expect(handan.shindan.bamen).toBe("Seiatsu")
		-- 1つ取り返しただけでは本陣へつながらない
		expect(handan.shindan.torikaeshi).toEqual({})
		expect(handan.saisetsuzoku and handan.saisetsuzoku.kyoten).toBe("Kawabe")
		expect(handan.saisetsuzoku and handan.saisetsuzoku.riyu).toBe("Saisetsuzoku")
	end
)

test(
	"制圧の後の再接続は、通れない道・候補が全部危険・両方・候補なしの場面と、上忍だけ（兵が無い）のときは使わない（今のまま待つ）",
	function()
		-- 通れない道（伊賀の本陣と門前の間を塞いだ）
		local blockedList, blockedTsunagari = iga1()
		block(blockedTsunagari, "IgaHonjin", "Monzen", "Mikatagun")
		local tsukodome = Hoshin.decideSeiatsuSaisetsuzoku(
			joninIn(blockedList, "Mikatagun", "Monzen"),
			10,
			nil,
			blockedList,
			blockedTsunagari,
			{},
			PARAMS
		)
		expect(tsukodome.shindan.bamen).toBe("Tsukodome")
		expect(tsukodome.saisetsuzoku).toBe(nil)
		-- 候補が全部危険
		local kikenList, kikenTsunagari = iga1()
		find(kikenList, "Kawabe").kogeki = true
		local tekiList: { Hoshin.Teki } = { { id = "Teki1", gun = "Tekigun", position = { x = 0, z = 250 } } }
		local kiken = Hoshin.decideSeiatsuSaisetsuzoku(
			joninIn(kikenList, "Mikatagun", "Kawabe"),
			10,
			nil,
			kikenList,
			kikenTsunagari,
			tekiList,
			PARAMS
		)
		expect(kiken.shindan.bamen).toBe("Kiken")
		expect(kiken.saisetsuzoku).toBe(nil)
		-- 通れない道と相手の拠点の両方（崖下にいる味方軍。竹林を奪われ、竹林の先の道を塞がれた）
		local fukugoList, fukugoTsunagari = iga1()
		setGun(fukugoList, "Chikurin", "Tekigun")
		block(fukugoTsunagari, "Chikurin", "Monzen", "Mikatagun")
		block(fukugoTsunagari, "Chikurin", "Fumoto", "Mikatagun")
		local fukugo = Hoshin.decideSeiatsuSaisetsuzoku(
			joninIn(fukugoList, "Mikatagun", "Gakeshita"),
			10,
			nil,
			fukugoList,
			fukugoTsunagari,
			{},
			PARAMS
		)
		expect(fukugo.shindan.bamen).toBe("Fukugo")
		expect(fukugo.saisetsuzoku).toBe(nil)
		-- 候補なし（本陣が一覧に無い）
		local nashiList = {}
		for _, item in (iga1()) do
			if item.id ~= "IgaHonjin" then
				table.insert(nashiList, item)
			end
		end
		setGun(nashiList, "Monzen", "Tekigun")
		local nashi = Hoshin.decideSeiatsuSaisetsuzoku(
			joninIn(nashiList, "Mikatagun", "Kawabe"),
			10,
			nil,
			nashiList,
			{},
			{},
			PARAMS
		)
		expect(nashi.shindan.bamen).toBe("Nashi")
		expect(nashi.saisetsuzoku).toBe(nil)
		-- 上忍だけ（率いる兵が無い）は、相手の制圧でも待つ
		local kyotenList, tsunagariList = iga1()
		setGun(kyotenList, "Monzen", "Tekigun")
		local walker = joninIn(kyotenList, "Mikatagun", "Kawabe")
		local zero = Hoshin.decideSeiatsuSaisetsuzoku(walker, 0, nil, kyotenList, tsunagariList, {}, PARAMS)
		expect(zero.shindan.bamen).toBe("Seiatsu")
		expect(zero.saisetsuzoku).toBe(nil)
		local unknown = Hoshin.decideSeiatsuSaisetsuzoku(walker, nil, nil, kyotenList, tsunagariList, {}, PARAMS)
		expect(unknown.saisetsuzoku).toBe(nil)
		-- 向かえる合流先があれば使わない（判断は decideJonin と同じ）
		local open = Hoshin.decideSeiatsuSaisetsuzoku(
			joninIn(kyotenList, "Mikatagun", "IgaHonjin"),
			10,
			nil,
			kyotenList,
			tsunagariList,
			{},
			PARAMS
		)
		expect(open.shindan.decision).toEqual(
			Hoshin.decideJonin(joninIn(kyotenList, "Mikatagun", "IgaHonjin"), kyotenList, tsunagariList, {}, PARAMS)
		)
		expect(open.saisetsuzoku).toBe(nil)
	end
)

-- 単騎で戦う上忍（#181 の PM判断 2026-10-22 18:42「兵力が尽きた生存将は戦い続ける」）

test(
	"突撃: 率いる兵も予備兵も無い上忍は、相手の拠点を通らずにたどれる一番近い相手の拠点へ進み、相手の拠点の先へは進まない（両軍）",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 門前の味方軍の上忍。峠のふもと（川辺経由 791）が崖下・川上より近い。風魔の本陣は相手の拠点の先なので選ばない
		local mikata = Hoshin.decideTanki(
			joninIn(kyotenList, "Mikatagun", "Monzen"),
			"Totsugeki",
			nil,
			kyotenList,
			tsunagariList,
			{},
			PARAMS
		)
		expect(mikata.kind).toBe("Kyoten")
		expect(mikata.kyoten).toBe("Fumoto")
		expect(mikata.next).toBe("Kawabe")
		expect(mikata.riyu).toBe("Koryaku")
		-- 峠のふもとの敵軍の上忍は、道のりが一番近い川辺（397）へ。竹林（410）・門前・伊賀の本陣より先
		local teki = Hoshin.decideTanki(
			joninIn(kyotenList, "Tekigun", "Fumoto"),
			"Totsugeki",
			nil,
			kyotenList,
			tsunagariList,
			{},
			PARAMS
		)
		expect(teki.kyoten).toBe("Kawabe")
		expect(teki.next).toBe("Kawabe")
		expect(teki.riyu).toBe("Koryaku")
		-- 相手の拠点の中にいれば、落とすまでその拠点を攻める（先へ抜けない）
		local naka = Hoshin.decideTanki(
			joninIn(kyotenList, "Mikatagun", "Kawakami"),
			"Totsugeki",
			nil,
			kyotenList,
			tsunagariList,
			{},
			PARAMS
		)
		expect(naka.kyoten).toBe("Kawakami")
		expect(naka.next).toBe(nil)
		expect(naka.riyu).toBe("Koryaku")
		-- 目指せる相手の拠点が無ければ、最後に着いた拠点で待つ（落石で相手の拠点への道が全部塞がれた）
		local closed = table.clone(tsunagariList)
		for index, item in closed do
			closed[index] = table.clone(item)
		end
		block(closed, "Monzen", "Chikurin", "Mikatagun")
		block(closed, "Monzen", "Kawabe", "Mikatagun")
		local stuck = Hoshin.decideTanki(
			joninIn(kyotenList, "Mikatagun", "Monzen"),
			"Totsugeki",
			nil,
			kyotenList,
			closed,
			{},
			PARAMS
		)
		expect(stuck.kyoten).toBe("Monzen")
		expect(stuck.next).toBe(nil)
		expect(stuck.riyu).toBe("Shubi")
	end
)

test(
	"突撃: 孤立した上忍は、近い相手の拠点より、つなぎ直す最初の相手の拠点を攻める（#102 の孤立の決まりのまま）",
	function()
		-- 本陣 A─自軍 B─敵 C─自軍 E（孤立）─敵 D（近い）─敵の本陣 F
		local kyotenList = {
			kyoten("A", "Mikatagun", 0, 0),
			kyoten("B", "Mikatagun", 100, 0),
			kyoten("C", "Tekigun", 200, 0),
			kyoten("E", "Mikatagun", 300, 0),
			kyoten("D", "Tekigun", 350, 0),
			kyoten("F", "Tekigun", 450, 0),
		}
		find(kyotenList, "A").honjin = true
		find(kyotenList, "F").honjin = true
		local tsunagariList: { Hoshin.Tsunagari } = {
			{ kyotenA = "A", kyotenB = "B" },
			{ kyotenA = "B", kyotenB = "C" },
			{ kyotenA = "C", kyotenB = "E" },
			{ kyotenA = "E", kyotenB = "D" },
			{ kyotenA = "D", kyotenB = "F" },
		}
		local jonin = joninIn(kyotenList, "Mikatagun", "E")
		local decision = Hoshin.decideTanki(jonin, "Totsugeki", nil, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kyoten).toBe("C")
		expect(decision.riyu).toBe("Saisetsuzoku")
		-- つながっていれば、近い相手の拠点を攻める
		setGun(kyotenList, "C", "Mikatagun")
		local connected = Hoshin.decideTanki(jonin, "Totsugeki", nil, kyotenList, tsunagariList, {}, PARAMS)
		expect(connected.kyoten).toBe("D")
		expect(connected.riyu).toBe("Koryaku")
	end
)

test(
	"突破: 帰る道の無い上忍の攻める先・向かう先は、帰れない理由（相手の制圧・候補が全部危険・通れない道）と一致する",
	function()
		-- 相手の制圧（門前を奪われた川辺）。取り返せば向かえる門前を攻める
		local kyotenList, tsunagariList = iga1()
		setGun(kyotenList, "Monzen", "Tekigun")
		local jonin = joninIn(kyotenList, "Mikatagun", "Kawabe")
		local shindan = Hoshin.keiroShindan(jonin, kyotenList, tsunagariList, {}, PARAMS)
		expect(shindan.bamen).toBe("Seiatsu")
		local seiatsu = Hoshin.decideTanki(jonin, "Toppa", nil, kyotenList, tsunagariList, {}, PARAMS)
		expect(seiatsu.kind).toBe("Kyoten")
		expect(seiatsu.riyu).toBe("Toppa")
		expect(table.find(shindan.torikaeshi, seiatsu.kyoten :: string) ~= nil).toBe(true)
		expect(seiatsu.kyoten).toBe("Monzen")
		-- 前の判断の拠点がまだ候補なら変えない
		local kept = Hoshin.decideTanki(jonin, "Toppa", seiatsu, kyotenList, tsunagariList, {}, PARAMS)
		expect(kept.kyoten).toBe("Monzen")

		-- 候補が全部危険（攻められている川辺）。危険な川辺にとどまって、攻めてくる相手と戦う
		local kikenList, kikenTsunagari = iga1()
		local tekiList: { Hoshin.Teki } = {
			{ id = "Teki1", gun = "Tekigun", position = { x = 0, z = 250 } },
		}
		find(kikenList, "Kawabe").kogeki = true
		local kikenJonin = joninIn(kikenList, "Mikatagun", "Kawabe")
		local kikenShindan = Hoshin.keiroShindan(kikenJonin, kikenList, kikenTsunagari, tekiList, PARAMS)
		expect(kikenShindan.bamen).toBe("Kiken")
		local kiken = Hoshin.decideTanki(kikenJonin, "Toppa", nil, kikenList, kikenTsunagari, tekiList, PARAMS)
		expect(kiken.kyoten).toBe("Kawabe")
		expect(kiken.next).toBe(nil)
		expect(kiken.riyu).toBe("Toppa")
		expect(kikenShindan.kouho.Kawabe).toBe("Kiken")
		-- 川辺から門前へ帰る道の途中で、門前も攻められた。道のりの近い危険な門前へ向かう（危険な自分の軍の拠点も通る）
		local road = joninIn(kikenList, "Mikatagun", "Kawabe")
		road.position = { x = 50, z = 260 }
		road.atKyoten = false
		road.mokutekiKyoten = "Monzen"
		find(kikenList, "Monzen").kogeki = true
		expect(Hoshin.decideJonin(road, kikenList, kikenTsunagari, tekiList, PARAMS).riyu).toBe("Kiken")
		local toward = Hoshin.decideTanki(road, "Toppa", nil, kikenList, kikenTsunagari, tekiList, PARAMS)
		expect(toward.kyoten).toBe("Monzen")
		expect(toward.riyu).toBe("Toppa")

		-- 物理的に通れない道（門前と本陣の間を塞いだ）。岩を越えて帰らず、その場で待つ
		local tsukodomeList, tsukodomeTsunagari = iga1()
		block(tsukodomeTsunagari, "IgaHonjin", "Monzen", "Mikatagun")
		local tsukodomeJonin = joninIn(tsukodomeList, "Mikatagun", "Monzen")
		local tsukodomeShindan = Hoshin.keiroShindan(tsukodomeJonin, tsukodomeList, tsukodomeTsunagari, {}, PARAMS)
		expect(tsukodomeShindan.bamen).toBe("Tsukodome")
		local tsukodome =
			Hoshin.decideTanki(tsukodomeJonin, "Toppa", nil, tsukodomeList, tsukodomeTsunagari, {}, PARAMS)
		expect(tsukodome).toEqual({
			kind = "Stay",
			kyoten = nil,
			next = nil,
			butai = nil,
			position = nil,
			riyu = "KeiroNashi",
		})
	end
)

test("単騎の判断は、首領と挑発で差し替えられた上忍には動きを返さない", function()
	local kyotenList, tsunagariList = iga1()
	local shuryo = joninIn(kyotenList, "Tekigun", "FumaHonjin")
	shuryo.shuryo = true
	expect(Hoshin.decideTanki(shuryo, "Totsugeki", nil, kyotenList, tsunagariList, {}, PARAMS).kind).toBe("Stay")
	local lured = joninIn(kyotenList, "Tekigun", "Fumoto")
	lured.override = true
	expect(Hoshin.decideTanki(lured, "Toppa", nil, kyotenList, tsunagariList, {}, PARAMS).kind).toBe("Stay")
end)

-- 敵軍の単騎の上忍の、攻め先に入った後の後方切断（#102 の PM判断 2026-10-28 09:45 の2「敵軍の単騎将軍も、攻め先に入った後の
-- 後方切断で攻撃・追撃を止め、既存規則に従い接続・到達可能な自軍側へ実際に撤退する。首領の本陣守備や味方側への適用範囲は広げない」）

test(
	"単騎の撤退: 敵軍の突撃・増援の上忍は、中にいる攻め先の後方（一つ前に着いた拠点）を奪い返されたら、攻め続けずに本陣へつながった"
		.. "自軍側の拠点へ撤退し、着くまで続ける（前は一つ前の拠点を渡さず、攻め先の中では孤立だけで決めて攻め続けた）",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 峠のふもとから川辺へ攻め込み、中で攻めている敵軍の単騎の上忍
		local jonin = joninIn(kyotenList, "Tekigun", "Kawabe")
		jonin.prevKyoten = "Fumoto"
		-- 後方の峠のふもとがつながっていれば、川辺を攻め続ける
		local seme = Hoshin.decideTanki(jonin, "Totsugeki", nil, kyotenList, tsunagariList, {}, PARAMS)
		expect({ seme.kyoten, seme.next, seme.riyu, seme.tettai }).toEqual({ "Kawabe", nil, "Koryaku", nil })
		-- 峠のふもとを奪い返された。川上は川辺と隣り合い、風魔の本陣へつながるので、川上へ撤退する（部隊と同じ）
		setGun(kyotenList, "Fumoto", "Mikatagun")
		local tettai = Hoshin.decideTanki(jonin, "Totsugeki", nil, kyotenList, tsunagariList, {}, PARAMS)
		expect(tettai).toEqual({
			kind = "Kyoten",
			kyoten = "Kawakami",
			next = "Kawakami",
			butai = nil,
			position = nil,
			riyu = "Tettai",
			tettai = true,
			semesaki = "Kawabe",
		})
		local butaiItem = butaiIn(kyotenList, "Koryaku", "Tekigun", "Kawabe", "Fumoto")
		butaiItem.prevKyoten = "Fumoto"
		local butaiTettai = Hoshin.decide(butaiItem, kyotenList, tsunagariList, {}, PARAMS)
		expect({ butaiTettai.kyoten, butaiTettai.riyu, butaiTettai.semesaki }).toEqual({
			"Kawakami",
			"Tettai",
			"Kawabe",
		})
		-- 増援を受けながら攻略を続ける上忍も同じ
		local zoen = Hoshin.decideTanki(
			jonin,
			"Zoen",
			nil,
			kyotenList,
			tsunagariList,
			{},
			PARAMS,
			{ hoshin = "Koryaku", tanto = "Fumoto" }
		)
		expect(zoen).toEqual(tettai)
		-- 一つ前の拠点が分からなければ（前の版はいつもこれ）、孤立で決める。川上から本陣へつながるので孤立せず、川辺を攻め続けた
		local unknown = table.clone(jonin)
		unknown.prevKyoten = nil
		local kept = Hoshin.decideTanki(unknown, "Totsugeki", nil, kyotenList, tsunagariList, {}, PARAMS)
		expect({ kept.kyoten, kept.riyu, kept.tettai }).toEqual({ "Kawabe", "Koryaku", nil })
		-- 川辺と川上の間の道を歩く間も、前の判断を引き継いで川上への撤退を続ける（途中で川辺へ引き返さない）
		local onTheWay = table.clone(jonin)
		onTheWay.position = { x = 290, z = -130 }
		onTheWay.atKyoten = false
		onTheWay.mokutekiKyoten = "Kawakami"
		local zoku = Hoshin.decideTanki(onTheWay, "Totsugeki", tettai, kyotenList, tsunagariList, {}, PARAMS)
		expect({ zoku.kyoten, zoku.next, zoku.riyu, zoku.tettai, zoku.semesaki }).toEqual({
			"Kawakami",
			"Kawakami",
			"Tettai",
			true,
			"Kawabe",
		})
		-- 川上に着いたら撤退を終え、ふだんの判断へ戻る（川上を後方にして川辺を攻める。部隊と同じ）
		local tsuita = joninIn(kyotenList, "Tekigun", "Kawakami")
		tsuita.prevKyoten = "Kawabe"
		local owari = Hoshin.decideTanki(tsuita, "Totsugeki", zoku, kyotenList, tsunagariList, {}, PARAMS)
		expect({ owari.kyoten, owari.riyu, owari.tettai }).toEqual({ "Kawabe", "Koryaku", nil })
	end
)

test(
	"単騎の撤退: 味方軍の単騎の上忍と首領には広げない（TettaiGun の範囲）。迂回路が無ければ帰り道を開く拠点を突破し、中にいる攻め先には居残らない",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 川辺から川上へ攻め込んだ味方軍の上忍が、川辺を奪い返された。撤退せず、孤立の決まり（つなぎ直す川辺を攻める）で動く
		setGun(kyotenList, "Kawabe", "Tekigun")
		local mikata = joninIn(kyotenList, "Mikatagun", "Kawakami")
		mikata.prevKyoten = "Kawabe"
		local saisetsuzoku = Hoshin.decideTanki(mikata, "Totsugeki", nil, kyotenList, tsunagariList, {}, PARAMS)
		expect({ saisetsuzoku.kyoten, saisetsuzoku.riyu, saisetsuzoku.tettai }).toEqual({
			"Kawabe",
			"Saisetsuzoku",
			nil,
		})
		-- 首領は判断しない（本陣にとどまる）
		local shuryo = joninIn(kyotenList, "Tekigun", "Kawabe")
		shuryo.prevKyoten = "Fumoto"
		shuryo.shuryo = true
		setGun(kyotenList, "Fumoto", "Mikatagun")
		expect(Hoshin.decideTanki(shuryo, "Totsugeki", nil, kyotenList, tsunagariList, {}, PARAMS).kind).toBe("Stay")

		-- 峠のふもとから門前へ攻め込んだ敵軍の上忍が、峠のふもとを奪い返された（川辺・竹林は味方軍のまま）。迂回路が無いので、
		-- 帰り道を開く拠点（峠のふもとと隣り合う竹林と川辺）のうち近い方を突破する。門前の中で攻め続けない
		local toppaList, toppaTsunagari = iga1()
		setGun(toppaList, "Fumoto", "Mikatagun")
		local monzen = joninIn(toppaList, "Tekigun", "Monzen")
		monzen.prevKyoten = "Kawabe"
		local toppa = Hoshin.decideTanki(monzen, "Totsugeki", nil, toppaList, toppaTsunagari, {}, PARAMS)
		expect(toppa.riyu).toBe("Toppa")
		expect(toppa.tettai).toBe(true)
		expect(toppa.semesaki).toBe("Monzen")
		expect(toppa.kyoten ~= "Monzen").toBe(true)
	end
)

test(
	"単騎の撤退: 撤退の途中で増援と合流して作り直した部隊は、上忍の一つ前に着いた拠点と撤退の続きの判断を引き継げば、攻め先へ戻らずに"
		.. "撤退を続ける（HoshinService が初めて見る部隊に渡す入力）",
	function()
		local kyotenList, tsunagariList = iga1()
		setGun(kyotenList, "Fumoto", "Mikatagun")
		local jonin = joninIn(kyotenList, "Tekigun", "Kawabe")
		jonin.prevKyoten = "Fumoto"
		local koryaku = { hoshin = "Koryaku" :: Haichi.Hoshin, tanto = "Fumoto" }
		local tettai = Hoshin.decideTanki(jonin, "Zoen", nil, kyotenList, tsunagariList, {}, PARAMS, koryaku)
		-- 川辺と川上の間の道で合流した（最後に着いた拠点は上忍と同じ川辺）。HoshinService は、上忍の一つ前の拠点と撤退の続きの判断を
		-- 渡し、上忍が歩いていた川上へ向かわせる
		local merged = butaiIn(kyotenList, "Koryaku", "Tekigun", "Kawabe", "Fumoto")
		merged.position = { x = 290, z = -130 }
		merged.atKyoten = false
		merged.mokutekiKyoten = "Kawakami"
		merged.prevKyoten = "Fumoto"
		merged.previous = tettai
		local zoku = Hoshin.decide(merged, kyotenList, tsunagariList, {}, PARAMS)
		expect({ zoku.kyoten, zoku.next, zoku.riyu, zoku.tettai, zoku.semesaki }).toEqual({
			"Kawakami",
			"Kawakami",
			"Tettai",
			true,
			"Kawabe",
		})
		-- 引き継がなければ（向かう拠点の無い作りたての部隊）、近い方の端の川辺からしか測らないので孤立とみなし、合流した所から川辺へ
		-- 引き返して攻め直す（再接続）。撤退の続きの判断だけ渡しても、川辺へ戻って突破にする
		merged.mokutekiKyoten = nil
		merged.prevKyoten = nil
		merged.previous = nil
		local modori = Hoshin.decide(merged, kyotenList, tsunagariList, {}, PARAMS)
		expect({ modori.kyoten, modori.riyu, modori.tettai }).toEqual({ "Kawabe", "Saisetsuzoku", nil })
		merged.prevKyoten = "Fumoto"
		merged.previous = tettai
		local toppa = Hoshin.decide(merged, kyotenList, tsunagariList, {}, PARAMS)
		expect({ toppa.kyoten, toppa.riyu }).toEqual({ "Kawabe", "Toppa" })
		-- 川辺の中で合流した部隊も、一つ前の拠点を引き継げば撤退する（引き継がなければ孤立だけで決めて攻め続ける）
		local naka = butaiIn(kyotenList, "Koryaku", "Tekigun", "Kawabe", "Fumoto")
		naka.prevKyoten = "Fumoto"
		expect(Hoshin.decide(naka, kyotenList, tsunagariList, {}, PARAMS).riyu).toBe("Tettai")
		naka.prevKyoten = nil
		expect(Hoshin.decide(naka, kyotenList, tsunagariList, {}, PARAMS).riyu).toBe("Koryaku")
	end
)

test(
	"単騎の撤退: 戦いから離れた相手は、期限の内ならどちらの側からも離れている（離れた単騎の相手の上忍からも選ばない）",
	function()
		local ridatsu: { [string]: Hoshin.TankiRidatsu } = {
			ShikenJonin1 = { untilTime = 10, aite = { Mikata1 = true, ShikenJonin3 = true } },
		}
		expect(Hoshin.hanareteiru(ridatsu, "ShikenJonin1", "Mikata1", 5)).toBe(true)
		expect(Hoshin.hanareteiru(ridatsu, "ShikenJonin3", "ShikenJonin1", 5)).toBe(true)
		-- 離れていない相手とは戦う
		expect(Hoshin.hanareteiru(ridatsu, "ShikenJonin1", "Mikata2", 5)).toBe(false)
		expect(Hoshin.hanareteiru(ridatsu, "ShikenJonin3", "Mikata1", 5)).toBe(false)
		-- 期限を過ぎたら（延ばさなければ）戦う
		expect(Hoshin.hanareteiru(ridatsu, "ShikenJonin1", "Mikata1", 10)).toBe(false)
		expect(Hoshin.hanareteiru({}, "ShikenJonin1", "Mikata1", 0)).toBe(false)
	end
)

-- 単騎の撤退の実移動の確かめ。HoshinService の判断（2 秒ごと。decideTanki と、撤退か突破で歩く間の ridatsuAite）と、JoninService の
-- 戦いと歩き（0.5 秒ごと。hanareteiru で離れた相手を除いた Tanki.aiteOf と Tanki.step。戦う間は歩かず、戦っていなければ歩く速さ 14 で
-- 道筋を歩く）をまねる。伊賀1の川辺の中で、守備の味方軍の部隊 Mikata1（兵 30）と戦っている敵軍の突撃の上忍（一つ前の拠点
-- prevKyoten）の峠のふもとを、kirareru 秒に奪い返す。0.5 秒ごとの記録（秒・位置・体力・部隊の兵数・戦っている相手）と、判断の並びと、
-- 最後に着いた拠点を返す
type TankiKiroku = { byo: number, position: Hoshin.Point, health: number, heisu: number, aite: string? }

local function tankiTettai(
	prevKyoten: string?,
	kirareru: number,
	seconds: number
): ({ TankiKiroku }, { Hoshin.Decision }, string?)
	local kyotenList, tsunagariList = iga1()
	local kawabe = find(kyotenList, "Kawabe")
	local position = { x = kawabe.x, z = kawabe.z }
	local last: string? = "Kawabe"
	local prev = prevKyoten
	local kikan: { kyoten: string, points: { Hoshin.Point } }? = nil
	local health = 600
	local heisu, fraction = 30, 0
	local shubi = { x = kawabe.x + 10, z = kawabe.z }
	local previous: Hoshin.Decision? = nil
	local kept: { [string]: boolean }? = nil
	local ridatsu: { [string]: Hoshin.TankiRidatsu } = {}
	local decisions: { Hoshin.Decision } = {}
	local kiroku: { TankiKiroku } = {}
	local function kyori(a: Hoshin.Point, b: Hoshin.Point): number
		return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
	end
	for step = 0, math.floor(seconds / 0.5) - 1 do
		local now = step * 0.5
		if now == kirareru then
			setGun(kyotenList, "Fumoto", "Mikatagun")
		end
		if step % 4 == 0 then
			local decision = Hoshin.decideTanki({
				id = "ShikenJonin1",
				gun = "Tekigun",
				position = { x = position.x, z = position.z },
				kyoten = last,
				mokutekiKyoten = if kikan then kikan.kyoten else nil,
				atKyoten = last ~= nil and inside(find(kyotenList, last), position),
				prevKyoten = prev,
			}, "Totsugeki", previous, kyotenList, tsunagariList, {}, PARAMS)
			previous = decision
			table.insert(decisions, decision)
			-- HoshinService の walkJonin と同じく次の拠点ずつ歩く（川辺と川上の道は経由点が無いので、拠点の中心へ）
			local target = decision.kyoten
			if decision.kind ~= "Kyoten" or not target then
				kikan = nil
			elseif decision.next or not inside(find(kyotenList, target), position) then
				local hop = decision.next or target
				if not kikan or kikan.kyoten ~= hop then
					local center = find(kyotenList, hop)
					kikan = { kyoten = hop, points = { { x = center.x, z = center.z } } }
				end
			end
			-- HoshinService の ridatsuTanki と同じく、撤退か突破で歩く間は元の攻め先の中か後ろの相手との戦いから離れる
			local current = kikan
			if not decision.tettai then
				kept = nil
			elseif decision.next and current then
				local kosen: { Hoshin.RidatsuAite } = {}
				if heisu > 0 and kyori(position, shubi) <= 30 then
					local semesaki = decision.semesaki
					table.insert(kosen, {
						id = "Mikata1",
						position = shubi,
						inSemesaki = semesaki ~= nil and inside(find(kyotenList, semesaki), shubi),
					})
				end
				local result = Hoshin.ridatsuAite(position, current.points[1], kosen, {}, kept)
				kept = result.aite
				ridatsu.ShikenJonin1 = { untilTime = now + PARAMS.RidatsuTime, aite = result.aite }
			end
		end
		-- JoninService の fightTanki と同じく、離れた相手は戦う相手に選ばない。戦う間は歩かない（walkKikan）
		local candidates: { Tanki.Aite } = {}
		if heisu > 0 and not Hoshin.hanareteiru(ridatsu, "ShikenJonin1", "Mikata1", now) then
			table.insert(candidates, { kind = "Butai", id = "Mikata1", position = shubi })
		end
		local aite = Tanki.aiteOf(position, candidates, 30)
		if aite then
			local result = Tanki.step(
				{ gun = "Tekigun", health = health, attack = 14, defense = 12, shiki = 50 },
				{ heisu = heisu, fraction = fraction, shiki = 50 },
				0.5
			)
			health, heisu, fraction = result.health, result.heisu, result.fraction
		else
			local current = kikan
			if current then
				local point = current.points[1]
				local nokori = kyori(position, point)
				if nokori <= 7 then
					position = { x = point.x, z = point.z }
					table.remove(current.points, 1)
				else
					position = {
						x = position.x + (point.x - position.x) / nokori * 7,
						z = position.z + (point.z - position.z) / nokori * 7,
					}
				end
				if #current.points == 0 then
					prev = last
					last = current.kyoten
					kikan = nil
				end
			end
		end
		table.insert(kiroku, {
			byo = now,
			position = { x = position.x, z = position.z },
			health = health,
			heisu = heisu,
			aite = if aite then aite.id else nil,
		})
	end
	return kiroku, decisions, last
end

test(
	"単騎の撤退の実移動: 後方を奪い返されたら、行き先が変わるだけでなく、攻め先の守備との戦いをやめ（兵も体力も減らない）、川辺の外へ"
		.. "歩いて川上に着く（前は川辺の中で戦い続けた）",
	function()
		local kawabe = find((iga1()), "Kawabe")
		local kiroku, decisions, last = tankiTettai("Fumoto", 6, 40)
		local function at(byo: number): TankiKiroku
			return kiroku[byo * 2 + 1]
		end
		-- 奪い返される前は、川辺の中で守備と戦っている（歩かない）
		expect(at(5.5).aite).toBe("Mikata1")
		expect(at(5.5).heisu < 30).toBe(true)
		expect(at(5.5).position).toEqual({ x = kawabe.x, z = kawabe.z })
		-- 奪い返された判断で撤退に替わり、同じ間隔で戦いをやめて歩き出す。その後は守備の兵も上忍の体力も減らない
		expect(decisions[4].riyu).toBe("Tettai")
		expect(decisions[4].kyoten).toBe("Kawakami")
		for index = 13, #kiroku do
			expect(kiroku[index].aite).toBe(nil)
			expect(kiroku[index].heisu).toBe(at(5.5).heisu)
			expect(kiroku[index].health).toBe(at(5.5).health)
		end
		expect(at(6).position.z < kawabe.z).toBe(true)
		-- 川辺の範囲（中心から 40）の外へ出て、川上に着く。着くまで川辺へ引き返さない
		expect(inside(kawabe, at(10).position)).toBe(false)
		expect(last).toBe("Kawakami")
		local kawakami = find((iga1()), "Kawakami")
		local tsuita: number? = nil
		for index = 13, #kiroku do
			local point = kiroku[index].position
			if point.x == kawakami.x and point.z == kawakami.z then
				tsuita = index
				break
			end
			expect(point.z <= kiroku[index - 1].position.z).toBe(true)
		end
		expect(tsuita ~= nil).toBe(true)
		-- 一つ前の拠点が分からない（前の版）と、撤退せずに川辺の中で守備と戦い続ける
		local mae = tankiTettai(nil, 6, 40)
		expect(mae[#mae].position).toEqual({ x = kawabe.x, z = kawabe.z })
		expect(mae[#mae].aite).toBe("Mikata1")
		expect(mae[#mae].heisu < at(5.5).heisu).toBe(true)
	end
)

-- 増援（#181 の PM判断 2026-10-23 00:38「補充へ帰らず、増援が将へ駆けつける」）

test(
	"増援で進軍を続ける上忍（mode Zoen）は、配置の部隊の方針と担当の拠点のまま判断し、補充へ帰らない（方針が無ければ攻略）",
	function()
		local kyotenList, tsunagariList = iga1()
		local jonin = joninIn(kyotenList, "Tekigun", "Fumoto")
		-- 防衛の上忍（峠のふもとを守る敵将2）は、相手が近くにいなければ担当の峠のふもとにとどまって守る
		local boei = Hoshin.decideTanki(
			jonin,
			"Zoen",
			nil,
			kyotenList,
			tsunagariList,
			{},
			PARAMS,
			{ hoshin = "Boei", tanto = "Fumoto" }
		)
		expect(boei.kind).toBe("Kyoten")
		expect(boei.kyoten).toBe("Fumoto")
		expect(boei.riyu).toBe("Shubi")
		-- 担当の拠点に近づいた相手の部隊は迎え撃つ
		local teki = { { id = "Mikata1", gun = "Mikatagun" :: any, position = { x = 0, z = -150 } } }
		local geigeki = Hoshin.decideTanki(
			jonin,
			"Zoen",
			nil,
			kyotenList,
			tsunagariList,
			teki,
			PARAMS,
			{ hoshin = "Boei", tanto = "Fumoto" }
		)
		expect(geigeki.kind).toBe("Butai")
		expect(geigeki.butai).toBe("Mikata1")
		-- 攻略の上忍と、方針が分からない上忍は、突撃と同じく一番近い相手の拠点を攻める
		local koryaku = Hoshin.decideTanki(
			jonin,
			"Zoen",
			nil,
			kyotenList,
			tsunagariList,
			{},
			PARAMS,
			{ hoshin = "Koryaku", tanto = "Fumoto" }
		)
		local nashi = Hoshin.decideTanki(jonin, "Zoen", nil, kyotenList, tsunagariList, {}, PARAMS)
		local totsugeki = Hoshin.decideTanki(jonin, "Totsugeki", nil, kyotenList, tsunagariList, {}, PARAMS)
		expect(koryaku.kyoten).toBe("Kawabe")
		expect(koryaku.riyu).toBe("Koryaku")
		expect(nashi).toEqual(koryaku)
		expect(totsugeki).toEqual(koryaku)
	end
)

test(
	"増援を待つ防衛の上忍の迎え撃ち: 担当の拠点の近くなら相手の部隊へ、離れていれば担当の拠点へ道に沿って向かい、その場で止まらない",
	function()
		local kyotenList, tsunagariList = iga1()
		local boei: Hoshin.TankiHoshin = { hoshin = "Boei", tanto = "Fumoto" }
		-- 峠のふもと（0, -200）の中心から 50 の所まで、味方の部隊が来た
		local teki = { { id = "Mikata1", gun = "Mikatagun" :: any, position = { x = 0, z = -150 } } }
		-- 担当の峠のふもとの中にいれば、部隊と同じく相手の部隊の今の位置へ向かう（担当の拠点を添える）
		local naka = Hoshin.decideTanki(
			joninIn(kyotenList, "Tekigun", "Fumoto"),
			"Zoen",
			nil,
			kyotenList,
			tsunagariList,
			teki,
			PARAMS,
			boei
		)
		expect(naka).toEqual({
			kind = "Butai",
			kyoten = "Fumoto",
			next = nil,
			butai = "Mikata1",
			position = { x = 0, z = -150 },
			riyu = "Geigeki",
		})
		-- 拠点の外でも、担当の拠点の中心から GeigekiDistance（100）の中なら、相手の部隊へ向かう
		local soba = walkerOnTheWay("Tekigun", "Fumoto", "Fumoto", 60, -270)
		local near = Hoshin.decideTanki(soba, "Zoen", nil, kyotenList, tsunagariList, teki, PARAMS, boei)
		expect(near.kind).toBe("Butai")
		expect(near.butai).toBe("Mikata1")
		expect(near.riyu).toBe("Geigeki")
		-- 担当の拠点から離れた所（風魔の本陣への道の途中。峠のふもとの中心から 200）で部隊を失った上忍は、その場で止まらずに、
		-- 担当の峠のふもとへ道に沿って向かう（理由は迎え撃ちのまま、迎え撃つ相手も残す）
		local toi = walkerOnTheWay("Tekigun", "Fumoto", "Fumoto", 0, -400)
		local far = Hoshin.decideTanki(toi, "Zoen", nil, kyotenList, tsunagariList, teki, PARAMS, boei)
		expect(far).toEqual({
			kind = "Kyoten",
			kyoten = "Fumoto",
			next = "Fumoto",
			butai = "Mikata1",
			position = { x = 0, z = -150 },
			riyu = "Geigeki",
		})
		-- 相手が離れれば、今までどおり担当の拠点へ戻る（帰還）
		local kaeri = Hoshin.decideTanki(toi, "Zoen", far, kyotenList, tsunagariList, {}, PARAMS, boei)
		expect(kaeri.kind).toBe("Kyoten")
		expect(kaeri.kyoten).toBe("Fumoto")
		expect(kaeri.riyu).toBe("Kikan")
	end
)

test(
	"増援を待つ防衛の上忍の迎え撃ち: 担当の拠点へたどれなければ、迎え撃たずに自分の軍の拠点へ戻る（道の無い所を横切らない）",
	function()
		-- 敵の本陣 A ─（敵軍に通れない）─ 担当の B ─ 味方の本陣 C
		local kyotenList = {
			kyoten("A", "Tekigun", 0, 0),
			kyoten("B", "Tekigun", 300, 0),
			kyoten("C", "Mikatagun", 600, 0),
		}
		find(kyotenList, "A").honjin = true
		find(kyotenList, "C").honjin = true
		local tsunagariList: { Hoshin.Tsunagari } = {
			{ kyotenA = "A", kyotenB = "B", blocked = { Tekigun = true } },
			{ kyotenA = "B", kyotenB = "C" },
		}
		local jonin = joninIn(kyotenList, "Tekigun", "A")
		local teki = { { id = "Mikata1", gun = "Mikatagun" :: any, position = { x = 320, z = 0 } } }
		local decision = Hoshin.decideTanki(
			jonin,
			"Zoen",
			nil,
			kyotenList,
			tsunagariList,
			teki,
			PARAMS,
			{ hoshin = "Boei", tanto = "B" }
		)
		expect(decision.kind).toBe("Kyoten")
		expect(decision.kyoten).toBe("A")
		expect(decision.riyu).toBe("Shubi")
		expect(decision.butai).toBe(nil)
	end
)

-- 増援の合流で作り直した防衛の部隊（#102 の PM判断 2026-10-28 09:45 の3「増援合流で再編した防衛部隊も、担当拠点から離れている間は
-- 単騎と同じ道路沿い帰還を先に行う。合流しただけで敵へ直行する近道に変えない」）。ZoenService が将の位置に作り、最後に着いた拠点は
-- 将のもの。方針と担当の拠点は配置の部隊を継ぐ（HoshinService.inheritHoshin）。向かっている拠点は将と同じにして比べる
local function gouryuButai(jonin: Hoshin.Jonin, tanto: string): Hoshin.Butai
	return {
		id = "Teki2",
		gun = jonin.gun,
		position = { x = jonin.position.x, z = jonin.position.z },
		hoshin = "Boei",
		tanto = tanto,
		kyoten = jonin.kyoten,
		mokutekiKyoten = jonin.mokutekiKyoten,
		atKyoten = jonin.atKyoten,
		heisu = 5,
	}
end

test(
	"増援の合流で作り直した防衛の部隊は、担当の拠点から離れていれば相手の部隊へまっすぐ向かわず、合流の前の上忍と同じく担当の"
		.. "拠点へ道に沿って向かう。道筋のどこで合流しても、合流の前後で向かう先は変わらない（#102 の PM判断 2026-10-28 09:45 の3）",
	function()
		-- 試験用ステージ。東（220, -60）を守る敵将2が、敵の本陣で増援と合流した。東の中心から 90 の所に味方の部隊が来ている
		local kyotenList, tsunagariList = shiken()
		local boei: Hoshin.TankiHoshin = { hoshin = "Boei", tanto = "Higashi" }
		local teki = { { id = "Mikata1", gun = "Mikatagun" :: any, position = { x = 220, z = -150 } } }
		local jonin = joninIn(kyotenList, "Tekigun", "TekiHonjin")
		local mae = Hoshin.decideTanki(jonin, "Zoen", nil, kyotenList, tsunagariList, teki, PARAMS, boei)
		expect(mae).toEqual({
			kind = "Kyoten",
			kyoten = "Higashi",
			next = "Chuo",
			butai = "Mikata1",
			position = { x = 220, z = -150 },
			riyu = "Geigeki",
		})
		-- 作り直した部隊も、中央を通って東へ向かう（前は敵の本陣から味方の部隊へまっすぐ向かい、道の無い所を横切った）
		local ato = Hoshin.decide(gouryuButai(jonin, "Higashi"), kyotenList, tsunagariList, teki, PARAMS)
		expect(ato).toEqual(mae)
		-- 道筋の上（敵の本陣と中央の間・中央の中・中央と東の間で東の中心から 114）で合流しても、上忍と同じ先へ向かう。東の範囲の外でも
		-- 中心から GeigekiDistance（100）の中（57）に入れば、どちらも相手の部隊へまっすぐ向かう
		local michi = {
			{ jonin = walkerOnTheWay("Tekigun", "TekiHonjin", "Chuo", 0, -140), kind = "Kyoten", next = "Chuo" },
			{ jonin = joninIn(kyotenList, "Tekigun", "Chuo"), kind = "Kyoten", next = "Higashi" },
			{ jonin = walkerOnTheWay("Tekigun", "Chuo", "Higashi", 110, -30), kind = "Kyoten", next = "Higashi" },
			{ jonin = walkerOnTheWay("Tekigun", "Chuo", "Higashi", 165, -45), kind = "Butai", next = nil },
		}
		for _, item in michi do
			local tanki = Hoshin.decideTanki(item.jonin, "Zoen", nil, kyotenList, tsunagariList, teki, PARAMS, boei)
			local saku = Hoshin.decide(gouryuButai(item.jonin, "Higashi"), kyotenList, tsunagariList, teki, PARAMS)
			expect(tanki.kind).toBe(item.kind)
			expect(tanki.next).toBe(item.next)
			expect(saku.kind).toBe(tanki.kind)
			expect(saku.next).toBe(tanki.next)
			expect(saku.butai).toBe("Mikata1")
			expect(saku.position).toEqual(tanki.position)
			expect(saku.riyu).toBe("Geigeki")
		end
	end
)

test(
	"伊賀1: 峠のふもとを守る敵将2が川上で増援と合流して作り直した部隊は、峠のふもとの近くの味方の部隊へまっすぐ向かわず、"
		.. "上忍と同じく水源と風魔の本陣を通る道に沿って向かう（#102 の PM判断 2026-10-28 09:45 の3）",
	function()
		local kyotenList, tsunagariList = iga1()
		local boei: Hoshin.TankiHoshin = { hoshin = "Boei", tanto = "Fumoto" }
		-- 峠のふもと（0, -200）の中心から 50 の所まで、味方の部隊が来た。川上（280, -330）は峠のふもとの中心から 309
		local teki = { { id = "Mikata1", gun = "Mikatagun" :: any, position = { x = 0, z = -150 } } }
		local jonin = joninIn(kyotenList, "Tekigun", "Kawakami")
		local mae = Hoshin.decideTanki(jonin, "Zoen", nil, kyotenList, tsunagariList, teki, PARAMS, boei)
		expect(mae.kind).toBe("Kyoten")
		expect(mae.kyoten).toBe("Fumoto")
		expect(mae.next).toBe("Suigen")
		expect(mae.butai).toBe("Mikata1")
		local ato = Hoshin.decide(gouryuButai(jonin, "Fumoto"), kyotenList, tsunagariList, teki, PARAMS)
		expect(ato).toEqual(mae)
	end
)

test(
	"配置の防衛の部隊も、担当の拠点の中か中心から GeigekiDistance の中なら今までどおり相手の部隊へまっすぐ向かい、離れていれば"
		.. "担当の拠点へ道に沿って向かう。離れていて担当の拠点へたどれなければ、迎え撃たずに自分の軍の拠点へ戻る（#102 の PM判断"
		.. " 2026-10-28 09:45 の3）",
	function()
		local kyotenList, tsunagariList = shiken()
		local teki = { { id = "Mikata1", gun = "Mikatagun" :: any, position = { x = 220, z = -150 } } }
		local geigeki: Hoshin.Decision = {
			kind = "Butai",
			kyoten = nil,
			next = nil,
			butai = "Mikata1",
			position = { x = 220, z = -150 },
			riyu = "Geigeki",
		}
		-- 東の中にとどまる部隊と、東の範囲の外で中心から 57 の道の上の部隊は、今までと同じ判断
		local naka = butaiIn(kyotenList, "Boei", "Tekigun", "Higashi")
		expect(Hoshin.decide(naka, kyotenList, tsunagariList, teki, PARAMS)).toEqual(geigeki)
		local soba = butai("Boei", "Tekigun", "Higashi")
		soba.atKyoten = false
		soba.position = { x = 165, z = -45 }
		expect(Hoshin.decide(soba, kyotenList, tsunagariList, teki, PARAMS)).toEqual(geigeki)
		-- 敵の本陣にいる部隊（目的地の差し替えを外した後など）は、作り直した部隊と同じく中央を通って東へ向かう
		local tooi = butaiIn(kyotenList, "Boei", "Tekigun", "TekiHonjin", "Higashi")
		local kaeri = Hoshin.decide(tooi, kyotenList, tsunagariList, teki, PARAMS)
		expect(kaeri.kind).toBe("Kyoten")
		expect(kaeri.kyoten).toBe("Higashi")
		expect(kaeri.next).toBe("Chuo")
		expect(kaeri.butai).toBe("Mikata1")
		expect(kaeri.riyu).toBe("Geigeki")
		-- 敵の本陣 A ─（敵軍に通れない）─ 担当の B ─ 味方の本陣 C。A にいる部隊は B へたどれないので、B のそばの相手へまっすぐ
		-- 向かわずに A にとどまる（前は通れない道の脇を横切って迎え撃ちに行った）
		local kiri = {
			kyoten("A", "Tekigun", 0, 0),
			kyoten("B", "Tekigun", 300, 0),
			kyoten("C", "Mikatagun", 600, 0),
		}
		find(kiri, "A").honjin = true
		find(kiri, "C").honjin = true
		local kiriTsunagari: { Hoshin.Tsunagari } = {
			{ kyotenA = "A", kyotenB = "B", blocked = { Tekigun = true } },
			{ kyotenA = "B", kyotenB = "C" },
		}
		local kiriTeki = { { id = "Mikata1", gun = "Mikatagun" :: any, position = { x = 320, z = 0 } } }
		local tomaru = Hoshin.decide(butai("Boei", "Tekigun", "A", "B"), kiri, kiriTsunagari, kiriTeki, PARAMS)
		expect(tomaru).toEqual({
			kind = "Kyoten",
			kyoten = "A",
			next = nil,
			butai = nil,
			position = nil,
			riyu = "Shubi",
		})
	end
)

test(
	"増援を待つ救援の上忍は、部隊と同じく救援が要る自分の軍の拠点へ向かう",
	function()
		local kyotenList, tsunagariList = iga1()
		-- 攻められて耐久が減った川上（敵軍）。峠のふもとから風魔の本陣を通って向かう
		local kawakami = find(kyotenList, "Kawakami")
		kawakami.taikyuRate = 0.5
		kawakami.kogeki = true
		local decision = Hoshin.decideTanki(
			joninIn(kyotenList, "Tekigun", "Fumoto"),
			"Zoen",
			nil,
			kyotenList,
			tsunagariList,
			{},
			PARAMS,
			{ hoshin = "Kyuen", tanto = "Fumoto" }
		)
		expect(decision.kind).toBe("Kyoten")
		expect(decision.kyoten).toBe("Kawakami")
		expect(decision.next).toBe("Chufuku")
		expect(decision.riyu).toBe("Kyuen")
	end
)

test(
	"増援を待つ防衛・救援の上忍の動きのコードと詳細の2行目は、待機でなく「迎撃 → {相手}」「救援 → {拠点}」になる",
	function()
		local ButaiJotai = require("./ButaiJotai")
		local kyotenList, tsunagariList = iga1()
		local zoen: ButaiJotai.GundanInput = { yobihei = 25, zanheiryoku = 30, jotai = "Zoen" }
		-- HoshinService と JoninService と同じく、判断の理由から動きのコードを決め、迎え撃ちは相手の部隊の名前、ほかは目指す拠点の名前を
		-- 行き先にして、詳細の行を作る
		local function shosaiOf(decision: Hoshin.Decision, ikisaki: string): ButaiJotai.Shosai
			return ButaiJotai.joninShosaiOf({
				name = "上忍2",
				jotai = ButaiJotai.joninJotaiCodeOf(decision.riyu),
				riyu = decision.riyu,
				ikisaki = ikisaki,
				health = 300,
				gundan = zoen,
			})
		end
		local teki = { { id = "Mikata1", gun = "Mikatagun" :: any, position = { x = 0, z = -150 } } }
		local boei: Hoshin.TankiHoshin = { hoshin = "Boei", tanto = "Fumoto" }
		local toi = walkerOnTheWay("Tekigun", "Fumoto", "Fumoto", 0, -400)
		for _, jonin in { joninIn(kyotenList, "Tekigun", "Fumoto"), toi } do
			local geigeki = Hoshin.decideTanki(jonin, "Zoen", nil, kyotenList, tsunagariList, teki, PARAMS, boei)
			expect(ButaiJotai.joninJotaiCodeOf(geigeki.riyu)).toBe("Geigeki")
			local text = shosaiOf(geigeki, "上忍3の部隊")
			expect(text.jotai).toBe("迎撃 → 上忍3の部隊")
			expect(text.taiki).toBe(false)
			expect(text.fuda).toBe(nil)
			expect(text.shiki).toBe("部隊なし")
		end
		local kawakami = find(kyotenList, "Kawakami")
		kawakami.taikyuRate = 0.5
		kawakami.kogeki = true
		local kyuen = Hoshin.decideTanki(
			joninIn(kyotenList, "Tekigun", "Fumoto"),
			"Zoen",
			nil,
			kyotenList,
			tsunagariList,
			{},
			PARAMS,
			{ hoshin = "Kyuen", tanto = "Fumoto" }
		)
		expect(ButaiJotai.joninJotaiCodeOf(kyuen.riyu)).toBe("Kyuen")
		local kyuenText = shosaiOf(kyuen, "川上")
		expect(kyuenText.jotai).toBe("救援 → 川上")
		expect(kyuenText.taiki).toBe(false)
		-- 担当の拠点にとどまって守る（相手がいない）間は、今までどおりその場で待つ守備
		local shubi = Hoshin.decideTanki(
			joninIn(kyotenList, "Tekigun", "Fumoto"),
			"Zoen",
			nil,
			kyotenList,
			tsunagariList,
			{},
			PARAMS,
			boei
		)
		expect(ButaiJotai.joninJotaiCodeOf(shubi.riyu)).toBe("Taiki")
		expect(shosaiOf(shubi, "峠のふもと").jotai).toBe("守備")
	end
)

test(
	"増援の道筋: 拠点の中にいる将からは、その拠点の中心を通らずに、つながりの経由点と拠点の中心をたどって本陣へ戻る",
	function()
		local kyotenList, tsunagariList = shiken()
		-- 西の中心の味方軍の部隊。西から味方本陣へのつながりの経由点（-150, 220）を通る
		local center = butaiIn(kyotenList, "Koryaku", "Mikatagun", "Nishi")
		local michi = Hoshin.zoenMichi(center, kyotenList, tsunagariList, 54) :: Hoshin.ZoenMichi
		expect(michi.kyoten).toBe("MikataHonjin")
		expect(michi.points).toEqual({ { x = -220, z = 60 }, { x = -150, z = 220 }, { x = 0, z = 280 } })
		-- 西の中の端にいれば、西の中心へ戻らずに経由点へまっすぐ向かう
		local edge = butaiIn(kyotenList, "Koryaku", "Mikatagun", "Nishi")
		edge.position = { x = -200, z = 90 }
		local fromEdge = Hoshin.zoenMichi(edge, kyotenList, tsunagariList, 54) :: Hoshin.ZoenMichi
		expect(fromEdge.points).toEqual({ { x = -200, z = 90 }, { x = -150, z = 220 }, { x = 0, z = 280 } })
		-- 攻めている相手の拠点（中央）の中からも出られる。中央の中心を通らずに味方本陣へ
		local seme = butaiIn(kyotenList, "Koryaku", "Mikatagun", "Chuo")
		seme.position = { x = 10, z = 30 }
		local fromSeme = Hoshin.zoenMichi(seme, kyotenList, tsunagariList, 54) :: Hoshin.ZoenMichi
		expect(fromSeme.kyoten).toBe("MikataHonjin")
		expect(fromSeme.points).toEqual({ { x = 10, z = 30 }, { x = 0, z = 280 } })
	end
)

test(
	"増援の道筋: 道の途中の将からは、今いる道に沿って後ろの自分の軍の拠点へ戻ってから本陣へ。相手の拠点は通り抜けない",
	function()
		local kyotenList, tsunagariList = shiken()
		-- 西から中央（敵軍）へ攻め上がる途中の味方軍の部隊。中央の拠点を通って味方本陣へは戻らない
		local walker = butaiIn(kyotenList, "Koryaku", "Mikatagun", "Nishi")
		walker.position = { x = -80, z = 22 }
		walker.atKyoten = false
		walker.mokutekiKyoten = "Chuo"
		local michi = Hoshin.zoenMichi(walker, kyotenList, tsunagariList, 54) :: Hoshin.ZoenMichi
		expect(michi.kyoten).toBe("MikataHonjin")
		expect(michi.points).toEqual({
			{ x = -80, z = 22 },
			{ x = -220, z = 60 },
			{ x = -150, z = 220 },
			{ x = 0, z = 280 },
		})
		-- 西と味方本陣の間を落石で塞ぐと、西からは本陣へ戻れない（中央は敵軍）。孤立なので nil
		local closed = table.clone(tsunagariList)
		for index, item in closed do
			closed[index] = table.clone(item)
		end
		block(closed, "MikataHonjin", "Nishi", "Mikatagun")
		expect(Hoshin.zoenMichi(walker, kyotenList, closed, 54)).toBe(nil)
		-- 中央を取れば、中央を通って戻れる
		setGun(kyotenList, "Chuo", "Mikatagun")
		local again = Hoshin.zoenMichi(walker, kyotenList, closed, 54) :: Hoshin.ZoenMichi
		expect(again.kyoten).toBe("MikataHonjin")
		expect(again.points[#again.points]).toEqual({ x = 0, z = 280 })
	end
)

test(
	"増援の道筋: 孤立した将（相手の拠点を通らないと本陣へ戻れない）は nil で、つなぎ直せば道筋が戻る（両軍）",
	function()
		local kyotenList, tsunagariList = shiken()
		-- 東を味方軍が取ったが、中央は敵軍のまま。東は中央とだけつながるので孤立
		setGun(kyotenList, "Higashi", "Mikatagun")
		local higashi = butaiIn(kyotenList, "Koryaku", "Mikatagun", "Higashi")
		expect(Hoshin.zoenMichi(higashi, kyotenList, tsunagariList, 54)).toBe(nil)
		setGun(kyotenList, "Chuo", "Mikatagun")
		local michi = Hoshin.zoenMichi(higashi, kyotenList, tsunagariList, 54) :: Hoshin.ZoenMichi
		expect(michi.kyoten).toBe("MikataHonjin")
		expect(michi.points).toEqual({ { x = 220, z = -60 }, { x = 0, z = 0 }, { x = 0, z = 280 } })
		-- 敵軍も同じ。中央を味方軍に取られた東の敵軍の部隊は孤立
		local tekiList, tekiTsunagari = shiken()
		setGun(tekiList, "Chuo", "Mikatagun")
		local teki = butaiIn(tekiList, "Koryaku", "Tekigun", "Higashi")
		expect(Hoshin.zoenMichi(teki, tekiList, tekiTsunagari, 54)).toBe(nil)
		local tsunagatta = butaiIn(tekiList, "Koryaku", "Tekigun", "TekiHonjin")
		tsunagatta.position = { x = 0, z = -200 }
		local fromHonjin = Hoshin.zoenMichi(tsunagatta, tekiList, tekiTsunagari, 54) :: Hoshin.ZoenMichi
		expect(fromHonjin ~= nil).toBe(true)
	end
)

test(
	"増援の道筋: 本陣の中の将は、本陣への道筋が短いので、たどれるほかの自分の軍の拠点への道筋を返す（足元に湧かせない）",
	function()
		local kyotenList, tsunagariList = shiken()
		local honjin = butaiIn(kyotenList, "Boei", "Mikatagun", "MikataHonjin")
		local michi = Hoshin.zoenMichi(honjin, kyotenList, tsunagariList, 54) :: Hoshin.ZoenMichi
		expect(michi.kyoten).toBe("Nishi")
		expect(michi.points).toEqual({ { x = 0, z = 280 }, { x = -150, z = 220 }, { x = -220, z = 60 } })
		-- 中央も味方軍なら、道のりの近い中央へ
		setGun(kyotenList, "Chuo", "Mikatagun")
		local chuo = Hoshin.zoenMichi(honjin, kyotenList, tsunagariList, 54) :: Hoshin.ZoenMichi
		expect(chuo.kyoten).toBe("Chuo")
		expect(chuo.points).toEqual({ { x = 0, z = 280 }, { x = 0, z = 0 } })
	end
)

-- 増援と落石の岩（#99 の PM判断 2026-10-23 17:45「増援の部隊データを同じ通行判定へつなぐ」）

-- 伊賀1の仮版の拠点とつながりに、確かめに使う道の経由点を渡したもの（HoshinService と同じ）
local function iga1Michi(): ({ Hoshin.Kyoten }, { Hoshin.Tsunagari })
	local kyotenList, tsunagariList = iga1()
	for _, tsunagari in tsunagariList do
		for _, michi in IGA1_MICHI do
			if Haichi.pairKey(michi.kyotenA, michi.kyotenB) == Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB) then
				tsunagari.keiyuten = michi.keiyuten
			end
		end
	end
	return kyotenList, tsunagariList
end

-- 伊賀1の R2（門前と川辺の間の道の曲がり角 (170, 220)）の岩
local function iga1R2(kyotenList: { Hoshin.Kyoten }): Rakuseki.Fusagi
	return iwaOf(kyotenList, "R2", "Monzen", "Kawabe", 170, 220)
end

-- R2 を越えて門前の手前まで攻め上がった敵軍の将（部隊を失って歩く上忍。川辺から来て門前へ向かう）と、川辺の側の道を将へ走る増援の
-- 位置（どちらも門前と川辺の間の道の上）
local R2_SHO = { x = 100, z = 252.9 }
local R2_ZOEN = { x = 209, z = 172 }

local function r2Sho(iwa: { Rakuseki.Fusagi }?): Hoshin.Butai
	return {
		id = "ShikenJonin1",
		gun = "Tekigun",
		position = { x = R2_SHO.x, z = R2_SHO.z },
		hoshin = "Koryaku",
		tanto = "Kawabe",
		kyoten = "Kawabe",
		mokutekiKyoten = "Monzen",
		atKyoten = false,
		iwa = iwa,
	}
end

-- 増援の部隊を、HoshinService.zoenUkairoOf と同じ形にする（拠点の範囲の中ならその拠点の中にいるものとする。拠点の外なら相手の拠点の
-- 手前でも今いる道の両端から測る ryotan。#114 の PM判断 2026-10-27 11:46 の3）。gun を省くと敵軍、ryotan に false を渡すと前の測り方
local function zoenWalker(
	kyotenList: { Hoshin.Kyoten },
	position: Hoshin.Point,
	iwa: { Rakuseki.Fusagi }?,
	gun: any?,
	ryotan: boolean?
): Hoshin.Butai
	local naka: string? = nil
	for _, item in kyotenList do
		if inside(item, position) then
			naka = item.id
		end
	end
	return {
		id = "Teki1Zoen1",
		gun = gun or "Tekigun",
		position = { x = position.x, z = position.z },
		hoshin = "Koryaku",
		tanto = naka or "",
		kyoten = naka,
		mokutekiKyoten = nil,
		atKyoten = naka ~= nil,
		iwa = iwa,
		ryotan = ryotan ~= false,
	}
end

-- 点の並びのどこかの区間が岩の並びを横切るか
local function michiYokogiru(points: { Hoshin.Point }, fusagi: Rakuseki.Fusagi): boolean
	local rest = table.move(points, 2, #points, 1, {})
	return Rakuseki.yokogiruMichi({ fusagi.narabi }, points[1].x, points[1].z, rest, 0)
end

test(
	"増援の道筋: 岩を越えた所の将からは、岩の向こうの最後にいた拠点へ戻る道筋にせず、増援を岩の向こうに出さない。今いる側から本陣へ"
		.. "戻れなければ孤立で出さず、ほかの道で戻れればその道筋に出す（両軍。#99 の PM判断 2026-10-23 17:45）",
	function()
		-- 味方軍: 試験用ステージで中央を落とし、東へ向かう途中で R1 を越えた所で、中央と東の間を岩で塞がれた部隊
		local kyotenList, tsunagariList = shiken()
		setGun(kyotenList, "Chuo", "Mikatagun")
		block(tsunagariList, "Chuo", "Higashi", "Mikatagun")
		local r1 = shikenR1(kyotenList)
		local mikata = butai("Koryaku", "Mikatagun", "Chuo")
		mikata.position = { x = 155, z = -42 }
		mikata.atKyoten = false
		mikata.mokutekiKyoten = "Higashi"
		expect(gawaKyori(r1, mikata.position) > 0).toBe(true)
		-- 前（岩を渡さない）は、岩の向こうの中央へまっすぐ戻る道筋で、54 進んだ出す位置は岩の向こう（中央の側）だった
		local mae = Hoshin.zoenMichi(mikata, kyotenList, tsunagariList, 54) :: Hoshin.ZoenMichi
		expect(mae.points[2]).toEqual({ x = 0, z = 0 })
		local maeShutsugen = Zoen.shutsugenOf(mae.points) :: Zoen.Shutsugen
		expect(gawaKyori(r1, maeShutsugen.position) < 0).toBe(true)
		expect(Zoen.michiYokogiru(maeShutsugen.position, { maeShutsugen.mokutekichi }, { r1.narabi })).toBe(true)
		-- 今: 東の側からは本陣へ戻れない（東は敵軍の拠点で、ほかへつながらない）ので孤立。増援を出さない
		mikata.iwa = { r1 }
		expect(Hoshin.zoenMichi(mikata, kyotenList, tsunagariList, 54)).toBe(nil)
		-- 敵軍: 伊賀1で川辺を取り、R2 を越えて門前の手前まで来た将。川辺へ戻る道を岩で塞がれた
		local igaList, igaTsunagari = iga1Michi()
		setGun(igaList, "Kawabe", "Tekigun")
		block(igaTsunagari, "Monzen", "Kawabe", "Tekigun")
		local r2 = iga1R2(igaList)
		local sho = r2Sho({ r2 })
		expect(gawaKyori(r2, sho.position) < 0).toBe(true)
		-- 今いる側の門前は味方軍の拠点で、通り抜けられないので孤立
		expect(Hoshin.zoenMichi(sho, igaList, igaTsunagari, 54)).toBe(nil)
		-- 門前と竹林を取っていれば、門前・竹林・峠のふもとを通って戻る道筋に出す（岩を横切らない。出す位置は将と同じ側）
		setGun(igaList, "Monzen", "Tekigun")
		setGun(igaList, "Chikurin", "Tekigun")
		local michi = Hoshin.zoenMichi(sho, igaList, igaTsunagari, 54) :: Hoshin.ZoenMichi
		expect(michi.kyoten).toBe("FumaHonjin")
		expect(michi.points[2]).toEqual({ x = 0, z = 300 })
		expect(michiYokogiru(michi.points, r2)).toBe(false)
		local shutsugen = Zoen.shutsugenOf(michi.points) :: Zoen.Shutsugen
		expect(gawaKyori(r2, shutsugen.position) < 0).toBe(true)
	end
)

test(
	"走る増援の迂回路: R2 を越えた将と川辺の側の増援の間に岩が落ちたら、峠のふもと・竹林・門前を回って将へ向かう道筋を返し、R2 を"
		.. "横切らない。竹林を通り抜けられなければ（味方軍の拠点）迂回路は無い。同じ道の同じ側ならまっすぐ",
	function()
		local kyotenList, tsunagariList = iga1Michi()
		setGun(kyotenList, "Kawabe", "Tekigun")
		block(tsunagariList, "Monzen", "Kawabe", "Tekigun")
		local r2 = iga1R2(kyotenList)
		expect(gawaKyori(r2, R2_ZOEN) > 0).toBe(true)
		-- 竹林は味方軍のまま: 川辺から先は峠のふもと・川上・崖下までで、門前へは戻れない
		expect(Hoshin.zoenUkairo(zoenWalker(kyotenList, R2_ZOEN, { r2 }), r2Sho({ r2 }), kyotenList, tsunagariList)).toBe(
			nil
		)
		-- 竹林を取っていれば回れる
		setGun(kyotenList, "Chikurin", "Tekigun")
		local ukairo = Hoshin.zoenUkairo(
			zoenWalker(kyotenList, R2_ZOEN, { r2 }),
			r2Sho({ r2 }),
			kyotenList,
			tsunagariList
		) :: { Hoshin.Point }
		expect(ukairo).toEqual({
			R2_ZOEN,
			{ x = 300, z = 60 },
			{ x = 0, z = -200 },
			{ x = -300, z = 80 },
			{ x = -170, z = 230 },
			{ x = 0, z = 300 },
			R2_SHO,
		})
		expect(michiYokogiru(ukairo, r2)).toBe(false)
		-- 岩が無ければ（同じ道で、間に岩が無い）、将へまっすぐ
		local unblocked = table.clone(tsunagariList)
		for index, item in unblocked do
			unblocked[index] = table.clone(item)
			unblocked[index].blocked = nil
		end
		expect(Hoshin.zoenUkairo(zoenWalker(kyotenList, R2_ZOEN, nil), r2Sho(nil), kyotenList, unblocked)).toEqual({
			R2_ZOEN,
			R2_SHO,
		})
		-- 岩があっても、将と増援が岩の同じ側（川辺の側）なら、まっすぐ
		local onaji = r2Sho({ r2 })
		onaji.position = { x = 250, z = 120 }
		expect(Hoshin.zoenUkairo(zoenWalker(kyotenList, R2_ZOEN, { r2 }), onaji, kyotenList, tsunagariList)).toEqual({
			R2_ZOEN,
			{ x = 250, z = 120 },
		})
	end
)

-- 走る増援を ZoenService と ButaiService と同じ決め方で 0.5 秒ごとに動かす（速さは Zoen 節の Speed 24、将は止まっている）。
-- ButaiService: 進む一歩が岩を横切るか並びの中へ入るなら止める。ZoenService: 将との間を岩が隔てていなければ合流の距離で合流し、
-- 走っていれば将を追い、Zoen.michiHandanOf で迂回路へ引き直す・岩の手前で待つ・帰る・帰る拠点に着いたら返す・その場で待つ。
-- 拠点の所属（kyotenList の軍）が前の間隔から変わったら求め直す（#114 の PM判断 2026-10-27 11:46 の3）。ryotan に false を渡すと
-- 前の測り方（相手の拠点の手前の増援は、その拠点だけから測る）
local function zoenSim(
	kyotenList: { Hoshin.Kyoten },
	tsunagariList: { Hoshin.Tsunagari },
	data: Butai.Butai,
	sho: Hoshin.Butai,
	ryotan: boolean?
)
	local function shozokuKey(): string
		local list = {}
		for _, item in kyotenList do
			table.insert(list, `{item.id}={item.gun or "-"}`)
		end
		table.sort(list)
		return table.concat(list, ",")
	end
	local self = {
		t = 0,
		matsu = false,
		gouryu = false,
		henkyaku = false,
		jotai = "Hashiru" :: Zoen.MichiJotai,
		kikanSaki = nil :: string?,
		track = { { x = data.position.x, z = data.position.z } } :: { Hoshin.Point },
		handan = {} :: { string },
		ashiato = { x = sho.position.x, z = sho.position.z },
		key = shozokuKey(),
	}
	-- iwa は増援の軍を止める岩（無ければ nil）。seconds 秒か、合流するか返すまで動かす
	function self.run(seconds: number, iwa: { Rakuseki.Fusagi }?)
		local narabi: { Rakuseki.Narabi } = {}
		for _, item in iwa or {} do
			table.insert(narabi, item.narabi)
		end
		sho.iwa = iwa
		for _ = 1, math.floor(seconds / 0.5) do
			self.t += 0.5
			if not Zoen.michiYokogiru(data.position, Butai.stepPath(data, 24, 0.5), narabi) then
				Butai.step(data, 24, 0.5)
			end
			table.insert(self.track, { x = data.position.x, z = data.position.z })
			local iwagoshi = #narabi > 0
				and Rakuseki.yokogiru(narabi, data.position.x, data.position.z, sho.position.x, sho.position.z, 0)
			if
				Zoen.gouryuOf({
					position = data.position,
					target = sho.position,
					kotai = {},
					tochakuAt = nil,
					now = self.t,
					iwagoshi = iwagoshi,
				})
			then
				self.gouryu = true
				return
			end
			if self.jotai == "Hashiru" then
				local route = Zoen.oikake(data.keiyuten, data.mokutekichi, self.ashiato, sho.position)
				if route then
					Butai.setMokutekichi(data, route.mokutekichi, route.keiyuten)
					self.ashiato = route.ashiato
				elseif not data.mokutekichi then
					Butai.setMokutekichi(data, sho.position)
				end
			end
			local key = shozokuKey()
			local shozoku = key ~= self.key
			self.key = key
			local function walker(): Hoshin.Butai
				return zoenWalker(kyotenList, data.position, iwa, data.gun, ryotan)
			end
			local handan, michi, saki = Zoen.michiHandanOf({
				position = data.position,
				route = Butai.routeOf(data),
				narabi = narabi,
				jotai = self.jotai,
				kikanSaki = self.kikanSaki,
				shozoku = shozoku,
				ukairo = function()
					return Hoshin.zoenUkairo(walker(), sho, kyotenList, tsunagariList)
				end,
				iwaDake = function()
					return Hoshin.zoenUkairoIwaDake(walker(), sho, kyotenList, tsunagariList)
				end,
				kikan = function()
					return Hoshin.zoenKikan(walker(), kyotenList, tsunagariList)
				end,
			})
			table.insert(self.handan, handan)
			if handan == "Hikinaoshi" and michi then
				Butai.setMokutekichi(data, michi[#michi], table.move(michi, 1, #michi - 1, 1, {}))
				self.ashiato = { x = sho.position.x, z = sho.position.z }
				self.jotai = "Hashiru"
				self.kikanSaki = nil
			elseif handan == "Kikan" and michi then
				Butai.setMokutekichi(data, michi[#michi], table.move(michi, 1, #michi - 1, 1, {}))
				self.jotai = "Kikan"
				self.kikanSaki = saki
			elseif handan == "Henkyaku" then
				self.henkyaku = true
				self.kikanSaki = saki
				return
			elseif handan == "Matsu" or handan == "KeiroNashi" then
				Butai.setMokutekichi(data, nil)
				self.jotai = handan
				self.kikanSaki = nil
			end
			self.matsu = self.jotai == "Matsu"
		end
	end
	return self
end

-- 伊賀1の敵軍の上忍1の軍団（部隊を失って増援を受ける将）と、R2 の川辺の側を将へ走る増援 Teki1Zoen1 の帳簿とデータ
local function r2Zoen(): (Gundan.State, Gundan.Gundan, Butai.Butai)
	local state = Gundan.new()
	assert(Gundan.add(state, {
		id = "Teki1",
		gun = "Tekigun",
		kind = "Jonin",
		jonin = "ShikenJonin1",
		saihenMax = 30,
		heisu = { Teki1 = 30 },
		butai = "Teki1",
		yobihei = 60,
	}))
	local gundan = Gundan.get(state, "Teki1") :: Gundan.Gundan
	Gundan.douki(state, "Teki1", 0)
	Gundan.removeButai(state, "Teki1", "Haiso")
	assert(Gundan.zoen(state, "Teki1", "Teki1Zoen1", 5) == 5, "増援を出せなかった")
	-- 岩が落ちる前の道筋（道の曲がり角を通って将へ）
	local data: Butai.Butai = {
		id = "Teki1Zoen1",
		gun = "Tekigun",
		position = { x = R2_ZOEN.x, z = R2_ZOEN.z },
		heisu = 5,
		shiki = 50,
		shikiHosei = 0,
		mokutekichi = nil,
		keiyuten = {},
		kyoten = nil,
		mokutekiKyoten = nil,
	}
	Butai.setMokutekichi(data, R2_SHO, { { x = 170, z = 220 } })
	return state, gundan, data
end

test(
	"実移動（伊賀1の代表の道。増援が出た後の落石）: 迂回路があれば R2 を横切らずに回って将に合流し、無ければ岩の手前（川辺の側）で"
		.. "待ち、岩が消えたら走り出して合流する。将は待たず、兵は返さず、合流は1回だけで残兵力は変わらない（#99 の PM判断 2026-10-23 17:45）",
	function()
		-- 迂回路あり（竹林も敵軍）
		do
			local kyotenList, tsunagariList = iga1Michi()
			setGun(kyotenList, "Kawabe", "Tekigun")
			setGun(kyotenList, "Chikurin", "Tekigun")
			block(tsunagariList, "Monzen", "Kawabe", "Tekigun")
			local r2 = iga1R2(kyotenList)
			local state, gundan, data = r2Zoen()
			local zanheiryoku = Gundan.zanheiryokuOf(gundan)
			local sim = zoenSim(kyotenList, tsunagariList, data, r2Sho({ r2 }))
			sim.run(120, { r2 })
			expect(sim.gouryu).toBe(true)
			expect(table.find(sim.handan, "Hikinaoshi") ~= nil).toBe(true)
			expect(table.find(sim.handan, "Matsu")).toBe(nil)
			expect(michiYokogiru(sim.track, r2)).toBe(false)
			-- 合流は帳簿で1回だけ（もう一度は合流しない）。残兵力は変わらない
			expect((Gundan.gouryu(state, "Teki1Zoen1") :: Gundan.GouryuMove).amount).toBe(5)
			expect(Gundan.gouryu(state, "Teki1Zoen1")).toBe(nil)
			expect(Gundan.zanheiryokuOf(gundan)).toBe(zanheiryoku)
			expect(#Gundan.kensa(state)).toBe(0)
		end
		-- 迂回路なし（竹林は味方軍）
		do
			local kyotenList, tsunagariList = iga1Michi()
			setGun(kyotenList, "Kawabe", "Tekigun")
			block(tsunagariList, "Monzen", "Kawabe", "Tekigun")
			local r2 = iga1R2(kyotenList)
			local state, gundan, data = r2Zoen()
			local zanheiryoku = Gundan.zanheiryokuOf(gundan)
			local sim = zoenSim(kyotenList, tsunagariList, data, r2Sho({ r2 }))
			sim.run(30, { r2 })
			expect(sim.gouryu).toBe(false)
			expect(sim.matsu).toBe(true)
			-- 岩の手前（川辺の側）にとどまり、岩を横切らない。待つ間も合流中の増援のまま（予備兵へ返さない）
			for _, point in sim.track do
				expect(gawaKyori(r2, point) > 0).toBe(true)
			end
			expect(michiYokogiru(sim.track, r2)).toBe(false)
			expect(Gundan.zoenHeisuOf(gundan)).toBe(5)
			expect(gundan.yobihei).toBe(55)
			-- 岩が消えたら（効果時間の終わり。塞いだつながりも戻る）、次の間隔で道筋を求め直して走り出し、合流する
			for _, item in tsunagariList do
				item.blocked = nil
			end
			sim.run(30, nil)
			expect(sim.gouryu).toBe(true)
			expect(sim.t <= 40).toBe(true)
			expect((Gundan.gouryu(state, "Teki1Zoen1") :: Gundan.GouryuMove).amount).toBe(5)
			expect(Gundan.gouryu(state, "Teki1Zoen1")).toBe(nil)
			expect(Gundan.zanheiryokuOf(gundan)).toBe(zanheiryoku)
		end
	end
)

-- 将へ向かえない増援（#114 の PM判断 2026-10-27 11:46 の3）

-- つながり a-b を、落石の岩で両軍とも通れなくする（HoshinService の tsukoFukaOf と同じ。岩は両軍の移動を止める）
local function blockRyogun(tsunagariList: { Hoshin.Tsunagari }, a: string, b: string)
	for _, item in tsunagariList do
		if Haichi.pairKey(item.kyotenA, item.kyotenB) == Haichi.pairKey(a, b) then
			item.blocked = { Mikatagun = true, Tekigun = true }
		end
	end
end

-- 味方軍の上忍3の軍団（部隊 Mikata1 を 25 で率い、増援 Mikata1Zoen1 の 5 兵が合流中）の帳簿と、増援のデータ（位置 position から
-- mokutekichi へ keiyuten を通って走る）
local function mikataZoen(
	position: Hoshin.Point,
	mokutekichi: Hoshin.Point,
	keiyuten: { Hoshin.Point }
): (Gundan.State, Gundan.Gundan, Butai.Butai)
	local state = Gundan.new()
	assert(Gundan.add(state, {
		id = "Mikata1",
		gun = "Mikatagun",
		kind = "Jonin",
		jonin = "ShikenJonin3",
		saihenMax = 30,
		heisu = { Mikata1 = 25 },
		butai = "Mikata1",
		yobihei = 60,
	}))
	assert(Gundan.zoen(state, "Mikata1", "Mikata1Zoen1", 5) == 5, "増援を出せなかった")
	local data: Butai.Butai = {
		id = "Mikata1Zoen1",
		gun = "Mikatagun",
		position = { x = position.x, z = position.z },
		heisu = 5,
		shiki = 50,
		shikiHosei = 0,
		mokutekichi = nil,
		keiyuten = {},
		kyoten = nil,
		mokutekiKyoten = nil,
	}
	Butai.setMokutekichi(data, mokutekichi, keiyuten)
	return state, Gundan.get(state, "Mikata1") :: Gundan.Gundan, data
end

-- 点の並び track の first 番目から後に、拠点 kyotenId の範囲の中の点があるか
local function hairu(kyotenList: { Hoshin.Kyoten }, track: { Hoshin.Point }, first: number, kyotenId: string): boolean
	local item = find(kyotenList, kyotenId)
	for index = first, #track do
		if inside(item, track[index]) then
			return true
		end
	end
	return false
end

-- 試験用ステージの、中央と東の間の道の中央寄り（R1 の岩の中央の側）
local R1_ZOEN = { x = 60, z = -60 * 60 / 220 }

test(
	"走る増援の迂回路（#114 の PM判断 2026-10-27 11:46 の3）: 相手に取り返された中央の手前（範囲の外）の増援は、岩がある間は道が無く"
		.. "岩のためだけ（待つ）。岩が消えたら、中央を通らずに道に沿って東の将へ向かう。前の測り方（中央だけから測る）では岩が消えても"
		.. "道が無かった。帰る道は、本陣へたどれない東へは帰らないので無い",
	function()
		local kyotenList, tsunagariList = shiken()
		setGun(kyotenList, "Chuo", "Tekigun")
		setGun(kyotenList, "Higashi", "Mikatagun")
		local sho = butaiIn(kyotenList, "Koryaku", "Mikatagun", "Higashi")
		local r1 = shikenR1(kyotenList)
		expect(gawaKyori(r1, R1_ZOEN) < 0).toBe(true)
		expect(inside(find(kyotenList, "Chuo"), R1_ZOEN)).toBe(false)
		-- 岩がある間: 迂回路は無く、岩が無ければ道がある（岩のためだけ）
		blockRyogun(tsunagariList, "Chuo", "Higashi")
		local walker = zoenWalker(kyotenList, R1_ZOEN, { r1 }, "Mikatagun")
		sho.iwa = { r1 }
		expect(Hoshin.zoenUkairo(walker, sho, kyotenList, tsunagariList)).toBe(nil)
		expect(Hoshin.zoenUkairoIwaDake(walker, sho, kyotenList, tsunagariList)).toBe(true)
		expect(Hoshin.zoenKikan(walker, kyotenList, tsunagariList)).toBe(nil)
		-- 岩が消えた: 道に沿って東の中心を通って将へ（中央の中心を通らない）
		unblock(tsunagariList, "Chuo", "Higashi")
		sho.iwa = nil
		local kieta = zoenWalker(kyotenList, R1_ZOEN, nil, "Mikatagun")
		local michi = Hoshin.zoenUkairo(kieta, sho, kyotenList, tsunagariList) :: { Hoshin.Point }
		expect(michi).toEqual({ R1_ZOEN, { x = 220, z = -60 }, { x = 220, z = -60 } })
		expect(hairu(kyotenList, michi, 1, "Chuo")).toBe(false)
		-- 前の測り方（一番近い端が相手の拠点なら、その拠点だけから測る）では、岩が消えても道が無く、岩のためでもない
		local mae = zoenWalker(kyotenList, R1_ZOEN, nil, "Mikatagun", false)
		expect(Hoshin.zoenUkairo(mae, sho, kyotenList, tsunagariList)).toBe(nil)
		expect(Hoshin.zoenUkairoIwaDake(mae, sho, kyotenList, tsunagariList)).toBe(false)
		-- 東も相手の拠点なら、東の将（相手の拠点の中）へは入れるが、帰る道は無い（中央も東も通り抜けない）
		setGun(kyotenList, "Higashi", "Tekigun")
		expect(Hoshin.zoenUkairo(kieta, sho, kyotenList, tsunagariList)).toEqual(michi)
		expect(Hoshin.zoenKikan(kieta, kyotenList, tsunagariList)).toBe(nil)
	end
)

test(
	"将へ向かえない増援の帰る道（#114 の PM判断 2026-10-27 11:46 の3）: 道に沿ってたどれ、本陣へもたどれる一番近い自分の軍の拠点へ。"
		.. "その拠点の中なら着いている。相手の拠点と岩の区間を通らず、本陣へたどれない拠点へは帰らない",
	function()
		local kyotenList, tsunagariList = shiken()
		-- 味方本陣と中央の間の道の上。中央は敵軍のまま。一番近い自分の軍の拠点は味方本陣
		local walker = zoenWalker(kyotenList, { x = 0, z = 150 }, nil, "Mikatagun")
		local kikan = Hoshin.zoenKikan(walker, kyotenList, tsunagariList) :: Hoshin.ZoenKikan
		expect(kikan.kyoten).toBe("MikataHonjin")
		expect(kikan.points).toEqual({ { x = 0, z = 150 }, { x = 0, z = 280 } })
		expect(kikan.tochaku).toBe(false)
		-- 味方本陣の中なら着いている（点は増援の位置だけ）
		local naka = Hoshin.zoenKikan(
			zoenWalker(kyotenList, { x = 10, z = 240 }, nil, "Mikatagun"),
			kyotenList,
			tsunagariList
		) :: Hoshin.ZoenKikan
		expect(naka.kyoten).toBe("MikataHonjin")
		expect(naka.points).toEqual({ { x = 10, z = 240 } })
		expect(naka.tochaku).toBe(true)
		-- 中央と西の間の道の西寄り: 西へ（道のりが一番近い）。西と味方本陣の間を岩で塞ぐと、西から本陣へは中央を通れないので、
		-- 本陣へたどれず帰らない
		local nishiYori = zoenWalker(kyotenList, { x = -170, z = 46 }, nil, "Mikatagun")
		expect((Hoshin.zoenKikan(nishiYori, kyotenList, tsunagariList) :: Hoshin.ZoenKikan).kyoten).toBe("Nishi")
		blockRyogun(tsunagariList, "MikataHonjin", "Nishi")
		expect(Hoshin.zoenKikan(nishiYori, kyotenList, tsunagariList)).toBe(nil)
		-- 中央を取っていれば、西からではなく（西は本陣へ中央を通って戻れる）一番近い西へ
		setGun(kyotenList, "Chuo", "Mikatagun")
		expect((Hoshin.zoenKikan(nishiYori, kyotenList, tsunagariList) :: Hoshin.ZoenKikan).kyoten).toBe("Nishi")
	end
)

test(
	"実移動（#114 の PM判断 2026-10-27 11:46 の3「岩消滅後、経路再成立時の合流」）: 中央の側で自軍の R1 の岩に止められた味方の"
		.. "増援は、待つ間に敵軍が中央を取り返しても岩のためだけなので待ち、岩が消えたら中央に入らずに道に沿って東の将へ走って合流する。"
		.. "岩がある間は岩を越えず、帰らず、兵は返さず、合流は1回だけで残兵力は変わらない。前の測り方では岩が消えた後もその場に残った",
	function()
		for _, ryotan in { true, false } do
			local kyotenList, tsunagariList = shiken()
			setGun(kyotenList, "Chuo", "Mikatagun")
			setGun(kyotenList, "Higashi", "Mikatagun")
			local sho = butaiIn(kyotenList, "Koryaku", "Mikatagun", "Higashi")
			local r1 = shikenR1(kyotenList)
			local state, gundan, data = mikataZoen(R1_ZOEN, { x = 220, z = -60 }, {})
			local zanheiryoku = Gundan.zanheiryokuOf(gundan)
			local sim = zoenSim(kyotenList, tsunagariList, data, sho, ryotan)
			-- 自軍の R1 の岩が落ちた。迂回路は無い（東へは中央と東の間の道だけ）ので、岩の手前で待つ
			blockRyogun(tsunagariList, "Chuo", "Higashi")
			sim.run(10, { r1 })
			expect(sim.jotai).toBe("Matsu")
			-- 待つ間に敵軍が中央を取り返す。将への道は岩のためだけに無いので、帰らずに待つ
			setGun(kyotenList, "Chuo", "Tekigun")
			local kawatta = #sim.track
			sim.run(10, { r1 })
			expect(sim.jotai).toBe(if ryotan then "Matsu" else "KeiroNashi")
			for _, point in sim.track do
				expect(gawaKyori(r1, point) < 0).toBe(true)
			end
			expect(table.find(sim.handan, "Kikan")).toBe(nil)
			expect(Gundan.zoenHeisuOf(gundan)).toBe(5)
			expect(gundan.yobihei).toBe(55)
			-- 岩が消えた
			unblock(tsunagariList, "Chuo", "Higashi")
			sim.run(20, nil)
			expect(hairu(kyotenList, sim.track, kawatta, "Chuo")).toBe(false)
			if ryotan then
				expect(sim.gouryu).toBe(true)
				expect(table.find(sim.handan, "Hikinaoshi") ~= nil).toBe(true)
				expect((Gundan.gouryu(state, "Mikata1Zoen1") :: Gundan.GouryuMove).amount).toBe(5)
				expect(Gundan.gouryu(state, "Mikata1Zoen1")).toBe(nil)
				expect(gundan.heisu.Mikata1).toBe(30)
			else
				-- 前の測り方: 中央の手前から東へ向かえず、帰る道も無いので、その場に残る（合流中のまま）
				expect(sim.gouryu).toBe(false)
				expect(sim.jotai).toBe("KeiroNashi")
				expect(Gundan.zoenHeisuOf(gundan)).toBe(5)
			end
			expect(Gundan.zanheiryokuOf(gundan)).toBe(zanheiryoku)
			expect(#Gundan.kensa(state)).toBe(0)
		end
	end
)

test(
	"実移動（#114 の PM判断 2026-10-27 11:46 の3「拠点所属変更等で到達不能のままの扱い」）: 味方本陣から中央を通って東の将へ走る"
		.. "味方の増援は、敵軍が中央を取り返すと将へ向かえないので、中央に入らずに味方本陣へ道に沿って帰り、着いたら返す。帰る間に中央を"
		.. "取り戻せば、帰るのをやめて将へ走り直して合流する。返すのは残りの兵を1回だけで、残兵力は変わらない",
	function()
		for _, torimodosu in { false, true } do
			local kyotenList, tsunagariList = shiken()
			setGun(kyotenList, "Chuo", "Mikatagun")
			setGun(kyotenList, "Higashi", "Mikatagun")
			local sho = butaiIn(kyotenList, "Koryaku", "Mikatagun", "Higashi")
			local state, gundan, data = mikataZoen({ x = 0, z = 200 }, { x = 220, z = -60 }, { { x = 0, z = 0 } })
			local zanheiryoku = Gundan.zanheiryokuOf(gundan)
			local sim = zoenSim(kyotenList, tsunagariList, data, sho)
			sim.run(2, nil)
			expect(sim.jotai).toBe("Hashiru")
			-- 敵軍が中央を取り返す
			setGun(kyotenList, "Chuo", "Tekigun")
			local kawatta = #sim.track
			if torimodosu then
				sim.run(1.5, nil)
				expect(sim.jotai).toBe("Kikan")
				expect(sim.kikanSaki).toBe("MikataHonjin")
				-- 帰る間に中央を取り戻す。将へ走り直して合流する（返さない）
				setGun(kyotenList, "Chuo", "Mikatagun")
				sim.run(30, nil)
				expect(sim.gouryu).toBe(true)
				expect(sim.henkyaku).toBe(false)
				local kikan = table.find(sim.handan, "Kikan") :: number
				expect(table.find(sim.handan, "Hikinaoshi", kikan) ~= nil).toBe(true)
				expect((Gundan.gouryu(state, "Mikata1Zoen1") :: Gundan.GouryuMove).amount).toBe(5)
			else
				sim.run(30, nil)
				expect(sim.henkyaku).toBe(true)
				expect(sim.kikanSaki).toBe("MikataHonjin")
				expect(table.find(sim.handan, "Kikan") ~= nil).toBe(true)
				expect(table.find(sim.handan, "KeiroNashi")).toBe(nil)
				expect(inside(find(kyotenList, "MikataHonjin"), data.position)).toBe(true)
				expect(hairu(kyotenList, sim.track, kawatta, "Chuo")).toBe(false)
				-- 返す（GundanService と同じく、外す前の兵数で合わせてから返却で外す）。2回目は返さない
				expect(Gundan.douki(state, "Mikata1Zoen1", data.heisu)).toBe(0)
				expect(Gundan.removeButai(state, "Mikata1Zoen1", "Henkyaku")).toBe(5)
				expect(Gundan.removeButai(state, "Mikata1Zoen1", "Henkyaku")).toBe(0)
				expect(Gundan.gouryu(state, "Mikata1Zoen1")).toBe(nil)
				expect(gundan.yobihei).toBe(60)
				expect(Gundan.zoenHeisuOf(gundan)).toBe(0)
			end
			expect(Gundan.zanheiryokuOf(gundan)).toBe(zanheiryoku)
			expect(#Gundan.kensa(state)).toBe(0)
		end
	end
)

test(
	"実移動（#114 の PM判断 2026-10-27 11:46 の3）: 中央と東の間の道で、中央も東も敵軍の拠点になった味方の増援は、西の将へも帰る拠点へも"
		.. "相手の拠点を通らずに向かえないので、その場で待つ（中央にも東にも入らない。兵は合流中のまま）。中央を取り戻したら将へ走り直す",
	function()
		local kyotenList, tsunagariList = shiken()
		setGun(kyotenList, "Chuo", "Mikatagun")
		local sho = butaiIn(kyotenList, "Koryaku", "Mikatagun", "Nishi")
		local state, gundan, data = mikataZoen({ x = 150, z = -41 }, { x = -220, z = 60 }, { { x = 0, z = 0 } })
		local sim = zoenSim(kyotenList, tsunagariList, data, sho)
		sim.run(0.5, nil)
		setGun(kyotenList, "Chuo", "Tekigun")
		local kawatta = #sim.track
		sim.run(10, nil)
		expect(sim.jotai).toBe("KeiroNashi")
		expect(hairu(kyotenList, sim.track, kawatta, "Chuo")).toBe(false)
		expect(hairu(kyotenList, sim.track, 1, "Higashi")).toBe(false)
		expect(sim.track[#sim.track]).toEqual(sim.track[kawatta + 1])
		expect(Gundan.zoenHeisuOf(gundan)).toBe(5)
		expect(gundan.yobihei).toBe(55)
		setGun(kyotenList, "Chuo", "Mikatagun")
		sim.run(40, nil)
		expect(sim.gouryu).toBe(true)
		expect((Gundan.gouryu(state, "Mikata1Zoen1") :: Gundan.GouryuMove).amount).toBe(5)
		expect(#Gundan.kensa(state)).toBe(0)
	end
)

test(
	"実移動（伊賀1・敵軍。#114 の PM判断 2026-10-27 11:46 の3）: 峠のふもとから川辺を通って門前の将へ走る敵軍の増援は、味方軍が川辺を"
		.. "取り返すと（竹林も味方軍で迂回路が無い）、川辺に入らずに峠のふもとへ帰り、着いたら返す",
	function()
		local kyotenList, tsunagariList = iga1Michi()
		setGun(kyotenList, "Kawabe", "Tekigun")
		setGun(kyotenList, "Monzen", "Tekigun")
		local sho = butaiIn(kyotenList, "Koryaku", "Tekigun", "Monzen")
		local state, gundan, data = r2Zoen()
		local zanheiryoku = Gundan.zanheiryokuOf(gundan)
		data.position = { x = 90, z = -122 }
		Butai.setMokutekichi(data, { x = 0, z = 300 }, { { x = 300, z = 60 }, { x = 170, z = 220 } })
		local sim = zoenSim(kyotenList, tsunagariList, data, sho)
		sim.run(1, nil)
		expect(sim.jotai).toBe("Hashiru")
		setGun(kyotenList, "Kawabe", "Mikatagun")
		local kawatta = #sim.track
		sim.run(30, nil)
		expect(sim.henkyaku).toBe(true)
		expect(sim.kikanSaki).toBe("Fumoto")
		expect(hairu(kyotenList, sim.track, kawatta, "Kawabe")).toBe(false)
		expect(inside(find(kyotenList, "Fumoto"), data.position)).toBe(true)
		expect(Gundan.removeButai(state, "Teki1Zoen1", "Henkyaku")).toBe(5)
		expect(Gundan.removeButai(state, "Teki1Zoen1", "Henkyaku")).toBe(0)
		expect(gundan.yobihei).toBe(60)
		expect(Gundan.zanheiryokuOf(gundan)).toBe(zanheiryoku)
		expect(#Gundan.kensa(state)).toBe(0)
	end
)

-- 優先の攻略目標（#117 の PM判断追記 2026-11-10。経路の判断は #102）。伊賀1のカルマの Teki2 は、道のりが近い川辺（397）でなく
-- 左の竹林（422）を先に攻める

-- 配置（Haichi.luau）の伊賀1の Teki2 を、峠のふもとの中にとどまっている部隊にする（方針・担当の拠点・優先の攻略目標は配置のまま）
local function karmaButai(kyotenList: { Hoshin.Kyoten }): Hoshin.Butai
	for _, item in (Haichi.get("Iga1") :: Haichi.Haichi).butai do
		if item.id == "Teki2" then
			local result = butaiIn(kyotenList, item.hoshin, item.gun, item.kyoten)
			result.id = item.id
			result.yusen = item.yusen
			return result
		end
	end
	error("伊賀1の配置に Teki2 が無い")
end

-- HoshinService と同じ覚え方で判断を重ねる（外した理由が付いた判断の後は、優先の攻略目標を渡さない。前の判断を次へ渡す）
local function yusenStep(
	item: Hoshin.Butai,
	kioku: { yusen: string?, kaijo: Hoshin.YusenKaijo? },
	kyotenList: { Hoshin.Kyoten },
	tsunagariList: { Hoshin.Tsunagari }
): Hoshin.Decision
	item.yusen = if kioku.kaijo then nil else kioku.yusen
	local decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
	if decision.yusenKaijo and not kioku.kaijo then
		kioku.kaijo = decision.yusenKaijo
	end
	item.previous = decision
	return decision
end

test(
	"優先の攻略目標が有効な間は、道のりが一番近い川辺でなく竹林を目指し、道の途中でも中で攻めている間も変えない（伊賀1のカルマの Teki2）",
	function()
		local kyotenList, tsunagariList = iga1()
		local karma = karmaButai(kyotenList)
		expect(karma.hoshin).toBe("Koryaku")
		expect(karma.tanto).toBe("Fumoto")
		expect(karma.yusen).toBe("Chikurin")
		-- 優先の攻略目標の無い攻略の部隊（同じ峠のふもとから始まるアウンの Teki1）は、今までどおり道のりが一番近い川辺
		local aun = butaiIn(kyotenList, "Koryaku", "Tekigun", "Fumoto")
		local aunDecision = Hoshin.decide(aun, kyotenList, tsunagariList, {}, PARAMS)
		expect(aunDecision.kyoten).toBe("Kawabe")
		expect(aunDecision.yusenKaijo).toBe(nil)
		-- カルマは竹林。既存のつながり（峠のふもと→竹林）をそのままたどるので、次に向かう拠点も竹林
		local decision = Hoshin.decide(karma, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kind).toBe("Kyoten")
		expect(decision.kyoten).toBe("Chikurin")
		expect(decision.next).toBe("Chikurin")
		expect(decision.riyu).toBe("Koryaku")
		expect(decision.yusenKaijo).toBe(nil)
		-- 道の途中（峠のふもとを出て竹林へ向かっている）
		karma.position = { x = -150, z = -60 }
		karma.atKyoten = false
		karma.mokutekiKyoten = "Chikurin"
		karma.previous = decision
		decision = Hoshin.decide(karma, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kyoten).toBe("Chikurin")
		expect(decision.riyu).toBe("Koryaku")
		expect(decision.yusenKaijo).toBe(nil)
		-- 竹林の中で攻めている（まだ味方軍の拠点）。落とすまでとどまる
		local chikurin = find(kyotenList, "Chikurin")
		karma.position = { x = chikurin.x, z = chikurin.z }
		karma.kyoten = "Chikurin"
		karma.prevKyoten = "Fumoto"
		karma.atKyoten = true
		karma.mokutekiKyoten = nil
		karma.previous = decision
		decision = Hoshin.decide(karma, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kyoten).toBe("Chikurin")
		expect(decision.next).toBe(nil)
		expect(decision.riyu).toBe("Koryaku")
		expect(decision.yusenKaijo).toBe(nil)
	end
)

test(
	"優先の攻略目標は、相手の軍の拠点でなくなる・たどれない・一覧に無いのどれでも外れ、その判断から道のりが一番近い相手の拠点へ戻る",
	function()
		-- 竹林を落とした（敵軍の所属になった）。竹林の中から、道のりが一番近い相手の拠点の門前（382）へ
		local kyotenList, tsunagariList = iga1()
		local karma = karmaButai(kyotenList)
		local chikurin = find(kyotenList, "Chikurin")
		setGun(kyotenList, "Chikurin", "Tekigun")
		karma.position = { x = chikurin.x, z = chikurin.z }
		karma.kyoten = "Chikurin"
		karma.prevKyoten = "Fumoto"
		local decision = Hoshin.decide(karma, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kyoten).toBe("Monzen")
		expect(decision.riyu).toBe("Koryaku")
		expect(decision.yusenKaijo).toBe("Shozoku")
		-- ほかの敵軍の部隊が先に落とした（カルマはまだ峠のふもと）。空の竹林へ攻めに行かず、川辺へ
		kyotenList, tsunagariList = iga1()
		setGun(kyotenList, "Chikurin", "Tekigun")
		decision = Hoshin.decide(karmaButai(kyotenList), kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kyoten).toBe("Kawabe")
		expect(decision.yusenKaijo).toBe("Shozoku")
		-- どちらの軍にも属さない拠点になっても、攻める相手がいないので外す
		kyotenList, tsunagariList = iga1()
		setGun(kyotenList, "Chikurin", nil)
		decision = Hoshin.decide(karmaButai(kyotenList), kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kyoten).toBe("Kawabe")
		expect(decision.yusenKaijo).toBe("Shozoku")
		-- 峠のふもと→竹林だけを落石で塞がれても、敵軍の拠点をたどる裏の道（峠の中腹→風魔の本陣→崖上→崖下→竹林）でたどれる間は
		-- 外さず、目標は竹林のまま道筋だけが変わる
		kyotenList, tsunagariList = iga1()
		block(tsunagariList, "Chikurin", "Fumoto", "Tekigun")
		decision = Hoshin.decide(karmaButai(kyotenList), kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kyoten).toBe("Chikurin")
		expect(decision.next).toBe("Chufuku")
		expect(decision.yusenKaijo).toBe(nil)
		-- 崖下→竹林も塞がれた（到達不能）。川辺を落とさないと竹林へ回れないので、川辺へ
		block(tsunagariList, "Chikurin", "Gakeshita", "Tekigun")
		decision = Hoshin.decide(karmaButai(kyotenList), kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kyoten).toBe("Kawabe")
		expect(decision.riyu).toBe("Koryaku")
		expect(decision.yusenKaijo).toBe("KeiroNashi")
		-- 一覧に無い拠点
		kyotenList, tsunagariList = iga1()
		karma = karmaButai(kyotenList)
		karma.yusen = "Nai"
		decision = Hoshin.decide(karma, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kyoten).toBe("Kawabe")
		expect(decision.yusenKaijo).toBe("Fumei")
		-- 攻める先がどこにも無くても（相手の拠点が残っていない）、外した理由は担当の拠点へ戻る判断に付く
		kyotenList, tsunagariList = iga1()
		for _, item in kyotenList do
			item.gun = "Tekigun"
		end
		decision = Hoshin.decide(karmaButai(kyotenList), kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kyoten).toBe("Fumoto")
		expect(decision.riyu).toBe("Shubi")
		expect(decision.yusenKaijo).toBe("Shozoku")
		-- 防衛の部隊に書いても使わない（外した理由も付けない）
		kyotenList, tsunagariList = iga1()
		karma = karmaButai(kyotenList)
		karma.hoshin = "Boei"
		decision = Hoshin.decide(karma, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kyoten).toBe("Fumoto")
		expect(decision.riyu).toBe("Shubi")
		expect(decision.yusenKaijo).toBe(nil)
		local mokuhyo, kaijo = Hoshin.yusenOf(karma, kyotenList, {})
		expect(mokuhyo).toBe(nil)
		expect(kaijo).toBe(nil)
	end
)

test(
	"優先の攻略目標は一度外したら戻さず、道が開いても竹林を取り返されても、同じ拠点の間を行き来しない",
	function()
		-- 落石で竹林への道（峠のふもと→竹林と、裏の崖下→竹林）を塞がれて川辺へ向かった後、岩が消えても川辺のまま
		local kyotenList, tsunagariList = iga1()
		local karma = karmaButai(kyotenList)
		local kioku: { yusen: string?, kaijo: Hoshin.YusenKaijo? } = { yusen = karma.yusen, kaijo = nil }
		expect(yusenStep(karma, kioku, kyotenList, tsunagariList).kyoten).toBe("Chikurin")
		block(tsunagariList, "Chikurin", "Fumoto", "Tekigun")
		block(tsunagariList, "Chikurin", "Gakeshita", "Tekigun")
		expect(yusenStep(karma, kioku, kyotenList, tsunagariList).kyoten).toBe("Kawabe")
		expect(kioku.kaijo).toBe("KeiroNashi")
		unblock(tsunagariList, "Chikurin", "Fumoto")
		unblock(tsunagariList, "Chikurin", "Gakeshita")
		for _ = 1, 3 do
			local decision = yusenStep(karma, kioku, kyotenList, tsunagariList)
			expect(decision.kyoten).toBe("Kawabe")
			expect(decision.yusenKaijo).toBe(nil)
		end
		-- 覚えずに渡し続けると竹林へ引き返す（外した後に渡さないのは呼ぶ側の役目）
		karma.yusen = "Chikurin"
		expect(Hoshin.decide(karma, kyotenList, tsunagariList, {}, PARAMS).kyoten).toBe("Chikurin")

		-- 竹林を落として門前へ向かった後、味方軍が竹林を取り返しても（後方を失っていない位置で）竹林へ引き返さない
		kyotenList, tsunagariList = iga1()
		karma = karmaButai(kyotenList)
		kioku = { yusen = karma.yusen, kaijo = nil }
		setGun(kyotenList, "Chikurin", "Tekigun")
		expect(yusenStep(karma, kioku, kyotenList, tsunagariList).kyoten).toBe("Kawabe")
		expect(kioku.kaijo).toBe("Shozoku")
		setGun(kyotenList, "Chikurin", "Mikatagun")
		for _ = 1, 3 do
			expect(yusenStep(karma, kioku, kyotenList, tsunagariList).kyoten).toBe("Kawabe")
		end
		expect(kioku.kaijo).toBe("Shozoku")
	end
)

test(
	"優先の攻略目標へ向かう間も、兵站の決まりが先。竹林の中で後方の峠のふもとを取られたら攻め続けずに撤退か突破を選び、優先は外さない",
	function()
		local kyotenList, tsunagariList = iga1()
		local karma = karmaButai(kyotenList)
		local kioku: { yusen: string?, kaijo: Hoshin.YusenKaijo? } = { yusen = karma.yusen, kaijo = nil }
		local chikurin = find(kyotenList, "Chikurin")
		karma.position = { x = chikurin.x, z = chikurin.z }
		karma.kyoten = "Chikurin"
		karma.prevKyoten = "Fumoto"
		expect(yusenStep(karma, kioku, kyotenList, tsunagariList).riyu).toBe("Koryaku")
		-- 後方の峠のふもとを味方軍に取られた。竹林の隣の崖下は本陣へつながった敵軍の拠点なので、そこへ撤退する
		setGun(kyotenList, "Fumoto", "Mikatagun")
		local decision = yusenStep(karma, kioku, kyotenList, tsunagariList)
		expect(decision.riyu).toBe("Tettai")
		expect(decision.kyoten).toBe("Gakeshita")
		expect(decision.tettai).toBe(true)
		expect(decision.yusenKaijo).toBe(nil)
		expect(kioku.kaijo).toBe(nil)
		-- 崖下に着いたら、ふだんの判断へ戻る。竹林はまだ味方軍の拠点でたどれるので、もう一度竹林を攻める
		local gakeshita = find(kyotenList, "Gakeshita")
		karma.position = { x = gakeshita.x, z = gakeshita.z }
		karma.kyoten = "Gakeshita"
		karma.prevKyoten = "Chikurin"
		decision = yusenStep(karma, kioku, kyotenList, tsunagariList)
		expect(decision.riyu).toBe("Koryaku")
		expect(decision.kyoten).toBe("Chikurin")
	end
)

test(
	"率いる部隊を失ったカルマ（増援・突撃の単騎）も、配置の部隊の優先の攻略目標のまま竹林を目指し、外した後は川辺へ向かう",
	function()
		local kyotenList, tsunagariList = iga1()
		local jonin = joninIn(kyotenList, "Tekigun", "Fumoto")
		jonin.id = "Karma"
		local hoshin: Hoshin.TankiHoshin = { hoshin = "Koryaku", tanto = "Fumoto", yusen = "Chikurin" }
		for _, mode in { "Zoen", "Totsugeki" } do
			local decision = Hoshin.decideTanki(jonin, mode, nil, kyotenList, tsunagariList, {}, PARAMS, hoshin)
			expect(decision.kyoten).toBe("Chikurin")
			expect(decision.riyu).toBe("Koryaku")
			expect(decision.yusenKaijo).toBe(nil)
			-- 外した後（呼ぶ側が渡さない）は、道のりが一番近い川辺
			local nashi: Hoshin.TankiHoshin = { hoshin = "Koryaku", tanto = "Fumoto" }
			decision = Hoshin.decideTanki(jonin, mode, nil, kyotenList, tsunagariList, {}, PARAMS, nashi)
			expect(decision.kyoten).toBe("Kawabe")
		end
		-- 竹林が敵軍の所属になっていれば、単騎の判断でも外した理由を返す
		setGun(kyotenList, "Chikurin", "Tekigun")
		local decision = Hoshin.decideTanki(jonin, "Zoen", nil, kyotenList, tsunagariList, {}, PARAMS, hoshin)
		expect(decision.kyoten).toBe("Kawabe")
		expect(decision.yusenKaijo).toBe("Shozoku")
	end
)

test(
	"優先の攻略目標にとどまる部隊（todomaru）は、後方を取られても、落とした後も、部隊を失っても、その拠点から離れない（#159 の本人の依頼 2026-11-24）",
	function()
		-- 伊賀1の道で確かめる（カルマの Teki2 と同じ形の部隊。峠のふもとから、優先の攻略目標の竹林へ）
		local function todomaruButai(kyotenList: { Hoshin.Kyoten }): Hoshin.Butai
			local item = karmaButai(kyotenList)
			item.todomaru = true
			return item
		end
		-- ふだん: 優先の攻略目標へ向かう（todomaru が無いときと同じ）
		local kyotenList, tsunagariList = iga1()
		local decision = Hoshin.decide(todomaruButai(kyotenList), kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kind).toBe("Kyoten")
		expect(decision.kyoten).toBe("Chikurin")
		expect(decision.riyu).toBe("Koryaku")
		expect(decision.yusenKaijo).toBe(nil)
		expect(decision).toEqual(Hoshin.decide(karmaButai(kyotenList), kyotenList, tsunagariList, {}, PARAMS))
		-- 落とした後（竹林が敵軍の所属）。todomaru が無ければ門前へ攻めに出るが、あれば竹林の中にとどまる（next が nil）。
		-- 優先の攻略目標は外さない
		local function naka(todomaru: boolean): Hoshin.Butai
			local item = karmaButai(kyotenList)
			local chikurin = find(kyotenList, "Chikurin")
			item.position = { x = chikurin.x, z = chikurin.z }
			item.kyoten = "Chikurin"
			item.prevKyoten = "Fumoto"
			item.todomaru = if todomaru then true else nil
			return item
		end
		kyotenList, tsunagariList = iga1()
		setGun(kyotenList, "Chikurin", "Tekigun")
		expect(Hoshin.decide(naka(false), kyotenList, tsunagariList, {}, PARAMS).kyoten).toBe("Monzen")
		decision = Hoshin.decide(naka(true), kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kind).toBe("Kyoten")
		expect(decision.kyoten).toBe("Chikurin")
		expect(decision.next).toBe(nil)
		expect(decision.yusenKaijo).toBe(nil)
		-- ほかの敵軍の部隊が先に落とした（まだ峠のふもと）。todomaru が無ければ川辺へ替えるが、あれば竹林へ向かう
		decision = Hoshin.decide(todomaruButai(kyotenList), kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kyoten).toBe("Chikurin")
		expect(decision.yusenKaijo).toBe(nil)
		-- 後方を取られた（竹林の中にいる間に、峠のふもとと崖下を味方軍に落とされた。本陣へつながらない）。todomaru が無ければ
		-- 孤立・撤退・突破の判断で竹林を離れるが、あれば竹林にとどまる。竹林が味方軍の所属のままでも（落とす前でも）同じ
		for _, chikurinGun in { "Tekigun", "Mikatagun" } do
			kyotenList, tsunagariList = iga1()
			setGun(kyotenList, "Chikurin", chikurinGun)
			setGun(kyotenList, "Fumoto", "Mikatagun")
			setGun(kyotenList, "Gakeshita", "Mikatagun")
			local futsu = Hoshin.decide(naka(false), kyotenList, tsunagariList, {}, PARAMS)
			expect(futsu.kyoten == "Chikurin" and futsu.riyu == "Koryaku").toBe(false)
			decision = Hoshin.decide(naka(true), kyotenList, tsunagariList, {}, PARAMS)
			expect(decision.kind).toBe("Kyoten")
			expect(decision.kyoten).toBe("Chikurin")
			expect(decision.riyu).toBe("Koryaku")
			expect(decision.next).toBe(nil)
			expect(decision.tettai).toBe(nil)
		end
		-- たどれない（峠のふもとから竹林への道を両方塞がれた）。ほかの拠点へ替えず、その場で待つ
		kyotenList, tsunagariList = iga1()
		block(tsunagariList, "Chikurin", "Fumoto", "Tekigun")
		block(tsunagariList, "Chikurin", "Gakeshita", "Tekigun")
		decision = Hoshin.decide(todomaruButai(kyotenList), kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kind).toBe("Stay")
		expect(decision.riyu).toBe("KeiroNashi")
		expect(decision.yusenKaijo).toBe(nil)
		-- 部隊を失った上忍（突撃・増援の単騎）も、竹林の中にとどまる。todomaru が無ければ門前へ出る
		kyotenList, tsunagariList = iga1()
		setGun(kyotenList, "Chikurin", "Tekigun")
		local jonin = joninIn(kyotenList, "Tekigun", "Chikurin")
		local tomaru: Hoshin.TankiHoshin = { hoshin = "Koryaku", tanto = "Fumoto", yusen = "Chikurin", todomaru = true }
		local futsu: Hoshin.TankiHoshin = { hoshin = "Koryaku", tanto = "Fumoto", yusen = "Chikurin" }
		for _, mode in { "Zoen", "Totsugeki" } do
			decision = Hoshin.decideTanki(jonin, mode, nil, kyotenList, tsunagariList, {}, PARAMS, tomaru)
			expect(decision.kyoten).toBe("Chikurin")
			expect(decision.next).toBe(nil)
			expect(
				Hoshin.decideTanki(jonin, mode, nil, kyotenList, tsunagariList, {}, PARAMS, futsu).kyoten == "Chikurin"
			).toBe(false)
		end
		-- 攻略でない部隊と、優先の攻略目標の無い部隊には効かない
		kyotenList, tsunagariList = iga1()
		local boei = todomaruButai(kyotenList)
		boei.hoshin = "Boei"
		expect(Hoshin.decide(boei, kyotenList, tsunagariList, {}, PARAMS).kyoten).toBe("Fumoto")
		local nashi = todomaruButai(kyotenList)
		nashi.yusen = nil
		expect(Hoshin.decide(nashi, kyotenList, tsunagariList, {}, PARAMS).kyoten).toBe("Kawabe")
	end
)

test(
	"兵站だけのつながり（拠点の heitanTonari）は本陣へのつながりにだけ入り、道のり・増援の経路・迂回路には入らない（#159）",
	function()
		-- 敵軍の本陣 H — A — 味方軍の拠点 M — 敵軍の拠点 B — 味方軍の本陣 MH。B は歩く道では敵軍の本陣から切れている
		local function sekai(heitan: boolean): ({ Hoshin.Kyoten }, { Hoshin.Tsunagari })
			local kyotenList = {
				kyoten("H", "Tekigun", 0, 0),
				kyoten("A", "Tekigun", 100, 0),
				kyoten("M", "Mikatagun", 200, 0),
				kyoten("B", "Tekigun", 300, 0),
				kyoten("MH", "Mikatagun", 300, 200),
			}
			kyotenList[1].honjin = true
			kyotenList[5].honjin = true
			for _, item in kyotenList do
				item.shubiHeisu = 40
			end
			if heitan then
				kyotenList[2].heitanTonari = { "B" }
				kyotenList[4].heitanTonari = { "A" }
			end
			local tsunagariList: { Hoshin.Tsunagari } = {
				{ kyotenA = "H", kyotenB = "A" },
				{ kyotenA = "A", kyotenB = "M" },
				{ kyotenA = "M", kyotenB = "B" },
				{ kyotenA = "B", kyotenB = "MH" },
			}
			return kyotenList, tsunagariList
		end
		local function keys(set: { [string]: any }): { string }
			local list = {}
			for key in set do
				table.insert(list, key)
			end
			table.sort(list)
			return list
		end
		for _, heitan in { false, true } do
			local kyotenList, tsunagariList = sekai(heitan)
			local walker = butaiIn(kyotenList, "Koryaku", "Tekigun", "B")
			walker.heisu = 30
			local connected = Hoshin.honjinConnected(kyotenList, tsunagariList, "Tekigun") :: { [string]: boolean }
			expect(keys(connected)).toEqual(if heitan then { "A", "B", "H" } else { "A", "H" })
			-- 味方軍の本陣へのつながりは変わらない
			expect(keys(Hoshin.honjinConnected(kyotenList, tsunagariList, "Mikatagun") :: { [string]: boolean })).toEqual({
				"MH",
			})
			-- 歩く道のりは、どちらでも同じ。B から A・H へは行けない
			expect(keys(Hoshin.reach(kyotenList, tsunagariList, "Tekigun", "B"))).toEqual({ "B", "M", "MH" })
			expect(keys(Hoshin.reach(kyotenList, tsunagariList, "Tekigun", "A"))).toEqual({ "A", "H", "M" })
			-- 増援の経路と迂回路にも入らない（本陣へ歩いて戻れない）
			expect(Hoshin.zoenMichi(walker, kyotenList, tsunagariList, 54)).toBe(nil)
			expect(Hoshin.zoenIwaDake(walker, kyotenList, tsunagariList)).toBe(false)
			local target = butaiIn(kyotenList, "Koryaku", "Tekigun", "A")
			expect(Hoshin.zoenUkairoIwaDake(walker, target, kyotenList, tsunagariList)).toBe(false)
			-- 孤立の判断だけが変わる。兵站でつながっていれば、守備より兵の少ない攻略の部隊も「戦力不足」で待たずに隣の相手の拠点を攻める
			local decision = Hoshin.decide(walker, kyotenList, tsunagariList, {}, PARAMS)
			if heitan then
				expect(decision.riyu).toBe("Koryaku")
				expect(decision.kyoten).toBe("M")
			else
				expect(decision.riyu).toBe("Senryoku")
				expect(decision.kyoten).toBe("B")
			end
		end
	end
)

-- 伊賀2 の新しい配置（Haichi.luau の Iga2Shin）の拠点とつながり。位置は灰箱の目印、兵站だけのつながりは拠点の隣として渡す
-- （HoshinService と同じ）。koritsuNashi なら、どの拠点も孤立として扱わない拠点にする（Stages.luau の koritsuNashi。#212）
local function iga2Shin(koritsuNashi: boolean): ({ Hoshin.Kyoten }, { Hoshin.Tsunagari })
	local haichi = Haichi.get("Iga2Shin") :: Haichi.Haichi
	local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
	local ichi = {}
	for id, item in mejirushi.kyoten do
		ichi[id] = { x = item.x, z = item.z }
	end
	local kyotenList, tsunagariList = fromHaichi("Iga2Shin", ichi)
	for _, tsunagari in haichi.heitanTsunagari or {} do
		for _, pair in { { tsunagari.kyotenA, tsunagari.kyotenB }, { tsunagari.kyotenB, tsunagari.kyotenA } } do
			local item = find(kyotenList, pair[1])
			local tonari = item.heitanTonari or {}
			item.heitanTonari = tonari
			table.insert(tonari, pair[2])
		end
	end
	for _, item in kyotenList do
		item.koritsuNashi = if koritsuNashi then true else nil
	end
	return kyotenList, tsunagariList
end

local function narabe(set: { [string]: boolean }?): { string }
	local ids = {}
	for id in set or {} do
		table.insert(ids, id)
	end
	table.sort(ids)
	return ids
end

test(
	"孤立として扱わないステージ（拠点の koritsuNashi）は、兵站線が切れた拠点も本陣へつながった拠点に数える（#212。伊賀2 の味方拠点と脱出地点）",
	function()
		-- 今まで: 味方軍は外のハヤテの陣だけ。敵軍は兵站だけのつながりで、開始時は全部つながっている
		local kyotenList, tsunagariList = iga2Shin(false)
		expect(narabe(Hoshin.honjinConnected(kyotenList, tsunagariList, "Mikatagun"))).toEqual({ "HayateJin" })
		local teki = narabe(Hoshin.honjinConnected(kyotenList, tsunagariList, "Tekigun"))
		expect(#teki).toBe(11)
		-- 孤立なし: 味方拠点と脱出地点も入る。相手の軍の拠点は入らない。敵軍は変わらない
		local nashiList, nashiTsunagari = iga2Shin(true)
		expect(narabe(Hoshin.honjinConnected(nashiList, nashiTsunagari, "Mikatagun"))).toEqual({
			"DasshutsuChi",
			"HayateJin",
			"MikataKyoten",
		})
		expect(narabe(Hoshin.honjinConnected(nashiList, nashiTsunagari, "Tekigun"))).toEqual(teki)
		-- 九の砦と十の砦を落とした後の十一の砦（敵軍。#202 の形）も、孤立なしならつながった扱い
		for _, list in { kyotenList, nashiList } do
			setGun(list, "Toride9", "Mikatagun")
			setGun(list, "Toride10", "Mikatagun")
		end
		expect((Hoshin.honjinConnected(kyotenList, tsunagariList, "Tekigun") :: any).Toride11).toBe(nil)
		expect((Hoshin.honjinConnected(nashiList, nashiTsunagari, "Tekigun") :: any).Toride11).toBe(true)
		-- 本陣が一覧に無い軍は、今までどおり判断しない（nil）
		find(nashiList, "Toride7").honjin = false
		expect(Hoshin.honjinConnected(nashiList, nashiTsunagari, "Tekigun")).toBe(nil)
		-- 旗が相手の軍の拠点にだけ付いていても、自分の軍の拠点には効かない
		local katahou, katahouTsunagari = iga2Shin(false)
		for _, item in katahou do
			item.koritsuNashi = if item.gun == "Tekigun" then true else nil
		end
		expect(narabe(Hoshin.honjinConnected(katahou, katahouTsunagari, "Mikatagun"))).toEqual({ "HayateJin" })
	end
)

test(
	"孤立として扱わないステージの攻略の部隊は、後ろの兵站線を切られても戦力不足で待たずに攻め続ける。開幕の咲耶・狐白（todomaru）の判断は変わらない（#212）",
	function()
		-- 二の砦から味方拠点を攻める敵軍の攻略の部隊（追手と同じ形。兵 100）。味方拠点の守備は 300
		local function semete(kyotenList: { Hoshin.Kyoten }, todomaru: boolean): Hoshin.Butai
			local item = butaiIn(kyotenList, "Koryaku", "Tekigun", "Toride2")
			item.yusen = "MikataKyoten"
			item.todomaru = if todomaru then true else nil
			item.heisu = 100
			return item
		end
		local function sekai(koritsuNashi: boolean, otoshita: { string }): ({ Hoshin.Kyoten }, { Hoshin.Tsunagari })
			local kyotenList, tsunagariList = iga2Shin(koritsuNashi)
			find(kyotenList, "MikataKyoten").shubiHeisu = 300
			for _, id in otoshita do
				setGun(kyotenList, id, "Mikatagun")
			end
			return kyotenList, tsunagariList
		end
		local function handan(koritsuNashi: boolean, otoshita: { string }, todomaru: boolean): Hoshin.Decision
			local kyotenList, tsunagariList = sekai(koritsuNashi, otoshita)
			return Hoshin.decide(semete(kyotenList, todomaru), kyotenList, tsunagariList, {}, PARAMS)
		end
		-- 開始時（敵軍に孤立なし）は、旗の有無で同じ（味方拠点を攻める）
		for _, todomaru in { false, true } do
			local ima = handan(false, {}, todomaru)
			expect(ima.kind).toBe("Kyoten")
			expect(ima.kyoten).toBe("MikataKyoten")
			expect(ima.riyu).toBe("Koryaku")
			expect(handan(true, {}, todomaru)).toEqual(ima)
		end
		-- プレイヤーが一の砦を落とした（二の砦が敵軍の本陣から切れる）。今まで: 孤立した部隊の判断で、守備 300 の味方拠点を
		-- 兵 100 では攻めず、戦力不足で待つ。孤立なし: 孤立していない時と同じく味方拠点を攻める
		local machi = handan(false, { "Toride1" }, false)
		expect(machi.riyu).toBe("Senryoku")
		local semeru = handan(true, { "Toride1" }, false)
		expect(semeru).toEqual(handan(true, {}, false))
		expect(semeru.kyoten).toBe("MikataKyoten")
		expect(semeru.riyu).toBe("Koryaku")
		-- 開幕の咲耶・狐白（yusenTodomaru）は、孤立を判断しないので、一の砦・二の砦を落とされても旗の有無で同じ
		for _, otoshita in { { "Toride1" }, { "Toride1", "Toride2" } } do
			local ima = handan(false, otoshita, true)
			expect(ima.kyoten).toBe("MikataKyoten")
			expect(ima.riyu).toBe("Koryaku")
			expect(handan(true, otoshita, true)).toEqual(ima)
		end
		-- 部隊を失った後（突撃・増援の単騎）の咲耶・狐白も、味方拠点の中にとどまるのは旗の有無で同じ
		local tomaru: Hoshin.TankiHoshin =
			{ hoshin = "Koryaku", tanto = "Toride2", yusen = "MikataKyoten", todomaru = true }
		for _, mode in { "Zoen", "Totsugeki" } do
			local function tanki(koritsuNashi: boolean): Hoshin.Decision
				local list, tsunagari = sekai(koritsuNashi, { "Toride1", "Toride2" })
				local jonin = joninIn(list, "Tekigun", "MikataKyoten")
				return Hoshin.decideTanki(jonin, mode, nil, list, tsunagari, {}, PARAMS, tomaru)
			end
			expect(tanki(true)).toEqual(tanki(false))
			expect(tanki(true).kyoten).toBe("MikataKyoten")
		end
		-- 後方の拠点そのもの（二の砦）を取られた時の撤退は、孤立ではないので今までどおり残る（味方拠点へ向かう途中）
		local kyotenList, tsunagariList = sekai(true, { "Toride2" })
		local tochu = semete(kyotenList, false)
		tochu.atKyoten = false
		tochu.mokutekiKyoten = "MikataKyoten"
		tochu.position = { x = 0, z = 165 }
		expect(Hoshin.decide(tochu, kyotenList, tsunagariList, {}, PARAMS).tettai).toBe(true)
	end
)

test(
	"孤立として扱わないステージの部隊を失った上忍は、兵站線が切れた自分の軍の拠点を、孤立を理由に合流先から外さない（#212）",
	function()
		-- 味方拠点の中の味方軍の上忍。今まで: 味方拠点は孤立していて、本陣へは敵の砦を越えられないので経路なし
		local kyotenList, tsunagariList = iga2Shin(false)
		local jonin = joninIn(kyotenList, "Mikatagun", "MikataKyoten")
		local ima = Hoshin.decideJonin(jonin, kyotenList, tsunagariList, {}, PARAMS)
		expect(ima.kind).toBe("Stay")
		expect(ima.riyu).toBe("KeiroNashi")
		local shindan = Hoshin.keiroShindan(jonin, kyotenList, tsunagariList, {}, PARAMS)
		expect(shindan.kouho.MikataKyoten).toBe("Koritsu")
		-- 孤立なし: 候補を外した理由に孤立が出ない。本陣から歩く道が無い拠点を選ばない決まりは今までどおりなので（兵站だけで
		-- つながる拠点と同じ）、歩いては行かず、その場で待つのは変わらない
		kyotenList, tsunagariList = iga2Shin(true)
		local nashi = Hoshin.decideJonin(jonin, kyotenList, tsunagariList, {}, PARAMS)
		expect(nashi.kind).toBe("Stay")
		shindan = Hoshin.keiroShindan(jonin, kyotenList, tsunagariList, {}, PARAMS)
		expect(shindan.kouho.MikataKyoten).toBe(nil)
		for _, riyu in shindan.kouho do
			expect(riyu == "Koritsu").toBe(false)
		end
	end
)

-- 戦線の攻める先の並び（部隊の sensen。#243 の PM判断 2026-12-03 17:10 の do 1）の確かめに使う地図。
--   Honjin（味方）— A — B — C   自分の戦線（A・B・C）
--   Honjin — X — B              ほかの戦線の拠点 X（本陣からは A より近い）
-- 本陣の印は付けない（孤立と撤退を判断させず、戦線の選び方だけを見る）。gun は開始時（A・B・C・X は敵軍）から替えた所属、
-- toji は味方軍に通れないつながり（閉じた門）
local SENSEN_NARABI = { "A", "B", "C" }

local function sensenChizu(
	gun: { [string]: any }?,
	toji: { [string]: boolean }?
): ({ Hoshin.Kyoten }, { Hoshin.Tsunagari })
	local function gunOf(id: string): any
		local kaeta = if gun then gun[id] else nil
		if kaeta == "Nashi" then
			return nil
		end
		return kaeta or "Tekigun"
	end
	local kyotenList = {
		kyoten("Honjin", "Mikatagun", 0, 0),
		kyoten("A", gunOf("A"), 0, -200),
		kyoten("B", gunOf("B"), 0, -400),
		kyoten("C", gunOf("C"), 0, -600),
		kyoten("X", gunOf("X"), 100, 0),
	}
	local tsunagariList: { Hoshin.Tsunagari } = {}
	for _, pair in { { "Honjin", "A" }, { "A", "B" }, { "B", "C" }, { "Honjin", "X" }, { "X", "B" } } do
		local tojita = toji ~= nil and toji[Haichi.pairKey(pair[1], pair[2])] == true
		table.insert(tsunagariList, {
			kyotenA = pair[1],
			kyotenB = pair[2],
			blocked = if tojita then { Mikatagun = true } else nil,
		})
	end
	return kyotenList, tsunagariList
end

-- 拠点 at の中にとどまっている、並びを持つ味方軍の攻略の部隊（担当の拠点は本陣）
local function sensenButai(at: string, kyotenList: { Hoshin.Kyoten }): Hoshin.Butai
	local item = butai("Koryaku", "Mikatagun", at, "Honjin")
	for _, entry in kyotenList do
		if entry.id == at then
			item.position = { x = entry.x, z = entry.z }
		end
	end
	item.sensen = SENSEN_NARABI
	return item
end

test(
	"戦線の並びのある攻略の部隊は、道のりが一番近い相手の拠点でなく、並びの中でまだ自分の軍の拠点でない最初の拠点を攻める（#243）",
	function()
		local kyotenList, tsunagariList = sensenChizu()
		-- 並びが無ければ今までどおり、道のりが一番近い X へ
		local nashi = butai("Koryaku", "Mikatagun", "Honjin")
		expect(Hoshin.decide(nashi, kyotenList, tsunagariList, {}, PARAMS).kyoten).toBe("X")
		expect(Hoshin.sensenOf(nashi, kyotenList, Hoshin.reach(kyotenList, tsunagariList, "Mikatagun", "Honjin"))).toBe(
			nil
		)
		expect(Hoshin.sensenImaOf(nashi, kyotenList, tsunagariList)).toBe(nil)
		-- 並びがあれば A へ
		local item = sensenButai("Honjin", kyotenList)
		local decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect({ decision.kind, decision.kyoten, decision.next, decision.riyu } :: { any }).toEqual({
			"Kyoten",
			"A",
			"A",
			"Koryaku",
		})
		expect(Hoshin.sensenImaOf(item, kyotenList, tsunagariList)).toEqual({ saki = "A", tadoreru = true })
		-- A の中で攻めている間は、A にとどまる（中にいる相手の拠点からは先へたどれるが、並びの先へ飛ばさない）
		item = sensenButai("A", kyotenList)
		decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect({ decision.kyoten, decision.next, decision.riyu } :: { any }).toEqual({ "A", nil, "Koryaku" })
		-- A を落としたら B、B も落としたら C
		kyotenList, tsunagariList = sensenChizu({ A = "Mikatagun" })
		expect(Hoshin.decide(sensenButai("A", kyotenList), kyotenList, tsunagariList, {}, PARAMS).kyoten).toBe("B")
		kyotenList, tsunagariList = sensenChizu({ A = "Mikatagun", B = "Mikatagun" })
		expect(Hoshin.decide(sensenButai("B", kyotenList), kyotenList, tsunagariList, {}, PARAMS).kyoten).toBe("C")
		-- どちらにも属さない拠点も、まだ自分の軍の拠点でないので攻める先
		kyotenList, tsunagariList = sensenChizu({ A = "Nashi" })
		expect(Hoshin.decide(sensenButai("Honjin", kyotenList), kyotenList, tsunagariList, {}, PARAMS).kyoten).toBe("A")
		-- 攻略でない部隊は並びを見ない
		local boei = sensenButai("Honjin", kyotenList)
		boei.hoshin = "Boei"
		expect(Hoshin.sensenImaOf(boei, kyotenList, tsunagariList)).toBe(nil)
		expect(Hoshin.decide(boei, kyotenList, tsunagariList, {}, PARAMS).riyu).toBe("Shubi")
	end
)

test(
	"戦線の攻める先へたどれない間は、並びの中の、たどれる自分の軍の拠点のうち一番先で待つ。本陣へ戻らず、ほかの戦線の拠点へも向かわない（#243）",
	function()
		-- A を落とした後、A—B の門が閉じている。X（ほかの戦線。たどれる相手の拠点）へは向かわず、A で待つ
		local toji = { [Haichi.pairKey("A", "B")] = true }
		local kyotenList, tsunagariList = sensenChizu({ A = "Mikatagun" }, toji)
		local item = sensenButai("A", kyotenList)
		local decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect({ decision.kind, decision.kyoten, decision.next, decision.riyu } :: { any }).toEqual({
			"Kyoten",
			"A",
			nil,
			"Shubi",
		})
		expect(decision.yusenKaijo).toBe(nil)
		expect(Hoshin.sensenImaOf(item, kyotenList, tsunagariList)).toEqual({
			saki = "B",
			tadoreru = false,
			machi = "A",
		})
		-- 本陣にいれば（再編の後など）、A へ戻って待つ（理由は帰還）
		item = sensenButai("Honjin", kyotenList)
		decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect({ decision.kyoten, decision.next, decision.riyu } :: { any }).toEqual({ "A", "A", "Kikan" })
		-- 門が開けば B へ
		kyotenList, tsunagariList = sensenChizu({ A = "Mikatagun" })
		expect(Hoshin.decide(sensenButai("A", kyotenList), kyotenList, tsunagariList, {}, PARAMS).kyoten).toBe("B")
		-- ほかの戦線の味方が X を落として X—B からたどれるようになっても、攻める先は並びの B のまま（道筋だけが X を通る）
		kyotenList, tsunagariList = sensenChizu({ A = "Mikatagun", X = "Mikatagun" }, toji)
		decision = Hoshin.decide(sensenButai("A", kyotenList), kyotenList, tsunagariList, {}, PARAMS)
		expect({ decision.kyoten, decision.next, decision.riyu } :: { any }).toEqual({ "B", "Honjin", "Koryaku" })
		-- B まで落とした後、B—C が閉じていれば B（一番先）で待つ。A にいれば B へ進んで待つ
		toji = { [Haichi.pairKey("B", "C")] = true }
		kyotenList, tsunagariList = sensenChizu({ A = "Mikatagun", B = "Mikatagun" }, toji)
		decision = Hoshin.decide(sensenButai("B", kyotenList), kyotenList, tsunagariList, {}, PARAMS)
		expect({ decision.kyoten, decision.next, decision.riyu } :: { any }).toEqual({ "B", nil, "Shubi" })
		decision = Hoshin.decide(sensenButai("A", kyotenList), kyotenList, tsunagariList, {}, PARAMS)
		expect({ decision.kyoten, decision.next, decision.riyu } :: { any }).toEqual({ "B", "B", "Kikan" })
		-- 並びを全部落としたら、一番先の C で待つ（X が相手の拠点でも向かわない）
		kyotenList, tsunagariList = sensenChizu({ A = "Mikatagun", B = "Mikatagun", C = "Mikatagun" })
		item = sensenButai("C", kyotenList)
		decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect({ decision.kyoten, decision.next, decision.riyu } :: { any }).toEqual({ "C", nil, "Shubi" })
		expect(Hoshin.sensenImaOf(item, kyotenList, tsunagariList)).toEqual({ tadoreru = false, machi = "C" })
		-- 最初の攻める先へたどれず、並びに自分の軍の拠点も無ければ、今までどおり担当の拠点（本陣）にとどまる
		kyotenList, tsunagariList = sensenChizu(nil, { [Haichi.pairKey("Honjin", "A")] = true })
		item = sensenButai("Honjin", kyotenList)
		decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect({ decision.kyoten, decision.next, decision.riyu } :: { any }).toEqual({ "Honjin", nil, "Shubi" })
		expect(Hoshin.sensenImaOf(item, kyotenList, tsunagariList)).toEqual({ saki = "A", tadoreru = false })
	end
)

test(
	"戦線の手前の拠点を取り返されたら、そこが攻める先になる。たどれなければ、並びの一番先の自分の軍の拠点で待つ（#243）",
	function()
		-- B にいる間に A を取り返された。攻める先は A（並びの中で、自分の軍の拠点でない最初の拠点）で、B から戻って取り返す
		local kyotenList, tsunagariList = sensenChizu({ B = "Mikatagun" })
		local item = sensenButai("B", kyotenList)
		local decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect({ decision.kyoten, decision.next, decision.riyu } :: { any }).toEqual({ "A", "A", "Koryaku" })
		-- A—B が閉じていて A へたどれなければ、B（並びの一番先の自分の軍の拠点）で待つ。X や C へは向かわない
		kyotenList, tsunagariList = sensenChizu({ B = "Mikatagun" }, { [Haichi.pairKey("A", "B")] = true })
		item = sensenButai("B", kyotenList)
		decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect({ decision.kyoten, decision.next, decision.riyu } :: { any }).toEqual({ "B", nil, "Shubi" })
		expect(Hoshin.sensenImaOf(item, kyotenList, tsunagariList)).toEqual({
			saki = "A",
			tadoreru = false,
			machi = "B",
		})
	end
)

test(
	"戦線の並びのある部隊は優先の攻略目標を見ず、外しもしない。孤立の判断は今までどおり先に見る。部隊を失った上忍も同じ並びで動く（#243）",
	function()
		-- yusen が X でも、並びの A を攻める（配置の検査は、yusen を並びの先頭と同じ拠点に限る）
		local kyotenList, tsunagariList = sensenChizu()
		local item = sensenButai("Honjin", kyotenList)
		item.yusen = "X"
		local decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect(decision.kyoten).toBe("A")
		expect(decision.yusenKaijo).toBe(nil)
		-- 本陣のある地図で、B にいる間に A と X を取り返されて孤立したら、戦線の判断より先に再接続の判断になる（今までどおり）
		kyotenList, tsunagariList = sensenChizu({ B = "Mikatagun" })
		kyotenList[1].honjin = true
		item = sensenButai("B", kyotenList)
		decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect({ decision.kyoten, decision.riyu } :: { any }).toEqual({ "A", "Saisetsuzoku" })
		-- 部隊を失った上忍（突撃・増援の攻略）も、率いていた部隊の並びで攻め、たどれなければ同じ拠点で待つ
		kyotenList, tsunagariList = sensenChizu({ A = "Mikatagun" }, { [Haichi.pairKey("A", "B")] = true })
		local jonin: Hoshin.Jonin = {
			id = "J",
			gun = "Mikatagun",
			position = { x = 0, z = -200 },
			kyoten = "A",
			mokutekiKyoten = nil,
			atKyoten = true,
		}
		local hoshin: Hoshin.TankiHoshin = { hoshin = "Koryaku", tanto = "Honjin", sensen = SENSEN_NARABI }
		for _, mode in { "Totsugeki", "Zoen" } do
			local tanki = Hoshin.decideTanki(jonin, mode, nil, kyotenList, tsunagariList, {}, PARAMS, hoshin)
			expect({ tanki.kyoten, tanki.next, tanki.riyu } :: { any }).toEqual({ "A", nil, "Shubi" })
			-- 並びを渡さなければ今までどおり、たどれる一番近い相手の拠点 X へ
			local nashi = Hoshin.decideTanki(jonin, mode, nil, kyotenList, tsunagariList, {}, PARAMS, {
				hoshin = "Koryaku",
				tanto = "Honjin",
			})
			expect(nashi.kyoten).toBe("X")
		end
		kyotenList, tsunagariList = sensenChizu({ A = "Mikatagun" })
		local susumu = Hoshin.decideTanki(jonin, "Totsugeki", nil, kyotenList, tsunagariList, {}, PARAMS, hoshin)
		expect({ susumu.kyoten, susumu.riyu } :: { any }).toEqual({ "B", "Koryaku" })
	end
)

-- #274: 戦線の部隊が、段の目標の将へ向かう
test(
	"戦線の部隊は、戦線の今の拠点の近くに姿を現した段の目標の将へまっすぐ向かい、遠い将・将の無い時は今までどおり（#274）",
	function()
		local kyotenList, tsunagariList = sensenChizu()
		-- 本陣の中にいて、攻める先は A (0, -200)
		local item = sensenButai("Honjin", kyotenList)
		-- 将を渡さなければ今までどおり A へ
		expect(Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS).kyoten).toBe("A")
		-- 本陣の中から A の中心までは 200（> 160）なので、まだ将へ向かわない（戦線の拠点へ道に沿って向かう）
		item.shoMokuhyo = { { id = "Oto", position = { x = 0, z = -110 }, butai = "TekiOto" } }
		expect(Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS).kyoten).toBe("A")
		-- A へ近づいた（A の中心から 100）ら、A から 90 の将へまっすぐ向かう
		item.position = { x = 0, z = -100 }
		local decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect({ decision.kind, decision.butai, decision.riyu } :: { any }).toEqual({ "Butai", "TekiOto", "Koryaku" })
		expect(decision.position).toEqual({ x = 0, z = -110 })
		-- 将が戦線の今の拠点から 160 より遠ければ向かわない
		item.shoMokuhyo = { { id = "Oto", position = { x = 300, z = -200 }, butai = "TekiOto" } }
		expect(Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS).kyoten).toBe("A")
		-- 2 人いれば部隊に近い方。部隊を失った将（butai nil）も向かう
		item.shoMokuhyo = {
			{ id = "Uka", position = { x = 100, z = -250 }, butai = nil },
			{ id = "Oto", position = { x = 0, z = -130 }, butai = "TekiOto" },
		}
		decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect({ decision.kind, decision.butai } :: { any }).toEqual({ "Butai", "TekiOto" })
		item.shoMokuhyo = { { id = "Uka", position = { x = 100, z = -250 }, butai = nil } }
		decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect({ decision.kind, decision.butai } :: { any }).toEqual({ "Butai", nil })
		expect(decision.position).toEqual({ x = 100, z = -250 })
		-- 将が倒れた（渡されなくなった）ら戦線へ戻る
		item.shoMokuhyo = {}
		expect(Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS).kyoten).toBe("A")
	end
)

test(
	"段の目標の将へ向かうのは、戦線の並びのある攻略の部隊だけ（並びの無い部隊・防衛の部隊は今までどおり。#274）",
	function()
		local kyotenList, tsunagariList = sensenChizu()
		local sho = { { id = "Oto", position = { x = 0, z = -110 }, butai = "TekiOto" } }
		-- 並びの無い攻略の部隊（伊賀1・伊賀2 の部隊）
		local nashi = butai("Koryaku", "Mikatagun", "Honjin")
		nashi.position = { x = 0, z = -100 }
		nashi.shoMokuhyo = sho
		expect(Hoshin.decide(nashi, kyotenList, tsunagariList, {}, PARAMS).kind).toBe("Kyoten")
		-- 防衛の部隊
		local boei = sensenButai("Honjin", kyotenList)
		boei.hoshin = "Boei"
		boei.position = { x = 0, z = -100 }
		boei.shoMokuhyo = sho
		expect(Hoshin.decide(boei, kyotenList, tsunagariList, {}, PARAMS).kind).toBe("Kyoten")
		-- 戦線の拠点が無い時（sensen nil）は shoMokuhyoOf も nil
		expect(Hoshin.shoMokuhyoOf(nashi, nil, {}, PARAMS)).toBe(nil)
	end
)

test(
	"段の目標の将へ向かうのは、将の部隊の兵が自分の戦線の部隊の兵の合計より少ない時だけ。部隊を失った将へはいつも向かう（#274）",
	function()
		local kyotenList, tsunagariList = sensenChizu()
		local item = sensenButai("Honjin", kyotenList)
		item.position = { x = 0, z = -100 }
		item.heisu = 30
		item.sensenHei = 50
		local function sho(heisu: number?): { Hoshin.ShoMokuhyo }
			return {
				{
					id = "Uka",
					position = { x = 0, z = -110 },
					butai = if heisu and heisu > 0 then "TekiUka" else nil,
					heisu = heisu,
				},
			}
		end
		-- 将の部隊の兵 53 > 戦線の合計 50: 向かわず、今までどおり戦線の拠点 A へ
		item.shoMokuhyo = sho(53)
		expect(Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS).kyoten).toBe("A")
		-- 同じ数でも向かわない
		item.shoMokuhyo = sho(50)
		expect(Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS).kyoten).toBe("A")
		-- 少なくなれば向かう
		item.shoMokuhyo = sho(49)
		local decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect({ decision.kind, decision.butai } :: { any }).toEqual({ "Butai", "TekiUka" })
		-- 単騎（兵 0）なら、戦線の兵が少なくても向かう
		item.sensenHei = 1
		item.shoMokuhyo = sho(0)
		decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect({ decision.kind, decision.butai } :: { any }).toEqual({ "Butai", nil })
		-- 合計を渡されていなければ自分の部隊の兵数（30）で比べる
		item.sensenHei = nil
		item.shoMokuhyo = sho(30)
		expect(Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS).kyoten).toBe("A")
		item.shoMokuhyo = sho(29)
		expect(Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS).kind).toBe("Butai")
		-- 比（ShoMokuhyoHeiHi）を掛けた数と比べる
		local hi = table.clone(PARAMS)
		hi.ShoMokuhyoHeiHi = 2
		item.shoMokuhyo = sho(55)
		expect(Hoshin.decide(item, kyotenList, tsunagariList, {}, hi).kind).toBe("Butai")
		expect(Hoshin.shoMokuhyoMikataHeiOf(item, hi)).toBe(60)
		-- 多い将と少ない将がいれば、近くても多い将は選ばない
		item.sensenHei = 50
		item.shoMokuhyo = {
			{ id = "Uka", position = { x = 0, z = -110 }, butai = "TekiUka", heisu = 60 },
			{ id = "Oto", position = { x = 40, z = -200 }, butai = "TekiOto", heisu = 10 },
		}
		decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
		expect({ decision.kind, decision.butai } :: { any }).toEqual({ "Butai", "TekiOto" })
	end
)

test("戦線の部隊の兵数の合計は、同じ軍で同じ並びの部隊だけを足す（#274）", function()
	local nishi = { "A", "B" }
	local list: { Hoshin.SensenHei } = {
		{ gun = "Mikatagun", sensen = nishi, heisu = 20 },
		{ gun = "Mikatagun", sensen = { "A", "B" }, heisu = 15 },
		{ gun = "Mikatagun", sensen = { "X", "B" }, heisu = 40 },
		{ gun = "Tekigun", sensen = nishi, heisu = 99 },
		{ gun = "Mikatagun", sensen = nil, heisu = 7 },
		{ gun = "Mikatagun", sensen = nishi, heisu = -3 },
	}
	expect(Hoshin.sensenHeiOf(list, "Mikatagun", nishi)).toBe(35)
	expect(Hoshin.sensenHeiOf(list, "Mikatagun", { "X", "B" })).toBe(40)
	expect(Hoshin.sensenHeiOf(list, "Mikatagun", nil)).toBe(0)
	expect(Hoshin.sensenHeiOf({}, "Mikatagun", nishi)).toBe(0)
end)

test("戦線の攻める先へたどれない間は、待つ拠点の近くの将へ向かう（#274）", function()
	-- A を落とし、B へのつながりが閉じている。待つ拠点は A
	local kyotenList, tsunagariList = sensenChizu(
		{ A = "Mikatagun" },
		{ [Haichi.pairKey("A", "B")] = true, [Haichi.pairKey("X", "B")] = true }
	)
	local item = sensenButai("A", kyotenList)
	expect(Hoshin.sensenImaOf(item, kyotenList, tsunagariList)).toEqual({ saki = "B", tadoreru = false, machi = "A" })
	item.shoMokuhyo = { { id = "Oto", position = { x = 50, z = -150 }, butai = "TekiOto" } }
	local decision = Hoshin.decide(item, kyotenList, tsunagariList, {}, PARAMS)
	expect({ decision.kind, decision.butai } :: { any }).toEqual({ "Butai", "TekiOto" })
end)

test(
	"持ち場で待つ部隊（#367）は、持ち場の場所を渡されている間だけ、方針によらず持ち場にとどまって、近づいた相手だけ迎え撃つ（渡されなければ今までどおり）",
	function()
		-- A（敵軍の本陣）— B（敵軍の拠点。担当）— C（味方軍の本陣）。持ち場は B の中心から北へ 60 の、範囲の外
		local kyotenList: { Hoshin.Kyoten } = {
			{ id = "A", gun = "Tekigun", honjin = true, x = 0, z = 0, taikyuRate = 1, kogeki = false },
			{ id = "B", gun = "Tekigun", honjin = false, x = 0, z = 200, taikyuRate = 1, kogeki = false },
			{ id = "C", gun = "Mikatagun", honjin = true, x = 0, z = 400, taikyuRate = 1, kogeki = false },
		}
		local tsunagari: { Hoshin.Tsunagari } = { { kyotenA = "A", kyotenB = "B" }, { kyotenA = "B", kyotenB = "C" } }
		local mochiba = { x = 0, z = 140 }
		local hani = Config.Hoshin.MochibaGeigeki
		local function butaiOf(hoshin: Haichi.Hoshin, position: Hoshin.Point, machi: boolean): Hoshin.Butai
			return {
				id = "Machi",
				gun = "Tekigun",
				position = position,
				hoshin = hoshin,
				tanto = "B",
				kyoten = "B",
				atKyoten = false,
				mochiba = if machi then mochiba else nil,
			}
		end
		local function teki(x: number, z: number, gun: any?): Hoshin.Teki
			return { id = `Aite{x},{z}`, gun = gun or "Mikatagun", position = { x = x, z = z } }
		end
		-- 渡されていなければ nil（今までどおりの判断: 攻略は相手の拠点へ、防衛は担当の拠点へ戻る）
		expect(Hoshin.mochibaOf(butaiOf("Koryaku", mochiba, false), {})).toBe(nil)
		local semeru = Hoshin.decide(butaiOf("Koryaku", mochiba, false), kyotenList, tsunagari, {})
		expect({ semeru.kind, semeru.kyoten, semeru.riyu } :: { any }).toEqual({ "Kyoten", "C", "Koryaku" })
		local modoru = Hoshin.decide(butaiOf("Boei", mochiba, false), kyotenList, tsunagari, {})
		expect({ modoru.kind, modoru.kyoten } :: { any }).toEqual({ "Kyoten", "B" })
		for _, hoshin in { "Koryaku", "Boei", "Kyuen" } :: { Haichi.Hoshin } do
			-- 持ち場にいれば、その場にとどまる
			local todomaru = Hoshin.decide(butaiOf(hoshin, mochiba, true), kyotenList, tsunagari, {})
			expect({ todomaru.kind, todomaru.kyoten, todomaru.next, todomaru.butai, todomaru.riyu } :: { any }).toEqual(
				{ "Butai", nil, nil, nil, "Shubi" } :: { any }
			)
			expect(todomaru.position).toEqual(mochiba)
			-- 離れていれば、持ち場へまっすぐ戻る
			local kaeru = Hoshin.decide(butaiOf(hoshin, { x = 30, z = 170 }, true), kyotenList, tsunagari, {})
			expect({ kaeru.kind, kaeru.riyu } :: { any }).toEqual({ "Butai", "Shubi" })
			expect(kaeru.position).toEqual(mochiba)
			-- 持ち場から MochibaGeigeki の内（ちょうどを含む）の相手の部隊のうち、持ち場にいちばん近い部隊を迎え撃つ
			local list = { teki(0, 140 + hani), teki(10, 140), teki(0, 140 + hani + 1), teki(0, 141, "Tekigun") }
			local geigeki = Hoshin.decide(butaiOf(hoshin, mochiba, true), kyotenList, tsunagari, list)
			expect({ geigeki.kind, geigeki.butai, geigeki.riyu } :: { any }).toEqual({
				"Butai",
				"Aite10,140",
				"Geigeki",
			})
			expect(geigeki.position).toEqual({ x = 10, z = 140 })
			local hashi = Hoshin.decide(butaiOf(hoshin, mochiba, true), kyotenList, tsunagari, { list[1] })
			expect(hashi.butai).toBe(`Aite0,{140 + hani}`)
			-- 外の相手（担当の拠点の中心にいる相手も。防衛の迎え撃ちの距離の内でも）と、自分の軍の部隊へは出ない
			local soto = Hoshin.decide(
				butaiOf(hoshin, mochiba, true),
				kyotenList,
				tsunagari,
				{ teki(0, 140 + hani + 1), teki(0, 200), teki(0, 141, "Tekigun") }
			)
			expect({ soto.butai, soto.riyu } :: { any }).toEqual({ nil, "Shubi" } :: { any })
			expect(soto.position).toEqual(mochiba)
		end
		-- 担当の拠点を取られても、取り返しに行かない（持ち場にとどまる）
		local torareta = table.clone(kyotenList)
		torareta[2] = table.clone(kyotenList[2])
		torareta[2].gun = "Mikatagun"
		local nokoru = Hoshin.decide(butaiOf("Boei", mochiba, true), torareta, tsunagari, {})
		expect({ nokoru.kind, nokoru.riyu } :: { any }).toEqual({ "Butai", "Shubi" })
		-- 壊しに行く兵器・罠の置物を渡されていても、持ち場が先
		local heiki = butaiOf("Koryaku", mochiba, true)
		heiki.heiki = { x = 0, z = 300 }
		heiki.wana = { x = 50, z = 300 }
		expect((Hoshin.decide(heiki, kyotenList, tsunagari, {})).position).toEqual(mochiba)
		heiki.mochiba = nil
		expect((Hoshin.decide(heiki, kyotenList, tsunagari, {})).position).toEqual(
			Hoshin.okimonoTemaeOf(heiki, { x = 0, z = 300 })
		)
		-- 部隊を失った上忍（単騎）も、持ち場を渡されている間は持ち場にとどまる。渡されなければ今までどおり（突撃は攻める）
		local jonin: Hoshin.Jonin = { id = "Sho", gun = "Tekigun", position = mochiba, kyoten = "B", atKyoten = false }
		local tankiHoshin: Hoshin.TankiHoshin = { hoshin = "Koryaku", tanto = "B", mochiba = mochiba }
		for _, mode in { "Zoen", "Totsugeki" } do
			local machi =
				Hoshin.decideTanki(jonin, mode, nil, kyotenList, tsunagari, { teki(0, 200) }, nil, tankiHoshin)
			expect({ machi.kind, machi.kyoten, machi.butai, machi.riyu } :: { any }).toEqual(
				{ "Butai", "B", nil, "Shubi" } :: { any }
			)
			expect(machi.position).toEqual(mochiba)
			local utsu =
				Hoshin.decideTanki(jonin, mode, nil, kyotenList, tsunagari, { teki(10, 140) }, nil, tankiHoshin)
			expect({ utsu.kind, utsu.kyoten, utsu.butai, utsu.riyu } :: { any }).toEqual({
				"Butai",
				"B",
				"Aite10,140",
				"Geigeki",
			})
			local ugoita = Hoshin.decideTanki(
				jonin,
				mode,
				nil,
				kyotenList,
				tsunagari,
				{},
				nil,
				{ hoshin = "Koryaku", tanto = "B" }
			)
			expect({ ugoita.kind, ugoita.kyoten, ugoita.riyu } :: { any }).toEqual({ "Kyoten", "C", "Koryaku" })
		end
	end
)
