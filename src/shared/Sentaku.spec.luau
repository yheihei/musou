--!strict
local Sentaku = require("./Sentaku")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function iga1(): Sentaku.Sentaku
	local sentaku = Sentaku.new()
	Sentaku.setStage(sentaku, "Iga1")
	Sentaku.setCharacter(sentaku, 1, "Jin")
	Sentaku.setCharacter(sentaku, 2, "Torika")
	Sentaku.setHikei(sentaku, 1, { "Hyoroko", "Rakuseki" })
	Sentaku.setHikei(sentaku, 2, { "Fukuhei" })
	return sentaku
end

test("最初は何も選んでいない", function()
	expect(Sentaku.new()).toEqual({ story = nil, stage = nil, characters = {}, hikei = {} })
end)

test("ステージを選ぶと、ストーリーもそのステージのクランになる", function()
	local sentaku = Sentaku.new()
	expect(Sentaku.setStage(sentaku, "Iga1")).toBe(true)
	expect(sentaku.stage).toBe("Iga1")
	expect(sentaku.story).toBe("Iga")
	-- 同じ選択は変わらない
	expect(Sentaku.setStage(sentaku, "Iga1")).toBe(false)
end)

test("同じストーリーを選び直しても、ステージとキャラクターは残る", function()
	local sentaku = iga1()
	expect(Sentaku.setStory(sentaku, "Iga")).toBe(false)
	expect(sentaku.stage).toBe("Iga1")
	expect(sentaku.characters).toEqual({ [1] = "Jin", [2] = "Torika" })
end)

test(
	"別のストーリーを選ぶと、ステージと、そのストーリーで選べないキャラクターが外れる",
	function()
		local sentaku = iga1()
		expect(Sentaku.setStory(sentaku, "Koga")).toBe(true)
		expect(sentaku.story).toBe("Koga")
		expect(sentaku.stage).toBe(nil)
		expect(sentaku.characters).toEqual({})
		-- 秘計は残る
		expect(Sentaku.hikeiOf(sentaku, 1)).toEqual({ "Hyoroko", "Rakuseki" })
	end
)

test("キャラクターは人ごとに持ち、ほかの人の分を引ける", function()
	local sentaku = iga1()
	expect(Sentaku.setCharacter(sentaku, 1, "Jin")).toBe(false)
	expect(Sentaku.setCharacter(sentaku, 1, "Sekishusai")).toBe(true)
	expect(Sentaku.takenCharacters(sentaku, 1)).toEqual({ "Torika" })
	expect(Sentaku.takenCharacters(sentaku, 3)).toEqual({ "Sekishusai", "Torika" })
end)

test("秘計は選んだ順に持ち、ほかの人の分を引ける", function()
	local sentaku = iga1()
	expect(Sentaku.takenHikei(sentaku, 2)).toEqual({ "Hyoroko", "Rakuseki" })
	expect(Sentaku.takenHikei(sentaku, 1)).toEqual({ "Fukuhei" })
	expect(Sentaku.setHikei(sentaku, 1, { "Hyoroko", "Rakuseki" })).toBe(false)
	expect(Sentaku.setHikei(sentaku, 1, { "Rakuseki" })).toBe(true)
	expect(Sentaku.setHikei(sentaku, 2, {})).toBe(true)
	expect(sentaku.hikei[2]).toBe(nil)
end)

test("秘計の表は写しで持ち、写しで返す", function()
	local sentaku = Sentaku.new()
	local next = { "Hyoroko" }
	Sentaku.setHikei(sentaku, 1, next)
	table.insert(next, "Rakuseki")
	local got = Sentaku.hikeiOf(sentaku, 1)
	expect(got).toEqual({ "Hyoroko" })
	table.insert(got, "Fukuhei")
	expect(Sentaku.hikeiOf(sentaku, 1)).toEqual({ "Hyoroko" })
	expect(Sentaku.hikeiOf(sentaku, 9)).toEqual({})
end)

test("覚えていない秘計の選択を外す", function()
	local sentaku = iga1()
	expect(Sentaku.keepLearned(sentaku, 1, { "Hyoroko", "Rakuseki" })).toBe(false)
	expect(Sentaku.keepLearned(sentaku, 1, { "Rakuseki" })).toBe(true)
	expect(Sentaku.hikeiOf(sentaku, 1)).toEqual({ "Rakuseki" })
	expect(Sentaku.keepLearned(sentaku, 1, {})).toBe(true)
	expect(sentaku.hikei[1]).toBe(nil)
	-- 選んでいない人は変わらない
	expect(Sentaku.keepLearned(sentaku, 9, {})).toBe(false)
end)

test("clear はストーリーだけを残す", function()
	local sentaku = iga1()
	Sentaku.clear(sentaku)
	expect(sentaku).toEqual({ story = "Iga", stage = nil, characters = {}, hikei = {} })
end)

test(
	"リーダーが開放していないステージと、開放したステージの無いストーリーを外す",
	function()
		local sentaku = iga1()
		Sentaku.releaseLocked(sentaku, { "Iga1" })
		expect(sentaku.stage).toBe("Iga1")
		expect(sentaku.story).toBe("Iga")
		Sentaku.releaseLocked(sentaku, {})
		expect(sentaku.stage).toBe(nil)
		expect(sentaku.story).toBe(nil)
	end
)

test("抜けた人の選択だけを外す", function()
	local sentaku = iga1()
	Sentaku.releaseLeft(sentaku, function(userId)
		return userId == 2
	end)
	expect(sentaku.characters).toEqual({ [2] = "Torika" })
	expect(sentaku.hikei).toEqual({ [2] = { "Fukuhei" } })
end)

test("組ごとの状態は独立している", function()
	local a, b = iga1(), Sentaku.new()
	Sentaku.setStage(b, "Iga1")
	-- 別の組なら同じキャラクターと秘計を選べる（重なりを見るのは組の中だけ）
	expect(Sentaku.setCharacter(b, 3, "Jin")).toBe(true)
	expect(Sentaku.takenCharacters(b, 4)).toEqual({ "Jin" })
	expect(Sentaku.takenHikei(b, 3)).toEqual({})
	Sentaku.clear(b)
	expect(a.characters[1]).toBe("Jin")
end)
