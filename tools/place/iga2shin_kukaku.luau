--!strict
-- 伊賀2 の新しい配置（Iga2Shin）の区画を、プレースの Workspace.Stages.Iga2Shin に置く道具（#154。本人 2026-11-21
-- 「プレースに置こうぜ」）。ゲームには入らない（Rojo の同期の外）。中身をそのまま流して使う。Lune の検査
-- （iga2shin_kukaku.spec.luau）からも読む。
--
-- 置く物（伊賀1 の区画と同じ持ち方。区画のフォルダの下に並べる）
-- - Floor: 平らな床（サーバーが作っていた灰箱の床と同じ大きさ・位置・色。KukakuService.tsukuruKariKukaku）
-- - SotoKabeKita・Minami・Higashi・Nishi: 外周の壁（門の壁と同じ高さ・厚み・色）
-- - Mejirushi.Bounds: 区画の範囲の目印（タグ Mejirushi）
-- - Shiro: 城の見た目（部品の並びは src/shared/Iga2ShinShiro.luau、組み立ては src/shared/Iga2ShinShiroKumitate.luau。
--   サーバーが灰箱に重ねるものと同じ。見た目だけで、当たり・接触・空間クエリなし。炎・煙・明かりつき）
-- 置かない物（今までどおりコードが出撃のたびに作る）
-- - 拠点・つながり・出撃地点の目印（HaichiService が配置の構成 shikenMejirushi から作る）と、門の壁と扉（MonService）。
--   位置がまだ仮の値なので、構成に持ったままにする。固まったら目印もプレースへ移す
--
-- プレースに区画があると、サーバーは灰箱の区画（床・外周の壁・範囲）も城の見た目も作らない（プレースの物を使う）。
-- 外せば（MODE remove）、サーバーが作る形へ戻る
--
-- 使い方
-- - 編集中のプレースで流す: Studio の execute_luau（Edit）かコマンドバー。Team Create のプレースでは、そのままクラウドの保存に乗る
-- - テストプレイ中は流せない（サーバーが作った灰箱の区画がある。城の見た目だけを見比べるなら窓口 SetShiro … Iga2Shin）
--
-- 失敗しても前の状態を失わない進め方
-- 1. 何も変えずに確かめる: プレース ID、編集中か、Workspace.Stages、配置の構成と部品の並び、前に置いた物の印
-- 2. 新しい区画を親なしで組む
-- 3. 前に置いた区画を ServerStorage.Iga2ShinKukakuHokan へ移し（消さない）、新しい区画を置く。途中で失敗したら元へ戻す
-- - MODE を "check" にすると 1 と 2 だけをして何も変えない
-- - MODE を "remove" にすると、区画を ServerStorage.Iga2ShinKukakuHokan へ移すだけにする（消さない）
-- - 印の無い Iga2Shin（手で作った区画）は上書きしない

-- 流す人が変える値
local MODE: "place" | "check" | "remove" = "place"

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

local Iga2ShinKukaku = {}

Iga2ShinKukaku.PLACE_ID = 115094692564083
Iga2ShinKukaku.VERSION = "2026-11-21.2"
Iga2ShinKukaku.STAGE = "Iga2Shin"
Iga2ShinKukaku.MARK = "Iga2ShinKukaku"
Iga2ShinKukaku.HOKAN = "Iga2ShinKukakuHokan"
-- 置き直すとき、前の区画から新しい区画へ引き継ぐ子（地形と林の道具 iga2shin_keshiki.luau が置いた林。この道具は組まない）
Iga2ShinKukaku.HIKITSUGU = { "Keshiki" }
-- 区画の中を地形にした印（Terrain の Attribute。iga2shin_keshiki.luau の NAKA）。印があれば、置き直した区画の床と城の地面の板を
-- 見えなくする（地形が地面を見せる。見えたままだと、地形の面と板が重なってちらつく）
Iga2ShinKukaku.NAKA_MARK = "Iga2ShinKeshikiNaka"

-- 灰箱の区画と同じ値（src/server/Services/KukakuService.luau の KARI_…。検査が同じ値か確かめる）
Iga2ShinKukaku.YUKA_ATSUMI = 4
Iga2ShinKukaku.YUKA_COLOR = { 107, 140, 71 }
Iga2ShinKukaku.BOUNDS_TAKASA = 100
Iga2ShinKukaku.BOUNDS_COLOR = { 120, 180, 255 }

