--!strict
-- 戦況の台詞。戦闘のフェーズの間、戦況の変化を ReplicatedStorage.Shared.SenkyoSerifu の Henka にして、
-- 出撃したステージの発火の表から台詞を選び、SerifuService.play で出撃メンバーの画面の端に出す。
-- どの台詞を出すか（1回のステージで1回だけ、差し込みはそのキャラクターで出撃した人がいるときだけ）は SenkyoSerifu が決め、
-- 数値は Config.luau の SenkyoSerifu 節にある。台詞の文は ReplicatedStorage.Shared.Serifu にある。
--
-- 変化の拾い方
-- - Kaishi は戦闘のフェーズに入ったとき（StageService.phaseChanged）
--   - 開始の会話を戦闘の画面で流す出撃（#87。伊賀第1ステージの既定と、窓口の SetKaishiKaiwa Sento。StageService.getKaishiSento）では、Kaishi を
--     すぐには拾わず、開始のイベントシーンの台本の行を計画（ReplicatedStorage.Shared.KaishiKaiwa の planOf）の時刻に合わせて
--     1本ずつ送り、最後の行を出しきった後に Kaishi の行を続ける。戦闘のフェーズを抜けるか出撃し直したら、残りは送らない
--     （出撃の番号 kaishiBan で見分ける）。窓口で止めている間の行は送らずに飛ばす
--   - どちらの形も、開始の行を送り始めるのは出撃の幕開け（#358。StageService.makuakeMatsu。出撃メンバーの誰かの画面が
--     戦場を映し始めたか、上限の秒）を待ってから。戦闘のフェーズはその前に始まっていて、待つ間は Kaishi の段階が済んで
--     いないので、到着の台詞・目標・kaishiGo の行は今までどおり開始の行の後へ回る。待つ間に発火したほかの台詞と最初の
--     段の目標は、SerifuService が同じ合図を待って頼まれた順に送る（ここの待ちが先に登録されるので、開始の行の後）。
--     もう幕開けが済んでいれば（開始のイベントシーンを見た後など）待たない。待っている間に戦闘のフェーズを抜けたら流さない
-- - Seiatsu は KyotenService.seiatsu（拠点 ID を添える。表の行は kyoten で拠点を絞れる）、Dankai は DankaiService.sunda
--   （段階の目標の段が済んで効果を起こした後。#159 の PM判断 2026-11-20。同じ制圧で済んだ段の行が、制圧の行の後ろに並ぶよう
--   次の順番へ送る。最後の段はすぐ決着に入るので、送る前に戦闘のフェーズを抜けて出ない。締めは Ketchaku.luau の stageShime）。
--   DankaiService は GundanService を通してこのサービスを読むので、start の中で読む（上で読むと循環する）
-- - TaikyuHanbun は耐久を書き換える前（KyotenService.addTaikyuListener）。
--   拠点の担当の上忍（shubi）は、出撃したステージの配置で、その拠点から始まる部隊を率いる上忍
-- - Koritsu は兵站線を求め直したとき（HeitansenService.changed）に、新しく孤立した拠点ごとに拾う。孤立として扱わないステージ
--   （Stages.luau の koritsuNashi。#212）では拾わない（HeitansenService.koritsuShirase）
-- - Hikei は HikeiService.activated（上忍と首領が使ったときだけ）、Kishu は FukuheiService.kishu（上忍と首領の伏兵だけ）
-- - Gekiha は JoninService.defeated（by は倒したプレイヤーが使っているキャラクター）、
--   Shutsugen は JoninService.kotaiChanged、TairyokuHanbun は JoninService.healthChanged と、付いてくる人物の
--   TsuijuService.tairyokuKawatta（#199。変化の hito に人物を入れる）
-- - Soguu（遭遇。#184 の PM判断（4））は見回りで拾う。個体として出ている将から、いちばん近い出撃メンバーまでの水平の距離を
--   渡す（SoguuKyori 以内で合う。着いただけ・個体が出ただけでは拾わない。出した台詞はこのステージで1回だけなので、再接近・
--   個体の出直し・複数人の同時の接近で重ならない）
--   - 強さの組の行（発火の表の tsuyosa。#232 の本人の依頼 2026-12-01 の、追手の将に近づいた時のハヤテの一言）は、その組で
--     出ている将（JoninService の上忍の今の組。配置の部隊の組か、無限の追手が出し直した回の組）の個体を全部見て、変化に
--     将と組を入れる。繰り返し出す行（kurikaeshi）は、選んだ後に ReplicatedStorage.Shared.KurikaeshiSerifu で絞る（将の
--     1 回の出撃につき 1 回・前に出してから KurikaeshiMachi 秒は出さない）。将が倒れたら（幻として消えた・退いたも同じ。
--     JoninService.defeated）その将の 1 回を戻す。ステージ ID・人物 ID では分けない
-- - Saigo は GundanService の yosuChanged（最終離脱。倒れた本人の台詞の後に、それを受ける台詞を並べる）、Tochaku は TochakuService.tochaku
-- - どの変化にも最終離脱した上忍（TochakuService.taijoOf）を添える（zaisen と taijo の判断。#184）
-- - どの変化にも、台詞を選ぶときの拠点の持ち主（KyotenService.list の拠点ごとの軍）を添える（kyotenGun の判断。#159 の
--   PM判断「救出の呼びかけは今の進みに合わせる」。段が済んだ行は次の順番で選ぶので、そのときの持ち主で決まる）
-- - どの変化にも、台詞を選ぶときの付いてくる人物の状態（TsuijuService.jotaiOf。人物ごとに付いたか）を添える（tsuiju の
--   判断。#159 の PM判断 2026-11-20 11:45。救出の呼びかけは、今の持ち主だけで決めず、付いてくる人物と同じ状態で決める）。
--   段が済んだ行は次の順番で選ぶので、同じ段で付く人物（令と結）も、先の制圧で付いた人物（餡音と紫苑）も、付いた後の
--   状態で決まる。TsuijuService は DankaiService・GundanService を通してこのサービスを読むので、start の中で読む
-- - 目標の指示（#184 の PM判断 2026-11-11。MokuhyoService）には、開始の行を送り終えた後に、その段階が済んだことを知らせる
--   （sunda。窓口で台詞を止めている間も知らせる）。目標ごとの先に済ませる段階がそろうまで待たせるのは
--   MokuhyoService（PM判断 2026-11-12）。戦闘のフェーズを抜けたら、まだ送っていない目標を破棄させる（kecchaku）
-- - 到着の台詞（Tochaku の分岐の行とハヤテの共通の行）は、着いた時に選んで出したことにし（アウンが在戦か最終離脱かの分岐を
--   その時に確定する）、送るのは MokuhyoService に任せる（tochaku。開始の会話の途中なら、開始の行を送り終えるまで待たせて
--   1度だけ送り、その後に着いた将への目標を送る。PM判断 2026-11-12 の続き）。窓口で台詞を止めている間に着いたら、行は
--   選ばずに到着だけ知らせる
-- - 最終離脱の台詞（倒れた本人の言葉と、それを受ける Saigo の行。アウンは B12 とハヤテの B28）も、確定した時に選んで
--   出したことにし、送るのは MokuhyoService に任せる（ridatsu。開始の会話の途中なら、開始の行を送り終えるまで待たせて、
--   到着の台詞と起きた順のまま送る。PM判断 2026-11-12 17:48）。退場・途中で着く将の到着・目標の破棄は待たせない。
--   一時退避の台詞は今までどおりその場で送る
-- - 発火の表の kaishiGo の印のある行（人物紹介・交戦会話。伊賀1の B25・B26）は、開始の段階が済む前に発火したら、出した
--   ことにして、送るのを MokuhyoService に任せる（mawasu。開始の行を送り終えるまで待たせ、待っている間に前提の将が最終離脱
--   したら破棄する。#184 の PM判断 2026-11-13 09:42）。印の無い行（門前の危機・瞳術の警告など）と討ち取りは待たせない。
--   開始の段階が済んだ後と、開始の行の無い出撃（戦闘のフェーズの始まりで済む）は、今までどおりその場で送る
-- - Sekkin・Oshi・Nokori・Heiryoku は、CheckInterval 秒ごとに戦場を見回って拾う
--   - Sekkin は、まだ出していない接近の台詞があるときだけ、拠点ごとに、相手の軍の部隊（潜んでいる伏兵部隊を除く）が
--     中心から SekkinRange 以内にいれば拾う。出した接近の台詞は、同じ条件が SekkinTokeTime 秒続けて成り立たなくなったら
--     危機が解けたとして workspace の Attribute（SerifuMujun.TOKETA_ATTRIBUTE）に書く（クライアントが、待っている古い危機の
--     行を出さずに捨てる。#184 の PM判断 2026-11-13。出撃の始まりで消す）
--   - Oshi は、まだ出していない台詞があるときだけ、上忍が率いる交戦中の部隊ごとに、交戦を始めてからの交戦の損害を
--     相手の部隊と比べて拾う
--   - Nokori は残り時間（workspace の BattleDeadline）、Heiryoku は兵力（SaishutsugekiService）の、前に見たときからの変化
-- - 差し込みの判断に使う出撃したキャラクターは、台詞を選ぶときの出撃メンバーのキャラクター（PlayerService.getCharacterId）
-- - 戦闘のフェーズを抜けたら、出した台詞の記録と見回りの前の値を空にする
-- - ステージで黙らせる人物（Stages.luau の mugon。今は置いたステージが無い。伊賀2 の新しい配置の咲耶・狐白は #229 の
--   PM判断 2026-12-01 で外した。仕組みは残す）は、倒れた本人の一時退避・
--   最終離脱の台詞を選ばない（yosuChanged。最終離脱の進行 TochakuService.taijo・MokuhyoService.taijo・ridatsu と、それを受ける
--   Saigo の行は今までどおり）。台詞を送らないので、クライアントの退避の知らせは会話にはゆずらない（Dankai.taihiYuzuruOf・
--   taihiMotsuOf は、その上忍の退避の台詞が出ているか待っている間だけゆずる。タッチの配置で待つ間に、後の知らせで並びが
--   埋まれば出ないのは今までどおり。Dankai.taihiOsareOf）
-- - 倒れた上忍本人の台詞は発火の表を使わず、軍団の帳簿の様子の移りで GundanService が yosuChanged を呼ぶ（#125 の PM判断
--   2026-11-05 21:22。一時退避と最終離脱の文の選び方は ReplicatedStorage.Shared.TaihiSerifu）。HP0 の知らせを直接見ないので、
--   重なった知らせ・再起・個体のモデルの消失では出ない。撃破数・士気・報酬には触らない。送るのは戦闘のフェーズの間だけで待たない
-- - 直接の最終撃破で討ち取りの台詞が出る撃破（#125 の PM判断 2026-11-05 22:59）。GundanService が最終撃破の確定で
--   uchitoriKakutei を呼び、Uchitori.habuku が省くと決めたら上忍に印を付ける。まとめる単位は JoninService.defeated の1回の
--   知らせで、onDefeated が次の順番へ送った同じ上忍の Gekiha が印を取り、合った台詞（Gekiha と差し込み）を出さずに出したことにする
--   （SenkyoSerifu.dasu。後の撃破でも出ない）。画面は倒れた本人の最終離脱 → 討ち取りの2本になる
--
-- 窓口
-- - SetSenkyoSerifu で止める・再開する（確認用。止めている間に起きた変化の台詞は出さない）
-- - LogSenkyoSerifu で、拾った変化と出した台詞を出力に出す（見回りで拾う変化と、耐久と体力の半分は台詞を出したときだけ）
-- - DumpSenkyoSerifu で、出撃したステージの発火の表と出したか、見回りの前の値を JSON で返す
-- - ResetSenkyoSerifu で、出した台詞の記録を空にする（同じ台詞をもう一度確かめる用。倒れた本人の台詞の記憶も空にする）
-- - DumpTaihiSerifu で、倒れた本人の台詞の記憶と最近出した台詞、最近省いた Gekiha の台詞を JSON で返す
-- - DumpKaishiKaiwa で、今の出撃の開始の会話の型と、戦闘のフェーズで送った開始の行の「台詞 ID@戦闘の開始からの秒」を JSON で返す

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Butai = require(ReplicatedStorage.Shared.Butai)
local Config = require(ReplicatedStorage.Shared.Config)
local Gun = require(ReplicatedStorage.Shared.Gun)
local GundanNotice = require(ReplicatedStorage.Shared.GundanNotice)
local KaishiKaiwa = require(ReplicatedStorage.Shared.KaishiKaiwa)
local KurikaeshiSerifu = require(ReplicatedStorage.Shared.KurikaeshiSerifu)
local Kyoten = require(ReplicatedStorage.Shared.Kyoten)
local Mokuhyo = require(ReplicatedStorage.Shared.Mokuhyo)
local SenkyoSerifu = require(ReplicatedStorage.Shared.SenkyoSerifu)
local Serifu = require(ReplicatedStorage.Shared.Serifu)
local SerifuMujun = require(ReplicatedStorage.Shared.SerifuMujun)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local TaihiSerifu = require(ReplicatedStorage.Shared.TaihiSerifu)
local Uchitori = require(ReplicatedStorage.Shared.Uchitori)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local SentoTomari = require(script.Parent.Parent.SentoTomari)
local ButaiService = require(script.Parent.ButaiService)
local FukuheiService = require(script.Parent.FukuheiService)
local HeitansenService = require(script.Parent.HeitansenService)
local HikeiService = require(script.Parent.HikeiService)
local JoninService = require(script.Parent.JoninService)
local KyotenService = require(script.Parent.KyotenService)
local MokuhyoService = require(script.Parent.MokuhyoService)
local PlayerService = require(script.Parent.PlayerService)
local SaishutsugekiService = require(script.Parent.SaishutsugekiService)
local SerifuService = require(script.Parent.SerifuService)
local StageService = require(script.Parent.StageService)
local TochakuService = require(script.Parent.TochakuService)

