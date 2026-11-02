--!strict
-- サーバーが自分のキャラクターに置いた前進や緊急回避の拘束（HumanoidRootPart の子の Push）を、
-- 届いてから Attribute の Duration 秒で外す。サーバーから届く時刻がずれても、動く時間を同じにするため。
-- 拘束の中身は ServerScriptService.Server.Combat.Push が作る。
--
-- 地上の攻撃の段の拘束（Push.steer。Attribute の Startup がある）は、外すまでの間、入力の方向への向きの補正と横の調整をする
-- （#99 の PM判断 2026-10-23。計算は ReplicatedStorage.Shared.KogekiHosei、値は Config.luau の Bukishu 節の Steer）。
-- - 段の始めの向き（Attribute の Base。攻撃の入力に添えた方向からサーバーが決める）があれば、その向きへ向き直る
--   （次の段の始めで向きを選び直せる）。無ければ今の向きのまま
-- - 発生の前は段の始めの向きから TurnBefore 度まで、振り始めてからはそのときの向きからさらに TurnAfter 度まで、
--   TurnSpeed 度/秒で入力の方向へ回す。HumanoidRootPart の回転だけを書き、位置は書かない
-- - 拘束の速さ（前進）の向きを今の向きに合わせ、横の入力で、1段の合計 Side スタッドまで横の速さを足す。
--   動かすのは拘束（物理）なので、壁・道の障壁・落石の岩は当たりで止まり、すり抜けない
-- - 物理を進めた時間で Duration 秒たったら外す（前進の量をそろえる）
-- - 拘束に Attribute の Tomari があれば（武器種の Fumikomi。#141）、毎フレーム、今の向きの前の道にいる一番近い敵軍の体の手前で
--   前進を止め、足元の床の端の手前で前進と横の動きを止める。体どうしはぶつからないので、止めないと相手を通り越す
-- - 段の途中の方向の入力は Humanoid.MoveDirection。Player の Attribute の KogekiHoseiInput（窓口の SetKogekiHoseiInput）が
--   あればそれを使う（段の始めの向きに使うかはサーバーが決めて Base に書く）
-- - 段ごとの結果を新しい順に LocalPlayer の Attribute の KogekiHoseiLog に書く（確認用。README「設計メモ」）

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local KogekiHosei = require(ReplicatedStorage.Shared.KogekiHosei)

local PushController = {}

local NAME = "Push"
-- 補正の記録を覚えておく件数
local LOG_MAX = 20
-- 拘束の中の LinearVelocity が届くのを待つ秒数
local CONSTRAINT_WAIT = 1
-- 前進を止める相手のいるフォルダ（EnemyService と JoninKotaiService）と、敵軍の体の衝突のグループ（CollisionGroups.ENEMY）
local AITE_FOLDERS = { "Enemies", "JoninKotai" }
local ENEMY_GROUP = "Enemy"
-- 足元を確かめる点の、動く先からさらに前への距離と、立っている高さより下へ探す深さ（スタッド）と、床とみなす面の法線の上向きの
-- 成分の下限（FumikomiDosa と同じ考え方）
local YUKA_MAE = 0.5
local YUKA_FUKASA = 2
local YUKA_NORMAL_Y = 0.7

-- 補正の記録（新しい順）
local logEntries: { string } = {}
-- 今、向きを補正している拘束。新しい拘束が届いたら前の補正をやめる
local steering: Instance? = nil

local function numberAttribute(instance: Instance, name: string): number
	local value = instance:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

-- 段の途中の方向の入力（水平の x と z）。窓口で入力を決めていればそれを使う
local function inputOf(humanoid: Humanoid?): KogekiHosei.Input?
	local test = Players.LocalPlayer:GetAttribute(KogekiHosei.INPUT_ATTRIBUTE)
	if typeof(test) == "Vector3" then
		return { x = test.X, z = test.Z }
	end
	if not humanoid then
		return nil
	end
	local move = humanoid.MoveDirection
	return { x = move.X, z = move.Z }
end

local function yawOfRoot(root: BasePart): number
	local look = root.CFrame.LookVector
	return KogekiHosei.yawOf(look.X, look.Z)
