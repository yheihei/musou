--!strict
-- 情報に添える音（知らせの札の歓声・太鼓、秘計の発動の音、目標の音）は、情報が画面に出た時に、共通の口
-- HokokuOtoKanri.hyoji から鳴らす（#381。本人 2026-12-06「情報表示時に音がなるように共通のインターフェース作って」。
-- 規約は AGENTS.md の「知らせの音」と docs/design.md の「知らせの音」）。src の下に、共通の口を通さずに知らせの音を
-- 鳴らす書き方が入っていないかを、文字で見張る。新しい知らせの音は HokokuOto の Oto と hyojiOf に足し、ここを緩めない
local fs = require("@lune/fs")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local ROOTS = { "src/client", "src/server" }
-- 共通の口そのもの
local KUCHI = "src/client/HokokuOtoKanri.luau"
-- 撃破数の節目の墨帯の歓声（墨帯を出す時に鳴らす。知らせの札ではない）
local FUSHIME = "src/client/GekihaHyoji.luau"

local function collect(dir: string, found: { string })
	for _, name in fs.readDir(dir) do
		local path = `{dir}/{name}`
		if fs.isDir(path) then
			collect(path, found)
		elseif string.match(name, "%.luau$") then
			table.insert(found, path)
		end
	end
end

-- コメントの行を除いたソース（説明の文に書いた名前は数えない）
local function codeOf(path: string): string
	local lines: { string } = {}
	for line in string.gmatch(fs.readFile(path), "[^\n]*") do
		if not string.match(line, "^%s*%-%-") then
			table.insert(lines, line)
		end
	end
	return table.concat(lines, "\n")
end

local function files(): { string }
	local paths: { string } = {}
	for _, root in ROOTS do
		collect(root, paths)
	end
	table.sort(paths)
	return paths
end

-- 知らせの音を直に鳴らす書き方と、使ってよいファイル
local KINSHI: { { kotoba: string, yoi: { [string]: boolean } } } = {
	-- 歓声は共通の口と、節目の墨帯だけが頼む
	{
		kotoba = "KankiKanri.narasu(",
		yoi = { [KUCHI] = true, [FUSHIME] = true, ["src/client/KankiKanri.luau"] = true },
	},
	-- 良報の法螺貝・悪報の太鼓・秘計の発動の音・目標の音を画面の音で直に鳴らさない
	{ kotoba = 'playUi("Seiatsu"', yoi = {} },
	{ kotoba = 'playUi("Kanraku"', yoi = {} },
	{ kotoba = 'playUi("HikeiHatsudo"', yoi = {} },
	{ kotoba = "playUi(Mokuhyo.OTO", yoi = {} },
	{ kotoba = "playUi(HokokuOto.", yoi = {} },
	-- 音の判断は共通の口だけが呼ぶ（呼ぶ側は Oto を渡すだけ）
	{ kotoba = "HokokuOto.hyojiOf(", yoi = { [KUCHI] = true } },
	{ kotoba = "HokokuOto.handan(", yoi = { [KUCHI] = true } },
	{ kotoba = "HokokuOto.gekiha(", yoi = {} },
	{ kotoba = "HokokuOto.seiatsu(", yoi = {} },
	{ kotoba = "HokokuOto.kiki(", yoi = {} },
	{ kotoba = "HokokuOto.hikeiHatsudo(", yoi = {} },
}

test("知らせの音を、共通の口 HokokuOtoKanri.hyoji を通さずに鳴らさない（#381）", function()
	local paths = files()
	-- 1 つも見つからないなら、場所が変わっている（何も確かめずに通さない）
	expect(#paths > 0).toBe(true)
	local ng: { string } = {}
	for _, path in paths do
		local code = codeOf(path)
		for _, each in KINSHI do
			if not each.yoi[path] and string.find(code, each.kotoba, 1, true) then
				table.insert(ng, `{path}: {each.kotoba}`)
			end
		end
	end
	if #ng > 0 then
		error(
			`知らせの音は、情報を画面に出した時に HokokuOtoKanri.hyoji(HokokuOto.Oto) で鳴らす（AGENTS.md の「知らせの音」）\n{table.concat(
				ng,
				"\n"
			)}`
		)
	end
end)

test("HokokuOtoKanri の口は hyoji と start だけ（種類ごとの入口を足さない。#381）", function()
	local ng: { string } = {}
	for _, path in files() do
		for name in string.gmatch(codeOf(path), "HokokuOtoKanri%.([%a_]+)") do
			if name ~= "hyoji" and name ~= "start" then
				table.insert(ng, `{path}: HokokuOtoKanri.{name}`)
			end
		end
	end
	if #ng > 0 then
		error(`HokokuOtoKanri の口は hyoji と start だけ\n{table.concat(ng, "\n")}`)
	end
	-- 共通の口は、何を鳴らすかを HokokuOto.hyojiOf に任せる
	local kuchi = codeOf(KUCHI)
	expect(string.find(kuchi, "HokokuOto.hyojiOf(", 1, true) ~= nil).toBe(true)
end)

test(
	"知らせの札の受け口（Remote の OnClientEvent）では、軍団・士気・制圧の札の音を鳴らさない（#381）",
	function()
		-- 受け口で鳴らしてよいのは、本人の秘計の発動（使った時に枚と墨帯が出る）と、札の出ない敵将の撃破の合図だけ。ほかの札の音は
		-- 札に持たせ、札が見えたコマで鳴らす（HikeiNoticeController の showPanel の oto）。もう 1 か所は、退避の札を退避の台詞・
		-- 新しい目標へゆずった時（ゆずった先が画面に出ている。#382。taihiYuzuriKaku）
		local controller = codeOf("src/client/Controllers/HikeiNoticeController.luau")
		local _, kazu = string.gsub(controller, "HokokuOtoKanri%.hyoji%(", "")
		expect(kazu).toBe(3)
		local kuchi = codeOf(KUCHI)
		local _, aizu = string.gsub(kuchi, 'HokokuOtoKanri%.hyoji%(HokokuOto%.otoOf%("Gekiha"%)%)', "")
		expect(aizu).toBe(1)
		if not string.find(kuchi, "if GundanNotice.gekihaFudaOf(fuda) then", 1, true) then
			error(
				"HokokuOtoKanri.luau が、札を送った撃破の合図で鳴らさない決まり（gekihaFudaOf）を見ていない"
			)
		end
	end
)
