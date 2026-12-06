--!strict
-- 伊賀2 の新しい配置の城の見た目の組み立て（Iga2ShinShiroKumitate.luau）の検査（#154）。部品の並びから組んだ Instance が、
-- 向きの順・形・見た目だけの決まり・炎と明かり・まとまりの届き方のとおりであることを、@lune/roblox の Instance で確かめる。
-- サーバー（床の上の面の高さを足す）と道具（高さ 0）の両方の置き方を見る。Studio の見た目の確かめの代わりにはしない。
-- Folder の名前・印・版は引数の部品の表から引くこと（#159 の PM判断 2026-12-02）と、伊賀2 の城の組み上がりが変わって
-- いないこと（プレースに印つきの城が置いてある）も確かめる
local Config = require("./Config")
local Haichi = require("./Haichi")
local Iga2ShinShiro = require("./Iga2ShinShiro")
local Iga2ShinShiroKumitate = require("./Iga2ShinShiroKumitate")
local Kamon = require("./Kamon")
local ShiroHyo = require("./ShiroHyo")
local Stages = require("./Stages")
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
		local folder, naiyo = Iga2ShinShiroKumitate.kumu(api, Iga2ShinShiro, list, 0, 0, 0)
		expect(folder.Name).toBe(Iga2ShinShiro.FOLDER)
		expect(folder.Parent).toBe(nil)
		expect(folder:GetAttribute(Iga2ShinShiro.MARK)).toBe(Iga2ShinShiro.VERSION)
		expect(folder:GetAttribute("Kazu")).toBe(#list)
		expect(folder:GetAttribute("Akari")).toBe(5)
		expect(folder:GetAttribute("Honoo")).toBe(4)
		-- 所属で塗り替える印と紋の面（#351）は、欄を持つ部品だけ（この並びには無い）
		expect(naiyo).toEqual({
			buhin = #list,
			matomari = 5,
			akari = 5,
			honoo = 4,
			kemuri = 1,
			tooku = 1,
			iro = 0,
			mon = 0,
			hari = 0,
		})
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
		local folder = Iga2ShinShiroKumitate.kumu(api, Iga2ShinShiro, list, 100, 2, -4500)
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
		local folder = Iga2ShinShiroKumitate.kumu(api, Iga2ShinShiro, list, 0, 0, 0)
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
	"Folder の名前・印・版と、平たい物の高さは、引数の部品の表から引く（伊賀2 の表を直に引かない。#159）",
	function()
		-- 仮の部品の表（本物の登録簿に足さない）。高さ 6 以下を平たい物にする
		local kari: ShiroHyo.KumitateHyo = {
			FOLDER = "KariShiro",
			MARK = "KariShiroMark",
			VERSION = "kari.1",
			HIRATAI = 6,
			takasaOf = function(item)
				return item.y - item.sy / 2, item.y + item.sy / 2
			end,
		}
		local folder, naiyo = Iga2ShinShiroKumitate.kumu(api, kari, list, 0, 0, 0)
		expect(folder.Name).toBe("KariShiro")
		expect(folder:GetAttribute("KariShiroMark")).toBe("kari.1")
		expect(folder:GetAttribute(Iga2ShinShiro.MARK)).toBe(nil)
		expect(folder:GetAttribute("Kazu")).toBe(#list)
		expect(naiyo.buhin).toBe(#list)
		-- 壁（上の端 6.5）は影を落とし、同じ壁を 1 下げる（上の端 5.5）と、仮の表では平たい物になる（伊賀2 の表では落とす）
		local kabe = (folder:FindFirstChild("Ie1") :: any):FindFirstChild("Kabe")
		expect(kabe.CastShadow).toBe(true)
		local hikui = { buhin("Ie1", "Kabe", { y = 4 }) }
		local function kageOf(hyo: ShiroHyo.KumitateHyo): boolean
			local f = Iga2ShinShiroKumitate.kumu(api, hyo, hikui, 0, 0, 0)
			return (f:FindFirstChild("Ie1") :: any):FindFirstChild("Kabe").CastShadow
		end
		expect(kageOf(kari)).toBe(false)
		expect(kageOf(Iga2ShinShiro)).toBe(true)
	end
)

-- 組んだ Folder の中身の要約（部品の数・まとまりの数・影を落とす部品の数・名前と材質と形の並びのハッシュ・色の合計・
-- 位置と大きさと透明度の合計）
local function yoyakuOf(folder: any): { [string]: any }
	local hash = 0
	local kazu, matomari, kage = 0, 0, 0
	local px, py, pz, sx, sy, sz, iro, toumei = 0, 0, 0, 0, 0, 0, 0, 0
	for _, model in folder:GetChildren() do
		matomari += 1
		for _, part in model:GetChildren() do
			kazu += 1
			local text = `{model.Name}/{part.Name}/{part.Material.Name}/{part.Shape.Name};`
			for i = 1, #text do
				hash = (hash * 31 + string.byte(text, i)) % 4294967296
			end
			local p, s, c = part.CFrame.Position, part.Size, part.Color
			px += p.X
			py += p.Y
			pz += p.Z
			sx += s.X
			sy += s.Y
			sz += s.Z
			iro += math.round(c.R * 255) + math.round(c.G * 255) + math.round(c.B * 255)
			toumei += part.Transparency
			if part.CastShadow then
				kage += 1
			end
		end
	end
	return {
		kazu = kazu,
		matomari = matomari,
		kage = kage,
		namae = hash,
		iro = iro,
		ichi = { px, py, pz },
		okisa = { sx, sy, sz },
		toumei = toumei,
	}
end

test(
	"伊賀2 の城は、ステージの定義から引いた部品の表で、前と同じ Folder に組み上がる（名前 Shiro・印 Iga2ShinShiro・版・部品 3058。#159）",
	function()
		-- ステージの定義の城の欄 → 登録簿 → 配置の構成 → 部品の並び（サーバーの KukakuService.tsukuruShiro と同じ引き方）
		local hyo = ShiroHyo.get(Stages.shiroOf("Iga2Shin")) :: ShiroHyo.Hyo
		expect(hyo).toBe(Iga2ShinShiro :: any)
		local iga2 = hyo.buhinOf(hyo.koseiOf(Haichi.definitions.Iga2Shin))
		local folder, naiyo = Iga2ShinShiroKumitate.kumu(api, hyo, iga2, 0, 0, 0)
		-- プレースに印つきの城が置いてある。名前か印が変わると、サーバーが無視するか 2 つ目を作る
		expect(folder.Name).toBe("Shiro")
		expect(folder:GetAttribute("Iga2ShinShiro")).toBe("2026-12-05.1")
		-- 下の数は、kumu の出力から取った（版 2026-12-05.1。抜け道の門と道を足した #334。2026-12-04.2 は部品 2948・まとまり 190・明かり 63・炎 49。その版は、炎の形の光る部品 12 を足した #273。2026-12-04.1 は部品 2936。炎上の手直し #253。前の版 2026-11-27.1 は部品 2918・まとまり 189・
		-- 明かり 62・炎 48・煙 15）。部品の表の版を上げたら、ここも取り直す
		expect(folder:GetAttribute("Kazu")).toBe(3058)
		expect(folder:GetAttribute("Akari")).toBe(65)
		expect(folder:GetAttribute("Honoo")).toBe(51)
		-- 伊賀2 の城に、所属で塗り替える印と紋の面は無い（#351 の欄を足しても同じ組み上がり）
		expect(naiyo).toEqual({
			buhin = 3058,
			matomari = 192,
			akari = 65,
			honoo = 51,
			kemuri = 12,
			tooku = 1,
			iro = 0,
			mon = 0,
			hari = 0,
		})
		for _, d in folder:GetDescendants() do
			expect(d:IsA("Decal")).toBe(false)
			expect(d:IsA("BasePart") and d:HasTag("KyotenIro")).toBe(false)
		end
		local yoyaku = yoyakuOf(folder)
		expect(yoyaku.kazu).toBe(3058)
		expect(yoyaku.matomari).toBe(192)
		expect(yoyaku.kage).toBe(2370)
		expect(yoyaku.namae).toBe(3749303302)
		expect(yoyaku.iro).toBe(613673)
		local function chikaiGokei(a: { number }, b: { number })
			for i = 1, 3 do
				expect(math.abs(a[i] - b[i]) < 0.01).toBe(true)
			end
		end
		chikaiGokei(yoyaku.ichi, { 18137.876, 62754.617, -527364.801 })
		chikaiGokei(yoyaku.okisa, { 85130.847, 10072.179, 16396.490 })
		expect(math.abs(yoyaku.toumei - 59.1) < 0.01).toBe(true)
	end
)

test(
	"サーバー（KukakuService.tsukuruShiro）と道具（iga2shin_kukaku.luau）は、同じこの組み立てを呼ぶ。サーバーは部品の表をステージの定義から引く",
	function()
		local server = testkit.readFile("src/server/Services/KukakuService.luau") :: string
		local dogu = testkit.readFile("tools/place/iga2shin_kukaku.luau") :: string
		expect(string.find(server, "ReplicatedStorage.Shared.Iga2ShinShiroKumitate", 1, true) ~= nil).toBe(true)
		expect(string.find(server, "Kumitate.kumu(", 1, true) ~= nil).toBe(true)
		expect(string.find(dogu, "env.kumitate.kumu(", 1, true) ~= nil).toBe(true)
		-- サーバーは、部品の表のモジュールとステージ ID を直に書かない（登録簿 ShiroHyo とステージの定義の城の欄から引く。#159）
		expect(string.find(server, "ShiroHyo.get(Stages.shiroOf(stageId))", 1, true) ~= nil).toBe(true)
		expect(string.find(server, "Shared.Iga2ShinShiro)", 1, true)).toBe(nil)
		expect(string.find(server, "Iga2ShinShiro.", 1, true)).toBe(nil)
		expect(string.find(server, '"Iga2Shin"', 1, true)).toBe(nil)
		-- 組み立ては、部品の表を直に読まない
		local kumitate = testkit.readFile("src/shared/Iga2ShinShiroKumitate.luau") :: string
		expect(string.find(kumitate, 'require("./Iga2ShinShiro")', 1, true)).toBe(nil)
		-- 前の版の炎（Fire・Smoke の Instance）を、どちらも作らない
		for _, source in { server, dogu } do
			expect(string.find(source, 'Instance.new("Fire")', 1, true)).toBe(nil)
			expect(string.find(source, 'Instance.new("Smoke")', 1, true)).toBe(nil)
		end
	end
)

test(
	"kyotenIro の部品にタグ KyotenIro と Attribute の Kyoten（拠点 ID）、mon の部品に面ごとの紋の Decal（名前 Kamon）を付ける。クランを書いた面は紋の表の画像、書かない面は空（サーバーが貼る）。#351",
	function()
		local jin: { Iga2ShinShiro.Buhin } = {
			-- 所属で替える布（色だけ。伊賀1 の拠点の布と同じ）
			buhin("JinA", "Maku", { material = "Fabric", kyotenIro = "KyotenA" }),
			-- 所属で替える紋の板（見えない板の表と裏に、空の面）
			buhin("JinA", "MakuMon", {
				sx = 5,
				sy = 5,
				sz = 0.5,
				transparency = 1,
				kyotenIro = "KyotenA",
				mon = { men = { "Front", "Back" } },
			}),
			-- 替えない紋（本陣。印なし）
			buhin(
				"JinB",
				"MakuMon",
				{ sx = 5, sy = 5, sz = 0.5, transparency = 1, mon = { men = { "Back" }, kamon = "Iga" } }
			),
			-- 表に無いクラン（画像の ID が空のクランと同じ）は空の面
			buhin("JinB", "MakuMon2", { transparency = 1, mon = { men = { "Front" }, kamon = "Nanashi" } }),
			buhin("JinB", "Sao", { shape = "Cylinder", roll = 90 }),
		}
		local folder, naiyo = Iga2ShinShiroKumitate.kumu(api, Iga2ShinShiro, jin, 0, 0, 0)
		expect({ naiyo.buhin, naiyo.iro, naiyo.mon }).toEqual({ 5, 2, 4 })
		local a = folder:FindFirstChild("JinA") :: any
		local b = folder:FindFirstChild("JinB") :: any
		local maku = a:FindFirstChild("Maku")
		expect(maku:HasTag("KyotenIro")).toBe(true)
		expect(maku:GetAttribute("Kyoten")).toBe("KyotenA")
		expect(#maku:GetChildren()).toBe(0)
		local ita = a:FindFirstChild("MakuMon")
		expect(ita:HasTag("KyotenIro")).toBe(true)
		expect(ita:GetAttribute("Kyoten")).toBe("KyotenA")
		expect(ita.Transparency).toBe(1)
		expect(ita.CastShadow).toBe(false)
		local men: { [string]: boolean } = {}
		for _, d in ita:GetChildren() do
			expect(d.ClassName).toBe("Decal")
			expect(d.Name).toBe(Kamon.MEN)
			expect(d.Texture).toBe("")
			local c = d.Color3
			expect({ math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255) }).toEqual(Kamon.IRO)
			men[d.Face.Name] = true
		end
		expect(#ita:GetChildren()).toBe(2)
		expect(men.Front and men.Back).toBe(true)
		local kotei = b:FindFirstChild("MakuMon")
		expect(kotei:HasTag("KyotenIro")).toBe(false)
		expect(kotei:GetAttribute("Kyoten")).toBe(nil)
		expect(#kotei:GetChildren()).toBe(1)
		expect(kotei:FindFirstChild(Kamon.MEN).Texture).toBe(Kamon.GAZO.Iga)
		expect(kotei:FindFirstChild(Kamon.MEN).Face).toBe(roblox.Enum.NormalId.Back)
		expect(b:FindFirstChild("MakuMon2"):FindFirstChild(Kamon.MEN).Texture).toBe("")
		local sao = b:FindFirstChild("Sao")
		expect(sao:HasTag("KyotenIro")).toBe(false)
		expect(#sao:GetChildren()).toBe(0)
		-- どれも見た目だけ
		for _, d in folder:GetDescendants() do
			if d:IsA("BasePart") then
				expect(d.CanCollide or d.CanTouch or d.CanQuery).toBe(false)
				expect(d.Anchored).toBe(true)
			end
		end
	end
)

test(
	"模様の材質（#349）: materialVariant を持つ部品だけ、Part の MaterialVariant にその名前が入る（材質は行のまま）",
	function()
		local moyoList: { Iga2ShinShiro.Buhin } = {
			buhin("Kabe1", "Shikkui", { materialVariant = "Shikkui" }),
			buhin("Kabe1", "Ishigaki", { material = "Cobblestone", materialVariant = "Ishigaki" }),
			buhin("Kabe1", "Hashira", { material = "Wood" }),
		}
		local folder, naiyo = Iga2ShinShiroKumitate.kumu(api, Iga2ShinShiro, moyoList, 0, 0, 0)
		expect(naiyo.buhin).toBe(3)
		local kabe = folder:FindFirstChild("Kabe1") :: any
		local shikkui = kabe:FindFirstChild("Shikkui")
		expect(shikkui.MaterialVariant).toBe("Shikkui")
		expect(shikkui.Material).toBe(roblox.Enum.Material.Plaster)
		local ishigaki = kabe:FindFirstChild("Ishigaki")
		expect(ishigaki.MaterialVariant).toBe("Ishigaki")
		expect(ishigaki.Material).toBe(roblox.Enum.Material.Cobblestone)
		expect(kabe:FindFirstChild("Hashira").MaterialVariant).toBe("")
	end
)

test(
	"hari の部品に、面ごとの貼る画像の Decal（名前 Hari・画像は Config の ShiroHari 節の ID・Color3 は hari.iro）を付ける。ID が 0 の間は付けず、部品は置く。#373",
	function()
		local hari = Config.ShiroHari :: { [string]: number }
		local motoId = hari.Kumonosu
		local haru: { Iga2ShinShiro.Buhin } = {
			buhin("KumonosuA", "SuMen", {
				sx = 6,
				sy = 6,
				sz = 0.05,
				transparency = 1,
				hari = { { men = { "Front", "Back" }, gazo = "Kumonosu", iro = { 236, 242, 255 } } },
			}),
			buhin("KumonosuA", "Tare", { material = "Neon", sx = 0.08, sy = 4, sz = 0.08 }),
		}
		hari.Kumonosu = 0
		local folder0, naiyo0 = Iga2ShinShiroKumitate.kumu(api, Iga2ShinShiro, haru, 0, 0, 0)
		expect({ naiyo0.buhin, naiyo0.hari }).toEqual({ 2, 0 })
		expect(#(folder0:FindFirstChild("KumonosuA") :: any):FindFirstChild("SuMen"):GetChildren()).toBe(0)
		hari.Kumonosu = 123
		local folder, naiyo = Iga2ShinShiroKumitate.kumu(api, Iga2ShinShiro, haru, 0, 0, 0)
		hari.Kumonosu = motoId
		expect({ naiyo.buhin, naiyo.hari, naiyo.mon }).toEqual({ 2, 2, 0 })
		local ita = (folder:FindFirstChild("KumonosuA") :: any):FindFirstChild("SuMen")
		expect(ita.Transparency).toBe(1)
		local men: { [string]: boolean } = {}
		for _, decal in ita:GetChildren() do
			expect(decal.ClassName).toBe("Decal")
			expect(decal.Name).toBe(Iga2ShinShiroKumitate.HARI)
			expect(decal.Texture).toBe("rbxassetid://123")
			expect(decal.Color3).toEqual(roblox.Color3.fromRGB(236, 242, 255))
			men[decal.Face.Name] = true
		end
		expect(men).toEqual({ Front = true, Back = true })
		expect(#(folder:FindFirstChild("KumonosuA") :: any):FindFirstChild("Tare"):GetChildren()).toBe(0)
	end
)

test(
	"lod の部品を持つまとまりの Model は LevelOfDetail を StreamingMesh にする（Atomic のまま）。ほかは Automatic。#374",
	function()
		local haru: { Iga2ShinShiro.Buhin } = {
			buhin("Sasari1", "YariE", { lod = true }),
			buhin("Sasari1", "YariHo", { lod = true }),
			buhin("Dogu1", "Oke"),
		}
		local folder = Iga2ShinShiroKumitate.kumu(api, Iga2ShinShiro, haru, 0, 0, 0)
		local sasari = folder:FindFirstChild("Sasari1") :: any
		local dogu = folder:FindFirstChild("Dogu1") :: any
		expect(sasari.LevelOfDetail).toBe(roblox.Enum.ModelLevelOfDetail.StreamingMesh)
		expect(sasari.ModelStreamingMode).toBe(roblox.Enum.ModelStreamingMode.Atomic)
		expect(dogu.LevelOfDetail).toBe(roblox.Enum.ModelLevelOfDetail.Automatic)
	end
)

test(
	"hari の 1 枚に tile があれば、くり返す Texture（StudsPerTile・OffsetStuds）で貼り、並びの順に重ねる。Texture も貼る画像に数え、部品には数えない。#373",
	function()
		local hari = Config.ShiroHari :: { [string]: number }
		local moto = { hari.Kumonosu, hari.KumonosuMidare }
		hari.Kumonosu, hari.KumonosuMidare = 11, 22
		local haru: { Iga2ShinShiro.Buhin } = {
			buhin("KumonosuA", "SuYuka", {
				sx = 100,
				sy = 0.1,
				sz = 100,
				transparency = 1,
				hari = {
					{ men = { "Top" }, gazo = "KumonosuMidare", iro = { 236, 242, 255 }, tile = { 20, 20, 0, 0 } },
					{ men = { "Top" }, gazo = "Kumonosu", iro = { 236, 242, 255 }, tile = { 46, 40, 13, 29 } },
				},
			}),
		}
		local folder, naiyo = Iga2ShinShiroKumitate.kumu(api, Iga2ShinShiro, haru, 0, 0, 0)
		hari.Kumonosu, hari.KumonosuMidare = moto[1], moto[2]
		expect({ naiyo.buhin, naiyo.hari }).toEqual({ 1, 2 })
		local ita = (folder:FindFirstChild("KumonosuA") :: any):FindFirstChild("SuYuka")
		local deta = {}
		for _, child in ita:GetChildren() do
			expect(child.ClassName).toBe("Texture")
			expect(child.Name).toBe(Iga2ShinShiroKumitate.HARI)
			expect(child.Face).toBe(roblox.Enum.NormalId.Top)
			table.insert(
				deta,
				{
					child.Texture,
					child.StudsPerTileU,
					child.StudsPerTileV,
					child.OffsetStudsU,
					child.OffsetStudsV,
				} :: { any }
			)
		end
		expect(deta).toEqual({
			{ "rbxassetid://22", 20, 20, 0, 0 },
			{ "rbxassetid://11", 46, 40, 13, 29 },
		} :: { any })
	end
)
