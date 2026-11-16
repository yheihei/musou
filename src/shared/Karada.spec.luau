--!strict
local Config = require("./Config")
local Karada = require("./Karada")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 刃のリグの骨（kensho/meshy-rig の写しの Workspace.Jin.char1 の下の 23 本）
local JIN_BONES = {
	"Hips",
	"Spine02",
	"Spine01",
	"Spine",
	"LeftShoulder",
	"LeftArm",
	"LeftForeArm",
	"LeftHand",
	"RightShoulder",
	"RightArm",
	"RightForeArm",
	"RightHand",
	"neck",
	"Head",
	"LeftUpLeg",
	"LeftLeg",
	"LeftFoot",
	"LeftToeBase",
	"RightUpLeg",
	"RightLeg",
	"RightFoot",
	"RightToeBase",
	"Armature",
}

test("R15 の関節 22 本を、別々の骨に対応づける", function()
	local count, seen = 0, {}
	for _, bone in Karada.JOINTS do
		count += 1
		expect(seen[bone]).toBe(nil)
		seen[bone] = true
	end
	expect(count).toBe(22)
end)

test("刃のリグの骨なら、22 本の関節がすべて見つかる", function()
	local found, missing = Karada.jointsOf(JIN_BONES)
	local count = 0
	for _ in found do
		count += 1
	end
	expect(count).toBe(22)
	expect(#missing).toBe(0)
	expect(found.Root).toBe("Hips")
	expect(found.HeadBase).toBe("Head")
end)

test("足りない骨は、関節の名前の順に並べて返す", function()
	local found, missing = Karada.jointsOf({ "Hips", "Head" })
	expect(found.Root).toBe("Hips")
	expect(found.Neck).toBe(nil)
	expect(#missing).toBe(20)
	-- Chest（Spine）が HeadBase の前、Neck（neck）が後
	expect(table.find(missing, "Spine") < table.find(missing, "neck")).toBe(true)
end)

test("HumanoidRootPart の中心は、足もとから HipHeight と根元の高さの半分だけ上", function()
	-- 高さ 5 の体、HipHeight 2、根元の高さ 2: 足もとは中心の 2.5 下、根元の中心は足もとの 3 上なので、中心の 0.5 上
	expect(Karada.rootLiftOf(5, 2, 2)).toBe(0.5)
	expect(Karada.rootLiftOf(4, 1, 2)).toBe(0)
end)

-- 体を組むサービスの書き方を読んで確かめる（Roblox の API を使うので require しない）
local function readSource(path: string): string
	local source = testkit.readFile(path)
	if not source then
		error(`{path} を読めない`)
	end
	return source
end

test(
	"イベントシーンの役者の雛形は、組み終えた骨の体を待たずに引き、組み終えたら骨の体に替える（#139）",
	function()
		local karada = readSource("src/server/Services/KaradaService.luau")
		expect(string.find(karada, "function KaradaService.readyBodyOf(", 1, true) ~= nil).toBe(true)
		expect(string.find(karada, "assembledEvent:Fire(id)", 1, true) ~= nil).toBe(true)

		local event = readSource("src/server/Services/EventSceneService.luau")
		-- 組んでいる途中でも待たない（待つと、その間に流したイベントシーンで役者の雛形が無い）
		-- 窓口 SetKaradaDaiyaku の代役はたどらない（役者は替えない。代役の後に初めて作る雛形も自分の型紙の体か仮の見た目）
		expect(string.find(event, "KaradaService.readyBodyOf(characterId, true)", 1, true) ~= nil).toBe(true)
		expect(string.find(event, "KaradaService.readyBodyOf(characterId)", 1, true)).toBe(nil)
		expect(string.find(event, "KaradaService.bodyOf(", 1, true)).toBe(nil)
		-- EventSceneService.start は KaradaService.start より先に呼ばれるので、組み終えた知らせで替える
		expect(string.find(event, "KaradaService.assembled:Connect(useBoneBody)", 1, true) ~= nil).toBe(true)
		-- 骨の体には ApplyDescription を当てない（HipHeight を書き換える）。名札と武器は付ける
		expect(string.find(event, "ApplyDescription(", 1, true)).toBe(nil)
		expect(string.find(event, "Appearance.attachNameTag(model, characterId)", 1, true) ~= nil).toBe(true)
		expect(string.find(event, "Appearance.attachBuki(model, characterId)", 1, true) ~= nil).toBe(true)
	end
)

test("下忍のクランの型紙の ID は Genin とクランの ID（#142）", function()
	expect(Karada.geninIdOf("Iga")).toBe("GeninIga")
	expect(Karada.geninIdOf("Fuma")).toBe("GeninFuma")
end)

test(
	"下忍でクランが分かれば Genin<クラン> の型紙、上忍とクランの分からない体は R15 の体（#142）",
	function()
		expect(Karada.geninKaradaOf("Genin", "Fuma")).toBe("GeninFuma")
		expect(Karada.geninKaradaOf("Genin", "Iga")).toBe("GeninIga")
		expect(Karada.geninKaradaOf("Jonin", "Fuma")).toBe(nil)
		expect(Karada.geninKaradaOf("Genin", nil)).toBe(nil)
		expect(Karada.geninKaradaOf("Genin", "")).toBe(nil)
	end
)

test(
	"ひな形のキーは、R15 の体は今までどおり色、骨の体は組んだ体の名前で分ける（#142）",
	function()
		local r15 = Karada.hinagataKeyOf("Genin", "Tekigun", "aa3333")
		expect(r15).toBe("Genin/Tekigun/aa3333")
		local daiyaku = Karada.hinagataKeyOf("Genin", "Tekigun", "aa3333", "Jin")
		local honban = Karada.hinagataKeyOf("Genin", "Tekigun", "aa3333", "GeninFuma")
		expect(daiyaku).toBe("Genin/Tekigun/Karada:Jin")
		-- 代役をやめた・替えたときに、前の体のプールを使い回さない
		expect(daiyaku ~= r15).toBe(true)
		expect(daiyaku ~= honban).toBe(true)
		-- 軍が違えば骨の体でも分ける（衝突のグループが軍で違う）
		expect(Karada.hinagataKeyOf("Genin", "Mikatagun", "aa3333", "Jin") ~= daiyaku).toBe(true)
	end
)

test(
	"下忍の体は、クランの型紙の組めた骨の体（代役も）で出し、無ければ R15 の体のまま（#142）",
	function()
		local enemy = readSource("src/server/Services/EnemyService.luau")
		-- 待たずに引く（代役も数える readyBodyOf）。キーに組んだ体の名前を入れる
		expect(string.find(enemy, "local karadaId = Karada.geninKaradaOf(kind, clan)", 1, true) ~= nil).toBe(true)
		expect(string.find(enemy, "KaradaService.readyBodyOf(karadaId)", 1, true) ~= nil).toBe(true)
		expect(string.find(enemy, "KaradaService.bodyOf(", 1, true)).toBe(nil)
		expect(string.find(enemy, "Karada.hinagataKeyOf(kind, gun, paint:ToHex(), karada)", 1, true) ~= nil).toBe(true)
		expect(string.find(enemy, "buildKaradaTemplate(kind, ENEMY_DEFS[kind], body)", 1, true) ~= nil).toBe(true)
		-- 先読みと窓口で出し直す体もクランを渡す
		expect(string.find(enemy, 'templateFor("Genin", gun, Colors.Clan[clan], clan)', 1, true) ~= nil).toBe(true)
		expect(
			string.find(enemy, "spawnEnemy(enemy.kind, enemy.gun, x, z, enemy.butai, enemy.color, enemy.clan)", 1, true)
				~= nil
		).toBe(true)
		-- 攻撃判定の半径は R15 の体のひな形で測る（クランを渡さない）
		expect(string.find(enemy, "templateFor(kind, AITE_GUN).sunpo", 1, true) ~= nil).toBe(true)
		-- 立ったまま倒れた骨の体は寝かせてから Physics にし、骨の体は char1 も壊されていないかを見る
		expect(string.find(enemy, "Hanno.nekasu(enemy.body, os.clock())", 1, true) ~= nil).toBe(true)
		expect(string.find(enemy, "(part == nil or part.Parent == model)", 1, true) ~= nil).toBe(true)

		local kotai = readSource("src/server/Services/GeninKotaiService.luau")
		expect(string.find(kotai, "EnemyService.spawnKotai(butaiId, gun, spot.X, spot.Z, color, clan)", 1, true) ~= nil).toBe(
			true
		)
		expect(string.find(kotai, "kotaiColor%(gun%),%s*kotaiClan%(gun%)") ~= nil).toBe(true)

		local hanno = readSource("src/server/Combat/Hanno.luau")
		expect(string.find(hanno, "function Hanno.nekasu(body: Body, now: number)", 1, true) ~= nil).toBe(true)
	end
)

test(
	"下忍の武器はひな形に付け、攻撃判定の半径は付ける前の大きさで測る（#142）",
	function()
		local enemy = readSource("src/server/Services/EnemyService.luau")
		local sunpo = string.find(enemy, "local sunpo = model:GetExtentsSize()", 1, true) :: number
		local attach =
			string.find(enemy, 'if kind == "Genin" then\n\t\tAppearance.attachGeninBuki(model)', 1, true) :: number
		local group = string.find(enemy, "CollisionGroups.apply(model, group)", 1, true) :: number
		expect(sunpo ~= nil and attach ~= nil and group ~= nil).toBe(true)
		expect(sunpo < attach).toBe(true)
		-- 武器の部品も体と同じ衝突のグループにする
		expect(attach < group).toBe(true)
		-- ひな形だけに付ける（複製するたびに付けない）
		local _, count = string.gsub(enemy, "Appearance%.attachGeninBuki%(", "")
		expect(count).toBe(1)
	end
)

test(
	"狐白の仮の体は GeninFuma の組んだ体を借り、面・髪・鉢巻・帯・袖・裾・鞘の部品を骨に付ける（判定と質量を持たない部品だけ。#193）",
	function()
		local node = testkit.readJson("assets/karada/Kohaku.model.json")
		-- 髪の束（Tabane01〜）の部品の数
		local TABANE = 48
		expect(node.ClassName).toBe("Model")
		local moto = node.attributes[Karada.MOTO_ATTRIBUTE]
		expect(moto).toBe("GeninFuma")
		local rbxmx = testkit.readFile(`assets/karada/{moto}.rbxmx`) :: string
		expect(rbxmx ~= nil).toBe(true)
		-- 寝姿も借りる体と同じ
		local ne = Config.EnemyReaction.Seni.Ne
		expect(ne.Kohaku.Takasa).toBe(ne[moto].Takasa)
		expect(ne.Kohaku.Katamuki).toBe(ne[moto].Katamuki)
		local parts: { [string]: { [string]: any } } = {}
		local hones: { [string]: number } = {}
		local count = 0
		for _, child in node.Children do
			count += 1
			expect(child.ClassName == "Part" or child.ClassName == "WedgePart").toBe(true)
			local hone = child.attributes[Karada.HONE_ATTRIBUTE]
			expect(type(hone)).toBe("string")
			expect(string.find(rbxmx, `<string name="Name">{hone}</string>`, 1, true) ~= nil).toBe(true)
			hones[hone] = (hones[hone] or 0) + 1
			local p = child.Properties
			expect(p.CanCollide).toBe(false)
			expect(p.CanQuery).toBe(false)
			expect(p.CanTouch).toBe(false)
			expect(p.Massless).toBe(true)
			-- 付ける骨の近くだけ（髪の束の先まで頭の骨から 2.8）
			local pos = p.CFrame.CFrame.position
			local half = math.max(p.Size[1], p.Size[2], p.Size[3]) / 2
			expect(math.sqrt(pos[1] ^ 2 + pos[2] ^ 2 + pos[3] ^ 2) + half <= 2.8).toBe(true)
			-- 頭の骨の部品は首より下へ出ない（首は頭の骨の 0.24 下、肩は 0.35 下。襟足の膨らみの大きい辺の半分でも 0.6 まで）
			if hone == "Head" then
				expect(pos[2] - half >= -0.6).toBe(true)
			end
			parts[child.Name] = p
		end
		expect(count).toBe(141)
		expect(hones.Head).toBe(86)
		expect(hones.Hips).toBe(48)
		expect(hones.Spine).toBe(3)
		expect(hones.LeftArm).toBe(2)
		expect(hones.RightArm).toBe(2)
		-- 面は顔の前（-Z。顔の前の面は頭の骨から約 0.73）
		local men = parts.Men
		expect(men.CFrame.CFrame.position[3] - men.Size[3] / 2 < -0.73).toBe(true)
		-- 髪の束は頭の後ろ（+Z）にあり、根もとは頭の天辺（1.47）の近く、途中は天辺より高く、先は下がる
		local top = -math.huge
		for i = 1, TABANE do
			local position = parts[string.format("Tabane%02d", i)].CFrame.CFrame.position
			expect(position[3] > 0).toBe(true)
			top = math.max(top, position[2])
		end
		expect(parts[string.format("Tabane%02d", TABANE + 1)]).toBe(nil)
		expect(parts.Tabane01.CFrame.CFrame.position[2] > 1.2).toBe(true)
		expect(top > 1.47).toBe(true)
		expect(parts[string.format("Tabane%02d", TABANE)].CFrame.CFrame.position[2] < top - 0.5).toBe(true)
		-- 束は長い楕円を重ねて横筋を出さない（#193 PM確認 2026-11-16）。どれも接線の向き（Y）が太さより長く、
		-- 隣どうしの間隔は長さの半分（Y の 1/4）より狭い
		for i = 1, TABANE do
			local p = parts[string.format("Tabane%02d", i)]
			expect(p.Size[2] > math.max(p.Size[1], p.Size[3])).toBe(true)
			if i < TABANE then
				local a = p.CFrame.CFrame.position
				local b = parts[string.format("Tabane%02d", i + 1)].CFrame.CFrame.position
				local gap = math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2)
				expect(gap < p.Size[2] / 4).toBe(true)
			end
		end
		-- 黒髪は頭の後ろを襟足まで覆う（襟足の膨らみは頭の骨の高さより下まで、後ろへ頭の面 0.4 より外）
		local eri = parts.KamiEriashi
		expect(eri.CFrame.CFrame.position[2] - eri.Size[2] / 2 < 0).toBe(true)
		expect(eri.CFrame.CFrame.position[3] + eri.Size[3] / 2 > 0.4).toBe(true)
	end
)
