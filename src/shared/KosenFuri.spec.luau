--!strict
local Config = require("./Config")
local Hamari = require("./Hamari")
local Kata = require("./Kata")
local Kosen = require("./Kosen")
local KosenFuri = require("./KosenFuri")
local TekiGuard = require("./TekiGuard")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local PARAMS: KosenFuri.Params = { Enabled = true, Ma = 1, MaRandom = 1 }

local function idsOf(entries: { Kata.Entry }): { [string]: boolean }
	local ids: { [string]: boolean } = {}
	for _, entry in entries do
		ids[entry.id] = true
	end
	return ids
end

test("上忍の型は、近くで振る袈裟斬りと連斬だけを見た目に出す", function()
	local ids = idsOf(KosenFuri.kohoOf(Kata.musouNashi(Kata.listOf(false))))
	expect(ids.Kesagiri).toBe(true)
	expect(ids.Renzan).toBe(true)
	-- ためる旋風と、投げる手裏剣打ちは出さない
	expect(ids.Senpu).toBe(nil)
	expect(ids.Shurikenuchi).toBe(nil)
end)

test("キャラクターごとの型は、分銅・接地・遠くへ届く型・ためる型を除く", function()
	local karma = idsOf(KosenFuri.kohoOf(Kata.musouNashi(Kata.listOf(false, nil, "Karma"))))
	expect(karma.KarmaKama).toBe(true)
	expect(karma.KarmaKeri).toBe(true)
	expect(karma.KarmaNage).toBe(nil)
	expect(karma.KarmaMawashi).toBe(nil)
	expect(karma.KarmaHitomi).toBe(nil)
	local aun = idsOf(KosenFuri.kohoOf(Kata.musouNashi(Kata.listOf(false, nil, "Aun"))))
	expect(aun.AunHarai).toBe(true)
	expect(aun.AunKaeshi).toBe(true)
	expect(aun.AunTataki).toBe(nil)
	expect(aun.AunSenpu).toBe(nil)
	local atoza = idsOf(KosenFuri.kohoOf(Kata.musouNashi(Kata.listOf(false, nil, "Atoza"))))
	expect(atoza.AtozaHarai).toBe(true)
	expect(atoza.AtozaKachiage).toBe(true)
	expect(atoza.AtozaTataki).toBe(nil)
	expect(atoza.AtozaShogeki).toBe(nil)
end)

test("間合いの外の相手には出す型が無い（向くだけになる）", function()
	local koho = KosenFuri.kohoOf(Kata.musouNashi(Kata.listOf(false, nil, "Karma")))
	-- 11/12 の観察の 20 スタッドでは、投げる型を除いたので選べない
	expect(Kata.choose(koho, 20, 0)).toBe(nil)
	-- 蹴りは続きだけで出す型（重み 0）なので、蹴りの間合い 9 の中でも選ばず、鎌の間合い 7 の中で鎌を選ぶ
	expect(Kata.choose(koho, 8, 0)).toBe(nil)
	expect(Kata.choose(koho, 7, 0)).toBe("KarmaKama")
	expect(Kata.choose(koho, 5, 0.999)).toBe("KarmaKama")
end)

test("判定に見た目を持つ型は出さない", function()
	local def = table.clone(Config.Kata.Jonin.Kesagiri)
	expect(KosenFuri.daseru(def)).toBe(true)
	local hit = table.clone(def.Hits[1])
	hit.Mitame = "Shuriken"
	def.Hits = { hit }
	expect(KosenFuri.daseru(def)).toBe(false)
end)

test("次の型は、終わってから 1〜2 秒の間を置く", function()
	expect(KosenFuri.tsugiOf(10, 0, PARAMS)).toBe(11)
	expect(KosenFuri.tsugiOf(10, 0.5, PARAMS)).toBe(11.5)
	expect(KosenFuri.tsugiOf(10, 0.999, PARAMS) < 12).toBe(true)
end)

test("最初の型は 0〜2 秒ずらし、全員が同時に振らない", function()
	expect(KosenFuri.hajimeOf(10, 0, PARAMS)).toBe(10)
	expect(KosenFuri.hajimeOf(10, 0.25, PARAMS)).toBe(10.5)
	expect(KosenFuri.hajimeOf(10, 0.999, PARAMS) < 12).toBe(true)
end)

test("Config の間は PM判断の 1〜2 秒", function()
	expect(Config.KosenFuri.Ma).toBe(1)
	expect(Config.KosenFuri.Ma + Config.KosenFuri.MaRandom).toBe(2)
end)

-- ここから下は、見た目だけの型を出す（on）か出さない（off）かで実戦の判断が変わらないことの試験（#102 の PM判断 2026-11-13）。
-- サーバー（JoninKotaiService）は、敵のガードを構えられるか（kamaerarenaiRiyu）とはめの見張りの用意（hamariWoSusumeru）の
-- 「型の最中か」を KosenFuri.jissenNoKata で決め、相手がいるかを KosenFuri.aiteAri で決める

