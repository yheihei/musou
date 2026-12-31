--!strict
-- 火をつける所（#702）。表は ReplicatedStorage.Shared.HiTsuke、段の条件は Dankai.luau の HiTsuke、値は Config.luau の HiTsuke 節。
--
-- - 出撃したステージに表があれば、所ごとに篝火（見えない錨の箱。部品の模型は、クライアントの描き手 OkimonoEgakuController が
--   Model の Attribute の Mitame・Ichi・Jotai から描く）を workspace.HiTsuke に立てる。場所は区画の中心から測る（HeikiService と同じ）
-- - 篝火を、壊せる物の的（KowasemonoService。ID は HiTsuke:<所の ID>。持ち主は敵軍）に登録する。狙えるのは、その所を条件に
--   書いた段の番の間で、まだ火がついていない間だけ（DankaiService.hiBanKa）。操作キャラの判定は通常・チャージ・奥義・ガードからの
--   反撃・飛び道具のどれも CombatService の doHit から KowasemonoService.kogeki を通るので、どの攻撃でも倒れる。秘計は通らない
--   ので倒れない。部隊は狙わない（semeteKa がいつも false）
-- - 1 回当たったら、量によらず倒れて火がつく（tsukeru）。印を先に付けてから起こすので、同じ時に 2 人が当てても 1 回だけ
--   - 篝火を倒れた姿に替え、その所で炎を燃やし続ける
--   - 焼ける範囲の敵の軍を、大火計と同じ関数（DaikakeiService.yaku）で 1 度だけ焼く。使った軍は味方軍なので、操作キャラと
--     味方の隊・将は焼けない。倒した数は、当てた人の撃破に数える。秘計の枚・使用の記録・知らせは動かさない
--   - 段へ知らせる（DankaiService.hiTsuita。焼いた後に知らせるので、その火で倒れた将の撃破は先に数わる）
-- - 目標の光（MokuhyoHikariController）・ミニマップの丸（MinimapController）・燃える城（ShiroHonooController）が読む表を、
--   ReplicatedStorage.HiTsuke に置く（HiTsuke.FOLDER の説明）。クライアントが開始から見られるよう、フォルダは起動の時に作る
-- - 篝火と表は、決着の後もそのまま残し（ついた火は消えない）、出撃し直す時とロビーへ戻る時に片付ける
-- - 窓口: DumpHiTsuke、TsukeruHi <所の ID> [プレイヤー名]、HiTsukeKari <プレイヤー名> [距離] [済む数]（どのステージでも、仮の
--   3 か所と、今の段の仮の条件で試す）

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local HiTsuke = require(ReplicatedStorage.Shared.HiTsuke)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local DaikakeiService = require(script.Parent.DaikakeiService)
local DankaiService = require(script.Parent.DankaiService)
local KowasemonoService = require(script.Parent.KowasemonoService)
local KukakuService = require(script.Parent.KukakuService)
local StageService = require(script.Parent.StageService)

local HiTsukeService = {}

local MIKATA = "Mikatagun"
local TEKI = "Tekigun"
local FOLDER = HiTsuke.FOLDER
-- 見えない錨の箱（罠の置物と同じ大きさ。倒れた後は低くする）
local HAKO_SIZE = Vector3.new(6, 4, 6)
local HAKO_TAORETA = 1
-- 仮の所（窓口の HiTsukeKari）の、立てる距離と焼ける範囲の一辺の既定（スタッド）
local KARI_KYORI = 20
local KARI_YAKE = 40

type Hi = {
	teigi: HiTsuke.Teigi,
	-- 篝火の足もと（ワールド座標）
	ichi: Vector3,
	-- 焼ける範囲（ワールド座標）
	yake: DaikakeiService.Hani,
	model: Model,
	hako: Part,
	config: Configuration,
	tsuita: boolean,
	-- 火をつけたプレイヤーの名前（窓口用）
	dare: string?,
	-- 窓口の HiTsukeKari で出した仮の所か
	kari: boolean,
}

local list: { Hi } = {}
-- 仮の所の ID の通し番号（前に火のついた仮の所と ID を重ねない）
local kariBan = 0

local function folderOf(oya: Instance): Folder
	local folder = oya:FindFirstChild(FOLDER)
	if folder and folder:IsA("Folder") then
		return folder
	end
	local made = Instance.new("Folder")
	made.Name = FOLDER
	made.Parent = oya
	return made
end

local function monoIdOf(id: string): string
	return `HiTsuke:{id}`
end

local function find(id: unknown): Hi?
	for _, hi in list do
		if hi.teigi.id == id then
			return hi
		end
	end
	return nil
end

