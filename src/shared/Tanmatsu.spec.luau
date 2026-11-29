--!strict
local Tanmatsu = require("./Tanmatsu")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("クライアントから届いた端末の種類は Touch と Pc だけを受け取る", function()
	expect(Tanmatsu.parse("Touch")).toBe("Touch")
	expect(Tanmatsu.parse("Pc")).toBe("Pc")
	for _, value in { "touch", "Auto", "", 1, true, {} } :: { any } do
		expect(Tanmatsu.parse(value)).toBe(nil)
	end
	expect(Tanmatsu.parse(nil)).toBe(nil)
	expect(Tanmatsu.kindOf(true)).toBe("Touch")
	expect(Tanmatsu.kindOf(false)).toBe("Pc")
end)

test("窓口の扱いは touch・pc・auto（大文字と小文字は問わない）", function()
	expect(Tanmatsu.parseAtsukai("touch")).toBe("Touch")
	expect(Tanmatsu.parseAtsukai("PC")).toBe("Pc")
	expect(Tanmatsu.parseAtsukai("Auto")).toBe("Auto")
	expect(Tanmatsu.parseAtsukai("on")).toBe(nil)
	expect(Tanmatsu.parseAtsukai(nil)).toBe(nil)
	expect(Tanmatsu.parseAtsukai(1)).toBe(nil)
end)

test(
	"1 人の端末の種類は、窓口の扱いが先で、無ければ知らせ、知らせも無ければ PC",
	function()
		expect(Tanmatsu.kimeru(nil, nil)).toBe("Pc")
		expect(Tanmatsu.kimeru("Touch", nil)).toBe("Touch")
		expect(Tanmatsu.kimeru("Touch", "Auto")).toBe("Touch")
		expect(Tanmatsu.kimeru("Pc", "Auto")).toBe("Pc")
		expect(Tanmatsu.kimeru("Touch", "Pc")).toBe("Pc")
		expect(Tanmatsu.kimeru("Pc", "Touch")).toBe("Touch")
		expect(Tanmatsu.kimeru(nil, "Touch")).toBe("Touch")
	end
)

test("混ざった組は、1 人でもタッチの端末がいればタッチあり。抜ければ無し", function()
	expect(Tanmatsu.touchAri({})).toBe(false)
	expect(Tanmatsu.touchAri({ "Pc" })).toBe(false)
	expect(Tanmatsu.touchAri({ "Touch" })).toBe(true)
	expect(Tanmatsu.touchAri({ "Pc", "Pc", "Touch", "Pc" })).toBe(true)
	expect(Tanmatsu.touchAri({ "Pc", "Pc", "Pc" })).toBe(false)
end)
