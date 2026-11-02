--!strict
-- 水平位置の真下にある地面の高さを求める。
-- キャラクターや部隊を出現させる処理は、固定の高さを使わずこの関数で高さを決める。
-- キャラクター（Humanoid を持つモデル）と目印には当てない。
-- 目印は CanQuery を false にして置くので光線は当たらないが、念のためタグ Mejirushi でも除く。
-- 当たり判定のある見た目（秘計の落石の岩など）は CanQuery が効かないので、タグ NotGround（IGNORE_TAG）を付けて除く。
-- 再出撃の足場の検査（#117）のために、真上から下へ並ぶ面の一覧（surfacesAt）と、箱の中に物が無いか（isClear）も返す。
-- 足場の高さが分かっている場所には、その近くだけを探して立たせる（placeCharacterNear。上の屋根や柵に当てない）。
-- 足もとの半球の判定と見た目は、同じ足もと（ashimotoOf）を使う。
-- 地面が無い（奈落の上）かは、警告を出さずに hasGroundAt で確かめる

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Mejirushi = require("./Mejirushi")

local Ground = {}

-- 地面の高さの計算で当てない部品に付けるタグ（当たり判定があっても地面に数えない）
Ground.IGNORE_TAG = "NotGround"

-- 上から下へ当てる光線の開始の高さと長さ（スタッド）
local RAY_TOP = 1000
local RAY_LENGTH = 2000
-- キャラクターに当たって除外し直す回数の上限
local MAX_RETRIES = 8
-- 足もとを探す範囲（体の中心の上と下。スタッド）。ジャンプの頂点（高さ 7.2 と立つ高さ約 3）からも地面に届く長さ。
-- 見つからないときは体の中心から ASHIMOTO_SAGE 下げる
local ASHIMOTO_UE = 2
local ASHIMOTO_SHITA = 20
local ASHIMOTO_SAGE = 3

local function characterOf(part: BasePart): Model?
	local model = part:FindFirstAncestorOfClass("Model")
	while model do
		if model:FindFirstChildOfClass("Humanoid") then
			return model
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil
end

-- 地面の高さの計算で当てない部品の一覧。目印（タグ Mejirushi）、タグ NotGround の部品、プレイヤーのキャラクターと、exclude
function Ground.excludedOf(exclude: { Instance }?): { Instance }
	local excluded: { Instance } = CollectionService:GetTagged(Mejirushi.TAG)
	for _, instance in exclude or {} do
		table.insert(excluded, instance)
	end
	for _, instance in CollectionService:GetTagged(Ground.IGNORE_TAG) do
		table.insert(excluded, instance)
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(excluded, player.Character)
		end
	end
	return excluded
end

-- origin から direction へ光線を当て、excluded（excludedOf で作る）とキャラクター（Humanoid を持つモデル）を除いて
-- 最初に当たったものを返す。当たらなければ nil。excluded は書き換えない。
-- respectCanCollide なら、当たり判定の無い部品（CanCollide が false）にも当てない
function Ground.raycast(
	origin: Vector3,
	direction: Vector3,
	excluded: { Instance },
	respectCanCollide: boolean?
): RaycastResult?
	local list = table.clone(excluded)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = respectCanCollide == true
	for _ = 1, MAX_RETRIES do
		params.FilterDescendantsInstances = list
		local result = workspace:Raycast(origin, direction, params)
		if not result then
			return nil
		end
		local character = if result.Instance:IsA("BasePart") then characterOf(result.Instance) else nil
		if not character then
			return result
		end
		table.insert(list, character)
	end
	return nil
end

-- (x, z) の真下の地面の高さを返す。見つからなければ警告を出して nil を返す。
-- fromY を渡すと、その高さから下へ探す（屋根の下に出したいときなど）。
-- exclude を渡すと、その中の部品にも当てない（飛んでいる敵のフォルダなど）
function Ground.heightAt(x: number, z: number, fromY: number?, exclude: { Instance }?): number?
	local top = fromY or RAY_TOP
	local result = Ground.raycast(Vector3.new(x, top, z), Vector3.new(0, -RAY_LENGTH, 0), Ground.excludedOf(exclude))
	if result then
		return result.Position.Y
	end
	warn(`Ground.heightAt: ({x}, {z}) の真下に地面が見つからない（y = {top} から探した）`)
	return nil
