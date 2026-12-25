--!strict
-- 画面全体の短い色の動き（明るさ・コントラスト・鮮やかさ）を書く共通の口（#632）。奥義のカットイン・締めの一瞬の光・敵将の討ち取りが、
-- 名前を付けてここへ渡す。渡された分を足し合わせ、Lighting の ColorCorrectionEffect（GamenIro）1 つへ書く。
-- 景色（KeshikiController）・闇（YamiController）・雷（TenkiController）・型の演出（KataEnshutsuController）の色とは別の 1 枚で、
-- 重ねて掛かる。強くしすぎると敵の予兆が見えなくなるので、合計に上限を置く。値は Config.luau の GamenIro 節。
--
-- - osu は一押し（入る・保つ・戻す秒を渡し、済んだら消える）。同じ名前で押し直すと、今の値から始める
-- - hikari は一瞬の光。白一色で飛ばさず、明るくした直後に少し沈めて戻す（明暗を交互にすると、明るい景色でも見える）
-- - OS の「動きを減らす」の設定と演出の軽減（GekihaEnshutsu）では、光を出さず、色の動きを半分にする

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local GekihaEnshutsu = require(ReplicatedStorage.Shared.GekihaEnshutsu)

local GamenIro = {}

-- 色の動き。Akarusa は明るさ、Kontorasuto はコントラスト、Saido は鮮やかさ（どれも 0 が元のまま）
export type Iro = {
	Akarusa: number?,
	Kontorasuto: number?,
	Saido: number?,
}

type Atai = { a: number, k: number, s: number }
type Oshi = { kara: Atai, mokuhyo: Atai, ima: Atai, hajime: number, iri: number, tamotsu: number, modoshi: number }

local list: { [string]: Oshi } = {}
-- 名前ごとの、最後に光らせた番号。光っている間に同じ名前で光らせ直したら、前の光の沈みを出さない
local hikariBango: { [string]: number } = {}
local effect: ColorCorrectionEffect? = nil
local connection: RBXScriptConnection? = nil

local function keigen(): boolean
	return GekihaEnshutsu.isKeigen(
		Players.LocalPlayer:GetAttribute(GekihaEnshutsu.KEIGEN_ATTRIBUTE),
		GuiService.ReducedMotionEnabled
	)
end

local function mazeru(a: Atai, b: Atai, u: number): Atai
	return { a = a.a + (b.a - a.a) * u, k = a.k + (b.k - a.k) * u, s = a.s + (b.s - a.s) * u }
end

local ZERO: Atai = { a = 0, k = 0, s = 0 }

local function effectOf(): ColorCorrectionEffect
	local found = effect
	if found and found.Parent then
		return found
	end
	local created = Instance.new("ColorCorrectionEffect")
	created.Name = "GamenIro"
	created.Enabled = false
	created.Parent = Lighting
	effect = created
	return created
end

local function step()
	local now = os.clock()
	local gokei = { a = 0, k = 0, s = 0 }
	for name, oshi in list do
		local t = now - oshi.hajime
		if t < oshi.iri then
			oshi.ima = mazeru(oshi.kara, oshi.mokuhyo, t / oshi.iri)
		elseif t < oshi.iri + oshi.tamotsu then
			oshi.ima = oshi.mokuhyo
		elseif t < oshi.iri + oshi.tamotsu + oshi.modoshi then
			oshi.ima = mazeru(oshi.mokuhyo, ZERO, (t - oshi.iri - oshi.tamotsu) / oshi.modoshi)
		else
			list[name] = nil
			continue
		end
		gokei.a += oshi.ima.a
		gokei.k += oshi.ima.k
		gokei.s += oshi.ima.s
	end
	local created = effectOf()
	if next(list) == nil then
		created.Enabled = false
		if connection then
			connection:Disconnect()
			connection = nil
		end
		return
	end
	local haba = Config.GamenIro.Haba
	created.Brightness = math.clamp(gokei.a, -haba.Akarusa, haba.Akarusa)
	created.Contrast = math.clamp(gokei.k, -haba.Kontorasuto, haba.Kontorasuto)
	created.Saturation = math.clamp(gokei.s, -haba.Saido, haba.Saido)
	created.Enabled = true
end

-- 画面の色を一押しする。iri・tamotsu・modoshi は入る・保つ・戻す秒
function GamenIro.osu(name: string, iro: Iro, iri: number, tamotsu: number, modoshi: number)
	local bai = if keigen() then Config.GamenIro.Keigen else 1
	local mae = list[name]
	list[name] = {
		kara = if mae then mae.ima else ZERO,
		mokuhyo = { a = (iro.Akarusa or 0) * bai, k = (iro.Kontorasuto or 0) * bai, s = (iro.Saido or 0) * bai },
		ima = if mae then mae.ima else ZERO,
		hajime = os.clock(),
		iri = math.max(iri, 1 / 240),
		tamotsu = tamotsu,
		modoshi = math.max(modoshi, 1 / 240),
	}
	if not connection then
		connection = RunService.Heartbeat:Connect(step)
	end
end

-- 一瞬の光。tsuyosa は明るさ（0.1〜0.3）、byo は光っている秒。光った直後に少し沈めてから戻す
function GamenIro.hikari(name: string, tsuyosa: number, byo: number)
	if keigen() then
		return
	end
	local def = Config.GamenIro.Hikari
	local bango = (hikariBango[name] or 0) + 1
	hikariBango[name] = bango
	GamenIro.osu(name, { Akarusa = tsuyosa, Kontorasuto = tsuyosa * def.Kontorasuto }, 1 / 120, byo, def.Modoshi)
	task.delay(byo + 1 / 60, function()
		if hikariBango[name] == bango then
			local s = def.Shizumi
			GamenIro.osu(
				name,
				{ Akarusa = -tsuyosa * s.Akarusa, Kontorasuto = tsuyosa * s.Kontorasuto },
				s.Iri,
				s.Tamotsu,
				s.Modoshi
			)
		end
	end)
end

-- 名前の色の動きを、今の値から modoshi 秒で戻す
function GamenIro.modosu(name: string, modoshi: number)
	local mae = list[name]
	if mae then
		GamenIro.osu(name, {}, modoshi, 0, 1 / 240)
	end
end

return GamenIro
