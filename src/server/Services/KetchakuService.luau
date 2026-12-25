--!strict
-- 決着の演出（#126 の PM判断 2026-11-05 21:24・21:27）。StageService.ketchaku を受けて、体をその場で止め、出撃メンバーへ表示の文と秒数を送り、
-- 敵軍の首領の締め台詞を 1 回出す（ステージの締め台詞に続ける行 tsuzuki があれば、その後に 1 行ずつ。#237）。計画は ReplicatedStorage.Shared.Ketchaku、時間は StageService が進める（クライアントの音や表示を待たない）。
-- 戦闘の判定と AI の停止は、各サービスがフェーズ Ketchaku を見て行う。結果と報酬は StageService.finish が決着の時点で固定している。
-- 勝利の会話のある計画（plan.kaiwa。#184 の PM判断 2026-11-10 の 2）は、シーン ID・差し込みの条件・秒数を同じ KetchakuEnshutsu に載せ、
-- クライアントが勝敗の表示の前に会話窓で流す。全員がスキップしたら（StageService.kaiwaTobashi）、会話を飛ばした計画を tobashi 付きで送り直す。
-- 会話の無い締めの台詞も同じに飛ばせる（#635。飛ばしたら、まだ送っていない続きの行も送らない）。
-- 敵の首領の撃破の勝ちは、倒された首領と倒した人を添える（shuryoOf。最後の一撃を全員の画面で大きく見せる。#635 の PM判断 2026-12-25）。
--
-- 窓口
-- - DumpKetchaku で、最後の計画と今のフェーズと、残している首領の体（JoninKotaiService.nokoshiOf。#126）を JSON で返す。
--   junjo は計画の出来事の順（Ketchaku.junjoOf。at は決着からの秒）、keika は決着からの今の秒数、
--   tobashi は会話か締めの台詞を全員がスキップした時点の決着からの秒数（飛ばしていなければ無い）、kiroku はフェーズの移りの実測
--   （決着からの秒）、shuryo は最後の一撃を見せる首領（無ければ無い）

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local Ketchaku = require(ReplicatedStorage.Shared.Ketchaku)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local Stages = require(ReplicatedStorage.Shared.Stages)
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
-- 最後の決着の時刻（os.clock）と出来事の順、会話を飛ばした時点、フェーズの移りの実測（窓口の DumpKetchaku 用）
local lastAt: number? = nil
local lastJunjo: { Ketchaku.Dekigoto } = {}
local lastTobashi: number? = nil
local lastShuryo: RemoteSchema.KetchakuShuryo? = nil
local lastKiroku: { { at: number, phase: string } } = {}
-- 締め台詞と続ける行を送った結果（行ごとに、決着からの秒・台詞 ID・Okutta/Tobashita/Shippai/Yameta・飛ばした理由。#377）
local lastNarabi: { { at: number, id: string, kekka: string, riyu: string? } } = {}
-- 締め台詞の並びを送る番号。進めると、送りかけの並びの残りを送らない（次の決着・全員のスキップ）
local okuriBan = 0

-- 最後の一撃を大きく見せる敵の首領。敵の首領の撃破の勝ちでなければ nil。敵軍の首領を置かないステージは、勝ちを決めた（最後に
-- 倒された）敵将にする。名は台詞の話者と同じ、軍の表記の無い名前（名を隠している将は「？？？」のまま）
local function shuryoOf(plan: Ketchaku.Plan): RemoteSchema.KetchakuShuryo?
	if not Ketchaku.saigoNoIchigekiKa(plan.victory, plan.reason) then
		return nil
	end
	local stage = Stages.get(StageService.getStage())
	local shuryo = if stage then stage.shuryo.tekigun else nil
	local id = shuryo or JoninService.saigoTaoreta.Tekigun
	if not id then
		return nil
	end
	local todome = JoninService.todome[id]
	return {
		id = id,
		name = Characters.washaFugoOf(id, "Tekigun", shuryo ~= nil),
		by = if todome then todome.by else nil,
	}
end

local function enshutsuOf(plan: Ketchaku.Plan): RemoteSchema.KetchakuEnshutsu
	return {
		victory = plan.victory,
		title = plan.title,
		sub = plan.sub,
		serifuSeconds = plan.serifuSeconds,
		yoinSeconds = plan.yoinSeconds,
		kaiwa = plan.kaiwa,
		kaiwaJoken = plan.kaiwaJoken,
		kaiwaMae = plan.kaiwaMae,
		kaiwaSeconds = plan.kaiwaSeconds,
		reason = plan.reason,
		shime = if plan.serifu then true else nil,
	}
end

-- 会話か締めの台詞を見ている全員がスキップした。台詞をやめさせ、勝敗の表示を出させる
local function onKaiwaTobashi(plan: Ketchaku.Plan)
	okuriBan += 1
	lastTobashi = if lastAt then os.clock() - lastAt else nil
	local enshutsu = enshutsuOf(plan)
	enshutsu.tobashi = true
	for _, member in StageService.getMembers() do
		remote:FireClient(member, enshutsu)
	end
end

