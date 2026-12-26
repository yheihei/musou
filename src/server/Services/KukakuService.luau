--!strict
-- ロビーと区画の取得。ロビーは Workspace.Lobby、区画は Workspace.Stages の下にプレースで置き、
-- Git では管理しない（ADR 0006）。区画や目印が欠けていたら警告を出す。
-- 目印の名前と検証は ReplicatedStorage.Shared.Mejirushi にある。
--
-- - 起動時に、灰箱の区画（配置の構成の shikenMejirushi.kariKukaku。#159）がプレースに無ければ、平らな床と範囲の目印だけの
--   区画を作る（プレースには保存しない。拠点などの目印は HaichiService が構成の位置から作る）。プレースに同じ名前の区画が
--   あれば何もしない。作るのは開発確認用の欄を出している間（Studio。Stages.SHIKEN_ENTRY）だけで、本番のサーバーには
--   床を作らず、その区画の検査を省き、そのステージへの出撃を断る（#159 の PM判断 2026-11-17 19:54）
-- - 灰箱の区画を作ったステージの定義に城の見た目の欄（Stages.luau の shiro。伊賀2 の新しい配置と伊賀3）があれば、その床と
--   外周の壁の上に、城の見た目（登録簿 Shared.ShiroHyo から引いた部品の表の並び。#154）を組んで区画の下に置く。どの表を
--   使うかはステージの定義から引き、ここにはステージ ID も部品の表も直に書かない（#159 の PM判断 2026-12-02）。
--   見た目だけの部品で、プレースには保存しない。窓口の SetShiro で外して灰箱と見比べられる
-- - プレースに区画があるステージ（今の伊賀2 の新しい配置）では、置いてある城の見た目をそのまま使う。部品の表の版と
--   置いてある城の版（印の Attribute の値）は照らさない（違っていても警告も組み直しもしない。プレースの城は道具
--   tools/place/iga2shin_kukaku.luau・iga3_kukaku.luau で置き直す）。部品の並びを変えた後の見え方は、窓口の SetShiro kumu で、テストプレイの
--   中だけ今の並びに組み直して確かめる（#253。動いているサーバーの Workspace を替えるだけで、編集中のプレースには書かない）
-- - 起動時にタグ Mejirushi のパーツを透明にする（プレースには編集しやすいよう半透明で保存する）
-- - 起動時に、ロビーの SpawnLocation がプレースで唯一か、ステージの定義表の区画に出撃地点がそろっているかを確かめる

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local Kawa = require(ReplicatedStorage.Shared.Kawa)
local Mejirushi = require(ReplicatedStorage.Shared.Mejirushi)
local ShiroHyo = require(ReplicatedStorage.Shared.ShiroHyo)
local Stages = require(ReplicatedStorage.Shared.Stages)
local DebugCommand = require(script.Parent.Parent.DebugCommand)

local KukakuService = {}

-- 目印を見せるか。窓口の ShowMejirushi で切り替える
local showMejirushi = false

-- サーバーが作った灰箱の区画（区画名 → ステージ ID）
local kariKukaku: { [string]: string } = {}
-- 開発確認用の欄を出していないので作らなかった灰箱の区画（区画名 → ステージ ID）
local kariNashi: { [string]: string } = {}
-- 窓口の SetShiro kumu が外した、区画に置いてあった城の見た目（区画名 → 親を外した Folder。テストプレイの間だけ持ち、
-- SetShiro modosu で戻す）と、組み直した城の見た目に付ける Attribute
local shiroHikae: { [string]: Instance } = {}
local KUMINAOSHI_ATTRIBUTE = "KumiNaoshi"
-- 灰箱の区画に付ける Attribute（作ったステージ ID）
local KARI_ATTRIBUTE = "KariKukaku"
-- 灰箱の区画の床の厚みと色、範囲の目印の高さ（プレースの試験用ステージの区画と同じ）
local KARI_YUKA_ATSUMI = 4
local KARI_YUKA_COLOR = Color3.fromRGB(107, 140, 71)
local KARI_BOUNDS_TAKASA = 100
-- 灰箱の区画の外周の壁の色（門の壁と同じ。高さと厚みも Config.luau の Mon 節を使う）
local KARI_SOTO_KABE_COLOR = Color3.fromRGB(Config.Mon.KabeColor[1], Config.Mon.KabeColor[2], Config.Mon.KabeColor[3])
local KARI_BOUNDS_COLOR = Color3.fromRGB(120, 180, 255)

