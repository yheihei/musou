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
--   約 380KB になるため）。サーバーで打つ。欠片の長さと照合値を受け取った側で確かめ、崩れた本だけ打ち直せる。最後の本は
--   ほかをすべて打った後に打ち、欠片をつないで刃を組んで差し替える
-- - <出力>/jin_client.luau: クライアントで1回打つ（出撃の前でも後でもよい）。同じクリップをクライアントでも登録する
--   （一時 ID は登録した側でしか読めない）。流すのはゲームの MotionController（#139 の PM判断 2026-10-29 17:45）
-- - 項目は、刃（Characters.luau の Jin）の武器種（手裏剣セット）の行動と奥義（火遁）の MeshySources（Motions.luau）の
--   クリップと区間のとおり（1〜6段・C1〜C6・ジャンプ攻撃・ガード・ガードの被弾・緊急回避・のけぞり・ダウン・起き上がり・火遁）。
--   クリップ編集に取り込んだクリップ（元クリップ）を、縮尺は掛けずに、腰の移動だけ項目の strip のとおり MeshyRig.stripRoot と
--   同じ抜き方（Hips の骨の休息の向きで見て 0 にそろえる）で抜いて流す。骨の体へ公開する写しと同じ形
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
		ranges[key] = { name = clip, from = source.from, to = source.to, strip = source.strip }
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
-- 腰の移動は、公開する写しと同じ MeshyRig.stripRoot の抜き方で、ここで抜いておく（テストプレイの中では抜かない）
local hipsRest = FbxData.hipsRest(game, "Jin")
local clipTexts, clipLines = {}, {}
for _, key in clipOrder do
	local range = ranges[key]
	clipTexts[key] = FbxData.clipText(game, range.name, FPS, range.from, range.to, range.strip, hipsRest)
	table.insert(clipLines, `\t["{key}"] = {quoted(clipTexts[key])},`)
end
local testLines = {}
for _, t in tests do
	table.insert(testLines, `\t\{ label = "{t.label}", clip = "{t.clip}", from = {t.from}, to = {t.to} },`)
end

-- 刃を組んで出撃の準備をし、クリップを登録して差し替える（_G.ClipData を入れた後に打つ）。ゲームに刃の骨の体の型紙
-- （ServerStorage.Karada.Jin。assets/karada）があれば、刃を選んだ人はゲームが骨の体で出すので、StarterCharacter は置かない
-- （置くと、ほかのキャラクターを選んだ人も刃の体になる）
local run = table.concat({
	`_G.JinModelData = {long(model)}`,
	"_G.JinTests = {",
	table.concat(testLines, "\n"),
	"}",
	steps,
	"T.shareClips()",
	'local karada = game:GetService("ServerStorage"):FindFirstChild("Karada")',
	'if karada and karada:FindFirstChild("Jin") then',
	'\tprint("刃の体は、ゲームが骨の体の型紙（ServerStorage.Karada.Jin）から出す（StarterCharacter は置かない）")',
	"else",
	"\tlocal jin = T.buildJin()",
	"\tlocal _, count = T.makeStarter(jin)",
	"\tjin:Destroy()",
	`\tprint(\`StarterCharacter を刃にした（関節 \{count}/22・骨 {boneCount}）\`)`,
	"end",
	"for _, line in T.setTests(T.registerClips(_G.ClipData), _G.JinTests) do",
	"\tprint(line)",
	"end",
	'print("Shutsugeki で出撃する")',
	"",
}, "\n")

local server = table.concat({
	"-- jin_bundle.luau が作った（#139）。musou のテストプレイのサーバーで1回打つ",
	"_G.ClipData = {",
	table.concat(clipLines, "\n"),
	"}",
	run,
}, "\n")

