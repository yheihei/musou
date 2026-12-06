--!strict
-- #317 の測定の道具（4）。テストプレイのクライアント（execute_luau の Client）で流す。ゲームには入らない（Rojo の同期の外）。
-- 流す順と全体は server_dasu.luau の先頭。返り値は ASCII だけ。
--
-- MODE
-- - "okimono": 置物の描き手の 1 行（workspace.OkimonoEgaku の Attribute と、client_hajime.luau が取った 1 フレームの最大）
-- - "matome": 置物の 1 行と、型ごとの表（workspace.OmosaLog の回ごとの記録を型 ID でまとめる）
-- - "zenbu": 上に加えて、回ごとの行
--
-- 型ごとの表の列（ms はクライアントの os.clock の差。Studio の値）
-- - kai: 記録のあった回の数。buhin: 1 フレームに作った部品（Part）の数の最大（回の中の最大を回の数だけ / で並べる）
-- - gokei: 1 回に作った部品の数の合計。msT: 部品を作ったフレームの ms の最大（回ごと）。msU: 作らなかったフレーム（動かすだけ）の
--   ms の最大（回ごと）。avg: フレームの ms の平均（全部の回）
-- - ikiB・ikiKo: その型を出している間に workspace.KataEnshutsu に残っていた部品の数と、子孫（メッシュ・尾・粒・明かりを含む）の
--   数の最大（全部の回）
-- - over: 上限（Config.Omosa）を超えたもの。Buhin はどれかの回の buhin、Ms は回ごとの ms（msT と msU の大きいほう）の真ん中の値

local MODE = "matome"

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config) :: any
local JOGEN = Config.Omosa

local function n(value: any): number
	return tonumber(value) or 0
end

local lines: { string } = {}

-- 置物の描き手
local okimono = workspace:FindFirstChild("OkimonoEgaku")
local log = workspace:FindFirstChild("OmosaLog")
if okimono then
	local a = okimono:GetAttributes()
	local l = if log then log:GetAttributes() else {}
	local ugokuFrame = n(a.OmosaUgokuFrame)
	local frameMs, frameBuhin = n(l.OkiFrameMs), n(l.OkiFrameBuhin)
	local over: { string } = {}
	if frameBuhin > JOGEN.Buhin then
		table.insert(over, "Buhin")
	end
	if frameMs > JOGEN.Ms then
		table.insert(over, "KumuMs")
	end
	if n(a.OmosaUgokuMs) > JOGEN.Ms then
		table.insert(over, "UgokuMs")
	end
	table.insert(
		lines,
		string.format(
			"okimono buhin=%d ugoku=%d | kumu calls=%d buhin_total=%d ms_total=%.3f max_call_ms=%.3f max_call_buhin=%d"
				.. " | kumu per frame (sampler) frames=%d max_ms=%.3f max_buhin=%d | ugoku frames=%d avg_ms=%.4f max_ms=%.3f | over=%s",
			n(a.Buhin),
			n(a.Ugoku),
			n(a.OmosaKumuFrame),
			n(a.OmosaKumuBuhinGokei),
			n(a.OmosaKumuMsGokei),
			n(a.OmosaKumuMs),
			n(a.OmosaKumuBuhin),
			n(l.OkiFrames),
			frameMs,
			frameBuhin,
			ugokuFrame,
			if ugokuFrame > 0 then n(a.OmosaUgokuMsGokei) / ugokuFrame else 0,
			n(a.OmosaUgokuMs),
			table.concat(over, ",")
		)
	)
else
	table.insert(lines, "okimono none (workspace.OkimonoEgaku is missing)")
end

table.insert(lines, "jotai=" .. tostring(workspace:GetAttribute("OmosaJotai")))
if MODE == "okimono" then
	return table.concat(lines, "\n")
end
if not log then
	table.insert(lines, "log none (run client_hajime.luau first)")
	return table.concat(lines, "\n")
end

-- 回ごとの記録（名前の順 = 番号の順）
local rows = log:GetChildren()
table.sort(rows, function(a, b)
	return a.Name < b.Name
end)

