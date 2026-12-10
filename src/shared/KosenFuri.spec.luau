--!strict
local Config = require("./Config")
local Hamari = require("./Hamari")
local Kata = require("./Kata")
local KataOto = require("./KataOto")
local Kosen = require("./Kosen")
local KosenFuri = require("./KosenFuri")
local TekiGuard = require("./TekiGuard")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local PARAMS: KosenFuri.Params = { Enabled = true, Ma = 1, MaRandom = 1, ShomenKakudo = 30 }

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

test("間合いの外の相手には出す型が無い（何もしない）", function()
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
			-- 伊賀2 の襲来側 3 人（#194。2 度目の出会いも同じ表）。咲耶は手裏剣を打つ型だけなので、見た目だけの型は出さない
			KariSakuya = { kata = {}, todoku = -1 },
			KariSakuyaAto = { kata = {}, todoku = -1 },
			KariKohaku = { kata = { "KohakuKesa", "KohakuOroshi" }, todoku = 12 },
			KariKohakuAto = { kata = { "KohakuKesa", "KohakuOroshi" }, todoku = 12 },
			KariGanzi = { kata = { "GanziHarai", "GanziKatsu" }, todoku = 12 },
			KariGanziAto = { kata = { "GanziHarai", "GanziKatsu" }, todoku = 12 },
			-- 十一の砦の罠の岩爺 3 人（幻術。2026-11-27）も同じ表
			KariGanziGen1 = { kata = { "GanziHarai", "GanziKatsu" }, todoku = 12 },
			KariGanziGen2 = { kata = { "GanziHarai", "GanziKatsu" }, todoku = 12 },
			KariGanziGen3 = { kata = { "GanziHarai", "GanziKatsu" }, todoku = 12 },
			-- 伊賀3 の甲賀の城の岩爺と咲耶（#159）も同じ表
			KariGanziJo = { kata = { "GanziHarai", "GanziKatsu" }, todoku = 12 },
			KariSakuyaJo = { kata = {}, todoku = -1 },
			-- 伊賀3 の 4 段の倒せない強敵（狐白の体。#249）も狐白の同じ表
			KariKohakuJo = { kata = { "KohakuKesa", "KohakuOroshi" }, todoku = 12 },
			-- 伊賀4 の連合軍の岩爺と咲耶（#362）も同じ表
			KariGanziRen = { kata = { "GanziHarai", "GanziKatsu" }, todoku = 12 },
			KariSakuyaRen = { kata = {}, todoku = -1 },
			-- 伊賀4 の雑賀の副将の狐白（#399）も狐白の同じ表
			KariKohakuSai = { kata = { "KohakuKesa", "KohakuOroshi" }, todoku = 12 },
			-- 伊賀4 の 9 段の裏切りで絵巻蔵に現れる狐白（#415）も同じ表
			KariKohakuUra = { kata = { "KohakuKesa", "KohakuOroshi" }, todoku = 12 },
		}
		-- 伊賀3 の甲賀の敵将（#251）は、人物の通常の型（#294〜#298）をまだ持たない間は上忍の共通の型を持つ。人物の通常の型を
		-- 持つ人物は、そのうち重みがあって見た目だけの型として出せるもの（判定に見た目を持たない、チャージでも無双でもない型）
		-- 伊賀4 のイチヤ（#412）・瀬織（#414）・孫市（#409）も同じ（忍びいろは・狙撃の型は見た目だけでは出せない）
		for _, id in
			{
				"KariOto",
				"KariUka",
				"KariOen",
				"KariKogaBan2",
				"KariKogaBan4",
				"KariIchiya",
				"KariSeori",
				"KariMagoichi",
				"KariBenten",
				"KariNagisa",
				"KariKuon",
			}
		do
			local kojin = (Config.Kata.Kojin :: any)[id] :: { [string]: Config.KataDef }
			if kojin.Kesagiri then
				kitai[id] = { kata = { "Kesagiri", "Renzan" }, todoku = 7 }
			else
				local kata: { string } = {}
				local todoku = -1
				for kataId, def in kojin do
					if def.Weight > 0 and KosenFuri.daseru(def) then
						table.insert(kata, kataId)
						todoku = math.max(todoku, def.Maai)
					end
				end
				table.sort(kata)
				kitai[id] = { kata = kata, todoku = todoku }
			end
		end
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

-- ここから下は、相手の方へ向き直さない形（#102 の PM判断 2026-11-13 09:42）の試験。体の向き（HumanoidRootPart の CFrame）は敵の
-- ガードの正面の判定（TekiGuard.kikai・fusegu）が読むので、見た目だけの型はそれを書かず、今の向きを読んで振るかだけを決める。
-- 固定するのは純粋な値（KosenFuri の関数の返り値）だけで、サーバーの個体の 1 刻み（JoninKotaiService の think）は Roblox の
-- Humanoid・CFrame・Animator に依るので Lune からは呼べない

