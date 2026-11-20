--!strict
-- 攻撃する NPC の個体（両軍の下忍の体と、上忍・首領の個体）を踏み込ませ、予備動作の前半だけ狙う相手の方へ向き直らせる
-- （#99 の PM判断 2026-10-23）。距離・区間・向きの計算は ReplicatedStorage.Shared.Fumikomi にある。
-- 個体の物理の持ち主はサーバーなので、HumanoidRootPart の CFrame をフレームごとに少しずつ前へずらす（拘束や速さは使わない。
-- 体の水平の速さは 0 のままなので、下忍の待機と移動のモーションは走りに替わらない）。
--
-- - 狙いを固定したときに、踏み込む道を光線で確かめ、体の衝突のグループでぶつかる物（壁・建物・道の障壁・その軍を止める
--   落石の岩。キャラクターと、すり抜ける岩には当てない）の手前で、踏み込む距離だけを打ち切る。足元に床が無い所（崖の縁）と、
--   渡された通れる範囲（道の障壁）の外へも出ない。打ち切ってもダメージは足さない
-- - フレームごとに、狙う相手の体へ食い込む手前（胴どうしが触れる、HumanoidRootPart の幅の半分の和）で止める（相手は動くので
--   毎回見る。体どうしはぶつからないので、止めないと相手を通り抜ける）
-- - ずらす量だけを足すので、外から動かされても（押し戻しなど）打ち消さない
-- - 判定を出す直前に settle で、その時刻までの踏み込みを済ませる（判定は踏み込んだ後の位置から出る）
-- - 続けてよいか（alive）が false になったら、その場でやめる（攻撃を受けた反応・倒れた・型をやめた・プールへ返した）
-- - 動かしている個体がいなければ、フレームごとの処理を外す
-- - mukanai を渡すと、体を向けずに look の向きへずらす（#194 の仮の役の試験用の型の、横へかわす移動。JoninKotaiService の
--   kawashiWoHajimeru。道の確かめ方と止め方は踏み込みと同じ）

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Fumikomi = require(ReplicatedStorage.Shared.Fumikomi)

-- 踏み込みを始めるときの中身
export type Options = {
	root: BasePart,
	-- 体の水平の半径と、立っているときの地面から HumanoidRootPart の中心までの高さ
	radius: number,
	standHeight: number,
	-- 体の衝突のグループ（光線を、このグループの体がぶつかる物にだけ当てる）
	group: string,
	-- 始めの向き（水平の単位ベクトル。相手の方向）
	look: Vector3,
	-- true なら、体を look へ向けずに look の向きへずらす（#194 の横へかわす移動。追従はさせない。無ければ今までどおり向ける）
	mukanai: boolean?,
	-- 攻撃を始めた時刻（os.clock）と、踏み込みの計画（攻撃を始めてからの秒）
	startedAt: number,
	plan: Fumikomi.Plan,
	-- 狙う相手の体（向き直る先と、食い込む手前で止める相手）。無ければ向き直らず、止めない
	aite: BasePart?,
	-- 追従の左右の上限（度）と、1秒あたりの上限（度）、狙いを固定する時刻（攻撃を始めてからの秒）。上限が 0 か、固定が 0 なら
	-- 始めから固定する
	tsuibi: number,
	tsuibiSokudo: number,
	lockAt: number,
	-- 通れる範囲（道の障壁）の中か。無ければ確かめない
	passable: ((x: number, z: number) -> boolean)?,
	-- 続けてよいか
	alive: () -> boolean,
	-- 追従で向きを変えたとき（allowed は nil）と、狙いを固定したとき（allowed は打ち切った踏み込みの距離）に、新しい向きで呼ぶ
	onAim: ((look: Vector3, allowed: number?) -> ())?,
}

-- 踏み込み1回の様子
export type Dosa = {
	options: Options,
	-- 今の向き（水平の単位ベクトル）
	look: Vector3,
	-- 始めの向きと今の向き（ヨー、度）
	baseYaw: number,
	yaw: number,
	-- 狙いを固定したか
	locked: boolean,
	-- 打ち切った踏み込みの距離と、打ち切った理由（Kabe は壁・建物・岩、Ashiba は足元、Hani は通れる範囲。打ち切らなければ nil）
	allowed: number,
	riyu: string?,
	-- 計画の上で済ませた距離（食い込む手前で止めて進めなかった分も含む）と、実際に動かした距離
	consumed: number,
	moved: number,
	-- 狙う相手の体へ食い込む手前で止める、中心どうしの水平の距離（胴の幅の半分の和）
	gap: number,
	-- 最後に進めた時刻（os.clock）
	steppedAt: number,
	-- 終えたか（やめた場合も）
	done: boolean,
}

local FumikomiDosa = {}

