--!strict
-- 伊賀2 の新しい配置の城の見た目の組み立て（Iga2ShinShiroKumitate.luau）の検査（#154）。部品の並びから組んだ Instance が、
-- 向きの順・形・見た目だけの決まり・炎と明かり・まとまりの届き方のとおりであることを、@lune/roblox の Instance で確かめる。
-- サーバー（床の上の面の高さを足す）と道具（高さ 0）の両方の置き方を見る。Studio の見た目の確かめの代わりにはしない
local Iga2ShinShiro = require("./Iga2ShinShiro")
local Iga2ShinShiroKumitate = require("./Iga2ShinShiroKumitate")
local roblox = require("@lune/roblox")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local api: Iga2ShinShiroKumitate.Api = {
	Instance = roblox.Instance,
	Vector3 = roblox.Vector3,
	Vector2 = roblox.Vector2,
	CFrame = roblox.CFrame,
	Color3 = roblox.Color3,
	Enum = roblox.Enum,
	NumberRange = roblox.NumberRange,
	NumberSequence = roblox.NumberSequence,
	NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	ColorSequence = roblox.ColorSequence,
	ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
}

local function buhin(group: string, name: string, extra: { [string]: any }?): Iga2ShinShiro.Buhin
	local result: any = {
		group = group,
		name = name,
		x = 10,
		y = 5,
		z = -20,
		sx = 4,
		sy = 3,
		sz = 6,
		yaw = 0,
		color = { 236, 232, 222 },
		material = "Plaster",
	}
	for key, value in extra or {} do
		result[key] = value
	end
	return result
end

local function chikai(a: number, b: number): boolean
	return math.abs(a - b) < 0.001
end

local function kazuOf(part: any, className: string): number
	local kazu = 0
	for _, child in part:GetChildren() do
		if child.ClassName == className then
			kazu += 1
		end
	end
	return kazu
end

local list: { Iga2ShinShiro.Buhin } = {
	buhin("Ie1", "Kabe"),
	buhin("Ie1", "Yane", { shape = "Wedge", yaw = 90 }),
	buhin("Ie1", "Hashira", { shape = "Cylinder", sx = 8, sy = 1, sz = 1, roll = 90 }),
	buhin("Ie1", "Hari", { yaw = 30, pitch = 20, roll = -40 }),
	buhin("Ie1", "Ha", { shape = "Ball", sx = 5, sy = 5, sz = 5, material = "LeafyGrass" }),
	buhin("Ie1", "Mado", { material = "Neon", sx = 4, sy = 2, sz = 0.3 }),
	buhin("Ie1", "Byo", { sx = 0.9, sy = 0.9, sz = 0.9, material = "Metal" }),
	buhin("Ie1", "Hi", { sx = 1, sy = 1, sz = 1, transparency = 1, honoo = { okisa = 3, kemuri = true } }),
	buhin("Ie1", "HiChiisai", { sx = 1, sy = 1, sz = 1, transparency = 1, honoo = { okisa = 1, kemuri = false } }),
	buhin("Ie1", "HiOkii", { sx = 1, sy = 1, sz = 1, transparency = 1, honoo = { okisa = 7, kemuri = false } }),
	buhin("Kagaribi1", "Hi", {
		sx = 1,
		sy = 1,
		sz = 1,
		transparency = 1,
		honoo = { okisa = 1, kemuri = false },
		akari = { range = 28, brightness = 2, color = { 255, 150, 70 } },
	}),
	buhin("Toro1", "Hibukuro", {
		material = "Neon",
		transparency = 0.15,
		akari = { range = 20, brightness = 1.4, color = { 255, 180, 110 } },
	}),
	buhin("Tenshu", "Kai1", { tooku = true }),
	buhin("Tenshu", "Kai2", { tooku = true }),
	buhin("Jimen", "Honmaru", { y = -0.05, sy = 0.2 }),
}

