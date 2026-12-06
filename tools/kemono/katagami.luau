--!strict
-- 獣の体（#383 #384。狐火・管狐）の型紙（assets/karada/<ID>.rbxmx）を、Roblox に取り込んだモデルの書き出し（JSON）から組む。
-- build.luau（Lune の道具）と katagami.spec.luau が読む。型紙の決まりは src/shared/Karada.luau、動きは src/shared/Kemono.luau。
--
-- - 書き出しは、Meshy の GLB を取り込んだモデルを InsertService:LoadAsset で読み、骨を持つ MeshPart（Node1）のメッシュの ID・
--   SurfaceAppearance の ColorMap・大きさ・CFrame と、骨ごとの名前・親・CFrame（親から見た 12 の成分）を並べたもの
-- - 取り込んだモデルは 1 メートル = 1 スタッドで、縮める前の大きさのまま型紙にする（取り込み縮尺は 1 より大きい）。char1 は
--   骨を持つだけの仮の Part（透明・固定・当たりなし）で、向きは取り込んだ部品のまま、足もとを原点に置く
-- - メッシュ・テクスチャ（ColorMap）・取り込み縮尺・獣の体の印（動きの表の ID）は型紙の Attribute に書く

local roblox = require("@lune/roblox")

local Karada = require("../../src/shared/Karada")

local Instance, CFrame, Vector3 = roblox.Instance, roblox.CFrame, roblox.Vector3

local Katagami = {}

export type Hone = {
	name: string,
	parent: string,
	cframe: { number },
}

export type Buhin = {
	name: string,
	meshId: string,
	colorMap: string,
	size: { number },
	cframe: { number },
}

export type Dump = {
	bones: { Hone },
	meshparts: { Buhin },
}

-- 12 の成分（位置と回転の行列）の CFrame
local function cframeOf(c: { number }): any
	return CFrame.new(c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8], c[9], c[10], c[11], c[12])
end

-- 書き出し dump の骨を持つ部品（1 つだけ）
function Katagami.buhinOf(dump: Dump): Buhin
	assert(#dump.meshparts == 1, `骨を持つ部品が 1 つでない（{#dump.meshparts}）`)
	local buhin = dump.meshparts[1]
	assert(string.match(buhin.meshId, "^rbxassetid://%d+$"), `メッシュの ID が無い: {buhin.meshId}`)
	assert(string.match(buhin.colorMap, "^rbxassetid://%d+$"), `ColorMap が無い: {buhin.colorMap}`)
	return buhin
end

-- 書き出し dump の体を、高さ takasa（スタッド）にする取り込み縮尺
function Katagami.scaleOfTakasa(dump: Dump, takasa: number): number
	return takasa / Katagami.buhinOf(dump).size[2]
end

-- 書き出し dump の体を、前後の長さ nagasa（スタッド）にする取り込み縮尺
function Katagami.scaleOfNagasa(dump: Dump, nagasa: number): number
	return nagasa / Katagami.buhinOf(dump).size[3]
end

-- 書き出し dump から、獣の体 id の型紙（Model。親なし）を組む。scale は取り込み縮尺、返り値の 2 つ目は骨の数
function Katagami.build(dump: Dump, id: string, scale: number): (any, number)
	assert(scale > 0, `取り込み縮尺が {scale}`)
	local buhin = Katagami.buhinOf(dump)
	local model = Instance.new("Model")
	model.Name = id
	model:SetAttribute(Karada.MESH_ATTRIBUTE, buhin.meshId)
	model:SetAttribute(Karada.TEXTURE_ATTRIBUTE, buhin.colorMap)
	model:SetAttribute(Karada.SCALE_ATTRIBUTE, scale)
	model:SetAttribute(Karada.KEMONO_ATTRIBUTE, id)

	local size = Vector3.new(buhin.size[1], buhin.size[2], buhin.size[3])
	local muki = cframeOf(buhin.cframe)
	local holder = Instance.new("Part")
	holder.Name = Karada.PART
	holder.Size = size
	holder.CFrame = CFrame.new(0, size.Y / 2, 0) * (muki - muki.Position)
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanTouch = false
	holder.CanQuery = false
	holder.Transparency = 1
	holder.Parent = model
	model.PrimaryPart = holder

	-- 親を先に作るよう、親が作れた骨から順に作る（書き出しの並びは親が先とは限らない）
	local made: { [string]: any } = { [buhin.name] = holder }
	local nokori = table.clone(dump.bones)
	while #nokori > 0 do
		local susunda = false
		for index = #nokori, 1, -1 do
			local hone = nokori[index]
			local parent = made[hone.parent]
			if parent then
				assert(made[hone.name] == nil, `骨の名前が重なる: {hone.name}`)
				local bone = Instance.new("Bone")
				bone.Name = hone.name
				bone.CFrame = cframeOf(hone.cframe)
				bone.Parent = parent
				made[hone.name] = bone
				table.remove(nokori, index)
				susunda = true
			end
		end
		if not susunda then
			error(`親の無い骨がある: {nokori[1].name}（親 {nokori[1].parent}）`)
		end
	end
	return model, #dump.bones
end

-- 型紙を rbxmx（XML）の文字列にする
function Katagami.serialize(model: any): string
	return roblox.serializeModel({ model }, true)
end

return Katagami
