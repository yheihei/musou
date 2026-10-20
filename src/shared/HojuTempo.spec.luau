--!strict
local HojuTempo = require("./HojuTempo")
local Kyoten = require("./Kyoten")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、比べる設定と数え方の値を固定する
local PARAMS: HojuTempo.Params = {
	Kogeki = { Enabled = false, Interval = 3, Heisu = 6 },
	Mushubi = { Enabled = false, Gensho = 3 },
	Kyori = 20,
	IdouSokudo = 2,
	Interval = 0.25,
	SettekiLimit = 30,
	ListMax = 3,
}

local KYOTEN_PARAMS: Kyoten.Params = {
	Taikyu = { Kyoten = 30, Honjin = 50 },
	SeiatsuRate = 0.5,
	GeninGekiha = 1,
	Shubi = { Kyoten = 30, Honjin = 40 },
	HojuInterval = 10,
	HojuHeisu = 2,
	MushubiGensho = 1,
	TickInterval = 0.5,
	ShiboIchi = true,
}

local function settei(fields: { [string]: any }): HojuTempo.Settei
	return {
		kogeki = fields.kogeki == true,
		interval = fields.interval or 3,
		heisu = fields.heisu or 6,
		kasoku = fields.kasoku == true,
		gensho = fields.gensho or 3,
	}
end

local function bamen(id: string, fields: { [string]: any }?): HojuTempo.Bamen
	local f = fields or {}
	return {
		kyoten = id,
		honjin = f.honjin == true,
		koritsu = f.koritsu == true,
		yobihei = f.yobihei,
		shubiHeisu = f.shubiHeisu or 0,
		shubiKotai = f.shubiKotai or 0,
		mikata = f.mikata == true,
	}
end

local function sample(name: string, fields: { [string]: any }): HojuTempo.Sample
	return {
		name = name,
		alive = fields.alive ~= false,
		kinrin = fields.kinrin or 0,
		jonin = fields.jonin == true,
		speed = fields.speed or 0,
		bamen = fields.bamen,
	}
end

local function hojuSpec(fields: { [string]: any }): HojuTempo.HojuSpec
	return {
		kyoten = fields.kyoten or "Chuo",
		gun = fields.gun or "Tekigun",
		honjin = fields.honjin == true,
		butai = fields.butai or "ShubiChuo",
		kind = fields.kind or "A",
		want = fields.want or 2,
		amount = if fields.amount == nil then 2 else fields.amount,
		created = fields.created == true,
		kogeki = fields.kogeki or 0,
		shubiMae = fields.shubiMae or 0,
		butaiMae = fields.butaiMae or 0,
		kotaiMae = fields.kotaiMae or 0,
		yobihei = fields.yobihei,
		mikata = fields.mikata == true,
	}
end

test("既定の設定は HojuTempo 節の値で、B も C も切", function()
	expect(HojuTempo.defaultSettei(PARAMS)).toEqual({
		kogeki = false,
		interval = 3,
		heisu = 6,
		kasoku = false,
		gensho = 3,
	})
end)

test(
	"B を使う設定で攻める側がいる拠点だけ、B の間隔と兵数で補充し、ほかは A のまま",
	function()
		local on = settei({ kogeki = true, interval = 3, heisu = 6 })
		expect({ HojuTempo.hojuOf(true, on, KYOTEN_PARAMS) }).toEqual({ 3, 6, "B" })
		expect({ HojuTempo.hojuOf(false, on, KYOTEN_PARAMS) }).toEqual({ 10, 2, "A" })
		expect({ HojuTempo.hojuOf(true, settei({}), KYOTEN_PARAMS) }).toEqual({ 10, 2, "A" })
		expect({ HojuTempo.hojuOf(true, nil, KYOTEN_PARAMS) }).toEqual({ 10, 2, "A" })
	end
)

