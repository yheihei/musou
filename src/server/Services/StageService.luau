--!strict
-- 出撃からロビーへ戻るまでのステージの進行。フェーズの遷移は ReplicatedStorage.Shared.StagePhase が決め、
-- PartyService.setPhase で全員に知らせる。出撃の条件は SelectionRules.checkShutsugeki、区画は KukakuService から引く。
--
-- - 出撃（Remotes.Shutsugeki）はリーダーだけが、ロビーのフェーズで、ステージと出撃する全員のキャラクターを選んだ後にできる。
--   受け付けなければ SelectionRejected で本人に理由を返す
-- - 出撃すると、待機中でない全員を区画の出撃地点へ移す（出現し直す。周りは着いてから読み込む）。
--   選んだキャラクターを Player の Attribute の CharacterId に書いてから出現し直すので、能力値と見た目が切り替わる
-- - イベントシーンのフェーズでは、ステージの定義のシーンを出撃して残っているメンバーに PlayEventScene で流す
--   （待機中の人には流さない）。役者とカメラの位置は setSceneSettingProvider で登録した関数（EventSceneService）が作り、
--   シーン ID に添えて送る。シーンの長さ（EventScenes.durationOf）が過ぎるか、見ている全員がスキップを押すと次のフェーズへ進める。
--   スキップの集計は ReplicatedStorage.Shared.SkipVote が持ち、シーンを流し始めたとき、スキップを受けるたび、
--   人が抜けるたびに SkipCount を送る。
--   流すシーンが無いか定義に無ければ、すぐ次のフェーズへ進める（敗北のシーンが無ければリザルトへ直行する）
-- - 開始の会話の流し方（#87。ReplicatedStorage.Shared.KaishiKaiwa）。型が Sento の出撃（伊賀第1ステージの既定。Config.luau の
--   Kaishi 節の StageKata）は、開始のイベントシーンを流さずにすぐ戦闘のフェーズへ進め、台本の行は SenkyoSerifuService が
--   戦闘中の台詞で流す（getKaishiSento）。ほかのステージの既定（同じ節の KaiwaKata）はイベントシーンで流す。窓口の
--   SetKaishiKaiwa はどのステージの型も上書きし（Kitei で既定へ戻す）、窓口の StartEventScene はいつもシーンを流す
-- - 勝利の会話のあるステージ（Stages.luau の kachiKaiwa）の勝利は、決着の演出の中で会話を流す（計画は Ketchaku.luau。#126）。
--   フェーズは Ketchaku のままで、会話の間は同じスキップの集計（SkipCount・SkipEventScene）を使う。見ている全員が押したら
--   kaiwaTobashi を発火し、会話を飛ばした計画（Ketchaku.tobashiOf）の秒数でリザルトへ進め直す。押さなくても計画の秒数で進む。
--   会話の無い締めの台詞も、どのステージでも同じ集計で飛ばせる（Ketchaku.tobaseruKa。#635 の PM判断 2026-12-25）
-- - 戦闘のフェーズには制限時間（Config.luau の Stage 節）があり、終了予定の時刻（workspace:GetServerTimeNow の時刻）を
--   workspace の Attribute の BattleDeadline に置いてクライアントへ複製する。過ぎたら時間切れで負けにする
-- - 出撃すると、出撃するメンバーの撃破数と奥義ゲージを出撃したときの値に戻す
-- - 人数による調整に使う人数は、出撃したときのメンバーの数。途中で抜けても変えない。
--   窓口の SetPartySize で、次の出撃から使う人数を上書きできる（確認用）。ソロの初回死亡敗北が効くかは、上書きの人数でなく
--   出撃したときの実際のメンバーの数（StartInfo の count）で決める（SaishutsugekiService）
-- - 配置の構成があっても、プレースの区画に拠点の目印が無いステージへは出撃させない（準備中として断る。#179）
-- - 倒れた人の再出撃は SaishutsugekiService が行う。出撃したメンバーの出撃地点は shutsugekiCFrameOf で引く
-- - finish で勝敗と理由を受け、終了のイベントシーンの後に、出撃して残っているメンバーに StageResult を送る。
--   受け付けるのは戦闘のフェーズの間の最初の1回だけ。時間切れはここで決め、ほかの勝敗は ShohaiService が判定して呼ぶ
-- - 勝ったら、出撃して残っている全員にクリアを記録し（対象は Progress.clearTargets。抜けた人と待機中の人は入れない）、
--   新しく開放したステージを StageResult のメンバーごとに書く
-- - 勝った時は、本人の数（撃破数・討ち取った敵将・時間・受けた傷）から出撃の評価「S・A・B・C」（ReplicatedStorage.Shared.Hyoka。
--   #636）を決めて、StageResult のメンバーごとに書く。出た敵将の数は setTekishoProvider で登録した関数（JoninService）に聞く
-- - 巻物と熟練度は渡さない（#150・#151 の 2026-11-16 の PM判断）。StageResult の character・makimono・jukurendo・newlyLearned は
--   形を保ち、今のキャラクターと 0 と空を書く。特技の補正の固定（TokugiService.lock）は呼ぶが、能力値には足されない
-- - リザルトのフェーズでリーダーが Remotes.ReturnToLobby を送ると、選択を残して全員をロビーへ戻す。
--   勝って次のステージがまだなら、次を選んでおく（SelectionService.modoru。#603）
-- - 戦闘のサーバーのロビーのフェーズ（帰還に失敗して残ったとき）でリーダーが Remotes.ReturnToLobby を送ると、
--   再戦なしで公開ロビーへの帰還をやり直す（modoruKokai。#187）
-- - リザルトのフェーズでリーダーが Remotes.Retry を送ると、ステージと選択を残して全員をロビーへ戻す。
--   残した選択は SelectionService.revalidate で確かめ直す（リーダーが代わっていたらストーリーとステージを判定し直す）
-- - 出撃したメンバーが全員抜けたら、ロビーのフェーズに戻す
-- - 窓口の SetSoheiryoku が書いた総兵力の試験値（workspace の Attribute。BattleStatus.SHIKENCHI_ATTRIBUTES）は、
--   出撃とロビーへの帰還（リザルトから戻る・挑み直す・全員が抜けた）で消し、次の出撃に持ち越さない
-- - 画面上部の戦況の1段案（#182 の監査の 5 の比べる設定。帳簿の無い戦いのソロだけ1段に並べて帯を低くする）の切り替えは、
--   起動したときと窓口の SetJokyoIchidan で workspace の Attribute（BattleStatus.ICHIDAN_ATTRIBUTE）に書く。
--   既定は Config.luau の BattleStatus 節の Ichidan（切）で、窓口の上書きはテストプレイを止めれば消える
-- - 戦場の準備の合図（#352。workspace の Attribute の SentoJunbi。Anten.JUNBI_ATTRIBUTE）は、出撃のたびとロビーへ戻すときに
--   false、started を受ける処理が一通り済んだ次のフレームで true にする。クライアントの暗転（AntenClient）が明ける条件の
--   1 つに読む（戦闘中の再出撃と途中参加では元から true）。窓口の SetAntenTome on の間は true にしない（暗転が上限の秒で
--   明けるのを確かめる）。今の値は窓口の DumpAnten
-- - 出撃の幕開け（#358。ReplicatedStorage.Shared.Makuake）。出撃のたびに待ち始め、出撃して残っているメンバーの誰か 1 人の
--   画面が明けた知らせ（CameraViewService.gamenAketa。準備の合図が立っている間だけ受ける）か、出撃してからの上限の秒
--   （Config.luau の Anten 節の Jogen。別の時計と、読まれるたびの 2 つの道）で、その出撃の間 1 度だけ開く。開始の会話は
--   これを待って始める: 開始のイベントシーンはここで待ってから流し（待つ間は開始のイベントシーンのフェーズのまま、シーンを
--   流していないのでスキップは数えない）、戦闘の画面で流す開始の行は SenkyoSerifuService が makuakeMatsu で待って送り始め、
--   その前に頼まれた出撃メンバーへの台詞と目標の指示（最初の段の目標など）は SerifuService が同じ口で待って、頼まれた順に
--   送る（待つ処理は登録の順に呼ぶので、開始の行が先）。待たせるのは画面に出す会話だけで、戦闘のフェーズ・戦闘の時計・
--   敵の動き・段の進みは待たせない。1 度開いたら開いたままなので、戦闘中の再出撃と途中参加は何も待たない。画面が何で
--   隠れていたか（暗転）は、ここも待つ側も知らない。様子は窓口の DumpAnten
-- - 片付けは各サービスが started・finished・phaseChanged を受けて行う

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Anten = require(ReplicatedStorage.Shared.Anten)
local BattleStatus = require(ReplicatedStorage.Shared.BattleStatus)
local Bgm = require(ReplicatedStorage.Shared.Bgm)
local Boshu = require(ReplicatedStorage.Shared.Boshu)
local Config = require(ReplicatedStorage.Shared.Config)
local EventScenes = require(ReplicatedStorage.Shared.EventScenes)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local Hyoka = require(ReplicatedStorage.Shared.Hyoka)
local KaishiKaiwa = require(ReplicatedStorage.Shared.KaishiKaiwa)
local KawariJonin = require(ReplicatedStorage.Shared.KawariJonin)
local Makuake = require(ReplicatedStorage.Shared.Makuake)
local Mejirushi = require(ReplicatedStorage.Shared.Mejirushi)
local Progress = require(ReplicatedStorage.Shared.Progress)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local SelectionRules = require(ReplicatedStorage.Shared.SelectionRules)
local Shohai = require(ReplicatedStorage.Shared.Shohai)
local SkipVote = require(ReplicatedStorage.Shared.SkipVote)
local Saishutsugeki = require(ReplicatedStorage.Shared.Saishutsugeki)
local Ketchaku = require(ReplicatedStorage.Shared.Ketchaku)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local SentoTomari = require(script.Parent.Parent.SentoTomari)
local CameraViewService = require(script.Parent.CameraViewService)
local KukakuService = require(script.Parent.KukakuService)
local PartyService = require(script.Parent.PartyService)
local PlayerService = require(script.Parent.PlayerService)
local ProgressService = require(script.Parent.ProgressService)
local SelectionService = require(script.Parent.SelectionService)
local TokugiService = require(script.Parent.TokugiService)

