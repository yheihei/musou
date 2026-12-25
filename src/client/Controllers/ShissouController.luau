--!strict
-- 疾走（#639 の PM判断 2026-12-25）の見た目。サーバーの ShissouService が体に付ける Attribute（Shissou.ATTRIBUTE）を読むだけで、
-- 速さと、入る・解けるの判定には触らない。値は Config.luau の Shissou 節の Gakaku・Kemuri
--
-- - 自分が疾走している間、画角を少し広げて保つ（Gakaku.oku。小さい画面では Gakaku が小さくする）
-- - 疾走している人の足もとに、薄い土煙を間をおいて出す（出撃している全員。自分の画面でだけ描く）。地面に足が付いている間だけで、
--   カメラから遠い体には出さない。粒の元は使い回し、低い画質の設定と重い端末では半分にする（Aura.hikuiKa）
-- - 自分が疾走に入った時に踏み込みの音を鳴らし、走っている間は風の音を小さく流す（#638。本人にだけ聞こえる）。踏み込みは、入り直し
--   ても Oto.Kankaku 秒に 1 回まで。演出の軽減の間も鳴らす
-- - 集中線や風の線は出さない（本人「線みたいなのが不自然」）
-- - OS の「動きを減らす」の設定と演出の軽減（GekihaEnshutsu）では、画角も土煙も出さない

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Aura = require(ReplicatedStorage.Shared.Aura)
local Config = require(ReplicatedStorage.Shared.Config)
local GekihaEnshutsu = require(ReplicatedStorage.Shared.GekihaEnshutsu)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Shissou = require(ReplicatedStorage.Shared.Shissou)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local Gakaku = require(script.Parent.Parent.Gakaku)
local Ui = require(script.Parent.Parent.Ui)
local WazaEgakuDogu = require(script.Parent.Parent.WazaEgakuDogu)

local ShissouController = {}

local NAME = "Shissou"
-- 同じコマに土煙を置ける所の数（出撃の人数まで）
local IKE = 4
-- 地面を探す、足の高さから上と下の距離（スタッド）。見つからなければ空中とみなして出さない
local JIMEN_UE = 1
local JIMEN_SHITA = 1.5
-- 土煙を置く、体の中心から後ろと地面から上の距離（スタッド）と、後ろへ流す割合（1 で真上から 45 度）
local USHIRO = 0.8
local UKI = 0.4
local NAGASU = 0.6

local jibun = Players.LocalPlayer
-- 疾走している人ごとの、次に土煙を出す時刻
local hashiru: { [Player]: number } = {}
local ike: WazaEgakuDogu.Ike
local connection: RBXScriptConnection? = nil
-- 踏み込みの音を最後に鳴らした時刻
local fumikomi = -math.huge

local function kumu(): WazaEgakuDogu.Ike
	local params = Config.Shissou.Kemuri
	return WazaEgakuDogu.ike(WazaEgakuDogu.dai(NAME), IKE, {
		kemuri = {
			atai = {
				Color = ColorSequence.new(Color3.fromRGB(params.Iro[1], params.Iro[2], params.Iro[3])),
				LightInfluence = 1,
				Size = WazaEgakuDogu.narabi(params.Ookisa),
				Transparency = WazaEgakuDogu.narabi(params.Toumei),
				Lifetime = NumberRange.new(params.Byo * 0.7, params.Byo),
				Speed = NumberRange.new(params.Hayasa[1], params.Hayasa[2]),
				Drag = 5,
				Rotation = NumberRange.new(-180, 180),
				SpreadAngle = Vector2.new(30, 30),
				EmissionDirection = Enum.NormalId.Front,
			},
			e = ArashiDogu.BAKUEN,
		},
	})
end

local function hikuiKa(): boolean
	local ok, gashitsu = pcall(function()
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value
	end)
	return Aura.hikuiKa(Ui.isOmoiTanmatsu(), if ok then gashitsu else 0)
end

local function keigenKa(): boolean
	local reducedMotion = GuiService.ReducedMotionEnabled
	return reducedMotion or GekihaEnshutsu.isKeigen(jibun:GetAttribute(GekihaEnshutsu.KEIGEN_ATTRIBUTE), reducedMotion)
