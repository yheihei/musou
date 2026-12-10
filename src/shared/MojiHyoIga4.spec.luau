--!strict
-- 伊賀4「雑賀の山の決戦」（Iga4）の段の指示（目標の行・知らせの並びに残す今の段の目標）が、文の表（MojiHyoHud）にあるかを
-- 見張る（#416。形は MojiHyoIga2.spec の伊賀2 と同じ）。英語は、知らせの並びの見出し（1 行・下限 14px）に入る見込みの長さ
-- （docs/i18n/hud.md の「段階の目標（伊賀4）」の見積もりの決まり）。場所と人の名前は名前の表（MojiHyoNames）の英語にそろえる
local ButaiJotai = require("./ButaiJotai")
local Characters = require("./Characters")
local Dankai = require("./Dankai")
local GundanNotice = require("./GundanNotice")
local Haichi = require("./Haichi")
local Jonin = require("./Jonin")
local KyotenKiki = require("./KyotenKiki")
local Kyuchi = require("./Kyuchi")
local Moji = require("./Moji")
local MojiHyo = require("./MojiHyo")
local MojiHyoHud = require("./MojiHyoHud")
local Serifu = require("./Serifu")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local STAGE = "Iga4"

-- 段の指示の英語。1〜8 段は DankaiIga4*、9 段から後は Iga4*Mokuhyo（#415）
local EIGO: { [string]: string } = {
	DankaiIga4Chakujin = "Capture the Barrier Camp!",
	DankaiIga4Monomi = "Take the 3 lookouts watching the altar!",
	DankaiIga4Yodo = "Capture the Ridge Mouth!",
	DankaiIga4Kayaku = "Capture 2 Powder Stores!",
	DankaiIga4Tomoshibi = "Protect the 4 Altar Lamps!",
	DankaiIga4Inori = "Shield Ganzi from Magoichi!",
	DankaiIga4Uchu = "Break 3 Fences on the plain!",
	DankaiIga4Yamazeme = "Take Ridge Fort, East Foothill!",
	DankaiIga4Benten = "Defeat Benten at Norito Camp!",
	DankaiIga4Chufuku = "Take Norito Camp, Gun Tower!",
	Iga4Dan9Mokuhyo = "Scroll Storehouse: stop Kohaku!",
	Iga4TsuigekiMokuhyo = "Chase Kohaku!",
	Iga4Dan10Mokuhyo = "Defeat Magoichi!",
}

-- 文の中に出る名前と、名前の表のキー（英語が名前の表と同じ綴りか）
local NAMAE: { [string]: { string } } = {
	DankaiIga4Chakujin = { "Kyoten.Iga4.SekiJin.Name" },
	DankaiIga4Yodo = { "Kyoten.Iga4.OneGuchi.Name" },
	DankaiIga4Inori = { "Character.KariGanziRen.Name", "Character.KariMagoichi.Name" },
	DankaiIga4Yamazeme = { "Kyoten.Iga4.OneToride.Name", "Kyoten.Iga4.HigashiFumoto.Name" },
	DankaiIga4Benten = { "Character.KariBenten.Name", "Kyoten.Iga4.Norito.Name" },
	DankaiIga4Chufuku = { "Kyoten.Iga4.Norito.Name" },
	Iga4Dan9Mokuhyo = { "Kyoten.Iga4.Emakigura.Name", "Character.KariKohakuUra.Name" },
	Iga4TsuigekiMokuhyo = { "Character.KariKohakuUra.Name" },
	Iga4Dan10Mokuhyo = { "Character.KariMagoichi.Name" },
}

-- 見出しの英語の幅の見積もり（docs/i18n/hud.md の伊賀2 の決まり。GothamSSm の Heavy 24px での字の幅: 空白 12.0・細い字 7.4・
-- 大文字と数字と & と m w 15.6・ほかの小文字 11.9）。返すのは下限の 14px の時の px
local HOSOI = "iljtfrI.,/:;'()-!|"
local function haba14(bun: string): number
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
	return haba * 14 / 24
end
-- 一番狭い画面（560×320）の見出しの幅（hud.md）
local MIDASHI_SEMAI = 260

