--!strict
-- 戦闘中の台詞を出す。話者のキャラクター ID・表情・台詞 ID・話者の名前を Remotes.PlaySerifu で送り、
-- クライアントが ReplicatedStorage.Shared.Serifu から文を引いて画面の端に出す。
-- 話者の名前は、話者が今の戦場の上忍か首領なら、上忍のデータの名前（名札・ミニマップの詳細と同じ「敵首領」「味方首領 ハヤテ」。
-- Serifu.speakerNameOf。#119 の PM判断 10/21 21:18）にする。キャラクター ID はそのまま送る（顔グラフィックを引くため）。
-- プレイヤーが使うキャラクターは上忍と首領の顔ぶれに入らないので、表示名のまま。台詞の文は変えない
-- 戦況に合わせて台詞を出す処理（SenkyoSerifuService）は、出撃メンバーにだけ送る（ロビーで待っている人には出さない）。
-- 窓口の PlaySerifu は全員に送る。
-- 戦況の台詞と討ち取りの台詞（UchitoriService）は戦闘のフェーズの間だけ送る。クライアント（SerifuController）は、戦闘の
-- フェーズを離れたら出している台詞と順番待ちを捨てる（#125 の PM判断 2026-10-29 朝）。窓口の PlaySerifu はフェーズを
-- 問わず送り、戦闘中に出したものは戦闘を離れたときに一緒に捨てられ、戦闘の外で出したものはそのまま出る

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local Serifu = require(ReplicatedStorage.Shared.Serifu)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local JoninService = require(script.Parent.JoninService)

local SerifuService = {}

local remote: RemoteEvent

-- 台詞を出す。players を渡すとその人たちにだけ、省くと全員に送る。表情か台詞 ID が正しくなければ警告を出して false
function SerifuService.play(
	characterId: string,
	hyojo: RemoteSchema.Hyojo,
	serifuId: string,
	players: { Player }?
): boolean
	if not RemoteSchema.isId(characterId) then
		warn(`SerifuService: 話者のキャラクター ID が正しくない（{tostring(characterId)}）`)
		return false
	end
	if not table.find(RemoteSchema.hyojo, hyojo) then
		warn(`SerifuService: 表情 {tostring(hyojo)} は無い`)
		return false
	end
	if not Serifu.textOf(serifuId) then
		warn(`SerifuService: 台詞 {tostring(serifuId)} は Serifu.luau の表に無い`)
		return false
	end
	local jonin = JoninService.get(characterId)
	local name = Serifu.speakerNameOf(characterId, if jonin then jonin.displayName else nil)
	if players then
		for _, player in players do
			remote:FireClient(player, characterId, hyojo, serifuId, name)
		end
	else
		remote:FireAllClients(characterId, hyojo, serifuId, name)
	end
	return true
end

local function registerDebugCommands()
	DebugCommand.register(
		"PlaySerifu",
		`<キャラクター ID> <{table.concat(RemoteSchema.hyojo, "|")}> <台詞 ID>`,
		"戦闘中の台詞を全員の画面の端に出す（台詞 ID は Serifu.luau の表の ID。ShikenTsujo・ShikenTanshuku・ShikenNagai など）",
		function(characterId, hyojo, serifuId)
			if not SerifuService.play(characterId, hyojo, serifuId) then
				return "台詞を出せなかった（警告を見る）"
			end
			local jonin = JoninService.get(characterId)
			local name = Serifu.speakerNameOf(characterId, if jonin then jonin.displayName else nil)
			return `{characterId}（{name}）の台詞 {serifuId} を全員に出した`
		end
	)
end

function SerifuService.start()
	remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PlaySerifu") :: RemoteEvent
	registerDebugCommands()
end

return SerifuService
