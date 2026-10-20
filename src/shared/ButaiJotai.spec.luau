--!strict
local ButaiJotai = require("./ButaiJotai")
local Config = require("./Config")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 詳細に出す部隊の様子。over で一部を書き換える
local function input(over: { [string]: any }): ButaiJotai.ShosaiInput
	local base: { [string]: any } = {
		name = "試験の上忍3の部隊",
		jotai = "Taiki",
		junban = false,
		fukuhei = false,
		ikisaki = nil,
		geigeki = false,
		aite = nil,
		aiteHeisu = nil,
		heisu = 30,
		kijun = nil,
		kusen = false,
		owari = false,
		shiki = 50,
		joninHealth = nil,
		joninMaxHealth = nil,
	}
	for key, value in over do
		base[key] = value
	end
	return base :: any
end

test("交戦の相手がいれば、目的地があっても交戦", function()
	expect(ButaiJotai.jotaiOf(true, false, true)).toBe("Kosen")
	expect(ButaiJotai.jotaiOf(true, false, false)).toBe("Kosen")
end)

test("目的地へ進めるなら進軍、目的地が無ければ待機", function()
	expect(ButaiJotai.jotaiOf(false, false, true)).toBe("Shingun")
	expect(ButaiJotai.jotaiOf(false, false, false)).toBe("Taiki")
end)

test("交戦中の敵の手前で待つ部隊は、目的地があっても待機", function()
	expect(ButaiJotai.jotaiOf(false, true, true)).toBe("Taiki")
end)

test(
	"苦戦の基準は交戦を始めたときの兵数で、同じ相手との交戦の間は変えない",
	function()
		local kijun = ButaiJotai.updateKijun(nil, "Teki1", 30)
		expect(kijun).toEqual({ aite = "Teki1", heisu = 30 })
		-- 兵数が減っても基準は交戦を始めたときのまま
		kijun = ButaiJotai.updateKijun(kijun, "Teki1", 18)
		expect(kijun).toEqual({ aite = "Teki1", heisu = 30 })
	end
)

test("交戦の相手が替わったら、替わったときの兵数で基準を取り直す", function()
	local kijun = ButaiJotai.updateKijun(nil, "Teki1", 30)
	kijun = ButaiJotai.updateKijun(kijun, "Teki1", 20)
	-- Teki1 を破ってすぐ Teki2 と交戦したら、20 を基準にする
	kijun = ButaiJotai.updateKijun(kijun, "Teki2", 20)
	expect(kijun).toEqual({ aite = "Teki2", heisu = 20 })
	expect(ButaiJotai.isKusen("Kosen", 15, (kijun :: ButaiJotai.Kijun).heisu)).toBe(false)
	expect(ButaiJotai.isKusen("Kosen", 10, (kijun :: ButaiJotai.Kijun).heisu)).toBe(true)
end)

test("交戦を終えたら基準を捨てる", function()
	local kijun = ButaiJotai.updateKijun(nil, "Teki1", 30)
	expect(ButaiJotai.updateKijun(kijun, nil, 12)).toBe(nil)
	-- また交戦を始めたら、その時の兵数を基準にする
	expect(ButaiJotai.updateKijun(nil, "Teki1", 12)).toEqual({ aite = "Teki1", heisu = 12 })
end)

test("苦戦は、交戦中で兵数が基準の KusenRate 以下（ちょうどを含む）", function()
	local rate = Config.Minimap.KusenRate
	expect(ButaiJotai.kusenLine(30)).toBe(math.floor(30 * rate))
	local params = table.clone(Config.Minimap)
	params.KusenRate = 0.5
	expect(ButaiJotai.isKusen("Kosen", 16, 30, params)).toBe(false)
	expect(ButaiJotai.isKusen("Kosen", 15, 30, params)).toBe(true)
	expect(ButaiJotai.isKusen("Kosen", 1, 30, params)).toBe(true)
	-- 基準が奇数なら、半分の端数を超えない兵数から苦戦
	expect(ButaiJotai.isKusen("Kosen", 16, 31, params)).toBe(false)
	expect(ButaiJotai.isKusen("Kosen", 15, 31, params)).toBe(true)
end)

