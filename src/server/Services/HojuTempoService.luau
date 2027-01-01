--!strict
-- 攻めている拠点の補充（B）と守備のいない拠点の制圧の加速（C）の比較（#134 の PM判断 2026-10-21・本人の補充テンポFB）の
-- 一時の設定と、補充のテンポの記録。判断と記録の数え方は ReplicatedStorage.Shared.HojuTempo、仮の値は Config.luau の
-- HojuTempo 節（今の補充 A は Kyoten 節。2026-10-24 JST の PM判断で、守備が目標 ShubiMokuhyo を下回ってから HojuMachi 秒で
-- 目標までの不足分）
-- にある。恒久の値（Kyoten 節）・配置・個体の出し入れは変えず、保存もしない。
--
-- 比べる設定（B は既定で切、C は 2026-10-24 JST の #134 の PM判断で既定にした。別々に切り替えて比べ、組み合わせるときは本陣を外す）
-- - 窓口の SetHojuTempo on [間隔] [兵数] [対象] で、攻めている拠点の補充（B）を使う。KyotenService が補充の間隔ごとに
--   setTempoProvider で渡した設定を引き、対象の拠点（Zenbu は本陣も含む全部、Kyoten は本陣を除く通常拠点だけ）のうち、
--   範囲の中に攻める側（拠点の軍の相手の部隊と、敵軍の拠点では倒れていない出撃メンバー）がいる拠点だけ、守備が残っていても
--   B の間隔ごとに B の兵数まで補充する（両軍の拠点。攻められていない拠点と対象の外の拠点は A）。
--   守備の上限・軍団の帳簿（同じ軍団の予備兵から移すだけで、予備兵 0 なら補充しない）と、個体の出し入れ
--   （全体の個体の上限・味方軍の割合・視界の外）は変えない
-- - 窓口の SetMushubiKasoku on [毎秒] [対象] で、守備のいない拠点の制圧の加速（C）を使う。対象の拠点のうち、攻める側が
--   範囲の中にいて、データの守備の兵数が 0 で、範囲の中に守る者（拠点の軍の倒れていない上忍・首領と、味方軍の拠点では
--   生きている出撃したプレイヤー。#134 の PM判断 2026-10-24 朝）がいない間だけ、守備のいない減りを C の値にする（減った耐久は
--   DumpGensho の MushubiKasoku に分ける）。首領が残る本陣と、上忍かプレイヤーが守る拠点は今までどおり。
--   off で前の A（Kyoten 節の MushubiGensho）と比べる
-- - 窓口の SetHojuKumiawase on [間隔] [兵数] [毎秒] で、B と C を組み合わせて使う（2026-10-21 09:50 の PM判断の戻せる
--   組合せの試験）。どちらの対象も Config.luau の HojuTempo 節の KumiawaseTaisho（本陣を除く通常拠点だけ）にし、
--   両軍の本陣は A のまま。off で B も C も使わない。本陣の配置・守備の追跡・首領の迎え撃ち・個体の上限は変えない
--   （使っていれば返り値で知らせ、記録の設定に添える）
-- - 切り替えはサーバーの中だけに持ち、テストプレイを止めれば消える。戦闘の間に切り替えると、今の出撃にもすぐ効く
--
-- 補充のテンポの記録（A でも B でも C でも数える）
-- - 戦闘のフェーズに入ったら始め、決着（と戦闘のフェーズの外への遷移）で止め、次の出撃まで残す（窓口の DumpHojuTempo）
-- - HojuTempo 節の Interval ごとに、出撃メンバーの位置・Kyori の内の敵軍の下忍の個体の数・敵軍の上忍と首領の個体が近いか・
--   動く速さ・中にいる敵軍の拠点の場面（通常拠点か本陣か・孤立・補充に使う予備兵・守備の兵数と出ている個体・味方軍の部隊）と、
--   出ている下忍の個体の数（負荷の目安）を調べる
-- - 敵軍の下忍の個体が倒れた（EnemyService.kotaiDefeated と、交戦の損害の演出の zensenDefeated）ら、倒したプレイヤーの撃破を数え、
--   倒れた位置から Kyori の内にいた出撃メンバーのうち、ほかに攻撃できる下忍がいなくなった人の下忍待ちを始める
-- - 補充（KyotenService.hojuDone）ごとに、補充の種類・数・補充の後の予備兵・場面を残す。攻める側がいる拠点に兵を足した補充は、
--   守備が目標を下回ってから補充するまでの秒と、補充を受けた部隊の個体が初めて出る（GeninKotaiService.kotaiSpawned）までの秒
--   （表示。補充の前にその部隊の個体が出ていなかった補充だけ）と、その後に出た個体が出撃メンバーの近くに来るか、部隊が交戦する
--   （ButaiService.aiteOf）までの秒（接敵）を数える
-- - 拠点の制圧（KyotenService.seiatsu）ごとに、出撃メンバーの入ってから制圧までの時間と、前の制圧からの耐久の減りの内訳
--   （KyotenService.genshoOf）と、直前に調べた場面を残す
-- - 出した敵軍の個体（GeninKotaiService.kotaiSpawned）を、部隊がいた所（敵軍の本陣・通常拠点の範囲の中か外）でも分けて数える
-- - 記録を始めたときの設定（区分ごとに効く補充と減りの種類と、ほかの比べる設定）と、戦闘の間に窓口で切り替えた設定と、
--   帳簿を使うステージでは記録を始めたときの拠点ごとの予備兵を添える
-- - 窓口の LogHojuTempo で、補充・補充の接敵・下忍待ちの終わりを出力に出す

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Gun = require(ReplicatedStorage.Shared.Gun)
local HojuTempo = require(ReplicatedStorage.Shared.HojuTempo)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ButaiService = require(script.Parent.ButaiService)
local EnemyService = require(script.Parent.EnemyService)
local GeninKotaiService = require(script.Parent.GeninKotaiService)
local GundanService = require(script.Parent.GundanService)
local HonjinBunriService = require(script.Parent.HonjinBunriService)
local JoninKotaiService = require(script.Parent.JoninKotaiService)
local KyotenService = require(script.Parent.KyotenService)
local StageService = require(script.Parent.StageService)

