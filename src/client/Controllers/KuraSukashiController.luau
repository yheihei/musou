--!strict
-- カメラから自分の体を遮る蔵の部品を、自分の画面でだけ透かす（#184 の PM判断 2026-11-11 の案 B。切れば元に戻る比較。
-- 計算は KuraSukashi.luau、値は Config.luau の KuraSukashi 節）。通行・敵味方の動き・プレース・ほかの人の画面は変えない。
--
-- - 見るのは、出撃した区画（workspace の Attribute の Keshiki.KUKAKU_ATTRIBUTE）の Stages.<区画>.Kura の子だけ。
--   子 1 つを 1 棟として扱う（Model でも Folder でも、部品がじかに置かれていてもよい）。Kura が無い区画では何もしない
-- - 蔵の部品は CanQuery を切ってあるので Raycast を使わず、部品の CFrame と Size の箱と、カメラから体の点への線分で確かめる。
--   Kankaku 秒ごとに、棟をまとめた箱で先に絞り、当たった棟だけ部品の今の CFrame を読む（戸はイベントシーンで動く）
-- - 透かすのは LocalTransparencyModifier だけ（Transparency と、サーバーの値には触れない）。値を変えるフレームにだけ書き、
--   0 に戻った部品は手放す
-- - 遮らなくなった部品は、ModoshiMachi 秒待ってから Hayasa で戻す。倒れている間（体が無い）も同じ道で戻る
-- - 戦闘の画面の外（決着・リザルト・ロビー・待機・イベントシーンの再生中。BattleStatus.isVisible）、設定が切、
--   Kura が替わった・無くなったときは、すぐ 0 に戻して手放す。部品が外れるときも、外れる前に 0 に戻す
-- - 窓口の SetKuraSukashi が workspace の Attribute KuraSukashi に書いた真偽を、Config より先に見る
-- - 確認用に、LocalPlayer の Attribute へ状態を書く（変わったときだけ）。KuraSukashiYuko は今の設定、KuraSukashiTaisho は
--   見ている棟の数、KuraSukashiMune と KuraSukashiBuhin は今透かしている（戻る途中も含む）棟と部品の数、
--   KuraSukashiNaka は体の中心が蔵の部品の中にあるか

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BattleStatus = require(ReplicatedStorage.Shared.BattleStatus)
local Config = require(ReplicatedStorage.Shared.Config)
local Keshiki = require(ReplicatedStorage.Shared.Keshiki)
local KuraSukashi = require(ReplicatedStorage.Shared.KuraSukashi)
local PartyClient = require(script.Parent.Parent.PartyClient)
local EventSceneController = require(script.Parent.EventSceneController)

local KuraSukashiController = {}

local FOLDER = "Kura"
local ATTRIBUTE = "KuraSukashi"

type Mune = {
	instance: Instance,
	parts: { BasePart },
	keisan: KuraSukashi.Mune,
}

type Buhin = {
	mune: Instance,
	ima: number,
	machi: number,
	saegiru: boolean,
}

local player = Players.LocalPlayer

-- 今見ている Kura と、その子を棟にまとめたもの（nil は作り直し待ち）
local kura: Instance? = nil
local mune: { Mune }? = nil
local tsunagi: { RBXScriptConnection } = {}
-- 透かしている（戻る途中も含む）部品
local jotai: { [BasePart]: Buhin } = {}
local machi = 0
local kaita: { [string]: any } = {}

local function vecOf(v: Vector3): KuraSukashi.Vec
	return { x = v.X, y = v.Y, z = v.Z }
end

local function hakoOf(part: BasePart): KuraSukashi.Hako
	local cf = part.CFrame
	return {
		c = vecOf(cf.Position),
		x = vecOf(cf.XVector),
		y = vecOf(cf.YVector),
		z = vecOf(cf.ZVector),
		h = vecOf(part.Size / 2),
	}
end

local function hakoRetsu(parts: { BasePart }): { KuraSukashi.Hako }
	local retsu: { KuraSukashi.Hako } = {}
	for index, part in parts do
		retsu[index] = hakoOf(part)
	end
	return retsu
end

local function kaku(name: string, value: any)
	if kaita[name] ~= value then
		kaita[name] = value
		player:SetAttribute(name, value)
	end
end

-- 透かしている部品を全部すぐ元に戻して手放す
local function modosuSubete()
	for part in jotai do
		part.LocalTransparencyModifier = 0
	end
	table.clear(jotai)
end

-- 出撃した区画の Kura。無ければ nil
local function kuraOf(): Instance?
	local kukaku = workspace:GetAttribute(Keshiki.KUKAKU_ATTRIBUTE)
	local stages = workspace:FindFirstChild("Stages")
	local ba = if stages and typeof(kukaku) == "string" then stages:FindFirstChild(kukaku) else nil
	return if ba then ba:FindFirstChild(FOLDER) else nil
end