local SenkyoSerifuService = {}

-- 窓口で止めていないか
local enabled = true
-- 拾った変化と出した台詞を出力に出すか（窓口の LogSenkyoSerifu）
local logEnabled = false
-- 戦闘のフェーズの間か
local active = false
-- 出撃したステージ ID と、その発火の表
local stageId: string? = nil
local entries: { SenkyoSerifu.Entry } = {}
-- このステージで出した台詞 ID
local played: { [string]: boolean } = {}
-- 繰り返し出す行（発火の表の kurikaeshi。#232）の、出した時刻と、今の出撃でもう出した将（1 回の出撃の間）
local kurikaeshi: KurikaeshiSerifu.State = KurikaeshiSerifu.new()
-- 拠点 ID から引く、配置でその拠点から始まる部隊を率いる上忍のキャラクター ID
local shubiOf: { [string]: { string } } = {}
-- 孤立している拠点 ID（新しく孤立した拠点だけを拾うため）
local koritsu: { [string]: boolean } = {}
-- 見回りで前に見た残り時間（秒）と兵力
local lastRemaining: number? = nil
local lastHeiryoku: number? = nil
-- 倒れた上忍本人の台詞の記憶（1回の出撃の間）と、最近出した台詞（窓口用。新しいものを残す）
local taihi: TaihiSerifu.State = TaihiSerifu.new()
-- 出した危機の行（接近）の見回りの記録。解けた行は workspace の Attribute（SerifuMujun.TOKETA_ATTRIBUTE）に書き、クライアントが
-- 待っている古い危機の行を捨てる（#184 の PM判断 2026-11-13）
local kiki: SerifuMujun.KikiState = SerifuMujun.newKiki()
-- 送った後に将が倒れた登場の台詞（#560）。workspace の Attribute（SerifuMujun.TAORETA_ATTRIBUTE）に書き、クライアントが
-- 待っている行を捨てる
local taoreta: { [string]: boolean } = {}

