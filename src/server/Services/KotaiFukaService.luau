--!strict
-- 下忍の個体の上限を比べる負荷の記録（#76 の PM判断 2026-10-21。サーバー全体の上限 MaxKotai を 40 → 48 → 60 で比べ、15:49 の
-- 判断で既定を 60 に、2026-10-24 09:38 の判断（本人の指示）で 80 にした。上げた後の負荷と、40・48・60 との比べにも使う）。
-- 数え方は ReplicatedStorage.Shared.KotaiFuka、値は Config.luau の KotaiFuka 節にある。上限の切り替え（窓口の SetMaxKotai）は
-- GeninKotaiService が持つ。ゲームの動きは変えず、数えるだけにする。
--
-- 記録
-- - 窓口の StartKotaiFuka [ラベル] で始め（前の記録は止めて捨てる）、DumpKotaiFuka で始めてから今までを JSON で返す（stop を渡すと
--   止めてから返す）。戦闘のフェーズが終わったとき・MaxByo 秒を過ぎたときも止め、次に始めるまで残す。戦闘のフェーズでなければ始めない
-- - 暖機（出撃してから場面に着いて敵が出そろうまで）は記録に入れず、比べる区間（60 秒以上）だけを始めてから読む
-- - 記録の間だけ、GeninKotaiService・EnemyService・CombatService に知らせる関数を登録し、止めたら外す
--
-- 数えるもの
-- - Heartbeat ごと: サーバーの Heartbeat の間隔（ミリ秒）
-- - Interval ごと: 両軍の下忍の個体の数・倒れた姿を見せている体・プールにある体・窓口で出した体・上忍と首領の個体の数と、
--   出撃メンバーごとの攻撃の届く範囲（KogekiKyori）・近く（ChikakuKyori）・画面の中（サーバーが受けたカメラの視界の推定。遮る物は
--   見ない）の敵軍の下忍の数、近くに攻撃できる敵軍の下忍がいない連続の秒（空白）、Stats の値（読めない値は省く）
-- - MemoryInterval ごと: メモリ（全体とタグごと。Studio では Studio 全体の値を含む）と Instance の数
-- - 出し入れの判断ごと（GeninKotaiService.setShindanListener）: 上限・まとまりの枠と需要・上限に届かない数の内訳・
--   出した数と戻した数・判断にかかった時間。記録の間に上限を替えたら、その秒と上限を残す
-- - 下忍の体（EnemyService.setFukaListener）: 考える処理の時間と、プールが空で新しく作った体（先読みでない生成）と作るのにかかった時間
-- - プレイヤーの攻撃の判定ごと（CombatService.setHanteiListener）: 当てた数と倒した下忍の数（技ごと・1回の技ごとにも）
-- - プレイヤーが倒した体（EnemyService.gekiha）: 撃破/分と、1 秒の中の撃破の一番多い数
-- - 時間の内訳（#76 の PM判断 2026-10-21 11:50）: Interval ごとに、出撃メンバーごとの交戦・上忍と首領・移動・手待ちの秒と、
--   空白の中の移動・手待ちの秒、撃破の後の空白（増援の再出現の時間）。出撃メンバーが近くの下忍を倒した時刻はメンバーごとに覚える
-- - 上限の滞在と需要の山: 出し入れの判断ごとに、上限に届いた判断の続きと、需要がしきい値以上の回数・BamenJuyo を超えた場面
--   （場面の中で需要が一番多い判断の出撃メンバーの位置と一番近い拠点）。上限に届いたかは判断のときの今の上限で数え、
--   BamenJuyo（旧既定の上限 40。10/21 の記録と比べる値）を超えたことと分ける
-- - クライアントの同時記録: 始めたら出撃メンバーの Player の Attribute の KotaiFukaBango（記録の番号）と KotaiFukaKiroku
--   （ラベル）を書き、止めたら KotaiFukaKiroku を消す。クライアント（KotaiFukaController）は同じ区間の描画と入力の反応を数え、
--   止まったらまとめを LocalPlayer の Attribute の KotaiFukaClient に書く（サーバーには送らない）

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StatsService = game:GetService("Stats")

local CameraView = require(ReplicatedStorage.Shared.CameraView)
local Config = require(ReplicatedStorage.Shared.Config)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local KotaiFuka = require(ReplicatedStorage.Shared.KotaiFuka)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local CameraViewService = require(script.Parent.CameraViewService)
local CombatService = require(script.Parent.CombatService)
local EnemyService = require(script.Parent.EnemyService)
local GeninKotaiService = require(script.Parent.GeninKotaiService)
local JoninKotaiService = require(script.Parent.JoninKotaiService)
local KyotenService = require(script.Parent.KyotenService)
local StageService = require(script.Parent.StageService)

local KotaiFukaService = {}

