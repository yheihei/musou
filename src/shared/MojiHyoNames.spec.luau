--!strict
-- 名前の表（MojiHyoNames と、秘計の名前）が、データの定義と食い違っていないかを見張る（#392）。
-- 日本語の画面は今までどおりデータの名前で出て、英語の画面は表の英語で出る。
local Characters = require("./Characters")
local Haichi = require("./Haichi")
local Hikei = require("./Hikei")
local Moji = require("./Moji")
local MojiHyo = require("./MojiHyo")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 今の言語を en にして fn を呼び、終わったら（失敗しても）既定へ戻す
local function eigoDe(fn: () -> ())
	Moji.setGengo("en")
	local ok, err = pcall(fn)
	Moji.setGengo(Moji.KITEI)
	if not ok then
		error(err, 0)
	end
end

-- 表の日本語がデータの名前と同じで、英語の行がある
local function onaji(key: string, namae: string)
	if MojiHyo.ja[key] ~= namae then
		error(`{key} の日本語「{tostring(MojiHyo.ja[key])}」がデータの「{namae}」と違う`, 0)
	end
	if MojiHyo.en[key] == nil then
		error(`{key} が en の表に無い`, 0)
	end
end

test(
	"キャラクターの名前と頭文字は、表の日本語が定義と同じで、英語の行がある",
	function()
		local kazu = 0
		for id, character in Characters.definitions do
			kazu += 1
			onaji(`Character.{id}.Name`, character.displayName)
			expect(Characters.nameOf(id)).toBe(character.displayName)
			if character.initial then
				onaji(`Character.{id}.Initial`, character.initial)
			end
		end
		expect(kazu > 0).toBe(true)
		-- 定義に無い ID は ID のまま
		expect(Characters.nameOf("Inai")).toBe("Inai")
		expect(Characters.initialOf("Inai")).toBe("I")
	end
)

test(
	"クラン・奥義・ステージ・秘計の名前は、表の日本語が定義と同じで、英語の行がある",
	function()
		for id, namae in Characters.clanNames :: { [string]: string } do
			onaji(`Clan.{id}.Name`, namae)
			expect(Characters.clanNameOf(id)).toBe(namae)
		end
		for id, namae in Characters.ougiNames do
			onaji(`Ougi.{id}.Name`, namae)
			expect(Characters.ougiNameOf(id)).toBe(namae)
		end
		for id, stage in Stages.definitions do
			onaji(`Stage.{id}.Name`, stage.displayName)
			expect(Stages.nameOf(id)).toBe(stage.displayName)
		end
		for id, definition in Hikei.definitions do
			onaji(`Hikei.{id}.Name`, definition.displayName)
			expect(Hikei.nameOf(id)).toBe(definition.displayName)
		end
		expect(Stages.nameOf("Inai")).toBe("Inai")
		expect(Hikei.nameOf("Inai")).toBe("Inai")
	end
)

test(
	"拠点の名前は、どの配置でも表の日本語が配置の name と同じで、英語の行がある",
	function()
		local kazu = 0
		for _, haichi in Haichi.definitions do
			for _, kyoten in haichi.kyoten do
				kazu += 1
				local namae = kyoten.name or kyoten.id
				expect(Haichi.kyotenNameOf(kyoten)).toBe(namae)
				-- 符号のキーが表にある（英語の画面で元の名前に落ちない）
				local key = string.match(Haichi.kyotenFugoOf(kyoten), "^@{([%w%.]+)|")
				if key == nil then
					error(`{haichi.stageId} の拠点 {kyoten.id} の名前が符号でない`, 0)
				end
				onaji(key :: string, namae)
			end
		end
		expect(kazu > 0).toBe(true)
	end
)

test("英語の画面では、名前が英語で出る", function()
	eigoDe(function()
		expect(Characters.nameOf("Jin")).toBe("Jin")
		expect(Characters.nameOf("Hayate")).toBe("Hayate")
		expect(Characters.initialOf("Atoza")).toBe("T")
		-- 頭文字の定義が無い人物は、英語の名前の 1 文字目
		expect(Characters.initialOf("Jin")).toBe("J")
		expect(Characters.clanNameOf("Fuma")).toBe("Fuma")
		expect(Stages.nameOf("Iga1")).toBe("The Fuma Raid")
		expect(Hikei.nameOf("Fukuhei")).toBe("Ambush")
		local iga1 = Haichi.get("Iga1") :: Haichi.Haichi
		expect(Haichi.kyotenNameOf(iga1.kyoten[1])).toBe("Iga Main Camp")
		-- 拠点の表を分け合う配置（伊賀1 の比較用の定義）も同じ名前
		local gundan = Haichi.get("Iga1Gundan") :: Haichi.Haichi
		expect(Haichi.kyotenNameOf(gundan.kyoten[1])).toBe("Iga Main Camp")
	end)
end)

test(
	"戦場の名前は、日本語で今までどおり、英語で表の文。符号は読む側の言語で組める",
	function()
		expect(Characters.senjoNameOf("Karma", "Tekigun", false)).toBe("カルマ")
		expect(Characters.senjoNameOf("Hayate", "Mikatagun", true)).toBe("味方首領 ハヤテ")
		expect(Characters.senjoNameOf("ShikenJonin1", "Tekigun", false)).toBe("上忍1")
		expect(Characters.senjoNameOf("Inai", "Tekigun", false)).toBe("Inai")
		local fugo = Characters.senjoFugoOf("Hayate", "Mikatagun", true)
		expect(Moji.toku(fugo, "ja")).toBe("味方首領 ハヤテ")
		expect(Moji.toku(fugo, "en")).toBe("Allied Commander Hayate")
		expect(Moji.toku(Characters.senjoFugoOf("ShikenJonin1", "Tekigun", false), "en")).toBe("Jonin 1")
		expect(Moji.toku(Characters.senjoFugoOf("Karma", "Tekigun", false), "en")).toBe("Karma")
		eigoDe(function()
			expect(Characters.senjoNameOf("Karma", "Tekigun", false)).toBe("Karma")
		end)
	end
)
