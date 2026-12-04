--!strict
-- 城の炎の形の光る部品（#273。src/shared/Iga2ShinShiro.luau の HonooKata）を、大きさと透明度でゆっくり揺らす。
-- 炎の粒は低い画質で間引かれるので、粒に頼らない炎の見せ方として Neon の舌を揺らす。見た目だけで、サーバーは触らない。
-- 舌は下の端を動かさずに伸び縮みする（元の CFrame から、伸びた分の半分だけ上へずらす）。明かりは足さない

local RunService = game:GetService("RunService")

local ShiroHonooController = {}

local NAME = "HonooKata"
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

function ShiroHonooController.start()
	task.spawn(function()
		local stages = workspace:WaitForChild("Stages", 60)
		if not stages then
			return
		end
		for _, descendant in stages:GetDescendants() do
			add(descendant)
		end
		stages.DescendantAdded:Connect(add)
		RunService.Heartbeat:Connect(function()
			if #items > 0 then
				yurasu()
			end
		end)
	end)
end

return ShiroHonooController
