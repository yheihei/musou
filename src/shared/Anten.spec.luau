--!strict
local Anten = require("./Anten")
local Config = require("./Config")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local C = Config.Anten

local function joken(kae: { [string]: boolean }?): Anten.Joken
	local value: Anten.Joken = { sento = true, aizu = true, karada = true, yomikomi = true, matsu = true }
	for key, v in kae or {} do
		(value :: any)[key] = v
	end
	return value
end

test("数値は、黒が残らず、点滅しない並び", function()
	expect(C.Jogen > C.Saitei).toBe(true)
	expect(C.Saitei > 0).toBe(true)
	-- 明けるフェードは 0.5〜1 秒（#352）
	expect(C.Fade >= 0.5 and C.Fade <= 1).toBe(true)
	expect(C.MadoByo > 0).toBe(true)
	expect(C.OchitsukiKaisu >= 1).toBe(true)
	-- 「待って」の外し忘れは、上限の秒より先に切れる
	expect(C.MatsuJogen < C.Jogen).toBe(true)
end)

test(
	"自分が戦場にいるかは、出撃メンバーとしてロビー以外のフェーズにいるかで決める",
	function()
		expect(Anten.sentoOf(nil, true, false)).toBe(false)
		expect(Anten.sentoOf("Lobby", true, false)).toBe(false)
		expect(Anten.sentoOf("EventScene", true, false)).toBe(true)
		expect(Anten.sentoOf("Battle", true, false)).toBe(true)
		expect(Anten.sentoOf("Result", true, false)).toBe(true)
		-- ロビーで待つ途中参加の人と、パーティーにいない人は戦場にいない
		expect(Anten.sentoOf("Battle", true, true)).toBe(false)
		expect(Anten.sentoOf("Battle", false, false)).toBe(false)
	end
)

test(
	"体が出現し直したときに黒にするのは、戦闘のフェーズで準備の合図が立っている間だけ",
	function()
		expect(Anten.shutsugenOf("Battle", true, false, true)).toBe(true)
		-- 決着の演出・イベントシーン・リザルトの間の出現では、勝敗の表示やリザルトを隠さない
		for _, phase in { "Lobby", "EventScene", "Ketchaku", "Result" } do
			expect(Anten.shutsugenOf(phase, true, false, true)).toBe(false)
		end
		expect(Anten.shutsugenOf(nil, true, false, true)).toBe(false)
		-- 合図が下りている間（ロビーへ戻す出現・出撃の準備の途中）と、待機中・パーティーにいない人
		expect(Anten.shutsugenOf("Battle", true, false, false)).toBe(false)
		expect(Anten.shutsugenOf("Battle", true, true, true)).toBe(false)
		expect(Anten.shutsugenOf("Battle", false, false, true)).toBe(false)
	end
)

test("区画の範囲は、中心と大きさの四角の中", function()
	expect(Anten.hannai(0, 0, 0, 0, 100, 200)).toBe(true)
	expect(Anten.hannai(50, -100, 0, 0, 100, 200)).toBe(true)
	expect(Anten.hannai(51, 0, 0, 0, 100, 200)).toBe(false)
	expect(Anten.hannai(0, 101, 0, 0, 100, 200)).toBe(false)
	expect(Anten.hannai(1040, 500, 1000, 500, 100, 100)).toBe(true)
end)

test(
	"黒にすると番号が進み、条件がそろって最低の秒が過ぎたらフェードで明ける",
	function()
		local state = Anten.new()
		expect(state.dan).toBe("Nashi")
		expect(Anten.kurosa(state, 0)).toBe(0)
		state = Anten.kuraku(state, 10, true, "Phase")
		expect(state.dan).toBe("Kuro")
		expect(state.ban).toBe(1)
		expect(state.kikkake).toBe("Phase")
		expect(Anten.kurosa(state, 10)).toBe(1)
		-- 条件がそろっていても、最低の秒までは黒
		local mada = Anten.toki(state, 10 + C.Saitei - 0.01, joken())
		expect(mada).toBe(state)
		state = Anten.toki(state, 10 + C.Saitei, joken())
		expect(state.dan).toBe("Ake")
		expect(state.riyu).toBe("Sorotta")
		expect(state.akeAt).toBe(10 + C.Saitei)
		-- フェードの間は濃さがまっすぐ下がり、終わったら出していない
		expect(Anten.kurosa(state, state.akeAt)).toBe(1)
		expect(Anten.kurosa(state, state.akeAt + C.Fade / 2)).toBeNear(0.5, 1e-6)
		expect(Anten.toki(state, state.akeAt + C.Fade - 0.01, joken())).toBe(state)
		state = Anten.toki(state, state.akeAt + C.Fade, joken())
		expect(state.dan).toBe("Nashi")
		expect(Anten.kurosa(state, 100)).toBe(0)
		-- 出していない間は、時間がたっても何も変わらない
		expect(Anten.toki(state, 200, joken())).toBe(state)
	end
)