end

local function shissouKa(player: Player): boolean
	local character = player.Character
	return character ~= nil and character:GetAttribute(Shissou.ATTRIBUTE) == true
end

-- 自分の画面の画角を、今の状態に合わせる
local function gakaku()
	local params = Config.Shissou.Gakaku
	local hirogeru = hashiru[jibun] ~= nil and not keigenKa()
	Gakaku.oku(NAME, if hirogeru then params.Do else 0, if hirogeru then params.Iri else params.Modoshi)
end

-- 自分の疾走の音。hashitta は入ったか解けたか
local function oto(hashitta: boolean)
	local params = Config.Shissou.Oto
	local ima = os.clock()
	if hashitta and ima - fumikomi >= params.Kankaku then
		fumikomi = ima
		SoundPlayer.playUi("ShissouHajime")
	end
	SoundPlayer.tsuzukeru("ShissouKaze", hashitta, if hashitta then params.Iri else params.Modoshi)
end

-- player の足もとに土煙を 1 つ置く
local function kemuri(player: Player)
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local camera = workspace.CurrentCamera
	if not character or not root or not root:IsA("BasePart") or not camera then
		return
	end
	local params = Config.Shissou.Kemuri
	local ichi = root.Position
	if (ichi - camera.CFrame.Position).Magnitude > params.Todoku then
		return
	end
	local mae = WazaEgakuDogu.mukiOf(root)
	local x, z = ichi.X - mae.X * USHIRO, ichi.Z - mae.Z * USHIRO
	local jimen = Ground.heightNear(x, z, WazaEgakuDogu.ashimotoOf(character, root), JIMEN_UE, JIMEN_SHITA)
	if jimen then
		local muki = (Vector3.yAxis - mae * NAGASU).Unit
		local kazu = params.Kazu * (if hikuiKa() then 0.5 else 1)
		WazaEgakuDogu.utsu(ike, "kemuri", Vector3.new(x, jimen + UKI, z), muki, kazu)
	end
end

local koshin: () -> ()

-- player が疾走しているかを覚える。変わった時だけ、画角と毎フレームの処理を切り替える
local function oboeru(player: Player, shissou: boolean)
	if shissou == (hashiru[player] ~= nil) then
		return
	end
	hashiru[player] = if shissou then os.clock() else nil
	if player == jibun then
		gakaku()
		oto(shissou)
	end
	if shissou and not connection then
		connection = RunService.Heartbeat:Connect(koshin)
	end
end

function koshin()
	local ima = os.clock()
	for player, tsugi in hashiru do
		if ima < tsugi then
			continue
		end
		-- 遠くで読み込みから外れた体は、解けた知らせが来ないことがある
		if shissouKa(player) then
			hashiru[player] = ima + Config.Shissou.Kemuri.Kankaku
			if not keigenKa() then
				kemuri(player)
			end
		else
			oboeru(player, false)
		end
	end
	WazaEgakuDogu.susumeru(ike)
	if next(hashiru) == nil and #ike.machi == 0 and connection then
		connection:Disconnect()
		connection = nil
	end
end

local function tsunagu(player: Player)
	local function deta(character: Model)
		character:GetAttributeChangedSignal(Shissou.ATTRIBUTE):Connect(function()
			oboeru(player, shissouKa(player))
		end)
		oboeru(player, shissouKa(player))
	end
	player.CharacterAdded:Connect(deta)
	player.CharacterRemoving:Connect(function()
		oboeru(player, false)
	end)
	if player.Character then
		deta(player.Character)
	end
end

function ShissouController.start()
	ike = kumu()
	Players.PlayerAdded:Connect(tsunagu)
	Players.PlayerRemoving:Connect(function(player)
		oboeru(player, false)
	end)
	for _, player in Players:GetPlayers() do
		tsunagu(player)
	end
	-- 走っている間に設定を変えても、すぐ合わせる
	jibun:GetAttributeChangedSignal(GekihaEnshutsu.KEIGEN_ATTRIBUTE):Connect(gakaku)
	pcall(function()
		GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(gakaku)
	end)
end

return ShissouController
