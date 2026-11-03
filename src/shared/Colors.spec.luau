--!strict
-- 仮モデルの敵味方の色分け（#142 の PM判断 2026-10-23「本番モデル導入までの敵味方識別を先行」）。
-- Colors.luau は Color3 を使うので require せず、色の表と、体を作るサービスの書き方を読んで確かめる
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function readSource(path: string): string
	local source = testkit.readFile(path)
	if not source then
		error(`{path} を読めない`)
	end
	return source
end

local function expectLines(path: string, source: string, lines: { string })
	for _, line in lines do
		if not string.find(source, line, 1, true) then
			error(`{path} に「{line}」が無い`)
		end
	end
end

local function countOf(source: string, word: string): number
	local count = 0
	local from = 1
	while true do
		local found = string.find(source, word, from, true)
		if not found then
			return count
		end
		count += 1
		from = found + #word
	end
end

test(
	"敵軍の体の色は軍の赤だけを載せ、味方軍・軍の色・本番の4クランの色を書き換えない",
	function()
		local path = "src/shared/Colors.luau"
		local source = readSource(path)
		expectLines(path, source, {
			"Colors.Body = {\n\tTekigun = Colors.Gun.Tekigun,\n} :: { [Gun.Gun]: Color3? }",
			-- 軍の色（ミニマップ・HUD・体力バー）
			"Mikatagun = Color3.fromRGB(60, 130, 230),",
			"Tekigun = Color3.fromRGB(220, 60, 50),",
			-- 本番の4クランのモデルの色（#142 の 10/14 のコメント、10/15 の開発者の決定。伊賀は 2026-11-03 の本人の決定で元の絵の紺）
			"Iga = Color3.fromRGB(42, 47, 65),",
			"Koga = Color3.fromRGB(80, 130, 60),",
			"Fuma = Color3.fromRGB(100, 50, 120),",
			"Saika = Color3.fromRGB(200, 120, 40),",
		})
		local bodyStart = string.find(source, "Colors.Body = {", 1, true) :: number
		local bodyEnd = string.find(source, "}", bodyStart, true) :: number
		expect(string.find(string.sub(source, bodyStart, bodyEnd), "Mikatagun", 1, true)).toBe(nil)
	end
)

test(
	"下忍の体は、ひな形を作る1か所で敵軍なら軍の色を先に引き、出す体はひな形の複製だけ（補充・増援・出し直し・先読みも同じ）",
	function()
		local path = "src/server/Services/EnemyService.luau"
		local source = readSource(path)
		expectLines(path, source, {
			"local paint = Colors.Body[gun] or color or ENEMY_COLORS[kind]",
			-- R15 の体のキーは種類・軍・塗る色（Karada.hinagataKeyOf。骨の体のキーは組んだ体の名前で分ける。#142）
			"local key = Karada.hinagataKeyOf(kind, gun, paint:ToHex(), karada)",
			"else buildTemplate(kind, ENEMY_DEFS[kind], paint)",
			"local model = template.model:Clone()",
		})
		-- ひな形を作るのは templateFor の中の1か所（定義と呼び出し）、Humanoid のモデルを作るのは buildTemplate だけ
		expect(countOf(source, "buildTemplate(")).toBe(2)
		expect(countOf(source, "CreateHumanoidModelFromDescription(")).toBe(1)
		-- 複製はひな形からの体と、骨の体のひな形を組んだ体から写す1か所（骨の体は塗らない。#142）
		expect(countOf(source, ":Clone()")).toBe(2)
		expect(countOf(source, "local model = body:Clone()")).toBe(1)
		-- 体の部品の色を後から塗り替えない（被弾の光は Highlight で、部品の色を変えない）
		expect(countOf(source, "TorsoColor = ")).toBe(1)
		expect(string.find(source, "%.Color = color")).toBe(nil)
	end
)

test(
	"敵軍の上忍・首領の個体は軍ごとの雛形で胴と腕を軍の色に塗り、操作キャラクター・役者・名札の縁取りは塗らない",
	function()
		local kotaiPath = "src/server/Services/JoninKotaiService.luau"
		local kotai = readSource(kotaiPath)
		expectLines(kotaiPath, kotai, {
			"local key = JoninKarada.templateKeyOf(gun, id,",
			"else Appearance.createModel(id, Colors.Body[gun])",
			"pcall(templateOf, jonin.id, jonin.gun)",
			"local model = (template :: Model):Clone()",
		})
		expect(countOf(kotai, "Appearance.createModel(")).toBe(1)
		-- 雛形の写しと、骨の体の雛形（組んだ体の写し。テクスチャのままで軍の色に塗らない。#143）の2つ
		expect(countOf(kotai, ":Clone()")).toBe(2)
		expectLines(kotaiPath, kotai, { "local model = body:Clone()" })

		local appearancePath = "src/shared/Appearance.luau"
		local appearance = readSource(appearancePath)
		expectLines(appearancePath, appearance, {
			"local color = bodyColor or Colors.Character[characterId] or FALLBACK_COLOR",
			"Appearance.describe(characterId, bodyColor)",
			-- 操作キャラクターはキャラクターの色のまま
			"humanoid:ApplyDescription(Appearance.describe(characterId))",
			-- 名札の縁取りはキャラクターの色のまま
			"label.TextStrokeColor3 = Colors.Character[characterId] or FALLBACK_COLOR",
		})
		-- 役者の雛形（骨の体を組めていないキャラクターの仮の見た目。#139）は色を渡さない
		local eventPath = "src/server/Services/EventSceneService.luau"
		local event = readSource(eventPath)
		expectLines(eventPath, event, { "return Appearance.createModel(characterId)" })
		expect(countOf(event, "Appearance.createModel(")).toBe(1)
	end
)
