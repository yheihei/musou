--!strict
-- 再起できない敵将の最終撃破（討ち取り）で、撃破したプレイヤーのキャラクターに台詞「敵将、討ち取った！！」を言わせる（#138 の
-- PM判断 2026-10-23 20:10）。判断は ReplicatedStorage.Shared.Uchitori、秒数は Config.luau の Uchitori 節にある。
-- 右上の「{名前}を撃破！」は GundanService が Remotes.NotifyGundan（種類 Uchitori）で送り、撃破の歓声はクライアントが
-- 札を画面に出した時に HokokuOtoKanri.hyoji で鳴らす（#381）。
--
-- - GundanService が、上忍の撃破（JoninService.defeated）を帳簿に通すたびに gekiha で撃破の帰属（体力を 0 にした攻撃のプレイヤー。
--   撃破数に数える人と同じ。AI の撃破なら nil）を渡す。帳簿が実際の撃破に数えたときだけ覚え直す
-- - GundanService が、敵将の軍団の退場（再起できない最終の離脱）で撃破の知らせを送ったときに kakutei を呼ぶ。退場の前の最後の
--   撃破の帰属のプレイヤーが今も出撃メンバーなら、SerifuDelay 秒後（知らせに添える専用の音の後）に、そのプレイヤーが使っている
--   キャラクターの台詞（Serifu.luau の Uchitori）を出撃メンバー全員の画面の端に出す（SerifuService.play）。帰属が無い（AI の撃破）・
--   プレイヤーがもういない・SerifuMatome 秒の内にもう出した（同時の最終撃破）なら出さない。待つ間に戦闘のフェーズを出たら
--   出さない。待つ間に帰属の人が抜けても、確定の時に引いたキャラクターで出す（同じ撃破の Gekiha と差し込みを省いたので）
-- - 台詞は文字の表示だけ。指定の台詞の音声は Sounds.luau に登録が無く、まだ鳴らさない
-- - 撃破数・士気・勝敗は数えない（JoninService とほかのサービスが撃破ごとに1回数える）。首領は知らせないので決着を遅らせない
-- - 出撃するたびと戦闘のフェーズを出たときに、覚えた帰属と台詞の時刻を捨てる
-- - 窓口の DumpUchitori（覚えた帰属と最近の確定）と RemoveGundanButai（軍団の部隊を全部外す。最終撃破と、予備兵が戻って再起する
--   場面を作る確認用）

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Uchitori = require(ReplicatedStorage.Shared.Uchitori)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ButaiService = require(script.Parent.ButaiService)
local PlayerService = require(script.Parent.PlayerService)
local SerifuService = require(script.Parent.SerifuService)
local StageService = require(script.Parent.StageService)

local UchitoriService = {}

-- 台詞の表情と台詞 ID
local HYOJO: RemoteSchema.Hyojo = "Yorokobi"
local SERIFU_ID = "Uchitori"
-- 最近の確定を窓口に残す件数（新しいものを残す）
local KIROKU_MAX = 20

-- 覚えた帰属と台詞の時刻
local state: Uchitori.State<Player> = Uchitori.new()
-- 出撃するたびに増やす番号（待っている台詞を、出撃が替わったら出さない）
local shutsugeki = 0
-- 最近の確定（os.clock・軍団 ID・上忍の表示名・帰属のプレイヤー名・台詞の判断の結果）
local kiroku: { { at: number, gundan: string, name: string, by: string?, kekka: Uchitori.Kekka } } = {}

local function isMember(player: Player): boolean
	return player.Parent ~= nil and table.find(StageService.getMembers(), player) ~= nil
end

local function reset()
	state = Uchitori.new()
	shutsugeki += 1
end

-- 上忍の軍団 gundanId の上忍が撃破された（GundanService の onDefeated）。by は撃破の帰属（JoninService.defeated の2つ目の値）、
-- counted は帳簿が実際の撃破に数えたか
function UchitoriService.gekiha(gundanId: string, by: Player?, counted: boolean)
	Uchitori.gekiha(state, gundanId, by, counted)
end

