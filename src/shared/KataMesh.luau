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

KataMesh.HYO = {
	-- 本人の Meshy（2026-12-15）で作った古い和釘。600 面へリメッシュし、Open Cloud で Model 70760583150604 として上げた
	[KataMesh.KUGI] = { mesh = "rbxassetid://81790590618469", texture = "rbxassetid://132349445151905" },
} :: { [string]: Def }

return KataMesh
