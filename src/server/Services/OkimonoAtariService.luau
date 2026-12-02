--!strict
-- 置物の当たり（#129 の PM判断 2026-11-20。本人の「倉庫とか、柵とかに接触判定つけて。通り抜けられないように」）。
-- 出撃している間、区画の蔵の胴と拠点の低い柵に、プレイヤーだけを止める見えない当たりを置く。形の計算は
-- ReplicatedStorage.Shared.OkimonoAtari、値は Config.luau の OkimonoAtari 節にある。
-- マップ（蔵・柵）はプレースで管理する（AGENTS.md・ADR 0006）。プレースの部品は変えず（当たり判定なしのまま。切った柵の元の部品を
-- 出撃の間だけ見えなくするのは下の「見える柵」）、プレースには何も保存しない。サーバーが出撃のたびにプレースの実物の位置と
-- 大きさを読んで作るので、置き直した蔵と柵にも付く。
--
-- - 置くのは、ステージに出撃している間。どの区画にも置き、Config の Hazusu に書いた区画だけ置かない（#223 の PM判断
--   2026-12-01。前は Config の Kukaku に書いた区画だけで、伊賀1の区画 Iga1 だけだった）。蔵と柵のフォルダが無い区画では、
--   空のフォルダ Workspace.OkimonoAtari だけを置く（数は 0）。
--   使うかは Config の Yuko と、窓口の SetOkimonoAtari の上書き（on・off・default。出撃し直しても続き、テストプレイを止めれば消える）
-- - 蔵（Stages.<区画>.Kura の子 1 つが 1 棟）は、胴の部品（腰板 Koshi と白壁 Do）をまとめた箱 1 つ。屋根・軒・戸・枠には付けない
-- - 柵（Stages.<区画>.KariSenjo.Saku の部品）は、見えている部品と同じ箱。門の柱と笠木（KariSenjo.Mon）には付けない。
--   道の障壁（MichiShohekiService）の通れる範囲が柵の線を横切る口のうち、柵に切れ目（門）の無い口は当たりにしない
--   （伊賀の本陣の南と東西の、退避地点への通路。OkimonoAtari.sakuKukan）。道の障壁を置くか外したら作り直す
-- - 見える柵（#129 の PM判断 2026-11-20 11:45「見える口を 3 本の退避の通路に合わせる」）。当たりにしない区間のある柵は、
--   Config の Saku の Kiru が true なら、出撃の間だけ見える柵もその区間で切る（OkimonoAtari.kittaSaku）。元の部品は Transparency 1・
--   CastShadow false にして（元の値は覚えておく）、当たりにした区間に元の部品の写し（材質・色・厚み・高さ・向きは同じで、長さと
--   位置だけ違う。当たり判定なしのまま）を Workspace.OkimonoAtari.SakuMieru に置く。口の端に柱は足さない。
--   当たりを片付けるとき（作り直し・SetOkimonoAtari off・ロビーへ戻る・道の障壁を外して口が無くなる）は、必ず先に元の値へ戻す
--   （remove。覚えた値は置いた当たりとは別に持ち、作る途中で落ちても次の片付けで戻る）。柵を名前や親で探すクライアントの仕組みは無い
--   （蔵の透かしは Kura の子、手前の透かしは Enemies の個体だけを見る）
-- - 当たりは Workspace.OkimonoAtari の下の見えない部品（Transparency 1・Anchored・タグ OkimonoAtari）。蔵のフォルダには入れない
--   （KuraSukashiController が Kura の子を 1 棟として数える）。見えないので、標準のカメラは手前へ寄らない（今までどおり、
--   蔵を透かすのは KuraSukashiController）
-- - 衝突のグループ OkimonoAtari は、プレイヤー（CollisionGroups.PLAYER）だけとぶつかる。両軍の個体（下忍・上忍・首領）と
--   付いてくる人物は今までどおり通り抜ける（個体はまっすぐの MoveTo で歩くので、ぶつかる建物があると押し付けて止まる）。
--   既定のグループ（Default）ともぶつからないので、グループを指定しない光線と箱の検査（地面の高さ・足場・拠点の板・ミニマップの印）
--   には当たらない。念のため、フォルダにタグ NotGround（Ground.IGNORE_TAG）も付ける（Ground は付いた物の子孫にも当てない。
--   Combat/Hanno は同じタグの物を落石の岩として体のグループで探すが、個体のグループとはぶつからないので当たらない）。
--   体のグループで当てる光線（踏み込み・押し戻し・吹き飛びの壁と足もと）は、プレイヤーの体のときだけ当たる
--   （グループの登録はこのサービスの中。ほかのグループと同じ CollisionGroups.luau へ移すのが本来の場所）
-- - 決着（StageService.finished）の後は作り直さず、ロビーのフェーズへ戻ったら外す
-- - 窓口の DumpOkimonoAtari で、置いているか・数・当たりにしなかった柵の区間・切った柵と見える区間・今見えなくしている
--   元の部品の数・口・グループのぶつかり・当たりに近い地点・出撃メンバーに一番近い当たりを返す

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local OkimonoAtari = require(ReplicatedStorage.Shared.OkimonoAtari)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local CollisionGroups = require(script.Parent.Parent.CollisionGroups)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local HaichiService = require(script.Parent.HaichiService)
local KukakuService = require(script.Parent.KukakuService)
local MichiShohekiService = require(script.Parent.MichiShohekiService)
local StageService = require(script.Parent.StageService)

