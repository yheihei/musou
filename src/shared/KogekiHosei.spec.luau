--!strict
local Config = require("./Config")
local KogekiHosei = require("./KogekiHosei")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- PM判断の仮値（発生前 ±20 度、振り始めてから追加 ±10 度、横は1段 0.5 スタッド）
local STEER: KogekiHosei.Steer = { TurnBefore = 20, TurnAfter = 10, TurnSpeed = 400, Side = 0.5 }
local DT = 1 / 60

-- yaw の向きの入力（大きさ 1）
local function toward(yaw: number): KogekiHosei.Input
	local x, z = KogekiHosei.lookOf(yaw)
	return { x = x, z = z }
end

-- 段の始めの向きから見て右へ degrees 度の入力
local function rightOf(base: number, degrees: number): KogekiHosei.Input
	return toward(base - degrees)
end

-- seconds 秒、同じ入力で進めた状態と、横の速さ × 秒の和を返す
local function run(
	state: KogekiHosei.State,
	steer: KogekiHosei.Steer,
	seconds: number,
	input: KogekiHosei.Input?
): (KogekiHosei.State, number)
	local moved = 0
	local steps = math.round(seconds / DT)
	for _ = 1, steps do
		local side
		state, side = KogekiHosei.update(state, steer, DT, input)
		moved += side * DT
	end
	return state, moved
end

test("向きは CFrame.Angles(0, yaw, 0) と同じ（0 で -Z、90 で -X、右は look を右へ 90 度）", function()
	local x, z = KogekiHosei.lookOf(0)
	expect(x).toBeNear(0)
	expect(z).toBeNear(-1)
	x, z = KogekiHosei.lookOf(90)
	expect(x).toBeNear(-1)
	expect(z).toBeNear(0)
	local rx, rz = KogekiHosei.rightOf(0)
	expect(rx).toBeNear(1)
	expect(rz).toBeNear(0)
	expect(KogekiHosei.yawOf(-1, 0)).toBeNear(90)
	expect(KogekiHosei.yawOf(0, 1)).toBeNear(180)
end)

test("角度の差は (-180, 180] に収める", function()
	expect(KogekiHosei.angleDiff(170, -170)).toBeNear(-20)
	expect(KogekiHosei.angleDiff(-170, 170)).toBeNear(20)
	expect(KogekiHosei.angleDiff(180, 0)).toBeNear(180)
	expect(KogekiHosei.angleDiff(-180, 0)).toBeNear(180)
	expect(KogekiHosei.angleDiff(30, 400)).toBeNear(-10)
end)

test(
	"段の始めに方向を入れていれば、その向きへ選び直す（次の段の始めでも同じ）",
	function()
		local state = KogekiHosei.start(0, toward(-120), 0.06, 0.08)
		expect(state.yaw).toBeNear(-120)
		expect(state.base).toBeNear(-120)
		local reselect = KogekiHosei.turned(state)
		-- 右回りに 120 度
		expect(reselect).toBeNear(120)
		-- 次の段は、前の段の終わりの向きから選び直す
		local nextStep = KogekiHosei.start(state.yaw, toward(90), 0.06, 0.08)
		expect(nextStep.yaw).toBeNear(90)
	end
)

test("段の始めに方向を入れていなければ、それまでの向きのまま", function()
	local state = KogekiHosei.start(35, nil, 0.06, 0.08)
	expect(state.yaw).toBeNear(35)
	state = KogekiHosei.start(35, { x = 0.2, z = 0.1 }, 0.06, 0.08)
	expect(state.yaw).toBeNear(35)
end)

test("発生の前は段の始めの向きから TurnBefore 度までしか回らない", function()
	local state = KogekiHosei.start(0, nil, 0.2, 0.1)
	-- 真右へ入れ続ける
	state = run(state, STEER, 0.2, rightOf(0, 90))
	expect(state.swing == nil).toBe(true)
	expect(state.yaw).toBeNear(-20)
	local _, before = KogekiHosei.turned(state)
	expect(before).toBeNear(20)
end)

test(
	"振り始めてからは、振り始めの向きからさらに TurnAfter 度まで（合わせて 30 度）",
	function()
		local state = KogekiHosei.start(0, nil, 0.2, 0.1)
		state = run(state, STEER, 0.3, rightOf(0, 90))
		expect(state.yaw).toBeNear(-30)
		local _, before, after = KogekiHosei.turned(state)
		expect(before).toBeNear(20)
		expect(after).toBeNear(10)
	end
)

