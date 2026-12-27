--!strict
-- 首領との一騎打ち（#654 の本人の依頼 2026-12-26「ずっとこはくと咲耶は戦ってるの。で咲耶が苦戦し始めたら苦戦してるみたいなセリフ出して、
-- 早くさくやを助けろみたいな情報出して」）。配置の部隊の欄 ikkiuchi（Haichi.luau）を書いた部隊の将を、相手の軍の首領と戦わせる。
-- 計算は Ikkiuchi.luau。ステージ ID では分けない
--
-- - 将の体は、首領を先に狙う（JoninService.setNeraiSho。#651 の伏兵の頭と同じ決まり。プレイヤーに斬られたら、しばらくそちらを向く）
-- - 首領の体が出ていない間は、将どうしの式で首領の体力を減らす（下限まで。出ている間は型の当たりだけ）
-- - 門 mon が閉じている間は、2 人の体力に下限を付け、拠点 kyoten の耐久を減らさない（助けに入れない間に負け・勝ちが決まらない）
-- - 首領の体力が半分（Config.luau の SenkyoSerifu 節の HanbunRate）を切ったら、苦戦の台詞（SenkyoSerifu.luau の TairyokuHanbun）の
--   後に、「<名前>が危ない！ 救援を」の知らせを 1 回だけ出す（台詞が先。本人 2026-12-06。間は Kyuchi 節の SukueMaByo）
--
-- 窓口
-- - DumpIkkiuchi で、組ごとの今の様子を JSON で返す

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local Ikkiuchi = require(ReplicatedStorage.Shared.Ikkiuchi)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local JoninHidame = require(ReplicatedStorage.Shared.JoninHidame)
local SenkyoSerifu = require(ReplicatedStorage.Shared.SenkyoSerifu)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local SentoTomari = require(script.Parent.Parent.SentoTomari)
local JoninService = require(script.Parent.JoninService)
local KyotenService = require(script.Parent.KyotenService)
local MonService = require(script.Parent.MonService)
local StageService = require(script.Parent.StageService)
local TsuijuService = require(script.Parent.TsuijuService)

local IkkiuchiService = {}

type Kumi = {
	sho: string,
	teigi: Haichi.Ikkiuchi,
	-- 門が閉じている間の守り（体力の下限と拠点の耐久）を付けているか
	mamori: boolean,
	-- 危ない知らせを出したか（1 出撃 1 回）
	shirase: boolean,
}

local kumiList: { Kumi } = {}
-- 出撃ごとの番号。前の出撃の遅らせた知らせを出さない
local bango = 0

local function setMamori(kumi: Kumi, mamori: boolean)
	kumi.mamori = mamori
	KyotenService.setMamori(kumi.teigi.kyoten, mamori)
	for _, id in { kumi.sho, kumi.teigi.aite } do
		local jonin = JoninService.get(id)
		JoninService.setShita(id, if mamori and jonin then Ikkiuchi.shitaOf(jonin.stats.MaxHealth) else nil)
	end
end

local function susumeru(dt: number)
	if StageService.getPhase() ~= "Battle" then
		return
	end
	-- 見せ場で戦場を止めている間（#680）は進めない
	if SentoTomari.chuKa() then
		return
	end
	for _, kumi in kumiList do
		local mamori = MonService.isAki(kumi.teigi.mon) == false
		if kumi.mamori ~= mamori then
			setMamori(kumi, mamori)
		end
		local sho, aite = JoninService.get(kumi.sho), JoninService.get(kumi.teigi.aite)
		if not sho or not aite or Jonin.isDefeated(sho) or Jonin.isDefeated(aite) then
			JoninService.setNeraiSho(kumi.sho, nil)
			continue
		end
		JoninService.setNeraiSho(kumi.sho, kumi.teigi.aite)
		if JoninService.isKotai(aite.id) then
			continue
		end
		local value = Ikkiuchi.susumeru(JoninService.sideOf(sho), JoninService.sideOf(aite), aite.stats.MaxHealth, dt)
		if value < aite.health then
			JoninService.setHealth(aite.id, value, nil, JoninHidame.keisanOf(nil, { sho.id }))
		end
	end
end

local function onHealthChanged(id: string, before: number, after: number, max: number)
	for _, kumi in kumiList do
		if kumi.teigi.aite ~= id or kumi.shirase or after <= 0 then
			continue
		end
		if not SenkyoSerifu.crossedBelow(before, after, max * Config.SenkyoSerifu.HanbunRate) then
			continue
		end
		kumi.shirase = true
		local ima = bango
		task.delay(Config.Kyuchi.SukueMaByo, function()
			local aite = JoninService.get(id)
			if ima == bango and StageService.getPhase() == "Battle" and aite and not Jonin.isDefeated(aite) then
				TsuijuService.shiraseHinshi(aite.id)
			end
		end)
	end
end

local function clear()
	bango += 1
	table.clear(kumiList)
end

local function onStarted(info: StageService.StartInfo)
	clear()
	local haichi = Haichi.get(info.stageId)
	for _, butai in if haichi then haichi.butai else {} do
		local teigi, sho = butai.ikkiuchi, butai.jonin
		if teigi and sho then
			-- 守りは最初の見回り（susumeru）で付ける。ここで付けると、上忍と拠点の作り直しが後になった時に外れる
			table.insert(kumiList, { sho = sho, teigi = teigi, mamori = false, shirase = false })
		end
	end
end

function IkkiuchiService.start()
	DebugCommand.register(
		"DumpIkkiuchi",
		"",
		"首領との一騎打ち（#654）の組ごとの様子を JSON で返す",
		function()
			local list = {}
			for _, kumi in kumiList do
				local sho, aite = JoninService.get(kumi.sho), JoninService.get(kumi.teigi.aite)
				table.insert(list, {
					sho = kumi.sho,
					shoHealth = if sho then math.round(sho.health) else nil,
					aite = kumi.teigi.aite,
					aiteHealth = if aite then math.round(aite.health) else nil,
					aiteMax = if aite then aite.stats.MaxHealth else nil,
					karada = JoninService.isKotai(kumi.teigi.aite),
					mamori = kumi.mamori,
					shirase = kumi.shirase,
					nerai = JoninService.neraiShoOf(kumi.sho),
				})
			end
			return HttpService:JSONEncode(list)
		end
	)
	StageService.started:Connect(onStarted)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			clear()
		end
	end)
	JoninService.healthChanged:Connect(onHealthChanged)
	task.spawn(function()
		local mae = os.clock()
		while true do
			task.wait(Config.Ikkiuchi.Interval)
			local now = os.clock()
			-- 止まっていた間（イベントシーンなど）の分をまとめて減らさない
			local dt = math.min(now - mae, Config.Ikkiuchi.Interval * 2)
			mae = now
			local ok, problem = pcall(susumeru, dt)
			if not ok then
				warn(`[Ikkiuchi] 見回りが失敗した: {problem}`)
			end
		end
	end)
end

return IkkiuchiService