-- 光線を当てる高さ。腰（HumanoidRootPart の中心）と、立っているときの高さのこの割合だけ下（膝のあたり）
local KNEE_RATIO = 0.6
-- 壁の手前に残す隙間（スタッド）
local WALL_MARGIN = 0.1
-- 床とみなす面の向き（面の法線の上向きの成分の下限）。坂は壁に数えない
local FLOOR_NORMAL_Y = 0.7
-- 足元を確かめる点の間隔と、立っている高さより下へ探す深さ（スタッド。これより低い段差は崖の縁とみなす）
local SAMPLE_STEP = 0.5
local STEP_DOWN = 2

-- 踏み込む道を確かめる光線の設定（使い回す。体の衝突のグループと除く部品は確かめるたびに書く）
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true
-- 除く部品を渡さないときの一覧（NPC の個体は自分の衝突のグループどうしでぶつからないので除かない）
local NO_EXCLUDE: { Instance } = {}

-- 動かしている踏み込み
local active: { [Dosa]: boolean } = {}
local heartbeat: RBXScriptConnection? = nil

-- HumanoidRootPart の水平の幅の半分（胴の幅の半分）
local function halfWidthOf(root: BasePart): number
	return math.max(root.Size.X, root.Size.Z) / 2
end

local function flat(vector: Vector3): Vector3?
	local horizontal = Vector3.new(vector.X, 0, vector.Z)
	if horizontal.Magnitude < 1e-6 then
		return nil
	end
	return horizontal.Unit
end

-- 体を向き look（水平の単位ベクトル）へ向ける
local function face(root: BasePart, look: Vector3)
	local position = root.Position
	root.CFrame = CFrame.lookAt(position, position + look)
end

-- root から向き look へ distance スタッド踏み込めるか、光線で確かめて、踏み込める距離と打ち切った理由を返す。
-- exclude は光線を当てない部品（プレイヤーの体。自分の衝突のグループどうしでぶつかるので除く。ガードの押し戻し。#56）
function FumikomiDosa.reach(
	root: BasePart,
	look: Vector3,
	distance: number,
	radius: number,
	standHeight: number,
	group: string,
	passable: ((x: number, z: number) -> boolean)?,
	exclude: { Instance }?
): (number, string?)
	if distance <= 0 then
		return 0, nil
	end
	-- 体がぶつからない物（プレイヤー・ほかの個体・その軍をすり抜けさせる落石の岩）には当てない
	params.CollisionGroup = group
	params.FilterDescendantsInstances = exclude or NO_EXCLUDE
	local position = root.Position
	local allowed = distance
	local riyu: string? = nil
	for _, lift in { 0, -standHeight * KNEE_RATIO } do
		local from = position + Vector3.new(0, lift, 0)
		local hit = workspace:Raycast(from, look * (distance + radius + WALL_MARGIN), params)
		if hit and hit.Normal.Y < FLOOR_NORMAL_Y then
			local clipped = Fumikomi.clip(distance, hit.Distance, radius, WALL_MARGIN)
			if clipped < allowed then
				allowed = clipped
				riyu = "Kabe"
			end
		end
	end
	local samples = Fumikomi.samples(allowed, SAMPLE_STEP)
	local ok: { boolean } = {}
	local blocked: string? = nil
	for index, along in samples do
		local point = position + look * along
		if passable and not passable(point.X, point.Z) then
			blocked = "Hani"
		else
			local below = workspace:Raycast(point, Vector3.new(0, -(standHeight + STEP_DOWN), 0), params)
			if not below or below.Normal.Y < FLOOR_NORMAL_Y then
				blocked = "Ashiba"
			end
		end
		ok[index] = blocked == nil
		if blocked then
			break
		end
	end
	if blocked then
		allowed = Fumikomi.passable(samples, ok)
		riyu = blocked
	end
	return allowed, riyu
end

local function finish(dosa: Dosa)
	dosa.done = true
	active[dosa] = nil
end

-- 狙いを固定し、今の向きで踏み込む道を確かめ直す
local function lock(dosa: Dosa)
	dosa.locked = true
	local o = dosa.options
	dosa.allowed, dosa.riyu =
		FumikomiDosa.reach(o.root, dosa.look, Fumikomi.total(o.plan), o.radius, o.standHeight, o.group, o.passable)
	local onAim = o.onAim
	if onAim then
		onAim(dosa.look, dosa.allowed)
	end
end

