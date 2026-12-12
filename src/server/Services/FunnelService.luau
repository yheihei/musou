--!strict
-- 最初の数分とステージの進みを、Roblox のファネル（AnalyticsService。#441）に記録する。送るのはこのファイルの okuru だけで、
-- ほかのサービスの出来事（入室・タイトルと出撃の準備の知らせ・出撃・撃破の数・将の撃破・決着・退室）を受けて記録する
-- （ステージや画面ごとの道は作らない）。段の表と、送ってよいかの決まりは ReplicatedStorage.Shared.Funnel。
--
-- - オンボーディング（LogOnboardingFunnelStepEvent）は 1 人 1 回。同じ段を二度送らない（Funnel.susumu）。クリア済みの
--   ステージがある人には送らない（Funnel.kanryoOf。進行を読み終えてから決める）
-- - 入室は、同じ体験の中でサーバーを移って着いた人（ロビーと戦闘のサーバーの間。GetJoinData の SourceGameId がこの体験）には
--   送らない（戦闘のサーバーからロビーへ戻った人も含む）
-- - タイトルと出撃の準備は、クライアントの知らせ（Remotes.Onboarding。引数は Funnel.CLIENT_DAN）を、ロビーのフェーズの間だけ受ける
-- - 出撃は StageService.started、最初の撃破は Player の Gekihasu が 1 以上になった時（どの倒し方でも）、最初の敵将の撃破は
--   JoninService.defeated の倒した人（敵軍の上忍・首領）、クリアは StageService.ketchaku の勝ち
-- - ステージの進み（LogFunnelStepEvent）は、出撃ごとに 1 つのセッション（GUID）で、出撃した時に 1 段目、決着の時に残っている
--   人へ 2 段目（勝てば 3 段目も）。決着の前に抜けた人（離脱）は何も送らず、記録にだけ残す
-- - 公開サーバーでだけ届く（Studio とクライアントからは送れない）。呼び出しは pcall で包み、失敗は記録に残して続ける
--
-- 窓口
-- - DumpFunnel で、送った記録（段ごとの回数と、最後の 50 件）と、人ごとの今の様子（送った一番後ろの段・クリア済みか・
--   今の出撃のセッション）を JSON で返す。同じ段が 2 回呼ばれていれば kaisu が 2 になる。ResetFunnel で記録を消し、
--   その後はクリア済みのステージがある人にも送る（Studio のテストプレイだけ。保存済みの進行にクリアがあっても段を見られる）

local AnalyticsService = game:GetService("AnalyticsService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Funnel = require(ReplicatedStorage.Shared.Funnel)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local JoninService = require(script.Parent.JoninService)
local ProgressService = require(script.Parent.ProgressService)
local StageService = require(script.Parent.StageService)

local FunnelService = {}

-- 送った記録を残す件数（窓口の DumpFunnel 用）
local KIROKU_MAX = 50

-- 1 つの出撃（ステージの進みのセッション）
type Session = {
	id: string,
	stageId: string,
	okutta: { [number]: boolean },
	kecchaku: boolean,
}

-- 人ごとの様子。saigo は送ったオンボーディングの一番後ろの段（まだなら 0）、kanryo はクリア済みのステージがあるか
type Hito = {
	saigo: number,
	kanryo: boolean,
	-- 進行が分かる前に起きた段だけを保留。読み終えたら nil にして出撃中の初クリアを区別する。
	machi: { [Funnel.OnboardingDan]: boolean }?,
	session: Session?,
}

local hito: { [Player]: Hito } = {}
-- 送った記録（新しい順ではなく送った順）と、段ごとの回数（"Onboarding 3" や "Stage Iga1 2" をキーにする）
local kiroku: { { [string]: any } } = {}
local kaisu: { [string]: number } = {}
-- 決着の前に抜けた人の数（ステージごと。送らない）
local ridatsu: { [string]: number } = {}
-- 窓口 ResetFunnel の後は、クリア済みのステージがあっても送る（Studio の確認用。保存済みの進行にクリアがある人でも段を見られる）
local kanryoMushi = false

-- クリア済みのステージがあるか（進行を読み終えていなければ false）
local function kanryoOf(player: Player): boolean
	return not kanryoMushi and ProgressService.isLoaded(player) and Funnel.kanryoOf(ProgressService.getCleared(player))
end

local function hitoOf(player: Player): Hito
	local found = hito[player]
	if not found then
		found = { saigo = 0, kanryo = false, machi = {}, session = nil }
		hito[player] = found
	end
	return found
end

-- 送った記録を残す
local function nokosu(entry: { [string]: any })
	table.insert(kiroku, entry)
	if #kiroku > KIROKU_MAX then
		table.remove(kiroku, 1)
	end
	local key = entry.key :: string
	kaisu[key] = (kaisu[key] or 0) + 1
end

-- ファネルに送る 1 か所。kind は Onboarding か Stage
local function okuru(player: Player, kind: string, step: number, name: string, session: Session?)
	local ok, err
	if session then
		ok, err = pcall(function()
			AnalyticsService:LogFunnelStepEvent(player, Funnel.stageFunnelOf(session.stageId), session.id, step, name)
		end)
	else
		ok, err = pcall(function()
			AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name)
		end)
	end
	nokosu({
		key = if session then `{Funnel.stageFunnelOf(session.stageId)} {step}` else `{kind} {step}`,
		userId = player.UserId,
		kind = kind,
		step = step,
		name = name,
		funnel = if session then Funnel.stageFunnelOf(session.stageId) else nil,
		session = if session then session.id else nil,
		at = os.clock(),
		ok = ok,
		err = if ok then nil else tostring(err),
	})
