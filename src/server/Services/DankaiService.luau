--!strict
-- 段階の目標（#159。伊賀2「伊賀の城 炎上」の襲来 → 救出 → 脱出）を進める。表と判断は ReplicatedStorage.Shared.Dankai。
--
-- - 段階の目標の表のあるステージへ出撃したら（StageService.started）記録を作り、ロビーへ戻ったら手放す
-- - 上忍の撃破（JoninService.defeated）を覚え、間隔（Config.luau の Dankai 節の Interval）ごとに、到達の段なら出撃メンバーの
--   位置を調べて、済んだ段を進める。進めるのは戦闘のフェーズの間だけ
-- - 番の来た段の目標の指示を、台詞と同じ Remotes.PlaySerifu で出撃メンバーへ1回送る（Mokuhyo と同じ知らせの並び・効果音。
--   対象が上忍ならミニマップの丸い強調も出る）。話者は味方軍の首領の ID を借りる（会話の枠には出ない）
-- - 最後の段が済んだら、表の勝ちの理由を ShohaiService へ知らせる（同じ時に起きた負けがあれば、負けが先）
-- - 段階の目標のあるステージでは、ShohaiService がふだんの勝ち（敵軍の首領の撃破・敵軍の本陣の制圧）を外す
-- - 今の段の ID と目標の文を workspace の Attribute（DankaiIma・DankaiMokuhyo）に書く（無いステージと全部済んだ後は空）。
--   クライアント（HikeiNoticeController）は、この文を戦闘の出撃メンバーの間、知らせの並びに残して出す
--
-- 窓口
-- - DumpDankai で、今の段・覚えた撃破・済んだ段の記録・到達の段の拠点と各メンバーの距離を JSON で返す

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Mokuhyo = require(ReplicatedStorage.Shared.Mokuhyo)
local Serifu = require(ReplicatedStorage.Shared.Serifu)
local Stages = require(ReplicatedStorage.Shared.Stages)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local JoninService = require(script.Parent.JoninService)
local KyotenService = require(script.Parent.KyotenService)
local SerifuService = require(script.Parent.SerifuService)
local ShohaiService = require(script.Parent.ShohaiService)
local StageService = require(script.Parent.StageService)

local DankaiService = {}

local IMA_ATTRIBUTE = Dankai.IMA_ATTRIBUTE
local MOKUHYO_ATTRIBUTE = Dankai.MOKUHYO_ATTRIBUTE

-- この出撃の記録。段階の目標の無いステージとロビーでは nil
local state: Dankai.State? = nil
-- 済んだ段と送った目標の記録（窓口用。出撃ごとに空にする）
local kiroku: { { at: number, dekigoto: string, id: string } } = {}
-- 勝ちの理由を知らせたか（1回の出撃で1回だけ）
local shirase = false

local function publish()
	local current = state
	local dan = if current then Dankai.imaOf(current) else nil
	workspace:SetAttribute(IMA_ATTRIBUTE, if dan then dan.id else "")
	workspace:SetAttribute(MOKUHYO_ATTRIBUTE, if dan then Serifu.textOf(dan.mokuhyo) or "" else "")
end

local function nokosu(dekigoto: string, id: string)
	table.insert(kiroku, { at = os.clock(), dekigoto = dekigoto, id = id })
end

-- 出撃メンバー player の、今立っている位置（倒れているかキャラクターが無ければ nil）
local function ichiOf(player: Player): Vector3?
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil
	end
	return root.Position
end

-- 今の番が到達の段で、出撃メンバーの誰かが拠点の中心から半径の中にいるか
local function totatsu(current: Dankai.State): boolean
	local kyoten = Dankai.totatsuOf(current)
	local center = if kyoten then KyotenService.centerOf(kyoten) else nil
	if not center then
		return false
	end
	for _, member in StageService.getMembers() do
		local ichi = ichiOf(member)
		if ichi and Dankai.totatsuNai(ichi.X, ichi.Z, center.x, center.z) then
			return true
		end
	end
	return false
end

-- 済んだ段を進め、番の来た段の目標の指示を送り、全部済んだら勝ちの理由を知らせる。戦闘のフェーズの間だけ
local function hyoka()
	local current = state
	if not current or StageService.getPhase() ~= "Battle" then
		return
	end
	local kekka = Dankai.susumu(current, totatsu(current))
	for _, id in kekka.sunda do
		nokosu("Sunda", id)
		print(`[Dankai] {current.stageId} の段 {id} が済んだ`)
	end
	local tsugi = kekka.tsugi
	-- 今の段の Attribute を先に書く（クライアントは残して出す文を Attribute で決め、届いた指示が同じ文なら音だけを足す）
	if #kekka.sunda > 0 or tsugi then
		publish()
	end
	if tsugi then
		local stage = Stages.get(current.stageId)
		local washa = if stage and stage.shuryo.mikatagun then stage.shuryo.mikatagun else Dankai.taishoOf(tsugi)
		local okutta = SerifuService.play(washa, Mokuhyo.HYOJO :: any, tsugi.mokuhyo, StageService.getMembers())
		nokosu(if okutta then "Mokuhyo" else "MokuhyoShippai", tsugi.id)
	end
	if kekka.owari and not shirase then
		shirase = true
		local teigi = Dankai.get(current.stageId) :: Dankai.Teigi
		nokosu("Shori", teigi.shori)
		ShohaiService.hokoku(teigi.shori)
	end
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpDankai",
		"",
		"段階の目標（#159）の今の段・覚えた上忍の撃破・済んだ段と送った目標の記録・到達の段の拠点と各メンバーの距離を JSON で返す",
		function()
			local current = state
			if not current then
				return HttpService:JSONEncode({ stage = StageService.getStage(), dankai = false })
			end
			local dan = Dankai.imaOf(current)
			local gekiha = {}
			for id in current.gekiha do
				table.insert(gekiha, id)
			end
			table.sort(gekiha)
			local kyoten = Dankai.totatsuOf(current)
			local center = if kyoten then KyotenService.centerOf(kyoten) else nil
			local kyori = {}
			if center then
				for _, member in StageService.getMembers() do
					local ichi = ichiOf(member)
					table.insert(kyori, {
						name = member.Name,
						kyori = if ichi
							then math.round(math.sqrt((ichi.X - center.x) ^ 2 + (ichi.Z - center.z) ^ 2) * 10) / 10
							else nil,
					})
				end
			end
			local list = {}
			for _, item in kiroku do
				table.insert(list, { dekigoto = item.dekigoto, id = item.id })
			end
			return HttpService:JSONEncode({
				stage = current.stageId,
				dankai = true,
				ima = if dan then dan.id else nil,
				bango = current.ima,
				mokuhyo = if dan then Serifu.textOf(dan.mokuhyo) else nil,
				owari = Dankai.owatta(current),
				gekiha = gekiha,
				totatsuKyoten = kyoten,
				hankei = Config.Dankai.TotatsuHankei,
				kyori = kyori,
				kiroku = list,
			})
		end
	)
end

function DankaiService.start()
	registerDebugCommands()
	publish()
	StageService.started:Connect(function(info: StageService.StartInfo)
		state = Dankai.new(info.stageId)
		kiroku = {}
		shirase = false
		publish()
	end)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			state = nil
			publish()
		end
	end)
	JoninService.defeated:Connect(function(id: string)
		local current = state
		if current then
			Dankai.okiru(current, id)
			nokosu("Gekiha", id)
			hyoka()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(Config.Dankai.Interval)
			hyoka()
		end
	end)
end

return DankaiService
