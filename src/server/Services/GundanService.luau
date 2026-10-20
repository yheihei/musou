--!strict
-- 軍団の帳簿（#181 の試作）を、帳簿を使う試験用ステージ（Stages.luau の gundan。伊賀1・軍団の帳簿）の戦場につなぐ。
-- 帳簿の計算は ReplicatedStorage.Shared.Gundan、仮の値は Config.luau の Gundan 節にある。
-- 帳簿を使わないステージでは、ほかのサービスに渡す関数を外すので、守備の補充・伏兵・上忍の撃破は今までどおり。
--
-- - 出撃（StageService.started）で、ステージの配置から開始時の帳簿を作る（Gundan.forStage）
-- - 部隊を進める間隔（Config.luau の Butai 節の MoveInterval）ごとに、戦闘のフェーズの間だけ次を進める
--   - 全部隊の兵数を帳簿に合わせる（douki。交戦・changeHeisu・爆破罠・個体の撃破。爆破罠は heisuLost を出さないので、
--     知らせに頼らず兵数で合わせる）
--   - 部隊を失った上忍は、#102 の合流の判断（HoshinService）の合流先を再編先として渡し（setSaihensaki）、
--     上忍が実際に道に沿って歩いて再編先の中に着いたときだけ着いたことにする（tochaku）
--   - 再編の間は、再編先の中にいて、拠点を自分の軍が持ち、相手の部隊が範囲の中にいなくて、率いる部隊が交戦していない間だけ、
--     SaihenInterval ごとに SaihenHeisu を予備兵から率いる部隊へ移す。率いる部隊が無ければ再編先に作り（上忍に率いさせ、
--     元の部隊の方針を継がせる）、再編を終えるまで再編先にとどめる（HoshinService.overrideKyoten）
--   - 再起待ちの上忍は、SaikiDelay 秒たち予備兵があれば、再起先（Gundan.saikisakiOf。兵站線につながり安全な通常拠点で
--     本陣に一番近いもの、無ければ安全な本陣）に体力を上限の SaikiHealth で戻す（JoninService.saiki）
--   - 記録（陥落した拠点で守備を作れない時間・予備兵なしの再起待ちの時間）を進め、複製する
-- - 部隊を外す前に、外す前の兵数で douki してから removeButai（伏兵の期限は返却、ほかは敗走）
-- - 拠点の補充と守備の部隊を作る量を帳簿で決める（予備兵 0 なら補充しない。取った側には守備の軍団が無いので作らない）
-- - 拠点の陥落で kanraku（範囲の中の部隊の敗走と、守備の軍団の予備兵の陥落。まとめて減った量を記録する）
-- - 伏兵は出所の軍団の予備兵から出す（プレイヤーは首領の軍団。0 兵なら不発 NoYobihei で、使用回数を消費しない。
--   NPC の所属が合わなければ首領の軍団へ振り替えず、所属不整合として記録する）
-- - 上忍の撃破（JoninService.defeated）で gekiha。撃破数と士気は JoninService とほかのサービスが実際の撃破ごとに数える
--   （再起では defeated を出さない。重ねての知らせは帳簿が数えない）。首領の再起・兵力 0 での勝敗は足さない
-- - 複製（戦闘のフェーズの間だけ。出たら外す）
--   - workspace の Attribute の GundanShiken（true）・SoheiryokuMikatagun・SoheiryokuTekigun（軍の総兵力。整数）。
--     差はクライアントが Gundan.saOf と同じ式（味方軍 − 敵軍）で求める
--   - 部隊（ReplicatedStorage.Butai）と上忍・首領（ReplicatedStorage.Jonin）の Configuration の Gundan（軍団 ID）・
--     GundanYobihei（予備兵）・GundanZanheiryoku（残兵力）・GundanJotai（状態）・GundanRiyu（理由。無ければ nil）。
--     帳簿に無い部隊（窓口の AddButai など）には付けない
-- - 窓口の DumpGundan・LogGundan・GundanSaikiNow・GundanSonmoYobihei（確認用）

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Butai = require(ReplicatedStorage.Shared.Butai)
local Config = require(ReplicatedStorage.Shared.Config)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Gundan = require(ReplicatedStorage.Shared.Gundan)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ButaiService = require(script.Parent.ButaiService)
local FukuheiService = require(script.Parent.FukuheiService)
local HikeiService = require(script.Parent.HikeiService)
local HoshinService = require(script.Parent.HoshinService)
local JoninService = require(script.Parent.JoninService)
local KyotenService = require(script.Parent.KyotenService)
local StageService = require(script.Parent.StageService)

