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
-- - 拘束に Attribute の Tomari があれば（武器種の Fumikomi。#141）、毎フレーム、今の向きの前の道にいる一番近い敵軍の体と、立って
--   いる罠の置物（#565。workspace.Wana の Model の Hako。置物は地域の縁から 7〜15 しか離れていないので、連撃の踏み込みで通り越して
--   地域へ入らない）の手前で前進を止め、足元の床の端の手前で前進と横の動きを止める。体どうしはぶつからないので、止めないと相手を通り越す
-- - 段の途中の方向の入力は Humanoid.MoveDirection。Player の Attribute の KogekiHoseiInput（窓口の SetKogekiHoseiInput）が
--   あればそれを使う（段の始めの向きに使うかはサーバーが決めて Base に書く）
-- - 段ごとの結果を新しい順に LocalPlayer の Attribute の KogekiHoseiLog に書く（確認用。README「設計メモ」）
--
-- 無双の最終段の吹き飛びの拘束（Push.tobi。Attribute の TobiV がある。#108 の PM判断 2026-11-04 21:04）は、攻撃元の方を向かせ、物理を進める前に
-- 毎フレーム、拘束の速さを軌道どおりに書く（水平はそのまま、上下は重力で減る。計算は ReplicatedStorage.Shared.MusouFuttobi、値は Config.luau の
-- MusouFuttobi 節）。動かすのは拘束（物理）なので壁・柵・落石の岩は当たりで止まり、位置は書かない（押し付け続けないよう、前の面へ向かう水平の速さは消す）。
-- 落ちている途中で足の下に床が見えたか、下へ進めなくなったら、拘束を外して水平の速さを止める。Duration 秒たっても着かなければ（段差の下や奈落）
-- 拘束を外し、Roblox の物理で落とす。結果は新しい順に LocalPlayer の Attribute の MusouFuttobiLog に書く（確認用）

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local KogekiHosei = require(ReplicatedStorage.Shared.KogekiHosei)
local MusouFuttobi = require(ReplicatedStorage.Shared.MusouFuttobi)
local Wana = require(ReplicatedStorage.Shared.Wana)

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
-- 無双の吹き飛びで、足の下を探す長さに足す余裕と、前の壁を探す長さに足す余裕（スタッド）。足の下は早く見つけると手前で水平が止まって
-- 飛びが短くなる（2026-11-04 の Studio で 0.3 に今のフレームの落ちる分を足したら 20.2 の見積もりに 17.3）
local TOBI_YUKA_YOYU = 0.05
local TOBI_KABE_YOYU = 0.1
-- 無双の吹き飛びで、1 フレームにこれより速く落ちる分だけ足の下を先まで探す（スタッド。高い所から落ちるとき）
local TOBI_HAYAI_RAKKA = 1
-- 無双の吹き飛びで、書いた速さよりこれ以上遅く落ちている（スタッド/秒）のが TOBI_TOMARU_BYO 秒続いたら、下へ進めないとみなす
-- （床とみなさない急な面の上など。押し付け続けない）
local TOBI_TOMARU_SA = 15
local TOBI_TOMARU_BYO = 0.1
-- 無双の吹き飛びで、飛び終えてからもしばらく Humanoid を物理で倒れ込ませない秒。段差の角に当たると FallingDown に入り、行動が明けた後も
-- 約 3 秒動けない（2026-11-04 の Studio）。下忍や将と同じく倒れる姿はモーションで見せる
local TOBI_TAORENAI_BYO = 1.5
-- 体の上の向きの上向きの成分がこれより小さければ、傾いているとみなす
local TOBI_MASSUGU = 0.999

-- 補正の記録（新しい順）
local logEntries: { string } = {}
-- 無双の吹き飛びの記録（新しい順）
local tobiLog: { string } = {}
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

-- 前進を止める相手（敵軍の倒れていない体と、立っている罠の置物。#565）の位置と半径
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
	local wana = workspace:FindFirstChild(Wana.FOLDER)
	for _, model in if wana then wana:GetChildren() else {} do
		local hako = model:FindFirstChild("Hako")
		if model:GetAttribute("Jotai") == Wana.KAKATTE and hako and hako:IsA("BasePart") then
			table.insert(list, { position = hako.Position, radius = math.max(hako.Size.X, hako.Size.Z) / 2 })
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

-- 飛んでいる間の Humanoid の扱いを jotai にする（Config.luau の MusouFuttobi 節の Jotai）。戻す関数を返す
local function tobiJotai(humanoid: Humanoid, jotai: unknown): () -> ()
	if jotai == "PlatformStand" then
		humanoid.PlatformStand = true
		return function()
			humanoid.PlatformStand = false
		end
	elseif jotai == "Physics" then
		humanoid:ChangeState(Enum.HumanoidStateType.Physics)
		return function()
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end
	return function() end
end

-- 物理で倒れ込む状態を止める。戻す関数を返す。戻す時刻までに次の飛びが始まっていたら、そちらの飛びが戻す
local taorenaiKaisu = 0
local function taorenai(humanoid: Humanoid): () -> ()
	taorenaiKaisu += 1
	local kaisu = taorenaiKaisu
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	return function()
		task.delay(TOBI_TAORENAI_BYO, function()
			if kaisu == taorenaiKaisu and humanoid.Parent then
				humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
				humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
			end
		end)
	end
end

