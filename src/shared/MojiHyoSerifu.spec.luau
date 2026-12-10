--!strict
-- 台詞の表（MojiHyoSerifu。伊賀1 は #393、伊賀2 は #419、伊賀4 は #416）が、台詞の定義（Serifu.luau・EventScenes.luau）と
-- 対訳表（docs/i18n/serifu-iga1.md・serifu-iga2.md・serifu-iga4.md）と食い違っていないかを見張る。日本語の画面は今までどおり
-- 台本の文で出て、英語の画面は表の英語で出る。英訳の無い台詞（伊賀3 など）は、英語の画面でも日本語のまま出る。
-- ステージの台詞を足す時は、対訳表を TAIYAKU に 1 行足し、そのステージの行数の test を 1 つ足す（台詞 ID は stageIds が
-- データの表から集める）
-- 今の言語（Moji.setGengo）は替えない（ほかの spec へ漏れる）。言語は引数で渡して確かめる
local Characters = require("./Characters")
local Dankai = require("./Dankai")
local EventScenes = require("./EventScenes")
local Haichi = require("./Haichi")
local Jonin = require("./Jonin")
local KaishiKaiwa = require("./KaishiKaiwa")
local Kyuchi = require("./Kyuchi")
local Ketchaku = require("./Ketchaku")
local Moji = require("./Moji")
local MojiHyo = require("./MojiHyo")
local MojiHyoSerifu = require("./MojiHyoSerifu")
local Mokuhyo = require("./Mokuhyo")
local SenkyoSerifu = require("./SenkyoSerifu")
local Serifu = require("./Serifu")
local Stages = require("./Stages")
local TaihiSerifu = require("./TaihiSerifu")
local Tobidogu = require("./Tobidogu")
local Wana = require("./Wana")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local ATAMA = "Serifu."

