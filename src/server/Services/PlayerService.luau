--!strict
-- プレイヤーのステータス管理。使うキャラクター・撃破数・制圧数・救援数・奥義ゲージ（本数と次の1本までの量）・
-- 討ち取った敵将の数と受けた傷の合計（結果の画面と出撃の評価。#636）は
-- Player の Attribute に持たせてクライアントへ自動で複製させる。出現時にキャラクターの能力値と仮の見た目を当て、
-- 使うキャラクター（CharacterId）が変わったら出現し直す。
-- 出撃では spawnAt が CharacterId を書いてから出撃地点に出現し直す（出現し直しは1回）。
-- 再出撃は spawnAtSpot で、足場を調べた場所に、出現し直す前に地面を確かめてから出す（#117）。
-- 立たせられたかは、地面に足が付く位置に置けたかで返す（地面が無ければ出現し直していても false）。
-- spawnAt で立たせた体には、立たせた向きを Attribute の SpawnFacing に書く（クライアントがカメラを体の後ろへ戻す）。
-- ロビーへ戻っても CharacterId は書き換えないので、見た目は最後に出撃したキャラクターのまま残る。
-- 被弾による奥義ゲージの増加は DamageService の被ダメージの窓口が足す。
-- 能力値の補正（秘計の鬼神化など）は、addModifierProvider で登録した関数から集めて getStats で足す。
-- 撃破数を足すのは addGekihasu だけで、クライアントの撃破の演出は増えた分を飾る（#182）。出撃の初期化と窓口の SetGekihasu は、
-- 撃破数を書いた後に同期の印（GekihaEnshutsu.SYNC_ATTRIBUTE）に同じ値を書き、クライアントに加算として飾らせない
--
-- - Roblox の自動の出現（Players.CharacterAutoLoads）は止め、出現はここで行う
-- - 骨の体の型紙（ServerStorage.Karada）のあるキャラクターは、KaradaService が組んだ骨の体で出す（#139）。
--   LoadCharacter の間だけ StarterPlayer.StarterCharacter にその体の写しを置く。StarterCharacter は全員で1つなので、
--   出現は1人ずつにする。ほかが置いた StarterCharacter（テストプレイで手で置いたものなど）があれば、触らずにそれで出す
-- - キャラクターは衝突のグループ Player にする。敵の体とはぶつからない（CollisionGroups）
-- - 入室した人はロビーに出現する（出撃中に入った待機中の人も）
-- - 倒れた人（キャラクターが無い人を含む）は、Config.luau の Stage 節の秒数がたつと、
--   setRespawner で登録した関数で出現し直す。既定はロビー。出撃中のメンバーの行き先は StageService が決める

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local GekihaEnshutsu = require(ReplicatedStorage.Shared.GekihaEnshutsu)
local Ground = require(ReplicatedStorage.Shared.Ground)
local NakamaTairyoku = require(ReplicatedStorage.Shared.NakamaTairyoku)
local OugiGauge = require(ReplicatedStorage.Shared.OugiGauge)
local Shizenkaifuku = require(ReplicatedStorage.Shared.Shizenkaifuku)
local Stats = require(ReplicatedStorage.Shared.Stats)
local CollisionGroups = require(script.Parent.Parent.CollisionGroups)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local SentoTomari = require(script.Parent.Parent.SentoTomari)
local KaradaService = require(script.Parent.KaradaService)
local KukakuService = require(script.Parent.KukakuService)
local PartyService = require(script.Parent.PartyService)

local PlayerService = {}

-- 出現位置の周りは先に読み込ませない（RequestStreamAroundAsync を使わない）。先に読み込ませた地形は、遠景の粗い形で
-- 描かれたまま残り、急な山の脇で面が持ち上がって体が埋まって見える（草も出ない。データと当たりは正しい）。体が着いて
-- から読み込む分は細かく描かれる。着いた所が読み込まれるまでは StreamingIntegrityMode が体を止める。
-- 体が着いてからでも、クライアントのカメラがまだ遠く（ロビー）にいる間に届いた地形は同じ粗い形で残る（甲賀1 で 12 回中
-- 6 回。#592）。体を動かす前に行き先をプレイヤーの Attribute の SpawnSaki に書き、クライアントのカメラを先に行かせる
-- （SpawnCameraController）

