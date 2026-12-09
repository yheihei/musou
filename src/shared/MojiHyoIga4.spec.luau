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
	DankaiIga4Monomi = "Capture 3 Lookouts!",
	DankaiIga4Yodo = "Capture the Ridge Mouth!",
	DankaiIga4Kayaku = "Capture 2 Powder Stores!",
	DankaiIga4Tomoshibi = "Protect the 4 Altar Lamps!",
	DankaiIga4Inori = "Protect Ganzi's prayer!",
	DankaiIga4Uchu = "Break 3 Fences on the plain!",
	DankaiIga4Yamazeme = "Capture Ridge Fort and East Foothill!",
	DankaiIga4Benten = "Defeat Benten at Norito Camp!",
	DankaiIga4Chufuku = "Capture Norito Camp & the Gun Tower!",
	Iga4Dan9Mokuhyo = "To the Scroll Storehouse! Stop Kohaku!",
	Iga4TsuigekiMokuhyo = "Chase Kohaku!",
	Iga4Dan10Mokuhyo = "Defeat Magoichi!",
}

-- 文の中に出る名前と、名前の表のキー（英語が名前の表と同じ綴りか）
local NAMAE: { [string]: { string } } = {
	DankaiIga4Chakujin = { "Kyoten.Iga4.SekiJin.Name" },
	DankaiIga4Yodo = { "Kyoten.Iga4.OneGuchi.Name" },
	DankaiIga4Inori = { "Character.KariGanziRen.Name" },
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
