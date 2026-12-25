--!strict
local Shissou = require("./Shissou")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local PARAMS: Shissou.Params = {
	Hairu = { Wariai = 0.8, Byo = 1 },
	Toku = { Wariai = 0.45, Byo = 0.15, Ashidome = 0.7 },
}

-- 歩く速さ 24 の体を、0.1 秒ごとに kai 回進める
local function mawasu(jotai: Shissou.Jotai, kai: number, hayasa: number, sokudo: number?, kuchu: boolean?)
	local riyu: Shissou.Riyu? = nil
	for _ = 1, kai do
		local hakari = { kanou = true, hayasa = hayasa, sokudo = sokudo or 24, kuchu = kuchu == true }
		jotai, riyu = Shissou.susumeru(jotai, hakari, 0.1, PARAMS)
		if riyu then
			break
		end
	end
	return jotai, riyu
end

local function shissouChu(): Shissou.Jotai
	local jotai = mawasu(Shissou.new(), 10, 24)
	return (mawasu(jotai, 1, 36, 36))
end

test("続けて走ると入り、途中で遅くなったら数え直す", function()
	local jotai = mawasu(Shissou.new(), 9, 24)
	expect(jotai.shissou).toBe(false)
	expect((mawasu(jotai, 1, 24)).shissou).toBe(true)
	-- 8 割に届かない速さが 1 回入ると、初めから
	jotai = mawasu(mawasu(jotai, 1, 19), 9, 24)
	expect(jotai.shissou).toBe(false)
	expect((mawasu(jotai, 1, 19.5)).shissou).toBe(true)
end)

test("空中は数えず、跳ぶ前に走った秒は残す", function()
	expect((mawasu(Shissou.new(), 30, 40, 24, true)).shissou).toBe(false)
	local jotai = mawasu(mawasu(Shissou.new(), 6, 24), 5, 24, 24, true)
	expect(jotai.shissou).toBe(false)
	expect((mawasu(jotai, 4, 24)).shissou).toBe(true)
end)

test("出せない間は入らず、疾走していれば解けて数え直しになる", function()
	local jama = { kanou = false, hayasa = 36, sokudo = 36, kuchu = false }
	local jotai, riyu = Shissou.susumeru(shissouChu(), jama, 0.1, PARAMS)
	expect(jotai).toEqual(Shissou.new())
	expect(riyu).toBe("Jama")
	jotai, riyu = Shissou.susumeru(mawasu(Shissou.new(), 9, 24), jama, 0.1, PARAMS)
	expect(jotai.hashiri).toBe(0)
	expect(riyu).toBe(nil)
end)

test("一瞬の落ち込みでは解けず、続けて遅いと解ける", function()
	local jotai, riyu = mawasu(shissouChu(), 1, 0, 36)
	expect(jotai.shissou).toBe(true)
	expect((mawasu(jotai, 5, 36, 36)).shissou).toBe(true)
	jotai, riyu = mawasu(jotai, 1, 16, 36)
	expect(jotai.shissou).toBe(false)
	expect(riyu).toBe("Osoi")
	-- 入った直後の、体がまだ前の速さ（歩く速さが上がる前の 8 割）の間は続く
	expect((mawasu(shissouChu(), 5, 19.5, 36)).shissou).toBe(true)
end)

test("足が少し遅くなっても続き、足止めの遅さでは解ける", function()
	expect((mawasu(shissouChu(), 5, 28.8, 28.8)).shissou).toBe(true)
	local jotai, riyu = mawasu(shissouChu(), 1, 30, 18)
	expect(jotai.shissou).toBe(false)
	expect(riyu).toBe("Ashidome")
	-- 歩けない体（歩く速さ 0）は入らない
	expect((mawasu(Shissou.new(), 30, 24, 0)).shissou).toBe(false)
end)
