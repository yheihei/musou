--!strict
-- 出撃前の選択（ストーリー・ステージ・キャラクター・秘計）の状態を持ち、Remote の選択を受け付ける。
-- 受け付けるかは ReplicatedStorage.Shared.SelectionRules が決め、拒否したら SelectionRejected で本人に理由を返す。
-- 選択の状態（計算は ReplicatedStorage.Shared.Sentaku）は範囲（PartyService の主のパーティーか、募集の組）ごとに持ち、
-- PartyService.setExtraProvider で PartyState に載せ、変わるたびにその範囲の全員へ送り直す。
--
-- - ストーリーはリーダーだけが、ロビーのフェーズで、リーダーが開放したステージのあるストーリーから選べる
-- - ステージはリーダーだけが、ロビーのフェーズで、リーダーの開放済みのステージから選べる
-- - ステージを選ぶと、ストーリーもそのステージのクランにする。選んでいるストーリーと別のストーリーのステージでも
--   拒否せず、ストーリーを切り替える（後から押した方を通す）
-- - 別のストーリーを選んだら、ステージの選択を外す
-- - リーダーが代わったときと、リーダーの開放済みが変わったときに確かめ直し、開放していないステージの選択と、
--   開放したステージの無いストーリーの選択を外す。進行を読み終える前の人がリーダーになったら
--   （プライベートサーバーの持ち主が入ったときなど）、読み終えてから確かめ直す
-- - キャラクターはステージを選んだ後に、ストーリーのクランの操作キャラクターから、他のメンバーと重ならずに選べる
-- - ストーリーかステージが変わったら、選べなくなったキャラクターの選択を外す
-- - 秘計は1枚ずつ選ぶか外し、本人が覚えた秘計（JukurendoService）から、持ち込みの上限まで、
--   他のメンバーと重ならずに選べる（先に選んだ人のもの）。熟練度の記録を読み終える前は選べない。
--   秘計の枚数は出撃の条件にしない
-- - 覚えた秘計の記録が変わったら（窓口で記録を消したときなど）、覚えていない秘計の選択を外す
-- - 抜けた人の選択は外し、ほかの人が選べるようにする
-- - リザルトからロビーへ戻ったら、StageService が clear でストーリー以外の選択を外す。
--   続けて同じストーリーを遊べるよう、ストーリーは残す
-- - リザルトからリトライでロビーへ戻ったら、選択は残し、StageService が revalidate で確かめ直す
--   （リーダーが進行を読み終える前なら、ステージとストーリーは読み終えてから確かめ直す）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hikei = require(ReplicatedStorage.Shared.Hikei)
local Party = require(ReplicatedStorage.Shared.Party)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local SelectionRules = require(ReplicatedStorage.Shared.SelectionRules)
local Sentaku = require(ReplicatedStorage.Shared.Sentaku)
local Stages = require(ReplicatedStorage.Shared.Stages)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local JukurendoService = require(script.Parent.JukurendoService)
local PartyService = require(script.Parent.PartyService)
local ProgressService = require(script.Parent.ProgressService)

local SelectionService = {}

-- 選択は範囲（PartyService の主のパーティーか、募集の組）ごとに持つ（#188）。主のパーティーの分は最初から持つ
local sentaku: { [number]: Sentaku.Sentaku } = { [PartyService.MAIN] = Sentaku.new() }
-- 範囲ごとの、最後に確かめたときのリーダー
local lastLeader: { [number]: Player } = {}
local rejectedRemote: RemoteEvent
-- キャラクターを選ぶ本人の準備を確かめる関数（PlayerService が渡す）
local characterGuard: ((player: Player) -> SelectionRules.Reject?)? = nil

local function sentakuOf(scope: number): Sentaku.Sentaku
	local found = sentaku[scope]
	if not found then
		found = Sentaku.new()
		sentaku[scope] = found
	end
	return found
end

