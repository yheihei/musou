--!strict
-- 部隊の飛び道具（鉄砲隊。#402）の射線の帯を、狙っている間だけ地面に描く。サーバー（TobidoguService）が ReplicatedStorage の
-- Folder（Tobidogu.FOLDER）の Attribute（Tobidogu.SHASEN_ATTRIBUTE）に、今出ている帯の両端・幅・撃つ時刻を 1 つの文字列で書く
-- （Tobidogu.obiTextOf。全部の隊を合わせて ObiMax 本まで）。ここはそれを読んで、平たい板を撃つ時刻まで出す。弾の物体は
-- 無い。見た目だけで、当たりはサーバーが撃つ瞬間に帯の中かで決める。値は Config.luau の Tobidogu 節の Obi。
--
-- - 板は将の型の予兆（サーバーの Combat/Vfx.area の箱・直線）と同じ作り（Neon の薄い面 + 光の影響を受けない外周の線）で、
--   予兆の印（YochoMitame.TAG・板の作り）を付ける。闇と景色の場面で線を太く明るくするのは YochoMitameController に任せる
-- - 部品は ObiMax 枚を使い回す（出すたびに作らない）
-- - 撃つ時刻になったら、帯を短く白く光らせて消す（撃った合図）。撃つ前に知らせから消えた帯（隊が乱れた・雨）は光らせずに消す
-- - Folder と一緒に届いた値も読むので、途中参加の画面にも今の帯が出る
-- - 確かめるときは workspace.Shasen の子の数（出ている帯）を読む

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Tobidogu = require(ReplicatedStorage.Shared.Tobidogu)
local YochoMitame = require(ReplicatedStorage.Shared.YochoMitame)

local ShasenController = {}

-- 帯の部品を置く Folder の名前（workspace の下。自分の画面だけ）
local FOLDER = "Shasen"
-- 外周の線の細かさ（1 スタッドの画素）・太さ（画素）・明るさ（予兆の板 Combat/Vfx と同じ。見た目の値）
local SEN_PPS = 8
local SEN_FUTOSA = 6
local SEN_AKARUSA = 2
-- 撃つ時刻のこの秒の内に知らせから消えた帯は、撃ったものとして光らせる（サーバーは撃った後に知らせを消す）
local UTTA_YOYU = 0.15
-- 光っている間の面の透明度
local HIKARI_TOUMEI = 0.25

type Dashita = {
	part: BasePart,
	obi: Tobidogu.Obi,
	-- 光らせ終わる時刻（workspace:GetServerTimeNow。光らせる前は nil）
	hikariMade: number?,
}

local folder: Folder? = nil
-- 使っていない部品
local amari: { BasePart } = {}
-- 出している帯（鍵は帯の両端と撃つ時刻）
local deteiru: { [string]: Dashita } = {}
local step: RBXScriptConnection? = nil

