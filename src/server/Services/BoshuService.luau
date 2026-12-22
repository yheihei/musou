--!strict
-- ロビーの募集エリア（#185 の分割案 2、#189）。募集（PartyService.isBoshu）が有効な間、エリアの四角に入った人をそのエリアの組に入れ、
-- 外へ出た人を組から抜けさせる。計算は ReplicatedStorage.Shared.Boshu、数値は Config の Boshu 節。
--
-- - エリアは Workspace.Lobby.Boshu の部品（位置と X・Z の大きさ）から読む。目印の形式は仮で、ロビーの区画（#51）で決め直す
-- - 目印が無い間は、ロビーの出現位置の前に仮のエリアを並べる（workspace.BoshuKari。実行中だけ作り、プレースには保存しない。
--   当たり判定は無く、真下に地面がある所にだけ置く）
-- - 組のいないエリアに入った人は、組を作ってリーダーになる（上限は KiteiJogen）。組のいるエリアに入った人は、その組に入る。
--   満員などで入れなければ、入らないまま（エリアの中にいる間、間隔ごとに試す）
-- - エリアの上の札に、組の人数と上限を出す（組がいなければ「出陣」。#368）。満員の組（在籍の人数が上限と同じで、これ以上は
--   人が入れない。Boshu.manin）の札は、数を赤くして上に「満員」を出す。人数そろいの検査（PartyService.isSoroi）の旗は
--   見ない（#191 の PM判断 2026-11-13。検査が無効でも、上限まで埋まった組には入れないので）。
--   確認用に、札（Fuda）の Attribute の Manin と DumpBoshu の manin（どちらも満員の間だけ true）で読める
-- - 組に入ろうとして定員で断られた人（PartyDaicho の Manin）には、本人の Player の Attribute（Boshu.ANNAI_ATTRIBUTE）に
--   断った組の上限を書く（#191 の PM判断 2026-11-13。画面は BoshuAnnaiController）。出撃した後の組などほかの理由では書かない。
--   エリアの中にいる間は間隔ごとに入り直しを試すが、Attribute は値が変わったときしか書かないので、知らせは増えない。
--   消すのは、組に入れたとき、エリアの余白の外へ出たとき、別のエリアで断られなかったとき、断った組が消えたか空きが
--   できたとき、退出の入り直し待ちの間、キャラクターがいない間、募集が無効になったとき。上限が変われば値も変わる。
--   確認用に、DumpBoshu の annai（人ごとの、案内を出したエリア area と上限 jogen）で読める
-- - 今のエリア（目印からでも仮のエリアでも）の位置・大きさ・地面の高さ（目印の上の面）・満員かを、ReplicatedStorage の
--   Boshu.ICHIRAN（BoshuArea）に 1 エリア 1 つの Configuration の Attribute で書く（#368。クライアントの BoshuHikariController が
--   Workspace のストリーミングに頼らずに読み、光の柱と足元の縁を出す）。フォルダは実行中に作る（動いている rojo serve は
--   default.project.json の木の追加を拾わない）。満員は変わったときだけ書く
-- - 募集が無効になったら、仮のエリアとエリアの一覧を片付ける。組は PartyService が解く
-- - ここで組から抜けさせるのは、ここで組に入れた人だけ（窓口で入れた人は動かさない）
-- - 退出（BoshuService.taishutsu。出撃前の画面を閉じる操作の受け口。#185 の PM判断 2026-11-12）は、組から抜けさせて
--   （リーダーなら次に早く入った人が引き継ぐ。PartyDaicho.nukeru）、入り直し待ちにする。退出したときのエリアの余白の外へ
--   一度出るまで、どのエリアの組にも入れない。出てから入り直せば、また組に入る。
--   クライアントからは Remotes.TaishutsuKumi（出撃前の画面の閉じると最初の段の B。引数なし。本人だけ抜ける）、窓口は TaishutsuKumi。
--   Remote は、組がロビーのフェーズのときだけ受ける（出撃を受け付けた後の組からは抜けさせない）。組にいない人の分は何もしない（連打）

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Boshu = require(ReplicatedStorage.Shared.Boshu)
local Config = require(ReplicatedStorage.Shared.Config)
local Mejirushi = require(ReplicatedStorage.Shared.Mejirushi)
local MojiFuda = require(ReplicatedStorage.Shared.MojiFuda)
local NinzuHyoji = require(ReplicatedStorage.Shared.NinzuHyoji)
local PartyDaicho = require(ReplicatedStorage.Shared.PartyDaicho)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local KukakuService = require(script.Parent.KukakuService)
local PartyService = require(script.Parent.PartyService)

