--!strict
-- 火をつける所（#702。src/shared/HiTsuke.luau）の、サーバーが ReplicatedStorage に置いた表を読む口。目標の光
-- （MokuhyoHikariController）・ミニマップの丸（MinimapController）・燃える城（ShiroHonooController）が、ここから場所と火の有無を
-- 引く。読むだけで、判断は持たない

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HiTsuke = require(ReplicatedStorage.Shared.HiTsuke)

local HiTsukeKanri = {}

-- 火をつける所 id の足もとの位置。出撃したステージに無ければ nil
function HiTsukeKanri.ichiOf(id: string): Vector3?
	local folder = ReplicatedStorage:FindFirstChild(HiTsuke.FOLDER)
	local config = if folder then folder:FindFirstChild(id) else nil
	local position = if config then config:GetAttribute("Position") else nil
	if not config or typeof(position) ~= "Vector2" then
		return nil
	end
	local bottom = config:GetAttribute("Bottom")
	return Vector3.new(position.X, if type(bottom) == "number" then bottom else 0, position.Y)
end

-- 火がついた所の ID の集まり（1 つも無ければ空）
function HiTsukeKanri.tsuita(): { [string]: boolean }
	local result: { [string]: boolean } = {}
	local folder = ReplicatedStorage:FindFirstChild(HiTsuke.FOLDER)
	for _, config in if folder then folder:GetChildren() else {} do
		if config:GetAttribute(HiTsuke.TSUITA_ATTRIBUTE) == true then
			result[config.Name] = true
		end
	end
	return result
end

return HiTsukeKanri
