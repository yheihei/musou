--!strict
-- 伊賀第1ステージの 11 拠点に和風の蔵を 1 棟ずつ、プレースの Workspace.Stages.Iga1.Kura に置く道具（#184）。
-- ゲームには入らない（Rojo の同期の外）。中身をそのまま流して使う。Lune の検査（iga1_kura.spec.luau）からも読む。
--
-- 蔵は見た目だけ。全部品を Anchored にし、CanCollide・CanTouch・CanQuery を切る（受け入れ条件の「蔵に引っかからない移動」と、
-- 敵が直線の MoveTo で動くので、当たる建物があると押し付けて止まるため）。戸の部品の名前は To にそろえる（イベントシーンで開ける）
--
-- 使い方
-- - 編集中のプレースに置くとき: Studio の execute_luau（Edit）かコマンドバーで流す。Team Create のプレースでは、そのままクラウドの保存に乗る
-- - 保存せずに試すとき: TAMESHI を true にし、テストプレイのサーバーで流す（止めれば消える）
--
-- 置き場所（座標は iga1_kari.luau と同じ。X は区画の中心 x 3000 から東、Z はワールドの Z のまま。北は -Z）
-- - 拠点の目印（Mejirushi.Kyoten）の内寸の四隅のうち、道（Tsunagari の線と、出撃・退避地点から拠点へ入る線）から一番遠い角
-- - 戸は拠点の中心の側（南か北）を向く。柵の内の旗・木箱・俵（KariSenjo と Keshiki の部品）と半端に重なる角は選ばない。
--   胴の中にすっかり隠れる低い物（木箱・俵）は重なってよい
--
-- 失敗しても前の状態を失わない進め方
-- 1. 何も変えずに確かめる: プレース ID、編集中か（テストプレイ中は TAMESHI のときだけ）、区画・床・目印、前に置いた物の印、
--    置ける角があるか、各棟の足元を Raycast して床があるか
-- 2. 新しい物を区画の外（親なし）で組む
-- 3. 前に置いた Kura を ServerStorage.Iga1KuraHokan へ移し（消さない）、新しい物を置く。途中で失敗したら元の場所へ戻す
-- - MODE を "check" にすると 1 と 2 だけをして何も変えない
-- - MODE を "remove" にすると、Kura を ServerStorage.Iga1KuraHokan へ移すだけにする（消さない）
-- - 床（Floor）・目印（Mejirushi）・仮版の装飾（KariSenjo）・景色（Keshiki）には触れない

-- 流す人が変える値
local MODE: "place" | "check" | "remove" = "place"
-- テストプレイのサーバーで保存せずに試すときだけ true にする（編集中に true のままだと止まる）
local TAMESHI = false

-- Lune の検査から読むときは game が無いので、Roblox の型と Instance を @lune/roblox から借りる
local roblox = if game == nil then (require :: any)("@lune/roblox") else nil
local Instance = if roblox then roblox.Instance else Instance
local Vector3 = if roblox then roblox.Vector3 else Vector3
local CFrame = if roblox then roblox.CFrame else CFrame
local Color3 = if roblox then roblox.Color3 else Color3
local Enum = if roblox then roblox.Enum else Enum

local Iga1Kura = {}

Iga1Kura.PLACE_ID = 115094692564083
Iga1Kura.VERSION = "2026-11-10.1"

local KUKAKU = "Iga1"
local FOLDER = "Kura"
local MARK = "Iga1Kura"
local KAI = "Iga1KuraKai"
local KAZU = "Iga1KuraKazu"
local HOKAN = "Iga1KuraHokan"
local CENTER_X = 3000

Iga1Kura.KYOTEN_KAZU = 11
Iga1Kura.TSUNAGARI_KAZU = 13
Iga1Kura.BUHIN_MAX = 15