local function hide(instance: Instance)
	if instance:IsA("BasePart") then
		instance.Transparency = if showMejirushi then 0.5 else 1
	end
end

-- ロビーの SpawnLocation。無ければ警告を出して nil
function KukakuService.lobbySpawn(): SpawnLocation?
	local lobby = workspace:FindFirstChild(Mejirushi.LOBBY)
	local spawn = lobby and lobby:FindFirstChild(Mejirushi.LOBBY_SPAWN)
	if not spawn or not spawn:IsA("SpawnLocation") then
		warn(`KukakuService: Workspace.{Mejirushi.LOBBY}.{Mejirushi.LOBBY_SPAWN} が無い`)
		return nil
	end
	return spawn
end

-- 区画のフォルダ。無ければ警告を出して nil
function KukakuService.get(name: string): Instance?
	local stages = workspace:FindFirstChild(Mejirushi.STAGES)
	local kukaku = stages and stages:FindFirstChild(name)
	if not kukaku then
		warn(`KukakuService: 区画 {name} が Workspace.{Mejirushi.STAGES} に無い`)
		return nil
	end
	return kukaku
end

-- 区画の目印のフォルダ。区画か目印のフォルダが無ければ警告を出して nil
function KukakuService.mejirushiOf(name: string): Instance?
	local kukaku = KukakuService.get(name)
	if not kukaku then
		return nil
	end
	local folder = kukaku:FindFirstChild(Mejirushi.FOLDER)
	if not folder then
		warn(`KukakuService: 区画 {name} に目印のフォルダ {Mejirushi.FOLDER} が無い`)
		return nil
	end
	return folder
end

-- 区画の範囲のパーツ。無ければ警告を出して nil
function KukakuService.bounds(name: string): BasePart?
	local folder = KukakuService.mejirushiOf(name)
	if not folder then
		return nil
	end
	local bounds = folder:FindFirstChild(Mejirushi.BOUNDS)
	if not bounds or not bounds:IsA("BasePart") then
		warn(`KukakuService: 区画 {name} に範囲の目印 {Mejirushi.BOUNDS} が無い`)
		return nil
	end
	return bounds
end

-- 橋が落ちているステージ（#666。HashiService が落とした時に渡し、出撃の始めと待機中で外す）
local hashiOchita: string? = nil

-- ステージ stageId の橋が落ちたことにする（nil で橋のある川へ戻す）。kawaOf が返す川だけが変わる。壁は ShogaiService が作り直す
function KukakuService.setHashiOchita(stageId: string?)
	hashiOchita = stageId
end

-- ステージ stageId の橋が落ちているか
function KukakuService.hashiOchitaKa(stageId: string?): boolean
	return stageId ~= nil and hashiOchita == stageId
end

-- ステージ stageId の渡れない川の四角（#658。配置の目印の欄 kawa）を、世界の位置に直した並び。川の無いステージは空。
-- 橋が落ちた後は、橋の所の空きをつないだ 1 枚（Kawa.tsunagu。#666）。tsunagu が true なら落ちる前でもつないだ川、
-- false なら落ちた後でも橋の所を空けた川を返す（船の来る向きは、橋のどちら側の岸かで決める）
function KukakuService.kawaOf(stageId: string?, tsunagu: boolean?): { Kawa.Shikaku }
	local kawa = Haichi.kawaOf(stageId)
	local stage = if stageId and #kawa > 0 then Stages.get(stageId) else nil
	local bounds = if stage then KukakuService.bounds(stage.kukaku) else nil
	if not bounds then
		return {}
	end
	local list: { Kawa.Shikaku } = {}
	for _, shikaku in kawa do
		table.insert(list, {
			x = bounds.Position.X + shikaku.x,
			z = bounds.Position.Z + shikaku.z,
			sizeX = shikaku.sizeX,
			sizeZ = shikaku.sizeZ,
		})
	end
	if tsunagu == nil then
		tsunagu = KukakuService.hashiOchitaKa(stageId)
	end
	return if tsunagu then Kawa.tsunagu(list) else list
end

export type ShutsugekiChiten = {
	number: number,
	cframe: CFrame,
}

