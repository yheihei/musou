--!strict
-- 兵站切断（#101 の PM判断 2026-11-04 20:49。本人の「兵站が切れた場所で戦っているとHP以外の能力値が0.8倍」「敵も同じ」）を、プレイヤーと部隊の
-- 下忍の個体へ反映する。判定と倍率は ReplicatedStorage.Shared.HeitanSetsudan、区域の一覧は ShihaiAreaService、値は Config.luau の
-- HeitanSetsudan 節にある。上忍と首領は JoninService（部隊を進める間隔）が Jonin.setHeitanSetsudan で、部隊の交戦の押す力と進む速さは
-- ButaiService が、同じ区域の判定から決める。
--
-- - Config.luau の Interval ごとに見回る。プレイヤーは体の位置で決め、能力値の補正（PlayerService.addModifierProvider）に攻撃・防御・歩く速さ・
--   攻撃の速さの 0.8 を1度だけ足す。補正は getStats が基本値から毎回求めるので累積しない。体力の最大と今の体力は変えない
-- - 攻撃と防御と攻撃の速さは使うときに getStats から読むので、次の判定・次の被弾・次の行動から効く（出している行動のタイムラインは始めた時の
--   速さのまま）。歩く速さは出現と行動の変わり目でしか当てないので、切断の状態が変わったら ActionService.refreshWalkSpeed で当て直す
-- - 切断の間、体にタグ（HeitanSetsudan.TAG）を付ける。クライアントの HeitanSetsudanController が足元の沈んだ色と下へ落ちる粒と短い文を出す。
--   出現し直した体にも次の見回りで付ける。戦闘の外では区域の一覧が空なので外れる
-- - 下忍の個体は部隊の位置で決める（EnemyService.syncHeitanSetsudan。部隊ごとに1体だけに表示のタグを付ける）
-- - 窓口の DumpHeitanSetsudan で、孤立した拠点と、誰が切断の区域かと今の値を読む。確認で拠点のつなぎを切るのは BlockTsunagari

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Gun = require(ReplicatedStorage.Shared.Gun)
local HeitanSetsudan = require(ReplicatedStorage.Shared.HeitanSetsudan)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local Stats = require(ReplicatedStorage.Shared.Stats)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ActionService = require(script.Parent.ActionService)
local ButaiService = require(script.Parent.ButaiService)
local EnemyService = require(script.Parent.EnemyService)
local JoninKotaiService = require(script.Parent.JoninKotaiService)
local JoninService = require(script.Parent.JoninService)
local PlayerService = require(script.Parent.PlayerService)
local ShihaiAreaService = require(script.Parent.ShihaiAreaService)

local HeitanSetsudanService = {}

-- プレイヤーの軍
local PLAYER_GUN: Gun.Gun = "Mikatagun"

-- プレイヤーから引く、切断の区域を作っている拠点の ID。切断でなければ無い
local kyotenOf: { [Player]: string } = {}

local function refreshPlayer(player: Player)
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local kyotenId: string? = nil
	if root and root:IsA("BasePart") then
		local position = root.Position
		kyotenId = ShihaiAreaService.setsudanKyotenAt(PLAYER_GUN, { x = position.X, z = position.Z })
	end
	local before = kyotenOf[player]
	kyotenOf[player] = kyotenId
	if character then
		local setsudan = kyotenId ~= nil
		if CollectionService:HasTag(character, HeitanSetsudan.TAG) ~= setsudan then
			if setsudan then
				CollectionService:AddTag(character, HeitanSetsudan.TAG)
			else
				CollectionService:RemoveTag(character, HeitanSetsudan.TAG)
			end
		end
	end
	if (before ~= nil) ~= (kyotenId ~= nil) then
		ActionService.refreshWalkSpeed(player)
	end
end

local function refreshKotai()
	EnemyService.syncHeitanSetsudan(function(butaiId: string): boolean
		local butai = ButaiService.get(butaiId)
		return butai ~= nil and ButaiService.heitanSetsudanOf(butai)
	end)
end

local function refresh()
	for _, player in Players:GetPlayers() do
		refreshPlayer(player)
	end
	refreshKotai()
end

local function round(value: number): number
	return math.round(value * 100) / 100
end

-- 能力値の5項目を小さく丸めた表
local function valuesOf(stats: Stats.Values): { [string]: number }
	local source: { [string]: number } = stats :: any
	local values = {}
	for _, name in Stats.names do
		values[name] = round(source[name])
	end
	return values
end

local function describePlayer(player: Player): { [string]: any }
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local base = Stats.baseOf(PlayerService.getCharacterId(player))
	return {
		name = player.Name,
		kyoten = kyotenOf[player],
		setsudan = kyotenOf[player] ~= nil,
		stats = valuesOf(PlayerService.getStats(player)),
		kihon = if base then valuesOf(base) else nil,
		health = if humanoid then round(humanoid.Health) else nil,
		maxHealth = if humanoid then round(humanoid.MaxHealth) else nil,
		-- 体に当たっている歩く速さ（歩きを止める行動の間は 0）
		walkSpeed = if humanoid then round(humanoid.WalkSpeed) else nil,
		hyoji = if character then CollectionService:HasTag(character, HeitanSetsudan.TAG) else false,
	}
