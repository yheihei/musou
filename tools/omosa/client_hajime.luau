--!strict
-- #317 の測定の道具（1）。テストプレイのクライアント（execute_luau の Client）で流す。ゲームには入らない（Rojo の同期の外）。
-- 流す順と全体は server_dasu.luau の先頭。返り値は ASCII だけ。
--
-- 自分の画面に、測定を見張る Heartbeat を 1 本つなぐ（流し直すと前の 1 本は自分で外れる。workspace.OmosaLog の Sedai で見分ける）
-- - 型の見た目の部品が残っている数: workspace.KataEnshutsu の子（部品）と子孫（部品・メッシュ・尾・粒・明かり）の数の最大を、
--   その時に型を出している個体（workspace.JoninKotai の子の KusariAt が数の物）の型 ID（KusariKata）ごとと、回ごとに取る
-- - サーバーの workspace の Attribute の OmosaJun（server_dasu.luau が書く「番号:人物:型:回:hajime」「…:owari:結果」）を見て、
--   hajime で型ごとの記録（workspace.KataOmosa。KataEnshutsuController）を消し、owari で記録を読んで workspace.OmosaLog の子
--   （Configuration。名前は「番号_型 ID」。回の全体は「番号__kai」）に写す
-- - 置物の描き手（workspace.OkimonoEgaku の OmosaKumuMsGokei・OmosaKumuBuhinGokei。OkimonoEgakuController）の、1 フレームに
--   組んだ ms と部品の数の最大を、Heartbeat の間に増えた分で取り、OmosaLog の Attribute（OkiFrameMs・OkiFrameBuhin・
--   OkiFrames = 組んだフレームの数）に書く。出撃より前に流すと、出撃の時に組む分が全部入る

-- true なら、前に写した回ごとの記録（OmosaLog の子と OkiFrame…）を消してから始める（測り直す時）
local KESU = true

local RunService = game:GetService("RunService")

-- テストプレイの外（編集中のプレース）では何も作らない（Team Create のプレースに残さない）
if not RunService:IsRunning() or not RunService:IsClient() then
	return "err not in a running client"
end

local log = workspace:FindFirstChild("OmosaLog")
if not log then
	local made = Instance.new("Folder")
	made.Name = "OmosaLog"
	made.Parent = workspace
	log = made
end
local oya = log :: Instance
if KESU then
	oya:ClearAllChildren()
	for _, name in { "OkiFrameMs", "OkiFrameBuhin", "OkiFrames" } do
		oya:SetAttribute(name, nil)
	end
end
local sedai = (tonumber(oya:GetAttribute("Sedai")) or 0) + 1
oya:SetAttribute("Sedai", sedai)

type Iki = { buhin: number, ko: number }

-- 型ごと・回ごとの残っている部品の数の最大
local ikiOf: { [string]: Iki } = {}
local kai: Iki = { buhin = 0, ko = 0 }
local mae: any = workspace:GetAttribute("OmosaJun")

-- 置物の描き手の組んだ分（前の Heartbeat の合計）。出撃より前（フォルダが無い）なら 0 から数える
local okiMae: { ms: number, buhin: number }? = nil
if not workspace:FindFirstChild("OkimonoEgaku") then
	okiMae = { ms = 0, buhin = 0 }
end
local oki = { ms = 0, buhin = 0, frames = 0 }