-- その人のいる範囲の選択。どの範囲にもいなければ nil
local function sentakuOfPlayer(player: Player): Sentaku.Sentaku?
	local scope = PartyService.scopeOf(player)
	return if scope then sentakuOf(scope) else nil
end

-- 選択を送った人の立場。どの範囲にもいない人は、待機中の人と同じく選べない
local function requesterOf(player: Player): SelectionRules.Requester
	local scope = PartyService.scopeOf(player)
	if not scope then
		return { phase = "Lobby", isLeader = false, waiting = true }
	end
	return {
		phase = PartyService.phaseOf(scope),
		isLeader = PartyService.leaderOf(scope) == player,
		waiting = PartyService.isWaiting(player),
	}
end

-- 範囲のリーダーの開放済みのステージ。誰もいなければ空
local function leaderUnlocked(scope: number): { string }
	local leader = PartyService.leaderOf(scope)
	return if leader then ProgressService.getUnlocked(leader) else {}
end

-- 主のパーティーが選んでいるステージ。選んでいなければ nil
function SelectionService.getStage(): string?
	return sentakuOf(PartyService.MAIN).stage
end

-- その人のいる範囲が選んでいるステージ。選んでいないか、どの範囲にもいなければ nil
function SelectionService.stageOf(player: Player): string?
	local mine = sentakuOfPlayer(player)
	return if mine then mine.stage else nil
end

-- 選んだキャラクター。選んでいなければ nil
function SelectionService.getCharacter(player: Player): string?
	local mine = sentakuOfPlayer(player)
	return if mine then mine.characters[player.UserId] else nil
end

-- ストーリーを選ぶ。受け付けたら nil、受け付けなければ拒否の理由を返す。
-- 別のストーリーを選んだら、ステージの選択と、そのストーリーで選べないキャラクターの選択を外す
function SelectionService.selectStory(player: Player, clanId: string): SelectionRules.Reject?
	local scope = PartyService.scopeOf(player)
	local reject = SelectionRules.checkStory(requesterOf(player), clanId, if scope then leaderUnlocked(scope) else {})
	if reject then
		return reject
	end
	if scope and Sentaku.setStory(sentakuOf(scope), clanId :: Stages.ClanId) then
		PartyService.refresh(scope)
	end
	return nil
end

-- ステージを選ぶ。受け付けたら nil、受け付けなければ拒否の理由を返す。ストーリーもステージのクランにする
function SelectionService.selectStage(player: Player, stageId: string): SelectionRules.Reject?
	local scope = PartyService.scopeOf(player)
	local reject = SelectionRules.checkStage(requesterOf(player), stageId, if scope then leaderUnlocked(scope) else {})
	if reject then
		return reject
	end
	if scope and Sentaku.setStage(sentakuOf(scope), stageId) then
		PartyService.refresh(scope)
	end
	return nil
end

-- キャラクターを選ぶ本人の準備を確かめる関数を渡す。受け付けないなら拒否の理由を返す関数
function SelectionService.setCharacterGuard(guard: (player: Player) -> SelectionRules.Reject?)
	characterGuard = guard
end

-- キャラクターを選ぶ。受け付けたら nil、受け付けなければ拒否の理由を返す。前に選んでいたキャラクターは外れる
function SelectionService.selectCharacter(player: Player, characterId: string): SelectionRules.Reject?
	local scope = PartyService.scopeOf(player)
	local mine = if scope then sentakuOf(scope) else nil
	local stage = if mine and mine.stage then Stages.get(mine.stage) else nil
	local taken = if mine then Sentaku.takenCharacters(mine, player.UserId) else {}
	local reject = SelectionRules.checkCharacter(requesterOf(player), characterId, stage, taken)
	if not reject and characterGuard then
		reject = characterGuard(player)
	end
	if reject then
		return reject
	end
	if scope and mine and Sentaku.setCharacter(mine, player.UserId, characterId) then
		PartyService.refresh(scope)
	end
	return nil
end

-- 選んだ順の秘計
function SelectionService.getHikei(player: Player): { string }
	local mine = sentakuOfPlayer(player)
	return if mine then Sentaku.hikeiOf(mine, player.UserId) else {}