end

-- 進行が分かっている人の段を一度だけ送る
local function sendStep(player: Player, h: Hito, dan: Funnel.OnboardingDan)
	-- 出撃していない間は、クリア済みのステージがあるかを読み直す。出撃の間は出撃の時に覚えた値を使う（決着の時には、この
	-- 出撃のクリアがもう進行に入っていて、最初のクリアを送れなくなるため）
	if not h.session and kanryoOf(player) then
		h.kanryo = true
	end
	if h.kanryo then
		return
	end
	local susumu, saigo = Funnel.susumu(h.saigo, dan)
	if not susumu then
		return
	end
	h.saigo = saigo
	local _, name = Funnel.onboardingOf(dan)
	okuru(player, "Onboarding", saigo, name :: string, nil)
end

-- 進行の読み込み失敗でも isReady は true になる。再読が済むまで新規とは決めない。
-- 通知と読み込みのどちらが先でも、実際に通った段だけを入室から順に記録する。
local function flush(player: Player)
	local h = hito[player]
	if not h or not h.machi or not player.Parent or not (kanryoMushi or ProgressService.isLoaded(player)) then
		return
	end
	local machi = h.machi
	h.machi = nil
	h.kanryo = kanryoOf(player)
	if h.kanryo then
		return
	end
	for _, step in Funnel.ONBOARDING do
		if machi[step.dan] then
			sendStep(player, h, step.dan)
		end
	end
end

local function onboarding(player: Player, dan: Funnel.OnboardingDan)
	if not player.Parent then
		return
	end
	local h = hitoOf(player)
	if h.machi then
		h.machi[dan] = true
		flush(player)
	else
		sendStep(player, h, dan)
	end
end

-- ステージの進みの段 dan を、今の出撃でまだ送っていなければ送る
local function stage(player: Player, session: Session, dan: Funnel.StageDan)
	if not Funnel.stageOkuruka(session.okutta, dan) then
		return
	end
	local step, name = Funnel.stageOf(dan)
	session.okutta[step :: number] = true
	okuru(player, "Stage", step :: number, name :: string, session)
end

-- 同じ体験の中でサーバーを移って着いた人か（入室の段を送らない）
local function utsuttaOf(player: Player): boolean
	local ok, data = pcall(function()
		return player:GetJoinData()
	end)
	return ok and type(data) == "table" and data.SourceGameId == game.GameId and game.GameId ~= 0
end

-- 入室。サーバーを移って着いた人は送らない
local function onPlayerAdded(player: Player)
	hitoOf(player)
	player:GetAttributeChangedSignal("Gekihasu"):Connect(function()
		local value = player:GetAttribute("Gekihasu")
		local h = hito[player]
		if h and h.session and type(value) == "number" and value >= 1 then
			onboarding(player, "Gekiha")
		end
	end)
	if utsuttaOf(player) then
		return
	end
	onboarding(player, "Nyushitsu")
end

-- 出撃。出撃した人ごとに新しいセッションを作り、1 段目を送る
local function onStarted(info: StageService.StartInfo)
	for _, member in info.members do
		if not member.Parent then
			continue
		end
		local h = hitoOf(member)
		h.session = nil
		h.kanryo = h.kanryo or kanryoOf(member)
		onboarding(member, "Shutsugeki")
		local session: Session = {
			id = HttpService:GenerateGUID(false),
			stageId = info.stageId,
			okutta = {},
			kecchaku = false,
		}
		h.session = session
		stage(member, session, "Shutsugeki")
	end
