--!strict
local Zoen = require("./Zoen")
local ZoenMachi = require("./ZoenMachi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 待ち始めたときの条件（試験用ステージの、中央を取り返されて東の将へも本陣へも向かえない増援の形）
local function joken(mae: Zoen.MichiJotai, shozoku: boolean?): ZoenMachi.Joken
	return {
		ichi = { x = -3000, z = 200 },
		sho = { x = -2900, z = -80 },
		kyori = 297.3,
		kyoten = nil,
		shoKyoten = "Higashi",
		iwa = { { chiten = "R1", nokosu = true } },
		aite = { "Chuo", "TekiHonjin" },
		mae = mae,
		shozoku = shozoku == true,
	}
end

-- 道の様子の移りを渡す（兵数は省くと 5）
local function utsuri(
	state: ZoenMachi.State,
	butai: string,
	mae: Zoen.MichiJotai,
	ato: Zoen.MichiJotai,
	now: number,
	heisu: number?
): (ZoenMachi.Machi?, ZoenMachi.Machi?)
	return ZoenMachi.utsuri(state, {
		butai = butai,
		gundan = "Mikata1",
		ato = ato,
		now = now,
		heisu = heisu or 5,
		joken = function()
			return joken(mae, true)
		end,
	})
end

-- 道の判断（Zoen.michiHandanOf）の後の道の様子（ZoenService.michiStep の移りと同じ。Henkyaku は部隊を外すので前のまま）
local function atoOf(mae: Zoen.MichiJotai, handan: Zoen.MichiHandan): Zoen.MichiJotai
	if handan == "Hikinaoshi" then
		return "Hashiru"
	elseif handan == "Kikan" or handan == "Matsu" or handan == "KeiroNashi" then
		return handan
	end
	return mae
end

-- 道の判断の入力（岩なし。迂回路・帰る道は渡したものを返す）
local function michiInput(
	jotai: Zoen.MichiJotai,
	shozoku: boolean,
	ukairo: { Zoen.Point }?,
	kikan: Zoen.KikanMichi?
): Zoen.MichiInput
	return {
		position = { x = -3000, z = 200 },
		route = {},
		narabi = {},
		jotai = jotai,
		kikanSaki = nil,
		shozoku = shozoku,
		ukairo = function()
			return ukairo
		end,
		iwaDake = function()
			return false
		end,
		kikan = function()
			return kikan
		end,
	}
end

test(
	"待ち: 解け方は、将へ走るなら岩の手前の待ちは Ukai・その場の待ちは Fukki、ほかは移った先の様子",
	function()
		expect(ZoenMachi.owariOf("Matsu", "Hashiru")).toBe("Ukai")
		expect(ZoenMachi.owariOf("KeiroNashi", "Hashiru")).toBe("Fukki")
		expect(ZoenMachi.owariOf("KeiroNashi", "Kikan")).toBe("Kikan")
		expect(ZoenMachi.owariOf("Matsu", "Kikan")).toBe("Kikan")
		expect(ZoenMachi.owariOf("Matsu", "KeiroNashi")).toBe("KeiroNashi")
		expect(ZoenMachi.owariOf("KeiroNashi", "Matsu")).toBe("Matsu")
		-- 同じ待ちのままなら解けない
		expect(ZoenMachi.owariOf("KeiroNashi", "KeiroNashi")).toBe(nil)
		expect(ZoenMachi.owariOf("Matsu", "Matsu")).toBe(nil)
		expect(ZoenMachi.isMachi("KeiroNashi")).toBe(true)
		expect(ZoenMachi.isMachi("Matsu")).toBe(true)
		expect(ZoenMachi.isMachi("Hashiru")).toBe(false)
		expect(ZoenMachi.isMachi("Kikan")).toBe(false)
	end
)

test(
	"待ち: 所属が変わって将へも帰る拠点へも向かえずに待ち始め、所属が戻って将への道ができたら、待った秒と Fukki を残す",
	function()
		local state = ZoenMachi.new()
		-- 10 秒: 中央を取り返され、将への迂回路も帰る道も無い（岩のためでもない）のでその場で待つ
		local handan = Zoen.michiHandanOf(michiInput("Hashiru", true, nil, nil))
		expect(handan).toBe("KeiroNashi")
		local closed, opened = utsuri(state, "Mikata1Zoen1", "Hashiru", atoOf("Hashiru", handan), 10)
		expect(closed).toBe(nil)
		expect(opened ~= nil).toBe(true)
		expect(ZoenMachi.machiOf(state, "Mikata1Zoen1")).toEqual({
			butai = "Mikata1Zoen1",
			gundan = "Mikata1",
			kind = "KeiroNashi",
			at = 10,
			heisu = 5,
			joken = joken("Hashiru", true),
		})
		-- 待つ間（所属は変わらない・道も無い）は同じ待ちのまま
		handan = Zoen.michiHandanOf(michiInput("KeiroNashi", false, nil, nil))
		expect(handan).toBe("KeiroNashi")
		closed, opened = utsuri(state, "Mikata1Zoen1", "KeiroNashi", atoOf("KeiroNashi", handan), 18)
		expect(closed).toBe(nil)
		expect(opened).toBe(nil)
		-- 25 秒: 中央を取り戻して東の将への道ができた。将へ走り直す
		handan =
			Zoen.michiHandanOf(michiInput("KeiroNashi", true, { { x = -3000, z = 200 }, { x = -2900, z = -80 } }, nil))
		expect(handan).toBe("Hikinaoshi")
		closed, opened = utsuri(state, "Mikata1Zoen1", "KeiroNashi", atoOf("KeiroNashi", handan), 25, 4)
		expect(opened).toBe(nil)
		local machi = closed :: ZoenMachi.Machi
		expect(machi.owari).toBe("Fukki")
		expect(machi.owariAt).toBe(25)
		expect(machi.nokori).toBe(4)
		expect(ZoenMachi.byoOf(machi, 100)).toBe(15)
		expect(ZoenMachi.machiOf(state, "Mikata1Zoen1")).toBe(nil)
		-- 走り出した後に合流しても、閉じた待ちを二重に閉じない
		expect(ZoenMachi.owari(state, "Mikata1Zoen1", "Gouryu", 30, 4)).toBe(nil)
		local matome = ZoenMachi.matomeOf(state, 40)
		expect(matome.KeiroNashi).toEqual({
			kaisu = 1,
			heisu = 5,
			byo = 15,
			saicho = { byo = 15, heisu = 5, butai = "Mikata1Zoen1", gundan = "Mikata1", owari = "Fukki" },
			owari = { Fukki = 1 },
			ima = 0,
			imaHeisu = 0,
			imaSaicho = nil,
		})
		expect(matome.Matsu.kaisu).toBe(0)
	end
)

test(
	"待ち: その場で待つ間に帰る拠点への道ができたら Kikan で閉じ、帰り着いて返しても待ちは増えない",
	function()
		local state = ZoenMachi.new()
		local handan = Zoen.michiHandanOf(michiInput("Hashiru", true, nil, nil))
		utsuri(state, "Mikata1Zoen2", "Hashiru", atoOf("Hashiru", handan), 3)
		-- 11 秒: 味方本陣への道が戻った（将への道は無いまま）。帰り始める
		handan = Zoen.michiHandanOf(michiInput("KeiroNashi", true, nil, {
			kyoten = "MikataHonjin",
			points = { { x = -3000, z = 200 }, { x = -3000, z = 320 } },
			tochaku = false,
		}))
		expect(handan).toBe("Kikan")
		local closed = utsuri(state, "Mikata1Zoen2", "KeiroNashi", atoOf("KeiroNashi", handan), 11)
		local machi = closed :: ZoenMachi.Machi
		expect(machi.owari).toBe("Kikan")
		expect(ZoenMachi.byoOf(machi, 11)).toBe(8)
		-- 帰る間は待ちでない。帰り着いて返却で外しても（ZoenService.forget の Henkyaku）、閉じた待ちは変えない
		local _, opened = utsuri(state, "Mikata1Zoen2", "Kikan", "Kikan", 12)
		expect(opened).toBe(nil)
		expect(ZoenMachi.owari(state, "Mikata1Zoen2", "Henkyaku", 20, 5)).toBe(nil)
		local matome = ZoenMachi.matomeOf(state, 20)
		expect(matome.KeiroNashi.kaisu).toBe(1)
		expect(matome.KeiroNashi.byo).toBe(8)
		expect(matome.KeiroNashi.owari).toEqual({ Kikan = 1 })
	end
)

test(
	"待ち: その場で待ったまま帰る拠点の中に着いていれば Henkyaku で閉じ、そのときの兵数を残す",
	function()
		local state = ZoenMachi.new()
		utsuri(state, "Mikata1Zoen5", "Hashiru", "KeiroNashi", 0)
		local handan = Zoen.michiHandanOf(michiInput("KeiroNashi", true, nil, {
			kyoten = "MikataHonjin",
			points = { { x = -3000, z = 200 } },
			tochaku = true,
		}))
		expect(handan).toBe("Henkyaku")
		-- 返却で外す（ZoenService.forget が部隊を外す前の兵数で閉じる）
		local machi = ZoenMachi.owari(state, "Mikata1Zoen5", "Henkyaku", 6, 3) :: ZoenMachi.Machi
		expect(machi.owari).toBe("Henkyaku")
		expect(machi.nokori).toBe(3)
		expect(ZoenMachi.byoOf(machi, 6)).toBe(6)
	end
)

test(
	"待ち: 岩の手前の待ちから迂回路へ引き直したら Ukai、待ちの種類が替わったら前を閉じて新しい待ちを開く",
	function()
		local state = ZoenMachi.new()
		utsuri(state, "Mikata1Zoen3", "Hashiru", "Matsu", 0)
		-- 4 秒: 岩のためだけでなくなった（帰る道も無い）。岩の手前の待ちを閉じ、その場の待ちを開く
		local closed, opened = utsuri(state, "Mikata1Zoen3", "Matsu", "KeiroNashi", 4)
		expect((closed :: ZoenMachi.Machi).owari).toBe("KeiroNashi")
		expect((closed :: ZoenMachi.Machi).kind).toBe("Matsu")
		expect((opened :: ZoenMachi.Machi).kind).toBe("KeiroNashi")
		expect((opened :: ZoenMachi.Machi).joken.mae).toBe("Matsu")
		-- 9 秒: また岩のためだけになった
		closed, opened = utsuri(state, "Mikata1Zoen3", "KeiroNashi", "Matsu", 9)
		expect((closed :: ZoenMachi.Machi).owari).toBe("Matsu")
		expect((opened :: ZoenMachi.Machi).kind).toBe("Matsu")
		-- 12 秒: 岩が消えて迂回路ができた
		closed, opened = utsuri(state, "Mikata1Zoen3", "Matsu", "Hashiru", 12)
		expect((closed :: ZoenMachi.Machi).owari).toBe("Ukai")
		expect(opened).toBe(nil)
		local matome = ZoenMachi.matomeOf(state, 12)
		expect(matome.Matsu.kaisu).toBe(2)
		expect(matome.Matsu.byo).toBe(7)
		expect(matome.Matsu.owari).toEqual({ KeiroNashi = 1, Ukai = 1 })
		expect(matome.KeiroNashi.kaisu).toBe(1)
		expect(matome.KeiroNashi.byo).toBe(5)
		expect(matome.KeiroNashi.owari).toEqual({ Matsu = 1 })
		expect(#state.kiroku).toBe(3)
	end
)

test("待ち: 待ったまま決着したら Ketchaku で打ち切り、そのときの兵数を添える", function()
	local state = ZoenMachi.new()
	utsuri(state, "Mikata1Zoen4", "Hashiru", "KeiroNashi", 5)
	-- 決着の前のまとめでは、今も待っている待ちが一番長い待ち
	local before = ZoenMachi.matomeOf(state, 35)
	expect(before.KeiroNashi.saicho).toEqual({
		byo = 30,
		heisu = 5,
		butai = "Mikata1Zoen4",
		gundan = "Mikata1",
		owari = nil,
	})
	expect(before.KeiroNashi.ima).toBe(1)
	expect(before.KeiroNashi.imaSaicho).toBe(30)
	expect(ZoenMachi.ketchaku(state, 65, function(butai)
		return if butai == "Mikata1Zoen4" then 3 else nil
	end)).toBe(1)
	local machi = state.kiroku[1]
	expect(machi.owari).toBe("Ketchaku")
	expect(machi.nokori).toBe(3)
	expect(ZoenMachi.byoOf(machi, 999)).toBe(60)
	-- 決着の後は待っている増援が無く、まとめは決着の時の値のまま（時刻が進んでも増えない）
	local after = ZoenMachi.matomeOf(state, 200)
	expect(after.KeiroNashi.byo).toBe(60)
	expect(after.KeiroNashi.ima).toBe(0)
	expect(after.KeiroNashi.saicho).toEqual({
		byo = 60,
		heisu = 5,
		butai = "Mikata1Zoen4",
		gundan = "Mikata1",
		owari = "Ketchaku",
	})
	expect(ZoenMachi.ketchaku(state, 210)).toBe(0)
	expect(ZoenMachi.bunOf(after)).toBe(
		"行き場なし 1 回・5 兵・計 60 秒・最長 60 秒（5 兵・Mikata1Zoen4・Ketchaku）・待機中 0／岩の手前 0 回"
	)
end)

test(
	"待ち: 2つの増援が別々に待つ。片方が合流しても、もう片方は待ったまま数える",
	function()
		local state = ZoenMachi.new()
		utsuri(state, "Mikata1Zoen1", "Hashiru", "KeiroNashi", 0, 5)
		utsuri(state, "Mikata1Zoen2", "Kikan", "KeiroNashi", 3, 4)
		-- 10 秒: 1つ目に将が来て合流した
		local machi = ZoenMachi.owari(state, "Mikata1Zoen1", "Gouryu", 10, 5) :: ZoenMachi.Machi
		expect(machi.owari).toBe("Gouryu")
		expect(ZoenMachi.machiOf(state, "Mikata1Zoen1")).toBe(nil)
		expect((ZoenMachi.machiOf(state, "Mikata1Zoen2") :: ZoenMachi.Machi).at).toBe(3)
		local matome = ZoenMachi.matomeOf(state, 20).KeiroNashi
		expect(matome.kaisu).toBe(2)
		expect(matome.heisu).toBe(9)
		expect(matome.byo).toBe(27)
		expect(matome.ima).toBe(1)
		expect(matome.imaHeisu).toBe(4)
		expect(matome.imaSaicho).toBe(17)
		expect(matome.saicho).toEqual({ byo = 17, heisu = 4, butai = "Mikata1Zoen2", gundan = "Mikata1", owari = nil })
		expect(matome.owari).toEqual({ Gouryu = 1 })
		expect(ZoenMachi.imaOf(state, 20)).toEqual({
			{ butai = "Mikata1Zoen2", gundan = "Mikata1", kind = "KeiroNashi", byo = 17, heisu = 4 },
		})
		expect(ZoenMachi.bunOf(ZoenMachi.matomeOf(state, 20))).toBe(
			"行き場なし 2 回・9 兵・計 27 秒・最長 17 秒（4 兵・Mikata1Zoen2・待機中）・待機中 1（4 兵・最長 17 秒）／岩の手前 0 回"
		)
	end
)

test(
	"待ち: 一番長い待ちは、今待っている待ちが閉じた待ちより長くなれば入れ替わり、閉じた後も残る",
	function()
		local state = ZoenMachi.new()
		utsuri(state, "A", "Hashiru", "KeiroNashi", 0)
		utsuri(state, "A", "KeiroNashi", "Hashiru", 10)
		utsuri(state, "B", "Hashiru", "KeiroNashi", 20, 3)
		-- 25 秒: B はまだ 5 秒
		expect((ZoenMachi.matomeOf(state, 25).KeiroNashi.saicho :: ZoenMachi.Saicho).butai).toBe("A")
		-- 40 秒: B が 20 秒になり、閉じた A（10 秒）を越える
		expect(ZoenMachi.matomeOf(state, 40).KeiroNashi.saicho).toEqual({
			byo = 20,
			heisu = 3,
			butai = "B",
			gundan = "Mikata1",
			owari = nil,
		})
		-- 50 秒: 将が撃破されて B の待ちが解ける
		ZoenMachi.owari(state, "B", "Gekiha", 50, 3)
		-- 60〜70 秒: C の 10 秒は B（30 秒）を越えない
		utsuri(state, "C", "Hashiru", "KeiroNashi", 60)
		utsuri(state, "C", "KeiroNashi", "Kikan", 70)
		local matome = ZoenMachi.matomeOf(state, 80).KeiroNashi
		expect(matome.saicho).toEqual({ byo = 30, heisu = 3, butai = "B", gundan = "Mikata1", owari = "Gekiha" })
		expect(matome.kaisu).toBe(3)
		expect(matome.byo).toBe(50)
		expect(matome.owari).toEqual({ Fukki = 1, Gekiha = 1, Kikan = 1 })
	end
)

test(
	"待ち: 待ちでない移り・同じ待ちのまま・待っていない増援の出来事は記録を変えず、条件も求めない",
	function()
		local state = ZoenMachi.new()
		local called = 0
		local function input(ato: Zoen.MichiJotai, now: number): ZoenMachi.UtsuriInput
			return {
				butai = "Mikata1Zoen1",
				gundan = "Mikata1",
				ato = ato,
				now = now,
				heisu = 5,
				joken = function()
					called += 1
					return joken("Hashiru")
				end,
			}
		end
		local closed, opened = ZoenMachi.utsuri(state, input("Hashiru", 0))
		expect(closed).toBe(nil)
		expect(opened).toBe(nil)
		closed, opened = ZoenMachi.utsuri(state, input("Kikan", 1))
		expect(closed).toBe(nil)
		expect(opened).toBe(nil)
		expect(called).toBe(0)
		ZoenMachi.utsuri(state, input("KeiroNashi", 2))
		closed, opened = ZoenMachi.utsuri(state, input("KeiroNashi", 3))
		expect(closed).toBe(nil)
		expect(opened).toBe(nil)
		-- 条件は待ち始めたときだけ求める
		expect(called).toBe(1)
		expect(ZoenMachi.owari(state, "Mikata1Zoen9", "Haiso", 4)).toBe(nil)
		expect(#state.kiroku).toBe(1)
		expect(ZoenMachi.matomeOf(state, 4).KeiroNashi.kaisu).toBe(1)
		expect(ZoenMachi.bunOf(ZoenMachi.matomeOf(ZoenMachi.new(), 0))).toBe(
			"行き場なし 0 回／岩の手前 0 回"
		)
	end
)

test(
	"待ち: 一覧は上限を超えたら古い閉じた記録から捨て、今待っている記録とまとめは捨てない",
	function()
		local state = ZoenMachi.new(2)
		-- 0 秒から待ったままの D は捨てない
		utsuri(state, "D", "Hashiru", "KeiroNashi", 0)
		for index, butai in { "A", "B", "C" } do
			utsuri(state, butai, "Hashiru", "Matsu", index * 10)
			utsuri(state, butai, "Matsu", "Hashiru", index * 10 + 2)
		end
		expect(#state.kiroku).toBe(2)
		expect(state.kiroku[1].butai).toBe("D")
		expect(state.kiroku[2].butai).toBe("C")
		local matome = ZoenMachi.matomeOf(state, 40)
		expect(matome.Matsu.kaisu).toBe(3)
		expect(matome.Matsu.byo).toBe(6)
		expect(matome.Matsu.owari).toEqual({ Ukai = 3 })
		expect(matome.KeiroNashi.imaSaicho).toBe(40)
	end
)
