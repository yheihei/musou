--!strict
-- 軍団の帳簿と、上忍の軍団の状態の遷移（#181）。Roblox の API は使わない。
-- 軍団は兵の数を持つまとまりで、部隊として戦場に出ている現在兵と、まだ部隊に入っていない予備兵を持つ。
-- 軍団の残兵力は現在兵と予備兵の合計、軍の総兵力はその軍の全軍団の残兵力の合計、総兵力の差は味方軍 − 敵軍。
-- 値は Config.luau の Gundan 節にある。ゲームでは帳簿を使うステージ（Stages.luau の gundan。2026-10-21 20:14 の PM判断で
-- 今の全4ステージ）で GundanService がつなぐ。再出撃の兵力（Saishutsugeki の帳簿）とは別の数。
--
-- 帳簿の決まり
-- - どの部隊もどれか1つの軍団に属し、2つの軍団には数えない。現在兵は軍団の部隊の兵数の合計で、
--   個体として姿を現した下忍もその中に数える（個体の出し入れでは帳簿を動かさない）
-- - 残兵力が減るのは損耗だけ。戦闘（交戦・個体の撃破・秘計）、敗走（拠点の陥落で範囲の中にいた部隊の残り）、
--   陥落（陥落した拠点の守備の軍団の予備兵）、撃破（上忍が撃破されるたびに失う兵）の4つの理由で数える
-- - 補充・再編・増援・伏兵の出し入れは、同じ軍団の予備兵と現在兵の間で移すだけで、残兵力は変わらない。
--   別の軍団の予備兵は使わない（融通しない）。予備兵が 0 なら補充も再編も増援もしない
-- - 増援（#181 の PM判断 2026-10-23 00:38「補充へ帰らず、増援が将へ駆けつける」）は、予備兵から増援の部隊（zoen）へ移した時から
--   同じ軍団の現在兵の内数で、合流（gouryu）で将の率いる部隊へ移しても数え直さない（合流中も二重に数えない）。合流する前の
--   増援が倒れたら、ほかの部隊と同じく損耗で減る（将の部隊の兵数に先取りしない）
-- - 部隊の兵数は douki で戦場の兵数に合わせる。帳簿より少なければ差を1回だけ損耗にし、同じ値をもう一度渡しても減らさない。
--   帳簿より多い（補充を通していない）ときは合わせず、問題として返す
-- - 開始時の残兵力から損耗の合計を引くと、今の残兵力になる（kensa で確かめる）
-- - 残兵力と総兵力の 0 は勝敗にしない（勝敗は首領の撃破と本陣の制圧などのまま）
--
-- 所属（fromHaichi。ステージの配置から開始時の帳簿を作る）
-- - 上忍が率いる部隊は、その上忍の軍団（軍団 ID は配置の部隊 ID）。防衛の上忍の部隊も上忍の軍団で、
--   拠点の補充を受けるときもその軍団の予備兵から出す
-- - 上忍のいない部隊は、始まる拠点の守備の軍団の部隊。本陣なら首領の軍団（軍団長は首領）
-- - 上忍のいない部隊が始まらない拠点には、部隊の無い守備の軍団（Shubi<拠点 ID>。本陣なら首領の軍団）を作る
-- - 開始時の予備兵は、部隊の開始時の兵数 × YobiheiRate。部隊の無い守備の軍団は、守備の上限 × (1 + YobiheiRate)。
--   ステージと軍ごとの表（YobiheiRateStage。#534）に行があれば、YobiheiRate の代わりにその倍率を使う（yobiheiRateOf）
-- - ステージと軍の倍率（Config.luau の Butai 節の HeisuBairitsu。#134 の PM判断 2026-10-24 で伊賀1の敵軍だけ 1.5）は、部隊の開始時の
--   兵数（Haichi.heisuOf。予備兵はその兵数から出し、もう一度掛けない）と、部隊の無い守備の軍団の予備兵に掛ける（四捨五入）。
--   上忍の軍団の定員（saihenMax。増援が目指す数）は倍率を掛けた部隊の兵数で、部隊の無い守備の軍団の定員は守備の上限のまま
-- - 陥落の後にその拠点を取った軍（取り返した軍も）の守備は、取った軍の首領の軍団の予備兵から出す（hojuMotoOf。#134 の PM判断
--   2026-10-24 JST。前は取った側に守備の軍団が無く、補充も予備兵も 0 のままだった）。守備の部隊は首領の軍団の部隊として数え、
--   取った拠点のための新しい軍団や無償の兵は作らない（軍団の間で兵を移さない）。陥落で予備兵を失うのは、その拠点を守る守備・
--   首領の軍団（kyoten がその拠点）だけなので、取った拠点を失っても首領の軍団の予備兵は失わない（範囲の中の守備の部隊の残りは
--   敗走で失う）。孤立した拠点も補充する（両軍。2026-11-29）
-- - 伏兵部隊は、使った上忍か首領の軍団の予備兵から出す（プレイヤーが使ったら味方軍の首領の軍団。fukuheiGundanOf）。
--   上忍か首領の軍団が無いか退場していたら、首領の軍団へ振り替えずに所属不整合として記録し、出さない（fukuhei）。
--   予備兵が 0 なら出さず、不発の理由（NoYobihei）を返す（呼ぶ側は使用回数を消費しない）。
--   返却（戦闘中に潜んだまま外す伏兵部隊。伏兵の期限は #113 の PM判断 2026-10-24 で撤廃した）では、生き残った残りだけを
--   同じ軍団の予備兵へ返す。潜んだまま決着した伏兵部隊は返却されず（決着では呼ぶ側が部隊を片付けるだけで外さない）、残りは
--   現在兵のまま。決着からロビーまでの一時の値で、帳簿は次の出撃で作り直す（戦闘をまたいで兵を持ち越さない。#181 の
--   PM判断 2026-10-27）
--
-- 記録（kiroku。#134 のプレイ比較で見る）
-- - 拠点の陥落ごとに、範囲の中の部隊の残り（敗走）と守備の軍団の予備兵（陥落）がまとめて減った量と時刻
-- - 陥落した拠点を今持つ軍が、守備の部隊を作れなかった秒数（守備を出す軍団（hojuMotoOf。取った軍の首領の軍団）の予備兵が
--   尽きた間）
-- - 現在兵が残り予備兵が 0 のまま、上忍が再起待ちだった秒数（残った部隊だけが戦っている間）
-- - 所属不整合の文と、伏兵の不発の回数
-- - 軍団ごとの、予備兵が 0 のまま補充か再編ができなかった秒数（補充を求められて予備兵が 0 だった間は呼ぶ側が渡し、
--   率いる兵も予備兵も無く上忍が突撃していた間はここで数える）、上忍が再起待ちだった秒数の合計、再編中断になった回数
-- - 選んだ再編先ごとの、選んだ時刻・着いた時刻・諦めた（再編中断にした）理由と時刻
-- - 経路なしの待ち（向かえる再編先が無く、理由を持って待つ帰還不能と再編中断）ごとの、待ちに入った時刻、場面
--   （物理的に通れない道・相手の制圧・候補が全部危険。呼ぶ側が Hoshin.keiroShindan で求めて keiroKansoku で渡す）と
--   候補を外した理由、向かえる先が戻った（復旧）時刻、次の判断で再編先を選んだ時刻、実際に動き出した時刻、着いた時刻、
--   再編を再開した時刻（予備兵から最初に兵を移した時刻）と終わり方、待つ間の率いる部隊の交戦と兵力の会計（keiro）。
--   再編を再開できた回（Saikai）だけを再開の成功に数え、決着で打ち切られた回（Uchikiri）は数えない（keiroMatome）
-- - 相手の制圧で待つ間の再接続（比べる設定。Hoshin.decideSeiatsuSaisetsuzoku）を使った待ちは、同じ記録に、再接続を選んだ・
--   動き出した・再接続の拠点に入った・取り返した時刻と、戦力不足で下がるを選んだ・下がった先で待ち始めた時刻、往復と選び直しの
--   回数を残す（keiroKansoku の saisetsuzoku・keiroTorikaeshi。数え方は saisetsuzokuMatome）。帳簿の決まり（中断の間は兵を移さない）
--   は変えない
--
-- 上忍の軍団の状態（首領の軍団はいつも健在で、首領の撃破でも変えない。守備の軍団は健在と退場だけ）
-- #181 の PM判断 2026-10-23 00:38「補充へ帰らず、増援が将へ駆けつける」で、部隊を失った生存将の補充のための帰還（帰還・帰還不能・
-- 再編中断の待ち）をやめた。部隊を失っても、予備兵か合流中の増援があれば増援（Zoen）、どちらも無ければ突撃（Totsugeki）のまま
-- 戦場に残り、増援が将のもとへ走って合流する（増援の判断は Zoen.luau）。2026-10-23 20:00 の PM判断「再起後も自然増援へ統一」で、
-- 再起した上忍も再起先で再編せず、同じく増援か突撃に移る。帰還・帰還不能・再編・再編中断の型と関数（setSaihensaki・tochaku・
-- saihenStep・chudan・mitooshi・経路なしの記録）は窓口と記録の互換のために残すが、今の帳簿はこの4つの状態に入らない
-- - 健在（Kenzai）: 上忍が部隊を率いている。率いる兵が定員（saihenMax）より少なく予備兵があれば、増援が来る
-- - 増援（Zoen）: 率いる部隊を失った（全滅した）上忍と、再起して予備兵が残った上忍が、予備兵か合流中の増援があるので、補充へ
--   帰らずに今の方針で進軍・交戦を続け（単騎で戦う。行き先と戦い方は呼ぶ側。HoshinService と JoninService）、増援の合流を受ける。
--   最初の増援が合流したら、その兵で率いる部隊を作り直して健在に戻る。予備兵も合流中の増援も尽きたら突撃へ
-- - 帰還（Kikan）: 率いる部隊を失った上忍（部隊喪失）が再編先へ向かう（今は入らない）。再編先は呼ぶ側が決めて setSaihensaki で渡す
--   （決まるまでは nil）。着いたことも呼ぶ側が tochaku で知らせる（瞬間移動で着いたことにしない）。率いる部隊は無い
-- - 帰還不能（KikanFuno）: 向かえる再編先が無く、理由を持ってその場で待つ（今は入らない）。再編先が決まれば帰還へ。率いる部隊は無い
-- - 再編（Saihen。今は入らない。2026-10-23 20:00 の PM判断で再起の後に入れるのをやめた）: 旧仕様で、再起した上忍が再起先で、
--   予備兵から率いる部隊へ SaihenInterval ごとに SaihenHeisu を移す。進めてよいとき（安全で交戦していない。呼ぶ側が決める）だけ移し、部隊が再編の上限に届くか予備兵が尽きたら健在
--   （部隊が 0 なら突撃）。再編先を失った・孤立した・危険が続いたら、再編を打ち切って（chudan）、率いる部隊があれば健在、
--   無ければ増援（予備兵があれば）か突撃に移る（ほかの拠点へ補充に帰らない）
-- - 突撃（Totsugeki）: 率いる兵も予備兵も無い上忍が、補充を待たず、到達できる相手の拠点か相手の部隊へ進んで単騎で戦う
--   （#181 の PM判断 2026-10-22 18:42「兵力が尽きた生存将は戦い続ける」。前の「上忍だけで拠点を守る防備」を置き換えた）。
--   部隊を失ったときに予備兵が無い、帰還・帰還不能・再編中断（上忍だけ）の間に予備兵が尽きた、着いたときに予備兵が無い、
--   再編中に部隊を失って予備兵も無い、増援の間に予備兵も合流中の増援も尽きた、のどれでも移る。
--   再編先は持たない（行き先と戦い方は呼ぶ側。HoshinService と JoninService）。兵を無償で足さず、体力も戻さない。上忍が撃破
--   されたら、残兵力が 0 なら退場（無料で戻らない）。予備兵が戻れば（伏兵の返却）増援へ（#181 の PM判断 2026-10-23 00:38。
--   前は帰還へ戻した）
-- - 再編中断（SaihenChudan。今は入らない）: 再編中（再編先へ向かう帰還・再編）に再編先を失った（陥落。Soshitsu）・孤立した
--   （Koritsu）・危険が続いた（相手の部隊が範囲に ChudanKikenTime 秒いた。Kiken）・道が切れた（NoRoute）。理由を chudan に
--   持ち、再編先を外して、率いる部隊があれば率いたまま、生き残った上忍と残った部隊で新しい再編先へ向かう（呼ぶ側が選び直して
--   setSaihensaki で渡す。向かえる先が無ければ理由を reason に持って待つ）。着いて安全を確かめた後だけ（tochaku の anzen）、
--   同じ予備兵から再編を再開する（予備兵を増やさず、自動で健在にしない）。中断の間は兵を移さない（拠点の補充も受けない）
-- - 撃破の損耗（#533。本人 2026-12-13「やっぱ100人固定で減る感じにしよか」）: 上忍が撃破された時に、その軍団から GekihaSonmo
--   （足りなければ残り全部）を失う。予備兵 → 率いていた部隊 → 合流する前の増援 → ほかの残った部隊の順に引く（gekiha）。
--   両軍・全ステージ共通で、首領と守備の軍団には無い
-- - 再起待ち（Saikimachi）: 撃破の損耗の後も残兵力のある軍団の上忍が撃破された。SaikiDelay 秒たったら、
--   上限の SaikiHealth の体力で再起先に戻り（再起では兵を減らさない。#533）、予備兵が残れば増援、尽きたら突撃に移る
--   （#181 の PM判断 2026-10-23 20:00。再起先にとどまって再編しない）。予備兵が 0 なら再起しない。
--   現在兵があって予備兵が 0 のときは、理由を NoYobihei にして待つ（残った部隊は戦い続け、現役の兵を予備兵へ移さない）。
--   待つ間に残った部隊の補充などで予備兵が尽きたときも NoYobihei にし、伏兵の返却で予備兵が戻ったら外す（画面に「再出撃待ち」と
--   出し続けて、戻れない上忍を戻るように見せない）
-- - 撃破を数えるのは実際の撃破ごとに1回だけ（gekiha の2つ目の返り値）。再起待ち・退場の軍団への重ねての知らせは数えない
-- - 退場（Taijo）: 残兵力が 0 の軍団の上忍が撃破された（再起待ちの間に残兵力が 0 になったときも。突撃の上忍が撃破されたときも）。
--   戻らない
-- - 上忍が撃破された後に残った部隊は、上忍なしで同じ軍団に残る。合流する前の増援の部隊も、同じく上忍なしで残る（増援の印を外す。
--   現役の兵を予備兵へ移さない）。再起した上忍は、その部隊でなく予備兵から出す増援で部隊を立て直す（残った部隊と前の増援は、
--   率いる兵にも合流中の増援にも数えない）
-- - 拠点が陥落したら、その拠点で再編していた元の軍の軍団は、再編を打ち切る（拠点喪失。健在か増援か突撃に移る。今は再編に入らない）
--
-- 増援の帳簿（#181 の PM判断 2026-10-23 00:38）
-- - zoen: 健在か増援の上忍の軍団の予備兵から want まで（足りなければある分だけ）を、新しい増援の部隊として現在兵へ移す（印を付ける）。
--   何人出すか・いつ出すかは呼ぶ側（Zoen.plan）が決める
-- - gouryu: 増援の部隊を、将の率いる部隊へ移して帳簿から外す（残兵力は変わらない）。率いる部隊が無ければ（増援・突撃の上忍）、その兵で
--   率いる部隊を新しく作り（再編の部隊と同じ ID の決め方）、健在に戻す
-- - 増援の部隊が倒れたり陥落で敗走したりしたら、ほかの部隊と同じく損耗で減る（sonmo・douki・removeButai）

local Config = require("./Config")
local Gun = require("./Gun")
local Haichi = require("./Haichi")
local KaseiJonin = require("./KaseiJonin")
local KawariJonin = require("./KawariJonin")
local Kyoten = require("./Kyoten")
local Stages = require("./Stages")

export type Params = Config.GundanSection

-- 軍団の種類。上忍の軍団・首領の軍団・守備の軍団
export type Kind = "Jonin" | "Shuryo" | "Shubi"

export type Jotai =
	"Kenzai"
	| "Zoen"
	| "Kikan"
	| "KikanFuno"
	| "Saihen"
	| "Totsugeki"
	| "SaihenChudan"
	| "Saikimachi"
	| "Taijo"

-- 損耗の理由。戦闘（交戦・個体の撃破・秘計）・敗走（陥落で範囲の中にいた部隊の残り）・陥落（守備の軍団の予備兵）・
-- 撃破（上忍の撃破で軍団が失う兵。#533）
export type SonmoReason = "Sento" | "Haiso" | "Kanraku" | "Gekiha"

-- 帰還不能・再編中断・再起できない理由。候補の拠点が無い・候補がどれも危険（再編中断では、再編先の危険が続いた）・
-- 候補へ通れる道が無い（再編中断では、再編先へ通れる道が切れた）・予備兵が無い・再編先を失った（陥落）・再編先が孤立した
export type Reason = "NoCandidate" | "Kiken" | "NoRoute" | "NoYobihei" | "Soshitsu" | "Koritsu"

-- 部隊を外すときの残りの扱い。敗走は残りを損耗にし、返却は残りを同じ軍団の予備兵へ戻す
export type RemoveMode = "Haiso" | "Henkyaku"

-- 再起できなかった理由。再起待ちでない・待ちの秒数がまだ・予備兵が無い・再起先が無い
export type SaikiFailure = "NotSaikimachi" | "TooEarly" | "NoYobihei" | "NoDestination"

-- 伏兵部隊を出せなかった理由。所属が合わない（使った上忍か首領の軍団が無いか退場した。首領の軍団へ振り替えない）・
-- 予備兵が無い（不発。呼ぶ側は使用回数を消費しない）
export type FukuheiFailure = "Fuseigo" | "NoYobihei"

