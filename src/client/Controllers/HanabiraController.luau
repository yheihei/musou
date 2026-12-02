--!strict
-- 花吹雪の花びら（#208 の本人の試遊 2026-11-29「花びらがもう少しちゃんとして派手に」）。結の型の判定のたびにサーバーが置く
-- 合図（workspace の Model の Hanafubuki。Combat/Vfx.hanafubuki）を見張り、花びらの形の薄い部品を判定の端まで舞わせて落とす。
-- 舞い方は ReplicatedStorage.Shared.Hanabira、値は Config.luau の Kata 節の Hanafubuki の Hanabira。判定と命中はサーバーだけが
-- 決め、ここは見た目だけ（自分の画面にだけ置く。画像は使わない）。
--
-- - 花びらは楕円の薄い部品（Part と球の SpecialMesh）。使い終わった部品は捨てずに使い回す
-- - 重い端末（スマホ・タブレット。Ui.isOmoiTanmatsu。#204 の下忍の個体の上限と同じ条件。#222 の PM判断 2026-12-02）は枚数に
--   TouchBai を掛ける。キーボードやゲームパッドをつないでも替わらない。同時に舞う枚数が Saidai を超える分は出さない
-- - 背面の Studio でも値を確かめられるよう、描画のたびでなく Heartbeat で回す
-- - 確かめる用に、自分の画面の workspace.Hanabira の Attribute に、合図を受けた回数（Kai）・今舞っている枚数（Mai）・
--   最後の合図で出した枚数（Saigo）・上限で出さなかった枚数（Habuita）を書く

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Hanabira = require(ReplicatedStorage.Shared.Hanabira)
local Ui = require(script.Parent.Parent.Ui)

local HanabiraController = {}

local AIZU = "Hanafubuki"
local FOLDER = "Hanabira"
-- 使っていない部品を置いておく所（見えない遠く）
local OKIBA = CFrame.new(0, 20000, 0)
-- 透明度を書き換える刻み（毎回は書かない）
local TOUMEI_KIZAMI = 0.25

type Mai = {
	part: Part,
	tane: Hanabira.Tane,
	toumei: number,
}

type Mure = {
	hajime: number,
	owari: number,
	moto: Vector3,
	migi: Vector3,
	mae: Vector3,
	mai: { Mai },
}

local folder: Folder? = nil
local amari: { Part } = {}
local mure: { Mure } = {}
local maiKazu = 0
local kai = 0
local habuita = 0
local rng = Random.new()

