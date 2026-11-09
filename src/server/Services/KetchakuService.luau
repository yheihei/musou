--!strict
-- 決着の演出（#126 の PM判断 2026-11-05 21:24・21:27）。StageService.ketchaku を受けて、体をその場で止め、出撃メンバーへ表示の文と秒数を送り、
-- 敵軍の首領の締め台詞を 1 回出す。計画は ReplicatedStorage.Shared.Ketchaku、時間は StageService が進める（クライアントの音や表示を待たない）。
-- 戦闘の判定と AI の停止は、各サービスがフェーズ Ketchaku を見て行う。結果と報酬は StageService.finish が決着の時点で固定している。
--
-- 窓口
-- - DumpKetchaku で、最後の計画と今のフェーズと、残している首領の体（JoninKotaiService.nokoshiOf。#126）を JSON で返す

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Ketchaku = require(ReplicatedStorage.Shared.Ketchaku)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ActionService = require(script.Parent.ActionService)
local EnemyService = require(script.Parent.EnemyService)
local JoninKotaiService = require(script.Parent.JoninKotaiService)
local JoninService = require(script.Parent.JoninService)
local SerifuService = require(script.Parent.SerifuService)
local StageService = require(script.Parent.StageService)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)

local KetchakuService = {}

local remote: RemoteEvent
local lastPlan: Ketchaku.Plan? = nil
local lastMembers: { string } = {}

local function onKetchaku(plan: Ketchaku.Plan)
	lastPlan = plan
	EnemyService.tomeruAll()
	JoninKotaiService.tomeruAll()
	local members = StageService.getMembers()
	lastMembers = {}
	local enshutsu: RemoteSchema.KetchakuEnshutsu = {
		victory = plan.victory,
		title = plan.title,
		sub = plan.sub,
		serifuSeconds = plan.serifuSeconds,
		yoinSeconds = plan.yoinSeconds,
	}
	for _, member in members do
		table.insert(lastMembers, member.Name)
		ActionService.atenaoshi(member)
		remote:FireClient(member, enshutsu)
	end
	local speaker, hyojo, serifu = plan.speaker, plan.hyojo, plan.serifu
	-- まだ戦場に着いていない首領は締め台詞を言わない（#184）
	if speaker and hyojo and serifu and #members > 0 and not JoninService.isTochakuMachi(speaker) then
		-- クライアントがフェーズの変わり目に戦闘中の台詞を捨てた後に届くよう、少し遅らせる
		task.delay(Config.Ketchaku.SerifuDelay, function()
			if StageService.getPhase() == "Ketchaku" then
				SerifuService.play(speaker, hyojo, serifu, StageService.getMembers())
			end
		end)
	end
end

function KetchakuService.start()
	remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("KetchakuEnshutsu") :: RemoteEvent
	StageService.ketchaku:Connect(onKetchaku)
	-- 演出を抜けたら、止めていた歩きと跳びを戻す（EndScene の間はクライアントの凍結を上書きしない。#130）
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Result" or next == "Lobby" then
			for _, member in Players:GetPlayers() do
				ActionService.atenaoshi(member)
			end
		end
	end)
	DebugCommand.register(
		"DumpKetchaku",
		"",
		"決着の演出の最後の計画と今のフェーズと、倒れてからの寿命の後も残している首領の体 nokoshi を JSON で返す（#126）",
		function()
			return HttpService:JSONEncode({
				phase = StageService.getPhase(),
				plan = lastPlan,
				members = lastMembers,
				nokoshi = JoninKotaiService.nokoshiOf(),
			})
		end
	)
end

return KetchakuService
