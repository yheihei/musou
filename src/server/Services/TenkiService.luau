--!strict
-- 天気（#404。晴れ・曇り・雨）をステージの状態として持つ。計算と決まりは ReplicatedStorage.Shared.Tenki、値は Config.luau の
-- Tenki 節。ステージ ID では分けない。
--
-- - 出撃の時に、ステージの定義の省ける欄 tenki（Stages.luau）の天気で始める（欄が無ければ晴れ。演出なしで始めからその天気）。
--   ロビーへ戻ると晴れに戻す
-- - 戦いの途中の切り替えは set（策の側が呼ぶ。#405 の雨乞い）。切り替わった時刻（サーバーの時刻）を覚え、全員の画面は
--   その時刻からの経過で同じに進む（空が暗くなる → 雷 → 降り出す）
-- - 今の天気・前の天気・切り替わった時刻を、workspace の Attribute（Tenki.ATTRIBUTE）に 1 つの文字列で書く（新しい Remote は
--   無い。途中参加の画面にも届く）。画面は TenkiController（雨の粒・雷・雨の音）と KeshikiController（空・霧・光）が読む
-- - ここは天気を持つだけで、天気を読む仕組み（飛び道具など）を知らない。読む側が ameKa・get・changed を使う
--   （TobidoguService は ameKa を読んで、雨の間は撃たない）
-- - 窓口: SetTenki・DumpTenki

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Stages = require(ReplicatedStorage.Shared.Stages)
local Tenki = require(ReplicatedStorage.Shared.Tenki)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local StageService = require(script.Parent.StageService)

local TenkiService = {}

local jotai: Tenki.Jotai = Tenki.newJotai()

local changedEvent = Instance.new("BindableEvent")
-- 天気が変わった時に、今の天気と前の天気（Tenki.Tenki）で発火する（出撃とロビーへ戻る時の置き直しでは発火しない）
TenkiService.changed = changedEvent.Event

local function publish()
	workspace:SetAttribute(Tenki.ATTRIBUTE, Tenki.textOf(jotai))
end

-- 今の天気
function TenkiService.get(): Tenki.Tenki
	return jotai.tenki
end

-- 今の状態（写し）
function TenkiService.jotai(): Tenki.Jotai
	return table.clone(jotai)
end

-- 雨が降っているか（雨へ切り替わってから、降り出すまでの間はまだ false。Tenki.futteiruKa）
function TenkiService.ameKa(): boolean
	return Tenki.futteiruKa(jotai, workspace:GetServerTimeNow())
end

-- 天気を tenki に切り替える。sugu が true なら、切り替わりの演出なしで始めからその天気にする。同じ天気なら何もせず false
function TenkiService.set(tenki: Tenki.Tenki, sugu: boolean?): boolean
	local mae = jotai.tenki
	if mae == tenki then
		return false
	end
	jotai = if sugu then Tenki.newJotai(tenki) else Tenki.kaeru(jotai, tenki, workspace:GetServerTimeNow())
	publish()
	changedEvent:Fire(tenki, mae)
	return true
end

-- 始めからその天気に置き直す（出撃・ロビーへ戻る時）
local function okinaosu(tenki: Tenki.Tenki)
	jotai = Tenki.newJotai(tenki)
	publish()
end

local function registerDebugCommands()
	DebugCommand.register(
		"SetTenki",
		"<hare|kumori|ame> [sugu]",
		"天気を切り替える（#404。晴れ・曇り・雨）。全員の画面で同じ時に、空が切り替わり、雨なら雷の後に降り出す。"
			.. "2 つ目に sugu を渡すと、切り替わりの演出なしで始めからその天気にする。決めた天気を Tenki:<天気> で返す。"
			.. "天気の名前でなければ BadTenki",
		function(value: unknown, sugu: unknown)
			local tenki = Tenki.parse(value)
			if not tenki then
				return "BadTenki"
			end
			TenkiService.set(tenki, sugu == "sugu" or sugu == true)
			return `Tenki:{jotai.tenki}`
		end
	)
	DebugCommand.register(
		"DumpTenki",
		"",
		"天気の状態を JSON で返す（#404）。tenki は今の天気、mae は前の天気、keika は切り替わってからの秒（始めからの天気は -1）、"
			.. "ame は雨が降っているか（飛び道具が撃てないか）、hajime は出撃しているステージの始めの天気",
		function()
			local now = workspace:GetServerTimeNow()
			local keika = Tenki.keikaOf(jotai, now)
			local stageId = StageService.getStage()
			return HttpService:JSONEncode({
				tenki = jotai.tenki,
				mae = jotai.mae,
				keika = if keika == math.huge then -1 else math.round(keika * 10) / 10,
				ame = Tenki.futteiruKa(jotai, now),
				hajime = Tenki.hajimeOf(Stages.tenkiOf(stageId)),
			})
		end
	)
end

function TenkiService.start()
	publish()
	StageService.started:Connect(function(info: StageService.StartInfo)
		okinaosu(Tenki.hajimeOf(Stages.tenkiOf(info.stageId)))
	end)
	StageService.phaseChanged:Connect(function(next: string)
		if next == "Lobby" then
			okinaosu("Hare")
		end
	end)
	registerDebugCommands()
end

return TenkiService
