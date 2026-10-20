--!strict
local Config = require("./Config")
local GeninKotai = require("./GeninKotai")
local KotaiFuka = require("./KotaiFuka")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、実体化圏の半径とまとまりの距離を固定する
local PARAMS: GeninKotai.Params = {
	jittaikaken = {
		AppearRadius = 120,
		DisappearRadius = 160,
		Interval = 0.25,
		HomeRadius = 6,
		CorpseLifetime = 3,
	},
	haibun = { GroupDistance = 80 },
}

-- 判断の様子。省いた値は 0（メンバーは 1 人）
local function shindan(values: { [string]: number }): KotaiFuka.Shindan
	return {
		cap = values.cap or 40,
		present = values.present or 0,
		mikata = values.mikata or 0,
		teki = values.teki or 0,
		quota = values.quota or 0,
		demand = values.demand or 0,
		mikataCap = values.mikataCap or 0,
		mikataTarget = values.mikataTarget or 0,
		groups = values.groups or 1,
		members = values.members or 1,
		want = values.want or 0,
		spawned = values.spawned or 0,
		shutsugen = values.shutsugen or 0,
		waku = values.waku or 0,
		returned = values.returned or 0,
		ms = values.ms or 0,
	}
end

local function sumOf(riyu: { [KotaiFuka.Riyu]: number }): number
	local total = 0
	for _, name in KotaiFuka.RIYU do
		total += riyu[name]
	end
	return total
end

test("分布は数・平均・最小・最大と、小さい順の nearest-rank の p50・p95・p99", function()
	local samples = {}
	for value = 100, 1, -1 do
		table.insert(samples, value)
	end
	local bunpu = KotaiFuka.bunpu(samples)
	expect(bunpu).toEqual({ n = 100, mean = 50.5, min = 1, max = 100, p50 = 50, p95 = 95, p99 = 99 })
	-- 渡した標本の並びは変えない
	expect(samples[1]).toBe(100)
	-- 標本が少ないときは、上の順位が最大になる
	expect(KotaiFuka.bunpu({ 17, 33, 16 })).toEqual({
		n = 3,
		mean = 22,
		min = 16,
		max = 33,
		p50 = 17,
		p95 = 33,
		p99 = 33,
	})
	expect(KotaiFuka.bunpu({})).toEqual({ n = 0 })
	-- 20 個の p95 は 19 番目（掛け算の誤差で 20 番目にしない）
	local twenty = {}
	for value = 1, 20 do
		table.insert(twenty, value)
	end
	expect(KotaiFuka.bunpu(twenty).p95).toBe(19)
end)

test("分布を窓口に返すときは、値を桁で丸め、数はそのまま", function()
	local bunpu = KotaiFuka.marume(KotaiFuka.bunpu({ 16.666, 16.674, 33.351 }), 1)
	expect(bunpu).toEqual({ n = 3, mean = 22.2, min = 16.7, max = 33.4, p50 = 16.7, p95 = 33.4, p99 = 33.4 })
	expect(KotaiFuka.marume({ n = 0 }, 2)).toEqual({ n = 0 })
end)

test(
	"40 体と比べて p95 が割合以上大きければ悪いとみなし、どちらかが無ければ悪いとしない",
	function()
		expect(KotaiFuka.akka(16.7, 20.04, 0.2)).toBe(true)
		expect(KotaiFuka.akka(16.7, 20, 0.2)).toBe(false)
		expect(KotaiFuka.akka(nil, 30, 0.2)).toBe(false)
		expect(KotaiFuka.akka(16.7, nil, 0.2)).toBe(false)
	end
)

