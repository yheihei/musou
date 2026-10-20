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

local BattleStatus = require("./BattleStatus")

-- 詳細の行の幅（MinimapController の SHOSAI_WIDTH 200 から左右の余白 6 を引いた幅）と札の幅（FUDA_WIDTH 64 から余裕 4）
local SHOSAI_ROW_WIDTH = 188
local FUDA_TEXT_WIDTH = 60
local SHOSAI_TEXT_SIZE = 14

test("帳簿の戦闘では、兵数の行に軍団の予備兵を添える", function()
	local text = ButaiJotai.shosaiOf(input({ heisu = 30, gundan = { yobihei = 60, jotai = "Kenzai" } }))
	expect(text.heisu).toBe("兵 30 ・ 予備 60")
	-- 健在の軍団は札を出さない
	expect(text.fuda).toBe(nil)
	expect(text.fudaKind).toBe(nil)
end)

test("帳簿の戦闘の交戦中は、相手の兵数を省いて予備兵を書く", function()
	local text = ButaiJotai.shosaiOf(input({
		jotai = "Kosen",
		aite = "敵の部隊",
		aiteHeisu = 25,
		heisu = 22,
		kijun = 30,
		gundan = { yobihei = 60, jotai = "Kenzai" },
	}))
	expect(text.heisu).toBe("兵 30→22 ・ 予備 60")
	-- 帳簿の無い戦いでは今までどおり
	local plain =
		ButaiJotai.shosaiOf(input({ jotai = "Kosen", aite = "敵の部隊", aiteHeisu = 25, heisu = 22, kijun = 30 }))
	expect(plain.heisu).toBe("兵 30→22  敵兵 25")
end)

-- 上忍が率いる部隊の様子（上忍の体力 600/600）
local function hikiiru(over: { [string]: any }): ButaiJotai.ShosaiInput
	local merged: { [string]: any } = { joninHealth = 600, joninMaxHealth = 600 }
	for key, value in over do
		merged[key] = value
	end
	return input(merged)
end

test(
	"健在でない軍団の状態は名前の行の札に出し、苦戦と交戦終了の札を先に出す",
	function()
		local saihen = ButaiJotai.shosaiOf(hikiiru({ gundan = { yobihei = 40, jotai = "Saihen" } }))
		expect(saihen.fuda).toBe("再編中")
		expect(saihen.fudaKind).toBe("Gundan")
		local kusen = ButaiJotai.shosaiOf(hikiiru({ kusen = true, gundan = { yobihei = 40, jotai = "Saihen" } }))
		expect(kusen.fuda).toBe(ButaiJotai.KUSEN)
		expect(kusen.fudaKind).toBe("Kusen")
		local owari = ButaiJotai.shosaiOf(input({ owari = true, gundan = { yobihei = 40, jotai = "Saikimachi" } }))
		expect(owari.fudaKind).toBe("Owari")
		-- 知らないコードは札を出さない
		expect(ButaiJotai.shosaiOf(hikiiru({ gundan = { yobihei = 1, jotai = "Nazo" } })).fuda).toBe(nil)
	end
)

