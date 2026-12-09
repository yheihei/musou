--!strict
local Config = require("./Config")
local EventScenes = require("./EventScenes")
local Haichi = require("./Haichi")
local Serifu = require("./Serifu")
local StagePhase = require("./StagePhase")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("シーンの ID は表のキーと一致し、長さは正の秒数で、台本に誤りが無い", function()
	for key, scene in EventScenes.definitions do
		expect(scene.id).toBe(key)
		expect(EventScenes.durationOf(scene) > 0).toBe(true)
		expect(EventScenes.check(scene)).toEqual({})
	end
end)

test(
	"ステージに登録したシーンは定義表にあり、ストーリーのステージには試験用のシーンを登録しない",
	function()
		for _, stage in Stages.definitions do
			for _, id in { stage.eventScenes.start, stage.eventScenes.victory, stage.eventScenes.defeat } do
				if id then
					local scene = EventScenes.get(id)
					expect(scene ~= nil).toBe(true)
					if not stage.shiken then
						expect((scene :: EventScenes.EventScene).shiken).toBe(nil)
					end
				end
			end
		end
	end
)

test("試験用のシーンがあり、ID が無いか定義に無いシーンは nil", function()
	local shiken = EventScenes.get("Shiken")
	expect(shiken ~= nil and shiken.shiken).toBe(true)
	expect(EventScenes.get(nil)).toBe(nil)
	expect(EventScenes.get("NoSuchScene")).toBe(nil)
end)

local SAMPLE: EventScenes.EventScene = {
	id = "Sample",
	steps = {
		{ kind = "Camera", shot = "A" },
		{ kind = "Appear", yakusha = "Hayate" },
		{ kind = "Move", yakusha = "Hayate", x = 0, z = 5, time = 3 },
		{ kind = "Wait", time = 1 },
		{ kind = "Serifu", speaker = "Hayate", hyojo = "Tsujo", text = "行くぞ。" },
		{ kind = "Camera", shot = "B", time = 2 },
		{ kind = "Exit", yakusha = "Hayate" },
	},
}

test(
	"台詞と待ちだけが次の手順を待たせ、カメラと移動は動いている間に次へ進む",
	function()
		local times = {}
		for _, item in EventScenes.schedule(SAMPLE) do
			table.insert(times, item.at)
		end
		local line = Serifu.lineTime("行くぞ。")
		expect(times).toEqual({ 0, 0, 0, 0, 1, 1 + line, 1 + line })
	end
)

test("長さは、どの手順の動きと台詞も終わる時刻", function()
	local line = Serifu.lineTime("行くぞ。")
	-- 最後のカメラは 1 + 台詞 で始まり 2 秒かかる。移動は 0 から 3 秒
	expect(EventScenes.lengthOf(SAMPLE)).toBeNear(math.max(3, 1 + line + 2))
	expect(EventScenes.durationOf(SAMPLE)).toBeNear(EventScenes.lengthOf(SAMPLE))
	local fixed = table.clone(SAMPLE)
	fixed.duration = 30
	expect(EventScenes.durationOf(fixed)).toBe(30)
	expect(EventScenes.durationOf({ id = "Empty" }) > 0).toBe(true)
	expect(EventScenes.schedule({ id = "Empty" })).toEqual({})
end)

test("姿を出す役者とカメラのショットを、初めて出る順に並べる", function()
	local scene: EventScenes.EventScene = {
		id = "Order",
		steps = {
			{ kind = "Camera", shot = "B" },
			{ kind = "Appear", yakusha = "Player1" },
			{ kind = "Serifu", speaker = "Narrator", hyojo = "Tsujo", text = "語り" },
			{ kind = "Appear", yakusha = "Hayate" },
			{ kind = "Camera", shot = "A" },
			{ kind = "Camera", shot = "B" },
		},
	}
	expect(EventScenes.yakushaOf(scene)).toEqual({ "Player1", "Hayate" })
	expect(EventScenes.shotsOf(scene)).toEqual({ "B", "A" })
end)

test("出撃したプレイヤーの役者の名前と出撃した順番を行き来できる", function()
	expect(EventScenes.playerYakusha(2)).toBe("Player2")
	expect(EventScenes.playerIndexOf("Player4")).toBe(4)
	expect(EventScenes.playerIndexOf("Hayate")).toBe(nil)
	expect(EventScenes.playerIndexOf("Player0")).toBe(nil)
	expect(EventScenes.playerIndexOf("Player")).toBe(nil)
end)

