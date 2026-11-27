--!strict
local Config = require("./Config")
local Engun = require("./Engun")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local P: Engun.Params = {
	KohoHani = 25,
	RidatsuHani = 35,
	ShoWaku = 1,
	HeiWaku = 2,
	Kioku = 5,
	ShoBairitsu = 0.5,
}

test("既定の値は、候補 25・離脱 35・将 1・兵 2（#102 の PM判断の仮の枠）", function()
	expect(Config.Engun.KohoHani).toBe(25)
	expect(Config.Engun.RidatsuHani).toBe(35)
	expect(Config.Engun.ShoWaku).toBe(1)
	expect(Config.Engun.HeiWaku).toBe(2)
	expect(Config.Engun.RidatsuHani > Config.Engun.KohoHani).toBe(true)
	expect(Config.Engun.ShoBairitsu > 0).toBe(true)
	expect(Config.Engun.ShoBairitsu <= 1).toBe(true)
end)

test("狙う相手を持つ敵軍の将は、実戦の最中", function()
	expect(Engun.jissenKa(true, 100, nil, P)).toBe(true)
end)

test(
	"狙う相手が無くても、覚えている秒数の内に攻撃を受けていれば実戦の最中",
	function()
		expect(Engun.jissenKa(false, 100, 96, P)).toBe(true)
		expect(Engun.jissenKa(false, 100, 95, P)).toBe(true)
	end
)

test("攻撃を受けてから覚えている秒数を過ぎたら、実戦の最中ではない", function()
	expect(Engun.jissenKa(false, 100, 94.9, P)).toBe(false)
	expect(Engun.jissenKa(false, 100, nil, P)).toBe(false)
end)

test("実戦の最中でない敵軍の将は、近くても加勢の相手にしない", function()
	expect(Engun.kohoKa(3, false, false, P)).toBe(false)
	expect(Engun.kohoKa(3, true, false, P)).toBe(false)
end)

test("枠を持たない将は、候補の距離までの相手だけを選ぶ", function()
	expect(Engun.kohoKa(25, false, true, P)).toBe(true)
	expect(Engun.kohoKa(25.1, false, true, P)).toBe(false)
end)

test("枠を持っている将は、離脱の距離まで続ける", function()
	expect(Engun.kohoKa(30, true, true, P)).toBe(true)
	expect(Engun.kohoKa(35, true, true, P)).toBe(true)
	expect(Engun.kohoKa(35.1, true, true, P)).toBe(false)
end)

test("空いている枠には入れて、持っていることになる", function()
	local waku: Engun.Waku = {}
	expect(Engun.haireru(waku, "Teki", "A", P)).toBe(true)
	expect(Engun.kimeru(waku, "A", "Teki", P)).toBe(true)
	expect(Engun.motteiru(waku, "Teki", "A")).toBe(true)
	expect(Engun.motteiru(waku, "Teki", "B")).toBe(false)
end)

test("敵軍の将 1 人に入れる味方軍の将は枠の数まで（全軍で囲まない）", function()
	local waku: Engun.Waku = {}
	Engun.kimeru(waku, "A", "Teki", P)
	expect(Engun.haireru(waku, "Teki", "B", P)).toBe(false)
	expect(Engun.kimeru(waku, "B", "Teki", P)).toBe(false)
	expect(Engun.motteiru(waku, "Teki", "B")).toBe(false)
	-- 持っている将は入れるまま
	expect(Engun.haireru(waku, "Teki", "A", P)).toBe(true)
end)

test("枠が 2 なら 2 人まで入れる", function()
	local p = table.clone(P)
	p.ShoWaku = 2
	local waku: Engun.Waku = {}
	expect(Engun.kimeru(waku, "A", "Teki", p)).toBe(true)
	expect(Engun.kimeru(waku, "B", "Teki", p)).toBe(true)
	expect(Engun.kimeru(waku, "C", "Teki", p)).toBe(false)
end)

test("枠が 0 なら誰も入れない", function()
	local p = table.clone(P)
	p.ShoWaku = 0
	local waku: Engun.Waku = {}
	expect(Engun.haireru(waku, "Teki", "A", p)).toBe(false)
	expect(Engun.kimeru(waku, "A", "Teki", p)).toBe(false)
	expect(next(waku)).toBe(nil)
end)

test("手放したら枠が空き、ほかの将が入れる（交代）", function()
	local waku: Engun.Waku = {}
	Engun.kimeru(waku, "A", "Teki", P)
	expect(Engun.kimeru(waku, "A", nil, P)).toBe(true)
	expect(next(waku)).toBe(nil)
	expect(Engun.kimeru(waku, "B", "Teki", P)).toBe(true)
	expect(Engun.motteiru(waku, "Teki", "B")).toBe(true)
end)

test("別の相手へ移ると、前の相手の枠は手放す", function()
	local waku: Engun.Waku = {}
	Engun.kimeru(waku, "A", "Teki1", P)
	expect(Engun.kimeru(waku, "A", "Teki2", P)).toBe(true)
	expect(Engun.motteiru(waku, "Teki1", "A")).toBe(false)
	expect(Engun.motteiru(waku, "Teki2", "A")).toBe(true)
	expect(waku.Teki1).toBe(nil)
end)

test("同じ相手を決め直しても、枠は 1 つのまま", function()
	local waku: Engun.Waku = {}
	Engun.kimeru(waku, "A", "Teki", P)
	Engun.kimeru(waku, "A", "Teki", P)
	expect(#waku.Teki).toBe(1)
end)

test("いなくなった敵軍の将の枠と、いなくなった味方軍の将の持つ枠は捨てる", function()
	local p = table.clone(P)
	p.ShoWaku = 2
	local waku: Engun.Waku = {}
	Engun.kimeru(waku, "A", "Teki1", p)
	Engun.kimeru(waku, "B", "Teki1", p)
	Engun.kimeru(waku, "C", "Teki2", p)
	Engun.soji(waku, { Teki1 = true }, { A = true, C = true })
	expect(waku.Teki2).toBe(nil)
	expect(Engun.motteiru(waku, "Teki1", "A")).toBe(true)
	expect(Engun.motteiru(waku, "Teki1", "B")).toBe(false)
	Engun.soji(waku, { Teki1 = true }, {})
	expect(next(waku)).toBe(nil)
end)

test("敵軍の将へ渡す威力は、型の威力に倍率を掛ける", function()
	expect(Engun.iryokuOf(20, P)).toBeNear(10, 1e-9)
	expect(Engun.iryokuOf(0, P)).toBe(0)
	expect(Engun.iryokuOf(-5, P)).toBe(0)
end)
