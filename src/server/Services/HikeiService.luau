--!strict
-- 秘計の発動の入口。Remotes.Action の秘計の枚の番号を受けてサーバーで確かめ、秘計ごとに登録した処理を呼ぶ。
-- 発動の検証・使用記録・効果の時間管理は ReplicatedStorage.Shared.Hikei、効果時間と周期は Config.luau の Hikei 節にある。
-- 各秘計の中身（伏兵部隊や落石の岩など）は、各秘計の issue が register で処理を登録する。
--
-- - 発動者はプレイヤーと NPC の上忍・首領。プレイヤーは Remotes.Action（ActionService.onHikei）から、
--   上忍と首領は useByJonin（敵軍の秘計の判断。HikeiHandanService）から使う
-- - 確かめる順は、戦闘のフェーズ、発動者が倒れていないか、枚の持ち込み、使用済み、処理の登録
-- - 処理が効果を出せなかった枚（対象が無いなど）は未使用のまま残す。処理のエラーも未使用のまま警告にする
-- - プレイヤーの枚は、確かめが通ったら処理の前に ActionService.beginOffense を呼ぶ（再出撃の保護を効果より先に外す）。
--   処理が効果を出せなければ、外した保護を戻す
-- - 発動したら使用済みにし、発動者の位置で、発動者の軍が得をする士気の出来事を知らせる（ShikiService）
-- - 効果は処理が addEffect で足す。期限切れは Config.luau の Hikei 節の TickInterval ごとに確かめ、
--   処理の finish を効果ごとに1回呼ぶ。打ち消し（dispelKyoka）とステージの終わりでも1回呼ぶ
-- - 秘計の見た目は workspace.Hikei の下の秘計ごとのフォルダ（folderOf）に置く
-- - 出撃（StageService.started）で、ロビーで選んだ秘計を出撃メンバーの持ち込みとして決め、ステージの終わりまで変えない。
--   1枚も選んでいない人には、その人が覚えた秘計（JukurendoService）のうち、誰も選んでいない秘計を配る
--   （Hikei.assignMochikomi）。上限より少なくても出撃できる
-- - プレイヤーの持ち込みは、決めた後に、このステージで使える場所のある秘計だけに絞る（#359 の本人の決定 2026-12-05「場所なしの
--   枚は隠す」。全ステージ共通。Hikei.tsukaeruOf。場所の数は HaichiService.hikeiBashoOf が読み込んだ目印から数える）。
--   落石地点の無いステージの落石と、大火計地域の無いステージの大火計が外れ、残った秘計が 1 枚目から詰まる。クライアントは
--   Attribute の並びをそのまま枚にする（キー表記・タッチのボタン・ゲームパッドの割り当ても枚の番号で決まる）。0 枚なら枚の
--   置き場ごと出ない。ロビーで選んだ秘計は変えず、次の出撃でまた同じ選択から決める。窓口の SetHikeiMochikomi は絞らない
-- - 敵軍の上忍と首領の持ち込みは、出撃で持ち込みを空にした後に、配置の構成（Haichi.mochikomiOf）から決める
-- - 出撃で効果と使用記録を空にする。決着とロビーのフェーズへの戻りで残った効果を全部解除し、
--   ロビーのフェーズへ戻ったら持ち込みも外す
-- - プレイヤーの持ち込みと使用済みは、Player の Attribute の HikeiMochikomi・HikeiUsed（秘計 ID をカンマでつないだ文字列）で
--   クライアントへ複製する
-- - 発動・失敗・期限切れ・打ち消しは activated・failed・expired・dispelled で知らせる
-- - 同じものを Remotes.NotifyHikei（ReplicatedStorage.Shared.HikeiNotice）で画面に出させる。
--   発動・打ち消し・期限切れは出撃メンバー全員に、失敗はプレイヤーの本人だけに送る。
--   同じ発動者の同じ秘計の期限切れと打ち消しは、まとめて切れた分を1回だけ送る
-- - 遅れて効く秘計（伏兵・爆破罠）の仕掛けが実際に決まったら（実発火。伏兵の奇襲・爆破罠の爆発）、各秘計の処理が hakka を呼ぶ
--   （#182 の PM判断 2026-10-22 18:47）。設置した本人（プレイヤー）にだけ Remotes.NotifyHikeiHakka
--   （ReplicatedStorage.Shared.HikeiHakka）を送り、その場を離れていても届ける。上忍と首領の仕掛けは送らない（敵の未発火の罠と
--   潜伏場所を演出で知らせない）。同じ仕掛け（効果）は1回だけで、使用記録・効果・ダメージには触れない。右上の知らせは出さない

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local HikeiHakka = require(ReplicatedStorage.Shared.HikeiHakka)
local HikeiNotice = require(ReplicatedStorage.Shared.HikeiNotice)
local HikeiNoticeBunrui = require(ReplicatedStorage.Shared.HikeiNoticeBunrui)
local HikeiNoticeSousa = require(ReplicatedStorage.Shared.HikeiNoticeSousa)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Wana = require(ReplicatedStorage.Shared.Wana)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ActionService = require(script.Parent.ActionService)
local HaichiService = require(script.Parent.HaichiService)
local JoninService = require(script.Parent.JoninService)
local JukurendoService = require(script.Parent.JukurendoService)
local SelectionService = require(script.Parent.SelectionService)
local ShikiService = require(script.Parent.ShikiService)
local StageService = require(script.Parent.StageService)

