--!strict
local Config = require("./Config")
local KyotenJufuku = require("./KyotenJufuku")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、引ける秒数を固定する
local PARAMS: KyotenJufuku.Params = { Enabled = true, Mado = 5 }

-- 出来事。kotai は同じ攻防の個体の側の撃破、kosen は交戦の計算の損害（どちらも守備の部隊 butai の兵数）
type Dekigoto = { at: number, kind: "kotai" | "kosen", count: number, butai: string? }

-- 出来事を順に流し、耐久に数えた兵数の合計・個体の側の合計・計算の側の合計・数えなかった合計と、出来事ごとの数えた兵数を返す。
-- 途中のどの時点でも、数えた合計が片方だけの合計を下回らず、和を超えないことを確かめる
local function nagasu(list: { Dekigoto }, tekiyo: boolean): (number, number, number, number, { number })
	local chobo = KyotenJufuku.new()
	local kazoeta, kotai, kosen, kazoenai = 0, 0, 0, 0
	local kekka: { number } = {}
	for _, item in list do
		local butai = item.butai or "Shubi"
		local count = item.count
		if item.kind == "kotai" then
			KyotenJufuku.tsumu(chobo, butai, item.count, item.at, PARAMS)
			kotai += item.count
		else
			local kasanari = KyotenJufuku.sousai(chobo, butai, item.count, item.at, PARAMS)
			count = KyotenJufuku.kazoeruOf(item.count, kasanari, tekiyo)
			kosen += item.count
			kazoenai += item.count - count
		end
		kazoeta += count
		table.insert(kekka, count)
		expect(kazoeta >= math.max(kotai, kosen) - 1e-9).toBe(true)
		expect(kazoeta <= kotai + kosen + 1e-9).toBe(true)
		expect(kazoeta).toBe(kotai + kosen - kazoenai)
	end
	return kazoeta, kotai, kosen, kazoenai, kekka
end

test("既定は切で、引ける秒数は正の値", function()
	expect(Config.Kyoten.Jufuku.Enabled).toBe(false)
	expect(Config.Kyoten.Jufuku.Mado > 0).toBe(true)
end)

test("効かせるのは、旗が入の間の味方軍の拠点だけ", function()
	expect(KyotenJufuku.tekiyoOf(true, "Mikatagun")).toBe(true)
	expect(KyotenJufuku.tekiyoOf(true, "Tekigun")).toBe(false)
	expect(KyotenJufuku.tekiyoOf(false, "Mikatagun")).toBe(false)
	expect(KyotenJufuku.tekiyoOf(false, "Tekigun")).toBe(false)
end)

test("出どころが添えられていなければ、そのほか", function()
	expect(KyotenJufuku.shuruiOf(nil)).toBe("Hoka")
	expect(KyotenJufuku.shuruiOf({ shurui = "Kosen" })).toBe("Kosen")
	expect(KyotenJufuku.shuruiOf({ shurui = "Sho", sho = "Karma" })).toBe("Sho")
end)

test("計算の側は、部隊どうしの交戦の計算の損害だけ", function()
	expect(KyotenJufuku.butaiGawa("Kosen")).toBe(true)
	for _, shurui in { "Tanki", "Kotaisen", "Sho", "Player", "Hoka" } :: { KyotenJufuku.Shurui } do
		expect(KyotenJufuku.butaiGawa(shurui)).toBe(false)
	end
end)

test("個体の側は、個体戦の撃破と、交戦の相手の部隊を率いる将の型だけ", function()
	local aite = { "KarmaTai", "Jonin1Tai" }
	expect(KyotenJufuku.kotaiGawa("Kotaisen", aite, nil)).toBe(true)
	-- 個体戦の相手は交戦の相手の部隊の個体なので、相手の一覧が空（決着の直後）でも個体の側
	expect(KyotenJufuku.kotaiGawa("Kotaisen", {}, nil)).toBe(true)
	expect(KyotenJufuku.kotaiGawa("Sho", aite, "KarmaTai")).toBe(true)
	expect(KyotenJufuku.kotaiGawa("Sho", aite, "Jonin1Tai")).toBe(true)
	-- 交戦の相手でない部隊を率いる将と、部隊を率いない将（単騎）
	expect(KyotenJufuku.kotaiGawa("Sho", aite, "HokaTai")).toBe(false)
	expect(KyotenJufuku.kotaiGawa("Sho", aite, nil)).toBe(false)
	expect(KyotenJufuku.kotaiGawa("Sho", {}, "KarmaTai")).toBe(false)
	-- プレイヤーの撃破（直接の攻略効果）・データの戦い・そのほかは個体の側に入れない
	for _, shurui in { "Player", "Tanki", "Kosen", "Hoka" } :: { KyotenJufuku.Shurui } do
		expect(KyotenJufuku.kotaiGawa(shurui, aite, "KarmaTai")).toBe(false)
	end
end)

