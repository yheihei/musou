--!strict
-- プレイヤーごとの進行（開放済みとクリア済みのステージ）を DataStore に保存し、サーバーをまたいで引き継ぐ。
-- 計算は ReplicatedStorage.Shared.Progress が持つ。保存は共通の部品 PlayerStore が持つ（読み込みと保存のやり直し、
-- 本番はメモリへ落ちない、読み終える前のクリアも溜めて書く、書けるまで書き直す、Studio で DataStore が使えないときはメモリ）。
--
-- - 保存は UpdateAsync で、保存済みの記録にクリアを当てて書く。当てるのは和集合なので2回当てても変わらず、
--   読み込みに失敗したまま保存しても記録は消えない。保存データの形は M1 のまま（PlayerStore の履歴を持たない）
-- - クリアを記録したらすぐ保存し、退室時とサーバーの終了時（BindToClose）にも保存する
-- - 保存が全部失敗している間は、本人の Player の Attribute（Progress.MIHOZON_ATTRIBUTE）で本人の画面に伝える。全部書けたら消える
-- - 保存済みの進行を読めていない間のクリアは、新しく開放したかが分からないので未確認として返す（リザルトで「新しく」と言わない）

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Progress = require(ReplicatedStorage.Shared.Progress)
local Stages = require(ReplicatedStorage.Shared.Stages)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local PlayerStore = require(script.Parent.Parent.PlayerStore)

local ProgressService = {}

-- 変更はクリアしたステージ ID。保存先は Progress（Studio は ProgressStudio）
local store: PlayerStore.Store<Progress.Data, string> = PlayerStore.new({
	name = "Progress",
	new = function(): Progress.Data
		return Progress.new()
	end,
	normalize = function(raw: unknown): Progress.Data?
		return Progress.normalize(raw)
	end,
	apply = function(data: Progress.Data, stageId: string): Progress.Data
		local cleared = Progress.recordClear(data, stageId)
		return cleared
	end,
	idempotent = true,
})