test("台本の誤りを見つける", function()
	local scene: EventScenes.EventScene = {
		id = "Broken",
		steps = {
			{ kind = "Camera" },
			{ kind = "Move", yakusha = "Hayate", x = 0, z = 1, time = 1 },
			{ kind = "Appear", yakusha = "Hayate" },
			{ kind = "Move", yakusha = "Hayate", time = 1 },
			{ kind = "Serifu", speaker = "Hayate", hyojo = "Warai" :: any, text = "はは" },
			{ kind = "Wait" },
			{ kind = "Exit", yakusha = "Hayate" },
			{ kind = "Exit", yakusha = "Hayate" },
		},
	}
	expect(EventScenes.check(scene)).toEqual({
		"Broken の 1 番目の Camera にショットが無い",
		"Broken の 2 番目の Move の役者 Hayate は出ていない",
		"Broken の 4 番目の Move に歩く先か秒数が無い",
		"Broken の 5 番目の Serifu の表情 Warai は無い",
		"Broken の 6 番目の Wait に秒数が無い",
		"Broken の 8 番目の Exit の役者 Hayate は出ていない",
	})
end)

test(
	"試験用ステージの目印に、試験用のシーンのショットと役者がそろっている",
	function()
		local mejirushi = (Haichi.get("Test") :: Haichi.Haichi).shikenMejirushi :: Haichi.ShikenMejirushi
		local scenes = mejirushi.eventScene :: { [string]: Haichi.EventSceneIchi }
		local shiken = EventScenes.get("Shiken") :: EventScenes.EventScene
		local ichi = scenes.Shiken
		expect(ichi ~= nil).toBe(true)
		for _, shot in EventScenes.shotsOf(shiken) do
			expect(ichi.camera[shot] ~= nil).toBe(true)
		end
		for _, name in EventScenes.yakushaOf(shiken) do
			expect(ichi.yakusha[name] ~= nil).toBe(true)
		end
		for sceneId in scenes do
			expect(EventScenes.get(sceneId) ~= nil).toBe(true)
		end
	end
)

-- 台本（docs/story/iga-1.md）の表の行（| ID | 話者 | 表情 | 台詞 | 条件 |）を ID で引く
local function daihonRows(): { [string]: { string } }
	local doc = testkit.readFile("docs/story/iga-1.md") :: string
	local rows: { [string]: { string } } = {}
	for line in string.gmatch(doc, "[^\n]+") do
		local cells = {}
		for cell in string.gmatch(line, "|([^|]*)") do
			table.insert(cells, (string.gsub(cell, "^%s*(.-)%s*$", "%1")))
		end
		if #cells >= 5 and string.match(cells[1], "^[SEL]%d%d$") then
			rows[cells[1]] = cells
		end
	end
	return rows
end

local SPEAKER_NAMES = {
	Hayate = "ハヤテ",
	Atoza = "アトザ",
	Aun = "アウン",
	Karma = "カルマ",
	Jin = "刃",
	Torika = "酉花",
	Sekishusai = "石舟斎",
	KanaOni = "金鬼",
}
local HYOJO_NAMES = { Tsujo = "通常", Ikari = "怒り", Odoroki = "驚き", Yorokobi = "喜び", Kumon = "苦悶" }

test("伊賀1のイベントシーンの台詞は、本人の台本の同じ ID の行と同じ（#184）", function()
	local rows = daihonRows()
	local count = 0
	for _, sceneId in { "Iga1Start", "Iga1Victory", "Iga1Defeat" } do
		local scene = EventScenes.get(sceneId) :: EventScenes.EventScene
		for _, step in scene.steps or {} do
			if step.kind == "Serifu" then
				local row = rows[step.id :: string]
				expect(row ~= nil).toBe(true)
				expect(row[2]).toBe((SPEAKER_NAMES :: any)[step.speaker])
				expect(row[3]).toBe((HYOJO_NAMES :: any)[step.hyojo])
				expect(row[4]).toBe(step.text)
				count += 1
			end
		end
	end
	-- 開始 6・勝利 5・敗北 3（本人の原稿の短縮版への差し替え。#184 の PM判断 2026-11-12 17:51。開始の S03・S12・S13 と
	-- 出撃したキャラクターの S07〜S10 を外し、勝利の E02 を E02 と E09 に分けた）
	expect(count).toBe(14)
	-- 台本の表にも、外した行は残っていない
	for _, id in { "S03", "S12", "S13", "S07", "S08", "S09", "S10" } do
		expect(rows[id]).toBe(nil)
	end
end)

local function serifuIdsOf(scene: EventScenes.EventScene, joken: EventScenes.Joken?): { string }
	local ids = {}
	for _, step in EventScenes.stepsOf(scene, joken) do
		if step.kind == "Serifu" then
			table.insert(ids, step.id :: string)
		end
	end
	return ids
end