-- 処理に渡す発動の中身
export type Context = {
	hikei: string,
	-- 発動者の ID（プレイヤーは UserId の文字列、上忍と首領はキャラクター ID）
	user: string,
	-- 画面に出す発動者の名前
	userName: string,
	gun: Gun.Gun,
	-- 発動者がプレイヤーなら Player、上忍か首領ならキャラクター ID
	player: Player?,
	jonin: string?,
	-- 発動者の位置
	position: Vector3,
	now: number,
	-- 発動した瞬間に効果を直接受けたプレイヤー（#144 の PM判断 2026-11-14 19:54。秘計の知らせの分類の元データ）。処理が
	-- 分かるときだけ書く: hokoku を true にし、実際に効果がかかったプレイヤーの発動者の ID（UserId の文字列）を uketa に入れる
	-- （範囲にいても無敵などでかからなかった人は入れない。受けた効果がその瞬間に終わった人は owari にも入れる）。書かなければ
	-- 知らせには載らない（分からない扱い）
	eikyo: Eikyo?,
	-- 地域で使う時の大火計地域の ID（敵の罠。#275。HikeiService.useAt）。渡すと、registerChiiki した地域の形の処理で効き、
	-- 予兆は Config.luau の Wana 節の YochoByo 秒（地域の枠の点滅）
	chiiki: string?,
	-- 名指しの落石地点か大火計地域の ID（窮地。#665。HikeiService.useAt）。渡すと、一番近い場所を選ぶ代わりにその場所で、ふだんの
	-- 処理のまま使う（落石は道を塞ぐ岩、大火計は敵軍の予兆のまま）。罠だけの場所（wanaDake）も使え、距離は見ない
	meizashi: string?,
}

export type Eikyo = HikeiNoticeBunrui.Hokoku

-- 効果が終わった理由。Expired は期限切れ、Dispelled は打ち消し、StageEnd はステージの終わり、Ended は処理が自分で終えた
export type FinishReason = "Expired" | "Dispelled" | "StageEnd" | "Ended"

export type Handler = {
	-- 秘計を発動する。効果を出せたら true、出せなければ false と失敗の理由（省くと NoTarget）を返す
	activate: (context: Context) -> (boolean, Hikei.UseFailure?),
	-- 効果が終わったときに、効果ごとに1回呼ぶ
	finish: ((effect: Hikei.Effect, reason: FinishReason) -> ())?,
	-- 予兆の秒（Hikei.yochoByoOf。敵軍の大火計など）がある時に、発動の前に呼ぶ（#269）。対象を確かめて予兆を見せられたら true、
	-- できなければ false と失敗の理由。true なら、知らせはすぐ出し、activate は byo 秒後に呼ぶ。省いた秘計は予兆を挟まない
	yokoku: ((context: Context, byo: number) -> (boolean, Hikei.UseFailure?))?,
}

local HikeiService = {}

-- 同じ発動者の同じ秘計の期限切れと打ち消しを、まとめて1回の知らせにする秒数
local NOTICE_MERGE_TIME = 1

local handlers: { [string]: Handler } = {}
-- 窓口で登録した仮の処理の秘計
local kariHandlers: { [string]: boolean } = {}
-- 地域で使う時の処理（#275。落石は道を塞がず石を落とす、爆破罠は地域の中心で爆ぜる）。無い秘計はふだんの処理で効く
local chiikiHandlers: { [string]: Handler } = {}
-- 発動者の ID から引く持ち込み
local mochikomiOf: { [string]: { string } } = {}
local usage: Hikei.Usage = Hikei.newUsage()
local effects: { Hikei.Effect } = Hikei.newEffects()
local noticeRemote: RemoteEvent
-- 知らせの種類・発動者・秘計から引く、最後に送った時刻（os.clock）
local lastNotice: { [string]: number } = {}
-- 出撃の回数（予兆の後の効果を、出撃し直した後に効かせない。#269）
local shutsugekiKai = 0
-- 実発火の知らせ（Remotes.NotifyHikeiHakka）と、実発火を知らせた仕掛けの効果（同じ効果は1回だけ）
local hakkaRemote: RemoteEvent
local hakkaZumi = HikeiHakka.newZumi()
-- 実発火の記録（窓口の DumpHikei の hakka。古い順に HAKKA_KIROKU_MAX 件。出撃ごとに空にする）
local HAKKA_KIROKU_MAX = 20
local hakkaKiroku: { { [string]: any } } = {}
-- 抜けた人の発動者の ID から引く表示名。抜けた後に切れた効果の知らせにも名前を出す（出撃とロビーへの帰還で空にする）
local nuketaName: { [string]: string } = {}
-- 本人の操作の連番（#144 の PM判断 2026-11-14 19:54。HikeiNoticeSousa）。プレイヤーの発動の操作ごとに 1 から振る。sousaOf は
-- 発動者の ID から引く最後の連番、kokaSousaOf は「発動者の ID|秘計 ID」から引く、その効果を出した発動の連番（打ち消し・
-- 期限切れの知らせに付ける。同じ秘計は 1 回の戦いに 1 回なので、次の発動で書き換わる）
local sousaOf: { [string]: number } = {}
local kokaSousaOf: { [string]: number } = {}

local activatedEvent = Instance.new("BindableEvent")
-- 発動したときに、発動者の ID・発動者の名前・発動者の軍・秘計 ID・本人の操作の連番（プレイヤーだけ。上忍と首領は nil）・
-- 効果を直接受けたプレイヤー（Eikyo）で発火する
HikeiService.activated = activatedEvent.Event
local failedEvent = Instance.new("BindableEvent")
-- 発動できなかったときに、発動者の ID・秘計 ID（枚が無ければ nil）・失敗の理由・本人の操作の連番（プレイヤーだけ）で発火する
HikeiService.failed = failedEvent.Event
local expiredEvent = Instance.new("BindableEvent")
-- 効果の期限が切れたときに、発動者の ID・発動者の名前・発動者の軍・秘計 ID・対象の ID で発火する
HikeiService.expired = expiredEvent.Event
local dispelledEvent = Instance.new("BindableEvent")
-- 効果を打ち消したときに、発動者の ID・発動者の名前・発動者の軍・秘計 ID・対象の ID で発火する
HikeiService.dispelled = dispelledEvent.Event

