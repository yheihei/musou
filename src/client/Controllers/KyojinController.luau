--!strict
-- アウンの巨人の一撃の体の大きさ（#108）。判定と命中はサーバーだけが決め、ここは見た目だけ。
-- 個体（workspace.JoninKotai の子）の Attribute（Kusari.KATA・AT・BAI。JoninKotaiService が型の始めに書き、型を終えると消す）を見張り、
-- 倍率は ReplicatedStorage.Shared.Kyojin がサーバーの時間軸で決める。
--
-- - 型の Kyojin の間だけ、自分の画面で骨の体の縮尺を毎コマ替える。サーバーの体は変えないので複製は増えない。足は地面に残る
--   （Appearance.scaleBoneBody）。R15 の代わりの体は替えない
-- - 型がやめられたら（のけぞり・吹き飛び・倒れ）、その大きさから YAME_MODORI 秒で戻す
-- - 頭上の名札（Appearance の NameTag）の高さも同じ倍率で上げ、振り上げた棍棒と大きくした体で名前を隠さない（#69）
-- - 叩きつけの時刻に、円の近くにいる本人のカメラを揺らす（KameraYureController.yureru）。判定とは関係ない
-- - 読み込み直された体はサーバーの大きさに戻っているので、書いた高さと違えば元の大きさから書き直す（StreamingEnabled）
-- - 画面が描かれていない間も値が進むよう Heartbeat で動かす

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local ActionState = require(ReplicatedStorage.Shared.ActionState)
local Karada = require(ReplicatedStorage.Shared.Karada)
local Kata = require(ReplicatedStorage.Shared.Kata)
local KogekiYotei = require(ReplicatedStorage.Shared.KogekiYotei)
local Kusari = require(ReplicatedStorage.Shared.Kusari)
local Kyojin = require(ReplicatedStorage.Shared.Kyojin)

local KameraYureController = require(script.Parent.KameraYureController)

local KyojinController = {}

local FOLDER_NAME = "JoninKotai"
local NAME_TAG = "NameTag"
local YAME_MODORI = 0.3
-- 叩きつけで揺れる、判定の半径に対する距離の割合と、揺れの強さ（金鬼の締めの 0.32 より大きい）
local YURE_KYORI = 1.5
local YURE_TSUYOSA = 0.5

type Jotai = {
	bai: number,
	-- 最後に書いた体の高さ（読み込み直しの見分け）
	takasa: number?,
	at: number,
	uchita: boolean,
	yameAt: number?,
	yameKara: number?,
}

local jotaiOf: { [Model]: Jotai } = {}

-- 名札の高さを体の倍率 bai に合わせる（1 より小さくしない）。名札が届いていなければ何もしない
local function nafudaWoAgeru(model: Model, bai: number)
	local head = Appearance.headOf(model)
	local tag = head and head:FindFirstChild(NAME_TAG)
	if head and tag and tag:IsA("BillboardGui") then
		tag.StudsOffset = Appearance.nameTagOffsetOf(head) * math.max(bai, 1)
	end
end

local function baiWoKaku(model: Model, jotai: Jotai, bai: number)
	-- 届いていない部品があれば次のコマで書く（StreamingEnabled）
	local root = model:FindFirstChild("HumanoidRootPart")
	local part = model:FindFirstChild(Karada.PART) :: BasePart?
	if
		not root
		or not root:FindFirstChildOfClass("Weld")
		or not part
		or not model:FindFirstChildOfClass("Humanoid")
	then
		return
	end
	if jotai.takasa and math.abs(part.Size.Y - jotai.takasa) > 1e-3 then
		jotai.bai = 1
	end
	if math.abs(bai / jotai.bai - 1) >= 1e-3 then
		Appearance.scaleBoneBody(model, bai / jotai.bai)
		jotai.bai = bai
	end
	jotai.takasa = part.Size.Y
	nafudaWoAgeru(model, jotai.bai)
end

local function yureru(model: Model, radius: number)
	local player = Players.LocalPlayer
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local moto = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or not moto or (root.Position - moto.Position).Magnitude > radius * YURE_KYORI then
		return
	end
	KameraYureController.yureru(YURE_TSUYOSA)
end

local function step()
	local serverNow = workspace:GetServerTimeNow()
	for model, jotai in jotaiOf do
		if not model:IsDescendantOf(workspace) then
			jotaiOf[model] = nil
		elseif jotai.yameAt then
			local bai = Kyojin.yameBaiOf(jotai.yameKara :: number, os.clock() - jotai.yameAt, YAME_MODORI)
			baiWoKaku(model, jotai, bai)
			if bai <= 1 then
				jotaiOf[model] = nil
			end
		elseif model:GetAttribute(Kusari.AT) ~= jotai.at then
			jotai.yameAt = os.clock()
			jotai.yameKara = jotai.bai
		end
	end
	local folder = workspace:FindFirstChild(FOLDER_NAME)
	if not folder then
		return
	end
	for _, child in folder:GetChildren() do
		local at = child:GetAttribute(Kusari.AT)
		local kataId = child:GetAttribute(Kusari.KATA)
		if not child:IsA("Model") or type(at) ~= "number" or type(kataId) ~= "string" then
			continue
		end
		local model = child :: Model
		local entry = Kata.get(kataId)
		local def = if entry then entry.def.Kyojin else nil
		if not entry or not def or not Appearance.isBoneBody(model) then
			continue
		end
		local jotai = jotaiOf[model]
		if not jotai or jotai.at ~= at then
			if jotai then
				-- 前の型の大きさのまま次の型が始まったら、続けて今の大きさから動かす
				jotai.at, jotai.uchita, jotai.yameAt, jotai.yameKara = at, false, nil, nil
			else
				jotai = { bai = 1, at = at, uchita = false }
				jotaiOf[model] = jotai
			end
		end
		local attackSpeed = child:GetAttribute(Kusari.BAI)
		-- 型の速さ（#426。将の強さの組で型を速く出す時にサーバーが個体へ書く）も、サーバーと同じ写しで掛ける
		local timeline = Kata.timelineOf(
			entry.def,
			if type(attackSpeed) == "number" then attackSpeed else 1,
			Kata.kotaiHayasaOf(child)
		)
		local t = serverNow - at
		baiWoKaku(model, jotai :: Jotai, Kyojin.baiOf(def, t, ActionState.duration(timeline)))
		local uchi = KogekiYotei.timesOf(timeline)[1]
		if uchi and t >= uchi and not (jotai :: Jotai).uchita then
			(jotai :: Jotai).uchita = true
			local shape = entry.def.Hits[1].Shape :: any
			yureru(model, shape.Radius or 0)
		end
	end
end

function KyojinController.start()
	RunService.Heartbeat:Connect(step)
end

return KyojinController