end

-- (x, z) の真下に地面があるか（heightAt と同じ探し方。無くても警告は出さない）
function Ground.hasGroundAt(x: number, z: number): boolean
	return Ground.raycast(Vector3.new(x, RAY_TOP, z), Vector3.new(0, -RAY_LENGTH, 0), Ground.excludedOf()) ~= nil
end

-- Humanoid を持つモデルを、足が地面の高さ groundY に付く高さで (x, z) に置く
local function placeOn(model: Model, x: number, groundY: number, z: number)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model.PrimaryPart
	if not humanoid or not root then
		model:PivotTo(CFrame.new(x, groundY + model:GetExtentsSize().Y / 2, z))
		return
	end
	-- R15 の HipHeight は HumanoidRootPart の下面から地面までの高さ
	local rootY = groundY + humanoid.HipHeight + root.Size.Y / 2
	model:PivotTo(CFrame.new(x, rootY, z) * model:GetPivot().Rotation)
end

-- Humanoid を持つモデルを、足が地面に付く高さで (x, z) に置く。地面が無ければ置かずに false を返す
function Ground.placeCharacter(model: Model, x: number, z: number, fromY: number?): boolean
	local groundY = Ground.heightAt(x, z, fromY)
	if not groundY then
		return false
	end
	placeOn(model, x, groundY, z)
	return true
end

-- (x, z) の高さ y の近くの地面の高さ。y + above から下へ above + below の間を、当たり判定のある部品だけ探す。
-- 無ければ nil（警告は出さない）
function Ground.heightNear(x: number, z: number, y: number, above: number, below: number): number?
	local result =
		Ground.raycast(Vector3.new(x, y + above, z), Vector3.new(0, -(above + below), 0), Ground.excludedOf(), true)
	return if result then result.Position.Y else nil
end

-- 体の中心 position の足もと（真下の地面の位置）。足もとの半球の判定の原点と、その見た目の中心に使う。
-- 地面が見つからなければ体の中心から下げた位置（警告は出さない）
function Ground.ashimotoOf(position: Vector3): Vector3
	local y = Ground.heightNear(position.X, position.Z, position.Y, ASHIMOTO_UE, ASHIMOTO_SHITA)
	return Vector3.new(position.X, y or position.Y - ASHIMOTO_SAGE, position.Z)
end

-- Humanoid を持つモデルを、高さ y の近くの地面（heightNear）に足が付く高さで (x, z) に置く。
-- 足場を調べて高さが分かっている場所に立たせるときに使う（真上の屋根や柵の上に置かない）。地面が無ければ置かずに false
function Ground.placeCharacterNear(model: Model, x: number, z: number, y: number, above: number, below: number): boolean
	local groundY = Ground.heightNear(x, z, y, above, below)
	if not groundY then
		return false
	end
	placeOn(model, x, groundY, z)
	return true
end

-- (x, z) の真上から下へ並ぶ面（上から順に最大 count 個）。当たり判定のある部品だけ数え、当たった部品を外して次を探す。
-- 地形（Terrain）に当たったらそこで終わる
function Ground.surfacesAt(x: number, z: number, count: number): { RaycastResult }
	local excluded = Ground.excludedOf()
	local results: { RaycastResult } = {}
	for _ = 1, count do
		local result = Ground.raycast(Vector3.new(x, RAY_TOP, z), Vector3.new(0, -RAY_LENGTH, 0), excluded, true)
		if not result then
			break
		end
		table.insert(results, result)
		if result.Instance:IsA("Terrain") then
			break
		end
		table.insert(excluded, result.Instance)
	end
	return results
end

-- cframe と size の箱の中に、当たり判定のある部品が無いか。excludedOf の部品・キャラクター・地形と、ignore は数えない
function Ground.isClear(cframe: CFrame, size: Vector3, ignore: { Instance }?): boolean
	local excluded = Ground.excludedOf(ignore)
	table.insert(excluded, workspace.Terrain)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = excluded
	params.RespectCanCollide = true
	for _, part in workspace:GetPartBoundsInBox(cframe, size, params) do
		if not characterOf(part) then
			return false
		end
	end
	return true
end

return Ground
