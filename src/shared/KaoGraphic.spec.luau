--!strict
local Characters = require("./Characters")
local KaoGraphic = require("./KaoGraphic")
local RemoteSchema = require("./RemoteSchema")
local SenkyoSerifu = require("./SenkyoSerifu")
local TaihiSerifu = require("./TaihiSerifu")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- M1 の操作キャラクター4人と味方軍の首領ハヤテ
local M1 = { "Jin", "Torika", "Sekishusai", "KanaOni", "Hayate" }

-- PNG の頭（IHDR）から幅・高さ・色の形式を読む。色の形式 2 は RGB、6 は RGBA（透過あり）
local function pngHeader(data: string): (number, number, number)
	expect(string.sub(data, 1, 8)).toBe("\137PNG\r\n\26\n")
	expect(string.sub(data, 13, 16)).toBe("IHDR")
	local width, height = string.unpack(">I4>I4", data, 17)
	local colorType = string.byte(data, 26)
	return width, height, colorType
end

-- 公式原画の登録を一時的に差し替えて fn を流し、終わったら（失敗しても）元へ戻す。nil は公式原画の無いキャラクター
local function withGenga(characterId: string, genga: KaoGraphic.Genga?, fn: () -> ())
	local saved = KaoGraphic.genga[characterId]
	KaoGraphic.genga[characterId] = genga :: any
	local ok, message = pcall(fn)
	KaoGraphic.genga[characterId] = saved
	if not ok then
		error(message, 0)
	end
end

test(
	"旧の生成画像のキャラクターは定義表にあり、5つの表情すべてに正の整数のアセット ID がある",
	function()
		local count = 0
		for characterId, images in KaoGraphic.definitions do
			count += 1
			expect(Characters.get(characterId) ~= nil).toBe(true)
			for _, hyojo in RemoteSchema.hyojo do
				local id = images[hyojo]
				expect(type(id) == "number" and id > 0 and id == math.floor(id)).toBe(true)
			end
		end
		expect(count > 0).toBe(true)
	end
)

test(
	"公式原画のキャラクターは定義表にあり、NINJAMCP の ID は # と3桁の数字、アセット ID は 0（登録待ち）以上の整数",
	function()
		local seen: { [string]: string } = {}
		for characterId, genga in KaoGraphic.genga do
			expect(Characters.get(characterId) ~= nil).toBe(true)
			expect(string.match(genga.ninja, "^#%d%d%d$") ~= nil).toBe(true)
			expect(seen[genga.ninja]).toBe(nil)
			seen[genga.ninja] = characterId
			expect(genga.assetId >= 0 and genga.assetId == math.floor(genga.assetId)).toBe(true)
		end
	end
)

test(
	"M1 の5人は NINJAMCP の公式原画の出典がある（刃 #001・酉花 #012・石舟斎 #038・金鬼 #005・ハヤテ #014）",
	function()
		local expected = { Jin = "#001", Torika = "#012", Sekishusai = "#038", KanaOni = "#005", Hayate = "#014" }
		for _, characterId in M1 do
			expect(KaoGraphic.genga[characterId].ninja).toBe(expected[characterId])
		end
	end
)

test("カルマは公式原画の出典があり、どの表情でも同じ 1 枚を返す（#25）", function()
	expect(KaoGraphic.genga.Karma.ninja).toBe("#024")
	expect(KaoGraphic.get("Karma", "Tsujo")).toBe(80644920848839)
	expect(KaoGraphic.imageOf("Karma", "Kumon")).toBe("rbxassetid://80644920848839")
end)

test("アウンとアトザは登録した公式原画 1 枚を、どの表情でも返す（#25）", function()
	expect(KaoGraphic.genga.Aun.ninja).toBe("#029")
	expect(KaoGraphic.genga.Atoza.ninja).toBe("#013")
	expect(KaoGraphic.imageOf("Aun", "Tsujo")).toBe("rbxassetid://102114165498312")
	expect(KaoGraphic.imageOf("Aun", "Kumon")).toBe("rbxassetid://102114165498312")
	expect(KaoGraphic.imageOf("Atoza", "Ikari")).toBe("rbxassetid://87622696829494")
	expect(KaoGraphic.imageOf("Atoza", "Yorokobi")).toBe("rbxassetid://87622696829494")
	for _, characterId in { "Aun", "Atoza" } do
		local data = testkit.readFile(KaoGraphic.gengaPathOf(characterId))
		local width, height, colorType = pngHeader(data)
		expect(width).toBe(KaoGraphic.SIZE)
		expect(height).toBe(KaoGraphic.SIZE)
		expect(colorType).toBe(2)
	end
end)

