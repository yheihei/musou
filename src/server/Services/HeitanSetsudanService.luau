--!strict
-- 兵站切断（#101）を、プレイヤーと部隊の下忍の個体へ反映する。分類と倍率は ReplicatedStorage.Shared.HeitanSetsudan、分類の図は
-- ShihaiAreaService、値は Config.luau の HeitanSetsudan 節にある。上忍と首領は JoninService（部隊を進める間隔）が Jonin.setHeitanSetsudan で、
-- 部隊の交戦の押す力と進む速さは ButaiService が、同じ図から決める。
--
-- - Config.luau の Interval ごとに見回る。プレイヤーは体の位置で決め、能力値の補正（PlayerService.addModifierProvider）に攻撃・防御・歩く速さ・
--   攻撃の速さの 0.8 を1度だけ足す。補正は getStats が基本値から毎回求めるので累積しない。体力の最大と今の体力は変えない
-- - 攻撃と防御と攻撃の速さは使うときに getStats から読むので、次の判定・次の被弾・次の行動から効く（出している行動のタイムラインは始めた時の
--   速さのまま）。歩く速さは出現と行動の変わり目でしか当てないので、切断の状態が変わったら ActionService.refreshWalkSpeed で当て直す
-- - 切断の間、体にタグ（HeitanSetsudan.TAG）を付ける。クライアントの HeitanSetsudanController が表示を出す。
--   出現し直した体にも次の見回りで付ける。戦闘の外では図が無いので外れる
-- - 下忍の個体は部隊の位置で決める（EnemyService.syncHeitanSetsudan）
-- - プレイヤーに切断を掛けないステージ（Stages.luau の playerSetsudanNashi。#159）では、地点の区分が切断でもプレイヤーの
--   能力値・歩く速さ・タグを変えない。部隊の下忍・上忍・首領と、拠点の区分の図は今までどおり。孤立として扱わないステージ
--   （Stages.luau の koritsuNashi。#212。プレイヤーの軍が常時の免除の軍）も、プレイヤーに切断を掛けない
-- - 窓口の DumpHeitanSetsudan で、拠点の区分と、誰がどの区分で切断かとその理由と今の値を読む。道の上へ移すのは WarpToMichi、
--   占領を変えるのは SetKyotenGun、拠点のつなぎを切るのは BlockTsunagari
-- - 窓口の DumpSetsudanMenjo で、拠点とその周りの将・部隊について、孤立で変わる値（切断の倍率・支配エリアの強化・
--   「孤立」の札）、守備を補充できるか（孤立では変わらない）と弱体の免除（#202。HeitanSetsudan.luau の「弱体の免除」）を 1 回で読む。掛け外しは SetSetsudanMenjo

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Gun = require(ReplicatedStorage.Shared.Gun)
local HeitanSetsudan = require(ReplicatedStorage.Shared.HeitanSetsudan)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local Stages = require(ReplicatedStorage.Shared.Stages)
local Stats = require(ReplicatedStorage.Shared.Stats)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ActionService = require(script.Parent.ActionService)
local ButaiService = require(script.Parent.ButaiService)
local EnemyService = require(script.Parent.EnemyService)
local HeitansenService = require(script.Parent.HeitansenService)
local JoninKotaiService = require(script.Parent.JoninKotaiService)
local JoninService = require(script.Parent.JoninService)
local KyotenService = require(script.Parent.KyotenService)
local PlayerService = require(script.Parent.PlayerService)
local ShihaiAreaService = require(script.Parent.ShihaiAreaService)
local StageService = require(script.Parent.StageService)

local HeitanSetsudanService = {}

-- プレイヤーの軍
local PLAYER_GUN: Gun.Gun = "Mikatagun"

-- プレイヤーから引く、最後の見回りの判定。戦闘の外と体の無い間は無い
local hanteiOf: { [Player]: HeitanSetsudan.Hantei } = {}

-- 今のステージが、プレイヤーに切断を掛けないステージか（Stages.luau の playerSetsudanNashi。#159 の伊賀2 の新しい配置）。
-- プレイヤーの軍が常時の免除の軍のステージ（孤立として扱わないステージ。#212）も掛けない
local function isMenjo(): boolean
	return Stages.playerSetsudanNashiKa(StageService.getStage()) or HeitansenService.jojiMenjoKa(PLAYER_GUN)
