--!strict
local Config = require("./Config")
local Makuake = require("./Makuake")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local JOGEN = Config.Anten.Jogen

local function uke(kae: { [string]: any }?): Makuake.Uke
	local value: Makuake.Uke = { member = true, junbi = true, dare = "Player1" }
	for key, v in kae or {} do
		(value :: any)[key] = v
	end
	return value
end

test("出撃していない間は、誰も待たせない", function()
	local state = Makuake.new()
	expect(state.dan).toBe("Nashi")
	expect(Makuake.sunda(state)).toBe(true)
	-- 知らせも上限も、出撃していない間は何も変えない
	expect(Makuake.aizu(state, 10, uke())).toBe(state)
	expect(Makuake.toki(state, 1000)).toBe(state)
	expect(Makuake.jogen(state, 1000)).toBe(state)
	expect(Makuake.jogenNokori(state, 10)).toBe(0)
end)

test("出撃したら待ち始め、出撃メンバーの最初の知らせで開く", function()
	local machi = Makuake.hajimeru(Makuake.new(), 100)
	expect(machi.dan).toBe("Machi")
	expect(machi.ban).toBe(1)
	expect(Makuake.sunda(machi)).toBe(false)
	-- 上限より前は、時間がたっても待ったまま
	expect(Makuake.toki(machi, 100 + JOGEN - 0.01)).toBe(machi)
	local aita = Makuake.aizu(machi, 102, uke())
	expect(aita.dan).toBe("Aita")
	expect(aita.riyu).toBe("Aizu")
	expect(aita.dare).toBe("Player1")
	expect(aita.aitaAt).toBe(102)
	expect(Makuake.sunda(aita)).toBe(true)
	-- 元の表は変えない
	expect(machi.dan).toBe("Machi")
end)

test(
	"知らせは 1 回の出撃で 1 度だけ受ける（誰か 1 人で開き、全員は待たない）",
	function()
		local aita = Makuake.aizu(Makuake.hajimeru(Makuake.new(), 100), 102, uke())
		-- 2 人目の知らせ・同じ人の 2 回目・後から来る上限は、何も変えない（戦闘中の再出撃と途中参加は待たない）
		expect(Makuake.aizu(aita, 103, uke({ dare = "Player2" }))).toBe(aita)
		expect(Makuake.aizu(aita, 104, uke())).toBe(aita)
		expect(Makuake.toki(aita, 100 + JOGEN + 5)).toBe(aita)
		expect(Makuake.jogen(aita, 100 + JOGEN + 5)).toBe(aita)
		expect(aita.riyu).toBe("Aizu")
		expect(aita.dare).toBe("Player1")
	end
)

test(
	"出撃メンバーでない人の知らせと、準備の合図が立つ前の知らせは受けない",
	function()
		local machi = Makuake.hajimeru(Makuake.new(), 100)
		-- 出撃していない人・待機中の人・抜けた人
		expect(Makuake.aizu(machi, 101, uke({ member = false }))).toBe(machi)
		-- 準備の合図が立っていない（出撃の直後・窓口の SetAntenTome on）。クライアントの暗転は条件では明けない
		expect(Makuake.aizu(machi, 101, uke({ junbi = false }))).toBe(machi)
		expect(Makuake.sunda(machi)).toBe(false)
		-- 受けなかった後でも、正しい知らせなら開く
		expect(Makuake.aizu(machi, 102, uke()).dan).toBe("Aita")
	end
)

test("知らせが来なくても、上限の秒で必ず開く", function()
	local machi = Makuake.hajimeru(Makuake.new(), 100)
	expect(Makuake.jogenKita(machi, 100 + JOGEN - 0.01)).toBe(false)
	expect(Makuake.jogenKita(machi, 100 + JOGEN)).toBe(true)
	expect(Makuake.jogenNokori(machi, 100)).toBe(JOGEN)
	expect(Makuake.jogenNokori(machi, 100 + JOGEN + 1)).toBe(0)
	local aita = Makuake.toki(machi, 100 + JOGEN)
	expect(aita.dan).toBe("Aita")
	expect(aita.riyu).toBe("Jogen")
	expect(aita.dare).toBe(nil)
	expect(aita.aitaAt).toBe(100 + JOGEN)
	expect(Makuake.sunda(aita)).toBe(true)
	-- 受けない知らせが続いても、上限は延びない
	local uketenai = Makuake.aizu(machi, 100 + JOGEN - 1, uke({ member = false }))
	expect(Makuake.toki(uketenai, 100 + JOGEN).riyu).toBe("Jogen")
	-- 上限の後に届いた知らせは、理由を書き換えない
	expect(Makuake.aizu(aita, 100 + JOGEN + 0.1, uke())).toBe(aita)
end)

