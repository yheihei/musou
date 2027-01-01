--!strict
-- 軍団の帳簿（#181）を、帳簿を使うステージ（Stages.luau の gundan）の戦場につなぐ。2026-10-21 20:14 の PM判断で、
-- 伊賀1・軍団の帳簿だけの試作から全ステージの共通の仕様にした（今の全4ステージが帳簿を使う）。
-- 帳簿の計算は ReplicatedStorage.Shared.Gundan、仮の値は Config.luau の Gundan 節にある。
-- 帳簿を使わないステージ（今は無い）では、ほかのサービスに渡す関数を外すので、守備の補充・伏兵・上忍の撃破は帳簿の外のまま
-- （無償の補充で、撃破された上忍は戻らない）。
--
-- - 出撃（StageService.started）で、ステージの配置から開始時の帳簿を作る（Gundan.forStage）
-- - 部隊を進める間隔（Config.luau の Butai 節の MoveInterval）ごとに、戦闘のフェーズの間だけ次を進める
--   - 全部隊の兵数を帳簿に合わせる（douki。交戦・changeHeisu・爆破罠・個体の撃破。爆破罠は heisuLost を出さないので、
--     知らせに頼らず兵数で合わせる）
--   - 増援（#181 の PM判断 2026-10-23 00:38「補充へ帰らず、増援が将へ駆けつける」）。健在・増援・突撃の上忍の軍団は、
--     ZoenService.step で、率いる兵が定員より少なく予備兵があれば、予備兵から増援の部隊を将の後方寄りの道に出し、将まで走らせて
--     合流させる（便の数と間隔・出す位置・合流は ReplicatedStorage.Shared.Zoen、孤立は Hoshin.zoenMichi）。部隊を失った生存将は
--     補充へ帰らない（前の、#102 の合流先へ帰って再編先で再編する帰還・帰還不能・再編中断の待ちは、帳簿が入らなくなった。
--     2026-10-23 20:00 の PM判断で再起した上忍の再編もやめたので、下の帰還・再編・再編中断の処理は、窓口と記録の互換のためだけに
--     残す）。補充の帰還の知らせも出ない
--   - 部隊を失った上忍（旧仕様の帰還。今は入らない）は、#102 の合流の判断（HoshinService）の合流先を再編先として渡し（setSaihensaki）、
--     上忍が実際に道に沿って歩いて再編先の中に着いたときだけ着いたことにする（tochaku）
--   - 再編（旧仕様の、再起した上忍が再起先で立て直す。今は入らない）の間は、再編先の中にいて、拠点を自分の軍が持ち、相手の部隊が
--     範囲の中にいなくて、率いる部隊が交戦していない間だけ、
--     SaihenInterval ごとに SaihenHeisu を予備兵から率いる部隊へ移す。率いる部隊が無ければ再編先に作り（上忍に率いさせ、
--     元の部隊の方針を継がせる）、再編を終えるまで再編先にとどめる（HoshinService.overrideKyoten。部隊の理由は Saihen）
--   - 再編中は再編先を見直し（Gundan.mitooshi）、失った・孤立した・相手の部隊が範囲に ChudanKikenTime 秒いた（危険）なら
--     再編を打ち切り（#181 の PM判断 2026-10-23 00:38。率いる部隊があれば健在、無ければ増援か突撃。ほかの拠点へ補充に帰らない）、
--     再編先にとどめる差し替えを外して方針に戻す（onUchikiri）。#102 の判断が別の拠点へ替えたときも、前の再編先の様子で理由を決めて
--     打ち切る（陥落で失ったら KyotenService の陥落の知らせで）。旧仕様の再編中断（今は入らない）では
--     - 率いる部隊があれば部隊ごと、#102 の合流先と同じ選び方で選んだ拠点へ、道の次の拠点ずつ向かわせ（HoshinService.overrideGouryu。
--       部隊の理由は SaihenChudan。上忍は今の率い方どおり部隊についていく）、無ければ #102 の判断を捨てて選び直させて歩かせる
--     - 着いて、安全（自分の軍が持ち、孤立せず、相手の部隊が範囲の中にいない）を確かめた後だけ、同じ予備兵から再編を
--       再開する。向かえる先が無ければ理由を持って待ち、方針の判断の間隔で選び直す
--     - 挑発・交戦・落石は今までどおり先に効く（交戦中の部隊は動かず、落石で塞がれた道は選ばない）。瞬間移動・無償の補充はしない
--   - 再起待ちの上忍は、SaikiDelay 秒たち予備兵があれば、再起先（Gundan.saikisakiOf。兵站線につながり安全な通常拠点で
--     本陣に一番近いもの、無ければ安全な本陣。配置の部隊に再起先の候補 saikiSaki があれば、並びの中の自分の軍の安全な
--     最初の拠点が先。#366）に体力を上限の SaikiHealth（1。2026-10-21 20:14 の PM判断で 100%）で戻す
--     （JoninService.saiki。兵数は満たさない）。再起先にとどまって再編せず（#181 の PM判断 2026-10-23 20:00「再起後も自然増援へ
--     統一」）、予備兵が残れば増援、尽きれば突撃の単騎で今の方針のまま進軍・交戦し、同じ間隔から ZoenService.step が予備兵の
--     増援を将へ走らせる（最初の便は FirstDelay 秒。上忍なしで残った部隊と、撃破の前に合流していなかった増援は数えない）
--   - 単騎（#181 の PM判断 2026-10-22 18:42「兵力が尽きた生存将は戦い続ける」・2026-10-23 00:38）。部隊を率いない上忍の軍団のうち、
--     増援（Zoen。予備兵か合流中の増援がある）と突撃（Totsugeki。率いる兵も予備兵も無い）の上忍を、JoninService.setTanki で単騎で
--     戦う上忍にする（旧仕様の帰還不能・再編中断の突破 Toppa は今は入らない）。行き先は HoshinService（Hoshin.decideTanki。増援は
--     配置の部隊の方針のまま、突撃は攻略）、戦いは JoninService が受け持つ（兵を足さず、体力も戻さない）
--   - 記録（陥落した拠点で守備を作れない時間・予備兵なしの再起待ちの時間・予備兵 0 で補充か再編ができない時間・再起待ちの時間・
--     再編中断の回数・選んだ再編先と着いた時刻）を進め、複製する
-- - 部隊を外す前に、外す前の兵数で douki してから removeButai（戦闘中に潜んだまま外す伏兵は返却、ほかは敗走）。その部隊 ID の方針の
--   差し替え・判断・着いた拠点を捨てる（HoshinService.forgetButai。同じ部隊 ID で作り直す再編の部隊に残さない）
-- - 拠点の補充と守備の部隊を作る量を帳簿で決める（拠点の兵は予備兵を使わずに無償で出し、総兵力は上忍の軍団だけを数える。
--   Gundan 節の KyotenHojuMugen。本人 2026-11-14・11-15。false なら予備兵の分までで、総兵力は全軍団）。守備の部隊を作る予備兵は、開始時から持つ拠点は
--   その拠点の守備の軍団、陥落の後に取った（取り返した）拠点は取った軍の首領の軍団から出す（Gundan.hojuMotoOf。#134 の PM判断
--   2026-10-24 JST。前は取った側に守備の軍団が無いので作らず、永久に補充できなかった）
-- - 拠点の陥落で kanraku（範囲の中の部隊の敗走と、守備の軍団の予備兵の陥落。まとめて減った量を記録する）
-- - 伏兵は出所の軍団の予備兵から出す（プレイヤーは首領の軍団。0 兵なら不発 NoYobihei で、使用回数を消費しない。
--   NPC の所属が合わなければ首領の軍団へ振り替えず、所属不整合として記録する）
-- - 上忍の撃破（JoninService.defeated）で gekiha。撃破数と士気は JoninService とほかのサービスが実際の撃破ごとに数える
--   （再起では defeated を出さない。重ねての知らせは帳簿が数えない）。首領の再起・兵力 0 での勝敗は足さない
-- - 複製（戦闘のフェーズの間だけ。出たら外す）
--   - workspace の Attribute の GundanShiken（true）・SoheiryokuMikatagun・SoheiryokuTekigun（軍の総兵力。整数）。
--     差はクライアントが Gundan.saOf と同じ式（味方軍 − 敵軍）で求める
--   - 部隊（ReplicatedStorage.Butai）と上忍・首領（ReplicatedStorage.Jonin）の Configuration の Gundan（軍団 ID）・
--     GundanYobihei（予備兵）・GundanZanheiryoku（残兵力。首領は本陣の守備の 2 隊目の現在兵も足す。#707）・GundanJotai（状態）・GundanRiyu（理由。無ければ nil）・
--     GundanChudan（再編中断の理由。無ければ nil）・GundanSaki（再編先の拠点の名前。無ければ nil）・
--     GundanButai（上忍が率いる部隊 ID。率いていなければ nil。最後に書く）。帳簿に無い部隊（窓口の AddButai など）には付けない
--   - クライアント（ButaiJotai）は GundanButai を、部隊の Jonin・上忍の Butai と体力・部隊の Riyu と照らし、届く順が前後して
--     食い違っている間は軍団の状態を札にも2行目にも出さない（再編を終えた後の「再編中」、部隊を失った後の古い再編先を出さない）
--   - 部隊を進める間隔の終わりに全部を書き直すほか、軍団の状態を変える間隔の外の出来事（部隊を外す・陥落・上忍の撃破・
--     窓口の GundanSonmoYobihei・SetGundanYobihei）の処理の中でもすぐ書き直す（次の間隔まで古い状態を残さない）
-- - 拠点の補充に使う軍団の予備兵と軍団 ID を hojuYobiheiOf で返す（#134 の補充のテンポの記録の場面。予備兵ありか尽きたか）。
--   KyotenService にも setYobiheiProvider で渡し、窓口の DumpKyoten の補充できない理由と補充元の帳簿に出す
-- - 相手の制圧で切れた後の再接続（#181 の PM判断 2026-10-21 09:52 の比べる設定。既定は Config.luau の Gundan 節の
--   SeiatsuSaisetsuzoku で切）。窓口の SetSeiatsuSaisetsuzoku で切り替え、帳簿を使うステージの間だけ HoshinService に渡す
--   （setSaisetsuzokuProvider。帳簿が全ステージの仕様になっても既定は切のまま）。テストプレイを止めれば消える。
--   再接続の判断は経路なしの待ちの記録に渡し（観測の saisetsuzoku）、選んだ再接続の拠点を自分の軍が制圧したら、陥落の知らせの
--   中で取り返したことにする（Gundan.keiroTorikaeshi）。再編中断の間は今までどおり兵を移さない（拠点の補充も受けない）
-- - 上忍の一時退避と再出撃の知らせ（#181 の PM判断 2026-10-21 20:14。文は ReplicatedStorage.Shared.GundanNotice）。
--   複製するたびに、上忍の軍団の様子（GundanNotice.yosuOf。戦場にいる・一時退避・予備兵なしの一時退避・撤退）を前に知らせた
--   様子と比べ、移ったら Remotes.NotifyGundan で出撃メンバー全員に1回だけ送る（撃破の知らせが重なっても、状態が変わらなければ送らない）。
--   名前は上忍の表示名（Jonin の displayName）、再出撃は戻った拠点の名前を添える（再起した上忍は再編先を持たないので、戻った
--   拠点の記録から添える）。首領・守備の軍団は知らせない。送った知らせは窓口の DumpGundan の shirase に残す
-- - 上忍の軍団の様子が移るたびに SenkyoSerifuService.yosuChanged を呼び、倒れた本人の一時退避と最終離脱の台詞を出す（#125）。
--   最終撃破の確定では UchitoriService.kakutei の判断を SenkyoSerifuService.uchitoriKakutei に渡す（直接の最終撃破で討ち取りの
--   台詞が出るなら、同じ撃破の Gekiha の台詞を省く）
-- - 予備兵が無くて再起できない敵将（撃破を帳簿に通した後の様子が予備兵なしの一時退避）は、残った兵が尽きる（退場）のを
--   待たずに、倒した瞬間（onDefeated）に「{名前}を撃破！」を送り、撃破した人の台詞（UchitoriService.kakutei）も出す
--   （#213 の PM判断 2026-11-30。本人 2026-11-30「歓声と同じく出す」。GundanNotice.sokuUchitoriOf。全ステージ共通）。
--   予備兵があって再起する将の「一時退避」・首領・残った兵が尽きた時の退場の知らせ（2 回目の「{名前}を撃破！」）は
--   今までどおり（#213 の open 3〜5。答えが来るまで変えない）。2 回目の時は撃破の帰属を使い切っているので、撃破した
--   人の台詞は出ない。倒した瞬間に「{名前}を撃破！」を送った将の「{名前}が一時退避」と「予備兵なし」の札は送らない
--   （#213 の PM判断 2026-12-02 09:55「同じ撃破で 2 枚出さない」。GundanNotice.gekihaZumiOf。notifyChanges）
-- - 再起できない敵将の最終撃破（#138 の PM判断 2026-10-23 20:10）。敵将の軍団が退場（Taijo）へ移ったら、撤退の代わりに
--   「{名前}を撃破！」（種類 Uchitori。GundanNotice.kindFor）を送る。上忍の撃破のたびに撃破の帰属（JoninService.defeated の
--   2つ目の値。体力を 0 にした攻撃のプレイヤー）を UchitoriService に渡し（帳簿が実際の撃破に数えたときだけ覚え直す）、撃破の
--   知らせを送ったら UchitoriService が帰属のプレイヤーのキャラクターの台詞を出す。撃破数・士気・勝敗は足さない
-- - 補充へ戻る開始の知らせ（#181 の PM判断 2026-10-22 18:46。2026-10-23 00:38 の PM判断で補充の帰還をやめたので、今は出ない。
--   増援のたびの知らせも出さない）。部隊を失って生きたまま、再編先を選んで帰還に入った上忍の軍団は、
--   同じ複製のときに「{名前}が補充に戻る」（種類 Kikan。再編先の名前を添える）を帰還ごとに1回だけ送る（GundanNotice.kikanKaishiOf。
--   帰還不能で待つ間・再編先が決まる前・突撃は送らず、再編中断の選び直しでは重ねない。再編に入るか健在・突撃・再起待ち・退場に
--   移ったら帰還を終える）。両軍とも送り、知らせの gun が上忍の軍（音は #138 で陣営から良し悪しを決める）
-- - 窓口の DumpGundan・LogGundan・GundanSaikiNow・GundanSonmoYobihei・SetGundanYobihei・SetSeiatsuSaisetsuzoku・DamageZoen・
--   DumpZoenKotai・SetZoenKotai・SetZoenYusen（確認用）

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Butai = require(ReplicatedStorage.Shared.Butai)
local Config = require(ReplicatedStorage.Shared.Config)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Gundan = require(ReplicatedStorage.Shared.Gundan)
local GundanNotice = require(ReplicatedStorage.Shared.GundanNotice)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local Hoshin = require(ReplicatedStorage.Shared.Hoshin)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local KaseiJonin = require(ReplicatedStorage.Shared.KaseiJonin)
local KawariJonin = require(ReplicatedStorage.Shared.KawariJonin)
local RaishuNotice = require(ReplicatedStorage.Shared.RaishuNotice)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local SentoTomari = require(script.Parent.Parent.SentoTomari)
local ButaiService = require(script.Parent.ButaiService)
local FukuheiService = require(script.Parent.FukuheiService)
local GeninKotaiService = require(script.Parent.GeninKotaiService)
local HikeiService = require(script.Parent.HikeiService)
local HoshinService = require(script.Parent.HoshinService)
local JoninService = require(script.Parent.JoninService)
local KyotenService = require(script.Parent.KyotenService)
local SenkyoSerifuService = require(script.Parent.SenkyoSerifuService)
local StageService = require(script.Parent.StageService)
local UchitoriService = require(script.Parent.UchitoriService)
local ZoenService = require(script.Parent.ZoenService)

local GundanService = {}

-- プレイヤーの軍（出撃メンバーはいつも味方軍。上忍の軍団の知らせの種類を、プレイヤーの側から決める）
local PLAYER_GUN: Gun.Gun = "Mikatagun"

-- workspace に置く Attribute の名前
GundanService.SHIKEN_ATTRIBUTE = "GundanShiken"
GundanService.SOHEIRYOKU_ATTRIBUTES = {
	Mikatagun = "SoheiryokuMikatagun",
	Tekigun = "SoheiryokuTekigun",
} :: { [Gun.Gun]: string }

-- 部隊と上忍の Configuration に置く Attribute の名前
local ATTRIBUTES = {
	"Gundan",
	"GundanYobihei",
	"GundanZanheiryoku",
	"GundanJotai",
	"GundanRiyu",
	"GundanChudan",
	"GundanSaki",
	"GundanButai",
}

