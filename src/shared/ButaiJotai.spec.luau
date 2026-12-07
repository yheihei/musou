--!strict
local ButaiJotai = require("./ButaiJotai")
local Config = require("./Config")
local Moji = require("./Moji")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 詳細に出す部隊の様子。over で一部を書き換える
local function input(over: { [string]: any }): ButaiJotai.ShosaiInput
	local base: { [string]: any } = {
		id = "Mikata1",
		name = "試験の上忍3",
		jotai = "Taiki",
		junban = false,
		fukuhei = false,
		ikisaki = nil,
		geigeki = false,
		aite = nil,
		heisu = 30,
		kusen = false,
		owari = false,
		shiki = 50,
		joninHealth = nil,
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

test("表示名は、上忍・伏兵・拠点の守備・部隊 ID の順に決める", function()
	expect(ButaiJotai.nameOf("Mikata1", "試験の上忍3", false, nil)).toBe("試験の上忍3")
	-- 上忍のいる守備の部隊は上忍の名前
	expect(ButaiJotai.nameOf("Teki2", "試験の上忍2", false, "峠のふもと")).toBe("試験の上忍2")
	expect(ButaiJotai.nameOf("Fukuhei1", nil, true, nil)).toBe("伏兵部隊")
	expect(ButaiJotai.nameOf("Mikata2", nil, false, "伊賀の本陣")).toBe("伊賀の本陣の守備")
	expect(ButaiJotai.nameOf("Tsuika1", nil, false, nil)).toBe("Tsuika1")
end)

test("詳細の進軍は行き先、迎え撃ちは相手、目的地の名前が無ければ進軍だけ", function()
	local shingun = ButaiJotai.shosaiOf(input({ jotai = "Shingun", ikisaki = "峠のふもと", heisu = 28 }))
	expect(shingun.jotai).toBe("進軍 → 峠のふもと")
	expect(shingun.heisu).toBe("兵力 28")
	expect(shingun.fuda).toBe(nil)
	local geigeki = ButaiJotai.shosaiOf(input({ jotai = "Shingun", ikisaki = "試験の上忍1", geigeki = true }))
	expect(geigeki.jotai).toBe("迎撃 → 試験の上忍1")
	expect(ButaiJotai.shosaiOf(input({ jotai = "Shingun" })).jotai).toBe("進軍")
end)

test(
	"詳細の交戦は2行目に相手を書き、兵力の行には交戦を始めたときからの兵数の変化と相手の兵数を足さない（#119 の PM判断 10/22 15:54）",
	function()
		local shosai = ButaiJotai.shosaiOf(input({
			jotai = "Kosen",
			aite = "試験の上忍1",
			heisu = 18,
		}))
		expect(shosai.jotai).toBe("交戦 vs 試験の上忍1")
		expect(shosai.heisu).toBe("兵力 18")
		expect(shosai.fuda).toBe(nil)
	end
)

test(
	"詳細の待機は、潜伏中と交戦の順番待ちをその語だけで書く（待つことを「待機」と2度書かない）",
	function()
		expect(ButaiJotai.shosaiOf(input({})).jotai).toBe("待機")
		expect(ButaiJotai.shosaiOf(input({ junban = true })).jotai).toBe("交戦の順番待ち")
		expect(ButaiJotai.shosaiOf(input({ fukuhei = true })).jotai).toBe("潜伏中")
	end
)

test("札は苦戦を交戦終了より先に出す", function()
	expect(ButaiJotai.shosaiOf(input({ jotai = "Kosen", kusen = true, owari = true })).fuda).toBe("苦戦")
	expect(ButaiJotai.shosaiOf(input({ jotai = "Shingun", owari = true })).fuda).toBe("交戦終了")
end)

test(
	"士気は四捨五入し、率いる上忍の体力と低下は書かない（#119 の PM判断 10/22 15:54）",
	function()
		local shosai = ButaiJotai.shosaiOf(input({ shiki = 47.6, joninHealth = 420.2 }))
		expect(shosai.shiki).toBe("士気 48")
		-- 体力が減っていても同じ（体力の数・「低下」・体力による字の色の印を出さない）
		local low = ButaiJotai.shosaiOf(input({ shiki = 40, joninHealth = 1 }))
		expect(low.shiki).toBe("士気 40")
		expect((low :: any).joninLow).toBe(nil)
		expect(ButaiJotai.shosaiOf(input({ shiki = 50 })).shiki).toBe("士気 50")
	end
)

test(
	"待機と移動は、サーバーが書いた実理由で書く。理由が無い待機は待機だけ",
	function()
		-- 守備・停止中は待つ様子の語だけ。戦力不足・帰り道なしは待つ理由なので「待機（…）」
		expect(ButaiJotai.shosaiOf(input({ riyu = "Shubi" })).jotai).toBe("守備")
		expect(ButaiJotai.shosaiOf(input({ riyu = "Senryoku" })).jotai).toBe("待機（戦力不足）")
		expect(ButaiJotai.shosaiOf(input({ riyu = "KeiroNashi" })).jotai).toBe("待機（帰り道なし）")
		expect(ButaiJotai.shosaiOf(input({ riyu = "Kiken" })).jotai).toBe("待機（行き先が危険）")
		expect(ButaiJotai.shosaiOf(input({ riyu = "Teishi" })).jotai).toBe("停止中")
		expect(ButaiJotai.shosaiOf(input({})).jotai).toBe("待機")
		-- 知らないコードは理由を添えない（攻略の待機は下の件。#102 の PM判断 2026-10-28 11:45 の前は「待機」だった）
		expect(ButaiJotai.shosaiOf(input({ riyu = "Nazo" })).jotai).toBe("待機")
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
				input({ jotai = "Shingun", riyu = "Geigeki", geigeki = true, ikisaki = "試験の上忍1" })
			).jotai
		).toBe("迎撃 → 試験の上忍1")
		-- 潜伏と交戦の順番待ちは今までどおり理由のコードより先
		expect(ButaiJotai.shosaiOf(input({ fukuhei = true, riyu = "Shubi" })).jotai).toBe("潜伏中")
		expect(ButaiJotai.shosaiOf(input({ junban = true })).jotai).toBe("交戦の順番待ち")
	end
)

test(
	"取られた担当の拠点を取り返す部隊は、向かう間も中にとどまって攻める間も「奪回 → {拠点}」（守備・帰還と書かない）",
	function()
		-- #102 の PM判断 2026-10-28 09:45 の1。前は向かう間が「帰還 → 峠のふもと」、中が「守備（峠のふもと）」だった
		expect(
			ButaiJotai.shosaiOf(
				input({ jotai = "Shingun", riyu = "Dakkai", mokuhyo = "峠のふもと", ikisaki = "峠のふもと" })
			).jotai
		).toBe("奪回 → 峠のふもと")
		expect(ButaiJotai.shosaiOf(input({ riyu = "Dakkai", mokuhyo = "峠のふもと" })).jotai).toBe(
			"奪回 → 峠のふもと"
		)
		expect(ButaiJotai.shosaiOf(input({ riyu = "Dakkai" })).jotai).toBe("奪回")
		-- 拠点の守備の部隊の名前でも同じ（名前と同じことを言う守備と違い、2行目を出す）
		expect(
			ButaiJotai.shosaiOf(
				input({ name = "峠のふもとの守備", riyu = "Dakkai", mokuhyo = "峠のふもと" })
			).jotai
		).toBe("奪回 → 峠のふもと")
		-- 交戦・交戦の順番待ちは今までどおり先
		expect(
			ButaiJotai.shosaiOf(
				input({ jotai = "Kosen", aite = "上忍3", riyu = "Dakkai", mokuhyo = "峠のふもと" })
			).jotai
		).toBe("交戦 vs 上忍3")
		expect(ButaiJotai.shosaiOf(input({ junban = true, riyu = "Dakkai", mokuhyo = "峠のふもと" })).jotai).toBe(
			"交戦の順番待ち"
		)
	end
)

test(
	"攻城兵器を護衛する部隊は、向かう間もそばにとどまる間も「護衛 → {兵器の名前}」（#346。守備・進軍と書かない）",
	function()
		local Heiki = require("./Heiki")
		-- どのステージのどの兵器の名前でも（兵器の名前は表から。兵器で分けない）
		for _, list in Heiki.definitions do
			for _, teigi in list do
				local text = `護衛 → {teigi.name}`
				expect(ButaiJotai.shosaiOf(input({ jotai = "Shingun", riyu = "Goei", mokuhyo = teigi.name })).jotai).toBe(
					text
				)
				expect(ButaiJotai.shosaiOf(input({ riyu = "Goei", mokuhyo = teigi.name })).jotai).toBe(text)
			end
		end
		expect(ButaiJotai.shosaiOf(input({ jotai = "Shingun", riyu = "Goei", mokuhyo = "衝車" })).jotai).toBe(
			"護衛 → 衝車"
		)
		-- 名前が届いていなければ理由だけ
		expect(ButaiJotai.shosaiOf(input({ riyu = "Goei" })).jotai).toBe("護衛")
		-- 壊しに来る隊と戦う間は、今までどおり交戦の相手
		expect(
			ButaiJotai.shosaiOf(input({ jotai = "Kosen", aite = "大手番", riyu = "Goei", mokuhyo = "衝車" })).jotai
		).toBe("交戦 vs 大手番")
	end
)

test(
	"相手の拠点の中にとどまって攻める部隊は、向かう間と同じく「攻略 → {拠点}」（再接続・突破も同じ）。"
		.. "経路なし・戦力不足などの本当の待機は待つ理由のまま",
	function()
		-- #102 の PM判断 2026-10-28 11:45「敵拠点内で実際に攻略を続ける場合は詳細を『攻略 → {拠点}』に揃える」。前は「待機」だった
		local kenzai: ButaiJotai.GundanInput = { yobihei = 15, zanheiryoku = 45, jotai = "Kenzai", butai = "Mikata1" }
		local function naka(over: { [string]: any }): string?
			local base: { [string]: any } = { name = "上忍3", joninHealth = 540, gundan = kenzai }
			for key, value in over do
				base[key] = value
			end
			return ButaiJotai.shosaiOf(input(base)).jotai
		end
		expect(naka({ riyu = "Koryaku", mokuhyo = "中央" })).toBe("攻略 → 中央")
		-- 向かう間と同じ文
		expect(naka({ jotai = "Shingun", riyu = "Koryaku", mokuhyo = "中央", ikisaki = "中央" })).toBe(
			"攻略 → 中央"
		)
		-- 孤立してつなぎ直す拠点・帰り道を開く拠点の中で攻める間も、向かう間の理由のまま
		expect(naka({ riyu = "Saisetsuzoku", mokuhyo = "中央" })).toBe("再接続 → 中央")
		expect(naka({ riyu = "Toppa", mokuhyo = "中央" })).toBe("突破 → 中央")
		-- 目指す拠点が届いていなければ理由だけ（奪回と同じ）
		expect(naka({ riyu = "Koryaku" })).toBe("攻略")
		-- 敵軍の部隊も同じ書き方
		expect(naka({
			id = "Teki1",
			name = "上忍1",
			gundan = { yobihei = 15, zanheiryoku = 45, jotai = "Kenzai", butai = "Teki1" },
			riyu = "Koryaku",
			mokuhyo = "西",
		})).toBe("攻略 → 西")
		-- 本当の待機は待つ理由のまま（経路なしは攻め先の中で待っていても「待機（帰り道なし）」）
		expect(naka({ riyu = "KeiroNashi" })).toBe("待機（帰り道なし）")
		expect(naka({ riyu = "Senryoku", mokuhyo = "西" })).toBe("待機（戦力不足）")
		expect(naka({ riyu = "Kiken" })).toBe("待機（行き先が危険）")
		expect(naka({ riyu = "Teishi" })).toBe("停止中")
		-- 交戦・交戦の順番待ちは今までどおり先
		expect(naka({ jotai = "Kosen", aite = "中央の守備", riyu = "Koryaku", mokuhyo = "中央" })).toBe(
			"交戦 vs 中央の守備"
		)
		expect(naka({ junban = true, riyu = "Koryaku", mokuhyo = "中央" })).toBe("交戦の順番待ち")
		-- 上忍の撃破の後に残った部隊（率いる上忍がいない）は、今までどおり上忍の再起待ちが先
		expect(ButaiJotai.shosaiOf(input({
			gundan = { yobihei = 20, zanheiryoku = 50, jotai = "Saikimachi" },
			riyu = "Koryaku",
			mokuhyo = "中央",
		})).jotai).toBe("再出撃待ち")
		-- 救援が要る自分の軍の拠点の中にいる救援は下の件（#102 の PM判断 2026-10-28 13:45 の4 の前は「待機」だった）
	end
)

test(
	"救援が要る自分の軍の拠点の中で救援を続ける部隊は、向かう間と同じく「救援 → {拠点}」。"
		.. "救援が終わった後の待機と、停止・経路なし・戦力不足・交戦などは今までどおり",
	function()
		-- #102 の PM判断 2026-10-28 13:45 の4「救援の部隊も、救援対象の自軍拠点内で救援の目的を継続している間は『救援 → 拠点』に
		-- 揃えます。停止・経路なし・戦力不足・交戦等の既存の優先理由を覆わず、救援終了後の本当の待機も救援表示にしません」。前は「待機」
		local kenzai: ButaiJotai.GundanInput = { yobihei = 15, zanheiryoku = 45, jotai = "Kenzai", butai = "Teki2" }
		local function naka(over: { [string]: any }): string?
			local base: { [string]: any } = { id = "Teki2", name = "上忍2", joninHealth = 600, gundan = kenzai }
			for key, value in over do
				base[key] = value
			end
			return ButaiJotai.shosaiOf(input(base)).jotai
		end
		expect(naka({ riyu = "Kyuen", mokuhyo = "中央" })).toBe("救援 → 中央")
		-- 向かう間と同じ文
		expect(naka({ jotai = "Shingun", riyu = "Kyuen", mokuhyo = "中央", ikisaki = "中央" })).toBe(
			"救援 → 中央"
		)
		-- 目指す拠点が届いていなければ理由だけ（攻略と同じ）
		expect(naka({ riyu = "Kyuen" })).toBe("救援")
		-- 味方軍の部隊も同じ書き方
		expect(naka({
			id = "Mikata1",
			name = "上忍3",
			gundan = { yobihei = 15, zanheiryoku = 45, jotai = "Kenzai", butai = "Mikata1" },
			riyu = "Kyuen",
			mokuhyo = "西",
		})).toBe("救援 → 西")
		-- 救援が終わった後は、判断が替えた理由で書く（同じ拠点にとどまる担当の拠点の守備、担当の拠点へ戻る帰還）
		expect(naka({ riyu = "Shubi", mokuhyo = "中央" })).toBe("守備（中央）")
		expect(naka({ jotai = "Shingun", riyu = "Kikan", mokuhyo = "東", ikisaki = "東" })).toBe("帰還 → 東")
		expect(naka({})).toBe("待機")
		-- 本当の待機は待つ理由のまま
		expect(naka({ riyu = "KeiroNashi" })).toBe("待機（帰り道なし）")
		expect(naka({ riyu = "Senryoku", mokuhyo = "中央" })).toBe("待機（戦力不足）")
		expect(naka({ riyu = "Kiken" })).toBe("待機（行き先が危険）")
		expect(naka({ riyu = "Teishi" })).toBe("停止中")
		-- 交戦・交戦の順番待ち・潜伏は今までどおり先
		expect(naka({ jotai = "Kosen", aite = "上忍3", riyu = "Kyuen", mokuhyo = "中央" })).toBe(
			"交戦 vs 上忍3"
		)
		expect(naka({ junban = true, riyu = "Kyuen", mokuhyo = "中央" })).toBe("交戦の順番待ち")
		expect(naka({ fukuhei = true, riyu = "Kyuen", mokuhyo = "中央" })).toBe("潜伏中")
		-- 上忍の撃破の後に残った部隊（率いる上忍がいない）は、今までどおり上忍の再起待ちが先
		expect(ButaiJotai.shosaiOf(input({
			id = "Teki2",
			gundan = { yobihei = 20, zanheiryoku = 50, jotai = "Saikimachi" },
			riyu = "Kyuen",
			mokuhyo = "中央",
		})).jotai).toBe("再出撃待ち")
		-- 増援を待つ救援の上忍（部隊を率いない上忍）の2行目は前から同じ「救援 → {拠点}」
		local jonin = ButaiJotai.joninShosaiOf({
			name = "上忍2",
			jotai = ButaiJotai.joninJotaiCodeOf("Kyuen"),
			riyu = "Kyuen",
			ikisaki = "中央",
			health = 300,
			gundan = { yobihei = 25, zanheiryoku = 30, jotai = "Zoen" },
		})
		expect(jonin.jotai).toBe("救援 → 中央")
	end
)