test(
	"補充の間隔の数え方は A だけなら今までと同じで、B に替わった直後は続けて補充しない",
	function()
		-- A: 0.5 秒ずつ進めて 10 秒で補充し、余りを持ち越す（サーバーが止まった分も、次の間隔で追いつく）
		local due, elapsed = HojuTempo.stepHoju(9.5, 0.5, 10, false)
		expect({ due, elapsed }).toEqual({ true, 0 })
		due, elapsed = HojuTempo.stepHoju(0, 25, 10, false)
		expect({ due, elapsed }).toEqual({ true, 15 })
		due, elapsed = HojuTempo.stepHoju(15, 0.5, 10, false)
		expect({ due, elapsed }).toEqual({ true, 5.5 })
		-- A で 7 秒数えた後に攻められて B（3 秒）に替わったら、すぐ1回だけ補充し、そこから 3 秒ごと
		due, elapsed = HojuTempo.stepHoju(7, 0.5, 3, true)
		expect({ due, elapsed }).toEqual({ true, 0 })
		due, elapsed = HojuTempo.stepHoju(elapsed, 0.5, 3, false)
		expect({ due, elapsed }).toEqual({ false, 0.5 })
		-- B から A に戻ったら、B で数えた分から A の間隔まで数える
		due, elapsed = HojuTempo.stepHoju(2, 0.5, 10, true)
		expect({ due, elapsed }).toEqual({ false, 2.5 })
	end
)

test("B でも1回に足す兵数は守備の上限を超えない（Kyoten.hojuHeisu に上限を渡す）", function()
	local interval, heisu = HojuTempo.hojuOf(true, settei({ kogeki = true }), KYOTEN_PARAMS)
	expect(interval).toBe(3)
	expect(Kyoten.hojuHeisu(0, false, KYOTEN_PARAMS, heisu)).toBe(6)
	expect(Kyoten.hojuHeisu(27, false, KYOTEN_PARAMS, heisu)).toBe(3)
	expect(Kyoten.hojuHeisu(36, true, KYOTEN_PARAMS, heisu)).toBe(4)
	expect(Kyoten.hojuHeisu(40, true, KYOTEN_PARAMS, heisu)).toBe(0)
end)

test(
	"C は守備のいない減りが起きる間のうち、上忍・首領が範囲にいないときだけ毎秒の減りを C の値にする",
	function()
		local on = settei({ kasoku = true, gensho = 3 })
		-- 守備の兵数 0・攻める側あり・上忍なし → C
		expect({ HojuTempo.mushubiDamage(0, 1, 0, 0.5, on, KYOTEN_PARAMS) }).toEqual({ 1.5, true })
		-- 上忍か首領が残る間は A（毎秒 1）。首領の撃破を必須にしない
		expect({ HojuTempo.mushubiDamage(0, 1, 1, 0.5, on, KYOTEN_PARAMS) }).toEqual({ 0.5, false })
		-- データの守備が残る（見える敵が 0 でも）か、攻める側がいなければ減らない
		expect({ HojuTempo.mushubiDamage(1, 1, 0, 0.5, on, KYOTEN_PARAMS) }).toEqual({ 0, false })
		expect({ HojuTempo.mushubiDamage(0, 0, 0, 0.5, on, KYOTEN_PARAMS) }).toEqual({ 0, false })
		-- C を使わない設定は A のまま
		expect({ HojuTempo.mushubiDamage(0, 2, 0, 0.5, settei({}), KYOTEN_PARAMS) }).toEqual({ 0.5, false })
		expect({ HojuTempo.mushubiDamage(0, 2, 0, 0.5, nil, KYOTEN_PARAMS) }).toEqual({ 0.5, false })
	end
)

test("C でも耐久は間隔ごとに少しずつ減り、一度に 0 にならない", function()
	local kyoten = Kyoten.new("Chuo", false, "Tekigun", KYOTEN_PARAMS)
	kyoten.taikyu = 6
	local on = settei({ kasoku = true, gensho = 3 })
	local ticks = 0
	local captured = false
	while not captured and ticks < 100 do
		ticks += 1
		local amount = HojuTempo.mushubiDamage(0, 1, 0, 0.5, on, KYOTEN_PARAMS)
		captured = Kyoten.damage(kyoten, amount, KYOTEN_PARAMS)
	end
	-- 6 を毎秒 3 で減らすと、0.5 秒の間隔 4 回（2 秒）かかる
	expect(ticks).toBe(4)
	expect(kyoten.gun).toBe("Mikatagun")
end)

