--!strict
local Butai = require("./Butai")
local Config = require("./Config")
local Gun = require("./Gun")
local Gundan = require("./Gundan")
local Haichi = require("./Haichi")
local HojuTempo = require("./HojuTempo")
local Kyoten = require("./Kyoten")
local Mejirushi = require("./Mejirushi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、計算の引数を固定する。
-- StageTaikyu と SeiatsuRate はこの試験だけの上書き（ゲームの既定は StageTaikyu が空、SeiatsuRate が 1。#134 の PM判断
-- 2026-10-22 15:36）。ステージと軍で上限を替える引き方と、制圧した直後の上限への掛け算を確かめるために残す
local PARAMS: Kyoten.Params = {
	-- 両軍で同じ上限にして、ステージの上書きと掛け算だけを確かめる（ゲームの既定は味方軍の通常拠点だけ低い）
	Taikyu = { Mikatagun = { Kyoten = 20, Honjin = 40 }, Tekigun = { Kyoten = 20, Honjin = 40 } },
	-- 仮のステージ Katai の敵軍の拠点だけ硬くする（試験だけの上書き）
	StageTaikyu = { Katai = { Tekigun = { Kyoten = 50, Honjin = 70 } } },
	-- 制圧した直後は上限の半分（試験だけの上書き。掛け算を確かめる）
	SeiatsuRate = 0.5,
	GeninGekiha = 1,
	Shubi = { Kyoten = 10, Honjin = 25 },
	ShubiMokuhyo = 6,
	HojuMachi = 0.5,
	KoritsuHoju = { Mikatagun = false, Tekigun = true },
	MushubiGensho = 2,
	TickInterval = 0.1,
	MushubiKankaku = 0.5,
	ShiboIchi = true,
	JoninKogeki = { Gensho = 6, Maai = 5, TsumariByo = 2 },
}

test("開始時の耐久は上限で、本陣は通常拠点より高い", function()
	local kyoten = Kyoten.new("Chuo", false, "Tekigun", PARAMS)
	local honjin = Kyoten.new("TekiHonjin", true, "Tekigun", PARAMS)
	expect(kyoten).toEqual({ id = "Chuo", honjin = false, gun = "Tekigun", taikyu = 20 })
	expect(honjin.taikyu).toBe(40)
	for _, gun in Gun.list do
		expect(Config.Kyoten.Taikyu[gun].Honjin > Config.Kyoten.Taikyu[gun].Kyoten).toBe(true)
	end
end)

test("下忍が倒れた数だけ耐久が減り、0 になるまでは所属が変わらない", function()
	local kyoten = Kyoten.new("Chuo", false, "Tekigun", PARAMS)
	expect(Kyoten.damage(kyoten, Kyoten.gekihaDamage(3, PARAMS), PARAMS)).toBe(false)
	expect(kyoten.taikyu).toBe(17)
	expect(Kyoten.damage(kyoten, 16, PARAMS)).toBe(false)
	expect(kyoten.taikyu).toBe(1)
	expect(kyoten.gun).toBe("Tekigun")
end)

test("耐久が 0 になると相手の軍に制圧され、耐久は制圧直後の値になる", function()
	local kyoten = Kyoten.new("Chuo", false, "Tekigun", PARAMS)
	expect(Kyoten.damage(kyoten, 20, PARAMS)).toBe(true)
	expect(kyoten.gun).toBe("Mikatagun")
	expect(kyoten.taikyu).toBe(10)

	local honjin = Kyoten.new("MikataHonjin", true, "Mikatagun", PARAMS)
	expect(Kyoten.damage(honjin, 100, PARAMS)).toBe(true)
	expect(honjin.gun).toBe("Tekigun")
	expect(honjin.taikyu).toBe(20)
end)

test("減らしきって余った分は制圧した後の耐久へ持ち越さない", function()
	local kyoten = Kyoten.new("Chuo", false, "Tekigun", PARAMS)
	Kyoten.damage(kyoten, 15, PARAMS)
	expect(Kyoten.damage(kyoten, 12, PARAMS)).toBe(true)
	expect(kyoten.taikyu).toBe(10)
end)

test("0 以下の量では耐久は変わらない", function()
	local kyoten = Kyoten.new("Chuo", false, "Tekigun", PARAMS)
	expect(Kyoten.damage(kyoten, 0, PARAMS)).toBe(false)
	expect(Kyoten.damage(kyoten, -5, PARAMS)).toBe(false)
	expect(kyoten.taikyu).toBe(20)
	expect(Kyoten.gekihaDamage(-2, PARAMS)).toBe(0)
end)

test("端数のある量でも減り、0 になった時点で制圧される", function()
	local kyoten = Kyoten.new("Chuo", false, "Tekigun", PARAMS)
	Kyoten.setTaikyu(kyoten, 0.75, PARAMS)
	expect(Kyoten.damage(kyoten, 0.5, PARAMS)).toBe(false)
	expect(kyoten.taikyu).toBeNear(0.25, 1e-9)
	expect(Kyoten.damage(kyoten, 0.5, PARAMS)).toBe(true)
	expect(kyoten.gun).toBe("Mikatagun")
end)

test("耐久の書き換えは上限までに収め、0 にすると制圧になる", function()
	local kyoten = Kyoten.new("Chuo", false, "Tekigun", PARAMS)
	expect(Kyoten.setTaikyu(kyoten, 99, PARAMS)).toBe(false)
	expect(kyoten.taikyu).toBe(20)
	expect(Kyoten.setTaikyu(kyoten, 5, PARAMS)).toBe(false)
	expect(kyoten.taikyu).toBe(5)
	expect(Kyoten.setTaikyu(kyoten, -1, PARAMS)).toBe(true)
	expect(kyoten.gun).toBe("Mikatagun")
	expect(kyoten.taikyu).toBe(10)
end)

test("制圧させると、所属と耐久が制圧直後の値になる", function()
	local kyoten = Kyoten.new("Chuo", false, "Tekigun", PARAMS)
	Kyoten.damage(kyoten, 4, PARAMS)
	Kyoten.seiatsu(kyoten, "Mikatagun", PARAMS)
	expect(kyoten.gun).toBe("Mikatagun")
	expect(kyoten.taikyu).toBe(10)
end)

test(
	"試験で StageTaikyu にステージと軍の上限を書くと、今の所属がその軍の間だけその上限で、無ければ Taikyu（#134）",
	function()
		-- Katai の敵軍の拠点は StageTaikyu の上限から始まり、味方軍の拠点は Taikyu のまま
		local teki = Kyoten.new("Chuo", false, "Tekigun", PARAMS, "Katai")
		local tekiHonjin = Kyoten.new("TekiHonjin", true, "Tekigun", PARAMS, "Katai")
		local mikata = Kyoten.new("Nishi", false, "Mikatagun", PARAMS, "Katai")
		local mikataHonjin = Kyoten.new("MikataHonjin", true, "Mikatagun", PARAMS, "Katai")
		expect({ teki.taikyu, tekiHonjin.taikyu, mikata.taikyu, mikataHonjin.taikyu }).toEqual({ 50, 70, 20, 40 })
		expect({
			Kyoten.maxTaikyu(teki, PARAMS),
			Kyoten.maxTaikyu(tekiHonjin, PARAMS),
			Kyoten.maxTaikyu(mikata, PARAMS),
			Kyoten.maxTaikyu(mikataHonjin, PARAMS),
		}).toEqual({ 50, 70, 20, 40 })
		expect(teki.stageId).toBe("Katai")
		-- StageTaikyu に無いステージと、ステージの無い拠点は、両軍とも Taikyu
		expect(Kyoten.new("Chuo", false, "Tekigun", PARAMS, "Futsu").taikyu).toBe(20)
		expect(Kyoten.new("TekiHonjin", true, "Tekigun", PARAMS, "Futsu").taikyu).toBe(40)
		expect(Kyoten.new("TekiHonjin", true, "Tekigun", PARAMS).taikyu).toBe(40)
	end
)

test(
	"制圧した直後の耐久は制圧した軍の上限 × SeiatsuRate（この試験は 0.5）で、上限も今の所属に替わる（#134）",
	function()
		local kyoten = Kyoten.new("Chuo", false, "Tekigun", PARAMS, "Katai")
		-- 味方軍が制圧すると、味方軍の上限 20 の半分
		expect(Kyoten.damage(kyoten, 50, PARAMS)).toBe(true)
		expect({ kyoten.gun, kyoten.taikyu, Kyoten.maxTaikyu(kyoten, PARAMS) }).toEqual({ "Mikatagun", 10, 20 })
		-- 敵軍が取り返すと、敵軍の上限 50 の半分
		expect(Kyoten.damage(kyoten, 10, PARAMS)).toBe(true)
		expect({ kyoten.gun, kyoten.taikyu, Kyoten.maxTaikyu(kyoten, PARAMS) }).toEqual({ "Tekigun", 25, 50 })
		-- 窓口の制圧（seiatsu）と耐久の書き換えで 0 にしたときも同じ
		Kyoten.seiatsu(kyoten, "Mikatagun", PARAMS)
		expect({ kyoten.gun, kyoten.taikyu }).toEqual({ "Mikatagun", 10 })
		expect(Kyoten.setTaikyu(kyoten, 0, PARAMS)).toBe(true)
		expect({ kyoten.gun, kyoten.taikyu }).toEqual({ "Tekigun", 25 })
		-- 本陣
		local honjin = Kyoten.new("TekiHonjin", true, "Tekigun", PARAMS, "Katai")
		expect(Kyoten.damage(honjin, 70, PARAMS)).toBe(true)
		expect({ honjin.gun, honjin.taikyu }).toEqual({ "Mikatagun", 20 })
		Kyoten.seiatsu(honjin, "Tekigun", PARAMS)
		expect({ honjin.gun, honjin.taikyu }).toEqual({ "Tekigun", 35 })
	end
)

test("耐久の書き換えは今の所属の上限までに収める（#134）", function()
	local kyoten = Kyoten.new("Chuo", false, "Tekigun", PARAMS, "Katai")
	Kyoten.damage(kyoten, 30, PARAMS)
	expect(Kyoten.setTaikyu(kyoten, 99, PARAMS)).toBe(false)
	expect(kyoten.taikyu).toBe(50)
	Kyoten.seiatsu(kyoten, "Mikatagun", PARAMS)
	expect(Kyoten.setTaikyu(kyoten, 99, PARAMS)).toBe(false)
	expect(kyoten.taikyu).toBe(20)
end)

test(
	"SeiatsuRate が 1 なら、制圧した直後と取り返した直後は新しい所属の上限いっぱい（試験の上書きの上限でも）",
	function()
		local params = table.clone(PARAMS)
		params.SeiatsuRate = 1
		local kyoten = Kyoten.new("Chuo", false, "Tekigun", params, "Katai")
		expect(Kyoten.damage(kyoten, 50, params)).toBe(true)
		expect({ kyoten.gun, kyoten.taikyu, Kyoten.maxTaikyu(kyoten, params) }).toEqual({ "Mikatagun", 20, 20 })
		expect(Kyoten.damage(kyoten, 20, params)).toBe(true)
		expect({ kyoten.gun, kyoten.taikyu, Kyoten.maxTaikyu(kyoten, params) }).toEqual({ "Tekigun", 50, 50 })
		Kyoten.seiatsu(kyoten, "Mikatagun", params)
		expect({ kyoten.gun, kyoten.taikyu }).toEqual({ "Mikatagun", 20 })
	end
)

test(
	"耐久の上限は全部のステージ（試験用ステージ Test も）で、通常拠点が敵軍 80・味方軍 60、本陣が敵軍 300・味方軍 120（#134 の PM判断 10/22 15:36・18:41 ごろ、#86 の PM判断 11/04 20:47）",
	function()
		local count = 0
		for stageId, haichi in Haichi.definitions do
			for _, entry in haichi.kyoten do
				for _, gun in Gun.list do
					local kyoten = Kyoten.new(entry.id, entry.honjin, gun, nil, stageId)
					local jogen = if entry.honjin
						then (if gun == "Tekigun" then 300 else 120)
						elseif gun == "Mikatagun" then 60
						else 80
					-- 伊賀2 の新しい配置の五の砦だけ、敵軍の間は 200（出会いの 3 人の兵が尽きる前に落ちないように。#159）
					if stageId == "Iga2Shin" and entry.id == "Toride5" and gun == "Tekigun" then
						jogen = 200
					end
					expect(kyoten.taikyu).toBe(jogen)
					expect(Kyoten.maxTaikyu(kyoten)).toBe(jogen)
					count += 1
				end
			end
		end
		expect(count > 0).toBe(true)
		expect(Haichi.definitions.Test ~= nil and Haichi.definitions.Iga1 ~= nil).toBe(true)
		-- ステージの無い拠点も同じ
		expect(Kyoten.new("Chuo", false, "Tekigun").taikyu).toBe(80)
		expect(Kyoten.new("Chuo", false, "Mikatagun").taikyu).toBe(60)
		for _, gun in Gun.list do
			expect(Kyoten.new("TekiHonjin", true, gun).taikyu).toBe(if gun == "Tekigun" then 300 else 120)
		end
	end
)

test(
	"制圧と取り返しの直後は新しい所属の上限いっぱい（通常拠点は敵→味方 60/60・味方→敵 80/80、本陣は敵→味方 120/120・味方→敵 300/300。#134 の PM判断 10/22 15:36・18:41 ごろ、#86 の PM判断 11/04 20:47）",
	function()
		local function jotai(kyoten: Kyoten.Kyoten): { any }
			return { kyoten.gun, kyoten.taikyu, Kyoten.maxTaikyu(kyoten) }
		end
		for _, stageId in { "Iga1", "Iga1Haiboku", "Iga1Gundan" } do
			-- 敵軍の通常拠点を味方軍が取ると 60/60、敵軍が取り返すと 80/80
			local gakeshita = Kyoten.new("Gakeshita", false, "Tekigun", nil, stageId)
			expect(Kyoten.damage(gakeshita, Kyoten.gekihaDamage(79))).toBe(false)
			expect(jotai(gakeshita)).toEqual({ "Tekigun", 1, 80 })
			expect(Kyoten.damage(gakeshita, Kyoten.gekihaDamage(1))).toBe(true)
			expect(jotai(gakeshita)).toEqual({ "Mikatagun", 60, 60 })
			expect(Kyoten.damage(gakeshita, Kyoten.gekihaDamage(59))).toBe(false)
			expect(jotai(gakeshita)).toEqual({ "Mikatagun", 1, 60 })
			expect(Kyoten.damage(gakeshita, 1)).toBe(true)
			expect(jotai(gakeshita)).toEqual({ "Tekigun", 80, 80 })
			-- 味方軍の通常拠点は 60/60 から始まり、敵軍が取ると 80/80、味方軍が取り返すと 60/60（窓口の SetKyotenGun と
			-- 同じ seiatsu）
			local monzen = Kyoten.new("Monzen", false, "Mikatagun", nil, stageId)
			expect(jotai(monzen)).toEqual({ "Mikatagun", 60, 60 })
			expect(Kyoten.damage(monzen, 60)).toBe(true)
			expect(jotai(monzen)).toEqual({ "Tekigun", 80, 80 })
			Kyoten.seiatsu(monzen, "Mikatagun")
			expect(jotai(monzen)).toEqual({ "Mikatagun", 60, 60 })
			-- 本陣は今の所属の上限いっぱい（敵軍 300、味方軍 120）
			local fuma = Kyoten.new("FumaHonjin", true, "Tekigun", nil, stageId)
			expect(jotai(fuma)).toEqual({ "Tekigun", 300, 300 })
			expect(Kyoten.damage(fuma, 299)).toBe(false)
			expect(jotai(fuma)).toEqual({ "Tekigun", 1, 300 })
			expect(Kyoten.damage(fuma, 1)).toBe(true)
			expect(jotai(fuma)).toEqual({ "Mikatagun", 120, 120 })
			local iga = Kyoten.new("IgaHonjin", true, "Mikatagun", nil, stageId)
			expect(Kyoten.damage(iga, 120)).toBe(true)
			expect(jotai(iga)).toEqual({ "Tekigun", 300, 300 })
			-- 窓口の書き換え（SetKyotenTaikyu）の上限も今の所属の上限で、0 にした制圧も満耐久
			expect(Kyoten.setTaikyu(gakeshita, 999)).toBe(false)
			expect(gakeshita.taikyu).toBe(80)
			expect(Kyoten.setTaikyu(gakeshita, 0)).toBe(true)
			expect(jotai(gakeshita)).toEqual({ "Mikatagun", 60, 60 })
			expect(Kyoten.setTaikyu(gakeshita, 999)).toBe(false)
			expect(gakeshita.taikyu).toBe(60)
		end
		-- 試験用ステージも同じ
		local chuo = Kyoten.new("Chuo", false, "Tekigun", nil, "Test")
		expect(Kyoten.damage(chuo, 80)).toBe(true)
		expect(jotai(chuo)).toEqual({ "Mikatagun", 60, 60 })
		local nishi = Kyoten.new("Nishi", false, "Mikatagun", nil, "Test")
		expect(jotai(nishi)).toEqual({ "Mikatagun", 60, 60 })
		expect(Kyoten.damage(nishi, 60)).toBe(true)
		expect(jotai(nishi)).toEqual({ "Tekigun", 80, 80 })
		local tekiHonjin = Kyoten.new("TekiHonjin", true, "Tekigun", nil, "Test")
		expect(Kyoten.damage(tekiHonjin, 300)).toBe(true)
		expect(jotai(tekiHonjin)).toEqual({ "Mikatagun", 120, 120 })
	end
)

test(
	"Kyoten 節は敵軍 80・300、味方軍 60・120 の上限と満耐久の制圧（SeiatsuRate 1）で、ステージの上書き（StageTaikyu）は伊賀2 の新しい配置の五の砦だけ",
	function()
		expect(Config.Kyoten.Taikyu).toEqual({
			Mikatagun = { Kyoten = 60, Honjin = 120 },
			Tekigun = { Kyoten = 80, Honjin = 300 },
		})
		expect(Config.Kyoten.SeiatsuRate).toBe(1)
		expect(Config.Kyoten.StageTaikyu).toEqual({
			Iga2Shin = { Tekigun = { Kyoten = 80, Honjin = 300, ById = { Toride5 = 200 } } },
		})
	end
)

test("画面に出す耐久は端数を切り上げ、0 は制圧した瞬間だけ", function()
	expect(Kyoten.displayTaikyu(20)).toBe(20)
	expect(Kyoten.displayTaikyu(19.2)).toBe(20)
	expect(Kyoten.displayTaikyu(0.01)).toBe(1)
	expect(Kyoten.displayTaikyu(0)).toBe(0)
end)

test(
	"拠点の板は、範囲の地面の一番高い面か目印の下の面の高いほうから浮かせて敷く（#86）",
	function()
		-- 伊賀1: 目印の下の面 0、草の地面 0・道 0.1・広場の板の上面 0.15 → 広場の上面から 0.05 浮かせる（上面 0.15 と重ねない）
		expect(Kyoten.banShitaOf(0, { 0, 0.1, 0.15, 0.15 }, 0.05)).toBeNear(0.2)
		-- 試験用ステージ: 地面が目印の下の面と同じ 0 → 今までどおり 0.05
		expect(Kyoten.banShitaOf(0, { 0, 0 }, 0.05)).toBeNear(0.05)
		-- 地面が見つからない・目印の下の面より低いときは、目印の下の面から浮かせる
		expect(Kyoten.banShitaOf(0, {}, 0.05)).toBeNear(0.05)
		expect(Kyoten.banShitaOf(2, { 1.6, 1.9 }, 0.05)).toBeNear(2.05)
	end
)

test(
	"守備は目標までの不足分を補充し、目標以上なら足さない（目標は守備の上限を超えない）",
	function()
		expect(Kyoten.shubiMokuhyo(false, PARAMS)).toBe(6)
		expect(Kyoten.shubiMokuhyo(true, PARAMS)).toBe(6)
		expect(Kyoten.hojuHeisu(0, false, PARAMS)).toBe(6)
		expect(Kyoten.hojuHeisu(5, false, PARAMS)).toBe(1)
		expect(Kyoten.hojuHeisu(2, true, PARAMS)).toBe(4)
		expect(Kyoten.hojuHeisu(6, false, PARAMS)).toBe(0)
		expect(Kyoten.hojuHeisu(9, false, PARAMS)).toBe(0)
		expect(Kyoten.shubiMax(true, PARAMS)).toBe(25)
		-- 目標が守備の上限より多くても、上限までにする
		local takai = table.clone(PARAMS)
		takai.ShubiMokuhyo = 40
		expect(Kyoten.shubiMokuhyo(false, takai)).toBe(10)
		expect(Kyoten.shubiMokuhyo(true, takai)).toBe(25)
		expect(Kyoten.hojuHeisu(3, false, takai)).toBe(7)
	end
)

test(
	"1回に足す兵数の上限を渡したら（比べる設定 B の間隔の補充）、その数まで足し、守備の上限は超えない",
	function()
		expect(Kyoten.hojuHeisu(0, false, PARAMS, 6)).toBe(6)
		expect(Kyoten.hojuHeisu(6, false, PARAMS, 6)).toBe(4)
		expect(Kyoten.hojuHeisu(10, false, PARAMS, 6)).toBe(0)
		expect(Kyoten.hojuHeisu(20, true, PARAMS, 6)).toBe(5)
		-- 端数は切り捨て、0 以下なら足さない
		expect(Kyoten.hojuHeisu(0, false, PARAMS, 2.5)).toBe(2)
		expect(Kyoten.hojuHeisu(0, false, PARAMS, 0)).toBe(0)
	end
)

test(
	"守備は目標を下回ってから HojuMachi 秒で補充し、目標以上の間は数えない（#134 の PM判断 2026-10-24 JST）",
	function()
		-- 目標以上の間は数えず、前の待ちも捨てる
		expect({ Kyoten.stepHoju(0, 0.1, 6, false, PARAMS) }).toEqual({ false, 0 })
		expect({ Kyoten.stepHoju(0.4, 0.1, 9, true, PARAMS) }).toEqual({ false, 0 })
		-- 1人欠けた（目標 6 から 5）時点から足していき、HojuMachi に届いたら補充して 0 から数え直す
		local machi = 0
		local due = false
		local count = 0
		for _ = 1, 4 do
			due, machi = Kyoten.stepHoju(machi, 0.125, 5, false, PARAMS)
			count += if due then 1 else 0
		end
		expect(count).toBe(1)
		expect(machi).toBe(0)
		-- 守備が 0 でも同じ待ち（補充の間隔のような長い待ちは無い）
		expect({ Kyoten.stepHoju(0, 0.5, 0, false, PARAMS) }).toEqual({ true, 0 })
		expect({ Kyoten.stepHoju(0, 2, 3, true, PARAMS) }).toEqual({ true, 0 })
		-- 足せなかった（目標を下回ったまま）なら、次も HojuMachi たってから求め直す
		due, machi = Kyoten.stepHoju(0, 0.25, 0, false, PARAMS)
		expect(due).toBe(false)
		expect(machi).toBe(0.25)
		-- 負の値は 0 とみなす
		expect({ Kyoten.stepHoju(-1, -1, 0, false, PARAMS) }).toEqual({ false, 0 })
	end
)

test(
	"既定の補充は、両軍の通常拠点と本陣で、守備が目標 10 を下回ってから 0.5 秒で不足分（前の守備 0 から最大 6 兵ではない）",
	function()
		expect(Config.Kyoten.ShubiMokuhyo).toBe(10)
		expect(Config.Kyoten.HojuMachi).toBe(0.5)
		-- 待ちは進める間隔の細かさで数える（0.5 秒の待ちが 1 秒にずれない）
		expect(Config.Kyoten.TickInterval <= Config.Kyoten.HojuMachi / 2).toBe(true)
		for _, honjin in { false, true } do
			expect(Kyoten.shubiMokuhyo(honjin)).toBe(10)
			-- 10 → 9 なら 1、まとめて欠けたら不足分を1回で、守備が 0 なら 10
			expect(Kyoten.hojuHeisu(9, honjin)).toBe(1)
			expect(Kyoten.hojuHeisu(4, honjin)).toBe(6)
			expect(Kyoten.hojuHeisu(0, honjin)).toBe(10)
			-- 目標以上（開始時の守備 30・本陣 40 など）は足さない
			expect(Kyoten.hojuHeisu(10, honjin)).toBe(0)
			expect(Kyoten.hojuHeisu(30, honjin)).toBe(0)
			-- 目標は守備の上限（30・40）より少ない
			expect(Kyoten.shubiMokuhyo(honjin) < Kyoten.shubiMax(honjin)).toBe(true)
		end
	end
)

test("守備のいない拠点は、攻める軍がいる間だけ時間に比例して耐久が減る", function()
	expect(Kyoten.mushubiDamage(0, 1, 0.5, PARAMS)).toBe(1)
	expect(Kyoten.mushubiDamage(0, 3, 2, PARAMS)).toBe(4)
	expect(Kyoten.mushubiDamage(0, 0, 2, PARAMS)).toBe(0)
	expect(Kyoten.mushubiDamage(1, 3, 2, PARAMS)).toBe(0)
end)

test("守備のいない拠点の減少でも、耐久が 0 になれば攻めた軍が制圧する", function()
	local kyoten = Kyoten.new("Chuo", false, "Tekigun", PARAMS)
	local captured = false
	for _ = 1, 20 do
		captured = Kyoten.damage(kyoten, Kyoten.mushubiDamage(0, 1, 0.5, PARAMS), PARAMS)
		if captured then
			break
		end
	end
	expect(captured).toBe(true)
	expect(kyoten.gun).toBe("Mikatagun")
end)

-- 守る者も補充も無い拠点（#134 の PM判断 2026-10-24 JST。2026-10-21 21:17 の「次の更新で制圧する」を撤回した）

test(
	"孤立で守備の補充を止めるのは味方軍の拠点だけで、敵軍の拠点は孤立していても止めない（ステージで分けない）",
	function()
		expect(Config.Kyoten.KoritsuHoju).toEqual({ Mikatagun = false, Tekigun = true })
		expect(Kyoten.koritsuHojuTomeru(true, "Tekigun")).toBe(false)
		expect(Kyoten.koritsuHojuTomeru(true, "Mikatagun")).toBe(true)
		-- 孤立していなければ、どちらの軍も止めない
		expect(Kyoten.koritsuHojuTomeru(false, "Tekigun")).toBe(false)
		expect(Kyoten.koritsuHojuTomeru(false, "Mikatagun")).toBe(false)
		-- 値は Kyoten 節の KoritsuHoju だけで決まる（軍の行が無ければ止める）
		local ryoho = table.clone(Config.Kyoten)
		ryoho.KoritsuHoju = { Mikatagun = true, Tekigun = true }
		expect(Kyoten.koritsuHojuTomeru(true, "Mikatagun", ryoho)).toBe(false)
		local nashi = table.clone(Config.Kyoten)
		nashi.KoritsuHoju = {}
		expect(Kyoten.koritsuHojuTomeru(true, "Tekigun", nashi)).toBe(true)
		-- 補充できない理由も同じ決まりで、孤立した敵軍の拠点は Koritsu にならない
		expect(Kyoten.hojuFunoOf(Kyoten.koritsuHojuTomeru(true, "Tekigun"), nil)).toBe(nil)
		expect(Kyoten.hojuFunoOf(Kyoten.koritsuHojuTomeru(true, "Mikatagun"), nil)).toBe("Koritsu")
	end
)

test(
	"守備を補充できない理由は、孤立で補充が止まっていれば Koritsu、予備兵が尽きたら Yobihei",
	function()
		expect(Kyoten.hojuFunoOf(true, 10)).toBe("Koritsu")
		expect(Kyoten.hojuFunoOf(true, nil)).toBe("Koritsu")
		expect(Kyoten.hojuFunoOf(false, 0)).toBe("Yobihei")
		-- 予備兵が残るか、帳簿の外（無償の補充）なら補充できる
		expect(Kyoten.hojuFunoOf(false, 6)).toBe(nil)
		expect(Kyoten.hojuFunoOf(false, nil)).toBe(nil)
	end
)

-- 拠点を進める1回の更新（KyotenService の tick と同じ順）。孤立で補充が止まっていなければ（Kyoten.koritsuHojuTomeru。敵軍の
-- 拠点は孤立していても止まらない）補充の待ちを進め、補充できれば足してから、
-- 守備のいない減り（HojuTempo.mushubiDamage。既定の設定では C、範囲の中に守る上忍・首領がいれば A）で耐久を減らす。
-- 守る者も補充も無くても、残りの耐久を一度に減らさない。制圧したら true。
-- params が nil なら Config.luau の値（Kyoten 節と HojuTempo 節の既定の設定）で進める
type Sim = {
	kyoten: Kyoten.Kyoten,
	shubi: number,
	machi: number,
	koritsu: boolean,
	yobihei: number?,
	kogeki: number,
	-- 範囲の中にいる、拠点の軍の倒れていない上忍・首領の数
	joninNaka: number,
	params: Kyoten.Params?,
	settei: HojuTempo.Settei,
}

local function simOf(kyoten: Kyoten.Kyoten, koritsu: boolean, yobihei: number?, params: Kyoten.Params?): Sim
	return {
		kyoten = kyoten,
		shubi = 0,
		machi = 0,
		koritsu = koritsu,
		yobihei = yobihei,
		kogeki = 1,
		joninNaka = 0,
		params = params,
		settei = HojuTempo.defaultSettei(),
	}
end

local function stepSim(sim: Sim): boolean
	local p = sim.params or Config.Kyoten
	local dt = p.TickInterval
	local due = false
	if not Kyoten.koritsuHojuTomeru(sim.koritsu, sim.kyoten.gun, sim.params) then
		due, sim.machi = Kyoten.stepHoju(sim.machi, dt, sim.shubi, sim.kyoten.honjin, sim.params)
	end
	local yobihei = sim.yobihei
	if due and (yobihei == nil or yobihei > 0) then
		local add = Kyoten.hojuHeisu(sim.shubi, sim.kyoten.honjin, sim.params)
		if yobihei then
			add = math.min(add, yobihei)
			sim.yobihei = yobihei - add
		end
		sim.shubi += add
	end
	local amount =
		HojuTempo.mushubiDamage(sim.shubi, sim.kogeki, sim.joninNaka, sim.kyoten.honjin, dt, sim.settei, sim.params)
	return Kyoten.damage(sim.kyoten, amount, sim.params)
end

-- 制圧するまで更新を進め、何回目の更新で制圧したか（limit 回で制圧しなければ nil）
local function stepsUntilSeiatsu(sim: Sim, limit: number): number?
	for count = 1, limit do
		if stepSim(sim) then
			return count
		end
	end
	return nil
end

test(
	"満耐久の拠点は、守る者も補充も無くても、攻める将が入った1回の更新では反転しない（通常拠点・本陣、両軍）",
	function()
		local step = Config.Kyoten.TickInterval * Config.HojuTempo.Mushubi.Gensho
		-- 予備兵の尽きた敵軍の通常拠点（80。兵站が切れていても、敵軍の拠点は補充を止めない）・予備兵の尽きた敵軍の本陣（300）・
		-- 兵站の切れた味方軍の通常拠点（60）
		for _, case in
			{
				{ id = "Gakeshita", honjin = false, gun = "Tekigun", koritsu = true, yobihei = 0, max = 80 },
				{ id = "FumaHonjin", honjin = true, gun = "Tekigun", koritsu = false, yobihei = 0, max = 300 },
				{
					id = "Kawabe",
					honjin = false,
					gun = "Mikatagun",
					koritsu = true,
					yobihei = nil :: number?,
					max = 60,
				},
			}
		do
			local sim =
				simOf(Kyoten.new(case.id, case.honjin, case.gun :: Gun.Gun, nil, "Iga1"), case.koritsu, case.yobihei)
			expect(sim.kyoten.taikyu).toBe(case.max)
			expect(stepSim(sim)).toBe(false)
			expect(sim.kyoten.gun).toBe(case.gun)
			expect(sim.kyoten.taikyu).toBeNear(case.max - step)
		end
	end
)

test(
	"取った直後の満耐久の拠点に、守る者も補充も無いまま相手の将が入っても、1回の更新では取り返されない",
	function()
		-- 味方軍が崖下を取った直後（新しい所属の上限いっぱい 60）。取った側（味方軍）の補充は孤立で止まっているとする
		local sim = simOf(Kyoten.new("Gakeshita", false, "Tekigun", nil, "Iga1"), true, 0)
		Kyoten.seiatsu(sim.kyoten, "Mikatagun")
		expect({ sim.kyoten.gun, sim.kyoten.taikyu }).toEqual({ "Mikatagun", 60 })
		expect(stepSim(sim)).toBe(false)
		expect(sim.kyoten.gun).toBe("Mikatagun")
		expect(sim.kyoten.taikyu > 59).toBe(true)
		-- 2 秒たっても取り返されない（前の決まりでは次の更新 0.1 秒で敵軍の 80/80 になっていた）
		expect(stepsUntilSeiatsu(sim, 20)).toBe(nil)
		expect(sim.kyoten.gun).toBe("Mikatagun")
	end
)

test(
	"守る者も補充も無い拠点は C の毎秒の減りで落ち、通常の将1人なら味方軍の通常拠点 60 は 20 秒、敵軍の通常拠点 80 は約 27 秒、味方軍の本陣 120 は 40 秒、敵軍の本陣 300 は 100 秒",
	function()
		local gensho = Config.HojuTempo.Mushubi.Gensho
		expect(Config.HojuTempo.Mushubi.Enabled).toBe(true)
		expect(gensho).toBe(3)
		local tick = Config.Kyoten.TickInterval
		for _, case in
			{
				{ id = "Kawabe", honjin = false, gun = "Mikatagun", byo = 20 },
				{ id = "Gakeshita", honjin = false, gun = "Tekigun", byo = 80 / 3 },
				{ id = "FumaHonjin", honjin = true, gun = "Tekigun", byo = 100 },
				{ id = "IgaHonjin", honjin = true, gun = "Mikatagun", byo = 40 },
			}
		do
			local sim = simOf(Kyoten.new(case.id, case.honjin, case.gun :: Gun.Gun, nil, "Iga1"), true, 0)
			local steps = stepsUntilSeiatsu(sim, 1000) :: number
			expect(math.abs(steps * tick - case.byo) <= tick + 1e-6).toBe(true)
			expect(sim.kyoten.gun).toBe(Gun.opponentOf(case.gun :: Gun.Gun))
			-- 制圧した直後は新しい所属の上限いっぱい
			expect(sim.kyoten.taikyu).toBe(Kyoten.maxTaikyu(sim.kyoten))
		end
	end
)

test(
	"守る上忍・首領が範囲の中にいる間は A の毎秒 1 で減り、C で切り替えて比べると前の A に戻る",
	function()
		-- 首領が残る敵軍の本陣は A（毎秒 1）で 300 秒
		local honjin = simOf(Kyoten.new("FumaHonjin", true, "Tekigun", nil, "Iga1"), true, 0)
		honjin.joninNaka = 1
		local steps = stepsUntilSeiatsu(honjin, 5000) :: number
		expect(math.abs(steps * Config.Kyoten.TickInterval - 300) <= Config.Kyoten.TickInterval + 1e-6).toBe(true)
		-- C を切った比べる設定（窓口の SetMushubiKasoku off）は A の毎秒 1
		local kiri = simOf(Kyoten.new("Gakeshita", false, "Tekigun", nil, "Iga1"), true, 0)
		kiri.settei.kasoku = false
		for _ = 1, 10 do
			stepSim(kiri)
		end
		expect(kiri.kyoten.taikyu).toBeNear(79)
	end
)

test(
	"攻め手がいない・データの兵が残る拠点は耐久を減らさない（守る上忍が倒れても一度には減らない）",
	function()
		-- 攻め手がいなければ耐久は減らない
		local fuzai = simOf(Kyoten.new("Gakeshita", false, "Tekigun", PARAMS, "Katai"), true, 0, PARAMS)
		fuzai.kogeki = 0
		expect(stepsUntilSeiatsu(fuzai, 50)).toBe(nil)
		expect(fuzai.kyoten.taikyu).toBe(50)
		-- データの兵が残れば（個体が見えないだけでも）、守備のいない減りも起きない
		local nokoru = simOf(Kyoten.new("Gakeshita", false, "Tekigun", PARAMS, "Katai"), true, 0, PARAMS)
		nokoru.shubi = 1
		expect(stepsUntilSeiatsu(nokoru, 50)).toBe(nil)
		expect(nokoru.kyoten.taikyu).toBe(50)
		-- 守る上忍が残る間は A（この試験の毎秒 2）で進み、倒れた後も C（毎秒 3）で進むだけで一度には減らない
		local jonin = simOf(Kyoten.new("Gakeshita", false, "Tekigun", PARAMS, "Katai"), true, 0, PARAMS)
		jonin.joninNaka = 1
		expect(stepsUntilSeiatsu(jonin, 10)).toBe(nil)
		expect(jonin.kyoten.taikyu).toBeNear(48)
		jonin.joninNaka = 0
		expect(stepsUntilSeiatsu(jonin, 1)).toBe(nil)
		expect(jonin.kyoten.taikyu).toBeNear(47.7)
	end
)

test(
	"補充できる拠点は 0.5 秒の待ちで補充し、補充した兵がいる間は守備のいない減りが止まる",
	function()
		-- 予備兵が残る拠点は、守備が 0 になってから 5 回目の更新（0.5 秒）で目標（この試験の 6）まで補充し、制圧しない
		local kano = simOf(Kyoten.new("Gakeshita", false, "Tekigun", PARAMS, "Katai"), false, 60, PARAMS)
		expect(stepsUntilSeiatsu(kano, 50)).toBe(nil)
		expect(kano.shubi).toBe(6)
		expect(kano.yobihei).toBe(54)
		expect(kano.kyoten.gun).toBe("Tekigun")
		-- 補充の待ちの 0.4 秒だけ減り、補充した後は減らない
		expect(kano.kyoten.taikyu).toBeNear(50 - 0.4 * 3)
		-- 最後の予備兵を補充した後、その兵を倒し切っても、残りの耐久は守備のいない減りで減る
		local saigo = simOf(Kyoten.new("Gakeshita", false, "Tekigun", PARAMS, "Katai"), false, 2, PARAMS)
		expect(stepsUntilSeiatsu(saigo, 5)).toBe(nil)
		expect(saigo.shubi).toBe(2)
		expect(saigo.yobihei).toBe(0)
		saigo.shubi = 0
		local before = saigo.kyoten.taikyu
		expect(stepsUntilSeiatsu(saigo, 1)).toBe(nil)
		expect(saigo.kyoten.taikyu).toBeNear(before - 0.3)
	end
)

test(
	"制圧した後は、制圧した軍の拠点として決め直し、攻め手がいなければ減らない",
	function()
		local sim = simOf(Kyoten.new("Gakeshita", false, "Tekigun", PARAMS, "Katai"), true, 0, PARAMS)
		expect(stepsUntilSeiatsu(sim, 1000) ~= nil).toBe(true)
		-- 攻めていた軍は持ち主になり、範囲の中の元の軍の部隊は敗走して消える（攻め手がいない）
		sim.kogeki = 0
		expect(stepsUntilSeiatsu(sim, 20)).toBe(nil)
		expect(sim.kyoten.gun).toBe("Mikatagun")
		expect(sim.kyoten.taikyu).toBe(10)
	end
)

-- 守備の目標 10 と欠員の補充（#134 の PM判断 2026-10-24 JST）。Config.luau の値で、伊賀1の拠点を進める

-- 範囲の中でその拠点の軍の下忍が count 人倒れた（守備の兵数と耐久を撃破の分だけ減らす）。制圧したら true
local function gekiha(sim: Sim, count: number): boolean
	sim.shubi = math.max(sim.shubi - count, 0)
	return Kyoten.damage(sim.kyoten, Kyoten.gekihaDamage(count, sim.params), sim.params)
end

-- 守備 shubi・予備兵 yobihei の伊賀1の拠点（攻める軍が範囲の中にいる）
local function iga1Sim(id: string, honjin: boolean, gun: Gun.Gun, shubi: number, yobihei: number?): Sim
	local sim = simOf(Kyoten.new(id, honjin, gun, nil, "Iga1"), false, yobihei)
	sim.shubi = shubi
	return sim
end

test(
	"両軍の通常拠点と本陣で、守備が 10 から 9 に欠けたら 0.5 秒で 1 を予備兵から足し、補充で耐久は戻らない",
	function()
		for _, case in
			{
				{ id = "Gakeshita", honjin = false, gun = "Tekigun" },
				{ id = "Kawabe", honjin = false, gun = "Mikatagun" },
				{ id = "FumaHonjin", honjin = true, gun = "Tekigun" },
				{ id = "IgaHonjin", honjin = true, gun = "Mikatagun" },
			}
		do
			local sim = iga1Sim(case.id, case.honjin, case.gun :: Gun.Gun, 10, 60)
			local max = sim.kyoten.taikyu
			-- 目標どおりなら何回進めても足さない
			expect(stepsUntilSeiatsu(sim, 10)).toBe(nil)
			expect({ sim.shubi, sim.yobihei }).toEqual({ 10, 60 })
			expect(gekiha(sim, 1)).toBe(false)
			expect(sim.kyoten.taikyu).toBe(max - 1)
			-- 4 回目（0.4 秒）まではまだ 9、5 回目（0.5 秒）で 10 に戻る
			expect(stepsUntilSeiatsu(sim, 4)).toBe(nil)
			expect(sim.shubi).toBe(9)
			expect(stepsUntilSeiatsu(sim, 1)).toBe(nil)
			expect({ case.id, sim.shubi, sim.yobihei }).toEqual({ case.id, 10, 59 })
			expect(sim.kyoten.taikyu).toBe(max - 1)
		end
	end
)

test(
	"複数の欠員は、最初に欠けてから 0.5 秒で不足分をまとめて足す（2 体ずつ・6 体ずつに分けない）",
	function()
		local sim = iga1Sim("Gakeshita", false, "Tekigun", 10, 60)
		gekiha(sim, 3)
		stepsUntilSeiatsu(sim, 2)
		gekiha(sim, 2)
		expect(sim.shubi).toBe(5)
		stepsUntilSeiatsu(sim, 2)
		expect(sim.shubi).toBe(5)
		-- 最初に欠けてから 5 回目の更新（0.5 秒）で 5 をまとめて足す
		stepsUntilSeiatsu(sim, 1)
		expect({ sim.shubi, sim.yobihei }).toEqual({ 10, 55 })
		expect(sim.kyoten.taikyu).toBe(75)
		-- 全部倒れても 0.5 秒で 10 に戻る
		gekiha(sim, 10)
		stepsUntilSeiatsu(sim, 5)
		expect({ sim.shubi, sim.yobihei }).toEqual({ 10, 45 })
	end
)

test(
	"開始時の守備（30・本陣 40）は目標より多いまま始まり、目標を下回ってから補充する",
	function()
		local sim = iga1Sim("Gakeshita", false, "Tekigun", 30, 60)
		gekiha(sim, 20)
		stepsUntilSeiatsu(sim, 10)
		expect({ sim.shubi, sim.yobihei }).toEqual({ 10, 60 })
		gekiha(sim, 1)
		stepsUntilSeiatsu(sim, 5)
		expect({ sim.shubi, sim.yobihei }).toEqual({ 10, 59 })
		local honjin = iga1Sim("FumaHonjin", true, "Tekigun", 40, 80)
		gekiha(honjin, 25)
		stepsUntilSeiatsu(honjin, 10)
		expect({ honjin.shubi, honjin.yobihei }).toEqual({ 15, 80 })
	end
)

test(
	"補充している間も撃破の分だけ耐久が減り、予備兵が残っていても制圧できる（耐久 80 を 1 秒に 2 人の撃破で 40 秒）",
	function()
		local sim = iga1Sim("Gakeshita", false, "Tekigun", 10, 200)
		local tick = Config.Kyoten.TickInterval
		local captured = false
		local byo = 0
		local saisho = math.huge
		for count = 1, 1000 do
			-- 0.5 秒ごとに 1 人ずつ倒す（1 秒に 2 人）
			if count % 5 == 0 then
				captured = gekiha(sim, 1)
			end
			if not captured then
				captured = stepSim(sim)
			end
			saisho = math.min(saisho, sim.shubi)
			if captured then
				byo = count * tick
				break
			end
		end
		expect(captured).toBe(true)
		expect(math.abs(byo - 40) <= 0.5).toBe(true)
		expect(sim.kyoten.gun).toBe("Mikatagun")
		-- 守備は 0 にならず（守備のいない減りは起きず）、撃破の 80 だけで落ちた。予備兵は撃破の分（最後の1人を除く）だけ減った
		expect(saisho >= 9).toBe(true)
		expect(sim.yobihei).toBe(200 - 79)
	end
)

test(
	"予備兵が尽きた拠点と孤立した味方軍の拠点は欠けても補充せず、撃破の分は減り、守備が 0 になれば守備のいない減りで落ちる",
	function()
		-- 予備兵 3 で 5 欠けたら 3 だけ足す。その後は足さない
		local sukunai = iga1Sim("Gakeshita", false, "Tekigun", 10, 3)
		gekiha(sukunai, 5)
		stepsUntilSeiatsu(sukunai, 10)
		expect({ sukunai.shubi, sukunai.yobihei }).toEqual({ 8, 0 })
		gekiha(sukunai, 8)
		expect(sukunai.kyoten.taikyu).toBe(80 - 13)
		-- 守備が 0 になったら C（毎秒 3）で減る
		expect(stepsUntilSeiatsu(sukunai, 10)).toBe(nil)
		expect(sukunai.kyoten.taikyu).toBeNear(80 - 13 - 3)
		-- 孤立した味方軍の拠点は予備兵があっても足さない
		local koritsu = iga1Sim("Kawabe", false, "Mikatagun", 10, 60)
		koritsu.koritsu = true
		gekiha(koritsu, 4)
		stepsUntilSeiatsu(koritsu, 10)
		expect({ koritsu.shubi, koritsu.yobihei }).toEqual({ 6, 60 })
		expect(koritsu.kyoten.taikyu).toBe(60 - 4)
	end
)

test(
	"孤立した敵軍の拠点は、つながっている敵軍の拠点と同じに補充し、守備がいる間は時間では耐久が減らない（本人 2026-11-29）",
	function()
		-- 同じ崖下（敵軍 80）を、つながっている場合と孤立している場合で、同じ撃破と同じ時間だけ進めて比べる
		local function susumeru(koritsu: boolean): Sim
			local sim = iga1Sim("Gakeshita", false, "Tekigun", 10, nil)
			sim.koritsu = koritsu
			gekiha(sim, 4)
			-- 欠けた 4 は 0.5 秒で目標の 10 に戻る
			expect(stepsUntilSeiatsu(sim, 5)).toBe(nil)
			expect(sim.shubi).toBe(10)
			-- 守備を全部倒しても 0.5 秒で 10 に戻り、守備のいない減りは補充までの間だけ
			gekiha(sim, 10)
			expect(stepsUntilSeiatsu(sim, 5)).toBe(nil)
			expect(sim.shubi).toBe(10)
			-- その後は攻める軍が中にいても、30 秒待って耐久は減らない
			local mae = sim.kyoten.taikyu
			expect(stepsUntilSeiatsu(sim, 300)).toBe(nil)
			expect(sim.kyoten.taikyu).toBe(mae)
			return sim
		end
		local tsunagari = susumeru(false)
		local koritsu = susumeru(true)
		expect(koritsu.kyoten.taikyu).toBe(tsunagari.kyoten.taikyu)
		expect({ koritsu.kyoten.gun, koritsu.shubi }).toEqual({ "Tekigun", 10 })
		-- 味方軍の拠点は今までどおり、孤立すると補充されず、守備が 0 になると守備のいない減りで落ちる
		local mikata = iga1Sim("Kawabe", false, "Mikatagun", 10, nil)
		mikata.koritsu = true
		gekiha(mikata, 10)
		expect(mikata.shubi).toBe(0)
		expect(stepsUntilSeiatsu(mikata, 300) ~= nil).toBe(true)
		expect(mikata.kyoten.gun).toBe("Tekigun")
	end
)

-- 倒れた位置と部隊の位置で耐久を減らす拠点を比べる（#134）。向きの無い四角の範囲で、配置の順に並べる
type Hani = { id: string, gun: Gun.Gun, honjin: boolean, cx: number, cz: number, sx: number, sz: number }

local HANI: { Hani } = {
	-- 敵軍の本陣（中心 0,0、100 四方）
	{ id = "Honjin", gun = "Tekigun", honjin = true, cx = 0, cz = 0, sx = 100, sz = 100 },
	-- 敵軍の通常拠点（本陣の南、中心 0,200、60 四方）
	{ id = "Gakeshita", gun = "Tekigun", honjin = false, cx = 0, cz = 200, sx = 60, sz = 60 },
	-- 味方軍の通常拠点（中心 300,0、60 四方）
	{ id = "Monzen", gun = "Mikatagun", honjin = false, cx = 300, cz = 0, sx = 60, sz = 60 },
}

local function gunOf(hani: Hani): Gun.Gun
	return hani.gun
end

local function inside(hani: Hani, x: number, z: number): boolean
	return Mejirushi.insideBounds(x - hani.cx, z - hani.cz, hani.sx, hani.sz)
end

-- gun の軍の下忍が倒れたときに、部隊の位置 butai と倒れた位置 shibo から選ぶ拠点の ID（無ければ "なし"）と位置の種類
local function sakiOf(gun: Gun.Gun, butai: Kyoten.Point, shibo: Kyoten.Point?, shiboIchi: boolean): (string, string)
	local point, ichi = Kyoten.genshoIchi(butai, shibo, shiboIchi)
	local saki = Kyoten.genshoSaki(HANI, gun, point, gunOf, inside)
	return if saki then saki.id else "なし", ichi
end

test(
	"個体が倒れたら倒れた位置で、個体の出ていない減少は部隊の位置で耐久に数える",
	function()
		local butai = { x = 1, z = 2 }
		local shibo = { x = 3, z = 4 }
		local point, ichi = Kyoten.genshoIchi(butai, shibo, true)
		expect(point).toBe(shibo)
		expect(ichi).toBe("Kotai")
		point, ichi = Kyoten.genshoIchi(butai, nil, true)
		expect(point).toBe(butai)
		expect(ichi).toBe("Butai")
		-- 倒れた位置で数えない設定（#134 の前と同じ。比べる用）では、倒れた位置があっても部隊の位置
		point, ichi = Kyoten.genshoIchi(butai, shibo, false)
		expect(point).toBe(butai)
		expect(ichi).toBe("Butai")
	end
)

test(
	"部隊の位置は範囲の中でも、個体が範囲の外で倒れたら、その拠点の耐久は減らない",
	function()
		-- 本陣の中心近くに部隊、首領を狙って範囲の外（北の 70）へ釣り出した個体を倒した
		expect(sakiOf("Tekigun", { x = 0, z = 10 }, { x = 0, z = -70 }, true)).toBe("なし")
		-- 前の数え方では、部隊の位置の本陣の耐久を減らしていた
		expect(sakiOf("Tekigun", { x = 0, z = 10 }, { x = 0, z = -70 }, false)).toBe("Honjin")
	end
)

test(
	"部隊の位置は範囲の外でも、個体が範囲の中で倒れたら、その拠点の耐久が減る",
	function()
		expect(sakiOf("Tekigun", { x = 0, z = -80 }, { x = 10, z = -40 }, true)).toBe("Honjin")
		expect(sakiOf("Tekigun", { x = 0, z = -80 }, { x = 10, z = -40 }, false)).toBe("なし")
	end
)

test("範囲の縁の上で倒れた個体は中に数え、縁を越えたら数えない", function()
	expect(sakiOf("Tekigun", { x = 0, z = 0 }, { x = 50, z = 0 }, true)).toBe("Honjin")
	expect(sakiOf("Tekigun", { x = 0, z = 0 }, { x = 50.01, z = 0 }, true)).toBe("なし")
	expect(sakiOf("Tekigun", { x = 0, z = 0 }, { x = -50, z = 50 }, true)).toBe("Honjin")
end)

test(
	"部隊の位置と別の拠点の範囲で倒れたら、倒れた所の拠点の耐久を減らす（本陣と通常拠点）",
	function()
		-- 本陣の部隊の個体が、南の崖下の範囲まで追ってきて倒れた
		expect(sakiOf("Tekigun", { x = 0, z = 40 }, { x = 0, z = 190 }, true)).toBe("Gakeshita")
		-- 崖下の部隊の個体が、本陣の範囲で倒れた
		expect(sakiOf("Tekigun", { x = 0, z = 200 }, { x = 0, z = 45 }, true)).toBe("Honjin")
	end
)

test(
	"倒れた下忍の軍の拠点だけを数え、相手の軍の拠点の中で倒れても耐久は減らない（両軍）",
	function()
		-- 味方軍の下忍が敵軍の本陣の中で倒れても、敵軍の本陣は減らない
		expect(sakiOf("Mikatagun", { x = 0, z = 0 }, { x = 5, z = 5 }, true)).toBe("なし")
		-- 味方軍の下忍が味方軍の門前の中で倒れたら、門前が減る（部隊の位置は外）
		expect(sakiOf("Mikatagun", { x = 400, z = 0 }, { x = 310, z = 10 }, true)).toBe("Monzen")
		-- 敵軍の下忍が味方軍の門前の中で倒れても、門前は減らない
		expect(sakiOf("Tekigun", { x = 300, z = 0 }, { x = 300, z = 0 }, true)).toBe("なし")
	end
)

test(
	"個体の出ていない遠い交戦と秘計の減少は、倒れた位置で数える設定でも部隊の位置で数える",
	function()
		expect(sakiOf("Tekigun", { x = 0, z = 210 }, nil, true)).toBe("Gakeshita")
		expect(sakiOf("Tekigun", { x = 0, z = 140 }, nil, true)).toBe("なし")
	end
)

-- 所属の拠点兵だけを補充の目標にする（#134 の PM判断 2026-10-24 09:52「通過中の味方軍団を含めて『守備10人』とする判定を改め、
-- その拠点所属の拠点兵を10人の補充目標にする」）。部隊の x が 500 より小さければ範囲の中（潜んでいる伏兵部隊は数えない）

local function butaiOf(id: string, gun: Gun.Gun, heisu: number, naka: boolean, fukuhei: boolean?): Butai.Butai
	return {
		id = id,
		gun = gun,
		position = { x = if naka then 0 else 1000, z = 0 },
		heisu = heisu,
		shiki = 0,
		shikiHosei = 0,
		keiyuten = {},
		fukuhei = fukuhei,
	}
end

local function nakaOf(butai: Butai.Butai): boolean
	return not butai.fukuhei and butai.position.x < 500
end

test(
	"守備の兵数は、所属の拠点兵とほかの部隊に分け、範囲の中の合計も返す（川辺で味方の将の部隊がいる間と去った後）",
	function()
		-- 川辺（味方軍）。拠点兵 ShubiKawabe 3、通る味方将3の部隊 Mikata1 30、攻める敵将1の部隊 Teki1 28
		local list = {
			butaiOf("ShubiKawabe", "Mikatagun", 3, true),
			butaiOf("Mikata1", "Mikatagun", 30, true),
			butaiOf("Teki1", "Tekigun", 28, true),
		}
		expect(Kyoten.shubiFuriwake(list, "Mikatagun", "ShubiKawabe", nakaOf)).toEqual({
			shozoku = 3,
			shozokuAri = true,
			shozokuNaka = true,
			hoka = 30,
			goukei = 33,
		})
		-- Mikata1 が範囲から去った
		list[2] = butaiOf("Mikata1", "Mikatagun", 30, false)
		expect(Kyoten.shubiFuriwake(list, "Mikatagun", "ShubiKawabe", nakaOf)).toEqual({
			shozoku = 3,
			shozokuAri = true,
			shozokuNaka = true,
			hoka = 0,
			goukei = 3,
		})
	end
)

test(
	"所属の部隊は範囲の外（迎え撃ち）でも数え、範囲の中の合計には入れない。所属の無い拠点は 0",
	function()
		local list = {
			butaiOf("Teki4", "Tekigun", 7, false),
			butaiOf("Teki1", "Tekigun", 20, true),
			-- 潜んでいる伏兵部隊は、所属でなければ数えない
			butaiOf("Fukuhei1", "Tekigun", 6, true, true),
		}
		expect(Kyoten.shubiFuriwake(list, "Tekigun", "Teki4", nakaOf)).toEqual({
			shozoku = 7,
			shozokuAri = true,
			shozokuNaka = false,
			hoka = 20,
			goukei = 20,
		})
		-- 所属の部隊がいない（倒れた・制圧の後・開始時から防衛の部隊が無い）
		local nashi = { shozoku = 0, shozokuAri = false, shozokuNaka = false, hoka = 20, goukei = 20 }
		expect(Kyoten.shubiFuriwake(list, "Tekigun", "Teki4Kieta", nakaOf)).toEqual(nashi)
		expect(Kyoten.shubiFuriwake(list, "Tekigun", nil, nakaOf)).toEqual(nashi)
		-- 所属の ID が相手の軍の部隊なら数えない
		expect(Kyoten.shubiFuriwake(list, "Mikatagun", "Teki4", nakaOf)).toEqual({
			shozoku = 0,
			shozokuAri = false,
			shozokuNaka = false,
			hoka = 0,
			goukei = 0,
		})
	end
)

test(
	"開始時の所属の拠点兵は、配置で方針が防衛のその拠点から始まる最初の部隊（伊賀1・試験用ステージ）",
	function()
		expect(Haichi.shozokuButaiOf((Haichi.get("Iga1") :: Haichi.Haichi).butai)).toEqual({
			IgaHonjin = "Mikata2",
			-- 峠のふもとは、カルマの Teki2 が攻略になったので所属の拠点兵が無い（#117 の PM判断追記 2026-11-10。補充の守備で守る）
			FumaHonjin = "Teki3",
			Gakeshita = "Teki4",
			Kawakami = "Teki5",
			Gakeue = "Teki7",
			Chufuku = "Teki8",
			Suigen = "Teki9",
		})
		expect(Haichi.shozokuButaiOf((Haichi.get("Test") :: Haichi.Haichi).butai)).toEqual({
			MikataHonjin = "Mikata2",
			-- 上忍が率いる防衛の部隊も所属の拠点兵（その上忍の軍団の予備兵から補充する。Gundan.luau の所属）
			Higashi = "Teki2",
			TekiHonjin = "Teki3",
		})
		expect(Haichi.shozokuButaiOf({
			{ id = "A", gun = "Tekigun", hoshin = "Koryaku", kyoten = "X" },
			{ id = "B", gun = "Tekigun", hoshin = "Boei", kyoten = "X" },
			{ id = "C", gun = "Tekigun", hoshin = "Boei", kyoten = "X" },
			{ id = "D", gun = "Tekigun", hoshin = "Kyuen", kyoten = "Y" },
		})).toEqual({ X = "B" })
	end
)

-- 開始の直後（全部の部隊が開始時の拠点の中心にいる）に、拠点ごとに補充で使う兵。所属の拠点兵の不足分を、所属の部隊がいなければ
-- 守備を出す軍団（Gundan.hojuMotoOf）の予備兵から作る（GundanService.hojuOf と同じ）。前の決まり（範囲の中の合計で比べる）で
-- 足す拠点も返す
type KaishiHoju = { heisu: number, gundan: string, mae: number, ato: number }

local function kaishiHojuOf(stageId: string): ({ [string]: KaishiHoju }, { [string]: number })
	local haichi = Haichi.get(stageId) :: Haichi.Haichi
	local state = (Gundan.forStage(stageId)) :: Gundan.State
	local shozokuOf = Haichi.shozokuButaiOf(haichi.butai)
	local list: { Butai.Butai } = {}
	for _, item in haichi.butai do
		local butai = butaiOf(item.id, item.gun, Haichi.heisuOf(stageId, item.id) :: number, true)
		butai.kyoten = item.kyoten
		table.insert(list, butai)
	end
	local ima: { [string]: KaishiHoju } = {}
	local mae: { [string]: number } = {}
	for _, kyoten in haichi.kyoten do
		local furiwake = Kyoten.shubiFuriwake(list, kyoten.gun, shozokuOf[kyoten.id], function(butai)
			return butai.kyoten == kyoten.id
		end)
		local wantMae = Kyoten.hojuHeisu(furiwake.goukei, kyoten.honjin)
		if wantMae > 0 then
			mae[kyoten.id] = wantMae
		end
		local want = Kyoten.hojuHeisu(furiwake.shozoku, kyoten.honjin)
		if want > 0 then
			-- 開始時の所属の部隊はどれも目標より多いので、足すのは所属の部隊の無い拠点だけ（守備の部隊を作る）
			expect(furiwake.shozokuAri).toBe(false)
			local moto = Gundan.hojuMotoOf(state, kyoten.id, kyoten.gun) :: Gundan.Gundan
			local yobiheiMae = moto.yobihei
			local moved = Gundan.addButai(state, moto.id, `Shubi{kyoten.id}`, want)
			ima[kyoten.id] = { heisu = moved, gundan = moto.id, mae = yobiheiMae, ato = moto.yobihei }
		end
	end
	return ima, mae
end

test(
	"開始の直後に守備の部隊を作るのは、防衛の部隊の無い拠点で、範囲の中にほかの部隊がいても作る（伊賀1・試験用ステージ）",
	function()
		local yobihei = Kyoten.shubiMax(false) * (1 + Config.Gundan.YobiheiRate)
		local mokuhyo = Kyoten.shubiMokuhyo(false)
		local function kyotenOf(gundan: string): KaishiHoju
			return { heisu = mokuhyo, gundan = gundan, mae = yobihei, ato = yobihei - mokuhyo }
		end
		-- 伊賀1: 門前（味方将3の部隊 Mikata1 が始まる）・竹林（味方将6の部隊 Mikata3 が始まる）・川辺の 3 か所で 10 ずつ、各拠点の守備の
		-- 軍団の予備兵 90 → 80。前の決まりでは門前と竹林は部隊が去るまで作らなかった（去った後に同じ 10 を使う）。
		-- 敵軍の峠のふもとも、攻略のアウン（Teki1）とカルマ（Teki2。#117 の PM判断追記 2026-11-10 で防衛から攻略へ）の部隊だけが
		-- 始まるので 10（守備の軍団の予備兵は敵軍の倍率を掛けた 135 → 125）
		local tekiYobihei = yobihei * Haichi.bairitsuOf("Iga1", "Tekigun")
		local ima, mae = kaishiHojuOf("Iga1")
		expect(ima).toEqual({
			Monzen = kyotenOf("ShubiMonzen"),
			Chikurin = kyotenOf("ShubiChikurin"),
			Kawabe = kyotenOf("ShubiKawabe"),
			Fumoto = { heisu = mokuhyo, gundan = "ShubiFumoto", mae = tekiYobihei, ato = tekiYobihei - mokuhyo },
		})
		expect(mae).toEqual({ Kawabe = mokuhyo })
		-- 試験用ステージ: 西（Mikata1 が始まる）・中央（敵将1の部隊 Teki1 が始まる）で 10 ずつ。前の決まりでは開始の直後は 0
		ima, mae = kaishiHojuOf("Test")
		expect(ima).toEqual({ Nishi = kyotenOf("ShubiNishi"), Chuo = kyotenOf("ShubiChuo") })
		expect(mae).toEqual({})
		-- 伊賀1・敗北確認: 敵軍の峠のふもと・崖下・川上も攻略の上忍の部隊だけが始まるので、6 か所で 10 ずつ
		ima, mae = kaishiHojuOf("Iga1Haiboku")
		expect(ima).toEqual({
			Monzen = kyotenOf("ShubiMonzen"),
			Chikurin = kyotenOf("ShubiChikurin"),
			Kawabe = kyotenOf("ShubiKawabe"),
			Fumoto = kyotenOf("ShubiFumoto"),
			Gakeshita = kyotenOf("ShubiGakeshita"),
			Kawakami = kyotenOf("ShubiKawakami"),
			Gakeue = kyotenOf("ShubiGakeue"),
			Chufuku = kyotenOf("ShubiChufuku"),
			Suigen = kyotenOf("ShubiSuigen"),
		})
		expect(mae).toEqual({
			Chikurin = mokuhyo,
			Kawabe = mokuhyo,
			Gakeue = mokuhyo,
			Chufuku = mokuhyo,
			Suigen = mokuhyo,
		})
	end
)

-- 拠点1つの補充を TickInterval ずつ進める（KyotenService の tick と hoju と同じ順。帳簿は Gundan、待ちは HojuTempo.stepTick の A）。
-- 所属の拠点兵が目標を下回ってから HojuMachi 秒で、不足分を所属の部隊の軍団の予備兵から足し、所属の部隊がいなければ守備を出す
-- 軍団から作る。足した兵数の合計を返す
type HojuSim = {
	state: Gundan.State,
	kyoten: Kyoten.Kyoten,
	list: { Butai.Butai },
	shozoku: string?,
	machi: number,
}

local function stepHojuSim(sim: HojuSim, seconds: number): number
	local dt = Config.Kyoten.TickInterval
	local total = 0
	for _ = 1, math.round(seconds / dt) do
		local furiwake = Kyoten.shubiFuriwake(sim.list, sim.kyoten.gun, sim.shozoku, nakaOf)
		local due, machi = HojuTempo.stepTick(sim.machi, 0, dt, furiwake.shozoku, sim.kyoten.honjin, "A", 0, false)
		sim.machi = machi
		if due then
			local want = Kyoten.hojuHeisu(furiwake.shozoku, sim.kyoten.honjin)
			if furiwake.shozokuAri then
				local moved = Gundan.hoju(sim.state, sim.shozoku :: string, want)
				for _, butai in sim.list do
					if butai.id == sim.shozoku then
						butai.heisu += moved
					end
				end
				total += moved
			else
				local id = `Shubi{sim.kyoten.id}`
				local moto = Gundan.hojuMotoOf(sim.state, sim.kyoten.id, sim.kyoten.gun)
				local moved = if moto then Gundan.addButai(sim.state, moto.id, id, want) else 0
				if moved > 0 then
					table.insert(sim.list, butaiOf(id, sim.kyoten.gun, moved, true))
					sim.shozoku = id
				end
				total += moved
			end
		end
	end
	return total
end

-- 所属の拠点兵 id を戦闘で amount 減らす（帳簿の損耗と、戦場の兵数）
local function sonmoSim(sim: HojuSim, id: string, amount: number)
	Gundan.sonmo(sim.state, id, amount)
	for _, butai in sim.list do
		if butai.id == id then
			butai.heisu -= amount
		end
	end
end

test(
	"ほかの部隊が範囲の中にいても、所属の拠点兵の欠員を 0.5 秒で予備兵から補い、予備兵 0 では止まる（伊賀1の川辺）",
	function()
		local state = (Gundan.forStage("Iga1")) :: Gundan.State
		local gundan = Gundan.get(state, "ShubiKawabe") :: Gundan.Gundan
		local sim: HojuSim = {
			state = state,
			kyoten = Kyoten.new("Kawabe", false, "Mikatagun", nil, "Iga1"),
			list = {
				butaiOf("Mikata1", "Mikatagun", 30, true),
				butaiOf("Teki1", "Tekigun", 28, true),
			},
			shozoku = nil,
			machi = 0,
		}
		-- 開始の直後: Mikata1 がいても ShubiKawabe を 10 で作る（予備兵 90 → 80）
		expect(stepHojuSim(sim, 0.5)).toBe(10)
		expect(sim.shozoku).toBe("ShubiKawabe")
		expect(gundan.yobihei).toBe(80)
		-- 拠点兵が 7 倒れて 3。範囲の中の合計は 33 で目標より多いが、0.5 秒で 7 を足して 10（予備兵 80 → 73）
		sonmoSim(sim, "ShubiKawabe", 7)
		expect(Kyoten.shubiFuriwake(sim.list, "Mikatagun", sim.shozoku, nakaOf).goukei).toBe(33)
		expect(stepHojuSim(sim, 0.4)).toBe(0)
		expect(stepHojuSim(sim, 0.1)).toBe(7)
		expect(gundan.yobihei).toBe(73)
		-- 前の決まり（範囲の中の合計 33 で比べる）なら、10 秒待っても補充しなかった
		local machi = 0
		for _ = 1, 100 do
			local due
			due, machi = Kyoten.stepHoju(machi, Config.Kyoten.TickInterval, 3 + 30, false)
			expect(due).toBe(false)
		end
		-- Mikata1 が去った後も、拠点兵だけで数える（目標にいるので足さない）
		sim.list[1] = butaiOf("Mikata1", "Mikatagun", 30, false)
		expect(stepHojuSim(sim, 2)).toBe(0)
		sonmoSim(sim, "ShubiKawabe", 1)
		expect(stepHojuSim(sim, 0.5)).toBe(1)
		expect(gundan.yobihei).toBe(72)
		-- 予備兵 0 では、欠員があっても足さない（0.5 秒ごとに求め直しても 0）
		Gundan.sonmoYobihei(state, "ShubiKawabe", gundan.yobihei)
		sonmoSim(sim, "ShubiKawabe", 4)
		expect(stepHojuSim(sim, 3)).toBe(0)
		expect(Kyoten.shubiFuriwake(sim.list, "Mikatagun", sim.shozoku, nakaOf).shozoku).toBe(6)
		expect(Kyoten.hojuFunoOf(false, gundan.yobihei)).toBe("Yobihei")
	end
)

test(
	"伊賀1の敵軍の守備は倍率と将の増量で守備の上限より多い 45・90 から始まり、上限で切り落とさず、"
		.. "欠員の補充は目標の 10 まで（崖下の Teki4 と風魔の本陣の Teki3）",
	function()
		local state = (Gundan.forStage("Iga1")) :: Gundan.State
		local cases: { { kyoten: string, honjin: boolean, butai: string, shoki: number } } = {
			{ kyoten = "Gakeshita", honjin = false, butai = "Teki4", shoki = 45 },
			{ kyoten = "FumaHonjin", honjin = true, butai = "Teki3", shoki = 90 },
		}
		for _, case in cases do
			local heisu = Haichi.heisuOf("Iga1", case.butai) :: number
			expect(heisu).toBe(case.shoki)
			expect(heisu > Kyoten.shubiMax(case.honjin)).toBe(true)
			expect(Kyoten.shubiMokuhyo(case.honjin)).toBe(10)
			local gundan = Gundan.get(state, case.butai) :: Gundan.Gundan
			expect(Gundan.genzaiheiOf(gundan)).toBe(case.shoki)
			local yobihei = gundan.yobihei
			local sim: HojuSim = {
				state = state,
				kyoten = Kyoten.new(case.kyoten, case.honjin, "Tekigun", nil, "Iga1"),
				list = { butaiOf(case.butai, "Tekigun", heisu, true) },
				shozoku = case.butai,
				machi = 0,
			}
			-- 開始の直後は目標より多いので足さず、上限を超えた分も減らさない（今の補充 A と、比べる設定の B の足す数はどちらも 0）
			expect(stepHojuSim(sim, 5)).toBe(0)
			expect(sim.list[1].heisu).toBe(case.shoki)
			expect(Kyoten.hojuHeisu(heisu, case.honjin)).toBe(0)
			expect(Kyoten.hojuHeisu(heisu, case.honjin, nil, Config.HojuTempo.Kogeki.Heisu)).toBe(0)
			-- 目標の 10 まで減る間は足さない
			sonmoSim(sim, case.butai, heisu - 10)
			expect(stepHojuSim(sim, 5)).toBe(0)
			-- 目標を 3 下回ったら、0.5 秒で 3 だけ足して 10 にする（開始時の 45・60 へは戻さない）
			sonmoSim(sim, case.butai, 3)
			expect(stepHojuSim(sim, 0.5)).toBe(3)
			expect(sim.list[1].heisu).toBe(10)
			expect(gundan.yobihei).toBe(yobihei - 3)
			expect(Gundan.genzaiheiOf(gundan)).toBe(10)
		end
		expect(#Gundan.kensa(state)).toBe(0)
	end
)

test(
	"制圧の直後は、取った軍の首領の軍団から守備を1回だけ 10 で作り、範囲の中に攻めた部隊がいても二重に使わない（伊賀1の川辺）",
	function()
		local state = (Gundan.forStage("Iga1")) :: Gundan.State
		local kyoten = Kyoten.new("Kawabe", false, "Mikatagun", nil, "Iga1")
		-- 敵軍が川辺を取った。範囲の中の味方軍の守備は敗走し、取った軍の守備は風魔の本陣の首領の軍団 Teki3 から出す
		expect(Kyoten.damage(kyoten, kyoten.taikyu)).toBe(true)
		Gundan.kanraku(state, "Kawabe", "Mikatagun", {})
		local shuryo = Gundan.get(state, "Teki3") :: Gundan.Gundan
		local mae = shuryo.yobihei
		local sim: HojuSim = {
			state = state,
			kyoten = kyoten,
			-- 攻め落とした敵将1の部隊は範囲の中に残る（ほかの部隊）
			list = { butaiOf("Teki1", "Tekigun", 20, true) },
			shozoku = nil,
			machi = 0,
		}
		expect(stepHojuSim(sim, 5)).toBe(10)
		expect(shuryo.yobihei).toBe(mae - 10)
		expect(sim.shozoku).toBe("ShubiKawabe")
		-- 制圧した直後の耐久は満タンで、守備がいるので守備のいない減りは起きない（その場で反転しない）
		expect(kyoten.taikyu).toBe(Kyoten.maxTaikyu(kyoten))
		local goukei = Kyoten.shubiFuriwake(sim.list, kyoten.gun, sim.shozoku, nakaOf).goukei
		expect(goukei).toBe(30)
		expect(HojuTempo.mushubiDamage(goukei, 1, 0, false, 1, HojuTempo.defaultSettei())).toBe(0)
	end
)

test(
	"取り返した拠点の所属の拠点兵は、元の防衛の部隊が生きて担当を続けていればその部隊で、ほかは守備を作る（#134 の PM判断 2026-10-29 13:45）",
	function()
		local teki2 = butaiOf("Teki2", "Tekigun", 30, true)
		-- 敵軍が取り返した: 元の防衛の部隊を所属へ戻す（範囲の外にいても戻す。戻るまで補充しない決まりは今までどおり）
		expect(Kyoten.seiatsuShozokuOf(teki2, "Tekigun", true)).toBe("Teki2")
		expect(Kyoten.seiatsuShozokuOf(butaiOf("Teki2", "Tekigun", 30, false), "Tekigun", true)).toBe("Teki2")
		-- 元の防衛の部隊がいない・兵が尽きた・相手の軍が取った・担当をやめた（方針が防衛でない、担当の拠点が違う）なら作る
		expect(Kyoten.seiatsuShozokuOf(nil, "Tekigun", true)).toBe(nil)
		expect(Kyoten.seiatsuShozokuOf(butaiOf("Teki2", "Tekigun", 0, true), "Tekigun", true)).toBe(nil)
		expect(Kyoten.seiatsuShozokuOf(teki2, "Mikatagun", true)).toBe(nil)
		expect(Kyoten.seiatsuShozokuOf(teki2, "Tekigun", false)).toBe(nil)
	end
)

test(
	"奪回で取り返した拠点は、元の防衛の部隊を所属へ戻して別の 10 を重ねず、欠員はその部隊の軍団の予備兵からだけ足す。"
		.. "予備兵 0 なら足さず、元の防衛の部隊がいなくなれば今までどおり首領の軍団から作る（試験用ステージの東の Teki2・伊賀1の崖下の Teki4）",
	function()
		local mokuhyo = Kyoten.shubiMokuhyo(false)
		local motoOf = Haichi.shozokuButaiOf((Haichi.get("Iga1") :: Haichi.Haichi).butai)
		-- 伊賀1の峠のふもとの Teki2 は攻略になったので（#117 の PM判断追記 2026-11-10）、上忍が率いる防衛の部隊は試験用ステージで見る
		expect(Haichi.shozokuButaiOf((Haichi.get("Test") :: Haichi.Haichi).butai).Higashi).toBe("Teki2")
		expect(motoOf.Gakeshita).toBe("Teki4")

		-- 味方軍が拠点を取り、迎え撃ちに出ていた元の防衛の部隊は範囲の外で残る。敵軍が取り返した（取り返した時は範囲の中）
		local function torikaesu(state: Gundan.State, kyotenId: string, stageId: string?): Kyoten.Kyoten
			local kyoten = Kyoten.new(kyotenId, false, "Tekigun", nil, stageId or "Iga1")
			expect(Kyoten.damage(kyoten, kyoten.taikyu)).toBe(true)
			Gundan.kanraku(state, kyotenId, "Tekigun", {})
			expect(Kyoten.damage(kyoten, kyoten.taikyu)).toBe(true)
			Gundan.kanraku(state, kyotenId, "Mikatagun", {})
			expect(kyoten.gun).toBe("Tekigun")
			return kyoten
		end

		-- 上忍が率いる Teki2（試験用ステージの東）。攻略の Teki1 も範囲の中にいる（通過・共闘のほかの部隊のまま）
		local state = (Gundan.forStage("Test")) :: Gundan.State
		local shuryo = Gundan.get(state, "Teki3") :: Gundan.Gundan
		local teki2 = Gundan.get(state, "Teki2") :: Gundan.Gundan
		local kyoten = torikaesu(state, "Higashi", "Test")
		local heisu = Haichi.heisuOf("Test", "Teki2") :: number
		local list = { butaiOf("Teki2", "Tekigun", heisu, true), butaiOf("Teki1", "Tekigun", 20, true) }
		local sim: HojuSim = {
			state = state,
			kyoten = kyoten,
			list = list,
			shozoku = Kyoten.seiatsuShozokuOf(list[1], kyoten.gun, true),
			machi = 0,
		}
		expect(sim.shozoku).toBe("Teki2")
		local shuryoMae, teki2Mae = shuryo.yobihei, teki2.yobihei
		-- 目標以上の間は何も作らず足さない（前の決まりでは 0.5 秒で首領の軍団から ShubiHigashi を 10 で作った）
		expect(stepHojuSim(sim, 5)).toBe(0)
		expect(#sim.list).toBe(2)
		expect(shuryo.yobihei).toBe(shuryoMae)
		local furiwake = Kyoten.shubiFuriwake(sim.list, kyoten.gun, sim.shozoku, nakaOf)
		expect(furiwake.shozoku).toBe(heisu)
		expect(furiwake.hoka).toBe(20)
		-- 欠員は Teki2 の軍団の予備兵から目標までの不足分だけ（首領の軍団は使わない）
		sonmoSim(sim, "Teki2", heisu - 6)
		expect(stepHojuSim(sim, 0.5)).toBe(mokuhyo - 6)
		expect(teki2.yobihei).toBe(teki2Mae - (mokuhyo - 6))
		expect(shuryo.yobihei).toBe(shuryoMae)
		expect(#sim.list).toBe(2)

		-- 前の決まり（制圧でいつも所属を外す）なら、首領の軍団から 10 を重ねて作った
		local maeState = (Gundan.forStage("Test")) :: Gundan.State
		local maeShuryo = Gundan.get(maeState, "Teki3") :: Gundan.Gundan
		local maeYobihei = maeShuryo.yobihei
		local mae: HojuSim = {
			state = maeState,
			kyoten = torikaesu(maeState, "Higashi", "Test"),
			list = { butaiOf("Teki2", "Tekigun", heisu, true) },
			shozoku = nil,
			machi = 0,
		}
		expect(stepHojuSim(mae, 0.5)).toBe(mokuhyo)
		expect(mae.shozoku).toBe("ShubiHigashi")
		expect(maeShuryo.yobihei).toBe(maeYobihei - mokuhyo)

		-- 上忍のいない Teki4（崖下）。陥落で守備の軍団の予備兵は 0 なので、所属へ戻しても欠員を足さない（予備兵 0 を救わない）
		local state4 = (Gundan.forStage("Iga1")) :: Gundan.State
		local shuryo4 = Gundan.get(state4, "Teki3") :: Gundan.Gundan
		local teki4 = Gundan.get(state4, "Teki4") :: Gundan.Gundan
		local gakeshita = torikaesu(state4, "Gakeshita")
		expect(teki4.yobihei).toBe(0)
		local heisu4 = Haichi.heisuOf("Iga1", "Teki4") :: number
		local list4 = { butaiOf("Teki4", "Tekigun", heisu4, true) }
		local sim4: HojuSim = {
			state = state4,
			kyoten = gakeshita,
			list = list4,
			shozoku = Kyoten.seiatsuShozokuOf(list4[1], gakeshita.gun, true),
			machi = 0,
		}
		expect(sim4.shozoku).toBe("Teki4")
		local shuryo4Mae = shuryo4.yobihei
		sonmoSim(sim4, "Teki4", heisu4 - 5)
		expect(stepHojuSim(sim4, 3)).toBe(0)
		expect(#sim4.list).toBe(1)
		expect(shuryo4.yobihei).toBe(shuryo4Mae)
		expect(Kyoten.shubiFuriwake(sim4.list, gakeshita.gun, sim4.shozoku, nakaOf).shozoku).toBe(5)
		-- Teki4 が倒れきったら、元の防衛の部隊がいないので、今までどおり首領の軍団から守備を作る
		sonmoSim(sim4, "Teki4", 5)
		table.remove(sim4.list, 1)
		expect(stepHojuSim(sim4, 0.5)).toBe(mokuhyo)
		expect(sim4.shozoku).toBe("ShubiGakeshita")
		expect(shuryo4.yobihei).toBe(shuryo4Mae - mokuhyo)
	end
)
