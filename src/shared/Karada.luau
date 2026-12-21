--!strict
-- 骨の体（Meshy 製のモデルを骨のまま動かす体。#139）の型紙の決まり。Roblox に依存しない部分だけを置き、
-- 型紙を組む道具（tools/karada）とサーバーの KaradaService の両方から読む。
--
-- - 型紙は assets/karada/<キャラクター ID>.rbxmx（Rojo で ServerStorage.Karada に置く）。取り込んだときの大きさ（縮める前。
--   Model.Scale 1）で、骨を持つ仮の部品 char1（Part）だけを入れ、メッシュ・テクスチャ・取り込み縮尺は Attribute に書く
-- - サーバーは起動時に、型紙の char1 を AssetService:CreateMeshPartAsync で作った MeshPart に替えて骨を移し、取り込み縮尺へ
--   ScaleTo で縮め、HumanoidRootPart・Humanoid・HumanoidRigDescription を足して出現に使う（KaradaService）。
--   MeshPart のメッシュと Model.Scale は Rojo の同期で書けるか確かでないので、型紙には持たせない
-- - 敵軍の下忍は、クランによらず赤い装束の型紙 GeninTeki（TEKI_GENIN）を着て、味方の下忍と見分けさせる（#578）。組めて
--   いなければクランの型紙の体で出す（geninKohoOf）
-- - 型紙の無いキャラクターは、今までどおり R15 の体（Appearance の仮の見た目）で出る
-- - 飾りの型紙（assets/karada/<ID>.model.json。#193）は、Attribute の Moto の型紙の組んだ体を借り、子の部品（飾り）を
--   それぞれ Attribute の Hone の骨に RigidConstraint で付けた体を <ID> の体にする。部品の CFrame は、借りる体を組んだ大きさで
--   その骨から見た位置と向き。型紙の TextureUri は借りた体の絵の差し替え、部品の MeshUri・TextureUri はその部品を
--   MeshPart で作るときのメッシュと絵（部品の Size がそのまま大きさ）。狐白は咲耶の体を借り、絵を狐白の色にして狐面を付ける
-- - 部隊の兵の体（Haichi.luau の heiKarada。#383 #384）は、その部隊の下忍の個体だけクランの型紙の代わりに着せる型紙。組めて
--   いなければクランの型紙の体で出す（geninKohoOf）。武器を持たない体（Config.luau の Appearance 節の BukiNashiKarada）には
--   武器を付けない（bukiNashiKa）
-- - 獣の体の型紙（Attribute の Kemono。#383 #384。狐火・管狐）は、人の関節を持たない四つ足の体。Roblox に取り込んだモデル
--   （1 メートル = 1 スタッド）から tools/kemono の道具で組み、取り込み縮尺は 1 より大きい。KaradaService は R15 の関節を求めず、
--   HumanoidRigDescription を足さずに組む。動きは Kemono.luau の表から KemonoController が骨に書く

local Config = require("./Config")

local Karada = {}

-- 型紙を置くフォルダ（ServerStorage の子）の名前
Karada.FOLDER = "Karada"
-- 骨を持つ部品の名前（Meshy の取り込みでできる名前のまま）
Karada.PART = "char1"
-- 型紙の Attribute。メッシュとテクスチャ（rbxassetid://…）、取り込み縮尺（縮める前の大きさに掛けて出現の大きさにする倍率）
Karada.MESH_ATTRIBUTE = "MeshUri"
Karada.TEXTURE_ATTRIBUTE = "TextureUri"
Karada.SCALE_ATTRIBUTE = "ImportScale"
-- 獣の体の型紙の Attribute（値は動きの表の ID。Kemono.luau）。組んだ体と写しにも残る
Karada.KEMONO_ATTRIBUTE = "Kemono"
-- 飾りの型紙の Attribute。体を借りる型紙の ID と、飾りの部品を付ける骨の名前（#193）
Karada.MOTO_ATTRIBUTE = "Moto"
Karada.HONE_ATTRIBUTE = "Hone"
-- 組んだ体の中で飾りの部品をまとめるモデルの名前
Karada.KAZARI = "Kazari"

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

-- 種類 kind（Genin・Jonin）のクラン clan の体に使う骨の体の型紙の ID（#142）。下忍でクランが分かれば Genin<クラン>、
-- ほか（上忍・クランの分からない体）は nil（R15 の体）。型紙の骨の体を組めていなければ、EnemyService が R15 の体で出す
-- （KaradaService.readyBodyOf。窓口 SetKaradaDaiyaku の代役も数える）
function Karada.geninKaradaOf(kind: string, clan: string?): string?
	if kind ~= "Genin" or clan == nil or clan == "" then
		return nil
	end
	return Karada.geninIdOf(clan)
end

-- 敵軍の下忍が着る型紙の ID（#578）。クランによらず赤い装束の体（GeninIga と同じメッシュ・骨で、絵だけ Colors.TekiGenin に塗った）
Karada.TEKI_GENIN = "GeninTeki"

