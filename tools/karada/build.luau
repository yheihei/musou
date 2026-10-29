--!strict
-- 骨の体の型紙を書き出す（#139）。リポジトリの直下で、クリップ編集に取り込んだモデルを保存した rbxl の写しを渡す（読むだけ）。
--
--   lune run tools/karada/build <rbxl> [モデルの名前（既定 Jin）] [キャラクター ID（既定はモデルの名前）]
--
-- assets/karada/<キャラクター ID>.rbxmx に書く（Rojo で ServerStorage.Karada に置かれる）。組み方は katagami.luau。
-- 刃は kensho/meshy-rig の写し ~/musou-work/meshy-rig/meshy-rig-torikomi.rbxl の Workspace.Jin から組んだ

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local Katagami = require("./katagami")

local placePath, modelName, characterId = process.args[1], process.args[2] or "Jin", process.args[3]
assert(placePath, "引数は <rbxl> [モデルの名前] [キャラクター ID]")
characterId = characterId or modelName
assert(fs.isDir("assets"), "リポジトリの直下で打つ")

local model, summary = Katagami.build(roblox.deserializePlace(fs.readFile(placePath)), modelName, characterId)
assert(#summary.missing == 0, `R15 の関節に対応する骨が無い: {table.concat(summary.missing, "・")}`)
if not fs.isDir("assets/karada") then
	fs.writeDir("assets/karada")
end
local out = `assets/karada/{characterId}.rbxmx`
fs.writeFile(out, Katagami.serialize(model))
print(
	string.format(
		"%s を書いた（骨 %d 本・関節 22/22、縮める前の大きさ %.2f×%.2f×%.2f、取り込み縮尺 %.6f、メッシュ %s、テクスチャ %s）",
		out,
		summary.bones,
		summary.size.X,
		summary.size.Y,
		summary.size.Z,
		summary.scale,
		summary.mesh,
		summary.texture
	)
)
