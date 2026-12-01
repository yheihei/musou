--!strict
-- 今の目標のまだ済んでいない対象（拠点・将・脱出地点）を、戦場で遠くからも見える光で示す（#201 の本人の依頼 2026-11-27。
-- 目標の文は数秒で消えるので、どこへ向かうかは光で残す）。対象が済むまで光らせ続け、済んだ対象の光はその時に消す。
-- 対象は MokuhyoKanri.hikariTaisho（判断は ReplicatedStorage.Shared.Mokuhyo の hikariTaishoOf。ステージ ID では分けない）、
-- 数値は Config.luau の Mokuhyo 節の Hikari。ミニマップの丸い強調（MinimapController）も同じ対象を読み、済むまで出す（#234）。
--
-- - 対象の ID は種別を持たない。ReplicatedStorage.Kyoten にあれば拠点（脱出地点も拠点）、ReplicatedStorage.Jonin にあれば将
-- - 拠点は、中心に金色の光の柱（地面から上へ。上へ行くほど薄れる）と、地面にゆっくり明滅する円
-- - 将は、頭の上から上へ伸びる細い光の柱（体を隠さない）。個体（workspace.JoninKotai）が出ていれば毎フレーム追い、出て
--   いなければ（遠くにいる）ReplicatedStorage.Jonin の位置と地面への光線で置く。倒れて戦場にいない間（一時退避）は出さない
-- - 対象の将が拠点の範囲にとどまっている間は、その拠点にも拠点の柱と円を出す（#201 の PM判断 2026-11-28 13:20。将が拠点を
--   出たら将の柱だけ。同じ拠点に将が 2 人いても 1 組。Mokuhyo.hikariShoKyotenOf）。範囲は ReplicatedStorage.Kyoten の
--   Position・Size・Yaw を ShoKyotenHirosa だけ広げた中（拠点を攻める将は、交戦の間合いで範囲の外に止まる）で、重なる所は
--   将と違う軍の拠点を先に選ぶ（拠点と将の Gun）。将の位置は ReplicatedStorage.Jonin の Position、進軍の途中かは将の部隊
--   （ReplicatedStorage.Butai）の Jotai。進軍の途中でなく ShoKyotenByo 秒とどまってから出すので、通り抜ける拠点は光らない
-- - 遠くの柱は、カメラからの距離に合わせて太く・高くする（Mokuhyo.hikariFutosaOf・hikariTakasaOf。出撃直後の立ち位置から読める
--   ように。近い時の太さと高さは元のまま）
-- - カメラか自分の体が光の軸に近いときは薄くする（戦闘の邪魔にしない。Mokuhyo.hikariToumeiOf）
-- - 戦闘の出撃メンバーの間（GekihaHyoji.isActive）だけ出す。外れたら全部消す（決着・イベントシーン・リザルト）
-- - 自分の画面だけの部品で、当たり判定・接触・空間クエリの対象にせず、影も落とさない。Highlight は使わない（同時 31 個の
--   上限を別の機能が配分している）。対象ごとに部品を 1 組作って使い回し、対象から外れたら消す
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
-- ミニマップの丸い強調の輪（MinimapController の MOKUHYO_MARU_COLOR）と同じ明るい金
local IRO = Color3.fromRGB(255, 226, 120)
-- 透明度を書き直す刻み（これより小さい変化では書かない）
local TOUMEI_KIZAMI = 0.01
-- 柱の太さを書き直す刻み（スタッド。これより小さい変化では書かない）
local FUTOSA_KIZAMI = 0.25
-- 柱の高さを書き直す刻み（スタッド。これより小さい変化では書かない）
local TAKASA_KIZAMI = 2
-- 地面を探す光線の始まりの高さと長さ（MinimapController の注目の印と同じ）
local RAY_TAKASA = 400
local RAY_NAGASA = 800

