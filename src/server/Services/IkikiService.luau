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
-- - 閉じた門の扉は将の体を止める（MonService。データの部隊は抜ける）。個体が戻る位置（率いる部隊の位置）か、狙う相手へ寄る
--   位置（追う範囲の縁）へ歩こうとしながら止まり、閉じた自軍の門（口の両側が将の軍の拠点で、閉じている間に止める軍に入って
--   いない門）の前で、戻る位置と歩く先が門の向こうなら、門を跳び越えて向こうの口の前へ降りる（#467 の PM判断。伊賀4 の 2〜5 段に、
--   プレイヤーが近くてイチヤの個体が出ていると、本山の木戸の前で止まった）。決まりは Shared.IkikiTobi、数値は Config.luau の
--   IkikiTobi 節。JoninKotaiService が歩くたびに知らせ（JoninKotaiService.aruki）、跳ぶ間は HumanoidRootPart を固定して軌道どおりに
--   動かす（型も歩きも出させない。のけぞりは跳び続け、吹き飛び・打ち上げ・倒れる反応は反応に任せる）。門・扉の当たり・段の進みは
--   変えないので、プレイヤーと味方は閉じた門を通れないまま。跳べずに着かなければ、今までどおり TsumariByo 秒で次の行き先へ
--   向かう（詰まり。補充は流さない）
--
-- 窓口
-- - DumpIkiki で、将ごとの並び・今の行き先・着いた記録・跳び越えた記録と、1 秒ごとの位置の記録を JSON で返す

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Ikiki = require(ReplicatedStorage.Shared.Ikiki)
local IkikiTobi = require(ReplicatedStorage.Shared.IkikiTobi)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local KaseiJonin = require(ReplicatedStorage.Shared.KaseiJonin)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Vfx = require(script.Parent.Parent.Combat.Vfx)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ButaiService = require(script.Parent.ButaiService)
local JoninKotaiService = require(script.Parent.JoninKotaiService)
local JoninService = require(script.Parent.JoninService)
local KyotenService = require(script.Parent.KyotenService)
local MonService = require(script.Parent.MonService)
local StageService = require(script.Parent.StageService)

local IkikiService = {}

-- 将が行き先に着くかを見る間隔（秒）と、位置の記録の間隔（秒。完了条件の「1 秒ごと」）・残す数（古いものから捨てる）
local TICK = 0.25
local KIROKU_KANKAKU = 1
local KIROKU_KAZU = 900
-- 跳び越えた記録を残す数（#467。古いものから捨てる）
local TOBI_KAZU = 50

type Tsuki = { at: number, kyoten: string, kekka: string }
-- 跳び越えた記録（kekka は Chakuchi が着地した、Chudan が途中でやめた。from・to はワールドの x z）
type Tobi = {
	at: number,
	mon: string,
	fromX: number,
	fromZ: number,
	toX: number,
	toZ: number,
	kekka: string?,
}
-- 跳んでいる間の様子
type Tobu = {
	model: Model,
	root: BasePart,
	kido: IkikiTobi.Kido,
	startedAt: number,
	-- 体の向き（跳ぶ間は変えない）
	muki: CFrame,
	kiroku: Tobi,
	connection: RBXScriptConnection?,
}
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
	-- 個体の止まり（#467）と、跳んでいる間の様子・跳び越えた記録
	tomari: IkikiTobi.Tomari?,
	tobu: Tobu?,
	tobi: { Tobi },
}

local items: { Item } = {}
-- 配置の部隊 ID → 行き来する将
local byButai: { [string]: Item } = {}
local battleAt: number? = nil
local kirokuAt: number? = nil

local tsuitaEvent = Instance.new("BindableEvent")
-- 将が行き先に着いた（将のキャラクター ID・拠点 ID・戦闘のフェーズからの秒）
IkikiService.tsuita = tsuitaEvent.Event

local owaru: (item: Item, kekka: string, oku: boolean?) -> ()

local function clear()
	for _, item in items do
		if item.tobu then
			owaru(item, "Chudan", true)
		end
	end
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

-- 将 joninId の行き来の様子（行き来する将でなければ nil）
local function itemOf(joninId: string): Item?
	for _, item in items do
		if item.shogun.jonin == joninId then
			return item
		end
	end
	return nil
end

-- 跳ぶのを終える（#467）。kekka が Chakuchi（着地した）か、Chudan で oku のとき（倒れた・戦闘の終わりで、体を動かす反応が
-- 無い）は、体の固定を外して着地点に降ろす（固定したまま宙に残さない）。Kieta（体が消えた）なら、データの位置を着地点にする
-- （門の線の上から出し直して扉の上に立たない）。Chudan で oku でないとき（吹き飛び・打ち上げ・倒れる反応が体を固定して
-- 動かしている）は、体を反応に任せて触らない
owaru = function(item: Item, kekka: string, oku: boolean?)
	local jotai = item.tobu
	if not jotai then
		return
	end
	item.tobu = nil
	if jotai.connection then
		jotai.connection:Disconnect()
	end
	jotai.kiroku.kekka = kekka
	local kido = jotai.kido
	local root = jotai.root
	local orosu = kekka == "Chakuchi" or (kekka == "Chudan" and oku == true)
	if orosu and jotai.model.Parent then
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.Anchored = false
		Ground.placeCharacter(jotai.model, kido.x1, kido.z1, kido.y1)
		root.AssemblyLinearVelocity = Vector3.zero
		local humanoid = jotai.model:FindFirstChildOfClass("Humanoid")
		if humanoid then
			-- 歩く先は跳ぶ前に外してある。次の考える間隔で戻る位置へ歩き出す
			humanoid:MoveTo(root.Position)
		end
		if kekka == "Chakuchi" then
			Vfx.smoke(root.Position)
		end
	end
	if orosu or kekka == "Kieta" then
		JoninService.setPosition(item.shogun.jonin, { x = kido.x1, z = kido.z1 })
	end
	local tomari = item.tomari
	if tomari then
		IkikiTobi.naosu(tomari, kido.x1, kido.z1, os.clock())
	end