end

-- 向きだけを yaw（度）にする。位置は変えない
local function face(root: BasePart, yaw: number)
	root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, math.rad(yaw), 0)
end

-- 符号つきで小数 digits 桁の文字列。丸めて 0 になる値は符号を付けない（-0 と出さない）
local function signed(value: number, digits: number): string
	local text = string.format(`%.{digits}f`, value)
	if tonumber(text) == 0 then
		return string.format(`%.{digits}f`, 0)
	end
	return if value > 0 then `+{text}` else text
end

local function addLog(line: string)
	table.insert(logEntries, 1, `{string.format("%.1f", time())} {line}`)
	while #logEntries > LOG_MAX do
		table.remove(logEntries)
	end
	Players.LocalPlayer:SetAttribute(KogekiHosei.LOG_ATTRIBUTE, table.concat(logEntries, "\n"))
end

-- 1段の補正の結果を記録に書く。1件は「入室からの秒 技 選び直し 発生前 振り始め（回した角度。右回りが正、度）
-- 横 動かした量の合計（右が正の差し引き） 実移動 前 右（段の始めの向きで測った実際の移動、スタッド） 前進（段の前進の量）
-- [中断]」。中断は、持続の終わりより前に拘束が外れたか、次の拘束が届いたとき
local function logResult(
	label: string,
	state: KogekiHosei.State,
	origin: Vector3,
	root: BasePart,
	advance: number,
	interrupted: boolean
)
	local reselect, before, after = KogekiHosei.turned(state)
	local moved = root.Position - origin
	local fx, fz = KogekiHosei.lookOf(state.base)
	local rx, rz = KogekiHosei.rightOf(state.base)
	addLog(
		`{label} 選び直し {signed(reselect, 0)} 発生前 {signed(before, 1)} 振り始め {signed(after, 1)}`
			.. ` 横 {string.format("%.2f", state.sideUsed)}（{signed(state.sideNet, 2)}）`
			.. ` 実移動 前 {signed(moved.X * fx + moved.Z * fz, 2)} 右 {signed(moved.X * rx + moved.Z * rz, 2)}`
			.. ` 前進 {string.format("%.2f", advance)}{if interrupted then " 中断" else ""}`
	)
end

-- 前進を止める相手（敵軍の倒れていない体）の位置と半径
local function aiteOf(): { KogekiHosei.Aite }
	local list: { KogekiHosei.Aite } = {}
	for _, name in AITE_FOLDERS do
		local folder = workspace:FindFirstChild(name)
		for _, model in if folder then folder:GetChildren() else {} do
			local part = model:FindFirstChild("HumanoidRootPart")
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			if
				part
				and part:IsA("BasePart")
				and part.CollisionGroup == ENEMY_GROUP
				and humanoid
				and humanoid.Health > 0
			then
				table.insert(list, { position = part.Position, radius = math.max(part.Size.X, part.Size.Z) / 2 })
			end
		end
	end
	return list
end

-- root から水平の (x, z) へ distance 動いた先の足元に床があるか
local function yukaOf(
	character: Model,
	root: BasePart,
	humanoid: Humanoid,
	x: number,
	z: number,
	distance: number
): boolean
	local length = math.sqrt(x * x + z * z)
	if length < 1e-6 then
		return true
	end
	local along = distance + YUKA_MAE
	local point = root.Position + Vector3.new(x / length * along, 0, z / length * along)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	params.CollisionGroup = root.CollisionGroup
	local below =
		workspace:Raycast(point, Vector3.new(0, -(humanoid.HipHeight + root.Size.Y / 2 + YUKA_FUKASA), 0), params)
	return below ~= nil and below.Normal.Y >= YUKA_NORMAL_Y
end

-- 拘束を、届いてから Duration 秒で外す
local function removeLater(child: Instance)
	local duration = child:GetAttribute("Duration")
	if type(duration) ~= "number" then
		return
	end
	task.delay(duration, function()
		if child.Parent then
			child:Destroy()
		end
	end)
end