local function taoretaWoKesu()
	table.clear(taoreta)
	workspace:SetAttribute(SerifuMujun.TAORETA_ATTRIBUTE, nil)
end
local taihiKiroku: { { at: number, jonin: string, mae: string, ima: string, id: string } } = {}
local TAIHI_KIROKU_MAX = 20
local taihiRandom = Random.new()
-- 直接の最終撃破で討ち取りの台詞が出たので、同じ撃破の Gekiha の台詞を省く上忍（次の順番の Gekiha が取る）と、最近省いた台詞（窓口用）
local habukuJonin: { [string]: boolean } = {}
local habuitaKiroku: { { at: number, jonin: string, ids: { string } } } = {}
-- 開始の会話（#87）。戦闘のフェーズに入るたび・抜けるたびに進む出撃の番号（古い出撃の予約を流さない）、今の出撃の型と
-- 戦闘のフェーズで流すシーン、戦闘のフェーズを始めた時刻（os.clock）、計画と送った行の「台詞 ID@秒」（窓口用。次の戦闘の
-- フェーズまで残す）
local kaishiBan = 0
local kaishiKata = "Scene"
local kaishiScene: string? = nil
local kaishiHajime: number? = nil
local kaishiKeikaku: { string } = {}
local kaishiNagashita: { string } = {}
-- 戦闘のフェーズを始めてから、開始の行を送り始めるまでに出撃の幕開け（#358）を待った秒（窓口用。まだ待っている間は nil）
local kaishiOkure: number? = nil
-- 戦闘のフェーズを始めてから、出撃メンバーの体力が最初に減った秒とその人（窓口用。敵の攻撃が届き始める目安）と、その見張り
local kaishiHidame: { at: number, player: string }? = nil
local hidameConnections: { RBXScriptConnection } = {}

-- 味方軍の拠点への接近の台詞（伊賀1は門前の B41・B42）を最後に送った時刻（os.clock）。この出撃で送っていなければ nil。
-- 拠点の危機の案内（KyotenKikiService）が、台詞と重ねないために引く（#134 の PM判断 2026-11-15 11:45）
local mikataSekkinAt: number? = nil

local function log(message: string)
	if logEnabled then
		print(`[SenkyoSerifu] {message}`)
	end
end

-- 変化を短い文にする（記録用）
local function describe(henka: SenkyoSerifu.Henka): string
	local parts = {}
	for _, key in
		{
			"gun",
			"honjin",
			"jonin",
			"shuryo",
			"butaiJonin",
			"hikei",
			"by",
			"kyoten",
			"dan",
			"kyori",
			"songai",
			"aiteSongai",
			"before",
			"after",
			"max",
		}
	do
		local value = (henka :: any)[key]
		if value ~= nil then
			if type(value) == "number" then
				value = math.round(value * 10) / 10
			end
			table.insert(parts, `{key} {tostring(value)}`)
		end
	end
	local shubi = henka.shubi
	if shubi and #shubi > 0 then
		table.insert(parts, `shubi {table.concat(shubi, "・")}`)
	end
	if #parts == 0 then
		return henka.kikkake
	end
	return `{henka.kikkake}（{table.concat(parts, "、")}）`
end

-- 出撃メンバーが使っているキャラクター ID
local function sortiedCharacters(members: { Player }): { [string]: boolean }
	local result: { [string]: boolean } = {}
	for _, member in members do
		result[PlayerService.getCharacterId(member)] = true
	end
	return result
end

-- 秒を小数 1 桁に丸める
local function maru(byo: number): number
	return math.round(byo * 10) / 10
end

-- 開始の行を送ったことを、戦闘のフェーズの開始からの秒とともに残す。最初の 1 本は StageService にも知らせる
-- （窓口の DumpAnten の gyo1。#358）
local function kaishiKiroku(id: string)
	local hajime = kaishiHajime
	if hajime then
		table.insert(kaishiNagashita, `{id}@{string.format("%.1f", os.clock() - hajime)}`)
	end
	StageService.kaishiGyo(id)
end

local function hidameWoYameru()
	for _, connection in hidameConnections do
		connection:Disconnect()
	end
	table.clear(hidameConnections)
end

-- 出撃メンバーの体力が最初に減った時刻を見張る（今の体だけ。最初の1回を残したらやめる）。出現した直後に体力の上限を当てて
-- 体力が上限まで下がる分は数えない（プレイヤーの被ダメージは DamageService.damage が Humanoid の Health を減らす）
local function hidameWoMiharu(members: { Player })
	hidameWoYameru()
	kaishiHidame = nil
	for _, member in members do
		local character = member.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		if not humanoid then
			continue
		end
		local mae = humanoid.Health
		table.insert(
			hidameConnections,
			humanoid.HealthChanged:Connect(function(health: number)
				local hajime = kaishiHajime
				if health < mae and health < humanoid.MaxHealth and hajime and not kaishiHidame then
					kaishiHidame = { at = os.clock() - hajime, player = member.Name }
					hidameWoYameru()
				end
				mae = health
			end)
		)
	end
end

-- 拠点 ID から引く、今その拠点を持っている軍（変化に添える。表の行の kyotenGun の判断に使う）
local function kyotenGunOf(): { [string]: Gun.Gun }
	local result: { [string]: Gun.Gun } = {}
	for _, kyoten in KyotenService.list() do
		result[kyoten.id] = kyoten.gun
	end
	return result
end

-- 付いてくる人物の状態を読む関数（TsuijuService.jotaiOf。start で置く。上で読むと循環する）
local tsuijuJotaiOf: (() -> { [string]: boolean })? = nil
-- 付いてくる人物の体を読む関数（TsuijuService.modelOf。start で置く）
local tsuijuModelOf: ((characterId: string) -> Model?)? = nil

-- キャラクター ID から引く、付いてくる人物が付いたか（変化に添える。表の行の tsuiju の判断に使う）。start の前は nil
local function tsuijuOf(): { [string]: boolean }?
	local yomu = tsuijuJotaiOf
	return if yomu then yomu() else nil