-- 区画の出撃地点を番号の順に返す。欠けた番号や読めない名前があれば警告を出す。区画が無ければ空
function KukakuService.shutsugekiChiten(name: string): { ShutsugekiChiten }
	local folder = KukakuService.mejirushiOf(name)
	if not folder then
		return {}
	end
	local container = folder:FindFirstChild(Mejirushi.SHUTSUGEKI_CHITEN)
	if not container then
		warn(`KukakuService: 区画 {name} に出撃地点のフォルダ {Mejirushi.SHUTSUGEKI_CHITEN} が無い`)
		return {}
	end
	local parts: { [string]: BasePart } = {}
	local names = {}
	for _, child in container:GetChildren() do
		if child:IsA("BasePart") then
			parts[child.Name] = child
			table.insert(names, child.Name)
		end
	end
	local check = Mejirushi.checkShutsugekiChiten(names, Config.Party.MaxMembers)
	local where = `区画 {name} の出撃地点`
	if #check.missing > 0 then
		warn(`KukakuService: {where}に {table.concat(check.missing, "、")} が無い`)
	end
	if #check.duplicated > 0 then
		warn(`KukakuService: {where}の {table.concat(check.duplicated, "、")} が2つ以上ある`)
	end
	if #check.unknown > 0 then
		warn(`KukakuService: {where}の名前 {table.concat(check.unknown, "、")} は番号として読めない`)
	end
	local result = {}
	for _, number in check.numbers do
		table.insert(result, { number = number, cframe = parts[tostring(number)].CFrame })
	end
	return result
end

-- 区画の拠点の目印（<区画>.Mejirushi.Kyoten の下のパーツ）の数。区画か目印のフォルダが無ければ 0（警告は出さない）
function KukakuService.kyotenMejirushiCount(name: string): number
	local stages = workspace:FindFirstChild(Mejirushi.STAGES)
	local kukaku = stages and stages:FindFirstChild(name)
	local folder = kukaku and kukaku:FindFirstChild(Mejirushi.FOLDER)
	local kyoten = folder and folder:FindFirstChild(Mejirushi.KYOTEN)
	local count = 0
	for _, child in if kyoten then kyoten:GetChildren() else {} do
		if child:IsA("BasePart") then
			count += 1
		end
	end
	return count
end

-- 灰箱の区画（#159）を作る。配置の構成に kariKukaku があり、プレースにその区画が無いステージだけ。作った区画名を返す。
-- 開発確認用の欄を出していない間（本番のサーバー。Haichi.kariKukakuWake）は作らず、作らなかった区画を覚える
function KukakuService.tsukuruKariKukaku(): { string }
	local stages = workspace:FindFirstChild(Mejirushi.STAGES)
	if not stages then
		warn(`KukakuService: Workspace.{Mejirushi.STAGES} が無いので、灰箱の区画を作れない`)
		return {}
	end
	local wake = Haichi.kariKukakuWake(Stages.SHIKEN_ENTRY)
	for _, stageId in wake.tsukuranai do
		local stage = Stages.get(stageId)
		if stage and not stages:FindFirstChild(stage.kukaku) then
			kariNashi[stage.kukaku] = stageId
		end
	end
	local made = {}
	for _, stageId in wake.tsukuru do
		local stage = Stages.get(stageId)
		local mejirushi = Haichi.definitions[stageId].shikenMejirushi
		local chushin = if mejirushi then mejirushi.kariKukaku else nil
		if not stage or not mejirushi or not chushin or stages:FindFirstChild(stage.kukaku) then
			continue
		end
		local kukaku = Instance.new("Folder")
		kukaku.Name = stage.kukaku
		kukaku:SetAttribute(KARI_ATTRIBUTE, stageId)
		local yuka = Instance.new("Part")
		yuka.Name = "Floor"
		yuka.Anchored = true
		yuka.Size = Vector3.new(mejirushi.kukakuSizeX, KARI_YUKA_ATSUMI, mejirushi.kukakuSizeZ)
		yuka.Position = Vector3.new(chushin.x, -KARI_YUKA_ATSUMI / 2, chushin.z)
		yuka.Material = Enum.Material.Grass
		yuka.Color = KARI_YUKA_COLOR
		yuka.TopSurface = Enum.SurfaceType.Smooth
		yuka.BottomSurface = Enum.SurfaceType.Smooth
		yuka.Parent = kukaku
		-- 外周の壁（#154・#159 の PM判断 2026-11-20 09:45「don't accept falling off world as intended gate feedback」）。灰箱の床は
		-- 縁が開いていて、門の壁の端を回り込もうとすると床から落ちてソロの敗北になった（2026-11-20 の Studio）。床の縁の内側に、
		-- 門の壁（MonService）と同じ高さ・厚み・色の壁を 4 枚立てて、区画の外へ出られなくする
		local atsusa = Config.Mon.Atsusa
		local takasa = Config.Mon.Takasa
		local hanX = mejirushi.kukakuSizeX / 2 - atsusa / 2
		local hanZ = mejirushi.kukakuSizeZ / 2 - atsusa / 2
		local sotoKabe = {
			{ name = "SotoKabeKita", x = 0, z = -hanZ, sizeX = mejirushi.kukakuSizeX, sizeZ = atsusa },
			{ name = "SotoKabeMinami", x = 0, z = hanZ, sizeX = mejirushi.kukakuSizeX, sizeZ = atsusa },
			{ name = "SotoKabeHigashi", x = hanX, z = 0, sizeX = atsusa, sizeZ = mejirushi.kukakuSizeZ },
			{ name = "SotoKabeNishi", x = -hanX, z = 0, sizeX = atsusa, sizeZ = mejirushi.kukakuSizeZ },
		}
		for _, item in sotoKabe do
			local kabe = Instance.new("Part")
			kabe.Name = item.name
			kabe.Anchored = true
			kabe.CanTouch = false
			kabe.CastShadow = false
			kabe.Size = Vector3.new(item.sizeX, takasa, item.sizeZ)
			kabe.Position = Vector3.new(chushin.x + item.x, takasa / 2, chushin.z + item.z)
			kabe.Material = Enum.Material.Concrete
			kabe.Color = KARI_SOTO_KABE_COLOR
			kabe.TopSurface = Enum.SurfaceType.Smooth
			kabe.BottomSurface = Enum.SurfaceType.Smooth
			kabe.Parent = kukaku
		end
		local folder = Instance.new("Folder")
		folder.Name = Mejirushi.FOLDER
		local bounds = Instance.new("Part")
		bounds.Name = Mejirushi.BOUNDS
		bounds.Anchored = true
		bounds.CanCollide = false
		bounds.CanTouch = false
		bounds.CanQuery = false
		bounds.CastShadow = false
		bounds.Locked = true
		bounds.Size = Vector3.new(mejirushi.kukakuSizeX, KARI_BOUNDS_TAKASA, mejirushi.kukakuSizeZ)
		bounds.Position = Vector3.new(chushin.x, KARI_BOUNDS_TAKASA / 4, chushin.z)
		bounds.Material = Enum.Material.SmoothPlastic
		bounds.Color = KARI_BOUNDS_COLOR
		bounds.Transparency = 0.9
		CollectionService:AddTag(bounds, Mejirushi.TAG)
		bounds.Parent = folder
		folder.Parent = kukaku
		kukaku.Parent = stages
		kariKukaku[stage.kukaku] = stageId
		table.insert(made, stage.kukaku)
	end
	return made
