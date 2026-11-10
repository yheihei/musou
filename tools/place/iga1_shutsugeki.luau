--!strict
-- 伊賀第1ステージの出撃地点 4 つを、ハヤテ（味方軍の首領）の少し南へ移す道具（#117）。
-- ゲームには入らない（Rojo の同期の外）。中身をそのまま流して使う。Lune の検査（iga1_shutsugeki.spec.luau）からも読む。
--
-- ハヤテの戦闘中の初期の位置は、伊賀の本陣の目印（Mejirushi.Kyoten.IgaHonjin）の中心（JoninService の首領の戻る位置）。
-- そこから南（+Z）へ MINAMI、東西は今と同じ間隔（YOKO）に横一列、北（-Z）を向ける。距離と間隔は仮（PM判断 11/10 の 10〜15）
--
-- 使い方
-- - 編集中のプレースで移すとき: Studio の execute_luau（Edit）かコマンドバーで流す。Team Create のプレースでは、そのままクラウドの保存に乗る
-- - 保存せずに試すとき: TAMESHI を true にし、テストプレイのサーバーで、出撃の前（ロビーにいる間）に流す（止めれば戻る）
--
-- 失敗しても前の状態を失わない進め方
-- 1. 何も変えずに確かめる: プレース ID、編集中か（テストプレイ中は TAMESHI のときだけ）、区画・床・本陣の目印・出撃地点 1〜4、
--    移す先が本陣の範囲の縁から FUCHI より内か、足元を Raycast して床があるか、立つ場所に当たる部品が無いか
-- 2. 目印の部品 4 つの CFrame だけを書く。移す前の位置と向きを、部品の Attribute（Iga1ShutsugekiMaeIchi・MaeMuki）に残す
--    （2 回目からは残した値を上書きしない）
-- - MODE を "check" にすると 1 だけをして何も変えない
-- - MODE を "modosu" にすると、残した位置と向きへ戻して Attribute を外す
-- - 床・ほかの目印・装飾・景色・蔵には触れない。部品を作らず、消さない

-- 流す人が変える値
local MODE: "move" | "check" | "modosu" = "move"
-- テストプレイのサーバーで保存せずに試すときだけ true にする（編集中に true のままだと止まる）
local TAMESHI = false

-- Lune の検査から読むときは game が無いので、Roblox の型を @lune/roblox から借りる
local roblox = if game == nil then (require :: any)("@lune/roblox") else nil
local Vector3 = if roblox then roblox.Vector3 else Vector3
local CFrame = if roblox then roblox.CFrame else CFrame

local Iga1Shutsugeki = {}

Iga1Shutsugeki.PLACE_ID = 115094692564083
Iga1Shutsugeki.VERSION = "2026-11-10.1"

local KUKAKU = "Iga1"
local HONJIN = "IgaHonjin"
local MAE_ICHI = "Iga1ShutsugekiMaeIchi"
local MAE_MUKI = "Iga1ShutsugekiMaeMuki"

-- ハヤテから南（+Z）への距離（スタッド）。仮
Iga1Shutsugeki.MINAMI = 12
-- 東西の位置（本陣の中心から。今の出撃地点と同じ間隔）。番号 1〜4 の順
Iga1Shutsugeki.YOKO = { -18, -6, 6, 18 }
-- 本陣の範囲の縁からこれより内に置く（縁の柵と、範囲の外の道に掛からない）
Iga1Shutsugeki.FUCHI = 10
-- 立つ場所の当たりを調べる箱（プレイヤーの体より少し大きい）
Iga1Shutsugeki.KARADA = Vector3.new(5, 7, 5)

export type Kyoten = { x: number, z: number, sizeX: number, sizeZ: number }
export type Point = { x: number, z: number }
export type Env = {
	placeId: number,
	isRunning: boolean,
	workspace: Instance,
	-- ワールドの (x, z) の地面の高さ（床か地形）。無ければ nil
	jimen: (floor: BasePart, x: number, z: number) -> number?,
	-- 中心 center・大きさ size の箱に掛かる、当たりのある部品の名前（床と目印は数えない）。無ければ nil
	fusagu: (center: Vector3, size: Vector3, nozoku: { Instance }) -> string?,
}

