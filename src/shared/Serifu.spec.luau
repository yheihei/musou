--!strict
local Characters = require("./Characters")
local Config = require("./Config")
local Haichi = require("./Haichi")
local Jonin = require("./Jonin")
local SenkyoSerifu = require("./SenkyoSerifu")
local Serifu = require("./Serifu")
local Stages = require("./Stages")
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

-- 戦闘中の台詞の枠の意匠（#182 の HUD 監査の 17）。枠を作るクライアントの部品の書き方を読んで確かめる
test(
	"戦闘中の台詞の枠は HUD の一時の知らせの意匠（墨の地・薄い金属の縁）で作り、地は左下の体力の枠と同じ透明度で、古い意匠（灰色の地・金の縁・角の丸み 8）を使わない",
	function()
		local serifu = testkit.readFile("src/client/Controllers/SerifuController.luau") :: string
		local isho = testkit.readFile("src/client/HudIsho.luau") :: string
		local hud = testkit.readFile("src/client/Controllers/HUDController.luau") :: string
		expect(serifu ~= nil and isho ~= nil and hud ~= nil).toBe(true)
		expect(string.find(serifu, "local panel = HudIsho.shirase({", 1, true) ~= nil).toBe(true)
		for _, old in { "Ui.Color.Panel", "UDim.new(0, 8)", '"UIStroke", { Color = Ui.Color.Accent' } do
			if string.find(serifu, old, 1, true) then
				error(`SerifuController.luau に古い意匠の「{old}」が残る`)
			end
		end
		local shirase = string.match(isho, "HudIsho%.Shirase = {.-Transparency = ([%d%.]+)")
		local panel = string.match(hud, "local PANEL_TRANSPARENCY = ([%d%.]+)")
		expect(shirase ~= nil).toBe(true)
		expect(shirase).toBe(panel)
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
		expect(Serifu.speakerNameOf("ShikenJonin3", names.ShikenJonin3)).toBe("味方将3")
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
					-- 名札・ミニマップの詳細と同じ名前で、表記は頭に1回だけ
					expect(name).toBe(names[entry.speaker])
					local _, count = string.gsub(name, "首領", "")
					local _, shoCount = string.gsub(name, "将", "")
					expect(count + shoCount).toBe(1)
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
