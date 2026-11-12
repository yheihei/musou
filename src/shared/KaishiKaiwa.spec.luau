--!strict
local Config = require("./Config")
local EventScenes = require("./EventScenes")
local KaishiKaiwa = require("./KaishiKaiwa")
local SenkyoSerifu = require("./SenkyoSerifu")
local Serifu = require("./Serifu")
local Stages = require("./Stages")
local TaihiSerifu = require("./TaihiSerifu")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local SCENE = "Iga1Start"
-- 開始のイベントシーンの台本の行（docs/story/iga-1.md の S 行。本人の原稿の短縮版の 6 行。#184 の PM判断 2026-11-12 17:51）
local SCENE_IDS = {
	"Iga1Start.S01",
	"Iga1Start.S02",
	"Iga1Start.S04",
	"Iga1Start.S05",
	"Iga1Start.S06",
	"Iga1Start.S11",
}

local function idsOf(plan: { KaishiKaiwa.Line }): { string }
	local ids = {}
	for _, line in plan do
		table.insert(ids, line.id)
	end
	return ids
end

-- 前の版にあって、短縮版の原稿で外した行（開始の S03・S12・S13 と、出撃したキャラクターの S07〜S10）
local HAZUSHITA = { "S03", "S12", "S13", "S07", "S08", "S09", "S10" }
local SOSA = { "Jin", "Torika", "Sekishusai", "KanaOni" }

-- 操作キャラクター 4 人の出撃の組み合わせ（誰もいない・1人ずつ・…・4人。16 通り）
local function kumiawase(): { { string } }
	local result = {}
	for bits = 0, 15 do
		local kumi = {}
		for index, id in SOSA do
			if bit32.band(bits, bit32.lshift(1, index - 1)) ~= 0 then
				table.insert(kumi, id)
			end
		end
		table.insert(result, kumi)
	end
	return result
end

-- at が、前の行までの Serifu.battleTime（待ち 0 本）と台本の待ち（machi）の和か
local function expectAt(plan: { KaishiKaiwa.Line })
	local at = 0
	for _, line in plan do
		at += line.machi
		expect(line.at).toBeNear(at, 1e-9)
		at += Serifu.battleTime(line.text)
	end
	expect(KaishiKaiwa.nagasaOf(plan)).toBeNear(at, 1e-9)
end

test(
	"全体の既定はイベントシーンで、伊賀第1ステージの通常出撃だけ戦闘画面を既定にする",
	function()
		expect(Config.Kaishi.KaiwaKata).toBe("Scene")
		expect(Config.Kaishi.StageKata).toEqual({ Iga1 = "Sento" })
		expect(KaishiKaiwa.kiteiOf("Iga1")).toBe("Sento")
		-- ほかのステージ（同じ台本を使う試験用のステージを含む）と、ステージの無いときは全体の既定
		for id in Stages.definitions do
			if id ~= "Iga1" then
				expect(KaishiKaiwa.kiteiOf(id)).toBe("Scene")
			end
		end
		expect(KaishiKaiwa.kiteiOf(nil)).toBe("Scene")
		expect(KaishiKaiwa.kiteiOf("Shiranai")).toBe("Scene")
		-- ステージごとの既定は、定義にあるステージの、一覧にある型だけ
		for id, kata in Config.Kaishi.StageKata do
			expect(Stages.get(id) ~= nil).toBe(true)
			expect(table.find(KaishiKaiwa.kataNames, kata) ~= nil).toBe(true)
		end
		expect(table.find(KaishiKaiwa.kataNames, Config.Kaishi.KaiwaKata) ~= nil).toBe(true)
		expect(KaishiKaiwa.kiteiNoSetsumei()).toBe("Iga1 は Sento、ほかは Scene")
	end
)

