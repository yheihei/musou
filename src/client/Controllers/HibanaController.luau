--!strict
-- 命中の印（#632）。サーバー（Combat/Vfx の shirushi）が置く空の Model（Hibana = 命中・Kemuri = C4 の煙玉・Funbari = 上忍と首領の
-- 踏ん張り・TekiGuard = 敵のガード・Hajiku = 倒せない強敵が当たりを弾いた火花 #673）の Attribute の種類 Hamon（Config の HibanaHade.Hamon）・位置 Ichi・飛沫の跳ねる向き Muki・
-- 攻め手の武器種 Bukishu を読み、自分の画面で、カメラへ向けた筆の飛沫と筆の輪を広げて消す。見た目だけで、判定と命中は
-- サーバーが決める。新しい Remote は使わない。
--
-- - 前は光る玉と細い円の線で、武器の筆の軌跡（#629）と絵柄が合わなかった。棒の線は出さない（#49。本人「線みたいなのが
--   不自然」「光るのはいい」）
-- - 色は、攻め手の武器種の軌跡の色（WazaMitame.Bukishu の Iro と Iro2）。出た瞬間は白く光り、鮮やかな方の色になって消える。
--   下には暗い方の色を濃くして敷く（当たった体は白く光るので、濃い縁が無いと白い体の上で飛沫が見えない）
-- - 飛沫の長い跳ねは、攻め手から遠ざかる向き（画面の上での向き）へ向ける。横を薙げば左右へ、前を斬れば奥へ飛ぶ
-- - 止め（手応え）の間も広がり続ける。AlwaysOnTop にせず、体の向こうの印は体に隠れる
-- - カメラから見てプレイヤー（カメラの Focus）より手前の印は、プレイヤーの所に出したときの画面の大きさまで縮める
--   （HibanaHade.hamonChikaOf。手前の敵の印が画面を横切らないように）
-- - 台の Attachment は workspace.Terrain に置き、Heartbeat が止まっても消えるよう Debris にも渡す
-- - 確かめる用に、workspace の Folder の HibanaHamon（自分の画面にだけある）の Attribute に、出した印の数（Kaisu）と最後の種類
--   （Shurui）を書く

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local HibanaHade = require(ReplicatedStorage.Shared.HibanaHade)
local KataKazari = require(script.Parent.Parent.KataKazari)

local HibanaController = {}

-- 印を書くサーバーの Model の名前（Combat/Vfx）と、数を書く Folder の名前
local MOTO_NAMES = { Hibana = true, Kemuri = true, Funbari = true, TekiGuard = true, Hajiku = true }
local FOLDER_NAME = "HibanaHamon"
-- Heartbeat が止まったときに消すまでの余り（秒）
local DEBRIS_AMARI = 0.2
local WHITE = Color3.new(1, 1, 1)
local HAI = Color3.fromRGB(120, 120, 130)
-- 下に敷く濃い絵の、明るい絵に対する大きさと、色の濃さ（1 で武器種の暗い方の色のまま、0 で黒）
local SHITA_OKISA = 1.13
local SHITA_KOSA = 0.62
-- 飛沫の絵が跳ねている向き（画面の右から反時計回りの度）と、1 つごとに散らす幅（度）
local SHIBUKI_MUKI = 45
local SHIBUKI_CHIRASU = 22
-- 印を体の手前へ寄せるスタッド（体に半分埋まらないように）
local TEMAE = 1.2

-- 明るい絵と、下に敷く濃い絵の組（輪は縁を太くしないよう、濃い絵を敷かない）。okisa は直径の始めと終わり
type E = { ue: ImageLabel, shita: ImageLabel?, okisa: { number } }
type In = {
	dai: Attachment,
	es: { E },
	hajime: number,
	nokori: number,
	-- 明るい絵の色（白から移る先）と、台の大きさ 1 スタッドぶんの割合
	iro: Color3,
	wari: number,
}

local ins: { In } = {}
local folder: Folder? = nil
local kaisu = 0

local function folderOf(): Folder
	local current = folder
	if current and current.Parent then
		return current
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created:SetAttribute("Kaisu", kaisu)
	created.Parent = workspace
	folder = created
	return created
end

local function iroOf(iro: { number }): Color3
	return Color3.fromRGB(iro[1], iro[2], iro[3])
end

local function akarusaOf(iro: { number }): number
	return iro[1] * 0.299 + iro[2] * 0.587 + iro[3] * 0.114
end

-- 色の鮮やかさ（彩度 × 明るさ）。白っぽい色と暗い色は小さい
local function azayakaOf(iro: { number }): number
	local saidai = math.max(iro[1], iro[2], iro[3], 1)
	return (1 - math.min(iro[1], iro[2], iro[3]) / saidai) * akarusaOf(iro)
end

-- 印の色と、下に敷く濃い色。判定の決めた色 iro か def の色があればその色、無ければ武器種 bukishu の軌跡の 2 色の鮮やかな方と
-- 暗い方
local function iroNoKumi(def: Config.HamonDef, bukishu: unknown, iro: unknown): (Color3, Color3)
	if typeof(iro) == "Color3" then
		return iro, iro
	elseif def.Iro then
		return iroOf(def.Iro), iroOf(def.Iro)
	end
	local waza = if type(bukishu) == "string" then Config.WazaMitame.Bukishu[bukishu] else nil
	if not waza then
		return WHITE, HAI
	end
	local a = waza.Iro
	local b = waza.Iro2 or a
	return iroOf(if azayakaOf(a) >= azayakaOf(b) then a else b), iroOf(if akarusaOf(a) <= akarusaOf(b) then a else b)
