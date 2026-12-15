--!strict
-- 伊賀3「甲賀の城 総攻め」（Iga3）の区画を、プレースの Workspace.Stages.Iga3 に置く道具（#240 の PM判断 2026-12-03 14:20・
-- 2026-12-04 20:05「check が通れば place までしてよい」）。伊賀2 の区画の道具（iga2shin_kukaku.luau）と同じ形。ゲームには
-- 入らない（Rojo の同期の外）。中身をそのまま流して使う。Lune の検査（iga3_kukaku.spec.luau）からも読む。
--
-- 置く物（伊賀1・伊賀2 の区画と同じ持ち方。区画のフォルダの下に並べる）
-- - Floor: 平らな床（サーバーが作っていた灰箱の床と同じ大きさ・位置・色。KukakuService.tsukuruKariKukaku）。草の模様の材質
--   （MaterialVariant。城の表の YUKA_MOYO。#349）
-- - SotoKabeKita・Minami・Higashi・Nishi: 外周の壁（門の壁と同じ高さ・厚み・色）
-- - Mejirushi.Bounds: 区画の範囲の目印（タグ Mejirushi）
-- - Shiro: 甲賀の城の見た目（部品の並びは src/shared/Iga3Shiro.luau、組み立ては src/shared/Iga2ShinShiroKumitate.luau。
--   サーバーが灰箱に重ねるものと同じ。見た目だけで、当たり・接触・空間クエリなし。篝火と石灯籠の炎・明かりがある。#283）。
--   拠点の陣の飾り（陣幕・幟・小さな旗。#351）のうち、通常拠点の布と紋の板には、組み立てが、伊賀1 の拠点の布と同じ印
--   （タグ KyotenIro と Attribute の Kyoten = 拠点 ID）と空の紋の面（名前が Kamon の Decal）を付ける。出撃している間、
--   KyotenService が今の所属の軍の色と紋に替える。本陣の紋は、置く時に紋の表（src/shared/Kamon.luau）の画像を貼る
--   （表の ID を書き換えたら、置き直す）。陣・道・曲輪・本丸の小物（#347。src/shared/Iga3Komono.luau。柵の内と道の端の道具・
--   屋敷と長屋と蔵・物見櫓・竹・沢・木戸・櫓門の鯱と狭間）も同じ並びに入っている（形は Block・Wedge・Cylinder・Ball、
--   材質は Roblox の素の材質の名前で、組み立ては今までのまま）
-- - Enkei: 区画の外の遠景（#350・#370。東西の段々畑の上の城下の家。部品の並びは src/shared/Iga3Enkei.luau）。山・丘・
--   段々畑・田畑と林は、地形と林の道具 tools/place/iga3_keshiki.luau が Terrain と区画の下の Keshiki に置く（この道具は
--   置き直しのとき Keshiki を新しい区画へ引き継ぐ）。Model 1 つにまとめ、どの部品も見た目だけ（当たり・接触・空間
--   クエリ・影なし）。区画の範囲（800 × 1000）の外へ出るので、ほかの区画の範囲・ロビー・ほかの区画の地形から 1024 以上
--   離れているかを、置く前に確かめる。
--   読み込み方は下の ENKEI_STREAMING で替える（StreamingEnabled で、遠くの部品は近づくまで読み込まれないため）
--   - "Persistent": いつも読み込む（Model の ModelStreamingMode = Persistent。どの区画にいても読み込まれたままになる）
--   - "LevelOfDetail": 遠くでは粗い形で見せる（ModelStreamingMode = Atomic と LevelOfDetail = StreamingMesh）
--   - "Atomic": 近づくと読み込む（城のほかのまとまりと同じ。遠い山は読み込まれないことがある）
--   どれが効くかは Studio の画で決める（Model の Attribute の Streaming に、置いた時の値を書く）
-- 置かない物（今までどおりコードが出撃のたびに作る）
-- - 拠点・つながり・出撃地点・大火計地域・退避地点の目印（HaichiService が配置の構成 shikenMejirushi から作る）と、門の壁と
--   扉（MonService）、攻城兵器と櫓（HeikiService）、罠の置物。位置がまだ仮の値なので、構成に持ったままにする
--
-- プレースに区画があると、サーバーは灰箱の区画（床・外周の壁・範囲）も城の見た目も作らない（プレースの物を使う）。
-- 外せば（MODE remove）、サーバーが作る形へ戻る。伊賀1・伊賀2・ロビーの物には触れない（Workspace.Stages.Iga3 と
-- ServerStorage.Iga3KukakuHokan だけを変える）
--
-- 使い方
-- - 編集中のプレースで流す: Studio の execute_luau（Edit）かコマンドバー。Team Create のプレースでは、そのままクラウドの保存に乗る
-- - テストプレイ中は流せない（サーバーが作った灰箱の区画がある。城の見た目だけを見比べるなら窓口 SetShiro … Iga3）
-- - src/shared の Iga3Shiro・Iga3Komono・Iga3Enkei・Mon・Iga2ShinShiro・Okiba・Kamon が Rojo で同期された後に流す（Shared の写しから読む）
--
-- 失敗しても前の状態を失わない進め方
-- 1. 何も変えずに確かめる: プレース ID、編集中か、Workspace.Stages、配置の構成と部品の並び、拠点・門の座標が地図
--    （docs/map/iga-3.md の写し ZU）と合うか、ほかの区画・ロビーから離れているか、前に置いた物の印
-- 2. 新しい区画を親なしで組む
-- 3. 前に置いた区画を ServerStorage.Iga3KukakuHokan へ移し（消さない）、新しい区画を置く。途中で失敗したら元へ戻す
-- - MODE を "check" にすると 1 と 2 だけをして何も変えない
-- - MODE を "remove" にすると、区画を ServerStorage.Iga3KukakuHokan へ移すだけにする（消さない）
-- - 印の無い Iga3（手で作った区画）は上書きしない