test(
	"場面は、拠点の外・通常拠点か本陣・孤立・予備兵・守備の個体・共闘の軸で分ける",
	function()
		expect(HojuTempo.bamenKeyOf(nil)).toEqual({ kyoten = "Soto" })
		expect(HojuTempo.bamenKeyOf(bamen("Chuo", { shubiHeisu = 5, shubiKotai = 2 }))).toEqual({
			kyoten = "Kyoten",
			heitan = "Renketsu",
			yobihei = "Mugen",
			kotai = "Shutsugen",
			kyoto = "Tandoku",
		})
		expect(
			HojuTempo.bamenKeyOf(
				bamen("Honjin", { honjin = true, koritsu = true, yobihei = 0, shubiHeisu = 3, mikata = true })
			)
		).toEqual({
			kyoten = "Honjin",
			heitan = "Koritsu",
			yobihei = "Tsukita",
			kotai = "Machi",
			kyoto = "Kyoto",
		})
		expect(HojuTempo.bamenKeyOf(bamen("Chuo", { yobihei = 12 })).yobihei).toBe("Ari")
		expect(HojuTempo.bamenKeyOf(bamen("Chuo", {})).kotai).toBe("Nashi")
	end
)

test("時間は攻撃できる下忍・上忍と首領・移動・手待ちの順に振り分ける", function()
	expect(HojuTempo.jotaiOf(2, true, 10, PARAMS)).toBe("Sento")
	expect(HojuTempo.jotaiOf(0, true, 10, PARAMS)).toBe("Jonin")
	expect(HojuTempo.jotaiOf(0, false, 3, PARAMS)).toBe("Idou")
	expect(HojuTempo.jotaiOf(0, false, 2, PARAMS)).toBe("Machi")
end)

test(
	"下忍待ちは、近くの最後の下忍が倒れてから、次の下忍が近くに来るまで。首領が近いだけの間も待ちに数える",
	function()
		local kiroku = HojuTempo.new(100)
		local chuo = bamen("Chuo", { shubiHeisu = 4 })
		HojuTempo.sample(kiroku, 100.25, 0.25, { sample("A", { kinrin = 1, bamen = chuo }) }, nil, PARAMS)
		HojuTempo.taoreta(kiroku, 101, "A", chuo, { { name = "A", kinrin = 0, bamen = chuo } }, PARAMS)
		expect(kiroku.members.A.machi ~= nil).toBe(true)
		-- 首領が近い・止まっている間も待ちを続ける
		HojuTempo.sample(kiroku, 102, 0.25, { sample("A", { jonin = true, bamen = chuo }) }, nil, PARAMS)
		HojuTempo.sample(kiroku, 103, 0.25, { sample("A", { bamen = chuo }) }, nil, PARAMS)
		expect(kiroku.members.A.machi ~= nil).toBe(true)
		HojuTempo.sample(kiroku, 104.5, 0.25, { sample("A", { kinrin = 2, bamen = chuo }) }, nil, PARAMS)
		expect(kiroku.members.A.machi).toBe(nil)
		local described = HojuTempo.describe(kiroku, 105)
		expect(described.players.A.machi.setteki).toEqual({ kaisu = 1, max = 3.5, heikin = 3.5 })
		expect(described.players.A.machi.bamen.kyoten.Kyoten.Setteki).toEqual({ kaisu = 1, max = 3.5, heikin = 3.5 })
		expect(described.players.A.machi.bamen.kotai.Machi.Setteki.kaisu).toBe(1)
		expect(described.machi.list[1].owari).toBe("Setteki")
		expect(described.machi.list[1].kyoten).toBe("Chuo")
	end
)

test(
	"ほかに攻撃できる下忍が残る撃破では待ちを始めず、まとめて倒れた下忍は1つの待ちにする",
	function()
		local kiroku = HojuTempo.new(0)
		HojuTempo.taoreta(kiroku, 1, "A", nil, { { name = "A", kinrin = 2 } }, PARAMS)
		expect(kiroku.members.A.machi).toBe(nil)
		-- 同じ攻撃で2体が倒れた（RENZOKU の内）
		HojuTempo.taoreta(kiroku, 2, "A", nil, { { name = "A", kinrin = 0 } }, PARAMS)
		HojuTempo.taoreta(kiroku, 2.02, "A", nil, { { name = "A", kinrin = 0 } }, PARAMS)
		expect(kiroku.machiKaisu).toBe(0)
		expect((kiroku.members.A.machi :: HojuTempo.Machi).at).toBe(2)
		-- 調べる間隔の間に来て倒れた下忍は、攻撃できる下忍だった（待ちを終えて、次の待ちを始める）
		HojuTempo.taoreta(kiroku, 4, "A", nil, { { name = "A", kinrin = 0 } }, PARAMS)
		expect(kiroku.machiKaisu).toBe(1)
		expect(kiroku.machiList[1].byosu).toBe(2)
		expect((kiroku.members.A.machi :: HojuTempo.Machi).at).toBe(4)
		expect(kiroku.members.A.gekiha).toBe(4)
	end
)

