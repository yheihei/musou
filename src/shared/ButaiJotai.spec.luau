--!strict
local ButaiJotai = require("./ButaiJotai")
local Config = require("./Config")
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

local BattleStatus = require("./BattleStatus")

-- 詳細の行の幅（MinimapController の SHOSAI_WIDTH 200 から、左右の余白 HudKankaku.SemaiWakuYoko を引いた幅）と
-- 札の幅（FUDA_WIDTH 64 から余裕 4）
local FUDA_TEXT_WIDTH = 60
local SHOSAI_TEXT_SIZE = 14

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

-- 兵力の行と軍団の帳簿（#119 の PM判断 2026-10-22 15:54 の確認条件）。帳簿（Gundan）を動かし、GundanService の
-- setGundanAttributes と同じ値を部隊と上忍の Configuration に書いて、MinimapController と同じ読み方で詳細を求める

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
