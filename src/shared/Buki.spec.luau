--!strict
local Buki = require("./Buki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Node = {
	Name: string?,
	ClassName: string,
	Properties: { [string]: any }?,
	Children: { Node }?,
	attributes: { [string]: any }?,
}

local PART_CLASSES = { Part = true, WedgePart = true, MeshPart = true }
local SCRIPT_CLASSES = { Script = true, LocalScript = true, ModuleScript = true }

local function load(id: string): Node
	return testkit.readJson(`assets/weapons/{id}.model.json`)
end

local function each(node: Node, visit: (Node) -> ())
	visit(node)
	for _, child in node.Children or {} do
		each(child, visit)
	end
end

local function childNamed(node: Node, name: string): Node?
	for _, child in node.Children or {} do
		if child.Name == name then
			return child
		end
	end
	return nil
end

test("武器のモデルは assets/weapons にあり、ReplicatedStorage.Weapons に置かれる", function()
	local project = testkit.readJson("default.project.json")
	local folder = project.tree.ReplicatedStorage[Buki.FOLDER]
	expect(folder ~= nil).toBe(true)
	expect(folder["$path"]).toBe("assets/weapons")
	for _, id in Buki.ids do
		expect(load(id).ClassName).toBe("Model")
	end
end)

test("どのモデルも Handle の中に握りの Attachment の Grip を持ち、PrimaryPart は Handle", function()
	for _, id in Buki.ids do
		local model = load(id)
		local handle = childNamed(model, Buki.HANDLE) :: Node
		expect(handle ~= nil).toBe(true)
		local grip = childNamed(handle, Buki.GRIP) :: Node
		expect(grip ~= nil).toBe(true)
		expect(grip.ClassName).toBe("Attachment")
		expect((model.attributes :: any).Rojo_Target_PrimaryPart).toBe((handle.attributes :: any).Rojo_Id)
	end
end)

test("全部品は当たらず、重さを持たず、固定しない", function()
	for _, id in Buki.ids do
		local count = 0
		each(load(id), function(node)
			if PART_CLASSES[node.ClassName] then
				count += 1
				local properties = node.Properties :: { [string]: any }
				expect(properties.CanCollide).toBe(false)
				expect(properties.CanQuery).toBe(false)
				expect(properties.CanTouch).toBe(false)
				expect(properties.Massless).toBe(true)
				expect(properties.Anchored).toBe(false)
			end
		end)
		expect(count > 1).toBe(true)
	end
end)

test("Handle 以外の部品は Weld で Handle に溶接してある", function()
	for _, id in Buki.ids do
		local model = load(id)
		local handleId = ((childNamed(model, Buki.HANDLE) :: Node).attributes :: any).Rojo_Id
		for _, part in model.Children or {} do
			if part.Name ~= Buki.HANDLE then
				local weld = childNamed(part, "Weld") :: Node
				expect(weld ~= nil).toBe(true)
				expect(weld.ClassName).toBe("Weld")
				local attributes = weld.attributes :: { [string]: any }
				expect(attributes.Rojo_Target_Part0).toBe(handleId)
				expect(attributes.Rojo_Target_Part1).toBe((part.attributes :: any).Rojo_Id)
			end
		end
	end
end)

test("モデルはスクリプトを含まない", function()
	for _, id in Buki.ids do
		each(load(id), function(node)
			expect(SCRIPT_CLASSES[node.ClassName] == nil).toBe(true)
		end)
	end
end)

test("刃のクナイは見た目だけのモデルで、武器種を持たない（#141）", function()
	expect(Buki.isBuki(Buki.KUNAI)).toBe(true)
	expect(Buki.bukishuOf[Buki.KUNAI]).toBe(nil)
end)