-- 拠点の陥落でまとめて減った兵の記録
export type KanrakuKiroku = {
	kyoten: string,
	-- 拠点を失った軍
	gun: Gun.Gun,
	-- 陥落した時刻（呼ぶ側の時計の秒。渡さなければ nil）
	at: number?,
	-- 範囲の中にいた部隊の残り（敗走の損耗）
	haiso: number,
	-- 守備の軍団の予備兵（陥落の損耗）
	kanraku: number,
}

-- 選んだ再編先の記録（時刻は呼ぶ側の時計の秒。渡さなければ nil）
export type SakiKiroku = {
	gundan: string,
	kyoten: string,
	-- 選んだ時刻
	at: number?,
	-- 着いた時刻（再起は戻った時刻）。着いていなければ nil
	tochakuAt: number?,
	-- 再起で戻った先か
	saiki: boolean?,
	-- 諦めた（再編中断にした）理由と時刻。諦めていなければ nil
	chudan: Reason?,
	chudanAt: number?,
}

-- 経路なしの待ちの終わり方。着いて再編を再開した（Saikai）・着いて予備兵が無く今の兵数のまま健在に戻った（Kenzai）・
-- 予備兵が尽きて上忍だけで突撃に移った（Totsugeki）・上忍が撃破された（Gekiha）・決着で観測が打ち切られた（Uchikiri）
export type KeiroOwari = "Saikai" | "Kenzai" | "Totsugeki" | "Gekiha" | "Uchikiri"

-- 軍団の兵の会計。現在兵・予備兵・損耗の合計
export type Kaikei = { genzaihei: number, yobihei: number, sonmo: number }

-- 経路なしの待ちの場面が変わった記録。bamen は場面（Hoshin.luau の Bamen）か、向かえる先が戻った Fukkyu
export type BamenRireki = { at: number?, bamen: string }

-- 相手の制圧で待つ間の再接続（#181 の比べる設定。Hoshin.decideSeiatsuSaisetsuzoku）の記録（時刻は呼ぶ側の時計の秒。
-- 渡さなければ nil）。再接続（取り返しに向かう）と、戦力不足で下がる（帰還 Kikan・下がった先で待つ Senryoku）を数える
export type SaisetsuzokuKiroku = {
	-- 前の観測の判断（Saisetsuzoku・Kikan・Senryoku。使っていなければ nil）と、部隊がその先の拠点の範囲の中にいたか
	riyu: string?,
	naka: boolean,
	-- 再接続を選んだ最初の時刻と回数（下がるか使わない判断から替わった回数）、最後に選んだ再接続の拠点と、選んだ時の位置
	sentakuAt: number?,
	kaisu: number,
	saki: string?,
	ichi: { x: number, z: number }?,
	-- 再接続を選んだ後に、目的地へ動いていて IdoKyori より離れた最初の時刻と、再接続の拠点の範囲に入った最初の時刻
	idoAt: number?,
	tochakuAt: number?,
	-- 選んだ再接続の拠点を自分の軍が制圧した（取り返した）最初の時刻と回数、そのとき部隊が範囲の中にいたか
	torikaeshiAt: number?,
	torikaeshiKaisu: number,
	torikaeshiNaka: boolean?,
	-- 戦力不足で下がるを選んだ最初の時刻と回数、最後の下がる先と、下がった先で待ち始めた最初の時刻
	taikyakuAt: number?,
	taikyakuKaisu: number,
	taikyakuSaki: string?,
	taikyakuTochakuAt: number?,
	-- 下がった後にまた再接続を選んだ回数（往復）と、同じ判断のまま先を別の拠点へ替えた回数（選び直し）
	ofuku: number,
	erabinaoshi: number,
}

-- 経路なしの待ちの記録（時刻は呼ぶ側の時計の秒。渡さなければ nil）。待ちに入ってから、向かえる先が戻り（復旧）、
-- 次の判断で再編先を選び、実際に動き出し、着いて、再編を再開するまでを1つに残す。選んだ後にまた向かえる先が無くなったら、
-- 同じ記録のまま数えて（saisetsudan）、選んでからの時刻を外して待ち直す
export type KeiroKiroku = {
	gundan: string,
	-- 待ちに入った時の状態（KikanFuno・SaihenChudan）と再編中断の理由、その前の再編先を諦めた（中断した）時刻、
	-- 率いる部隊があったか（残った部隊あり）
	jotai: Jotai,
	chudan: Reason?,
	chudanAt: number?,
	butai: boolean,
	-- 待ちに入った時の待つ理由（NoRoute・Kiken・NoCandidate）
	riyu: Reason?,
	kiretaAt: number?,
	-- 最初に見た場面と、その時の候補を外した理由（拠点 ID から引く）と、取り返せば向かえる相手の拠点
	bamen: string?,
	kouho: { [string]: string }?,
	torikaeshi: { string }?,
	-- 場面が変わった順の記録（向かえる先が戻ったら Fukkyu）
	rireki: { BamenRireki },
	-- 向かえる先が戻った最後の時刻と、その時の判断の先、戻った回数
	fukkyuAt: number?,
	fukkyuSaki: string?,
	fukkyuKaisu: number,
	-- 待ちの後に、次の判断で再編先を選んだ時刻と、最後に選んだ先、選んだ回数
	handanAt: number?,
	saki: string?,
	sentaku: number,
	-- 選んだ後の最初の観測の位置と、そこから目的地へ IdoKyori より動いた時刻
	handanIchi: { x: number, z: number }?,
	idoAt: number?,
	tochakuAt: number?,
	-- 再編を再開した時刻（予備兵から最初に兵を移した時刻）
	saihenAt: number?,
	owari: KeiroOwari?,
	owariAt: number?,
	-- 待つ間（次の判断の前）に、率いる部隊が交戦していた秒数と交戦を始めた回数、前の観測で交戦していたか
	kosenByo: number,
	kosenKaisu: number,
	kosenNow: boolean,
	-- 残った部隊ありで待ちに入った後に、率いる部隊を失った時刻
	butaiUshinaiAt: number?,
	-- 諦めた再編先（拠点 ID の集まり）と、それをまた選んだ回数（往復）、選んだ後にまた向かえる先が無くなった回数
	akirame: { [string]: boolean },
	ofuku: number,
	saisetsudan: number,
	-- 待ちに入った時と、最後に観測した時か終わった時の会計。会計の問題（待つ間に現在兵か予備兵が増えた）
	kaikeiMae: Kaikei,
	kaikeiAto: Kaikei,
	mondai: { string },
	-- 前に観測した時刻
	kansokuAt: number?,
	-- 相手の制圧で待つ間の再接続（比べる設定）を使った記録。使っていなければ nil
	saisetsuzoku: SaisetsuzokuKiroku?,
}

-- 経路なしの待ちの観測（呼ぶ側が戦場から求めて、部隊を進める間隔ごとに keiroKansoku に渡す）
export type KeiroKansoku = {
	-- 合流先の判断の診断（Hoshin.keiroShindan）で、向かえる先が無い（true）か、ある（false）か。診断できなければ nil
	kireta: boolean?,
	-- 向かえる先が無いときの場面と候補を外した理由と、取り返せば向かえる相手の拠点
	bamen: string?,
	kouho: { [string]: string }?,
	torikaeshi: { string }?,
	-- 向かえる先があるときの、診断の判断の先
	saki: string?,
	-- 上忍（率いる部隊があれば部隊）の位置と、目的地へ動いているか（交戦中は動いていない）
	position: { x: number, z: number }?,
	idochu: boolean?,
	-- 率いる部隊が交戦しているか
	kosen: boolean?,
	-- 相手の制圧で待つ間の再接続（比べる設定）の今の判断。riyu は Saisetsuzoku・Kikan・Senryoku、saki はその先の拠点、
	-- naka は部隊がその範囲の中にいるか。使っていなければ nil
	saisetsuzoku: { riyu: string, saki: string?, naka: boolean? }?,
}

-- 経路なしの待ちの区切りの間の秒数（どちらかの時刻が無ければ nil）。machi は待ちに入ってから向かえる先が戻るまで、
-- handan は戻ってから次の判断で選ぶまで、ido は選んでから動き出すまで、tochaku は選んでから着くまで、saihen は着いてから
-- 再編を再開するまで、zentai は待ちに入ってから終わるまで
export type KeiroJikan = {
	machi: number?,
	handan: number?,
	ido: number?,
	tochaku: number?,
	saihen: number?,
	zentai: number?,
}

-- 経路なしの待ちを、最初に見た場面と、残った部隊ありか上忍だけかで数えた行。saikai が再開の成功で、kenzai は着いたが
-- 予備兵が無かった回、totsugeki は予備兵が尽きて突撃に移った回、gekiha・uchikiri は再開の前に上忍が撃破されたか決着で
-- 打ち切られた回、keizoku はまだ終わっていない回
export type KeiroKazu = {
	bamen: string,
	butai: boolean,
	kaisu: number,
	saikai: number,
	kenzai: number,
	totsugeki: number,
	gekiha: number,
	uchikiri: number,
	keizoku: number,
}

-- 相手の制圧で待つ間の再接続（比べる設定）を使った経路なしの待ちの数え方。kiroku は再接続か下がるを選んだ記録の数、
-- saisetsuzoku・taikyaku はそれぞれを選んだ回数の合計、torikaeshi は再接続の拠点を取り返した記録の数（naka はそのうち部隊が
-- 範囲の中にいた数）、saikai は取り返した記録のうち同じ予備兵から再編を再開できた数、ofuku・erabinaoshi は往復と選び直しの
-- 回数の合計、saisetsudan は選んだ再編先がまた切れた回数の合計、mondai は会計の問題が残った記録の数
export type SaisetsuzokuKazu = {
	kiroku: number,
	saisetsuzoku: number,
	taikyaku: number,
	torikaeshi: number,
	naka: number,
	saikai: number,
	ofuku: number,
	erabinaoshi: number,
	saisetsudan: number,
	mondai: number,
}

-- 試験設定の比較で見る記録
export type Kiroku = {
	-- 陥落ごとの記録（陥落した順）
	kanraku: { KanrakuKiroku },
	-- 拠点 ID から引く、陥落した後に、拠点を持つ軍が守備の部隊を作れなかった秒数の合計
	shubiFuka: { [string]: number },
	-- 軍団 ID から引く、現在兵が残り予備兵が 0 のまま、上忍が再起待ちだった秒数の合計
	noYobihei: { [string]: number },
	-- 軍団 ID から引く、予備兵が 0 のまま補充か再編ができなかった秒数の合計
	hojuFuka: { [string]: number },
	-- 軍団 ID から引く、上忍が再起待ちだった秒数の合計
	saikiMachi: { [string]: number },
	-- 軍団 ID から引く、再編中断になった回数（中断の間に選び直した先を諦めたのは数えない。saki の記録に残る）
	chudan: { [string]: number },
	-- 選んだ再編先（選んだ順）
	saki: { SakiKiroku },
	-- 経路なしの待ち（待ちに入った順）
	keiro: { KeiroKiroku },
	-- 所属不整合の文（起きた順）
	fuseigo: { string },
	-- 伏兵の不発（予備兵が 0）の回数
	fuhatsu: number,
	-- 前に kirokuStep で時間を数えた時刻
	at: number?,
}

-- 再起先を選ぶときの拠点の中身
export type Kouho = {
	id: string,
	gun: Gun.Gun,
	honjin: boolean,
	-- 相手の軍の部隊が範囲の中にいない
	anzen: boolean,
	-- 兵站線につながっている（孤立していない）
	renketsu: boolean,
	-- 軍の本陣の中心までの距離
	kyori: number,
}

export type Gundan = {
	-- 軍団 ID。配置の部隊から作った軍団はその部隊 ID、部隊の無い守備の軍団は Shubi<拠点 ID>。部隊が 0 になっても変えない
	id: string,
	gun: Gun.Gun,
	kind: Kind,
	-- 軍団長（上忍か首領）のキャラクター ID。守備の軍団と、首領のいないステージの首領の軍団は nil
	jonin: string?,
	-- 守る拠点（首領と守備の軍団）。上忍の軍団は nil
	kyoten: string?,
	-- 再編で立て直す部隊の兵数の上限（開始時の部隊の兵数。部隊の無い守備の軍団は守備の上限）
	saihenMax: number,
	-- 予備兵
	yobihei: number,
	-- 部隊 ID から引く、軍団の部隊の兵数（現在兵の内訳）
	heisu: { [string]: number },
	-- 上忍が率いている部隊 ID（heisu の中の1つ）。率いていなければ nil
	butai: string?,
	-- 合流する前の増援の部隊 ID の集まり（heisu の中。#181 の PM判断 2026-10-23 00:38）
	zoen: { [string]: boolean },
	-- 開始時の残兵力
	shoki: number,
	-- 拠点が無償で出した兵の累計（kyotenHoju・kyotenShubi。本人 2026-11-14「拠点は無限に兵が出て良い」）。
	-- 残兵力は 開始時 + 無償の兵 − 損耗 になる
	musho: number,
	-- 理由ごとの損耗の合計
	sonmo: { [SonmoReason]: number },
	jotai: Jotai,
	-- 帰還・再編・再編中断の行き先の拠点 ID
	saihensaki: string?,
	-- 帰還不能か、再編中断で向かえる先が無いか、再起待ちで再起できない理由
	reason: Reason?,
	-- 再編中断の理由（Soshitsu・Koritsu・Kiken・NoRoute）。再編中断の間だけ
	chudan: Reason?,
	-- 再編先が危険になった時刻（危険が続く間だけ。ChudanKikenTime 秒続いたら再編中断）
	kikenAt: number?,
	-- 上忍が撃破された時刻（再起待ちの間だけ。時刻は呼ぶ側の時計の秒）
	gekihaAt: number?,
	-- 再編で次に兵を移せる時刻
	saihenAt: number?,
	-- 再起した回数
	saikiCount: number,
	-- 上忍が実際に撃破された回数（gekiha が数えた撃破。重ねての知らせは数えない。再起しても出し直しても減らない。#366。
	-- 「1 度倒れたか」の問い taoretaKotoAru が読む）
	gekihaKaisu: number,
	-- 上忍が撃破されたら再起させない軍団か（Haichi.luau の部隊の saikiNashi）。撃破の時に予備兵を損耗にする（gekiha）
	saikiNashi: boolean?,
	-- 再起してよい回数の上限（Haichi.luau の部隊の saikiKaisu。#366）。再起した回数がこの数に達した後の撃破は、再起させない
	-- 軍団と同じ（gekiha が予備兵を損耗にする）。nil なら上限なし（今までどおり、予備兵が尽きるまで再起する）
	saikiKaisu: number?,
	-- 再起先の候補の拠点 ID の並び（Haichi.luau の部隊の saikiSaki。#366）。再起先を選ぶ時に saikisakiOf へ渡す。nil なら
	-- 今までどおりの選び方
	saikiSaki: { string }?,
	-- 再起を待たせる将（Haichi.luau の部隊の saikiMatsu）。その将が戦場に立っている間は、GundanService が再起させない
	saikiMatsu: string?,
	-- 上忍が撃破されたら、残った兵が敗走する軍団か（#212 の無限の追手。setGekihaHaiso・dashinaosu が付ける）。撃破の時に
	-- 呼ぶ側（GundanService）が軍団の部隊を敗走で外すので、軍団はその場で退場し、同じ ID で出し直せる。予備兵も
	-- 再起させない軍団と同じく損耗にする（gekiha）
	gekihaHaiso: boolean?,
	-- 退場した後に出し直した回数（dashinaosu。出し直したことが無ければ nil）
	dashinaoshi: number?,
	-- 再編で作った部隊 ID に振った番号
	saihenCount: number,
}

-- 陥落の後にその拠点を取った軍の守備を出す軍団（#134 の PM判断 2026-10-24 JST）。gun は取った軍、gundan は取った軍の首領の軍団 ID
export type HojuMoto = { gun: Gun.Gun, gundan: string }

export type State = {
	-- 軍団 ID から引く軍団
	gundan: { [string]: Gundan },
	-- 足した順の軍団 ID
	order: { string },
	-- 部隊 ID から引く、属する軍団 ID
	butaiOf: { [string]: string },
	-- 拠点 ID から引く、陥落の後にその拠点を取った軍の守備を出す軍団（hojuMotoOf。陥落したことの無い拠点は無い）
	hojuMoto: { [string]: HojuMoto },
	-- 拠点の兵を帳簿の予備兵から切り離すか（Gundan 節の KyotenHojuMugen。fromHaichi が入れる。new は false）。
	-- 本人 2026-11-15「拠点は防衛力が0になるまで無限に兵士は出る。補充兵という概念がない」「総兵力は拠点の兵士数を入れない形に」。
	-- true の間は、拠点の補充と守備の部隊は予備兵を使わずに無償で出し（kyotenHoju・kyotenShubi）、総兵力・開始時の総兵力・
	-- 損耗の内訳は上忍の軍団だけを数える（首領と守備の軍団＝拠点の兵は入れない）
	kyotenMugen: boolean,
	kiroku: Kiroku,
}

-- 軍団を足すときの中身
export type AddSpec = {
	id: string,
	gun: Gun.Gun,
	kind: Kind,
	jonin: string?,
	kyoten: string?,
	saihenMax: number,
	-- 開始時の部隊と兵数（部隊 ID から引く）。省くと部隊なし
	heisu: { [string]: number }?,
	-- 上忍が率いる部隊（heisu の中の1つ）。上忍の軍団でだけ使う
	butai: string?,
	yobihei: number,
	-- 上忍が撃破されたら再起させないか（上忍の軍団でだけ使う。省くと再起する）
	saikiNashi: boolean?,
	-- 再起してよい回数の上限と、再起先の候補の拠点 ID の並び（上忍の軍団でだけ使う。省くと今までどおり。#366）
	saikiKaisu: number?,
	saikiSaki: { string }?,
	-- 再起を待たせる将（上忍の軍団でだけ使う。省くと待たない）
	saikiMatsu: string?,
}