end

-- 変化に合う台詞を出す。patrol は見回りで拾った変化と、耐久と体力が変わるたびに拾う変化（台詞を出さなければ記録しない）
local function handle(henka: SenkyoSerifu.Henka, patrol: boolean?)
	if not active or not enabled or StageService.getPhase() ~= "Battle" then
		return
	end
	local members = StageService.getMembers()
	henka.taijo = TochakuService.taijoOf()
	henka.kyotenGun = kyotenGunOf()
	henka.tsuiju = tsuijuOf()
	local picked = SenkyoSerifu.pick(entries, henka, played, sortiedCharacters(members))
	-- 繰り返し出す行（kurikaeshi。#232）は、近づいた将の 1 回の出撃につき 1 回・前に出してからの待ちで絞る
	local ima = os.clock()
	local aite = henka.jonin or ""
	for index = #picked, 1, -1 do
		local entry = picked[index]
		if entry.kurikaeshi and not KurikaeshiSerifu.deseru(kurikaeshi, entry.id, aite, ima) then
			table.remove(picked, index)
		end
	end
	-- 直接の最終撃破で討ち取りの台詞が出た撃破の Gekiha（印は同じ知らせの1回で取る）
	local jonin = henka.jonin
	local habuku = henka.kikkake == "Gekiha" and jonin ~= nil and habukuJonin[jonin] == true
	if habuku and jonin then
		habukuJonin[jonin] = nil
	end
	if #picked == 0 then
		if not patrol then
			log(`{describe(henka)} に合う台詞は無かった`)
		end
		return
	end
	local dasu = SenkyoSerifu.dasu(picked, played, habuku)
	if habuku and jonin then
		local ids = {}
		for _, entry in picked do
			if not table.find(dasu, entry) then
				table.insert(ids, entry.id)
			end
		end
		local list = if #ids > 0 then table.concat(ids, "・") else "（省く行は無い）"
		log(`{describe(henka)} は討ち取りの台詞が出る直接の最終撃破なので、{list} を省いた`)
		table.insert(habuitaKiroku, { at = os.clock(), jonin = jonin, ids = ids })
		while #habuitaKiroku > TAIHI_KIROKU_MAX do
			table.remove(habuitaKiroku, 1)
		end
	end
	for _, entry in dasu do
		-- 繰り返し出す行は、played の代わりに、出した時刻と相手の将を覚える（出したことにする。送れなくても数える）
		if entry.kurikaeshi then
			KurikaeshiSerifu.dashita(kurikaeshi, entry.id, aite, ima)
		end
		-- 開始の会話の途中に発火した人物紹介・交戦会話は、開始の行を送り終えた後へ回す（送るのは MokuhyoService）
		if SenkyoSerifu.atoHeMawasu(entry, MokuhyoService.kaishiSunda()) then
			MokuhyoService.mawasu(
				entry.jonin or entry.speaker,
				{ { id = entry.id, speaker = entry.speaker, hyojo = entry.hyojo } }
			)
			log(
				`{describe(henka)} で、{entry.speaker} の台詞 {entry.id} を開始の行の後へ回した（送るのは MokuhyoService）`
			)
			continue
		end
		if SerifuService.play(entry.speaker, entry.hyojo, entry.id, members) then
			log(`{describe(henka)} で、{entry.speaker} の台詞 {entry.id} を出した`)
			if entry.kikkake == "Sekkin" and entry.gun == "Mikatagun" then
				mikataSekkinAt = os.clock()
			end
			if henka.kikkake == "Kaishi" then
				kaishiKiroku(entry.id)
			end
		end
	end
end

-- 変化 henka（将の到着 Tochaku か、上忍の最終離脱 Saigo）に合う行を選び、出したことにして返す（played を書き換える。
-- 送るのは MokuhyoService の tochaku・ridatsu）。分岐（zaisen・taijo）は今の最終離脱で決め、後で選び直さない。戦闘の
-- フェーズの外・窓口で止めている間・合う行が無いときは空
local function erabuGyo(henka: SenkyoSerifu.Henka): { Mokuhyo.TochakuGyo }
	local gyo: { Mokuhyo.TochakuGyo } = {}
	if not active or not enabled or StageService.getPhase() ~= "Battle" then
		return gyo
	end
	henka.taijo = TochakuService.taijoOf()
	henka.kyotenGun = kyotenGunOf()
	henka.tsuiju = tsuijuOf()
	local picked = SenkyoSerifu.pick(entries, henka, played, sortiedCharacters(StageService.getMembers()))
	if #picked == 0 then
		log(`{describe(henka)} に合う台詞は無かった`)
		return gyo
	end
	for _, entry in SenkyoSerifu.dasu(picked, played) do
		table.insert(gyo, {
			id = entry.id,
			speaker = entry.speaker,
			hyojo = entry.hyojo,
			zaisen = entry.zaisen,
			taijo = entry.taijo,
		})
		log(
			`{describe(henka)} で、{entry.speaker} の台詞 {entry.id} を選んだ（送るのは MokuhyoService）`
		)
	end
	return gyo
end

-- 開始の会話を戦闘の画面で流す（#87）。計画の行を、送り始めてから（出撃の幕開けを待った後。#358）の送る時刻（KaishiKaiwa.okuruOf。
-- 2本目からは前の行を出しきる少し前）に1本ずつ送る。
-- ban は始めたときの出撃の番号で、戦闘のフェーズを抜けるか出撃し直して番号が進んでいたら、残りは送らない
local function kaishiWoNagasu(ban: number, plan: { KaishiKaiwa.Line })
	local hajime = os.clock()
	for _, line in plan do
		local machi = KaishiKaiwa.okuruOf(line.at, line.machi) - (os.clock() - hajime)
		if machi > 0 then
			task.wait(machi)
		end
		if ban ~= kaishiBan or not active or StageService.getPhase() ~= "Battle" then
			return
		end
		if not enabled then
			continue
		end
		local members = StageService.getMembers()
		local entry = line.entry
		if entry then
			-- 出撃しているキャラクターの一言は、送るときにも確かめる（待っている間に抜けた人の行は出さない）
			if not SenkyoSerifu.canPlay(entry, played, sortiedCharacters(members)) then
				continue
			end
			played[entry.id] = true
		end
		if SerifuService.play(line.speaker, line.hyojo, line.id, members) then
			log(`開始の会話で、{line.speaker} の台詞 {line.id} を出した`)
			kaishiKiroku(line.id)
		end
	end
	-- 開始の会話と出撃しているキャラクターの行の段階が済んだ（#184。台詞を止めていても、行を出せなくても済んだことにする）。
	-- 開始の会話の途中で着いた将の到着の台詞と目標、途中で最終離脱した上忍の台詞も、ここで起きた順に送る
	if ban == kaishiBan and active then
		MokuhyoService.sunda("Kaishi")
	end
end

-- 配置から、拠点ごとの担当の上忍を引く表を作る
local function buildShubi(): { [string]: { string } }
	local result: { [string]: { string } } = {}
	local haichi = KyotenService.getHaichi()
	if not haichi then
		return result
	end
	for _, butai in haichi.butai do
		local jonin = butai.jonin
		if jonin then
			local list = result[butai.kyoten]
			if not list then
				list = {}
				result[butai.kyoten] = list
			end
			table.insert(list, jonin)
		end
	end
	return result