-- 位置 position に、水平の向き look を向けて置く CFrame（Lune の CFrame.lookAt は向きが逆に出るので、軸から組む）
local function mukete(position: Vector3, look: Vector3): CFrame
	local up = Vector3.new(0, 1, 0)
	return CFrame.fromMatrix(position, look:Cross(up), up, -look)
end

-- 本陣の目印から、出撃地点 1〜4 の位置（本陣と同じ座標系）と問題を返す
function Iga1Shutsugeki.ichiOf(honjin: Kyoten): ({ Point }, { string })
	local points: { Point } = {}
	local problems: { string } = {}
	local z = honjin.z + Iga1Shutsugeki.MINAMI
	local halfX = honjin.sizeX / 2 - Iga1Shutsugeki.FUCHI
	local halfZ = honjin.sizeZ / 2 - Iga1Shutsugeki.FUCHI
	for number, yoko in Iga1Shutsugeki.YOKO do
		table.insert(points, { x = honjin.x + yoko, z = z })
		if math.abs(yoko) > halfX or Iga1Shutsugeki.MINAMI > halfZ then
			table.insert(
				problems,
				`出撃地点 {number} が本陣の範囲の縁から {Iga1Shutsugeki.FUCHI} より外になる`
			)
		end
	end
	if Iga1Shutsugeki.MINAMI <= 0 then
		table.insert(problems, "MINAMI が 0 以下（ハヤテの南にならない）")
	end
	return points, problems
end

function Iga1Shutsugeki.run(env: Env, mode: string, tameshi: boolean): string
	local lines = {
		`[Iga1Shutsugeki] 版 {Iga1Shutsugeki.VERSION}、MODE {mode}{if tameshi then "（TAMESHI）" else ""}`,
	}
	local function stop(message: string): string
		table.insert(lines, `止めた: {message}`)
		return table.concat(lines, "\n")
	end
	if mode ~= "move" and mode ~= "check" and mode ~= "modosu" then
		return stop(`MODE が {mode}（"move"・"check"・"modosu" のどれか）`)
	end
	if env.placeId ~= Iga1Shutsugeki.PLACE_ID then
		return stop(`プレース ID が {env.placeId}（{Iga1Shutsugeki.PLACE_ID} のはず）`)
	end
	if env.isRunning and not tameshi then
		return stop(
			"テストプレイ中。編集中のプレースで流すか、保存せずに試すなら TAMESHI を true にする"
		)
	end
	if not env.isRunning and tameshi then
		return stop(
			"TAMESHI が true のまま編集中のプレースで流している（移すと保存される）"
		)
	end
	local stages = env.workspace:FindFirstChild("Stages")
	local kukaku = stages and stages:FindFirstChild(KUKAKU)
	local mejirushi = kukaku and kukaku:FindFirstChild("Mejirushi")
	local floor = kukaku and kukaku:FindFirstChild("Floor")
	if not (kukaku and mejirushi and floor and floor:IsA("BasePart")) then
		return stop(`Workspace.Stages.{KUKAKU} の Mejirushi か Floor が無い`)
	end
	local kyotenFolder = mejirushi:FindFirstChild("Kyoten")
	local honjinPart = kyotenFolder and kyotenFolder:FindFirstChild(HONJIN)
	if not (honjinPart and honjinPart:IsA("BasePart")) then
		return stop(`本陣の目印 Mejirushi.Kyoten.{HONJIN} が無い`)
	end
	local folder = mejirushi:FindFirstChild("ShutsugekiChiten")
	local parts: { BasePart } = {}
	for number = 1, #Iga1Shutsugeki.YOKO do
		local part = folder and folder:FindFirstChild(tostring(number))
		if not (part and part:IsA("BasePart")) then
			return stop(`出撃地点の目印 Mejirushi.ShutsugekiChiten.{number} が無い`)
		end
		table.insert(parts, part)
	end
	if folder and #folder:GetChildren() ~= #parts then
		return stop(
			`出撃地点の目印が {#folder:GetChildren()} 個（{#parts} 個のはず。知らない物を動かさない）`
		)
	end

	if mode == "modosu" then
		local count = 0
		for _, part in parts do
			local ichi, muki = part:GetAttribute(MAE_ICHI), part:GetAttribute(MAE_MUKI)
			if typeof(ichi) == "Vector3" and typeof(muki) == "Vector3" then
				part.CFrame = mukete(ichi, muki)
				part:SetAttribute(MAE_ICHI, nil)
				part:SetAttribute(MAE_MUKI, nil)
				count += 1
			end
		end
		table.insert(
			lines,
			if count == 0
				then "残した位置が無い（何も変えていない）"
				else `出撃地点 {count} 個を移す前へ戻した`
		)
		return table.concat(lines, "\n")
	end

	-- 何も変えずに確かめる
	local honjinPosition = honjinPart.CFrame.Position
	local points, problems = Iga1Shutsugeki.ichiOf({
		x = honjinPosition.X,
		z = honjinPosition.Z,
		sizeX = honjinPart.Size.X,
		sizeZ = honjinPart.Size.Z,
	})
	if #problems > 0 then
		return stop(table.concat(problems, " / "))
	end
	local saki: { CFrame } = {}
	for number, point in points do
		local part = parts[number]
		local y = env.jimen(floor, point.x, point.z)
		if y == nil then
			return stop(`出撃地点 {number} の足元 ({point.x}, {point.z}) に床が無い`)
		end
		local karada = Iga1Shutsugeki.KARADA
		local blocker = env.fusagu(Vector3.new(point.x, y + karada.Y / 2 + 0.5, point.z), karada, { mejirushi, floor })
		if blocker then
			return stop(`出撃地点 {number} の立つ場所 ({point.x}, {point.z}) に {blocker} が当たる`)
		end
		local position = Vector3.new(point.x, y + part.Size.Y / 2, point.z)
		table.insert(saki, mukete(position, Vector3.new(0, 0, -1)))
	end
	for number, part in parts do
		local now, to = part.CFrame.Position, saki[number].Position
		table.insert(
			lines,
			string.format(
				"出撃地点 %d: (%.1f, %.1f, %.1f) → (%.1f, %.1f, %.1f)",
				number,
				now.X,
				now.Y,
				now.Z,
				to.X,
				to.Y,
				to.Z
			)
		)
	end
	if mode == "check" then
		table.insert(lines, "check なので何も変えていない")
		return table.concat(lines, "\n")
	end

	-- 移す。移す前の位置と向きは、最初の 1 回だけ残す
	for number, part in parts do
		if part:GetAttribute(MAE_ICHI) == nil then
			part:SetAttribute(MAE_ICHI, part.CFrame.Position)
			part:SetAttribute(MAE_MUKI, part.CFrame.LookVector)
		end
		part.CFrame = saki[number]
	end
	table.insert(
		lines,
		`出撃地点 {#parts} 個を本陣の中心の南 {Iga1Shutsugeki.MINAMI} へ移した（戻すときは MODE を "modosu"）`
	)
	return table.concat(lines, "\n")
