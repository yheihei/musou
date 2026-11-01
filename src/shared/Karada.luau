--!strict
-- 骨の体（Meshy 製のモデルを骨のまま動かす体。#139）の型紙の決まり。Roblox に依存しない部分だけを置き、
-- 型紙を組む道具（tools/karada）とサーバーの KaradaService の両方から読む。
--
-- - 型紙は assets/karada/<キャラクター ID>.rbxmx（Rojo で ServerStorage.Karada に置く）。取り込んだときの大きさ（縮める前。
--   Model.Scale 1）で、骨を持つ仮の部品 char1（Part）だけを入れ、メッシュ・テクスチャ・取り込み縮尺は Attribute に書く
-- - サーバーは起動時に、型紙の char1 を AssetService:CreateMeshPartAsync で作った MeshPart に替えて骨を移し、取り込み縮尺へ
--   ScaleTo で縮め、HumanoidRootPart・Humanoid・HumanoidRigDescription を足して出現に使う（KaradaService）。
--   MeshPart のメッシュと Model.Scale は Rojo の同期で書けるか確かでないので、型紙には持たせない
-- - 型紙の無いキャラクターは、今までどおり R15 の体（Appearance の仮の見た目）で出る

local Karada = {}

-- 型紙を置くフォルダ（ServerStorage の子）の名前
Karada.FOLDER = "Karada"
-- 骨を持つ部品の名前（Meshy の取り込みでできる名前のまま）
Karada.PART = "char1"
-- 型紙の Attribute。メッシュとテクスチャ（rbxassetid://…）、取り込み縮尺（縮める前の大きさに掛けて出現の大きさにする倍率）
Karada.MESH_ATTRIBUTE = "MeshUri"
Karada.TEXTURE_ATTRIBUTE = "TextureUri"
Karada.SCALE_ATTRIBUTE = "ImportScale"

-- R15 の関節（HumanoidRigDescription のプロパティ）と、Meshy のリグの骨の名前。R15 のモーション（待機・走りの Ninja パック）を
-- 骨へ移すのに使う（kensho/meshy-rig の MeshyRig.JOINTS と同じ）
Karada.JOINTS = {
	Root = "Hips",
	Waist = "Spine02",
	Spine = "Spine01",
	Chest = "Spine",
	Neck = "neck",
	HeadBase = "Head",
	LeftClavicle = "LeftShoulder",
	LeftShoulder = "LeftArm",
	LeftElbow = "LeftForeArm",
	LeftWrist = "LeftHand",
	RightClavicle = "RightShoulder",
	RightShoulder = "RightArm",
	RightElbow = "RightForeArm",
	RightWrist = "RightHand",
	LeftHip = "LeftUpLeg",
	LeftKnee = "LeftLeg",
	LeftAnkle = "LeftFoot",
	LeftToeBase = "LeftToeBase",
	RightHip = "RightUpLeg",
	RightKnee = "RightLeg",
	RightAnkle = "RightFoot",
	RightToeBase = "RightToeBase",
} :: { [string]: string }

-- 骨の名前の並び boneNames から、関節ごとの骨の名前と、見つからない骨の名前（関節の名前の順）を返す
function Karada.jointsOf(boneNames: { string }): ({ [string]: string }, { string })
	local has: { [string]: boolean } = {}
	for _, name in boneNames do
		has[name] = true
	end
	local found: { [string]: string } = {}
	local missing: { string } = {}
	local joints: { string } = {}
	for joint in Karada.JOINTS do
		table.insert(joints, joint)
	end
	table.sort(joints)
	for _, joint in joints do
		local bone = Karada.JOINTS[joint]
		if has[bone] then
			found[joint] = bone
		else
			table.insert(missing, bone)
		end
	end
	return found, missing
end

-- 下忍のクラン clan（Characters.ClanId）の骨の体の型紙の ID（assets/karada/Genin<クラン>.rbxmx。#142。4クランは同じ形・
-- 同じリグの色違い）。型紙が無いクランの下忍は R15 の体（EnemyService）
function Karada.geninIdOf(clan: string): string
	return `Genin{clan}`
end

-- 骨の体の HumanoidRootPart の中心の、char1 の中心からの高さ（スタッド）。char1 の足もと（下の面）から HipHeight と
-- HumanoidRootPart の高さの半分だけ上に HumanoidRootPart の中心が来るようにする（Humanoid が立たせる高さと合わせる）
function Karada.rootLiftOf(partHeight: number, hipHeight: number, rootHeight: number): number
	return hipHeight + rootHeight / 2 - partHeight / 2
end

return Karada
