--!strict
-- #139 の刃1体の試作を、musou のテストプレイで組み直す2本（サーバーとクライアント）を作る（2026-10-29）。
-- 検証用プレースの写し（rbxl）から刃のモデル・骨と、試作で流すクリップの区間を読み、testplay_jin.luau の手順と一緒に書く。
-- 別の Studio で検証用プレースを開いたり、Workspace へ貼ったりせずに試せる。新しいアップロードはしない（メッシュとテクスチャは
-- 取り込みでアップロード済みの ID を CreateMeshPartAsync で読む）。
--
-- 使い方（リポジトリの直下で。元のプレースではなく写しを渡す。rbxl は読むだけ）:
--   lune run kensho/meshy-rig/tools/jin_bundle <rbxl> <出力のフォルダ>
--
-- - <出力>/jin_server.luau: テストプレイのサーバー（コマンドバーのサーバー表示か execute_luau の Server）で1回打つ。刃を
--   StarterPlayer.StarterCharacter にし、クリップの文字列を ReplicatedStorage に置き、クリップを登録した一時 ID を窓口の
--   SetMotion で骨の体の項目（_G.JinTests）に入れる。打った後に Shutsugeki で出撃する
-- - <出力>/jin_server_parts/01.luau〜: jin_server.luau と同じことを、1 本 30KB までに分けたもの（クリップが 20 本で全体が
--   約 380KB になるため）。番号の順にサーバーで打つ。最後の本が刃を組んで差し替える
-- - <出力>/jin_client.luau: クライアントで1回打つ（出撃の前でも後でもよい）。同じクリップをクライアントでも登録する
--   （一時 ID は登録した側でしか読めない）。流すのはゲームの MotionController（#139 の PM判断 2026-10-29 17:45）
-- - 項目は、刃（Characters.luau の Jin）の武器種（手裏剣セット）の行動と奥義（火遁）の MeshySources（Motions.luau）の
--   クリップと区間のとおり（1〜6段・C1〜C6・ジャンプ攻撃・ガード・ガードの被弾・緊急回避・のけぞり・ダウン・起き上がり・火遁）。
--   クリップ編集に取り込んだクリップ（元クリップ）のまま流し、腰の移動は項目の strip のとおり抜く。写しが要るのは R15 の体だけ
-- - 一時のクリップはテストプレイの間だけの代わりで、公開した ID ではない。武器種の行動の ID（Motions.luau）は 0 のまま
-- - テストプレイを止めれば刃も StarterCharacter も窓口の差し替えも消える（Edit とプレースは変えない）

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local Characters = require("../../../src/shared/Characters") :: any
local FbxData = require("./fbx_data")
local Motions = require("../../../src/shared/Motions") :: any

local SOURCE = "kensho/meshy-rig/tools/testplay_jin.luau"
local CHARACTER = "Jin"
-- クリップを間引くコマ/秒（送る文字数を減らすため）
local FPS = 10

local placePath, outDir = process.args[1], process.args[2]
assert(placePath and outDir, "引数は <rbxl> <出力のフォルダ>")
assert(fs.isFile(SOURCE), `{SOURCE} が無い（リポジトリの直下で打つ）`)
local game = roblox.deserializePlace(fs.readFile(placePath))

local function long(text: string): string
	assert(not string.find(text, "]==]", 1, true), "文字列に ]==] がある")
	return "[==[" .. text .. "]==]"
end

-- クリップの文字列はタブで区切るので、貼るときにタブが崩れないよう、\t と \n の1行の文字列にする
local function quoted(text: string): string
	assert(not string.find(text, '["\\]'), '文字列に " か \\ がある')
	return '"' .. string.gsub(string.gsub(text, "\t", "\\t"), "\n", "\\n") .. '"'
end

-- testplay_jin.luau を関数で包んで、返す表を T に入れる
local steps = "local T = (function()\n" .. fs.readFile(SOURCE) .. "\nend)()\n"

-- 項目ごとの差し替え（label は窓口の SetMotion の項目の名前）と、クリップごとに書き出す区間（そのクリップを使う項目の区間を
-- 合わせた範囲）。腰の抜き方が xz 以外の項目は、クリップの名前の後ろに抜き方を付けて別に登録する（id508@all）
local character = Characters.get(CHARACTER)
assert(character, `Characters.luau に {CHARACTER} が無い`)
local tests, ranges, clipOrder = {}, {}, {}
local function addSlot(slot: any)
	local source = slot.source
	assert(source.strip == "xz" or source.strip == "all", `{Motions.meshySlotLabel(slot)} の抜き方 {source.strip}`)
	local clip = string.format("id%03d", source.clip)
	local key = if source.strip == "xz" then clip else `{clip}@{source.strip}`
	table.insert(tests, { label = Motions.meshySlotLabel(slot), clip = key, from = source.from, to = source.to })
	local range = ranges[key]
	if range then
		range.from = math.min(range.from, source.from)
		range.to = math.max(range.to, source.to)
	else
		ranges[key] = { name = clip, from = source.from, to = source.to }
		table.insert(clipOrder, key)
	end