-- 首領のキャラクター ID。軍で引く。首領のいない軍は nil
export type Shuryo = { Mikatagun: string?, Tekigun: string? }

-- 再編で予備兵から部隊へ移した兵。created は部隊を新しく帳簿に入れたか（呼ぶ側が再編先に部隊を作る）
export type SaihenMove = { butai: string, amount: number, created: boolean }

-- 増援の合流で将の率いる部隊へ移した兵（gouryu）。butai は移した先の率いる部隊、zoen は外した増援の部隊、created は率いる部隊を
-- 新しく帳簿に入れたか（呼ぶ側が将の位置に部隊を作り、将に率いさせる）
export type GouryuMove = { butai: string, zoen: string, amount: number, created: boolean }

-- 段の効果で満員に戻した兵（manin。#507）。butai は戻した部隊、amount は無償で足した兵、created は部隊を新しく帳簿に入れたか
-- （呼ぶ側が戦場に部隊を作る）、hikiiru は上忍が率いる部隊か（作ったなら将の位置に作って率いさせ、そうでなければ、
-- saikiSaki のある軍団は再起先と同じ拠点、無い軍団は配置の拠点に作る）
export type ManinMove = { butai: string, amount: number, created: boolean, hikiiru: boolean }

-- 撃破の損耗（#533）で、部隊から引いた兵（gekiha）。呼ぶ側が戦場の部隊の兵数を同じだけ減らす
export type GekihaHeri = { butai: string, amount: number }

-- 再編先の様子（呼ぶ側が戦場から求める。mitooshi に渡す）
export type SakiJokyo = {
	-- 再編先を自分の軍が持っている
	mochi: boolean,
	-- 再編先が兵站線で本陣につながっている（孤立していない）
	renketsu: boolean,
	-- 再編先が危険（相手の部隊が範囲の中にいる。敵軍の拠点では出撃したプレイヤーも）
	kiken: boolean,
}

local Gundan = {}

Gundan.kindList = { "Jonin", "Shuryo", "Shubi" } :: { Kind }
Gundan.jotaiList = {
	"Kenzai",
	"Zoen",
	"Kikan",
	"KikanFuno",
	"Saihen",
	"Totsugeki",
	"SaihenChudan",
	"Saikimachi",
	"Taijo",
} :: { Jotai }
Gundan.sonmoReasonList = { "Sento", "Haiso", "Kanraku", "Gekiha" } :: { SonmoReason }
Gundan.reasonList = { "NoCandidate", "Kiken", "NoRoute", "NoYobihei", "Soshitsu", "Koritsu" } :: { Reason }
-- 再編中断の理由になるもの
Gundan.chudanReasonList = { "Soshitsu", "Koritsu", "Kiken", "NoRoute" } :: { Reason }
Gundan.keiroOwariList = { "Saikai", "Kenzai", "Totsugeki", "Gekiha", "Uchikiri" } :: { KeiroOwari }
-- 経路なしの待ちの場面を数える順（Hoshin.luau の Bamen の順と、最初の場面が分からない Fumei）
Gundan.KEIRO_BAMEN_ORDER = { "Tsukodome", "Seiatsu", "Kiken", "Fukugo", "Nashi", "Fumei" }

-- 部隊の無い守備の軍団の ID の頭
Gundan.SHUBI_PREFIX = "Shubi"
-- 再編で作る部隊の ID の、軍団 ID の後ろに付ける語（軍団 ID と同じ部隊がもう帳簿にあるとき）
Gundan.SAIHEN_SUFFIX = "Saihen"

local function paramsOf(params: Params?): Params
	return params or Config.Gundan
end

-- 0 以上の整数にする
local function count(value: number): number
	return math.max(math.floor(value), 0)
end

local function newSonmo(): { [SonmoReason]: number }
	return { Sento = 0, Haiso = 0, Kanraku = 0, Gekiha = 0 }
end

local function newKiroku(): Kiroku
	return {
		kanraku = {},
		shubiFuka = {},
		noYobihei = {},
		hojuFuka = {},
		saikiMachi = {},
		chudan = {},
		saki = {},
		keiro = {},
		fuseigo = {},
		fuhatsu = 0,
		at = nil,
	}
end

-- 再編先へ向かう帰還・再編と、再編中断（再編先を見直す状態）か
local function isSaihenchu(jotai: Jotai): boolean
	return jotai == "Kikan" or jotai == "Saihen" or jotai == "SaihenChudan"
end

-- 軍団の、選んだ再編先 kyotenId の一番新しい記録。無ければ nil
local function sakiKirokuOf(state: State, gundanId: string, kyotenId: string): SakiKiroku?
	local list = state.kiroku.saki
	for index = #list, 1, -1 do
		local record = list[index]
		if record.gundan == gundanId then
			return if record.kyoten == kyotenId then record else nil
		end
	end
	return nil
end

-- 選んだ再編先を記録に足す
local function addSakiKiroku(state: State, gundanId: string, kyotenId: string, now: number?, saiki: boolean?)
	table.insert(state.kiroku.saki, {
		gundan = gundanId,
		kyoten = kyotenId,
		at = now,
		tochakuAt = if saiki then now else nil,
		saiki = saiki,
		chudan = nil,
		chudanAt = nil,
	})
end

-- 軍団の今の会計（現在兵・予備兵・損耗の合計）
local function kaikeiOf(gundan: Gundan): Kaikei
	local genzaihei = 0
	for _, value in gundan.heisu do
		genzaihei += value
	end
	local sonmo = 0
	for _, value in gundan.sonmo do
		sonmo += value
	end
	return { genzaihei = genzaihei, yobihei = gundan.yobihei, sonmo = sonmo }
end

-- 軍団の、終わっていない経路なしの待ちの記録。無ければ nil
local function keiroOf(state: State, gundanId: string): KeiroKiroku?
	local list = state.kiroku.keiro
	for index = #list, 1, -1 do
		local record = list[index]
		if record.gundan == gundanId then
			return if record.owari == nil then record else nil
		end
	end
	return nil
end

-- 向かえる再編先が無く、理由 reason を持って待つ。終わっていない記録があれば、選んだ後にまた向かえる先が無くなったとして
-- 数え、選んでからの時刻を外して待ち直す（同じ記録のまま）。無ければ待ちに入ったとして記録を足す
local function machiKeiro(state: State, gundan: Gundan, reason: Reason?, now: number?)
	local record = keiroOf(state, gundan.id)
	if record then
		if record.handanAt ~= nil then
			record.saisetsudan += 1
			record.handanAt = nil
			record.saki = nil
			record.handanIchi = nil
			record.idoAt = nil
			record.tochakuAt = nil
		end
		return
	end
	-- 待ちの前に諦めた再編先（その軍団の最後に選んだ再編先）の時刻
	local chudanAt: number? = nil
	for index = #state.kiroku.saki, 1, -1 do
		local saki = state.kiroku.saki[index]
		if saki.gundan == gundan.id then
			chudanAt = saki.chudanAt
			break
		end
	end
	local kaikei = kaikeiOf(gundan)
	table.insert(state.kiroku.keiro, {
		gundan = gundan.id,
		jotai = gundan.jotai,
		chudan = gundan.chudan,
		chudanAt = chudanAt,
		butai = gundan.butai ~= nil,
		riyu = reason,
		kiretaAt = now,
		bamen = nil,
		kouho = nil,
		torikaeshi = nil,
		rireki = {},
		fukkyuAt = nil,
		fukkyuSaki = nil,
		fukkyuKaisu = 0,
		handanAt = nil,
		saki = nil,
		sentaku = 0,
		handanIchi = nil,
		idoAt = nil,
		tochakuAt = nil,
		saihenAt = nil,
		owari = nil,
		owariAt = nil,
		kosenByo = 0,
		kosenKaisu = 0,
		kosenNow = false,
		butaiUshinaiAt = nil,
		akirame = {},
		ofuku = 0,
		saisetsudan = 0,
		kaikeiMae = kaikei,
		kaikeiAto = table.clone(kaikei),
		mondai = {},
		kansokuAt = nil,
		saisetsuzoku = nil,
	})
end

-- 待ちの後に、再編先 kyotenId を選んだ。最初に選んだ時刻を残し、前に諦めた先なら往復に数える
local function sentakuKeiro(state: State, gundan: Gundan, kyotenId: string, now: number?)
	local record = keiroOf(state, gundan.id)
	if not record then
		return
	end
	record.sentaku += 1
	if record.akirame[kyotenId] then
		record.ofuku += 1
	end
	record.saki = kyotenId
	if record.handanAt == nil then
		record.handanAt = now
	end
end

-- 経路なしの待ちの記録を、終わり方 owari で閉じる
local function closeKeiro(record: KeiroKiroku, gundan: Gundan?, owari: KeiroOwari, now: number?)
	record.owari = owari
	record.owariAt = now
	if gundan then
		record.kaikeiAto = kaikeiOf(gundan)
	end
end

-- 空の帳簿
function Gundan.new(): State
	return { gundan = {}, order = {}, butaiOf = {}, hojuMoto = {}, kyotenMugen = false, kiroku = newKiroku() }
end

-- 軍団を足す。同じ ID の軍団がいるか、部隊がもうほかの軍団に属していれば足さずに nil と理由を返す
function Gundan.add(state: State, spec: AddSpec): (Gundan?, string?)
	if state.gundan[spec.id] then
		return nil, `軍団 {spec.id} はもうある`
	end
	local heisu: { [string]: number } = {}
	local genzaihei = 0
	for butaiId, value in spec.heisu or {} do
		local owner = state.butaiOf[butaiId]
		if owner then
			return nil, `部隊 {butaiId} はもう軍団 {owner} に属する`
		end
		heisu[butaiId] = count(value)
		genzaihei += heisu[butaiId]
	end
	local led = spec.butai
	if led and heisu[led] == nil then
		return nil, `率いる部隊 {led} が軍団 {spec.id} の部隊に無い`
	end
	local yobihei = count(spec.yobihei)
	local gundan: Gundan = {
		id = spec.id,
		gun = spec.gun,
		kind = spec.kind,
		jonin = spec.jonin,
		kyoten = spec.kyoten,
		saihenMax = count(spec.saihenMax),
		yobihei = yobihei,
		heisu = heisu,
		butai = if spec.kind == "Jonin" then led else nil,
		zoen = {},
		shoki = genzaihei + yobihei,
		musho = 0,
		sonmo = newSonmo(),
		jotai = "Kenzai",
		saihensaki = nil,
		reason = nil,
		chudan = nil,
		kikenAt = nil,
		gekihaAt = nil,
		saihenAt = nil,
		saikiCount = 0,
		gekihaKaisu = 0,
		saikiNashi = if spec.kind == "Jonin" and spec.saikiNashi then true else nil,
		saikiKaisu = if spec.kind == "Jonin" and spec.saikiKaisu then count(spec.saikiKaisu) else nil,
		saikiSaki = if spec.kind == "Jonin" and spec.saikiSaki then table.clone(spec.saikiSaki) else nil,
		saikiMatsu = if spec.kind == "Jonin" then spec.saikiMatsu else nil,
		saihenCount = 0,
	}
	state.gundan[spec.id] = gundan
	table.insert(state.order, spec.id)
	for butaiId in heisu do
		state.butaiOf[butaiId] = spec.id
	end
	return gundan, nil
end

-- 守備の軍団（守備か首領の軍団）。拠点 kyotenId を守る、軍 gun の軍団のうち先に足したもの。無ければ nil
function Gundan.shubiOf(state: State, kyotenId: string, gun: Gun.Gun): Gundan?
	for _, id in state.order do
		local gundan = state.gundan[id]
		if gundan.kind ~= "Jonin" and gundan.kyoten == kyotenId and gundan.gun == gun then
			return gundan
		end
	end
	return nil
end

-- 拠点 kyotenId を持つ軍 gun が、そこに守備の部隊を作るときと、補充を受ける部隊がいない拠点の補充に使う予備兵を出す軍団
-- （#134 の PM判断 2026-10-24 JST）。陥落の後に gun が取った（取り返した）拠点なら、取った時に決めた gun の首領の軍団
-- （kanraku）。開始時から持つ拠点なら、その拠点の守備の軍団（shubiOf。本陣は首領の軍団）。退場した軍団と、どちらも無ければ nil
function Gundan.hojuMotoOf(state: State, kyotenId: string, gun: Gun.Gun): Gundan?
	local moto = state.hojuMoto[kyotenId]
	local gundan = if moto and moto.gun == gun then state.gundan[moto.gundan] else Gundan.shubiOf(state, kyotenId, gun)
	if gundan and gundan.jotai ~= "Taijo" then
		return gundan
	end
	return nil
end

-- 拠点が無償で兵を出すとき（KyotenHojuMugen）の、守備を出す軍団。hojuMotoOf と同じ選び方で、退場した軍団も返す
-- （兵が尽きて退場した守備の軍団も、拠点を持っている間は守備を出す）
local function mugenMotoOf(state: State, kyotenId: string, gun: Gun.Gun): Gundan?
	local moto = state.hojuMoto[kyotenId]
	return if moto and moto.gun == gun then state.gundan[moto.gundan] else Gundan.shubiOf(state, kyotenId, gun)
end

-- 軍 gun の拠点の兵を、帳簿の予備兵から切り離しているか（state.kyotenMugen）。将を再出撃させないステージの敵軍の拠点も
-- 切り離す（本人 2026-11-21 夜「拠点は兵数とかないって想定」「無限に出てほしい。じゃないと落とせない」「伊賀1はそうなってた」。
-- 再出撃しないのは将の軍団だけで、拠点は伊賀1 と同じく耐久が 0 になるまで無償で兵を出す）
local function mugenKa(state: State, _gun: Gun.Gun): boolean
	return state.kyotenMugen
end

-- ステージ stageId の軍 gun の、開始時の予備兵の倍率（#534。YobiheiRateStage の行。無ければ kihon、それも省くと YobiheiRate）
function Gundan.yobiheiRateOf(stageId: string, gun: Gun.Gun, params: Params?, kihon: number?): number
	local p = paramsOf(params)
	local stage = p.YobiheiRateStage[stageId]
	local rate = if stage then stage[gun] else nil
	return rate or kihon or p.YobiheiRate
end

-- ステージ stageId の、上忍が率いる配置の部隊 butai（兵数 heisu）の、上忍の軍団の中身。敵軍の将を再出撃させない
-- ステージ（Stages.luau の tekiSaikiNashi。#159 #536）の敵軍は、どの部隊も再起させない軍団にする。予備兵を持たない部隊
-- （Haichi.luau の yobiheiNashi）は予備兵 0
local function joninSpecOf(stageId: string, butai: Haichi.Butai, heisu: number, p: Params): AddSpec
	-- 加勢の上忍の軍団（#134）の倍率は、ステージの表に行が無ければ Config.luau の KaseiJonin 節の割合
	local kihon = if Haichi.isKaseiButai(butai.id) then Config.KaseiJonin.YobiheiRate else nil
	return {
		id = butai.id,
		gun = butai.gun,
		kind = "Jonin",
		jonin = butai.jonin,
		kyoten = nil,
		saihenMax = heisu,
		heisu = { [butai.id] = heisu },
		butai = butai.id,
		yobihei = if butai.yobiheiNashi then 0 else count(heisu * Gundan.yobiheiRateOf(stageId, butai.gun, p, kihon)),
		saikiNashi = butai.saikiNashi or (butai.gun == "Tekigun" and Stages.tekiSaikiNashiKa(stageId)),
		saikiKaisu = butai.saikiKaisu,
		saikiSaki = butai.saikiSaki,
		saikiMatsu = butai.saikiMatsu,
	}
end

-- 段の効果で後から出す部隊 butaiId（Haichi.luau の machi。#159 の PM判断 2026-11-20）を、出たときに上忍の軍団として帳簿へ足す
-- （兵数・定員・予備兵は開始時からいる上忍の軍団と同じ決まり）。足せなければ理由の文を返す
function Gundan.dasuMachi(
	state: State,
	haichi: Haichi.Haichi,
	butaiId: string,
	params: Params?,
	partySize: number?
): string?
	for _, butai in haichi.butai do
		if butai.id == butaiId then
			if not butai.machi or not butai.jonin then
				return `部隊 {butaiId} は上忍の率いる待つ部隊でない`
			end
			local value = Haichi.heisuOf(haichi.stageId, butai.id, partySize)
			if not value or value <= 0 then
				return `部隊 {butaiId} の兵数が Config.Butai.Heisu に無い`
			end
			local _, problem = Gundan.add(state, joninSpecOf(haichi.stageId, butai, count(value), paramsOf(params)))
			return problem
		end
	end
	return `部隊 {butaiId} が配置に無い`
end