test("条件が 1 つでも欠けていれば明けない", function()
	local state = Anten.kuraku(Anten.new(), 0, true, "Phase")
	for _, key in { "aizu", "karada", "yomikomi", "matsu" } do
		expect(Anten.toki(state, 5, joken({ [key] = false }))).toBe(state)
	end
	expect(Anten.sorotta(joken())).toBe(true)
	expect(Anten.sorotta(joken({ sento = false }))).toBe(false)
	expect(Anten.tarinai(joken())).toBe("-")
	expect(Anten.tarinai(joken({ aizu = false, matsu = false }))).toBe("aizu,matsu")
	expect(Anten.tarinai({ sento = false, aizu = false, karada = false, yomikomi = false, matsu = false })).toBe(
		"sento,aizu,karada,yomikomi,matsu"
	)
end)

test("条件が来なくても、上限の秒で必ず明ける", function()
	local nashi: Anten.Joken = { sento = true, aizu = false, karada = false, yomikomi = false, matsu = false }
	local state = Anten.kuraku(Anten.new(), 100, true, "Phase")
	expect(Anten.jogenKita(state, 100 + C.Jogen - 0.01)).toBe(false)
	expect(Anten.toki(state, 100 + C.Jogen - 0.01, nashi)).toBe(state)
	expect(Anten.jogenNokori(state, 100 + C.Jogen - 2)).toBeNear(2, 1e-6)
	expect(Anten.jogenKita(state, 100 + C.Jogen)).toBe(true)
	local aketa = Anten.toki(state, 100 + C.Jogen, nashi)
	expect(aketa.dan).toBe("Ake")
	expect(aketa.riyu).toBe("Jogen")
	-- 画面の側が条件を読めなかったときは、上限だけで明ける
	local betsu = Anten.akeru(state, 100 + C.Jogen, "Jogen")
	expect(betsu.dan).toBe("Ake")
	expect(Anten.jogenKita(betsu, 1000)).toBe(false)
	expect(Anten.jogenNokori(betsu, 0)).toBe(0)
	-- 黒でなければ、明ける合図は何も変えない
	expect(Anten.akeru(betsu, 2000, "Sorotta")).toBe(betsu)
	expect(Anten.akeru(Anten.new(), 0, "Jogen").dan).toBe("Nashi")
end)

test("黒い間に体が何度出現し直しても、上限は延びない", function()
	local nashi: Anten.Joken = { sento = true, aizu = true, karada = false, yomikomi = false, matsu = true }
	local state = Anten.kuraku(Anten.new(), 0, true, "Phase")
	local saisho = state
	local now = 0
	while now < C.Jogen - 1 do
		now += 1
		state = Anten.kuraku(state, now, true, "Shutsugen")
		state = Anten.toki(state, now, nashi)
	end
	-- 重ねた合図は、番号も時計も合図の名前も変えない
	expect(state).toBe(saisho)
	state = Anten.kuraku(state, C.Jogen, true, "Shutsugen")
	state = Anten.toki(state, C.Jogen, nashi)
	expect(state.dan).toBe("Ake")
	expect(state.riyu).toBe("Jogen")
	expect(state.akeAt).toBe(C.Jogen)
end)

test("明けるフェードの間に黒にすると、黒に戻して数え直す", function()
	local state = Anten.kuraku(Anten.new(), 0, true, "Phase")
	state = Anten.toki(state, 3, joken())
	expect(state.dan).toBe("Ake")
	state = Anten.kuraku(state, 3.2, true, "Shutsugen")
	expect(state.dan).toBe("Kuro")
	expect(state.ban).toBe(2)
	expect(state.kuroAt).toBe(3.2)
	expect(state.riyu).toBe(nil)
	expect(state.kikkake).toBe("Shutsugen")
	expect(Anten.kurosa(state, 3.2)).toBe(1)
end)

