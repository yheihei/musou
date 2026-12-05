--!strict
local Config = require("./Config")
local Haichi = require("./Haichi")
local Jonin = require("./Jonin")
local Kata = require("./Kata")
local KataOmomi = require("./KataOmomi")
local Stages = require("./Stages")
local Stats = require("./Stats")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 伊賀3 の強敵の、通常の出撃で抽選に入る型（人物の型と、仮の役の試験用の型。Kata 節の Kari の Stage に Iga3）
local function kyotekiNoKata(): { Kata.Entry }
	expect(Kata.kariKiteiOf("Iga3")).toBe(true)
	return Kata.listOf(false, nil, "KariKohakuJo", true)
end

local function omomiOf(entries: { Kata.Entry }): { [string]: number }
	local hyo = {}
	for _, entry in entries do
		hyo[entry.id] = entry.def.Weight
	end
	return hyo
end

-- 距離 kyori で、乱数を細かく振った時に型 id が選ばれる割合
local function wariaiOf(entries: { Kata.Entry }, kyori: number, id: string): number
	local kazu, eranda = 2000, 0
	for index = 0, kazu - 1 do
		if Kata.choose(entries, kyori, index / kazu) == id then
			eranda += 1
		end
	end
	return eranda / kazu
end

test(
	"強敵の強さの組は、移動 14 → 22.4・攻撃の速さ 1 → 1.4。体力・攻撃・防御は変えない（#331 の仮の値）",
	function()
		-- 型の間隔の倍率（KataKankaku。能力値ではない）は Kata.spec.luau が確かめる
		expect(Config.Stats.TsuyosaKumi.Kyoteki).toEqual({ WalkSpeed = 1.6, AttackSpeed = 1.4, KataKankaku = 0.7 })
		local moto = Config.Stats.Jonin
		local kyoteki = Stats.npcBaseOf(false, "KariKohakuJo", "Kyoteki")
		expect(kyoteki.WalkSpeed).toBeNear(22.4, 1e-9)
		expect(kyoteki.AttackSpeed).toBeNear(1.4, 1e-9)
		expect(kyoteki.MaxHealth).toBe(moto.MaxHealth)
		expect(kyoteki.Attack).toBe(moto.Attack)
		expect(kyoteki.Defense).toBe(moto.Defense)
		-- 首領（20.16・1.44）より速く、刃（24）より少し遅い（走れば離せるが、逃げ切りにくい。金鬼の 22 よりは速い）
		expect(kyoteki.WalkSpeed > Config.Stats.Shuryo.WalkSpeed).toBe(true)
		expect(kyoteki.WalkSpeed < Config.Stats.Characters.Jin.WalkSpeed).toBe(true)
		expect(kyoteki.WalkSpeed > Config.Stats.Characters.KanaOni.WalkSpeed).toBe(true)
		-- 組の無い同じ人物は今までどおり
		expect(Stats.npcBaseOf(false, "KariKohakuJo")).toEqual(moto)
		expect(Stats.npcBaseOf(false, "KariKohaku")).toEqual(moto)
	end
)

test(
	"伊賀3 の強敵の部隊 TekiNise に強さの組 Kyoteki が付き、戦場の将の能力値に入る。伊賀2 の狐白には付かない",
	function()
		local haichi = Haichi.get("Iga3") :: Haichi.Haichi
		local stage = Stages.get("Iga3")
		local mita = false
		for _, entry in Jonin.entriesOf(haichi, stage) do
			if entry.id == "KariKohakuJo" then
				mita = true
				expect(entry.tsuyosa).toBe("Kyoteki")
				local jonin = Jonin.new(entry, { x = 0, z = 0 }, 1)
				expect(jonin.tsuyosa).toBe("Kyoteki")
				expect(jonin.stats.WalkSpeed).toBeNear(22.4, 1e-9)
				expect(jonin.stats.AttackSpeed).toBeNear(1.4, 1e-9)
				expect(jonin.stats.MaxHealth).toBe(Config.Stats.Jonin.MaxHealth)
			elseif entry.tsuyosa == "Kyoteki" then
				error(`{entry.id} にも強敵の組が付いている`)
			end
		end
		expect(mita).toBe(true)
		-- ほかのステージの部隊には付けていない（伊賀2 の狐白は今までどおり）
		for stageId in Stages.definitions do
			local each = Haichi.get(stageId)
			for _, butai in if each then each.butai else {} do
				if butai.tsuyosa == "Kyoteki" then
					expect({ stageId, butai.id } :: { any }).toEqual({ "Iga3", "TekiNise" })
				end
			end
		end
	end
)