-- Interval ごとに Stats から読む値（読めない値は省く）
local STATS_NAMES = {
	"HeartbeatTimeMs",
	"PhysicsStepTimeMs",
	"DataSendKbps",
	"DataReceiveKbps",
	"PrimitivesCount",
	"MovingPrimitivesCount",
	"ContactsCount",
}
-- MemoryInterval ごとに調べるメモリのタグ（Enum.DeveloperMemoryTag の名前。読めないタグは省く）
local MEMORY_TAGS = { "Instances", "LuaHeap", "Script", "PhysicsCollision", "PhysicsParts", "Animation", "Signals" }
-- 撃破と新しく作った体の山を数える幅（秒）
local YAMA_HABA = 1
-- クライアントの同時記録に知らせる Player の Attribute（記録の番号とラベル）と、クライアントがまとめを書く Attribute の名前
local BANGO_ATTRIBUTE = "KotaiFukaBango"
local KIROKU_ATTRIBUTE = "KotaiFukaKiroku"
local CLIENT_ATTRIBUTE = "KotaiFukaClient"

-- 1回の記録。時刻は os.clock、秒は記録を始めてからの秒
type Kiroku = {
	label: string,
	-- 記録の番号（クライアントが同じラベルの記録を見分ける）と、始めや止めを知らせた出撃メンバー
	bango: number,
	players: { Player },
	stage: string?,
	startedAt: number,
	stoppedAt: number?,
	-- 止めた理由（Stop は窓口、Phase は戦闘のフェーズの終わり、Jikan は MaxByo、Saikai は次の記録を始めた）
	owari: string?,
	-- 始めたときの設定と、記録の間に替えた上限（[秒, 上限] の並び）
	settei: { [string]: any },
	setteiRireki: { { number } },
	lastCap: number,
	-- 標本（ミリ秒）: Heartbeat の間隔・下忍の体の考える処理・出し入れの判断
	heartbeat: { number },
	think: { number },
	tickMs: { number },
	-- 標本（数）: Interval ごとの体の数
	tekigun: { number },
	mikatagun: { number },
	zentai: { number },
	taoreta: { number },
	madoguchi: { number },
	jonin: { number },
	poolTekigun: { number },
	poolMikatagun: { number },
	-- 標本（数）: 出撃メンバーごとの周りの敵軍の下忍
	kogeki: { number },
	chikaku: { number },
	gamen: { number },
	-- 標本（数）: 出し入れの判断ごとのまとまりの枠・需要・味方軍の上限・味方軍の目標
	quota: { number },
	demand: { number },
	mikataCap: { number },
	mikataTarget: { number },
	todokanai: KotaiFuka.TodokanaiKiroku,
	-- 出した数・戻した数の合計と、1回の判断の一番多い数
	dashita: number,
	dashitaSaidai: number,
	modoshita: number,
	modoshitaSaidai: number,
	-- プールが空で新しく作った体の数（軍ごと）と、作るのにかかった時間・作った秒
	shinki: { [Gun.Gun]: number },
	shinkiMs: { number },
	shinkiAt: { number },
	-- 出撃メンバーの名前ごとの空白
	kuhaku: { [string]: KotaiFuka.Kuhaku },
	-- プレイヤーが倒した下忍の数・ほかの体（窓口で出した上忍）の数と、下忍を倒した秒
	gekiha: number,
	gekihaSonota: number,
	gekihaAt: { number },
	hantei: KotaiFuka.Hantei,
	-- Stats の値とメモリの標本（名前ごと）
	stats: { [string]: { number } },
	memory: { [string]: { number } },
	-- 出撃メンバーの名前ごとの時間の内訳と、出撃メンバーがそのメンバーの近くの下忍を最後に倒した時刻（os.clock）
	jikan: { [string]: KotaiFuka.Jikan },
	gekihaChikaku: { [string]: number },
	-- 標本（数）: 攻撃の届く範囲に下忍がいた間（交戦）の、攻撃の届く範囲と近くの敵軍の下忍の数
	sentoKogeki: { number },
	sentoChikaku: { number },
	-- 需要の山と、場所を調べるときの拠点の名前（ステージの配置の構成から）
	juyo: KotaiFuka.Juyo,
	kyotenNames: { [string]: string },
}

-- 今の記録（止めた後も、次に始めるまで残す）
local kiroku: Kiroku? = nil
-- 記録に振る番号（ラベルを省いたときの名前）
local kirokuCount = 0
local heartbeatConnection: RBXScriptConnection? = nil

local function round(value: number, digits: number): number
	local scale = 10 ^ digits
	return math.round(value * scale) / scale
end

local function append(lists: { [string]: { number } }, name: string, value: number?)
	if value == nil then
		return
	end
	local list = lists[name]
	if not list then
		list = {}
		lists[name] = list
	end
	table.insert(list, value)
end

-- Stats の値を名前で読む。読めなければ（無い・権限が無い）nil
local function readStat(name: string): number?
	local ok, value = pcall(function(): any
		return (StatsService :: any)[name]
	end)
	return if ok and type(value) == "number" then value else nil
end

-- タグのメモリ（MB）を読む。読めなければ nil
local function readMemoryTag(tag: string): number?
	local ok, value = pcall(function(): any
		return StatsService:GetMemoryUsageMbForTag((Enum.DeveloperMemoryTag :: any)[tag])
	end)
	return if ok and type(value) == "number" then value else nil
end

