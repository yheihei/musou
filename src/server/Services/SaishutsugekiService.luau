--!strict
-- 戦闘中に倒れた出撃メンバーの再出撃と、パーティーで共有する兵力を持つ。
-- 倒れて Config.luau の Stage 節の秒数がたつと（PlayerService.setRespawner）、兵站線につながった味方軍の安全な拠点のうち、
-- 倒れた位置に一番近い拠点から再出撃させ、兵力を1使う。拠点の選び方は ReplicatedStorage.Shared.Saishutsugeki にある。
--
-- - 交戦中の拠点と、近くに敵（下忍の個体・窓口の敵・上忍と首領の個体、敵軍の部隊と上忍・首領のデータ）がいる拠点は選ばない
--   （#117 の仮採用）。交戦中は、敵軍の部隊が範囲の中にいるか（KyotenService.kogekiOf）、範囲の中の味方軍の部隊が交戦している
-- - 安全な拠点が無ければ、味方軍の本陣の退避側から出し、Config.luau の Stage 節の SaishutsugekiHogo 秒の保護を付ける
--   （DamageService.protect。攻撃・奥義・秘計の入力で外れる）。安全な拠点が無いことだけでは負けにしない
-- - 所有・つながり・安全は、出現し直す直前（周りの読み込みを待った後）に選び直す（PlayerService.spawnAt の resolve）
-- - 負けの決まり（兵力0、本陣の陥落と首領の撃破による戦闘のフェーズの終わり）を先に見る。退避側は味方軍の本陣があるときだけ
-- - 再出撃のたびに、出した拠点・決め方・外した拠点と理由を出力の [Saishutsugeki] の行に書き、窓口の DumpHeiryoku でも返す
--
-- - 出撃（StageService.started）で兵力を Config.luau の Stage 節の Heiryoku に人数の倍率を掛けた数にし
--   （ReplicatedStorage.Shared.PartySize。人数は出撃したときの人数で、途中で抜けても変えない）、
--   workspace の Attribute の Heiryoku でクライアントへ複製する。ロビーのフェーズに戻ったら消す
-- - 兵力が0の状態で出撃メンバーが倒れたら、再出撃させずに heiryokuZero で知らせる。
--   負けにするのは勝敗の判定（ShohaiService）で、知らせた再開の終わりに決まる
-- - 拠点の中では、出撃した順に東西へ並べ、倒れた位置の方を向かせる。高さは地面に合わせる（PlayerService.spawnAt）
-- - 再出撃する拠点が無いとき（配置の構成の無いステージなど）は、出撃地点から出す。兵力は使う
-- - 兵力を使うのは、戦闘のフェーズで倒れ、戦闘のフェーズのうちに再出撃するとき。倒れた1回につき1回だけ使い、
--   出現し直しに失敗して呼び直されたときは使わない
-- - 戦闘のフェーズの外で出現し直す出撃メンバーは、兵力を使わずに出撃地点から出す。
--   兵力0で倒れた人も、負けが決まって戦闘のフェーズが終わったら、すぐに出撃地点から出す
-- - ロビーのフェーズの人と、出撃したメンバーでない人（待機中の人）はロビーに出す。仲間による蘇生は無い
-- - 倒れた位置とフェーズは、倒れたとき（Humanoid.Died）に覚える。位置が分からなければ出撃地点の位置で選ぶ

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Gun = require(ReplicatedStorage.Shared.Gun)
local PartySize = require(ReplicatedStorage.Shared.PartySize)
local Saishutsugeki = require(ReplicatedStorage.Shared.Saishutsugeki)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ButaiService = require(script.Parent.ButaiService)
local DamageService = require(script.Parent.DamageService)
local EnemyService = require(script.Parent.EnemyService)
local HeitansenService = require(script.Parent.HeitansenService)
local JoninKotaiService = require(script.Parent.JoninKotaiService)
local JoninService = require(script.Parent.JoninService)
local KyotenService = require(script.Parent.KyotenService)
local PartyService = require(script.Parent.PartyService)
local PlayerService = require(script.Parent.PlayerService)
local StageService = require(script.Parent.StageService)

