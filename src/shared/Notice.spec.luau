--!strict
local Notice = require("./Notice")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("待機中の表示には見出しと本文がある", function()
	expect(Notice.waitingTitle()).toBe("待機中")
	expect(Notice.waitingBody()).toBe(
		"パーティーが出撃中です。ステージが終わるとロビーで合流できます。"
	)
end)
