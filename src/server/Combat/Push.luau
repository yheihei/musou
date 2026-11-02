--!strict
-- プレイヤーのキャラクターを、サーバーから拘束（LinearVelocity）で動かす。攻撃の前進量、緊急回避、
-- ジャンプ攻撃の落下に使う。
-- キャラクターの物理の持ち主はクライアントなので、速さを直接書かずに拘束を置き、クライアントの物理で動かす。
-- 水平に動かすときは上下の速さを縛らないので、落下とジャンプはそのまま続く。
--
-- 拘束を置く Attachment（名前 Push）の Attribute の Duration に動かす秒数を書く。
-- クライアントの PushController が、届いてから Duration 秒で外す（複製の遅れで動く時間がぶれないため）。
-- サーバーは Duration に余裕を足した秒数で消す。
--
-- 地上の攻撃の段（通常攻撃の段とチャージ攻撃）は steer で置く（#99 の PM判断 2026-10-23）。Attachment の Attribute に
-- 発生の秒数と向きの補正・横の調整の値を書き、クライアントの PushController が、届いてから Duration 秒の間、入力の方向へ
-- 向きを補正し、拘束の速さの向きを今の向きに合わせ、横の速さを足す（計算は ReplicatedStorage.Shared.KogekiHosei）。
-- 前進は拘束の1回だけで、補正で量は増えない。壁や岩は物理の当たりで止まる（位置を直接書かない）

local Debris = game:GetService("Debris")

local Push = {}

-- 地上の攻撃の段の向きの補正と横の調整（steer）。turnBefore・turnAfter・turnSpeed・side は Config.luau の SteerDef と同じ。
-- startup は発生（秒）、label は記録に書く技の名前（Attack 3・ChargeKogeki 4 など）。base は段の始めの向き（yaw、度）で、
-- 攻撃の入力に方向を添えたときだけある（クライアントはその向きへ向き直る。無ければ今の向きのまま）。advanceFrom は前進を
-- 始める時刻（秒。省くと 0）で、それまでは止まり、そこから duration の終わりまでで distance 動く。tomari と haba は武器種の
-- Fumikomi の値で、あればクライアントが毎フレーム、前の道の相手の手前と足元の床の端で前進を止める（#141）
export type Steer = {
	startup: number,
	advanceFrom: number?,
	tomari: number?,
	haba: number?,
	base: number?,
	turnBefore: number,
	turnAfter: number,
	turnSpeed: number,
	side: number,
	label: string,
}

local NAME = "Push"
-- 動かす時間の下限（秒）
local MIN_DURATION = 0.05
-- サーバーで消すまでに Duration へ足す秒数。クライアントに届くまでの遅れより長くする
local SERVER_MARGIN = 0.5
-- 拘束の力の上限。上限が無いと、地面や壁へ押し付けたときに跳ね返って吹き飛ぶ
local MAX_FORCE = 20000

-- 動かしている拘束を外す
function Push.stop(root: BasePart)
	local attachment = root:FindFirstChild(NAME)
	if attachment then
		attachment:Destroy()
	end
end

-- 地上の攻撃の段の拘束（steer で置いたもの）だけを外す。ほかの拘束（ジャンプ攻撃の落下など）は残す
function Push.stopSteer(root: BasePart)
	local attachment = root:FindFirstChild(NAME)
	if attachment and attachment:GetAttribute("Startup") ~= nil then
		attachment:Destroy()
	end
end

-- 拘束を Attachment の子に置いて root に付ける。Attachment ごと消す。attributes は Attachment に書き足す Attribute
-- （クライアントが届いたときに読めるよう、root に付ける前に書く）
local function attach(root: BasePart, constraint: LinearVelocity, seconds: number, attributes: { [string]: any }?)
	local attachment = Instance.new("Attachment")
	attachment.Name = NAME
	attachment:SetAttribute("Duration", seconds)
	for name, value in attributes or {} do
		attachment:SetAttribute(name, value)
	end
	constraint.Attachment0 = attachment
	constraint.RelativeTo = Enum.ActuatorRelativeTo.World
	constraint.MaxForce = MAX_FORCE
	constraint.Parent = attachment
	attachment.Parent = root
	Debris:AddItem(attachment, seconds + SERVER_MARGIN)
end

-- root を水平の向き direction へ、duration 秒で distance スタッド動かす。前の動きは止める
function Push.move(root: BasePart, direction: Vector3, distance: number, duration: number)
	Push.stop(root)
	local flat = Vector3.new(direction.X, 0, direction.Z)
	if distance <= 0 or flat.Magnitude < 1e-6 then
		return
	end
	local seconds = math.max(duration, MIN_DURATION)
	local velocity = flat.Unit * (distance / seconds)
	local constraint = Instance.new("LinearVelocity")
	constraint.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	constraint.PrimaryTangentAxis = Vector3.xAxis
	constraint.SecondaryTangentAxis = Vector3.zAxis
	constraint.PlaneVelocity = Vector2.new(velocity.X, velocity.Z)
	attach(root, constraint, seconds)
end

-- 地上の攻撃の段。root を水平の向き direction へ、duration 秒（発生から持続の終わりまで）で distance スタッド動かす拘束を、
-- 向きの補正と横の調整の値を添えて置く。distance が 0（その場で止まる段など）でも、速さ 0 の拘束を置いてその場に止める。
-- 前の動きは止める
function Push.steer(root: BasePart, direction: Vector3, distance: number, duration: number, steer: Steer)
	Push.stop(root)
	local flat = Vector3.new(direction.X, 0, direction.Z)
	local seconds = math.max(duration, MIN_DURATION)
	local advanceFrom = math.clamp(steer.advanceFrom or 0, 0, seconds - MIN_DURATION)
	local velocity = if distance > 0 and flat.Magnitude > 1e-6
		then flat.Unit * (distance / (seconds - advanceFrom))
		else Vector3.zero
	local constraint = Instance.new("LinearVelocity")
	constraint.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	constraint.PrimaryTangentAxis = Vector3.xAxis
	constraint.SecondaryTangentAxis = Vector3.zAxis
	constraint.PlaneVelocity = if advanceFrom > 0 then Vector2.zero else Vector2.new(velocity.X, velocity.Z)
	-- Startup があることで、クライアントは地上の攻撃の段の拘束と見分ける。Speed は前進の速さ（スタッド/秒）
	attach(root, constraint, seconds, {
		Startup = math.clamp(steer.startup, 0, seconds),
		AdvanceFrom = advanceFrom,
		Tomari = steer.tomari,
		Haba = steer.haba,
		Speed = velocity.Magnitude,
		TurnBefore = steer.turnBefore,
		TurnAfter = steer.turnAfter,
		TurnSpeed = steer.turnSpeed,
		Side = steer.side,
		Label = steer.label,
		Base = steer.base,
	})
end

-- root を duration 秒、speed スタッド/秒で真下へ落とす（ジャンプ攻撃の叩きつけ）。水平の動きは縛らない
function Push.fall(root: BasePart, speed: number, duration: number)
	Push.stop(root)
	if speed <= 0 then
		return
	end
	local constraint = Instance.new("LinearVelocity")
	constraint.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
	constraint.LineDirection = Vector3.new(0, -1, 0)
	constraint.LineVelocity = speed
	attach(root, constraint, math.max(duration, MIN_DURATION))
end

return Push
