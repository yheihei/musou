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
		-- 窓口 SetKaradaDaiyaku の代役はたどらない（役者は替えない。代役の後に初めて作る雛形も、戦いの中と同じ型紙の候補
		-- （JoninKarada.yakushaKaradaOf。#457）の体か仮の見た目）
		expect(string.find(event, "KaradaService.readyBodyOf(karada, true)", 1, true) ~= nil).toBe(true)
		expect(string.find(event, "JoninKarada.yakushaKaradaOf(characterId)", 1, true) ~= nil).toBe(true)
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
		-- 待たずに引く（代役も数える readyBodyOf）。部隊の兵の体（#383 #384）を先に、組めていなければクランの型紙。
		-- キーに組んだ体の名前を入れる
		expect(string.find(enemy, "local saki, ato = Karada.heiKaradaKohoOf(kind, clan, heiKarada)", 1, true) ~= nil).toBe(
			true
		)
		expect(string.find(enemy, "KaradaService.readyBodyOf(saki)", 1, true) ~= nil).toBe(true)
		expect(string.find(enemy, "KaradaService.readyBodyOf(ato)", 1, true) ~= nil).toBe(true)
		expect(string.find(enemy, 'KaradaService.warnNotReady(saki, "部隊の兵の体")', 1, true) ~= nil).toBe(true)
		expect(string.find(enemy, "KaradaService.bodyOf(", 1, true)).toBe(nil)
		expect(string.find(enemy, "Karada.hinagataKeyOf(kind, gun, paint:ToHex(), karada)", 1, true) ~= nil).toBe(true)
		expect(string.find(enemy, "buildKaradaTemplate(kind, ENEMY_DEFS[kind], body)", 1, true) ~= nil).toBe(true)
		-- 先読みと窓口で出し直す体もクランを渡す
		expect(string.find(enemy, 'templateFor("Genin", gun, Colors.Clan[clan], clan)', 1, true) ~= nil).toBe(true)
		expect(
			string.find(
				enemy,
				"spawnEnemy(enemy.kind, enemy.gun, x, z, enemy.butai, enemy.color, enemy.clan, enemy.heiKarada)",
				1,
				true
			) ~= nil
		).toBe(true)
		-- 攻撃判定の半径は R15 の体のひな形で測る（クランを渡さない）
		expect(string.find(enemy, "templateFor(kind, AITE_GUN).sunpo", 1, true) ~= nil).toBe(true)
		-- 立ったまま倒れた骨の体は寝かせてから Physics にし、骨の体は char1 も壊されていないかを見る
		expect(string.find(enemy, "Hanno.nekasu(enemy.body, os.clock())", 1, true) ~= nil).toBe(true)
		expect(string.find(enemy, "(part == nil or part.Parent == model)", 1, true) ~= nil).toBe(true)

		local kotai = readSource("src/server/Services/GeninKotaiService.luau")
		-- 部隊の個体は、並びの席・拠点の中央（#482）・ふだんの場所のどれも部隊の兵の体を渡す（#383 #384）
		local _, spawnKazu =
			string.gsub(kotai, "EnemyService%.spawnKotai%(butaiId, gun, spot%.X, spot%.Z, color, clan, heiKarada%)", "")
		expect(spawnKazu).toBe(3)
		local _, zenbu = string.gsub(kotai, "EnemyService%.spawnKotai%(", "")
		expect(zenbu).toBe(3)
		expect(string.find(kotai, "kotaiColor%(gun%),%s*kotaiClan%(gun%),%s*kotaiHeiKarada%(id%)") ~= nil).toBe(true)
		expect(string.find(kotai, "Haichi.heiKaradaOf(haichi.butai, butaiId", 1, true) ~= nil).toBe(true)
		local gundan = readSource("src/server/Services/GundanService.luau")
		expect(string.find(gundan, "GeninKotaiService.setGundanProvider(GundanService.gundanIdOf)", 1, true) ~= nil).toBe(
			true
		)

		local hanno = readSource("src/server/Combat/Hanno.luau")
		expect(string.find(hanno, "function Hanno.nekasu(body: Body, now: number)", 1, true) ~= nil).toBe(true)
	end
)

test(
	"下忍の武器はひな形に付け、攻撃判定の半径は付ける前の大きさで測る（#142）",
	function()
		local enemy = readSource("src/server/Services/EnemyService.luau")
		local sunpo = string.find(enemy, "local sunpo = model:GetExtentsSize()", 1, true) :: number
		-- 武器を持たない体（#383 #384）には付けない
		local attach = string.find(
			enemy,
			'if kind == "Genin" and not Karada.bukiNashiKa(karada) then\n\t\tAppearance.attachGeninBuki(model)',
			1,
			true
		) :: number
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
	"部隊の兵の体（heiKarada）のある下忍は、その型紙を先に試し、組めていなければクランの型紙。上忍と欄の無い部隊は今までどおり（#383 #384）",
	function()
		expect({ Karada.heiKaradaKohoOf("Genin", "Koga", "KitsuneBi") }).toEqual({ "KitsuneBi", "GeninKoga" })
		expect({ Karada.heiKaradaKohoOf("Genin", "Koga", "Kudagitsune") }).toEqual({ "Kudagitsune", "GeninKoga" })
		-- 欄の無い部隊・空の欄は、クランの型紙だけ（今までの geninKaradaOf と同じ）
		expect({ Karada.heiKaradaKohoOf("Genin", "Koga", nil) }).toEqual({ "GeninKoga" })
		expect({ Karada.heiKaradaKohoOf("Genin", "Koga", "") }).toEqual({ "GeninKoga" })
		expect({ Karada.heiKaradaKohoOf("Genin", "Iga", nil) }).toEqual({ Karada.geninKaradaOf("Genin", "Iga") })
		-- クランの分からない体は兵の体だけを試し、組めていなければ R15 の体
		expect({ Karada.heiKaradaKohoOf("Genin", nil, "KitsuneBi") }).toEqual({ "KitsuneBi" })
		-- 上忍の体（窓口で出す Jonin）は兵の体を見ない
		expect({ Karada.heiKaradaKohoOf("Jonin", "Koga", "KitsuneBi") }).toEqual({})
		-- 兵の体とクランの型紙のひな形のキーは重ならない（プールを分ける）
		expect(
			Karada.hinagataKeyOf("Genin", "Tekigun", "aa3333", "KitsuneBi")
				~= Karada.hinagataKeyOf("Genin", "Tekigun", "aa3333", "GeninKoga")
		).toBe(true)
	end
)