end

-- 秘計を1枚選ぶ（selected が true）か外す（false）。受け付けたら nil、受け付けなければ拒否の理由を返す。
-- 選べるのは覚えた秘計だけで、熟練度の記録を読み終える前は選べない
function SelectionService.selectHikei(player: Player, hikeiId: string, selected: boolean): SelectionRules.Reject?
	local scope = PartyService.scopeOf(player)
	local mine = if scope then sentakuOf(scope) else nil
	local now = if mine then Sentaku.hikeiOf(mine, player.UserId) else {}
	local taken = if mine then Sentaku.takenHikei(mine, player.UserId) else {}
	local learned = if JukurendoService.isReady(player) then JukurendoService.getLearned(player) else nil
	local reject, next = SelectionRules.applyHikei(requesterOf(player), hikeiId, selected, now, taken, learned)
	if reject then
		return reject
	end
	if scope and mine and Sentaku.setHikei(mine, player.UserId, next) then
		PartyService.refresh(scope)
	end
	return nil
end

-- 範囲の出撃するメンバーのうち、今のまま出撃すると秘計が 0 枚になる人（UserId）と理由。配り方は出撃のとき（HikeiService）と
-- 同じ Hikei の関数で、メンバーの順も同じ（#97 の PM判断 2026-11-04 17:43）
local function hikeiFusokuNow(scope: number): { [number]: Hikei.Fusoku }
	local mine = sentakuOf(scope)
	local members = PartyService.activePlayersOf(scope)
	local selections: { { string } } = {}
	local learned: { { string } } = {}
	for index, member in members do
		selections[index] = mine.hikei[member.UserId] or {}
		learned[index] = JukurendoService.getLearned(member)
	end
	local result: { [number]: Hikei.Fusoku } = {}
	for index, fusoku in Hikei.fusokuOf(selections, learned) do
		result[members[index].UserId] = fusoku
	end
	return result
end

-- 覚えていない秘計の選択を外す（窓口で熟練度の記録を消したときなど）。覚えた秘計が変わると 0 枚の知らせ（hikeiFusoku）も変わるので、
-- 読み終えた人の記録が変わるたびに、その人の範囲へ送り直す
local function releaseUnlearnedHikei(player: Player)
	local scope = PartyService.scopeOf(player)
	if not scope or not JukurendoService.isReady(player) then
		return
	end
	Sentaku.keepLearned(sentakuOf(scope), player.UserId, JukurendoService.getLearned(player))
	PartyService.refresh(scope)
end

-- 主のパーティーのステージ・キャラクター・秘計の選択を外し、全員に送り直す（リザルトからロビーへ戻ったとき）。
-- 続けて同じストーリーを遊べるよう、ストーリーは残す
function SelectionService.clear()
	Sentaku.clear(sentakuOf(PartyService.MAIN))
	PartyService.refresh(PartyService.MAIN)
end

-- 範囲の今のリーダーでストーリーとステージの選択を確かめ直し、送り直す
local function recheckSelection(scope: number)
	Sentaku.releaseLocked(sentakuOf(scope), leaderUnlocked(scope))
	PartyService.refresh(scope)
end

local function releaseLeftMembers(scope: number)
	Sentaku.releaseLeft(sentakuOf(scope), function(userId: number): boolean
		return PartyService.isMemberOf(scope, userId)
	end)
end

-- リトライでロビーへ戻ったときに、主のパーティーの残した選択を確かめ直して全員に送り直す。
-- 抜けた人の選択を外し、今のリーダーが開放していないステージとストーリーの選択と、選べなくなったキャラクターの選択を外す。
-- 今のリーダーが進行を読み終える前（待機中だった持ち主がリーダーになったときなど）は、ステージとストーリーの選択は残し、
-- 読み終えたとき（ProgressService.changed）に確かめ直す（onPartyChanged と同じ）
function SelectionService.revalidate()
	local scope = PartyService.MAIN
	local mine = sentakuOf(scope)
	releaseLeftMembers(scope)
	local leader = PartyService.leaderOf(scope)
	lastLeader[scope] = leader :: Player
	if not leader or ProgressService.isReady(leader) then
		Sentaku.releaseLocked(mine, leaderUnlocked(scope))
	end
	Sentaku.releaseInvalidCharacters(mine)
	PartyService.refresh(scope)