-- 型ごとの記録（workspace.KataOmosa）を OmosaLog へ写す。p は OmosaJun を : で分けたもの
local function utsusu(p: { string })
	local seq = tonumber(p[1]) or 0
	local function kaku(name: string, attrs: { [string]: any }, iki: Iki?): Instance
		local row = Instance.new("Configuration")
		row.Name = string.format("%04d_%s", seq, name)
		row:SetAttribute("Seq", seq)
		row:SetAttribute("Hito", p[2])
		row:SetAttribute("Dashita", p[3])
		row:SetAttribute("Kai", tonumber(p[4]) or 0)
		row:SetAttribute("Kekka", p[6] or "?")
		row:SetAttribute("Kata", name)
		for _, key in { "Buhin", "BuhinGokei", "Ms", "MsTsukuru", "MsUgoku", "MsGokei", "Frame" } do
			row:SetAttribute(key, tonumber(attrs[key]) or 0)
		end
		row:SetAttribute("Koeta", tostring(attrs.Koeta or ""))
		row:SetAttribute("IkiBuhin", if iki then iki.buhin else 0)
		row:SetAttribute("IkiKo", if iki then iki.ko else 0)
		row.Parent = oya
		return row
	end
	local kataOmosa = workspace:FindFirstChild("KataOmosa")
	local kazoeta = 0
	for _, child in if kataOmosa then kataOmosa:GetChildren() else {} do
		kaku(child.Name, child:GetAttributes(), ikiOf[child.Name])
		kazoeta += 1
	end
	-- 回の全体（型の記録が無くても、結果を残す）
	local zentai = kaku("_kai", {}, kai)
	zentai:SetAttribute("Katasu", kazoeta)
end

local conn: RBXScriptConnection? = nil
conn = RunService.Heartbeat:Connect(function()
	if oya:GetAttribute("Sedai") ~= sedai or oya.Parent == nil then
		local c = conn
		if c then
			c:Disconnect()
		end
		return
	end
	-- 型を出している個体の型 ID
	local dete: { string } = {}
	local kotai = workspace:FindFirstChild("JoninKotai")
	for _, model in if kotai then kotai:GetChildren() else {} do
		local kataId = model:GetAttribute("KusariKata")
		if type(model:GetAttribute("KusariAt")) == "number" and type(kataId) == "string" then
			table.insert(dete, kataId)
		end
	end
	local enshutsu = workspace:FindFirstChild("KataEnshutsu")
	local buhin = if enshutsu then #enshutsu:GetChildren() else 0
	if enshutsu and (buhin > 0 or #dete > 0) then
		local ko = #enshutsu:GetDescendants()
		kai.buhin = math.max(kai.buhin, buhin)
		kai.ko = math.max(kai.ko, ko)
		for _, kataId in dete do
			local iki = ikiOf[kataId] or { buhin = 0, ko = 0 }
			ikiOf[kataId] = iki
			iki.buhin = math.max(iki.buhin, buhin)
			iki.ko = math.max(iki.ko, ko)
		end
	end
	-- 置物の描き手の 1 フレームに組んだ分
	local okimono = workspace:FindFirstChild("OkimonoEgaku")
	local gokei = if okimono then tonumber(okimono:GetAttribute("OmosaKumuMsGokei")) else nil
	local gokeiBuhin = if okimono then tonumber(okimono:GetAttribute("OmosaKumuBuhinGokei")) else nil
	if gokei and gokeiBuhin then
		local before = okiMae
		if before then
			local ms = gokei - before.ms
			local b = gokeiBuhin - before.buhin
			if b > 0 or ms > 0 then
				oki.frames += 1
				oki.ms = math.max(oki.ms, ms)
				oki.buhin = math.max(oki.buhin, b)
				oya:SetAttribute("OkiFrameMs", oki.ms)
				oya:SetAttribute("OkiFrameBuhin", oki.buhin)
				oya:SetAttribute("OkiFrames", oki.frames)
			end
		end
		okiMae = { ms = gokei, buhin = gokeiBuhin }
	end
	-- サーバーの測定の順
	local jun = workspace:GetAttribute("OmosaJun")
	if jun == mae then
		return
	end
	mae = jun
	if type(jun) ~= "string" then
		return
	end
	local p = string.split(jun, ":")
	if p[5] == "hajime" then
		local kataOmosa = workspace:FindFirstChild("KataOmosa")
		if kataOmosa then
			kataOmosa:SetAttribute("OmosaKesu", true)
		end
		table.clear(ikiOf)
		kai.buhin, kai.ko = 0, 0
	elseif p[5] == "owari" then
		utsusu(p)
	end
end)

return string.format(
	"ok sedai=%d kataOmosa=%s okimono=%s",
	sedai,
	tostring(workspace:FindFirstChild("KataOmosa") ~= nil),
	tostring(workspace:FindFirstChild("OkimonoEgaku") ~= nil)
)