test(
	"上限に届いていれば届かない数は 0 で、出撃メンバーがいなければ全部をメンバーなしにする",
	function()
		local reached = KotaiFuka.todokanai(shindan({ cap = 48, present = 48, quota = 48 }))
		expect(reached.short).toBe(0)
		expect(sumOf(reached.riyu)).toBe(0)
		-- 上限より多く残っていても（下げた直後の視界の中の個体）、届かない数は 0
		expect(KotaiFuka.todokanai(shindan({ cap = 40, present = 46, quota = 40 })).short).toBe(0)
		local nobody = KotaiFuka.todokanai(shindan({ cap = 60, present = 12, quota = 0, members = 0 }))
		expect(nobody.short).toBe(48)
		expect(nobody.riyu.nashi).toBe(48)
		expect(sumOf(nobody.riyu)).toBe(48)
	end
)

test(
	"届かない数は、兵が足りない → 出現待ち → 1回の上限 → 配分 の順に割り振り、足すと届かない数になる",
	function()
		-- 上限 60、まとまりの枠 50（近くの兵数が 50）、出ている 41。届かない 19 のうち 10 は兵が足りない、
		-- 出したのに出せなかった 3 は出現待ち、1回の上限で出しに行かなかった 4 は枠、残り 2 は配分
		local t = KotaiFuka.todokanai(shindan({ cap = 60, present = 41, quota = 50, shutsugen = 3, waku = 4 }))
		expect(t.short).toBe(19)
		expect(t.riyu).toEqual({ nashi = 0, heisu = 10, shutsugen = 3, waku = 4, haibun = 2 })
		-- 先の理由で届かない数を使い切ったら、後の理由には割り振らない
		local capped = KotaiFuka.todokanai(shindan({ cap = 60, present = 52, quota = 50, shutsugen = 5, waku = 8 }))
		expect(capped.short).toBe(8)
		expect(capped.riyu).toEqual({ nashi = 0, heisu = 8, shutsugen = 0, waku = 0, haibun = 0 })
		local spot = KotaiFuka.todokanai(shindan({ cap = 48, present = 40, quota = 48, shutsugen = 5, waku = 8 }))
		expect(spot.riyu).toEqual({ nashi = 0, heisu = 0, shutsugen = 5, waku = 3, haibun = 0 })
		expect(sumOf(spot.riyu)).toBe(spot.short)
	end
)

test(
	"本陣の守備 40 だけの場所では、上限を 60 にしても枠は 40 で、届かない 20 は兵が足りない",
	function()
		-- 1人が敵軍の本陣の守備（兵数 40）のそばにいて、近くに味方軍の部隊がいない
		local members = { { id = "A", x = 0, z = 0 } }
		local butai = { { id = "Teki3", gun = "Tekigun", x = 20, z = 0, heisu = 40, present = 40 } }
		for _, cap in { 40, 48, 60 } do
			local plan = GeninKotai.planWaku(butai, members, cap, 0.25, PARAMS)
			local group = plan.groups[1]
			expect(group.quota).toBe(40)
			local t = KotaiFuka.todokanai(shindan({ cap = cap, present = 40, quota = group.quota }))
			expect(t.short).toBe(cap - 40)
			expect(t.riyu.heisu).toBe(cap - 40)
		end
	end
)

test(
	"判断ごとの内訳を足し合わせ、理由ごとの個体・秒と、一番多い理由だった回数と、上限に届いた回数を数える",
	function()
		local kiroku = KotaiFuka.newTodokanai()
		KotaiFuka.addTodokanai(kiroku, KotaiFuka.todokanai(shindan({ cap = 48, present = 48, quota = 48 })), 0.5)
		KotaiFuka.addTodokanai(
			kiroku,
			KotaiFuka.todokanai(shindan({ cap = 48, present = 40, quota = 44, shutsugen = 2 })),
			0.5
		)
		-- 兵が足りない 2 と出現待ち 2 が同じ数なら、先の理由（兵が足りない）を一番多い理由にする
		KotaiFuka.addTodokanai(
			kiroku,
			KotaiFuka.todokanai(shindan({ cap = 48, present = 44, quota = 46, shutsugen = 2 })),
			0.5
		)
		expect(kiroku.kaisu).toBe(3)
		expect(kiroku.todoita).toBe(1)
		expect(kiroku.saidai).toBe(8)
		expect(kiroku.byo).toBe(6)
		expect(kiroku.riyuByo).toEqual({ nashi = 0, heisu = 3, shutsugen = 2, waku = 0, haibun = 1 })
		expect(kiroku.omo).toEqual({ nashi = 0, heisu = 2, shutsugen = 0, waku = 0, haibun = 0 })
	end
)