end

-- プレイヤーに切断を掛けるか。地点の判定が切断でも、掛けないステージでは false（能力値・歩く速さ・表示のタグのどれにも使う）
local function isSetsudan(player: Player): boolean
	local hantei = hanteiOf[player]
	return hantei ~= nil and hantei.setsudan and not isMenjo()
end

local function refreshPlayer(player: Player)
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local hantei: HeitanSetsudan.Hantei? = nil
	if root and root:IsA("BasePart") then
		local position = root.Position
		hantei = ShihaiAreaService.setsudanHanteiAt(PLAYER_GUN, { x = position.X, z = position.Z })
	end
	local before = isSetsudan(player)
	hanteiOf[player] = hantei
	local setsudan = isSetsudan(player)
	if character then
		if CollectionService:HasTag(character, HeitanSetsudan.TAG) ~= setsudan then
			if setsudan then
				CollectionService:AddTag(character, HeitanSetsudan.TAG)
			else
				CollectionService:RemoveTag(character, HeitanSetsudan.TAG)
			end
		end
	end
	if before ~= setsudan then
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

-- 判定を窓口の表へ写す（区分・理由・いる拠点と道）。判定が無ければ（戦闘の外）setsudan だけ
local function withHantei(item: { [string]: any }, hantei: HeitanSetsudan.Hantei?): { [string]: any }
	item.setsudan = if item.setsudan ~= nil then item.setsudan elseif hantei then hantei.setsudan else false
	if hantei then
		item.kubun = hantei.kubun
		item.riyu = hantei.riyu
		item.kyoten = hantei.kyoten
		item.michi = hantei.michi
	end
	return item
end

local function ichiOf(x: number, z: number): { number }
	return { round(x), round(z) }
end

local function describePlayer(player: Player): { [string]: any }
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local base = Stats.baseOf(PlayerService.getCharacterId(player))
	return withHantei({
		name = player.Name,
		ichi = if root and root:IsA("BasePart") then ichiOf(root.Position.X, root.Position.Z) else nil,
		stats = valuesOf(PlayerService.getStats(player)),
		kihon = if base then valuesOf(base) else nil,
		health = if humanoid then round(humanoid.Health) else nil,
		maxHealth = if humanoid then round(humanoid.MaxHealth) else nil,
		-- 体に当たっている歩く速さ（歩きを止める行動の間は 0）
		walkSpeed = if humanoid then round(humanoid.WalkSpeed) else nil,
		hyoji = if character then CollectionService:HasTag(character, HeitanSetsudan.TAG) else false,
		-- 実際に掛けているか（掛けないステージでは、区分が切断でも false。menjo が true）
		setsudan = isSetsudan(player),
		menjo = if isMenjo() then true else nil,
	}, hanteiOf[player])
end

local function describeJonin(jonin: Jonin.Jonin): { [string]: any }
	local model = JoninKotaiService.modelOf(jonin.id)
	local humanoid = if model then model:FindFirstChildOfClass("Humanoid") else nil
	return withHantei({
		id = jonin.id,
		gun = jonin.gun,
		shuryo = jonin.shuryo,
		ichi = ichiOf(jonin.position.x, jonin.position.z),
		setsudan = jonin.heitanSetsudan,
		shihaiArea = jonin.shihaiArea,
		stats = valuesOf(jonin.stats),
		-- 軍と人数の補正まで（支配エリア・切断・秘計の前）。切断なら stats は攻撃・防御・歩く速さ・攻撃の速さが 0.8 倍
		kihon = valuesOf(Stats.compute(Stats.npcBaseOf(jonin.shuryo, jonin.id), jonin.modifiers)),
		health = round(jonin.health),
		-- 個体が出ていれば、体に当たっている歩く速さと表示のタグ
		walkSpeed = if humanoid then round(humanoid.WalkSpeed) else nil,
		hyoji = if model then CollectionService:HasTag(model, HeitanSetsudan.TAG) else nil,
	}, ShihaiAreaService.setsudanHanteiAt(jonin.gun, jonin.position))
end