-- 流す人が変える値
local MODE: "place" | "check" | "remove" = "place"
-- 遠景（#350）の読み込み方（頭の「Enkei」）
local ENKEI_STREAMING: "Persistent" | "LevelOfDetail" | "Atomic" = "Persistent"

-- Lune の検査から読むときは game が無いので、Roblox の型と Instance を @lune/roblox から借りる
local roblox = if game == nil then (require :: any)("@lune/roblox") else nil
local Instance = if roblox then roblox.Instance else Instance
local Vector3 = if roblox then roblox.Vector3 else Vector3
local CFrame = if roblox then roblox.CFrame else CFrame
local Color3 = if roblox then roblox.Color3 else Color3
local Enum = if roblox then roblox.Enum else Enum
local Vector2 = if roblox then roblox.Vector2 else Vector2
local NumberRange = if roblox then roblox.NumberRange else NumberRange
local NumberSequence = if roblox then roblox.NumberSequence else NumberSequence
local NumberSequenceKeypoint = if roblox then roblox.NumberSequenceKeypoint else NumberSequenceKeypoint
local ColorSequence = if roblox then roblox.ColorSequence else ColorSequence
local ColorSequenceKeypoint = if roblox then roblox.ColorSequenceKeypoint else ColorSequenceKeypoint

local Iga3Kukaku = {}

Iga3Kukaku.PLACE_ID = 115094692564083
Iga3Kukaku.VERSION = "2026-12-06.6"
Iga3Kukaku.STAGE = "Iga3"
Iga3Kukaku.MARK = "Iga3Kukaku"
Iga3Kukaku.HOKAN = "Iga3KukakuHokan"
-- ほかの区画（範囲の目印）・ロビーとの間の下限（スタッド。ADR 0006「区画どうしとロビーは StreamingTargetRadius 以上離す」。
-- 既定の 1024）
Iga3Kukaku.HANARE_MIN = 1024
-- この区画の地形の塗った印（Terrain の Attribute。地形と林の道具 iga3_keshiki.luau・src/shared/Iga3Chikei.luau の MARK）。
-- ほかの区画・ロビーとの離れを測るときに、自分の地形は数えない
Iga3Kukaku.CHIKEI_MARK = "Iga3KeshikiChikei"
-- 置き直すとき、前の区画から新しい区画へ引き継ぐ子（地形と林の道具が置いた林。この道具は組まない）
Iga3Kukaku.HIKITSUGU = { "Keshiki" }
-- 区画の中を地形にした印（Terrain の Attribute。iga3_keshiki.luau の NAKA）。印があれば、置き直した区画の床と城の地面の板を
-- 見えなくする（地形が地面を見せる。見えたままだと、地形の面と板が重なってちらつく）
Iga3Kukaku.NAKA_MARK = "Iga3KeshikiNaka"
-- 遠景の読み込み方（頭の「Enkei」）と、省いた時の値
Iga3Kukaku.ENKEI_STREAMING = { Persistent = true, LevelOfDetail = true, Atomic = true } :: { [string]: boolean }
Iga3Kukaku.ENKEI_KITEI = "Persistent"

