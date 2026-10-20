--!strict
local Config = require("./Config")
local Shuryosen = require("./Shuryosen")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、数え方の値を固定する
local PARAMS: Shuryosen.Params = {
	Kyori = 20,
	TekiKyori = 15,
	IdouSokudo = 2,
	Interval = 0.25,
	SuiiInterval = 1,
}

local function sample(name: string, fields: { [string]: any }): Shuryosen.Sample
	return {
		name = name,
		naka = fields.naka == true,
		shuryoKyori = fields.shuryoKyori,
		tekiKyori = fields.tekiKyori,
		speed = fields.speed or 0,
	}
end

test("首領に当たったプレイヤーの攻撃だけを数え、最初に当たった秒を残す", function()
	local kiroku = Shuryosen.new(100)
	Shuryosen.hit(kiroku, 103.2, 15, true)
	Shuryosen.hit(kiroku, 103.5, 20, false)
	Shuryosen.hit(kiroku, 104, 12.5, true)
	expect(kiroku.hits).toBe(2)
	expect(kiroku.damage).toBe(27.5)
	expect(kiroku.firstHitAt).toBeNear(3.2, 1e-9)
end)

test("体力の推移は区切りごとに最後の値だけを残し、同じ値は重ねない", function()
	local kiroku = Shuryosen.new(0)
	Shuryosen.kenko(kiroku, 0, 1200, 1200, PARAMS)
	Shuryosen.kenko(kiroku, 1.2, 1180, 1200, PARAMS)
	Shuryosen.kenko(kiroku, 1.6, 1150, 1200, PARAMS)
	Shuryosen.kenko(kiroku, 2.1, 1150, 1200, PARAMS)
	Shuryosen.kenko(kiroku, 3.4, 1100, 1200, PARAMS)
	-- 同じ区切りで前の点と同じ値に戻ったら、その区切りの点を消す
	Shuryosen.kenko(kiroku, 3.8, 1150, 1200, PARAMS)
	local described = Shuryosen.describe(kiroku, 4)
	expect(described.shuryo.kenko).toEqual({ { 0, 1200 }, { 1.6, 1150 } })
	expect(described.shuryo.health).toBe(1150)
	expect(described.shuryo.max).toBe(1200)
end)

test(
	"首領と戦う間は、首領から Kyori の内に誰かがいる間で、入った回数と秒を数える",
	function()
		local kiroku = Shuryosen.new(0)
		Shuryosen.sample(kiroku, 0.25, { sample("A", { shuryoKyori = 30 }) }, PARAMS)
		expect(kiroku.shuryosenChu).toBe(false)
		Shuryosen.sample(kiroku, 0.25, { sample("A", { shuryoKyori = 10 }), sample("B", { shuryoKyori = 50 }) }, PARAMS)
		Shuryosen.sample(kiroku, 0.25, { sample("A", { shuryoKyori = 20 }) }, PARAMS)
		Shuryosen.sample(kiroku, 0.25, { sample("A", { shuryoKyori = 25 }) }, PARAMS)
		Shuryosen.sample(kiroku, 0.25, { sample("A", { shuryoKyori = 5 }) }, PARAMS)
		expect(kiroku.shuryosenKaisu).toBe(2)
		expect(kiroku.shuryosenJikan).toBeNear(0.75, 1e-9)
		expect(kiroku.jikan.A.shuryosen).toBeNear(0.75, 1e-9)
		expect(kiroku.jikan.B.shuryosen).toBe(0)
		-- 首領が倒れた後は首領と戦う間に数えない
		Shuryosen.shuryoDefeated(kiroku, 2)
		Shuryosen.sample(kiroku, 0.25, { sample("A", { shuryoKyori = 5 }) }, PARAMS)
		expect(kiroku.shuryosenChu).toBe(false)
		expect(kiroku.shuryosenJikan).toBeNear(0.75, 1e-9)
		expect(kiroku.shuryoDefeatedAt).toBe(2)
	end
)