-- 蔵の形（スタッド）。胴の外へ軒が NOKI_DE、妻（前後）へ TSUMA_DE だけ出る
local DO_HABA = 12 -- 胴の東西の幅
local DO_OKU = 14 -- 胴の前後の奥行き
local NOKI_DE = 1.5
local TSUMA_DE = 1
local NOKI_TAKASA = 10 -- 軒の高さ
local YANE_TAKASA = 5.5 -- 軒から棟まで
local KOSHI_TAKASA = 2.8 -- 黒い腰板の高さ
local KOSHI_DE = 0.25 -- 腰板が胴より出る分
local SHIZUMI = 0.6 -- 足元を地面に沈める深さ（少しの傾きで浮かないように）
local TO_HABA = 5
local TO_TAKASA = 7.4
local TO_ATSUSA = 0.9
local WAKU_FUTOSA = 0.8 -- 戸の枠の太さ
local TSUMA_ATSUSA = 0.2 -- 妻の白い面の厚み
local TSUMA_WARI = 0.75 -- 屋根の三角に対する、妻の白い三角の大きさ
local TSUMA_SHITA = 0.15 -- 妻の白い三角の下の黒い見切り（屋根の高さに対する割合）
local HISASHI_OKU = 1.4
local HISASHI_TAKASA = 1.2

-- 軒まで含めた東西・南北の大きさ（戸は南北のどちらかを向くので、この形は向きで変わらない）
Iga1Kura.HABA = DO_HABA + NOKI_DE * 2
Iga1Kura.OKU = DO_OKU + NOKI_DE * 2

-- 置き場所の決まり
Iga1Kura.SUMI_YOYU = 5 -- 内寸の縁から蔵の外形までの距離（四隅の旗の竿は縁から 4）
Iga1Kura.CHUSHIN_HANARE = 25 -- 拠点の中心（旗・ラベル）から蔵の外形まで、これ以上
Iga1Kura.MICHI_HANARE = 16 -- 道の線から蔵の外形まで、これ以上
Iga1Kura.MONO_YOYU = 0.5 -- 柵の内の物の外に置くときの隙間
local HIRATA_MAX = 0.5 -- これより薄い部品（広場と道の板）は物に数えない
local JIMEN_SA_MAX = 1.5 -- 1 棟の足元の高さの差の上限

local IRO = {
	Shikkui = Color3.fromRGB(236, 232, 222),
	Koshi = Color3.fromRGB(38, 36, 34),
	Kawara = Color3.fromRGB(44, 46, 52),
	To = Color3.fromRGB(92, 62, 38),
	Waku = Color3.fromRGB(46, 38, 32),
	Mado = Color3.fromRGB(24, 22, 22),
}

export type Point = { x: number, z: number }
export type Kyoten = { id: string, x: number, z: number, sizeX: number, sizeZ: number }
export type Tsunagari = { kyotenA: string, kyotenB: string, keiyuten: { Point } }
export type Rect = { minX: number, maxX: number, minZ: number, maxZ: number }
-- 柵の内にある物（区画のローカル座標の外形と、地面からの高さ）
export type Mono = { minX: number, maxX: number, minZ: number, maxZ: number, takasa: number }
-- 置く蔵。muki は戸の向き（"N" は北、"S" は南）
export type Haichi = { id: string, x: number, z: number, muki: "N" | "S", michi: number }

export type Env = {
	placeId: number,
	isRunning: boolean,
	workspace: Instance,
	serverStorage: Instance,
	-- ワールドの (x, z) の地面の高さ（床か地形）。無ければ nil
	jimen: (floor: BasePart, x: number, z: number) -> number?,
	now: () -> string,
	-- 検査用。置き換えの段の名前（"afterBackup"・"afterParent"）で呼ぶ
	hook: ((name: string) -> ())?,
}

----------------------------------------------------------------------------------------------------------------------
-- 配置の計算（Roblox に依存しない）

function Iga1Kura.sotoOf(x: number, z: number): Rect
	return {
		minX = x - Iga1Kura.HABA / 2,
		maxX = x + Iga1Kura.HABA / 2,
		minZ = z - Iga1Kura.OKU / 2,
		maxZ = z + Iga1Kura.OKU / 2,
	}
end

local function doOf(x: number, z: number): Rect
	return { minX = x - DO_HABA / 2, maxX = x + DO_HABA / 2, minZ = z - DO_OKU / 2, maxZ = z + DO_OKU / 2 }
end

