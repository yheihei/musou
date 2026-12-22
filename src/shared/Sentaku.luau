--!strict
-- 出撃前の選択（ストーリー・ステージ・キャラクター・秘計）の状態と、その書き換え（#188）。
-- 選択は組（パーティー）ごとに1つ持つ。受け付けるかどうかは SelectionRules が決め、ここは決まった後の書き換えと、
-- 選べなくなった選択を外す決まりだけを持つ。Roblox の API は使わない。持つのは src/server/Services/SelectionService

local Characters = require("./Characters")
local Hikei = require("./Hikei")
local SelectionRules = require("./SelectionRules")
local Stages = require("./Stages")

export type Sentaku = {
	-- リーダーが選んでいるストーリー
	story: Characters.ClanId?,
	-- リーダーが選んでいるステージ。選んでいるときは、ストーリーもこのステージのクランにしている
	stage: string?,
	-- メンバーの UserId から引く、選んだキャラクター
	characters: { [number]: string },
	-- メンバーの UserId から引く、選んだ順の秘計。まだ手を付けていない人の分は無い（出撃で配る枚を仮に見せる。tefudaOf）。
	-- 全部外した人は空の一覧
	hikei: { [number]: { string } },
}

-- 前回の選択の控え（#603）。戦の後と、組を抜けて入り直した時に戻す
export type Hikae = {
	-- リーダーだった時に選んでいたステージ
	stage: string?,
	chara: string?,
	hikei: { string },
}

local Sentaku = {}

function Sentaku.new(): Sentaku
	return { story = nil, stage = nil, characters = {}, hikei = {} }
end

-- 選んでいるステージ（選んでいなければストーリー）で選べなくなったキャラクターの選択を外す
function Sentaku.releaseInvalidCharacters(sentaku: Sentaku)
	local stage = if sentaku.stage then Stages.get(sentaku.stage) else nil
	for userId, characterId in sentaku.characters do
		if not SelectionRules.keepsCharacter(characterId, stage, sentaku.story) then
			sentaku.characters[userId] = nil
		end
	end
end

-- ストーリーを選ぶ。別のストーリーなら、ステージの選択と、そのストーリーで選べないキャラクターの選択を外す。変わったら true
function Sentaku.setStory(sentaku: Sentaku, clanId: Characters.ClanId): boolean
	if sentaku.story == clanId then
		return false
	end
	sentaku.story = clanId
	local stage = if sentaku.stage then Stages.get(sentaku.stage) else nil
	if stage and stage.clan ~= clanId then
		sentaku.stage = nil
	end
	Sentaku.releaseInvalidCharacters(sentaku)
	return true
end

-- ステージを選ぶ。ストーリーもステージのクランにする。変わったら true。stageId は存在するステージ
function Sentaku.setStage(sentaku: Sentaku, stageId: string): boolean
	local stage = Stages.get(stageId) :: Stages.Stage
	if sentaku.stage == stageId and sentaku.story == stage.clan then
		return false
	end
	sentaku.stage = stageId
	sentaku.story = stage.clan
	Sentaku.releaseInvalidCharacters(sentaku)
	return true
end

-- ほかのメンバーが選んでいるキャラクター
function Sentaku.takenCharacters(sentaku: Sentaku, userId: number): { string }
	local taken = {}
	for other, id in sentaku.characters do
		if other ~= userId then
			table.insert(taken, id)
		end
	end
	return taken
end

-- キャラクターを選ぶ。変わったら true
function Sentaku.setCharacter(sentaku: Sentaku, userId: number, characterId: string): boolean
	if sentaku.characters[userId] == characterId then
		return false
	end
	sentaku.characters[userId] = characterId
	return true
end

