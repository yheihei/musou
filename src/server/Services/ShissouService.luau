--!strict
-- 疾走（#639 の PM判断 2026-12-25）。戦闘のフェーズで走り続けているプレイヤーの歩く速さを上げる。入る・続く・解けるの計算は
-- ReplicatedStorage.Shared.Shissou、値は Config.luau の Shissou 節、見た目（画角・上体の前傾・足もとの筆の煙）はクライアントの ShissouController
--
-- - Kankaku ごとの 1 本の見回りで全員を見る。体の速さはサーバーから見た HumanoidRootPart の水平の速さで測る（クライアントの言い値は
--   使わない）
-- - 速さは能力値の補正（PlayerService.addModifierProvider）の倍率で上げ、入った時と解けた時に ActionService.refreshWalkSpeed で
--   当て直す。Humanoid へ直に書かないので、兵站切断・罠の呪い・特技とは掛け合わせになり、行動の間の足止めともぶつからない
-- - 行動（攻撃・チャージ・奥義・ガード・緊急回避・被弾の反応）は、始まったその時に解く（ActionService.started）。歩きを止める行動の
--   間は当て直しても書かれず、行動の終わりに ActionService が解けた後の速さを当てる。ほかの条件は見回りで解く
-- - 戦いのそばでは入らせない（#643。値は Shissou 節の Tatakai）。相手の軍の拠点の中・近くの相手の軍の体（下忍と将）・最後の行動か
--   被弾からの秒を測って渡す。移動にも使う緊急回避と、その入り口のガードは、当たりを受けなければ戦いに数えない。走っていて、まだ疾走していない人だけを調べ、相手の体の
--   表は 1 回の見回りで 1 度だけ作る
-- - 状態は体の Attribute（Shissou.ATTRIBUTE）で全員に知らせる。リーダーに付いてくる人物（TsuijuService）もこれを読む。
--   出現し直した体は、走っていない体から始める
-- - イベントシーンと決着の間は歩く速さを書けない（ActionService.refreshWalkSpeed）。その間に解けた人は覚えておき、書けるように
--   なったら当て直す（当て直さないと、シーンの後に上がった速さが残る）
-- - 窓口の SetShissou で切り替え（切ると今までの速さ）、DumpShissou で今の状態を読む

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Shissou = require(ReplicatedStorage.Shared.Shissou)
local Stats = require(ReplicatedStorage.Shared.Stats)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ActionService = require(script.Parent.ActionService)
local EnemyService = require(script.Parent.EnemyService)
local JoninKotaiService = require(script.Parent.JoninKotaiService)
local KyotenService = require(script.Parent.KyotenService)
local PartyService = require(script.Parent.PartyService)
local PlayerService = require(script.Parent.PlayerService)

local ShissouService = {}

-- 相手の軍
local AITE: Gun.Gun = "Tekigun"
-- 戦いに数えない行動
local IDO_KODO: { [string]: boolean } = { KinkyuKaihi = true, Guard = true }

type Kiroku = {
	-- jotai の体。替わったら（出現し直したら）走っていない状態から始める
	character: Model?,
	jotai: Shissou.Jotai,
	-- 最後に測った水平の速さ、入った回数、疾走していた秒の合計、最後に解けた理由（窓口用）
	hayasa: number,
	kaisuu: number,
	byo: number,
	riyu: string?,
	-- 歩く速さを書けない間に解けたので、書けるようになったら当て直す
	ateru: boolean,
	-- 最後に戦った（行動の最中だった・傷を受けた）時刻と、受けた傷の累計の前の値
	tatakatta: number?,
	hidan: number,
	-- 最後の見回りで、走っているのに戦いのそばで数え直したかと、最後に戦ってからの秒（窓口用）
	tatakai: boolean,
	saigo: number?,
}

local kirokuOf: { [Player]: Kiroku } = {}
-- 窓口の SetShissou の値。nil なら Config の Yuko
local kirikae: boolean? = nil

local HOSEI: { Stats.Modifier } = { { stat = "WalkSpeed", multiply = Config.Shissou.Bai } }
local NASHI: { Stats.Modifier } = {}

local function yukoKa(): boolean
	if kirikae ~= nil then
		return kirikae
	end
	return Config.Shissou.Yuko
end

local function kirokuFor(player: Player): Kiroku
	local aru = kirokuOf[player]
	if aru then
		return aru
	end
	local kiroku: Kiroku = {
		character = nil,
		jotai = Shissou.new(),
		hayasa = 0,
		kaisuu = 0,
		byo = 0,
		riyu = nil,
		ateru = false,
		tatakatta = nil,
		hidan = 0,
		tatakai = false,
		saigo = nil,
	}
	kirokuOf[player] = kiroku
	return kiroku
end