test("差し込みは、そのキャラクターが出撃しているときだけ流す（#184）", function()
	-- 伊賀1の勝利の差し込み（旧 E04〜E07）は確定原稿で外したので、仕組みは合成のシーンで確かめる
	local scene: EventScenes.EventScene = {
		id = "Sashikomi",
		senjo = true,
		steps = {
			{ kind = "Serifu", id = "A01", speaker = "Hayate", hyojo = "Tsujo", text = "あ" },
			{ kind = "Serifu", id = "A02", shutsugeki = "Jin", speaker = "Jin", hyojo = "Tsujo", text = "い" },
			{ kind = "Serifu", id = "A03", shutsugeki = "KanaOni", speaker = "KanaOni", hyojo = "Tsujo", text = "う" },
			{ kind = "Serifu", id = "A04", speaker = "Hayate", hyojo = "Tsujo", text = "え" },
		},
	}
	expect(serifuIdsOf(scene, { sortied = {}, taijo = {} })).toEqual({ "A01", "A04" })
	expect(serifuIdsOf(scene, { sortied = { Jin = true }, taijo = {} })).toEqual({ "A01", "A02", "A04" })
	expect(serifuIdsOf(scene, { sortied = { KanaOni = true }, taijo = {} })).toEqual({ "A01", "A03", "A04" })
	-- 伊賀1の勝利の会話は、誰が出撃していても同じ5行（操作キャラクターの差し込みは無い）
	local victory = EventScenes.get("Iga1Victory") :: EventScenes.EventScene
	local zenin = { sortied = { Jin = true, Torika = true, Sekishusai = true, KanaOni = true }, taijo = {} }
	expect(serifuIdsOf(victory, zenin)).toEqual({ "E01", "E02", "E09", "E03", "E08" })
	expect(serifuIdsOf(victory, { sortied = {}, taijo = {} })).toEqual({ "E01", "E02", "E09", "E03", "E08" })
end)

test(
	"開始のシーンは誰が出撃していても同じ6行で、ハヤテの S11 で終わる（#184 の PM判断 2026-11-12 17:51）",
	function()
		local start = EventScenes.get("Iga1Start") :: EventScenes.EventScene
		local zenin = { sortied = { Jin = true, Torika = true, Sekishusai = true, KanaOni = true }, taijo = {} }
		local ids = serifuIdsOf(start, zenin)
		expect(ids).toEqual({ "S01", "S02", "S04", "S05", "S06", "S11" })
		for _, id in { "Jin", "Torika", "Sekishusai", "KanaOni" } do
			expect(serifuIdsOf(start, { sortied = { [id] = true }, taijo = {} })).toEqual(ids)
		end
		-- 条件を省いても（スキップの集計や長さの計算）、最終離脱が何であっても同じ
		expect(serifuIdsOf(start)).toEqual(ids)
		expect(serifuIdsOf(start, { sortied = {}, taijo = { Aun = true, Karma = true } })).toEqual(ids)
		-- S04 の直後（S05 の前）に、Config の秒数の待ちが1つだけあり、Sento でも空ける印が付いている
		local machi = {}
		local mae: string? = nil
		for _, step in EventScenes.stepsOf(start, zenin) do
			if step.kind == "Serifu" then
				mae = step.id
			elseif step.kind == "Wait" then
				table.insert(machi, { mae = mae, time = step.time, sento = step.sento })
			end
		end
		expect(machi).toEqual({ { mae = "S04", time = Config.Kaishi.Iga1ShingunMachi, sento = true } })
		expect(Config.Kaishi.Iga1ShingunMachi).toBe(2)
		-- 誰が出撃していても同じ台本で、長さも変わらない
		expect(serifuIdsOf(start, { sortied = {}, taijo = {} })).toEqual(ids)
		expect(EventScenes.durationOf(start, zenin)).toBe(EventScenes.durationOf(start))
	end
)

test("敗北のシーンは、アウンの最終離脱で次の言葉が分かれる（#184）", function()
	local defeat = EventScenes.get("Iga1Defeat") :: EventScenes.EventScene
	expect(serifuIdsOf(defeat, { sortied = {}, taijo = {} })).toEqual({ "L01", "L02" })
	expect(serifuIdsOf(defeat, { sortied = {}, taijo = { Aun = true } })).toEqual({ "L01", "L03" })
	expect(serifuIdsOf(defeat, { sortied = {}, taijo = { Karma = true } })).toEqual({ "L01", "L02" })
end)

test("流さない手順は長さに数えず、役者も増やさない（#184）", function()
	local defeat = EventScenes.get("Iga1Defeat") :: EventScenes.EventScene
	local aun = { sortied = {}, taijo = {} }
	local atoza = { sortied = {}, taijo = { Aun = true } }
	local aunTime = EventScenes.durationOf(defeat, aun)
	local atozaTime = EventScenes.durationOf(defeat, atoza)
	-- 流す行の文の長さの分だけ違う（L03 は短縮版の原稿で長くなり、L02 より長い）
	expect(atozaTime > aunTime).toBe(true)
	expect(EventScenes.yakushaOf(defeat, aun)).toEqual({ "Hayate", "Aun" })
	expect(EventScenes.yakushaOf(defeat, atoza)).toEqual({ "Hayate", "Atoza" })
	-- 条件を省くと差し込みと taijo の手順は流さない
	expect(serifuIdsOf(defeat)).toEqual({ "L01", "L02" })
end)

