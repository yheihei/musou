--!strict
-- #16・#139 の検証用プレース（rbxl）の写しから、取り込んだ実FBX の刃（Workspace.Jin）とクリップ編集のクリップを、
-- musou のテストプレイの中で組み直すための文字列にする（2026-10-29）。組み直しは testplay_jin.luau。
--
-- 使い方（リポジトリの直下で。元のプレースではなく写しを渡す。rbxl は読むだけ）:
--   lune run kensho/meshy-rig/tools/fbx_testplay <rbxl> model <出力>
--   lune run kensho/meshy-rig/tools/fbx_testplay <rbxl> <idNNN> <出力> [コマ/秒] [区間の頭] [区間の終わり]
--
-- - model は1行目にモデル（M|縮尺|メッシュ|テクスチャ|char1 の大きさ|char1 の CFrame）、2行目から骨
--   （B|名前|親|x,y,z,qx,qy,qz,qw。Bone.CFrame、縮めた後のスタッド）
-- - クリップは S（名前・Loop・Priority・保存先・元の Keyframe の数・最後の時刻）、O（Pose の名前と親の並び）、
--   K（時刻と、O の並びの Pose の CFrame。無い Pose は -）。コマ/秒で間引く（既定 10。送る文字数を減らすため）
-- - メッシュとテクスチャは、取り込みでアップロードされた ID。テストプレイの中で AssetService:CreateMeshPartAsync で組む
-- - 数は有効数字 4 桁（クリップ）・6 桁（モデル）。差の角度は 0.1 度より小さく変わる

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local function number(value: number, digits: string): string
	if math.abs(value) < 5e-5 then
		return "0"
	end
	return string.format(digits, value)
end

-- CFrame を「x,y,z,qx,qy,qz,qw」にする（qw は 0 以上にそろえる）
local function encode(cframe: any, digits: string): string
	local _, _, _, m00, m01, m02, m10, m11, m12, m20, m21, m22 = cframe:GetComponents()
	local trace = m00 + m11 + m22
	local qw, qx, qy, qz
	if trace > 0 then
		local s = math.sqrt(trace + 1) * 2
		qw, qx, qy, qz = 0.25 * s, (m21 - m12) / s, (m02 - m20) / s, (m10 - m01) / s
	elseif m00 > m11 and m00 > m22 then
		local s = math.sqrt(1 + m00 - m11 - m22) * 2
		qw, qx, qy, qz = (m21 - m12) / s, 0.25 * s, (m01 + m10) / s, (m02 + m20) / s
	elseif m11 > m22 then
		local s = math.sqrt(1 + m11 - m00 - m22) * 2
		qw, qx, qy, qz = (m02 - m20) / s, (m01 + m10) / s, 0.25 * s, (m12 + m21) / s
	else
		local s = math.sqrt(1 + m22 - m00 - m11) * 2
		qw, qx, qy, qz = (m10 - m01) / s, (m02 + m20) / s, (m12 + m21) / s, 0.25 * s
	end
	if qw < 0 then
		qw, qx, qy, qz = -qw, -qx, -qy, -qz
	end
	local p = cframe.Position
	local parts = {}
	for _, v in { p.X, p.Y, p.Z, qx, qy, qz, qw } do
		table.insert(parts, number(v, digits))
	end
	return table.concat(parts, ",")
end

local placePath, what, outPath = process.args[1], process.args[2], process.args[3]
assert(
	placePath and what and outPath,
	"引数は <rbxl> <model|idNNN> <出力> [コマ/秒] [区間の頭] [区間の終わり]"
)
local game = roblox.deserializePlace(fs.readFile(placePath))
local lines = {}

if what == "model" then
	local jin = game:GetService("Workspace"):FindFirstChild("Jin") :: any
	assert(jin, "Workspace.Jin が無い")
	local char1 = jin:FindFirstChild("char1")
	local size = char1.Size
	-- 縮尺（Model.Scale）は Lune で読めないので、取り込んだ高さ 5 と、メッシュの元の高さ 170 から出した値
	local scale = 5 / 170
	table.insert(
		lines,
		string.format(
			"M|%s|rbxassetid://75690748310854|rbxassetid://126465965532045|%s,%s,%s|%s",
			number(scale, "%.6g"),
			number(size.X, "%.6g"),
			number(size.Y, "%.6g"),
			number(size.Z, "%.6g"),
			encode(char1.CFrame, "%.6g")
		)
	)
	for _, bone in char1:GetDescendants() do
		if bone:IsA("Bone") then
			table.insert(lines, `B|{bone.Name}|{bone.Parent.Name}|{encode(bone.CFrame, "%.6g")}`)
		end
	end
else
	local fps = tonumber(process.args[4]) or 10
	local from = tonumber(process.args[5]) or 0
	local to = tonumber(process.args[6]) or math.huge
	local sequence: any = nil
	for _, holder in game:GetService("ServerStorage").RBX_ANIMSAVES:GetChildren() do
		for _, child in holder:GetChildren() do
			if string.sub(child.Name, 1, #what + 1) == what .. "_" then
				sequence = child
			end
		end
	end
	assert(sequence, `RBX_ANIMSAVES に {what}_ で始まるクリップが無い`)
	local keyframes = {}
	for _, child in sequence:GetChildren() do
		if child:IsA("Keyframe") then
			table.insert(keyframes, child)
		end
	end
	table.sort(keyframes, function(a, b)
		return a.Time < b.Time
	end)
	local order, parentOf = {}, {}
	local function walk(pose: any, parentName: string)
		for _, child in pose:GetChildren() do
			if child:IsA("Pose") then
				if not parentOf[child.Name] then
					parentOf[child.Name] = parentName
					table.insert(order, child.Name)
				end
				walk(child, child.Name)
			end
		end
	end
	for _, keyframe in keyframes do
		walk(keyframe, "")
	end
	local header = {}
	for _, name in order do
		table.insert(header, `{name}:{parentOf[name]}`)
	end
	table.insert(
		lines,
		string.format(
			"S\t%s\t%s\t%s\t%s\t%d\t%s",
			sequence.Name,
			tostring(sequence.Loop),
			sequence.Priority.Name,
			sequence.Parent.Name,
			#keyframes,
			number(keyframes[#keyframes].Time, "%.4g")
		)
	)
	table.insert(lines, "O\t" .. table.concat(header, ";"))
	local last = -1
	for index, keyframe in keyframes do
		local t = keyframe.Time
		local inside = t >= from - 1e-4 and t <= to + 1e-4
		if inside and (last < 0 or t - last >= 1 / fps - 1e-3 or index == #keyframes) then
			last = t
			local byName = {}
			for _, pose in keyframe:GetDescendants() do
				if pose:IsA("Pose") then
					byName[pose.Name] = pose
				end
			end
			local parts = {}
			for _, name in order do
				local pose = byName[name]
				table.insert(parts, if pose then encode(pose.CFrame, "%.4g") else "-")
			end
			table.insert(lines, "K\t" .. number(t, "%.4g") .. "\t" .. table.concat(parts, ";"))
		end
	end
end

local text = table.concat(lines, "\n")
fs.writeFile(outPath, text)
print(`{#lines} 行・{#text} 字を {outPath} に書いた`)
