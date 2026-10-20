--!strict
-- 本陣の守備と首領を離す比較（#134 の PM判断 2026-10-21）の一時の設定と、首領戦の記録。
-- 置き方の計算は ReplicatedStorage.Shared.HonjinBunri、記録の数え方は ReplicatedStorage.Shared.Shuryosen、
-- 値は Config.luau の HonjinBunri 節と Shuryosen 節にある。恒久の配置（Haichi.luau の構成とプレースの目印）は変えず、保存もしない。
--
-- 守備と首領を離す（B 案）
-- - 窓口の SetHonjinBunri on [距離] の後、戦闘のフェーズに入るたびに、敵軍の本陣の守備の部隊を入口側へ、敵軍の首領を奥側へ
--   離して置く（初期の位置と戻る位置。ButaiService.setShubiIchi・JoninService.setShuryoIchi）。off で今の配置（A。中心）に戻す。
--   既定は Config.luau の HonjinBunri 節の Enabled（false）。切り替えはサーバーの中だけに持ち、テストプレイを止めれば消える
-- - 戦闘のフェーズの間に切り替えたら、今の出撃にもすぐ効かせる。守備の部隊のデータの位置はすぐ移り、出ている下忍の個体は
--   歩いて移る。首領は個体が出ていなければデータの位置を移し、出ていれば戦う相手がいないときに歩いて移る
-- - 守備の部隊は、敵軍の本陣の守備の部隊（配置で方針が防衛の、本陣から始まる部隊と、補充で作る守備の部隊）。迎え撃ちから
--   戻るときと、補充で作るときも離した位置を使う。味方軍の本陣には効かせない
-- - 軍団の帳簿を使うステージ（Stages.luau の gundan）には効かせない（帳簿を外した比較のため）
-- - 入口の向きは、本陣へ着くつながりの道の向き（HonjinBunri.iriguchiMuki）。置く位置の足場は再出撃と同じ調べ方
--   （SaishutsugekiService.probeMen と Saishutsugeki.ashibaOf。本陣の目印の下の面の高さに近い面）で確かめ、
--   どちらかが立てなければ Step ずつ縮めて選び直す。置いた位置と足場の高さは、窓口の返り値と DumpShuryosen の bunri に書く
-- - 窓口の WarpToIriguchi で、プレイヤーを敵軍の本陣の入口側の縁の外へ、中心を向けて移す（制圧狙いの確認の入口）
--
-- 首領戦の記録（A でも B でも数える）
-- - 戦闘のフェーズに入ったら始め、決着で止め、次の出撃まで残す（窓口の DumpShuryosen）
-- - 首領に当たった攻撃（JoninService.damaged の、攻撃したプレイヤーがいるもの）、首領の体力（healthChanged）と撃破、
--   倒れた敵軍の下忍の個体（EnemyService.kotaiDefeated。倒れた位置と部隊）、敵軍の本陣の耐久（KyotenService.taikyuChanged）と
--   制圧、決着（StageService.finished）を受け、Shuryosen 節の Interval ごとに出撃メンバーの位置を調べる
-- - 本陣の耐久の減りの内訳は、DumpGensho と同じ記録（KyotenService.genshoOf）を添える

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Gun = require(ReplicatedStorage.Shared.Gun)
local HonjinBunri = require(ReplicatedStorage.Shared.HonjinBunri)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local Saishutsugeki = require(ReplicatedStorage.Shared.Saishutsugeki)
local Shuryosen = require(ReplicatedStorage.Shared.Shuryosen)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ButaiService = require(script.Parent.ButaiService)
local EnemyService = require(script.Parent.EnemyService)
local HaichiService = require(script.Parent.HaichiService)
local JoninKotaiService = require(script.Parent.JoninKotaiService)
local JoninService = require(script.Parent.JoninService)
local KyotenService = require(script.Parent.KyotenService)
local SaishutsugekiService = require(script.Parent.SaishutsugekiService)
local StageService = require(script.Parent.StageService)

local HonjinBunriService = {}

-- 離す本陣と首領の軍
local TEKI_GUN: Gun.Gun = "Tekigun"
-- 窓口の WarpToIriguchi で、本陣の範囲の縁から外へ離す既定の距離（スタッド。前回の外で倒す確認と同じ 25）
local IRIGUCHI_GAP = 25

