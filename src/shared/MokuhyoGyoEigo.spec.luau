--!strict
-- 上の目標の行（MokuhyoGyoController）に出す英語の目標が、いちばん狭いスマホ（560×320）でも 1 行に入る長さかを見張る（#479）。
-- 決まりは GothamBold 18px（頭の「◆ 」込み）で 280px 以内（docs/i18n/hud.md）。行の字はタッチの配置で縮んでも実際の大きさで
-- 18px より小さくせず、560×320 の行の実際の幅が 280px なので、これを超える文ははみ出す。
--
-- 幅は Lune で測れないので、字の種類ごとの幅（hud.md の伊賀2 の決まり。MojiHyoIga4.spec の haba14 と同じ。24px で空白 12.0・
-- 細い字 7.4・大文字と数字と & と m w 15.6・ほかの小文字 11.9）で見積もる。2026-12-10 の Studio の TextService で測った 17 本
-- （「◆ 」込み）と比べると、見積もりとの差は -20〜+19px。足す SHIRUSHI は、測って 280px 以内だった一番長い
-- "Defeat Ganzi in the Inner Bailey!"（276px、見積もり 269.5）が通り、測って超えた一番短い "Advance through Gate 2 to Fort 5!"
-- （289px、見積もり 285.2）が落ちる値にした。見積もりがぎりぎりの文は、Studio で測って確かめる
local MojiHyo = require("./MojiHyo")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 18px の時の、頭の「◆ 」の分（見積もりの差を含めた合わせ値）
local SHIRUSHI = 5
-- 560×320 での行の実際の幅（px）
local HABA = 280

local HOSOI = "iljtfrI.,/:;'()-!|"
-- 文 bun を 18px で 1 行に書いた幅の見積もり（「◆ 」込み）
local function haba18(bun: string): number
	local haba = 0
	for index = 1, #bun do
		local ji = string.sub(bun, index, index)
		if ji == " " then
			haba += 12.0
		elseif string.find(HOSOI, ji, 1, true) then
			haba += 7.4
		elseif string.match(ji, "[%u%d&mw]") then
			haba += 15.6
		else
			haba += 11.9
		end
	end
	return haba * 18 / 24 + SHIRUSHI
end

-- 目標の行に出る文のキーか（段の指示 Serifu.Dankai* と、目標の指示 Serifu.*Mokuhyo*）。差込のある文は除く
local function mokuhyoKa(key: string, eigo: string): boolean
	if string.find(eigo, "{", 1, true) then
		return false
	end
	return string.match(key, "^Serifu%.Dankai") ~= nil or string.match(key, "^Serifu%.%w*Mokuhyo%w*$") ~= nil
end

test("英語の目標は、目標の行の 18px（「◆ 」込み）で 280px 以内の見積もり", function()
	local kazu = 0
	for key, eigo in MojiHyo.en do
		if mokuhyoKa(key, eigo) then
			kazu += 1
			if haba18(eigo) > HABA then
				error(
					`{key} の英語「{eigo}」は 18px で約 {math.round(haba18(eigo))}px（{HABA}px を超える）`,
					0
				)
			end
		end
	end
	-- 伊賀1〜4 の段の指示と目標の指示を見ている（キーの形が変わって 0 本にならない）
	expect(kazu >= 30).toBe(true)
end)

test(
	"見積もりは Studio で測った値と合う（280px を超えた前の文は落ち、入った文は通る）",
	function()
		-- #479 の前の英語。Studio の TextService で 18px・「◆ 」込み 289〜342px
		for _, bun in
			{
				"Allied Base: defeat Sakuya and Kohaku!",
				"Advance through Gate 2 to Fort 5!",
				"Defeat Ganzi and 2 Jonin. Save Yui!",
				"Advance through Gate 3 to Fort 7!",
				"Defeat Ganzi, Sakuya, and Kohaku!",
				"Capture Forts 9 & 10. Save Shion & Anne!",
				"Hurry to the Escape Point via Gate 6!",
				"Shield Ganzi from Magoichi's shots!",
				"Capture Ridge Fort and East Foothill!",
				"Capture Norito Camp & the Gun Tower!",
				"To the Scroll Storehouse! Stop Kohaku!",
				"Grove & Creek: defeat Oto and Uka!",
				"Capture West, Front, and East Baileys!",
				"Guard the Ram. Take 2 Second Baileys!",
			}
		do
			if haba18(bun) <= HABA then
				error(`前の「{bun}」が {HABA}px 以内の見積もり（約 {math.round(haba18(bun))}px）`, 0)
			end
		end
		-- 測って 280px 以内だった文（254・265・276px）
		for _, bun in
			{ "Escape through the last gate!", "Defeat Benten at Norito Camp!", "Defeat Ganzi in the Inner Bailey!" }
		do
			expect(haba18(bun) <= HABA).toBe(true)
		end
	end
)
