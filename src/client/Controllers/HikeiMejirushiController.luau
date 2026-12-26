--!strict
-- 落石地点と大火計地域の仮の目印を出す。落石地点には旗、大火計地域には地面の枠を出す。
-- 目印のパーツ（タグ Mejirushi。サーバーが透明にする）を CollectionService で見つけ、自分の画面にだけ見た目のパーツを作る。
-- 目印は区画の目印のフォルダの RakusekiChiten・DaikakeiChiiki の下にある（ADR 0006、ReplicatedStorage.Shared.Mejirushi）。
-- 見た目のパーツは当たり判定・接触・空間クエリの対象にしない。落石の岩は発動したときにサーバー（RakusekiService）が置く。
-- 大火計の見た目は #104 で作る。
--
-- - 目印が読み込まれたら作り、読み込みから外れたか消えたら片付ける（StreamingEnabled）
-- - 役割（落石地点・大火計地域）と、今その秘計を使える地点だけの説明の名札は、LabelSentakuController が旗の竿と枠の真ん中に
--   付け、拠点の名札と合わせて選んで出す（#180）。地点 ID（R1・D1 など）は開発確認用のときだけ名札に添える。
--   スマホの小さい画面では名札を出さない（#119 の PM判断 2026-10-24 23:36）が、旗と枠はどの画面でも出す

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local LabelSentaku = require(ReplicatedStorage.Shared.LabelSentaku)
local Mejirushi = require(ReplicatedStorage.Shared.Mejirushi)
local YochoMitame = require(ReplicatedStorage.Shared.YochoMitame)
local YochoMitameController = require(script.Parent.YochoMitameController)

-- 出している目印1つ。名札は anchor の中心から height だけ上に付ける
export type Chiten = {
	-- 地点 ID（目印のパーツの名前）
	id: string,
	kind: LabelSentaku.Kind,
	-- 目印のパーツ。位置・向き・大きさが地点と範囲
	marker: BasePart,
	-- 名札を付けるパーツ（旗の竿、大火計地域の枠の真ん中）と、その中心からの高さ（スタッド）
	anchor: BasePart,
	height: number,
	-- 名札の縁の色（旗の布と枠の色）
	color: Color3,
}

local HikeiMejirushiController = {}

-- 旗の竿の高さと太さ、布の大きさ（スタッド）
local POLE_HEIGHT = 12
local POLE_WIDTH = 0.5
local CLOTH_SIZE = Vector3.new(5, 3, 0.2)
-- 大火計地域の枠の太さと高さ（スタッド）
local FRAME_THICKNESS = 0.8
local FRAME_HEIGHT = 0.4
-- 名札を出す、竿の上端と枠の真ん中からの高さ（スタッド）
local FLAG_LABEL_GAP = 2
local FRAME_LABEL_HEIGHT = 4

local POLE_COLOR = Color3.fromRGB(90, 60, 35)
local CLOTH_COLOR = Color3.fromRGB(240, 200, 80)
local FRAME_COLOR = Color3.fromRGB(240, 90, 30)

-- 目印のパーツから、作った見た目のモデルと、名札を付ける目印を引く
local displays: { [BasePart]: Model } = {}
local chiten: { [BasePart]: Chiten } = {}
local container: Folder