end

-- 入退室とフェーズの変化のたびに呼ぶ。抜けた人の選択は PartyState に載らないので、送り直すのはリーダーが代わったときだけ。
-- 進行を読み終える前の人がリーダーになったとき（プライベートサーバーの持ち主が入ったときなど）は、送り直すだけにし、
-- 読み終えたとき（ProgressService.changed）に確かめ直す。読み終える前は新規の進行とみなされ、開放済みのステージの選択まで外れるため。
-- 無くなった範囲（全員が抜けた組）の選択は捨てる
local function onPartyChanged()
	local alive: { [number]: boolean } = {}
	for _, scope in PartyService.scopes() do
		alive[scope] = true
		releaseLeftMembers(scope)
		local leader = PartyService.leaderOf(scope)
		if leader ~= lastLeader[scope] then
			lastLeader[scope] = leader :: Player
			if leader and not ProgressService.isReady(leader) then
				PartyService.refresh(scope)
			else
				recheckSelection(scope)
			end
		end
	end
	for scope in sentaku do
		if not alive[scope] then
			sentaku[scope] = nil
			lastLeader[scope] = nil
		end
	end
end

local function reject(player: Player, reason: SelectionRules.Reject)
	rejectedRemote:FireClient(player, reason)
end

local function onSelectStory(player: Player, clanId: unknown)
	if not RemoteSchema.validate.SelectStory(clanId) then
		return
	end
	local reason = SelectionService.selectStory(player, clanId :: string)
	if reason then
		reject(player, reason)
	end
end

local function onSelectStage(player: Player, stageId: unknown)
	if not RemoteSchema.validate.SelectStage(stageId) then
		return
	end
	local reason = SelectionService.selectStage(player, stageId :: string)
	if reason then
		reject(player, reason)
	end
end

local function onSelectCharacter(player: Player, characterId: unknown)
	if not RemoteSchema.validate.SelectCharacter(characterId) then
		return
	end
	local reason = SelectionService.selectCharacter(player, characterId :: string)
	if reason then
		reject(player, reason)
	end
end

local function onSelectHikei(player: Player, hikeiId: unknown, selected: unknown)
	if not RemoteSchema.validate.SelectHikei(hikeiId, selected) then
		return
	end
	local reason = SelectionService.selectHikei(player, hikeiId :: string, selected :: boolean)
	if reason then
		reject(player, reason)
	end
end