end

-- 戦闘のフェーズの残り時間（秒）。戦闘のフェーズの外では nil
local function remainingTime(): number?
	local deadline = workspace:GetAttribute(StagePhase.DEADLINE_ATTRIBUTE)
	if type(deadline) ~= "number" then
		return nil
	end
	return math.max(deadline - workspace:GetServerTimeNow(), 0)
end

-- 開始の行を送り始める（begin が、出撃の幕開けを待ってから呼ぶ。#358）
local function kaishiWoHajimeru()
	local hajime = kaishiHajime
	kaishiOkure = if hajime then os.clock() - hajime else nil
	local sceneId = kaishiScene
	if not sceneId then
		handle({ kikkake = "Kaishi" })
		-- 開始のイベントシーンを見終えたかスキップした後。出撃しているキャラクターの行で、開始の段階が済んだ（#184）
		MokuhyoService.sunda("Kaishi")
		return
	end
	local shutsugeki: { string } = {}
	for id in sortiedCharacters(StageService.getMembers()) do
		table.insert(shutsugeki, id)
	end
	local plan = KaishiKaiwa.planOf(sceneId, stageId, shutsugeki)
	for _, line in plan do
		table.insert(kaishiKeikaku, `{line.id}@{string.format("%.1f", line.at)}`)
	end
	task.spawn(kaishiWoNagasu, kaishiBan, plan)
end

local function begin()
	stageId = StageService.getStage()
	entries = SenkyoSerifu.nagareruOf(stageId)
	table.clear(played)
	kurikaeshi = KurikaeshiSerifu.new()
	shubiOf = buildShubi()
	-- 戦闘のフェーズの前から孤立している拠点は、新しく孤立したとみなさない
	table.clear(koritsu)
	for _, kyoten in KyotenService.list() do
		if HeitansenService.koritsuShirase(kyoten.id) then
			koritsu[kyoten.id] = true
		end
	end
	lastRemaining = remainingTime()
	lastHeiryoku = SaishutsugekiService.getHeiryoku()
	taihi = TaihiSerifu.new()
	kiki = SerifuMujun.newKiki()
	workspace:SetAttribute(SerifuMujun.TOKETA_ATTRIBUTE, nil)
	taoretaWoKesu()
	table.clear(taihiKiroku)
	table.clear(habukuJonin)
	table.clear(habuitaKiroku)
	active = true
	kaishiBan += 1
	kaishiHajime = os.clock()
	kaishiScene = StageService.getKaishiSento()
	kaishiKata = if kaishiScene then "Sento" else "Scene"
	kaishiOkure = nil
	table.clear(kaishiKeikaku)
	table.clear(kaishiNagashita)
	hidameWoMiharu(StageService.getMembers())
	-- 開始の行は、出撃の幕開け（#358）を待って送り始める。もう済んでいればその場で始める。待っている間に戦闘のフェーズを
	-- 抜けるか出撃し直したら（出撃の番号が進む）始めない
	local ban = kaishiBan
	StageService.makuakeMatsu(function()
		if ban == kaishiBan and active and StageService.getPhase() == "Battle" then
			kaishiWoHajimeru()
		end
	end)
end

local function stop()
	active = false
	kaishiBan += 1
	-- 待っている目標の指示を、決着の後に送らせない（#184）
	MokuhyoService.kecchaku()
	hidameWoYameru()
	stageId = nil
	entries = {}
	table.clear(played)
	kurikaeshi = KurikaeshiSerifu.new()
	shubiOf = {}
	table.clear(koritsu)
	lastRemaining = nil
	lastHeiryoku = nil
	taihi = TaihiSerifu.new()
	table.clear(habukuJonin)
	mikataSekkinAt = nil
end

local function onPhaseChanged(phase: StagePhase.Phase)
	if phase == "Battle" then
		begin()
	elseif active then
		stop()
	end
end

-- 拠点の変化に、拠点の軍・本陣か・担当の上忍を添える
local function kyotenHenka(kikkake: SenkyoSerifu.Kikkake, kyoten: Kyoten.Kyoten): SenkyoSerifu.Henka
	return {
		kikkake = kikkake,
		gun = kyoten.gun,
		honjin = kyoten.honjin,
		shubi = shubiOf[kyoten.id] or {},
		kyoten = kyoten.id,
	}
end

local function onTaikyuChanging(id: string, before: number, after: number)
	if not active then
		return
	end
	local kyoten = KyotenService.get(id)
	if not kyoten then
		return
	end
	local henka = kyotenHenka("TaikyuHanbun", kyoten)
	henka.before = before
	henka.after = after
	henka.max = Kyoten.maxTaikyu(kyoten)
	handle(henka, true)
end

local function onHeitansenChanged()
	if not active then
		return
	end
	for _, kyoten in KyotenService.list() do
		local isolated = HeitansenService.koritsuShirase(kyoten.id)
		if isolated and not koritsu[kyoten.id] then
			koritsu[kyoten.id] = true
			log(`拠点 {kyoten.id}（{kyoten.gun}）が孤立した`)
			handle({ kikkake = "Koritsu", gun = kyoten.gun })
		elseif not isolated then
			koritsu[kyoten.id] = nil
		end
	end
end

local function onDefeated(id: string, player: Player?)
	-- 倒れた将（幻として消えた・退いた将も）には、次の出撃でまた、繰り返し出す行を 1 回出せる（#232）
	KurikaeshiSerifu.taoreta(kurikaeshi, id)
	-- 送ってあったこの将の登場の台詞は、まだ出ていなければ捨てさせる（#560。一時退避・幻で消えたのも倒れたうちに入れる）
	local kaita = false
	for _, entry in entries do
		if played[entry.id] and not taoreta[entry.id] and SenkyoSerifu.toujoJoninOf(entry.id) == id then
			taoreta[entry.id] = true
			kaita = true
		end
	end
	if kaita then
		workspace:SetAttribute(SerifuMujun.TAORETA_ATTRIBUTE, SerifuMujun.toketaText(taoreta))
	end
	local jonin = JoninService.get(id)
	-- 幻として消えた上忍（JoninService.kesu。#159）は撃破ではないので、撃破の台詞を出さない
	if not jonin or JoninService.isKieta(id) then
		return
	end
	local by = if player and player.Parent then PlayerService.getCharacterId(player) else nil
	-- 倒れた本人の台詞（GundanService が同じ知らせの後に yosuChanged で出す）の後ろに並ぶよう、次の順番へ送る。
	-- このサービスのほうが GundanService より先に知らせを受ける
	task.defer(handle, { kikkake = "Gekiha", jonin = id, gun = jonin.gun, shuryo = jonin.shuryo, by = by })
end