local HojuTempoService = {}

-- 出撃メンバーが攻める敵の軍と、味方の軍
local TEKI_GUN: Gun.Gun = "Tekigun"
local MIKATA_GUN: Gun.Gun = "Mikatagun"

-- 部隊の下忍の個体の体
type Body = { model: Model, position: Vector3, butai: string }

-- 倒れていない出撃メンバーの体の位置
type Living = { player: Player, position: Vector3 }

-- 窓口で切り替えた設定。nil なら Config.luau の HojuTempo 節
local kogekiOverride: boolean? = nil
local intervalOverride: number? = nil
local heisuOverride: number? = nil
local kogekiTaishoOverride: HojuTempo.Taisho? = nil
local kasokuOverride: boolean? = nil
local genshoOverride: number? = nil
local kasokuTaishoOverride: HojuTempo.Taisho? = nil
-- 補充・接敵・下忍待ちの終わりを出力に出すか（窓口の LogHojuTempo）
local logEnabled = false

-- 補充のテンポの記録。決着の後も次の出撃まで残す
local kiroku: HojuTempo.Kiroku? = nil
local kirokuStage: string? = nil
-- 記録している出撃が軍団の帳簿を使うステージか
local kirokuGundan = false
-- 記録を始めたときの設定と、戦闘の間に窓口で切り替えた設定（[秒, 設定] の並び）
local kirokuSettei: { [string]: any }? = nil
local setteiRireki: { { any } } = {}
-- 記録を始めたときの、拠点ごとの補充に使う予備兵（帳簿を使うステージだけ）
local yobiheiKaishi: { [string]: number } = {}
-- 前に位置を調べた時刻と、出撃メンバーごとの位置（動く速さを求める）
local lastSampleAt: number? = nil
local lastPositions: { [Player]: Vector3 } = {}
-- 体ごとの、最後に出した時刻（os.clock）と出し方（体はプールで使い回すので、出すたびに書き直す）
local shutsugen: { [Model]: { at: number, kind: string } } = {}
-- 拠点 ID から引く、最後に調べた場面（制圧の直前の場面として記録に添える）
local lastBamen: { [string]: HojuTempo.Bamen } = {}

local function round(value: number): number
	return math.round(value * 10) / 10
end

-- 今の設定（窓口で切り替えた値か、Config.luau の HojuTempo 節の既定）
local function setteiOf(): HojuTempo.Settei
	local default = HojuTempo.defaultSettei()
	return {
		kogeki = if kogekiOverride ~= nil then kogekiOverride else default.kogeki,
		interval = intervalOverride or default.interval,
		heisu = heisuOverride or default.heisu,
		kogekiTaisho = kogekiTaishoOverride or default.kogekiTaisho,
		kasoku = if kasokuOverride ~= nil then kasokuOverride else default.kasoku,
		gensho = genshoOverride or default.gensho,
		kasokuTaisho = kasokuTaishoOverride or default.kasokuTaisho,
	}
end

-- ほかの比べる設定（補充のテンポと混ぜていないかを記録に添える）。本陣の配置 B・本陣の守備の追跡・首領の迎え撃ちを使って
-- いるか（HonjinBunriService）と、下忍の個体の全体の上限（窓口の SetMaxKotai）・今のステージの味方軍の割合
local function hokaOf(): { [string]: any }
	local ok, bunri = pcall(HonjinBunriService.setteiOf)
	local honjinBunri = if ok and type(bunri) == "table" then bunri else {}
	local tsuiseki = honjinBunri.tsuiseki
	return {
		honjinBunri = honjinBunri.enabled == true,
		tsuiseki = type(tsuiseki) == "table" and tsuiseki.enabled == true,
		geigeki = honjinBunri.geigeki == true,
		kotaiCap = GeninKotaiService.capOf(),
		mikataRate = GeninKotaiService.mikataRateOf(),
	}
end

-- 窓口と記録に出す設定の形。hojuTempo は B、mushubiKasoku は C（taisho はどちらも効かせる拠点）、kumiawase は B と C を
-- 両方使っているか、tekiyo は区分（本陣 Honjin・通常拠点 Kyoten）ごとに効く補充と守備のいない減りの種類、a は今の補充と
-- 守備のいない減り（Kyoten 節）、hoka はほかの比べる設定
local function describeSettei(): { [string]: any }
	local settei = setteiOf()
	return {
		hojuTempo = {
			enabled = settei.kogeki,
			interval = settei.interval,
			heisu = settei.heisu,
			taisho = settei.kogekiTaisho,
		},
		mushubiKasoku = { enabled = settei.kasoku, gensho = settei.gensho, taisho = settei.kasokuTaisho },
		kumiawase = settei.kogeki and settei.kasoku,
		tekiyo = HojuTempo.tekiyoOf(settei),
		a = {
			machi = Config.Kyoten.HojuMachi,
			mokuhyo = Config.Kyoten.ShubiMokuhyo,
			mushubi = Config.Kyoten.MushubiGensho,
		},
		hoka = hokaOf(),
	}
