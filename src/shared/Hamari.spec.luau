--!strict
local Config = require("./Config")
local Hamari = require("./Hamari")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local PARAMS: Hamari.Params = { Kata = "X", Genkai = 8, Kaiho = 0.75, Kigen = 6, Todoku = 28 }

-- 時刻 from から to まで 0.25 秒ごとに様子 yosu で進める
local function susumu(jotai: Hamari.Jotai, from: number, to: number, yosu: Hamari.Yosu): Hamari.Jotai
	local now = from
	local state = jotai
	while now < to - 1e-9 do
		now += 0.25
		state = Hamari.susumu(PARAMS, state, now, yosu)
	end
	return state
end

test(
	"動けない秒だけを数え、動ける秒とプレイヤー以外の反応は合計に足さない（#108）",
	function()
		local jotai = Hamari.susumu(PARAMS, Hamari.new(), 0, "Jiyu")
		jotai = susumu(jotai, 0, 3, "Kosoku")
		expect(jotai.tsumi).toBe(3)
		jotai = susumu(jotai, 3, 3.5, "Jiyu")
		expect(jotai.tsumi).toBe(3)
		jotai = susumu(jotai, 3.5, 5.5, "Hoka")
		expect(jotai.tsumi).toBe(3)
		expect(jotai.jiyu).toBe(0.5)
	end
)

test("短い切れ目では合計を消さず、続けて Kaiho 秒動けたら 0 に戻す（#108）", function()
	local jotai = Hamari.susumu(PARAMS, Hamari.new(), 0, "Kosoku")
	jotai = susumu(jotai, 0, 4, "Kosoku")
	-- 0.5 秒だけ動ける切れ目
	jotai = susumu(jotai, 4, 4.5, "Jiyu")
	expect(jotai.tsumi).toBe(4)
	jotai = susumu(jotai, 4.5, 6, "Kosoku")
	expect(jotai.tsumi).toBe(5.5)
	expect(jotai.jiyu).toBe(0)
	-- 続けて 0.75 秒動けた
	jotai = susumu(jotai, 6, 6.75, "Jiyu")
	expect(jotai.tsumi).toBe(0)
end)

test(
	"合計が Genkai に達して待ちが明けていれば用意を始め、待ちだけでは始めない（#108）",
	function()
		local jotai = Hamari.susumu(PARAMS, Hamari.new(), 0, "Kosoku")
		jotai = susumu(jotai, 0, 7.75, "Kosoku")
		expect({ Hamari.hajimeru(PARAMS, jotai, 7.75, nil, false) }).toEqual({ false, false })
		jotai = susumu(jotai, 7.75, 8, "Kosoku")
		expect({ Hamari.hajimeru(PARAMS, jotai, 8, nil, false) }).toEqual({ true, false })
		-- 待ちの間は見送り（連なりごとに1回記録する印を付ける）、明けたら始める
		expect(Hamari.miokutta(jotai).miokuri).toBe(true)
		expect({ Hamari.hajimeru(PARAMS, jotai, 8, 20, false) }).toEqual({ false, true })
		expect({ Hamari.hajimeru(PARAMS, jotai, 20, 20, false) }).toEqual({ true, false })
		-- 型の最中は始めない
		expect({ Hamari.hajimeru(PARAMS, jotai, 8, nil, true) }).toEqual({ false, false })
		-- 用意の間は始め直さない
		expect({ Hamari.hajimeru(PARAMS, Hamari.junbi(jotai, 8), 9, nil, false) }).toEqual({ false, false })
		-- 待ちが明けていても、合計が足りなければ始めない
		expect({ Hamari.hajimeru(PARAMS, Hamari.new(), 100, nil, false) }).toEqual({ false, false })
	end
)

