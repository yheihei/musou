--!strict
-- 手元の振動（ゲームパッドとスマホ。#633 の PM判断 2026-12-25）。チャージの締めと奥義の最後の当たり、倒された・気絶した瞬間だけに
-- 使う。通常の当たりでは震わせない（1 秒に何度も当たるので、震え続けて区別が付かなくなる）。
-- 種類ごとの波形は Config.luau の Shindo 節。振動の無い機器では何も起きず、強さは Roblox の設定に従う。
--
-- 短い間に重なったときは強いほうを残す（弱い波形で上書きすると、大きい当たりが途切れる）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Shindo = {}

type Hitotsu = { effect: HapticEffect, tsuyosa: number, nagasa: number }

local tsukutta: { [string]: Hitotsu } = {}
local owari = 0
local ima = 0

local function tsukuru(name: string): Hitotsu?
	local hakei = Config.Shindo[name]
	if not hakei then
		return nil
	end
	local keys: { any } = {}
	local tsuyosa, nagasa = 0, 0
	for _, ten in hakei do
		table.insert(keys, FloatCurveKey.new(ten.Ms, ten.Tsuyosa, Enum.KeyInterpolationMode.Linear))
		tsuyosa = math.max(tsuyosa, ten.Tsuyosa)
		nagasa = math.max(nagasa, ten.Ms / 1000)
	end
	local effect = Instance.new("HapticEffect")
	effect.Name = `Shindo{name}`
	effect.Type = Enum.HapticEffectType.Custom
	effect:SetWaveformKeys(keys)
	effect.Parent = workspace
	return { effect = effect, tsuyosa = tsuyosa, nagasa = nagasa }
end

-- name（Config の Shindo 節の名前）の波形で 1 回震わせる
function Shindo.narasu(name: string)
	local hitotsu = tsukutta[name] or tsukuru(name)
	if not hitotsu then
		return
	end
	tsukutta[name] = hitotsu
	local now = os.clock()
	if now < owari and hitotsu.tsuyosa < ima then
		return
	end
	ima = hitotsu.tsuyosa
	owari = now + hitotsu.nagasa
	hitotsu.effect:Play()
end

return Shindo