end

-- 攻め手から遠ざかる水平の向き muki を、今のカメラの画面の上での向きへ直した、飛沫の絵の回転（度。時計回り）
local function kaitenOf(muki: unknown): number
	local camera = workspace.CurrentCamera
	if typeof(muki) ~= "Vector3" or not camera then
		return math.random(0, 359)
	end
	local cframe = camera.CFrame
	local migi, ue = (muki :: Vector3):Dot(cframe.RightVector), (muki :: Vector3):Dot(cframe.UpVector)
	return SHIBUKI_MUKI - math.deg(math.atan2(ue, migi)) + (math.random() - 0.5) * 2 * SHIBUKI_CHIRASU
end

-- 出してからの秒 t の大きさ・色・透明度に合わせる
local function place(item: In, t: number)
	local hirogari, akarui, koi, shiro = HibanaHade.hamonOf(t / item.nokori)
	for _, e in item.es do
		local okisa = (e.okisa[1] + (e.okisa[2] - e.okisa[1]) * hirogari) * item.wari
		e.ue.Size = UDim2.fromScale(okisa, okisa)
		e.ue.ImageColor3 = item.iro:Lerp(WHITE, shiro)
		e.ue.ImageTransparency = akarui
		if e.shita then
			e.shita.Size = UDim2.fromScale(okisa * SHITA_OKISA, okisa * SHITA_OKISA)
			e.shita.ImageTransparency = koi
		end
	end
end

local function eOf(gui: BillboardGui, image: string, color: Color3, kaiten: number, zIndex: number): ImageLabel
	local label = Instance.new("ImageLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.BackgroundTransparency = 1
	label.Image = image
	label.ImageColor3 = color
	label.Rotation = kaiten
	label.ZIndex = zIndex
	label.Parent = gui
	return label
end

-- 種類 def の印を、位置 ichi に出す
local function dasu(def: Config.HamonDef, ichi: Vector3, muki: unknown, bukishu: unknown, iroSashikae: unknown)
	local iro, koi = iroNoKumi(def, bukishu, iroSashikae)
	-- 光の強さは印の全体に掛かるので、下の濃い絵はその分だけ暗い色にする
	local shita = Color3.new():Lerp(koi, SHITA_KOSA / math.max(def.Akarusa, 1))
	local saidai = math.max(if def.Shibuki then def.Shibuki[2] else 0, if def.Enso then def.Enso[2] else 0)
	local dai = Instance.new("Attachment")
	dai.Name = "Hamon"
	dai.WorldPosition = ichi
	local gui = Instance.new("BillboardGui")
	gui.Adornee = dai
	gui.AlwaysOnTop = false
	gui.ClipsDescendants = false
	gui.LightInfluence = 0
	gui.Brightness = def.Akarusa
	gui.ResetOnSpawn = false
	gui.StudsOffset = Vector3.new(0, 0, TEMAE)
	local camera = workspace.CurrentCamera
	local mieru = saidai
	if camera then
		local me = camera.CFrame.Position
		mieru = HibanaHade.hamonChikaOf(saidai, (ichi - me).Magnitude, (camera.Focus.Position - me).Magnitude)
	end
	gui.Size = UDim2.fromScale(mieru, mieru)
	local es: { E } = {}
	if def.Enso then
		table.insert(es, { ue = eOf(gui, KataKazari.E.ENSO, iro, math.random(0, 359), 1), okisa = def.Enso })
	end
	if def.Shibuki then
		local kaiten = kaitenOf(muki)
		table.insert(es, {
			shita = eOf(gui, KataKazari.E.SHIBUKI, shita, kaiten, 2),
			ue = eOf(gui, KataKazari.E.SHIBUKI, iro, kaiten, 3),
			okisa = def.Shibuki,
		})
	end
	local item: In = { dai = dai, es = es, hajime = os.clock(), nokori = def.Nokori, iro = iro, wari = 1 / saidai }
	place(item, 0)
	gui.Parent = dai
	dai.Parent = workspace.Terrain
	Debris:AddItem(dai, def.Nokori + DEBRIS_AMARI)
	table.insert(ins, item)
end

local function onAdded(child: Instance)
	if not MOTO_NAMES[child.Name] or not child:IsA("Model") then
		return
	end
	local shurui = child:GetAttribute("Hamon")
	local ichi = child:GetAttribute("Ichi")
	if type(shurui) ~= "string" or typeof(ichi) ~= "Vector3" then
		return
	end
	local def = HibanaHade.hamonDefOf(shurui)
	if not def then
		return
	end
	dasu(def, ichi :: Vector3, child:GetAttribute("Muki"), child:GetAttribute("Bukishu"), child:GetAttribute("Iro"))
	kaisu += 1
	local current = folderOf()
	current:SetAttribute("Shurui", shurui)
	current:SetAttribute("Kaisu", kaisu)
end

local function update()
	if #ins == 0 then
		return
	end
	local now = os.clock()
	local nokori: { In } = {}
	for _, item in ins do
		local t = now - item.hajime
		if t >= item.nokori or item.dai.Parent == nil then
			item.dai:Destroy()
		else
			place(item, t)
			table.insert(nokori, item)
		end
	end
	ins = nokori
end

function HibanaController.start()
	folderOf()
	-- 絵を持ち続ける（持っていないと、初めの当たりの印がぼけるか出ない）
	KataKazari.motsu("AtariE", { KataKazari.E.SHIBUKI, KataKazari.E.ENSO })
	workspace.ChildAdded:Connect(onAdded)
	RunService.Heartbeat:Connect(update)
end

return HibanaController
