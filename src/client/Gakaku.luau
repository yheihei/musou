--!strict
-- カメラの画角を書く唯一の口（#633）。ほかの所は camera.FieldOfView を書かず、ここへ名前を付けて増減（度。負で寄る）を渡す。
-- 渡された増減を足し合わせ、標準のカメラが位置を決めた後のフレームで、元の画角に足して書く。値は Config.luau の Gakaku 節。
--
-- - osu は一押し（寄る・保つ・戻す秒を渡し、済んだら消える）。同じ名前で押し直すと、今の増減から始める
-- - oku は続く増減（目標と、近づく秒を渡す。0 を渡すと戻って消える）
-- - 距離でなく画角で動かすのは、標準のカメラのズーム・壁の手前へ寄せる処理・ガードの向き合わせを壊さないため
-- - カメラが標準（Custom・Track）でない間（イベントシーン・決着・ロビーの選択）は足さず、元の画角へ戻す
-- - kotei は画角を度で決めて保つ（イベントシーンのショット。#687）。nil を渡すと元の画角へ戻す
-- - OS の「動きを減らす」の設定では動かさない。小さい画面では小さくする
-- - サーバーへ送る視界（CameraViewController）は、下忍を画面の外に出す計算に使うので、寄せても元の画角（motoOf）より狭くしない。
--   広げている間（疾走。#639）は、広がった今の画角を送る

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Ui = require(script.Parent.Ui)

local Gakaku = {}

local STEP_NAME = "Gakaku"

-- 名前ごとの増減。oshi は一押し（kara は押し始めの増減）、なければ続く増減
type Zougen = {
	ima: number,
	oshi: { kara: number, mokuhyo: number, hajime: number, iri: number, tamotsu: number, modoshi: number }?,
	mokuhyo: number,
	byo: number,
}

local zougen: { [string]: Zougen } = {}
local bound = false
-- 増減を足す前の画角。動かしていない間は nil
local moto: number? = nil

-- 決めて保っている画角。無ければ nil
local koteiKaku: number? = nil

local function nameraka(u: number): number
	return u * u * (3 - 2 * u)
end

local function hyojun(camera: Camera): boolean
	return camera.CameraType == Enum.CameraType.Custom or camera.CameraType == Enum.CameraType.Track
end

local function owaru()
	RunService:UnbindFromRenderStep(STEP_NAME)
	bound = false
	local camera = workspace.CurrentCamera
	local mae = moto
	moto = nil
	if camera and mae then
		camera.FieldOfView = mae
	end
end

local function susumeru(z: Zougen, now: number, dt: number): boolean
	local oshi = z.oshi
	if oshi then
		local t = now - oshi.hajime
		if t < oshi.iri then
			z.ima = oshi.kara + (oshi.mokuhyo - oshi.kara) * (t / oshi.iri)
		elseif t < oshi.iri + oshi.tamotsu then
			z.ima = oshi.mokuhyo
		elseif t < oshi.iri + oshi.tamotsu + oshi.modoshi then
			z.ima = oshi.mokuhyo * (1 - nameraka((t - oshi.iri - oshi.tamotsu) / oshi.modoshi))
		else
			return false
		end
		return true
	end
	local yoseru = if z.byo > 0 then 1 - math.exp(-dt * 3 / z.byo) else 1
	z.ima += (z.mokuhyo - z.ima) * yoseru
	return z.mokuhyo ~= 0 or math.abs(z.ima) > 0.02
end

local function step(dt: number)
	local now = os.clock()
	local gokei = 0
	for name, z in zougen do
		if susumeru(z, now, dt) then
			gokei += z.ima
		else
			zougen[name] = nil
		end
	end
	local camera = workspace.CurrentCamera
	if not camera then
		-- カメラが無いコマで終えると、足した画角を戻せない。出るまで待つ
		return
	end
	if koteiKaku then
		camera.FieldOfView = koteiKaku
		return
	end
	local kijun = moto
	if not kijun or next(zougen) == nil then
		owaru()
		return
	end
	if not hyojun(camera) then
		camera.FieldOfView = kijun
		return
	end
	local haba = Config.Gakaku.Haba
	camera.FieldOfView = kijun + math.clamp(gokei, haba[1], haba[2])
end

-- 元の画角を覚えて、毎フレームの処理を始める（もう始めていれば何もしない）
local function tsunagu()
	if bound then
		return
	end
	local camera = workspace.CurrentCamera
	moto = if camera then camera.FieldOfView else nil
	bound = true
	RunService:BindToRenderStep(STEP_NAME, Enum.RenderPriority.Camera.Value + 2, step)
end

local function hajimeru(name: string): Zougen
	local z = zougen[name]
	if not z then
		z = { ima = 0, oshi = nil, mokuhyo = 0, byo = 0 }
		zougen[name] = z
	end
	tsunagu()
	return z
end

-- 画面の大きさと設定で変える増減の倍率。動かさないなら 0
local function bairitsu(): number
	if GuiService.ReducedMotionEnabled then
		return 0
	end
	return if Ui.isSmallScreen() then Config.Gakaku.Chiisai else 1
end

-- 画角を一押しする。do_ は増減（度。負で寄る）、iri・tamotsu・modoshi は寄る・保つ・戻す秒
function Gakaku.osu(name: string, do_: number, iri: number, tamotsu: number, modoshi: number)
	local mokuhyo = do_ * bairitsu()
	if mokuhyo == 0 then
		return
	end
	local z = hajimeru(name)
	z.oshi = {
		kara = z.ima,
		mokuhyo = mokuhyo,
		hajime = os.clock(),
		iri = math.max(iri, 1 / 240),
		tamotsu = tamotsu,
		modoshi = math.max(modoshi, 1 / 240),
	}
	z.mokuhyo = 0
end

-- 画角を増減 do_（度）へ寄せて保つ。byo はおよそ着くまでの秒。0 を渡すと元へ戻して終わる
function Gakaku.oku(name: string, do_: number, byo: number)
	local mokuhyo = do_ * bairitsu()
	if mokuhyo == 0 and not zougen[name] then
		return
	end
	local z = hajimeru(name)
	z.oshi = nil
	z.mokuhyo = mokuhyo
	z.byo = byo
end

-- 画角を kaku 度に決めて保つ。nil を渡すと、元の画角へ戻す
function Gakaku.kotei(kaku: number?)
	if kaku == koteiKaku then
		return
	end
	if kaku then
		tsunagu()
	end
	koteiKaku = kaku
	local camera = workspace.CurrentCamera
	local saki = kaku or moto
	if camera and saki then
		-- カットを切り替えた同じコマから効かせる
		camera.FieldOfView = saki
	end
end

-- 増減を足す前の画角（度）
function Gakaku.motoOf(camera: Camera): number
	return moto or camera.FieldOfView
end

return Gakaku