-- 敵将の軍団 gundanId の最終撃破が確定し、撃破の知らせ（上忍の表示名 name）を送った（GundanService の notifyChanges）。
-- 帰属のプレイヤーがいれば、専用の音の後にそのキャラクターの台詞を出す。台詞の判断を返す（同じ撃破の戦況の台詞を省くかに使う。
-- Uchitori.habuku）。出すかは確定の時点で決め、話すキャラクターもそのとき引く。SerifuDelay 秒の間に帰属の人が抜けても出す
-- （省いた Gekiha と差し込みの代わりを無くさない）。待つ間に決着・ロビーへ移ったら出さない（戦闘の台詞はそこで捨てる）
function UchitoriService.kakutei(gundanId: string, name: string): Uchitori.Kekka
	local by = Uchitori.kakutei(state, gundanId)
	local iru = by ~= nil and isMember(by)
	local kekka = Uchitori.serifuOf(state, os.clock(), by ~= nil, iru)
	table.insert(
		kiroku,
		{ at = os.clock(), gundan = gundanId, name = name, by = if by then by.Name else nil, kekka = kekka }
	)
	while #kiroku > KIROKU_MAX do
		table.remove(kiroku, 1)
	end
	if kekka ~= "Dasu" or not by then
		return kekka
	end
	local characterId = PlayerService.getCharacterId(by)
	local token = shutsugeki
	task.delay(Config.Uchitori.SerifuDelay, function()
		if token ~= shutsugeki or StageService.getPhase() ~= "Battle" then
			return
		end
		SerifuService.play(characterId, HYOJO, SERIFU_ID, StageService.getMembers())
	end)
	return kekka
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpUchitori",
		"",
		"再起できない敵将の最終撃破（#138）の台詞の判断を JSON で返す。軍団ごとに覚えた撃破の帰属 kizoku（プレイヤー名。AI の撃破は"
			.. "載らない）と、最近の確定 kiroku（今から何秒前 mae・軍団 gundan・上忍の表示名 name・帰属 by・台詞の判断 kekka（Dasu 出した・"
			.. "Kizokunashi 帰属なし・Inai 帰属の人が出撃メンバーでない・Matome 前の台詞とまとめた））",
		function()
			local kizoku: { [string]: string } = {}
			for gundanId, player in state.kizoku do
				kizoku[gundanId] = player.Name
			end
			local now = os.clock()
			local list = {}
			for _, record in kiroku do
				table.insert(list, {
					mae = math.round((now - record.at) * 10) / 10,
					gundan = record.gundan,
					name = record.name,
					by = record.by,
					kekka = record.kekka,
				})
			end
			return HttpService:JSONEncode({ kizoku = kizoku, kiroku = list })
		end
	)
	DebugCommand.register(
		"RemoveGundanButai",
		"<軍団 ID> [Haiso|Henkyaku]",
		"軍団の部隊（ReplicatedStorage.Butai の Attribute Gundan がその軍団の部隊。上忍が率いる部隊と、上忍が倒れた後に残った部隊・"
			.. "合流する前の増援を含む）を全部外す。Haiso（既定）は残りを戦闘の損耗（敗走）にし、Henkyaku は同じ軍団の予備兵へ返す"
			.. "（伏兵の返却と同じ）。再起待ちの上忍の残った兵を尽きさせて退場させる・予備兵なしの上忍の予備兵を戻す確認用（#138）",
		function(id, mode)
			local kind = mode or "Haiso"
			if kind ~= "Haiso" and kind ~= "Henkyaku" then
				error(`外し方は Haiso か Henkyaku（{tostring(kind)}）`, 0)
			end
			local folder = ReplicatedStorage:FindFirstChild(ButaiService.FOLDER)
			local removed = {}
			for _, child in if folder then folder:GetChildren() else {} do
				if child:GetAttribute("Gundan") == id and ButaiService.remove(child.Name, kind) then
					table.insert(removed, child.Name)
				end
			end
			if #removed == 0 then
				return `軍団 {tostring(id)} の部隊が無い`
			end
			table.sort(removed)
			return `軍団 {id} の部隊 {table.concat(removed, "・")} を{if kind == "Henkyaku"
				then "返却で外した（残りは予備兵へ）"
				else "敗走で外した（残りは損耗）"}`
		end
	)
end

function UchitoriService.start()
	StageService.started:Connect(reset)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next ~= "Battle" then
			reset()
		end
	end)
	registerDebugCommands()
end

return UchitoriService