test("1フレームに回る量は TurnSpeed × dt まで（滑らかに回る）", function()
	local state = KogekiHosei.start(0, nil, 0.2, 0.1)
	local previous = state.yaw
	for _ = 1, 18 do
		state = KogekiHosei.update(state, STEER, DT, rightOf(0, 90))
		expect(math.abs(KogekiHosei.angleDiff(state.yaw, previous)) <= STEER.TurnSpeed * DT + 1e-9).toBe(true)
		previous = state.yaw
	end
end)

test("入力の方向が上限の内側なら、その向きで止まる", function()
	local state = KogekiHosei.start(0, nil, 0.2, 0.1)
	state = run(state, STEER, 0.2, rightOf(0, 12))
	expect(state.yaw).toBeNear(-12)
	-- 左へ入れ直すと戻る
	state = KogekiHosei.start(0, nil, 0.2, 0.1)
	state = run(state, STEER, 0.1, rightOf(0, -8))
	expect(state.yaw).toBeNear(8)
end)

test("持続が終わった後（硬直）は回らず、横にも動かない", function()
	local state = KogekiHosei.start(0, nil, 0.06, 0.08)
	state = run(state, STEER, 0.2, nil)
	expect(KogekiHosei.isOver(state)).toBe(true)
	local after, side = KogekiHosei.update(state, STEER, DT, rightOf(0, 90))
	expect(after.yaw).toBeNear(0)
	expect(side).toBe(0)
end)

test("方向を入れていなければ向きは変わらず、横にも動かない", function()
	local state = KogekiHosei.start(10, nil, 0.06, 0.08)
	local moved
	state, moved = run(state, STEER, 0.14, nil)
	expect(state.yaw).toBeNear(10)
	expect(moved).toBe(0)
	expect(state.sideUsed).toBe(0)
end)

test("真横いっぱいに入れ続けると、持続の終わりでちょうど Side 動く", function()
	-- 向きを回さなければ、入力はずっと真横
	local noTurn = table.clone(STEER)
	noTurn.TurnBefore = 0
	noTurn.TurnAfter = 0
	local state = KogekiHosei.start(0, nil, 0.06, 0.08)
	local moved
	state, moved = run(state, noTurn, 0.5, rightOf(0, 90))
	expect(moved).toBeNear(STEER.Side)
	expect(state.sideUsed).toBeNear(STEER.Side)
end)

test(
	"向きが入力の方へ回ると横の成分が減り、横に動く量は Side より少し少ない",
	function()
		local state = KogekiHosei.start(0, nil, 0.06, 0.08)
		local moved
		state, moved = run(state, STEER, 0.5, rightOf(0, 90))
		expect(moved > 0.4).toBe(true)
		expect(moved <= STEER.Side + 1e-9).toBe(true)
		expect(state.sideUsed <= STEER.Side + 1e-9).toBe(true)
	end
)

test("左右に振っても、横に動かした量の1段の合計は Side まで", function()
	local state = KogekiHosei.start(0, nil, 0.3, 0.3)
	local total = 0
	for index = 1, 36 do
		local side
		state, side = KogekiHosei.update(state, STEER, DT, rightOf(0, if index % 2 == 0 then 90 else -90))
		total += math.abs(side) * DT
	end
	expect(total <= STEER.Side + 1e-9).toBe(true)
	expect(state.sideUsed).toBeNear(total)
end)

test("持続の終わりをまたぐフレームは、残りの秒の割合（share）だけ動かす", function()
	local state = KogekiHosei.start(0, nil, 0.06, 0.08)
	local _, _, share = KogekiHosei.update(state, STEER, DT, rightOf(0, 90))
	expect(share).toBe(1)
	-- 1回で持続の終わりを越える長いフレーム
	local side
	state, side, share = KogekiHosei.update(state, STEER, 0.5, rightOf(0, 90))
	expect(share).toBeNear(0.14 / 0.5)
	expect(side * 0.5).toBeNear(state.sideUsed)
	expect(side * 0.5 <= STEER.Side + 1e-9).toBe(true)
	expect(KogekiHosei.isOver(state)).toBe(true)
	local _, more, after = KogekiHosei.update(state, STEER, DT, rightOf(0, 90))
	expect(more).toBe(0)
	expect(after).toBe(0)
end)

test(
	"前進の量は、フレームの長さによらず Advance（share を掛けた速さ × dt の和）",
	function()
		local speed = 1.5 / 0.14
		for _, hz in { 60, 15, 7 } do
			local state = KogekiHosei.start(0, nil, 0.06, 0.08)
			local advanced = 0
			while not KogekiHosei.isOver(state) do
				local next, _, share = KogekiHosei.update(state, STEER, 1 / hz, nil)
				state = next
				advanced += speed * share / hz
			end
			expect(advanced).toBeNear(1.5, 1e-6)
		end
	end
)

