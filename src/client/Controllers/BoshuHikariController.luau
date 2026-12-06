--!strict
-- ロビーの募集エリア（出陣の庭）の真ん中に、戦場の目標の光と同じ金色の光の柱を立て、足元の四角の縁をゆっくり明滅させる
-- （#368 の PM判断 2026-12-06。戦場で「金の柱 = 向かう場所」を覚えた人が、ロビーでも同じ読み方で出撃する所を見つけられる）。
--
-- - 読むのは BoshuService が書くエリアの一覧（ReplicatedStorage の Boshu.ICHIRAN。1 エリア 1 つの Configuration の Attribute）
--   だけ。ステージ ID・サーバーの種類では分けず、一覧にあれば出す（戦闘のサーバーと募集が無効のサーバーは一覧が空なので
--   出ない。ロビーへ戻ればまた出る）。満員の組のエリアは柱と縁を消す（Boshu.hikariOf。札の「満員」だけ残る）
-- - 柱と縁は戦場の目標の光と同じ部品 HikariHashira で描く。色・透明度・発光・明滅は Config の Mokuhyo 節の Hikari、柱の高さと
--   太さ・薄くする距離・縁の幅は Boshu 節の Hikari
-- - 柱はエリアの中心の地面から上へ。カメラか自分の体が軸に近いときは薄くする（Mokuhyo.hikariToumeiOf。エリアの中に立つと
--   柱がカメラを覆わない）。縁は平らで画面を覆わないので、近くでも薄くしない
-- - 部品はエリア 1 つに 2 個（柱の根元の見えない部品と、縁を描く見えない薄い板）。当たり判定・接触・空間クエリの対象にせず、
--   影も落とさない。粒・Highlight・PointLight は使わない
-- - 一覧は Kankaku 秒おきに読み直し、濃さは毎フレーム当てる
-- - 確認用に、Players.LocalPlayer の Attribute の BoshuHikari に、今出しているエリアの ID（ID の順。「,」でつなぐ。無ければ空）を
--   書く。部品は workspace.BoshuHikari の下で、柱が Hashira_<ID>、縁が Waku_<ID>

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Boshu = require(ReplicatedStorage.Shared.Boshu)
local Config = require(ReplicatedStorage.Shared.Config)
local HikariHashira = require(script.Parent.Parent.HikariHashira)

local BoshuHikariController = {}

local FOLDER = "BoshuHikari"
local ATTRIBUTE = "BoshuHikari"

type Hikari = {
	area: Boshu.HikariArea,
	hashira: HikariHashira.Hashira,
	waku: HikariHashira.Yuka,
	-- 柱の下の端（エリアの中心の地面）
	ichi: Vector3,
}

local player = Players.LocalPlayer
local params = Config.Boshu.Hikari

local container: Folder
local hikariOf: { [string]: Hikari } = {}
local kaita = ""
local tsugi = 0

-- エリアの一覧を読む。Attribute が読めないエリアは入れない
local function yomu(): { Boshu.HikariArea }
	local folder = ReplicatedStorage:FindFirstChild(Boshu.ICHIRAN)
	local result: { Boshu.HikariArea } = {}
	for _, config in if folder then folder:GetChildren() else {} do
		local position = config:GetAttribute("Position")
		local size = config:GetAttribute("Size")
		local bottom = config:GetAttribute("Bottom")
		if typeof(position) == "Vector2" and typeof(size) == "Vector2" and type(bottom) == "number" then
			table.insert(result, {
				id = config.Name,
				x = position.X,
				z = position.Y,
				sizeX = size.X,
				sizeZ = size.Y,
				bottom = bottom,
				manin = config:GetAttribute("Manin") == true,
			})
		end
	end
	return result
end

local function kesu(hikari: Hikari)
	hikariOf[hikari.area.id] = nil
	HikariHashira.kesu(hikari.hashira)
	HikariHashira.kesuYuka(hikari.waku)
end

local function tsukuru(area: Boshu.HikariArea): Hikari
	local ichi = Vector3.new(area.x, area.bottom, area.z)
	local waku =
		HikariHashira.shikaku(container, `Waku_{area.id}`, area.sizeX, area.sizeZ, params.WakuHaba, params.WakuUki)
	HikariHashira.okuYuka(waku, ichi)
	return {
		area = area,
		hashira = HikariHashira.hashira(
			container,
			`Hashira_{area.id}`,
			params.Takasa,
			params.Futosa,
			params.ChikaKyori,
			params.ChikaHaba
		),
		waku = waku,
		ichi = ichi,
	}
end

-- 一覧を読み直し、出さなくなったエリアの柱と縁を消し、新しいエリア（位置か大きさが変わったエリアも）の柱と縁を作る
local function shiraberu()
	local dasu = Boshu.hikariOf(yomu())
	local iru: { [string]: Boshu.HikariArea } = {}
	for _, area in dasu do
		iru[area.id] = area
	end
	local hazureta: { Hikari } = {}
	for id, hikari in hikariOf do
		local area = iru[id]
		local mae = hikari.area
		if
			not area
			or area.x ~= mae.x
			or area.z ~= mae.z
			or area.sizeX ~= mae.sizeX
			or area.sizeZ ~= mae.sizeZ
			or area.bottom ~= mae.bottom
		then
			table.insert(hazureta, hikari)
		end
	end
	for _, hikari in hazureta do
		kesu(hikari)
	end
	local deteiru: { string } = {}
	for _, area in dasu do
		if not hikariOf[area.id] then
			hikariOf[area.id] = tsukuru(area)
		end
		table.insert(deteiru, area.id)
	end
	local text = table.concat(deteiru, ",")
	if text ~= kaita then
		kaita = text
		player:SetAttribute(ATTRIBUTE, text)
	end
end

-- 出している柱の濃さ・太さ・高さと、縁の明滅を当てる（毎フレーム。部品は作らない）
local function ateru()
	if next(hikariOf) == nil then
		return
	end
	local now = os.clock()
	local camera, karada = HikariHashira.shiten()
	for _, hikari in hikariOf do
		HikariHashira.ateru(hikari.hashira, hikari.ichi, camera, karada)
		-- 縁は平らで画面を覆わないので、近くでも薄くしない（遠い扱いの距離を渡す）
		HikariHashira.ateruYuka(hikari.waku, now, math.huge)
	end
end

function BoshuHikariController.start()
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	folder.Parent = workspace
	container = folder
	player:SetAttribute(ATTRIBUTE, "")

	-- 一覧のフォルダは待たない（募集が無効なサーバーでも、後に続く起動を止めない）。Kankaku 秒おきに探す
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if now >= tsugi then
			tsugi = now + params.Kankaku
			shiraberu()
		end
		ateru()
	end)
end

return BoshuHikariController
