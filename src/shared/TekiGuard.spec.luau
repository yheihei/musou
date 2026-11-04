--!strict
local Config = require("./Config")
local Kata = require("./Kata")
local TekiGuard = require("./TekiGuard")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local PARAMS = Config.TekiGuard
-- 受ける側は原点に立って -Z を向き、相手は正面の 5 スタッド先からこちらへ攻撃する
local HERE = vector.create(0, 0, 0)
local NORTH = vector.create(0, 0, -1)
local SOUTH = vector.create(0, 0, 1)
local FRONT = vector.create(0, 0, -5)
local BACK = vector.create(0, 0, 5)
local SIDE = vector.create(5, 0, 0)

test(
	"階級は役目と明示の表で決まり、開始率は 一般 < 名前あり = 首領（#108 の PM判断 2026-11-04 22:45）",
	function()
		expect(TekiGuard.kaikyuOf(PARAMS, "ShikenJonin1", false)).toBe("Ippan")
		expect(TekiGuard.kaikyuOf(PARAMS, "Karma", false)).toBe("Namae")
		expect(TekiGuard.kaikyuOf(PARAMS, "Aun", false)).toBe("Namae")
		expect(TekiGuard.kaikyuOf(PARAMS, "Atoza", true)).toBe("Shuryo")
		-- 表にいても首領の役目なら首領、名前の文字列は見ない
		expect(TekiGuard.kaikyuOf(PARAMS, "Karma", true)).toBe("Shuryo")
		expect(TekiGuard.kaikyuOf(PARAMS, "ShikenShuryo", true)).toBe("Shuryo")
		expect(PARAMS.Ritsu.Ippan).toBe(0.15)
		-- 名前ありはアトザと同じ（#108 の PM判断 2026-11-04 22:45）
		expect(PARAMS.Ritsu.Namae).toBe(0.65)
		expect(PARAMS.Ritsu.Shuryo).toBe(0.65)
	end
)

test(
	"通常攻撃とチャージ攻撃は防げ、奥義・秘計・種類の無い当たりは防がない（#108 の案）",
	function()
		expect(TekiGuard.fusegeru(PARAMS, "Attack")).toBe(true)
		expect(TekiGuard.fusegeru(PARAMS, "ChargeKogeki")).toBe(true)
		expect(TekiGuard.fusegeru(PARAMS, "GuardCounter")).toBe(false)
		expect(TekiGuard.fusegeru(PARAMS, "Ougi")).toBe(false)
		expect(TekiGuard.fusegeru(PARAMS, "Hikei")).toBe(false)
		expect(TekiGuard.fusegeru(PARAMS, nil)).toBe(false)
		expect(TekiGuard.fusegeru(PARAMS, "Nanika")).toBe(false)
	end
)

test(
	"機会になるのは、届く距離の中で相手が正面にいて、攻撃がこちらへ向いているときだけ（#108）",
	function()
		expect(TekiGuard.kikai(PARAMS, HERE, NORTH, FRONT, SOUTH, 10)).toBe(true)
		-- 届かない
		expect(TekiGuard.kikai(PARAMS, HERE, NORTH, vector.create(0, 0, -20), SOUTH, 10)).toBe(false)
		-- 背面と側面の相手
		expect(TekiGuard.kikai(PARAMS, HERE, NORTH, BACK, NORTH, 10)).toBe(false)
		expect(TekiGuard.kikai(PARAMS, HERE, NORTH, SIDE, vector.create(-1, 0, 0), 10)).toBe(false)
		-- 相手が背を向けて攻撃している
		expect(TekiGuard.kikai(PARAMS, HERE, NORTH, FRONT, NORTH, 10)).toBe(false)
	end
)