test(
	"構えで防いだ当たりが窓の中に Kaisu 回に達したら用意を始め、待ちと型の最中は今のまま（#108 の PM判断 2026-11-04 20:48）",
	function()
		local guard: Hamari.GuardParams = { Kaisu = 3, Mado = 6 }
		local jotai = Hamari.new()
		jotai = Hamari.guardUketa(guard, jotai, 10)
		jotai = Hamari.guardUketa(guard, jotai, 11)
		expect(Hamari.guardKazu(guard, jotai, 11)).toBe(2)
		expect({ Hamari.hajimeru(PARAMS, jotai, 11, nil, false, guard) }).toEqual({ false, false })
		jotai = Hamari.guardUketa(guard, jotai, 12)
		expect(Hamari.guardKazu(guard, jotai, 12)).toBe(3)
		expect({ Hamari.hajimeru(PARAMS, jotai, 12, nil, false, guard) }).toEqual({ true, false })
		-- 動けなかった秒は増えない（被弾とガードで二重に数えない）
		expect(jotai.tsumi).toBe(0)
		-- guard を渡さなければ見ない
		expect({ Hamari.hajimeru(PARAMS, jotai, 12, nil, false) }).toEqual({ false, false })
		-- 型の最中は始めず、はめの待ちの間は見送る
		expect({ Hamari.hajimeru(PARAMS, jotai, 12, nil, true, guard) }).toEqual({ false, false })
		expect({ Hamari.hajimeru(PARAMS, jotai, 12, 20, false, guard) }).toEqual({ false, true })
		expect({ Hamari.hajimeru(PARAMS, Hamari.junbi(jotai, 12), 12, nil, false, guard) }).toEqual({ false, false })
		-- 窓を過ぎた分は数えない
		expect(Hamari.guardKazu(guard, jotai, 16)).toBe(2)
		expect({ Hamari.hajimeru(PARAMS, jotai, 16, nil, false, guard) }).toEqual({ false, false })
		local later = Hamari.guardUketa(guard, jotai, 16.5)
		expect(#later.guard).toBe(3)
		-- 動ける秒が続いても、防いだ数は消さない（構えている間は動ける秒）
		local jiyu = Hamari.susumu(PARAMS, Hamari.susumu(PARAMS, jotai, 12, "Jiyu"), 13, "Jiyu")
		expect(Hamari.guardKazu(guard, jiyu, 13)).toBe(3)
		-- 出すかやめたら数え直す
		expect(Hamari.guardKazu(guard, Hamari.owari(jotai), 12)).toBe(0)
		-- 引数の状態を書き換えない
		expect(#jotai.guard).toBe(3)
	end
)

test("防いだ当たりが残っている間は、見送りの印を動ける秒で消さない（#108）", function()
	local guard: Hamari.GuardParams = { Kaisu = 3, Mado = 6 }
	local jotai = Hamari.miokutta(Hamari.guardUketa(guard, Hamari.new(), 10))
	jotai = Hamari.susumu(PARAMS, Hamari.susumu(PARAMS, jotai, 10, "Jiyu"), 11, "Jiyu")
	expect(jotai.miokuri).toBe(true)
	-- 防いだ当たりが無ければ今までどおり消す
	local nashi = Hamari.miokutta(Hamari.new())
	nashi = Hamari.susumu(PARAMS, Hamari.susumu(PARAMS, nashi, 10, "Jiyu"), 11, "Jiyu")
	expect(nashi.miokuri).toBe(false)
end)

test("防いだ当たりが窓の外へ出たら、動ける秒で見送りの印を消す（#108）", function()
	local guard: Hamari.GuardParams = { Kaisu = 3, Mado = 6 }
	local jotai = Hamari.miokutta(Hamari.guardUketa(guard, Hamari.new(), 10))
	-- 窓の中は残す
	jotai = Hamari.susumu(PARAMS, Hamari.susumu(PARAMS, jotai, 10, "Jiyu", guard), 15.9, "Jiyu", guard)
	expect(jotai.miokuri).toBe(true)
	-- 窓の外へ出たら消す（時刻の表は次に防ぐまで残っていても数えない）
	jotai = Hamari.susumu(PARAMS, jotai, 16, "Jiyu", guard)
	expect(jotai.miokuri).toBe(false)
	expect(#jotai.guard).toBe(1)
end)

test(
	"防いだ回数は 4 回、窓は 6 秒（#108。仮閾値 8 回は 2026-11-04 の Studio の連打で届かなかった）",
	function()
		expect(Config.TekiGuard.Hamari.Kaisu).toBe(4)
		expect(Config.TekiGuard.Hamari.Mado).toBe(6)
	end
)

test("用意は Kigen 秒で切れ、出すか判断は相手の距離と気絶で決まる（#108）", function()
	local jotai = Hamari.junbi(Hamari.new(), 10)
	expect(Hamari.kireta(PARAMS, jotai, 15.9)).toBe(false)
	expect(Hamari.kireta(PARAMS, jotai, 16)).toBe(true)
	expect(Hamari.kireta(PARAMS, Hamari.new(), 100)).toBe(false)
	expect(Hamari.handan(PARAMS, 5, false)).toBe("Dasu")
	expect(Hamari.handan(PARAMS, 28, false)).toBe("Dasu")
	expect(Hamari.handan(PARAMS, 5, true)).toBe("Matsu")
	expect(Hamari.handan(PARAMS, 28.1, false)).toBe("Todokanai")
	expect(Hamari.handan(PARAMS, 40, true)).toBe("Todokanai")
	expect(Hamari.handan(PARAMS, nil, false)).toBe("Todokanai")
end)

test("出した後は合計と用意を消し、もう一度はめるまで始めない（#108）", function()
	local jotai = Hamari.susumu(PARAMS, Hamari.new(), 0, "Kosoku")
	jotai = susumu(jotai, 0, 8, "Kosoku")
	jotai = Hamari.owari(Hamari.junbi(jotai, 8))
	expect(jotai.tsumi).toBe(0)
	expect(jotai.junbi).toBe(nil)
	expect({ Hamari.hajimeru(PARAMS, jotai, 8, nil, false) }).toEqual({ false, false })
end)

test("用意の間は、動ける秒が続いても合計を消さない（#108）", function()
	local jotai = Hamari.susumu(PARAMS, Hamari.new(), 0, "Kosoku")
	jotai = susumu(jotai, 0, 8, "Kosoku")
	jotai = Hamari.junbi(jotai, 8)
	jotai = susumu(jotai, 8, 9, "Jiyu")
	expect(jotai.tsumi).toBe(8)
	expect(jotai.junbi).toBe(8)
end)

test(
	"型を持つ敵将は全員カルマと同じはめの無双を持ち、発動音つきの型はそれだけで、普段も同じ重みと待ちでたまに出す（#108）",
	function()
		local kojin = Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }
		local hamari = Config.Kata.Hamari :: { [string]: Hamari.Params }
		local karma = hamari.Karma
		for id, kata in kojin do
			local params = hamari[id]
			expect(params ~= nil).toBe(true)
			-- 無双乱舞の発動音を鳴らす型は、はめの見張りが出す1つだけ
			for kataId, def in kata do
				expect(def.MusouHatsudo == true).toBe(kataId == params.Kata)
			end
			local def = kata[params.Kata]
			expect(def.Weight).toBe(1.5)
			expect(def.HajimeMachi).toBe(30)
			expect(def.Machi).toBe(45)
			-- 判定の終わりまで飛ばされず、無敵の間（taeruMade）もこれで決まる
			expect(def.Taeru).toBe(true)
			expect(params.Genkai).toBe(karma.Genkai)
			expect(params.Kaiho).toBe(karma.Kaiho)
			expect(params.Kigen).toBe(karma.Kigen)
			-- Todoku は判定の一番外の半径（帯・直線の大技は長さ。#279）
			local hankei = 0
			for _, hit in def.Hits do
				local shape = hit.Shape :: any
				hankei = math.max(hankei, shape.Radius or shape.Range or shape.Length)
			end
			expect(params.Todoku).toBe(hankei)
		end
		for id in hamari do
			expect(kojin[id] ~= nil).toBe(true)
		end
		expect(karma.Kata).toBe("KarmaMusou")
		expect(hamari.Aun.Kata).toBe("AunKyojin")
		expect(hamari.Atoza.Kata).toBe("AtozaOmagatoki")
		-- 用意は飛んでいる間と相手の気絶が明けるのを待つ間より長く持つ。明けてから Yobi ぶん逃げられる
		expect(karma.Kigen > (Config.Action.Kizetsu.Recovery :: number) + 1).toBe(true)
	end
)
