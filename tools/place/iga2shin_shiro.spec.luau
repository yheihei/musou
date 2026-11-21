--!strict
-- 伊賀2 の新しい配置の城の道具（iga2shin_shiro.luau）の検査（#154）。配置の構成（src/shared/Haichi.luau の Iga2Shin）から組んだ
-- 部品が、灰箱の寸法と道筋を変えないこと（門の口・道・拠点の中を塞がない、区画の外へ出ない）と、開かない門が兵站だけの
-- つながりの所にあることを確かめる。Studio の見た目の確かめの代わりにはしない
local Config = require("../../src/shared/Config")
local Haichi = require("../../src/shared/Haichi")
local Iga2ShinShiro = require("./iga2shin_shiro")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local haichi = Haichi.get("Iga2Shin") :: Haichi.Haichi
local kosei = Iga2ShinShiro.koseiOf(haichi) :: Iga2ShinShiro.Kosei
local list = Iga2ShinShiro.buhinOf(kosei)

-- 平たい物（地面の色・道）か
local function hiratai(buhin: Iga2ShinShiro.Buhin): boolean
	return buhin.y + buhin.sy / 2 <= Iga2ShinShiro.HIRATAI
end

-- 部品の水平の箱が、四角 (minX, maxX, minZ, maxZ) と重なるか
local function kasanaru(buhin: Iga2ShinShiro.Buhin, minX: number, maxX: number, minZ: number, maxZ: number): boolean
	local x0, x1, z0, z1 = Iga2ShinShiro.hakoOf(buhin)
	return x0 < maxX and x1 > minX and z0 < maxZ and z1 > minZ
end

-- 点 (x, z) から線分 (ax, az)-(bx, bz) までの距離
local function senKyori(x: number, z: number, ax: number, az: number, bx: number, bz: number): number
	local dx, dz = bx - ax, bz - az
	local nagasa2 = dx * dx + dz * dz
	local t = if nagasa2 > 0 then math.clamp(((x - ax) * dx + (z - az) * dz) / nagasa2, 0, 1) else 0
	local px, pz = ax + dx * t - x, az + dz * t - z
	return math.sqrt(px * px + pz * pz)
end

