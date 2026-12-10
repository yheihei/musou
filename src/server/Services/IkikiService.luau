--!strict
-- 持ち場を行き来する将（#452 の PM判断。伊賀4 のイチヤの伝令）を戦場につなぐ。欄は配置の部隊の ikiki
-- （ReplicatedStorage.Shared.Haichi）、決まりは Shared.Ikiki、数値は Config.luau の Ikiki 節。人物・ステージ ID では分けない
-- （欄のある部隊だけ動く）。
--
-- - 出撃（StageService.started）で、配置（出撃した人数ぶんの加勢の上忍を足した配置）から行き来する将を引く。ロビーへ戻ったら
--   手放す
-- - 戦闘のフェーズの間、TICK 秒ごとに、将の位置（JoninService の位置。個体が出ていれば体、出ていなければ率いる部隊の位置）が
--   今の行き先の拠点の中心から Config.luau の Ikiki 節の TsukuHankei の内に入ったかを見る。着いたら tsuita（将のキャラクター ID・拠点 ID・戦闘からの秒）を出して次の行き先へ。
--   援軍の門（EngunMonService）が受けて、その拠点の門を 1 回補充する
-- - 将が戦場にいない間（倒れた・まだ着いていない）は数えない。戻ったら、いる拠点を着いたに数えずに次から向かう
-- - 行き先は HoshinService が ikisakiOf で読み、防衛の部隊の担当の拠点の代わりに判断へ渡す（道・迎え撃ち・交戦は防衛のまま）
-- - 閉じた門の扉は将の体を止める（MonService。データの部隊は抜ける）。体が扉で止まって着かなければ、TsumariByo 秒で次の
--   行き先へ向かう（詰まり。補充は流さない）。伊賀4 の 2〜5 段は柵の門が閉じていてプレイヤーが本山の木戸から 180 より遠く、
--   イチヤの個体は出ない（位置は部隊のデータ）ので、木戸を抜けて鉄砲櫓に着く
--
-- 窓口
-- - DumpIkiki で、将ごとの並び・今の行き先・着いた記録と、1 秒ごとの位置の記録を JSON で返す

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Ikiki = require(ReplicatedStorage.Shared.Ikiki)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local KaseiJonin = require(ReplicatedStorage.Shared.KaseiJonin)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ButaiService = require(script.Parent.ButaiService)
local JoninService = require(script.Parent.JoninService)
local KyotenService = require(script.Parent.KyotenService)
local StageService = require(script.Parent.StageService)

local IkikiService = {}

-- 将が行き先に着くかを見る間隔（秒）と、位置の記録の間隔（秒。完了条件の「1 秒ごと」）・残す数（古いものから捨てる）
local TICK = 0.25
local KIROKU_KANKAKU = 1
local KIROKU_KAZU = 900

type Tsuki = { at: number, kyoten: string, kekka: string }
type Ichi = {
	at: number,
	x: number,
	z: number,
	saki: string?,
	naka: string?,
	kotai: boolean,
	bx: number?,
	bz: number?,
}
type Item = {
	shogun: Ikiki.Shogun,
	jotai: Ikiki.Jotai,
	-- 前に見た時に戦場にいたか（戻った時に hajimeru する）
	iru: boolean,
	tsuki: { Tsuki },
	ichi: { Ichi },
}

local items: { Item } = {}
-- 配置の部隊 ID → 行き来する将
local byButai: { [string]: Item } = {}
local battleAt: number? = nil
local kirokuAt: number? = nil

local tsuitaEvent = Instance.new("BindableEvent")
-- 将が行き先に着いた（将のキャラクター ID・拠点 ID・戦闘のフェーズからの秒）
IkikiService.tsuita = tsuitaEvent.Event

local function clear()
	table.clear(items)
	table.clear(byButai)
	battleAt = nil
	kirokuAt = nil
end

local function jibunOf(item: Item): (string) -> boolean
	return function(id: string): boolean
		local kyoten = KyotenService.get(id)
		return kyoten ~= nil and kyoten.gun == item.shogun.gun
	end
end

-- 位置 position がいる並びの拠点（範囲の中。無ければ nil）
local function nakaOf(item: Item, position: Jonin.Point): string?
	for _, id in item.shogun.narabi do
		if KyotenService.contains(id, position) then
			return id
		end
	end
	return nil
end

local function byoOf(now: number): number
	return math.round((now - (battleAt or now)) * 10) / 10
end

-- 配置の部隊 butaiId（再編で作り直した部隊も、HoshinService が配置の部隊 ID で引く）の将の今の行き先。行き来しない部隊・
-- 将が戦場にいない間・行き来しない様子（将の軍の拠点が 2 つより少ない）なら nil（呼ぶ側は配置の担当の拠点のまま）
function IkikiService.ikisakiOf(butaiId: string): string?
	local item = byButai[butaiId]
	if not item or not item.iru then
		return nil
	end
	return Ikiki.ikisakiOf(item.jotai, item.shogun.narabi, jibunOf(item))
end

-- 将 joninId が行き来する将か（援軍の門が、Interval ごとでなく着いた時に足すかを決める）
function IkikiService.isIkiki(joninId: string): boolean
	for _, item in items do
		if item.shogun.jonin == joninId then
			return true
		end
	end
	return false
