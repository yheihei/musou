--!strict
-- パーティーとリーダーの管理。入退室をパーティーに反映し、変化のたびに全員へ、
-- 入室した人には入室直後に PartyState を送る。計算は ReplicatedStorage.Shared.Party が持つ。
-- フェーズはステージの進行（StageService）が setPhase で変える。
-- 選択中のステージやキャラクターなど、ほかのサービスが持つ状態は setExtraProvider で PartyState に載せる。
-- プライベートサーバーでは、持ち主（game.PrivateServerOwnerId）がパーティーにいて待機中でなければ持ち主をリーダーにする。
-- PrivateServerOwnerId が 0 のサーバー（公開サーバーと予約サーバー）には持ち主がいない。
-- Studio ではプライベートサーバーを立てられないので、窓口の SetPrivateServerOwner で持ち主を上書きして確かめる
--
-- 募集（#188。Config の Boshu 節の旗、窓口の SetBoshu で上書き）が有効なロビーのサーバーでは、入室した人を主のパーティーに
-- 入れない。人は組（ReplicatedStorage.Shared.PartyDaicho の台帳）に入り、組の人にはその組の PartyState を、どの組にもいない人には
-- 空の PartyState（メンバーなし、ロビーのフェーズ）を、人ごとに送る。主のパーティーは空のままで、戦闘は始まらない。
-- 戦闘のサーバー（SentoHantei）と、旗が無効のサーバーは、今までどおり主のパーティーだけを使う。
-- パーティーと選択の状態を引く単位を範囲と呼ぶ（主のパーティーは MAIN、組は組の番号）

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Boshu = require(ReplicatedStorage.Shared.Boshu)
local Moji = require(ReplicatedStorage.Shared.Moji)
local Party = require(ReplicatedStorage.Shared.Party)
local PartyDaicho = require(ReplicatedStorage.Shared.PartyDaicho)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local Title = require(ReplicatedStorage.Shared.Title)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local SentoHantei = require(script.Parent.Parent.SentoHantei)

local PartyService = {}

local party = Party.new()
-- 募集の組の台帳。募集が有効な間だけ組が入る
local daicho = PartyDaicho.new()
-- 窓口で上書きした募集の旗。nil なら Config のまま
local boshuOverride: boolean? = nil
-- 窓口で上書きした、設定人数がそろうまで出撃できない検査の旗（#185）。nil なら Config のまま
local soroiOverride: boolean? = nil
local partyStateRemote: RemoteEvent
local rejectedRemote: RemoteEvent
local changed = Instance.new("BindableEvent")
-- PartyState に載せる、ほかのサービスが持つ状態を、範囲ごとに返す関数
local extraProvider: ((scope: number) -> Party.Extra)? = nil
-- プライベートサーバーの持ち主の上書き（窓口の SetPrivateServerOwner。確認用）。nil なら game.PrivateServerOwnerId を使う
local ownerOverride: number? = nil

-- パーティーが変わったとき（入退室とフェーズの変化）に発火する
PartyService.changed = changed.Event

-- 範囲（#188）。パーティーと選択の状態を引く単位。主のパーティー（1サーバー1パーティーの今までのパーティー）は MAIN
PartyService.MAIN = 0

-- このサーバーで募集（複数の組）を使っているか
function PartyService.isBoshu(): boolean
	return Boshu.yukou(
		if boshuOverride ~= nil then boshuOverride else Boshu.hata(RunService:IsStudio()),
		SentoHantei.isSento()
	)
end

-- 募集の組の出撃に、在籍の人数が設定人数（上限）とそろうことが要るか（#185。既定は Config.Boshu.SoroiYukou、窓口の SetNinzuSoroi で上書き）
function PartyService.isSoroi(): boolean
	return if soroiOverride ~= nil then soroiOverride else Boshu.soroiHata()
end

-- 範囲のパーティー。無い範囲なら nil
local function partyOf(scope: number): Party.Party?
	if scope == PartyService.MAIN then
		return party
	end
	local kumi = PartyDaicho.get(daicho, scope)
	return if kumi then kumi.party else nil
