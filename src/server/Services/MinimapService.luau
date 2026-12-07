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
--   - SetChumoku で、プレイヤーのミニマップの詳細の2段（#119 の PM判断 2026-10-23 20:01・21:14）の注目にする武将（倒れていない
--     上忍と首領）を、上忍 ID か武将が率いる部隊 ID で決める（Player の Attribute の MinimapChumoku に ChumokuNidan の候補 ID。
--     将の Minimap.joninChumokuIdOf なので、決めた将が後で別の部隊を率いても同じ将のまま）。両軍のどちらでもよく、反対側の段は
--     クライアントが同じ地点の相手の武将から選ぶ。拠点と、武将のいない部隊（拠点の守備など）は段に出さないので決めない。
--     カメラの向きで選ぶ注目と違い、プレイヤーからの距離（Minimap 節の ChumokuMaxDistance・ChumokuKeepDistance）を問わない。
--     決めた指定は、その出撃の間（off まで）残り、次の出撃（StageService.started。窓口の Shutsugeki も通る）の始まりに
--     全員の分を消す（#119 の PM判断 2026-10-29 09:45）
-- - 仕掛けた秘計（伏兵・爆破罠）の×（#113・#116 の PM判断 2026-10-24。帳簿と決まりは ReplicatedStorage.Shared.Shikake）。
--   FukuheiService と BakuhawanaService が setShikake・removeShikake を呼び、ここが ReplicatedStorage.Shikake の下に仕掛けごとの
--   Configuration（名前は Shikake.nameOf。Attribute の Hikei・Position、爆発した×は Kyocho）を置いて複製する。仕掛けた軍が
--   味方軍のときだけ置き、敵軍の伏兵と罠の位置は複製しない。爆破罠が爆発したら Kyocho に強調を始めた時刻を書き、Minimap 節の
--   ShikakeKyochoTime 秒の後に消す。決着とロビーのフェーズへの戻りで全部消し、出撃で記録を空にする
--   - DumpShikake で、出している×と、この出撃の×を外した記録（理由と強調したか）を JSON で返す

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Butai = require(ReplicatedStorage.Shared.Butai)
local ButaiJotai = require(ReplicatedStorage.Shared.ButaiJotai)
local Config = require(ReplicatedStorage.Shared.Config)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Keshiki = require(ReplicatedStorage.Shared.Keshiki)
local Minimap = require(ReplicatedStorage.Shared.Minimap)
local Moji = require(ReplicatedStorage.Shared.Moji)
local Shikake = require(ReplicatedStorage.Shared.Shikake)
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
-- 仕掛けた秘計の×の帳簿（出撃ごとに作り直す）と、強調の秒数が過ぎてから消すまでの余り（秒。強調の終わりを確かめる時計の
-- ずれで、消し損なわないように）
local shikake = Shikake.newState()
local KYOCHO_YOYU = 0.1

local function clearPlayer(player: Player)
	player:SetAttribute(Minimap.POSITION_ATTRIBUTE, nil)
	player:SetAttribute(Minimap.FACING_ATTRIBUTE, nil)
end

