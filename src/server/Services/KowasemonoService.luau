--!strict
-- 壊せる物を攻撃の的にする口（#564。全ステージ共通）。兵器・灯（HeikiService）と罠の置物（WanaService。#565）が、物の所属の軍・
-- 的の部品（位置）・当たりの半径・狙える状態・壊しに来る隊の見分け方・当たりを受ける関数を登録し、ここが同じ決まりで当てる。
-- 耐久の持ち方と、尽きた後の処理（壊された・外れた）は登録した側のまま。計算は ReplicatedStorage.Shared.Kowasemono、値は
-- Config.luau の Heiki 節。ステージ ID・物の ID で分けない
--
-- - 近く（壊しに来る隊の下忍の個体が出ている）: 物を、単騎の上忍の個体と同じ的（EnemyService.setMatoProvider。TankiMato）に
--   入れる。壊しに来る隊の個体だけが（eraberu）、同時に DojiKiru 体まで斬りかかり（Tanki.semeOf）、斬りが当たった時だけ 1 撃ぶん
--   減る（Kowasemono.ichigekiOf）。大きい物なので、立ち位置と届く距離は外側（半径 hankei）から測る（TankiMato の haba）。
--   プレイヤーを狙う個体・個体戦の相手を持つ個体（護衛と斬り合う個体）・持ち場で構える鉄砲の個体は斬りかからない
-- - 遠く（個体が出ていない）: 登録した側が進める間隔ごとに tooku を呼ぶ。物から KogekiKyori 以内の壊しに来る隊が、押す力の
--   うち物へ向いた分で減る（Kowasemono.oshiOf）。押す力は交戦の相手の部隊・単騎の将・物の数で等しく分ける（物の数は
--   ButaiService.setMonoSuProvider で交戦の計算にも渡す。同じ押す力を複製しない）。撃てる鉄砲の隊は押さない（斉射だけ）
-- - 鉄砲（TobidoguService）: 壊しに来る鉄砲の隊は、物を先に狙う的の候補に入れ（teppoMatoOf）、斉射の帯の中の物に 1 斉射で
--   1 回まで当てる（teppo。Kowasemono.teppoOf）
-- - 操作キャラの攻撃（#565。CombatService の判定 doHit から kogeki）: 判定の形と向き（HitShape）に入った、相手の軍の物で
--   kogekiBairitsu のある物（罠の置物）に、威力 × 攻撃 × kogekiBairitsu だけ当てる。HitOnce の技は同じ時刻の判定を 1 つの物に
--   1 回だけ。飛び道具は届いた時に当て、届くまでに物が掛け直された（sedaiOf が変わった）ら当てない。撃破数・奥義のゲージは
--   増やさない（hitOne を通さない）。味方の物（兵器・灯）には当てない
-- - 減った量は、登録した側の ukeru に理由（Kiri・Oshi・Teppo・Kogeki）と攻め手（部隊 ID かプレイヤー名）を添えて渡す
-- - 当たった手応え（#568）: 見える当たり（Kiri・Teppo・Kogeki。遠くの Oshi は除く）のたびに、的の Model の Attribute の
--   Atari（サーバーの時刻）を書く。クライアント（OkimonoEgakuController）が模型を短く揺らす。操作キャラの攻撃は、当たった時に
--   CombatService から渡された atatta を呼ぶ（下忍を斬った時と同じ火花と音）
-- - 窓口: DumpKowasemono

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Butai = require(ReplicatedStorage.Shared.Butai)
local Config = require(ReplicatedStorage.Shared.Config)
local Gun = require(ReplicatedStorage.Shared.Gun)
local HitShape = require(ReplicatedStorage.Shared.HitShape)
local Kosen = require(ReplicatedStorage.Shared.Kosen)
local Kowasemono = require(ReplicatedStorage.Shared.Kowasemono)
local Stats = require(ReplicatedStorage.Shared.Stats)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ButaiService = require(script.Parent.ButaiService)
local EnemyService = require(script.Parent.EnemyService)
local GeninKotaiService = require(script.Parent.GeninKotaiService)
local ShikiService = require(script.Parent.ShikiService)

