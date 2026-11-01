--!strict
-- 命中の飛び散る火花（#49 の PM判断 2026-11-01 08:58。本人「敵に攻撃を与えた時の、線みたいなのが不自然」「光るのはいい」）。
-- 命中の線の版が Tobichiri のとき（workspace の Attribute の HibanaKata。HibanaHade.kataOf）、サーバー（Combat/Vfx）が出す命中の
-- 火花の Model（Hibana）と C4 の煙玉の Model（Kemuri）の Attribute の Tobichiri（Config の HibanaHade.Tobichiri の種類）・Ichi（芯の
-- 位置）・Muki（攻撃の向き）を読み、自分の画面で、外へ減速しながら飛んで細りながら消える短い火花を出す。見た目だけで、判定と命中は
-- サーバーが決める。新しい Remote は使わない。
--
-- - 火花は1本ずつ、カメラへ向けた Beam（先の幅 Futosa から後ろの端で幅 0 の尖った線。先が明るく後ろが透明）で、先の端と後ろの端の
--   Attachment を Heartbeat で動かす（HibanaHade.tobichiriOf）。向きは攻撃の向きを Kijun 度回した向き（当たりは 180 で攻撃元の
--   側へ跳ね返す）から左右 Hiraki 度・上へ AgeShita〜AgeUe 度の乱れた向き（HibanaHade.tobichiriMukiOf）、飛ぶ距離は KyoriMijikai〜KyoriNagai、秒は Nokori の 0.8〜1.2 倍で、1本ずつ乱数で決める
--   （等間隔に並べない）
-- - Attachment は workspace.Terrain に置き、Heartbeat が止まっても消えるよう Debris にも渡す
-- - 確かめる用に、workspace の Folder の HibanaTobichiri（自分の画面にだけある）の Attribute に、出した火花の Model の数（Kaisu）と
--   火花の本数（Hon）と、最後の種類（Shurui）を書く

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local HibanaHade = require(ReplicatedStorage.Shared.HibanaHade)

local HibanaController = {}

-- 火花を書くサーバーの Model の名前（Combat/Vfx の HIBANA_NAME・KEMURI_NAME）と、数を書く Folder の名前
local MOTO_NAMES = { Hibana = true, Kemuri = true }
local FOLDER_NAME = "HibanaTobichiri"
-- 火花の秒を乱す幅（Nokori の倍率）と、Heartbeat が止まったときに消すまでの余り（秒）
local NOKORI_MIN = 0.8
local NOKORI_MAX = 1.2
local DEBRIS_AMARI = 0.2

type Hi = {
	saki: Attachment,
	ato: Attachment,
	beam: Beam,
	ichi: Vector3,
	muki: Vector3,
	kyori: number,
	nokori: number,
	hajime: number,
	def: Config.TobichiriDef,
}

local random = Random.new()
local hi: { Hi } = {}
local folder: Folder? = nil
local kaisu, hon = 0, 0

local function folderOf(): Folder
	local current = folder
	if current and current.Parent then
		return current
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created:SetAttribute("Kaisu", kaisu)
	created:SetAttribute("Hon", hon)
	created.Parent = workspace
	folder = created
	return created
end

-- 火花1本の先の端・後ろの端・幅・透明度を、飛ばしてからの秒 t に合わせる
local function place(item: Hi, t: number)
	local saki, ato, futosa, toumei = HibanaHade.tobichiriOf(item.def, t / item.nokori)
	item.saki.WorldPosition = item.ichi + item.muki * (item.kyori * saki)
	item.ato.WorldPosition = item.ichi + item.muki * (item.kyori * ato)
	item.beam.Width0 = futosa
	item.beam.Transparency = NumberSequence.new(toumei, math.min(1, toumei + 0.6))
end

-- 種類 def の火花を、位置 ichi から攻撃の向き muki へ飛ばす
local function tobasu(def: Config.TobichiriDef, ichi: Vector3, muki: Vector3)
	local now = os.clock()
	local iro = Color3.fromRGB(def.Iro[1], def.Iro[2], def.Iro[3])
	for _ = 1, def.Kazu do
		local yaw = def.Kijun + random:NextNumber(-def.Hiraki, def.Hiraki)
		local age = random:NextNumber(def.AgeShita, def.AgeUe)
		local nokori = def.Nokori * random:NextNumber(NOKORI_MIN, NOKORI_MAX)
		local saki = Instance.new("Attachment")
		saki.Name = "TobichiriSaki"
		local ato = Instance.new("Attachment")
		ato.Name = "TobichiriAto"
		local beam = Instance.new("Beam")
		beam.Attachment0 = saki
		beam.Attachment1 = ato
		beam.FaceCamera = true
		beam.Segments = 1
		beam.Width1 = 0
		beam.Color = ColorSequence.new(iro)
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Parent = saki
		local item: Hi = {
			saki = saki,
			ato = ato,
			beam = beam,
			ichi = ichi,
			muki = HibanaHade.tobichiriMukiOf(muki, yaw, age),
			kyori = random:NextNumber(def.KyoriMijikai, def.KyoriNagai),
			nokori = nokori,
			hajime = now,
			def = def,
		}
		place(item, 0)
		saki.Parent = workspace.Terrain
		ato.Parent = workspace.Terrain
		Debris:AddItem(saki, nokori + DEBRIS_AMARI)
		Debris:AddItem(ato, nokori + DEBRIS_AMARI)
		table.insert(hi, item)
	end
	hon += def.Kazu
end

local function onAdded(child: Instance)
	if not MOTO_NAMES[child.Name] or not child:IsA("Model") then
		return
	end
	local shurui = child:GetAttribute("Tobichiri")
	local ichi = child:GetAttribute("Ichi")
	local muki = child:GetAttribute("Muki")
	if type(shurui) ~= "string" or typeof(ichi) ~= "Vector3" or typeof(muki) ~= "Vector3" then
		return
	end
	local def = (Config.HibanaHade.Tobichiri :: any)[shurui] :: Config.TobichiriDef?
	if not def then
		return
	end
	tobasu(def, ichi :: Vector3, muki :: Vector3)
	kaisu += 1
	local current = folderOf()
	current:SetAttribute("Hon", hon)
	current:SetAttribute("Shurui", shurui)
	current:SetAttribute("Kaisu", kaisu)
end

local function update()
	if #hi == 0 then
		return
	end
	local now = os.clock()
	local nokori: { Hi } = {}
	for _, item in hi do
		local t = now - item.hajime
		if t >= item.nokori or item.saki.Parent == nil then
			item.saki:Destroy()
			item.ato:Destroy()
		else
			place(item, t)
			table.insert(nokori, item)
		end
	end
	hi = nokori
end

function HibanaController.start()
	folderOf()
	workspace.ChildAdded:Connect(onAdded)
	RunService.Heartbeat:Connect(update)
end

return HibanaController
