--!strict
local Characters = require("./Characters")
local Config = require("./Config")
local Haichi = require("./Haichi")
local Jonin = require("./Jonin")
local KaishiKaiwa = require("./KaishiKaiwa")
local SenkyoSerifu = require("./SenkyoSerifu")
local Serifu = require("./Serifu")
local StagePhase = require("./StagePhase")
local Stages = require("./Stages")
local TaihiSerifu = require("./TaihiSerifu")
local TairyokuWaku = require("./TairyokuWaku")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("台詞 ID から文を引け、無い ID は nil", function()
	expect(Serifu.textOf("ShikenTanshuku")).toBe("参る！")
	expect(Serifu.textOf("Nowhere")).toBe(nil)
	for id, text in Serifu.definitions do
		-- 文が空なのは、台本の「間」（何も出さずに枠を空ける行）だけ
		expect(#id > 0 and (#text > 0) == (Serifu.maOf(id) == nil)).toBe(true)
	end
end)

test(
	"台本の間は秒数を引け、無言の字幕は「...」「…」だけの文（仕組み。伊賀2 の新しい配置の間と無言の字幕の行は #199 で外した）",
	function()
		-- 間の行は今は無い（Config.luau の Serifu.Ma は空）。表に無い ID は nil
		expect(next(Config.Serifu.Ma)).toBe(nil)
		expect(Serifu.maOf("ShikenTanshuku")).toBe(nil)
		expect(Serifu.maOf("Nowhere")).toBe(nil)
		for id, byo in Config.Serifu.Ma do
			expect(byo > 0 and byo <= 5).toBe(true)
			expect(Serifu.textOf(id)).toBe("")
			-- 間は順番待ちから押し出さない
			expect(Serifu.isMonogatari(id)).toBe(true)
		end
		-- 表に置けば秒数を引ける（置いている間だけ）
		local ma = Config.Serifu.Ma :: { [string]: number }
		ma.ShikenMa = 2
		local byo = Serifu.maOf("ShikenMa")
		ma.ShikenMa = nil
		expect(byo).toBe(2)
		expect(Serifu.maOf("ShikenMa")).toBe(nil)
		expect(Serifu.isMugonBun("...")).toBe(true)
		expect(Serifu.isMugonBun("…")).toBe(true)
		expect(Serifu.isMugonBun("……。")).toBe(false)
		expect(Serifu.isMugonBun("")).toBe(false)
		expect(Serifu.isMugonBun(nil)).toBe(false)
		expect(Serifu.isMugonBun("ありがとう... 助かった")).toBe(false)
		-- 無言の字幕の行は今は無い（伊賀2 の新しい配置の咲耶・岩爺の「...」の 3 行は #199 で外した）
		local mugon = {}
		for id in Serifu.definitions do
			if Serifu.isMugonJimaku(id) then
				table.insert(mugon, id)
			end
		end
		expect(mugon).toEqual({})
		expect(Serifu.isMugonJimaku("Nowhere")).toBe(false)
		-- 文が「...」の行を置けば無言の字幕で、黙らせる人物が話者にできる（置いている間だけ）
		Serifu.definitions.ShikenMugon = "..."
		local jimaku, ieruMugon = Serifu.isMugonJimaku("ShikenMugon"), Serifu.mugonGaIeru("ShikenMugon")
		Serifu.definitions.ShikenMugon = nil
		expect(jimaku).toBe(true)
		expect(ieruMugon).toBe(true)
		expect(Serifu.isMugonJimaku("ShikenMugon")).toBe(false)
		-- 黙らせる人物が話者にできるのは、無言の字幕と、台本が書いた狐白の一言だけ（本人の改稿と依頼 2026-11-24）
		local ieru = {}
		for id in Serifu.definitions do
			if Serifu.mugonGaIeru(id) then
				table.insert(ieru, id)
			end
		end
		table.sort(ieru)
		expect(ieru).toEqual({
			"Iga2ShinKaishi3",
			"Iga2ShinKohakuSoguu",
			-- 無限の追手の咲耶か狐白が出撃する時の一言（#212 の本人の依頼 2026-11-29）
			"Iga2ShinOiteMugen",
		})
		expect(Serifu.textOf("Iga2ShinOiteMugen")).toBe("逃げても無駄。兵はまだまだある。")
		expect(Serifu.textOf("Iga2ShinKohakuSoguu")).toBe("邪魔。どいて。")
		expect(Serifu.textOf("Iga2ShinKaishi3")).toBe("滅びの術の巻物...出しなさい...")
		expect(Serifu.mugonGaIeru("Iga2ShinKaishi7")).toBe(false)
		expect(Serifu.mugonGaIeru("Nowhere")).toBe(false)
	end
)

test("文の長さは日本語の1文字を1と数える", function()
	expect(Serifu.length("参る！")).toBe(3)
	expect(Serifu.length("abc")).toBe(3)
end)

test("会話窓は1文字ずつ出し、長い台詞ほど送るまで長く見せる", function()
	local short = "参る！"
	expect(Serifu.typingTime(short)).toBeNear(3 * Config.Serifu.CharInterval)
	expect(Serifu.lineTime(short)).toBeNear(
		3 * Config.Serifu.CharInterval + Config.Serifu.HoldTime + 3 * Config.Serifu.HoldPerChar
	)
	local long = Serifu.textOf("ShikenNagai") :: string
	expect(Serifu.lineTime(long) > Serifu.lineTime(short)).toBe(true)
end)

test("戦闘中の台詞の順番待ちは上限を超えると古いものから捨てる", function()
	local queue = {}
	local dropped = 0
	for index = 1, Config.Serifu.BattleQueueMax + 2 do
		dropped += Serifu.enqueue(queue, index)
	end
	expect(dropped).toBe(2)
	expect(#queue).toBe(Config.Serifu.BattleQueueMax)
	expect(queue[1]).toBe(3)
	expect(queue[#queue]).toBe(Config.Serifu.BattleQueueMax + 2)
end)

test("戦闘中の台詞は戦闘のフェーズを離れたときだけ捨てる（#125）", function()
	-- 決着で決着の演出・終了のイベントシーン・リザルトへ、出撃したメンバーが全員抜けてロビーへ
	expect(Serifu.leftBattle("Battle", "Ketchaku")).toBe(true)
	expect(Serifu.leftBattle("Battle", "EventScene")).toBe(true)
	expect(Serifu.leftBattle("Battle", "Result")).toBe(true)
	expect(Serifu.leftBattle("Battle", "Lobby")).toBe(true)
	-- 戦闘のままの PartyState（入退室・選択の送り直し）と、戦闘の外どうしの変化では捨てない
	expect(Serifu.leftBattle("Battle", "Battle")).toBe(false)
	expect(Serifu.leftBattle("Lobby", "EventScene")).toBe(false)
	expect(Serifu.leftBattle("EventScene", "Battle")).toBe(false)
	expect(Serifu.leftBattle("EventScene", "Result")).toBe(false)
	expect(Serifu.leftBattle("Result", "Lobby")).toBe(false)
	expect(Serifu.leftBattle("Lobby", "Lobby")).toBe(false)
	-- 最初の PartyState
	expect(Serifu.leftBattle(nil, "Battle")).toBe(false)
	expect(Serifu.leftBattle(nil, "Lobby")).toBe(false)
	-- サーバーが戦闘のフェーズから進める先（決着・中断）は、どれも PartyState では戦闘でないフェーズになる
	for _, event in StagePhase.events do
		local tsugi = StagePhase.next("Battle", event)
		if tsugi then
			expect(Serifu.leftBattle("Battle", StagePhase.toPartyPhase(tsugi))).toBe(true)
		end
	end
end)

test(
	"戦闘中の台詞の順番待ちは、届いた順に1つの処理で出し、上限を超えたら古いものから捨てる",
	function()
		local queue: Serifu.BattleQueue<number> = Serifu.newBattleQueue()
		-- 1本目で処理を始め、出している間に届いた台詞は同じ処理が順に出す
		local generation = Serifu.push(queue, 1)
		expect(generation).toBe(0)
		expect(Serifu.nextOf(queue, 0)).toBe(1)
		for index = 2, Config.Serifu.BattleQueueMax + 3 do
			expect(Serifu.push(queue, index)).toBe(nil)
		end
		expect(#queue.items).toBe(Config.Serifu.BattleQueueMax)
		for index = 4, Config.Serifu.BattleQueueMax + 3 do
			expect(Serifu.nextOf(queue, 0)).toBe(index)
		end
		-- 空になったら処理を終え、次の台詞で同じ番号の処理を始め直す
		expect(Serifu.nextOf(queue, 0)).toBe(nil)
		expect(queue.running).toBe(false)
		expect(Serifu.isCurrent(queue, 0)).toBe(true)
		expect(Serifu.push(queue, 9)).toBe(0)
	end
)

test(
	"戦闘を離れて捨てた後に覚めた古い処理は、古い台詞を出し直さず、次の戦闘の台詞を横取りせず、その処理を終わらせない（#125）",
	function()
		local queue: Serifu.BattleQueue<string> = Serifu.newBattleQueue()
		-- 戦闘中に4本届いた。1本目を出していて、3本が順番待ち
		local old = Serifu.push(queue, "old1") :: number
		expect(Serifu.nextOf(queue, old)).toBe("old1")
		for _, item in { "old2", "old3", "old4" } do
			Serifu.push(queue, item)
		end
		-- 戦闘のフェーズを離れたので捨てる（出している1本は呼ぶ側が隠す）
		expect(Serifu.discard(queue)).toBe(3)
		expect(#queue.items).toBe(0)
		expect(queue.running).toBe(false)
		-- 古い処理が 4 秒の待ちから覚めても、出す台詞は無く、捨てられたと分かる（枠に触らない）
		expect(Serifu.isCurrent(queue, old)).toBe(false)
		expect(Serifu.nextOf(queue, old)).toBe(nil)
		-- 次の戦闘の台詞は、新しい番号の処理ですぐ出す
		local new = Serifu.push(queue, "new1") :: number
		expect(new ~= nil and new ~= old).toBe(true)
		Serifu.push(queue, "new2")
		-- 新しい処理が1本目を出している間に古い処理が覚めても、新しい台詞を取らず、新しい処理を止めない
		expect(Serifu.nextOf(queue, new)).toBe("new1")
		expect(Serifu.nextOf(queue, old)).toBe(nil)
		expect(queue.running).toBe(true)
		expect(Serifu.isCurrent(queue, new)).toBe(true)
		expect(Serifu.nextOf(queue, new)).toBe("new2")
		expect(Serifu.nextOf(queue, new)).toBe(nil)
		expect(queue.running).toBe(false)
		-- 何も無いときに捨てても数は 0
		expect(Serifu.discard(queue)).toBe(0)
	end
)

test(
	"戦闘中の台詞の枠は、PartyState のフェーズが戦闘から変わったら順番待ちを捨てて隠し、古い表示の処理は番号を見て枠に触らない（#125）",
	function()
		local serifu = testkit.readFile("src/client/Controllers/SerifuController.luau") :: string
		expect(serifu ~= nil).toBe(true)
		for _, part in
			{
				"PartyClient.changed:Connect(",
				"if Serifu.leftBattle(before, phase) then",
				"Serifu.discard(queue)",
				-- 次の1本と入れ方は TaihiSerifu の tsugi（Serifu.nextOf）と ireru（Serifu.push。#125 の PM判断 11/05 22:59）
				"local line, kireta = TaihiSerifu.tsugi(queue, generation, os.clock())",
				"if Serifu.isCurrent(queue, generation) then",
				"local generation, removed = TaihiSerifu.ireru(queue, line)",
			}
		do
			if not string.find(serifu, part, 1, true) then
				error(`SerifuController.luau に「{part}」が無い`)
			end
		end
		-- 前の、捨てる手段の無い順番待ちと、番号を見ずに出し続ける処理を残さない
		for _, old in { "Serifu.enqueue(queue,", "while #queue > 0 do", "showing = " } do
			if string.find(serifu, old, 1, true) then
				error(`SerifuController.luau に前の書き方の「{old}」が残る`)
			end
		end
	end
)

-- 戦闘中の台詞の枠の意匠（#182 の HUD 監査の 17）。枠を作るクライアントの部品の書き方を読んで確かめる。枠は画面の上部の
-- 会話の枠（KaiwaMado。#125 の PM判断 2026-11-10 18:03）で、戦闘中の台詞と勝利の会話が同じ枠を使う
test(
	"戦闘中の台詞の枠は HUD の一時の知らせの意匠（墨の地・薄い金属の縁）で作り、地は左下の体力の枠の一番濃い所より薄くせず、古い意匠（灰色の地・金の縁・角の丸み 8）を使わない",
	function()
		local controller = testkit.readFile("src/client/Controllers/SerifuController.luau") :: string
		local serifu = testkit.readFile("src/client/KaiwaMado.luau") :: string
		local isho = testkit.readFile("src/client/HudIsho.luau") :: string
		expect(controller ~= nil and serifu ~= nil and isho ~= nil).toBe(true)
		expect(string.find(controller, "KaiwaMado.dasu(gui.mado,", 1, true) ~= nil).toBe(true)
		expect(string.find(serifu, "local panel = HudIsho.shirase({", 1, true) ~= nil).toBe(true)
		expect(string.find(serifu, "BackgroundTransparency = Config.KaiwaWaku.JiTomei,", 1, true) ~= nil).toBe(true)
		expect(Config.KaiwaWaku.JiTomei <= TairyokuWaku.OBI_TRANSPARENCY).toBe(true)
		for _, old in { "Ui.Color.Panel", "UDim.new(0, 8)", '"UIStroke", { Color = Ui.Color.Accent' } do
			if string.find(serifu, old, 1, true) or string.find(controller, old, 1, true) then
				error(`戦闘中の台詞の枠に古い意匠の「{old}」が残る`)
			end
		end
		local shirase = string.match(isho, "HudIsho%.Shirase = {.-Transparency = ([%d%.]+)")
		expect(shirase ~= nil).toBe(true)
		expect(tonumber(shirase)).toBe(TairyokuWaku.OBI_TRANSPARENCY)
	end
)

-- ステージの上忍と首領の、キャラクター ID から上忍のデータの名前（名札・ミニマップの詳細と同じ名前）
local function senjoNamesOf(stageId: string): { [string]: string }
	local names: { [string]: string } = {}
	local haichi = Haichi.get(stageId) :: Haichi.Haichi
	for _, item in Jonin.entriesOf(haichi, Stages.get(stageId) :: Stages.Stage) do
		names[item.id] = Jonin.new(item, { x = 0, z = 0 }).displayName
	end
	return names
end

test(
	"戦況の台詞の話者は、今の戦場の上忍と首領なら名札と同じ名前、プレイヤーのキャラクターは表示名のまま（#119）",
	function()
		local names = senjoNamesOf("Test")
		expect(Serifu.speakerNameOf("ShikenShuryo", names.ShikenShuryo)).toBe("敵首領")
		expect(Serifu.speakerNameOf("ShikenJonin3", names.ShikenJonin3)).toBe("上忍3")
		expect(Serifu.speakerNameOf("Hayate", names.Hayate)).toBe("味方首領 ハヤテ")
		-- プレイヤーが使うキャラクターは上忍と首領の顔ぶれに入らないので、表示名のまま
		local jin = Characters.get("Jin") :: Characters.Character
		expect(Serifu.speakerNameOf("Jin", names.Jin)).toBe(jin.displayName)
		-- 戦場にいない NPC は表示名、定義に無い ID は ID
		expect(Serifu.speakerNameOf("ShikenShuryo", nil)).toBe((Characters.get("ShikenShuryo") :: any).displayName)
		expect(Serifu.speakerNameOf("Nobody", nil)).toBe("Nobody")
		-- 上忍のデータの名前に、表記を重ねて足さない（再起しても同じ名前）
		expect(Serifu.speakerNameOf("ShikenShuryo", "敵首領")).toBe("敵首領")
	end
)

test(
	"全ステージの戦況の台詞の話者が、名札と同じ名前か、プレイヤーのキャラクターの表示名になる",
	function()
		local stageIds = {}
		for stageId in Haichi.definitions do
			table.insert(stageIds, stageId)
		end
		table.sort(stageIds)
		for _, stageId in stageIds do
			local names = senjoNamesOf(stageId)
			for _, entry in SenkyoSerifu.entriesOf(stageId) do
				local name = Serifu.speakerNameOf(entry.speaker, names[entry.speaker])
				local character = Characters.get(entry.speaker) :: Characters.Character
				if names[entry.speaker] then
					-- 名札・ミニマップの詳細と同じ名前で、首領の表記は1回だけ、上忍に軍の語は無い
					expect(name).toBe(names[entry.speaker])
					local _, count = string.gsub(name, "首領", "")
					local _, shoCount = string.gsub(name, "将", "")
					expect(count <= 1).toBe(true)
					expect(shoCount).toBe(0)
					expect(character.playable).toBe(false)
				else
					expect(name).toBe(character.displayName)
				end
			end
			-- プレイヤーが使うキャラクターは、どのステージの上忍と首領にもいない（プレイヤーの話者名を置き換えない）
			for id in names do
				expect((Characters.get(id) :: Characters.Character).playable).toBe(false)
			end
		end
	end
)

test(
	"戦闘中の台詞は 5.5 秒を起点に長い文ほど長く出し、上限で止める（#184 の PM判断（1））",
	function()
		local p = Config.Serifu
		expect(Serifu.battleTime("参る！")).toBe(p.BattleTime)
		expect(Serifu.battleTime(string.rep("あ", p.BattleKijunMoji))).toBe(p.BattleTime)
		expect(Serifu.battleTime(string.rep("あ", p.BattleKijunMoji + 10))).toBeNear(
			p.BattleTime + 10 * p.BattlePerChar
		)
		expect(Serifu.battleTime(Serifu.textOf("ShikenNagai") :: string)).toBe(p.BattleTimeMax)
		expect(p.BattleTime).toBe(5.5)
		expect(p.BattleTimeMax > p.BattleTime).toBe(true)
		-- 伊賀1の台本の行は、どれも起点より短くならず上限を超えない
		for id, text in Serifu.definitions do
			local byo = Serifu.battleTime(text)
			expect(byo >= p.BattleTime and byo <= p.BattleTimeMax).toBe(true)
			expect(#id > 0).toBe(true)
		end
		-- 待っている台詞が BattleIsogiMachi 本以上なら、長い文でも BattleIsogiTime 秒で送る
		local nagai = Serifu.textOf("ShikenNagai") :: string
		expect(Serifu.battleTime(nagai, p.BattleIsogiMachi - 1)).toBe(p.BattleTimeMax)
		expect(Serifu.battleTime(nagai, p.BattleIsogiMachi)).toBe(p.BattleIsogiTime)
		expect(p.BattleIsogiTime <= p.BattleTime).toBe(true)
		-- 3つ目の引数を省くか false なら、今までの結果のまま
		expect(Serifu.battleTime(nagai, p.BattleIsogiMachi, false)).toBe(p.BattleIsogiTime)
		expect(Serifu.battleTime(nagai, p.BattleIsogiMachi, nil)).toBe(p.BattleIsogiTime)
		-- 一時退避の待ちは、一番長い1本より長く、起点の3本分より短い（TaihiSerifu の MachiMax の決まり。#213 の PM判断
		-- 2026-12-02 09:55 で 8.5 → 16。前は起点の2本分より短かった。将を倒した時の 札 → 討ち取り → 本人 の秒は
		-- TaihiSerifu.spec が確かめる）
		expect(Config.TaihiSerifu.MachiMax > p.BattleTimeMax).toBe(true)
		expect(Config.TaihiSerifu.MachiMax < p.BattleTime * 3).toBe(true)
	end
)

test(
	"見せておく時間は、延ばす前の値（Mae）に替えて比べられ、戻せる（窓口の SetSerifuJikan）",
	function()
		local text = Serifu.textOf("ShikenNagai") :: string
		local ima = Serifu.lineTime(text)
		expect(Serifu.kirikae("Mae")).toBe("Mae")
		expect(Serifu.jikanOf()).toBe(Config.Serifu.Mae)
		expect(Serifu.battleTime(text)).toBe(4)
		expect(Serifu.battleTime("参る！")).toBe(4)
		expect(Serifu.lineTime("参る！")).toBeNear(3 * Config.Serifu.CharInterval + 1.5 + 3 * 0.03)
		expect(Serifu.lineTime(text) < ima).toBe(true)
		-- Attribute が無い（nil）か、知らない名前なら今の値
		expect(Serifu.kirikae(nil)).toBe("Ima")
		expect(Serifu.jikanOf()).toBe(Config.Serifu :: any)
		expect(Serifu.lineTime(text)).toBe(ima)
		expect(Serifu.kirikae("Nowhere")).toBe("Ima")
	end
)

-- 伊賀4 の物語の行（#416。1 出撃 1 回の行。開始 3・段の済んだ時 19・段の始め 2）
local IGA4_MONOGATARI: { [string]: boolean } = {}
for _, id in
	{
		"Iga4Kaishi1",
		"Iga4Kaishi2",
		"Iga4Kaishi3",
		"Iga4Issei1",
		"Iga4Issei2",
		"Iga4Issei3",
		-- 策の段の始めの見返りの一言（#477）
		"Iga4MonomiMikaeri",
		"Iga4YodoMikaeri",
		"Iga4KayakuMikaeri",
		"Iga4MonomiSeiko",
		"Iga4MonomiShippai",
		-- 物見を残した回の孫市の一言（#491）
		"Iga4FuseKuru",
		"Iga4Kuon",
		"Iga4YodoSeiko",
		"Iga4YodoShippai",
		"Iga4KayakuSeiko",
		"Iga4KayakuShippai",
		"Iga4Tomoshibi",
		"Iga4Inori",
		"Iga4Inori2",
		"Iga4AmagoiSeiko",
		"Iga4AmagoiShippai1",
		"Iga4AmagoiShippai2",
		"Iga4Uchu1",
		"Iga4Uchu2",
		"Iga4Yamazeme",
		"Iga4BentenKohaku",
		"Iga4Benten",
		-- 9 段の裏切り・追撃・10 段の決着（#415）
		"Iga4KohakuTaoseru",
		"Iga4Dan9Fukusho",
		"Iga4Dan9Kuru",
		"Iga4Dan9Magoichi",
		"Iga4Dan9Ubau",
		"Iga4TsuigekiSakuya",
		"Iga4Dan10Kessen",
		"Iga4Dan10Atoza",
	}
do
	IGA4_MONOGATARI[id] = true
end

test(
	"物語の行は、開始の会話のシーンの行と本人の台本の行で、汎用の行と試験用の行は当たらない（#125）",
	function()
		-- 開始の会話を戦闘の画面で流すときの行（シーンの行）は、どれも物語の行
		local plan = KaishiKaiwa.planOf("Iga1Start", "Iga1", { "Jin", "Torika", "Sekishusai", "KanaOni" })
		expect(#plan).toBe(6)
		for _, line in plan do
			expect(Serifu.isMonogatari(line.id)).toBe(true)
		end
		expect(Serifu.isMonogatari(KaishiKaiwa.serifuIdOf("Iga1Start", "S01"))).toBe(true)
		expect(Serifu.isMonogatari("Iga1Start.S11")).toBe(true)
		-- 表の行は、本人の台本の ID（Iga1 の B 行。開始の S 行はシーンの行の形で届く）と、伊賀2 の新しい配置の行
		-- （#199 で絞った戦闘中の 18 行。決着の後に出る脱出の締めは入れない）だけ。目標の指示（Mokuhyo）は会話の枠に出さないので当たらない
		local kazu = 0
		local kazuShin = 0
		for id in Serifu.definitions do
			local iga1 = string.match(id, "^Iga1[SB]%d+$") ~= nil
			-- 無限の追手の出撃の時の狐白の一言（Iga2ShinOiteMugen。#212）は、出撃のたびに出る汎用の行なので物語の行でない
			-- （重なったら早送りし、順番待ちが溢れたら押し出してよい）
			-- 追手の将に近づいた時のハヤテの一言（Iga2ShinOiteSoguu。#232）も、追手の出撃のたびに出るので物語の行でない
			-- 脱出の締めと、続けるアトザの行（Iga2ShinDasshutsuAtoza1〜3。#237）は、決着の後にサーバーが 1 本ずつ送る
			local shin = string.match(id, "^Iga2Shin") ~= nil
				and string.match(id, "^Iga2ShinDasshutsu") == nil
				and id ~= "Iga2ShinOiteMugen"
				and id ~= "Iga2ShinOiteSoguu"
			-- 伊賀3（#252）。決着の後に送る岩爺と勝利の行・壊された時の行は物語の行でない。強敵の行（#249）は、出た時と去る時の
			-- 並び（#369）で 1 出撃 1 回なので物語の行（待ちが重なっても短くしない）
			local iga3 = string.match(id, "^Iga3") ~= nil
				and string.match(id, "^Iga3Shori") == nil
				and id ~= "Iga3GanziTaoreru"
				and id ~= "Iga3Kowasareta"
			-- 伊賀4（#416）。1 出撃 1 回の行だけ（IGA4_MONOGATARI）。狐白の遭遇・呪いの釘の行は
			-- 物語の行でない
			local iga4 = IGA4_MONOGATARI[id] == true
			expect(Serifu.isMonogatari(id)).toBe(iga1 or shin or iga3 or iga4)
			if iga1 then
				kazu += 1
			elseif shin then
				kazuShin += 1
			end
			-- 表の ID はシーンの行の形（間の文字）を含まない
			expect(string.find(id, Serifu.SCENE_KUGIRI, 1, true)).toBe(nil)
		end
		expect(kazu).toBe(13)
		-- #199 の本人の依頼（2026-11-27「セリフを最低限に絞る」）で 36 行から 18 行（開始 3、狐白の一言 1、苦戦 4、助けた後 4、
		-- 五の砦 2、七の砦 1、罠 1、アトザ 2）。発火の表（SenkyoSerifu.luau の Iga2Shin）の行と同じ
		-- セリフの見直し（2026-11-28）で 2 行を足した・戻した。#231 で七の砦のハヤテの 1 行を足した
		expect(kazuShin).toBe(21)
		-- 伊賀4 の物語の行（#416 の 24 行と #415 の 8 行。#416 の開始は PM判断 2026-12-09 17:10 で 6 行から 3 行）は全部表にあり、発火の表の伊賀4 の行は、繰り返し出す狐白の遭遇の一言のほかは物語の行
		local iga4Kazu = 0
		for id in IGA4_MONOGATARI do
			iga4Kazu += 1
			expect(Serifu.textOf(id) ~= nil).toBe(true)
		end
		-- #491 で物見を残した回の孫市の 1 行を足した
		-- #477 で策の段の始めの見返りの 3 行を足した
		expect(iga4Kazu).toBe(36)
		for _, entry in SenkyoSerifu.entriesOf("Iga4") do
			expect(`{entry.id} {Serifu.isMonogatari(entry.id)}`).toBe(`{entry.id} {not entry.kurikaeshi}`)
		end
		expect(Serifu.isMonogatari("Iga4KohakuSoguu")).toBe(false)
		expect(Serifu.isMonogatari("Iga4NoroiKugi")).toBe(false)
		expect(Serifu.isMonogatari("TobidoguHinawa")).toBe(false)
		-- 発火の表の行は、繰り返し出す行（kurikaeshi。#232 の追手の将に近づいた時の一言）のほかは全部が物語の行
		local shinGyo = SenkyoSerifu.entriesOf("Iga2Shin")
		local shinMonogatari = 0
		for _, entry in shinGyo do
			expect(Serifu.isMonogatari(entry.id)).toBe(not entry.kurikaeshi)
			if not entry.kurikaeshi then
				shinMonogatari += 1
			end
		end
		expect(shinMonogatari).toBe(kazuShin)
		expect(#shinGyo).toBe(kazuShin + 1)
		expect(Serifu.isMonogatari("Iga2ShinDasshutsu")).toBe(false)
		expect(Serifu.isMonogatari("Iga2ShinDasshutsuAtoza1")).toBe(false)
		expect(Serifu.isMonogatari("Iga2ShinOiteMugen")).toBe(false)
		expect(Serifu.isMonogatari("Iga2ShinOiteSoguu")).toBe(false)
		expect(Serifu.isMonogatari("DankaiIga2ShinShurai")).toBe(false)
		expect(Serifu.isMonogatari("MokuhyoAun")).toBe(false)
		for id in Serifu.monogatariIds do
			expect(Serifu.textOf(id) ~= nil).toBe(true)
		end
		-- 伊賀第1ステージの発火の表は台本の行だけなので、どれも物語の行。試験用ステージの表は当たらない
		for _, entry in SenkyoSerifu.entriesOf("Iga1") do
			expect(Serifu.isMonogatari(entry.id)).toBe(true)
		end
		for _, entry in SenkyoSerifu.entriesOf("Test") do
			expect(Serifu.isMonogatari(entry.id)).toBe(false)
		end
		-- 汎用の一時退避と最終離脱・討ち取り・決着の締め台詞・試験用の行・表に無い ID
		for _, id in
			{
				"TaihiAun1",
				"TaihiKarma3",
				"TaihiIga2",
				"TaihiFuma1",
				"SaigoIga1",
				"SaigoFuma2",
				"Uchitori",
				"KetchakuAtozaShori",
				"ShikenTsujo",
				"ShikenNagai",
				"ShikenKaishi",
				"Shiranai",
				"",
			}
		do
			expect(Serifu.isMonogatari(id)).toBe(false)
		end
	end
)

test(
	"物語の行は待ちが重なっても早送りせず、文の長さの秒数のまま出す（#125 の PM判断 2026-11-10）",
	function()
		local p = Config.Serifu
		local nagai = Serifu.textOf("ShikenNagai") :: string
		local s02 = KaishiKaiwa.textOf("Iga1Start.S02") :: string
		for machi = 0, Config.Serifu.BattleQueueMax do
			expect(Serifu.battleTime(nagai, machi, true)).toBe(p.BattleTimeMax)
			expect(Serifu.battleTime(s02, machi, true)).toBe(Serifu.battleTime(s02))
			expect(Serifu.battleTime("参る！", machi, true)).toBe(p.BattleTime)
			-- 物語でない行は今までどおり（待ちが BattleIsogiMachi 本以上なら BattleIsogiTime 秒）
			local ippan = if machi >= p.BattleIsogiMachi then p.BattleIsogiTime else p.BattleTimeMax
			expect(Serifu.battleTime(nagai, machi, false)).toBe(ippan)
			expect(Serifu.battleTime(nagai, machi)).toBe(ippan)
		end
		expect(Serifu.battleTime(s02, nil, true)).toBe(Serifu.battleTime(s02))
		-- 延ばす前の値の組（一律 4 秒）では、物語の行も 4 秒
		Serifu.kirikae("Mae")
		expect(Serifu.battleTime(nagai, p.BattleIsogiMachi, true)).toBe(4)
		Serifu.kirikae(nil)
	end
)

-- SerifuController と同じ進み方（1本を battleTime 秒。出し始めるときの待ちの数と、物語の行かを渡す）で、時刻 0 に届いた
-- 台詞 ID ids を順に出したときの、各台詞の出し始めの秒と、全部を出し終える秒
local function jikokuhyo(ids: { string }): ({ number }, number)
	local queue: Serifu.BattleQueue<string> = Serifu.newBattleQueue()
	local generation = Serifu.push(queue, ids[1]) :: number
	local hajime = {}
	local now = 0
	local first = Serifu.nextOf(queue, generation) :: string
	for index = 2, #ids do
		Serifu.push(queue, ids[index])
	end
	local id: string? = first
	while id do
		table.insert(hajime, now)
		now += Serifu.battleTime(Serifu.textOf(id) :: string, #queue.items, Serifu.isMonogatari(id))
		id = Serifu.nextOf(queue, generation)
	end
	return hajime, now
end

test(
	"重なった台詞は、物語の行を文の長さのまま出し、汎用の行だけ 4 秒で送る（#184 の PM判断（1）、#125 の PM判断 2026-11-10）",
	function()
		local p = Config.Serifu
		-- 伊賀1で一番重なる 8 本（門前→アウン最終離脱→討ち取り→アトザ到着。TaihiSerifu.spec の並び）。討ち取りのほかは台本の行
		local ids = { "Iga1B41", "Iga1B12", "Uchitori", "Iga1B42", "Iga1B28", "Iga1B33", "Iga1B34", "Iga1B35" }
		local hajime, owari = jikokuhyo(ids)
		expect(#hajime).toBe(#ids)
		Serifu.kirikae("Mae")
		local maeHajime, maeOwari = jikokuhyo(ids)
		Serifu.kirikae(nil)
		-- 延ばす前は 1 本 4 秒で、最後の 1 本は 28 秒待って 32 秒で終わる
		expect(maeHajime[#ids]).toBe(28)
		expect(maeOwari).toBe(32)
		-- 台本の 7 本は待ちが何本でも文の長さの秒数、討ち取り（待ち 5 本）だけ 4 秒。最後の 1 本は 38.1 秒待って 44.7 秒で終わる
		-- （物語の行も 4 秒で送っていた前は 31.2 秒待って 37.1 秒。読む時間を取る分だけ後ろへ延びる）
		local at = 0
		for index, id in ids do
			expect(hajime[index]).toBeNear(at, 1e-9)
			at += if id == "Uchitori" then p.BattleIsogiTime else Serifu.battleTime(Serifu.textOf(id) :: string)
		end
		expect(owari).toBeNear(at, 1e-9)
		expect(hajime[#ids]).toBeNear(38.1, 1e-6)
		expect(owari).toBeNear(44.7, 1e-6)
		-- 待つ台詞は順番待ちの上限に収まり、1 本も落ちない
		expect(#ids - 1 <= p.BattleQueueMax).toBe(true)
		-- 汎用の行だけが重なったときは、今までどおり待ちが 3 本以上の間は 4 秒で送る
		local ippan = { "ShikenNagai", "ShikenNagai", "ShikenNagai", "ShikenNagai", "ShikenNagai", "ShikenNagai" }
		local ippanHajime, ippanOwari = jikokuhyo(ippan)
		expect(ippanHajime[4]).toBe(3 * p.BattleIsogiTime)
		expect(ippanOwari).toBe(3 * p.BattleIsogiTime + 3 * p.BattleTimeMax)
		-- 1 本だけ・2 本だけなら、どれも起点の秒より短くしない
		local _, hitori = jikokuhyo({ ids[1] })
		expect(hitori >= p.BattleTime).toBe(true)
		local _, futari = jikokuhyo({ ids[1], ids[2] })
		expect(futari >= p.BattleTime * 2).toBe(true)
		-- 一時退避の文は物語の行でないので、待ちが長ければ期限（MachiMax）で出さずに外れる決まりのまま
		expect(Serifu.isMonogatari("TaihiAun1")).toBe(false)
		expect(TaihiSerifu.kigenGire("TaihiAun1", 0, Config.TaihiSerifu.MachiMax + 0.1)).toBe(true)
		expect(TaihiSerifu.kigenGire("Iga1B12", 0, 100)).toBe(false)
	end
)

test(
	"延ばした表示の途中で決着しても、出している1本と待っている台詞は決着の後へ残らない（#184 の PM判断（1））",
	function()
		local queue: Serifu.BattleQueue<string> = Serifu.newBattleQueue()
		local nagai = Serifu.textOf("ShikenNagai") :: string
		local generation = Serifu.push(queue, nagai) :: number
		expect(Serifu.nextOf(queue, generation)).toBe(nagai)
		-- 長い1本（上限の秒）を出している間に、到着の前の話と古い戦況が後ろに並ぶ
		Serifu.push(queue, Serifu.textOf("Iga1B31") :: string)
		Serifu.push(queue, Serifu.textOf("Iga1B41") :: string)
		expect(Serifu.battleTime(nagai, #queue.items) > 4).toBe(true)
		-- 表示の途中で決着（戦闘のフェーズを離れる）。SerifuController は leftBattle で discard し、枠を隠す
		expect(Serifu.leftBattle("Battle", "EventScene")).toBe(true)
		expect(Serifu.discard(queue)).toBe(2)
		-- 延びた待ちから覚めた古い処理は、何も取り出せず、今の処理でもない（枠に触らない）
		expect(Serifu.nextOf(queue, generation)).toBe(nil)
		expect(Serifu.isCurrent(queue, generation)).toBe(false)
		-- 決着の後に届いた台詞（締め台詞）は新しい処理で、古い台詞を挟まずに出る
		local tsugi = Serifu.push(queue, "締め") :: number
		expect(tsugi ~= generation).toBe(true)
		expect(Serifu.nextOf(queue, tsugi)).toBe("締め")
		expect(Serifu.nextOf(queue, tsugi)).toBe(nil)
	end
)

test(
	"「先に出す」台詞（#365）の印は台詞 ID で引く。印のある ID は全部表にあり、物語の行・台本の間とは重ならない",
	function()
		local kazu = 0
		for id in Serifu.sakidashiIds do
			kazu += 1
			expect({ id, Serifu.isSakidashi(id), Serifu.textOf(id) ~= nil } :: { any }).toEqual(
				{ id, true, true } :: { any }
			)
			expect({ id, Serifu.isMonogatari(id), Serifu.maOf(id) } :: { any }).toEqual({ id, false, nil } :: { any })
		end
		expect(kazu > 0).toBe(true)
		-- ほかの行と、表に無い ID は false
		for _, id in { "ShikenTsujo", "Uchitori", "Iga1B12", "KyuchiOreiRei", "Nai", "Iga1Start.S11" } do
			expect({ id, Serifu.isSakidashi(id) } :: { any }).toEqual({ id, false } :: { any })
		end
	end
)

test(
	"出しておく秒（#365）: 発する側が渡した秒があれば、文の長さにも待ちの数にもよらずその秒。省くか正しくなければ今までの秒",
	function()
		local p = Config.Serifu
		local mijikai, nagai = Serifu.textOf("ShikenTanshuku") :: string, Serifu.textOf("ShikenNagai") :: string
		-- 省くと今までどおり（短い文は BattleTime、長い文は延び、待ちが重なれば BattleIsogiTime）
		expect(Serifu.battleTime(mijikai)).toBe(p.BattleTime)
		expect(Serifu.battleTime(nagai) > p.BattleTime).toBe(true)
		expect(Serifu.battleTime(nagai, p.BattleIsogiMachi)).toBe(p.BattleIsogiTime)
		expect(Serifu.battleTime(mijikai, 0, false, nil)).toBe(p.BattleTime)
		-- 渡すと、その秒（長い文でも・待ちが重なっても・物語の行でも）
		expect(Serifu.battleTime(mijikai, 0, false, 3)).toBe(3)
		expect(Serifu.battleTime(nagai, 0, false, 3)).toBe(3)
		expect(Serifu.battleTime(nagai, p.BattleIsogiMachi, false, 3)).toBe(3)
		expect(Serifu.battleTime(nagai, 0, true, 3)).toBe(3)
		expect(Serifu.battleTime(mijikai, 0, false, 10)).toBe(10)
		-- 正しくない秒（0 以下・無限）は無いのと同じ
		expect(Serifu.battleTime(mijikai, 0, false, 0)).toBe(p.BattleTime)
		expect(Serifu.battleTime(mijikai, 0, false, -1)).toBe(p.BattleTime)
		expect(Serifu.battleTime(mijikai, 0, false, math.huge)).toBe(p.BattleTime)
		-- Remote で届いた値の確かめ
		expect({ Serifu.isDashiByo(3), Serifu.isDashiByo(0.1) }).toEqual({ true, true })
		for _, value in { 0, -1, math.huge, 0 / 0, "3", true } :: { any } do
			expect(Serifu.isDashiByo(value)).toBe(false)
		end
		expect(Serifu.isDashiByo(nil)).toBe(false)
	end
)