test("個体の側が無ければ、入でも切と同じ値（圏外・個体の出ていない交戦）", function()
	local list: { Dekigoto } = {}
	for index = 1, 40 do
		table.insert(list, { at = index * 1.7, kind = "kosen", count = 1 + index % 3 })
	end
	local on, _, kosen, kazoenai, kekka = nagasu(list, true)
	local off = nagasu(list, false)
	expect(on).toBe(kosen)
	expect(on).toBe(off)
	expect(kazoenai).toBe(0)
	for index, item in list do
		expect(kekka[index]).toBe(item.count)
	end
end)

test("切の間は重なりを返すだけで、数える兵数は変えない", function()
	local chobo = KyotenJufuku.new()
	KyotenJufuku.tsumu(chobo, "Shubi", 2, 10, PARAMS)
	local kasanari = KyotenJufuku.sousai(chobo, "Shubi", 3, 11, PARAMS)
	expect(kasanari).toBe(2)
	expect(KyotenJufuku.kazoeruOf(3, kasanari, false)).toBe(3)
	expect(KyotenJufuku.kazoeruOf(3, kasanari, true)).toBe(1)
	-- 切でも帳簿は同じに進む（入と切で重なりの記録が同じ値になる）
	expect(KyotenJufuku.nokoriOf(chobo, "Shubi", 11, PARAMS)).toBe(0)
end)

test(
	"個体の側で数えた兵数だけ、計算の損害を数えない（古い分から、損害を超えない）",
	function()
		local chobo = KyotenJufuku.new()
		KyotenJufuku.tsumu(chobo, "Shubi", 1, 10, PARAMS)
		KyotenJufuku.tsumu(chobo, "Shubi", 1, 12, PARAMS)
		expect(KyotenJufuku.nokoriOf(chobo, "Shubi", 12, PARAMS)).toBe(2)
		expect(KyotenJufuku.sousai(chobo, "Shubi", 1, 12.5, PARAMS)).toBe(1)
		-- 古い分（10 秒）から使ったので、残りは 12 秒の分。17 秒まで残る
		expect(KyotenJufuku.nokoriOf(chobo, "Shubi", 16.9, PARAMS)).toBe(1)
		expect(KyotenJufuku.sousai(chobo, "Shubi", 3, 16.9, PARAMS)).toBe(1)
		expect(KyotenJufuku.sousai(chobo, "Shubi", 1, 16.9, PARAMS)).toBe(0)
		expect(KyotenJufuku.sousai(chobo, "Shubi", 0, 16.9, PARAMS)).toBe(0)
		expect(KyotenJufuku.sousai(chobo, "Shubi", -1, 16.9, PARAMS)).toBe(0)
		-- 端数の損害も同じ
		KyotenJufuku.tsumu(chobo, "Shubi", 1, 20, PARAMS)
		expect(KyotenJufuku.sousai(chobo, "Shubi", 0.25, 20, PARAMS)).toBe(0.25)
		expect(KyotenJufuku.nokoriOf(chobo, "Shubi", 20, PARAMS)).toBe(0.75)
	end
)

test(
	"引ける分は Mado 秒で消える（個体の撃破が止まれば、計算の損害を全部数える形へ戻る）",
	function()
		local chobo = KyotenJufuku.new()
		KyotenJufuku.tsumu(chobo, "Shubi", 4, 10, PARAMS)
		expect(KyotenJufuku.nokoriOf(chobo, "Shubi", 15, PARAMS)).toBe(4)
		expect(KyotenJufuku.nokoriOf(chobo, "Shubi", 15.01, PARAMS)).toBe(0)
		expect(KyotenJufuku.sousai(chobo, "Shubi", 2, 15.01, PARAMS)).toBe(0)
		expect(chobo["Shubi"]).toBe(nil)

		-- 個体の撃破が 30 秒で止まった後、36 秒からの計算の損害は全部数える（個体もデータも数えない時間を作らない）
		local list: { Dekigoto } = {}
		for at = 1, 30 do
			table.insert(list, { at = at, kind = "kotai", count = 1 })
		end
		for at = 31, 60 do
			table.insert(list, { at = at + 0.5, kind = "kosen", count = 1 })
		end
		local _, _, _, kazoenai, kekka = nagasu(list, true)
		-- 31.5〜34.5 秒の 4 回は 26〜30 秒の撃破と重なる（27 秒以降の 4 件。35.5 秒には 30 秒の分も消えている）
		expect(kazoenai).toBe(4)
		for index = 35, 60 do
			expect(kekka[index]).toBe(1)
		end
	end
)

