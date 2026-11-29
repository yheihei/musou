--!strict
local HojuTempo = require("./HojuTempo")
local Kyoten = require("./Kyoten")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、比べる設定と数え方の値を固定する
local PARAMS: HojuTempo.Params = {
	Kogeki = { Enabled = false, Interval = 3, Heisu = 6, Taisho = "Zenbu" },
	Mushubi = { Enabled = false, Gensho = 3, Taisho = "Zenbu" },
	KumiawaseTaisho = "Kyoten",
	Kyori = 20,
	IdouSokudo = 2,
	Interval = 0.25,
	SettekiLimit = 30,
	ListMax = 3,
}

local KYOTEN_PARAMS: Kyoten.Params = {
	Taikyu = { Mikatagun = { Kyoten = 30, Honjin = 50 }, Tekigun = { Kyoten = 30, Honjin = 50 } },
	StageTaikyu = {},
	SeiatsuRate = 0.5,
	GeninGekiha = 1,
	Shubi = { Kyoten = 30, Honjin = 40 },
	ShubiMokuhyo = 10,
	HojuMachi = 0.5,
	KoritsuHoju = { Mikatagun = false, Tekigun = true },
	MushubiGensho = 1,
	TickInterval = 0.1,
	MushubiKankaku = 0.5,
	ShiboIchi = true,
	JoninKogeki = { Gensho = 6, Maai = 5, TsumariByo = 2 },
}

local function settei(fields: { [string]: any }): HojuTempo.Settei
	return {
		kogeki = fields.kogeki == true,
		interval = fields.interval or 3,
		heisu = fields.heisu or 6,
		kogekiTaisho = fields.kogekiTaisho or "Zenbu",
		kasoku = fields.kasoku == true,
		gensho = fields.gensho or 3,
		kasokuTaisho = fields.kasokuTaisho or "Zenbu",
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
		machi = fields.machi,
	}
end

test("既定の設定は HojuTempo 節の値で、B も C も切", function()
	expect(HojuTempo.defaultSettei(PARAMS)).toEqual({
		kogeki = false,
		interval = 3,
		heisu = 6,
		kogekiTaisho = "Zenbu",
		kasoku = false,
		gensho = 3,
		kasokuTaisho = "Zenbu",
	})
end)

test(
	"Config.luau の既定は B が切で C が入（#134 の PM判断 2026-10-24 JST。守る者のいない拠点の即制圧を撤回した代わり）",
	function()
		local default = HojuTempo.defaultSettei()
		expect(default.kogeki).toBe(false)
		expect(default.kasoku).toBe(true)
		expect(default.gensho).toBe(3)
		expect(default.kasokuTaisho).toBe("Zenbu")
		local ac = { hoju = "A", mushubi = "C" }
		expect(HojuTempo.tekiyoOf(default)).toEqual({ Honjin = ac, Kyoten = ac })
	end
)

test(
	"B を使う設定で攻める側がいる拠点だけ、B の間隔と兵数で補充し、ほかは A（守備が目標を下回ってからの待ちと目標）のまま",
	function()
		local on = settei({ kogeki = true, interval = 3, heisu = 6 })
		expect({ HojuTempo.hojuOf(true, false, on, KYOTEN_PARAMS) }).toEqual({ 3, 6, "B" })
		expect({ HojuTempo.hojuOf(false, false, on, KYOTEN_PARAMS) }).toEqual({ 0.5, 10, "A" })
		expect({ HojuTempo.hojuOf(true, false, settei({}), KYOTEN_PARAMS) }).toEqual({ 0.5, 10, "A" })
		expect({ HojuTempo.hojuOf(true, false, nil, KYOTEN_PARAMS) }).toEqual({ 0.5, 10, "A" })
		-- 既定（Config.luau）の A は、守備が目標 10 を下回ってから 0.5 秒で目標まで（#134 の PM判断 2026-10-24 JST）
		expect({ HojuTempo.hojuOf(true, false, nil) }).toEqual({ 0.5, 10, "A" })
		expect({ HojuTempo.hojuOf(true, true, HojuTempo.defaultSettei()) }).toEqual({ 0.5, 10, "A" })
		-- 対象が Zenbu（10/21 朝の比較の B）なら、攻められている本陣も B
		expect({ HojuTempo.hojuOf(true, true, on, KYOTEN_PARAMS) }).toEqual({ 3, 6, "B" })
	end
)

