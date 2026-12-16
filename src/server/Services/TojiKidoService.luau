--!strict
-- 閉じた拠点の木戸（本人 2026-12-16「木戸も閉めて」。伊賀3 の中の櫓台）。配置の tojiru の拠点が閉じている間、その拠点へ入る
-- 道の木戸（プレースの区画の Kiguchi<番号>。Iga3Komono の曲輪の口の木戸）を扉で塞ぎ、拠点が開いたら（KyotenService.isTojita が
-- false になった制圧の知らせ）扉を外す。
--
-- - 塞ぐ木戸は、区画の中の Kiguchi<番号> のうち、柱の真ん中（Model の Pivot）が閉じた拠点の範囲から KINJO 以内の木戸。
--   番号は区画を作る道具が振るので、名前では選ばない。伊賀3 では大手曲輪・西の馬出し・東の蔵屋敷から中の櫓台へ来る道の 3 つ
--   （北の道は閉じた二の丸門の内側）
-- - 見た目の扉は、木戸の柱の間を地面から貫の下まで塞ぐ 2 枚の扉板と、鉄の帯と合わせ目（色は門扉と同じ Config.luau の Mon 節の
--   Monpi）。当たりなし
-- - 当たりは、見えない 1 枚の板（Atari）。道の幅（Config.luau の MichiShoheki 節の MichiHaba）より両側へ ATARI_HAMIDASHI 広く、
--   道の脇の岩壁に重ねて隙間を残さない。木戸は隣の拠点の柵の線に立つので、拠点の側へ ATARI_ZURASHI ずらして道の帯の中に置く。
--   衝突のグループは ShogaiPlayer（プレイヤーだけを止める）。両軍の個体の体はデータの位置に付いて歩くので止めない（味方軍の部隊は、
--   閉じている間は攻めずに手前で待つ。HoshinService の sensenTojita）
-- - 扉は Workspace.TojiKido に置き、プレースには保存しない。拠点ができるたび（出撃）に置き直し、ロビーへ戻ったら片付ける
--
-- 窓口
-- - DumpTojiKido で、扉を置いた拠点ごとの木戸の名前を JSON で返す

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local CollisionGroups = require(script.Parent.Parent.CollisionGroups)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local KukakuService = require(script.Parent.KukakuService)
local KyotenService = require(script.Parent.KyotenService)
local StageService = require(script.Parent.StageService)

local TojiKidoService = {}

TojiKidoService.FOLDER = "TojiKido"

-- 閉じた拠点の範囲から、塞ぐ木戸の柱の真ん中までの限り（スタッド）
local KINJO = 30
-- 当たりの板を道の幅より両側へ広げる長さ・拠点の側へずらす長さ・厚み
local ATARI_HAMIDASHI = 2
local ATARI_ZURASHI = 1.5
local ATARI_ATSUSA = 1
-- 見た目の扉板の厚みと、柱に掛からないよう柱の中心から内へ空ける長さ、貫の無い木戸の扉の高さ
local TOBIRA_ATSUSA = 0.8
local HASHIRA_AKE = 1
local TOBIRA_TAKASA = 20

-- 拠点 ID → 塞いだ木戸の名前と扉の Model
local fusagi: { [string]: { { kido: string, model: Model } } } = {}
local folder: Folder? = nil

