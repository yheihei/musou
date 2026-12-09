--!strict
-- 伊賀4「雑賀の山の決戦」（Iga4）の区画を、Workspace.Stages.Iga4 に置く道具（#399 の PM判断 2026-12-08 03:10。前の骨組み
-- #362 の道具を置き換えた）。伊賀3 の区画の道具（iga3_kukaku.luau）と同じ形。ゲームには入らない（Rojo の
-- 同期の外）。中身をそのまま流して使う。Lune の検査（iga4_kukaku.spec.luau）からも読む。
--
-- 置く物（伊賀2・伊賀3 の区画と同じ持ち方。区画のフォルダの下に並べる）
-- - Floor: 平らな床（サーバーが作る灰箱の床と同じ大きさ・位置・色。KukakuService.tsukuruKariKukaku）
-- - SotoKabeKita・Minami・Higashi・Nishi: 外周の壁（門の壁と同じ高さ・厚み・色）
-- - Mejirushi.Bounds: 区画の範囲の目印（タグ Mejirushi）
-- - Jin: 陣・柵・櫓・蔵・祭壇の建物と、門の壁の化粧・門の構え（#423。部品の並びは src/shared/Iga4Jin.luau、組み立ては
--   src/shared/Iga2ShinShiroKumitate.luau。伊賀3 の城の見た目と同じ作りで、見た目だけ。当たり・接触・空間クエリなし）。
--   拠点・門の位置は配置の構成から、地面の高さは地形の高さの関数（Iga4Chikei.takasaOf(DAN)）から読むので、構成か地形の
--   版が変わったら、地形の道具（iga4_keshiki.luau）の後にこの道具を流し直す。通常拠点の布と紋の板は、伊賀3 と同じ印
--   （タグ KyotenIro と Attribute の Kyoten）と空の紋の面を持ち、出撃している間、KyotenService が所属の軍の色と紋に替える。
--   雑賀の本陣・門・鉄砲櫓の布は雑賀の橙に黒の二つ引きで替えない（紋はクラン Saika。Kamon.luau に画像の行ができたら置き直す）。
--   本山の鉄砲櫓の屋根の下には、見えない板 YaneShita を置く（#407 の印）
-- 置かない物（今までどおりコードが作る）
-- - 拠点・つながり・出撃地点の目印（HaichiService が配置の構成 shikenMejirushi から作る）と、門の壁と扉（MonService）、
--   祭壇の灯（HeikiService）。位置がまだ仮の値なので、構成に持ったままにする
-- - 山・平野の地形と林・竹束・沢の水面・見えない壁（#400）。地形と林の道具 tools/place/iga4_keshiki.luau が、Terrain と
--   区画の下の Keshiki に置く（この道具は、置き直しのとき Keshiki を新しい区画へ引き継ぐ）。区画の外の遠景 Enkei（#401。
--   src/shared/Iga4Enkei.luau）も地形の道具が置き、この道具は置き直しのとき同じく引き継ぐ（前の区画と一緒に控えへ移さない）。地形は、この区画の拠点・門の
--   座標（下の ZU。docs/map/iga-4.md）に合わせて作ってある。景色（ライティング・空・霧）は #401
--
-- プレースに区画があると、サーバーは灰箱の区画を作らない（プレースの物を使う）。外せば（MODE remove）、サーバーが作る形へ
-- 戻る。ほかの区画とロビーの物には触れない（Workspace.Stages.Iga4 と ServerStorage.Iga4KukakuHokan だけを変える）
--
-- 使い方
-- - 編集中のプレース（Edit）で流す: Studio の execute_luau（Edit）かコマンドバーに、下の MODE を書き換えた中身をそのまま流す。
--   返り値（ASCII の数行）に、確かめた値・置いた物・控えの名前が出る
-- - MODE "check": 何も変えない。プレース ID、編集中か（テストプレイ中は TAMESHI のときだけ）、Workspace.Stages、配置の構成、
--   拠点・門の座標が地図（docs/map/iga-4.md の写し ZU）と合うか、区画の内に収まるか、ほかの区画・ロビーから離れているか、
--   前に置いた物の印、建物の部品の数（上限・明かり・炎）、地形の塗った印の版が建物の読んだ高さの版と同じかを確かめ、
--   区画を親なしで組んで部品の数（合計・拠点ごと・門ごと）と版を返す
-- - DAN: 歩く面の段の高さへ掛ける倍率（地形の道具の DAN と同じ値にする。nil は Iga4Chikei.DAN_BAIRITSU = 1）。地形の
--   塗った印の版（Iga4Chikei.versionOf(DAN)）と違えば置かずに止める（建物が浮くか埋まる）。地形がまだ無い（印が無い）ときは
--   WARN を出して置く（地形の道具は、区画が置いてあることを先に確かめるため）
-- - MODE "place": 確かめが通ったときだけ置く。前に置いた区画は ServerStorage.Iga4KukakuHokan.<時刻> へ移す（消さない）。
--   途中で失敗したら元へ戻す
-- - MODE "remove": 区画を ServerStorage.Iga4KukakuHokan.<時刻> へ移すだけにする（消さない）
-- - 保存せずに試すとき: TAMESHI を true にし、テストプレイのサーバーで、出撃の前（ロビーにいる間）に流す（止めれば戻る）。
--   テストプレイのサーバーには、サーバーが作った灰箱の区画（印は KariKukaku）と、HaichiService が中に作った目印がある。
--   TAMESHI の place は、その灰箱を控えへ移してこの道具の区画に置き換え、目印（範囲のほか）を新しい区画へ引き継ぐ。
--   引き継いだ後に、窓口の PlaceShikenMejirushi Iga4 で作り直してもよい。TAMESHI の remove は、控えの灰箱を戻す
-- - 編集中のプレースで TAMESHI なしに place すると、Team Create のプレースではそのままクラウドの保存に乗る（置いてよいと
--   決まってから流す）。印の無い Iga4（手で作った区画）は上書きしない
-- - src/shared の Haichi・Config・Mejirushi・Iga4Jin・Iga4Chikei・Iga2ShinShiroKumitate と、それらが読むモジュールが Rojo で
--   同期された後に流す（Shared の写しから読む）
-- - 返す文字と Attribute の値は ASCII だけ（execute_luau の返り値に日本語を入れると時間切れになることがある）

