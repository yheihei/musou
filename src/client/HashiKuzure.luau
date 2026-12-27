--!strict
-- 橋が爆ぜて落ちる見せ場の絵と音（#674）。導火線の火 → 橋脚 3 か所の爆発 → 真ん中から折れて落ちる → 水柱と波紋 → 黒い煙。
-- 秒・大きさ・数は Config.luau の HashiOchi 節の Miseba。カメラは HashiMiseba、落ちた後の残骸は HashiZangai。
--
-- - 部品・札・粒の元は、爆ぜる前の予兆の間に少しずつ作り（ArashiDogu.kumu）、出す時は置く・見せるだけにする。火球・煙・しぶきは札で
--   出す（画質の設定が低くても大きい形が残る）。札の絵は初めて見せてから約 0.3 秒は白く抜けるので、予兆の間にほぼ透明で置いておく
-- - 橋は、今ある部品をこの画面の中だけで動かす（写しを作らない。サーバーは Kakusu 秒で透明にする）。爆発の近くの欄干は外へ跳ねて回り、
--   残りは両岸の端を軸に真ん中から折れて沈む。戻す時は tomeru
-- - 窓口の MisebaHashi（utsushi が true）は写しを動かし、本物の橋は間だけ隠す
-- - 重さを workspace.HashiOchiEnshutsu の Attribute に書く: SaidaiMs は 1 コマの処理の最大（ミリ秒）、SaidaiT はその時刻（爆ぜてからの
--   秒）、Buhin はここで作った部品の数、Ugokasu は動かした橋の部品の数

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local ArashiDogu = require(script.Parent.ArashiDogu)
local GamenIro = require(script.Parent.GamenIro)
local Hibashira = require(script.Parent.Hibashira)
local KataKazari = require(script.Parent.KataKazari)
local MisebaCamera = require(script.Parent.MisebaCamera)
local MisebaMa = require(script.Parent.MisebaMa)
local WazaEgakuDogu = require(script.Parent.WazaEgakuDogu)

local HashiKuzure = {}

HashiKuzure.FOLDER = "HashiOchiEnshutsu"

local UP = Vector3.yAxis
-- 作る仕事を始める、導火線の火より前の秒と、作り終えるまでの秒
local JUNBI = 0.5
local KUMU_BYO = 1.3
-- 札を見せる前に、ほぼ透明で置いておく時の透明度
local MACHI_TOUMEI = 0.97
-- 飛ぶ板の色（橋の板と同じ茶の濃淡）
local ITA_IRO = { Color3.fromRGB(112, 82, 54), Color3.fromRGB(96, 68, 44), Color3.fromRGB(132, 98, 62) }
local SENKO_IRO = Color3.fromRGB(255, 232, 184)
local HIKARI_BYO = 0.03

-- 外へ跳ねて回る物
type Tobu = {
	part: BasePart,
	moto: CFrame,
	hayasa: Vector3,
	jiku: Vector3,
	mawari: number,
	okure: number,
	-- 飛び始めるまで隠しておくか（新しく作った板）
	kakushi: boolean,
	owatta: boolean,
}
-- 橋と一緒に折れて沈む物。chou は軸（岸の端）、muki は軸から橋の真ん中への向き
type Oreru = {
	part: BasePart,
	moto: CFrame,
	chou: Vector3,
	muki: Vector3,
	okure: number,
	jiku: Vector3,
	mawari: number,
}
-- この画面で動かしている本物の部品の、元の位置（落ちた後に窓口で写しを作る時も、元の位置から始める）
local ugokashita: { [BasePart]: CFrame } = {}

type Fuda = { fuda: ArashiDogu.Fuda, ichi: Vector3, okure: number, kaku: number, mawari: number }

export type Enshutsu = {
	-- 絵を片付け、動かした橋を元へ戻す。何度呼んでもよい
	tomeru: () -> (),
}

local function rgb(list: { number }): Color3
	return Color3.fromRGB(list[1], list[2], list[3])
end