-- 立たせる位置と向き。onGround なら cframe の高さが足場の高さ（再出撃の足場の検査で選んだ面）で、
-- 地面はその上下 Stage 節の SaishutsugekiAshibaStep の間だけを探す（真上の屋根や柵の上に立たせない）。
-- onGround でなければ、地面は真上から探す
export type Spot = {
	cframe: CFrame,
	onGround: boolean?,
}

-- 出現し直す直前に、立たせる場所を選び直す関数（nil を返すと最初の場所のまま）
export type Resolve = () -> Spot?

-- 倒れた人を見回る間隔（秒）
local DOWN_CHECK_INTERVAL = 0.5

-- spawnAt で出現し直した体に、立たせた向き（水平、長さ 1 の Vector3）を書く Attribute
local SPAWN_FACING_ATTRIBUTE = "SpawnFacing"
-- 出現し直している間だけ、立たせる位置と向き（CFrame）を書くプレイヤーの Attribute
local SPAWN_SAKI_ATTRIBUTE = "SpawnSaki"

-- 今の姿（spawnAt で出現し直している間は、これから出現する姿）のキャラクター ID。
-- CharacterId の変化の通知は遅れて届くことがあるので、これと同じなら出現し直さない
local appliedCharacterIds: { [Player]: string } = {}
-- spawnAt か spawnInLobby で出現し直している最中の人
local spawning: { [Player]: boolean } = {}
-- 最後の出現が戦場だった人。それ以外の体はロビーにいるので、名札に誰かを出す（#77）
local onField: { [Player]: boolean } = {}
-- 出現し直すたびに増やす番号。読み込み・骨の体の組み上がり・ほかの人の LoadCharacter を待つ間に後から出現し直しが
-- 始まったら、古い方は途中でやめる
local spawnTokens: { [Player]: number } = {}
-- 倒れているのに気づいた時刻（os.clock）
local downSince: { [Player]: number } = {}
-- 倒れた人を出現し直させる関数。既定はロビー（start で入れる）
local respawner: ((Player) -> ())? = nil
-- プレイヤーの能力値の補正を返す関数（秘計の鬼神化など）。登録した順に足す
local modifierProviders: { (Player) -> { Stats.Modifier } } = {}

-- 使うキャラクターの ID。Attribute が無いか操作キャラクターでなければ既定のキャラクター
function PlayerService.getCharacterId(player: Player): string
	local id = player:GetAttribute("CharacterId")
	if type(id) == "string" and Stats.baseOf(id) then
		return id
	end
	return Characters.DEFAULT_ID
end

-- プレイヤーの能力値の補正を返す関数を登録する。getStats は登録した関数の補正をすべて足す
function PlayerService.addModifierProvider(provider: (Player) -> { Stats.Modifier })
	table.insert(modifierProviders, provider)
end

-- 今の能力値の補正（登録した関数が返す補正を、登録した順に並べたもの）
function PlayerService.getModifiers(player: Player): { Stats.Modifier }
	local modifiers = {}
	for _, provider in modifierProviders do
		for _, modifier in provider(player) do
			table.insert(modifiers, modifier)
		end
	end
	return modifiers
end

-- 使うキャラクターの能力値。基本値に、登録した関数の補正（秘計の鬼神化など）を足す。
-- 体力の最大は出現したときに当てるので、補正を変えても出現し直すまで変わらない。
-- 移動速度は出現したときと、行動が変わるたび（ActionService の歩きの止め外し）に当て直す
function PlayerService.getStats(player: Player): Stats.Values
	local base = Stats.baseOf(PlayerService.getCharacterId(player)) :: Stats.Values
	return Stats.compute(base, PlayerService.getModifiers(player))
end

-- 撃破数を count（省くと 1）だけ足す
function PlayerService.addGekihasu(player: Player, count: number?)
	player:SetAttribute("Gekihasu", (player:GetAttribute("Gekihasu") :: number? or 0) + (count or 1))
end