type Matome = {
	kata: string,
	hito: string,
	kai: number,
	buhin: { number },
	gokei: number,
	msT: { number },
	msU: { number },
	ms: { number },
	msGokei: number,
	frame: number,
	ikiB: number,
	ikiKo: number,
}

local junban: { string } = {}
local matomeOf: { [string]: Matome } = {}
for _, row in rows do
	local a = row:GetAttributes()
	local kata = tostring(a.Kata)
	if MODE == "zenbu" then
		if kata == "_kai" then
			table.insert(
				lines,
				string.format(
					"run %d %s %s k%d %s katas=%d ikiB=%d ikiKo=%d",
					n(a.Seq),
					tostring(a.Hito),
					tostring(a.Dashita),
					n(a.Kai),
					tostring(a.Kekka),
					n(a.Katasu),
					n(a.IkiBuhin),
					n(a.IkiKo)
				)
			)
		else
			table.insert(
				lines,
				string.format(
					"  %s buhin=%d gokei=%d msT=%.3f msU=%.3f avg=%.4f frame=%d ikiB=%d ikiKo=%d over=%s",
					kata,
					n(a.Buhin),
					n(a.BuhinGokei),
					n(a.MsTsukuru),
					n(a.MsUgoku),
					if n(a.Frame) > 0 then n(a.MsGokei) / n(a.Frame) else 0,
					n(a.Frame),
					n(a.IkiBuhin),
					n(a.IkiKo),
					tostring(a.Koeta)
				)
			)
		end
	end
	if kata ~= "_kai" and a.Kekka == "ok" then
		local m = matomeOf[kata]
		if not m then
			local made: Matome = {
				kata = kata,
				hito = tostring(a.Hito),
				kai = 0,
				buhin = {},
				gokei = 0,
				msT = {},
				msU = {},
				ms = {},
				msGokei = 0,
				frame = 0,
				ikiB = 0,
				ikiKo = 0,
			}
			matomeOf[kata] = made
			table.insert(junban, kata)
			m = made
		end
		local mm = m :: Matome
		mm.kai += 1
		table.insert(mm.buhin, n(a.Buhin))
		mm.gokei = math.max(mm.gokei, n(a.BuhinGokei))
		table.insert(mm.msT, n(a.MsTsukuru))
		table.insert(mm.msU, n(a.MsUgoku))
		table.insert(mm.ms, n(a.Ms))
		mm.msGokei += n(a.MsGokei)
		mm.frame += n(a.Frame)
		mm.ikiB = math.max(mm.ikiB, n(a.IkiBuhin))
		mm.ikiKo = math.max(mm.ikiKo, n(a.IkiKo))
	end
end

local function narabe(list: { number }, keta: number): string
	local parts: { string } = {}
	for _, value in list do
		table.insert(parts, string.format("%." .. keta .. "f", value))
	end
	return table.concat(parts, "/")
end

local function mannaka(list: { number }): number
	if #list == 0 then
		return 0
	end
	local sorted = table.clone(list)
	table.sort(sorted)
	local half = #sorted // 2
	if #sorted % 2 == 1 then
		return sorted[half + 1]
	end
	return (sorted[half] + sorted[half + 1]) / 2
end

table.insert(lines, "| hito | kata | kai | buhin | gokei | msT | msU | avg | ikiB | ikiKo | over |")
table.insert(lines, "|---|---|---|---|---|---|---|---|---|---|---|")
for _, kata in junban do
	local m = matomeOf[kata]
	local saidai = 0
	for _, value in m.buhin do
		saidai = math.max(saidai, value)
	end
	local over: { string } = {}
	if saidai > JOGEN.Buhin then
		table.insert(over, "Buhin")
	end
	if mannaka(m.ms) > JOGEN.Ms then
		table.insert(over, "Ms")
	end
	table.insert(
		lines,
		string.format(
			"| %s | %s | %d | %s | %d | %s | %s | %.4f | %d | %d | %s |",
			m.hito,
			kata,
			m.kai,
			narabe(m.buhin, 0),
			m.gokei,
			narabe(m.msT, 3),
			narabe(m.msU, 3),
			if m.frame > 0 then m.msGokei / m.frame else 0,
			m.ikiB,
			m.ikiKo,
			table.concat(over, ",")
		)
	)
end
return table.concat(lines, "\n")