end

local function describeJonin(jonin: Jonin.Jonin): { [string]: any }
	local model = JoninKotaiService.modelOf(jonin.id)
	local humanoid = if model then model:FindFirstChildOfClass("Humanoid") else nil
	return {
		id = jonin.id,
		gun = jonin.gun,
		shuryo = jonin.shuryo,
		kyoten = ShihaiAreaService.setsudanKyotenAt(jonin.gun, jonin.position),
		setsudan = jonin.heitanSetsudan,
		shihaiArea = jonin.shihaiArea,
		stats = valuesOf(jonin.stats),
		-- 軍と人数の補正まで（支配エリア・切断・秘計の前）。切断なら stats は攻撃・防御・歩く速さ・攻撃の速さが 0.8 倍
		kihon = valuesOf(Stats.compute(Stats.npcBaseOf(jonin.shuryo, jonin.id), jonin.modifiers)),
		health = round(jonin.health),
		-- 個体が出ていれば、体に当たっている歩く速さと表示のタグ
		walkSpeed = if humanoid then round(humanoid.WalkSpeed) else nil,
		hyoji = if model then CollectionService:HasTag(model, HeitanSetsudan.TAG) else nil,
	}
end

local function describe(x: number?, z: number?): { [string]: any }
	local koritsu = {}
	for _, kyoten in ShihaiAreaService.koritsuList() do
		table.insert(koritsu, { id = kyoten.id, gun = kyoten.gun, center = { round(kyoten.x), round(kyoten.z) } })
	end
	local players = {}
	for _, player in Players:GetPlayers() do
		table.insert(players, describePlayer(player))
	end
	local jonin = {}
	for _, item in JoninService.list() do
		table.insert(jonin, describeJonin(item))
	end
	-- 部隊は切断の部隊だけ出す（兵数は変えないので確かめる値は速さと個体）
	local kotai = EnemyService.heitanSetsudanKotai()
	local butai = {}
	for _, item in ButaiService.list() do
		if ButaiService.heitanSetsudanOf(item) then
			table.insert(butai, {
				id = item.id,
				gun = item.gun,
				kyoten = ShihaiAreaService.setsudanKyotenAt(item.gun, item.position),
				heisu = item.heisu,
				speed = round(ButaiService.idoSpeedOf(item)),
				shihaiArea = ButaiService.shihaiAreaOf(item),
				kotai = kotai[item.id],
			})
		end
	end
	local at = nil
	if x and z then
		at = {}
		for _, gun in Gun.list do
			at[gun] = ShihaiAreaService.setsudanKyotenAt(gun, { x = x, z = z })
		end
	end
	return {
		bairitsu = Config.HeitanSetsudan,
		oshi = round(HeitanSetsudan.pushOf(true)),
		radius = Config.ShihaiArea.Radius,
		koritsu = koritsu,
		at = at,
		players = players,
		jonin = jonin,
		butai = butai,
	}
end

function HeitanSetsudanService.start()
	PlayerService.addModifierProvider(function(player: Player): { Stats.Modifier }
		return HeitanSetsudan.modifiersOf(kyotenOf[player] ~= nil)
	end)
	Players.PlayerRemoving:Connect(function(player)
		kyotenOf[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(Config.HeitanSetsudan.Interval)
			-- 1回の失敗で止まらないよう、失敗は警告にして次の間隔で続ける
			local ok, err = pcall(refresh)
			if not ok then
				warn(`HeitanSetsudanService: 兵站切断を反映できなかった: {err}`)
			end
		end
	end)
	DebugCommand.register(
		"DumpHeitanSetsudan",
		"[x z]",
		"兵站切断（#101）の状態を JSON で返す。孤立した拠点（koritsu）、プレイヤーと上忍と首領の切断（setsudan）と作っている拠点（kyoten）、"
			.. "今の能力値（stats）と基準（kihon）、体力、体に当たっている歩く速さ（walkSpeed）、切断の部隊の進む速さ（speed）と個体の数"
			.. "（kotai の kotai・setsudan・hyoji・walkSpeed）、倍率（bairitsu）と押す力の倍率（oshi）。x と z を渡すと、その地点の軍ごとの"
			.. "切断の拠点（at）も返す。つなぎを切るのは BlockTsunagari",
		function(x, z)
			local px = if x ~= nil then DebugCommand.toNumber(x, "x") else nil
			local pz = if z ~= nil then DebugCommand.toNumber(z, "z") else nil
			return HttpService:JSONEncode(describe(px, pz))
		end
	)
end

return HeitanSetsudanService