-- 制圧数（範囲の中にいる間に味方軍が制圧した拠点の数）を count（省くと 1）だけ足す。数えるのは KyotenService
function PlayerService.addSeiatsusu(player: Player, count: number?)
	player:SetAttribute("Seiatsusu", (player:GetAttribute("Seiatsusu") :: number? or 0) + (count or 1))
end

-- 救援数（救援が要る味方の拠点の範囲の中で倒した敵の数）を count（省くと 1）だけ足す。数えるのは KyotenService
function PlayerService.addKyuensu(player: Player, count: number?)
	player:SetAttribute("Kyuensu", (player:GetAttribute("Kyuensu") :: number? or 0) + (count or 1))
end

-- 討ち取った敵将の数を 1 足す。数えるのは JoninService（将の体力の窓口で、撃破数を足す所の隣）
function PlayerService.addTaishosu(player: Player)
	player:SetAttribute("Taishosu", (player:GetAttribute("Taishosu") :: number? or 0) + 1)
end

-- 受けた傷の合計に、減った体力 amount を足す。足すのは DamageService の被ダメージの窓口
function PlayerService.addHidan(player: Player, amount: number)
	player:SetAttribute("Hidan", (player:GetAttribute("Hidan") :: number? or 0) + amount)
end

-- 撃破数の同期の印に、今の撃破数を書く。クライアントはこの値を、撃破の演出を出さずに基準にする（撃破数を書いた後に呼ぶ）
local function markGekihasuSync(player: Player)
	player:SetAttribute(GekihaEnshutsu.SYNC_ATTRIBUTE, player:GetAttribute("Gekihasu"))
end

-- 撃破数・制圧数・救援数・討ち取った敵将の数・受けた傷の合計を 0 にする
local function resetCounts(player: Player)
	player:SetAttribute("Gekihasu", 0)
	markGekihasuSync(player)
	player:SetAttribute("Seiatsusu", 0)
	player:SetAttribute("Kyuensu", 0)
	player:SetAttribute("Taishosu", 0)
	player:SetAttribute("Hidan", 0)
end

-- 奥義ゲージ。溜まった本数は Attribute の OugiStock、次の1本までの量は OugiGauge に持つ
function PlayerService.getOugi(player: Player): OugiGauge.Gauge
	return {
		stock = player:GetAttribute("OugiStock") :: number? or 0,
		gauge = player:GetAttribute("OugiGauge") :: number? or 0,
	}
end

local function setOugi(player: Player, value: OugiGauge.Gauge)
	player:SetAttribute("OugiStock", value.stock)
	player:SetAttribute("OugiGauge", value.gauge)
end

function PlayerService.addOugiGauge(player: Player, amount: number)
	setOugi(player, OugiGauge.add(PlayerService.getOugi(player), amount))
end

-- 奥義のために1本使う。1本も無ければ使わずに false を返す
function PlayerService.consumeOugiStock(player: Player): boolean
	local ok, next = OugiGauge.consume(PlayerService.getOugi(player))
	if ok then
		setOugi(player, next)
	end
	return ok
end

-- 奥義ゲージを入室したときと同じ（OugiGauge.initial）に戻す
function PlayerService.resetOugi(player: Player)
	setOugi(player, OugiGauge.initial())
end

-- 出撃したときの撃破数・制圧数・救援数・討ち取った敵将の数・受けた傷の合計（0）と奥義ゲージ（OugiGauge.initial）に戻す
function PlayerService.resetForShutsugeki(player: Player)
	resetCounts(player)
	PlayerService.resetOugi(player)
end

-- LoadCharacter で骨の体を置いている最中か（出現を1人ずつにする）
local loadingCharacter = false