end

function Iga1Shutsugeki.studioEnv(): Env
	local RunService = game:GetService("RunService")
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Include
	return {
		placeId = game.PlaceId,
		isRunning = RunService:IsRunning(),
		workspace = workspace,
		jimen = function(floor: BasePart, x: number, z: number): number?
			ray.FilterDescendantsInstances = { floor, workspace.Terrain }
			local top = floor.CFrame.Position.Y + floor.Size.Y / 2
			local hit = workspace:Raycast(Vector3.new(x, top + 200, z), Vector3.new(0, -400, 0), ray)
			return if hit then hit.Position.Y else nil
		end,
		fusagu = function(center: Vector3, size: Vector3, nozoku: { Instance }): string?
			local overlap = OverlapParams.new()
			overlap.FilterType = Enum.RaycastFilterType.Exclude
			overlap.FilterDescendantsInstances = nozoku
			for _, part in workspace:GetPartBoundsInBox(CFrame.new(center), size, overlap) do
				-- プレイヤーや兵の体（Humanoid を持つモデル）は建物ではないので数えない
				local model = part:FindFirstAncestorOfClass("Model")
				if part.CanCollide and not (model and model:FindFirstChildOfClass("Humanoid")) then
					return part:GetFullName()
				end
			end
			return nil
		end,
	}
end

if game == nil then
	-- Lune の検査から読んだとき
	return Iga1Shutsugeki
end

return Iga1Shutsugeki.run(Iga1Shutsugeki.studioEnv(), MODE, TAMESHI)