-- 予備動作の前半に、狙う相手の方へ向き直る（1回に上限の速さ × 経った秒まで、始めの向きから上限の角度の中で）
local function track(dosa: Dosa, dt: number)
	local o = dosa.options
	local aite = o.aite
	if not aite or not aite.Parent then
		return
	end
	local toward = flat(aite.Position - o.root.Position)
	if not toward then
		return
	end
	local desired = Fumikomi.yawOf(toward.X, toward.Z)
	local yaw = Fumikomi.turn(dosa.yaw, desired, dosa.baseYaw, o.tsuibi, o.tsuibiSokudo * dt)
	if math.abs(yaw - dosa.yaw) < 1e-3 then
		return
	end
	dosa.yaw = yaw
	local x, z = Fumikomi.lookOf(yaw)
	dosa.look = Vector3.new(x, 0, z)
	face(o.root, dosa.look)
	local onAim = o.onAim
	if onAim then
		onAim(dosa.look, nil)
	end
end

-- 攻撃を始めてから elapsed 秒までの踏み込みを進める。相手の体へ食い込む手前で止める
local function advance(dosa: Dosa, elapsed: number)
	local o = dosa.options
	local want = math.min(Fumikomi.offsetAt(o.plan, elapsed), dosa.allowed) - dosa.consumed
	if want <= 1e-6 then
		return
	end
	dosa.consumed += want
	local root = o.root
	local step = want
	local aite = o.aite
	if aite and aite.Parent then
		local offset = aite.Position - root.Position
		local forward = offset.X * dosa.look.X + offset.Z * dosa.look.Z
		local side = offset.X * dosa.look.Z - offset.Z * dosa.look.X
		step = math.min(step, Fumikomi.gapLimit(forward, side, dosa.gap))
	end
	if step <= 1e-6 then
		return
	end
	root.CFrame = root.CFrame + dosa.look * step
	dosa.moved += step
end

-- 時刻 now まで進める。続けられなければやめる
local function update(dosa: Dosa, now: number)
	local o = dosa.options
	if dosa.done then
		return
	end
	if not o.alive() or not o.root.Parent then
		finish(dosa)
		return
	end
	local elapsed = now - o.startedAt
	local dt = math.max(now - dosa.steppedAt, 0)
	dosa.steppedAt = now
	if not dosa.locked then
		if elapsed >= o.lockAt then
			lock(dosa)
		else
			track(dosa, dt)
			return
		end
	end
	advance(dosa, elapsed)
	if elapsed >= Fumikomi.finishOf(o.plan) then
		finish(dosa)
	end
end

local function onHeartbeat()
	if next(active) == nil then
		return
	end
	local now = os.clock()
	for dosa in active do
		-- 1つの失敗で、ほかの個体の踏み込みが止まらないよう、失敗した踏み込みだけをやめる
		local ok, err = pcall(update, dosa, now)
		if not ok then
			finish(dosa)
			warn(`FumikomiDosa: 踏み込みを進められなかった: {err}`)
		end
	end
end

-- 踏み込みを始める。始めの向きへ体を向け、追従しなければすぐに狙いを固定する。打ち切った距離（allowed）は始めの向きで
-- 確かめた値で、追従する攻撃は固定したときに確かめ直す
function FumikomiDosa.start(options: Options): Dosa
	local yaw = Fumikomi.yawOf(options.look.X, options.look.Z)
	local dosa: Dosa = {
		options = options,
		look = options.look,
		baseYaw = yaw,
		yaw = yaw,
		locked = false,
		allowed = 0,
		riyu = nil,
		consumed = 0,
		moved = 0,
		gap = halfWidthOf(options.root) + (if options.aite then halfWidthOf(options.aite) else 0),
		steppedAt = os.clock(),
		done = false,
	}
	if not options.mukanai then
		face(options.root, options.look)
	end
	if options.tsuibi <= 0 or options.lockAt <= 0 then
		lock(dosa)
	else
		dosa.allowed, dosa.riyu = FumikomiDosa.reach(
			options.root,
			options.look,
			Fumikomi.total(options.plan),
			options.radius,
			options.standHeight,
			options.group,
			options.passable
		)
	end
	active[dosa] = true
	if not heartbeat then
		heartbeat = RunService.Heartbeat:Connect(onHeartbeat)
	end
	return dosa
end

-- 時刻 now までの踏み込みを今すぐ済ませる（判定を出す直前に呼ぶ）。固定の前なら固定する
function FumikomiDosa.settle(dosa: Dosa, now: number)
	if dosa.done then
		return
	end
	local o = dosa.options
	if not o.alive() or not o.root.Parent then
		finish(dosa)
		return
	end
	if not dosa.locked then
		lock(dosa)
	end
	local elapsed = now - o.startedAt
	advance(dosa, elapsed)
	if elapsed >= Fumikomi.finishOf(o.plan) then
		finish(dosa)
	end
end

-- 踏み込みをその場でやめる
function FumikomiDosa.stop(dosa: Dosa)
	finish(dosa)
end

-- 始めの向きから向き直った角度（度。左右の符号つき）
function FumikomiDosa.turnedOf(dosa: Dosa): number
	return (dosa.yaw - dosa.baseYaw + 180) % 360 - 180
end

return FumikomiDosa