-- ステージの配置から開始時の帳簿を作る（所属の決まりは先頭のコメント）。shuryo は両軍の首領のキャラクター ID。
-- 部隊の兵数は Config.luau の Butai 節（Haichi.heisuOf）で引き、無い部隊は入れずに問題として返す。
-- partySize（出撃したときの人数）を渡すと、敵将の部隊の兵数に人数の倍率が掛かる（Haichi.heisuOf。定員と予備兵もその兵数から出す）
function Gundan.fromHaichi(
	haichi: Haichi.Haichi,
	shuryo: Shuryo?,
	params: Params?,
	partySize: number?
): (State, { string })
	local p = paramsOf(params)
	local state = Gundan.new()
	state.kyotenMugen = p.KyotenHojuMugen
	local problems: { string } = {}
	local kyotenOf: { [string]: Haichi.Kyoten } = {}
	for _, kyoten in haichi.kyoten do
		kyotenOf[kyoten.id] = kyoten
	end
	local function shuryoOf(gun: Gun.Gun): string?
		if not shuryo then
			return nil
		end
		return if gun == "Mikatagun" then shuryo.Mikatagun else shuryo.Tekigun
	end
	-- 拠点 kyotenId が軍 gun の本陣か
	local function isHonjinOf(kyotenId: string, gun: Gun.Gun): boolean
		local kyoten = kyotenOf[kyotenId]
		return kyoten ~= nil and kyoten.honjin and kyoten.gun == gun
	end
	local function addOrReport(spec: AddSpec)
		local _, problem = Gundan.add(state, spec)
		if problem then
			table.insert(problems, problem)
		end
	end
	for _, butai in haichi.butai do
		local value = Haichi.heisuOf(haichi.stageId, butai.id, partySize)
		if not value or value <= 0 then
			table.insert(problems, `部隊 {butai.id} の兵数が Config.Butai.Heisu に無い`)
			continue
		end
		-- 段の効果で後から出す部隊（Haichi.luau の machi。#159）は、出るまで帳簿に入れない（dasuMachi で足す）
		if butai.machi then
			continue
		end
		local heisu = count(value)
		if butai.jonin then
			addOrReport(joninSpecOf(haichi.stageId, butai, heisu, p))
		else
			local honjin = isHonjinOf(butai.kyoten, butai.gun)
			addOrReport({
				id = butai.id,
				gun = butai.gun,
				kind = if honjin then "Shuryo" else "Shubi",
				jonin = if honjin then shuryoOf(butai.gun) else nil,
				kyoten = butai.kyoten,
				saihenMax = heisu,
				heisu = { [butai.id] = heisu },
				butai = nil,
				yobihei = count(heisu * Gundan.yobiheiRateOf(haichi.stageId, butai.gun, p)),
			})
		end
	end
	for _, kyoten in haichi.kyoten do
		if Gundan.shubiOf(state, kyoten.id, kyoten.gun) then
			continue
		end
		local max = Kyoten.shubiMax(kyoten.honjin)
		local rate = Gundan.yobiheiRateOf(haichi.stageId, kyoten.gun, p)
		addOrReport({
			id = `{Gundan.SHUBI_PREFIX}{kyoten.id}`,
			gun = kyoten.gun,
			kind = if kyoten.honjin then "Shuryo" else "Shubi",
			jonin = if kyoten.honjin then shuryoOf(kyoten.gun) else nil,
			kyoten = kyoten.id,
			saihenMax = max,
			heisu = nil,
			butai = nil,
			yobihei = count(Haichi.shokiHeiryokuOf(haichi.stageId, kyoten.gun, count(max * (1 + rate)))),
		})
	end
	return state, problems
end

-- ステージ ID から、配置（Haichi.luau）と首領（Stages.luau）を引いて開始時の帳簿を作る。配置が無ければ nil。
-- partySize（出撃したときの人数）を渡すと、その人数ぶんの加勢の上忍の部隊（#134。KaseiJonin.haichiOf）を足した配置から作り、
-- 加勢の上忍も配置の上忍と同じ上忍の軍団（兵数は Haichi.heisuOf、予備兵は Config.luau の KaseiJonin 節の YobiheiRate）になる。省くと配置の表だけ
-- kawari（StartInfo の kawari。#595）を渡すと、代わりの上忍が率いる顔ぶれから作る
function Gundan.forStage(
	stageId: string,
	params: Params?,
	partySize: number?,
	kawari: KawariJonin.Hyo?
): (State?, { string })
	local haichi = Haichi.get(stageId)
	if not haichi then
		return nil, { `ステージ {stageId} の配置が無い` }
	end
	local stage = Stages.get(stageId)
	if partySize then
		haichi = KaseiJonin.haichiOf(haichi, partySize, nil, stage, kawari)
	end
	local shuryo: Shuryo = if stage then { Mikatagun = stage.shuryo.mikatagun, Tekigun = stage.shuryo.tekigun } else {}
	return Gundan.fromHaichi(haichi, shuryo, params, partySize)
end

function Gundan.get(state: State, id: string): Gundan?
	return state.gundan[id]
end

-- 足した順の軍団の一覧（表は写し。軍団の表はそのもの）
function Gundan.list(state: State): { Gundan }
	local result = {}
	for _, id in state.order do
		table.insert(result, state.gundan[id])
	end
	return result
end

-- 部隊が属する軍団。帳簿に無い部隊なら nil
function Gundan.ofButai(state: State, butaiId: string): Gundan?
	local id = state.butaiOf[butaiId]
	return if id then state.gundan[id] else nil
end

-- 上忍か首領が率いる軍団。無ければ nil
function Gundan.ofJonin(state: State, characterId: string): Gundan?
	for _, id in state.order do
		local gundan = state.gundan[id]
		if gundan.jonin == characterId then
			return gundan
		end
	end
	return nil
end

-- 軍の首領の軍団。無ければ nil
function Gundan.shuryoOf(state: State, gun: Gun.Gun): Gundan?
	for _, id in state.order do
		local gundan = state.gundan[id]
		if gundan.kind == "Shuryo" and gundan.gun == gun then
			return gundan
		end
	end
	return nil
end

-- 伏兵部隊の兵を出す軍団。characterId が nil なら（プレイヤーが使った。試作では出所を首領の軍団とする）軍 gun の首領の軍団、
-- あれば（上忍か首領が使った）その上忍か首領の軍 gun の軍団。退場した軍団は使わない。上忍か首領の軍団が無いか退場していても、
-- 首領の軍団へ振り替えない（出所が変わって総数が増える経路を作らない）。使える軍団が無ければ nil と Fuseigo
function Gundan.fukuheiGundanOf(state: State, gun: Gun.Gun, characterId: string?): (Gundan?, FukuheiFailure?)
	local gundan = if characterId then Gundan.ofJonin(state, characterId) else Gundan.shuryoOf(state, gun)
	if gundan and gundan.gun == gun and gundan.jotai ~= "Taijo" then
		return gundan, nil
	end
	return nil, "Fuseigo"
end

-- 伏兵部隊を出す。出所の軍団（fukuheiGundanOf）の予備兵から want まで（足りなければある分だけ）出し、新しい部隊 butaiId として
-- 軍団に入れて、出した兵数を返す。所属が合わなければ所属不整合として記録して 0 と Fuseigo、予備兵が 0 なら不発として数えて
-- 0 と NoYobihei を返す（部隊は入れない。呼ぶ側は伏兵を出さず、使用回数を消費しない）。残兵力は変わらない
function Gundan.fukuhei(
	state: State,
	gun: Gun.Gun,
	characterId: string?,
	butaiId: string,
	want: number
): (number, FukuheiFailure?)
	local gundan, failure = Gundan.fukuheiGundanOf(state, gun, characterId)
	if not gundan then
		table.insert(
			state.kiroku.fuseigo,
			`伏兵 {butaiId}: {characterId or "プレイヤー"}（{gun}）の軍団が無いか退場している`
		)
		return 0, failure
	end
	local moved = Gundan.addButai(state, gundan.id, butaiId, want)
	if moved <= 0 then
		state.kiroku.fuhatsu += 1
		return 0, "NoYobihei"
	end
	return moved, nil
end

-- 現在兵。軍団の部隊の兵数の合計
function Gundan.genzaiheiOf(gundan: Gundan): number
	local total = 0
	for _, value in gundan.heisu do
		total += value
	end
	return total
end

-- 残兵力。現在兵と予備兵の合計
function Gundan.zanheiryokuOf(gundan: Gundan): number
	return Gundan.genzaiheiOf(gundan) + gundan.yobihei
end

-- 上忍か首領の兵力として画面に出す数。自分の軍団の残兵力に、首領なら、同じ首領のほかの軍団（本陣の守備の 2 隊目）の現在兵を足す。
-- 2 隊目の予備兵は足さない（増援も拠点の補充も 1 隊目の軍団だけが受けるので、使われない。#707）
function Gundan.heiryokuOf(state: State, gundan: Gundan): number
	local total = Gundan.zanheiryokuOf(gundan)
	if gundan.kind ~= "Shuryo" then
		return total
	end
	for _, id in state.order do
		local hoka = state.gundan[id]
		if hoka ~= gundan and hoka.kind == "Shuryo" and hoka.gun == gundan.gun and hoka.jonin == gundan.jonin then
			total += Gundan.genzaiheiOf(hoka)
		end
	end
	return total
end

-- 損耗の合計（理由を問わない）
function Gundan.sonmoOf(gundan: Gundan): number
	local total = 0
	for _, value in gundan.sonmo do
		total += value
	end
	return total
end

-- 軍 gun の総兵力に数える軍団か。拠点の兵を切り離す間（kyotenMugen）は上忍の軍団だけ（首領と守備の軍団は拠点の兵で、
-- 無限に出るので数えない。本人 2026-11-15）。切り離さなければ全軍団
local function kazoeru(state: State, gundan: Gundan, gun: Gun.Gun): boolean
	return gundan.gun == gun and (not mugenKa(state, gun) or gundan.kind == "Jonin")
end

-- 軍の総兵力。その軍の数える軍団（kazoeru。退場した軍団も 0 として）の残兵力の合計
function Gundan.soheiryokuOf(state: State, gun: Gun.Gun): number
	local total = 0
	for _, id in state.order do
		local gundan = state.gundan[id]
		if kazoeru(state, gundan, gun) then
			total += Gundan.zanheiryokuOf(gundan)
		end
	end
	return total
end

-- 帳簿の外の部隊（付いてくる人物の部隊とハヤテの直属隊。Stages.luau の goeiButai。将なし・補充なし）の、軍 gun の兵の合計
-- （#200 の本人の依頼 2026-11-27「味方の総兵力がずっと0のままなのを、ちゃんと今いる味方の兵数で表示してほしい」）。
-- 伊賀2 の味方軍は上忍の軍団を持たず、人物の部隊は帳簿に入らないので、帳簿だけの総兵力は 0 のままだった。
-- 画面と窓口の総兵力は、帳簿の総兵力（soheiryokuOf）にこの数を足す。補充は無い。拠点の守備は今までどおり入れない。
-- まだ戦場に出ていない（出番の前の）人物の部隊（debanMae が true。Tsuiju.debanMaeKa）は数えず、人物が付いた時から足す
-- （#200 の PM判断 2026-11-28。伊賀2 は開始 200、アトザが駆けつけると +40）
function Gundan.sotoHeiOf(list: { { gun: Gun.Gun, heisu: number, debanMae: boolean? } }, gun: Gun.Gun): number
	local total = 0
	for _, butai in list do
		if butai.gun == gun and butai.debanMae ~= true then
			total += math.max(butai.heisu, 0)
		end
	end
	return total
end

-- 軍の開始時の総兵力。その軍の数える軍団（kazoeru）の開始時の残兵力の合計（後から足した伏兵などの部隊は予備兵から出すので変わらない）
function Gundan.shokiOf(state: State, gun: Gun.Gun): number
	local total = 0
	for _, id in state.order do
		local gundan = state.gundan[id]
		if kazoeru(state, gundan, gun) then
			total += gundan.shoki
		end
	end
	return total
end

-- 軍の総兵力の減りの内訳。その軍の数える軍団（kazoeru）の、理由ごとの損耗の合計（表は新しく作る）。
-- 開始時の総兵力からこの合計を引くと、今の総兵力になる（拠点の無償の兵 musho は、数えない首領と守備の軍団にだけ付く）
function Gundan.gunSonmoOf(state: State, gun: Gun.Gun): { [SonmoReason]: number }
	local total = newSonmo()
	for _, id in state.order do
		local gundan = state.gundan[id]
		if kazoeru(state, gundan, gun) then
			for reason, value in gundan.sonmo do
				total[reason] += value
			end
		end
	end
	return total
end

-- 総兵力の差。味方軍の総兵力 − 敵軍の総兵力（味方軍が多ければ正、同じなら 0）
function Gundan.saOf(state: State): number
	return Gundan.soheiryokuOf(state, "Mikatagun") - Gundan.soheiryokuOf(state, "Tekigun")
end

-- 画面に出す総兵力の差の文。正は +、負は -（ASCII）を付け、同じなら 0。端数は 0 の側へ切り捨てる
function Gundan.saText(sa: number): string
	local value = if sa >= 0 then math.floor(sa) else -math.floor(-sa)
	if value > 0 then
		return `+{value}`
	elseif value < 0 then
		return `-{-value}`
	end
	return "0"
end

-- 損耗を記録する
local function addSonmo(gundan: Gundan, amount: number, reason: SonmoReason)
	if amount > 0 then
		gundan.sonmo[reason] += amount
	end
end

-- 残兵力が 0 になった軍団を退場させる。守備の軍団と、上忍が撃破された上忍の軍団だけ（生きている上忍と首領の軍団は残す）
local function settle(gundan: Gundan)
	if gundan.jotai == "Taijo" or Gundan.zanheiryokuOf(gundan) > 0 then
		return
	end
	if gundan.kind == "Shubi" or (gundan.kind == "Jonin" and gundan.jotai == "Saikimachi") then
		gundan.jotai = "Taijo"
		gundan.butai = nil
		gundan.zoen = {}
		gundan.saihensaki = nil
		gundan.reason = nil
		gundan.chudan = nil
		gundan.kikenAt = nil
		gundan.gekihaAt = nil
		gundan.saihenAt = nil
	end
end

-- 率いる部隊の兵数。率いていなければ 0
local function ledHeisuOf(gundan: Gundan): number
	local led = gundan.butai
	return if led then gundan.heisu[led] or 0 else 0
end

-- 突撃に移す（率いる兵も予備兵も無い上忍。#181 の PM判断 2026-10-22 18:42）。再編先と理由を外す（行き先は呼ぶ側が決める）。
-- 終わっていない経路なしの待ちの記録があれば、突撃で閉じる（時刻 now は省いてよい）
local function toTotsugeki(state: State?, gundan: Gundan, now: number?)
	gundan.jotai = "Totsugeki"
	gundan.saihensaki = nil
	gundan.saihenAt = nil
	gundan.reason = nil
	gundan.chudan = nil
	gundan.kikenAt = nil
	local keiro = if state then keiroOf(state, gundan.id) else nil
	if keiro then
		closeKeiro(keiro, gundan, "Totsugeki", now)
	end
end

-- 合流する前の増援の兵の合計（増援の部隊の兵数の和。#181 の PM判断 2026-10-23 00:38）
local function zoenHeisuOf(gundan: Gundan): number
	local total = 0
	for butaiId in gundan.zoen do
		total += gundan.heisu[butaiId] or 0
	end
	return total
end

-- 率いる部隊の無い生存将を、予備兵か合流中の増援があれば増援（Zoen）、どちらも無ければ突撃（toTotsugeki）にする（#181 の
-- PM判断 2026-10-23 00:38。補充へ帰らない）。再編先と理由を外す（行き先は呼ぶ側が決める）
local function toTanki(state: State?, gundan: Gundan, now: number?)
	if gundan.yobihei <= 0 and zoenHeisuOf(gundan) <= 0 then
		toTotsugeki(state, gundan, now)
		return
	end
	gundan.jotai = "Zoen"
	gundan.saihensaki = nil
	gundan.saihenAt = nil
	gundan.reason = nil
	gundan.chudan = nil
	gundan.kikenAt = nil
end

-- 再編を終える。率いる部隊があれば健在（再編先を外す）、無ければ突撃（率いる兵も予備兵も無い。経路なしの待ちの記録は呼ぶ側が閉じる）
local function finishSaihen(gundan: Gundan)
	gundan.saihenAt = nil
	if ledHeisuOf(gundan) > 0 then
		gundan.jotai = "Kenzai"
		gundan.saihensaki = nil
	else
		toTotsugeki(nil, gundan)
	end
end

-- 部隊を率いていない上忍の軍団の、増援と突撃を今の予備兵と合流中の増援に合わせる（#181 の PM判断 2026-10-22 18:42・
-- 2026-10-23 00:38）。増援の上忍の予備兵も合流中の増援も尽きたら突撃にし、突撃の上忍に予備兵が戻ったら（伏兵の返却）増援に戻す
-- （前は帰還に戻した）。旧仕様の帰還・帰還不能・再編中断（今は入らない）の上忍の予備兵が尽きていれば突撃にする。
-- 再編（予備兵から部隊を立て直している間）は、再編を進めるときと部隊を外すときに決める（finishSaihen）
local function syncTotsugeki(state: State, gundan: Gundan)
	if gundan.kind ~= "Jonin" or gundan.butai ~= nil then
		return
	end
	local jotai = gundan.jotai
	if jotai == "Zoen" or jotai == "Totsugeki" then
		local nokoru = gundan.yobihei > 0 or zoenHeisuOf(gundan) > 0
		if nokoru ~= (jotai == "Zoen") then
			toTanki(state, gundan)
		end
	elseif gundan.yobihei <= 0 and (jotai == "Kikan" or jotai == "KikanFuno" or jotai == "SaihenChudan") then
		toTotsugeki(state, gundan)
	end
end

-- 再起待ちの軍団の、予備兵なしの理由（NoYobihei）を今の予備兵に合わせる。予備兵が尽きていれば NoYobihei にし（再起先が無い
-- 理由より先に出す。再起でも予備兵を先に見る）、予備兵が戻っていれば外す（再起先が無い理由は、次の再起の試みで決め直す）
local function syncNoYobihei(gundan: Gundan)
	if gundan.jotai ~= "Saikimachi" then
		return
	end
	if gundan.yobihei <= 0 then
		gundan.reason = "NoYobihei"
	elseif gundan.reason == "NoYobihei" then
		gundan.reason = nil
	end
end