test(
	"窓口の上書きは、どのステージの既定よりも先に使い、既定へ戻す指定は型の名前と重ならない",
	function()
		expect(KaishiKaiwa.kataOf(nil, "Iga1")).toBe("Sento")
		expect(KaishiKaiwa.kataOf("Scene", "Iga1")).toBe("Scene")
		expect(KaishiKaiwa.kataOf("Sento", "Iga1")).toBe("Sento")
		expect(KaishiKaiwa.kataOf(nil, "Test")).toBe("Scene")
		expect(KaishiKaiwa.kataOf("Sento", "Test")).toBe("Sento")
		expect(KaishiKaiwa.kataOf(nil)).toBe("Scene")
		expect(KaishiKaiwa.kataOf("Sento")).toBe("Sento")
		-- 一覧に無い値（既定へ戻す指定の名前を含む）は上書きにならず、ステージの既定
		expect(table.find(KaishiKaiwa.kataNames, KaishiKaiwa.KITEI)).toBe(nil)
		for _, name in { "Shiranai", KaishiKaiwa.KITEI, 1 } :: { any } do
			expect(KaishiKaiwa.uwagakiOf(name)).toBe(nil)
			expect(KaishiKaiwa.kataOf(name, "Iga1")).toBe("Sento")
			expect(KaishiKaiwa.kataOf(name, "Test")).toBe("Scene")
		end
		expect(KaishiKaiwa.uwagakiOf(nil)).toBe(nil)
		expect(KaishiKaiwa.uwagakiOf("Scene")).toBe("Scene")
		expect(KaishiKaiwa.uwagakiOf("Sento")).toBe("Sento")
	end
)

test(
	"戦闘画面で流すのは、型が Sento で、台詞のある開始のイベントシーンを持つステージだけ",
	function()
		local iga1 = Stages.get("Iga1") :: Stages.Stage
		local gundan = Stages.get("Iga1Gundan") :: Stages.Stage
		local shiken = Stages.get("Test") :: Stages.Stage
		expect(iga1.eventScenes.start).toBe(SCENE)
		-- 伊賀第1ステージの通常出撃は、窓口の指定が無くても戦闘画面。窓口の Scene でイベントシーンへ戻せる
		expect(KaishiKaiwa.sentoSceneOf(nil, iga1.eventScenes.start, iga1.id)).toBe(SCENE)
		expect(KaishiKaiwa.sentoSceneOf("Sento", iga1.eventScenes.start, iga1.id)).toBe(SCENE)
		expect(KaishiKaiwa.sentoSceneOf("Scene", iga1.eventScenes.start, iga1.id)).toBe(nil)
		-- 同じ台本を使う試験用のステージは、窓口で Sento にしたときだけ
		expect(gundan.eventScenes.start).toBe(SCENE)
		expect(KaishiKaiwa.sentoSceneOf(nil, gundan.eventScenes.start, gundan.id)).toBe(nil)
		expect(KaishiKaiwa.sentoSceneOf("Sento", gundan.eventScenes.start, gundan.id)).toBe(SCENE)
		-- ステージを渡さなければ全体の既定
		expect(KaishiKaiwa.sentoSceneOf(nil, iga1.eventScenes.start)).toBe(nil)
		expect(KaishiKaiwa.sentoSceneOf("Sento", iga1.eventScenes.start)).toBe(SCENE)
		-- 開始のイベントシーンの無いステージと、定義に無いシーンはすぐ戦闘へ進む今までどおり
		expect(shiken.eventScenes.start).toBe(nil)
		expect(KaishiKaiwa.sentoSceneOf("Sento", shiken.eventScenes.start, shiken.id)).toBe(nil)
		expect(KaishiKaiwa.sentoSceneOf("Sento", "Shiranai", iga1.id)).toBe(nil)
	end
)