local function tenRect(r: Rect, x: number, z: number): number
	local dx = math.max(r.minX - x, 0, x - r.maxX)
	local dz = math.max(r.minZ - z, 0, z - r.maxZ)
	return math.sqrt(dx * dx + dz * dz)
end

local function tenSen(x: number, z: number, a: Point, b: Point): number
	local dx, dz = b.x - a.x, b.z - a.z
	local length2 = dx * dx + dz * dz
	local t = if length2 > 0 then math.clamp(((x - a.x) * dx + (z - a.z) * dz) / length2, 0, 1) else 0
	local px, pz = a.x + dx * t - x, a.z + dz * t - z
	return math.sqrt(px * px + pz * pz)
end

-- 線分 a → b が四角を通るか
local function tooru(r: Rect, a: Point, b: Point): boolean
	local t0, t1 = 0, 1
	for _, axis in { { a.x, b.x, r.minX, r.maxX }, { a.z, b.z, r.minZ, r.maxZ } } do
		local p, d, lo, hi = axis[1], axis[2] - axis[1], axis[3], axis[4]
		if math.abs(d) < 1e-9 then
			if p < lo or p > hi then
				return false
			end
		else
			local u, v = (lo - p) / d, (hi - p) / d
			if u > v then
				u, v = v, u
			end
			t0, t1 = math.max(t0, u), math.min(t1, v)
			if t0 > t1 then
				return false
			end
		end
	end
	return true
end

-- 四角と折れ線の距離（重なれば 0）
function Iga1Kura.kyoriSen(r: Rect, sen: { Point }): number
	local best = math.huge
	for index = 1, #sen - 1 do
		local a, b = sen[index], sen[index + 1]
		if tooru(r, a, b) then
			return 0
		end
		best = math.min(best, tenRect(r, a.x, a.z), tenRect(r, b.x, b.z))
		for _, c in { { r.minX, r.minZ }, { r.maxX, r.minZ }, { r.maxX, r.maxZ }, { r.minX, r.maxZ } } do
			best = math.min(best, tenSen(c[1], c[2], a, b))
		end
	end
	return best
end

-- 道の線の一覧。つながりは拠点の中心から経由点を通って相手の中心まで。
-- 出撃・退避の地点は、地点から一番近い拠点の縁を通って中心まで（本陣の南の縁と南西・南東の角へ通路がつながる）
function Iga1Kura.senOf(kyoten: { Kyoten }, tsunagari: { Tsunagari }, chiten: { Point }): ({ { Point } }, { string })
	local byId: { [string]: Kyoten } = {}
	for _, item in kyoten do
		byId[item.id] = item
	end
	local result: { { Point } } = {}
	local problems: { string } = {}
	for _, route in tsunagari do
		local a, b = byId[route.kyotenA], byId[route.kyotenB]
		if not a or not b then
			table.insert(problems, `つながり {route.kyotenA}-{route.kyotenB} の拠点の目印が無い`)
			continue
		end
		local points: { Point } = { { x = a.x, z = a.z } }
		for _, point in route.keiyuten do
			table.insert(points, point)
		end
		table.insert(points, { x = b.x, z = b.z })
		table.insert(result, points)
	end
	for _, point in chiten do
		local nearest: Kyoten? = nil
		local nearestDistance = math.huge
		for _, item in kyoten do
			local d = tenRect({
				minX = item.x - item.sizeX / 2,
				maxX = item.x + item.sizeX / 2,
				minZ = item.z - item.sizeZ / 2,
				maxZ = item.z + item.sizeZ / 2,
			}, point.x, point.z)
			if d < nearestDistance then
				nearest, nearestDistance = item, d
			end
		end
		if nearest then
			local edge = {
				x = math.clamp(point.x, nearest.x - nearest.sizeX / 2, nearest.x + nearest.sizeX / 2),
				z = math.clamp(point.z, nearest.z - nearest.sizeZ / 2, nearest.z + nearest.sizeZ / 2),
			}
			table.insert(result, { { x = point.x, z = point.z }, edge, { x = nearest.x, z = nearest.z } })
		end
	end
	return result, problems
end

