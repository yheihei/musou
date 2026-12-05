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

-- #361 の PM判断 2026-12-06 03:20 の side 1・2・3・5（道中を今までと変えないための足し）

test(
	"side 1: 敵軍の将へ向かっている将は、その将より近い下忍の体が出た時だけ下忍へ替える",
	function()
		local function jokyo(geninKyori: number?, mukatteiru: boolean): Engun.NeraiJokyo
			return {
				kyori = 6,
				aiteAri = geninKyori ~= nil,
				dochu = false,
				hinshi = false,
				mukatteiru = mukatteiru,
				geninKyori = geninKyori,
			}
		end
		-- 向かっている将（将まで 6）: 遠い下忍（30）が出ても将のまま。枠は持たない側（AiteNashi）のまま
		local nerai, wake = Engun.handanOf(jokyo(30, true), P)
		expect(nerai).toBe("AiteNashi")
		expect(wake).toBe("MukauMama")
		-- 将と同じ距離の下忍でも替えない（より近い時だけ）
		expect(Engun.neraiOf(jokyo(6, true), P)).toBe("AiteNashi")
		-- 将より近い下忍（5.9）が出たら、将を狙わない（下忍へ替える）
		nerai, wake = Engun.handanOf(jokyo(5.9, true), P)
		expect(nerai).toBe(nil)
		expect(wake).toBe("ChikaiGenin")
		-- 向かっていない将（下忍と戦っている将）は今までどおり: 下忍がいる間は、遠い下忍でも将へ向かわない（行き来しない）
		nerai, wake = Engun.handanOf(jokyo(30, false), P)
		expect(nerai).toBe(nil)
		expect(wake).toBe("Nashi")
		-- 下忍がいなくなれば、また向かう
		expect(Engun.neraiOf(jokyo(nil, false), P)).toBe("AiteNashi")
	end
)

test(
	"side 1: 向かっている将でも、距離の上限を出たら続けず、道中の決まりで狙える間は枠に入る",
	function()
		-- 上限（50）の外の将は、向かっていても続けない
		local nerai, wake = Engun.handanOf(
			{ kyori = 50.1, aiteAri = true, dochu = false, hinshi = false, mukatteiru = true, geninKyori = 60 },
			P
		)
		expect(nerai).toBe(nil)
		expect(wake).toBe("Nashi")
		-- ほかに戦う相手がいて道中の決まりで狙える（実戦の最中・候補の距離・枠が空き）なら、今までどおり枠に入る（Dochu）。
		-- 道中で敵の下忍がいる間の枠 1 人は変わらない
		nerai, wake = Engun.handanOf(
			{ kyori = 6, aiteAri = true, dochu = true, hinshi = false, mukatteiru = true, geninKyori = 30 },
			P
		)
		expect(nerai).toBe("Dochu")
		expect(wake).toBe("Dochu")
		-- 近い下忍が出ても同じ（枠で入る将は、今までどおり下忍より将が先）
		nerai = Engun.neraiOf(
			{ kyori = 6, aiteAri = true, dochu = true, hinshi = false, mukatteiru = true, geninKyori = 3 },
			P
		)
		expect(nerai).toBe("Dochu")
	end
)