-- 流す人が変える値
local MODE: "place" | "check" | "remove" = "check"
-- テストプレイのサーバーで保存せずに試すときだけ true にする（編集中に true のままだと止まる）
local TAMESHI = false
-- 歩く面の段の高さへ掛ける倍率（地形の道具 iga4_keshiki.luau の DAN と同じ値。nil は既定の 1）
local DAN: number? = nil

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

local Iga4Kukaku = {}

Iga4Kukaku.PLACE_ID = 115094692564083
Iga4Kukaku.VERSION = "2026-12-08.2"
Iga4Kukaku.STAGE = "Iga4"
Iga4Kukaku.MARK = "Iga4Kukaku"
Iga4Kukaku.HOKAN = "Iga4KukakuHokan"
-- サーバーが作った灰箱の区画の印（src/server/Services/KukakuService.luau の KARI_ATTRIBUTE。検査が同じ名前か確かめる）
Iga4Kukaku.KARI_MARK = "KariKukaku"
-- ほかの区画（範囲の目印）・ロビーとの間の下限（スタッド。ADR 0006「区画どうしとロビーは StreamingTargetRadius 以上離す」。
-- 既定の 1024）
Iga4Kukaku.HANARE_MIN = 1024
-- この区画の地形の塗った印（Terrain の Attribute。地形と林の道具 iga4_keshiki.luau が書く）。ほかの区画・ロビーとの離れを
-- 測るときに数えない
Iga4Kukaku.CHIKEI_MARK = "Iga4KeshikiChikei"
-- 置き直しのとき、前の区画から新しい区画へ引き継ぐ子（地形と林の道具が置いた林・竹束・沢の水面・見えない壁と、遠景）
Iga4Kukaku.HIKITSUGU = { "Keshiki", "Enkei" }

