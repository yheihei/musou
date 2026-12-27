--!strict
-- 型の見た目で使う Meshy のメッシュ（#549）。サーバーの KataMeshService が起動時に MeshPart を作って ReplicatedStorage の FOLDER に
-- 置き、クライアントの描き手は dogu.utsusu で写して使う（クライアントではメッシュを作らない）。
-- - mesh・texture: 上げた Model を Studio に入れて読んだ MeshId と ColorMap の ID
-- - 大きさは描く側が nagasa（メッシュの Y の長さ）からの倍率で決める
-- - hosei（省ける）: メッシュの元の向き（MeshPart のまま）を、決まりの向き「切っ先 +Y・柄尻 -Y・刃先 +X・刃の平らな面の法線 Z」へ
--   そろえる回転。元の向きのベクトル v は hosei * v で決まりの向きになり、描き手は MeshPart.CFrame を「決まりの向きで置きたい所の
--   CFrame」 * hosei にする。例: 元の切っ先が +Z・刃先が +X なら CFrame.Angles(-math.pi / 2, 0, 0)。回転だけで、位置は 0 にする
-- - nagasa（省ける）: hosei でそろえた後の Y の長さ（元の MeshSize のまま）。省くと描き手が MeshSize と hosei から測る
-- - mesh が KARI のものはまだ上げていない。サーバーは作らず、描き手は部品で代える

local KataMesh = {}

KataMesh.FOLDER = "KataMesh"

-- 骨 1 本。oya は親の骨の名前（省くと部品）、cf は元のメッシュの大きさで見た、親からの休息の置き方
export type Hone = { na: string, oya: string?, cf: CFrame }
-- hone は骨のあるメッシュの骨の並び（親が先）。KataMeshService が元の部品に付ける
export type Def = { mesh: string, texture: string, hosei: CFrame?, nagasa: number?, hone: { Hone }? }

-- まだ上げていないメッシュの仮の ID
KataMesh.KARI = "rbxassetid://0"

-- 瀬織の乱舞の大釘。頭が上（+Y）、先が下
KataMesh.KUGI = "Kugi"

-- アウンの巨人の一撃で跳ね上がる大岩（#552）
KataMesh.IWA = "Iwa"

-- 金鬼の金遁（#583）の、輪で地面から抜ける幅広の和包丁と、締めの大きな牛刀（KintonController）
KataMesh.HOCHO = "Hocho"
KataMesh.GYUTO = "Gyuto"

-- ネムの相棒のピヨチ（ひよこ）とウサピ（桃色の兎）（#598）。体の左右に浮いて付いてくる（client の Otomo。値は Config.luau の Otomo 節）。
-- 顔の向きは MeshPart の前（-Z）、頭が上（+Y）
KataMesh.PIYOCHI = "Piyochi"
KataMesh.USAPI = "Usapi"
-- シャオランの相棒のパンダのリーリー（#599）。ふだん走る骨のある姿、技の両手を広げた姿と、転がる技の丸まった姿。技の姿は大きさと
-- 潰れを変えるので、骨のない物を使う
KataMesh.RIRI_HONE = "RiriHone"
KataMesh.RIRI = "Riri"
KataMesh.RIRI_TAMA = "RiriTama"
-- シンラの右の肩の上に浮く鬼兜（#661）。前は -Z、炎が上（+Y）
KataMesh.ONI_KABUTO = "OniKabuto"

KataMesh.HYO = {
	-- 本人の Meshy（2026-12-23。元の絵は公式原画を添えて Codex で描いた 1 体ずつの絵）を 3,000 面へリメッシュし、Open Cloud の
	-- Model 126279767443265（ピヨチ）・111615226832611（ウサピ）として上げた
	[KataMesh.PIYOCHI] = { mesh = "rbxassetid://72793965345226", texture = "rbxassetid://104518925970356" },
	[KataMesh.USAPI] = { mesh = "rbxassetid://86050506298012", texture = "rbxassetid://108848633203503" },
	-- 同じ作り方（2026-12-24。#599）。Model 130937753011934（両手を広げた姿）・132940809253213（玉）
	-- 両手を広げた姿の絵は、首の布の左右に垂れた端を消して三角だけにした物（RIRI_HONE と同じ絵。本人 2026-12-24）
	[KataMesh.RIRI] = { mesh = "rbxassetid://134954720365268", texture = "rbxassetid://136358882552797" },
	[KataMesh.RIRI_TAMA] = { mesh = "rbxassetid://109509699791955", texture = "rbxassetid://137731911312312" },
	-- 両手を広げた姿と同じメッシュに、手元で骨と重みを付けた物（2026-12-24）。Model 129292075133470。L は体の左
	[KataMesh.RIRI_HONE] = {
		mesh = "rbxassetid://113755949019567",
		texture = "rbxassetid://136358882552797",
		hone = {
			{ na = "Koshi", cf = CFrame.new(0, -0.5207, 0) * CFrame.Angles(0, math.pi, 0) },
			{ na = "Atama", oya = "Koshi", cf = CFrame.new(0, 0.54, 0) },
			{ na = "UdeL", oya = "Koshi", cf = CFrame.new(0.42, 0.42, 0) },
			{ na = "UdeR", oya = "Koshi", cf = CFrame.new(-0.42, 0.42, 0) },
			{ na = "AshiL", oya = "Koshi", cf = CFrame.new(0.25, -0.08, 0) },
			{ na = "AshiR", oya = "Koshi", cf = CFrame.new(-0.25, -0.08, 0) },
		},
	},
	-- 本人の Meshy（2026-12-27。元の絵は公式原画を添えて Codex で描いた鬼兜だけの絵）を 3,000 面へリメッシュし、Model
	-- 76187418155955 として上げた
	[KataMesh.ONI_KABUTO] = { mesh = "rbxassetid://75957478334265", texture = "rbxassetid://85910688684248" },
	-- 本人の Meshy（2026-12-15）で作った古い和釘。600 面へリメッシュし、Open Cloud で Model 70760583150604 として上げた
	[KataMesh.KUGI] = { mesh = "rbxassetid://81790590618469", texture = "rbxassetid://132349445151905" },
	-- 本人の Meshy（2026-12-15）で作った、地面から剥がれた岩。600 面へリメッシュし、Model 118388102676966 として上げた
	[KataMesh.IWA] = { mesh = "rbxassetid://111429792566498", texture = "rbxassetid://101659285626958" },
	-- 本人の Meshy（2026-12-20。元の絵は Codex で描いた鍛造の包丁と牛刀）を 800 面へリメッシュし、GLB の頂点を「切っ先 +Y・刃先 +X・
	-- 面の法線 +Z」へ回してから Model 115562860586673（包丁）・98419520059252（牛刀）として上げた。取り込みで X と Z の符号が
	-- 逆になる（Meshy の木と同じ）ので、hosei は Y の周りに 180 度（12/20 に画面で、切っ先が上・刃先が +X を確かめた）
	[KataMesh.HOCHO] = {
		mesh = "rbxassetid://123037769011878",
		texture = "rbxassetid://76207440486077",
		hosei = CFrame.Angles(0, math.pi, 0),
		nagasa = 2.224,
	},
	[KataMesh.GYUTO] = {
		mesh = "rbxassetid://119920985825330",
		texture = "rbxassetid://137886117579484",
		hosei = CFrame.Angles(0, math.pi, 0),
		nagasa = 2.465,
	},
} :: { [string]: Def }

-- まだ上げていないメッシュか
function KataMesh.kariKa(def: Def): boolean
	return def.mesh == KataMesh.KARI
end

return KataMesh