end

-- ステージ stageId の城の見た目の部品の表（ステージの定義の城の欄の名前で、登録簿 Shared.ShiroHyo から引く）。ステージの
-- 定義に欄が無いか、登録簿に無い名前なら nil
local function shiroHyoOf(stageId: string?): ShiroHyo.Hyo?
	return ShiroHyo.get(Stages.shiroOf(stageId))
end

-- 城の見た目の部品の表を引けるステージ ID（ID の順）
local function shiroStageIds(): { string }
	local ids = {}
	for stageId in Stages.definitions do
		if shiroHyoOf(stageId) then
			table.insert(ids, stageId)
		end
	end
	table.sort(ids)
	return ids
end

-- 窓口（SetShiro・DumpShiro）が扱うステージ。ステージ ID を渡せばそのステージ、省けば城の見た目の欄を持つステージ
-- （1 つのときだけ決まる）。決まらなければ nil と理由
local function shiroStageOf(arg: any): (string?, string?)
	local ids = shiroStageIds()
	if type(arg) == "string" and arg ~= "" then
		if table.find(ids, arg) then
			return arg, nil
		end
		return nil, `ステージ {arg} の定義に城の見た目の欄が無い`
	end
	if #ids == 1 then
		return ids[1], nil
	end
	if #ids == 0 then
		return nil, "城の見た目の欄を持つステージが無い"
	end
	return nil,
		`城の見た目の欄を持つステージが {#ids} つあるので、ステージ ID を渡す（{table.concat(
			ids,
			"、"
		)}）`
end

