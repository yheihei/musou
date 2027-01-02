--!strict
-- 地形を区画の中にも描くステージ（伊賀4・甲賀1）の区画を、Workspace.Stages.<ステージ> に置く道具の中身（#592。伊賀4 の道具
-- tools/place/iga4_kukaku.luau（#399）から分けた）。道具（tools/place/<ステージ>_kukaku.luau）はステージの名前・版・地図の名前と
-- 写しだけを持ち、この部品を Shared の写しから読んで流す。Lune からも動く（Roblox の型は api で渡す）。ゲームは使わない。
--
-- 置く物（区画のフォルダの下に並べる）
-- - Floor: 平らな床（サーバーが作る灰箱の床と同じ大きさ・位置・色。KukakuService.tsukuruKariKukaku）
-- - SotoKabeKita・Minami・Higashi・Nishi: 外周の壁（門の壁と同じ高さ・厚み・色）
-- - Mejirushi.Bounds: 区画の範囲の目印（タグ Mejirushi）
-- - Jin: 建物と、門の壁の化粧・門の構え（部品の並びは <ステージ>Jin.luau、組み立ては Iga2ShinShiroKumitate.luau。見た目だけ）。
--   拠点・門の位置は配置の構成から、地面の高さは地形の高さの関数（<ステージ>Chikei.takasaOf(DAN)）から読むので、構成か地形の
--   版が変わったら、地形の道具の後に区画の道具を流し直す
-- - Hashi: 橋（<ステージ>Jin.luau に hashiOf がある区画だけ。#659）。歩く面の板だけ当たりがある
-- 置かない物（今までどおりコードが作る）
-- - 拠点・つながり・出撃地点の目印（HaichiService が配置の構成 shikenMejirushi から作る）と、門の壁と扉（MonService）
-- - 地形と林・竹束・沢の水面・見えない壁・遠景（景色の道具。KeshikiDogu.luau）。区画の道具は、置き直しのとき前の区画の
--   Keshiki と Enkei を新しい区画へ引き継ぐ（控えへ移さない）
--
-- プレースに区画があると、サーバーは灰箱の区画を作らない。外せば（MODE remove）、サーバーが作る形へ戻る。ほかの区画とロビーの
-- 物には触れない（Workspace.Stages.<ステージ> と ServerStorage.<ステージ>KukakuHokan だけを変える）
--
-- 流し方（MODE・TAMESHI・DAN・控え）は道具の頭の説明を見る。返す文字と Attribute の値は ASCII だけ

local Chika = require("./Chika")
local Mon = require("./Mon")

local KukakuDogu = {}

KukakuDogu.PLACE_ID = 115094692564083
-- サーバーが作った灰箱の区画の印（src/server/Services/KukakuService.luau の KARI_ATTRIBUTE）
KukakuDogu.KARI_MARK = "KariKukaku"
-- ほかの区画（範囲の目印）・ロビーとの間の下限（スタッド。ADR 0006「区画どうしとロビーは StreamingTargetRadius 以上離す」。
-- 既定の 1024）
KukakuDogu.HANARE_MIN = 1024
-- 置き直しのとき、前の区画から新しい区画へ引き継ぐ子（景色の道具が置いた林・水面・見えない壁と、遠景）
KukakuDogu.HIKITSUGU = { "Keshiki", "Enkei" }

-- 灰箱の区画と同じ値（src/server/Services/KukakuService.luau の KARI_…）
KukakuDogu.YUKA_ATSUMI = 4
KukakuDogu.YUKA_COLOR = { 107, 140, 71 }
KukakuDogu.BOUNDS_TAKASA = 100
KukakuDogu.BOUNDS_COLOR = { 120, 180, 255 }
-- 橋の Model の名前（建物の表に hashiOf がある区画。#659）
KukakuDogu.HASHI = "Hashi"

