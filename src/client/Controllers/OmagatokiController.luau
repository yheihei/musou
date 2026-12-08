--!strict
-- アトザの逢魔刻の夕闇の色（#108）。判定と命中はサーバーだけが決め、ここは見た目だけ。
-- 個体（workspace.JoninKotai の子）の Attribute（Kusari.KATA・AT・BAI。JoninKotaiService が型の始めに書き、型を終えると消す）を見張り、
-- 色の重みは ReplicatedStorage.Shared.Omagatoki がサーバーの時間軸で決める。
--
-- - 型の Omagatoki の間、個体から Todoku（Config.luau の Kata 節の OmagatokiMitame）より近い本人の画面に、Lighting の ColorCorrectionEffect で色を掛ける。
--   自分の画面だけで、サーバーの Lighting は変えない
-- - 型がやめられたら、個体から離れたら、YameModori 秒で戻す
-- - 画面が描かれていない間も値が進むよう Heartbeat で動かす。確かめるときは Lighting.Omagatoki の Enabled と Brightness を読む

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local Config = require(ReplicatedStorage.Shared.Config)
local Kata = require(ReplicatedStorage.Shared.Kata)
local Kusari = require(ReplicatedStorage.Shared.Kusari)
local Omagatoki = require(ReplicatedStorage.Shared.Omagatoki)

local OmagatokiController = {}

local FOLDER_NAME = "JoninKotai"
local EFFECT_NAME = "Omagatoki"

local ima = 0
local effect: ColorCorrectionEffect? = nil

local function mokuhyoOf(): number
	local folder = workspace:FindFirstChild(FOLDER_NAME)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not folder or not root then
		return 0
	end
	local def = Config.Kata.OmagatokiMitame
	local serverNow = workspace:GetServerTimeNow()
	local mokuhyo = 0
	for _, child in folder:GetChildren() do
		local at = child:GetAttribute(Kusari.AT)
		local kataId = child:GetAttribute(Kusari.KATA)
		if type(at) ~= "number" or type(kataId) ~= "string" then
			continue
		end
		local entry = Kata.get(kataId)
		local moto = child:FindFirstChild("HumanoidRootPart") :: BasePart?
		if
			not entry
			or not entry.def.Omagatoki
			or not moto
			or (moto.Position - root.Position).Magnitude > def.Todoku
		then
			continue
		end
		local attackSpeed = child:GetAttribute(Kusari.BAI)
		-- 型の速さ（#426。将の強さの組で型を速く出す時にサーバーが個体へ書く）も、サーバーと同じ写しで掛ける
		local timeline = Kata.timelineOf(
			entry.def,
			if type(attackSpeed) == "number" then attackSpeed else 1,
			Kata.kotaiHayasaOf(child)
		)
		mokuhyo = math.max(mokuhyo, Omagatoki.omoOf(def, serverNow - at, ActionState.duration(timeline)))
	end
	return mokuhyo
end

local function step(dt: number)
	local def = Config.Kata.OmagatokiMitame
	local tsugi = Omagatoki.susumu(ima, mokuhyoOf(), dt, def.YameModori)
	if tsugi == ima then
		return
	end
	ima = tsugi
	local current = effect
	if not current then
		local created = Instance.new("ColorCorrectionEffect")
		created.Name = EFFECT_NAME
		created.Parent = Lighting
		effect = created
		current = created
	end
	local iro = Color3.fromRGB(def.Iro[1], def.Iro[2], def.Iro[3])
	current.Enabled = ima > 0
	current.TintColor = Color3.new(1, 1, 1):Lerp(iro, ima)
	current.Brightness = def.Akarusa * ima
	current.Contrast = def.Kontorasuto * ima
	current.Saturation = def.Azayaka * ima
end

function OmagatokiController.start()
	RunService.Heartbeat:Connect(step)
end

return OmagatokiController