-- 効果の時刻。クライアントと同じ時計を使う
function HikeiService.now(): number
	return workspace:GetServerTimeNow()
end

-- 秘計の見た目（兵糧庫の米俵や落石の岩など）を置く workspace のフォルダ。workspace.Hikei の下に秘計 ID の名前で作る
function HikeiService.folderOf(hikeiId: string): Folder
	local root = workspace:FindFirstChild("Hikei")
	if not root then
		local created = Instance.new("Folder")
		created.Name = "Hikei"
		created.Parent = workspace
		root = created
	end
	local container = root :: Instance
	local folder = container:FindFirstChild(hikeiId)
	if folder and folder:IsA("Folder") then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = hikeiId
	created.Parent = container
	return created
end

-- 地域で使う時の秘計の処理を登録する（#275。HikeiService.useAt に地域を渡した時だけ使う）
function HikeiService.registerChiiki(hikeiId: string, handler: Handler)
	assert(Hikei.get(hikeiId) ~= nil, `HikeiService: 秘計 {hikeiId} は定義に無い`)
	chiikiHandlers[hikeiId] = handler
end

-- 秘計の処理を登録する。同じ秘計は1回だけ（窓口の仮の処理は本物の処理で置き換えられる）
function HikeiService.register(hikeiId: string, handler: Handler)
	assert(Hikei.get(hikeiId) ~= nil, `HikeiService: 秘計 {hikeiId} は定義に無い`)
	assert(handlers[hikeiId] == nil or kariHandlers[hikeiId], `HikeiService: {hikeiId} は登録済み`)
	handlers[hikeiId] = handler
	kariHandlers[hikeiId] = nil
end

local function userIdOf(player: Player): string
	return tostring(player.UserId)
end

local function playerOf(user: string): Player?
	local userId = tonumber(user)
	return if userId then Players:GetPlayerByUserId(userId) else nil
end

-- 発動者の画面に出す名前。プレイヤーは表示名のまま、上忍と首領は戦場の名前（Jonin の displayName。「カルマ」「敵首領」。#119）
local function nameOf(user: string): string
	local player = playerOf(user)
	if player then
		return player.DisplayName
	end
	local nuketa = nuketaName[user]
	if nuketa then
		return nuketa
	end
	local jonin = JoninService.get(user)
	return if jonin then jonin.displayName else user
end

-- プレイヤーの持ち込みと使用済みを Attribute に書く
local function publish(player: Player)
	local user = userIdOf(player)
	local mochikomi = mochikomiOf[user] or {}
	player:SetAttribute(Hikei.MOCHIKOMI_ATTRIBUTE, Hikei.encodeList(mochikomi))
	player:SetAttribute(Hikei.USED_ATTRIBUTE, Hikei.encodeList(Hikei.usedOf(usage, user, mochikomi)))
end

local function setMochikomiOf(user: string, ids: { string }): RemoteSchema.RejectReason?
	local reject = Hikei.checkMochikomi(ids, {})
	if reject then
		return reject
	end
	mochikomiOf[user] = table.clone(ids)
	return nil
end

-- プレイヤーの持ち込みを決める。受け付けたら nil、上限を超えるか重なりがあれば理由を返す
function HikeiService.setMochikomi(player: Player, ids: { string }): RemoteSchema.RejectReason?
	local reject = setMochikomiOf(userIdOf(player), ids)
	if not reject then
		publish(player)
	end
	return reject
end

-- 上忍か首領の持ち込みを決める。受け付けたら nil、上限を超えるか重なりがあれば理由を返す
function HikeiService.setJoninMochikomi(joninId: string, ids: { string }): RemoteSchema.RejectReason?
	return setMochikomiOf(joninId, ids)
end

-- プレイヤーの持ち込み（枚の順）
function HikeiService.getMochikomi(player: Player): { string }
	return table.clone(mochikomiOf[userIdOf(player)] or {})
end

-- 上忍か首領の持ち込みと、そのうちこの戦いで使用済みの秘計（どちらも枚の順）
function HikeiService.getJoninMochikomi(joninId: string): ({ string }, { string })
	local mochikomi = mochikomiOf[joninId] or {}
	return table.clone(mochikomi), Hikei.usedOf(usage, joninId, mochikomi)
end

-- 使用記録を空にし、プレイヤーの使用済みの Attribute を書き直す
function HikeiService.resetUsage()
	usage = Hikei.newUsage()
	for _, player in Players:GetPlayers() do
		publish(player)
	end
end

-- 効果を足して返す。処理の activate の中で呼ぶ。足せなければ nil（Hikei.addEffect）
function HikeiService.addEffect(request: Hikei.EffectRequest): Hikei.Effect?
	return Hikei.addEffect(effects, request)
end

-- 期限内の効果の一覧（表は写し）
function HikeiService.getEffects(): { Hikei.Effect }
	return table.clone(effects)
end

local function callFinish(effect: Hikei.Effect, reason: FinishReason)
	local handler = handlers[effect.hikei]
	local finish = handler and handler.finish
	if not finish then
		return
	end
	local ok, err = pcall(finish, effect, reason)
	if not ok then
		warn(`HikeiService: {effect.hikei} の効果を終えられなかった: {err}`)
	end
end