local SaishutsugekiService = {}

-- Humanoid を待つ秒数の上限
local HUMANOID_TIMEOUT = 10

-- 兵力。出撃していないときは nil
local heiryoku: number? = nil
-- 出撃したときの兵力（人数で増やした数）。出撃していないときは nil
local initialHeiryoku: number? = nil
-- このステージで兵力0で倒れたことを知らせたか
local zeroNotified = false

-- 倒れたときの記録。位置は倒れたときの HumanoidRootPart の位置（分からなければ nil）、フェーズは倒れたときのフェーズ
type Fall = {
	position: Vector3?,
	phase: StagePhase.Phase,
}

-- 倒れて、まだ出現し直していない人の記録
local falls: { [Player]: Fall } = {}

-- 兵力0で倒れ、負けが決まるのを待っている人。戦闘のフェーズが終わったら出現し直させる
local zeroWaiting: { [Player]: boolean } = {}

-- 出撃したプレイヤーの軍と、相手の軍
local PLAYER_GUN: Gun.Gun = "Mikatagun"
local TEKI_GUN: Gun.Gun = Gun.opponentOf(PLAYER_GUN)

-- 再出撃の行き先。決め方と、立つ位置と向き（拠点が無ければ nil）
type Ikisaki = {
	decision: Saishutsugeki.Decision,
	cframe: CFrame?,
}

-- 直近の再出撃の記録（窓口の DumpHeiryoku で返す）
type Kiroku = {
	kind: Saishutsugeki.Kind,
	kyoten: string?,
	excluded: { { id: string, reason: Saishutsugeki.KikenReason } },
	hogo: boolean,
	at: number,
}
local kirokus: { [Player]: Kiroku } = {}

-- 危険の理由の、出力に書く名前
local KIKEN_LABELS: { [string]: string } = {
	Kosen = "交戦",
	Kotai = "敵の個体",
	Butai = "敵の部隊",
}

local heiryokuZeroEvent = Instance.new("BindableEvent")
-- 兵力が0の状態で出撃メンバーが倒れたときに、倒れた Player で発火する。1回のステージで1回だけ。
-- 勝敗の判定（ShohaiService）が受けて負けにする
SaishutsugekiService.heiryokuZero = heiryokuZeroEvent.Event

-- 兵力。出撃していないときは nil
function SaishutsugekiService.getHeiryoku(): number?
	return heiryoku
end

-- 兵力を書き換えてクライアントへ複製する。nil で消す
function SaishutsugekiService.setHeiryoku(value: number?)
	heiryoku = if value then math.max(math.floor(value), 0) else nil
	workspace:SetAttribute(Saishutsugeki.HEIRYOKU_ATTRIBUTE, heiryoku)
end

-- 拠点で交戦しているか。敵軍の部隊が範囲の中にいるか、範囲の中の拠点の軍の部隊が交戦している
local function isKosen(id: string): boolean
	if KyotenService.kogekiOf(id) > 0 then
		return true
	end
	for _, butaiId in KyotenService.shubiOf(id) do
		if ButaiService.aiteOf(butaiId) then
			return true
		end
	end
	return false
end

-- 再出撃する拠点の候補（今の所属・つながり・交戦・範囲）
local function candidatesNow(): { Saishutsugeki.KyotenInput }
	local candidates: { Saishutsugeki.KyotenInput } = {}
	for _, kyoten in KyotenService.list() do
		local center = KyotenService.centerOf(kyoten.id)
		if center then
			local range = KyotenService.rangeOf(kyoten.id)
			table.insert(candidates, {
				id = kyoten.id,
				gun = kyoten.gun,
				connected = HeitansenService.isConnected(kyoten.gun, kyoten.id),
				x = center.x,
				z = center.z,
				honjin = kyoten.honjin,
				kosen = kyoten.gun == PLAYER_GUN and isKosen(kyoten.id),
				sizeX = if range then range.sizeX else nil,
				sizeZ = if range then range.sizeZ else nil,
				yaw = if range then range.yaw else nil,
			})
		end
	end
	return candidates