test("AdvanceFrom より前は進まず、そこから持続の終わりまでで Advance 進む", function()
	local speed = 3 / (0.625 - 0.3)
	for _, hz in { 60, 15, 7 } do
		local state = KogekiHosei.start(0, nil, 0.5, 0.125, 0.3)
		local advanced = 0
		local before = 0
		while not KogekiHosei.isOver(state) do
			local elapsed = state.elapsed
			local next, _, share = KogekiHosei.update(state, STEER, 1 / hz, nil)
			state = next
			advanced += speed * share / hz
			if elapsed + 1 / hz <= 0.3 then
				before += share
			end
		end
		expect(before).toBe(0)
		expect(advanced).toBeNear(3, 1e-6)
	end
end)

test("AdvanceFrom の前も、横の調整と向きの補正は効く", function()
	local state = KogekiHosei.start(0, nil, 0.5, 0.125, 0.3)
	local _, side, share = KogekiHosei.update(state, STEER, 0.1, rightOf(0, 90))
	expect(share).toBe(0)
	expect(side > 0).toBe(true)
end)

test("踏み込みは前の道の一番近い相手の手前で止まる", function()
	local fumikomi = { Tomari = 2.5, Haba = 4 }
	local function at(x: number, z: number, radius: number?)
		return { position = vector.create(x, 0, z), radius = radius }
	end
	-- 北（-z）を向いて原点に立つ
	local function of(targets)
		return KogekiHosei.fumikomiOf(3, 0, 0, 0, -1, targets, fumikomi)
	end
	expect(of({})).toBe(3)
	expect(of({ at(0, -20) })).toBe(3)
	-- 体の半径の分だけ手前で止まる
	expect(of({ at(0, -5) })).toBeNear(2.5)
	expect(of({ at(0, -5, 1) })).toBeNear(1.5)
	-- 一番近い相手で止まる
	expect(of({ at(0, -5), at(1, -4) })).toBeNear(1.5)
	-- 手前より近ければ進まない（後ろへは下がらない）
	expect(of({ at(0, -1) })).toBe(0)
	-- 後ろと横の相手は見ない
	expect(of({ at(0, 1) })).toBe(3)
	expect(of({ at(4.5, -3) })).toBe(3)
	expect(of({ at(4.5, -3, 1) })).toBeNear(0)
end)

test("左へ入れると横の速さは負（右が正）", function()
	local state = KogekiHosei.start(0, nil, 0.06, 0.08)
	local _, side = KogekiHosei.update(state, STEER, DT, rightOf(0, -90))
	expect(side < 0).toBe(true)
end)

test("Side が 0（その場で止まる段）なら横に動かないが、向きは補正する", function()
	local fixed = table.clone(STEER)
	fixed.Side = 0
	local state = KogekiHosei.start(0, nil, 0.08, 0.1)
	local moved
	state, moved = run(state, fixed, 0.18, rightOf(0, 90))
	expect(moved).toBe(0)
	expect(state.yaw).toBeNear(-30)
end)

test("前進は今の向きへ、横の速さは右へ足す", function()
	local x, z = KogekiHosei.velocity(0, 10, 0)
	expect(x).toBeNear(0)
	expect(z).toBeNear(-10)
	x, z = KogekiHosei.velocity(-20, 10, 0)
	local lx, lz = KogekiHosei.lookOf(-20)
	expect(x).toBeNear(lx * 10)
	expect(z).toBeNear(lz * 10)
	x, z = KogekiHosei.velocity(0, 10, 2)
	expect(x).toBeNear(2)
	expect(z).toBeNear(-10)
end)

test(
	"段の補正の値は、段の Steer があればそれ、無ければ武器種の Steer。その場で止まる段は横の調整をしない",
	function()
		local katana = Config.Bukishu.Katana
		expect(KogekiHosei.steerOf(katana, katana.Attack[1])).toEqual(katana.Steer)
		local own: Config.ActionTimeline = table.clone(katana.Attack[1])
		own.Steer = { TurnBefore = 5, TurnAfter = 5, TurnSpeed = 100, Side = 1 }
		expect(KogekiHosei.steerOf(katana, own).Side).toBe(1)
		local shuriken = Config.Bukishu.Shuriken
		local throw = shuriken.Attack[3]
		expect(throw.InPlace).toBe(true)
		local steer = KogekiHosei.steerOf(shuriken, throw)
		expect(steer.Side).toBe(0)
		expect(steer.TurnBefore).toBe(shuriken.Steer.TurnBefore)
		-- 武器種の値は書き換えない
		expect(shuriken.Steer.Side).toBe(0.5)
	end
)

