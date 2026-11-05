--!strict
local ActionState = require("./ActionState")
local Config = require("./Config")
local Damage = require("./Damage")
local Haichi = require("./Haichi")
local HitShape = require("./HitShape")
local Kata = require("./Kata")
local MichiShoheki = require("./MichiShoheki")
local Rakuseki = require("./Rakuseki")
local Stats = require("./Stats")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、距離・秒数・型を固定する
local PARAMS: Kata.Params = {
	AggroRange = 50,
	ChaseRadius = 40,
	AttackerMemory = 5,
	SwitchMargin = 6,
	Maai = 5,
	Interval = 1,
	IntervalRandom = 0.5,
	FumikomiJikan = 0.12,
	NeraiKotei = 0.3,
	TsuibiSokudo = 120,
	Jonin = {
		Kiri = {
			Maai = 7,
			Weight = 3,
			YobiDosa = 0.5,
			Active = 0.1,
			Recovery = 0.6,
			Fumikomi = 1,
			Tsuibi = 20,
			Hits = {
				{ Shape = { Kind = "Box", Range = 8, Width = 7 }, Power = 1.2, Reaction = "Flinch", Knockback = 8 },
			},
		},
		Nage = {
			Maai = 20,
			Weight = 1,
			YobiDosa = 0.4,
			Active = 0.1,
			Recovery = 0.5,
			Hits = {
				{
					Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 90 },
					Power = 1,
					Reaction = "Flinch",
					Knockback = 6,
				},
			},
		},
	},
	Shuryo = {
		Ookiri = {
			Maai = 8,
			Weight = 2,
			YobiDosa = 1,
			Active = 0.3,
			Recovery = 1,
			Hits = {
				{
					Shape = { Kind = "Sector", Radius = 12, Angle = 360 },
					Delay = 0.1,
					Repeat = 2,
					Interval = 0.2,
					Power = 2,
					Reaction = "Launch",
					Knockback = 50,
				},
			},
		},
	},
}

-- 狙う相手の候補（個体からの距離と、追いかける範囲の外へ出ている距離）
local function candidate(key: string, distance: number, beyond: number?): Kata.Candidate<string>
	return { key = key, distance = distance, beyond = beyond or 0 }
end

-- 範囲の外へ寄せない（どこまでも追いかける）
local function unlimited(point: Kata.Point): Kata.Point
	return point
end

test(
	"狙えるのは、個体から狙う距離以内で、追いかける範囲の外へ出ている距離が間合い以内の相手",
	function()
		expect(Kata.canTarget(candidate("A", 50, 5), PARAMS)).toBe(true)
		expect(Kata.canTarget(candidate("A", 50.1, 0), PARAMS)).toBe(false)
		expect(Kata.canTarget(candidate("A", 10, 5.1), PARAMS)).toBe(false)
	end
)

test(
	"迎え撃ちの間は、追いかける範囲の中の相手を狙う距離より遠くても狙い、範囲の外の相手は今までどおり",
	function()
		-- 本陣の中で 90 離れた相手（狙う距離 50 の外）
		expect(Kata.canTarget(candidate("A", 90, 0), PARAMS)).toBe(false)
		expect(Kata.canTarget(candidate("A", 90, 0), PARAMS, math.huge)).toBe(true)
		expect(Kata.canTarget(candidate("A", 90, 0), PARAMS, 80)).toBe(false)
		-- 範囲の目印の座標へ移して戻す変換の端数は、範囲の中とみなす
		expect(Kata.canTarget(candidate("A", 90, 0.002), PARAMS, math.huge)).toBe(true)
		-- 範囲の外へ出た相手は、迎え撃ちでも狙う距離と間合いの決まりのまま（範囲の外へ追わない）
		expect(Kata.canTarget(candidate("A", 60, 3), PARAMS, math.huge)).toBe(false)
		expect(Kata.canTarget(candidate("A", 40, 3), PARAMS, math.huge)).toBe(true)
		expect(Kata.canTarget(candidate("A", 40, 6), PARAMS, math.huge)).toBe(false)
		-- 選ぶときも、迎え撃ちの間だけ遠い範囲の中の相手を選ぶ
		local candidates = { candidate("A", 120, 0), candidate("B", 70, 8) }
		expect(Kata.chooseTarget(candidates, nil, nil, 0, PARAMS)).toBe(nil)
		expect(Kata.chooseTarget(candidates, nil, nil, 0, PARAMS, math.huge)).toBe("A")
	end
)

test("円の追いかける範囲は、中の位置をそのまま返し、外の位置を縁へ寄せる", function()
	local clamp = Kata.circle({ x = 10, z = 0 }, 40)
	local inside = clamp({ x = 30, z = 20 })
	expect(inside.x).toBe(30)
	expect(inside.z).toBe(20)
	local outside = clamp({ x = 10, z = -60 })
	expect(outside.x).toBeNear(10, 1e-9)
	expect(outside.z).toBeNear(-40, 1e-9)
end)

test("候補は、個体からの距離と、追いかける範囲の外へ出ている距離を持つ", function()
	local clamp = Kata.circle({ x = 0, z = 0 }, 40)
	local inside = Kata.candidateOf("A", { x = 0, z = 0 }, { x = 30, z = 0 }, clamp)
	expect(inside.key).toBe("A")
	expect(inside.distance).toBeNear(30, 1e-9)
	expect(inside.beyond).toBeNear(0, 1e-9)
	local outside = Kata.candidateOf("B", { x = 0, z = 30 }, { x = 0, z = -44 }, clamp)
	expect(outside.distance).toBeNear(74, 1e-9)
	expect(outside.beyond).toBeNear(4, 1e-9)
end)

test("攻撃してきた相手がいなければ、一番近い相手を狙う", function()
	local candidates = { candidate("A", 20), candidate("B", 12), candidate("C", 30) }
	expect(Kata.chooseTarget(candidates, nil, nil, 0, PARAMS)).toBe("B")
end)

test("狙える相手がいなければ、誰も狙わない", function()
	expect(Kata.chooseTarget({}, nil, nil, 0, PARAMS)).toBe(nil)
	local far = { candidate("A", 60), candidate("B", 20, 10) }
	expect(Kata.chooseTarget(far, "A", { key = "B", at = 0 }, 1, PARAMS)).toBe(nil)
end)

test("最後に攻撃してきた相手は、覚えている秒数の間、近い相手より先に狙う", function()
	local candidates = { candidate("A", 30), candidate("B", 5) }
	local attacker: Kata.Attacker<string> = { key = "A", at = 10 }
	expect(Kata.chooseTarget(candidates, "B", attacker, 12, PARAMS)).toBe("A")
	expect(Kata.chooseTarget(candidates, "B", attacker, 15, PARAMS)).toBe("A")
	-- 覚えている秒数を過ぎたら、一番近い相手に戻る（狙っていた A より 6 以上近い B）
	expect(Kata.chooseTarget(candidates, "A", attacker, 15.1, PARAMS)).toBe("B")
end)