test(
	"上忍の率いない部隊（撃破の後に残った部隊・伏兵部隊）には、上忍の状態（再起待ち・退場）の札だけを出す",
	function()
		for _, jotai in { "Kikan", "KikanFuno", "Saihen", "Bobi", "SaihenChudan" } do
			expect(ButaiJotai.shosaiOf(input({ gundan = { yobihei = 40, jotai = jotai } })).fuda).toBe(nil)
			expect(ButaiJotai.shosaiOf(hikiiru({ gundan = { yobihei = 40, jotai = jotai } })).fuda).toBe(
				ButaiJotai.GUNDAN_JOTAI[jotai]
			)
		end
		expect(ButaiJotai.shosaiOf(input({ gundan = { yobihei = 40, jotai = "Saikimachi" } })).fuda).toBe(
			"再起待ち"
		)
		expect(ButaiJotai.shosaiOf(input({ fukuhei = true, gundan = { yobihei = 0, jotai = "Taijo" } })).fuda).toBe(
			"退場"
		)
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
		expect(taiki.fuda).toBe("再編中")
		local shingun = ButaiJotai.shosaiOf(hikiiru({
			jotai = "Shingun",
			riyu = "Saihen",
			ikisaki = "門前",
			gundan = { yobihei = 50, jotai = "Saihen", saki = "門前" },
		}))
		expect(shingun.jotai).toBe("再編 → 門前")
		-- 交戦と交戦の順番待ちは先に出す
		local kosen = ButaiJotai.shosaiOf(hikiiru({
			jotai = "Kosen",
			aite = "敵の部隊",
			gundan = { yobihei = 50, jotai = "Saihen", saki = "門前" },
		}))
		expect(kosen.jotai).toBe("交戦 vs 敵の部隊")
		local junban = ButaiJotai.shosaiOf(
			hikiiru({ junban = true, gundan = { yobihei = 50, jotai = "Saihen", saki = "門前" } })
		)
		expect(junban.jotai).toBe("待機（交戦の順番待ち）")
		-- 帳簿の様子が無いときの理由のコードだけでも、差し替えとは書かない
		expect(ButaiJotai.shosaiOf(input({ riyu = "Saihen" })).jotai).toBe("待機（再編中）")
		expect(ButaiJotai.shosaiOf(input({ jotai = "Shingun", riyu = "Saihen", mokuhyo = "門前" })).jotai).toBe(
			"再編 → 門前"
		)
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
			gundan = { yobihei = 40, jotai = "SaihenChudan", chudan = "Soshitsu", saki = "竹林" },
		}))
		expect(moving.fuda).toBe("再編中断")
		expect(moving.jotai).toBe("拠点喪失 → 竹林")
		expect(moving.heisu).toBe("兵 30 ・ 予備 40")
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
			maxHealth = 600,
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
			maxHealth = 600,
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
			maxHealth = 600,
			gundan = { yobihei = 55, jotai = "Saihen", saki = "門前" },
		})
		expect(saihen.jotai).toBe("再編中（門前）")
		-- 挑発と判断の停止は先に出す
		local chohatsu = ButaiJotai.joninShosaiOf({
			name = "試験の上忍3",
			jotai = "Chohatsu",
			riyu = "Chohatsu",
			health = 600,
			maxHealth = 600,
			gundan = { yobihei = 55, jotai = "SaihenChudan", chudan = "Kiken" },
		})
		expect(chohatsu.jotai).toBe("挑発に乗った")
		local teishi = ButaiJotai.joninShosaiOf({
			name = "試験の上忍3",
			jotai = "Taiki",
			riyu = "Teishi",
			health = 600,
			maxHealth = 600,
			gundan = { yobihei = 55, jotai = "SaihenChudan", chudan = "Kiken" },
		})
		expect(teishi.jotai).toBe("待機（停止中）")
	end
)

test(
	"再起待ちで予備兵が無ければ、残った部隊の兵数の行に「予備兵なし」と書く。体力が減っただけの上忍を回復待ちと書かない",
	function()
		local nashi = ButaiJotai.shosaiOf(input({ gundan = { yobihei = 0, jotai = "Saikimachi", riyu = "NoYobihei" } }))
		expect(nashi.fuda).toBe("再起待ち")
		expect(nashi.heisu).toBe("兵 30 ・ 予備兵なし")
		local kosen = ButaiJotai.shosaiOf(input({
			jotai = "Kosen",
			aite = "敵の部隊",
			heisu = 22,
			kijun = 30,
			gundan = { yobihei = 0, jotai = "Saikimachi", riyu = "NoYobihei" },
		}))
		expect(kosen.heisu).toBe("兵 30→22 ・ 予備兵なし")
		-- 予備兵があれば今までどおり
		expect(ButaiJotai.shosaiOf(input({ gundan = { yobihei = 20, jotai = "Saikimachi" } })).heisu).toBe(
			"兵 30 ・ 予備 20"
		)
		local params = table.clone(Config.Minimap)
		params.JoninHealthLow = 0.5
		local low = ButaiJotai.shosaiOf(
			input({ joninHealth = 100, joninMaxHealth = 600, gundan = { yobihei = 40, jotai = "Kenzai" } }),
			params
		)
		local lone = ButaiJotai.joninShosaiOf({
			name = "試験の上忍3",
			jotai = "Bobi",
			ikisaki = "門前",
			health = 100,
			maxHealth = 600,
			gundan = { yobihei = 0, jotai = "Bobi", saki = "門前" },
		}, params)
		for _, text in { low, lone } do
			for _, line in { text.fuda or "", text.jotai, text.heisu, text.shiki } do
				if string.find(line, "回復", 1, true) then
					error(`体力が減っただけで「{line}」と書いた`)
				end
			end
		end
		expect(lone.shiki).toBe("上忍 100/600 低下")
		expect(lone.jotai).toBe("防備（門前）")
	end
)

