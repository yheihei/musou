--!strict
local Config = require("./Config")
local Party = require("./Party")
local PartyDaicho = require("./PartyDaicho")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function names(kumi: PartyDaicho.Kumi): { string }
	local result = {}
	for _, member in kumi.party.members do
		table.insert(result, member.name)
	end
	return result
end

local function leaderName(kumi: PartyDaicho.Kumi): string?
	local leader = PartyDaicho.leader(kumi)
	return if leader then leader.name else nil
end

local function ids(daicho: PartyDaicho.Daicho): { number }
	local result = {}
	for _, kumi in daicho.kumi do
		table.insert(result, kumi.id)
	end
	return result
end

test("断る理由のうち、本人の画面に出すものは拒否の理由になる", function()
	expect(PartyDaicho.rejectOf("LeaderDenai")).toBe("NotLeader")
	expect(PartyDaicho.rejectOf("NinzuChoka")).toBe("NinzuChoka")
	expect(PartyDaicho.rejectOf("ShozokuNashi")).toBe("Waiting")
	expect(PartyDaicho.rejectOf("Shutsugekichu")).toBe("NotLobby")
	expect(PartyDaicho.rejectOf("JogenFusei")).toBe(nil)
	expect(PartyDaicho.rejectOf("Manin")).toBe(nil)
end)