test("割合は Config で変えられる", function()
	local params = table.clone(Config.Minimap)
	params.KusenRate = 0.3
	expect(ButaiJotai.isKusen("Kosen", 10, 30, params)).toBe(false)
	expect(ButaiJotai.isKusen("Kosen", 9, 30, params)).toBe(true)
end)

test(
	"立ち止まっただけ（待機・交戦の順番待ち）や進軍では、兵数が減っていても苦戦にしない",
	function()
		expect(ButaiJotai.isKusen("Taiki", 5, 30)).toBe(false)
		expect(ButaiJotai.isKusen("Shingun", 5, 30)).toBe(false)
		-- 基準が無ければ（交戦していなければ）苦戦にしない
		expect(ButaiJotai.isKusen("Kosen", 5, nil)).toBe(false)
		expect(ButaiJotai.isKusen("Kosen", 0, 0)).toBe(false)
	end
)

test("補充で兵数が割合を超えたら苦戦を解く", function()
	local params = table.clone(Config.Minimap)
	params.KusenRate = 0.5
	expect(ButaiJotai.isKusen("Kosen", 14, 30, params)).toBe(true)
	expect(ButaiJotai.isKusen("Kosen", 22, 30, params)).toBe(false)
end)

test(
	"交戦終了の札は、交戦が終わってから KosenOwariTime 秒だけ、交戦していない間に出す",
	function()
		local params = table.clone(Config.Minimap)
		params.KosenOwariTime = 5
		expect(ButaiJotai.isOwari("Shingun", 100, 100, params)).toBe(true)
		expect(ButaiJotai.isOwari("Taiki", 100, 105, params)).toBe(true)
		expect(ButaiJotai.isOwari("Shingun", 100, 105.5, params)).toBe(false)
		-- また交戦を始めたら出さない
		expect(ButaiJotai.isOwari("Kosen", 100, 101, params)).toBe(false)
		-- 交戦したことが無ければ出さない
		expect(ButaiJotai.isOwari("Shingun", nil, 100, params)).toBe(false)
	end
)

test("上忍の体力が上限の JoninHealthLow 以下なら低下", function()
	local params = table.clone(Config.Minimap)
	params.JoninHealthLow = 0.5
	expect(ButaiJotai.isJoninLow(300, 600, params)).toBe(true)
	expect(ButaiJotai.isJoninLow(301, 600, params)).toBe(false)
	expect(ButaiJotai.isJoninLow(0, 0, params)).toBe(false)
end)

test("表示名は、上忍・伏兵・拠点の守備・部隊 ID の順に決める", function()
	expect(ButaiJotai.nameOf("Mikata1", "試験の上忍3", false, nil)).toBe("試験の上忍3の部隊")
	-- 上忍のいる守備の部隊は上忍の名前
	expect(ButaiJotai.nameOf("Teki2", "試験の上忍2", false, "峠のふもと")).toBe("試験の上忍2の部隊")
	expect(ButaiJotai.nameOf("Fukuhei1", nil, true, nil)).toBe("伏兵部隊")
	expect(ButaiJotai.nameOf("Mikata2", nil, false, "伊賀の本陣")).toBe("伊賀の本陣の守備")
	expect(ButaiJotai.nameOf("Tsuika1", nil, false, nil)).toBe("Tsuika1")
end)

test("詳細の進軍は行き先、迎え撃ちは相手、目的地の名前が無ければ進軍だけ", function()
	local shingun = ButaiJotai.shosaiOf(input({ jotai = "Shingun", ikisaki = "峠のふもと", heisu = 28 }))
	expect(shingun.jotai).toBe("進軍 → 峠のふもと")
	expect(shingun.heisu).toBe("兵 28")
	expect(shingun.fuda).toBe(nil)
	local geigeki =
		ButaiJotai.shosaiOf(input({ jotai = "Shingun", ikisaki = "試験の上忍1の部隊", geigeki = true }))
	expect(geigeki.jotai).toBe("迎撃 → 試験の上忍1の部隊")
	expect(ButaiJotai.shosaiOf(input({ jotai = "Shingun" })).jotai).toBe("進軍")
end)