local function piece(name: string, size: Vector3, cframe: CFrame, color: Color3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Parent = parent
	return part
end

-- 目印のパーツの下面（地面）の高さ
local function groundCFrame(marker: BasePart): CFrame
	return marker.CFrame * CFrame.new(0, -marker.Size.Y / 2, 0)
end

-- 落石地点の旗。竿を地面に立て、上に布を付ける。名札は竿の上に付ける
local function buildFlag(marker: BasePart): (Model, Chiten)
	local model = Instance.new("Model")
	model.Name = `Rakuseki_{marker.Name}`
	local base = groundCFrame(marker).Position
	local pole = piece(
		"Pole",
		Vector3.new(POLE_WIDTH, POLE_HEIGHT, POLE_WIDTH),
		CFrame.new(base + Vector3.new(0, POLE_HEIGHT / 2, 0)),
		POLE_COLOR,
		model
	)
	piece(
		"Cloth",
		CLOTH_SIZE,
		CFrame.new(base + Vector3.new(CLOTH_SIZE.X / 2 + POLE_WIDTH / 2, POLE_HEIGHT - CLOTH_SIZE.Y / 2, 0)),
		CLOTH_COLOR,
		model
	)
	return model,
		{
			id = marker.Name,
			kind = "Rakuseki",
			marker = marker,
			anchor = pole,
			height = POLE_HEIGHT / 2 + FLAG_LABEL_GAP,
			color = CLOTH_COLOR,
		}
end

-- 大火計地域の枠。目印の範囲の縁に沿って地面に4本の帯を置く。名札は真ん中の上に付ける
local function buildFrame(marker: BasePart): (Model, Chiten)
	local model = Instance.new("Model")
	model.Name = `Daikakei_{marker.Name}`
	local ground = groundCFrame(marker) * CFrame.new(0, FRAME_HEIGHT / 2, 0)
	local sizeX, sizeZ = marker.Size.X, marker.Size.Z
	local center =
		piece("Center", Vector3.new(FRAME_THICKNESS, FRAME_HEIGHT, FRAME_THICKNESS), ground, FRAME_COLOR, model)
	center.Transparency = 1
	for _, side in { -1, 1 } do
		piece(
			if side < 0 then "North" else "South",
			Vector3.new(sizeX, FRAME_HEIGHT, FRAME_THICKNESS),
			ground * CFrame.new(0, 0, side * sizeZ / 2),
			FRAME_COLOR,
			model
		)
		piece(
			if side < 0 then "West" else "East",
			Vector3.new(FRAME_THICKNESS, FRAME_HEIGHT, sizeZ),
			ground * CFrame.new(side * sizeX / 2, 0, 0),
			FRAME_COLOR,
			model
		)
	end
	return model,
		{
			id = marker.Name,
			kind = "Daikakei",
			marker = marker,
			anchor = center,
			height = FRAME_LABEL_HEIGHT,
			color = FRAME_COLOR,
		}
end

-- まだ出ていない地域の印（Mejirushi.KAKUSHI。#278）の見張り。目印ごとに 1 つ
local kakushiMiharu: { [Instance]: RBXScriptConnection } = {}

local function kesu(instance: Instance)
	local display = displays[instance]
	if display then
		displays[instance] = nil
		chiten[instance] = nil
		display:Destroy()
	end
end

local function remove(instance: Instance)
	if not instance:IsA("BasePart") then
		return
	end
	local miharu = kakushiMiharu[instance]
	if miharu then
		miharu:Disconnect()
		kakushiMiharu[instance] = nil
	end
	kesu(instance)
end

local function add(instance: Instance)
	if not instance:IsA("BasePart") then
		return
	end
	-- まだ出ていない地域（サーバーが Attribute を書いている間）は枠も名札も出さず、外れたら出す（#278）
	if not kakushiMiharu[instance] then
		kakushiMiharu[instance] = instance:GetAttributeChangedSignal(Mejirushi.KAKUSHI):Connect(function()
			kesu(instance)
			add(instance)
		end)
	end
	if displays[instance] or instance:GetAttribute(Mejirushi.KAKUSHI) == true then
		return
	end
	local parent = instance.Parent
	local kind = if parent then parent.Name else nil
	local display: Model? = nil
	local entry: Chiten? = nil
	if kind == Mejirushi.RAKUSEKI_CHITEN then
		-- 罠だけの落石地点（#665）は、旗も名札も出さない（使えない場所を見せない・罠の場所を先に知らせない）
		if instance:GetAttribute(Mejirushi.WANA_DAKE) == true then
			return
		end
		display, entry = buildFlag(instance)
	elseif kind == Mejirushi.DAIKAKEI_CHIIKI then
		display, entry = buildFrame(instance)
	end
	if display and entry then
		displays[instance] = display
		chiten[instance] = entry
		display.Parent = container
	end
end

-- 出している落石地点と大火計地域の目印（名札を付ける先）。表は写し。罠だけの地域（目印の Attribute の WanaDake。#407）は、
-- 枠と予兆は出すが、秘計の大火計の的でないので名札（「大火計地域」）を付ける先に入れない
function HikeiMejirushiController.list(): { Chiten }
	local result = {}
	for _, entry in chiten do
		if entry.marker:GetAttribute(Mejirushi.WANA_DAKE) ~= true then
			table.insert(result, entry)
		end
	end
	return result
end

-- 敵軍の大火計の予兆（#269）。サーバーが workspace.Hikei.Daikakei の Attribute Yocho_<地域 ID> に予兆の終わる時刻を書くと、
-- その地域の地面の枠をその時刻まで点滅させる（新しい部品は足さず、今の枠の色と光り方を替える）。
-- 闇の間と、区画の景色の行に予兆の倍率の欄がある間は、型の予兆と同じ倍率（YochoMitameController.ima。#318）で、光っている
-- 間の帯の幅を太らせ、色へ縁の色を混ぜる（1 倍の間は今までどおり）
local YOCHO_COLOR = Color3.fromRGB(255, 240, 120)
local YOCHO_KANKAKU = 0.15

local function frameOf(chiikiId: string): Model?
	for instance, entry in chiten do
		if entry.kind == "Daikakei" and entry.id == chiikiId then
			return displays[instance]
		end
	end
	return nil
end

local function tenmetsu(chiikiId: string, owari: number)
	local model = frameOf(chiikiId)
	if not model then
		return
	end
	local parts: { BasePart } = {}
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and child.Name ~= "Center" then
			table.insert(parts, child)
		end
	end
	-- 帯の大きさ。帯の幅（東西の帯は X、南北の帯は Z）は、枠の太さの futosa 倍（同じ枠の点滅が重なっても、太らせた幅を元に
	-- しない）
	local function okisaOf(part: BasePart, takasa: number, futosa: number): Vector3
		if part.Name == "West" or part.Name == "East" then
			return Vector3.new(FRAME_THICKNESS * futosa, takasa, part.Size.Z)
		end
		return Vector3.new(part.Size.X, takasa, FRAME_THICKNESS * futosa)
	end
	local def = Config.Kata.YochoMitame
	local fuchiIro = Color3.fromRGB(def.Fuchi.Iro[1], def.Fuchi.Iro[2], def.Fuchi.Iro[3])
	local hikaru = false
	while workspace:GetServerTimeNow() < owari and model.Parent do
		hikaru = not hikaru
		local bai = YochoMitameController.ima()
		for _, part in parts do
			part.Color = if hikaru then YOCHO_COLOR:Lerp(fuchiIro, YochoMitame.boMazeOf(def, bai)) else FRAME_COLOR
			part.Material = if hikaru then Enum.Material.Neon else Enum.Material.SmoothPlastic
			part.Size = if hikaru then okisaOf(part, FRAME_HEIGHT * 3, bai.futosa) else okisaOf(part, FRAME_HEIGHT, 1)
		end
		task.wait(YOCHO_KANKAKU)
	end
	for _, part in parts do
		part.Color = FRAME_COLOR
		part.Material = Enum.Material.SmoothPlastic
		part.Size = okisaOf(part, FRAME_HEIGHT, 1)
	end
end

local function watchYocho(folder: Instance)
	local function miru(name: string)
		local chiikiId = string.match(name, "^Yocho_(.+)$")
		local owari = folder:GetAttribute(name)
		if chiikiId and type(owari) == "number" and owari > workspace:GetServerTimeNow() then
			task.spawn(tenmetsu, chiikiId, owari)
		end
	end
	folder.AttributeChanged:Connect(miru)
	-- フォルダと一緒に届いた値（作った直後に書いた予兆）も見る
	for name in folder:GetAttributes() do
		miru(name)
	end
end

function HikeiMejirushiController.start()
	local folder = Instance.new("Folder")
	folder.Name = "HikeiMejirushi"
	folder.Parent = workspace
	container = folder

	CollectionService:GetInstanceAddedSignal(Mejirushi.TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Mejirushi.TAG):Connect(remove)
	for _, instance in CollectionService:GetTagged(Mejirushi.TAG) do
		add(instance)
	end
	task.spawn(function()
		local hikei = workspace:WaitForChild("Hikei", math.huge)
		watchYocho(hikei:WaitForChild("Daikakei", math.huge))
	end)
end

return HikeiMejirushiController
