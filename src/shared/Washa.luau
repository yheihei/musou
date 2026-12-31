--!strict
-- 台詞の話者を、ステージとイベントシーンの表から集める（#527）。顔と立ち絵の先読み（client の KaoSakiyomi）が使う。
-- Roblox の API は使わない

local Dankai = require("./Dankai")
local EventScenes = require("./EventScenes")
local SenkyoSerifu = require("./SenkyoSerifu")
local Stages = require("./Stages")

local Washa = {}

local function tasu(list: { string }, id: string?)
	if id and not table.find(list, id) then
		table.insert(list, id)
	end
end

-- シーン sceneId と、続けて流すシーン（tsugi）の話者の ID（初めて話す順）。話者の役者の名前は characters（役者の名前 → ID）で
-- 引き、無ければ名前のまま。誰が出るか決まっていないプレイヤーの役者は入れない
function Washa.ofScene(sceneId: string?, characters: { [string]: string }?): { string }
	local result: { string } = {}
	local mita: { [string]: boolean } = {}
	local id = sceneId
	while id and not mita[id] do
		mita[id] = true
		local scene = EventScenes.get(id)
		if not scene then
			break
		end
		for _, step in scene.steps or {} do
			local speaker = step.speaker
			if speaker then
				local hito = if characters then characters[speaker] else nil
				tasu(result, hito or (if EventScenes.playerIndexOf(speaker) then nil else speaker))
			end
		end
		id = scene.tsugi
	end
	return result
end

-- ステージ stageId で話しうる人物の ID。ステージのシーンの話者・戦況の台詞の話者・首領と NPC・付いてくる人物・
-- 段の効果の台詞の話者
function Washa.ofStage(stageId: string?): { string }
	local result: { string } = {}
	local stage = if stageId then Stages.get(stageId) else nil
	if not stage then
		return result
	end
	local scenes = stage.eventScenes
	for _, sceneId in { scenes.start or "", scenes.kachiKaiwa or "", scenes.victory or "", scenes.defeat or "" } do
		for _, id in Washa.ofScene(sceneId) do
			tasu(result, id)
		end
	end
	for _, entry in SenkyoSerifu.entriesOf(stage.id) do
		tasu(result, entry.speaker)
	end
	tasu(result, stage.shuryo.mikatagun)
	tasu(result, stage.shuryo.tekigun)
	for _, id in stage.npcs do
		tasu(result, id)
	end
	local dankai = Dankai.get(stage.id)
	for _, hito in if dankai then dankai.tsuiju or {} else {} do
		tasu(result, hito.id)
	end
	-- 段の効果 Serifu の話者（戦場にいない人物の声だけの行。#698）
	for _, dan in if dankai then dankai.dan else {} do
		for _, koka in dan.koka or {} do
			for _, gyo in koka.narabi or {} do
				tasu(result, gyo.speaker)
			end
		end
	end
	return result
end

-- ステージ stageId に出る将の ID（敵の首領と NPC）
function Washa.shoOf(stageId: string): { string }
	local result: { string } = {}
	local stage = Stages.get(stageId)
	if stage then
		tasu(result, stage.shuryo.tekigun)
		for _, id in stage.npcs do
			tasu(result, id)
		end
	end
	return result
end

return Washa