-- 部品の並び list を、床 yuka の上に組む（親なしの Folder）。組み立ては、プレースへ置く道具
-- （tools/place/iga2shin_kukaku.luau・iga3_kukaku.luau）と同じ関数（Shared.Iga2ShinShiroKumitate）。床の上の面の高さを足して置く
local function kumitateru(hyo: ShiroHyo.Hyo, list: { ShiroHyo.Buhin }, yuka: BasePart): Instance
	local Kumitate = require(ReplicatedStorage.Shared.Iga2ShinShiroKumitate)
	local folder = Kumitate.kumu({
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
	}, hyo, list, yuka.Position.X, yuka.Position.Y + yuka.Size.Y / 2, yuka.Position.Z)
	return folder
end

-- ステージ stageId の城の見た目（#154 の PM判断 2026-11-21 11:01）。ステージの定義の城の欄（Stages.luau の shiro）の
-- 部品の表を登録簿から引き、そのステージでサーバーが作った灰箱の区画の床の上に、表の部品の並びを組んで置く（Folder の
-- 名前は表が決める）。置いた部品の数を返す（置かなければ 0 と理由）。ステージの定義に城の欄が無いとき、プレースに同じ
-- 名前の区画があるとき（サーバーが床を作っていない）、印の無い同じ名前の物があるときは触らない。
-- 全部品が見た目だけ（Anchored、当たり・接触・空間クエリなし）なので、道筋・地面の高さ・門の壁は灰箱のまま
function KukakuService.tsukuruShiro(stageId: string): (number, string?)
	local stage = Stages.get(stageId)
	local hyo = shiroHyoOf(stageId)
	if not stage or not hyo then
		return 0, "ステージの定義に城の見た目の欄が無い"
	end
	local stages = workspace:FindFirstChild(Mejirushi.STAGES)
	local kukaku = if stages then stages:FindFirstChild(stage.kukaku) else nil
	if not kukaku or kariKukaku[stage.kukaku] ~= stageId then
		return 0, "サーバーの作った灰箱の区画が無い"
	end
	local yuka = kukaku:FindFirstChild("Floor")
	local kosei = hyo.koseiOf(Haichi.definitions[stageId])
	if not yuka or not yuka:IsA("BasePart") or not kosei then
		return 0, "床か、配置の構成の門が無い"
	end
	local old = kukaku:FindFirstChild(hyo.FOLDER)
	if old and old:GetAttribute(hyo.MARK) == nil then
		return 0, `{hyo.FOLDER} が印なしである（手で置いた物を上書きしない）`
	end
	local list = hyo.buhinOf(kosei)
	if #list > hyo.BUHIN_MAX then
		return 0, `部品が {#list}（上限 {hyo.BUHIN_MAX}）`
	end
	local folder = kumitateru(hyo, list, yuka)
	if old then
		old:Destroy()
	end
	folder.Parent = kukaku
	return #list, nil
end

-- ステージ stageId の区画の城の見た目を、今のコードの部品の並びで組み直す（窓口の SetShiro kumu。#253）。プレースに置いた
-- 区画でも、サーバーの作った灰箱の区画でも同じ。部品の並びを変えた後、プレースへ置き直す前に、見え方を確かめるのに使う。
-- Studio のテストプレイの中だけで動く（動いているサーバーの Workspace を替えるだけ。編集中のプレースには何も書かず、
-- テストプレイを止めれば置いてあった城のまま）。置いてあった城の見た目は、消さずに親を外して持ち、modosuShiro で戻す。
-- 組み方は tsukuruShiro と同じ（親なしで全部を組んでから、1 回で区画の下へ置く）。組んだ部品の数を返す（組まなければ 0 と理由）
function KukakuService.kumiNaosuShiro(stageId: string): (number, string?)
	if not RunService:IsStudio() then
		return 0, "Studio のテストプレイの中だけで使う"
	end
	local stage = Stages.get(stageId)
	local hyo = shiroHyoOf(stageId)
	if not stage or not hyo then
		return 0, "ステージの定義に城の見た目の欄が無い"
	end
	local stages = workspace:FindFirstChild(Mejirushi.STAGES)
	local kukaku = if stages then stages:FindFirstChild(stage.kukaku) else nil
	if not kukaku then
		return 0, `区画 {stage.kukaku} が無い`
	end
	local yuka = kukaku:FindFirstChild("Floor")
	local kosei = hyo.koseiOf(Haichi.definitions[stageId])
	if not yuka or not yuka:IsA("BasePart") or not kosei then
		return 0, "床か、配置の構成の門が無い"
	end
	local old = kukaku:FindFirstChild(hyo.FOLDER)
	if old and old:GetAttribute(hyo.MARK) == nil then
		return 0, `{hyo.FOLDER} が印なしである（手で置いた物を上書きしない）`
	end
	local list = hyo.buhinOf(kosei)
	if #list > hyo.BUHIN_MAX then
		return 0, `部品が {#list}（上限 {hyo.BUHIN_MAX}）`
	end
	local folder = kumitateru(hyo, list, yuka)
	folder:SetAttribute(KUMINAOSHI_ATTRIBUTE, true)
	if old then
		if old:GetAttribute(KUMINAOSHI_ATTRIBUTE) or shiroHikae[stage.kukaku] then
			-- 前に組み直した物か、控えをもう持っている
			old:Destroy()
		else
			old.Parent = nil
			shiroHikae[stage.kukaku] = old
		end
	end
	folder.Parent = kukaku
	return #list, nil