-- 流しているイベントシーン
type SceneRun = {
	id: string,
	vote: SkipVote.Vote,
	-- 長さが過ぎる時刻（os.clock）
	endsAt: number,
}

-- 出撃してから戻るまでのステージ
type Session = {
	stageId: string,
	-- 出撃したメンバー（入った順）。抜けた人も残す
	members: { Player },
	-- 戦闘のフェーズを始めた時刻（os.clock）。戦闘の前は nil
	battleStartedAt: number?,
	-- 戦闘のフェーズの経過時間（秒）。決着するまでは nil
	elapsed: number?,
	-- 戦闘のフェーズの終了予定の時刻（workspace:GetServerTimeNow の時刻）。戦闘のフェーズの外では nil
	deadline: number?,
	-- 流しているイベントシーン。流していなければ nil
	scene: SceneRun?,
	-- 決着したときに作った StageResult。終了のイベントシーンの後に送る
	result: RemoteSchema.StageResult?,
	-- 今の決着の演出の計画と、リザルトへ進める待ちの番号（会話を飛ばして待ちを掛け直したら、前の待ちは何もしない）
	plan: Ketchaku.Plan?,
	ketchakuBan: number,
	-- 人数による調整に使う人数
	partySize: number,
	-- 開始のイベントシーンを流さずに、その台本の行を戦闘中の台詞で流す出撃なら、そのシーン ID（#87。KaishiKaiwa.luau）
	kaishiSento: string?,
}

-- 開始の通知で渡す中身
export type StartInfo = {
	stageId: string,
	members: { Player },
	count: number,
	-- 人数による調整に使う人数。出撃したときのメンバーの数（窓口で上書きしていればその数）
	partySize: number,
	-- 操作キャラクターに選ばれた味方の将 → 代わりに隊を率いる名前の無い上忍（KawariJonin.luau。#595）。いなければ空
	kawari: KawariJonin.Hyo,
}

local StageService = {}

-- 時間切れを確かめる間隔（秒）
local DEADLINE_CHECK_INTERVAL = 0.25

local phase: StagePhase.Phase = "Lobby"
local session: Session? = nil
-- 人数による調整に使う人数の上書き（窓口の SetPartySize）。nil ならメンバーの数を使う
local partySizeOverride: number? = nil
-- 上部の戦況の1段案（#182 の監査の 5 の比べる設定）の上書き（窓口の SetJokyoIchidan）。nil なら Config.luau の
-- BattleStatus 節の Ichidan
local ichidanOverride: boolean? = nil
-- 戦場の準備の合図（#352）。sunda は今の出撃の準備が済んだか、tome は窓口の SetAntenTome で合図を止めているか
local junbi = { sunda = false, tome = false }
-- 出撃の幕開け（#358）の状態と、開くのを待っている処理（登録の順。開いたら呼んで空にし、出撃し直すかロビーへ戻ったら
-- 呼ばずに捨てる）
local makuake = { state = Makuake.new(), machi = {} :: { () -> () } }
local rejectedRemote: RemoteEvent
local resultRemote: RemoteEvent
local playEventSceneRemote: RemoteEvent
local skipCountRemote: RemoteEvent

-- PlayEventScene に添える役者とカメラの位置を作る関数（EventSceneService が登録する）
local sceneSettingProvider: ((stageId: string, sceneId: string, members: { Player }) -> any)? = nil
-- 会話の差し込みを決める条件を作る関数（EventSceneService が登録する）
local jokenProvider: ((members: { Player }) -> EventScenes.Joken)? = nil
-- 戦場に出た敵将の数を返す関数（JoninService が登録する。#636）
local tekishoProvider: (() -> number)? = nil

local phaseChangedEvent = Instance.new("BindableEvent")
-- フェーズが変わったときに、新しいフェーズ（StagePhase.Phase）で発火する
StageService.phaseChanged = phaseChangedEvent.Event
local startedEvent = Instance.new("BindableEvent")
-- 出撃したメンバーを出撃地点へ移した後に、StartInfo で発火する
StageService.started = startedEvent.Event
local finishedEvent = Instance.new("BindableEvent")
-- 決着の演出を抜けて片付けるときに、StageResult で発火する
StageService.finished = finishedEvent.Event

local ketchakuEvent = Instance.new("BindableEvent")
-- 勝敗が決まった瞬間に、決着の演出の計画（Ketchaku.Plan）と StageResult で発火する。フェーズは Ketchaku で、戦闘の判定と AI は止まっている
StageService.ketchaku = ketchakuEvent.Event
local kaiwaTobashiEvent = Instance.new("BindableEvent")
-- 決着の演出の中の会話か締めの台詞を、見ている全員がスキップしたときに、台詞を飛ばした計画（Ketchaku.tobashiOf）で発火する
StageService.kaiwaTobashi = kaiwaTobashiEvent.Event

function StageService.getPhase(): StagePhase.Phase
	return phase
end

-- PlayEventScene に添える役者とカメラの位置を作る関数を登録する。関数は、ステージ ID・シーン ID・
-- 出撃して残っているメンバー（出撃した順）を受け取る
function StageService.setSceneSettingProvider(provider: (stageId: string, sceneId: string, members: { Player }) -> any)
	sceneSettingProvider = provider
end

-- 決着の演出の中の会話の差し込みを決める条件を作る関数を登録する。関数は出撃して残っているメンバーを受け取る
function StageService.setJokenProvider(provider: (members: { Player }) -> EventScenes.Joken)
	jokenProvider = provider
end

-- 戦場に出た敵将の数を返す関数を登録する（出撃の評価。#636）。JoninService がここを読むので、向こうから登録する
function StageService.setTekishoProvider(provider: () -> number)
	tekishoProvider = provider
end

-- 今の出撃が、開始のイベントシーンの台本の行を戦闘中の台詞で流す出撃なら、そのシーン ID（#87。流すのは
-- SenkyoSerifuService）。今の形（イベントシーンで流した・シーンの無いステージ）と、出撃していないときは nil
function StageService.getKaishiSento(): string?
	return if session then session.kaishiSento else nil
end

-- 出撃しているステージ。ロビーでは nil
function StageService.getStage(): string?
	return if session then session.stageId else nil
end

-- 出撃して、まだパーティーにいるメンバー
function StageService.getMembers(): { Player }
	local result = {}
	if session then
		for _, member in session.members do
			if member.Parent and PartyService.isMember(member.UserId) then
				table.insert(result, member)
			end
		end
	end
	return result
end

-- 戦闘のフェーズの終了予定の時刻を書き、クライアントへ複製する。nil で消す
local function setDeadline(current: Session?, deadline: number?)
	if current then
		current.deadline = deadline
	end
	workspace:SetAttribute(StagePhase.DEADLINE_ATTRIBUTE, deadline)
end

-- 窓口の SetSoheiryoku が書いた総兵力の試験値を消す。出撃とロビーへの帰還で消し、次の出撃に持ち越さない
local function clearSoheiryokuShikenchi()
	for _, name in BattleStatus.SHIKENCHI_ATTRIBUTES do
		workspace:SetAttribute(name, nil)
	end
end

-- 戦場の準備の合図を書き、クライアントへ複製する（暗転が明ける条件の 1 つ。#352）。窓口で止めている間は false のまま
local function setJunbi(sunda: boolean)
	junbi.sunda = sunda
	workspace:SetAttribute(Anten.JUNBI_ATTRIBUTE, sunda and not junbi.tome)
end

-- 出撃の幕開けの状態を替える。待っている状態から開いたら、待っていた処理を登録の順に呼ぶ（1 つが失敗しても残りを呼ぶ）
local function setMakuake(next: Makuake.State)
	local mae = makuake.state
	makuake.state = next
	if mae.dan ~= "Machi" or next.dan ~= "Aita" then
		return
	end
	print(`[Makuake] {Makuake.bun(next, os.clock())}`)
	local machi = makuake.machi
	makuake.machi = {}
	for _, fn in machi do
		task.spawn(fn)
	end
end