local GundanService = {}

-- workspace に置く Attribute の名前
GundanService.SHIKEN_ATTRIBUTE = "GundanShiken"
GundanService.SOHEIRYOKU_ATTRIBUTES = {
	Mikatagun = "SoheiryokuMikatagun",
	Tekigun = "SoheiryokuTekigun",
} :: { [Gun.Gun]: string }

-- 部隊と上忍の Configuration に置く Attribute の名前
local ATTRIBUTES = { "Gundan", "GundanYobihei", "GundanZanheiryoku", "GundanJotai", "GundanRiyu" }

-- 帳簿と戦場の食い違い（douki の問題）を窓口に残す件数
local MONDAI_MAX = 20

-- 帳簿を使うステージに出撃している間の帳簿。使わないステージとロビーでは nil
local state: Gundan.State? = nil
local stageId: string? = nil
-- 帳簿を作ったときの問題と、戦場との食い違い（新しいものを後ろに、MONDAI_MAX 件まで）
local mondai: { string } = {}
-- 出来事を出力に出すか（窓口の LogGundan）
local logEnabled = false
-- 複製している Attribute があるか
local published = false
local elapsed = 0

local function log(message: string)
	if logEnabled then
		print(`[Gundan] {message}`)
	end
end

local function addMondai(message: string)
	table.insert(mondai, message)
	while #mondai > MONDAI_MAX do
		table.remove(mondai, 1)
	end
	log(`問題: {message}`)
end

-- 部隊の兵数を帳簿に合わせる。帳簿に無い部隊は合わせない
local function sync(current: Gundan.State, butai: Butai.Butai)
	if not Gundan.ofButai(current, butai.id) then
		return
	end
	local loss, problem = Gundan.douki(current, butai.id, butai.heisu)
	if problem then
		addMondai(problem)
	elseif loss > 0 then
		log(`部隊 {butai.id} の兵数 {butai.heisu}（損耗 {loss}）`)
	end
end

-- 部隊を外す前（ButaiService.setRemoveHook）。外す前の兵数で合わせてから、外し方に沿って帳簿から外す
local function onRemoving(butai: Butai.Butai, mode: ButaiService.RemoveMode)
	local current = state
	if not current then
		return
	end
	local gundan = Gundan.ofButai(current, butai.id)
	if not gundan then
		return
	end
	sync(current, butai)
	local rest = Gundan.removeButai(current, butai.id, mode)
	log(
		`部隊 {butai.id} を外した（{if mode == "Henkyaku" then "返却" else "敗走"} {rest}）。軍団 {gundan.id} は {gundan.jotai}`
	)
end

-- 拠点の補充と守備の部隊を作る量（KyotenService.setHojuProvider）
local function hojuOf(kyotenId: string, gun: Gun.Gun, butaiId: string, want: number, create: boolean): number
	local current = state
	if not current then
		return want
	end
	if create then
		-- 取った側には守備の軍団が無いので作らない。陥落した側の守備の軍団は予備兵を失っている
		local shubi = Gundan.shubiOf(current, kyotenId, gun)
		local moved = if shubi then Gundan.addButai(current, shubi.id, butaiId, want) else 0
		if moved > 0 then
			log(
				`拠点 {kyotenId} の守備の部隊 {butaiId} を軍団 {(shubi :: Gundan.Gundan).id} の予備兵から {moved} で作った`
			)
		end
		return moved
	end
	-- 帳簿の外の部隊（窓口の AddButai）は補充しない
	if not Gundan.ofButai(current, butaiId) then
		return 0
	end
	local moved = Gundan.hoju(current, butaiId, want)
	if moved > 0 then
		log(`拠点 {kyotenId} の部隊 {butaiId} に予備兵から {moved} を補充した`)
	end
	return moved