-- 補充。部隊の軍団の予備兵から want まで（予備兵が足りなければある分だけ）部隊へ移し、移した兵数を返す。
-- 残兵力は変わらない。帳簿に無い部隊か、予備兵が 0 なら 0（別の軍団の予備兵は使わない）。
-- 再編中断の上忍の軍団は、中断の間は兵を移さないので 0（再編で作り直した部隊が、配置の防衛の部隊と同じ ID で拠点の補充を
-- 受ける部隊に当たっていても、中断の間は補充しない）
function Gundan.hoju(state: State, butaiId: string, want: number): number
	local gundan = Gundan.ofButai(state, butaiId)
	if not gundan or (gundan.kind == "Jonin" and gundan.jotai == "SaihenChudan") then
		return 0
	end
	local moved = math.min(count(want), gundan.yobihei)
	if moved <= 0 then
		return 0
	end
	gundan.yobihei -= moved
	gundan.heisu[butaiId] += moved
	-- 再起待ちの上忍の残った部隊を補充して予備兵が尽きたら、再起できない理由を付ける
	syncNoYobihei(gundan)
	-- 部隊を失って帰る上忍の予備兵を、上忍の撃破の後に残った部隊の補充で使い切ったら、突撃に移る
	syncTotsugeki(state, gundan)
	return moved
end

-- 予備兵から want まで（足りなければある分だけ）出して、新しい部隊 butaiId として軍団に入れ、出した兵数を返す。
-- 残兵力は変わらない。軍団が無いか退場した、部隊 ID がもう帳簿にある、予備兵が 0 なら、部隊を入れずに 0
-- （補充で作る守備の部隊・伏兵部隊・再編の部隊）
function Gundan.addButai(state: State, gundanId: string, butaiId: string, want: number): number
	local gundan = state.gundan[gundanId]
	if not gundan or gundan.jotai == "Taijo" or state.butaiOf[butaiId] then
		return 0
	end
	local moved = math.min(count(want), gundan.yobihei)
	if moved <= 0 then
		return 0
	end
	gundan.yobihei -= moved
	gundan.heisu[butaiId] = moved
	state.butaiOf[butaiId] = gundan.id
	syncNoYobihei(gundan)
	syncTotsugeki(state, gundan)
	return moved
end

-- 拠点の補充（本人 2026-11-14「拠点は無限に兵が出て良い」・2026-11-15「補充兵という概念がない」）。拠点の兵を切り離す間
-- （state.kyotenMugen）は、予備兵を使わず、拠点が無償で want を部隊へ足す（musho に数える）。兵が尽きて退場した守備の軍団は
-- 健在に戻す。上忍の軍団の部隊（防衛の上忍が拠点の所属の拠点兵になっているとき）だけは、総兵力に数える兵なので今までどおり
-- 予備兵の分まで（hoju）。切り離さなければ hoju と同じ。増援・再起・伏兵・再編は予備兵からだけ（hoju・addButai・zoen は変えない）
function Gundan.kyotenHoju(state: State, butaiId: string, want: number): number
	local gundan = Gundan.ofButai(state, butaiId)
	if not gundan or not mugenKa(state, gundan.gun) or gundan.kind == "Jonin" then
		return Gundan.hoju(state, butaiId, want)
	end
	local amount = count(want)
	if amount <= 0 then
		return 0
	end
	if gundan.jotai == "Taijo" then
		gundan.jotai = "Kenzai"
	end
	gundan.musho += amount
	gundan.heisu[butaiId] += amount
	return amount
end

-- 拠点 kyotenId を持つ軍 gun の守備の部隊 butaiId を作り、出した兵数と守備を出した軍団を返す。拠点の兵を切り離す間
-- （state.kyotenMugen）は、守備を出す軍団（mugenMotoOf。首領か守備の軍団）の予備兵を使わず、拠点が無償で want を出す（musho）。
-- 守備を出す軍団が兵が尽きて退場していても、その拠点を持っている間は健在に戻して出す。切り離さなければ addButai と同じ
-- （hojuMotoOf の軍団の予備兵の分まで。退場なら出さない）
function Gundan.kyotenShubi(
	state: State,
	kyotenId: string,
	gun: Gun.Gun,
	butaiId: string,
	want: number
): (number, Gundan?)
	if not mugenKa(state, gun) then
		local moto = Gundan.hojuMotoOf(state, kyotenId, gun)
		return if moto then Gundan.addButai(state, moto.id, butaiId, want) else 0, moto
	end
	local gundan = mugenMotoOf(state, kyotenId, gun)
	local amount = count(want)
	if not gundan or state.butaiOf[butaiId] or amount <= 0 then
		return 0, gundan
	end
	if gundan.jotai == "Taijo" then
		gundan.jotai = "Kenzai"
	end
	gundan.musho += amount
	gundan.heisu[butaiId] = amount
	state.butaiOf[butaiId] = gundan.id
	return amount, gundan
end

-- 損耗。部隊の兵数を amount まで（部隊の兵数を超えない）減らし、減らした兵数を返す。理由を省くと戦闘。
-- 帳簿に無い部隊なら 0
function Gundan.sonmo(state: State, butaiId: string, amount: number, reason: SonmoReason?): number
	local gundan = Gundan.ofButai(state, butaiId)
	if not gundan then
		return 0
	end
	local current = gundan.heisu[butaiId]
	local loss = math.min(count(amount), current)
	if loss <= 0 then
		return 0
	end
	gundan.heisu[butaiId] = current - loss
	addSonmo(gundan, loss, reason or "Sento")
	-- 合流する前の増援が倒れて、予備兵も合流中の増援も尽きたら、増援の上忍は突撃に移る
	syncTotsugeki(state, gundan)
	settle(gundan)
	return loss
end

-- 軍団の予備兵を amount まで（予備兵を超えない）損耗にして減らし、減らした兵数を返す。理由を省くと戦闘。
-- 軍団が無ければ 0（窓口で予備兵 0 の場面を作る確認用）
function Gundan.sonmoYobihei(state: State, gundanId: string, amount: number, reason: SonmoReason?): number
	local gundan = state.gundan[gundanId]
	if not gundan then
		return 0
	end
	local loss = math.min(count(amount), gundan.yobihei)
	if loss <= 0 then
		return 0
	end
	gundan.yobihei -= loss
	addSonmo(gundan, loss, reason or "Sento")
	syncNoYobihei(gundan)
	syncTotsugeki(state, gundan)
	settle(gundan)
	return loss
end

-- 部隊の兵数を戦場の兵数 heisu に合わせる。帳簿より少なければ差を損耗にして（理由を省くと戦闘）減らした兵数を返す。
-- 同じ値をもう一度渡しても減らさない。帳簿より多いか、帳簿に無い部隊なら合わせずに 0 と問題を返す
function Gundan.douki(state: State, butaiId: string, heisu: number, reason: SonmoReason?): (number, string?)
	local gundan = Gundan.ofButai(state, butaiId)
	if not gundan then
		return 0, `部隊 {butaiId} は帳簿に無い`
	end
	local current = gundan.heisu[butaiId]
	local actual = count(heisu)
	if actual > current then
		return 0,
			`部隊 {butaiId} の兵数 {actual} が帳簿の {current} より多い（補充を通していない）`
	end
	return Gundan.sonmo(state, butaiId, current - actual, reason), nil
end

-- 部隊を帳簿から外し、残りの兵数を返す。残りは、敗走（Haiso）なら損耗、返却（Henkyaku）なら同じ軍団の予備兵に戻す。
-- 健在の上忍が率いる部隊を外したら、上忍は補充へ帰らずに、予備兵か合流中の増援があれば増援に、どちらも無ければ突撃に移る
-- （#181 の PM判断 2026-10-23 00:38「補充へ帰らず、増援が将へ駆けつける」。前は予備兵があれば帰還に移した）。
-- 合流する前の増援の部隊を外したら、増援の印も外す（敗走なら残りは損耗。増援の上忍の予備兵も合流中の増援も尽きたら突撃）。
-- 再編中に率いる部隊を外したら、予備兵があれば再編を続け（次に移すときに部隊を作り直す）、無ければ突撃に移る。
-- 突撃の上忍の軍団に返却で予備兵が戻れば、増援に戻る。帳簿に無い部隊なら 0
function Gundan.removeButai(state: State, butaiId: string, mode: RemoveMode): number
	local gundan = Gundan.ofButai(state, butaiId)
	if not gundan then
		return 0
	end
	local rest = gundan.heisu[butaiId]
	gundan.heisu[butaiId] = nil
	gundan.zoen[butaiId] = nil
	state.butaiOf[butaiId] = nil
	if rest > 0 then
		if mode == "Henkyaku" then
			gundan.yobihei += rest
			-- 予備兵が戻ったら、再起待ちの予備兵なしの理由を外す
			syncNoYobihei(gundan)
		else
			addSonmo(gundan, rest, "Haiso")
		end
	end
	if gundan.butai == butaiId then
		gundan.butai = nil
		if gundan.jotai == "Kenzai" then
			toTanki(state, gundan)
		elseif gundan.jotai == "Saihen" and gundan.yobihei <= 0 then
			toTotsugeki(state, gundan)
		end
	end
	syncTotsugeki(state, gundan)
	settle(gundan)
	return rest
end

-- 拠点 kyotenId が軍 gun から陥落したときの帳簿。haisoButai は範囲の中にいた軍 gun の部隊（潜んでいる伏兵部隊は入れない）で、
-- 残りを敗走の損耗にする。その拠点を守る軍 gun の守備の軍団（守備か首領の軍団）は予備兵を陥落の損耗にする
-- （範囲の外に出ていた部隊は残る）。その拠点で再編していた軍 gun の上忍の軍団は、再編を打ち切る（chudan。Soshitsu。拠点喪失。
-- 範囲の外にいて残った率いる部隊があれば健在、無ければ増援か突撃）。
-- 取った軍（gun の相手）の守備は、取った軍の首領の軍団の予備兵から出す（hojuMotoOf。#134 の PM判断 2026-10-24 JST）。
-- 前に取った軍 gun の首領の軍団は、拠点を守る軍団ではないので予備兵を失わない（範囲の中の守備の部隊は haisoButai で敗走する）。
-- まとめて減った量を、時刻 now（省いてよい）と一緒に記録に残す。減った残兵力の合計を返す
function Gundan.kanraku(state: State, kyotenId: string, gun: Gun.Gun, haisoButai: { string }, now: number?): number
	local haiso = 0
	for _, butaiId in haisoButai do
		local gundan = Gundan.ofButai(state, butaiId)
		if gundan and gundan.gun == gun then
			haiso += Gundan.removeButai(state, butaiId, "Haiso")
		end
	end
	local kanraku = 0
	for _, id in state.order do
		local gundan = state.gundan[id]
		if gundan.gun ~= gun or gundan.jotai == "Taijo" then
			continue
		end
		if gundan.kind ~= "Jonin" and gundan.kyoten == kyotenId then
			local yobihei = gundan.yobihei
			gundan.yobihei = 0
			addSonmo(gundan, yobihei, "Kanraku")
			kanraku += yobihei
			settle(gundan)
		elseif gundan.kind == "Jonin" and gundan.saihensaki == kyotenId and isSaihenchu(gundan.jotai) then
			Gundan.chudan(state, gundan.id, "Soshitsu", now)
		end
	end
	table.insert(state.kiroku.kanraku, { kyoten = kyotenId, gun = gun, at = now, haiso = haiso, kanraku = kanraku })
	-- 取った軍の守備を出す軍団を、取った軍の首領の軍団にする（首領の軍団が無ければ、前の決まりのまま守備の軍団で引く）
	local toru = Gun.opponentOf(gun)
	local shuryo = Gundan.shuryoOf(state, toru)
	state.hojuMoto[kyotenId] = if shuryo then { gun = toru, gundan = shuryo.id } else nil
	return haiso + kanraku
end

-- 上忍の軍団 gundan が、この先あと何回再起してよいか（#366）。上限なし（今までどおり、予備兵が尽きるまで）なら nil。
-- 再起させない印（saikiNashi）と残った兵が敗走する印（gekihaHaiso）の軍団は 0。再起してよい回数（saikiKaisu）のある軍団は、
-- 上限から再起した回数を引いた数（0 より小さくしない）。予備兵があるかは見ない（再起の元は今までどおり予備兵）
function Gundan.saikiNokoriOf(gundan: Gundan): number?
	if gundan.saikiNashi or gundan.gekihaHaiso then
		return 0
	end
	local jogen = gundan.saikiKaisu
	if jogen == nil then
		return nil
	end
	return math.max(jogen - gundan.saikiCount, 0)
end

-- 上忍の軍団 gundan の再起してよい回数の上限（窓口用。#366）。上限なしなら nil、再起させない印の軍団は 0
function Gundan.saikiJogenOf(gundan: Gundan): number?
	if gundan.saikiNashi then
		return 0
	end
	return gundan.saikiKaisu
end

-- 軍団 gundan の上忍が 1 度でも実際に撃破されたか（#366。再起して戦場に戻っていても true のまま。罠の主が倒れたかを、再起の
-- 欄を知らずに聞く。KyuchiService）
function Gundan.taoretaKotoAru(gundan: Gundan): boolean
	return gundan.gekihaKaisu > 0
end

-- 軍団 gundan の上忍が倒れていて、このまま待てば自分で戦場に戻るか（#366。再起待ちで予備兵がある。安全な再起先が無くて
-- 待っている間も true）。予備兵が無い再起待ち（再起しない）と退場は false。兵器を壊しに来る隊の出し直し（Heiki.taiHandanOf）が、
-- 再起の欄を知らずに「戻るのを待つか」を聞く
function Gundan.modoruMachiKa(gundan: Gundan): boolean
	return gundan.kind == "Jonin" and gundan.jotai == "Saikimachi" and gundan.yobihei > 0
end

-- 撃破の損耗（#533）。軍団 gundan から total（残兵力を超えない）を失わせ、部隊から引いた兵の一覧を返す。引く順は、予備兵 →
-- 率いていた部隊 led → 合流する前の増援 zoen → ほかの残った部隊（増援と残りは部隊 ID の順）
local function hikuGekiha(gundan: Gundan, total: number, led: string?, zoen: { [string]: boolean }): { GekihaHeri }
	local result: { GekihaHeri } = {}
	local nokori = total
	local yobihei = math.min(nokori, gundan.yobihei)
	gundan.yobihei -= yobihei
	nokori -= yobihei
	local ids = {}
	for butaiId in gundan.heisu do
		table.insert(ids, butaiId)
	end
	local function junOf(butaiId: string): number
		return if butaiId == led then 1 elseif zoen[butaiId] then 2 else 3
	end
	table.sort(ids, function(a, b)
		local junA, junB = junOf(a), junOf(b)
		if junA ~= junB then
			return junA < junB
		end
		return a < b
	end)
	for _, butaiId in ids do
		local amount = math.min(nokori, gundan.heisu[butaiId])
		if amount > 0 then
			gundan.heisu[butaiId] -= amount
			nokori -= amount
			table.insert(result, { butai = butaiId, amount = amount })
		end
	end
	addSonmo(gundan, total - nokori, "Gekiha")
	return result
end

-- 上忍の軍団の上忍が撃破された。先に GekihaSonmo の兵を撃破の損耗にし（hikuGekiha。#533）、残兵力があれば再起待ち（撃破された時刻 now から数える）、0 なら退場にして、状態と、
-- 実際の撃破として数えたか（撃破数と士気に数えてよいか）を返す。もう再起させない軍団（saikiNokoriOf が 0。再起させない印
-- saikiNashi #159・再起してよい回数 saikiKaisu を使い切った #366・残った兵が敗走する印 gekihaHaiso #212）は、残った予備兵を
-- 敗走の損耗にするので、残った部隊が無ければその場で退場、あれば予備兵なしの再起待ちになる（再起しない）。数えた撃破は
-- gekihaKaisu に足す（taoretaKotoAru）。率いていた部隊と、合流する前の増援の部隊（増援の印を外す）は、
-- 上忍なしで同じ軍団に残る（現役の兵を予備兵へ移さない）。予備兵が 0 なら理由を NoYobihei にする（残兵力があるので退場にしない）。
-- もう再起待ちか退場なら何もせず、数えない（撃破を二重に数えない）。首領と守備の軍団は変えない（首領の撃破は勝敗で決着し、
-- 首領は再起しない。数えるかは呼ぶ側の決まりのまま）。軍団が無ければ nil。3 つ目の値は、撃破の損耗で部隊から引いた兵
-- （呼ぶ側が戦場の部隊を同じだけ減らす。予備兵だけで足りた・数えない撃破なら空）
function Gundan.gekiha(state: State, gundanId: string, now: number, params: Params?): (Jotai?, boolean, { GekihaHeri })
	local gundan = state.gundan[gundanId]
	if not gundan then
		return nil, false, {}
	end
	if gundan.kind ~= "Jonin" then
		return gundan.jotai, true, {}
	end
	if gundan.jotai == "Saikimachi" or gundan.jotai == "Taijo" then
		return gundan.jotai, false, {}
	end
	local keiro = keiroOf(state, gundan.id)
	if keiro then
		closeKeiro(keiro, gundan, "Gekiha", now)
	end
	local heri = hikuGekiha(gundan, count(paramsOf(params).GekihaSonmo), gundan.butai, gundan.zoen)
	gundan.butai = nil
	gundan.zoen = {}
	gundan.saihensaki = nil
	gundan.saihenAt = nil
	gundan.reason = nil
	gundan.chudan = nil
	gundan.kikenAt = nil
	gundan.gekihaKaisu += 1
	-- もう再起させない軍団（再起させない印・再起してよい回数を使い切った・残った兵が敗走する印）は、残っていた予備兵を
	-- 敗走の損耗にして再起の元を残さない。残った部隊がいれば下の「予備兵なしの再起待ち」になり（残った兵は戦い続ける）、
	-- その兵が尽きたら退場する。伏兵を持たない上忍なら予備兵は戻らない
	if Gundan.saikiNokoriOf(gundan) == 0 and gundan.yobihei > 0 then
		addSonmo(gundan, gundan.yobihei, "Haiso")
		gundan.yobihei = 0
	end
	if Gundan.zanheiryokuOf(gundan) <= 0 then
		gundan.jotai = "Taijo"
		gundan.gekihaAt = nil
	else
		gundan.jotai = "Saikimachi"
		gundan.gekihaAt = now
		if gundan.yobihei <= 0 then
			gundan.reason = "NoYobihei"
		end
	end
	return gundan.jotai, true, heri