test(
	"武器を持たない体は狐火と管狐の型紙だけで、R15 の体とほかの型紙は今までどおり武器を付ける（#383 #384）",
	function()
		expect(Config.Appearance.BukiNashiKarada).toEqual({ KitsuneBi = true, Kudagitsune = true })
		expect(Karada.bukiNashiKa("KitsuneBi")).toBe(true)
		expect(Karada.bukiNashiKa("Kudagitsune")).toBe(true)
		for _, id in { "GeninKoga", "GeninIga", "GeninFuma", "Izuna", "Jin" } do
			expect(Karada.bukiNashiKa(id)).toBe(false)
		end
		expect(Karada.bukiNashiKa(nil)).toBe(false)
	end
)

test(
	"狐白の体は咲耶の組んだ体を借り、絵を狐白の色に差し替えて、Meshy で作った狐面を頭の骨に付ける（判定と質量を持たない部品だけ。#193）",
	function()
		local node = testkit.readJson("assets/karada/Kohaku.model.json")
		expect(node.ClassName).toBe("Model")
		local moto = node.attributes[Karada.MOTO_ATTRIBUTE]
		expect(moto).toBe("Sakuya")
		local rbxmx = testkit.readFile(`assets/karada/{moto}.rbxmx`) :: string
		expect(rbxmx ~= nil).toBe(true)
		-- 体の絵は狐白の色の塗り替え
		expect(string.match(node.attributes[Karada.TEXTURE_ATTRIBUTE], "^rbxassetid://%d+$") ~= nil).toBe(true)
		-- 寝姿の値がある
		local ne = Config.EnemyReaction.Seni.Ne
		expect(type(ne.Kohaku.Takasa)).toBe("number")
		expect(type(ne.Kohaku.Katamuki)).toBe("number")
		-- 部品は面の 1 つだけ
		expect(#node.Children).toBe(1)
		local men = node.Children[1]
		expect(men.Name).toBe("Men")
		expect(men.ClassName).toBe("Part")
		expect(men.attributes[Karada.HONE_ATTRIBUTE]).toBe("Head")
		expect(string.find(rbxmx, `<string name="Name">Head</string>`, 1, true) ~= nil).toBe(true)
		expect(string.match(men.attributes[Karada.MESH_ATTRIBUTE], "^rbxassetid://%d+$") ~= nil).toBe(true)
		expect(string.match(men.attributes[Karada.TEXTURE_ATTRIBUTE], "^rbxassetid://%d+$") ~= nil).toBe(true)
		local p = men.Properties
		expect(p.CanCollide).toBe(false)
		expect(p.CanQuery).toBe(false)
		expect(p.CanTouch).toBe(false)
		expect(p.Massless).toBe(true)
		-- 面は顔の前（-Z）で、頭の骨より上に中心がある。顔より少し大きいだけ
		local pos = p.CFrame.CFrame.position
		expect(pos[3] < -0.5).toBe(true)
		expect(pos[2] > 0.3 and pos[2] < 0.9).toBe(true)
		expect(math.abs(pos[1]) < 0.05).toBe(true)
		expect(p.Size[1] > 1.2 and p.Size[1] < 1.8).toBe(true)
		expect(p.Size[2] > 1.4 and p.Size[2] < 2.0).toBe(true)
	end
)

test(
	"脚を内へ寄せる T ポーズの調整は、表に行のある型紙だけに、左右で向きを逆にして入れる（#387）",
	function()
		local yose = Config.Appearance.BoneAshiYose.Karma
		local kakudo = Karada.ashiYoseOf("Karma") :: { [string]: number }
		expect(kakudo.LeftHip).toBeNear(-math.rad(yose.Mata))
		expect(kakudo.RightHip).toBeNear(math.rad(yose.Mata))
		-- 0 の関節は入れない
		expect(kakudo.LeftKnee).toBe(if yose.Hiza == 0 then nil else -math.rad(yose.Hiza))
		-- 表に行の無い型紙（刃・ハヤテ・下忍）は調整しない
		for _, id in { "Jin", "Hayate", "Rei", "Yui", "GeninIga" } do
			expect(Karada.ashiYoseOf(id)).toBe(nil)
		end
	end
)