-- 飛びの結果を記録に書く。1件は「入室からの秒 水平 最高 滞空 壁に当たった回数 終わり方」
local function addTobiLog(line: string)
	table.insert(tobiLog, 1, `{string.format("%.1f", time())} {line}`)
	while #tobiLog > LOG_MAX do
		table.remove(tobiLog)
	end
	Players.LocalPlayer:SetAttribute(MusouFuttobi.LOG_ATTRIBUTE, table.concat(tobiLog, "\n"))
end

-- 無双の最終段の吹き飛びの拘束の間、速さを軌道どおりに書き、床に着いたら外す
local function tobi(character: Model, root: BasePart, attachment: Instance)
	local found = attachment:FindFirstChildWhichIsA("LinearVelocity")
		or attachment:WaitForChild("LinearVelocity", CONSTRAINT_WAIT)
	local shosoku = attachment:GetAttribute("TobiV")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if
		not found
		or not found:IsA("LinearVelocity")
		or attachment.Parent ~= root
		or typeof(shosoku) ~= "Vector3"
		or not humanoid
	then
		removeLater(attachment)
		return
	end
	local constraint = found :: LinearVelocity
	local gravity = numberAttribute(attachment, "Gravity")
	local saidai = numberAttribute(attachment, "Duration")
	steering = attachment
	local origin = root.Position
	-- 攻撃元の方を向いて、背中の方へ飛ぶ（下忍と同じ）
	local flat = Vector3.new(shosoku.X, 0, shosoku.Z)
	if flat.Magnitude > 1e-3 then
		root.CFrame = CFrame.lookAt(origin, origin - flat.Unit)
	end
	local rotation = root.CFrame.Rotation
	local modosu = tobiJotai(humanoid, attachment:GetAttribute("Jotai"))
	local taoreModosu = taorenai(humanoid)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	params.CollisionGroup = root.CollisionGroup
	local radius = math.max(root.Size.X, root.Size.Z) / 2
	local velocity = shosoku
	local t, saiko, kabeKaisu, tomaru = 0, origin.Y, 0, 0
	local connection: RBXScriptConnection
	-- tomeru なら水平の速さを止める。着地（Chakuchi）は上下も止め、Humanoid の足の高さへ戻るのに任せる
	local function owaru(naze: string, tomeru: boolean)
		connection:Disconnect()
		if steering == attachment then
			steering = nil
		end
		modosu()
		taoreModosu()
		if root.Parent then
			-- 倒れ込む状態（Jotai）にして傾いた体の向きを戻す
			if root.CFrame.UpVector.Y < TOBI_MASSUGU then
				root.CFrame = CFrame.new(root.Position) * rotation
			end
			if tomeru then
				local y = if naze == "Chakuchi" then 0 else root.AssemblyLinearVelocity.Y
				root.AssemblyLinearVelocity = Vector3.new(0, y, 0)
			end
		end
		if attachment.Parent == root then
			attachment:Destroy()
		end
		local moved = root.Position - origin
		addTobiLog(
			`水平 {string.format("%.2f", Vector3.new(moved.X, 0, moved.Z).Magnitude)}`
				.. ` 最高 {string.format("%.2f", saiko - origin.Y)} 滞空 {string.format("%.2f", t)} 壁 {kabeKaisu} {naze}`
		)
	end
	connection = RunService.PreSimulation:Connect(function(dt: number)
		if steering ~= attachment or attachment.Parent ~= root or root.Parent == nil or humanoid.Health <= 0 then
			owaru("Yame", false)
			return
		end
		t += dt
		local position = root.Position
		saiko = math.max(saiko, position.Y)
		if t >= saidai then
			owaru("Saidai", false)
			return
		end
		-- これから進めるフレームの真ん中の速さを書く（フレームの終わりの速さでは 1 フレーム分低く短くなる。2026-11-04 の Studio で最高 1.79・水平 19.14）
		local naka = t - dt / 2
		local now = MusouFuttobi.sokudoAt(velocity, gravity, naka)
		if now.Y <= 0 then
			-- 落ちている途中で足の下に床が見えたら着いた。Humanoid の FloorMaterial と状態は見ない（2026-11-04 の Studio で、最高点の 1.79 スタッド上でも
			-- Running のまま床の素材を返し、頂点で外れて 9 スタッドしか飛ばなかった）
			local hayasa = math.max(-now.Y * dt - TOBI_HAYAI_RAKKA, 0)
			local depth = humanoid.HipHeight + root.Size.Y / 2 + TOBI_YUKA_YOYU + hayasa
			local below = workspace:Raycast(position, Vector3.new(0, -depth, 0), params)
			if below and below.Normal.Y >= YUKA_NORMAL_Y then
				owaru("Chakuchi", true)
				return
			end
			tomaru = if root.AssemblyLinearVelocity.Y > now.Y + TOBI_TOMARU_SA then tomaru + dt else 0
			if tomaru >= TOBI_TOMARU_BYO then
				owaru("Tomaru", true)
				return
			end
		end
		-- 前の壁へ向かう水平の速さを消す（壁の手前で止まるのは物理の当たり）
		local suihei = Vector3.new(now.X, 0, now.Z)
		if suihei.Magnitude > 1e-3 then
			local reach = radius + suihei.Magnitude * dt + TOBI_KABE_YOYU
			local front = workspace:Raycast(position, suihei.Unit * reach, params)
			if front and front.Normal.Y < YUKA_NORMAL_Y then
				velocity = MusouFuttobi.kabeSokudo(velocity, front.Normal)
				now = MusouFuttobi.sokudoAt(velocity, gravity, naka)
				kabeKaisu += 1
			end
		end
		constraint.VectorVelocity = now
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
		elseif child:GetAttribute("TobiV") ~= nil then
			task.spawn(tobi, character, root, child)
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