-- 地上の攻撃の段の拘束の間、向きの補正と横の調整をする。届いてから物理を進めた時間で Duration 秒たったら外す
local function steer(character: Model, root: BasePart, attachment: Instance)
	local found = attachment:FindFirstChildWhichIsA("LinearVelocity")
		or attachment:WaitForChild("LinearVelocity", CONSTRAINT_WAIT)
	if not found or not found:IsA("LinearVelocity") or attachment.Parent ~= root then
		removeLater(attachment)
		return
	end
	local constraint = found :: LinearVelocity
	local duration = numberAttribute(attachment, "Duration")
	local startup = numberAttribute(attachment, "Startup")
	local advanceFrom = numberAttribute(attachment, "AdvanceFrom")
	local speed = numberAttribute(attachment, "Speed")
	local params: KogekiHosei.Steer = {
		TurnBefore = numberAttribute(attachment, "TurnBefore"),
		TurnAfter = numberAttribute(attachment, "TurnAfter"),
		TurnSpeed = numberAttribute(attachment, "TurnSpeed"),
		Side = numberAttribute(attachment, "Side"),
	}
	local tomari = attachment:GetAttribute("Tomari")
	local fumikomi = if type(tomari) == "number"
		then { Tomari = tomari, Haba = numberAttribute(attachment, "Haba") }
		else nil
	local labelValue = attachment:GetAttribute("Label")
	local label = if type(labelValue) == "string" then labelValue else "?"
	local humanoid = character:FindFirstChildOfClass("Humanoid")

	steering = attachment
	local origin = root.Position
	-- 段の始めの向きはサーバーが決めた Base（当たりと同じ向き）。無ければ今の向きのまま
	local base = attachment:GetAttribute("Base")
	local startInput: KogekiHosei.Input? = nil
	if type(base) == "number" then
		local x, z = KogekiHosei.lookOf(base)
		startInput = { x = x, z = z }
	end
	local state = KogekiHosei.start(yawOfRoot(root), startInput, startup, duration - startup, advanceFrom)
	local faced = yawOfRoot(root)
	-- share は前進の速さに掛ける割合（持続の終わりをまたぐフレームで縮める）。dt は今のフレームの長さ（最初の 1 回は省く）
	local function apply(side: number, share: number, dt: number?)
		if math.abs(KogekiHosei.angleDiff(state.yaw, faced)) > 1e-3 then
			face(root, state.yaw)
			faced = state.yaw
		end
		local advance = speed * share
		if fumikomi and dt and advance > 0 then
			local position = root.Position
			local lookX, lookZ = KogekiHosei.lookOf(state.yaw)
			advance = KogekiHosei.fumikomiOf(advance * dt, position.X, position.Z, lookX, lookZ, aiteOf(), fumikomi)
				/ dt
		end
		local x, z = KogekiHosei.velocity(state.yaw, advance, side)
		if
			fumikomi
			and dt
			and humanoid
			and not yukaOf(character, root, humanoid, x, z, math.sqrt(x * x + z * z) * dt)
		then
			x, z = 0, 0
		end
		constraint.PlaneVelocity = Vector2.new(x, z)
	end
	apply(0, if advanceFrom > 0 then 0 else 1)

	local connection: RBXScriptConnection
	connection = RunService.PreSimulation:Connect(function(dt: number)
		local replaced = steering ~= attachment or attachment.Parent ~= root or root.Parent == nil
		if replaced or KogekiHosei.isOver(state) then
			connection:Disconnect()
			if steering == attachment then
				steering = nil
			end
			if not replaced then
				attachment:Destroy()
			end
			logResult(label, state, origin, root, speed * (duration - advanceFrom), replaced)
			return
		end
		local side, share
		state, side, share = KogekiHosei.update(state, params, dt, inputOf(humanoid))
		apply(side, share, dt)
	end)
end

local function watch(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root or not root:IsA("BasePart") then
		return
	end
	root.ChildAdded:Connect(function(child)
		if child.Name ~= NAME then
			return
		end
		-- 新しい拘束が届いたら、前の段の補正はやめる
		steering = nil
		if type(child:GetAttribute("Startup")) == "number" then
			task.spawn(steer, character, root, child)
		else
			removeLater(child)
		end
	end)
end

function PushController.start()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end
end

return PushController