-- 歩く速さを書けるフェーズか（ActionService.refreshWalkSpeed が書かないフェーズの裏返し）
local function kakeruKa(): boolean
	local phase = PartyService.getPhase()
	return phase ~= "Ketchaku" and phase ~= "EventScene"
end

local function ateru(player: Player, kiroku: Kiroku)
	kiroku.ateru = not kakeruKa()
	ActionService.refreshWalkSpeed(player)
end

-- 疾走を解く。走っていない人は、続けて走った秒だけを数え直しにする
local function toku(player: Player, kiroku: Kiroku, riyu: string)
	local shissou = kiroku.jotai.shissou
	kiroku.jotai = Shissou.new()
	if not shissou then
		return
	end
	kiroku.riyu = riyu
	local character = kiroku.character
	if character then
		character:SetAttribute(Shissou.ATTRIBUTE, nil)
	end
	ateru(player, kiroku)
end

-- 相手の軍の生きている体（下忍と将）の位置
local function aiteNoIchi(): { Vector3 }
	local list: { Vector3 } = {}
	for _, mato in EnemyService.getTargets(AITE) do
		table.insert(list, mato.position)
	end
	for _, mato in JoninKotaiService.getTargets(AITE) do
		table.insert(list, mato.position)
	end
	return list
end

-- 戦った時刻を覚える（行動の最中か、前の見回りから傷を受けた）
local function oboeru(player: Player, kiroku: Kiroku, ima: number)
	local hidan = player:GetAttribute("Hidan")
	local kizu = if type(hidan) == "number" then hidan else 0
	local kodo = ActionService.current(player)
	if kizu > kiroku.hidan or (kodo ~= nil and not IDO_KODO[kodo]) then
		kiroku.tatakatta = ima
	end
	kiroku.hidan = kizu
end

-- 位置 ichi から一番近い、相手の軍の体までの水平の距離。aite は相手の軍の体の位置を返す関数
local function tekiKyoriOf(ichi: Vector3, aite: () -> { Vector3 }): number?
	local chikai: number? = nil
	for _, position in aite() do
		local dx, dz = position.X - ichi.X, position.Z - ichi.Z
		local kyori = math.sqrt(dx * dx + dz * dz)
		if not chikai or kyori < chikai then
			chikai = kyori
		end
	end
	return chikai
end

local function jinchiKa(ichi: Vector3): boolean
	local kyotenId = KyotenService.kyotenAt({ x = ichi.X, z = ichi.Z })
	local kyoten = if kyotenId then KyotenService.get(kyotenId) else nil
	return kyoten ~= nil and kyoten.gun == AITE
end

local function hakaru(
	player: Player,
	kiroku: Kiroku,
	sentou: boolean,
	ima: number,
	aite: () -> { Vector3 }
): Shissou.Hakari
	local character = kiroku.character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not humanoid or not root or not root:IsA("BasePart") then
		return { kanou = false, hayasa = 0, sokudo = 0, kuchu = false }
	end
	local kanou = sentou
		and yukoKa()
		and not PartyService.isWaiting(player)
		and ActionService.isAlive(player)
		and ActionService.current(player) == nil
	local velocity = root.AssemblyLinearVelocity
	local hayasa = math.sqrt(velocity.X * velocity.X + velocity.Z * velocity.Z)
	local hakari: Shissou.Hakari = {
		kanou = kanou,
		hayasa = hayasa,
		sokudo = humanoid.WalkSpeed,
		kuchu = false,
	}
	-- 空中か（光線で見ることがある）と戦いの様子は入る時だけに使うので、走っていて、まだ疾走していない人だけ調べる
	if kanou and not kiroku.jotai.shissou and hayasa >= humanoid.WalkSpeed * Config.Shissou.Hairu.Wariai then
		local tatakatta = kiroku.tatakatta
		hakari.kuchu = ActionService.isAirborne(player)
		hakari.jinchi = jinchiKa(root.Position)
		hakari.tekiKyori = tekiKyoriOf(root.Position, aite)
		hakari.saigo = if tatakatta then ima - tatakatta else nil
	end
	return hakari
end

local function minaosu(player: Player, sentou: boolean, dt: number, aite: () -> { Vector3 })
	local kiroku = kirokuFor(player)
	local character = player.Character
	if kiroku.character ~= character then
		kiroku.character = character
		kiroku.jotai = Shissou.new()
	end
	local ima = os.clock()
	oboeru(player, kiroku, ima)
	local hakari = hakaru(player, kiroku, sentou, ima, aite)
	kiroku.hayasa = hakari.hayasa
	kiroku.tatakai = Shissou.tatakaiKa(hakari, Config.Shissou)
	kiroku.saigo = hakari.saigo
	local tsugi, riyu = Shissou.susumeru(kiroku.jotai, hakari, dt, Config.Shissou)
	if riyu then
		toku(player, kiroku, riyu)
	else
		local haitta = tsugi.shissou and not kiroku.jotai.shissou
		kiroku.jotai = tsugi
		if haitta and character then
			kiroku.kaisuu += 1
			ateru(player, kiroku)
			character:SetAttribute(Shissou.ATTRIBUTE, true)
		elseif tsugi.shissou then
			kiroku.byo += dt
		end
	end
	if kiroku.ateru and kakeruKa() then
		ateru(player, kiroku)
	end