test(
	"side 2: 枠を持っている将は、下忍が一時いなくなっても枠を持ったまま（AiteNashi へ替えない）",
	function()
		local waku: Engun.Waku = {}
		-- 下忍がいる間に、道中の決まりで枠に入る
		local nerai = Engun.neraiOf({ kyori = 8, aiteAri = true, dochu = true, hinshi = false, wakuMochi = false }, P)
		expect(Engun.neraiKimeru(waku, "A", "Teki", nerai, P)).toBe("Dochu")
		expect(Engun.motteiru(waku, "Teki", "A")).toBe(true)
		-- 下忍がいなくなった判断: 枠を持っていて、道中の決まりで狙える（実戦の最中で RidatsuHani 以内）→ Dochu のまま
		local motteiru = Engun.motteiru(waku, "Teki", "A")
		local dochu = Engun.kohoKa(30, motteiru, true, P) and Engun.haireru(waku, "Teki", "A", P)
		expect(dochu).toBe(true)
		local tsugi, wake =
			Engun.handanOf({ kyori = 30, aiteAri = false, dochu = dochu, hinshi = false, wakuMochi = motteiru }, P)
		expect(tsugi).toBe("Dochu")
		expect(wake).toBe("WakuMochi")
		expect(Engun.neraiKimeru(waku, "A", "Teki", tsugi, P)).toBe("Dochu")
		expect(Engun.motteiru(waku, "Teki", "A")).toBe(true)
		expect(Engun.todomeNashi(tsugi)).toBe(false)
		-- 枠を持っていない将は今までどおり、下忍がいなければ AiteNashi（枠を数えない）
		local hoka = Engun.neraiOf({ kyori = 8, aiteAri = false, dochu = false, hinshi = false, wakuMochi = false }, P)
		expect(hoka).toBe("AiteNashi")
		expect(Engun.neraiKimeru(waku, "B", "Teki", hoka, P)).toBe("AiteNashi")
		expect(#waku.Teki).toBe(1)
	end
)

test(
	"side 2: 枠を持つ将の敵軍の将が実戦をやめた・離れた時は、今までどおり枠を手放す",
	function()
		local waku: Engun.Waku = {}
		Engun.kimeru(waku, "A", "Teki", P)
		-- 実戦の最中でなくなった（道中の決まりで狙えない）: 下忍がいなければ AiteNashi で向かい、枠は手放す
		local dochu = Engun.kohoKa(8, true, false, P) and Engun.haireru(waku, "Teki", "A", P)
		expect(dochu).toBe(false)
		local nerai, wake =
			Engun.handanOf({ kyori = 8, aiteAri = false, dochu = dochu, hinshi = false, wakuMochi = true }, P)
		expect(nerai).toBe("AiteNashi")
		expect(wake).toBe("AiteNashi")
		expect(Engun.neraiKimeru(waku, "A", "Teki", nerai, P)).toBe("AiteNashi")
		expect(next(waku)).toBe(nil)
		-- RidatsuHani（35）より離れた: 下忍がいれば狙わず、枠を手放す
		Engun.kimeru(waku, "A", "Teki", P)
		local toi = Engun.kohoKa(35.1, true, true, P) and Engun.haireru(waku, "Teki", "A", P)
		expect(toi).toBe(false)
		local hanare = Engun.neraiOf({ kyori = 35.1, aiteAri = true, dochu = toi, hinshi = false, wakuMochi = true }, P)
		expect(hanare).toBe(nil)
		expect(Engun.neraiKimeru(waku, "A", nil, hanare, P)).toBe(nil)
		expect(next(waku)).toBe(nil)
	end
)

test(
	"side 3: 守備のいない敵軍の拠点を攻撃できる将は、敵軍の将へ替えない。その拠点の中の将だけは拠点より先",
	function()
		-- 下忍はいないが拠点を攻撃できる: 拠点の外の将（兵のいない将が近くにいても）へは向かわない
		local nerai, wake = Engun.handanOf(
			{ kyori = 20, aiteAri = false, dochu = false, hinshi = false, kyotenSen = true, kyotenNai = false },
			P
		)
		expect(nerai).toBe(nil)
		expect(wake).toBe("KyotenSen")
		-- その拠点の範囲の中にいる将は、拠点より先に狙う（本丸の将と戦っていて拠点兵が切れた時に、拠点の攻撃へ移らない）
		nerai, wake = Engun.handanOf(
			{ kyori = 20, aiteAri = false, dochu = false, hinshi = false, kyotenSen = true, kyotenNai = true },
			P
		)
		expect(nerai).toBe("AiteNashi")
		expect(wake).toBe("KyotenNai")
		-- 拠点を攻撃できない将（部隊を率いる将・守備のいる拠点）は今までどおり、兵のいない将へ向かう
		nerai = Engun.neraiOf(
			{ kyori = 20, aiteAri = false, dochu = false, hinshi = false, kyotenSen = false, kyotenNai = false },
			P
		)
		expect(nerai).toBe("AiteNashi")
		-- 拠点を攻撃できる将でも、道中の決まりで狙える将（実戦の最中・候補の距離・枠が空き）へは今までどおり加勢する
		nerai, wake = Engun.handanOf(
			{ kyori = 20, aiteAri = false, dochu = true, hinshi = false, kyotenSen = true, kyotenNai = false },
			P
		)
		expect(nerai).toBe("Dochu")
		expect(wake).toBe("Dochu")
		-- もう敵軍の将へ向かっている将は、足元の拠点の守備が切れても将のまま
		nerai, wake = Engun.handanOf({
			kyori = 20,
			aiteAri = false,
			dochu = false,
			hinshi = false,
			kyotenSen = true,
			kyotenNai = false,
			mukatteiru = true,
		}, P)
		expect(nerai).toBe("AiteNashi")
		expect(wake).toBe("MukauMama")
	end
)

test("side 5: 閉じた門の向こう・見通せない敵軍の将は、どの決まりでも狙わない", function()
	for _, saegi in { "MonNoMuko", "Mienai" } :: { Engun.Saegi } do
		-- ほかに戦う相手がいなくて上限の内でも
		local nerai, wake =
			Engun.handanOf({ kyori = 20, aiteAri = false, dochu = false, hinshi = false, saegi = saegi }, P)
		expect(nerai).toBe(nil)
		expect(wake).toBe(saegi)
		-- 道中の決まり（陣の近く）でも、向かっている最中でも
		nerai = Engun.neraiOf({ kyori = 20, aiteAri = true, dochu = true, hinshi = false, saegi = saegi }, P)
		expect(nerai).toBe(nil)
		nerai = Engun.neraiOf(
			{ kyori = 20, aiteAri = false, dochu = false, hinshi = false, saegi = saegi, mukatteiru = true },
			P
		)
		expect(nerai).toBe(nil)
	end
	-- 遮るものが無ければ今までどおり
	local nerai = Engun.neraiOf({ kyori = 20, aiteAri = false, dochu = false, hinshi = false, saegi = nil }, P)
	expect(nerai).toBe("AiteNashi")
end)

test("足した欄を省いた呼び方は、今までの決まりと同じ結果と訳になる", function()
	local nerai, wake = Engun.handanOf({ kyori = 8, aiteAri = false, dochu = false, hinshi = false }, P)
	expect(nerai).toBe("AiteNashi")
	expect(wake).toBe("AiteNashi")
	nerai, wake = Engun.handanOf({ kyori = 8, aiteAri = true, dochu = true, hinshi = false }, P)
	expect(nerai).toBe("Dochu")
	expect(wake).toBe("Dochu")
	nerai, wake = Engun.handanOf({ kyori = 8, aiteAri = true, dochu = false, hinshi = false }, P)
	expect(nerai).toBe(nil)
	expect(wake).toBe("Nashi")
	nerai, wake = Engun.handanOf({ kyori = 8, aiteAri = false, dochu = true, hinshi = true }, P)
	expect(nerai).toBe(nil)
	expect(wake).toBe("Hinshi")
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
	"理由が AiteNashi に替わった将は、持っていた枠を手放す（neraiKimeru。枠は道中の決まりで入った将のもの）",
	function()
		-- 枠を持つ将の理由が AiteNashi に替わるのは、道中の決まりで狙えなくなった時だけ（敵軍の将が実戦をやめた。
		-- 下忍が一時いなくなっただけなら handanOf が Dochu のまま返す = 上の side 2。#361 の PM判断 2026-12-06 03:20）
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
