--!strict
local HikeiHandan = require("./HikeiHandan")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、間隔と割合と半径を固定する
local PARAMS: HikeiHandan.Params = {
	HikeiHandan = {
		Interval = 1,
		UseInterval = 30,
		RetryInterval = 10,
		ShuryoHealthRate = 0.5,
		BakuhawanaRadius = 100,
		FukuheiDistance = 100,
		DaikakeiAite = 3,
	},
	Daikatsu = { Radius = 40, Attack = 0.7, Defense = 0.7, Shiki = 15 },
	Chohatsu = { Radius = 100 },
}

local function player(id: string, x: number, z: number, kyoka: boolean?): HikeiHandan.Unit
	return {
		kind = "Player",
		id = id,
		gun = "Mikatagun",
		x = x,
		z = z,
		kyoka = kyoka == true,
		shuryo = false,
		lured = false,
	}
end

local function jonin(
	id: string,
	gun: "Mikatagun" | "Tekigun",
	x: number,
	z: number,
	options: { shuryo: boolean?, lured: boolean?, kyoka: boolean? }?
): HikeiHandan.Unit
	local o = options or {}
	return {
		kind = "Jonin",
		id = id,
		gun = gun,
		x = x,
		z = z,
		kyoka = o.kyoka == true,
		shuryo = o.shuryo == true,
		lured = o.lured == true,
	}
end

local function butai(
	id: string,
	gun: "Mikatagun" | "Tekigun",
	x: number,
	z: number,
	options: { heisu: number?, fukuhei: boolean? }?
): HikeiHandan.Butai
	local o = options or {}
	return { id = id, gun = gun, x = x, z = z, heisu = o.heisu or 30, fukuhei = o.fukuhei == true }
end

-- 判断する上忍か首領が範囲の中にいる拠点。中心は (x, z)、既定は敵軍の拠点で、自分の軍の伏兵部隊は潜んでいない
local function kyoten(
	x: number,
	z: number,
	options: { gun: ("Mikatagun" | "Tekigun")?, fukuhei: boolean? }?
): HikeiHandan.Kyoten
	local o = options or {}
	return { id = "Chuo", gun = o.gun or "Tekigun", x = x, z = z, fukuhei = o.fukuhei == true }
end

type Changes = {
	id: string?,
	gun: ("Mikatagun" | "Tekigun")?,
	shuryo: boolean?,
	health: number?,
	maxHealth: number?,
	kosen: boolean?,
	kishinka: boolean?,
	hikei: { string }?,
	units: { HikeiHandan.Unit }?,
	butai: { HikeiHandan.Butai }?,
	kyoten: HikeiHandan.Kyoten?,
	rakuseki: HikeiHandan.RakusekiChiten?,
	daikakei: HikeiHandan.DaikakeiChiiki?,
	fukuheiFuka: boolean?,
}

-- (0, 0) にいる敵軍の上忍の様子。changes の項目だけ書き換える
local function situation(changes: Changes?): HikeiHandan.Situation
	local c = changes or {}
	return {
		id = c.id or "ShikenJonin1",
		gun = c.gun or "Tekigun",
		shuryo = c.shuryo == true,
		x = 0,
		z = 0,
		health = c.health or 600,
		maxHealth = c.maxHealth or 600,
		kosen = c.kosen == true,
		kishinka = c.kishinka == true,
		hikei = c.hikei or { "Kishinka", "Daikatsu", "Chohatsu" },
		units = c.units or {},
		butai = c.butai or {},
		kyoten = c.kyoten,
		rakuseki = c.rakuseki,
		daikakei = c.daikakei,
		fukuheiFuka = c.fukuheiFuka,
	}
end

test("条件がそろわなければ、どの秘計も使わない", function()
	expect(HikeiHandan.decide(situation(), PARAMS)).toBe(nil)
	local far = { player("1", 0, 50, true), jonin("ShikenJonin3", "Mikatagun", 0, 120) }
	expect(HikeiHandan.decide(situation({ units = far }), PARAMS)).toBe(nil)
end)

test("鬼神化は、率いる部隊が交戦中なら使う", function()
	expect(HikeiHandan.decide(situation({ kosen = true }), PARAMS)).toBe("Kishinka")
end)