test(
	"拠点の守備の部隊が担当の拠点を守っているだけなら、名前と同じことなので2行目を出さない。ほかの守備は守る拠点を添える",
	function()
		-- 配置の守備の部隊（方針の判断が担当の拠点を目指す拠点にする）と、補充で作った守備の部隊（目指す拠点が無い）
		local haichi = ButaiJotai.shosaiOf(input({
			id = "Mikata2",
			name = "門前の守備",
			riyu = "Shubi",
			mokuhyo = "門前",
			heisu = 4,
			gundan = { yobihei = 86, zanheiryoku = 90, jotai = "Kenzai" },
		}))
		expect(haichi.name).toBe("◆ 門前の守備")
		expect(haichi.jotai).toBe(nil)
		expect(haichi.heisu).toBe("兵力 90")
		expect(haichi.shiki).toBe("士気 50")
		expect(
			ButaiJotai.shosaiOf(input({ id = "ShubiHonjin", name = "伊賀の本陣の守備", riyu = "Shubi" })).jotai
		).toBe(nil)
		-- 担当の拠点へたどれずに別の拠点を守っていれば、守る拠点を添える
		expect(ButaiJotai.shosaiOf(input({ name = "門前の守備", riyu = "Shubi", mokuhyo = "竹林" })).jotai).toBe(
			"守備（竹林）"
		)
		-- 上忍の部隊（上忍が倒れて残った部隊も）の守備は、名前に拠点が無いので守る拠点を添える
		expect(
			ButaiJotai.shosaiOf(input({ name = "試験の上忍2", riyu = "Shubi", mokuhyo = "峠のふもと" })).jotai
		).toBe("守備（峠のふもと）")
		expect(ButaiJotai.shosaiOf(input({ riyu = "Shubi" })).jotai).toBe("守備")
		-- 守備の部隊でも、動く・迎え撃つ・交戦する・順番を待つ間は今までどおり書く
		local name = "門前の守備"
		expect(ButaiJotai.shosaiOf(input({ name = name, jotai = "Shingun", riyu = "Kikan", mokuhyo = "門前" })).jotai).toBe(
			"帰還 → 門前"
		)
		expect(ButaiJotai.shosaiOf(input({
			name = name,
			jotai = "Shingun",
			riyu = "Geigeki",
			geigeki = true,
			ikisaki = "試験の上忍1",
		})).jotai).toBe("迎撃 → 試験の上忍1")
		expect(ButaiJotai.shosaiOf(input({ name = name, jotai = "Kosen", aite = "試験の上忍1" })).jotai).toBe(
			"交戦 vs 試験の上忍1"
		)
		expect(ButaiJotai.shosaiOf(input({ name = name, junban = true, riyu = "Junban" })).jotai).toBe(
			"交戦の順番待ち"
		)
		-- 表示名から、拠点の守備の部隊の拠点を引く（nameOf の逆）
		expect(ButaiJotai.shubiKyotenOf("門前の守備")).toBe("門前")
		expect(ButaiJotai.shubiKyotenOf(ButaiJotai.nameOf("Shubi1", nil, false, "峠のふもと"))).toBe(
			"峠のふもと"
		)
		expect(ButaiJotai.shubiKyotenOf(ButaiJotai.nameOf("Mikata1", "試験の上忍3", false, "門前"))).toBe(nil)
		expect(ButaiJotai.shubiKyotenOf("伏兵部隊")).toBe(nil)
		expect(ButaiJotai.shubiKyotenOf("Tsuika1")).toBe(nil)
		expect(ButaiJotai.shubiKyotenOf("の守備")).toBe(nil)
	end
)

test(
	"部隊を失った上忍の詳細は、印と名前・動き・兵力と部隊なし。上忍の体力は書かない（#119 の PM判断 10/22 15:54）",
	function()
		local text = ButaiJotai.joninShosaiOf({
			name = "試験の上忍3",
			jotai = "Gouryu",
			riyu = nil,
			ikisaki = "伊賀の本陣",
			health = 120.4,
		})
		expect(text.name).toBe("◆ 試験の上忍3")
		expect(text.fuda).toBe(nil)
		expect(text.jotai).toBe("合流 → 伊賀の本陣")
		-- 帳簿の無い戦いでは部隊が無いので兵力は 0
		expect(text.heisu).toBe("兵力 0")
		expect(text.shiki).toBe("部隊なし")
		expect(text.taiki).toBe(false)
		local bobi = ButaiJotai.joninShosaiOf({
			name = "試験の上忍3",
			jotai = "Bobi",
			riyu = nil,
			ikisaki = "門前",
			health = 600,
		})
		expect(bobi.jotai).toBe("防備（門前）")
		expect(bobi.shiki).toBe("部隊なし")
		local keiro = ButaiJotai.joninShosaiOf({
			name = "試験の上忍3",
			jotai = "Taiki",
			riyu = "KeiroNashi",
			ikisaki = nil,
			health = 300,
		})
		expect(keiro.jotai).toBe("待機（帰り道なし）")
		expect(keiro.taiki).toBe(true)
		local kiken = ButaiJotai.joninShosaiOf({
			name = "試験の上忍3",
			jotai = "Taiki",
			riyu = "Kiken",
			ikisaki = nil,
			health = 300,
		})
		expect(kiken.jotai).toBe("待機（行き先が危険）")
		local chohatsu = ButaiJotai.joninShosaiOf({
			name = "試験の上忍3",
			jotai = "Chohatsu",
			riyu = "Chohatsu",
			ikisaki = nil,
			health = 300,
		})
		expect(chohatsu.jotai).toBe("挑発に乗った")
		expect(chohatsu.taiki).toBe(false)
		-- サーバーが何も書いていなければ待機だけ（部隊を失ったことは3行目の「部隊なし」で書き、2行目で繰り返さない）
		local nothing = ButaiJotai.joninShosaiOf({
			name = "試験の上忍3",
			jotai = nil,
			riyu = nil,
			ikisaki = nil,
			health = 300,
		})
		expect(nothing.jotai).toBe("待機")
		expect(nothing.heisu).toBe("兵力 0")
		expect(nothing.shiki).toBe("部隊なし")
	end
)

local BattleStatus = require("./BattleStatus")
local HudKankaku = require("./HudKankaku")

-- 詳細の行の幅（MinimapController の SHOSAI_WIDTH 200 から、左右の余白 HudKankaku.SemaiWakuYoko を引いた幅）と
-- 札の幅（FUDA_WIDTH 64 から余裕 4）
local SHOSAI_ROW_WIDTH = 200 - HudKankaku.SemaiWakuYoko * 2
local FUDA_TEXT_WIDTH = 60
local SHOSAI_TEXT_SIZE = 14

test(
	"帳簿の戦闘では、兵力の行に軍団の残兵力の数1つを出し、部隊の兵数と予備兵の数を分けて書かない",
	function()
		-- 残兵力は同じ軍団のすべての部隊と予備兵の合計（GundanService の GundanZanheiryoku）。部隊の兵数 + 予備兵（90）で作らない
		local text =
			ButaiJotai.shosaiOf(input({ heisu = 30, gundan = { yobihei = 60, zanheiryoku = 115, jotai = "Kenzai" } }))
		expect(text.heisu).toBe("兵力 115")
		for _, line in { text.name, text.jotai or "", text.heisu, text.shiki } do
			if string.find(line, "予備", 1, true) then
				error(`予備兵を「{line}」と書いた`)
			end
		end
		-- 残兵力がまだ届いていなければ、部隊の兵数だけ（予備兵を足さない）
		expect(ButaiJotai.shosaiOf(input({ heisu = 30, gundan = { yobihei = 60, jotai = "Kenzai" } })).heisu).toBe(
			"兵力 30"
		)
		-- 健在の軍団は札を出さない
		expect(text.fuda).toBe(nil)
		expect(text.fudaKind).toBe(nil)
	end
)

test(
	"交戦中も兵力の行は軍団の残兵力1つで、兵数の変化と相手の兵数を足さない",
	function()
		local text = ButaiJotai.shosaiOf(input({
			jotai = "Kosen",
			aite = "敵の部隊",
			heisu = 22,
			gundan = { yobihei = 60, zanheiryoku = 82, jotai = "Kenzai" },
		}))
		expect(text.heisu).toBe("兵力 82")
		-- 帳簿の無い戦いでは部隊の兵数
		local plain = ButaiJotai.shosaiOf(input({ jotai = "Kosen", aite = "敵の部隊", heisu = 22 }))
		expect(plain.heisu).toBe("兵力 22")
		for _, line in { text.heisu, plain.heisu } do
			if string.find(line, "→", 1, true) or string.find(line, "敵兵", 1, true) then
				error(`兵力の行に「{line}」と書いた`)
			end
		end
	end
)

-- 上忍が率いる部隊の様子（上忍の体力 600/600）。軍団の様子は、サーバーが書き終えたとおり率いる部隊をこの部隊（Mikata1）にし、
-- 再編中・再編中断の部隊の理由を軍団の状態に合わせる（届き終えて食い違わない値。食い違う値は input で直接書く）
local function hikiiru(over: { [string]: any }): ButaiJotai.ShosaiInput
	local merged: { [string]: any } = { joninHealth = 600 }
	for key, value in over do
		merged[key] = value
	end
	local gundan = merged.gundan
	if gundan then
		local filled = table.clone(gundan)
		filled.butai = filled.butai or "Mikata1"
		merged.gundan = filled
		if merged.riyu == nil and (gundan.jotai == "Saihen" or gundan.jotai == "SaihenChudan") then
			merged.riyu = gundan.jotai
		end
	end
	return input(merged)
end

test(
	"健在でない軍団の状態は名前の行の札に出し、苦戦と交戦終了の札を先に出す。2行目がもう同じ状態を書いていれば札を出さない",
	function()
		local saihen = ButaiJotai.shosaiOf(hikiiru({ junban = true, gundan = { yobihei = 40, jotai = "Saihen" } }))
		expect(saihen.jotai).toBe("交戦の順番待ち")
		expect(saihen.fuda).toBe("再編中")
		expect(saihen.fudaKind).toBe("Gundan")
		-- 再編先で立て直している部隊は2行目が「再編中（門前）」なので、名前の行に同じ「再編中」を出さない（#182 の PM判断 10/21 06:57）
		local dougi = ButaiJotai.shosaiOf(hikiiru({ gundan = { yobihei = 40, jotai = "Saihen", saki = "門前" } }))
		expect(dougi.jotai).toBe("再編中（門前）")
		expect(dougi.fuda).toBe(nil)
		expect(dougi.fudaKind).toBe(nil)
		local kusen = ButaiJotai.shosaiOf(hikiiru({ kusen = true, gundan = { yobihei = 40, jotai = "Saihen" } }))
		expect(kusen.fuda).toBe(ButaiJotai.kusenText())
		expect(kusen.fudaKind).toBe("Kusen")
		local owari = ButaiJotai.shosaiOf(input({ owari = true, gundan = { yobihei = 40, jotai = "Saikimachi" } }))
		expect(owari.fudaKind).toBe("Owari")
		-- 知らないコードは札を出さない
		expect(ButaiJotai.shosaiOf(hikiiru({ gundan = { yobihei = 1, jotai = "Nazo" } })).fuda).toBe(nil)
	end
)

test(
	"上忍の率いない部隊（撃破の後に残った部隊・伏兵部隊）には、上忍の状態（退避中・退場）の札だけを出す",
	function()
		for _, jotai in { "Kikan", "KikanFuno", "Saihen", "Bobi", "SaihenChudan" } do
			expect(ButaiJotai.shosaiOf(input({ gundan = { yobihei = 40, jotai = jotai } })).fuda).toBe(nil)
			-- 上忍が率いる部隊には出す（2行目が同じ状態を書かない交戦中で確かめる）
			expect(ButaiJotai.shosaiOf(hikiiru({
				jotai = "Kosen",
				aite = "敵の部隊",
				gundan = { yobihei = 40, jotai = jotai },
			})).fuda).toBe(ButaiJotai.GUNDAN_JOTAI[jotai])
		end
		-- 交戦中など2行目が上忍の再起待ちを書かない間は、札で上忍の不在を示す
		expect(ButaiJotai.shosaiOf(input({
			jotai = "Kosen",
			aite = "敵の部隊",
			gundan = { yobihei = 40, jotai = "Saikimachi" },
		})).fuda).toBe("退避中")
		expect(ButaiJotai.shosaiOf(input({ fukuhei = true, gundan = { yobihei = 40, jotai = "Saikimachi" } })).fuda).toBe(
			"退避中"
		)
		expect(ButaiJotai.shosaiOf(input({ fukuhei = true, gundan = { yobihei = 0, jotai = "Taijo" } })).fuda).toBe(
			"退場"
		)
	end
)

test(
	"上忍の撃破の後に残った部隊の2行目は、上忍の軍団の実際の状態で「再出撃待ち」か「再出撃不可」と書き、札を重ねない（#181 の PM判断 10/21 20:14）",
	function()
		-- 進軍・待機・選び直し中の部隊は、上忍の再起待ちを2行目に書く
		for _, over in
			{
				{ jotai = "Taiki" },
				{ jotai = "Taiki", riyu = "Erabinaoshi" },
				{ jotai = "Shingun", riyu = "Koryaku", mokuhyo = "門前", ikisaki = "門前" },
			} :: { { [string]: any } }
		do
			local merged = table.clone(over)
			merged.gundan = { yobihei = 40, zanheiryoku = 70, jotai = "Saikimachi" }
			local text = ButaiJotai.shosaiOf(input(merged))
			expect(text.jotai).toBe("再出撃待ち")
			expect(text.fuda).toBe(nil)
			expect(text.heisu).toBe("兵力 70")
		end
		-- 再起先が無くて待つ間は理由を添える
		local kiken = ButaiJotai.shosaiOf(input({ gundan = { yobihei = 40, jotai = "Saikimachi", riyu = "Kiken" } }))
		expect(kiken.jotai).toBe("再出撃待ち（行き先が危険）")
		expect(kiken.fuda).toBe(nil)
		-- 予備兵が無ければ戻れないので「再出撃不可」と書く（必ず戻るように見せない）。予備兵の数と「予備兵なし」は書かず、
		-- 兵力の行は残兵力（残った部隊の兵数）だけ（#119 の PM判断 10/22 15:54）
		local fuka = ButaiJotai.shosaiOf(
			input({ gundan = { yobihei = 0, zanheiryoku = 30, jotai = "Saikimachi", riyu = "NoYobihei" } })
		)
		expect(fuka.jotai).toBe("再出撃不可")
		expect(fuka.fuda).toBe(nil)
		expect(fuka.heisu).toBe("兵力 30")
		-- 交戦・交戦の順番待ち・潜伏・判断の停止中は今までどおり先に出す
		local kosen = ButaiJotai.shosaiOf(input({
			jotai = "Kosen",
			aite = "上忍1",
			gundan = { yobihei = 40, jotai = "Saikimachi" },
		}))
		expect(kosen.jotai).toBe("交戦 vs 上忍1")
		expect(ButaiJotai.shosaiOf(input({ junban = true, gundan = { yobihei = 40, jotai = "Saikimachi" } })).jotai).toBe(
			"交戦の順番待ち"
		)
		expect(ButaiJotai.shosaiOf(input({ fukuhei = true, gundan = { yobihei = 40, jotai = "Saikimachi" } })).jotai).toBe(
			"潜伏中"
		)
		expect(ButaiJotai.shosaiOf(input({ riyu = "Teishi", gundan = { yobihei = 40, jotai = "Saikimachi" } })).jotai).toBe(
			"停止中"
		)
		-- 上忍が戦場にいる軍団（健在・帰還・再編など）と帳簿の無い戦いでは書かない
		for _, jotai in { "Kenzai", "Kikan", "Saihen", "Bobi" } do
			expect(ButaiJotai.shosaiOf(input({ gundan = { yobihei = 40, jotai = jotai } })).jotai).toBe("待機")
		end
		expect(ButaiJotai.shosaiOf(input({})).jotai).toBe("待機")
		-- どの文も詳細の幅に入る
		for _, text in
			{
				ButaiJotai.saishutsugekiMachiText(),
				ButaiJotai.saishutsugekiFukaText(),
				kiken.jotai :: string,
				`{ButaiJotai.saishutsugekiMachiText()}（{ButaiJotai.GUNDAN_RIYU.NoCandidate}）`,
			}
		do
			if BattleStatus.textWidth(text, SHOSAI_TEXT_SIZE) > SHOSAI_ROW_WIDTH then
				error(`「{text}」が詳細の幅に入らない`)
			end
		end
	end
)