-- 確認用の値も書く、演出の入れ物
function HashiKuzure.folderOf(): Folder
	local found = workspace:FindFirstChild(HashiKuzure.FOLDER)
	if found and found:IsA("Folder") then
		return found
	end
	local created = Instance.new("Folder")
	created.Name = HashiKuzure.FOLDER
	created.Parent = workspace
	return created
end

local function buhin(oya: Instance, size: Vector3, color: Color3, material: Enum.Material, toumei: number): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Size = size
	part.Color = color
	part.Material = material
	part.Transparency = toumei
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = oya
	return part
end

-- 橋の真ん中（橋の面の高さ）で向こう岸を向く枠。枠の中の点は (横, 上, -向こう岸へ)
function HashiKuzure.wakuOf(model: Model, basho: CFrame): CFrame
	local naka = model:GetBoundingBox().Position
	return CFrame.lookAlong(Vector3.new(naka.X, basho.Position.Y, naka.Z), basho.LookVector)
end

local function tenOf(waku: CFrame, yoko: number, ue: number, naga: number): Vector3
	return waku:PointToWorldSpace(Vector3.new(yoko, ue, -naga))
end

-- 見せ場を始める。at は爆ぜる時刻（サーバーの時計）、basho は橋の口の CFrame、utsushi は橋の写しを動かすか
function HashiKuzure.hajimeru(model: Model, basho: CFrame, at: number, utsushi: boolean): Enshutsu
	local def = Config.HashiOchi.Miseba
	local dogu = WazaEgakuDogu.dogu
	local ran = Random.new(674)
	local waku = HashiKuzure.wakuOf(model, basho)
	local suimenY = waku.Position.Y + def.Suimen
	-- 爆ぜる瞬間の、この端末の時計の時刻
	local zero = os.clock() + (at - workspace:GetServerTimeNow())
	local oya = Instance.new("Folder")
	oya.Name = "Kai"
	oya.Parent = HashiKuzure.folderOf()
	local owatta = false
	local connection: RBXScriptConnection? = nil

	local tobu: { Tobu } = {}
	local oreru: { Oreru } = {}
	local honmono: { { part: BasePart, moto: CFrame } } = {}
	local hinotama: { Fuda } = {}
	local kemuri: { Fuda } = {}
	local shibuki: { Fuda } = {}
	local hamon: { { wa: KataKazari.Wa, ichi: Vector3, okure: number } } = {}
	local hibana: { ParticleEmitter } = {}
	local akari: { PointLight } = {}
	local hi: { { tama: Part, suji: Part, tsubu: ParticleEmitter, yoko: number } } = {}
	local tsukutta = 0

	local dai = buhin(oya, Vector3.one * 0.2, SENKO_IRO, Enum.Material.SmoothPlastic, 1)
	dai.CFrame = CFrame.new(waku.Position)

	-- 橋の部品を、跳ねる物と折れて沈む物に分ける
	local hanbun = 1
	local function wakeru(part: BasePart, moto: CFrame)
		local ichi = waku:PointToObjectSpace(moto.Position)
		local naga = -ichi.Z
		local chikai: typeof(def.Bakuhatsu[1])? = nil
		local kyori = math.huge
		for _, item in def.Bakuhatsu do
			if math.abs(naga - item.Naga) < kyori then
				chikai, kyori = item, math.abs(naga - item.Naga)
			end
		end
		local h = def.Haneru
		-- 橋の面より上で、橋の端に立つ物（欄干）
		if chikai and kyori <= h.Rankan and ichi.Y > 0 and math.abs(ichi.X) > part.Size.X then
			local gawa = math.sign(ichi.X)
			table.insert(tobu, {
				part = part,
				moto = moto,
				hayasa = waku:VectorToWorldSpace(
					Vector3.new(
						gawa * ran:NextNumber(h.Yoko[1], h.Yoko[2]),
						ran:NextNumber(h.Ue[1], h.Ue[2]) * 0.85,
						-ran:NextNumber(-h.Naga, h.Naga)
					)
				),
				jiku = ran:NextUnitVector(),
				mawari = ran:NextNumber(0.5, 1) * h.Mawari,
				okure = chikai.Okure + kyori / h.Rankan * 0.08,
				kakushi = false,
				owatta = false,
			})
			return
		end
		local gawa = if naga >= 0 then 1 else -1
		table.insert(oreru, {
			part = part,
			moto = moto,
			chou = tenOf(waku, 0, 0, gawa * hanbun),
			muki = waku:VectorToWorldSpace(Vector3.new(0, 0, gawa)),
			okure = def.Oreru.Hajime + math.abs(naga) / hanbun * 0.45 + ran:NextNumber(0, 0.25),
			jiku = ran:NextUnitVector(),
			mawari = ran:NextNumber(0.2, 1),
		})
	end

	-- 予兆の間に少しずつ作る物
	local shigoto: { () -> () } = {}
	for _, yoko in def.Hi.Suji do
		table.insert(shigoto, function()
			local h = def.Hi
			local tama = buhin(oya, Vector3.one * h.Tama, rgb(h.Iro), Enum.Material.Neon, 1)
			tama.Shape = Enum.PartType.Ball
			local light = Instance.new("PointLight")
			light.Color = rgb(h.Iro)
			light.Range = 22
			light.Brightness = 4
			light.Parent = tama
			local suji = buhin(oya, Vector3.new(h.Futosa, 0.12, 1), rgb(h.Kogeta), Enum.Material.Neon, 1)
			local tsubu = ArashiDogu.tsubu(tama, {
				Rate = h.Rate,
				Color = ColorSequence.new(Color3.fromRGB(255, 244, 196), rgb(h.Kogeta)),
				Size = NumberSequence.new(h.Okisa, 0),
				Lifetime = NumberRange.new(0.25, 0.7),
				Speed = NumberRange.new(8, 24),
				SpreadAngle = Vector2.new(75, 75),
				Acceleration = Vector3.new(0, -40, 0),
				LightEmission = 1,
				Texture = "rbxasset://textures/particles/sparkles_main.dds",
			})
			table.insert(hi, { tama = tama, suji = suji, tsubu = tsubu, yoko = yoko })
			tsukutta += 2
		end)
	end
	for index, item in def.Bakuhatsu do
		local shin = tenOf(waku, 0, 0, item.Naga)
		table.insert(shigoto, function()
			local basho1 = Instance.new("Attachment")
			basho1.Parent = dai
			basho1.WorldPosition = shin + UP * 2
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(255, 176, 88)
			light.Range = 60
			light.Brightness = 0
			light.Parent = basho1
			akari[index] = light
			hibana[index] = ArashiDogu.tsubu(basho1, {
				Rate = 0,
				Color = ColorSequence.new(Color3.fromRGB(255, 238, 180), Color3.fromRGB(255, 92, 24)),
				Size = NumberSequence.new(1.5, 0),
				Lifetime = NumberRange.new(0.6, 1.4),
				Speed = NumberRange.new(30, 80),
				SpreadAngle = Vector2.new(80, 80),
				Acceleration = Vector3.new(0, -60, 0),
				Drag = 1,
				LightEmission = 1,
				Texture = "rbxasset://textures/particles/sparkles_main.dds",
			})
		end)
		for ban = 1, def.Hinotama.Kazu do
			table.insert(shigoto, function()
				local c = def.Hinotama.Chiru
				table.insert(hinotama, {
					fuda = ArashiDogu.fuda(dai, ArashiDogu.BAKUHATSU, ban + index, Color3.new(1, 1, 1)),
					ichi = shin + waku:VectorToWorldSpace(
						Vector3.new(
							(ban - (def.Hinotama.Kazu + 1) / 2) * c,
							ran:NextNumber(2, 7),
							ran:NextNumber(-4, 4)
						)
					),
					okure = item.Okure + (ban - 1) * 0.03,
					kaku = ran:NextNumber(0, 360),
					mawari = ran:NextNumber(-60, 60),
				})
			end)
		end
		for ban = 1, def.Kemuri.Kazu do
			table.insert(shigoto, function()
				local c = def.Kemuri.Chiru
				table.insert(kemuri, {
					fuda = ArashiDogu.fuda(dai, ArashiDogu.BAKUEN, ban + index * 2, rgb(def.Kemuri.Iro)),
					ichi = shin
						+ waku:VectorToWorldSpace(
							Vector3.new(
								(ban - (def.Kemuri.Kazu + 1) / 2) * c,
								ran:NextNumber(4, 10),
								ran:NextNumber(-5, 5)
							)
						),
					okure = item.Okure + def.Kemuri.Okure + (ban - 1) * 0.05,
					kaku = ran:NextNumber(0, 360),
					mawari = ran:NextNumber(-26, 26),
				})
			end)
		end
		table.insert(shigoto, function()
			local okure = item.Okure + def.Mizu.Okure
			local minamo = Vector3.new(shin.X, suimenY, shin.Z)
			table.insert(shibuki, {
				fuda = ArashiDogu.fuda(dai, ArashiDogu.DOKU_SHIBUKI, index, rgb(def.Mizu.Iro)),
				ichi = minamo,
				okure = okure,
				kaku = ran:NextNumber(-20, 20),
				mawari = 0,
			})
			local wa = KataKazari.wa(dogu, def.Mizu.HamonHaba, KataKazari.E.KASURE, rgb(def.Mizu.Iro), 0.1, true)
			wa.dai.Parent = oya
			table.insert(hamon, { wa = wa, ichi = minamo + UP * 0.25, okure = okure })
			tsukutta += 1
		end)
		for ban = 1, def.Haneru.Kazu do
			table.insert(shigoto, function()
				local h = def.Haneru
				local size = Vector3.new(h.Ookisa[2], h.Ookisa[1], h.Ookisa[3] * ran:NextNumber(0.55, 1))
				local part = buhin(oya, size, ITA_IRO[ban % #ITA_IRO + 1], Enum.Material.WoodPlanks, 1)
				local gawa = if ban % 2 == 0 then 1 else -1
				table.insert(tobu, {
					part = part,
					moto = CFrame.new(tenOf(waku, gawa * ran:NextNumber(3, 19), 1, item.Naga + ran:NextNumber(-6, 6)))
						* CFrame.Angles(0, ran:NextNumber(0, math.pi), 0),
					hayasa = waku:VectorToWorldSpace(
						Vector3.new(
							gawa * ran:NextNumber(h.Yoko[1], h.Yoko[2]),
							ran:NextNumber(h.Ue[1], h.Ue[2]),
							-ran:NextNumber(-h.Naga, h.Naga)
						)
					),
					jiku = ran:NextUnitVector(),
					mawari = ran:NextNumber(0.6, 1) * h.Mawari,
					okure = item.Okure,
					kakushi = true,
					owatta = false,
				})
				tsukutta += 1
			end)
		end
	end
	local _, ookisa = model:GetBoundingBox()
	hanbun = math.max(math.abs(waku.LookVector.X) * ookisa.X + math.abs(waku.LookVector.Z) * ookisa.Z, 2) / 2
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and not table.find(def.Nokosu, item.Name) then
			local moto = ugokashita[item] or item.CFrame
			if not ugokashita[item] then
				table.insert(honmono, { part = item, moto = moto })
			end
			if utsushi then
				table.insert(shigoto, function()
					local utsusu = item:Clone()
					utsusu.CanCollide = false
					utsusu.CanQuery = false
					utsusu.CanTouch = false
					utsusu.Transparency = 0
					utsusu.LocalTransparencyModifier = 1
					utsusu.Parent = oya
					tsukutta += 1
					wakeru(utsusu, moto)
				end)
			else
				ugokashita[item] = moto
				wakeru(item, moto)
			end
		end
	end

	-- 本物の橋を元へ戻す（写しを動かした時は、隠したのを戻すだけ）
	local function hashiWoModosu()
		for _, item in honmono do
			if not utsushi then
				ugokashita[item.part] = nil
				if item.part.Parent then
					item.part.CFrame = item.moto
				end
			end
			item.part.LocalTransparencyModifier = 0
		end
		table.clear(honmono)
	end
	local function setsudan()
		if connection then
			connection:Disconnect()
			connection = nil
		end
	end
	local function tomeru()
		if owatta then
			return
		end
		owatta = true
		setsudan()
		hashiWoModosu()
		oya:Destroy()
	end

	local kumu = ArashiDogu.kumu(shigoto, math.clamp(zero - os.clock() - 0.2, 0, KUMU_BYO))
	local hajime = os.clock()
	local narashita, hajiketa = 0, 0
	local bareta, kakushita, mizuTatta = false, false, false
	local saidai = 0
	local saki = (basho.Position - waku.Position):Dot(waku.LookVector) - Config.HashiOchi.Tome.Atsusa / 2
	local owari = def.Bakuhatsu[#def.Bakuhatsu].Okure + def.Kemuri.Kieru + 0.4
	local parts: { BasePart } = {}
	local cframes: { CFrame } = {}

	-- 導火線の火
	local function hiWoSusumeru(t: number)
		local h = def.Hi
		local wariai = math.clamp((t + h.Mae) / (h.Mae - h.Owari), 0, 1)
		local mieru = t >= -h.Mae and t < 0
		local saigo = def.Bakuhatsu[#def.Bakuhatsu].Naga
		local naga = saki + (saigo - saki) * wariai
		for index, item in hi do
			item.tsubu.Enabled = mieru and wariai < 1
			item.tama.Transparency = if mieru and wariai < 1 then 0 else 1
			item.suji.Transparency = if mieru then 0.15 else 1
			local light = item.tama:FindFirstChildOfClass("PointLight")
			if light then
				light.Enabled = mieru
			end
			if mieru then
				-- 火の玉はゆらいで大きさが変わり、左右の筋は少しずれて走る
				local yura = 1 + 0.25 * math.sin(t * 43 + index * 2)
				item.tama.Size = Vector3.one * h.Tama * yura
				item.tama.CFrame = CFrame.new(tenOf(waku, item.yoko, h.Uki + h.Tama / 2, naga))
				local nagasa = math.max(saki - naga, 0.1)
				item.suji.Size = Vector3.new(h.Futosa, 0.12, nagasa)
				item.suji.CFrame = waku * CFrame.new(item.yoko, h.Uki / 2, -(naga + nagasa / 2))
			end
		end
	end

	local function hashiWoUgokasu(t: number)
		table.clear(parts)
		table.clear(cframes)
		local h, o = def.Haneru, def.Oreru
		for _, item in tobu do
			local u = t - item.okure
			if u < 0 or item.owatta or not item.part.Parent then
				continue
			end
			if item.kakushi then
				item.kakushi = false
				item.part.Transparency = 0
			end
			local ichi = item.moto.Position + item.hayasa * u - UP * (0.5 * h.Omosa * u * u)
			if ichi.Y < suimenY - 4 then
				item.owatta = true
				item.part.LocalTransparencyModifier = 1
				continue
			end
			table.insert(parts, item.part)
			table.insert(
				cframes,
				CFrame.new(ichi) * CFrame.fromAxisAngle(item.jiku, item.mawari * u) * item.moto.Rotation
			)
		end
		if t >= o.Hajime and not kakushita then
			local e = math.clamp((t - o.Hajime) / o.Byo, 0, 1)
			local kaku = math.rad(o.Kakudo) * e * e
			local shizumu = math.max(t - o.Hajime - o.Byo, 0)
			for _, item in oreru do
				if not item.part.Parent then
					continue
				end
				local k = math.max(t - item.okure, 0)
				local ore = CFrame.new(item.chou)
					* CFrame.fromAxisAngle(item.muki:Cross(UP), -kaku)
					* CFrame.new(-item.chou)
					* item.moto
				table.insert(parts, item.part)
				table.insert(
					cframes,
					CFrame.new(ore.Position - UP * (0.5 * o.Omosa * (shizumu * shizumu + 0.25 * k * k)))
						* CFrame.fromAxisAngle(item.jiku, item.mawari * k * 0.6)
						* ore.Rotation
				)
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
		end
		if t >= def.Kakusu and not kakushita then
			kakushita = true
			for _, item in oreru do
				item.part.LocalTransparencyModifier = 1
			end
			for _, item in tobu do
				item.part.LocalTransparencyModifier = 1
			end
		end
	end

	local function fudaWoUgokasu(t: number)
		local h, k, m = def.Hinotama, def.Kemuri, def.Mizu
		for _, item in hinotama do
			local u = t - item.okure
			if u < 0 then
				ArashiDogu.fudaWoOku(dogu, item.fuda, item.ichi, 2, MACHI_TOUMEI, item.kaku, true)
			elseif u < h.Kieru + 0.1 then
				local e = 1 - (1 - math.clamp(u / h.Nobiru, 0, 1)) ^ 3
				local okisa = h.Okisa[1] + (h.Okisa[2] - h.Okisa[1]) * e
				local toumei = math.clamp((u - h.Nobiru) / (h.Kieru - h.Nobiru), 0, 1) ^ 1.4
				local ichi = item.ichi + UP * (u * 9)
				ArashiDogu.fudaWoOku(dogu, item.fuda, ichi, okisa, toumei, item.kaku + item.mawari * u, true)
			end
		end
		for _, item in kemuri do
			local u = t - item.okure
			if u < 0 then
				ArashiDogu.fudaWoOku(dogu, item.fuda, item.ichi, 2, MACHI_TOUMEI, item.kaku, true)
			elseif u < k.Kieru + 0.1 then
				local e = 1 - (1 - math.clamp(u / k.Nobiru, 0, 1)) ^ 2
				local okisa = k.Okisa[1] + (k.Okisa[2] - k.Okisa[1]) * e
				local toumei = 0.06 + 0.94 * math.clamp((u - k.Usureru) / (k.Kieru - k.Usureru), 0, 1)
				local ichi = item.ichi + UP * (k.Agaru * math.clamp(u / k.Kieru, 0, 1) ^ 0.7)
				ArashiDogu.fudaWoOku(dogu, item.fuda, ichi, okisa, toumei, item.kaku + item.mawari * u, true)
			end
		end
		for _, item in shibuki do
			local u = t - item.okure
			if u < 0 then
				ArashiDogu.fudaWoOku(dogu, item.fuda, item.ichi, 2, MACHI_TOUMEI, item.kaku, true)
			elseif u < 1.2 then
				local e = 1 - (1 - math.clamp(u / 0.35, 0, 1)) ^ 2
				local ichi = item.ichi + UP * (m.Shibuki * 0.4 * math.sin(math.clamp(u / 1.1, 0, 1) * math.pi))
				local toumei = 0.1 + 0.9 * math.clamp((u - 0.45) / 0.65, 0, 1)
				ArashiDogu.fudaWoOku(dogu, item.fuda, ichi, m.Shibuki * (0.35 + 0.65 * e), toumei, item.kaku, true)
			end
		end
		for _, item in hamon do
			local u = (t - item.okure) / m.HamonByo
			if u >= 0 and u <= 1.05 then
				local e = 1 - (1 - math.clamp(u, 0, 1)) ^ 2
				KataKazari.waWoOku(item.wa, CFrame.new(item.ichi), m.Hamon[1] + (m.Hamon[2] - m.Hamon[1]) * e)
				KataKazari.waWoMiseru(item.wa, 0.25 + 0.75 * math.clamp(u, 0, 1))
			end
		end
	end

	local function hajikeru(t: number)
		while hajiketa < #def.Bakuhatsu and t >= def.Bakuhatsu[hajiketa + 1].Okure do
			hajiketa += 1
			local item = def.Bakuhatsu[hajiketa]
			local shin = tenOf(waku, 0, 4, item.Naga)
			GamenIro.hikari(`HashiOchi{hajiketa}`, item.Hikari, HIKARI_BYO)
			MisebaCamera.yurasu(item.Yure)
			KataKazari.senko(dogu, shin, SENKO_IRO, 46, 0.22, -4, KataKazari.E.SHOGEKI)
			tsukutta += 1
			if hibana[hajiketa] then
				hibana[hajiketa]:Emit(def.Hibana)
			end
		end
		for index, light in akari do
			local u = t - def.Bakuhatsu[index].Okure
			light.Brightness = if u >= 0 and u < 0.6 then 9 * (1 - u / 0.6) ^ 2 else 0
		end
	end

	local function otoWoNarasu(t: number)
		while narashita < #def.Oto and t >= def.Oto[narashita + 1].Okure do
			narashita += 1
			local item = def.Oto[narashita]
			-- 遅れて始めた時に、過ぎた音をまとめて鳴らさない
			if t - item.Okure > 0.3 then
				continue
			end
			-- 見せ場の間は、カメラのすぐ前で鳴らして距離で小さくしない（手元へ戻ると遠くなり、残響が短くなる）
			local camera = workspace.CurrentCamera
			local ichi = if MisebaMa.isChu() and camera
				then camera.CFrame:PointToWorldSpace(Vector3.new(0, 0, -6))
				else tenOf(waku, 0, 2, 0)
			SoundPlayer.playAt(item.Na, ichi, item.Onryo)
		end
	end

	local function step()
		local t = os.clock() - zero
		if t > owari then
			-- 本物の橋は動かしたまま隠しておき、戻す時に tomeru が元へ戻す。作った物は数コマに分けて消す
			setsudan()
			if utsushi then
				hashiWoModosu()
			end
			local list = dai:GetChildren()
			for _, child in oya:GetChildren() do
				table.insert(list, child)
			end
			ArashiDogu.katazukeru(dogu, list)
			return
		end
		kumu(os.clock() - hajime)
		otoWoNarasu(t)
		hiWoSusumeru(t)
		if t >= 0 and not bareta then
			bareta = true
			if utsushi then
				for _, item in honmono do
					item.part.LocalTransparencyModifier = 1
				end
				for _, item in oreru do
					item.part.LocalTransparencyModifier = 0
				end
				for _, item in tobu do
					item.part.LocalTransparencyModifier = 0
				end
			end
		end
		if t >= -0.3 and not mizuTatta then
			mizuTatta = true
			local hashira: { Hibashira.Hashira } = {}
			for _, item in def.Bakuhatsu do
				local ichi = tenOf(waku, 0, def.Suimen, item.Naga)
				table.insert(hashira, {
					ichi = ichi,
					futosa = def.Mizu.Futosa,
					takasa = def.Mizu.Takasa,
					okure = item.Okure + def.Mizu.Okure - t,
				})
			end
			Hibashira.tateru(dogu, rgb(def.Mizu.Iro), Color3.new(1, 1, 1), def.Mizu.Nokori, hashira, false)
			tsukutta += #hashira * 2
		end
		hajikeru(t)
		if t >= 0 then
			hashiWoUgokasu(t)
		end
		if t >= -1.2 then
			fudaWoUgokasu(t)
		end
	end

	local folder = HashiKuzure.folderOf()
	connection = RunService.Heartbeat:Connect(function()
		local kara = os.clock()
		local ok, err = pcall(step)
		local ms = (os.clock() - kara) * 1000
		if not ok then
			warn(`[HashiKuzure] 橋が落ちる絵を続けられなかった: {err}`)
			setsudan()
			oya:ClearAllChildren()
			if utsushi then
				hashiWoModosu()
			end
			return
		end
		if ms > saidai then
			saidai = ms
			folder:SetAttribute("SaidaiMs", math.round(ms * 100) / 100)
			folder:SetAttribute("SaidaiT", math.round((kara - zero) * 100) / 100)
		end
		folder:SetAttribute("Buhin", tsukutta)
		folder:SetAttribute("Ugokasu", #oreru + #tobu)
	end)
	return { tomeru = tomeru }
end

-- 爆ぜる何秒前に hajimeru を呼ぶか
function HashiKuzure.maeOf(): number
	return Config.HashiOchi.Miseba.Hi.Mae + JUNBI
end

return HashiKuzure