test(
	"空白は、近くに攻撃できる下忍がいなくなった時刻から、また見つかった時刻までを数え、短いものは回数に入れない",
	function()
		local kuhaku = KotaiFuka.newKuhaku()
		KotaiFuka.updateKuhaku(kuhaku, 0, true, 1)
		KotaiFuka.updateKuhaku(kuhaku, 0.25, false, 1)
		KotaiFuka.updateKuhaku(kuhaku, 0.5, false, 1)
		KotaiFuka.updateKuhaku(kuhaku, 1.5, true, 1)
		-- 0.5 秒の空白は短いので回数に入れないが、合計には入れる
		KotaiFuka.updateKuhaku(kuhaku, 2, false, 1)
		KotaiFuka.updateKuhaku(kuhaku, 2.5, true, 1)
		local matome = KotaiFuka.kuhakuOf(kuhaku, 3, 1)
		expect(matome.kaisu).toBe(1)
		expect(matome.heikin).toBe(1.25)
		expect(matome.saidai).toBe(1.25)
		expect(matome.goukei).toBe(1.75)
		expect(matome.ima).toBe(nil)
		expect(matome.nagai).toEqual({ 1.25 })
	end
)

test("続いている空白も、一番長い秒と合計に入れ、1秒以上なら回数に入れる", function()
	local kuhaku = KotaiFuka.newKuhaku()
	KotaiFuka.updateKuhaku(kuhaku, 10, false, 1)
	-- いないままなら、始まった時刻を保つ
	KotaiFuka.updateKuhaku(kuhaku, 10.25, false, 1)
	expect(kuhaku.since).toBe(10)
	local short = KotaiFuka.kuhakuOf(kuhaku, 10.5, 1)
	expect(short.kaisu).toBe(0)
	expect(short.saidai).toBe(0.5)
	expect(short.ima).toBe(0.5)
	local long = KotaiFuka.kuhakuOf(kuhaku, 17, 1)
	expect(long.kaisu).toBe(1)
	expect(long.saidai).toBe(7)
	expect(long.goukei).toBe(7)
	expect(long.ima).toBe(7)
	expect(long.nagai).toEqual({ 7 })
end)

test("空白の長い順は 5 件までで、回数と平均はすべての空白で数える", function()
	local kuhaku = KotaiFuka.newKuhaku()
	local now = 0
	for _, length in { 1, 6, 2, 5, 3, 4 } do
		KotaiFuka.updateKuhaku(kuhaku, now, false, 1)
		now += length
		KotaiFuka.updateKuhaku(kuhaku, now, true, 1)
		now += 1
	end
	local matome = KotaiFuka.kuhakuOf(kuhaku, now, 1)
	expect(matome.kaisu).toBe(6)
	expect(matome.heikin).toBe(3.5)
	expect(matome.nagai).toEqual({ 6, 5, 4, 3, 2 })
end)