end

-- 上忍の軍団 gundanId に、上忍が撃破されたら残った兵が敗走する印を付けるか外す（#212 の無限の追手）。上忍の軍団でなければ false
function Gundan.setGekihaHaiso(state: State, gundanId: string, on: boolean): boolean
	local gundan = state.gundan[gundanId]
	if not gundan or gundan.kind ~= "Jonin" then
		return false
	end
	gundan.gekihaHaiso = if on then true else nil
	return true
end

-- 戦場にいる上忍の軍団 gundanId に、予備兵を amount 足す（無限の追手の兵を切らさないため。Config.luau の OiteMugen 節の Yobihei）。
-- 開始時の残兵力にも同じだけ足すので、総兵力は足した分だけ増え、検査は合う（manin と同じ）。足した数を返す。軍団が無い・上忍の
-- 軍団でない・再起待ちか退場・足す数が 0 以下なら 0
function Gundan.yobiheiTasu(state: State, gundanId: string, amount: number): number
	local gundan = state.gundan[gundanId]
	local value = count(amount)
	if not gundan or gundan.kind ~= "Jonin" or value <= 0 then
		return 0
	end
	if gundan.jotai == "Saikimachi" or gundan.jotai == "Taijo" then
		return 0
	end
	gundan.yobihei += value
	gundan.shoki += value
	return value
end

-- 退場した上忍の軍団 gundanId を、兵 heisu の部隊 butaiId を率いる健在の軍団として出し直す（#212 の無限の追手。本人の依頼
-- 2026-11-29「追手の上忍が無限にわいて来る」。敵の将は「イベント以外で再出撃しない」ので、その例外のイベントだけが呼ぶ）。
-- 予備兵は持たせず、上忍が撃破されたら残った兵が敗走する印（gekihaHaiso）を付ける。開始時の残兵力に heisu を足すので、
-- 総兵力は出した分だけ増える（損耗の合計は前の出撃の分を残す。残兵力 = 開始時 + 無償の兵 − 損耗 のまま）。
-- 出し直せなければ理由の文を返す（退場していない・部隊 ID がもう帳簿にある・兵数が 0 以下・上忍の軍団でない）
function Gundan.dashinaosu(state: State, gundanId: string, butaiId: string, heisu: number): string?
	local gundan = state.gundan[gundanId]
	if not gundan or gundan.kind ~= "Jonin" then
		return `軍団 {gundanId} は上忍の軍団でない`
	end
	if gundan.jotai ~= "Taijo" or Gundan.zanheiryokuOf(gundan) > 0 or next(gundan.heisu) ~= nil then
		return `軍団 {gundanId} は退場していない（{gundan.jotai}）`
	end
	local owner = state.butaiOf[butaiId]
	if owner then
		return `部隊 {butaiId} はもう軍団 {owner} に属する`
	end
	local value = count(heisu)
	if value <= 0 then
		return `軍団 {gundanId} を出し直す兵数が無い`
	end
	gundan.heisu = { [butaiId] = value }
	state.butaiOf[butaiId] = gundan.id
	gundan.butai = butaiId
	gundan.zoen = {}
	gundan.saihenMax = value
	gundan.shoki += value
	gundan.jotai = "Kenzai"
	gundan.saihensaki = nil
	gundan.reason = nil
	gundan.chudan = nil
	gundan.kikenAt = nil
	gundan.gekihaAt = nil
	gundan.saihenAt = nil
	gundan.gekihaHaiso = true
	gundan.dashinaoshi = (gundan.dashinaoshi or 0) + 1
	return nil
end

-- 帰還・帰還不能・再編・再編中断の上忍の軍団の再編先を決め、状態を返す。kyotenId が nil なら帰還不能にし、理由 reason
-- （省くと NoCandidate）を持たせる。今と同じ再編先なら変えない（再編を始め直さない）。別の再編先なら帰還に移る。
-- 再編中断の軍団は再編中断のまま、選び直した再編先へ向かうか（kyotenId）、理由を持って待つ（nil）。
-- 再編の軍団の再編先は変えない（先に chudan で打ち切る）。今の帳簿は帰還・帰還不能・再編中断に入らないので、この関数が状態を
-- 変えるのは旧仕様の状態だけ（#181 の PM判断 2026-10-23 00:38）。選んだ再編先は、時刻 now（省いてよい）と一緒に記録に残す。
-- 向かえる先が無く待つ（kyotenId が nil）ときは経路なしの待ちの記録を始め（続いていればそのまま）、待ちの後に再編先を選んだら
-- その時刻を記録に残す（keiro）。
-- 健在・増援・突撃・再起待ち・退場の軍団と、上忍の軍団でなければ変えない。軍団が無ければ nil
function Gundan.setSaihensaki(state: State, gundanId: string, kyotenId: string?, reason: Reason?, now: number?): Jotai?
	local gundan = state.gundan[gundanId]
	if not gundan then
		return nil
	end
	local jotai = gundan.jotai
	if gundan.kind ~= "Jonin" or (jotai ~= "KikanFuno" and not isSaihenchu(jotai)) then
		return jotai
	end
	-- 再編（旧仕様の、再起の後の再起先での再編。今は入らない）の再編先は替えない（先に chudan で打ち切る。#181 の PM判断
	-- 2026-10-23 00:38 で補充の帰還をやめたので、部隊を失った上忍だけの再編でも帰還・帰還不能に移さない）
	if jotai == "Saihen" and kyotenId ~= gundan.saihensaki then
		return jotai
	end
	if kyotenId == nil then
		if jotai ~= "SaihenChudan" then
			gundan.jotai = "KikanFuno"
		end
		gundan.saihensaki = nil
		gundan.saihenAt = nil
		gundan.kikenAt = nil
		gundan.reason = reason or "NoCandidate"
		machiKeiro(state, gundan, gundan.reason, now)
		return gundan.jotai
	end
	gundan.reason = nil
	if kyotenId == gundan.saihensaki then
		return jotai
	end
	if jotai ~= "SaihenChudan" then
		gundan.jotai = "Kikan"
	end
	gundan.saihensaki = kyotenId
	gundan.saihenAt = nil
	gundan.kikenAt = nil
	addSakiKiroku(state, gundan.id, kyotenId, now)
	sentakuKeiro(state, gundan, kyotenId, now)
	return gundan.jotai
end

-- 再編中（旧仕様の、再起した上忍の再起先での再編と、帰還・再編中断。今の帳簿はどれにも入らない）の上忍の軍団の再編を打ち切り、理由 reason（Soshitsu・
-- Koritsu・Kiken・NoRoute）で状態を返す（#181 の PM判断 2026-10-23 00:38「補充へ帰らず、増援が将へ駆けつける」。前は再編中断に
-- して、ほかの再編先を選び直させた）。再編先を外し、率いる部隊があれば健在（再編の途中の兵数のまま。定員に足りない分は増援が来る）、
-- 無ければ増援（予備兵がある）か突撃に移す。兵は動かさない（予備兵を増やさない）。打ち切った回数（再編中断の回数の記録）と、
-- 打ち切った再編先の理由と時刻 now（省いてよい）を記録に残す（旧仕様の再編中断の間に選び直した先を諦めたときは、回数に数えない）。
-- 再編先の無い軍団と、健在・増援・帰還不能・突撃・再起待ち・退場の軍団、上忍の軍団でなければ変えない。軍団が無ければ nil
function Gundan.chudan(state: State, gundanId: string, reason: Reason, now: number?): Jotai?
	local gundan = state.gundan[gundanId]
	if not gundan then
		return nil
	end
	local saki = gundan.saihensaki
	if gundan.kind ~= "Jonin" or not saki or not isSaihenchu(gundan.jotai) then
		return gundan.jotai
	end
	if gundan.jotai ~= "SaihenChudan" then
		state.kiroku.chudan[gundan.id] = (state.kiroku.chudan[gundan.id] or 0) + 1
	end
	local record = sakiKirokuOf(state, gundan.id, saki)
	if record and record.chudan == nil then
		record.chudan = reason
		record.chudanAt = now
	end
	-- 経路なしの待ちの後に選んだ先を諦めた（旧仕様。もう一度選んだら往復に数える）
	local keiro = keiroOf(state, gundan.id)
	if keiro then
		keiro.akirame[saki] = true
	end
	gundan.saihensaki = nil
	gundan.saihenAt = nil
	gundan.reason = nil
	gundan.chudan = nil
	gundan.kikenAt = nil
	if gundan.butai ~= nil then
		gundan.jotai = "Kenzai"
	else
		toTanki(state, gundan, now)
	end
	return gundan.jotai
end

-- 再編中の軍団の再編先を見直す。jokyo は再編先の様子。再編先を失った（Soshitsu）か孤立した（Koritsu）らすぐ、
-- 危険（Kiken）が ChudanKikenTime 秒続いたら（途切れたら数え直す）、再編を打ち切って（chudan）理由を返す。続けてよければ nil。
-- 再編中でないか再編先が無ければ何もしない
function Gundan.mitooshi(state: State, gundanId: string, jokyo: SakiJokyo, now: number, params: Params?): Reason?
	local p = paramsOf(params)
	local gundan = state.gundan[gundanId]
	if not gundan then
		return nil
	end
	if gundan.kind ~= "Jonin" or not gundan.saihensaki or not isSaihenchu(gundan.jotai) then
		gundan.kikenAt = nil
		return nil
	end
	local reason: Reason? = nil
	if not jokyo.mochi then
		reason = "Soshitsu"
	elseif not jokyo.renketsu then
		reason = "Koritsu"
	elseif jokyo.kiken then
		local since = gundan.kikenAt or now
		gundan.kikenAt = since
		if now - since >= p.ChudanKikenTime then
			reason = "Kiken"
		end
	else
		gundan.kikenAt = nil
	end
	if reason then
		Gundan.chudan(state, gundan.id, reason, now)
	end
	return reason
end

-- 帰還していた上忍が再編先に着いた。予備兵があって率いる部隊が再編の上限より少なければ再編（最初の兵は now から移せる）、
-- 予備兵が無いか部隊が上限に届いていれば、率いる部隊があれば健在、無ければ突撃に移り、状態を返す。
-- 再編中断で選び直した再編先に着いたときは、安全を確かめた後（anzen が true）だけ、同じ予備兵から再編を再開する
-- （anzen が false なら再編中断のまま待つ）。着いた時刻を記録に残す。
-- 帰還中か再編中断でないか、再編先が無ければ何もしない（再編を重ねて始めない）。軍団が無ければ nil
function Gundan.tochaku(state: State, gundanId: string, now: number, anzen: boolean?): Jotai?
	local gundan = state.gundan[gundanId]
	if not gundan then
		return nil
	end
	local saki = gundan.saihensaki
	if (gundan.jotai ~= "Kikan" and gundan.jotai ~= "SaihenChudan") or saki == nil then
		return gundan.jotai
	end
	if gundan.jotai == "SaihenChudan" and anzen == false then
		return gundan.jotai
	end
	local record = sakiKirokuOf(state, gundan.id, saki)
	if record and record.tochakuAt == nil then
		record.tochakuAt = now
	end
	gundan.chudan = nil
	if gundan.yobihei > 0 and ledHeisuOf(gundan) < gundan.saihenMax then
		gundan.jotai = "Saihen"
		gundan.saihenAt = now
	else
		finishSaihen(gundan)
	end
	-- 経路なしの待ちの後に着いた。予備兵が無ければ、今の兵数のまま健在か突撃に移って終わる（再開は最初に兵を移した時）
	local keiro = keiroOf(state, gundan.id)
	if keiro then
		keiro.tochakuAt = now
		if gundan.jotai == "Kenzai" then
			closeKeiro(keiro, gundan, "Kenzai", now)
		elseif gundan.jotai == "Totsugeki" then
			closeKeiro(keiro, gundan, "Totsugeki", now)
		end
	end
	return gundan.jotai
end

-- 再編で作る部隊 ID。軍団 ID の部隊が帳簿に無ければ軍団 ID（配置の部隊 ID を使い直す）、あれば軍団 ID の後ろに
-- Saihen と番号を付ける
local function newButaiId(state: State, gundan: Gundan): string
	if not state.butaiOf[gundan.id] then
		return gundan.id
	end
	local number = gundan.saihenCount
	local id
	repeat
		number += 1
		id = `{gundan.id}{Gundan.SAIHEN_SUFFIX}{number}`
	until not state.butaiOf[id]
	gundan.saihenCount = number
	return id
end

-- 再編を進める。再編中の軍団で、進めてよい（susumeru。安全で交戦していない）ときに、前に移してから SaihenInterval
-- たっていれば、予備兵から率いる部隊へ SaihenHeisu（1 未満は 1）まで（再編の上限と予備兵を超えない）移す。
-- 率いる部隊が無ければ、新しい部隊として帳簿に入れて率いる。部隊が上限に届くか予備兵が尽きたら再編を終え、
-- 率いる部隊があれば健在、無ければ突撃に移る（進めてよくないときも、予備兵が尽きていれば終える）。
-- 進めてよくないときは、移すのを次の間隔まで延ばす。
-- 移した兵（無ければ nil）を返す。同じ時刻に2回呼んでも1回しか移さない
local function saihenStepOf(state: State, gundan: Gundan, now: number, susumeru: boolean, p: Params): SaihenMove?
	if gundan.jotai ~= "Saihen" then
		return nil
	end
	if gundan.yobihei <= 0 or ledHeisuOf(gundan) >= gundan.saihenMax then
		finishSaihen(gundan)
		return nil
	end
	if not susumeru then
		gundan.saihenAt = now + p.SaihenInterval
		return nil
	end
	local at = gundan.saihenAt
	if at and now < at then
		return nil
	end
	local move: SaihenMove? = nil
	local want = math.min(math.max(count(p.SaihenHeisu), 1), gundan.saihenMax - ledHeisuOf(gundan))
	local led = gundan.butai
	if led then
		local moved = Gundan.hoju(state, led, want)
		if moved > 0 then
			move = { butai = led, amount = moved, created = false }
		end
	else
		local id = newButaiId(state, gundan)
		local moved = Gundan.addButai(state, gundan.id, id, want)
		if moved > 0 then
			gundan.butai = id
			move = { butai = id, amount = moved, created = true }
		end
	end
	gundan.saihenAt = now + p.SaihenInterval
	if gundan.yobihei <= 0 or ledHeisuOf(gundan) >= gundan.saihenMax then
		finishSaihen(gundan)
	end
	return move
end

-- 再編を進める（saihenStepOf）。経路なしの待ちの後に着いた軍団が、予備兵から最初に兵を移したら再開として記録を閉じる
-- （移す前に再編を終えたら、その状態で閉じる）
function Gundan.saihenStep(state: State, gundanId: string, now: number, susumeru: boolean, params: Params?): SaihenMove?
	local gundan = state.gundan[gundanId]
	if not gundan or gundan.kind ~= "Jonin" then
		return nil
	end
	local move = saihenStepOf(state, gundan, now, susumeru, paramsOf(params))
	local keiro = keiroOf(state, gundan.id)
	if keiro and keiro.tochakuAt ~= nil then
		if move then
			keiro.saihenAt = now
			closeKeiro(keiro, gundan, "Saikai", now)
		elseif gundan.jotai == "Kenzai" then
			closeKeiro(keiro, gundan, "Kenzai", now)
		elseif gundan.jotai == "Totsugeki" then
			closeKeiro(keiro, gundan, "Totsugeki", now)
		end
	end
	return move
end

-- 合流する前の増援の兵の合計（増援の部隊の兵数の和。#181 の PM判断 2026-10-23 00:38）。同じ軍団の現在兵の内数
function Gundan.zoenHeisuOf(gundan: Gundan): number
	return zoenHeisuOf(gundan)
end

-- 合流する前の増援の部隊 ID の一覧（名前の順）
function Gundan.zoenListOf(gundan: Gundan): { string }
	local list: { string } = {}
	for butaiId in gundan.zoen do
		table.insert(list, butaiId)
	end
	table.sort(list)
	return list
end

-- 部隊が合流する前の増援の部隊か
function Gundan.isZoen(state: State, butaiId: string): boolean
	local gundan = Gundan.ofButai(state, butaiId)
	return gundan ~= nil and gundan.zoen[butaiId] == true
end

-- 増援を出す（#181 の PM判断 2026-10-23 00:38「補充へ帰らず、増援が将へ駆けつける」）。健在か増援の上忍の軍団の予備兵から
-- want まで（足りなければある分だけ）出して、新しい増援の部隊 butaiId として現在兵へ移し（増援の印を付ける）、出した兵数を返す。
-- 残兵力は変わらない。何人・いつ出すかは呼ぶ側（Zoen.plan。定員の空き・合流中の増援・孤立を見る）が決める。
-- 軍団が無い・上忍の軍団でない・健在か増援でない・部隊 ID がもう帳簿にある・予備兵が 0 なら、部隊を入れずに 0
function Gundan.zoen(state: State, gundanId: string, butaiId: string, want: number): number
	local gundan = state.gundan[gundanId]
	if
		not gundan
		or gundan.kind ~= "Jonin"
		or (gundan.jotai ~= "Kenzai" and gundan.jotai ~= "Zoen")
		or state.butaiOf[butaiId]
	then
		return 0
	end
	local moved = math.min(count(want), gundan.yobihei)
	if moved <= 0 then
		return 0
	end
	gundan.yobihei -= moved
	gundan.heisu[butaiId] = moved
	gundan.zoen[butaiId] = true
	state.butaiOf[butaiId] = gundan.id
	return moved