end

-- 今の、拠点ごとの補充に使う予備兵（軍団の帳簿を使うステージだけ。使わなければ空）
local function yobiheiNow(): { [string]: number }
	local yobihei: { [string]: number } = {}
	if GundanService.isActive() then
		for _, state in KyotenService.list() do
			local value = GundanService.hojuYobiheiOf(state.id, state.gun, KyotenService.hojuButaiOf(state.id))
			if value then
				yobihei[state.id] = value
			end
		end
	end
	return yobihei
end

-- 出した敵軍の個体の部隊がいた所の区分（敵軍の本陣 Honjin・通常拠点 Kyoten の範囲の中か、外 Soto）
local function shutsugenKubunOf(butaiId: string): string
	local butai = ButaiService.get(butaiId)
	local id = if butai then KyotenService.kyotenAt(butai.position) else nil
	local state = if id then KyotenService.get(id) else nil
	if state and state.gun == TEKI_GUN then
		return HojuTempo.kubunOf(state.honjin)
	end
	return "Soto"
end

-- 記録している戦闘の間の記録。戦闘のフェーズの外か、記録していない・決着した後なら nil
local function current(): HojuTempo.Kiroku?
	local record = kiroku
	if StageService.getPhase() ~= "Battle" or not record or record.kessanAt then
		return nil
	end
	return record
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

-- 倒れていない軍 gun の、部隊の下忍の個体の体（窓口で出した敵は数えない）
local function kotaiOf(gun: Gun.Gun): { Body }
	local result: { Body } = {}
	for _, target in EnemyService.getTargets(gun) do
		local butaiId = EnemyService.butaiOf(target.ref)
		if butaiId then
			table.insert(result, { model = target.ref, position = target.position, butai = butaiId })
		end
	end
	return result
end

-- 倒れていない出撃メンバーの体の位置。倒れている人・体の無い人は dead に名前を入れる
local function membersOf(): ({ Living }, { string })
	local living: { Living } = {}
	local dead: { string } = {}
	for _, member in StageService.getMembers() do
		local character = member.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		if root and humanoid and humanoid.Health > 0 then
			table.insert(living, { player = member, position = root.Position })
		else
			table.insert(dead, member.Name)
		end
	end
	return living, dead
end

-- 位置 position の水平 distance の内にある体の数
local function countNear(bodies: { Body }, position: Vector3, distance: number): number
	local count = 0
	for _, body in bodies do
		if flatDistance(body.position, position) <= distance then
			count += 1
		end
	end
	return count
end

-- 拠点 id の範囲の中に、拠点の軍 gun の相手の部隊（潜んでいる伏兵部隊は数えない）がいるか
local function aiteButaiIn(id: string, gun: Gun.Gun): boolean
	local opponent = Gun.opponentOf(gun)
	for _, butai in ButaiService.list() do
		if
			butai.gun == opponent
			and butai.heisu > 0
			and not butai.fukuhei
			and KyotenService.contains(id, butai.position)
		then
			return true
		end
	end
	return false
end

-- 拠点 id の今の場面。拠点が無ければ nil
local function bamenOf(id: string): HojuTempo.Bamen?
	local state = KyotenService.get(id)
	if not state then
		return nil
	end
	local shubiHeisu, shubiKotai = 0, 0
	for _, butaiId in KyotenService.shubiOf(id) do
		local butai = ButaiService.get(butaiId)
		if butai then
			shubiHeisu += butai.heisu
			shubiKotai += GeninKotaiService.countOf(butaiId)
		end
	end
	local bamen: HojuTempo.Bamen = {
		kyoten = id,
		honjin = state.honjin,
		koritsu = KyotenService.isKoritsu(id),
		yobihei = GundanService.hojuYobiheiOf(id, state.gun, KyotenService.hojuButaiOf(id)),
		shubiHeisu = shubiHeisu,
		shubiKotai = shubiKotai,
		mikata = aiteButaiIn(id, state.gun),
	}
	lastBamen[id] = bamen
	return bamen
end

-- 位置ごとの、中にいる敵軍の拠点の場面を引く関数（同じ拠点は1回だけ調べる）
local function bamenFinder(): (position: Vector3) -> HojuTempo.Bamen?
	local cache: { [string]: HojuTempo.Bamen } = {}
	return function(position: Vector3): HojuTempo.Bamen?
		local id = KyotenService.kyotenAt({ x = position.X, z = position.Z })
		local state = if id then KyotenService.get(id) else nil
		if not id or not state or state.gun ~= TEKI_GUN then
			return nil
		end
		local found = cache[id]
		if found then
			return found
		end
		local created = bamenOf(id)
		if created then
			cache[id] = created
		end
		return created
	end
end