local KowasemonoService = {}

-- 減った理由。Kiri は下忍の個体の斬り、Oshi は遠くの押す力、Teppo は鉄砲の斉射、Kogeki は操作キャラの攻撃（#565）
export type Riyu = "Kiri" | "Oshi" | "Teppo" | "Kogeki"

export type Mono = {
	-- 物の ID（将のキャラクター ID と重ならないよう、登録した側の接頭辞を付ける。例 Heiki:Tosekiki）
	id: string,
	-- 持ち主の軍（攻めるのは相手の軍）
	gun: Gun.Gun,
	-- 的の部品（位置と、個体が斬りかかる先）。無ければ狙えない
	partOf: () -> BasePart?,
	-- 当たりの水平の半径（スタッド）
	hankei: number,
	-- 今狙えるか（兵器は守っている間、罠は置物が立っている間）
	neraeru: () -> boolean,
	-- 部隊 butaiId が壊しに来る隊か（通りがかりの隊は狙わない）
	semeteKa: (butaiId: string) -> boolean,
	-- 当たった量 ryo を受ける（理由と攻め手を添える）
	ukeru: (ryo: number, riyu: Riyu, semete: string) -> (),
	-- 今の耐久（窓口用）
	taikyuOf: () -> number,
	-- 数える値（省くと Config.Heiki）
	paramsOf: (() -> Kowasemono.Params)?,
	-- 操作キャラの攻撃の当たりの倍率（#565。省くと操作キャラの攻撃は当てない）
	kogekiBairitsu: number?,
	-- 置き直し・掛け直しの代（変わったら、届く前の飛び道具を当てない。省くと 0）
	sedaiOf: (() -> number)?,
}

type Kiroku = {
	saigo: { riyu: Riyu, semete: string, ryo: number, at: number }?,
	goukei: { [string]: number },
	kaisu: { [string]: number },
}

local monoList: { Mono } = {}
local kirokuOf: { [string]: Kiroku } = {}
-- 部隊 ID から、撃てる飛び道具の隊か（構えて斉射する。雨で撃てない間は false）を引く関数（TobidoguService が登録する）
local uteruProvider: ((butaiId: string) -> boolean)? = nil

local function paramsOf(mono: Mono): Kowasemono.Params
	local f = mono.paramsOf
	return if f then f() else Config.Heiki
end

local function find(id: string): Mono?
	for _, mono in monoList do
		if mono.id == id then
			return mono
		end
	end
	return nil
end

local function neraeruKa(mono: Mono): boolean
	local ok, result = pcall(mono.neraeru)
	return ok and result == true
end

-- 狙える物の的の部品（狙えなければ nil）
local function partOf(mono: Mono): BasePart?
	if not neraeruKa(mono) then
		return nil
	end
	local part = mono.partOf()
	return if part and part.Parent then part else nil
end

local function uteruKa(butaiId: string): boolean
	local provider = uteruProvider
	if not provider then
		return false
	end
	local ok, result = pcall(provider, butaiId)
	return ok and result == true
end

local function semeteKa(mono: Mono, butai: Butai.Butai): boolean
	if butai.gun == mono.gun or butai.heisu <= 0 or butai.fukuhei then
		return false
	end
	local ok, result = pcall(mono.semeteKa, butai.id)
	return ok and result == true
end

local function kyoriOf(butai: Butai.Butai, part: BasePart): number
	local dx, dz = butai.position.x - part.Position.X, butai.position.z - part.Position.Z
	return math.sqrt(dx * dx + dz * dz)
end