-- Roblox の型（道具が渡す。Lune では @lune/roblox。組み立て Iga2ShinShiroKumitate.kumu にもそのまま渡す）
export type Api = {
	Instance: any,
	Vector3: any,
	Vector2: any,
	CFrame: any,
	Color3: any,
	Enum: any,
	NumberRange: any,
	NumberSequence: any,
	NumberSequenceKeypoint: any,
	ColorSequence: any,
	ColorSequenceKeypoint: any,
}

-- 地図の表の写し。区画の中心はワールド、拠点・門は区画の中心からのスタッド（x は東、z は南が +）
export type Zu = {
	chushin: { x: number, z: number },
	sizeX: number,
	sizeZ: number,
	kyoten: { [string]: { x: number, z: number, sizeX: number, sizeZ: number } },
	mon: { [string]: Mon.Kuchi },
}

-- 道具が決める値。stage はステージ ID、version は道具の版（置いた区画の印の値）、chizu は地図のファイル。zu は地図の表の
-- 写しで、配置の構成と違えば置かずに止める（省くと、地形の設定表 <ステージ>Chikei の拠点・門と照らす）。sotoKabeMienai は
-- 外周の壁を見えなくするか（当たりは同じ。地形が区画の外へ平らに続く縁で、灰の板が立って見えないように）
export type Settei = { stage: string, version: string, chizu: string, zu: Zu?, sotoKabeMienai: boolean? }

-- 流す環境。haichi は Shared.Haichi のステージの構成、mon は Config.Mon、mejirushi は Shared.Mejirushi（名前とタグ）。
-- isServer はサーバーか（テストプレイのクライアントでは流さない）。jin は Shared.<ステージ>Jin（建物の部品の並び）、kumitate は
-- Shared.Iga2ShinShiroKumitate、chikei は Shared.<ステージ>Chikei（地面の高さ）、chikeiShirushi は Terrain の塗った印
-- （Attribute の CHIKEI_MARK の値。地形が無ければ nil）、chikeiJotai は地形を描く進み具合（Attribute の CHIKEI_JOTAI の値。描き終えたら
-- "done"。印は描き始めに付くので、描きかけかどうかはこちらで見る）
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
	chikeiJotai: string?,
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