test(
	"待ちを始めた拠点の制圧・範囲から出た・倒れた・決着で待ちを終え、終えた理由ごとに数える",
	function()
		local kiroku = HojuTempo.new(0)
		local chuo = bamen("Chuo", {})
		local higashi = bamen("Higashi", {})
		HojuTempo.taoreta(kiroku, 1, "A", chuo, { { name = "A", kinrin = 0, bamen = chuo } }, PARAMS)
		HojuTempo.taoreta(kiroku, 1, "B", higashi, { { name = "B", kinrin = 0, bamen = higashi } }, PARAMS)
		HojuTempo.taoreta(kiroku, 1, "C", nil, { { name = "C", kinrin = 0 } }, PARAMS)
		HojuTempo.taoreta(kiroku, 1, "D", nil, { { name = "D", kinrin = 0 } }, PARAMS)
		-- B は待ちを始めた拠点の範囲から出た。C は倒れた
		HojuTempo.sample(kiroku, 2, 1, {
			sample("A", { bamen = chuo }),
			sample("B", {}),
			sample("C", { alive = false }),
			sample("D", {}),
		}, nil, PARAMS)
		-- A は待ちを始めた拠点が制圧された（耐久が減るだけの間は待ちを続けた）
		HojuTempo.seiatsu(kiroku, 5, "Chuo", false, "Mikatagun", { Kotai = 25, Mushubi = 5 }, nil, PARAMS)
		HojuTempo.kessan(kiroku, 7, PARAMS)
		local players = HojuTempo.describe(kiroku, 8).players
		expect(players.A.machi.owari).toEqual({ Seiatsu = { kaisu = 1, max = 4, heikin = 4 } })
		expect(players.B.machi.owari).toEqual({ Taishutsu = { kaisu = 1, max = 1, heikin = 1 } })
		expect(players.C.machi.owari).toEqual({ Taoreta = { kaisu = 1, max = 1, heikin = 1 } })
		expect(players.D.machi.owari).toEqual({ Kessan = { kaisu = 1, max = 6, heikin = 6 } })
		-- 次の下忍へ攻撃できるようになった待ちは無い
		expect(players.A.machi.setteki).toEqual({ kaisu = 0 })
		expect(players.D.machi.bamen.kyoten.Soto.Kessan.kaisu).toBe(1)
	end
)

test("場面ごとの集計は、始めたときの分類と終えた理由で分ける", function()
	local kiroku = HojuTempo.new(0)
	local honjin = bamen("Honjin", { honjin = true, yobihei = 0 })
	local chuo = bamen("Chuo", { yobihei = 20, shubiHeisu = 6, shubiKotai = 2, mikata = true })
	HojuTempo.taoreta(kiroku, 1, "A", honjin, { { name = "A", kinrin = 0, bamen = honjin } }, PARAMS)
	HojuTempo.sample(kiroku, 2, 1, { sample("A", { kinrin = 1, bamen = honjin }) }, nil, PARAMS)
	HojuTempo.taoreta(kiroku, 3, "A", chuo, { { name = "A", kinrin = 0, bamen = chuo } }, PARAMS)
	HojuTempo.sample(kiroku, 6, 1, { sample("A", { kinrin = 1, bamen = chuo }) }, nil, PARAMS)
	local bamenSummary = HojuTempo.describe(kiroku, 6).players.A.machi.bamen
	expect(bamenSummary.kyoten.Honjin.Setteki).toEqual({ kaisu = 1, max = 1, heikin = 1 })
	expect(bamenSummary.kyoten.Kyoten.Setteki).toEqual({ kaisu = 1, max = 3, heikin = 3 })
	expect(bamenSummary.yobihei.Tsukita.Setteki.max).toBe(1)
	expect(bamenSummary.yobihei.Ari.Setteki.max).toBe(3)
	expect(bamenSummary.kotai.Nashi.Setteki.kaisu).toBe(1)
	expect(bamenSummary.kotai.Shutsugen.Setteki.kaisu).toBe(1)
	expect(bamenSummary.kyoto.Kyoto.Setteki.kaisu).toBe(1)
	expect(bamenSummary.kyoto.Tandoku.Setteki.kaisu).toBe(1)
	expect(bamenSummary.heitan.Renketsu.Setteki.kaisu).toBe(2)
end)

