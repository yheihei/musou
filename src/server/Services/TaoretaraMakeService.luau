--!strict
-- 倒れたら負けになる味方の将（#664。本人 2026-12-27「その間、誰が死んでもゲームオーバーに」）。段の表の欄 taoretaraMake
-- （Dankai.luau）を書いたステージだけで動く。ステージ ID では分けない
--
-- - 段 hajime が済んだ後に、並べた将の誰かが倒れたら、守る人物の敗北（GoeiShibo）を、倒れた人の名前と一緒に知らせる
-- - 段が済む前に倒れて退いている将では負けにしない。戻ってから倒れたら負け
-- - 首領は書かない（撃破はいつも負け。ShohaiService）。幻として消えた将（JoninService.isKieta）は倒れたに数えない
-- - 操作キャラクターに選ばれて代わりの上忍（KawariJonin）に代わった人は、負けに数えない。代わりの上忍が囲みの外で倒れたら、
--   欄 kawariShiki の士気の組だけ両軍の士気を動かす（名前の無い役の撃破は共通の決まりでは士気が動かない。#551）。囲みの中で
--   倒れた時は窮地（KyuchiService）が動かすので、ここでは動かさない
--
-- 窓口
-- - DumpTaoretaraMake で、番に入ったか・見ている将・代わりの上忍・記録を JSON で返す

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local DankaiService = require(script.Parent.DankaiService)
local JoninService = require(script.Parent.JoninService)
local KyuchiService = require(script.Parent.KyuchiService)
local ShikiService = require(script.Parent.ShikiService)
local ShohaiService = require(script.Parent.ShohaiService)
local StageService = require(script.Parent.StageService)

local TaoretaraMakeService = {}

type Shutsugeki = {
	teigi: Dankai.TaoretaraMake,
	-- 段 hajime が済んだか
	hajimatta: boolean,
	-- 倒れたら負けの将と、士気だけ動く代わりの上忍（キャラクター ID → true）
	make: { [string]: boolean },
	kawari: { [string]: boolean },
	kiroku: { string },
}

local current: Shutsugeki? = nil

local function onStarted(info: StageService.StartInfo)
	current = nil
	local stage = Dankai.get(info.stageId)
	local teigi = if stage then stage.taoretaraMake else nil
	if not teigi then
		return
	end
	-- 味方軍の部隊を率いる将（首領の部隊は jonin を持たない）
	local mikata: { [string]: boolean } = {}
	local haichi = Haichi.get(info.stageId)
	for _, butai in if haichi then haichi.butai else {} do
		if butai.gun == "Mikatagun" and butai.jonin then
			mikata[butai.jonin] = true
		end
	end
	local make: { [string]: boolean } = {}
	local kawari: { [string]: boolean } = {}
	for _, id in teigi.jonin do
		if not mikata[id] then
			warn(
				`[TaoretaraMake] {info.stageId} の {id} は味方軍の将でないので、倒れても負けにしない`
			)
			continue
		end
		local kawariId = info.kawari[id]
		if kawariId then
			kawari[kawariId] = true
		else
			make[id] = true
		end
	end
	current = { teigi = teigi, hajimatta = false, make = make, kawari = kawari, kiroku = {} }
end

local function onDefeated(id: string)
	local c = current
	if not c or not c.hajimatta or JoninService.isKieta(id) or StageService.getPhase() ~= "Battle" then
		return
	end
	if c.make[id] then
		table.insert(c.kiroku, `Make:{id}`)
		ShohaiService.hokoku("GoeiShibo", id)
		return
	end
	local shiki = if c.teigi.kawariShiki then Config.Kyuchi.Shiki[c.teigi.kawariShiki] else nil
	if not c.kawari[id] or not shiki or KyuchiService.kakomiChuKa(id) then
		return
	end
	local jonin = JoninService.get(id)
	local ichi = if jonin then { x = jonin.position.x, z = jonin.position.z } else nil
	ShikiService.sageru("Mikatagun", shiki.Utareta, "KawariUtareta", ichi)
	ShikiService.ageru("Tekigun", shiki.UtaretaTeki, "KawariUtareta", ichi)
	table.insert(c.kiroku, `Shiki:{id}`)
end

local function narabi(hyo: { [string]: boolean }): { string }
	local list = {}
	for id in hyo do
		table.insert(list, id)
	end
	table.sort(list)
	return list
end

function TaoretaraMakeService.start()
	DebugCommand.register(
		"DumpTaoretaraMake",
		"",
		"倒れたら負けになる味方の将（#664）の、番に入ったか・見ている将・代わりの上忍・記録を JSON で返す",
		function()
			local c = current
			if not c then
				return HttpService:JSONEncode({ ari = false })
			end
			return HttpService:JSONEncode({
				ari = true,
				hajime = c.teigi.hajime,
				hajimatta = c.hajimatta,
				make = narabi(c.make),
				kawari = narabi(c.kawari),
				kiroku = c.kiroku,
			})
		end
	)
	StageService.started:Connect(onStarted)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			current = nil
		end
	end)
	DankaiService.sunda:Connect(function(_stage: string, danId: string)
		local c = current
		if c and danId == c.teigi.hajime then
			c.hajimatta = true
		end
	end)
	JoninService.defeated:Connect(onDefeated)
end

return TaoretaraMakeService
