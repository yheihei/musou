--!strict
-- 型の見た目で使う Meshy のメッシュ（#549）。サーバーの KataMeshService が起動時に MeshPart を作って ReplicatedStorage の FOLDER に
-- 置き、クライアントの描き手は dogu.utsusu で写して使う（クライアントではメッシュを作らない）。
-- - mesh・texture: 上げた Model を Studio に入れて読んだ MeshId と ColorMap の ID
-- - 大きさは描く側が nagasa（メッシュの Y の長さ）からの倍率で決める

local KataMesh = {}

KataMesh.FOLDER = "KataMesh"

export type Def = { mesh: string, texture: string }

-- 瀬織の乱舞の大釘。頭が上（+Y）、先が下
KataMesh.KUGI = "Kugi"

-- アウンの巨人の一撃で跳ね上がる大岩（#552）
KataMesh.IWA = "Iwa"

KataMesh.HYO = {
	-- 本人の Meshy（2026-12-15）で作った古い和釘。600 面へリメッシュし、Open Cloud で Model 70760583150604 として上げた
	[KataMesh.KUGI] = { mesh = "rbxassetid://81790590618469", texture = "rbxassetid://132349445151905" },
	-- 本人の Meshy（2026-12-15）で作った、地面から剥がれた岩。600 面へリメッシュし、Model 118388102676966 として上げた
	[KataMesh.IWA] = { mesh = "rbxassetid://111429792566498", texture = "rbxassetid://101659285626958" },
} :: { [string]: Def }

return KataMesh