-- 部隊 butai が物 mono（的の部品 part）を、遠くの計算で押しているか（撃てる鉄砲の隊は押さない）
local function tookuKa(mono: Mono, part: BasePart, butai: Butai.Butai): boolean
	return semeteKa(mono, butai)
		and not uteruKa(butai.id)
		and Kowasemono.tookuKa(GeninKotaiService.countOf(butai.id), kyoriOf(butai, part), paramsOf(mono))
end

-- 減った量を、登録した側へ渡して記録する
local function ataeru(mono: Mono, ryo: number, riyu: Riyu, semete: string)
	if ryo <= 0 then
		return
	end
	local kiroku = kirokuOf[mono.id]
	if not kiroku then
		kiroku = { goukei = {}, kaisu = {} }
		kirokuOf[mono.id] = kiroku
	end
	kiroku.saigo = { riyu = riyu, semete = semete, ryo = ryo, at = os.clock() }
	if riyu ~= "Oshi" then
		local part = partOf(mono)
		local model = if part then part.Parent else nil
		if model then
			model:SetAttribute("Atari", workspace:GetServerTimeNow())
		end
	end
	kiroku.goukei[riyu] = (kiroku.goukei[riyu] or 0) + ryo
	kiroku.kaisu[riyu] = (kiroku.kaisu[riyu] or 0) + 1
	local ok, problem = pcall(mono.ukeru, ryo, riyu, semete)
	if not ok then
		warn(`[Kowasemono] {mono.id} の当たりの受け取りが失敗した: {problem}`)
	end
end

-- 部隊 butai の交戦の計算の片側（個体戦の担当の兵の数 kirikomi を添える。遠くの交戦の倍率 songaiBai は付けない）
local function sideOf(butai: Butai.Butai): Kosen.Side
	return {
		heisu = butai.heisu,
		shiki = butai.shiki,
		strength = Config.Kosen.GunStrength[butai.gun],
		shihaiArea = ButaiService.shihaiAreaOf(butai),
		setsudan = ButaiService.heitanSetsudanOf(butai),
		kirikomi = ButaiService.kirikomiOf(butai.id),
	}
end

-- 物を登録する（同じ ID は置き換える）。記録は空から
function KowasemonoService.register(mono: Mono)
	KowasemonoService.unregister(mono.id)
	table.insert(monoList, mono)
	kirokuOf[mono.id] = { goukei = {}, kaisu = {} }
end

-- 物の登録を外す（記録も消す）
function KowasemonoService.unregister(id: string)
	for index = #monoList, 1, -1 do
		if monoList[index].id == id then
			table.remove(monoList, index)
		end
	end
	kirokuOf[id] = nil
end

-- 部隊 ID から、撃てる飛び道具の隊かを引く関数を登録する（TobidoguService。nil で外す）
function KowasemonoService.setUteruProvider(provider: ((butaiId: string) -> boolean)?)
	uteruProvider = provider
end

-- 部隊 butaiId が遠くの計算で押している物の数（ButaiService の交戦の計算が、押す力を分ける数に足す）
function KowasemonoService.monoSuOf(butaiId: string): number
	local butai = ButaiService.get(butaiId)
	if not butai then
		return 0
	end
	local count = 0
	for _, mono in monoList do
		local part = partOf(mono)
		if part and tookuKa(mono, part, butai) then
			count += 1
		end
	end
	return count
end

-- 物 id を、遠くの壊しに来る隊が dt 秒押した分だけ減らす（登録した側が、進める間隔ごとに呼ぶ）。減らした量の合計を返す
function KowasemonoService.tooku(id: string, dt: number): number
	local mono = find(id)
	local part = if mono then partOf(mono) else nil
	if not mono or not part or dt <= 0 then
		return 0
	end
	local p = paramsOf(mono)
	local shiki = ShikiService.ofGun(mono.gun)
	local total = 0
	for _, butai in ButaiService.list() do
		if tookuKa(mono, part, butai) then
			local monoSu = KowasemonoService.monoSuOf(butai.id)
			local kosenSu = math.max(ButaiService.kosenAiteSuOf(butai.id) - monoSu, 0)
			local wariai = Kowasemono.wariaiOf(kosenSu, ButaiService.tankiSuOf(butai.id), monoSu)
			local ryo = Kowasemono.oshiOf(sideOf(butai), shiki, wariai, p) * dt
			ataeru(mono, ryo, "Oshi", butai.id)
			total += ryo
		end
	end
	return total