end

-- 戦闘のフェーズからの秒（援軍の門の記録と時刻をそろえる）
function IkikiService.byo(): number
	return byoOf(os.clock())
end

local function susumeru()
	if #items == 0 or StageService.getPhase() ~= "Battle" then
		return
	end
	local now = os.clock()
	if not battleAt then
		battleAt = now
	end
	local kiroku = kirokuAt == nil or now - (kirokuAt :: number) >= KIROKU_KANKAKU - 1e-3
	if kiroku then
		kirokuAt = now
	end
	for _, item in items do
		local shogun = item.shogun
		local jonin = JoninService.get(shogun.jonin)
		local iru = jonin ~= nil and not Jonin.isDefeated(jonin) and not JoninService.isTochakuMachi(shogun.jonin)
		if not jonin or not iru then
			item.iru = false
			Ikiki.tomeru(item.jotai, now)
			continue
		end
		local position = { x = jonin.position.x, z = jonin.position.z }
		local jibun = jibunOf(item)
		if not item.iru then
			item.iru = true
			Ikiki.hajimeru(item.jotai, shogun.narabi, nakaOf(item, position), now)
		end
		local kekka, saki = Ikiki.susumeru(item.jotai, shogun.narabi, jibun, function(id: string): boolean
			local center = KyotenService.centerOf(id)
			if not center then
				return false
			end
			local dx, dz = position.x - center.x, position.z - center.z
			return dx * dx + dz * dz <= Config.Ikiki.TsukuHankei * Config.Ikiki.TsukuHankei
		end, now)
		if kekka and saki then
			table.insert(item.tsuki, { at = byoOf(now), kyoten = saki, kekka = kekka })
			if kekka == "Tsuita" then
				tsuitaEvent:Fire(shogun.jonin, saki, byoOf(now))
			end
		end
		if kiroku then
			local butai = if jonin.butai then ButaiService.get(jonin.butai) else nil
			table.insert(item.ichi, {
				at = byoOf(now),
				x = math.round(position.x),
				z = math.round(position.z),
				saki = Ikiki.ikisakiOf(item.jotai, shogun.narabi, jibun),
				naka = nakaOf(item, position),
				kotai = JoninService.isKotai(shogun.jonin),
				bx = if butai then math.round(butai.position.x) else nil,
				bz = if butai then math.round(butai.position.z) else nil,
			})
			if #item.ichi > KIROKU_KAZU then
				table.remove(item.ichi, 1)
			end
		end
	end
end

local function onStarted(info: StageService.StartInfo)
	clear()
	local haichi = KaseiJonin.haichiOfStage(info.stageId, info.partySize)
	local now = os.clock()
	for _, shogun in Ikiki.listOf(haichi) do
		local item: Item = {
			shogun = shogun,
			jotai = Ikiki.new(shogun.narabi, shogun.tanto, now),
			iru = false,
			tsuki = {},
			ichi = {},
		}
		table.insert(items, item)
		byButai[shogun.butai] = item
	end
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpIkiki",
		"[<将のキャラクター ID|all>] [<位置の記録の件数>]",
		"持ち場を行き来する将（#452）ごとの、部隊 butai・行き来する拠点の並び narabi・今の行き先 ikisaki・戦場にいるか iru・"
			.. "着いた記録 tsuki（戦闘からの秒 at・拠点 kyoten・結果 kekka Tsuita か Tsumari）と、1 秒ごとの位置の記録 ichi"
			.. "（at・将の位置 x z・その時の行き先 saki・いる並びの拠点 naka・個体が出ているか kotai・率いる部隊の位置 bx bz。"
			.. "残すのは新しい 900 件）を JSON で返す。将を渡すとその将だけ（all で全員）。位置の記録は新しいものから件数だけ"
			.. "（省くと 120 件 = 2 分）",
		function(joninId, kensu)
			local kazu = if kensu ~= nil then DebugCommand.toNumber(kensu, "件数") else 120
			local list = {}
			for _, item in items do
				if type(joninId) == "string" and joninId ~= "all" and item.shogun.jonin ~= joninId then
					continue
				end
				table.insert(list, {
					jonin = item.shogun.jonin,
					butai = item.shogun.butai,
					narabi = item.shogun.narabi,
					ikisaki = IkikiService.ikisakiOf(item.shogun.butai),
					iru = item.iru,
					tsuki = item.tsuki,
					ichi = table.move(item.ichi, math.max(#item.ichi - kazu + 1, 1), #item.ichi, 1, {}),
				})
			end
			return HttpService:JSONEncode({
				stage = StageService.getStage(),
				byo = IkikiService.byo(),
				shogun = list,
			})
		end
	)
end

function IkikiService.start()
	registerDebugCommands()
	StageService.started:Connect(onStarted)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			clear()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(TICK)
			-- 1 回の失敗で、行き来を見る繰り返しを止めない
			local ok, problem = pcall(susumeru)
			if not ok then
				warn(`[Ikiki] 行き来する将を進めるのに失敗した: {problem}`)
			end
		end
	end)
end

return IkikiService
