--!strict
local Config = require("./Config")
local Gun = require("./Gun")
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
	HojuMachi = 0.5,
	HojuHeisu = 3,
	MushubiGensho = 2,
	TickInterval = 0.1,
	MushubiKankaku = 0.5,
	ShiboIchi = true,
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
	"耐久の上限は全部のステージ（試験用ステージ Test も）で、通常拠点が敵軍 80・味方軍 60、本陣が両軍 120（#134 の PM判断 10/22 15:36・18:41 ごろ）",
	function()
		local count = 0
		for stageId, haichi in Haichi.definitions do
			for _, entry in haichi.kyoten do
				for _, gun in Gun.list do
					local kyoten = Kyoten.new(entry.id, entry.honjin, gun, nil, stageId)
					local jogen = if entry.honjin then 120 elseif gun == "Mikatagun" then 60 else 80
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
			expect(Kyoten.new("TekiHonjin", true, gun).taikyu).toBe(120)
		end
	end
)

test(
	"制圧と取り返しの直後は新しい所属の上限いっぱい（通常拠点は敵→味方 60/60・味方→敵 80/80、本陣 120/120。#134 の PM判断 10/22 15:36・18:41 ごろ）",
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
			-- 本陣はどちらの軍が取っても 120/120
			local fuma = Kyoten.new("FumaHonjin", true, "Tekigun", nil, stageId)
			expect(Kyoten.damage(fuma, 119)).toBe(false)
			expect(jotai(fuma)).toEqual({ "Tekigun", 1, 120 })
			expect(Kyoten.damage(fuma, 1)).toBe(true)
			expect(jotai(fuma)).toEqual({ "Mikatagun", 120, 120 })
			local iga = Kyoten.new("IgaHonjin", true, "Mikatagun", nil, stageId)
			expect(Kyoten.damage(iga, 120)).toBe(true)
			expect(jotai(iga)).toEqual({ "Tekigun", 120, 120 })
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
		expect(Kyoten.damage(tekiHonjin, 120)).toBe(true)
		expect(jotai(tekiHonjin)).toEqual({ "Mikatagun", 120, 120 })
	end
)

test(
	"Kyoten 節は敵軍 80・120、味方軍 60・120 の上限と満耐久の制圧（SeiatsuRate 1）で、ステージと軍の上書き（StageTaikyu）は無い",
	function()
		expect(Config.Kyoten.Taikyu).toEqual({
			Mikatagun = { Kyoten = 60, Honjin = 120 },
			Tekigun = { Kyoten = 80, Honjin = 120 },
		})
		expect(Config.Kyoten.SeiatsuRate).toBe(1)
		expect(next(Config.Kyoten.StageTaikyu)).toBe(nil)
	end
)

test("画面に出す耐久は端数を切り上げ、0 は制圧した瞬間だけ", function()
	expect(Kyoten.displayTaikyu(20)).toBe(20)
	expect(Kyoten.displayTaikyu(19.2)).toBe(20)
	expect(Kyoten.displayTaikyu(0.01)).toBe(1)
	expect(Kyoten.displayTaikyu(0)).toBe(0)
end)

test("守備は上限まで1回に決まった兵数ずつ補充し、上限を超えない", function()
	expect(Kyoten.hojuHeisu(0, false, PARAMS)).toBe(3)
	expect(Kyoten.hojuHeisu(8, false, PARAMS)).toBe(2)
	expect(Kyoten.hojuHeisu(10, false, PARAMS)).toBe(0)
	expect(Kyoten.hojuHeisu(15, false, PARAMS)).toBe(0)
	expect(Kyoten.hojuHeisu(20, true, PARAMS)).toBe(3)
	expect(Kyoten.shubiMax(true, PARAMS)).toBe(25)
end)

test("1回に足す兵数の上限を渡したら、その数まで足し、守備の上限は超えない", function()
	expect(Kyoten.hojuHeisu(0, false, PARAMS, 6)).toBe(6)
	expect(Kyoten.hojuHeisu(6, false, PARAMS, 6)).toBe(4)
	expect(Kyoten.hojuHeisu(10, false, PARAMS, 6)).toBe(0)
	expect(Kyoten.hojuHeisu(20, true, PARAMS, 6)).toBe(5)
	-- 端数は切り捨て、0 以下なら足さない
	expect(Kyoten.hojuHeisu(0, false, PARAMS, 2.5)).toBe(2)
	expect(Kyoten.hojuHeisu(0, false, PARAMS, 0)).toBe(0)
end)