test("攻撃の段の届く距離は判定の形の一番遠い所に前進量を足す（#108）", function()
	expect(TekiGuard.todokuOf({
		Startup = 0,
		Active = 0,
		Recovery = 0,
		CancelFrom = 0,
		Advance = 1.5,
		Hits = {
			{ Shape = { Kind = "Box", Range = 7, Width = 8 }, Power = 1, Reaction = "Flinch", Knockback = 0 },
			{ Shape = { Kind = "Sphere", Radius = 9 }, Power = 1, Reaction = "Flinch", Knockback = 0 },
		},
	})).toBe(10.5)
	expect(TekiGuard.todokuOf({
		Startup = 0,
		Active = 0,
		Recovery = 0,
		CancelFrom = 0,
		Advance = 3,
	})).toBe(0)
	-- 手裏剣の直線も測る
	expect(TekiGuard.todokuOf(Config.Bukishu.Shuriken.Attack[3]) >= 30).toBe(true)
	expect(TekiGuard.todokuOf(Config.Bukishu.Shuriken.Attack[1]) > 7).toBe(true)
end)

test(
	"外れたらその機会では構えず、当たったら反応の猶予の後に構え、上限で解いて間隔の間は引かない（#108）",
	function()
		local jotai = TekiGuard.new()
		local same, hazure = TekiGuard.hiku(jotai, 10, 0.45, 0.45, PARAMS.Hanno)
		expect(hazure).toBe("Hazure")
		expect(same).toBe(jotai)
		expect(TekiGuard.ugokanai(same)).toBe(false)

		local yotei, ataru = TekiGuard.hiku(jotai, 10, 0.45, 0.44, PARAMS.Hanno)
		expect(ataru).toBe("Ataru")
		expect(yotei.yoteiAt).toBe(10 + PARAMS.Hanno)
		expect(TekiGuard.kamaeChu(yotei, 10)).toBe(false)
		expect(TekiGuard.ugokanai(yotei)).toBe(true)
		-- 猶予の間と構えの間は引き直さない
		local _, mada = TekiGuard.hiku(yotei, 10.01, 1, 0, PARAMS.Hanno)
		expect(mada).toBe("Mada")

		local kamae = TekiGuard.kamaeru(yotei, 10.1, PARAMS.Keizoku, PARAMS.Joshi)
		expect(kamae.yoteiAt).toBe(nil)
		expect(TekiGuard.kamaeChu(kamae, 10.1)).toBe(true)
		expect(TekiGuard.kamaeChu(kamae, 10.1 + PARAMS.Keizoku)).toBe(false)
		local _, mada2 = TekiGuard.hiku(kamae, 10.2, 1, 0, PARAMS.Hanno)
		expect(mada2).toBe("Mada")

		local yameta = TekiGuard.yameru(kamae, 11, PARAMS.Kankaku)
		expect(TekiGuard.ugokanai(yameta)).toBe(false)
		expect(yameta.tsugiAt).toBe(11 + PARAMS.Kankaku)
		local _, kankaku = TekiGuard.hiku(yameta, 11 + PARAMS.Kankaku / 2, 1, 0, PARAMS.Hanno)
		expect(kankaku).toBe("Mada")
		local _, again = TekiGuard.hiku(yameta, 11 + PARAMS.Kankaku, 1, 0, PARAMS.Hanno)
		expect(again).toBe("Ataru")
	end
)

test("反応の猶予の間に解いたら間隔を空けない（#108）", function()
	local yotei = TekiGuard.hiku(TekiGuard.new(), 10, 1, 0, PARAMS.Hanno)
	local yameta = TekiGuard.yameru(yotei, 10.05, PARAMS.Kankaku)
	expect(yameta.yoteiAt).toBe(nil)
	local _, again = TekiGuard.hiku(yameta, 10.06, 1, 0, PARAMS.Hanno)
	expect(again).toBe("Ataru")
end)

test("構えの間だけ、正面の当たりを防ぐ。側面と背面は防がない（#108）", function()
	local kamae = TekiGuard.kamaeru(TekiGuard.new(), 10, 1, 3)
	expect(TekiGuard.fusegu(PARAMS, kamae, 10.5, HERE, NORTH, FRONT)).toBe(true)
	expect(TekiGuard.fusegu(PARAMS, kamae, 10.5, HERE, NORTH, BACK)).toBe(false)
	expect(TekiGuard.fusegu(PARAMS, kamae, 10.5, HERE, NORTH, SIDE)).toBe(false)
	-- 解いた後
	expect(TekiGuard.fusegu(PARAMS, kamae, 11, HERE, NORTH, FRONT)).toBe(false)
	expect(TekiGuard.fusegu(PARAMS, TekiGuard.new(), 10.5, HERE, NORTH, FRONT)).toBe(false)
	-- 押し戻されて位置が変わった後も、今の位置と向きで測り直す
	local moved = vector.create(0, 0, -6)
	expect(TekiGuard.fusegu(PARAMS, kamae, 10.5, moved, NORTH, FRONT)).toBe(false)
end)