end

-- kumiNaosuShiro が外した、置いてあった城の見た目を戻す（窓口の SetShiro modosu）。組み直した物は消す。戻した城の版を返す
-- （戻さなければ nil と理由）
function KukakuService.modosuShiro(stageId: string): (string?, string?)
	local stage = Stages.get(stageId)
	local hyo = shiroHyoOf(stageId)
	if not stage or not hyo then
		return nil, "ステージの定義に城の見た目の欄が無い"
	end
	local hikae = shiroHikae[stage.kukaku]
	if not hikae then
		return nil, "外した城の見た目を持っていない（SetShiro kumu の前か、もう戻した）"
	end
	local stages = workspace:FindFirstChild(Mejirushi.STAGES)
	local kukaku = if stages then stages:FindFirstChild(stage.kukaku) else nil
	if not kukaku then
		return nil, `区画 {stage.kukaku} が無い`
	end
	local ima = kukaku:FindFirstChild(hyo.FOLDER)
	if ima and ima:GetAttribute(hyo.MARK) == nil then
		return nil, `{hyo.FOLDER} が印なしである（手で置いた物を上書きしない）`
	end
	if ima then
		ima:Destroy()
	end
	hikae.Parent = kukaku
	shiroHikae[stage.kukaku] = nil
	return tostring(hikae:GetAttribute(hyo.MARK)), nil
end

-- 区画 name がサーバーの作った灰箱の区画か
function KukakuService.isKariKukaku(name: string): boolean
	return kariKukaku[name] ~= nil
end

-- 区画 name が、開発確認用の欄を出していないので作らなかった灰箱の区画か（本番のサーバー）。
-- この区画は無いのが正しいので、目印を探さない（警告を出さない）。出撃は StageService が断る
function KukakuService.isKariNashi(name: string): boolean
	return kariNashi[name] ~= nil
end

-- 区画 name が、出撃地点をまだプレースに持たず、配置の構成の位置から作る区画か（プレースの区画に出撃地点のフォルダが無く、
-- その区画のステージの構成が shikenMejirushi の shutsugekiChiten を持つ）
local function koseiNoChitenKa(name: string): boolean
	local stages = workspace:FindFirstChild(Mejirushi.STAGES)
	local kukaku = stages and stages:FindFirstChild(name)
	local folder = kukaku and kukaku:FindFirstChild(Mejirushi.FOLDER)
	if not folder or folder:FindFirstChild(Mejirushi.SHUTSUGEKI_CHITEN) then
		return false
	end
	for stageId, stage in Stages.definitions do
		local haichi = Haichi.definitions[stageId]
		local mejirushi = if haichi then haichi.shikenMejirushi else nil
		if not stage.archived and stage.kukaku == name and mejirushi and mejirushi.shutsugekiChiten then
			return true
		end
	end
	return false
end

-- ロビーと、ステージの定義表の全区画の目印を確かめる。欠けていれば警告を出す
function KukakuService.validate()
	local lobby = KukakuService.lobbySpawn()
	local spawns = 0
	for _, descendant in workspace:GetDescendants() do
		if descendant:IsA("SpawnLocation") then
			spawns += 1
		end
	end
	if lobby and spawns > 1 then
		warn(
			`KukakuService: SpawnLocation がロビーのほかに {spawns - 1} 個ある。ロビーの1個だけにする`
		)
	end
	local names = {}
	for _, stage in Stages.definitions do
		if not stage.archived and not table.find(names, stage.kukaku) then
			table.insert(names, stage.kukaku)
		end
	end
	table.sort(names)
	for _, name in names do
		-- 作らなかった灰箱の区画は、無いのが正しい
		if kariNashi[name] then
			continue
		end
		KukakuService.bounds(name)
		-- 灰箱の区画の出撃地点は、この後に HaichiService が構成の位置から作る。プレースへ移した区画でも、出撃地点を
		-- まだ構成の位置（Haichi の shikenMejirushi の shutsugekiChiten）から作るもの（Iga2Shin。#154）は同じ
		if not kariKukaku[name] and not koseiNoChitenKa(name) then
			KukakuService.shutsugekiChiten(name)
		end
	end