-- 地図（docs/map/iga-4.md の「縮尺と区画」「拠点（20）」「門（7）」の表）の写し。区画の中心はワールド、拠点・門は区画の
-- 中心からのスタッド（x は東、z は南が +）。配置の構成（Haichi.luau の Iga4 の shikenMejirushi）と違えば、置かずに止める。
-- 検査が、この写しが地図の表と同じか確かめる。動かしたら、地図・構成・この写しを一緒に直す
Iga4Kukaku.ZU = {
	chushin = { x = 0, z = -11500 },
	sizeX = 1000,
	sizeZ = 1200,
	kyoten = {
		-- 連合の側
		RengoJin = { x = -110, z = 500, sizeX = 100, sizeZ = 100 },
		Saidan = { x = 130, z = 520, sizeX = 80, sizeZ = 80 },
		-- 平野
		SekiJin = { x = 0, z = 330, sizeX = 90, sizeZ = 90 },
		MonomiNishi = { x = -180, z = 190, sizeX = 90, sizeZ = 90 },
		NakaHayashi = { x = 0, z = 80, sizeX = 90, sizeZ = 90 },
		HigashiSawa = { x = 180, z = 190, sizeX = 90, sizeZ = 90 },
		SakuNishi = { x = -180, z = -100, sizeX = 90, sizeZ = 90 },
		SakuNaka = { x = 0, z = -100, sizeX = 90, sizeZ = 90 },
		SakuHigashi = { x = 180, z = -100, sizeX = 90, sizeZ = 90 },
		-- 西の尾根
		OneGuchi = { x = -400, z = 260, sizeX = 90, sizeZ = 90 },
		OneTeppo = { x = -400, z = 130, sizeX = 80, sizeZ = 80 },
		KuraNishi = { x = -400, z = 10, sizeX = 80, sizeZ = 80 },
		OneToride = { x = -400, z = -130, sizeX = 90, sizeZ = 90 },
		-- 東の山
		HigashiFumoto = { x = 400, z = 150, sizeX = 90, sizeZ = 90 },
		KuraHigashi = { x = 400, z = 20, sizeX = 80, sizeZ = 80 },
		KohakuJin = { x = 400, z = -140, sizeX = 90, sizeZ = 90 },
		-- 北の本山
		Norito = { x = -200, z = -330, sizeX = 80, sizeZ = 80 },
		Yagura = { x = 0, z = -300, sizeX = 90, sizeZ = 90 },
		Emakigura = { x = 220, z = -500, sizeX = 80, sizeZ = 80 },
		SaikaHonjin = { x = 0, z = -500, sizeX = 100, sizeZ = 100 },
	} :: { [string]: { x: number, z: number, sizeX: number, sizeZ: number } },
	mon = {
		-- 柵の線（z -40）: 両翼の山の門 2 つと、平野の柵 3 つ
		OneMon = { x = -400, z = -40, haba = 40 },
		SakuMonNishi = { x = -180, z = -40, haba = 40 },
		SakuMonNaka = { x = 0, z = -40, haba = 40 },
		SakuMonHigashi = { x = 180, z = -40, haba = 40 },
		HigashiMon = { x = 400, z = -40, haba = 40 },
		-- 山の木戸 2 つ
		HonzanKido = { x = 0, z = -220, haba = 40 },
		HonjinKido = { x = 0, z = -410, haba = 40 },
	} :: { [string]: { x: number, z: number, haba: number } },
}

-- 灰箱の区画と同じ値（src/server/Services/KukakuService.luau の KARI_…。検査が同じ値か確かめる）
Iga4Kukaku.YUKA_ATSUMI = 4
Iga4Kukaku.YUKA_COLOR = { 107, 140, 71 }
Iga4Kukaku.BOUNDS_TAKASA = 100
Iga4Kukaku.BOUNDS_COLOR = { 120, 180, 255 }

-- 流す環境。haichi は Shared.Haichi の Iga4 の構成、mon は Config.Mon、mejirushi は Shared.Mejirushi（名前とタグ）。
-- isServer はサーバーか（テストプレイのクライアントでは流さない）。jin は Shared.Iga4Jin（建物の部品の並び）、kumitate は
-- Shared.Iga2ShinShiroKumitate、chikei は Shared.Iga4Chikei（地面の高さ）、chikeiShirushi は Terrain の塗った印
-- （Attribute の CHIKEI_MARK の値。地形が無ければ nil）
export type Env = {
	placeId: number,
	isRunning: boolean,
	isServer: boolean,
	workspace: any,
	serverStorage: any,
	haichi: any,
	jin: any,
	kumitate: any,
	chikei: any,
	chikeiShirushi: string?,
	mon: { Takasa: number, Atsusa: number, KabeColor: { number } }?,
	mejirushi: { STAGES: string, FOLDER: string, BOUNDS: string, TAG: string, LOBBY: string }?,
	addTag: (instance: any, tag: string) -> (),
	now: () -> string,
	hook: ((name: string) -> ())?,
	-- 地形の塗った印ごとの範囲（ワールドの x・z。Shared.Chikei.haniListOf で Terrain の Attribute から読む）と、範囲の
	-- 分からない印の名前。省くと地形は見ない
	chikeiHani: { { name: string, x0: number, x1: number, z0: number, z1: number } }?,
	chikeiFumei: { string }?,
}

