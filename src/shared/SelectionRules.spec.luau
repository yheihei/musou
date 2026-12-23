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
	-- ロビー以外の拒否は、リーダーかどうかより先に返す
	expect(SelectionRules.checkStage(at(MEMBER, { phase = "Battle" }), "Nowhere", {})).toBe("NotLobby")
end)

test(
	"選べる試験用ステージは、本番では並ばず、開放済みと送られても選べない",
	function()
		-- 起動の入口が Studio か本番かで決める欄。確かめる前に値を取り、Studio の側（既定）へ戻してから比べる
		local function kekka(isStudio: boolean)
			Stages.kimeruShikenEntry(isStudio)
			local narabu = false
			for _, stage in Stages.sentakuOf("Koga") do
				narabu = narabu or stage.id == "Koga1"
			end
			local kotowari = {
				stage = SelectionRules.checkStage(LEADER, "Koga1", { "Koga1" }) or "ok",
				shutsugeki = SelectionRules.checkShutsugeki(LEADER, "Koga1", { "Koga1" }, true) or "ok",
				nokosu = SelectionRules.keepsStage("Koga1", { "Koga1" }),
			}
			Stages.kimeruShikenEntry(true)
			return narabu, kotowari
		end
		local honbanNarabu, honban = kekka(false)
		expect(honbanNarabu).toBe(false)
		expect(honban).toEqual({ stage = "UnknownStage", shutsugeki = "UnknownStage", nokosu = false })
		local studioNarabu, studio = kekka(true)
		expect(studioNarabu).toBe(true)
		expect(studio).toEqual({ stage = "ok", shutsugeki = "ok", nokosu = true })
	end
)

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
	-- 甲賀編は甲賀だけ、伊賀編は伊賀だけ（#624）
	local koga1 = Stages.get("Koga1") :: Stages.Stage
	expect(SelectionRules.checkCharacter(MEMBER, "Jin", koga1, {})).toBe("OtherClan")
	expect(SelectionRules.checkCharacter(MEMBER, "Nemu", koga1, {})).toBe(nil)
	expect(SelectionRules.checkCharacter(MEMBER, "Oto", IGA1, {})).toBe("OtherClan")
end)

test(
	"味方の隊を率いる将と同じ人物は選べ、敵の将・首領と同じ人物は選べない",
	function()
		-- 操作の於兎（Oto）は、将の於兎（KariOtoKo は味方の隊、KariOto は敵の隊を率いる）と同じ人物
		local mikata = Stages.get("Koga1") :: Stages.Stage
		expect(SelectionRules.checkCharacter(MEMBER, "Oto", mikata, {})).toBe(nil)
		local teki = table.clone(Stages.get("Iga3") :: Stages.Stage)
		teki.clan = "Koga"
		expect(SelectionRules.checkCharacter(MEMBER, "Oto", teki, {})).toBe("NpcInStage")
		local shuryo = table.clone(mikata)
		shuryo.shuryo = { mikatagun = "KariOtoKo", tekigun = nil }
		expect(SelectionRules.checkCharacter(MEMBER, "Oto", shuryo, {})).toBe("Shuryo")
	end
)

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
