--!strict
-- 獣の体の型紙（#383 #384。狐火 KitsuneBi・管狐 Kudagitsune）を書き出す。リポジトリの直下で、取り込んだモデルの書き出し（JSON）の
-- フォルダを渡す（読むだけ）。
--
--   lune run tools/kemono/build [書き出しのフォルダ（既定 ~/musou-work/props/kitsune/meshy）]
--
-- assets/karada/<ID>.rbxmx に書く（Rojo で ServerStorage.Karada に置かれる）。組み方は katagami.luau。
-- 大きさ: 狐火は高さ 3（下忍の兵の群れで、人の下忍の腰より上に背が来る）。管狐は狐火の前後の長さの 1.2 倍（細長い体で、高さは低い。本人 2026-12-07）

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local Katagami = require("./katagami")

local KITSUNEBI_TAKASA = 3
-- 管狐の前後の長さの、狐火に対する倍率（本人 2026-12-07「管狐、あと1.2倍ぐらいにしてもいいかも。存在感が薄い」）
local KUDAGITSUNE_BAIRITSU = 1.2

local dir = process.args[1] or `{process.env.HOME}/musou-work/props/kitsune/meshy`
assert(fs.isDir("assets/karada"), "リポジトリの直下で打つ")

local function yomu(name: string): Katagami.Dump
	return serde.decode("json", fs.readFile(`{dir}/{name}`))
end

local function kaku(id: string, dump: Katagami.Dump, scale: number)
	local model, kazu = Katagami.build(dump, id, scale)
	local out = `assets/karada/{id}.rbxmx`
	fs.writeFile(out, Katagami.serialize(model))
	local size = Katagami.buhinOf(dump).size
	print(
		string.format(
			"%s を書いた（骨 %d 本、縮める前 %.3f×%.3f×%.3f、取り込み縮尺 %.6f で %.2f×%.2f×%.2f）",
			out,
			kazu,
			size[1],
			size[2],
			size[3],
			scale,
			size[1] * scale,
			size[2] * scale,
			size[3] * scale
		)
	)
end

local kitsunebi = yomu("kitsunebi_asset.json")
local kitsunebiScale = Katagami.scaleOfTakasa(kitsunebi, KITSUNEBI_TAKASA)
kaku("KitsuneBi", kitsunebi, kitsunebiScale)

local kudagitsune = yomu("kudagitsune_asset.json")
local nagasa = Katagami.buhinOf(kitsunebi).size[3] * kitsunebiScale * KUDAGITSUNE_BAIRITSU
kaku("Kudagitsune", kudagitsune, Katagami.scaleOfNagasa(kudagitsune, nagasa))