-- 地図（docs/map/iga-3.md の「縮尺と区画」「拠点（14）」「門（5）」の表）の写し。区画の中心はワールド、拠点と門は区画の
-- 中心からのスタッド（x は東、z は南が +）。配置の構成（Haichi.luau の Iga3 の shikenMejirushi）と違えば、置かずに止める。
-- 検査が、この写しが地図の表と同じか確かめる。拠点か門を動かしたら、地図・構成・この写しを一緒に直す
Iga3Kukaku.ZU = {
	chushin = { x = 0, z = -8000 },
	sizeX = 800,
	sizeZ = 1000,
	kyoten = {
		RengoJin = { x = 0, z = 425, sizeX = 100, sizeZ = 100 },
		ZensenJin = { x = 0, z = 270, sizeX = 90, sizeZ = 90 },
		NishiTake = { x = -260, z = 180, sizeX = 90, sizeZ = 90 },
		HigashiSawa = { x = 305, z = 190, sizeX = 90, sizeZ = 90 },
		NishiKuruwa = { x = -220, z = -30, sizeX = 90, sizeZ = 90 },
		OteKuruwa = { x = 0, z = 5, sizeX = 90, sizeZ = 90 },
		HigashiKuruwa = { x = 215, z = -30, sizeX = 90, sizeZ = 90 },
		OkuNishi = { x = -110, z = -100, sizeX = 80, sizeZ = 80 },
		OkuNaka = { x = 0, z = -90, sizeX = 80, sizeZ = 80 },
		OkuHigashi = { x = 110, z = -100, sizeX = 80, sizeZ = 80 },
		Ninomaru = { x = 0, z = -232, sizeX = 80, sizeZ = 80 },
		NinoNishi = { x = -135, z = -250, sizeX = 80, sizeZ = 80 },
		NinoHigashi = { x = 135, z = -250, sizeX = 80, sizeZ = 80 },
		Honmaru = { x = 0, z = -355, sizeX = 90, sizeZ = 90 },
	} :: { [string]: { x: number, z: number, sizeX: number, sizeZ: number } },
	mon = {
		KarameteMon = { x = -240, z = 65, haba = 40 },
		OteMon = { x = 0, z = 65, haba = 40 },
		SuiMon = { x = 260, z = 65, haba = 40 },
		NinomaruMon = { x = 0, z = -155, haba = 40 },
		HonmaruMon = { x = 0, z = -305, haba = 40 },
	} :: { [string]: { x: number, z: number, haba: number } },
}

-- 灰箱の区画と同じ値（src/server/Services/KukakuService.luau の KARI_…。検査が同じ値か確かめる）
Iga3Kukaku.YUKA_ATSUMI = 4
Iga3Kukaku.YUKA_COLOR = { 107, 140, 71 }
Iga3Kukaku.BOUNDS_TAKASA = 100
Iga3Kukaku.BOUNDS_COLOR = { 120, 180, 255 }

-- 流す環境。shiro は Shared.Iga3Shiro、kumitate は Shared.Iga2ShinShiroKumitate、enkei は Shared.Iga3Enkei、haichi は
-- Shared.Haichi の Iga3 の構成、mon は Config.Mon、mejirushi は Shared.Mejirushi（名前とタグ）
export type Env = {
	placeId: number,
	isRunning: boolean,
	workspace: any,
	serverStorage: any,
	shiro: any,
	kumitate: any,
	enkei: any,
	haichi: any,
	mon: { Takasa: number, Atsusa: number, KabeColor: { number } }?,
	mejirushi: { STAGES: string, FOLDER: string, BOUNDS: string, TAG: string, LOBBY: string }?,
	addTag: (instance: any, tag: string) -> (),
	now: () -> string,
	hook: ((name: string) -> ())?,
	-- 地形の塗った印ごとの範囲（ワールドの x・z。Shared.Chikei.haniListOf で Terrain の Attribute から読む）と、範囲の
	-- 分からない印の名前。省くと地形は見ない
	chikeiHani: { { name: string, x0: number, x1: number, z0: number, z1: number } }?,
	chikeiFumei: { string }?,
	-- 区画の中を地形にしてある時（Terrain の Attribute NAKA_MARK。地形と林の道具の MODE naka）に、置いた区画の床と城の地面の板を
	-- もう一度見えなくする（Shared.ShiroChikei.kakusu）。見えなくした部品の数を返す。省くと何もしない
	kakusu: ((kukaku: any) -> number)?,
}

local function rgb(color: { number }): any
	return Color3.fromRGB(color[1], color[2], color[3])
end

-- 組み立て（Iga2ShinShiroKumitate.kumu）へ渡す、Roblox の型と Instance（Folder の名前・印・版は、部品の表 env.shiro を渡す）
Iga3Kukaku.API = {
	Instance = Instance,
	Vector3 = Vector3,
	Vector2 = Vector2,
	CFrame = CFrame,
	Color3 = Color3,
	Enum = Enum,
	NumberRange = NumberRange,
	NumberSequence = NumberSequence,
	NumberSequenceKeypoint = NumberSequenceKeypoint,
	ColorSequence = ColorSequence,
	ColorSequenceKeypoint = ColorSequenceKeypoint,
}