test("実戦の判断は、見た目だけの型を型の最中と数えない", function()
	expect(KosenFuri.jissenNoKata(false, nil)).toBe(false)
	expect(KosenFuri.jissenNoKata(true, true)).toBe(false)
	-- 実戦の型と、単騎の見た目だけの型（kosen でない）は今までどおり数える
	expect(KosenFuri.jissenNoKata(true, nil)).toBe(true)
	expect(KosenFuri.jissenNoKata(true, false)).toBe(true)
end)

-- サーバーの onKogekiKikai と同じ順（型の最中なら引かない → TekiGuard.hiku）で、時刻 now の攻撃の機会に敵のガードを引く
local function guardWoHiku(kataChu: boolean, kosen: boolean?, now: number, roll: number): (TekiGuard.Jotai, string)
	local jotai = TekiGuard.new()
	if KosenFuri.jissenNoKata(kataChu, kosen) then
		return jotai, "Kata"
	end
	local ritsu = Config.TekiGuard.Ritsu[TekiGuard.kaikyuOf(Config.TekiGuard, "Karma", false)]
	return TekiGuard.hiku(jotai, now, ritsu, roll, Config.TekiGuard.Hanno)
end

test(
	"同じ時刻・同じ乱数の攻撃の機会に、on と off で敵のガードの開始が一致する",
	function()
		local ataru, hazure = 0, 0
		for _, roll in { 0, 0.2, 0.4, 0.6, 0.8, 0.999 } do
			for _, now in { 0, 0.1, 0.25, 3 } do
				-- off は型なしで立っている。on は見た目だけの型の最中
				local off, offKuji = guardWoHiku(false, nil, now, roll)
				local on, onKuji = guardWoHiku(true, true, now, roll)
				expect(onKuji).toBe(offKuji)
				expect(on.yoteiAt).toBe(off.yoteiAt)
				expect(on.tsugiAt).toBe(off.tsugiAt)
				if offKuji == "Ataru" then
					ataru += 1
					-- 構え始める時刻の差は 0 秒（0 刻み）
					expect(on.yoteiAt).toBe(now + Config.TekiGuard.Hanno)
				elseif offKuji == "Hazure" then
					hazure += 1
				end
			end
		end
		-- 当たりも外れも通っている
		expect(ataru > 0).toBe(true)
		expect(hazure > 0).toBe(true)
		-- 実戦の型の最中は、今までどおり引かない
		local _, kuji = guardWoHiku(true, nil, 0, 0)
		expect(kuji).toBe("Kata")
	end
)

test("はめの見張りの用意は、on と off で同じ時刻に始まる", function()
	local hamari = Config.Kata.Hamari
	expect(hamari ~= nil).toBe(true)
	for id, params in hamari or {} do
		local jotai = Hamari.new()
		jotai.tsumi = params.Genkai
		-- はめの待ちが明けた後（5）と明ける前（20）
		for _, machiAt in { 5, 20 } do
			local offHajime, offMiokuri =
				Hamari.hajimeru(params, jotai, 10, machiAt, KosenFuri.jissenNoKata(false, nil))
			local onHajime, onMiokuri = Hamari.hajimeru(params, jotai, 10, machiAt, KosenFuri.jissenNoKata(true, true))
			expect(`{id} {onHajime} {onMiokuri}`).toBe(`{id} {offHajime} {offMiokuri}`)
		end
		-- 待ちが無ければ on でも用意を始める。実戦の型の最中は今までどおり始めない
		expect(Hamari.hajimeru(params, jotai, 10, nil, KosenFuri.jissenNoKata(true, true))).toBe(true)
		expect(Hamari.hajimeru(params, jotai, 10, nil, KosenFuri.jissenNoKata(true, nil))).toBe(false)
	end
end)

test(
	"敵のガードの機会に入る距離のプレイヤーは、戻る位置で立つ将の狙う相手に必ず入る",
	function()
		-- 見た目だけの型は、戻る位置から HomeRadius 以内で立ち止まっている将だけが出す。敵のガードの機会は TodokuJoshi 以内。
		-- その距離のプレイヤーは次の判断（Jittaikaken.Interval 秒以内）で狙う相手になり、見た目だけの型をやめる。
		-- on と off で残る差（相手の将を向く向き）が効くのは、この 1 刻みの間だけ
		local todoku, homeRadius = Config.TekiGuard.TodokuJoshi, Config.Jittaikaken.HomeRadius
		expect(todoku <= Config.Kata.AggroRange).toBe(true)
		expect(homeRadius + todoku <= Config.Kata.ChaseRadius).toBe(true)
		expect(Config.Jittaikaken.Interval).toBe(0.25)
		local home: Kata.Point = { x = 100, z = -40 }
		local zone = Kata.circle(home, Config.Kata.ChaseRadius)
		for kakudo = 0, 315, 45 do
			local rad = math.rad(kakudo)
			local here: Kata.Point =
				{ x = home.x + math.cos(rad) * homeRadius, z = home.z + math.sin(rad) * homeRadius }
			for aiteKakudo = 0, 330, 30 do
				local aiteRad = math.rad(aiteKakudo)
				for _, kyori in { 0.5, 5, 10, todoku } do
					local at: Kata.Point =
						{ x = here.x + math.cos(aiteRad) * kyori, z = here.z + math.sin(aiteRad) * kyori }
					local candidates = { Kata.candidateOf("Player", here, at, zone) }
					expect(Kata.chooseTarget(candidates, nil, nil, 0)).toBe("Player")
				end
			end
		end
	end
)

