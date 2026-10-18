--!strict
-- プレイヤーの被ダメージの窓口。敵・秘計など、プレイヤーにダメージを与える処理はすべて damage を通す。
-- 無敵・ガード・防御の軽減・反応・奥義ゲージの増加は ReplicatedStorage.Shared.Damage が決める。
-- ここは体力を減らし、奥義ゲージを足し、のけぞり・ダウン・ガードの硬直を ActionService で始める。
-- 効果音は、体力が減ったときに被弾（Hurt）、ガードで受けたときに Guard、ダウンしたときに Down を、プレイヤーの位置で鳴らす。
-- 吹き飛びと打ち上げでは、被弾とダウンの音が一緒に鳴る。
-- のけぞらない状態（秘計の鬼神化）かは、addNoFlinchProvider で登録した関数に聞く。
-- 再出撃の保護（protect）は、キャラクターに ForceField（見える泡）を付けて無敵にする（Damage.luau の forceField）。
-- 決めた秒数で切れ、攻撃・奥義・秘計を始めると決まったら、中身より先に外す（ActionService.onOffense）。
-- 出せなかった入力では外さない。秘計の発動に失敗したら、外した保護を残りの秒数で戻す。
-- 切れる時刻はキャラクターの Attribute の HogoUntil（Saishutsugeki.HOGO_ATTRIBUTE。ActionService.now の時計）に書く。
-- クライアントの HUD はこの Attribute で「再出撃保護中」と残りの秒数を出す

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Damage = require(ReplicatedStorage.Shared.Damage)
local Saishutsugeki = require(ReplicatedStorage.Shared.Saishutsugeki)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ActionService = require(script.Parent.ActionService)
local PlayerService = require(script.Parent.PlayerService)

-- 無敵とのけぞらない間が切れる時刻
type Record = {
	invulnerableUntil: number,
	flinchImmuneUntil: number,
}

local DamageService = {}

local records: { [Player]: Record } = {}
-- プレイヤーがのけぞらない状態かを返す関数（秘計の鬼神化が登録する）
local noFlinchProviders: { (Player) -> boolean } = {}

-- 窓口の Damage で攻撃元を置く、プレイヤーからの距離（スタッド）
local DEBUG_ORIGIN_DISTANCE = 5

-- 再出撃の保護の ForceField の名前と、保護が切れる時刻を書くキャラクターの Attribute
local HOGO_NAME = "SaishutsugekiHogo"
local HOGO_ATTRIBUTE = Saishutsugeki.HOGO_ATTRIBUTE

-- 再出撃の保護を seconds 秒つける。持つ間は被ダメージも被弾の反応も受けない。
-- 攻撃・奥義・秘計を始めると外れる（onOffense）。キャラクターがいなければ false
function DamageService.protect(player: Player, seconds: number): boolean
	local character = player.Character
	if not character or seconds <= 0 then
		return false
	end
	DamageService.unprotect(player)
	local field = Instance.new("ForceField")
	field.Name = HOGO_NAME
	field.Visible = true
	field.Parent = character
	local untilAt = ActionService.now() + seconds
	character:SetAttribute(HOGO_ATTRIBUTE, untilAt)
	task.delay(seconds, function()
		if field.Parent then
			field:Destroy()
		end
		if character:GetAttribute(HOGO_ATTRIBUTE) == untilAt then
			character:SetAttribute(HOGO_ATTRIBUTE, nil)
		end
	end)
	return true
end

-- 再出撃の保護を外す。外したら true
function DamageService.unprotect(player: Player): boolean
	local character = player.Character
	if not character then
		return false
	end
	character:SetAttribute(HOGO_ATTRIBUTE, nil)
	local field = character:FindFirstChild(HOGO_NAME)
	if field then
		field:Destroy()
		return true
	end
	return false
end

-- 再出撃の保護の残りの秒数。保護が無ければ 0
function DamageService.hogoLeft(player: Player): number
	local character = player.Character
	if not character or not character:FindFirstChild(HOGO_NAME) then
		return 0
	end
	local untilAt = character:GetAttribute(HOGO_ATTRIBUTE)
	if type(untilAt) ~= "number" then
		return 0
	end
	return math.max(untilAt - ActionService.now(), 0)
end

-- プレイヤーがのけぞらない状態かを返す関数を登録する。どれかが true を返せば、のけぞりを起こさない
function DamageService.addNoFlinchProvider(provider: (Player) -> boolean)
	table.insert(noFlinchProviders, provider)
end

local function isNoFlinch(player: Player): boolean
	for _, provider in noFlinchProviders do
		if provider(player) then
			return true
		end
	end
	return false
end

