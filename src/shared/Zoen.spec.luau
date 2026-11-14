--!strict
local Config = require("./Config")
local Gundan = require("./Gundan")
local Haichi = require("./Haichi")
local MichiShoheki = require("./MichiShoheki")
local Rakuseki = require("./Rakuseki")
local Zoen = require("./Zoen")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整しても変わらないよう、テストでは決まった値を使う
local PARAMS: Zoen.Params = {
	Heisu = 5,
	Interval = 5,
	FirstDelay = 0.5,
	Kyori = 54,
	MinKyori = 30,
	GouryuKyori = 12,
	Speed = 24,
	AshiatoKyori = 4,
	KotaiGouryuKyori = 22,
	KotaiMachi = 6,
}

-- 便の判断の入力（省いた値は、率いる兵 20・合流中 0・定員 30・予備兵 60・孤立していない）
local function input(overrides: { [string]: any }): Zoen.PlanInput
	local value: Zoen.PlanInput = {
		now = 0,
		nextAt = nil,
		ledHeisu = 20,
		transit = 0,
		max = 30,
		yobihei = 60,
		koritsu = false,
	}
	for key, item in overrides do
		(value :: any)[key] = item
	end
	return value
end

test(
	"便: 定員まで足りている・予備兵が無い・孤立しているときは出さず、手配を外す",
	function()
		expect(Zoen.plan(input({ ledHeisu = 30 }), PARAMS)).toEqual({ amount = 0, nextAt = nil, riyu = "Mantan" })
		-- 合流中の増援を差し引く（同じ空きに便を重ねない）
		expect(Zoen.plan(input({ ledHeisu = 25, transit = 5, nextAt = 0 }), PARAMS)).toEqual({
			amount = 0,
			nextAt = nil,
			riyu = "Mantan",
		})
		expect(Zoen.plan(input({ yobihei = 0, nextAt = 0 }), PARAMS)).toEqual({
			amount = 0,
			nextAt = nil,
			riyu = "NoYobihei",
		})
		expect(Zoen.plan(input({ koritsu = true, nextAt = 0 }), PARAMS)).toEqual({
			amount = 0,
			nextAt = nil,
			riyu = "Koritsu",
		})
	end
)

test(
	"便: 足りなくなってから Interval 秒で出し、1便は Heisu・定員の空き・予備兵の小さいほう",
	function()
		-- 足りなくなった（手配していない）。Interval 秒後に手配する
		local first = Zoen.plan(input({ now = 10 }), PARAMS)
		expect(first).toEqual({ amount = 0, nextAt = 15, riyu = "Machi" })
		expect(Zoen.plan(input({ now = 14.9, nextAt = first.nextAt }), PARAMS).riyu).toBe("Machi")
		expect(Zoen.plan(input({ now = 15, nextAt = first.nextAt }), PARAMS)).toEqual({
			amount = 5,
			nextAt = 15,
			riyu = "Bin",
		})
		-- 空きが 2 なら 2、予備兵が 3 なら 3
		expect(Zoen.plan(input({ now = 15, nextAt = 15, ledHeisu = 28 }), PARAMS).amount).toBe(2)
		expect(Zoen.plan(input({ now = 15, nextAt = 15, yobihei = 3 }), PARAMS).amount).toBe(3)
		-- 便を出した後の次の便
		expect(Zoen.tsugiOf(15, PARAMS)).toBe(20)
	end
)

test(
	"便: 率いる兵も合流中の増援も 0 なら、0 になってから FirstDelay 秒で最初の便を出す（待っている便も早める）",
	function()
		local zero = Zoen.plan(input({ now = 10, ledHeisu = 0 }), PARAMS)
		expect(zero).toEqual({ amount = 0, nextAt = 10.5, riyu = "Machi" })
		-- 次の間隔で判断し直しても、後ろへずらさない
		expect(Zoen.plan(input({ now = 10.25, ledHeisu = 0, nextAt = zero.nextAt }), PARAMS).nextAt).toBe(10.5)
		expect(Zoen.plan(input({ now = 10.5, ledHeisu = 0, nextAt = zero.nextAt }), PARAMS)).toEqual({
			amount = 5,
			nextAt = 10.5,
			riyu = "Bin",
		})
		-- 5 秒後の便を待っている間に率いる兵が 0 になったら、0.5 秒後に早める
		expect(Zoen.plan(input({ now = 12, ledHeisu = 0, nextAt = 17 }), PARAMS).nextAt).toBe(12.5)
		-- 合流中の増援がいれば 0 ではない（通常の間隔のまま）
		expect(Zoen.plan(input({ now = 12, ledHeisu = 0, transit = 5, nextAt = 17 }), PARAMS).nextAt).toBe(17)
	end
)

