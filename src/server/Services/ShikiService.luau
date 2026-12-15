--!strict
-- 軍全体の士気と、士気を上下させる出来事を持つ。部隊の士気は、軍全体の士気に部隊ごとの補正と近くの出来事の補正を
-- 足し、大喝で動揺している部隊は動揺の下げ幅を引いて決める。ButaiService が部隊を進める間隔ごとに、交戦の計算の前で求め直す（ButaiService.setShikiProvider）。
-- 計算は ReplicatedStorage.Shared.Shiki、上下の量・距離・時間は Config.luau の Shiki 節にある。
--
-- - 出撃（StageService.started）で軍全体の士気を開始時の値に戻し、出来事を空にする。決着とロビーのフェーズへの戻りでも戻す。
--   開始時の値は、出撃しているステージと軍から引く（Shiki.shokiOf。#235。伊賀2 の敵軍だけ 60、ほかは 50）。戻したら部隊の士気も
--   すぐ求め直させる（ButaiService.refreshShiki）ので、started を聞く順（部隊を作るのが先か後か）で部隊の値が変わらない
-- - 出来事は notify（種類・位置・得をする軍）で知らせる。戦闘のフェーズの外では受け付けない。
--   下がる側の軍の量には、軍ごとの倍率（Config.Shiki.SageBairitsu。#233）が計算の中（Shiki.sageRyo）で掛かる。ここでは掛けない。
--   上がる側の軍の量には、出撃しているステージと軍の倍率（Config.Shiki.StageAgeBairitsu。#517）が計算の中（Shiki.ageRyo）で
--   掛かる。ここではステージ（StageService.getStage）を渡すだけで、倍率は掛けない。
--   上忍の撃破は JoninService.defeated を受けてここで知らせる。秘計（#93）は各処理が notify を呼ぶ。拠点の制圧では動かさない（#550）
-- - 軍全体の士気は ReplicatedStorage.Shiki（Configuration）の Attribute の Mikatagun・Tekigun でクライアントへ複製する。
--   部隊の士気は ButaiService が部隊の Attribute の Shiki で複製する
-- - 途中で着く将（#184。伊賀1はアトザ）が戦場に着いたら、TochakuService が tochakuKobu を呼ぶ（#184 の PM判断追記 2026-11-10）。
--   その将の軍全体の士気に Config.Shiki.TochakuBairitsu を、戦闘の間に出撃ごとに1回だけ掛け、知らせ（Remotes.NotifyShiki。
--   文は ReplicatedStorage.Shared.ShikiNotice）を出撃メンバー全員に1回送る。到着を起こした上忍の撃破の士気の上下は
--   先に済んでいる（陥落は KyotenService が notify の後に制圧を知らせ、最終離脱は TochakuService が撃破の知らせを全員が受けた
--   後の順番へ送ってから着かせる）。イベントの接続の順に頼らないよう、TochakuService から直接呼ばれる

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Butai = require(ReplicatedStorage.Shared.Butai)
local Config = require(ReplicatedStorage.Shared.Config)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Shiki = require(ReplicatedStorage.Shared.Shiki)
local ShikiNotice = require(ReplicatedStorage.Shared.ShikiNotice)
local ShikiRireki = require(ReplicatedStorage.Shared.ShikiRireki)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ButaiService = require(script.Parent.ButaiService)
local JoninService = require(script.Parent.JoninService)
local StageService = require(script.Parent.StageService)

local ShikiService = {}

-- 軍全体の士気を複製する Configuration（ReplicatedStorage の下）の名前
ShikiService.STATE = "Shiki"

local gunShiki: Shiki.GunShiki = Shiki.newGun()
-- 起きた順の出来事。補正の消えたものは求め直すときに外す
local dekigotoList: { Shiki.Dekigoto } = {}
local state: Configuration
-- 途中で着いた将の鼓舞を済ませたか（出撃ごと）と、その結果と知らせを送った回数（窓口の DumpShiki 用）
local kobuJotai: Shiki.KobuJotai = Shiki.newKobu()
local kobuKiroku: Shiki.Kobu? = nil
local kobuShiraseKaisu = 0
-- 段の効果で最後に軍全体の士気を足した結果（ageru。#202。窓口の DumpShiki 用）
ShikiService.ageKiroku = nil :: Shiki.Kobu?
local noticeRemote: RemoteEvent? = nil
-- 知らせの文を書くときのプレイヤーの軍
local PLAYER_GUN: Gun.Gun = "Mikatagun"
-- 士気の上下の記録（#281。窓口の DumpShikiRireki）と、出撃の時刻（記録の秒の起点）
local rireki: ShikiRireki.Rireki = ShikiRireki.new()
local kaishiAt = os.clock()