-- 拠点の区分の一覧（軍ごと）と孤立した拠点。戦闘の外は空
local function describeZu(): ({ [string]: any }, { { [string]: any } })
	local current = ShihaiAreaService.setsudanZu()
	local kubun = {}
	local koritsu = {}
	if current then
		for _, gun in Gun.list do
			kubun[gun] = HeitanSetsudan.kubunListOf(current, gun)
		end
		for _, kyoten in HeitanSetsudan.koritsuOf(current) do
			table.insert(koritsu, { id = kyoten.id, gun = kyoten.gun, center = { round(kyoten.x), round(kyoten.z) } })
		end
	end
	return kubun, koritsu
end

local function describe(x: number?, z: number?): { [string]: any }
	local kubun, koritsu = describeZu()
	local players = {}
	for _, player in Players:GetPlayers() do
		table.insert(players, describePlayer(player))
	end
	local jonin = {}
	for _, item in JoninService.list() do
		table.insert(jonin, describeJonin(item))
	end
	-- 部隊は全部出す（切断でない部隊も、なぜ切断でないかを読む。兵数は変えないので確かめる値は速さと個体）
	local kotai = EnemyService.heitanSetsudanKotai()
	local butai = {}
	for _, item in ButaiService.list() do
		table.insert(
			butai,
			withHantei({
				id = item.id,
				gun = item.gun,
				ichi = ichiOf(item.position.x, item.position.z),
				heisu = item.heisu,
				speed = round(ButaiService.idoSpeedOf(item)),
				shihaiArea = ButaiService.shihaiAreaOf(item),
				kotai = kotai[item.id],
			}, ShihaiAreaService.setsudanHanteiAt(item.gun, item.position))
		)
	end
	local at = nil
	if x and z then
		at = {}
		for _, gun in Gun.list do
			local hantei = ShihaiAreaService.setsudanHanteiAt(gun, { x = x, z = z })
			at[gun] = if hantei then withHantei({}, hantei) else nil
		end
	end
	return {
		bairitsu = Config.HeitanSetsudan,
		oshi = round(HeitanSetsudan.pushOf(true)),
		placeVersion = game.PlaceVersion,
		kubun = kubun,
		koritsu = koritsu,
		at = at,
		players = players,
		jonin = jonin,
		butai = butai,
	}
end

-- 基準に対する今の能力値の倍率（体力以外の 4 つ。切断だけなら 0.8、支配エリアの中だけなら攻撃と防御が 1.2）
local function bairitsuOf(stats: { [string]: number }, kihon: { [string]: number }): { [string]: number }
	local bairitsu = {}
	for _, name in Stats.names do
		if name ~= "MaxHealth" and kihon[name] and kihon[name] ~= 0 then
			bairitsu[name] = round(stats[name] / kihon[name])
		end
	end
	return bairitsu
end

