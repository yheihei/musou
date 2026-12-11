--!strict
-- 人物ごとの立ち姿（Ugoki の構え・Taiki の待機の姿・武器種の構え）を書く体の、戦場の個体のほかの入口（#495）。
-- イベントシーンの役者のように、HumanoidRootPart を固定して台本が CFrame で動かす体を tsukeru で渡すと、UgokiController・
-- TaikiController・KamaeController が戦場の個体と同じ決まり（止まっている間だけ立ち姿、歩くと今の歩き）で書く。
--
-- - 渡した体は固定のままなので、固定を「倒れた」とは見ず、速さは物理の速さでなく HumanoidRootPart の位置の変わりで測る（hayasaOf）
-- - 渡すのは自分の画面に写した体だけ（札は写しに付ける。雛形に付けると ReplicatedStorage の雛形も数える）
-- - 人物は体の Attribute の CharacterId で選ぶ（戦場の個体と同じ読み方）。立ち姿の無い人物と R15 の体には何もしない

local CollectionService = game:GetService("CollectionService")

local TachiKarada = {}

-- 渡した体に付ける札
TachiKarada.TAG = "TachiKarada"

-- 体 model を立ち姿を書く体として渡す
function TachiKarada.tsukeru(model: Model)
	model:AddTag(TachiKarada.TAG)
end

-- 渡した体のうち、今 workspace にある体
function TachiKarada.list(): { Model }
	local result: { Model } = {}
	for _, instance in CollectionService:GetTagged(TachiKarada.TAG) do
		if instance:IsA("Model") and instance:IsDescendantOf(workspace) then
			table.insert(result, instance)
		end
	end
	return result
end

-- 体 model が渡した体か
function TachiKarada.ka(model: Instance): boolean
	return model:HasTag(TachiKarada.TAG)
end

-- 前のコマの位置 mae から今の位置 ima まで dt 秒で動いた水平の速さ（スタッド/秒）。前のコマが無ければ 0
function TachiKarada.hayasaOf(mae: Vector3?, ima: Vector3, dt: number): number
	if not mae or dt <= 0 then
		return 0
	end
	return Vector3.new(ima.X - mae.X, 0, ima.Z - mae.Z).Magnitude / dt
end

return TachiKarada
