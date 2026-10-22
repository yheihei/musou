--!strict
-- 攻撃する NPC（両軍の下忍と、上忍・首領の個体）の踏み込みと狙いの計算（#99 の PM判断 2026-10-23「段別の踏み込み・
-- 小さな方向調整・被弾の押し戻しを、敵味方共通の戦闘の手触りとして採用する」の次作業 4）。
-- 数値は Config.luau の Genin 節（下忍の斬り）と Kata 節（上忍と首領の型）にある。時刻は引数で受け取り、Roblox の API は使わない。
-- 体を動かすのはサーバーの Combat/FumikomiDosa で、ここは距離・区間・向き・届くかだけを決める。
--
-- - 踏み込みは、判定の時刻（斬る瞬間）に終わる区間で、前へ等速に進む。判定が何度も出る型は、判定の時刻ごとに1打ぶん
--   踏み込む（同じ時刻の判定は1打に数える）。区間は、狙いを固定した時刻より前と、一つ前の判定より前には始めない
-- - 向きは AI が入力の代わりに使う相手の方向。予備動作の前半だけ、始めの向きから上限の角度の中で、1秒あたりの上限の速さで
--   相手の方へ向き直る（追従）。狙いを固定する時刻（最初の判定の NeraiKotei 秒前）からは向きを変えない。
--   避けた相手へ急に向き直って当てない
-- - 壁・道の障壁・永続の落石の岩の手前で、踏み込む距離だけを打ち切る（ダメージは足さない）。相手の体へ食い込む手前でも止める
-- - 予備動作の足元の範囲は、判定の形を踏み込みの後の位置（打ち切った距離まで）へずらして描く（移動を含む最終到達範囲）
-- - 位置と向きは水平の (x, z)。向き（ヨー）は度で、北（-z）が 0、時計回り（東 +x）が正

local HitShape = require("./HitShape")

local Fumikomi = {}

-- 踏み込む区間1つ。攻撃を始めてからの秒（start から finish まで）で、distance スタッド進む
export type Kukan = {
	start: number,
	finish: number,
	distance: number,
}

-- 1回の攻撃の踏み込み。区間を時刻の順に並べる
export type Plan = { Kukan }

-- 判定の形を、踏み込みの後の位置へずらして描くときの、原点からのずれ（offset。前へ）と、箱と直線を前へ伸ばす長さ（extend）
export type Hani = {
	offset: number,
	extend: number,
}

-- 同じ時刻とみなす差（秒）
local SAME_TIME = 1e-6

-- 判定の時刻 hitTimes（攻撃を始めてからの秒）ごとに、判定の時刻に終わる duration 秒の区間で perHit スタッド踏み込む計画。
-- 同じ時刻の判定は1打に数える。区間は notBefore（省くと 0）より前と、一つ前の判定の時刻より前には始めない。
-- perHit が 0 以下なら踏み込まない（空の計画）
function Fumikomi.plan(hitTimes: { number }, perHit: number, duration: number, notBefore: number?): Plan
	local plan: Plan = {}
	if perHit <= 0 then
		return plan
	end
	local times = table.clone(hitTimes)
	table.sort(times)
	local previous = notBefore or 0
	local last: number? = nil
	for _, at in times do
		if last == nil or at - last > SAME_TIME then
			local start = math.min(math.max(at - math.max(duration, 0), previous), at)
			table.insert(plan, { start = start, finish = at, distance = perHit })
			previous = at
			last = at
		end
	end
	return plan
end

-- 計画で踏み込む距離の合計
function Fumikomi.total(plan: Plan): number
	local sum = 0
	for _, kukan in plan do
		sum += kukan.distance
	end
	return sum
end