test(
	"守備は 0 になってから HojuMachi 秒で補充し、守備が残る間は数えない（#134 の PM判断 10/21 15:52）",
	function()
		-- 守備がいる間は数えず、前の待ちも捨てる
		expect({ Kyoten.stepHoju(0, 0.1, 5, PARAMS) }).toEqual({ false, 0 })
		expect({ Kyoten.stepHoju(0.4, 0.1, 1, PARAMS) }).toEqual({ false, 0 })
		-- 0 の間は足していき、HojuMachi に届いたら補充して 0 から数え直す
		local machi = 0
		local due = false
		local count = 0
		for _ = 1, 4 do
			due, machi = Kyoten.stepHoju(machi, 0.125, 0, PARAMS)
			count += if due then 1 else 0
		end
		expect(count).toBe(1)
		expect(machi).toBe(0)
		-- 補充の間隔のような長い待ちは無い（1回の間隔が HojuMachi 以上なら、その間隔で補充する）
		expect({ Kyoten.stepHoju(0, 0.5, 0, PARAMS) }).toEqual({ true, 0 })
		expect({ Kyoten.stepHoju(0, 2, 0, PARAMS) }).toEqual({ true, 0 })
		-- 足せなかった（守備が 0 のまま）なら、次も HojuMachi たってから求め直す
		due, machi = Kyoten.stepHoju(0, 0.25, 0, PARAMS)
		expect(due).toBe(false)
		expect(machi).toBe(0.25)
		-- 負の値は 0 とみなす
		expect({ Kyoten.stepHoju(-1, -1, 0, PARAMS) }).toEqual({ false, 0 })
	end
)

test(
	"既定の補充は、守備が 0 になってから 0.5 秒で最大 6 兵（2 兵ずつの長い待ちは無い）",
	function()
		expect(Config.Kyoten.HojuMachi).toBe(0.5)
		expect(Config.Kyoten.HojuHeisu).toBe(6)
		-- 待ちは進める間隔の細かさで数える（0.5 秒の待ちが 1 秒にずれない）
		expect(Config.Kyoten.TickInterval <= Config.Kyoten.HojuMachi / 2).toBe(true)
		-- 守備が 0 の拠点には上限まで 1 回で 6 兵まで足す
		expect(Kyoten.hojuHeisu(0, false)).toBe(6)
		expect(Kyoten.hojuHeisu(0, true)).toBe(6)
		expect(Kyoten.hojuHeisu(27, false)).toBe(3)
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

test("守備を補充できない理由は、孤立なら Koritsu、予備兵が尽きたら Yobihei", function()
	expect(Kyoten.hojuFunoOf(true, 10)).toBe("Koritsu")
	expect(Kyoten.hojuFunoOf(true, nil)).toBe("Koritsu")
	expect(Kyoten.hojuFunoOf(false, 0)).toBe("Yobihei")
	-- 予備兵が残るか、帳簿の外（無償の補充）なら補充できる
	expect(Kyoten.hojuFunoOf(false, 6)).toBe(nil)
	expect(Kyoten.hojuFunoOf(false, nil)).toBe(nil)
end)

-- 拠点を進める1回の更新（KyotenService の tick と同じ順）。孤立していなければ補充の待ちを進め、補充できれば足してから、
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
	if not sim.koritsu then
		due, sim.machi = Kyoten.stepHoju(sim.machi, dt, sim.shubi, sim.params)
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
		-- 兵站の切れた敵軍の通常拠点（80）・予備兵の尽きた敵軍の本陣（120）・兵站の切れた味方軍の通常拠点（60）
		for _, case in
			{
				{ id = "Gakeshita", honjin = false, gun = "Tekigun", koritsu = true, yobihei = 60, max = 80 },
				{ id = "FumaHonjin", honjin = true, gun = "Tekigun", koritsu = false, yobihei = 0, max = 120 },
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
		-- 味方軍が崖下を取った直後（新しい所属の上限いっぱい 60）。取った側の補充は孤立で止まっているとする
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
	"守る者も補充も無い拠点は C の毎秒の減りで落ち、通常の将1人なら味方軍の通常拠点 60 は 20 秒、敵軍の通常拠点 80 は約 27 秒、本陣 120 は 40 秒",
	function()
		local gensho = Config.HojuTempo.Mushubi.Gensho
		expect(Config.HojuTempo.Mushubi.Enabled).toBe(true)
		expect(gensho).toBe(3)
		local tick = Config.Kyoten.TickInterval
		for _, case in
			{
				{ id = "Kawabe", honjin = false, gun = "Mikatagun", byo = 20 },
				{ id = "Gakeshita", honjin = false, gun = "Tekigun", byo = 80 / 3 },
				{ id = "FumaHonjin", honjin = true, gun = "Tekigun", byo = 40 },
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
		-- 首領が残る敵軍の本陣は A（毎秒 1）で 120 秒
		local honjin = simOf(Kyoten.new("FumaHonjin", true, "Tekigun", nil, "Iga1"), true, 0)
		honjin.joninNaka = 1
		local steps = stepsUntilSeiatsu(honjin, 2000) :: number
		expect(math.abs(steps * Config.Kyoten.TickInterval - 120) <= Config.Kyoten.TickInterval + 1e-6).toBe(true)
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
		-- 予備兵が残る拠点は、守備が 0 になってから 5 回目の更新（0.5 秒）で補充し、制圧しない
		local kano = simOf(Kyoten.new("Gakeshita", false, "Tekigun", PARAMS, "Katai"), false, 60, PARAMS)
		expect(stepsUntilSeiatsu(kano, 50)).toBe(nil)
		expect(kano.shubi).toBe(3)
		expect(kano.yobihei).toBe(57)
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