-- 帳簿と戦場の食い違い（douki の問題）を窓口に残す件数
local MONDAI_MAX = 20
-- 送った上忍の軍団の知らせを窓口に残す件数（新しいものを残す）
local SHIRASE_MAX = 40

-- 帳簿を使うステージに出撃している間の帳簿。使わないステージとロビーでは nil
local state: Gundan.State? = nil
local stageId: string? = nil
-- 操作キャラクターに選ばれた味方の将の代わり（StartInfo の kawari。#595）
local kawari: KawariJonin.Hyo? = nil
-- 帳簿を作った時刻（os.clock。窓口の記録の時刻を出撃からの秒数で出す）
local startedAt = 0
-- 出撃したステージの拠点 ID から引く、拠点の名前（Haichi.luau の name。無ければ拠点 ID）
local kyotenNames: { [string]: string } = {}
-- 軍団 ID から引く、補充を求められて予備兵が 0 だった最後の時刻（os.clock。補充できたら外す）
local hojuMachiAt: { [string]: number } = {}
-- 帳簿を作ったときの問題と、戦場との食い違い（新しいものを後ろに、MONDAI_MAX 件まで）
local mondai: { string } = {}
-- 出来事を出力に出すか（窓口の LogGundan）
local logEnabled = false
-- 複製している Attribute があるか
local published = false
local elapsed = 0
-- 窓口で切り替えた、相手の制圧で切れた後の再接続を使うか。nil なら Config.luau の Gundan 節の SeiatsuSaisetsuzoku
local saisetsuzokuOverride: boolean? = nil
-- この出撃の、相手の制圧で切れた後の再接続の設定の移り（出撃からの秒数と、使うか。最初は帳簿を作った時の設定）
local setteiRireki: { { jikoku: number, seiatsuSaisetsuzoku: boolean } } = {}
-- 軍団 ID から引く、前に知らせた上忍の軍団の様子（GundanNotice.yosuOf。無ければ戦場にいる）
local noticeYosu: { [string]: GundanNotice.Yosu } = {}
-- 送った上忍の軍団の知らせ（出撃からの秒数・軍団 ID・種類・見出し・添える文。新しいものを後ろに、SHIRASE_MAX 件まで）
local shiraseKiroku: { { jikoku: number, gundan: string, kind: GundanNotice.Kind, title: string, detail: string } } = {}
-- 軍団 ID から引く、今の補充の帰還（部隊を失って帰り始めてから再編に入るまで）を知らせたか（GundanNotice.kikanKaishiOf）
local kikanchuOf: { [string]: boolean } = {}
-- 軍団 ID から引く、撃破の知らせを段の効果で先に出したか（gekihaShirase。退場のときに重ねない）
GundanService.sakiShirase = {} :: { [string]: boolean }
-- 軍団 ID から引く、今の撃破の「{名前}を撃破！」をもう出したか（#213。倒した瞬間の共通の知らせ onDefeated。段の効果
-- gekihaShirase が出した時も立てる。同じ撃破で重ねない。戦場へ戻った時と出し直しで消す）。立っている間は、その将の
-- 退避の札（一時退避・予備兵なしの一時退避）を送らない（GundanNotice.gekihaZumiOf。#213 の PM判断 2026-12-02 09:55）。
-- 退場のときの知らせは止めない（残った兵が尽きた時の 2 回目は #213 の open 5。答えが来るまで今のまま出す）
GundanService.sokuShirase = {} :: { [string]: boolean }
-- 上忍のキャラクター ID から引く、今の撃破の退避の札（一時退避・予備兵なしの一時退避）を、別の札が代わりに出るので送らないか
-- （#339 の窮地。囲まれている間に倒された将は「{名前}が敗走！」を KyuchiService が送る。#213 の「同じ撃破で 2 枚出さない」と
-- 同じ決まり）。囲んだ時に立て、救えた時に外す（setTaihiFudaNashi）。戦場へ戻った時と出撃の始めにも消す。撤退の札は止めない
GundanService.taihiFudaNashi = {} :: { [string]: boolean }
-- 撃破の合図（gekihaAizu）を送った回数と、そのうち札を送った撃破の回数（サーバーを起こしてからの数。確認用）
GundanService.gekihaAizuKaisu = 0
GundanService.gekihaAizuFudaKaisu = 0
-- 将の撃破の処理（JoninService.defeated の受け口の onDefeated）の間に札（上忍の軍団の知らせ）を送った将のキャラクター ID と、
-- 札の種類（#381。撃破の合図に「この撃破で札を送ったか」を添える。撃破の札を先に見る。#635）。処理の外は nil
GundanService.gekihaChuFuda = nil :: { [string]: GundanNotice.Kind }?
-- 制圧の合図（seiatsuAizu。#225）を送った回数（サーバーを起こしてからの数。確認用）
GundanService.seiatsuAizuKaisu = 0
-- 来襲の合図（raishuAizu。#330）を送った回数（サーバーを起こしてからの数。確認用）
GundanService.raishuAizuKaisu = 0
-- 軍団 ID から引く、JoninService に渡した単騎の様子（Totsugeki・Toppa。窓口の記録と出来事の出力に使う）
local tankiYosu: { [string]: string } = {}
local noticeRemote: RemoteEvent? = nil

-- 軍団 gundanId の、前に知らせた様子と単騎の様子を忘れる（戦場にいる・単騎でない、から数え直す。#212 の出し直し）
function GundanService.wasureruYosu(gundanId: string)
	noticeYosu[gundanId] = nil
	kikanchuOf[gundanId] = nil
	tankiYosu[gundanId] = nil
end

-- 今の設定で、相手の制圧で切れた後の再接続を使うか
local function saisetsuzokuEnabled(): boolean
	if saisetsuzokuOverride ~= nil then
		return saisetsuzokuOverride
	end
	return Config.Gundan.SeiatsuSaisetsuzoku.Enabled
end

local function log(message: string)
	if logEnabled then
		print(`[Gundan] {message}`)
	end
end

local function addMondai(message: string)
	table.insert(mondai, message)
	while #mondai > MONDAI_MAX do
		table.remove(mondai, 1)
	end
	log(`問題: {message}`)
end

-- 部隊か上忍の Configuration に、属する軍団の様子を書く（軍団が無ければ外す）。heiryoku は兵力の行に出す数（省けば軍団の残兵力）
local function setGundanAttributes(instance: Instance, gundan: Gundan.Gundan?, heiryoku: number?)
	instance:SetAttribute("Gundan", if gundan then gundan.id else nil)
	instance:SetAttribute("GundanYobihei", if gundan then gundan.yobihei else nil)
	instance:SetAttribute("GundanZanheiryoku", if gundan then heiryoku or Gundan.zanheiryokuOf(gundan) else nil)
	instance:SetAttribute("GundanJotai", if gundan then gundan.jotai else nil)
	instance:SetAttribute("GundanRiyu", if gundan then gundan.reason else nil)
	instance:SetAttribute("GundanChudan", if gundan then gundan.chudan else nil)
	local saki = if gundan then gundan.saihensaki else nil
	instance:SetAttribute("GundanSaki", if saki then kyotenNames[saki] or saki else nil)
	-- 率いる部隊は最後に書く（クライアントが部隊と上忍のつながりと照らす。1つの Instance の変更は書いた順に届く）
	instance:SetAttribute("GundanButai", if gundan then gundan.butai else nil)
end

-- フォルダの下の Configuration の、軍団の Attribute を外す
local function clearAttributesIn(folderName: string)
	local container = ReplicatedStorage:FindFirstChild(folderName)
	if not container then
		return
	end
	for _, child in container:GetChildren() do
		for _, name in ATTRIBUTES do
			child:SetAttribute(name, nil)
		end
	end
end

-- 軍団の、一番新しい再起で戻った拠点 ID（選んだ再編先の記録の再起の先。無ければ nil）
local function saikisakiOf(current: Gundan.State, gundanId: string): string?
	local list = current.kiroku.saki
	for index = #list, 1, -1 do
		local record = list[index]
		if record.gundan == gundanId and record.saiki then
			return record.kyoten
		end
	end
	return nil
end

-- 上忍の軍団の知らせ（種類 kind、添える拠点 ID saki）を記録に残し、出撃メンバー全員に送って、送った知らせを返す。
-- 出来事の位置（ichi。#561）は、再出撃なら戻った拠点、ほかは上忍の位置。受けた画面が自分からの距離で、遠い再出撃を出さず、
-- 遠い一時退避・予備兵なしをまとめる（ObiTooku）
local function sendNotice(gundan: Gundan.Gundan, kind: GundanNotice.Kind, saki: string?): GundanNotice.Notice
	local joninId = gundan.jonin
	local jonin = if joninId then JoninService.get(joninId) else nil
	local kyotenIchi = if kind == "Saishutsugeki" and saki then KyotenService.positionOf(saki) else nil
	local ichi = if kyotenIchi
		then { x = kyotenIchi.X, z = kyotenIchi.Z }
		elseif jonin then { x = jonin.position.x, z = jonin.position.z }
		else nil
	local notice: GundanNotice.Notice = {
		kind = kind,
		-- 名前は名前の符号で送り、受けた画面が今の言語の名前にする（#392。下のログと記録は、サーバーの言語の日本語で組まれる）
		name = if jonin then jonin.displayFugo else joninId or gundan.id,
		gun = gundan.gun,
		yobihei = gundan.yobihei,
		saki = if saki then kyotenNames[saki] or saki else nil,
		id = gundan.id,
		-- 上忍のキャラクター ID（台詞の話者の ID と比べる。#424）
		jonin = joninId,
		ichi = ichi,
		-- 倒した瞬間の撃破の札にだけ、倒した人を添える（その人の画面は、札の代わりに討ち取りのカットインを出す。#635）
		by = if kind == "Uchitori" and joninId
			then JoninService.todomeNoHito(joninId, Config.UchitoriEnshutsu.TodomeByo)
			else nil,
	}
	local title, detail = GundanNotice.titleOf(notice), GundanNotice.detailOf(notice)
	table.insert(shiraseKiroku, {
		jikoku = math.round((os.clock() - startedAt) * 10) / 10,
		gundan = gundan.id,
		kind = kind,
		title = title,
		detail = detail,
	})
	while #shiraseKiroku > SHIRASE_MAX do
		table.remove(shiraseKiroku, 1)
	end
	log(`知らせ（軍団 {gundan.id}）: {title}{if detail ~= "" then `（{detail}）` else ""}`)
	local remote = noticeRemote
	if remote then
		for _, member in StageService.getMembers() do
			remote:FireClient(member, notice)
		end
	end
	local gekihaChu = GundanService.gekihaChuFuda
	if gekihaChu and joninId and gekihaChu[joninId] ~= "Uchitori" then
		gekihaChu[joninId] = kind
	end
	return notice
end

-- 倒せない強敵 id が現れた知らせ（#331。「強敵 {名前} 現る」。GundanNotice の種類 Kyoteki）を出撃メンバー全員に送る。
-- 今ある上忍の軍団の知らせと同じ Remote と並び（右上）で出し、音は良し悪しの表（HokokuOto。敵の強敵は悪報の太鼓）。
-- 軍団の帳簿は見ない（帳簿を使わないステージでも送る）。送ったら true
function GundanService.kyotekiShirase(id: string): boolean
	local jonin = JoninService.get(id)
	local remote = noticeRemote
	if not jonin or not remote then
		return false
	end
	local notice: GundanNotice.Notice =
		{ kind = "Kyoteki", name = jonin.displayFugo, gun = jonin.gun, yobihei = 0, saki = nil, id = id, jonin = id }
	log(`知らせ（強敵 {id}）: {GundanNotice.titleOf(notice)}`)
	for _, member in StageService.getMembers() do
		remote:FireClient(member, notice)
	end
	return true
end

-- 窮地（#339）の知らせを出撃メンバー全員に送る。kind は Kyuchi（「{名前}が伏兵に囲まれた！」。何人かなら全員の名前を「・」で
-- つないだ 1 本。GundanNotice.kyuchiNameOf。jakutai を渡すと「{名前}が{弱体の名前}で弱体化！」。#372）か Utareta（「{名前}が
-- 敗走！」。名前は matomeNameOf）。ids は将のキャラクター ID（並べた順）。
-- 今ある上忍の軍団の知らせと同じ Remote と並びで出す（自分の軍の将なら危機の知らせ。DaiEnshutsu の KIKI_GUNDAN）。
-- 軍団の帳簿は見ない。名前の引けない将は飛ばし、1 人も引けなければ送らずに false
function GundanService.kyuchiShirase(kind: "Kyuchi" | "Utareta", ids: { string }, jakutai: string?): boolean
	local remote = noticeRemote
	local names: { string } = {}
	local gun: Gun.Gun? = nil
	for _, id in ids do
		local jonin = JoninService.get(id)
		if jonin then
			table.insert(names, jonin.displayFugo)
			gun = gun or jonin.gun
		end
	end
	if not remote or not gun or #names == 0 then
		return false
	end
	local notice: GundanNotice.Notice = {
		kind = kind,
		name = if kind == "Kyuchi" then GundanNotice.kyuchiNameFugoOf(names) else GundanNotice.matomeNameFugoOf(names),
		gun = gun,
		yobihei = 0,
		saki = nil,
		id = table.concat(ids, "+"),
		ninzu = #names,
		jakutai = if kind == "Kyuchi" then jakutai else nil,
	}
	log(`知らせ（窮地 {notice.id}）: {GundanNotice.titleOf(notice)}`)
	for _, member in StageService.getMembers() do
		remote:FireClient(member, notice)
	end
	return true
end

-- 将（上忍と首領）id が倒された（JoninService.defeated）。敵軍の将なら、撃破の合図（GundanNotice.GEKIHA_AIZU。Remotes.NotifyGundan
-- の 2 つ目の値）を出撃メンバー全員に送る（本人の指示 2026-11-30「撃破時はいかなるときも歓声を鳴らす。共通動作に」）。札を
-- 出すか・黙らせる人物か・軍団の状態・帳簿を使うステージか・誰が倒したかでは分けない。幻として消えた将（JoninService.kesu）
-- だけは送らない。3 つ目の値に、この撃破の処理でその将の札を送ったか（fuda は送った札の種類。送っていなければ nil）を添える
-- （#381。札を送った撃破は、クライアントが札を画面に出した時に歓声を鳴らし、合図では鳴らさない）。4 つ目の値は撃破の中身
-- （RemoteSchema の GekihaShosai。#635）。送ったら true
function GundanService.gekihaAizu(id: string, fuda: GundanNotice.Kind?): boolean
	local jonin = JoninService.get(id)
	local remote = noticeRemote
	if not jonin or not remote or not GundanNotice.gekihaAizuKa(jonin.gun, PLAYER_GUN, JoninService.isKieta(id)) then
		return false
	end
	-- 最終撃破は、「{名前}を撃破！」の札を送った撃破と、帳簿に無い上忍（再起しない）の撃破。首領は決着の演出で見せる
	local todome = JoninService.todome[id]
	local gundan = if state then Gundan.ofJonin(state, id) else nil
	local shosai = {
		shurui = if jonin.shuryo then "Shuryo" elseif fuda == "Uchitori" or not gundan then "Saishu" else "Taihi",
		jonin = id,
		by = if todome then todome.by else nil,
	}
	for _, member in StageService.getMembers() do
		remote:FireClient(member, nil, GundanNotice.GEKIHA_AIZU, fuda ~= nil, shosai)
	end
	GundanService.gekihaAizuKaisu += 1
	if fuda then
		GundanService.gekihaAizuFudaKaisu += 1
	end
	log(
		`撃破の合図: {id}（{GundanService.gekihaAizuKaisu} 回目。{shosai.shurui}。札{if fuda
			then "あり"
			else "なし"}。倒した人 {shosai.by or "-"}）`
	)
	return true
end

-- 軍 gun が拠点 kyotenId を制圧した（KyotenService.seiatsu）。自分の軍（出撃メンバーの軍）の制圧なら、制圧の合図
-- （GundanNotice.SEIATSU_AIZU。Remotes.NotifyGundan の 2 つ目の値、3 つ目は拠点 ID）を出撃メンバー全員に送る（#225 の
-- PM判断 2026-11-30「自分の軍が拠点を制圧した時の音と札は、いかなるときも出す。制圧の出来事そのものに付ける」）。
-- ステージ・拠点・誰が落としたか・帳簿を使うステージかでは分けない。相手の軍の制圧は送らない。送ったら true
function GundanService.seiatsuAizu(kyotenId: string, gun: string): boolean
	local remote = noticeRemote
	if not remote or not GundanNotice.seiatsuAizuKa(gun, PLAYER_GUN) then
		return false
	end
	for _, member in StageService.getMembers() do
		remote:FireClient(member, nil, GundanNotice.SEIATSU_AIZU, kyotenId)
	end
	GundanService.seiatsuAizuKaisu += 1
	log(`制圧の合図: {kyotenId}（{GundanService.seiatsuAizuKaisu} 回目）`)
	return true