test(
	"時間と近くの敵の数を振り分け、拠点の中にいた時間を入ってから制圧までの記録に移す",
	function()
		local kiroku = HojuTempo.new(0)
		local chuo = bamen("Chuo", {})
		HojuTempo.sample(kiroku, 1, 1, { sample("A", { kinrin = 0, speed = 10 }) }, nil, PARAMS)
		HojuTempo.sample(kiroku, 2, 1, { sample("A", { kinrin = 4, bamen = chuo }) }, nil, PARAMS)
		HojuTempo.sample(kiroku, 3, 1, { sample("A", { kinrin = 2, bamen = chuo }) }, nil, PARAMS)
		HojuTempo.taoreta(kiroku, 3.5, "A", chuo, { { name = "A", kinrin = 1, bamen = chuo } }, PARAMS)
		HojuTempo.sample(kiroku, 4, 1, { sample("A", { jonin = true, bamen = chuo }) }, nil, PARAMS)
		HojuTempo.sample(kiroku, 5, 1, { sample("A", { bamen = chuo }) }, nil, PARAMS)
		HojuTempo.sample(kiroku, 6, 1, { sample("A", { alive = false, bamen = chuo }) }, nil, PARAMS)
		HojuTempo.seiatsu(kiroku, 6, "Chuo", false, "Mikatagun", { Kotai = 28, Mushubi = 2 }, nil, PARAMS)
		local described = HojuTempo.describe(kiroku, 6)
		local player = described.players.A
		expect(player.zentai).toBe(5)
		expect(player.naka).toBe(4)
		expect(player.jikan).toEqual({ sento = 2, jonin = 1, idou = 1, machi = 1 })
		expect(player.kinrin).toEqual({ max = 4, heikin = 1.2, nakaMax = 4, nakaHeikin = 1.5 })
		expect(player.gekiha).toBe(1)
		expect(player.gekihaNaka).toBe(1)
		expect(player.gekihaPerMin).toBe(12)
		expect(player.kyoten).toEqual({})
		local record = described.seiatsu[1]
		expect(record.kyoten).toBe("Chuo")
		expect(record.gun).toBe("Mikatagun")
		expect(record.at).toBe(6)
		expect(record.gensho).toEqual({ Kotai = 28, Mushubi = 2 })
		expect(record.members.A).toEqual({
			hairi = 2,
			made = 4,
			naka = 4,
			jikan = { sento = 2, jonin = 1, idou = 0, machi = 1 },
			gekiha = 1,
		})
	end
)

test("制圧ごとの耐久の減りは、同じ拠点の前の制圧からの差", function()
	local kiroku = HojuTempo.new(0)
	HojuTempo.seiatsu(kiroku, 10, "Chuo", false, "Mikatagun", { Kotai = 30, Mushubi = 0 }, nil, PARAMS)
	HojuTempo.seiatsu(kiroku, 20, "Chuo", false, "Tekigun", { Kotai = 30, Butai = 15, Mushubi = 0 }, nil, PARAMS)
	HojuTempo.seiatsu(kiroku, 30, "Chuo", false, "Mikatagun", {
		Kotai = 42,
		Butai = 15,
		Mushubi = 1,
		MushubiKasoku = 2,
	}, nil, PARAMS)
	local seiatsu = HojuTempo.describe(kiroku, 30).seiatsu
	expect(seiatsu[1].gensho).toEqual({ Kotai = 30, Mushubi = 0 })
	expect(seiatsu[2].gensho).toEqual({ Kotai = 0, Butai = 15, Mushubi = 0 })
	expect(seiatsu[3].gensho).toEqual({ Kotai = 12, Butai = 0, Mushubi = 1, MushubiKasoku = 2 })
end)