end

-- 鉄砲の隊 butai が先に狙う物（狙える、相手の軍の、壊しに来る隊として登録された物）の ID・位置・当たりの半径
function KowasemonoService.teppoMatoOf(butai: Butai.Butai): { { id: string, x: number, z: number, hankei: number } }
	local result = {}
	for _, mono in monoList do
		local part = partOf(mono)
		if part and semeteKa(mono, butai) then
			table.insert(result, { id = mono.id, x = part.Position.X, z = part.Position.Z, hankei = mono.hankei })
		end
	end
	return result
end

-- 鉄砲の隊 butai の 1 斉射を物 id に当てる（1 斉射に 1 回だけ呼ぶ）。減らした量を返す
function KowasemonoService.teppo(id: string, butai: Butai.Butai): number
	local mono = find(id)
	if not mono or not partOf(mono) or not semeteKa(mono, butai) then
		return 0
	end
	local ryo = Kowasemono.teppoOf(butai.heisu, paramsOf(mono))
	ataeru(mono, ryo, "Teppo", butai.id)
	return ryo
end

local function sedaiOf(mono: Mono): number
	local f = mono.sedaiOf
	return if f then f() else 0
end

-- 操作キャラ player の攻撃の判定 1 つ（形 shape・原点 origin・威力 power・攻撃 attack）を、軍 aite の物に当てる（#565。
-- CombatService の doHit が呼ぶ）。once は HitOnce の技の、同じ時刻の判定で当てた物の Model（当てたら入れる）。atatta は
-- 当たった時に的の Model を渡して呼ぶ（火花と音。#568）。当てた数を返す
function KowasemonoService.kogeki(
	player: Player,
	aite: Gun.Gun,
	shape: HitShape.Shape,
	origin: HitShape.Origin,
	power: number,
	attack: number,
	once: { [Model]: boolean }?,
	atatta: ((model: Model) -> ())?
): number
	local targets: { HitShape.Target<Mono> } = {}
	for _, mono in monoList do
		local part = if mono.gun == aite and mono.kogekiBairitsu then partOf(mono) else nil
		if part then
			table.insert(targets, { ref = mono, position = part.Position, radius = mono.hankei })
		end
	end
	if #targets == 0 then
		return 0
	end
	local ateta = 0
	for _, hit in HitShape.query(shape, origin, targets) do
		local mono = hit.ref
		local part = partOf(mono)
		local model = if part then part.Parent else nil
		if not part or not model or not model:IsA("Model") then
			continue
		end
		if once then
			if once[model] then
				continue
			end
			once[model] = true
		end
		ateta += 1
		local sedai = sedaiOf(mono)
		local function ateru()
			if partOf(mono) and sedaiOf(mono) == sedai then
				ataeru(mono, Stats.damage(power, attack, 0) * (mono.kogekiBairitsu or 0), "Kogeki", player.Name)
				if atatta and model.Parent then
					local ok, problem = pcall(atatta, model)
					if not ok then
						warn(`[Kowasemono] {mono.id} の当たりの見た目が失敗した: {problem}`)
					end
				end
			end
		end
		if hit.delay > 0 then
			task.delay(hit.delay, ateru)
		else
			ateru()
		end
	end
	return ateta
end