end

-- 個体を、閉じた門 mon を越えて着地点 (x, z) へ跳ばせる（#467）。着地点の地面が見つからなければ跳ばない
local function tobaseru(
	item: Item,
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	mon: IkikiTobi.Mon,
	x: number,
	z: number,
	now: number
)
	local p = Config.IkikiTobi
	local position = root.Position
	local ashi = humanoid.HipHeight + root.Size.Y / 2
	local jimen = Ground.heightNear(x, z, position.Y - ashi, p.SagasuUe, p.SagasuShita)
	if not jimen then
		return
	end
	local kido = IkikiTobi.kidoOf(
		{ x = position.X, y = position.Y, z = position.Z },
		{ x = x, y = jimen + ashi, z = z },
		ashi,
		mon
	)
	local mae = Vector3.new(x - position.X, 0, z - position.Z)
	local muki = if mae.Magnitude > 1e-3 then CFrame.lookAt(Vector3.zero, mae.Unit) else root.CFrame.Rotation
	humanoid:MoveTo(position)
	humanoid:Move(Vector3.zero)
	root.AssemblyLinearVelocity = Vector3.zero
	root.Anchored = true
	Vfx.smoke(position)
	local kiroku: Tobi = {
		at = byoOf(now),
		mon = mon.id,
		fromX = math.round(position.X),
		fromZ = math.round(position.Z),
		toX = math.round(x),
		toZ = math.round(z),
		kekka = nil,
	}
	table.insert(item.tobi, kiroku)
	if #item.tobi > TOBI_KAZU then
		table.remove(item.tobi, 1)
	end
	local jotai: Tobu = {
		model = model,
		root = root,
		kido = kido,
		startedAt = now,
		muki = muki,
		kiroku = kiroku,
		connection = nil,
	}
	item.tobu = jotai
	local id = item.shogun.jonin
	jotai.connection = RunService.Heartbeat:Connect(function()
		if item.tobu ~= jotai then
			return
		end
		if not model.Parent or JoninKotaiService.modelOf(id) ~= model then
			owaru(item, "Kieta")
			return
		end
		-- 吹き飛び・打ち上げ・倒れる反応（Hanno が体を固定して動かす）は反応に任せる。のけぞりは体を動かさないので跳び続ける
		local hanno = JoninKotaiService.hannoOf(id)
		if hanno ~= nil and hanno ~= "Flinch" then
			owaru(item, "Chudan")
			return
		end
		local jonin = JoninService.get(id)
		if not jonin or Jonin.isDefeated(jonin) or StageService.getPhase() ~= "Battle" then
			owaru(item, "Chudan", true)
			return
		end
		local t = os.clock() - jotai.startedAt
		local tx, ty, tz = IkikiTobi.ichiOf(kido, t)
		root.CFrame = CFrame.new(tx, ty, tz) * muki
		if t >= kido.byo then
			owaru(item, "Chakuchi")
		end
	end)
end

-- 個体が戻る位置か、狙う相手へ寄る位置 saki へ歩こうとしている（JoninKotaiService が考える間隔ごとに呼ぶ）。止まったまま閉じた
-- 自軍の門の前で、戻る位置と saki が門の向こうなら跳び越えさせる（#467）
local function aruku(id: string, model: Model, humanoid: Humanoid, root: BasePart, saki: Jonin.Point, now: number)
	local item = itemOf(id)
	if not item or not item.iru or item.tobu or StageService.getPhase() ~= "Battle" then
		return
	end
	local position = root.Position
	local tomari = item.tomari
	if not tomari then
		tomari = IkikiTobi.newTomari(position.X, position.Z, now)
		item.tomari = tomari
	end
	if not IkikiTobi.tomaru(tomari, position.X, position.Z, now) then
		return
	end
	local home = JoninService.homeOf(id)
	if not home then
		return
	end
	local mon, x, z = IkikiTobi.koeruOf(
		{ x = position.X, z = position.Z },
		home,
		saki,
		MonService.tojitaOf(),
		item.shogun.gun,
		jibunOf(item)
	)
	if mon then
		tobaseru(item, model, humanoid, root, mon, x, z, now)
	end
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
	local haichi = KaseiJonin.haichiOfStage(info.stageId, info.partySize, nil, info.kawari)
	local now = os.clock()
	for _, shogun in Ikiki.listOf(haichi) do
		local item: Item = {
			shogun = shogun,
			jotai = Ikiki.new(shogun.narabi, shogun.tanto, now),
			iru = false,
			tsuki = {},
			ichi = {},
			tomari = nil,
			tobu = nil,
			tobi = {},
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
			.. "着いた記録 tsuki（戦闘からの秒 at・拠点 kyoten・結果 kekka Tsuita か Tsumari）・跳んでいる間か tobu・"
			.. "閉じた自軍の門を跳び越えた記録 tobi（#467。at・門 mon・跳んだ所 fromX fromZ・着地点 toX toZ・結果 kekka Chakuchi か"
			.. " Kieta か Chudan、跳んでいる間は無し。新しい 50 件）と、1 秒ごとの位置の記録 ichi"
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
					tobu = item.tobu ~= nil,
					tobi = item.tobi,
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
	JoninKotaiService.aruki = {
		aruku = aruku,
		tobu = function(id: string): boolean
			local item = itemOf(id)
			return item ~= nil and item.tobu ~= nil
		end,
	}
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