-- 位置にいちばん近い軍 gun の部隊 ID（記録の戦線）。位置が無いか、部隊がいなければ "-"
local function sensenOf(gun: string, position: Shiki.Point?): string
	if not position then
		return "-"
	end
	local best, bestD = "-", math.huge
	for _, butai in ButaiService.list() do
		if butai.gun == gun then
			local d = (butai.position.x - position.x) ^ 2 + (butai.position.z - position.z) ^ 2
			if d < bestD then
				best, bestD = butai.id, d
			end
		end
	end
	return best
end

-- 士気が動いた量（ato − mae）を記録する。sensen は部隊 ID か、位置から近い部隊を引く
local function kiroku(kind: string, gun: string, mae: number, ato: number, sensen: string)
	ShikiRireki.add(rireki, {
		byo = math.round((os.clock() - kaishiAt) * 10) / 10,
		gun = gun,
		sensen = sensen,
		kind = kind,
		ryo = ato - mae,
	})
end

local function publishGun()
	for _, gun in Gun.list do
		state:SetAttribute(gun, gunShiki[gun])
	end
end

-- 軍全体の士気
function ShikiService.ofGun(gun: Gun.Gun): number
	return gunShiki[gun]
end

-- 部隊の今の士気。補正の消えた出来事は一覧から外す
function ShikiService.ofButai(butai: Butai.Butai): number
	local now = os.clock()
	Shiki.prune(dekigotoList, now)
	return Shiki.ofButai(gunShiki, butai, dekigotoList, now, nil, StageService.getStage())
end

-- 士気を上下させる出来事を知らせる。kind は種類、position は水平の位置、gun は得をする軍。
-- 受け付けたら true。戦闘のフェーズの外と、種類か軍が正しくないときは受け付けない
function ShikiService.notify(kind: Shiki.Kind, position: Shiki.Point, gun: Gun.Gun): boolean
	if StageService.getPhase() ~= "Battle" then
		return false
	end
	if not Shiki.isKind(kind) or not Gun.isGun(gun) then
		warn(`ShikiService: 出来事の種類 {tostring(kind)} か得をする軍 {tostring(gun)} が正しくない`)
		return false
	end
	table.insert(dekigotoList, {
		kind = kind,
		position = { x = position.x, z = position.z },
		gun = gun,
		at = os.clock(),
	})
	local mae = table.clone(gunShiki)
	Shiki.applyToGun(gunShiki, kind, gun, nil, StageService.getStage())
	for _, g in Gun.list do
		kiroku(kind, g, mae[g], gunShiki[g], sensenOf(g, position))
	end
	publishGun()
	return true
end

-- 途中で着く将が戦場に着いた（TochakuService）。軍 gun の軍全体の士気に倍率を掛け、知らせを出撃メンバー全員に送る。
-- position は着いた将の位置（知らせに載せ、受けた画面が遠ければ帯に出さない。#561。省くと位置なし）。
-- 掛けたら結果を返す。戦闘のフェーズの外と、この出撃で済ませていたら何もせず nil
function ShikiService.tochakuKobu(gun: Gun.Gun, position: Shiki.Point?): Shiki.Kobu?
	local kobu =
		Shiki.tochakuKobu(kobuJotai, gunShiki, gun, StageService.getPhase() == "Battle", nil, StageService.getStage())
	if not kobu then
		return nil
	end
	kiroku("Tochaku", kobu.gun, kobu.mae, kobu.ato, "-")
	kobuKiroku = kobu
	publishGun()
	local remote = noticeRemote
	if remote then
		local notice = ShikiNotice.ofKobu(kobu, position)
		for _, member in StageService.getMembers() do
			remote:FireClient(member, notice)
		end
		kobuShiraseKaisu += 1
	end
	return kobu
end

