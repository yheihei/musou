--!strict
-- 秘計の爆破罠。発動者が中にいる自分の軍の拠点に罠を仕掛け、耐久が上限の割合（Config.luau の Bakuhawana 節の Rate）を
-- 上から下へ越えた瞬間に1回だけ爆発させて、拠点の中の相手を吹き飛ばす。
-- 爆発の判定と兵数の減らし方は ReplicatedStorage.Shared.Bakuhawana、発動できるかの確かめは Hikei.checkBakuhawana、
-- 威力は Config.luau の Bakuhawana 節にある。発動の入口・使用記録・効果の管理は HikeiService にある。
--
-- - 対象は、発動者が範囲の中にいる、発動者の軍の拠点（本陣も含む）。拠点の外と相手の拠点では発動できず（NoTarget）、
--   もう罠を仕掛けた拠点には重ねて使えず（AlreadyActive）、耐久が割合をもう下回った拠点にも使えない（LowTaikyu）。
--   発動できなかった枚は未使用のまま残る
-- - 効果に期限は無い。爆発するか、拠点が制圧されるか、ステージが終わったら罠を外す
-- - 耐久が割合を上から下へ越えるとき、耐久を書き換える前に爆発する（KyotenService.addTaikyuListener）。
--   一度に 0 まで減って制圧されるときも、制圧の前に爆発する
-- - 爆発で減らした部隊の兵数は、拠点の耐久に数えない（ButaiService.changeHeisu の silent）。
--   割合は、個体として出ていない分（兵数 − 個体の数。GeninKotaiService.countOf）に掛ける。下忍の個体は爆発のダメージで
--   1体ずつ倒れて兵数を減らし、これも拠点の耐久に数えない（EnemyService.damage の silent）
--   兵数の減少の知らせは遅れて届くことがあり、制圧した軍の拠点の耐久に数えると、その場で取り返してしまうため
-- - 割合を越えずに制圧されたとき（窓口の SetKyotenGun など）は、爆発せずに罠を外す
-- - 爆発は、拠点の範囲の中の相手の上忍・首領（被ダメージの受け口 JoninService.damage。個体は吹き飛ぶ）・
--   プレイヤー（ガードできない吹き飛びの攻撃）・相手の軍の下忍の体（下忍の個体。味方軍が仕掛けた罠なら窓口で出した敵も。
--   ダメージと吹き飛び。EnemyService.getTargets に相手の軍を渡して引く）にダメージを与え、
--   相手の部隊の兵数を割合で減らす（潜んでいる伏兵部隊も含む）。同じ軍は無傷
-- - 発動者がプレイヤーなら、減らした兵数を撃破数に足す。倒した上忍・首領は受け口が、下忍の個体と窓口で出した敵はとどめとして、
--   発動者の撃破に数える
-- - 減らした兵数のうち、救援が要る味方軍の拠点の中の部隊の分は、発動者の救援数にも足す（KyotenService.kyuenGekihaKa を
--   兵数を減らす前に引く。#151 の PM判断 2026-10-29 11:45）。倒した上忍・首領と下忍の個体の救援数は、撃破の知らせで
--   KyotenService が数える（個体の分は兵数の割合に入れないので、二重に数えない）
-- - 世界には罠の置物も札も出さない（#116 の PM判断 2026-10-24。前は拠点の中心の東に樽と「爆破罠」の札を置いていた）。
--   罠の場所は、仕掛けた軍のミニマップに×で出す（MinimapService.setShikake。位置は拠点の中心。プレイヤーは味方軍なので、
--   味方軍が仕掛けた罠だけ出し、敵軍の罠の位置はクライアントへ出さない）。×は、爆発したら1回だけ短く強調してから消し
--   （MinimapService.removeShikake の Bakuhatsu）、爆発せずに制圧されて外したときとステージの終わりでは強調せずに消す
-- - 爆発した瞬間の現地の演出（閃光の玉と縦の柱・拠点の範囲の端まで広がる輪・墨の煙。#116 の PM判断 2026-10-24）は、
--   Remotes.NotifyBakuhatsu（ReplicatedStorage.Shared.BakuhatsuEnshutsu）で出撃メンバー全員に1回だけ送り、各自の画面の戦場の中に
--   BakuhatsuController が描く。中心は拠点の範囲の中心の地面。仕掛けた軍を問わず送る（爆発した後の場所は隠さない）。割合を越えずに
--   制圧されて外したときとステージの終わりでは送らない。送った記録は窓口の DumpBakuhatsu で引ける
-- - 罠を仕掛けた拠点かを hasTrap で引ける（秘計の判断が、もう罠のある拠点に使わないために引く）
-- - 爆発は爆破罠の実発火として HikeiService.hakka に渡し、仕掛けたプレイヤーの本人に秘計の墨帯のカットインを出させる
--   （#182 の PM判断 2026-10-22 18:47。本人がその拠点を離れていても届く。上忍と首領の罠は送らない）。割合を越えずに制圧されて
--   外したときとステージの終わりでは渡さない

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BakuhatsuEnshutsu = require(ReplicatedStorage.Shared.BakuhatsuEnshutsu)
local Bakuhawana = require(ReplicatedStorage.Shared.Bakuhawana)
local Config = require(ReplicatedStorage.Shared.Config)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local Kyoten = require(ReplicatedStorage.Shared.Kyoten)
local Shikake = require(ReplicatedStorage.Shared.Shikake)
local Stats = require(ReplicatedStorage.Shared.Stats)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ButaiService = require(script.Parent.ButaiService)
local DamageService = require(script.Parent.DamageService)
local EnemyService = require(script.Parent.EnemyService)
local GeninKotaiService = require(script.Parent.GeninKotaiService)
local HikeiService = require(script.Parent.HikeiService)
local JoninService = require(script.Parent.JoninService)
local KyotenService = require(script.Parent.KyotenService)
local MinimapService = require(script.Parent.MinimapService)
local PlayerService = require(script.Parent.PlayerService)
local StageService = require(script.Parent.StageService)