-- 効果を一覧から外し、処理の finish を1回呼ぶ（処理が自分で効果を終えるとき）。一覧に無ければ false
function HikeiService.finishEffect(effect: Hikei.Effect, reason: FinishReason?): boolean
	local index = table.find(effects, effect)
	if not index then
		return false
	end
	table.remove(effects, index)
	callFinish(effect, reason or "Ended")
	return true
end

-- gun の相手の軍がかけた強化の秘計の効果を打ち消し、外した効果を返す（大喝）。targets を渡すと、その対象の効果だけ
function HikeiService.dispelKyoka(gun: Gun.Gun, targets: { string }?): { Hikei.Effect }
	local taken = Hikei.dispelKyoka(effects, gun, HikeiService.now(), targets)
	for _, effect in taken do
		callFinish(effect, "Dispelled")
		dispelledEvent:Fire(effect.user, nameOf(effect.user), effect.gun, effect.hikei, effect.target)
	end
	return taken
end

-- 敵軍の実発火を全員に知らせる（connectNotices で決める。#269）
local notifyHakka: ((effect: Hikei.Effect) -> ())? = nil

-- 遅れて効く秘計の仕掛け effect が実際に決まった（実発火。伏兵の奇襲・爆破罠の爆発）ことを知らせる（#182 の PM判断 2026-10-22 18:47）。
-- kind は実発火の種類（HikeiHakka.kindOf と合うもの）、kyoten は爆破罠を仕掛けた拠点の ID。設置した人がプレイヤーなら、その本人にだけ
-- Remotes.NotifyHikeiHakka を送る（どこにいても届ける）。上忍と首領の仕掛けは送らずに記録だけ残す。同じ仕掛けは1回だけで、
-- 2回目からと種類が合わないときは何もせずに false。使用記録・効果・ダメージには触れない（各秘計の処理が効果を終える）
function HikeiService.hakka(effect: Hikei.Effect, kind: HikeiHakka.Kind, kyoten: string?): boolean
	if HikeiHakka.kindOf(effect.hikei) ~= kind then
		warn(`HikeiService: {effect.hikei} に実発火 {kind} は無い`)
		return false
	end
	if not HikeiHakka.ichidoDake(hakkaZumi, effect) then
		return false
	end
	local player = playerOf(effect.user)
	if player then
		local hakka: HikeiHakka.Hakka = { hikei = effect.hikei, kind = kind, kyoten = kyoten }
		hakkaRemote:FireClient(player, hakka)
	end
	-- 敵軍の秘計が効いた瞬間（伏兵の奇襲など）は、出撃メンバー全員に発動の知らせを出す（#269。置いた時は場所を見せない）
	if effect.gun == "Tekigun" and notifyHakka then
		notifyHakka(effect)
	end
	table.insert(hakkaKiroku, {
		hikei = effect.hikei,
		kind = kind,
		user = effect.user,
		name = nameOf(effect.user),
		target = effect.target,
		kyoten = kyoten,
		-- 仕掛けてから実発火までの秒と、本人へ送ったか
		byo = math.round((HikeiService.now() - effect.startedAt) * 10) / 10,
		okutta = player ~= nil,
	})
	while #hakkaKiroku > HAKKA_KIROKU_MAX do
		table.remove(hakkaKiroku, 1)
	end
	return true
end

-- 残った効果をすべて解除する（ステージの終わり）
local function finishAll()
	local remaining = table.clone(effects)
	table.clear(effects)
	for _, effect in remaining do
		callFinish(effect, "StageEnd")
	end
end

-- 期限の切れた効果を外し、処理の finish を1回ずつ呼ぶ
local function expire()
	for _, effect in Hikei.takeExpired(effects, HikeiService.now()) do
		callFinish(effect, "Expired")
		expiredEvent:Fire(effect.user, nameOf(effect.user), effect.gun, effect.hikei, effect.target)
	end
end

type User = {
	id: string,
	name: string,
	gun: Gun.Gun,
	player: Player?,
	jonin: string?,
	-- 倒れていなければ位置。倒れていれば nil
	position: Vector3?,
}

local function playerUser(player: Player): User
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local alive = humanoid ~= nil and humanoid.Health > 0 and root ~= nil
	return {
		id = userIdOf(player),
		name = player.DisplayName,
		gun = "Mikatagun",
		player = player,
		jonin = nil,
		position = if alive and root then root.Position else nil,
	}
end

local function joninUser(jonin: Jonin.Jonin): User
	local position: Vector3? = nil
	if not Jonin.isDefeated(jonin) then
		local y = Ground.heightAt(jonin.position.x, jonin.position.z) or 0
		position = Vector3.new(jonin.position.x, y, jonin.position.z)
	end
	return {
		id = jonin.id,
		name = jonin.displayName,
		gun = jonin.gun,
		player = nil,
		jonin = jonin.id,
		position = position,
	}
end