-- 窓口の DumpSetsudanMenjo（#202）。拠点 kyotenId と、その軍の将・部隊（支配エリアの半径の中にいるものと、ID を渡した将）に
-- ついて、孤立で変わる値を並べる。返り値は ASCII だけにする（理由の文と表示名は入れない）
local function describeMenjo(kyotenId: string, joninIds: { [string]: boolean }): { [string]: any }
	local menjo = HeitansenService.menjo()
	local menjoGun = {}
	-- 常時の免除の軍（孤立として扱わないステージ。#212。SetSetsudanMenjo で false にしても外れない）
	local jojiGun = {}
	for _, gun in Gun.list do
		if menjo[gun] then
			table.insert(menjoGun, gun)
		end
		if HeitansenService.jojiMenjoKa(gun) then
			table.insert(jojiGun, gun)
		end
	end
	local kyoten = KyotenService.get(kyotenId)
	local center = KyotenService.centerOf(kyotenId)
	if not kyoten or not center then
		return { menjo = menjoGun, joji = jojiGun, error = "NoKyoten" }
	end
	local gun = kyoten.gun
	local current = ShihaiAreaService.setsudanZu()
	local folder = ReplicatedStorage:FindFirstChild(KyotenService.FOLDER)
	local config = if folder then folder:FindFirstChild(kyotenId) else nil
	local hojuFuno = KyotenService.hojuFunoOf(kyotenId)
	local function chikai(ichi: { x: number, z: number }): boolean
		local dx, dz = ichi.x - center.x, ichi.z - center.z
		return dx * dx + dz * dz <= Config.ShihaiArea.Radius * Config.ShihaiArea.Radius
	end
	local jonin = {}
	for _, item in JoninService.list() do
		if joninIds[item.id] or (item.gun == gun and chikai(item.position)) then
			local hantei = ShihaiAreaService.setsudanHanteiAt(item.gun, item.position)
			local setsudanIma = ShihaiAreaService.setsudanAt(item.gun, item.position)
			local stats = valuesOf(item.stats)
			local kihon = valuesOf(Stats.compute(Stats.npcBaseOf(item.shuryo, item.id), item.modifiers))
			table.insert(jonin, {
				id = item.id,
				gun = item.gun,
				ichi = ichiOf(item.position.x, item.position.z),
				-- 地点の区分（免除でも変わらない）と、区分だけで決めた切断
				kubun = if hantei then hantei.kubun else nil,
				setsudanKubun = hantei ~= nil and hantei.setsudan,
				-- 能力値に掛かっている切断と支配エリア（部隊を進める間隔ごとに変わる）と、今の地点で求め直した値
				setsudan = item.heitanSetsudan,
				setsudanIma = setsudanIma,
				shihaiArea = item.shihaiArea,
				shihaiAreaIma = ShihaiAreaService.gunAt(item.position) == item.gun and not setsudanIma,
				bairitsu = bairitsuOf(stats, kihon),
				stats = stats,
				kihon = kihon,
			})
		end
	end
	local kotai = EnemyService.heitanSetsudanKotai()
	local butai = {}
	for _, item in ButaiService.list() do
		if item.gun == gun and chikai(item.position) then
			local hantei = ShihaiAreaService.setsudanHanteiAt(item.gun, item.position)
			local setsudan = ButaiService.heitanSetsudanOf(item)
			table.insert(butai, {
				id = item.id,
				gun = item.gun,
				ichi = ichiOf(item.position.x, item.position.z),
				heisu = item.heisu,
				kubun = if hantei then hantei.kubun else nil,
				setsudanKubun = hantei ~= nil and hantei.setsudan,
				setsudan = setsudan,
				-- 交戦の押す力に掛かる切断の倍率と支配エリアの倍率、進む速さ、下忍の個体（次の見回りで変わる）
				oshi = round(HeitanSetsudan.pushOf(setsudan)),
				shihaiArea = round(ButaiService.shihaiAreaOf(item)),
				speed = round(ButaiService.idoSpeedOf(item)),
				kotai = kotai[item.id],
			})
		end
	end
	return {
		-- 弱体を掛けない軍と、そのうち常時の免除の軍（#212）
		menjo = menjoGun,
		joji = jojiGun,
		kyoten = {
			id = kyotenId,
			gun = gun,
			menjo = HeitanSetsudan.menjoKa(menjo, gun),
			-- 自軍から見た拠点の区分と、兵站線から孤立しているか（どちらも免除で変わらない）
			kubun = if current then HeitanSetsudan.kubunOf(current, gun, kyotenId) else nil,
			koritsuHeitansen = HeitansenService.isKoritsu(kyotenId),
			-- 「孤立した」と知らせてよいか（戦況の台詞。常時の免除の軍の拠点は false。#212）
			koritsuShirase = HeitansenService.koritsuShirase(kyotenId),
			-- 孤立として扱うか（札）と、クライアントへ複製した札の値（Attribute の Koritsu）
			koritsu = KyotenService.isKoritsu(kyotenId),
			fuda = if config then config:GetAttribute("Koritsu") == true else nil,
			-- 支配エリアを持つか
			shihaiArea = ShihaiAreaService.mochiKa(kyotenId),
			-- 守備を補充できるかと、できない理由（Yobihei。孤立では変わらない）
			hoju = hojuFuno == nil,
			hojuFuno = hojuFuno,
		},
		jonin = jonin,
		butai = butai,
		bairitsu = {
			setsudan = Config.HeitanSetsudan.Attack,
			oshi = round(HeitanSetsudan.pushOf(true)),
			shihaiAttack = Config.ShihaiArea.Attack,
			shihaiDefense = Config.ShihaiArea.Defense,
			shihaiPush = Config.ShihaiArea.Push,
		},
	}
end

