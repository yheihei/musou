--!strict
-- テストプレイのサーバーとクライアントで打つ本（クリップの一時 ID を窓口の SetMotion で骨の体の項目に入れる）を書く（2026-11-01）。
-- jin_bundle.luau（刃の手裏剣セットと火遁）と glb_clips.luau（刀セットとほかの奥義）が使う。本の形と打ち方は jin_bundle.luau の頭のコメント

local fs = require("@lune/fs")

local FbxData = require("./fbx_data")
local Motions = require("../../../src/shared/Motions") :: any

local ClipBundle = {}

local SOURCE = "kensho/meshy-rig/tools/testplay_jin.luau"
-- クリップを間引くコマ/秒（送る文字数を減らすため）
local FPS = 10

-- クリップの文字列はタブで区切るので、貼るときにタブが崩れないよう、\t と \n の1行の文字列にする
local function quoted(text: string): string
	assert(not string.find(text, '["\\]'), '文字列に " か \\ がある')
	return '"' .. string.gsub(string.gsub(text, "\t", "\\t"), "\n", "\\n") .. '"'
end

export type Options = {
	-- FbxData.clipText が読む入れ物（ServerStorage.RBX_ANIMSAVES にクリップがある）
	game: any,
	-- Hips の骨の休息の向き
	hipsRest: any,
	-- 差し替える項目（Motions.meshySlots の行）
	slots: { any },
	outDir: string,
	-- 書くファイルの名前の頭（jin なら jin_server.luau）
	prefix: string,
	-- 本の頭のコメントに書く、本を作った道具
	madeBy: string,
	-- 骨の体の型紙を確かめて知らせる Luau の行
	karadaCheck: string,
}

function ClipBundle.write(options: Options)
	assert(fs.isFile(SOURCE), `{SOURCE} が無い（リポジトリの直下で打つ）`)
	local game, hipsRest, outDir, prefix = options.game, options.hipsRest, options.outDir, options.prefix

	-- testplay_jin.luau を関数で包んで、返す表を T に入れる
	local steps = "local T = (function()\n" .. fs.readFile(SOURCE) .. "\nend)()\n"

	-- 項目ごとの差し替え（label は窓口の SetMotion の項目の名前）と、クリップごとに書き出す区間（そのクリップを使う項目の区間を
	-- 合わせた範囲）。腰の抜き方が xz 以外の項目は、クリップの名前の後ろに抜き方を付けて別に登録する（id508@all）
	local tests, ranges, clipOrder = {}, {}, {}
	local function addSlot(slot: any)
		local source = slot.source
		assert(
			source.strip == "xz" or source.strip == "all",
			`{Motions.meshySlotLabel(slot)} の抜き方 {source.strip}`
		)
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
	for _, slot in options.slots do
		addSlot(slot)
	end

	-- 腰の移動は、公開する写しと同じ MeshyRig.stripRoot の抜き方で、ここで抜いておく（テストプレイの中では抜かない）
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

	-- クリップを登録して差し替える（_G.ClipData を入れた後に打つ）。骨の体はゲームが型紙（ServerStorage.Karada）から出すので、
	-- StarterCharacter は置かない（置くと、ほかのキャラクターを選んだ人も同じ体になる）
	local run = table.concat({
		"_G.JinTests = {",
		table.concat(testLines, "\n"),
		"}",
		steps,
		"T.shareClips()",
		options.karadaCheck,
		"for _, line in T.setTests(T.registerClips(_G.ClipData), _G.JinTests) do",
		"\tprint(line)",
		"end",
		'print("Shutsugeki で出撃する")',
		"",
	}, "\n")

	local server = table.concat({
		`-- {options.madeBy}。musou のテストプレイのサーバーで1回打つ`,
		"_G.ClipData = {",
		table.concat(clipLines, "\n"),
		"}",
		run,
	}, "\n")

	-- 1回に送る量を抑えた分け方（execute_luau は 1 回 30KB 前後で送れた）。クリップの文字列を行の区切りで切った欠片を
	-- _G.ClipPieces に置く本を並べ、最後の本で欠片をつないで _G.ClipData にし、差し替える。欠片には長さと照合値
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
		`-- {options.madeBy}。musou のテストプレイのクライアントで1回打つ（出撃の前でも後でもよい）`,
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
	fs.writeFile(`{outDir}/{prefix}_server.luau`, server)
	fs.writeFile(`{outDir}/{prefix}_client.luau`, client)
	local partDir = `{outDir}/{prefix}_server_parts`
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
			then `-- {options.madeBy}。musou のテストプレイのサーバーで打つ（{index}/{#parts}。{#parts} の前ならどの順でもよい）`
			else `-- {options.madeBy}。musou のテストプレイのサーバーで、ほかの本をすべて打った後に打つ（{index}/{#parts}）`
		fs.writeFile(string.format("%s/%02d.luau", partDir, index), header .. "\n" .. part .. "\n")
	end
	print(
		`{outDir}/{prefix}_server.luau（{#server} 字。項目 {#tests}・クリップ {#clipOrder} 本）と {prefix}_client.luau（{#client} 字）、`
			.. `分けた {#parts} 本（{prefix}_server_parts、1 本 {PART_LIMIT} 字まで）を書いた`
	)
end

return ClipBundle