test(
	"上忍が率いて再編している部隊の2行目は、差し替えの語でなく「再編中（再編先）」。動いていれば「再編 → 再編先」",
	function()
		local taiki = ButaiJotai.shosaiOf(hikiiru({
			riyu = "Saihen",
			mokuhyo = "門前",
			gundan = { yobihei = 50, jotai = "Saihen", saki = "門前" },
		}))
		expect(taiki.jotai).toBe("再編中（門前）")
		-- 2行目が再編中と書くので、名前の行に同じ札を出さない
		expect(taiki.fuda).toBe(nil)
		local shingun = ButaiJotai.shosaiOf(hikiiru({
			jotai = "Shingun",
			riyu = "Saihen",
			ikisaki = "門前",
			gundan = { yobihei = 50, jotai = "Saihen", saki = "門前" },
		}))
		expect(shingun.jotai).toBe("再編 → 門前")
		expect(shingun.fuda).toBe(nil)
		-- 交戦と交戦の順番待ちは先に出す（2行目が再編を書かないので札は出す）
		local kosen = ButaiJotai.shosaiOf(hikiiru({
			jotai = "Kosen",
			aite = "敵の部隊",
			gundan = { yobihei = 50, jotai = "Saihen", saki = "門前" },
		}))
		expect(kosen.jotai).toBe("交戦 vs 敵の部隊")
		expect(kosen.fuda).toBe("再編中")
		local junban = ButaiJotai.shosaiOf(
			hikiiru({ junban = true, gundan = { yobihei = 50, jotai = "Saihen", saki = "門前" } })
		)
		expect(junban.jotai).toBe("交戦の順番待ち")
		expect(junban.fuda).toBe("再編中")
		-- 帳簿の様子が無いとき（帳簿の無い戦い・まだ届いていない）は、再編の理由のコードだけで再編中と書かない
		-- （差し替えとも書かない。#181 の 10/21 の PM判断）
		expect(ButaiJotai.shosaiOf(input({ riyu = "Saihen" })).jotai).toBe("待機")
		expect(
			ButaiJotai.shosaiOf(input({ jotai = "Shingun", riyu = "Saihen", ikisaki = "門前", mokuhyo = "門前" })).jotai
		).toBe("進軍 → 門前")
	end
)

test(
	"再編中断の2行目は「中断の理由 → 選び直した先」、向かえる先が無ければ「中断の理由・待つ理由」、選ぶ前は「選び直し中」",
	function()
		local moving = ButaiJotai.shosaiOf(hikiiru({
			jotai = "Shingun",
			riyu = "SaihenChudan",
			ikisaki = "門前",
			mokuhyo = "竹林",
			gundan = { yobihei = 40, zanheiryoku = 70, jotai = "SaihenChudan", chudan = "Soshitsu", saki = "竹林" },
		}))
		expect(moving.fuda).toBe("再編中断")
		expect(moving.jotai).toBe("拠点喪失 → 竹林")
		expect(moving.heisu).toBe("兵力 70")
		local waiting = ButaiJotai.shosaiOf(hikiiru({
			riyu = "SaihenChudan",
			gundan = { yobihei = 40, jotai = "SaihenChudan", chudan = "Koritsu", riyu = "NoRoute" },
		}))
		expect(waiting.jotai).toBe("孤立・帰り道なし")
		local deciding = ButaiJotai.shosaiOf(
			hikiiru({ riyu = "SaihenChudan", gundan = { yobihei = 40, jotai = "SaihenChudan", chudan = "Kiken" } })
		)
		expect(deciding.jotai).toBe("危険・選び直し中")
		-- 道が切れて、ほかにも向かえる先が無ければ、同じ理由を2つ並べない
		local keiro = ButaiJotai.shosaiOf(hikiiru({
			gundan = { yobihei = 40, jotai = "SaihenChudan", chudan = "NoRoute", riyu = "NoRoute" },
		}))
		expect(keiro.jotai).toBe("経路なし")
		-- 部隊を失った上忍も同じ書き方（防備や待機と書かない）
		local jonin = ButaiJotai.joninShosaiOf({
			name = "試験の上忍3",
			jotai = "Gouryu",
			ikisaki = "伊賀の本陣",
			health = 600,
			gundan = { yobihei = 55, jotai = "SaihenChudan", chudan = "Soshitsu", saki = "伊賀の本陣" },
		})
		expect(jonin.fuda).toBe("再編中断")
		expect(jonin.jotai).toBe("拠点喪失 → 伊賀の本陣")
		expect(jonin.taiki).toBe(false)
		local stay = ButaiJotai.joninShosaiOf({
			name = "試験の上忍3",
			jotai = "Taiki",
			riyu = "KeiroNashi",
			health = 600,
			gundan = { yobihei = 55, jotai = "SaihenChudan", chudan = "Koritsu", riyu = "NoRoute" },
		})
		expect(stay.jotai).toBe("孤立・帰り道なし")
		expect(stay.taiki).toBe(true)
		-- 再編先に着いて立て直している上忍は、防備でなく再編中
		local saihen = ButaiJotai.joninShosaiOf({
			name = "試験の上忍3",
			jotai = "Bobi",
			ikisaki = "門前",
			health = 600,
			gundan = { yobihei = 55, jotai = "Saihen", saki = "門前" },
		})
		expect(saihen.jotai).toBe("再編中（門前）")
		expect(saihen.fuda).toBe(nil)
		-- 挑発と判断の停止は先に出す
		local chohatsu = ButaiJotai.joninShosaiOf({
			name = "試験の上忍3",
			jotai = "Chohatsu",
			riyu = "Chohatsu",
			health = 600,
			gundan = { yobihei = 55, jotai = "SaihenChudan", chudan = "Kiken" },
		})
		expect(chohatsu.jotai).toBe("挑発に乗った")
		local teishi = ButaiJotai.joninShosaiOf({
			name = "試験の上忍3",
			jotai = "Taiki",
			riyu = "Teishi",
			health = 600,
			gundan = { yobihei = 55, jotai = "SaihenChudan", chudan = "Kiken" },
		})
		expect(teishi.jotai).toBe("停止中")
		expect(teishi.fuda).toBe("再編中断")
	end
)

test(
	"再起待ちで予備兵が無くても、兵力の行は残兵力の数だけで「予備兵なし」を書かず、2行目の「再出撃不可」で示す。"
		.. "体力が減っただけの上忍を回復待ちと書かない",
	function()
		local nashi = ButaiJotai.shosaiOf(
			input({ gundan = { yobihei = 0, zanheiryoku = 30, jotai = "Saikimachi", riyu = "NoYobihei" } })
		)
		expect(nashi.jotai).toBe("再出撃不可")
		expect(nashi.fuda).toBe(nil)
		expect(nashi.heisu).toBe("兵力 30")
		local kosen = ButaiJotai.shosaiOf(input({
			jotai = "Kosen",
			aite = "敵の部隊",
			heisu = 22,
			gundan = { yobihei = 0, zanheiryoku = 22, jotai = "Saikimachi", riyu = "NoYobihei" },
		}))
		expect(kosen.heisu).toBe("兵力 22")
		-- 交戦中は2行目が交戦なので、上忍の不在は札の「退避中」で示す
		expect(kosen.fuda).toBe("退避中")
		-- 予備兵があっても数は書かない
		expect(ButaiJotai.shosaiOf(input({ gundan = { yobihei = 20, zanheiryoku = 50, jotai = "Saikimachi" } })).heisu).toBe(
			"兵力 50"
		)
		local low = ButaiJotai.shosaiOf(
			input({ joninHealth = 100, gundan = { yobihei = 40, zanheiryoku = 70, jotai = "Kenzai" } })
		)
		local lone = ButaiJotai.joninShosaiOf({
			name = "試験の上忍3",
			jotai = "Bobi",
			ikisaki = "門前",
			health = 100,
			gundan = { yobihei = 0, zanheiryoku = 0, jotai = "Bobi", saki = "門前" },
		})
		for _, text in { nashi, kosen, low, lone } do
			for _, line in { text.fuda or "", text.jotai or "", text.heisu, text.shiki } do
				for _, word in { "回復", "予備", "上忍 ", "低下" } do
					if string.find(line, word, 1, true) then
						error(`「{line}」と書いた`)
					end
				end
			end
		end
		expect(lone.shiki).toBe("部隊なし")
		expect(lone.heisu).toBe("兵力 0")
		expect(lone.jotai).toBe("防備（門前）")
		-- 率いる兵も予備兵も無く突撃する上忍（#181 の PM判断 2026-10-22 18:42）は、札が突撃で、2行目は動きの理由と目指す拠点
		local totsugeki = ButaiJotai.joninShosaiOf({
			name = "上忍1",
			jotai = "Koryaku",
			riyu = "Koryaku",
			ikisaki = "川辺",
			health = 300,
			gundan = { yobihei = 0, zanheiryoku = 0, jotai = "Totsugeki" },
		})
		expect(totsugeki.fuda).toBe("突撃")
		expect(totsugeki.jotai).toBe("攻略 → 川辺")
		expect(totsugeki.heisu).toBe("兵力 0")
		expect(totsugeki.shiki).toBe("部隊なし")
		-- 率いる部隊を失ったが予備兵か合流中の増援がある上忍（増援。#181 の PM判断 2026-10-23 00:38）は、補充へ帰らずに今の方針で
		-- 戦い続け、数秒で増援が合流するので札を出さない。2行目は動きの理由と目指す拠点、3行目は兵力と「部隊なし」
		local zoen = ButaiJotai.joninShosaiOf({
			name = "上忍2",
			jotai = "Koryaku",
			riyu = "Koryaku",
			ikisaki = "川辺",
			health = 300,
			gundan = { yobihei = 55, zanheiryoku = 60, jotai = "Zoen" },
		})
		expect(zoen.fuda).toBe(nil)
		expect(zoen.jotai).toBe("攻略 → 川辺")
		expect(zoen.heisu).toBe("兵力 60")
		expect(zoen.shiki).toBe("部隊なし")
		-- 増援を待つ防衛の上忍の迎え撃ち（#181）は、部隊の迎え撃ちと同じく「迎撃 → {相手}」、救援の上忍は「救援 → {拠点}」
		-- （前は動きのコードが Taiki になり「待機」と出た）
		local geigeki = ButaiJotai.joninShosaiOf({
			name = "上忍2",
			jotai = "Geigeki",
			riyu = "Geigeki",
			ikisaki = "上忍3",
			health = 300,
			gundan = { yobihei = 25, zanheiryoku = 30, jotai = "Zoen" },
		})
		expect(geigeki.fuda).toBe(nil)
		expect(geigeki.jotai).toBe("迎撃 → 上忍3")
		expect(geigeki.jotai).toBe("迎撃 → 上忍3")
		expect(geigeki.taiki).toBe(false)
		local kyuen = ButaiJotai.joninShosaiOf({
			name = "上忍2",
			jotai = "Kyuen",
			riyu = "Kyuen",
			ikisaki = "川上",
			health = 300,
			gundan = { yobihei = 25, zanheiryoku = 30, jotai = "Zoen" },
		})
		expect(kyuen.jotai).toBe("救援 → 川上")
		expect(kyuen.taiki).toBe(false)
		-- 予備兵はあるが帰る道が無く、帰り道を開く拠点を攻める上忍は、札が帰還不能で、2行目は突破
		local toppa = ButaiJotai.joninShosaiOf({
			name = "上忍3",
			jotai = "Toppa",
			riyu = "Toppa",
			ikisaki = "門前",
			health = 300,
			gundan = { yobihei = 60, zanheiryoku = 60, jotai = "KikanFuno", riyu = "NoRoute" },
		})
		expect(toppa.fuda).toBe("帰還不能")
		expect(toppa.jotai).toBe("突破 → 門前")
		-- 再編先へ帰る途中で再編先を失い（再編中断）、単騎で帰り道を開く拠点へ向かう上忍も、2行目は軍団の中断の理由より
		-- 今の単騎の動きを先に書き、再編中断は名前の行の札で示す（10/22 の Studio で「再編中断 / 拠点喪失・帰り道なし」が
		-- 出て、向かう先が読めなかった）
		local chudan = ButaiJotai.joninShosaiOf({
			name = "上忍3",
			jotai = "Toppa",
			riyu = "Toppa",
			ikisaki = "門前",
			health = 300,
			gundan = { yobihei = 60, zanheiryoku = 60, jotai = "SaihenChudan", chudan = "Soshitsu", riyu = "NoRoute" },
		})
		expect(chudan.fuda).toBe("再編中断")
		expect(chudan.jotai).toBe("突破 → 門前")
		expect(chudan.taiki).toBe(false)
		-- 単騎の判断が待つ（通れる道が無い）間は、今までどおり軍団の中断の理由と待つ理由を書く
		local machi = ButaiJotai.joninShosaiOf({
			name = "上忍3",
			jotai = "Taiki",
			riyu = "KeiroNashi",
			health = 300,
			gundan = { yobihei = 60, zanheiryoku = 60, jotai = "SaihenChudan", chudan = "Soshitsu", riyu = "NoRoute" },
		})
		expect(machi.jotai).toBe(`{ButaiJotai.CHUDAN.Soshitsu}・{ButaiJotai.GUNDAN_RIYU.NoRoute}`)
		expect(machi.taiki).toBe(true)
	end
)

test("帳簿の無い戦いでは、兵力の行に部隊の兵数を出し、札は今までどおり", function()
	local text = ButaiJotai.shosaiOf(input({ heisu = 30 }))
	expect(text.heisu).toBe("兵力 30")
	expect(text.fuda).toBe(nil)
	expect(text.fudaKind).toBe(nil)
	local kusen = ButaiJotai.shosaiOf(input({ kusen = true }))
	expect(kusen.fudaKind).toBe("Kusen")
end)

test(
	"部隊を失った上忍の詳細も、帳簿の戦闘では軍団の残兵力と軍団の状態を出す",
	function()
		-- 上忍の軍団に別の部隊（伏兵部隊など）が残っていれば、その兵数も残兵力に入る（予備兵 60 + 別の部隊 12）
		local text = ButaiJotai.joninShosaiOf({
			name = "試験の上忍3",
			jotai = "Gouryu",
			ikisaki = "門前",
			health = 540,
			gundan = { yobihei = 60, zanheiryoku = 72, jotai = "Kikan" },
		})
		expect(text.heisu).toBe("兵力 72")
		expect(text.shiki).toBe("部隊なし")
		expect(text.fuda).toBe("帰還")
		expect(text.fudaKind).toBe("Gundan")
		local plain = ButaiJotai.joninShosaiOf({ name = "試験の上忍3", health = 540 })
		expect(plain.heisu).toBe("兵力 0")
		expect(plain.shiki).toBe("部隊なし")
		expect(plain.fuda).toBe(nil)
	end
)