local function color3(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local function folderOf(): Folder
	local existing = folder
	if existing and existing.Parent then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = TojiKidoService.FOLDER
	created.Parent = workspace
	folder = created
	return created
end

local function clear()
	for _, list in fusagi do
		for _, item in list do
			item.model:Destroy()
		end
	end
	table.clear(fusagi)
end

-- 見た目だけの部品
local function kazari(
	parent: Instance,
	name: string,
	cframe: CFrame,
	size: Vector3,
	color: Color3,
	material: Enum.Material
)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = true
	part.Material = material
	part.Color = color
	part.Size = size
	part.CFrame = cframe
	part.Parent = parent
end

-- 点 (x, z) から、向きのある四角（中心 cframe・大きさ size）の範囲までの水平の距離（中なら 0）
local function haniKyori(cframe: CFrame, size: Vector3, x: number, z: number): number
	local offset = cframe:PointToObjectSpace(Vector3.new(x, cframe.Position.Y, z))
	local dx = math.max(math.abs(offset.X) - size.X / 2, 0)
	local dz = math.max(math.abs(offset.Z) - size.Z / 2, 0)
	return math.sqrt(dx * dx + dz * dz)
end

-- 木戸 kido の柱の中心の間の半分（柱の部品 Hashira・Hashira2 の、Pivot から見た横の位置）と、貫の下の端の高さ（ワールド。
-- 貫が無ければ nil）
local function kidoSunpoOf(kido: Model): (number?, number?)
	local pivot = kido:GetPivot()
	local han: number? = nil
	local nukiShita: number? = nil
	for _, part in kido:GetDescendants() do
		if part:IsA("BasePart") then
			if part.Name == "Hashira" or part.Name == "Hashira2" then
				local x = math.abs(pivot:PointToObjectSpace(part.Position).X)
				han = if han then math.min(han, x) else x
			elseif part.Name == "Nuki" then
				nukiShita = part.Position.Y - part.Size.Y / 2
			end
		end
	end
	return han, nukiShita
end

-- 木戸 kido を塞ぐ扉を、拠点の中心 center の側へ当たりをずらして置く
local function fusagu(kido: Model, center: Vector3): Model
	local pivot = kido:GetPivot()
	local flat = CFrame.lookAlong(
		Vector3.new(pivot.Position.X, 0, pivot.Position.Z),
		Vector3.new(pivot.LookVector.X, 0, pivot.LookVector.Z)
	)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { kido, folderOf() }
	local hit = workspace:Raycast(pivot.Position + Vector3.new(0, 30, 0), Vector3.new(0, -80, 0), params)
	local jimen = if hit then hit.Position.Y else pivot.Position.Y - 14
	local han, nukiShita = kidoSunpoOf(kido)
	local ue = if nukiShita and nukiShita > jimen + 8 then nukiShita else jimen + TOBIRA_TAKASA
	local takasa = ue - jimen
	local monpi = Config.Mon.Monpi
	local model = Instance.new("Model")
	model.Name = kido.Name

	-- 当たり: 道の幅より広い見えない板を、拠点の側へずらす
	local muki = if flat.LookVector:Dot(center - flat.Position) >= 0 then 1 else -1
	local atari = Instance.new("Part")
	atari.Name = "Atari"
	atari.Anchored = true
	atari.CanCollide = true
	atari.CanQuery = false
	atari.CanTouch = false
	atari.Transparency = 1
	atari.CollisionGroup = CollisionGroups.SHOGAI_PLAYER
	atari.Size = Vector3.new(Config.MichiShoheki.MichiHaba + ATARI_HAMIDASHI * 2, takasa, ATARI_ATSUSA)
	atari.CFrame = flat * CFrame.new(0, jimen + takasa / 2, -ATARI_ZURASHI * muki)
	atari.Parent = model

	-- 見た目: 柱の間の 2 枚の扉板と、鉄の帯・合わせ目
	local haba = ((han or (Config.MichiShoheki.MichiHaba / 2 - 2.5)) - HASHIRA_AKE) * 2
	local ita = color3(monpi.Color)
	for _, hidari in { -1, 1 } do
		kazari(
			model,
			"Tobira",
			flat * CFrame.new(hidari * haba / 4, jimen + takasa / 2, 0),
			Vector3.new(haba / 2, takasa, TOBIRA_ATSUSA),
			ita,
			Enum.Material.WoodPlanks
		)
	end
	local tetsu = color3(monpi.TetsuColor)
	for _, y in monpi.TetsuTakasa do
		if y + monpi.TetsuHaba / 2 < takasa then
			kazari(
				model,
				"Tetsu",
				flat * CFrame.new(0, jimen + y, 0),
				Vector3.new(haba, monpi.TetsuHaba, TOBIRA_ATSUSA + monpi.Deppari * 2),
				tetsu,
				Enum.Material.Metal
			)
		end
	end
	kazari(
		model,
		"Awase",
		flat * CFrame.new(0, jimen + takasa / 2, 0),
		Vector3.new(monpi.AwaseHaba, takasa, TOBIRA_ATSUSA + monpi.Deppari * 2),
		color3(monpi.AwaseColor),
		Enum.Material.Wood
	)
	model.Parent = folderOf()
	return model
end

-- 出撃したステージの閉じた拠点ごとに、近くの木戸を塞ぐ
local function onLoaded(stageId: string)
	clear()
	local stage = Stages.get(stageId)
	local haichi = KyotenService.getHaichi()
	if not stage or not haichi then
		return
	end
	local tojita = {}
	for _, kyoten in haichi.kyoten do
		if KyotenService.isTojita(kyoten.id) then
			table.insert(tojita, kyoten)
		end
	end
	if #tojita == 0 then
		return
	end
	local kukaku = KukakuService.get(stage.kukaku)
	if not kukaku then
		return
	end
	for _, model in kukaku:GetDescendants() do
		if not model:IsA("Model") or not string.match(model.Name, "^Kiguchi%d+$") then
			continue
		end
		local position = model:GetPivot().Position
		for _, kyoten in tojita do
			if haniKyori(kyoten.cframe, kyoten.size, position.X, position.Z) <= KINJO then
				local list = fusagi[kyoten.id] or {}
				fusagi[kyoten.id] = list
				table.insert(list, { kido = model.Name, model = fusagu(model, kyoten.cframe.Position) })
				break
			end
		end
	end
end

-- 開いた拠点の扉を外す
local function onSeiatsu()
	for id, list in fusagi do
		if not KyotenService.isTojita(id) then
			for _, item in list do
				item.model:Destroy()
			end
			fusagi[id] = nil
			print(`[TojiKido] {id} が開いたので、木戸 {#list} つの扉を外した`)
		end
	end
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpTojiKido",
		"",
		"閉じた拠点（配置の tojiru）の木戸を塞いだ扉の、拠点 ID ごとの木戸の名前を JSON で返す",
		function()
			local result: { [string]: { string } } = {}
			for id, list in fusagi do
				local names = {}
				for _, item in list do
					table.insert(names, item.kido)
				end
				table.sort(names)
				result[id] = names
			end
			return HttpService:JSONEncode(result)
		end
	)
end

function TojiKidoService.start()
	registerDebugCommands()
	KyotenService.loaded:Connect(function(stageId: string)
		local ok, err = pcall(onLoaded, stageId)
		if not ok then
			warn(`[TojiKido] 閉じた拠点の木戸を塞げなかった: {err}`)
		end
	end)
	KyotenService.seiatsu:Connect(function()
		local ok, err = pcall(onSeiatsu)
		if not ok then
			warn(`[TojiKido] 開いた拠点の木戸の扉を外せなかった: {err}`)
		end
	end)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			clear()
		end
	end)
end

return TojiKidoService
