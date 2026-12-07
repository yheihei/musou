--!strict
-- 台詞の表（MojiHyoSerifu。#393）が、台詞の定義（Serifu.luau・EventScenes.luau）と対訳表（docs/i18n/serifu-iga1.md）と
-- 食い違っていないかを見張る。日本語の画面は今までどおり台本の文で出て、英語の画面は表の英語で出る。
-- 英訳の無い台詞（伊賀2・伊賀3 など）は、英語の画面でも台本の日本語のまま出る。
-- 今の言語（Moji.setGengo）は替えない（ほかの spec へ漏れる）。言語は引数で渡して確かめる
local Characters = require("./Characters")
local EventScenes = require("./EventScenes")
local Haichi = require("./Haichi")
local Jonin = require("./Jonin")
local KaishiKaiwa = require("./KaishiKaiwa")
local Ketchaku = require("./Ketchaku")
local Moji = require("./Moji")
local MojiHyo = require("./MojiHyo")
local MojiHyoSerifu = require("./MojiHyoSerifu")
local Mokuhyo = require("./Mokuhyo")
local SenkyoSerifu = require("./SenkyoSerifu")
local Serifu = require("./Serifu")
local Stages = require("./Stages")
local TaihiSerifu = require("./TaihiSerifu")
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

-- 伊賀第1ステージで出る台詞 ID を、データの表から集める（#393 の対象の 48 行）。返すのは 種類 → 台詞 ID の並び
local function iga1Ids(): { [string]: { string } }
	local stageId = "Iga1"
	local stage = Stages.get(stageId) :: Stages.Stage
	local result: { [string]: { string } } = {}
	local function tasu(shurui: string, id: string)
		result[shurui] = result[shurui] or {}
		if not table.find(result[shurui], id) then
			table.insert(result[shurui], id)
		end
	end
	-- 開始・勝利・敗北の会話（台本の ID のある台詞の手順）
	local scenes: { [string]: string? } = {
		Kaishi = stage.eventScenes.start,
		Shori = stage.eventScenes.kachiKaiwa,
		Haiboku = stage.eventScenes.defeat,
	}
	for shurui, sceneId in scenes do
		local scene = EventScenes.get(sceneId) :: EventScenes.EventScene
		for _, step in scene.steps or {} do
			if step.kind == "Serifu" and step.id then
				tasu(shurui, KaishiKaiwa.serifuIdOf(scene.id, step.id))
			end
		end
	end
	-- 戦闘中の台詞と目標の指示
	for _, entry in SenkyoSerifu.entriesOf(stageId) do
		tasu("Sento", entry.id)
	end
	for _, entry in Mokuhyo.entriesOf(stageId) do
		tasu("Mokuhyo", entry.id)
	end
	-- 上忍の一時退避と最終離脱（戦場の上忍の組の候補）と、敵軍の首領の決着の締め
	local haichi = Haichi.get(stageId) :: Haichi.Haichi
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
	for _, shime in Ketchaku.shime[stage.shuryo.tekigun] or {} do
		tasu("Shime", shime.id)
	end
	tasu("Uchitori", "Uchitori")
	return result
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
	local ids = iga1Ids()
	local kazu: { [string]: number } = {}
	local aru: { [string]: boolean } = {}
	local zenbu = 0
	for shurui, list in ids do
		kazu[shurui] = #list
		for _, id in list do
			if aru[id] then
				error(`{id} が 2 つの種類にある`, 0)
			end
			aru[id] = true
			zenbu += 1
			if MojiHyo.en[Serifu.keyOf(id)] == nil then
				error(`{shurui} の {id} が台詞の表に無い`, 0)
			end
		end
	end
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
	expect(#MojiHyoSerifu).toBe(48)
	for _, gyo in MojiHyoSerifu do
		if not aru[idOf(gyo[1])] then
			error(`{gyo[1]} は伊賀第1ステージで出る台詞でない`, 0)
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
	"表に行の無い台詞（伊賀2・伊賀3 など）は、英語の画面でも台本の日本語のまま出て、落ちない",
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
			-- 伊賀2 の行は表に無い
			local iga2 = Serifu.textOf("Iga2ShinAtoza1") :: string
			expect(MojiHyo.en[Serifu.keyOf("Iga2ShinAtoza1")]).toBe(nil)
			expect(Serifu.hyojiOf("Iga2ShinAtoza1", iga2, "en")).toBe(iga2)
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
			local iga2 = Serifu.fugoOf("Iga2ShinAtoza1") :: string
			expect(Moji.toku(iga2, "ja")).toBe(Serifu.textOf("Iga2ShinAtoza1"))
			expect(Moji.toku(iga2, "en")).toBe(Serifu.textOf("Iga2ShinAtoza1"))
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
		end
	end
)

-- 対訳表（docs/i18n/serifu-iga1.md）の行（| `キー` | 話者 | 日本語 | 英訳 | 備考 |）をキーで引く
local function taiyakuRows(): ({ [string]: { string } }, number)
	local doc = testkit.readFile("docs/i18n/serifu-iga1.md")
	if doc == nil then
		error("docs/i18n/serifu-iga1.md が無い", 0)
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
				error(`対訳表に {key} の行が 2 つある`, 0)
			end
			rows[key] = cells
			kazu += 1
		end
	end
	return rows, kazu
end

test(
	"対訳表（docs/i18n/serifu-iga1.md）の日本語と英訳が、台詞の表と同じ（表を直したら対訳表の同じ行も直す）",
	function()
		local rows, kazu = taiyakuRows()
		expect(kazu).toBe(#MojiHyoSerifu)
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