test(
	"相手の将が組から外れるか、個体が消えるか倒れたら、見た目だけの型の相手がいない",
	function()
		local function leaders(of: { [string]: string }): (string) -> string?
			return function(butaiId: string): string?
				return of[butaiId]
			end
		end
		local function aiteOf(nerai: { Kosen.Pair }, id: string): string?
			for _, pair in nerai do
				if pair.a == id then
					return pair.b
				end
			end
			return nil
		end
		local list: { Kosen.JoninKoho } = { { id = "Karma", aite = { "Mikata1" } }, { id = "J3", aite = { "Teki1" } } }
		local nerai = Kosen.joninNerai(list, leaders({ Teki1 = "Karma", Mikata1 = "J3" }))
		expect(aiteOf(nerai, "Karma")).toBe("J3")
		expect(KosenFuri.aiteAri(true, aiteOf(nerai, "Karma"), true)).toBe(true)
		-- 切り替えが off なら、相手がいても出さない
		expect(KosenFuri.aiteAri(false, aiteOf(nerai, "Karma"), true)).toBe(false)
		-- 相手の個体が出ていない（実体化圏の外・消えた）か倒れた
		expect(KosenFuri.aiteAri(true, aiteOf(nerai, "Karma"), false)).toBe(false)
		-- 最終離脱（倒れた）・一時退避や挑発（部隊から離れた）は、相手の部隊を率いて戦える上忍がいない
		local ridatsu = Kosen.joninNerai({ list[1] }, leaders({ Teki1 = "Karma" }))
		expect(KosenFuri.aiteAri(true, aiteOf(ridatsu, "Karma"), true)).toBe(false)
		-- 部隊の解散・単騎化は、相手の部隊が交戦の相手から消える
		local kaisan = Kosen.joninNerai({ { id = "Karma", aite = {} } }, leaders({ Teki1 = "Karma" }))
		expect(KosenFuri.aiteAri(true, aiteOf(kaisan, "Karma"), true)).toBe(false)
		-- 自分が部隊を失った（単騎化）なら、自分が組に入らない
		local tanki = Kosen.joninNerai({ list[2] }, leaders({ Mikata1 = "J3" }))
		expect(KosenFuri.aiteAri(true, aiteOf(tanki, "Karma"), true)).toBe(false)
	end
)

test(
	"全将の武器差。選ぶのは重みのある近くで振る型だけで、届く距離は型の間合いのまま",
	function()
		-- 見た目に出る型と、選ばれる一番遠い距離（スタッド）。続きだけで出す型（重み 0。蹴り・返し・かち上げ）は選ばない
		local kitai: { [string]: { kata: { string }, todoku: number } } = {
			Jonin = { kata = { "Kesagiri", "Renzan" }, todoku = 7 },
			Karma = { kata = { "KarmaKama" }, todoku = 7 },
			Aun = { kata = { "AunHarai" }, todoku = 8 },
			Atoza = { kata = { "AtozaHarai" }, todoku = 9 },
		}
		local sho: { [string]: string? } = { Jonin = nil }
		for id in Config.Kata.Kojin or {} do
			sho[id] = id
			-- 型を持つ将が増えたら、ここに期待を足す
			expect(`{id} {kitai[id] ~= nil}`).toBe(`{id} true`)
		end
		for name, yotei in kitai do
			for _, shuryo in { false, true } do
				local koho = KosenFuri.kohoOf(Kata.musouNashi(Kata.listOf(shuryo, nil, sho[name])))
				local deta: { [string]: boolean } = {}
				local todoku = -1
				for kyori = 0, 60, 0.5 do
					for _, roll in { 0, 0.2, 0.4, 0.6, 0.8, 0.999 } do
						local kataId = Kata.choose(koho, kyori, roll)
						local entry = if kataId then Kata.get(kataId) else nil
						if kataId and entry then
							deta[kataId] = true
							todoku = math.max(todoku, kyori)
							expect(KosenFuri.daseru(entry.def)).toBe(true)
							expect(entry.def.Weight > 0).toBe(true)
							expect(kyori <= entry.def.Maai).toBe(true)
							expect(kyori >= (entry.def.MaaiUchi or 0)).toBe(true)
						end
					end
				end
				local narabi: { string } = {}
				for kataId in deta do
					table.insert(narabi, kataId)
				end
				table.sort(narabi)
				expect(`{name} {table.concat(narabi, ",")}`).toBe(`{name} {table.concat(yotei.kata, ",")}`)
				expect(`{name} {todoku}`).toBe(`{name} {yotei.todoku}`)
			end
		end
	end
)