test(
	"伊賀4 の段の指示 13 行は、表の日本語が台詞の定義と 1 文字も違わず、英語が決めた文で、英語の画面で英語に解ける",
	function()
		local dan = (Dankai.get(STAGE) :: Dankai.Teigi).dan
		expect(#dan).toBe(13)
		local kazu = 0
		for _, each in dan do
			local key = Serifu.keyOf(each.mokuhyo)
			local text = Serifu.textOf(each.mokuhyo)
			if text == nil then
				error(`段 {each.id} の指示 {each.mokuhyo} が台詞の定義に無い`, 0)
			end
			if MojiHyo.ja[key] ~= text then
				error(
					`{key} の日本語「{tostring(MojiHyo.ja[key])}」が台詞の定義の「{text}」と違う`,
					0
				)
			end
			local eigo = MojiHyo.en[key]
			expect(eigo).toBe(EIGO[each.mokuhyo])
			-- 印字できる ASCII だけ
			expect(string.match(eigo, "^[\32-\126]+$") ~= nil).toBe(true)
			-- サーバーが目標の文の Attribute に書く値（Serifu.fugoOf）を、受けた画面が今の言語で解く
			local fugo = Serifu.fugoOf(each.mokuhyo) :: string
			expect(Moji.toku(fugo, "ja")).toBe(text)
			expect(Moji.toku(fugo, "en")).toBe(eigo)
			kazu += 1
		end
		expect(kazu).toBe(13)
		-- 表の伊賀4 の 1〜8 段の行は、どれも今の段の表にある（消えた段の行を残さない）
		local atama = "Serifu.DankaiIga4"
		local hyo = 0
		for _, gyo in MojiHyoHud do
			if string.sub(gyo[1], 1, #atama) == atama then
				hyo += 1
			end
		end
		expect(hyo).toBe(10)
	end
)

test(
	"英語の段の指示は、一番狭い画面の見出しにも下限の 14px で 1 行に入る見込みで、名前は名前の表の英語と同じ綴り",
	function()
		for id, eigo in EIGO do
			if haba14(eigo) > MIDASHI_SEMAI then
				error(
					`{id} の英語「{eigo}」は 14px で約 {math.round(haba14(eigo))}px（{MIDASHI_SEMAI}px を超える）`,
					0
				)
			end
		end
		for id, keys in NAMAE do
			for _, key in keys do
				local namae = MojiHyo.en[key]
				if namae == nil or not string.find(EIGO[id], namae, 1, true) then
					error(`{id} の英語「{EIGO[id]}」に名前の表の {key}（{tostring(namae)}）が無い`, 0)
				end
			end
		end
		-- 伊賀2 の一番長い行（hud.md で約 276px と見積もった行）は、この決まりで同じくらいの値になる（決まりの写し間違いを拾う）
		local nagai = haba14("Capture Forts 9 & 10. Save Shion & Anne!")
		expect(nagai > 270 and nagai < 285).toBe(true)
	end
)

-- 英語の画面に出す文 bun に、日本語の字（かな・漢字・全角の記号）と符号が残っていない
local function eigoDake(nani: string, bun: string)
	if #bun == 0 or string.find(bun, "@{", 1, true) then
		error(`{nani} の英語の文「{bun}」が空か、符号が残っている`, 0)
	end
	for _, code in utf8.codes(bun) do
		if
			(code >= 0x3000 and code <= 0x30FF)
			or (code >= 0x3400 and code <= 0x9FFF)
			or (code >= 0xFF00 and code <= 0xFFEF)
		then
			error(`{nani} の英語の文「{bun}」に日本語の字がある`, 0)
		end
	end
end

test(
	"伊賀4 のステージ・拠点（守備の部隊・危機の知らせ）・上忍と首領（増援・軍団の知らせ）・NPC の名前は、英語の画面で日本語の字が残らない",
	function()
		local stage = Stages.get(STAGE) :: Stages.Stage
		local haichi = Haichi.get(STAGE) :: Haichi.Haichi
		eigoDake("ステージの名前", Moji.toku(Moji.namaeFugo(`Stage.{STAGE}.Name`, stage.displayName), "en"))
		expect(#haichi.kyoten).toBe(20)
		Moji.setGengo("en")
		local ok, err = pcall(function()
			for _, kyoten in haichi.kyoten do
				local fugo = Haichi.kyotenFugoOf(kyoten)
				eigoDake(`拠点 {kyoten.id}`, Moji.toku(fugo, "en"))
				eigoDake(
					`拠点 {kyoten.id} の守備`,
					Moji.toku(ButaiJotai.nameFugoOf(`Shubi{kyoten.id}`, nil, false, fugo), "en")
				)
				eigoDake(`拠点 {kyoten.id} の危機`, KyotenKiki.titleOf(Haichi.kyotenNameOf(kyoten)))
			end
			local saki = Haichi.kyotenFugoOf(haichi.kyoten[1])
			for _, entry in Jonin.entriesOf(haichi, stage) do
				local jonin = Jonin.new(entry, { x = 0, z = 0 })
				eigoDake(`上忍 {entry.id}`, Moji.toku(jonin.displayFugo, "en"))
				eigoDake(`上忍 {entry.id} の増援`, Moji.toku(ButaiJotai.zoenNameFugoOf(jonin.displayFugo), "en"))
				for _, kind in GundanNotice.kinds do
					local notice = GundanNotice.yomu({
						kind = kind,
						name = jonin.displayFugo,
						gun = entry.gun,
						yobihei = 12,
						saki = saki,
					})
					eigoDake(`{entry.id} の知らせ {kind}`, GundanNotice.titleOf(notice))
				end
			end
			for _, id in stage.npcs or {} do
				eigoDake(`NPC {id}`, Moji.toku(Characters.nameFugoOf(id), "en"))
			end
		end)
		Moji.setGengo(Moji.KITEI)
		if not ok then
			error(err, 0)
		end
	end
)

test(
	"伊賀4 の窮地（#407）の目標の文・知らせ・不覚とお礼の台詞は、英語の画面で日本語の字が残らず、日本語の画面は前の文のまま（#462）",
	function()
		local stage = Stages.get(STAGE) :: Stages.Stage
		local haichi = Haichi.get(STAGE) :: Haichi.Haichi
		local kyuchi = (Dankai.get(STAGE) :: Dankai.Teigi).kyuchi or {}
		expect(#kyuchi).toBe(5)
		local jonin: { [string]: Jonin.Jonin } = {}
		for _, entry in Jonin.entriesOf(haichi, stage) do
			jonin[entry.id] = Jonin.new(entry, { x = 0, z = 0 })
		end
		-- 囲まれうる将（行の kouho。並べた順）
		local sho: { string } = {}
		for _, wana in kyuchi do
			for _, id in wana.aite.kouho or {} do
				if not jonin[id] then
					error(`窮地 {wana.id} の相手 {id} が伊賀4 の上忍に無い`, 0)
				end
				if not table.find(sho, id) then
					table.insert(sho, id)
				end
				-- 不覚の台詞とお礼の台詞は表の英語で出る
				for nani, serifu in { Fukaku = Kyuchi.fukakuOf(id, wana.mitame), Orei = Kyuchi.oreiOf(id) } do
					if not serifu then
						error(`窮地 {wana.id} の {id} の {nani} の台詞が無い`, 0)
					end
					local text = Serifu.textOf(serifu.id) :: string
					expect(Serifu.hyojiOf(serifu.id, text, "ja")).toBe(text)
					eigoDake(`窮地 {wana.id} の {id} の {nani}`, Serifu.hyojiOf(serifu.id, text, "en"))
				end
			end
		end
		expect(#sho).toBe(6)
		-- 1〜3 人（同時の上限）の並びすべて
		local kumi: { { string } } = {}
		local function tsukuru(mae: { string })
			if #mae > 0 then
				table.insert(kumi, mae)
			end
			if #mae == 3 then
				return
			end
			for _, id in sho do
				if not table.find(mae, id) then
					local tsugi = table.clone(mae)
					table.insert(tsugi, id)
					tsukuru(tsugi)
				end
			end
		end
		tsukuru({})
		expect(#kumi).toBe(6 + 30 + 120)
		for _, ids in kumi do
			local fugo: { string } = {}
			local namae: { string } = {}
			for _, id in ids do
				table.insert(fugo, jonin[id].displayFugo)
				table.insert(namae, jonin[id].displayName)
			end
			local bun = Kyuchi.mokuhyoFugoOf(fugo) :: string
			local nani = `窮地の目標 {table.concat(ids, "+")}`
			-- 日本語は、名前の文で組んでいた前の目標の文と 1 文字も違わない
			expect(Moji.toku(bun, "ja")).toBe(`{GundanNotice.matomeNameOf(namae)}を救え！`)
			local eigo = Moji.toku(bun, "en")
			eigoDake(nani, eigo)
			if haba14(eigo) > MIDASHI_SEMAI then
				error(`{nani} の英語「{eigo}」は 14px で約 {math.round(haba14(eigo))}px`, 0)
			end
		end
		Moji.setGengo("en")
		local ok, err = pcall(function()
			for _, ids in kumi do
				local fugo: { string } = {}
				for _, id in ids do
					table.insert(fugo, jonin[id].displayFugo)
				end
				for _, kind in { "Kyuchi", "Utareta" } :: { GundanNotice.Kind } do
					local notice = GundanNotice.yomu({
						kind = kind,
						name = if kind == "Kyuchi"
							then GundanNotice.kyuchiNameFugoOf(fugo)
							else GundanNotice.matomeNameFugoOf(fugo),
						gun = "Mikatagun",
						yobihei = 0,
						id = table.concat(ids, "+"),
						ninzu = #ids,
					})
					eigoDake(`{table.concat(ids, "+")} の知らせ {kind}`, GundanNotice.titleOf(notice))
				end
			end
			-- 目標の文は、今の言語（英語）でも組める
			expect(Kyuchi.mokuhyoTextOf({ jonin.KariAnne.displayFugo })).toBe("Save Anne!")
		end)
		Moji.setGengo(Moji.KITEI)
		if not ok then
			error(err, 0)
		end
	end
)

-- 策の段の見返りの 1 行（#474。段の欄 mikaeri）。段 ID → 日本語・英語
local MIKAERI: { [string]: { string } } = {
	Monomi = { "落とせば: 祭壇へ来る鉄砲隊が 1 つ減る", "If taken: fewer guns at the altar" },
	Yodo = { "落とせば: 尾根の鉄砲が祭壇へ向かない", "If taken: no ridge guns at altar" },
	Kayaku = { "落とせば: 鉄砲の込め直しが遅くなる", "If taken: guns reload slower" },
	Tomoshibi = { "守れば: 雨乞いの祈りが始まる", "If held: the rain prayer begins" },
	Inori = { "守れば: 雨で鉄砲が止まる", "If held: rain stops their guns" },
}
-- 見返りの行の英語の上限（GothamBold 18px で 280px。#474 の PM判断）
local MIKAERI_HABA = 280

test(
	"策の段の見返りの 1 行（#474）: 伊賀4 の策 5 つだけが欄を持ち、文は表にあって英語の画面で英語に解け、英語は 18px で 280px 以内。伊賀1〜3 の段には無い",
	function()
		local kazu = 0
		for _, each in (Dankai.get(STAGE) :: Dankai.Teigi).dan do
			local kitai = MIKAERI[each.id]
			expect(`{each.id} {each.mikaeri ~= nil}`).toBe(`{each.id} {kitai ~= nil}`)
			if kitai and each.mikaeri then
				kazu += 1
				expect(each.mikaeri).toBe(`Dankai.{STAGE}{each.id}.Mikaeri`)
				expect(MojiHyo.ja[each.mikaeri]).toBe(kitai[1])
				expect(MojiHyo.en[each.mikaeri]).toBe(kitai[2])
				expect(string.match(kitai[2], "^[\32-\126]+$") ~= nil).toBe(true)
				local haba = haba14(kitai[2]) * 18 / 14
				if haba > MIKAERI_HABA then
					error(`{each.id} の見返りの英語「{kitai[2]}」は 18px で約 {math.round(haba)}px`, 0)
				end
				-- サーバーが Attribute に書く符号を、画面が今の言語で解く。目標の行を出していない時は出さない
				local fugo = Dankai.mikaeriFugoOf(each)
				expect(Moji.toku(fugo, "ja")).toBe(kitai[1])
				expect(Moji.toku(fugo, "en")).toBe(kitai[2])
				expect(Dankai.mikaeriBunOf(fugo, nil)).toBe(nil)
			end
		end
		expect(kazu).toBe(5)
		for _, stageId in { "Iga1", "Iga2Shin", "Iga3" } do
			local teigi = Dankai.get(stageId)
			for _, each in (if teigi then teigi.dan else nil) or {} do
				expect(`{stageId} {each.id} {each.mikaeri}`).toBe(`{stageId} {each.id} nil`)
				expect(Dankai.mikaeriFugoOf(each)).toBe("")
			end
		end
		expect(Dankai.mikaeriFugoOf(nil)).toBe("")
		expect(Dankai.mikaeriBunOf("", "x")).toBe(nil)
		expect(Dankai.mikaeriBunOf(nil, "x")).toBe(nil)
		-- 表の見返りの行は、どれも段の欄から引かれる（余りが無い）
		local hyo = 0
		for _, gyo in MojiHyoHud do
			if string.match(gyo[1], "^Dankai%..+%.Mikaeri$") then
				hyo += 1
			end
		end
		expect(hyo).toBe(5)
	end
)