-- 置く位置（ワールドの位置）と、離した距離と、足場の高さ
type Okiba = { shubi: Vector3, shuryo: Vector3, kyori: number, shubiY: number, shuryoY: number }

-- 窓口で切り替えた、離すかと離す距離。nil なら Config.luau の HonjinBunri 節
local enabledOverride: boolean? = nil
local kyoriOverride: number? = nil
-- 今の出撃で置いた位置（DumpShuryosen の bunri）。出撃し直すと消す
local oita: { [string]: any }? = nil

-- 首領戦の記録。決着の後も次の出撃まで残す
local kiroku: Shuryosen.Kiroku? = nil
local kirokuStage: string? = nil
-- 記録している出撃の、敵軍の首領のキャラクター ID と敵軍の本陣の拠点 ID
local shuryoId: string? = nil
local honjinId: string? = nil
-- 前に位置を調べた時刻と、出撃メンバーごとの位置（動く速さを求める）
local lastSampleAt: number? = nil
local lastPositions: { [Player]: Vector3 } = {}

local function round(value: number): number
	return math.round(value * 10) / 10
end

local function pointText(x: number, z: number): string
	return `({round(x)}, {round(z)})`
end

-- 今の設定で離すか
local function isEnabled(): boolean
	if enabledOverride ~= nil then
		return enabledOverride
	end
	return Config.HonjinBunri.Enabled
end

-- 今の設定の離す距離
local function kyoriOf(): number
	return kyoriOverride or Config.HonjinBunri.Kyori
end

-- 出撃したステージの敵軍の本陣（読み込んだ目印）。無ければ nil
local function tekiHonjinOf(): HaichiService.LoadedKyoten?
	local loaded = KyotenService.getHaichi()
	if not loaded then
		return nil
	end
	for _, kyoten in loaded.kyoten do
		if kyoten.honjin and kyoten.gun == TEKI_GUN then
			return kyoten
		end
	end
	return nil
end

-- 出撃したステージの敵軍の首領。無ければ nil
local function tekiShuryoOf(): Jonin.Jonin?
	for _, jonin in JoninService.list() do
		if jonin.shuryo and jonin.gun == TEKI_GUN then
			return jonin
		end
	end
	return nil
end

