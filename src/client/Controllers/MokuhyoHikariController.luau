--!strict
-- 今の目標のまだ済んでいない対象（拠点・将・脱出地点）を、戦場で遠くからも見える光で示す（#201 の本人の依頼 2026-11-27。
-- 目標の文は数秒で消えるので、どこへ向かうかは光で残す）。対象が済むまで光らせ続け、済んだ対象の光はその時に消す。
-- 対象は MokuhyoKanri.hikariTaisho（判断は ReplicatedStorage.Shared.Mokuhyo の hikariTaishoOf。ステージ ID では分けない）、
-- 数値は Config.luau の Mokuhyo 節の Hikari。ミニマップの丸い強調（MinimapController）も同じ対象を読み、済むまで出す（#234）。
--
-- - 対象の ID は種別を持たない。ReplicatedStorage.Kyoten にあれば拠点（脱出地点も拠点）、ReplicatedStorage.Jonin にあれば将、
--   ReplicatedStorage.HiTsuke にあれば火をつける所（#702。篝火の足もとに、拠点と同じ柱と円を出す。HiTsukeKanri）
-- - 拠点は、中心に金色の光の柱（地面から上へ。上へ行くほど薄れる）と、地面にゆっくり明滅する円
-- - 将は、頭の上から上へ伸びる細い光の柱（体を隠さない）。個体（workspace.JoninKotai）が出ていれば毎フレーム追い、出て
--   いなければ（遠くにいる）ReplicatedStorage.Jonin の位置と地面への光線で置く。倒れて戦場にいない間（一時退避）は出さない
-- - 対象の将が拠点の範囲にとどまっている間は、その拠点にも拠点の柱と円を出す（#201 の PM判断 2026-11-28 13:20。将が拠点を
--   出たら将の柱だけ。同じ拠点に将が 2 人いても 1 組。Mokuhyo.hikariShoKyotenOf）。範囲は ReplicatedStorage.Kyoten の
--   Position・Size・Yaw を ShoKyotenHirosa だけ広げた中（拠点を攻める将は、着くまでと、範囲の外の部隊と戦う間は縁の外にいる）で、重なる所は
--   将と違う軍の拠点を先に選ぶ（拠点と将の Gun）。将の位置は ReplicatedStorage.Jonin の Position、進軍の途中かは将の部隊
--   （ReplicatedStorage.Butai）の Jotai。進軍の途中でなく ShoKyotenByo 秒とどまってから出すので、通り抜ける拠点は光らない
-- - 遠くの柱は、カメラからの距離に合わせて太く・高くする（Mokuhyo.hikariFutosaOf・hikariTakasaOf。出撃直後の立ち位置から読める
--   ように。近い時の太さと高さは元のまま）
-- - カメラか自分の体が光の軸に近いときは薄くする（戦闘の邪魔にしない。Mokuhyo.hikariToumeiOf）
-- - 戦闘の出撃メンバーの間（GekihaHyoji.isActive）だけ出す。外れたら全部消す（決着・イベントシーン・リザルト）
-- - 自分の画面だけの部品で、当たり判定・接触・空間クエリの対象にせず、影も落とさない。Highlight は使わない（同時 31 個の
--   上限を別の機能が配分している）。対象ごとに部品を 1 組作って使い回し、対象から外れたら消す
-- - 柱と円を作る・置く・濃さを当てる・消すのは共通の部品 HikariHashira（ロビーの出陣の庭の柱も同じ部品で描く。#368）
-- - 対象の一覧と、個体の出ていない将の位置は Kankaku 秒おきに調べ直す。透明度と個体の位置は毎フレーム当てる
-- - 確認用に、Players.LocalPlayer の Attribute の MokuhyoHikariTaisho に、今光らせている対象の ID（ID の順。「,」でつなぐ。
--   無ければ空）を、MokuhyoHikariKyoten に、対象の将がとどまっているので光らせている拠点の ID（同じ書き方。対象の拠点は
--   入れない）を書く。部品は workspace.MokuhyoHikari の下で、柱が Hashira_<ID>、拠点の円が En_<ID>

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Mokuhyo = require(ReplicatedStorage.Shared.Mokuhyo)
local GekihaHyoji = require(script.Parent.Parent.GekihaHyoji)
local HikariHashira = require(script.Parent.Parent.HikariHashira)
local HiTsukeKanri = require(script.Parent.Parent.HiTsukeKanri)
local MokuhyoKanri = require(script.Parent.Parent.MokuhyoKanri)