-- 蔵と物の重なりの判定。"soto" は蔵の外（隙間あり）、"naka" は胴の中に隠れる、"kasanari" は半端に重なる
function Iga1Kura.hantei(x: number, z: number, mono: Mono): "soto" | "naka" | "kasanari"
	local soto = Iga1Kura.sotoOf(x, z)
	local yoyu = Iga1Kura.MONO_YOYU
	if
		mono.maxX + yoyu <= soto.minX
		or mono.minX - yoyu >= soto.maxX
		or mono.maxZ + yoyu <= soto.minZ
		or mono.minZ - yoyu >= soto.maxZ
	then
		return "soto"
	end
	local d = doOf(x, z)
	if
		mono.minX >= d.minX
		and mono.maxX <= d.maxX
		and mono.minZ >= d.minZ
		and mono.maxZ <= d.maxZ
		and mono.takasa <= NOKI_TAKASA
	then
		return "naka"
	end
	return "kasanari"
end

-- 拠点ごとに置く角を決める。道から一番遠い角で、中心・道・物の決まりをすべて満たすもの
function Iga1Kura.haichiOf(kyoten: { Kyoten }, sen: { { Point } }, mono: { Mono }): ({ Haichi }, { string })
	local result: { Haichi } = {}
	local problems: { string } = {}
	local yoyu = Iga1Kura.SUMI_YOYU
	for _, item in kyoten do
		local best: Haichi? = nil
		local riyu: { string } = {}
		for _, c in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
			local x = item.x + c[1] * (item.sizeX / 2 - yoyu - Iga1Kura.HABA / 2)
			local z = item.z + c[2] * (item.sizeZ / 2 - yoyu - Iga1Kura.OKU / 2)
			local soto = Iga1Kura.sotoOf(x, z)
			local chushin = tenRect(soto, item.x, item.z)
			local michi = math.huge
			for _, line in sen do
				michi = math.min(michi, Iga1Kura.kyoriSen(soto, line))
			end
			local kasanari = 0
			for _, m in mono do
				if Iga1Kura.hantei(x, z, m) == "kasanari" then
					kasanari += 1
				end
			end
			local corner = `({c[1]},{c[2]})`
			if chushin < Iga1Kura.CHUSHIN_HANARE then
				table.insert(riyu, `{corner} 中心まで {chushin}`)
			elseif michi < Iga1Kura.MICHI_HANARE then
				table.insert(riyu, `{corner} 道まで {math.floor(michi * 10) / 10}`)
			elseif kasanari > 0 then
				table.insert(riyu, `{corner} 物と重なる {kasanari}`)
			elseif not best or michi > best.michi + 1e-6 then
				best = { id = item.id, x = x, z = z, muki = if c[2] < 0 then "S" else "N", michi = michi }
			end
		end
		if best then
			table.insert(result, best)
		else
			table.insert(problems, `拠点 {item.id} に置ける角が無い: {table.concat(riyu, "、")}`)
		end
	end
	return result, problems
end

----------------------------------------------------------------------------------------------------------------------
-- 組み立て

local function buhin(
	model: Instance,
	className: string,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: any
)
	local part = Instance.new(className) :: any
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = model
end

