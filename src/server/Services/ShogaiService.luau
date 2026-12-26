--!strict
-- 障害物の当たり（本人 2026-12-15「伊賀4、木、策、陣幕などにプレイヤーと敵キャラの当たり判定を出して、通り抜けられないように
-- できる？」）。計算は ReplicatedStorage.Shared.Shogai、値は Config.luau の Shogai 節。
--
-- - 出撃している間、Config の Kukaku に書いた区画に、見えない当たりを Workspace.Shogai に置く。プレースの部品は変えず
--   （見た目だけのまま）、プレースには何も保存しない。出撃のたびにプレースの実物の位置と大きさを読んで作る
--   - 木（区画の Keshiki.Mori* の子 1 つが 1 本）: 幹の円柱。形は木のメッシュの MeshId ごとの Config の Miki。表に無い
--     メッシュの木には置かない（mondai に足す）
--   - 竹束（Keshiki.Takezaba の子 1 つ）: 外箱の水平の形の箱
--   - 陣（Jin）は、区画の直下か Keshiki の下を読む
--   - 陣幕・木の柵（Jin の下の名前が Jin で始まる Model の、Maku と SakuNuki）: 部品の水平の形の箱。門の壁の化粧（Kabe*）と
--     門の構え（Mon*）は MonService の壁と扉が止めるので置かない
--   - 建物と陣の道具（Config の Tatemono。蔵・櫓・幕舎・井戸・逆茂木・置き盾など）: Jin の下の Model ごとに、地面に立つ部品を
--     近いものどうしでまとめ、角を囲む 1 つの箱（向きは一番大きい部品）。屋根・軒は入れない
--   - 川（#658。配置の目印の欄 kawa の四角。KukakuService.kawaOf）: 四角いっぱいの箱。岸の高さから Takasa まで立てるので、橋の外では
--     岸の縁で止まる。プレースの部品は読まないので、灰箱の区画でも置く。橋が落ちたら kawaNaosu で置き直す（#666）
-- - 当たりの高さは部品の下の端から Takasa（跳んでも越えない）。下へ Shita 伸ばす。梢・屋根の高さまでは作らない
-- - 衝突のグループは Shogai（プレイヤーと両軍の個体）。陣幕・柵は Config の KabeKotai が false なら ShogaiPlayer
--   （プレイヤーだけ）。どちらも Default とぶつからないので、グループを指定しない地面の光線（Ground）には当たらない。
--   フォルダにタグ NotGround も付ける: 飛んでいる個体（Combat/Hanno）は、体のグループとぶつかる NotGround の部品を
--   落石の岩と同じく面として当てるので、吹き飛んで幹や幕を抜けない。押し戻し・踏み込みの壁の光線も体のグループで当たる
-- - 個体は経路を探さずまっすぐ歩くので、次に歩く点（MichiShohekiService.nextPoint・nextPointUkai）で、個体を止める当たりを
--   回り込ませる（Shogai.yokeru。provider で渡す）
-- - 決着の後もそのまま置き、ロビーのフェーズへ戻ったら外す
-- - 窓口: SetShogai（on・off・default）、MieruShogai（on・off。当たりを半透明に見せる）、DumpShogai

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Shogai = require(ReplicatedStorage.Shared.Shogai)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local CollisionGroups = require(script.Parent.Parent.CollisionGroups)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local KukakuService = require(script.Parent.KukakuService)
local MichiShohekiService = require(script.Parent.MichiShohekiService)
local StageService = require(script.Parent.StageService)

local ShogaiService = {}

ShogaiService.FOLDER = "Shogai"
ShogaiService.TAG = "Shogai"

local KESHIKI = "Keshiki"
local MORI = "Mori"
local TAKEZABA = "Takezaba"
local JIN = "Jin"
-- 建物の当たりを置かない、門の壁の化粧と門の構えの Model の名前の頭（物見の大櫓 Monomi* は置く）
local KABE = "Kabe"
local MON = "Mon"
local MONOMI = "Monomi"
-- 陣幕・木の柵として当たりにする部品の名前（末尾の数字を除いた名前）
local KABE_BUHIN = { Maku = true, SakuNuki = true }
-- まっすぐ立っているとみなす、部品の上向きの軸の上下の成分の下限
local TATTEIRU = 0.99
-- 見せるときの透明度と色
local MIERU_TOMEI = 0.5
local MIERU_IRO = Color3.fromRGB(255, 60, 60)

