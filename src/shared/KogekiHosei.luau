--!strict
-- プレイヤーの地上の攻撃（通常攻撃の段とチャージ攻撃）の、入力の方向への向きの補正と横の調整（#99 の PM判断 2026-10-23）。
-- 値は Config.luau の Bukishu 節の Steer（段に Steer があればそれ）にある。サーバーの Combat/Push が段の前進の拘束に値を書き、
-- クライアントの PushController が毎フレームこの計算で向きと拘束の速さを決める。Roblox の API は使わない。
--
-- 向き（yaw）は度で、Roblox の CFrame.Angles(0, yaw, 0) と同じ（0 は -Z を向き、正は上から見て左回り。(-180, 180] に収める）。
-- 方向の入力は水平の (x, z)（Humanoid.MoveDirection）で、大きさが INPUT_MIN に届かなければ入れていないとみなす。
--
-- - 段の始め（start）: 方向を入れていれば、その向きを段の始めの向きにする（次の段の始めで向きを選び直せる）。
--   段の始めの方向は、攻撃の入力（Remotes.Action）に添えた方向で、サーバーが決めて前進の拘束に書く
-- - 当たりの向き（hitYaw）: サーバーに届いた向きを、段の始めの向きから TurnBefore + TurnAfter 度の中だけ使う
-- - 発生の前（Startup の間）: 段の始めの向きから TurnBefore 度までの範囲で、入力の方向へ TurnSpeed 度/秒で回す
-- - 振り始めてから（Active の間）: 振り始めたときの向きから TurnAfter 度までの範囲で、同じく回す
-- - 持続が終わった後（硬直の間）は回さず、横にも動かさない
-- - 横の調整: 入力の、今の向きに直角な成分（右が正）に、Side を発生から持続の終わりまでの秒で割った速さを掛けて横へ動かす
--   （横いっぱいに入れ続けると、持続の終わりでちょうど Side 動く）。動かした量（向きを問わない）の1段の合計は Side まで
-- - 方向を入れていなければ、向きはそのまま、横にも動かさない
-- - 前進（Advance）は今の向きへ進める（velocity）。前進の量は変えない。段に AdvanceFrom があれば、その秒までは前へ進まない
-- - 武器種に Fumikomi があれば、クライアントが毎フレーム、前の道にいる一番近い相手の手前で前進を止める（fumikomiOf。#141）
-- - 持続の終わりをまたぐフレームは、残りの秒の割合（share）だけ前進と横の速さを縮める（フレームの粗さで多く動かない）

local Config = require("./Config")

export type Steer = Config.SteerDef

-- 水平の方向の入力（Humanoid.MoveDirection の x と z）
export type Input = { x: number, z: number }

-- 前進を止める相手（水平の位置と半径）
export type Aite = { position: vector, radius: number? }

-- 1段の補正の状態
export type State = {
	-- 段の始めからの秒
	elapsed: number,
	-- 発生（秒）と、段の始めから持続の終わりまでの秒（前進と補正が効く間）
	startup: number,
	window: number,
	-- 前進を始める秒
	advanceFrom: number,
	-- 段の始めに選んだ向き
	base: number,
	-- 振り始めたときの向き。振り始める前は nil
	swing: number?,
	-- 今の向き
	yaw: number,
	-- 横に動かした量の合計（向きを問わない）と、右を正とした差し引き（スタッド）
	sideUsed: number,
	sideNet: number,
	-- 段の始めに選び直して回した角度（段の始めの向き − それまでの向き）
	reselect: number,
}

local KogekiHosei = {}

-- 方向を入れたとみなす入力の大きさ（InputController の緊急回避と同じ）
KogekiHosei.INPUT_MIN = 0.5
-- Player の Attribute。方向の入力の代わりに使う水平の向き（Vector3。窓口の SetKogekiHoseiInput で書く。確認用）
KogekiHosei.INPUT_ATTRIBUTE = "KogekiHoseiInput"
-- Player の Attribute。true なら、INPUT_ATTRIBUTE の向きを段の始めの選び直しには使わず、段の途中の補正にだけ使う（確認用）
KogekiHosei.INPUT_TOCHU_ATTRIBUTE = "KogekiHoseiInputTochu"

