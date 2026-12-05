--!strict
local Config = require("./Config")
local Engun = require("./Engun")
local Stats = require("./Stats")
local Tsuiju = require("./Tsuiju")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local P: Engun.Params = {
	KohoHani = 25,
	RidatsuHani = 35,
	ShoWaku = 1,
	HeiWaku = 2,
	Kioku = 5,
	ShoBairitsu = 0.5,
	AiteNashiHani = 50,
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

-- ほかに戦う相手のいない将（#361 の PM判断 2026-12-05 20:21「狙える敵の下忍の体がいない将は、近くの敵将へ向かう」）

test(
	"既定の上限は 50（将がこちらを狙い始める距離と同じ）で、加勢を続ける距離より広い",
	function()
		expect(Config.Engun.AiteNashiHani).toBe(50)
		expect(Config.Engun.AiteNashiHani).toBe(Config.Kata.AggroRange)
		expect(Config.Engun.AiteNashiHani).toBe(Config.Tsuiju.Shinro.ShoHani)
		expect(Config.Engun.AiteNashiHani > Config.Engun.RidatsuHani).toBe(true)
	end
)

test(
	"ほかに戦う相手のいない将は、枠がいっぱいでも・実戦の最中でなくても・候補の距離の外でも狙える",
	function()
		-- 道中の決まり（候補・実戦の最中・枠）で狙えない = dochu が false
		expect(Engun.neraiOf({ kyori = 8, aiteAri = false, dochu = false, hinshi = false }, P)).toBe("AiteNashi")
		expect(Engun.neraiOf({ kyori = 40, aiteAri = false, dochu = false, hinshi = false }, P)).toBe("AiteNashi")
	end
)

test("ほかに戦う相手のいる将は、道中の決まり（枠 1）のまま", function()
	-- 枠に入れる将だけが狙う
	expect(Engun.neraiOf({ kyori = 8, aiteAri = true, dochu = true, hinshi = false }, P)).toBe("Dochu")
	-- 枠に入れない将は、すぐ横にいても狙わない（全軍で囲まない）
	expect(Engun.neraiOf({ kyori = 8, aiteAri = true, dochu = false, hinshi = false }, P)).toBe(nil)
	-- 道中の決まりは今までの関数のまま: 枠が 1 なら 2 人目は入れない
	local waku: Engun.Waku = {}
	Engun.kimeru(waku, "A", "Teki", P)
	local dochuB = Engun.kohoKa(8, Engun.motteiru(waku, "Teki", "B"), true, P) and Engun.haireru(waku, "Teki", "B", P)
	expect(dochuB).toBe(false)
	expect(Engun.neraiOf({ kyori = 8, aiteAri = true, dochu = dochuB, hinshi = false }, P)).toBe(nil)
	expect(Engun.neraiOf({ kyori = 8, aiteAri = false, dochu = dochuB, hinshi = false }, P)).toBe("AiteNashi")
end)

test("ほかに戦う相手のいない将が向かうのは、距離の上限まで", function()
	expect(Engun.neraiOf({ kyori = 50, aiteAri = false, dochu = false, hinshi = false }, P)).toBe("AiteNashi")
	expect(Engun.neraiOf({ kyori = 50.1, aiteAri = false, dochu = false, hinshi = false }, P)).toBe(nil)
	local p = table.clone(P)
	p.AiteNashiHani = 20
	expect(Engun.neraiOf({ kyori = 20.1, aiteAri = false, dochu = false, hinshi = false }, p)).toBe(nil)
	-- 上限より遠くても、道中の決まりで狙える相手は今までどおり狙う（ほかに戦う相手のいない将が、前より狙えなくならない）
	expect(Engun.neraiOf({ kyori = 20.1, aiteAri = false, dochu = true, hinshi = false }, p)).toBe("Dochu")
end)

test("瀕死の間は、どちらの決まりでも近づかない", function()
	expect(Engun.neraiOf({ kyori = 8, aiteAri = false, dochu = false, hinshi = true }, P)).toBe(nil)
	expect(Engun.neraiOf({ kyori = 8, aiteAri = false, dochu = true, hinshi = true }, P)).toBe(nil)
	expect(Engun.neraiOf({ kyori = 8, aiteAri = true, dochu = true, hinshi = true }, P)).toBe(nil)
end)

test(
	"ほかに戦う相手がいなくて向かった将は、枠を数えない（何人でも向かえて、枠は空いたまま）",
	function()
		local waku: Engun.Waku = {}
		for _, mikata in { "A", "B", "C", "D", "E", "F", "G" } do
			expect(Engun.neraiKimeru(waku, mikata, "Teki", "AiteNashi", P)).toBe("AiteNashi")
		end
		expect(waku.Teki).toBe(nil)
		-- ほかに戦う相手のいる将は、空いている枠に今までどおり 1 人だけ入れる
		expect(Engun.neraiKimeru(waku, "H", "Teki", "Dochu", P)).toBe("Dochu")
		expect(Engun.motteiru(waku, "Teki", "H")).toBe(true)
		expect(Engun.haireru(waku, "Teki", "I", P)).toBe(false)
		expect(Engun.neraiKimeru(waku, "I", "Teki", "Dochu", P)).toBe(nil)
	end
)

test(
	"枠で入っていた将は、ほかに戦う相手がいなくなったら枠を手放す（枠は相手のいる将のもの）",
	function()
		local waku: Engun.Waku = {}
		expect(Engun.neraiKimeru(waku, "A", "Teki", "Dochu", P)).toBe("Dochu")
		expect(Engun.neraiKimeru(waku, "A", "Teki", "AiteNashi", P)).toBe("AiteNashi")
		expect(waku.Teki).toBe(nil)
		expect(Engun.haireru(waku, "Teki", "B", P)).toBe(true)
		-- 敵軍の将を狙わなくなったら、理由も枠も無い
		Engun.neraiKimeru(waku, "B", "Teki", "Dochu", P)
		expect(Engun.neraiKimeru(waku, "B", nil, nil, P)).toBe(nil)
		expect(Engun.neraiKimeru(waku, "A", nil, "AiteNashi", P)).toBe(nil)
		expect(next(waku)).toBe(nil)
	end
)

test(
	"向かっている人数で 1 人分を割る（合計は 1 人分のまま）。人数を省くか 1 なら今までの値",
	function()
		local hitori = Engun.iryokuOf(20, P)
		expect(Engun.iryokuOf(20, P, 1)).toBe(hitori)
		expect(Engun.iryokuOf(20, P, 0)).toBe(hitori)
		expect(Engun.iryokuOf(20, P, nil)).toBe(hitori)
		for ninzu = 1, 7 do
			expect(Engun.iryokuOf(20, P, ninzu) * ninzu).toBeNear(hitori, 1e-9)
		end
		expect(Engun.iryokuOf(-5, P, 3)).toBe(0)
	end
)

test(
	"人数で割った後の合計は、被ダメージの受け口の軽減と下限を通しても今と大きく変わらない（7 人で 1.2 倍まで）",
	function()
		-- 例の値（測った値ではない）: 型の威力 14・将の防御 14.4 で、1 人分が 14 × 0.5 を軽減して 約 6.1。2026-12-05 の Studio の
		-- 記録（令の加勢が 10 回で 61 = 1 撃 約 6.1）に近い大きさを選んだだけで、型ごとの 1 撃の量は測っていない。
		-- 1 人分の 1 撃が d のとき、n 人で割った合計は max(1, n / d) 倍（d が人数より小さい型は、1 撃が下限の 1 になって増える）
		local power, defense = 14, 14.4
		local hitori = Stats.damage(1, Engun.iryokuOf(power), defense)
		expect(hitori).toBeNear(6.12, 0.01)
		local saidai = 1
		for ninzu = 1, 7 do
			-- 全員が同じ間隔で当てたときの合計
			local gokei = ninzu * Stats.damage(1, Engun.iryokuOf(power, nil, ninzu), defense)
			local hi = gokei / hitori
			expect(hi >= 1 - 1e-9).toBe(true)
			expect(hi <= 1.2).toBe(true)
			saidai = math.max(saidai, hi)
			-- 6 人までは割った後も下限（Stats 節の MinDamage 1）より大きく、合計はちょうど 1 人分
			if ninzu <= 6 then
				expect(hi).toBeNear(1, 1e-9)
			end
		end
		-- 7 人は 1 撃が下限の 1 になり、合計が 7（1.14 倍）
		expect(saidai).toBeNear(7 / hitori, 1e-9)
	end
)

test(
	"ほかに戦う相手がいなくて向かった将は、とどめを刺さない（道中の決まりで入った将は今までどおり）",
	function()
		expect(Engun.todomeNashi("AiteNashi")).toBe(true)
		expect(Engun.todomeNashi("Dochu")).toBe(false)
		expect(Engun.todomeNashi(nil)).toBe(false)
		-- とどめを刺さない側の威力は、付いてくる人物と同じ 1 か所（Tsuiju.shoHeDamageOf）を通す。人数で割った威力のまま、
		-- 将の残りの体力を 1 より下へ減らす分は渡さず、もう 1 以下なら 0（当てない）
		local defense = 14.4
		for ninzu = 1, 7 do
			local ryo = Engun.iryokuOf(14, nil, ninzu)
			expect(Tsuiju.shoHeDamageOf(600, ryo)).toBe(ryo)
			expect(Tsuiju.shoHeDamageOf(1, ryo)).toBe(0)
			expect(Tsuiju.shoHeDamageOf(0.5, ryo)).toBe(0)
			-- 体力 3 の将へ全員が当て続けても 0 にならない
			local health = 3
			for _ = 1, 50 do
				local watasu = Tsuiju.shoHeDamageOf(health, ryo)
				if watasu > 0 then
					health -= math.min(Stats.damage(1, watasu, defense), health)
				end
			end
			expect(health > 0).toBe(true)
			expect(health <= 1).toBe(true)
		end
	end
)
