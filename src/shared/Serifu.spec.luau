--!strict
local Characters = require("./Characters")
local Config = require("./Config")
local Haichi = require("./Haichi")
local Jonin = require("./Jonin")
local SenkyoSerifu = require("./SenkyoSerifu")
local Serifu = require("./Serifu")
local Stages = require("./Stages")
local TairyokuWaku = require("./TairyokuWaku")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("台詞 ID から文を引け、無い ID は nil", function()
	expect(Serifu.textOf("ShikenTanshuku")).toBe("参る！")
	expect(Serifu.textOf("Nowhere")).toBe(nil)
	for id, text in Serifu.definitions do
		expect(#id > 0 and #text > 0).toBe(true)
	end
end)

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
	-- 決着で終了のイベントシーンかリザルトへ、出撃したメンバーが全員抜けてロビーへ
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

-- 戦闘中の台詞の枠の意匠（#182 の HUD 監査の 17）。枠を作るクライアントの部品の書き方を読んで確かめる
test(
	"戦闘中の台詞の枠は HUD の一時の知らせの意匠（墨の地・薄い金属の縁）で作り、地は左下の体力の枠の一番濃い所と同じ透明度で、古い意匠（灰色の地・金の縁・角の丸み 8）を使わない",
	function()
		local serifu = testkit.readFile("src/client/Controllers/SerifuController.luau") :: string
		local isho = testkit.readFile("src/client/HudIsho.luau") :: string
		expect(serifu ~= nil and isho ~= nil).toBe(true)
		expect(string.find(serifu, "local panel = HudIsho.shirase({", 1, true) ~= nil).toBe(true)
		for _, old in { "Ui.Color.Panel", "UDim.new(0, 8)", '"UIStroke", { Color = Ui.Color.Accent' } do
			if string.find(serifu, old, 1, true) then
				error(`SerifuController.luau に古い意匠の「{old}」が残る`)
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
