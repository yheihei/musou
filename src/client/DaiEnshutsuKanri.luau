--!strict
-- 戦闘の HUD の大演出の順番（#182 の PM判断 10/21 20:52）。撃破の節目の墨帯（GekihaHyoji が SumiobiHyoji に出させる）・自分の
-- 秘計の枚の光と墨帯（HUDController。タッチの配置は TouchControlsController。2026-10-22 15:37 の PM判断で墨帯のカットインにした）・
-- 拠点の制圧の知らせの払い（HikeiNoticeController。10/22 朝）を同時に1件にし、危機の間は端に縮める。判断は ReplicatedStorage.Shared.DaiEnshutsu、秒数は Config.luau の
-- DaiEnshutsu 節にある。HUDController が start を呼ぶ。
--
-- - 危機の出来事は、画面にもう出ている事実から読む（新しい Remote と別系統の知らせは作らない）。味方軍の拠点の孤立
--   （ReplicatedStorage.Kyoten の Gun と Koritsu。ミニマップの「孤」と同じ）、味方部隊の苦戦（ReplicatedStorage.Butai の Gun と
--   Kusen。ミニマップの「!」と同じ）、味方の上忍の一時退避・再出撃不可・撤退（Remotes.NotifyGundan。秘計の知らせの並びに出る
--   #181 の知らせと同じ）。どれも初めて読んだ値は基準にするだけで、偽から真に変わったときだけ危機にする
-- - 続く危機は、自分の体力（HUD の体力のゲージを赤くする割合 DaiEnshutsu.KIKEN_TAIRYOKU 以下）と、残り時間の危険の赤
-- - 危機になったら、出している大演出を打ち切る（onUchikiri で渡された関数を呼ぶ。待たせて後から出さない）
-- - 遅れて効く秘計の実発火の帯（HikeiHakkaController）は、味方部隊の苦戦を危機に数えない（#182 の PM判断 2026-10-23 11:45）。
--   出すかは katachiOf の hakka、出し始めは hajimeru の hakka で伝える。出している間に苦戦が始まっても打ち切らず、onKusenMushi で
--   渡された関数を呼ぶ（確認用）。孤立・上忍の退避と撤退・体力の危機では今までどおり打ち切る
-- - 入力を受け取る部品は持たない。毎フレームの見回りはしない

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DaiEnshutsu = require(ReplicatedStorage.Shared.DaiEnshutsu)
local GundanNotice = require(ReplicatedStorage.Shared.GundanNotice)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)

local DaiEnshutsuKanri = {}

local player = Players.LocalPlayer
-- プレイヤーの軍（危機にするのはこの軍の拠点・部隊・上忍だけ）
local PLAYER_GUN = "Mikatagun"
local KYOTEN_FOLDER = "Kyoten"
local BUTAI_FOLDER = "Butai"

local state = DaiEnshutsu.new()
-- 大演出を打ち切るときに呼ぶ関数（大演出の種類ごと。自分の秘計は PC の枚とスマホの枚の2つ）
local uchikiri: { [DaiEnshutsu.Shurui]: { () -> () } } = {}
-- 実発火の帯を出している間に苦戦が始まり、打ち切らなかったときに呼ぶ関数
local kusenMushi: { () -> () } = {}
-- 自分の体力の割合（キャラクターがいなければ nil）
local tairyoku: number? = nil
local started = false

-- 戦闘の残り時間（秒）。戦闘の外は nil
local function remaining(): number?
	local deadline = workspace:GetAttribute(StagePhase.DEADLINE_ATTRIBUTE)
	return if type(deadline) == "number" then deadline - workspace:GetServerTimeNow() else nil
end

-- 今が危機か。hakka は遅れて効く秘計の実発火の帯の判定（味方部隊の苦戦を数えない）
function DaiEnshutsuKanri.isKiki(hakka: boolean?): boolean
	return DaiEnshutsu.isKiki(state, os.clock(), remaining(), tairyoku, hakka)
end

-- 大演出 shurui を今出すときの出し方（危機か、上の大演出を出している間は Hashi）。hakka は遅れて効く秘計の実発火の帯
function DaiEnshutsuKanri.katachiOf(shurui: DaiEnshutsu.Shurui, hakka: boolean?): DaiEnshutsu.Katachi
	return DaiEnshutsu.katachiOf(state, shurui, os.clock(), DaiEnshutsuKanri.isKiki(hakka))
end

-- 大演出 shurui より上の大演出を今出しているか。危機は数えない（自分の奥義は、危機の間も名前だけは出すので分けて見る。#634）
function DaiEnshutsuKanri.ueGaDeteiru(shurui: DaiEnshutsu.Shurui): boolean
	return DaiEnshutsu.katachiOf(state, shurui, os.clock(), false) == "Hashi"
end

local function cut(list: { DaiEnshutsu.Shurui })
	for _, shurui in list do
		for _, callback in uchikiri[shurui] or {} do
			callback()
		end
	end
end

