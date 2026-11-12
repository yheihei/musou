--!strict
-- 目標の指示（#184 の PM判断 2026-11-11。「アウンを撃破せよ！」「アトザを撃破せよ！」）を出撃メンバーへ送る。
-- 表と、送るかの判断（この出撃で1回だけ・対象がこの戦場にいる・対象が最終離脱していない・戦闘のフェーズの間）は
-- ReplicatedStorage.Shared.Mokuhyo。文字の表示・効果音・ミニマップの丸い強調はクライアント（SerifuController が順番待ちから
-- 取り出して MokuhyoKanri へ渡す）。
--
-- - 送るのは SenkyoSerifuService。開始の会話と出撃しているキャラクターの行を送り終えた後（Kaishi）と、途中で着く将の到着の
--   台詞を送った後（Tochaku）に dasu を呼ぶ。台詞と同じ Remotes.PlaySerifu で目標の ID を送るので、クライアントでは先に
--   送った台詞の後ろに並び、台詞を読み終えてから出る（新しい Remote は足さない）
-- - 戦況の台詞を窓口で止めている間も送る（目標の指示を台詞の行に結び付けない）
-- - 最終離脱した将は、workspace の Attribute（Mokuhyo.OWARI_ATTRIBUTE）に書く（taijo。SenkyoSerifuService が最終離脱の
--   確定で呼ぶ）。クライアントは、順番待ちで待っている古い指示を出さず、出している丸い強調を消す
-- - 出撃のたびに（StageService.started）、送った記録と Attribute を空にする
--
-- 窓口
-- - DumpMokuhyo で、出撃したステージの目標の表と送ったか、最終離脱の Attribute、送る・送らないを決めた記録を JSON で返す
-- - PlayMokuhyo で、1回だけの記録によらずに目標を出撃メンバーへ送り直す（表示・音・丸い強調の確認用）

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mokuhyo = require(ReplicatedStorage.Shared.Mokuhyo)
local Serifu = require(ReplicatedStorage.Shared.Serifu)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local JoninService = require(script.Parent.JoninService)
local SerifuService = require(script.Parent.SerifuService)
local StageService = require(script.Parent.StageService)
local TochakuService = require(script.Parent.TochakuService)

local MokuhyoService = {}

-- この出撃の記録
local state = Mokuhyo.new()
-- 送る・送らないを決めた記録（窓口用。出撃ごとに空にする。新しいものを残す）
local kiroku: { { at: number, id: string, kikkake: string, kekka: string } } = {}
local KIROKU_MAX = 20
local started = false

local function nokosu(id: string, kikkake: string, kekka: string)
	table.insert(kiroku, { at = os.clock(), id = id, kikkake = kikkake, kekka = kekka })
	while #kiroku > KIROKU_MAX do
		table.remove(kiroku, 1)
	end
end

-- 目標 entry を出撃メンバーへ送る
local function okuru(entry: Mokuhyo.Entry): boolean
	return SerifuService.play(entry.jonin, Mokuhyo.HYOJO :: any, entry.id, StageService.getMembers())
end

-- きっかけ kikkake の目標を送る（Tochaku は着いた将 jonin を対象にした目標だけ）。送った数を返す。
-- この出撃でもう送った目標・対象がこの戦場にいない目標・対象が最終離脱した目標は送らず、戦闘のフェーズの外でも送らない
function MokuhyoService.dasu(kikkake: Mokuhyo.Kikkake, jonin: string?): number
	local okutta = 0
	for _, entry in Mokuhyo.pick(Mokuhyo.entriesOf(StageService.getStage()), kikkake, jonin) do
		local ok, riyu = Mokuhyo.okuru(state, entry, {
			battle = StageService.getPhase() == "Battle",
			iru = JoninService.get(entry.jonin) ~= nil,
			taijo = TochakuService.taijoOf(),
		})
		if ok and okuru(entry) then
			okutta += 1
			nokosu(entry.id, kikkake, "Okutta")
		else
			nokosu(entry.id, kikkake, riyu or "OkurenaiKeikoku")
		end
	end
	return okutta
end

-- 将の最終離脱が確定した（TochakuService.taijo の後に呼ぶ）。最終離脱した将を Attribute に書く
function MokuhyoService.taijo()
	workspace:SetAttribute(Mokuhyo.OWARI_ATTRIBUTE, Mokuhyo.owariText(TochakuService.taijoOf()))
end

local function onStarted()
	state = Mokuhyo.new()
	table.clear(kiroku)
	workspace:SetAttribute(Mokuhyo.OWARI_ATTRIBUTE, nil)
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpMokuhyo",
		"",
		"目標の指示（#184。「アウンを撃破せよ！」など）の様子を JSON で返す。stage は出撃したステージ、entries は目標の表"
			.. "（id・対象 jonin・きっかけ kikkake・文 text・この出撃で送ったか okutta）、owari は最終離脱した将の Attribute、"
			.. "kiroku は送る・送らないを決めた記録（今から何秒前 byo・id・kikkake・結果 kekka。Okutta は送った、Sumi は送信済み、"
			.. "SentoGai は戦闘の外、Inai は対象がいない、Taijo は対象が最終離脱済み。出撃ごとに空にする）",
		function()
			local stageId = StageService.getStage()
			local entries = {}
			for _, entry in Mokuhyo.entriesOf(stageId) do
				table.insert(entries, {
					id = entry.id,
					jonin = entry.jonin,
					kikkake = entry.kikkake,
					text = Serifu.textOf(entry.id),
					okutta = state.okutta[entry.id] == true,
				})
			end
			local now = os.clock()
			local list = {}
			for _, record in kiroku do
				table.insert(list, {
					byo = math.round((now - record.at) * 10) / 10,
					id = record.id,
					kikkake = record.kikkake,
					kekka = record.kekka,
				})
			end
			return HttpService:JSONEncode({
				stage = stageId,
				phase = StageService.getPhase(),
				entries = entries,
				owari = workspace:GetAttribute(Mokuhyo.OWARI_ATTRIBUTE),
				kiroku = list,
			})
		end
	)
	DebugCommand.register(
		"PlayMokuhyo",
		"<目標 ID>",
		"目標の指示（MokuhyoAun・MokuhyoAtoza）を、1回だけの記録によらずに出撃メンバーへ送り直す（文字・音・ミニマップの"
			.. "丸い強調の確認用。台詞の順番待ちの後ろに並ぶ。対象が最終離脱していればクライアントは出さない）",
		function(id)
			for _, entry in Mokuhyo.entriesOf(StageService.getStage()) do
				if entry.id == id then
					if not okuru(entry) then
						return "目標を送れなかった（警告を見る）"
					end
					nokosu(entry.id, "Madoguchi", "Okutta")
					return `目標 {entry.id}（{Serifu.textOf(entry.id)}）を出撃メンバーへ送った`
				end
			end
			error(`出撃したステージの目標の表に {tostring(id)} は無い`, 0)
		end
	)
end

-- SenkyoSerifuService.start が呼ぶ
function MokuhyoService.start()
	if started then
		return
	end
	started = true
	StageService.started:Connect(onStarted)
	registerDebugCommands()
end

return MokuhyoService