-- 今のキャラクター ID の体で出現させる（LoadCharacter）。骨の体の型紙があれば、その体の写しを StarterCharacter に置いて出す。
-- 骨の体が組み終わるのと、ほかの人の LoadCharacter が終わるのを待ってから出す。待つ間に使うキャラクターが変わったら、
-- 変わった後のキャラクターの体で出す（体と、出現したときに当てる能力値と見た目をそろえる）。
-- token は呼んだときの出現し直しの番号（spawnTokens）。待つ間に後から出現し直しが始まっていたら、出さずに false を返す
-- （古い出現し直しが、後から出した体を出し直さない）。出したら true
local function loadCharacter(player: Player, token: number?): boolean
	local characterId: string
	local body: Model?
	repeat
		characterId = PlayerService.getCharacterId(player)
		body = KaradaService.bodyOf(characterId)
		while loadingCharacter do
			task.wait()
		end
	until PlayerService.getCharacterId(player) == characterId
	if spawnTokens[player] ~= token then
		return false
	end
	loadingCharacter = true
	local placed: Model? = nil
	if body and not StarterPlayer:FindFirstChild("StarterCharacter") then
		placed = body:Clone()
		placed.Name = "StarterCharacter"
		placed.Parent = StarterPlayer
	end
	local ok, err = pcall(function()
		player:LoadCharacter()
	end)
	if placed then
		placed:Destroy()
	end
	loadingCharacter = false
	if not ok then
		error(err, 0)
	end
	-- SpawnLocation 内のランダムなずれだけを戻す。高さと向きは体の出現時のまま（庭の柱と高札の間から見る）。
	if spawnTokens[player] == token and not onField[player] then
		local lobby = KukakuService.lobbySpawn()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if lobby and character and root and root:IsA("BasePart") then
			local delta = lobby.Position - root.Position
			character:PivotTo(character:GetPivot() + Vector3.new(delta.X, 0, delta.Z))
		end
	end
	return true
end

-- 出現し直しを始める。番号を進めて返す
local function beginSpawn(player: Player): number
	local token = (spawnTokens[player] or 0) + 1
	spawnTokens[player] = token
	spawning[player] = true
	return token
end

-- 出現し直しを終える。後から別の出現し直しが始まっていれば、そちらに任せる
local function endSpawn(player: Player, token: number)
	if spawnTokens[player] == token then
		spawning[player] = nil
		downSince[player] = nil
		player:SetAttribute(SPAWN_SAKI_ATTRIBUTE, nil)
	end
end

-- spot の地面の高さ。無ければ nil
local function groundOf(spot: Spot): number?
	local position = spot.cframe.Position
	if spot.onGround then
		local step = Config.Stage.SaishutsugekiAshibaStep
		return Ground.heightNear(position.X, position.Z, position.Y, step, step)
	end
	return Ground.heightAt(position.X, position.Z)
end

-- 体を spot の地面に足が付く高さで置く。地面が無ければ置かずに false
local function placeAtSpot(character: Model, spot: Spot): boolean
	local position = spot.cframe.Position
	if spot.onGround then
		local step = Config.Stage.SaishutsugekiAshibaStep
		return Ground.placeCharacterNear(character, position.X, position.Z, position.Y, step, step)
	end
	return Ground.placeCharacter(character, position.X, position.Z)
end

-- 出現し直して地面に立たせられたら true（後から別の出現し直しが始まったとき、出現し直せなかったとき、
-- 地面が無かったときは false）。precheck なら、出現し直す前に地面を確かめ、無ければ出現し直さない
local function spawnAtNow(
	player: Player,
	spot: Spot,
	characterId: string?,
	token: number,
	resolve: Resolve?,
	precheck: boolean
): boolean
	if not player.Parent or spawnTokens[player] ~= token then
		return false
	end
	-- 出現し直す直前に位置を選び直す（再出撃の安全の判定）
	if resolve then
		local again = resolve()
		if again then
			spot = again
		end
	end
	local cframe = spot.cframe
	local position = cframe.Position
	if precheck and not groundOf(spot) then
		warn(
			`PlayerService: {player.Name} を立たせる地面が ({math.round(position.X)}, {math.round(position.Z)}) に無いので、出現し直さなかった`
		)
		return false
	end
	if characterId then
		appliedCharacterIds[player] = characterId
		player:SetAttribute("CharacterId", characterId)
	end
	onField[player] = true
	local look = cframe.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	local facing = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.new(0, 0, -1)
	local saki = Vector3.new(position.X, groundOf(spot) or position.Y, position.Z)
	local mae = player.Character
	if not mae or (mae:GetPivot().Position - saki).Magnitude > Config.CameraView.SakiDistance then
		player:SetAttribute(SPAWN_SAKI_ATTRIBUTE, CFrame.lookAt(saki, saki + facing))
		task.wait(Config.CameraView.SakiMachi)
	end
	local loaded, loadError = pcall(function()
		loadCharacter(player, token)
	end)
	if spawnTokens[player] ~= token then
		return false
	end
	local character = player.Character
	if not loaded or not character then
		warn(`PlayerService: {player.Name} を出現し直せなかった: {loadError}`)
		return false
	end
	-- 出現し直すとロビーの SpawnLocation の ForceField が付く。出撃地点では無敵にしないので外す
	for _, child in character:GetChildren() do
		if child:IsA("ForceField") then
			child:Destroy()
		end
	end
	character:PivotTo(CFrame.lookAt(position, position + facing))
	-- クライアントは、この向きでカメラを体の後ろへ戻す（SpawnCameraController）
	character:SetAttribute(SPAWN_FACING_ATTRIBUTE, facing)
	if not placeAtSpot(character, spot) then
		warn(
			`PlayerService: {player.Name} を ({math.round(position.X)}, {math.round(position.Z)}) の地面に立たせられなかった`
		)
		return false
	end
	return true