-- 最後の区間が終わる秒（踏み込まなければ 0）
function Fumikomi.finishOf(plan: Plan): number
	local last = plan[#plan]
	return if last then last.finish else 0
end

-- 攻撃を始めてから elapsed 秒までに踏み込む距離（区間の中は等速。区間の長さが 0 なら終わりで一度に進む）
function Fumikomi.offsetAt(plan: Plan, elapsed: number): number
	local sum = 0
	for _, kukan in plan do
		if elapsed >= kukan.finish then
			sum += kukan.distance
		elseif elapsed > kukan.start then
			sum += kukan.distance * (elapsed - kukan.start) / (kukan.finish - kukan.start)
		end
	end
	return sum
end

-- 前に当たった壁（光線が当たった位置までの距離 wall。当たらなければ nil）の手前で、体の半径 radius と隙間 margin を残して
-- 踏み込める距離（0 から distance の間）
function Fumikomi.clip(distance: number, wall: number?, radius: number, margin: number): number
	if wall == nil then
		return distance
	end
	return math.clamp(wall - radius - margin, 0, distance)
end

-- 踏み込む道の上で、足元と通れる範囲を確かめる点の前への距離。step スタッドごとに並べ、終わりの点（distance）を含む
function Fumikomi.samples(distance: number, step: number): { number }
	local list: { number } = {}
	if distance <= 0 then
		return list
	end
	local count = math.max(math.ceil(distance / math.max(step, 1e-3) - 1e-9), 1)
	for index = 1, count do
		table.insert(list, distance * index / count)
	end
	return list
end

-- samples の点ごとに通れるか（ok。同じ順）から、踏み込める距離。最初に通れない点の一つ手前の点まで（最初の点が通れなければ 0）
function Fumikomi.passable(samples: { number }, ok: { boolean }): number
	local reach = 0
	for index, distance in samples do
		if not ok[index] then
			return reach
		end
		reach = distance
	end
	return reach
end

-- 相手の体へ食い込まずにあと進める距離。相手の位置の、踏み込む向きの前への距離 forward と横へのずれ side、体の半径の和 gap から
-- 決める。相手が前の gap の幅の外（横へ gap 以上ずれているか、後ろ）にいれば math.huge（止めない）
function Fumikomi.gapLimit(forward: number, side: number, gap: number): number
	if forward <= 0 or math.abs(side) >= gap then
		return math.huge
	end
	local along = math.sqrt(gap * gap - side * side)
	return math.max(forward - along, 0)
end

-- 水平の向き (x, z) のヨー（度）
function Fumikomi.yawOf(x: number, z: number): number
	return math.deg(math.atan2(x, -z))
end

-- ヨー yaw（度）の水平の単位ベクトル (x, z)
function Fumikomi.lookOf(yaw: number): (number, number)
	local radians = math.rad(yaw)
	return math.sin(radians), -math.cos(radians)
end

-- 角度の差を -180 から 180 度に収める
local function wrap(degrees: number): number
	return (degrees + 180) % 360 - 180
end

-- 狙いの追従で、次の向き（ヨー、度）。今の向き current から相手の方向 desired へ、1回に maxStep 度まで向き直る。
-- 向き直る先は、始めの向き base から左右 maxAngle 度の中に収める
function Fumikomi.turn(current: number, desired: number, base: number, maxAngle: number, maxStep: number): number
	local goal = base + math.clamp(wrap(desired - base), -maxAngle, maxAngle)
	local step = math.clamp(wrap(goal - current), -maxStep, maxStep)
	return wrap(current + step)
end

-- 狙いを固定する時刻（攻撃を始めてからの秒）。最初の判定の時刻 firstHit の neraiKotei 秒前で、0 より前なら 0。
-- 追従の上限の角度 tsuibi が 0 以下なら、始めから固定する（0）
function Fumikomi.lockAt(firstHit: number, neraiKotei: number, tsuibi: number): number
	if tsuibi <= 0 then
		return 0
	end
	return math.max(firstHit - neraiKotei, 0)
end

-- 判定の形1つの、判定の時刻 times の踏み込みの後の位置（打ち切った距離 allowed まで）をまとめた描き方。
-- 一番手前の位置へずらし、箱と直線は一番先の位置まで前へ伸ばす（繰り返す判定がそれぞれ違う位置で出ても1つで描く）
function Fumikomi.haniOf(plan: Plan, times: { number }, allowed: number): Hani
	local near, far = math.huge, -math.huge
	for _, at in times do
		local offset = math.min(Fumikomi.offsetAt(plan, at), allowed)
		near = math.min(near, offset)
		far = math.max(far, offset)
	end
	if near == math.huge then
		return { offset = 0, extend = 0 }
	end
	return { offset = near, extend = far - near }
end

-- 斬る瞬間に相手に届くか。原点 (ox, oz)・向き (lookX, lookZ)（固定した狙い）から、相手の位置 (tx, tz) が水平の距離 range 以内で、
-- 正面から左右 angle / 2 度の扇に入っていれば true（相手の体の半径は数えない。今までの「中心どうしの距離が攻撃の届く距離
-- 以内」と同じ測り方に、向きを足した）
function Fumikomi.todoku(
	ox: number,
	oz: number,
	lookX: number,
	lookZ: number,
	tx: number,
	tz: number,
	range: number,
	angle: number
): boolean
	local shape: HitShape.Shape = { kind = "Sector", radius = range, angle = angle, height = math.huge }
	local origin: HitShape.Origin = { position = vector.create(ox, 0, oz), look = vector.create(lookX, 0, lookZ) }
	local inside = HitShape.test(shape, origin, vector.create(tx, 0, tz), 0)
	return inside
end

return Fumikomi