test(
	"計画は、誰が何人で出撃しても同じ台本の6行で、ハヤテの S11 で終わる（出撃したキャラクターの一言は続けない）",
	function()
		local kumi = kumiawase()
		expect(#kumi).toBe(16)
		for _, stageId in { "Iga1", "Iga1Gundan" } do
			for _, sortied in kumi do
				local plan = KaishiKaiwa.planOf(SCENE, stageId, sortied)
				expect(idsOf(plan)).toEqual(SCENE_IDS)
				expect(plan[#plan].speaker).toBe("Hayate")
				expectAt(plan)
				for _, line in plan do
					expect(line.entry).toBe(nil)
					expect(table.find(SOSA, line.speaker)).toBe(nil)
				end
				-- サーバーが1本ずつ送るので、同じ時刻の行は無い（クライアントの順番待ちの上限に頼らない）
				for index = 2, #plan do
					expect(plan[index].at > plan[index - 1].at).toBe(true)
				end
			end
		end
		expect(KaishiKaiwa.nagasaOf({})).toBe(0)
	end
)

test(
	"外した7行（S03・S12・S13・S07〜S10）は、通常の出撃（Sento）でもシーン（Scene）でもスキップの後でも、誰で出撃しても出ない",
	function()
		local scene = EventScenes.get(SCENE) :: EventScenes.EventScene
		local hazushitaBun = {
			"…承知しました。もう止めはしません",
			"このカルマ、地獄だろうとなんだろうとあなたを守りきってみせましょう",
			"ふん！ 子供扱いするか。見ていろ",
			"絵巻でまた戦...か。嫌な風だ",
			"言いがかりで里の花を踏むなら、毒でお返しします",
			"覚えのない喧嘩か。得物を取り上げてから、話を聞こう",
			"もぉおお…！ こんな朝早くに起こすなんて、お肌に悪いじゃない",
			-- 前の版の S11
			"言いがかりだ。だが、口で止まる兵ではない。伊賀の忍よ、出撃せよ！",
		}
		local kaishi: SenkyoSerifu.Henka = { kikkake = "Kaishi" }
		for _, sortied in kumiawase() do
			local shutsugeki: { [string]: boolean } = {}
			for _, id in sortied do
				shutsugeki[id] = true
			end
			-- 通常の出撃（Sento）の計画
			for _, line in KaishiKaiwa.planOf(SCENE, "Iga1", sortied) do
				for _, id in HAZUSHITA do
					expect(line.id ~= KaishiKaiwa.serifuIdOf(SCENE, id)).toBe(true)
					expect(line.id ~= `Iga1{id}`).toBe(true)
				end
				expect(table.find(hazushitaBun, line.text)).toBe(nil)
			end
			-- 試験用のシーン（Scene）の手順
			for _, step in EventScenes.stepsOf(scene, { sortied = shutsugeki, taijo = {} }) do
				expect(table.find(HAZUSHITA, step.id :: any)).toBe(nil)
				expect(table.find(hazushitaBun, step.text :: any)).toBe(nil)
			end
			-- シーンを見終えた後とスキップした後の、戦闘の始まり（Kaishi）の行
			for _, stageId in { "Iga1", "Iga1Gundan", "Iga1Haiboku" } do
				expect(SenkyoSerifu.pick(SenkyoSerifu.nagareruOf(stageId), kaishi, {}, shutsugeki)).toEqual({})
			end
		end
		-- 文そのものを、台詞の表にもどのシーンの台本にも残していない（どの経路からも引けない）
		for _, id in HAZUSHITA do
			expect(KaishiKaiwa.textOf(KaishiKaiwa.serifuIdOf(SCENE, id))).toBe(nil)
			expect(KaishiKaiwa.textOf(`Iga1{id}`)).toBe(nil)
			expect(Serifu.monogatariIds[`Iga1{id}`]).toBe(nil)
		end
		for _, bun in hazushitaBun do
			for _, text in Serifu.definitions do
				expect(text ~= bun).toBe(true)
			end
			for _, teigi in EventScenes.definitions do
				for _, step in teigi.steps or {} do
					expect(step.text ~= bun).toBe(true)
				end
			end
		end
	end
)

test(
	"S04 を出しきってから S05 を出すまで Config の 2 秒を空け、S05 は先送りせずその時刻に送る（通常の出撃。#184 の PM判断 2026-11-12 17:51）",
	function()
		local machi = Config.Kaishi.Iga1ShingunMachi
		expect(machi).toBe(2)
		local plan = KaishiKaiwa.planOf(SCENE, "Iga1", { "Jin" })
		local s04, s05 = plan[3], plan[4]
		expect(s04.id).toBe("Iga1Start.S04")
		expect(s05.id).toBe("Iga1Start.S05")
		expect(s05.machi).toBe(machi)
		expect(s05.at).toBeNear(s04.at + Serifu.battleTime(s04.text) + machi, 1e-9)
		-- 待ちはこの1か所だけ
		for index, line in plan do
			expect(line.machi).toBe(if index == 4 then machi else 0)
		end
		-- 先に並べると、前の行を出しきってすぐ出て待ちが消えるので、出る時刻に送る
		expect(KaishiKaiwa.okuruOf(s05.at, s05.machi)).toBe(s05.at)
		expect(KaishiKaiwa.okuruOf(s05.at, s05.machi) >= s04.at + Serifu.battleTime(s04.text) + machi - 1e-9).toBe(true)
		-- 試験用のシーン（Scene）でも、S04 を送ってから S05 までに同じ秒数の Wait がある
		local scene = EventScenes.get(SCENE) :: EventScenes.EventScene
		local at: { [string]: number } = {}
		for _, item in EventScenes.schedule(scene, { sortied = { Jin = true }, taijo = {} }) do
			if item.step.kind == "Serifu" then
				at[item.step.id :: string] = item.at
			end
		end
		local s04Text = KaishiKaiwa.textOf("Iga1Start.S04") :: string
		expect(at.S05 - at.S04).toBeNear(Serifu.lineTime(s04Text) + machi, 1e-9)
		-- 印の無い Wait（カメラや役者の動きを待つだけ）は、Sento の計画に数えない
		local shiken = KaishiKaiwa.planOf("Shiken", "Test", {})
		expect(#shiken > 0).toBe(true)
		for _, line in shiken do
			expect(line.machi).toBe(0)
		end
		expectAt(shiken)
	end
)

test(
	"2本目からは前の行を出しきる少し前に送り、順番待ちに並ぶのは1本だけ（出る時刻は変えない。待ちの後の行は出る時刻に送る）",
	function()
		local saki = Config.Kaishi.SentoSakiokuri
		expect(saki > 0).toBe(true)
		local plan = KaishiKaiwa.planOf(SCENE, "Iga1", { "Jin", "Torika", "Sekishusai", "KanaOni" })
		expect(KaishiKaiwa.okuruOf(plan[1].at, plan[1].machi)).toBe(0)
		for index = 2, #plan do
			local okuru = KaishiKaiwa.okuruOf(plan[index].at, plan[index].machi)
			expect(okuru).toBeNear(plan[index].at - (if plan[index].machi > 0 then 0 else saki), 1e-9)
			-- 前の行が出てから送る（前の行より先には届かない）
			expect(okuru > plan[index - 1].at).toBe(true)
		end
		-- 待ちを渡さなければ今までどおり先送りする
		expect(KaishiKaiwa.okuruOf(10)).toBeNear(10 - saki, 1e-9)
		expect(KaishiKaiwa.okuruOf(10, 0)).toBeNear(10 - saki, 1e-9)
	end
)

test(
	"計画の行の話者・表情・文は、開始のイベントシーンの台本の行をそのまま引く",
	function()
		local scene = EventScenes.get(SCENE) :: EventScenes.EventScene
		local serifu = {}
		for _, step in scene.steps :: { EventScenes.Step } do
			if step.kind == "Serifu" then
				table.insert(serifu, step)
			end
		end
		local plan = KaishiKaiwa.planOf(SCENE, "Iga1", { "Jin" })
		expect(#serifu).toBe(6)
		expect(#plan).toBe(6)
		for index, step in serifu do
			local line = plan[index]
			expect(line.id).toBe(KaishiKaiwa.serifuIdOf(SCENE, step.id :: string))
			expect(line.speaker).toBe(step.speaker)
			expect(line.hyojo).toBe(step.hyojo)
			expect(line.text).toBe(step.text)
			expect(line.entry).toBe(nil)
			-- 送った台詞 ID から、サーバーとクライアントが同じ文を引ける
			expect(KaishiKaiwa.textOf(line.id)).toBe(step.text)
		end
		expect(plan[6].text).toBe(
			"なにを血迷ったことを...言いがかりだ！ そんなものは知らん！"
		)
	end
)

test(
	"台詞 ID の文は、Serifu.luau の表とシーンの台本のどちらからも引け、どちらにも無ければ nil",
	function()
		expect(KaishiKaiwa.textOf("Iga1B25")).toBe(Serifu.textOf("Iga1B25"))
		expect(KaishiKaiwa.textOf("Iga1B25") ~= nil).toBe(true)
		expect(KaishiKaiwa.textOf("Iga1Start.S05")).toBe(
			"風魔が攻めてきている...？ バカな...！ 何の利がある"
		)
		expect(KaishiKaiwa.textOf("Iga1Start.S07")).toBe(nil)
		expect(KaishiKaiwa.textOf("Shiranai.S01")).toBe(nil)
		expect(KaishiKaiwa.textOf("Iga1Start")).toBe(nil)
		expect(KaishiKaiwa.textOf("Shiranai")).toBe(nil)
		-- シーンの行の ID は Serifu.luau の表の ID と重ならない
		for _, id in SCENE_IDS do
			expect(Serifu.textOf(id)).toBe(nil)
		end
	end
)

-- ここから下は、クライアントの順番待ちの点検（#87 の PM判断 2026-11-10「会話が戦況台詞で遅れ続ける問題を点検」「台本の欠落・
-- 勝敗後への持越しを防ぐ」と、#125 の同日の PM判断「開始・物語の必須行を混雑だけで早送りせず」）。
-- サーバーは計画の時刻（okuruOf）どおりに開始の行を1本ずつ送り、クライアントの進みを待たない。戦況の台詞が間に届くと、
-- その台詞を出す秒数だけクライアントが遅れ、遅れの分だけ開始の行が順番待ちに並ぶ

local YONIN = { "Jin", "Torika", "Sekishusai", "KanaOni" }

-- クライアントへ届く台詞（at は戦闘のフェーズの開始からの秒）
type Todoke = { at: number, id: string, speaker: string }
-- クライアントが出した台詞。hajime は出し始めた秒、byo は出しておいた秒
type Deta = { id: string, hajime: number, byo: number }
type Machi = { id: string, speaker: string, at: number, text: string }

-- SerifuController と同じ進み方で、届いた台詞 todoke を出す。TaihiSerifu.ireru で順番待ちへ入れ、TaihiSerifu.tsugi で次の1本を
-- 取り出し、1本を Serifu.battleTime（出し始めるときの待ちの数と、物語の行かを渡す）秒出す。出した台詞（出した順）と、順番待ちの
-- 一番長かった数を返す。todoke は at の順（同じ at は並びの順）に届く
local function nagasu(todoke: { Todoke }): ({ Deta }, number)
	local narabi = {}
	for index, item in todoke do
		table.insert(narabi, { jun = index, item = item })
	end
	table.sort(narabi, function(a, b)
		if a.item.at ~= b.item.at then
			return a.item.at < b.item.at
		end
		return a.jun < b.jun
	end)
	local queue: Serifu.BattleQueue<Machi> = Serifu.newBattleQueue()
	local generation = 0
	-- 出している1本を出し終える秒。何も出していなければ nil
	local owari: number? = nil
	local deta: { Deta } = {}
	local saidai = 0
	local function susumu(made: number)
		while owari and owari <= made do
			local line = TaihiSerifu.tsugi(queue, generation, owari)
			if not line then
				owari = nil
				break
			end
			local byo = Serifu.battleTime(line.text, #queue.items, Serifu.isMonogatari(line.id))
			table.insert(deta, { id = line.id, hajime = owari, byo = byo })
			owari += byo
		end
	end
	for _, entry in narabi do
		local item = entry.item
		susumu(item.at)
		local line: Machi =
			{ id = item.id, speaker = item.speaker, at = item.at, text = KaishiKaiwa.textOf(item.id) :: string }
		local hajimeru = TaihiSerifu.ireru(queue, line)
		saidai = math.max(saidai, #queue.items)
		if hajimeru then
			generation = hajimeru
			owari = item.at
			susumu(item.at)
		end
	end
	susumu(math.huge)
	return deta, saidai
end

-- 計画 plan の行を、サーバーが送る時刻に届く台詞にする
local function todokeOf(plan: { KaishiKaiwa.Line }): { Todoke }
	local result = {}
	for _, line in plan do
		table.insert(result, { at = KaishiKaiwa.okuruOf(line.at, line.machi), id = line.id, speaker = line.speaker })
	end
	return result
end

local function detaOf(deta: { Deta }, id: string): Deta?
	for _, item in deta do
		if item.id == id then
			return item
		end
	end
	return nil
end

-- 計画 plan の行が、deta に全部・計画の順で・文の長さの秒数のまま（早送りなし）出ているか。出ていれば、計画の時刻からの一番大きい遅れ
local function okureOf(plan: { KaishiKaiwa.Line }, deta: { Deta }): number?
	local okure = 0
	local mae = -1
	for _, line in plan do
		local item = detaOf(deta, line.id)
		if not item or item.hajime <= mae or math.abs(item.byo - Serifu.battleTime(line.text)) > 1e-9 then
			return nil
		end
		mae = item.hajime
		okure = math.max(okure, item.hajime - line.at)
	end
	return okure
end

test(
	"伊賀1の開始の行は、何人でも 6 行・40.4 秒（S04 の後の 2 秒を含む。最後の S11 は 33.8 秒に出る）",
	function()
		-- 前の版は 1 人で 10 行・61.8〜62.8 秒、4 人で 13 行・80.1 秒。最初の目標「アウンを撃破せよ！」は最後の行の後に出る
		for _, sortied in { {}, { "Jin" }, { "KanaOni" }, YONIN } do
			local plan = KaishiKaiwa.planOf(SCENE, "Iga1", sortied)
			expect(#plan).toBe(6)
			expect(plan[4].id).toBe("Iga1Start.S05")
			-- S04 は 13.6 秒から 19.6 秒まで。2 秒空けて S05
			expect(plan[3].at).toBeNear(13.6, 1e-6)
			expect(plan[4].at).toBeNear(21.6, 1e-6)
			expect(plan[6].id).toBe("Iga1Start.S11")
			expect(plan[6].at).toBeNear(33.8, 1e-6)
			expect(KaishiKaiwa.nagasaOf(plan)).toBeNear(40.4, 1e-6)
		end
	end
)

test(
	"戦況の台詞が挟まらなければ、開始の行は計画の時刻に出て、順番待ちに並ぶのは1本まで（早送りの条件に届かない）",
	function()
		for _, sortied in { { "Jin" }, { "KanaOni" }, YONIN } do
			local plan = KaishiKaiwa.planOf(SCENE, "Iga1", sortied)
			local deta, saidai = nagasu(todokeOf(plan))
			expect(#deta).toBe(#plan)
			-- S04 を出しきった 19.6 秒から S05 の 21.6 秒まで、枠は空く（待ちが消えていない）
			expect(deta[3].hajime + deta[3].byo).toBeNear(deta[4].hajime - Config.Kaishi.Iga1ShingunMachi, 1e-9)
			expect(saidai).toBe(1)
			expect(saidai < Config.Serifu.BattleIsogiMachi).toBe(true)
			for index, line in plan do
				expect(deta[index].id).toBe(line.id)
				expect(deta[index].hajime).toBeNear(line.at, 1e-9)
			end
			expect(okureOf(plan, deta)).toBeNear(0, 1e-9)
		end
	end
)

test(
	"アウンとカルマの出現の台詞が開始の間のいつ届いても、開始の行は落ちず、台本の順のまま早送りされない",
	function()
		-- 開始の間に前へ走ると、アウン（B25）とカルマ（B26・B27）の個体が出て台詞が届く。どれも台本の行（物語の行）
		local hasamu = {
			{ id = "Iga1B25", speaker = "Aun" },
			{ id = "Iga1B26", speaker = "Karma" },
			{ id = "Iga1B27", speaker = "Hayate" },
		}
		local nobi = 0
		for _, item in hasamu do
			expect(Serifu.isMonogatari(item.id)).toBe(true)
			nobi += Serifu.battleTime(Serifu.textOf(item.id) :: string)
		end
		expect(nobi).toBeNear(17.6, 1e-6)
		for _, sortied in { { "Jin" }, YONIN } do
			local plan = KaishiKaiwa.planOf(SCENE, "Iga1", sortied)
			local nagasa = KaishiKaiwa.nagasaOf(plan)
			local saidaiMachi, saidaiOkure, saidaiOwari = 0, 0, 0
			-- アウンの出現 aun 秒と、カルマの出現 karma 秒（B26 と B27 は同じ変化で続けて届く）を、開始の間の 1.5 秒きざみで全部試す
			local aun = 0
			while aun <= nagasa do
				local karma = 0
				while karma <= nagasa do
					local todoke = todokeOf(plan)
					table.insert(todoke, { at = aun, id = hasamu[1].id, speaker = hasamu[1].speaker })
					table.insert(todoke, { at = karma, id = hasamu[2].id, speaker = hasamu[2].speaker })
					table.insert(todoke, { at = karma, id = hasamu[3].id, speaker = hasamu[3].speaker })
					local deta, saidai = nagasu(todoke)
					local okure = okureOf(plan, deta)
					if #deta ~= #todoke or okure == nil then
						error(
							`aun {aun} karma {karma} で開始の行が落ちたか、順が変わったか、早送りされた`
						)
					end
					saidaiMachi = math.max(saidaiMachi, saidai)
					saidaiOkure = math.max(saidaiOkure, okure :: number)
					saidaiOwari = math.max(saidaiOwari, deta[#deta].hajime + deta[#deta].byo)
					karma += 1.5
				end
				aun += 1.5
			end
			-- 待ちは一番多くて 4 本（上限 8 の半分）。遅れは挟まった 3 本を出す秒数（17.6 秒）までで、増え続けない
			expect(saidaiMachi).toBe(4)
			expect(saidaiMachi < Config.Serifu.BattleQueueMax).toBe(true)
			expect(saidaiOkure <= nobi + 1e-6).toBe(true)
			expect(saidaiOwari <= nagasa + nobi + 1e-6).toBe(true)
		end
		-- 3本とも 20 秒に挟まると、S04 の後の空き（19.6〜21.6 秒）の残り 1.6 秒を使うので、最後の行を出しきるのは
		-- 40.4 + 17.6 - 1.6 = 56.4 秒
		local yonin = KaishiKaiwa.planOf(SCENE, "Iga1", YONIN)
		local todoke = todokeOf(yonin)
		for _, item in hasamu do
			table.insert(todoke, { at = 20, id = item.id, speaker = item.speaker })
		end
		local deta = nagasu(todoke)
		expect(deta[#deta].id).toBe("Iga1Start.S11")
		expect(deta[#deta].hajime + deta[#deta].byo).toBeNear(56.4, 1e-6)
	end
)

test(
	"開始の間に出現の台詞と一時退避が重なっても、同じ瞬間に届くのが 7 本までなら開始の行は落ちない（順番待ちの上限 8）",
	function()
		local plan = KaishiKaiwa.planOf(SCENE, "Iga1", YONIN)
		local nagasa = KaishiKaiwa.nagasaOf(plan)
		-- 出現の 3 本と、アウン・カルマ・味方の上忍 2 人の一時退避（どれも同じ瞬間。開始の 40 秒には起きにくい重なり）
		local kasanari = {
			{ id = "Iga1B25", speaker = "Aun" },
			{ id = "Iga1B26", speaker = "Karma" },
			{ id = "Iga1B27", speaker = "Hayate" },
			{ id = "TaihiAun1", speaker = "Aun" },
			{ id = "TaihiKarma1", speaker = "Karma" },
			{ id = "TaihiIga1", speaker = "ShikenJonin3" },
			{ id = "TaihiIga2", speaker = "ShikenJonin6" },
		}
		expect(#kasanari).toBe(Config.Serifu.BattleQueueMax - 1)
		local at = 0
		while at <= nagasa do
			local todoke = todokeOf(plan)
			for _, item in kasanari do
				table.insert(todoke, { at = at, id = item.id, speaker = item.speaker })
			end
			local deta, saidai = nagasu(todoke)
			if okureOf(plan, deta) == nil then
				error(
					`{at} 秒に 7 本が重なって、開始の行が落ちたか、順が変わったか、早送りされた`
				)
			end
			expect(saidai <= Config.Serifu.BattleQueueMax).toBe(true)
			-- 出現の 3 本（台本の行）も落ちない
			for index = 1, 3 do
				expect(detaOf(deta, kasanari[index].id) ~= nil).toBe(true)
			end
			at += 0.1
		end
	end
)

test(
	"開始の会話の途中で決着したら、出している行と待っている行を捨て、勝敗の後へ持ち越さない",
	function()
		local plan = KaishiKaiwa.planOf(SCENE, "Iga1", YONIN)
		local queue: Serifu.BattleQueue<string> = Serifu.newBattleQueue()
		-- S04 を出している間に、アウンの出現の台詞と次の S05 が待っている
		local generation = Serifu.push(queue, plan[4].id) :: number
		expect(Serifu.nextOf(queue, generation)).toBe(plan[4].id)
		Serifu.push(queue, "Iga1B25")
		Serifu.push(queue, plan[5].id)
		-- 決着（PartyState のフェーズが Battle から Ketchaku へ）。SerifuController は leftBattle で discard し、枠を隠す
		expect(Serifu.leftBattle("Battle", "Ketchaku")).toBe(true)
		expect(Serifu.discard(queue)).toBe(2)
		expect(Serifu.nextOf(queue, generation)).toBe(nil)
		expect(Serifu.isCurrent(queue, generation)).toBe(false)
		-- 決着の後に届く締め台詞は新しい処理で、開始の行を挟まずに出る
		local tsugi = Serifu.push(queue, "KetchakuAtozaShori") :: number
		expect(Serifu.nextOf(queue, tsugi)).toBe("KetchakuAtozaShori")
		expect(Serifu.nextOf(queue, tsugi)).toBe(nil)
	end
)