test("軍団の状態の札は、健在以外の状態の文で、札の幅に入る", function()
	expect(ButaiJotai.GUNDAN_JOTAI.Kikan).toBe("帰還")
	expect(ButaiJotai.GUNDAN_JOTAI.KikanFuno).toBe("帰還不能")
	expect(ButaiJotai.GUNDAN_JOTAI.Saihen).toBe("再編中")
	expect(ButaiJotai.GUNDAN_JOTAI.Bobi).toBe("防備")
	expect(ButaiJotai.GUNDAN_JOTAI.Totsugeki).toBe("突撃")
	expect(ButaiJotai.GUNDAN_JOTAI.SaihenChudan).toBe("再編中断")
	expect(ButaiJotai.GUNDAN_JOTAI.Saikimachi).toBe("退避中")
	expect(ButaiJotai.GUNDAN_JOTAI.Taijo).toBe("退場")
	expect(ButaiJotai.GUNDAN_JOTAI.Kenzai).toBe(nil)
	-- 増援（#181 の PM判断 2026-10-23 00:38）も札を出さない
	expect(ButaiJotai.GUNDAN_JOTAI.Zoen).toBe(nil)
	for _, text in ButaiJotai.GUNDAN_JOTAI do
		if BattleStatus.textWidth(text, SHOSAI_TEXT_SIZE) > FUDA_TEXT_WIDTH then
			error(`札「{text}」が札の幅に入らない`)
		end
	end
end)

test(
	"兵力の行は、4桁の残兵力でも士気と「部隊なし」と並べて、見積もりの幅で3行目に入る",
	function()
		local ShosaiWaku = require("./ShosaiWaku")
		local function measure(text: string, size: number): number
			return BattleStatus.textWidth(text, size)
		end
		for _, shosai in
			{
				ButaiJotai.shosaiOf(
					input({ heisu = 60, shiki = 100, gundan = { yobihei = 9939, zanheiryoku = 9999 } })
				),
				ButaiJotai.shosaiOf(input({
					jotai = "Kosen",
					heisu = 59,
					shiki = 100,
					aite = "敵",
					gundan = { yobihei = 9940, zanheiryoku = 9999, jotai = "Kenzai" },
				})),
				ButaiJotai.joninShosaiOf({
					name = "上忍",
					health = 1,
					gundan = { yobihei = 9999, zanheiryoku = 9999, jotai = "Bobi" },
				}),
			}
		do
			expect(shosai.heisu).toBe("兵力 9999")
			local kumi = ShosaiWaku.kumiOf(shosai, measure)
			if not kumi.heiryoku.fits or not kumi.shiki.fits then
				error(`「{shosai.heisu}」と「{shosai.shiki}」が3行目に入らない`)
			end
			if kumi.heiryoku.x + kumi.heiryoku.width > kumi.shiki.x then
				error(`「{shosai.heisu}」と「{shosai.shiki}」の欄が重なる`)
			end
		end
	end
)

test(
	"交戦の相手と迎え撃つ相手を書く2行目は、どのキャラクターが率いる敵軍の部隊の名前でも、左右の余白を広げた詳細の幅に入る",
	function()
		local Characters = require("./Characters")
		for _, character in Characters.definitions do
			-- 見ている部隊は味方軍なので、交戦と迎え撃ちの相手は敵軍の部隊。名前は ButaiService と同じ規則（#119）
			local aite = ButaiJotai.nameOf("Teki1", Characters.senjoNameOf(character.id, "Tekigun", false), false, nil)
			for _, text in
				{
					ButaiJotai.shosaiOf(input({ jotai = "Kosen", aite = aite, heisu = 22 })).jotai,
					ButaiJotai.shosaiOf(input({ jotai = "Shingun", ikisaki = aite, geigeki = true })).jotai,
				}
			do
				local line = text or ""
				expect(string.find(line, aite, 1, true) ~= nil).toBe(true)
				if BattleStatus.textWidth(line, SHOSAI_TEXT_SIZE) > SHOSAI_ROW_WIDTH then
					error(`「{line}」が詳細の幅に入らない`)
				end
			end
		end
	end
)

test(
	"詳細の1行目（◆ と部隊名か部隊を失った上忍の名前）は、どのステージの味方軍の上忍でも、札を並べた幅に入る",
	function()
		local Characters = require("./Characters")
		local Haichi = require("./Haichi")
		-- 札を出す間の1行目の幅。札の幅（MinimapController の FUDA_WIDTH 64）と札との間 4 を除く（writeShosai）
		local nameRowWidth = SHOSAI_ROW_WIDTH - (64 + 4)
		local function check(text: string, width: number)
			local estimate = BattleStatus.textWidth(text, SHOSAI_TEXT_SIZE)
			if estimate > width then
				error(`「{text}」（{estimate} ピクセル）が1行目の幅 {width} に入らない`)
			end
		end
		local count = 0
		for _, haichi in Haichi.definitions do
			for _, butai in haichi.butai do
				local jonin = butai.jonin
				-- 見ている対象は味方軍の部隊と、部隊を失った味方軍の上忍だけ
				if jonin and butai.gun == "Mikatagun" then
					count += 1
					local joninName = Characters.senjoNameOf(jonin, butai.gun, false)
					local kusen = ButaiJotai.shosaiOf(input({
						name = ButaiJotai.nameOf(butai.id, joninName, false, nil),
						jotai = "Kosen",
						aite = "上忍1",
						heisu = 10,
						kusen = true,
					}))
					expect(kusen.fuda).toBe(ButaiJotai.kusenText())
					local lone = ButaiJotai.joninShosaiOf({
						name = joninName,
						health = 100,
						gundan = { yobihei = 0, jotai = "Kikan" },
					})
					expect(lone.fuda).toBe(ButaiJotai.GUNDAN_JOTAI.Kikan)
					check(kusen.name, nameRowWidth)
					check(lone.name, nameRowWidth)
				end
			end
		end
		expect(count > 0).toBe(true)
		-- 正式な名前の上忍（人選の確定で足す）も、札の無い1行目には入る。札を並べて名前の終わりが切れても、
		-- 頭の印と首領の表記は切れない（1行目は終わりから省く）
		for id in Characters.definitions do
			local joninName = Characters.senjoNameOf(id, "Mikatagun", false)
			check(
				ButaiJotai.shosaiOf(input({ name = ButaiJotai.nameOf("Mikata1", joninName, false, nil) })).name,
				SHOSAI_ROW_WIDTH
			)
			check(ButaiJotai.joninShosaiOf({ name = joninName, health = 1 }).name, SHOSAI_ROW_WIDTH)
		end
		check(`{ButaiJotai.CHUMOKU_MARK} {Characters.SHURYO_HYOKI.Mikatagun}`, nameRowWidth)
	end
)

test(
	"再編中・再編中断の2行目は、伊賀1・軍団の帳簿のどの拠点の名前でも詳細の幅に入る",
	function()
		local Haichi = require("./Haichi")
		local Gundan = require("./Gundan")
		local haichi = Haichi.get("Iga1Gundan") :: Haichi.Haichi
		local texts: { string } = {}
		for _, kyoten in haichi.kyoten do
			local name = kyoten.name or kyoten.id
			for _, idou in { "Taiki", "Shingun" } do
				table.insert(
					texts,
					ButaiJotai.shosaiOf(
						hikiiru({ jotai = idou, gundan = { yobihei = 1, jotai = "Saihen", saki = name } })
					).jotai
				)
			end
			for _, chudan in Gundan.chudanReasonList do
				table.insert(
					texts,
					ButaiJotai.shosaiOf(hikiiru({
						jotai = "Shingun",
						gundan = { yobihei = 1, jotai = "SaihenChudan", chudan = chudan, saki = name },
					})).jotai
				)
			end
		end
		for _, chudan in Gundan.chudanReasonList do
			for riyu in ButaiJotai.GUNDAN_RIYU do
				table.insert(
					texts,
					ButaiJotai.shosaiOf(
						hikiiru({ gundan = { yobihei = 1, jotai = "SaihenChudan", chudan = chudan, riyu = riyu } })
					).jotai
				)
			end
			table.insert(
				texts,
				ButaiJotai.shosaiOf(hikiiru({ gundan = { yobihei = 1, jotai = "SaihenChudan", chudan = chudan } })).jotai
			)
		end
		for _, text in texts do
			if BattleStatus.textWidth(text, SHOSAI_TEXT_SIZE) > SHOSAI_ROW_WIDTH then
				error(`「{text}」が詳細の幅に入らない`)
			end
		end
		-- 再編中断の理由はどれも文がある
		for _, chudan in Gundan.chudanReasonList do
			expect(ButaiJotai.CHUDAN[chudan] ~= nil).toBe(true)
		end
	end
)

test(
	"制圧の後の再接続（#181 の比べる設定）で動く再編中断の部隊は、軍団の札を出さず、#102 の理由（再接続・帰還・戦力不足）で"
		.. "2行目を書き、兵力の行に軍団の残兵力を残す",
	function()
		local chudan = { yobihei = 50, zanheiryoku = 80, jotai = "SaihenChudan", chudan = "Koritsu", riyu = "NoRoute" }
		local mukau = ButaiJotai.shosaiOf(hikiiru({
			jotai = "Shingun",
			ikisaki = "門前",
			riyu = "Saisetsuzoku",
			mokuhyo = "門前",
			gundan = chudan,
		}))
		expect(mukau.fuda).toBe(nil)
		expect(mukau.jotai).toBe("再接続 → 門前")
		expect(mukau.heisu).toBe("兵力 80")
		local sagaru = ButaiJotai.shosaiOf(hikiiru({
			jotai = "Shingun",
			ikisaki = "川辺",
			riyu = "Kikan",
			mokuhyo = "川辺",
			gundan = chudan,
		}))
		expect(sagaru.jotai).toBe("帰還 → 川辺")
		local matsu = ButaiJotai.shosaiOf(hikiiru({ riyu = "Senryoku", mokuhyo = "川辺", gundan = chudan }))
		expect(matsu.fuda).toBe(nil)
		expect(matsu.jotai).toBe("待機（戦力不足）")
	end
)

-- 届く順の食い違い（#181 の 10/21 の PM判断）

test(
	"再編を終えた後の古い理由と軍団の状態の食い違いでは、札と2行目に再編中を出さない。次の判断までは選び直し中",
	function()
		-- 軍団の健在が先に届いた（部隊の理由は再編のまま）
		local kenzai = ButaiJotai.shosaiOf(input({
			joninHealth = 600,
			riyu = "Saihen",
			mokuhyo = "門前",
			gundan = {
				yobihei = 0,
				jotai = "Kenzai",
				butai = "Mikata1",
			},
		}))
		expect(kenzai.fuda).toBe(nil)
		expect(kenzai.jotai).toBe("待機")
		-- 部隊の選び直しが先に届いた（軍団は再編中のまま）
		local erabinaoshi = ButaiJotai.shosaiOf(input({
			joninHealth = 600,
			riyu = "Erabinaoshi",
			gundan = { yobihei = 0, zanheiryoku = 30, jotai = "Saihen", saki = "門前", butai = "Mikata1" },
		}))
		expect(erabinaoshi.fuda).toBe(nil)
		expect(erabinaoshi.jotai).toBe("選び直し中")
		-- 食い違う間も、軍団の残兵力は兵力の行に残す
		expect(erabinaoshi.heisu).toBe("兵力 30")
		-- 両方届けば札なしの選び直し中。動いていれば今の進軍のまま（次の判断の理由を先回りして書かない）
		local done = hikiiru({ riyu = "Erabinaoshi", gundan = { yobihei = 0, jotai = "Kenzai" } })
		expect(ButaiJotai.shosaiOf(done).fuda).toBe(nil)
		expect(ButaiJotai.shosaiOf(done).jotai).toBe("選び直し中")
		expect(ButaiJotai.shosaiOf(input({ jotai = "Shingun", riyu = "Erabinaoshi", ikisaki = "竹林" })).jotai).toBe(
			"進軍 → 竹林"
		)
	end
)

test(
	"軍団が率いる部隊と、部隊・上忍のつながりが食い違う間は、軍団の状態を札にも2行目にも出さない",
	function()
		local saihen = { yobihei = 40, jotai = "Saihen", saki = "門前" }
		-- 軍団の率いる部隊が別の部隊（作り直した部隊の値がまだ届いていない）
		local other = ButaiJotai.shosaiOf(input({
			joninHealth = 600,
			riyu = "Saihen",
			gundan = { yobihei = 40, jotai = "Saihen", saki = "門前", butai = "Mikata1Saihen1" },
		}))
		expect(other.fuda).toBe(nil)
		expect(other.jotai).toBe("待機")
		-- 上忍が倒れた後も、軍団がこの部隊を率いたまま（撃破の値がまだ届いていない）
		local fallen = ButaiJotai.shosaiOf(input({
			jotai = "Shingun",
			ikisaki = "竹林",
			riyu = "SaihenChudan",
			gundan = { yobihei = 40, jotai = "SaihenChudan", chudan = "Kiken", saki = "竹林", butai = "Mikata1" },
		}))
		expect(fallen.fuda).toBe(nil)
		expect(fallen.jotai).toBe("進軍 → 竹林")
		-- 部隊を失った上忍の側が先に届いた（軍団は部隊を率いたまま）
		local stranded = ButaiJotai.joninShosaiOf({
			name = "試験の上忍3",
			jotai = "Taiki",
			health = 540,
			gundan = { yobihei = 40, zanheiryoku = 70, jotai = "Saihen", saki = "門前", butai = "Mikata1" },
		})
		expect(stranded.fuda).toBe(nil)
		expect(stranded.jotai).toBe("待機")
		expect(stranded.heisu).toBe("兵力 70")
		expect(stranded.shiki).toBe("部隊なし")
		-- 部隊を立て直す前の再編中（軍団も部隊を率いていない）は、そのまま再編中（2行目が再編中と書くので札は出さない）
		local before = ButaiJotai.joninShosaiOf({
			name = "試験の上忍3",
			jotai = "Bobi",
			ikisaki = "門前",
			health = 540,
			gundan = saihen,
		})
		expect(before.fuda).toBe(nil)
		expect(before.jotai).toBe("再編中（門前）")
		-- 体力の戻った上忍に、再起待ちの古い値を出さない
		local saiki = ButaiJotai.joninShosaiOf({
			name = "試験の上忍3",
			jotai = "Taiki",
			health = 270,
			gundan = { yobihei = 30, jotai = "Saikimachi" },
		})
		expect(saiki.fuda).toBe(nil)
		-- 上忍の Butai がまだ残っている間も、部隊なしの再編として読まない
		local led = ButaiJotai.joninShosaiOf({
			name = "試験の上忍3",
			butai = "Mikata1",
			jotai = nil,
			health = 540,
			gundan = saihen,
		})
		expect(led.fuda).toBe(nil)
		expect(led.jotai).toBe("待機")
	end
)

test(
	"判断を止めている間の再編中断は停止中、交戦の順番待ちは順番待ちを先に出し、札は再編中断のまま",
	function()
		local teishi = ButaiJotai.shosaiOf(
			hikiiru({ riyu = "Teishi", gundan = { yobihei = 40, jotai = "SaihenChudan", chudan = "Kiken" } })
		)
		expect(teishi.fuda).toBe("再編中断")
		expect(teishi.jotai).toBe("停止中")
		local junban = ButaiJotai.shosaiOf(hikiiru({
			junban = true,
			riyu = "Junban",
			gundan = { yobihei = 40, jotai = "Saihen", saki = "門前" },
		}))
		expect(junban.fuda).toBe("再編中")
		expect(junban.jotai).toBe("交戦の順番待ち")
		-- 再編中の部隊が停止中と書かれることは無い（再編は判断と別に進む）。届いた値が食い違えば札を出さない
		local mismatch = ButaiJotai.shosaiOf(input({
			joninHealth = 600,
			riyu = "Teishi",
			gundan = { yobihei = 40, jotai = "Saihen", saki = "門前", butai = "Mikata1" },
		}))
		expect(mismatch.fuda).toBe(nil)
		expect(mismatch.jotai).toBe("停止中")
	end
)