test("帳簿の無い戦いでは、兵数の行と札は今までどおり", function()
	local text = ButaiJotai.shosaiOf(input({ heisu = 30 }))
	expect(text.heisu).toBe("兵 30")
	expect(text.fuda).toBe(nil)
	expect(text.fudaKind).toBe(nil)
	local kusen = ButaiJotai.shosaiOf(input({ kusen = true }))
	expect(kusen.fudaKind).toBe("Kusen")
end)

test("部隊を失った上忍の詳細も、帳簿の戦闘では予備兵と軍団の状態を出す", function()
	local text = ButaiJotai.joninShosaiOf({
		name = "試験の上忍3",
		jotai = "Gouryu",
		ikisaki = "門前",
		health = 540,
		maxHealth = 540,
		gundan = { yobihei = 60, jotai = "Kikan" },
	})
	expect(text.heisu).toBe("部隊なし ・ 予備 60")
	expect(text.fuda).toBe("帰還")
	expect(text.fudaKind).toBe("Gundan")
	local plain = ButaiJotai.joninShosaiOf({ name = "試験の上忍3", health = 540, maxHealth = 540 })
	expect(plain.heisu).toBe("部隊なし")
	expect(plain.fuda).toBe(nil)
end)

test("軍団の状態の札は、健在以外の7つの状態の文で、札の幅に入る", function()
	expect(ButaiJotai.GUNDAN_JOTAI.Kikan).toBe("帰還")
	expect(ButaiJotai.GUNDAN_JOTAI.KikanFuno).toBe("帰還不能")
	expect(ButaiJotai.GUNDAN_JOTAI.Saihen).toBe("再編中")
	expect(ButaiJotai.GUNDAN_JOTAI.Bobi).toBe("防備")
	expect(ButaiJotai.GUNDAN_JOTAI.SaihenChudan).toBe("再編中断")
	expect(ButaiJotai.GUNDAN_JOTAI.Saikimachi).toBe("再起待ち")
	expect(ButaiJotai.GUNDAN_JOTAI.Taijo).toBe("退場")
	expect(ButaiJotai.GUNDAN_JOTAI.Kenzai).toBe(nil)
	for _, text in ButaiJotai.GUNDAN_JOTAI do
		if BattleStatus.textWidth(text, SHOSAI_TEXT_SIZE) > FUDA_TEXT_WIDTH then
			error(`札「{text}」が札の幅に入らない`)
		end
	end
end)

test("予備兵を添えた兵数の行は、4桁の予備兵でも詳細の幅に入る", function()
	for _, text in
		{
			ButaiJotai.shosaiOf(input({ heisu = 60, gundan = { yobihei = 9999, jotai = "Kenzai" } })).heisu,
			ButaiJotai.shosaiOf(input({
				jotai = "Kosen",
				heisu = 59,
				kijun = 60,
				aite = "敵",
				aiteHeisu = 60,
				gundan = { yobihei = 9999, jotai = "Kenzai" },
			})).heisu,
			ButaiJotai.joninShosaiOf({
				name = "上忍",
				health = 1,
				maxHealth = 1,
				gundan = { yobihei = 9999, jotai = "Bobi" },
			}).heisu,
		}
	do
		if BattleStatus.textWidth(text, SHOSAI_TEXT_SIZE) > SHOSAI_ROW_WIDTH then
			error(`「{text}」が詳細の幅に入らない`)
		end
	end
end)

test(
	"再編中・再編中断の2行目と予備兵なしの兵数の行は、伊賀1・軍団の帳簿のどの拠点の名前でも詳細の幅に入る",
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
		table.insert(
			texts,
			ButaiJotai.shosaiOf(input({
				jotai = "Kosen",
				heisu = 59,
				kijun = 60,
				aite = "敵",
				gundan = { yobihei = 0, jotai = "Saikimachi", riyu = "NoYobihei" },
			})).heisu
		)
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
