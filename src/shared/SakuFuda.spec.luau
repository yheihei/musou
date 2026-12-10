--!strict
local Dankai = require("./Dankai")
local MojiHyo = require("./MojiHyo")
local MojiHyoHud = require("./MojiHyoHud")
local SakuFuda = require("./SakuFuda")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local STAGE_ID = "Iga4"

-- 伊賀4 の策 5 つの札（日本語と英語。見出しと変わったことの 1 行）。四方の灯は失敗しない
local KITAI: { [string]: { seiko: { string }, shippai: { string }? } } = {
	Monomi = {
		seiko = {
			"物見 成功",
			"祭壇へ来る鉄砲隊が 1 つ減る",
			"Lookouts: Success",
			"Fewer guns at the altar",
		},
		shippai = {
			"物見 失敗",
			"雨乞いがばれ、祭壇へ鉄砲隊が来る",
			"Lookouts: Failed",
			"Ritual spotted: guns head to altar",
		},
	},
	Yodo = {
		seiko = {
			"陽動 成功",
			"尾根の鉄砲が祭壇へ向かない",
			"Diversion: Success",
			"No ridge guns at the altar",
		},
		shippai = {
			"陽動 失敗",
			"尾根の鉄砲隊が祭壇へ来る",
			"Diversion: Failed",
			"Ridge guns head to the altar",
		},
	},
	Kayaku = {
		seiko = {
			"火薬 成功",
			"鉄砲の込め直しが遅くなる",
			"Powder: Success",
			"Their guns reload slower",
		},
		shippai = { "火薬 失敗", "灯を守る時が長くなる", "Powder: Failed", "Lamps take longer to guard" },
	},
	Tomoshibi = {
		seiko = {
			"四方の灯 成功",
			"雨乞いの祈りが始まる",
			"Altar Lamps: Success",
			"The rain prayer begins",
		},
	},
	Inori = {
		seiko = {
			"最後の祈り 成功",
			"雨で鉄砲が止まる",
			"Final Prayer: Success",
			"Rain stops their guns",
		},
		shippai = {
			"最後の祈り 失敗",
			"雨は来ず、鉄砲が三段撃ちに",
			"Final Prayer: Failed",
			"No rain: three-rank volleys",
		},
	},
}

-- 札の幅（知らせの枠 320 から帯と余白を引いた 294 と、狭いタッチの配置の 260 の小さいほう。docs/i18n/hud.md）
local HABA = 260

-- 14px の文の幅の見積もり。英語は MojiHyoIga4.spec と同じ GothamSSm の Heavy の字の幅（下の文は細い字なので多めに出る）、
-- 日本語などの全角は 1 字 14px
local HOSOI = "iljtfrI.,/:;'()-!|"
local function haba14(bun: string): number
	local haba = 0
	for _, code in utf8.codes(bun) do
		local ji = utf8.char(code)
		if code > 127 then
			haba += 24
		elseif ji == " " then
			haba += 12.0
		elseif string.find(HOSOI, ji, 1, true) then
			haba += 7.4
		elseif string.match(ji, "[%u%d&mw]") then
			haba += 15.6
		else
			haba += 11.9
		end
	end
	return haba * 14 / 24
end

-- 策を全部成功させた回（Iga4.spec の seikoNoKai と同じ）
local function seikoNoKai(): Dankai.State
	local state = Dankai.new(STAGE_ID) :: Dankai.State
	Dankai.susumu(state, false, 1000)
	for _, id in { "SekiJin", "MonomiNishi", "NakaHayashi", "HigashiSawa", "OneGuchi", "KuraNishi", "KuraHigashi" } do
		Dankai.seiatsu(state, id)
	end
	Dankai.susumu(state, false, 1001)
	for _, id in { "TomoshibiKita", "TomoshibiHigashi", "TomoshibiMinami", "TomoshibiNishi" } do
		Dankai.hataraita(state, id)
	end
	Dankai.susumu(state, false, 1050)
	Dankai.susumu(state, false, 1080)
	return state
end

test(
	"伊賀4 の策 5 つだけが札の欄を持ち、成功と失敗の札の文は日本語と英語で、14px で札の幅に入る（#472）",
	function()
		local kazu = 0
		for _, dan in (Dankai.get(STAGE_ID) :: Dankai.Teigi).dan do
			local kitai = KITAI[dan.id]
			expect(`{dan.id} {dan.sakuFuda ~= nil}`).toBe(`{dan.id} {kitai ~= nil}`)
			if not kitai then
				continue
			end
			kazu += 1
			-- 変わったことの 1 行の中身は見返りの 1 行と同じ段の欄で持つ（見返りのある段だけが札を持つ）
			expect(dan.mikaeri ~= nil).toBe(true)
			for _, kekka in { "Seiko", "Shippai" } :: { Dankai.SakuKekka } do
				local gyo = if kekka == "Seiko" then kitai.seiko else kitai.shippai
				local ja = SakuFuda.fudaOf(STAGE_ID, dan.id, kekka, "ja")
				local en = SakuFuda.fudaOf(STAGE_ID, dan.id, kekka, "en")
				if not gyo then
					expect(ja).toBe(nil)
					expect(en).toBe(nil)
					continue
				end
				local fudaJa = ja :: SakuFuda.Fuda
				local fudaEn = en :: SakuFuda.Fuda
				expect({ fudaJa.midashi, fudaJa.bun, fudaEn.midashi, fudaEn.bun }).toEqual(gyo)
				expect(fudaJa.seiko).toBe(kekka == "Seiko")
				for _, bun in gyo do
					if haba14(bun) > HABA then
						error(`{dan.id} {kekka} の「{bun}」は 14px で約 {math.round(haba14(bun))}px`, 0)
					end
				end
				for _, bun in { gyo[3], gyo[4] } do
					expect(string.match(bun, "^[\32-\126]+$") ~= nil).toBe(true)
				end
			end
		end
		expect(kazu).toBe(5)
		-- 表の札の行は、どれも段の欄か見出しの 2 行から引かれる（余りが無い）
		local hyo = 0
		for _, gyo in MojiHyoHud do
			if string.match(gyo[1], "^Dankai%.Saku%.") or string.match(gyo[1], "^Dankai%..+%.Saku") then
				hyo += 1
				expect(MojiHyo.en[gyo[1]] ~= nil).toBe(true)
			end
		end
		expect(hyo).toBe(2 + 5 + 5 + 4)
	end
)