-- 配置の構成 haichi の区画・拠点・門が、地図の写し ZU と合うか。違う所を日本語の文で返す（合えば空）
function Iga3Kukaku.awaseOf(haichi: any): { string }
	local zu = Iga3Kukaku.ZU
	local mejirushi = haichi and haichi.shikenMejirushi
	if not mejirushi then
		return { "配置の構成に shikenMejirushi が無い" }
	end
	local chigai: { string } = {}
	local chushin = mejirushi.kariKukaku
	if not chushin or chushin.x ~= zu.chushin.x or chushin.z ~= zu.chushin.z then
		table.insert(chigai, `区画の中心が ({zu.chushin.x}, {zu.chushin.z}) でない`)
	end
	if mejirushi.kukakuSizeX ~= zu.sizeX or mejirushi.kukakuSizeZ ~= zu.sizeZ then
		table.insert(chigai, `区画の大きさが {zu.sizeX} × {zu.sizeZ} でない`)
	end
	local ids: { string } = {}
	for id in zu.kyoten do
		table.insert(ids, id)
	end
	for id in mejirushi.kyoten do
		if not zu.kyoten[id] then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	for _, id in ids do
		local a, b = zu.kyoten[id], mejirushi.kyoten[id]
		if not a then
			table.insert(chigai, `拠点 {id} が地図に無い`)
		elseif not b then
			table.insert(chigai, `拠点 {id} が構成に無い`)
		elseif a.x ~= b.x or a.z ~= b.z or a.sizeX ~= b.sizeX or a.sizeZ ~= b.sizeZ then
			table.insert(
				chigai,
				`拠点 {id} が ({b.x}, {b.z}) {b.sizeX} × {b.sizeZ}（地図は ({a.x}, {a.z}) {a.sizeX} × {a.sizeZ}）`
			)
		end
	end
	local monById: { [string]: any } = {}
	local monIds: { string } = {}
	for _, mon in mejirushi.mon or {} do
		monById[mon.id] = mon
		if not zu.mon[mon.id] then
			table.insert(monIds, mon.id)
		end
	end
	for id in zu.mon do
		table.insert(monIds, id)
	end
	table.sort(monIds)
	for _, id in monIds do
		local a, b = zu.mon[id], monById[id]
		if not a then
			table.insert(chigai, `門 {id} が地図に無い`)
		elseif not b then
			table.insert(chigai, `門 {id} が構成に無い`)
		elseif a.x ~= b.x or a.z ~= b.z or a.haba ~= b.haba then
			table.insert(chigai, `門 {id} が ({b.x}, {b.z}) 幅 {b.haba}（地図は ({a.x}, {a.z}) 幅 {a.haba}）`)
		end
	end
	return chigai
end

-- ほかの区画（Workspace.Stages の下の、範囲の目印 Mejirushi.Bounds を持つフォルダ）とロビー（Workspace.Lobby の部品を
-- 包む箱）と、ほかの区画の地形（Terrain の塗った印ごとの範囲 env.chikeiHani。この区画の印 CHIKEI_MARK は数えない）の
-- うち、置く区画（中心 chushin、大きさ sizeX × sizeZ）にいちばん近いものの名前と、縁どうしの間（東西か南北の離れている
-- 方。重なっていれば負）。比べる物が無ければ nil
function Iga3Kukaku.tonariOf(
	env: Env,
	chushin: { x: number, z: number },
	sizeX: number,
	sizeZ: number
): (string?, number)
	local names = env.mejirushi :: { STAGES: string, FOLDER: string, BOUNDS: string, TAG: string, LOBBY: string }
	-- { 名前, 中心 x, 中心 z, 半分の幅 x, 半分の幅 z }
	local hako: { { any } } = {}
	local stages = env.workspace:FindFirstChild(names.STAGES)
	for _, child in if stages then stages:GetChildren() else {} do
		local folder = child:FindFirstChild(names.FOLDER)
		local bounds = if folder then folder:FindFirstChild(names.BOUNDS) else nil
		if child.Name ~= Iga3Kukaku.STAGE and bounds and bounds:IsA("BasePart") then
			local p = bounds.CFrame.Position
			table.insert(hako, { child.Name, p.X, p.Z, bounds.Size.X / 2, bounds.Size.Z / 2 })
		end
	end
	local lobby = env.workspace:FindFirstChild(names.LOBBY)
	local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
	for _, part in if lobby then lobby:GetDescendants() else {} do
		if part:IsA("BasePart") then
			-- 回した部品も入るよう、いちばん長い辺の半分を取る
			local p, han = part.CFrame.Position, math.max(part.Size.X, part.Size.Y, part.Size.Z) / 2
			minX, maxX = math.min(minX, p.X - han), math.max(maxX, p.X + han)
			minZ, maxZ = math.min(minZ, p.Z - han), math.max(maxZ, p.Z + han)
		end
	end
	if maxX >= minX then
		table.insert(hako, { names.LOBBY, (minX + maxX) / 2, (minZ + maxZ) / 2, (maxX - minX) / 2, (maxZ - minZ) / 2 })
	end
	for _, item in env.chikeiHani or {} do
		if item.name ~= Iga3Kukaku.CHIKEI_MARK then
			local hanX, hanZ = (item.x1 - item.x0) / 2, (item.z1 - item.z0) / 2
			table.insert(hako, { item.name, item.x0 + hanX, item.z0 + hanZ, hanX, hanZ })
		end
	end
	local chikai: string? = nil
	local aida = math.huge
	for _, item in hako do
		local dx = math.abs(item[2] - chushin.x) - item[4] - sizeX / 2
		local dz = math.abs(item[3] - chushin.z) - item[5] - sizeZ / 2
		local d = math.max(dx, dz)
		if d < aida then
			chikai, aida = item[1], d
		end
	end
	return chikai, aida
end