test("ほかの部隊の撃破とは突き合わせない", function()
	local chobo = KyotenJufuku.new()
	KyotenJufuku.tsumu(chobo, "ShubiA", 3, 10, PARAMS)
	expect(KyotenJufuku.sousai(chobo, "ShubiB", 2, 10, PARAMS)).toBe(0)
	expect(KyotenJufuku.sousai(chobo, "ShubiA", 2, 10, PARAMS)).toBe(2)
	expect(KyotenJufuku.nokoriOf(chobo, "ShubiA", 10, PARAMS)).toBe(1)
end)

test("0 以下の撃破は積まない", function()
	local chobo = KyotenJufuku.new()
	KyotenJufuku.tsumu(chobo, "Shubi", 0, 10, PARAMS)
	KyotenJufuku.tsumu(chobo, "Shubi", -2, 10, PARAMS)
	expect(chobo["Shubi"]).toBe(nil)
	expect(KyotenJufuku.nokoriOf(chobo, "Shubi", 10, PARAMS)).toBe(0)
end)

test("帳簿を消す（部隊1つと全部）", function()
	local chobo = KyotenJufuku.new()
	KyotenJufuku.tsumu(chobo, "ShubiA", 3, 10, PARAMS)
	KyotenJufuku.tsumu(chobo, "ShubiB", 2, 10, PARAMS)
	KyotenJufuku.kesu(chobo, "ShubiA")
	expect(KyotenJufuku.nokoriOf(chobo, "ShubiA", 10, PARAMS)).toBe(0)
	expect(KyotenJufuku.nokoriOf(chobo, "ShubiB", 10, PARAMS)).toBe(2)
	KyotenJufuku.kesu(chobo)
	expect(KyotenJufuku.nokoriOf(chobo, "ShubiB", 10, PARAMS)).toBe(0)
end)

test("長く続く攻防は、個体と計算の速いほうの速さに寄る（和にならない）", function()
	-- 個体の撃破 0.6 人/秒・計算の損害 0.44 人/秒を 100 秒（#102 の竹林の圏内の計測に近い値）
	local function tsukuru(kotaiRate: number, kosenRate: number): { Dekigoto }
		local list: { Dekigoto } = {}
		for index = 1, math.floor(100 * kotaiRate) do
			table.insert(list, { at = index / kotaiRate, kind = "kotai", count = 1 })
		end
		for index = 1, math.floor(100 * kosenRate) do
			table.insert(list, { at = index / kosenRate + 0.01, kind = "kosen", count = 1 })
		end
		table.sort(list, function(a: Dekigoto, b: Dekigoto): boolean
			return a.at < b.at
		end)
		return list
	end
	-- 個体が速い: 最初の計算の損害より前に撃破があるので、計算の損害は全部重なり、合計は個体の側と同じ
	local kazoeta, kotai, kosen = nagasu(tsukuru(0.6, 0.44), true)
	expect(kotai).toBe(60)
	expect(kosen).toBe(44)
	expect(kazoeta).toBe(60)
	-- 計算が速い: 合計は計算の側と同じ
	local osoi, osoiKotai, osoiKosen = nagasu(tsukuru(0.2, 0.6), true)
	expect(osoiKotai).toBe(20)
	expect(osoiKosen).toBe(60)
	expect(osoi).toBe(60)
	-- 切なら和
	expect((nagasu(tsukuru(0.6, 0.44), false))).toBe(104)
end)

test("どの順に来ても、数えた合計は片方だけを下回らず和を超えない", function()
	-- 決まった乱数（線形合同法）で、撃破と損害の順・間隔・数を変えて流す。途中の確かめは nagasu の中
	local seed = 12345
	local function rand(): number
		seed = (seed * 1103515245 + 12345) % 2147483648
		return seed / 2147483648
	end
	for _ = 1, 30 do
		local list: { Dekigoto } = {}
		local at = 0
		for _ = 1, 80 do
			at += rand() * 4
			table.insert(list, {
				at = at,
				kind = if rand() < 0.5 then "kotai" else "kosen",
				count = 1 + math.floor(rand() * 3),
				butai = if rand() < 0.7 then "ShubiA" else "ShubiB",
			})
		end
		local on = nagasu(list, true)
		local off, kotai, kosen = nagasu(list, false)
		expect(off).toBe(kotai + kosen)
		expect(on <= off).toBe(true)
	end
end)

test("計算の損害が先に来て数えた後の撃破は、次の計算の損害から引く", function()
	local _, _, _, kazoenai, kekka = nagasu({
		{ at = 1, kind = "kosen", count = 1 },
		{ at = 1.5, kind = "kotai", count = 1 },
		{ at = 3, kind = "kosen", count = 1 },
		{ at = 5, kind = "kosen", count = 1 },
	}, true)
	expect(kekka).toEqual({ 1, 1, 0, 1 })
	expect(kazoenai).toBe(1)
end)