-- 出撃した。幕開けを待ち始め、上限の秒の別の時計を掛ける（知らせが来なくても、読む処理が無くても、必ず開く）
local function makuakeHajimeru()
	makuake.machi = {}
	local state = Makuake.hajimeru(makuake.state, os.clock())
	makuake.state = state
	task.delay(Config.Anten.Jogen, function()
		if makuake.state.ban == state.ban then
			setMakuake(Makuake.jogen(makuake.state, os.clock()))
		end
	end)
end

-- 出撃の幕開け（#358）が済んだか。出撃していない間も true。上限の秒は、読まれるたびにも見る
local function makuakeSunda(): boolean
	setMakuake(Makuake.toki(makuake.state, os.clock()))
	return Makuake.sunda(makuake.state)
end

-- 出撃の幕開け（#358）を待って fn を呼ぶ。もう済んでいれば（出撃していない間も）その場で呼ぶ。待っている間に出撃し直すか
-- ロビーへ戻ったら、fn は呼ばずに捨てる。fn は呼ばれた時に、自分の出撃がまだ続いているかを確かめる
function StageService.makuakeMatsu(fn: () -> ())
	if makuakeSunda() then
		fn()
		return
	end
	table.insert(makuake.machi, fn)
end

-- 開始の会話の行（か開始のイベントシーン）を送った。幕開けの後の最初の 1 本だけ、時刻と ID を覚える（窓口の DumpAnten）
function StageService.kaishiGyo(id: string)
	makuake.state = Makuake.gyo(makuake.state, os.clock(), id)
end

-- クライアントが、画面が明けて戦場が見えるようになったと知らせた（CameraViewService.gamenAketa）。出撃して残っている
-- メンバー（待機中でない）からの、準備の合図が立っている間の知らせだけを、出撃の幕開けとして受ける（判断は Makuake.aizu）
local function onGamenAketa(player: Player)
	local member = table.find(StageService.getMembers(), player) ~= nil and not PartyService.isWaiting(player)
	setMakuake(Makuake.aizu(makuake.state, os.clock(), {
		member = member,
		junbi = junbi.sunda and not junbi.tome,
		dare = player.Name,
	}))
end

-- 上部の戦況の1段案の切り替え。窓口の SetJokyoIchidan の上書きがあればそれ、無ければ Config.luau の BattleStatus 節の Ichidan
local function ichidanEnabled(): boolean
	if ichidanOverride ~= nil then
		return ichidanOverride
	end
	return Config.BattleStatus.Ichidan
end

-- 上部の戦況の1段案の切り替えをクライアントへ複製する（クライアントの戦況の表示がすぐ並べ直す）
local function publishIchidan()
	workspace:SetAttribute(BattleStatus.ICHIDAN_ATTRIBUTE, ichidanEnabled())
end

-- 今の出撃に上部の戦況の1段案が効くかの文（窓口の返す文に使う）。画面と同じく workspace の Attribute で決める
-- （BattleStatus.usesIchidanAn。総兵力は帳簿の値か試験値、2段目の中央の文はソロの初回死亡敗北が効いていなければ出す）
local function ichidanKikuText(): string
	if phase ~= "Battle" then
		return `戦闘のフェーズで効く。今はフェーズ {phase}`
	end
	local soheiryoku = BattleStatus.hyojiSoheiryokuOf(
		workspace:GetAttribute(BattleStatus.GUNDAN_SHIKEN_ATTRIBUTE),
		workspace:GetAttribute(BattleStatus.SOHEIRYOKU_ATTRIBUTES.Mikatagun),
		workspace:GetAttribute(BattleStatus.SOHEIRYOKU_ATTRIBUTES.Tekigun),
		workspace:GetAttribute(BattleStatus.SHIKENCHI_ATTRIBUTES.Mikatagun),
		workspace:GetAttribute(BattleStatus.SHIKENCHI_ATTRIBUTES.Tekigun)
	)
	if soheiryoku then
		return "今の出撃は総兵力を出す（帳簿か試験値）ので、今の2段のまま"
	elseif workspace:GetAttribute(Saishutsugeki.SOLO_SHIBO_ATTRIBUTE) ~= true then
		return "今の出撃は2段目の中央に兵力を出す（2人以上か、ソロの初回死亡敗北が切）ので、今の2段のまま"
	end
	return if ichidanEnabled()
		then "今の出撃は帳簿の無い戦いのソロなので、1段に並べる"
		else "今の出撃は帳簿の無い戦いのソロなので、on で1段に並べる"
end

local function transition(event: StagePhase.Event): boolean
	local next = StagePhase.next(phase, event)
	if not next then
		return false
	end
	if next ~= "Battle" then
		setDeadline(session, nil)
	end
	if event == "Shutsugeki" or next == "Lobby" then
		clearSoheiryokuShikenchi()
		-- 戦場の準備の合図を下ろす（出撃のたびと、ロビーへ戻すとき。#352）
		setJunbi(false)
	end
	-- 出撃の幕開け（#358）。出撃のたびに待ち始め、ロビーへ戻すときにやめる（待っていた処理は捨てる）
	if event == "Shutsugeki" then
		makuakeHajimeru()
	elseif next == "Lobby" then
		makuake.machi = {}
		makuake.state = Makuake.yameru(makuake.state)
	end
	if next == "Lobby" then
		-- ステージを終えたので、出撃したときに固定した特技の補正を外す
		TokugiService.unlockAll()
	end
	phase = next
	PartyService.setPhase(StagePhase.toPartyPhase(next))
	-- 戦闘のフェーズを抜けたら、見せ場で戦場を止めていても終える（#680）
	if next ~= "Battle" then
		SentoTomari.owaru()
	end
	phaseChangedEvent:Fire(next)
	return true
end

-- 出撃して、まだパーティーにいるメンバーの UserId
local function memberIds(): { number }
	local ids = {}
	for _, member in StageService.getMembers() do
		table.insert(ids, member.UserId)
	end
	return ids
end

local function sendSkipCount(run: SceneRun)
	local skipped, total = SkipVote.count(run.vote)
	for _, member in StageService.getMembers() do
		skipCountRemote:FireClient(member, skipped, total)
	end
end

-- イベントシーンのフェーズを抜けた後の処理。戦闘なら時間を測り始め、リザルトなら StageResult を送る
local function afterScene(current: Session)
	if phase == "Battle" then
		current.battleStartedAt = os.clock()
		setDeadline(current, workspace:GetServerTimeNow() + Config.Stage.TimeLimit)
	elseif phase == "Result" then
		local result = current.result
		if result then
			for _, member in StageService.getMembers() do
				resultRemote:FireClient(member, result)
			end
		end
	end
end

-- 決着の演出を終える処理（下で定義する）
local endKetchaku: (current: Session) -> ()
-- 下で定める（続けて流すシーン #415 のため、endScene から呼ぶ）
local beginScene: (current: Session, sceneId: string?) -> ()

-- 決着の演出からリザルトへ進める待ちを掛ける。掛け直したら前の待ちは何もしない
local function machiKetchaku(current: Session, seconds: number)
	current.ketchakuBan += 1
	local ban = current.ketchakuBan
	task.delay(seconds, function()
		if current.ketchakuBan == ban then
			endKetchaku(current)
		end
	end)
end

-- イベントシーンのフェーズを終えて次のフェーズへ進める。シーンを流していなければ何もしない。
-- 決着の演出の中の会話か締めの台詞なら、台詞を飛ばして勝敗の表示へ進める（フェーズは変えない）
local function endScene(current: Session)
	local run = current.scene
	if session ~= current or not run then
		return
	end
	current.scene = nil
	if phase == "Ketchaku" then
		local plan = current.plan
		if plan and Ketchaku.tobaseruKa(plan) then
			local next = Ketchaku.tobashiOf(plan)
			current.plan = next
			kaiwaTobashiEvent:Fire(next)
			machiKetchaku(current, Ketchaku.totalOf(next))
		end
		return
	end
	-- 続けて流すシーン（EventScenes の tsugi。#415）があれば、同じフェーズのまま流す（スキップの集計は流し直しで始め直す）
	local ended = EventScenes.get(run.id)
	if ended and ended.tsugi and EventScenes.get(ended.tsugi) then
		beginScene(current, ended.tsugi)
		return
	end
	if transition("SceneEnd") then
		afterScene(current)
	end
end

-- イベントシーンのフェーズを始める。流すシーンが無いか定義に無ければ、すぐ次のフェーズへ進める
function beginScene(current: Session, sceneId: string?)
	local scene = EventScenes.get(sceneId)
	if not scene then
		if sceneId then
			warn(`StageService: イベントシーン {sceneId} の定義が無いので飛ばす`)
		end
		if transition("SceneEnd") then
			afterScene(current)
		end
		return
	end
	local members = StageService.getMembers()
	local setting: any = nil
	local provider = sceneSettingProvider
	if provider then
		local ok, result = pcall(provider, current.stageId, scene.id, members)
		if ok then
			setting = result
		else
			warn(
				`StageService: イベントシーン {scene.id} の役者とカメラの位置を作れなかった: {result}`
			)
		end
	end
	-- 長さは、差し込みとアウンの生死で分かれる手順を数えた長さ（EventSceneService が決めた Joken。#184）
	local duration = EventScenes.durationOf(scene, if setting then setting.joken else nil)
	local run: SceneRun = {
		id = scene.id,
		vote = SkipVote.new(memberIds()),
		endsAt = os.clock() + duration,
	}
	current.scene = run
	for _, member in members do
		playEventSceneRemote:FireClient(member, scene.id, setting)
	end
	if phase == "StartScene" then
		StageService.kaishiGyo(scene.id)
	end
	-- 再生の始めから「スキップ 0/人数」を出させる
	sendSkipCount(run)
	task.delay(duration, function()
		if current.scene == run then
			endScene(current)
		end
	end)