-- Configuration を表で持つ届き方の検査。サーバーが1つの出来事で1つの Configuration に書く Attribute のまとまりを
-- 1つの出来事にする。別々の出来事はどの順でも届きうるので、出来事のどの組み合わせが届いた途中でも詳細の文を確かめる
-- （1つの Instance の変更は書いた順に届くので、同じ Attribute を2回書く出来事は表の順に重ねる）
type Settei = { [string]: any }
type Dekigoto = {
	-- 書く先（部隊 B か上忍 J）と書く値（NONE は外す）。kesu は部隊の Configuration を消し、tsukuru は atai で作り直す
	saki: string,
	atai: Settei?,
	kesu: boolean?,
	tsukuru: boolean?,
}
type Kinshi = (shosai: ButaiJotai.Shosai) -> string?
type Kitai = { fuda: string?, jotai: string }
type Basho = {
	name: string,
	-- 前の Configuration（部隊が無ければ nil）
	butai: Settei?,
	jonin: Settei,
	dekigoto: { Dekigoto },
	-- 届いた途中（その詳細が読む Configuration に1つでも届いた）に出してはいけない文
	kinshi: { butai: { Kinshi }?, jonin: { Kinshi }? },
	-- 全部届いた後の文（確かめない詳細は nil）
	ato: { butai: Kitai?, jonin: Kitai? },
}

-- 外す値の印
local NONE = {}
local B_ID = "Mikata1"
local J_ID = "ShikenJonin3"
local NOW = 1000

local function apply(target: Settei, atai: Settei)
	for name, value in atai do
		target[name] = if value == NONE then nil else value
	end
end

-- 上忍3の部隊（軍団 Mikata1 の率いる部隊）の Configuration
local function butaiSettei(over: Settei): Settei
	local base: Settei = {
		DisplayName = "試験の上忍3",
		Gun = "Mikatagun",
		Jotai = "Taiki",
		Heisu = 30,
		Shiki = 50,
		Jonin = J_ID,
		Gundan = "Mikata1",
		GundanYobihei = 30,
		GundanZanheiryoku = 60,
	}
	apply(base, over)
	return base
end

-- 試験の上忍3の Configuration
local function joninSettei(over: Settei): Settei
	local base: Settei = {
		DisplayName = "試験の上忍3",
		Gun = "Mikatagun",
		Butai = B_ID,
		Health = 540,
		MaxHealth = 540,
		Gundan = "Mikata1",
		GundanYobihei = 30,
		GundanZanheiryoku = 60,
	}
	apply(base, over)
	return base
end

local function attributesOf(settei: Settei): ButaiJotai.Attributes
	return function(name: string): any
		return settei[name]
	end
end

-- MinimapController と同じく、部隊の詳細は部隊の Configuration と率いる上忍の Configuration から読む
local function butaiShosaiOf(butai: Settei?, jonin: Settei): ButaiJotai.Shosai?
	if not butai then
		return nil
	end
	local joninAttributes = if butai.Jonin == J_ID then attributesOf(jonin) else nil
	local found = ButaiJotai.shosaiInputOf(B_ID, attributesOf(butai), joninAttributes, nil, NOW)
	return if found then ButaiJotai.shosaiOf(found) else nil
end

-- ミニマップが見る対象にするのは、部隊を失って生き残った上忍だけ（Butai が無く、体力が残る）
local function joninShosaiOf(jonin: Settei): ButaiJotai.Shosai?
	if jonin.Butai ~= nil then
		return nil
	end
	local found = ButaiJotai.joninShosaiInputOf(J_ID, attributesOf(jonin))
	return if found then ButaiJotai.joninShosaiOf(found) else nil
end

-- 出来事の組み合わせ mask（1 から数えた出来事の番号のビット）が届いた後の Configuration と、部隊の詳細・上忍の詳細が
-- 読む Configuration に届いたか
local function todoita(basho: Basho, mask: number): (Settei?, Settei, boolean, boolean)
	local butai = if basho.butai then table.clone(basho.butai) else nil
	local jonin = table.clone(basho.jonin)
	local butaiFureta, joninFureta = false, false
	for index, dekigoto in basho.dekigoto do
		if bit32.band(mask, bit32.lshift(1, index - 1)) == 0 then
			continue
		end
		local atai = dekigoto.atai or {}
		if dekigoto.saki == "J" then
			apply(jonin, atai)
			joninFureta = true
			-- 部隊の詳細は、率いる上忍の体力も読む
			if atai.Health ~= nil or atai.MaxHealth ~= nil then
				butaiFureta = true
			end
		elseif dekigoto.kesu then
			butai = nil
			butaiFureta = true
		elseif dekigoto.tsukuru then
			butai = table.clone(atai)
			butaiFureta = true
		elseif butai then
			apply(butai, atai)
			butaiFureta = true
		end
	end
	return butai, jonin, butaiFureta, joninFureta
end

local function bangoOf(mask: number, count: number): string
	local list = {}
	for index = 1, count do
		if bit32.band(mask, bit32.lshift(1, index - 1)) ~= 0 then
			table.insert(list, tostring(index))
		end
	end
	return table.concat(list, "・")
end

local function textOf(shosai: ButaiJotai.Shosai): string
	return `[{shosai.fuda or "札なし"}] {shosai.jotai or "2行目なし"} / {shosai.heisu}`
end

-- 札と2行目に「再編」（再編中・再編・再編中断）を出さない
local function saihenNashi(shosai: ButaiJotai.Shosai): string?
	for _, line in { shosai.fuda or "", shosai.jotai or "" } do
		if string.find(line, "再編", 1, true) then
			return "再編の状態"
		end
	end
	return nil
end

-- 札に text を出さない
local function fudaNashi(text: string): Kinshi
	return function(shosai: ButaiJotai.Shosai): string?
		return if shosai.fuda == text then `札「{text}」` else nil
	end
end

-- 札と2行目に、古い拠点の名前などの text を出さない
local function mojiNashi(text: string): Kinshi
	return function(shosai: ButaiJotai.Shosai): string?
		for _, line in { shosai.fuda or "", shosai.jotai or "" } do
			if string.find(line, text, 1, true) then
				return `古い「{text}」`
			end
		end
		return nil
	end
end

local function tashikameru(basho: Basho)
	local count = #basho.dekigoto
	local all = bit32.lshift(1, count) - 1
	for mask = 1, all do
		local butai, jonin, butaiFureta, joninFureta = todoita(basho, mask)
		local function check(kind: string, shosai: ButaiJotai.Shosai?, list: { Kinshi }?)
			if not shosai or not list then
				return
			end
			for _, kinshi in list do
				local problem = kinshi(shosai)
				if problem then
					error(
						`{basho.name}: 出来事 {bangoOf(mask, count)} が届いた{kind}の詳細「{textOf(shosai)}」に{problem}を出した`
					)
				end
			end
		end
		if butaiFureta then
			check("部隊", butaiShosaiOf(butai, jonin), basho.kinshi.butai)
		end
		if joninFureta then
			check("上忍", joninShosaiOf(jonin), basho.kinshi.jonin)
		end
	end
	local butai, jonin = todoita(basho, all)
	local function expectAto(kind: string, shosai: ButaiJotai.Shosai?, want: Kitai?)
		if not want then
			return
		end
		if not shosai then
			error(`{basho.name}: 全部届いた後に{kind}の詳細が無い`)
		end
		if shosai.fuda ~= want.fuda or shosai.jotai ~= want.jotai then
			error(
				`{basho.name}: 全部届いた後の{kind}の詳細が「{textOf(shosai)}」（期待は [{want.fuda or "札なし"}] {want.jotai}）`
			)
		end
	end
	expectAto("部隊", butaiShosaiOf(butai, jonin), basho.ato.butai)
	expectAto("上忍", joninShosaiOf(jonin), basho.ato.jonin)
end

-- 軍団の様子の Attribute を全部外す（帳簿から外れた部隊、帳簿の無い戦いへの切り替え）
local GUNDAN_NASHI: Settei = {
	Gundan = NONE,
	GundanYobihei = NONE,
	GundanZanheiryoku = NONE,
	GundanJotai = NONE,
	GundanRiyu = NONE,
	GundanChudan = NONE,
	GundanSaki = NONE,
	GundanButai = NONE,
}

local SAIHEN_MONZEN: Settei = { GundanJotai = "Saihen", GundanSaki = "門前", GundanButai = B_ID }

test(
	"届く順が前後しても、健在なのに再編中、部隊なしなのに旧部隊の再編中（…）を出さない（再編の完了・陥落による中断・上忍の撃破・再起・同じ ID の作り直し・帳簿の無い戦い・判断の停止・交戦と挑発）",
	function()
		local list: { Basho } = {
			{
				name = "再編の完了",
				butai = butaiSettei({
					Riyu = "Saihen",
					Mokuhyo = "門前",
					GundanJotai = "Saihen",
					GundanSaki = "門前",
					GundanButai = B_ID,
				}),
				jonin = joninSettei(SAIHEN_MONZEN),
				dekigoto = {
					-- 差し替えを外す（HoshinService.release）
					{ saki = "B", atai = { Riyu = "Erabinaoshi", Mokuhyo = NONE } },
					-- 帳簿の間隔の終わりに健在を書く
					{ saki = "B", atai = { GundanJotai = "Kenzai", GundanSaki = NONE, GundanYobihei = 0 } },
					{ saki = "J", atai = { GundanJotai = "Kenzai", GundanSaki = NONE, GundanYobihei = 0 } },
				},
				kinshi = { butai = { saihenNashi } },
				ato = { butai = { fuda = nil, jotai = "選び直し中" } },
			},
			{
				name = "再編の完了と次の判断",
				butai = butaiSettei({
					Riyu = "Saihen",
					Mokuhyo = "門前",
					GundanJotai = "Saihen",
					GundanSaki = "門前",
					GundanButai = B_ID,
				}),
				jonin = joninSettei(SAIHEN_MONZEN),
				dekigoto = {
					{ saki = "B", atai = { Riyu = "Erabinaoshi", Mokuhyo = NONE } },
					{ saki = "B", atai = { GundanJotai = "Kenzai", GundanSaki = NONE, GundanYobihei = 0 } },
					{ saki = "J", atai = { GundanJotai = "Kenzai", GundanSaki = NONE, GundanYobihei = 0 } },
					-- 次の判断で実際に動き出す（HoshinService の判断の間隔）
					{
						saki = "B",
						atai = {
							Jotai = "Shingun",
							Riyu = "Koryaku",
							Mokuhyo = "峠のふもと",
							Ikisaki = "峠のふもと",
						},
					},
				},
				kinshi = { butai = { saihenNashi } },
				ato = { butai = { fuda = nil, jotai = "攻略 → 峠のふもと" } },
			},
			{
				name = "陥落による中断（再編先の中の部隊が敗走し、上忍だけが残る）",
				butai = butaiSettei({
					Heisu = 10,
					Riyu = "Saihen",
					Mokuhyo = "門前",
					GundanYobihei = 50,
					GundanJotai = "Saihen",
					GundanSaki = "門前",
					GundanButai = B_ID,
				}),
				jonin = joninSettei({
					GundanYobihei = 50,
					GundanJotai = "Saihen",
					GundanSaki = "門前",
					GundanButai = B_ID,
				}),
				dekigoto = {
					-- 陥落の処理の中ですぐ書く（帳簿から外れた部隊と、拠点喪失の再編中断）
					{ saki = "B", atai = GUNDAN_NASHI },
					{
						saki = "J",
						atai = {
							GundanJotai = "SaihenChudan",
							GundanChudan = "Soshitsu",
							GundanSaki = NONE,
							GundanButai = NONE,
						},
					},
					-- 敗走で部隊を外す
					{ saki = "B", kesu = true },
					-- 上忍が部隊を失ったと知る（JoninService）
					{ saki = "J", atai = { Butai = NONE, Jotai = "Taiki" } },
				},
				kinshi = {
					butai = { fudaNashi("再編中"), mojiNashi("門前") },
					jonin = { fudaNashi("再編中"), mojiNashi("門前") },
				},
				ato = { jonin = { fuda = "再編中断", jotai = "拠点喪失・選び直し中" } },
			},
			{
				name = "陥落による中断と選び直し",
				butai = butaiSettei({
					Heisu = 10,
					Riyu = "Saihen",
					Mokuhyo = "門前",
					GundanYobihei = 50,
					GundanJotai = "Saihen",
					GundanSaki = "門前",
					GundanButai = B_ID,
				}),
				jonin = joninSettei({
					GundanYobihei = 50,
					GundanJotai = "Saihen",
					GundanSaki = "門前",
					GundanButai = B_ID,
				}),
				dekigoto = {
					{ saki = "B", atai = GUNDAN_NASHI },
					{
						saki = "J",
						atai = {
							GundanJotai = "SaihenChudan",
							GundanChudan = "Soshitsu",
							GundanSaki = NONE,
							GundanButai = NONE,
						},
					},
					{ saki = "B", kesu = true },
					{ saki = "J", atai = { Butai = NONE, Jotai = "Taiki" } },
					-- 次の判断で合流先へ歩き出し（HoshinService）、帳簿がそれを再編先にする
					{ saki = "J", atai = { Jotai = "Gouryu", Riyu = "Gouryu", Ikisaki = "伊賀の本陣" } },
					{ saki = "J", atai = { GundanSaki = "伊賀の本陣" } },
				},
				kinshi = { jonin = { fudaNashi("再編中"), mojiNashi("門前") } },
				ato = { jonin = { fuda = "再編中断", jotai = "拠点喪失 → 伊賀の本陣" } },
			},
			{
				name = "上忍の撃破（再編中断で率いる部隊ごと向かう間）",
				butai = butaiSettei({
					Jotai = "Shingun",
					Ikisaki = "竹林",
					Riyu = "SaihenChudan",
					Mokuhyo = "竹林",
					GundanJotai = "SaihenChudan",
					GundanChudan = "Kiken",
					GundanSaki = "竹林",
					GundanButai = B_ID,
				}),
				jonin = joninSettei({
					GundanJotai = "SaihenChudan",
					GundanChudan = "Kiken",
					GundanSaki = "竹林",
					GundanButai = B_ID,
				}),
				dekigoto = {
					-- 倒れる（JoninService）。部隊は上忍を失う（ButaiService.loseJonin）
					{ saki = "J", atai = { Health = 0, Butai = NONE } },
					{ saki = "B", atai = { Jonin = NONE, Shiki = 35 } },
					-- 差し替えを外す（HoshinService.release）
					{ saki = "B", atai = { Riyu = "Erabinaoshi", Mokuhyo = NONE } },
					-- 撃破の処理の中ですぐ書く
					{
						saki = "B",
						atai = {
							GundanJotai = "Saikimachi",
							GundanChudan = NONE,
							GundanSaki = NONE,
							GundanButai = NONE,
						},
					},
					{
						saki = "J",
						atai = {
							GundanJotai = "Saikimachi",
							GundanChudan = NONE,
							GundanSaki = NONE,
							GundanButai = NONE,
						},
					},
				},
				kinshi = { butai = { saihenNashi } },
				-- 上忍の撃破の後に残った部隊は、2行目に上忍の再起待ちを「再出撃待ち」と書く（札の「退避中」は重ねない）
				ato = { butai = { fuda = nil, jotai = "再出撃待ち" } },
			},
			{
				name = "再起（撃破の後に残った部隊がいる）",
				butai = butaiSettei({
					Jonin = NONE,
					Jotai = "Shingun",
					Ikisaki = "崖下",
					Riyu = "Koryaku",
					Mokuhyo = "崖下",
					GundanJotai = "Saikimachi",
				}),
				jonin = joninSettei({ Health = 0, Butai = NONE, GundanJotai = "Saikimachi" }),
				dekigoto = {
					-- 再起先に戻る（JoninService.saiki）
					{ saki = "J", atai = { Health = 270, Jotai = "Taiki" } },
					-- 帳簿の間隔の終わりに再編を書く
					{
						saki = "J",
						atai = { GundanJotai = "Saihen", GundanSaki = "峠のふもと", GundanYobihei = 20 },
					},
					{
						saki = "B",
						atai = { GundanJotai = "Saihen", GundanSaki = "峠のふもと", GundanYobihei = 20 },
					},
					-- 次の判断（再起先を合流先にして防備）
					{ saki = "J", atai = { Jotai = "Bobi", Riyu = "Bobi", Ikisaki = "峠のふもと" } },
				},
				kinshi = {
					butai = { saihenNashi },
					jonin = { fudaNashi("退避中"), fudaNashi("退場"), mojiNashi("再出撃") },
				},
				ato = {
					butai = { fuda = nil, jotai = "攻略 → 崖下" },
					-- 2行目が再編中と書くので、札は出さない
					jonin = { fuda = nil, jotai = "再編中（峠のふもと）" },
				},
			},
			{
				name = "同じ部隊 ID で作り直す（再編中に部隊を失い、同じ再編先で立て直す）",
				butai = butaiSettei({
					Heisu = 10,
					Riyu = "Saihen",
					Mokuhyo = "門前",
					GundanYobihei = 40,
					GundanJotai = "Saihen",
					GundanSaki = "門前",
					GundanButai = B_ID,
				}),
				jonin = joninSettei({
					GundanYobihei = 40,
					GundanJotai = "Saihen",
					GundanSaki = "門前",
					GundanButai = B_ID,
				}),
				dekigoto = {
					-- 部隊を外す前にすぐ書く（帳簿は再編のまま、率いる部隊なし）
					{ saki = "J", atai = { GundanButai = NONE } },
					-- 兵数 0 で外す
					{ saki = "B", kesu = true },
					{ saki = "J", atai = { Butai = NONE, Jotai = "Taiki" } },
					-- 同じ ID の部隊を作る（作った Instance は、作った処理の中で書いた値と一緒に届く）
					{
						saki = "B",
						tsukuru = true,
						atai = butaiSettei({
							Heisu = 5,
							Riyu = "Saihen",
							Mokuhyo = "門前",
							GundanYobihei = 35,
							GundanJotai = "Saihen",
							GundanSaki = "門前",
							GundanButai = B_ID,
						}),
					},
					{ saki = "J", atai = { Butai = B_ID, Jotai = NONE } },
					{ saki = "J", atai = { GundanYobihei = 35, GundanButai = B_ID } },
				},
				kinshi = {
					butai = { fudaNashi("退避中"), mojiNashi("選び直し中"), mojiNashi("再出撃") },
					jonin = { fudaNashi("退避中"), fudaNashi("再編中断") },
				},
				ato = { butai = { fuda = nil, jotai = "再編中（門前）" } },
			},
			{
				name = "帳簿の無い戦いへの切り替え（軍団の様子を外す）",
				butai = butaiSettei({
					Riyu = "Saihen",
					Mokuhyo = "門前",
					GundanJotai = "Saihen",
					GundanSaki = "門前",
					GundanButai = B_ID,
				}),
				jonin = joninSettei(SAIHEN_MONZEN),
				dekigoto = {
					{ saki = "B", atai = GUNDAN_NASHI },
					{ saki = "J", atai = GUNDAN_NASHI },
					{
						saki = "B",
						atai = { Jotai = "Shingun", Riyu = "Koryaku", Mokuhyo = "崖下", Ikisaki = "崖下" },
					},
				},
				kinshi = { butai = { saihenNashi } },
				ato = { butai = { fuda = nil, jotai = "攻略 → 崖下" } },
			},
			{
				name = "判断を止めている間に再編を終える",
				butai = butaiSettei({
					Riyu = "Saihen",
					Mokuhyo = "門前",
					GundanJotai = "Saihen",
					GundanSaki = "門前",
					GundanButai = B_ID,
				}),
				jonin = joninSettei(SAIHEN_MONZEN),
				dekigoto = {
					-- 差し替えを外し、その場で止める（判断を止めているので停止中）
					{ saki = "B", atai = { Riyu = "Teishi", Mokuhyo = NONE } },
					{ saki = "B", atai = { GundanJotai = "Kenzai", GundanSaki = NONE, GundanYobihei = 0 } },
					{ saki = "J", atai = { GundanJotai = "Kenzai", GundanSaki = NONE, GundanYobihei = 0 } },
				},
				kinshi = { butai = { saihenNashi } },
				ato = { butai = { fuda = nil, jotai = "停止中" } },
			},
			{
				name = "判断を止めている間の再編中断",
				butai = butaiSettei({
					Riyu = "SaihenChudan",
					GundanJotai = "SaihenChudan",
					GundanChudan = "Kiken",
					GundanButai = B_ID,
				}),
				jonin = joninSettei({ GundanJotai = "SaihenChudan", GundanChudan = "Kiken", GundanButai = B_ID }),
				dekigoto = {
					-- SetHoshinAI false
					{ saki = "B", atai = { Riyu = "Teishi" } },
				},
				kinshi = { butai = { mojiNashi("選び直し中") } },
				ato = { butai = { fuda = "再編中断", jotai = "停止中" } },
			},
			{
				name = "交戦中に再編を終える",
				butai = butaiSettei({
					Jotai = "Kosen",
					Kosen = "Teki1",
					Riyu = "Saihen",
					Mokuhyo = "門前",
					GundanJotai = "Saihen",
					GundanSaki = "門前",
					GundanButai = B_ID,
				}),
				jonin = joninSettei(SAIHEN_MONZEN),
				dekigoto = {
					{ saki = "B", atai = { Riyu = "Erabinaoshi", Mokuhyo = NONE } },
					{ saki = "B", atai = { GundanJotai = "Kenzai", GundanSaki = NONE, GundanYobihei = 0 } },
					{ saki = "J", atai = { GundanJotai = "Kenzai", GundanSaki = NONE, GundanYobihei = 0 } },
				},
				kinshi = { butai = { saihenNashi } },
				ato = { butai = { fuda = nil, jotai = "交戦 vs 敵の部隊" } },
			},
			{
				name = "挑発に乗った上忍の再編先が陥落する",
				butai = nil,
				jonin = joninSettei({
					Butai = NONE,
					Jotai = "Chohatsu",
					Riyu = "Chohatsu",
					GundanJotai = "Kikan",
					GundanSaki = "門前",
				}),
				dekigoto = {
					{
						saki = "J",
						atai = { GundanJotai = "SaihenChudan", GundanChudan = "Soshitsu", GundanSaki = NONE },
					},
				},
				kinshi = { jonin = { mojiNashi("門前") } },
				ato = { jonin = { fuda = "再編中断", jotai = "挑発に乗った" } },
			},
		}
		for _, basho in list do
			tashikameru(basho)
		end
	end
)

