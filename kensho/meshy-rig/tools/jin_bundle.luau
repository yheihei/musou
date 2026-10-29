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
--   StarterPlayer.StarterCharacter にし、クリップの文字列を ReplicatedStorage に置く。打った後に Shutsugeki で出撃する
-- - <出力>/jin_client.luau: 出撃の前か後にクライアントで1回打つ。刃の体（char1 がある体）にだけ、試作の一時のクリップを付ける
-- - 一時のクリップは試作の代用で、通常の出撃のモーションではない。攻撃は id004（刀セットの唐竹割り）の 0.3〜1.7 秒、被弾は
--   id182 の 0.5〜1.0 秒（のけぞり 0.5〜0.9・吹き飛び 0.5〜1.0・ダウン 0.95〜1.0）。ゲームの武器種の行動の ID は 0 のまま
-- - テストプレイを止めれば刃も StarterCharacter も消える（Edit とプレースは変えない）

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local FbxData = require("./fbx_data")

local SOURCE = "kensho/meshy-rig/tools/testplay_jin.luau"

-- 試作で流す区間（testplay_jin.luau の hookClient の segments が使う範囲）
local CLIPS = {
	{ name = "id004", from = 0.3, to = 1.7 },
	{ name = "id182", from = 0.5, to = 1.0 },
}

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

local model = FbxData.modelText(game)
local boneCount = #string.split(model, "\n") - 1
local clipLines = {}
for _, clip in CLIPS do
	local text = FbxData.clipText(game, clip.name, 10, clip.from, clip.to)
	table.insert(clipLines, `\t{clip.name} = {quoted(text)},`)
end

local server = table.concat({
	"-- jin_bundle.luau が作った（#139）。musou のテストプレイのサーバーで1回打つ",
	`_G.JinModelData = {long(model)}`,
	"_G.ClipData = {",
	table.concat(clipLines, "\n"),
	"}",
	steps,
	"local jin = T.buildJin()",
	"T.shareClips()",
	"local _, count = T.makeStarter(jin)",
	"jin:Destroy()",
	`print(\`StarterCharacter を刃にした（関節 \{count}/22・骨 {boneCount}）。Shutsugeki で出撃する\`)`,
	"",
}, "\n")

local client = table.concat({
	"-- jin_bundle.luau が作った（#139）。musou のテストプレイのクライアントで1回打つ（出撃の前でも後でもよい）",
	steps,
	'local player = game:GetService("Players").LocalPlayer',
	"_G.KenshoJinHook = _G.KenshoJinHook or {}",
	"for _, connection in _G.KenshoJinHook do",
	"\tconnection:Disconnect()",
	"end",
	"table.clear(_G.KenshoJinHook)",
	"local function hook(character)",
	'\tif not character:FindFirstChild("char1") then',
	"\t\treturn",
	"\tend",
	'\tcharacter:WaitForChild("Humanoid"):WaitForChild("Animator")',
	"\ttable.insert(_G.KenshoJinHook, T.hookClient(character))",
	'\tprint("刃の体に一時のクリップを付けた（攻撃 id004 0.3〜1.7 秒・被弾 id182。武器種の行動の ID は 0 のまま）")',
	"end",
	"if player.Character then",
	"\thook(player.Character)",
	"end",
	"table.insert(_G.KenshoJinHook, player.CharacterAdded:Connect(hook))",
	'print("刃の体が出たら一時のクリップを付ける")',
	"",
}, "\n")

if not fs.isDir(outDir) then
	fs.writeDir(outDir)
end
fs.writeFile(`{outDir}/jin_server.luau`, server)
fs.writeFile(`{outDir}/jin_client.luau`, client)
print(`{outDir}/jin_server.luau（{#server} 字）と jin_client.luau（{#client} 字）を書いた`)