local MokuhyoHikariController = {}

local FOLDER = "MokuhyoHikari"
local ATTRIBUTE = "MokuhyoHikariTaisho"
local KYOTEN_ATTRIBUTE = "MokuhyoHikariKyoten"
local KYOTEN_FOLDER = "Kyoten"
local JONIN_FOLDER = "Jonin"
local BUTAI_FOLDER = "Butai"
local KOTAI_FOLDER = "JoninKotai"
local TEKI_FOLDER = "Enemies"
-- 地面を探す光線の始まりの高さと長さ（MinimapController の注目の印と同じ）
local RAY_TAKASA = 400
local RAY_NAGASA = 800

type Hikari = {
	id: string,
	shurui: "Kyoten" | "Sho" | "Hi",
	-- 光の柱（HikariHashira）
	hashira: HikariHashira.Hashira,
	-- 拠点と火をつける所の地面の円
	en: HikariHashira.Yuka?,
	-- 柱の下の端の位置。今は出さない（将が戦場にいない・位置が読めない）なら nil
	ichi: Vector3?,
	-- 将の個体の、位置を読む部品（出ていなければ nil）
	kotai: BasePart?,
}

local player = Players.LocalPlayer
local params = Config.Mokuhyo.Hikari

local container: Folder
local hikariOf: { [string]: Hikari } = {}
local kaita = ""
local kaitaKyoten = ""
-- 対象の将がとどまっている拠点の記録（出している拠点と、将ごとのとどまり始めた時刻。Mokuhyo.hikariShoKyotenOf）
local shoKyoten = Mokuhyo.hikariShoKyotenNew()
local tsugi = 0
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude

local function configOf(folderName: string, id: string): Instance?
	local folder = ReplicatedStorage:FindFirstChild(folderName)
	return if folder then folder:FindFirstChild(id) else nil
end

-- 対象 id の光を 1 組作る。種別がまだ分からない（どの表にも届いていない）なら nil（次に調べ直す）
local function tsukuru(id: string): Hikari?
	local shurui: "Kyoten" | "Sho" | "Hi"
	if configOf(KYOTEN_FOLDER, id) then
		shurui = "Kyoten"
	elseif configOf(JONIN_FOLDER, id) then
		shurui = "Sho"
	elseif HiTsukeKanri.ichiOf(id) then
		shurui = "Hi"
	else
		return nil
	end
	local sho = shurui == "Sho"
	local takasa = if sho then params.ShoTakasa else params.Takasa
	local futosa = if sho then params.ShoFutosa else params.Futosa
	local en = if sho then nil else HikariHashira.en(container, `En_{id}`)
	return {
		id = id,
		shurui = shurui,
		hashira = HikariHashira.hashira(container, `Hashira_{id}`, takasa, futosa),
		en = en,
		ichi = nil,
		kotai = nil,
	}
end

local function kesu(hikari: Hikari)
	hikariOf[hikari.id] = nil
	HikariHashira.kesu(hikari.hashira)
	if hikari.en then
		HikariHashira.kesuYuka(hikari.en)
	end
end

-- 水平の位置 (x, z) の地面の高さ。光の部品・プレイヤー・将の個体・敵兵は地面に数えない。当たらなければ nil
local function jimenOf(x: number, z: number): number?
	local filter: { Instance } = { container }
	for _, name in { KOTAI_FOLDER, TEKI_FOLDER } do
		local folder = workspace:FindFirstChild(name)
		if folder then
			table.insert(filter, folder)
		end
	end
	for _, target in Players:GetPlayers() do
		if target.Character then
			table.insert(filter, target.Character)
		end
	end
	ray.FilterDescendantsInstances = filter
	local hit = workspace:Raycast(Vector3.new(x, RAY_TAKASA, z), Vector3.new(0, -RAY_NAGASA, 0), ray)
	return if hit then hit.Position.Y else nil
end