test(
	"アウンとアトザの戦闘の台詞は話者の ID で顔の登録表につながり、登録すればどの台詞にも同じ1枚が出る（#25）",
	function()
		local speakers: { [string]: number } = { Aun = 0, Atoza = 0 }
		for _, entry in SenkyoSerifu.entriesOf("Iga1") do
			if speakers[entry.speaker] then
				speakers[entry.speaker] += 1
			end
		end
		expect(speakers.Aun > 0 and speakers.Atoza > 0).toBe(true)
		-- アウンの一時退避と最終離脱も、話者はアウン（TaihiSerifu の組を上忍の ID で引く）
		expect(TaihiSerifu.kumiOfJonin.Aun).toBe("Aun")
		for _, characterId in { "Aun", "Atoza" } do
			local genga = KaoGraphic.genga[characterId]
			local assetId = genga.assetId
			genga.assetId = 123456
			for _, hyojo in { "Tsujo", "Ikari", "Odoroki", "Yorokobi", "Kumon" } do
				expect(KaoGraphic.imageOf(characterId, hyojo :: any)).toBe("rbxassetid://123456")
			end
			genga.assetId = assetId
		end
	end
)

test("M1 の5人の5表情を引ける", function()
	for _, characterId in M1 do
		for _, hyojo in RemoteSchema.hyojo do
			local id = KaoGraphic.get(characterId, hyojo) :: number
			expect(type(id) == "number" and id > 0).toBe(true)
			expect(KaoGraphic.imageOf(characterId, hyojo)).toBe(`rbxassetid://{id}`)
		end
	end
end)

test(
	"公式原画を登録したキャラクターは、5つの表情のどれを求めても同じ1枚を返す",
	function()
		withGenga("Jin", { ninja = "#001", assetId = 1234567 }, function()
			for _, hyojo in RemoteSchema.hyojo do
				expect(KaoGraphic.get("Jin", hyojo)).toBe(1234567)
				expect(KaoGraphic.imageOf("Jin", hyojo)).toBe("rbxassetid://1234567")
			end
		end)
	end
)

test(
	"公式原画が登録待ち（0）か無いキャラクターは、旧の生成画像のその表情を返す",
	function()
		withGenga("Jin", { ninja = "#001", assetId = 0 }, function()
			for _, hyojo in RemoteSchema.hyojo do
				expect(KaoGraphic.get("Jin", hyojo)).toBe(KaoGraphic.definitions.Jin[hyojo])
			end
		end)
		withGenga("Torika", nil, function()
			for _, hyojo in RemoteSchema.hyojo do
				expect(KaoGraphic.get("Torika", hyojo)).toBe(KaoGraphic.definitions.Torika[hyojo])
			end
		end)
	end
)

test(
	"アセット ID は表情どうし、キャラクターどうし、公式原画と旧の生成画像とで重ならない",
	function()
		local seen: { [number]: string } = {}
		for characterId, images in KaoGraphic.definitions do
			for _, hyojo in RemoteSchema.hyojo do
				local id = images[hyojo]
				expect(seen[id]).toBe(nil)
				seen[id] = `{characterId}.{hyojo}`
			end
		end
		for characterId, genga in KaoGraphic.genga do
			if genga.assetId > 0 then
				expect(seen[genga.assetId]).toBe(nil)
				seen[genga.assetId] = `{characterId}.genga`
			end
		end
	end
)

test("登録表に無いキャラクターは nil で、画面は顔の枠を出さない", function()
	expect(KaoGraphic.get("Nobody", "Tsujo")).toBe(nil)
	expect(KaoGraphic.imageOf("Nobody", "Tsujo")).toBe(nil)
end)