end

local function describe(name: string): { [string]: any }
	if kariNashi[name] then
		return { kukaku = name, kariNashi = kariNashi[name] }
	end
	local bounds = KukakuService.bounds(name)
	local chiten = {}
	for _, point in KukakuService.shutsugekiChiten(name) do
		local position = point.cframe.Position
		local look = point.cframe.LookVector
		table.insert(chiten, {
			number = point.number,
			position = { math.round(position.X), math.round(position.Y), math.round(position.Z) },
			look = { math.round(look.X * 100) / 100, math.round(look.Z * 100) / 100 },
		})
	end
	local result: { [string]: any } = { kukaku = name, shutsugekiChiten = chiten, kari = kariKukaku[name] }
	if bounds then
		local position = bounds.Position
		result.bounds = {
			center = { math.round(position.X), math.round(position.Y), math.round(position.Z) },
			size = { bounds.Size.X, bounds.Size.Y, bounds.Size.Z },
		}
	end
	return result
end

local function registerDebugCommands()
	DebugCommand.register(
		"ShowMejirushi",
		"<true|false>",
		"目印（タグ Mejirushi のパーツ）を半透明で見せるか、透明に戻すかを切り替える",
		function(value)
			showMejirushi = value == true or value == "true"
			local count = 0
			for _, instance in CollectionService:GetTagged(Mejirushi.TAG) do
				hide(instance)
				count += 1
			end
			return `目印 {count} 個を{if showMejirushi then "見せた" else "透明にした"}`
		end
	)
	DebugCommand.register(
		"SetShiro",
		"<true|false|kumu|modosu> [ステージ ID]",
		"城の見た目の欄を持つステージ（Stages.luau の shiro。伊賀2 の新しい配置 Iga2Shin と伊賀3 Iga3。欄を持つステージが"
			.. " 2 つ以上あるので、ステージ ID を渡す。省くと、何もせずに ID の並びを返す）の"
			.. "灰箱の区画の城の見た目を置き直すか外す（外すと灰箱だけ。見比べる用）。kumu は、プレースに置いた区画でも、"
			.. "置いてある城の見た目を外して今のコードの部品の並びで組み直す（テストプレイの中だけ。プレースには書かない）。"
			.. "modosu は、kumu で外した城の見た目へ戻す",
		function(value, stageArg)
			local stageId, erabenai = shiroStageOf(stageArg)
			local hyo = shiroHyoOf(stageId)
			if value == "kumu" then
				if not stageId or not hyo then
					return `組まなかった（{erabenai}）`
				end
				local kazu, riyu = KukakuService.kumiNaosuShiro(stageId)
				return if kazu > 0
					then `城の見た目を組み直した（版 {hyo.VERSION}、部品 {kazu}。テストプレイの中だけ。戻すのは SetShiro modosu {stageId} か、テストプレイの停止）`
					else `組まなかった（{riyu}）`
			end
			if value == "modosu" then
				if not stageId or not hyo then
					return `戻さなかった（{erabenai}）`
				end
				local han, riyu = KukakuService.modosuShiro(stageId)
				return if han
					then `置いてあった城の見た目へ戻した（版 {han}）`
					else `戻さなかった（{riyu}）`
			end
			if value == true or value == "true" then
				if not stageId or not hyo then
					return `置かなかった（{erabenai}）`
				end
				local kazu, riyu = KukakuService.tsukuruShiro(stageId)
				return if kazu > 0
					then `城の見た目を置いた（版 {hyo.VERSION}、部品 {kazu}）`
					else `置かなかった（{riyu}）`
			end
			if not stageId then
				return `外さなかった（{erabenai}）`
			end
			local stage = Stages.get(stageId)
			local kukaku = if stage then KukakuService.get(stage.kukaku) else nil
			local shiro = if kukaku and hyo then kukaku:FindFirstChild(hyo.FOLDER) else nil
			if not shiro or not hyo or shiro:GetAttribute(hyo.MARK) == nil then
				return "城の見た目は無い（何も変えていない）"
			end
			shiro:Destroy()
			return "城の見た目を外した（灰箱だけ）"
		end
	)
	DebugCommand.register(
		"DumpShiro",
		"[ステージ ID]",
		"城の見た目の欄を持つステージ（Stages.luau の shiro。伊賀2 の新しい配置 Iga2Shin と伊賀3 Iga3。欄を持つステージが"
			.. " 2 つ以上あるので、ステージ ID を渡す。省くと aru = false と理由 riyu を返す）の"
			.. "区画の城の見た目の版・部品の数・まとまりの数・当たりのある部品の数を JSON で返す（プレースに置いた物でも同じ）",
		function(stageArg)
			local stageId, erabenai = shiroStageOf(stageArg)
			if not stageId then
				return HttpService:JSONEncode({ aru = false, riyu = erabenai })
			end
			local hyo = shiroHyoOf(stageId)
			local stage = Stages.get(stageId)
			local stages = workspace:FindFirstChild(Mejirushi.STAGES)
			local kukaku = if stage and stages then stages:FindFirstChild(stage.kukaku) else nil
			local shiro = if kukaku and hyo then kukaku:FindFirstChild(hyo.FOLDER) else nil
			if not shiro or not hyo then
				return HttpService:JSONEncode({ aru = false, stage = stageId })
			end
			local buhin, atari, hi = 0, 0, 0
			for _, descendant in shiro:GetDescendants() do
				if descendant:IsA("BasePart") then
					buhin += 1
					if
						descendant.CanCollide
						or descendant.CanTouch
						or descendant.CanQuery
						or not descendant.Anchored
					then
						atari += 1
					end
				elseif descendant:IsA("Fire") then
					hi += 1
				end
			end
			return HttpService:JSONEncode({
				aru = true,
				stage = stageId,
				han = shiro:GetAttribute(hyo.MARK),
				buhin = buhin,
				matomari = #shiro:GetChildren(),
				atari = atari,
				hi = hi,
			})
		end
	)
	DebugCommand.register(
		"DumpKukaku",
		"[区画名]",
		"区画の範囲と出撃地点を JSON で返す（区画名を省くと、ロビーと区画の一覧）",
		function(name)
			if name ~= nil then
				if type(name) == "string" and kariNashi[name] then
					return HttpService:JSONEncode(describe(name))
				end
				if type(name) ~= "string" or not KukakuService.get(name) then
					return `区画 {tostring(name)} が Workspace.{Mejirushi.STAGES} に無い（警告を出した）`
				end
				return HttpService:JSONEncode(describe(name))
			end
			local stages = workspace:FindFirstChild(Mejirushi.STAGES)
			local names = {}
			for _, child in if stages then stages:GetChildren() else {} do
				table.insert(names, child.Name)
			end
			table.sort(names)
			local lobby = KukakuService.lobbySpawn()
			return HttpService:JSONEncode({
				lobby = if lobby
					then { math.round(lobby.Position.X), math.round(lobby.Position.Y), math.round(lobby.Position.Z) }
					else nil,
				kukaku = names,
			})
		end
	)
