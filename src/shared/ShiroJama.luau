--!strict
-- 城の見た目の並びへ物を後から足す時の、邪魔になる箱（部品の外接の箱。立体）の升目（#373・#374）。Roblox に依存しない。
-- 並びの平たくない部品を全部入れて作り、足す物の箱がどれかと立体で重なるかを引く。足した物も入れていく
local Iga2ShinShiro = require("./Iga2ShinShiro")

local ShiroJama = {}

-- 升目の一辺（スタッド）
ShiroJama.MASU = 40

export type Jama = { masu: { [number]: { { number } } } }

local function keyOf(ix: number, iz: number): number
	return ix * 4096 + iz
end

-- 箱（x0, x1, z0, z1, y0, y1）を足す
function ShiroJama.tasu(jama: Jama, x0: number, x1: number, z0: number, z1: number, y0: number, y1: number)
	local hako = { x0, x1, z0, z1, y0, y1 }
	for ix = math.floor(x0 / ShiroJama.MASU), math.floor(x1 / ShiroJama.MASU) do
		for iz = math.floor(z0 / ShiroJama.MASU), math.floor(z1 / ShiroJama.MASU) do
			local key = keyOf(ix, iz)
			local list = jama.masu[key]
			if not list then
				list = {}
				jama.masu[key] = list
			end
			table.insert(list, hako)
		end
	end
end

-- 部品の外接の箱（x0, x1, z0, z1, 下の端, 上の端）
function ShiroJama.hakoOf(buhin: Iga2ShinShiro.Buhin): (number, number, number, number, number, number)
	local x0, x1, z0, z1 = Iga2ShinShiro.hakoOf(buhin)
	local y0, y1 = Iga2ShinShiro.takasaOf(buhin)
	return x0, x1, z0, z1, y0, y1
end

-- 部品を足す（平たい物 = 上の端が Iga2ShinShiro.HIRATAI 以下は足さない）
function ShiroJama.buhinTasu(jama: Jama, buhin: Iga2ShinShiro.Buhin)
	local x0, x1, z0, z1, y0, y1 = ShiroJama.hakoOf(buhin)
	if y1 > Iga2ShinShiro.HIRATAI then
		ShiroJama.tasu(jama, x0, x1, z0, z1, y0, y1)
	end
end

-- 並び list の平たくない部品を入れた升目
function ShiroJama.new(list: { Iga2ShinShiro.Buhin }): Jama
	local jama: Jama = { masu = {} }
	for _, buhin in list do
		ShiroJama.buhinTasu(jama, buhin)
	end
	return jama
end

-- 箱が、入れた箱のどれかと立体で重なるか
function ShiroJama.aru(jama: Jama, x0: number, x1: number, z0: number, z1: number, y0: number, y1: number): boolean
	for ix = math.floor(x0 / ShiroJama.MASU), math.floor(x1 / ShiroJama.MASU) do
		for iz = math.floor(z0 / ShiroJama.MASU), math.floor(z1 / ShiroJama.MASU) do
			for _, j in jama.masu[keyOf(ix, iz)] or {} do
				if x0 < j[2] and x1 > j[1] and z0 < j[4] and z1 > j[3] and y0 < j[6] and y1 > j[5] then
					return true
				end
			end
		end
	end
	return false
end

-- 並び list の from 番目から後ろの部品が、入れた箱のどれかと立体で重なるか（平たい物は見ない）
function ShiroJama.buhinAru(jama: Jama, list: { Iga2ShinShiro.Buhin }, from: number): boolean
	for index = from, #list do
		local x0, x1, z0, z1, y0, y1 = ShiroJama.hakoOf(list[index])
		if y1 > Iga2ShinShiro.HIRATAI and ShiroJama.aru(jama, x0, x1, z0, z1, y0, y1) then
			return true
		end
	end
	return false
end

return ShiroJama
