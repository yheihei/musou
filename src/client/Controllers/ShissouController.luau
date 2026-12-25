--!strict
-- 疾走（#639 の PM判断 2026-12-25）の見た目。サーバーの ShissouService が体に付ける Attribute（Shissou.ATTRIBUTE）を読むだけで、
-- 速さと、入る・解けるの判定には触らない。値は Config.luau の Shissou 節の Gakaku・Zenkei・Hajime・Kemuri
--
-- - 疾走している人の上体を前へ倒す（#643。出撃している全員。骨の体だけ。物理を進める前に背骨へ書く）
-- - 自分が疾走している間、画角を少し広げて保つ（Gakaku.oku。小さい画面では Gakaku が小さくする）
-- - 疾走している人の足もとに、入った瞬間は大きな、走っている間は左右の足から交互に小さな筆の煙を出す（#643。出撃している全員。自分の
--   画面でだけ描く）。地面に足が付いている間だけで、カメラから遠い体には出さない。粒の元は使い回し、低い画質の設定と重い端末では
--   走っている間の煙の間隔を倍にする（Aura.hikuiKa）
-- - 自分が疾走に入った時に踏み込みの音を鳴らし、走っている間は風の音を小さく流す（#638。本人にだけ聞こえる）。踏み込みは、入り直し
--   ても Oto.Kankaku 秒に 1 回まで。演出の軽減の間も鳴らす
-- - 集中線・風の線・体の縁取りは出さない（本人「線みたいなのが不自然」。#49 #641）。後ろへ引く帯も、後ろのカメラでは線に見えるので
--   出さない（#643 で試して外した）
-- - OS の「動きを減らす」の設定と演出の軽減（GekihaEnshutsu）では、画角も煙も出さない。上体の傾きだけは、疾走の印として残す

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
local HoneKaki = require(script.Parent.Parent.HoneKaki)
local KataKazari = require(script.Parent.Parent.KataKazari)
local Ui = require(script.Parent.Parent.Ui)
local WazaEgakuDogu = require(script.Parent.Parent.WazaEgakuDogu)

local ShissouController = {}

local NAME = "Shissou"
-- 同じコマに煙を置ける所の数（出撃の人数まで）
local IKE = 4
-- 地面を探す、足の高さから上と下の距離（スタッド）。見つからなければ空中とみなして出さない
local JIMEN_UE = 1
local JIMEN_SHITA = 1.5
-- 煙を置く、体の中心から後ろと地面から上の距離（スタッド）と、後ろへ流す割合（1 で真上から 45 度）
local USHIRO = 0.8
local UKI = 0.4
local NAGASU = 0.6
-- 入った瞬間の煙を、地面から上げる距離（スタッド）
local HAJIME_UKI = 0.9
-- 前へ倒す、一番下の背骨の骨と、その親の骨
local SEBONE, KOSHI = "Spine02", "Hips"
-- 走っている間の煙を、体の中心から左右へずらす距離（スタッド）
local YOKO = 0.55

-- 疾走している（か、起き上がる途中の）人の姿
type Sugata = {
	character: Model,
	root: BasePart,
	sebone: Bone?,
	koshi: Bone?,
	omomi: number, -- 上体の傾きの重み（0〜1）
	-- 前のコマで書いた背骨の Transform。遠い体の Animator は間引かれて骨を書き直さないコマがあるので、同じ値のままなら書き足さない
	-- （書き足すと傾きが積み重なる）
	kaita: CFrame?,
}

local jibun = Players.LocalPlayer
-- 疾走している人ごとの、次に煙を出す時刻と、次に出す足（1 が右、-1 が左）
local hashiru: { [Player]: number } = {}
local ashi: { [Player]: number } = {}
local sugataOf: { [Player]: Sugata } = {}
local ike: WazaEgakuDogu.Ike
local connection: RBXScriptConnection? = nil
-- 踏み込みの音を最後に鳴らした時刻
local fumikomi = -math.huge

