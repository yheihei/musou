--!strict
local KotaiNarabi = require("./KotaiNarabi")
local Kyuchi = require("./Kyuchi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("代わりの上忍に代えた将は、囲む相手の候補も代わりの上忍になる", function()
	local aite: Kyuchi.Aite = { kimekata = "Saisho", kouho = { "A", "B" } }
	expect(Kyuchi.kawattaAiteOf(aite, { A = "Kawari1" })).toEqual({ kimekata = "Saisho", kouho = { "Kawari1", "B" } })
	-- 渡した表は書き換えない
	expect(aite.kouho).toEqual({ "A", "B" })
end)

test("代える将がいなければ、候補はそのまま", function()
	local aite: Kyuchi.Aite = { kimekata = "Saisho", kouho = { "A" } }
	expect(Kyuchi.kawattaAiteOf(aite, nil)).toEqual(aite)
	expect(Kyuchi.kawattaAiteOf(aite, { C = "Kawari1" })).toEqual(aite)
	expect(Kyuchi.kawattaAiteOf({ kimekata = "Saisho", kouho = nil }, { A = "Kawari1" }).kouho).toBe(nil)
end)

-- 省ける欄（#665）を確かめる行
local function gyo(ran: { [string]: any }): any
	local teigi: { [string]: any } = {
		id = "W1",
		dan = "D1",
		chiiki = { kyoten = "K", zure = { x = 0, z = 0 }, size = { x = 10, z = 10 } },
		fukuhei = "F1",
		aite = { kimekata = "Saisho" },
		tsuyosa = "Futsu",
		shiki = "Futsu",
		mitame = "Fukuhei",
	}
	for key, value in ran do
		teigi[key] = value
	end
	return teigi
end

test("頭だけの行は、囲む兵が尽きても頭が生きていれば救えたにならない", function()
	local function kekka(ran: { [string]: any }, kashira: boolean, heisu: number): string
		local state: any = {
			stageId = "S",
			danJun = { D1 = 1 },
			list = {
				{ teigi = gyo(ran), jotai = "Kakomi", haitta = {}, sho = "J1", kakomiAt = 0, hajimeHeisu = 10 },
			},
		}
		local dekigoto = Kyuchi.susumeru(state, {
			now = 10,
			dt = 0.5,
			dan = "D1",
			zenbuSunda = false,
			sho = { { id = "J1", butai = nil, x = 0, z = 0, health = 50, heisu = 0 } },
			chushin = {},
			fukuhei = { W1 = { kashira = kashira, heisu = heisu } },
		})
		local d = dekigoto[1]
		return if d then `{d.shurui}:{d.riyu}` else "tsuzuku"
	end
	expect(kekka({}, true, 0)).toBe("Tasuketa:Zenmetsu")
	expect(kekka({ kashiraDake = true }, true, 0)).toBe("tsuzuku")
	expect(kekka({ fukuhei2 = "F2" }, true, 0)).toBe("tsuzuku")
	expect(kekka({ kashiraDake = true }, false, 5)).toBe("Tasuketa:Kashira")
end)

test(
	"2 隊で囲む行: 頭は反対側に出て、輪の席は半分ずつで重ならない。両方の頭を倒すまで頭は残る",
	function()
		expect(Kyuchi.fukuheiListOf(gyo({}))).toEqual({ "F1" })
		expect(Kyuchi.fukuheiListOf(gyo({ fukuhei2 = "F2" }))).toEqual({ "F1", "F2" })
		local ichi, chushin = { x = 0, z = 0 }, { x = 100, z = 0 }
		local mae, ushiro = Kyuchi.kashiraIchiOf(ichi, chushin), Kyuchi.kashiraIchiOf(ichi, chushin, nil, 2)
		expect(mae.x > 0 and ushiro.x == -mae.x).toBe(true)
		local seki: { [string]: boolean } = {}
		local kazu = 0
		for ban = 1, 2 do
			local narabi = Kyuchi.narabiOf("J1", nil, ban, 2)
			expect(narabi.kazu).toBe(Kyuchi.wakuSakiOf(nil, 2))
			for index = 1, narabi.kazu do
				local ten = KotaiNarabi.tenOf(narabi, ichi, index) :: Kyuchi.Point
				seki[string.format("%.1f:%.1f", ten.x, ten.z)] = true
				kazu += 1
			end
		end
		local chigau = 0
		for _ in seki do
			chigau += 1
		end
		expect(chigau).toBe(kazu)
		expect(Kyuchi.fukuheiMatome({ { kashira = false, heisu = 3 }, { kashira = true, heisu = 4 } })).toEqual({
			kashira = true,
			heisu = 7,
		})
		expect(Kyuchi.fukuheiMatome({ { kashira = false, heisu = 3 }, { kashira = false, heisu = 0 } }).kashira).toBe(
			false
		)
	end
)

test(
	"体力の下限は書いた段の書いた将だけに付き、囲まれている間は外れる。戻す体力は今より下げない",
	function()
		local shita = { dan = { "D2", "D3" }, jonin = { "J1" }, wariai = 0.25 }
		expect(Kyuchi.shitaOf(shita, "D2", "J1", false)).toBe(0.25)
		expect(Kyuchi.shitaOf(shita, "D2", "J1", true)).toBe(nil)
		expect(Kyuchi.shitaOf(shita, "D1", "J1", false)).toBe(nil)
		expect(Kyuchi.shitaOf(shita, nil, "J1", false)).toBe(nil)
		expect(Kyuchi.shitaOf(shita, "D3", "J2", false)).toBe(nil)
		expect(Kyuchi.shitaOf(nil, "D2", "J1", false)).toBe(nil)
		expect(Kyuchi.kaifukuOf(20, 200, 0.5)).toBe(100)
		expect(Kyuchi.kaifukuOf(150, 200, 0.5)).toBe(150)
	end
)