test(
	"防いだ数ではめの用意を始めるのは、構えの間は待ち、解いて反撃へ進むと決めた判断では待たない（#108。fb67320 の後にチャージが先に出た）",
	function()
		local yotei = TekiGuard.hiku(TekiGuard.new(), 10, 1, 0, PARAMS.Hanno)
		expect(TekiGuard.hamariWoMatsu(yotei)).toBe(true)
		local kamae = TekiGuard.kamaeru(yotei, 10.1, PARAMS.Keizoku, PARAMS.Joshi)
		expect(TekiGuard.hamariWoMatsu(kamae)).toBe(true)
		expect(TekiGuard.hamariWoMatsu(kamae, false)).toBe(true)
		-- 解く時刻を過ぎて反撃を決めた。次の判断までは構えたまま（ugokanai）でも、はめの見張りは防いだ数を見る
		expect(TekiGuard.ugokanai(kamae)).toBe(true)
		expect(TekiGuard.hamariWoMatsu(kamae, true)).toBe(false)
		-- 構えていなければ待たない
		expect(TekiGuard.hamariWoMatsu(TekiGuard.new())).toBe(false)
		expect(TekiGuard.hamariWoMatsu(TekiGuard.yameru(kamae, 11, PARAMS.Kankaku))).toBe(false)
	end
)

test("引数の状態を書き換えない（#108）", function()
	local jotai = TekiGuard.new()
	TekiGuard.hiku(jotai, 10, 1, 0, PARAMS.Hanno)
	TekiGuard.kamaeru(jotai, 10, 1, 3)
	expect(jotai.yoteiAt).toBe(nil)
	expect(jotai.kamaeMade).toBe(nil)
	local kamae = TekiGuard.kamaeru(jotai, 10, 1, 3)
	TekiGuard.uketa(kamae, 10.5, 0.9)
	expect(kamae.fuseida).toBe(0)
	TekiGuard.yameru(kamae, 10.5, PARAMS.Kankaku)
	expect(kamae.kamaeMade).toBe(11)
end)

test(
	"一度構えたら後の段で引き直さず、防ぐたびに残りを 0.9 秒まで延ばし、始めから 3 秒で打ち切る（#108 の PM判断 2026-11-04 22:45）",
	function()
		expect(PARAMS.Iji).toBe(0.9)
		expect(PARAMS.Joshi).toBe(3)
		local kamae = TekiGuard.kamaeru(TekiGuard.new(), 10, PARAMS.Keizoku, PARAMS.Joshi)
		-- 構えの間は引かない
		local _, kuji = TekiGuard.hiku(kamae, 10.5, 1, 0, PARAMS.Hanno)
		expect(kuji).toBe("Mada")
		expect(TekiGuard.hangekiSuru(kamae)).toBe(false)
		-- 残りが 0.9 秒より長ければ短くしない
		local mada = TekiGuard.uketa(kamae, 10.1, PARAMS.Iji)
		expect(mada.kamaeMade).toBe(10 + PARAMS.Keizoku)
		expect(mada.fuseida).toBe(1)
		expect(TekiGuard.hangekiSuru(mada)).toBe(true)
		-- 0.3 秒ごとに防ぎ続けると延びるが、3 秒で止まる
		local jotai = kamae
		local at = 10
		while at < 16 do
			at += 0.3
			if not TekiGuard.kamaeChu(jotai, at) then
				break
			end
			jotai = TekiGuard.uketa(jotai, at, PARAMS.Iji)
			expect((jotai.kamaeMade :: number) <= 13 + 1e-9).toBe(true)
		end
		expect(at >= 12.99 and at <= 13.31).toBe(true)
		expect(jotai.kamaeMade).toBe(13)
		-- 解くと間隔が残り、防いだ数は消える
		local yameta = TekiGuard.yameru(jotai, 13, PARAMS.Kankaku)
		expect(yameta.tsugiAt).toBe(13 + PARAMS.Kankaku)
		expect(yameta.fuseida).toBe(0)
		expect(yameta.kamaeJoshi).toBe(nil)
		expect(TekiGuard.ugokanai(yameta)).toBe(false)
		-- 構えていなければ何もしない
		local nashi = TekiGuard.new()
		expect(TekiGuard.uketa(nashi, 10, PARAMS.Iji)).toBe(nashi)
		-- 解く時刻を過ぎても、解くまでは動かない（反撃を決めてから動く）
		expect(TekiGuard.kamaeChu(kamae, 12)).toBe(false)
		expect(TekiGuard.ugokanai(kamae)).toBe(true)
		-- 窓口で長く構えさせたら、その秒を上限にする
		local nagai = TekiGuard.kamaeru(TekiGuard.new(), 10, 8, PARAMS.Joshi)
		expect(nagai.kamaeJoshi).toBe(18)
	end
)