test(
	"B の間隔の数え方（stepHoju）は間隔ごとに補充し、間隔が替わった直後は続けて補充しない",
	function()
		-- 間隔が替わらなければ、0.5 秒ずつ進めて 10 秒で補充し、余りを持ち越す（サーバーが止まった分も、次の間隔で追いつく）
		local due, elapsed = HojuTempo.stepHoju(9.5, 0.5, 10, false)
		expect({ due, elapsed }).toEqual({ true, 0 })
		due, elapsed = HojuTempo.stepHoju(0, 25, 10, false)
		expect({ due, elapsed }).toEqual({ true, 15 })
		due, elapsed = HojuTempo.stepHoju(15, 0.5, 10, false)
		expect({ due, elapsed }).toEqual({ true, 5.5 })
		-- 長い間隔で 7 秒数えた後に攻められて B（3 秒）に替わったら、すぐ1回だけ補充し、そこから 3 秒ごと
		due, elapsed = HojuTempo.stepHoju(7, 0.5, 3, true)
		expect({ due, elapsed }).toEqual({ true, 0 })
		due, elapsed = HojuTempo.stepHoju(elapsed, 0.5, 3, false)
		expect({ due, elapsed }).toEqual({ false, 0.5 })
		-- 短い間隔から長い間隔に替わったら、前の間隔で数えた分から今の間隔まで数える
		due, elapsed = HojuTempo.stepHoju(2, 0.5, 10, true)
		expect({ due, elapsed }).toEqual({ false, 2.5 })
	end
)

test(
	"1回の判断（stepTick）: 守備が目標を下回れば A も B も HojuMachi 秒で補充し、B は目標以上でも間隔ごとに補充する",
	function()
		-- A: 目標（10）以上の間は数えず、下回ってから 0.5 秒で補充し、下回ってからの秒を返す（守備が 0 でも 9 でも同じ）
		expect({ HojuTempo.stepTick(0, 0, 0.1, 10, false, "A", 0.5, false, KYOTEN_PARAMS) }).toEqual({
			false,
			0,
			0,
			nil,
		})
		expect({ HojuTempo.stepTick(0.25, 0, 0.125, 9, false, "A", 0.5, false, KYOTEN_PARAMS) }).toEqual({
			false,
			0.375,
			0,
			nil,
		})
		expect({ HojuTempo.stepTick(0.375, 0, 0.125, 9, true, "A", 0.5, false, KYOTEN_PARAMS) }).toEqual({
			true,
			0,
			0,
			0.5,
		})
		expect({ HojuTempo.stepTick(0.375, 0, 0.125, 0, false, "A", 0.5, false, KYOTEN_PARAMS) }).toEqual({
			true,
			0,
			0,
			0.5,
		})
		-- B: 目標を下回れば B の間隔（3 秒）を待たずに 0.5 秒で補充し、B の間隔はそこから数え直す
		expect({ HojuTempo.stepTick(0.375, 2, 0.125, 7, false, "B", 3, false, KYOTEN_PARAMS) }).toEqual({
			true,
			0,
			0,
			0.5,
		})
		-- B: 目標以上なら、B の間隔ごとに補充する（目標を下回ってからの秒は無い）
		expect({ HojuTempo.stepTick(0, 2.875, 0.125, 14, false, "B", 3, false, KYOTEN_PARAMS) }).toEqual({
			true,
			0,
			0,
			nil,
		})
		expect({ HojuTempo.stepTick(0, 1, 0.125, 14, false, "B", 3, false, KYOTEN_PARAMS) }).toEqual({
			false,
			0,
			1.125,
			nil,
		})
		-- B: 目標を下回って待っている間に B の間隔が来たら、B の間隔で補充する（下回った待ちは続ける）
		expect({ HojuTempo.stepTick(0.25, 2.875, 0.125, 0, false, "B", 3, false, KYOTEN_PARAMS) }).toEqual({
			true,
			0.375,
			0,
			nil,
		})
		-- A に戻ったら B の間隔は捨てる。A から B に替わった直後は、B の間隔を前の分から数える（A の分は 0）
		expect({ HojuTempo.stepTick(0, 2, 0.125, 14, false, "A", 0.5, true, KYOTEN_PARAMS) }).toEqual({
			false,
			0,
			0,
			nil,
		})
		expect({ HojuTempo.stepTick(0, 0, 0.125, 14, false, "B", 3, true, KYOTEN_PARAMS) }).toEqual({
			false,
			0,
			0.125,
			nil,
		})
	end
)

test("B でも1回に足す兵数は守備の上限を超えない（Kyoten.hojuHeisu に上限を渡す）", function()
	local interval, heisu = HojuTempo.hojuOf(true, false, settei({ kogeki = true }), KYOTEN_PARAMS)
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
		expect({ HojuTempo.mushubiDamage(0, 1, 0, false, 0.5, on, KYOTEN_PARAMS) }).toEqual({ 1.5, true })
		-- 上忍か首領が残る間は A（毎秒 1）。首領の撃破を必須にしない
		expect({ HojuTempo.mushubiDamage(0, 1, 1, false, 0.5, on, KYOTEN_PARAMS) }).toEqual({ 0.5, false })
		-- データの守備が残る（見える敵が 0 でも）か、攻める側がいなければ減らない
		expect({ HojuTempo.mushubiDamage(1, 1, 0, false, 0.5, on, KYOTEN_PARAMS) }).toEqual({ 0, false })
		expect({ HojuTempo.mushubiDamage(0, 0, 0, false, 0.5, on, KYOTEN_PARAMS) }).toEqual({ 0, false })
		-- C を使わない設定は A のまま
		expect({ HojuTempo.mushubiDamage(0, 2, 0, false, 0.5, settei({}), KYOTEN_PARAMS) }).toEqual({ 0.5, false })
		expect({ HojuTempo.mushubiDamage(0, 2, 0, false, 0.5, nil, KYOTEN_PARAMS) }).toEqual({ 0.5, false })
		-- 対象が Zenbu（10/21 朝の比較の C）なら、守備も首領もいない本陣も C
		expect({ HojuTempo.mushubiDamage(0, 1, 0, true, 0.5, on, KYOTEN_PARAMS) }).toEqual({ 1.5, true })
	end
)

