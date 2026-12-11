--!strict
-- #317 の測定の道具（3）。テストプレイのサーバー（execute_luau の Server）で流す。ゲームには入らない（Rojo の同期の外）。
-- 人物ごとの描き手の型を持つ人物（HITO。甲賀の敵将 5 人と、通常の型に見た目を足した首領の岩爺 #429・東曲輪の咲耶 #430・
-- 狐白でない者 #431・伊賀4 の孫市 #469・弁天 #488・凪紗 #470・イチヤ #486。同じ型の表を引く人物は 1 人だけ）の型を 1 つずつ UseKata で出し、クライアントの型ごとの
-- 重さの記録（KataEnshutsuController の workspace.KataOmosa）を回ごとに client_hajime.luau に写させる。返り値は ASCII だけ。
--
-- 流す順（Studio の決まりは AGENTS.md の Studio の節。Edit を確かめてから start_stop_play で始めた、自分の回のテストプレイ
-- 1 つ・1 人で。Rojo で同期したプレース）
-- 1. Client: tools/omosa/client_hajime.luau（出撃より前に。置物の組む分を全部取るため）→ "ok sedai=…"
-- 2. Server: tools/omosa/server_junbi.luau（MODE = "kata"。約 15 秒）→ 窓口ごとの ok と、個体の出ている将
-- 3. Client: tools/omosa/client_yomu.luau（MODE = "okimono"）→ 置物の描き手の行（出撃の時に組んだ ms と、動かす ms）。
--    攻城兵器 3 つを組む重さは 5 段では出ないので、別のテストプレイで 1 → server_junbi.luau（MODE = "heiki"）→ この 3 で測る
-- 4. Server: このファイル（HITO・KAI を選ぶ）→ "started N"。すぐ返り、裏で回す（1 回 6〜12 秒。5 人 × 3 型 × 3 回で約 8 分。岩爺の 2 型 × 3 回で約 1 分増える）
-- 5. Server か Client で return workspace:GetAttribute("OmosaJotai") が "owari N" になるまで待つ（途中は "run i/N 人物 型"）
-- 6. Client: tools/omosa/client_yomu.luau（MODE = "matome" は型ごとの表、"zenbu" は回ごとの行も）
--
-- 回のしかた
-- - 狐白でない者（KariKohakuJo。#431）は 4 段に出てから去るまでの間だけ戦場にいる（Dankai.luau の kyoteki）。いない時は
--   nokotai になるので、4 段で止めた場面（SusumeDankai を 3 回）で HITO をこの 1 人にして測る
-- - 孫市（KariMagoichi。#469）は伊賀4 の首領で、伊賀3 には出ない（nokotai になる）。server_junbi.luau は伊賀3 用なので、
--   別のテストプレイで窓口の Shutsugeki <名前> Iga4 で出撃し、孫市が戦場にいる場面で HITO をこの 1 人にして測る
-- - 弁天（KariBenten。#488）も伊賀4 の副将（中の柵。#501）。孫市と同じく伊賀4 へ出撃し、HITO をこの 1 人にして測る
-- - 凪紗（KariNagisa。#470）も伊賀4 の東の麓の将で、孫市と同じく伊賀4 へ出撃して HITO をこの 1 人にして測る
-- - イチヤ（KariIchiya。#486）も伊賀4 の中の柵の将なので、同じく伊賀4 で HITO をこの 1 人にして測る
-- - 久遠（KariKuon。#471）は伊賀4 の尾根の砦、瀬織（KariSeori。#471）は西の火薬蔵の将で、孫市と同じく伊賀4 へ出撃して HITO をこの 1 人にして測る
-- - 出す型は人物の型（Kata.listOf）のうち、見た目のある型で、ほかの型の続きでない型（Omosa.dasuJunOf。通常 1 段目・チャージ・
--   乱舞の 3 つ）。通常 1 段目は 2・3 段目へ続いて出るので、1 回の記録に 3 つの型が入る
-- - 人物が替わる時に WarpToJonin で将のそばへ移り、個体が出るのを待つ（最大 5 秒）。回ごとに、将の南 9 に北向きで立ち直し、
--   体力を戻す。workspace の OmosaJun に「番号:人物:型:回:hajime」を書いて 1 秒待ち（クライアントが記録を消す）、UseKata で
--   出す。個体の KusariAt が 1 秒続けて無くなるまで待ち（続きの型を含む。最大 25 秒）、残る見た目の片付けを 2.5 秒待ってから
--   「…:owari:結果」を書いて 1 秒待つ（クライアントが写す）。結果は ok・nokotai（個体が出ない）・nodeta（型が始まらない）