type Current = {
	stageId: string,
	kukaku: string,
	folder: Folder,
	ki: number,
	takezaba: number,
	kabe: number,
	tatemono: number,
	kawa: number,
	-- 個体を止める当たり（回り込む相手）
	sakuin: Shogai.Sakuin,
	mono: { Shogai.Mono },
	mondai: { string },
}

local current: Current? = nil
local uwagaki: boolean? = nil
local mieru = false
local stageId: string? = nil
local yoyaku = false

local function round1(value: number): number
	return math.round(value * 10) / 10
end

local function uses(): boolean
	if uwagaki ~= nil then
		return uwagaki
	end
	return Config.Shogai.Yuko
end

local function kukakuOf(id: string): string?
	local stage = Stages.get(id)
	if stage and table.find(Config.Shogai.Kukaku, stage.kukaku) then
		return stage.kukaku
	end
	return nil
end

local function baseName(name: string): string
	return (string.gsub(name, "%d+$", ""))
end

local function miseru(part: BasePart)
	part.Transparency = if mieru then MIERU_TOMEI else 1
end

-- 水平の形 mono の当たりを、高さ y0〜y1 で置く
local function newPart(mono: Shogai.Mono, y0: number, y1: number, group: string, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = mono.name
	part.Anchored = true
	part.CanCollide = true
	part.CanTouch = false
	part.CanQuery = true
	part.CastShadow = false
	part.Color = MIERU_IRO
	part.Material = Enum.Material.SmoothPlastic
	local takasa = y1 - y0
	local y = (y0 + y1) / 2
	if mono.kind == "Maru" then
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(takasa, mono.r * 2, mono.r * 2)
		part.CFrame = CFrame.new(mono.x, y, mono.z) * CFrame.Angles(0, 0, math.pi / 2)
	else
		part.Size = Vector3.new(mono.hu * 2, takasa, mono.hv * 2)
		local u = Vector3.new(mono.ux, 0, mono.uz)
		part.CFrame = CFrame.fromMatrix(Vector3.new(mono.x, y, mono.z), u, Vector3.yAxis)
	end
	part.CollisionGroup = group
	miseru(part)
	CollectionService:AddTag(part, ShogaiService.TAG)
	part.Parent = parent
	return part
end

local function remove()
	local placed = current
	if not placed then
		return
	end
	current = nil
	placed.folder:Destroy()
end

-- 部品の下の端から当たりの高さ
local function takasaOf(bottom: number): (number, number)
	return bottom - Config.Shogai.Shita, bottom + Config.Shogai.Takasa
end

-- 部品の 8 つの角（ワールド）
local function kadoOf(part: BasePart): { Vector3 }
	local cf, h = part.CFrame, part.Size / 2
	local list: { Vector3 } = {}
	for _, sx in { -1, 1 } do
		for _, sy in { -1, 1 } do
			for _, sz in { -1, 1 } do
				table.insert(list, cf:PointToWorldSpace(Vector3.new(sx * h.X, sy * h.Y, sz * h.Z)))
			end
		end
	end
	return list
end

-- 部品の並びを、水平の外箱どうしのすき間が chikasa 以下のものの組に分ける
local function kumiwake(parts: { BasePart }, chikasa: number): { { BasePart } }
	local hako: { { number } } = {}
	for _, part in parts do
		local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
		for _, p in kadoOf(part) do
			x0, z0, x1, z1 = math.min(x0, p.X), math.min(z0, p.Z), math.max(x1, p.X), math.max(z1, p.Z)
		end
		table.insert(hako, { x0, z0, x1, z1 })
	end
	local oya: { number } = {}
	for index in parts do
		oya[index] = index
	end
	local function ne(index: number): number
		while oya[index] ~= index do
			index = oya[index]
		end
		return index
	end
	for i = 1, #parts do
		for j = i + 1, #parts do
			local a, b = hako[i], hako[j]
			if
				a[1] - chikasa <= b[3]
				and b[1] - chikasa <= a[3]
				and a[2] - chikasa <= b[4]
				and b[2] - chikasa <= a[4]
			then
				oya[ne(i)] = ne(j)
			end
		end
	end
	local kumi: { [number]: { BasePart } } = {}
	local junban: { number } = {}
	for index, part in parts do
		local root = ne(index)
		if not kumi[root] then
			kumi[root] = {}
			table.insert(junban, root)
		end
		table.insert(kumi[root], part)
	end
	local result: { { BasePart } } = {}
	for _, root in junban do
		table.insert(result, kumi[root])
	end
	return result
end

-- 区画の Jin の下の建物と陣の道具（Config の Tatemono）に当たりを置き、個体を止める当たりを tomeru に足す。置いた数を返す
local function tatemonoOku(jin: Instance, folder: Folder, tomeru: { Shogai.Mono }): number
	local c = Config.Shogai
	local shuOf: { [string]: number } = {}
	for index, names in c.Tatemono do
		for _, name in names do
			shuOf[name] = index
		end
	end
	local kazu = 0
	for _, group in jin:GetChildren() do
		local name = group.Name
		if
			string.sub(name, 1, #KABE) == KABE
			or (string.sub(name, 1, #MON) == MON and string.sub(name, 1, #MONOMI) ~= MONOMI)
		then
			continue
		end
		local byShu: { [number]: { BasePart } } = {}
		local shuJun: { number } = {}
		for _, part in group:GetDescendants() do
			if part:IsA("BasePart") then
				local shu = shuOf[baseName(part.Name)]
				if shu then
					if not byShu[shu] then
						byShu[shu] = {}
						table.insert(shuJun, shu)
					end
					table.insert(byShu[shu], part)
				end
			end
		end
		for _, shu in shuJun do
			for _, kumi in kumiwake(byShu[shu], c.TatemonoChikasa) do
				local ookii = kumi[1]
				for _, part in kumi do
					if part.Size.X * part.Size.Z > ookii.Size.X * ookii.Size.Z then
						ookii = part
					end
				end
				local muki = ookii.CFrame.XVector
				if math.abs(muki.Y) > 0.7 then
					muki = ookii.CFrame.ZVector
				end
				local ten: { { number } } = {}
				local bottom = math.huge
				for _, part in kumi do
					for _, p in kadoOf(part) do
						table.insert(ten, { p.X, p.Z })
						bottom = math.min(bottom, p.Y)
					end
				end
				local kaku = Shogai.kakou(`{name}.{ookii.Name}`, ten, muki.X, muki.Z, c.AtsusaMin)
				if kaku then
					local y0, y1 = takasaOf(bottom)
					newPart(kaku, y0, y1, CollisionGroups.SHOGAI, folder)
					table.insert(tomeru, kaku)
					kazu += 1
				end
			end
		end
	end
	return kazu
end

-- 渡れない川の四角（#658）ごとに、岸の高さから立つ箱を置く。置いた数を返す
local function kawaOku(id: string, kukaku: string, folder: Folder, tomeru: { Shogai.Mono }): number
	local bounds = KukakuService.bounds(kukaku)
	if not bounds then
		return 0
	end
	local kazu = 0
	for index, shikaku in KukakuService.kawaOf(id) do
		local x, z = shikaku.x, shikaku.z
		local hu, hv = shikaku.sizeX / 2, shikaku.sizeZ / 2
		-- 岸（四角の南北のすぐ外）の高さ。地面の無い所は見ない
		local hikui, takai = math.huge, -math.huge
		for _, dx in { -hu / 2, 0, hu / 2 } do
			for _, dz in { -hv - 2, hv + 2 } do
				if Ground.hasGroundAt(x + dx, z + dz) then
					local y = Ground.heightAt(x + dx, z + dz)
					if y then
						hikui, takai = math.min(hikui, y), math.max(takai, y)
					end
				end
			end
		end
		if hikui > takai then
			hikui, takai = bounds.Position.Y, bounds.Position.Y
		end
		local kaku = Shogai.kakuOf(`Kawa{index}`, x, z, 1, 0, shikaku.sizeX, shikaku.sizeZ, Config.Shogai.AtsusaMin)
		if kaku then
			newPart(kaku, hikui - Config.Shogai.Shita, takai + Config.Shogai.Takasa, CollisionGroups.SHOGAI, folder)
			table.insert(tomeru, kaku)
			kazu += 1
		end
	end
	return kazu
end

local function build(id: string): string?
	remove()
	local kukaku = kukakuOf(id)
	if not kukaku then
		return `ステージ {id} の区画は当たりを置く区画（Config.luau の Shogai 節の Kukaku）でない`
	end
	local root = KukakuService.get(kukaku)
	if not root then
		return `区画 {kukaku} が無い`
	end
	local c = Config.Shogai
	local folder = Instance.new("Folder")
	folder.Name = ShogaiService.FOLDER
	CollectionService:AddTag(folder, Ground.IGNORE_TAG)
	local mondai: { string } = {}
	local tomeru: { Shogai.Mono } = {}
	local ki, takezaba, kabe, tatemono = 0, 0, 0, 0
	local kabeGroup = if c.KabeKotai then CollisionGroups.SHOGAI else CollisionGroups.SHOGAI_PLAYER

	local keshiki = root:FindFirstChild(KESHIKI)
	if keshiki then
		for _, mori in keshiki:GetChildren() do
			if string.sub(mori.Name, 1, #MORI) ~= MORI then
				continue
			end
			for _, tree in mori:GetChildren() do
				local mesh = if tree:IsA("MeshPart") then tree else tree:FindFirstChildWhichIsA("MeshPart", true)
				if not mesh then
					table.insert(mondai, `木 {tree.Name} にメッシュが無い`)
					continue
				end
				local meshId = string.match(mesh.MeshId, "%d+") or ""
				local miki = c.Miki[meshId]
				if not miki then
					table.insert(mondai, `木 {tree.Name} のメッシュ {meshId} の幹の形が Config に無い`)
					continue
				end
				local cf, size = mesh.CFrame, mesh.Size
				if cf.UpVector.Y < TATTEIRU then
					table.insert(mondai, `木 {tree.Name} が傾いている`)
					continue
				end
				local maru = Shogai.mikiOf(
					tree.Name,
					miki,
					cf.Position.X,
					cf.Position.Z,
					cf.XVector.X,
					cf.XVector.Z,
					cf.ZVector.X,
					cf.ZVector.Z,
					size.Y,
					c.MikiMin
				)
				local y0, y1 = takasaOf(cf.Position.Y - size.Y / 2)
				newPart(maru, y0, y1, CollisionGroups.SHOGAI, folder)
				table.insert(tomeru, maru)
				ki += 1
			end
		end
		local takeFolder = keshiki:FindFirstChild(TAKEZABA)
		if takeFolder then
			for _, taba in takeFolder:GetChildren() do
				if not taba:IsA("Model") then
					continue
				end
				local cf, size = taba:GetBoundingBox()
				local kaku = Shogai.kakuOf(
					taba.Name,
					cf.Position.X,
					cf.Position.Z,
					cf.XVector.X,
					cf.XVector.Z,
					size.X,
					size.Z,
					c.AtsusaMin
				)
				if kaku then
					local y0, y1 = takasaOf(cf.Position.Y - size.Y / 2)
					newPart(kaku, y0, y1, CollisionGroups.SHOGAI, folder)
					table.insert(tomeru, kaku)
					takezaba += 1
				end
			end
		end
	end

	-- 陣は、区画の直下（伊賀4）か、景色の道具が一緒に置く Keshiki の下（伊賀1）
	local jin = root:FindFirstChild(JIN) or (keshiki and keshiki:FindFirstChild(JIN))
	if jin then
		-- 木の柵の貫は 1 区間に 2 本（高さ違い）。水平の形が同じものは 1 つにまとめ、低い方の下の端から立てる
		local kabeList: { [string]: { kaku: Shogai.Kaku, bottom: number } } = {}
		local junban: { string } = {}
		for _, group in jin:GetChildren() do
			if string.sub(group.Name, 1, #JIN) ~= JIN then
				continue
			end
			for _, part in group:GetDescendants() do
				if not part:IsA("BasePart") or not KABE_BUHIN[baseName(part.Name)] then
					continue
				end
				local cf, size = part.CFrame, part.Size
				if math.abs(cf.UpVector.Y) < TATTEIRU then
					table.insert(mondai, `{group.Name} の {part.Name} が傾いている`)
					continue
				end
				local kaku = Shogai.kakuOf(
					`{group.Name}.{part.Name}`,
					cf.Position.X,
					cf.Position.Z,
					cf.XVector.X,
					cf.XVector.Z,
					size.X,
					size.Z,
					c.AtsusaMin
				)
				if not kaku then
					continue
				end
				local bottom = cf.Position.Y - size.Y / 2
				local key = `{round1(kaku.x)},{round1(kaku.z)},{round1(kaku.hu)}`
				local item = kabeList[key]
				if item then
					item.bottom = math.min(item.bottom, bottom)
				else
					kabeList[key] = { kaku = kaku, bottom = bottom }
					table.insert(junban, key)
				end
			end
		end
		for _, key in junban do
			local item = kabeList[key]
			local y0, y1 = takasaOf(item.bottom)
			newPart(item.kaku, y0, y1, kabeGroup, folder)
			if c.KabeKotai then
				table.insert(tomeru, item.kaku)
			end
			kabe += 1
		end
	end

	if jin then
		tatemono = tatemonoOku(jin, folder, tomeru)
	end
	local kawa = kawaOku(id, kukaku, folder, tomeru)

	folder.Parent = workspace
	current = {
		stageId = id,
		kukaku = kukaku,
		folder = folder,
		ki = ki,
		takezaba = takezaba,
		kabe = kabe,
		tatemono = tatemono,
		kawa = kawa,
		sakuin = Shogai.sakuin(Shogai.tsunagu(tomeru, c.Tsunagu), c.Masu),
		mono = tomeru,
		mondai = mondai,
	}
	return nil
end

local function apply(): string
	local id = stageId
	if not id then
		remove()
		return "出撃していないので、次の出撃から効く"
	end
	if not uses() then
		remove()
		return `ステージ {id} の当たりを外した`
	end
	local failed = build(id)
	if failed then
		return `置かなかった（{failed}）`
	end
	local placed = current :: Current
	return `ステージ {id} に当たりを置いた（木 {placed.ki}・竹束 {placed.takezaba}・陣幕と柵 {placed.kabe}・建物 {placed.tatemono}・川 {placed.kawa}）`
end

-- 川の壁だけを、今の川の四角（KukakuService.kawaOf）でその場で置き直し、個体が回り込む索引も作り直す（橋が落ちた時。#666。
-- 次のコマまで待たない）。川の当たりは、作る順の最後に並ぶ（build）。当たりを置いていなければ何もせず false
function ShogaiService.kawaNaosu(): boolean
	local placed = current
	if not placed then
		return false
	end
	for index = 1, placed.kawa do
		local part = placed.folder:FindFirstChild(`Kawa{index}`)
		if part then
			part:Destroy()
		end
	end
	local mono = table.move(placed.mono, 1, #placed.mono - placed.kawa, 1, {})
	placed.kawa = kawaOku(placed.stageId, placed.kukaku, placed.folder, mono)
	placed.mono = mono
	placed.sakuin = Shogai.sakuin(Shogai.tsunagu(mono, Config.Shogai.Tsunagu), Config.Shogai.Masu)
	return true
end

local function naosu()
	if yoyaku then
		return
	end
	yoyaku = true
	task.defer(function()
		yoyaku = false
		local ok, err = pcall(apply)
		if not ok then
			warn(`ShogaiService: 当たりを置けなかった: {err}`)
		end
	end)
end

-- 個体の次に歩く点（MichiShohekiService へ渡す）
local function yokeru(fromX: number, fromZ: number, toX: number, toZ: number): (number, number)
	local placed = current
	if not placed then
		return toX, toZ
	end
	local c = Config.Shogai
	return Shogai.yokeru(placed.sakuin, fromX, fromZ, toX, toZ, c.Hankei, c.Yoyu, c.Mae)
end

-- 点 (x, z) に一番近い、個体を止める当たりの名前と、太らせない形の縁までの水平の距離（中なら 0）
local function chikaiOf(placed: Current, x: number, z: number): (string?, number)
	local name: string? = nil
	local best = math.huge
	local r = 30
	for _, mono in Shogai.chikaku(placed.sakuin, x - r, z - r, x + r, z + r) do
		local d
		if mono.kind == "Maru" then
			d = math.max(0, math.sqrt((x - mono.x) ^ 2 + (z - mono.z) ^ 2) - mono.r)
		else
			local dx, dz = x - mono.x, z - mono.z
			local u = math.abs(dx * mono.ux + dz * mono.uz) - mono.hu
			local v = math.abs(-dx * mono.uz + dz * mono.ux) - mono.hv
			d = math.sqrt(math.max(u, 0) ^ 2 + math.max(v, 0) ^ 2)
		end
		if d < best then
			name, best = mono.name, d
		end
	end
	return name, best
end

local function describe(): { [string]: any }
	local placed = current
	local result: { [string]: any } = {
		oiteiru = placed ~= nil,
		settei = if uwagaki == nil then "default" elseif uwagaki then "on" else "off",
		yuko = Config.Shogai.Yuko,
		kabeKotai = Config.Shogai.KabeKotai,
		mieru = mieru,
		stageId = stageId,
	}
	if not placed then
		return result
	end
	result.kukaku = placed.kukaku
	result.kazu = {
		ki = placed.ki,
		takezaba = placed.takezaba,
		kabe = placed.kabe,
		tatemono = placed.tatemono,
		kawa = placed.kawa,
		tomeru = #placed.mono,
	}
	local member = {}
	for _, player in StageService.getMembers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local position = root.Position
			local name, kyori = chikaiOf(placed, position.X, position.Z)
			table.insert(member, {
				name = player.Name,
				ichi = { round1(position.X), round1(position.Y), round1(position.Z) },
				atari = name,
				kyori = if name then round1(kyori) else nil,
				group = root.CollisionGroup,
			})
		end
	end
	result.member = member
	result.mondai = placed.mondai
	return result
end

local function registerDebugCommands()
	DebugCommand.register(
		"SetShogai",
		"<on|off|default>",
		"障害物の当たり（木の幹・竹束・陣幕・木の柵・建物。プレイヤーと個体を止める見えない当たり）を使うかを上書きする。default で "
			.. "Config.luau の Shogai 節の Yuko に戻す。出撃している間に打つとすぐ置くか外す。テストプレイを止めれば消える",
		function(value)
			local text = string.lower(tostring(value or ""))
			if text == "on" or text == "true" then
				uwagaki = true
			elseif text == "off" or text == "false" then
				uwagaki = false
			elseif text == "default" then
				uwagaki = nil
			else
				error(`on・off・default のどれかで指定する（{tostring(value)}）`, 0)
			end
			return `障害物の当たりの設定を {tostring(uwagaki)} にした。{apply()}`
		end
	)
	DebugCommand.register(
		"MieruShogai",
		"<on|off>",
		"障害物の当たりを半透明の赤で見せるか（確かめる用）。テストプレイを止めれば消える",
		function(value)
			local text = string.lower(tostring(value or ""))
			mieru = text == "on" or text == "true"
			local placed = current
			if placed then
				for _, part in placed.folder:GetChildren() do
					if part:IsA("BasePart") then
						miseru(part)
					end
				end
			end
			return `障害物の当たりを{if mieru then "見せる" else "隠す"}`
		end
	)
	DebugCommand.register(
		"DumpShogai",
		"",
		"障害物の当たりを置いているか・設定・区画・数（木 ki・竹束 takezaba・陣幕と柵 kabe・建物と陣の道具 tatemono・川 kawa・"
			.. "個体を止めて回り込む相手 tomeru）・"
			.. "出撃メンバーの位置と一番近い当たりまでの水平の距離（member）・作るときの問題（mondai）を返す",
		function()
			return HttpService:JSONEncode(describe())
		end
	)
end

function ShogaiService.start()
	CollisionGroups.setup()
	registerDebugCommands()
	MichiShohekiService.setYokeruProvider(yokeru)
	StageService.started:Connect(function(info: StageService.StartInfo)
		stageId = info.stageId
		naosu()
	end)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			stageId = nil
			naosu()
		end
	end)
end

return ShogaiService