local BoshuService = {}

-- プレースの募集エリアの目印のフォルダ（Workspace.Lobby の下）
local MEJIRUSHI = "Boshu"
-- 仮のエリアを置くフォルダ（workspace の下）
local KARI = "BoshuKari"
-- 地面を探す光線の、出現位置からの上と下の長さ
local JIMEN_UE = 40
local JIMEN_SHITA = 120
-- 札の文字の色（いつも）と、満員の組の札の色
local FUDA_IRO = Color3.new(1, 1, 1)
local MANIN_IRO = Color3.fromRGB(230, 70, 60)
-- 満員の印の名前（札の BillboardGui の下）と、札の高さのうち印に使う割合
local MANIN = "Manin"
local MANIN_WARIAI = 0.4

type Oki = {
	area: Boshu.Area,
	-- 札の文字。目印から読んだエリアにも付ける
	fuda: TextLabel,
	-- 地面の高さ（目印の部品の上の面）
	bottom: number,
	-- エリアの一覧（Boshu.ICHIRAN）の、このエリアの Configuration（一覧を書くまで nil）
	ichiran: Configuration?,
}

-- 置いてあるエリア（並びの順）。募集が無効な間は空
local oki: { Oki } = {}
-- エリアの出どころ（Mejirushi か Kari）。置いていなければ nil
local dedokoro: string? = nil
-- エリアにいる組の番号（エリアの ID から）
local areaKumi: { [string]: number } = {}
-- ここで組に入れた人の、今いるエリア（UserId から）
local ima: { [number]: string } = {}
-- 退出した人の入り直し待ち（UserId から、退出したときのエリア）
local machi = Boshu.newMachi()
-- 定員で断られて、満員の案内を出している人（UserId から、断ったエリアと組の上限）
local annai: { [number]: { area: string, jogen: number } } = {}
local nokori = 0
-- エリアの一覧のフォルダ（ReplicatedStorage.BoshuArea。start で作る）
local ichiran: Folder

local function areasOf(): { Boshu.Area }
	local areas = {}
	for _, entry in oki do
		table.insert(areas, entry.area)
	end
	return areas
end

-- エリアの上の札。親の部品の上に浮かせる
local function fudaOf(parent: BasePart): TextLabel
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Fuda"
	billboard.Size = UDim2.fromScale(8, 3)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 7, 0)
	billboard.MaxDistance = 160
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = FUDA_IRO
	label.TextStrokeTransparency = 0.3
	label.Text = ""
	label.Parent = billboard
	-- 満員の印。満員の間だけ、数の上に出す
	local manin = Instance.new("TextLabel")
	manin.Name = MANIN
	manin.Size = UDim2.fromScale(1, MANIN_WARIAI)
	manin.BackgroundTransparency = 1
	manin.Font = Enum.Font.GothamBold
	manin.TextScaled = true
	manin.TextColor3 = MANIN_IRO
	manin.TextStrokeTransparency = 0.3
	MojiFuda.kaku(manin, NinzuHyoji.MANIN_FUGO)
	manin.Visible = false
	manin.Parent = billboard
	billboard.Parent = parent
	return label
end

-- プレースの目印からエリアを読む。無ければ空
local function yomuMejirushi(): { Oki }
	local lobby = workspace:FindFirstChild(Mejirushi.LOBBY)
	local folder = lobby and lobby:FindFirstChild(MEJIRUSHI)
	local result: { Oki } = {}
	for _, part in if folder then folder:GetChildren() else {} do
		if part:IsA("BasePart") then
			table.insert(result, {
				area = {
					id = part.Name,
					x = part.Position.X,
					z = part.Position.Z,
					hx = part.Size.X / 2,
					hz = part.Size.Z / 2,
				},
				fuda = fudaOf(part),
				bottom = part.Position.Y + part.Size.Y / 2,
			})
		end
	end
	table.sort(result, function(a, b)
		return a.area.id < b.area.id
	end)
	return result