end

-- 陥落の後片付けの前（KyotenService.setKanrakuHook）。範囲の中の部隊の兵数を合わせてから、陥落の帳簿をつける
local function onKanraku(kyotenId: string, previous: Gun.Gun, haisoButai: { string })
	local current = state
	if not current then
		return
	end
	for _, id in haisoButai do
		local butai = ButaiService.get(id)
		if butai then
			sync(current, butai)
		end
	end
	local before = #current.kiroku.kanraku
	local lost = Gundan.kanraku(current, kyotenId, previous, haisoButai, os.clock())
	local record = current.kiroku.kanraku[before + 1]
	log(
		`拠点 {kyotenId} が {previous} から陥落: まとめて {lost} 減った（敗走 {if record
			then record.haiso
			else 0}・陥落 {if record then record.kanraku else 0}）`
	)
end

-- 伏兵部隊の兵数（FukuheiService.setHeisuProvider）。プレイヤーが使ったら首領の軍団、上忍か首領が使ったらその軍団から
local function fukuheiOf(context: HikeiService.Context, butaiId: string, want: number): (number, Hikei.UseFailure?)
	local current = state
	if not current then
		return want, nil
	end
	local characterId = if context.player then nil else (context.jonin or context.user)
	local moved, failure = Gundan.fukuhei(current, context.gun, characterId, butaiId, want)
	if moved <= 0 then
		log(`伏兵 {butaiId}（{context.userName}）は不発: {failure or "?"}`)
		return 0, "NoYobihei"
	end
	log(`伏兵 {butaiId}（{context.userName}）を予備兵から {moved} で出した`)
	return moved, nil
end

-- 上忍と首領が倒れた（JoninService.defeated）
local function onDefeated(id: string, _attacker: Player?)
	local current = state
	if not current then
		return
	end
	local gundan = Gundan.ofJonin(current, id)
	if not gundan or gundan.kind ~= "Jonin" then
		return
	end
	local led = gundan.butai
	local jotai, counted = Gundan.gekiha(current, gundan.id, os.clock())
	if led then
		-- 再編の間に再編先にとどめていた部隊は、上忍なしで方針に戻す（とどめていなければ何もしない）
		HoshinService.release(led)
	end
	log(
		`上忍 {id} の撃破: 軍団 {gundan.id} は {jotai or "?"}{if gundan.reason
			then `（{gundan.reason}）`
			else ""}{if counted then "" else "（重ねての知らせ。数えない）"}`
	)
end

-- 再起先を選ぶときの、軍 gun から見た拠点の中身
local function kouhoOf(gun: Gun.Gun): { Gundan.Kouho }
	local list = KyotenService.list()
	local honjin: Butai.Point? = nil
	for _, kyoten in list do
		if kyoten.honjin and kyoten.gun == gun then
			honjin = KyotenService.centerOf(kyoten.id)
		end
	end
	local result: { Gundan.Kouho } = {}
	for _, kyoten in list do
		local center = KyotenService.centerOf(kyoten.id)
		if not center then
			continue
		end
		table.insert(result, {
			id = kyoten.id,
			gun = kyoten.gun,
			honjin = kyoten.honjin,
			anzen = KyotenService.kogekiOf(kyoten.id) == 0,
			renketsu = not KyotenService.isKoritsu(kyoten.id),
			kyori = if honjin then Butai.distance(center, honjin) else 0,
		})
	end
	return result
end