end

-- 今の敵の位置。姿を現している体（下忍の個体・窓口の敵・上忍と首領の個体）と、データの部隊・上忍・首領。
-- 潜んでいる伏兵部隊も数える（近くに出すと奇襲で襲ってくる）
local function kikenNow(): { Saishutsugeki.Kiken }
	local list: { Saishutsugeki.Kiken } = {}
	for _, target in EnemyService.getTargets(TEKI_GUN) do
		table.insert(list, { x = target.position.X, z = target.position.Z, kind = "Kotai" })
	end
	for _, target in JoninKotaiService.getTargets(TEKI_GUN) do
		table.insert(list, { x = target.position.X, z = target.position.Z, kind = "Kotai" })
	end
	for _, butai in ButaiService.list() do
		if butai.gun == TEKI_GUN and butai.heisu > 0 then
			table.insert(list, { x = butai.position.x, z = butai.position.z, kind = "Butai" })
		end
	end
	for _, jonin in JoninService.list() do
		if jonin.gun == TEKI_GUN and jonin.health > 0 then
			table.insert(list, { x = jonin.position.x, z = jonin.position.z, kind = "Butai" })
		end
	end
	return list
end

-- 相手の軍の本陣の中心。無ければ nil
local function tekiHonjinOf(): { x: number, z: number }?
	for _, kyoten in KyotenService.list() do
		if kyoten.honjin and kyoten.gun == TEKI_GUN then
			return KyotenService.centerOf(kyoten.id)
		end
	end
	return nil
end

-- 再出撃の行き先。index は出撃した順、position は倒れた位置
local function ikisakiOf(index: number, position: Vector3): Ikisaki
	local candidates = candidatesNow()
	local kiken = kikenNow()
	local decision = Saishutsugeki.decide(candidates, PLAYER_GUN, position.X, position.Z, kiken)
	local id = decision.kyoten
	-- 高さは拠点の目印に合わせる（出現の前に周りを読み込ませる位置になる。足元は PlayerService.spawnAt が地面に合わせる）
	local marker = if id then KyotenService.positionOf(id) else nil
	if not id or not marker then
		return { decision = decision, cframe = nil }
	end
	if decision.kind == "Taihi" then
		for _, candidate in candidates do
			if candidate.id == id then
				local spot = Saishutsugeki.taihiOf(candidate, kiken, index, tekiHonjinOf())
				local at = Vector3.new(spot.x, marker.Y, spot.z)
				return {
					decision = decision,
					cframe = CFrame.lookAt(at, at + Vector3.new(spot.facingX, 0, spot.facingZ)),
				}
			end
		end
	end
	local spot = Vector3.new(marker.X + Saishutsugeki.offsetOf(index), marker.Y, marker.Z)
	local facing = Vector3.new(position.X - spot.X, 0, position.Z - spot.Z)
	if facing.Magnitude < 1e-3 then
		facing = Vector3.new(0, 0, -1)
	end
	return { decision = decision, cframe = CFrame.lookAt(spot, spot + facing.Unit) }
end

-- 外した拠点と理由を、出力に書く形にする
local function describeExcluded(excluded: { { id: string, reason: Saishutsugeki.KikenReason } }): string
	if #excluded == 0 then
		return "なし"
	end
	local parts = {}
	for _, item in excluded do
		table.insert(parts, `{item.id}={KIKEN_LABELS[item.reason] or item.reason}`)
	end
	return table.concat(parts, "、")
end