test(
	"強敵は横へ抜ける型（狐白の変わり身）を多く選ぶ。型の表は書き換えず、組の無い将は今までどおり（#331）",
	function()
		expect(Config.Stats.KataOmomi).toEqual({ Kyoteki = { Kawashi = 2 } })
		local entries = kyotekiNoKata()
		local mae = omomiOf(entries)
		expect(mae.KariKohakuKawarimi).toBe(4)
		-- 組が無い・表に無い組は、渡した並びをそのまま返す（写しも作らない）
		expect(KataOmomi.kakeru(entries, nil)).toBe(entries)
		expect(KataOmomi.kakeru(entries, "Oite")).toBe(entries)
		expect(KataOmomi.kakeru(entries, "Inai")).toBe(entries)
		-- 強敵の組: 横へ抜ける型だけ 2 倍。ほかの型は同じ入れ物のまま
		local kaketa = KataOmomi.kakeru(entries, "Kyoteki")
		expect(kaketa ~= entries).toBe(true)
		expect(#kaketa).toBe(#entries)
		local kazu = 0
		for index, entry in kaketa do
			expect(entry.id).toBe(entries[index].id)
			if entry.def.Kawashi then
				kazu += 1
				expect(entry.def.Weight).toBe(entries[index].def.Weight * 2)
				-- 重みのほかは同じ（秒・間合い・横への移動の値）
				local kurabe = table.clone(entry.def)
				kurabe.Weight = entries[index].def.Weight
				expect(kurabe).toEqual(entries[index].def)
			else
				expect(entry).toBe(entries[index])
			end
		end
		expect(kazu).toBe(1)
		expect(omomiOf(kaketa).KariKohakuKawarimi).toBe(8)
		-- 型の表（Config）は書き換わっていない。伊賀2 の狐白も同じ表のまま
		expect(omomiOf(kyotekiNoKata())).toEqual(mae)
		expect((Config.Kata.Kari :: any).Kata.Kohaku.KariKohakuKawarimi.Weight).toBe(4)
		-- 間合いの中（変わり身の Maai 7 の内）で、変わり身を選ぶ割合が上がる。無双は待ちで外した並びで比べる
		local futsu = Kata.musouNashi(entries)
		local tsuyoi = Kata.musouNashi(kaketa)
		local maeWariai = wariaiOf(futsu, 5, "KariKohakuKawarimi")
		local atoWariai = wariaiOf(tsuyoi, 5, "KariKohakuKawarimi")
		expect(atoWariai > maeWariai + 0.1).toBe(true)
		expect(atoWariai < 0.6).toBe(true)
		-- 間合いの外では選ばない（重みを上げても、遠くからは出さない）
		expect(wariaiOf(tsuyoi, 30, "KariKohakuKawarimi")).toBe(0)
	end
)

test(
	"続きだけで出す型（重み 0）は 0 のまま。横へ抜ける動きの無い型しか持たない将は並びが変わらない",
	function()
		local kawashi: any = { Kyori = 10, Hajime = 0.25, Jikan = 0.4, Saitei = 4 }
		local function def(weight: number, yoko: boolean): Kata.Def
			local moto = table.clone((Config.Kata.Kari :: any).Kata.Kohaku.KariKohakuKawarimi)
			moto.Weight = weight
			moto.Kawashi = if yoko then kawashi else nil
			return moto
		end
		local entries: { Kata.Entry } = {
			{ id = "A", def = def(3, false), shuryo = false },
			{ id = "B", def = def(0, true), shuryo = false },
		}
		local hyo = { Tsuyoi = { Kawashi = 5 } }
		-- 掛かる型が無い（横へ抜ける型の重みが 0）: 渡した並びのまま
		expect(KataOmomi.kakeru(entries, "Tsuyoi", hyo)).toBe(entries)
		table.insert(entries, { id = "C", def = def(2, true), shuryo = false })
		local kaketa = KataOmomi.kakeru(entries, "Tsuyoi", hyo)
		expect(omomiOf(kaketa)).toEqual({ A = 3, B = 0, C = 10 })
		expect(omomiOf(entries)).toEqual({ A = 3, B = 0, C = 2 })
		-- 項目の無い組は 1 倍
		expect(KataOmomi.kakeru(entries, "Karappo", { Karappo = {} })).toBe(entries)
		expect(KataOmomi.baiOf(def(2, true), nil)).toBe(1)
		expect(KataOmomi.baiOf(def(2, false), hyo.Tsuyoi)).toBe(1)
		expect(KataOmomi.baiOf(def(2, true), hyo.Tsuyoi)).toBe(5)
		-- 上忍の共通の型だけの将（横へ抜ける型が無い）に強敵の組を付けても、並びは変わらない
		local jonin = Kata.listOf(false)
		expect(KataOmomi.kakeru(jonin, "Kyoteki")).toBe(jonin)
	end
)

test("重みの組の名前は、強さの組（Stats 節の TsuyosaKumi）にある組だけ", function()
	for kumi, komoku in Config.Stats.KataOmomi do
		expect(Config.Stats.TsuyosaKumi[kumi] ~= nil).toBe(true)
		for name, bai in komoku do
			if name ~= "Kawashi" or bai <= 0 then
				error(`重みの組 {kumi} の項目 {name} が知らない名前か、倍率が正の数でない`)
			end
		end
	end
end)