-- 再起待ちの上忍を、再起できるようになったら再起先に戻す
local function stepSaiki(current: Gundan.State, gundan: Gundan.Gundan, jonin: Jonin.Jonin, now: number)
	if not Gundan.isSaikiReady(gundan, now) then
		return
	end
	local saki, reason = Gundan.saikisakiOf(kouhoOf(gundan.gun), gundan.gun)
	local rate, failure = Gundan.saiki(current, gundan.id, saki, now, reason)
	if not rate or not saki then
		if failure then
			log(
				`上忍 {jonin.id} は再起できない: {failure}{if gundan.reason
					then `（{gundan.reason}）`
					else ""}`
			)
		end
		return
	end
	local center = KyotenService.centerOf(saki) or jonin.position
	JoninService.saiki(jonin.id, saki, center, rate)
	log(
		`上忍 {jonin.id} が {saki} に再起（{gundan.saikiCount} 回目、予備兵 {gundan.yobihei}、状態 {gundan.jotai}）`
	)
end

-- 再編。再編先の中で、安全で交戦していなければ、予備兵から率いる部隊へ移す
local function stepSaihen(current: Gundan.State, gundan: Gundan.Gundan, jonin: Jonin.Jonin, now: number)
	local saki = gundan.saihensaki
	local kyoten = if saki then KyotenService.get(saki) else nil
	local led = gundan.butai
	local ledButai = if led then ButaiService.get(led) else nil
	local position = if ledButai then ledButai.position else jonin.position
	local susumeru = saki ~= nil
		and kyoten ~= nil
		and kyoten.gun == gundan.gun
		and KyotenService.contains(saki, position)
		and KyotenService.kogekiOf(saki) == 0
		and not (led and ButaiService.aiteOf(led))
	local move = Gundan.saihenStep(current, gundan.id, now, susumeru)
	if move and saki then
		if move.created then
			local created = ButaiService.add({
				id = move.butai,
				gun = gundan.gun,
				heisu = move.amount,
				position = { x = jonin.position.x, z = jonin.position.z },
				jonin = jonin.id,
				kyoten = saki,
			})
			if created then
				JoninService.setButai(jonin.id, created.id)
				HoshinService.inheritHoshin(created.id, gundan.id)
				-- 再編を終えるまで再編先にとどめる
				HoshinService.overrideKyoten(created.id, saki)
				log(`上忍 {jonin.id} が {saki} で部隊 {created.id} を予備兵から {move.amount} で作った`)
			else
				-- 戦場に出せなければ予備兵へ戻す
				Gundan.removeButai(current, move.butai, "Henkyaku")
			end
		else
			ButaiService.changeHeisu(move.butai, move.amount)
			log(`上忍 {jonin.id} の部隊 {move.butai} に予備兵から {move.amount} を移した（再編）`)
		end
	end
	local after = gundan.butai
	if gundan.jotai == "Kenzai" and after then
		-- 再編を終えたら方針に戻す
		HoshinService.release(after)
		log(`上忍 {jonin.id} の再編を終えた（部隊 {after}、予備兵 {gundan.yobihei}）`)
	end
end