-- 出撃したステージの区画の範囲を書く。区画か範囲の目印が無ければ消す（KukakuService が警告を出す）。
-- 区画の名前も書く（クライアントの KeshikiController が、範囲の中にいる本人の画面にその区画の景色を当てる）
local function publishBounds(stageId: string)
	local stage = Stages.get(stageId)
	local bounds = if stage then KukakuService.bounds(stage.kukaku) else nil
	if not bounds then
		workspace:SetAttribute(Minimap.CENTER_ATTRIBUTE, nil)
		workspace:SetAttribute(Minimap.SIZE_ATTRIBUTE, nil)
		workspace:SetAttribute(Keshiki.KUKAKU_ATTRIBUTE, nil)
		return
	end
	workspace:SetAttribute(Keshiki.KUKAKU_ATTRIBUTE, if stage then stage.kukaku else nil)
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
		-- 名前の Attribute（DisplayName・Ikisaki）は名前の符号で書いてある（#392）。窓口へは日本語の名前で返す
		name = Moji.tokuMoshi(config:GetAttribute("DisplayName"), Moji.KITEI),
		gun = butai.gun,
		jotai = config:GetAttribute("Jotai"),
		junban = config:GetAttribute("Junban"),
		ikisaki = Moji.tokuMoshi(config:GetAttribute("Ikisaki"), Moji.KITEI),
		geigeki = config:GetAttribute("Geigeki"),
		muki = config:GetAttribute("Muki"),
		kosen = if type(aite) == "string"
			then {
				id = aite,
				name = if aiteConfig then Moji.tokuMoshi(aiteConfig:GetAttribute("DisplayName"), Moji.KITEI) else nil,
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
	local ikisaki = Moji.tokuMoshi(config:GetAttribute("Ikisaki"), Moji.KITEI)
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
				`[部隊の状態] {elapsed} 秒 {butai.id}（{ButaiService.displayNameJaOf(butai.id) or butai.id}）兵 {butai.heisu}: `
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

-- 仕掛けの×の Configuration を置く ReplicatedStorage のフォルダ。無ければ作る
local function shikakeFolderOf(): Instance
	local folder = ReplicatedStorage:FindFirstChild(Shikake.FOLDER)
	if folder then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = Shikake.FOLDER
	created.Parent = ReplicatedStorage
	return created
end

local function destroyShikake(name: string)
	local config = shikakeFolderOf():FindFirstChild(name)
	if config then
		config:Destroy()
	end
end

-- 強調の秒数が過ぎた×を消す
local function endKyocho()
	for _, entry in Shikake.kyochoOwari(shikake, workspace:GetServerTimeNow()) do
		destroyShikake(entry.name)
	end
end

-- 秘計 hikei を軍 gun が対象 target に仕掛けた×を、ワールドの (x, z) に出す（#113・#116）。味方軍の仕掛けだけ複製する
-- （Shikake.miseru。敵軍の仕掛けは何もしない）。同じ対象の×があれば置き換える
function MinimapService.setShikake(hikei: Shikake.HikeiId, target: string, gun: Gun.Gun, x: number, z: number)
	local entry = Shikake.oku(shikake, hikei, target, gun, x, z, workspace:GetServerTimeNow())
	if not entry then
		return
	end
	destroyShikake(entry.name)
	local config = Instance.new("Configuration")
	config.Name = entry.name
	config:SetAttribute(Shikake.HIKEI_ATTRIBUTE, hikei)
	config:SetAttribute(Shikake.POSITION_ATTRIBUTE, Vector2.new(x, z))
	config.Parent = shikakeFolderOf()
end

-- 秘計 hikei の対象 target の×を、ワールドの (x, z) へ動かす（潜んでいる伏兵部隊が窓口などで動かされたとき。Shikake.ugokasu）。
-- ×が無いか強調しているか、同じ位置なら何もしない
function MinimapService.moveShikake(hikei: Shikake.HikeiId, target: string, x: number, z: number)
	local entry = Shikake.ugokasu(shikake, hikei, target, x, z)
	local config = if entry then shikakeFolderOf():FindFirstChild(entry.name) else nil
	if config then
		config:SetAttribute(Shikake.POSITION_ATTRIBUTE, Vector2.new(x, z))
	end
end

-- 秘計 hikei の対象 target の×を、理由 riyu で外す（Shikake.hazusu）。爆破罠の爆発（Bakuhatsu）なら、強調を始めた時刻を Kyocho に
-- 書いて、強調の秒数の後に消す。ほかは今消す（強調している×を戦闘の終わり StageEnd で外したときも、帳簿から外れて強調の
-- 終わりで拾えないので今消す）。強調している×は、撤去では消さない。×が無ければ何もしない
function MinimapService.removeShikake(hikei: Shikake.HikeiId, target: string, riyu: Shikake.Riyu)
	local entry = Shikake.hazusu(shikake, hikei, target, riyu, workspace:GetServerTimeNow())
	if not entry then
		return
	end
	local kyochoAt = entry.kyochoAt
	if kyochoAt and riyu == "Bakuhatsu" then
		local config = shikakeFolderOf():FindFirstChild(entry.name)
		if config then
			config:SetAttribute(Shikake.KYOCHO_ATTRIBUTE, kyochoAt)
		end
		task.delay(Config.Minimap.ShikakeKyochoTime + KYOCHO_YOYU, endKyocho)
	else
		destroyShikake(entry.name)
	end
end

-- 戦闘の終わり。強調している×も含めて全部消す
local function clearShikake()
	Shikake.hazusuAll(shikake, workspace:GetServerTimeNow())
	shikakeFolderOf():ClearAllChildren()
end

-- 出している×（Configuration があるか、置いてからの秒、強調を始めてからの秒）と、この出撃の×を外した記録（窓口の DumpShikake）
local function describeShikake(): { [string]: any }
	local now = workspace:GetServerTimeNow()
	local folder = shikakeFolderOf()
	local names: { string } = {}
	for name in shikake.entries do
		table.insert(names, name)
	end
	table.sort(names)
	local list = {}
	for _, name in names do
		local entry = shikake.entries[name]
		local kyochoAt = entry.kyochoAt
		table.insert(list, {
			name = name,
			hikei = entry.hikei,
			target = entry.target,
			position = { round(entry.x), round(entry.z) },
			byo = round(now - entry.okuAt),
			kyocho = if kyochoAt then round(now - kyochoAt) else nil,
			replicated = folder:FindFirstChild(name) ~= nil,
		})
	end
	local replicated: { string } = {}
	for _, child in folder:GetChildren() do
		table.insert(replicated, child.Name)
	end
	table.sort(replicated)
	return { shikake = list, folder = replicated, kiroku = shikake.kiroku }
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpShikake",
		"",
		"仕掛けた秘計（伏兵・爆破罠）のミニマップの×（#113・#116）。出している×（shikake。秘計 hikei・対象 target（伏兵部隊 ID か"
			.. "拠点 ID）・位置 position・置いてからの秒 byo・爆発で強調を始めてからの秒 kyocho・複製したか replicated）と、"
			.. "ReplicatedStorage.Shikake の子の名前（folder。味方軍の仕掛けだけ）と、この出撃の×を外した記録（kiroku。理由 riyu は Kishu "
			.. "奇襲・Bakuhatsu 爆発・Tekkyo 発動せずに外した・StageEnd 戦闘の終わり、強調したか kyocho、置いてからの秒 byo。新しい 20 件）"
			.. "を JSON で返す",
		function()
			return HttpService:JSONEncode(describeShikake())
		end
	)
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
		"SetNiseNakama",
		"<プレイヤー名> <拠点 ID|x,z|koko> ...|off",
		"その人の画面のミニマップにだけ、仮の仲間の印を足す（確認用。1 人のテストプレイで、小さい画面の仲間の印の形と"
			.. "拠点との重なりを見る。#183）。場所は拠点 ID（中心）・「x,z」（ワールドの X と Z）・koko（その人の今の位置）を"
			.. `{Minimap.NISE_NAKAMA_MAX} 個まで並べる。koko+12 のように数を添えると東へその分ずらす（集合の比較用）。`
			.. "頭上の体力バーや戦闘には何も足さない。off と次の出撃の始まりで消える",
		function(name, ...)
			local player = DebugCommand.findPlayer(name)
			local args = { ... }
			if #args == 0 or args[1] == "off" then
				player:SetAttribute(Minimap.NISE_NAKAMA_ATTRIBUTE, nil)
				return `{player.Name} の仮の仲間の印を消した`
			end
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local points: { { x: number, z: number } } = {}
			for _, arg in args do
				local text = tostring(arg)
				local xs, zs = string.match(text, "^(-?[%d%.]+),(-?[%d%.]+)$")
				local zure = string.match(text, "^koko([%+%-][%d%.]+)$")
				local center = KyotenService.centerOf(text)
				if xs and zs and tonumber(xs) and tonumber(zs) then
					table.insert(points, { x = tonumber(xs) :: number, z = tonumber(zs) :: number })
				elseif text == "koko" or zure then
					if not root then
						return `{player.Name} のキャラクターがいない`
					end
					table.insert(points, { x = root.Position.X + (tonumber(zure) or 0), z = root.Position.Z })
				elseif center then
					table.insert(points, { x = center.x, z = center.z })
				else
					return `{text} は拠点 ID・「x,z」・koko のどれでもない（拠点 ID は出撃してから使う）`
				end
			end
			if #points > Minimap.NISE_NAKAMA_MAX then
				return `仮の仲間は {Minimap.NISE_NAKAMA_MAX} 個まで（{#points} 個）`
			end
			local kaku = Minimap.niseNakamaTextOf(points)
			player:SetAttribute(Minimap.NISE_NAKAMA_ATTRIBUTE, kaku)
			return `{player.Name} の地図に仮の仲間の印を {#points} 個足した（{kaku}）`
		end
	)
	DebugCommand.register(
		"SetChumoku",
		"<プレイヤー名> <上忍 ID|部隊 ID|off>",
		"プレイヤーのミニマップの詳細の2段で、注目（直接ポイントした武将）にする武将（倒れていない上忍と首領）を、上忍 ID か"
			.. "武将が率いる部隊 ID で決める（両軍のどちらでもよい。注目の軍の段に出し、反対側の段は同じ地点の交戦相手か周辺の"
			.. "近い武将をクライアントが選ぶ。自分からの距離を問わない）。拠点と、武将のいない部隊は段に出さないので決めない。"
			.. "off でカメラの向きで選ぶのに戻す（遠い武将なら外れる）。決めた武将がいなくなったときと、次の出撃の始まりにも"
			.. "戻る（確認用）",
		function(name, id)
			local player = DebugCommand.findPlayer(name)
			if id == nil or id == "off" then
				player:SetAttribute(Minimap.CHUMOKU_ATTRIBUTE, nil)
				return `{player.Name} の注目を、カメラの向きで選ぶのに戻した`
			end
			local key = tostring(id)
			local butai = ButaiService.get(key)
			local jonin = JoninService.get(if butai then butai.jonin or "" else key)
			if not jonin or jonin.health <= 0 then
				if butai then
					return `部隊 {butai.id} は武将の率いる部隊でない（詳細の2段は武将とその軍団だけ）`
				elseif KyotenService.get(key) then
					return `{key} は拠点（詳細の2段は武将とその軍団だけ）`
				end
				return `武将・部隊 {key} がいない`
			end
			-- 将の候補 ID（ChumokuNidan の候補 ID と同じ。率いる部隊が替わっても同じ将を追う）
			local chumoku = Minimap.joninChumokuIdOf(jonin.id)
			player:SetAttribute(Minimap.CHUMOKU_ATTRIBUTE, chumoku)
			return `{player.Name} の注目を {jonin.displayName}（{chumoku}・{jonin.gun}）にした`
		end
	)
end

function MinimapService.start()
	shikakeFolderOf()
	StageService.started:Connect(function(info: StageService.StartInfo)
		publishBounds(info.stageId)
		shikake = Shikake.newState()
		shikakeFolderOf():ClearAllChildren()
		-- 窓口の SetChumoku の指定は、その出撃の間だけ（確認の残りが、次の出撃のカメラの向きでの選び方を決めたままにしない。
		-- #119 の PM判断 2026-10-29 09:45）
		for _, player in Players:GetPlayers() do
			player:SetAttribute(Minimap.CHUMOKU_ATTRIBUTE, nil)
			player:SetAttribute(Minimap.NISE_NAKAMA_ATTRIBUTE, nil)
		end
	end)
	StageService.finished:Connect(clearShikake)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			workspace:SetAttribute(Minimap.CENTER_ATTRIBUTE, nil)
			workspace:SetAttribute(Minimap.SIZE_ATTRIBUTE, nil)
			workspace:SetAttribute(Keshiki.KUKAKU_ATTRIBUTE, nil)
			clearShikake()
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