-- 敵軍の時に、共通の赤い体（TEKI_GENIN）より先に自分のクランの型紙（Genin<クラン>）を着るクラン（#587）。軍ごとに下忍の
-- 体・色を分ける口で、行を足すとそのクランが敵軍のステージの下忍がその型紙で出る。型紙を組めていなければ共通の赤い体へ落ちる
Karada.TEKI_GENIN_SENYO = {
	NeNoKuni = true,
} :: { [string]: boolean }

-- 軍 gun の種類 kind のクラン clan の体で、部隊の兵の体 heiKarada（Haichi.luau の heiKarada。無ければ nil）を持つ部隊の個体に着せる
-- 型紙の ID を、先に試す順に返す（#383 #384 #578 #587）。下忍は heiKarada、敵軍なら赤い体（TEKI_GENIN。専用の体を持つクランは
-- TEKI_GENIN_SENYO でクランの型紙が先）、クランの型紙
-- （geninKaradaOf）の順。上忍とクランの分からない体は heiKarada だけ。EnemyService は組めている最初の型紙の体で出し、どれも組めて
-- いなければ R15 の体で出す
function Karada.geninKohoOf(kind: string, gun: string, clan: string?, heiKarada: string?): { string }
	local list = {}
	if kind ~= "Genin" then
		return list
	end
	if heiKarada ~= nil and heiKarada ~= "" then
		table.insert(list, heiKarada)
	end
	local clanNo = Karada.geninKaradaOf(kind, clan)
	if clanNo == nil then
		return list
	end
	-- 赤い体もクランが分かる体だけ（クランを渡さない起動時の半径の測定と R15 のひな形は今までどおり R15 の体）
	if gun ~= "Tekigun" then
		table.insert(list, clanNo)
	elseif clan ~= nil and Karada.TEKI_GENIN_SENYO[clan] then
		-- 専用の体を持つ敵軍（#587）は、専用の体 → 共通の赤い体
		table.insert(list, clanNo)
		table.insert(list, Karada.TEKI_GENIN)
	else
		table.insert(list, Karada.TEKI_GENIN)
		table.insert(list, clanNo)
	end
	return list
end

-- 組んだ体の名前（型紙の ID）karada の体に武器を付けないか（Config.luau の Appearance 節の BukiNashiKarada。#383 #384）。
-- R15 の体（nil）と表に無い型紙は false（今までどおり武器を付ける）
function Karada.bukiNashiKa(karada: string?): boolean
	return karada ~= nil and Config.Appearance.BukiNashiKarada[karada] == true
end

-- 下忍の個体の体のひな形（EnemyService。ひな形ごとにプールを持つ）を引くキー。R15 の体は種類・軍・塗る色の16進
-- （今までどおり）、骨の体は種類・軍・組んだ体の名前 karada（代役なら、体を借りた型紙の ID）。骨の体と R15 の体、
-- 別の型紙の骨の体のキーは重ならないので、代役をやめた・替えた後に前の体をプールから使い回さない
function Karada.hinagataKeyOf(kind: string, gun: string, paintHex: string, karada: string?): string
	if karada then
		return `{kind}/{gun}/Karada:{karada}`
	end
	return `{kind}/{gun}/{paintHex}`
end

-- 骨の体の HumanoidRootPart の中心の、char1 の中心からの高さ（スタッド）。char1 の足もと（下の面）から HipHeight と
-- HumanoidRootPart の高さの半分だけ上に HumanoidRootPart の中心が来るようにする（Humanoid が立たせる高さと合わせる）
function Karada.rootLiftOf(partHeight: number, hipHeight: number, rootHeight: number): number
	return hipHeight + rootHeight / 2 - partHeight / 2
end

-- 型紙 templateId の脚を内へ寄せる、HumanoidRigDescription の T ポーズの調整（#387。値は Config.luau の Appearance 節の
-- BoneAshiYose）。関節の名前（LeftHip・RightHip・LeftKnee・RightKnee）→ 体の前後の軸（Z）まわりの角度（ラジアン）。
-- 左は負・右は正で、どちらも脚を内へ寄せる（Studio で測った向き。左の股を -10 度で走りの足の幅が狭まった）。0 の関節は入れない。
-- 表に行の無い型紙は nil（調整しない）
function Karada.ashiYoseOf(templateId: string): { [string]: number }?
	local yose = Config.Appearance.BoneAshiYose[templateId]
	if not yose then
		return nil
	end
	local result: { [string]: number } = {}
	for _, pair in { { "Hip", yose.Mata }, { "Knee", yose.Hiza } } do
		local kakudo = math.rad(pair[2])
		if kakudo ~= 0 then
			result["Left" .. pair[1]] = -kakudo
			result["Right" .. pair[1]] = kakudo
		end
	end
	return result
end

return Karada