end

-- その人のいる範囲。どの範囲にもいなければ nil
function PartyService.scopeOf(player: Player): number?
	if Party.get(party, player.UserId) then
		return PartyService.MAIN
	end
	local kumi = PartyDaicho.kumiOf(daicho, player.UserId)
	return if kumi then kumi.id else nil
end

-- 今ある範囲の一覧。主のパーティーはいつもある
function PartyService.scopes(): { number }
	local result = { PartyService.MAIN }
	for _, kumi in daicho.kumi do
		table.insert(result, kumi.id)
	end
	return result
end

-- 範囲のフェーズ。無い範囲はロビー
function PartyService.phaseOf(scope: number): Party.Phase
	local found = partyOf(scope)
	return if found then found.phase else "Lobby"
end

-- 範囲のリーダーの Player。誰もいなければ nil
function PartyService.leaderOf(scope: number): Player?
	local found = partyOf(scope)
	local leader = if found then Party.leader(found) else nil
	return if leader then Players:GetPlayerByUserId(leader.userId) else nil
end

-- 範囲のメンバーか。抜けた後は false
function PartyService.isMemberOf(scope: number, userId: number): boolean
	local found = partyOf(scope)
	return found ~= nil and Party.get(found, userId) ~= nil
end

-- 範囲の出撃するメンバー（待機中でない人）の Player を入った順に返す
function PartyService.activePlayersOf(scope: number): { Player }
	local result = {}
	local found = partyOf(scope)
	for _, member in if found then Party.activeMembers(found) else {} do
		local player = Players:GetPlayerByUserId(member.userId)
		if player then
			table.insert(result, player)
		end
	end
	return result
end

-- PartyState に載せる状態（ストーリー・ステージ・開放済みのステージ・キャラクター・秘計）を、範囲ごとに返す関数を登録する
function PartyService.setExtraProvider(provider: (scope: number) -> Party.Extra)
	extraProvider = provider
end

-- 範囲の PartyState。募集の組なら、人数の上限（jogen）を載せる
local function stateOf(scope: number): RemoteSchema.PartyState
	local found = partyOf(scope) or Party.new()
	local state = Party.toState(found, if extraProvider then extraProvider(scope) else nil)
	local kumi = if scope ~= PartyService.MAIN then PartyDaicho.get(daicho, scope) else nil
	if kumi then
		state.jogen = kumi.jogen
		if PartyService.isSoroi() then
			state.soroi = true
		end
	end
	return state
end

-- 主のパーティーの PartyState
function PartyService.getState(): RemoteSchema.PartyState
	return stateOf(PartyService.MAIN)
end

function PartyService.getPhase(): Party.Phase
	return party.phase
end

-- 主のパーティーのリーダーの Player。誰もいなければ nil
function PartyService.getLeader(): Player?
	return PartyService.leaderOf(PartyService.MAIN)
end

-- 主のパーティーのメンバーか。抜けた後は false
function PartyService.isMember(userId: number): boolean
	return Party.get(party, userId) ~= nil
end

-- 主のパーティーの出撃するメンバー（待機中でない人）の Player を入った順に返す
function PartyService.getActivePlayers(): { Player }
	return PartyService.activePlayersOf(PartyService.MAIN)
end

-- 出撃中に入ってロビーで待っているか
function PartyService.isWaiting(player: Player): boolean
	local scope = PartyService.scopeOf(player)
	local found = if scope then partyOf(scope) else nil
	local member = if found then Party.get(found, player.UserId) else nil
	return member ~= nil and member.waiting
end