local function groupKazu(prefix: string): number
	local found: { [string]: boolean } = {}
	local kazu = 0
	for _, buhin in list do
		if string.sub(buhin.group, 1, #prefix) == prefix and not found[buhin.group] then
			found[buhin.group] = true
			kazu += 1
		end
	end
	return kazu
end

test(
	"門の壁の寸法は Config の Mon 節と同じで、構成は拠点 11・門 4・兵站だけのつながり 2",
	function()
		expect(Iga2ShinShiro.KABE_TAKASA).toBe(Config.Mon.Takasa)
		expect(Iga2ShinShiro.KABE_ATSUSA).toBe(Config.Mon.Atsusa)
		local kyoten = 0
		for _ in kosei.kyoten do
			kyoten += 1
		end
		expect(kyoten).toBe(11)
		expect(#kosei.mon).toBe(4)
		expect(#kosei.heitanTsunagari).toBe(2)
		expect(kosei.kukakuSizeX).toBe(800)
		expect(kosei.kukakuSizeZ).toBe(1300)
	end
)

test(
	"同じ構成からは同じ部品が組め、数は上限の内。まとまりの中で名前が重ならない",
	function()
		expect(Iga2ShinShiro.buhinOf(kosei)).toEqual(list)
		expect(#list > 300).toBe(true)
		expect(#list <= Iga2ShinShiro.BUHIN_MAX).toBe(true)
		local names: { [string]: boolean } = {}
		for _, buhin in list do
			local key = `{buhin.group}/{buhin.name}`
			expect(names[key]).toBe(nil)
			names[key] = true
			expect(buhin.sx >= 0.2 and buhin.sy >= 0.2 and buhin.sz >= 0.2).toBe(true)
			expect(buhin.sx <= 2048 and buhin.sy <= 2048 and buhin.sz <= 2048).toBe(true)
			expect(#buhin.color).toBe(3)
			-- 床に埋めない
			expect(buhin.y - buhin.sy / 2 >= 0).toBe(true)
		end
	end
)

test("どの部品も区画の中に収まる", function()
	local hanX, hanZ = kosei.kukakuSizeX / 2, kosei.kukakuSizeZ / 2
	for _, buhin in list do
		local x0, x1, z0, z1 = Iga2ShinShiro.hakoOf(buhin)
		expect(x0 >= -hanX and x1 <= hanX and z0 >= -hanZ and z1 <= hanZ).toBe(true)
	end
end)

test(
	"門の口には、扉の高さより下に物を置かない（道と地面の色を除く）。口の上を櫓が渡る",
	function()
		for _, mon in kosei.mon do
			local han = mon.haba / 2
			local watari = false
			for _, buhin in list do
				if hiratai(buhin) or not kasanaru(buhin, mon.x - han, mon.x + han, mon.z - 12, mon.z + 12) then
					continue
				end
				-- 口の上にあるのは、扉の高さより上の物だけ
				expect(buhin.y - buhin.sy / 2 >= Iga2ShinShiro.KABE_TAKASA).toBe(true)
				watari = true
			end
			expect(watari).toBe(true)
		end
		expect(groupKazu("Yaguramon")).toBe(4)
	end
)

test(
	"道（つながりの線）の上には、扉の高さより下に物を置かない。道の帯はつながりの区間の数だけある",
	function()
		local kukan = 0
		for _, tsunagari in kosei.tsunagari do
			local a, b = kosei.kyoten[tsunagari.kyotenA], kosei.kyoten[tsunagari.kyotenB]
			local points = { { x = a.x, z = a.z } }
			for _, point in tsunagari.keiyuten or {} do
				table.insert(points, { x = point.x, z = point.z })
			end
			table.insert(points, { x = b.x, z = b.z })
			for index = 1, #points - 1 do
				kukan += 1
				local p, q = points[index], points[index + 1]
				for _, buhin in list do
					if hiratai(buhin) or buhin.y - buhin.sy / 2 >= Iga2ShinShiro.KABE_TAKASA then
						continue
					end
					-- 箱の四隅と中心のどれも、道の中心線から MICHI_AKI より離れている
					local x0, x1, z0, z1 = Iga2ShinShiro.hakoOf(buhin)
					local chikai = math.huge
					for _, kado in { { x0, z0 }, { x1, z0 }, { x1, z1 }, { x0, z1 }, { buhin.x, buhin.z } } do
						chikai = math.min(chikai, senKyori(kado[1], kado[2], p.x, p.z, q.x, q.z))
					end
					-- 道が箱を横切る場合（四隅が両側に離れている長い壁など）も拾う: 道の両端と中点から箱までの距離
					for _, ten in { { p.x, p.z }, { q.x, q.z }, { (p.x + q.x) / 2, (p.z + q.z) / 2 } } do
						local dx = math.max(x0 - ten[1], 0, ten[1] - x1)
						local dz = math.max(z0 - ten[2], 0, ten[2] - z1)
						chikai = math.min(chikai, math.sqrt(dx * dx + dz * dz))
					end
					if chikai < Iga2ShinShiro.MICHI_AKI then
						error(
							`{buhin.group}/{buhin.name} が道 {tsunagari.kyotenA}-{tsunagari.kyotenB} にかかる（{chikai}）`
						)
					end
				end
			end
		end
		local michi = 0
		for _, buhin in list do
			if buhin.group == "Michi" then
				michi += 1
				expect(hiratai(buhin)).toBe(true)
				expect(buhin.sx).toBe(Iga2ShinShiro.MICHI_HABA)
			end
		end
		expect(michi).toBe(kukan)
	end
)

test(
	"拠点の範囲の中に立つのは、その拠点の物見櫓と柵だけ（地面の色と道を除く）。物見櫓は拠点ごとに 1 つ",
	function()
		for id, item in kosei.kyoten do
			local dai = 0
			for _, buhin in list do
				if buhin.group == `Toride{id}` then
					if buhin.name == "Dai" then
						dai += 1
					end
					continue
				end
				if hiratai(buhin) then
					continue
				end
				-- 範囲の縁から 1 だけ内側の四角と重ならない
				local naka = kasanaru(
					buhin,
					item.x - item.sizeX / 2 + 1,
					item.x + item.sizeX / 2 - 1,
					item.z - item.sizeZ / 2 + 1,
					item.z + item.sizeZ / 2 - 1
				)
				if naka then
					error(`{buhin.group}/{buhin.name} が拠点 {id} の範囲の中にある`)
				end
			end
			expect(dai).toBe(1)
		end
	end
)

test(
	"開かない門は、兵站だけのつながりが二の門の壁を越える (-120, 0) に 1 つ。口は開けず、扉が壁の両面を塞ぐ",
	function()
		expect(groupKazu("AkazuNoMon")).toBe(1)
		local tobira = {}
		for _, buhin in list do
			if buhin.group == "AkazuNoMonMon2" and buhin.name:sub(1, 6) == "Tobira" then
				table.insert(tobira, buhin)
			end
		end
		expect(#tobira).toBe(2)
		local kita, minami = false, false
		for _, buhin in tobira do
			expect(buhin.x).toBe(-120)
			-- 地面から扉の高さの近くまで塞ぐ
			expect(buhin.y - buhin.sy / 2).toBe(0)
			expect(buhin.y + buhin.sy / 2 >= 20).toBe(true)
			-- 石垣（壁の中心から厚みの半分 + 2）より外の面にある
			expect(math.abs(buhin.z) - buhin.sz / 2 >= Iga2ShinShiro.KABE_ATSUSA / 2 + 2).toBe(true)
			kita = kita or buhin.z < 0
			minami = minami or buhin.z > 0
		end
		expect(kita and minami).toBe(true)
		-- 遊べる門（二の門の口は x 230）とは離れている
		for _, mon in kosei.mon do
			expect(math.abs(mon.x - -120) > mon.haba or mon.z ~= 0).toBe(true)
		end
		-- 兵站だけのつながりには道の帯を敷かない
		for _, buhin in list do
			if buhin.group == "Michi" then
				expect(buhin.name == "Toride1_Toride8" or buhin.name == "Toride3_Toride8").toBe(false)
			end
		end
	end
)

test(
	"天守は 1 つで、拠点の範囲より高く、炎は天守の上の階と城の中の味方拠点の物見櫓にだけ付く",
	function()
		local takai = 0
		local hi: { string } = {}
		for _, buhin in list do
			if buhin.group == "Tenshu" then
				takai = math.max(takai, buhin.y + buhin.sy / 2)
			end
			if buhin.hi then
				table.insert(hi, `{buhin.group}/{buhin.name}`)
			end
		end
		expect(takai > 50).toBe(true)
		table.sort(hi)
		expect(hi).toEqual({ "Tenshu/Noki3", "Tenshu/Noki4", "TorideMikataKyoten/Yane" })
		expect(groupKazu("Sumiyagura")).toBe(8)
	end
)

test("試し置きの外では止まる（編集中のプレース・TAMESHI なし・別のプレース）", function()
	local function env(placeId: number, isRunning: boolean): Iga2ShinShiro.Env
		return {
			placeId = placeId,
			isRunning = isRunning,
			workspace = nil,
			haichi = haichi,
			now = function()
				return "20261121-000000"
			end,
		}
	end
	local hensyu = Iga2ShinShiro.run(env(Iga2ShinShiro.PLACE_ID, false), "place", false)
	expect(string.find(hensyu, "止めた: 編集中のプレースには置けない", 1, true) ~= nil).toBe(true)
	local hensyuTameshi = Iga2ShinShiro.run(env(Iga2ShinShiro.PLACE_ID, false), "place", true)
	expect(string.find(hensyuTameshi, "止めた: 編集中のプレースには置けない", 1, true) ~= nil).toBe(
		true
	)
	local play = Iga2ShinShiro.run(env(Iga2ShinShiro.PLACE_ID, true), "place", false)
	expect(string.find(play, "止めた: テストプレイ中", 1, true) ~= nil).toBe(true)
	local betsu = Iga2ShinShiro.run(env(1, true), "place", true)
	expect(string.find(betsu, "止めた: プレース ID", 1, true) ~= nil).toBe(true)
	local mode = Iga2ShinShiro.run(env(Iga2ShinShiro.PLACE_ID, true), "okosu", true)
	expect(string.find(mode, "止めた: MODE", 1, true) ~= nil).toBe(true)
end)

test(
	"テストプレイの区画へ試し置きでき、置き直しと外すこともできる。部品は見た目だけ（当たり・接触・空間クエリなし）",
	function()
		local roblox = require("@lune/roblox")
		local Instance, Vector3 = roblox.Instance, roblox.Vector3
		local workspace = Instance.new("Folder")
		local stages = Instance.new("Folder")
		stages.Name = "Stages"
		stages.Parent = workspace
		local kukaku = Instance.new("Folder")
		kukaku.Name = "Iga2Shin"
		kukaku.Parent = stages
		local floor = Instance.new("Part")
		floor.Name = "Floor"
		floor.Size = Vector3.new(800, 4, 1300)
		floor.Position = Vector3.new(0, -2, -4500)
		floor.Parent = kukaku
		local e: Iga2ShinShiro.Env = {
			placeId = Iga2ShinShiro.PLACE_ID,
			isRunning = true,
			workspace = workspace,
			haichi = haichi,
			now = function()
				return "20261121-000000"
			end,
		}
		local check = Iga2ShinShiro.run(e, "check", true)
		expect(string.find(check, "確かめただけ", 1, true) ~= nil).toBe(true)
		expect(kukaku:FindFirstChild("Shiro")).toBe(nil)
		local placed = Iga2ShinShiro.run(e, "place", true)
		expect(string.find(placed, "置いた", 1, true) ~= nil).toBe(true)
		local shiro = kukaku:FindFirstChild("Shiro") :: any
		expect(shiro ~= nil).toBe(true)
		expect(shiro:GetAttribute(Iga2ShinShiro.MARK)).toBe(Iga2ShinShiro.VERSION)
		local parts, hi = 0, 0
		for _, d in shiro:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
				expect(d.Anchored).toBe(true)
				expect(d.CanCollide).toBe(false)
				expect(d.CanTouch).toBe(false)
				expect(d.CanQuery).toBe(false)
				-- 区画の中心（床の中心）へずらしてある
				expect(math.abs(d.CFrame.Position.X) <= 400 and math.abs(d.CFrame.Position.Z + 4500) <= 650).toBe(true)
				expect(d.CFrame.Position.Y >= 0).toBe(true)
			elseif d:IsA("Fire") then
				hi += 1
			end
		end
		expect(parts).toBe(#list)
		expect(hi).toBe(3)
		-- 置き直しても 1 つだけ
		Iga2ShinShiro.run(e, "place", true)
		local kazu = 0
		for _, child in kukaku:GetChildren() do
			if child.Name == "Shiro" then
				kazu += 1
			end
		end
		expect(kazu).toBe(1)
		-- 印の無い Shiro は上書きしない
		local removed = Iga2ShinShiro.run(e, "remove", true)
		expect(string.find(removed, "外した", 1, true) ~= nil).toBe(true)
		expect(kukaku:FindFirstChild("Shiro")).toBe(nil)
		local te = Instance.new("Folder")
		te.Name = "Shiro"
		te.Parent = kukaku
		local tomeru = Iga2ShinShiro.run(e, "place", true)
		expect(string.find(tomeru, "印なし", 1, true) ~= nil).toBe(true)
		-- 床の大きさが構成と違えば止まる
		te:Destroy()
		floor.Size = Vector3.new(600, 4, 1300)
		local chigau = Iga2ShinShiro.run(e, "place", true)
		expect(string.find(chigau, "床の大きさ", 1, true) ~= nil).toBe(true)
	end
)