function HeitanSetsudanService.start()
	PlayerService.addModifierProvider(function(player: Player): { Stats.Modifier }
		return HeitanSetsudan.modifiersOf(isSetsudan(player))
	end)
	Players.PlayerRemoving:Connect(function(player)
		hanteiOf[player] = nil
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
		"兵站切断（#101）の状態を JSON で返す。軍ごとの拠点の区分（kubun の Hokyu・Zensen・Oku・Koritsu・Hyoroko）、孤立した拠点（koritsu）、"
			.. "プレイヤーと上忍と首領と部隊の位置（ichi）・切断か（setsudan）・区分（kubun）・理由（riyu）・いる拠点（kyoten）か道（michi）、"
			.. "今の能力値（stats）と基準（kihon）、体力、体に当たっている歩く速さ（walkSpeed）、部隊の進む速さ（speed）と個体の数"
			.. "（kotai の kotai・setsudan・hyoji・walkSpeed）、倍率（bairitsu）と押す力の倍率（oshi）、プレースの版（placeVersion）。"
			.. "x と z を渡すと、その地点の軍ごとの判定（at）も返す。占領を変えるのは SetKyotenGun、つなぎを切るのは BlockTsunagari",
		function(x, z)
			local px = if x ~= nil then DebugCommand.toNumber(x, "x") else nil
			local pz = if z ~= nil then DebugCommand.toNumber(z, "z") else nil
			return HttpService:JSONEncode(describe(px, pz))
		end
	)
	DebugCommand.register(
		"DumpSetsudanMenjo",
		"<拠点 ID> [上忍 ID ...]",
		"孤立で変わる値と弱体の免除（#202）を JSON で返す（値は ASCII だけ）。免除の軍（menjo）と、そのうち常時の免除の軍（joji。"
			.. "孤立として扱わないステージでは両軍。#212）、拠点（kyoten）の区分 kubun・兵站線から孤立しているか koritsuHeitansen・"
			.. "「孤立した」と知らせてよいか koritsuShirase・孤立として扱うか koritsu・札の値 fuda（Attribute の Koritsu）・支配エリアを"
			.. "持つか shihaiArea・守備を補充できるか hoju と理由 hojuFuno、拠点の軍の将（jonin。支配エリアの半径の中と、ID を渡した将）の"
			.. "切断 setsudan と支配エリア shihaiArea（能力値に掛かっている値）・今の地点で求め直した値（…Ima）・区分だけで決めた切断 "
			.. "setsudanKubun・基準に対する倍率 bairitsu、部隊（butai）の切断・押す力の倍率 oshi・支配エリアの倍率 shihaiArea・"
			.. "進む速さ speed・下忍の個体 kotai。掛け外しは SetSetsudanMenjo <軍> <true|false>",
		function(kyotenId, ...)
			local joninIds: { [string]: boolean } = {}
			for _, id in { ... } do
				joninIds[tostring(id)] = true
			end
			return HttpService:JSONEncode(describeMenjo(tostring(kyotenId), joninIds))
		end
	)
	DebugCommand.register(
		"WarpToMichi",
		"<プレイヤー名> <拠点 ID> <拠点 ID> <割合>",
		"プレイヤーを、つながりの道の上へ移す。1つ目の拠点から2つ目の拠点へ道のりの割合（0〜1）だけ進んだ位置（兵站切断の境目の確認用）",
		function(name, kyotenA, kyotenB, wariai)
			local player = DebugCommand.findPlayer(name)
			local current = ShihaiAreaService.setsudanZu()
			if not current then
				return "出撃してから使う"
			end
			local point = HeitanSetsudan.michiTen(
				current,
				tostring(kyotenA),
				tostring(kyotenB),
				DebugCommand.toNumber(wariai, "割合")
			)
			if not point then
				return `{tostring(kyotenA)} と {tostring(kyotenB)} のつながりが無い`
			end
			local character = player.Character
			if not character or not character:FindFirstChild("HumanoidRootPart") then
				return `{player.Name} のキャラクターがいない`
			end
			character:PivotTo(CFrame.new(point.x, (Ground.heightAt(point.x, point.z) or 0) + 5, point.z))
			return `{player.Name} を ({round(point.x)}, {round(point.z)}) へ移した`
		end
	)
end

return HeitanSetsudanService