end

-- 仮のエリアを、ロビーの出現位置の前の、真下に地面がある所に置く
local function okuKari(): { Oki }
	local spawn = KukakuService.lobbySpawn()
	if not spawn then
		return {}
	end
	local folder = Instance.new("Folder")
	folder.Name = KARI
	local look = spawn.CFrame.LookVector
	local muki = Vector3.new(look.X, 0, look.Z)
	muki = if muki.Magnitude > 0.01 then muki.Unit else Vector3.new(0, 0, -1)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude: { Instance } = { folder }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(exclude, player.Character)
		end
	end
	params.FilterDescendantsInstances = exclude
	local result: { Oki } = {}
	local nashi: { string } = {}
	for _, area in Boshu.kariAreas(spawn.Position.X, spawn.Position.Z, muki.X, muki.Z) do
		local ue = Vector3.new(area.x, spawn.Position.Y + JIMEN_UE, area.z)
		local hit = workspace:Raycast(ue, Vector3.new(0, -(JIMEN_UE + JIMEN_SHITA), 0), params)
		if hit then
			local part = Instance.new("Part")
			part.Name = area.id
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
			part.Material = Enum.Material.Neon
			part.Color = Color3.fromRGB(255, 200, 80)
			part.Transparency = 0.6
			part.Size = Vector3.new(area.hx * 2, 0.2, area.hz * 2)
			part.Position = Vector3.new(area.x, hit.Position.Y + 0.15, area.z)
			part.Parent = folder
			table.insert(result, { area = area, fuda = fudaOf(part), bottom = part.Position.Y + part.Size.Y / 2 })
		else
			table.insert(nashi, area.id)
		end
	end
	if #result == 0 then
		-- 1 つも置けなかった（起動した直後で地面がまだ無いなど）。片付けて、次の回にやり直す
		folder:Destroy()
		return result
	end
	if #nashi > 0 then
		warn(
			`BoshuService: 仮の募集エリア {table.concat(nashi, "・")} の真下に地面が無いので置かない`
		)
	end
	folder.Parent = workspace
	return result
end

-- 満員の案内を出す（areaId と jogen）か、消す（どちらも nil）。値が変わったときだけ Attribute を書く
local function setAnnai(player: Player, areaId: string?, jogen: number?)
	local mae = annai[player.UserId]
	if areaId and jogen then
		if mae and mae.area == areaId and mae.jogen == jogen then
			return
		end
		annai[player.UserId] = { area = areaId, jogen = jogen }
		player:SetAttribute(Boshu.ANNAI_ATTRIBUTE, jogen)
	elseif mae then
		annai[player.UserId] = nil
		player:SetAttribute(Boshu.ANNAI_ATTRIBUTE, nil)
	end
end

local function kesuAnnai()
	for _, player in Players:GetPlayers() do
		setAnnai(player, nil, nil)
	end
	table.clear(annai)
end

local function katazukeru()
	local folder = workspace:FindFirstChild(KARI)
	if folder then
		folder:Destroy()
	end
	for _, entry in oki do
		local billboard = entry.fuda.Parent
		if billboard and billboard.Parent then
			billboard:Destroy()
		end
	end
	oki = {}
	dedokoro = nil
	ichiran:ClearAllChildren()
	table.clear(areaKumi)
	table.clear(ima)
	table.clear(machi)
	kesuAnnai()
end

-- 置いたエリアを一覧（Boshu.ICHIRAN）に書く。満員は空き（false）で始め、札を書くたびに直す
local function kakuIchiran()
	ichiran:ClearAllChildren()
	for _, entry in oki do
		local config = Instance.new("Configuration")
		config.Name = entry.area.id
		config:SetAttribute("Position", Vector2.new(entry.area.x, entry.area.z))
		config:SetAttribute("Size", Vector2.new(entry.area.hx * 2, entry.area.hz * 2))
		config:SetAttribute("Bottom", entry.bottom)
		config:SetAttribute("Manin", false)
		config.Parent = ichiran
		entry.ichiran = config
	end
end