end

local function spawnWith(
	player: Player,
	spot: Spot,
	characterId: string?,
	resolve: Resolve?,
	precheck: boolean
): boolean
	local token = beginSpawn(player)
	local ok, placed = pcall(spawnAtNow, player, spot, characterId, token, resolve, precheck)
	endSpawn(player, token)
	if not ok then
		warn(`PlayerService: {player.Name} を出現し直せなかった: {placed}`)
		return false
	end
	return placed == true
end

-- 出現し直して、cframe の位置に cframe の向き（水平の成分）で立たせる。高さは地面（真上から探す）に合わせる。
-- characterId を渡すと、使うキャラクターをそれに変えてから出現し直す。
-- 出現し直すまで待つ（周りは先に読み込ませない。ファイルの頭の説明）。
-- 出現し直して地面に立たせられたら true を返す（地面が無ければ、出現し直していても false）
function PlayerService.spawnAt(player: Player, cframe: CFrame, characterId: string?): boolean
	return spawnWith(player, { cframe = cframe }, characterId, nil, false)
end

-- 再出撃で、spot に立たせる。spawnAt と違い、出現し直す前に地面を確かめ、無ければ出現し直さずに false を返す
-- （倒れたままにして、呼び直しを待つ）。resolve を渡すと、出現し直す直前に呼び、
-- 返した場所に立たせる（nil ならそのまま）。出現し直して地面に立たせられたら true
function PlayerService.spawnAtSpot(player: Player, spot: Spot, resolve: Resolve?): boolean
	return spawnWith(player, spot, nil, resolve, true)
end

-- ロビーの SpawnLocation に出現し直す。出現し直すまで待つ
function PlayerService.spawnInLobby(player: Player)
	if not player.Parent then
		return
	end
	local token = beginSpawn(player)
	onField[player] = nil
	local ok, err = pcall(function()
		loadCharacter(player, token)
	end)
	endSpawn(player, token)
	if not ok then
		warn(`PlayerService: {player.Name} をロビーに出現し直せなかった: {err}`)
	end
end

-- 倒れた人を出現し直させる関数を登録する。登録した関数は、spawnAt か spawnInLobby で出現し直させる
function PlayerService.setRespawner(fn: (Player) -> ())
	respawner = fn
end

-- 倒れているか。キャラクターが無いか、体力が 0 か、Humanoid が Dead の状態か、HumanoidRootPart が無ければ
-- 倒れている（奈落に落ちて体の部品が消えた場合も含める）
local function isDown(player: Player): boolean
	local character = player.Character
	if not character or not character.Parent then
		return true
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid == nil or humanoid.Health <= 0 or humanoid:GetState() == Enum.HumanoidStateType.Dead then
		return true
	end
	return character:FindFirstChild("HumanoidRootPart") == nil
end

-- 倒れてから Config.Stage.SaishutsugekiDelay 秒たった人を出現し直させる
local function checkDown()
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		if spawning[player] or not isDown(player) then
			downSince[player] = nil
			continue
		end
		local since = downSince[player]
		if not since then
			downSince[player] = now
		elseif now - since >= Config.Stage.SaishutsugekiDelay then
			downSince[player] = nil
			task.spawn(respawner or PlayerService.spawnInLobby, player)
		end
	end
