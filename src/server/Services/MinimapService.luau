--!strict
-- ミニマップに出す範囲と、出撃メンバーの位置と向きをクライアントへ複製する。描くのはクライアントの MinimapController。
-- Attribute の名前と計算は ReplicatedStorage.Shared.Minimap、複製の間隔は Config.luau の Minimap 節にある。
-- StreamingEnabled のため、クライアントには離れた区画の目印や仲間のキャラクターが読み込まれていないことがある。
-- そのため範囲と仲間の位置はサーバーが書く。
--
-- - 出撃（StageService.started）で、出撃したステージの区画の範囲の目印（KukakuService.bounds）の中心と、
--   目印を囲むワールドの軸にそろえた四角の大きさ（Minimap.boundsOf）を、workspace の Attribute の
--   MinimapCenter・MinimapSize に書く。ロビーのフェーズへ戻ったら消す
-- - ロビーのフェーズの外では、Config.luau の Minimap 節の UpdateInterval ごとに、出撃して残っているメンバーの
--   HumanoidRootPart の位置と向きを、Player の Attribute の MinimapPosition・MinimapFacing に書く。
--   倒れていて位置が無い人と、出撃メンバーでない人の Attribute は消す
-- - 部隊の状態（#119。進軍・交戦・待機・苦戦）は ButaiService が部隊の Attribute で複製する。ここでは確かめる窓口を持つ
--   - DumpButaiJotai で、部隊ごとにクライアントへ複製した状態（Attribute の値）と、率いる上忍の体力、下忍の個体の数
--     （0 なら個体を出さずにデータだけで進めている交戦）を JSON で返す
--   - LogButaiJotai で、部隊の状態の移り変わり（状態・交戦の相手・苦戦の基準・苦戦・行き先）と、間隔ごとの交戦の様子
--     （両部隊の兵数と苦戦の基準、率いる上忍の体力、下忍の個体の数）を出力に出す
--   - SetChumoku で、プレイヤーのミニマップの詳細の2段（#119 の PM判断 2026-10-23 20:01）の注目にする部隊・部隊を失った
--     上忍・拠点を決める（Player の Attribute の MinimapChumoku。上忍は Minimap.joninChumokuIdOf、拠点は
--     ChumokuNidan.kyotenIdOf の ID）。両軍のどちらでもよく、反対側の段はクライアントが同じ地点の相手から選ぶ

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Butai = require(ReplicatedStorage.Shared.Butai)
local ButaiJotai = require(ReplicatedStorage.Shared.ButaiJotai)
local ChumokuNidan = require(ReplicatedStorage.Shared.ChumokuNidan)
local Config = require(ReplicatedStorage.Shared.Config)
local Minimap = require(ReplicatedStorage.Shared.Minimap)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ButaiService = require(script.Parent.ButaiService)
local GeninKotaiService = require(script.Parent.GeninKotaiService)
local JoninService = require(script.Parent.JoninService)
local KukakuService = require(script.Parent.KukakuService)
local KyotenService = require(script.Parent.KyotenService)
local StageService = require(script.Parent.StageService)

local MinimapService = {}

-- 窓口の LogButaiJotai で出力に出しているか、交戦の様子を出す間隔（秒）、出し始めた時刻と、最後に交戦の様子を出した時刻
local logging = false
local logInterval = 2
local logStarted = 0
local lastSample = 0
-- 部隊 ID から引く、最後に出した部隊の状態の文（移り変わったときだけ出す）
local lastSeen: { [string]: string } = {}

local function clearPlayer(player: Player)
	player:SetAttribute(Minimap.POSITION_ATTRIBUTE, nil)
	player:SetAttribute(Minimap.FACING_ATTRIBUTE, nil)
end