test(
	"伊賀1〜3 の段は札の欄を持たず、済んでも Attribute の値は空のまま（変わらない）",
	function()
		for _, stageId in { "Iga1", "Iga2Shin", "Iga3" } do
			local teigi = Dankai.get(stageId)
			for _, dan in (if teigi then teigi.dan else nil) or {} do
				expect(`{stageId} {dan.id} {dan.sakuFuda ~= nil}`).toBe(`{stageId} {dan.id} false`)
				expect(SakuFuda.fudaOf(stageId, dan.id, "Seiko", "ja")).toBe(nil)
			end
			if teigi then
				local state = Dankai.new(stageId) :: Dankai.State
				for _ = 1, #teigi.dan do
					Dankai.tobasu(state)
				end
				expect(SakuFuda.textOf(state)).toBe("")
			end
		end
		expect(SakuFuda.fudaOf("Iga4", "Chakujin", "Seiko", "ja")).toBe(nil)
		expect(SakuFuda.fudaOf("Nai", "Monomi", "Seiko", "ja")).toBe(nil)
	end
)

test(
	"Attribute の値は済んだ札の段を段の順に並べ、成否は段の済み方（四方の灯はいつも成功）",
	function()
		local state = Dankai.new(STAGE_ID) :: Dankai.State
		expect(SakuFuda.textOf(state)).toBe("")
		-- 着陣は札の段でない
		Dankai.tobasu(state)
		expect(SakuFuda.textOf(state)).toBe("")
		Dankai.tobasu(state, true)
		expect(SakuFuda.textOf(state)).toBe("Iga4|Monomi:Shippai")
		Dankai.tobasu(state)
		Dankai.tobasu(state, true)
		-- 四方の灯は失敗しない段なので、失敗として飛ばしても成功
		Dankai.tobasu(state, true)
		expect(SakuFuda.textOf(state)).toBe("Iga4|Monomi:Shippai,Yodo:Seiko,Kayaku:Shippai,Tomoshibi:Seiko")
		Dankai.tobasu(state, true)
		expect(SakuFuda.textOf(state)).toBe(
			"Iga4|Monomi:Shippai,Yodo:Seiko,Kayaku:Shippai,Tomoshibi:Seiko,Inori:Shippai"
		)
		-- ふだんの進み方（全部成功）でも同じ形
		expect(SakuFuda.textOf(seikoNoKai())).toBe(
			"Iga4|Monomi:Seiko,Yodo:Seiko,Kayaku:Seiko,Tomoshibi:Seiko,Inori:Seiko"
		)
	end
)

test(
	"前に見た値から増えた段だけを、段の順に返す（1 回で 2 つ済んでも落とさない）",
	function()
		local function na(list: { SakuFuda.Sunda }): string
			local kumi: { string } = {}
			for _, each in list do
				table.insert(kumi, `{each.stageId}.{each.dan}:{each.kekka}`)
			end
			return table.concat(kumi, ",")
		end
		expect(na(SakuFuda.atarashiOf("", "Iga4|Monomi:Seiko"))).toBe("Iga4.Monomi:Seiko")
		expect(na(SakuFuda.atarashiOf(nil, "Iga4|Monomi:Seiko"))).toBe("Iga4.Monomi:Seiko")
		expect(na(SakuFuda.atarashiOf("Iga4|Monomi:Seiko", "Iga4|Monomi:Seiko,Yodo:Shippai"))).toBe("Iga4.Yodo:Shippai")
		-- 番の前に条件が済んでいた段が、同じ評価で続けて済んだ
		expect(na(SakuFuda.atarashiOf("Iga4|Monomi:Seiko", "Iga4|Monomi:Seiko,Yodo:Seiko,Kayaku:Seiko"))).toBe(
			"Iga4.Yodo:Seiko,Iga4.Kayaku:Seiko"
		)
		-- 変わらない・空へ戻った（次の出撃）・形の違う値は何も出さない
		expect(na(SakuFuda.atarashiOf("Iga4|Monomi:Seiko", "Iga4|Monomi:Seiko"))).toBe("")
		expect(na(SakuFuda.atarashiOf("Iga4|Monomi:Seiko", ""))).toBe("")
		expect(na(SakuFuda.atarashiOf("", "x"))).toBe("")
		expect(na(SakuFuda.atarashiOf("", 3))).toBe("")
		-- 別のステージの値へ替わったら、今の値の段は全部新しい
		expect(na(SakuFuda.atarashiOf("Iga9|Monomi:Seiko", "Iga4|Monomi:Shippai"))).toBe("Iga4.Monomi:Shippai")
	end
)
