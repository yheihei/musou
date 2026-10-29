--!strict
-- #16・#139 の検証用プレース（rbxl）の写しから、取り込んだ実FBX の刃（Workspace.Jin）とクリップ編集のクリップを、
-- musou のテストプレイの中で組み直すための文字列にする（2026-10-29）。組み直しは testplay_jin.luau。
-- 刃の試作のクリップを一時 ID で流すだけなら、jin_bundle.luau が貼る2本をまとめて作る（刃の体はゲームが型紙から出す）。
--
-- 使い方（リポジトリの直下で。元のプレースではなく写しを渡す。rbxl は読むだけ）:
--   lune run kensho/meshy-rig/tools/fbx_testplay <rbxl> model <出力>
--   lune run kensho/meshy-rig/tools/fbx_testplay <rbxl> <idNNN> <出力> [コマ/秒] [区間の頭] [区間の終わり]
--
-- 文字列の形は fbx_data.luau。コマ/秒は既定 10、区間は既定で全部

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local FbxData = require("./fbx_data")

local placePath, what, outPath = process.args[1], process.args[2], process.args[3]
assert(
	placePath and what and outPath,
	"引数は <rbxl> <model|idNNN> <出力> [コマ/秒] [区間の頭] [区間の終わり]"
)
local game = roblox.deserializePlace(fs.readFile(placePath))

local text = if what == "model"
	then FbxData.modelText(game)
	else FbxData.clipText(
		game,
		what,
		tonumber(process.args[4]) or 10,
		tonumber(process.args[5]) or 0,
		tonumber(process.args[6]) or math.huge
	)
fs.writeFile(outPath, text)
print(`{#string.split(text, "\n")} 行・{#text} 字を {outPath} に書いた`)