-- 秘計 id の処理 handler を context で発動する（use と、罠の useAt の共通。#269・#270）。予兆を挟む秘計（敵軍の大火計。
-- Hikei.yochoByoOf）は、今は対象を確かめて予兆を見せるだけにして、効果は秒の後に出す（出撃し直していたら出さない）。
-- 発動できれば true、できなければ false と失敗の理由
local function kakeru(id: string, handler: Handler, context: Context): (boolean, Hikei.UseFailure?)
	local chiiki = context.chiiki
	local yochoByo = if chiiki then Config.Wana.YochoByo else Hikei.yochoByoOf(id, context.gun)
	-- 地域で使う時の予兆は、どの秘計も地域の枠の点滅（大火計の予兆と同じ Attribute。#275）
	local yokoku = if chiiki
		then function(_context: Context, byo: number): (boolean, Hikei.UseFailure?)
			HikeiService.folderOf("Daikakei"):SetAttribute(`Yocho_{chiiki}`, workspace:GetServerTimeNow() + byo)
			return true, nil
		end
		else handler.yokoku
	if yochoByo > 0 and yokoku then
		local okYokoku, yokokuOk, yokokuFailure = pcall(yokoku :: any, context, yochoByo)
		if not okYokoku then
			warn(`HikeiService: {id} の予兆を出せなかった: {yokokuOk}`)
		end
		if not okYokoku or not yokokuOk then
			return false, if okYokoku and yokokuFailure then yokokuFailure else "NoTarget"
		end
		local activate = handler.activate
		local kai = shutsugekiKai
		task.delay(yochoByo, function()
			-- 予兆の間にステージが終わっていれば（出撃し直していれば）効かせない
			if StageService.getPhase() ~= "Battle" or shutsugekiKai ~= kai then
				return
			end
			local okLater, laterErr = pcall(activate, context)
			if not okLater then
				warn(`HikeiService: {id} を予兆の後に発動できなかった: {laterErr}`)
			end
		end)
		return true, nil
	end
	local ok, activated, activateFailure = pcall(handler.activate, context)
	if not ok then
		warn(`HikeiService: {id} を発動できなかった: {activated}`)
	end
	if not ok or not activated then
		return false, if ok and activateFailure then activateFailure else "NoTarget"
	end
	return true, nil
end

-- slot 番目の枚を発動する。発動したら true と秘計 ID、できなければ false と秘計 ID（枚が無ければ nil）と失敗の理由を返す
local function use(user: User, slot: number): (boolean, string?, Hikei.UseFailure?)
	local mochikomi = mochikomiOf[user.id] or {}
	local sousa: number? = nil
	if user.player then
		sousa = HikeiNoticeSousa.bangoOf(sousaOf[user.id])
		sousaOf[user.id] = sousa
	end
	local check = { battle = StageService.getPhase() == "Battle", alive = user.position ~= nil }
	local hikeiId, failure = Hikei.checkActivation(check, usage, user.id, mochikomi, slot)
	local handler = if hikeiId then handlers[hikeiId] else nil
	if hikeiId and not handler then
		failure = "NotReady"
	end
	if not hikeiId or not handler then
		local reason: Hikei.UseFailure = failure or "NoSlot"
		failedEvent:Fire(user.id, mochikomi[slot], reason, sousa)
		return false, mochikomi[slot], reason
	end
	local id = hikeiId :: string
	local position = user.position :: Vector3
	local context: Context = {
		hikei = id,
		user = user.id,
		userName = user.name,
		gun = user.gun,
		player = user.player,
		jonin = user.jonin,
		position = position,
		now = HikeiService.now(),
		eikyo = { hokoku = false, uketa = {} },
	}
	-- プレイヤーが使うときは、効果より先に再出撃の保護を外す（守られたまま攻撃させない）。
	-- 対象が無いなどで発動できなければ、保護を戻す（出せなかった秘計では保護を失わない。#117 の PM判断 10/18）
	local restore = if user.player then ActionService.beginOffense(user.player, "Hikei") else nil
	local hatsudo, hatsudoFailure = kakeru(id, handler, context)
	if not hatsudo then
		if restore then
			restore()
		end
		local reason: Hikei.UseFailure = hatsudoFailure or "NoTarget"
		failedEvent:Fire(user.id, id, reason, sousa)
		return false, id, reason
	end
	Hikei.markUsed(usage, user.id, id)
	if user.player then
		publish(user.player)
	end
	ShikiService.notify("Hikei", { x = position.X, z = position.Z }, user.gun)
	if sousa then
		kokaSousaOf[`{user.id}|{id}`] = sousa
	end
	activatedEvent:Fire(user.id, user.name, user.gun, id, sousa, context.eikyo)
	return true, id, nil
end

-- プレイヤーが slot 番目の枚を発動する。発動したら true と秘計 ID、できなければ false と秘計 ID と失敗の理由を返す
function HikeiService.useByPlayer(player: Player, slot: number): (boolean, string?, Hikei.UseFailure?)
	return use(playerUser(player), slot)
end

-- 上忍か首領が slot 番目の枚を発動する。出撃したステージにいなければ false。ichi（地面の上の x・z）を渡すと、上忍の今の
-- 場所でなくそこで使う（段の効果の伏兵。#320。倒れている上忍は今までどおり使えない）
function HikeiService.useByJonin(
	joninId: string,
	slot: number,
	ichi: { x: number, z: number }?
): (boolean, string?, Hikei.UseFailure?)
	local jonin = JoninService.get(joninId)
	if not jonin then
		return false, nil, "NoSlot"
	end
	local user = joninUser(jonin)
	if ichi and user.position then
		user.position = Vector3.new(ichi.x, Ground.heightAt(ichi.x, ichi.z) or user.position.Y, ichi.z)
	end
	return use(user, slot)
end

