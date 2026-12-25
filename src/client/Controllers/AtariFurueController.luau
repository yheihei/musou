--!strict
-- 自分の攻撃が当たった体を、自分の画面でだけ細かく震わせ、締めと奥義の最後の一段では当たった所に一瞬留めてから飛ばす（#633 の
-- PM判断 2026-12-25。計算と印は AtariFurue.luau、値は Config.luau の AtariFurue 節）。判定・位置・吹き飛びの軌道はサーバーが決め、
-- ここは見た目だけを動かす。下忍も将も同じ決まり。
--
-- - 動かすのは、骨の体の腰の骨（Hips）の元の CFrame（Animator と骨の表が書くのは Transform なので、ぶつからない）。クライアントの
--   書き込みは複製されない。終わったら元の値へ戻す。腰の骨の無い体（R15 の仮の体）には何もしない
-- - 描く前（PreRender）に、そのコマの体の位置から毎回計算し直す（サーバーが動かす体の位置と回転には触らない）
-- - 留めている途中にもう一度締めが当たったら、見えている所からまた留める（位置が跳ばない）
-- - OS の「動きを減らす」の設定と演出の軽減（GekihaEnshutsu）では何もしない
-- - 動かした数は、workspace の TegotaeKiroku の Attribute（Furue・FurueTome・SaidaiTomeCm は留めた一番大きいずれ）に書く

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AtariFurue = require(ReplicatedStorage.Shared.AtariFurue)
local Config = require(ReplicatedStorage.Shared.Config)
local GekihaEnshutsu = require(ReplicatedStorage.Shared.GekihaEnshutsu)
local Karada = require(ReplicatedStorage.Shared.Karada)
local Tegotae = require(ReplicatedStorage.Shared.Tegotae)

local AtariFurueController = {}

type Furue = {
	part: BasePart,
	-- 腰の骨の元の CFrame
	moto: CFrame,
	kata: Config.AtariFurueKata,
	hajime: number,
	-- 留める所（当たった時に見えていた体の部品の CFrame）
	tometa: CFrame,
}

local player = Players.LocalPlayer
-- 今動かしている体（腰の骨ごと）と、その数
local furue: { [Bone]: Furue } = {}
local kazu = 0

local function kiroku(name: string, value: number, saidai: boolean?)
	local folder = workspace:FindFirstChild("TegotaeKiroku")
	if folder then
		local mae = (folder:GetAttribute(name) :: number?) or 0
		folder:SetAttribute(name, if saidai then math.max(mae, value) else mae + value)
	end
end

local function baiOf(name: string): number
	local value = workspace:GetAttribute(name)
	return if type(value) == "number" then math.max(value, 0) else 1
end

-- 体 one の、今見えている部品の CFrame（留めている度合いの分だけ、当たった所に寄せる）
local function mieruOf(one: Furue, ima: number): CFrame
	local tome = AtariFurue.tomeOf(one.kata, ima - one.hajime)
	return if tome > 0 then one.part.CFrame:Lerp(one.tometa, tome) else one.part.CFrame
end

local function uketoru(hikari: Instance)
	if hikari:GetAttribute(AtariFurue.DARE) ~= player.UserId or kazu >= Config.AtariFurue.Jogen then
		return
	end
	if
		GekihaEnshutsu.isKeigen(player:GetAttribute(GekihaEnshutsu.KEIGEN_ATTRIBUTE), GuiService.ReducedMotionEnabled)
	then
		return
	end
	if baiOf(Tegotae.BAI.Tome) <= 0 then
		return
	end
	local model = hikari.Parent
	local part = model and model:FindFirstChild(Karada.PART)
	local hone = part and part:FindFirstChild(Karada.JOINTS.Root, true)
	if not part or not part:IsA("BasePart") or not hone or not hone:IsA("Bone") then
		return
	end
	local ima = os.clock()
	local kata = AtariFurue.kataOf(hikari:GetAttribute(AtariFurue.OMOSA))
	local mae = furue[hone]
	if mae then
		-- 留めている間の軽い当たりは、留めを切らない
		if kata.Tome <= 0 and AtariFurue.tomeOf(mae.kata, ima - mae.hajime) > 0 then
			return
		end
		mae.tometa = mieruOf(mae, ima)
		mae.kata = kata
		mae.hajime = ima
	else
		furue[hone] = { part = part, moto = hone.CFrame, kata = kata, hajime = ima, tometa = part.CFrame }
		kazu += 1
	end
	kiroku("Furue", 1)
	if kata.Tome > 0 then
		kiroku("FurueTome", 1)
	end
end

local function egaku()
	if kazu == 0 then
		return
	end
	local ima = os.clock()
	local camera = workspace.CurrentCamera
	local me = if camera then camera.CFrame else CFrame.identity
	local yoko = me.RightVector
	for hone, one in furue do
		local keika = ima - one.hajime
		if AtariFurue.owattaKa(one.kata, keika) or not one.part.Parent then
			hone.CFrame = one.moto
			furue[hone] = nil
			kazu -= 1
			continue
		end
		local honto = one.part.CFrame
		local mieru = mieruOf(one, ima)
		local zure = AtariFurue.zureOf(one.kata, keika, (honto.Position - me.Position).Magnitude)
		hone.CFrame = honto:ToObjectSpace((mieru + yoko * zure) * one.moto)
		if one.kata.Tome > 0 then
			kiroku("SaidaiTomeCm", math.floor((mieru.Position - honto.Position).Magnitude * 100 + 0.5), true)
		end
	end
end

function AtariFurueController.start()
	CollectionService:GetInstanceAddedSignal(AtariFurue.TAG):Connect(uketoru)
	RunService.PreRender:Connect(egaku)
end

return AtariFurueController
