--!strict
-- 出撃前の選択（ストーリー・ステージ・キャラクター・秘計）の状態と、その書き換え（#188）。
-- 選択は組（パーティー）ごとに1つ持つ。受け付けるかどうかは SelectionRules が決め、ここは決まった後の書き換えと、
-- 選べなくなった選択を外す決まりだけを持つ。Roblox の API は使わない。持つのは src/server/Services/SelectionService

local Characters = require("./Characters")
local SelectionRules = require("./SelectionRules")
local Stages = require("./Stages")

export type Sentaku = {
	-- リーダーが選んでいるストーリー
	story: Characters.ClanId?,
	-- リーダーが選んでいるステージ。選んでいるときは、ストーリーもこのステージのクランにしている
	stage: string?,
	-- メンバーの UserId から引く、選んだキャラクター
	characters: { [number]: string },
	-- メンバーの UserId から引く、選んだ順の秘計
	hikei: { [number]: { string } },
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
	local mine = sentaku.hikei[userId] or {}
	if table.concat(next, ",") == table.concat(mine, ",") then
		return false
	end
	sentaku.hikei[userId] = if #next > 0 then table.clone(next) else nil
	return true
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

-- ステージ・キャラクター・秘計の選択を外す。続けて同じストーリーを遊べるよう、ストーリーは残す
function Sentaku.clear(sentaku: Sentaku)
	sentaku.stage = nil
	table.clear(sentaku.characters)
	table.clear(sentaku.hikei)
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
