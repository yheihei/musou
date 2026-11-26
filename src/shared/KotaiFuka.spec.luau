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
	"基準（旧既定の 40 体など）と比べて p95 が割合以上大きければ悪いとみなし、どちらかが無ければ悪いとしない",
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
	"上限に届いた判断が続いた一番多い回数を、届かない判断で数え直して残す",
	function()
		local kiroku = KotaiFuka.newTodokanai()
		local function add(present: number)
			KotaiFuka.addTodokanai(
				kiroku,
				KotaiFuka.todokanai(shindan({ cap = 40, present = present, quota = 40 })),
				0.5
			)
		end
		add(40)
		add(40)
		add(38)
		add(40)
		add(41)
		add(40)
		expect(kiroku.todoita).toBe(5)
		expect(kiroku.renzokuSaidai).toBe(3)
		expect(kiroku.renzoku).toBe(3)
		add(30)
		expect(kiroku.renzoku).toBe(0)
		expect(kiroku.renzokuSaidai).toBe(3)
	end
)

test(
	"時間の振り分けは、攻撃の届く範囲の下忍・上忍と首領・動く速さの順に決める",
	function()
		expect(KotaiFuka.jotaiOf(1, true, 10, 2)).toBe("Sento")
		expect(KotaiFuka.jotaiOf(0, true, 10, 2)).toBe("Jonin")
		expect(KotaiFuka.jotaiOf(0, false, 2.1, 2)).toBe("Idou")
		-- 速さが IdouSokudo ちょうどは手待ち
		expect(KotaiFuka.jotaiOf(0, false, 2, 2)).toBe("Machi")
		expect(KotaiFuka.jotaiOf(0, false, 0, 2)).toBe("Machi")
	end
)

-- 出撃メンバーの様子（省いた値は 0）
local function yosu(t: number, x: number, values: { [string]: number }?, jonin: boolean?): KotaiFuka.Yosu
	local v = values or {}
	return { t = t, x = x, z = 0, kogeki = v.kogeki or 0, chikaku = v.chikaku or 0, jonin = jonin == true }
end