-- 軍 gun の軍全体の士気に ryo を足し（相手の軍は下げない）、知らせを出撃メンバー全員に送る（#202。段の効果 ShikiAgeru）。
-- 足したら結果を返す。戦闘のフェーズの外では何もせず nil。ageKiroku は最後に足した結果（窓口の DumpShiki 用）。
-- kind・position は記録（#281）の種類と位置（省くと "Ageru" と位置なし）。position は知らせにも載せ、受けた画面が遠ければ
-- 帯に出さない（#561。位置の無い段の効果は今までどおり出す）
function ShikiService.ageru(gun: Gun.Gun, ryo: number, kind: string?, position: Shiki.Point?): Shiki.Kobu?
	if StageService.getPhase() ~= "Battle" or not Gun.isGun(gun) then
		return nil
	end
	local kekka = Shiki.ageru(gunShiki, gun, ryo, nil, StageService.getStage())
	kiroku(kind or "Ageru", gun, kekka.mae, kekka.ato, sensenOf(gun, position))
	ShikiService.ageKiroku = kekka
	publishGun()
	local remote = noticeRemote
	if remote then
		local notice = ShikiNotice.ofKobu(kekka, position)
		for _, member in StageService.getMembers() do
			remote:FireClient(member, notice)
		end
	end
	return kekka
end

-- 軍 gun の軍全体の士気を ryo だけ下げる（相手の軍は上げない。#244 の攻城兵器の働き ShikiSageru）。下がる側の軍の倍率は
-- 計算の中（Shiki.sageru → sageRyo）で掛かる。知らせは送らない。下げたら、下げる前と後の値を返す。戦闘のフェーズの外では nil。
-- kind・position は記録（#281）の種類と位置（省くと "Sageru" と位置なし）
function ShikiService.sageru(gun: Gun.Gun, ryo: number, kind: string?, position: Shiki.Point?): (number?, number?)
	if StageService.getPhase() ~= "Battle" or not Gun.isGun(gun) then
		return nil, nil
	end
	local mae, ato = Shiki.sageru(gunShiki, gun, ryo)
	kiroku(kind or "Sageru", gun, mae, ato, sensenOf(gun, position))
	publishGun()
	return mae, ato
end

-- 軍全体の士気を開始時の値（出撃しているステージと軍の値。ロビーではどの軍も Initial。#235）に戻し、出来事を空にする。
-- 途中で着いた将の鼓舞の記憶も戻す。部隊の士気は軍全体の値から求めるので、もういる部隊はすぐ求め直させる
-- （ButaiService が started で部隊を先に作っていても、次の間隔を待たずに開始時の値になる）
local function reset()
	gunShiki = Shiki.newGun(nil, StageService.getStage())
	table.clear(dekigotoList)
	kobuJotai = Shiki.newKobu()
	kobuKiroku = nil
	kobuShiraseKaisu = 0
	ShikiService.ageKiroku = nil
	rireki = ShikiRireki.new()
	kaishiAt = os.clock()
	publishGun()
	ButaiService.refreshShiki()
end

-- 上忍か首領が倒れたら、倒れた位置で、倒した側の軍が得をする出来事として知らせる
local function onJoninDefeated(id: string)
	local jonin = JoninService.get(id)
	-- 幻として消えた上忍（JoninService.kesu。#159）は撃破ではないので、士気を動かさない。名前の無い役の将も動かさない（#551）
	if jonin and not JoninService.isKieta(id) and Shiki.gekihaUgokasuKa(id) then
		ShikiService.notify("JoninGekiha", jonin.position, Gun.opponentOf(jonin.gun))
	end
end