-- 出撃したステージの区画の範囲を書く。区画か範囲の目印が無ければ消す（KukakuService が警告を出す）
local function publishBounds(stageId: string)
	local stage = Stages.get(stageId)
	local bounds = if stage then KukakuService.bounds(stage.kukaku) else nil
	if not bounds then
		workspace:SetAttribute(Minimap.CENTER_ATTRIBUTE, nil)
		workspace:SetAttribute(Minimap.SIZE_ATTRIBUTE, nil)
		return
	end
	-- 範囲の目印が回っていても収まるよう、目印を囲むワールドの軸にそろえた四角の大きさを書く
	local cframe, size = bounds.CFrame, bounds.Size
	local extentX, extentZ = Minimap.boundsOf(
		cframe.XVector.X,
		cframe.XVector.Z,
		cframe.YVector.X,
		cframe.YVector.Z,
		cframe.ZVector.X,
		cframe.ZVector.Z,
		size.X,
		size.Y,
		size.Z
	)
	workspace:SetAttribute(Minimap.CENTER_ATTRIBUTE, Vector2.new(bounds.Position.X, bounds.Position.Z))
	workspace:SetAttribute(Minimap.SIZE_ATTRIBUTE, Vector2.new(extentX, extentZ))
end

-- 出撃して残っているメンバーの位置と向きを書き、ほかの人の Attribute を消す
local function publishMembers()
	local members: { [Player]: boolean } = {}
	if StageService.getPhase() ~= "Lobby" then
		for _, member in StageService.getMembers() do
			members[member] = true
		end
	end
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not members[player] or not humanoid or humanoid.Health <= 0 or not root then
			if player:GetAttribute(Minimap.POSITION_ATTRIBUTE) ~= nil then
				clearPlayer(player)
			end
			continue
		end
		local look = root.CFrame.LookVector
		player:SetAttribute(Minimap.POSITION_ATTRIBUTE, Vector2.new(root.Position.X, root.Position.Z))
		player:SetAttribute(Minimap.FACING_ATTRIBUTE, Minimap.facingOf(look.X, look.Z))
	end
end

local function round(value: number): number
	return math.round(value * 10) / 10
end

-- 部隊の、クライアントへ複製した Attribute（ButaiService が書く）。無ければ nil
local function configOf(id: string): Instance?
	local folder = ReplicatedStorage:FindFirstChild(ButaiService.FOLDER)
	return if folder then folder:FindFirstChild(id) else nil
end

-- 部隊を率いる倒れていない上忍の体力と上限。いなければ nil
local function joninOf(butai: Butai.Butai): (string?, number?, number?)
	local jonin = if butai.jonin then JoninService.get(butai.jonin) else nil
	if not jonin or jonin.health <= 0 then
		return nil, nil, nil
	end
	return jonin.id, jonin.health, jonin.stats.MaxHealth
end

-- 部隊の、クライアントへ複製した状態と、率いる上忍の体力・下忍の個体の数
local function describe(butai: Butai.Butai, config: Instance, now: number): { [string]: any }
	local aite = config:GetAttribute("Kosen")
	local aiteConfig = if type(aite) == "string" then configOf(aite) else nil
	local kijun = config:GetAttribute("KosenHeisu")
	local owari = config:GetAttribute("KosenOwari")
	local joninId, health, maxHealth = joninOf(butai)
	return {
		id = butai.id,
		name = config:GetAttribute("DisplayName"),
		gun = butai.gun,
		jotai = config:GetAttribute("Jotai"),
		junban = config:GetAttribute("Junban"),
		ikisaki = config:GetAttribute("Ikisaki"),
		geigeki = config:GetAttribute("Geigeki"),
		muki = config:GetAttribute("Muki"),
		kosen = if type(aite) == "string"
			then {
				id = aite,
				name = if aiteConfig then aiteConfig:GetAttribute("DisplayName") else nil,
				heisu = if aiteConfig then aiteConfig:GetAttribute("Heisu") else nil,
			}
			else nil,
		heisu = config:GetAttribute("Heisu"),
		-- 苦戦の基準（交戦を始めたときの兵数）と、苦戦になる兵数の上限
		kijun = kijun,
		kusenLine = if type(kijun) == "number" then ButaiJotai.kusenLine(kijun) else nil,
		kusen = config:GetAttribute("Kusen"),
		-- 最後の交戦が終わってからの秒数
		owari = if type(owari) == "number" then round(now - owari) else nil,
		shiki = round(butai.shiki),
		jonin = if joninId
				and health
				and maxHealth
			then {
				id = joninId,
				health = round(health),
				maxHealth = round(maxHealth),
				kotai = if JoninService.isKotai(joninId) then true else nil,
			}
			else nil,
		-- 今出している下忍の個体の数。0 なら、個体を出さずにデータだけで進めている
		kotai = GeninKotaiService.countOf(butai.id),
	}