-- 火をつける。player は当てた人（倒した数を数える。いなければ誰の撃破にもしない）
local function tsukeru(hi: Hi, player: Player?)
	if hi.tsuita then
		return
	end
	hi.tsuita = true
	hi.dare = if player then player.Name else nil
	hi.model:SetAttribute("Jotai", HiTsuke.TAORETA)
	hi.hako.Size = Vector3.new(HAKO_SIZE.X, HAKO_TAORETA, HAKO_SIZE.Z)
	hi.hako.CFrame = CFrame.new(hi.ichi + Vector3.new(0, HAKO_TAORETA / 2, 0))
	local honoo = Instance.new("Fire")
	honoo.Name = "Honoo"
	honoo.Size = Config.HiTsuke.Honoo
	honoo.Heat = Config.HiTsuke.Honoo
	honoo.Parent = hi.hako
	hi.config:SetAttribute(HiTsuke.TSUITA_ATTRIBUTE, true)
	-- 焼くのに失敗しても、段は進める
	local ok, problem = pcall(DaikakeiService.yaku, hi.yake, MIKATA, player)
	if not ok then
		warn(`[HiTsuke] {hi.teigi.id} の範囲を焼けなかった: {problem}`)
	end
	DankaiService.hiTsuita(hi.teigi.id)
end

-- 火をつける所 teigi の篝火を立て、的とクライアントの表に載せる。chushin は区画の中心
local function oku(teigi: HiTsuke.Teigi, chushin: Vector3, kari: boolean)
	local x, z = chushin.X + teigi.x, chushin.Z + teigi.z
	local ichi = Vector3.new(x, Ground.heightAt(x, z) or 0, z)
	local model = Instance.new("Model")
	model.Name = teigi.id
	-- 見た目の Attribute は、クライアントが Model を受け取った時に読めるよう、親に付ける前に書く（WanaService と同じ）
	model:SetAttribute("Mitame", HiTsuke.mitameOf(teigi))
	model:SetAttribute("Ichi", ichi)
	model:SetAttribute("Jotai", HiTsuke.TATSU)
	local hako = Instance.new("Part")
	hako.Name = "Hako"
	hako.Anchored = true
	hako.CanCollide = false
	hako.CanTouch = false
	hako.CanQuery = false
	hako.CastShadow = false
	hako.Transparency = 1
	hako.Size = HAKO_SIZE
	hako.CFrame = CFrame.new(ichi + Vector3.new(0, HAKO_SIZE.Y / 2, 0))
	hako.Parent = model
	model.PrimaryPart = hako
	local config = Instance.new("Configuration")
	config.Name = teigi.id
	config:SetAttribute("Position", Vector2.new(x, z))
	config:SetAttribute("Bottom", ichi.Y)
	config:SetAttribute(HiTsuke.TSUITA_ATTRIBUTE, false)
	local yake = HiTsuke.yakeOf(teigi)
	local hi: Hi = {
		teigi = teigi,
		ichi = ichi,
		yake = {
			id = teigi.id,
			cframe = CFrame.new(chushin.X + yake.x, ichi.Y, chushin.Z + yake.z),
			size = Vector3.new(yake.sizeX, 1, yake.sizeZ),
		},
		model = model,
		hako = hako,
		config = config,
		tsuita = false,
		dare = nil,
		kari = kari,
	}
	table.insert(list, hi)
	model.Parent = folderOf(workspace)
	config.Parent = folderOf(ReplicatedStorage)
	local function taoseruKa(): boolean
		return not hi.tsuita and DankaiService.hiBanKa(teigi.id)
	end
	KowasemonoService.register({
		id = monoIdOf(teigi.id),
		gun = TEKI,
		partOf = function(): BasePart?
			return if hi.model.Parent then hi.hako else nil
		end,
		hankei = Config.HiTsuke.Hankei,
		neraeru = taoseruKa,
		-- 火をつけるのは操作キャラだけ（部隊は狙わない）
		semeteKa = function(_butaiId: string): boolean
			return false
		end,
		ukeru = function(_ryo: number, riyu: KowasemonoService.Riyu, semete: string)
			if riyu == "Kogeki" and taoseruKa() then
				local player = Players:FindFirstChild(semete)
				tsukeru(hi, if player and player:IsA("Player") then player else nil)
			end
		end,
		-- 耐久は持たない（窓口用に、立っている間は 1）
		taikyuOf = function(): number
			return if hi.tsuita then 0 else 1
		end,
		kogekiBairitsu = Config.HiTsuke.KogekiBairitsu,
	})
end

local function katazuke(hi: Hi)
	KowasemonoService.unregister(monoIdOf(hi.teigi.id))
	hi.model:Destroy()
	hi.config:Destroy()
end

-- 片付ける（kariDake が true なら、仮の所だけ）
local function clear(kariDake: boolean?)
	for index = #list, 1, -1 do
		local hi = list[index]
		if hi.kari or not kariDake then
			table.remove(list, index)
			katazuke(hi)
		end
	end
end

-- ステージ stageId の区画の中心。区画の範囲が無ければ nil
local function chushinOf(stageId: string): Vector3?
	local stage = Stages.get(stageId)
	local bounds = if stage then KukakuService.bounds(stage.kukaku) else nil
	return if bounds then bounds.Position else nil
end