-- 拠点の光の位置（中心の地面）。拠点の Configuration が読めなければ nil
local function kyotenIchiOf(id: string): Vector3?
	local config = configOf(KYOTEN_FOLDER, id)
	local position = if config then config:GetAttribute("Position") else nil
	if not config or typeof(position) ~= "Vector2" then
		return nil
	end
	local bottom = config:GetAttribute("Bottom")
	local y = if type(bottom) == "number" then bottom else jimenOf(position.X, position.Y)
	return if y then Vector3.new(position.X, y, position.Y) else nil
end

-- 将の光の柱の下の端（体の中心から ShoUe 上）と、個体の位置を読む部品。戦場にいない間は nil
local function shoIchiOf(id: string): (Vector3?, BasePart?)
	local config = configOf(JONIN_FOLDER, id)
	if not config or not Mokuhyo.hikariShoDasuOf(config:GetAttribute("Health")) then
		return nil, nil
	end
	local folder = workspace:FindFirstChild(KOTAI_FOLDER)
	local model = if folder then folder:FindFirstChild(id) else nil
	if model and model:IsA("Model") then
		local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
		if root and root:IsA("BasePart") then
			return root.Position + Vector3.new(0, params.ShoUe, 0), root
		end
	end
	local position = config:GetAttribute("Position")
	if typeof(position) ~= "Vector2" then
		return nil, nil
	end
	-- 遠くの地面は読み込まれていないことがある（StreamingEnabled）。光線が当たらなければ、自分の足元の高さで代える
	-- （遠くの柱は下の端が少しずれても向かう先は読める）。自分の体も無ければ 0
	local y = jimenOf(position.X, position.Y)
	if not y then
		local character = player.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		y = if root and root:IsA("BasePart") then root.Position.Y - params.ShoKoshi else 0
	end
	return Vector3.new(position.X, (y :: number) + params.ShoKoshi + params.ShoUe, position.Y), nil
end

-- 拠点か将の今の軍（Attribute の Gun。読めなければ nil）
local function gunOf(config: Instance): string?
	local gun = config:GetAttribute("Gun")
	return if type(gun) == "string" then gun else nil
end

-- 対象 ids のうちの将（戦場にいる将）がとどまっている拠点の ID（ID の順。Mokuhyo.hikariShoKyotenOf）
local function shoKyotenOf(ids: { string }): { string }
	local sho: { Mokuhyo.HikariSho } = {}
	for _, id in ids do
		local config = if configOf(KYOTEN_FOLDER, id) then nil else configOf(JONIN_FOLDER, id)
		local position = if config then config:GetAttribute("Position") else nil
		if config and typeof(position) == "Vector2" and Mokuhyo.hikariShoDasuOf(config:GetAttribute("Health")) then
			local butaiId = config:GetAttribute("Butai")
			local butai = if type(butaiId) == "string" then configOf(BUTAI_FOLDER, butaiId) else nil
			table.insert(sho, {
				id = id,
				x = position.X,
				z = position.Y,
				todomaru = Mokuhyo.hikariShoTodomaruOf(if butai then butai:GetAttribute("Jotai") else nil),
				gun = gunOf(config),
			})
		end
	end
	local kyoten: { Mokuhyo.HikariKyoten } = {}
	local folder = ReplicatedStorage:FindFirstChild(KYOTEN_FOLDER)
	for _, config in if folder and #sho > 0 then folder:GetChildren() else {} do
		local position = config:GetAttribute("Position")
		local size = config:GetAttribute("Size")
		local yaw = config:GetAttribute("Yaw")
		if typeof(position) == "Vector2" and typeof(size) == "Vector2" then
			table.insert(kyoten, {
				id = config.Name,
				x = position.X,
				z = position.Y,
				sizeX = size.X,
				sizeZ = size.Y,
				yaw = if type(yaw) == "number" then yaw else 0,
				gun = gunOf(config),
			})
		end
	end
	return Mokuhyo.hikariShoKyotenOf(shoKyoten, sho, kyoten, os.clock())
end