local function round(value: number): number
	return math.round(value * 10) / 10
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpShikiRireki",
		"[list の始めの番号]",
		"士気の上下の記録（#281）。軍全体と部隊の補正が実際に動いた量を、種類ごとの合計（goukei の 1 行）と、"
			.. "番号から 60 件の一覧（byo gun sensen kind ryo）で返す。今の軍全体の士気 gun も返す（確認用）",
		function(from)
			local start = if from then DebugCommand.toNumber(from, "番号") else 1
			local list = {}
			for i = start, math.min(start + 59, #rireki.list) do
				local k = rireki.list[i]
				table.insert(list, string.format("%.1f %s %s %s %+.1f", k.byo, k.gun, k.sensen, k.kind, k.ryo))
			end
			return HttpService:JSONEncode({
				n = #rireki.list,
				gun = { Mikatagun = round(gunShiki.Mikatagun), Tekigun = round(gunShiki.Tekigun) },
				goukei = {
					Mikatagun = ShikiRireki.gyoOf(rireki, "Mikatagun"),
					Tekigun = ShikiRireki.gyoOf(rireki, "Tekigun"),
				},
				list = list,
			})
		end
	)
	DebugCommand.register(
		"ShikiDekigoto",
		`<{table.concat(Shiki.kinds, "|")}> <得をする軍> <部隊 ID か x z>`,
		"士気を上下させる出来事を知らせる。位置は部隊 ID（その部隊の位置）か、ワールドの x と z で渡す（確認用）",
		function(kind, gun, first, second)
			if not Shiki.isKind(kind) then
				error(`種類は {table.concat(Shiki.kinds, "、")} のどれか（{tostring(kind)}）`, 0)
			end
			if not Gun.isGun(gun) then
				error("得をする軍は Mikatagun か Tekigun で指定する", 0)
			end
			local position: Shiki.Point
			local butai = if type(first) == "string" then ButaiService.get(first) else nil
			if butai then
				position = { x = butai.position.x, z = butai.position.z }
			else
				position = { x = DebugCommand.toNumber(first, "x"), z = DebugCommand.toNumber(second, "z") }
			end
			if not ShikiService.notify(kind, position, gun) then
				return `出来事を受け付けなかった（戦闘のフェーズだけ受け付ける。フェーズ {StageService.getPhase()}）`
			end
			local where = `({round(position.x)}, {round(position.z)})`
			local gunText = `味方軍 {round(gunShiki.Mikatagun)}、敵軍 {round(gunShiki.Tekigun)}`
			return `{kind}（得をする軍 {gun}）を {where} で知らせた。軍全体の士気は {gunText}`
		end
	)
	DebugCommand.register(
		"SetGunShiki",
		"<Mikatagun|Tekigun> <士気>",
		`軍全体の士気を書き換える（{Config.Shiki.Min}〜{Config.Shiki.Max}。確認用）`,
		function(gun, value)
			if not Gun.isGun(gun) then
				error("軍は Mikatagun か Tekigun で指定する", 0)
			end
			local shiki = math.clamp(DebugCommand.toNumber(value, "士気"), Config.Shiki.Min, Config.Shiki.Max)
			gunShiki[gun :: Gun.Gun] = shiki
			publishGun()
			return `{gun} の軍全体の士気を {shiki} にした（部隊の士気は次の間隔で求め直す）`
		end
	)
	-- 部隊の士気を下げる入口を、伏兵の奇襲・大喝を起こさずに確かめる（#233。下がる量に軍の倍率が掛かるか）
	local function butaiOf(id: unknown): Butai.Butai
		local butai = if type(id) == "string" then ButaiService.get(id) else nil
		if not butai then
			error(`部隊 {tostring(id)} がいない`, 0)
		end
		return butai :: Butai.Butai
	end
	DebugCommand.register(
		"LowerButaiShiki",
		"<部隊 ID> <量>",
		"部隊の士気を量だけずっと下げる（伏兵の奇襲と同じ入口の ButaiService.lowerShiki。実際に下がる量は、部隊の軍の倍率 "
			.. "Config.Shiki.SageBairitsu を掛けたもの。確認用）",
		function(id, value)
			local butai = butaiOf(id)
			local mae = butai.shikiHosei
			ButaiService.lowerShiki(butai.id, DebugCommand.toNumber(value, "量"))
			local shiki = round(ShikiService.ofButai(butai))
			return `{butai.id}（{butai.gun}）の部隊ごとの補正を {mae} から {butai.shikiHosei} にした。士気は {shiki}`
		end
	)
	DebugCommand.register(
		"SetButaiDoyo",
		"<部隊 ID> <量|off>",
		"部隊を動揺させる（大喝と同じ入口の ButaiService.setDoyo。動揺の間に引く量は、部隊の軍の倍率 Config.Shiki.SageBairitsu を"
			.. "掛けたもの）。off で解く。大喝の期限では解けないので、確かめたら off にする（確認用）",
		function(id, value)
			local butai = butaiOf(id)
			ButaiService.setDoyo(butai.id, if value == "off" then nil else DebugCommand.toNumber(value, "量"))
			return `{butai.id}（{butai.gun}）の動揺で引く量は {tostring(butai.doyo)}。士気は {round(
				butai.shiki
			)}`
		end
	)
	DebugCommand.register(
		"DumpShiki",
		"",
		"軍全体の士気、出撃しているステージ stage とその開始時の値 shoki、上がる量の倍率 ageBairitsu、補正の残っている出来事（経過秒数つき）、部隊ごとの"
			.. "士気を JSON で返す。tochakuKobu は途中で着いた将の"
			.. "鼓舞（#184。済ませるまで無い）で、軍 gun・掛ける前 mae・掛けた後 ato・様子 yosu・知らせの文 shirase・"
			.. "知らせを送った回数 kaisu",
		function()
			local now = os.clock()
			Shiki.prune(dekigotoList, now)
			local dekigoto = {}
			for _, item in dekigotoList do
				table.insert(dekigoto, {
					kind = item.kind,
					gun = item.gun,
					position = { round(item.position.x), round(item.position.z) },
					elapsed = round(now - item.at),
				})
			end
			local stageId = StageService.getStage()
			local butai = {}
			for _, item in ButaiService.list() do
				table.insert(butai, {
					id = item.id,
					gun = item.gun,
					shiki = round(Shiki.ofButai(gunShiki, item, dekigotoList, now, nil, stageId)),
					shikiHosei = item.shikiHosei,
					doyo = item.doyo,
				})
			end
			return HttpService:JSONEncode({
				gun = { Mikatagun = round(gunShiki.Mikatagun), Tekigun = round(gunShiki.Tekigun) },
				-- 出撃しているステージと、その開始時の値（#235）
				stage = stageId,
				shoki = {
					Mikatagun = Shiki.shokiOf(stageId, "Mikatagun"),
					Tekigun = Shiki.shokiOf(stageId, "Tekigun"),
				},
				-- 士気が上がる量に掛ける倍率（#517）
				ageBairitsu = {
					Mikatagun = Shiki.ageBairitsuOf(stageId, "Mikatagun"),
					Tekigun = Shiki.ageBairitsuOf(stageId, "Tekigun"),
				},
				dekigoto = dekigoto,
				butai = butai,
				tochakuKobu = if kobuKiroku
					then {
						gun = kobuKiroku.gun,
						mae = round(kobuKiroku.mae),
						ato = round(kobuKiroku.ato),
						yosu = kobuKiroku.yosu,
						shirase = ShikiNotice.titleOf(ShikiNotice.ofKobu(kobuKiroku), PLAYER_GUN),
						kaisu = kobuShiraseKaisu,
					}
					else nil,
				-- 段の効果で最後に軍全体の士気を足した結果（#202）
				age = if ShikiService.ageKiroku
					then {
						gun = ShikiService.ageKiroku.gun,
						mae = round(ShikiService.ageKiroku.mae),
						ato = round(ShikiService.ageKiroku.ato),
						yosu = ShikiService.ageKiroku.yosu,
					}
					else nil,
			})
		end
	)
end

function ShikiService.start()
	local created = Instance.new("Configuration")
	created.Name = ShikiService.STATE
	created.Parent = ReplicatedStorage
	state = created
	publishGun()
	noticeRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("NotifyShiki") :: RemoteEvent

	ButaiService.setShikiProvider(ShikiService.ofButai)
	-- 部隊ごとの士気の補正（奇襲・上忍を失う・動揺）の動きも記録する（#281）
	ButaiService.setShikiKirokuHook(function(butai, kind, ryo)
		kiroku(kind, butai.gun, 0, ryo, butai.id)
	end)
	-- 率いる部隊の無い単騎の上忍（#181）は、軍全体の士気で戦う
	JoninService.setShikiProvider(ShikiService.ofGun)
	JoninService.defeated:Connect(onJoninDefeated)
	StageService.started:Connect(reset)
	StageService.finished:Connect(reset)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			reset()
		end
	end)
	registerDebugCommands()
end

return ShikiService
