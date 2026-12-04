--!strict
-- 倒せない強敵（#249 の PM判断 2026-12-04 09:25。伊賀3 の 4 段の「狐白でない者」）を戦場につなぐ。誰が強敵かは
-- ReplicatedStorage.Shared.Dankai の段の表の kyoteki、秒と士気は Config.luau の Kyoteki 節。ステージ ID では分けない
-- （表のあるステージだけ動く）。
--
-- - 出るのは今ある段の効果 Shutsugen（待つ部隊を出す）。段が済んだ知らせ（DankaiService.sunda）のたびに、表の強敵が戦場に
--   出ていれば、その時から数え始める（1 出撃 1 回）
-- - 出たら: 秒が尽きるまで無敵（JoninService.setMuteki。体力の帯が減らない）。味方軍の軍全体の士気を ShikiSage だけ下げる
--   （ShikiService.sageru）。足止めの部隊（表の ashidome）を、強敵の今の位置へ向かわせる（HoshinService.overridePosition。
--   OiKankaku ごとに見直す）。表の台詞（deru）を出撃メンバーへ 1 本送る
-- - 秒が尽きたら: 幻として消す（JoninService.kesu。撃破の札・歓声・撃破数は出ない）。率いていた兵は敗走で外す
--   （GundanService.haisoSaseru）。足止めの部隊を方針の判断へ戻す（HoshinService.release）。表の台詞（saru）を送る
-- - 見せ方は今ある部品だけ（名札・体力の帯・台詞）
--
-- 窓口
-- - DumpKyoteki で、強敵ごとの出たか・残り秒・体力・無敵か・去ったかと、記録を JSON で返す
-- - SusumeKyoteki で、出ている強敵の残り秒を 0 にする（次の見直しで去る）

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local DankaiService = require(script.Parent.DankaiService)
local GundanService = require(script.Parent.GundanService)
local HoshinService = require(script.Parent.HoshinService)
local JoninService = require(script.Parent.JoninService)
local SerifuService = require(script.Parent.SerifuService)
local ShikiService = require(script.Parent.ShikiService)
local StageService = require(script.Parent.StageService)

local KyotekiService = {}

type Kiroku = { at: number, dekigoto: string, id: string }
type Jotai = { teigi: Dankai.Kyoteki, deta: number?, made: number?, satta: boolean, butai: string? }

local stageId: string? = nil
local list: { Jotai } = {}
local kiroku: { Kiroku } = {}
local startAt = os.clock()

local function nokosu(dekigoto: string, id: string)
	table.insert(kiroku, { at = math.round((os.clock() - startAt) * 10) / 10, dekigoto = dekigoto, id = id })
end

local function clear()
	stageId = nil
	table.clear(list)
	table.clear(kiroku)
end

local function serifu(item: { speaker: string, hyojo: any, id: string }?)
	if item then
		local okutta = SerifuService.play(item.speaker, item.hyojo, item.id, StageService.getMembers())
		nokosu(if okutta then "Serifu" else "SerifuShippai", item.id)
	end
end

-- 表の強敵が戦場に出ていれば数え始める
local function mitsukeru()
	for _, jotai in list do
		if jotai.deta then
			continue
		end
		local jonin = JoninService.get(jotai.teigi.jonin)
		if not jonin or Jonin.isDefeated(jonin) or JoninService.isTochakuMachi(jotai.teigi.jonin) then
			continue
		end
		local byo = Config.Kyoteki.Byo
		jotai.deta = os.clock()
		jotai.made = os.clock() + byo
		jotai.butai = jonin.butai
		JoninService.setMuteki(jotai.teigi.jonin, os.clock() + byo + 10)
		local mae, ato = ShikiService.sageru("Mikatagun", Config.Kyoteki.ShikiSage, "Kyoteki")
		nokosu("Deta", jotai.teigi.jonin)
		nokosu("ShikiSageru", `Mikatagun:{tostring(mae)}>{tostring(ato)}`)
		serifu(jotai.teigi.deru)
		print(`[Kyoteki] {jotai.teigi.jonin} が現れた（{byo} 秒で去る）`)
	end
end

local function saru(jotai: Jotai)
	jotai.satta = true
	local id = jotai.teigi.jonin
	JoninService.setMuteki(id, nil)
	if JoninService.kesu(id) then
		nokosu("Satta", id)
	end
	if jotai.butai then
		local kazu = GundanService.haisoSaseru(jotai.butai)
		nokosu("Haiso", `{jotai.butai}:{kazu}`)
	end
	local ashidome = jotai.teigi.ashidome
	if ashidome then
		HoshinService.release(ashidome)
	end
	serifu(jotai.teigi.saru)
	print(`[Kyoteki] {id} が去った`)
end

local function susumeru()
	if not stageId or StageService.getPhase() ~= "Battle" then
		return
	end
	mitsukeru()
	for _, jotai in list do
		if not jotai.deta or jotai.satta then
			continue
		end
		if os.clock() >= (jotai.made :: number) then
			saru(jotai)
			continue
		end
		local jonin = JoninService.get(jotai.teigi.jonin)
		local ashidome = jotai.teigi.ashidome
		if jonin and ashidome then
			HoshinService.overridePosition(ashidome, jonin.position, Config.Kyoteki.OiKankaku + 1)
		end
	end
end

local function onStarted(info: StageService.StartInfo)
	clear()
	local teigi = Dankai.kyotekiOf(info.stageId)
	if #teigi == 0 then
		return
	end
	stageId = info.stageId
	startAt = os.clock()
	for _, item in teigi do
		table.insert(list, { teigi = item, deta = nil, made = nil, satta = false, butai = nil })
	end
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpKyoteki",
		"",
		"倒せない強敵（#249）ごとの、出たか deta・残り秒 nokori・体力 health・無敵か muteki・去ったか satta と、記録を JSON で返す",
		function()
			local result = {}
			for _, jotai in list do
				local jonin = JoninService.get(jotai.teigi.jonin)
				table.insert(result, {
					jonin = jotai.teigi.jonin,
					deta = jotai.deta ~= nil,
					nokori = if jotai.made and not jotai.satta
						then math.max(math.ceil(jotai.made - os.clock()), 0)
						else nil,
					health = if jonin then math.round(jonin.health) else nil,
					muteki = JoninService.isMuteki(jotai.teigi.jonin),
					satta = jotai.satta,
					ashidome = jotai.teigi.ashidome,
				})
			end
			return HttpService:JSONEncode({ stage = stageId, kyoteki = result, kiroku = kiroku })
		end
	)
	DebugCommand.register(
		"SusumeKyoteki",
		"",
		"出ている倒せない強敵（#249）の残り秒を 0 にする（次の見直しで去る）。0 にした数を返す",
		function()
			local kazu = 0
			for _, jotai in list do
				if jotai.deta and not jotai.satta then
					jotai.made = os.clock()
					kazu += 1
				end
			end
			return `{kazu}`
		end
	)
end

function KyotekiService.start()
	registerDebugCommands()
	StageService.started:Connect(onStarted)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			clear()
		end
	end)
	DankaiService.sunda:Connect(function()
		local ok, problem = pcall(mitsukeru)
		if not ok then
			warn(`[Kyoteki] 強敵を見つけるのに失敗した: {problem}`)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			local ok, problem = pcall(susumeru)
			if not ok then
				warn(`[Kyoteki] 強敵を進めるのに失敗した: {problem}`)
			end
		end
	end)
end

return KyotekiService
