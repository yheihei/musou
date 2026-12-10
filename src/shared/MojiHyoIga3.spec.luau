--!strict
-- 伊賀3「甲賀の城 総攻め」（Iga3）で通る画面の文字が、文の表（MojiHyo）にあるかを見張る（#420。形は MojiHyoIga4.spec と同じ）。
-- 段の指示の英語は、知らせの並びの見出し（1 行・下限 14px）に入る見込みの長さ（docs/i18n/hud.md の「段階の目標（伊賀3）」）。
-- 場所と人の名前は名前の表（MojiHyoNames）の英語にそろえる。台詞の枠の文は #421
local ButaiJotai = require("./ButaiJotai")
local Config = require("./Config")
local Characters = require("./Characters")
local Dankai = require("./Dankai")
local GundanNotice = require("./GundanNotice")
local Haichi = require("./Haichi")
local Heiki = require("./Heiki")
local Jonin = require("./Jonin")
local KyotenKiki = require("./KyotenKiki")
local Kyuchi = require("./Kyuchi")
local Moji = require("./Moji")
local MojiHyo = require("./MojiHyo")
local Serifu = require("./Serifu")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local STAGE = "Iga3"

-- 段の指示の英語
local EIGO: { [string]: string } = {
	DankaiIga3Kaisen = "Capture the Forward Camp!",
	DankaiIga3Kishu = "Grove & Creek: defeat Oto and Uka!",
	DankaiIga3Kojo = "Protect the siege weapons!",
	DankaiIga3Sannomaru = "Capture West, Front, and East Baileys!",
	DankaiIga3Okukuruwa = "Capture the Rear Bailey!",
	DankaiIga3Ninomaru = "Guard the Ram. Take 2 Second Baileys!",
	DankaiIga3Honmaru = "Defeat Ganzi in the Inner Bailey!",
}

-- 文の中に出る名前と、名前の表のキー（英語が名前の表と同じ綴りか）
local NAMAE: { [string]: { string } } = {
	DankaiIga3Kaisen = { "Kyoten.Iga3.ZensenJin.Name" },
	DankaiIga3Kishu = { "Character.KariOto.Name", "Character.KariUka.Name" },
	DankaiIga3Honmaru = { "Character.KariGanziJo.Name", "Kyoten.Iga3.Honmaru.Name" },
}

-- 見出しの英語の幅の見積もり（MojiHyoIga4.spec と同じ決まり）。返すのは下限の 14px の時の px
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
	"伊賀3 の段の指示 7 行は、表の日本語が台詞の定義と 1 文字も違わず、英語が決めた文で、英語の画面で英語に解ける",
	function()
		local dan = (Dankai.get(STAGE) :: Dankai.Teigi).dan
		expect(#dan).toBe(7)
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
			expect(string.match(eigo, "^[\32-\126]+$") ~= nil).toBe(true)
			local fugo = Serifu.fugoOf(each.mokuhyo) :: string
			expect(Moji.toku(fugo, "ja")).toBe(text)
			expect(Moji.toku(fugo, "en")).toBe(eigo)
		end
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
	end
)