end

function KukakuService.start()
	local made = KukakuService.tsukuruKariKukaku()
	if #made > 0 then
		print(`[Kukaku] 灰箱の区画を作った（{table.concat(made, "、")}）`)
	end
	-- 灰箱の区画を作ったステージのうち、定義に城の見た目の欄があるものに、城の見た目を重ねる（ステージ ID の順）
	local shiroStages = {}
	for _, stageId in kariKukaku do
		if shiroHyoOf(stageId) then
			table.insert(shiroStages, stageId)
		end
	end
	table.sort(shiroStages)
	for _, stageId in shiroStages do
		local hyo = shiroHyoOf(stageId) :: ShiroHyo.Hyo
		local shiroKazu = KukakuService.tsukuruShiro(stageId)
		if shiroKazu > 0 then
			print(`[Kukaku] {stageId} の城の見た目を置いた（版 {hyo.VERSION}、部品 {shiroKazu}）`)
		end
	end
	local nashi = {}
	for name in kariNashi do
		table.insert(nashi, name)
	end
	if #nashi > 0 then
		table.sort(nashi)
		print(
			`[Kukaku] 灰箱の区画を作らなかった（{table.concat(nashi, "、")}。開発確認用の欄を出していないサーバー）`
		)
	end
	for _, instance in CollectionService:GetTagged(Mejirushi.TAG) do
		hide(instance)
	end
	-- 窓口のコマンドがテストプレイ中に作る目印も透明にする
	CollectionService:GetInstanceAddedSignal(Mejirushi.TAG):Connect(hide)
	registerDebugCommands()
	KukakuService.validate()
end

return KukakuService
