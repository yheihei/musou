--!strict
local Hikei = require("./Hikei")
local SelectionRules = require("./SelectionRules")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local LEADER: SelectionRules.Requester = { phase = "Lobby", isLeader = true, waiting = false }
local MEMBER: SelectionRules.Requester = { phase = "Lobby", isLeader = false, waiting = false }
-- 秘計を全種類覚えた人の覚えた秘計
local ALL_HIKEI = Hikei.selectable()

local function at(requester: SelectionRules.Requester, changes: { [string]: any }): SelectionRules.Requester
	local copy = table.clone(requester) :: any
	for key, value in changes do
		copy[key] = value
	end
	return copy
end

test(
	"ロビーのフェーズの待機中でない人だけを受け付ける（リーダーかは見ない）",
	function()
		expect(SelectionRules.checkRequester(MEMBER)).toBe(nil)
		expect(SelectionRules.checkRequester(LEADER)).toBe(nil)
		expect(SelectionRules.checkRequester(at(MEMBER, { phase = "Battle" }))).toBe("NotLobby")
		expect(SelectionRules.checkRequester(at(MEMBER, { waiting = true }))).toBe("Waiting")
	end
)

test("存在しないステージと、リーダーが開放していないステージは選べない", function()
	expect(SelectionRules.checkStage(LEADER, "Nowhere", { "Iga1", "Nowhere" })).toBe("UnknownStage")
	expect(SelectionRules.checkStage(LEADER, "Iga1", {})).toBe("StageLocked")
end)

test("ロビー以外の拒否はリーダーかどうかより先に返す", function()
	expect(SelectionRules.checkStage(at(MEMBER, { phase = "Battle" }), "Nowhere", {})).toBe("NotLobby")
end)

test("リーダーが開放したステージの無いストーリーは、未開放として選べない", function()
	expect(SelectionRules.checkStory(LEADER, "Iga", {})).toBe("StoryLocked")
	-- 試験用ステージは伊賀のストーリーに数えない
	expect(SelectionRules.checkStory(LEADER, "Iga", { "Test" })).toBe("StoryLocked")
end)

local IGA1 = Stages.get("Iga1") :: Stages.Stage

-- 甲賀のストーリーの架空のステージ。酉花が NPC として登場する
local KOGA_TEST: Stages.Stage = {
	id = "KogaTest",
	displayName = "甲賀の試し",
	clan = "Koga",
	order = 1,
	next = nil,
	tekigun = "Iga",
	shuryo = { mikatagun = nil, tekigun = nil },
	npcs = { "Torika" },
	kukaku = "KogaTest",
	eventScenes = {},
}

test("ステージを選ぶ前はキャラクターを選べない", function()
	expect(SelectionRules.checkCharacter(MEMBER, "Jin", nil, {})).toBe("StageNotSelected")
end)

test("他のメンバーが選んだキャラクターは選べない", function()
	expect(SelectionRules.checkCharacter(MEMBER, "Jin", IGA1, { "Jin" })).toBe("CharacterTaken")
	expect(SelectionRules.checkCharacter(MEMBER, "Torika", IGA1, { "Jin" })).toBe(nil)
end)

test("ストーリーのクランに属さないキャラクターと、ステージの NPC は選べない", function()
	expect(SelectionRules.checkCharacter(MEMBER, "Jin", KOGA_TEST, {})).toBe("OtherClan")
	expect(SelectionRules.checkCharacter(MEMBER, "Torika", KOGA_TEST, {})).toBe("NpcInStage")
	-- 選べるクランを書いたステージ（sosaClan）は、そのクランの操作キャラクターを選べる。NPC は選べないまま
	local yurusu = table.clone(KOGA_TEST)
	yurusu.sosaClan = { "Iga" }
	expect(SelectionRules.checkCharacter(MEMBER, "Jin", yurusu, {})).toBe(nil)
	expect(SelectionRules.checkCharacter(MEMBER, "Torika", yurusu, {})).toBe("NpcInStage")
end)

test("秘計は選んだ順に上限まで選べる", function()
	local reject, mine = SelectionRules.applyHikei(MEMBER, "Kishinka", true, {}, {}, ALL_HIKEI)
	expect(reject).toBe(nil)
	reject, mine = SelectionRules.applyHikei(MEMBER, "Fukuhei", true, mine, {}, ALL_HIKEI)
	reject, mine = SelectionRules.applyHikei(MEMBER, "Daikatsu", true, mine, {}, ALL_HIKEI)
	expect(reject).toBe(nil)
	expect(mine).toEqual({ "Kishinka", "Fukuhei", "Daikatsu" })
end)

test("上限を超える秘計は選べず、選んだ秘計はそのまま", function()
	local mine = { "Kishinka", "Fukuhei", "Daikatsu" }
	local reject, after = SelectionRules.applyHikei(MEMBER, "Rakuseki", true, mine, {}, ALL_HIKEI)
	expect(reject).toBe("HikeiLimit")
	expect(after).toEqual({ "Kishinka", "Fukuhei", "Daikatsu" })
end)

test("キャラクターを選んでいないメンバーがいると出撃できない", function()
	expect(SelectionRules.checkShutsugeki(LEADER, "Iga1", { "Iga1" }, false)).toBe("MembersNotReady")
end)