-- 持ち込み・使用記録を通さずに、軍 gun の秘計 hikeiId を位置 position で発動する（敵の罠。#270。WanaService）。userId は
-- 効果と知らせの発動者の ID（罠ごとに別）、name は知らせの名前（罠の名前の符号。#420）。予兆（敵軍の大火計）・発動の知らせは秘計の入口と同じ。
-- 使用記録・士気の「秘計を使った」は付けない（罠の士気は WanaService が決める）。発動できれば true、できなければ false と理由。
-- chiiki は地域の形の処理（道を塞がない石など）で効かせる地域、meizashi は、ふだんの処理のまま使う落石地点か大火計地域の名指し
-- （#665。Context の meizashi）
function HikeiService.useAt(
	userId: string,
	name: string,
	gun: Gun.Gun,
	hikeiId: string,
	position: Vector3,
	chiiki: string?,
	meizashi: string?
): (boolean, Hikei.UseFailure?)
	local handler = if chiiki then chiikiHandlers[hikeiId] or handlers[hikeiId] else handlers[hikeiId]
	if StageService.getPhase() ~= "Battle" or not handler then
		return false, "NotReady"
	end
	local context: Context = {
		hikei = hikeiId,
		user = userId,
		userName = name,
		gun = gun,
		player = nil,
		jonin = nil,
		position = position,
		now = HikeiService.now(),
		eikyo = { hokoku = false, uketa = {} },
		chiiki = chiiki,
		meizashi = meizashi,
	}
	-- 地域の予兆のある発動は、地域の近くにいる受け手の知らせに当たりまでの秒（予兆 + 秘計ごとの当たりの遅れ。Wana.atariByoOf。
	-- #292）を載せる（#287。受け手の帯はその秒まで押し出されない）
	if chiiki then
		local yocho: { [string]: number } = {}
		for _, member in StageService.getMembers() do
			local character = member.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if
				root
				and root:IsA("BasePart")
				and Vector3.new(root.Position.X - position.X, 0, root.Position.Z - position.Z).Magnitude
					<= Config.Wana.ShiraseChikaku
			then
				yocho[userIdOf(member)] = Wana.atariByoOf(hikeiId)
			end
		end
		local eikyo = context.eikyo :: Eikyo
		eikyo.yocho = yocho
	end
	local ok, failure = kakeru(hikeiId, handler, context)
	if ok then
		activatedEvent:Fire(userId, name, gun, hikeiId, nil, context.eikyo)
	end
	return ok, failure
end

-- ステージ stageId に使える場所のある秘計（表の順）。場所はプレースの目印から数えるので、一度読んだら覚える
local haifuKioku: { [string]: { string } } = {}
local function haifuOf(stageId: string): { string }
	local found = haifuKioku[stageId]
	if not found then
		found = Hikei.tsukaeruOf(Hikei.selectable(), HaichiService.hikeiBashoOf(stageId))
		haifuKioku[stageId] = found
	end
	return found
end

-- 出撃したら、前のステージの効果を解除し、ロビーで選んだ秘計を持ち込みとして決めて、使用記録を空にする。
-- 1枚も選んでいない人には、その人が覚えた秘計のうち、このステージで使えて、誰も選んでいない秘計を配る（出撃前の画面に見せた枚と同じ）。
-- 敵軍の上忍と首領の持ち込みは配置の構成から決める
local function onStarted(info: StageService.StartInfo)
	shutsugekiKai += 1
	finishAll()
	table.clear(mochikomiOf)
	table.clear(nuketaName)
	local selections = {}
	local learned = {}
	local yoi = haifuOf(info.stageId)
	for index, member in info.members do
		selections[index] = SelectionService.getHikei(member)
		local mine: { string } = {}
		for _, id in JukurendoService.getLearned(member) do
			if table.find(yoi, id) then
				table.insert(mine, id)
			end
		end
		learned[index] = mine
	end
	-- このステージに使える場所の無い秘計は渡さない（#359。落石地点の無いステージの落石、大火計地域の無いステージの大火計）。
	-- 残った秘計を詰めた一覧が持ち込みになり、枚の番号（Remotes.Action の番号と Attribute の並び）も詰まる。ロビーで選んだ
	-- 秘計（SelectionService）は変えない。上忍と首領の持ち込みは絞らない
	local basho = HaichiService.hikeiBashoOf(info.stageId)
	for index, mochikomi in Hikei.assignMochikomi(selections, learned) do
		local member = info.members[index]
		local reject = setMochikomiOf(userIdOf(member), Hikei.tsukaeruOf(mochikomi, basho))
		if reject then
			warn(`HikeiService: {member.Name} の持ち込みを決められなかった（{reject}）`)
		end
	end
	-- 持ち込みを空にした後で決める（StageService.started を受けるほかのサービスとの順に頼らない）
	for joninId, mochikomi in Haichi.mochikomiOf(info.stageId) do
		local reject = HikeiService.setJoninMochikomi(joninId, mochikomi)
		if reject then
			warn(`HikeiService: {joninId} の持ち込みを決められなかった（{reject}）`)
		end
	end
	HikeiService.resetUsage()
	table.clear(hakkaKiroku)
end

-- ロビーのフェーズへ戻ったら、効果を解除し、持ち込みと使用記録を外す
local function onLobby()
	finishAll()
	table.clear(mochikomiOf)
	table.clear(lastNotice)
	table.clear(hakkaKiroku)
	table.clear(nuketaName)
	HikeiService.resetUsage()
end

local function onPlayerRemoving(player: Player)
	local user = userIdOf(player)
	mochikomiOf[user] = nil
	sousaOf[user] = nil
	nuketaName[user] = player.DisplayName
end