local function iroOf(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local function folderOf(): Folder
	local found = folder
	if found and found.Parent then
		return found
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER
	created.Parent = workspace
	folder = created
	return created
end

local function keyOf(obi: Tobidogu.Obi): string
	return string.format("%.1f,%.1f,%.1f,%.1f,%.2f", obi.x1, obi.z1, obi.x2, obi.z2, obi.utsuAt)
end

local function tsukuru(): BasePart
	local def = Config.Tobidogu.Obi
	local part = Instance.new("Part")
	part.Name = "Obi"
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = iroOf(def.Iro)
	part.Transparency = def.Toumei
	local gui = Instance.new("SurfaceGui")
	gui.Name = YochoMitame.SEN_GUI
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = SEN_PPS
	gui.LightInfluence = 0
	gui.Brightness = SEN_AKARUSA
	gui.Adornee = part
	gui.Parent = part
	local waku = Instance.new("Frame")
	waku.Size = UDim2.fromScale(1, 1)
	waku.BackgroundTransparency = 1
	waku.Parent = gui
	local sen = Instance.new("UIStroke")
	sen.Name = YochoMitame.SEN
	sen.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	sen.Thickness = SEN_FUTOSA
	sen.Color = iroOf(def.SenIro)
	sen.Parent = waku
	part:SetAttribute(YochoMitame.KATACHI_ATTRIBUTE, YochoMitame.KATACHI_ITA)
	part:SetAttribute(YochoMitame.TEMAE_ATTRIBUTE, false)
	CollectionService:AddTag(part, YochoMitame.TAG)
	return part
end

local function modosu(dashita: Dashita)
	local def = Config.Tobidogu.Obi
	local part = dashita.part
	part.Parent = nil
	part.Color = iroOf(def.Iro)
	part.Transparency = def.Toumei
	-- 闇と景色の場面で太く明るくされた線（YochoMitameController）を元へ戻す（次に出す時、太くした値を元の値として
	-- 読ませない）
	local gui = part:FindFirstChild(YochoMitame.SEN_GUI)
	if gui and gui:IsA("SurfaceGui") then
		gui.Brightness = SEN_AKARUSA
		local sen = gui:FindFirstChild(YochoMitame.SEN, true)
		if sen and sen:IsA("UIStroke") then
			sen.Thickness = SEN_FUTOSA
		end
	end
	table.insert(amari, part)
end

local function dasu(obi: Tobidogu.Obi): Dashita?
	local def = Config.Tobidogu.Obi
	local kara = Vector3.new(obi.x1, obi.y1 + def.Uki, obi.z1)
	local made = Vector3.new(obi.x2, obi.y2 + def.Uki, obi.z2)
	local nagasa = (made - kara).Magnitude
	if nagasa < 0.5 then
		return nil
	end
	local part = table.remove(amari) or tsukuru()
	local naka = (kara + made) / 2
	part.Size = Vector3.new(obi.haba, def.Atsumi, nagasa)
	part.CFrame = CFrame.lookAt(naka, made)
	part.Parent = folderOf()
	return { part = part, obi = obi, hikariMade = nil }
end

local function hikaraseru(dashita: Dashita, now: number)
	dashita.hikariMade = now + Config.Tobidogu.Obi.Hikari
	dashita.part.Color = Color3.new(1, 1, 1)
	dashita.part.Transparency = HIKARI_TOUMEI
end

local function susumeru()
	local now = workspace:GetServerTimeNow()
	for key, dashita in deteiru do
		local hikariMade = dashita.hikariMade
		if hikariMade then
			if now >= hikariMade then
				deteiru[key] = nil
				modosu(dashita)
			end
		elseif now >= dashita.obi.utsuAt then
			hikaraseru(dashita, now)
		end
	end
	if next(deteiru) == nil and step then
		step:Disconnect()
		step = nil
	end
end

-- 知らせの文字列を読み、帯を出し直す
local function yomu(text: unknown)
	local now = workspace:GetServerTimeNow()
	local aru: { [string]: boolean } = {}
	for _, obi in Tobidogu.obiOf(text) do
		local key = keyOf(obi)
		aru[key] = true
		if not deteiru[key] and obi.utsuAt > now then
			local dashita = dasu(obi)
			if dashita then
				deteiru[key] = dashita
			end
		end
	end
	-- 知らせから消えた帯。撃つ時刻の間際なら撃ったものとして光らせ、まだ先ならそのまま消す（狙うのをやめた）
	for key, dashita in deteiru do
		if not aru[key] and not dashita.hikariMade then
			if now >= dashita.obi.utsuAt - UTTA_YOYU then
				hikaraseru(dashita, now)
			else
				deteiru[key] = nil
				modosu(dashita)
			end
		end
	end
	if next(deteiru) ~= nil and not step then
		step = RunService.Heartbeat:Connect(susumeru)
	end
end

function ShasenController.start()
	local tsunaida = false
	local function tsunagu(shirase: Instance)
		if tsunaida or shirase.Name ~= Tobidogu.FOLDER then
			return
		end
		tsunaida = true
		shirase:GetAttributeChangedSignal(Tobidogu.SHASEN_ATTRIBUTE):Connect(function()
			yomu(shirase:GetAttribute(Tobidogu.SHASEN_ATTRIBUTE))
		end)
		-- Folder と一緒に届いた値（途中参加）も読む
		yomu(shirase:GetAttribute(Tobidogu.SHASEN_ATTRIBUTE))
	end
	-- Folder はサーバーが起動の終わりのほうで作るので、届くのを待つ（WaitForChild の警告を出さない）
	ReplicatedStorage.ChildAdded:Connect(tsunagu)
	local aru = ReplicatedStorage:FindFirstChild(Tobidogu.FOLDER)
	if aru then
		tsunagu(aru)
	end
end

return ShasenController