test(
	"首領と戦う間に倒れた敵軍の下忍だけを巻き添えに数え、本陣の中と部隊ごとにも分ける",
	function()
		local kiroku = Shuryosen.new(0)
		Shuryosen.taoreta(kiroku, "Teki3", true, true)
		Shuryosen.sample(kiroku, 0.25, { sample("A", { shuryoKyori = 8, naka = true }) }, PARAMS)
		Shuryosen.taoreta(kiroku, "Teki3", true, true)
		Shuryosen.taoreta(kiroku, "Teki3", false, false)
		Shuryosen.taoreta(kiroku, nil, true, true)
		Shuryosen.taoreta(kiroku, "ShubiFumaHonjin", true, true)
		expect(kiroku.gekiha).toEqual({
			zentai = 5,
			player = 4,
			honjinNaka = 4,
			makizoe = 4,
			makizoeNaka = 3,
			butai = { Teki3 = 3, ShubiFumaHonjin = 1 },
			makizoeButai = { Teki3 = 2, ShubiFumaHonjin = 1 },
		})
	end
)

test("出撃メンバーの時間を、本陣の中と外、交戦・移動・空待ちに振り分ける", function()
	local kiroku = Shuryosen.new(0)
	Shuryosen.sample(kiroku, 0.5, { sample("A", { naka = false, speed = 20 }) }, PARAMS)
	Shuryosen.sample(kiroku, 0.5, { sample("A", { naka = true, tekiKyori = 10, speed = 5 }) }, PARAMS)
	Shuryosen.sample(kiroku, 0.25, { sample("A", { naka = true, tekiKyori = 40, speed = 1 }) }, PARAMS)
	Shuryosen.sample(kiroku, 0.25, { sample("A", { naka = true, speed = 2 }) }, PARAMS)
	expect(kiroku.jikan.A).toEqual({ naka = 1, soto = 0.5, sento = 0.5, idou = 0.5, karamachi = 0.5, shuryosen = 0 })
	expect(Shuryosen.jotaiOf(15, 0, PARAMS)).toBe("Sento")
	expect(Shuryosen.jotaiOf(15.1, 2.1, PARAMS)).toBe("Idou")
	expect(Shuryosen.jotaiOf(nil, 2, PARAMS)).toBe("Karamachi")
end)

test(
	"決着の理由と、そのときの首領の体力と本陣の耐久を残し、決着の後は数えない",
	function()
		local kiroku = Shuryosen.new(10)
		Shuryosen.kenko(kiroku, 10, 1200, 1200, PARAMS)
		Shuryosen.taikyu(kiroku, 10, 50, PARAMS)
		Shuryosen.hit(kiroku, 12, 30, true)
		Shuryosen.kenko(kiroku, 12, 1170, 1200, PARAMS)
		Shuryosen.taikyu(kiroku, 31.5, 0, PARAMS)
		Shuryosen.seiatsu(kiroku, 31.5)
		Shuryosen.kessanOf(kiroku, 31.5, true, "TekigunHonjinSeiatsu")
		Shuryosen.hit(kiroku, 32, 30, true)
		Shuryosen.taoreta(kiroku, "Teki3", true, true)
		Shuryosen.taikyu(kiroku, 32, 25, PARAMS)
		Shuryosen.sample(kiroku, 0.25, { sample("A", { naka = true }) }, PARAMS)
		local described = Shuryosen.describe(kiroku, 50)
		expect(described.elapsed).toBe(21.5)
		expect(described.kessan).toEqual({
			at = 21.5,
			victory = true,
			reason = "TekigunHonjinSeiatsu",
			shuryoHealth = 1170,
			taikyu = 0,
		})
		expect(described.shuryo.hits).toBe(1)
		expect(described.honjin).toEqual({ taikyu = 0, seiatsuAt = 21.5, suii = { { 0, 50 }, { 21.5, 0 } } })
		expect(described.gekiha.zentai).toBe(0)
		expect(described.jikan).toEqual({})
	end
)

test("記録の距離と間隔は正の値で、位置を調べる間隔は推移の区切りより短い", function()
	local params = Config.Shuryosen
	expect(params.Kyori > 0 and params.TekiKyori > 0 and params.IdouSokudo > 0).toBe(true)
	expect(params.Interval > 0 and params.Interval < params.SuiiInterval).toBe(true)
end)