-- 区画の道具。api は Roblox の型、settei はステージ
function KukakuDogu.new(api: Api, settei: Settei)
	local Instance, Vector3, CFrame = api.Instance, api.Vector3, api.CFrame
	local Color3, Enum = api.Color3, api.Enum
	local STAGE, CHIZU = settei.stage, settei.chizu
	-- ログと指示に書く名前（道具のファイル名は小文字）
	local NAMAE = `{STAGE}Kukaku`
	local KESHIKI_DOGU = `{string.lower(STAGE)}_keshiki`

	local D = {}
	D.API = api
	D.VERSION = settei.version
	D.STAGE = STAGE
	-- 区画の印と控えの名前
	D.MARK = NAMAE
	D.HOKAN = `{NAMAE}Hokan`
	-- この区画の地形の塗った印（Terrain の Attribute。景色の道具が書く）。ほかの区画・ロビーとの離れを測るときに数えない
	D.CHIKEI_MARK = `{STAGE}KeshikiChikei`
	D.CHIKEI_JOTAI = `{STAGE}KeshikiJotai`

	-- 照らす地図（道具の写しか、地形の設定表 chikei の拠点・門）
	function D.zuOf(chikei: any): Zu
		if settei.zu then
			return settei.zu
		end
		local zu: Zu = {
			chushin = chikei.CENTER,
			sizeX = chikei.KUKAKU.sizeX,
			sizeZ = chikei.KUKAKU.sizeZ,
			kyoten = {},
			mon = {},
		}
		for _, dai in chikei.KYOTEN do
			zu.kyoten[dai.id] = dai
		end
		for _, mon in chikei.MON do
			zu.mon[mon.id] = mon
		end
		return zu
	end

	local function rgb(color: { number }): any
		return Color3.fromRGB(color[1], color[2], color[3])
	end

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
	function D.takasaOf(env: Env, dan: number?): (x: number, z: number) -> number
		local takasa = env.chikei.takasaOf(dan or env.chikei.DAN_BAIRITSU)
		return function(x: number, z: number): number
			return (takasa(x, z))
		end
	end

	-- 門の口 mon の位置・幅と、書いてあれば向き・壁の範囲の文
	local function kuchiBun(mon: Mon.Kuchi): string
		local hani = mon.kabeHani
		return `({mon.x}, {mon.z}) haba {mon.haba}`
			.. (if mon.tate then " tate" else "")
			.. (if hani then ` kabeHani {hani.hajime}..{hani.owari}` else "")
	end

	-- 配置の構成 haichi の区画・拠点・門が、地図 zu と合うか。違う所を文で返す（合えば空）
	function D.awaseOf(haichi: any, zu: Zu): { string }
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
			elseif not Mon.onajiKuchi(a, b) then
				table.insert(chigai, `mon {id} is {kuchiBun(b)} (map: {kuchiBun(a)})`)
			end
		end
		return chigai
	end

	-- 地図 zu の拠点（範囲ごと）・門（口の幅ごと）のうち、区画（外周の壁の内側。壁の厚み atsusa）からはみ出す物の
	-- 名前（ID の順）。無ければ空
	function D.hamidashiOf(atsusa: number, zu: Zu): { string }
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
			if not naka(item.x, item.z, Mon.kukakuOf(item, item.haba, 0)) then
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
	function D.tonariOf(env: Env, chushin: { x: number, z: number }, sizeX: number, sizeZ: number): (string?, number)
		local names = env.mejirushi :: { STAGES: string, FOLDER: string, BOUNDS: string, TAG: string, LOBBY: string }
		-- { 名前, 中心 x, 中心 z, 半分の幅 x, 半分の幅 z }
		local hako: { { any } } = {}
		local stages = env.workspace:FindFirstChild(names.STAGES)
		for _, child in if stages then stages:GetChildren() else {} do
			local folder = child:FindFirstChild(names.FOLDER)
			local bounds = if folder then folder:FindFirstChild(names.BOUNDS) else nil
			if child.Name ~= STAGE and bounds and bounds:IsA("BasePart") then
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
			table.insert(
				hako,
				{ names.LOBBY, (minX + maxX) / 2, (minZ + maxZ) / 2, (maxX - minX) / 2, (maxZ - minZ) / 2 }
			)
		end
		for _, item in env.chikeiHani or {} do
			if item.name ~= D.CHIKEI_MARK then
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
	function D.build(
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
		hashi: number,
	})
		local mejirushi = env.haichi.shikenMejirushi
		local chushin = mejirushi.kariKukaku
		local sizeX, sizeZ = mejirushi.kukakuSizeX, mejirushi.kukakuSizeZ
		local kukaku = Instance.new("Folder")
		kukaku.Name = STAGE
		kukaku:SetAttribute(D.MARK, D.VERSION)
		kukaku:SetAttribute("Kai", stamp)

		local atsumi = KukakuDogu.YUKA_ATSUMI
		local yuka = Instance.new("Part")
		yuka.Name = "Floor"
		yuka.Anchored = true
		yuka.Size = Vector3.new(sizeX, atsumi, sizeZ)
		yuka.CFrame = CFrame.new(chushin.x, -atsumi / 2, chushin.z)
		yuka.Material = Enum.Material.Grass
		yuka.Color = rgb(KukakuDogu.YUKA_COLOR)
		yuka.TopSurface = Enum.SurfaceType.Smooth
		yuka.BottomSurface = Enum.SurfaceType.Smooth
		yuka.Parent = kukaku
		-- 地下の通り道のある区画（#710）: 位置と大きさの目安に使う Floor は残し、当たりは箱の所を空けて分けた板に持たせる。箱の中の
		-- 足場は地形（<ステージ>Chikei）だけになる
		local chikaList = mejirushi.chika or {}
		if #chikaList > 0 then
			yuka.Transparency = 1
			yuka.CanCollide = false
			yuka.CanQuery = false
			yuka.CanTouch = false
			yuka.CastShadow = false
			for index, item in Chika.yukaOf(chikaList, sizeX, sizeZ) do
				local ita = yuka:Clone()
				ita.Name = `Yuka{index}`
				ita.Transparency = 0
				ita.CanCollide = true
				ita.CanQuery = true
				ita.Size = Vector3.new(item.sizeX, atsumi, item.sizeZ)
				ita.CFrame = CFrame.new(chushin.x + item.x, -atsumi / 2, chushin.z + item.z)
				ita.Parent = kukaku
			end
		end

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
			if settei.sotoKabeMienai then
				kabe.Transparency = 1
			end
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
		bounds.Size = Vector3.new(sizeX, KukakuDogu.BOUNDS_TAKASA, sizeZ)
		bounds.CFrame = CFrame.new(chushin.x, KukakuDogu.BOUNDS_TAKASA / 4, chushin.z)
		bounds.Material = Enum.Material.SmoothPlastic
		bounds.Color = rgb(KukakuDogu.BOUNDS_COLOR)
		-- テストプレイの中（TAMESHI）では、サーバーの目印と同じく見えなくする（起動時に透明にする処理は、もう済んでいる）
		bounds.Transparency = if env.isRunning then 1 else 0.9
		env.addTag(bounds, names.TAG)
		bounds.Parent = folder
		folder.Parent = kukaku

		-- 陣・柵・櫓・蔵・祭壇の建物と門の見た目（#423。伊賀3 の城の見た目と同じ組み立て）。道具は床の上の面が高さ 0 で、
		-- 部品の高さは地形の高さの関数から読んである
		local Jin = env.jin
		local list = Jin.buhinOf(Jin.koseiOf(env.haichi), D.takasaOf(env, dan))
		local jin, naiyo = env.kumitate.kumu(api, Jin, list, chushin.x, 0, chushin.z)
		jin:SetAttribute("Chikei", env.chikei.versionOf(dan))
		jin.Parent = kukaku

		-- 橋（#659。建物の表に hashiOf がある区画だけ）。区画の直下の Model 1 つにまとめる（HashiService が名前で探して落とす）。
		-- 歩く面の板だけ、体の当たりと光線の当たりがある。遠くからも途切れて見えないよう、いつも読み込む
		local hashiList = if Jin.hashiOf then Jin.hashiOf(D.takasaOf(env, dan)) else {}
		if #hashiList > 0 then
			local model = Instance.new("Model")
			model.Name = KukakuDogu.HASHI
			model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
			for _, item in hashiList do
				local part = Instance.new("Part")
				part.Name = item.name
				part.Anchored = true
				part.CanCollide = item.ataru == true
				part.CanQuery = item.ataru == true
				part.CanTouch = false
				part.CastShadow = math.max(item.sx, item.sy, item.sz) >= 2.5
				part.Size = Vector3.new(item.sx, item.sy, item.sz)
				part.CFrame = CFrame.new(chushin.x + item.x, item.y, chushin.z + item.z)
				part.Color = rgb(item.color)
				part.Material = (Enum.Material :: any)[item.material]
				part.TopSurface = Enum.SurfaceType.Smooth
				part.BottomSurface = Enum.SurfaceType.Smooth
				part.Parent = model
			end
			model.Parent = kukaku
		end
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
				hashi = #hashiList,
			}
	end

	local function hokanOf(env: Env): (any, boolean)
		local folder = env.serverStorage:FindFirstChild(D.HOKAN)
		if folder then
			return folder, false
		end
		local created = Instance.new("Folder")
		created.Name = D.HOKAN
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
		local hokan = env.serverStorage:FindFirstChild(D.HOKAN)
		local mitsuketa: any = nil
		local namae = ""
		for _, kai in if hokan then hokan:GetChildren() else {} do
			local kukaku = kai:FindFirstChild(STAGE)
			if kukaku and kukaku:GetAttribute(KukakuDogu.KARI_MARK) ~= nil and kai.Name >= namae then
				mitsuketa, namae = kukaku, kai.Name
			end
		end
		return mitsuketa
	end

	function D.run(env: Env, mode: string, tameshi: boolean, dan: number?): string
		local lines = {
			`[{NAMAE}] version {D.VERSION} MODE {mode}{if tameshi then " TAMESHI" else ""}{if dan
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
		if env.placeId ~= KukakuDogu.PLACE_ID and not tameshi then
			return stop(`place id is {env.placeId} (expected {KukakuDogu.PLACE_ID})`)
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
		local old = stages:FindFirstChild(STAGE)
		-- テストプレイのサーバーが作った灰箱の区画か（TAMESHI のときだけ置き換えてよい）
		local kari = old ~= nil and old:GetAttribute(KukakuDogu.KARI_MARK) ~= nil
		if old and old:GetAttribute(D.MARK) == nil and not (tameshi and kari) then
			return stop(`{STAGE} has no mark of this tool (a hand-made kukaku is not overwritten)`)
		end
		local stamp = env.now()

		if mode == "remove" then
			if not old or kari then
				table.insert(lines, `{STAGE} of this tool is not placed (nothing changed)`)
				return table.concat(lines, "\n")
			end
			-- TAMESHI では、控えの灰箱を戻す（テストプレイのサーバーは、起動の後に灰箱を作り直さない）
			local modosu = if tameshi then hikaeNoKari(env) else nil
			local backup = Instance.new("Folder")
			backup.Name = stamp
			backup.Parent = (hokanOf(env))
			old.Parent = backup
			table.insert(lines, `moved {STAGE} to ServerStorage.{D.HOKAN}.{stamp}`)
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
			return stop(`Haichi {STAGE} (shikenMejirushi and kariKukaku) is not readable`)
		end
		-- 建物の部品の並びと組み立て・地形の高さが読めるか
		local Jin, chikei = env.jin, env.chikei
		if not Jin or not env.kumitate or not chikei then
			return stop(
				`Shared.{STAGE}Jin / Iga2ShinShiroKumitate / {STAGE}Chikei is not readable (sync src/shared by Rojo first)`
			)
		end
		-- 拠点・門の座標が地図と合うか
		local zu = D.zuOf(chikei)
		local chigai = D.awaseOf(env.haichi, zu)
		if #chigai > 0 then
			return stop(`coordinates differ from {CHIZU}: {table.concat(chigai, "; ")}`)
		end
		-- 拠点・門が区画の内か
		local hamidashi = D.hamidashiOf(mon.Atsusa, zu)
		if #hamidashi > 0 then
			return stop(`outside the kukaku: {table.concat(hamidashi, ", ")}`)
		end
		-- ほかの区画・ロビー・ほかの区画の地形から離れているか（重ねない）
		if env.chikeiFumei and #env.chikeiFumei > 0 then
			return stop(`terrain marks with unknown range: {table.concat(env.chikeiFumei, ", ")}`)
		end
		local chikai, aida = D.tonariOf(env, mejirushi.kariKukaku, mejirushi.kukakuSizeX, mejirushi.kukakuSizeZ)
		if chikai and aida < KukakuDogu.HANARE_MIN then
			return stop(`{chikai} is {aida} away (need {KukakuDogu.HANARE_MIN} or more)`)
		end
		local kyotenKazu = 0
		for _ in mejirushi.kyoten do
			kyotenKazu += 1
		end
		-- 建物: 数の上限と、地形の塗った印の版
		local kosei = Jin.koseiOf(env.haichi)
		if not kosei then
			return stop(`Haichi {STAGE} mon is not readable`)
		end
		local takasa = D.takasaOf(env, dan)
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
				`terrain mark {D.CHIKEI_MARK} is {shirushi} but jin reads heights of {chikeiHan} (run {KESHIKI_DOGU} place first, or set the same DAN)`
			)
		end

		-- 親なしで組む
		local kukaku, naiyo = D.build(env, stamp, dan)
		table.insert(
			lines,
			`floor {naiyo.yuka}, outer walls {naiyo.kabe}, bounds {naiyo.bounds}, kukaku {mejirushi.kukakuSizeX} x {mejirushi.kukakuSizeZ} center ({mejirushi.kariKukaku.x}, {mejirushi.kariKukaku.z}), kyoten {kyotenKazu} mon {#mejirushi.mon} match {CHIZU} and are inside, nearest {if chikai
				then `{chikai} {aida}`
				else "none"} (need {KukakuDogu.HANARE_MIN})`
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
		if naiyo.hashi > 0 then
			table.insert(lines, `hashi {naiyo.hashi} parts`)
		end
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
				`WARN: no terrain mark {D.CHIKEI_MARK}. jin stands at the heights of terrain {chikeiHan} (run {KESHIKI_DOGU} place, then check in the playtest)`
			)
		elseif env.chikeiJotai ~= "done" then
			table.insert(
				lines,
				`WARN: the terrain is not finished ({D.CHIKEI_JOTAI} = {tostring(env.chikeiJotai)}). wait until it is "done", or run {KESHIKI_DOGU} place again`
			)
		end
		if old then
			table.insert(
				lines,
				if kari
					then "current: server-made kukaku (KariKukaku)"
					else `current: version {tostring(old:GetAttribute(D.MARK))}`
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
				for _, name in KukakuDogu.HIKITSUGU do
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
		table.insert(lines, `placed Workspace.{names.STAGES}.{STAGE}`)
		for _, child in hikitsuida do
			table.insert(lines, `{child.Name} of the previous kukaku carried over to the new one`)
		end
		if old then
			table.insert(lines, `previous kukaku moved to ServerStorage.{D.HOKAN}.{stamp}`)
			if tameshi then
				-- サーバーが前の区画の中に作った目印（拠点・つながり・出撃地点）を引き継ぐ
				local kazu = hikitsugu(env, old, kukaku)
				table.insert(
					lines,
					`mejirushi carried over: {kazu} (or rebuild with DebugCommand PlaceShikenMejirushi {STAGE})`
				)
			end
		end
		return table.concat(lines, "\n")
	end

	-- Studio の環境。shared は Shared の写し（親なし。編集中のプレースの require は、前に読んだモジュールの古い中身を覚えて
	-- いることがあるので（2026-11-21 の伊賀2 の道具）、道具が写しを作って渡す。モジュールどうしの require("./…")は写しの
	-- 中で解決する）
	function D.studioEnv(gameRoot: any, shared: any): Env
		local RunService = gameRoot:GetService("RunService")
		local CollectionService = gameRoot:GetService("CollectionService")
		local ba = gameRoot:GetService("Workspace")
		local function yomu(name: string): any
			local module = shared:FindFirstChild(name)
			if not module then
				return nil
			end
			local ok, result = pcall(require, module)
			return if ok then result else nil
		end
		local haichi = yomu("Haichi")
		local config = yomu("Config")
		-- 地形の塗った印ごとの範囲（共通の部品 Shared.Chikei。#370）
		local chikei = yomu("Chikei")
		local chikeiHani, chikeiFumei = nil, nil
		if chikei then
			chikeiHani, chikeiFumei = chikei.haniListOf(ba.Terrain:GetAttributes())
		end
		return {
			placeId = gameRoot.PlaceId,
			isRunning = RunService:IsRunning(),
			isServer = RunService:IsServer(),
			workspace = ba,
			serverStorage = gameRoot:GetService("ServerStorage"),
			haichi = if haichi then haichi.get(STAGE) else nil,
			jin = yomu(`{STAGE}Jin`),
			kumitate = yomu("Iga2ShinShiroKumitate"),
			chikei = yomu(`{STAGE}Chikei`),
			chikeiShirushi = ba.Terrain:GetAttribute(D.CHIKEI_MARK),
			chikeiJotai = ba.Terrain:GetAttribute(D.CHIKEI_JOTAI),
			mon = if config then config.Mon else nil,
			mejirushi = yomu("Mejirushi"),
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

	return D
end

return KukakuDogu