-- 遠景の部品の並び list を包む水平の箱（区画の中心からの x0, x1, z0, z1。上から見て回した部品は外接の箱で数える）
function Iga3Kukaku.enkeiHakoOf(list: { any }): (number, number, number, number)
	local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
	for _, buhin in list do
		local rad = math.rad(buhin.yaw)
		local c, sn = math.abs(math.cos(rad)), math.abs(math.sin(rad))
		local hx, hz = (c * buhin.sx + sn * buhin.sz) / 2, (sn * buhin.sx + c * buhin.sz) / 2
		x0, x1 = math.min(x0, buhin.x - hx), math.max(x1, buhin.x + hx)
		z0, z1 = math.min(z0, buhin.z - hz), math.max(z1, buhin.z + hz)
	end
	return x0, x1, z0, z1
end

-- 遠景（#350・#370。城下の家）を親なしの Model で組む（組み方は Shared.Iga3Enkei.kumu。地形と林の道具 iga3_keshiki.luau と
-- 同じ）。chushin は区画の中心、streaming は読み込み方（頭の「Enkei」）。部品の数も返す。どの部品も見た目だけで、影を落とさない
function Iga3Kukaku.buildEnkei(env: Env, chushin: { x: number, z: number }, streaming: string): (any, number)
	return env.enkei.kumu(Iga3Kukaku.API, chushin, streaming)
end

-- 区画のフォルダを親なしで組む。部品の数（床・壁・範囲と、城の見た目・まとまり・明かり・炎・煙・所属で替える印・紋の面、
-- 遠景）も返す。streaming は遠景の読み込み方
function Iga3Kukaku.build(
	env: Env,
	stamp: string,
	streaming: string?
): (any, {
	yuka: number,
	kabe: number,
	shiro: number,
	matomari: number,
	akari: number,
	honoo: number,
	kemuri: number,
	iro: number,
	mon: number,
	hari: number,
	enkei: number,
})
	local Shiro = env.shiro
	local mejirushi = env.haichi.shikenMejirushi
	local chushin = mejirushi.kariKukaku
	local sizeX, sizeZ = mejirushi.kukakuSizeX, mejirushi.kukakuSizeZ
	local kukaku = Instance.new("Folder")
	kukaku.Name = Iga3Kukaku.STAGE
	kukaku:SetAttribute(Iga3Kukaku.MARK, Iga3Kukaku.VERSION)
	kukaku:SetAttribute("Kai", stamp)

	local atsumi = Iga3Kukaku.YUKA_ATSUMI
	local yuka = Instance.new("Part")
	yuka.Name = "Floor"
	yuka.Anchored = true
	yuka.Size = Vector3.new(sizeX, atsumi, sizeZ)
	yuka.CFrame = CFrame.new(chushin.x, -atsumi / 2, chushin.z)
	yuka.Material = Enum.Material.Grass
	yuka.Color = rgb(Iga3Kukaku.YUKA_COLOR)
	-- 草の模様の材質（#349。城の表の YUKA_MOYO。MaterialVariant は MaterialService に道具 moyo.luau が置く）。曲輪の地面の
	-- 色の板の下は見えないので、見えるのは城の外の草の地面だけ。拠点の範囲の色（サーバーの目印）は床と別の部品で変わらない
	if Shiro.YUKA_MOYO then
		yuka.MaterialVariant = Shiro.YUKA_MOYO
	end
	yuka.TopSurface = Enum.SurfaceType.Smooth
	yuka.BottomSurface = Enum.SurfaceType.Smooth
	yuka.Parent = kukaku

	-- 外周の壁。床の縁の内側に、門の壁と同じ高さ・厚み・色で 4 枚
	local mon = env.mon :: { Takasa: number, Atsusa: number, KabeColor: { number } }
	local names = env.mejirushi :: { STAGES: string, FOLDER: string, BOUNDS: string, TAG: string, LOBBY: string }
	local takasa, atsusa = mon.Takasa, mon.Atsusa
	local hanX, hanZ = sizeX / 2 - atsusa / 2, sizeZ / 2 - atsusa / 2
	local sotoKabe = {
		{ name = "SotoKabeKita", x = 0, z = -hanZ, sizeX = sizeX, sizeZ = atsusa },
		{ name = "SotoKabeMinami", x = 0, z = hanZ, sizeX = sizeX, sizeZ = atsusa },
		{ name = "SotoKabeHigashi", x = hanX, z = 0, sizeX = atsusa, sizeZ = sizeZ },
		{ name = "SotoKabeNishi", x = -hanX, z = 0, sizeX = atsusa, sizeZ = sizeZ },
	}
	for _, item in sotoKabe do
		local kabe = Instance.new("Part")
		kabe.Name = item.name
		kabe.Anchored = true
		kabe.CanTouch = false
		kabe.CastShadow = false
		kabe.Size = Vector3.new(item.sizeX, takasa, item.sizeZ)
		kabe.CFrame = CFrame.new(chushin.x + item.x, takasa / 2, chushin.z + item.z)
		kabe.Material = Enum.Material.Concrete
		kabe.Color = rgb(mon.KabeColor)
		kabe.TopSurface = Enum.SurfaceType.Smooth
		kabe.BottomSurface = Enum.SurfaceType.Smooth
		kabe.Parent = kukaku
	end

	-- 範囲の目印
	local folder = Instance.new("Folder")
	folder.Name = names.FOLDER
	local bounds = Instance.new("Part")
	bounds.Name = names.BOUNDS
	bounds.Anchored = true
	bounds.CanCollide = false
	bounds.CanTouch = false
	bounds.CanQuery = false
	bounds.CastShadow = false
	bounds.Locked = true
	bounds.Size = Vector3.new(sizeX, Iga3Kukaku.BOUNDS_TAKASA, sizeZ)
	bounds.CFrame = CFrame.new(chushin.x, Iga3Kukaku.BOUNDS_TAKASA / 4, chushin.z)
	bounds.Material = Enum.Material.SmoothPlastic
	bounds.Color = rgb(Iga3Kukaku.BOUNDS_COLOR)
	bounds.Transparency = 0.9
	env.addTag(bounds, names.TAG)
	bounds.Parent = folder
	folder.Parent = kukaku

	-- 甲賀の城の見た目（サーバーが灰箱に重ねるものと同じ組み方。Shared.Iga2ShinShiroKumitate）。道具は床の上の面が高さ 0
	local list = Shiro.buhinOf(Shiro.koseiOf(env.haichi))
	local shiro, naiyo = env.kumitate.kumu(Iga3Kukaku.API, Shiro, list, chushin.x, 0, chushin.z)
	shiro.Parent = kukaku
	-- 遠景（#350）。区画のフォルダの下なので、置き直し・外すときも区画と一緒に動く
	local enkei, enkeiKazu = Iga3Kukaku.buildEnkei(env, chushin, streaming or Iga3Kukaku.ENKEI_KITEI)
	enkei.Parent = kukaku
	return kukaku,
		{
			yuka = 1,
			kabe = #sotoKabe,
			shiro = naiyo.buhin,
			matomari = naiyo.matomari,
			akari = naiyo.akari,
			honoo = naiyo.honoo,
			kemuri = naiyo.kemuri,
			iro = naiyo.iro,
			mon = naiyo.mon,
			hari = naiyo.hari,
			enkei = enkeiKazu,
		}
