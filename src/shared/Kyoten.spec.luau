--!strict
local Butai = require("./Butai")
local Config = require("./Config")
local Gun = require("./Gun")
local HojuTempo = require("./HojuTempo")
local Kyoten = require("./Kyoten")
local Mejirushi = require("./Mejirushi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、計算の引数を固定する。
-- StageTaikyu と SeiatsuRate はこの試験だけの上書き（ゲームの既定は StageTaikyu が空、SeiatsuRate が 1。#134 の PM判断
-- 2026-10-22 15:36）。ステージと軍で上限を替える引き方と、制圧した直後の上限への掛け算を確かめるために残す
local PARAMS: Kyoten.Params = {
	-- 両軍で同じ上限にして、ステージの上書きと掛け算だけを確かめる（ゲームの既定は味方軍の通常拠点だけ低い）
	Taikyu = { Mikatagun = { Kyoten = 20, Honjin = 40 }, Tekigun = { Kyoten = 20, Honjin = 40 } },
	-- 仮のステージ Katai の敵軍の拠点だけ硬くする（試験だけの上書き）
	StageTaikyu = { Katai = { Tekigun = { Kyoten = 50, Honjin = 70 } } },
	-- 制圧した直後は上限の半分（試験だけの上書き。掛け算を確かめる）
	SeiatsuRate = 0.5,
	GeninGekiha = 1,
	Shubi = { Kyoten = 10, Honjin = 25 },
	ShubiMokuhyo = 6,
	-- 仮のステージ Katai の敵軍の拠点 Atsui だけ、守備の目標を上げる（試験だけの上書き）
	StageShubiMokuhyo = { Katai = { Tekigun = { Atsui = 9 } } },
	HojuMachi = 0.5,
	MushubiGensho = 2,
	TickInterval = 0.1,
	MushubiKankaku = 0.5,
	ShiboIchi = true,
	JoninKogeki = { Gensho = 6, Maai = 5, TsumariByo = 2 },
}

test("開始時の耐久は上限で、本陣は通常拠点より高い", function()
	local kyoten = Kyoten.new("Chuo", false, "Tekigun", PARAMS)
	local honjin = Kyoten.new("TekiHonjin", true, "Tekigun", PARAMS)
	expect(kyoten).toEqual({ id = "Chuo", honjin = false, gun = "Tekigun", taikyu = 20 })
	expect(honjin.taikyu).toBe(40)
	for _, gun in Gun.list do
		expect(Config.Kyoten.Taikyu[gun].Honjin > Config.Kyoten.Taikyu[gun].Kyoten).toBe(true)
	end
end)

test("下忍が倒れた数だけ耐久が減り、0 になるまでは所属が変わらない", function()
	local kyoten = Kyoten.new("Chuo", false, "Tekigun", PARAMS)
	expect(Kyoten.damage(kyoten, Kyoten.gekihaDamage(3, PARAMS), PARAMS)).toBe(false)
	expect(kyoten.taikyu).toBe(17)
	expect(Kyoten.damage(kyoten, 16, PARAMS)).toBe(false)
	expect(kyoten.taikyu).toBe(1)
	expect(kyoten.gun).toBe("Tekigun")
end)

test("耐久が 0 になると相手の軍に制圧され、耐久は制圧直後の値になる", function()
	local kyoten = Kyoten.new("Chuo", false, "Tekigun", PARAMS)
	expect(Kyoten.damage(kyoten, 20, PARAMS)).toBe(true)
	expect(kyoten.gun).toBe("Mikatagun")
	expect(kyoten.taikyu).toBe(10)

	local honjin = Kyoten.new("MikataHonjin", true, "Mikatagun", PARAMS)
	expect(Kyoten.damage(honjin, 100, PARAMS)).toBe(true)
	expect(honjin.gun).toBe("Tekigun")
	expect(honjin.taikyu).toBe(20)
end)

test("0 以下の量では耐久は変わらない", function()
	local kyoten = Kyoten.new("Chuo", false, "Tekigun", PARAMS)
	expect(Kyoten.damage(kyoten, 0, PARAMS)).toBe(false)
	expect(Kyoten.damage(kyoten, -5, PARAMS)).toBe(false)
	expect(kyoten.taikyu).toBe(20)
	expect(Kyoten.gekihaDamage(-2, PARAMS)).toBe(0)
end)

test("耐久の書き換えは上限までに収め、0 にすると制圧になる", function()
	local kyoten = Kyoten.new("Chuo", false, "Tekigun", PARAMS)
	expect(Kyoten.setTaikyu(kyoten, 99, PARAMS)).toBe(false)
	expect(kyoten.taikyu).toBe(20)
	expect(Kyoten.setTaikyu(kyoten, 5, PARAMS)).toBe(false)
	expect(kyoten.taikyu).toBe(5)
	expect(Kyoten.setTaikyu(kyoten, -1, PARAMS)).toBe(true)
	expect(kyoten.gun).toBe("Mikatagun")
	expect(kyoten.taikyu).toBe(10)
end)

test(
	"試験で StageTaikyu にステージと軍の上限を書くと、今の所属がその軍の間だけその上限で、無ければ Taikyu（#134）",
	function()
		-- Katai の敵軍の拠点は StageTaikyu の上限から始まり、味方軍の拠点は Taikyu のまま
		local teki = Kyoten.new("Chuo", false, "Tekigun", PARAMS, "Katai")
		local tekiHonjin = Kyoten.new("TekiHonjin", true, "Tekigun", PARAMS, "Katai")
		local mikata = Kyoten.new("Nishi", false, "Mikatagun", PARAMS, "Katai")
		local mikataHonjin = Kyoten.new("MikataHonjin", true, "Mikatagun", PARAMS, "Katai")
		expect({ teki.taikyu, tekiHonjin.taikyu, mikata.taikyu, mikataHonjin.taikyu }).toEqual({ 50, 70, 20, 40 })
		expect({
			Kyoten.maxTaikyu(teki, PARAMS),
			Kyoten.maxTaikyu(tekiHonjin, PARAMS),
			Kyoten.maxTaikyu(mikata, PARAMS),
			Kyoten.maxTaikyu(mikataHonjin, PARAMS),
		}).toEqual({ 50, 70, 20, 40 })
		expect(teki.stageId).toBe("Katai")
		-- StageTaikyu に無いステージと、ステージの無い拠点は、両軍とも Taikyu
		expect(Kyoten.new("Chuo", false, "Tekigun", PARAMS, "Futsu").taikyu).toBe(20)
		expect(Kyoten.new("TekiHonjin", true, "Tekigun", PARAMS, "Futsu").taikyu).toBe(40)
		expect(Kyoten.new("TekiHonjin", true, "Tekigun", PARAMS).taikyu).toBe(40)
	end
)

test("画面に出す耐久は端数を切り上げ、0 は制圧した瞬間だけ", function()
	expect(Kyoten.displayTaikyu(20)).toBe(20)
	expect(Kyoten.displayTaikyu(19.2)).toBe(20)
	expect(Kyoten.displayTaikyu(0.01)).toBe(1)
	expect(Kyoten.displayTaikyu(0)).toBe(0)
end)

test(
	"守備は目標までの不足分を補充し、目標以上なら足さない（目標は守備の上限を超えない）",
	function()
		expect(Kyoten.shubiMokuhyo(false, PARAMS)).toBe(6)
		expect(Kyoten.shubiMokuhyo(true, PARAMS)).toBe(6)
		expect(Kyoten.hojuHeisu(0, false, PARAMS)).toBe(6)
		expect(Kyoten.hojuHeisu(5, false, PARAMS)).toBe(1)
		expect(Kyoten.hojuHeisu(2, true, PARAMS)).toBe(4)
		expect(Kyoten.hojuHeisu(6, false, PARAMS)).toBe(0)
		expect(Kyoten.hojuHeisu(9, false, PARAMS)).toBe(0)
		expect(Kyoten.shubiMax(true, PARAMS)).toBe(25)
		-- 目標が守備の上限より多くても、上限までにする
		local takai = table.clone(PARAMS)
		takai.ShubiMokuhyo = 40
		expect(Kyoten.shubiMokuhyo(false, takai)).toBe(10)
		expect(Kyoten.shubiMokuhyo(true, takai)).toBe(25)
		expect(Kyoten.hojuHeisu(3, false, takai)).toBe(7)
		-- ステージの上書きは、今の所属の軍と拠点 ID が合う拠点だけに効く（制圧されて所属が替わったら、ふだんの目標）
		local atsui = Kyoten.new("Atsui", false, "Tekigun", PARAMS, "Katai")
		expect(Kyoten.hojuHeisu(5, false, Kyoten.hojuParamsOf(atsui, PARAMS))).toBe(4)
		Kyoten.seiatsu(atsui, "Mikatagun", PARAMS)
		expect(Kyoten.hojuHeisu(5, false, Kyoten.hojuParamsOf(atsui, PARAMS))).toBe(1)
	end
)

test(
	"守備は目標を下回ってから HojuMachi 秒で補充し、目標以上の間は数えない（#134 の PM判断 2026-10-24 JST）",
	function()
		-- 目標以上の間は数えず、前の待ちも捨てる
		expect({ Kyoten.stepHoju(0, 0.1, 6, false, PARAMS) }).toEqual({ false, 0 })
		expect({ Kyoten.stepHoju(0.4, 0.1, 9, true, PARAMS) }).toEqual({ false, 0 })
		-- 1人欠けた（目標 6 から 5）時点から足していき、HojuMachi に届いたら補充して 0 から数え直す
		local machi = 0
		local due = false
		local count = 0
		for _ = 1, 4 do
			due, machi = Kyoten.stepHoju(machi, 0.125, 5, false, PARAMS)
			count += if due then 1 else 0
		end
		expect(count).toBe(1)
		expect(machi).toBe(0)
		-- 守備が 0 でも同じ待ち（補充の間隔のような長い待ちは無い）
		expect({ Kyoten.stepHoju(0, 0.5, 0, false, PARAMS) }).toEqual({ true, 0 })
		expect({ Kyoten.stepHoju(0, 2, 3, true, PARAMS) }).toEqual({ true, 0 })
		-- 足せなかった（目標を下回ったまま）なら、次も HojuMachi たってから求め直す
		due, machi = Kyoten.stepHoju(0, 0.25, 0, false, PARAMS)
		expect(due).toBe(false)
		expect(machi).toBe(0.25)
		-- 負の値は 0 とみなす
		expect({ Kyoten.stepHoju(-1, -1, 0, false, PARAMS) }).toEqual({ false, 0 })
	end
)

test("守備のいない拠点は、攻める軍がいる間だけ時間に比例して耐久が減る", function()
	expect(Kyoten.mushubiDamage(0, 1, 0.5, PARAMS)).toBe(1)
	expect(Kyoten.mushubiDamage(0, 3, 2, PARAMS)).toBe(4)
	expect(Kyoten.mushubiDamage(0, 0, 2, PARAMS)).toBe(0)
	expect(Kyoten.mushubiDamage(1, 3, 2, PARAMS)).toBe(0)
end)

-- 守る者も補充も無い拠点（#134 の PM判断 2026-10-24 JST。2026-10-21 21:17 の「次の更新で制圧する」を撤回した）

test(
	"守備を補充できない理由は、予備兵が尽きたときの Yobihei だけ（孤立は理由にならない）",
	function()
		expect(Kyoten.hojuFunoOf(0)).toBe("Yobihei")
		-- 予備兵が残るか、帳簿の外（無償の補充）なら補充できる
		expect(Kyoten.hojuFunoOf(6)).toBe(nil)
		expect(Kyoten.hojuFunoOf(nil)).toBe(nil)
	end
)

-- 拠点を進める1回の更新（KyotenService の tick と同じ順）。補充の待ちを進め（孤立は入力に無い。両軍とも孤立していても
-- 補充する）、補充できれば足してから、
-- 守備のいない減り（HojuTempo.mushubiDamage。既定の設定では C、範囲の中に守る上忍・首領がいれば A）で耐久を減らす。
-- 守る者も補充も無くても、残りの耐久を一度に減らさない。制圧したら true。
-- params が nil なら Config.luau の値（Kyoten 節と HojuTempo 節の既定の設定）で進める
type Sim = {
	kyoten: Kyoten.Kyoten,
	shubi: number,
	machi: number,
	yobihei: number?,
	kogeki: number,
	-- 範囲の中にいる、拠点の軍の倒れていない上忍・首領の数
	joninNaka: number,
	params: Kyoten.Params?,
	settei: HojuTempo.Settei,
}

local function simOf(kyoten: Kyoten.Kyoten, yobihei: number?, params: Kyoten.Params?): Sim
	return {
		kyoten = kyoten,
		shubi = 0,
		machi = 0,
		yobihei = yobihei,
		kogeki = 1,
		joninNaka = 0,
		params = params,
		settei = HojuTempo.defaultSettei(),
	}
end

local function stepSim(sim: Sim): boolean
	local p = sim.params or Config.Kyoten
	local dt = p.TickInterval
	local due = false
	due, sim.machi = Kyoten.stepHoju(sim.machi, dt, sim.shubi, sim.kyoten.honjin, sim.params)
	local yobihei = sim.yobihei
	if due and (yobihei == nil or yobihei > 0) then
		local add = Kyoten.hojuHeisu(sim.shubi, sim.kyoten.honjin, sim.params)
		if yobihei then
			add = math.min(add, yobihei)
			sim.yobihei = yobihei - add
		end
		sim.shubi += add
	end
	local amount =
		HojuTempo.mushubiDamage(sim.shubi, sim.kogeki, sim.joninNaka, sim.kyoten.honjin, dt, sim.settei, sim.params)
	return Kyoten.damage(sim.kyoten, amount, sim.params)
end

-- 制圧するまで更新を進め、何回目の更新で制圧したか（limit 回で制圧しなければ nil）
local function stepsUntilSeiatsu(sim: Sim, limit: number): number?
	for count = 1, limit do
		if stepSim(sim) then
			return count
		end
	end
	return nil
end

test(
	"攻め手がいない・データの兵が残る拠点は耐久を減らさない（守る上忍が倒れても一度には減らない）",
	function()
		-- 攻め手がいなければ耐久は減らない
		local fuzai = simOf(Kyoten.new("Gakeshita", false, "Tekigun", PARAMS, "Katai"), 0, PARAMS)
		fuzai.kogeki = 0
		expect(stepsUntilSeiatsu(fuzai, 50)).toBe(nil)
		expect(fuzai.kyoten.taikyu).toBe(50)
		-- データの兵が残れば（個体が見えないだけでも）、守備のいない減りも起きない
		local nokoru = simOf(Kyoten.new("Gakeshita", false, "Tekigun", PARAMS, "Katai"), 0, PARAMS)
		nokoru.shubi = 1
		expect(stepsUntilSeiatsu(nokoru, 50)).toBe(nil)
		expect(nokoru.kyoten.taikyu).toBe(50)
		-- 守る上忍が残る間は A（この試験の毎秒 2）で進み、倒れた後も C（毎秒 3）で進むだけで一度には減らない
		local jonin = simOf(Kyoten.new("Gakeshita", false, "Tekigun", PARAMS, "Katai"), 0, PARAMS)
		jonin.joninNaka = 1
		expect(stepsUntilSeiatsu(jonin, 10)).toBe(nil)
		expect(jonin.kyoten.taikyu).toBeNear(48)
		jonin.joninNaka = 0
		expect(stepsUntilSeiatsu(jonin, 1)).toBe(nil)
		expect(jonin.kyoten.taikyu).toBeNear(47.7)
	end
)

-- 倒れた位置と部隊の位置で耐久を減らす拠点を比べる（#134）。向きの無い四角の範囲で、配置の順に並べる
type Hani = { id: string, gun: Gun.Gun, honjin: boolean, cx: number, cz: number, sx: number, sz: number }

local HANI: { Hani } = {
	-- 敵軍の本陣（中心 0,0、100 四方）
	{ id = "Honjin", gun = "Tekigun", honjin = true, cx = 0, cz = 0, sx = 100, sz = 100 },
	-- 敵軍の通常拠点（本陣の南、中心 0,200、60 四方）
	{ id = "Gakeshita", gun = "Tekigun", honjin = false, cx = 0, cz = 200, sx = 60, sz = 60 },
	-- 味方軍の通常拠点（中心 300,0、60 四方）
	{ id = "Monzen", gun = "Mikatagun", honjin = false, cx = 300, cz = 0, sx = 60, sz = 60 },
}

local function gunOf(hani: Hani): Gun.Gun
	return hani.gun
end

local function inside(hani: Hani, x: number, z: number): boolean
	return Mejirushi.insideBounds(x - hani.cx, z - hani.cz, hani.sx, hani.sz)
end

-- gun の軍の下忍が倒れたときに、部隊の位置 butai と倒れた位置 shibo から選ぶ拠点の ID（無ければ "なし"）と位置の種類
local function sakiOf(gun: Gun.Gun, butai: Kyoten.Point, shibo: Kyoten.Point?, shiboIchi: boolean): (string, string)
	local point, ichi = Kyoten.genshoIchi(butai, shibo, shiboIchi)
	local saki = Kyoten.genshoSaki(HANI, gun, point, gunOf, inside)
	return if saki then saki.id else "なし", ichi
end

test(
	"個体が倒れたら倒れた位置で、個体の出ていない減少は部隊の位置で耐久に数える",
	function()
		local butai = { x = 1, z = 2 }
		local shibo = { x = 3, z = 4 }
		local point, ichi = Kyoten.genshoIchi(butai, shibo, true)
		expect(point).toBe(shibo)
		expect(ichi).toBe("Kotai")
		point, ichi = Kyoten.genshoIchi(butai, nil, true)
		expect(point).toBe(butai)
		expect(ichi).toBe("Butai")
		-- 倒れた位置で数えない設定（#134 の前と同じ。比べる用）では、倒れた位置があっても部隊の位置
		point, ichi = Kyoten.genshoIchi(butai, shibo, false)
		expect(point).toBe(butai)
		expect(ichi).toBe("Butai")
	end
)

test("範囲の縁の上で倒れた個体は中に数え、縁を越えたら数えない", function()
	expect(sakiOf("Tekigun", { x = 0, z = 0 }, { x = 50, z = 0 }, true)).toBe("Honjin")
	expect(sakiOf("Tekigun", { x = 0, z = 0 }, { x = 50.01, z = 0 }, true)).toBe("なし")
	expect(sakiOf("Tekigun", { x = 0, z = 0 }, { x = -50, z = 50 }, true)).toBe("Honjin")
end)

-- 所属の拠点兵だけを補充の目標にする（#134 の PM判断 2026-10-24 09:52「通過中の味方軍団を含めて『守備10人』とする判定を改め、
-- その拠点所属の拠点兵を10人の補充目標にする」）。部隊の x が 500 より小さければ範囲の中（潜んでいる伏兵部隊は数えない）

local function butaiOf(id: string, gun: Gun.Gun, heisu: number, naka: boolean, fukuhei: boolean?): Butai.Butai
	return {
		id = id,
		gun = gun,
		position = { x = if naka then 0 else 1000, z = 0 },
		heisu = heisu,
		shiki = 0,
		shikiHosei = 0,
		keiyuten = {},
		fukuhei = fukuhei,
	}
end

local function nakaOf(butai: Butai.Butai): boolean
	return not butai.fukuhei and butai.position.x < 500
end

test(
	"守備の兵数は、所属の拠点兵とほかの部隊に分け、範囲の中の合計も返す（川辺で味方の将の部隊がいる間と去った後）",
	function()
		-- 川辺（味方軍）。拠点兵 ShubiKawabe 3、通る味方将3の部隊 Mikata1 30、攻める敵将1の部隊 Teki1 28
		local list = {
			butaiOf("ShubiKawabe", "Mikatagun", 3, true),
			butaiOf("Mikata1", "Mikatagun", 30, true),
			butaiOf("Teki1", "Tekigun", 28, true),
		}
		expect(Kyoten.shubiFuriwake(list, "Mikatagun", "ShubiKawabe", nakaOf)).toEqual({
			shozoku = 3,
			shozokuAri = true,
			shozokuNaka = true,
			hoka = 30,
			goukei = 33,
		})
		-- Mikata1 が範囲から去った
		list[2] = butaiOf("Mikata1", "Mikatagun", 30, false)
		expect(Kyoten.shubiFuriwake(list, "Mikatagun", "ShubiKawabe", nakaOf)).toEqual({
			shozoku = 3,
			shozokuAri = true,
			shozokuNaka = true,
			hoka = 0,
			goukei = 3,
		})
	end
)