test(
	"別の出会いとして ID を分けた仮の役は、最初の出会いの ID と同じ顔を引く（本人の依頼 2026-11-24。七の砦の岩爺・咲耶・狐白）",
	function()
		local kazu = 0
		for id, character in Characters.definitions do
			if character.honnin then
				kazu += 1
				-- 2 度目の出会いの ID には顔を登録しない（同じ人物に 2 つ持たない）
				expect(KaoGraphic.genga[id]).toBe(nil)
				expect(KaoGraphic.definitions[id]).toBe(nil)
				for _, hyojo in RemoteSchema.hyojo do
					expect(KaoGraphic.get(id, hyojo)).toBe(KaoGraphic.get(character.honnin, hyojo))
					expect(KaoGraphic.imageOf(id, hyojo)).toBe(KaoGraphic.imageOf(character.honnin, hyojo))
				end
			end
		end
		-- 七の砦の 3 人と、十一の砦の罠の岩爺 3 人（2026-11-27）と、伊賀3 の甲賀の城の岩爺・咲耶（#159）と、伊賀3 の 4 段の
		-- 倒せない強敵（狐白の体。#249）と、伊賀4 の連合軍の岩爺・咲耶（#362）と雑賀の副将の狐白（#399）と、9 段の裏切りで
		-- 絵巻蔵に現れる狐白（#415）
		expect(kazu).toBe(13)
	end
)

test(
	"伊賀2 の 7 人の顔は、公式原画から切り抜いた 512 × 512 の PNG で、登録した画像の ID が登録表にある（本人の依頼と承認 2026-11-24）",
	function()
		for _, id in { "KariRei", "KariYui", "KariAnne", "KariShion", "KariGanzi", "KariSakuya", "KariKohaku" } do
			local data = testkit.readFile(KaoGraphic.gengaPathOf(id))
			expect(data ~= nil).toBe(true)
			local width, height, colorType = pngHeader(data :: string)
			expect(width).toBe(KaoGraphic.SIZE)
			expect(height).toBe(KaoGraphic.SIZE)
			expect(colorType == 2 or colorType == 6).toBe(true)
			-- 登録した画像の ID がある（0 や仮の ID を書かない）。どの表情でも同じ 1 枚
			local genga = KaoGraphic.genga[id]
			expect(genga ~= nil and genga.assetId > 0).toBe(true)
			for _, hyojo in RemoteSchema.hyojo do
				expect(KaoGraphic.get(id, hyojo)).toBe(genga.assetId)
			end
		end
		-- 七の砦の 2 度目の出会いは、最初の出会いと同じ顔
		for _, id in { "KariGanzi", "KariSakuya", "KariKohaku" } do
			expect(KaoGraphic.imageOf(id .. "Ato", "Tsujo")).toBe(KaoGraphic.imageOf(id, "Tsujo"))
			expect(KaoGraphic.imageOf(id .. "Ato", "Tsujo") ~= nil).toBe(true)
		end
	end
)

test("公式原画は assets/faces にあり、512 × 512 の PNG（背景は原画のまま）", function()
	for characterId in KaoGraphic.genga do
		local data = testkit.readFile(KaoGraphic.gengaPathOf(characterId))
		expect(data ~= nil).toBe(true)
		local width, height, colorType = pngHeader(data :: string)
		expect(width).toBe(KaoGraphic.SIZE)
		expect(height).toBe(KaoGraphic.SIZE)
		expect(colorType == 2 or colorType == 6).toBe(true)
	end
end)

test("旧の生成画像は assets/faces に残り、512 × 512 の透過ありの PNG", function()
	for characterId in KaoGraphic.definitions do
		for _, hyojo in RemoteSchema.hyojo do
			local path = KaoGraphic.pathOf(characterId, hyojo)
			local data = testkit.readFile(path)
			expect(data ~= nil).toBe(true)
			local width, height, colorType = pngHeader(data :: string)
			expect(width).toBe(KaoGraphic.SIZE)
			expect(height).toBe(KaoGraphic.SIZE)
			expect(colorType).toBe(6)
		end
	end
end)

test(
	"画像の置き場所はキャラクター ID の小文字の下で、公式原画は kao.png、旧の生成画像は表情の小文字",
	function()
		expect(KaoGraphic.gengaPathOf("KanaOni")).toBe("assets/faces/kanaoni/kao.png")
		expect(KaoGraphic.pathOf("KanaOni", "Yorokobi")).toBe("assets/faces/kanaoni/yorokobi.png")
	end
)
