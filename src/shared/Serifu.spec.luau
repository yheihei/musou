--!strict
local Config = require("./Config")
local Serifu = require("./Serifu")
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