test("攻撃してきた相手でも、狙えなければ一番近い相手を狙う", function()
	local candidates = { candidate("A", 20, 6), candidate("B", 15) }
	expect(Kata.chooseTarget(candidates, nil, { key = "A", at = 10 }, 11, PARAMS)).toBe("B")
end)

test(
	"狙っている相手は、一番近い相手より替える距離以上遠くなるまで替えない",
	function()
		expect(Kata.chooseTarget({ candidate("A", 15.9), candidate("B", 10) }, "A", nil, 0, PARAMS)).toBe("A")
		expect(Kata.chooseTarget({ candidate("A", 16), candidate("B", 10) }, "A", nil, 0, PARAMS)).toBe("B")
		-- 狙っている相手が狙えなくなったら、一番近い相手
		expect(Kata.chooseTarget({ candidate("A", 51), candidate("B", 40) }, "A", nil, 0, PARAMS)).toBe("B")
	end
)

test("近づく位置は、狙う相手の中心から間合いだけ手前（個体の側）", function()
	local point = Kata.approachPoint({ x = 30, z = 0 }, { x = 10, z = 0 }, unlimited, PARAMS)
	expect(point.x).toBeNear(15, 1e-9)
	expect(point.z).toBeNear(0, 1e-9)
	-- 相手の中まで入っていたら、間合いまで下がる
	local back = Kata.approachPoint({ x = 10, z = 1 }, { x = 10, z = 0 }, unlimited, PARAMS)
	expect(back.x).toBeNear(10, 1e-9)
	expect(back.z).toBeNear(5, 1e-9)
end)

test("相手と同じ位置にいたら、東へ間合いだけ離れる", function()
	local point = Kata.approachPoint({ x = 10, z = 10 }, { x = 10, z = 10 }, unlimited, PARAMS)
	expect(point.x).toBeNear(15, 1e-9)
	expect(point.z).toBeNear(10, 1e-9)
end)

test("追いかける範囲の外へは近づかず、範囲の縁で止まる", function()
	-- 相手は戻る位置から北へ 44。手前の位置は戻る位置から 49 になるので、円の縁（40）へ寄せる
	local clamp = Kata.circle({ x = 0, z = 0 }, 40)
	local point = Kata.approachPoint({ x = 0, z = -60 }, { x = 0, z = -44 }, clamp, PARAMS)
	expect(point.x).toBeNear(0, 1e-9)
	expect(point.z).toBeNear(-40, 1e-9)
	-- 首領は本陣の範囲（ここでは x と z が ±20 の四角）の縁で止まる
	local function square(p: Kata.Point): Kata.Point
		return { x = math.clamp(p.x, -20, 20), z = math.clamp(p.z, -20, 20) }
	end
	local edge = Kata.approachPoint({ x = 0, z = 0 }, { x = 30, z = 10 }, square, PARAMS)
	expect(edge.x).toBeNear(20, 1e-9)
	expect(edge.z).toBeNear(10 - 5 / math.sqrt(10), 1e-9)
end)

test("上忍は上忍の型だけを、首領は首領だけの型も、ID の順に並べる", function()
	local function idsOf(entries: { Kata.Entry }): { string }
		local ids = {}
		for _, entry in entries do
			table.insert(ids, entry.id)
		end
		return ids
	end
	expect(idsOf(Kata.listOf(false, PARAMS))).toEqual({ "Kiri", "Nage" })
	expect(idsOf(Kata.listOf(true, PARAMS))).toEqual({ "Kiri", "Nage", "Ookiri" })
	expect(Kata.listOf(true, PARAMS)[3].shuryo).toBe(true)
end)

test("型 ID から型と首領だけの型かを引き、無い ID は nil", function()
	local kiri = Kata.get("Kiri", PARAMS) :: Kata.Entry
	expect(kiri.def.Maai).toBe(7)
	expect(kiri.shuryo).toBe(false)
	expect((Kata.get("Ookiri", PARAMS) :: Kata.Entry).shuryo).toBe(true)
	expect(Kata.get("Nai", PARAMS)).toBe(nil)
end)

test("間合いに入っている型から、重みに比例して選ぶ", function()
	-- 距離 5 では Kiri（重み 3）と Nage（重み 1）が入る。乱数の 0〜0.75 が Kiri、0.75〜1 が Nage
	local entries = Kata.listOf(false, PARAMS)
	expect(Kata.choose(entries, 5, 0)).toBe("Kiri")
	expect(Kata.choose(entries, 5, 0.74)).toBe("Kiri")
	expect(Kata.choose(entries, 5, 0.75)).toBe("Nage")
	expect(Kata.choose(entries, 5, 0.999)).toBe("Nage")
end)

test("間合いの外の型は選ばず、どれも外なら選ばない", function()
	local entries = Kata.listOf(false, PARAMS)
	expect(Kata.choose(entries, 7, 0)).toBe("Kiri")
	expect(Kata.choose(entries, 7.1, 0)).toBe("Nage")
	expect(Kata.choose(entries, 20.1, 0)).toBe(nil)
end)

test("首領は首領だけの型も重みで選ぶ", function()
	-- 距離 5 の重みは Kiri 3・Nage 1・Ookiri 2（合計 6）。乱数 0.9 は 5.4 で Ookiri
	local entries = Kata.listOf(true, PARAMS)
	expect(Kata.choose(entries, 5, 0.9)).toBe("Ookiri")
	expect(Kata.choose(entries, 5, 0.6)).toBe("Nage")
	-- 距離 8 では Kiri が外れ、Nage 1・Ookiri 2 から選ぶ
	expect(Kata.choose(entries, 8, 0.3)).toBe("Nage")
	expect(Kata.choose(entries, 8, 0.4)).toBe("Ookiri")
end)