-- ほかのメンバーが選んでいる秘計
function Sentaku.takenHikei(sentaku: Sentaku, userId: number): { string }
	local taken = {}
	for other, ids in sentaku.hikei do
		if other ~= userId then
			table.move(ids, 1, #ids, #taken + 1, taken)
		end
	end
	return taken
end

-- 選んだ順の秘計（写し）
function Sentaku.hikeiOf(sentaku: Sentaku, userId: number): { string }
	return table.clone(sentaku.hikei[userId] or {})
end

-- 秘計の選択を next にする。変わったら true
function Sentaku.setHikei(sentaku: Sentaku, userId: number, next: { string }): boolean
	local mine = sentaku.hikei[userId]
	if mine and table.concat(next, ",") == table.concat(mine, ",") then
		return false
	end
	sentaku.hikei[userId] = table.clone(next)
	return true
end

-- 今のまま出撃した時の、メンバーごとの秘計と、まだ手を付けていない（仮の）人か。members は出撃する順の UserId、learned は同じ順の、
-- 配ってよい秘計。配り方は出撃の時（Hikei.assignMochikomi）と同じ。仮の枚は押さえず、ほかの人が選んだら配り直す。
-- 全部外した人は、選び直している途中なので空のまま返す
function Sentaku.tefudaOf(sentaku: Sentaku, members: { number }, learned: { { string } }): ({ { string } }, { boolean })
	local selections: { { string } } = {}
	for index, userId in members do
		selections[index] = sentaku.hikei[userId] or {}
	end
	local tefuda = Hikei.assignMochikomi(selections, learned)
	local kari: { boolean } = {}
	for index, userId in members do
		local mine = sentaku.hikei[userId]
		if mine then
			tefuda[index] = table.clone(mine)
		end
		kari[index] = mine == nil
	end
	return tefuda, kari
end

-- 覚えていない秘計の選択を外す。変わったら true
function Sentaku.keepLearned(sentaku: Sentaku, userId: number, learned: { string }): boolean
	local mine = sentaku.hikei[userId]
	if not mine then
		return false
	end
	local kept = {}
	for _, id in mine do
		if table.find(learned, id) then
			table.insert(kept, id)
		end
	end
	if #kept == #mine then
		return false
	end
	sentaku.hikei[userId] = if #kept > 0 then kept else nil
	return true
end

-- まだ何も選んでいない組に、最初から選んでおくステージ（#603）。出撃前の画面に出すストーリーの、選べるステージのいちばん先。
-- 試験用ステージは選ばない。選べるステージが無ければ nil
function Sentaku.hajimeStageOf(story: Characters.ClanId?, unlocked: { string }): string?
	local found: string? = nil
	for _, stage in Stages.storyOf(SelectionRules.shownStory(story, nil, unlocked)) do
		if SelectionRules.checkStageId(stage.id, unlocked) == nil then
			found = stage.id
		end
	end
	return found
end

-- 勝った後に選んでおくステージ（#603）。次のステージが選べて、まだクリアしていなければ次、ほかは同じステージ
function Sentaku.tsugiStageOf(stageId: string, cleared: { string }, unlocked: { string }): string
	local tsugi = Stages.nextOf(stageId)
	if tsugi and not table.find(cleared, tsugi.id) and SelectionRules.checkStageId(tsugi.id, unlocked) == nil then
		return tsugi.id
	end
	return stageId
end

-- リーダーが開放していないステージの選択と、開放したステージの無いストーリーの選択を外す
function Sentaku.releaseLocked(sentaku: Sentaku, unlocked: { string })
	if not SelectionRules.keepsStage(sentaku.stage, unlocked) then
		sentaku.stage = nil
	end
	if not SelectionRules.keepsStory(sentaku.story, unlocked) then
		sentaku.story = nil
	end
end

-- 抜けた人の選択を外す
function Sentaku.releaseLeft(sentaku: Sentaku, isMember: (userId: number) -> boolean)
	for _, selections in { sentaku.characters, sentaku.hikei } :: { { [number]: any } } do
		for userId in selections do
			if not isMember(userId) then
				selections[userId] = nil
			end
		end
	end
end

return Sentaku