end

-- 体力の自然回復（#136）。Roblox が操作キャラクターに自動で入れる既定の Health スクリプト（1 秒ごとに最大体力の 1%）を外し、
-- 同じ式を Config.Stats.Shizenkaifuku の率と間隔で回す（計算は Shizenkaifuku.luau）。既定の分は体が出た後に入ることがあるので、
-- 入ってきたときにも外す。体が消えたら止まる
local KITEI_KAIFUKU = "Health"

local function shizenkaifuku(character: Model, humanoid: Humanoid)
	local function hazusu(child: Instance)
		if child.Name == KITEI_KAIFUKU and child:IsA("Script") then
			-- 入れている最中の親は変えられないので、次の間で消す
			task.defer(child.Destroy, child)
		end
	end
	for _, child in character:GetChildren() do
		hazusu(child)
	end
	character.ChildAdded:Connect(hazusu)

	local params = Config.Stats.Shizenkaifuku
	while character.Parent do
		while character.Parent and Shizenkaifuku.matsu(humanoid.Health, humanoid.MaxHealth, params) do
			local dt = task.wait(params.Kankaku)
			-- 見せ場で戦場を止めている間（#680）は回復しない
			if not SentoTomari.chuKa() then
				humanoid.Health = Shizenkaifuku.tsugi(humanoid.Health, humanoid.MaxHealth, dt, params)
			end
		end
		humanoid.HealthChanged:Wait()
	end
end

local function onCharacterAdded(player: Player, character: Model)
	-- 敵の体とぶつからないグループにする（敵が上に乗って動けなくならないように）
	CollisionGroups.apply(character, CollisionGroups.PLAYER)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local stats = PlayerService.getStats(player)
	-- 決着の演出の間に出てきた体も歩かせない（読み込みの途中で決着したとき。演出を抜けたら ActionService.atenaoshi で戻す。#126）
	local ketchaku = PartyService.getPhase() == "Ketchaku"
	humanoid.WalkSpeed = if ketchaku then 0 else stats.WalkSpeed
	humanoid.MaxSlopeAngle = Config.Appearance.MaxSlopeAngle
	humanoid.UseJumpPower = false
	humanoid.JumpHeight = if ketchaku then 0 else Config.Jump.Height
	humanoid.MaxHealth = stats.MaxHealth
	humanoid.Health = stats.MaxHealth
	task.spawn(shizenkaifuku, character, humanoid)
	local characterId = PlayerService.getCharacterId(player)
	appliedCharacterIds[player] = characterId
	task.spawn(function()
		Appearance.applyToCharacter(character, characterId)
		-- ロビーでは全員が同じ体のことがあるので、キャラクターの名前では誰か読めない（#77）
		if not onField[player] then
			Appearance.setNameTagText(character, player.DisplayName)
		end
	end)
end

local function onPlayerAdded(player: Player)
	if player:GetAttribute("CharacterId") == nil then
		player:SetAttribute("CharacterId", Characters.DEFAULT_ID)
	end
	resetCounts(player)
	setOugi(player, OugiGauge.initial())

	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		onCharacterAdded(player, player.Character)
	else
		-- 自動の出現を止めているので、入室した人をロビーに出す（出撃中に入った待機中の人も）
		task.spawn(PlayerService.spawnInLobby, player)
	end
	-- 使うキャラクターが変わったら、能力値と見た目を当て直すために出現し直す。
	-- 今の姿がすでにそのキャラクターのとき（spawnAt が出現し直すときを含む）は何もしない。
	-- 体を待つ間に後から出現し直しが始まったら、そちらに任せる（そちらが今のキャラクターで出す）
	player:GetAttributeChangedSignal("CharacterId"):Connect(function()
		if not player.Character or appliedCharacterIds[player] == PlayerService.getCharacterId(player) then
			return
		end
		loadCharacter(player, spawnTokens[player])
	end)
end