-- 上忍 joninId の軍団の様子が mae から ima へ移った（GundanService の notifyChanges。移りごとに1回）。
-- 一時退避か最終離脱の台詞を本人に言わせる
function SenkyoSerifuService.yosuChanged(joninId: string, mae: GundanNotice.Yosu, ima: GundanNotice.Yosu)
	local saigo = TaihiSerifu.kikkakeOf(mae, ima) == "Saigo"
	if saigo then
		-- 台詞を止めていても、最終離脱と途中で着く将の到着は進める
		TochakuService.taijo(joninId)
		-- 最終離脱した将への目標の指示を、遅れて出させない（#184）
		MokuhyoService.taijo()
	end
	if not active or not enabled or StageService.getPhase() ~= "Battle" then
		return
	end
	-- このステージで黙らせる人物は、本人の台詞を選ばない（選んだ記憶も残さない）
	local mugon = Stages.mugonKa(stageId, joninId)
	if mugon and TaihiSerifu.kikkakeOf(mae, ima) then
		log(
			`上忍 {joninId} の {mae} から {ima} への移りは、このステージで黙らせているので台詞を出さない`
		)
	end
	local line = TaihiSerifu.erabu(taihi, joninId, mae, ima, function(n: number): number
		return taihiRandom:NextInteger(1, n)
	end, mugon, stageId)
	local function kiroku(id: string)
		table.insert(taihiKiroku, { at = os.clock(), jonin = joninId, mae = mae, ima = ima, id = id })
		while #taihiKiroku > TAIHI_KIROKU_MAX do
			table.remove(taihiKiroku, 1)
		end
	end
	if not saigo then
		if line and SerifuService.play(joninId, line.hyojo, line.id, StageService.getMembers()) then
			log(`上忍 {joninId} の {mae} から {ima} への移りで、台詞 {line.id} を出した`)
			kiroku(line.id)
		end
		return
	end
	-- 最終離脱。本人の言葉とそれを受ける行を今選び、送るのは MokuhyoService に任せる（開始の会話の途中なら、開始の行を
	-- 送り終えるまで待たせる。#184 の PM判断 2026-11-12 17:48）
	local gyo: { Mokuhyo.TochakuGyo } = {}
	if line then
		table.insert(gyo, { id = line.id, speaker = joninId, hyojo = line.hyojo })
		log(
			`上忍 {joninId} の {mae} から {ima} への移りで、台詞 {line.id} を選んだ（送るのは MokuhyoService）`
		)
		kiroku(line.id)
	end
	for _, ukeru in erabuGyo({ kikkake = "Saigo", jonin = joninId }) do
		table.insert(gyo, ukeru)
	end
	MokuhyoService.ridatsu(joninId, gyo)
end

-- 退場した上忍 joninId が戦場へ出し直された（GundanService.dashinaosu。#212 の無限の追手）。出し直しで言い直す組
-- （TaihiSerifu.luau の組の欄 iinaosu）の上忍なら、最終離脱を出した記憶を消して、次に倒れた時にまた本人の最終離脱の台詞を
-- 言わせる（#229。追手は最初の出会いと同じ ID で出し直す）。どの組が言い直すかは TaihiSerifu.wasureruSaigo が欄を読んで
-- 決める（ここには書かない）。最終離脱した将の記録（TochakuService.taijo）は今までどおり残す
function SenkyoSerifuService.dashinaoshita(joninId: string)
	TaihiSerifu.wasureruSaigo(taihi, joninId)
end

-- 上忍 joninId の敵将の軍団の最終撃破が確定した（GundanService の notifyChanges。様子は mae から ima へ。kekka は
-- UchitoriService.kakutei の討ち取りの台詞の判断）。直接の最終撃破で討ち取りの台詞が出るなら、同じ撃破の Gekiha の台詞を省く
-- 印を付ける（onDefeated が次の順番へ送った Gekiha が取る）
function SenkyoSerifuService.uchitoriKakutei(
	joninId: string,
	mae: GundanNotice.Yosu,
	ima: GundanNotice.Yosu,
	kekka: Uchitori.Kekka
)
	if active and Uchitori.habuku(mae, ima, kekka) then
		habukuJonin[joninId] = true
	end
end

-- 相手の軍の部隊が拠点に近づいたかを見回る。まだ出していない接近の台詞があれば出し、出した接近の台詞は危機が解けたかを
-- 見張る（同じ接近の条件が SekkinTokeTime 秒続けて成り立たなければ解けたとして Attribute に書く。SerifuMujun.luau）
local function patrolSekkin()
	local pending = SenkyoSerifu.hasPending(entries, "Sekkin", played)
	if not pending and #SerifuMujun.miharuGyo(entries, played, kiki) == 0 then
		return
	end
	local range = Config.SenkyoSerifu.SekkinRange
	local butaiList = ButaiService.list()
	local taijo = TochakuService.taijoOf()
	local kyotenGun = kyotenGunOf()
	local tsuiju = tsuijuOf()
	local henkaList: { SenkyoSerifu.Henka } = {}
	for _, kyoten in KyotenService.list() do
		local center = KyotenService.centerOf(kyoten.id)
		if center then
			for _, butai in butaiList do
				if
					butai.gun ~= kyoten.gun
					and not butai.fukuhei
					and Butai.distance(butai.position, center) <= range
				then
					local henka = kyotenHenka("Sekkin", kyoten)
					henka.butaiJonin = butai.jonin
					henka.taijo = taijo
					henka.kyotenGun = kyotenGun
					henka.tsuiju = tsuiju
					table.insert(henkaList, henka)
				end
			end
		end
	end
	if pending then
		for _, henka in henkaList do
			handle(henka, true)
		end
	end
	local toketa = false
	local now = os.clock()
	for _, entry in SerifuMujun.miharuGyo(entries, played, kiki) do
		if SerifuMujun.miru(kiki, entry.id, SerifuMujun.tsuzuku(entry, henkaList), now) then
			toketa = true
			log(`接近の台詞 {entry.id} の危機が解けた（待っていれば出さない）`)
		end
	end
	if toketa then
		workspace:SetAttribute(SerifuMujun.TOKETA_ATTRIBUTE, SerifuMujun.toketaText(kiki.toketa))
	end
end

-- 上忍が率いる交戦中の部隊が押されているかを見回る
local function patrolOshi()
	for _, butai in ButaiService.list() do
		local jonin = butai.jonin
		local aite = ButaiService.aiteOf(butai.id)
		if jonin and aite then
			local songai = ButaiService.kosenLoss(butai.id)
			local aiteSongai = ButaiService.kosenLoss(aite)
			if songai and aiteSongai then
				handle({ kikkake = "Oshi", jonin = jonin, songai = songai, aiteSongai = aiteSongai }, true)
			end
		end
	end
end

-- 出撃メンバーが、個体として出ている上忍か首領に近づいたか（遭遇）を見回る。まだ出していない遭遇の台詞のある将だけを見る
local function patrolSoguu()
	local ichi: { SenkyoSerifu.Point } = {}
	for _, member in StageService.getMembers() do
		local character = member.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if root and root:IsA("BasePart") then
			table.insert(ichi, { x = root.Position.X, z = root.Position.Z })
		end
	end
	local mita: { [string]: boolean } = {}
	for _, entry in entries do
		local id = entry.jonin
		if entry.kikkake ~= "Soguu" or not id or played[entry.id] or mita[id] then
			continue
		end
		mita[id] = true
		local jonin = JoninService.get(id)
		if jonin and JoninService.isKotai(id) then
			local kyori = SenkyoSerifu.saitanKyori(jonin.position, ichi)
			if kyori then
				handle({ kikkake = "Soguu", jonin = id, kyori = kyori }, true)
			end
		end
	end
	-- 強さの組の行（tsuyosa。追手の組など。#232）は、その組で出ている将の個体を全部見る。繰り返し出す行を今出してよいかは
	-- handle が絞る
	local mitaKumi: { [string]: boolean } = {}
	for _, entry in entries do
		local kumi = entry.tsuyosa
		if entry.kikkake ~= "Soguu" or not kumi or played[entry.id] or mitaKumi[kumi] then
			continue
		end
		mitaKumi[kumi] = true
		for _, jonin in JoninService.list() do
			if jonin.tsuyosa == kumi and jonin.health > 0 and JoninService.isKotai(jonin.id) then
				local kyori = SenkyoSerifu.saitanKyori(jonin.position, ichi)
				if kyori then
					handle({ kikkake = "Soguu", jonin = jonin.id, tsuyosa = kumi, kyori = kyori }, true)
				end
			end
		end
	end