test(
	"判定ごとの当てた数と倒した数を数え、空振りは分布に入れず、同じ行動の判定は1回の技にまとめる",
	function()
		local hantei = KotaiFuka.newHantei()
		-- 通常攻撃の1段目（行動 A1）で 3 体に当てて 1 体倒し、2段目（行動 A2）は空振り
		KotaiFuka.addHantei(hantei, "1:10", "Attack", 3, 1)
		KotaiFuka.addHantei(hantei, "1:10.3", "Attack", 0, 0)
		-- 奥義1回（行動 O1）の判定 3 つで、12 体・9 体・4 体に当てて 8・5・4 体倒す
		KotaiFuka.addHantei(hantei, "1:12", "Ougi", 12, 8)
		KotaiFuka.addHantei(hantei, "1:12", "Ougi", 9, 5)
		KotaiFuka.addHantei(hantei, "1:12", "Ougi", 4, 4)
		local matome = KotaiFuka.hanteiOf(hantei)
		expect(matome.kaisu).toBe(5)
		expect(matome.karaburi).toBe(1)
		expect(matome.ateta.n).toBe(4)
		expect(matome.ateta.max).toBe(12)
		expect(matome.ateta.mean).toBe(7)
		expect(matome.taoshita.max).toBe(8)
		local attack = matome.waza.Attack
		expect(attack.kaisu).toBe(2)
		expect(attack.karaburi).toBe(1)
		expect(attack.ateta.n).toBe(1)
		expect(attack.ikkai).toBe(2)
		expect(attack.ikkaiTaoshita.max).toBe(1)
		local ougi = matome.waza.Ougi
		expect(ougi.kaisu).toBe(3)
		expect(ougi.ikkai).toBe(1)
		expect(ougi.ikkaiTaoshita).toEqual({ n = 1, mean = 17, min = 17, max = 17, p50 = 17, p95 = 17, p99 = 17 })
	end
)

test("攻撃の届く範囲と近くの敵の数は水平の距離で数え、境目の敵も入れる", function()
	local teki = {
		{ x = 6, z = 8 }, -- 10
		{ x = 0, z = 10.5 },
		{ x = -30, z = 0 }, -- 30
		{ x = 21.3, z = 21.3 }, -- 30.1
	}
	local kogeki, chikaku = KotaiFuka.chikakuOf({ x = 0, z = 0 }, teki, 10, 30)
	expect(kogeki).toBe(1)
	expect(chikaku).toBe(3)
	expect(select(2, KotaiFuka.chikakuOf({ x = 0, z = 0 }, {}, 10, 30))).toBe(0)
end)

test("1分あたりの数と、幅の中に入る出来事の一番多い数", function()
	expect(KotaiFuka.maiFun(30, 60)).toBe(30)
	expect(KotaiFuka.maiFun(12, 45)).toBe(16)
	expect(KotaiFuka.maiFun(5, 0)).toBe(nil)
	-- 0.2〜1.1 秒の 4 つが 1 秒の幅に入る（0 と 1.0 は幅の外）
	expect(KotaiFuka.yama({ 3, 1.1, 0, 1.0, 0.2, 0.9 }, 1)).toBe(4)
	expect(KotaiFuka.yama({}, 1)).toBe(0)
	expect(KotaiFuka.yama({ 5 }, 1)).toBe(1)
	expect(KotaiFuka.yama({ 1, 1, 1 }, 0)).toBe(1)
end)

test(
	"Config の負荷の記録の値は、数える間隔が出し入れの判断の間隔以下で、攻撃の届く範囲が近くより狭い",
	function()
		local p = Config.KotaiFuka
		expect(p.Interval > 0 and p.Interval <= Config.GeninKotai.Interval).toBe(true)
		expect(p.MemoryInterval >= p.Interval).toBe(true)
		expect(p.KogekiKyori > 0 and p.KogekiKyori < p.ChikakuKyori).toBe(true)
		-- 空白は数える間隔の数回分より長いものを数える
		expect(p.KuhakuMin >= p.Interval * 2).toBe(true)
		expect(p.MaxByo >= 60).toBe(true)
		expect(p.KeikaiHeartbeat > 0 and p.KeikaiFrame > 0).toBe(true)
		expect(p.KeikaiAkka > 0 and p.KeikaiAkka < 1).toBe(true)
	end
)