local function rgb(color: { number }): any
	return Color3.fromRGB(color[1], color[2], color[3])
end

-- 組み立て（Iga2ShinShiroKumitate.kumu）へ渡す、Roblox の型と Instance
Iga4Kukaku.API = {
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

-- 建物の部品の数の内訳 t（ID → 数）を、ID の順に「A=1 B=2」の形で並べる
local function narabeOf(t: { [string]: number }): (string, number)
	local ids: { string } = {}
	local wa = 0
	for id, kazu in t do
		table.insert(ids, id)
		wa += kazu
	end
	table.sort(ids)
	local parts: { string } = {}
	for _, id in ids do
		table.insert(parts, `{id}={t[id]}`)
	end
	return table.concat(parts, " "), wa
end

-- 段の倍率 dan（nil は既定）の、地面の高さの関数（区画の中心からの x・z → 床の上の面からの高さ）
function Iga4Kukaku.takasaOf(env: Env, dan: number?): (x: number, z: number) -> number
	local takasa = env.chikei.takasaOf(dan or env.chikei.DAN_BAIRITSU)
	return function(x: number, z: number): number
		return (takasa(x, z))
	end
end

-- 配置の構成 haichi の区画・拠点・門が、地図の写し ZU と合うか。違う所を文で返す（合えば空）
function Iga4Kukaku.awaseOf(haichi: any): { string }
	local zu = Iga4Kukaku.ZU
	local mejirushi = haichi and haichi.shikenMejirushi
	if not mejirushi then
		return { "haichi has no shikenMejirushi" }
	end
	local chigai: { string } = {}
	local chushin = mejirushi.kariKukaku
	if not chushin or chushin.x ~= zu.chushin.x or chushin.z ~= zu.chushin.z then
		table.insert(chigai, `kukaku center is not ({zu.chushin.x}, {zu.chushin.z})`)
	end
	if mejirushi.kukakuSizeX ~= zu.sizeX or mejirushi.kukakuSizeZ ~= zu.sizeZ then
		table.insert(chigai, `kukaku size is not {zu.sizeX} x {zu.sizeZ}`)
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
			table.insert(chigai, `kyoten {id} is not in the map`)
		elseif not b then
			table.insert(chigai, `kyoten {id} is not in haichi`)
		elseif a.x ~= b.x or a.z ~= b.z or a.sizeX ~= b.sizeX or a.sizeZ ~= b.sizeZ then
			table.insert(
				chigai,
				`kyoten {id} is ({b.x}, {b.z}) {b.sizeX} x {b.sizeZ} (map: ({a.x}, {a.z}) {a.sizeX} x {a.sizeZ})`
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
			table.insert(chigai, `mon {id} is not in the map`)
		elseif not b then
			table.insert(chigai, `mon {id} is not in haichi`)
		elseif a.x ~= b.x or a.z ~= b.z or a.haba ~= b.haba then
			table.insert(chigai, `mon {id} is ({b.x}, {b.z}) haba {b.haba} (map: ({a.x}, {a.z}) haba {a.haba})`)
		end
	end
	return chigai
end

-- 地図の写し ZU の拠点（範囲ごと）・門（口の幅ごと）のうち、区画（外周の壁の内側。壁の厚み atsusa）からはみ出す物の
-- 名前（ID の順）。無ければ空
function Iga4Kukaku.hamidashiOf(atsusa: number): { string }
	local zu = Iga4Kukaku.ZU
	local hanX, hanZ = zu.sizeX / 2 - atsusa, zu.sizeZ / 2 - atsusa
	local function naka(x: number, z: number, sx: number, sz: number): boolean
		return math.abs(x) + sx / 2 <= hanX and math.abs(z) + sz / 2 <= hanZ
	end
	local soto: { string } = {}
	for id, item in zu.kyoten do
		if not naka(item.x, item.z, item.sizeX, item.sizeZ) then
			table.insert(soto, `kyoten {id}`)
		end
	end
	for id, item in zu.mon do
		if not naka(item.x, item.z, item.haba, 0) then
			table.insert(soto, `mon {id}`)
		end
	end
	table.sort(soto)
	return soto
end

-- ほかの区画（Workspace.Stages の下の、範囲の目印 Mejirushi.Bounds を持つフォルダ）とロビー（Workspace.Lobby の部品を
-- 包む箱）と、ほかの区画の地形（Terrain の塗った印ごとの範囲 env.chikeiHani。この区画の印 CHIKEI_MARK は数えない）の
-- うち、置く区画（中心 chushin、大きさ sizeX × sizeZ）にいちばん近いものの名前と、縁どうしの間（東西か南北の離れている
-- 方。重なっていれば負）。比べる物が無ければ nil
function Iga4Kukaku.tonariOf(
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
		if child.Name ~= Iga4Kukaku.STAGE and bounds and bounds:IsA("BasePart") then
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
		if item.name ~= Iga4Kukaku.CHIKEI_MARK then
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

-- 区画のフォルダを親なしで組む。部品の数（床・壁・範囲と、建物の部品・まとまり・明かり・炎・所属で替える印・紋の面）も返す。
-- dan は段の倍率（nil は既定）
function Iga4Kukaku.build(
	env: Env,
	stamp: string,
	dan: number?
): (any, {
	yuka: number,
	kabe: number,
	bounds: number,
	jin: number,
	matomari: number,
	akari: number,
	honoo: number,
	iro: number,
	mon: number,
	tooku: number,
})
	local mejirushi = env.haichi.shikenMejirushi
	local chushin = mejirushi.kariKukaku
	local sizeX, sizeZ = mejirushi.kukakuSizeX, mejirushi.kukakuSizeZ
	local kukaku = Instance.new("Folder")
	kukaku.Name = Iga4Kukaku.STAGE
	kukaku:SetAttribute(Iga4Kukaku.MARK, Iga4Kukaku.VERSION)
	kukaku:SetAttribute("Kai", stamp)

	local atsumi = Iga4Kukaku.YUKA_ATSUMI
	local yuka = Instance.new("Part")
	yuka.Name = "Floor"
	yuka.Anchored = true
	yuka.Size = Vector3.new(sizeX, atsumi, sizeZ)
	yuka.CFrame = CFrame.new(chushin.x, -atsumi / 2, chushin.z)
	yuka.Material = Enum.Material.Grass
	yuka.Color = rgb(Iga4Kukaku.YUKA_COLOR)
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
	bounds.Size = Vector3.new(sizeX, Iga4Kukaku.BOUNDS_TAKASA, sizeZ)
	bounds.CFrame = CFrame.new(chushin.x, Iga4Kukaku.BOUNDS_TAKASA / 4, chushin.z)
	bounds.Material = Enum.Material.SmoothPlastic
	bounds.Color = rgb(Iga4Kukaku.BOUNDS_COLOR)
	-- テストプレイの中（TAMESHI）では、サーバーの目印と同じく見えなくする（起動時に透明にする処理は、もう済んでいる）
	bounds.Transparency = if env.isRunning then 1 else 0.9
	env.addTag(bounds, names.TAG)
	bounds.Parent = folder
	folder.Parent = kukaku

	-- 陣・柵・櫓・蔵・祭壇の建物と門の見た目（#423。伊賀3 の城の見た目と同じ組み立て）。道具は床の上の面が高さ 0 で、
	-- 部品の高さは地形の高さの関数から読んである
	local Jin = env.jin
	local list = Jin.buhinOf(Jin.koseiOf(env.haichi), Iga4Kukaku.takasaOf(env, dan))
	local jin, naiyo = env.kumitate.kumu(Iga4Kukaku.API, Jin, list, chushin.x, 0, chushin.z)
	jin:SetAttribute("Chikei", env.chikei.versionOf(dan))
	jin.Parent = kukaku
	return kukaku,
		{
			yuka = 1,
			kabe = #sotoKabe,
			bounds = 1,
			jin = naiyo.buhin,
			matomari = naiyo.matomari,
			akari = naiyo.akari,
			honoo = naiyo.honoo,
			iro = naiyo.iro,
			mon = naiyo.mon,
			tooku = naiyo.tooku,
		}
end

local function hokanOf(env: Env): (any, boolean)
	local folder = env.serverStorage:FindFirstChild(Iga4Kukaku.HOKAN)
	if folder then
		return folder, false
	end
	local created = Instance.new("Folder")
	created.Name = Iga4Kukaku.HOKAN
	created.Parent = env.serverStorage
	return created, true
end

-- 区画 kara の目印のフォルダの中身（範囲の目印のほか。HaichiService が構成から作った拠点・つながり・出撃地点など）を、
-- 区画 made の目印のフォルダへ移す。移した数を返す
local function hikitsugu(env: Env, kara: any, made: any): number
	local names = env.mejirushi :: { STAGES: string, FOLDER: string, BOUNDS: string, TAG: string, LOBBY: string }
	local moto = kara:FindFirstChild(names.FOLDER)
	local saki = made:FindFirstChild(names.FOLDER)
	if not moto or not saki then
		return 0
	end
	local kazu = 0
	for _, child in moto:GetChildren() do
		if child.Name ~= names.BOUNDS then
			child.Parent = saki
			kazu += 1
		end
	end
	return kazu
end

-- 控えの中の、サーバーが作った灰箱の区画（いちばん新しい控え）。無ければ nil
local function hikaeNoKari(env: Env): any
	local hokan = env.serverStorage:FindFirstChild(Iga4Kukaku.HOKAN)
	local mitsuketa: any = nil
	local namae = ""
	for _, kai in if hokan then hokan:GetChildren() else {} do
		local kukaku = kai:FindFirstChild(Iga4Kukaku.STAGE)
		if kukaku and kukaku:GetAttribute(Iga4Kukaku.KARI_MARK) ~= nil and kai.Name >= namae then
			mitsuketa, namae = kukaku, kai.Name
		end
	end
	return mitsuketa
end

function Iga4Kukaku.run(env: Env, mode: string, tameshi: boolean, dan: number?): string
	local lines = {
		`[Iga4Kukaku] version {Iga4Kukaku.VERSION} MODE {mode}{if tameshi then " TAMESHI" else ""}{if dan
			then ` DAN {dan}`
			else ""}`,
	}
	local function stop(message: string): string
		table.insert(lines, `STOP: {message}`)
		return table.concat(lines, "\n")
	end
	if mode ~= "place" and mode ~= "check" and mode ~= "remove" then
		return stop(`MODE is {mode} (place / check / remove)`)
	end
	if env.placeId ~= Iga4Kukaku.PLACE_ID and not tameshi then
		return stop(`place id is {env.placeId} (expected {Iga4Kukaku.PLACE_ID})`)
	end
	if env.isRunning and not tameshi then
		return stop("playtest is running. run in Edit, or set TAMESHI = true to try without saving")
	end
	if not env.isRunning and tameshi then
		return stop("TAMESHI is true but this is Edit. set TAMESHI = false (placing in Edit is saved)")
	end
	if tameshi and not env.isServer then
		return stop("TAMESHI must run on the playtest server, not on a client")
	end
	local names, mon = env.mejirushi, env.mon
	if not names or not mon then
		return stop("Shared.Mejirushi or Shared.Config is not readable (run in a place synced by Rojo)")
	end
	local stages = env.workspace:FindFirstChild(names.STAGES)
	if not stages then
		return stop(`Workspace.{names.STAGES} not found`)
	end
	local old = stages:FindFirstChild(Iga4Kukaku.STAGE)
	-- テストプレイのサーバーが作った灰箱の区画か（TAMESHI のときだけ置き換えてよい）
	local kari = old ~= nil and old:GetAttribute(Iga4Kukaku.KARI_MARK) ~= nil
	if old and old:GetAttribute(Iga4Kukaku.MARK) == nil and not (tameshi and kari) then
		return stop(`{Iga4Kukaku.STAGE} has no mark of this tool (a hand-made kukaku is not overwritten)`)
	end
	local stamp = env.now()

	if mode == "remove" then
		if not old or kari then
			table.insert(lines, `{Iga4Kukaku.STAGE} of this tool is not placed (nothing changed)`)
			return table.concat(lines, "\n")
		end
		-- TAMESHI では、控えの灰箱を戻す（テストプレイのサーバーは、起動の後に灰箱を作り直さない）
		local modosu = if tameshi then hikaeNoKari(env) else nil
		local backup = Instance.new("Folder")
		backup.Name = stamp
		backup.Parent = (hokanOf(env))
		old.Parent = backup
		table.insert(lines, `moved {Iga4Kukaku.STAGE} to ServerStorage.{Iga4Kukaku.HOKAN}.{stamp}`)
		if modosu then
			modosu.Parent = stages
			local kazu = hikitsugu(env, old, modosu)
			table.insert(lines, `restored the server-made kukaku (mejirushi carried over: {kazu})`)
		elseif tameshi then
			table.insert(lines, "WARN: no server-made kukaku in the backup. stop the playtest to get it back")
		else
			table.insert(lines, "the server makes its own kukaku again from the next playtest")
		end
		return table.concat(lines, "\n")
	end

	-- 何も変えずに確かめる
	local mejirushi = env.haichi and env.haichi.shikenMejirushi
	if not mejirushi or not mejirushi.kariKukaku then
		return stop("Haichi Iga4 (shikenMejirushi and kariKukaku) is not readable")
	end
	-- 拠点・門の座標が地図（docs/map/iga-4.md）と合うか
	local chigai = Iga4Kukaku.awaseOf(env.haichi)
	if #chigai > 0 then
		return stop(`coordinates differ from docs/map/iga-4.md: {table.concat(chigai, "; ")}`)
	end
	-- 拠点・門が区画の内か
	local hamidashi = Iga4Kukaku.hamidashiOf(mon.Atsusa)
	if #hamidashi > 0 then
		return stop(`outside the kukaku: {table.concat(hamidashi, ", ")}`)
	end
	-- ほかの区画・ロビー・ほかの区画の地形から離れているか（重ねない）
	if env.chikeiFumei and #env.chikeiFumei > 0 then
		return stop(`terrain marks with unknown range: {table.concat(env.chikeiFumei, ", ")}`)
	end
	local chikai, aida = Iga4Kukaku.tonariOf(env, mejirushi.kariKukaku, mejirushi.kukakuSizeX, mejirushi.kukakuSizeZ)
	if chikai and aida < Iga4Kukaku.HANARE_MIN then
		return stop(`{chikai} is {aida} away (need {Iga4Kukaku.HANARE_MIN} or more)`)
	end
	local kyotenKazu = 0
	for _ in mejirushi.kyoten do
		kyotenKazu += 1
	end
	-- 建物（#423）: 部品の並びと組み立てが読めるか、数の上限、地形の塗った印の版
	local Jin, chikei = env.jin, env.chikei
	if not Jin or not env.kumitate or not chikei then
		return stop(
			"Shared.Iga4Jin / Iga2ShinShiroKumitate / Iga4Chikei is not readable (sync src/shared by Rojo first)"
		)
	end
	local kosei = Jin.koseiOf(env.haichi)
	if not kosei then
		return stop("Haichi Iga4 mon is not readable")
	end
	local takasa = Iga4Kukaku.takasaOf(env, dan)
	local jinList = Jin.buhinOf(kosei, takasa)
	local jinKazu = Jin.kazuOf(jinList)
	if jinKazu.buhin > Jin.BUHIN_MAX then
		return stop(`jin parts {jinKazu.buhin} (max {Jin.BUHIN_MAX})`)
	end
	if jinKazu.akari > Jin.AKARI_MAX or jinKazu.honoo > Jin.HONOO_MAX then
		return stop(`jin lights {jinKazu.akari} (max {Jin.AKARI_MAX}), fires {jinKazu.honoo} (max {Jin.HONOO_MAX})`)
	end
	local chikeiHan = chikei.versionOf(dan)
	local shirushi = env.chikeiShirushi
	if shirushi ~= nil and shirushi ~= chikeiHan then
		return stop(
			`terrain mark {Iga4Kukaku.CHIKEI_MARK} is {shirushi} but jin reads heights of {chikeiHan} (run iga4_keshiki place first, or set the same DAN)`
		)
	end

	-- 親なしで組む
	local kukaku, naiyo = Iga4Kukaku.build(env, stamp, dan)
	table.insert(
		lines,
		`floor {naiyo.yuka}, outer walls {naiyo.kabe}, bounds {naiyo.bounds}, kukaku {mejirushi.kukakuSizeX} x {mejirushi.kukakuSizeZ} center ({mejirushi.kariKukaku.x}, {mejirushi.kariKukaku.z}), kyoten {kyotenKazu} mon {#mejirushi.mon} match docs/map/iga-4.md and are inside, nearest {if chikai
			then `{chikai} {aida}`
			else "none"} (need {Iga4Kukaku.HANARE_MIN})`
	)
	local uchiwake = Jin.uchiwakeOf(kosei, takasa)
	local kyotenNarabi, kyotenWa = narabeOf(uchiwake.kyoten)
	local monNarabi, monWa = narabeOf(uchiwake.mon)
	local kabeNarabi, kabeWa = narabeOf(uchiwake.kabe)
	table.insert(
		lines,
		`jin {naiyo.jin} parts (version {Jin.VERSION}, max {Jin.BUHIN_MAX}; models {naiyo.matomari}, persistent {naiyo.tooku}, lights {naiyo.akari}, fires {naiyo.honoo}, kyoten-colored {naiyo.iro}, kamon faces {naiyo.mon}), heights of terrain {chikeiHan}{if shirushi
			then " (terrain mark matches)"
			else ""}`
	)
	table.insert(lines, `jin kyoten {kyotenWa}: {kyotenNarabi}`)
	table.insert(lines, `jin mon {monWa}: {monNarabi}`)
	table.insert(lines, `jin kabe {kabeWa}: {kabeNarabi}`)
	for _, yane in Jin.yaneShitaOf(kosei, takasa) do
		table.insert(
			lines,
			`jin yane-shita {yane.kyoten}: center ({yane.x}, {yane.z}) size {yane.sizeX} x {yane.sizeZ} y {yane.shita}..{yane.ue}`
		)
	end
	if shirushi == nil then
		table.insert(
			lines,
			`WARN: no terrain mark {Iga4Kukaku.CHIKEI_MARK}. jin stands at the heights of terrain {chikeiHan} (run iga4_keshiki place, then check in the playtest)`
		)
	end
	if old then
		table.insert(
			lines,
			if kari
				then "current: server-made kukaku (KariKukaku)"
				else `current: version {tostring(old:GetAttribute(Iga4Kukaku.MARK))}`
		)
	end
	if mode == "check" then
		kukaku:Destroy()
		table.insert(lines, "checked only (nothing changed)")
		return table.concat(lines, "\n")
	end

	-- 置き換える。途中で失敗したら元へ戻す
	local hokan: any = nil
	local hokanCreated = false
	local backup: any = nil
	local hikitsuida: { any } = {}
	local ok, err = pcall(function()
		-- 前の区画の Keshiki・Enkei（地形と林の道具が置いた物）は、新しい区画へ移す
		if old then
			for _, name in Iga4Kukaku.HIKITSUGU do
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
		return stop(`failed while replacing, restored: {tostring(err)}`)
	end
	table.insert(lines, `placed Workspace.{names.STAGES}.{Iga4Kukaku.STAGE}`)
	for _, child in hikitsuida do
		table.insert(lines, `{child.Name} of the previous kukaku carried over to the new one`)
	end
	if old then
		table.insert(lines, `previous kukaku moved to ServerStorage.{Iga4Kukaku.HOKAN}.{stamp}`)
		if tameshi then
			-- サーバーが前の区画の中に作った目印（拠点・つながり・出撃地点）を引き継ぐ
			local kazu = hikitsugu(env, old, kukaku)
			table.insert(
				lines,
				`mejirushi carried over: {kazu} (or rebuild with DebugCommand PlaceShikenMejirushi {Iga4Kukaku.STAGE})`
			)
		end
	end
	return table.concat(lines, "\n")
end

function Iga4Kukaku.studioEnv(): Env
	local RunService = game:GetService("RunService")
	local CollectionService = game:GetService("CollectionService")
	-- Shared は写しを読む（親なしの写し。プレースには入れない）。編集中のプレースの require は、前に読んだモジュールの古い中身を
	-- 覚えていることがある（2026-11-21 の伊賀2 の道具）。写しは新しい Instance なので、今の Source で読み直される。
	-- モジュールどうしの require("./…")は写しの中で解決する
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
	return {
		placeId = game.PlaceId,
		isRunning = RunService:IsRunning(),
		isServer = RunService:IsServer(),
		workspace = workspace,
		serverStorage = game:GetService("ServerStorage"),
		haichi = if haichi then haichi.get(Iga4Kukaku.STAGE) else nil,
		jin = yomu("Iga4Jin"),
		kumitate = yomu("Iga2ShinShiroKumitate"),
		chikei = yomu("Iga4Chikei"),
		chikeiShirushi = workspace.Terrain:GetAttribute(Iga4Kukaku.CHIKEI_MARK),
		mon = if config then config.Mon else nil,
		mejirushi = mejirushi,
		chikeiHani = chikeiHani,
		chikeiFumei = chikeiFumei,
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
	return Iga4Kukaku
end

return Iga4Kukaku.run(Iga4Kukaku.studioEnv(), MODE, TAMESHI, DAN)