test(
	"詳細の交戦は、相手と、交戦を始めたときからの兵数の変化と相手の兵数を出す",
	function()
		local shosai = ButaiJotai.shosaiOf(input({
			jotai = "Kosen",
			aite = "試験の上忍1の部隊",
			aiteHeisu = 25,
			heisu = 18,
			kijun = 30,
		}))
		expect(shosai.jotai).toBe("交戦 vs 試験の上忍1の部隊")
		expect(shosai.heisu).toBe("兵 30→18  敵兵 25")
		expect(shosai.fuda).toBe(nil)
	end
)

test("詳細の待機は、潜伏中と交戦の順番待ちを添える", function()
	expect(ButaiJotai.shosaiOf(input({})).jotai).toBe("待機")
	expect(ButaiJotai.shosaiOf(input({ junban = true })).jotai).toBe("待機（交戦の順番待ち）")
	expect(ButaiJotai.shosaiOf(input({ fukuhei = true })).jotai).toBe("待機（潜伏中）")
end)

test("札は苦戦を交戦終了より先に出す", function()
	expect(ButaiJotai.shosaiOf(input({ jotai = "Kosen", kusen = true, owari = true })).fuda).toBe("苦戦")
	expect(ButaiJotai.shosaiOf(input({ jotai = "Shingun", owari = true })).fuda).toBe("交戦終了")
end)

test("士気は四捨五入、上忍の体力は切り上げ、低下していれば添える", function()
	local params = table.clone(Config.Minimap)
	params.JoninHealthLow = 0.5
	local shosai = ButaiJotai.shosaiOf(input({ shiki = 47.6, joninHealth = 420.2, joninMaxHealth = 600 }), params)
	expect(shosai.shiki).toBe("士気 48  上忍 421/600")
	expect(shosai.joninLow).toBe(false)
	local low = ButaiJotai.shosaiOf(input({ shiki = 40, joninHealth = 180, joninMaxHealth = 600 }), params)
	expect(low.shiki).toBe("士気 40  上忍 180/600 低下")
	expect(low.joninLow).toBe(true)
	-- 率いる上忍がいなければ士気だけ
	expect(ButaiJotai.shosaiOf(input({ shiki = 50 })).shiki).toBe("士気 50")
end)

test(
	"待機と移動は、サーバーが書いた実理由で書く。理由が無い待機は待機だけ",
	function()
		expect(ButaiJotai.shosaiOf(input({ riyu = "Shubi" })).jotai).toBe("待機（守備）")
		expect(ButaiJotai.shosaiOf(input({ riyu = "Senryoku" })).jotai).toBe("待機（戦力不足）")
		expect(ButaiJotai.shosaiOf(input({ riyu = "KeiroNashi" })).jotai).toBe("待機（帰り道なし）")
		expect(ButaiJotai.shosaiOf(input({ riyu = "Teishi" })).jotai).toBe("待機（停止中）")
		expect(ButaiJotai.shosaiOf(input({})).jotai).toBe("待機")
		-- 知らないコードと、動きの理由（攻略）の待機は理由を添えない
		expect(ButaiJotai.shosaiOf(input({ riyu = "Nazo" })).jotai).toBe("待機")
		expect(ButaiJotai.shosaiOf(input({ riyu = "Koryaku" })).jotai).toBe("待機")
		expect(ButaiJotai.shosaiOf(input({ jotai = "Shingun", riyu = "Kikan", ikisaki = "伊賀の本陣" })).jotai).toBe(
			"帰還 → 伊賀の本陣"
		)
		-- 目指す拠点（Mokuhyo）があれば、次に向かう拠点（Ikisaki）より先に書く
		expect(
			ButaiJotai.shosaiOf(
				input({ jotai = "Shingun", riyu = "Saisetsuzoku", ikisaki = "川辺", mokuhyo = "門前" })
			).jotai
		).toBe("再接続 → 門前")
		expect(ButaiJotai.shosaiOf(input({ jotai = "Shingun", riyu = "Tettai", ikisaki = "峠のふもと" })).jotai).toBe(
			"撤退 → 峠のふもと"
		)
		expect(ButaiJotai.shosaiOf(input({ jotai = "Shingun", riyu = "Toppa", mokuhyo = "門前" })).jotai).toBe(
			"突破 → 門前"
		)
		expect(ButaiJotai.shosaiOf(input({ jotai = "Shingun", riyu = "Koryaku", ikisaki = "崖下" })).jotai).toBe(
			"攻略 → 崖下"
		)
		expect(ButaiJotai.shosaiOf(input({ jotai = "Shingun", riyu = "Tettai" })).jotai).toBe("撤退")
		-- 待つ理由（守備）と差し替えは、進軍の書き方を変えない
		expect(ButaiJotai.shosaiOf(input({ jotai = "Shingun", riyu = "Shubi", ikisaki = "川辺" })).jotai).toBe(
			"進軍 → 川辺"
		)
		expect(ButaiJotai.shosaiOf(input({ jotai = "Shingun", riyu = "Sashikae", ikisaki = "川辺" })).jotai).toBe(
			"進軍 → 川辺"
		)
		-- 迎え撃ちは相手の部隊へ向かう今までの書き方
		expect(
			ButaiJotai.shosaiOf(
				input({ jotai = "Shingun", riyu = "Geigeki", geigeki = true, ikisaki = "試験の上忍1の部隊" })
			).jotai
		).toBe("迎撃 → 試験の上忍1の部隊")
		-- 潜伏と交戦の順番待ちは今までどおり（理由のコードより先）
		expect(ButaiJotai.shosaiOf(input({ fukuhei = true, riyu = "Shubi" })).jotai).toBe("待機（潜伏中）")
		expect(ButaiJotai.shosaiOf(input({ junban = true })).jotai).toBe("待機（交戦の順番待ち）")
	end
)