-- 窓口 SetShinkoMikakunin が作る、保存済みの進行を読めていない様子（クリアの記録の返す未確認だけ）。読み込みと保存そのものには触らない
local kariMikakunin: { [Player]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local changed = Instance.new("BindableEvent")
-- プレイヤーの進行を読み終えたときと、読み終えた後に進行や保存の様子が変わったときに、プレイヤーで発火する
ProgressService.changed = changed.Event

-- 進行を読み終えたか（読み込めなかったときも true）
function ProgressService.isReady(player: Player): boolean
	return store.isReady(player)
end

-- 保存済みの進行を読めたか。一度でも保存できたら true。DataStore が使えない環境ではメモリから読むので true
function ProgressService.isLoaded(player: Player): boolean
	return store.isLoaded(player)
end

-- クリア済みのステージ ID（ID の順）。読み終える前は、読み終える前に記録したクリアだけ
function ProgressService.getCleared(player: Player): { string }
	return table.clone(store.get(player).cleared)
end

-- 開放済みのステージ ID（ID の順）。読み終える前は新規の進行に、読み終える前に記録したクリアを足したものとみなす
function ProgressService.getUnlocked(player: Player): { string }
	return table.clone(store.get(player).unlocked)
end

function ProgressService.isUnlocked(player: Player, stageId: string): boolean
	return table.find(ProgressService.getUnlocked(player), stageId) ~= nil
end

-- 参加者全員に stageId のクリアを記録してすぐ保存する。読み終える前でも溜めて、読んだ進行と合わせて書く。
-- プレイヤーごとに新しく開放したステージ ID を返す。入室していない人は入らない。
-- 2つ目は、保存済みの進行を読めていない（読み終える前か、読み込みに失敗してまだ書けていない）ので、1つ目が新規の進行と比べた分で、
-- 前から開放していたかが分からない人（リザルトで「新しく」と言わない。#150 の PM判断 2026-11-06 07:33）
function ProgressService.recordClear(
	players: { Player },
	stageId: string
): ({ [Player]: { string } }, { [Player]: boolean })
	local result: { [Player]: { string } } = {}
	local mikakunin: { [Player]: boolean } = {}
	for _, player in players do
		local before = store.get(player)
		-- 書く前に確かめる（メモリの保存先は change の中で書き終える）
		local unknown = not store.isLoaded(player) or kariMikakunin[player] == true
		local data, newly = Progress.recordClear(before, stageId)
		-- 定義表に無いステージと試験用ステージは記録も保存もしない
		if data == before or store.change(player, stageId) then
			result[player] = newly
			if unknown and data ~= before then
				mikakunin[player] = true
			end
		end
	end
	return result, mikakunin
end

local function registerDebugCommands()
	DebugCommand.register(
		"RecordClear",
		"<プレイヤー名> <ステージ ID>",
		"ステージのクリアを記録してすぐ保存する（勝利の処理と同じ関数。試験用ステージは勝利と同じく記録しない）",
		function(name, stageId)
			local player = DebugCommand.findPlayer(name)
			local stage = if type(stageId) == "string" then Stages.get(stageId) else nil
			if not stage then
				error(`ステージ ID {tostring(stageId)} は定義表に無い`, 0)
			end
			-- 試験用ステージは Progress.recordClear が開放もクリアも記録しない（保存もしない）ので、記録したと返さない
			if stage.shiken then
				return `{stageId} は試験用ステージなので、{player.Name} のクリアを記録しなかった（勝利の処理と同じく進行に数えない）`
			end
			local result, mikakunin = ProgressService.recordClear({ player }, stageId)
			local newly = result[player]
			if not newly then
				return `{player.Name} の進行の記録が無い（入室していない）`
			end
			local opened = if #newly > 0 then table.concat(newly, "、") else "なし"
			if mikakunin[player] then
				return `{player.Name} の {stageId} のクリアを記録した（開放: {opened}。保存済みの進行を読めていないので、新しく開放したかは未確認）`
			end
			return `{player.Name} の {stageId} のクリアを記録した（新しく開放: {opened}）`
		end
	)
	DebugCommand.register(
		"SetShinkoMikakunin",
		"<プレイヤー名> <on|off>",
		"保存済みの進行を読めていない様子を、クリアの記録（RecordClear と勝利のリザルトの開放したステージ）にだけ作る（テストプレイの間だけ）。読み込みと保存そのものには触らない",
		function(name, value)
			local player = DebugCommand.findPlayer(name)
			if value ~= "on" and value ~= "off" then
				error(`on か off で指定する（{tostring(value)}）`, 0)
			end
			kariMikakunin[player] = if value == "on" then true else nil
			return if value == "on"
				then `{player.Name} のクリアを、進行を読めていない間のクリアとして返す（保存はそのまま）`
				else `{player.Name} のクリアの未確認の様子を止めた`
		end
	)
	DebugCommand.register(
		"DumpProgress",
		"<プレイヤー名>",
		"プレイヤーの進行と保存先を JSON で返す",
		function(name)
			local player = DebugCommand.findPlayer(name)
			local info = store.describe(player)
			info.dirty = info.pending > 0
			info.data = store.get(player)
			return HttpService:JSONEncode(info)
		end
	)
	-- 使用保留（#190 の PM判断 2026-11-14 21:59）。前は Studio のテストプレイの間、既存の保存先の保存を失敗させた。
	-- 障害を作る口は PlayerStore から外してあり、ここは古い手順で呼ばれたときに理由を返すだけ（Studio でも本番でも同じ）
	DebugCommand.register(
		"SetHozonKoshou",
		"<off|Mae|Ato>",
		"使用保留。保存の障害は作らない（既存の保存先に故障を入れないため。docs/kiroku-koshou-shiken.md）。どの値でも理由を返すだけ",
		function(value)
			if value ~= "off" and value ~= "Mae" and value ~= "Ato" then
				error(`off か Mae か Ato で指定する（{tostring(value)}）`, 0)
			end
			if value == "off" then
				return "保存の障害は無い（SetHozonKoshou は使用保留。止めるものは無い）"
			end
			return `使用保留: 保存の障害 {value} は作らない（既存の保存先の本人の記録に効くため。隔離の計画は docs/kiroku-koshou-shiken.md）`
		end
	)
end

local function onStoreChanged(player: Player)
	player:SetAttribute(Progress.MIHOZON_ATTRIBUTE, if store.isUnsaved(player) then true else nil)
	-- 読み終える前は知らせない（受け手は読み終えた進行で選択を確かめ直す）
	if store.isReady(player) then
		changed:Fire(player)
	end
end

function ProgressService.start()
	registerDebugCommands()
	store.changed:Connect(onStoreChanged)
	store.start()
end

return ProgressService