-- 大演出 shurui を duration 秒（消えきるまで）出し始める。出している下の大演出は打ち切る。hakka は遅れて効く秘計の実発火の帯
-- （設置の帯からつないだときも）
function DaiEnshutsuKanri.hajimeru(shurui: DaiEnshutsu.Shurui, duration: number, hakka: boolean?)
	cut(DaiEnshutsu.hajimeru(state, shurui, os.clock(), duration, hakka))
end

-- 大演出 shurui を止めた（戦闘の外に出た・配置を替えたなど）
function DaiEnshutsuKanri.owaru(shurui: DaiEnshutsu.Shurui)
	DaiEnshutsu.owaru(state, shurui)
end

-- 出している大演出 shurui を、上の大演出や危機によらずに打ち切る（出している墨帯を会話の枠の下へ置き直せないとき。SumiobiHyoji）。
-- 出し終えたことにして、渡してある打ち切りの関数を呼ぶ
function DaiEnshutsuKanri.uchikiru(shurui: DaiEnshutsu.Shurui)
	DaiEnshutsu.owaru(state, shurui)
	cut({ shurui })
end

-- 大演出 shurui を打ち切るときに呼ぶ関数を渡す（呼ばれたら薄く消す）。同じ種類に何度か渡すと、打ち切るときに全部を呼ぶ
function DaiEnshutsuKanri.onUchikiri(shurui: DaiEnshutsu.Shurui, callback: () -> ())
	local list = uchikiri[shurui]
	if not list then
		list = {}
		uchikiri[shurui] = list
	end
	table.insert(list, callback)
end

-- 実発火の帯を出している間に味方部隊の苦戦が始まり、打ち切らなかったときに呼ぶ関数を渡す（確認用）
function DaiEnshutsuKanri.onKusenMushi(callback: () -> ())
	table.insert(kusenMushi, callback)
end

-- 危機の出来事 kind が起きた。危機を始め（続いていれば延ばし）、出している大演出を打ち切る（苦戦では実発火の帯を残す）
local function dekigoto(kind: DaiEnshutsu.KikiDekigoto)
	local now = os.clock()
	DaiEnshutsu.kikiDekigoto(state, now, kind)
	cut(DaiEnshutsu.kikiUchikiri(state, now, kind))
	if kind == "Kusen" and DaiEnshutsu.hakkaDashiteOf(state, now) then
		for _, callback in kusenMushi do
			callback()
		end
	end
end

-- Configuration の「味方軍のもので、attribute が真」を見張り、偽から真に変わったときに危機の出来事 kind にする。
-- 初めて読んだ値は基準にするだけ（出撃で拠点と部隊を作ったときと、途中で読み込んだときに危機にしない）
local function watchConfig(config: Instance, attribute: string, kind: DaiEnshutsu.KikiDekigoto)
	local function current(): boolean
		return config:GetAttribute("Gun") == PLAYER_GUN and config:GetAttribute(attribute) == true
	end
	local was = current()
	local function refresh()
		local now = current()
		if now and not was then
			dekigoto(kind)
		end
		was = now
	end
	config:GetAttributeChangedSignal("Gun"):Connect(refresh)
	config:GetAttributeChangedSignal(attribute):Connect(refresh)
end

local function watchFolder(name: string, attribute: string, kind: DaiEnshutsu.KikiDekigoto)
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild(name)
		folder.ChildAdded:Connect(function(child)
			watchConfig(child, attribute, kind)
		end)
		for _, child in folder:GetChildren() do
			watchConfig(child, attribute, kind)
		end
	end)
end

-- 自分の体力を見張る。危機の割合を下回ったら、出している大演出を打ち切る（苦戦の間に下回ったら、出している実発火の帯を打ち切る）
local healthConnections: { RBXScriptConnection } = {}
local function watchHealth(character: Model)
	for _, connection in healthConnections do
		connection:Disconnect()
	end
	table.clear(healthConnections)
	tairyoku = nil
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not humanoid then
		return
	end
	local function refresh()
		local mae = tairyoku
		tairyoku = if humanoid.MaxHealth > 0 then math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1) else nil
		cut(DaiEnshutsu.tairyokuUchikiri(state, os.clock(), remaining(), mae, tairyoku))
	end
	table.insert(healthConnections, humanoid.HealthChanged:Connect(refresh))
	table.insert(healthConnections, humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(refresh))
	refresh()
end

function DaiEnshutsuKanri.start()
	if started then
		return
	end
	started = true
	watchFolder(KYOTEN_FOLDER, "Koritsu", "Koritsu")
	watchFolder(BUTAI_FOLDER, "Kusen", "Kusen")
	player.CharacterAdded:Connect(watchHealth)
	player.CharacterRemoving:Connect(function()
		tairyoku = nil
	end)
	if player.Character then
		task.spawn(watchHealth, player.Character)
	end
	task.spawn(function()
		local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("NotifyGundan") :: RemoteEvent
		remote.OnClientEvent:Connect(function(notice: unknown)
			if not GundanNotice.isNotice(notice) then
				return
			end
			local received = notice :: GundanNotice.Notice
			if DaiEnshutsu.isKikiGundan(received.kind, received.gun, PLAYER_GUN) then
				dekigoto("Gundan")
			end
		end)
	end)
end

return DaiEnshutsuKanri
