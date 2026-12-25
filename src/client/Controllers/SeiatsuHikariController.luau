--!strict
-- 拠点の所属が替わった瞬間に、床を新しい軍の色の光が走る見た目（#637 の PM判断 2026-12-25）。制圧の知らせは画面の帯だけで、
-- 立っている場所では床の色が黙って替わるだけだったので、落とした手応えを足元にも出す。
--
-- - 拠点の中心から四辺へ光の枠を 1 つ広げ、届いた四辺の線を白く光らせて軍の色へ戻し、線から粒を立ち上らせる。床の全面は光らせない
--   （画面の半分が 1 色になり、敵と技が見えなくなった）
-- - 床の板と線は KyotenService が置いた物（workspace の KyotenMarkers）。色と所属はサーバーのままで、ここは線の透け具合と色を
--   自分の画面で短く動かして元へ戻すだけ
-- - 音は出さない（制圧の知らせの音は HokokuOtoKanri）。遠い拠点では出さない。値は Config.luau の SeiatsuHikari 節
-- - 出撃で拠点を作ったとき（初めて読んだ所属）は出さない

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Colors = require(ReplicatedStorage.Shared.Colors)
local Config = require(ReplicatedStorage.Shared.Config)
local Gun = require(ReplicatedStorage.Shared.Gun)

local SeiatsuHikariController = {}

local FUCHI = "Fuchi"
local SHIRO = Color3.new(1, 1, 1)

local function tsubuOf(fuchi: BasePart, iro: Color3)
	local params = Config.SeiatsuHikari.Tsubu
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "SeiatsuTsubu"
	emitter.Enabled = false
	emitter.Color = ColorSequence.new(SHIRO, iro)
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Speed = NumberRange.new(params.Hayasa.Min, params.Hayasa.Max)
	emitter.Lifetime = NumberRange.new(params.Byo.Min, params.Byo.Max)
	emitter.SpreadAngle = Vector2.new(params.Hiroge, params.Hiroge)
	emitter.Drag = params.Teikou
	emitter.Size = NumberSequence.new(params.Ookisa, 0)
	emitter.Parent = fuchi
	local nagasa = math.max(fuchi.Size.X, fuchi.Size.Z)
	emitter:Emit(math.clamp(math.round(nagasa * params.PerStud), 1, params.Jogen))
	task.delay(params.Byo.Max + 0.1, function()
		emitter:Destroy()
	end)
end

local function itaOf(name: string, iro: Color3, toumei: number): Part
	local ita = Instance.new("Part")
	ita.Name = name
	ita.Anchored = true
	ita.CanCollide = false
	ita.CanTouch = false
	ita.CanQuery = false
	ita.CastShadow = false
	ita.Material = Enum.Material.Neon
	ita.Color = iro
	ita.Transparency = toumei
	return ita
end

-- 中心から四辺へ、四角い枠を 1 つ広げる。枠の 4 本は、四辺の線（fuchi）の場所と長さへ向けて動かす
local function hirogeru(ban: BasePart, fuchi: { BasePart }, iro: Color3)
	local params = Config.SeiatsuHikari.Waku
	local ugoki = TweenInfo.new(params.Hirogaru, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, saki in fuchi do
		local yokonaga = saki.Size.X >= saki.Size.Z
		local haba = params.Haba
		local ita = itaOf("SeiatsuNami", iro, params.Toumei)
		ita.Size = Vector3.new(haba, ban.Size.Y, haba)
		ita.CFrame = ban.CFrame * CFrame.new(0, params.Uki, 0)
		ita.Parent = workspace
		local hirogari = TweenService:Create(ita, ugoki, {
			Size = if yokonaga
				then Vector3.new(saki.Size.X, ban.Size.Y, haba)
				else Vector3.new(haba, ban.Size.Y, saki.Size.Z),
			CFrame = saki.CFrame * CFrame.new(0, params.Uki, 0),
		})
		hirogari.Completed:Connect(function()
			ita:Destroy()
		end)
		hirogari:Play()
	end
end

local function hikaraseru(ban: BasePart, iro: Color3)
	local params = Config.SeiatsuHikari
	local fuchi: { BasePart } = {}
	for _, child in ban:GetChildren() do
		if child:IsA("BasePart") and child.Name == FUCHI then
			table.insert(fuchi, child)
		end
	end
	hirogeru(ban, fuchi, iro:Lerp(SHIRO, params.Waku.Shiro))
	task.delay(params.Waku.Hirogaru, function()
		for _, sen in fuchi do
			sen.Transparency = 0
			sen.Color = SHIRO
			TweenService:Create(sen, TweenInfo.new(params.Fuchi, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Transparency = Config.Kyoten.BanFuchi.Toumei,
				Color = iro,
			}):Play()
			tsubuOf(sen, iro)
		end
	end)
end

local function mihari(kyoten: Instance)
	local mae = kyoten:GetAttribute("Gun")
	kyoten:GetAttributeChangedSignal("Gun"):Connect(function()
		local gun = kyoten:GetAttribute("Gun")
		if gun == mae or not Gun.isGun(gun) then
			return
		end
		local hajimete = mae == nil
		mae = gun
		if hajimete then
			return
		end
		local markers = workspace:FindFirstChild("KyotenMarkers")
		local ban = if markers then markers:FindFirstChild(kyoten.Name) else nil
		local camera = workspace.CurrentCamera
		if not ban or not ban:IsA("BasePart") or not camera then
			return
		end
		if (ban.Position - camera.CFrame.Position).Magnitude > Config.SeiatsuHikari.Kyori then
			return
		end
		hikaraseru(ban, Colors.Gun[gun :: Gun.Gun])
	end)
end

function SeiatsuHikariController.start()
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("Kyoten")
		folder.ChildAdded:Connect(mihari)
		for _, kyoten in folder:GetChildren() do
			mihari(kyoten)
		end
	end)
end

return SeiatsuHikariController