test(
	"補充は種類ごとに回数と兵数を数え、帳簿の予備兵が無くて足せなかった回数も数える",
	function()
		local kiroku = HojuTempo.new(0)
		HojuTempo.hoju(kiroku, 1, hojuSpec({ kind = "A", want = 2, amount = 2 }), PARAMS)
		HojuTempo.hoju(kiroku, 2, hojuSpec({ kind = "B", want = 6, amount = 6, kogeki = 1 }), PARAMS)
		HojuTempo.hoju(kiroku, 5, hojuSpec({ kind = "B", want = 6, amount = 4, kogeki = 1, yobihei = 0 }), PARAMS)
		HojuTempo.hoju(kiroku, 8, hojuSpec({ kind = "B", want = 6, amount = 0, kogeki = 1, yobihei = 0 }), PARAMS)
		local hoju = HojuTempo.describe(kiroku, 9).hoju
		expect(hoju.kaisu).toBe(4)
		expect(hoju.toukei.A.kaisu).toBe(1)
		expect(hoju.toukei.A.heisu).toBe(2)
		expect(hoju.toukei.A.kogekiKaisu).toBe(0)
		expect(hoju.toukei.B.kaisu).toBe(3)
		expect(hoju.toukei.B.heisu).toBe(10)
		expect(hoju.toukei.B.fuka).toBe(1)
		expect(hoju.toukei.B.kogekiHeikin).toBe(3.3)
		-- 足せなかった補充と、攻める側のいない補充は接敵を追わない
		expect(hoju.ou).toBe(2)
		-- 一覧は ListMax 件まで、新しいものを残す
		expect(#hoju.list).toBe(3)
		expect(hoju.list[1].at).toBe(2)
		expect(hoju.list[3].amount).toBe(0)
	end
)

test(
	"補充から接敵は、補充の後に出た補充を受けた部隊の個体が近くに来るか、部隊が交戦するまで",
	function()
		local kiroku = HojuTempo.new(0)
		HojuTempo.hoju(
			kiroku,
			10,
			hojuSpec({ butai = "S1", kind = "B", amount = 6, kogeki = 1, butaiMae = 3, kotaiMae = 3 }),
			PARAMS
		)
		HojuTempo.hoju(kiroku, 10, hojuSpec({ butai = "S2", kind = "A", amount = 2, kogeki = 1 }), PARAMS)
		-- 補充の前に出ていた個体（古い兵）と、ほかの部隊の個体は数えない
		HojuTempo.setteki(kiroku, 11, {
			{ butai = "S1", at = 9, kind = "Near" },
			{ butai = "S9", at = 10.5, kind = "Near" },
		}, {}, {}, PARAMS)
		expect(#kiroku.ouHoju).toBe(2)
		HojuTempo.setteki(kiroku, 12.5, { { butai = "S1", at = 11.5, kind = "Wide" } }, {}, {}, PARAMS)
		HojuTempo.setteki(kiroku, 13, {}, { S2 = true }, {}, PARAMS)
		expect(#kiroku.ouHoju).toBe(0)
		local hoju = HojuTempo.describe(kiroku, 14).hoju
		expect(hoju.toukei.B.setteki).toEqual({ kaisu = 1, max = 2.5, heikin = 2.5 })
		expect(hoju.toukei.B.settekiKotai).toEqual({ kaisu = 1, max = 2.5, heikin = 2.5 })
		expect(hoju.toukei.A.setteki).toEqual({ kaisu = 1, max = 3, heikin = 3 })
		expect(hoju.toukei.A.settekiKotai).toEqual({ kaisu = 0 })
		expect(hoju.list[1].settekiKind).toBe("Kotai")
		expect(hoju.list[1].shutsugen).toBe("Wide")
		expect(hoju.list[1].zaiko).toBe(0)
		expect(hoju.list[2].settekiKind).toBe("Kosen")
	end
)

test(
	"部隊がいなくなった・上限の秒を過ぎた・拠点が制圧された・決着したら、接敵なしで追うのをやめる",
	function()
		local kiroku = HojuTempo.new(0)
		HojuTempo.hoju(
			kiroku,
			0,
			hojuSpec({ kyoten = "Chuo", butai = "S1", kind = "B", amount = 6, kogeki = 1 }),
			PARAMS
		)
		HojuTempo.hoju(
			kiroku,
			0,
			hojuSpec({ kyoten = "Chuo", butai = "S2", kind = "B", amount = 6, kogeki = 1 }),
			PARAMS
		)
		HojuTempo.hoju(
			kiroku,
			0,
			hojuSpec({ kyoten = "Higashi", butai = "S3", kind = "B", amount = 6, kogeki = 1 }),
			PARAMS
		)
		HojuTempo.hoju(
			kiroku,
			0,
			hojuSpec({ kyoten = "Nishi", butai = "S4", kind = "B", amount = 6, kogeki = 1 }),
			PARAMS
		)
		expect(HojuTempo.ouButai(kiroku)).toEqual({ "S1", "S2", "S3", "S4" })
		HojuTempo.setteki(kiroku, 1, {}, {}, { S1 = true }, PARAMS)
		HojuTempo.setteki(kiroku, 31, {}, {}, {}, PARAMS)
		expect(#kiroku.ouHoju).toBe(0)
		HojuTempo.hoju(
			kiroku,
			40,
			hojuSpec({ kyoten = "Chuo", butai = "S5", kind = "B", amount = 6, kogeki = 1 }),
			PARAMS
		)
		HojuTempo.hoju(
			kiroku,
			40,
			hojuSpec({ kyoten = "Higashi", butai = "S6", kind = "B", amount = 6, kogeki = 1 }),
			PARAMS
		)
		HojuTempo.seiatsu(kiroku, 41, "Chuo", false, "Mikatagun", {}, nil, PARAMS)
		HojuTempo.kessan(kiroku, 42, PARAMS)
		expect(#kiroku.ouHoju).toBe(0)
		local toukei = HojuTempo.describe(kiroku, 43).hoju.toukei.B
		expect(toukei.setteki).toEqual({ kaisu = 0 })
		expect(toukei.settekiNashi).toEqual({ Kieta = 1, Limit = 3, Seiatsu = 1, Kessan = 1 })
	end
)

test("負荷の目安は出ている個体の数の最大と平均、出し方ごとの数", function()
	local kiroku = HojuTempo.new(0)
	HojuTempo.sample(kiroku, 1, 1, {}, { kotai = 30, teki = 24, mikata = 6 }, PARAMS)
	HojuTempo.sample(kiroku, 2, 1, {}, { kotai = 40, teki = 30, mikata = 10 }, PARAMS)
	HojuTempo.shutsugen(kiroku, "Near")
	HojuTempo.shutsugen(kiroku, "Near")
	HojuTempo.shutsugen(kiroku, "Karamachi")
	local fuka = HojuTempo.describe(kiroku, 2).fuka
	expect(fuka.kotaiMax).toBe(40)
	expect(fuka.kotaiHeikin).toBe(35)
	expect(fuka.tekiMax).toBe(30)
	expect(fuka.tekiHeikin).toBe(27)
	expect(fuka.mikataHeikin).toBe(8)
	expect(fuka.shutsugen).toEqual({ Near = 2, Karamachi = 1 })
	expect(fuka.shutsugenPerMin).toBe(90)
end)

test("下忍待ちの一覧は ListMax 件までで、集計は全部の待ちで数える", function()
	local kiroku = HojuTempo.new(0)
	for index = 1, 5 do
		HojuTempo.taoreta(kiroku, index * 2, "A", nil, { { name = "A", kinrin = 0 } }, PARAMS)
		HojuTempo.sample(kiroku, index * 2 + index * 0.1, 0.25, { sample("A", { kinrin = 1 }) }, nil, PARAMS)
	end
	local described = HojuTempo.describe(kiroku, 12)
	expect(described.machi.kaisu).toBe(5)
	expect(#described.machi.list).toBe(3)
	expect(described.machi.list[1].byosu).toBe(0.3)
	expect(described.players.A.machi.setteki).toEqual({ kaisu = 5, max = 0.5, heikin = 0.3 })
end)

test("決着した後は数えない", function()
	local kiroku = HojuTempo.new(0)
	HojuTempo.kessan(kiroku, 10, PARAMS)
	HojuTempo.taoreta(kiroku, 11, "A", nil, { { name = "A", kinrin = 0 } }, PARAMS)
	HojuTempo.sample(kiroku, 12, 1, { sample("A", { kinrin = 1 }) }, { kotai = 5, teki = 5, mikata = 0 }, PARAMS)
	HojuTempo.hoju(kiroku, 12, hojuSpec({ kind = "B", amount = 6, kogeki = 1 }), PARAMS)
	HojuTempo.shutsugen(kiroku, "Near")
	local described = HojuTempo.describe(kiroku, 20)
	expect(described.elapsed).toBe(10)
	expect(described.kessanAt).toBe(10)
	expect(described.players).toEqual({})
	expect(described.hoju.kaisu).toBe(0)
	expect(described.fuka.kotaiMax).toBe(0)
end)
