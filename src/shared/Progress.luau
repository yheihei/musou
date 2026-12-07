--!strict
-- プレイヤーごとの進行（開放済みとクリア済みのステージ）の計算。DataStore への保存は ProgressService が持つ。
-- Roblox の API は使わない。
--
-- - 新規のプレイヤーは、各ストーリーの最初のステージだけを開放している
-- - クリアすると、そのステージと次のステージを開放する
-- - 保存データは版番号を持つ。合成は開放済みとクリア済みの和集合にし、どちらの記録も失わない
--   （読み込みに失敗したまま保存しても、保存済みの記録と合わせて残す）
-- - 定義表に無いステージ ID も消さずに持つ（ステージを外した後に戻しても記録が残るように）
-- - 試験用ステージは開放もクリアも記録しない
-- - クリアを記録するのは、勝ったときに出撃して残っている人だけ（clearTargets）。抜けた人と待機中の人は入れない
-- - ステージの定義表は引数で差し替えられる（テスト用）。省くと Stages.definitions を使う

local Moji = require("./Moji")
local Stages = require("./Stages")

export type Data = {
	-- 保存データの版
	version: number,
	-- 開放済みのステージ ID（ID の順）
	unlocked: { string },
	-- クリア済みのステージ ID（ID の順）
	cleared: { string },
}

export type Catalog = { [string]: Stages.Stage }

-- 決着したときのパーティーのメンバー
export type Participant = {
	userId: number,
	-- 出撃したか（出撃中に入った待機中の人は false）
	sortied: boolean,
	-- 出撃した後に抜けたか
	left: boolean,
	-- 出撃中に入ってロビーで待っているか
	waiting: boolean,
}

local Progress = {}

-- 今の保存データの版
Progress.VERSION = 1

-- 進行の保存が全部失敗している間、本人の Player に付く Attribute（true）と、出撃前の画面に出す文。書けたら消える
Progress.MIHOZON_ATTRIBUTE = "ShinkoMihozon"
Progress.HOZON_SHIPPAI_TEXT = "クリアの記録を保存できていない"

-- 同じ文を今の言語で引く（画面に出す時に呼ぶ）
function Progress.hozonShippaiText(): string
	return Moji.get("Selection.Stage.HintUnsaved")
end

local function catalogOf(catalog: Catalog?): Catalog
	return catalog or Stages.definitions
end

-- 重なりを除いて ID の順に並べる
local function sorted(ids: { string }): { string }
	local seen: { [string]: boolean } = {}
	local result = {}
	for _, id in ids do
		if not seen[id] then
			seen[id] = true
			table.insert(result, id)
		end
	end
	table.sort(result)
	return result
end

local function union(a: { string }, b: { string }): { string }
	local all = table.clone(a)
	table.move(b, 1, #b, #all + 1, all)
	return sorted(all)
end

-- 各ストーリーの最初のステージの ID
function Progress.firstStages(catalog: Catalog?): { string }
	local ids = {}
	for id, stage in catalogOf(catalog) do
		if stage.order == 1 and not stage.shiken then
			table.insert(ids, id)
		end
	end
	return sorted(ids)
end

-- 新規のプレイヤーの進行
function Progress.new(catalog: Catalog?): Data
	return { version = Progress.VERSION, unlocked = Progress.firstStages(catalog), cleared = {} }
end

function Progress.isUnlocked(data: Data, stageId: string): boolean
	return table.find(data.unlocked, stageId) ~= nil
end

function Progress.isCleared(data: Data, stageId: string): boolean
	return table.find(data.cleared, stageId) ~= nil
end

-- 2つの進行を合わせる。開放済みとクリア済みは和集合、版は新しい方。引数は書き換えない
function Progress.merge(a: Data, b: Data): Data
	return {
		version = math.max(a.version, b.version),
		unlocked = union(a.unlocked, b.unlocked),
		cleared = union(a.cleared, b.cleared),
	}
end

-- stageId のクリアを記録した進行と、新しく開放したステージ ID を返す。
-- 定義表に無いステージと試験用ステージは記録しない。引数は書き換えない
function Progress.recordClear(data: Data, stageId: string, catalog: Catalog?): (Data, { string })
	local stages = catalogOf(catalog)
	local stage = stages[stageId]
	if not stage or stage.shiken then
		return data, {}
	end
	local opened = { stageId }
	if stage.next and stages[stage.next] then
		table.insert(opened, stage.next)
	end
	local newlyUnlocked = {}
	for _, id in opened do
		if not Progress.isUnlocked(data, id) then
			table.insert(newlyUnlocked, id)
		end
	end
	local next = Progress.merge(data, { version = Progress.VERSION, unlocked = opened, cleared = { stageId } })
	return next, sorted(newlyUnlocked)
end

local function stringsOf(value: unknown): { string }
	local result = {}
	if type(value) == "table" then
		for _, item in value :: { any } do
			if type(item) == "string" then
				table.insert(result, item)
			end
		end
	end
	return result
end

-- 決着したときに出撃して残っている人の UserId（participants の順）。抜けた人と待機中の人は入れない。
-- クリアの記録（clearTargets）と、巻物を渡す人（StageService）に使う
function Progress.remaining(participants: { Participant }): { number }
	local targets = {}
	for _, participant in participants do
		if participant.sortied and not participant.left and not participant.waiting then
			table.insert(targets, participant.userId)
		end
	end
	return targets
end

-- 勝ったときにクリアを記録する人の UserId（participants の順）。出撃して残っている人だけで、抜けた人と待機中の人は入れない。
-- 負けたときは誰にも記録しないので空
function Progress.clearTargets(participants: { Participant }, victory: boolean): { number }
	if not victory then
		return {}
	end
	return Progress.remaining(participants)
end

-- DataStore から読んだ値を進行にする。表でなければ nil を返す（新規として扱う）。
-- 欠けた項目は空にし、各ストーリーの最初のステージは必ず開放済みにする
-- クリア済みのステージの次も開放済みにする（次のステージを後から足したとき、前にクリアした人にも開く）
function Progress.normalize(raw: unknown, catalog: Catalog?): Data?
	if type(raw) ~= "table" then
		return nil
	end
	local source = raw :: { [string]: any }
	local version = if type(source.version) == "number" then source.version else Progress.VERSION
	local stored: Data = {
		version = version,
		unlocked = sorted(stringsOf(source.unlocked)),
		cleared = sorted(stringsOf(source.cleared)),
	}
	local hiraku = Progress.new(catalog)
	local stages = catalogOf(catalog)
	for _, id in stored.cleared do
		local stage = stages[id]
		if stage and not stage.shiken and stage.next and stages[stage.next] then
			table.insert(hiraku.unlocked, stage.next)
		end
	end
	return Progress.merge(stored, hiraku)
end

return Progress