test("切符を持って着いた黒は、戦場にいるのを見たときに 1 回だけ数え直す", function()
	local lobby = joken({ sento = false, aizu = false, karada = false, yomikomi = false })
	local state = Anten.kuraku(Anten.new(), 0, false, "Tochaku")
	expect(state.mita).toBe(false)
	-- ロビーで待つ間は、条件を見ない（上限だけが効く）
	expect(Anten.toki(state, 5, lobby)).toBe(state)
	expect(Anten.toki(state, 5, joken({ sento = false }))).toBe(state)
	-- フェーズが変わった。ここから組み上がりを待つ
	local machi = joken({ aizu = false })
	state = Anten.toki(state, 8, machi)
	expect(state.dan).toBe("Kuro")
	expect(state.mita).toBe(true)
	expect(state.tokeiAt).toBe(8)
	expect(state.kuroAt).toBe(0)
	expect(state.ban).toBe(1)
	-- 2 回目は数え直さない
	expect(Anten.toki(state, 9, machi)).toBe(state)
	expect(Anten.kuraku(state, 9, true, "Phase")).toBe(state)
	expect(Anten.jogenKita(state, 8 + C.Jogen - 0.01)).toBe(false)
	local aketa = Anten.toki(state, 8 + C.Jogen, machi)
	expect(aketa.riyu).toBe("Jogen")
	-- 最低の秒も、数え直した時刻から
	expect(Anten.toki(state, 8 + C.Saitei - 0.01, joken())).toBe(state)
	expect(Anten.toki(state, 8 + C.Saitei, joken()).riyu).toBe("Sorotta")
end)

test("フェーズを見ないままでも、着いてから上限の秒で明ける", function()
	local lobby = joken({ sento = false, aizu = false })
	local state = Anten.kuraku(Anten.new(), 0, false, "Tochaku")
	local aketa = Anten.toki(state, C.Jogen, lobby)
	expect(aketa.dan).toBe("Ake")
	expect(aketa.riyu).toBe("Jogen")
end)

test("戦場に出ないまま準備が終わったら、すぐ明ける", function()
	local state = Anten.kuraku(Anten.new(), 0, false, "Tochaku")
	local aketa = Anten.yameru(state, 4)
	expect(aketa.dan).toBe("Ake")
	expect(aketa.riyu).toBe("Yameta")
	expect(aketa.akeAt).toBe(4)
	-- 戦場にいるのを見た後の黒と、黒でないときには効かない
	local sento = Anten.kuraku(Anten.new(), 0, true, "Phase")
	expect(Anten.yameru(sento, 1)).toBe(sento)
	expect(Anten.yameru(aketa, 5)).toBe(aketa)
	expect(Anten.yameru(Anten.new(), 5).dan).toBe("Nashi")
end)

test("戦場にいるのを見た後でロビーへ戻ったら、すぐ明ける", function()
	local state = Anten.kuraku(Anten.new(), 0, true, "Shutsugen")
	local aketa = Anten.toki(state, 0.1, joken({ sento = false, aizu = false }))
	expect(aketa.dan).toBe("Ake")
	expect(aketa.riyu).toBe("Modotta")
end)

test("読み込みは、落ち着いた窓が続いたら落ち着いたとみなす", function()
	local renzoku = 0
	expect(Anten.ochitsuita(renzoku)).toBe(false)
	for _ = 1, C.OchitsukiKaisu do
		expect(Anten.ochitsuita(renzoku)).toBe(false)
		renzoku = Anten.shizuka(renzoku, C.OchitsukiKosu, C.YomikomiNokori)
	end
	expect(renzoku).toBe(C.OchitsukiKaisu)
	expect(Anten.ochitsuita(renzoku)).toBe(true)
	-- 部品が多く届いた窓と、読み込みの残りが多い窓で数え直す
	expect(Anten.shizuka(renzoku, C.OchitsukiKosu + 1, 0)).toBe(0)
	expect(Anten.shizuka(renzoku, 0, C.YomikomiNokori + 1)).toBe(0)
	expect(Anten.shizuka(renzoku, 0, 0)).toBe(renzoku + 1)
end)

test("「待って」は名前でまとめ、出してから上限の秒を過ぎた分は数えない", function()
	local machi: { Anten.Machi } = {
		{ namae = "Keshiki", at = 10 },
		{ namae = "Betsu", at = 12 },
		{ namae = "Keshiki", at = 13 },
	}
	expect(Anten.machiNamae({}, 0)).toEqual({})
	expect(Anten.machiNamae(machi, 13)).toEqual({ "Betsu", "Keshiki" })
	expect(Anten.machiNamae(machi, 12 + C.MatsuJogen)).toEqual({ "Keshiki" })
	expect(Anten.machiNamae(machi, 13 + C.MatsuJogen)).toEqual({})
end)