test("上限の別の時計は、時刻を比べずに開く", function()
	local machi = Makuake.hajimeru(Makuake.new(), 100)
	-- 時計のずれで、上限の秒より少し早く鳴っても開く
	local aita = Makuake.jogen(machi, 100 + JOGEN - 0.001)
	expect(aita.dan).toBe("Aita")
	expect(aita.riyu).toBe("Jogen")
end)

test("出撃し直すと待ち直し、ロビーへ戻ると待ちをやめる", function()
	local aita = Makuake.aizu(Makuake.hajimeru(Makuake.new(), 100), 102, uke())
	local kiroku = Makuake.gyo(aita, 102.5, "Iga3Kaishi1")
	-- ロビーへ戻ったら待たせない。記録は次の出撃まで残す
	local modotta = Makuake.yameru(kiroku)
	expect(modotta.dan).toBe("Nashi")
	expect(Makuake.sunda(modotta)).toBe(true)
	expect(modotta.riyu).toBe("Aizu")
	expect(modotta.gyo).toBe("Iga3Kaishi1")
	expect(Makuake.yameru(modotta)).toBe(modotta)
	-- 待っている間にロビーへ戻っても（全員が抜けた）、待ちをやめる
	local nuketa = Makuake.yameru(Makuake.hajimeru(Makuake.new(), 100))
	expect(Makuake.sunda(nuketa)).toBe(true)
	expect(Makuake.aizu(nuketa, 101, uke())).toBe(nuketa)
	-- 次の出撃は、番号を進めて、前の記録を捨てて待ち直す
	local tsugi = Makuake.hajimeru(modotta, 200)
	expect(tsugi.dan).toBe("Machi")
	expect(tsugi.ban).toBe(2)
	expect(tsugi.riyu).toBe(nil)
	expect(tsugi.dare).toBe(nil)
	expect(tsugi.gyo).toBe(nil)
	expect(Makuake.jogenNokori(tsugi, 200)).toBe(JOGEN)
end)

test("開始の会話の最初の 1 本だけを覚える（開いた後だけ）", function()
	local machi = Makuake.hajimeru(Makuake.new(), 100)
	-- 待っている間と、出撃していない間は覚えない
	expect(Makuake.gyo(machi, 101, "Iga3Kaishi1")).toBe(machi)
	local nashi = Makuake.new()
	expect(Makuake.gyo(nashi, 101, "Iga3Kaishi1")).toBe(nashi)
	local aita = Makuake.aizu(machi, 102, uke())
	local ichi = Makuake.gyo(aita, 102.25, "Iga3Kaishi1")
	expect(ichi.gyo).toBe("Iga3Kaishi1")
	expect(ichi.gyoAt).toBe(102.25)
	-- 2 本目からは変えない
	expect(Makuake.gyo(ichi, 105, "Iga3Kaishi2")).toBe(ichi)
end)

test(
	"確認用の文は、待ちの様子・始めた理由・開いた秒と 1 本目の秒を 1 行で出す",
	function()
		expect(Makuake.bun(Makuake.new(), 0)).toBe("kaiwa=Nashi riyu=- dare=- ake=- gyo1=- id=-")
		local machi = Makuake.hajimeru(Makuake.new(), 100)
		expect(Makuake.bun(machi, 101.5)).toBe(
			string.format("kaiwa=Machi riyu=- dare=- ake=- gyo1=- id=- nokori=%.2f", JOGEN - 1.5)
		)
		-- 知らせで開き、その後に 1 本目を送った（1 本目は開いた後）
		local aita = Makuake.aizu(machi, 102.25, uke({ dare = "yhei_hei" }))
		expect(Makuake.bun(aita, 102.25)).toBe("kaiwa=Aita riyu=Aizu dare=yhei_hei ake=2.25 gyo1=- id=-")
		local ichi = Makuake.gyo(aita, 102.5, "Iga3Kaishi1")
		expect(Makuake.bun(ichi, 110)).toBe("kaiwa=Aita riyu=Aizu dare=yhei_hei ake=2.25 gyo1=2.50 id=Iga3Kaishi1")
		-- 上限で開いた
		local jogen = Makuake.gyo(Makuake.toki(machi, 100 + JOGEN), 100 + JOGEN, "Iga1Start.S01")
		expect(Makuake.bun(jogen, 200)).toBe(
			string.format("kaiwa=Aita riyu=Jogen dare=- ake=%.2f gyo1=%.2f id=Iga1Start.S01", JOGEN, JOGEN)
		)
		-- ロビーへ戻った後も、次の出撃までは前の出撃の記録を残す
		expect(Makuake.bun(Makuake.yameru(ichi), 300)).toBe(
			"kaiwa=Nashi riyu=Aizu dare=yhei_hei ake=2.25 gyo1=2.50 id=Iga3Kaishi1"
		)
	end
)
