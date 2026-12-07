--!strict
-- 伊賀第1ステージの台本の照合（#184 の PM判断 2026-11-12 17:51）。本人の原稿「1. 風魔襲来！.md」（更新 2026-11-12 17:46。
-- SHA-256 60bdd12e…）の台詞 27 行と目標の指示 2 行を、原稿の順のまま下の表に写してある（句読点と「...」「…」の混在も原稿のまま）。
-- 実装の文・話者・出る順がこの表と同じかを確かめる。原稿を直したら、この表と docs/story/iga-1.md を一緒に直す
local Dankai = require("./Dankai")
local EventScenes = require("./EventScenes")
local KaishiKaiwa = require("./KaishiKaiwa")
local Mokuhyo = require("./Mokuhyo")
local SenkyoSerifu = require("./SenkyoSerifu")
local Serifu = require("./Serifu")
local TaihiSerifu = require("./TaihiSerifu")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Gyo = {
	-- 台本の ID（docs/story/iga-1.md の表の ID。目標の指示は Mokuhyo.luau の ID）
	id: string,
	-- 話者のキャラクター ID（目標の指示は対象の将）
	speaker: string,
	text: string,
}

-- 原稿の順。見出しごとに区切る
local GENKO: { { midashi: string, gyo: { Gyo } } } = {
	{
		midashi = "戦の開始",
		gyo = {
			{
				id = "S01",
				speaker = "Karma",
				text = "アウン様、アトザ様のお許しはまだです。絵巻の件も噂にすぎません",
			},
			{
				id = "S02",
				speaker = "Aun",
				text = "兄者に言えば止められる。滅びの術の絵巻だぞ、伊賀が奪ったに決まってる！",
			},
			{
				id = "S04",
				speaker = "Aun",
				text = "全軍、峠を下りろ！ 伊賀の拠点を落とし絵巻を探せ！",
			},
			{
				id = "S05",
				speaker = "Hayate",
				text = "風魔が攻めてきている...？ バカな...！ 何の利がある",
			},
			{
				id = "S06",
				speaker = "Aun",
				text = "聞け、伊賀の者ども！ 風魔の絵巻を返しやがれ！",
			},
			{
				id = "S11",
				speaker = "Hayate",
				text = "なにを血迷ったことを...言いがかりだ！ そんなものは知らん！",
			},
			{ id = "MokuhyoAun", speaker = "Aun", text = "アウンを撃破せよ！" },
		},
	},
	{
		midashi = "アウンと交戦",
		gyo = { { id = "B25", speaker = "Aun", text = "来やがったな、伊賀の忍！ 絵巻はどこだ！" } },
	},
	{
		midashi = "アウン撃破",
		gyo = {
			{ id = "B12", speaker = "Aun", text = "兄者、すまねえ…！" },
			{
				id = "B28",
				speaker = "Hayate",
				text = "アウンを退けたか。あの深手なら、もう戻れまい",
			},
		},
	},
	{
		midashi = "カルマと交戦",
		gyo = {
			{
				id = "B26",
				speaker = "Karma",
				text = "…盗人の目ではない...か。だが、アウン様の命は解かれていない",
			},
			{ id = "B27", speaker = "Hayate", text = "赤い瞳を見るな！ 瞳術だ！" },
		},
	},
	{
		midashi = "カルマ撃破",
		gyo = {
			{
				id = "B13",
				speaker = "Karma",
				text = "この目から逃れるとは…。アウン様、どうかご無事で",
			},
		},
	},
	{
		midashi = "アトザ到着（アウンが戦場にいるとき）",
		gyo = {
			{
				id = "B31",
				speaker = "Atoza",
				text = "噂ひとつで兵を動かしおって…。無事でいろよ、アウン",
			},
			{ id = "B32", speaker = "Atoza", text = "引け、アウン！ 絵巻より、お前と兵の命だ！" },
		},
	},
	{
		midashi = "アトザ到着（アウンが撃破済みのとき）",
		gyo = {
			{
				id = "B33",
				speaker = "Atoza",
				text = "アウンは深手か…。生きているなら、それでいい",
			},
			{ id = "B34", speaker = "Atoza", text = "伊賀の忍よ、弟の傷の分は返してもらうぞ" },
		},
	},
	{
		midashi = "アトザ到着（共通）",
		gyo = {
			{
				id = "B35",
				speaker = "Hayate",
				text = "風魔の首領アトザが今さら…。この戦、アトザの命ではなかったのか",
			},
			{ id = "MokuhyoAtoza", speaker = "Atoza", text = "アトザを撃破せよ！" },
		},
	},
	{
		midashi = "敵本陣陥落 or アトザ撃破",
		gyo = {
			{ id = "E01", speaker = "Atoza", text = "ここまでか…。全軍、峠の向こうまで引け！" },
			{ id = "E02", speaker = "Hayate", text = "みな、追うな。これ以上の戦は無用！" },
			{ id = "E09", speaker = "Hayate", text = "...風魔の首領、伊賀は絵巻を奪っていない" },
			{ id = "E03", speaker = "Atoza", text = "だろうな。弟の不始末の借りは、いずれ返す" },
			{ id = "E08", speaker = "Hayate", text = "奪った者は別にいる。ナルカミ、飛べ" },
		},
	},
	{
		midashi = "味方の門前まで攻め入られている and アウン生存",
		gyo = {
			{
				id = "B41",
				speaker = "Hayate",
				text = "門前まで来られたか！ ここを抜かれたら里だぞ！",
			},
			{
				id = "B42",
				speaker = "Aun",
				text = "見えたぞ、伊賀の門だ！ まとめて叩き割ってやる！",
			},
		},
	},
	{
		midashi = "味方本陣陥落 or ハヤテ撃破",
		gyo = { { id = "L01", speaker = "Hayate", text = "無念…。皆、里まで退け…" } },
	},
	{
		midashi = "味方本陣陥落 or ハヤテ撃破（アウンが戦場にいるとき）",
		gyo = { { id = "L02", speaker = "Aun", text = "絵巻がねえ…？ そんなはずがあるか！" } },
	},
	{
		midashi = "味方本陣陥落 or ハヤテ撃破（アウンが撃破済みのとき）",
		gyo = {
			{
				id = "L03",
				speaker = "Atoza",
				text = "伊賀は無実だ。勝っても絵巻は戻らん。…帰るぞ",
			},
		},
	},
}