test("下忍の武器は武器の ID の1つで、部品は2つ（#142。同時に 40〜55 体が持つ）", function()
	expect(Buki.isBuki(Buki.GENIN)).toBe(true)
	expect(#(Buki.names[Buki.GENIN] or "") > 0).toBe(true)
	local count = 0
	each(load(Buki.GENIN), function(node)
		if PART_CLASSES[node.ClassName] then
			count += 1
		end
	end)
	expect(count).toBe(2)
end)

test(
	"狐白の刀の試作は、下忍の忍者刀と同じ柄・握り・刃に、鍔・鍔の縁・はばき・柄頭を足しただけ（#193）",
	function()
		local moto = load(Buki.GENIN)
		local kohaku = load("KohakuKatana")
		expect(Buki.isBuki("KohakuKatana")).toBe(true)
		-- 技とリーチは変えない（武器種を持たず、まだどのキャラクターも持たない）
		expect(Buki.bukishuOf.KohakuKatana).toBe(nil)
		for _, name in { Buki.HANDLE, "Blade" } do
			local a = (childNamed(moto, name) :: Node).Properties :: { [string]: any }
			local b = (childNamed(kohaku, name) :: Node).Properties :: { [string]: any }
			for i = 1, 3 do
				expect(b.Size[i]).toBe(a.Size[i])
				expect(b.CFrame.CFrame.position[i]).toBe(a.CFrame.CFrame.position[i])
			end
		end
		local ga = childNamed(childNamed(moto, Buki.HANDLE) :: Node, Buki.GRIP) :: Node
		local gb = childNamed(childNamed(kohaku, Buki.HANDLE) :: Node, Buki.GRIP) :: Node
		for i = 1, 3 do
			expect((gb.Properties :: any).CFrame.CFrame.position[i]).toBe(
				(ga.Properties :: any).CFrame.CFrame.position[i]
			)
		end
		-- 足した部品は 4 つで、切っ先（z の負の側の端）より先へ出ない
		local blade = (childNamed(kohaku, "Blade") :: Node).Properties :: { [string]: any }
		local saki = blade.CFrame.CFrame.position[3] - blade.Size[3] / 2
		local count = 0
		for _, part in kohaku.Children or {} do
			count += 1
			local p = part.Properties :: { [string]: any }
			expect(p.CFrame.CFrame.position[3] - p.Size[3] / 2 >= saki - 1e-6).toBe(true)
			expect((part.attributes :: any).Rojo_Id).toBe(`KohakuKatana.{part.Name}`)
		end
		expect(count).toBe(6)
		for _, name in { "Tsuba", "Fuchi", "Habaki", "Kashira" } do
			expect(childNamed(kohaku, name) ~= nil).toBe(true)
		end
		-- 鍔の縁は鍔と同じ中心で、鍔より薄く大きい（両面の中央は黒い鍔、外周だけ金）。色ははばきと同じ
		local tsuba = (childNamed(kohaku, "Tsuba") :: Node).Properties :: { [string]: any }
		local fuchi = (childNamed(kohaku, "Fuchi") :: Node).Properties :: { [string]: any }
		local habaki = (childNamed(kohaku, "Habaki") :: Node).Properties :: { [string]: any }
		for i = 1, 3 do
			expect(fuchi.CFrame.CFrame.position[i]).toBe(tsuba.CFrame.CFrame.position[i])
			expect(fuchi.Color[i]).toBe(habaki.Color[i])
		end
		expect(fuchi.Size[1] > tsuba.Size[1]).toBe(true)
		expect(fuchi.Size[2] > tsuba.Size[2]).toBe(true)
		expect(fuchi.Size[3] < tsuba.Size[3]).toBe(true)
	end
)

test(
	"刀の握りは切っ先を指の向きから親指の向きへ倒し、肘へ向けず、刃が指の側に来る（#141）",
	function()
		local mount = Buki.boneMountOf("Oodenta") :: Buki.BoneMount
		expect(mount ~= nil).toBe(true)
		local nigiri = Buki.boneNigiri.Oodenta
		-- 3つの向きは単位ベクトルで直交し、右 = 切っ先 × 峰（vector は単精度なので誤差は 1e-5）
		for _, axis in { mount.migi, mount.ue, mount.mae } do
			expect(vector.magnitude(axis)).toBeNear(1, 1e-5)
		end
		expect(vector.dot(mount.migi, mount.ue)).toBeNear(0, 1e-5)
		expect(vector.dot(mount.ue, mount.mae)).toBeNear(0, 1e-5)
		expect(vector.magnitude(vector.cross(mount.mae, mount.ue) - mount.migi)).toBeNear(0, 1e-5)
		-- 切っ先は指の向き（+Y）から taoshi 度で、肘（-Y）へ向かない
		expect(mount.mae.y).toBeNear(math.cos(math.rad(nigiri.taoshi)), 1e-5)
		expect(mount.mae.y > 0).toBe(true)
		-- 親指の向きは (-X, -Z) の側
		expect(mount.mae.x < 0 and mount.mae.z < 0).toBe(true)
		-- 峰は指の逆の側
		expect(mount.ue.y < 0).toBe(true)
		expect(mount.ichi).toBe(nigiri.ichi)
		-- 手裏剣は今までの握りのまま
		expect(Buki.boneMountOf("Shuriken")).toBe(nil)
		-- 牛刀も同じ作りの握りで、長い分だけ前へ寝かせる
		local gyuto = Buki.boneMountOf("Gyuto") :: Buki.BoneMount
		expect(gyuto.mae.y < mount.mae.y).toBe(true)
		expect(gyuto.mae.y > 0).toBe(true)
	end
)

test(
	"牛刀は全長 8〜9 スタッドの幅広の刃で、切っ先が前（-Z）、峰が上（+Y）（#141）",
	function()
		local model = load("Gyuto")
		local handle = childNamed(model, Buki.HANDLE) :: Node
		local grip = childNamed(handle, Buki.GRIP) :: Node
		local gripZ = ((grip.Properties :: any).CFrame.CFrame.position)[3]
		local minZ, maxZ, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
		for _, part in model.Children or {} do
			local properties = part.Properties :: any
			local position = properties.CFrame.CFrame.position
			local orientation = properties.CFrame.CFrame.orientation
			local size = properties.Size
			-- 部品の8つの角
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local corner = { sx * size[1] / 2, sy * size[2] / 2, sz * size[3] / 2 }
						local y = position[2]
						local z = position[3]
						for axis = 1, 3 do
							y += orientation[2][axis] * corner[axis]
							z += orientation[3][axis] * corner[axis]
						end
						minZ, maxZ = math.min(minZ, z), math.max(maxZ, z)
						minY, maxY = math.min(minY, y), math.max(maxY, y)
					end
				end
			end
		end
		local length = maxZ - minZ
		expect(length >= 8 and length <= 9).toBe(true)
		-- 刃の幅は体の幅（2）に近く、刃の側（-Y）へ張り出す
		expect(maxY - minY >= 1.4).toBe(true)
		expect(-minY > maxY).toBe(true)
		-- 握りから切っ先までが、握りから柄尻までより十分に長い
		expect(gripZ - minZ >= 6.5).toBe(true)
		expect(maxZ - gripZ <= 2).toBe(true)
		expect(Buki.names.Gyuto).toBe("牛刀")
	end
)

test("武器の ID を見分ける", function()
	expect(Buki.isBuki("Oodenta")).toBe(true)
	expect(Buki.isBuki("Katana")).toBe(false)
end)

test(
	"カルマの鎌は Grip の前に頭があって刃が下へ出て、左手の握りは正規直交で、鎖の両端の Attachment がある（#108）",
	function()
		local mount = Buki.boneHidari.Kama
		expect(math.abs(vector.magnitude(mount.mae) - 1) < 0.02).toBe(true)
		expect(math.abs(vector.magnitude(mount.ue) - 1) < 0.02).toBe(true)
		expect(math.abs(vector.dot(mount.mae, mount.ue)) < 0.02).toBe(true)
		local found: { [string]: boolean } = {}
		for _, id in { "Kama", "Fundo" } do
			each(load(id), function(node)
				if node.Name == Buki.KUSARI_MOTO or node.Name == Buki.KUSARI_SAKI then
					found[node.Name :: string] = true
				end
			end)
		end
		expect(found[Buki.KUSARI_MOTO]).toBe(true)
		expect(found[Buki.KUSARI_SAKI]).toBe(true)
	end
)

test(
	"扇子は開いた掌の続きに握る: 扇の伸びる向きが指の向き、面の法線が掌の向く向き（#208）",
	function()
		local mount = Buki.boneMountOf("Sensu") :: Buki.BoneMount
		expect(mount ~= nil).toBe(true)
		for _, axis in { mount.migi, mount.ue, mount.mae } do
			expect(vector.magnitude(axis)).toBeNear(1, 1e-5)
		end
		expect(vector.dot(mount.migi, mount.ue)).toBeNear(0, 1e-5)
		expect(vector.dot(mount.ue, mount.mae)).toBeNear(0, 1e-5)
		expect(vector.magnitude(vector.cross(mount.mae, mount.ue) - mount.migi)).toBeNear(0, 1e-5)
		-- 扇の伸びる向き（mae）は指の向き（+Y）
		expect(mount.mae.y).toBeNear(1, 1e-5)
		-- 面の法線（migi。モデルの X 軸）は、指にも親指（-X, -Z の側）にも直交する = 掌の向く向き
		local oyayubi = vector.create(-math.sqrt(0.5), 0, -math.sqrt(0.5))
		expect(vector.dot(mount.migi, oyayubi)).toBeNear(0, 1e-5)
		expect(mount.migi.y).toBeNear(0, 1e-5)
		-- 刀の握り（切っ先を親指の側へ倒す）は変えていない
		expect((Buki.boneMountOf("Oodenta") :: Buki.BoneMount).mae.y < 1).toBe(true)
	end
)

test(
	"匕首は逆手に握る: 切っ先が親指の逆（小指の側）へ出て、刃が指の側を向く。軌跡の両端の名前を持つ（#210）",
	function()
		local mount = Buki.boneMountOf("Aikuchi") :: Buki.BoneMount
		expect(mount ~= nil).toBe(true)
		for _, axis in { mount.migi, mount.ue, mount.mae } do
			expect(vector.magnitude(axis)).toBeNear(1, 1e-5)
		end
		expect(vector.dot(mount.migi, mount.ue)).toBeNear(0, 1e-5)
		expect(vector.dot(mount.ue, mount.mae)).toBeNear(0, 1e-5)
		expect(vector.magnitude(vector.cross(mount.mae, mount.ue) - mount.migi)).toBeNear(0, 1e-5)
		-- 刀（順手）の切っ先は親指の側（-X, -Z）、匕首（逆手）はその逆
		local katana = Buki.boneMountOf("Oodenta") :: Buki.BoneMount
		expect(katana.mae.x < 0 and katana.mae.z < 0).toBe(true)
		expect(mount.mae.x > 0 and mount.mae.z > 0).toBe(true)
		expect(mount.mae.y).toBeNear(0, 1e-5)
		-- 峰は手首の側（刃は指の側）
		expect(mount.ue.y).toBeNear(-1, 1e-5)
		expect(Buki.names.Aikuchi).toBe("匕首")
		expect(Buki.KISEKI_MOTO ~= Buki.KISEKI_SAKI).toBe(true)
	end
)

test(
	"鉤爪は両手の甲に載せる: 爪の伸びる向きが指の向き、板の上が掌の逆。右と左は鏡（#209）",
	function()
		local migi = Buki.boneMountOf("Kagizume") :: Buki.BoneMount
		local hidari = Buki.boneHidari.Kagizume
		expect(migi ~= nil and hidari ~= nil).toBe(true)
		for _, mount in { migi, hidari } do
			for _, axis in { mount.migi, mount.ue, mount.mae } do
				expect(vector.magnitude(axis)).toBeNear(1, 1e-5)
			end
			expect(vector.dot(mount.migi, mount.ue)).toBeNear(0, 1e-5)
			expect(vector.magnitude(vector.cross(mount.mae, mount.ue) - mount.migi)).toBeNear(0, 1e-5)
			expect(mount.mae.y).toBeNear(1, 1e-5)
			expect(mount.ue.y).toBeNear(0, 1e-5)
		end
		-- 右手の甲は (-X, +Z) の側、左手の甲は (+X, +Z) の側（X だけが逆）
		expect(migi.ue.x).toBeNear(-hidari.ue.x, 1e-5)
		expect(migi.ue.z).toBeNear(hidari.ue.z, 1e-5)
		expect(migi.ichi).toBe(hidari.ichi)
		expect(Buki.names.Kagizume).toBe("鉤爪")
		-- カルマの鎌の左手の握りは変えていない
		expect(Buki.boneHidari.Kama.ichi).toBe(0.62)
	end
)

test(
	"匕首の見た目は Meshy のメッシュ: 切っ先が Handle の -Z、峰が +Y、握りの中心が Handle の中心に来る（#210）",
	function()
		local mitame = Buki.mitame.Aikuchi
		local okiba = Buki.mitameOkibaOf("Aikuchi") :: Buki.MitameOkiba
		expect(okiba ~= nil).toBe(true)
		expect(Buki.mitameOkibaOf("Ninjato")).toBe(nil)
		expect(vector.magnitude(mitame.mae)).toBeNear(1, 1e-4)
		expect(vector.magnitude(mitame.ue)).toBeNear(1, 1e-4)
		expect(vector.dot(mitame.mae, mitame.ue)).toBeNear(0, 1e-4)
		-- 部品の軸は直交する右手系（鏡にならない）
		for _, axis in { okiba.x, okiba.y, okiba.z } do
			expect(vector.magnitude(axis)).toBeNear(1, 1e-4)
		end
		expect(vector.magnitude(vector.cross(okiba.x, okiba.y) - okiba.z)).toBeNear(0, 1e-4)
		-- メッシュの点を Handle から見た位置へ移す
		local function handleDe(p: vector): vector
			return okiba.ichi + (okiba.x * p.x + okiba.y * p.y + okiba.z * p.z) * mitame.bairitsu
		end
		expect(vector.magnitude(handleDe(mitame.nigiri))).toBeNear(0, 1e-4)
		-- 切っ先（メッシュの +X +Y の角）は Handle の前 1.9 前後で、軸からほぼ外れない。軌跡の先（-3.41 = 切っ先の先 1.5）より手前
		local saki = handleDe(vector.create(0.951, 0.821, 0.002))
		expect(saki.z).toBeNear(-1.91, 0.03)
		expect(math.abs(saki.x) < 0.05 and math.abs(saki.y) < 0.05).toBe(true)
		-- 柄の端（メッシュの軸の上で握りから 0.41 後ろ）は Handle の後ろ 0.39
		local kashira = handleDe(mitame.nigiri - mitame.mae * 0.41)
		expect(kashira.z).toBeNear(0.39, 0.01)
		-- 峰は Handle の +Y
		local mine = handleDe(mitame.nigiri + mitame.ue * 0.1) - handleDe(mitame.nigiri)
		expect(mine.y > 0.09).toBe(true)
	end
)

test(
	"団子の串は手の続きに握る: 串の伸びる向きが指の向き、突きの帯の並ぶ X 軸が掌の向く向き（#207）",
	function()
		local mount = Buki.boneMountOf("Dango") :: Buki.BoneMount
		expect(mount ~= nil).toBe(true)
		for _, axis in { mount.migi, mount.ue, mount.mae } do
			expect(vector.magnitude(axis)).toBeNear(1, 1e-5)
		end
		expect(vector.dot(mount.migi, mount.ue)).toBeNear(0, 1e-5)
		expect(vector.dot(mount.ue, mount.mae)).toBeNear(0, 1e-5)
		expect(vector.magnitude(vector.cross(mount.mae, mount.ue) - mount.migi)).toBeNear(0, 1e-5)
		-- 串の伸びる向き（mae）は指の向き（+Y）
		expect(mount.mae.y).toBeNear(1, 1e-5)
		-- X 軸（migi）は、指にも親指（-X, -Z の側）にも直交する = 掌の向く向き
		local oyayubi = vector.create(-math.sqrt(0.5), 0, -math.sqrt(0.5))
		expect(vector.dot(mount.migi, oyayubi)).toBeNear(0, 1e-5)
		expect(mount.migi.y).toBeNear(0, 1e-5)
		expect(Buki.names.Dango).toBe("団子")
		-- 見た目は部品のモデルのまま（Meshy のメッシュへ差し替えない）。武器種も無い
		expect(Buki.mitame.Dango).toBe(nil)
		expect(Buki.bukishuOf.Dango).toBe(nil)
	end
)

test(
	"伊賀4 の雑賀の敵将の持ち物 6 つは Meshy のメッシュ: 軸は直交し、握りが Handle の中心、先が Handle の前、軌跡の先は先の位置（#408）",
	function()
		-- 握りから先までの距離（Buki.luau の mitame の説明の値。軌跡の先 KisekiSaki と同じ）
		local SAKI = { Kenju = 0.98, Shamisen = 1.56, Bachi = 0.78, NagisaMakimono = 0.57, Fude = 2.66, Kizuchi = 0.85 }
		for id, saki in SAKI do
			expect(Buki.isBuki(id)).toBe(true)
			expect(#(Buki.names[id] or "") > 0).toBe(true)
			expect(Buki.bukishuOf[id]).toBe(nil)
			local mitame = Buki.mitame[id]
			local okiba = Buki.mitameOkibaOf(id) :: Buki.MitameOkiba
			expect(mitame ~= nil and okiba ~= nil).toBe(true)
			expect(string.find(mitame.mesh, "^rbxassetid://%d+$") ~= nil).toBe(true)
			expect(string.find(mitame.texture, "^rbxassetid://%d+$") ~= nil).toBe(true)
			expect(vector.magnitude(mitame.mae)).toBeNear(1, 1e-4)
			expect(vector.magnitude(mitame.ue)).toBeNear(1, 1e-4)
			expect(vector.dot(mitame.mae, mitame.ue)).toBeNear(0, 1e-4)
			expect(vector.magnitude(vector.cross(okiba.x, okiba.y) - okiba.z)).toBeNear(0, 1e-4)
			local function handleDe(p: vector): vector
				return okiba.ichi + (okiba.x * p.x + okiba.y * p.y + okiba.z * p.z) * mitame.bairitsu
			end
			expect(vector.magnitude(handleDe(mitame.nigiri))).toBeNear(0, 1e-4)
			-- 握りから mae の向きの点は Handle の -Z へ、ue の向きの点は +Y へ
			local mae = handleDe(mitame.nigiri + mitame.mae)
			expect(mae.z).toBeNear(-mitame.bairitsu, 1e-4)
			local ue = handleDe(mitame.nigiri + mitame.ue)
			expect(ue.y).toBeNear(mitame.bairitsu, 1e-4)
			-- 部品のモデルの軌跡の先は、先の位置
			local handle = childNamed(load(id), Buki.HANDLE) :: Node
			local kiseki = childNamed(handle, Buki.KISEKI_SAKI) :: Node
			expect((kiseki.Properties :: any).CFrame.CFrame.position[3]).toBeNear(-saki, 0.01)
		end
		-- 骨の体の握り: 右手はどれも直交、拳銃と三味線は左手の握りもある
		for _, id in { "Kenju", "Bachi", "NagisaMakimono", "Fude", "Kizuchi" } do
			local mount = Buki.boneMountOf(id) :: Buki.BoneMount
			expect(mount ~= nil).toBe(true)
			expect(vector.dot(mount.mae, mount.ue)).toBeNear(0, 1e-5)
			expect(vector.magnitude(vector.cross(mount.mae, mount.ue) - mount.migi)).toBeNear(0, 1e-5)
		end
		for _, id in { "Kenju", "Shamisen" } do
			local mount = Buki.boneHidari[id]
			expect(vector.dot(mount.mae, mount.ue)).toBeNear(0, 1e-5)
			expect(vector.magnitude(vector.cross(mount.mae, mount.ue) - mount.migi)).toBeNear(0, 1e-5)
		end
		-- 拳銃は右手と左手で鏡（銃口はどちらも指の向き）
		expect(Buki.boneMigi.Kenju.mae.y).toBeNear(1, 1e-5)
		expect(Buki.boneHidari.Kenju.mae.y).toBeNear(1, 1e-5)
		expect(Buki.boneMigi.Kenju.ue.x).toBeNear(-Buki.boneHidari.Kenju.ue.x, 1e-5)
		expect(Buki.boneMigi.Kenju.ue.z).toBeNear(Buki.boneHidari.Kenju.ue.z, 1e-5)
	end
)