local function iroOf(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local function folderOf(): Folder
	local found = folder
	if found and found.Parent then
		return found
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER
	created.Parent = workspace
	folder = created
	return created
end

local function kaku()
	local f = folderOf()
	f:SetAttribute("Kai", kai)
	f:SetAttribute("Mai", maiKazu)
	f:SetAttribute("Habuita", habuita)
end

local function buhin(): Part
	local part = table.remove(amari)
	if part then
		return part
	end
	local created = Instance.new("Part")
	created.Name = "Hanabira"
	created.Anchored = true
	created.CanCollide = false
	created.CanQuery = false
	created.CanTouch = false
	created.CastShadow = false
	-- 夜の戦場でも色が沈まないよう、光る材質にする（2026-11-29 の Studio。SmoothPlastic は暗い紫に見えた）
	created.Material = Enum.Material.Neon
	created.TopSurface = Enum.SurfaceType.Smooth
	created.BottomSurface = Enum.SurfaceType.Smooth
	created.CFrame = OKIBA
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = created
	created.Parent = folderOf()
	return created
end

local function modosu(part: Part)
	part.Transparency = 1
	part.CFrame = OKIBA
	table.insert(amari, part)
end

-- 合図 model から花びらの群れを 1 つ出す
local function dasu(model: Model)
	local radius = model:GetAttribute("Radius")
	local hirogari = model:GetAttribute("Hirogari")
	local takasa = model:GetAttribute("Takasa")
	local kazu = model:GetAttribute("Hanabira")
	local part = model:FindFirstChildWhichIsA("BasePart")
	if
		type(radius) ~= "number"
		or type(hirogari) ~= "number"
		or type(takasa) ~= "number"
		or type(kazu) ~= "number"
		or not part
	then
		return
	end
	local def = Config.Kata.Hanafubuki
	local hana = def.Hanabira
	local iro, iro2 = iroOf(hana.Iro), iroOf(hana.Iro2)
	local dasuKazu = Hanabira.kazuOf(kazu, if Ui.isOmoiTanmatsu() then hana.TouchBai else 1)
	local aki = math.max(0, hana.Saidai - maiKazu)
	if dasuKazu > aki then
		habuita += dasuKazu - aki
		dasuKazu = aki
	end
	kai += 1
	folderOf():SetAttribute("Saigo", dasuKazu)
	if dasuKazu <= 0 then
		kaku()
		return
	end
	local cframe = part.CFrame
	local now = os.clock()
	local created: Mure = {
		hajime = now,
		owari = now + Hanabira.owariOf(hana),
		moto = cframe.Position - Vector3.new(0, takasa, 0),
		migi = cframe.RightVector,
		mae = cframe.LookVector,
		mai = table.create(dasuKazu),
	}
	local function rand(): number
		return rng:NextNumber()
	end
	for index = 1, dasuKazu do
		local tane = Hanabira.tane(rand, hirogari, radius, takasa, hana)
		local petal = buhin()
		petal.Size = Vector3.new(hana.Nagasa * tane.okisa, hana.Atsumi, hana.Haba * tane.okisa)
		petal.Color = iro:Lerp(iro2, tane.iro)
		petal.Transparency = 1
		created.mai[index] = { part = petal, tane = tane, toumei = 1 }
	end
	maiKazu += dasuKazu
	table.insert(mure, created)
	kaku()
end

local parts: { BasePart } = {}
local cframes: { CFrame } = {}

local function step()
	if #mure == 0 then
		return
	end
	local now = os.clock()
	local hana = Config.Kata.Hanafubuki.Hanabira
	table.clear(parts)
	table.clear(cframes)
	for ban = #mure, 1, -1 do
		local item = mure[ban]
		if now >= item.owari then
			for _, mai in item.mai do
				modosu(mai.part)
			end
			maiKazu -= #item.mai
			table.remove(mure, ban)
			kaku()
			continue
		end
		local t = now - item.hajime
		for _, mai in item.mai do
			local jotai = Hanabira.jotaiOf(mai.tane, t, hana)
			local toumei = if jotai
				then math.max(hana.Usui, math.floor(jotai.toumei / TOUMEI_KIZAMI + 0.5) * TOUMEI_KIZAMI)
				else 1
			if toumei ~= mai.toumei then
				mai.toumei = toumei
				mai.part.Transparency = toumei
			end
			if jotai then
				local k = jotai.kaiten
				table.insert(parts, mai.part)
				table.insert(
					cframes,
					CFrame.new(item.moto + item.migi * jotai.migi + Vector3.yAxis * jotai.ue + item.mae * jotai.mae)
						* CFrame.Angles(k.x, k.y, k.z)
				)
			end
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local function miru(child: Instance)
	if child.Name ~= AIZU or not child:IsA("Model") then
		return
	end
	-- 部品と値が届くのを少し待つ（モデルが先に写ることがある）
	task.spawn(function()
		local deadline = os.clock() + 1
		while
			child.Parent
			and os.clock() < deadline
			and (not child:FindFirstChildWhichIsA("BasePart") or child:GetAttribute("Hanabira") == nil)
		do
			task.wait()
		end
		if child.Parent then
			dasu(child)
		end
	end)
end

function HanabiraController.start()
	folderOf()
	kaku()
	workspace.ChildAdded:Connect(miru)
	RunService.Heartbeat:Connect(step)
end

return HanabiraController