test("部隊を失った上忍の詳細は、名前・動き・部隊なし・上忍の体力", function()
	local text = ButaiJotai.joninShosaiOf({
		name = "試験の上忍3",
		jotai = "Gouryu",
		riyu = nil,
		ikisaki = "伊賀の本陣",
		health = 120.4,
		maxHealth = 600,
	})
	expect(text.name).toBe("試験の上忍3")
	expect(text.fuda).toBe(nil)
	expect(text.jotai).toBe("合流 → 伊賀の本陣")
	expect(text.heisu).toBe("部隊なし")
	expect(text.shiki).toBe("上忍 121/600 低下")
	expect(text.joninLow).toBe(true)
	expect(text.taiki).toBe(false)
	local bobi = ButaiJotai.joninShosaiOf({
		name = "試験の上忍3",
		jotai = "Bobi",
		riyu = nil,
		ikisaki = "門前",
		health = 600,
		maxHealth = 600,
	})
	expect(bobi.jotai).toBe("防備（門前）")
	expect(bobi.shiki).toBe("上忍 600/600")
	local keiro = ButaiJotai.joninShosaiOf({
		name = "試験の上忍3",
		jotai = "Taiki",
		riyu = "KeiroNashi",
		ikisaki = nil,
		health = 300,
		maxHealth = 600,
	})
	expect(keiro.jotai).toBe("待機（帰り道なし）")
	expect(keiro.taiki).toBe(true)
	local kiken = ButaiJotai.joninShosaiOf({
		name = "試験の上忍3",
		jotai = "Taiki",
		riyu = "Kiken",
		ikisaki = nil,
		health = 300,
		maxHealth = 600,
	})
	expect(kiken.jotai).toBe("待機（行き先が危険）")
	local chohatsu = ButaiJotai.joninShosaiOf({
		name = "試験の上忍3",
		jotai = "Chohatsu",
		riyu = "Chohatsu",
		ikisaki = nil,
		health = 300,
		maxHealth = 600,
	})
	expect(chohatsu.jotai).toBe("挑発に乗った")
	expect(chohatsu.taiki).toBe(false)
	-- サーバーが何も書いていなければ、部隊なしの待機
	local nothing = ButaiJotai.joninShosaiOf({
		name = "試験の上忍3",
		jotai = nil,
		riyu = nil,
		ikisaki = nil,
		health = 300,
		maxHealth = 600,
	})
	expect(nothing.jotai).toBe("待機（部隊なし）")
	expect(nothing.shiki).toBe("上忍 300/600 低下")
end)