test(
	"大喝は、半径の中に強化の秘計の効果中の相手がいれば使う（縁ちょうども入れる）",
	function()
		expect(HikeiHandan.decide(situation({ units = { player("1", 0, 40, true) } }), PARAMS)).toBe("Daikatsu")
		expect(HikeiHandan.decide(situation({ units = { player("1", 24, -32, true) } }), PARAMS)).toBe("Daikatsu")
		expect(HikeiHandan.decide(situation({ units = { player("1", 0, 40.5, true) } }), PARAMS)).toBe(nil)
		local kyokaJonin = jonin("ShikenJonin3", "Mikatagun", 30, 0, { kyoka = true })
		expect(HikeiHandan.decide(situation({ units = { kyokaJonin } }), PARAMS)).toBe("Daikatsu")
	end
)

test(
	"伏兵は、自分の軍の拠点の中にいて、拠点の中心から距離の上限の中に相手の部隊かプレイヤーが来たら使う（縁ちょうども入れる）",
	function()
		local function decideWith(butaiList: { HikeiHandan.Butai }, units: { HikeiHandan.Unit }): string?
			local s = situation({ hikei = { "Fukuhei" }, kyoten = kyoten(0, 0), butai = butaiList, units = units })
			return HikeiHandan.decide(s, PARAMS)
		end
		expect(decideWith({ butai("Mikata1", "Mikatagun", 0, 100) }, {})).toBe("Fukuhei")
		expect(decideWith({ butai("Mikata1", "Mikatagun", 60, -80) }, {})).toBe("Fukuhei")
		expect(decideWith({ butai("Mikata1", "Mikatagun", 0, 100.5) }, {})).toBe(nil)
		expect(decideWith({}, { player("1", -100, 0) })).toBe("Fukuhei")
		expect(decideWith({}, { player("1", -100.5, 0) })).toBe(nil)
		expect(decideWith({}, {})).toBe(nil)
	end
)

test("落石は、一番近い落石地点の区間が相手の軍の兵站線に入っていれば使う", function()
	local chiten: HikeiHandan.RakusekiChiten = { id = "R2", heitansen = "Mikatagun", active = false }
	expect(HikeiHandan.decide(situation({ hikei = { "Rakuseki" }, rakuseki = chiten }), PARAMS)).toBe("Rakuseki")
end)

test(
	"大火計は、一番近い大火計地域の中の相手が数の下限以上なら使う。プレイヤー・上忍・首領・部隊を1つずつ数える",
	function()
		local function decideWith(units: { HikeiHandan.Unit }, butaiList: { HikeiHandan.Butai }): string?
			local chiiki: HikeiHandan.DaikakeiChiiki = { id = "D1", units = units, butai = butaiList }
			return HikeiHandan.decide(situation({ hikei = { "Daikakei" }, daikakei = chiiki }), PARAMS)
		end
		local jonin3 = jonin("ShikenJonin3", "Mikatagun", 0, 50)
		local mikata1 = butai("Mikata1", "Mikatagun", 0, 50)
		-- 上忍が率いる部隊とプレイヤーで3つ
		expect(decideWith({ player("1", 5, 50), jonin3 }, { mikata1 })).toBe("Daikakei")
		-- 上忍が率いる部隊だけなら2つ
		expect(decideWith({ jonin3 }, { mikata1 })).toBe(nil)
		-- プレイヤー2人と首領で3つ
		local hayate = jonin("Hayate", "Mikatagun", 0, 60, { shuryo = true })
		expect(decideWith({ player("1", 5, 50), player("2", -5, 50), hayate }, {})).toBe("Daikakei")
		-- 部隊3つ
		local butaiList = { mikata1, butai("Mikata2", "Mikatagun", 10, 50), butai("Tsuika1", "Mikatagun", -10, 50) }
		expect(decideWith({}, butaiList)).toBe("Daikakei")
	end
)