-- 本陣 honjin へ着くつながりの道ごとの、本陣の側の最後の経由点（経由点が無ければ相手の拠点の中心）と、
-- 相手の軍の本陣の中心
local function tochakuOf(loaded: HaichiService.Loaded, honjin: string): ({ HonjinBunri.Point }, HonjinBunri.Point?)
	local centers: { [string]: Vector3 } = {}
	local aite: HonjinBunri.Point? = nil
	for _, kyoten in loaded.kyoten do
		local position = kyoten.cframe.Position
		centers[kyoten.id] = position
		if kyoten.honjin and kyoten.gun ~= TEKI_GUN then
			aite = { x = position.X, z = position.Z }
		end
	end
	local points: { HonjinBunri.Point } = {}
	for _, tsunagari in loaded.tsunagari do
		local point: Vector3? = nil
		if tsunagari.kyotenB == honjin then
			point = tsunagari.keiyuten[#tsunagari.keiyuten] or centers[tsunagari.kyotenA]
		elseif tsunagari.kyotenA == honjin then
			point = tsunagari.keiyuten[1] or centers[tsunagari.kyotenB]
		end
		if point then
			table.insert(points, { x = point.X, z = point.Z })
		end
	end
	return points, aite
end

-- 本陣 honjin の入口の向き（ワールドの水平の向きと、目印から見た向き。どちらも長さ 1）
local function mukiOf(honjin: HaichiService.LoadedKyoten): (HonjinBunri.Point, HonjinBunri.Point)
	local loaded = KyotenService.getHaichi() :: HaichiService.Loaded
	local center = honjin.cframe.Position
	local tochaku, aite = tochakuOf(loaded, honjin.id)
	local muki = HonjinBunri.iriguchiMuki({ x = center.X, z = center.Z }, tochaku, aite)
	local vector = honjin.cframe:VectorToObjectSpace(Vector3.new(muki.x, 0, muki.z))
	return muki, HonjinBunri.unit(vector.X, vector.Z) or { x = 0, z = 1 }
end

-- (x, z) に立てる足場の高さ（再出撃と同じ調べ方）。expectedY は本陣の目印の下の面の高さ。立てなければ nil
local function ashibaY(x: number, z: number, expectedY: number): number?
	return Saishutsugeki.ashibaOf(SaishutsugekiService.probeMen(x, z), expectedY).y
end

local function namesText(ids: { string }): string
	return if #ids > 0 then table.concat(ids, "・") else "なし"
end

-- 本陣 honjin の守備と首領を中心に戻す（A）。何をしたかの文を返す
local function restore(honjin: HaichiService.LoadedKyoten, shuryo: Jonin.Jonin?, riyu: string?): string
	local center = honjin.cframe.Position
	local moved = ButaiService.setShubiIchi(honjin.id, nil)
	if shuryo then
		JoninService.setShuryoIchi(shuryo.id, nil)
	end
	oita = {
		haichi = "A",
		honjin = honjin.id,
		center = { round(center.X), round(center.Z) },
		riyu = riyu,
	}
	local centerText = pointText(center.X, center.Z)
	local movedText = namesText(moved)
	return `{honjin.id} の守備の部隊と首領を中心 {centerText} に置いた（A。データの位置を移した守備の部隊 {movedText}）`
end

-- 今の出撃の敵軍の本陣の守備の部隊と首領を、設定に合わせて置き直す。何をしたかの文を返す
local function apply(): string
	local stageId = StageService.getStage()
	local honjin = tekiHonjinOf()
	if not stageId or not honjin then
		oita = nil
		return "出撃したステージに敵軍の本陣が無いので、置き直していない"
	end
	local shuryo = tekiShuryoOf()
	if not isEnabled() then
		return restore(honjin, shuryo, nil)
	end
	local stage = Stages.get(stageId)
	if stage and stage.gundan then
		local restored = restore(honjin, shuryo, "帳簿を使うステージ")
		return `{stageId} は軍団の帳簿を使うステージなので離さない。{restored}`
	end
	local params = Config.HonjinBunri
	local center = honjin.cframe.Position
	local muki, localMuki = mukiOf(honjin)
	local want = kyoriOf()
	local hanbun, chijimeta = HonjinBunri.hanbunOf(honjin.size.X, honjin.size.Z, localMuki, want, params.Fuchi)
	local expectedY = center.Y - honjin.size.Y / 2
	local chosen: Okiba? = nil
	local skipped: { string } = {}
	for _, candidate in HonjinBunri.kohoList(hanbun, params.Step) do
		local okiba = HonjinBunri.okibaOf(localMuki, candidate)
		local shubiAt = honjin.cframe:PointToWorldSpace(Vector3.new(okiba.shubi.x, 0, okiba.shubi.z))
		local shuryoAt = honjin.cframe:PointToWorldSpace(Vector3.new(okiba.shuryo.x, 0, okiba.shuryo.z))
		local shubiY = ashibaY(shubiAt.X, shubiAt.Z, expectedY)
		local shuryoY = ashibaY(shuryoAt.X, shuryoAt.Z, expectedY)
		if shubiY and shuryoY then
			chosen = { shubi = shubiAt, shuryo = shuryoAt, kyori = okiba.kyori, shubiY = shubiY, shuryoY = shuryoY }
			break
		end
		table.insert(skipped, `{round(okiba.kyori)}`)
	end
	local placed = chosen
	if not placed then
		return `{honjin.id} の中にも中心にも立てる足場が無いので、置き直していない`
	end
	local moved = ButaiService.setShubiIchi(honjin.id, { x = placed.shubi.X, z = placed.shubi.Z })
	local shuryoPlaced = shuryo ~= nil
		and JoninService.setShuryoIchi((shuryo :: Jonin.Jonin).id, { x = placed.shuryo.X, z = placed.shuryo.Z })
	local mukiX, mukiZ = math.round(muki.x * 1000) / 1000, math.round(muki.z * 1000) / 1000
	oita = {
		haichi = "B",
		honjin = honjin.id,
		center = { round(center.X), round(center.Z) },
		muki = { mukiX, mukiZ },
		shubi = { round(placed.shubi.X), round(placed.shubi.Z) },
		shubiY = round(placed.shubiY),
		shuryo = { round(placed.shuryo.X), round(placed.shuryo.Z) },
		shuryoY = round(placed.shuryoY),
		shuryoId = if shuryo then shuryo.id else nil,
		kyori = round(placed.kyori),
		want = round(want),
		chijimeta = chijimeta,
		ashibaNashi = skipped,
		moved = moved,
	}
	local notes: { string } = {}
	if chijimeta then
		table.insert(notes, `範囲の縁から {params.Fuchi} の内に収めるため {round(want)} から縮めた`)
	end
	if #skipped > 0 then
		table.insert(notes, `離れ方 {table.concat(skipped, "・")} は足場が無いので縮めた`)
	end
	local noteText = if #notes > 0 then `。{table.concat(notes, "。")}` else ""
	local shuryoText = if shuryo and shuryoPlaced
		then `首領 {shuryo.displayName} を {pointText(placed.shuryo.X, placed.shuryo.Z)}`
		else "首領は置いていない（いないか倒れている）"
	local centerText = pointText(center.X, center.Z)
	local shubiText = pointText(placed.shubi.X, placed.shubi.Z)
	local ashibaText = `守備 {round(placed.shubiY)}・首領 {round(placed.shuryoY)}`
	local movedText = namesText(moved)
	return `{honjin.id} の中心 {centerText} から入口の向き ({mukiX}, {mukiZ}) に、守備の部隊を {shubiText}、`
		.. `{shuryoText} に置いた（B。離れ方 {round(placed.kyori)}、足場の高さ {ashibaText}{noteText}）。`
		.. `データの位置を移した守備の部隊 {movedText}。出ている個体は歩いて移る`
end

-- 戦闘のフェーズに入ったときに記録を始める
local function startKiroku()
	local now = os.clock()
	local created = Shuryosen.new(now)
	kiroku = created
	kirokuStage = StageService.getStage()
	lastSampleAt = now
	table.clear(lastPositions)
	local honjin = tekiHonjinOf()
	honjinId = if honjin then honjin.id else nil
	local shuryo = tekiShuryoOf()
	shuryoId = if shuryo then shuryo.id else nil
	if shuryo then
		Shuryosen.kenko(created, now, shuryo.health, shuryo.stats.MaxHealth)
	end
	local state = if honjinId then KyotenService.get(honjinId) else nil
	if state then
		Shuryosen.taikyu(created, now, state.taikyu)
	end
end

-- 記録している戦闘の間の記録。戦闘のフェーズの外か、記録していなければ nil
local function current(): Shuryosen.Kiroku?
	if StageService.getPhase() ~= "Battle" then
		return nil
	end
	return kiroku
end

-- 首領の今の水平の位置。個体が出ていれば個体の位置、倒れていれば nil
local function shuryoPointOf(): Vector3?
	local id = shuryoId
	local jonin = if id then JoninService.get(id) else nil
	if not id or not jonin or Jonin.isDefeated(jonin) then
		return nil
	end
	local model = JoninKotaiService.modelOf(id)
	local root = if model then model.PrimaryPart else nil
	if root then
		return root.Position
	end
	return Vector3.new(jonin.position.x, 0, jonin.position.z)
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

-- 出撃メンバーの位置を調べて記録に振り分ける
local function sampleNow()
	local record = current()
	if not record or record.kessan then
		return
	end
	local now = os.clock()
	local dt = now - (lastSampleAt or now)
	lastSampleAt = now
	local shuryoAt = shuryoPointOf()
	local bodies: { Vector3 } = {}
	for _, target in EnemyService.getTargets(TEKI_GUN) do
		table.insert(bodies, target.position)
	end
	for _, target in JoninKotaiService.getTargets(TEKI_GUN) do
		table.insert(bodies, target.position)
	end
	local samples: { Shuryosen.Sample } = {}
	local seen: { [Player]: boolean } = {}
	for _, member in StageService.getMembers() do
		local character = member.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		if not root or not humanoid or humanoid.Health <= 0 then
			continue
		end
		seen[member] = true
		local position = root.Position
		local last = lastPositions[member]
		lastPositions[member] = position
		local nearest: number? = nil
		for _, body in bodies do
			local distance = flatDistance(body, position)
			if nearest == nil or distance < nearest then
				nearest = distance
			end
		end
		table.insert(samples, {
			name = member.Name,
			naka = honjinId ~= nil and KyotenService.contains(honjinId, { x = position.X, z = position.Z }),
			shuryoKyori = if shuryoAt then flatDistance(shuryoAt, position) else nil,
			tekiKyori = nearest,
			speed = if last and dt > 0 then flatDistance(position, last) / dt else 0,
		})
	end
	for member in lastPositions do
		if not seen[member] then
			lastPositions[member] = nil
		end
	end
	Shuryosen.sample(record, dt, samples)
end

-- 窓口に出す記録
local function describe(): { [string]: any }
	local record = kiroku
	return {
		stage = kirokuStage,
		setting = { enabled = isEnabled(), kyori = kyoriOf() },
		bunri = oita,
		shuryoId = shuryoId,
		honjinId = honjinId,
		kiroku = if record then Shuryosen.describe(record, os.clock()) else nil,
		gensho = if honjinId then KyotenService.genshoOf(honjinId) else nil,
		params = Config.Shuryosen,
	}
end

local function registerDebugCommands()
	DebugCommand.register(
		"SetHonjinBunri",
		"<on|off|default> [離す距離]",
		"敵軍の本陣の守備の部隊を入口側へ、首領を奥側へ離して置くか（#134 の比較の B 案。off は今の配置の A）。"
			.. "距離を省くと Config.luau の HonjinBunri 節の Kyori。戦闘のフェーズに入るたびに置き、戦闘の間に打つと今の出撃にも"
			.. "すぐ効かせる。default で既定に戻す。テストプレイを止めれば消える（比べる確認用）",
		function(value, distance)
			if value == "default" then
				enabledOverride = nil
				kyoriOverride = nil
			elseif value == "on" or value == true or value == "true" then
				enabledOverride = true
				kyoriOverride = nil
				if distance ~= nil then
					local kyori = DebugCommand.toNumber(distance, "離す距離")
					if kyori < 0 then
						error("離す距離は 0 以上で指定する", 0)
					end
					kyoriOverride = kyori
				end
			elseif value == "off" or value == false or value == "false" then
				enabledOverride = false
			else
				error(`on・off・default のどれかで指定する（{tostring(value)}）`, 0)
			end
			local setting = if isEnabled() then `B（離す距離 {round(kyoriOf())}）` else "A（今の配置）"
			if StageService.getPhase() ~= "Battle" then
				return `次の出撃から {setting}。戦闘のフェーズに入ったときに置く（今は戦闘のフェーズでない）`
			end
			return `今の出撃と次の出撃から {setting}。{apply()}`
		end
	)
	DebugCommand.register(
		"DumpShuryosen",
		"",
		"この出撃（決着の後は最後の出撃）の首領戦の記録を JSON で返す（#134 の比べる確認用）。bunri は置いた位置（A か B）、"
			.. "kiroku の shuryo は首領に当たったプレイヤーの攻撃の数 hits と体力の推移 kenko（[秒, 体力]）、honjin は本陣の耐久の推移、"
			.. "shuryosen は首領から Shuryosen 節の Kyori の内に出撃メンバーがいた秒と回数、gekiha の makizoe はその間に倒れた"
			.. "敵軍の下忍の個体（巻き添え）、jikan は出撃メンバーごとの本陣の中と外・交戦・移動・空待ちの秒、gensho は DumpGensho の本陣",
		function()
			return HttpService:JSONEncode(describe())
		end
	)
	DebugCommand.register(
		"WarpToIriguchi",
		"<プレイヤー名> [縁からの距離]",
		`プレイヤーを敵軍の本陣の入口側の縁の外（既定は {IRIGUCHI_GAP} スタッド外）へ、本陣の中心を向けて移す（#134 の制圧狙いの確認用）`,
		function(name, gap)
			local player = DebugCommand.findPlayer(name)
			local honjin = tekiHonjinOf()
			if not honjin then
				return "出撃したステージに敵軍の本陣が無い"
			end
			local character = player.Character
			if not character or not character:FindFirstChild("HumanoidRootPart") then
				return `{player.Name} のキャラクターがいない`
			end
			local distance = if gap ~= nil then DebugCommand.toNumber(gap, "縁からの距離") else IRIGUCHI_GAP
			local _, localMuki = mukiOf(honjin)
			local hanbun = HonjinBunri.maxHanbun(honjin.size.X, honjin.size.Z, localMuki, 0) + distance
			local at = honjin.cframe:PointToWorldSpace(Vector3.new(localMuki.x * hanbun, 0, localMuki.z * hanbun))
			local center = honjin.cframe.Position
			local y = Ground.heightAt(at.X, at.Z) or (center.Y - honjin.size.Y / 2)
			local from = Vector3.new(at.X, y + 5, at.Z)
			character:PivotTo(CFrame.lookAt(from, Vector3.new(center.X, from.Y, center.Z)))
			return `{player.Name} を {honjin.id} の入口側の縁の {round(distance)} 外 {pointText(at.X, at.Z)} へ、中心を向けて移した`
		end
	)
end

function HonjinBunriService.start()
	StageService.started:Connect(function()
		-- 前の出撃の記録は、次の出撃で数え直す
		kiroku = nil
		kirokuStage = nil
		oita = nil
		shuryoId = nil
		honjinId = nil
		table.clear(lastPositions)
	end)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next ~= "Battle" then
			return
		end
		startKiroku()
		if not isEnabled() then
			local honjin = tekiHonjinOf()
			oita = if honjin then { haichi = "A", honjin = honjin.id } else nil
			return
		end
		-- 1回の失敗で、記録と戦闘を止めない
		local ok, result = pcall(apply)
		if ok then
			print(`[HonjinBunri] {result}`)
		else
			warn(`HonjinBunriService: 本陣の守備と首領を置き直せなかった: {result}`)
		end
	end)
	StageService.finished:Connect(function(result: RemoteSchema.StageResult)
		local record = kiroku
		if record then
			Shuryosen.kessanOf(record, os.clock(), result.victory, result.reason)
		end
	end)
	JoninService.damaged:Connect(function(id: string, amount: number, _hit: any, attacker: Player?)
		local record = current()
		if record and id == shuryoId then
			Shuryosen.hit(record, os.clock(), amount, attacker ~= nil)
		end
	end)
	JoninService.healthChanged:Connect(function(id: string, _before: number, after: number, max: number)
		local record = current()
		if record and id == shuryoId then
			Shuryosen.kenko(record, os.clock(), after, max)
		end
	end)
	JoninService.defeated:Connect(function(id: string)
		local record = current()
		if record and id == shuryoId then
			Shuryosen.shuryoDefeated(record, os.clock())
		end
	end)
	EnemyService.kotaiDefeated:Connect(
		function(_model: Model, butaiId: string?, gun: Gun.Gun, position: Vector3, attacker: Player?)
			local record = current()
			if not record or gun ~= TEKI_GUN then
				return
			end
			local naka = honjinId ~= nil and KyotenService.contains(honjinId, { x = position.X, z = position.Z })
			Shuryosen.taoreta(record, butaiId, naka, attacker ~= nil)
		end
	)
	KyotenService.taikyuChanged:Connect(function(id: string, taikyu: number)
		local record = current()
		if record and id == honjinId then
			-- 制圧で軍が替わった後の耐久（制圧直後の値）は、敵軍の本陣の残りとしては 0
			local state = KyotenService.get(id)
			Shuryosen.taikyu(record, os.clock(), if state and state.gun == TEKI_GUN then taikyu else 0)
		end
	end)
	KyotenService.seiatsu:Connect(function(id: string)
		local record = current()
		if record and id == honjinId then
			Shuryosen.seiatsu(record, os.clock())
		end
	end)
	registerDebugCommands()

	task.spawn(function()
		while true do
			task.wait(Config.Shuryosen.Interval)
			-- 1回の失敗で記録が止まらないよう、失敗は警告にして次の間隔で続ける
			local ok, err = pcall(sampleNow)
			if not ok then
				warn(`HonjinBunriService: 首領戦の記録の位置を調べられなかった: {err}`)
			end
		end
	end)
end

return HonjinBunriService