local OkimonoAtariService = {}

-- 当たりを置く Workspace のフォルダの名前、部品に付けるタグ、衝突のグループ
OkimonoAtariService.FOLDER = "OkimonoAtari"
OkimonoAtariService.TAG = "OkimonoAtari"
OkimonoAtariService.GROUP = "OkimonoAtari"

-- 区画の下の蔵のフォルダと、胴に当たる部品の名前（tools/place/iga1_kura.luau の白壁と腰板）
local KURA = "Kura"
local KURA_DO = { "Do", "Koshi" }
-- 区画の下の仮版の装飾のフォルダと、その下の低い柵のフォルダ（tools/place/iga1_kari.luau）
local KARI = "KariSenjo"
local SAKU = "Saku"
-- 切った柵の見える部品を置く、当たりのフォルダの下のフォルダ
local SAKU_MIERU = "SakuMieru"
-- 目印のフォルダの下の拠点のフォルダ
local KYOTEN = "Kyoten"
-- 拠点の目印がワールドの軸に沿っているとみなす、軸の成分の下限
local JIKU_SHIKII = 0.999

type Oita = { name: string, hako: OkimonoAtari.Hako }

-- 見えなくした元の物（柵の部品と、その下の絵）と、戻す値
type Kakushi = { mono: BasePart | Decal, transparency: number, castShadow: boolean? }

-- 切った柵 1 つ（窓口用）。moto は元の部品の Transparency、oita は置いた見える部品の数
type KittaOita = { name: string, jiku: "X" | "Z", kukan: { OkimonoAtari.Kukan }, moto: number, oita: number }

type Current = {
	stageId: string,
	kukaku: string,
	folder: Folder,
	-- 置いたときに道の障壁があったか
	shoheki: boolean,
	kura: { Oita },
	saku: { Oita },
	sakuBuhin: number,
	-- 口の区間で切った柵と、置いた見える部品の数
	kitta: { KittaOita },
	mieru: number,
	kekka: OkimonoAtari.Kekka,
	mondai: { string },
}

-- 今置いている当たり。置いていなければ nil
local current: Current? = nil
-- 窓口の SetOkimonoAtari の上書き（nil は既定。Config の Yuko）
local uwagaki: boolean? = nil
-- 出撃しているステージ（出撃からロビーへの戻りまで）
local stageId: string? = nil
-- 決着した（この後は道の障壁が外れても作り直さない）
local owatta = false
-- 作り直しを予約している
local yoyaku = false
-- 今見えなくしている元の物と戻す値（切った柵。current とは別に持ち、片付けるたびに必ず戻す）と、そのうちの柵の部品の数
local kakushi: { Kakushi } = {}
local kakushiBuhin = 0