local function oku()
	oki = yomuMejirushi()
	dedokoro = "Mejirushi"
	if #oki == 0 then
		oki = okuKari()
		-- 仮のエリアが 1 つも置けなかったら、出どころを決めずに次の回にやり直す（旗が既定で有効だと、起動した直後に来る）
		dedokoro = if #oki > 0 then "Kari" else nil
	end
	kakuIchiran()
end

-- エリアにいる組。組が無くなっていたら覚えを消して nil
local function kumiOfArea(areaId: string, kumiById: { [number]: boolean }): number?
	local kumiId = areaKumi[areaId]
	if kumiId and not kumiById[kumiId] then
		areaKumi[areaId] = nil
		return nil
	end
	return kumiId
end

local function kumiNo(kumiId: number): PartyDaicho.Kumi?
	for _, kumi in PartyService.kumiList() do
		if kumi.id == kumiId then
			return kumi
		end
	end
	return nil
end

-- エリアの組に入る（組がいなければ作る）。入れたら nil、入れなければ理由と、そのとき（今ある組に断られたとき）の組の上限
local function hairu(player: Player, areaId: string, kumiById: { [number]: boolean }): (string?, number?)
	local kumiId = kumiOfArea(areaId, kumiById)
	if kumiId then
		local riyu = PartyService.sankaKumi(player, kumiId)
		if not riyu then
			return nil, nil
		end
		local kumi = kumiNo(kumiId)
		return riyu, if kumi then kumi.jogen else nil
	end
	local made, riyu = PartyService.tsukuruKumi(player, Boshu.kiteiJogen(PartyService.isSoroi()))
	if not made then
		return riyu or "Tsukurenai", nil
	end
	areaKumi[areaId] = made
	kumiById[made] = true
	return nil, nil
end

-- 案内を出したエリアの組に、今も定員で入れないなら、その上限（境界のすぐ外で入り直しを試さない間に、案内を残すかを決める。
-- 判定の順は PartyDaicho.sanka と同じ）
local function maninNoMama(player: Player, areaId: string): number?
	local kumiId = areaKumi[areaId]
	local kumi = if kumiId then kumiNo(kumiId) else nil
	if not kumi or PartyService.kumiOf(player) or kumi.party.phase ~= "Lobby" or not PartyDaicho.isFull(kumi) then
		return nil
	end
	return kumi.jogen
end

-- 札を満員の見た目にするか、今までの見た目に戻すか。満員の間は数を赤くして下へ寄せ、上に印を出す
local function paintManin(fuda: TextLabel, manin: boolean)
	local billboard = fuda.Parent
	local shirushi = billboard and billboard:FindFirstChild(MANIN)
	fuda.TextColor3 = if manin then MANIN_IRO else FUDA_IRO
	fuda.Position = UDim2.fromScale(0, if manin then MANIN_WARIAI else 0)
	fuda.Size = UDim2.fromScale(1, if manin then 1 - MANIN_WARIAI else 1)
	if shirushi and shirushi:IsA("TextLabel") then
		shirushi.Visible = manin
	end
	if billboard then
		billboard:SetAttribute("Manin", if manin then true else nil)
	end
end