-- 対象の一覧を読み直し、外れた対象の光を消し、新しい対象の光を作り、位置を調べ直す
local function shiraberu()
	local ids: { string } = if GekihaHyoji.isActive() then table.clone(MokuhyoKanri.hikariTaisho()) else {}
	local iru: { [string]: boolean } = {}
	for _, id in ids do
		iru[id] = true
	end
	-- 対象の将がとどまっている拠点も光らせる（対象の拠点と重なれば 1 組のまま）
	local tashita: { [string]: boolean } = {}
	for _, id in shoKyotenOf(ids) do
		if not iru[id] then
			iru[id] = true
			tashita[id] = true
			table.insert(ids, id)
		end
	end
	local hazureta: { Hikari } = {}
	for id, hikari in hikariOf do
		if not iru[id] then
			table.insert(hazureta, hikari)
		end
	end
	for _, hikari in hazureta do
		kesu(hikari)
	end
	local deteiru: { string } = {}
	local deteiruKyoten: { string } = {}
	for _, id in ids do
		local hikari = hikariOf[id] or tsukuru(id)
		if not hikari then
			continue
		end
		hikariOf[id] = hikari
		if hikari.shurui == "Kyoten" then
			-- 拠点からずれた所へ向かう目標（#668）は、その所の地面に出す
			local zure = if tashita[id] then nil else MokuhyoKanri.taishoIchi()
			local ichi = kyotenIchiOf(id)
			if zure and ichi then
				ichi = Vector3.new(zure.X, jimenOf(zure.X, zure.Y) or ichi.Y, zure.Y)
			end
			hikari.ichi = ichi
			local en = hikari.en
			if en and ichi then
				-- 円柱の軸を上へ向けて、地面のすぐ上に寝かせる
				HikariHashira.okuYuka(en, ichi)
			end
		elseif hikari.shurui == "Hi" then
			local ichi = HiTsukeKanri.ichiOf(id)
			hikari.ichi = ichi
			local en = hikari.en
			if en and ichi then
				HikariHashira.okuYuka(en, ichi)
			end
		else
			hikari.ichi, hikari.kotai = shoIchiOf(id)
		end
		if hikari.ichi then
			table.insert(if tashita[id] then deteiruKyoten else deteiru, id)
		end
	end
	local text = table.concat(deteiru, ",")
	if text ~= kaita then
		kaita = text
		player:SetAttribute(ATTRIBUTE, text)
	end
	local kyotenText = table.concat(deteiruKyoten, ",")
	if kyotenText ~= kaitaKyoten then
		kaitaKyoten = kyotenText
		player:SetAttribute(KYOTEN_ATTRIBUTE, kyotenText)
	end
end

-- 出している光の位置と透明度を当てる（毎フレーム。部品は作らない）
local function ateru()
	if next(hikariOf) == nil then
		return
	end
	local now = os.clock()
	local camera, karada = HikariHashira.shiten()
	for _, hikari in hikariOf do
		local ichi = hikari.ichi
		local kotai = hikari.kotai
		if ichi and kotai and kotai.Parent then
			-- 個体の出ている将は、今の位置を追う
			ichi = kotai.Position + Vector3.new(0, params.ShoUe, 0)
		end
		local en = hikari.en
		if not ichi then
			HikariHashira.kakusu(hikari.hashira)
			if en then
				HikariHashira.kakusuYuka(en)
			end
			continue
		end
		-- 柱の透明度（近いと薄く）・太さと高さ（遠いと太く・高く）を当てる
		local kyori = HikariHashira.ateru(hikari.hashira, ichi, camera, karada)
		if en then
			HikariHashira.ateruYuka(en, now, kyori)
		end
	end
end

-- 出している光を全部消す（戦闘の出撃メンバーの間から外れた）
local function zenbuKesu()
	local list: { Hikari } = {}
	for _, hikari in hikariOf do
		table.insert(list, hikari)
	end
	for _, hikari in list do
		kesu(hikari)
	end
	shoKyoten = Mokuhyo.hikariShoKyotenNew()
	if kaita ~= "" then
		kaita = ""
		player:SetAttribute(ATTRIBUTE, "")
	end
	if kaitaKyoten ~= "" then
		kaitaKyoten = ""
		player:SetAttribute(KYOTEN_ATTRIBUTE, "")
	end
end

function MokuhyoHikariController.start()
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	folder.Parent = workspace
	container = folder
	player:SetAttribute(ATTRIBUTE, "")
	player:SetAttribute(KYOTEN_ATTRIBUTE, "")

	GekihaHyoji.onHazureru(zenbuKesu)
	GekihaHyoji.onHairu(function()
		tsugi = 0
	end)
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if now >= tsugi then
			tsugi = now + params.Kankaku
			shiraberu()
		end
		ateru()
	end)
end

return MokuhyoHikariController