-- サーバーに届いた向きが、段の始めの向きから補正の範囲の中かを見るときに足す、複製の丸めの誤差（度）
local FUKUSEI_GOSA = 0.5
-- LocalPlayer の Attribute。段ごとの補正の記録（新しい順。クライアントの PushController が書く）
KogekiHosei.LOG_ATTRIBUTE = "KogekiHoseiLog"

-- 角度 a − b を (-180, 180] に収めたもの（度）
function KogekiHosei.angleDiff(a: number, b: number): number
	local d = (a - b) % 360
	if d > 180 then
		d -= 360
	end
	return d
end

-- 水平の向き (x, z) の yaw（度）
function KogekiHosei.yawOf(x: number, z: number): number
	return KogekiHosei.angleDiff(math.deg(math.atan2(-x, -z)), 0)
end

-- yaw の向き（LookVector）の (x, z)
function KogekiHosei.lookOf(yaw: number): (number, number)
	local r = math.rad(yaw)
	return -math.sin(r), -math.cos(r)
end

-- yaw の右（RightVector）の (x, z)
function KogekiHosei.rightOf(yaw: number): (number, number)
	local r = math.rad(yaw)
	return math.cos(r), -math.sin(r)
end

local function clamp(value: number, low: number, high: number): number
	return math.min(math.max(value, low), high)
end

-- 入力の大きさ。INPUT_MIN に届かなければ nil（入れていない）
local function inputOf(input: Input?): Input?
	if not input then
		return nil
	end
	local magnitude = math.sqrt(input.x * input.x + input.z * input.z)
	if magnitude < KogekiHosei.INPUT_MIN then
		return nil
	end
	return input
end

-- 方向の入力の向き（度）。入れていなければ nil
function KogekiHosei.inputYawOf(input: Input?): number?
	local given = inputOf(input)
	return if given then KogekiHosei.yawOf(given.x, given.z) else nil
end

-- 当たりに使う向き（度。#99）。サーバーは段の始めの向き base を攻撃の入力に添えた方向から決め、クライアントの補正は
-- 遅れて届く。届いた今の向き current が base から range 度（TurnBefore + TurnAfter）の中なら current を、外なら
-- 段の始めの向き直しがまだ届いていないとみなして base を使う。base が無い（方向を入れずに出した）段は current のまま
function KogekiHosei.hitYaw(base: number?, current: number, range: number): number
	if base == nil or math.abs(KogekiHosei.angleDiff(current, base)) <= range + FUKUSEI_GOSA then
		return current
	end
	return base
end

-- 段の補正の値。段の Steer があればそれ、無ければ武器種の Steer。その場で止まる段（InPlace）は横の調整をしない
function KogekiHosei.steerOf(bukishu: Config.BukishuDef, timeline: Config.ActionTimeline): Steer
	local steer = timeline.Steer or bukishu.Steer
	if timeline.InPlace and steer.Side ~= 0 then
		local fixed = table.clone(steer)
		fixed.Side = 0
		return fixed
	end
	return steer
end

-- 段を始める。yaw はそれまでの向き、input は方向の入力。startup は発生、active は持続、advanceFrom は前進を始める時刻
-- （秒。省くと 0）。方向を入れていれば、その向きを段の始めの向きにする
function KogekiHosei.start(yaw: number, input: Input?, startup: number, active: number, advanceFrom: number?): State
	local given = inputOf(input)
	local base = KogekiHosei.angleDiff(if given then KogekiHosei.yawOf(given.x, given.z) else yaw, 0)
	return {
		elapsed = 0,
		startup = math.max(startup, 0),
		window = math.max(startup, 0) + math.max(active, 0),
		advanceFrom = math.max(advanceFrom or 0, 0),
		base = base,
		swing = if startup <= 0 then base else nil,
		yaw = base,
		sideUsed = 0,
		sideNet = 0,
		reselect = KogekiHosei.angleDiff(base, yaw),
	}
end

-- 持続が終わったか（これより後は回さず、横にも動かさない）
function KogekiHosei.isOver(state: State): boolean
	return state.elapsed >= state.window
end