-- 蔵を 1 棟組む（親なし）。原点は足元の中心で、ローカルの -Z が戸の向き
function Iga1Kura.build(item: Haichi, jimenY: number): Model
	local model = Instance.new("Model")
	model.Name = item.id
	pcall(function()
		(model :: any).ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	end)
	local base = CFrame.new(CENTER_X + item.x, jimenY, item.z)
		* (if item.muki == "S" then CFrame.Angles(0, math.pi, 0) else CFrame.new())
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
	local hanOku = DO_OKU / 2
	local kata = DO_HABA / 2 + NOKI_DE -- 棟から軒先までの水平の長さ

	-- 胴と腰板
	local koshiY = (KOSHI_TAKASA - SHIZUMI) / 2
	buhin(
		model,
		"Part",
		"Koshi",
		Vector3.new(DO_HABA + KOSHI_DE * 2, KOSHI_TAKASA + SHIZUMI, DO_OKU + KOSHI_DE * 2),
		at(0, koshiY, 0),
		IRO.Koshi,
		Enum.Material.WoodPlanks
	)
	buhin(
		model,
		"Part",
		"Do",
		Vector3.new(DO_HABA, NOKI_TAKASA - KOSHI_TAKASA, DO_OKU),
		at(0, (NOKI_TAKASA + KOSHI_TAKASA) / 2, 0),
		IRO.Shikkui,
		Enum.Material.Plaster
	)

	-- 切妻の屋根。WedgePart の高い辺はローカルの +Z の上にある。右の半分は +Z を棟（-X）へ、左の半分は +X へ向ける
	local yaneSize = Vector3.new(DO_OKU + TSUMA_DE * 2, YANE_TAKASA, kata)
	local yaneY = NOKI_TAKASA + YANE_TAKASA / 2
	for _, side in { 1, -1 } do
		buhin(
			model,
			"WedgePart",
			if side == 1 then "YaneMigi" else "YaneHidari",
			yaneSize,
			at(side * kata / 2, yaneY, 0) * CFrame.Angles(0, -side * math.pi / 2, 0),
			IRO.Kawara,
			Enum.Material.Slate
		)
	end
	buhin(
		model,
		"Part",
		"Mune",
		Vector3.new(1, 0.7, DO_OKU + TSUMA_DE * 2 + 0.6),
		at(0, NOKI_TAKASA + YANE_TAKASA + 0.1, 0),
		IRO.Kawara,
		Enum.Material.Slate
	)

	-- 妻の白い三角（前と後ろ）。屋根の黒い三角の上に一回り小さく重ねる
	local tsumaYoko = kata * TSUMA_WARI
	local tsumaTate = YANE_TAKASA * TSUMA_WARI
	local tsumaY = NOKI_TAKASA + YANE_TAKASA * TSUMA_SHITA + tsumaTate / 2
	local tsumaZ = hanOku + TSUMA_DE + TSUMA_ATSUSA / 2
	for index, front in { -1, 1 } do
		for _, side in { 1, -1 } do
			buhin(
				model,
				"WedgePart",
				`Tsuma{index}{if side == 1 then "Migi" else "Hidari"}`,
				Vector3.new(TSUMA_ATSUSA, tsumaTate, tsumaYoko),
				at(side * tsumaYoko / 2, tsumaY, front * tsumaZ) * CFrame.Angles(0, -side * math.pi / 2, 0),
				IRO.Shikkui,
				Enum.Material.Plaster
			)
		end
	end
	buhin(
		model,
		"Part",
		"Mado",
		Vector3.new(2, 1.6, 0.2),
		at(0, NOKI_TAKASA + YANE_TAKASA * 0.42, -(tsumaZ + TSUMA_ATSUSA)),
		IRO.Mado,
		Enum.Material.SmoothPlastic
	)

	-- 厚い木の戸と枠、小さな庇
	buhin(
		model,
		"Part",
		"To",
		Vector3.new(TO_HABA, TO_TAKASA + 0.2, TO_ATSUSA),
		at(0, (TO_TAKASA - 0.2) / 2, -(hanOku + TO_ATSUSA / 2)),
		IRO.To,
		Enum.Material.WoodPlanks
	)
	local wakuOku = TO_ATSUSA + 0.3
	local wakuZ = -(hanOku + wakuOku / 2)
	for _, side in { 1, -1 } do
		buhin(
			model,
			"Part",
			if side == 1 then "WakuMigi" else "WakuHidari",
			Vector3.new(WAKU_FUTOSA, TO_TAKASA + WAKU_FUTOSA, wakuOku),
			at(side * (TO_HABA + WAKU_FUTOSA) / 2, (TO_TAKASA + WAKU_FUTOSA) / 2, wakuZ),
			IRO.Waku,
			Enum.Material.Wood
		)
	end
	buhin(
		model,
		"Part",
		"WakuUe",
		Vector3.new(TO_HABA + WAKU_FUTOSA * 2, WAKU_FUTOSA, wakuOku),
		at(0, TO_TAKASA + WAKU_FUTOSA / 2, wakuZ),
		IRO.Waku,
		Enum.Material.Wood
	)
	buhin(
		model,
		"WedgePart",
		"Hisashi",
		Vector3.new(TO_HABA + 3, HISASHI_TAKASA, HISASHI_OKU),
		at(0, TO_TAKASA + WAKU_FUTOSA + HISASHI_TAKASA / 2, -(hanOku + HISASHI_OKU / 2)),
		IRO.Kawara,
		Enum.Material.Slate
	)
	return model