local function onKetchaku(plan: Ketchaku.Plan)
	lastPlan = plan
	lastAt = os.clock()
	lastJunjo = Ketchaku.junjoOf(plan)
	lastTobashi = nil
	lastKiroku = {}
	lastNarabi = {}
	lastShuryo = shuryoOf(plan)
	okuriBan += 1
	local ban = okuriBan
	EnemyService.tomeruAll()
	JoninKotaiService.tomeruAll()
	local members = StageService.getMembers()
	lastMembers = {}
	local enshutsu = enshutsuOf(plan)
	enshutsu.shuryo = lastShuryo
	for _, member in members do
		table.insert(lastMembers, member.Name)
		ActionService.atenaoshi(member)
		remote:FireClient(member, enshutsu)
	end
	-- 締め台詞（クライアントがフェーズの変わり目に戦闘中の台詞を捨てた後に届くよう、serifuDelay 秒遅らせる）と、その後に続ける
	-- 行（Ketchaku.luau の stageShime の tsuzuki。#237。前の行を読む秒数が過ぎるたびに 1 行ずつ）を、台詞の並びとして
	-- 共通の送り手（SerifuService.okuruNarabi。#369）に渡す。まだ戦場に着いていない話者の行は飛ばす（#184）。倒れた首領は
	-- 正気に戻って話すので、撃破中でも話させる（taoretemo）。勝敗の表示の時刻は計画（serifuSeconds）で決まっているので、
	-- 出せない行があっても進みは変わらない。並びは Ketchaku.narabiOf
	local narabi = Ketchaku.narabiOf(plan)
	if #members > 0 and #narabi > 0 then
		SerifuService.okuruNarabi(narabi, {
			tsuzukuKa = function()
				return StageService.getPhase() == "Ketchaku" and okuriBan == ban
			end,
			taoretemo = true,
			kekka = function(gyo, kekka, riyu)
				if lastPlan == plan and lastAt then
					table.insert(lastNarabi, { at = os.clock() - lastAt, id = gyo.id, kekka = kekka, riyu = riyu })
				end
			end,
		})
	end
end

function KetchakuService.start()
	remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("KetchakuEnshutsu") :: RemoteEvent
	StageService.ketchaku:Connect(onKetchaku)
	StageService.kaiwaTobashi:Connect(onKaiwaTobashi)
	-- 演出を抜けたら、止めていた歩きと跳びを戻す（EndScene の間はクライアントの凍結を上書きしない。#130）
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		-- 決着からリザルト（全員が抜けたらロビー）までの移りだけを記す
		local saigo = lastKiroku[#lastKiroku]
		if lastAt and next ~= "Ketchaku" and not (saigo and (saigo.phase == "Result" or saigo.phase == "Lobby")) then
			table.insert(lastKiroku, { at = os.clock() - lastAt, phase = next })
		end
		if next == "Result" or next == "Lobby" then
			for _, member in Players:GetPlayers() do
				ActionService.atenaoshi(member)
			end
		end
	end)
	-- 勝利の会話の間の戦闘 HUD と BGM の案を替えて比べる（#126 の PM判断 2026-11-10 10:58。workspace の Attribute。クライアントは
	-- HUDController と BgmController が読む。既定は Config.luau の Ketchaku 節の KaiwaHud・KaiwaBgm）
	DebugCommand.register(
		"SetKetchakuKaiwa",
		`[Hud {table.concat(Ketchaku.kaiwaHudNames, "|")}] / [Bgm {table.concat(Ketchaku.kaiwaBgmNames, "|")}]`,
		"勝利の会話の間の戦闘 HUD（Taihi は隠す、Mae は隠さない）か BGM（Sento は戦闘の曲を小さく、Scene はイベントシーンの曲、"
			.. "Muon は無音）の案を替える。省くと今の案を返す",
		function(shurui, name)
			if shurui ~= nil then
				if shurui ~= "Hud" and shurui ~= "Bgm" then
					error(`Hud か Bgm で指定する（{tostring(shurui)}）`, 0)
				end
				local names = if shurui == "Hud" then Ketchaku.kaiwaHudNames else Ketchaku.kaiwaBgmNames
				if not table.find(names, name) then
					error(`{shurui} は {table.concat(names, " か ")} で指定する（{tostring(name)}）`, 0)
				end
				local attribute = if shurui == "Hud" then Ketchaku.KAIWA_HUD_ATTRIBUTE else Ketchaku.KAIWA_BGM_ATTRIBUTE
				local kitei = if shurui == "Hud" then Config.Ketchaku.KaiwaHud else Config.Ketchaku.KaiwaBgm
				workspace:SetAttribute(attribute, if name == kitei then nil else name)
			end
			local hud = Ketchaku.kaiwaHudOf(workspace:GetAttribute(Ketchaku.KAIWA_HUD_ATTRIBUTE))
			local bgm = Ketchaku.kaiwaBgmOf(workspace:GetAttribute(Ketchaku.KAIWA_BGM_ATTRIBUTE))
			return `勝利の会話の間は Hud {hud}（既定 {Config.Ketchaku.KaiwaHud}）、Bgm {bgm}（既定 {Config.Ketchaku.KaiwaBgm}、`
				.. `Sento の音量は戦闘の {Config.Ketchaku.KaiwaBgmRate} 倍）。次の会話から（流している会話にもすぐ効く）`
		end
	)
	DebugCommand.register(
		"DumpKetchaku",
		"",
		"決着の演出の最後の計画と今のフェーズと、倒れてからの寿命の後も残している首領の体 nokoshi、締め台詞と続ける行を送った結果 narabi を JSON で返す（#126・#377）",
		function()
			return HttpService:JSONEncode({
				phase = StageService.getPhase(),
				plan = lastPlan,
				members = lastMembers,
				junjo = lastJunjo,
				shuryo = lastShuryo,
				keika = if lastAt then os.clock() - lastAt else nil,
				tobashi = lastTobashi,
				kiroku = lastKiroku,
				narabi = lastNarabi,
				nokoshi = JoninKotaiService.nokoshiOf(),
			})
		end
	)
end

return KetchakuService