test(
	"反撃へ渡す間は期限までで、防いでも延びず、1 回の構えは最大 3.3 秒（#108 の PM判断 2026-11-05 07:30）",
	function()
		expect(TekiGuard.saidaiByo(PARAMS)).toBeNear(3.3, 1e-9)
		local tsunagi = PARAMS.Tsunagi
		-- 上限まで構えて解く判断
		local kamae = TekiGuard.kamaeru(TekiGuard.new(), 0, PARAMS.Keizoku, PARAMS.Joshi)
		local joshi = TekiGuard.tsunagu(TekiGuard.uketa(kamae, 2.9, PARAMS.Iji), 3, tsunagi)
		expect(TekiGuard.kamaeChu(joshi, 3 + tsunagi - 0.01)).toBe(true)
		expect(TekiGuard.kamaeChu(joshi, 3 + tsunagi)).toBe(false)
		local uketa = TekiGuard.uketa(joshi, 3.1, PARAMS.Iji)
		expect(uketa.kamaeMade).toBe(3 + tsunagi)
		expect(uketa.fuseida).toBe(2)
		-- 上限より早く解く判断でも、反撃へ渡す間に防いで残りが延びない（今までは Iji 秒ぶん延びた数が残っていた）
		local hayai = TekiGuard.tsunagu(TekiGuard.uketa(kamae, 0.3, PARAMS.Iji), 1.2, tsunagi)
		local mata = TekiGuard.uketa(hayai, 1.3, PARAMS.Iji)
		expect(mata.kamaeMade).toBe(1.2 + tsunagi)
		-- 引数の状態を書き換えない
		expect(kamae.kamaeMade).toBe(PARAMS.Keizoku)
	end
)

test(
	"チャージの型の表は実在する型だけで、無双を含まず、固有の型を持つ 3 人にも一般にもある（#108）",
	function()
		for id in PARAMS.Charge do
			local entry = Kata.get(id)
			if not entry then
				error(`{id} は型に無い`)
			end
			expect(entry.def.MusouHatsudo == nil).toBe(true)
			expect(entry.def.Weight > 0).toBe(true)
		end
		for _, id in { "Karma", "Aun", "Atoza" } do
			expect(#TekiGuard.chargeOf(PARAMS, Kata.listOf(false, nil, id)) >= 1).toBe(true)
		end
		expect(#TekiGuard.chargeOf(PARAMS, Kata.listOf(false, nil, "ShikenJonin1")) >= 1).toBe(true)
		expect(#TekiGuard.chargeOf(PARAMS, Kata.listOf(true, nil, "ShikenShuryo")) >= 3).toBe(true)
		-- 通常の 3 連撃は入れない
		for _, id in
			{
				"KarmaKama",
				"KarmaKeri",
				"KarmaNage",
				"AunHarai",
				"AunKaeshi",
				"AunTataki",
				"AtozaHarai",
				"AtozaKachiage",
				"AtozaTataki",
				"Kesagiri",
				"Renzan",
			}
		do
			expect(PARAMS.Charge[id]).toBe(nil)
		end
	end
)
