--!strict
-- 骨の体の骨を物理を進める前（PreSimulation。Animator が Transform を書いた後）に書き換える計算。Transform は複製されないので、書くのは
-- 全員の画面のコントローラー。腕を向ける向きは骨の長さの向き（+Y）

local HoneKaki = {}

-- 骨の長さの向き（+Y）を、world の向き direction へ向ける Transform。base は Transform を掛ける前の骨の world の CFrame
function HoneKaki.mukeru(base: CFrame, direction: Vector3): CFrame
	local d = base:VectorToObjectSpace(direction).Unit
	local axis = Vector3.new(d.Z, 0, -d.X)
	local length = axis.Magnitude
	if length < 1e-4 then
		return CFrame.identity
	end
	return CFrame.fromAxisAngle(axis / length, math.atan2(length, d.Y))
end

-- 骨を world の回転 kaiten の分だけ回す。oya は親の骨の world の CFrame。回した後の骨の world の CFrame を返す
function HoneKaki.mawasu(hone: Bone, oya: CFrame, kaiten: CFrame): CFrame
	local base = oya * hone.CFrame
	hone.Transform = base.Rotation:Inverse() * kaiten * base.Rotation * hone.Transform
	return base * hone.Transform
end

-- world の向き kara を向き he へ向ける world の回転。kara と he は単位ベクトル
function HoneKaki.mukeruKaiten(kara: Vector3, he: Vector3): CFrame
	local jiku = kara:Cross(he)
	local length = jiku.Magnitude
	if length < 1e-4 then
		return CFrame.identity
	end
	return CFrame.fromAxisAngle(jiku / length, math.atan2(length, kara:Dot(he)))
end

return HoneKaki
