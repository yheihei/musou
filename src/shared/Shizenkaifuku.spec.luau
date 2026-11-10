--!strict
local Config = require("./Config")
local Shizenkaifuku = require("./Shizenkaifuku")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local PARAMS: Shizenkaifuku.Params = { Ritsu = 0.01, Kankaku = 1 }

test(
	"Config の自然回復は Roblox の既定と同じ（1 秒ごとに最大体力の 1%。#136 は挙動を変えない）",
	function()
		expect(Config.Stats.Shizenkaifuku).toEqual(PARAMS)
	end
)

test("tsugi は最大体力 × 率 × 秒だけ戻す", function()
	expect(Shizenkaifuku.tsugi(200, 312, 1, PARAMS)).toBeNear(203.12, 1e-9)
	expect(Shizenkaifuku.tsugi(200, 312, 1.03, PARAMS)).toBeNear(203.2136, 1e-9)
end)

test("tsugi は最大体力を超えず、満ちていれば変えない", function()
	expect(Shizenkaifuku.tsugi(311, 312, 1, PARAMS)).toBe(312)
	expect(Shizenkaifuku.tsugi(312, 312, 1, PARAMS)).toBe(312)
	expect(Shizenkaifuku.matsu(312, 312, PARAMS)).toBe(false)
	expect(Shizenkaifuku.matsu(311.9, 312, PARAMS)).toBe(true)
end)

test("率が 0 なら回復しない（切るときは Config の Ritsu を 0 に）", function()
	local kiru: Shizenkaifuku.Params = { Ritsu = 0, Kankaku = 1 }
	expect(Shizenkaifuku.matsu(100, 312, kiru)).toBe(false)
	expect(Shizenkaifuku.tsugi(100, 312, 1, kiru)).toBe(100)
end)