end

-- 出撃メンバーが、付いてくる人物の体に近づいたか（接触）を見回る。まだ出していない接触の台詞のある人物だけを見る
local function patrolSesshoku()
	local modelOf = tsuijuModelOf
	if not modelOf then
		return
	end
	local ichi: { SenkyoSerifu.Point } = {}
	for _, member in StageService.getMembers() do
		local character = member.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if root and root:IsA("BasePart") then
			table.insert(ichi, { x = root.Position.X, z = root.Position.Z })
		end
	end
	local mita: { [string]: boolean } = {}
	for _, entry in entries do
		local id = entry.hito
		if entry.kikkake ~= "Sesshoku" or not id or played[entry.id] or mita[id] then
			continue
		end
		mita[id] = true
		local model = modelOf(id)
		local root = if model then model:FindFirstChild("HumanoidRootPart") else nil
		if root and root:IsA("BasePart") then
			local kyori = SenkyoSerifu.saitanKyori({ x = root.Position.X, z = root.Position.Z }, ichi)
			if kyori then
				handle({ kikkake = "Sesshoku", hito = id, kyori = kyori }, true)
			end
		end
	end
end

local function patrol()
	if not active then
		return
	end
	-- 見せ場で戦場を止めている間（#680）は見回らない（間の変化は、戻った後の見回りで拾う）
	if SentoTomari.chuKa() then
		return
	end
	-- 接触の礼を、遭遇の一言より先に見る（同じ見回りで両方が合えば、礼が先に並ぶ）
	if SenkyoSerifu.hasPending(entries, "Sesshoku", played) then
		patrolSesshoku()
	end
	if SenkyoSerifu.hasPending(entries, "Soguu", played) then
		patrolSoguu()
	end
	patrolSekkin()
	if SenkyoSerifu.hasPending(entries, "Oshi", played) then
		patrolOshi()
	end
	local remaining = remainingTime()
	if remaining and lastRemaining then
		handle({ kikkake = "Nokori", before = lastRemaining, after = remaining }, true)
	end
	lastRemaining = remaining
	local heiryoku = SaishutsugekiService.getHeiryoku()
	if heiryoku and lastHeiryoku and heiryoku ~= lastHeiryoku then
		handle({ kikkake = "Heiryoku", before = lastHeiryoku, after = heiryoku }, true)
	end
	lastHeiryoku = heiryoku
end

local function registerDebugCommands()
	DebugCommand.register(
		"SetSenkyoSerifu",
		"<true|false>",
		"戦況の台詞（戦況の変化をきっかけに出す戦闘中の台詞）を止める・再開する（確認用。止めている間の変化の台詞は出さない）",
		function(value)
			enabled = value == true or value == "true"
			return `戦況の台詞を{if enabled then "再開した" else "止めた"}`
		end
	)
	DebugCommand.register(
		"LogSenkyoSerifu",
		"<true|false>",
		"戦況の台詞で、拾った変化と出した台詞を出力に出す（見回りで拾う接近・押され方・残り時間・兵力と、耐久と体力の半分は、"
			.. "台詞を出したときだけ）",
		function(value)
			logEnabled = value == true or value == "true"
			return `戦況の台詞の記録を{if logEnabled then "出す" else "止めた"}`
		end
	)
	DebugCommand.register(
		"DumpSenkyoSerifu",
		"",
		"戦況の台詞の様子（止めていないか enabled、戦闘のフェーズの間か active、ステージ、発火の表の台詞ごとのきっかけ・話者・"
			.. "出したか played・繰り返し出す行の kurikaeshi（出した回数 kaisu・次に出せるまでの秒 nokori・今の出撃でもう出した将 zumi。#232）、孤立している拠点、見回りで前に見た残り時間 remaining と兵力 heiryoku、危機が解けた接近の台詞 toketa）を JSON で返す",
		function()
			local list = {}
			for _, entry in entries do
				table.insert(list, {
					id = entry.id,
					kikkake = entry.kikkake,
					speaker = entry.speaker,
					played = played[entry.id] == true,
					-- 繰り返し出す行（#232）: 出した回数 kaisu、次に出せるまでの秒 nokori、今の出撃でもう出した将 zumi
					kurikaeshi = if entry.kurikaeshi
						then KurikaeshiSerifu.yosuOf(kurikaeshi, entry.id, os.clock())
						else nil,
				})
			end
			local isolated = {}
			for id in koritsu do
				table.insert(isolated, id)
			end
			table.sort(isolated)
			local toketa = {}
			for id in kiki.toketa do
				table.insert(toketa, id)
			end
			table.sort(toketa)
			return HttpService:JSONEncode({
				enabled = enabled,
				active = active,
				stage = stageId,
				entries = list,
				koritsu = isolated,
				toketa = toketa,
				taoreta = SerifuMujun.toketaText(taoreta),
				remaining = if lastRemaining then math.round(lastRemaining) else nil,
				heiryoku = lastHeiryoku,
			})
		end
	)
	DebugCommand.register(
		"DumpKaishiKaiwa",
		"",
		"開始の会話（#87）の様子を JSON で返す。今の出撃の型 kata（Scene か Sento）、窓口の上書き uwagaki（無ければ出ない）、"
			.. "全体の既定 kitei とステージごとの既定 stageKitei、"
			.. "戦闘画面で流すシーン scene、Sento の計画 keikaku（台詞 ID@画面に出る秒）と、戦闘のフェーズでサーバーが送った開始の行 "
			.. "nagashita（台詞 ID@送った秒。Sento の2本目からは出る秒より Kaishi 節の SentoSakiokuri 秒早い。台本の待ちの後の行は出る秒）、戦闘の開始からの秒 keika、"
			.. "出撃メンバーの体力が最初に減った秒 hidame（どれも戦闘の開始からの秒。次の戦闘のフェーズまで残す）。"
			.. "開始の行は出撃の幕開け（#358）を待って送り始めるので、nagashita の秒は keikaku より待った秒 okure だけ遅い（待っている間は okure が出ない）",
		function()
			local hajime = kaishiHajime
			local hidame = kaishiHidame
			return HttpService:JSONEncode({
				kata = kaishiKata,
				uwagaki = KaishiKaiwa.uwagakiOf(workspace:GetAttribute(KaishiKaiwa.KATA_ATTRIBUTE)),
				kitei = Config.Kaishi.KaiwaKata,
				stageKitei = Config.Kaishi.StageKata,
				active = active,
				scene = kaishiScene,
				keikaku = kaishiKeikaku,
				nagashita = kaishiNagashita,
				okure = if kaishiOkure then maru(kaishiOkure) else nil,
				keika = if hajime and active then maru(os.clock() - hajime) else nil,
				hidame = if hidame then { at = maru(hidame.at), player = hidame.player } else nil,
			})
		end
	)
	DebugCommand.register(
		"ResetSenkyoSerifu",
		"",
		"戦況の台詞の、このステージで出した台詞の記録を空にする（同じ台詞をもう一度確かめる用）",
		function()
			local count = 0
			for _ in played do
				count += 1
			end
			table.clear(played)
			kurikaeshi = KurikaeshiSerifu.new()
			taihi = TaihiSerifu.new()
			kiki = SerifuMujun.newKiki()
			workspace:SetAttribute(SerifuMujun.TOKETA_ATTRIBUTE, nil)
			taoretaWoKesu()
			table.clear(habukuJonin)
			return `出した台詞の記録 {count} 本を空にした`
		end
	)
	DebugCommand.register(
		"DumpTaihiSerifu",
		"",
		"倒れた上忍本人の台詞（#125）の様子を JSON で返す。止めていないか enabled、戦闘のフェーズの間か active、話者ごとの直前の"
			.. "一時退避の文 hanashiMae、最終離脱を出した話者 saigo、最近出した台詞 kiroku（今から何秒前 byo・上忍 jonin・様子の移り"
			.. " mae と ima・台詞 ID id・文 text。出撃ごとに空にする）、直接の最終撃破で省いた Gekiha の台詞 habuita（byo・上忍"
			.. " jonin・台詞 ID ids）",
		function()
			local saigo = {}
			for id in taihi.saigo do
				table.insert(saigo, id)
			end
			table.sort(saigo)
			local now = os.clock()
			local list = {}
			for _, record in taihiKiroku do
				table.insert(list, {
					byo = math.round((now - record.at) * 10) / 10,
					jonin = record.jonin,
					mae = record.mae,
					ima = record.ima,
					id = record.id,
					text = Serifu.textOf(record.id),
				})
			end
			local habuita = {}
			for _, record in habuitaKiroku do
				table.insert(habuita, {
					byo = math.round((now - record.at) * 10) / 10,
					jonin = record.jonin,
					ids = record.ids,
				})
			end
			return HttpService:JSONEncode({
				enabled = enabled,
				active = active,
				hanashiMae = taihi.hanashiMae,
				saigo = saigo,
				kiroku = list,
				habuita = habuita,
			})
		end
	)