-- 武器種ごとの地上の攻撃（通常攻撃の段とチャージ攻撃）の段を、名前（Attack 3・ChargeKogeki 4 など）と組にして並べる
local function groundSteps(): { { name: string, bukishu: Config.BukishuDef, timeline: Config.ActionTimeline } }
	local list = {}
	local sets: { [string]: Config.BukishuDef } =
		{ Shuriken = Config.Bukishu.Shuriken, Katana = Config.Bukishu.Katana, Zanbato = Config.Bukishu.Zanbato }
	for bukishuName, bukishu in sets do
		for group, steps in { Attack = bukishu.Attack, ChargeKogeki = bukishu.ChargeKogeki } do
			for index, timeline in steps do
				table.insert(list, { name = `{bukishuName} {group} {index}`, bukishu = bukishu, timeline = timeline })
			end
		end
	end
	return list
end

test(
	"押し戻しの倍率（Oshi）は、のけぞりの判定にだけ付き、下忍が 2.5 スタッドまで（#141）",
	function()
		local wrong = {}
		for _, step in groundSteps() do
			for _, hit in step.timeline.Hits or {} do
				if hit.Oshi and (hit.Reaction ~= "Flinch" or hit.Oshi * Config.EnemyReaction.FlinchPush > 2.5) then
					table.insert(wrong, step.name)
				end
			end
		end
		expect(wrong).toEqual({})
	end
)

test("地上の攻撃のその場で止まる段（InPlace）は、前進（Advance）が 0", function()
	local wrong = {}
	for _, step in groundSteps() do
		if step.timeline.InPlace and step.timeline.Advance ~= 0 then
			table.insert(wrong, step.name)
		end
	end
	expect(wrong).toEqual({})
end)

test("手裏剣を投げる段（判定が直線だけの段）は、その場で止まる", function()
	local wrong = {}
	for _, step in groundSteps() do
		local hits = step.timeline.Hits or {}
		local throws = #hits > 0
		for _, hit in hits do
			if hit.Shape.Kind ~= "Line" then
				throws = false
			end
		end
		if throws and not step.timeline.InPlace then
			table.insert(wrong, step.name)
		end
	end
	expect(wrong).toEqual({})
end)

test("向きの補正の値は、回せる角度が 0〜90 度、回す速さが正、横の量が 0 以上", function()
	local function valid(steer: KogekiHosei.Steer): boolean
		return steer.TurnBefore >= 0
			and steer.TurnBefore <= 90
			and steer.TurnAfter >= 0
			and steer.TurnAfter <= 90
			and steer.TurnSpeed > 0
			and steer.Side >= 0
	end
	local wrong = {}
	for _, step in groundSteps() do
		if not valid(KogekiHosei.steerOf(step.bukishu, step.timeline)) then
			table.insert(wrong, step.name)
		end
	end
	expect(wrong).toEqual({})
end)

test("方向の入力の向きは、入れていなければ nil", function()
	expect(KogekiHosei.inputYawOf(toward(-90)) :: number).toBeNear(-90)
	expect(KogekiHosei.inputYawOf({ x = 0.2, z = 0.1 })).toBe(nil)
	expect(KogekiHosei.inputYawOf(nil)).toBe(nil)
end)

test(
	"当たりの向きは、届いた向きが段の始めの向きから TurnBefore + TurnAfter 度の中ならそれ、外なら段の始めの向き",
	function()
		local range = STEER.TurnBefore + STEER.TurnAfter
		-- 補正が届いている（右へ 30 度まで）
		expect(KogekiHosei.hitYaw(-90, -120, range)).toBeNear(-120)
		expect(KogekiHosei.hitYaw(-90, -65, range)).toBeNear(-65)
		-- 段の始めの向き直し（-Z から真右）がまだ届いていない
		expect(KogekiHosei.hitYaw(-90, 0, range)).toBeNear(-90)
		-- 角度の差は一周をまたいでも測る
		expect(KogekiHosei.hitYaw(170, -170, range)).toBeNear(-170)
		-- 方向を入れずに出した段は、届いた向きのまま
		expect(KogekiHosei.hitYaw(nil, 135, range)).toBeNear(135)
	end
)