end

----------------------------------------------------------------------------------------------------------------------
-- 流す（Studio と、Lune の検査の作り物の区画）

type Site = {
	kukaku: Instance,
	floor: BasePart,
	floorTop: number,
	kyoten: { Kyoten },
	tsunagari: { Tsunagari },
	chiten: { Point },
}

local function siteOf(env: Env): (Site?, string?)
	local stages = env.workspace:FindFirstChild("Stages")
	local kukaku = stages and stages:FindFirstChild(KUKAKU)
	local mejirushi = kukaku and kukaku:FindFirstChild("Mejirushi")
	local floor = kukaku and kukaku:FindFirstChild("Floor")
	if not (kukaku and mejirushi and floor and floor:IsA("BasePart")) then
		return nil, `Workspace.Stages.{KUKAKU} の Mejirushi か Floor が無い`
	end
	local kyoten: { Kyoten } = {}
	local kyotenFolder = mejirushi:FindFirstChild("Kyoten")
	for _, part in if kyotenFolder then kyotenFolder:GetChildren() else {} do
		if part:IsA("BasePart") then
			local right = part.CFrame.RightVector
			if math.abs(right.X) < 0.999 and math.abs(right.Z) < 0.999 then
				return nil, `拠点の目印 {part.Name} が東西南北の向きでない`
			end
			local p = part.CFrame.Position
			table.insert(
				kyoten,
				{ id = part.Name, x = p.X - CENTER_X, z = p.Z, sizeX = part.Size.X, sizeZ = part.Size.Z }
			)
		end
	end
	table.sort(kyoten, function(a, b)
		return a.id < b.id
	end)
	if #kyoten ~= Iga1Kura.KYOTEN_KAZU then
		return nil, `拠点の目印が {#kyoten}（{Iga1Kura.KYOTEN_KAZU} のはず）`
	end
	local tsunagari: { Tsunagari } = {}
	local tsunagariFolder = mejirushi:FindFirstChild("Tsunagari")
	for _, route in if tsunagariFolder then tsunagariFolder:GetChildren() else {} do
		local a, b = route:GetAttribute("KyotenA"), route:GetAttribute("KyotenB")
		if type(a) == "string" and type(b) == "string" then
			local points: { { index: number, x: number, z: number } } = {}
			for _, child in route:GetChildren() do
				local index = tonumber(child.Name)
				if index and child:IsA("BasePart") then
					local p = child.CFrame.Position
					table.insert(points, { index = index, x = p.X - CENTER_X, z = p.Z })
				end
			end
			table.sort(points, function(p, q)
				return p.index < q.index
			end)
			local keiyuten: { Point } = {}
			for _, point in points do
				table.insert(keiyuten, { x = point.x, z = point.z })
			end
			table.insert(tsunagari, { kyotenA = a, kyotenB = b, keiyuten = keiyuten })
		end
	end
	if #tsunagari ~= Iga1Kura.TSUNAGARI_KAZU then
		return nil, `つながりの目印が {#tsunagari}（{Iga1Kura.TSUNAGARI_KAZU} のはず）`
	end
	local chiten: { Point } = {}
	for _, folderName in { "ShutsugekiChiten", "TaihiChiten" } do
		local folder = mejirushi:FindFirstChild(folderName)
		for _, part in if folder then folder:GetChildren() else {} do
			if part:IsA("BasePart") then
				local p = part.CFrame.Position
				table.insert(chiten, { x = p.X - CENTER_X, z = p.Z })
			end
		end
	end
	local floorPart = floor :: BasePart
	return {
		kukaku = kukaku :: Instance,
		floor = floorPart,
		floorTop = floorPart.CFrame.Position.Y + floorPart.Size.Y / 2,
		kyoten = kyoten,
		tsunagari = tsunagari,
		chiten = chiten,
	},
		nil
end