-- 上忍の軍団を1つ進める
local function stepJonin(current: Gundan.State, gundan: Gundan.Gundan, now: number)
	local joninId = gundan.jonin
	local jonin = if joninId then JoninService.get(joninId) else nil
	if not joninId or not jonin then
		return
	end
	local jotai = gundan.jotai
	if jotai == "Kenzai" or jotai == "Taijo" then
		return
	end
	if jotai == "Saikimachi" then
		stepSaiki(current, gundan, jonin, now)
		return
	end
	local led = gundan.butai
	if (jotai == "Kikan" or jotai == "KikanFuno") and led then
		-- 再編中に再編先を失い、率いる部隊があるまま帰還に戻った。再編先にとどめていた部隊を方針に戻す
		HoshinService.release(led)
	end
	if JoninService.isStranded(joninId) then
		-- #102 の合流の判断の合流先を再編先にする
		local decision = HoshinService.joninDecisionOf(joninId)
		if decision then
			if decision.kind == "Kyoten" and decision.kyoten then
				Gundan.setSaihensaki(current, gundan.id, decision.kyoten)
			elseif decision.riyu == "KeiroNashi" then
				Gundan.setSaihensaki(current, gundan.id, nil, "NoRoute")
			elseif decision.riyu == "Kiken" then
				Gundan.setSaihensaki(current, gundan.id, nil, "Kiken")
			end
		end
		-- 実際に歩いて再編先の中に着いたとき（道筋を歩き終えて、上忍の位置が再編先の範囲の中にある）だけ着いたことにする。
		-- 部隊を失ったときにもう再編先の中にいた上忍は、歩かずに着いている
		local saki = gundan.saihensaki
		if
			gundan.jotai == "Kikan"
			and saki
			and JoninService.kikanKyotenOf(joninId) == nil
			and KyotenService.contains(saki, jonin.position)
		then
			local arrived = Gundan.tochaku(current, gundan.id, now)
			log(`上忍 {joninId} が再編先 {saki} に着いた（{arrived or "?"}）`)
		end
	end
	if gundan.jotai == "Saihen" or gundan.jotai == "Bobi" then
		stepSaihen(current, gundan, jonin, now)
	end
end

-- 拠点 ID から引く、今の持ち主の軍
local function ownersOf(): { [string]: Gun.Gun }
	local owners = {}
	for _, kyoten in KyotenService.list() do
		owners[kyoten.id] = kyoten.gun
	end
	return owners
end

local function setGundanAttributes(instance: Instance, gundan: Gundan.Gundan?)
	instance:SetAttribute("Gundan", if gundan then gundan.id else nil)
	instance:SetAttribute("GundanYobihei", if gundan then gundan.yobihei else nil)
	instance:SetAttribute("GundanZanheiryoku", if gundan then Gundan.zanheiryokuOf(gundan) else nil)
	instance:SetAttribute("GundanJotai", if gundan then gundan.jotai else nil)
	instance:SetAttribute("GundanRiyu", if gundan then gundan.reason else nil)
end

-- フォルダの下の Configuration の、軍団の Attribute を外す
local function clearAttributesIn(folderName: string)
	local container = ReplicatedStorage:FindFirstChild(folderName)
	if not container then
		return
	end
	for _, child in container:GetChildren() do
		for _, name in ATTRIBUTES do
			child:SetAttribute(name, nil)
		end
	end
end

-- 総兵力と、部隊と上忍の軍団の様子を複製する
local function publish(current: Gundan.State)
	workspace:SetAttribute(GundanService.SHIKEN_ATTRIBUTE, true)
	for _, gun in Gun.list do
		workspace:SetAttribute(GundanService.SOHEIRYOKU_ATTRIBUTES[gun], Gundan.soheiryokuOf(current, gun))
	end
	local butaiFolder = ReplicatedStorage:FindFirstChild(ButaiService.FOLDER)
	if butaiFolder then
		for _, child in butaiFolder:GetChildren() do
			setGundanAttributes(child, Gundan.ofButai(current, child.Name))
		end
	end
	local joninFolder = ReplicatedStorage:FindFirstChild(JoninService.FOLDER)
	if joninFolder then
		for _, child in joninFolder:GetChildren() do
			setGundanAttributes(child, Gundan.ofJonin(current, child.Name))
		end
	end
	published = true
end

-- 複製した Attribute を外す
local function unpublish()
	if not published then
		return
	end
	published = false
	workspace:SetAttribute(GundanService.SHIKEN_ATTRIBUTE, nil)
	for _, gun in Gun.list do
		workspace:SetAttribute(GundanService.SOHEIRYOKU_ATTRIBUTES[gun], nil)
	end
	clearAttributesIn(ButaiService.FOLDER)
	clearAttributesIn(JoninService.FOLDER)
end