local BakuhawanaService = {}

local HIKEI_ID: Shikake.HikeiId = "Bakuhawana"

-- 爆発の現地の演出の記録（窓口の DumpBakuhatsu）を残す件数
local ENSHUTSU_KIROKU_MAX = 20

-- 仕掛けた罠
type Trap = {
	effect: Hikei.Effect,
	-- 仕掛けた軍
	gun: Gun.Gun,
	-- 発動者がプレイヤーならその Player
	player: Player?,
}

-- 拠点 ID から引く、仕掛けた罠
local traps: { [string]: Trap } = {}

-- 爆発の現地の演出の知らせ（Remotes.NotifyBakuhatsu）と、この出撃で送った記録（古い順。出撃ごとに空にする）
local enshutsuRemote: RemoteEvent
local enshutsuKiroku: { { [string]: any } } = {}

-- 罠のミニマップの×を拠点の中心に出す（仕掛けた軍が味方軍のときだけ MinimapService が出す）
local function addBatsu(kyotenId: string, gun: Gun.Gun)
	local center = KyotenService.centerOf(kyotenId)
	if center then
		MinimapService.setShikake(HIKEI_ID, kyotenId, gun, center.x, center.z)
	end
end

-- 罠のミニマップの×を、理由 riyu で外す（爆発の Bakuhatsu は強調してから消す。×が無ければ何もしない）
local function removeBatsu(kyotenId: string, riyu: Shikake.Riyu)
	MinimapService.removeShikake(HIKEI_ID, kyotenId, riyu)
end

