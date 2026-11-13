--!strict
local SentakuHiraki = require("./SentakuHiraki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("主のパーティーで閉じると、画面が閉じて入口が出る。入口で開き直せる", function()
	local state = SentakuHiraki.new()
	local hyoji = SentakuHiraki.miru(state, true, false)
	expect(hyoji.gamen).toBe(true)
	expect(hyoji.iriguchi).toBe(false)

	expect(SentakuHiraki.tojiru(state, false)).toBe("Tojiru")
	hyoji = SentakuHiraki.miru(state, true, false)
	expect(hyoji.gamen).toBe(false)
	expect(hyoji.iriguchi).toBe(true)

	-- PartyState が届き直しても（ほかの人の選択など）、閉じたまま
	hyoji = SentakuHiraki.miru(state, true, false)
	expect(hyoji.gamen).toBe(false)
	expect(hyoji.iriguchi).toBe(true)

	SentakuHiraki.hiraku(state)
	hyoji = SentakuHiraki.miru(state, true, false)
	expect(hyoji.gamen).toBe(true)
	expect(hyoji.iriguchi).toBe(false)
end)

test("閉じる操作を続けて受けても、閉じたまま変わらない", function()
	local state = SentakuHiraki.new()
	SentakuHiraki.miru(state, true, false)
	for _ = 1, 5 do
		expect(SentakuHiraki.tojiru(state, false)).toBe("Tojiru")
	end
	local hyoji = SentakuHiraki.miru(state, true, false)
	expect(hyoji.gamen).toBe(false)
	expect(hyoji.iriguchi).toBe(true)
end)

test("募集の組にいる間の閉じるは退出で、閉じたことを覚えない", function()
	local state = SentakuHiraki.new()
	SentakuHiraki.miru(state, true, true)
	expect(SentakuHiraki.tojiru(state, true)).toBe("Taishutsu")
	-- 退出が届く前は、画面を出したまま（サーバーの空の PartyState で閉じる）
	local hyoji = SentakuHiraki.miru(state, true, true)
	expect(hyoji.gamen).toBe(true)
	expect(hyoji.iriguchi).toBe(false)
	-- 退出が届いた（元の条件が外れる）。入口は出さない
	hyoji = SentakuHiraki.miru(state, false, false)
	expect(hyoji.gamen).toBe(false)
	expect(hyoji.iriguchi).toBe(false)
end)

test(
	"元の条件が外れている間は、画面も入口も出さない。戻ったら画面を出し直す",
	function()
		local state = SentakuHiraki.new()
		SentakuHiraki.miru(state, true, false)
		SentakuHiraki.tojiru(state, false)
		-- 出撃した（ロビーのフェーズでなくなる）
		local hyoji = SentakuHiraki.miru(state, false, false)
		expect(hyoji.gamen).toBe(false)
		expect(hyoji.iriguchi).toBe(false)
		-- 戦闘から戻った
		hyoji = SentakuHiraki.miru(state, true, false)
		expect(hyoji.gamen).toBe(true)
		expect(hyoji.iriguchi).toBe(false)
	end
)

test("主のパーティーで閉じた後に募集の組へ入ると、画面を出す", function()
	local state = SentakuHiraki.new()
	SentakuHiraki.miru(state, true, false)
	SentakuHiraki.tojiru(state, false)
	local hyoji = SentakuHiraki.miru(state, true, true)
	expect(hyoji.gamen).toBe(true)
	expect(hyoji.iriguchi).toBe(false)
end)
