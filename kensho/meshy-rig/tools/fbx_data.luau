--!strict
-- #16・#139 の検証用プレース（rbxl）の写しを読んだ game から、取り込んだ実FBX の刃（Workspace.Jin）とクリップ編集のクリップを、
-- musou のテストプレイの中で組み直すための文字列にする（2026-10-29）。fbx_testplay.luau と jin_bundle.luau が使う。
--
-- - modelText は1行目にモデル（M|縮尺|メッシュ|テクスチャ|char1 の大きさ|char1 の CFrame）、2行目から骨
--   （B|名前|親|x,y,z,qx,qy,qz,qw。Bone.CFrame、縮めた後のスタッド）
-- - clipText は S（名前・Loop・Priority・保存先・元の Keyframe の数・最後の時刻）、O（Pose の名前と親の並び）、
--   K（時刻と、O の並びの Pose の CFrame。無い Pose は -）。コマ/秒で間引き（送る文字数を減らすため）、区間の外の Keyframe は
--   区間の両端を挟む1つずつだけ書く（時刻は元のまま）。strip（xz か all）を渡すと、腰（Hips）の Pose の移動を
--   MeshyRig.stripRoot と同じ抜き方（Hips の骨の休息の向きで見て、xz は水平を 0、all はすべて 0）で抜いて書く
-- - メッシュとテクスチャは、取り込みでアップロードされた ID。テストプレイの中で AssetService:CreateMeshPartAsync で組む
-- - 数は有効数字 4 桁（クリップ）・6 桁（モデル）。差の角度は 0.1 度より小さく変わる

local roblox = require("@lune/roblox")

local FbxData = {}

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

-- 刃のモデルと骨
function FbxData.modelText(game: any): string
	local lines = {}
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
	return table.concat(lines, "\n")
end

-- MeshyRig.stripRoot と同じ抜き方で、腰の Pose の CFrame の移動を抜く。rest は Hips の骨の休息の向き（Bone.CFrame の回転）
function FbxData.stripHips(cframe: any, mode: string, rest: any): any
	assert(mode == "xz" or mode == "all", `抜き方は xz か all（{mode}）`)
	local moved = rest:VectorToWorldSpace(cframe.Position)
	moved = if mode == "xz" then roblox.Vector3.new(0, moved.Y, 0) else roblox.Vector3.zero
	return roblox.CFrame.new(rest:VectorToObjectSpace(moved)) * (cframe - cframe.Position)
end

-- 取り込んだモデル（Workspace.Jin など）の Hips の骨の休息の向き
function FbxData.hipsRest(game: any, modelName: string): any
	local model = game:GetService("Workspace"):FindFirstChild(modelName)
	assert(model, `Workspace に {modelName} が無い`)
	for _, bone in model:GetDescendants() do
		if bone:IsA("Bone") and bone.Name == "Hips" then
			return bone.CFrame - bone.CFrame.Position
		end
	end
	error(`{modelName} に Hips の骨が無い`)
end

-- クリップ what（id004 など。RBX_ANIMSAVES の「{what}_」で始まる KeyframeSequence）を、fps コマ/秒に間引いて from〜to 秒だけ。
-- strip と rest を渡すと、腰の移動を抜いて書く（stripHips）
function FbxData.clipText(
	game: any,
	what: string,
	fps: number,
	from: number,
	to: number,
	strip: string?,
	rest: any?
): string
	assert(strip == nil or rest ~= nil, "腰を抜くときは Hips の骨の休息の向きを渡す")
	local lines = {}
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
	-- 区間の頭の手前（頭ちょうどを含む）と終わりの先（終わりちょうどを含む）の Keyframe も書き、区間の端まで補間できるようにする
	-- （クリップ編集のクリップは 30 コマ/秒なので、頭や終わりが Keyframe の上にあるとは限らない）
	local startIndex, stopIndex = 1, #keyframes
	for index, keyframe in keyframes do
		if keyframe.Time <= from + 1e-4 then
			startIndex = index
		end
	end
	for index = #keyframes, 1, -1 do
		if keyframes[index].Time >= to - 1e-4 then
			stopIndex = index
		end
	end
	local last = -1
	for index = startIndex, stopIndex do
		local keyframe = keyframes[index]
		local t = keyframe.Time
		if last < 0 or t - last >= 1 / fps - 1e-3 or index == stopIndex then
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
				if not pose then
					table.insert(parts, "-")
				elseif strip and name == "Hips" then
					table.insert(parts, encode(FbxData.stripHips(pose.CFrame, strip, rest), "%.4g"))
				else
					table.insert(parts, encode(pose.CFrame, "%.4g"))
				end
			end
			table.insert(lines, "K\t" .. number(t, "%.4g") .. "\t" .. table.concat(parts, ";"))
		end
	end
	return table.concat(lines, "\n")
end

return FbxData
