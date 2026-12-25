--!strict
-- 忍者が煙とともに現れる・消える時の煙の合図（#76。見た目は #632 で灰色の玉から筆の煙の絵へ）。サーバーの Combat/Vfx.luau の smoke
-- （個体の出入り・影分身・変わり身）と、イベントシーンの役者が煙に消える手順（#590。クライアントの EventSceneController）が、
-- 同じ口で出す。ここは場所を書いた空の Model を置くだけで、煙はクライアントの KemuriController が自分の画面に描く
-- （前は玉 6 個の大きさと透明度を、サーバーが毎フレーム動かして全員へ送っていた）。当たり判定は持たない。
-- Roblox の API を使うので、Lune のテストからは読まない

local Debris = game:GetService("Debris")

local KemuriDama = {}

-- 煙の色（ほかの煙の見た目も同じ色で出す）
KemuriDama.IRO = Color3.fromRGB(215, 215, 222)
-- 合図の Model のタグと、煙の真ん中の位置を書く Attribute
KemuriDama.TAG = "KemuriDama"
KemuriDama.ICHI_ATTRIBUTE = "Ichi"
-- 合図を残す秒（すぐ消すと、送るのが詰まったサーバーではクライアントへ届く前に消える）
local NOKORU = 1

-- position（体の中ほど）の周りに煙を出す。parent を省くと workspace の直下
function KemuriDama.dasu(position: Vector3, parent: Instance?)
	local model = Instance.new("Model")
	model.Name = KemuriDama.TAG
	model:SetAttribute(KemuriDama.ICHI_ATTRIBUTE, position)
	model:AddTag(KemuriDama.TAG)
	model.Parent = parent or workspace
	Debris:AddItem(model, NOKORU)
end

return KemuriDama