-- 再出撃を記録し、出力に書く
local function report(player: Player, ikisaki: Ikisaki, hogo: boolean)
	local decision = ikisaki.decision
	kirokus[player] = {
		kind = decision.kind,
		kyoten = decision.kyoten,
		excluded = decision.excluded,
		hogo = hogo,
		at = os.clock(),
	}
	local rest = `兵力 {heiryoku or 0}。外した拠点 {describeExcluded(decision.excluded)}`
	if decision.kind == "Kyoten" then
		print(`[Saishutsugeki] {player.Name} は {decision.kyoten} から再出撃した（{rest}）`)
	elseif decision.kind == "Taihi" then
		local seconds = if hogo then `保護 {Config.Stage.SaishutsugekiHogo} 秒` else "保護なし"
		print(
			`[Saishutsugeki] {player.Name} は本陣 {decision.kyoten} の退避側から再出撃した（{seconds}、{rest}）`
		)
	elseif decision.kind == "Kiken" then
		warn(
			`[Saishutsugeki] {player.Name} は、安全な拠点も退避できる味方軍の本陣も無いので、危険な {decision.kyoten} から再出撃した（{rest}）`
		)
	else
		warn(
			`[Saishutsugeki] {player.Name} は、再出撃する拠点が無いので出撃地点から出した（{rest}）`
		)
	end
end

-- cframe があればそこに、無ければロビーに出現し直す。cframe に出現し直して立たせられたら true
local function spawnAtOrLobby(player: Player, cframe: CFrame?, resolve: PlayerService.Resolve?): boolean
	if cframe then
		return PlayerService.spawnAt(player, cframe, nil, resolve)
	end
	PlayerService.spawnInLobby(player)
	return false
end

-- 兵力0で倒れたら知らせる（1回のステージで1回だけ）。負けにするのは勝敗の判定（ShohaiService）
local function onHeiryokuZero(player: Player)
	if zeroNotified then
		return
	end
	zeroNotified = true
	heiryokuZeroEvent:Fire(player)
end

-- 倒れた人を出現し直させる（PlayerService.setRespawner で登録する）
local function respawn(player: Player)
	-- 倒れた記録は1回だけ使う。出現し直しに失敗して呼び直されたときは記録が無いので、兵力を使わない
	local fall = falls[player]
	falls[player] = nil
	local phase = StageService.getPhase()
	local index = table.find(StageService.getMembers(), player)
	if phase == "Lobby" or not index or PartyService.isWaiting(player) then
		PlayerService.spawnInLobby(player)
		return
	end
	local shutsugekiChiten = StageService.shutsugekiCFrameOf(player)
	if phase ~= "Battle" then
		spawnAtOrLobby(player, shutsugekiChiten)
		return
	end
	if fall and fall.phase == "Battle" then
		local ok, rest = Saishutsugeki.consume(heiryoku or 0)
		if not ok then
			-- 負けは勝敗の判定がこの再開の終わりに決める。決まって戦闘のフェーズが終わったら、
			-- イベントシーンとリザルトに出られるよう、出撃地点から出す（onPhaseChanged）
			zeroWaiting[player] = true
			onHeiryokuZero(player)
			return
		end
		SaishutsugekiService.setHeiryoku(rest)
	end
	local position = (if fall then fall.position else nil)
		or (if shutsugekiChiten then shutsugekiChiten.Position else nil)
		or Vector3.zero
	local ikisaki = ikisakiOf(index, position)
	-- 周りを読み込む間に戦場が変わるので、出現し直す直前に所有・つながり・安全を見直す。
	-- その間に戦闘のフェーズが終わったら（負けが決まったなど）、出撃地点から出す
	-- 保護と記録は、戦闘のフェーズのうちに選んだ行き先へ出現し直せたときだけ付ける
	local battle = true
	local placed = spawnAtOrLobby(player, ikisaki.cframe or shutsugekiChiten, function()
		if StageService.getPhase() ~= "Battle" then
			battle = false
			return shutsugekiChiten
		end
		battle = true
		ikisaki = ikisakiOf(index, position)
		return ikisaki.cframe or shutsugekiChiten
	end)
	if not battle or not placed then
		return
	end
	local hogo = false
	if ikisaki.decision.kind == "Taihi" then
		hogo = DamageService.protect(player, Config.Stage.SaishutsugekiHogo)
	end
	report(player, ikisaki, hogo)