local function iroOf(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local function kumu(): WazaEgakuDogu.Ike
	local params, hajime = Config.Shissou.Kemuri, Config.Shissou.Hajime
	return WazaEgakuDogu.ike(WazaEgakuDogu.dai(NAME), IKE, {
		kemuri = {
			atai = {
				Color = ColorSequence.new(iroOf(params.Iro)),
				LightInfluence = 1,
				Size = WazaEgakuDogu.narabi(params.Ookisa),
				Transparency = WazaEgakuDogu.narabi(params.Toumei),
				Lifetime = NumberRange.new(params.Byo * 0.7, params.Byo),
				Speed = NumberRange.new(params.Hayasa[1], params.Hayasa[2]),
				Drag = 5,
				Rotation = NumberRange.new(-18, 18),
				SpreadAngle = Vector2.new(30, 30),
				EmissionDirection = Enum.NormalId.Front,
			},
			e = ArashiDogu.KEMURI_FUDE,
		},
		hajime = {
			atai = {
				Color = ColorSequence.new(iroOf(hajime.Iro)),
				LightInfluence = 1,
				Size = WazaEgakuDogu.narabi(hajime.Ookisa),
				Transparency = WazaEgakuDogu.narabi(hajime.Toumei),
				Lifetime = NumberRange.new(hajime.Byo * 0.7, hajime.Byo),
				Speed = NumberRange.new(hajime.Hayasa[1], hajime.Hayasa[2]),
				Drag = 5,
				Rotation = NumberRange.new(-18, 18),
				RotSpeed = NumberRange.new(-30, 30),
				SpreadAngle = Vector2.new(50, 50),
				EmissionDirection = Enum.NormalId.Front,
			},
			e = ArashiDogu.KEMURI_FUDE,
		},
	})
end

-- 人 player の今の体の姿。体が替わっていたら作り直す
local function sugataWa(player: Player): Sugata?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not character or not root or not root:IsA("BasePart") then
		return nil
	end
	local aru = sugataOf[player]
	if aru and aru.character == character then
		return aru
	end
	local sebone = character:FindFirstChild(SEBONE, true)
	local koshi = character:FindFirstChild(KOSHI, true)
	local sugata: Sugata = {
		character = character,
		root = root,
		sebone = if sebone and sebone:IsA("Bone") then sebone else nil,
		koshi = if koshi and koshi:IsA("Bone") then koshi else nil,
		omomi = 0,
	}
	sugataOf[player] = sugata
	return sugata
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

-- player の足もとに煙 name を kazu 個置く。uki は地面から上の距離、yoko は右へずらす距離
local function kemuri(player: Player, name: string, kazu: number, uki: number, yoko: number)
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local camera = workspace.CurrentCamera
	if not character or not root or not root:IsA("BasePart") or not camera then
		return
	end
	local ichi = root.Position
	if (ichi - camera.CFrame.Position).Magnitude > Config.Shissou.Kemuri.Todoku then
		return
	end
	local mae, migi = WazaEgakuDogu.mukiOf(root)
	local oku = migi * yoko - mae * USHIRO
	local x, z = ichi.X + oku.X, ichi.Z + oku.Z
	local jimen = Ground.heightNear(x, z, WazaEgakuDogu.ashimotoOf(character, root), JIMEN_UE, JIMEN_SHITA)
	if jimen then
		local muki = (Vector3.yAxis - mae * NAGASU).Unit
		WazaEgakuDogu.utsu(ike, name, Vector3.new(x, jimen + uki, z), muki, kazu)
	end
end

-- 背骨を前へ倒す。起き上がり終えたら false
local function sugataWoSusumeru(player: Player, sugata: Sugata, dt: number): boolean
	local params = Config.Shissou.Zenkei
	local hashitteiru = hashiru[player] ~= nil and sugata.character == player.Character
	local byo = if hashitteiru then params.Iri else -params.Modoshi
	sugata.omomi = math.clamp(sugata.omomi + dt / byo, 0, 1)
	local sebone, koshi = sugata.sebone, sugata.koshi
	if
		sugata.omomi > 0
		and sebone
		and koshi
		and sebone.Transform ~= sugata.kaita
		and sebone:IsDescendantOf(workspace)
	then
		local _, migi = WazaEgakuDogu.mukiOf(sugata.root)
		local kaku = -math.rad(params.Do) * sugata.omomi
		HoneKaki.mawasu(sebone, koshi.TransformedWorldCFrame, CFrame.fromAxisAngle(migi, kaku))
		sugata.kaita = sebone.Transform
	end
	return hashitteiru or sugata.omomi > 0
end

local sugataConnection: RBXScriptConnection? = nil

local function sugataSubete(dt: number)
	local nokori = false
	for player, sugata in sugataOf do
		nokori = sugataWoSusumeru(player, sugata, dt) or nokori
	end
	if not nokori and sugataConnection then
		sugataConnection:Disconnect()
		sugataConnection = nil
	end
end

local koshin: () -> ()

-- player が疾走しているかを覚える。変わった時だけ、画角と毎フレームの処理を切り替える
local function oboeru(player: Player, shissou: boolean)
	if shissou == (hashiru[player] ~= nil) then
		return
	end
	hashiru[player] = if shissou then os.clock() else nil
	ashi[player] = nil
	if player == jibun then
		gakaku()
		oto(shissou)
	end
	if not shissou then
		return
	end
	sugataWa(player)
	if not keigenKa() then
		kemuri(player, "hajime", Config.Shissou.Hajime.Kazu, HAJIME_UKI, 0)
	end
	if not connection then
		connection = RunService.Heartbeat:Connect(koshin)
	end
	if not sugataConnection then
		-- 後からつないだ方が先に呼ばれるので、構えやモーションが骨を書き終えた後へ送る（YakushaShigusa と同じ）
		sugataConnection = RunService.PreSimulation:Connect(function(dt: number)
			task.defer(sugataSubete, dt)
		end)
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
			local params = Config.Shissou.Kemuri
			hashiru[player] = ima + params.Kankaku * (if hikuiKa() then 2 else 1)
			if not keigenKa() then
				local gawa = -(ashi[player] or 1)
				ashi[player] = gawa
				kemuri(player, "kemuri", params.Kazu, UKI, YOKO * gawa)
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
		sugataOf[player] = nil
	end)
	if player.Character then
		deta(player.Character)
	end
end

function ShissouController.start()
	ike = kumu()
	-- 絵を持ち続ける（持っていないと、初めの煙がぼけるか出ない）
	KataKazari.motsu("ShissouE", { ArashiDogu.KEMURI_FUDE.image })
	Players.PlayerAdded:Connect(tsunagu)
	Players.PlayerRemoving:Connect(function(player)
		oboeru(player, false)
		sugataOf[player] = nil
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