end

-- 味方軍の拠点への接近の台詞を最後に送ってからの秒。この出撃で送っていなければ nil
function SenkyoSerifuService.mikataSekkinKara(): number?
	local at = mikataSekkinAt
	return if at then os.clock() - at else nil
end

function SenkyoSerifuService.start()
	MokuhyoService.start()
	StageService.phaseChanged:Connect(onPhaseChanged)
	KyotenService.seiatsu:Connect(function(id: string, gun, _previous)
		handle({ kikkake = "Seiatsu", gun = gun, kyoten = id })
	end)
	-- 段階の目標の段が済んだ。DankaiService は GundanService を通してこのサービスを読むので、ここで読む（循環を避ける）
	local DankaiService = require(script.Parent.DankaiService) :: any
	DankaiService.sunda:Connect(function(sundaStage: string, danId: string)
		if sundaStage ~= stageId then
			return
		end
		-- 同じ制圧で済んだ段の行を、その制圧の行の後ろに並べる
		task.defer(handle, { kikkake = "Dankai", dan = danId })
	end)
	-- 攻城兵器の出来事（#252）。HeikiService は DankaiService を読むので、同じくここで読む（循環を避ける）
	local HeikiService = require(script.Parent.HeikiService) :: any
	HeikiService.dekigoto:Connect(function(heikiStage: string, heikiId: string, dekigoto: string)
		if heikiStage ~= stageId then
			return
		end
		task.defer(handle, { kikkake = "Heiki", heiki = heikiId, dekigoto = dekigoto })
	end)
	-- 総攻撃の前の首領の一言（本人 2026-12-19。SokogekiService は HoshinService を読むので、同じくここで読む）
	local SokogekiService = require(script.Parent.SokogekiService) :: any
	SokogekiService.maebure:Connect(function(gun: Gun.Gun)
		task.defer(handle, { kikkake = "Sokogeki", gun = gun })
	end)
	-- 味方の将が伏兵に囲まれた知らせ（#660）。KyuchiService は DankaiService を読むので、同じくここで読む（循環を避ける）
	local KyuchiService = require(script.Parent.KyuchiService) :: any
	KyuchiService.kakomareta:Connect(function()
		task.defer(handle, { kikkake = "Kyuchi" })
	end)
	-- 付いてくる人物の状態。TsuijuService は DankaiService を読むので、同じくここで読む（循環を避ける）
	local TsuijuService = require(script.Parent.TsuijuService) :: any
	tsuijuJotaiOf = TsuijuService.jotaiOf
	tsuijuModelOf = TsuijuService.modelOf
	-- 付いてくる人物の体力が変わった（#199 の苦戦の一言。半分を切ったかは表の行と matches が決める）
	TsuijuService.tairyokuKawatta = function(id: string, before: number, after: number, max: number)
		-- 時間の減りで毎秒届くので、半分をまたいだ変化だけを渡す
		if SenkyoSerifu.crossedBelow(before, after, max * Config.SenkyoSerifu.HanbunRate) then
			handle({ kikkake = "TairyokuHanbun", hito = id, before = before, after = after, max = max }, true)
		end
	end
	KyotenService.addTaikyuListener(onTaikyuChanging)
	HeitansenService.changed:Connect(onHeitansenChanged)
	HikeiService.activated:Connect(function(userId: string, _name: string, _gun, hikeiId: string)
		if JoninService.get(userId) then
			handle({ kikkake = "Hikei", jonin = userId, hikei = hikeiId })
		end
	end)
	FukuheiService.kishu:Connect(function(userId: string)
		if JoninService.get(userId) then
			handle({ kikkake = "Kishu", jonin = userId })
		end
	end)
	JoninService.defeated:Connect(onDefeated)
	TochakuService.tochaku:Connect(function(id: string)
		-- 到着の分岐の行とハヤテの共通の行は、今の分岐で選んで渡す（#184。開始の段階がまだなら、行も着いた将への目標も
		-- 開始の行を送り終えるまで待たせる）
		MokuhyoService.tochaku(id, erabuGyo({ kikkake = "Tochaku", jonin = id }))
	end)
	JoninService.kotaiChanged:Connect(function(id: string, present: boolean)
		if present then
			handle({ kikkake = "Shutsugen", jonin = id })
		end
	end)
	JoninService.healthChanged:Connect(function(id: string, before: number, after: number, max: number)
		-- 幻として消えた上忍は、体力が一度に 0 になる（半分を切った台詞を出さない）
		if JoninService.isKieta(id) then
			return
		end
		handle({ kikkake = "TairyokuHanbun", jonin = id, before = before, after = after, max = max }, true)
	end)
	registerDebugCommands()
	task.spawn(function()
		while true do
			task.wait(Config.SenkyoSerifu.CheckInterval)
			-- 1回の失敗で見回りが止まらないよう、失敗は警告にして次の間隔で続ける
			local ok, err = pcall(patrol)
			if not ok then
				warn(`SenkyoSerifuService: 戦場を見回れなかった: {err}`)
			end
		end
	end)
end

return SenkyoSerifuService