end

-- ステージ stage の拠点 kyotenId から、軍 gun の部隊が出撃した（無限の追手の OiteMugenService が呼ぶ。#330 の本人の依頼
-- 2026-12-05「XX砦から増援が来襲！と情報出して」「名前のない追手にも出すのよ」）。相手の軍の出撃なら、来襲の合図
-- （RaishuNotice.AIZU。Remotes.NotifyGundan の 2 つ目の値、3 つ目は知らせ）を出撃メンバー全員に送る。画面は
-- 「{拠点の名前}から増援が来襲！」を出し、札と同じ時に悪報の太鼓を鳴らす。serifu は出撃に付けて先に送った台詞の ID
-- （画面はその台詞の後に出す。無ければ届いた時に出す）。拠点の名前は配置から引く。ステージ・人物では分けない。
-- 送ったら見出しの文、送らなければ nil
function GundanService.raishuAizu(stage: string, kyotenId: string, gun: Gun.Gun, serifu: string?): string?
	local remote = noticeRemote
	if not remote or not RaishuNotice.okuruKa(gun, PLAYER_GUN) then
		return nil
	end
	local notice = RaishuNotice.of(stage, kyotenId, gun, serifu)
	if not notice then
		warn(`[Gundan] 来襲の知らせ: {stage} の拠点 {kyotenId} の名前を配置から引けない`)
		return nil
	end
	for _, member in StageService.getMembers() do
		remote:FireClient(member, nil, RaishuNotice.AIZU, notice)
	end
	GundanService.raishuAizuKaisu += 1
	local title = RaishuNotice.titleOf(notice)
	log(`来襲の合図: {kyotenId}「{title}」（{GundanService.raishuAizuKaisu} 回目）`)
	return title
end

-- 上忍の軍団の様子が前に知らせた様子から移っていたら、知らせ（GundanNotice）を出撃メンバー全員に送る。
-- 同じ様子のままなら送らない（撃破の知らせが重なっても、再起待ちの間も1回だけ）。部隊を失って再編先へ帰り始めた上忍の軍団は、
-- 補充の帰還の知らせを帰還ごとに1回だけ送る（#181 の PM判断 2026-10-22 18:46）。上忍の軍団だけを見る
local function notifyChanges(current: Gundan.State)
	for _, gundan in Gundan.list(current) do
		if gundan.kind ~= "Jonin" then
			continue
		end
		local kaishi, kikanchu =
			GundanNotice.kikanKaishiOf(kikanchuOf[gundan.id] == true, gundan.jotai, gundan.saihensaki)
		kikanchuOf[gundan.id] = if kikanchu then true else nil
		if kaishi then
			sendNotice(gundan, "Kikan", gundan.saihensaki)
		end
		local ima = GundanNotice.yosuOf(gundan.jotai, gundan.reason)
		local mae = noticeYosu[gundan.id] or "Ikiteru"
		if ima == mae then
			continue
		end
		noticeYosu[gundan.id] = ima
		-- 戦場へ戻った（再起した）ら、次の撃破でまた倒した瞬間の知らせを出せるようにする（#213）
		local joninId = gundan.jonin
		if ima == "Ikiteru" then
			GundanService.sokuShirase[gundan.id] = nil
			if joninId then
				GundanService.taihiFudaNashi[joninId] = nil
			end
		end
		-- 幻として消えた上忍（JoninService.kesu。#159 の PM判断 2026-11-27）は、様子の記録だけ進めて、本人の台詞も
		-- 撃破の知らせも出さない
		if joninId and JoninService.isKieta(joninId) then
			log(`知らせ（軍団 {gundan.id}）: 幻として消えた上忍なので送らない`)
			continue
		end
		-- 敵将の退場（再起できない最終の離脱）は撃破の知らせ（#138 の PM判断 2026-10-23 20:10）
		local kind = GundanNotice.kindFor(mae, ima, gundan.gun, PLAYER_GUN)
		-- 敵将の撃破の札「〜を撃破！」は、倒れた本人の台詞より先に送る（#213 の PM判断 2026-12-01 17:30・2026-12-02 09:55
		-- 「将を倒した時の帯は 札 → 討ち取りの台詞 → 本人の台詞」。画面は届いた順に帯へ入れるので、本人の最終離脱の台詞が先に届くと、
		-- 空いていた帯を台詞が取って札が 1 本分遅れた。2026-12-01 の通しで 37 秒後）。段の効果で先に出した撃破の知らせ
		-- （gekihaShirase）は下で重ねない
		local sakiFuda: GundanNotice.Notice? = nil
		if kind == "Uchitori" and not GundanService.sakiShirase[gundan.id] then
			sakiFuda = sendNotice(gundan, kind, nil)
		end
		-- 倒れた上忍本人の一時退避と最終離脱の台詞（#125 の PM判断 2026-11-05 21:22。移りごとに1回）
		if joninId then
			SenkyoSerifuService.yosuChanged(joninId, mae, ima)
		end
		if not kind then
			continue
		end
		-- 今の撃破で「{名前}を撃破！」を送った将の退避の札（「{名前}が一時退避」と「予備兵なし」）は送らない（#213 の
		-- PM判断 2026-12-02 09:55「同じ将に『撃破！』と『一時退避』は食い違う。同じ撃破で 2 枚出さない」。様子の記録と
		-- 上の本人の台詞の判断は済ませてある。撃破の札を送っていない将の退避の札は今までどおり送る）
		if GundanNotice.gekihaZumiOf(kind, GundanService.sokuShirase[gundan.id] == true) then
			log(
				`知らせ（軍団 {gundan.id}）: {kind} は、今の撃破で撃破の札を送ったので送らない`
			)
			continue
		end
		-- 窮地で囲まれている間に倒された将の退避の札も送らない（#339。代わりに「{名前}が敗走！」が出る。同じ決まり）
		if GundanNotice.gekihaZumiOf(kind, joninId ~= nil and GundanService.taihiFudaNashi[joninId] == true) then
			log(
				`知らせ（軍団 {gundan.id}）: {kind} は、窮地の「敗走」の札が代わりに出るので送らない`
			)
			continue
		end
		-- このステージで退避・撤退の札を出さない人物（Stages.luau の tettaiFudaNashi。人物で見る。#224）の札は送らない
		-- （様子の記録と上の本人の台詞の判断、最終離脱の進行は済ませてある。敵将の撃破の札は下で今までどおり送る）
		if joninId and GundanNotice.damaruOf(kind, Stages.tettaiFudaNashiKa(stageId, joninId)) then
			log(
				`知らせ（軍団 {gundan.id}）: {kind} は、このステージで退避・撤退の札を出さない人物なので送らない`
			)
			continue
		end
		-- 再出撃は戻った拠点を添える（再起した上忍は再編先を持たないので、再起の記録から。#181 の PM判断 2026-10-23 20:00）
		local saki = if kind == "Saishutsugeki" then gundan.saihensaki or saikisakiOf(current, gundan.id) else nil
		-- 段の効果で先に出した撃破の知らせ（gekihaShirase。#159 の PM判断 2026-11-27 13:20）は重ねない。撃破した人の台詞も
		-- 先の知らせと一緒に出してあるので、ここでは出さない（2026-11-27 の Studio で、知らせの 9 秒後に台詞だけが出た）
		if kind == "Uchitori" and not sakiFuda then
			log(`知らせ（軍団 {gundan.id}）: 撃破は段の効果で先に知らせたので送らない`)
			continue
		end
		local notice = sakiFuda or sendNotice(gundan, kind, saki)
		if kind == "Uchitori" then
			-- 撃破したプレイヤーのキャラクターの台詞（帰属は退場の前の最後の撃破）。直接の最終撃破なら、同じ撃破の戦況の台詞
			-- （戦況の台詞 Gekiha と差し込み）を省く印を付ける（#125 の PM判断 2026-11-05 22:59）
			local kekka = UchitoriService.kakutei(gundan.id, notice.name)
			if joninId then
				SenkyoSerifuService.uchitoriKakutei(joninId, mae, ima, kekka)
			end
		end
	end
end

-- 帳簿の外の部隊（付いてくる人物の部隊とハヤテの直属隊。ButaiService の goei）の、軍 gun の今の兵の合計（#200。
-- Gundan.sotoHeiOf）。人物がまだ戦場に出ていない（出番の前の）部隊は数えず、人物が付いた時から足す（ButaiService.debanMaeOf。
-- #200 の PM判断 2026-11-28）。sotoShoki は、数えた部隊ごとの、この出撃で見た一番多い兵数（sotoSaidai。補充が無いので、数え
-- 始めた時の兵数）の合計。開始時の数で、出番の前だった部隊が加わるとその分だけ増える（全滅した部隊の分も残す）
GundanService.sotoShoki = {} :: { [Gun.Gun]: number }
GundanService.sotoSaidai = {} :: { [string]: number }
function GundanService.sotoHei(gun: Gun.Gun): number
	local soto: { { gun: Gun.Gun, heisu: number, debanMae: boolean? } } = {}
	for _, butai in ButaiService.list() do
		if ButaiService.goeiOf(butai.id) ~= nil then
			local debanMae = ButaiService.debanMaeOf(butai.id)
			table.insert(soto, { gun = butai.gun, heisu = butai.heisu, debanMae = debanMae })
			local mae = GundanService.sotoSaidai[butai.id] or 0
			if butai.gun == gun and not debanMae and butai.heisu > mae then
				GundanService.sotoSaidai[butai.id] = butai.heisu
				GundanService.sotoShoki[gun] = (GundanService.sotoShoki[gun] or 0) + butai.heisu - mae
			end
		end
	end
	return Gundan.sotoHeiOf(soto, gun)
end

-- 総兵力と、部隊と上忍の軍団の様子を複製する。総兵力は、帳簿の総兵力に帳簿の外の部隊の兵を足した数（#200）
local function publish(current: Gundan.State)
	workspace:SetAttribute(GundanService.SHIKEN_ATTRIBUTE, true)
	for _, gun in Gun.list do
		workspace:SetAttribute(
			GundanService.SOHEIRYOKU_ATTRIBUTES[gun],
			Gundan.soheiryokuOf(current, gun) + GundanService.sotoHei(gun)
		)
	end
	local butaiFolder = ReplicatedStorage:FindFirstChild(ButaiService.FOLDER)
	if butaiFolder then
		for _, child in butaiFolder:GetChildren() do
			setGundanAttributes(child, Gundan.ofButai(current, child.Name))
		end
	end
	local joninFolder = ReplicatedStorage:FindFirstChild(JoninService.FOLDER)
	if joninFolder then
		for _, child in joninFolder:GetChildren() do
			local gundan = Gundan.ofJonin(current, child.Name)
			setGundanAttributes(child, gundan, if gundan then Gundan.heiryokuOf(current, gundan) else nil)
		end
	end
	published = true
	-- 上忍の一時退避と再出撃は、複製するのと同じ時に知らせる（出来事の処理の中と、部隊を進める間隔の終わり）
	notifyChanges(current)
end

-- 部隊を進める間隔の外の出来事で軍団の状態が変わったら、戦闘のフェーズの間はすぐ書き直す
local function publishNow()
	local current = state
	if current and StageService.getPhase() == "Battle" then
		publish(current)
	end
end

-- 複製した Attribute を外す
local function unpublish()
	if not published then
		return
	end
	published = false
	workspace:SetAttribute(GundanService.SHIKEN_ATTRIBUTE, nil)
	for _, gun in Gun.list do
		workspace:SetAttribute(GundanService.SOHEIRYOKU_ATTRIBUTES[gun], nil)
	end
	clearAttributesIn(ButaiService.FOLDER)
	clearAttributesIn(JoninService.FOLDER)
end

-- 部隊の兵数を帳簿に合わせる。帳簿に無い部隊は合わせない
local function sync(current: Gundan.State, butai: Butai.Butai)
	if not Gundan.ofButai(current, butai.id) then
		return
	end
	local loss, problem = Gundan.douki(current, butai.id, butai.heisu)
	if problem then
		addMondai(problem)
	elseif loss > 0 then
		log(`部隊 {butai.id} の兵数 {butai.heisu}（損耗 {loss}）`)
	end
end

-- 部隊を外す前（ButaiService.setRemoveHook）。外す前の兵数で合わせてから、外し方に沿って帳簿から外す
local function onRemoving(butai: Butai.Butai, mode: ButaiService.RemoveMode)
	-- 待っていた増援なら、外し方（返却・敗走）と外す前の兵数で待ちを閉じる（#114 の PM判断 2026-10-27 13:51 の3）。帳簿が無いときも、
	-- 後の処理が失敗したときも閉じるよう先に呼ぶ（閉じずに部隊が消えると、決着の打ち切りで残りの兵数 nokori が引けない。#181）
	ZoenService.forget(butai.id, mode, butai.heisu)
	local current = state
	if not current then
		return
	end
	-- 再編と再編中断で差し替えていた目的地と、方針の判断・着いた拠点を残さない（同じ部隊 ID で作り直す再編の部隊に、
	-- 古い差し替えや前の部隊の判断を効かせない。陥落の敗走で先に帳簿から外した部隊も）
	HoshinService.forgetButai(butai.id)
	local gundan = Gundan.ofButai(current, butai.id)
	if not gundan then
		return
	end
	sync(current, butai)
	local rest = Gundan.removeButai(current, butai.id, mode)
	log(
		`部隊 {butai.id} を外した（{if mode == "Henkyaku" then "返却" else "敗走"} {rest}）。軍団 {gundan.id} は {gundan.jotai}`
	)
	-- 上忍が部隊を失ったことを、次の間隔を待たずに上忍の軍団の様子へ書く
	publishNow()
end

-- 補充を求められた軍団の結果を記録に渡す。予備兵が 0 で出せなければ時刻を残し（記録の「予備兵 0 で補充できない秒数」）、
-- 出せたら外す
local function markHoju(gundan: Gundan.Gundan, want: number, moved: number)
	if moved > 0 then
		hojuMachiAt[gundan.id] = nil
	elseif want > 0 and gundan.yobihei <= 0 then
		hojuMachiAt[gundan.id] = os.clock()
	end
end

-- 拠点の補充と守備の部隊を作る量（KyotenService.setHojuProvider）
local function hojuOf(kyotenId: string, gun: Gun.Gun, butaiId: string, want: number, create: boolean): number
	local current = state
	if not current then
		return want
	end
	if create then
		-- 守備を出す軍団。開始時から持つ拠点はその拠点の守備の軍団、陥落の後に取った拠点は取った軍の首領の軍団（#134 の PM判断
		-- 2026-10-24 JST）。陥落した側の守備の軍団は予備兵を失っている
		-- 拠点の兵は予備兵を使わずに無償で出す（Gundan 節の KyotenHojuMugen。本人 2026-11-14・11-15）
		local moved, moto = Gundan.kyotenShubi(current, kyotenId, gun, butaiId, want)
		if moto then
			markHoju(moto, want, moved)
		end
		if moved > 0 then
			log(
				`拠点 {kyotenId} の守備の部隊 {butaiId} を軍団 {(moto :: Gundan.Gundan).id} の予備兵から {moved} で作った`
			)
		end
		return moved
	end
	-- 帳簿の外の部隊（窓口の AddButai）は補充しない
	local gundan = Gundan.ofButai(current, butaiId)
	if not gundan then
		return 0
	end
	local moved = Gundan.kyotenHoju(current, butaiId, want)
	markHoju(gundan, want, moved)
	if moved > 0 then
		log(`拠点 {kyotenId} の部隊 {butaiId} に予備兵から {moved} を補充した`)
	end
	return moved
end

-- 部隊 butaiId（拠点の守備の部隊）へ、拠点の補充と同じ帳簿の決まりで want まで足せる兵数を返し、帳簿に書く（#247 の援軍の門。
-- Gundan.kyotenHoju。拠点の兵を切り離す間は無償）。呼ぶ側が、返した数だけ部隊の兵数を増やす。帳簿を使わないステージは want、
-- 帳簿に無い部隊は 0
function GundanService.kyotenHoju(butaiId: string, want: number): number
	local current = state
	if not current then
		return want
	end
	if not Gundan.ofButai(current, butaiId) then
		return 0
	end
	local moved = Gundan.kyotenHoju(current, butaiId, want)
	if moved > 0 then
		log(`部隊 {butaiId} に援軍の門から {moved} を補充した`)
	end
	return moved
end

-- 帳簿を使うステージに出撃しているか
function GundanService.isActive(): boolean
	return state ~= nil
end

