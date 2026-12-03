--!strict
-- 勝敗を判定してステージを終える。勝ちと負けの条件を各サービスのシグナルで受け、
-- 同じ再開の中で起きた条件をまとめて ReplicatedStorage.Shared.Shohai で判定し、StageService.finish を1回だけ呼ぶ。
--
-- - 首領の撃破は JoninService.defeated で受ける。倒れたのが敵軍の首領なら勝ち、味方軍の首領なら負け。上忍は関わらない
-- - 本陣の制圧は KyotenService.seiatsu で受ける。制圧されたのが敵軍の本陣なら勝ち、味方軍の本陣なら負け（陥落）。
--   どちらの軍の本陣かは配置（開始時の軍）で見る。取った敵軍の本陣を取り返されても負けにしない（#232）
-- - 兵力0の状態でプレイヤーが倒れたことは SaishutsugekiService.heiryokuZero で受け、負けにする
-- - ソロの初回死亡敗北（#109 の PM判断 2026-10-20）。1人で出撃した戦いで戦闘のフェーズ中にプレイヤーが倒れたことは
--   SaishutsugekiService.soloShibo で受け、負け（SoloShibo）にする。倒れた知らせ（Humanoid.Died）の受け手より先に
--   判定が動いても、判定の時点で戦闘のフェーズに倒れて横たわっている体があれば（SaishutsugekiService.soloShiboDown）
--   同じ時に起きた負けとして入れる（倒れた後に勝ちの条件が来ても、負けを先にする）
-- - 時間切れは StageService が制限時間の処理で決める（ここを通さない）
-- - 段階の目標のあるステージ（Dankai.luau。#159。伊賀2「伊賀の城 炎上」の灰箱）では、首領の撃破と本陣の制圧を勝ちにしない
--   （襲来 → 救出 → 脱出の段を飛ばして終わらないように。判定の前に外す）。勝ちは、DankaiService が最後の段が済んだときに
--   hokoku で知らせる表の理由（脱出）だけ。負けの条件はふだんどおり。表の勝ちの理由がふだんの勝ちと同じ理由のステージ
--   （伊賀3 の敵軍の首領の撃破。#265）でも、hokoku で勝ちの知らせが届いた判定でだけ残す（最後の段の番より前に首領が
--   倒れても、その場では勝ちにしない。撃破は段が覚えているので、番が来たときに済む）
-- - 条件は戦闘のフェーズの間だけ受け付ける。受けたら溜めて、task.defer で今の再開の終わりにまとめて判定する。
--   同じ再開の中で起きた条件（同じ間隔の中で両軍の本陣が落ちたときなど）は同時とみなし、負けを優先する。
--   先に時間切れなどで決着していれば、finish は受け付けられず、先の勝敗が残る
-- - 決着した後の片付け（部隊・上忍と首領・個体・下忍の個体）は、各サービスが StageService.finished・phaseChanged で行う

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Gun = require(ReplicatedStorage.Shared.Gun)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local Shohai = require(ReplicatedStorage.Shared.Shohai)
local JoninService = require(script.Parent.JoninService)
local KyotenService = require(script.Parent.KyotenService)
local SaishutsugekiService = require(script.Parent.SaishutsugekiService)
local StageService = require(script.Parent.StageService)

local ShohaiService = {}

-- 今の再開の中で受けて、まだ判定していない条件（受けた順）
local pending: { RemoteSchema.ResultReason } = {}
-- 今の再開の終わりの判定を予約したか
local scheduled = false
-- 守る人物の敗北（GoeiShibo。#159）を知らせてきた、倒れた人物のキャラクター ID（最初の 1 人。判定のたびに消す）
local goeiTaoreta: string? = nil
-- 今の再開の中で、hokoku が勝ちの理由を受けたか（段階の目標の最後の段が済んだ知らせ。判定のたびに消す。#265）
local kachiHokoku = false