local function onStarted(info: StageService.StartInfo)
	clear()
	local teigiList = HiTsuke.listOf(info.stageId)
	if #teigiList == 0 then
		return
	end
	local chushin = chushinOf(info.stageId)
	if not chushin then
		warn(`[HiTsuke] ステージ {info.stageId} の区画の範囲が無いので、篝火を立てられない`)
		return
	end
	for _, teigi in teigiList do
		oku(teigi, chushin, false)
	end
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpHiTsuke",
		"",
		"出撃したステージの火をつける所（#702）ごとの、今倒せるか ban・火がついたか tsuita・つけた人 dare・篝火の位置（ワールド座標の "
			.. "x・y・z）・焼ける範囲 yake（真ん中の x・z と一辺 sizeX・sizeZ）・仮の所か kari・的の様子 kowasemono（DumpKowasemono と"
			.. "同じ）と、今の段 ima を JSON で返す",
		function()
			local hi = {}
			for _, item in list do
				table.insert(hi, {
					id = item.teigi.id,
					name = item.teigi.name,
					ban = DankaiService.hiBanKa(item.teigi.id),
					tsuita = item.tsuita,
					dare = item.dare,
					x = math.round(item.ichi.X),
					y = math.round(item.ichi.Y),
					z = math.round(item.ichi.Z),
					yake = {
						x = math.round(item.yake.cframe.Position.X),
						z = math.round(item.yake.cframe.Position.Z),
						sizeX = item.yake.size.X,
						sizeZ = item.yake.size.Z,
					},
					kari = item.kari,
					kowasemono = KowasemonoService.yosu(monoIdOf(item.teigi.id)),
				})
			end
			return HttpService:JSONEncode({ ima = DankaiService.imaOf(), hi = hi })
		end
	)
	DebugCommand.register(
		"TsukeruHi",
		"<所の ID> [プレイヤー名]",
		"火をつける所（#702）に、攻撃しないで火をつける（焼く・段が進むのは攻撃した時と同じ。プレイヤー名を渡すと、倒した数をその人の"
			.. "撃破に数える）。その所を条件に書いた段の番でなければ NoBan、もうついていれば Sumi を返す",
		function(id: unknown, name: unknown)
			local hi = find(id)
			if not hi then
				return `火をつける所 {tostring(id)} は出撃したステージに無い`
			end
			if hi.tsuita then
				return "Sumi"
			end
			if not DankaiService.hiBanKa(hi.teigi.id) then
				return "NoBan"
			end
			tsukeru(hi, if name == nil or name == "" then nil else DebugCommand.findPlayer(name))
			return hi.teigi.id
		end
	)
	DebugCommand.register(
		"HiTsukeKari",
		"<プレイヤー名> [距離] [済む数]",
		"火をつける所（#702）を試すために、プレイヤーの前・左・右の、距離（省くと 20）の所へ仮の篝火を 3 つ立て、今の段の条件を"
			.. "「その 3 か所に火をつける」（済む数を渡すとその数）に替える。目標の文は元の段のまま。段階の目標のあるステージの戦闘中だけ"
			.. "使え、段の条件は、ロビーへ戻るか出撃し直すと戻る。もう 1 回呼ぶと立て直す。立てた ID と、替えた段を返す",
		function(name: unknown, kyoriArg: unknown, kazuArg: unknown)
			local player = DebugCommand.findPlayer(name)
			local character = player.Character
			local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
			local stageId = StageService.getStage()
			local chushin = if stageId then chushinOf(stageId) else nil
			if not root or not root:IsA("BasePart") or not chushin then
				return "NoStage"
			end
			if not DankaiService.imaOf() or StageService.getPhase() ~= "Battle" then
				return "NoDankai"
			end
			local kyori = if kyoriArg == nil or kyoriArg == ""
				then KARI_KYORI
				else DebugCommand.toNumber(kyoriArg, "距離")
			local kazu = if kazuArg == nil or kazuArg == "" then nil else DebugCommand.toNumber(kazuArg, "済む数")
			clear(true)
			local ids: { string } = {}
			for _, kaku in { 0, 90, -90 } do
				kariBan += 1
				local muki = (root.CFrame * CFrame.Angles(0, math.rad(kaku), 0)).LookVector
				local ichi = root.Position + Vector3.new(muki.X, 0, muki.Z).Unit * kyori
				local id = `KariHi{kariBan}`
				table.insert(ids, id)
				oku({
					id = id,
					name = "仮",
					x = ichi.X - chushin.X,
					z = ichi.Z - chushin.Z,
					yake = { sizeX = KARI_YAKE, sizeZ = KARI_YAKE },
				}, chushin, true)
			end
			local dan = DankaiService.setKariJoken({ shurui = "HiTsuke", hiList = ids, kazu = kazu })
			if not dan then
				clear(true)
				return "NoDankai"
			end
			return `{table.concat(ids, ",")}:{dan}`
		end
	)
end

function HiTsukeService.start()
	registerDebugCommands()
	folderOf(workspace)
	folderOf(ReplicatedStorage)
	StageService.started:Connect(onStarted)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			clear()
		end
	end)
end

return HiTsukeService