-- 東曲輪の咲耶（KariSakuyaJo。#430 の通常 3 段の見た目）は、伊賀2・4 の咲耶と同じ型の表なので、伊賀3 の 1 人で測る
local HITO = {
	"KariOto",
	"KariOen",
	"KariKogaBan2",
	"KariUka",
	"KariKogaBan4",
	"KariGanziJo",
	"KariSakuyaJo",
	"KariKohakuJo",
	"KariMagoichi",
	"KariBenten",
	"KariNagisa",
	"KariIchiya",
	"KariKuon",
	"KariSeori",
}
local KAI = 3

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DebugCommand = game:GetService("ServerStorage"):WaitForChild("DebugCommand") :: BindableFunction
local Kata = require(ReplicatedStorage.Shared.Kata) :: any
local Kusari = require(ReplicatedStorage.Shared.Kusari) :: any
local Omosa = require(ReplicatedStorage.Shared.Omosa) :: any

local player = game:GetService("Players"):GetPlayers()[1]
if not player then
	return "err no player"
end

-- 窓口を呼ぶ。Invoke が拒否された時は Attribute の Request に書き、Response に同じ id が返るまで待つ（最大 10 秒）
local bango = 0
local function yobu(...: any): string
	local args = table.pack(...)
	if pcall(DebugCommand.Invoke, DebugCommand, ...) then
		return "ok"
	end
	bango += 1
	local id = string.format("omosa317_%d_%d", bango, math.floor(os.clock() * 1000))
	local list = {}
	for index = 1, args.n do
		list[index] = args[index]
	end
	DebugCommand:SetAttribute("Request", HttpService:JSONEncode({ id = id, args = list }))
	for _ = 1, 100 do
		local raw = DebugCommand:GetAttribute("Response")
		if type(raw) == "string" and string.find(raw, id, 1, true) then
			return "req"
		end
		task.wait(0.1)
	end
	return "err"
end

type Kai = { hito: string, kata: string, kai: number }

local jun: { Kai } = {}
for _, hito in HITO do
	local kouho = {}
	for _, entry in Kata.listOf(false, nil, hito) do
		table.insert(kouho, { id = entry.id, def = entry.def })
	end
	for _, kataId in Omosa.dasuJunOf(kouho) do
		for kai = 1, KAI do
			table.insert(jun, { hito = hito, kata = kataId, kai = kai })
		end
	end
end

local function kotaiOf(hito: string): Model?
	local folder = workspace:FindFirstChild("JoninKotai")
	local model = if folder then folder:FindFirstChild(hito) else nil
	return if model and model:IsA("Model") then model else nil
end

-- 将の南 9 に北向きで立つ
local function tatsu(model: Model)
	local character = player.Character
	if not character then
		return
	end
	local p = model:GetPivot().Position
	local y = character:GetPivot().Position.Y
	character:PivotTo(CFrame.lookAt(Vector3.new(p.X, y, p.Z + 9), Vector3.new(p.X, y, p.Z)))
end

local function deteiru(model: Model): boolean
	return type(model:GetAttribute(Kusari.AT)) == "number"
end

task.spawn(function()
	local maeHito: string? = nil
	for seq, item in jun do
		workspace:SetAttribute("OmosaJotai", string.format("run %d/%d %s %s", seq, #jun, item.hito, item.kata))
		local model = kotaiOf(item.hito)
		if item.hito ~= maeHito or not model then
			maeHito = item.hito
			yobu("WarpToJonin", player.Name, item.hito)
			for _ = 1, 50 do
				model = kotaiOf(item.hito)
				if model then
					break
				end
				task.wait(0.1)
			end
			task.wait(1)
		end
		local base = string.format("%d:%s:%s:%d", seq, item.hito, item.kata, item.kai)
		local kekka = "ok"
		if not model then
			kekka = "nokotai"
			workspace:SetAttribute("OmosaJun", base .. ":hajime")
			task.wait(1)
		else
			tatsu(model)
			yobu("SetHealth", player.Name, "max")
			workspace:SetAttribute("OmosaJun", base .. ":hajime")
			task.wait(1)
			yobu("UseKata", item.hito, item.kata)
			local hajime = os.clock()
			while os.clock() - hajime < 2 and not deteiru(model) do
				task.wait(0.05)
			end
			if not deteiru(model) then
				kekka = "nodeta"
			else
				local nakatta = os.clock()
				hajime = os.clock()
				while os.clock() - hajime < 25 do
					if deteiru(model) then
						nakatta = os.clock()
					elseif os.clock() - nakatta >= 1 then
						break
					end
					task.wait(0.05)
				end
				task.wait(2.5)
			end
		end
		workspace:SetAttribute("OmosaJun", base .. ":owari:" .. kekka)
		task.wait(1)
	end
	workspace:SetAttribute("OmosaJotai", string.format("owari %d", #jun))
end)

return string.format("started %d", #jun)
