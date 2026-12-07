--!strict
-- 選択・出撃・特技の習得を拒否した理由（RemoteSchema.RejectReason）の、画面に出す文。Roblox の API は使わない。

local Hikei = require("./Hikei")
local Moji = require("./Moji")
local RemoteSchema = require("./RemoteSchema")

local RejectMessage = {}

-- 理由 → 文字の表のキー（Reject.<理由>。文は MojiHyoSelection）
local keys: { [RemoteSchema.RejectReason]: string } = {
	NotLobby = "Reject.NotLobby",
	NotLeader = "Reject.NotLeader",
	Waiting = "Reject.Waiting",
	UnknownStory = "Reject.UnknownStory",
	StoryNotReady = "Reject.StoryNotReady",
	StoryLocked = "Reject.StoryLocked",
	UnknownStage = "Reject.UnknownStage",
	StageLocked = "Reject.StageLocked",
	StageNotReady = "Reject.StageNotReady",
	StageNotSelected = "Reject.StageNotSelected",
	UnknownCharacter = "Reject.UnknownCharacter",
	NotPlayable = "Reject.NotPlayable",
	OtherClan = "Reject.OtherClan",
	NpcInStage = "Reject.NpcInStage",
	Shuryo = "Reject.Shuryo",
	CharacterTaken = "Reject.CharacterTaken",
	UnknownHikei = "Reject.UnknownHikei",
	HikeiDuplicate = "Reject.HikeiDuplicate",
	HikeiTaken = "Reject.HikeiTaken",
	HikeiLimit = "Reject.HikeiLimit",
	HikeiNotLoaded = "Reject.HikeiNotLoaded",
	HikeiNotLearned = "Reject.HikeiNotLearned",
	MembersNotReady = "Reject.MembersNotReady",
	KukakuMissing = "Reject.KukakuMissing",
	TokugiNotLoaded = "Reject.TokugiNotLoaded",
	TokugiYomenai = "Reject.TokugiYomenai",
	UnknownTokugi = "Reject.UnknownTokugi",
	TokugiLearned = "Reject.TokugiLearned",
	TokugiZentei = "Reject.TokugiZentei",
	MakimonoShort = "Reject.MakimonoShort",
	IdoShippai = "Reject.IdoShippai",
	NinzuChoka = "Reject.NinzuChoka",
	NinzuFusoku = "Reject.NinzuFusoku",
	TochakuChushi = "Reject.TochakuChushi",
	TochakuMachi = "Reject.TochakuMachi",
	KikanFuka = "Reject.KikanFuka",
}

-- 文の差込（秘計の持ち込みの上限）
local VARS: Moji.Vars = { max = Hikei.MOCHIKOMI_MAX }

-- 拒否の理由の文（今の言語）。表に無い理由はそのまま返す
function RejectMessage.of(reason: string): string
	local key = keys[reason :: RemoteSchema.RejectReason]
	return if key then Moji.get(key, VARS) else reason
end

-- 理由 → 文（読むたびに今の言語で引く。`for reason, bun in RejectMessage.messages do` で回せる）
local messages: { [RemoteSchema.RejectReason]: string } = setmetatable({}, {
	__index = function(_, reason: any): string?
		return if keys[reason] then RejectMessage.of(reason) else nil
	end,
	__iter = function()
		local reason: any = nil
		return function(): (any, string?)
			reason = next(keys, reason)
			if reason == nil then
				return nil, nil
			end
			return reason, RejectMessage.of(reason)
		end
	end,
}) :: any

RejectMessage.messages = messages

return RejectMessage