type Hikari = {
	id: string,
	shurui: "Kyoten" | "Sho",
	-- 柱の下の端に置く見えない部品（柱の両端の Attachment と Beam を持つ）
	moto: Part,
	hashira: Beam,
	-- 柱の上の端（遠いほど高くする）
	ue: Attachment,
	-- 拠点の地面の円
	en: Part?,
	-- 柱の下の端の位置。今は出さない（将が戦場にいない・位置が読めない）なら nil
	ichi: Vector3?,
	-- 将の個体の、位置を読む部品（出ていなければ nil）
	kotai: BasePart?,
	-- 最後に当てた柱と円の透明度（同じなら書き直さない）
	hashiraToumei: number,
	enToumei: number,
	-- 作った時刻（円の明滅を数える）
	hajime: number,
	-- 柱の元の太さと、今当てている太さ（遠いほど太くする。Mokuhyo.hikariFutosaOf）
	futosa: number,
	futosaIma: number,
	-- 柱の元の高さと、今当てている高さ（遠くだけ高くする。Mokuhyo.hikariTakasaOf）
	takasa: number,
	takasaIma: number,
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

local function buhin(name: string): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Massless = true
	return part
end

local function configOf(folderName: string, id: string): Instance?
	local folder = ReplicatedStorage:FindFirstChild(folderName)
	return if folder then folder:FindFirstChild(id) else nil
end

-- 対象 id の光を 1 組作る。種別がまだ分からない（拠点も将も届いていない）なら nil（次に調べ直す）
local function tsukuru(id: string): Hikari?
	local shurui: "Kyoten" | "Sho"
	if configOf(KYOTEN_FOLDER, id) then
		shurui = "Kyoten"
	elseif configOf(JONIN_FOLDER, id) then
		shurui = "Sho"
	else
		return nil
	end
	local takasa = if shurui == "Kyoten" then params.Takasa else params.ShoTakasa
	local futosa = if shurui == "Kyoten" then params.Futosa else params.ShoFutosa
	local moto = buhin(`Hashira_{id}`)
	moto.Transparency = 1
	moto.Size = Vector3.new(0.2, 0.2, 0.2)
	local shita = Instance.new("Attachment")
	shita.Name = "Shita"
	shita.Parent = moto
	local ue = Instance.new("Attachment")
	ue.Name = "Ue"
	ue.Position = Vector3.new(0, takasa, 0)
	ue.Parent = moto
	local hashira = Instance.new("Beam")
	hashira.Name = "Hikari"
	hashira.Attachment0 = shita
	hashira.Attachment1 = ue
	hashira.FaceCamera = true
	hashira.Segments = 1
	hashira.Width0 = futosa
	hashira.Width1 = futosa
	hashira.Color = ColorSequence.new(IRO)
	hashira.Transparency = NumberSequence.new(params.Toumei, params.ToumeiUe)
	hashira.LightEmission = params.Hakko
	hashira.LightInfluence = 0
	hashira.Enabled = false
	hashira.Parent = moto
	local en: Part? = nil
	if shurui == "Kyoten" then
		local maru = buhin(`En_{id}`)
		maru.Shape = Enum.PartType.Cylinder
		maru.Material = Enum.Material.Neon
		maru.Color = IRO
		maru.Size = Vector3.new(params.EnAtsumi, params.EnHankei * 2, params.EnHankei * 2)
		maru.Transparency = 1
		maru.Parent = container
		en = maru
	end
	moto.Parent = container
	return {
		id = id,
		shurui = shurui,
		moto = moto,
		hashira = hashira,
		ue = ue,
		en = en,
		ichi = nil,
		kotai = nil,
		hashiraToumei = -1,
		enToumei = -1,
		hajime = os.clock(),
		futosa = futosa,
		futosaIma = futosa,
		takasa = takasa,
		takasaIma = takasa,
	}
end

local function kesu(hikari: Hikari)
	hikariOf[hikari.id] = nil
	hikari.moto:Destroy()
	if hikari.en then
		hikari.en:Destroy()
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
			hikari.ichi = kyotenIchiOf(id)
			local en = hikari.en
			local ichi = hikari.ichi
			if en and ichi then
				-- 円柱の軸（部品の X）を上へ向けて、地面のすぐ上に寝かせる
				en.CFrame = CFrame.new(ichi + Vector3.new(0, params.EnUki + params.EnAtsumi / 2, 0))
					* CFrame.Angles(0, 0, math.rad(90))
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

-- 位置 ichi の光の軸から、カメラと自分の体のうち近いほうまでの水平の距離
local function kyoriOf(ichi: Vector3, camera: Vector3?, karada: Vector3?): number
	local kyori = math.huge
	if camera then
		kyori = math.min(kyori, Vector2.new(camera.X - ichi.X, camera.Z - ichi.Z).Magnitude)
	end
	if karada then
		kyori = math.min(kyori, Vector2.new(karada.X - ichi.X, karada.Z - ichi.Z).Magnitude)
	end
	return kyori
end

-- 出している光の位置と透明度を当てる（毎フレーム。部品は作らない）
local function ateru()
	if next(hikariOf) == nil then
		return
	end
	local now = os.clock()
	local currentCamera = workspace.CurrentCamera
	local camera = if currentCamera then currentCamera.CFrame.Position else nil
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local karada = if root and root:IsA("BasePart") then root.Position else nil
	for _, hikari in hikariOf do
		local ichi = hikari.ichi
		local kotai = hikari.kotai
		if ichi and kotai and kotai.Parent then
			-- 個体の出ている将は、今の位置を追う
			ichi = kotai.Position + Vector3.new(0, params.ShoUe, 0)
		end
		local en = hikari.en
		if not ichi then
			hikari.hashira.Enabled = false
			hikari.hashiraToumei = -1
			if en and hikari.enToumei ~= 1 then
				hikari.enToumei = 1
				en.Transparency = 1
			end
			continue
		end
		hikari.moto.Position = ichi
		local kyori = kyoriOf(ichi, camera, karada)
		local toumei = Mokuhyo.hikariToumeiOf(params.Toumei, kyori)
		if math.abs(toumei - hikari.hashiraToumei) >= TOUMEI_KIZAMI then
			hikari.hashiraToumei = toumei
			hikari.hashira.Transparency = NumberSequence.new(toumei, math.max(toumei, params.ToumeiUe))
		end
		-- 遠くの柱は画面の上で細くなって見えなくなるので、カメラからの距離に合わせて太くする（2026-11-28 の Studio で、
		-- 440 スタッド先の将の柱が 3 ピクセルに満たず見えなかった）
		local cameraKyori = if camera then Vector2.new(camera.X - ichi.X, camera.Z - ichi.Z).Magnitude else kyori
		local futosaIma = Mokuhyo.hikariFutosaOf(hikari.futosa, cameraKyori)
		if math.abs(futosaIma - hikari.futosaIma) >= FUTOSA_KIZAMI then
			hikari.futosaIma = futosaIma
			hikari.hashira.Width0 = futosaIma
			hikari.hashira.Width1 = futosaIma
		end
		-- 遠くの柱は高くもする（下の濃い所が手前の建物に隠れても、上に出ている所が濃く見える）
		local takasaIma = Mokuhyo.hikariTakasaOf(hikari.takasa, cameraKyori)
		if math.abs(takasaIma - hikari.takasaIma) >= TAKASA_KIZAMI then
			hikari.takasaIma = takasaIma
			hikari.ue.Position = Vector3.new(0, takasaIma, 0)
		end
		hikari.hashira.Enabled = true
		if en then
			local enToumei = Mokuhyo.hikariEnToumeiOf(now - hikari.hajime, kyori)
			if math.abs(enToumei - hikari.enToumei) >= TOUMEI_KIZAMI then
				hikari.enToumei = enToumei
				en.Transparency = enToumei
			end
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