local function step()
	if not PartyService.isBoshu() then
		if dedokoro then
			katazukeru()
		end
		kesuAnnai()
		return
	end
	if not dedokoro then
		oku()
	end
	local kumiById: { [number]: boolean } = {}
	for _, kumi in PartyService.kumiList() do
		kumiById[kumi.id] = true
	end
	local areas = areasOf()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		-- この回に出す満員の案内（出さなければ nil のまま。下で消える）
		local annaiArea: string? = nil
		local annaiJogen: number? = nil
		-- 退出した人は、退出したときのエリアの余白の外へ出るまで、どのエリアにも入れない
		if
			root
			and root:IsA("BasePart")
			and not Boshu.machiChu(machi, areas, player.UserId, root.Position.X, root.Position.Z)
		then
			local mae = ima[player.UserId]
			-- ここで入れた組を、窓口などで抜けていたら、外にいる人として決め直す
			if mae and not PartyService.kumiOf(player) then
				mae = nil
				ima[player.UserId] = nil
			end
			local tsugi = Boshu.tsugi(areas, mae, root.Position.X, root.Position.Z)
			if tsugi ~= mae then
				if mae then
					PartyService.nukeruKumi(player)
					ima[player.UserId] = nil
				end
				if tsugi then
					local riyu, jogen = hairu(player, tsugi, kumiById)
					if not riyu then
						ima[player.UserId] = tsugi
					else
						annaiJogen = Boshu.annaiJogen(riyu, jogen)
						annaiArea = if annaiJogen then tsugi else nil
					end
				end
			end
			-- 断られたエリアの境界のすぐ外にいる間は、その組に今も定員で入れないなら案内を残す
			local maeAnnai = annai[player.UserId]
			if not tsugi and maeAnnai and Boshu.annaiNokoru(areas, maeAnnai.area, root.Position.X, root.Position.Z) then
				annaiJogen = maninNoMama(player, maeAnnai.area)
				annaiArea = if annaiJogen then maeAnnai.area else nil
			end
		end
		setAnnai(player, annaiArea, annaiJogen)
	end
	-- 札
	local jogenById: { [number]: { ninzu: number, jogen: number } } = {}
	for _, kumi in PartyService.kumiList() do
		jogenById[kumi.id] = { ninzu = #kumi.party.members, jogen = kumi.jogen }
	end
	for _, entry in oki do
		local kumiId = areaKumi[entry.area.id]
		local found = if kumiId then jogenById[kumiId] else nil
		if kumiId and not found then
			areaKumi[entry.area.id] = nil
		end
		local manin = found ~= nil and Boshu.manin(found.ninzu, found.jogen)
		-- 数の札は数のまま、組のいないエリアの札は符号で書く（クライアントが今の言語で出す。#392）
		MojiFuda.kaku(entry.fuda, if found then Boshu.fuda(found.ninzu, found.jogen) else Boshu.FUDA_AKI_FUGO)
		paintManin(entry.fuda, manin)
		local config = entry.ichiran
		if config and config:GetAttribute("Manin") ~= manin then
			config:SetAttribute("Manin", manin)
		end
	end
end

-- 組から退出する（出撃前の画面を閉じる操作と同じ処理）。組にいなければ false。
-- 抜けた本人には空の PartyState が届いて出撃前の画面が閉じ、残った人には組の PartyState が届く
function BoshuService.taishutsu(player: Player): boolean
	if not PartyService.kumiOf(player) then
		return false
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		Boshu.taishutsu(machi, areasOf(), player.UserId, ima[player.UserId], root.Position.X, root.Position.Z)
	end
	ima[player.UserId] = nil
	return PartyService.nukeruKumi(player)
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpBoshu",
		"",
		"募集エリアの様子を JSON で返す。boshu は募集を使っているか、dedokoro はエリアの出どころ（Mejirushi はプレースの目印、Kari は仮）、area はエリアごとの ID・中心 x z・辺の半分 hx hz・地面の高さ bottom・いる組 kumi・札の文 fuda（組がいなければ「出陣」）・満員の見た目か manin（満員の間だけ true。人数そろいの検査の旗は見ない）・光の柱を出すか hikari（クライアントへ渡すエリアの一覧 ReplicatedStorage.BoshuArea の Manin が false の間だけ true。#368）、ima はここで組に入れた人の今いるエリア、machi は退出して入り直し待ちの人の、外へ出るまで待つエリア、annai は定員で断られて満員の案内を出している人の、断ったエリア area と組の上限 jogen（Player の Attribute の BoshuManin と同じ数）",
		function()
			local areaDump = {}
			for _, entry in oki do
				table.insert(areaDump, {
					id = entry.area.id,
					x = entry.area.x,
					z = entry.area.z,
					hx = entry.area.hx,
					hz = entry.area.hz,
					bottom = entry.bottom,
					kumi = areaKumi[entry.area.id],
					fuda = entry.fuda.Text,
					manin = if entry.fuda.Parent then entry.fuda.Parent:GetAttribute("Manin") else nil,
					hikari = if entry.ichiran then entry.ichiran:GetAttribute("Manin") == false else nil,
				})
			end
			local imaDump = {}
			for _, player in Players:GetPlayers() do
				imaDump[player.Name] = ima[player.UserId]
			end
			local machiDump = {}
			for _, player in Players:GetPlayers() do
				machiDump[player.Name] = machi[player.UserId]
			end
			local annaiDump = {}
			for _, player in Players:GetPlayers() do
				annaiDump[player.Name] = annai[player.UserId]
			end
			return HttpService:JSONEncode({
				boshu = PartyService.isBoshu(),
				dedokoro = dedokoro,
				area = areaDump,
				ima = imaDump,
				machi = machiDump,
				annai = annaiDump,
			})
		end
	)
	DebugCommand.register(
		"TaishutsuKumi",
		"<プレイヤー名>",
		"プレイヤーを組から退出させる（出撃前の画面を閉じる操作と同じ処理。#185）。NukeruKumi と違い、立っている募集エリアの余白の外へ一度出るまで、どのエリアの組にも入り直さない（DumpBoshu の machi）",
		function(name)
			local player = DebugCommand.findPlayer(name)
			if not BoshuService.taishutsu(player) then
				return `{player.Name} はどの組にもいない`
			end
			local area = machi[player.UserId]
			return `{player.Name} が組から退出した（{if area
				then `募集エリア {area} の外へ出るまで入り直さない`
				else "募集エリアの外"}）`
		end
	)
	DebugCommand.register(
		"WarpToBoshu",
		"<プレイヤー名> <エリア ID|soto>",
		"プレイヤーを募集エリアの中心へ移す（soto はロビーの出現位置へ）。歩かずに出入りを確かめる用（確認用）",
		function(name, areaId)
			local player = DebugCommand.findPlayer(name)
			local character = player.Character
			if not character then
				error(`{player.Name} のキャラクターがいない`, 0)
			end
			local root = character:FindFirstChild("HumanoidRootPart")
			local takasa = if root and root:IsA("BasePart") then root.Position.Y else 5
			if areaId == "soto" then
				local spawn = KukakuService.lobbySpawn()
				if not spawn then
					error("ロビーの出現位置が無い", 0)
				end
				character:PivotTo(CFrame.new(spawn.Position.X, takasa, spawn.Position.Z))
				return `{player.Name} をロビーの出現位置へ移した`
			end
			local area = if type(areaId) == "string" then Boshu.get(areasOf(), areaId) else nil
			if not area then
				error(`募集エリア {tostring(areaId)} が無い（DumpBoshu の id）`, 0)
			end
			character:PivotTo(CFrame.new(area.x, takasa, area.z))
			return `{player.Name} を募集エリア {area.id} へ移した`
		end
	)