test("条件のそろった秘計が2枚以上あれば、枚の順で先の秘計を使う", function()
	local units = { jonin("ShikenJonin3", "Mikatagun", 20, 0) }
	local first = situation({ kosen = true, hikei = { "Kishinka", "Chohatsu" }, units = units })
	expect(HikeiHandan.decide(first, PARAMS)).toBe("Kishinka")
	local reversed = situation({ kosen = true, hikei = { "Chohatsu", "Kishinka" }, units = units })
	expect(HikeiHandan.decide(reversed, PARAMS)).toBe("Chohatsu")
end)

test("上忍と首領ごとに、判断の周期に1回だけ判断する", function()
	local state = HikeiHandan.newState()
	expect(HikeiHandan.isDue(state, "ShikenJonin1", 0, PARAMS)).toBe(true)
	expect(HikeiHandan.isDue(state, "ShikenJonin1", 0.25, PARAMS)).toBe(false)
	expect(HikeiHandan.isDue(state, "ShikenJonin1", 0.75, PARAMS)).toBe(false)
	expect(HikeiHandan.isDue(state, "ShikenJonin2", 0.75, PARAMS)).toBe(true)
	expect(HikeiHandan.isDue(state, "ShikenJonin1", 1, PARAMS)).toBe(true)
	expect(HikeiHandan.isDue(state, "ShikenJonin1", 1.25, PARAMS)).toBe(false)
	expect(HikeiHandan.isDue(state, "ShikenJonin2", 1.5, PARAMS)).toBe(false)
	expect(HikeiHandan.isDue(state, "ShikenJonin2", 1.75, PARAMS)).toBe(true)
end)

test("敵軍のだれかが使ったら、使用間隔の間は敵軍のだれも判断しない", function()
	local state = HikeiHandan.newState()
	expect(HikeiHandan.waitOf(state, 0, PARAMS)).toBe(0)
	HikeiHandan.recordUse(state, 10)
	expect(HikeiHandan.waitOf(state, 10, PARAMS)).toBe(30)
	expect(HikeiHandan.isDue(state, "ShikenJonin1", 10, PARAMS)).toBe(false)
	expect(HikeiHandan.isDue(state, "ShikenJonin2", 25, PARAMS)).toBe(false)
	expect(HikeiHandan.waitOf(state, 39.5, PARAMS)).toBe(0.5)
	expect(HikeiHandan.isDue(state, "ShikenShuryo", 39.5, PARAMS)).toBe(false)
	expect(HikeiHandan.waitOf(state, 40, PARAMS)).toBe(0)
	expect(HikeiHandan.isDue(state, "ShikenJonin1", 40, PARAMS)).toBe(true)
	expect(HikeiHandan.isDue(state, "ShikenJonin2", 40, PARAMS)).toBe(true)
end)

test(
	"発動できなかった秘計は、試し直しの間だけ選ばず、ほかの秘計とほかの上忍は変わらない",
	function()
		local state = HikeiHandan.newState()
		local mochikomi = { "Kishinka", "Chohatsu" }
		HikeiHandan.recordFailure(state, "ShikenJonin1", "Kishinka", 5)
		expect(HikeiHandan.retryWaitOf(state, "ShikenJonin1", "Kishinka", 5, PARAMS)).toBe(10)
		expect(HikeiHandan.retryWaitOf(state, "ShikenJonin1", "Chohatsu", 5, PARAMS)).toBe(0)
		expect(HikeiHandan.usableOf(state, "ShikenJonin1", mochikomi, {}, 5, PARAMS)).toEqual({ "Chohatsu" })
		expect(HikeiHandan.usableOf(state, "ShikenJonin1", mochikomi, {}, 14.75, PARAMS)).toEqual({ "Chohatsu" })
		expect(HikeiHandan.usableOf(state, "ShikenJonin1", mochikomi, {}, 15, PARAMS)).toEqual(mochikomi)
		expect(HikeiHandan.usableOf(state, "ShikenJonin2", mochikomi, {}, 5, PARAMS)).toEqual(mochikomi)
		-- もう一度発動できなければ、その時刻から試し直しを待つ
		HikeiHandan.recordFailure(state, "ShikenJonin1", "Kishinka", 15)
		expect(HikeiHandan.usableOf(state, "ShikenJonin1", mochikomi, {}, 20, PARAMS)).toEqual({ "Chohatsu" })
	end
)