-- 記録を止める（2回目からは何もしない）。今の記録なら、登録した関数を外す
local function stop(k: Kiroku, reason: string)
	if k.stoppedAt then
		return
	end
	k.stoppedAt = os.clock()
	k.owari = reason
	-- クライアントの同時記録を止める（クライアントがまとめを書く）
	for _, player in k.players do
		if player.Parent then
			player:SetAttribute(KIROKU_ATTRIBUTE, nil)
		end
	end
	if kiroku == k then
		local connection = heartbeatConnection
		if connection then
			connection:Disconnect()
			heartbeatConnection = nil
		end
		EnemyService.setFukaListener(nil)
		GeninKotaiService.setShindanListener(nil)
		CombatService.setHanteiListener(nil)
	end
end

-- 倒れていない出撃メンバーの位置と、一番近い拠点（需要の山の場面に残す）
local function bashoOf(k: Kiroku): { { [string]: any } }
	local kyoten: { KotaiFuka.KyotenIchi } = {}
	for _, state in KyotenService.list() do
		local center = KyotenService.centerOf(state.id)
		if center then
			table.insert(kyoten, {
				id = state.id,
				name = k.kyotenNames[state.id] or state.id,
				gun = state.gun,
				x = center.x,
				z = center.z,
			})
		end
	end
	local result = {}
	for _, member in StageService.getMembers() do
		local character = member.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and humanoid and humanoid.Health > 0 then
			local here = root.Position
			local nearest, kyori = KotaiFuka.chikaiKyoten({ x = here.X, z = here.Z }, kyoten)
			table.insert(result, {
				name = member.Name,
				x = round(here.X, 1),
				z = round(here.Z, 1),
				kyoten = if nearest then { id = nearest.id, name = nearest.name, gun = nearest.gun } else nil,
				kyori = if kyori then round(kyori, 1) else nil,
			})
		end
	end
	return result
end

-- 出し入れの1回の判断の様子を足す
local function onShindan(k: Kiroku, shindan: KotaiFuka.Shindan)
	if shindan.cap ~= k.lastCap then
		k.lastCap = shindan.cap
		table.insert(k.setteiRireki, { round(os.clock() - k.startedAt, 1), shindan.cap })
	end
	KotaiFuka.addTodokanai(k.todokanai, KotaiFuka.todokanai(shindan), Config.GeninKotai.Interval)
	local params = Config.KotaiFuka
	KotaiFuka.addJuyo(k.juyo, os.clock() - k.startedAt, shindan, params.BamenJuyo, params.BamenMax, function(): any
		return bashoOf(k)
	end)
	table.insert(k.tickMs, shindan.ms)
	table.insert(k.quota, shindan.quota)
	table.insert(k.demand, shindan.demand)
	table.insert(k.mikataCap, shindan.mikataCap)
	table.insert(k.mikataTarget, shindan.mikataTarget)
	k.dashita += shindan.spawned
	k.dashitaSaidai = math.max(k.dashitaSaidai, shindan.spawned)
	k.modoshita += shindan.returned
	k.modoshitaSaidai = math.max(k.modoshitaSaidai, shindan.returned)
end

-- 記録の間だけ、各サービスに知らせる関数を登録する
local function attach(k: Kiroku)
	heartbeatConnection = RunService.Heartbeat:Connect(function(dt: number)
		table.insert(k.heartbeat, dt * 1000)
	end)
	EnemyService.setFukaListener({
		think = function(ms: number)
			table.insert(k.think, ms)
		end,
		fresh = function(gun: Gun.Gun, ms: number)
			k.shinki[gun] += 1
			table.insert(k.shinkiMs, ms)
			table.insert(k.shinkiAt, os.clock() - k.startedAt)
		end,
	})
	GeninKotaiService.setShindanListener(function(shindan: KotaiFuka.Shindan)
		onShindan(k, shindan)
	end)
	CombatService.setHanteiListener(
		function(player: Player, waza: string, hajime: number, ateta: number, taoshita: number)
			KotaiFuka.addHantei(k.hantei, `{player.UserId}:{hajime}`, waza, ateta, taoshita)
		end
	)
end