test("最初は組が無い", function()
	local daicho = PartyDaicho.new()
	expect(#daicho.kumi).toBe(0)
	expect(PartyDaicho.kumiOf(daicho, 1)).toBe(nil)
end)

test("組を作ると、作った人がリーダーで入っている", function()
	local daicho = PartyDaicho.new()
	local kumi, riyu = PartyDaicho.tsukuru(daicho, 1, "A", 4)
	expect(riyu).toBe(nil)
	local made = kumi :: PartyDaicho.Kumi
	expect(made.id).toBe(1)
	expect(made.jogen).toBe(4)
	expect(leaderName(made)).toBe("A")
	expect(PartyDaicho.kumiOf(daicho, 1)).toBe(made)
end)

test("上限 1 の組はソロで、作った時点で満員", function()
	local daicho = PartyDaicho.new()
	local kumi = PartyDaicho.tsukuru(daicho, 1, "A", 1) :: PartyDaicho.Kumi
	expect(PartyDaicho.isFull(kumi)).toBe(true)
	local joined, riyu = PartyDaicho.sanka(daicho, kumi.id, 2, "B")
	expect(joined).toBe(nil)
	expect(riyu).toBe("Manin")
	expect(PartyDaicho.kumiOf(daicho, 2)).toBe(nil)
end)

test("上限は 1 から最大人数までの整数だけ", function()
	local daicho = PartyDaicho.new()
	for _, jogen in { 0, -1, 1.5, Config.Party.MaxMembers + 1 } do
		local kumi, riyu = PartyDaicho.tsukuru(daicho, 1, "A", jogen)
		expect(kumi).toBe(nil)
		expect(riyu).toBe("JogenFusei")
	end
	expect(#daicho.kumi).toBe(0)
	expect(PartyDaicho.kumiOf(daicho, 1)).toBe(nil)
	local made = PartyDaicho.tsukuru(daicho, 1, "A", Config.Party.MaxMembers) :: PartyDaicho.Kumi
	expect(made.jogen).toBe(Config.Party.MaxMembers)
end)

test("2 つの組の参加は独立している", function()
	local daicho = PartyDaicho.new()
	local a = PartyDaicho.tsukuru(daicho, 1, "A", 4) :: PartyDaicho.Kumi
	local b = PartyDaicho.tsukuru(daicho, 2, "B", 2) :: PartyDaicho.Kumi
	PartyDaicho.sanka(daicho, a.id, 3, "C")
	PartyDaicho.sanka(daicho, b.id, 4, "D")
	expect(names(a)).toEqual({ "A", "C" })
	expect(names(b)).toEqual({ "B", "D" })
	expect(leaderName(a)).toBe("A")
	expect(leaderName(b)).toBe("B")
	expect(PartyDaicho.isFull(a)).toBe(false)
	expect(PartyDaicho.isFull(b)).toBe(true)
end)

test("もう組にいる人は、別の組を作れず、別の組にも同じ組にも入れない", function()
	local daicho = PartyDaicho.new()
	local a = PartyDaicho.tsukuru(daicho, 1, "A", 4) :: PartyDaicho.Kumi
	local b = PartyDaicho.tsukuru(daicho, 2, "B", 4) :: PartyDaicho.Kumi
	local made, riyu1 = PartyDaicho.tsukuru(daicho, 1, "A", 4)
	expect(made).toBe(nil)
	expect(riyu1).toBe("Shozokuzumi")
	local joined, riyu2 = PartyDaicho.sanka(daicho, b.id, 1, "A")
	expect(joined).toBe(nil)
	expect(riyu2).toBe("Shozokuzumi")
	local again, riyu3 = PartyDaicho.sanka(daicho, a.id, 1, "A")
	expect(again).toBe(nil)
	expect(riyu3).toBe("Shozokuzumi")
	expect(names(a)).toEqual({ "A" })
	expect(names(b)).toEqual({ "B" })
	expect(#daicho.kumi).toBe(2)
end)

test("上限を超えて入れない", function()
	local daicho = PartyDaicho.new()
	local a = PartyDaicho.tsukuru(daicho, 1, "A", 3) :: PartyDaicho.Kumi
	PartyDaicho.sanka(daicho, a.id, 2, "B")
	PartyDaicho.sanka(daicho, a.id, 3, "C")
	local joined, riyu = PartyDaicho.sanka(daicho, a.id, 4, "D")
	expect(joined).toBe(nil)
	expect(riyu).toBe("Manin")
	expect(PartyDaicho.ninzu(a)).toBe(3)
	expect(PartyDaicho.kumiOf(daicho, 4)).toBe(nil)
end)

test("無い組には入れない", function()
	local daicho = PartyDaicho.new()
	local joined, riyu = PartyDaicho.sanka(daicho, 9, 1, "A")
	expect(joined).toBe(nil)
	expect(riyu).toBe("KumiNashi")
end)

test("リーダーが抜けると、その組だけリーダーが替わる", function()
	local daicho = PartyDaicho.new()
	local a = PartyDaicho.tsukuru(daicho, 1, "A", 4) :: PartyDaicho.Kumi
	local b = PartyDaicho.tsukuru(daicho, 2, "B", 4) :: PartyDaicho.Kumi
	PartyDaicho.sanka(daicho, a.id, 3, "C")
	PartyDaicho.sanka(daicho, b.id, 4, "D")
	local left, kieta = PartyDaicho.nukeru(daicho, 1)
	expect(left).toBe(a)
	expect(kieta).toBe(false)
	expect(leaderName(a)).toBe("C")
	expect(leaderName(b)).toBe("B")
	expect(names(b)).toEqual({ "B", "D" })
	expect(PartyDaicho.kumiOf(daicho, 1)).toBe(nil)
end)

test("全員が抜けた組は消え、ほかの組は残る。番号は使い回さない", function()
	local daicho = PartyDaicho.new()
	local a = PartyDaicho.tsukuru(daicho, 1, "A", 4) :: PartyDaicho.Kumi
	local b = PartyDaicho.tsukuru(daicho, 2, "B", 4) :: PartyDaicho.Kumi
	local left, kieta = PartyDaicho.nukeru(daicho, 1)
	expect(left).toBe(a)
	expect(kieta).toBe(true)
	expect(ids(daicho)).toEqual({ b.id })
	expect(PartyDaicho.get(daicho, a.id)).toBe(nil)
	local c = PartyDaicho.tsukuru(daicho, 1, "A", 4) :: PartyDaicho.Kumi
	expect(c.id).toBe(3)
	expect(ids(daicho)).toEqual({ 2, 3 })
end)

test("抜けた人は別の組に入り直せる", function()
	local daicho = PartyDaicho.new()
	local a = PartyDaicho.tsukuru(daicho, 1, "A", 4) :: PartyDaicho.Kumi
	local b = PartyDaicho.tsukuru(daicho, 2, "B", 4) :: PartyDaicho.Kumi
	PartyDaicho.sanka(daicho, a.id, 3, "C")
	PartyDaicho.nukeru(daicho, 3)
	local joined = PartyDaicho.sanka(daicho, b.id, 3, "C")
	expect(joined).toBe(b)
	expect(names(a)).toEqual({ "A" })
	expect(names(b)).toEqual({ "B", "C" })
end)

test("どの組にもいない人が抜けても何も変わらない", function()
	local daicho = PartyDaicho.new()
	PartyDaicho.tsukuru(daicho, 1, "A", 4)
	local left, kieta = PartyDaicho.nukeru(daicho, 9)
	expect(left).toBe(nil)
	expect(kieta).toBe(false)
	expect(#daicho.kumi).toBe(1)
end)

test("出撃した組には途中から入れず、ほかの組には入れる", function()
	local daicho = PartyDaicho.new()
	local a = PartyDaicho.tsukuru(daicho, 1, "A", 4) :: PartyDaicho.Kumi
	local b = PartyDaicho.tsukuru(daicho, 2, "B", 4) :: PartyDaicho.Kumi
	Party.setPhase(a.party, "Battle")
	local joined, riyu = PartyDaicho.sanka(daicho, a.id, 3, "C")
	expect(joined).toBe(nil)
	expect(riyu).toBe("Shutsugekichu")
	expect(b.party.phase).toBe("Lobby")
	expect(PartyDaicho.sanka(daicho, b.id, 3, "C")).toBe(b)
end)

test("上限はリーダーだけが変えられ、今の人数より小さくできない", function()
	local daicho = PartyDaicho.new()
	local a = PartyDaicho.tsukuru(daicho, 1, "A", 4) :: PartyDaicho.Kumi
	PartyDaicho.sanka(daicho, a.id, 2, "B")
	local byMember, riyu1 = PartyDaicho.setJogen(daicho, 2, 3)
	expect(byMember).toBe(nil)
	expect(riyu1).toBe("LeaderDenai")
	local tooSmall, riyu2 = PartyDaicho.setJogen(daicho, 1, 1)
	expect(tooSmall).toBe(nil)
	expect(riyu2).toBe("NinzuChoka")
	local bad, riyu3 = PartyDaicho.setJogen(daicho, 1, Config.Party.MaxMembers + 1)
	expect(bad).toBe(nil)
	expect(riyu3).toBe("JogenFusei")
	local none, riyu4 = PartyDaicho.setJogen(daicho, 9, 2)
	expect(none).toBe(nil)
	expect(riyu4).toBe("ShozokuNashi")
	expect(a.jogen).toBe(4)
	expect(PartyDaicho.setJogen(daicho, 1, 2)).toBe(a)
	expect(a.jogen).toBe(2)
	expect(PartyDaicho.isFull(a)).toBe(true)
end)

test("出撃した後は上限を変えられない", function()
	local daicho = PartyDaicho.new()
	local a = PartyDaicho.tsukuru(daicho, 1, "A", 4) :: PartyDaicho.Kumi
	Party.setPhase(a.party, "Battle")
	local changed, riyu = PartyDaicho.setJogen(daicho, 1, 2)
	expect(changed).toBe(nil)
	expect(riyu).toBe("Shutsugekichu")
	expect(a.jogen).toBe(4)
end)