end

local function hokanOf(env: Env): (any, boolean)
	local folder = env.serverStorage:FindFirstChild(Iga3Kukaku.HOKAN)
	if folder then
		return folder, false
	end
	local created = Instance.new("Folder")
	created.Name = Iga3Kukaku.HOKAN
	created.Parent = env.serverStorage
	return created, true
end

function Iga3Kukaku.run(env: Env, mode: string, enkeiStreaming: string?): string
	local streaming = enkeiStreaming or Iga3Kukaku.ENKEI_KITEI
	local lines = { `[Iga3Kukaku] 版 {Iga3Kukaku.VERSION}、MODE {mode}` }
	local function stop(message: string): string
		table.insert(lines, `止めた: {message}`)
		return table.concat(lines, "\n")
	end
	if mode ~= "place" and mode ~= "check" and mode ~= "remove" then
		return stop(`MODE が {mode}（"place"・"check"・"remove" のどれか）`)
	end
	if not Iga3Kukaku.ENKEI_STREAMING[streaming] then
		return stop(`ENKEI_STREAMING が {streaming}（"Persistent"・"LevelOfDetail"・"Atomic" のどれか）`)
	end
	if env.placeId ~= Iga3Kukaku.PLACE_ID then
		return stop(`プレース ID が {env.placeId}（{Iga3Kukaku.PLACE_ID} のはず）`)
	end
	if env.isRunning then
		return stop(
			"テストプレイ中（サーバーが作った灰箱の区画がある）。編集中のプレースで流す"
		)
	end
	local names, mon = env.mejirushi, env.mon
	if not names or not mon then
		return stop("Shared.Mejirushi か Shared.Config が読めない（Rojo で同期したプレースで流す）")
	end
	local stages = env.workspace:FindFirstChild(names.STAGES)
	if not stages then
		return stop(`Workspace.{names.STAGES} が無い`)
	end
	local old = stages:FindFirstChild(Iga3Kukaku.STAGE)
	if old and old:GetAttribute(Iga3Kukaku.MARK) == nil then
		return stop(
			`{Iga3Kukaku.STAGE} がこの道具の印なしである（手で作った区画を上書きしない）`
		)
	end
	local stamp = env.now()

	if mode == "remove" then
		if not old then
			table.insert(lines, `{Iga3Kukaku.STAGE} は無い（何も変えていない）`)
			return table.concat(lines, "\n")
		end
		local backup = Instance.new("Folder")
		backup.Name = stamp
		backup.Parent = (hokanOf(env))
		old.Parent = backup
		table.insert(
			lines,
			`{Iga3Kukaku.STAGE} を ServerStorage.{Iga3Kukaku.HOKAN}.{stamp} へ移した（サーバーが灰箱の区画を作る形へ戻る）`
		)
		return table.concat(lines, "\n")
	end

	-- 何も変えずに確かめる
	local mejirushi = env.haichi and env.haichi.shikenMejirushi
	if not env.shiro or not env.kumitate or not env.enkei or not mejirushi or not mejirushi.kariKukaku then
		return stop(
			"配置の構成（Haichi の Iga3 の shikenMejirushi と区画の中心）か、城の部品の並びと組み立て・遠景の並び（Shared.Iga3Shiro・Iga2ShinShiroKumitate・Iga3Enkei）が読めない"
		)
	end
	local kosei = env.shiro.koseiOf(env.haichi)
	if not kosei then
		return stop("配置の構成の門が読めない")
	end
	local kazu = env.shiro.kazuOf(env.shiro.buhinOf(kosei))
	if kazu.buhin > env.shiro.BUHIN_MAX then
		return stop(`城の部品が {kazu.buhin}（上限 {env.shiro.BUHIN_MAX}）`)
	end
	if kazu.akari > env.shiro.AKARI_MAX or kazu.honoo > env.shiro.HONOO_MAX then
		return stop(
			`城の明かりが {kazu.akari}（上限 {env.shiro.AKARI_MAX}）、炎が {kazu.honoo}（上限 {env.shiro.HONOO_MAX}）`
		)
	end
	-- 拠点・門の座標が地図（docs/map/iga-3.md）と合うか
	local chigai = Iga3Kukaku.awaseOf(env.haichi)
	if #chigai > 0 then
		return stop(`拠点・門の座標が docs/map/iga-3.md と合わない: {table.concat(chigai, "、")}`)
	end
	-- ほかの区画・ロビー・ほかの区画の地形から離れているか（重ねない。伊賀1・伊賀2・ロビーの物には触れない）
	if env.chikeiFumei and #env.chikeiFumei > 0 then
		return stop(`範囲の分からない地形の印がある（{table.concat(env.chikeiFumei, "、")}）`)
	end
	local chikai, aida = Iga3Kukaku.tonariOf(env, mejirushi.kariKukaku, mejirushi.kukakuSizeX, mejirushi.kukakuSizeZ)
	if chikai and aida < Iga3Kukaku.HANARE_MIN then
		return stop(`{chikai} との間が {aida}（{Iga3Kukaku.HANARE_MIN} 以上離す）`)
	end
	-- 遠景（#350）: 数の上限、どの部品も区画の外、ほかの区画・ロビーから離れているか（遠景を包む箱で測る）
	local enkeiList = env.enkei.buhinOf()
	if #enkeiList > env.enkei.BUHIN_MAX then
		return stop(`遠景の部品が {#enkeiList}（上限 {env.enkei.BUHIN_MAX}）`)
	end
	local hanX, hanZ = mejirushi.kukakuSizeX / 2, mejirushi.kukakuSizeZ / 2
	for _, buhin in enkeiList do
		local bx0, bx1, bz0, bz1 = Iga3Kukaku.enkeiHakoOf({ buhin })
		if not (bx0 >= hanX or bx1 <= -hanX or bz0 >= hanZ or bz1 <= -hanZ) then
			return stop(`遠景の部品 {buhin.name} が区画の中にかかる（{buhin.x}, {buhin.z}）`)
		end
	end
	local ex0, ex1, ez0, ez1 = Iga3Kukaku.enkeiHakoOf(enkeiList)
	local enkeiChikai, enkeiAida = Iga3Kukaku.tonariOf(
		env,
		{ x = mejirushi.kariKukaku.x + (ex0 + ex1) / 2, z = mejirushi.kariKukaku.z + (ez0 + ez1) / 2 },
		ex1 - ex0,
		ez1 - ez0
	)
	if enkeiChikai and enkeiAida < Iga3Kukaku.HANARE_MIN then
		return stop(`遠景と {enkeiChikai} との間が {enkeiAida}（{Iga3Kukaku.HANARE_MIN} 以上離す）`)
	end
	local kyotenKazu = 0
	for _ in mejirushi.kyoten do
		kyotenKazu += 1
	end

	-- 親なしで組む
	local kukaku, naiyo = Iga3Kukaku.build(env, stamp, streaming)
	table.insert(
		lines,
		`床 {naiyo.yuka}、外周の壁 {naiyo.kabe}、範囲 1、城の見た目 {naiyo.shiro}（版 {env.shiro.VERSION}、まとまり {naiyo.matomari}、明かり {naiyo.akari}、炎 {naiyo.honoo}、煙 {naiyo.kemuri}、所属で替える印 {naiyo.iro}、紋の面 {naiyo.mon}、貼る画像 {naiyo.hari}）、区画 {mejirushi.kukakuSizeX} × {mejirushi.kukakuSizeZ}・中心 ({mejirushi.kariKukaku.x}, {mejirushi.kariKukaku.z})、拠点 {kyotenKazu}・門 {#mejirushi.mon} の座標は docs/map/iga-3.md と合う、ほかの区画とロビーまで {Iga3Kukaku.HANARE_MIN} 以上（{if chikai
			then `いちばん近い {chikai} まで {aida}`
			else "比べる区画なし"}）`
	)
	table.insert(
		lines,
		`遠景 {naiyo.enkei}（版 {env.enkei.VERSION}、Model {env.enkei.MODEL}、読み込み {streaming}、区画の中心から x {math.floor(
			ex0
		)}〜{math.ceil(ex1)}・z {math.floor(ez0)}〜{math.ceil(ez1)}、{if enkeiChikai
			then `いちばん近い {enkeiChikai} まで {math.floor(enkeiAida)}`
			else "比べる区画なし"}）`
	)
	if mode == "check" then
		kukaku:Destroy()
		table.insert(lines, "確かめただけ（何も変えていない）")
		return table.concat(lines, "\n")
	end

	-- 置き換える。途中で失敗したら元へ戻す
	local hokan: any = nil
	local hokanCreated = false
	local backup: any = nil
	local hikitsuida: { any } = {}
	local ok, err = pcall(function()
		-- 前の区画の林（地形と林の道具が置いた Keshiki）は、新しい区画へ移す
		if old then
			for _, name in Iga3Kukaku.HIKITSUGU do
				local child = old:FindFirstChild(name)
				if child and not kukaku:FindFirstChild(name) then
					child.Parent = kukaku
					table.insert(hikitsuida, child)
				end
			end
		end
		if old then
			hokan, hokanCreated = hokanOf(env)
			local moved = Instance.new("Folder")
			moved.Name = stamp
			moved.Parent = hokan
			backup = moved
			old.Parent = moved
		end
		if env.hook then
			env.hook("afterBackup")
		end
		kukaku.Parent = stages
		if env.hook then
			env.hook("afterParent")
		end
	end)
	if not ok then
		kukaku.Parent = nil
		for _, child in hikitsuida do
			child.Parent = old
		end
		kukaku:Destroy()
		if old then
			old.Parent = stages
		end
		if backup then
			backup:Destroy()
		end
		if hokan and hokanCreated then
			hokan:Destroy()
		end
		return stop(`置き換えで失敗したので元へ戻した: {err}`)
	end
	table.insert(lines, `置いた（Workspace.{names.STAGES}.{Iga3Kukaku.STAGE}）`)
	if old then
		table.insert(lines, `前の区画は ServerStorage.{Iga3Kukaku.HOKAN}.{stamp} へ移した`)
	end
	for _, child in hikitsuida do
		table.insert(lines, `前の区画の {child.Name} は新しい区画へ移した`)
	end
	if env.kakusu then
		table.insert(
			lines,
			`区画の中は地形なので、床と城の地面の板 {env.kakusu(kukaku)} を見えなくした`
		)
	end
	return table.concat(lines, "\n")