-- Interval ごとに、体の数・出撃メンバーの周りの敵軍の下忍・空白・Stats の値を数える
local function sample(k: Kiroku)
	local now = os.clock()
	local params = Config.KotaiFuka
	local snapshot = EnemyService.fukaSnapshot()
	local teki, mikata = snapshot.kotai.Tekigun, snapshot.kotai.Mikatagun
	table.insert(k.tekigun, teki)
	table.insert(k.mikatagun, mikata)
	table.insert(k.zentai, teki + mikata)
	table.insert(k.taoreta, snapshot.taoreta)
	table.insert(k.madoguchi, snapshot.madoguchi)
	table.insert(k.poolTekigun, snapshot.pool.Tekigun)
	table.insert(k.poolMikatagun, snapshot.pool.Mikatagun)
	table.insert(k.jonin, #JoninKotaiService.getTargets("Tekigun") + #JoninKotaiService.getTargets("Mikatagun"))

	local points: { KotaiFuka.Point } = {}
	for _, position in snapshot.tekiGenin do
		table.insert(points, { x = position.X, z = position.Z })
	end
	-- 敵軍の上忍と首領の個体（攻撃の届く範囲にいれば、時間の内訳の上忍・首領）
	local jonin: { KotaiFuka.Point } = {}
	for _, target in JoninKotaiService.getTargets("Tekigun") do
		table.insert(jonin, { x = target.position.X, z = target.position.Z })
	end
	local counted: { [string]: boolean } = {}
	for _, member in StageService.getMembers() do
		local character = member.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and humanoid and humanoid.Health > 0 then
			local here = root.Position
			local point = { x = here.X, z = here.Z }
			local kogeki, chikaku = KotaiFuka.chikakuOf(point, points, params.KogekiKyori, params.ChikakuKyori)
			table.insert(k.kogeki, kogeki)
			table.insert(k.chikaku, chikaku)
			if kogeki > 0 then
				table.insert(k.sentoKogeki, kogeki)
				table.insert(k.sentoChikaku, chikaku)
			end
			local joninKogeki = KotaiFuka.chikakuOf(point, jonin, params.KogekiKyori, params.ChikakuKyori)
			local jikan = k.jikan[member.Name]
			if not jikan then
				jikan = KotaiFuka.newJikan()
				k.jikan[member.Name] = jikan
			end
			KotaiFuka.susumeJikan(
				jikan,
				{ t = now, x = here.X, z = here.Z, kogeki = kogeki, chikaku = chikaku, jonin = joninKogeki > 0 },
				k.gekihaChikaku[member.Name],
				params.IdouSokudo,
				params.GekihaGo
			)
			counted[member.Name] = true
			local view = CameraViewService.viewOf(member)
			if view then
				local gamen = 0
				for _, position in snapshot.tekiGenin do
					if CameraView.sees(view, position, Config.GeninKotai.ViewMargin, Config.CameraView.FarDistance) then
						gamen += 1
					end
				end
				table.insert(k.gamen, gamen)
			end
			local kuhaku = k.kuhaku[member.Name]
			if not kuhaku then
				kuhaku = KotaiFuka.newKuhaku()
				k.kuhaku[member.Name] = kuhaku
			end
			KotaiFuka.updateKuhaku(kuhaku, now, chikaku > 0, params.KuhakuMin)
		end
	end
	-- 倒れたか区画の外にいて数えなかったメンバーは、次に数えるまで時間の内訳に入れない
	for name, jikan in k.jikan do
		if not counted[name] then
			KotaiFuka.yasumuJikan(jikan)
		end
	end

	for _, name in STATS_NAMES do
		append(k.stats, name, readStat(name))
	end
end

-- MemoryInterval ごとに、メモリと Instance の数を調べる
local function sampleMemory(k: Kiroku)
	local ok, total = pcall(function(): any
		return StatsService:GetTotalMemoryUsageMb()
	end)
	append(k.memory, "Total", if ok and type(total) == "number" then total else nil)
	for _, tag in MEMORY_TAGS do
		append(k.memory, tag, readMemoryTag(tag))
	end
	append(k.memory, "InstanceCount", readStat("InstanceCount"))
end

-- Interval ごとに数え、MaxByo 秒を過ぎたら止める（今の記録でなくなるか、止めたら抜ける）
local function startLoop(k: Kiroku)
	task.spawn(function()
		local nextMemory = 0
		while kiroku == k and k.stoppedAt == nil do
			local ok, err = pcall(sample, k)
			if not ok then
				warn(`KotaiFukaService: 負荷の記録を数えられなかった: {err}`)
			end
			local now = os.clock()
			if now >= nextMemory then
				nextMemory = now + Config.KotaiFuka.MemoryInterval
				local memoryOk, memoryErr = pcall(sampleMemory, k)
				if not memoryOk then
					warn(`KotaiFukaService: メモリを調べられなかった: {memoryErr}`)
				end
			end
			if now - k.startedAt >= Config.KotaiFuka.MaxByo then
				stop(k, "Jikan")
				break
			end
			task.wait(Config.KotaiFuka.Interval)
		end
	end)
end

local function newKiroku(label: unknown): Kiroku
	kirokuCount += 1
	local cap = GeninKotaiService.capOf()
	local names = {}
	local players = {}
	for _, member in StageService.getMembers() do
		table.insert(names, member.Name)
		table.insert(players, member)
	end
	table.sort(names)
	local stage = StageService.getStage()
	local kyotenNames: { [string]: string } = {}
	local definition = if stage then Haichi.get(stage) else nil
	if definition then
		for _, kyoten in definition.kyoten do
			kyotenNames[kyoten.id] = kyoten.name or kyoten.id
		end
	end
	local kotaiParams = Config.GeninKotai
	local params = Config.KotaiFuka
	-- 上限の既定・味方軍の割合・1回の判断で出す数・プールの数は、今のステージの値（#203。ステージごとの表と窓口で替えた値を含む）
	local hayasa = GeninKotaiService.hayasaOf()
	return {
		label = if type(label) == "string" and label ~= "" then label else `Kiroku{kirokuCount}`,
		bango = kirokuCount,
		players = players,
		stage = stage,
		startedAt = os.clock(),
		stoppedAt = nil,
		owari = nil,
		settei = {
			cap = cap,
			capDefault = hayasa.capDefault,
			mikataRate = GeninKotaiService.mikataRateOf(),
			soloMikata = GeninKotaiService.soloMikataOf(cap),
			mikataReclaimStep = kotaiParams.MikataReclaimStep,
			maxPerTick = hayasa.maxPerTick,
			tomeNokori = hayasa.tomeNokori,
			interval = kotaiParams.Interval,
			prewarm = { Tekigun = hayasa.prewarm.Tekigun, Mikatagun = hayasa.prewarm.Mikatagun },
			maxIdle = { Tekigun = hayasa.maxIdle.Tekigun, Mikatagun = hayasa.maxIdle.Mikatagun },
			kazoeru = params.Interval,
			kogekiKyori = params.KogekiKyori,
			chikakuKyori = params.ChikakuKyori,
			kuhakuMin = params.KuhakuMin,
			idouSokudo = params.IdouSokudo,
			gekihaGo = params.GekihaGo,
			juyoShikii = params.JuyoShikii,
			bamenJuyo = params.BamenJuyo,
			members = names,
		},
		setteiRireki = {},
		lastCap = cap,
		heartbeat = {},
		think = {},
		tickMs = {},
		tekigun = {},
		mikatagun = {},
		zentai = {},
		taoreta = {},
		madoguchi = {},
		jonin = {},
		poolTekigun = {},
		poolMikatagun = {},
		kogeki = {},
		chikaku = {},
		gamen = {},
		quota = {},
		demand = {},
		mikataCap = {},
		mikataTarget = {},
		todokanai = KotaiFuka.newTodokanai(),
		dashita = 0,
		dashitaSaidai = 0,
		modoshita = 0,
		modoshitaSaidai = 0,
		shinki = { Mikatagun = 0, Tekigun = 0 },
		shinkiMs = {},
		shinkiAt = {},
		kuhaku = {},
		gekiha = 0,
		gekihaSonota = 0,
		gekihaAt = {},
		hantei = KotaiFuka.newHantei(),
		stats = {},
		memory = {},
		jikan = {},
		gekihaChikaku = {},
		sentoKogeki = {},
		sentoChikaku = {},
		juyo = KotaiFuka.newJuyo(params.JuyoShikii),
		kyotenNames = kyotenNames,
	}
end

local function bunpuOf(samples: { number }, digits: number): KotaiFuka.Bunpu
	return KotaiFuka.marume(KotaiFuka.bunpu(samples), digits)
end

local function roundList(list: { number }, digits: number): { number }
	local result = {}
	for _, value in list do
		table.insert(result, round(value, digits))
	end
	return result
end

-- 窓口の DumpKotaiFuka で返す表
local function describe(k: Kiroku): { [string]: any }
	local now = k.stoppedAt or os.clock()
	local byo = now - k.startedAt
	local params = Config.KotaiFuka

	-- 時間の内訳（メンバーごとと合計）と、空白の中の内訳・増援の再出現の時間
	local function ichiOf(ichi: KotaiFuka.KuhakuIchi): { [string]: any }
		return {
			byo = round(ichi.byo, 2),
			shurui = ichi.shurui,
			idou = round(ichi.idou, 2),
			machi = round(ichi.machi, 2),
			jonin = round(ichi.jonin, 2),
		}
	end
	local jikanMembers, jikanMatome = {}, {}
	local goukei: { [string]: number } =
		{ byo = 0, sento = 0, jonin = 0, idou = 0, machi = 0, machiChikaku = 0, machiNashi = 0 }
	local saishutsugen, uchikiri, sonota = {}, {}, {}
	local saishutsugenUchiwake: { [string]: number } = { idou = 0, machi = 0, jonin = 0 }
	local kuhakuShurui = { Gekiha = { kaisu = 0, goukei = 0 }, Sonota = { kaisu = 0, goukei = 0 } }
	local function jikanOf(values: { [string]: number }): { [string]: any }
		local result: { [string]: any } = {}
		for _, name in { "byo", "sento", "jonin", "idou", "machi", "machiChikaku", "machiNashi" } do
			result[name] = round(values[name], 2)
		end
		local total = values.byo
		result.wariai = if total > 0
			then {
				sento = round(values.sento / total, 3),
				jonin = round(values.jonin / total, 3),
				idou = round(values.idou / total, 3),
				machi = round(values.machi / total, 3),
			}
			else nil
		return result
	end
	for name, jikan in k.jikan do
		local matome = KotaiFuka.jikanOf(jikan, now, params.KuhakuMin)
		jikanMatome[name] = matome
		local values: { [string]: number } = {
			byo = matome.byo,
			sento = matome.sento,
			jonin = matome.jonin,
			idou = matome.idou,
			machi = matome.machi,
			machiChikaku = matome.machiChikaku,
			machiNashi = matome.machiNashi,
		}
		for key, value in values do
			goukei[key] += value
		end
		jikanMembers[name] = jikanOf(values)
		for _, nagasa in matome.saishutsugen do
			table.insert(saishutsugen, nagasa)
		end
		for _, nagasa in matome.uchikiri do
			table.insert(uchikiri, round(nagasa, 2))
		end
		for _, nagasa in matome.sonota do
			table.insert(sonota, nagasa)
		end
		for key, value in matome.saishutsugenUchiwake do
			saishutsugenUchiwake[key] += value
		end
		for shurui, entry in matome.kuhaku.shurui do
			kuhakuShurui[shurui].kaisu += entry.kaisu
			kuhakuShurui[shurui].goukei += entry.goukei
		end
	end
	for _, entry in kuhakuShurui do
		entry.goukei = round(entry.goukei, 2)
	end

	local kuhakuMembers = {}
	local kuhakuSaidai, kuhakuKaisu, kuhakuGoukei = 0, 0, 0
	for name, kuhaku in k.kuhaku do
		local matome = KotaiFuka.kuhakuOf(kuhaku, now, params.KuhakuMin)
		kuhakuSaidai = math.max(kuhakuSaidai, matome.saidai)
		kuhakuKaisu += matome.kaisu
		kuhakuGoukei += matome.goukei
		local heikin, ima = matome.heikin, matome.ima
		local entry: { [string]: any } = {
			kaisu = matome.kaisu,
			heikin = if heikin then round(heikin, 2) else nil,
			saidai = round(matome.saidai, 2),
			goukei = round(matome.goukei, 2),
			ima = if ima then round(ima, 2) else nil,
			nagai = roundList(matome.nagai, 2),
		}
		-- 空白の中の移動・手待ち・上忍と首領の秒（KuhakuMin 秒以上の空白の合計）と、今の空白と長い順の空白の内訳
		local detail = jikanMatome[name]
		if detail then
			entry.uchiwake = {
				idou = round(detail.kuhaku.idou, 2),
				machi = round(detail.kuhaku.machi, 2),
				jonin = round(detail.kuhaku.jonin, 2),
			}
			local imaDetail = detail.ima
			entry.imaUchiwake = if imaDetail then ichiOf(imaDetail) else nil
			local nagai = {}
			for _, ichi in detail.nagai do
				table.insert(nagai, ichiOf(ichi))
			end
			entry.nagaiUchiwake = nagai
		end
		kuhakuMembers[name] = entry
	end

	local hantei = KotaiFuka.hanteiOf(k.hantei)
	local waza = {}
	for name, entry in hantei.waza do
		waza[name] = {
			kaisu = entry.kaisu,
			karaburi = entry.karaburi,
			ateta = KotaiFuka.marume(entry.ateta, 2),
			taoshita = KotaiFuka.marume(entry.taoshita, 2),
			ikkai = entry.ikkai,
			ikkaiTaoshita = KotaiFuka.marume(entry.ikkaiTaoshita, 2),
		}
	end

	local todokanai = k.todokanai
	local interval = Config.GeninKotai.Interval
	local juyo = k.juyo
	local shikii = {}
	for index, value in juyo.shikii do
		table.insert(shikii, {
			shikii = value,
			kaisu = juyo.kaisu[index],
			byo = round(juyo.kaisu[index] * interval, 1),
			bamen = juyo.bamenKazu[index],
		})
	end
	local bamen = {}
	for _, entry in juyo.bamen do
		local owari = entry.owari
		table.insert(bamen, {
			hajime = round(entry.hajime, 1),
			owari = if owari then round(owari, 1) else nil,
			byo = round((owari or byo) - entry.hajime, 1),
			juyo = entry.juyo,
			present = entry.present,
			groups = entry.groups,
			basho = entry.basho,
		})
	end
	local riyuByo = {}
	for _, name in KotaiFuka.RIYU do
		riyuByo[name] = round(todokanai.riyuByo[name], 1)
	end

	local stats = {}
	for name, list in k.stats do
		stats[name] = bunpuOf(list, 2)
	end
	local memory = {}
	for name, list in k.memory do
		local bunpu = KotaiFuka.bunpu(list)
		memory[name] = {
			hajime = round(list[1], 1),
			owari = round(list[#list], 1),
			saidai = round(bunpu.max or 0, 1),
			saisho = round(bunpu.min or 0, 1),
		}
	end

	local function maiFunOf(count: number): number?
		local value = KotaiFuka.maiFun(count, byo)
		return if value then round(value, 1) else nil
	end

	local heartbeat = bunpuOf(k.heartbeat, 2)
	local heartbeatP95 = heartbeat.p95
	return {
		label = k.label,
		stage = k.stage,
		jotai = if k.stoppedAt then "Teishi" else "Kiroku",
		owari = k.owari,
		byo = round(byo, 1),
		settei = k.settei,
		setteiRireki = k.setteiRireki,
		kotai = {
			zentai = bunpuOf(k.zentai, 1),
			Tekigun = bunpuOf(k.tekigun, 1),
			Mikatagun = bunpuOf(k.mikatagun, 1),
			taoreta = bunpuOf(k.taoreta, 1),
			madoguchi = bunpuOf(k.madoguchi, 1),
			jonin = bunpuOf(k.jonin, 1),
			pool = { Tekigun = bunpuOf(k.poolTekigun, 1), Mikatagun = bunpuOf(k.poolMikatagun, 1) },
			shinki = {
				Tekigun = k.shinki.Tekigun,
				Mikatagun = k.shinki.Mikatagun,
				ms = bunpuOf(k.shinkiMs, 2),
				yama = KotaiFuka.yama(k.shinkiAt, YAMA_HABA),
				byo = roundList(k.shinkiAt, 1),
			},
		},
		waku = {
			kaisu = todokanai.kaisu,
			todoita = todokanai.todoita,
			todoitaWariai = if todokanai.kaisu > 0 then round(todokanai.todoita / todokanai.kaisu, 3) else nil,
			todokanai = {
				byo = round(todokanai.byo, 1),
				riyuByo = riyuByo,
				omo = todokanai.omo,
				saidai = todokanai.saidai,
			},
			-- 上限の滞在（上限に届いた判断の秒と、続けて届いていた一番長い秒）
			todoitaByo = round(todokanai.todoita * interval, 1),
			renzokuSaidai = todokanai.renzokuSaidai,
			renzokuByo = round(todokanai.renzokuSaidai * interval, 1),
			quota = bunpuOf(k.quota, 1),
			demand = bunpuOf(k.demand, 1),
			mikataCap = bunpuOf(k.mikataCap, 1),
			mikataTarget = bunpuOf(k.mikataTarget, 1),
			dashita = { goukei = k.dashita, saidai = k.dashitaSaidai, maiFun = maiFunOf(k.dashita) },
			modoshita = { goukei = k.modoshita, saidai = k.modoshitaSaidai, maiFun = maiFunOf(k.modoshita) },
			ms = bunpuOf(k.tickMs, 2),
		},
		juyo = {
			saidai = juyo.saidai,
			shikii = shikii,
			bamenJuyo = params.BamenJuyo,
			bamen = bamen,
			hoka = juyo.hoka,
		},
		teki = {
			kogeki = bunpuOf(k.kogeki, 1),
			chikaku = bunpuOf(k.chikaku, 1),
			gamen = bunpuOf(k.gamen, 1),
			sento = { kogeki = bunpuOf(k.sentoKogeki, 1), chikaku = bunpuOf(k.sentoChikaku, 1) },
		},
		jikan = {
			idouSokudo = params.IdouSokudo,
			goukei = jikanOf(goukei),
			member = jikanMembers,
		},
		kuhaku = {
			saidai = round(kuhakuSaidai, 2),
			kaisu = kuhakuKaisu,
			goukei = round(kuhakuGoukei, 2),
			shurui = kuhakuShurui,
			member = kuhakuMembers,
		},
		saishutsugen = {
			gekihaGo = params.GekihaGo,
			kaisu = #saishutsugen,
			byo = bunpuOf(saishutsugen, 2),
			uchiwake = {
				idou = round(saishutsugenUchiwake.idou, 2),
				machi = round(saishutsugenUchiwake.machi, 2),
				jonin = round(saishutsugenUchiwake.jonin, 2),
			},
			uchikiri = { kaisu = #uchikiri, byo = uchikiri },
			sonota = { kaisu = #sonota, byo = bunpuOf(sonota, 2) },
		},
		gekiha = {
			genin = k.gekiha,
			sonota = k.gekihaSonota,
			maiFun = maiFunOf(k.gekiha),
			yama = KotaiFuka.yama(k.gekihaAt, YAMA_HABA),
		},
		hantei = {
			kaisu = hantei.kaisu,
			karaburi = hantei.karaburi,
			ateta = KotaiFuka.marume(hantei.ateta, 2),
			taoshita = KotaiFuka.marume(hantei.taoshita, 2),
			waza = waza,
		},
		heartbeat = heartbeat,
		ai = { think = bunpuOf(k.think, 2) },
		stats = stats,
		memory = memory,
		-- クライアントの記録は出撃メンバーのクライアントにだけある（コマンドバーのクライアント表示で LocalPlayer の Attribute を読む）
		client = {
			zokusei = CLIENT_ATTRIBUTE,
			bango = k.bango,
			members = k.settei.members,
		},
		keikai = {
			heartbeatSen = params.KeikaiHeartbeat,
			heartbeatKoeta = heartbeatP95 ~= nil and heartbeatP95 > params.KeikaiHeartbeat,
			frameSen = params.KeikaiFrame,
			akka = params.KeikaiAkka,
		},
	}
end

local function registerDebugCommands()
	DebugCommand.register(
		"StartKotaiFuka",
		"[ラベル]",
		"下忍の個体の上限を比べる負荷の記録を始める（#76。前の記録は止めて捨てる）。暖機の後、比べる区間の頭で打つ。"
			.. "戦闘のフェーズが終わるか MaxByo 秒で止まる。DumpKotaiFuka で読む。出撃メンバーのクライアントも同じ区間の"
			.. "描画のフレーム時間と入力の反応を数え、止まったらまとめを LocalPlayer の Attribute の KotaiFukaClient に"
			.. "JSON で書く（コマンドバーのクライアント表示で読む。比べる確認用）",
		function(label)
			if StageService.getPhase() ~= "Battle" then
				return "戦闘のフェーズでないので、負荷の記録を始めない（出撃してから打つ）"
			end
			local previous = kiroku
			if previous then
				stop(previous, "Saikai")
			end
			local k = newKiroku(label)
			kiroku = k
			attach(k)
			startLoop(k)
			-- 出撃メンバーのクライアントにも同じ区間を数えさせる（番号を先に書き、同じラベルで始め直しても見分ける）
			for _, player in k.players do
				player:SetAttribute(BANGO_ATTRIBUTE, k.bango)
				player:SetAttribute(KIROKU_ATTRIBUTE, k.label)
			end
			local settei = k.settei
			return `負荷の記録 {k.label} を始めた（{k.stage or "ステージなし"}、上限 {settei.cap}（既定 {settei.capDefault}）、`
				.. `1人の味方軍の枠 {settei.soloMikata}、出撃メンバー {#settei.members} 人、記録の番号 {k.bango}）。`
				.. `DumpKotaiFuka で読む（クライアントの記録は止めた後に LocalPlayer の Attribute の {CLIENT_ATTRIBUTE}）`
		end
	)
	DebugCommand.register(
		"DumpKotaiFuka",
		"[stop]",
		"負荷の記録（StartKotaiFuka から今まで。止めた後は止めるまで）を JSON で返す。stop を渡すと止めてから返す。"
			.. "settei は始めたときの設定（cap・soloMikata・prewarm など）、setteiRireki は記録の間に替えた上限（[秒, 上限]）、"
			.. "kotai は個体の数（zentai・Tekigun・Mikatagun）・倒れた体（taoreta）・窓口で出した体（madoguchi）・上忍と首領（jonin）・"
			.. "プールの体（pool）・プールが空で新しく作った体（shinki。ms は作る時間、yama は 1 秒の中の一番多い数）の分布、"
			.. "waku は出し入れの判断ごとの上限に届いた回数（todoita）・届かない数の内訳（todokanai。riyuByo は理由ごとの個体・秒、"
			.. "heisu 兵が足りない・shutsugen 出現待ち・waku 1回の上限・haibun 配分・nashi メンバーなし、omo は一番多い理由だった回数）・"
			.. "まとまりの枠（quota）と需要（demand）・出した数（dashita）と戻した数（modoshita）・判断の時間（ms）、"
			.. "teki は出撃メンバーの攻撃の届く範囲（kogeki）・近く（chikaku）・画面の中（gamen）の敵軍の下忍の数、"
			.. "kuhaku は近くに攻撃できる下忍がいない連続の秒（空白。uchiwake はその中の移動 idou・手待ち machi・"
			.. "上忍と首領 jonin の秒、shurui は始まりが撃破の後 Gekiha か Sonota か）、saishutsugen は撃破の後の空白の長さ"
			.. "（増援の再出現の時間。uchikiri は記録の終わりで続いているもの）、jikan は出撃メンバーごとの時間の内訳"
			.. "（交戦 sento・上忍と首領 jonin・移動 idou・手待ち machi。machiChikaku は近くに下忍がいた手待ち）、"
			.. "waku の todoitaByo と renzokuByo は判断のときの上限（settei の cap。記録の間に替えたら setteiRireki）に"
			.. "届いた秒と続けて届いた一番長い秒、"
			.. "juyo は需要の山（しきい値ごとの回数と秒、bamen は需要が BamenJuyo（旧既定の上限 40。10/21 の記録と比べる値で、"
			.. "超えても今の上限に届いたことにはならない）を超えた場面の始まり・終わり・需要と個体の数の最大・まとまりの数・"
			.. "出撃メンバーの位置と一番近い拠点）、teki.sento は交戦の間の周りの敵、client はクライアントの記録の Attribute、"
			.. "gekiha は撃破/分、hantei は判定1つの当てた数と倒した数、"
			.. "heartbeat はサーバーの Heartbeat の間隔（ミリ秒）、ai は下忍の体の考える処理の時間、stats と memory は Stats の値。"
			.. "分布は n・mean・min・max・p50・p95・p99（比べる確認用）",
		function(option)
			local k = kiroku
			if not k then
				return "負荷の記録はまだ無い（出撃して StartKotaiFuka で始める）"
			end
			if option == "stop" or option == true or option == "true" then
				stop(k, "Stop")
			end
			return HttpService:JSONEncode(describe(k))
		end
	)
end

function KotaiFukaService.start()
	-- プレイヤーが倒した体を数える（記録の間だけ）
	EnemyService.gekiha:Connect(
		function(kind: string, _gun: Gun.Gun, position: Vector3, attacker: Player?, _butai: string?)
			local k = kiroku
			if not k or k.stoppedAt or not attacker then
				return
			end
			if kind == "Genin" then
				k.gekiha += 1
				local now = os.clock()
				table.insert(k.gekihaAt, now - k.startedAt)
				-- 倒した下忍が近くにいた出撃メンバーに、撃破の時刻を覚える（撃破の後の空白を見分ける）
				local kyori = Config.KotaiFuka.ChikakuKyori
				for _, member in StageService.getMembers() do
					local character = member.Character
					local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
					if root then
						local offset = root.Position - position
						if offset.X * offset.X + offset.Z * offset.Z <= kyori * kyori then
							k.gekihaChikaku[member.Name] = now
						end
					end
				end
			else
				k.gekihaSonota += 1
			end
		end
	)
	-- 戦闘のフェーズが終わったら止める（記録は次に始めるまで残す）
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		local k = kiroku
		if k and next ~= "Battle" then
			stop(k, "Phase")
		end
	end)
	registerDebugCommands()
end

return KotaiFukaService
