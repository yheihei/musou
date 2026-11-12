--!strict
local Config = require("./Config")
local EventScenes = require("./EventScenes")
local KaishiKaiwa = require("./KaishiKaiwa")
local Serifu = require("./Serifu")
local Stages = require("./Stages")
local TaihiSerifu = require("./TaihiSerifu")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local SCENE = "Iga1Start"
-- 開始のイベントシーンの台本の行（docs/story/iga-1.md の S 行のうち、シーンで流す行）
local SCENE_IDS = {
	"Iga1Start.S01",
	"Iga1Start.S02",
	"Iga1Start.S03",
	"Iga1Start.S12",
	"Iga1Start.S13",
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

-- at が、前の行までの Serifu.battleTime（待ち 0 本）の和か
local function expectAt(plan: { KaishiKaiwa.Line })
	local at = 0
	for _, line in plan do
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
	"1人（刃）の計画は、台本の9行を台本の順に流し、ハヤテの S11 の後に刃の一言だけを続ける",
	function()
		local plan = KaishiKaiwa.planOf(SCENE, "Iga1", { "Jin" })
		local ids = table.clone(SCENE_IDS)
		table.insert(ids, "Iga1S07")
		expect(idsOf(plan)).toEqual(ids)
		expect(plan[9].speaker).toBe("Hayate")
		expect(plan[10].speaker).toBe("Jin")
		expect(plan[10].at > plan[9].at).toBe(true)
		expectAt(plan)
	end
)

test(
	"4人の計画は、S11 の後に出撃しているキャラクターの一言を台本の順（刃→酉花→石舟斎→金鬼）に続ける",
	function()
		-- 出撃した順が逆でも、台本の順
		local plan = KaishiKaiwa.planOf(SCENE, "Iga1", { "KanaOni", "Sekishusai", "Torika", "Jin" })
		local ids = table.clone(SCENE_IDS)
		for _, id in { "Iga1S07", "Iga1S08", "Iga1S09", "Iga1S10" } do
			table.insert(ids, id)
		end
		expect(idsOf(plan)).toEqual(ids)
		local speakers = {}
		for index = 10, 13 do
			table.insert(speakers, plan[index].speaker)
		end
		expect(speakers).toEqual({ "Jin", "Torika", "Sekishusai", "KanaOni" })
		expectAt(plan)
		-- サーバーが1本ずつ送るので、同じ時刻の行は無い（クライアントの順番待ちの上限に頼らない）
		for index = 2, #plan do
			expect(plan[index].at > plan[index - 1].at).toBe(true)
		end
	end
)

test(
	"2本目からは前の行を出しきる少し前に送り、順番待ちに並ぶのは1本だけ（出る時刻は変えない）",
	function()
		local saki = Config.Kaishi.SentoSakiokuri
		expect(saki > 0).toBe(true)
		local plan = KaishiKaiwa.planOf(SCENE, "Iga1", { "Jin", "Torika", "Sekishusai", "KanaOni" })
		expect(KaishiKaiwa.okuruOf(plan[1].at)).toBe(0)
		for index = 2, #plan do
			local okuru = KaishiKaiwa.okuruOf(plan[index].at)
			expect(okuru).toBeNear(plan[index].at - saki, 1e-9)
			-- 前の行が出てから送る（前の行より先には届かない）
			expect(okuru > plan[index - 1].at).toBe(true)
		end
	end
)

test("出撃していないキャラクターの一言は計画に入れない", function()
	local plan = KaishiKaiwa.planOf(SCENE, "Iga1", { "Torika", "KanaOni" })
	expect(#plan).toBe(11)
	expect(plan[10].id).toBe("Iga1S08")
	expect(plan[11].id).toBe("Iga1S10")
	expect(#KaishiKaiwa.planOf(SCENE, "Iga1", {})).toBe(9)
	expect(KaishiKaiwa.nagasaOf({})).toBe(0)
end)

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
		expect(#serifu).toBe(9)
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
		expect((plan[10].entry :: any).id).toBe("Iga1S07")
		expect(plan[10].text).toBe(Serifu.textOf("Iga1S07"))
	end
)

test(
	"台詞 ID の文は、Serifu.luau の表とシーンの台本のどちらからも引け、どちらにも無ければ nil",
	function()
		expect(KaishiKaiwa.textOf("Iga1S07")).toBe(Serifu.textOf("Iga1S07"))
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
		table.insert(result, { at = KaishiKaiwa.okuruOf(line.at), id = line.id, speaker = line.speaker })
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
	"伊賀1の開始の行は、1人で 10 行・約 62〜63 秒、4人で 13 行・約 80 秒（最後の行は 56.3 秒と 73.6 秒に出る）",
	function()
		-- 出撃したキャラクターごとの、計画の終わり（最後の行を出しきる秒）。文の長さで変わる
		local owari = { Jin = 61.8, Torika = 62.1, Sekishusai = 62.3, KanaOni = 62.8 }
		for id, byo in owari do
			local plan = KaishiKaiwa.planOf(SCENE, "Iga1", { id })
			expect(#plan).toBe(10)
			expect(plan[10].at).toBeNear(56.3, 1e-6)
			expect(KaishiKaiwa.nagasaOf(plan)).toBeNear(byo, 1e-6)
		end
		local yonin = KaishiKaiwa.planOf(SCENE, "Iga1", YONIN)
		expect(#yonin).toBe(13)
		expect(yonin[13].at).toBeNear(73.6, 1e-6)
		expect(KaishiKaiwa.nagasaOf(yonin)).toBeNear(80.1, 1e-6)
		-- ハヤテの S11 は、何人でも 49.6 秒に出て 56.3 秒まで
		expect(yonin[9].id).toBe("Iga1Start.S11")
		expect(yonin[9].at).toBeNear(49.6, 1e-6)
	end
)

test(
	"戦況の台詞が挟まらなければ、開始の行は計画の時刻に出て、順番待ちに並ぶのは1本まで（早送りの条件に届かない）",
	function()
		for _, sortied in { { "Jin" }, { "KanaOni" }, YONIN } do
			local plan = KaishiKaiwa.planOf(SCENE, "Iga1", sortied)
			local deta, saidai = nagasu(todokeOf(plan))
			expect(#deta).toBe(#plan)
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
		-- 4人で3本とも挟まると、最後の行を出しきるのは 80.1 + 17.6 = 97.7 秒
		local yonin = KaishiKaiwa.planOf(SCENE, "Iga1", YONIN)
		local todoke = todokeOf(yonin)
		for _, item in hasamu do
			table.insert(todoke, { at = 20, id = item.id, speaker = item.speaker })
		end
		local deta = nagasu(todoke)
		expect(deta[#deta].id).toBe("Iga1S10")
		expect(deta[#deta].hajime + deta[#deta].byo).toBeNear(97.7, 1e-6)
	end
)

test(
	"開始の間に出現の台詞と一時退避が重なっても、同じ瞬間に届くのが 7 本までなら開始の行は落ちない（順番待ちの上限 8）",
	function()
		local plan = KaishiKaiwa.planOf(SCENE, "Iga1", YONIN)
		local nagasa = KaishiKaiwa.nagasaOf(plan)
		-- 出現の 3 本と、アウン・カルマ・味方の上忍 2 人の一時退避（どれも同じ瞬間。開始の 98 秒には起きにくい重なり）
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
