--!strict
local Config = require("./Config")
local Haichi = require("./Haichi")
local KyotenKiki = require("./KyotenKiki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local PARAMS: KyotenKiki.Params = {
	Dasu = true,
	CheckInterval = 0.5,
	Tsuzuku = 4,
	TaikyuRate = 0.75,
	SerifuMachi = 10,
	Taisho = { Iga1 = { "Chikurin", "Kawabe" } },
}

local function hyohon(rate: number, kogeki: boolean, gun: string?): KyotenKiki.Hyohon
	return { gun = (gun or "Mikatagun") :: any, taikyuRate = rate, kogeki = kogeki }
end

-- 同じ標本を dt 秒おきに kai 回渡し、案内を出した回（1 始まり）を返す
local function nagasu(jotai: KyotenKiki.Jotai, h: KyotenKiki.Hyohon, kai: number, kasanaru: boolean?): { number }
	local deta = {}
	for i = 1, kai do
		if KyotenKiki.susumeru(jotai, h, 0.5, kasanaru == true, "Mikatagun", PARAMS) then
			table.insert(deta, i)
		end
	end
	return deta
end

test("既定は出さない", function()
	expect(Config.KyotenKiki.Dasu).toBe(false)
end)

test("対象は伊賀1の竹林と川辺だけで、配置にある味方軍の通常拠点", function()
	expect(KyotenKiki.taishoOf("Iga1")).toEqual({ "Chikurin", "Kawabe" })
	expect(KyotenKiki.taishoOf("Test")).toEqual({})
	expect(KyotenKiki.taishoOf(nil)).toEqual({})
	for stageId, ids in Config.KyotenKiki.Taisho do
		local haichi = Haichi.get(stageId)
		expect(haichi ~= nil).toBe(true)
		for _, id in ids do
			local found = nil
			for _, kyoten in (haichi :: any).kyoten do
				if kyoten.id == id then
					found = kyoten
				end
			end
			expect(found ~= nil).toBe(true)
			expect((found :: any).gun).toBe("Mikatagun")
			expect((found :: any).honjin).toBe(false)
		end
	end
end)

test("危険は、自分の軍の拠点で攻める軍がいて耐久が割合以下", function()
	expect(KyotenKiki.kikenKa(hyohon(0.75, true), "Mikatagun", PARAMS)).toBe(true)
	expect(KyotenKiki.kikenKa(hyohon(0.76, true), "Mikatagun", PARAMS)).toBe(false)
	expect(KyotenKiki.kikenKa(hyohon(0.2, false), "Mikatagun", PARAMS)).toBe(false)
	expect(KyotenKiki.kikenKa(hyohon(0.2, true, "Tekigun"), "Mikatagun", PARAMS)).toBe(false)
	expect(KyotenKiki.kikenKa({ gun = nil, taikyuRate = 0.2, kogeki = true }, "Mikatagun", PARAMS)).toBe(false)
end)

test("危険が続いた秒に届いたときに1回だけ出す", function()
	local jotai = KyotenKiki.new()
	-- 最初の標本は 0 秒。0.5 秒おきで 4 秒に届くのは 9 回目
	expect(nagasu(jotai, hyohon(0.5, true), 20)).toEqual({ 9 })
	expect(jotai.sunda).toBe(true)
	-- 危険が切れて戻っても、もう出さない
	nagasu(jotai, hyohon(1, false), 3)
	expect(nagasu(jotai, hyohon(0.1, true), 20)).toEqual({})
end)

test("軽い接触と点滅では出さず、切れたら数え直す", function()
	local jotai = KyotenKiki.new()
	for _ = 1, 5 do
		expect(nagasu(jotai, hyohon(0.5, true), 8)).toEqual({})
		expect(jotai.tsuzuki).toBe(3.5)
		expect(nagasu(jotai, hyohon(0.5, false), 1)).toEqual({})
		expect(jotai.tsuzuki).toBe(0)
	end
	-- 耐久が割合より上の間は、攻める軍が居座っても数えない
	expect(nagasu(jotai, hyohon(0.9, true), 40)).toEqual({})
	expect(jotai.tsuzuki).toBe(0)
	expect(jotai.sunda).toBe(false)
	expect(nagasu(jotai, hyohon(0.5, true), 9)).toEqual({ 9 })
end)

test("自分の軍の拠点でない間は出さず、取り返した後は出せる", function()
	local jotai = KyotenKiki.new()
	nagasu(jotai, hyohon(0.5, true), 8)
	expect(nagasu(jotai, hyohon(1, true, "Tekigun"), 40)).toEqual({})
	expect(jotai.tsuzuki).toBe(0)
	expect(nagasu(jotai, hyohon(0.5, true), 9)).toEqual({ 9 })
end)

test("台詞と重なる間は保留し、明けてから出す", function()
	expect(KyotenKiki.kasanaruKa(nil, PARAMS)).toBe(false)
	expect(KyotenKiki.kasanaruKa(0, PARAMS)).toBe(true)
	expect(KyotenKiki.kasanaruKa(9.9, PARAMS)).toBe(true)
	expect(KyotenKiki.kasanaruKa(10, PARAMS)).toBe(false)

	local jotai = KyotenKiki.new()
	expect(nagasu(jotai, hyohon(0.5, true), 15, true)).toEqual({})
	expect(jotai.sunda).toBe(false)
	-- 9 回目から 15 回目までの 7 回を保留した
	expect(jotai.horyu).toBe(3.5)
	expect(nagasu(jotai, hyohon(0.5, true), 3)).toEqual({ 1 })

	-- 保留の間に危険が切れたら数え直す
	local kireta = KyotenKiki.new()
	nagasu(kireta, hyohon(0.5, true), 15, true)
	nagasu(kireta, hyohon(0.5, false), 1, true)
	expect(kireta.horyu).toBe(0)
	expect(nagasu(kireta, hyohon(0.5, true), 8)).toEqual({})
end)

test("文は拠点の名前と救援だけ", function()
	expect(KyotenKiki.titleOf("竹林")).toBe("竹林が危ない！ 救援を")
	expect(KyotenKiki.titleOf("川辺")).toBe("川辺が危ない！ 救援を")
end)