end

-- Remotes.TaishutsuKumi。引数は読まない。組がロビーのフェーズのときだけ、送った本人を退出させる
local function onTaishutsuKumi(player: Player)
	local kumi = PartyService.kumiOf(player)
	if not kumi or kumi.party.phase ~= "Lobby" then
		return
	end
	BoshuService.taishutsu(player)
end

function BoshuService.start()
	-- エリアの一覧のフォルダ。default.project.json に足すと、動いている rojo serve が拾わないので、ここで作る
	local folder = Instance.new("Folder")
	folder.Name = Boshu.ICHIRAN
	folder.Parent = ReplicatedStorage
	ichiran = folder
	registerDebugCommands()
	-- TaishutsuKumi は default.project.json に宣言してある。動いている rojo serve は宣言の追加を拾わないので（開き直すまで
	-- プレースに無い）、無ければここで作る（PartyService の SetKumiJogen と同じ）。宣言が届いた後は何もしない
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local taishutsuRemote = remotes:FindFirstChild("TaishutsuKumi")
	if not taishutsuRemote then
		taishutsuRemote = Instance.new("RemoteEvent")
		taishutsuRemote.Name = "TaishutsuKumi"
		taishutsuRemote.Parent = remotes
	end
	(taishutsuRemote :: RemoteEvent).OnServerEvent:Connect(onTaishutsuKumi)
	Players.PlayerRemoving:Connect(function(player: Player)
		ima[player.UserId] = nil
		annai[player.UserId] = nil
		Boshu.machiKesu(machi, player.UserId)
	end)
	RunService.Heartbeat:Connect(function(dt: number)
		nokori -= dt
		if nokori > 0 then
			return
		end
		nokori = Config.Boshu.Kankaku
		step()
	end)
end

return BoshuService
