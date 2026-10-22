--!strict
local Fumikomi = require("./Fumikomi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("踏み込みは判定の時刻に終わる区間で進み、同じ時刻の判定は1打に数える", function()
	-- 連斬の形（0.6・0.8 秒の2回と 1.05 秒）に、袈裟斬りの形（0.5 秒）を足して並べ替えないことも確かめる
	local plan = Fumikomi.plan({ 0.8, 0.6, 1.05, 0.6 }, 1, 0.12, 0.3)
	expect(#plan).toBe(3)
	expect(plan[1].start).toBeNear(0.48, 1e-9)
	expect(plan[1].finish).toBeNear(0.6, 1e-9)
	expect(plan[2].start).toBeNear(0.68, 1e-9)
	expect(plan[3].start).toBeNear(0.93, 1e-9)
	expect(Fumikomi.total(plan)).toBe(3)
	expect(Fumikomi.finishOf(plan)).toBeNear(1.05, 1e-9)
end)

test("区間は、狙いを固定した時刻より前と、一つ前の判定より前には始めない", function()
	-- 判定の間が区間の長さより短い（攻撃の速さで縮んだ）ときは、一つ前の判定から始める
	local plan = Fumikomi.plan({ 0.2, 0.25 }, 1, 0.12, 0.15)
	expect(plan[1].start).toBeNear(0.15, 1e-9)
	expect(plan[1].finish).toBeNear(0.2, 1e-9)
	expect(plan[2].start).toBeNear(0.2, 1e-9)
	-- 固定が判定より後なら、判定の時刻に一度に進む（区間の長さ 0）
	local late = Fumikomi.plan({ 0.1 }, 0.5, 0.15, 0.3)
	expect(late[1].start).toBeNear(0.1, 1e-9)
	expect(Fumikomi.offsetAt(late, 0.1)).toBe(0.5)
	expect(Fumikomi.offsetAt(late, 0.0999)).toBe(0)
end)

test("踏み込みの無い攻撃は空の計画で、どの時刻でも進まない", function()
	local plan = Fumikomi.plan({ 0.5, 0.7 }, 0, 0.12)
	expect(#plan).toBe(0)
	expect(Fumikomi.total(plan)).toBe(0)
	expect(Fumikomi.offsetAt(plan, 10)).toBe(0)
	expect(Fumikomi.finishOf(plan)).toBe(0)
end)

test(
	"区間の中は等速で進み、判定の時刻にちょうど1打ぶん進み終える（モーションの頭で先に進まない）",
	function()
		-- 下忍の斬り（0.3 秒で斬り、前の 0.15 秒で 0.5 スタッド）
		local plan = Fumikomi.plan({ 0.3 }, 0.5, 0.15)
		expect(Fumikomi.offsetAt(plan, 0)).toBe(0)
		expect(Fumikomi.offsetAt(plan, 0.15)).toBe(0)
		expect(Fumikomi.offsetAt(plan, 0.225)).toBeNear(0.25, 1e-9)
		expect(Fumikomi.offsetAt(plan, 0.3)).toBeNear(0.5, 1e-9)
		expect(Fumikomi.offsetAt(plan, 5)).toBeNear(0.5, 1e-9)
	end
)

test("壁の手前で、体の半径と隙間を残して踏み込む距離だけを打ち切る", function()
	expect(Fumikomi.clip(1, nil, 1.5, 0.1)).toBe(1)
	-- 壁まで 3 なら 1 スタッドは届く
	expect(Fumikomi.clip(1, 3, 1.5, 0.1)).toBe(1)
	-- 壁まで 2 なら 0.4 だけ
	expect(Fumikomi.clip(1, 2, 1.5, 0.1)).toBeNear(0.4, 1e-9)
	-- 壁際（壁まで体の半径より近い）なら進まない（押し付けない）
	expect(Fumikomi.clip(1, 1.2, 1.5, 0.1)).toBe(0)
end)

test(
	"足元と通れる範囲は一定の間隔の点で確かめ、通れない点の一つ手前までにする",
	function()
		local samples = Fumikomi.samples(3, 0.5)
		expect(#samples).toBe(6)
		expect(samples[1]).toBeNear(0.5, 1e-9)
		expect(samples[6]).toBeNear(3, 1e-9)
		expect(#Fumikomi.samples(0.5, 0.5)).toBe(1)
		expect(#Fumikomi.samples(0.6, 0.5)).toBe(2)
		expect(#Fumikomi.samples(0, 0.5)).toBe(0)
		expect(Fumikomi.passable(samples, { true, true, true, true, true, true })).toBeNear(3, 1e-9)
		-- 4つ目（2 スタッド先）で崖の縁や道の障壁の外に出るなら 1.5 まで
		expect(Fumikomi.passable(samples, { true, true, true, false })).toBeNear(1.5, 1e-9)
		expect(Fumikomi.passable(samples, { false })).toBe(0)
	end
)

test("狙う相手の体へ食い込む手前で止め、前の幅の外の相手では止めない", function()
	-- 真正面 4 スタッドの相手と体の半径の和 3 なら、あと 1 進める
	expect(Fumikomi.gapLimit(4, 0, 3)).toBeNear(1, 1e-9)
	-- 横へずれた相手は、食い込む前への距離が短くなる
	expect(Fumikomi.gapLimit(4, 1.8, 3)).toBeNear(4 - 2.4, 1e-9)
	-- もう重なっている相手の前へは進まない
	expect(Fumikomi.gapLimit(2, 0, 3)).toBe(0)
	-- 横へ幅以上ずれた（避けた）相手と、後ろの相手では止めない
	expect(Fumikomi.gapLimit(2, 3, 3)).toBe(math.huge)
	expect(Fumikomi.gapLimit(-1, 0, 3)).toBe(math.huge)
end)

test("向き（ヨー）は北が 0 で時計回りが正、単位ベクトルと行き来できる", function()
	expect(Fumikomi.yawOf(0, -1)).toBeNear(0, 1e-9)
	expect(Fumikomi.yawOf(1, 0)).toBeNear(90, 1e-9)
	expect(math.abs(Fumikomi.yawOf(0, 1))).toBeNear(180, 1e-9)
	local x, z = Fumikomi.lookOf(-90)
	expect(x).toBeNear(-1, 1e-9)
	expect(z).toBeNear(0, 1e-9)
	local x2, z2 = Fumikomi.lookOf(Fumikomi.yawOf(0.6, 0.8))
	expect(x2).toBeNear(0.6, 1e-9)
	expect(z2).toBeNear(0.8, 1e-9)
end)

test(
	"追従は1回に上限の角度まで、始めの向きから左右の上限の中で相手の方へ向き直る",
	function()
		-- 相手が 10 度の方へずれたら、1回 6 度ずつ向き直り、10 度で止まる
		expect(Fumikomi.turn(0, 10, 0, 20, 6)).toBeNear(6, 1e-9)
		expect(Fumikomi.turn(6, 10, 0, 20, 6)).toBeNear(10, 1e-9)
		-- 大きく横へ回り込んだ相手（90 度）へは、始めの向きから 20 度までしか向かない
		local yaw = 0
		for _ = 1, 10 do
			yaw = Fumikomi.turn(yaw, 90, 0, 20, 6)
		end
		expect(yaw).toBeNear(20, 1e-9)
		-- 北をまたぐ向き（350 度 = -10 度の始めの向きから、5 度の相手へ）も近い回り方で向き直る
		expect(Fumikomi.turn(-10, 5, -10, 20, 6)).toBeNear(-4, 1e-9)
		expect(Fumikomi.turn(170, -170, 170, 30, 6)).toBeNear(176, 1e-9)
		-- 上限 0 なら向きを変えない
		expect(Fumikomi.turn(0, 45, 0, 0, 6)).toBeNear(0, 1e-9)
	end
)

test(
	"狙いは最初の判定の決めた秒前に固定し、追従しない攻撃は始めから固定する",
	function()
		expect(Fumikomi.lockAt(0.5, 0.3, 20)).toBeNear(0.2, 1e-9)
		expect(Fumikomi.lockAt(0.2, 0.3, 20)).toBe(0)
		expect(Fumikomi.lockAt(0.5, 0.3, 0)).toBe(0)
	end
)

test(
	"予備動作の範囲は、踏み込んだ後の判定の位置へずらし、繰り返す判定は一番先まで伸ばす",
	function()
		-- 連斬の1つ目の判定（0.6・0.8 秒）は 1 と 2 スタッド踏み込んだ位置で出る
		local plan = Fumikomi.plan({ 0.6, 0.8, 1.05 }, 1, 0.12, 0.3)
		local first = Fumikomi.haniOf(plan, { 0.6, 0.8 }, math.huge)
		expect(first.offset).toBeNear(1, 1e-9)
		expect(first.extend).toBeNear(1, 1e-9)
		local last = Fumikomi.haniOf(plan, { 1.05 }, math.huge)
		expect(last.offset).toBeNear(3, 1e-9)
		expect(last.extend).toBe(0)
		-- 壁で 1.5 に打ち切ったら、範囲も打ち切った位置まで
		local clipped = Fumikomi.haniOf(plan, { 0.6, 0.8 }, 1.5)
		expect(clipped.offset).toBeNear(1, 1e-9)
		expect(clipped.extend).toBeNear(0.5, 1e-9)
		expect(Fumikomi.haniOf(plan, { 1.05 }, 1.5).offset).toBeNear(1.5, 1e-9)
		-- 踏み込まない攻撃はずらさない
		local none = Fumikomi.haniOf({}, { 0.5 }, math.huge)
		expect(none.offset).toBe(0)
		expect(none.extend).toBe(0)
	end
)

test(
	"斬る瞬間は、届く距離の中で、固定した狙いの正面の扇に入った相手にだけ届く",
	function()
		-- 北を向いた下忍（届く距離 4.5、扇 120 度）
		expect(Fumikomi.todoku(0, 0, 0, -1, 0, -4, 4.5, 120)).toBe(true)
		expect(Fumikomi.todoku(0, 0, 0, -1, 0, -4.6, 4.5, 120)).toBe(false)
		-- 横へ避けた相手（正面から 60 度より外）には向き直って当てない
		expect(Fumikomi.todoku(0, 0, 0, -1, 3, -1, 4.5, 120)).toBe(false)
		expect(Fumikomi.todoku(0, 0, 0, -1, 2, -3, 4.5, 120)).toBe(true)
		-- 後ろへ回った相手にも当てない
		expect(Fumikomi.todoku(0, 0, 0, -1, 0, 2, 4.5, 120)).toBe(false)
	end
)