test(
	"伊賀1の敗北のシーンは台本にある決着だけ流し、ほかはリザルトへ直行する（#184）",
	function()
		local scenes = (Stages.get("Iga1") :: Stages.Stage).eventScenes
		expect(StagePhase.sceneIdFor(scenes, "StartScene")).toBe("Iga1Start")
		-- 勝利の会話は決着の演出の中で流すので、終了のイベントシーンは流さない（#184 の PM判断 2026-11-10 の 2）
		expect(StagePhase.sceneIdFor(scenes, "EndScene", true, "TekigunHonjinSeiatsu")).toBe(nil)
		expect(StagePhase.sceneIdFor(scenes, "EndScene", true, "TekigunShuryoGekiha")).toBe(nil)
		expect(scenes.kachiKaiwa).toBe("Iga1Victory")
		expect(StagePhase.sceneIdFor(scenes, "EndScene", false, "MikatagunHonjinKanraku")).toBe("Iga1Defeat")
		expect(StagePhase.sceneIdFor(scenes, "EndScene", false, "MikatagunShuryoGekiha")).toBe("Iga1Defeat")
		expect(StagePhase.sceneIdFor(scenes, "EndScene", false, "SoloShibo")).toBe(nil)
		expect(StagePhase.sceneIdFor(scenes, "EndScene", false, "TimeUp")).toBe(nil)
		expect(StagePhase.sceneIdFor(scenes, "EndScene", false, "HeiryokuZero")).toBe(nil)
	end
)

test(
	"戦闘画面のまま流す会話は台詞と待ちだけで、話者はキャラクター ID（決着の演出の中で流す。#126）",
	function()
		local scene = EventScenes.get("Iga1Victory") :: EventScenes.EventScene
		expect(scene.senjo).toBe(true)
		expect(EventScenes.check(scene)).toEqual({})
		expect(EventScenes.yakushaOf(scene, { sortied = { Jin = true }, taijo = {} })).toEqual({})
		expect(EventScenes.shotsOf(scene)).toEqual({})
		-- 冒頭はアトザのやられ・退却の一言で、1 回だけ
		expect(serifuIdsOf(scene)).toEqual({ "E01", "E02", "E09", "E03", "E08" })
		local warui: EventScenes.EventScene = {
			id = "Warui",
			senjo = true,
			steps = {
				{ kind = "Camera", shot = "Zenkei" },
				{ kind = "Serifu", speaker = "Player1", hyojo = "Tsujo", text = "あ" },
			},
		}
		expect(#EventScenes.check(warui)).toBe(2)
	end
)

test(
	"寄せたショット（#415 の side④）: 伊賀4 の勝った後のシーンとエンディングだけ役者が画の高さの約 3 分の 1 に写る距離へ寄せ、ほかは今のまま",
	function()
		local c = Config.EventSceneYori
		for key, scene in EventScenes.definitions do
			local yori = EventScenes.yoriOf(scene)
			if key == "Iga4Kachi" or key == "Iga4Ending" then
				expect(scene.yori).toBe(1 / 3)
				local y = yori :: EventScenes.Yori
				-- 距離 d で見える縦の幅 2·d·tan(Fov/2) に、全高がちょうど 3 分の 1
				local mieru = 2 * y.kyori * math.tan(math.rad(c.Fov / 2))
				expect(math.abs(c.YakushaTakasa / mieru - 1 / 3) < 1e-6).toBe(true)
				-- Fov 70・全高 5 で約 10.7（今の引いたショットの下限 14 より近い）
				expect(y.kyori > 10 and y.kyori < 11.5).toBe(true)
				-- 目の高さから体の中ほどを見る（少し見下ろす）
				expect(y.takasa > y.miru).toBe(true)
			else
				expect(scene.yori).toBe(nil)
				expect(yori).toBe(nil)
			end
		end
		-- 欄の誤りは check が拾う
		local base = EventScenes.get("Iga4Kachi") :: EventScenes.EventScene
		local function kaeta(henko: { [string]: any }): EventScenes.EventScene
			local scene = table.clone(base) :: any
			for k, v in henko do
				scene[k] = v
			end
			return scene
		end
		expect(#EventScenes.check(kaeta({ yori = 0 }))).toBe(1)
		expect(#EventScenes.check(kaeta({ yori = 1.2 }))).toBe(1)
		expect(EventScenes.yoriOf(kaeta({ yori = 1.2 }))).toBe(nil)
		expect(#EventScenes.check(kaeta({ shotBasho = {} }))).toBe(1)
	end
)
