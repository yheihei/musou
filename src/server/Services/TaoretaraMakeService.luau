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
-- - 欄 kikenWariai を書くと、段 hajime が済んだ後に、並べた将と自軍の首領の体力がその割合より下へ減った時に、「<名前>が
--   危ない！ 救援を」を出す（#675。TsuijuService.shiraseHinshi。いつ出すかは KikenShirase.luau）。代わりの上忍に代わった人と、
--   窮地で囲まれている間は出さない
--
-- 窓口
-- - DumpTaoretaraMake で、番に入ったか・見ている将・代わりの上忍・危ない知らせを見ている人・記録を JSON で返す

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local KikenShirase = require(ReplicatedStorage.Shared.KikenShirase)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local DankaiService = require(script.Parent.DankaiService)
local JoninService = require(script.Parent.JoninService)
local KyuchiService = require(script.Parent.KyuchiService)
local ShikiService = require(script.Parent.ShikiService)
local ShohaiService = require(script.Parent.ShohaiService)
local StageService = require(script.Parent.StageService)
local TsuijuService = require(script.Parent.TsuijuService)

local TaoretaraMakeService = {}

type Shutsugeki = {
	teigi: Dankai.TaoretaraMake,
	-- 段 hajime が済んだか
	hajimatta: boolean,
	-- 倒れたら負けの将と、士気だけ動く代わりの上忍（キャラクター ID → true）
	make: { [string]: boolean },
	kawari: { [string]: boolean },
	-- 危ない知らせを見ている人（並べた将と自軍の首領。欄 kikenWariai が無ければ空）
	kiken: { [string]: KikenShirase.Jotai },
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
	local kiken: { [string]: KikenShirase.Jotai } = {}
	if teigi.kikenWariai then
		for id in make do
			kiken[id] = KikenShirase.new()
		end
		local def = Stages.get(info.stageId)
		local shuryo = if def then def.shuryo.mikatagun else nil
		if shuryo then
			kiken[shuryo] = KikenShirase.new()
		end
	end
	current = { teigi = teigi, hajimatta = false, make = make, kawari = kawari, kiken = kiken, kiroku = {} }
end

local function onHealthChanged(id: string, before: number, after: number, max: number)
	local c = current
	local jotai = if c then c.kiken[id] else nil
	local wariai = if c then c.teigi.kikenWariai else nil
	if not c or not jotai or not wariai or not c.hajimatta or StageService.getPhase() ~= "Battle" then
		return
	end
	local matsu = KyuchiService.kakomiChuKa(id)
	if KikenShirase.susumeru(jotai, before, after, max, wariai, Config.Kyuchi.KikenKankaku, os.clock(), matsu) then
		table.insert(c.kiroku, `Kiken:{id}`)
		TsuijuService.shiraseHinshi(id)
	end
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

local function narabi(hyo: { [string]: any }): { string }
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
				kiken = narabi(c.kiken),
				kikenWariai = c.teigi.kikenWariai,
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
	JoninService.healthChanged:Connect(onHealthChanged)
end

return TaoretaraMakeService