local function round1(value: number): number
	return math.round(value * 10) / 10
end

local function vecOf(v: Vector3): OkimonoAtari.Vec
	return { x = v.X, y = v.Y, z = v.Z }
end

local function hakoOf(part: BasePart): OkimonoAtari.Hako
	local cframe, size = part.CFrame, part.Size
	return {
		c = vecOf(cframe.Position),
		x = vecOf(cframe.XVector),
		y = vecOf(cframe.YVector),
		z = vecOf(cframe.ZVector),
		h = { x = size.X / 2, y = size.Y / 2, z = size.Z / 2 },
	}
end

local function vector3Of(v: OkimonoAtari.Vec): Vector3
	return Vector3.new(v.x, v.y, v.z)
end

local function newPart(name: string, hako: OkimonoAtari.Hako, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = true
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(hako.h.x * 2, hako.h.y * 2, hako.h.z * 2)
	part.CFrame = CFrame.fromMatrix(vector3Of(hako.c), vector3Of(hako.x), vector3Of(hako.y), vector3Of(hako.z))
	part.CollisionGroup = OkimonoAtariService.GROUP
	CollectionService:AddTag(part, OkimonoAtariService.TAG)
	part.Parent = parent
	return part
end

-- グループを登録し、プレイヤーだけとぶつかるようにする
local function setupGroup()
	CollisionGroups.setup()
	local group = OkimonoAtariService.GROUP
	if not PhysicsService:IsCollisionGroupRegistered(group) then
		PhysicsService:RegisterCollisionGroup(group)
	end
	for _, other in { "Default", CollisionGroups.ENEMY, CollisionGroups.MIKATAGUN, CollisionGroups.RAKUSEKI, group } do
		PhysicsService:CollisionGroupSetCollidable(group, other, false)
	end
	PhysicsService:CollisionGroupSetCollidable(group, CollisionGroups.PLAYER, true)
end

local function uses(): boolean
	if uwagaki ~= nil then
		return uwagaki
	end
	return Config.OkimonoAtari.Yuko
end

-- ステージ id の区画が、当たりを置く区画なら、その名前。どの区画にも置き、置かない区画（Config の Hazusu）に書いた区画だけ
-- 置かない（OkimonoAtari.okuKa。#223）
local function kukakuOf(id: string): string?
	local stage = Stages.get(id)
	if stage and OkimonoAtari.okuKa(stage.kukaku, Config.OkimonoAtari.Hazusu) then
		return stage.kukaku
	end
	return nil
end

-- 見えなくした元の物を、覚えた値へ戻す（置いた当たりが無くても戻す）
local function modosu()
	local list = kakushi
	kakushi = {}
	kakushiBuhin = 0
	for _, item in list do
		local mono = item.mono
		mono.Transparency = item.transparency
		if mono:IsA("BasePart") and item.castShadow ~= nil then
			mono.CastShadow = item.castShadow
		end
	end
end

-- 柵の元の部品 part と、その下の部品と絵を見えなくする。元の値は kakushi に覚える
local function kakusu(part: BasePart)
	local mono: { Instance } = part:GetDescendants()
	table.insert(mono, 1, part)
	for _, item in mono do
		if item:IsA("BasePart") then
			table.insert(kakushi, { mono = item, transparency = item.Transparency, castShadow = item.CastShadow })
			item.Transparency = 1
			item.CastShadow = false
		elseif item:IsA("Decal") then
			table.insert(kakushi, { mono = item, transparency = item.Transparency })
			item.Transparency = 1
		end
	end
	kakushiBuhin += 1
end

local function remove()
	-- 切った柵の元の部品を先に戻す（見える写しを消すのと同じ再開の中）
	modosu()
	local placed = current
	if not placed then
		return
	end
	current = nil
	placed.folder:Destroy()
end

-- 蔵 1 棟ずつの胴の箱。胴の部品が無い棟は mondai に足す
local function kuraOf(root: Instance, mondai: { string }): { Oita }
	local list: { Oita } = {}
	local kura = root:FindFirstChild(KURA)
	if not kura then
		return list
	end
	for _, mune in kura:GetChildren() do
		local hako: { OkimonoAtari.Hako } = {}
		for _, name in KURA_DO do
			for _, part in mune:GetDescendants() do
				if part:IsA("BasePart") and part.Name == name then
					table.insert(hako, hakoOf(part))
				end
			end
		end
		local matome = OkimonoAtari.matome(hako)
		if matome then
			table.insert(list, { name = mune.Name, hako = matome })
		else
			table.insert(mondai, `蔵 {mune.Name} に胴の部品（{table.concat(KURA_DO, "・")}）が無い`)
		end
	end
	return list
end

-- 柵の部品の箱と、同じ順の元の部品。傾いた部品は mondai に足して除く
local function sakuOf(root: Instance, mondai: { string }): ({ OkimonoAtari.Saku }, { BasePart })
	local list: { OkimonoAtari.Saku } = {}
	local buhin: { BasePart } = {}
	local kari = root:FindFirstChild(KARI)
	local saku = kari and kari:FindFirstChild(SAKU)
	if not saku then
		return list, buhin
	end
	for _, part in saku:GetDescendants() do
		if part:IsA("BasePart") then
			local hako = hakoOf(part)
			if OkimonoAtari.tatteiru(hako, Config.OkimonoAtari.KatamukiMax) then
				table.insert(list, { name = part.Name, hako = hako })
				table.insert(buhin, part)
			else
				table.insert(mondai, `柵 {part.Name} が傾いているので当たりを置かない`)
			end
		end
	end
	return list, buhin
end

-- 切った柵 1 つの見える部品を parent に置き、置いた数を返す。元の部品の写しの名前・大きさ・位置だけを変える（材質・色・影・
-- 当たり判定なしはそのまま写る）。写せなければ nil（元の部品をそのまま見せる）
local function mieruOku(moto: BasePart, kitta: OkimonoAtari.Kitta, parent: Instance): number?
	local oita: { BasePart } = {}
	for index, hako in kitta.mieru do
		-- Archivable が false の部品は写せない（nil）
		local utsushi = moto:Clone() :: BasePart?
		if not utsushi then
			for _, part in oita do
				part:Destroy()
			end
			return nil
		end
		utsushi.Name = if #kitta.mieru > 1 then `{kitta.name}-{index}` else kitta.name
		utsushi.Size = Vector3.new(hako.h.x * 2, hako.h.y * 2, hako.h.z * 2)
		utsushi.CFrame = CFrame.fromMatrix(vector3Of(hako.c), vector3Of(hako.x), vector3Of(hako.y), vector3Of(hako.z))
		utsushi.Parent = parent
		table.insert(oita, utsushi)
	end
	return #oita
end

-- 拠点の目印の範囲。ワールドの軸に沿っていない拠点は除く（その拠点の柵は、部品をそのまま当たりにする）
local function kyotenOf(kukaku: string): { OkimonoAtari.Kyoten }
	local list: { OkimonoAtari.Kyoten } = {}
	local mejirushi = KukakuService.mejirushiOf(kukaku)
	local folder = mejirushi and mejirushi:FindFirstChild(KYOTEN)
	if not folder then
		return list
	end
	for _, part in folder:GetChildren() do
		if part:IsA("BasePart") then
			local right = part.CFrame.XVector
			local position, size = part.Position, part.Size
			if math.abs(right.X) >= JIKU_SHIKII then
				table.insert(list, { id = part.Name, x = position.X, z = position.Z, hx = size.X / 2, hz = size.Z / 2 })
			elseif math.abs(right.Z) >= JIKU_SHIKII then
				table.insert(list, { id = part.Name, x = position.X, z = position.Z, hx = size.Z / 2, hz = size.X / 2 })
			end
		end
	end
	return list
end

-- ステージ id の区画に当たりを置く。置けなければ理由を返す
local function build(id: string): string?
	remove()
	local kukaku = kukakuOf(id)
	if not kukaku then
		return `ステージ {id} の区画は当たりを置かない区画（Config.luau の OkimonoAtari 節の Hazusu）である`
	end
	local root = KukakuService.get(kukaku)
	if not root then
		return `区画 {kukaku} が無い`
	end
	local mondai: { string } = {}
	local kura = kuraOf(root, mondai)
	local sakuBuhin, sakuMoto = sakuOf(root, mondai)
	local kekka = OkimonoAtari.sakuKukan(sakuBuhin, kyotenOf(kukaku), function(x: number, z: number): boolean
		return MichiShohekiService.contains(x, z)
	end, Config.OkimonoAtari.Saku)

	local folder = Instance.new("Folder")
	folder.Name = OkimonoAtariService.FOLDER
	local kuraFolder = Instance.new("Folder")
	kuraFolder.Name = KURA
	kuraFolder.Parent = folder
	local sakuFolder = Instance.new("Folder")
	sakuFolder.Name = SAKU
	sakuFolder.Parent = folder
	local mieruFolder = Instance.new("Folder")
	mieruFolder.Name = SAKU_MIERU
	mieruFolder.Parent = folder
	for _, item in kura do
		newPart(item.name, item.hako, kuraFolder)
	end
	local saku: { Oita } = {}
	for _, item in kekka.saku do
		for index, hako in item.atari do
			local name = if #item.atari > 1 then `{item.name}-{index}` else item.name
			newPart(name, hako, sakuFolder)
			table.insert(saku, { name = name, hako = hako })
		end
	end
	-- 口の区間で切る柵の、見える部品を置く（元の部品を見えなくする前に写す）
	local kitta: { KittaOita } = {}
	local mieru = 0
	local kakusuBuhin: { BasePart } = {}
	if Config.OkimonoAtari.Saku.Kiru then
		for _, item in OkimonoAtari.kittaSaku(sakuBuhin, kekka) do
			local moto = sakuMoto[item.index]
			local oita = mieruOku(moto, item, mieruFolder)
			if oita then
				mieru += oita
				table.insert(kakusuBuhin, moto)
				table.insert(
					kitta,
					{ name = item.name, jiku = item.jiku, kukan = item.kukan, moto = moto.Transparency, oita = oita }
				)
			else
				table.insert(mondai, `柵 {item.name} を写せないので、見える柵を切らない`)
			end
		end
	end
	-- 地面の高さの計算（Ground）に数えさせない（上に個体や再出撃の人を立たせない）。フォルダに付ければ中の部品にも当たらない
	CollectionService:AddTag(folder, Ground.IGNORE_TAG)
	folder.Parent = workspace
	-- 見える部品を出したのと同じ再開の中で、元の部品を見えなくする（戻すのは remove）
	for _, moto in kakusuBuhin do
		kakusu(moto)
	end
	current = {
		stageId = id,
		kukaku = kukaku,
		folder = folder,
		shoheki = MichiShohekiService.isActive(),
		kura = kura,
		saku = saku,
		sakuBuhin = #sakuBuhin,
		kitta = kitta,
		mieru = mieru,
		kekka = kekka,
		mondai = mondai,
	}
	return nil
end

-- 今の設定と出撃の状態に合わせて、置くか外す。したことを返す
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
	return `ステージ {id} に当たりを置いた（蔵 {#placed.kura}・柵 {#placed.saku} 個。口で切った柵 {#placed.kitta}）`
end

-- 同じ再開の終わりに 1 回だけ作り直す（出撃では、MichiShohekiService が障壁を置いた後になる）
local function naosu()
	if yoyaku then
		return
	end
	yoyaku = true
	task.defer(function()
		yoyaku = false
		local ok, err = pcall(apply)
		if not ok then
			warn(`OkimonoAtariService: 当たりを置けなかった: {err}`)
		end
	end)
end

-- 点 (x, z) に一番近い当たりの名前と水平の距離。置いていなければ nil
local function chikaiOf(placed: Current, x: number, z: number): (string?, number)
	local name: string? = nil
	local kyori = math.huge
	for kind, list in { Kura = placed.kura, Saku = placed.saku } do
		for _, item in list do
			local d = OkimonoAtari.suiheiKyori(item.hako, x, z)
			if d < kyori then
				name = `{kind}.{item.name}`
				kyori = d
			end
		end
	end
	return name, kyori
end

-- 出撃地点・拠点の中心・退避地点のうち、当たりから ChitenYoyu より近い地点
local function chitenOf(placed: Current): { any }
	local ten: { { name: string, x: number, z: number } } = {}
	for _, chiten in KukakuService.shutsugekiChiten(placed.kukaku) do
		local position = chiten.cframe.Position
		table.insert(ten, { name = `Shutsugeki{chiten.number}`, x = position.X, z = position.Z })
	end
	local mejirushi = KukakuService.mejirushiOf(placed.kukaku)
	local folder = mejirushi and mejirushi:FindFirstChild(KYOTEN)
	if folder then
		for _, part in folder:GetChildren() do
			if part:IsA("BasePart") then
				table.insert(ten, { name = `Kyoten.{part.Name}`, x = part.Position.X, z = part.Position.Z })
			end
		end
	end
	for _, taihi in HaichiService.getTaihiChiten() do
		table.insert(ten, { name = `Taihi.{taihi.id}`, x = taihi.position.X, z = taihi.position.Z })
	end
	local chikai = {}
	for _, item in ten do
		local name, kyori = chikaiOf(placed, item.x, item.z)
		if name and kyori < Config.OkimonoAtari.ChitenYoyu then
			table.insert(chikai, { name = item.name, atari = name, kyori = round1(kyori) })
		end
	end
	return chikai
end

local function describe(): { [string]: any }
	local group = OkimonoAtariService.GROUP
	local butsukaru = {}
	for _, other in { "Default", CollisionGroups.PLAYER, CollisionGroups.ENEMY, CollisionGroups.MIKATAGUN } do
		butsukaru[other] = PhysicsService:CollisionGroupsAreCollidable(group, other)
	end
	local result: { [string]: any } = {
		yuko = uses(),
		uwagaki = if uwagaki == nil then "default" elseif uwagaki then "on" else "off",
		stage = stageId,
		oiteiru = current ~= nil,
		-- 今見えなくしている柵の元の部品の数（当たりを外した後は 0）
		kakushita = kakushiBuhin,
		group = butsukaru,
	}
	local placed = current
	if not placed then
		return result
	end
	result.kukaku = placed.kukaku
	result.shoheki = placed.shoheki
	result.kazu = { Kura = #placed.kura, Saku = #placed.saku, SakuMieru = placed.mieru }
	local nuke, kyotenNashi = {}, {}
	for _, item in placed.kekka.saku do
		if not item.kyoten then
			table.insert(kyotenNashi, item.name)
		end
		for _, kukan in item.nuke do
			table.insert(nuke, { name = item.name, jiku = item.jiku, a = round1(kukan.a), b = round1(kukan.b) })
		end
	end
	local kitta = {}
	for _, item in placed.kitta do
		local kukan = {}
		for _, k in item.kukan do
			table.insert(kukan, { round1(k.a), round1(k.b) })
		end
		table.insert(kitta, { name = item.name, jiku = item.jiku, mieru = kukan, oita = item.oita, moto = item.moto })
	end
	result.saku = {
		buhin = placed.sakuBuhin,
		kyotenNashi = kyotenNashi,
		nuke = nuke,
		kiru = Config.OkimonoAtari.Saku.Kiru,
		kitta = kitta,
	}
	local mon, kuchiNuke = 0, {}
	for _, kuchi in placed.kekka.kuchi do
		if kuchi.nuke then
			table.insert(kuchiNuke, {
				kyoten = kuchi.kyoten,
				haba = round1(kuchi.haba),
				aki = round1(kuchi.aki),
				kara = { round1(kuchi.kara.x), round1(kuchi.kara.z) },
				made = { round1(kuchi.made.x), round1(kuchi.made.z) },
			})
		else
			mon += 1
		end
	end
	result.kuchi = { mon = mon, nuke = kuchiNuke }
	result.chiten = chitenOf(placed)
	local member = {}
	for _, player in StageService.getMembers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local position = root.Position
			local name, kyori = chikaiOf(placed, position.X, position.Z)
			table.insert(member, {
				name = player.Name,
				ichi = { round1(position.X), round1(position.Y), round1(position.Z) },
				atari = name,
				kyori = if name then round1(kyori) else nil,
			})
		end
	end
	result.member = member
	result.mondai = placed.mondai
	return result
end

local function registerDebugCommands()
	DebugCommand.register(
		"SetOkimonoAtari",
		"<on|off|default>",
		"置物の当たり（#129。蔵の胴と拠点の低い柵の、プレイヤーだけを止める見えない当たり）を使うかを上書きする。default で "
			.. "Config.luau の OkimonoAtari 節の Yuko に戻す。出撃している間に打つとすぐ置くか外し、出撃し直しても続く。"
			.. "外すと、口の区間で切った見える柵も元の 1 枚に戻る。テストプレイを止めれば消える",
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
			local setting = if uwagaki == true
				then "使う設定にした"
				elseif uwagaki == false then "使わない設定にした"
				else "既定（Config.luau の OkimonoAtari 節の Yuko）に戻した"
			return `置物の当たりを{setting}。{apply()}`
		end
	)
	DebugCommand.register(
		"DumpOkimonoAtari",
		"",
		"置物の当たりを置いているか・設定・区画・置いたときに道の障壁があったか（shoheki）・数（kazu。蔵と柵と、切った柵の"
			.. "見える部品 SakuMieru）・柵の部品の数と当たりにしなかった区間（saku.nuke。長さの向き jiku の座標 a〜b）・口の区間で"
			.. "切った柵（saku.kitta。見える区間 mieru・置いた見える部品の数 oita・元の部品の Transparency moto。saku.kiru は "
			.. "Config の Kiru）・今見えなくしている元の部品の数（kakushita）・道が柵の線を横切る口（kuchi。門のある口の数 mon と、"
			.. "門が無く柵を当たりにしなかった口 nuke）・衝突のグループがぶつかる相手（group）・当たりに近い出撃地点と拠点の中心と"
			.. "退避地点（chiten）・出撃メンバーの位置と一番近い当たりまでの水平の距離（member）・作るときの問題（mondai）を返す",
		function()
			return HttpService:JSONEncode(describe())
		end
	)
end

function OkimonoAtariService.start()
	setupGroup()
	registerDebugCommands()
	StageService.started:Connect(function(info: StageService.StartInfo)
		stageId = info.stageId
		owatta = false
		naosu()
	end)
	StageService.finished:Connect(function()
		owatta = true
	end)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			stageId = nil
			naosu()
		end
	end)
	-- 道の障壁を置くか外したら、柵の口を決め直す（置いたときと障壁のある・なしが同じなら、そのまま）
	MichiShohekiService.changed:Connect(function()
		local placed = current
		if not stageId or owatta then
			return
		end
		if placed and placed.stageId == stageId and placed.shoheki == MichiShohekiService.isActive() then
			return
		end
		naosu()
	end)
end

return OkimonoAtariService