test(
	"まとまりごとの Model（Atomic。tooku の部品を持つまとまりは Persistent）に、部品 1 つを Part 1 つで組む",
	function()
		local folder, naiyo = Iga2ShinShiroKumitate.kumu(api, list, 0, 0, 0)
		expect(folder.Name).toBe(Iga2ShinShiro.FOLDER)
		expect(folder.Parent).toBe(nil)
		expect(folder:GetAttribute(Iga2ShinShiro.MARK)).toBe(Iga2ShinShiro.VERSION)
		expect(folder:GetAttribute("Kazu")).toBe(#list)
		expect(folder:GetAttribute("Akari")).toBe(5)
		expect(folder:GetAttribute("Honoo")).toBe(4)
		expect(naiyo).toEqual({ buhin = #list, matomari = 5, akari = 5, honoo = 4, kemuri = 1, tooku = 1 })
		expect(#folder:GetChildren()).toBe(5)
		local parts = 0
		for _, model in folder:GetChildren() do
			expect(model:IsA("Model")).toBe(true)
			local mode = if model.Name == "Tenshu"
				then roblox.Enum.ModelStreamingMode.Persistent
				else roblox.Enum.ModelStreamingMode.Atomic
			expect((model :: any).ModelStreamingMode).toBe(mode)
			for _, part in model:GetChildren() do
				parts += 1
				expect(part.ClassName).toBe("Part")
				local p: any = part
				-- 見た目だけ
				expect(p.Anchored).toBe(true)
				expect(p.CanCollide).toBe(false)
				expect(p.CanTouch).toBe(false)
				expect(p.CanQuery).toBe(false)
			end
		end
		expect(parts).toBe(#list)
	end
)

test(
	"位置は区画の中心と床の上の面の高さを足し、向きは yaw・pitch・roll の順。形は Shape に写す",
	function()
		-- サーバーの置き方（区画の中心 (0, -4500)、床の上の面 2）
		local folder = Iga2ShinShiroKumitate.kumu(api, list, 100, 2, -4500)
		local ie = folder:FindFirstChild("Ie1") :: any
		local kabe = ie:FindFirstChild("Kabe")
		local p = kabe.CFrame.Position
		expect({ p.X, p.Y, p.Z }).toEqual({ 110, 7, -4520 })
		expect({ kabe.Size.X, kabe.Size.Y, kabe.Size.Z }).toEqual({ 4, 3, 6 })
		expect(kabe.Shape).toBe(roblox.Enum.PartType.Block)
		expect(kabe.Material).toBe(roblox.Enum.Material.Plaster)
		expect(kabe.Transparency).toBe(0)
		expect(kabe.CastShadow).toBe(true)
		-- くさび: ローカルの +Z（高い端）は、yaw 90 で東（+X）を向く
		local yane = ie:FindFirstChild("Yane")
		expect(yane.Shape).toBe(roblox.Enum.PartType.Wedge)
		expect(chikai(yane.CFrame.ZVector.X, 1) and chikai(yane.CFrame.ZVector.Z, 0)).toBe(true)
		-- 円柱: 軸（ローカルの X）は、roll 90 で上を向く
		local hashira = ie:FindFirstChild("Hashira")
		expect(hashira.Shape).toBe(roblox.Enum.PartType.Cylinder)
		expect(chikai(hashira.CFrame.XVector.Y, 1)).toBe(true)
		expect(ie:FindFirstChild("Ha").Shape).toBe(roblox.Enum.PartType.Ball)
		-- 傾けた部品: CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, roll)
		local hari = ie:FindFirstChild("Hari")
		local want = roblox.CFrame.new(110, 7, -4520)
			* roblox.CFrame.Angles(0, math.rad(30), 0)
			* roblox.CFrame.Angles(math.rad(20), 0, math.rad(-40))
		for _, jiku in { "XVector", "YVector", "ZVector" } do
			local a, b = (hari.CFrame :: any)[jiku], (want :: any)[jiku]
			expect(chikai(a.X, b.X) and chikai(a.Y, b.Y) and chikai(a.Z, b.Z)).toBe(true)
		end
		-- 外接の箱（Iga2ShinShiro.hakoOf・takasaOf）は、組んだ部品の角を含む
		local x0, x1, z0, z1 = Iga2ShinShiro.hakoOf(list[4])
		local y0, y1 = Iga2ShinShiro.takasaOf(list[4])
		for _, kado in { { 1, 1, 1 }, { -1, 1, -1 }, { 1, -1, -1 }, { -1, -1, 1 } } do
			local q = hari.CFrame * roblox.Vector3.new(kado[1] * 2, kado[2] * 1.5, kado[3] * 3)
			expect(q.X - 100 >= x0 - 0.001 and q.X - 100 <= x1 + 0.001).toBe(true)
			expect(q.Y - 2 >= y0 - 0.001 and q.Y - 2 <= y1 + 0.001).toBe(true)
			expect(q.Z + 4500 >= z0 - 0.001 and q.Z + 4500 <= z1 + 0.001).toBe(true)
		end
		-- 影を落とさない物: 平たい物・見えない物・光る物・細かい物
		expect(folder:FindFirstChild("Jimen"):FindFirstChild("Honmaru").CastShadow).toBe(false)
		expect(ie:FindFirstChild("Hi").CastShadow).toBe(false)
		expect(ie:FindFirstChild("Mado").CastShadow).toBe(false)
		expect(ie:FindFirstChild("Byo").CastShadow).toBe(false)
	end
)

test(
	"炎は炎・火の粉の ParticleEmitter と明かり 1 つ（煙は kemuri のときだけ）。明かりは影なしで、Range は 60 まで",
	function()
		local folder = Iga2ShinShiroKumitate.kumu(api, list, 0, 0, 0)
		local ie = folder:FindFirstChild("Ie1") :: any
		local hi = ie:FindFirstChild("Hi")
		expect(hi.Transparency).toBe(1)
		expect(kazuOf(hi, "ParticleEmitter")).toBe(3)
		expect(kazuOf(hi, "PointLight")).toBe(1)
		expect(kazuOf(hi, "Fire") + kazuOf(hi, "Smoke")).toBe(0)
		local honoo = hi:FindFirstChild("Honoo")
		expect(honoo.Texture).toBe("rbxasset://textures/particles/fire_main.dds")
		expect(honoo.LightEmission).toBe(1)
		expect(honoo.LightInfluence).toBe(0)
		expect(honoo.Rate).toBe(48)
		expect(hi:FindFirstChild("Hinoko").Texture).toBe("rbxasset://textures/particles/sparkles_main.dds")
		expect(hi:FindFirstChild("Kemuri").Texture).toBe("rbxasset://textures/particles/smoke_main.dds")
		local light = hi:FindFirstChildOfClass("PointLight")
		expect(light.Shadows).toBe(false)
		expect(light.Range).toBe(50)
		local iro = light.Color
		expect(chikai(iro.R * 255, 255) and chikai(iro.G * 255, 150) and chikai(iro.B * 255, 70)).toBe(true)
		-- 煙なしの小さい炎
		local chiisai = ie:FindFirstChild("HiChiisai")
		expect(kazuOf(chiisai, "ParticleEmitter")).toBe(2)
		expect(chiisai:FindFirstChild("Kemuri")).toBe(nil)
		expect(chiisai:FindFirstChildOfClass("PointLight").Range).toBe(26)
		-- 大きい炎は、明かりの Range と粒の数を上限で止める
		local okii = ie:FindFirstChild("HiOkii")
		expect(okii:FindFirstChildOfClass("PointLight").Range).toBe(60)
		expect(okii:FindFirstChild("Honoo").Rate).toBe(72)
		-- 炎と明かりの両方を持つ部品は、明かり 1 つで、akari の値を使う
		local kagaribi = (folder:FindFirstChild("Kagaribi1") :: any):FindFirstChild("Hi")
		expect(kazuOf(kagaribi, "PointLight")).toBe(1)
		expect(kazuOf(kagaribi, "ParticleEmitter")).toBe(2)
		expect(kagaribi:FindFirstChildOfClass("PointLight").Range).toBe(28)
		-- 明かりだけ（石灯籠の火袋）
		local hibukuro = (folder:FindFirstChild("Toro1") :: any):FindFirstChild("Hibukuro")
		expect(kazuOf(hibukuro, "PointLight")).toBe(1)
		expect(kazuOf(hibukuro, "ParticleEmitter")).toBe(0)
		local akari = hibukuro:FindFirstChildOfClass("PointLight")
		expect(akari.Range).toBe(20)
		expect(chikai(akari.Brightness, 1.4)).toBe(true)
		expect(akari.Shadows).toBe(false)
		expect(chikai(hibukuro.Transparency, 0.15)).toBe(true)
		-- 炎も明かりも無い部品には何も付けない
		expect(#ie:FindFirstChild("Kabe"):GetChildren()).toBe(0)
	end
)

test(
	"サーバー（KukakuService.tsukuruShiro）と道具（iga2shin_kukaku.luau）は、同じこの組み立てを呼ぶ",
	function()
		local server = testkit.readFile("src/server/Services/KukakuService.luau") :: string
		local dogu = testkit.readFile("tools/place/iga2shin_kukaku.luau") :: string
		expect(string.find(server, "ReplicatedStorage.Shared.Iga2ShinShiroKumitate", 1, true) ~= nil).toBe(true)
		expect(string.find(server, "Kumitate.kumu(", 1, true) ~= nil).toBe(true)
		expect(string.find(dogu, "env.kumitate.kumu(", 1, true) ~= nil).toBe(true)
		-- 前の版の炎（Fire・Smoke の Instance）を、どちらも作らない
		for _, source in { server, dogu } do
			expect(string.find(source, 'Instance.new("Fire")', 1, true)).toBe(nil)
			expect(string.find(source, 'Instance.new("Smoke")', 1, true)).toBe(nil)
		end
	end
)