-- 拠点 kyotenId の補充に使う軍団の予備兵と軍団 ID（帳簿を使うステージだけ。#134 の補充のテンポの記録の場面と、窓口の
-- DumpKyoten の補充元の帳簿）。補充を受ける部隊 butaiId が帳簿にあればその部隊の軍団、無ければ拠点の軍 gun の守備を出す軍団
-- （Gundan.hojuMotoOf。開始時から持つ拠点はその拠点の守備の軍団（本陣は首領の軍団）、陥落の後に取った拠点は取った軍の首領の
-- 軍団。#134 の PM判断 2026-10-24 JST）。帳簿を使うのに軍団が無いか退場していれば予備兵 0（軍団 ID は nil）、帳簿を使わない
-- ステージでは両方 nil
function GundanService.hojuYobiheiOf(kyotenId: string, gun: Gun.Gun, butaiId: string?): (number?, string?)
	local current = state
	if not current then
		return nil, nil
	end
	local gundan = if butaiId then Gundan.ofButai(current, butaiId) else nil
	gundan = gundan or Gundan.hojuMotoOf(current, kyotenId, gun)
	if not gundan then
		return 0, nil
	end
	return gundan.yobihei, gundan.id
end

-- 部隊が属する軍団の ID（帳簿を使うステージだけ。帳簿に無い部隊（窓口の AddButai など）と、帳簿を使わないステージでは nil。
-- 窓口の DumpKyoten の守備の部隊ごとの帳簿。#134）
function GundanService.gundanIdOf(butaiId: string): string?
	local current = state
	local gundan = if current then Gundan.ofButai(current, butaiId) else nil
	return if gundan then gundan.id else nil
end

-- 補充を求められて予備兵が 0 だった軍団 ID の集まり。KyotenService は守備が 0 の拠点の補充を Kyoten 節の HojuMachi ごとに
-- （攻めている拠点の補充（#134 の比べる設定の B）の間は今の B の間隔ごとにも）求め直すので、最後に求められてから、その一番長い
-- 間隔（KyotenService.hojuMotomeKankaku）と進める間隔（TickInterval）を過ぎていなければ、まだ求めているとみなす
local function hojuMachiOf(now: number): { [string]: boolean }
	local result: { [string]: boolean } = {}
	local limit = KyotenService.hojuMotomeKankaku() + Config.Kyoten.TickInterval
	for id, at in hojuMachiAt do
		if now - at <= limit then
			result[id] = true
		end
	end
	return result
end

-- 再編を打ち切った軍団（#181 の PM判断 2026-10-23 00:38。前は再編中断にして、ほかの再編先を選び直させた）の上忍と部隊を、
-- 今の方針に戻す。率いる部隊があれば、再編先にとどめる差し替えを外して方針に戻し（定員に足りない兵は増援が来る）、部隊を失った
-- 上忍なら #102 の前の判断を捨てて歩みを止める（増援か突撃の単騎の判断で動く）
local function onUchikiri(gundan: Gundan.Gundan, abandoned: string, reason: Gundan.Reason)
	log(`軍団 {gundan.id} の再編を打ち切った（{abandoned}: {reason}。{gundan.jotai}）`)
	local led = gundan.butai
	if led and ButaiService.get(led) then
		HoshinService.release(led)
	end
	local joninId = gundan.jonin
	if joninId then
		-- 率いていた部隊を陥落の敗走で失った上忍にも、古い判断を使わせない
		HoshinService.forgetJonin(joninId)
		if JoninService.isStranded(joninId) then
			JoninService.stopKikan(joninId)
		end
	end
end

-- 陥落の後片付けの前（KyotenService.setKanrakuHook）。範囲の中の部隊の兵数を合わせてから、陥落の帳簿をつける。
-- その拠点を再編先にしていた上忍の軍団は再編中断（拠点喪失）になるので、選び直させる
local function onKanraku(kyotenId: string, previous: Gun.Gun, haisoButai: { string })
	local current = state
	if not current then
		return
	end
	for _, id in haisoButai do
		local butai = ButaiService.get(id)
		if butai then
			sync(current, butai)
		end
	end
	local affected: { Gundan.Gundan } = {}
	for _, gundan in Gundan.list(current) do
		if gundan.kind == "Jonin" and gundan.gun == previous and gundan.saihensaki == kyotenId then
			table.insert(affected, gundan)
		end
	end
	local before = #current.kiroku.kanraku
	local lost = Gundan.kanraku(current, kyotenId, previous, haisoButai, os.clock())
	local record = current.kiroku.kanraku[before + 1]
	log(
		`拠点 {kyotenId} が {previous} から陥落: まとめて {lost} 減った（敗走 {if record
			then record.haiso
			else 0}・陥落 {if record then record.kanraku else 0}）`
	)
	-- 相手の制圧で切れた後の再接続で選んでいた拠点を取り返した（取った軍の、経路なしの待ちの記録に残す）
	for _, id in Gundan.keiroTorikaeshi(current, kyotenId, Gun.opponentOf(previous), os.clock()) do
		log(`軍団 {id} が再接続の拠点 {kyotenId} を取り返した`)
	end
	for _, gundan in affected do
		if gundan.saihensaki == nil then
			onUchikiri(gundan, kyotenId, "Soshitsu")
		end
	end
	-- 拠点喪失の再編中断を、上忍が部隊を失ったと知らせる前に書く（古い再編先を「再編中（…）」と残さない）
	publishNow()
end

-- 伏兵部隊の兵数（FukuheiService.setHeisuProvider）。プレイヤーが使ったら首領の軍団、上忍か首領が使ったらその軍団から
local function fukuheiOf(context: HikeiService.Context, butaiId: string, want: number): (number, Hikei.UseFailure?)
	local current = state
	if not current then
		return want, nil
	end
	local characterId = if context.player then nil else (context.jonin or context.user)
	local moved, failure = Gundan.fukuhei(current, context.gun, characterId, butaiId, want)
	if moved <= 0 then
		log(`伏兵 {butaiId}（{context.userName}）は不発: {failure or "?"}`)
		return 0, "NoYobihei"
	end
	log(`伏兵 {butaiId}（{context.userName}）を予備兵から {moved} で出した`)
	return moved, nil
end

-- 上忍と首領が倒れた（JoninService.defeated）。attacker は撃破の帰属（体力を 0 にした攻撃のプレイヤー。AI なら nil）
local function onDefeated(id: string, attacker: Player?)
	local current = state
	if not current then
		return
	end
	local gundan = Gundan.ofJonin(current, id)
	if not gundan or gundan.kind ~= "Jonin" then
		return
	end
	local led = gundan.butai
	-- 残った兵が敗走する印のある軍団（#212 の無限の追手。Gundan.luau の gekihaHaiso）は、先に軍団の部隊を敗走で外す。
	-- 下の gekiha でその場で退場し、「〜を撃破！」が今出る（予備兵なしの一時退避を挟まない）
	if gundan.gekihaHaiso and gundan.jotai ~= "Saikimachi" and gundan.jotai ~= "Taijo" then
		GundanService.haisoSaseru(gundan.id)
	end
	-- 合流する前の増援の部隊は、上忍なしの部隊として残す（撃破の前に一覧を取る。帳簿の印は gekiha が外す）
	local zoen = Gundan.zoenListOf(gundan)
	-- 撃破の損耗（#533）を引く前に、まだ帳簿に合わせていない戦場の減りを、今までの理由で数えておく
	for butaiId in table.clone(gundan.heisu) do
		local butai = ButaiService.get(butaiId)
		if butai then
			sync(current, butai)
		end
	end
	local jotai, counted, heri = Gundan.gekiha(current, gundan.id, os.clock())
	-- 帳簿が部隊から引いた分を、戦場の部隊からも引く（拠点の耐久には数えない。撃破数にも入らない）。兵が 0 になった部隊は、
	-- 部隊を進める次の間隔で外れる
	for _, item in heri do
		ButaiService.changeHeisu(item.butai, -item.amount, true)
	end
	if counted then
		ZoenService.onGekiha(gundan, zoen, os.clock())
	end
	-- 最終撃破の台詞に使う撃破の帰属を、退場の知らせ（publishNow）より先に渡す（重ねての知らせでは覚え直さない。#138）
	UchitoriService.gekiha(gundan.id, attacker, counted)
	-- 予備兵が無くて再起できない敵将は、残った兵が尽きる（退場）のを待たずに、倒した瞬間に「{名前}を撃破！」と撃破した
	-- 人の台詞を出す（#213 の PM判断 2026-11-30。本人 2026-11-30「歓声と同じく出す」。GundanNotice.sokuUchitoriOf。
	-- ステージ・人物・段では分けない）。段の効果で先に出していれば重ねない
	if
		counted
		and not GundanService.sakiShirase[gundan.id]
		and not GundanService.sokuShirase[gundan.id]
		and GundanNotice.sokuUchitoriOf(
			GundanNotice.yosuOf(gundan.jotai, gundan.reason),
			gundan.gun,
			PLAYER_GUN,
			JoninService.isKieta(id)
		)
	then
		GundanService.sokuShirase[gundan.id] = true
		local notice = sendNotice(gundan, "Uchitori", nil)
		UchitoriService.kakutei(gundan.id, notice.name)
	end
	if led then
		-- 再編の間に再編先にとどめていた部隊と、再編中断で向かわせていた部隊は、上忍なしで方針に戻す（とどめていなければ
		-- 何もしない。理由は次の判断まで選び直しにして、再編・再編中断を残さない）
		HoshinService.release(led)
	end
	log(
		`上忍 {id} の撃破: 軍団 {gundan.id} は {jotai or "?"}{if gundan.reason
			then `（{gundan.reason}）`
			else ""}{if counted then "" else "（重ねての知らせ。数えない）"}`
	)
	publishNow()
end

-- 再起先に選ばせない拠点 → 拠点の ID（#666。落ちた橋の手前の岸に戻すと、川を渡れず取り残される。HashiService が書く）。ほかに
-- 使える拠点が無ければ、倒れたまま待つ
GundanService.saikiDame = {} :: { [string]: boolean }

-- 再起先を選ぶときの、軍 gun から見た拠点の中身
local function kouhoOf(gun: Gun.Gun): { Gundan.Kouho }
	local list = KyotenService.list()
	local honjin: Butai.Point? = nil
	for _, kyoten in list do
		if kyoten.honjin and kyoten.gun == gun then
			honjin = KyotenService.centerOf(kyoten.id)
		end
	end
	local result: { Gundan.Kouho } = {}
	for _, kyoten in list do
		local center = KyotenService.centerOf(kyoten.id)
		if not center then
			continue
		end
		table.insert(result, {
			id = kyoten.id,
			gun = kyoten.gun,
			honjin = kyoten.honjin,
			anzen = KyotenService.kogekiOf(kyoten.id) == 0 and not GundanService.saikiDame[kyoten.id],
			renketsu = not KyotenService.isKoritsu(kyoten.id),
			kyori = if honjin then Butai.distance(center, honjin) else 0,
		})
	end
	return result
end

-- 再起待ちの上忍を、再起できるようになったら再起先に戻す
local function stepSaiki(current: Gundan.State, gundan: Gundan.Gundan, jonin: Jonin.Jonin, now: number)
	if not Gundan.isSaikiReady(gundan, now) then
		return
	end
	-- 再起を待たせる将（配置の部隊の saikiMatsu）が戦場に立っている間は、戻さない
	local matsu = if gundan.saikiMatsu then JoninService.get(gundan.saikiMatsu) else nil
	if matsu and not Jonin.isDefeated(matsu) then
		return
	end
	-- 再起先の候補の並び（配置の部隊の saikiSaki。#366）のある軍団は、並びの中の自分の軍の安全な最初の拠点を先に選ぶ
	local saki, reason = Gundan.saikisakiOf(kouhoOf(gundan.gun), gundan.gun, gundan.saikiSaki)
	local rate, failure = Gundan.saiki(current, gundan.id, saki, now, reason)
	if not rate or not saki then
		if failure then
			log(
				`上忍 {jonin.id} は再起できない: {failure}{if gundan.reason
					then `（{gundan.reason}）`
					else ""}`
			)
		end
		return
	end
	local center = KyotenService.centerOf(saki) or jonin.position
	-- 再起先の中心の近くにほかの将（両軍。倒れていない）がいれば、体が重ならないよう中心からずらす（#196。KaseiJonin.akiOf）
	local hani = KyotenService.rangeOf(saki)
	local sakiNoSho: { Jonin.Point } = {}
	for _, other in JoninService.list() do
		if other.id ~= jonin.id and not Jonin.isDefeated(other) then
			table.insert(sakiNoSho, other.position)
		end
	end
	center = KaseiJonin.akiOf(
		center,
		if hani then hani.sizeX else 0,
		if hani then hani.sizeZ else 0,
		sakiNoSho,
		Config.Kasanari.SaikiHanare
	)
	JoninService.saiki(jonin.id, saki, center, rate)
	-- 段の途中で持ち場に出た隊（配置の machi と mochiba）の将は、出た所へ戻らずに配置の方針で動く（#694）
	HoshinService.saikiUgokidasu(gundan.id)
	-- 再起先にとどめない（#181 の PM判断 2026-10-23 20:00「再起後も自然増援へ統一」。前は再起先を #102 の合流先にもして、
	-- 再編を終えるまで再起先で予備兵から部隊を立て直した）。増援（予備兵が残った）か突撃の単騎の判断（HoshinService）で
	-- 今の方針のまま進軍・交戦し、増援は ZoenService が送る
	log(
		`上忍 {jonin.id} が {saki} に再起（{gundan.saikiCount} 回目、予備兵 {gundan.yobihei}、状態 {gundan.jotai}）`
	)
end

-- 再編。再編先の中で、安全で交戦していなければ、予備兵から率いる部隊へ移す
local function stepSaihen(current: Gundan.State, gundan: Gundan.Gundan, jonin: Jonin.Jonin, now: number)
	local saki = gundan.saihensaki
	local kyoten = if saki then KyotenService.get(saki) else nil
	local led = gundan.butai
	local ledButai = if led then ButaiService.get(led) else nil
	local position = if ledButai then ledButai.position else jonin.position
	local susumeru = saki ~= nil
		and kyoten ~= nil
		and kyoten.gun == gundan.gun
		and KyotenService.contains(saki, position)
		and KyotenService.kogekiOf(saki) == 0
		and not (led and ButaiService.aiteOf(led))
	local move = Gundan.saihenStep(current, gundan.id, now, susumeru)
	if move and saki then
		if move.created then
			local created = ButaiService.add({
				id = move.butai,
				gun = gundan.gun,
				heisu = move.amount,
				position = { x = jonin.position.x, z = jonin.position.z },
				jonin = jonin.id,
				kyoten = saki,
			})
			if created then
				JoninService.setButai(jonin.id, created.id)
				HoshinService.inheritHoshin(created.id, gundan.id)
				-- 再編を終えるまで再編先にとどめる（部隊の理由は再編）
				HoshinService.overrideKyoten(created.id, saki, nil, "Saihen")
				log(`上忍 {jonin.id} が {saki} で部隊 {created.id} を予備兵から {move.amount} で作った`)
			else
				-- 戦場に出せなければ予備兵へ戻す
				Gundan.removeButai(current, move.butai, "Henkyaku")
			end
		else
			ButaiService.changeHeisu(move.butai, move.amount)
			log(`上忍 {jonin.id} の部隊 {move.butai} に予備兵から {move.amount} を移した（再編）`)
		end
	end
	local after = gundan.butai
	if gundan.jotai == "Kenzai" and after then
		-- 再編を終えたら方針に戻す（次の判断までの理由は選び直し。同じ間隔の終わりに健在を書く）
		HoshinService.release(after)
		log(`上忍 {jonin.id} の再編を終えた（部隊 {after}、予備兵 {gundan.yobihei}）`)
	end
end

-- 拠点が軍 gun にとって危険か。相手の部隊（敵軍の拠点では出撃したプレイヤーも）が範囲の中にいるか、相手の部隊のデータが
-- 中心から Hoshin 節の AnzenDistance の中にいる（#102 の合流先の安全と同じ。潜んでいる伏兵部隊は数えない）。
-- #102 の判断が再編先を替えたときに、替えた理由を決めるのに使う
local function kikenOf(kyotenId: string, gun: Gun.Gun): boolean
	if KyotenService.kogekiOf(kyotenId) > 0 then
		return true
	end
	local center = KyotenService.centerOf(kyotenId)
	if not center then
		return true
	end
	local opponent = Gun.opponentOf(gun)
	for _, butai in ButaiService.list() do
		if
			butai.gun == opponent
			and butai.heisu > 0
			and not butai.fukuhei
			and Butai.distance(butai.position, center) < Config.Hoshin.AnzenDistance
		then
			return true
		end
	end
	return false
end

-- 再編先の様子（Gundan.mitooshi に渡す）。危険は、相手の部隊（敵軍の拠点では出撃したプレイヤーも）が範囲の中にいること
local function sakiJokyoOf(kyotenId: string, gun: Gun.Gun): Gundan.SakiJokyo
	local kyoten = KyotenService.get(kyotenId)
	return {
		mochi = kyoten ~= nil and kyoten.gun == gun,
		renketsu = not KyotenService.isKoritsu(kyotenId),
		kiken = KyotenService.kogekiOf(kyotenId) > 0,
	}