test("Config の正面は左右 30 度", function()
	expect(Config.KosenFuri.ShomenKakudo).toBe(30)
	-- 既定は無効のまま
	expect(Config.KosenFuri.Enabled).toBe(false)
end)

test("相手が今の体の向きの正面（左右 30 度）にいるときだけ振る", function()
	-- 体は -Z を向いている
	local function kakudo(deg: number): boolean
		local rad = math.rad(deg)
		return KosenFuri.shomenKa(0, -1, 8 * math.sin(rad), -8 * math.cos(rad), PARAMS)
	end
	expect(kakudo(0)).toBe(true)
	expect(kakudo(29)).toBe(true)
	expect(kakudo(-29)).toBe(true)
	expect(kakudo(31)).toBe(false)
	expect(kakudo(-31)).toBe(false)
	expect(kakudo(90)).toBe(false)
	expect(kakudo(180)).toBe(false)
	-- 向きの長さ・相手までの距離によらない
	expect(KosenFuri.shomenKa(0, -0.5, 0, -100, PARAMS)).toBe(true)
	-- 相手が同じ位置か、向きが取れなければ振らない
	expect(KosenFuri.shomenKa(0, -1, 0, 0, PARAMS)).toBe(false)
	expect(KosenFuri.shomenKa(0, 0, 0, -8, PARAMS)).toBe(false)
	-- 省くと Config の値
	expect(KosenFuri.shomenKa(0, -1, 0, -8)).toBe(true)
	expect(KosenFuri.shomenKa(0, -1, 8, 0)).toBe(false)
end)

test("正面にいなければ、間が明けていても出さない（向き直さずに待つ）", function()
	expect(KosenFuri.furuKa(10, 9, true)).toBe(true)
	expect(KosenFuri.furuKa(10, 10, true)).toBe(true)
	expect(KosenFuri.furuKa(10, 11, true)).toBe(false)
	expect(KosenFuri.furuKa(10, 9, false)).toBe(false)
end)

test(
	"見た目の判断は、どの向き・どの相手の位置でも真偽だけを返す（向きを返さない）",
	function()
		-- 体の向きを書き換える値を KosenFuri が持たないことの固定。実戦の向きが on と off で同じなのは、サーバーの見た目だけの型の
		-- 経路（kosenFuriWoSusumeru・startFuri の kosen）が HumanoidRootPart の CFrame を書かないことによる（この試験では確かめない）
		local furu, furanai = 0, 0
		for muki = 0, 345, 15 do
			local rad = math.rad(muki)
			for aiteMuki = 0, 315, 45 do
				local aiteRad = math.rad(aiteMuki)
				local kekka = table.pack(
					KosenFuri.furuKa(
						1,
						0,
						KosenFuri.shomenKa(
							math.sin(rad),
							-math.cos(rad),
							8 * math.sin(aiteRad),
							-8 * math.cos(aiteRad),
							PARAMS
						)
					)
				)
				expect(kekka.n).toBe(1)
				expect(type(kekka[1])).toBe("boolean")
				if kekka[1] then
					furu += 1
				else
					furanai += 1
				end
			end
		end
		-- 相手が正面 30 度の内に来る組は、15 度刻みの向き 24 通り × 相手 8 方向のうち、差が 0・±15・±30 度の 5 通りずつ（境目の 30 度は
		-- 丸めで振れるので、0・±15 度の 3 通りは必ず数える）
		expect(furu >= 8 * 3).toBe(true)
		expect(furanai >= 8 * (24 - 5)).toBe(true)
	end
)

test(
	"見た目だけの型の最中に届いた当たりの音は、型を出していないとき（off）と同じ",
	function()
		local kama = Kata.get("KarmaKama")
		expect(kama ~= nil).toBe(true)
		if not kama then
			return
		end
		-- 実戦の型の最中は、今までどおりその型の当たった音
		expect(KosenFuri.jissenNoDef(kama.def, nil)).toBe(kama.def)
		expect(KosenFuri.jissenNoDef(kama.def, false)).toBe(kama.def)
		expect(KataOto.atariOf(KosenFuri.jissenNoDef(kama.def, nil))).toBe(KataOto.atariOf(kama.def))
		-- off は型なし（nil）。on は見た目だけの型の最中。全部の見た目に出せる型で、音の種類が off と同じ
		local off = KataOto.atariOf(KosenFuri.jissenNoDef(nil, nil))
		for _, id in { false :: any, "Karma", "Aun", "Atoza" } do
			for _, entry in KosenFuri.kohoOf(Kata.musouNashi(Kata.listOf(false, nil, if id then id else nil))) do
				expect(KataOto.atariOf(KosenFuri.jissenNoDef(entry.def, true))).toBe(off)
			end
		end
		expect(off).toBe(nil)
	end
)