test(
	"Attribute からの読み方は MinimapController と同じ（状態の無い部隊・倒れた上忍は出さず、交戦の相手は表示名か部隊 ID）",
	function()
		local butai =
			butaiSettei({ Jotai = "Kosen", Kosen = "Teki1", KosenHeisu = 30, Heisu = 22, KosenOwari = NOW - 1 })
		local jonin = joninSettei({})
		local read =
			ButaiJotai.shosaiInputOf(B_ID, attributesOf(butai), attributesOf(jonin), nil, NOW) :: ButaiJotai.ShosaiInput
		expect(read.id).toBe(B_ID)
		expect(read.name).toBe("試験の上忍3")
		expect(read.joninHealth).toBe(540)
		-- 交戦中は交戦終了の札を出さない
		expect(read.owari).toBe(false)
		expect((read.gundan :: ButaiJotai.GundanInput).yobihei).toBe(30)
		-- 兵力の行に出す軍団の残兵力（GundanZanheiryoku）
		expect((read.gundan :: ButaiJotai.GundanInput).zanheiryoku).toBe(60)
		expect(ButaiJotai.shosaiOf(read).heisu).toBe("兵力 60")
		local aite =
			ButaiJotai.shosaiInputOf(B_ID, attributesOf(butai), nil, attributesOf({ Heisu = 25 }), NOW) :: ButaiJotai.ShosaiInput
		expect(aite.aite).toBe("Teki1")
		expect(aite.joninHealth).toBe(nil)
		-- 倒れた上忍に率いられていた部隊は、上忍なしとして読む
		local fallen = ButaiJotai.shosaiInputOf(
			B_ID,
			attributesOf(butai),
			attributesOf(joninSettei({ Health = 0 })),
			nil,
			NOW
		) :: ButaiJotai.ShosaiInput
		expect(fallen.joninHealth).toBe(nil)
		expect(ButaiJotai.shosaiInputOf(B_ID, attributesOf(butaiSettei({ Jotai = NONE })), nil, nil, NOW)).toBe(nil)
		-- 帳簿の無い戦い（Gundan が無い）では軍団の様子を読まない
		expect(ButaiJotai.gundanInputOf(attributesOf(butaiSettei(GUNDAN_NASHI)))).toBe(nil)
		local stranded = ButaiJotai.joninShosaiInputOf(
			J_ID,
			attributesOf(joninSettei({ Butai = NONE, GundanButai = B_ID }))
		) :: ButaiJotai.JoninShosaiInput
		expect(stranded.butai).toBe(nil)
		expect((stranded.gundan :: ButaiJotai.GundanInput).butai).toBe(B_ID)
		expect(ButaiJotai.joninShosaiInputOf(J_ID, attributesOf(joninSettei({ Health = 0 })))).toBe(nil)
	end
)

test(
	"部隊を失った上忍の動きのコードは、合流・防備・挑発と単騎の動き（迎え撃ち・救援も）は理由のまま、ほかはその場で待つ",
	function()
		for _, riyu in
			{
				"Gouryu",
				"Bobi",
				"Chohatsu",
				"Koryaku",
				"Geigeki",
				"Kyuen",
				"Saisetsuzoku",
				"Toppa",
				"Tettai",
				"Kikan",
				"Dakkai",
			}
		do
			expect(ButaiJotai.joninJotaiCodeOf(riyu)).toBe(riyu)
		end
		for _, riyu in { "Shubi", "KeiroNashi", "Kiken", "Teishi", "Senryoku" } do
			expect(ButaiJotai.joninJotaiCodeOf(riyu)).toBe("Taiki")
		end
		expect(ButaiJotai.joninJotaiCodeOf(nil)).toBe("Taiki")
		-- 動きのコードがそのまま動きの文になる（単騎の動きのどれも「待機」にならない）
		for _, riyu in { "Koryaku", "Geigeki", "Kyuen", "Saisetsuzoku", "Toppa", "Tettai", "Kikan", "Dakkai" } do
			local text = ButaiJotai.joninShosaiOf({
				name = "上忍2",
				jotai = ButaiJotai.joninJotaiCodeOf(riyu),
				riyu = riyu,
				ikisaki = "峠のふもと",
				health = 300,
			})
			expect(text.taiki).toBe(false)
			expect(string.find(text.jotai :: string, "待機", 1, true)).toBe(nil)
		end
	end
)

test("方針の判断のどの理由にも、詳細の書き方がある", function()
	local Hoshin = require("./Hoshin")
	-- 書き方が別にある理由（迎え撃ちは相手、差し替えは進軍のまま、再編・再編中断は軍団の状態で書く）
	local betsu = { Geigeki = true, Sashikae = true, Saihen = true, SaihenChudan = true }
	for _, riyu in Hoshin.riyuList do
		if not betsu[riyu] and ButaiJotai.IDOU[riyu] == nil and ButaiJotai.TAIKI[riyu] == nil then
			error(`理由 {riyu} の詳細の書き方が無い`)
		end
	end
	expect(ButaiJotai.TAIKI.Erabinaoshi).toBe("選び直し中")
end)

test(
	"拠点の守備の部隊の1行目「◆ {拠点}の守備」と、守備の2行目「守備（{拠点}）」は、どのステージの拠点の名前でも詳細の幅に入る",
	function()
		local Haichi = require("./Haichi")
		for stageId, haichi in Haichi.definitions do
			for _, kyoten in haichi.kyoten do
				local kyotenName = kyoten.name or kyoten.id
				local shubi = ButaiJotai.shosaiOf(
					input({ name = ButaiJotai.nameOf(kyoten.id, nil, false, kyotenName), riyu = "Shubi" })
				)
				local jonin = ButaiJotai.shosaiOf(input({ riyu = "Shubi", mokuhyo = kyotenName }))
				for _, text in { shubi.name, jonin.jotai or "" } do
					if BattleStatus.textWidth(text, SHOSAI_TEXT_SIZE) > SHOSAI_ROW_WIDTH then
						error(`{stageId}: 「{text}」が詳細の幅に入らない`)
					end
				end
			end
		end
	end
)

-- 説明的な注釈を削った後も、対象と理由を取り違えないかの検査（#119 の確認条件と #182 の PM判断 10/21 06:57）。
-- 見ている対象の詳細を MinimapController と同じ読み方（shosaiInputOf・joninShosaiInputOf）で求める
type Bamen = {
	name: string,
	-- 見ている対象。部隊（butai と、率いる上忍 jonin・交戦の相手 aite）か、部隊を失った上忍（butai が無く jonin だけ）
	butai: Settei?,
	jonin: Settei,
	aite: Settei?,
	-- 期待する行（jotai が nil なら2行目を出さない）
	gyo: { name: string, fuda: string?, jotai: string?, heisu: string, shiki: string },
	-- どれかの行か札に出ていなければならない理由の語（孤立・帰り道なし・再編中断・停止中・苦戦など。理由と次の行動に要る）
	riyu: { string }?,
	-- 行と札を合わせて1度だけ書く語（対象の名前の繰り返しと、守備・部隊なしの重なりを出さない）
	ichido: { string }?,
}

local function bamenShosaiOf(bamen: Bamen): ButaiJotai.Shosai?
	local butai = bamen.butai
	if not butai then
		local found = ButaiJotai.joninShosaiInputOf(J_ID, attributesOf(bamen.jonin))
		return if found then ButaiJotai.joninShosaiOf(found) else nil
	end
	local joninAttributes = if butai.Jonin == J_ID then attributesOf(bamen.jonin) else nil
	local aiteAttributes = if bamen.aite then attributesOf(bamen.aite) else nil
	local found = ButaiJotai.shosaiInputOf(B_ID, attributesOf(butai), joninAttributes, aiteAttributes, NOW)
	return if found then ButaiJotai.shosaiOf(found) else nil
end

-- text の中に word がいくつあるか
local function countOf(text: string, word: string): number
	local count, from = 0, 1
	while true do
		local first, last = string.find(text, word, from, true)
		if not first then
			return count
		end
		count += 1
		from = (last :: number) + 1
	end
end

-- 待つことを2度書く書き方（「待機（交戦の順番待ち）」など）と、3行目の「部隊なし」を繰り返す書き方
local KASANE = {
	"待機（守備）",
	"待機（交戦の順番待ち）",
	"待機（潜伏中）",
	"待機（停止中）",
	"待機（選び直し中）",
	"待機（部隊なし）",
}

