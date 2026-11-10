--!strict
local Config = require("./Config")
local EventScenes = require("./EventScenes")
local KaishiKaiwa = require("./KaishiKaiwa")
local Serifu = require("./Serifu")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local SCENE = "Iga1Start"
-- 開始のイベントシーンの台本の行（docs/story/iga-1.md の S 行のうち、シーンで流す行）
local SCENE_IDS = {
	"Iga1Start.S01",
	"Iga1Start.S02",
	"Iga1Start.S03",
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
	"1人（刃）の計画は、台本の7行を台本の順に流し、ハヤテの S11 の後に刃の一言だけを続ける",
	function()
		local plan = KaishiKaiwa.planOf(SCENE, "Iga1", { "Jin" })
		local ids = table.clone(SCENE_IDS)
		table.insert(ids, "Iga1S07")
		expect(idsOf(plan)).toEqual(ids)
		expect(plan[7].speaker).toBe("Hayate")
		expect(plan[8].speaker).toBe("Jin")
		expect(plan[8].at > plan[7].at).toBe(true)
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
		for index = 8, 11 do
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
	expect(#plan).toBe(9)
	expect(plan[8].id).toBe("Iga1S08")
	expect(plan[9].id).toBe("Iga1S10")
	expect(#KaishiKaiwa.planOf(SCENE, "Iga1", {})).toBe(7)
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
		expect(#serifu).toBe(7)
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
		expect((plan[8].entry :: any).id).toBe("Iga1S07")
		expect(plan[8].text).toBe(Serifu.textOf("Iga1S07"))
	end
)

test(
	"台詞 ID の文は、Serifu.luau の表とシーンの台本のどちらからも引け、どちらにも無ければ nil",
	function()
		expect(KaishiKaiwa.textOf("Iga1S07")).toBe(Serifu.textOf("Iga1S07"))
		expect(KaishiKaiwa.textOf("Iga1Start.S05")).toBe("風魔が蔵ばかり開けている…？")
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