end

-- 決着。残っている人へ決着の段（勝てばクリアも）を送る
local function onKetchaku(_plan: any, result: RemoteSchema.StageResult)
	for player, h in hito do
		local session = h.session
		if not session or session.kecchaku or not player.Parent then
			continue
		end
		session.kecchaku = true
		for _, dan in Funnel.stageDanOf(result.victory) do
			stage(player, session, dan)
		end
		if result.victory then
			onboarding(player, "Clear")
		end
	end
end

-- 決着の前に抜けた人を、記録にだけ残す
local function onPlayerRemoving(player: Player)
	local h = hito[player]
	hito[player] = nil
	if h and h.session and not h.session.kecchaku then
		local stageId = h.session.stageId
		ridatsu[stageId] = (ridatsu[stageId] or 0) + 1
	end
end

-- 窓口の DumpFunnel の中身
local function dumpOf(): string
	local hitoList = {}
	for player, h in hito do
		table.insert(hitoList, {
			userId = player.UserId,
			name = player.Name,
			saigo = h.saigo,
			kanryo = h.kanryo,
			stage = if h.session then h.session.stageId else nil,
			session = if h.session then h.session.id else nil,
			kecchaku = if h.session then h.session.kecchaku else nil,
		})
	end
	return HttpService:JSONEncode({
		studio = RunService:IsStudio(),
		kaisu = kaisu,
		ridatsu = ridatsu,
		hito = hitoList,
		kiroku = kiroku,
	})
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpFunnel",
		"",
		"ファネルに送った記録（段ごとの回数 kaisu・最後の 50 件 kiroku・決着の前に抜けた数 ridatsu・人ごとの様子 hito）を JSON で返す（#441）",
		function()
			return dumpOf()
		end
	)
	DebugCommand.register(
		"ResetFunnel",
		"",
		"ファネルの記録と人ごとの送った段を消し、この後はクリア済みのステージがある人にも送る。いる人の入室の段を送り直す（Studio のテストプレイだけ。#441）",
		function()
			if not RunService:IsStudio() then
				return "Studio だけ"
			end
			table.clear(kiroku)
			table.clear(kaisu)
			table.clear(ridatsu)
			kanryoMushi = true
			for _, h in hito do
				h.saigo = 0
				h.kanryo = false
				h.machi = nil
			end
			-- いる人の入室の段を、もう一度送る（入った時はクリア済みで送らなかった人も、ここから最初の段を見られる）
			for _, player in Players:GetPlayers() do
				onboarding(player, "Nyushitsu")
			end
			return "ok"
		end
	)
end

function FunnelService.start()
	registerDebugCommands()
	ProgressService.changed:Connect(flush)
	-- Onboarding は default.project.json に宣言してある。動いている rojo serve は宣言の追加を拾わないので、無ければここで作る
	-- （BoshuService の TaishutsuKumi と同じ）
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotes:FindFirstChild("Onboarding")
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = "Onboarding"
		remote.Parent = remotes
	end
	(remote :: RemoteEvent).OnServerEvent:Connect(function(player: Player, dan: unknown)
		if not RemoteSchema.validate.Onboarding(dan) or StageService.getPhase() ~= "Lobby" then
			return
		end
		onboarding(player, dan :: Funnel.OnboardingDan)
	end)
	StageService.started:Connect(onStarted)
	-- ロビーへ戻ったら（リザルトの後・やり直し・全員が抜けた中止）、出撃のセッションを閉じる。次の出撃は新しいセッション
	StageService.phaseChanged:Connect(function(phase: string)
		if phase ~= "Lobby" then
			return
		end
		for _, h in hito do
			h.session = nil
		end
	end)
	StageService.ketchaku:Connect(onKetchaku)
	JoninService.defeated:Connect(function(id: string, killer: Player?)
		local jonin = JoninService.get(id)
		local h = if killer then hito[killer] else nil
		-- 倒したのが出撃中のプレイヤーで、倒れたのが敵軍の上忍か首領のときだけ
		if killer and h and h.session and jonin and jonin.gun == "Tekigun" then
			onboarding(killer, "ShoGekiha")
		end
	end)
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(onPlayerRemoving)
end

return FunnelService