-- 景色と仮版の装飾の部品から、拠点の中にある物の外形を集める（薄い板と見えない部品は数えない）
function Iga1Kura.monoOf(roots: { Instance }, kyoten: { Kyoten }, floorTop: number): { Mono }
	local result: { Mono } = {}
	for _, root in roots do
		for _, d in root:GetDescendants() do
			if not d:IsA("BasePart") then
				continue
			end
			local part = d :: BasePart
			if part.Size.Y < HIRATA_MAX or part.Transparency >= 1 then
				continue
			end
			local cf, size = part.CFrame, part.Size
			local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
			local hx = (math.abs(r.X) * size.X + math.abs(u.X) * size.Y + math.abs(l.X) * size.Z) / 2
			local hy = (math.abs(r.Y) * size.X + math.abs(u.Y) * size.Y + math.abs(l.Y) * size.Z) / 2
			local hz = (math.abs(r.Z) * size.X + math.abs(u.Z) * size.Y + math.abs(l.Z) * size.Z) / 2
			local x, z = cf.Position.X - CENTER_X, cf.Position.Z
			for _, item in kyoten do
				if math.abs(x - item.x) <= item.sizeX / 2 and math.abs(z - item.z) <= item.sizeZ / 2 then
					table.insert(result, {
						minX = x - hx,
						maxX = x + hx,
						minZ = z - hz,
						maxZ = z + hz,
						takasa = cf.Position.Y + hy - floorTop,
					})
					break
				end
			end
		end
	end
	return result
end

-- 足元の中心と四隅の高さを読み、一番低い所を地面にする。床が無い・高さがそろわないときは nil と理由
local function jimenOf(env: Env, site: Site, item: Haichi): (number?, string?)
	local d = doOf(item.x, item.z)
	local lowest, highest = math.huge, -math.huge
	for _, p in { { item.x, item.z }, { d.minX, d.minZ }, { d.maxX, d.minZ }, { d.maxX, d.maxZ }, { d.minX, d.maxZ } } do
		local y = env.jimen(site.floor, CENTER_X + p[1], p[2])
		if y == nil then
			return nil, `{item.id} の足元 ({p[1]}, {p[2]}) に床が無い`
		end
		lowest, highest = math.min(lowest, y), math.max(highest, y)
	end
	if highest - lowest > JIMEN_SA_MAX then
		return nil, `{item.id} の足元の高さの差が {highest - lowest}`
	end
	return lowest, nil
end

local function hokanOf(env: Env): (Instance, boolean)
	local folder = env.serverStorage:FindFirstChild(HOKAN)
	if folder then
		return folder, false
	end
	local created = Instance.new("Folder")
	created.Name = HOKAN
	created.Parent = env.serverStorage
	return created, true
end