end

-- 部隊の状態を1行の文にする。移り変わりを出すときに比べる
local function jotaiLine(config: Instance): string
	local parts = { tostring(config:GetAttribute("Jotai")) }
	if config:GetAttribute("Junban") then
		table.insert(parts, "順番待ち")
	end
	local aite = config:GetAttribute("Kosen")
	if aite ~= nil then
		table.insert(parts, `相手 {aite}`)
	end
	local kijun = config:GetAttribute("KosenHeisu")
	if kijun ~= nil then
		table.insert(parts, `基準 {kijun}`)
	end
	if config:GetAttribute("Kusen") then
		table.insert(parts, "苦戦")
	end
	local ikisaki = config:GetAttribute("Ikisaki")
	if ikisaki ~= nil then
		local geigeki = if config:GetAttribute("Geigeki") then "（迎え撃ち）" else ""
		table.insert(parts, `行き先 {ikisaki}{geigeki}`)
	end
	return table.concat(parts, " ")
end

-- 交戦の片側の様子。兵数と苦戦の基準、率いる上忍の体力、下忍の個体の数
local function sideText(butai: Butai.Butai): string
	local config = configOf(butai.id)
	local kijun = if config then config:GetAttribute("KosenHeisu") else nil
	local text = `{butai.id} 兵 {butai.heisu}（基準 {tostring(kijun)}）`
	local _, health, maxHealth = joninOf(butai)
	if health and maxHealth then
		text ..= ` 上忍 {round(health)}/{round(maxHealth)}`
	end
	return `{text} 個体 {GeninKotaiService.countOf(butai.id)}`
end

