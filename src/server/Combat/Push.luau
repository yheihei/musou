--!strict
-- プレイヤーのキャラクターを、サーバーから拘束（LinearVelocity）で動かす。攻撃の前進量と緊急回避に使う。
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
--
-- 無双の最終段の吹き飛びは tobi で置く（#108 の PM判断 2026-11-04 21:04）。水平だけの拘束では体が浮かないので、上下も縛る Vector の
-- 拘束を置き、Attachment の Attribute の TobiV に初速、Gravity に重力、Jotai に Humanoid の扱いを書く。クライアントの PushController が
-- 毎フレーム速さを軌道どおりに書き、床に着くか Duration 秒たったら外す。壁と岩は物理の当たりで止まる

local Debris = game:GetService("Debris")

local Push = {}

-- 無双の最終段の吹き飛びの値。gravity は下向きの加速度、saidai は拘束で飛ばす秒の上限、jotai は Humanoid の扱い、chikara は
-- 拘束の力の上限（Config.luau の MusouFuttobi 節）
export type Tobi = {
	gravity: number,
	saidai: number,
	jotai: string,
	chikara: number,
}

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
-- ガードの押し戻しの拘束に付ける Attribute の名前（反撃や奥義を始めたら、それだけを外すため。#56）
local GUARD_OSHI = "GuardOshi"

-- 動かしている拘束を外す
function Push.stop(root: BasePart)
	local attachment = root:FindFirstChild(NAME)
	if attachment then
		attachment:Destroy()
	end
end

-- 地上の攻撃の段の拘束（steer で置いたもの）だけを外す。ほかの拘束（緊急回避など）は残す
function Push.stopSteer(root: BasePart)
	local attachment = root:FindFirstChild(NAME)
	if attachment and attachment:GetAttribute("Startup") ~= nil then
		attachment:Destroy()
	end
end

-- ガードの押し戻しの拘束（guardOshi で置いたもの）か
function Push.isGuardOshi(root: BasePart): boolean
	local attachment = root:FindFirstChild(NAME)
	return attachment ~= nil and attachment:GetAttribute(GUARD_OSHI) == true
end

-- ガードの押し戻しの拘束（guardOshi で置いたもの）だけを外す。ほかの拘束（緊急回避など）は残す
function Push.stopGuardOshi(root: BasePart)
	local attachment = root:FindFirstChild(NAME)
	if attachment and attachment:GetAttribute(GUARD_OSHI) == true then
		attachment:Destroy()
	end
end

-- 拘束を Attachment の子に置いて root に付ける。Attachment ごと消す。attributes は Attachment に書き足す Attribute
-- （クライアントが届いたときに読めるよう、root に付ける前に書く）。chikara は力の上限で、省くと MAX_FORCE
local function attach(
	root: BasePart,
	constraint: LinearVelocity,
	seconds: number,
	attributes: { [string]: any }?,
	chikara: number?
)
	local attachment = Instance.new("Attachment")
	attachment.Name = NAME
	attachment:SetAttribute("Duration", seconds)
	for name, value in attributes or {} do
		attachment:SetAttribute(name, value)
	end
	constraint.Attachment0 = attachment
	constraint.RelativeTo = Enum.ActuatorRelativeTo.World
	constraint.MaxForce = chikara or MAX_FORCE
	constraint.Parent = attachment
	attachment.Parent = root
	Debris:AddItem(attachment, seconds + SERVER_MARGIN)
end

-- root を水平の向き direction へ、duration 秒で distance スタッド動かす。前の動きは止める。attributes は拘束に書き足す Attribute
function Push.move(
	root: BasePart,
	direction: Vector3,
	distance: number,
	duration: number,
	attributes: { [string]: any }?
)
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
	attach(root, constraint, seconds, attributes)
end

-- ガードで防いだ当たりの押し戻し（#56）。move と同じ動きで、stopGuardOshi で外せる印を付ける
function Push.guardOshi(root: BasePart, direction: Vector3, distance: number, duration: number)
	Push.move(root, direction, distance, duration, { [GUARD_OSHI] = true })
end

-- 無双の最終段の吹き飛び。root を初速 velocity で飛ばす拘束を置く。速さを軌道どおりに更新して外すのはクライアント（PushController）。前の動きは止める
function Push.tobi(root: BasePart, velocity: Vector3, tobi: Tobi)
	Push.stop(root)
	local constraint = Instance.new("LinearVelocity")
	constraint.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	constraint.VectorVelocity = velocity
	attach(root, constraint, math.max(tobi.saidai, MIN_DURATION), {
		TobiV = velocity,
		Gravity = tobi.gravity,
		Jotai = tobi.jotai,
	}, tobi.chikara)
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

return Push