-- 1回に送る量を抑えた分け方（execute_luau は 1 回 30KB 前後で送れた）。クリップの文字列を行の区切りで切った欠片を
-- _G.ClipPieces に置く本を並べ、最後の本で欠片をつないで _G.ClipData にし、刃を組んで差し替える。欠片には長さと照合値
-- （Adler-32）を添え、受け取った側で確かめる。崩れた本はその本だけ打ち直せる（最後の本の前なら、どの順に打ってもよい）
local PART_LIMIT = 30000
local PUT = table.concat({
	"_G.ClipPieces = _G.ClipPieces or {}",
	"local got = {}",
	"local function put(key, index, count, text, size, check)",
	"\tlocal a, b = 1, 0",
	"\tfor i = 1, #text do",
	"\t\ta = (a + string.byte(text, i)) % 65521",
	"\t\tb = (b + a) % 65521",
	"\tend",
	"\tassert(#text == size and b * 65536 + a == check, `{key} の欠片 {index}/{count} が崩れた（{#text} 字）。この本を打ち直す`)",
	"\tlocal pieces = _G.ClipPieces[key] or {}",
	"\tpieces[index] = text",
	"\t_G.ClipPieces[key] = pieces",
	"\ttable.insert(got, `{key} {index}/{count}`)",
	"end",
}, "\n")

local function adler(text: string): number
	local a, b = 1, 0
	for i = 1, #text do
		a = (a + string.byte(text, i)) % 65521
		b = (b + a) % 65521
	end
	return b * 65536 + a
end

-- 欠片に切って本に割り当てる。今の本の残りに収まる所で切る（1行は引用で約 4 字、put の頭で約 120 字増える）
local pieces, pieceCounts = {}, {}
local partCount, size = 1, #PUT
for _, key in clipOrder do
	local lines = string.split(clipTexts[key], "\n")
	local buffer, bufferSize, index = {}, 0, 0
	local function flush(last: boolean)
		index += 1
		local text = table.concat(buffer, "\n") .. if last then "" else "\n"
		table.insert(pieces, { key = key, index = index, text = text, part = partCount })
		size += bufferSize + 120
		buffer, bufferSize = {}, 0
	end
	for i, line in lines do
		if size + bufferSize + #line + 4 + 120 > PART_LIMIT then
			if #buffer > 0 then
				flush(false)
			end
			partCount += 1
			size = #PUT
		end
		table.insert(buffer, line)
		bufferSize += #line + 4
		if i == #lines then
			flush(true)
		end
	end
	pieceCounts[key] = index
end

local parts = {}
for part = 1, partCount do
	local lines = { PUT }
	for _, piece in pieces do
		if piece.part == part then
			local count, text, check = pieceCounts[piece.key], quoted(piece.text), adler(piece.text)
			table.insert(lines, `put("{piece.key}", {piece.index}, {count}, {text}, {#piece.text}, {check})`)
		end
	end
	table.insert(
		lines,
		`print(\`{part}/{partCount + 1} 本目: \{table.concat(got, "・")} を受け取った（長さと照合値が一致）\`)`
	)
	table.insert(parts, table.concat(lines, "\n"))
end
local countLines = {}
for _, key in clipOrder do
	table.insert(countLines, `\t["{key}"] = {pieceCounts[key]},`)
end
table.insert(
	parts,
	table.concat({
		"local PIECES = {",
		table.concat(countLines, "\n"),
		"}",
		"_G.ClipData = {}",
		"local missing = {}",
		"for key, count in PIECES do",
		"\tlocal got = _G.ClipPieces and _G.ClipPieces[key] or {}",
		"\tfor index = 1, count do",
		"\t\tif not got[index] then",
		"\t\t\ttable.insert(missing, `{key} {index}/{count}`)",
		"\t\tend",
		"\tend",
		"\tif #missing == 0 then",
		'\t\t_G.ClipData[key] = table.concat(got, "", 1, count)',
		"\tend",
		"end",
		'assert(#missing == 0, `まだ受け取っていない欠片がある: {table.concat(missing, "・")}（その欠片の本を打つ）`)',
		run,
	}, "\n")
)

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
	local header = if index < #parts
		then `-- jin_bundle.luau が作った（#139）。musou のテストプレイのサーバーで打つ（{index}/{#parts}。{#parts} の前ならどの順でもよい）`
		else `-- jin_bundle.luau が作った（#139）。musou のテストプレイのサーバーで、ほかの本をすべて打った後に打つ（{index}/{#parts}）`
	fs.writeFile(string.format("%s/%02d.luau", partDir, index), header .. "\n" .. part .. "\n")
end
print(
	`{outDir}/jin_server.luau（{#server} 字。項目 {#tests}・クリップ {#clipOrder} 本）と jin_client.luau（{#client} 字）、`
		.. `分けた {#parts} 本（jin_server_parts、1 本 {PART_LIMIT} 字まで）を書いた`
)