end

-- 増援の合流（#181 の PM判断 2026-10-23 00:38）。増援の部隊 butaiId の兵を、同じ軍団の将の率いる部隊へ移して、増援の部隊を帳簿から
-- 外し、移した兵を返す。残兵力は変わらない（増援は出した時から現在兵の内数で、合流で数え直さない）。率いる部隊が無ければ（増援・
-- 突撃の上忍）、その兵で率いる部隊を新しく帳簿に入れて（再編の部隊と同じ ID の決め方）率いさせ、健在に戻す（呼ぶ側が将の位置に
-- 部隊を作る）。増援の部隊でない・兵数が 0（倒れ切った増援は、呼ぶ側が敗走で外す）・上忍の軍団が健在か増援か突撃でない
-- （撃破された上忍の増援は、上忍なしの部隊として残る）なら nil
function Gundan.gouryu(state: State, butaiId: string): GouryuMove?
	local gundan = Gundan.ofButai(state, butaiId)
	if not gundan or not gundan.zoen[butaiId] then
		return nil
	end
	local jotai = gundan.jotai
	if jotai ~= "Kenzai" and jotai ~= "Zoen" and jotai ~= "Totsugeki" then
		return nil
	end
	local amount = gundan.heisu[butaiId] or 0
	if amount <= 0 then
		return nil
	end
	gundan.heisu[butaiId] = nil
	gundan.zoen[butaiId] = nil
	state.butaiOf[butaiId] = nil
	local led = gundan.butai
	if led and gundan.heisu[led] ~= nil then
		gundan.heisu[led] += amount
		return { butai = led, zoen = butaiId, amount = amount, created = false }
	end
	local id = newButaiId(state, gundan)
	gundan.heisu[id] = amount
	state.butaiOf[id] = gundan.id
	gundan.butai = id
	gundan.jotai = "Kenzai"
	gundan.saihensaki = nil
	gundan.saihenAt = nil
	gundan.reason = nil
	gundan.chudan = nil
	gundan.kikenAt = nil
	return { butai = id, zoen = butaiId, amount = amount, created = true }
end

-- 段の効果で上忍の軍団 gundanId の部隊を満員（定員 saihenMax）に戻す（#507 の PM判断「祈りの始めに祭壇を守る隊を満員に戻す」）。
-- 足す兵は予備兵から出さず無償で、開始時の残兵力に足す（dashinaosu と同じ。総兵力は足した分だけ増え、検査は合う）。
-- 軍団 ID は配置の部隊 ID のままなので、再編・増援で部隊 ID が変わっていても、部隊が全滅していても軍団から引ける。
-- - 上忍が戦場にいて（健在・増援・突撃など）率いる部隊があれば、その部隊を定員まで足す
-- - 上忍が戦場にいて率いる部隊が無ければ（全滅して増援を待つ・突撃）、定員の部隊を新しく作って率いさせ、健在に戻す
--   （合流中の増援はそのまま。後で合流すれば定員を超える）
-- - 上忍が倒れていれば（再起待ち・退場）、上忍なしで残った部隊のうち兵の多いものを定員まで足し、無ければ定員の部隊を新しく
--   作る（上忍なし。再起は今の決まりのまま）。退場していたら、残兵力ができたので予備兵なしの再起待ちにする（gekiha と同じ形）
-- もう定員なら amount 0 で返す。軍団が無い・上忍の軍団でない・定員が 0 なら nil
function Gundan.manin(state: State, gundanId: string, now: number): ManinMove?
	local gundan = state.gundan[gundanId]
	if not gundan or gundan.kind ~= "Jonin" or gundan.saihenMax <= 0 then
		return nil
	end
	local teiin = gundan.saihenMax
	local taoreta = gundan.jotai == "Saikimachi" or gundan.jotai == "Taijo"
	local saki: string? = nil
	if not taoreta then
		local led = gundan.butai
		if led and gundan.heisu[led] ~= nil then
			saki = led
		end
	else
		-- 上忍なしで残った部隊のうち兵の多いもの（同じなら ID の順）
		for butaiId, heisu in gundan.heisu do
			local best = if saki then gundan.heisu[saki] else -1
			if heisu > best or (heisu == best and saki ~= nil and butaiId < saki) then
				saki = butaiId
			end
		end
	end
	if saki then
		local amount = math.max(teiin - gundan.heisu[saki], 0)
		gundan.heisu[saki] += amount
		gundan.shoki += amount
		return { butai = saki, amount = amount, created = false, hikiiru = not taoreta }
	end
	local id = newButaiId(state, gundan)
	gundan.heisu[id] = teiin
	state.butaiOf[id] = gundan.id
	gundan.shoki += teiin
	if taoreta then
		if gundan.jotai == "Taijo" then
			gundan.jotai = "Saikimachi"
			gundan.gekihaAt = now
			if gundan.yobihei <= 0 then
				gundan.reason = "NoYobihei"
			end
		end
	else
		gundan.butai = id
		gundan.jotai = "Kenzai"
		gundan.saihensaki = nil
		gundan.saihenAt = nil
		gundan.reason = nil
		gundan.chudan = nil
		gundan.kikenAt = nil
	end
	return { butai = id, amount = teiin, created = true, hikiiru = not taoreta }
end

-- 再起待ちの軍団が今再起できるか（撃破されてから SaikiDelay 秒たち、予備兵がある）
function Gundan.isSaikiReady(gundan: Gundan, now: number, params: Params?): boolean
	local p = paramsOf(params)
	local at = gundan.gekihaAt
	return gundan.jotai == "Saikimachi" and at ~= nil and now - at >= p.SaikiDelay and gundan.yobihei > 0
end

-- 再起待ちの上忍を、再起先の拠点 kyotenId に戻し、増援（Zoen）に移す（再起先の記録は残す）。兵は減らさない（撃破の時に
-- gekiha が GekihaSonmo を引いているので、再起の回数は有限のまま。#533。前は再起のたびに予備兵から 10 を引いた）。
-- #181 の PM判断 2026-10-23 20:00「再起後も自然増援へ統一」で、再起先にとどまって予備兵から部隊を立て直す再編（Saihen）に入れず、
-- 部隊を失った生存将と同じく、今の方針で進軍・交戦を続けながら、予備兵から出す増援の合流を受ける（toTanki。再編先は持たない）。
-- 撃破の前に残った部隊と合流する前だった増援は上忍なしで同じ軍団に残り、再起した上忍の率いる兵にも合流中の増援にも数えない
-- （複製しない）。戻した上忍の体力の、上限に対する割合（SaikiHealth）を返す。再起できなければ nil と理由を返し、
-- 予備兵が無いか再起先が無いときは理由を軍団に残す（再起先が無いときの理由は reason。省くと NoCandidate）
function Gundan.saiki(
	state: State,
	gundanId: string,
	kyotenId: string?,
	now: number,
	reason: Reason?,
	params: Params?
): (number?, SaikiFailure?)
	local p = paramsOf(params)
	local gundan = state.gundan[gundanId]
	if not gundan or gundan.jotai ~= "Saikimachi" then
		return nil, "NotSaikimachi"
	end
	local at = gundan.gekihaAt
	if at == nil or now - at < p.SaikiDelay then
		return nil, "TooEarly"
	end
	if gundan.yobihei <= 0 then
		gundan.reason = "NoYobihei"
		return nil, "NoYobihei"
	end
	if kyotenId == nil then
		gundan.reason = reason or "NoCandidate"
		return nil, "NoDestination"
	end
	gundan.saikiCount += 1
	gundan.gekihaAt = nil
	gundan.reason = nil
	gundan.butai = nil
	addSakiKiroku(state, gundan.id, kyotenId, now, true)
	toTanki(state, gundan, now)
	return p.SaikiHealth, nil
end

-- 拠点 kyotenId を持つ軍 gun が、そこに守備の部隊を作れるか。守備を出す軍団（hojuMotoOf。陥落の後に取った拠点は取った軍の
-- 首領の軍団、開始時から持つ拠点はその拠点の守備の軍団）があり、退場しておらず予備兵があれば true。
-- 拠点の兵を切り離す間（state.kyotenMugen）は、守備を出す軍団があれば true（予備兵と退場を問わない）
function Gundan.canCreateShubi(state: State, kyotenId: string, gun: Gun.Gun): boolean
	if mugenKa(state, gun) then
		return mugenMotoOf(state, kyotenId, gun) ~= nil
	end
	local moto = Gundan.hojuMotoOf(state, kyotenId, gun)
	return moto ~= nil and moto.yobihei > 0
end

-- 記録の時間を now まで進める。owners は拠点 ID から引く今の持ち主の軍。陥落したことのある拠点を持つ軍が守備の部隊を
-- 作れない間と、現在兵が残り予備兵が 0 のまま上忍が再起待ちの間と、上忍が再起待ちの間と、予備兵が 0 のまま補充か再編が
-- できない間（hojuMachi は補充を求められて予備兵が 0 だった軍団 ID の集まり。率いる兵も予備兵も無く突撃している上忍の軍団は
-- ここで数える）を、前に進めた時刻からの秒数だけ足す（初回は数えない）
function Gundan.kirokuStep(state: State, owners: { [string]: Gun.Gun }, now: number, hojuMachi: { [string]: boolean }?)
	local kiroku = state.kiroku
	local before = kiroku.at
	kiroku.at = now
	local dt = if before then math.max(now - before, 0) else 0
	if dt <= 0 then
		return
	end
	for _, id in state.order do
		local gundan = state.gundan[id]
		if gundan.jotai == "Saikimachi" then
			kiroku.saikiMachi[id] = (kiroku.saikiMachi[id] or 0) + dt
		end
		local fuka = (hojuMachi ~= nil and hojuMachi[id] == true and gundan.yobihei <= 0)
			or (gundan.jotai == "Totsugeki" and gundan.yobihei <= 0)
		if fuka then
			kiroku.hojuFuka[id] = (kiroku.hojuFuka[id] or 0) + dt
		end
	end
	local fallen: { [string]: boolean } = {}
	for _, record in kiroku.kanraku do
		fallen[record.kyoten] = true
	end
	for kyotenId in fallen do
		local owner = owners[kyotenId]
		if owner and not Gundan.canCreateShubi(state, kyotenId, owner) then
			kiroku.shubiFuka[kyotenId] = (kiroku.shubiFuka[kyotenId] or 0) + dt
		end
	end
	for _, id in state.order do
		local gundan = state.gundan[id]
		if gundan.jotai == "Saikimachi" and gundan.yobihei <= 0 and Gundan.genzaiheiOf(gundan) > 0 then
			kiroku.noYobihei[id] = (kiroku.noYobihei[id] or 0) + dt
		end
	end
end

-- 軍団の、終わっていない経路なしの待ちの記録（表はそのもの）。無ければ nil
function Gundan.keiroOpenOf(state: State, gundanId: string): KeiroKiroku?
	return keiroOf(state, gundanId)
end

-- 会計の問題を、同じ文を重ねずに足す
local function addKeiroMondai(record: KeiroKiroku, message: string)
	if not table.find(record.mondai, message) then
		table.insert(record.mondai, message)
	end
end

-- 相手の制圧で待つ間の再接続の判断の種類。再接続（Saisetsuzoku）、戦力不足で下がる（Kikan・Senryoku をまとめて Taikyaku）、
-- 使っていない（nil）
local function saisetsuzokuModeOf(riyu: string?): string?
	if riyu == "Saisetsuzoku" then
		return "Saisetsuzoku"
	elseif riyu == "Kikan" or riyu == "Senryoku" then
		return "Taikyaku"
	end
	return nil
end

local function newSaisetsuzokuKiroku(): SaisetsuzokuKiroku
	return {
		riyu = nil,
		naka = false,
		sentakuAt = nil,
		kaisu = 0,
		saki = nil,
		ichi = nil,
		idoAt = nil,
		tochakuAt = nil,
		torikaeshiAt = nil,
		torikaeshiKaisu = 0,
		torikaeshiNaka = nil,
		taikyakuAt = nil,
		taikyakuKaisu = 0,
		taikyakuSaki = nil,
		taikyakuTochakuAt = nil,
		ofuku = 0,
		erabinaoshi = 0,
	}
end

-- 相手の制圧で待つ間の再接続（比べる設定）の今の判断を、経路なしの待ちの記録に渡す（keiroKansoku から）。
-- - 再接続に替わったら回数を足し（下がる判断から替わったら往復にも数える）、最初に選んだ時刻と、選んだ時の位置を残す。
--   同じ再接続のまま先が替わったら選び直しに数える
-- - 再接続を選んだ後に、目的地へ動いていて選んだ時の位置から IdoKyori より離れたら動き出し、先の範囲に入ったら着いたとする
-- - 下がるに替わったら回数を足し、下がった先で待ち始めた（Senryoku）最初の時刻を残す。同じ下がるのまま先が替わったら選び直し
local function kansokuSaisetsuzoku(record: KeiroKiroku, kansoku: KeiroKansoku, now: number, p: Params)
	local value = kansoku.saisetsuzoku
	local mode = saisetsuzokuModeOf(if value then value.riyu else nil)
	if not value or not mode then
		local open = record.saisetsuzoku
		if open then
			open.riyu = nil
			open.naka = false
		end
		return
	end
	local kiroku = record.saisetsuzoku or newSaisetsuzokuKiroku()
	record.saisetsuzoku = kiroku
	local before = saisetsuzokuModeOf(kiroku.riyu)
	local position = kansoku.position
	if mode == "Saisetsuzoku" then
		if before ~= "Saisetsuzoku" or value.saki ~= kiroku.saki then
			if before ~= "Saisetsuzoku" then
				kiroku.kaisu += 1
				if kiroku.sentakuAt == nil then
					kiroku.sentakuAt = now
				end
				if before == "Taikyaku" then
					kiroku.ofuku += 1
				end
			else
				kiroku.erabinaoshi += 1
			end
			kiroku.ichi = if position then { x = position.x, z = position.z } else nil
		end
		kiroku.saki = value.saki
		local ichi = kiroku.ichi
		if kiroku.idoAt == nil and ichi and position and kansoku.idochu then
			local dx, dz = position.x - ichi.x, position.z - ichi.z
			if dx * dx + dz * dz > p.IdoKyori * p.IdoKyori then
				kiroku.idoAt = now
			end
		end
		if value.naka and kiroku.tochakuAt == nil then
			kiroku.tochakuAt = now
		end
	else
		if before ~= "Taikyaku" then
			kiroku.taikyakuKaisu += 1
			if kiroku.taikyakuAt == nil then
				kiroku.taikyakuAt = now
			end
		elseif value.saki ~= kiroku.taikyakuSaki then
			kiroku.erabinaoshi += 1
		end
		kiroku.taikyakuSaki = value.saki
		if value.riyu == "Senryoku" and kiroku.taikyakuTochakuAt == nil then
			kiroku.taikyakuTochakuAt = now
		end
	end
	kiroku.riyu = value.riyu
	kiroku.naka = value.naka == true
end

