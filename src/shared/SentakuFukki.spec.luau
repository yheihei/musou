--!strict
local SentakuFukki = require("./SentakuFukki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 画面が開いていて、ゲームパッドで操作し、選択を失ってから 1 秒たった様子。kae で変える
local function kimeru(kae: { [string]: any }): string
	local y: { [string]: any } = {
		gamen = true,
		sentaku = "Nashi",
		mieru = false,
		pad = true,
		osaeru = false,
		hajime = false,
		hanashite = math.huge,
		matta = 1,
		mae = math.huge,
	}
	for key, value in kae do
		y[key] = value
	end
	return SentakuFukki.kimeru(y :: any)
end

test(
	"画面が開いている間に選択が無いか、選べない部品に残っていれば選び直す",
	function()
		expect(kimeru({})).toBe("Erabu")
		expect(kimeru({ sentaku = "Dame" })).toBe("Erabu")
		expect(kimeru({ sentaku = "Yoi", mieru = true })).toBe("Sonomama")
		expect(kimeru({ pad = false })).toBe("Sonomama")
	end
)

test("A を押したままなら離すまで待ち、上限を過ぎたら選び直す", function()
	expect(kimeru({ osaeru = true })).toBe("Sonomama")
	expect(kimeru({ osaeru = true, matta = SentakuFukki.HANASU_MACHI })).toBe("Erabu")
end)

test(
	"開いたばかりの画面では、連打した A が止まるまで待ち、上限を過ぎたら選ぶ",
	function()
		expect(kimeru({ hajime = true, hanashite = 0.1 })).toBe("Sonomama")
		expect(kimeru({ hajime = true, hanashite = SentakuFukki.RENDA_AKI })).toBe("Erabu")
		expect(kimeru({ hajime = true, hanashite = 0.1, matta = SentakuFukki.RENDA_MACHI })).toBe("Erabu")
		expect(kimeru({ hanashite = 0.1 })).toBe("Erabu")
	end
)

test("選び直した直後は間をあける", function()
	expect(kimeru({ mae = SentakuFukki.AIDA / 2 })).toBe("Sonomama")
	expect(kimeru({ mae = SentakuFukki.AIDA })).toBe("Erabu")
end)

test("開いている画面が無い間は、見えない部品に残った選択だけを外す", function()
	expect(kimeru({ gamen = false, sentaku = "Dame" })).toBe("Hazusu")
	expect(kimeru({ gamen = false, sentaku = "Dame", mieru = true })).toBe("Sonomama")
	expect(kimeru({ gamen = false })).toBe("Sonomama")
end)
