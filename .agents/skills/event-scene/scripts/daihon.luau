--!strict
-- イベントシーンの台本を、カットごとの表にして誤りと見落としを拾う（Skill の event-scene）。Studio は使わない（1 秒）。
--   lune run .agents/skills/event-scene/scripts/daihon.luau Koga2Kachi
-- 直す所は「×」、録画で見て決める所は「△」。× があれば終了コード 1。画の良し悪しは数えられないので、録画で見る。

local process = require("@lune/process")

local R = "../../../../src/shared/"
local EventScenes = require(R .. "EventScenes") :: any
local Haichi = require(R .. "Haichi") :: any
local Ugoki = require(R .. "Ugoki") :: any

local sceneId = process.args[1]
local scene = if sceneId then EventScenes.get(sceneId) else nil
if not scene or not scene.steps then
	local ids = {}
	for id, s in EventScenes.definitions do
		if s.steps then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	print("台本のあるシーンの ID を渡す: " .. table.concat(ids, " "))
	process.exit(1)
end

local dame, miru = 0, 0
local function iu(shirushi: string, bun: string)
	if shirushi == "×" then
		dame += 1
	else
		miru += 1
	end
	print(`{shirushi} {bun}`)
end

-- 出撃したプレイヤーと、最終離脱で分かれる手順は数えない（EventScenes.stepsOf の、条件を省いた時と同じ）
local list = EventScenes.schedule(scene)
local nagasa = EventScenes.lengthOf(scene)

-- カットの始まり。time の付いた Camera は、同じカットの中の寄せ
local cuts = {}
for _, x in list do
	local s = x.step
	if s.kind == "Camera" and (s.time or 0) <= 0 then
		table.insert(cuts, { at = x.at, step = s, naka = {} })
	elseif #cuts > 0 and s.kind ~= "Wait" then
		local aite = s.yakusha or s.speaker or s.mono or s.oto or s.shot or ""
		local nani = s.mei or s.text or (if s.time then `{s.time}秒` else "")
		table.insert(cuts[#cuts].naka, string.format("    +%.2f %s %s %s", x.at - cuts[#cuts].at, s.kind, aite, nani))
	end
end
print(string.format("%s %.1f 秒・%d カット", scene.id, nagasa, #cuts))
for i, c in cuts do
	local owari = if cuts[i + 1] then cuts[i + 1].at else nagasa
	print(
		string.format(
			"%2d. %5.2f から %.2f 秒 %s 画角 %s",
			i,
			c.at,
			owari - c.at,
			c.step.shot,
			tostring(c.step.fov or "いつも")
		)
	)
	print(table.concat(c.naka, "\n"))
end
print("")

for _, p in EventScenes.check(scene) do
	iu("×", p)
end

-- 目印。構成に持つステージは Haichi.luau、ほかはプレースの <区画>.Mejirushi.EventScene
local ichi = nil
for _, h in Haichi.definitions do
	local m = h.shikenMejirushi
	ichi = ichi or (m and m.eventScene and m.eventScene[scene.id])
end
if ichi then
	for _, shot in EventScenes.shotsOf(scene) do
		if not ichi.camera[shot] then
			iu("×", `ショット {shot} の目印が Haichi.luau に無い（出撃地点の後ろから映る）`)
		end
	end
	for _, name in EventScenes.yakushaOf(scene) do
		if not ichi.yakusha[name] then
			iu("×", `役者 {name} の立ち位置が Haichi.luau に無い（出撃地点の近くに出る）`)
		end
	end
else
	iu(
		"△",
		"シーンの目印が Haichi.luau に無い。プレースの目印か shotBasho・yakushaBasho で映すシーンか確かめる"
	)
end

-- 役者ごとの、体の動きの手順（Appear・Shibai・Move・Exit）
local deta: { [string]: boolean } = {}
-- 役者ごとの、流れている芝居の動きの名前と終わる時刻。Appear では止まらず、Exit で止まる
local nagareru: { [string]: { mei: string, made: number } } = {}
for i, x in list do
	local s = x.step
	local name = s.yakusha
	if s.mei and name and not Ugoki.clipOf(EventScenes.hinagataOf(scene, name), s.mei) then
		iu("×", `{name} の動き {s.mei} が Ugoki.SHIBAI に無い`)
	end
	if not name then
		continue
	end
	local tsugi = nil
	for j = i + 1, #list do
		local n = list[j].step
		if n.yakusha == name and (n.kind == "Shibai" or n.kind == "Move" or n.kind == "Exit" or n.kind == "Appear") then
			tsugi = list[j]
			break
		end
	end
	if s.kind == "Appear" then
		if not s.taoreta and (not tsugi or tsugi.at - x.at > 0.05) then
			iu(
				"△",
				string.format(
					"%.2f %s が、出てから動きの指示なしで立つ（戦闘の待機の構えになる）",
					x.at,
					name
				)
			)
		end
		for k, c in cuts do
			if k > 1 and not deta[name] and math.abs(c.at - x.at) < 0.01 then
				iu(
					"△",
					string.format(
						"%.2f %s が %d カット目の頭で初めて出る。写る所なら、頭の約 0.2 秒が透けるか、1 コマだけ待機の姿が写る",
						x.at,
						name,
						k
					)
				)
			end
		end
		deta[name] = true
	elseif s.kind == "Move" and not s.mei and not s.hashiru then
		iu("△", string.format("%.2f %s が共通の歩きのクリップで歩く", x.at, name))
	end
	local mae = nagareru[name]
	if s.kind == "Move" and not s.mei and mae and mae.made > x.at + 0.01 then
		iu("×", string.format("%.2f %s が、流れている %s の姿のまま滑る", x.at, name, mae.mei))
	end
	if s.kind == "Exit" then
		nagareru[name] = nil
	end
	local clip = if s.mei then Ugoki.clipOf(EventScenes.hinagataOf(scene, name), s.mei) else nil
	-- つなぐ動きは、終わりの姿で少しだけ次を待つ（Ugoki.omomiOf）
	local machi = if clip and clip.tsunagu then Ugoki.TSUNAGI.MACHI else 0
	if clip and s.mei then
		nagareru[name] = { mei = s.mei, made = if clip.loop then math.huge else x.at + clip.length + machi }
	end
	local made = if tsugi then tsugi.at else nagasa
	if clip and not clip.loop and made - x.at > clip.length + machi + 0.01 then
		iu(
			"△",
			string.format(
				"%.2f %s の %s（%.1f 秒）が、次の動き（%.1f 秒後）より先に終わり、構えへ戻る",
				x.at,
				name,
				s.mei,
				clip.length,
				made - x.at
			)
		)
	end
end
print(`× {dame}  △ {miru}`)
process.exit(if dame > 0 then 1 else 0)
