--!strict
-- 自分の攻撃が当たった手応え（#633 の PM判断 2026-12-25）。サーバーの CombatService が本人の Player に書く合図（Tegotae.luau）を読み、
-- 体の動きの止め（MitameDokei）・カメラの揺れ（KameraYureController）・画角の一押し（Gakaku）・手元の振動（Shindo）に 1 度に配る。
-- 判定と命中はサーバーが決め、ここは本人の画面の見た目だけを動かす。
--
-- - 合図は判定から通信の片道だけ遅れて届く。届いた時の姿で止めるので、打つ姿を少し過ぎた所で止まる（当たった体の白い光・
--   のけぞり・当たりの音も同じだけ遅れて届くので、そろって見える）
-- - 合図の行動が、もう次の行動に替わっていたら体は止めない（揺れと画角は当たりの知らせとして出す）。奥義の途中と、遅れて届く
--   締めの合図（Tegotae.TOMENAI）も同じ
-- - OS の「動きを減らす」の設定と演出の軽減（GekihaEnshutsu）では、どれも出さない
-- - 出した数と一番大きい遅れは、workspace の TegotaeKiroku の Attribute に書く（0.03 秒の止めは録画に写りにくいので、数で確かめる）

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local GekihaEnshutsu = require(ReplicatedStorage.Shared.GekihaEnshutsu)
local KameraYure = require(ReplicatedStorage.Shared.KameraYure)
local Tegotae = require(ReplicatedStorage.Shared.Tegotae)
local Gakaku = require(script.Parent.Parent.Gakaku)
local MitameDokei = require(script.Parent.Parent.MitameDokei)
local Shindo = require(script.Parent.Parent.Shindo)
local KameraYureController = require(script.Parent.KameraYureController)

local TegotaeController = {}

local player = Players.LocalPlayer
local yure = KameraYure.new()
local kiroku: Folder

local function kazoeru(name: string)
	kiroku:SetAttribute(name, ((kiroku:GetAttribute(name) :: number?) or 0) + 1)
end

-- 確かめる用の倍率（窓口の SetTegotae）
local function baiOf(name: string): number
	local value = workspace:GetAttribute(name)
	return if type(value) == "number" then math.max(value, 0) else 1
end

local function bukishuOf(character: Model): string
	local id = character:GetAttribute("CharacterId")
	local definition = if type(id) == "string" then Characters.get(id) else nil
	return definition and definition.bukishu or "Shuriken"
end

local function tomeru(character: Model, bukishu: string, aizu: Tegotae.Aizu)
	if aizu.hajime == Tegotae.TOMENAI then
		return
	end
	local hajime = character:GetAttribute("ActionStartedAt")
	if type(hajime) ~= "number" or character:GetAttribute("Action") == nil then
		return
	end
	if not Tegotae.onajiKa(hajime, aizu.hajime) then
		kazoeru("TomeOkure")
		return
	end
	local byo = Tegotae.tomeOf(bukishu, aizu) * baiOf(Tegotae.BAI.Tome)
	if byo <= 0 then
		return
	end
	MitameDokei.tomeru(hajime, byo)
	kazoeru(`Tome{aizu.omosa}`)
	local saidai = math.max(
		(kiroku:GetAttribute("SaidaiZureMs") :: number?) or 0,
		math.floor(MitameDokei.zureOf(hajime, byo) * 1000 + 0.5)
	)
	kiroku:SetAttribute("SaidaiZureMs", saidai)
end

local function uketoru(aizu: Tegotae.Aizu)
	local character = player.Character
	if not character then
		return
	end
	local keigen =
		GekihaEnshutsu.isKeigen(player:GetAttribute(GekihaEnshutsu.KEIGEN_ATTRIBUTE), GuiService.ReducedMotionEnabled)
	if keigen then
		return
	end
	local bukishu = bukishuOf(character)
	tomeru(character, bukishu, aizu)
	local tsuyosa = KameraYure.tsuyosaOf(bukishu, aizu.omosa, aizu.kazu) * baiOf(Tegotae.BAI.Yure)
	if KameraYure.yurusu(yure, os.clock(), tsuyosa) then
		KameraYureController.kasaneru(tsuyosa, KameraYure.katachiOf(tsuyosa))
		kazoeru("Yure")
	end
	if aizu.omosa ~= "Karui" then
		local oshi = if aizu.omosa == "Ougi" then Config.Tegotae.Gakaku.Ougi else Config.Tegotae.Gakaku.Shime
		Gakaku.osu("Tegotae", oshi.Do * baiOf(Tegotae.BAI.Gakaku), oshi.Iri, oshi.Tamotsu, oshi.Modoshi)
		kazoeru("Gakaku")
		Shindo.narasu(if aizu.omosa == "Ougi" then "Ougi" else "Shime")
	end
end

function TegotaeController.start()
	kiroku = Instance.new("Folder")
	kiroku.Name = "TegotaeKiroku"
	kiroku.Parent = workspace
	player:GetAttributeChangedSignal(Tegotae.ATTRIBUTE):Connect(function()
		local aizu = Tegotae.yomu(player:GetAttribute(Tegotae.ATTRIBUTE))
		if aizu then
			uketoru(aizu)
		end
	end)
end

return TegotaeController