-- 今の PartyState を送り直す。ほかのサービスが PartyState に載せる状態を変えたときに呼ぶ。
-- scope を渡すとその範囲の人へ、省くと全員へ送る。PartyState を送る口はここだけ
function PartyService.refresh(scope: number?)
	if not PartyService.isBoshu() and #daicho.kumi == 0 then
		-- 今までどおり、主のパーティーを全員へ
		if scope == nil or scope == PartyService.MAIN then
			partyStateRemote:FireAllClients(stateOf(PartyService.MAIN))
		end
		return
	end
	-- 人ごとに、その人のいる範囲の PartyState を送る。どの範囲にもいない人には空の PartyState を送る
	-- （クライアントは最後に届いた値を持ち続けるので、組を抜けた人にも送る）
	local states: { [number]: RemoteSchema.PartyState } = {}
	for _, player in Players:GetPlayers() do
		local mine = PartyService.scopeOf(player)
		if scope == nil or mine == scope then
			if mine == nil then
				partyStateRemote:FireClient(player, Party.toState(Party.new(), nil))
			else
				local state = states[mine] or stateOf(mine)
				states[mine] = state
				partyStateRemote:FireClient(player, state)
			end
		end
	end
end

-- 本人だけに、その人の今の PartyState を送る（募集のサーバーに入室した人）
local function sendTo(player: Player)
	local mine = PartyService.scopeOf(player)
	partyStateRemote:FireClient(player, if mine ~= nil then stateOf(mine) else Party.toState(Party.new(), nil))
end

local function broadcast()
	PartyService.refresh()
	changed:Fire()
end

-- フェーズを変えて全員に知らせる。ロビーに戻すと待機中の人が合流する
function PartyService.setPhase(phase: Party.Phase)
	Party.setPhase(party, phase)
	broadcast()
end

-- リーダーの決まりに使うプライベートサーバーの持ち主の UserId。持ち主がいなければ nil
local function privateServerOwnerId(): number?
	local userId = if ownerOverride ~= nil then ownerOverride else game.PrivateServerOwnerId
	return if userId ~= 0 then userId else nil
end

local function onPlayerAdded(player: Player)
	-- Studio では最初に入った人の切符で戦闘のサーバーかが決まる。募集を使うかはその後に読む
	SentoHantei.miru(player)
	if PartyService.isBoshu() then
		-- 募集のサーバーでは、組に入るまでどのパーティーにも入れない
		sendTo(player)
		return
	end
	if not Party.join(party, player.UserId, player.Name) then
		-- 切断の画面の文は Roblox が出すので、本人の言語でサーバーが組む（クライアントで組めない。#392）
		player:Kick(
			Moji.hiku(
				Moji.gengoOf(player.LocaleId, player:GetAttribute(Moji.ATTRIBUTE)),
				"Party.ServerFull",
				{ max = Config.Party.MaxMembers }
			)
		)
		return
	end
	broadcast()
end

local function onPlayerRemoving(player: Player)
	local kumi = PartyDaicho.nukeru(daicho, player.UserId)
	if Party.leave(party, player.UserId) or kumi then
		broadcast()
	end
end

-- 主のパーティーのリーダーにする人を決める（出撃の切符のリーダー。#190）。プライベートサーバーの持ち主の上書きと同じ決まりで、
-- その人がパーティーにいて待機中でなければリーダーになる。nil で上書きを外す
function PartyService.setLeaderOverride(userId: number?)
	ownerOverride = userId
	Party.setPrivateServerOwner(party, privateServerOwnerId())
	broadcast()
end

-- 組の一覧（作った順）。募集を使っていなければ空
function PartyService.kumiList(): { PartyDaicho.Kumi }
	return table.clone(daicho.kumi)
end

-- その人のいる組。どの組にもいなければ nil
function PartyService.kumiOf(player: Player): PartyDaicho.Kumi?
	return PartyDaicho.kumiOf(daicho, player.UserId)
end

-- 組を作って、作った人をリーダーとして入れる。作れたら組の番号、作れなければ理由を返す
function PartyService.tsukuruKumi(player: Player, jogen: number): (number?, string?)
	if not PartyService.isBoshu() then
		return nil, "BoshuMuko"
	end
	local kumi, riyu = PartyDaicho.tsukuru(daicho, player.UserId, player.Name, jogen)
	if not kumi then
		return nil, riyu
	end
	broadcast()
	return kumi.id, nil
end