-- ほかのサービスに渡した関数を外す（今までどおりの動きに戻す）
local function uninstall()
	ButaiService.setRemoveHook(nil)
	KyotenService.setHojuProvider(nil)
	KyotenService.setKanrakuHook(nil)
	FukuheiService.setHeisuProvider(nil)
end

local function install()
	ButaiService.setRemoveHook(onRemoving)
	KyotenService.setHojuProvider(hojuOf)
	KyotenService.setKanrakuHook(onKanraku)
	FukuheiService.setHeisuProvider(fukuheiOf)
end

local function clear()
	uninstall()
	unpublish()
	state = nil
	stageId = nil
	table.clear(mondai)
	elapsed = 0
end

-- 戦闘のフェーズの間、帳簿を進めて複製する
local function step()
	local current = state
	if not current then
		return
	end
	if StageService.getPhase() ~= "Battle" then
		unpublish()
		return
	end
	local now = os.clock()
	for _, butai in ButaiService.list() do
		sync(current, butai)
	end
	for _, id in table.clone(current.order) do
		local gundan = current.gundan[id]
		if gundan.kind == "Jonin" then
			stepJonin(current, gundan, now)
		end
	end
	Gundan.kirokuStep(current, ownersOf(), now)
	publish(current)
end

-- 出撃したステージが帳簿を使うなら、開始時の帳簿を作って関数を渡す。使わなければ何もしない（今までどおり）
local function onStarted(info: StageService.StartInfo)
	clear()
	local stage = Stages.get(info.stageId)
	if not stage or not stage.gundan then
		return
	end
	local created, problems = Gundan.forStage(info.stageId)
	if not created then
		for _, problem in problems do
			addMondai(problem)
		end
		return
	end
	for _, problem in problems do
		addMondai(problem)
	end
	state = created
	stageId = info.stageId
	install()
	log(
		`{info.stageId} の帳簿を作った（味方軍 {Gundan.soheiryokuOf(created, "Mikatagun")}・敵軍 {Gundan.soheiryokuOf(
			created,
			"Tekigun"
		)}）`
	)
end

local function round(value: number): number
	return math.round(value * 10) / 10
end