end
for _, slot in Motions.meshySlots(character.bukishu) do
	addSlot(slot)
end
for _, slot in Motions.meshySlots("Ougi") do
	if slot.item == character.ougi then
		addSlot(slot)
	end
end

local model = FbxData.modelText(game)
local boneCount = #string.split(model, "\n") - 1
local clipTexts, clipLines = {}, {}
for _, key in clipOrder do
	local range = ranges[key]
	clipTexts[key] = FbxData.clipText(game, range.name, FPS, range.from, range.to)
	table.insert(clipLines, `\t["{key}"] = {quoted(clipTexts[key])},`)
end
local testLines = {}
for _, t in tests do
	table.insert(testLines, `\t\{ label = "{t.label}", clip = "{t.clip}", from = {t.from}, to = {t.to} },`)
end

-- 刃を組んで出撃の準備をし、クリップを登録して差し替える（_G.ClipData を入れた後に打つ）
local run = table.concat({
	`_G.JinModelData = {long(model)}`,
	"_G.JinTests = {",
	table.concat(testLines, "\n"),
	"}",
	steps,
	"local jin = T.buildJin()",
	"T.shareClips()",
	"local _, count = T.makeStarter(jin)",
	"jin:Destroy()",
	"for _, line in T.setTests(T.registerClips(_G.ClipData), _G.JinTests) do",
	"\tprint(line)",
	"end",
	`print(\`StarterCharacter を刃にした（関節 \{count}/22・骨 {boneCount}）。Shutsugeki で出撃する\`)`,
	"",
}, "\n")

local server = table.concat({
	"-- jin_bundle.luau が作った（#139）。musou のテストプレイのサーバーで1回打つ",
	"_G.ClipData = {",
	table.concat(clipLines, "\n"),
	"}",
	run,
}, "\n")

-- 1回に送る量を抑えた分け方（execute_luau は 1 回 30KB 前後で送れた）。クリップの文字列を行の区切りで切って _G.ClipData に
-- 足していく本を並べ、最後の本で刃を組んで差し替える
local PART_LIMIT = 30000
local parts, current = {}, { "_G.ClipData = {}" }
local size = #current[1]
local function push(statement: string)
	if size + #statement > PART_LIMIT then
		table.insert(parts, table.concat(current, "\n"))
		current, size = {}, 0
	end
	table.insert(current, statement)
	size += #statement + 1
end
for _, key in clipOrder do
	local piece, pieceSize = {}, 0
	local lines = string.split(clipTexts[key], "\n")
	local function flush(last: boolean)
		local text = table.concat(piece, "\n") .. if last then "" else "\n"
		push(`_G.ClipData["{key}"] = (_G.ClipData["{key}"] or "") .. {quoted(text)}`)
		piece, pieceSize = {}, 0
	end
	for index, line in lines do
		-- 今の本の残りに収まる所で切る（足す文の頭と引用の分を 200 字見ておく）
		if pieceSize + #line > PART_LIMIT - size - 200 then
			if #piece > 0 then
				flush(false)
			elseif #current > 0 then
				table.insert(parts, table.concat(current, "\n"))
				current, size = {}, 0
			end
		end
		table.insert(piece, line)
		pieceSize += #line + 2
		if index == #lines then
			flush(true)
		end
	end
end
table.insert(parts, table.concat(current, "\n"))
table.insert(parts, run)

local client = table.concat({
	"-- jin_bundle.luau が作った（#139）。musou のテストプレイのクライアントで1回打つ（出撃の前でも後でもよい）",
	steps,
	"local ids, matched = T.registerOnClient()",
	"local count = 0",
	"for _ in ids do",
	"\tcount += 1",
	"end",
	"print(`一時のクリップを {count} 本登録した。窓口の差し替えのうち、この一時 ID を使う項目 {matched} 件`)",
	"",
}, "\n")

if not fs.isDir(outDir) then
	fs.writeDir(outDir)
end
fs.writeFile(`{outDir}/jin_server.luau`, server)
fs.writeFile(`{outDir}/jin_client.luau`, client)
local partDir = `{outDir}/jin_server_parts`
if not fs.isDir(partDir) then
	fs.writeDir(partDir)
end
for _, name in fs.readDir(partDir) do
	if string.match(name, "^%d+%.luau$") then
		fs.removeFile(`{partDir}/{name}`)
	end
end
for index, part in parts do
	local header =
		`-- jin_bundle.luau が作った（#139）。musou のテストプレイのサーバーで、番号の順に打つ（{index}/{#parts}）`
	fs.writeFile(string.format("%s/%02d.luau", partDir, index), header .. "\n" .. part .. "\n")
end
print(
	`{outDir}/jin_server.luau（{#server} 字。項目 {#tests}・クリップ {#clipOrder} 本）と jin_client.luau（{#client} 字）、`
		.. `分けた {#parts} 本（jin_server_parts、1 本 {PART_LIMIT} 字まで）を書いた`
)