-- 表の行のキーから台詞 ID
local function idOf(key: string): string
	if string.sub(key, 1, #ATAMA) ~= ATAMA then
		error(`{key} が {ATAMA} で始まらない`, 0)
	end
	return string.sub(key, #ATAMA + 1)
end

-- warn を集めながら fn を呼び、終わったら（失敗しても）warn の口と覚えを元へ戻す。返すのは出た warn の並び
local function warnWoAtsumeru(fn: () -> ()): { string }
	local deta: { string } = {}
	Moji.setWarn(function(message: string)
		table.insert(deta, message)
	end)
	Moji.wasureru()
	local ok, err = pcall(fn)
	Moji.setWarn(nil)
	Moji.wasureru()
	if not ok then
		error(err, 0)
	end
	return deta
end

-- ステージ stageId で出る台詞 ID を、データの表から集める。返すのは 種類 → 台詞 ID の並び。
-- 段の目標の文（Dankai.luau の段の mokuhyo）は台詞の枠に出さない画面の文字なので、入れない（伊賀2 は #418）
local function stageIds(stageId: string): { [string]: { string } }
	local stage = Stages.get(stageId) :: Stages.Stage
	local result: { [string]: { string } } = {}
	local function tasu(shurui: string, id: string)
		result[shurui] = result[shurui] or {}
		if not table.find(result[shurui], id) then
			table.insert(result[shurui], id)
		end
	end
	-- 開始・勝利・敗北の会話（台本の ID のある台詞の手順。シーンの無いステージは何も足さない）
	local eventScenes = stage.eventScenes or {}
	local scenes: { [string]: string? } = {
		Kaishi = eventScenes.start,
		Shori = eventScenes.kachiKaiwa,
		Haiboku = eventScenes.defeat,
		Kachi = eventScenes.victory,
	}
	for shurui, sceneId in scenes do
		-- 続けて流すシーン（tsugi。#415）も同じ種類で数える
		local scene = EventScenes.get(sceneId)
		while scene do
			for _, step in scene.steps or {} do
				if step.kind == "Serifu" and step.id then
					tasu(shurui, KaishiKaiwa.serifuIdOf(scene.id, step.id))
				end
			end
			scene = EventScenes.get(scene.tsugi)
		end
	end
	-- 戦闘中の台詞と目標の指示
	for _, entry in SenkyoSerifu.entriesOf(stageId) do
		tasu("Sento", entry.id)
	end
	for _, entry in Mokuhyo.entriesOf(stageId) do
		tasu("Mokuhyo", entry.id)
	end
	-- 無限の追手の出撃の一言（段の表の oiteMugen）
	local dankai = Dankai.get(stageId)
	local oite = if dankai then dankai.oiteMugen else nil
	if oite and oite.serifu then
		tasu("Oite", oite.serifu.id)
	end
	-- 段の効果の台詞の並び（Serifu）と、倒せない強敵の出た時・去る時・倒せるようになった時の並び（#416）
	for _, dan in (if dankai then dankai.dan else nil) or {} do
		for _, koka in dan.koka or {} do
			for _, gyo in koka.narabi or {} do
				tasu("Dankai", gyo.id)
			end
		end
	end
	for _, kyoteki in (if dankai then dankai.kyoteki else nil) or {} do
		for _, narabi in { kyoteki.deru, kyoteki.saru, kyoteki.taoseru } do
			for _, gyo in narabi or {} do
				tasu("Kyoteki", gyo.id)
			end
		end
	end
	-- 窮地の罠にかかった将の不覚の台詞と、救われた時のお礼（段の表の kyuchi の行の kouho。#462）
	for _, wana in (if dankai then dankai.kyuchi else nil) or {} do
		for _, id in wana.aite.kouho or {} do
			local fukaku = Kyuchi.fukakuOf(id, wana.mitame)
			if fukaku then
				tasu("Kyuchi", fukaku.id)
			end
			local orei = Kyuchi.oreiOf(id)
			if orei then
				tasu("Kyuchi", orei.id)
			end
		end
	end
	-- 罠の呪いにかかった時の掛け手の一言（Config.luau の Wana 節の Noroi の Serifu。#407）
	local wana = Wana.get(stageId)
	for _, teigi in (if wana then wana.list else nil) or {} do
		local noroi = Wana.noroiOf(teigi.noroi)
		if noroi and noroi.Serifu then
			tasu("Wana", noroi.Serifu)
		end
	end
	-- 上忍の一時退避と最終離脱（戦場の上忍の組の候補）
	local haichi = Haichi.get(stageId) :: Haichi.Haichi
	-- 雨で撃てなくなった鉄砲頭の一言（飛び道具の種類の行の AmeSerifu。#404）
	for _, butai in haichi.butai do
		local shurui = if butai.tobidogu then Tobidogu.shuruiOf(butai.tobidogu.shurui) else nil
		local ame = if shurui then shurui.AmeSerifu else nil
		if ame then
			tasu("Tobidogu", ame)
		end
	end
	for _, entry in Jonin.entriesOf(haichi, stage) do
		local kumiName = if entry.shuryo then nil else TaihiSerifu.kumiNameOf(entry.id, nil, stageId)
		local kumi = if kumiName then TaihiSerifu.kumi[kumiName] else nil
		if kumi then
			for _, line in kumi.taihi do
				tasu("Taihi", line.id)
			end
			for _, line in kumi.saigo do
				tasu("Taihi", line.id)
			end
		end
	end
	-- 決着の締め（敵軍の首領の締めと、ステージの締め・その後に続ける行）
	local boss = stage.shuryo.tekigun
	for _, shime in (if boss then Ketchaku.shime[boss] else nil) or {} do
		tasu("Shime", shime.id)
	end
	for _, shime in Ketchaku.stageShime[stageId] or {} do
		tasu("Shime", shime.id)
		for _, gyo in shime.tsuzuki or {} do
			tasu("Shime", gyo.id)
		end
	end
	tasu("Uchitori", "Uchitori")
	return result
end

-- 種類ごとの並びを、台詞 ID の集合と種類ごとの数にする。同じ ID が 2 つの種類にあれば止める。yurui でなければ、表に行の無い
-- 台詞でも止める（yurui は、まだ全部の行を表に入れていないステージ。今は使うステージが無い。伊賀4 は #415 で全部の行を足した）
local function kazoeru(
	ids: { [string]: { string } },
	yurui: boolean?
): ({ [string]: boolean }, { [string]: number }, number)
	local aru: { [string]: boolean } = {}
	local kazu: { [string]: number } = {}
	local zenbu = 0
	for shurui, list in ids do
		kazu[shurui] = #list
		for _, id in list do
			if aru[id] then
				error(`{id} が 2 つの種類にある`, 0)
			end
			aru[id] = true
			zenbu += 1
			if MojiHyo.en[Serifu.keyOf(id)] == nil and not yurui then
				error(`{shurui} の {id} が台詞の表に無い`, 0)
			end
		end
	end
	return aru, kazu, zenbu
end

test(
	"台詞の表のキーは Serifu. + 台詞 ID で、日本語は台本の文と 1 文字も違わず、英語は表の文",
	function()
		expect(#MojiHyoSerifu > 0).toBe(true)
		for _, gyo in MojiHyoSerifu do
			local key, ja, en = gyo[1], gyo[2], gyo[3]
			local id = idOf(key)
			expect(Serifu.keyOf(id)).toBe(key)
			local text = KaishiKaiwa.textOf(id)
			if text == nil then
				error(`{key} の台詞 ID が Serifu.luau の表にもイベントシーンの台本にも無い`, 0)
			end
			if text ~= ja then
				error(`{key} の日本語「{ja}」が台本の「{text}」と違う`, 0)
			end
			expect(Serifu.hyojiOf(id, text :: string, "ja")).toBe(text)
			expect(Serifu.hyojiOf(id, text :: string, "en")).toBe(en)
		end
	end
)

test("伊賀第1ステージで出る台詞の 48 行が、過不足なく表にある", function()
	local _, kazu, zenbu = kazoeru(stageIds("Iga1"))
	-- 開始 6・戦闘中 11・目標 2・一時退避と最終離脱 18・勝利 5・敗北 3・決着の締め 2・討ち取り 1（docs/i18n/serifu-iga1.md）
	expect(kazu).toEqual({
		Kaishi = 6,
		Sento = 11,
		Mokuhyo = 2,
		Taihi = 18,
		Shori = 5,
		Haiboku = 3,
		Shime = 2,
		Uchitori = 1,
	})
	expect(zenbu).toBe(48)
end)

test(
	"伊賀第2ステージで出る台詞の 41 行が表にあり、うち 35 行が伊賀2 で足した行（#419）",
	function()
		local iga1 = kazoeru(stageIds("Iga1"))
		local iga2, kazu, zenbu = kazoeru(stageIds("Iga2Shin"))
		-- 戦闘中 22（開始の 3 行を含む）・無限の追手 1・一時退避と最終離脱 13（岩爺 2・咲耶 2・狐白 4・名の無い風魔の上忍 5）・
		-- 脱出の締め 4・討ち取り 1（docs/i18n/serifu-iga2.md）。会話のシーンは無い（負けの台詞も無い）
		expect(kazu).toEqual({
			Sento = 22,
			Oite = 1,
			Taihi = 13,
			Shime = 4,
			Uchitori = 1,
		})
		expect(zenbu).toBe(41)
		local tashita = 0
		for id in iga2 do
			if not iga1[id] then
				tashita += 1
			end
		end
		expect(tashita).toBe(35)
		-- 伊賀2 の名前で始まる台詞 ID は、上の集め方から漏れた行（後から足した出し方）も含めて、全部表にある
		local atama = 0
		for id in Serifu.definitions do
			if string.sub(id, 1, 8) == "Iga2Shin" then
				atama += 1
				if MojiHyo.en[Serifu.keyOf(id)] == nil then
					error(`{id} が台詞の表に無い`, 0)
				end
				if not iga2[id] then
					error(`{id} は伊賀第2ステージの台詞の集め方（stageIds）に入っていない`, 0)
				end
			end
		end
		expect(atama).toBe(27)
	end
)

-- 伊賀4 で表に足した 59 行（docs/i18n/serifu-iga4.md。#491 で物見を残した回の孫市の 1 行、#477 で策の段の始めの見返りの 3 行を足した）。#416 の 27 行（開始 3（PM判断 2026-12-09 17:10 で 6 から）・段の行 21（段の効果の並び 19 と段の始めの
-- 一言 2）・何度も出る 3 行）と、#415 の 16 行（9 段の裏切り・追撃・10 段の決着の 8 行（段の効果の並び 5・強敵の行の taoseru 3）と、
-- 勝利の会話 1・勝った後のシーン 5・エンディング 2）と、#462 の窮地の 12 行（不覚の台詞 6・お礼 6）
local IGA4: { [string]: string } = {
	Iga4Kaishi1 = "Sento",
	Iga4Kaishi2 = "Sento",
	Iga4Kaishi3 = "Sento",
	Iga4Kuon = "Sento",
	Iga4BentenKohaku = "Sento",
	Iga4KohakuSoguu = "Sento",
	Iga4Issei1 = "Dankai",
	Iga4Issei2 = "Dankai",
	Iga4Issei3 = "Dankai",
	-- 策の段の始めの見返りの一言（#477）
	Iga4MonomiMikaeri = "Dankai",
	Iga4YodoMikaeri = "Dankai",
	Iga4KayakuMikaeri = "Dankai",
	Iga4MonomiSeiko = "Dankai",
	Iga4MonomiShippai = "Dankai",
	-- 物見を残した回の孫市の一言（#491）
	Iga4FuseKuru = "Dankai",
	Iga4YodoSeiko = "Dankai",
	Iga4YodoShippai = "Dankai",
	Iga4KayakuSeiko = "Dankai",
	Iga4KayakuShippai = "Dankai",
	Iga4Tomoshibi = "Dankai",
	Iga4Inori = "Dankai",
	Iga4Inori2 = "Dankai",
	Iga4AmagoiSeiko = "Dankai",
	Iga4AmagoiShippai1 = "Dankai",
	Iga4AmagoiShippai2 = "Dankai",
	Iga4Uchu1 = "Dankai",
	Iga4Uchu2 = "Dankai",
	Iga4Yamazeme = "Dankai",
	Iga4Benten = "Dankai",
	Iga4NoroiKugi = "Wana",
	TobidoguHinawa = "Tobidogu",
	-- 9 段の裏切り・追撃・10 段の決着（#415）
	Iga4KohakuTaoseru = "Kyoteki",
	Iga4Dan9Fukusho = "Dankai",
	Iga4Dan9Kuru = "Dankai",
	Iga4Dan9Magoichi = "Dankai",
	Iga4Dan9Ubau = "Dankai",
	Iga4TsuigekiSakuya = "Dankai",
	Iga4Dan10Kessen = "Kyoteki",
	Iga4Dan10Atoza = "Kyoteki",
	-- 勝利の会話・勝った後のシーン・エンディング（#415）
	["Iga4KachiKaiwa.K01"] = "Shori",
	["Iga4Kachi.K01"] = "Kachi",
	["Iga4Kachi.K02"] = "Kachi",
	["Iga4Kachi.K03"] = "Kachi",
	["Iga4Kachi.K04"] = "Kachi",
	["Iga4Kachi.K05"] = "Kachi",
	["Iga4Ending.N01"] = "Kachi",
	["Iga4Ending.N02"] = "Kachi", -- 窮地（#407）の不覚の台詞とお礼（#462）
	KyuchiFukakuFuseTeppoAnne = "Kyuchi",
	KyuchiFukakuFuseTeppoSakuya = "Kyuchi",
	KyuchiFukakuFuseTeppoShion = "Kyuchi",
	KyuchiFukakuFukuheiAtoza = "Kyuchi",
	KyuchiFukakuFukuheiAun = "Kyuchi",
	KyuchiFukakuFukuheiKarma = "Kyuchi",
	KyuchiOreiAnne = "Kyuchi",
	KyuchiOreiSakuya = "Kyuchi",
	KyuchiOreiShion = "Kyuchi",
	KyuchiOreiAtoza = "Kyuchi",
	KyuchiOreiAun = "Kyuchi",
	KyuchiOreiKarma = "Kyuchi",
}

test(
	"伊賀第4ステージで足した 59 行（#416・#415・#462・#491・#477）が表にあり、どれも伊賀4 で出る台詞。退避と討ち取りは伊賀1・2 と同じ行で表にある",
	function()
		local ids = stageIds("Iga4")
		local shuruiOf: { [string]: string } = {}
		for shurui, list in ids do
			for _, id in list do
				shuruiOf[id] = shurui
			end
		end
		local kazu = 0
		for id, shurui in IGA4 do
			kazu += 1
			expect(`{id} {shuruiOf[id]}`).toBe(`{id} {shurui}`)
			if MojiHyo.en[Serifu.keyOf(id)] == nil then
				error(`{id} が台詞の表に無い`, 0)
			end
		end
		expect(kazu).toBe(59)
		-- 一時退避と最終離脱・討ち取りも表にある（アウンと名の無い上忍の組・討ち取りは伊賀1・2 で入れた行。伊賀4 のステージの組と
		-- 久遠の組の 35 行は #484 で入れた）
		for _, shurui in { "Taihi", "Uchitori" } do
			for _, id in ids[shurui] or {} do
				if MojiHyo.en[Serifu.keyOf(id)] == nil then
					error(`{shurui} の {id} が台詞の表に無い`, 0)
				end
			end
		end
		-- 表の Iga4 の名前の行は、どれも伊賀4 で出る台詞（集め方から漏れた行が無い）
		for _, gyo in MojiHyoSerifu do
			local id = idOf(gyo[1])
			if string.sub(id, 1, 4) == "Iga4" and not shuruiOf[id] then
				error(`{gyo[1]} は伊賀第4ステージの台詞の集め方（stageIds）に入っていない`, 0)
			end
		end
	end
)

test("台詞の表の行は、どれも伊賀1・伊賀2・伊賀4 で出る台詞で、余りが無い", function()
	local iga1, _, kazu1 = kazoeru(stageIds("Iga1"))
	local iga2 = kazoeru(stageIds("Iga2Shin"))
	local iga4 = kazoeru(stageIds("Iga4"))
	local futatsu = 0
	for id in iga2 do
		if iga1[id] then
			futatsu += 1
		end
	end
	-- 名の無い風魔の上忍の 5 行と討ち取りは、両方のステージで出る
	expect(futatsu).toBe(6)
	-- 伊賀4 は、上の 59 行と一時退避・最終離脱の 35 行（#484）
	expect(#MojiHyoSerifu).toBe(kazu1 + 35 + 59 + 35)
	for _, gyo in MojiHyoSerifu do
		local id = idOf(gyo[1])
		if not iga1[id] and not iga2[id] and not iga4[id] then
			error(`{gyo[1]} は伊賀1・伊賀2・伊賀4 のどれでも出る台詞でない`, 0)
		end
	end
end)

test(
	"日本語の画面では、どの台詞も台本の文のまま出る（表に行のある台詞も無い台詞も）",
	function()
		local deta = warnWoAtsumeru(function()
			for id, text in Serifu.definitions do
				expect(Serifu.hyojiOf(id, text, "ja")).toBe(text)
			end
			for sceneId, scene in EventScenes.definitions do
				for _, step in scene.steps or {} do
					if step.kind == "Serifu" then
						expect(EventScenes.hyojiOf(sceneId, step, "ja")).toBe(step.text)
					end
				end
			end
		end)
		-- 日本語の画面は今までどおりなので、表に行が無くても知らせない
		expect(#deta).toBe(0)
	end
)

test(
	"表に行の無い台詞（伊賀3・伊賀4・試験用の行など）は、英語の画面でも台本の日本語のまま出て、落ちない",
	function()
		local nai = 0
		local deta = warnWoAtsumeru(function()
			for id, text in Serifu.definitions do
				local bun = Serifu.hyojiOf(id, text, "en")
				local eigo = MojiHyo.en[Serifu.keyOf(id)]
				if eigo == nil then
					nai += 1
					expect(bun).toBe(text)
				else
					expect(bun).toBe(eigo)
				end
			end
			-- 試験用の行は表に無い
			local shiken = Serifu.textOf("ShikenTsujo") :: string
			expect(MojiHyo.en[Serifu.keyOf("ShikenTsujo")]).toBe(nil)
			expect(Serifu.hyojiOf("ShikenTsujo", shiken, "en")).toBe(shiken)
			-- 表に無い台詞 ID（定義にも無い）も、渡した文のまま
			expect(Serifu.hyojiOf("Inai", "無い台詞", "en")).toBe("無い台詞")
		end)
		expect(nai > 0).toBe(true)
		-- 英訳の無い行は、行ごとに 1 回だけ知らせる（+1 は定義にも無い ID）
		expect(#deta).toBe(nai + 1)
	end
)

test(
	"イベントシーンの台詞は、台本の ID のある行を表から引き、ID の無い行は台本の文のまま",
	function()
		local victory = EventScenes.get("Iga1Victory") :: EventScenes.EventScene
		local e01 = (victory.steps :: { EventScenes.Step })[1]
		expect(e01.id).toBe("E01")
		expect(EventScenes.hyojiOf("Iga1Victory", e01, "ja")).toBe(e01.text)
		expect(EventScenes.hyojiOf("Iga1Victory", e01, "en")).toBe(MojiHyo.en["Serifu.Iga1Victory.E01"])
		-- 言語を省くと今の言語（Lune は既定の ja）
		expect(EventScenes.hyojiOf("Iga1Victory", e01)).toBe(e01.text)
		-- 試験用のシーンの行は台本の ID が無いので、英語の画面でも台本の文のまま（知らせも出さない）
		local shiken = EventScenes.get("Shiken") :: EventScenes.EventScene
		local deta = warnWoAtsumeru(function()
			local kazu = 0
			for _, step in shiken.steps or {} do
				if step.kind == "Serifu" then
					kazu += 1
					expect(step.id).toBe(nil)
					expect(EventScenes.hyojiOf("Shiken", step, "en")).toBe(step.text)
				end
			end
			expect(kazu > 0).toBe(true)
		end)
		expect(#deta).toBe(0)
	end
)

test(
	"話者の名前の符号は、日本語で今までの名前、英語で名前の表の英語になる（伊賀第1ステージの上忍と首領）",
	function()
		local stage = Stages.get("Iga1") :: Stages.Stage
		local haichi = Haichi.get("Iga1") :: Haichi.Haichi
		local kazu = 0
		for _, entry in Jonin.entriesOf(haichi, stage) do
			kazu += 1
			local jonin = Jonin.new(entry, { x = 0, z = 0 })
			local fugo = Serifu.speakerFugoOf(entry.id, Characters.washaFugoOf(jonin.id, jonin.gun, jonin.shuryo))
			-- 日本語は、今まで送っていた名前（上忍のデータの名前）と同じ
			expect(Moji.toku(fugo, "ja")).toBe(Serifu.speakerNameOf(entry.id, jonin.displayName))
		end
		expect(kazu > 0).toBe(true)
		local aun = Serifu.speakerFugoOf("Aun", Characters.washaFugoOf("Aun", "Tekigun", false))
		expect(Moji.toku(aun, "ja")).toBe("アウン")
		expect(Moji.toku(aun, "en")).toBe("Aum")
		-- 戦場にいない話者（プレイヤーが使うキャラクター）はキャラクターの名前、定義に無い ID は ID のまま
		local jin = Serifu.speakerFugoOf("Jin", nil)
		expect(Moji.toku(jin, "ja")).toBe(Serifu.speakerNameOf("Jin", nil))
		expect(Moji.toku(jin, "en")).toBe("Jin")
		expect(Moji.toku(Serifu.speakerFugoOf("Hayate", ""), "en")).toBe("Hayate")
		local deta = warnWoAtsumeru(function()
			expect(Moji.toku(Serifu.speakerFugoOf("Nobody", nil), "ja")).toBe("Nobody")
			expect(Moji.toku(Serifu.speakerFugoOf("Nobody", nil), "en")).toBe("Nobody")
		end)
		expect(#deta).toBe(1)
	end
)

test(
	"伊賀第2ステージの話者の名前は、英語で名前の表の英語になる（戦場の将・付いてくる人物・首領）",
	function()
		local stageId = "Iga2Shin"
		local stage = Stages.get(stageId) :: Stages.Stage
		local haichi = Haichi.get(stageId) :: Haichi.Haichi
		-- 戦場の将（上忍と首領）。話者の欄の名前の符号は SerifuService と同じ組み方
		local senjo: { [string]: string } = {}
		for _, entry in Jonin.entriesOf(haichi, stage) do
			local jonin = Jonin.new(entry, { x = 0, z = 0 })
			senjo[entry.id] = Characters.washaFugoOf(jonin.id, jonin.gun, jonin.shuryo)
			expect(Moji.toku(senjo[entry.id], "ja")).toBe(Serifu.speakerNameOf(entry.id, jonin.displayName))
		end
		-- 台詞の表に書いた話者（戦況の台詞・無限の追手・脱出の締め）と、倒れた時に本人が言う戦場の将の全員
		local washa: { [string]: boolean } = {}
		for _, entry in SenkyoSerifu.entriesOf(stageId) do
			washa[entry.speaker] = true
		end
		local dankai = Dankai.get(stageId) :: Dankai.Teigi
		washa[((dankai.oiteMugen :: Dankai.OiteMugen).serifu :: { speaker: string }).speaker] = true
		for _, shime in Ketchaku.stageShime[stageId] do
			washa[shime.speaker] = true
			for _, gyo in shime.tsuzuki or {} do
				washa[gyo.speaker] = true
			end
		end
		for id in senjo do
			washa[id] = true
		end
		local kazu = 0
		local deta = warnWoAtsumeru(function()
			for id in washa do
				kazu += 1
				-- 付いてくる人物（令・結・紫苑・餡音・アトザ）は戦場の将の表に無く、キャラクターの名前で出る。
				-- 将として載っていても（JoninService.noseru）、上忍の話者の欄は名前だけなので同じ文になる
				local fugo = Serifu.speakerFugoOf(id, senjo[id])
				local eigo = Moji.toku(fugo, "en")
				if string.match(eigo, "^[\32-\126]+$") == nil then
					error(`{id} の話者の名前「{eigo}」が英語でない`, 0)
				end
				expect(Moji.toku(Characters.washaFugoOf(id, "Mikatagun", false), "en")).toBe(
					Moji.toku(Characters.nameFugoOf(id), "en")
				)
			end
		end)
		-- 名前の表に行の無い話者はいない（表に無ければ日本語の名前へ落ちて知らせが出る）
		expect(#deta).toBe(0)
		expect(kazu > 0).toBe(true)
		local function eigoOf(id: string): string
			return Moji.toku(Serifu.speakerFugoOf(id, senjo[id]), "en")
		end
		expect(eigoOf("Hayate")).toBe("Hayate")
		expect(Moji.toku(senjo.Hayate, "ja")).toBe("味方首領 ハヤテ")
		expect(eigoOf("KariKohaku")).toBe("Kohaku")
		expect(eigoOf("KariSakuya")).toBe("Sakuya")
		expect(eigoOf("KariGanzi")).toBe("Ganzi")
		expect(eigoOf("KariGanziGen3")).toBe("Ganzi")
		expect(eigoOf("KariRei")).toBe("Rei")
		expect(eigoOf("KariYui")).toBe("Yui")
		expect(eigoOf("KariShion")).toBe("Shion")
		expect(eigoOf("KariAnne")).toBe("Anne")
		expect(eigoOf("Atoza")).toBe("Atoza")
		expect(eigoOf("KariOite1")).toBe("Pursuer A")
	end
)

test(
	"首領の話者の欄は、日本語で今までどおり表記と名前、英語で名前だけ（#393 の PM判断 2026-12-08）",
	function()
		local hayate = Serifu.speakerFugoOf("Hayate", Characters.washaFugoOf("Hayate", "Mikatagun", true))
		expect(Moji.toku(hayate, "ja")).toBe("味方首領 ハヤテ")
		expect(Moji.toku(hayate, "en")).toBe("Hayate")
		local atoza = Serifu.speakerFugoOf("Atoza", Characters.washaFugoOf("Atoza", "Tekigun", true))
		expect(Moji.toku(atoza, "ja")).toBe("敵首領 アトザ")
		expect(Moji.toku(atoza, "en")).toBe("Atoza")
		-- どの人物を首領に置いても、日本語は戦場の名前（名札・ミニマップの詳細）と同じ文で、英語は会話窓と同じ
		-- キャラクターの名前だけ。表の行の日本語が、戦場の名前の組み立て（Senjo.Name と Senjo.Hyoki.*）とずれていないことも見る
		local kazu = 0
		for id, character in Characters.definitions do
			if not character.shiken then
				kazu += 1
				for _, gun in { "Mikatagun", "Tekigun" } :: { "Mikatagun" | "Tekigun" } do
					local fugo = Characters.washaFugoOf(id, gun, true)
					expect(Moji.toku(fugo, "ja")).toBe(Characters.senjoNameOf(id, gun, true))
					expect(Moji.toku(fugo, "en")).toBe(Moji.toku(Characters.nameFugoOf(id), "en"))
				end
			end
		end
		expect(kazu > 0).toBe(true)
		-- 上忍は戦場の名前と同じ符号（言語で形を変えない）
		expect(Characters.washaFugoOf("Karma", "Tekigun", false)).toBe(
			Characters.senjoFugoOf("Karma", "Tekigun", false)
		)
		expect(Characters.washaFugoOf("ShikenJonin3", "Mikatagun", false)).toBe(
			Characters.senjoFugoOf("ShikenJonin3", "Mikatagun", false)
		)
		-- 名前の無い試験用の首領は、表記がそのまま名前なので、英語でも空にしない（戦場の名前と同じ）
		local shiken = Serifu.speakerFugoOf("ShikenShuryo", Characters.washaFugoOf("ShikenShuryo", "Tekigun", true))
		expect(Moji.toku(shiken, "ja")).toBe("敵首領")
		expect(Moji.toku(shiken, "en")).toBe("Enemy Commander")
		-- 名札・ミニマップの詳細・知らせに出す戦場の名前は、英語でも表記を付けたまま（話者の欄だけを変えた）
		expect(Moji.toku(Characters.senjoFugoOf("Hayate", "Mikatagun", true), "en")).toBe("Allied Commander Hayate")
		expect(Moji.toku(Characters.senjoFugoOf("Atoza", "Tekigun", true), "en")).toBe("Enemy Commander Atoza")
		-- 定義に無い ID の首領も、日本語は表記と ID、英語は ID だけ
		local deta = warnWoAtsumeru(function()
			local inai = Characters.washaFugoOf("Nobody", "Tekigun", true)
			expect(Moji.toku(inai, "ja")).toBe("敵首領 Nobody")
			expect(Moji.toku(inai, "en")).toBe("Nobody")
		end)
		expect(#deta).toBe(1)
	end
)

test(
	"台詞の文の符号は、読む側の言語で文に組める。表に行の無い台詞は日本語のまま、表に無い ID は nil",
	function()
		local fugo = Serifu.fugoOf("MokuhyoAun") :: string
		expect(Moji.fugoKa(fugo)).toBe(true)
		expect(Moji.toku(fugo, "ja")).toBe(Serifu.textOf("MokuhyoAun"))
		expect(Moji.toku(fugo, "en")).toBe("Defeat Aum!")
		expect(Serifu.fugoOf("Inai")).toBe(nil)
		local deta = warnWoAtsumeru(function()
			local shiken = Serifu.fugoOf("ShikenTsujo") :: string
			expect(Moji.toku(shiken, "ja")).toBe(Serifu.textOf("ShikenTsujo"))
			expect(Moji.toku(shiken, "en")).toBe(Serifu.textOf("ShikenTsujo"))
		end)
		expect(#deta).toBe(1)
	end
)

test(
	"台詞の時間は、言語によらず台本の日本語の文の長さで決まる（表の英語の長さを読まない）",
	function()
		-- 出す文を引く口は時間の口と別で、時間の口（lineTime・battleTime・イベントシーンの長さ）は台本の文だけを受け取る。
		-- 表の英語は日本語より字数が多いので、英語で数えると秒が延びる（サーバーの送る間隔・会話の秒数とずれる）
		local id = "Iga1B35"
		local text = Serifu.textOf(id) :: string
		local eigo = Serifu.hyojiOf(id, text, "en")
		expect(Serifu.length(eigo) > Serifu.length(text)).toBe(true)
		expect(Serifu.battleTime(eigo) > Serifu.battleTime(text)).toBe(true)
		local victory = EventScenes.get("Iga1Victory") :: EventScenes.EventScene
		local nagasa = 0
		for _, step in victory.steps or {} do
			nagasa += Serifu.lineTime(step.text :: string)
		end
		expect(math.abs(EventScenes.lengthOf(victory) - nagasa) < 1e-6).toBe(true)
	end
)

test(
	"表の英語は、印字できる ASCII だけで書く（全角の記号・三点リーダーを混ぜない）",
	function()
		for _, gyo in MojiHyoSerifu do
			if string.match(gyo[3], "^[\32-\126]+$") == nil then
				error(`{gyo[1]} の英語「{gyo[3]}」に ASCII でない字がある`, 0)
			end
			if string.match(gyo[3], "^%s") or string.match(gyo[3], "%s$") or string.find(gyo[3], "  ", 1, true) then
				error(`{gyo[1]} の英語「{gyo[3]}」の空白が余っている`, 0)
			end
			-- 差込の括弧（Moji が埋めようとする）と、対訳表の列の区切りは書かない
			if string.find(gyo[3], "[{}|]") then
				error(`{gyo[1]} の英語「{gyo[3]}」に括弧か縦線がある`, 0)
			end
		end
	end
)

-- 対訳表（ステージごと）。ステージの台詞を足す時は、ここに 1 行足す
local TAIYAKU: { { path: string, stageId: string, kazu: number, yurui: boolean? } } = {
	{ path = "docs/i18n/serifu-iga1.md", stageId = "Iga1", kazu = 48 },
	-- 伊賀2 の対訳表は伊賀2 で足した行だけ（伊賀1 と同じ行は伊賀1 の対訳表にある）
	{ path = "docs/i18n/serifu-iga2.md", stageId = "Iga2Shin", kazu = 35 },
	-- 伊賀4 も足した行だけ（1〜8 段は #416、9 段からは #415）
	{ path = "docs/i18n/serifu-iga4.md", stageId = "Iga4", kazu = 94 },
}

-- 対訳表 path の行（| `キー` | 話者 | 日本語 | 英訳 | 備考 |）をキーで引く
local function taiyakuRows(path: string): ({ [string]: { string } }, number)
	local doc = testkit.readFile(path)
	if doc == nil then
		error(`{path} が無い`, 0)
	end
	local rows: { [string]: { string } } = {}
	local kazu = 0
	for line in string.gmatch(doc :: string, "[^\n]+") do
		local cells = {}
		for cell in string.gmatch(line, "|([^|]*)") do
			table.insert(cells, (string.gsub(cell, "^%s*(.-)%s*$", "%1")))
		end
		local key = if #cells >= 5 then string.match(cells[1], "^`(Serifu%.[%w%.]+)`$") else nil
		if key then
			if rows[key] then
				error(`{path} に {key} の行が 2 つある`, 0)
			end
			rows[key] = cells
			kazu += 1
		end
	end
	return rows, kazu
end

test(
	"対訳表（docs/i18n/serifu-iga1.md・serifu-iga2.md・serifu-iga4.md）の日本語と英訳が、台詞の表と同じ（表を直したら対訳表の同じ行も直す）",
	function()
		-- 表の行は、どれか 1 つの対訳表にだけある
		local rows: { [string]: { string } } = {}
		local zenbu = 0
		for _, taiyaku in TAIYAKU do
			local ids = kazoeru(stageIds(taiyaku.stageId), taiyaku.yurui)
			local stageRows, kazu = taiyakuRows(taiyaku.path)
			expect(kazu).toBe(taiyaku.kazu)
			zenbu += kazu
			for key, row in stageRows do
				if rows[key] then
					error(`{key} の行が 2 つの対訳表にある（{taiyaku.path}）`, 0)
				end
				if not ids[idOf(key)] then
					error(`{taiyaku.path} の {key} は {taiyaku.stageId} で出る台詞でない`, 0)
				end
				rows[key] = row
			end
		end
		expect(zenbu).toBe(#MojiHyoSerifu)
		for _, gyo in MojiHyoSerifu do
			local row = rows[gyo[1]]
			if row == nil then
				error(`対訳表に {gyo[1]} の行が無い`, 0)
			end
			if row[3] ~= gyo[2] then
				error(`対訳表の {gyo[1]} の日本語「{row[3]}」が表の「{gyo[2]}」と違う`, 0)
			end
			if row[4] ~= gyo[3] then
				error(`対訳表の {gyo[1]} の英訳「{row[4]}」が表の「{gyo[3]}」と違う`, 0)
			end
		end
	end
)