end

-- 再編を再開してよいほど安全か（自分の軍が持ち、孤立せず、相手の部隊が範囲の中にいない。再編を進める条件と、危険が続いたら
-- 再編中断にする条件と同じ危険で見る。選び直す先は #102 の選び方で、AnzenDistance の中に相手の部隊がいない拠点から選ぶ）
local function anzenOf(kyotenId: string, gun: Gun.Gun): boolean
	local jokyo = sakiJokyoOf(kyotenId, gun)
	return jokyo.mochi and jokyo.renketsu and not jokyo.kiken
end

-- #102 の判断が再編先を替えたとき（前の再編先が使えなくなった）の、再編中断の理由。前の再編先を失った・孤立した・危険なら
-- その理由、どれでもなければ道が切れた（NoRoute）
local function chudanRiyuOf(kyotenId: string, gun: Gun.Gun): Gundan.Reason
	local jokyo = sakiJokyoOf(kyotenId, gun)
	if not jokyo.mochi then
		return "Soshitsu"
	elseif not jokyo.renketsu then
		return "Koritsu"
	elseif kikenOf(kyotenId, gun) then
		return "Kiken"
	end
	return "NoRoute"
end

-- #102 の判断（合流先の拠点か、待つ理由）を再編先として帳簿に渡す。再編中に判断が別の拠点か「待つ」に替わったら、
-- 前の再編先の様子で理由を決めて再編中断にしてから渡す
local function applyDecision(current: Gundan.State, gundan: Gundan.Gundan, decision: Hoshin.JoninDecision, now: number)
	local saki = gundan.saihensaki
	local target = if decision.kind == "Kyoten" then decision.kyoten else nil
	local wait: Gundan.Reason? = if decision.riyu == "KeiroNashi"
		then "NoRoute"
		elseif decision.riyu == "Kiken" then "Kiken"
		else nil
	if not target and not wait then
		return
	end
	if target then
		local jokyo = sakiJokyoOf(target, gundan.gun)
		if not jokyo.mochi or not jokyo.renketsu then
			-- 失ったか孤立した拠点を指す古い判断は使わず、次の判断を待つ
			return
		end
	end
	if saki and target ~= saki and gundan.jotai ~= "KikanFuno" then
		local reason = chudanRiyuOf(saki, gundan.gun)
		local before = gundan.jotai
		local after = Gundan.chudan(current, gundan.id, reason, now)
		if after ~= before then
			onUchikiri(gundan, saki, reason)
			return
		end
	end
	local before = gundan.saihensaki
	Gundan.setSaihensaki(current, gundan.id, target, wait, now)
	if gundan.saihensaki ~= before then
		log(
			`軍団 {gundan.id} の再編先を {gundan.saihensaki or `なし（{wait}）`} にした（{gundan.jotai}）`
		)
	end
end

-- 部隊を失った上忍の軍団。#102 の合流の判断の合流先を再編先にし、実際に歩いて再編先の中に着いたとき（道筋を歩き終えて、
-- 上忍の位置が再編先の範囲の中にある）だけ着いたことにする。部隊を失ったときにもう再編先の中にいた上忍は、歩かずに着いている。
-- 再編中断で選び直した先は、着いて安全を確かめた後だけ再編を再開する
local function stepStranded(current: Gundan.State, gundan: Gundan.Gundan, jonin: Jonin.Jonin, now: number)
	local decision = HoshinService.joninDecisionOf(jonin.id)
	if decision then
		applyDecision(current, gundan, decision, now)
	end
	local saki = gundan.saihensaki
	if
		(gundan.jotai == "Kikan" or gundan.jotai == "SaihenChudan")
		and saki
		and JoninService.kikanKyotenOf(jonin.id) == nil
		and KyotenService.contains(saki, jonin.position)
	then
		local chudan = gundan.jotai == "SaihenChudan"
		local arrived = Gundan.tochaku(current, gundan.id, now, not chudan or anzenOf(saki, gundan.gun))
		if arrived ~= "SaihenChudan" then
			log(`上忍 {jonin.id} が再編先 {saki} に着いた（{arrived or "?"}）`)
		end
	end
end

-- 上忍が部隊を率いたまま再編中断した軍団。部隊ごと、合流先と同じ選び方で選んだ拠点へ道に沿って向かわせ（上忍は部隊について
-- いく）、着いて安全を確かめたら、同じ予備兵から再編を再開して再編先にとどめる（予備兵が無ければ、率いる部隊のまま健在に戻す）
local function stepChudanButai(current: Gundan.State, gundan: Gundan.Gundan, butai: Butai.Butai, now: number)
	if not HoshinService.isGouryu(butai.id) then
		HoshinService.overrideGouryu(butai.id, "SaihenChudan")
	end
	local decision = HoshinService.gouryuDecisionOf(butai.id)
	if decision then
		applyDecision(current, gundan, decision, now)
	end
	local saki = gundan.saihensaki
	if
		gundan.jotai ~= "SaihenChudan"
		or not saki
		or butai.kyoten ~= saki
		or butai.mokutekichi ~= nil
		or not KyotenService.contains(saki, butai.position)
	then
		return
	end
	local arrived = Gundan.tochaku(current, gundan.id, now, anzenOf(saki, gundan.gun))
	if arrived == "Saihen" then
		-- 再編を終えるまで再編先にとどめる
		HoshinService.overrideKyoten(butai.id, saki, nil, "Saihen")
		log(`部隊 {butai.id} が再編先 {saki} に着き、再編を再開した（予備兵 {gundan.yobihei}）`)
	elseif arrived == "Kenzai" then
		HoshinService.release(butai.id)
		log(
			`部隊 {butai.id} が {saki} に着いた。予備兵が無いので、今の兵数 {butai.heisu} のまま方針に戻した`
		)
	end
end

-- 上忍の軍団を1つ進める
local function stepJonin(current: Gundan.State, gundan: Gundan.Gundan, now: number)
	local joninId = gundan.jonin
	local jonin = if joninId then JoninService.get(joninId) or JoninService.hanareta[joninId] else nil
	if not joninId or not jonin then
		return
	end
	local jotai = gundan.jotai
	if JoninService.isRidatsu(joninId) then
		-- 船に乗る・戦場を離れる将（#668）の軍団は、再起・再編・新しい増援を起こさない。もう走っている増援は、残って戦う隊へ
		-- 合流させる（隊が無ければ何もしない）
		if gundan.butai and ButaiService.get(gundan.butai) then
			ZoenService.step(current, gundan, jonin, now, true)
		end
		return
	end
	if jotai == "Saikimachi" then
		-- 再起したら、同じ間隔から増援の手配を始める（#181 の PM判断 2026-10-23 20:00。再起は増援か突撃に移る）
		stepSaiki(current, gundan, jonin, now)
		jotai = gundan.jotai
	end
	-- 健在・増援・突撃は再編先を持たず、増援が将へ駆けつける（#181 の PM判断 2026-10-23 00:38）。部隊を率いない上忍の行き先は
	-- 単騎の判断（HoshinService）で決める
	if jotai == "Kenzai" or jotai == "Zoen" or jotai == "Totsugeki" then
		ZoenService.step(current, gundan, jonin, now)
		return
	end
	if jotai == "Taijo" or jotai == "Saikimachi" then
		return
	end
	-- 再編先を見直す（失った・孤立したらすぐ、危険が続いたら再編を打ち切る）
	local saki = gundan.saihensaki
	if saki then
		local reason = Gundan.mitooshi(current, gundan.id, sakiJokyoOf(saki, gundan.gun), now)
		if reason then
			onUchikiri(gundan, saki, reason)
			if gundan.jotai ~= "Saihen" then
				return
			end
		end
	end
	local led = gundan.butai
	local ledButai = if led then ButaiService.get(led) else nil
	if gundan.jotai == "SaihenChudan" and ledButai then
		stepChudanButai(current, gundan, ledButai, now)
	elseif JoninService.isStranded(joninId) then
		stepStranded(current, gundan, jonin, now)
	end
	if gundan.jotai == "Saihen" then
		stepSaihen(current, gundan, jonin, now)
	end
end

-- 上忍の軍団から決まる単騎の様子（#181 の PM判断 2026-10-22 18:42・2026-10-23 00:38）。部隊を率いない上忍の軍団のうち、
-- 増援（予備兵か合流中の増援がある）は Zoen、突撃は Totsugeki、旧仕様の帰還不能と再編中断（上忍だけ。今は入らない）は Toppa。
-- ほかは nil（単騎で戦わない）
local function tankiModeOf(gundan: Gundan.Gundan): string?
	if gundan.kind ~= "Jonin" or gundan.butai ~= nil then
		return nil
	end
	if gundan.jotai == "Zoen" then
		return "Zoen"
	elseif gundan.jotai == "Totsugeki" then
		return "Totsugeki"
	elseif gundan.jotai == "KikanFuno" or (gundan.jotai == "SaihenChudan" and gundan.saihensaki == nil) then
		return "Toppa"
	end
	return nil
end

-- 上忍の軍団の単騎の様子を JoninService に渡す（変わったら出来事を出力に出す）
local function applyTanki(gundan: Gundan.Gundan)
	local joninId = gundan.jonin
	if not joninId then
		return
	end
	local mode = if JoninService.isRidatsu(joninId) then nil else tankiModeOf(gundan)
	if tankiYosu[gundan.id] ~= mode then
		tankiYosu[gundan.id] = mode
		log(
			`軍団 {gundan.id} の上忍 {joninId} の単騎: {mode or "なし"}（{gundan.jotai}、予備兵 {gundan.yobihei}）`
		)
	end
	JoninService.setTanki(joninId, mode)
end

-- 経路なしの待ち（向かえる再編先が無く待つ帰還不能と再編中断）の記録を、今の戦場の様子で進める。再編先を選ぶ前は
-- 合流先の判断の診断（HoshinService.shindanOf。場面・候補を外した理由・取り返せば向かえる相手の拠点）を、選んだ後は
-- 上忍（率いる部隊があれば部隊）の位置と、目的地へ動いているか（部隊は目的地があって交戦していない、上忍は歩いている）を渡す。
-- 相手の制圧で切れた後の再接続を使う間は、率いる部隊の再接続の判断（HoshinService.saisetsuzokuOf）と、部隊がその先の拠点の
-- 範囲の中にいるかも渡す
local function observeKeiro(current: Gundan.State, gundan: Gundan.Gundan, now: number)
	local record = Gundan.keiroOpenOf(current, gundan.id)
	local joninId = gundan.jonin
	if not record or not joninId then
		return
	end
	local led = gundan.butai
	local ledButai = if led then ButaiService.get(led) else nil
	local kansoku: Gundan.KeiroKansoku = { kosen = led ~= nil and ButaiService.aiteOf(led) ~= nil }
	if gundan.saihensaki == nil then
		local shindan = HoshinService.shindanOf(joninId, led)
		if shindan then
			-- 首領・挑発で差し替えられた上忍は場面を付けない（向かえる先の有無が分からない）
			kansoku.kireta = if shindan.bamen then true elseif shindan.decision.kind == "Kyoten" then false else nil
			kansoku.bamen = shindan.bamen
			kansoku.kouho = shindan.kouho
			kansoku.torikaeshi = shindan.torikaeshi
			kansoku.saki = shindan.decision.kyoten
		end
	end
	local jonin = JoninService.get(joninId)
	if ledButai then
		kansoku.position = ledButai.position
		kansoku.idochu = ledButai.mokutekichi ~= nil and ButaiService.aiteOf(ledButai.id) == nil
		local saisetsuzoku = HoshinService.saisetsuzokuOf(ledButai.id)
		if saisetsuzoku and saisetsuzoku.riyu then
			local saki = saisetsuzoku.kyoten
			kansoku.saisetsuzoku = {
				riyu = saisetsuzoku.riyu,
				saki = saki,
				naka = saki ~= nil and KyotenService.contains(saki, ledButai.position),
			}
		end
	elseif jonin then
		kansoku.position = jonin.position
		kansoku.idochu = JoninService.kikanKyotenOf(joninId) ~= nil
	end
	local bamen, fukkyu, ido = record.bamen, record.fukkyuKaisu, record.idoAt
	-- 前の観測の再接続の判断と、その先の拠点（出来事を出力に出すときに比べる）
	local function saisetsuzokuNow(): (string?, string?)
		local kiroku = record.saisetsuzoku
		local riyu = if kiroku then kiroku.riyu else nil
		if not kiroku or not riyu then
			return nil, nil
		end
		return riyu, if riyu == "Saisetsuzoku" then kiroku.saki else kiroku.taikyakuSaki
	end
	local riyuMae, sakiMae = saisetsuzokuNow()
	Gundan.keiroKansoku(current, gundan.id, now, kansoku)
	local riyuAto, sakiAto = saisetsuzokuNow()
	if riyuAto ~= riyuMae or sakiAto ~= sakiMae then
		log(
			`軍団 {gundan.id} の再接続の判断: {riyuAto or "使わない"}{if sakiAto
				then ` → {sakiAto}`
				else ""}（前は {riyuMae or "なし"}）`
		)
	end
	if record.bamen ~= bamen then
		log(
			`軍団 {gundan.id} は向かえる再編先が無く待つ（{record.bamen}・{record.riyu or "?"}、{if record.butai
				then "残った部隊あり"
				else "上忍だけ"}）`
		)
	end
	if record.fukkyuKaisu ~= fukkyu then
		log(`軍団 {gundan.id} の向かえる再編先が戻った（{record.fukkyuSaki or "?"}）`)
	end
	if record.idoAt ~= ido then
		log(`軍団 {gundan.id} が再編先 {record.saki or "?"} へ動き出した`)
	end
end

-- 拠点 ID から引く、今の持ち主の軍
local function ownersOf(): { [string]: Gun.Gun }
	local owners = {}
	for _, kyoten in KyotenService.list() do
		owners[kyoten.id] = kyoten.gun
	end
	return owners
end

-- ほかのサービスに渡した関数を外す（今までどおりの動きに戻す）
local function uninstall()
	ButaiService.setRemoveHook(nil)
	KyotenService.setHojuProvider(nil)
	KyotenService.setKanrakuHook(nil)
	KyotenService.setYobiheiProvider(nil)
	KyotenService.setGundanOfProvider(nil)
	FukuheiService.setHeisuProvider(nil)
	HoshinService.setSaisetsuzokuProvider(nil)
end

local function install()
	ButaiService.setRemoveHook(onRemoving)
	KyotenService.setHojuProvider(hojuOf)
	KyotenService.setKanrakuHook(onKanraku)
	KyotenService.setYobiheiProvider(GundanService.hojuYobiheiOf)
	KyotenService.setGundanOfProvider(GundanService.gundanIdOf)
	FukuheiService.setHeisuProvider(fukuheiOf)
	HoshinService.setSaisetsuzokuProvider(saisetsuzokuEnabled)
end

local function clear()
	uninstall()
	unpublish()
	state = nil
	stageId = nil
	table.clear(mondai)
	table.clear(kyotenNames)
	table.clear(hojuMachiAt)
	table.clear(setteiRireki)
	table.clear(noticeYosu)
	table.clear(shiraseKiroku)
	table.clear(kikanchuOf)
	table.clear(GundanService.sakiShirase)
	table.clear(GundanService.sokuShirase)
	table.clear(GundanService.taihiFudaNashi)
	table.clear(GundanService.sotoShoki)
	table.clear(GundanService.sotoSaidai)
	table.clear(tankiYosu)
	ZoenService.clear()
	elapsed = 0
end

-- 戦闘のフェーズの間、帳簿を進めて複製する
local function step()
	local current = state
	if not current then
		return
	end
	if StageService.getPhase() ~= "Battle" then
		unpublish()
		return
	end
	-- 見せ場で戦場を止めている間（#680）は進めない（上の条件に混ぜると、総兵力の表示が消える）
	if SentoTomari.chuKa() then
		return
	end
	local now = os.clock()
	for _, butai in ButaiService.list() do
		sync(current, butai)
	end
	for _, id in table.clone(current.order) do
		local gundan = current.gundan[id]
		if gundan.kind == "Jonin" then
			stepJonin(current, gundan, now)
			applyTanki(gundan)
			observeKeiro(current, gundan, now)
		end
	end
	Gundan.kirokuStep(current, ownersOf(), now, hojuMachiOf(now))
	publish(current)
end