-- 流す環境。shiro は Shared.Iga2ShinShiro、kumitate は Shared.Iga2ShinShiroKumitate、haichi は Shared.Haichi の Iga2Shin の
-- 構成、mon は Config.Mon、mejirushi は Shared.Mejirushi（名前とタグ）
export type Env = {
	placeId: number,
	isRunning: boolean,
	workspace: any,
	serverStorage: any,
	shiro: any,
	kumitate: any,
	haichi: any,
	mon: { Takasa: number, Atsusa: number, KabeColor: { number } }?,
	mejirushi: { STAGES: string, FOLDER: string, BOUNDS: string, TAG: string }?,
	addTag: (instance: any, tag: string) -> (),
	now: () -> string,
	hook: ((name: string) -> ())?,
	-- 区画の中を地形にしてある時（Terrain の Attribute NAKA_MARK）に、置いた区画の床と城の地面の板をもう一度見えなくする
	-- （Shared.ShiroChikei.kakusu）。見えなくした部品の数を返す。省くと何もしない
	kakusu: ((kukaku: any) -> number)?,
}

local function rgb(color: { number }): any
	return Color3.fromRGB(color[1], color[2], color[3])
end

-- 組み立て（Iga2ShinShiroKumitate.kumu）へ渡す、Roblox の型と Instance（Folder の名前・印・版は、部品の表 env.shiro を渡す）
Iga2ShinKukaku.API = {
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

-- 区画のフォルダを親なしで組む。部品の数（床・壁・範囲と、城の見た目・明かり・炎・煙）も返す
function Iga2ShinKukaku.build(
	env: Env,
	stamp: string
): (any, {
	yuka: number,
	kabe: number,
	shiro: number,
	akari: number,
	honoo: number,
	kemuri: number,
})
	local Shiro = env.shiro
	local mejirushi = env.haichi.shikenMejirushi
	local chushin = mejirushi.kariKukaku
	local sizeX, sizeZ = mejirushi.kukakuSizeX, mejirushi.kukakuSizeZ
	local kukaku = Instance.new("Folder")
	kukaku.Name = Iga2ShinKukaku.STAGE
	kukaku:SetAttribute(Iga2ShinKukaku.MARK, Iga2ShinKukaku.VERSION)
	kukaku:SetAttribute("Kai", stamp)

	local atsumi = Iga2ShinKukaku.YUKA_ATSUMI
	local yuka = Instance.new("Part")
	yuka.Name = "Floor"
	yuka.Anchored = true
	yuka.Size = Vector3.new(sizeX, atsumi, sizeZ)
	yuka.CFrame = CFrame.new(chushin.x, -atsumi / 2, chushin.z)
	yuka.Material = Enum.Material.Grass
	yuka.Color = rgb(Iga2ShinKukaku.YUKA_COLOR)
	yuka.TopSurface = Enum.SurfaceType.Smooth
	yuka.BottomSurface = Enum.SurfaceType.Smooth
	yuka.Parent = kukaku

	-- 外周の壁。床の縁の内側に、門の壁と同じ高さ・厚み・色で 4 枚
	local mon = env.mon :: { Takasa: number, Atsusa: number, KabeColor: { number } }
	local names = env.mejirushi :: { STAGES: string, FOLDER: string, BOUNDS: string, TAG: string }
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
	bounds.Size = Vector3.new(sizeX, Iga2ShinKukaku.BOUNDS_TAKASA, sizeZ)
	bounds.CFrame = CFrame.new(chushin.x, Iga2ShinKukaku.BOUNDS_TAKASA / 4, chushin.z)
	bounds.Material = Enum.Material.SmoothPlastic
	bounds.Color = rgb(Iga2ShinKukaku.BOUNDS_COLOR)
	bounds.Transparency = 0.9
	env.addTag(bounds, names.TAG)
	bounds.Parent = folder
	folder.Parent = kukaku

	-- 城の見た目（サーバーが灰箱に重ねるものと同じ組み方。Shared.Iga2ShinShiroKumitate）。道具は床の上の面が高さ 0
	local list = Shiro.buhinOf(Shiro.koseiOf(env.haichi))
	local shiro, naiyo = env.kumitate.kumu(Iga2ShinKukaku.API, Shiro, list, chushin.x, 0, chushin.z)
	shiro.Parent = kukaku
	return kukaku,
		{
			yuka = 1,
			kabe = #sotoKabe,
			shiro = naiyo.buhin,
			akari = naiyo.akari,
			honoo = naiyo.honoo,
			kemuri = naiyo.kemuri,
		}
end

local function hokanOf(env: Env): (any, boolean)
	local folder = env.serverStorage:FindFirstChild(Iga2ShinKukaku.HOKAN)
	if folder then
		return folder, false
	end
	local created = Instance.new("Folder")
	created.Name = Iga2ShinKukaku.HOKAN
	created.Parent = env.serverStorage
	return created, true
end

function Iga2ShinKukaku.run(env: Env, mode: string): string
	local lines = { `[Iga2ShinKukaku] 版 {Iga2ShinKukaku.VERSION}、MODE {mode}` }
	local function stop(message: string): string
		table.insert(lines, `止めた: {message}`)
		return table.concat(lines, "\n")
	end
	if mode ~= "place" and mode ~= "check" and mode ~= "remove" then
		return stop(`MODE が {mode}（"place"・"check"・"remove" のどれか）`)
	end
	if env.placeId ~= Iga2ShinKukaku.PLACE_ID then
		return stop(`プレース ID が {env.placeId}（{Iga2ShinKukaku.PLACE_ID} のはず）`)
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
	local old = stages:FindFirstChild(Iga2ShinKukaku.STAGE)
	if old and old:GetAttribute(Iga2ShinKukaku.MARK) == nil then
		return stop(
			`{Iga2ShinKukaku.STAGE} がこの道具の印なしである（手で作った区画を上書きしない）`
		)
	end
	local stamp = env.now()

	if mode == "remove" then
		if not old then
			table.insert(lines, `{Iga2ShinKukaku.STAGE} は無い（何も変えていない）`)
			return table.concat(lines, "\n")
		end
		local backup = Instance.new("Folder")
		backup.Name = stamp
		backup.Parent = (hokanOf(env))
		old.Parent = backup
		table.insert(
			lines,
			`{Iga2ShinKukaku.STAGE} を ServerStorage.{Iga2ShinKukaku.HOKAN}.{stamp} へ移した（サーバーが灰箱の区画を作る形へ戻る）`
		)
		return table.concat(lines, "\n")
	end

	-- 何も変えずに確かめる
	local mejirushi = env.haichi and env.haichi.shikenMejirushi
	if not env.shiro or not env.kumitate or not mejirushi or not mejirushi.kariKukaku then
		return stop(
			"配置の構成（Haichi の Iga2Shin の shikenMejirushi と区画の中心）か、城の部品の並びと組み立て（Shared.Iga2ShinShiro・Iga2ShinShiroKumitate）が読めない"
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

	-- 親なしで組む
	local kukaku, naiyo = Iga2ShinKukaku.build(env, stamp)
	table.insert(
		lines,
		`床 {naiyo.yuka}、外周の壁 {naiyo.kabe}、範囲 1、城の見た目 {naiyo.shiro}（版 {env.shiro.VERSION}、明かり {naiyo.akari}、炎 {naiyo.honoo}、煙 {naiyo.kemuri}、兵站だけのつながり {#kosei.heitanTsunagari}）、区画の中心 ({mejirushi.kariKukaku.x}, {mejirushi.kariKukaku.z})`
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
			for _, name in Iga2ShinKukaku.HIKITSUGU do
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
	table.insert(lines, `置いた（Workspace.{names.STAGES}.{Iga2ShinKukaku.STAGE}）`)
	if old then
		table.insert(lines, `前の区画は ServerStorage.{Iga2ShinKukaku.HOKAN}.{stamp} へ移した`)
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

function Iga2ShinKukaku.studioEnv(): Env
	local RunService = game:GetService("RunService")
	local CollectionService = game:GetService("CollectionService")
	-- Shared は写しを読む（親なしの写し。プレースには入れない）。編集中のプレースの require は、前に読んだモジュールの古い中身を
	-- 覚えていることがある（2026-11-21。同期の前に読まれていた Haichi が返り、兵站だけのつながりが無く、開かない門の 19 部品が
	-- 欠けた）。写しは新しい Instance なので、今の Source で読み直される。モジュールどうしの require("./…") は写しの中で解決する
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
	local shiro = yomu("Iga2ShinShiro")
	local shiroChikei = yomu("ShiroChikei")
	local kakusu: ((kukaku: any) -> number)? = nil
	if shiro and shiroChikei and workspace.Terrain:GetAttribute(Iga2ShinKukaku.NAKA_MARK) ~= nil then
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
		kakusu = kakusu,
		haichi = if haichi then haichi.get(Iga2ShinKukaku.STAGE) else nil,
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
	return Iga2ShinKukaku
end

return Iga2ShinKukaku.run(Iga2ShinKukaku.studioEnv(), MODE)