local function tashikameruBamen(bamen: Bamen)
	local shosai = bamenShosaiOf(bamen)
	if not shosai then
		error(`{bamen.name}: 詳細が無い`)
	end
	local gyo = bamen.gyo
	local got = { shosai.name, shosai.fuda or "札なし", shosai.jotai or "2行目なし", shosai.heisu, shosai.shiki }
	local want = { gyo.name, gyo.fuda or "札なし", gyo.jotai or "2行目なし", gyo.heisu, gyo.shiki }
	if table.concat(got, " / ") ~= table.concat(want, " / ") then
		error(`{bamen.name}: 詳細が「{table.concat(got, " / ")}」（期待は「{table.concat(want, " / ")}」）`)
	end
	local all = table.concat({ shosai.name, shosai.fuda or "", shosai.jotai or "", shosai.heisu, shosai.shiki }, "\n")
	-- 見ている対象は印と名前で示し、「注目中」とは書かない。1行目は印と、見ている対象の名前
	if string.find(all, "注目中", 1, true) then
		error(`{bamen.name}: 「注目中」を書いた`)
	end
	local displayName = if bamen.butai then bamen.butai.DisplayName else bamen.jonin.DisplayName
	if shosai.name ~= `{ButaiJotai.CHUMOKU_MARK} {displayName}` then
		error(`{bamen.name}: 1行目「{shosai.name}」が見ている対象の印と名前でない`)
	end
	-- 札と同じ状態を2行目の頭で繰り返さない
	local fuda, jotai = shosai.fuda, shosai.jotai
	if fuda and jotai and string.sub(jotai, 1, #fuda) == fuda then
		error(`{bamen.name}: 札「{fuda}」を2行目「{jotai}」で繰り返した`)
	end
	for _, kasane in KASANE do
		if jotai and string.find(jotai, kasane, 1, true) then
			error(`{bamen.name}: 2行目に「{kasane}」と重ねて書いた`)
		end
	end
	for _, word in bamen.riyu or {} do
		if countOf(all, word) == 0 then
			error(`{bamen.name}: 理由の「{word}」が無い`)
		end
	end
	for _, word in bamen.ichido or {} do
		local count = countOf(all, word)
		if count ~= 1 then
			error(`{bamen.name}: 「{word}」を {count} 回書いた（1回だけ書く）`)
		end
	end
end

-- 拠点の守備の部隊（門前の守備。上忍のいない部隊で、門前の守備の軍団）
local function shubiSettei(over: Settei): Settei
	local base = butaiSettei({
		DisplayName = "門前の守備",
		Jonin = NONE,
		Heisu = 4,
		Gundan = "ShubiMonzen",
		GundanYobihei = 86,
		GundanZanheiryoku = 90,
		GundanJotai = "Kenzai",
	})
	apply(base, over)
	return base
end

-- 上忍3の部隊（健在の軍団が率いる）
local function kenzaiSettei(over: Settei): Settei
	local base = butaiSettei({ GundanJotai = "Kenzai", GundanButai = B_ID })
	apply(base, over)
	return base
end

test(
	"注釈を削った詳細でも、対象の切り替え・孤立・帰還・再編・苦戦・通常の守備で、対象（印と名前）と理由を取り違えない",
	function()
		local jonin = joninSettei({ GundanJotai = "Kenzai", GundanButai = B_ID })
		local list: { Bamen } = {
			{
				name = "通常の守備（拠点の守備の部隊が担当の拠点にとどまる）",
				butai = shubiSettei({ Riyu = "Shubi", Mokuhyo = "門前" }),
				jonin = jonin,
				gyo = { name = "◆ 門前の守備", jotai = nil, heisu = "兵力 90", shiki = "士気 50" },
				ichido = { "門前", "守備" },
			},
			{
				name = "通常の守備（補充で作った守備の部隊。目指す拠点が無い）",
				butai = shubiSettei({ Riyu = "Shubi", Gundan = NONE, GundanYobihei = NONE, GundanZanheiryoku = NONE }),
				jonin = jonin,
				gyo = { name = "◆ 門前の守備", jotai = nil, heisu = "兵力 4", shiki = "士気 50" },
				ichido = { "門前", "守備" },
			},
			{
				name = "上忍の部隊の守備",
				butai = kenzaiSettei({ Riyu = "Shubi", Mokuhyo = "門前" }),
				jonin = jonin,
				gyo = {
					name = "◆ 試験の上忍3",
					jotai = "守備（門前）",
					heisu = "兵力 60",
					shiki = "士気 50",
				},
				ichido = { "門前", "守備" },
			},
			{
				name = "攻略（同じ門前の上忍3の部隊）",
				butai = kenzaiSettei({
					Jotai = "Shingun",
					Riyu = "Koryaku",
					Mokuhyo = "峠のふもと",
					Ikisaki = "峠のふもと",
				}),
				jonin = jonin,
				gyo = {
					name = "◆ 試験の上忍3",
					jotai = "攻略 → 峠のふもと",
					heisu = "兵力 60",
					shiki = "士気 50",
				},
				ichido = { "試験の上忍3" },
			},
			{
				name = "孤立（再編中断で、向かえる先が無い）",
				butai = kenzaiSettei({
					Riyu = "SaihenChudan",
					GundanJotai = "SaihenChudan",
					GundanChudan = "Koritsu",
					GundanRiyu = "NoRoute",
				}),
				jonin = joninSettei({
					GundanJotai = "SaihenChudan",
					GundanChudan = "Koritsu",
					GundanRiyu = "NoRoute",
					GundanButai = B_ID,
				}),
				gyo = {
					name = "◆ 試験の上忍3",
					fuda = "再編中断",
					jotai = "孤立・帰り道なし",
					heisu = "兵力 60",
					shiki = "士気 50",
				},
				riyu = { "再編中断", "孤立", "帰り道なし" },
			},
			{
				name = "孤立（帳簿の無い戦いで、帰り道が無く待つ）",
				butai = butaiSettei({
					Riyu = "KeiroNashi",
					Gundan = NONE,
					GundanYobihei = NONE,
					GundanZanheiryoku = NONE,
				}),
				jonin = joninSettei({ Gundan = NONE, GundanYobihei = NONE, GundanZanheiryoku = NONE }),
				gyo = {
					name = "◆ 試験の上忍3",
					jotai = "待機（帰り道なし）",
					heisu = "兵力 30",
					shiki = "士気 50",
				},
				riyu = { "帰り道なし" },
			},
			{
				name = "帰還（部隊を失った上忍が再編先へ歩く）",
				butai = nil,
				jonin = joninSettei({
					Butai = NONE,
					Jotai = "Gouryu",
					Riyu = "Gouryu",
					Ikisaki = "伊賀の本陣",
					GundanZanheiryoku = 30,
					GundanJotai = "Kikan",
					GundanSaki = "伊賀の本陣",
				}),
				gyo = {
					name = "◆ 試験の上忍3",
					fuda = "帰還",
					jotai = "合流 → 伊賀の本陣",
					heisu = "兵力 30",
					shiki = "部隊なし",
				},
				riyu = { "帰還", "伊賀の本陣" },
				ichido = { "部隊なし" },
			},
			{
				name = "帰還（拠点の守備の部隊が担当の拠点へ戻る）",
				butai = shubiSettei({ Jotai = "Shingun", Riyu = "Kikan", Mokuhyo = "門前", Ikisaki = "門前" }),
				jonin = jonin,
				gyo = {
					name = "◆ 門前の守備",
					jotai = "帰還 → 門前",
					heisu = "兵力 90",
					shiki = "士気 50",
				},
				riyu = { "帰還" },
			},
			{
				name = "再編（再編先で立て直す部隊）",
				butai = kenzaiSettei({
					Heisu = 5,
					Riyu = "Saihen",
					Mokuhyo = "門前",
					GundanZanheiryoku = 35,
					GundanJotai = "Saihen",
					GundanSaki = "門前",
				}),
				jonin = joninSettei({ GundanJotai = "Saihen", GundanSaki = "門前", GundanButai = B_ID }),
				gyo = {
					name = "◆ 試験の上忍3",
					jotai = "再編中（門前）",
					heisu = "兵力 35",
					shiki = "士気 50",
				},
				riyu = { "再編中" },
				ichido = { "再編中" },
			},
			{
				name = "再編（部隊を失った上忍が再編先にとどまる）",
				butai = nil,
				jonin = joninSettei({
					Butai = NONE,
					Jotai = "Bobi",
					Riyu = "Bobi",
					Ikisaki = "門前",
					GundanZanheiryoku = 30,
					GundanJotai = "Saihen",
					GundanSaki = "門前",
				}),
				gyo = {
					name = "◆ 試験の上忍3",
					jotai = "再編中（門前）",
					heisu = "兵力 30",
					shiki = "部隊なし",
				},
				ichido = { "再編中", "部隊なし" },
			},
			{
				name = "苦戦",
				butai = kenzaiSettei({
					Jotai = "Kosen",
					Kosen = "Teki1",
					KosenHeisu = 30,
					Heisu = 12,
					GundanZanheiryoku = 42,
					Kusen = true,
					Riyu = "Koryaku",
				}),
				jonin = jonin,
				aite = { DisplayName = "試験の上忍1", Heisu = 25 },
				gyo = {
					name = "◆ 試験の上忍3",
					fuda = "苦戦",
					jotai = "交戦 vs 試験の上忍1",
					heisu = "兵力 42",
					shiki = "士気 50",
				},
				riyu = { "苦戦", "試験の上忍1" },
			},
			{
				name = "判断の停止中",
				butai = kenzaiSettei({ Riyu = "Teishi" }),
				jonin = jonin,
				gyo = {
					name = "◆ 試験の上忍3",
					jotai = "停止中",
					heisu = "兵力 60",
					shiki = "士気 50",
				},
				riyu = { "停止中" },
			},
			{
				name = "交戦の順番待ち",
				butai = kenzaiSettei({ Junban = true, Riyu = "Junban", Ikisaki = "峠のふもと" }),
				jonin = jonin,
				gyo = {
					name = "◆ 試験の上忍3",
					jotai = "交戦の順番待ち",
					heisu = "兵力 60",
					shiki = "士気 50",
				},
				riyu = { "順番待ち" },
			},
			{
				name = "部隊を失った直後の上忍（最初の判断の前）",
				butai = nil,
				jonin = joninSettei({ Butai = NONE, Jotai = "Taiki", GundanZanheiryoku = 30 }),
				gyo = {
					name = "◆ 試験の上忍3",
					jotai = "待機",
					heisu = "兵力 30",
					shiki = "部隊なし",
				},
				ichido = { "部隊なし" },
			},
		}
		for _, bamen in list do
			tashikameruBamen(bamen)
		end

		-- 対象の切り替え。同じ門前に守備の部隊と上忍3の部隊がいて、見ている対象（Minimap.nextChumoku の current。
		-- MinimapController は輪・ワールドの印・詳細に同じ ID を渡す）が替われば、詳細の1行目も同じ対象に替わり、前の対象の文を残さない
		local Minimap = require("./Minimap")
		local SHUBI_ID = "MikataShubi"
		local configs: { [string]: Settei } = {
			[SHUBI_ID] = shubiSettei({ Riyu = "Shubi", Mokuhyo = "門前" }),
			[B_ID] = kenzaiSettei({
				Jotai = "Shingun",
				Riyu = "Koryaku",
				Mokuhyo = "峠のふもと",
				Ikisaki = "峠のふもと",
			}),
		}
		local function shosaiOfId(id: string?): ButaiJotai.Shosai?
			local butai = if id then configs[id] else nil
			if not id or not butai then
				return nil
			end
			local joninAttributes = if butai.Jonin == J_ID then attributesOf(jonin) else nil
			local found = ButaiJotai.shosaiInputOf(id, attributesOf(butai), joninAttributes, nil, NOW)
			return if found then ButaiJotai.shosaiOf(found) else nil
		end
		local alive = { [SHUBI_ID] = true, [B_ID] = true }
		local delay = Config.Minimap.ChumokuDelay
		-- 初めはそばの守備（一番近い部隊）
		local state = Minimap.nextChumoku({ current = nil, pending = nil, since = 0 }, nil, SHUBI_ID, alive, 0)
		expect(state.current).toBe(SHUBI_ID)
		local first = shosaiOfId(state.current) :: ButaiJotai.Shosai
		expect(first.name).toBe("◆ 門前の守備")
		expect(first.jotai).toBe(nil)
		-- カメラの向きの先の上忍3の部隊へ、猶予の後に切り替わる。猶予の間は前の対象のまま
		state = Minimap.nextChumoku(state, B_ID, SHUBI_ID, alive, 1)
		expect((shosaiOfId(state.current) :: ButaiJotai.Shosai).name).toBe("◆ 門前の守備")
		state = Minimap.nextChumoku(state, B_ID, SHUBI_ID, alive, 1 + delay)
		expect(state.current).toBe(B_ID)
		local second = shosaiOfId(state.current) :: ButaiJotai.Shosai
		expect(second.name).toBe("◆ 試験の上忍3")
		expect(second.jotai).toBe("攻略 → 峠のふもと")
		for _, line in { second.name, second.jotai or "", second.heisu, second.shiki } do
			if string.find(line, "守備", 1, true) then
				error(`切り替えた後の詳細に前の対象の「{line}」が残った`)
			end
		end
		-- 見ていた部隊がいなくなったら、すぐ一番近い守備に戻る
		alive[B_ID] = nil
		state = Minimap.nextChumoku(state, nil, SHUBI_ID, alive, 2 + delay)
		expect(state.current).toBe(SHUBI_ID)
		expect((shosaiOfId(state.current) :: ButaiJotai.Shosai).name).toBe("◆ 門前の守備")
	end
)

-- 兵力の行と軍団の帳簿（#119 の PM判断 2026-10-22 15:54 の確認条件）。帳簿（Gundan）を動かし、GundanService の
-- setGundanAttributes と同じ値を部隊と上忍の Configuration に書いて、MinimapController と同じ読み方で詳細を求める

-- 軍団の様子の Attribute（GundanService の setGundanAttributes と同じ値。軍団が無ければ外す）
local function gundanAttributesOf(gundan: any): Settei
	local Gundan = require("./Gundan")
	if not gundan then
		return GUNDAN_NASHI
	end
	return {
		Gundan = gundan.id,
		GundanYobihei = gundan.yobihei,
		GundanZanheiryoku = Gundan.zanheiryokuOf(gundan),
		GundanJotai = gundan.jotai,
		GundanRiyu = gundan.reason or NONE,
		GundanChudan = gundan.chudan or NONE,
		GundanSaki = gundan.saihensaki or NONE,
		GundanButai = gundan.butai or NONE,
	}
end

test(
	"兵力は見ている部隊・上忍の軍団の残兵力と一致し、補充・伏兵の出し入れ・再編では変わらず、実際の損耗で減る。"
		.. "同じ軍団の伏兵部隊の詳細も同じ数で、部隊の兵数 + 予備兵や別の軍団の兵は出さない",
	function()
		local Gundan = require("./Gundan")
		local state = Gundan.new()
		Gundan.add(state, {
			id = B_ID,
			gun = "Mikatagun",
			kind = "Jonin",
			jonin = J_ID,
			saihenMax = 30,
			heisu = { [B_ID] = 30 },
			butai = B_ID,
			yobihei = 60,
		})
		-- 別の軍団（味方軍の首領の軍団）。見ている軍団の兵力に足さない
		Gundan.add(state, {
			id = "Mikata2",
			gun = "Mikatagun",
			kind = "Shuryo",
			jonin = "Hayate",
			kyoten = "MikataHonjin",
			saihenMax = 20,
			heisu = { Mikata2 = 20 },
			yobihei = 40,
		})
		local gundan = Gundan.get(state, B_ID) :: Gundan.Gundan

		-- 軍団のどの部隊の詳細（上忍が率いる部隊と、上忍の率いない伏兵部隊など）も、部隊が無ければ上忍の詳細も、同じ兵力で、
		-- 帳簿の残兵力の数。場面の名前 bamen で失敗を書く
		local function tashikameruHeiryoku(bamen: string, want: number)
			expect(Gundan.zanheiryokuOf(gundan)).toBe(want)
			local text = `兵力 {want}`
			local led = gundan.butai
			local count = 0
			for butaiId, heisu in gundan.heisu do
				local config = butaiSettei({
					DisplayName = if butaiId == led then "試験の上忍3" else "伏兵部隊",
					Heisu = heisu,
					Jonin = if butaiId == led then J_ID else NONE,
					Fukuhei = butaiId ~= led,
				})
				apply(config, gundanAttributesOf(Gundan.ofButai(state, butaiId)))
				local jonin = joninSettei({ Butai = led or NONE })
				apply(jonin, gundanAttributesOf(gundan))
				local found = ButaiJotai.shosaiInputOf(
					butaiId,
					attributesOf(config),
					if butaiId == led then attributesOf(jonin) else nil,
					nil,
					NOW
				) :: ButaiJotai.ShosaiInput
				local shosai = ButaiJotai.shosaiOf(found)
				if shosai.heisu ~= text then
					error(`{bamen}: 部隊 {butaiId} の詳細が「{shosai.heisu}」（期待は「{text}」）`)
				end
				count += 1
			end
			if not led then
				local jonin = joninSettei({ Butai = NONE, Jotai = "Taiki" })
				apply(jonin, gundanAttributesOf(gundan))
				local found = ButaiJotai.joninShosaiInputOf(J_ID, attributesOf(jonin)) :: ButaiJotai.JoninShosaiInput
				local shosai = ButaiJotai.joninShosaiOf(found)
				if shosai.heisu ~= text or shosai.shiki ~= ButaiJotai.butaiNashiText() then
					error(
						`{bamen}: 部隊を失った上忍の詳細が「{shosai.heisu} / {shosai.shiki}」（期待は「{text} / 部隊なし」）`
					)
				end
				count += 1
			end
			expect(count > 0).toBe(true)
		end

		tashikameruHeiryoku("出撃したとき", 90)
		-- 補充（予備兵から部隊へ移す）。部隊の兵数は 30 → 40、予備兵は 60 → 50 でも兵力は変わらない
		expect(Gundan.hoju(state, B_ID, 10)).toBe(10)
		tashikameruHeiryoku("補充の後", 90)
		-- 伏兵（同じ軍団の予備兵から伏兵部隊を出す）。伏兵部隊の詳細も同じ兵力
		expect(Gundan.fukuhei(state, "Mikatagun", J_ID, "Fukuhei1", 12)).toBe(12)
		tashikameruHeiryoku("伏兵を出した後", 90)
		-- 上忍の率いる部隊の兵数 + 予備兵（40 + 38）では伏兵部隊の 12 を取りこぼすので、その数を出さない
		expect(gundan.heisu[B_ID] + gundan.yobihei).toBe(78)
		-- 実際の損耗（戦闘）で減る
		expect(Gundan.sonmo(state, B_ID, 5)).toBe(5)
		tashikameruHeiryoku("損耗の後", 85)
		expect(Gundan.sonmo(state, "Fukuhei1", 2)).toBe(2)
		tashikameruHeiryoku("伏兵部隊の損耗の後", 83)
		-- 伏兵の期限で生き残りを予備兵へ返しても変わらない
		expect(Gundan.removeButai(state, "Fukuhei1", "Henkyaku")).toBe(10)
		tashikameruHeiryoku("伏兵を返した後", 83)
		-- 率いる部隊を失う（敗走で残りが損耗）。部隊を失った上忍の詳細に、残った予備兵だけの兵力を出す
		expect(Gundan.removeButai(state, B_ID, "Haiso")).toBe(35)
		-- 補充へ帰らずに増援になる（#181 の PM判断 2026-10-23 00:38）
		expect(gundan.jotai).toBe("Zoen")
		tashikameruHeiryoku("部隊を失った後", 48)
		-- 増援（予備兵から増援の部隊を出し、将のもとで合流させる）。合流する前の増援の部隊の詳細も、合流で作り直した将の部隊の
		-- 詳細も、出す間も合流する間も兵力は変わらない
		local bin = 0
		while gundan.yobihei > 0 and bin < 20 do
			bin += 1
			local zoenId = `{B_ID}Zoen{bin}`
			expect(Gundan.zoen(state, B_ID, zoenId, Config.Zoen.Heisu) > 0).toBe(true)
			tashikameruHeiryoku(`増援を {bin} 便出した後`, 48)
			expect(Gundan.gouryu(state, zoenId) ~= nil).toBe(true)
			tashikameruHeiryoku(`増援が {bin} 便合流した後`, 48)
		end
		expect(bin > 1).toBe(true)
		expect(gundan.jotai).toBe("Kenzai")
		tashikameruHeiryoku("増援を終えた後", 48)
		-- 別の軍団の兵は変わらず、見ている軍団の兵力にも入らない
		expect(Gundan.zanheiryokuOf(Gundan.get(state, "Mikata2") :: Gundan.Gundan)).toBe(60)
	end
)

test(
	"将のもとへ走る増援の部隊の表示名は「{上忍の名前}の増援」で、詳細の1行目と、合流の動きの2行目「合流 → {上忍の名前}」が"
		.. "詳細の幅に入る（#181 の PM判断 2026-10-23 00:38）",
	function()
		expect(ButaiJotai.zoenNameOf("上忍1")).toBe("上忍1の増援")
		expect(ButaiJotai.zoenNameOf("上忍3")).toBe("上忍3の増援")
		local shosai = ButaiJotai.shosaiOf({
			id = "Teki1Zoen1",
			name = ButaiJotai.zoenNameOf("上忍1"),
			jotai = "Shingun",
			junban = false,
			fukuhei = false,
			ikisaki = nil,
			geigeki = false,
			aite = nil,
			heisu = 5,
			kusen = false,
			owari = false,
			shiki = 50,
			joninHealth = nil,
			riyu = "Gouryu",
			mokuhyo = "上忍1",
			gundan = nil,
		})
		expect(shosai.name).toBe("◆ 上忍1の増援")
		expect(shosai.jotai).toBe("合流 → 上忍1")
		for _, line in { shosai.name, shosai.jotai or "" } do
			expect(BattleStatus.textWidth(line, SHOSAI_TEXT_SIZE) <= SHOSAI_ROW_WIDTH).toBe(true)
		end
	end
)

test(
	"首領の詳細は、印と名前、首領の軍団の残兵力と軍全体の士気の2行で、軍団の状態の札と上忍の体力は出さない（#119 の PM判断 2026-10-23 21:14）",
	function()
		local teki = ButaiJotai.shuryoShosaiOf({
			name = "敵首領",
			shiki = 44.6,
			gundan = { yobihei = 120, zanheiryoku = 160, jotai = "Kenzai" },
		})
		expect(teki).toEqual({
			name = "◆ 敵首領",
			heisu = "兵力 160",
			shiki = "士気 45",
		})
		-- 帳簿の無い戦いでは 0。士気が届いていなければ士気の欄は空
		local nashi = ButaiJotai.shuryoShosaiOf({ name = "味方首領", shiki = nil, gundan = nil })
		expect(nashi.heisu).toBe("兵力 0")
		expect(nashi.shiki).toBe("")
		expect(nashi.jotai).toBe(nil)
		expect(nashi.fuda).toBe(nil)
	end
)

test("首領の詳細の様子は、首領の Attribute から読み、倒れていれば読まない", function()
	local values: { [string]: any } = {
		DisplayName = "敵首領",
		Health = 1500,
		Shuryo = true,
		Gundan = "TekiShuryo",
		GundanYobihei = 120,
		GundanZanheiryoku = 160,
		GundanJotai = "Kenzai",
	}
	local function attributes(name: string): any
		return values[name]
	end
	expect(ButaiJotai.shuryoShosaiInputOf("ShikenShuryo", attributes, 45)).toEqual({
		name = "敵首領",
		shiki = 45,
		gundan = { yobihei = 120, zanheiryoku = 160, jotai = "Kenzai" },
	})
	values.DisplayName = nil
	expect((ButaiJotai.shuryoShosaiInputOf("ShikenShuryo", attributes, nil) :: any).name).toBe("ShikenShuryo")
	values.Health = 0
	expect(ButaiJotai.shuryoShosaiInputOf("ShikenShuryo", attributes, 45)).toBe(nil)
	values.Health = nil
	expect(ButaiJotai.shuryoShosaiInputOf("ShikenShuryo", attributes, 45)).toBe(nil)
end)

test(
	"敵軍の部隊と部隊を失った上忍も、兵力は軍団の残兵力の数1つで、再出撃した直後の 0 も「兵力 0」と出す（#119 の PM判断 2026-10-23 20:01）",
	function()
		-- 敵将1。部隊の兵数 + 予備兵（12 + 40）でなく、同じ軍団のすべての部隊と予備兵の合計（GundanZanheiryoku）
		local teki = ButaiJotai.shosaiOf(input({
			id = "Teki1",
			name = "上忍1",
			jotai = "Kosen",
			aite = "上忍3",
			heisu = 12,
			shiki = 60,
			joninHealth = 540,
			gundan = { yobihei = 40, zanheiryoku = 77, jotai = "Kenzai", butai = "Teki1" },
		}))
		expect(teki.name).toBe("◆ 上忍1")
		expect(teki.jotai).toBe("交戦 vs 上忍3")
		expect(teki.heisu).toBe("兵力 77")
		expect(teki.shiki).toBe("士気 60")
		-- 再出撃した直後で兵も予備兵も無い敵将（単騎で突撃）。上忍の体力は出さない
		local saiki = ButaiJotai.joninShosaiOf({
			name = "上忍1",
			jotai = "Koryaku",
			ikisaki = "門前",
			health = 540,
			gundan = { yobihei = 0, zanheiryoku = 0, jotai = "Totsugeki" },
		})
		expect(saiki.heisu).toBe("兵力 0")
		expect(saiki.shiki).toBe(ButaiJotai.butaiNashiText())
		expect(saiki.jotai).toBe("攻略 → 門前")
		for _, line in { saiki.name, saiki.jotai or "", saiki.heisu, saiki.shiki } do
			expect(string.find(line, "540", 1, true)).toBe(nil)
		end
	end
)

test("付いてくる人物の部隊の表示名は「{人物の名前}の隊」（#159）", function()
	expect(ButaiJotai.goeiNameOf("令")).toBe("令の隊")
	expect(ButaiJotai.goeiNameOf("令") == ButaiJotai.zoenNameOf("令")).toBe(false)
end)

test(
	"付いてくる人物が率いる部隊の詳細は、部隊の様子をそのまま書く。軍団の札や再出撃の文は出ない（#216）",
	function()
		-- 人物は上忍と同じ形でミニマップに載るので、詳細の2段の候補にもなる。人物の部隊は Attribute の Jonin も軍団の
		-- Attribute も持たない（帳簿の外）ので、上忍の様子（3つ目の引数）は nil で読む
		local function shosai(over: Settei, aite: Settei?): ButaiJotai.Shosai
			local butai: Settei = { DisplayName = ButaiJotai.goeiNameOf("令"), Heisu = 40, Shiki = 100 }
			for name, value in over do
				butai[name] = value
			end
			local yonda = ButaiJotai.shosaiInputOf(
				"GoeiKariRei",
				attributesOf(butai),
				nil,
				if aite then attributesOf(aite) else nil,
				NOW
			) :: ButaiJotai.ShosaiInput
			return ButaiJotai.shosaiOf(yonda)
		end
		local shingun = shosai({ Jotai = "Shingun", Ikisaki = "五の砦" })
		expect(shingun.name).toBe(`{ButaiJotai.CHUMOKU_MARK} 令の隊`)
		expect(shingun.jotai).toBe("進軍 → 五の砦")
		expect(shingun.heisu).toBe("兵力 40")
		expect(shingun.shiki).toBe("士気 100")
		expect(shingun.fuda).toBe(nil)
		local kosen = shosai({ Jotai = "Kosen", Kosen = "Teki1", Heisu = 31 }, { DisplayName = "幻夢" })
		expect(kosen.jotai).toBe("交戦 vs 幻夢")
		expect(kosen.heisu).toBe("兵力 31")
		expect(kosen.fuda).toBe(nil)
		local taiki = shosai({ Jotai = "Taiki" })
		expect(taiki.jotai).toBe("待機")
		expect(taiki.fuda).toBe(nil)
		-- 部隊が全滅した後の人物は、部隊を失った上忍と同じ書き方
		local nashi = ButaiJotai.joninShosaiOf(
			ButaiJotai.joninShosaiInputOf("KariRei", attributesOf({ DisplayName = "令", Health = 300 })) :: ButaiJotai.JoninShosaiInput
		)
		expect(nashi.name).toBe(`{ButaiJotai.CHUMOKU_MARK} 令`)
		expect(nashi.jotai).toBe("待機")
		expect(nashi.shiki).toBe(ButaiJotai.butaiNashiText())
		expect(nashi.fuda).toBe(nil)
	end
)

test(
	"今の言語が en なら、部隊の詳細は英語で出る。名前の Attribute が符号でも今の言語で解く（#392）",
	function()
		Moji.setGengo("en")
		local ok, err = pcall(function()
			local fumoto = Moji.namaeFugo("Shiken.Nai.Fumoto", "峠のふもと")
			expect(ButaiJotai.nameOf("Shubi1", nil, false, "Gate")).toBe("Gate Garrison")
			expect(ButaiJotai.nameOf("F1", nil, true, nil)).toBe("Ambush Unit")
			expect(ButaiJotai.zoenNameOf("Jonin 1")).toBe("Jonin 1's Reinforcements")
			expect(ButaiJotai.goeiNameOf("Rei")).toBe("Rei's Unit")
			expect(ButaiJotai.shubiKyotenOf("Gate Garrison")).toBe("Gate")
			expect(ButaiJotai.shubiKyotenOf("Ambush Unit")).toBe(nil)
			local kosen = ButaiJotai.shosaiOf(input({ jotai = "Kosen", kusen = true }))
			expect(kosen.jotai).toBe("Engaged vs enemy unit")
			expect(kosen.fuda).toBe("At risk")
			expect(kosen.heisu).toBe("Troops 30")
			expect(kosen.shiki).toBe("Morale 50")
			expect(ButaiJotai.shosaiOf(input({ jotai = "Shingun", ikisaki = "Gate" })).jotai).toBe("Advancing → Gate")
			expect(ButaiJotai.shosaiOf(input({ jotai = "Shingun", riyu = "Koryaku", mokuhyo = "Gate" })).jotai).toBe(
				"Attacking → Gate"
			)
			expect(ButaiJotai.shosaiOf(input({ riyu = "Senryoku" })).jotai).toBe("Holding (too few troops)")
			-- 拠点の守備の部隊が担当の拠点を守るだけなら 2 行目を出さず、ほかの拠点なら守る拠点を添える
			expect(ButaiJotai.shosaiOf(input({ name = "Gate Garrison", riyu = "Shubi", mokuhyo = "Gate" })).jotai).toBe(
				nil
			)
			expect(ButaiJotai.shosaiOf(input({ name = "Gate Garrison", riyu = "Shubi", mokuhyo = "Ford" })).jotai).toBe(
				"Garrisoning Ford"
			)
			-- 2 行目が軍団の状態を書いていれば、同じ状態の札を出さない（文の書き出しでなく、書いた状態のコードで決める）
			local saihen = ButaiJotai.shosaiOf(input({
				joninHealth = 100,
				riyu = "Saihen",
				gundan = { yobihei = 10, jotai = "Saihen", saki = "Gate", butai = "Mikata1" },
			}))
			expect(saihen.jotai).toBe("Regrouping at Gate")
			expect(saihen.fuda).toBe(nil)
			-- Attribute の名前（DisplayName・Ikisaki・Mokuhyo・交戦の相手）は、符号でも今の言語の名前で読む
			local atai: { [string]: any } = {
				Jotai = "Shingun",
				DisplayName = ButaiJotai.nameFugoOf("Shubi1", nil, false, fumoto),
				Ikisaki = fumoto,
				Heisu = 12,
				Shiki = 40,
			}
			local yonda = ButaiJotai.shosaiInputOf("Shubi1", function(name: string): any
				return atai[name]
			end, nil, nil, 0)
			assert(yonda, "input")
			expect(yonda.name).toBe("峠のふもと Garrison")
			expect(yonda.ikisaki).toBe("峠のふもと")
		end)
		-- ほかの spec は既定の ja で走る
		Moji.setGengo(Moji.KITEI)
		if not ok then
			error(err, 0)
		end
	end
)

test(
	"部隊の表示名の符号は、日本語では今までの名前と同じになる（サーバーが送る口。#392）",
	function()
		expect(Moji.toku(ButaiJotai.nameFugoOf("Shubi1", nil, false, "峠のふもと"))).toBe(
			"峠のふもとの守備"
		)
		expect(Moji.toku(ButaiJotai.nameFugoOf("F1", nil, true, nil))).toBe("伏兵部隊")
		expect(ButaiJotai.nameFugoOf("Mikata1", "試験の上忍3", false, "門前")).toBe("試験の上忍3")
		expect(ButaiJotai.nameFugoOf("Tsuika1", nil, false, nil)).toBe("Tsuika1")
		expect(Moji.toku(ButaiJotai.zoenNameFugoOf("上忍1"))).toBe(ButaiJotai.zoenNameOf("上忍1"))
		expect(ButaiJotai.zoenNameOf("上忍1")).toBe("上忍1の増援")
		expect(Moji.toku(ButaiJotai.goeiNameFugoOf("令"))).toBe("令の隊")
	end
)