test(
	"伊賀3 のステージ・拠点（守備の部隊・危機の知らせ）・上忍と首領（増援・軍団の知らせ）の名前は、英語の画面で日本語の字が残らない",
	function()
		local stage = Stages.get(STAGE) :: Stages.Stage
		local haichi = Haichi.get(STAGE) :: Haichi.Haichi
		eigoDake("ステージの名前", Moji.toku(Moji.namaeFugo(`Stage.{STAGE}.Name`, stage.displayName), "en"))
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
	"兵器が手前の拠点を待つ間の指示（取り返せ・落とせ）は、拠点の名前の符号で組み、日本語は前の文のまま、英語は日本語の字が残らず見出しに入る（#420）",
	function()
		local haichi = Haichi.get(STAGE) :: Haichi.Haichi
		local fugo: { string } = {}
		local namae: { string } = {}
		for _, teigi in Heiki.definitions[STAGE] or {} do
			for _, kyoten in haichi.kyoten do
				if kyoten.id == teigi.kyoten and kyoten.name and not table.find(namae, kyoten.name) then
					table.insert(fugo, Haichi.kyotenFugoOf(kyoten))
					table.insert(namae, kyoten.name)
				end
			end
		end
		expect(#fugo >= 3).toBe(true)
		-- どの兵器の拠点も、1 つの時の文が前の文のまま
		for index, each in fugo do
			expect(Moji.toku(Heiki.torikaeseFugoOf({ each }, false) :: string, "ja")).toBe(
				`{namae[index]}を落とせ！`
			)
		end
		for kazu = 1, 3 do
			for _, ubawareta in { true, false } do
				local f = table.move(fugo, 1, kazu, 1, {})
				local n = table.move(namae, 1, kazu, 1, {})
				local bun = Heiki.torikaeseFugoOf(f, ubawareta) :: string
				local taisho = if kazu > Heiki.TORIKAESE_NARABERU then "拠点" else table.concat(n, "・")
				local mae = if ubawareta then `{taisho}を取り返せ！` else `{taisho}を落とせ！`
				expect(Moji.toku(bun, "ja")).toBe(mae)
				local eigo = Moji.toku(bun, "en")
				local nani = `{kazu} つ {if ubawareta then "取り返せ" else "落とせ"}`
				eigoDake(nani, eigo)
				if haba14(eigo) > MIDASHI_SEMAI then
					error(`{nani} の英語「{eigo}」は 14px で約 {math.round(haba14(eigo))}px`, 0)
				end
			end
		end
		-- 1 つの時は、拠点の英語の名前を書く
		expect(Moji.toku(Heiki.torikaeseFugoOf({ fugo[1] }, true) :: string, "en")).toBe(
			`Retake {Moji.toku(fugo[1], "en")}!`
		)
	end
)

test(
	"弱体の名前（窮地の知らせの {jakutai}。#372）は、表の日本語が定義の名前と同じで、英語の知らせに日本語の字が残らない（#420）",
	function()
		local kazu = 0
		for id, teigi in Config.Jakutai.Teigi do
			kazu += 1
			local key = `Jakutai.{id}.Name`
			expect(MojiHyo.ja[key]).toBe(teigi.Na)
			eigoDake(`弱体 {id}`, MojiHyo.en[key] or "")
			Moji.setGengo("en")
			local ok, err = pcall(function()
				for ninzu = 1, 3 do
					local notice = GundanNotice.yomu({
						kind = "Kyuchi",
						name = GundanNotice.kyuchiNameFugoOf(table.move({ "Rei", "Shion", "Karma" }, 1, ninzu, 1, {})),
						gun = "Mikatagun",
						yobihei = 0,
						ninzu = ninzu,
						jakutai = id,
					})
					eigoDake(`弱体 {id} の知らせ {ninzu} 人`, GundanNotice.titleOf(notice))
				end
			end)
			Moji.setGengo(Moji.KITEI)
			if not ok then
				error(err, 0)
			end
		end
		expect(kazu > 0).toBe(true)
	end
)

test(
	"伊賀3 の窮地の目標の文（伊賀4 と同じ口。#462）は、日本語は名前の文で組んでいた前の文のまま、英語は日本語の字が残らず見出しに入る",
	function()
		local stage = Stages.get(STAGE) :: Stages.Stage
		local haichi = Haichi.get(STAGE) :: Haichi.Haichi
		local jonin: { [string]: Jonin.Jonin } = {}
		for _, entry in Jonin.entriesOf(haichi, stage) do
			jonin[entry.id] = Jonin.new(entry, { x = 0, z = 0 })
		end
		local sho: { string } = {}
		for _, wana in (Dankai.get(STAGE) :: Dankai.Teigi).kyuchi or {} do
			for _, id in wana.aite.kouho or {} do
				if not jonin[id] then
					error(`窮地 {wana.id} の相手 {id} が伊賀3 の上忍に無い`, 0)
				end
				if not table.find(sho, id) then
					table.insert(sho, id)
				end
			end
		end
		expect(#sho >= 2).toBe(true)
		local kazu = 0
		local function miru(ids: { string })
			kazu += 1
			local fugo: { string } = {}
			local namae: { string } = {}
			for _, id in ids do
				table.insert(fugo, jonin[id].displayFugo)
				table.insert(namae, jonin[id].displayName)
			end
			local bun = Kyuchi.mokuhyoFugoOf(fugo) :: string
			local nani = `窮地の目標 {table.concat(ids, "+")}`
			expect(Moji.toku(bun, "ja")).toBe(`{GundanNotice.matomeNameOf(namae)}を救え！`)
			local eigo = Moji.toku(bun, "en")
			eigoDake(nani, eigo)
			if haba14(eigo) > MIDASHI_SEMAI then
				error(`{nani} の英語「{eigo}」は 14px で約 {math.round(haba14(eigo))}px`, 0)
			end
		end
		for _, a in sho do
			miru({ a })
			for _, b in sho do
				if b ~= a then
					miru({ a, b })
					for _, c in sho do
						if c ~= a and c ~= b then
							miru({ a, b, c })
						end
					end
				end
			end
		end
		expect(kazu > #sho).toBe(true)
	end
)