-- 窓口用の、物ごとの様子
local function yosuOf(mono: Mono): { [string]: any }
	local part = partOf(mono)
	local kiroku = kirokuOf[mono.id]
	local saigo = if kiroku then kiroku.saigo else nil
	local semete = {}
	if part then
		for _, butai in ButaiService.list() do
			if semeteKa(mono, butai) then
				local tooku = tookuKa(mono, part, butai)
				table.insert(semete, {
					id = butai.id,
					heisu = butai.heisu,
					kyori = math.round(kyoriOf(butai, part) * 10) / 10,
					deteiru = GeninKotaiService.countOf(butai.id),
					uteru = uteruKa(butai.id),
					tooku = tooku,
					-- 近くで今この物へ斬りかかっている個体の数
					kiri = EnemyService.semeKazuOfButai(butai.id, mono.id).seme,
				})
			end
		end
	end
	local ok, taikyu = pcall(mono.taikyuOf)
	return {
		id = mono.id,
		gun = mono.gun,
		neraeru = part ~= nil,
		taikyu = if ok and type(taikyu) == "number" then math.round(taikyu * 10) / 10 else nil,
		x = if part then math.round(part.Position.X) else nil,
		z = if part then math.round(part.Position.Z) else nil,
		hankei = mono.hankei,
		saigo = if saigo
			then {
				riyu = saigo.riyu,
				semete = saigo.semete,
				ryo = math.round(saigo.ryo * 100) / 100,
				mae = math.round((os.clock() - saigo.at) * 10) / 10,
			}
			else nil,
		goukei = if kiroku then kiroku.goukei else {},
		kaisu = if kiroku then kiroku.kaisu else {},
		semete = semete,
	}
end

-- 物 id の窓口用の様子（無ければ nil。HeikiService の DumpHeiki も使う）
function KowasemonoService.yosu(id: string): { [string]: any }?
	local mono = find(id)
	return if mono then yosuOf(mono) else nil
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpKowasemono",
		"",
		"壊せる物（#564。兵器・灯・罠の置物）ごとの、狙えるか neraeru・耐久 taikyu・位置・当たりの半径・最後に減った理由と攻め手 "
			.. "saigo（riyu は Kiri 斬り・Oshi 遠くの押す力・Teppo 鉄砲・Kogeki 操作キャラの攻撃。semete は部隊 ID かプレイヤー名。"
			.. "ryo 量・mae 何秒前）・理由ごとの合計 goukei と回数 kaisu・壊しに来る隊 semete（兵数・距離・出ている個体 deteiru・"
			.. "撃てる鉄砲の隊か uteru・遠くの計算で押しているか tooku・今斬りかかっている個体 kiri）を JSON で返す",
		function()
			local list = {}
			for _, mono in monoList do
				table.insert(list, yosuOf(mono))
			end
			return HttpService:JSONEncode(list)
		end
	)
end

function KowasemonoService.start()
	registerDebugCommands()
	ButaiService.setMonoSuProvider(KowasemonoService.monoSuOf)
	EnemyService.setMatoProvider("Kowasemono", function(): { EnemyService.TankiMato }
		local matos: { EnemyService.TankiMato } = {}
		for _, mono in monoList do
			local part = partOf(mono)
			if not part then
				continue
			end
			local p = paramsOf(mono)
			table.insert(matos, {
				id = mono.id,
				gun = mono.gun,
				root = part,
				radius = mono.hankei,
				haba = mono.hankei,
				waku = p.DojiKiru,
				eraberu = function(butaiId: string?): boolean
					local butai = if butaiId then ButaiService.get(butaiId) else nil
					return butai ~= nil and semeteKa(mono, butai)
				end,
				ataru = function(butaiId: string, _origin: Vector3, _model: Model): boolean
					local butai = ButaiService.get(butaiId)
					if not butai or not semeteKa(mono, butai) or not partOf(mono) then
						return false
					end
					local ryo = Kowasemono.ichigekiOf(sideOf(butai), ShikiService.ofGun(mono.gun), p)
					ataeru(mono, ryo, "Kiri", butaiId)
					return true
				end,
			})
		end
		return matos
	end)
end

return KowasemonoService