-- 記録の数が before から増えた分の下忍待ちを出力に出す
local function logMachi(record: HojuTempo.Kiroku, before: number)
	if not logEnabled then
		return
	end
	local list = record.machiList
	local count = record.machiKaisu - before
	for index = math.max(#list - count + 1, 1), #list do
		local machi = list[index]
		local bamen = machi.bamen
		local where = if bamen then bamen.kyoten else "敵軍の拠点の外"
		print(
			`[HojuTempo] {machi.name} の下忍待ち {round(machi.byosu or 0)} 秒（{machi.owari or "?"}、{where}）`
		)
	end
end

-- 追っていた補充のうち、追うのをやめたものを出力に出す
local function logSetteki(open: { HojuTempo.Hoju }?)
	if not open then
		return
	end
	for _, hoju in open do
		local spec = hoju.spec
		if hoju.owari == "Setteki" then
			local how = if hoju.settekiKind == "Kotai"
				then `個体が近くに来た（{hoju.shutsugen or "?"}）`
				else "部隊が交戦した"
			print(
				`[HojuTempo] {spec.kyoten} の補充 {spec.amount}（{spec.kind}）から {round(hoju.setteki or 0)} 秒で接敵した（{how}）`
			)
		elseif hoju.owari then
			print(
				`[HojuTempo] {spec.kyoten} の補充 {spec.amount}（{spec.kind}）は接敵しなかった（{hoju.owari}）`
			)
		end
	end
end

-- 出撃メンバーの位置と個体を調べて記録に振り分け、補充の接敵を調べる
local function sampleNow()
	local record = current()
	if not record then
		return
	end
	local now = os.clock()
	local dt = now - (lastSampleAt or now)
	lastSampleAt = now
	local kyori = Config.HojuTempo.Kyori
	local teki = kotaiOf(TEKI_GUN)
	local mikata = kotaiOf(MIKATA_GUN)
	local jonin: { Vector3 } = {}
	for _, target in JoninKotaiService.getTargets(TEKI_GUN) do
		table.insert(jonin, target.position)
	end
	local bamenAt = bamenFinder()
	local living, dead = membersOf()
	local samples: { HojuTempo.Sample } = {}
	local near: { HojuTempo.NearKotai } = {}
	local nearSeen: { [Model]: boolean } = {}
	local seen: { [Player]: boolean } = {}
	for _, member in living do
		local position = member.position
		seen[member.player] = true
		local last = lastPositions[member.player]
		lastPositions[member.player] = position
		local kinrin = 0
		for _, body in teki do
			if flatDistance(body.position, position) <= kyori then
				kinrin += 1
				if not nearSeen[body.model] then
					nearSeen[body.model] = true
					local info = shutsugen[body.model]
					table.insert(near, {
						butai = body.butai,
						at = if info then info.at else nil,
						kind = if info then info.kind else nil,
					})
				end
			end
		end
		local joninNear = false
		for _, point in jonin do
			if flatDistance(point, position) <= kyori then
				joninNear = true
				break
			end
		end
		table.insert(samples, {
			name = member.player.Name,
			alive = true,
			kinrin = kinrin,
			jonin = joninNear,
			speed = if last and dt > 0 then flatDistance(position, last) / dt else 0,
			bamen = bamenAt(position),
		})
	end
	for _, name in dead do
		table.insert(samples, { name = name, alive = false, kinrin = 0, jonin = false, speed = 0, bamen = nil })
	end
	for member in lastPositions do
		if not seen[member] then
			lastPositions[member] = nil
		end
	end
	local before = record.machiKaisu
	HojuTempo.sample(record, now, dt, samples, { kotai = #teki + #mikata, teki = #teki, mikata = #mikata })
	logMachi(record, before)
	local kosen: { [string]: boolean } = {}
	local kieta: { [string]: boolean } = {}
	for _, butaiId in HojuTempo.ouButai(record) do
		if ButaiService.get(butaiId) then
			kosen[butaiId] = ButaiService.aiteOf(butaiId) ~= nil
		else
			kieta[butaiId] = true
		end
	end
	local open = if logEnabled then table.clone(record.ouHoju) else nil
	HojuTempo.setteki(record, now, near, kosen, kieta)
	logSetteki(open)
end

-- 敵軍の下忍の個体が position で倒れた。attacker はとどめを刺したプレイヤー（交戦の損害の演出では nil）
local function onTaoreta(position: Vector3, attacker: Player?)
	local record = current()
	if not record then
		return
	end
	local kyori = Config.HojuTempo.Kyori
	local teki = kotaiOf(TEKI_GUN)
	local bamenAt = bamenFinder()
	local living = membersOf()
	local attackerName: string? = nil
	local attackerBamen: HojuTempo.Bamen? = nil
	local kinrin: { HojuTempo.Kinrin } = {}
	for _, member in living do
		local here = member.position
		local bamen = bamenAt(here)
		if member.player == attacker then
			attackerName = member.player.Name
			attackerBamen = bamen
		end
		if flatDistance(here, position) <= kyori then
			table.insert(kinrin, { name = member.player.Name, kinrin = countNear(teki, here, kyori), bamen = bamen })
		end
	end
	local before = record.machiKaisu
	HojuTempo.taoreta(record, os.clock(), attackerName, attackerBamen, kinrin)
	logMachi(record, before)
end

-- 補充した（KyotenService.hojuDone）
local function onHoju(
	kyotenId: string,
	butaiId: string,
	amount: number,
	want: number,
	kind: HojuTempo.HojuKind,
	created: boolean,
	shubiMae: number,
	butaiMae: number,
	machiByo: number?
)
	local record = current()
	local state = KyotenService.get(kyotenId)
	if not record or not state then
		return
	end
	local spec: HojuTempo.HojuSpec = {
		kyoten = kyotenId,
		gun = state.gun,
		honjin = state.honjin,
		butai = butaiId,
		kind = kind,
		want = want,
		amount = amount,
		created = created,
		kogeki = KyotenService.kogekiOf(kyotenId),
		shubiMae = shubiMae,
		butaiMae = butaiMae,
		kotaiMae = GeninKotaiService.countOf(butaiId),
		yobihei = GundanService.hojuYobiheiOf(kyotenId, state.gun, butaiId),
		mikata = aiteButaiIn(kyotenId, state.gun),
		machi = machiByo,
	}
	HojuTempo.hoju(record, os.clock(), spec)
	if logEnabled then
		local yobiheiText = if spec.yobihei ~= nil then `、予備兵の残り {spec.yobihei}` else ""
		print(
			`[HojuTempo] {kyotenId}（{state.gun}）に {kind} の補充 {amount}（求め {want}、守備 {shubiMae} → {shubiMae + amount}、`
				.. `攻める側 {spec.kogeki}{yobiheiText}）`
		)
	end
end

-- 拠点が制圧された（KyotenService.seiatsu）
local function onSeiatsu(id: string, gun: Gun.Gun)
	local record = current()
	if not record then
		return
	end
	local state = KyotenService.get(id)
	local gensho = KyotenService.genshoOf(id)
	local before = record.machiKaisu
	local open = if logEnabled then table.clone(record.ouHoju) else nil
	HojuTempo.seiatsu(
		record,
		os.clock(),
		id,
		if state then state.honjin else false,
		gun,
		if gensho then gensho.gensho else {},
		lastBamen[id]
	)
	lastBamen[id] = nil
	logMachi(record, before)
	logSetteki(open)
end

-- 記録を決着で止める
local function stopKiroku()
	local record = kiroku
	if not record or record.kessanAt then
		return
	end
	local before = record.machiKaisu
	HojuTempo.kessan(record, os.clock())
	logMachi(record, before)
end

-- 戦闘のフェーズに入ったときに記録を始める
local function startKiroku()
	local now = os.clock()
	kiroku = HojuTempo.new(now)
	kirokuStage = StageService.getStage()
	local stage = if kirokuStage then Stages.get(kirokuStage) else nil
	kirokuGundan = stage ~= nil and stage.gundan == true
	lastSampleAt = now
	table.clear(lastPositions)
	table.clear(lastBamen)
	table.clear(setteiRireki)
	kirokuSettei = describeSettei()
	yobiheiKaishi = yobiheiNow()
end

-- 戦闘の間に窓口で設定を切り替えたら、記録に切り替えた秒と設定を残す
local function noteSettei()
	local record = current()
	if record then
		table.insert(setteiRireki, { round(os.clock() - record.startedAt), describeSettei() })
	end
end

-- 比べる設定が今の出撃に効くかの文
local function kikuText(): string
	if StageService.getPhase() == "Battle" then
		return "今の出撃にすぐ効く"
	end
	return "次の出撃から効く（今は戦闘のフェーズでない）"
end

-- B と C を両方使っているときの注意。どちらも本陣を外していれば組合せ、本陣にも効いていれば組合せの窓口を勧める
local function ryohoText(): string
	local settei = setteiOf()
	if not (settei.kogeki and settei.kasoku) then
		return ""
	end
	if settei.kogekiTaisho == "Kyoten" and settei.kasokuTaisho == "Kyoten" then
		return "。B と C を組み合わせている（両軍の本陣は A のまま）"
	end
	return "。B と C を両方使っている（本陣にも効く。本陣を外した組合せは SetHojuKumiawase on）"
end

-- B か C を使っている間に、ほかの比べる設定も使っていれば知らせる文（組合せの試験では混ぜない）
local function hokaText(): string
	local settei = setteiOf()
	if not (settei.kogeki or settei.kasoku) then
		return ""
	end
	local hoka = hokaOf()
	local names: { string } = {}
	if hoka.honjinBunri then
		table.insert(names, "本陣の配置 B（SetHonjinBunri）")
	end
	if hoka.tsuiseki then
		table.insert(names, "本陣の守備の追跡（SetHonjinShubiTsuiseki）")
	end
	if hoka.geigeki then
		table.insert(names, "首領の迎え撃ち（SetShuryoGeigeki）")
	end
	if hoka.kotaiCap ~= Config.GeninKotai.MaxKotai then
		table.insert(
			names,
			`下忍の個体の上限 {hoka.kotaiCap}（SetMaxKotai か、タッチの端末の倍率）`
		)
	end
	if #names == 0 then
		return ""
	end
	return `。ほかの比べる設定も使っている（{table.concat(names, "・")}）`
end

-- 区分ごとに効く補充と守備のいない減りの種類の文
local function tekiyoText(): string
	local tekiyo = HojuTempo.tekiyoOf(setteiOf())
	local kyoten, honjin = tekiyo.Kyoten, tekiyo.Honjin
	return `補充と守備のいない減りは、通常拠点が {kyoten.hoju}・{kyoten.mushubi}、本陣が {honjin.hoju}・{honjin.mushubi}`
end

-- A の補充と守備のいない減り（Kyoten 節）と、B の補充の文
local function aText(): string
	return `守備が目標 {Config.Kyoten.ShubiMokuhyo} を下回ってから {round(Config.Kyoten.HojuMachi)} 秒で目標までの不足分`
end

local function amText(): string
	return `毎秒 {round(Config.Kyoten.MushubiGensho)}`
end

local function bText(settei: HojuTempo.Settei): string
	return `{round(settei.interval)} 秒ごとに最大 {settei.heisu} 兵`
end

-- 窓口の on・off・default を真偽値にする（default は nil）。どれでもなければ失敗にする
local function switchOf(value: any): (boolean?, boolean)
	if value == "default" then
		return nil, true
	elseif value == "on" or value == true or value == "true" then
		return true, false
	elseif value == "off" or value == false or value == "false" then
		return false, false
	end
	error(`on・off・default のどれかで指定する（{tostring(value)}）`, 0)
end

-- 窓口の間隔・兵数・毎秒の減り・対象の引数を読む。省けば nil（Config.luau の HojuTempo 節の値）。正しくなければ失敗にする
local function intervalArg(value: any): number?
	if value == nil then
		return nil
	end
	local seconds = DebugCommand.toNumber(value, "間隔")
	if not (seconds > 0) then
		error("間隔は 0 より大きい秒で指定する", 0)
	end
	return seconds
end

local function heisuArg(value: any): number?
	if value == nil then
		return nil
	end
	local count = DebugCommand.toNumber(value, "兵数")
	if not (count >= 1) then
		error("兵数は 1 以上で指定する", 0)
	end
	return math.floor(count)
end

local function genshoArg(value: any): number?
	if value == nil then
		return nil
	end
	local rate = DebugCommand.toNumber(value, "毎秒の減り")
	if not (rate > 0) then
		error("毎秒の減りは 0 より大きい数で指定する", 0)
	end
	return rate
end

local function taishoArg(value: any): HojuTempo.Taisho?
	if value == nil then
		return nil
	end
	local taisho = HojuTempo.taishoOf(value)
	if not taisho then
		local text = tostring(value)
		error(
			`対象は Zenbu（本陣も含む全部の拠点）か Kyoten（本陣を除く通常拠点だけ）で指定する（{text}）`,
			0
		)
	end
	return taisho
end

-- 窓口に出す記録。ichiran が false なら、下忍待ちと補充の一覧を省く（集計だけ）
local function describe(ichiran: boolean): { [string]: any }
	local record = kiroku
	-- 今の、拠点ごとの補充に使う予備兵（軍団の帳簿を使うステージだけ）
	local yobihei = yobiheiNow()
	local described = if record then HojuTempo.describe(record, os.clock()) else nil
	if described and not ichiran then
		described.machi.list = nil
		described.hoju.list = nil
	end
	return {
		stage = kirokuStage,
		gundan = kirokuGundan,
		setting = describeSettei(),
		kirokuSettei = kirokuSettei,
		setteiRireki = setteiRireki,
		yobihei = if next(yobihei) ~= nil then yobihei else nil,
		yobiheiKaishi = if next(yobiheiKaishi) ~= nil then yobiheiKaishi else nil,
		kiroku = described,
		params = Config.HojuTempo,
	}
end

local function registerDebugCommands()
	DebugCommand.register(
		"SetHojuTempo",
		"<on|off|default> [間隔] [兵数] [対象 Zenbu|Kyoten]",
		"攻めている拠点の補充（#134 の比べる設定の B）を使うか。使う間は、対象の拠点のうち範囲の中に攻める側（拠点の軍の相手の"
			.. "部隊と、敵軍の拠点では倒れていない出撃メンバー）がいる拠点だけ、間隔（秒）ごとに兵数まで補充する（両軍の拠点。攻められて"
			.. "いない拠点と対象の外の拠点は今までどおり、守備が目標 ShubiMokuhyo を下回ってから Kyoten 節の HojuMachi 秒で目標まで）。対象は Zenbu（本陣も含む"
			.. "全部の拠点）か Kyoten（本陣を除く通常拠点だけ）。間隔・兵数・対象を省くと Config.luau の HojuTempo 節の Kogeki。"
			.. "守備の上限・軍団の帳簿の決まりと個体の出し入れは変えない。戦闘の間に打つとすぐ効く。default で既定に戻す。"
			.. "テストプレイを止めれば消える（比べる確認用）",
		function(value, interval, heisu, taisho)
			-- 引数を確かめ終えてから切り替える（失敗した呼び出しで設定を変えない）
			local enabled, isDefault = switchOf(value)
			local newInterval: number? = nil
			local newHeisu: number? = nil
			local newTaisho: HojuTempo.Taisho? = nil
			if not isDefault and enabled then
				newInterval = intervalArg(interval)
				newHeisu = heisuArg(heisu)
				newTaisho = taishoArg(taisho)
			end
			kogekiOverride = enabled
			intervalOverride = newInterval
			heisuOverride = newHeisu
			kogekiTaishoOverride = newTaisho
			noteSettei()
			local settei = setteiOf()
			local a = aText()
			local tail = `{kikuText()}{ryohoText()}{hokaText()}`
			if not settei.kogeki then
				return `攻めている拠点の補充を使わない（A。どの拠点も今までどおり {a}）。{tail}`
			end
			local b = bText(settei)
			if settei.kogekiTaisho == "Kyoten" then
				return `攻めている拠点の補充を使う（B。範囲の中に攻める側がいる通常拠点だけ {b}、両軍の本陣と攻められていない`
					.. `拠点は今までどおり {a}）。{tail}`
			end
			return `攻めている拠点の補充を使う（B。範囲の中に攻める側がいる拠点だけ {b}、攻められていない拠点は今までどおり {a}）。`
				.. tail
		end
	)
	DebugCommand.register(
		"SetMushubiKasoku",
		"<on|off|default> [毎秒の減り] [対象 Zenbu|Kyoten]",
		"守備のいない拠点の制圧の加速（#134 の比べる設定の C）を使うか。使う間は、対象の拠点のうち、攻める側が範囲の中にいて、"
			.. "データの守備の兵数が 0 で、範囲の中に守る者（拠点の軍の倒れていない上忍・首領と、味方軍の拠点では生きている出撃した"
			.. "プレイヤー）がいない拠点だけ、耐久を毎秒この値ずつ減らす（守る者が残る間と対象の外の拠点は今までどおり Kyoten 節の"
			.. " MushubiGensho）。対象は Zenbu（本陣も含む全部の拠点）か"
			.. " Kyoten（本陣を除く通常拠点だけ）。減りと対象を省くと Config.luau の HojuTempo 節の Mushubi。加速の間の減りは"
			.. " DumpGensho の MushubiKasoku に分ける。戦闘の間に打つとすぐ効く。default で既定に戻す。テストプレイを止めれば消える"
			.. "（比べる確認用）",
		function(value, gensho, taisho)
			local enabled, isDefault = switchOf(value)
			local newGensho: number? = nil
			local newTaisho: HojuTempo.Taisho? = nil
			if not isDefault and enabled then
				newGensho = genshoArg(gensho)
				newTaisho = taishoArg(taisho)
			end
			kasokuOverride = enabled
			genshoOverride = newGensho
			kasokuTaishoOverride = newTaisho
			noteSettei()
			local settei = setteiOf()
			local a = amText()
			local tail = `{kikuText()}{ryohoText()}{hokaText()}`
			if not settei.kasoku then
				return `守備のいない拠点の制圧を速めない（A。今までどおり{a}）。{tail}`
			end
			local c = `毎秒 {round(settei.gensho)}`
			if settei.kasokuTaisho == "Kyoten" then
				return `守備のいない拠点の制圧を速める（C。通常拠点で、攻める側が範囲の中にいて、守備の兵数が 0 で、範囲の中に`
					.. `拠点の軍の上忍・首領がいない間だけ{c}。両軍の本陣と、上忍・首領が残る間は今までどおり{a}）。{tail}`
			end
			return `守備のいない拠点の制圧を速める（C。攻める側が範囲の中にいて、守備の兵数が 0 で、範囲の中に拠点の軍の`
				.. `上忍・首領がいない間だけ{c}。上忍・首領が残る間は今までどおり{a}）。{tail}`
		end
	)
	DebugCommand.register(
		"SetHojuKumiawase",
		"<on|off|default> [間隔] [兵数] [毎秒の減り]",
		"攻めている拠点の補充（B）と守備のいない拠点の制圧の加速（C）を組み合わせて使うか（#134 の戻せる組合せの試験）。on で"
			.. " B と C を両方使い、どちらの対象も Config.luau の HojuTempo 節の KumiawaseTaisho（既定 Kyoten。本陣を除く通常拠点"
			.. "だけ）にする。対象の外の拠点（両軍の本陣）は今までどおり A。間隔・兵数・毎秒の減りを省くと HojuTempo 節の Kogeki と"
			.. " Mushubi の値。off で B も C も使わない（A）。default で B と C を既定に戻す。1つずつ替えるときは SetHojuTempo と"
			.. " SetMushubiKasoku に対象も渡す。本陣の配置・守備の追跡・首領の迎え撃ち・個体の上限は変えない（使っていれば返り値で"
			.. "知らせる）。戦闘の間に打つとすぐ効く。テストプレイを止めれば消える（比べる確認用）",
		function(value, interval, heisu, gensho)
			local enabled, isDefault = switchOf(value)
			local newInterval: number? = nil
			local newHeisu: number? = nil
			local newGensho: number? = nil
			if not isDefault and enabled then
				newInterval = intervalArg(interval)
				newHeisu = heisuArg(heisu)
				newGensho = genshoArg(gensho)
			end
			local taisho: HojuTempo.Taisho? = if enabled then Config.HojuTempo.KumiawaseTaisho else nil
			kogekiOverride = enabled
			intervalOverride = newInterval
			heisuOverride = newHeisu
			kogekiTaishoOverride = taisho
			kasokuOverride = enabled
			genshoOverride = newGensho
			kasokuTaishoOverride = taisho
			noteSettei()
			local settei = setteiOf()
			if isDefault then
				return `B と C を既定に戻した（{tekiyoText()}）。{kikuText()}{ryohoText()}{hokaText()}`
			end
			if not enabled then
				return `B と C を使わない（A。どの拠点も今までどおり {aText()}・守備のいない減りは{amText()}）。{kikuText()}`
			end
			local b = bText(settei)
			local c = `毎秒 {round(settei.gensho)}`
			if settei.kogekiTaisho == "Kyoten" and settei.kasokuTaisho == "Kyoten" then
				return `B と C を組み合わせる（通常拠点だけ。攻める側がいれば {b}、守備の兵数が 0 で上忍・首領がいなければ`
					.. `守備のいない減りを{c}。両軍の本陣は今までどおり {aText()}・{amText()}）。{kikuText()}{hokaText()}`
			end
			return `B と C を組み合わせる（本陣も含む全部の拠点。攻める側がいれば {b}、守備の兵数が 0 で上忍・首領がいなければ`
				.. `守備のいない減りを{c}）。{kikuText()}{hokaText()}`
		end
	)
	DebugCommand.register(
		"DumpHojuTempo",
		"[一覧 true|false]",
		"この出撃（決着の後は最後の出撃）の補充のテンポの記録を JSON で返す（#134 の比べる確認用）。false を渡すと下忍待ちと"
			.. "補充の一覧を省く（集計だけ）。setting は今の設定（B の hojuTempo と C の mushubiKasoku とそれぞれの対象 taisho、"
			.. "両方使っているか kumiawase、区分ごとに効く補充と減りの種類 tekiyo、ほかの比べる設定 hoka）、"
			.. "kirokuSettei は記録を始めたときの設定、setteiRireki は戦闘の間に切り替えた設定、yobihei と yobiheiKaishi は今と"
			.. "記録を始めたときの拠点ごとの補充に使う予備兵（帳簿を使うステージだけ）。kiroku の players は出撃メンバーごとの時間"
			.. "（交戦 sento・上忍と首領 jonin・移動 idou・手待ち machi）・近くの敵の数 kinrin・撃破 gekiha と1分あたり・下忍待ち machi"
			.. "（次の下忍へ攻撃できるようになった待ち setteki、終えた理由ごと owari、始めた場面ごと bamen）・まだ制圧していない拠点の"
			.. "時間 kyoten・本陣と通常拠点に分けた時間 kubun、machi.list は下忍待ちの一覧、hoju は補充の種類ごとの集計 toukei"
			.. "（回数・兵数・足せなかった回数・攻める側がいた補充・共闘の補充・守備が目標を下回ってから補充までの秒 machi・補充から表示"
			.. " hyoji と接敵の秒と出し方）と、拠点と拠点の軍ごとの補充の数と"
			.. "予備兵の推移 kyoten（最初の補充の前 mae・最後の補充の後 ato・差 sa・補充で移した heisu・補充のほかに動いた zure）と"
			.. "一覧 list、seiatsu は制圧ごとの耐久の減りの内訳と入ってから制圧までの時間、kubun は本陣 Honjin と通常拠点 Kyoten に"
			.. "分けた、出撃メンバーを合わせた時間・撃破/分・共闘の秒 kyoto・出ている個体の数 kotai・下忍待ち・制圧した軍ごとの制圧"
			.. " seiatsu・補充 hoju・出した敵軍の個体の出し方 shutsugen、fuka は出ている下忍の個体の数と出し方ごとの数（shutsugenKubun"
			.. " は出した敵軍の個体の部隊がいた所ごと）",
		function(ichiran)
			return HttpService:JSONEncode(describe(not (ichiran == false or ichiran == "false")))
		end
	)
	DebugCommand.register(
		"LogHojuTempo",
		"<true|false>",
		"補充（拠点・種類・足した兵数・予備兵の残り）と補充の接敵、下忍待ちの終わりを出力に出す（#134 の確認用）",
		function(value)
			logEnabled = value == true or value == "true"
			return `補充のテンポの記録を{if logEnabled then "出す" else "止めた"}`
		end
	)
end

function HojuTempoService.start()
	KyotenService.setTempoProvider(setteiOf)
	StageService.started:Connect(function()
		-- 前の出撃の記録は、次の出撃で数え直す
		kiroku = nil
		kirokuStage = nil
		kirokuGundan = false
		kirokuSettei = nil
		yobiheiKaishi = {}
		table.clear(setteiRireki)
		table.clear(lastPositions)
		table.clear(lastBamen)
		table.clear(shutsugen)
	end)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Battle" then
			startKiroku()
		else
			stopKiroku()
		end
	end)
	StageService.ketchaku:Connect(stopKiroku)
	EnemyService.kotaiDefeated:Connect(
		function(_model: Model, _butaiId: string, gun: Gun.Gun, position: Vector3, attacker: Player?)
			if gun == TEKI_GUN then
				onTaoreta(position, attacker)
			end
		end
	)
	EnemyService.zensenDefeated:Connect(function(_model: Model, _butaiId: string, gun: Gun.Gun, position: Vector3)
		if gun == TEKI_GUN then
			onTaoreta(position, nil)
		end
	end)
	GeninKotaiService.kotaiSpawned:Connect(function(model: Model, butaiId: string, gun: Gun.Gun, kind: string)
		shutsugen[model] = { at = os.clock(), kind = kind }
		local record = current()
		if record then
			-- 敵軍の個体は、部隊がいた所（敵軍の本陣・通常拠点の範囲の中か外）でも分けて数える
			HojuTempo.shutsugen(record, kind, if gun == TEKI_GUN then shutsugenKubunOf(butaiId) else nil)
			-- 接敵を追っている補充を受けた部隊なら、補充から表示までの秒を残す
			HojuTempo.kotaiDeta(record, os.clock(), butaiId, kind)
		end
	end)
	KyotenService.hojuDone:Connect(onHoju)
	KyotenService.seiatsu:Connect(onSeiatsu)
	registerDebugCommands()

	task.spawn(function()
		while true do
			task.wait(Config.HojuTempo.Interval)
			-- 1回の失敗で記録が止まらないよう、失敗は警告にして次の間隔で続ける
			local ok, err = pcall(sampleNow)
			if not ok then
				warn(`HojuTempoService: 補充のテンポの記録の位置を調べられなかった: {err}`)
			end
		end
	end)
end

return HojuTempoService
