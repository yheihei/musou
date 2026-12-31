--!strict
-- 城の炎の描き手。見た目だけで、サーバーは触らない。
--
-- 1. 城の炎の形の光る部品（#273。src/shared/Iga2ShinShiro.luau の HonooKata）を、大きさと透明度でゆっくり揺らす。
--    炎の粒は低い画質で間引かれるので、粒に頼らない炎の見せ方として Neon の舌を揺らす。
--    舌は下の端を動かさずに伸び縮みする（元の CFrame から、伸びた分の半分だけ上へずらす）。明かりは足さない
-- 2. 段で燃え広がる城の炎（#348。表は src/shared/ShiroEnjo.luau、作りは src/shared/ShiroHonoo.luau）を、この画面にだけ描く。
--    - 出撃した区画（workspace の Attribute の Keshiki.KUKAKU_ATTRIBUTE）に表があり、体が区画の範囲の中にある間、今の段
--      （Dankai.IMA_ATTRIBUTE）で出ている行の炎・煙・照り返し・炎の形の光る部品・空を飛ぶ火矢を、workspace の Folder
--      （ShiroEnjo。この画面で作る）に置く。段が進んだら足りない行を足し、消える行を消す。区画を出たら全部消す
--    - 火をつける所で出る行（欄 hiTsuke。#702）は、その所に火がついたら足す（HiTsukeKanri.tsuita）
--    - 段が全部済んだ後・決着の後（Attribute が空）は、最後の段のまま燃え続ける。新しい戦闘の最初の段で消える（ShiroEnjo.bangoOf）
--    - 場所は、区画の床（Workspace.Stages.<区画>.Floor）の真ん中の上の面から測る（置いてある城の組み立てと同じ原点）
--    - 炎の色と照り返しは、区画の景色の炎の基準（Keshiki.honooOf。#341）。無い区画は今までの炎の色
--    - ステージ ID・段 ID では分けない（区画の名前で表を引く）。低い画質のための分岐も無い（粒は Roblox が間引き、
--      大きい炎は Neon の舌と照り返しで炎に見せる）
--    - 確認用に、Folder の Attribute に今の段の番号 Bango と、置いた行 Hi・炎 Honoo・照り返し Akari・舌 Kata・火矢 Ya の数を書く

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Keshiki = require(ReplicatedStorage.Shared.Keshiki)
local Minimap = require(ReplicatedStorage.Shared.Minimap)
local ShiroEnjo = require(ReplicatedStorage.Shared.ShiroEnjo)
local ShiroHonoo = require(ReplicatedStorage.Shared.ShiroHonoo)
local HiTsukeKanri = require(script.Parent.Parent.HiTsukeKanri)

local ShiroHonooController = {}

local NAME = ShiroHonoo.KATA_NAME
-- 段で燃え広がる城の炎を置く Folder（workspace の下。この画面で作る）と、今の段と区画を確かめ直す間隔（秒）
local ENJO_FOLDER = "ShiroEnjo"
local ENJO_KANKAKU = 0.5

local API: ShiroHonoo.Api = {
	Instance = Instance,
	Vector3 = Vector3,
	Vector2 = Vector2,
	CFrame = CFrame,
	Color3 = Color3,
	Enum = Enum,
	NumberRange = NumberRange,
	NumberSequence = NumberSequence,
	NumberSequenceKeypoint = NumberSequenceKeypoint,
	ColorSequence = ColorSequence,
	ColorSequenceKeypoint = ColorSequenceKeypoint,
}
-- 伸び縮みの幅（高さ・太さの割合）と、透明度の揺れ
local NOBI = 0.18
local FUTOSA = 0.08
local TOUMEI = 0.15

type Item = { part: BasePart, size: Vector3, cframe: CFrame, toumei: number, ichi: number }

local items: { Item } = {}