end

-- 戦闘のフェーズが終わったら、兵力0で倒れて負けが決まるのを待っていた人を出現し直させる
-- （イベントシーンとリザルトなら出撃地点、ロビーならロビー）。ロビーのフェーズに戻ったら兵力を消す
local function onPhaseChanged(next: StagePhase.Phase)
	if next ~= "Battle" then
		for player in table.clone(zeroWaiting) do
			zeroWaiting[player] = nil
			task.spawn(respawn, player)
		end
	end
	if next == "Lobby" then
		initialHeiryoku = nil
		SaishutsugekiService.setHeiryoku(nil)
	end
end

-- 倒れたときの位置とフェーズを覚える
local function watchCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", HUMANOID_TIMEOUT) :: Humanoid?
	if not humanoid then
		return
	end
	humanoid.Died:Once(function()
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		falls[player] = { position = if root then root.Position else nil, phase = StageService.getPhase() }
	end)
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		watchCharacter(player, character)
	end)
	if player.Character then
		task.spawn(watchCharacter, player, player.Character)
	end
end

local function registerDebugCommands()
	DebugCommand.register(
		"SetHeiryoku",
		"<兵力>",
		"出撃中の兵力を書き換える（確認用）",
		function(value)
			if heiryoku == nil then
				return `出撃していないので書き換えなかった（フェーズ {StageService.getPhase()}）`
			end
			SaishutsugekiService.setHeiryoku(DebugCommand.toNumber(value, "兵力"))
			return `兵力を {heiryoku} にした`
		end
	)
	DebugCommand.register(
		"DumpHeiryoku",
		"[プレイヤー名]",
		"兵力を JSON で返す。プレイヤーを渡すと、今の位置で倒れたときの再出撃の行き先（kyoten・kind。kind は Kyoten・Taihi・Kiken・None）と"
			.. "危険として外す拠点と理由（excluded。Kosen は交戦、Kotai は近くの敵の体、Butai は近くの敵の部隊）、"
			.. "再出撃の保護の残りの秒数（hogo）、直近の再出撃（last。ago は再出撃してからの秒数）も添える",
		function(name)
			local result: { [string]: any } = {
				heiryoku = heiryoku,
				initial = initialHeiryoku,
				zero = zeroNotified,
			}
			if name ~= nil then
				local player = DebugCommand.findPlayer(name)
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local index = table.find(StageService.getMembers(), player)
				if root and index then
					local decision = ikisakiOf(index, root.Position).decision
					result.kyoten = decision.kyoten
					result.kind = decision.kind
					result.excluded = decision.excluded
				end
				result.hogo = math.round(DamageService.hogoLeft(player) * 100) / 100
				local kiroku = kirokus[player]
				if kiroku then
					result.last = {
						kind = kiroku.kind,
						kyoten = kiroku.kyoten,
						excluded = kiroku.excluded,
						hogo = kiroku.hogo,
						ago = math.round((os.clock() - kiroku.at) * 10) / 10,
					}
				end
			end
			return HttpService:JSONEncode(result)
		end
	)
end

function SaishutsugekiService.start()
	PlayerService.setRespawner(respawn)
	StageService.started:Connect(function(info: StageService.StartInfo)
		zeroNotified = false
		table.clear(falls)
		table.clear(zeroWaiting)
		table.clear(kirokus)
		initialHeiryoku = PartySize.heiryokuOf(Config.Stage.Heiryoku, info.partySize)
		SaishutsugekiService.setHeiryoku(initialHeiryoku)
	end)
	StageService.phaseChanged:Connect(onPhaseChanged)
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		falls[player] = nil
		zeroWaiting[player] = nil
		kirokus[player] = nil
	end)
	registerDebugCommands()
end

return SaishutsugekiService