test(
	"便を帳簿と合わせて流すと、部隊を失った将は 0.5 秒で最初の増援を受け、5 秒ごとに 5 兵ずつ定員まで立て直し、予備兵の減りと"
		.. "現在兵の増えが一致する（定員を超えず、合流中を二重に数えない）",
	function()
		local state = Gundan.new()
		assert(Gundan.add(state, {
			id = "Teki1",
			gun = "Tekigun",
			kind = "Jonin",
			jonin = "ShikenJonin1",
			saihenMax = 30,
			heisu = { Teki1 = 30 },
			butai = "Teki1",
			yobihei = 60,
		}))
		local gundan = Gundan.get(state, "Teki1") :: Gundan.Gundan
		expect(Gundan.douki(state, "Teki1", 0)).toBe(30)
		expect(Gundan.removeButai(state, "Teki1", "Haiso")).toBe(0)
		expect(gundan.jotai).toBe("Zoen")
		local zanheiryoku = Gundan.zanheiryokuOf(gundan)
		-- 増援は出してから 3 秒（6 回の間隔）で合流するものとし、0.5 秒ごとに判断する
		local nextAt: number? = nil
		local tochaku: { [string]: number } = {}
		local bin = 0
		local binAt: { number } = {}
		local now = 0
		while now <= 40 do
			for id, at in table.clone(tochaku) do
				if now >= at then
					tochaku[id] = nil
					expect(Gundan.gouryu(state, id) ~= nil).toBe(true)
				end
			end
			local led = gundan.butai
			local plan = Zoen.plan({
				now = now,
				nextAt = nextAt,
				ledHeisu = if led then gundan.heisu[led] or 0 else 0,
				transit = Gundan.zoenHeisuOf(gundan),
				max = gundan.saihenMax,
				yobihei = gundan.yobihei,
				koritsu = false,
			}, PARAMS)
			nextAt = plan.nextAt
			if plan.riyu == "Bin" then
				bin += 1
				local id = `Teki1Zoen{bin}`
				local before = gundan.yobihei
				expect(Gundan.zoen(state, "Teki1", id, plan.amount)).toBe(plan.amount)
				expect(before - gundan.yobihei).toBe(plan.amount)
				tochaku[id] = now + 3
				table.insert(binAt, now)
				nextAt = Zoen.tsugiOf(now, PARAMS)
			end
			-- 率いる兵と合流中の増援の和は定員を超えず、残兵力は変わらない
			local led2 = gundan.butai
			local genzai = (if led2 then gundan.heisu[led2] or 0 else 0) + Gundan.zoenHeisuOf(gundan)
			expect(genzai <= gundan.saihenMax).toBe(true)
			expect(Gundan.zanheiryokuOf(gundan)).toBe(zanheiryoku)
			expect(#Gundan.kensa(state)).toBe(0)
			now += 0.5
		end
		-- 最初の便は 0.5 秒、その後は 5 秒ごと。6 便で定員の 30
		expect(binAt).toEqual({ 0.5, 5.5, 10.5, 15.5, 20.5, 25.5 })
		expect(gundan.jotai).toBe("Kenzai")
		expect(gundan.heisu).toEqual({ Teki1 = 30 })
		expect(gundan.yobihei).toBe(30)
	end
)

test(
	"伊賀1の敵将1（#117 の PM判断 2026-11-04 09:02 の後）: 配置 68・予備 136 で始まり、損耗の後の増援は定員の新しい開始時の"
		.. "兵数 68 まで立て直して止まり、予備兵の減りと現在兵の増えが一致して、敵軍の総兵力は 1692 から損耗の分だけ減る"
		.. "（予備兵にもう一度倍率を掛けず、無償の兵も足さない）",
	function()
		local state = (Gundan.forStage("Iga1")) :: Gundan.State
		-- 全軍団を数える総兵力で確かめる（拠点の兵を切り離す間は上忍の軍団だけ。Gundan.spec）
		state.kyotenMugen = false
		local gundan = Gundan.get(state, "Teki1") :: Gundan.Gundan
		local function tekigun(): number
			return Gundan.soheiryokuOf(state, "Tekigun")
		end
		expect(gundan.saihenMax).toBe(68)
		expect(gundan.heisu).toEqual({ Teki1 = 68 })
		expect(gundan.yobihei).toBe(136)
		expect(tekigun()).toBe(1692)
		-- 便を帳簿と合わせて seconds 秒流す（0.5 秒ごとに判断し、出してから 3 秒で合流する）。出した便の数を返す
		local bin = 0
		local function nagasu(seconds: number): number
			local count = 0
			local nextAt: number? = nil
			local tochaku: { [string]: number } = {}
			local zanheiryoku = Gundan.zanheiryokuOf(gundan)
			local now = 0
			while now <= seconds do
				for id, at in table.clone(tochaku) do
					if now >= at then
						tochaku[id] = nil
						expect(Gundan.gouryu(state, id) ~= nil).toBe(true)
					end
				end
				local led = gundan.butai
				local plan = Zoen.plan({
					now = now,
					nextAt = nextAt,
					ledHeisu = if led then gundan.heisu[led] or 0 else 0,
					transit = Gundan.zoenHeisuOf(gundan),
					max = gundan.saihenMax,
					yobihei = gundan.yobihei,
					koritsu = false,
				}, PARAMS)
				nextAt = plan.nextAt
				if plan.riyu == "Bin" then
					bin += 1
					count += 1
					local id = `Teki1Zoen{bin}`
					local before = gundan.yobihei
					expect(Gundan.zoen(state, "Teki1", id, plan.amount)).toBe(plan.amount)
					expect(before - gundan.yobihei).toBe(plan.amount)
					tochaku[id] = now + 3
					nextAt = Zoen.tsugiOf(now, PARAMS)
				end
				-- 率いる兵と合流中の増援の和は定員の 68 を超えず、残兵力は変わらない
				local led2 = gundan.butai
				local genzai = (if led2 then gundan.heisu[led2] or 0 else 0) + Gundan.zoenHeisuOf(gundan)
				expect(genzai <= gundan.saihenMax).toBe(true)
				expect(Gundan.zanheiryokuOf(gundan)).toBe(zanheiryoku)
				expect(#Gundan.kensa(state)).toBe(0)
				now += 0.5
			end
			return count
		end
		-- 交戦で 20 減って 48。総兵力は損耗の 20 だけ減る
		expect(Gundan.douki(state, "Teki1", 48)).toBe(20)
		expect(tekigun()).toBe(1672)
		-- 5 兵ずつ 4 便で 68 に戻り（倍率前の定員 45 で止まらない）、定員に届いたら便を出さない
		expect(nagasu(40)).toBe(4)
		expect(gundan.heisu).toEqual({ Teki1 = 68 })
		expect(gundan.yobihei).toBe(116)
		expect(tekigun()).toBe(1672)
		expect(Zoen.plan(input({ ledHeisu = 68, max = gundan.saihenMax, yobihei = gundan.yobihei }), PARAMS).riyu).toBe(
			"Mantan"
		)
		-- 部隊を失っても補充へ帰らず、予備兵 116 から 14 便で 68 まで立て直し、予備兵は 48 残る
		expect(Gundan.douki(state, "Teki1", 0)).toBe(68)
		expect(Gundan.removeButai(state, "Teki1", "Haiso")).toBe(0)
		expect(gundan.jotai).toBe("Zoen")
		expect(tekigun()).toBe(1604)
		expect(nagasu(100)).toBe(14)
		expect(gundan.jotai).toBe("Kenzai")
		expect(Gundan.genzaiheiOf(gundan)).toBe(68)
		expect(gundan.yobihei).toBe(48)
		-- 開始時の 1692 から損耗の合計（交戦の 20 + 68）を引いた数が今の総兵力
		expect(Gundan.gunSonmoOf(state, "Tekigun").Sento).toBe(88)
		expect(Gundan.shokiOf(state, "Tekigun")).toBe(1692)
		expect(tekigun()).toBe(1604)
	end
)

test(
	"#181 の 19/20 の兵 1 の便（PM判断 2026-10-24 17:45 の確認条件「合流の兵力移管が一度だけ」）: ZoenService と同じ順（便を出す"
		.. " Gundan.zoen → 間隔の初めの douki → Gundan.gouryu → 増援の部隊を戦場から外す返却）で流すと、予備兵は便を出したときに"
		.. "1回だけ減り、将の部隊の兵は合流で1回だけ増える。合流の後の返却・二度目の合流・douki では予備兵にも将の部隊にも戻らず、"
		.. "定員まで足りているので次の便を出さない",
	function()
		local state = Gundan.new()
		assert(Gundan.add(state, {
			id = "Mikata1",
			gun = "Mikatagun",
			kind = "Jonin",
			jonin = "ShikenJonin3",
			saihenMax = 30,
			heisu = { Mikata1 = 30 },
			butai = "Mikata1",
			yobihei = 60,
		}))
		local gundan = Gundan.get(state, "Mikata1") :: Gundan.Gundan
		-- 将の部隊の見えている兵が 1 人倒れた（戦場の兵数 29 に合わせて損耗 1）。定員の空き 1 なので便は 1 兵
		expect(Gundan.douki(state, "Mikata1", 29)).toBe(1)
		local zanheiryoku = Gundan.zanheiryokuOf(gundan)
		local first = Zoen.plan(input({ now = 0, ledHeisu = 29 }), PARAMS)
		local bin = Zoen.plan(input({ now = 5, nextAt = first.nextAt, ledHeisu = 29 }), PARAMS)
		expect(bin).toEqual({ amount = 1, nextAt = 5, riyu = "Bin" })
		expect(Gundan.zoen(state, "Mikata1", "Mikata1Zoen1", bin.amount)).toBe(1)
		expect(gundan.yobihei).toBe(59)
		expect(Gundan.zoenHeisuOf(gundan)).toBe(1)
		-- 走る間は合流中の増援を差し引くので、同じ空きに便を重ねない。将の部隊の兵数に先取りしない
		expect(
			Zoen.plan(
				input({ now = 10, nextAt = Zoen.tsugiOf(5, PARAMS), ledHeisu = 29, transit = 1, yobihei = 59 }),
				PARAMS
			).riyu
		).toBe("Mantan")
		expect(gundan.heisu.Mikata1).toBe(29)
		-- 合流する間隔の初めの douki（戦場の兵数と帳簿が同じなので損耗も問題も無い）
		expect({ Gundan.douki(state, "Mikata1Zoen1", 1) }).toEqual({ 0 })
		expect({ Gundan.douki(state, "Mikata1", 29) }).toEqual({ 0 })
		expect(Gundan.gouryu(state, "Mikata1Zoen1")).toEqual({
			butai = "Mikata1",
			zoen = "Mikata1Zoen1",
			amount = 1,
			created = false,
		})
		expect(gundan.heisu).toEqual({ Mikata1 = 30 })
		expect(Gundan.zoenHeisuOf(gundan)).toBe(0)
		-- 増援の部隊はもう帳簿に無い。戦場から外す ButaiService.remove の前の関数（GundanService の onRemoving）は帳簿に無い部隊を
		-- 何もせずに通し、Gundan.removeButai を呼んでも 0 で、予備兵へ戻らない（返却で二重に戻さない）
		expect(Gundan.ofButai(state, "Mikata1Zoen1")).toBe(nil)
		expect(Gundan.removeButai(state, "Mikata1Zoen1", "Henkyaku")).toBe(0)
		expect(gundan.yobihei).toBe(59)
		-- 二度目の合流は無く、将の部隊は 30 のまま
		expect(Gundan.gouryu(state, "Mikata1Zoen1")).toBe(nil)
		expect(gundan.heisu).toEqual({ Mikata1 = 30 })
		-- 合流で戦場の将の部隊の兵数も 1 だけ増やす（ButaiService.changeHeisu）ので、次の間隔の douki で損耗にも問題にもならない
		expect({ Gundan.douki(state, "Mikata1", 30) }).toEqual({ 0 })
		expect(Zoen.plan(input({ now = 15, ledHeisu = 30, yobihei = 59 }), PARAMS).riyu).toBe("Mantan")
		expect(Gundan.zanheiryokuOf(gundan)).toBe(zanheiryoku)
		expect(Gundan.genzaiheiOf(gundan)).toBe(30)
		expect(#Gundan.kensa(state)).toBe(0)
	end
)

-- 再起の帳簿（Gundan 節。Config.luau の値を調整しても変わらないよう決まった値。損耗は最大 10、待ちは 45 秒）
local GUNDAN_PARAMS: Gundan.Params = {
	YobiheiRate = 2,
	KyotenHojuMugen = false,
	SaihenInterval = 5,
	SaihenHeisu = 5,
	SaikiDelay = 45,
	SaikiSonmo = 10,
	SaikiHealth = 1,
	ChudanKikenTime = 10,
	IdoKyori = 2,
	SeiatsuSaisetsuzoku = { Enabled = false },
}

-- 敵軍の上忍の軍団 Teki1（部隊 Teki1 が 30・予備兵 yobihei）だけの帳簿
local function saikiState(yobihei: number): Gundan.State
	local state = Gundan.new()
	assert(Gundan.add(state, {
		id = "Teki1",
		gun = "Tekigun",
		kind = "Jonin",
		jonin = "ShikenJonin1",
		saihenMax = 30,
		heisu = { Teki1 = 30 },
		butai = "Teki1",
		yobihei = yobihei,
	}))
	return state
end

-- 便の判断と帳簿を from から to まで 0.5 秒ごとに流し（増援は出してから 3 秒で合流するものとする）、出した便の時刻と兵数を返す。
-- 増援の部隊 ID は出した時刻から付ける（流し直しても重ねない）。間隔ごとに、率いる兵と合流中の増援の和が定員を超えず、残兵力が
-- 変わらず、検査に問題が無いことを確かめる
local function nagasu(
	state: Gundan.State,
	gundanId: string,
	from: number,
	to: number
): { { at: number, amount: number } }
	local gundan = Gundan.get(state, gundanId) :: Gundan.Gundan
	local zanheiryoku = Gundan.zanheiryokuOf(gundan)
	local nextAt: number? = nil
	local tochaku: { [string]: number } = {}
	local bin: { { at: number, amount: number } } = {}
	local now = from
	while now <= to do
		for id, at in table.clone(tochaku) do
			if now >= at then
				tochaku[id] = nil
				expect(Gundan.gouryu(state, id) ~= nil).toBe(true)
			end
		end
		local led = gundan.butai
		local plan = Zoen.plan({
			now = now,
			nextAt = nextAt,
			ledHeisu = if led then gundan.heisu[led] or 0 else 0,
			transit = Gundan.zoenHeisuOf(gundan),
			max = gundan.saihenMax,
			yobihei = gundan.yobihei,
			koritsu = false,
		}, PARAMS)
		nextAt = plan.nextAt
		if plan.riyu == "Bin" then
			local id = `{gundanId}Zoen{math.round(now * 10)}`
			expect(Gundan.zoen(state, gundanId, id, plan.amount)).toBe(plan.amount)
			tochaku[id] = now + 3
			table.insert(bin, { at = now, amount = plan.amount })
			nextAt = Zoen.tsugiOf(now, PARAMS)
		end
		local led2 = gundan.butai
		local genzai = (if led2 then gundan.heisu[led2] or 0 else 0) + Gundan.zoenHeisuOf(gundan)
		expect(genzai <= gundan.saihenMax).toBe(true)
		expect(Gundan.zanheiryokuOf(gundan)).toBe(zanheiryoku)
		expect(#Gundan.kensa(state)).toBe(0)
		now += 0.5
	end
	return bin
end

test(
	"再起（#181 の PM判断 2026-10-23 20:00「再起後も自然増援へ統一」）: 再起前の予備兵 1・10 は再起の損耗で 0 になって突撃し、"
		.. "増援を出さない。11・40 は増援に移り、残った予備兵を 0.5 秒後から 5 秒ごとに 5 兵まで送る。上忍なしで残った部隊は"
		.. "率いる兵にも合流中にも数えず、総兵力は再起の損耗の分だけ減る",
	function()
		local cases = {
			{ yobihei = 1, sonmo = 1, jotai = "Totsugeki", owari = "Totsugeki", bin = {}, led = 0 },
			{ yobihei = 10, sonmo = 10, jotai = "Totsugeki", owari = "Totsugeki", bin = {}, led = 0 },
			{
				yobihei = 11,
				sonmo = 10,
				jotai = "Zoen",
				owari = "Kenzai",
				bin = { { at = 45.5, amount = 1 } },
				led = 1,
			},
			{
				yobihei = 40,
				sonmo = 10,
				jotai = "Zoen",
				owari = "Kenzai",
				bin = {
					{ at = 45.5, amount = 5 },
					{ at = 50.5, amount = 5 },
					{ at = 55.5, amount = 5 },
					{ at = 60.5, amount = 5 },
					{ at = 65.5, amount = 5 },
					{ at = 70.5, amount = 5 },
				},
				led = 30,
			},
		}
		for _, case in cases do
			local state = saikiState(case.yobihei)
			local gundan = Gundan.get(state, "Teki1") :: Gundan.Gundan
			local before = Gundan.soheiryokuOf(state, "Tekigun")
			expect(Gundan.gekiha(state, "Teki1", 0)).toBe("Saikimachi")
			expect(Gundan.saiki(state, "Teki1", "Fumoto", 45, nil, GUNDAN_PARAMS)).toBe(1)
			expect(gundan.sonmo.Saiki).toBe(case.sonmo)
			expect(gundan.yobihei).toBe(case.yobihei - case.sonmo)
			expect(gundan.jotai).toBe(case.jotai)
			expect(gundan.saihensaki).toBe(nil)
			expect(Gundan.soheiryokuOf(state, "Tekigun")).toBe(before - case.sonmo)
			expect(nagasu(state, "Teki1", 45, 90)).toEqual(case.bin)
			expect(gundan.jotai).toBe(case.owari)
			-- 上忍なしで残った部隊は 30 のまま（合流させない）。増援で作った部隊は別の部隊
			expect(gundan.heisu.Teki1).toBe(30)
			local led = gundan.butai
			expect(led == "Teki1").toBe(false)
			expect(if led then gundan.heisu[led] else 0).toBe(case.led)
			expect(gundan.yobihei).toBe(case.yobihei - case.sonmo - case.led)
			expect(Gundan.soheiryokuOf(state, "Tekigun")).toBe(before - case.sonmo)
			expect(#Gundan.kensa(state)).toBe(0)
		end
	end
)

test(
	"再起を重ねても、合流する前だった増援と上忍なしで残った部隊を複製・二重加算せず、予備兵が尽きたら再起しない（無限再起なし）",
	function()
		local state = saikiState(40)
		local gundan = Gundan.get(state, "Teki1") :: Gundan.Gundan
		local before = Gundan.soheiryokuOf(state, "Tekigun")
		expect(Gundan.gekiha(state, "Teki1", 0)).toBe("Saikimachi")
		expect(Gundan.saiki(state, "Teki1", "Fumoto", 45, nil, GUNDAN_PARAMS)).toBe(1)
		-- 最初の便が走っている間に、再起した上忍がまた倒れる
		expect(nagasu(state, "Teki1", 45, 46)).toEqual({ { at = 45.5, amount = 5 } })
		expect(Gundan.zoenHeisuOf(gundan)).toBe(5)
		expect(Gundan.gekiha(state, "Teki1", 46)).toBe("Saikimachi")
		expect(Gundan.zoenListOf(gundan)).toEqual({})
		expect(gundan.heisu.Teki1Zoen455).toBe(5)
		-- 2回目の再起。前の増援は合流中に数えず、残った予備兵 15 だけを送る
		expect(Gundan.saiki(state, "Teki1", "Fumoto", 91, nil, GUNDAN_PARAMS)).toBe(1)
		expect(gundan.yobihei).toBe(15)
		expect(Gundan.zoenHeisuOf(gundan)).toBe(0)
		expect(nagasu(state, "Teki1", 91, 120)).toEqual({
			{ at = 91.5, amount = 5 },
			{ at = 96.5, amount = 5 },
			{ at = 101.5, amount = 5 },
		})
		expect(Gundan.gouryu(state, "Teki1Zoen455")).toBe(nil)
		expect(gundan.heisu).toEqual({ Teki1 = 30, Teki1Zoen455 = 5, Teki1Saihen1 = 15 })
		expect(gundan.yobihei).toBe(0)
		expect(gundan.sonmo.Saiki).toBe(20)
		expect(Gundan.soheiryokuOf(state, "Tekigun")).toBe(before - 20)
		-- 予備兵が尽きたので、3回目は再起しない
		expect(Gundan.gekiha(state, "Teki1", 130)).toBe("Saikimachi")
		expect(select(2, Gundan.saiki(state, "Teki1", "Fumoto", 175, nil, GUNDAN_PARAMS))).toBe("NoYobihei")
		expect(gundan.saikiCount).toBe(2)
		expect(#Gundan.kensa(state)).toBe(0)
	end
)

test(
	"出す位置: 将から本陣へ戻る道筋に沿って Kyori 進んだ点に出し、通った点を逆にたどって将へ走る",
	function()
		-- 将 (0, 0) から東へ 30、そこから北へ 100 の道筋。54 進んだ点は (30, 24)
		local points = { { x = 0, z = 0 }, { x = 30, z = 0 }, { x = 30, z = 100 } }
		local shutsugen = Zoen.shutsugenOf(points, PARAMS) :: Zoen.Shutsugen
		expect(shutsugen.position).toEqual({ x = 30, z = 24 })
		expect(shutsugen.keiyuten).toEqual({ { x = 30, z = 0 } })
		expect(shutsugen.mokutekichi).toEqual({ x = 0, z = 0 })
		-- 1区間目の中なら経由点は無い
		local straight = Zoen.shutsugenOf({ { x = 0, z = 0 }, { x = 100, z = 0 } }, PARAMS) :: Zoen.Shutsugen
		expect(straight.position).toEqual({ x = 54, z = 0 })
		expect(straight.keiyuten).toEqual({})
		-- 道筋が Kyori より短ければ終わりの点に出す（将からまっすぐ MinKyori 以上離れていれば）
		local short =
			Zoen.shutsugenOf({ { x = 0, z = 0 }, { x = 20, z = 0 }, { x = 40, z = 0 } }, PARAMS) :: Zoen.Shutsugen
		expect(short.position).toEqual({ x = 40, z = 0 })
		expect(short.keiyuten).toEqual({ { x = 20, z = 0 } })
	end
)

test(
	"出す位置: 道筋が無いか、将からまっすぐ MinKyori より近い位置には出さない（足元に湧かせない）",
	function()
		expect(Zoen.shutsugenOf({}, PARAMS)).toBe(nil)
		expect(Zoen.shutsugenOf({ { x = 0, z = 0 } }, PARAMS)).toBe(nil)
		expect(Zoen.shutsugenOf({ { x = 0, z = 0 }, { x = 25, z = 0 } }, PARAMS)).toBe(nil)
		-- 折り返す道筋で、道のりは 54 でも将から 14 ほどしか離れない（(10, 10) に出ることになる）
		local back = { { x = 0, z = 0 }, { x = 27, z = 0 }, { x = 27, z = 10 }, { x = 0, z = 10 } }
		expect(Zoen.shutsugenOf(back, PARAMS)).toBe(nil)
	end
)

test(
	"追いかけ: 将が AshiatoKyori 以上動いたら、前の目的地を経由点に足して将の今の位置を目指し、動かなければ変えない",
	function()
		local ashiato = { x = 0, z = 0 }
		expect(Zoen.oikake({ { x = 30, z = 0 } }, ashiato, ashiato, { x = 3, z = 0 }, PARAMS)).toBe(nil)
		local route = Zoen.oikake({ { x = 30, z = 0 } }, ashiato, ashiato, { x = 0, z = -10 }, PARAMS) :: Zoen.Oikake
		expect(route.keiyuten).toEqual({ { x = 30, z = 0 }, { x = 0, z = 0 } })
		expect(route.mokutekichi).toEqual({ x = 0, z = -10 })
		expect(route.ashiato).toEqual({ x = 0, z = -10 })
		-- 前の跡に着いて止まっていれば、そこから将の今の位置へ
		local arrived = Zoen.oikake({}, nil, ashiato, { x = 0, z = -10 }, PARAMS) :: Zoen.Oikake
		expect(arrived.keiyuten).toEqual({})
		expect(arrived.mokutekichi).toEqual({ x = 0, z = -10 })
	end
)

test("合流: 将の位置から GouryuKyori の内で合流する", function()
	expect(Zoen.isGouryu({ x = 0, z = 12 }, { x = 0, z = 0 }, PARAMS)).toBe(true)
	expect(Zoen.isGouryu({ x = 0, z = 12.1 }, { x = 0, z = 0 }, PARAMS)).toBe(false)
end)

test(
	"合流: データが合流の距離に入っても、見えている兵が将から KotaiGouryuKyori より遠ければ待ち、近づいたら合流する。"
		.. "KotaiMachi 秒待ったら遠い兵を残して合流する（#181 の PM判断 2026-10-23 朝）",
	function()
		local target = { x = 0, z = 0 }
		local function gouryu(
			position: Zoen.Point,
			kotai: { Zoen.Point },
			tochakuAt: number?,
			now: number,
			kotaiMachi: boolean?
		): (boolean, Zoen.GouryuRiyu)
			return Zoen.gouryuOf({
				position = position,
				target = target,
				kotai = kotai,
				tochakuAt = tochakuAt,
				now = now,
				kotaiMachi = kotaiMachi,
			}, PARAMS)
		end
		-- データがまだ遠い
		local ok, riyu = gouryu({ x = 0, z = 30 }, {}, nil, 0)
		expect(ok).toBe(false)
		expect(riyu).toBe("Tochu")
		-- 個体が出ていなければ（プレイヤーから遠い）、データの位置だけで合流する
		ok, riyu = gouryu({ x = 0, z = 10 }, {}, 0, 0)
		expect(ok).toBe(true)
		expect(riyu).toBe("Gouryu")
		-- 見えている兵の1人が 30 後ろにいる間は待つ
		local kotai = { { x = 0, z = 8 }, { x = 5, z = 12 }, { x = 0, z = 30 } }
		ok, riyu = gouryu({ x = 0, z = 10 }, kotai, 0, 2)
		expect(ok).toBe(false)
		expect(riyu).toBe("KotaiMachi")
		expect(Zoen.kotaiKyoriOf(kotai, target)).toBe(30)
		-- その兵が 22 の内に来たら合流する
		kotai[3] = { x = 0, z = 22 }
		ok, riyu = gouryu({ x = 0, z = 10 }, kotai, 0, 3)
		expect(ok).toBe(true)
		expect(riyu).toBe("Gouryu")
		-- 待つ秒数の上限を過ぎたら、遠い兵を残して合流する
		kotai[3] = { x = 0, z = 60 }
		ok, riyu = gouryu({ x = 0, z = 10 }, kotai, 0, 5.9)
		expect(ok).toBe(false)
		ok, riyu = gouryu({ x = 0, z = 10 }, kotai, 0, 6)
		expect(ok).toBe(true)
		expect(riyu).toBe("Machikiri")
		-- 見えている兵を待たない比べる設定では、データの位置だけで合流する
		ok, riyu = gouryu({ x = 0, z = 10 }, kotai, 0, 0, false)
		expect(ok).toBe(true)
		expect(riyu).toBe("Gouryu")
		expect(Zoen.kotaiKyoriOf({}, target)).toBe(nil)
	end
)

test(
	"走る間の狙い: 合流する前の増援の部隊の個体は、合流を優先する間（既定）は狙いを抑え、増援の部隊でない個体（合流した後）と、"
		.. "前の決まりと比べる設定では抑えない（敵味方で同じ決まり）",
	function()
		expect(Zoen.neraiOsaeOf("ShikenJonin1", true)).toBe(true)
		expect(Zoen.neraiOsaeOf("ShikenJonin3", true)).toBe(true)
		-- 合流して将の部隊の個体になった（増援の印が無い）
		expect(Zoen.neraiOsaeOf(nil, true)).toBe(false)
		-- 窓口の SetZoenYusen off（前の決まり）
		expect(Zoen.neraiOsaeOf("ShikenJonin1", false)).toBe(false)
		expect(Zoen.neraiOsaeOf(nil, false)).toBe(false)
	end
)

test(
	"届かなかった兵の手がかり: 狙い・被弾の反応・斬り・道の障壁の順に先に見て、どれも無ければ自分の位置に着いている（Ichi）・"
		.. "止まっている（Tomaru）・走っている（Hashiru）を選ぶ",
	function()
		local function yosu(overrides: { [string]: any }): Zoen.KotaiYosu
			local value: Zoen.KotaiYosu = {
				kyori = 30,
				nerai = nil,
				hanno = nil,
				kiri = false,
				hayasa = 16,
				ichiKyori = 20,
				shoheki = false,
			}
			for key, item in overrides do
				(value :: any)[key] = item
			end
			return value
		end
		local function riyu(overrides: { [string]: any }): Zoen.TodokanaiRiyu
			return Zoen.todokanaiRiyuOf(yosu(overrides), 4, 1)
		end
		-- 10/23 の Studio の Machikiri: プレイヤーを狙って斬りかかっていた（斬りの最中・のけぞりの最中でも、狙いを先に出す）
		expect(riyu({ nerai = "yhei_hei" })).toBe("Nerai")
		expect(riyu({ nerai = "yhei_hei", kiri = true, hanno = "Flinch" })).toBe("Nerai")
		expect(riyu({ nerai = "Genin12" })).toBe("Nerai")
		-- 狙いが無ければ、被弾の反応・斬り・道の障壁の順
		expect(riyu({ hanno = "Down", kiri = true, shoheki = true })).toBe("Hanno")
		expect(riyu({ kiri = true, shoheki = true })).toBe("Kiri")
		expect(riyu({ shoheki = true, hayasa = 0 })).toBe("Shoheki")
		-- 自分の位置から 4 の内で止まっている（自分の位置が将から遠い）
		expect(riyu({ ichiKyori = 4, hayasa = 0 })).toBe("Ichi")
		expect(riyu({ ichiKyori = 2, hayasa = 16 })).toBe("Ichi")
		-- 自分の位置の手前で止まっている（速さ 1 以下）
		expect(riyu({ ichiKyori = 4.1, hayasa = 1 })).toBe("Tomaru")
		expect(riyu({ ichiKyori = nil, hayasa = 0 })).toBe("Tomaru")
		-- まだ走っている
		expect(riyu({ ichiKyori = 20, hayasa = 15.5 })).toBe("Hashiru")
		expect(riyu({ ichiKyori = nil, hayasa = 1.1 })).toBe("Hashiru")
		-- 省いた値は Config.luau（自分の位置に着いたとみなす距離と、移動のモーションにする速さ）
		local params = yosu({ ichiKyori = Config.GeninKotai.HomeRadius, hayasa = 0 })
		expect(Zoen.todokanaiRiyuOf(params)).toBe("Ichi")
		params = yosu({ ichiKyori = Config.GeninKotai.HomeRadius + 1, hayasa = Config.GeninMotion.MoveThreshold })
		expect(Zoen.todokanaiRiyuOf(params)).toBe("Tomaru")
	end
)

test(
	"見えている兵 0 の手がかり: データの位置が出す半径より遠いかプレイヤーがいなければ実体化圏の外（Kengai）、圏の中で目標 0 なら"
		.. " Mokuhyo0、目標があれば Dasenai。兵が見えていれば付けない",
	function()
		local jittaikaken = {
			AppearRadius = 120,
			DisappearRadius = 160,
			Interval = 0.25,
			HomeRadius = 6,
			CorpseLifetime = 3,
		}
		local function riyu(kotai: number, kyori: number?, mokuhyo: number): Zoen.MienaiRiyu?
			return Zoen.mienaiRiyuOf(kotai, kyori, mokuhyo, jittaikaken)
		end
		-- 兵が見えていれば、圏の外でも付けない
		expect(riyu(3, 80, 2)).toBe(nil)
		expect(riyu(1, 200, 0)).toBe(nil)
		-- 10/23 の Studio の残件の見積もり: 進む将（12）を追う増援は、将の後ろ 55 に残ったプレイヤーから約 169 の所で合流の距離に入る
		-- （出ていた兵は 160 を越えたときに戻す）
		expect(riyu(0, 169, 0)).toBe("Kengai")
		-- 兵が 0 なので、消す半径（160）の内でも、出す半径（120）より遠ければ圏の外（出ていない部隊は出す対象にしない）
		expect(riyu(0, 121, 2)).toBe("Kengai")
		expect(riyu(0, 120, 2)).toBe("Dasenai")
		-- 区画の中に倒れていないプレイヤーがいない
		expect(riyu(0, nil, 2)).toBe("Kengai")
		-- 圏の中で、枠の分け方で目標が 0
		expect(riyu(0, 80, 0)).toBe("Mokuhyo0")
		-- 圏の中で目標はあるのに出ていない（全体の上限・味方軍の枠・視界の決まり）
		expect(riyu(0, 55, 2)).toBe("Dasenai")
		-- 省いた値は Config.luau の Jittaikaken 節
		expect(Zoen.mienaiRiyuOf(0, Config.Jittaikaken.AppearRadius, 1)).toBe("Dasenai")
		expect(Zoen.mienaiRiyuOf(0, Config.Jittaikaken.AppearRadius + 1, 1)).toBe("Kengai")
	end
)

test(
	"Config の Zoen 節: 便の兵数は 1 以上の整数、最初の便は通常の間隔より早く、出す距離は合流の距離・視界の外に出す輪・交戦の距離より"
		.. "遠く実体化圏の内、足元に出さない距離は合流の距離の倍より遠く、走る速さは部隊と上忍の歩く速さより速い",
	function()
		local p = Config.Zoen
		expect(p.Heisu >= 1 and p.Heisu == math.floor(p.Heisu)).toBe(true)
		expect(p.Interval > 0).toBe(true)
		expect(p.FirstDelay > 0 and p.FirstDelay < p.Interval).toBe(true)
		expect(p.Kyori > p.MinKyori).toBe(true)
		expect(p.MinKyori > p.GouryuKyori * 2).toBe(true)
		expect(p.Kyori > Config.GeninKotai.WideSpread).toBe(true)
		expect(p.Kyori > Config.Kosen.StartDistance).toBe(true)
		expect(p.Kyori < Config.Jittaikaken.AppearRadius).toBe(true)
		expect(p.GouryuKyori > Config.GeninKotai.Spread).toBe(true)
		expect(p.Speed > Config.Butai.Speed).toBe(true)
		expect(p.Speed > Config.Stats.Jonin.WalkSpeed).toBe(true)
		expect(p.AshiatoKyori > 0 and p.AshiatoKyori < p.GouryuKyori).toBe(true)
		-- 見えている兵を待つ距離は、合流の距離に部隊の広がりを足した距離以上。待つ秒数は正で、便の間隔より長くしすぎない
		expect(p.KotaiGouryuKyori >= p.GouryuKyori + Config.GeninKotai.Spread).toBe(true)
		expect(p.KotaiMachi > 0 and p.KotaiMachi <= p.Interval * 2).toBe(true)
	end
)

-- 落石の岩（#99 の PM判断 2026-10-23 17:45「増援の部隊データを同じ通行判定へつなぐ」）。岩の並びは原点を中心に x の向きへ並び
-- （並ぶ向きの半分 16・区間の向きの太さの半分 7）、z が + の側と - の側を隔てる
local NARABI: { Rakuseki.Narabi } = { { x = 0, z = 0, ux = 1, uz = 0, hu = 16, hv = 7 } }

test(
	"岩: 道筋が岩の並びを横切るか並びの中へ入れば michiYokogiru、脇を通るか岩が無ければ横切らない",
	function()
		expect(Zoen.michiYokogiru({ x = 0, z = 20 }, { { x = 0, z = -20 } }, NARABI)).toBe(true)
		-- 経由点の先の区間で横切る
		expect(Zoen.michiYokogiru({ x = 40, z = 20 }, { { x = 0, z = 20 }, { x = 0, z = -20 } }, NARABI)).toBe(true)
		-- 並びの中へ入るだけでも（岩の体の中へ進まない）
		expect(Zoen.michiYokogiru({ x = 0, z = 20 }, { { x = 0, z = 5 } }, NARABI)).toBe(true)
		-- 並びの端の外を回る・同じ側を進む・岩が無い・道筋が無い
		expect(Zoen.michiYokogiru({ x = 30, z = 20 }, { { x = 30, z = -20 } }, NARABI)).toBe(false)
		expect(Zoen.michiYokogiru({ x = -40, z = 20 }, { { x = 40, z = 20 } }, NARABI)).toBe(false)
		expect(Zoen.michiYokogiru({ x = 0, z = 20 }, { { x = 0, z = -20 } }, {})).toBe(false)
		expect(Zoen.michiYokogiru({ x = 0, z = 20 }, {}, NARABI)).toBe(false)
	end
)

-- 道の判断（Zoen.michiHandanOf）の入力。呼ばれた回数を数え、ukairo・iwaDake・kikan は渡した値を返す
local function michiInput(overrides: { [string]: any }): (Zoen.MichiInput, { [string]: number })
	local yobareta = { ukairo = 0, iwaDake = 0, kikan = 0 }
	local ukairo = overrides.ukairo
	local iwaDake = overrides.iwaDake == true
	local kikan = overrides.kikan
	local result: Zoen.MichiInput = {
		position = overrides.position or { x = 0, z = 20 },
		route = overrides.route or {},
		narabi = overrides.narabi or {},
		jotai = overrides.jotai or "Hashiru",
		kikanSaki = overrides.kikanSaki,
		shozoku = overrides.shozoku == true,
		ukairo = function()
			yobareta.ukairo += 1
			return ukairo
		end,
		iwaDake = function()
			yobareta.iwaDake += 1
			return iwaDake
		end,
		kikan = function()
			yobareta.kikan += 1
			return kikan
		end,
	}
	return result, yobareta
end

test(
	"岩: 走る増援の道筋が岩を横切らなければ今のまま走り（迂回路は求めない）、横切れば迂回路へ引き直し、迂回路も無いか迂回路も"
		.. "岩を横切り、岩が無ければ道があるなら（岩のためだけ）今の位置で待つ。待つ間は迂回路を求め直し、できたら走り出す",
	function()
		local position = { x = 0, z = 20 }
		local mawari = { position, { x = 40, z = 20 }, { x = 40, z = -20 }, { x = 0, z = -20 } }
		-- 横切らない（同じ側を進む・岩が無い）
		local susumu, yobareta = michiInput({ route = { { x = 40, z = 20 } }, narabi = NARABI, ukairo = mawari })
		expect(Zoen.michiHandanOf(susumu)).toBe("Susumu")
		local nashi, yobareta2 = michiInput({ route = { { x = 0, z = -20 } }, ukairo = mawari })
		expect(Zoen.michiHandanOf(nashi)).toBe("Susumu")
		expect(yobareta.ukairo + yobareta2.ukairo).toBe(0)
		-- 横切る道筋は迂回路へ（迂回路の最初の点は増援の位置なので除く）
		local handan, michi =
			Zoen.michiHandanOf((michiInput({ route = { { x = 0, z = -20 } }, narabi = NARABI, ukairo = mawari })))
		expect(handan).toBe("Hikinaoshi")
		expect(michi).toEqual({ { x = 40, z = 20 }, { x = 40, z = -20 }, { x = 0, z = -20 } })
		-- 迂回路が無いか、迂回路も岩を横切り、岩のためだけなら待つ（帰る道は求めない）
		local matsu, yobareta3 =
			michiInput({ route = { { x = 0, z = -20 } }, narabi = NARABI, ukairo = nil, iwaDake = true })
		local matsuHandan, matsuMichi = Zoen.michiHandanOf(matsu)
		expect(matsuHandan).toBe("Matsu")
		expect(matsuMichi).toBe(nil)
		expect(yobareta3.kikan).toBe(0)
		expect(Zoen.michiHandanOf((michiInput({
			route = { { x = 0, z = -20 } },
			narabi = NARABI,
			ukairo = { position, { x = 0, z = -20 } },
			iwaDake = true,
		})))).toBe("Matsu")
		-- 待つ間（止まっていて道筋は空）は、迂回路ができるまで待ち、できたら走り出す。岩が消えても迂回路（ふつうの道筋）で走り出す
		expect(Zoen.michiHandanOf((michiInput({ jotai = "Matsu", narabi = NARABI, iwaDake = true })))).toBe("Matsu")
		expect(Zoen.michiHandanOf((michiInput({ jotai = "Matsu", narabi = NARABI, ukairo = mawari })))).toBe(
			"Hikinaoshi"
		)
		local kieta, kietaMichi =
			Zoen.michiHandanOf((michiInput({ jotai = "Matsu", ukairo = { position, { x = 0, z = -20 } } })))
		expect(kieta).toBe("Hikinaoshi")
		expect(kietaMichi).toEqual({ { x = 0, z = -20 } })
	end
)

test(
	"将へ向かえない増援（#114 の PM判断 2026-10-27 11:46 の3）: 岩の手前で待つ間に岩が消えても将への道が無ければ、自分の軍の拠点へ"
		.. "帰り、着いたら返す。帰る間も将への道ができたら走り直し、同じ拠点へ帰る間は道筋のまま。帰る道も無ければその場で待つ",
	function()
		local position = { x = 0, z = 20 }
		local kaeru: Zoen.KikanMichi =
			{ kyoten = "Chuo", points = { position, { x = 0, z = 60 }, { x = 0, z = 100 } }, tochaku = false }
		-- 岩が消えた（岩のためでない）のに将への道が無い。帰る道へ引き直す
		local handan, michi, kyoten =
			Zoen.michiHandanOf((michiInput({ jotai = "Matsu", ukairo = nil, iwaDake = false, kikan = kaeru })))
		expect(handan).toBe("Kikan")
		expect(michi).toEqual({ { x = 0, z = 60 }, { x = 0, z = 100 } })
		expect(kyoten).toBe("Chuo")
		-- 岩がまだあり、岩のためだけなら今までどおり待つ（帰らない）
		local matsu, yobareta = michiInput({ jotai = "Matsu", narabi = NARABI, iwaDake = true, kikan = kaeru })
		expect(Zoen.michiHandanOf(matsu)).toBe("Matsu")
		expect(yobareta.kikan).toBe(0)
		-- 岩はあるが、岩が無くても道が無い（拠点の所属が変わった）なら帰る
		expect(Zoen.michiHandanOf((michiInput({ jotai = "Matsu", narabi = NARABI, iwaDake = false, kikan = kaeru })))).toBe(
			"Kikan"
		)
		-- 走る間に拠点の所属が変わったら、岩を横切らなくても求め直す。道があれば引き直し、無ければ帰る
		local mawari = { position, { x = 40, z = 20 } }
		local shozoku, yobareta2 =
			michiInput({ route = { { x = 0, z = -40 } }, shozoku = true, ukairo = mawari, kikan = kaeru })
		expect(Zoen.michiHandanOf(shozoku)).toBe("Hikinaoshi")
		expect(yobareta2.ukairo).toBe(1)
		expect(Zoen.michiHandanOf((michiInput({ route = { { x = 0, z = -40 } }, shozoku = true, kikan = kaeru })))).toBe(
			"Kikan"
		)
		-- 帰る間: 将への道ができたら走り直す（返さない）
		local fukki, fukkiMichi = Zoen.michiHandanOf((michiInput({
			jotai = "Kikan",
			kikanSaki = "Chuo",
			route = { { x = 0, z = 100 } },
			ukairo = mawari,
			kikan = kaeru,
		})))
		expect(fukki).toBe("Hikinaoshi")
		expect(fukkiMichi).toEqual({ { x = 40, z = 20 } })
		-- 帰る間: 同じ拠点へ帰っていて道筋が岩を横切らず所属も変わらなければ、道筋のまま（岩のためだけかは見ない）
		local zoku, yobareta3 = michiInput({
			jotai = "Kikan",
			kikanSaki = "Chuo",
			route = { { x = 0, z = 100 } },
			iwaDake = true,
			kikan = kaeru,
		})
		local zokuHandan, zokuMichi, zokuKyoten = Zoen.michiHandanOf(zoku)
		expect(zokuHandan).toBe("Susumu")
		expect(zokuMichi).toBe(nil)
		expect(zokuKyoten).toBe("Chuo")
		expect(yobareta3.iwaDake).toBe(0)
		-- 帰る間: 帰る拠点が替わった（所属が変わった）・帰る道筋に岩が落ちたら引き直す
		local nishi: Zoen.KikanMichi = { kyoten = "Nishi", points = { position, { x = -60, z = 20 } }, tochaku = false }
		local kawatta, _, kawattaKyoten = Zoen.michiHandanOf((michiInput({
			jotai = "Kikan",
			kikanSaki = "Chuo",
			route = { { x = 0, z = 100 } },
			shozoku = true,
			kikan = nishi,
		})))
		expect(kawatta).toBe("Kikan")
		expect(kawattaKyoten).toBe("Nishi")
		expect(Zoen.michiHandanOf((michiInput({
			jotai = "Kikan",
			kikanSaki = "Chuo",
			route = { { x = 0, z = -20 } },
			narabi = NARABI,
			kikan = nishi,
		})))).toBe("Kikan")
		-- 帰る拠点の中に着いたら返す
		local tsuita, _, tsuitaKyoten = Zoen.michiHandanOf((michiInput({
			jotai = "Kikan",
			kikanSaki = "Chuo",
			kikan = { kyoten = "Chuo", points = { position }, tochaku = true },
		})))
		expect(tsuita).toBe("Henkyaku")
		expect(tsuitaKyoten).toBe("Chuo")
		-- 待つ間でも、もう帰れる拠点の中にいればその場で返す
		expect(Zoen.michiHandanOf((michiInput({
			jotai = "Matsu",
			kikan = { kyoten = "Chuo", points = { position }, tochaku = true },
		})))).toBe("Henkyaku")
		-- 帰る道も無い・帰る道が岩を横切るならその場で待つ。その場で待つ間も求め直す
		expect(Zoen.michiHandanOf((michiInput({ jotai = "Matsu" })))).toBe("KeiroNashi")
		expect(Zoen.michiHandanOf((michiInput({
			jotai = "Matsu",
			narabi = NARABI,
			kikan = { kyoten = "Chuo", points = { position, { x = 0, z = -20 } }, tochaku = false },
		})))).toBe("KeiroNashi")
		expect(Zoen.michiHandanOf((michiInput({ jotai = "KeiroNashi" })))).toBe("KeiroNashi")
		expect(Zoen.michiHandanOf((michiInput({ jotai = "KeiroNashi", ukairo = mawari })))).toBe("Hikinaoshi")
		expect(Zoen.michiHandanOf((michiInput({ jotai = "KeiroNashi", iwaDake = true })))).toBe("Matsu")
		expect(Zoen.michiHandanOf((michiInput({ jotai = "KeiroNashi", kikan = kaeru })))).toBe("Kikan")
	end
)

test(
	"将へ向かえない増援の帳簿: 返すと残りの兵だけを同じ軍団の予備兵へ1回だけ戻し（倒れた分は損耗のまま）、合流中の数を残さず、"
		.. "残兵力は損耗の分だけ減る。返した後は合流も2回目の返却もしない",
	function()
		local state = saikiState(60)
		local gundan = Gundan.get(state, "Teki1") :: Gundan.Gundan
		local zanheiryoku = Gundan.zanheiryokuOf(gundan)
		expect(Gundan.zoen(state, "Teki1", "Teki1Zoen1", 5)).toBe(5)
		expect(Gundan.zoen(state, "Teki1", "Teki1Zoen2", 5)).toBe(5)
		expect(gundan.yobihei).toBe(50)
		expect(Gundan.zoenHeisuOf(gundan)).toBe(10)
		-- 帰る間に 2 兵が倒れた（戦場の兵数に合わせる）
		expect(Gundan.douki(state, "Teki1Zoen1", 3)).toBe(2)
		-- 帰る拠点に着いて返す（GundanService は外す前の兵数で合わせてから外す。合わせ直しても損耗を重ねない）
		expect(Gundan.douki(state, "Teki1Zoen1", 3)).toBe(0)
		expect(Gundan.removeButai(state, "Teki1Zoen1", "Henkyaku")).toBe(3)
		expect(gundan.yobihei).toBe(53)
		expect(Gundan.zoenHeisuOf(gundan)).toBe(5)
		expect(Gundan.isZoen(state, "Teki1Zoen1")).toBe(false)
		expect(Gundan.zanheiryokuOf(gundan)).toBe(zanheiryoku - 2)
		expect(gundan.sonmo.Sento).toBe(2)
		-- 2回目の返却・返した後の合流はしない（帳簿に無い）
		expect(Gundan.removeButai(state, "Teki1Zoen1", "Henkyaku")).toBe(0)
		expect(Gundan.gouryu(state, "Teki1Zoen1")).toBe(nil)
		expect(gundan.yobihei).toBe(53)
		-- 残った便は合流でき、帳簿の検査に問題が無い
		expect((Gundan.gouryu(state, "Teki1Zoen2") :: Gundan.GouryuMove).amount).toBe(5)
		expect(Gundan.zoenHeisuOf(gundan)).toBe(0)
		expect(Gundan.zanheiryokuOf(gundan)).toBe(zanheiryoku - 2)
		expect(#Gundan.kensa(state)).toBe(0)
	end
)

test(
	"岩: 将との間を岩が隔てていれば、合流の距離の内でも、見えている兵を待つ上限を過ぎても合流しない（岩越しの合流をしない）",
	function()
		local ok, riyu = Zoen.gouryuOf({
			position = { x = 0, z = 10 },
			target = { x = 0, z = -1 },
			kotai = {},
			tochakuAt = 0,
			now = 100,
			iwagoshi = true,
		}, PARAMS)
		expect(ok).toBe(false)
		expect(riyu).toBe("Iwagoshi")
		-- 隔てていなければ今までどおり
		expect(Zoen.gouryuOf({
			position = { x = 0, z = 10 },
			target = { x = 0, z = -1 },
			kotai = {},
			tochakuAt = 0,
			now = 100,
			iwagoshi = false,
		}, PARAMS)).toBe(true)
	end
)

-- 試験用ステージに道の障壁を置いたときの通れる範囲（MichiShohekiService が出撃したときに区画の目印から作る入力と同じ。目印の位置は
-- 構成の shikenMejirushi。Rakuseki.spec の shikenKabe と同じ作り方）
local function shikenHani(): MichiShoheki.TsukoHani
	local haichi = Haichi.get("Test") :: Haichi.Haichi
	local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
	local kyoten: { MichiShoheki.NyuryokuKyoten } = {}
	for _, item in haichi.kyoten do
		local ichi = mejirushi.kyoten[item.id]
		table.insert(kyoten, { id = item.id, x = ichi.x, z = ichi.z, sizeX = ichi.sizeX, sizeZ = ichi.sizeZ })
	end
	local tsunagari: { MichiShoheki.NyuryokuTsunagari } = {}
	for _, item in mejirushi.tsunagari do
		table.insert(tsunagari, { kyotenA = item.kyotenA, kyotenB = item.kyotenB, keiyuten = item.keiyuten })
	end
	local shutsugeki: { MichiShoheki.NyuryokuChiten } = {}
	for index, item in mejirushi.shutsugekiChiten or {} do
		table.insert(shutsugeki, { id = tostring(index), x = item.x, z = item.z })
	end
	local taihi: { MichiShoheki.NyuryokuChiten } = {}
	for _, item in mejirushi.taihiChiten or {} do
		table.insert(taihi, { id = item.id, x = item.x, z = item.z })
	end
	local rakuseki: { MichiShoheki.NyuryokuRakuseki } = {}
	for _, item in mejirushi.rakusekiChiten do
		table.insert(rakuseki, { id = item.id, kyotenA = item.kyotenA, kyotenB = item.kyotenB, x = item.x, z = item.z })
	end
	local hani = MichiShoheki.build({
		kyoten = kyoten,
		tsunagari = tsunagari,
		shutsugeki = shutsugeki,
		taihi = taihi,
		rakuseki = rakuseki,
	})
	expect(#hani.mondai).toBe(0)
	return hani
end

-- ZoenService.step と同じく、増援のデータの位置 position と将の位置 target の間を隔てるものを Rakuseki.saegiriOf で見て（岩は無い。
-- 壁は道の障壁を置いている間だけで、kabe が nil なら外した後）、Zoen.gouryuOf に渡す。tochakuAt は 0
local function gouryuKabe(
	position: Zoen.Point,
	target: Zoen.Point,
	kabe: Rakuseki.Mitooshi?,
	kotai: { Zoen.Point }?,
	now: number?
): (boolean, Zoen.GouryuRiyu)
	local saegiri = Rakuseki.saegiriOf({}, kabe, position.x, position.z, target.x, target.z)
	return Zoen.gouryuOf({
		position = position,
		target = target,
		kotai = kotai or {},
		tochakuAt = 0,
		now = now or 0,
		iwagoshi = saegiri == "Iwa",
		kabegoshi = saegiri == "Kabe",
	}, PARAMS)
end

test(
	"壁（#181 の PM判断 2026-10-28 17:45「道の障壁で隔てられたままの合流は成立させない」）: 道の障壁を置いた試験用ステージで、"
		.. "中央の拠点の味方本陣への道の門（x -20〜20）の東の脇の柵を挟んだ、道の上の増援 (19, 47) と拠点の中の将 (29, 41)（間は "
		.. "11.7 で合流の距離の内）は、ZoenService と同じく Rakuseki.saegiriOf で見ると Kabe なので、見えている兵の有無・待つ上限・"
		.. "兵を待たない比べる設定に関わらず合流しない。障壁を外せば同じ位置で合流し、置いたままでも部隊のデータの道筋"
		.. "（MichiShoheki.route）を走れば門を回って将の側で合流する。帳簿は隔てられた間は合流中のまま、合流は1回だけ",
	function()
		local hani = shikenHani()
		local function kabe(ax: number, az: number, bx: number, bz: number): boolean
			return MichiShoheki.segmentClear(hani, ax, az, bx, bz, 0)
		end
		local michi, sho = { x = 19, z = 47 }, { x = 29, z = 41 }
		expect(MichiShoheki.contains(hani, michi.x, michi.z, 0)).toBe(true)
		expect(MichiShoheki.contains(hani, sho.x, sho.z, 0)).toBe(true)
		expect(Zoen.isGouryu(michi, sho, PARAMS)).toBe(true)
		expect(Rakuseki.saegiriOf({}, kabe, michi.x, michi.z, sho.x, sho.z)).toBe("Kabe")
		-- 隔てられた間は、見えている兵がいない・将の近くにいる・遠くて待つ上限を過ぎた・兵を待たない設定のどれでも合流しない
		expect({ gouryuKabe(michi, sho, kabe) }).toEqual({ false, "Kabegoshi" })
		expect({ gouryuKabe(michi, sho, kabe, { { x = 22, z = 50 } }) }).toEqual({ false, "Kabegoshi" })
		expect({ gouryuKabe(michi, sho, kabe, { { x = 0, z = 70 } }, 100) }).toEqual({ false, "Kabegoshi" })
		expect({
			Zoen.gouryuOf({
				position = michi,
				target = sho,
				kotai = {},
				tochakuAt = 0,
				now = 100,
				kotaiMachi = false,
				kabegoshi = true,
			}, PARAMS),
		}).toEqual({ false, "Kabegoshi" })
		-- 岩と壁の両方が隔てれば Iwagoshi（Rakuseki.saegiriOf と同じく岩を先に見る）
		expect({
			Zoen.gouryuOf({
				position = michi,
				target = sho,
				kotai = {},
				now = 0,
				iwagoshi = true,
				kabegoshi = true,
			}, PARAMS),
		}).toEqual({ false, "Iwagoshi" })
		-- 障壁を外せば（壁を見ない）、同じ位置で今までどおり合流する
		expect({ gouryuKabe(michi, sho, nil) }).toEqual({ true, "Gouryu" })
		-- 障壁を置いたまま、部隊のデータの道筋（ButaiService が MichiShohekiService.route で直す）を増援の速さで間隔ごとに進めると、
		-- 門の内側の口を回り、将の側で合流の距離に入って合流する。合流した位置と将の間は隔てられていない
		local route = MichiShoheki.route(hani, michi.x, michi.z, { sho })
		expect(#route >= 2).toBe(true)
		expect(route[#route]).toEqual(sho)
		local ippo = PARAMS.Speed * Config.Butai.MoveInterval
		local here, index, kai = michi, 1, 0
		local gouryuAt: Zoen.Point? = nil
		while index <= #route and kai < 20 do
			kai += 1
			local nokori = ippo
			while nokori > 0 and index <= #route do
				local saki = route[index]
				local dx, dz = saki.x - here.x, saki.z - here.z
				local kyori = math.sqrt(dx * dx + dz * dz)
				if kyori <= nokori then
					here = { x = saki.x, z = saki.z }
					nokori -= kyori
					index += 1
				else
					here = { x = here.x + dx * nokori / kyori, z = here.z + dz * nokori / kyori }
					nokori = 0
				end
			end
			if gouryuKabe(here, sho, kabe) then
				gouryuAt = here
				break
			end
		end
		expect(gouryuAt ~= nil).toBe(true)
		local at = gouryuAt :: Zoen.Point
		expect(Zoen.isGouryu(at, sho, PARAMS)).toBe(true)
		expect(Rakuseki.saegiriOf({}, kabe, at.x, at.z, sho.x, sho.z)).toBe(nil)
		expect(kai > 1).toBe(true)
		-- 帳簿: 隔てられた間は合流中の増援のまま（将の部隊に先取りせず、予備兵へも戻さない）。将の側で合流したら1回だけ移し、
		-- 2回目の合流・増援の部隊を戦場から外す返却では戻さない
		local state = saikiState(60)
		local gundan = Gundan.get(state, "Teki1") :: Gundan.Gundan
		expect(Gundan.douki(state, "Teki1", 25)).toBe(5)
		local zanheiryoku = Gundan.zanheiryokuOf(gundan)
		expect(Gundan.zoen(state, "Teki1", "Teki1Zoen1", 5)).toBe(5)
		expect(Gundan.isZoen(state, "Teki1Zoen1")).toBe(true)
		expect(Gundan.zoenHeisuOf(gundan)).toBe(5)
		expect(gundan.heisu.Teki1).toBe(25)
		expect(gundan.yobihei).toBe(55)
		expect((Gundan.gouryu(state, "Teki1Zoen1") :: Gundan.GouryuMove).amount).toBe(5)
		expect(Gundan.gouryu(state, "Teki1Zoen1")).toBe(nil)
		expect(Gundan.removeButai(state, "Teki1Zoen1", "Henkyaku")).toBe(0)
		expect(gundan.heisu.Teki1).toBe(30)
		expect(gundan.yobihei).toBe(55)
		expect(Gundan.zoenHeisuOf(gundan)).toBe(0)
		expect(Gundan.zanheiryokuOf(gundan)).toBe(zanheiryoku)
		expect(#Gundan.kensa(state)).toBe(0)
	end
)