-- 溜めた条件をまとめて判定し、勝敗が決まったらステージを終える
local function judge()
	scheduled = false
	local conditions = pending
	pending = {}
	local taoreta = goeiTaoreta
	goeiTaoreta = nil
	local hokokuAri = kachiHokoku
	kachiHokoku = false
	-- ソロの初回死亡敗北。倒れた知らせがまだ届いていなくても、倒れて横たわっている体があれば負けの条件に入れる
	if not table.find(conditions, "SoloShibo") and SaishutsugekiService.soloShiboDown() then
		table.insert(conditions, "SoloShibo")
	end
	-- 段階の目標のあるステージは、ふだんの勝ちを外す（表の勝ちの理由だけを、hokoku で勝ちの知らせが届いた判定でだけ残す）
	local teigi = Dankai.get(StageService.getStage())
	if teigi then
		local nokotta = Shohai.kachiNozoku(conditions, if hokokuAri then teigi.shori else nil)
		if #nokotta < #conditions then
			print(
				`[Shohai] 段階の目標のあるステージなので、勝ちの条件を外した（受けた条件 {table.concat(
					conditions,
					"、"
				)}）`
			)
		end
		conditions = nokotta
	end
	local shohai = Shohai.judge(conditions)
	if shohai and StageService.finish(shohai.victory, shohai.reason, taoreta) then
		local headline = if shohai.victory then "勝利" else "敗北"
		print(
			`[Shohai] {headline}（{shohai.reason}）で決着した（受けた条件 {table.concat(conditions, "、")}）`
		)
	end
end

-- 条件を溜め、今の再開の終わりの判定を予約する。戦闘のフェーズの外では受け付けない
local function report(condition: RemoteSchema.ResultReason)
	if StageService.getPhase() ~= "Battle" then
		return
	end
	table.insert(pending, condition)
	if not scheduled then
		scheduled = true
		task.defer(judge)
	end
end

-- 首領が倒れたら、倒れた首領の軍で勝ちか負けの条件にする
local function onJoninDefeated(id: string)
	local jonin = JoninService.get(id)
	if jonin and jonin.shuryo then
		report(Shohai.shuryoGekihaOf(jonin.gun))
	end
end

-- 配置で本陣の拠点 id を持っていた軍（開始時の軍）。本陣でないか、出撃したステージの配置に無ければ nil
local function honjinHaichiGunOf(id: string): Gun.Gun?
	local loaded = KyotenService.getHaichi()
	if not loaded then
		return nil
	end
	for _, kyoten in loaded.kyoten do
		if kyoten.id == id then
			return if kyoten.honjin then kyoten.gun else nil
		end
	end
	return nil
end

-- 本陣が制圧されたら、配置でその本陣を持っていた軍が失った時だけ、勝ちか負けの条件にする（#232）
local function onSeiatsu(id: string, _gun: Gun.Gun, previous: Gun.Gun)
	local haichiGun = honjinHaichiGunOf(id)
	local condition = if haichiGun then Shohai.honjinSeiatsuOf(haichiGun, previous) else nil
	if condition then
		report(condition)
	end
end

local function onHeiryokuZero()
	report("HeiryokuZero")
end

local function onSoloShibo()
	report("SoloShibo")
end

-- 勝ち負けの条件を知らせる（DankaiService が、段階の目標の最後の段が済んだときの勝ちの理由を知らせる。TsuijuService が、
-- 守る人物の体力が 0 になった負け GoeiShibo を、倒れた人物のキャラクター ID を添えて知らせる。#159）。
-- ほかの条件と同じく溜めて、今の再開の終わりにまとめて判定する。戦闘のフェーズの外では受け付けない
function ShohaiService.hokoku(condition: RemoteSchema.ResultReason, characterId: string?)
	if StageService.getPhase() ~= "Battle" then
		return
	end
	if condition == "GoeiShibo" and characterId and not goeiTaoreta then
		goeiTaoreta = characterId
	end
	if Shohai.isVictory(condition) then
		kachiHokoku = true
	end
	report(condition)
end

function ShohaiService.start()
	JoninService.defeated:Connect(onJoninDefeated)
	KyotenService.seiatsu:Connect(onSeiatsu)
	SaishutsugekiService.heiryokuZero:Connect(onHeiryokuZero)
	SaishutsugekiService.soloShibo:Connect(onSoloShibo)
end

return ShohaiService