test(
	"守る者には、味方軍の拠点の範囲の中の生きているプレイヤーも数え、いれば C でなく A の減りが続く（#134 の 2026-10-24 朝）",
	function()
		-- 味方軍の拠点: 上忍・首領がいなくても、プレイヤーが1人いれば守る者
		expect(HojuTempo.mamoruOf(0, 1, true)).toBe(1)
		expect(HojuTempo.mamoruOf(1, 2, true)).toBe(3)
		expect(HojuTempo.mamoruOf(0, 0, true)).toBe(0)
		-- 敵軍の拠点のプレイヤーは攻める側なので数えない（上忍・首領だけ）
		expect(HojuTempo.mamoruOf(0, 2, false)).toBe(0)
		expect(HojuTempo.mamoruOf(1, 2, false)).toBe(1)
		local on = settei({ kasoku = true, gensho = 3 })
		-- 本人が守っている味方軍の拠点は A（毎秒 1）で減り続け（無敵にはしない）、離れると C（毎秒 3）
		local mamoru = HojuTempo.mamoruOf(0, 1, true)
		expect({ HojuTempo.mushubiDamage(0, 1, mamoru, false, 1, on, KYOTEN_PARAMS) }).toEqual({ 1, false })
		expect({ HojuTempo.mushubiDamage(0, 1, HojuTempo.mamoruOf(0, 0, true), false, 1, on, KYOTEN_PARAMS) }).toEqual({
			3,
			true,
		})
		-- 敵軍の拠点でプレイヤーが攻めている間は、上忍・首領がいなければ C のまま
		expect({ HojuTempo.mushubiDamage(0, 1, HojuTempo.mamoruOf(0, 1, false), false, 1, on, KYOTEN_PARAMS) }).toEqual({
			3,
			true,
		})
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
		local amount = HojuTempo.mushubiDamage(0, 1, 0, false, 0.5, on, KYOTEN_PARAMS)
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
			kyoto = 0,
			-- 出ている個体の数を渡していないので、平均は無い
			kotai = { tekiMax = 0, mikataMax = 0 },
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
	"補充から表示は、接敵を追っている補充を受けた部隊の個体が初めて出るまで（#134 の PM判断 10/21 15:52 の内訳）",
	function()
		local kiroku = HojuTempo.new(0)
		HojuTempo.hoju(kiroku, 10, hojuSpec({ butai = "S1", kind = "A", amount = 6, kogeki = 1 }), PARAMS)
		HojuTempo.hoju(
			kiroku,
			10,
			hojuSpec({ butai = "S2", kind = "B", amount = 6, kogeki = 1, honjin = true }),
			PARAMS
		)
		-- 攻める側のいない補充は追わないので、表示も数えない
		HojuTempo.hoju(kiroku, 10, hojuSpec({ butai = "S3", kind = "A", amount = 6, kogeki = 0 }), PARAMS)
		-- ほかの部隊の個体は数えず、同じ部隊の2体目からは最初の秒を変えない
		HojuTempo.kotaiDeta(kiroku, 10.2, "S9", "Near")
		HojuTempo.kotaiDeta(kiroku, 10.25, "S1", "Wide")
		HojuTempo.kotaiDeta(kiroku, 10.75, "S1", "Near")
		HojuTempo.kotaiDeta(kiroku, 10.5, "S3", "Near")
		-- 表示の後の接敵は今までどおり数える
		HojuTempo.setteki(kiroku, 11.25, { { butai = "S1", at = 10.25, kind = "Wide" } }, {}, {}, PARAMS)
		local hoju = HojuTempo.describe(kiroku, 12).hoju
		expect(hoju.list[1].hyoji).toBe(0.3)
		expect(hoju.list[1].hyojiKind).toBe("Wide")
		expect(hoju.list[1].setteki).toBe(1.3)
		expect(hoju.list[2].hyoji).toBe(nil)
		expect(hoju.list[3].hyoji).toBe(nil)
		expect(hoju.toukei.A.hyoji).toEqual({ kaisu = 1, max = 0.3, heikin = 0.3 })
		expect(hoju.toukei.B.hyoji).toEqual({ kaisu = 0 })
		-- 決着の後は数えない
		HojuTempo.kotaiDeta(kiroku, 13, "S2", "Near")
		expect(HojuTempo.describe(kiroku, 13).hoju.toukei.B.hyoji).toEqual({ kaisu = 1, max = 3, heikin = 3 })
		HojuTempo.kessan(kiroku, 14, PARAMS)
		HojuTempo.hoju(kiroku, 15, hojuSpec({ butai = "S4", kind = "A", amount = 6, kogeki = 1 }), PARAMS)
		HojuTempo.kotaiDeta(kiroku, 15.5, "S4", "Near")
		expect(HojuTempo.describe(kiroku, 16).hoju.toukei.A.hyoji).toEqual({ kaisu = 1, max = 0.3, heikin = 0.3 })
	end
)

