--!strict
-- 金鬼（甲賀3 の敵将の鍛冶師。#703）の型の見た目の描き手。種類（型の Enshutsu の Kind・Kasane）→ 描き手の表を返す（形と道具は
-- KataEgakuDogu.luau。呼ぶのは KataEnshutsuController で、種類で引くだけ）。描くだけで、判定・ダメージ・予兆の印・骨の動きには触らない。
--
-- - KanaOniHinoko（通常 3 段とチャージに重ねる。刃の跡は型の So の筆＝FudeSo が描く）: 当たりの時刻に、鍛冶の火の粉を型の Kazu 個だけ
--   散らす。縦の筆（打ち下ろし）は刃が落ちた地面から上へ噴き、横の筆は体の前から刃の走る向きへ飛ぶ。所と向きは筆の層から決める
-- - Kinton（乱舞の金遁）: 操作の金鬼の奥義と同じ仕組み（KintonController）に、将の体と型の秒を渡して描く
-- 部品の数（dogu.buhin）: 火の粉の台 1。金遁の包丁と牛刀は KintonController が数えて上限（Config の KintonMitame 節の BuhinJogen）で止める

local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KintonController = require(script.Parent.Parent.Controllers.KintonController)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

-- 火の粉の大きさ・速さ（スタッド/秒）・落ちる加速・生きる秒、伸ばす割合（飛ぶ向きへ伸ばすのは負）
local OKISA = 0.42
local HAYASA = NumberRange.new(12, 30)
local OCHIRU = Vector3.new(0, -52, 0)
local INOCHI = NumberRange.new(0.3, 0.62)
local NOBASU = -1.6
-- 縦の筆と横の筆の、散る広がり（度）
local HIROGARI_TATE = Vector2.new(58, 58)
local HIROGARI_YOKO = Vector2.new(26, 34)
-- 横の筆の、刃の走る向きに足す、上と前の成分
local YOKO_UE = 0.55
local YOKO_MAE = 0.6
-- 台を片付けるまでの秒（一番長く生きる粒より長く）
local KATAZUKE = 0.8

-- 足もとを原点に、体の向き（水平）を前にした座標
local function kijunOf(root: BasePart, ashimoto: number): CFrame
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	local muki = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
	local ashi = Vector3.new(root.Position.X, ashimoto, root.Position.Z)
	return CFrame.lookAt(ashi, ashi + muki)
end

local function hinoko(dogu: Dogu, bamen: Bamen, ban: number)
	local def = bamen.def
	for _, so in def.So or {} do
		if so.Hit ~= ban then
			continue
		end
		local tate = so.Men == "Tate"
		local hankei = so.Hankei or bamen.hankei
		local kijun = kijunOf(bamen.root, bamen.ashimoto)
		local ichi = kijun * Vector3.new(0, if tate then 0.3 else so.Takasa or 2, -hankei)
		-- 横の筆は、刃の走る向き（右が正）へ
		local yoko = if (so.Made or 0) >= (so.Kara or 0) then 1 else -1
		local dai = dogu.buhin(Vector3.new(0.2, 0.2, 0.2), dogu.iroOf(def.Iro), 1)
		-- 粒は台の上の面から出る。横の筆は、上の面を散る向きへ倒す
		dai.CFrame = if tate
			then CFrame.new(ichi)
			else CFrame.lookAt(ichi, ichi + kijun:VectorToWorldSpace(Vector3.new(yoko, YOKO_UE, -YOKO_MAE)))
				* CFrame.Angles(-math.pi / 2, 0, 0)
		local tsubu = ArashiDogu.tsubu(dai, {
			Texture = dogu.KIRAMEKI,
			Color = ColorSequence.new(dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)),
			LightEmission = 1,
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, OKISA),
				NumberSequenceKeypoint.new(1, 0),
			}),
			Squash = NumberSequence.new(NOBASU),
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Lifetime = INOCHI,
			Speed = HAYASA,
			Acceleration = OCHIRU,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = if tate then HIROGARI_TATE else HIROGARI_YOKO,
			Rate = 0,
			Enabled = true,
		})
		tsubu:Emit(def.Kazu)
		dogu.tasu({
			hajime = os.clock(),
			nagasa = KATAZUKE,
			koshin = function() end,
			kesu = function()
				dai:Destroy()
			end,
		})
	end
end

return {
	KanaOniHinoko = {
		atari = function(dogu: Dogu, bamen: Bamen, ban: number, _kazu: number)
			hinoko(dogu, bamen, ban)
		end,
	},
	Kinton = {
		hajime = function(_dogu: Dogu, bamen: Bamen)
			local kai = KintonController.hajimeru(bamen.model, bamen.jotai.at, bamen.timeline)
			if kai then
				table.insert(bamen.jotai.kesu, function()
					KintonController.tomeru(kai)
				end)
			end
		end,
		-- 締めの一撃だけ、近くのプレイヤーのカメラを揺らす
		atari = function(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
			if ban == kazu then
				dogu.shime(bamen.def, bamen.root.Position, bamen.hankei)
			end
		end,
	},
} :: { [string]: KataEgakuDogu.Egakite }