test("型の判定は、予備動作の後に Delay 秒で出て、Interval 秒ごとに繰り返す", function()
	local def = (Kata.get("Ookiri", PARAMS) :: Kata.Entry).def
	local timeline = Kata.timelineOf(def)
	local hits = ActionState.hits(timeline)
	expect(#hits).toBe(2)
	expect(hits[1].at).toBeNear(1.1, 1e-9)
	expect(hits[2].at).toBeNear(1.3, 1e-9)
	expect(timeline.Startup).toBe(1)
	expect(ActionState.duration(timeline)).toBeNear(2.3, 1e-9)
end)

test("型の時間は攻撃の速さで割る", function()
	local def = (Kata.get("Ookiri", PARAMS) :: Kata.Entry).def
	local timeline = Kata.timelineOf(def, 2)
	local hits = ActionState.hits(timeline)
	expect(timeline.Startup).toBeNear(0.5, 1e-9)
	expect(hits[1].at).toBeNear(0.55, 1e-9)
	expect(hits[2].at).toBeNear(0.65, 1e-9)
	expect(ActionState.duration(timeline)).toBeNear(1.15, 1e-9)
end)

test("次の型は、出し終えてから間隔に乱数の秒数を足した時刻に選ぶ", function()
	expect(Kata.nextTime(10, 0, PARAMS)).toBeNear(11, 1e-9)
	expect(Kata.nextTime(10, 0.5, PARAMS)).toBeNear(11.25, 1e-9)
end)

test(
	"Config の型は、上忍と首領で ID が重ならず、止まる距離から出せて、判定が予備動作と持続の間に出る",
	function()
		local params = Config.Kata
		for id in params.Shuryo do
			expect(params.Jonin[id]).toBe(nil)
		end
		for _, entry in Kata.listOf(true, params) do
			local def = entry.def
			expect(def.Maai > params.Maai).toBe(true)
			expect(def.Weight > 0).toBe(true)
			local hits = ActionState.hits(Kata.timelineOf(def))
			expect(#hits > 0).toBe(true)
			for _, scheduled in hits do
				expect(scheduled.at >= def.YobiDosa).toBe(true)
				expect(scheduled.at <= def.YobiDosa + def.Active + 1e-9).toBe(true)
			end
		end
	end
)

test("判定ごとの時刻は、Hits の順に、繰り返す回数だけ並べる", function()
	local def = (Kata.get("Ookiri", PARAMS) :: Kata.Entry).def
	local times = Kata.hitTimesOf(Kata.timelineOf(def))
	expect(#times).toBe(1)
	expect(#times[1]).toBe(2)
	expect(times[1][1]).toBeNear(1.1, 1e-9)
	expect(times[1][2]).toBeNear(1.3, 1e-9)
end)

test(
	"踏み込む型は、判定の時刻に終わる区間で1打ぶん踏み込み、狙いは最初の判定の決めた秒前に固定する",
	function()
		local def = (Kata.get("Kiri", PARAMS) :: Kata.Entry).def
		local plan, lockAt = Kata.fumikomiOf(def, Kata.timelineOf(def), PARAMS)
		expect(lockAt).toBeNear(0.2, 1e-9)
		expect(#plan).toBe(1)
		expect(plan[1].start).toBeNear(0.38, 1e-9)
		expect(plan[1].finish).toBeNear(0.5, 1e-9)
		expect(plan[1].distance).toBe(1)
		-- 攻撃の速さで判定が早まっても、固定より前には踏み込まない
		local fast, fastLock = Kata.fumikomiOf(def, Kata.timelineOf(def, 2), PARAMS)
		expect(fastLock).toBe(0)
		expect(fast[1].start).toBeNear(0.13, 1e-9)
		expect(fast[1].finish).toBeNear(0.25, 1e-9)
	end
)

test(
	"踏み込みと追従の無い型は踏み込まず、始めから狙いを固定する（今までどおり）",
	function()
		local def = (Kata.get("Ookiri", PARAMS) :: Kata.Entry).def
		local plan, lockAt = Kata.fumikomiOf(def, Kata.timelineOf(def), PARAMS)
		expect(#plan).toBe(0)
		expect(lockAt).toBe(0)
	end
)

test(
	"Config の型は、袈裟斬りと連斬だけが1打 1 スタッド踏み込み、狙いの固定は予備動作の中で、踏み込みより前",
	function()
		local params = Config.Kata
		expect(params.NeraiKotei >= params.FumikomiJikan).toBe(true)
		expect(params.FumikomiJikan > 0 and params.TsuibiSokudo > 0).toBe(true)
		for _, entry in Kata.listOf(true, params) do
			local def = entry.def
			local fumikomi = def.Fumikomi or 0
			if entry.id == "Kesagiri" or entry.id == "Renzan" then
				expect(fumikomi).toBe(1)
			else
				-- ほかの型は今のまま（#99 の PM判断 2026-10-23 は袈裟斬りと連斬から試す）
				expect(fumikomi).toBe(0)
				expect(def.Tsuibi or 0).toBe(0)
			end
			expect((def.Tsuibi or 0) >= 0 and (def.Tsuibi or 0) <= 45).toBe(true)
			local timeline = Kata.timelineOf(def)
			local plan, lockAt = Kata.fumikomiOf(def, timeline, params)
			expect(lockAt <= timeline.Startup).toBe(true)
			for _, kukan in plan do
				expect(kukan.start >= lockAt - 1e-9).toBe(true)
			end
		end
	end
)

-- 岩と道の障壁の壁に遮られる型（#91 の PM判断 2026-10-29 朝「将の手裏剣打ちと首領の衝撃波に限定し、命中候補へ既存の岩・道の壁の
-- 見通し判定を適用」）。判定を出す位置から見通す関数は JoninKotaiService の mitooshiOf と同じく、その軍を止める落石の岩の並びを
-- Rakuseki.mitooshiOf で、道の障壁の壁（置いていなければ nil）を重ねる

-- JoninKotaiService の fireHit と同じく、型 id の1つ目の判定を水平の位置 o から向き look へ出し、当てる候補（Kata.ateruKohoOf）の
-- うち形に入った相手の名前を並べる（mitooshi が nil なら岩も壁も無い）。相手の体の半径は 1.5
local function ataruOf(
	id: string,
	o: Kata.Point,
	look: Kata.Point,
	aite: { [string]: Kata.Point },
	mitooshi: Kata.Mitooshi?
): { string }
	local entry = Kata.get(id) :: Kata.Entry
	local hit = entry.def.Hits[1]
	local shape = HitShape.fromDef(hit.Shape, Config.Hitbox.Height)
	local origin: HitShape.Origin =
		{ position = vector.create(o.x, 0, o.z), look = vector.normalize(vector.create(look.x, 0, look.z)) }
	local targets: { HitShape.Target<string> } = {}
	for name, point in aite do
		table.insert(targets, { ref = name, position = vector.create(point.x, 0, point.z), radius = 1.5 })
	end
	local names: { string } = {}
	for _, item in HitShape.query(shape, origin, Kata.ateruKohoOf(entry.def, o.x, o.z, targets, mitooshi)) do
		table.insert(names, item.ref)
	end
	table.sort(names)
	return names
end

test(
	"Config の型は、手裏剣打ちと衝撃波だけが岩と道の障壁の壁に遮られる（#91）",
	function()
		local ids: { string } = {}
		for _, entry in Kata.listOf(true, Config.Kata) do
			if Kata.saegirareru(entry.def) then
				table.insert(ids, entry.id)
			end
		end
		expect(ids).toEqual({ "Shogekiha", "Shurikenuchi" })
		-- 手裏剣打ちは上忍の型（首領も出す）、衝撃波は首領だけの型
		expect((Kata.get("Shurikenuchi", Config.Kata) :: Kata.Entry).shuryo).toBe(false)
		expect((Kata.get("Shogekiha", Config.Kata) :: Kata.Entry).shuryo).toBe(true)
	end
)

test(
	"遮られる型は、判定を出す位置から見通せない相手を当てる候補から除き、ほかの型と、見通しの関数が無いときは一覧のまま",
	function()
		local a = { ref = "A", position = vector.create(0, 0, -5), radius = 1.5 }
		local b = { ref = "B", position = vector.create(0, 0, -19), radius = 1.5 }
		local targets = { a, b }
		-- z -12 の線を挟む2点は見通せない
		local function mitooshi(_ax: number, az: number, _bx: number, bz: number): boolean
			return (az > -12) == (bz > -12)
		end
		for _, entry in Kata.listOf(true, Config.Kata) do
			local koho = Kata.ateruKohoOf(entry.def, 0, 0, targets, mitooshi)
			if entry.id == "Shurikenuchi" or entry.id == "Shogekiha" then
				expect(#koho).toBe(1)
				expect(koho[1].ref).toBe("A")
			else
				expect(koho).toBe(targets)
			end
			expect(Kata.ateruKohoOf(entry.def, 0, 0, targets, nil)).toBe(targets)
		end
		-- 見通しは判定を出す位置から見る（線の向こうから出せば、線の向こうの B だけが残る）
		local shuriken = (Kata.get("Shurikenuchi", Config.Kata) :: Kata.Entry).def
		local mukou = Kata.ateruKohoOf(shuriken, 0, -13, targets, mitooshi)
		expect(#mukou).toBe(1)
		expect(mukou[1].ref).toBe("B")
	end
)

test(
	"岩（#91 の限定再現と同じく、手前の相手と、同じ線の上の岩の向こうの相手）: 手裏剣打ちと衝撃波なら手前だけに当たり、"
		.. "岩が消えれば両方に当たる。前は岩があっても両方に当たった",
	function()
		-- 原点から北（-z）へ。手前 A は 5 先、岩の並び（z -16〜-8）の向こうの B は 19 先
		local iwa: Rakuseki.Narabi = { x = 0, z = -12, ux = 1, uz = 0, hu = 16, hv = 4 }
		local mitooshi = Rakuseki.mitooshiOf({ iwa }, nil)
		local o, kita = { x = 0, z = 0 }, { x = 0, z = -1 }
		local aite = { A = { x = 0, z = -5 }, B = { x = 0, z = -19 } }
		expect(mitooshi ~= nil).toBe(true)
		for _, id in { "Shurikenuchi", "Shogekiha" } do
			expect(ataruOf(id, o, kita, aite, mitooshi)).toEqual({ "A" })
			-- 岩が無ければ（並びが空なら見通しの関数も nil）、どちらにも当たる
			expect(ataruOf(id, o, kita, aite, Rakuseki.mitooshiOf({}, nil))).toEqual({ "A", "B" })
		end
		-- 前の版と同じく見通しを見ずに形だけで決めると、岩の向こうの B にも当たる
		local def = (Kata.get("Shurikenuchi", Config.Kata) :: Kata.Entry).def
		local shape = HitShape.fromDef(def.Hits[1].Shape, Config.Hitbox.Height)
		local origin: HitShape.Origin = { position = vector.create(0, 0, 0), look = vector.create(0, 0, -1) }
		local all = HitShape.query(shape, origin, {
			{ ref = "A", position = vector.create(0, 0, -5), radius = 1.5 },
			{ ref = "B", position = vector.create(0, 0, -19), radius = 1.5 },
		})
		expect(#all).toBe(2)
	end
)

-- 試験用ステージに道の障壁を置いたときの通れる範囲（MichiShohekiService が出撃したときに区画の目印から作る入力と同じ。
-- Zoen.spec の shikenHani と同じ作り方）
local function shikenHani(): MichiShoheki.TsukoHani
	local haichi = Haichi.get("Test") :: Haichi.Haichi
	local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
	local kyoten: { MichiShoheki.NyuryokuKyoten } = {}
	for _, item in haichi.kyoten do
		local ichi = mejirushi.kyoten[item.id]
		table.insert(kyoten, { id = item.id, x = ichi.x, z = ichi.z, sizeX = ichi.sizeX, sizeZ = ichi.sizeZ })
	end
	local tsunagari: { MichiShoheki.NyuryokuTsunagari } = {}
	for _, item in mejirushi.tsunagari do
		table.insert(tsunagari, { kyotenA = item.kyotenA, kyotenB = item.kyotenB, keiyuten = item.keiyuten })
	end
	local shutsugeki: { MichiShoheki.NyuryokuChiten } = {}
	for index, item in mejirushi.shutsugekiChiten or {} do
		table.insert(shutsugeki, { id = tostring(index), x = item.x, z = item.z })
	end
	local taihi: { MichiShoheki.NyuryokuChiten } = {}
	for _, item in mejirushi.taihiChiten or {} do
		table.insert(taihi, { id = item.id, x = item.x, z = item.z })
	end
	local rakuseki: { MichiShoheki.NyuryokuRakuseki } = {}
	for _, item in mejirushi.rakusekiChiten do
		table.insert(rakuseki, { id = item.id, kyotenA = item.kyotenA, kyotenB = item.kyotenB, x = item.x, z = item.z })
	end
	local hani = MichiShoheki.build({
		kyoten = kyoten,
		tsunagari = tsunagari,
		shutsugeki = shutsugeki,
		taihi = taihi,
		rakuseki = rakuseki,
	})
	expect(#hani.mondai).toBe(0)
	return hani
end

test(
	"道の壁: 道の障壁を置いた試験用ステージの味方本陣の北の門（x -20〜20）の東の岩壁（Iwakabe108）を挟んで、本陣の中の首領 (32, 229) から"
		.. "本陣の中の A (29, 227) と、同じ線の上の道の B (17, 219) へ出す衝撃波と手裏剣打ちは A だけに当たり、障壁を外せば両方に"
		.. "当たる。大地割り（遮られない型）は岩壁越しの道の B2 (17, 218) に (28, 226) から今までどおり当たる",
	function()
		local hani = shikenHani()
		local function kabe(ax: number, az: number, bx: number, bz: number): boolean
			return MichiShoheki.segmentClear(hani, ax, az, bx, bz, 0)
		end
		-- JoninKotaiService の mitooshiOf と同じ形（岩は無い）
		local mitooshi = Rakuseki.mitooshiOf({}, kabe) or kabe
		local p, a, b = { x = 32, z = 229 }, { x = 29, z = 227 }, { x = 17, z = 219 }
		for _, point in { p, a, b } do
			expect(MichiShoheki.contains(hani, point.x, point.z, 2)).toBe(true)
		end
		expect(kabe(p.x, p.z, a.x, a.z)).toBe(true)
		expect(kabe(p.x, p.z, b.x, b.z)).toBe(false)
		local look = { x = a.x - p.x, z = a.z - p.z }
		for _, id in { "Shogekiha", "Shurikenuchi" } do
			expect(ataruOf(id, p, look, { A = a, B = b }, mitooshi)).toEqual({ "A" })
			expect(ataruOf(id, p, look, { A = a, B = b }, nil)).toEqual({ "A", "B" })
		end
		local p2, b2 = { x = 28, z = 226 }, { x = 17, z = 218 }
		expect(kabe(p2.x, p2.z, b2.x, b2.z)).toBe(false)
		expect(ataruOf("Daichiwari", p2, { x = b2.x - p2.x, z = b2.z - p2.z }, { B2 = b2 }, mitooshi)).toEqual({ "B2" })
	end
)

test("飛び道具の届く長さは、遮られる型だけ見通しの境目までになる（#108）", function()
	-- x = 10 に壁がある
	local mitooshi = function(ax: number, _az: number, bx: number, _bz: number): boolean
		return (ax < 10) == (bx < 10)
	end
	local shuriken = (Kata.get("Shurikenuchi", Config.Kata) :: Kata.Entry).def
	local nagasa = Kata.todokuNagasaOf(shuriken, 0, 0, 1, 0, 30, mitooshi)
	expect(nagasa > 9.5 and nagasa < 10).toBe(true)
	-- 壁の無い向き・見通しを渡さないとき・遮られない型は長さのまま
	expect(Kata.todokuNagasaOf(shuriken, 0, 0, 0, 1, 30, mitooshi)).toBe(30)
	expect(Kata.todokuNagasaOf(shuriken, 0, 0, 1, 0, 30, nil)).toBe(30)
	local kesa = (Kata.get("Kesagiri", Config.Kata) :: Kata.Entry).def
	expect(Kata.todokuNagasaOf(kesa, 0, 0, 1, 0, 30, mitooshi)).toBe(30)
end)

local KARMA = (Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }).Karma

test(
	"カルマはカルマの型だけを選び、ほかのキャラクターの型の並びは変わらない（#108）",
	function()
		local ids = {}
		for _, entry in Kata.listOf(false, nil, "Karma") do
			table.insert(ids, entry.id)
			expect(entry.shuryo).toBe(false)
		end
		expect(ids).toEqual({
			"KarmaHitomi",
			"KarmaKama",
			"KarmaKeri",
			"KarmaMawashi",
			"KarmaMusou",
			"KarmaNage",
		})
		local ids2 = {}
		for _, entry in Kata.listOf(false, nil, "ShikenJonin1") do
			table.insert(ids2, entry.id)
		end
		expect(ids2).toEqual({ "Kesagiri", "Renzan", "Senpu", "Shurikenuchi" })
		expect((Kata.get("KarmaNage") :: Kata.Entry).def).toBe(KARMA.KarmaNage)
	end
)

test(
	"カルマの通常は 鎌→蹴り→薙ぎ の3段で、続きだけで出す蹴りは選ばれず、相手が間合いの外なら続かない（#108）",
	function()
		expect(KARMA.KarmaKama.Tsugi).toBe("KarmaKeri")
		expect(KARMA.KarmaKeri.Tsugi).toBe("KarmaNage")
		expect(KARMA.KarmaNage.Tsugi).toBe(nil)
		expect(KARMA.KarmaKeri.Weight).toBe(0)
		local keri = Kata.tsugiOf(KARMA.KarmaKama, 5) :: Kata.Entry
		expect(keri.id).toBe("KarmaKeri")
		expect(Kata.tsugiOf(KARMA.KarmaKama, KARMA.KarmaKeri.Maai + 1)).toBe(nil)
		expect(Kata.tsugiOf(KARMA.KarmaNage, 1)).toBe(nil)
		-- 続きは MaaiUchi を見ない（蹴りの後に近くの相手へ薙ぐ）
		expect((Kata.tsugiOf(KARMA.KarmaKeri, 2) :: Kata.Entry).id).toBe("KarmaNage")
	end
)

test(
	"近すぎる相手へ出さない型と、待っている型は選ばない。待ち時間が過ぎたら選ぶ（#108）",
	function()
		local entries = Kata.listOf(false, nil, "Karma")
		local function chosenAt(distance: number, machi: { [string]: number }?, now: number?): { [string]: boolean }
			local found: { [string]: boolean } = {}
			for roll = 0, 0.999, 0.01 do
				local id = Kata.choose(entries, distance, roll, machi, now)
				if id then
					found[id] = true
				end
			end
			return found
		end
		-- 近い: 瞳術と単独の薙ぎは出さず、続きだけの蹴りも出さない
		expect(chosenAt(5)).toEqual({ KarmaKama = true, KarmaMawashi = true, KarmaMusou = true })
		-- 中くらい: 瞳術・薙ぎ・回し・無双。鎌は届かない
		expect(chosenAt(10)).toEqual({ KarmaHitomi = true, KarmaMawashi = true, KarmaNage = true, KarmaMusou = true })
		-- 遠い: 瞳術だけ
		expect(chosenAt(20)).toEqual({ KarmaHitomi = true })
		expect(chosenAt(21)).toEqual({})
		-- 出た直後の個体は、HajimeMachi の型を選ばない（無双は 30 秒たってから）
		local machi = Kata.machiOf(entries, 100)
		expect(chosenAt(5, machi, 100)).toEqual({ KarmaKama = true })
		expect(chosenAt(5, machi, 130).KarmaMusou).toBe(true)
		expect(chosenAt(5, machi, 100 + KARMA.KarmaMawashi.HajimeMachi :: number)).toEqual({
			KarmaKama = true,
			KarmaMawashi = true,
		})
	end
)

test(
	"カルマの大技は、予兆が足元の範囲と同じ判定で、見てから範囲の外へ出られ、後隙が反撃の機会になる（#108 の仮の値）",
	function()
		-- プレイヤーで一番遅い歩く速さ
		local aruki = Config.Stats.Characters.KanaOni.WalkSpeed
		-- カルマの攻撃の速さ（基本の能力値の 1.2 倍。実際の時間はこれで割った後）
		local hayasa = Stats.npcBaseOf(false, "Karma").AttackSpeed
		for _, id in { "KarmaNage", "KarmaMawashi", "KarmaMusou" } do
			local def = KARMA[id]
			local timeline = Kata.timelineOf(def, hayasa)
			local shape = def.Hits[1].Shape :: any
			local deru = shape.Radius / aruki
			-- 範囲の真ん中から歩いて出られる予備動作（無双は 28 スタッドの中心から）
			expect(timeline.Startup >= deru * 0.9).toBe(true)
			-- 2026-11-03 のテストプレイで出られた 1 秒を、速くしても切らない
			expect(timeline.Startup >= 1 - 1e-6).toBe(true)
			expect(timeline.Recovery >= 0.9).toBe(true)
		end
		-- 無双は、距離 4 で攻撃の残り 0.5 秒と反応 0.3 秒を使ってから歩き出しても、最初の当たりの前に円の外へ出られる（#108 の PM判断
		-- 2026-11-03 09:06。テストプレイの金鬼で 1.99 秒）
		local musou = Kata.timelineOf(KARMA.KarmaMusou, hayasa)
		local musouHit = (musou.Hits :: { any })[1]
		local deruMade = 0.5 + 0.3 + (musouHit.Shape.Radius - 4) / aruki
		expect(deruMade < musou.Startup + (musouHit.Delay or 0)).toBe(true)
		-- PM判断の 2.4 秒の予兆を、速くしても切らない
		expect(musou.Startup >= 2.4 - 1e-6).toBe(true)
		-- 瞳術は細い扇なので横へ出る距離は短く、予備動作は 1 秒以上
		expect(Kata.timelineOf(KARMA.KarmaHitomi, hayasa).Startup >= 1 - 1e-6).toBe(true)
		-- 無双は普段もたまに選ばれる（重みと待ちは Hamari.spec.luau）。のけぞらない当たりで、受けながら歩いて出られる
		expect(KARMA.KarmaMusou.Machi :: number >= 40).toBe(true)
		expect(KARMA.KarmaMusou.Hits[1].Reaction).toBe("Flinch")
		expect(KARMA.KarmaMusou.Hits[1].Tsuranuku).toBe(true)
		expect((KARMA.KarmaMusou.Hits[1].Saigo :: any).Reaction).toBe("Knockback")
		-- 回す型は判定の終わりまで予兆を残す
		expect(KARMA.KarmaMawashi.YochoNokoru).toBe(true)
		expect(KARMA.KarmaMusou.YochoNokoru).toBe(true)
	end
)

local AUN = (Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }).Aun

test(
	"アウンは自分の型だけを出し、払い→返し→叩きつけと続き、大きい型は待ちで間を空ける（#108）",
	function()
		local ids: { string } = {}
		for _, entry in Kata.listOf(false, nil, "Aun") do
			table.insert(ids, entry.id)
		end
		table.sort(ids)
		expect(ids).toEqual({ "AunHarai", "AunKaeshi", "AunKyojin", "AunSenpu", "AunTataki" })
		expect(AUN.AunHarai.Tsugi).toBe("AunKaeshi")
		expect(AUN.AunKaeshi.Tsugi).toBe("AunTataki")
		expect(AUN.AunTataki.Tsugi).toBe(nil)
		expect(AUN.AunKaeshi.Weight).toBe(0)
		expect(AUN.AunSenpu.Machi ~= nil and AUN.AunKyojin.Machi ~= nil).toBe(true)
		-- 大きい型の後隙は、歩いて近づいて反撃できる長さ
		expect(AUN.AunKyojin.Recovery >= 2).toBe(true)
		expect(AUN.AunSenpu.Recovery >= 1).toBe(true)
		expect(AUN.AunTataki.Recovery >= 1).toBe(true)
	end
)

test("無双を除いた一覧には発動音の型だけが無く、抽選でも選ばれない（#108）", function()
	for id, kata in Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } } do
		local list = Kata.listOf(id == "Atoza", nil, id)
		local nashi = Kata.musouNashi(list)
		local musou = 0
		for _, def in kata do
			if def.MusouHatsudo then
				musou += 1
			end
		end
		expect(musou).toBe(1)
		expect(#nashi).toBe(#list - 1)
		for _, entry in nashi do
			expect(entry.def.MusouHatsudo).toBe(nil)
		end
		for roll = 0, 0.99, 0.01 do
			local kataId = Kata.choose(nashi, 0, roll) :: string
			expect(kata[kataId].MusouHatsudo).toBe(nil)
		end
	end
end)

local ATOZA = (Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }).Atoza

test(
	"アトザは自分の型だけを出し、払い→斬り上げ→叩き下ろしと続き、大きい型は待ちで間を空ける（#108）",
	function()
		local ids: { string } = {}
		for _, entry in Kata.listOf(true, nil, "Atoza") do
			table.insert(ids, entry.id)
		end
		table.sort(ids)
		expect(ids).toEqual({
			"AtozaHarai",
			"AtozaJiwari",
			"AtozaKachiage",
			"AtozaOmagatoki",
			"AtozaShogeki",
			"AtozaTataki",
		})
		expect(ATOZA.AtozaHarai.Tsugi).toBe("AtozaKachiage")
		expect(ATOZA.AtozaKachiage.Tsugi).toBe("AtozaTataki")
		expect(ATOZA.AtozaTataki.Tsugi).toBe(nil)
		expect(ATOZA.AtozaKachiage.Weight).toBe(0)
		for _, id in { "AtozaJiwari", "AtozaShogeki", "AtozaOmagatoki" } do
			expect(ATOZA[id].Machi ~= nil and ATOZA[id].Taeru).toBe(true)
		end
		-- 大きい型の後隙は、歩いて近づいて反撃できる長さ
		expect(ATOZA.AtozaOmagatoki.Recovery >= 2).toBe(true)
		expect(ATOZA.AtozaJiwari.Recovery >= 1).toBe(true)
		expect(ATOZA.AtozaShogeki.Recovery >= 1).toBe(true)
		expect(ATOZA.AtozaTataki.Recovery >= 1).toBe(true)
	end
)

test(
	"逢魔刻の輪は、どの段も見通せない相手を当てる候補から除き、見通せる相手はそのまま（#108 の PM判断 2026-11-05 07:30）",
	function()
		local def = ATOZA.AtozaOmagatoki
		expect(Kata.saegirareru(def)).toBe(true)
		-- 内・中・外の輪それぞれの中に 1 人ずつ。x 2 の線で切れた向こう側と、同じ側に立つ
		local function mitooshi(ax: number, _az: number, bx: number, _bz: number): boolean
			return (ax > 2) == (bx > 2)
		end
		for _, hit in def.Hits do
			local shape = hit.Shape
			local dist = ((shape.Inner or 0) + (shape.Radius :: number)) / 2
			local origin = { position = vector.create(0, 0, 0), look = vector.create(0, 0, -1) }
			local katachi = HitShape.fromDef(shape, Config.Hitbox.Height)
			local mukou = { ref = "Mukou", position = vector.create(dist, 0, 0), radius = 1.5 }
			local onaji = { ref = "Onaji", position = vector.create(-dist, 0, 0), radius = 1.5 }
			local koho = Kata.ateruKohoOf(def, 0, 0, { mukou, onaji }, mitooshi)
			local atari = HitShape.query(katachi, origin, koho)
			expect(#atari).toBe(1)
			expect(atari[1].ref).toBe("Onaji")
			-- 壁が無ければ両方に当たる
			expect(#HitShape.query(katachi, origin, Kata.ateruKohoOf(def, 0, 0, { mukou, onaji }, nil))).toBe(2)
		end
	end
)

test("逢魔刻の輪はすき間なく外へ広がり、判定の終わりまでに全部出る（#108）", function()
	local def = ATOZA.AtozaOmagatoki
	expect(#def.Hits).toBe(3)
	local mae = 0
	local okure = 0
	for _, hit in def.Hits do
		local shape = hit.Shape
		expect(shape.Kind).toBe("Ring")
		expect(shape.Inner or 0).toBe(mae)
		mae = shape.Radius :: number
		local delay = hit.Delay or 0
		expect(delay >= okure).toBe(true)
		okure = delay
	end
	expect(okure < def.Active).toBe(true)
	expect(def.YochoNokoru == true and def.YochoKieru == true and def.Hosoku ~= nil and def.Omagatoki == true).toBe(
		true
	)
end)

test(
	"逢魔刻は、見てから避けられる。攻撃の残りと反応の後に最初の輪を出られ、輪の間隔で次の輪の外へ歩ける（#108）",
	function()
		local def = ATOZA.AtozaOmagatoki
		-- 型の秒は攻撃の速さで割って出る（首領は 1.44。#108 の PM判断 2026-11-04 20:48）
		local hayasa = Config.Stats.Shuryo.AttackSpeed
		-- 一番遅い金鬼の歩く速さ 22、攻撃の残り 0.5 秒、反応 0.3 秒、体の半径は余裕を見て 2
		local aruki, nokori, hanno, karada = 22, 0.5, 0.3, 2
		local hits = def.Hits
		-- 間合いの一番近い 5 スタッドから、最初の輪の外へ
		local radius1 = hits[1].Shape.Radius :: number
		expect(nokori + hanno + (radius1 - 5 + karada) / aruki < def.YobiDosa / hayasa).toBe(true)
		-- 次の輪の真ん中に立っていても、波が通ってからの反応の後に、その輪の内か外へ出られる
		for index = 2, #hits do
			local shape = hits[index].Shape
			local kankaku = ((hits[index].Delay or 0) - (hits[index - 1].Delay or 0)) / hayasa
			local haba = (shape.Radius :: number) - (shape.Inner :: number)
			expect(hanno + (haba / 2 + karada) / aruki < kankaku).toBe(true)
		end
	end
)

test(
	"地割りも、攻撃の速さで割った後の予兆で、反応の後に円の外へ歩いて出られる（#108）",
	function()
		local radius = ATOZA.AtozaJiwari.Hits[1].Shape.Radius :: number
		expect(0.3 + (radius - 5 + 2) / 22 < ATOZA.AtozaJiwari.YobiDosa / Config.Stats.Shuryo.AttackSpeed).toBe(true)
	end
)

test(
	"首領の攻撃の速さ 1.44 で割っても、見てから避ける型の予兆と逢魔刻の秒は能力の変更の前の長さのまま（#108）",
	function()
		local hayasa = Config.Stats.Shuryo.AttackSpeed
		expect(hayasa).toBe(1.44)
		local shuryo = Config.Kata.Shuryo
		for _, case in
			{
				{ def = ATOZA.AtozaTataki, yobi = 1 },
				{ def = ATOZA.AtozaJiwari, yobi = 1.2 },
				{ def = ATOZA.AtozaShogeki, yobi = 1 },
				{ def = ATOZA.AtozaOmagatoki, yobi = 1.8 },
				{ def = shuryo.Daichiwari, yobi = 1.2 },
				{ def = shuryo.Shogekiha, yobi = 0.9 },
			}
		do
			expect(Kata.timelineOf(case.def, hayasa).Startup).toBeNear(case.yobi, 1e-9)
		end
		-- 逢魔刻は発動の後の隙と輪の間隔も今までの長さ
		local omagatoki = Kata.timelineOf(ATOZA.AtozaOmagatoki, hayasa)
		expect(omagatoki.Active).toBeNear(1.9, 1e-9)
		expect(omagatoki.Recovery).toBeNear(2, 1e-9)
		expect((ATOZA.AtozaOmagatoki.Hits[2].Delay :: number) / hayasa).toBeNear(0.9, 1e-9)
		-- 普段の払いは速くなる
		expect(Kata.timelineOf(ATOZA.AtozaHarai, hayasa).Startup < ATOZA.AtozaHarai.YobiDosa).toBe(true)
	end
)

test(
	"逢魔刻は 3 段で、3 段目だけ吹き飛ばし、威力の合計は今までの 1 回分のまま（#108 の PM判断 2026-11-04 22:45）",
	function()
		local def = ATOZA.AtozaOmagatoki
		local goukei = 0
		for index, hit in def.Hits do
			goukei += hit.Power
			expect(hit.Power).toBeNear(0.4, 1e-9)
			if index < #def.Hits then
				expect(hit.Reaction).toBe("Flinch")
				expect(hit.Tsuranuku).toBe(true)
				expect(hit.Futtobi).toBe(nil)
			else
				expect(hit.Reaction).toBe("Knockback")
				expect(hit.Futtobi).toBe(true)
			end
		end
		expect(goukei).toBeNear(1.2, 1e-9)
	end
)

test("連続の型は、当たって動けなくなった相手だけ捕まえる（#108）", function()
	expect(Kata.hosokuSuruka("Hit", "Flinch")).toBe(true)
	-- 避けた・無敵・防いだ・鬼神化で踏ん張った・吹き飛ばした相手は捕まえない
	expect(Kata.hosokuSuruka(nil, nil)).toBe(false)
	expect(Kata.hosokuSuruka("Invulnerable", nil)).toBe(false)
	expect(Kata.hosokuSuruka("Guard", "GuardHit")).toBe(false)
	expect(Kata.hosokuSuruka("Hit", nil)).toBe(false)
	expect(Kata.hosokuSuruka("Hit", "Down")).toBe(false)
end)

test(
	"連続の型で動けない秒は、次の判定まで届き、攻撃の速さが変わっても合う。最後の判定とほかの型は無い（#108）",
	function()
		local def = ATOZA.AtozaOmagatoki
		local hosoku = def.Hosoku :: Config.HosokuDef
		-- 首領の 1.44 と、兵站切断の 0.8 倍
		for _, hayasa in { Config.Stats.Shuryo.AttackSpeed, Config.Stats.Shuryo.AttackSpeed * 0.8 } do
			local hits = ActionState.hits(Kata.timelineOf(def, hayasa))
			expect(#hits).toBe(3)
			for index = 1, 2 do
				local kosoku = Kata.kosokuOf(def, hits, index) :: number
				expect(hits[index].at + kosoku >= hits[index + 1].at).toBe(true)
				expect(hits[index].at + kosoku).toBeNear(hits[index + 1].at + hosoku.Yoyu, 1e-9)
			end
			expect(Kata.kosokuOf(def, hits, 3)).toBe(nil)
		end
		-- 輪の間隔 0.9 秒でのけぞりの 0.35 秒より長く止める
		local hits = ActionState.hits(Kata.timelineOf(def, Config.Stats.Shuryo.AttackSpeed))
		expect((Kata.kosokuOf(def, hits, 1) :: number) > ActionState.duration(Config.Action.Flinch)).toBe(true)
		local futsu = ActionState.hits(Kata.timelineOf(KARMA.KarmaMusou))
		expect(Kata.kosokuOf(KARMA.KarmaMusou, futsu, 1)).toBe(nil)
	end
)

-- 逢魔刻の 3 段を、受ける側の条件で流す。反応は Damage.resolve、捕まえるかは Kata.hosokuKimeru（JoninKotaiService と同じ関数）。
-- 形に入るか捕まっていれば当たる、という回し方はここで書いたもの。実際の当たりの順は Issue の Studio の表で確かめる。
-- kumi の wa は段ごとに形の中にいるか、kishin は段ごとに鬼神化しているか。段ごとの反応を返す
local function omagatokiWoNagasu(wa: { boolean }, kishin: { boolean }): { { index: number, outcome: Damage.Outcome } }
	local def = ATOZA.AtozaOmagatoki
	local hits = ActionState.hits(Kata.timelineOf(def, Config.Stats.Shuryo.AttackSpeed))
	local kekka = {}
	local tsukamaeta = false
	local ORIGIN = vector.create(0, 0, 0)
	for index, hit in def.Hits do
		if not (wa[index] or tsukamaeta) then
			tsukamaeta = false
			continue
		end
		local attack: Damage.Attack = {
			origin = ORIGIN,
			power = hit.Power,
			reaction = hit.Reaction,
			tsuranuku = hit.Tsuranuku,
			kosoku = Kata.kosokuOf(def, hits, index),
			futtobi = if hit.Futtobi then hit.Knockback else nil,
		}
		local defender: Damage.Defender = {
			startedAt = 0,
			defense = 10,
			forceField = false,
			invulnerableUntil = 0,
			flinchImmuneUntil = 0,
			noFlinch = kishin[index],
			position = vector.create(0, 0, 6),
			facing = vector.create(0, 0, -1),
		}
		local outcome = Damage.resolve(defender, attack, 10)
		table.insert(kekka, { index = index, outcome = outcome })
		tsukamaeta = Kata.hosokuKimeru(attack.kosoku ~= nil, tsukamaeta, outcome.result, outcome.action) == "Tsukamu"
	end
	return kekka
end

test(
	"逢魔刻は普通の相手を内の輪から 3 段続けて吹き飛ばす。鬼神化は内の輪で捕まらず、3 段目の輪に入れば飛ぶ（#108 の PM判断 2026-11-05 15:45）",
	function()
		local F, T = false, true
		-- 普通の相手は 1 段目で捕まり、形の外でも 3 段受けて飛ぶ
		local tsujo = omagatokiWoNagasu({ T, F, F }, { F, F, F })
		expect(#tsujo).toBe(3)
		expect(tsujo[1].outcome.action).toBe("Flinch")
		expect(tsujo[2].outcome.action).toBe("Flinch")
		expect(tsujo[3].outcome.action).toBe("Down")
		expect(tsujo[3].outcome.futtobi ~= nil).toBe(true)
		-- 鬼神化は内の輪の 1 段目を踏ん張る。被害は入り、捕まらないので後の段は当たらない
		local uchi = omagatokiWoNagasu({ T, F, F }, { T, T, T })
		expect(#uchi).toBe(1)
		expect(uchi[1].outcome.funbari).toBe(true)
		expect(uchi[1].outcome.action).toBe(nil)
		expect(uchi[1].outcome.amount > 0).toBe(true)
		-- 鬼神化でも後の輪に入れば、その段だけ受ける
		local naka = omagatokiWoNagasu({ T, T, F }, { T, T, T })
		expect(#naka).toBe(2)
		expect(naka[2].index).toBe(2)
		expect(naka[2].outcome.funbari).toBe(true)
		-- 鬼神化でも 3 段目が当たれば吹き飛ぶ（無双を完全に消さない）
		local soto = omagatokiWoNagasu({ F, F, T }, { T, T, T })
		expect(#soto).toBe(1)
		expect(soto[1].index).toBe(3)
		expect(soto[1].outcome.action).toBe("Down")
		expect(soto[1].outcome.futtobi ~= nil).toBe(true)
	end
)

test(
	"逢魔刻の途中で鬼神化が切れたら、切れた後の段からは普通の相手と同じ決まりで捕まえる（#108 の PM判断 2026-11-05 15:45）",
	function()
		local F, T = false, true
		-- 1 段目を踏ん張ってから切れ、内の輪に立ったまま。後の段の形に入らないので何も増えない
		local nokoru = omagatokiWoNagasu({ T, F, F }, { T, F, F })
		expect(#nokoru).toBe(1)
		expect(nokoru[1].index).toBe(1)
		-- 切れた後に 2 段目の輪へ入ると、そこで捕まって 3 段目まで受ける。1 段目は 1 度きり
		local hairu = omagatokiWoNagasu({ T, T, F }, { T, F, F })
		expect(#hairu).toBe(3)
		expect(hairu[1].outcome.funbari).toBe(true)
		expect(hairu[2].outcome.action).toBe("Flinch")
		expect(hairu[3].outcome.action).toBe("Down")
	end
)

test(
	"連続の型は、のけぞった相手だけ捕まえ、踏ん張りと無敵は捕まえず、捕まっていれば放す（#108）",
	function()
		-- のけぞった相手は、次の判定があるときだけ捕まえる
		expect(Kata.hosokuKimeru(true, false, "Hit", "Flinch")).toBe("Tsukamu")
		expect(Kata.hosokuKimeru(true, true, "Hit", "Flinch")).toBe("Tsukamu")
		expect(Kata.hosokuKimeru(false, false, "Hit", "Flinch")).toBe(nil)
		-- 鬼神化の踏ん張り（反応なし）と無敵は捕まえない
		expect(Kata.hosokuKimeru(true, false, "Hit", nil)).toBe(nil)
		expect(Kata.hosokuKimeru(true, false, "Invulnerable", nil)).toBe(nil)
		expect(Kata.hosokuKimeru(true, false, "Guard", "GuardHit")).toBe(nil)
		-- 捕まえていた相手が踏ん張るか無敵で受けたら放す。最後の段ののけぞりも放す
		expect(Kata.hosokuKimeru(true, true, "Hit", nil)).toBe("Hanasu")
		expect(Kata.hosokuKimeru(true, true, "Invulnerable", nil)).toBe("Hanasu")
		expect(Kata.hosokuKimeru(false, true, "Hit", "Flinch")).toBe("Hanasu")
		-- 締めの当たりで飛んだ相手は覚えから消すだけ
		expect(Kata.hosokuKimeru(false, true, "Hit", "Down")).toBe("Wasureru")
	end
)

test("捕まえた相手へは、範囲の中で見通せるときだけ当て続ける（#108）", function()
	local hosoku = ATOZA.AtozaOmagatoki.Hosoku :: Config.HosokuDef
	-- 範囲は一番外の輪と同じ
	local hits = ATOZA.AtozaOmagatoki.Hits
	expect(hits[#hits].Shape.Radius).toBe(hosoku.Radius)
	expect(hits[#hits].Shape.Height).toBe(hosoku.Height)
	local origin = vector.create(0, 3, 0)
	local function target(x: number, y: number?): HitShape.Target<string>
		return { ref = "A", position = vector.create(x, y or 3, 0), radius = 1 }
	end
	expect(Kata.hosokuTodoku(hosoku, origin, target(5))).toBe(true)
	expect(Kata.hosokuTodoku(hosoku, origin, target(36))).toBe(true)
	expect(Kata.hosokuTodoku(hosoku, origin, target(38))).toBe(false)
	-- 高さの外
	expect(Kata.hosokuTodoku(hosoku, origin, target(5, 40))).toBe(false)
	-- 壁の向こう
	local function mienai(): boolean
		return false
	end
	local function mieru(): boolean
		return true
	end
	expect(Kata.hosokuTodoku(hosoku, origin, target(5), mienai)).toBe(false)
	expect(Kata.hosokuTodoku(hosoku, origin, target(5), mieru)).toBe(true)
end)