function Iga1Kura.run(env: Env, mode: string, tameshi: boolean): string
	local lines = { `[Iga1Kura] 版 {Iga1Kura.VERSION}、MODE {mode}{if tameshi then "（TAMESHI）" else ""}` }
	local function stop(message: string): string
		table.insert(lines, `止めた: {message}`)
		return table.concat(lines, "\n")
	end
	if mode ~= "place" and mode ~= "check" and mode ~= "remove" then
		return stop(`MODE が {mode}（"place"・"check"・"remove" のどれか）`)
	end
	if env.placeId ~= Iga1Kura.PLACE_ID then
		return stop(`プレース ID が {env.placeId}（{Iga1Kura.PLACE_ID} のはず）`)
	end
	if env.isRunning and not tameshi then
		return stop(
			"テストプレイ中。編集中のプレースで流すか、保存せずに試すなら TAMESHI を true にする"
		)
	end
	if not env.isRunning and tameshi then
		return stop(
			"TAMESHI が true のまま編集中のプレースで流している（置くと保存される）"
		)
	end
	local site, problem = siteOf(env)
	if not site then
		return stop(problem or "区画が読めない")
	end
	local old = site.kukaku:FindFirstChild(FOLDER)
	if old and old:GetAttribute(MARK) == nil then
		return stop(`{FOLDER} がこの道具の印なしである（手で置いた物を上書きしない）`)
	end
	local stamp = env.now()

	if mode == "remove" then
		if not old then
			table.insert(lines, `{FOLDER} は無い（何も変えていない）`)
			return table.concat(lines, "\n")
		end
		local backup = Instance.new("Folder")
		backup.Name = stamp
		backup.Parent = (hokanOf(env))
		old.Parent = backup
		table.insert(lines, `{FOLDER} を ServerStorage.{HOKAN}.{stamp} へ移した`)
		return table.concat(lines, "\n")
	end

	-- 何も変えずに確かめる
	local sen, senProblems = Iga1Kura.senOf(site.kyoten, site.tsunagari, site.chiten)
	if #senProblems > 0 then
		return stop(table.concat(senProblems, " / "))
	end
	local roots: { Instance } = {}
	for _, name in { "Keshiki", "KariSenjo" } do
		local root = site.kukaku:FindFirstChild(name)
		if root then
			table.insert(roots, root)
		end
	end
	local mono = Iga1Kura.monoOf(roots, site.kyoten, site.floorTop)
	local haichi, haichiProblems = Iga1Kura.haichiOf(site.kyoten, sen, mono)
	if #haichiProblems > 0 then
		return stop(table.concat(haichiProblems, " / "))
	end

	-- 地面を読み、区画の外で組む
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	folder:SetAttribute(MARK, Iga1Kura.VERSION)
	folder:SetAttribute(KAI, stamp)
	local parts = 0
	for _, item in haichi do
		local y, why = jimenOf(env, site, item)
		if y == nil then
			folder:Destroy()
			return stop(why or "地面が読めない")
		end
		local model = Iga1Kura.build(item, y)
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
			end
		end
		model.Parent = folder
		table.insert(
			lines,
			`{item.id}: ({item.x}, {item.z}) 戸 {item.muki} 地面 {y} 道まで {math.floor(item.michi * 10) / 10}`
		)
	end
	folder:SetAttribute(KAZU, parts)
	table.insert(lines, `物 {#mono}、蔵 {#haichi}、部品 {parts}`)
	if mode == "check" then
		folder:Destroy()
		table.insert(lines, "確かめただけ（何も変えていない）")
		return table.concat(lines, "\n")
	end

	-- 置き換える。途中で失敗したら元へ戻す
	local hokan: Instance? = nil
	local hokanCreated = false
	local backup: Instance? = nil
	local ok, err = pcall(function()
		if old then
			hokan, hokanCreated = hokanOf(env)
			local moved = Instance.new("Folder")
			moved.Name = stamp
			moved.Parent = hokan
			backup = moved
			old.Parent = moved
		end
		if env.hook then
			env.hook("afterBackup")
		end
		folder.Parent = site.kukaku
		if env.hook then
			env.hook("afterParent")
		end
	end)
	if not ok then
		folder.Parent = nil
		folder:Destroy()
		if old then
			old.Parent = site.kukaku
		end
		if backup then
			backup:Destroy()
		end
		if hokan and hokanCreated then
			hokan:Destroy()
		end
		return stop(`置き換えで失敗したので元へ戻した: {err}`)
	end
	table.insert(lines, `置いた（Workspace.Stages.{KUKAKU}.{FOLDER}）`)
	if old then
		table.insert(lines, `前の {FOLDER} は ServerStorage.{HOKAN}.{stamp} へ移した`)
	end
	return table.concat(lines, "\n")
end

function Iga1Kura.studioEnv(): Env
	local RunService = game:GetService("RunService")
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	return {
		placeId = game.PlaceId,
		isRunning = RunService:IsRunning(),
		workspace = workspace,
		serverStorage = game:GetService("ServerStorage"),
		jimen = function(floor: BasePart, x: number, z: number): number?
			params.FilterDescendantsInstances = { floor, workspace.Terrain }
			local top = floor.CFrame.Position.Y + floor.Size.Y / 2
			local hit = workspace:Raycast(Vector3.new(x, top + 200, z), Vector3.new(0, -400, 0), params)
			return if hit then hit.Position.Y else nil
		end,
		now = function(): string
			local t = os.date("*t") :: any
			return string.format("%04d%02d%02d-%02d%02d%02d", t.year, t.month, t.day, t.hour, t.min, t.sec)
		end,
	}
end

if game == nil then
	-- Lune の検査から読んだとき
	return Iga1Kura
end

return Iga1Kura.run(Iga1Kura.studioEnv(), MODE, TAMESHI)