end

function Iga3Kukaku.studioEnv(): Env
	local RunService = game:GetService("RunService")
	local CollectionService = game:GetService("CollectionService")
	-- Shared は写しを読む（親なしの写し。プレースには入れない）。編集中のプレースの require は、前に読んだモジュールの古い中身を
	-- 覚えていることがある（2026-11-21 の伊賀2 の道具）。写しは新しい Instance なので、今の Source で読み直される。
	-- モジュールどうしの require("./…")（Iga3Shiro → Iga2ShinShiro・Mon・Okiba・Heiki → Config・Haichi・Wana）は写しの中で解決する
	local moto = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
	local shared = if moto then moto:Clone() else nil
	local function yomu(name: string): any
		local module = shared and shared:FindFirstChild(name)
		if not module then
			return nil
		end
		local ok, result = pcall(require, module)
		return if ok then result else nil
	end
	local haichi = yomu("Haichi")
	local config = yomu("Config")
	local mejirushi = yomu("Mejirushi")
	-- 地形の塗った印ごとの範囲（共通の部品 Shared.Chikei。#370）
	local chikei = yomu("Chikei")
	local chikeiHani, chikeiFumei = nil, nil
	if chikei then
		chikeiHani, chikeiFumei = chikei.haniListOf(workspace.Terrain:GetAttributes())
	end
	local shiro = yomu("Iga3Shiro")
	local shiroChikei = yomu("ShiroChikei")
	local kakusu: ((kukaku: any) -> number)? = nil
	if shiro and shiroChikei and workspace.Terrain:GetAttribute(Iga3Kukaku.NAKA_MARK) ~= nil then
		kakusu = function(kukaku: any): number
			return shiroChikei.kakusu(kukaku, shiro.FOLDER)
		end
	end
	return {
		placeId = game.PlaceId,
		isRunning = RunService:IsRunning(),
		workspace = workspace,
		serverStorage = game:GetService("ServerStorage"),
		shiro = shiro,
		kumitate = yomu("Iga2ShinShiroKumitate"),
		enkei = yomu("Iga3Enkei"),
		kakusu = kakusu,
		chikeiHani = chikeiHani,
		chikeiFumei = chikeiFumei,
		haichi = if haichi then haichi.get(Iga3Kukaku.STAGE) else nil,
		mon = if config then config.Mon else nil,
		mejirushi = mejirushi,
		addTag = function(instance: any, tag: string)
			CollectionService:AddTag(instance, tag)
		end,
		now = function(): string
			local t = os.date("*t") :: any
			return string.format("%04d%02d%02d-%02d%02d%02d", t.year, t.month, t.day, t.hour, t.min, t.sec)
		end,
	}
end

if game == nil then
	-- Lune の検査から読んだとき
	return Iga3Kukaku
end

return Iga3Kukaku.run(Iga3Kukaku.studioEnv(), MODE, ENKEI_STREAMING)
