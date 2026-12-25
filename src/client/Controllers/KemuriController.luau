--!strict
-- 忍者が煙とともに現れる・消える時の煙（#76。兵と将の出入り・影分身・変わり身の丸太・イベントシーンの役者）。合図の置き場所は
-- KemuriDama.luau。タグの付いた空の Model の位置を読み、自分の画面に、筆で描いた煙のかたまり（ArashiDogu.KEMURI_FUDE）を
-- 重ねて、ふくらませながら消す（#632。前は灰色の玉 6 個で、軌跡と当たりの印の筆の絵と合わなかった）。見た目だけで、音は付けない。
--
-- - 体が急に出入りするのを隠す煙なので、初めは濃く、全高 5 の体を覆う大きさにして、すぐ薄れさせる
-- - 絵は下の側に影があるので、少ししか傾けない。明るさは周りの光に合わせる（夜の陣で白く光らせない）
-- - 低い画質の設定と重い端末では、かたまりの数を減らす（Aura.hikuiKa）

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Aura = require(ReplicatedStorage.Shared.Aura)
local KemuriDama = require(ReplicatedStorage.Shared.KemuriDama)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)
local Ui = require(script.Parent.Parent.Ui)
local WazaEgakuDogu = require(script.Parent.Parent.WazaEgakuDogu)

local KemuriController = {}

-- 1 か所のかたまりの数（低い画質では HIKUI）、同じコマに置ける所の数、消えるまでの秒、出すのをやめるカメラからの距離（スタッド）
local KAZU = 4
local HIKUI = 3
local IKE = 12
local BYO = 0.62
local TODOKU = 320
-- 煙の色を黒へ寄せる割合（昼の光で白く飛んで、絵の筆の濃淡が消えないように）
local KURAKU = 0.16

local function kumu(): WazaEgakuDogu.Ike
	return WazaEgakuDogu.ike(WazaEgakuDogu.dai("Kemuri"), IKE, {
		kemuri = {
			atai = {
				Color = ColorSequence.new(KemuriDama.IRO:Lerp(Color3.new(), KURAKU)),
				LightInfluence = 1,
				Size = WazaEgakuDogu.narabi({ { 0, 2.2 }, { 0.22, 3.9 }, { 1, 4.9 } }),
				Transparency = WazaEgakuDogu.narabi({ { 0, 0.05 }, { 0.4, 0.2 }, { 1, 1 } }),
				Lifetime = NumberRange.new(BYO * 0.7, BYO),
				Speed = NumberRange.new(2, 6),
				Drag = 5,
				Acceleration = Vector3.new(0, 6, 0),
				Rotation = NumberRange.new(-18, 18),
				RotSpeed = NumberRange.new(-30, 30),
				SpreadAngle = Vector2.new(180, 180),
				ZOffset = 1,
			},
			e = ArashiDogu.KEMURI_FUDE,
		},
	})
end

local function hikuiKa(): boolean
	local ok, gashitsu = pcall(function()
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value
	end)
	return Aura.hikuiKa(Ui.isOmoiTanmatsu(), if ok then gashitsu else 0)
end

function KemuriController.start()
	local ike = kumu()
	-- 絵を持ち続ける（持っていないと、初めの煙がぼけるか出ない）
	KataKazari.motsu("KemuriE", { ArashiDogu.KEMURI_FUDE.image })
	local connection: RBXScriptConnection? = nil
	local function koshin()
		WazaEgakuDogu.susumeru(ike)
		if #ike.machi == 0 and connection then
			connection:Disconnect()
			connection = nil
		end
	end
	CollectionService:GetInstanceAddedSignal(KemuriDama.TAG):Connect(function(moto)
		local ichi = moto:GetAttribute(KemuriDama.ICHI_ATTRIBUTE)
		local camera = workspace.CurrentCamera
		if typeof(ichi) ~= "Vector3" or not camera or (ichi - camera.CFrame.Position).Magnitude > TODOKU then
			return
		end
		WazaEgakuDogu.utsu(ike, "kemuri", ichi, Vector3.yAxis, if hikuiKa() then HIKUI else KAZU)
		if not connection then
			connection = RunService.Heartbeat:Connect(koshin)
		end
	end)
end

return KemuriController