-- 爆発の現地の演出を、出撃メンバー全員の画面に1回出させる。中心は拠点の範囲の中心の地面（拠点の目印の下の面）、輪は拠点の範囲の
-- 端まで広がる。trap は爆発した罠
local function sendEnshutsu(kyotenId: string, center: Vector3, trap: Trap)
	local range = KyotenService.rangeOf(kyotenId)
	local bakuhatsu: BakuhatsuEnshutsu.Bakuhatsu = {
		kyoten = kyotenId,
		x = center.X,
		y = KyotenService.bottomOf(kyotenId) or center.Y,
		z = center.Z,
		hankei = BakuhatsuEnshutsu.hankeiOf(range and range.sizeX, range and range.sizeZ),
	}
	local members = StageService.getMembers()
	for _, member in members do
		enshutsuRemote:FireClient(member, bakuhatsu)
	end
	table.insert(enshutsuKiroku, {
		kyoten = kyotenId,
		gun = trap.gun,
		user = trap.effect.user,
		name = if trap.player then trap.player.Name else trap.effect.user,
		x = math.round(bakuhatsu.x * 10) / 10,
		y = math.round(bakuhatsu.y * 10) / 10,
		z = math.round(bakuhatsu.z * 10) / 10,
		hankei = bakuhatsu.hankei,
		okutta = #members,
	})
	while #enshutsuKiroku > ENSHUTSU_KIROKU_MAX do
		table.remove(enshutsuKiroku, 1)
	end
end

-- 罠を爆発させ、拠点の中の相手にダメージを与える。罠の効果は終える
local function explode(kyotenId: string, trap: Trap)
	if traps[kyotenId] == trap then
		traps[kyotenId] = nil
	end
	local opponent = Gun.opponentOf(trap.gun)
	local power = Config.Bakuhawana.Power
	local center = KyotenService.positionOf(kyotenId)
	local player = trap.player
	local attacker = if player and player.Parent then player else nil
	local kills = 0
	local kyuenKills = 0

	for _, jonin in JoninService.list() do
		if
			jonin.gun == opponent
			and not Jonin.isDefeated(jonin)
			and KyotenService.contains(kyotenId, jonin.position)
		then
			-- 個体として出ていれば、拠点の中心から吹き飛ぶ。倒した上忍と首領は、受け口が発動者の撃破数に数える
			local hit = if center
				then {
					reaction = "Knockback" :: Config.Reaction,
					origin = center,
					force = Config.Bakuhawana.Knockback,
					-- 秘計の当たり（敵のガードで防がない案。Config.luau の TekiGuard 節の Fusegu。#108）
					kogeki = "Hikei",
				}
				else nil
			JoninService.damage(jonin.id, power, attacker, hit, "Sonota:Bakuhawana")
		end
	end

	for _, butai in ButaiService.list() do
		if butai.gun == opponent and KyotenService.contains(kyotenId, butai.position) then
			local loss = Bakuhawana.heisuLoss(butai.heisu - GeninKotaiService.countOf(butai.id))
			-- 救援数に数えるかは、兵数を減らす前に見る（倒す前の攻める軍で見る）
			local kyuen = loss > 0 and attacker ~= nil and KyotenService.kyuenGekihaKa(butai.gun, butai.position)
			if loss > 0 and ButaiService.changeHeisu(butai.id, -loss, true) then
				kills += loss
				if kyuen then
					kyuenKills += loss
				end
			end
		end
	end

	if opponent == "Mikatagun" and center then
		for _, member in StageService.getMembers() do
			local character = member.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and KyotenService.contains(kyotenId, { x = root.Position.X, z = root.Position.Z }) then
				DamageService.damage(member, {
					origin = center,
					power = power,
					reaction = "Knockback",
					guardable = false,
				})
			end
		end
	end

	if center then
		local amount = Stats.damage(1, power, 0)
		for _, target in EnemyService.getTargets(opponent) do
			local position: Vector3 = target.position
			if KyotenService.contains(kyotenId, { x = position.X, z = position.Z }) then
				EnemyService.damage(target.ref, amount, attacker, {
					reaction = "Knockback",
					origin = center,
					force = Config.Bakuhawana.Knockback,
				}, true)
			end
		end
	end

	if player and player.Parent and kills > 0 then
		PlayerService.addGekihasu(player, kills)
	end
	if player and player.Parent and kyuenKills > 0 then
		PlayerService.addKyuensu(player, kyuenKills)
	end
	if center then
		sendEnshutsu(kyotenId, center, trap)
	end
	-- 爆破罠の実発火（爆発した瞬間）。使用回数とダメージには触れず、仕掛けた本人へ知らせるだけ
	HikeiService.hakka(trap.effect, "Bakuhatsu", kyotenId)
	-- ミニマップの元の×を1回だけ短く強調してから消す（効果を終えるときの撤去では打ち切らない）
	removeBatsu(kyotenId, "Bakuhatsu")
	HikeiService.finishEffect(trap.effect, "Ended")