-- dt 秒進める。input は今の方向の入力。次の状態と、その dt 秒の横の速さ（スタッド/秒、右が正）と、
-- dt 秒のうち前進を始めてから持続の終わりまでに入る割合（share。前進の速さに掛ける）を返す。横の速さには持続の終わりまでに
-- 入る割合を掛けてある。引数の状態は書き換えない
function KogekiHosei.update(state: State, steer: Steer, dt: number, input: Input?): (State, number, number)
	if KogekiHosei.isOver(state) or dt <= 0 then
		return state, 0, 0
	end
	local next = table.clone(state)
	next.elapsed = state.elapsed + dt
	-- 持続の終わりまでに入る秒と割合
	local inside = math.min(dt, state.window - state.elapsed)
	local keep = inside / dt
	local share = math.max(state.elapsed + inside - math.max(state.elapsed, state.advanceFrom), 0) / dt
	-- 発生を過ぎたら、そのときの向きを振り始めの向きにする
	if next.swing == nil and state.elapsed >= state.startup then
		next.swing = state.yaw
	end
	local given = inputOf(input)
	if not given then
		return next, 0, share
	end

	-- 向き。今の区間の基準の向きから上限までの範囲で、入力の方向へ回す
	local anchor = next.swing or next.base
	local limit = if next.swing then steer.TurnAfter else steer.TurnBefore
	local want = clamp(KogekiHosei.angleDiff(KogekiHosei.yawOf(given.x, given.z), anchor), -limit, limit)
	local have = KogekiHosei.angleDiff(state.yaw, anchor)
	local stepMax = steer.TurnSpeed * dt
	next.yaw = KogekiHosei.angleDiff(anchor + have + clamp(want - have, -stepMax, stepMax), 0)

	-- 横。今の向きに直角な入力の成分で動かし、1段の合計を Side までにする
	local side = 0
	local remaining = math.max(steer.Side - state.sideUsed, 0)
	if remaining > 0 and state.window > 0 then
		local rx, rz = KogekiHosei.rightOf(next.yaw)
		local amount = clamp(given.x * rx + given.z * rz, -1, 1)
		side = amount * steer.Side / state.window
		if math.abs(side) * inside > remaining then
			side = (if side < 0 then -1 else 1) * remaining / inside
		end
		next.sideUsed = state.sideUsed + math.abs(side) * inside
		next.sideNet = state.sideNet + side * inside
	end
	return next, side * keep, share
end

-- 前進の速さ advance（スタッド/秒）を yaw の向きへ、横の速さ side（右が正）を右へ足した水平の速さ (x, z)
function KogekiHosei.velocity(yaw: number, advance: number, side: number): (number, number)
	local lx, lz = KogekiHosei.lookOf(yaw)
	local rx, rz = KogekiHosei.rightOf(yaw)
	return lx * advance + rx * side, lz * advance + rz * side
end

-- 前進の量（#141）。向き (lookX, lookZ。単位ベクトル) へ advance スタッド進むとき、前の道（左右 fumikomi.Haba の中）にいる一番近い
-- 相手の体の手前 fumikomi.Tomari で止まる量。相手が手前 Tomari より近ければ 0。後ろと横の相手は見ない
function KogekiHosei.fumikomiOf(
	advance: number,
	x: number,
	z: number,
	lookX: number,
	lookZ: number,
	targets: { Aite },
	fumikomi: { Tomari: number, Haba: number }
): number
	local limit = advance
	for _, target in targets do
		local dx, dz = target.position.x - x, target.position.z - z
		local mae = dx * lookX + dz * lookZ
		local yoko = math.abs(dx * lookZ - dz * lookX)
		local radius = target.radius or 0
		if mae > 0 and yoko <= fumikomi.Haba + radius then
			limit = math.min(limit, mae - radius - fumikomi.Tomari)
		end
	end
	return math.max(limit, 0)
end

-- 回した角度（右を正、度）。段の始めに選び直した角度、発生の前に段の始めの向きから回した角度、
-- 振り始めてから回した角度
function KogekiHosei.turned(state: State): (number, number, number)
	local swing = state.swing or state.yaw
	local after = if state.swing then KogekiHosei.angleDiff(state.yaw, state.swing) else 0
	return -state.reselect, -KogekiHosei.angleDiff(swing, state.base), -after
end

return KogekiHosei