test(
	"表示は接敵とは別に追う。部隊の交戦で接敵になった後に出た個体も数え、補充の前に個体が出ていた補充は追わない",
	function()
		local kiroku = HojuTempo.new(0)
		HojuTempo.hoju(kiroku, 20, hojuSpec({ butai = "S5", kind = "A", amount = 6, kogeki = 1, machi = 0.6 }), PARAMS)
		HojuTempo.hoju(
			kiroku,
			20,
			hojuSpec({ butai = "S6", kind = "B", amount = 6, kogeki = 1, butaiMae = 3, kotaiMae = 3 }),
			PARAMS
		)
		-- S5 は個体が出る前に交戦で接敵になる（接敵の追いは終わるが、表示は追い続ける）
		HojuTempo.setteki(kiroku, 20.2, {}, { S5 = true }, {}, PARAMS)
		expect(#kiroku.ouHoju).toBe(1)
		HojuTempo.kotaiDeta(kiroku, 20.625, "S5", "Wide")
		HojuTempo.kotaiDeta(kiroku, 20.75, "S6", "Near")
		local hoju = HojuTempo.describe(kiroku, 21).hoju
		expect(hoju.list[1].settekiKind).toBe("Kosen")
		expect(hoju.list[1].hyoji).toBe(0.6)
		expect(hoju.list[1].hyojiKind).toBe("Wide")
		-- 守備が 0 になってから補充するまでの秒を一覧と集計に残す
		expect(hoju.list[1].machi).toBe(0.6)
		expect(hoju.toukei.A.machi).toEqual({ kaisu = 1, max = 0.6, heikin = 0.6 })
		-- 補充の前に個体が出ていた S6 は表示を追わない
		expect(hoju.list[2].hyoji).toBe(nil)
		expect(hoju.toukei.B.hyoji).toEqual({ kaisu = 0 })
		expect(hoju.toukei.B.machi).toEqual({ kaisu = 0 })
	end
)

test(
	"表示を追う補充は、部隊がいなくなった・上限の秒を過ぎた・拠点が制圧された・決着したらやめる",
	function()
		local kiroku = HojuTempo.new(0)
		HojuTempo.hoju(
			kiroku,
			0,
			hojuSpec({ kyoten = "Chuo", butai = "S1", kind = "A", amount = 6, kogeki = 1 }),
			PARAMS
		)
		HojuTempo.hoju(
			kiroku,
			0,
			hojuSpec({ kyoten = "Chuo", butai = "S2", kind = "A", amount = 6, kogeki = 1 }),
			PARAMS
		)
		HojuTempo.hoju(
			kiroku,
			0,
			hojuSpec({ kyoten = "Higashi", butai = "S3", kind = "A", amount = 6, kogeki = 1 }),
			PARAMS
		)
		-- 表示を追っている補充の部隊も ouButai に入る（サービスが部隊がいなくなったかを調べる）
		HojuTempo.setteki(kiroku, 0.1, {}, { S1 = true, S2 = true, S3 = true }, {}, PARAMS)
		expect(#kiroku.ouHoju).toBe(0)
		expect(HojuTempo.ouButai(kiroku)).toEqual({ "S1", "S2", "S3" })
		-- S1 はいなくなり、Chuo（S2）は制圧され、S3 は上限の秒を過ぎる
		HojuTempo.setteki(kiroku, 1, {}, {}, { S1 = true }, PARAMS)
		HojuTempo.seiatsu(kiroku, 2, "Chuo", false, "Mikatagun", {}, nil, PARAMS)
		expect(HojuTempo.ouButai(kiroku)).toEqual({ "S3" })
		HojuTempo.setteki(kiroku, 31, {}, {}, {}, PARAMS)
		expect(#kiroku.hyojiHoju).toBe(0)
		-- やめた後に出た個体は数えない
		HojuTempo.kotaiDeta(kiroku, 32, "S3", "Near")
		expect(HojuTempo.describe(kiroku, 33).hoju.toukei.A.hyoji).toEqual({ kaisu = 0 })
		-- 決着したら残りもやめる
		HojuTempo.hoju(kiroku, 40, hojuSpec({ butai = "S4", kind = "A", amount = 6, kogeki = 1 }), PARAMS)
		HojuTempo.kessan(kiroku, 41, PARAMS)
		expect(#kiroku.hyojiHoju).toBe(0)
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

test(
	"対象は Zenbu（本陣も含む全部）と Kyoten（本陣を除く通常拠点）だけを受け付ける",
	function()
		expect(HojuTempo.taishoOf("Zenbu")).toBe("Zenbu")
		expect(HojuTempo.taishoOf("kyoten")).toBe("Kyoten")
		expect(HojuTempo.taishoOf("Honjin")).toBe(nil)
		expect(HojuTempo.taishoOf(1)).toBe(nil)
		expect(HojuTempo.taishoOf(nil)).toBe(nil)
		expect(HojuTempo.kikuOf("Zenbu", true)).toBe(true)
		expect(HojuTempo.kikuOf("Kyoten", true)).toBe(false)
		expect(HojuTempo.kikuOf("Kyoten", false)).toBe(true)
	end
)

test(
	"組合せの設定は B と C を両方使い、どちらも本陣を除く通常拠点だけに効かせる",
	function()
		local kumiawase = HojuTempo.kumiawaseSettei(PARAMS)
		expect(kumiawase).toEqual({
			kogeki = true,
			interval = 3,
			heisu = 6,
			kogekiTaisho = "Kyoten",
			kasoku = true,
			gensho = 3,
			kasokuTaisho = "Kyoten",
		})
		expect(HojuTempo.tekiyoOf(kumiawase)).toEqual({
			Honjin = { hoju = "A", mushubi = "A" },
			Kyoten = { hoju = "B", mushubi = "C" },
		})
		-- 既定（A）と、対象が Zenbu の B と C（10/21 朝の比較）
		local a = { hoju = "A", mushubi = "A" }
		expect(HojuTempo.tekiyoOf(HojuTempo.defaultSettei(PARAMS))).toEqual({ Honjin = a, Kyoten = a })
		expect(HojuTempo.tekiyoOf(nil)).toEqual({ Honjin = a, Kyoten = a })
		local bc = { hoju = "B", mushubi = "C" }
		expect(HojuTempo.tekiyoOf(settei({ kogeki = true, kasoku = true }))).toEqual({ Honjin = bc, Kyoten = bc })
		-- 対象を1つずつ戻せる（B だけ本陣にも効かせる）
		expect(HojuTempo.tekiyoOf(settei({ kogeki = true, kasoku = true, kasokuTaisho = "Kyoten" }))).toEqual({
			Honjin = { hoju = "B", mushubi = "A" },
			Kyoten = bc,
		})
	end
)

test(
	"組合せの B は、軍によらず攻められている通常拠点だけ B にし、攻められている本陣は A のまま",
	function()
		local kumiawase = HojuTempo.kumiawaseSettei(PARAMS)
		-- 判断は拠点の軍を見ないので、敵軍の拠点も味方軍の拠点も同じになる
		for _, gun in { "Tekigun", "Mikatagun" } do
			local kyoten = { HojuTempo.hojuOf(true, false, kumiawase, KYOTEN_PARAMS) }
			local honjin = { HojuTempo.hojuOf(true, true, kumiawase, KYOTEN_PARAMS) }
			expect({ gun, kyoten }).toEqual({ gun, { 3, 6, "B" } })
			expect({ gun, honjin }).toEqual({ gun, { 0.5, 10, "A" } })
		end
		-- 攻められていない通常拠点は A
		expect({ HojuTempo.hojuOf(false, false, kumiawase, KYOTEN_PARAMS) }).toEqual({ 0.5, 10, "A" })
		-- 間隔と兵数を1つずつ戻しても、対象は変わらない
		local modoshi = settei({ kogeki = true, interval = 10, heisu = 6, kogekiTaisho = "Kyoten" })
		expect({ HojuTempo.hojuOf(true, false, modoshi, KYOTEN_PARAMS) }).toEqual({ 10, 6, "B" })
		expect({ HojuTempo.hojuOf(true, true, modoshi, KYOTEN_PARAMS) }).toEqual({ 0.5, 10, "A" })
	end
)

test(
	"組合せの C は、守備も首領もいない本陣でも A の毎秒 1 のままで、通常拠点だけ毎秒 3",
	function()
		local kumiawase = HojuTempo.kumiawaseSettei(PARAMS)
		expect({ HojuTempo.mushubiDamage(0, 1, 0, false, 0.5, kumiawase, KYOTEN_PARAMS) }).toEqual({ 1.5, true })
		expect({ HojuTempo.mushubiDamage(0, 1, 0, true, 0.5, kumiawase, KYOTEN_PARAMS) }).toEqual({ 0.5, false })
		-- 通常拠点でも、上忍が範囲の中に残る間は A
		expect({ HojuTempo.mushubiDamage(0, 1, 1, false, 0.5, kumiawase, KYOTEN_PARAMS) }).toEqual({ 0.5, false })
		-- 守備がいる本陣は今までどおり減らない
		expect({ HojuTempo.mushubiDamage(4, 1, 1, true, 0.5, kumiawase, KYOTEN_PARAMS) }).toEqual({ 0, false })
	end
)

test(
	"C は前の判断を持ち越さず、補充・帰還・増援で守備が戻った間隔から止まり、守備がまた 0 になれば C に戻る",
	function()
		local kumiawase = HojuTempo.kumiawaseSettei(PARAMS)
		-- 0.5 秒ごとの、データの守備の兵数・範囲の中の上忍と首領の数と、そのときの減り
		local steps = {
			{ 0, 0, 1.5, true }, -- 守備を倒しきった
			{ 2, 0, 0, false }, -- 補充で 2 戻った
			{ 0, 0, 1.5, true }, -- 補充の 2 も倒した
			{ 0, 1, 0.5, false }, -- 上忍が帰還して範囲の中にいる（部隊なし）
			{ 5, 1, 0, false }, -- 増援の部隊が着いた
			{ 0, 0, 1.5, true }, -- また守備も上忍もいない
		}
		for index, step in steps do
			local amount, kasoku = HojuTempo.mushubiDamage(step[1], 1, step[2], false, 0.5, kumiawase, KYOTEN_PARAMS)
			expect({ index, amount, kasoku }).toEqual({ index, step[3], step[4] })
		end
		-- 攻める側がいなくなれば止まる
		expect({ HojuTempo.mushubiDamage(0, 0, 0, false, 0.5, kumiawase, KYOTEN_PARAMS) }).toEqual({ 0, false })
	end
)

test(
	"記録は本陣と通常拠点に分けて、範囲の中の時間・撃破/分・共闘の秒・出ている個体の数・下忍待ちを数える",
	function()
		local kiroku = HojuTempo.new(0)
		local gake = bamen("Gakeshita", { shubiHeisu = 6 })
		local gakeKyoto = bamen("Gakeshita", { shubiHeisu = 6, mikata = true })
		local honjin = bamen("FumaHonjin", { honjin = true, shubiHeisu = 10 })
		-- 通常拠点に A は 4 秒（うち 3 秒は味方軍の部隊と共闘。下忍待ち 2 秒）、B は 1 秒
		HojuTempo.sample(kiroku, 1, 1, {
			sample("A", { kinrin = 2, bamen = gake }),
			sample("B", { bamen = gake }),
		}, { kotai = 20, teki = 16, mikata = 4 }, PARAMS)
		local kyotoFuka = { kotai = 30, teki = 24, mikata = 6 }
		HojuTempo.sample(kiroku, 2, 1, { sample("A", { kinrin = 1, bamen = gakeKyoto }) }, kyotoFuka, PARAMS)
		HojuTempo.taoreta(kiroku, 2, "A", gakeKyoto, { { name = "A", kinrin = 0, bamen = gakeKyoto } }, PARAMS)
		HojuTempo.sample(kiroku, 4, 2, { sample("A", { kinrin = 1, bamen = gakeKyoto }) }, kyotoFuka, PARAMS)
		-- 拠点の外を 1 秒移動してから、本陣に 4 秒（首領が近いだけの 1 秒と手待ちの 1 秒を挟む下忍待ち 3 秒）
		HojuTempo.sample(kiroku, 5, 1, { sample("A", { speed = 10 }) }, nil, PARAMS)
		local honjinFuka = { kotai = 10, teki = 10, mikata = 0 }
		HojuTempo.sample(kiroku, 6, 1, { sample("A", { kinrin = 1, bamen = honjin }) }, honjinFuka, PARAMS)
		HojuTempo.taoreta(kiroku, 6, "A", honjin, { { name = "A", kinrin = 0, bamen = honjin } }, PARAMS)
		HojuTempo.sample(kiroku, 7, 1, { sample("A", { jonin = true, bamen = honjin }) }, honjinFuka, PARAMS)
		HojuTempo.sample(kiroku, 8, 1, { sample("A", { bamen = honjin }) }, honjinFuka, PARAMS)
		HojuTempo.sample(kiroku, 9, 1, { sample("A", { kinrin = 2, bamen = honjin }) }, honjinFuka, PARAMS)
		local described = HojuTempo.describe(kiroku, 9)
		local a = described.players.A.kubun
		expect(a.Kyoten).toEqual({
			naka = 4,
			jikan = { sento = 4, jonin = 0, idou = 0, machi = 0 },
			gekiha = 1,
			gekihaPerMin = 15,
			kyoto = 3,
			kotai = { tekiMax = 24, tekiHeikin = 22, mikataMax = 6, mikataHeikin = 5.5 },
			machi = {
				setteki = { kaisu = 1, max = 2, heikin = 2 },
				owari = { Setteki = { kaisu = 1, max = 2, heikin = 2 } },
			},
		})
		expect(a.Honjin).toEqual({
			naka = 4,
			jikan = { sento = 2, jonin = 1, idou = 0, machi = 1 },
			gekiha = 1,
			gekihaPerMin = 15,
			kyoto = 0,
			kotai = { tekiMax = 10, tekiHeikin = 10, mikataMax = 0, mikataHeikin = 0 },
			machi = {
				setteki = { kaisu = 1, max = 3, heikin = 3 },
				owari = { Setteki = { kaisu = 1, max = 3, heikin = 3 } },
			},
		})
		-- 拠点の外の移動は区分に数えない
		expect(described.players.A.zentai).toBe(9)
		expect(described.players.A.naka).toBe(8)
		-- 出撃メンバーを合わせた区分の記録（B の手待ち 1 秒を足す）
		local kyoten = described.kubun.Kyoten
		expect(kyoten.naka).toBe(5)
		expect(kyoten.jikan).toEqual({ sento = 4, jonin = 0, idou = 0, machi = 1 })
		expect(kyoten.gekihaPerMin).toBe(12)
		expect(kyoten.kyoto).toBe(3)
		expect(kyoten.kotai).toEqual({ tekiMax = 24, tekiHeikin = 20.8, mikataMax = 6, mikataHeikin = 5.2 })
		expect(kyoten.machi.setteki).toEqual({ kaisu = 1, max = 2, heikin = 2 })
		expect(described.kubun.Honjin.machi.setteki).toEqual({ kaisu = 1, max = 3, heikin = 3 })
		expect(described.kubun.Honjin.gekihaPerMin).toBe(15)
	end
)

test(
	"制圧は本陣と通常拠点に分けて、制圧した軍ごとに入ってから制圧までの秒・時間の内訳・耐久の減りを数える",
	function()
		local kiroku = HojuTempo.new(0)
		local gake = bamen("Gakeshita", {})
		local honjin = bamen("FumaHonjin", { honjin = true })
		HojuTempo.sample(kiroku, 1, 1, {
			sample("A", { kinrin = 1, bamen = gake }),
			sample("B", { bamen = gake }),
		}, nil, PARAMS)
		HojuTempo.sample(kiroku, 3, 2, { sample("A", { kinrin = 1, bamen = gake }) }, nil, PARAMS)
		HojuTempo.seiatsu(kiroku, 4, "Gakeshita", false, "Mikatagun", { Kotai = 26, MushubiKasoku = 4 }, gake, PARAMS)
		HojuTempo.sample(kiroku, 6, 1, { sample("A", { kinrin = 1, bamen = honjin }) }, nil, PARAMS)
		HojuTempo.seiatsu(kiroku, 10, "FumaHonjin", true, "Mikatagun", { Kotai = 44, Mushubi = 6 }, honjin, PARAMS)
		-- 敵軍が取り返した（出撃メンバーは中にいない）
		HojuTempo.seiatsu(kiroku, 12, "Gakeshita", false, "Tekigun", {
			Kotai = 26,
			Butai = 15,
			MushubiKasoku = 4,
		}, nil, PARAMS)
		local kubun = HojuTempo.describe(kiroku, 12).kubun
		expect(kubun.Kyoten.seiatsu).toEqual({
			Mikatagun = {
				kaisu = 1,
				made = { kaisu = 2, max = 3, heikin = 3 },
				jikan = { sento = 3, jonin = 0, idou = 0, machi = 1 },
				gensho = { Kotai = 26, MushubiKasoku = 4 },
			},
			Tekigun = {
				kaisu = 1,
				made = { kaisu = 0 },
				jikan = { sento = 0, jonin = 0, idou = 0, machi = 0 },
				gensho = { Kotai = 0, Butai = 15, MushubiKasoku = 0 },
			},
		})
		expect(kubun.Honjin.seiatsu).toEqual({
			Mikatagun = {
				kaisu = 1,
				made = { kaisu = 1, max = 4, heikin = 4 },
				jikan = { sento = 1, jonin = 0, idou = 0, machi = 0 },
				gensho = { Kotai = 44, Mushubi = 6 },
			},
		})
	end
)

test(
	"補充は本陣と通常拠点に分けて種類ごとに数え、拠点と拠点の軍ごとに予備兵の推移と補充のほかの減りを数える",
	function()
		local kiroku = HojuTempo.new(0)
		local function gakeshita(fields: { [string]: any }): HojuTempo.HojuSpec
			local merged: { [string]: any } =
				{ kyoten = "Gakeshita", butai = "ShubiGakeshita", kind = "B", want = 6, kogeki = 1 }
			for key, value in fields do
				merged[key] = value
			end
			return hojuSpec(merged)
		end
		-- 通常拠点の B。帳簿の予備兵 60 から 6・6・4 を移し、2 回目は味方軍の部隊と共闘していた
		HojuTempo.hoju(kiroku, 1, gakeshita({ amount = 6, yobihei = 54 }), PARAMS)
		HojuTempo.setteki(kiroku, 2.5, { { butai = "ShubiGakeshita", at = 2, kind = "Wide" } }, {}, {}, PARAMS)
		HojuTempo.hoju(kiroku, 4, gakeshita({ amount = 6, yobihei = 48, mikata = true }), PARAMS)
		-- 3 回目の前に、補充のほかで予備兵が 2 減った
		HojuTempo.hoju(kiroku, 7, gakeshita({ amount = 4, yobihei = 42 }), PARAMS)
		-- 攻められている本陣は A のまま
		HojuTempo.hoju(
			kiroku,
			10,
			hojuSpec({
				kyoten = "FumaHonjin",
				honjin = true,
				butai = "ShubiFuma",
				kind = "A",
				want = 2,
				amount = 2,
				kogeki = 1,
				yobihei = 78,
			}),
			PARAMS
		)
		-- 取った側には守備の軍団が無いので、求めても足せない
		HojuTempo.hoju(
			kiroku,
			11,
			hojuSpec({ kyoten = "Gakeshita", gun = "Mikatagun", kind = "A", want = 2, amount = 0, yobihei = 0 }),
			PARAMS
		)
		HojuTempo.kessan(kiroku, 12, PARAMS)
		local described = HojuTempo.describe(kiroku, 12)
		local kyoten = described.kubun.Kyoten.hoju
		expect(kyoten.B.kaisu).toBe(3)
		expect(kyoten.B.heisu).toBe(16)
		expect(kyoten.B.kogekiKaisu).toBe(3)
		expect(kyoten.B.kyotoKaisu).toBe(1)
		expect(kyoten.B.kyotoHeisu).toBe(6)
		expect(kyoten.B.setteki).toEqual({ kaisu = 1, max = 1.5, heikin = 1.5 })
		expect(kyoten.B.shutsugen).toEqual({ Wide = 1 })
		expect(kyoten.B.settekiNashi).toEqual({ Kessan = 2 })
		expect(kyoten.A.kaisu).toBe(1)
		expect(kyoten.A.fuka).toBe(1)
		-- 本陣は B が 0 回で、A の補充だけ
		local honjin = described.kubun.Honjin.hoju
		expect(honjin.B.kaisu).toBe(0)
		expect(honjin.A.kaisu).toBe(1)
		expect(honjin.A.heisu).toBe(2)
		expect(honjin.A.settekiNashi).toEqual({ Kessan = 1 })
		-- 全体の集計は区分の和
		expect(described.hoju.toukei.B.kaisu).toBe(3)
		expect(described.hoju.toukei.A.kaisu).toBe(2)
		-- 拠点と拠点の軍ごとの予備兵（最初の補充の前 60、最後の補充の後 42、補充で移した 16 と、ほかで減った 2）
		expect(described.hoju.kyoten.Gakeshita.Tekigun).toEqual({
			honjin = false,
			kaisu = { B = 3 },
			heisu = { B = 16 },
			yobihei = { mae = 60, ato = 42, sa = 18, heisu = 16, zure = 1, zureHeisu = 2 },
		})
		expect(described.hoju.kyoten.Gakeshita.Mikatagun.yobihei).toEqual({
			mae = 0,
			ato = 0,
			sa = 0,
			heisu = 0,
			zure = 0,
			zureHeisu = 0,
		})
		expect(described.hoju.kyoten.FumaHonjin.Tekigun.yobihei).toEqual({
			mae = 80,
			ato = 78,
			sa = 2,
			heisu = 2,
			zure = 0,
			zureHeisu = 0,
		})
	end
)

test("出した敵軍の個体は、部隊がいた所の区分と出し方ごとにも数える", function()
	local kiroku = HojuTempo.new(0)
	HojuTempo.shutsugen(kiroku, "Wide", "Kyoten")
	HojuTempo.shutsugen(kiroku, "Near", "Kyoten")
	HojuTempo.shutsugen(kiroku, "Wide", "Honjin")
	HojuTempo.shutsugen(kiroku, "Karamachi", "Soto")
	-- 味方軍の個体は区分に数えない
	HojuTempo.shutsugen(kiroku, "Near")
	local described = HojuTempo.describe(kiroku, 60)
	expect(described.fuka.shutsugen).toEqual({ Wide = 2, Near = 2, Karamachi = 1 })
	expect(described.fuka.shutsugenKubun).toEqual({
		Kyoten = { Wide = 1, Near = 1 },
		Honjin = { Wide = 1 },
		Soto = { Karamachi = 1 },
	})
	expect(described.kubun.Kyoten.shutsugen).toEqual({ Wide = 1, Near = 1 })
	expect(described.kubun.Honjin.shutsugen).toEqual({ Wide = 1 })
end)
