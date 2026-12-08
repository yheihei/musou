--!strict
local Characters = require("./Characters")
local Config = require("./Config")
local Stats = require("./Stats")
local Moji = require("./Moji")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local BASE: Stats.Values = { MaxHealth = 300, Attack = 12, Defense = 10, WalkSpeed = 24, AttackSpeed = 1 }

-- 与ダメージの計算の係数を固定する
local PARAMS: Config.StatsSection = {
	Characters = {},
	Jonin = BASE,
	Shuryo = BASE,
	DefenseHalf = 100,
	MinDamage = 1,
}

test("操作キャラクター全員に基本の能力値があり、全項目が正の数", function()
	for id, character in Characters.definitions do
		if character.playable then
			local base = Stats.baseOf(id)
			expect(base ~= nil).toBe(true)
			for _, name in Stats.names do
				local value = (base :: any)[name]
				expect(type(value)).toBe("number")
				expect(value > 0).toBe(true)
			end
		end
	end
end)

test("能力値はキャラクターの定義表にある操作キャラクターにだけ置く", function()
	for id in Config.Stats.Characters do
		local character = Characters.get(id)
		expect(character ~= nil).toBe(true)
		expect((character :: Characters.Character).playable).toBe(true)
	end
end)

test("金鬼は石舟斎より攻撃が遅く、威力が高い", function()
	local kanaOni = Stats.baseOf("KanaOni") :: Stats.Values
	local sekishusai = Stats.baseOf("Sekishusai") :: Stats.Values
	expect(kanaOni.AttackSpeed < sekishusai.AttackSpeed).toBe(true)
	expect(kanaOni.Attack > sekishusai.Attack).toBe(true)
end)