local SCENE_OF = { S = "Iga1Start", E = "Iga1Victory", L = "Iga1Defeat" }

local function gyoOf(midashi: string): { Gyo }
	for _, setsu in GENKO do
		if setsu.midashi == midashi then
			return setsu.gyo
		end
	end
	error(`原稿の表に {midashi} が無い`)
end

local function idsOf(gyo: { Gyo }): { string }
	local ids = {}
	for _, line in gyo do
		table.insert(ids, line.id)
	end
	return ids
end

-- シーンの台本の、ID が id の Serifu の手順
local function stepOf(sceneId: string, id: string): EventScenes.Step?
	local scene = EventScenes.get(sceneId) :: EventScenes.EventScene
	for _, step in scene.steps or {} do
		if step.kind == "Serifu" and step.id == id then
			return step
		end
	end
	return nil
end

-- 発火の表の、台詞 ID が id の行
local function entryOf(id: string): SenkyoSerifu.Entry?
	for _, entry in SenkyoSerifu.entriesOf("Iga1") do
		if entry.id == id then
			return entry
		end
	end
	return nil
end

-- 発火の表から、変化 henka で出る行の台本の ID（「Iga1」を除く）
local function pickIds(henka: SenkyoSerifu.Henka): { string }
	local ids = {}
	for _, entry in SenkyoSerifu.pick(SenkyoSerifu.nagareruOf("Iga1"), henka, {}, {}) do
		table.insert(ids, (string.sub(entry.id, #"Iga1" + 1)))
	end
	return ids
end

test("原稿は台詞 27 行と目標の指示 2 行で、ID は重ならない", function()
	local serifu, mokuhyo = 0, 0
	local seen: { [string]: boolean } = {}
	for _, setsu in GENKO do
		for _, line in setsu.gyo do
			expect(seen[line.id]).toBe(nil)
			seen[line.id] = true
			if Mokuhyo.isMokuhyo(line.id) then
				mokuhyo += 1
			else
				serifu += 1
			end
		end
	end
	expect(serifu).toBe(27)
	expect(mokuhyo).toBe(2)
end)

test("原稿のどの行も、実装の同じ ID の行と文・話者が同じ", function()
	for _, setsu in GENKO do
		for _, line in setsu.gyo do
			local kashira = string.sub(line.id, 1, 1)
			if Mokuhyo.isMokuhyo(line.id) then
				-- 目標の文は符号で持つ（#392）。日本語で解くと原稿の文
				expect(Dankai.hyojiBunOf(Mokuhyo.textOf(line.id) :: string)).toBe(line.text)
				expect(Mokuhyo.taishoOf(line.id)).toBe(line.speaker)
			elseif kashira == "B" then
				local id = `Iga1{line.id}`
				expect(Serifu.textOf(id)).toBe(line.text)
				expect(Serifu.isMonogatari(id)).toBe(true)
				local entry = entryOf(id)
				if entry then
					expect(entry.speaker).toBe(line.speaker)
				else
					-- 倒れた本人の最終離脱の言葉（B12・B13）は、その上忍の組の最終離脱の文
					expect(TaihiSerifu.isSaigo(id)).toBe(true)
					local kumi = TaihiSerifu.kumi[TaihiSerifu.kumiOfJonin[line.speaker]]
					expect(#kumi.saigo).toBe(1)
					expect(kumi.saigo[1].id).toBe(id)
				end
			else
				local sceneId = (SCENE_OF :: any)[kashira] :: string
				local step = stepOf(sceneId, line.id)
				expect(step ~= nil).toBe(true)
				if step then
					expect(step.text).toBe(line.text)
					expect(step.speaker).toBe(line.speaker)
				end
				-- 戦闘の画面で流すときに送る台詞 ID からも同じ文が引ける
				expect(KaishiKaiwa.textOf(KaishiKaiwa.serifuIdOf(sceneId, line.id))).toBe(line.text)
			end
		end
	end
end)

test("実装に、原稿に無い伊賀第1ステージの台本の行は無い", function()
	local genko: { [string]: boolean } = {}
	for _, setsu in GENKO do
		for _, line in setsu.gyo do
			genko[line.id] = true
		end
	end
	-- 台詞の表の Iga1 の行（B 行）
	local hyo = 0
	for id in Serifu.definitions do
		local daihon = string.match(id, "^Iga1(%u%d+)$")
		if daihon then
			expect(genko[daihon]).toBe(true)
			hyo += 1
		end
	end
	expect(hyo).toBe(13)
	for _, entry in SenkyoSerifu.entriesOf("Iga1") do
		expect(genko[string.sub(entry.id, #"Iga1" + 1)]).toBe(true)
		expect(entry.kari).toBe(nil)
	end
	-- 開始・勝利・敗北のシーンの行（S・E・L 行）
	local scene = 0
	for _, sceneId in { "Iga1Start", "Iga1Victory", "Iga1Defeat" } do
		for _, step in (EventScenes.get(sceneId) :: EventScenes.EventScene).steps or {} do
			if step.kind == "Serifu" then
				expect(genko[step.id :: string]).toBe(true)
				scene += 1
			end
		end
	end
	expect(scene).toBe(14)
	expect(hyo + scene).toBe(27)
	-- 目標の指示
	expect(idsOf(Mokuhyo.entriesOf("Iga1") :: any)).toEqual({ "MokuhyoAun", "MokuhyoAtoza" })
end)

test(
	"開始は原稿の順の 6 行で、通常の出撃もシーンも同じ。その後にアウンの目標",
	function()
		local kaishi = gyoOf("戦の開始")
		local daihon = {}
		local sento = {}
		for index = 1, 6 do
			table.insert(daihon, kaishi[index].id)
			table.insert(sento, KaishiKaiwa.serifuIdOf("Iga1Start", kaishi[index].id))
		end
		expect(kaishi[7].id).toBe("MokuhyoAun")
		-- 通常の出撃（Sento）
		local plan = KaishiKaiwa.planOf("Iga1Start", "Iga1", { "Jin", "Torika", "Sekishusai", "KanaOni" })
		local planIds = {}
		for index, line in plan do
			table.insert(planIds, line.id)
			expect(line.speaker).toBe(kaishi[index].speaker)
			expect(line.text).toBe(kaishi[index].text)
		end
		expect(planIds).toEqual(sento)
		-- 試験用のシーン（Scene）
		local scene = EventScenes.get("Iga1Start") :: EventScenes.EventScene
		local sceneIds = {}
		for _, step in EventScenes.stepsOf(scene, { sortied = { Jin = true }, taijo = {} }) do
			if step.kind == "Serifu" then
				table.insert(sceneIds, step.id :: string)
			end
		end
		expect(sceneIds).toEqual(daihon)
		-- アウンの目標は、開始の段階（最後の S11 を送った後）で送る
		local aun = Mokuhyo.entriesOf("Iga1")[1]
		expect(aun.id).toBe("MokuhyoAun")
		expect(aun.saki).toEqual({ "Kaishi" } :: { any })
	end
)

test("戦闘中の行は、原稿の出来事ごとに原稿の順で出る", function()
	expect(pickIds({ kikkake = "Shutsugen", jonin = "Aun" })).toEqual(idsOf(gyoOf("アウンと交戦")))
	expect(pickIds({ kikkake = "Shutsugen", jonin = "Karma" })).toEqual(idsOf(gyoOf("カルマと交戦")))
	-- アウン撃破（最終離脱）。本人の B12 の後に、ハヤテの B28
	local aun = gyoOf("アウン撃破")
	expect(TaihiSerifu.kumi.Aun.saigo[1].id).toBe(`Iga1{aun[1].id}`)
	expect(pickIds({ kikkake = "Saigo", jonin = "Aun" })).toEqual({ aun[2].id })
	expect(TaihiSerifu.kumi.Karma.saigo[1].id).toBe(`Iga1{gyoOf("カルマ撃破")[1].id}`)
	expect(pickIds({ kikkake = "Saigo", jonin = "Karma" })).toEqual({})
	-- アトザ到着。分岐の 2 行 → 共通の B35 → アトザの目標
	local kyotsu = gyoOf("アトザ到着（共通）")
	local zaisen = idsOf(gyoOf("アトザ到着（アウンが戦場にいるとき）"))
	table.insert(zaisen, kyotsu[1].id)
	expect(pickIds({ kikkake = "Tochaku", jonin = "Atoza", taijo = {} })).toEqual(zaisen)
	local taijo = idsOf(gyoOf("アトザ到着（アウンが撃破済みのとき）"))
	table.insert(taijo, kyotsu[1].id)
	expect(pickIds({ kikkake = "Tochaku", jonin = "Atoza", taijo = { Aun = true } })).toEqual(taijo)
	local atoza = Mokuhyo.entriesOf("Iga1")[2]
	expect(atoza.id).toBe(kyotsu[2].id)
	expect(atoza.saki).toEqual({ "Kaishi", "Tochaku" } :: { any })
	-- 門前。アウンが戦場にいるときだけ
	local monzen: SenkyoSerifu.Henka = { kikkake = "Sekkin", gun = "Mikatagun", kyoten = "Monzen", taijo = {} }
	expect(pickIds(monzen)).toEqual(idsOf(gyoOf("味方の門前まで攻め入られている and アウン生存")))
	monzen.taijo = { Aun = true }
	expect(pickIds(monzen)).toEqual({})
end)

test(
	"勝利は原稿の順の 5 行、敗北は L01 の後にアウンの在戦と撃破済みで分かれる",
	function()
		local function sceneIds(sceneId: string, taijo: { [string]: boolean }): { string }
			local ids = {}
			local scene = EventScenes.get(sceneId) :: EventScenes.EventScene
			for _, step in EventScenes.stepsOf(scene, { sortied = {}, taijo = taijo }) do
				if step.kind == "Serifu" then
					table.insert(ids, step.id :: string)
				end
			end
			return ids
		end
		local shori = idsOf(gyoOf("敵本陣陥落 or アトザ撃破"))
		expect(#shori).toBe(5)
		expect(sceneIds("Iga1Victory", {})).toEqual(shori)
		expect(sceneIds("Iga1Victory", { Aun = true })).toEqual(shori)
		local l01 = gyoOf("味方本陣陥落 or ハヤテ撃破")[1].id
		local l02 = gyoOf("味方本陣陥落 or ハヤテ撃破（アウンが戦場にいるとき）")[1].id
		local l03 = gyoOf("味方本陣陥落 or ハヤテ撃破（アウンが撃破済みのとき）")[1].id
		expect(sceneIds("Iga1Defeat", {})).toEqual({ l01, l02 })
		expect(sceneIds("Iga1Defeat", { Aun = true })).toEqual({ l01, l03 })
	end
)