end

-- イベントシーンのスキップを数える。数えたら true と、スキップした人数・全体の人数を返す。
-- 全員がスキップしたら次のフェーズへ進める。シーンを流していないときと、見ていない人・押し済みの人は数えない
function StageService.skipEventScene(player: Player): (boolean, number, number)
	local current = session
	local run = if current then current.scene else nil
	if not current or not run then
		return false, 0, 0
	end
	local counted = SkipVote.skip(run.vote, player.UserId)
	local skipped, total = SkipVote.count(run.vote)
	if counted then
		sendSkipCount(run)
		if SkipVote.isComplete(run.vote) then
			endScene(current)
		end
	end
	return counted, skipped, total
end

-- 出撃するメンバー全員がキャラクターを選んでいるか
local function membersReady(members: { Player }): boolean
	for _, member in members do
		if not SelectionService.getCharacter(member) then
			return false
		end
	end
	return true
end

-- 出撃した順番（1から）のメンバーが立つ出撃地点。地点が無ければ nil
local function chitenFor(chiten: { KukakuService.ShutsugekiChiten }, index: number): CFrame?
	local numbers = {}
	local cframes: { [number]: CFrame } = {}
	for _, point in chiten do
		table.insert(numbers, point.number)
		cframes[point.number] = point.cframe
	end
	local number = Mejirushi.shutsugekiNumberOf(index, numbers)
	return if number then cframes[number] else nil
end

-- メンバーを入った順に出撃地点へ移し、全員が出現し直すまで待つ
local function moveToShutsugekiChiten(members: { Player }, chiten: { KukakuService.ShutsugekiChiten })
	local pending = #members
	for index, member in members do
		local cframe = chitenFor(chiten, index) :: CFrame
		-- キャラクターを選んでいない人（窓口でステージを指定した出撃）は、今のキャラクターのまま出る
		local characterId = SelectionService.getCharacter(member)
		task.spawn(function()
			PlayerService.spawnAt(member, cframe, characterId)
			pending -= 1
		end)
	end
	while pending > 0 do
		task.wait()
	end
end

-- 出撃したメンバーが立つ、出撃したステージの区画の出撃地点（出撃した順で決める）。
-- ロビーのフェーズと、出撃したメンバーでない人（抜けて入り直した人を含む）と、地点が無いときは nil
function StageService.shutsugekiCFrameOf(player: Player): CFrame?
	local current = session
	local index = if current and phase ~= "Lobby" then table.find(current.members, player) else nil
	if not current or not index or not PartyService.isMember(player.UserId) then
		return nil
	end
	local stage = Stages.get(current.stageId) :: Stages.Stage
	return chitenFor(KukakuService.shutsugekiChiten(stage.kukaku), index)
end

-- 戦闘のフェーズで終了予定の時刻を過ぎていたら、時間切れで負けにする
local function checkDeadline()
	local current = session
	local deadline = if current then current.deadline else nil
	if phase == "Battle" and deadline and workspace:GetServerTimeNow() >= deadline then
		StageService.finish(false, "TimeUp")
	end
end

-- 出撃を別のサーバーへ送る受け持ち（IdoService が渡す。#187）。送ったら true を返し、このサーバーでは出撃しない。
-- koko は、送れなかったときにこのサーバーの中で出撃し直す関数
type ShutsugekiOkuri = (player: Player, members: { Player }, stageId: string, koko: () -> ()) -> boolean
-- リザルトからの帰還を別のサーバーへ送る受け持ち。送ったら true を返し、このサーバーのロビーへは戻さない
type KikanOkuri = (player: Player, members: { Player }, koko: () -> ()) -> boolean
-- 募集の組の出撃を戦闘のサーバーへ送る受け持ち（#190）。shippai は、送れなかったときに呼ぶ関数
type KumiOkuri = (player: Player, members: { Player }, stageId: string, shippai: () -> ()) -> ()
-- 出撃を断る受け持ち（IdoService が渡す。#190）。着いた戦闘のサーバーが期待メンバーを待っている間と、そろわずに中止した後に
-- 理由を返す。窓口の出撃も含めて、このサーバーの出撃のすべてに掛ける
type ShutsugekiTome = () -> SelectionRules.Reject?
local shutsugekiOkuri: ShutsugekiOkuri? = nil
local shutsugekiTome: ShutsugekiTome? = nil
local kikanOkuri: KikanOkuri? = nil
local kumiOkuri: KumiOkuri? = nil

function StageService.setShutsugekiOkuri(okuri: ShutsugekiOkuri)
	shutsugekiOkuri = okuri
end

function StageService.setShutsugekiTome(tome: ShutsugekiTome)
	shutsugekiTome = tome
end

function StageService.setKikanOkuri(okuri: KikanOkuri)
	kikanOkuri = okuri
end

function StageService.setKumiOkuri(okuri: KumiOkuri)
	kumiOkuri = okuri
end

-- ステージの場所と配置が出撃できる状態か。出撃できなければ理由を返す
local function basho(stage: Stages.Stage): SelectionRules.Reject?
	-- 灰箱の区画を作らなかったサーバー（本番）では、床が無いので断る（#159。区画を探さず、警告も出さない）
	if KukakuService.isKariNashi(stage.kukaku) then
		return "KukakuMissing"
	end
	if #KukakuService.shutsugekiChiten(stage.kukaku) == 0 then
		return "KukakuMissing"
	end
	-- 配置の構成があっても、プレースに拠点の目印が1つも無ければ、敵も拠点も無い戦場になる。準備中として断る
	-- （試験用ステージの目印はサーバーが作るので見ない。#179）
	local haichi = Haichi.get(stage.id)
	if haichi and not haichi.shikenMejirushi and KukakuService.kyotenMejirushiCount(stage.kukaku) == 0 then
		warn(
			`StageService: 区画 {stage.kukaku} に拠点の目印が無いので、{stage.id} への出撃を断った（伊賀第1ステージの仮版は tools/place/iga1_kari.luau で置く）`
		)
		return "StageNotReady"
	end
	return nil
end