-- 出撃したステージが帳簿を使うなら、開始時の帳簿を作って関数を渡す。使わなければ何もしない（今までどおり）
local function onStarted(info: StageService.StartInfo)
	clear()
	local stage = Stages.get(info.stageId)
	if not stage or not stage.gundan then
		return
	end
	-- 出撃したときの人数ぶんの加勢の上忍（#134）も、配置の上忍と同じく上忍の軍団として帳簿に入れる
	local created, problems = Gundan.forStage(info.stageId, nil, info.partySize, info.kawari)
	if not created then
		for _, problem in problems do
			addMondai(problem)
		end
		return
	end
	for _, problem in problems do
		addMondai(problem)
	end
	state = created
	stageId = info.stageId
	kawari = info.kawari
	startedAt = os.clock()
	ZoenService.clear(startedAt)
	table.insert(setteiRireki, { jikoku = 0, seiatsuSaisetsuzoku = saisetsuzokuEnabled() })
	local haichi = Haichi.get(info.stageId)
	-- 拠点の名前は名前の符号で持ち（#392）、Attribute の GundanSaki と知らせの saki に載せる
	for _, kyoten in if haichi then haichi.kyoten else {} do
		kyotenNames[kyoten.id] = Haichi.kyotenFugoOf(kyoten)
	end
	install()
	log(
		`{info.stageId} の帳簿を作った（味方軍 {Gundan.soheiryokuOf(created, "Mikatagun")}・敵軍 {Gundan.soheiryokuOf(
			created,
			"Tekigun"
		)}）`
	)
end

local function round(value: number): number
	return math.round(value * 10) / 10
end

local function describe(): { [string]: any }
	local current = state
	if not current then
		return {
			active = false,
			stage = StageService.getStage(),
			settei = { seiatsuSaisetsuzoku = saisetsuzokuEnabled() },
			mondai = table.clone(mondai),
		}
	end
	local now = os.clock()
	local kiroku = current.kiroku
	-- 秒数の記録を小数1桁で出す。無ければ nil
	local function byosu(value: number?): number?
		return if value then round(value) else nil
	end
	-- 時刻を出撃（帳簿を作った時）からの秒数で出す。無ければ nil
	local function jikoku(at: number?): number?
		return if at then round(at - startedAt) else nil
	end
	local list = {}
	for _, gundan in Gundan.list(current) do
		local description = Gundan.describe(gundan)
		local gekihaAt = gundan.gekihaAt
		description.gekihaAt = nil
		description.saikiMachi = if gekihaAt then round(now - gekihaAt) else nil
		description.noYobihei = byosu(kiroku.noYobihei[gundan.id])
		-- 予備兵 0 で補充か再編ができなかった秒数・再起待ちの秒数の合計・再編中断の回数・再編先の危険が続いている秒数
		description.hojuFuka = byosu(kiroku.hojuFuka[gundan.id])
		description.saikiMachiGoukei = byosu(kiroku.saikiMachi[gundan.id])
		-- 一番新しい再起で戻った拠点（#366。再起していなければ nil。再起の回数は saikiCount / 上限 saikiJogen、候補は saikiSaki）
		description.saikiModotta = saikisakiOf(current, gundan.id)
		description.chudanKaisu = kiroku.chudan[gundan.id]
		description.kiken = if gundan.kikenAt then round(now - gundan.kikenAt) else nil
		-- 増援の様子（#181 の PM判断 2026-10-23 00:38。次の便までの秒 tsugi・最後の便の判断の理由 riyu・続いている出せない理由 fusei・
		-- 便と合流の数 kazu）
		if gundan.kind == "Jonin" then
			description.zoenJokyo = ZoenService.jokyoOf(gundan.id, now)
		end
		table.insert(list, description)
	end
	local saki = {}
	for _, record in kiroku.saki do
		table.insert(saki, {
			gundan = record.gundan,
			kyoten = record.kyoten,
			-- 選んだ時刻・着いた時刻・諦めた時刻（出撃からの秒数）と、諦めた理由・再起で戻った先か
			sentaku = jikoku(record.at),
			tochaku = jikoku(record.tochakuAt),
			chudan = record.chudan,
			chudanJikoku = jikoku(record.chudanAt),
			saiki = record.saiki,
		})
	end
	-- 相手の制圧で待つ間の再接続の記録（時刻は出撃からの秒数）。使っていなければ nil
	local function saisetsuzokuOf(record: Gundan.KeiroKiroku): { [string]: any }?
		local item = record.saisetsuzoku
		if not item then
			return nil
		end
		return {
			riyu = item.riyu,
			sentaku = jikoku(item.sentakuAt),
			kaisu = item.kaisu,
			saki = item.saki,
			ido = jikoku(item.idoAt),
			tochaku = jikoku(item.tochakuAt),
			torikaeshi = jikoku(item.torikaeshiAt),
			torikaeshiKaisu = item.torikaeshiKaisu,
			torikaeshiNaka = item.torikaeshiNaka,
			taikyaku = jikoku(item.taikyakuAt),
			taikyakuKaisu = item.taikyakuKaisu,
			taikyakuSaki = item.taikyakuSaki,
			taikyakuTochaku = jikoku(item.taikyakuTochakuAt),
			ofuku = item.ofuku,
			erabinaoshi = item.erabinaoshi,
		}
	end
	-- 経路なしの待ち（時刻は出撃からの秒数、区切りの間の秒数は小数1桁）
	local keiro = {}
	for _, record in kiroku.keiro do
		local jikan = Gundan.keiroJikanOf(record)
		local rireki = {}
		for _, item in record.rireki do
			table.insert(rireki, { jikoku = jikoku(item.at), bamen = item.bamen })
		end
		table.insert(keiro, {
			gundan = record.gundan,
			jotai = record.jotai,
			chudan = record.chudan,
			chudanJikoku = jikoku(record.chudanAt),
			butai = record.butai,
			riyu = record.riyu,
			bamen = record.bamen,
			kouho = record.kouho,
			torikaeshi = record.torikaeshi,
			rireki = rireki,
			kireta = jikoku(record.kiretaAt),
			fukkyu = jikoku(record.fukkyuAt),
			fukkyuSaki = record.fukkyuSaki,
			fukkyuKaisu = record.fukkyuKaisu,
			handan = jikoku(record.handanAt),
			saki = record.saki,
			sentaku = record.sentaku,
			ido = jikoku(record.idoAt),
			tochaku = jikoku(record.tochakuAt),
			saihen = jikoku(record.saihenAt),
			owari = record.owari,
			owariJikoku = jikoku(record.owariAt),
			byo = {
				machi = byosu(jikan.machi),
				handan = byosu(jikan.handan),
				ido = byosu(jikan.ido),
				tochaku = byosu(jikan.tochaku),
				saihen = byosu(jikan.saihen),
				zentai = byosu(jikan.zentai),
			},
			kosenByo = round(record.kosenByo),
			kosenKaisu = record.kosenKaisu,
			butaiUshinai = jikoku(record.butaiUshinaiAt),
			ofuku = record.ofuku,
			saisetsudan = record.saisetsudan,
			kaikeiMae = record.kaikeiMae,
			kaikeiAto = record.kaikeiAto,
			mondai = record.mondai,
			saisetsuzoku = saisetsuzokuOf(record),
		})
	end
	local sonmo = {}
	local shoki = {}
	local musho = {}
	local soto: { [string]: number } = {}
	local sotoShoki: { [string]: number } = {}
	for _, gun in Gun.list do
		local total = Gundan.gunSonmoOf(current, gun)
		local goukei = 0
		for _, value in total do
			goukei += value
		end
		sonmo[gun] = {
			Sento = total.Sento,
			Haiso = total.Haiso,
			Kanraku = total.Kanraku,
			Gekiha = total.Gekiha,
			goukei = goukei,
		}
		-- 帳簿の外の部隊（#200）の今の兵と、開始時の兵。開始時の総兵力にも足す（損耗の内訳 sonmo は帳簿の分だけ）
		soto[gun] = GundanService.sotoHei(gun)
		sotoShoki[gun] = GundanService.sotoShoki[gun] or 0
		shoki[gun] = Gundan.shokiOf(current, gun) + sotoShoki[gun]
		local mushoGoukei = 0
		for _, gundan in Gundan.list(current) do
			if gundan.gun == gun then
				mushoGoukei += gundan.musho
			end
		end
		musho[gun] = mushoGoukei
	end
	local actual: { [string]: number } = {}
	for _, butai in ButaiService.list() do
		-- 付いてくる人物の部隊（#159）は帳簿の外なので、照合に入れない
		if ButaiService.goeiOf(butai.id) == nil then
			actual[butai.id] = butai.heisu
		end
	end
	local kanraku = {}
	for _, record in current.kiroku.kanraku do
		local at = record.at
		table.insert(kanraku, {
			kyoten = record.kyoten,
			gun = record.gun,
			-- 陥落してからの秒数
			mae = if at then round(now - at) else nil,
			haiso = record.haiso,
			kanraku = record.kanraku,
			matome = record.haiso + record.kanraku,
		})
	end
	local shubiFuka = {}
	for kyotenId, seconds in current.kiroku.shubiFuka do
		shubiFuka[kyotenId] = round(seconds)
	end
	-- 画面の総兵力と同じ数（帳簿の総兵力 + 帳簿の外の部隊の兵。#200）
	local mikatagun = Gundan.soheiryokuOf(current, "Mikatagun") + soto.Mikatagun
	local tekigun = Gundan.soheiryokuOf(current, "Tekigun") + soto.Tekigun
	return {
		active = true,
		stage = stageId,
		-- 出撃（帳簿を作った時）からの秒数
		jikoku = round(now - startedAt),
		soheiryoku = { Mikatagun = mikatagun, Tekigun = tekigun },
		-- 総兵力のうち、帳簿の外の部隊（付いてくる人物の部隊とハヤテの直属隊）の今の兵と、開始時の兵。人物がまだ戦場に
		-- 出ていない部隊は、人物が付くまでどちらにも入れない（#200）
		soto = soto,
		sotoShoki = sotoShoki,
		sa = Gundan.saText(mikatagun - tekigun),
		-- 開始時の総兵力と、総兵力の減りの内訳（理由ごとの損耗の合計。開始時 − 合計 = 今の総兵力。拠点の兵を切り離す間は
		-- 上忍の軍団だけ）と、拠点が無償で出した兵の合計（全軍団。総兵力には入らない）
		shoki = shoki,
		musho = musho,
		sonmo = sonmo,
		gundan = list,
		kiroku = {
			kanraku = kanraku,
			shubiFuka = shubiFuka,
			fuseigo = table.clone(current.kiroku.fuseigo),
			fuhatsu = current.kiroku.fuhatsu,
			saki = saki,
			keiro = keiro,
			keiroMatome = Gundan.keiroMatome(current),
			saisetsuzokuMatome = Gundan.saisetsuzokuMatome(current),
		},
		-- 比べる設定（相手の制圧で切れた後の再接続を今使うかと、この出撃の設定の移り）
		settei = {
			seiatsuSaisetsuzoku = saisetsuzokuEnabled(),
			rireki = table.clone(setteiRireki),
		},
		kensa = Gundan.kensa(current, actual),
		mondai = table.clone(mondai),
		-- 送った上忍の軍団の知らせ（出撃からの秒数・軍団・種類・見出し・添える文）と、軍団ごとの今の知らせの様子
		shirase = table.clone(shiraseKiroku),
		-- 敵の将の撃破の合図を送った回数（サーバーを起こしてからの数）
		gekihaAizu = GundanService.gekihaAizuKaisu,
		-- そのうち、撃破の処理でその将の札を送った回数（#381。クライアントは札が出た時に歓声を鳴らす）
		gekihaAizuFuda = GundanService.gekihaAizuFudaKaisu,
		seiatsuAizu = GundanService.seiatsuAizuKaisu,
		raishuAizu = GundanService.raishuAizuKaisu,
		shiraseYosu = table.clone(noticeYosu),
		-- 補充の帰還を知らせた帰還の途中の軍団（帰還を終えたら外す）と、単騎で戦う上忍の軍団の様子（#181 の PM判断 2026-10-22）
		shiraseKikan = table.clone(kikanchuOf),
		tanki = table.clone(tankiYosu),
		-- 増援の最近の出来事（#181 の PM判断 2026-10-23 00:38。出撃からの秒数 jikoku・軍団 gundan・種類 kind・部隊 butai・兵数 heisu・
		-- 出した位置から将までの距離 kyori）
		zoenKiroku = ZoenService.kirokuList(),
		-- 増援がその場で待つ・岩の手前で待つ間の記録（#114 の PM判断 2026-10-27 13:51 の3）
		zoenMachi = ZoenService.machiOf(now),
	}
end

-- 窓口の on・off・default を真偽値にする（default は nil）。どれでもなければ失敗にする
local function switchOf(value: any): (boolean?, boolean)
	if value == "default" then
		return nil, true
	elseif value == "on" or value == true or value == "true" then
		return true, false
	elseif value == "off" or value == false or value == "false" then
		return false, false
	end
	error(`on・off・default のどれかで指定する（{tostring(value)}）`, 0)
end

-- 相手の制圧で切れた後の再接続の設定が、今の出撃に効くかの文
local function saisetsuzokuKikuText(): string
	if not state then
		return "帳簿を使うステージ（今は全ステージ）の戦闘の間だけ効く（今は帳簿を使うステージに出撃していない）"
	elseif StageService.getPhase() ~= "Battle" then
		return "この出撃の戦闘のフェーズから効く（今は戦闘のフェーズでない）"
	end
	return "今の出撃にすぐ効く"
end