local function registerDebugCommands()
	DebugCommand.register(
		"SelectStory",
		"<プレイヤー名> <クラン ID>",
		"Remotes.SelectStory と同じ処理でストーリーを選ぶ",
		function(name, clanId)
			local player = DebugCommand.findPlayer(name)
			if not RemoteSchema.validate.SelectStory(clanId) then
				error(`クラン ID の形が正しくない（{tostring(clanId)}）`, 0)
			end
			local reason = SelectionService.selectStory(player, clanId)
			if reason then
				return `{player.Name} の {clanId} のストーリーの選択を拒否した（{reason}）`
			end
			return `{player.Name} が {clanId} のストーリーを選んだ（ステージ {SelectionService.stageOf(
				player
			) or "未選択"}）`
		end
	)
	DebugCommand.register(
		"SelectStage",
		"<プレイヤー名> <ステージ ID>",
		"Remotes.SelectStage と同じ処理でステージを選ぶ（ストーリーもステージのクランになる）",
		function(name, stageId)
			local player = DebugCommand.findPlayer(name)
			if not RemoteSchema.validate.SelectStage(stageId) then
				error(`ステージ ID の形が正しくない（{tostring(stageId)}）`, 0)
			end
			local reason = SelectionService.selectStage(player, stageId)
			if reason then
				return `{player.Name} の {stageId} の選択を拒否した（{reason}）`
			end
			return `{player.Name} が {stageId} を選んだ（ストーリー {tostring(
				(sentakuOfPlayer(player) :: Sentaku.Sentaku).story
			)}）`
		end
	)
	DebugCommand.register(
		"SelectCharacter",
		"<プレイヤー名> <キャラクター ID>",
		"Remotes.SelectCharacter と同じ処理でキャラクターを選ぶ",
		function(name, characterId)
			local player = DebugCommand.findPlayer(name)
			if not RemoteSchema.validate.SelectCharacter(characterId) then
				error(`キャラクター ID の形が正しくない（{tostring(characterId)}）`, 0)
			end
			local reason = SelectionService.selectCharacter(player, characterId)
			if reason then
				return `{player.Name} の {characterId} の選択を拒否した（{reason}）`
			end
			return `{player.Name} が {characterId} を選んだ`
		end
	)
	DebugCommand.register(
		"SelectHikei",
		"<プレイヤー名> <秘計 ID> [true|false]",
		"Remotes.SelectHikei と同じ処理で秘計を選ぶ（false で外す、既定は true）",
		function(name, hikeiId, value)
			local player = DebugCommand.findPlayer(name)
			local selected = not (value == false or value == "false")
			if not RemoteSchema.validate.SelectHikei(hikeiId, selected) then
				error(`秘計 ID の形が正しくない（{tostring(hikeiId)}）`, 0)
			end
			local verb = if selected then "選択" else "取り外し"
			local reason = SelectionService.selectHikei(player, hikeiId, selected)
			if reason then
				return `{player.Name} の {hikeiId} の{verb}を拒否した（{reason}）`
			end
			local list = SelectionService.getHikei(player)
			local chosen = if #list > 0 then table.concat(list, "、") else "なし"
			return `{player.Name} の {hikeiId} の{verb}を受け付けた（選んだ秘計: {chosen}）`
		end
	)
end

function SelectionService.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	rejectedRemote = remotes:WaitForChild("SelectionRejected") :: RemoteEvent
	local selectStory = remotes:WaitForChild("SelectStory") :: RemoteEvent
	selectStory.OnServerEvent:Connect(onSelectStory)
	local selectStage = remotes:WaitForChild("SelectStage") :: RemoteEvent
	selectStage.OnServerEvent:Connect(onSelectStage)
	local selectCharacter = remotes:WaitForChild("SelectCharacter") :: RemoteEvent
	selectCharacter.OnServerEvent:Connect(onSelectCharacter)
	local selectHikei = remotes:WaitForChild("SelectHikei") :: RemoteEvent
	selectHikei.OnServerEvent:Connect(onSelectHikei)

	PartyService.setExtraProvider(function(scope: number): Party.Extra
		local mine = sentakuOf(scope)
		local fusoku = hikeiFusokuNow(scope)
		return {
			story = mine.story,
			stage = mine.stage,
			unlockedStages = leaderUnlocked(scope),
			characterOf = function(userId: number): string?
				return mine.characters[userId]
			end,
			hikeiOf = function(userId: number): { string }
				return Sentaku.hikeiOf(mine, userId)
			end,
			hikeiFusokuOf = function(userId: number): Hikei.Fusoku?
				return fusoku[userId]
			end,
		}
	end)
	PartyService.changed:Connect(onPartyChanged)
	JukurendoService.changed:Connect(releaseUnlearnedHikei)
	-- リーダーの進行を読み終えたときや、クリアで開放済みが増えたとき
	ProgressService.changed:Connect(function(player: Player)
		local scope = PartyService.scopeOf(player)
		if scope and player == PartyService.leaderOf(scope) then
			recheckSelection(scope)
		end
	end)
	registerDebugCommands()
	onPartyChanged()
end

return SelectionService