-- 募集の組（#188）の出撃。ロビーのサーバーでは戦わず、組のメンバーを戦闘のサーバーへ送る。条件は主のパーティーの出撃と同じで、
-- 組のリーダーと、組の選択で確かめる。どの組にもいない人は断る。送れなかったら、リーダーに理由（IdoShippai）を返す。
-- 設定人数がそろうまで出撃できない検査（PartyService.isSoroi。#185）が有効な間は、在籍の人数が組の設定人数と同じでなければ
-- NinzuFusoku で断る（組と選択は残る。ここだけで見るので、主のパーティーの出撃と戦闘のサーバーには効かない）
local function shutsugekiKumi(player: Player, scope: number?): SelectionRules.Reject?
	if not scope then
		return "Waiting"
	end
	local members = PartyService.activePlayersOf(scope)
	local leader = PartyService.leaderOf(scope)
	local stageId = SelectionService.stageOf(player)
	local reject = SelectionRules.checkShutsugeki({
		phase = PartyService.phaseOf(scope),
		isLeader = leader == player,
		waiting = PartyService.isWaiting(player),
	}, stageId, if leader then ProgressService.getUnlocked(leader) else {}, membersReady(members))
	if reject then
		return reject
	end
	local kumi = PartyService.kumiOf(player)
	if kumi and not Boshu.ninzuSorou(PartyService.isSoroi(), #kumi.party.members, kumi.jogen) then
		return "NinzuFusoku"
	end
	local stage = Stages.get(stageId :: string) :: Stages.Stage
	reject = basho(stage)
	if reject then
		return reject
	end
	local okuru = kumiOkuri
	if not okuru or #members == 0 then
		return "IdoShippai"
	end
	okuru(player, members, stage.id, function()
		rejectedRemote:FireClient(player, "IdoShippai")
	end)
	return nil
end

-- 出撃する。受け付けたら nil、受け付けなければ拒否の理由を返す。
-- stageOverride を渡すと、選択を問わずそのステージへ出撃する（窓口の確認用）。ロビーのフェーズだけは確かめる。
-- startScene を渡すと、ステージの定義の代わりにそのシーンを開始のイベントシーンとして流す（窓口の確認用）。
-- 選択からの出撃は、別のサーバーへ送る受け持ちがあれば先に任せる（受け付けたものとして nil を返す）。koko が true なら
-- 任せずにこのサーバーの中で出撃する（着いたサーバーの出撃と、送れなかったときのやり直し）
function StageService.shutsugeki(
	player: Player,
	stageOverride: string?,
	startScene: string?,
	koko: boolean?
): SelectionRules.Reject?
	local tome = if shutsugekiTome then shutsugekiTome() else nil
	if tome then
		return tome
	end
	local scope = PartyService.scopeOf(player)
	if not stageOverride and scope ~= PartyService.MAIN then
		return shutsugekiKumi(player, scope)
	end
	local members = PartyService.getActivePlayers()
	local stageId = stageOverride or SelectionService.getStage()
	if stageOverride then
		if phase ~= "Lobby" then
			return "NotLobby"
		end
		if not Stages.isAvailable(stageOverride) then
			return "UnknownStage"
		end
	else
		local leader = PartyService.getLeader()
		local reject = SelectionRules.checkShutsugeki({
			phase = PartyService.getPhase(),
			isLeader = leader == player,
			waiting = PartyService.isWaiting(player),
		}, stageId, if leader then ProgressService.getUnlocked(leader) else {}, membersReady(members))
		if reject then
			return reject
		end
	end
	local stage = Stages.get(stageId :: string) :: Stages.Stage
	local bashoReject = basho(stage)
	if bashoReject then
		return bashoReject
	end
	local chiten = KukakuService.shutsugekiChiten(stage.kukaku)
	if not stageOverride and not koko and shutsugekiOkuri then
		local okuru = shutsugekiOkuri
		local okutta = okuru(player, members, stage.id, function()
			local reason = StageService.shutsugeki(player, nil, nil, true)
			if reason then
				rejectedRemote:FireClient(player, reason)
			end
		end)
		if okutta then
			return nil
		end
	end
	-- 開始の会話の流し方（#87）は出撃したときに、窓口の上書きとステージの既定から決める。窓口で開始のイベントシーンを指定した
	-- 出撃は、そのシーンを流す
	local startId = startScene or StagePhase.sceneIdFor(stage.eventScenes, "StartScene")
	local kaishiSento = if startScene == nil
		then KaishiKaiwa.sentoSceneOf(workspace:GetAttribute(KaishiKaiwa.KATA_ATTRIBUTE), startId, stage.id)
		else nil
	if #members == 0 then
		return "NotLobby"
	end
	-- 出撃するステージを、フェーズを変える前にクライアントへ知らせる（戦闘の曲をステージのものにする。Bgm.battleOf）
	local maeStage = workspace:GetAttribute(Bgm.STAGE_ATTRIBUTE)
	workspace:SetAttribute(Bgm.STAGE_ATTRIBUTE, stage.id)
	if not transition("Shutsugeki") then
		workspace:SetAttribute(Bgm.STAGE_ATTRIBUTE, maeStage)
		return "NotLobby"
	end
	local current: Session = {
		stageId = stage.id,
		members = members,
		battleStartedAt = nil,
		elapsed = nil,
		deadline = nil,
		scene = nil,
		result = nil,
		plan = nil,
		ketchakuBan = 0,
		partySize = partySizeOverride or #members,
		kaishiSento = kaishiSento,
	}
	session = current
	local sosa: { string } = {}
	for _, member in members do
		table.insert(sosa, SelectionService.getCharacter(member) or PlayerService.getCharacterId(member))
		PlayerService.resetForShutsugeki(member)
		-- 覚えた特技の補正を、出撃するキャラクター（選んでいなければ今のキャラクター）で固定する。
		-- 体力の最大は出現したときに当てるので、出撃地点へ出現し直させる前に固定する
		TokugiService.lock(member, SelectionService.getCharacter(member) or PlayerService.getCharacterId(member))
	end
	moveToShutsugekiChiten(members, chiten)
	if session ~= current then
		-- 移している間に全員が抜けた
		return nil
	end
	startedEvent:Fire({
		stageId = stage.id,
		members = members,
		count = #members,
		partySize = current.partySize,
		kawari = KawariJonin.hyoOf(Haichi.get(stage.id), sosa),
	} :: StartInfo)
	-- started を受ける処理（拠点・部隊・目印・区画の範囲など）が一通り済んだ次のフレームで、戦場の準備の合図を立てる（#352）
	task.delay(0, function()
		if session == current then
			setJunbi(true)
		end
	end)
	-- 戦闘の画面で流す出撃は、イベントシーンのフェーズをすぐ抜けて戦闘を始める（開始のイベントシーンの無いステージと同じ道）
	local sceneId = if kaishiSento then nil else startId
	if EventScenes.get(sceneId) then
		-- 開始のイベントシーンは、出撃の幕開け（#358）を待って流す。待つ間は開始のイベントシーンのフェーズのままで、シーンを
		-- 流していない（スキップは数えない）。待っている間に全員が抜けたら流さない
		StageService.makuakeMatsu(function()
			if session == current and phase == "StartScene" and current.scene == nil then
				beginScene(current, sceneId)
			end
		end)
	else
		beginScene(current, sceneId)
	end
	return nil
end

-- 出撃したメンバーの、決着したときの様子（抜けたか、入り直して待っているか）
local function participantsOf(current: Session): { Progress.Participant }
	local result: { Progress.Participant } = {}
	for _, member in current.members do
		local present = member.Parent ~= nil and PartyService.isMember(member.UserId)
		table.insert(result, {
			userId = member.UserId,
			sortied = true,
			left = not present,
			waiting = present and PartyService.isWaiting(member),
		})
	end
	return result
end

-- 出撃したメンバーのうち、UserId が targets にあり、まだサーバーにいる人
local function playersOf(current: Session, targets: { number }): { Player }
	local players = {}
	for _, member in current.members do
		if member.Parent and table.find(targets, member.UserId) then
			table.insert(players, member)
		end
	end
	return players
end

-- 勝ったときに、出撃して残っている全員にクリアを記録する。プレイヤーごとに新しく開放したステージと、
-- 進行を読めていなくて新しく開放したかが未確認の人を返す（ProgressService.recordClear）
local function recordClear(
	current: Session,
	participants: { Progress.Participant },
	victory: boolean
): ({ [Player]: { string } }, { [Player]: boolean })
	local players = playersOf(current, Progress.clearTargets(participants, victory))
	if #players == 0 then
		return {}, {}
	end
	return ProgressService.recordClear(players, current.stageId)
end

-- 決着の演出を終え、片付け（finished）と終了のイベントシーンへ進める。途中で全員が抜けて session が変わったら何もしない
function endKetchaku(current: Session)
	local result = current.result
	if session ~= current or phase ~= "Ketchaku" or not result then
		return
	end
	-- 決着の演出の中の会話のスキップの集計は、ここで終える
	current.scene = nil
	transition("KetchakuEnd")
	finishedEvent:Fire(result)
	local stage = Stages.get(current.stageId) :: Stages.Stage
	beginScene(current, StagePhase.sceneIdFor(stage.eventScenes, "EndScene", result.victory, result.reason))
end

-- ソロで倒れた本人のキャラクター ID（決着の表示の「<名前>戦死！」）。ソロ以外と、分からなければ nil
local function soloCharacterOf(members: { Player }): string?
	if #members ~= 1 then
		return nil
	end
	return PlayerService.getCharacterId(members[1])
end

-- 勝敗を決めて決着の演出へ進める（#126。戦闘の判定と AI はここで止まり、結果と報酬もここで固定する）。勝ったら出撃して残っている全員にクリアを記録し、
-- 勝ち負けによらず巻物を渡して熟練度を足す。
-- StageResult は決着の時点で作り、決着の演出と終了のイベントシーンの後に出撃して残っているメンバーへ送る。戦闘のフェーズでなければ false。
-- taoreta は、理由が守る人物の敗北（GoeiShibo。#159）のときの、倒れた人物のキャラクター ID（決着の表示の「<名前>が倒れた！」）
function StageService.finish(victory: boolean, reason: RemoteSchema.ResultReason, taoreta: string?): boolean
	local current = session
	if phase ~= "Battle" or not current then
		return false
	end
	local elapsed = if current.battleStartedAt then os.clock() - current.battleStartedAt else 0
	current.elapsed = elapsed
	local participants = participantsOf(current)
	local newlyUnlocked, unlockedMikakunin = recordClear(current, participants, victory)
	-- 巻物と熟練度は渡さない（#150・#151。進行の報酬はステージの開放だけ）。リザルトの欄は形を保って 0 と空を送る
	local members = StageService.getMembers()
	local result: RemoteSchema.StageResult = {
		victory = victory,
		reason = reason,
		elapsed = elapsed,
		members = {},
	}
	-- 出撃の評価（#636）に使う、全員に同じ数。制限時間は、実際に使った期限から数える（窓口の SetDeadline で替えていればその長さ）
	local kijun = Hyoka.kijunOf(current.stageId)
	local tekisho = tekishoProvider
	local deta = if tekisho then tekisho() else 0
	local deadline = current.deadline
	local seigen = if deadline
		then elapsed + math.max(deadline - workspace:GetServerTimeNow(), 0)
		else Config.Stage.TimeLimit
	for _, member in members do
		local gekihasu = member:GetAttribute("Gekihasu") :: number? or 0
		local taishosu = member:GetAttribute("Taishosu") :: number? or 0
		local hidan = member:GetAttribute("Hidan") :: number? or 0
		table.insert(result.members, {
			userId = member.UserId,
			name = member.Name,
			gekihasu = gekihasu,
			seiatsusu = member:GetAttribute("Seiatsusu") :: number? or 0,
			kyuensu = member:GetAttribute("Kyuensu") :: number? or 0,
			newlyUnlocked = newlyUnlocked[member] or {},
			unlockedMikakunin = unlockedMikakunin[member],
			character = PlayerService.getCharacterId(member),
			makimono = 0,
			jukurendo = {},
			newlyLearned = {},
			taishosu = taishosu,
			hidan = math.round(hidan),
			hyoka = if victory
				then Hyoka.inOf({
					gekihasu = gekihasu,
					elapsed = elapsed,
					seigen = seigen,
					taishosu = taishosu,
					deta = deta,
					hidan = hidan,
					saidai = PlayerService.getStats(member).MaxHealth,
				}, kijun)
				else nil,
		})
	end
	current.result = result
	transition("Finish")
	local stage = Stages.get(current.stageId) :: Stages.Stage
	local provider = jokenProvider
	local namae = if reason == "GoeiShibo" then taoreta else soloCharacterOf(members)
	local plan = Ketchaku.planOf(stage, victory, reason, namae, if provider then provider(members) else nil)
	current.plan = plan
	ketchakuEvent:Fire(plan, result)
	local daihon = plan.kaiwa or plan.serifu
	if daihon and Ketchaku.tobaseruKa(plan) then
		-- 会話と締めの台詞の間は、イベントシーンと同じスキップの集計を使う。勝敗の表示が出たら集計を終える
		local run: SceneRun = {
			id = daihon,
			vote = SkipVote.new(memberIds()),
			endsAt = os.clock() + plan.serifuSeconds,
		}
		current.scene = run
		sendSkipCount(run)
		task.delay(plan.serifuSeconds, function()
			if current.scene == run then
				current.scene = nil
			end
		end)
	end
	machiKetchaku(current, Ketchaku.totalOf(plan))
	return true
end

-- 戦闘のサーバーのロビーに残った組（帰還に失敗した後など）を、再戦なしで公開ロビーへ帰す（#187 の PM判断 2026-11-12）。
-- リザルトの帰還と同じ決まりで、リーダーが送ったときだけ受け付け、出撃するメンバー（待機中でない人）の全員を一緒に送る。
-- 送るか（戦闘のサーバーか、切符からの出撃を待つ間でないか）は帰還の受け持ち（IdoService）が決め、保存の待ちも毎回通す。
-- 送れなかったときは何も変えない（選択とフェーズはそのまま。押し直せる）。報酬と記録は足さない。
-- 着いたサーバーが出撃を中止した後は、帰還の受け持ちが受け付けない（各自が本人だけで帰る。Remotes.KobetsuKikan。#190）
function StageService.modoruKokai(player: Player): boolean
	local okuru = kikanOkuri
	if phase ~= "Lobby" or not okuru or PartyService.getLeader() ~= player then
		return false
	end
	return okuru(player, PartyService.getActivePlayers(), function() end)
end

-- 今のリザルトで勝ったステージ。負けたか、リザルトでなければ nil
local function kattaStage(): string?
	local current = session
	return if current and current.result and current.result.victory then current.stageId else nil
end

-- 戦の後の出撃前の画面で選んでおくステージ（帰還の切符に載せる。IdoService。#603）
function StageService.tsugiStage(): string?
	return SelectionService.tsugiStage(kattaStage())
end

-- リザルトからロビーへ戻る。リーダーがリザルトのフェーズで送ったときだけ受け付け、選択を残して全員をロビーへ戻す（勝ったら次の
-- ステージを選んでおく。#603）。
-- 奥義ゲージは入室したときと同じに戻す（大きい画面はロビーでも左下の枠を出すので、前の戦闘の本数が残って見えた。#144）。
-- 帰還を別のサーバーへ送る受け持ちがあれば先に任せる（戦闘のサーバーからの帰還。#187）。koko が true なら任せずに
-- このサーバーのロビーへ戻す（送れなかったときのやり直し）
function StageService.returnToLobby(player: Player, koko: boolean?): boolean
	if phase == "Lobby" and not koko then
		return StageService.modoruKokai(player)
	end
	if phase ~= "Result" or PartyService.getLeader() ~= player then
		return false
	end
	if not koko and kikanOkuri then
		local okuru = kikanOkuri
		local okutta = okuru(player, StageService.getMembers(), function()
			StageService.returnToLobby(player, true)
		end)
		if okutta then
			return true
		end
	end
	local members = StageService.getMembers()
	local katta = kattaStage()
	session = nil
	transition("ReturnToLobby")
	SelectionService.modoru(katta)
	for _, member in members do
		PlayerService.resetOugi(member)
		task.spawn(PlayerService.spawnInLobby, member)
	end
	return true
end

-- リザルトから同じステージへ挑み直すためにロビーへ戻る。リーダーがリザルトのフェーズで送ったときだけ受け付ける。
-- ステージと選択（キャラクター・秘計）は残し、今のリーダーで確かめ直す。待機中だった人は選択の無いまま合流する。
-- 奥義ゲージはロビーへ戻るときと同じく入室したときと同じに戻す
function StageService.retry(player: Player): boolean
	if phase ~= "Result" or PartyService.getLeader() ~= player then
		return false
	end
	local members = StageService.getMembers()
	session = nil
	transition("Retry")
	SelectionService.revalidate()
	for _, member in members do
		PlayerService.resetOugi(member)
		task.spawn(PlayerService.spawnInLobby, member)
	end
	return true
end

-- 出撃したメンバーが全員抜けたら、ロビーのフェーズに戻す。
-- イベントシーンの途中で抜けた人はスキップの人数から外し、残りの全員がスキップ済みなら次のフェーズへ進める
local function onPartyChanged()
	local current = session
	if not current or phase == "Lobby" then
		return
	end
	if #StageService.getMembers() == 0 then
		session = nil
		transition("Abort")
		return
	end
	local run = current.scene
	if run and SkipVote.retain(run.vote, memberIds()) then
		sendSkipCount(run)
		if SkipVote.isComplete(run.vote) then
			endScene(current)
		end
	end
end

-- Shutsugeki と ReturnToLobby は引数を持たない。届いた引数は読まない
local function onShutsugeki(player: Player)
	local reason = StageService.shutsugeki(player)
	if reason then
		rejectedRemote:FireClient(player, reason)
	end
end

local function onReturnToLobby(player: Player)
	StageService.returnToLobby(player)
end

local function onRetry(player: Player)
	StageService.retry(player)
end

-- SkipEventScene は引数を持たない。届いた引数は読まない
local function onSkipEventScene(player: Player)
	StageService.skipEventScene(player)
end

local function registerDebugCommands()
	DebugCommand.register(
		"Shutsugeki",
		"<プレイヤー名> [ステージ ID]",
		"Remotes.Shutsugeki と同じ処理で出撃する。ステージ ID を渡すと、選択を問わずそのステージへ出撃する（確認用）",
		function(name, stageId)
			local player = DebugCommand.findPlayer(name)
			if stageId ~= nil and not RemoteSchema.isId(stageId) then
				error(`ステージ ID の形が正しくない（{tostring(stageId)}）`, 0)
			end
			local reason = StageService.shutsugeki(player, stageId)
			if reason then
				return `{player.Name} の出撃を拒否した（{reason}）`
			end
			if
				stageId == nil
				and session == nil
				and phase == "Lobby"
				and PartyService.scopeOf(player) ~= PartyService.MAIN
			then
				return `{player.Name} の組の出撃を受け付け、戦闘のサーバーへ送っている（DumpIdo で読む。#190）`
			end
			if stageId == nil and session == nil and phase == "Lobby" then
				return `{player.Name} の出撃を受け付け、別のサーバーへ送っている（DumpIdo で読む。#187）`
			end
			local names = {}
			for _, member in StageService.getMembers() do
				table.insert(names, member.Name)
			end
			return `{StageService.getStage()} に出撃した（{table.concat(names, "、")}、フェーズ {phase}）`
		end
	)
	DebugCommand.register(
		"Finish",
		"<victory|defeat> [理由。勝利は "
			.. table.concat(Shohai.reasonsOf(true), "|")
			.. "、敗北は "
			.. table.concat(Shohai.reasonsOf(false), "|")
			.. "]",
		"勝敗を決めてリザルトへ進める（勝敗の判定 ShohaiService を通さない）。理由は勝敗に合うものだけ受け付け"
			.. "（勝利で時間切れなど、判定では起きない組にしない）、既定は勝利が TekigunShuryoGekiha、敗北が TimeUp",
		function(outcome, reason)
			if outcome ~= "victory" and outcome ~= "defeat" then
				error("勝敗は victory か defeat で指定する", 0)
			end
			local victory = outcome == "victory"
			local why = reason or (if victory then "TekigunShuryoGekiha" else "TimeUp")
			local reasons = Shohai.reasonsOf(victory)
			if not table.find(reasons, why) then
				local label = if victory then "勝利" else "敗北"
				error(`{label}の理由は {table.concat(reasons, "、")} のどれか（{tostring(why)}）`, 0)
			end
			if not StageService.finish(victory, why) then
				return `戦闘のフェーズでないので決着させなかった（フェーズ {phase}）`
			end
			return `{if victory then "勝利" else "敗北"}（{why}）でリザルトへ進めた`
		end
	)
	DebugCommand.register(
		"SendStageResult",
		"[ステージ ID...]",
		"リザルトのフェーズで、StageResult を出撃して残っているメンバーへ送り直す。ステージ ID を渡すと、全員の新しく開放したステージをそれに置き換える（画面の確認用。進行は変えない）",
		function(...)
			local stageIds: { string } = {}
			for _, value in { ... } do
				if not RemoteSchema.isId(value) then
					error(`ステージ ID の形が正しくない（{tostring(value)}）`, 0)
				end
				table.insert(stageIds, value :: string)
			end
			local current = session
			local result = if current then current.result else nil
			if phase ~= "Result" or not result then
				return `リザルトのフェーズでないので送らなかった（フェーズ {phase}）`
			end
			local sent = table.clone(result)
			if #stageIds > 0 then
				sent.members = {}
				for _, member in result.members do
					local copy = table.clone(member)
					copy.newlyUnlocked = stageIds
					table.insert(sent.members, copy)
				end
			end
			local members = StageService.getMembers()
			for _, member in members do
				resultRemote:FireClient(member, sent)
			end
			local unlocked = if #stageIds > 0 then table.concat(stageIds, "、") else "決着したときのまま"
			return `StageResult を {#members} 人に送り直した（新しく開放したステージ {unlocked}）`
		end
	)
	DebugCommand.register(
		"ReturnToLobby",
		"<プレイヤー名>",
		"Remotes.ReturnToLobby と同じ処理で、リザルトからロビーへ戻る。戦闘のサーバーのロビーのフェーズでは、再戦なしで公開ロビーへの帰還をやり直す（出撃前の画面の「公開ロビーへ戻る」と同じ）",
		function(name)
			local player = DebugCommand.findPlayer(name)
			local mae = phase
			if not StageService.returnToLobby(player) then
				return `{player.Name} の ReturnToLobby を受け付けなかった（リーダーが、リザルトのフェーズか、戦闘のサーバーのロビーのフェーズで送ったときだけ受け付ける。ロビーのフェーズでは、前の帰還の試行が終わった直後も受け付けない（DumpIdo の modoru）。フェーズ {phase}）`
			end
			if mae == "Lobby" then
				return "公開ロビーへの帰還を受け付けた（送っている最中なら、今の試行にまとめた）"
			end
			return "ロビーへ戻した"
		end
	)
	DebugCommand.register(
		"Retry",
		"<プレイヤー名>",
		"Remotes.Retry と同じ処理で、リザルトから同じステージへ挑み直すためにロビーへ戻る（ステージと選択を残す）",
		function(name)
			local player = DebugCommand.findPlayer(name)
			if not StageService.retry(player) then
				return `{player.Name} の Retry を受け付けなかった（リーダーがリザルトのフェーズで送ったときだけ受け付ける。フェーズ {phase}）`
			end
			return `ロビーへ戻した（ステージ {tostring(SelectionService.getStage())} と選択を残した）`
		end
	)
	DebugCommand.register(
		"StartEventScene",
		"<シーン ID> [ステージ ID]",
		"出撃するメンバー全員でステージ（既定は Test）へ出撃し、そのシーンを開始のイベントシーンとして流す（確認用）。流し始めるのは出撃の幕開け（#358。誰かの暗転が明けるか上限の秒）の後",
		function(sceneId, stageId)
			if type(sceneId) ~= "string" or not EventScenes.get(sceneId) then
				local ids = {}
				for id in EventScenes.definitions do
					table.insert(ids, id)
				end
				table.sort(ids)
				error(`シーン ID は {table.concat(ids, "、")} のどれか（{tostring(sceneId)}）`, 0)
			end
			if (EventScenes.get(sceneId) :: EventScenes.EventScene).senjo then
				error(
					`{sceneId} は決着の演出の中で戦闘画面のまま流す会話なので、戦闘のフェーズで Finish victory で流す`,
					0
				)
			end
			local id = if stageId ~= nil then stageId else "Test"
			if not RemoteSchema.isId(id) then
				error(`ステージ ID の形が正しくない（{tostring(id)}）`, 0)
			end
			local leader = PartyService.getLeader()
			if not leader then
				return "パーティーに誰もいない"
			end
			local reason = StageService.shutsugeki(leader, id, sceneId)
			if reason then
				return `{id} への出撃を拒否した（{reason}）`
			end
			return `{id} に出撃した。イベントシーン {sceneId} は出撃の幕開け（#358。DumpAnten の kaiwa）の後に流す（フェーズ {phase}）`
		end
	)
	DebugCommand.register(
		"SkipEventScene",
		"<プレイヤー名>",
		"Remotes.SkipEventScene と同じ処理で、イベントシーンのスキップを押す",
		function(name)
			local player = DebugCommand.findPlayer(name)
			local counted, skipped, total = StageService.skipEventScene(player)
			if not counted then
				return `{player.Name} のスキップを数えなかった（シーンを流していないか、見ていないか、押し済み。フェーズ {phase}）`
			end
			return `{player.Name} のスキップを数えた（{skipped}/{total}、フェーズ {phase}）`
		end
	)
	DebugCommand.register(
		"SetDeadline",
		"<残り秒数>",
		"戦闘のフェーズの残り時間を書き換える。0 にすると時間切れで負ける（確認用）",
		function(value)
			local seconds = math.max(DebugCommand.toNumber(value, "残り秒数"), 0)
			local current = session
			if phase ~= "Battle" or not current then
				return `戦闘のフェーズでないので書き換えなかった（フェーズ {phase}）`
			end
			setDeadline(current, workspace:GetServerTimeNow() + seconds)
			return `戦闘のフェーズの残り時間を {seconds} 秒にした`
		end
	)
	-- 画面上部の両軍の総兵力（#182・#119）を、帳簿（#181）の無い戦いでも確かめるための窓口。
	-- 書くのは総兵力の試験値で、帳簿の Attribute とは別の Attribute に書く（帳簿の値と混ぜない）。画面は試験値に
	-- 「試験値」の札を添える。返す文の兵力差は確かめる用（上部には出さない。#182 の PM判断 10/21）。
	-- 出撃とロビーへの帰還で消し（clearSoheiryokuShikenchi）、次の出撃に持ち越さない
	DebugCommand.register(
		"SetSoheiryoku",
		"<味方軍の総兵力|off> <敵軍の総兵力>",
		"画面上部の総兵力の表示を帳簿の無い戦いで確かめるために、総兵力の試験値を workspace の Attribute（"
			.. "SoheiryokuShikenchiMikatagun・SoheiryokuShikenchiTekigun）に書く（帳簿の値ではない。画面は「試験値」の札を添える）。"
			.. "出撃している間だけ書け、出撃とロビーへの帰還で消える（次の出撃に持ち越さない）。帳簿を使うステージでは書かない。"
			.. "off ですぐ消す",
		function(mikatagun, tekigun)
			if type(mikatagun) == "string" and string.lower(mikatagun) == "off" then
				clearSoheiryokuShikenchi()
				return "総兵力の試験値を消した（帳簿の無い戦いの表示に戻る）"
			end
			local mikata = math.max(0, math.floor(DebugCommand.toNumber(mikatagun, "味方軍の総兵力")))
			local teki = math.max(0, math.floor(DebugCommand.toNumber(tekigun, "敵軍の総兵力")))
			local current = session
			if phase == "Lobby" or not current then
				return `出撃していないので書かなかった（試験値は出撃とロビーへの帰還で消える。出撃してから打つ。フェーズ {phase}）`
			end
			local stage = Stages.get(current.stageId)
			if stage and stage.gundan then
				return `帳簿を使うステージ（{current.stageId}）なので書かなかった（画面は帳簿の値のまま。帳簿の値と試験値を混ぜない）`
			end
			local names = BattleStatus.SHIKENCHI_ATTRIBUTES
			workspace:SetAttribute(names.Mikatagun, mikata)
			workspace:SetAttribute(names.Tekigun, teki)
			local sa = BattleStatus.saText(BattleStatus.saOf({ mikatagun = mikata, tekigun = teki }))
			return `総兵力に試験値を書いた（味方軍 {mikata}・敵軍 {teki}・{sa}。帳簿の値ではない。画面に「試験値」の札を添える。出撃かロビーへの帰還で消える）`
		end
	)
	-- 画面上部の戦況の1段案（#182 の監査の 5。PM判断 10/21 11:50 の比べる設定）を、今の2段の形と切り替えて見比べる窓口。
	-- 効くのは帳簿の無い戦いのソロだけで、帳簿の有る戦いと2人以上の出撃は今の並べ方のまま（BattleStatus.usesIchidanAn）。
	-- 戦闘の間に打っても、クライアントがすぐ並べ直す。テストプレイを止めれば消える
	DebugCommand.register(
		"SetJokyoIchidan",
		"<on|off|default>",
		"画面上部の戦況を、帳簿の無い戦いのソロ（総兵力も2段目の中央の文も無い出撃）だけ、士気の名前と太いゲージと残り時間の"
			.. "1段に並べて帯を低くする案（on）と、今の2段の形（off）を切り替える。default で既定（Config.luau の BattleStatus 節の"
			.. " Ichidan）に戻す。帳簿の有る戦いと2人以上の出撃は今の並べ方のまま。枠の大きさと置き場所は変えない。"
			.. "テストプレイを止めれば消える（比べる確認用）",
		function(value)
			if value == "default" then
				ichidanOverride = nil
			elseif value == "on" or value == true or value == "true" then
				ichidanOverride = true
			elseif value == "off" or value == false or value == "false" then
				ichidanOverride = false
			else
				error(`on・off・default のどれかで指定する（{tostring(value)}）`, 0)
			end
			publishIchidan()
			local action = if ichidanOverride == nil
				then `既定（Config.luau の BattleStatus 節の Ichidan = {tostring(Config.BattleStatus.Ichidan)}）に戻した`
				elseif ichidanEnabled() then "入れた"
				else "切った"
			local form = if ichidanEnabled() then "帳簿の無い戦いのソロだけ1段" else "今の2段"
			return `上部の戦況の1段案を{action}（{form}。{ichidanKikuText()}）`
		end
	)
	DebugCommand.register(
		"SetPartySize",
		"<人数|0>",
		"次の出撃から、人数による調整（敵軍の上忍と首領の体力、兵力）に使う人数を上書きする。0 でメンバーの数に戻す（確認用）。"
			.. "ソロの初回死亡敗北が効くかは上書きの人数でなく実際の人数で決まり、効く戦いは兵力を持たない"
			.. "（1人で上書きした人数の兵力を確かめるときは、先に SetSoloShibo false）",
		function(value)
			local count = math.floor(DebugCommand.toNumber(value, "人数"))
			if count <= 0 then
				partySizeOverride = nil
				return "人数による調整に使う人数を、出撃したときのメンバーの数に戻した（次の出撃から）"
			end
			partySizeOverride = count
			return `人数による調整に使う人数を {count} にした（次の出撃から）`
		end
	)
	-- 開始の会話の流し方を、どのステージでも同じ型に上書きする（#87。試験用の入口。workspace の Attribute。既定は Config.luau の
	-- Kaishi 節で、伊賀第1ステージは Sento、ほかは Scene。出撃したときに読む。戦闘の画面で流すのは SenkyoSerifuService で、
	-- 流した行は窓口の DumpKaishiKaiwa で読む）
	DebugCommand.register(
		"SetKaishiKaiwa",
		`[{table.concat(KaishiKaiwa.kataNames, "|")}|{KaishiKaiwa.KITEI}]`,
		"開始の会話の流し方（Scene は開始のイベントシーン、Sento はイベントシーンを流さずに戦闘画面の台詞で1本ずつ）を、"
			.. `どのステージでも同じ型に上書きする。{KaishiKaiwa.KITEI} で上書きをやめてステージごとの既定へ戻す。省くと今の指定を返す`,
		function(name)
			if name == KaishiKaiwa.KITEI then
				workspace:SetAttribute(KaishiKaiwa.KATA_ATTRIBUTE, nil)
			elseif name ~= nil then
				if not table.find(KaishiKaiwa.kataNames, name) then
					local names = table.concat(KaishiKaiwa.kataNames, " か ")
					error(`{names} か {KaishiKaiwa.KITEI} で指定する（{tostring(name)}）`, 0)
				end
				workspace:SetAttribute(KaishiKaiwa.KATA_ATTRIBUTE, name)
			end
			local uwagaki = KaishiKaiwa.uwagakiOf(workspace:GetAttribute(KaishiKaiwa.KATA_ATTRIBUTE))
			local ima = if uwagaki then `{uwagaki}（窓口の上書き。どのステージも）` else "既定"
			return `開始の会話は {ima}。既定は {KaishiKaiwa.kiteiNoSetsumei()}`
				.. "（Scene は開始のイベントシーン、Sento は戦闘画面の台詞）。次の出撃から"
		end
	)
	DebugCommand.register(
		"SetAntenTome",
		"<on|off>",
		"戦場の準備の合図（workspace の Attribute の SentoJunbi。#352）を止める。on の間の出撃は合図が立たず、クライアントの暗転が上限の秒（Config.luau の Anten 節の Jogen）で明ける。画面が明けた知らせも受けないので、開始の会話も出撃してから同じ上限の秒で始まる（#358。DumpAnten が riyu=Jogen）。戦闘中の再出撃は合図が立っている間だけ暗転するので、on の間は暗転しない。off で、準備の済んだ出撃の合図をすぐ立てる。このサーバーの間だけ",
		function(value)
			if value ~= "on" and value ~= "off" then
				error(`on か off で指定する（{tostring(value)}）`, 0)
			end
			junbi.tome = value == "on"
			setJunbi(junbi.sunda)
			return `戦場の準備の合図は {if junbi.tome then "止めている" else "止めていない"}（今の値 {tostring(
				workspace:GetAttribute(Anten.JUNBI_ATTRIBUTE)
			)}）`
		end
	)
	DebugCommand.register(
		"DumpAnten",
		"",
		"戦場の準備の合図（#352）と出撃の幕開け（#358）の状態を 1 行で返す（junbi は workspace の Attribute の SentoJunbi、sunda は今の出撃の準備が済んだか、tome は SetAntenTome で止めているか、phase は今のフェーズ。kaiwa は開始の会話を待たせているか（Machi は待たせている、Aita は始めてよい、Nashi は出撃していない）、riyu は始めた理由（Aizu は出撃メンバーの画面が明けた知らせ、Jogen は上限の秒）、dare は知らせた人、ake は出撃してから知らせ（か上限）までの秒、gyo1 は出撃してから開始の会話の最初の 1 本を送るまでの秒、id はその台詞 ID かシーン ID、nokori は待たせている間の上限までの残りの秒。ロビーへ戻った後も次の出撃までは riyu から後ろを残す）。明けた理由と黒だった秒はクライアントの LocalPlayer の Attribute の AntenGamen",
		function()
			local now = os.clock()
			setMakuake(Makuake.toki(makuake.state, now))
			return string.format(
				"junbi=%s sunda=%s tome=%s phase=%s %s",
				tostring(workspace:GetAttribute(Anten.JUNBI_ATTRIBUTE)),
				tostring(junbi.sunda),
				tostring(junbi.tome),
				phase,
				Makuake.bun(makuake.state, now)
			)
		end
	)
	DebugCommand.register("DumpStage", "", "ステージの進行の状態を JSON で返す", function()
		local names = {}
		for _, member in StageService.getMembers() do
			table.insert(names, member.Name)
		end
		local current = session
		local elapsed = if current
			then current.elapsed or (if current.battleStartedAt then os.clock() - current.battleStartedAt else nil)
			else nil
		local run = if current then current.scene else nil
		local scene: { [string]: any }? = nil
		if run then
			local skipped, total = SkipVote.count(run.vote)
			scene = {
				id = run.id,
				skipped = skipped,
				total = total,
				remaining = math.max(run.endsAt - os.clock(), 0),
			}
		end
		local deadline = if current then current.deadline else nil
		local result = if current then current.result else nil
		return HttpService:JSONEncode({
			phase = phase,
			stage = StageService.getStage(),
			members = names,
			partySize = if current then current.partySize else nil,
			partySizeOverride = partySizeOverride,
			kaishiSento = if current then current.kaishiSento else nil,
			elapsed = elapsed,
			remaining = if deadline then math.max(deadline - workspace:GetServerTimeNow(), 0) else nil,
			scene = scene,
			result = if result then { victory = result.victory, reason = result.reason } else nil,
		})
	end)
end

function StageService.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	rejectedRemote = remotes:WaitForChild("SelectionRejected") :: RemoteEvent
	resultRemote = remotes:WaitForChild("StageResult") :: RemoteEvent
	playEventSceneRemote = remotes:WaitForChild("PlayEventScene") :: RemoteEvent
	skipCountRemote = remotes:WaitForChild("SkipCount") :: RemoteEvent
	local shutsugekiRemote = remotes:WaitForChild("Shutsugeki") :: RemoteEvent
	shutsugekiRemote.OnServerEvent:Connect(onShutsugeki)
	local returnRemote = remotes:WaitForChild("ReturnToLobby") :: RemoteEvent
	returnRemote.OnServerEvent:Connect(onReturnToLobby)
	local retryRemote = remotes:WaitForChild("Retry") :: RemoteEvent
	retryRemote.OnServerEvent:Connect(onRetry)
	local skipRemote = remotes:WaitForChild("SkipEventScene") :: RemoteEvent
	skipRemote.OnServerEvent:Connect(onSkipEventScene)
	PartyService.changed:Connect(onPartyChanged)
	CameraViewService.gamenAketa:Connect(onGamenAketa)
	setJunbi(false)
	publishIchidan()
	registerDebugCommands()
	task.spawn(function()
		while true do
			task.wait(DEADLINE_CHECK_INTERVAL)
			checkDeadline()
		end
	end)
end

return StageService