test("条件ごとの時刻は、満たした最初の時刻を持ち、欠けたら消す", function()
	local jikoku: Anten.Jikoku = {}
	local a = Anten.jikokuTsugi(jikoku, joken({ yomikomi = false }), 1)
	expect(a).toEqual({ aizu = 1, karada = 1, matsu = 1 })
	-- 変わらなければ同じ表
	expect(Anten.jikokuTsugi(a, joken({ yomikomi = false }), 2)).toBe(a)
	local b = Anten.jikokuTsugi(a, joken({ karada = false }), 3)
	expect(b).toEqual({ aizu = 1, yomikomi = 3, matsu = 1 })
	local c = Anten.jikokuTsugi(b, joken(), 4)
	expect(c).toEqual({ aizu = 1, karada = 4, yomikomi = 3, matsu = 1 })
end)

test(
	"確認用の文は、段階・足りない条件・明けた理由・黒だった秒を 1 行で出す",
	function()
		local state = Anten.kuraku(Anten.new(), 100, true, "Phase")
		expect(Anten.jotaiBun(Anten.new(), nil, {})).toBe("Nashi")
		expect(Anten.jotaiBun(state, joken({ aizu = false, matsu = false }), { "Keshiki" })).toBe(
			"Kuro ban=1 mita=true tarinai=aizu,matsu machi=Keshiki"
		)
		expect(Anten.jotaiBun(state, nil, {})).toBe("Kuro ban=1 mita=true tarinai=? machi=-")
		-- 条件がそろって明けた。最後にそろったのは読み込み
		local jikoku: Anten.Jikoku = { aizu = 100.5, karada = 100.25, yomikomi = 102, matsu = 101.5 }
		local aketa = Anten.toki(state, 102, joken())
		expect(Anten.jotaiBun(aketa, joken(), {})).toBe("Ake")
		expect(Anten.keisokuBun(aketa, jikoku, {})).toBe(
			"ban=1 kikkake=Phase riyu=Sorotta kuro=2.00 saigo=yomikomi aizu=0.50 karada=0.25 yomikomi=2.00 matsu=1.50 machi=-"
		)
		-- どの条件も最低の秒より前にそろっていたら、最後は最低の秒
		local hayai: Anten.Jikoku = { aizu = 100, karada = 100, yomikomi = 100, matsu = 100 }
		local sugu = Anten.toki(state, 100 + C.Saitei, joken())
		expect(string.find(Anten.keisokuBun(sugu, hayai, {}), "saigo=saitei", 1, true) ~= nil).toBe(true)
		-- 上限で明けた。満たしていない条件は -、効いていた「待って」の名前を残す
		local jogen = Anten.akeru(state, 100 + C.Jogen, "Jogen")
		expect(Anten.keisokuBun(jogen, { aizu = 100.5 }, { "Betsu", "Keshiki" })).toBe(
			string.format(
				"ban=1 kikkake=Phase riyu=Jogen kuro=%.2f saigo=- aizu=0.50 karada=- yomikomi=- matsu=- machi=Betsu+Keshiki",
				C.Jogen
			)
		)
	end
)

test(
	"戦場が見えるようになった明け方は、戦場にいるのを見た黒が条件か上限で明けたときだけ",
	function()
		local kuro = Anten.kuraku(Anten.new(), 100, true, "Phase")
		-- 出していない・まだ黒い間は違う
		expect(Anten.mietaOf(Anten.new())).toBe(false)
		expect(Anten.mietaOf(kuro)).toBe(false)
		-- 条件がそろって明けた・上限で明けた
		expect(Anten.mietaOf(Anten.toki(kuro, 102, joken()))).toBe(true)
		expect(Anten.mietaOf(Anten.toki(kuro, 100 + C.Jogen, joken({ aizu = false })))).toBe(true)
		-- ロビーへ戻って明けた（全員が抜けた）
		local modotta = Anten.toki(kuro, 101, joken({ sento = false }))
		expect(modotta.riyu).toBe("Modotta")
		expect(Anten.mietaOf(modotta)).toBe(false)
		-- 切符を持って着いて、戦場に出ないまま明けた（中止）・戦場を見ないまま上限で明けた
		local tochaku = Anten.kuraku(Anten.new(), 100, false, "Tochaku")
		expect(Anten.mietaOf(Anten.yameru(tochaku, 101))).toBe(false)
		expect(Anten.mietaOf(Anten.toki(tochaku, 100 + C.Jogen, joken({ sento = false })))).toBe(false)
		-- 着いた後に戦場を見て、条件がそろって明けた
		local mita = Anten.toki(tochaku, 103, joken({ yomikomi = false }))
		expect(Anten.mietaOf(Anten.toki(mita, 105, joken()))).toBe(true)
		-- 明けるフェードが終わった後は、もう知らせる時ではない
		local owari = Anten.toki(Anten.toki(kuro, 102, joken()), 102 + C.Fade + 0.5, joken())
		expect(owari.dan).toBe("Nashi")
		expect(Anten.mietaOf(owari)).toBe(false)
	end
)