test("能力値の全部に画面に出す名前があり、名前かどうかを見分ける", function()
	for _, name in Stats.names do
		expect(#(Stats.displayNames[name] or "") > 0).toBe(true)
		expect(Stats.isName(name)).toBe(true)
	end
	expect(Stats.isName("Health")).toBe(false)
	expect(Stats.isName(nil)).toBe(false)
	expect(Stats.isName(3)).toBe(false)
end)

test("補正が無ければ基本値のまま", function()
	expect(Stats.compute(BASE, {})).toEqual(BASE)
end)

test("補正は足してから掛け、基本値の表は書き換えない", function()
	local result = Stats.compute(BASE, {
		{ stat = "Attack", add = 3 },
		{ stat = "Attack", multiply = 1.5 },
		{ stat = "Defense", multiply = 2 },
	})
	expect(result.Attack).toBeNear((12 + 3) * 1.5)
	expect(result.Defense).toBe(20)
	expect(result.MaxHealth).toBe(300)
	expect(BASE.Attack).toBe(12)
end)

test("補正の順番を入れ替えても結果は同じ", function()
	local a = Stats.compute(BASE, {
		{ stat = "WalkSpeed", multiply = 1.2 },
		{ stat = "WalkSpeed", add = -4 },
		{ stat = "WalkSpeed", multiply = 0.5 },
	})
	local b = Stats.compute(BASE, {
		{ stat = "WalkSpeed", add = -4 },
		{ stat = "WalkSpeed", multiply = 0.5 },
		{ stat = "WalkSpeed", multiply = 1.2 },
	})
	expect(a.WalkSpeed).toBeNear(b.WalkSpeed)
	expect(a.WalkSpeed).toBeNear((24 - 4) * 1.2 * 0.5)
end)

test("補正で 0 未満にはならない", function()
	local result = Stats.compute(BASE, { { stat = "Defense", add = -100 } })
	expect(result.Defense).toBe(0)
end)

test("防御が 0 なら与ダメージは技の倍率 × 攻撃", function()
	expect(Stats.damage(1, 12, 0, PARAMS)).toBe(12)
	expect(Stats.damage(2.5, 12, 0, PARAMS)).toBe(30)
end)

test("防御が DefenseHalf のとき与ダメージは半分になり、防御が高いほど小さい", function()
	expect(Stats.damage(1, 12, 100, PARAMS)).toBeNear(6)
	expect(Stats.damage(1, 12, 20, PARAMS) > Stats.damage(1, 12, 40, PARAMS)).toBe(true)
end)

test("与ダメージは下限を下回らない", function()
	expect(Stats.damage(0.01, 1, 1000, PARAMS)).toBe(1)
	expect(Stats.damage(0, 12, 0, PARAMS)).toBe(1)
end)

test("攻撃が高いほど与ダメージは大きい", function()
	expect(Stats.damage(1, 16, 10, PARAMS) > Stats.damage(1, 12, 10, PARAMS)).toBe(true)
end)

test(
	"首領の基礎は体力 1500、ほかは名前ありの将（上忍の 1.2 倍）のさらに 1.2 倍で、求め直しても重ならない（#108）",
	function()
		local shuryo = Config.Stats.Shuryo
		local jonin = Config.Stats.Jonin
		expect(shuryo.MaxHealth).toBe(1500)
		for _, name in { "Attack", "Defense", "WalkSpeed", "AttackSpeed" } do
			expect((shuryo :: any)[name]).toBeNear((jonin :: any)[name] * 1.2 * 1.2, 1e-9)
		end
		-- 倍率（NpcBairitsu）を持たない首領は役目の値のまま。カルマは上忍の 1.2 倍のまま
		expect(Stats.npcBaseOf(true, "Atoza")).toEqual(shuryo)
		expect(Stats.npcBaseOf(true, "Atoza")).toEqual(Stats.npcBaseOf(true, "Atoza"))
		expect(Stats.npcBaseOf(false, "Karma").Attack).toBeNear(jonin.Attack * 1.2, 1e-9)
		-- 補正を足しても基礎は変わらない
		local mae = table.clone(shuryo :: any)
		Stats.compute(shuryo, { { stat = "Attack", multiply = 1.2 } })
		expect(shuryo :: any).toEqual(mae)
	end
)

test(
	"項目ごとの倍率（NpcKomoku）は書いた項目にだけ掛かる。十一の砦の罠の岩爺 3 人は体力と防御だけが上がり、ほかの岩爺は変わらない（#202）",
	function()
		local jonin = Config.Stats.Jonin
		for index = 1, 3 do
			local id = `KariGanziGen{index}`
			local komoku = Config.Stats.NpcKomoku[id]
			local base = Stats.npcBaseOf(false, id)
			expect(base.MaxHealth).toBeNear(jonin.MaxHealth * komoku.MaxHealth, 1e-9)
			expect(base.Defense).toBeNear(jonin.Defense * komoku.Defense, 1e-9)
			-- 硬くなる（体力は下げず、防御が上がる）。攻撃・移動・攻撃の速さは上忍のまま
			expect(base.MaxHealth >= jonin.MaxHealth and base.Defense > jonin.Defense).toBe(true)
			expect(base.Attack).toBe(jonin.Attack)
			expect(base.WalkSpeed).toBe(jonin.WalkSpeed)
			expect(base.AttackSpeed).toBe(jonin.AttackSpeed)
			-- 3 人は同じ値
			expect(komoku).toEqual(Config.Stats.NpcKomoku.KariGanziGen1)
		end
		-- 五の砦と七の砦の岩爺、倍率を持たない上忍は役目の値のまま。役目の表は書き換えない
		expect(Stats.npcBaseOf(false, "KariGanzi")).toEqual(jonin)
		expect(Stats.npcBaseOf(false, "KariGanziAto")).toEqual(jonin)
		expect(jonin.MaxHealth).toBe(600)
	end
)

test(
	"強さの組（TsuyosaKumi）は書いた項目にだけ掛かる。組の無い上忍は 1 倍、追手の組は攻撃と体力が 1.5 倍（#232）",
	function()
		local jonin = Config.Stats.Jonin
		-- 組の無い上忍と、表に無い組は役目の値のまま（1 倍）
		expect(Stats.tsuyosaOf(nil)).toBe(nil)
		expect(Stats.tsuyosaOf("Inai")).toBe(nil)
		expect(Stats.npcBaseOf(false, "KariSakuya")).toEqual(jonin)
		expect(Stats.npcBaseOf(false, "KariSakuya", nil)).toEqual(jonin)
		expect(Stats.npcBaseOf(false, "KariSakuya", "Inai")).toEqual(jonin)
		-- 追手の組は、攻撃と体力だけが 1.5 倍（本人 2026-12-01「敵追手のキャラは1.5倍強くして」）。同じ人物でも組で変わる
		expect(Config.Stats.TsuyosaKumi.Oite).toEqual({ MaxHealth = 1.5, Attack = 1.5 })
		for _, id in { "KariOite1", "KariMugen1", "KariSakuya", "KariKohaku" } do
			local base = Stats.npcBaseOf(false, id, "Oite")
			expect(base.MaxHealth).toBeNear(jonin.MaxHealth * 1.5, 1e-9)
			expect(base.Attack).toBeNear(jonin.Attack * 1.5, 1e-9)
			expect(base.Defense).toBe(jonin.Defense)
			expect(base.WalkSpeed).toBe(jonin.WalkSpeed)
			expect(base.AttackSpeed).toBe(jonin.AttackSpeed)
		end
		-- 何度求めても同じ値で、役目の表は書き換えない（倍率は重ならない）
		expect(Stats.npcBaseOf(false, "KariSakuya", "Oite")).toEqual(Stats.npcBaseOf(false, "KariSakuya", "Oite"))
		expect(jonin.MaxHealth).toBe(600)
		expect(jonin.Attack).toBe(14)
		-- キャラクターの倍率（NpcBairitsu・NpcKomoku）とは掛け合わせる
		local karma = Stats.npcBaseOf(false, "Karma", "Oite")
		expect(karma.MaxHealth).toBeNear(jonin.MaxHealth * 1.2 * 1.5, 1e-9)
		expect(karma.Defense).toBeNear(jonin.Defense * 1.2, 1e-9)
		local gen = Stats.npcBaseOf(false, "KariGanziGen1", "Oite")
		expect(gen.MaxHealth).toBeNear(jonin.MaxHealth * 1.5 * 1.5, 1e-9)
		expect(gen.Attack).toBeNear(jonin.Attack * 1.5, 1e-9)
		-- 同行する首領の組は体力だけ（#228。1500 × 0.56 = 840）。組の無い首領は役目の値のまま
		local shuryo = Config.Stats.Shuryo
		local doko = Stats.npcBaseOf(true, "Hayate", "Doko")
		expect(doko.MaxHealth).toBeNear(840, 1e-9)
		expect(doko.Attack).toBe(shuryo.Attack)
		expect(doko.Defense).toBe(shuryo.Defense)
		expect(Stats.npcBaseOf(true, "Hayate")).toEqual(shuryo)
		-- 組の項目は能力値の名前か、型の間隔の倍率（KataKankaku。能力値ではない。#331）か、型の速さ（KataHayasa。能力値では
		-- ない。#426）で、倍率は正の数
		for kumi, komoku in Config.Stats.TsuyosaKumi do
			for name, bairitsu in komoku do
				if (not Stats.isName(name) and name ~= "KataKankaku" and name ~= "KataHayasa") or bairitsu <= 0 then
					error(
						`強さの組 {kumi} の項目 {name} が能力値の名前でも KataKankaku・KataHayasa でもないか、倍率が正の数でない`
					)
				end
			end
		end
		-- 型の間隔の倍率は能力値に掛からない（組に書いても、能力値は書いた項目だけが変わる）
		expect(Stats.isName("KataKankaku")).toBe(false)
		local kyoteki = Stats.npcBaseOf(false, "KariSakuya", "Kyoteki")
		expect(kyoteki.WalkSpeed).toBeNear(jonin.WalkSpeed * 1.6, 1e-9)
		expect(kyoteki.AttackSpeed).toBeNear(jonin.AttackSpeed * 1.4, 1e-9)
		expect(kyoteki.MaxHealth).toBe(jonin.MaxHealth)
		expect(kyoteki.Attack).toBe(jonin.Attack)
		expect(kyoteki.Defense).toBe(jonin.Defense)
		expect((kyoteki :: any).KataKankaku).toBe(nil)
	end
)

test("今の言語が en なら、能力値の名前は英語で出る（#392）", function()
	Moji.setGengo("en")
	local ok, err = pcall(function()
		expect(Stats.displayNames.MaxHealth).toBe("HP")
		expect(Stats.displayNames.AttackSpeed).toBe("Attack Speed")
		for _, name in Stats.names do
			expect(string.find(Stats.displayNames[name], "[\128-\255{}]")).toBe(nil)
		end
	end)
	-- ほかの spec は既定の ja で走る
	Moji.setGengo(Moji.KITEI)
	if not ok then
		error(err, 0)
	end
	expect(Stats.displayNames.MaxHealth).toBe("体力")
end)