-- 今ある組に入る。入れなければ理由を返す
function PartyService.sankaKumi(player: Player, kumiId: number): string?
	if not PartyService.isBoshu() then
		return "BoshuMuko"
	end
	local kumi, riyu = PartyDaicho.sanka(daicho, kumiId, player.UserId, player.Name)
	if not kumi then
		return riyu
	end
	broadcast()
	return nil
end

-- 組を抜ける。抜けたら true。本人には空の PartyState を、残った人には組の PartyState を送る
function PartyService.nukeruKumi(player: Player): boolean
	local kumi = PartyDaicho.nukeru(daicho, player.UserId)
	if not kumi then
		return false
	end
	broadcast()
	return true
end

-- リーダーが自分の組の人数の上限を変える。変えられなければ理由を返す
function PartyService.setKumiJogen(player: Player, jogen: number): PartyDaicho.Riyu?
	local kumi, riyu = PartyDaicho.setJogen(daicho, player.UserId, jogen)
	if not kumi then
		return riyu
	end
	broadcast()
	return nil
end

-- 設定人数がそろうまで出撃できない検査の旗を上書きする（窓口。nil で Config に戻す）。今ある組の設定人数は変えない
function PartyService.setSoroi(value: boolean?)
	soroiOverride = value
	PartyService.refresh()
end

-- Remotes.SetKumiJogen（出撃前の画面の人数の欄。#191）。断ったら、画面に出す理由だけを本人に返す
local function onSetKumiJogen(player: Player, jogen: unknown)
	if not RemoteSchema.validate.SetKumiJogen(jogen) then
		return
	end
	local riyu = PartyService.setKumiJogen(player, jogen :: number)
	local reject = if riyu then PartyDaicho.rejectOf(riyu) else nil
	if reject then
		rejectedRemote:FireClient(player, reject)
	end
end

-- 募集の旗を上書きする（窓口。nil で Config に戻す）。切り替わったら、いる人を移す。
-- 有効にしたら全員を主のパーティーから外し（組に入るまでどこにもいない）、無効にしたら組を解いて全員を主のパーティーへ入れる。
-- 主のパーティーがロビーのフェーズのときだけ切り替えられる。切り替えられなければ false
function PartyService.setBoshu(value: boolean?): boolean
	local mae = PartyService.isBoshu()
	if party.phase ~= "Lobby" then
		return false
	end
	boshuOverride = value
	local ato = PartyService.isBoshu()
	if mae == ato then
		return true
	end
	for _, player in Players:GetPlayers() do
		if ato then
			Party.leave(party, player.UserId)
		else
			PartyDaicho.nukeru(daicho, player.UserId)
			Party.join(party, player.UserId, player.Name)
		end
	end
	broadcast()
	return true
end

-- 窓口の引数を持ち主の UserId にする。いるプレイヤーの名前を先に探し、いなければ整数を UserId として読む
local function ownerIdOf(value: unknown): number
	if type(value) == "string" then
		local player = Players:FindFirstChild(value)
		if player and player:IsA("Player") then
			return player.UserId
		end
	end
	local userId = tonumber(value)
	if userId and userId == math.floor(userId) then
		return userId
	end
	-- いるプレイヤーの名前を添えてエラーにする
	return DebugCommand.findPlayer(value).UserId
end