-- 経路なしの待ちの記録を、時刻 now の観測 kansoku で進める（部隊を進める間隔ごと）。終わっていない記録が無ければ何もしない。
-- - 再編先を選ぶ前（待つ間）は、診断の場面が変わるたびに記録し（最初に見た場面と候補を外した理由を残す）、向かえる先が
--   戻ったら復旧の時刻と判断の先を残す。率いる部隊が交戦していた秒数（前の観測から続いていた間）と始めた回数を数える
-- - 選んだ後は、最初の観測の位置から、目的地へ動いている間に IdoKyori より離れたら動き出した時刻にする
-- - 残った部隊ありで待ちに入った後に率いる部隊を失ったら、その時刻を残す
-- - 相手の制圧で待つ間の再接続（比べる設定）の判断を渡されたら、再接続と戦力不足で下がるの時刻と回数を数える（kansokuSaisetsuzoku）
-- - 着くまでの間に、待ちに入った時より現在兵か予備兵が増えていたら、会計の問題にする（中断の間は兵を移さず、無償で増やさない）
function Gundan.keiroKansoku(state: State, gundanId: string, now: number, kansoku: KeiroKansoku, params: Params?)
	local p = paramsOf(params)
	local gundan = state.gundan[gundanId]
	local record = if gundan then keiroOf(state, gundanId) else nil
	if not gundan or not record then
		return
	end
	local before = record.kansokuAt
	local dt = if before then math.max(now - before, 0) else 0
	record.kansokuAt = now
	if record.handanAt == nil then
		local kireta = kansoku.kireta
		if kireta ~= nil then
			local bamen = if kireta then kansoku.bamen or "Nashi" else "Fukkyu"
			local last = record.rireki[#record.rireki]
			if not last or last.bamen ~= bamen then
				table.insert(record.rireki, { at = now, bamen = bamen })
				if not kireta then
					record.fukkyuAt = now
					record.fukkyuSaki = kansoku.saki
					record.fukkyuKaisu += 1
				end
			end
			if kireta and record.bamen == nil then
				record.bamen = bamen
				record.kouho = if kansoku.kouho then table.clone(kansoku.kouho) else nil
				record.torikaeshi = if kansoku.torikaeshi then table.clone(kansoku.torikaeshi) else nil
			end
		end
		if record.kosenNow then
			record.kosenByo += dt
		end
		if kansoku.kosen and not record.kosenNow then
			record.kosenKaisu += 1
		end
		record.kosenNow = kansoku.kosen == true
	elseif record.idoAt == nil and kansoku.position then
		local position = kansoku.position
		local ichi = record.handanIchi
		if not ichi then
			record.handanIchi = { x = position.x, z = position.z }
		elseif kansoku.idochu then
			local dx, dz = position.x - ichi.x, position.z - ichi.z
			if dx * dx + dz * dz > p.IdoKyori * p.IdoKyori then
				record.idoAt = now
			end
		end
	end
	if record.butai and gundan.butai == nil and record.butaiUshinaiAt == nil then
		record.butaiUshinaiAt = now
	end
	kansokuSaisetsuzoku(record, kansoku, now, p)
	local kaikei = kaikeiOf(gundan)
	record.kaikeiAto = kaikei
	if record.tochakuAt == nil then
		local mae = record.kaikeiMae
		if kaikei.genzaihei > mae.genzaihei then
			addKeiroMondai(record, `待つ間に現在兵が {mae.genzaihei} から {kaikei.genzaihei} に増えた`)
		end
		if kaikei.yobihei > mae.yobihei then
			addKeiroMondai(record, `待つ間に予備兵が {mae.yobihei} から {kaikei.yobihei} に増えた`)
		end
	end
end

-- 決着で、終わっていない経路なしの待ちの記録を、観測が打ち切られたとして閉じる（再開の成功に数えない）
function Gundan.keiroUchikiri(state: State, now: number?)
	for _, record in state.kiroku.keiro do
		if record.owari == nil then
			closeKeiro(record, state.gundan[record.gundan], "Uchikiri", now)
		end
	end
end

-- 拠点 kyotenId を軍 gun が制圧した（呼ぶ側が陥落の知らせで渡す。プレイヤーやほかの部隊が取っても同じ）。その拠点を最後に
-- 再接続の拠点に選んでいた、軍 gun の終わっていない経路なしの待ちの記録に、取り返した回数と最初の時刻、そのとき部隊が
-- 再接続で範囲の中にいたか（前の観測）を残す。取り返した後に再編先を選ぶ前に記録が閉じても数え漏らさないよう、観測を待たずに数える。
-- 数えた記録の軍団 ID の一覧を返す
function Gundan.keiroTorikaeshi(state: State, kyotenId: string, gun: Gun.Gun, now: number?): { string }
	local result: { string } = {}
	for _, record in state.kiroku.keiro do
		local kiroku = record.saisetsuzoku
		local gundan = state.gundan[record.gundan]
		if record.owari == nil and kiroku and kiroku.saki == kyotenId and gundan and gundan.gun == gun then
			kiroku.torikaeshiKaisu += 1
			if kiroku.torikaeshiAt == nil then
				kiroku.torikaeshiAt = now
				kiroku.torikaeshiNaka = kiroku.riyu == "Saisetsuzoku" and kiroku.naka
			end
			table.insert(result, record.gundan)
		end
	end
	return result
end

-- 経路なしの待ちのうち、相手の制圧で待つ間の再接続（比べる設定）を使った記録を数える（SaisetsuzokuKazu）
function Gundan.saisetsuzokuMatome(state: State): SaisetsuzokuKazu
	local kazu: SaisetsuzokuKazu = {
		kiroku = 0,
		saisetsuzoku = 0,
		taikyaku = 0,
		torikaeshi = 0,
		naka = 0,
		saikai = 0,
		ofuku = 0,
		erabinaoshi = 0,
		saisetsudan = 0,
		mondai = 0,
	}
	for _, record in state.kiroku.keiro do
		local kiroku = record.saisetsuzoku
		if not kiroku then
			continue
		end
		kazu.kiroku += 1
		kazu.saisetsuzoku += kiroku.kaisu
		kazu.taikyaku += kiroku.taikyakuKaisu
		if kiroku.torikaeshiKaisu > 0 then
			kazu.torikaeshi += 1
			if kiroku.torikaeshiNaka then
				kazu.naka += 1
			end
			if record.owari == "Saikai" then
				kazu.saikai += 1
			end
		end
		kazu.ofuku += kiroku.ofuku
		kazu.erabinaoshi += kiroku.erabinaoshi
		kazu.saisetsudan += record.saisetsudan
		if #record.mondai > 0 then
			kazu.mondai += 1
		end
	end
	return kazu
end

-- 経路なしの待ちの記録の、区切りの間の秒数（KeiroJikan）
function Gundan.keiroJikanOf(record: KeiroKiroku): KeiroJikan
	local function between(from: number?, to: number?): number?
		if from == nil or to == nil then
			return nil
		end
		return math.max(to - from, 0)
	end
	return {
		machi = between(record.kiretaAt, record.fukkyuAt),
		handan = between(record.fukkyuAt, record.handanAt),
		ido = between(record.handanAt, record.idoAt),
		tochaku = between(record.handanAt, record.tochakuAt),
		saihen = between(record.tochakuAt, record.saihenAt),
		zentai = between(record.kiretaAt, record.owariAt),
	}
end

-- 経路なしの待ちを、最初に見た場面（KEIRO_BAMEN_ORDER の順。分からなければ Fumei）と、残った部隊ありか上忍だけかで数える
-- （KeiroKazu の一覧。場面の順に、同じ場面では残った部隊ありを先に、数えた行だけ）
function Gundan.keiroMatome(state: State): { KeiroKazu }
	local rows: { [string]: KeiroKazu } = {}
	for _, record in state.kiroku.keiro do
		local bamen = record.bamen or "Fumei"
		local key = `{bamen}/{if record.butai then "Butai" else "Jonin"}`
		local row = rows[key]
		if not row then
			row = {
				bamen = bamen,
				butai = record.butai,
				kaisu = 0,
				saikai = 0,
				kenzai = 0,
				totsugeki = 0,
				gekiha = 0,
				uchikiri = 0,
				keizoku = 0,
			}
			rows[key] = row
		end
		local kazu = row :: KeiroKazu
		kazu.kaisu += 1
		local owari = record.owari
		if owari == "Saikai" then
			kazu.saikai += 1
		elseif owari == "Kenzai" then
			kazu.kenzai += 1
		elseif owari == "Totsugeki" then
			kazu.totsugeki += 1
		elseif owari == "Gekiha" then
			kazu.gekiha += 1
		elseif owari == "Uchikiri" then
			kazu.uchikiri += 1
		else
			kazu.keizoku += 1
		end
	end
	local result: { KeiroKazu } = {}
	for _, bamen in Gundan.KEIRO_BAMEN_ORDER do
		for _, kind in { "Butai", "Jonin" } do
			local row = rows[`{bamen}/{kind}`]
			if row then
				table.insert(result, row)
			end
		end
	end
	return result
end

-- 再起先。軍 gun の拠点のうち、兵站線につながり安全な通常拠点で本陣に一番近いもの、無ければ安全な本陣。
-- どちらも無ければ nil と理由（軍の拠点が無ければ NoCandidate、あってもどれも使えなければ Kiken）。
-- saki（軍団の再起先の候補の並び。Haichi.luau の部隊の saikiSaki。#366）を渡すと、並びの先頭から、軍 gun のもので安全な
-- 最初の拠点を先に選ぶ（兵站線につながっているかと本陣からの距離は見ない。本陣も選べる）。並びのどれも使えなければ、
-- 上の今までどおりの選び方に落ちる
function Gundan.saikisakiOf(kouho: { Kouho }, gun: Gun.Gun, saki: { string }?): (string?, Reason?)
	for _, id in saki or {} do
		for _, kyoten in kouho do
			if kyoten.id == id and kyoten.gun == gun and kyoten.anzen then
				return id, nil
			end
		end
	end
	local best: Kouho? = nil
	local honjin: Kouho? = nil
	local owned = false
	for _, kyoten in kouho do
		if kyoten.gun ~= gun then
			continue
		end
		owned = true
		if not kyoten.anzen then
			continue
		end
		if kyoten.honjin then
			honjin = honjin or kyoten
		elseif kyoten.renketsu then
			local current = best
			if
				not current
				or kyoten.kyori < current.kyori
				or (kyoten.kyori == current.kyori and kyoten.id < current.id)
			then
				best = kyoten
			end
		end
	end
	local chosen = best or honjin
	if chosen then
		return chosen.id, nil
	end
	return nil, if owned then "Kiken" else "NoCandidate"
end

-- 帳簿の検査。数が 0 以上の整数か、どの部隊も1つの軍団にだけ属するか、残兵力が開始時の残兵力から損耗の合計を
-- 引いた数か、退場した軍団に兵が残っていないか、種類に合った状態か、率いる部隊が軍団の部隊にあるか、状態と率いる部隊が
-- 合うか（健在の上忍の軍団は部隊を率い、増援・帰還・帰還不能・突撃・再起待ち・退場の軍団は率いない。クライアントは複製した率いる部隊
-- GundanButai と状態をこの決まりで照らす）、予備兵と増援・突撃が合うか（突撃は予備兵も合流中の増援も無く、増援は予備兵か合流中の
-- 増援がある。帰還・帰還不能は予備兵がある）、合流する前の増援の部隊が軍団の部隊にあり、率いる部隊でなく、健在か増援の軍団に
-- だけあるかを確かめる。
-- actual（戦場の部隊 ID から引く兵数）を渡すと、帳簿の部隊と戦場の部隊の食い違いも確かめる。問題の文の一覧を返す（並べ替え済み）
function Gundan.kensa(state: State, actual: { [string]: number }?): { string }
	local problems: { string } = {}
	local function isCount(value: number): boolean
		return value >= 0 and value == math.floor(value)
	end
	local seen: { [string]: boolean } = {}
	for _, id in state.order do
		local gundan = state.gundan[id]
		if not gundan then
			table.insert(problems, `軍団 {id} が足した順の一覧にあるのに帳簿に無い`)
			continue
		end
		if seen[id] then
			table.insert(problems, `軍団 {id} が足した順の一覧に2回ある`)
		end
		seen[id] = true
		if not isCount(gundan.yobihei) then
			table.insert(problems, `軍団 {id} の予備兵 {gundan.yobihei} が 0 以上の整数でない`)
		end
		for butaiId, value in gundan.heisu do
			if not isCount(value) then
				table.insert(
					problems,
					`軍団 {id} の部隊 {butaiId} の兵数 {value} が 0 以上の整数でない`
				)
			end
			if state.butaiOf[butaiId] ~= id then
				table.insert(problems, `軍団 {id} の部隊 {butaiId} が、部隊から引く軍団と合わない`)
			end
		end
		local zanheiryoku = Gundan.zanheiryokuOf(gundan)
		local sonmo = Gundan.sonmoOf(gundan)
		if zanheiryoku ~= gundan.shoki + gundan.musho - sonmo then
			table.insert(
				problems,
				`軍団 {id} の残兵力 {zanheiryoku} が、開始時の {gundan.shoki} に拠点の無償の兵 {gundan.musho} を足して損耗の合計 {sonmo} を引いた数と合わない`
			)
		end
		if gundan.jotai == "Taijo" and zanheiryoku > 0 then
			table.insert(problems, `退場した軍団 {id} に兵が {zanheiryoku} 残っている`)
		end
		if gundan.kind == "Shuryo" and gundan.jotai ~= "Kenzai" then
			table.insert(problems, `首領の軍団 {id} の状態が {gundan.jotai}（健在だけのはず）`)
		elseif gundan.kind == "Shubi" and gundan.jotai ~= "Kenzai" and gundan.jotai ~= "Taijo" then
			table.insert(
				problems,
				`守備の軍団 {id} の状態が {gundan.jotai}（健在か退場だけのはず）`
			)
		end
		local led = gundan.butai
		if led and gundan.heisu[led] == nil then
			table.insert(problems, `軍団 {id} の率いる部隊 {led} が軍団の部隊に無い`)
		end
		if led and (gundan.jotai == "Kikan" or gundan.jotai == "KikanFuno") then
			table.insert(
				problems,
				`軍団 {id} は {gundan.jotai} なのに部隊 {led} を率いている（率いる部隊のある再編先の見直しは再編中断）`
			)
		elseif led and (gundan.jotai == "Saikimachi" or gundan.jotai == "Taijo") then
			table.insert(
				problems,
				`軍団 {id} は {gundan.jotai} なのに部隊 {led} を率いている（上忍の撃破で率いる部隊を外す）`
			)
		elseif led and gundan.jotai == "Totsugeki" then
			table.insert(
				problems,
				`軍団 {id} は突撃なのに部隊 {led} を率いている（突撃は率いる兵が尽きた上忍だけ）`
			)
		elseif led and gundan.jotai == "Zoen" then
			table.insert(
				problems,
				`軍団 {id} は増援なのに部隊 {led} を率いている（増援は率いる部隊を失った上忍だけ）`
			)
		elseif not led and gundan.kind == "Jonin" and gundan.jotai == "Kenzai" then
			table.insert(
				problems,
				`上忍の軍団 {id} は健在なのに部隊を率いていない（率いる部隊を失ったら増援か突撃）`
			)
		end
		local zoenHeisu = zoenHeisuOf(gundan)
		for butaiId in gundan.zoen do
			if gundan.heisu[butaiId] == nil then
				table.insert(problems, `軍団 {id} の増援の部隊 {butaiId} が軍団の部隊に無い`)
			end
			if butaiId == led then
				table.insert(problems, `軍団 {id} の率いる部隊 {butaiId} に増援の印がある`)
			end
		end
		local jotai = gundan.jotai
		if zoenHeisu > 0 and jotai ~= "Kenzai" and jotai ~= "Zoen" and jotai ~= "Totsugeki" then
			table.insert(
				problems,
				`軍団 {id} は {jotai} なのに合流する前の増援がある（増援は健在か増援の上忍の軍団だけ）`
			)
		end
		if gundan.jotai == "Totsugeki" and (gundan.yobihei > 0 or zoenHeisu > 0) then
			table.insert(
				problems,
				`軍団 {id} は突撃なのに予備兵が {gundan.yobihei}・合流中の増援が {zoenHeisu} ある（どちらかがあれば増援）`
			)
		elseif gundan.jotai == "Zoen" and gundan.yobihei <= 0 and zoenHeisu <= 0 then
			table.insert(
				problems,
				`軍団 {id} は増援なのに予備兵も合流中の増援も無い（どちらも無ければ突撃）`
			)
		elseif
			not led
			and gundan.yobihei <= 0
			and (gundan.jotai == "Kikan" or gundan.jotai == "KikanFuno" or gundan.jotai == "SaihenChudan")
		then
			table.insert(
				problems,
				`軍団 {id} は {gundan.jotai} なのに予備兵が無い（率いる兵も予備兵も無ければ突撃）`
			)
		end
		if (gundan.jotai == "SaihenChudan") ~= (gundan.chudan ~= nil) then
			table.insert(
				problems,
				`軍団 {id} の状態 {gundan.jotai} と再編中断の理由 {tostring(gundan.chudan)} が合わない`
			)
		end
	end
	for butaiId, id in state.butaiOf do
		local gundan = state.gundan[id]
		if not gundan or gundan.heisu[butaiId] == nil then
			table.insert(problems, `部隊 {butaiId} から引く軍団 {id} に、その部隊が無い`)
		end
	end
	if actual then
		for butaiId, id in state.butaiOf do
			local gundan = state.gundan[id]
			local value = actual[butaiId]
			if value == nil then
				table.insert(problems, `帳簿の部隊 {butaiId}（軍団 {id}）が戦場に無い`)
			elseif gundan and gundan.heisu[butaiId] ~= nil and count(value) ~= gundan.heisu[butaiId] then
				table.insert(
					problems,
					`部隊 {butaiId} の戦場の兵数 {value} が帳簿の {gundan.heisu[butaiId]} と違う`
				)
			end
		end
		for butaiId in actual do
			if not state.butaiOf[butaiId] then
				table.insert(problems, `戦場の部隊 {butaiId} が帳簿に無い`)
			end
		end
	end
	table.sort(problems)
	return problems
end

-- 窓口や画面に出す、軍団の様子（表は新しく作る）
function Gundan.describe(gundan: Gundan): { [string]: any }
	return {
		id = gundan.id,
		gun = gundan.gun,
		kind = gundan.kind,
		jonin = gundan.jonin,
		kyoten = gundan.kyoten,
		jotai = gundan.jotai,
		genzaihei = Gundan.genzaiheiOf(gundan),
		yobihei = gundan.yobihei,
		zanheiryoku = Gundan.zanheiryokuOf(gundan),
		-- 上忍が撃破されたら再起させない軍団か（Haichi.luau の saikiNashi。印が無ければ nil）
		saikiNashi = gundan.saikiNashi,
		-- 再起してよい回数の上限（#366。上限なしなら nil、再起させない印の軍団は 0。使った数は下の saikiCount）と、あと何回
		-- 再起してよいか（上限なしなら nil）・再起先の候補の並び（無ければ nil）・上忍が実際に撃破された回数
		saikiJogen = Gundan.saikiJogenOf(gundan),
		saikiNokori = Gundan.saikiNokoriOf(gundan),
		saikiSaki = if gundan.saikiSaki then table.clone(gundan.saikiSaki) else nil,
		gekihaKaisu = gundan.gekihaKaisu,
		-- 上忍が撃破されたら残った兵が敗走する軍団か（#212。印が無ければ nil）と、退場の後に出し直した回数（無ければ nil）
		gekihaHaiso = gundan.gekihaHaiso,
		dashinaoshi = gundan.dashinaoshi,
		-- 開始時の残兵力と、定員（saihenMax。増援が目指す率いる兵の数。#134 の PM判断 2026-10-24 の倍率の確かめ用）
		shoki = gundan.shoki,
		-- 拠点が無償で出した兵の累計（KyotenHojuMugen。残兵力は shoki + musho − 損耗）
		musho = gundan.musho,
		teiin = gundan.saihenMax,
		butai = table.clone(gundan.heisu),
		hikiiru = gundan.butai,
		-- 合流する前の増援の部隊（名前の順）と、その兵の合計（現在兵の内数）
		zoen = Gundan.zoenListOf(gundan),
		zoenHeisu = zoenHeisuOf(gundan),
		saihensaki = gundan.saihensaki,
		reason = gundan.reason,
		chudan = gundan.chudan,
		sonmo = table.clone(gundan.sonmo),
		saikiCount = gundan.saikiCount,
		gekihaAt = gundan.gekihaAt,
	}
end

return Gundan