local function registerDebugCommands()
	DebugCommand.register(
		"SetCharacter",
		"<プレイヤー名> <キャラクター ID>",
		"使うキャラクターを変えて出現し直す（ロビーのフェーズだけ。ほかのフェーズでは何も変えずに断る）",
		function(name, characterId)
			local player = DebugCommand.findPlayer(name)
			-- 戦闘中に出現し直すと出撃地点を通らずロビーの SpawnLocation に出るので、ロビーでだけ受ける（#142 の PM判断 2026-11-01 09:45）
			local phase = PartyService.getPhase()
			if phase ~= "Lobby" then
				return `{player.Name} の {tostring(characterId)} への切り替えを拒否した（ロビーのフェーズだけ。今のフェーズ {phase}）`
			end
			if type(characterId) ~= "string" or not Stats.baseOf(characterId) then
				local ids = {}
				for id in Config.Stats.Characters do
					table.insert(ids, id)
				end
				table.sort(ids)
				error(
					`キャラクター ID は {table.concat(ids, "、")} のどれか（{tostring(characterId)}）`,
					0
				)
			end
			-- 出現し直すのは CharacterId の変化を見ている onPlayerAdded の処理
			player:SetAttribute("CharacterId", characterId)
			local stats = PlayerService.getStats(player)
			return `{player.Name} を {characterId} にした（体力 {stats.MaxHealth}、移動速度 {stats.WalkSpeed}）`
		end
	)
	DebugCommand.register(
		"DumpPlayerStats",
		"<プレイヤー名>",
		"プレイヤーの今の能力値と、足している補正（秘計の鬼神化など）を JSON で返す",
		function(name)
			local player = DebugCommand.findPlayer(name)
			local stats: { [string]: number } = PlayerService.getStats(player) :: any
			local values = {}
			for _, stat in Stats.names do
				values[stat] = math.round(stats[stat] * 100) / 100
			end
			return HttpService:JSONEncode({
				characterId = PlayerService.getCharacterId(player),
				stats = values,
				modifiers = PlayerService.getModifiers(player),
			})
		end
	)
	-- 撃破数・制圧数・救援数・討ち取った敵将の数・受けた傷の合計を書き換える窓口（SetGekihasu・SetSeiatsusu・SetKyuensu・
	-- SetTaishosu・SetHidan）。撃破数は同期として書き、クライアントの撃破の演出（加算と節目）を出さない
	for _, entry in
		{
			{ "Gekihasu", "撃破数" },
			{ "Seiatsusu", "制圧数" },
			{ "Kyuensu", "救援数" },
			{ "Taishosu", "討ち取った敵将の数" },
			{ "Hidan", "受けた傷の合計" },
		}
	do
		local attribute, label = entry[1], entry[2]
		local description = if attribute == "Gekihasu"
			then `{label}を書き換える（撃破の演出は出さない。演出を出すときは AddGekihasu）`
			else `{label}を書き換える`
		DebugCommand.register(`Set{attribute}`, `<プレイヤー名> <{label}>`, description, function(name, value)
			local player = DebugCommand.findPlayer(name)
			local count = math.max(0, math.floor(DebugCommand.toNumber(value, label)))
			player:SetAttribute(attribute, count)
			if attribute == "Gekihasu" then
				markGekihasuSync(player)
			end
			return `{player.Name} の{label}を {count} にした`
		end)
	end
	DebugCommand.register(
		"AddGekihasu",
		"<プレイヤー名> <数>",
		"撃破数を、敵を倒したときと同じ足し方（addGekihasu）で数だけ足す。HUD の撃破の演出（加算・節目）が出る",
		function(name, value)
			local player = DebugCommand.findPlayer(name)
			local count = math.floor(DebugCommand.toNumber(value, "数"))
			if count < 1 then
				error(`数は 1 以上で指定する（{count}）`, 0)
			end
			PlayerService.addGekihasu(player, count)
			return `{player.Name} の撃破数に {count} を足して {player:GetAttribute("Gekihasu")} にした`
		end
	)
	DebugCommand.register(
		"SetEnshutsuKeigen",
		"<プレイヤー名> <on|off|auto>",
		"本人の撃破の演出の軽減を決める。on は広げる・動かす・残像・光を止めて数と節目の文だけを出し、off は止めない。"
			.. "auto は Roblox の設定のモーションの軽減に従う（Player の Attribute の EnshutsuKeigen）",
		function(name, value)
			local player = DebugCommand.findPlayer(name)
			local mode = GekihaEnshutsu.parseKeigenMode(value)
			if not mode then
				error(`on・off・auto のどれかで指定する（{tostring(value)}）`, 0)
			end
			player:SetAttribute(GekihaEnshutsu.KEIGEN_ATTRIBUTE, if mode == "Auto" then nil else mode)
			return `{player.Name} の撃破の演出の軽減を {mode} にした`
		end
	)
	DebugCommand.register(
		"SetHealth",
		"<プレイヤー名> <体力|max>",
		"キャラクターの体力を書き換える（0〜上限。max で上限。0 にすると倒れる）。HUD の体力の表示を確かめる用",
		function(name, value)
			local player = DebugCommand.findPlayer(name)
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if not humanoid then
				return `{player.Name} のキャラクターがいない`
			end
			local health = if type(value) == "string" and string.lower(value) == "max"
				then humanoid.MaxHealth
				else math.clamp(DebugCommand.toNumber(value, "体力"), 0, humanoid.MaxHealth)
			humanoid.Health = health
			return `{player.Name} の体力を {math.ceil(health)} / {math.ceil(humanoid.MaxHealth)} にした`
		end
	)
	DebugCommand.register(
		"SetNakamaTairyokuJibun",
		"<プレイヤー名> <on|off>",
		"仲間の頭上の体力バー（#183）を、本人の画面で本人の頭上にも出す（on）か、ほかの出撃メンバーだけに戻す（off）。"
			.. "1人のテストプレイでバーの見た目と減り方を確かめる用（Player の Attribute の NakamaTairyokuJibun。"
			.. "出撃とロビーへの帰還では消さず、テストプレイを止めれば消える）",
		function(name, value)
			local player = DebugCommand.findPlayer(name)
			local jibun = NakamaTairyoku.parseJibun(value)
			if jibun == nil then
				error(`on か off で指定する（{tostring(value)}）`, 0)
			end
			player:SetAttribute(NakamaTairyoku.JIBUN_ATTRIBUTE, if jibun then true else nil)
			return if jibun
				then `{player.Name} の画面で、{player.Name} の頭上にも仲間の体力バーを出す（出撃中だけ）`
				else `{player.Name} の画面の仲間の体力バーを、ほかの出撃メンバーだけに戻した`
		end
	)
	DebugCommand.register(
		"SetOugiGauge",
		"<プレイヤー名> <量>",
		`奥義ゲージの合計の量を書き換える（1本 {Config.Ougi.PerStock}、0〜{Config.Ougi.PerStock * Config.Ougi.MaxStock}）`,
		function(name, value)
			local player = DebugCommand.findPlayer(name)
			local ougi = OugiGauge.fromTotal(DebugCommand.toNumber(value, "量"))
			setOugi(player, ougi)
			return `{player.Name} の奥義ゲージを {ougi.stock} 本と {ougi.gauge} にした`
		end
	)
	DebugCommand.register(
		"SetOugiStock",
		"<プレイヤー名> <本数>",
		`奥義ゲージの本数を書き換え、次の1本までの量を 0 にする（0〜{Config.Ougi.MaxStock}）`,
		function(name, value)
			local player = DebugCommand.findPlayer(name)
			local stock = math.clamp(math.floor(DebugCommand.toNumber(value, "本数")), 0, Config.Ougi.MaxStock)
			setOugi(player, { stock = stock, gauge = 0 })
			return `{player.Name} の奥義ゲージを {stock} 本にした`
		end
	)
end

function PlayerService.start()
	-- 出現の場所とタイミングはここで決める。止める前に入室して自動で出現した人は、そのまま続ける
	Players.CharacterAutoLoads = false
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		appliedCharacterIds[player] = nil
		spawning[player] = nil
		onField[player] = nil
		spawnTokens[player] = nil
		downSince[player] = nil
	end)
	registerDebugCommands()
	task.spawn(function()
		while true do
			task.wait(DOWN_CHECK_INTERVAL)
			checkDown()
		end
	end)
end

return PlayerService