local function describe(): { [string]: any }
	local current = state
	if not current then
		return { active = false, stage = StageService.getStage(), mondai = table.clone(mondai) }
	end
	local now = os.clock()
	local list = {}
	for _, gundan in Gundan.list(current) do
		local description = Gundan.describe(gundan)
		local gekihaAt = gundan.gekihaAt
		description.gekihaAt = nil
		description.saikiMachi = if gekihaAt then round(now - gekihaAt) else nil
		description.noYobihei = if current.kiroku.noYobihei[gundan.id]
			then round(current.kiroku.noYobihei[gundan.id])
			else nil
		table.insert(list, description)
	end
	local actual: { [string]: number } = {}
	for _, butai in ButaiService.list() do
		actual[butai.id] = butai.heisu
	end
	local kanraku = {}
	for _, record in current.kiroku.kanraku do
		local at = record.at
		table.insert(kanraku, {
			kyoten = record.kyoten,
			gun = record.gun,
			-- 陥落してからの秒数
			mae = if at then round(now - at) else nil,
			haiso = record.haiso,
			kanraku = record.kanraku,
			matome = record.haiso + record.kanraku,
		})
	end
	local shubiFuka = {}
	for kyotenId, seconds in current.kiroku.shubiFuka do
		shubiFuka[kyotenId] = round(seconds)
	end
	local mikatagun = Gundan.soheiryokuOf(current, "Mikatagun")
	local tekigun = Gundan.soheiryokuOf(current, "Tekigun")
	return {
		active = true,
		stage = stageId,
		soheiryoku = { Mikatagun = mikatagun, Tekigun = tekigun },
		sa = Gundan.saText(Gundan.saOf(current)),
		gundan = list,
		kiroku = {
			kanraku = kanraku,
			shubiFuka = shubiFuka,
			fuseigo = table.clone(current.kiroku.fuseigo),
			fuhatsu = current.kiroku.fuhatsu,
		},
		kensa = Gundan.kensa(current, actual),
		mondai = table.clone(mondai),
	}
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpGundan",
		"",
		"軍団の帳簿（#181。帳簿を使う試験用ステージだけ）を JSON で返す。両軍の総兵力 soheiryoku と差 sa、軍団ごとの状態 jotai・"
			.. "現在兵 genzaihei・予備兵 yobihei・残兵力 zanheiryoku・部隊の内訳 butai・率いる部隊 hikiiru・再編先 saihensaki・理由 reason・"
			.. "損耗の内訳 sonmo・再起の回数 saikiCount・再起待ちの秒数 saikiMachi・予備兵なしの再起待ちの秒数 noYobihei、"
			.. "記録 kiroku（陥落ごとにまとめて減った量 kanraku、陥落した拠点で守備を作れなかった秒数 shubiFuka、所属不整合 fuseigo、"
			.. "伏兵の不発の回数 fuhatsu）、戦場との照合の問題 kensa、douki の問題 mondai",
		function()
			return HttpService:JSONEncode(describe())
		end
	)
	DebugCommand.register(
		"LogGundan",
		"<true|false>",
		"軍団の帳簿の出来事（損耗・補充・陥落・伏兵・撃破・再起・再編）を出力に出す（確認用）",
		function(value)
			logEnabled = value == true or value == "true"
			return `軍団の帳簿の記録を{if logEnabled then "出す" else "止めた"}`
		end
	)
	DebugCommand.register(
		"GundanSaikiNow",
		"<軍団 ID>",
		"再起待ちの軍団の待ちを終わらせ、次の間隔で再起させる（予備兵と再起先があれば。確認用）",
		function(id)
			local current = state
			if not current then
				return "帳簿を使うステージに出撃していない"
			end
			local gundan = if type(id) == "string" then Gundan.get(current, id) else nil
			if not gundan or gundan.jotai ~= "Saikimachi" then
				return `{tostring(id)} は再起待ちの軍団でない`
			end
			gundan.gekihaAt = os.clock() - Config.Gundan.SaikiDelay
			return `軍団 {gundan.id} の再起待ちを終えた（予備兵 {gundan.yobihei}）`
		end
	)
	DebugCommand.register(
		"GundanSonmoYobihei",
		"<軍団 ID> <兵数>",
		"軍団の予備兵を兵数だけ損耗（戦闘）として減らす。予備兵 0 の場面を作る（確認用。総兵力も減る）",
		function(id, value)
			local current = state
			if not current then
				return "帳簿を使うステージに出撃していない"
			end
			local amount = DebugCommand.toNumber(value, "兵数")
			local gundan = if type(id) == "string" then Gundan.get(current, id) else nil
			if not gundan then
				return `{tostring(id)} は帳簿の軍団にない`
			end
			local lost = Gundan.sonmoYobihei(current, gundan.id, amount)
			return `軍団 {gundan.id} の予備兵を {lost} 減らした（予備兵 {gundan.yobihei}、残兵力 {Gundan.zanheiryokuOf(
				gundan
			)}、状態 {gundan.jotai}）`
		end
	)
end

function GundanService.start()
	StageService.started:Connect(onStarted)
	StageService.finished:Connect(function()
		uninstall()
		unpublish()
	end)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			clear()
		elseif next ~= "Battle" then
			unpublish()
		end
	end)
	JoninService.defeated:Connect(onDefeated)
	registerDebugCommands()

	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < Config.Butai.MoveInterval then
			return
		end
		elapsed = 0
		-- 1回の失敗で帳簿が止まらないよう、失敗は警告にして次の間隔で続ける
		local ok, err = pcall(step)
		if not ok then
			warn(`GundanService: 軍団の帳簿を進められなかった: {err}`)
		end
	end)
end

return GundanService