-- 出撃メンバー全員に知らせを送る。merge なら、同じ種類・発動者・秘計の知らせを NOTICE_MERGE_TIME 秒に1回にする。受け取る人ごとに、
-- だれの発動か（dare）・本人の操作の連番（sousa。本人の知らせだけ）・効果を直接受けたか（eikyo。発動で、処理が知らせた
-- ときだけ）を載せる（HikeiNoticeBunrui・HikeiNoticeSousa）
local function notifyMembers(notice: HikeiNotice.Notice, user: string, merge: boolean, sousa: number?, eikyo: Eikyo?)
	-- 上忍と首領の名前は名前の符号で送り、受けた画面が今の言語の名前にする（#392）。プレイヤーの名前は表示名のまま
	local jonin = if playerOf(user) or nuketaName[user] then nil else JoninService.get(user)
	if jonin then
		notice = table.clone(notice)
		notice.userName = jonin.displayFugo
	end
	if merge then
		local key = `{notice.kind}|{user}|{notice.hikei}`
		local now = os.clock()
		local last = lastNotice[key]
		if last and now - last < NOTICE_MERGE_TIME then
			return
		end
		lastNotice[key] = now
	end
	for _, member in StageService.getMembers() do
		-- 受け取る本人についての値だけを足す（対象の一覧・位置は送らない。HikeiNoticeBunrui.okuruOf）
		noticeRemote:FireClient(
			member,
			HikeiNoticeBunrui.okuruOf(notice, user, userIdOf(member), "Mikatagun", sousa, eikyo)
		)
	end
end

local function connectNotices()
	notifyHakka = function(effect: Hikei.Effect)
		notifyMembers(
			{ kind = "Hatsudo", hikei = effect.hikei, userName = nameOf(effect.user), gun = effect.gun, reason = nil },
			effect.user,
			false,
			nil,
			nil
		)
	end
	HikeiService.activated:Connect(
		function(user: string, userName: string, gun: Gun.Gun, hikeiId: string, sousa: number?, eikyo: Eikyo?)
			notifyMembers(
				{ kind = "Hatsudo", hikei = hikeiId, userName = userName, gun = gun, reason = nil },
				user,
				false,
				sousa,
				eikyo
			)
		end
	)
	HikeiService.expired:Connect(function(user: string, userName: string, gun: Gun.Gun, hikeiId: string)
		notifyMembers(
			{ kind = "Kigengire", hikei = hikeiId, userName = userName, gun = gun, reason = nil },
			user,
			true,
			kokaSousaOf[`{user}|{hikeiId}`],
			nil
		)
	end)
	HikeiService.dispelled:Connect(function(user: string, userName: string, gun: Gun.Gun, hikeiId: string)
		notifyMembers(
			{ kind = "Uchikeshi", hikei = hikeiId, userName = userName, gun = gun, reason = nil },
			user,
			true,
			kokaSousaOf[`{user}|{hikeiId}`],
			nil
		)
	end)
	HikeiService.failed:Connect(function(user: string, hikeiId: string?, reason: Hikei.UseFailure, sousa: number?)
		local player = playerOf(user)
		if not player then
			return
		end
		noticeRemote:FireClient(
			player,
			{
				kind = "Shippai",
				hikei = hikeiId,
				userName = player.DisplayName,
				gun = "Mikatagun",
				reason = reason,
				dare = "Honnin",
				sousa = sousa,
			} :: HikeiNotice.Notice
		)
	end)
end

local function findUser(name: unknown): (Player?, string?)
	if type(name) ~= "string" then
		return nil, nil
	end
	local player = Players:FindFirstChild(name)
	if player and player:IsA("Player") then
		return player, nil
	end
	if JoninService.get(name) then
		return nil, name
	end
	return nil, nil
end

-- 窓口の引数の秘計 ID を並べる。カンマでつないだ1つの文字列でも、別々の引数でもよい
local function idsFromArgs(...: any): { string }
	local ids = {}
	for _, value in { ... } do
		if type(value) == "string" then
			for id in string.gmatch(value, "[^,%s]+") do
				table.insert(ids, id)
			end
		end
	end
	return ids
end

local function round(value: number): number
	return math.round(value * 10) / 10
end