-- 窓口の返す文に使う、持ち主の様子
local function describeOwner(): string
	local userId = party.privateServerOwnerId
	if not userId then
		return "なし"
	end
	local member = Party.get(party, userId)
	if not member then
		return `UserId {userId}（パーティーにいない）`
	end
	return `{member.name}（UserId {userId}{if member.waiting then "、待機中" else ""}）`
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpParty",
		"",
		"パーティーの状態を JSON で返す。privateServer に、リーダーの決まりに使うプライベートサーバーの持ち主（ownerId）、窓口で上書きしているか（override）、game.PrivateServerOwnerId を載せる",
		function()
			local dump: { [string]: any } = PartyService.getState() :: any
			dump.privateServer = {
				ownerId = party.privateServerOwnerId,
				override = ownerOverride ~= nil,
				privateServerOwnerId = game.PrivateServerOwnerId,
			}
			return HttpService:JSONEncode(dump)
		end
	)
	DebugCommand.register(
		"SetBoshu",
		"<on|off|kitei>",
		"募集（複数の組。#188）の旗を上書きする（kitei で既定に戻す。既定は本番が Config.Boshu.Yukou、Studio が YukouStudio）。有効にすると全員が主のパーティーから外れ、組に入るまでどこにもいない。無効にすると組を解いて全員が主のパーティーに入る。ロビーのフェーズだけ。戦闘のサーバーでは有効にならない",
		function(value)
			local hata: boolean? = nil
			if value == "on" then
				hata = true
			elseif value == "off" then
				hata = false
			elseif value ~= "kitei" then
				error(`on・off・kitei のどれかで指定する（{tostring(value)}）`, 0)
			end
			if not PartyService.setBoshu(hata) then
				error("ロビーのフェーズでないので切り替えない", 0)
			end
			return `募集は {if PartyService.isBoshu() then "有効" else "無効"}`
		end
	)
	DebugCommand.register(
		"SetNinzuSoroi",
		"<on|off|kitei>",
		"募集の組の出撃を、在籍の人数が設定人数（上限）とそろうまで断る検査（#185）の旗を上書きする（kitei で既定の Config.Boshu.SoroiYukou に戻す）。有効な間は、足りなければ NinzuFusoku で断り、募集エリアで作る組の設定人数の既定が Config.Boshu.SoroiKiteiJogen になる。今ある組の設定人数は変えない",
		function(value)
			local hata: boolean? = nil
			if value == "on" then
				hata = true
			elseif value == "off" then
				hata = false
			elseif value ~= "kitei" then
				error(`on・off・kitei のどれかで指定する（{tostring(value)}）`, 0)
			end
			PartyService.setSoroi(hata)
			return `設定人数がそろうまで出撃できない検査は {if PartyService.isSoroi()
				then "有効"
				else "無効"}`
		end
	)
	DebugCommand.register(
		"TsukuruKumi",
		"<プレイヤー名> [人数の上限]",
		"プレイヤーをリーダーにして組を作る（上限の既定は Config.Boshu.KiteiJogen。SetNinzuSoroi が有効な間は SoroiKiteiJogen）。募集が有効なサーバーだけ",
		function(name, jogen)
			local player = DebugCommand.findPlayer(name)
			local limit = if jogen ~= nil
				then DebugCommand.toNumber(jogen, "人数の上限")
				else Boshu.kiteiJogen(PartyService.isSoroi())
			local kumiId, riyu = PartyService.tsukuruKumi(player, limit)
			if not kumiId then
				return `{player.Name} の組を作れなかった（{tostring(riyu)}）`
			end
			return `{player.Name} が組 {kumiId} を作った（上限 {limit}）`
		end
	)
	DebugCommand.register(
		"SankaKumi",
		"<プレイヤー名> <組の番号>",
		"プレイヤーを今ある組に入れる（番号は DumpKumi の id）",
		function(name, kumiId)
			local player = DebugCommand.findPlayer(name)
			local riyu = PartyService.sankaKumi(player, DebugCommand.toNumber(kumiId, "組の番号"))
			if riyu then
				return `{player.Name} は組に入れなかった（{riyu}）`
			end
			return `{player.Name} が組 {tostring(kumiId)} に入った`
		end
	)
	DebugCommand.register(
		"NukeruKumi",
		"<プレイヤー名>",
		"プレイヤーを組から抜けさせる",
		function(name)
			local player = DebugCommand.findPlayer(name)
			if not PartyService.nukeruKumi(player) then
				return `{player.Name} はどの組にもいない`
			end
			return `{player.Name} が組を抜けた`
		end
	)
	DebugCommand.register(
		"SetKumiJogen",
		"<プレイヤー名> <人数の上限>",
		"リーダーの組の人数の上限を変える（1〜Config.Party.MaxMembers、今の人数より小さくはできない）",
		function(name, jogen)
			local player = DebugCommand.findPlayer(name)
			local riyu = PartyService.setKumiJogen(player, DebugCommand.toNumber(jogen, "人数の上限"))
			if riyu then
				return `{player.Name} の組の上限を変えられなかった（{riyu}）`
			end
			return `{player.Name} の組の上限を {tostring(jogen)} にした`
		end
	)
	DebugCommand.register(
		"DumpKumi",
		"",
		"募集の様子を JSON で返す。boshu は募集を使っているか、soroi は設定人数がそろうまで出撃できない検査が有効か、sento は戦闘のサーバーか、kumi は組ごとの番号 id・上限 jogen・その組の PartyState（state）、nashi はどの範囲にもいない人、main は主のパーティーの人数",
		function()
			local kumiDump = {}
			for _, kumi in daicho.kumi do
				table.insert(kumiDump, { id = kumi.id, jogen = kumi.jogen, state = stateOf(kumi.id) })
			end
			local nashi = {}
			for _, player in Players:GetPlayers() do
				if PartyService.scopeOf(player) == nil then
					table.insert(nashi, player.Name)
				end
			end
			return HttpService:JSONEncode({
				boshu = PartyService.isBoshu(),
				soroi = PartyService.isSoroi(),
				sento = SentoHantei.isSento(),
				kumi = kumiDump,
				nashi = nashi,
				main = #party.members,
			})
		end
	)
	DebugCommand.register(
		"SetPrivateServerOwner",
		"<プレイヤー名|UserId|なし>",
		"リーダーの決まりに使うプライベートサーバーの持ち主を上書きする。なし で上書きを外し、game.PrivateServerOwnerId に戻す（Studio では 0 なので持ち主なし。確認用）",
		function(value)
			ownerOverride = if value == "なし" then nil else ownerIdOf(value)
			Party.setPrivateServerOwner(party, privateServerOwnerId())
			broadcast()
			local leader = Party.leader(party)
			local leaderName = if leader then leader.name else "なし"
			if ownerOverride == nil then
				return `プライベートサーバーの持ち主の上書きを外した（持ち主 {describeOwner()}、リーダー {leaderName}）`
			end
			return `プライベートサーバーの持ち主を {describeOwner()} に上書きした（リーダー {leaderName}）`
		end
	)
	-- タイトル画面はクライアントだけで出すので、Player の Attribute を書き換えて本人のクライアントに出させる
	DebugCommand.register(
		"ShowTitle",
		"<プレイヤー名>",
		"本人の画面にタイトル画面をもう一度出す（入り直さずに確かめる用。出撃メンバーがステージに出ている間は出さない）",
		function(name)
			local player = DebugCommand.findPlayer(name)
			local member = Party.get(party, player.UserId)
			if not Title.canShow(party.phase, member ~= nil and not member.waiting) then
				error(
					`{player.Name} は出撃メンバーとしてステージに出ているので、タイトル画面を出さない`,
					0
				)
			end
			local count = (player:GetAttribute(Title.REQUEST_ATTRIBUTE) :: number? or 0) + 1
			player:SetAttribute(Title.REQUEST_ATTRIBUTE, count)
			return `{player.Name} の画面にタイトル画面を出した（{Title.REQUEST_ATTRIBUTE} を {count} にした）`
		end
	)
end

function PartyService.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	partyStateRemote = remotes:WaitForChild("PartyState") :: RemoteEvent
	rejectedRemote = remotes:WaitForChild("SelectionRejected") :: RemoteEvent
	-- SetKumiJogen は default.project.json に宣言してある。動いている rojo serve は宣言の追加を拾わないので（開き直すまで
	-- プレースに無い）、無ければここで作る。宣言が届いた後は何もしない
	local setKumiJogen = remotes:FindFirstChild("SetKumiJogen")
	if not setKumiJogen then
		setKumiJogen = Instance.new("RemoteEvent")
		setKumiJogen.Name = "SetKumiJogen"
		setKumiJogen.Parent = remotes
	end
	(setKumiJogen :: RemoteEvent).OnServerEvent:Connect(onSetKumiJogen)
	Party.setPrivateServerOwner(party, privateServerOwnerId())
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	registerDebugCommands()
end

return PartyService