-- 見る Kura を替える。前の Kura の部品は元に戻す
local function kirikae(folder: Instance?)
	modosuSubete()
	for _, connection in tsunagi do
		connection:Disconnect()
	end
	table.clear(tsunagi)
	kura = folder
	mune = nil
	if not folder then
		return
	end
	-- 棟や部品が後から届く・外れる（ストリーミング、置き直し）と、棟のまとめを作り直す
	table.insert(
		tsunagi,
		folder.DescendantAdded:Connect(function()
			mune = nil
		end)
	)
	table.insert(
		tsunagi,
		folder.DescendantRemoving:Connect(function(instance)
			mune = nil
			if instance:IsA("BasePart") and jotai[instance] then
				instance.LocalTransparencyModifier = 0
				jotai[instance] = nil
			end
		end)
	)
end

-- Kura の子を 1 棟ずつにまとめる
local function atsumeru(folder: Instance): { Mune }
	local retsu: { Mune } = {}
	for _, child in folder:GetChildren() do
		local parts: { BasePart } = {}
		if child:IsA("BasePart") then
			table.insert(parts, child)
		end
		for _, descendant in child:GetDescendants() do
			if descendant:IsA("BasePart") then
				table.insert(parts, descendant)
			end
		end
		local soto = KuraSukashi.matomeru(hakoRetsu(parts), Config.KuraSukashi.SotoYoyu)
		if soto then
			table.insert(retsu, {
				instance = child,
				parts = parts,
				keisan = {
					soto = soto,
					buhin = function()
						return hakoRetsu(parts)
					end,
				},
			})
		end
	end
	return retsu
end

-- 透かす画面か（戦闘のフェーズの出撃メンバーで、イベントシーンの再生中でない）
local function isVisible(): boolean
	local partyState = PartyClient.get()
	local me = PartyClient.me()
	return BattleStatus.isVisible(
		if partyState then partyState.phase else nil,
		me == nil or me.waiting,
		EventSceneController.isPlaying()
	)
end

-- 自分のキャラクターの HumanoidRootPart。倒れているかいなければ nil
local function rootOf(): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if humanoid and humanoid.Health > 0 and root then
		return root
	end
	return nil
end

local function hantei()
	local folder = kuraOf()
	if folder ~= kura then
		kirikae(folder)
	end
	local yuko = workspace:GetAttribute(ATTRIBUTE)
	if typeof(yuko) ~= "boolean" then
		yuko = Config.KuraSukashi.Yuko
	end
	kaku("KuraSukashiYuko", yuko)
	if not folder or not yuko or not isVisible() then
		modosuSubete()
		kaku("KuraSukashiTaisho", if folder and mune then #mune else 0)
		kaku("KuraSukashiMune", 0)
		kaku("KuraSukashiBuhin", 0)
		kaku("KuraSukashiNaka", false)
		return
	end
	local retsu = mune
	if not retsu then
		retsu = atsumeru(folder)
		mune = retsu
	end

	for _, buhin in jotai do
		buhin.saegiru = false
	end
	local naka = false
	local camera = workspace.CurrentCamera
	local root = rootOf()
	if camera and root then
		local cf = camera.CFrame
		local me = vecOf(cf.Position)
		local karada = vecOf(root.Position)
		local ten = KuraSukashi.tenOf(karada, vecOf(cf.RightVector), Config.KuraSukashi.Ten)
		for _, item in retsu do
			local kekka = KuraSukashi.saegiru(item.keisan, me, ten)
			if not kekka then
				continue
			end
			for index, ataru in kekka do
				local part = item.parts[index]
				if ataru and part then
					local buhin = jotai[part]
					if buhin then
						buhin.saegiru = true
					else
						jotai[part] = { mune = item.instance, ima = 0, machi = 0, saegiru = true }
					end
				end
			end
			naka = naka or KuraSukashi.naka(item.keisan, karada)
		end
	end

	local buhinKazu, muneKazu = 0, 0
	local kazoeta: { [Instance]: boolean } = {}
	for _, buhin in jotai do
		buhinKazu += 1
		if not kazoeta[buhin.mune] then
			kazoeta[buhin.mune] = true
			muneKazu += 1
		end
	end
	kaku("KuraSukashiTaisho", #retsu)
	kaku("KuraSukashiMune", muneKazu)
	kaku("KuraSukashiBuhin", buhinKazu)
	kaku("KuraSukashiNaka", naka)
end

function KuraSukashiController.start()
	RunService.Heartbeat:Connect(function(dt)
		machi -= dt
		if machi <= 0 then
			machi = Config.KuraSukashi.Kankaku
			hantei()
		end
		for part, buhin in jotai do
			local ima, nokori = KuraSukashi.susumu(buhin.ima, buhin.machi, buhin.saegiru, dt, Config.KuraSukashi)
			buhin.machi = nokori
			if ima ~= buhin.ima then
				buhin.ima = ima
				part.LocalTransparencyModifier = ima
			elseif ima == 0 and nokori == 0 and not buhin.saegiru then
				jotai[part] = nil
			end
		end
	end)
end

return KuraSukashiController