local function registerDebugCommands()
	DebugCommand.register(
		"SetHikeiMochikomi",
		"<プレイヤー名かキャラクター ID> [秘計 ID...]",
		"プレイヤーか上忍・首領の持ち込みを決める（カンマでつないでもよい。何も渡さなければ空にする）",
		function(name, ...)
			local player, joninId = findUser(name)
			if not player and not joninId then
				error(
					`{tostring(name)} はプレイヤーにも出撃したステージの上忍と首領にもいない`,
					0
				)
			end
			local ids = idsFromArgs(...)
			local reject = if player
				then HikeiService.setMochikomi(player, ids)
				else HikeiService.setJoninMochikomi(joninId :: string, ids)
			local who = if player then player.Name else joninId
			if reject then
				return `{who} の持ち込みを拒否した（{reject}）`
			end
			return `{who} の持ち込みを {if #ids > 0 then table.concat(ids, "、") else "なし"} にした`
		end
	)
	DebugCommand.register("ResetHikeiUsage", "", "秘計の使用記録を空にする（確認用）", function()
		HikeiService.resetUsage()
		return "秘計の使用記録を空にした"
	end)
	DebugCommand.register(
		"UseHikei",
		"<プレイヤー名かキャラクター ID> <枚の番号>",
		"プレイヤーか上忍・首領に、持ち込んだ秘計の枚を発動させる",
		function(name, value)
			local player, joninId = findUser(name)
			if not player and not joninId then
				error(
					`{tostring(name)} はプレイヤーにも出撃したステージの上忍と首領にもいない`,
					0
				)
			end
			local slot = DebugCommand.toNumber(value, "枚の番号")
			local ok, hikeiId, failure
			if player then
				ok, hikeiId, failure = HikeiService.useByPlayer(player, slot)
			else
				ok, hikeiId, failure = HikeiService.useByJonin(joninId :: string, slot)
			end
			local who = if player then player.Name else joninId
			if not ok then
				return `{who} の {slot} 枚目（{tostring(hikeiId)}）は発動しなかった（{failure}）`
			end
			return `{who} が {hikeiId} を発動した`
		end
	)
	DebugCommand.register(
		"RegisterKariHikei",
		"<秘計 ID> [効果の秒数]",
		"秘計に仮の処理を登録する。発動者自身に効果を足し、期限で解除したらコンソールに出す（確認用。本物の処理があれば登録しない）",
		function(hikeiId, value)
			if type(hikeiId) ~= "string" or not Hikei.get(hikeiId) then
				error(
					`秘計 ID は {table.concat(Hikei.selectable(), "、")} のどれか（{tostring(hikeiId)}）`,
					0
				)
			end
			if handlers[hikeiId] and not kariHandlers[hikeiId] then
				return `{hikeiId} には本物の処理があるので、仮の処理は登録しなかった`
			end
			local duration = if value ~= nil then DebugCommand.toNumber(value, "効果の秒数") else nil
			handlers[hikeiId] = {
				activate = function(context: Context): (boolean, Hikei.UseFailure?)
					local effect = HikeiService.addEffect({
						hikei = context.hikei,
						user = context.user,
						gun = context.gun,
						target = context.user,
						targetGun = nil,
						now = context.now,
						duration = duration,
					})
					print(`[Hikei] {context.userName} が仮の処理の {context.hikei} を発動した`)
					return effect ~= nil, nil
				end,
				finish = function(effect: Hikei.Effect, reason: FinishReason)
					print(
						`[Hikei] 仮の処理の {effect.hikei}（{nameOf(effect.user)}）の効果を解除した（{reason}）`
					)
				end,
			}
			kariHandlers[hikeiId] = true
			local seconds = duration or Hikei.durationOf(hikeiId)
			local length = if seconds == math.huge then "期限なし" else `{seconds} 秒`
			return `{hikeiId} に仮の処理を登録した（効果 {length}）`
		end
	)
	DebugCommand.register(
		"SetHikeiRemaining",
		"<秘計 ID> <残り秒数>",
		"その秘計の期限のある効果の残り時間を書き換える。0 にすると次の確かめで期限切れになる（確認用）",
		function(hikeiId, value)
			if type(hikeiId) ~= "string" or not Hikei.get(hikeiId) then
				error(
					`秘計 ID は {table.concat(Hikei.selectable(), "、")} のどれか（{tostring(hikeiId)}）`,
					0
				)
			end
			local seconds = math.max(DebugCommand.toNumber(value, "残り秒数"), 0)
			local now = HikeiService.now()
			local count = 0
			for _, effect in effects do
				if effect.hikei == hikeiId and effect.expiresAt ~= math.huge then
					effect.expiresAt = now + seconds
					count += 1
				end
			end
			return `{hikeiId} の効果 {count} 個の残り時間を {seconds} 秒にした`
		end
	)
	DebugCommand.register(
		"DispelKyoka",
		"<打ち消す側の軍>",
		"相手の軍がかけた強化の秘計の効果を打ち消す（大喝の打ち消しだけ。確認用）",
		function(gun)
			if not Gun.isGun(gun) then
				error("打ち消す側の軍は Mikatagun か Tekigun で指定する", 0)
			end
			local taken = HikeiService.dispelKyoka(gun :: Gun.Gun)
			return `強化の秘計の効果を {#taken} 個打ち消した`
		end
	)
	DebugCommand.register(
		"DumpHikei",
		"",
		"秘計の持ち込み・使用済み・効果・登録済みの処理と、この出撃の実発火の記録（hakka。伏兵の奇襲・爆破罠の爆発。秘計 hikei・種類 kind・"
			.. "仕掛けた人 user と name・対象 target・拠点 kyoten・仕掛けてからの秒 byo・本人へ送ったか okutta。新しい 20 件）を JSON で返す",
		function()
			local now = HikeiService.now()
			local users = {}
			for user, mochikomi in mochikomiOf do
				table.insert(users, {
					user = user,
					name = nameOf(user),
					mochikomi = mochikomi,
					used = Hikei.usedOf(usage, user, mochikomi),
				})
			end
			local list = {}
			for _, effect in effects do
				table.insert(list, {
					hikei = effect.hikei,
					user = effect.user,
					gun = effect.gun,
					target = effect.target,
					remaining = if effect.expiresAt == math.huge then "期限なし" else round(effect.expiresAt - now),
				})
			end
			local registered = {}
			for id in handlers do
				table.insert(registered, if kariHandlers[id] then `{id}（仮）` else id)
			end
			table.sort(registered)
			return HttpService:JSONEncode({
				mochikomi = users,
				effects = list,
				handlers = registered,
				hakka = hakkaKiroku,
			})
		end
	)
end

function HikeiService.start()
	noticeRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("NotifyHikei") :: RemoteEvent
	hakkaRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("NotifyHikeiHakka") :: RemoteEvent
	connectNotices()
	ActionService.onHikei(function(player: Player, slot: number)
		HikeiService.useByPlayer(player, slot)
	end)
	StageService.started:Connect(onStarted)
	SelectionService.setHaifu(haifuOf)
	-- 決着の瞬間に秘計の効果を終える（決着の演出の間に当たらない。#126）。finished でも呼ぶが、終えた効果は残っていない
	StageService.ketchaku:Connect(finishAll)
	StageService.finished:Connect(finishAll)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			onLobby()
		end
	end)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	registerDebugCommands()

	task.spawn(function()
		while true do
			task.wait(Config.Hikei.TickInterval)
			-- 1回の失敗で期限の確認が止まらないよう、失敗は警告にして次の間隔で続ける
			local ok, err = pcall(expire)
			if not ok then
				warn(`HikeiService: 秘計の効果の期限を確かめられなかった: {err}`)
			end
		end
	end)
end

return HikeiService
