--!strict
-- 戦の途中で戦場へ着く将（#184。Stages.luau の tochaku）を着かせる。条件の計算は ReplicatedStorage.Shared.Tochaku。
-- 着くまで将は JoninService の外にいて、着いたら配置の本陣に出る。
--
-- - 敵軍の本陣の隣の拠点の制圧は KyotenService.seiatsu、最終離脱は SenkyoSerifuService.yosuChanged（GundanService の知らせ）から受ける
-- - 最終離脱した上忍は、この出撃の間は覚えておく。戦況の台詞（zaisen・taijo）と終了のイベントシーンの分岐に使い、次の出撃で消す
-- - 将が着いたら tochaku で知らせる（SenkyoSerifuService が到着の台詞を出す）。最終離脱で着くときは、離脱の台詞の後に着くよう次の順番へ送る
-- - 将が着いたら、その将の軍全体の士気を鼓舞する（ShikiService.tochakuKobu。#184 の PM判断追記 2026-11-10）。着くのは出撃ごとに
--   1回だけなので、鼓舞と知らせも1回。到着を起こした拠点の陥落（KyotenService が士気に知らせてから seiatsu を出す）と上忍の撃破
--   （次の順番へ送るので、撃破の知らせを全員が受けた後）の士気の上下は、鼓舞より先に済んでいる
--
-- 窓口
-- - TochakuJonin で、待っている将をすぐ着かせる
-- - DumpTochaku で、待っている将・着いた理由・隣の拠点・最終離脱した上忍を JSON で返す

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Gun = require(ReplicatedStorage.Shared.Gun)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local Stages = require(ReplicatedStorage.Shared.Stages)
local Tochaku = require(ReplicatedStorage.Shared.Tochaku)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local JoninService = require(script.Parent.JoninService)
local KyotenService = require(script.Parent.KyotenService)
local ShikiService = require(script.Parent.ShikiService)
local StageService = require(script.Parent.StageService)

local TochakuService = {}

local tochakuEvent = Instance.new("BindableEvent")
-- 将が戦場に着いた（キャラクター ID、理由）
TochakuService.tochaku = tochakuEvent.Event

local joken: Stages.Tochaku? = nil
local tonari: { [string]: boolean } = {}
local taijo: { [string]: boolean } = {}
local tsuitaRiyu: string? = nil

-- 将を着かせる。待っていなければ何もしない。着いたら true
local function tsukaseru(riyu: string): boolean
	local current = joken
	if not current or not JoninService.isTochakuMachi(current.jonin) then
		return false
	end
	if not JoninService.tochaku(current.jonin) then
		return false
	end
	tsuitaRiyu = riyu
	local jonin = JoninService.get(current.jonin)
	if jonin then
		ShikiService.tochakuKobu(jonin.gun, { x = jonin.position.x, z = jonin.position.z })
	end
	tochakuEvent:Fire(current.jonin, riyu)
	return true
end

-- 最終離脱した上忍のキャラクター ID（集合。この出撃の間）
function TochakuService.taijoOf(): { [string]: boolean }
	return taijo
end

-- 上忍 joninId の最終離脱が確定した（SenkyoSerifuService.yosuChanged から）
function TochakuService.taijo(joninId: string)
	taijo[joninId] = true
	local current = joken
	if StageService.getPhase() == "Battle" and current and Tochaku.taijoDeTsuku(current, joninId) then
		-- 離脱の本人の言葉とそれを受ける台詞の後に着く
		task.defer(tsukaseru, `{joninId} の最終離脱`)
	end
end

local function onSeiatsu(kyotenId: string, gun: Gun.Gun)
	local current = joken
	if StageService.getPhase() == "Battle" and current and Tochaku.seiatsuDeTsuku(current, tonari, kyotenId, gun) then
		tsukaseru(`{kyotenId} の陥落`)
	end
end

local function onStarted(info: StageService.StartInfo)
	table.clear(taijo)
	table.clear(tonari)
	tsuitaRiyu = nil
	local stage = Stages.get(info.stageId)
	local haichi = Haichi.get(info.stageId)
	joken = if stage then stage.tochaku else nil
	if joken and haichi then
		tonari = Tochaku.tonariOf(haichi)
	end
end

function TochakuService.start()
	StageService.started:Connect(onStarted)
	KyotenService.seiatsu:Connect(onSeiatsu)
	DebugCommand.register(
		"TochakuJonin",
		"",
		"途中で着く将（#184。伊賀1はアトザ）をすぐ戦場に着かせる。着いたときの台詞は戦況の台詞の条件で出る",
		function()
			if tsukaseru("窓口") then
				return `{(joken :: Stages.Tochaku).jonin} を着かせた`
			end
			return "待っている将はいない"
		end
	)
	DebugCommand.register(
		"DumpTochaku",
		"",
		"途中で着く将（#184）を JSON で返す。jonin は将、machi は待っているか、riyu は着いた理由、tonari は隣の拠点、taijo は最終離脱した上忍",
		function()
			local current = joken
			return HttpService:JSONEncode({
				jonin = if current then current.jonin else nil,
				machi = if current then JoninService.isTochakuMachi(current.jonin) else false,
				riyu = tsuitaRiyu,
				tonari = tonari,
				taijo = taijo,
			})
		end
	)
end

return TochakuService