end

-- 爆破罠を仕掛けた拠点か（発動の確かめの AlreadyActive と同じ見方）
function BakuhawanaService.hasTrap(kyotenId: string): boolean
	return traps[kyotenId] ~= nil
end

local function activate(context: HikeiService.Context): (boolean, Hikei.UseFailure?)
	local kyotenId = KyotenService.kyotenOfHatsudosha({ x = context.position.X, z = context.position.Z }, context.jonin)
	local kyoten = if kyotenId then KyotenService.get(kyotenId) else nil
	local failure = Hikei.checkBakuhawana(
		if kyotenId and kyoten
			then {
				gun = kyoten.gun,
				taikyu = kyoten.taikyu,
				threshold = Bakuhawana.threshold(Kyoten.maxTaikyu(kyoten)),
				active = traps[kyotenId] ~= nil,
			}
			else nil,
		context.gun
	)
	if failure or not kyotenId or not kyoten then
		return false, failure or "NoTarget"
	end
	local effect = HikeiService.addEffect({
		hikei = HIKEI_ID,
		user = context.user,
		gun = context.gun,
		target = kyotenId,
		targetGun = kyoten.gun,
		now = context.now,
		duration = nil,
	})
	if not effect then
		return false, "NoTarget"
	end
	traps[kyotenId] = { effect = effect, gun = context.gun, player = context.player }
	-- 世界には何も置かず、仕掛けた軍のミニマップに×だけを出す。プレイヤーは味方軍なので、敵軍の罠の位置は出さない
	addBatsu(kyotenId, context.gun)
	return true, nil
end

-- 罠を外す。ミニマップの×は、爆発せずに外したとき（制圧）とステージの終わりに強調せずに消す（爆発の×は強調を続ける）
local function finish(effect: Hikei.Effect, reason: HikeiService.FinishReason)
	local kyotenId = effect.target
	local trap = traps[kyotenId]
	if trap and trap.effect == effect then
		traps[kyotenId] = nil
	end
	removeBatsu(kyotenId, if reason == "StageEnd" then "StageEnd" else "Tekkyo")
end

-- 耐久が割合を上から下へ越えるなら、書き換える前（制圧の前）に爆発させる
local function onTaikyuChanging(kyotenId: string, before: number, after: number)
	local trap = traps[kyotenId]
	local kyoten = KyotenService.get(kyotenId)
	if not trap or not kyoten or kyoten.gun ~= trap.gun then
		return
	end
	if Bakuhawana.crossed(before, after, Kyoten.maxTaikyu(kyoten)) then
		explode(kyotenId, trap)
	end
end

-- 割合を越えずに制圧されたら（窓口の SetKyotenGun など）、爆発させずに罠を外す
local function onSeiatsu(kyotenId: string, _gun: Gun.Gun, previous: Gun.Gun)
	local trap = traps[kyotenId]
	if trap and trap.gun == previous then
		traps[kyotenId] = nil
		HikeiService.finishEffect(trap.effect, "Ended")
	end
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpBakuhatsu",
		"",
		"この出撃で送った爆破罠の爆発の現地の演出の記録（爆発1回に1件。拠点 kyoten・仕掛けた軍 gun・仕掛けた人 user と name・中心 x y z・"
			.. `輪の半径 hankei・送った人数 okutta。古い順に新しい {ENSHUTSU_KIROKU_MAX} 件）を JSON で返す`,
		function()
			return HttpService:JSONEncode(enshutsuKiroku)
		end
	)
end

function BakuhawanaService.start()
	enshutsuRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("NotifyBakuhatsu") :: RemoteEvent
	HikeiService.register(HIKEI_ID, { activate = activate, finish = finish })
	KyotenService.addTaikyuListener(onTaikyuChanging)
	KyotenService.seiatsu:Connect(onSeiatsu)
	StageService.started:Connect(function()
		table.clear(enshutsuKiroku)
	end)
	registerDebugCommands()
end

return BakuhawanaService