-- 部隊の状態が移り変わったら出力に出し、間隔ごとに交戦中の組の様子を出す
local function logStep()
	local now = os.clock()
	local elapsed = round(now - logStarted)
	local seen: { [string]: boolean } = {}
	for _, butai in ButaiService.list() do
		local config = configOf(butai.id)
		if not config then
			continue
		end
		seen[butai.id] = true
		local line = jotaiLine(config)
		local previous = lastSeen[butai.id]
		if previous ~= line then
			print(
				`[部隊の状態] {elapsed} 秒 {butai.id}（{ButaiService.displayNameOf(butai.id) or butai.id}）兵 {butai.heisu}: `
					.. `{previous or "（初め）"} → {line}`
			)
			lastSeen[butai.id] = line
		end
	end
	for id, previous in lastSeen do
		if not seen[id] then
			print(`[部隊の状態] {elapsed} 秒 {id}: {previous} → いなくなった`)
			lastSeen[id] = nil
		end
	end
	if now - lastSample < logInterval then
		return
	end
	lastSample = now
	-- 組ごとに1行（1つの部隊が同時にいくつもの組に入る。#89）
	for _, kumi in ButaiService.kumiList() do
		local a, b = ButaiService.get(kumi.a), ButaiService.get(kumi.b)
		if a and b then
			print(`[交戦] {elapsed} 秒 {sideText(a)} / {sideText(b)}`)
		end
	end
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpButaiJotai",
		"",
		"ミニマップに出す部隊の状態を、部隊ごとにクライアントへ複製した値（表示名・状態・順番待ち・行き先・向き・交戦の相手と"
			.. "その兵数・兵数・苦戦の基準 kijun と苦戦になる兵数 kusenLine・苦戦・交戦が終わってからの秒数 owari）と、"
			.. "士気・率いる上忍の体力・下忍の個体の数 kotai（0 ならデータだけの交戦）を JSON で返す",
		function()
			local now = workspace:GetServerTimeNow()
			local result = {}
			for _, butai in ButaiService.list() do
				local config = configOf(butai.id)
				if config then
					table.insert(result, describe(butai, config, now))
				end
			end
			return HttpService:JSONEncode(result)
		end
	)
	DebugCommand.register(
		"LogButaiJotai",
		"<true|false> [秒数]",
		"部隊の状態の移り変わり（状態・交戦の相手・苦戦の基準・苦戦・行き先）と、秒数（既定は 2）ごとの交戦中の組の様子"
			.. "（両部隊の兵数と苦戦の基準、率いる上忍の体力、下忍の個体の数）を出力に出すかを切り替える",
		function(value, seconds)
			logging = value == true or value == "true"
			table.clear(lastSeen)
			if not logging then
				return "部隊の状態を出力に出すのをやめた"
			end
			logInterval = if seconds ~= nil then math.max(DebugCommand.toNumber(seconds, "秒数"), 0.25) else 2
			logStarted = os.clock()
			lastSample = 0
			return `部隊の状態の移り変わりと、{logInterval} 秒ごとの交戦の様子を出力に出す`
		end
	)
	DebugCommand.register(
		"SetChumoku",
		"<プレイヤー名> <部隊 ID|上忍 ID|拠点 ID|off>",
		"プレイヤーのミニマップの詳細の2段で、注目（直接ポイントした対象）にする部隊・部隊を失った上忍・拠点を決める"
			.. "（両軍のどちらでもよい。注目の軍の段に出し、反対側の段は同じ地点の交戦相手か周辺の近い対象をクライアントが選ぶ）。"
			.. "off でカメラの向きで選ぶのに戻す。決めた対象がいなくなったら、カメラの向きで選ぶ（確認用）",
		function(name, id)
			local player = DebugCommand.findPlayer(name)
			if id == nil or id == "off" then
				player:SetAttribute(Minimap.CHUMOKU_ATTRIBUTE, nil)
				return `{player.Name} の注目を、カメラの向きで選ぶのに戻した`
			end
			local butai = if type(id) == "string" then ButaiService.get(id) else nil
			local jonin = if type(id) == "string" and not butai then JoninService.get(id) else nil
			local kyoten = if type(id) == "string" and not butai and not jonin then KyotenService.get(id) else nil
			if jonin then
				if jonin.shuryo or jonin.butai ~= nil or jonin.health <= 0 then
					return `上忍 {jonin.id} は、部隊を失って生き残った上忍でない（首領と部隊を率いる上忍は部隊の方で決める）`
				end
				player:SetAttribute(Minimap.CHUMOKU_ATTRIBUTE, Minimap.joninChumokuIdOf(jonin.id))
				return `{player.Name} の注目を、部隊を失った上忍 {jonin.id}（{jonin.displayName}・{jonin.gun}）にした`
			end
			if kyoten then
				player:SetAttribute(Minimap.CHUMOKU_ATTRIBUTE, ChumokuNidan.kyotenIdOf(kyoten.id))
				return `{player.Name} の注目を、拠点 {kyoten.id}（{kyoten.gun}）にした`
			end
			if not butai then
				return `部隊・上忍・拠点 {tostring(id)} がいない`
			end
			if butai.fukuhei and butai.gun ~= "Mikatagun" then
				return `部隊 {butai.id} は潜んでいる敵軍の伏兵部隊（地図にも詳細にも出さない）`
			end
			player:SetAttribute(Minimap.CHUMOKU_ATTRIBUTE, butai.id)
			return `{player.Name} の注目を {butai.id}（{ButaiService.displayNameOf(butai.id) or butai.id}・{butai.gun}）にした`
		end
	)
end

function MinimapService.start()
	StageService.started:Connect(function(info: StageService.StartInfo)
		publishBounds(info.stageId)
	end)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			workspace:SetAttribute(Minimap.CENTER_ATTRIBUTE, nil)
			workspace:SetAttribute(Minimap.SIZE_ATTRIBUTE, nil)
		end
	end)
	registerDebugCommands()

	task.spawn(function()
		while true do
			task.wait(Config.Minimap.UpdateInterval)
			-- 1回の失敗で複製が止まらないよう、失敗は警告にして次の間隔で続ける
			local ok, err = pcall(publishMembers)
			if not ok then
				warn(`MinimapService: 出撃メンバーの位置を複製できなかった: {err}`)
			end
			if logging then
				local logOk, logErr = pcall(logStep)
				if not logOk then
					warn(`MinimapService: 部隊の状態を出力に出せなかった: {logErr}`)
				end
			end
		end
	end)
end

return MinimapService