local function registerDebugCommands()
	DebugCommand.register(
		"SetSeiatsuSaisetsuzoku",
		"<on|off|default>",
		"相手の制圧で切れた後の再接続（#181 の比べる設定）を使うか。使う間は、再編中断で上忍が率いる部隊が、相手の制圧で向かえる"
			.. "再編先を失って待つ間（経路なしの待ちの場面が Seiatsu）、率いる兵が残っていれば、#102 の孤立した攻略の部隊と同じく、"
			.. "つなぎ直す相手の通常拠点（相手の本陣は除く）を兵数が守備の Hoshin 節の SaisetsuzokuRate 倍以上なら取り返しに向かい、"
			.. "足りなければたどれる自分の軍の拠点へ下がって待つ。通れない道・候補が全部危険・両方・候補なし・上忍だけは今のまま待つ。"
			.. "帳簿を使うステージ（今は全ステージ）だけに効き、戦闘の間に打つとすぐ効く。default で既定（Config.luau の Gundan 節の"
			.. " SeiatsuSaisetsuzoku）に戻す。テストプレイを止めれば消える（比べる確認用）",
		function(value)
			local enabled = switchOf(value)
			saisetsuzokuOverride = enabled
			if state then
				table.insert(
					setteiRireki,
					{ jikoku = round(os.clock() - startedAt), seiatsuSaisetsuzoku = saisetsuzokuEnabled() }
				)
			end
			if saisetsuzokuEnabled() then
				return `相手の制圧で切れた後の再接続を使う（再編中断で上忍が率いる部隊が、相手の制圧で向かえる再編先を失って待つ間、`
					.. `つなぎ直す相手の通常拠点を兵数が守備の {Config.Hoshin.SaisetsuzokuRate} 倍以上なら取り返しに向かい、足りなければ`
					.. `たどれる自分の軍の拠点へ下がって待つ）。{saisetsuzokuKikuText()}`
			end
			return `相手の制圧で切れた後の再接続を使わない（今までどおり、向かえる再編先が戻るまでその場で待つ）。{saisetsuzokuKikuText()}`
		end
	)
	DebugCommand.register(
		"DumpGundan",
		"",
		"軍団の帳簿（#181。帳簿を使うステージ。今は全ステージ）を JSON で返す。決着からロビーまでは決着の時の値のまま"
			.. "（潜んだまま決着した伏兵部隊の残りは予備兵へ戻らない。帳簿は次の出撃で作り直す）。出撃からの秒数 jikoku、両軍の総兵力 soheiryoku と差 sa、"
			.. "開始時の総兵力 shoki と総兵力の減りの内訳 sonmo（理由ごとの損耗の合計 Sento・Haiso・Kanraku・Gekiha と goukei）、"
			.. "軍団ごとの状態 jotai・現在兵 genzaihei・予備兵 yobihei・残兵力 zanheiryoku・開始時の残兵力 shoki・"
			.. "定員（増援が目指す率いる兵の数）teiin・部隊の内訳 butai・率いる部隊 hikiiru・"
			.. "再編先 saihensaki・理由 reason・再編中断の理由 chudan・損耗の内訳 sonmo・再起の回数 saikiCount・再起待ちの秒数 saikiMachi・"
			.. "再起してよい回数の上限 saikiJogen（#366。無ければ上限なし。再起させない部隊は 0）と残り saikiNokori・"
			.. "再起先の候補 saikiSaki・一番新しい再起で戻った拠点 saikiModotta・上忍が撃破された回数 gekihaKaisu・"
			.. "予備兵なしの再起待ちの秒数 noYobihei・予備兵 0 で補充か再編ができなかった秒数 hojuFuka・再起待ちの秒数の合計 saikiMachiGoukei・"
			.. "再編中断の回数 chudanKaisu・再編先の危険が続いている秒数 kiken、記録 kiroku（陥落ごとにまとめて減った量 kanraku、"
			.. "陥落した拠点で守備を作れなかった秒数 shubiFuka、所属不整合 fuseigo、伏兵の不発の回数 fuhatsu、選んだ再編先 saki"
			.. "（軍団 gundan・拠点 kyoten・選んだ sentaku・着いた tochaku・諦めた chudanJikoku の出撃からの秒数と、諦めた理由 chudan・"
			.. "再起の先か saiki）、経路なしの待ち keiro（向かえる再編先が無く待つ帰還不能と再編中断ごとに、待ちに入った時の状態 jotai・"
			.. "再編中断の理由 chudan と中断した時刻 chudanJikoku・残った部隊ありか butai・待つ理由 riyu、最初に見た場面 bamen"
			.. "（Tsukodome 通れない道・Seiatsu 相手の制圧・"
			.. "Kiken 候補が全部危険・Fukugo・Nashi）・候補を外した理由 kouho・取り返せば向かえる相手の拠点 torikaeshi・場面の移り rireki、"
			.. "待ちに入った kireta・向かえる先が戻った fukkyu（先 fukkyuSaki・回数 fukkyuKaisu）・次の判断で選んだ handan（先 saki・"
			.. "回数 sentaku）・動き出した ido・着いた tochaku・再編を再開した saihen・終わった owariJikoku の出撃からの秒数と終わり方 owari"
			.. "（Saikai・Kenzai・Totsugeki・Gekiha・Uchikiri）、区切りの間の秒数 byo（machi・handan・ido・tochaku・saihen・zentai）、"
			.. "待つ間の交戦 kosenByo・kosenKaisu、率いる部隊を失った butaiUshinai、往復 ofuku、選んだ後にまた切れた saisetsudan、"
			.. "会計 kaikeiMae・kaikeiAto（genzaihei・yobihei・sonmo）と問題 mondai、相手の制圧で切れた後の再接続 saisetsuzoku"
			.. "（今の判断 riyu、再接続を選んだ sentaku と回数 kaisu・拠点 saki、動き出した ido、拠点に入った tochaku、取り返した torikaeshi"
			.. " と回数 torikaeshiKaisu・そのとき中にいたか torikaeshiNaka、戦力不足で下がるを選んだ taikyaku と回数 taikyakuKaisu・先"
			.. " taikyakuSaki、下がった先で待ち始めた taikyakuTochaku、往復 ofuku、選び直し erabinaoshi））と、場面と残った部隊ありかで"
			.. "数えた keiroMatome、再接続を使った記録の数え方 saisetsuzokuMatome）、比べる設定 settei（seiatsuSaisetsuzoku と移り rireki）、"
			.. "戦場との照合の問題 kensa、douki の問題 mondai、送った上忍の一時退避・再出撃の知らせ shirase（出撃からの秒数 jikoku・"
			.. "軍団 gundan・種類 kind（Taihi 一時退避・Saishutsugeki 再出撃・Fuka 予備兵なしの一時退避・Tettai 味方将の撤退・Kikan 補充の帰還・"
			.. "Uchitori 敵将の撃破（再起できない最終の離脱））・見出し title・"
			.. "添える文 detail）と、軍団ごとの今の知らせの様子 shiraseYosu（Taihi・Fuka・Tettai。戦場にいる上忍の軍団は無いか Ikiteru）・"
			.. "補充の帰還を知らせた帰還の途中の軍団 shiraseKikan・単騎で戦う上忍の軍団の様子 tanki（Zoen 増援・Totsugeki 突撃・Toppa 突破）。"
			.. "増援（#181 の PM判断 2026-10-23 00:38）は、軍団ごとの合流する前の増援の部隊 zoen とその兵の合計 zoenHeisu（現在兵の内数）・"
			.. "増援の様子 zoenJokyo（次の便までの秒 tsugi・最後の便の判断の理由 riyu（Bin・Machi・Mantan・NoYobihei・Koritsu・IwaMichi・"
			.. "Ichinashi・Iwa・Shippai）・続いている出せない理由 fusei（Koritsu・IwaMichi 兵站線はつながっているが将から本陣へ戻る道を"
			.. "落石の岩が塞いでいる・Ichinashi・Iwa 出す位置から将への道筋が落石の岩を横切る・Shippai）・"
			.. "便と合流の数 kazu（bin・binHei・gouryu・gouryuHei・shippai と、#99 の岩のために迂回路へ引き直した回数 ukai・岩の手前で"
			.. "待ち始めた回数 iwaMachi と、#114 の将へ向かえずに帰り始めた回数 kikan・帰る拠点に着いて返した便の数 henkyaku と兵の合計"
			.. " henkyakuHei・待つか帰る間から将へ走り直した回数 fukki・その場で待ち始めた回数 keiroNashi））と、最近の出来事 zoenKiroku"
			.. "（出撃からの秒数 jikoku・"
			.. "軍団 gundan・種類 kind（Bin・Gouryu・Ichinashi・Iwa・Shippai・Koritsu・IwaMichi・Hanare・Ukai 迂回路へ引き直した・IwaMachi 迂回路が"
			.. "無いので岩の手前で待ち始めた・Kikan 将へ向かえないので帰り始めた・Henkyaku 帰る拠点に着いて予備兵へ返した・Fukki 将へ走り"
			.. "直した・KeiroNashi その場で待ち始めた）・部隊 butai・兵数 heisu（Henkyaku は返した兵）・将からの距離 kyori（Ukai・Fukki は"
			.. "将への道のり、Kikan は帰る道のり。Ukai の machi は岩の手前で待っていた秒、Kikan・Henkyaku・Fukki・KeiroNashi の machi は"
			.. "前の様子だった秒）・帰る拠点 kyoten・前の道の様子 mae（Hashiru・Matsu・Kikan・KeiroNashi）・拠点の所属が変わった間隔か shozoku・"
			.. "合流の待った秒 machi・見えている兵 kotai・一番遠い兵 kotaiKyori・合流の理由 riyu（Gouryu・Machikiri）・走る間に見えていた"
			.. "兵の最多 saidai と、Machikiri なら将から遠く残った兵 tooi（名前 name・距離 kyori・狙い nerai・被弾の反応 hanno・"
			.. "届かなかった理由の手がかり riyu）、見えている兵 0 なら見えない理由の手がかり mienai（Kengai 実体化圏の外・Mokuhyo0 個体の"
			.. "目標 0・Dasenai 目標はあるが出せていない）・データの位置から一番近いプレイヤーまでの距離 purei・個体の目標 mokuhyo、"
			.. "kind が Gouryu なら合流した増援の部隊 zoen（butai は合流先）・便を出してから合流までの秒 hashiru・見えている兵が初めて"
			.. "出るまでの秒 mieru・その間に将が動いたまっすぐの距離 susumi・便を出したときに将が部隊を率いていなければ butaiNashi）と、"
			.. "#114 の増援が止まって待つ間の記録 zoenMachi（1行の文 bun（「行き場なし 2 回・10 兵・計 41.5 秒・最長 30.5 秒（5 兵・"
			.. "Teki1Zoen3・Ketchaku）・待機中 0／岩の手前 0 回」）、種類 KeiroNashi（将へも帰る拠点へも向かえずにその場で待つ）・"
			.. "Matsu（岩のためだけに将への道が無く岩の手前で待つ）ごとのまとめ matome（待ち始めた回数 kaisu・待ち始めたときの兵の合計"
			.. " heisu・待った秒の合計 byo（今待っている分は今まで）・一番長い待ち saicho（秒 byo・兵数 heisu・部隊 butai・軍団 gundan・"
			.. "解け方 owari。今も待っていれば owari は無い）・解け方ごとの回数 owari・今待っている数 ima と兵 imaHeisu と一番長い今の秒"
			.. " imaSaicho）、今待っている増援 ima（長い順に部隊 butai・軍団 gundan・種類 kind・秒 byo・兵数 heisu）、最近の待ち kiroku"
			.. "（待ち始めた出撃からの秒数 jikoku・軍団・部隊・種類・待ち始めたときの兵数 heisu・待った秒 byo・解け方 owari（Gouryu 待ったまま"
			.. "合流・Ukai 迂回路へ引き直した・Fukki 走り直した・Kikan 帰り始めた・Henkyaku 返した・Matsu・KeiroNashi 待ちの種類が替わった・"
			.. "Gekiha 将が撃破された・Haiso 倒れたか陥落で敗走した・Ketchaku 決着で打ち切った）・解けた出撃からの秒数 owariJikoku・"
			.. "解けたときの兵数 nokori・待ち始めたときの条件 joken（増援の位置 ichi・将の位置 sho・まっすぐの距離 kyori・増援のいる拠点"
			.. " kyoten・将のいる拠点 shoKyoten・増援の軍を止める岩 iwa（落石地点 chiten と残す岩か nokosu）・相手の軍が持つ拠点 aite・"
			.. "前の道の様子 mae・拠点の所属が変わった間隔か shozoku））。決着で待ったままの待ちを Ketchaku で閉じ、bun を出力に出す）。"
			.. "軍団の状態 jotai は Kenzai・Zoen（増援）・Kikan・KikanFuno・Saihen・Totsugeki（突撃）・SaihenChudan・Saikimachi・Taijo"
			.. "（Kikan・KikanFuno・Saihen・SaihenChudan は今は入らない）",
		function()
			return HttpService:JSONEncode(describe())
		end
	)
	DebugCommand.register(
		"DamageZoen",
		"<増援の部隊 ID か軍団 ID> <兵数>",
		"合流する前の増援の部隊の兵数を、兵数だけ戦闘で減らす（#181 の合流前の撃破を作る確認用。軍団 ID なら、その軍団の合流中の"
			.. "最初の増援の部隊。次の間隔で帳簿の損耗に数え、合流した後の将の部隊の兵数に入れない）",
		function(id, value)
			local current = state
			if not current then
				return "帳簿を使うステージに出撃していない"
			end
			local amount = math.max(math.floor(DebugCommand.toNumber(value, "兵数")), 0)
			local butaiId: string? = nil
			if type(id) == "string" then
				if Gundan.isZoen(current, id) then
					butaiId = id
				else
					local gundan = Gundan.get(current, id)
					butaiId = if gundan then Gundan.zoenListOf(gundan)[1] else nil
				end
			end
			local butai = if butaiId then ButaiService.get(butaiId) else nil
			if not butaiId or not butai then
				return `{tostring(id)} に合流する前の増援の部隊がない`
			end
			-- 拠点の耐久には数えない（確認用。帳簿の損耗は次の間隔の douki で数える）
			local heisu = ButaiService.changeHeisu(butaiId, -amount, true) or 0
			return `増援の部隊 {butaiId} の兵数を {heisu} にした（{amount} 減らした。次の間隔で損耗に数える）`
		end
	)
	DebugCommand.register(
		"DumpZoenKotai",
		"",
		"増援（#181）の見えている兵と将の距離を JSON で返す（PM判断 2026-10-23 朝の確かめ用）。上忍の軍団ごとに、状態 jotai・将（率いる"
			.. "部隊があれば部隊）の位置 target・合流する前の増援の部隊ごとのデータの距離 data と出ている個体の距離 kotai（近い順）と"
			.. "データが合流の距離に入ってからの秒 machi と、狙う相手を持つ個体の名前と狙い nerai（PM判断 2026-10-23 11:45 の合流を"
			.. "優先する間は空）と、将から KotaiGouryuKyori より遠い個体の名前・距離 kyori・狙い nerai・被弾の反応 hanno・届かなかった"
			.. "理由の手がかり riyu（Nerai・Hanno・Kiri・Shoheki・Ichi・Tomaru・Hashiru。遠い順）tooi・率いる部隊の出ている個体の、"
			.. "部隊の位置からの距離 butai（近い順）。見えている兵を待つか kotaiMachi と、走る間の狙いを抑えるか yusen も添える。"
			.. "#99 の落石の岩の確かめに、増援ごとの、迂回路が無いので岩の手前で待っている秒 iwaMachi と、将と増援ごとの、軍を止める"
			.. "岩ごとの岩の並びの真ん中の線からの距離 iwa（+ は区間の kyotenB の側。将と増援の符号が同じなら岩の同じ側）。"
			.. "#114 の将へ向かえない増援の確かめに、増援ごとの道の様子 michi（Hashiru 走る・Matsu 岩の手前で待つ・Kikan 帰る・"
			.. "KeiroNashi その場で待つ）と帰る拠点 kikan と、その場で待っている秒 keiroNashi。#181 の壁越しの合流の確かめに、増援ごとの、"
			.. "データの位置と将の位置の間を隔てるもの saegiri（Iwa 落石の岩・Kabe 道の障壁の壁。隔てていれば合流の距離の内でも合流しない）",
		function()
			local current = state
			if not current then
				return "帳簿を使うステージに出撃していない"
			end
			local now = os.clock()
			local list = {}
			for _, gundan in Gundan.list(current) do
				local joninId = gundan.jonin
				local jonin = if gundan.kind == "Jonin" and joninId then JoninService.get(joninId) else nil
				if jonin and gundan.jotai ~= "Taijo" and gundan.jotai ~= "Saikimachi" then
					table.insert(list, ZoenService.kotaiJokyoOf(gundan, jonin, now))
				end
			end
			return HttpService:JSONEncode({
				kotaiMachi = ZoenService.kotaiMachiEnabled(),
				yusen = GeninKotaiService.zoenYusenEnabled(),
				gundan = list,
			})
		end
	)
	DebugCommand.register(
		"SetZoenYusen",
		"<on|off|default>",
		"増援（#181）の走る間の個体が、合流を優先するか（PM判断 2026-10-23 11:45 の比べる設定）。on（既定）は、合流する前の増援の"
			.. "部隊の個体が両軍ともプレイヤーも個体戦の相手も狙わず、増援の部隊について将へ走る（被弾・反応・撃破はふだんどおり。合流したら"
			.. "今までの狙いに戻る）。off は前の決まり（敵軍の増援の個体も近くのプレイヤーを狙う）。次に考えるときから効き、テストプレイを"
			.. "止めれば消える（比べる確認用）",
		function(value)
			local enabled = switchOf(value)
			local on = enabled ~= false
			GeninKotaiService.setZoenYusen(on)
			return if on
				then "増援の走る間の個体は合流を優先する（プレイヤーも個体戦の相手も狙わない）"
				else "増援の走る間の個体の狙いを抑えない（前の決まり。敵軍の増援の個体も近くのプレイヤーを狙う）"
		end
	)
	DebugCommand.register(
		"SetZoenKotai",
		"<on|off|default>",
		"増援（#181）の見えている兵を、将の部隊に合流する前に近づかせるか（PM判断 2026-10-23 朝の比べる設定）。on（既定）は、走る間の"
			.. "増援の個体の歩く速さを増援の部隊の速さ（Config.luau の Zoen 節の Speed）にそろえて合流したら戻し、データが合流の距離に入っても"
			.. "見えている兵が将から KotaiGouryuKyori の内に来るまで（最大 KotaiMachi 秒）合流を待つ。off は前の決まり（個体は下忍の速さのまま、"
			.. "データの位置だけで合流する）。テストプレイを止めれば消える（比べる確認用）",
		function(value)
			local enabled = switchOf(value)
			local on = enabled ~= false
			ZoenService.setKotaiMachi(on)
			GeninKotaiService.setZoenSpeed(on)
			return if on
				then "増援の見えている兵を近づかせる（走る間の個体を増援の速さにそろえ、見えている兵が近づくまで合流を待つ）"
				else "増援の見えている兵を待たない（前の決まり。個体は下忍の速さで、データの位置だけで合流する）"
		end
	)
	DebugCommand.register(
		"LogGundan",
		"<true|false>",
		"軍団の帳簿の出来事（損耗・補充・陥落・伏兵・撃破・再起・増援と、旧仕様の再編・再編中断と選び直し）を出力に出す（確認用）",
		function(value)
			logEnabled = value == true or value == "true"
			return `軍団の帳簿の記録を{if logEnabled then "出す" else "止めた"}`
		end
	)
	DebugCommand.register(
		"GundanSaikiNow",
		"<軍団 ID>",
		"再起待ちの軍団の待ちを終わらせ、次の間隔で再起させる（予備兵と再起先があれば。確認用）",
		function(id)
			local current = state
			if not current then
				return "帳簿を使うステージに出撃していない"
			end
			local gundan = if type(id) == "string" then Gundan.get(current, id) else nil
			if not gundan or gundan.jotai ~= "Saikimachi" then
				return `{tostring(id)} は再起待ちの軍団でない`
			end
			gundan.gekihaAt = os.clock() - Config.Gundan.SaikiDelay
			return `軍団 {gundan.id} の再起待ちを終えた（予備兵 {gundan.yobihei}）`
		end
	)
	DebugCommand.register(
		"GundanSonmoYobihei",
		"<軍団 ID> <兵数>",
		"軍団の予備兵を兵数だけ損耗（戦闘）として減らす。予備兵 0 の場面を作る（確認用。総兵力も減る）",
		function(id, value)
			local current = state
			if not current then
				return "帳簿を使うステージに出撃していない"
			end
			local amount = DebugCommand.toNumber(value, "兵数")
			local gundan = if type(id) == "string" then Gundan.get(current, id) else nil
			if not gundan then
				return `{tostring(id)} は帳簿の軍団にない`
			end
			local lost = Gundan.sonmoYobihei(current, gundan.id, amount)
			publishNow()
			return `軍団 {gundan.id} の予備兵を {lost} 減らした（予備兵 {gundan.yobihei}、残兵力 {Gundan.zanheiryokuOf(
				gundan
			)}、状態 {gundan.jotai}）`
		end
	)
	DebugCommand.register(
		"SetGundanYobihei",
		"<軍団 ID> <兵数>",
		"軍団の予備兵を、兵数になるまで損耗（戦闘）として減らす。帳簿は兵を増やさないので、今より多い兵数は断る。"
			.. "予備兵 0・1〜9・10 以上の再起の場面を作る（確認用。総兵力も減る）",
		function(id, value)
			local current = state
			if not current then
				return "帳簿を使うステージに出撃していない"
			end
			local target = math.max(math.floor(DebugCommand.toNumber(value, "兵数")), 0)
			local gundan = if type(id) == "string" then Gundan.get(current, id) else nil
			if not gundan then
				return `{tostring(id)} は帳簿の軍団にない`
			end
			if target > gundan.yobihei then
				return `軍団 {gundan.id} の予備兵 {gundan.yobihei} は {target} より少ないので変えなかった（帳簿は兵を増やさない）`
			end
			local lost = Gundan.sonmoYobihei(current, gundan.id, gundan.yobihei - target)
			publishNow()
			return `軍団 {gundan.id} の予備兵を {lost} 減らして {gundan.yobihei} にした（残兵力 {Gundan.zanheiryokuOf(
				gundan
			)}、状態 {gundan.jotai}{if gundan.reason then `・{gundan.reason}` else ""}）`
		end
	)