end

local function minaosuAll(dt: number)
	local sentou = PartyService.getPhase() == "Battle"
	local ichi: { Vector3 }? = nil
	local function aite(): { Vector3 }
		local list = ichi or aiteNoIchi()
		ichi = list
		return list
	end
	for _, player in Players:GetPlayers() do
		minaosu(player, sentou, dt, aite)
	end
end

local function round(value: number): number
	return math.round(value * 100) / 100
end

local function describe(): { [string]: any }
	local players = {}
	for _, player in Players:GetPlayers() do
		local kiroku = kirokuFor(player)
		local character = player.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		table.insert(players, {
			name = player.Name,
			shissou = kiroku.jotai.shissou,
			hayasa = round(kiroku.hayasa),
			walkSpeed = if humanoid then round(humanoid.WalkSpeed) else nil,
			hashiri = round(kiroku.jotai.hashiri),
			tatakai = kiroku.tatakai,
			saigo = if kiroku.saigo then round(kiroku.saigo) else nil,
			kaisuu = kiroku.kaisuu,
			byo = round(kiroku.byo),
			riyu = kiroku.riyu,
		})
	end
	return { yuko = yukoKa(), bai = Config.Shissou.Bai, phase = PartyService.getPhase(), players = players }
end

local function registerDebugCommands()
	DebugCommand.register(
		"SetShissou",
		"<on|off|default>",
		"疾走（#639。戦闘で走り続けると歩く速さが上がる）を切り替える。off は今までの速さで、疾走している人は次の見回り（0.1 秒）で"
			.. "解ける。default で Config の Shissou 節の Yuko に戻す。テストプレイを止めれば消える",
		function(value)
			local text = string.lower(tostring(value))
			if text == "default" then
				kirikae = nil
			elseif text == "on" or text == "true" then
				kirikae = true
			elseif text == "off" or text == "false" then
				kirikae = false
			else
				error("on か off か default を指定する", 0)
			end
			return `Shissou を {text} にした`
		end
	)
	DebugCommand.register(
		"DumpShissou",
		"",
		"疾走（#639）の状態を JSON で返す。使っているか yuko・倍率 bai・フェーズ phase と、プレイヤーごと（players）の、疾走中か shissou・"
			.. "サーバーから見た体の水平の速さ hayasa・今の歩く速さ walkSpeed・疾走に入る前の続けて走った秒 hashiri・走っているが"
			.. "戦いのそばで数え直しか tatakai・最後に戦ってからの秒 saigo（走っている間だけ）・入室してから入った回数 kaisuu と疾走していた秒 byo・最後に解けた理由 riyu"
			.. "（Kodo:<行動> 行動を始めた・Jama 倒れた・戦闘でない・切った・Osoi 止まったか大きく遅くなった・Ashidome 歩く速さを落とされた）",
		function()
			return HttpService:JSONEncode(describe())
		end
	)
end

function ShissouService.start()
	registerDebugCommands()
	PlayerService.addModifierProvider(function(player: Player): { Stats.Modifier }
		local kiroku = kirokuOf[player]
		-- 出現し直した体には、前の体の疾走を持ち越さない（見回りが体の替わったのに気付く前に、出現の処理が速さを当てる）
		if kiroku and kiroku.jotai.shissou and kiroku.character == player.Character then
			return HOSEI
		end
		return NASHI
	end)
	ActionService.started:Connect(function(player: Player, action: string)
		local kiroku = kirokuOf[player]
		if kiroku then
			toku(player, kiroku, `Kodo:{action}`)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		kirokuOf[player] = nil
	end)
	task.spawn(function()
		local mae = os.clock()
		while true do
			task.wait(Config.Shissou.Kankaku)
			local ima = os.clock()
			-- サーバーが詰まった後の長い 1 回で、走った秒をまとめて足さない
			local dt = math.min(ima - mae, Config.Shissou.Kankaku * 2)
			mae = ima
			-- 1 回の失敗で止まらないよう、失敗は警告にして次の間隔で続ける
			local ok, err = pcall(minaosuAll, dt)
			if not ok then
				warn(`ShissouService: 疾走を見直せなかった: {err}`)
			end
		end
	end)
end

return ShissouService