local function add(instance: Instance)
	if instance:IsA("BasePart") and string.sub(instance.Name, 1, #NAME) == NAME then
		table.insert(items, {
			part = instance,
			size = instance.Size,
			cframe = instance.CFrame,
			toumei = instance.Transparency,
			ichi = #items * 1.7,
		})
	end
end

local function yurasu()
	local t = os.clock()
	for index = #items, 1, -1 do
		local item = items[index]
		local part = item.part
		if not part.Parent then
			table.remove(items, index)
			continue
		end
		local a = math.sin(t * 2.2 + item.ichi)
		local b = math.sin(t * 3.7 + item.ichi * 0.6)
		local takasa = item.size.Y * (1 + NOBI * a)
		local futosa = 1 + FUTOSA * b
		part.Size = Vector3.new(item.size.X * futosa, takasa, item.size.Z * futosa)
		part.CFrame = item.cframe * CFrame.new(0, (takasa - item.size.Y) / 2, 0)
		part.Transparency = math.clamp(item.toumei + TOUMEI * b, 0, 0.9)
	end
end

--------------------------------------------------------------------------------------------------------------------
-- 段で燃え広がる城の炎（#348）
--------------------------------------------------------------------------------------------------------------------

type Enjo = {
	kukaku: string,
	teigi: ShiroEnjo.Teigi,
	-- 今の段の番号（読めない間は前のまま）
	bango: number,
	folder: Folder,
	-- 行の ID から引く、置いた物
	mono: { [string]: Instance },
}

local enjo: Enjo? = nil
local enjoMachi = 0
-- 描くのに失敗したら、警告を 1 回出して止める（見た目だけの物で、毎回の失敗を繰り返さない）
local enjoYameta = false

local function enjoKesu()
	local current = enjo
	if current then
		enjo = nil
		-- 舌は、親が外れた次のフレームに揺らす並びから外れる（yurasu）
		current.folder:Destroy()
	end
end

-- 見えない 1 スタッドの部品（炎・煙・明かり・火矢を付ける）
local function mienaiBuhin(name: string, cframe: CFrame): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(1, 1, 1)
	part.CFrame = cframe
	return part
end

-- 火（炎・煙）の行を 1 つ置く。genten は区画の床の真ん中の上の面、kijun は区画の炎の基準（無ければ今までの色）
local function hiOku(folder: Folder, row: ShiroEnjo.Hi, genten: Vector3, kijun: Config.KeshikiHonoo?): Instance
	local model = Instance.new("Model")
	model.Name = row.id
	local ne = genten + Vector3.new(row.x, row.y, row.z)
	local hi = mienaiBuhin("Hi", CFrame.new(ne))
	local okisa = row.honoo
	if okisa then
		ShiroHonoo.honoo(API, hi, okisa, kijun)
		if row.akari and kijun then
			local t = kijun.Terikaeshi
			ShiroHonoo.akari(API, hi, Keshiki.terikaeshiOf(kijun, okisa), t.Brightness, t.Color)
		elseif row.akari then
			ShiroHonoo.akari(
				API,
				hi,
				ShiroHonoo.AKARI_RANGE + ShiroHonoo.AKARI_RANGE_OKISA * okisa,
				ShiroHonoo.AKARI_BRIGHTNESS,
				ShiroHonoo.AKARI_IRO
			)
		end
	end
	local kemuri = row.kemuri
	local tsukuri = if kemuri then ShiroEnjo.KEMURI[kemuri.shurui] else nil
	if kemuri and tsukuri then
		ShiroHonoo.kemuri(API, hi, kemuri.okisa, tsukuri)
	end
	hi.Parent = model
	model.Parent = folder
	local kata = row.kata
	if kata then
		for _, shita in ShiroHonoo.shitaOf(kata.takasa, kata.futosa, if kijun then kijun.Kata else nil) do
			local part = mienaiBuhin(
				NAME,
				CFrame.new(ne + Vector3.new(shita.dx, shita.takasa / 2, shita.dz))
					* CFrame.Angles(0, math.rad(ShiroHonoo.KATA_YAW), 0)
					* CFrame.Angles(0, 0, math.rad(shita.roll))
			)
			part.Size = Vector3.new(shita.futosa, shita.takasa, shita.futosa)
			part.Material = Enum.Material.Neon
			part.Color = Color3.fromRGB(shita.color[1], shita.color[2], shita.color[3])
			part.Transparency = ShiroHonoo.KATA_TOUMEI
			part.Parent = model
			add(part)
		end
	end
	return model
end

-- 空を飛ぶ火矢の行を 1 つ置く
local function yaOku(
	folder: Folder,
	teigi: ShiroEnjo.Teigi,
	row: ShiroEnjo.Ya,
	genten: Vector3,
	kijun: Config.KeshikiHonoo?
): Instance
	local moto = genten + Vector3.new(row.x, row.y, row.z)
	local dx, dy, dz = ShiroEnjo.yaMukiOf(row)
	local part = mienaiBuhin(row.id, CFrame.lookAt(moto, moto + Vector3.new(dx, dy, dz)))
	ShiroHonoo.ya(API, part, teigi.yaTsukuri, kijun)
	part.Parent = folder
	return part
end

-- 区画 kukaku の床の真ん中の上の面（置いてある城の組み立てと同じ原点）。床がまだ届いていなければ nil
local function gentenOf(kukaku: string): Vector3?
	local stages = workspace:FindFirstChild("Stages")
	local model = if stages then stages:FindFirstChild(kukaku) else nil
	local yuka = if model then model:FindFirstChild("Floor") else nil
	if not yuka or not yuka:IsA("BasePart") then
		return nil
	end
	return yuka.Position + Vector3.new(0, yuka.Size.Y / 2, 0)
end

-- 体が出撃した区画の範囲の中か。体が無い間（倒れて出直す間）は nil
local function hannaiKa(): boolean?
	local center = workspace:GetAttribute(Minimap.CENTER_ATTRIBUTE)
	local size = workspace:GetAttribute(Minimap.SIZE_ATTRIBUTE)
	if typeof(center) ~= "Vector2" or typeof(size) ~= "Vector2" then
		return false
	end
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return nil
	end
	return Keshiki.hannaiOf(root.Position.X, root.Position.Z, center.X, center.Y, size.X, size.Y)
end

-- 今の区画と段に合わせて、足りない行を置き、消える行を消す
local function enjoKoshin()
	local kukaku = workspace:GetAttribute(Keshiki.KUKAKU_ATTRIBUTE)
	local teigi = ShiroEnjo.of(kukaku)
	local naka = if teigi then hannaiKa() else false
	if not teigi or type(kukaku) ~= "string" or naka == false then
		enjoKesu()
		return
	end
	local current = enjo
	if current and current.kukaku ~= kukaku then
		enjoKesu()
		current = nil
	end
	if not current and naka == nil then
		return
	end
	local genten = gentenOf(kukaku)
	if not genten then
		return
	end
	if not current then
		local folder = Instance.new("Folder")
		folder.Name = ENJO_FOLDER
		folder.Parent = workspace
		current = { kukaku = kukaku, teigi = teigi, bango = 0, folder = folder, mono = {} }
		enjo = current
	end
	current.bango = ShiroEnjo.bangoOf(teigi, workspace:GetAttribute(Dankai.IMA_ATTRIBUTE), current.bango)
	local kijun = Keshiki.honooOf(kukaku)
	local tsuita = HiTsukeKanri.tsuita()
	local iru: { [string]: boolean } = {}
	for _, row in ShiroEnjo.hiOf(teigi, current.bango, tsuita) do
		iru[row.id] = true
		if not current.mono[row.id] then
			current.mono[row.id] = hiOku(current.folder, row, genten, kijun)
		end
	end
	for _, row in ShiroEnjo.yaOf(teigi, current.bango) do
		iru[row.id] = true
		if not current.mono[row.id] then
			current.mono[row.id] = yaOku(current.folder, teigi, row, genten, kijun)
		end
	end
	for id, instance in current.mono do
		if not iru[id] then
			current.mono[id] = nil
			instance:Destroy()
		end
	end
	local kazu = ShiroEnjo.kazuOf(teigi, current.bango, tsuita)
	local folder = current.folder
	folder:SetAttribute("Bango", current.bango)
	folder:SetAttribute("Hi", kazu.hi)
	folder:SetAttribute("Honoo", kazu.honoo)
	folder:SetAttribute("Akari", kazu.akari)
	folder:SetAttribute("Kata", kazu.kata)
	folder:SetAttribute("Ya", kazu.ya)
end

function ShiroHonooController.start()
	RunService.Heartbeat:Connect(function(dt: number)
		enjoMachi -= dt
		if enjoMachi <= 0 and not enjoYameta then
			enjoMachi = ENJO_KANKAKU
			local ok, message = pcall(enjoKoshin)
			if not ok then
				enjoYameta = true
				enjoKesu()
				warn(`ShiroHonooController: 段で燃える城の炎を描けなかった（{message}）`)
			end
		end
		if #items > 0 then
			yurasu()
		end
	end)
	task.spawn(function()
		local stages = workspace:WaitForChild("Stages", 60)
		if not stages then
			return
		end
		for _, descendant in stages:GetDescendants() do
			add(descendant)
		end
		stages.DescendantAdded:Connect(add)
	end)
end

return ShiroHonooController