-- 攻撃をプレイヤーに当てて、その結果を返す。倒れているかキャラクターが無ければ nil
function DamageService.damage(player: Player, attack: Damage.Attack): Damage.Outcome?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local record = records[player]
	if not character or not humanoid or humanoid.Health <= 0 or not record then
		return nil
	end

	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end

	local t = ActionService.now()
	local action, startedAt = ActionService.current(player)
	local outcome = Damage.resolve({
		action = action,
		startedAt = startedAt,
		defense = PlayerService.getStats(player).Defense,
		forceField = character:FindFirstChildOfClass("ForceField") ~= nil,
		invulnerableUntil = record.invulnerableUntil,
		flinchImmuneUntil = record.flinchImmuneUntil,
		noFlinch = isNoFlinch(player),
		position = root.Position,
		facing = root.CFrame.LookVector,
	}, attack, t)
	record.invulnerableUntil = outcome.invulnerableUntil
	record.flinchImmuneUntil = outcome.flinchImmuneUntil

	if outcome.amount > 0 then
		humanoid.Health = math.max(humanoid.Health - outcome.amount, 0)
		SoundPlayer.playAt("Hurt", root)
	elseif outcome.result == "Guard" then
		SoundPlayer.playAt("Guard", root)
	end
	if outcome.gauge > 0 then
		PlayerService.addOugiGauge(player, outcome.gauge)
	end
	-- 体力が尽きて倒れたときは、反応を始めず、ダウンの音も鳴らさない
	if outcome.action and humanoid.Health > 0 then
		ActionService.interrupt(player, outcome.action)
		if outcome.action == "Down" then
			SoundPlayer.playAt("Down", root)
		end
	end
	return outcome
end

local function track(player: Player)
	records[player] = { invulnerableUntil = 0, flinchImmuneUntil = 0 }
	-- 出現し直したら、無敵とのけぞらない間を消す
	player.CharacterAdded:Connect(function()
		records[player] = { invulnerableUntil = 0, flinchImmuneUntil = 0 }
	end)
end

local function registerDebugCommands()
	DebugCommand.register(
		"Damage",
		`<プレイヤー名> <威力> [{table.concat(Damage.reactions, "|")}] [Front|Back|Left|Right]`,
		`被ダメージの窓口で攻撃を当てる。反応の既定は Flinch、攻撃元はプレイヤーの向きから見た方向へ {DEBUG_ORIGIN_DISTANCE} スタッド（既定は Front）`,
		function(name, power, reaction, side)
			local player = DebugCommand.findPlayer(name)
			local amount = DebugCommand.toNumber(power, "威力")
			local kind = reaction or "Flinch"
			if not table.find(Damage.reactions, kind) then
				error(`反応は {table.concat(Damage.reactions, "、")} のどれか（{tostring(kind)}）`, 0)
			end
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if not root or not humanoid then
				return `{player.Name} のキャラクターがいない`
			end
			local frame = root.CFrame
			local directions: { [string]: Vector3 } = {
				Front = frame.LookVector,
				Back = -frame.LookVector,
				Right = frame.RightVector,
				Left = -frame.RightVector,
			}
			local direction = directions[side or "Front"]
			if not direction then
				error(`向きは Front、Back、Left、Right のどれか（{tostring(side)}）`, 0)
			end

			local before = humanoid.Health
			local outcome = DamageService.damage(player, {
				origin = root.Position + direction * DEBUG_ORIGIN_DISTANCE,
				power = amount,
				reaction = kind :: Damage.Reaction,
			})
			if not outcome then
				return `{player.Name} は倒れている`
			end
			return string.format(
				"%s: %s（ダメージ %.2f、反応 %s、体力 %.1f → %.1f、行動 %s）",
				player.Name,
				outcome.result,
				outcome.amount,
				outcome.action or "なし",
				before,
				humanoid.Health,
				tostring(ActionService.current(player))
			)
		end
	)
end

function DamageService.start()
	-- 攻撃・奥義・秘計を始めると決まったら、中身より先に再出撃の保護を外す（守られたまま攻撃させない）。
	-- 秘計の発動に失敗したときのために、残りの秒数で戻す関数を返す
	ActionService.onOffense(function(player: Player, action: string): (() -> ())?
		local left = DamageService.hogoLeft(player)
		if not DamageService.unprotect(player) then
			return nil
		end
		print(
			string.format(
				"[Saishutsugeki] %s の保護を、%s を始めたので外した（残り %.1f 秒）",
				player.Name,
				action,
				left
			)
		)
		return function()
			if left > 0 and DamageService.protect(player, left) then
				print(
					string.format(
						"[Saishutsugeki] %s の %s は出せなかったので、保護を戻した（残り %.1f 秒）",
						player.Name,
						action,
						left
					)
				)
			end
		end
	end)
	Players.PlayerAdded:Connect(track)
	for _, player in Players:GetPlayers() do
		track(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		records[player] = nil
	end)
	registerDebugCommands()
end

return DamageService