test(
	"時間の内訳は、間隔の始めの様子と間隔の間に動いた速さで、交戦・上忍と首領・移動・手待ち（近くに下忍がいる・いない）に分ける",
	function()
		local jikan = KotaiFuka.newJikan()
		-- 0〜1 秒は攻撃の届く範囲に下忍がいる（その場で斬る）
		KotaiFuka.susumeJikan(jikan, yosu(0, 0, { kogeki = 2, chikaku = 3 }), nil, 2, 1)
		KotaiFuka.susumeJikan(jikan, yosu(1, 0, { chikaku = 1 }), nil, 2, 1)
		-- 1〜2 秒は近くに下忍がいて、その場で待つ（手待ち・近くにいる）
		KotaiFuka.susumeJikan(jikan, yosu(2, 0.5, nil, true), nil, 2, 1)
		-- 2〜3 秒は近くに下忍がいなくて、上忍が攻撃の届く範囲にいる
		KotaiFuka.susumeJikan(jikan, yosu(3, 0.5), nil, 2, 1)
		-- 3〜5 秒は下忍がいない。3〜4 秒は 5 スタッド動き（移動）、4〜5 秒は止まる（手待ち・近くにいない）
		KotaiFuka.susumeJikan(jikan, yosu(4, 5.5), nil, 2, 1)
		KotaiFuka.susumeJikan(jikan, yosu(5, 5.5, { chikaku = 2 }), nil, 2, 1)
		local matome = KotaiFuka.jikanOf(jikan, 5, 1)
		expect(matome.sento).toBe(1)
		expect(matome.machiChikaku).toBe(1)
		expect(matome.jonin).toBe(1)
		expect(matome.idou).toBe(1)
		expect(matome.machiNashi).toBe(1)
		expect(matome.machi).toBe(2)
		expect(matome.byo).toBe(5)
		-- 空白は 2〜5 秒（上忍だけが近い 2〜3 秒も、近くに下忍がいないので空白）。始まりは撃破の後でない
		expect(#jikan.owatta).toBe(1)
		expect(jikan.owatta[1].byo).toBe(3)
		expect(jikan.owatta[1].shurui).toBe("Sonota")
		expect(jikan.owatta[1].uchiwake).toEqual({ idou = 1, machi = 1, jonin = 1 })
		expect(matome.kuhaku.kaisu).toBe(1)
		expect(matome.kuhaku.shurui.Sonota).toEqual({ kaisu = 1, goukei = 3 })
		expect(matome.nagai).toEqual({ { byo = 3, shurui = "Sonota", idou = 1, machi = 1, jonin = 1 } })
		expect(matome.ima).toBe(nil)
		expect(matome.sonota).toEqual({ 3 })
		-- 空白の中の内訳の合計は、空白の長さ
		local uchiwake = jikan.owatta[1].uchiwake
		expect(uchiwake.idou + uchiwake.machi + uchiwake.jonin).toBe(jikan.owatta[1].byo)
	end
)

test(
	"倒してから GekihaGo 秒の内に始まった空白は撃破の後の再出現の時間に数え、記録の終わりで続いているものは打ち切りにする",
	function()
		local jikan = KotaiFuka.newJikan()
		KotaiFuka.susumeJikan(jikan, yosu(0, 0, { kogeki = 1, chikaku = 1 }), nil, 2, 1)
		-- 0.1 秒に倒し、0.25 秒に近くの下忍がいなくなる（撃破の後）。2.25 秒に増援が近くに来る
		KotaiFuka.susumeJikan(jikan, yosu(0.25, 0), 0.1, 2, 1)
		KotaiFuka.susumeJikan(jikan, yosu(1.25, 0), 0.1, 2, 1)
		KotaiFuka.susumeJikan(jikan, yosu(2.25, 4, { chikaku = 1 }), 0.1, 2, 1)
		-- 倒してから 1 秒を過ぎて始まった空白は撃破の後でない（離れた）
		KotaiFuka.susumeJikan(jikan, yosu(3.25, 4), 2.2, 2, 1)
		KotaiFuka.susumeJikan(jikan, yosu(3.5, 4, { chikaku = 1 }), 2.2, 2, 1)
		-- 短い撃破の後の空白（0.5 秒）も再出現の時間に入れる
		KotaiFuka.susumeJikan(jikan, yosu(4, 4), 3.9, 2, 1)
		KotaiFuka.susumeJikan(jikan, yosu(4.5, 4, { chikaku = 1 }), 3.9, 2, 1)
		-- 最後の撃破の後の空白は記録の終わりで続いている
		KotaiFuka.susumeJikan(jikan, yosu(5, 4), 4.8, 2, 1)
		KotaiFuka.susumeJikan(jikan, yosu(6, 4), 4.8, 2, 1)
		local matome = KotaiFuka.jikanOf(jikan, 6.5, 1)
		expect(matome.saishutsugen).toEqual({ 2, 0.5 })
		-- 0.25〜1.25 秒は止まって待ち、1.25〜2.25 秒は 4 スタッド動く
		expect(matome.saishutsugenUchiwake).toEqual({ idou = 1, machi = 1.5, jonin = 0 })
		expect(matome.sonota).toEqual({ 0.25 })
		expect(matome.uchikiri).toEqual({ 1.5 })
		expect(matome.ima).toEqual({ byo = 1.5, shurui = "Gekiha", idou = 0, machi = 1, jonin = 0 })
		-- KuhakuMin 1 秒以上の空白は、撃破の後の 2 秒と続いている 1.5 秒
		expect(matome.kuhaku.kaisu).toBe(2)
		expect(matome.kuhaku.shurui.Gekiha).toEqual({ kaisu = 2, goukei = 3.5 })
		expect(matome.kuhaku.shurui.Sonota).toEqual({ kaisu = 0, goukei = 0 })
		expect(matome.nagai[1].byo).toBe(2)
		expect(matome.nagai[2].byo).toBe(1.5)
	end
)

test("倒れて数えなかった間は時間の内訳に入れず、次に数えた時から続ける", function()
	local jikan = KotaiFuka.newJikan()
	KotaiFuka.susumeJikan(jikan, yosu(0, 0, { kogeki = 1, chikaku = 1 }), nil, 2, 1)
	KotaiFuka.susumeJikan(jikan, yosu(1, 0, { kogeki = 1, chikaku = 1 }), nil, 2, 1)
	KotaiFuka.yasumuJikan(jikan)
	KotaiFuka.susumeJikan(jikan, yosu(9, 50, { kogeki = 1, chikaku = 1 }), nil, 2, 1)
	KotaiFuka.susumeJikan(jikan, yosu(10, 50, { kogeki = 1, chikaku = 1 }), nil, 2, 1)
	local matome = KotaiFuka.jikanOf(jikan, 10, 1)
	expect(matome.byo).toBe(2)
	expect(matome.sento).toBe(2)
	expect(matome.idou).toBe(0)
end)

test("一番近い拠点を水平の距離で選び、拠点が無ければ nil", function()
	local kyoten = {
		{ id = "K1", name = "西の砦", gun = "Tekigun", x = 100, z = 0 },
		{ id = "K2", name = "本陣", gun = "Mikatagun", x = 0, z = 30 },
	}
	local best, kyori = KotaiFuka.chikaiKyoten({ x = 0, z = 0 }, kyoten)
	expect(best and best.id).toBe("K2")
	expect(kyori).toBe(30)
	local none, noneKyori = KotaiFuka.chikaiKyoten({ x = 0, z = 0 }, {})
	expect(none).toBe(nil)
	expect(noneKyori).toBe(nil)
end)

test(
	"需要の山は、しきい値以上の判断の回数と続いた場面の数を数え、BamenJuyo を超えた続きを場面にして始まりと終わりと最大を残す",
	function()
		local juyo = KotaiFuka.newJuyo({ 40, 48, 60 })
		local calls = 0
		local function basho(): any
			calls += 1
			return { kyoten = `K{calls}` }
		end
		local function add(t: number, demand: number, present: number, groups: number?)
			KotaiFuka.addJuyo(
				juyo,
				t,
				shindan({ demand = demand, present = present, groups = groups or 1 }),
				40,
				2,
				basho
			)
		end
		add(0, 30, 30)
		add(0.5, 40, 38)
		add(1, 44, 40, 2)
		add(1.5, 52, 40, 3)
		add(2, 50, 40, 3)
		add(2.5, 40, 39)
		add(3, 62, 40, 4)
		add(3.5, 20, 20)
		-- 3 つ目の場面は一覧の上限（2 件）を超えるので数だけ
		add(4, 41, 41)
		add(4.5, 45, 41)
		expect(juyo.saidai).toBe(62)
		expect(juyo.kaisu).toEqual({ 8, 3, 1 })
		expect(juyo.bamenKazu).toEqual({ 2, 2, 1 })
		expect(#juyo.bamen).toBe(2)
		expect(juyo.bamen[1]).toEqual({
			hajime = 1,
			owari = 2.5,
			juyo = 52,
			present = 40,
			groups = 3,
			basho = { kyoten = "K2" },
		})
		expect(juyo.bamen[2]).toEqual({
			hajime = 3,
			owari = 3.5,
			juyo = 62,
			present = 40,
			groups = 4,
			basho = { kyoten = "K3" },
		})
		expect(juyo.hoka).toBe(1)
		expect(juyo.naka).toBe(true)
		-- 一覧に入れない場面では場所を調べない
		expect(calls).toBe(3)
	end
)

test("需要が超えた場面が記録の終わりで続いていれば、終わりの秒は nil のまま", function()
	local juyo = KotaiFuka.newJuyo({ 40 })
	KotaiFuka.addJuyo(juyo, 0, shindan({ demand = 41, present = 30 }), 40, 20, nil)
	KotaiFuka.addJuyo(juyo, 0.5, shindan({ demand = 45, present = 35 }), 40, 20, nil)
	expect(juyo.bamen[1].owari).toBe(nil)
	expect(juyo.bamen[1].juyo).toBe(45)
	expect(juyo.bamen[1].present).toBe(35)
	expect(juyo.bamen[1].basho).toBe(nil)
end)

test(
	"既定の上限 160 では、需要が旧既定の上限 40（場面の需要）を超えても上限に届いたことにはせず、届いたかは今の上限で数える（#76 の PM判断 2026-10-24 09:38。上限は 2026-11-27 の本人の指示で 80 から 160）",
	function()
		local cap = Config.GeninKotai.MaxKotai
		local p = Config.KotaiFuka
		expect(cap).toBe(160)
		local juyo = KotaiFuka.newJuyo(p.JuyoShikii)
		local kiroku = KotaiFuka.newTodokanai()
		local function add(t: number, demand: number, present: number)
			-- 近くの兵数で決まるまとまりの枠は、需要と上限の小さいほう
			local s = shindan({ cap = cap, demand = demand, present = present, quota = math.min(demand, cap) })
			KotaiFuka.addTodokanai(kiroku, KotaiFuka.todokanai(s), 0.5)
			KotaiFuka.addJuyo(juyo, t, s, p.BamenJuyo, p.BamenMax, nil)
		end
		-- 需要 50 で 46 体（旧既定の 40 は超えたが、今の上限 160 には兵が足りずに届かない）
		add(0, 50, 46)
		-- 需要 190 で上限の 160 体
		add(0.5, 190, 160)
		-- 場面は需要が 40 を超えた続きの1つ。上限に届いたのは 160 体の判断だけ
		expect(#juyo.bamen).toBe(1)
		expect(juyo.bamen[1].juyo).toBe(190)
		expect(kiroku.kaisu).toBe(2)
		expect(kiroku.todoita).toBe(1)
		-- 届かない 114 のうち、兵が足りない分は上限 160 と近くの兵数で決まる枠 50 の差の 110（判断の間隔 0.5 秒）
		expect(kiroku.riyuByo.heisu).toBe(55)
		-- 需要が今の上限以上だった判断も1回
		expect(juyo.kaisu[table.find(p.JuyoShikii, cap) :: number]).toBe(1)
	end
)

test(
	"描画の様子は、1×1 の窓を最小化、RenderStepped 0 回を背面、Heartbeat より少ない描画を間引きとし、ほかを前面にする",
	function()
		expect(KotaiFuka.byogaOf(900, 3600, 0, 0.9)).toBe("Kanbiki")
		expect(KotaiFuka.byogaOf(3590, 3600, 0, 0.9)).toBe("Zenmen")
		expect(KotaiFuka.byogaOf(3600, 3600, 3, 0.9)).toBe("Saishoka")
		expect(KotaiFuka.byogaOf(0, 3600, 0, 0.9)).toBe("Haimen")
		-- 重くて両方が同じに落ちたときは前面のまま
		expect(KotaiFuka.byogaOf(1800, 1800, 0, 0.9)).toBe("Zenmen")
	end
)

test(
	"入力の反応は、待機の間に空けて送った行動と次の行動の始まりを組にし、送り直しと行動の間の送信は測らない",
	function()
		local hannou = KotaiFuka.newHannou()
		-- 10 秒に待機から送り、0.05 秒後に始まりが届く。押しっぱなしの送り直し（0.1 秒ごと）は測らない
		KotaiFuka.soshin(hannou, 10, true, 0.5, 1)
		KotaiFuka.hajimari(hannou, 10.05, 1)
		KotaiFuka.soshin(hannou, 10.1, false, 0.5, 1)
		KotaiFuka.soshin(hannou, 10.2, true, 0.5, 1)
		KotaiFuka.hajimari(hannou, 10.4, 1)
		-- 行動の間（待機でない）に空けて送った分は測らない
		KotaiFuka.soshin(hannou, 12, false, 0.5, 1)
		KotaiFuka.hajimari(hannou, 12.3, 1)
		-- 始まりが 1 秒の内に届かなければ届かなかったに数え、次の送信を測る
		KotaiFuka.soshin(hannou, 14, true, 0.5, 1)
		KotaiFuka.soshin(hannou, 16, true, 0.5, 1)
		KotaiFuka.hajimari(hannou, 16.08, 1)
		-- 始まりを待っている間に送り直しても、最初の送信と組にする
		KotaiFuka.soshin(hannou, 18, true, 0.5, 1)
		KotaiFuka.soshin(hannou, 18.1, true, 0.5, 1)
		KotaiFuka.hajimari(hannou, 18.12, 1)
		-- 記録の終わりで待っている送信
		KotaiFuka.soshin(hannou, 20, true, 0.5, 1)
		local matome = KotaiFuka.hannouOf(hannou, 20.5, 1)
		expect(matome.soshin).toBe(9)
		expect(matome.taisho).toBe(5)
		expect(matome.kumi).toBe(3)
		expect(matome.nashi).toBe(1)
		expect(matome.machi).toBe(1)
		expect(KotaiFuka.marume(matome.ms, 1)).toEqual({
			n = 3,
			mean = 83.3,
			min = 50,
			max = 120,
			p50 = 80,
			p95 = 120,
			p99 = 120,
		})
		-- 待っている送信も 1 秒を過ぎたら届かなかったに数える
		expect(KotaiFuka.hannouOf(hannou, 21.5, 1).nashi).toBe(2)
	end
)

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