end

-- 段の効果で後から出た部隊 butaiId（Haichi.luau の machi。#159）を、上忍の軍団として帳簿へ足す。帳簿を使わないステージでは
-- 何もしない。足したら true
-- 敵軍の上忍 joninId が倒されていれば、「{名前}を撃破！」を、軍団の退場（率いていた部隊の全滅）を待たずに今 1 回送る
-- （段の効果 GekihaShirase。#159 の PM判断 2026-11-27 13:20「倒した 1 人の『岩爺を撃破！』をその場で 1 回」）。倒されていない・
-- 幻として消えた・もう知らせた（退場の知らせも含む）・味方軍の上忍なら送らずに false。撃破したプレイヤーのキャラクターの台詞
-- （UchitoriService.kakutei）も、退場の知らせと同じく、この知らせと一緒に出す。撃破数・士気・勝敗は足さない
function GundanService.gekihaShirase(joninId: string): boolean
	local current = state
	local jonin = JoninService.get(joninId)
	if not current or not jonin or jonin.health > 0 or JoninService.isKieta(joninId) then
		return false
	end
	for _, gundan in Gundan.list(current) do
		if gundan.kind == "Jonin" and gundan.jonin == joninId then
			if
				gundan.gun == PLAYER_GUN
				or GundanService.sakiShirase[gundan.id]
				or noticeYosu[gundan.id] == "Tettai"
			then
				return false
			end
			GundanService.sakiShirase[gundan.id] = true
			-- 倒した瞬間の共通の知らせ（#213。onDefeated）がもう出していれば、重ねて送らない。印だけ付けて、今までどおり
			-- 退場のときの知らせを止める
			if GundanService.sokuShirase[gundan.id] then
				return true
			end
			-- 今の撃破で撃破の札を出した印（この後に予備兵が尽きた時の「一時退避 / 予備兵なし」を重ねない。
			-- GundanNotice.gekihaZumiOf。同じ撃破の退避の札は、この処理より前の notifyChanges がもう送っている）
			GundanService.sokuShirase[gundan.id] = true
			local notice = sendNotice(gundan, "Uchitori", nil)
			UchitoriService.kakutei(gundan.id, notice.name)
			return true
		end
	end
	return false
end

-- 軍団 gundanId の今の状態（Gundan.luau の Jotai）。帳簿を使わないステージか、軍団が無ければ nil（#212 の無限の追手が
-- 枠の空きを見る）
function GundanService.jotaiOf(gundanId: string): Gundan.Jotai?
	local current = state
	local gundan = if current then Gundan.get(current, gundanId) else nil
	return if gundan then gundan.jotai else nil
end

-- 軍団 gundanId を率いる将のキャラクター ID と、将が今率いている部隊の ID（#657。再編で部隊 ID が変わっていても引ける。率いて
-- いなければ nil）。帳簿を使わないステージか、軍団が無ければ nil, nil
function GundanService.taiOf(gundanId: string): (string?, string?)
	local current = state
	local gundan = if current then Gundan.get(current, gundanId) else nil
	if not gundan then
		return nil, nil
	end
	return gundan.jonin, gundan.butai
end

-- 軍団 gundanId の上忍が 1 度でも実際に撃破されたか（#366。再起して戦場に戻っていても true のまま。Gundan.taoretaKotoAru）。
-- 帳簿を使わないステージか、軍団が無ければ false。罠の主が倒れたか（KyuchiService）を、再起の欄を知らずに聞く
function GundanService.taoretaKotoAru(gundanId: string): boolean
	local current = state
	local gundan = if current then Gundan.get(current, gundanId) else nil
	return gundan ~= nil and Gundan.taoretaKotoAru(gundan)
end

-- 軍団 gundanId の上忍が倒れていて、待てば自分で戦場に戻るか（#366。再起待ちで予備兵がある。Gundan.modoruMachiKa）。
-- 帳簿を使わないステージか、軍団が無ければ false。兵器を壊しに来る隊の出し直し（HeikiService）が、再起を待つかを聞く
function GundanService.modoruMachiKa(gundanId: string): boolean
	local current = state
	local gundan = if current then Gundan.get(current, gundanId) else nil
	return gundan ~= nil and Gundan.modoruMachiKa(gundan)
end

-- 軍団 gundanId の戦場の部隊（上忍が率いる部隊と、上忍が倒れた後に残った部隊・合流する前の増援）を全部、敗走で外す
-- （#212。窓口の RemoveGundanButai の Haiso と同じ外し方。残りの兵は損耗になり、兵が尽きた軍団は退場する）。外した数を返す
function GundanService.haisoSaseru(gundanId: string): number
	local current = state
	local gundan = if current then Gundan.get(current, gundanId) else nil
	if not gundan then
		return 0
	end
	local ids = {}
	for butaiId in gundan.heisu do
		table.insert(ids, butaiId)
	end
	table.sort(ids)
	local kazu = 0
	for _, butaiId in ids do
		if ButaiService.remove(butaiId, "Haiso") then
			kazu += 1
		end
	end
	return kazu
end

-- 上忍の軍団 gundanId に、上忍が撃破されたら残った兵が敗走する印を付けるか外す（#212。Gundan.setGekihaHaiso）
function GundanService.setGekihaHaiso(gundanId: string, on: boolean): boolean
	local current = state
	return current ~= nil and Gundan.setGekihaHaiso(current, gundanId, on)
end

-- 戦場にいる上忍の軍団 gundanId に、予備兵を amount 足す（Gundan.yobiheiTasu）。足した兵は、率いる兵が減るたびに増援（ZoenService）で
-- 将の後ろから駆けつける
function GundanService.yobiheiTasu(gundanId: string, amount: number): number
	local current = state
	return if current then Gundan.yobiheiTasu(current, gundanId, amount) else 0
end

-- 退場した上忍の軍団 butaiId（軍団 ID は配置の部隊 ID と同じ）を、兵 heisu の同じ ID の部隊を率いる軍団として帳簿に
-- 出し直す（#212 の無限の追手。Gundan.dashinaosu）。呼ぶ側が続けて、同じ兵数の部隊を作り、上忍を戻して率いさせる
-- （OiteMugenService）。前の撃破で先に出した撃破の知らせの印と、知らせた様子（撤退）は消すので、再出撃の札は出ず、次の
-- 撃破でまた「〜を撃破！」が出る。倒れた本人の最終離脱の台詞は、出し直しで言い直す組の上忍だけ、次の撃破でまた出る
-- （SenkyoSerifuService.dashinaoshita。TaihiSerifu.luau の組の欄 iinaosu。#229）。出し直せたら true
function GundanService.dashinaosu(butaiId: string, heisu: number): boolean
	local current = state
	if not current then
		return false
	end
	local problem = Gundan.dashinaosu(current, butaiId, butaiId, heisu)
	if problem then
		addMondai(problem)
		return false
	end
	GundanService.sakiShirase[butaiId] = nil
	GundanService.sokuShirase[butaiId] = nil
	GundanService.wasureruYosu(butaiId)
	local gundan = Gundan.get(current, butaiId)
	if gundan and gundan.jonin then
		SenkyoSerifuService.dashinaoshita(gundan.jonin)
	end
	log(`軍団 {butaiId} を兵 {heisu} で出し直した（敵軍 {Gundan.soheiryokuOf(current, "Tekigun")}）`)
	return true
end

function GundanService.dasuMachi(butaiId: string, partySize: number?): boolean
	local current = state
	local haichi = if stageId then Haichi.get(stageId) else nil
	if not current or not haichi then
		return false
	end
	local problem = Gundan.dasuMachi(current, KawariJonin.haichiOf(haichi, kawari), butaiId, nil, partySize)
	if problem then
		addMondai(problem)
		return false
	end
	log(`待っていた部隊 {butaiId} を帳簿へ足した（敵軍 {Gundan.soheiryokuOf(current, "Tekigun")}）`)
	return true
end

-- 段の効果 Hojuu（#507）。上忍の軍団 gundanId（配置の部隊 ID）の部隊を、予備兵を使わず定員まで満員に戻す（決まりは
-- Gundan.manin）。先に戦場の兵数を帳簿へ合わせ（まだ数えていない損耗を数え）、帳簿を書いてから戦場の兵数を足す。部隊を作る時は、
-- 上忍が率いるなら将の位置に作って率いさせ、上忍が倒れていれば、再起先の候補の並び（配置の saikiSaki）のある軍団は再起先と
-- 同じ拠点に、無い軍団は配置の拠点に作る（方針は配置の部隊のものを継ぐ）。
-- 記録に残す文を返す。戻せなければ nil と理由
function GundanService.manin(gundanId: string): (string?, string?)
	local current = state
	if not current then
		return nil, "NoGundan"
	end
	local gundan = Gundan.get(current, gundanId)
	if not gundan then
		return nil, "Nai"
	end
	local ids: { string } = {}
	for butaiId in gundan.heisu do
		table.insert(ids, butaiId)
	end
	for _, butaiId in ids do
		local butai = ButaiService.get(butaiId)
		if butai then
			sync(current, butai)
		end
	end
	local move = Gundan.manin(current, gundanId, os.clock())
	if not move then
		return nil, "NotJonin"
	end
	if not move.created then
		if move.amount > 0 and not ButaiService.changeHeisu(move.butai, move.amount) then
			addMondai(
				`満員に戻す部隊 {move.butai} が戦場にいない（帳簿だけ {move.amount} 足した）`
			)
		end
		log(`軍団 {gundanId} の部隊 {move.butai} を {move.amount} 足して満員に戻した`)
		return `{move.butai}+{move.amount}`, nil
	end
	local jonin = if move.hikiiru and gundan.jonin then JoninService.get(gundan.jonin) else nil
	local haichi = if stageId then Haichi.get(stageId) else nil
	local kyoten: string? = nil
	local shubi = false
	for _, entry in if haichi then haichi.butai else {} do
		if entry.id == gundanId then
			kyoten = entry.kyoten
			shubi = entry.hoshin == "Boei"
			break
		end
	end
	-- 率いる将のいない部隊は、再起先の候補の並び（配置の saikiSaki）がある軍団なら、将が戻る所と同じ拠点に作る。無ければ配置の
	-- 拠点（遠い本陣に作ると、段が進むほど戦いに間に合わない。#704）
	if not jonin and gundan.saikiSaki then
		kyoten = Gundan.saikisakiOf(kouhoOf(gundan.gun), gundan.gun, gundan.saikiSaki) or kyoten
	end
	local position = if jonin
		then { x = jonin.position.x, z = jonin.position.z }
		elseif kyoten then ButaiService.kyotenPosition(kyoten)
		else nil
	local created = if position
		then ButaiService.add({
			id = move.butai,
			gun = gundan.gun,
			heisu = move.amount,
			position = position,
			jonin = if jonin then jonin.id else nil,
			kyoten = if jonin then JoninService.kyotenOf(jonin.id) or KyotenService.kyotenAt(position) else kyoten,
			shubi = shubi,
		})
		else nil
	if not created then
		-- 戦場に作れなければ、帳簿に入れた部隊を予備兵へ戻す（増援の合流で作れなかった時と同じ。損耗にしない）
		Gundan.removeButai(current, move.butai, "Henkyaku")
		addMondai(`満員に戻す部隊 {move.butai} を戦場に作れなかった`)
		return nil, "NoButai"
	end
	if jonin then
		JoninService.setButai(jonin.id, created.id)
	end
	HoshinService.inheritHoshin(created.id, gundanId)
	log(
		`軍団 {gundanId} の部隊 {created.id} を兵 {move.amount} で作り直して満員に戻した{if jonin
			then `（{jonin.id} が率いる）`
			else "（上忍なし）"}`
	)
	return `{created.id}={move.amount}{if jonin then "" else ":JoninNashi"}`, nil
end

function GundanService.start()
	StageService.started:Connect(onStarted)
	-- 再編・増援で作り直した部隊の兵にも、配置の部隊の兵の体を着せる（軍団の ID は配置の部隊の ID と同じ。#383 #384）
	GeninKotaiService.setGundanProvider(GundanService.gundanIdOf)
	-- 決着の瞬間に、終わっていない経路なしの待ちを打ち切る（再開の成功に数えない。決着の演出の秒を記録に入れない。#126）
	StageService.ketchaku:Connect(function()
		local current = state
		if current then
			Gundan.keiroUchikiri(current, os.clock())
			-- 待ったままの増援の待ちも打ち切り、1戦のまとめを1行で出力に出す（LogGundan によらない。本人のプレイの後にも読めるよう。
			-- #114 の PM判断 2026-10-27 13:51 の3「通常戦闘で発生する条件・兵数・継続時間を記録」）
			print(`[Gundan] 増援の待ち（決着。{stageId or "-"}）: {ZoenService.ketchaku(os.clock())}`)
		end
	end)
	StageService.finished:Connect(function()
		uninstall()
		unpublish()
	end)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			clear()
		elseif next ~= "Battle" then
			unpublish()
		end
	end)
	-- 撃破の合図は、帳簿の処理（撃破の知らせの札）の後に送り、その処理でこの将の札を送ったかを添える（#381。音は情報が
	-- 画面に出た時に鳴らすので、札を送った撃破は札が歓声を鳴らす）。処理が失敗しても合図は送る。処理の中で別の将が倒れても
	-- 外の撃破の記録を消さない
	JoninService.defeated:Connect(function(id: string, attacker: Player?)
		local mae = GundanService.gekihaChuFuda
		local fuda: { [string]: GundanNotice.Kind } = {}
		GundanService.gekihaChuFuda = fuda
		local ok, err = xpcall(onDefeated, debug.traceback, id, attacker)
		GundanService.gekihaChuFuda = mae
		GundanService.gekihaAizu(id, fuda[id])
		if not ok then
			error(err, 0)
		end
	end)
	-- 自分の軍の拠点の制圧の合図（#225）。帳簿の陥落の処理（kanrakuHook）とは別に、制圧の出来事ごとに送る
	KyotenService.seiatsu:Connect(function(kyotenId: string, gun: string)
		GundanService.seiatsuAizu(kyotenId, gun)
	end)
	ZoenService.setLogger(log)
	noticeRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("NotifyGundan") :: RemoteEvent
	registerDebugCommands()

	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < Config.Butai.MoveInterval then
			return
		end
		elapsed = 0
		-- 1回の失敗で帳簿が止まらないよう、失敗は警告にして次の間隔で続ける
		local ok, err = pcall(step)
		if not ok then
			warn(`GundanService: 軍団の帳簿を進められなかった: {err}`)
		end
	end)
end

return GundanService
