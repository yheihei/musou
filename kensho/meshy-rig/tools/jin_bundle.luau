--!strict
-- #139 の刃1体の試作のクリップを、musou のテストプレイで一時 ID にして流す2本（サーバーとクライアント）を作る（2026-10-29）。
-- 検証用プレースの写し（rbxl）から試作で流すクリップの区間を読み、testplay_jin.luau の手順と一緒に書く。
-- 別の Studio で検証用プレースを開いたり、Workspace へ貼ったりせずに試せる。新しいアップロードはしない。
-- 刃の体は、ゲームが骨の体の型紙（ServerStorage.Karada.Jin。assets/karada）から出す（KaradaService）。
-- 刃の通常の導入と受け入れの手順ではない（docs/adr/0007。#139 の PM判断 2026-10-30）。テストプレイの中だけで打つ任意の試験の
-- 資料で、差し替えは既存の窓口 SetMotion だけを使う。体を組む処理や、MotionController と別の流し方はこの道具に戻さない
--
-- 使い方（リポジトリの直下で。元のプレースではなく写しを渡す。rbxl は読むだけ）:
--   lune run kensho/meshy-rig/tools/jin_bundle <rbxl> <出力のフォルダ>
--
-- - <出力>/jin_server.luau: テストプレイのサーバー（コマンドバーのサーバー表示か execute_luau の Server）で1回打つ。
--   クリップの文字列を ReplicatedStorage に置き、クリップを登録した一時 ID を窓口の SetMotion で骨の体の項目（_G.JinTests）に
--   入れる。打った後に Shutsugeki で出撃する
-- - <出力>/jin_server_parts/01.luau〜: jin_server.luau と同じことを、1 本 30KB までに分けたもの（クリップが 20 本で全体が
--   約 380KB になるため）。サーバーで打つ。欠片の長さと照合値を受け取った側で確かめ、崩れた本だけ打ち直せる。最後の本は
--   ほかをすべて打った後に打ち、欠片をつないで差し替える
-- - <出力>/jin_client.luau: クライアントで1回打つ（出撃の前でも後でもよい）。同じクリップをクライアントでも登録する
--   （一時 ID は登録した側でしか読めない）。流すのはゲームの MotionController（#139 の PM判断 2026-10-29 17:45）
-- - 項目は、刃（Characters.luau の Jin）の武器種（手裏剣セット）の行動と奥義（火遁）の MeshySources（Motions.luau）の
--   クリップと区間のとおり（1〜6段・C1〜C6・ジャンプ攻撃・ガード・ガードの被弾・緊急回避・のけぞり・ダウン・起き上がり・火遁）。
--   クリップ編集に取り込んだクリップ（元クリップ）を、縮尺は掛けずに、腰の移動だけ項目の strip のとおり MeshyRig.stripRoot と
--   同じ抜き方（Hips の骨の休息の向きで見て 0 にそろえる）で抜いて流す。骨の体へ公開する写しと同じ形
-- - 20 項目の骨の体の ID（Motions.luau の BoneBukishu.Shuriken・BoneOugi.Katon）は、同じ抜き方の写しを 2026-10-30 に
--   公開した ID。窓口の差し替えは ID より先に流れるので、打つと公開した ID の代わりにここの一時のクリップが流れる
--   （公開した ID に戻すときは SetMotion off）。一時のクリップはテストプレイの間だけ
-- - テストプレイを止めれば窓口の差し替えも登録した一時のクリップも消える（Edit とプレースは変えない）

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local Characters = require("../../../src/shared/Characters") :: any
local ClipBundle = require("./clip_bundle")
local FbxData = require("./fbx_data")
local Motions = require("../../../src/shared/Motions") :: any

local CHARACTER = "Jin"

local placePath, outDir = process.args[1], process.args[2]
assert(placePath and outDir, "引数は <rbxl> <出力のフォルダ>")
local game = roblox.deserializePlace(fs.readFile(placePath))

-- 刃の手裏剣セットの行動と火遁の項目
local character = Characters.get(CHARACTER)
assert(character, `Characters.luau に {CHARACTER} が無い`)
local slots = Motions.meshySlots(character.bukishu)
for _, slot in Motions.meshySlots("Ougi") do
	if slot.item == character.ougi then
		table.insert(slots, slot)
	end
end

-- 刃の体はゲームが骨の体の型紙（ServerStorage.Karada.Jin）から刃を選んだ人だけに出す。型紙が無いプレース（main を同期していない）では、
-- 差し替えた骨の体の項目を流す体が出ないので、そう知らせる
ClipBundle.write({
	game = game,
	hipsRest = FbxData.hipsRest(game, "Jin"),
	slots = slots,
	outDir = outDir,
	prefix = "jin",
	madeBy = "jin_bundle.luau が作った（#139）",
	karadaCheck = table.concat({
		'local karada = game:GetService("ServerStorage"):FindFirstChild("Karada")',
		'if not (karada and karada:FindFirstChild("Jin")) then',
		'\twarn("ServerStorage.Karada.Jin（骨の体の型紙）が無い。main を同期したプレースで打つ（刃が骨の体で出ず、差し替えは流れない）")',
		"end",
	}, "\n"),
})
