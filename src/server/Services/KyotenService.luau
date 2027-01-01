--!strict
-- 戦場の拠点の耐久と所属を持つ。出撃したステージの配置（HaichiService）から拠点を作り、
-- 範囲の中でその拠点の軍の下忍が倒れるたびに耐久を減らし、0 になったら相手の軍に制圧させる。本陣も同じ仕組みで扱う。
-- 計算は ReplicatedStorage.Shared.Kyoten、耐久の上限と制圧直後の割合は Config.luau の Kyoten 節にある。
--
-- - 出撃（StageService.started）で、配置の拠点を開始時の軍と耐久の上限で作る。配置の構成が無いステージでは作らない。
--   決着（StageService.finished）とロビーのフェーズへの戻りで片付ける
-- - 耐久の上限は、出撃したステージと拠点の今の所属の軍で決まる（Kyoten.maxTaikyu。Kyoten 節の Taikyu の今の軍の上限で、
--   全部のステージで同じ。味方軍の通常拠点だけ 60。試験のために StageTaikyu へステージと軍の上限を書いたときだけその値。
--   #134 の PM判断 2026-10-22 15:36・18:41 ごろ）。
--   初めの耐久・制圧した直後の耐久・窓口で書き換える耐久の上限・複製する耐久の上限・救援が要るかの割合は、どれも今の所属の
--   上限で数える
-- - 拠点の範囲は拠点の目印のパーツの中心・向き・大きさで、水平だけを見る
-- - 耐久を減らすのは、戦闘のフェーズの間に、範囲の中でその拠点の軍の下忍が倒れたとき。
--   部隊の兵数の減少（交戦や、実体化圏の下忍の個体の撃破など。ButaiService.heisuLost）で減らす。
--   下忍の個体が倒れて減ったときは、部隊の位置でなく個体が倒れた位置で、範囲の中の拠点を選ぶ（#134）。
--   個体の出ていない兵数の減少（出撃メンバーから遠い交戦・秘計で減らした個体の出ていない分）は、部隊の位置で選ぶ。
--   Config.luau の Kyoten 節の ShiboIchi（窓口の SetShiboIchi）が false なら、個体の撃破も部隊の位置で選ぶ（#134 の前と同じ）
-- - 出撃ごとに、拠点の耐久が減った理由（個体の撃破・部隊の位置の兵数の減少・窓口で出した下忍・守備のいない拠点）ごとの合計と、
--   倒れた位置と部隊の位置で選ぶ拠点が違った撃破の兵数と、制圧された時刻を記録する（#134 の比べる記録）。
--   窓口の DumpGensho で読み（決着の後も次の出撃まで残す）、LogGensho で減るたびに出力に出す
-- - 個体の撃破と交戦の計算の重なり（#102 の PM判断 2026-11-15 15:45。決まりは ReplicatedStorage.Shared.KyotenJufuku、値は
--   Kyoten 節の Jufuku）。兵数の減少の出どころ（heisuLost の dedokoro。交戦の計算 Kosen・単騎の将とのデータの戦い Tanki・
--   個体戦の撃破 Kotaisen・将の型の撃破 Sho・プレイヤーの撃破 Player・そのほか Hoka）ごとの兵数を拠点ごとに記録する。
--   守備の部隊の個体が、交戦の相手の部隊の個体（Kotaisen）か、交戦の相手の部隊を率いる将（Sho）に倒された撃破を、拠点と
--   部隊ごとの帳簿に積み、同じ部隊の交戦の計算の損害（Kosen）と突き合わせて、重なりの兵数を記録する（切でも記録する）。
--   窓口の SetKyotenJufuku on の間だけ、味方軍の拠点で、重なりの分の計算の損害を耐久に数えない（個体の撃破はいつも全部数える。
--   既定は切で、切の間の耐久の減りは今までどおり）。帳簿は出撃ごとに作り直し、拠点が制圧されたら消す
-- - 実体化圏の下忍の個体は、撃破で部隊の兵数を減らす（GeninKotaiService）ので、撃破（EnemyService.gekiha）では数えない。
--   部隊に属さない窓口で出した下忍（SpawnEnemy・SpawnEnemies）の撃破だけ、gekiha で数える
-- - 守備の部隊は、拠点の軍の部隊のうち範囲の中にいるもの。配置の部隊は方針（HoshinService）に沿って拠点を出入りする。
--   守備のうち、その拠点所属の拠点兵（補充を受ける守備の部隊）と、範囲の中を通る・共闘するほかの部隊（軍団の兵）を分けて数える
--   （Kyoten.shubiFuriwake。#134 の PM判断 2026-10-24 09:52）。補充の目標と足す量は所属の拠点兵だけで、守備がいるか（守備の
--   いない減り・近方の将の攻撃・守備が 0 になった時刻）は範囲の中の合計で見る
-- - 耐久が 0 になったら相手の軍が制圧する。範囲の中にいた元の軍の部隊は敗走して消え、耐久は制圧直後の値
--   （制圧した軍の上限 × Kyoten 節の SeiatsuRate。1 で上限いっぱい。#134 の PM判断 2026-10-22 15:36）になる。
--   制圧では士気を動かさない（#550。本人 2026-12-15「拠点を落としても敵味方ともに特に士気を変えない」）
-- - 戦闘のフェーズの間、所属の拠点兵の兵数（データ）が Config.luau の Kyoten 節の ShubiMokuhyo（目標 10）を下回ったら、
--   HojuMachi 秒待って、目標までの不足分をまとめて補充する（#134 の PM判断 2026-10-24 JST「1人欠けた時点から速やかに不足分を
--   補充」。前は 2026-10-21 15:52 の「守備が 0 になってから最大 6 兵」。目標以上の間は足さない。交戦の様子・首領の有無・本陣かで
--   分けず、両軍の全部の拠点で同じ。待ちは TickInterval の細かさで数える。Kyoten.stepHoju）。補充では耐久を戻さない。
--   軍団の移動の増援（ZoenService）とは別の拠点の守備で、全体の個体の上限（GeninKotai 節）は変えない。
--   所属の拠点兵は、補充を受ける拠点の守備の部隊（配置で方針が防衛のその拠点から始まる部隊（Haichi.shozokuButaiOf。上忍が率いる
--   防衛の部隊も含む）か、補充で作った部隊）。範囲の中を通る・共闘するほかの部隊は、目標にも足す量にも数えない（#134 の PM判断
--   2026-10-24 09:52。前は範囲の中の拠点の軍の部隊の合計で比べたので、川辺で味方の将の部隊がいる間、拠点兵が 2〜4 のまま
--   補充されなかった）。所属の部隊がいなくなっていたら（防衛の部隊の無い拠点の開始時と、制圧の直後も）、範囲の中にほかの部隊が
--   いても、拠点の中心に守備の部隊（Shubi<拠点 ID>）を作る（守備の部隊がとどまる位置を
--   ButaiService.setShubiIchi で差し替えていれば、その位置に作る。#134 の比較）。
--   ただし制圧の直後でも、配置でその拠点の守備を担当する防衛の部隊が生きていて、制圧した軍の部隊で、今もその拠点の守備を担当して
--   いれば（奪回で取り返した元の防衛の部隊。ほかの部隊が取り返して範囲の外にいても。HoshinService が setTantoProvider で渡す
--   関数で見る）、その部隊を所属の拠点兵に戻し、守備の部隊を重ねて作らない（#134 の PM判断 2026-10-29 13:45。
--   Kyoten.seiatsuShozokuOf。補充はその部隊の軍団の予備兵から欠員だけ。前は制圧でいつも所属を外したので、0.5 秒後に取った軍の
--   首領の軍団から守備の部隊を作り、元の防衛の部隊はほかの部隊になった）。
--   生きていて範囲の外にいる（戻る途中など）間は、その兵数を所属の拠点兵に数えたまま、戻るまで補充しない。
--   補充したら、足した兵数（帳簿の予備兵が無ければ 0）と、守備が目標を下回ってから補充するまでの秒を hojuDone で知らせる。
--   足せなかった補充は、守備が目標を下回る間は最初の1回だけ知らせる（HojuMachi ごとに求め直すので、記録を同じ失敗で埋めない）
-- - 守備のいない拠点は、攻める軍（相手の軍の部隊と、倒れていない相手の軍の上忍・首領（率いる部隊が範囲の中にいればその部隊で
--   数える。単騎で戦う上忍も、率いる部隊から離れて入った上忍も、拠点を攻める者として数える。#134 の PM判断 2026-10-24 JST）と、
--   敵軍の拠点では出撃したプレイヤー）が範囲の中にいる間、時間に比例して耐久が減る。
--   下忍の個体と窓口で出した敵は攻める軍に数えない（部隊と上忍のデータの位置で数える）。撤退か突破で行き先へ動いている部隊と
--   上忍（#102 の攻め先の後方を失ったときの撤退。HoshinService が setTettaiProvider で渡す isTettaiIdo・isJoninTettaiIdo）も、
--   攻める軍に数えない（時間に比例した減り・攻めている拠点の補充 B・救援が要るかで同じ。撤退者だけを除き、ほかの攻め手は数える。
--   着いたら今までどおり。#134 の PM判断 2026-10-29 13:45）。伏兵の奇襲のきっかけで攻撃しない隙の
--   間の上忍・首領（JoninService.isAtozusari。#113）は、時間に比例した減りの攻める軍から除く（補充と救援の判断には数えたまま）。
--   減りは TickInterval ごとに積み、Kyoten 節の MushubiKankaku ごと・減りが止まったとき・耐久を減らしきるときにまとめて
--   耐久に書く（補充の待ちを細かく数えるために TickInterval を短くしても、耐久の書き換えと複製は細かくしない）。
--   C の加速の分（MushubiKasoku）を先に、残り（Mushubi）を後に書き、先の分で制圧したら残りは書かない（制圧で余った分は持ち越さず、
--   取った軍の拠点を減らさない）
-- - 近方の将の拠点の攻撃（#134 の PM判断 2026-10-24 朝「近方では将が実際に拠点へ攻撃し、その攻撃に対応して耐久が減る形を優先」。
--   決まりは ReplicatedStorage.Shared.KyotenKogeki、値は Config.luau の Kyoten 節の JoninKogeki）。個体として出ている、部隊を率いない
--   相手の軍の上忍（単騎を含む。首領・挑発で誘い出された上忍・ほかの拠点へ向かう上忍は除く）が、守備のいない拠点の範囲の中で
--   ほかに戦う相手がいない間、JoninKotaiService が拠点の中心へ寄らせて型で攻撃させ、判定の時刻ごとに joninKogekiAtaru で
--   耐久を JoninKogeki の Gensho 減らす（記録の理由 JoninKogeki）。構えて攻撃している将（setJoninKogeki で知らされ、間隔ごとに
--   KyotenKogeki.fukaOf と個体が出ているかで確かめ直す）は、その拠点の時間に比例した減りの攻める軍から除く（二重に数えない。
--   KyotenKogeki.jikanKogekiOf）。遠く（個体の無いデータの将）と、近くでも拠点を攻撃していない間（寄っている間・プレイヤーや
--   ほかの相手と戦う間）は今までどおり時間の減りで、部隊とプレイヤーの攻めも今までどおり。守備のいる拠点は対象の外
-- - 補充のテンポの比較（#134 の本人の補充テンポFB。判断は ReplicatedStorage.Shared.HojuTempo）。HojuTempoService が
--   setTempoProvider で渡す設定を間隔ごとに引く（渡されていなければ Config.luau の HojuTempo 節の既定。B は切、C は入）
--   - 攻めている拠点の補充（B）を使う間は、B の対象の拠点（本陣も含む全部か、本陣を除く通常拠点だけ）のうち、範囲の中に
--     攻める軍がいる拠点だけ、守備が目標以上でも B の間隔ごとに B の兵数まで（守備の上限まで）補充する（目標を下回れば A と
--     同じく HojuMachi 秒で目標までの不足分を足し、B の間隔はそこから数え直す。両軍の拠点。攻められていない拠点と対象の外の
--     拠点は A のまま。短い間隔に替わったときに前の間隔で数えた分が余っても続けて補充しない）
--   - 守備のいない拠点の制圧の加速（C。#134 の PM判断 2026-10-24 JST で既定にした。窓口の SetMushubiKasoku off で前の A と
--     比べる）を使う間は、C の対象の拠点のうち、守備のいない減りが起きていて、範囲の中に守る者（拠点の軍の倒れていない
--     上忍・首領（データの位置）と、味方軍の拠点では生きている出撃したプレイヤー。HojuTempo.mamoruOf。プレイヤーは #134 の
--     PM判断 2026-10-24 朝で足した）がいない拠点だけ、1秒あたりの減りを C の値にする。守る者がいる間は A の減りが続く
--     （存在だけで無敵にしない）。間隔ごとに今の守備と守る者で決め直すので、帰還・増援・補充で守備が戻れば次の間隔で止まる。
--     加速で減った耐久は、記録の理由を MushubiKasoku に分ける（Mushubi と合わせて守備のいない拠点の減りの全部）
--   - B と C の組合せ（窓口の SetHojuKumiawase）は、どちらも本陣を除く通常拠点だけを対象にし、両軍の本陣は A のまま
-- - 守る者も補充も無い拠点（攻める軍が範囲の中にいて、データの守備の兵数が 0 で、守る者（上忍・首領と、味方軍の拠点では
--   プレイヤー）がいなくて、予備兵切れで補充できない拠点）も、残りの耐久を一度に減らさず、守備のいない減りで減らす（#134 の PM判断 2026-10-24 JST。2026-10-21 21:17 の
--   「次の更新で制圧する」を撤回した。満耐久の拠点が将の進入だけで次の更新に反転していた）。
--   補充できない理由は窓口の DumpKyoten の hojuFuno で読む（予備兵は GundanService が setYobiheiProvider で渡す関数で引く）。
--   制圧ごとに、守備（データ）が 0 になってから制圧までの秒を記録する（守備が 0 になった時刻は、兵数の減少の知らせと
--   TickInterval ごとに見る）
-- - 孤立した拠点も、両軍とも、つながっている拠点と同じに守備を補充する（本人 2026-11-29「孤立時も敵拠点からは敵兵が通常通り
--   出る」「孤立のデメリットは弱体化のみ」「味方拠点も同じにして」）。補充に孤立の入力は無い。孤立（HeitansenService が
--   setKoritsuProvider で渡す関数で引く）は、名札の「孤立」と Attribute の Koritsu にだけ使う（弱体を掛けない軍の拠点は、
--   兵站線が切れていても孤立として扱わない。#202。HeitansenService.koritsuAtsukai）
-- - 潜んでいる伏兵部隊（Butai.fukuhei）は、守備にも攻める軍にも数えず、制圧のときも敗走させない
-- - 拠点を作り終えたら loaded で知らせる（HeitansenService が兵站線を求め始める）
-- - 拠点ごとに ReplicatedStorage.Kyoten の下へ拠点 ID の名前で Configuration を置き、Attribute で
--   軍（Gun）・耐久（Taikyu）・今の所属の耐久の上限（MaxTaikyu）・本陣か（Honjin）・
--   中心（Position。Vector2 の X と Y にワールドの X と Z）・範囲の大きさ（Size。Vector2 の X と Y に大きさの X と Z）・
--   範囲の向き（Yaw。北から時計回りの度）・目印の下の面の高さ（Bottom）・名札に出す名前（DisplayName。Haichi.luau の name、
--   無ければ拠点 ID）・孤立しているか（Koritsu）・孤立しない拠点か（NeverIsolated）をクライアントへ複製する
-- - 味方軍が制圧したら、範囲の中にいた倒れていない出撃メンバーの制圧数を足す（PlayerService.addSeiatsusu）
-- - 救援が要る味方軍の拠点（耐久が減り、攻める軍が範囲の中にいる拠点。Hoshin.needsKyuen）の範囲の中で、
--   プレイヤーが敵軍の下忍（下忍の個体と窓口で出した敵。EnemyService.gekiha）・上忍・首領（JoninService.defeated）を倒したら、
--   倒したプレイヤーの救援数を足す（PlayerService.addKyuensu）。救援が要るかは倒す前の攻める軍で見る（倒れた上忍・首領も
--   攻める軍に入れるので、ただ1人の攻め手だった将を倒した撃破も数える。下忍の個体は撃破を知らせた後に部隊の兵数を減らす）。
--   秘計の爆破罠と大火計がデータの兵数を減らした撃破も、同じ条件の分を数える（兵数を減らす前に kyuenGekihaKa で引き、
--   足すのは各サービス。#151 の PM判断 2026-10-29 11:45）
-- - 耐久が変わると taikyuChanged、制圧すると seiatsu で知らせる
-- - 耐久を書き換える前（制圧の前）に、addTaikyuListener で登録した関数を呼ぶ（秘計の爆破罠）
-- - 窓口の ShowKyoten で、拠点の範囲に軍の色の板を出す（確認用）。
--   建物の無い区画のステージ（Stages.luau の kyotenBan）では、出撃したときから出す（拠点を見て分かるように。#117）。
--   板を出している間は ReplicatedStorage.Kyoten のフォルダの Attribute の Ban を true にし、
--   クライアント（LabelSentakuController）が拠点の名前と耐久の名札を、近くのものと注目しているものだけ選んで出す（#180）
-- - 窓口の ShowLabelId で、名札に拠点 ID と秘計の地点 ID を添えるかを Player の Attribute（LabelSentaku.ID_ATTRIBUTE）に書く（確認用）
-- - 窓口の SetKoteiFuda で、中にいる拠点を固定札（画面の決まった位置の札）にも出すかを Player の Attribute
--   （LabelSentaku.KOTEI_ATTRIBUTE）に書く。書かなければ Config.luau の LabelSentaku 節の KoteiFuda で決まる（確認用）。
--   compact なら固定札を出し、どの画面でも省スペース版の形にする（#180 の PM判断 10/20 の形を PC の窓で見る用）
-- - 出撃している間、区画の装飾のうちタグ KyotenIro の部品（旗など。Attribute の Kyoten が拠点 ID）を、
--   その拠点の今の所属の軍の色で塗る。制圧したら塗り直す（#179）。その部品が紋の面（子の Decal のうち名前が Kamon.MEN の
--   もの）を持てば、同じ見回りで、今の所属の軍の紋（ステージの定義の軍 → クランから、Kamon.luau の表で引く）に張り替える。
--   画像の無いクランは紋なし。紋の面を持たない布は色だけ（#351）
-- - 窓口の WarpToKyoten で、プレイヤーを拠点の中心へ移す（秘計の確認用）
-- - 窓口の DumpKyoten は、拠点ごとに守備の帳簿（データの兵数・目標・補充元の軍団と予備兵）と、守備の部隊ごとの実体（出ている
--   個体の数・最後の出し入れの判断の目標・足りない理由・出した位置の種類。GeninKotaiService が setJittaiProvider で渡す関数で
--   引く）を分けて返す（#134 の PM判断 2026-10-24 JST）。近方で構えて攻撃している将と、この出撃で拠点を攻撃した将ごとの当たりの数と
--   当たりで減った耐久も返す（#134 の PM判断 2026-10-24 朝）
-- - 軍団の帳簿を使うステージ（#181。今は全ステージ）の間だけ、GundanService が setHojuProvider で補充と守備の部隊を作る量を
--   帳簿で決め（予備兵 0 なら補充しない。陥落の後に取った拠点に作る守備は、取った軍の首領の軍団の予備兵から出す。#134 の PM判断
--   2026-10-24 JST。所属へ戻した元の防衛の部隊は、その部隊の軍団の予備兵から補充する）、setKanrakuHook で陥落の後片付けの前に
--   範囲の中の部隊を受け取る。どちらも登録していなければ帳簿の外のまま（無償の補充）

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Butai = require(ReplicatedStorage.Shared.Butai)
local Colors = require(ReplicatedStorage.Shared.Colors)
local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local HojuTempo = require(ReplicatedStorage.Shared.HojuTempo)
local Hoshin = require(ReplicatedStorage.Shared.Hoshin)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local Kamon = require(ReplicatedStorage.Shared.Kamon)
local Kyoten = require(ReplicatedStorage.Shared.Kyoten)
local KyotenJufuku = require(ReplicatedStorage.Shared.KyotenJufuku)
local KyotenKogeki = require(ReplicatedStorage.Shared.KyotenKogeki)
local LabelSentaku = require(ReplicatedStorage.Shared.LabelSentaku)
local Mejirushi = require(ReplicatedStorage.Shared.Mejirushi)
local Minimap = require(ReplicatedStorage.Shared.Minimap)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local SentoTomari = require(script.Parent.Parent.SentoTomari)
local ButaiService = require(script.Parent.ButaiService)
local EnemyService = require(script.Parent.EnemyService)
local HaichiService = require(script.Parent.HaichiService)
local JoninService = require(script.Parent.JoninService)
local KukakuService = require(script.Parent.KukakuService)
local PlayerService = require(script.Parent.PlayerService)
local StageService = require(script.Parent.StageService)

-- 補充と守備の部隊を作る量を決める関数。拠点 ID・拠点の軍・補充を受ける部隊 ID（作るときは作る部隊の ID）・
-- 欲しい兵数・作るかを受け取り、出してよい兵数（0 なら補充も作りもしない）を返す
export type HojuProvider = (kyotenId: string, gun: Gun.Gun, butaiId: string, want: number, create: boolean) -> number

-- 陥落の後片付けの前に呼ぶ関数。拠点 ID・拠点を失った軍・範囲の中にいて敗走させる部隊 ID を受け取る
export type KanrakuHook = (kyotenId: string, previous: Gun.Gun, haisoButai: { string }) -> ()

-- 拠点の補充に使う軍団の予備兵を返す関数。拠点 ID・拠点の軍・補充を受ける部隊 ID（いなければ nil）を受け取り、
-- 予備兵（帳簿を使わなければ nil）と、補充元の軍団 ID（無ければ nil）を返す（GundanService.hojuYobiheiOf）
export type YobiheiProvider = (kyotenId: string, gun: Gun.Gun, butaiId: string?) -> (number?, string?)

-- 部隊の下忍の個体の様子（#134 の窓口 DumpKyoten の守備の実体。GeninKotaiService.jittaiOf が返す）。kotai は出ている個体の数、
-- target は最後の出し入れの判断の目標、riyu は目標より少ないときの手がかり（GeninKotai.akiRiyuOf。Taru 足りている・Mokuhyo0
-- 目標 0・Zentai 全体の上限・Matomari まとまりの枠・Mikata 味方軍の枠・Dasenai 枠は空いているのに出ていない）、kyori は一番近い
-- 出撃メンバーまでの距離、dashikata はこの戦闘で出した個体の数の、出した位置の種類（Near・Wide・Karamachi・Zoen）ごとの内訳
export type JittaiYosu = {
	kotai: number,
	target: number,
	riyu: string,
	kyori: number?,
	dashikata: { [string]: number },
}

-- 部隊 ID から、その部隊の下忍の個体の様子を返す関数（GeninKotaiService が渡す。部隊がいなければ nil）
export type JittaiProvider = (butaiId: string) -> JittaiYosu?

-- 部隊と上忍が撤退か突破で行き先へ動いている間かを返す関数（HoshinService が渡す。#134 の PM判断 2026-10-29 13:45）。
-- butai は部隊 ID（HoshinService.isTettaiIdo）、jonin はキャラクター ID（率いる部隊か単騎の上忍。HoshinService.isJoninTettaiIdo）を
-- 受ける。jonin の taoreta は、倒れたばかりの上忍を倒れる前のように見るか（救援数の判断）
export type TettaiProvider = {
	butai: (butaiId: string) -> boolean,
	jonin: (joninId: string, taoreta: boolean?) -> boolean,
}

-- 戦場の拠点。計算の状態に、範囲（拠点の目印のパーツの中心・向き・大きさ）と、名札に出す名前を添える
type Entry = {
	state: Kyoten.Kyoten,
	cframe: CFrame,
	size: Vector3,
	-- 配置の構成の拠点の名前（Haichi.luau の name）。無ければ拠点 ID を出す
	name: string?,
	-- 同じ名前の符号（Haichi.kyotenFugoOf。#392）。Attribute の DisplayName に書き、読む画面が今の言語の名前にする
	fugo: string?,
	-- 閉じている間の、開く拠点の並び（配置の tojiru。本人 2026-12-16）。開いたら nil
	tojiru: { string }?,
	-- 耐久を減らさない間か（setMamori。#654）
	mamori: boolean?,
}

local KyotenService = {}

-- 拠点の Attribute を置くフォルダ（ReplicatedStorage の下）の名前
KyotenService.FOLDER = "Kyoten"
-- 拠点の板を出しているかを書く、フォルダの Attribute（クライアントは板を出している間だけ拠点の名札を出す）
KyotenService.BAN_ATTRIBUTE = "Ban"

-- 拠点の範囲の軍の色の板の厚み・目印の下の面から浮かせる高さ（スタッド）。透明度は Config の Kyoten 節の BanToumei（#389 で
-- ここの定数から移した。Kyoten.banToumeiOf）。足元・接地・攻撃の予兆を隠さず、所属の色が
-- やんわり分かる薄さにする（#86 の PM判断 2026-10-30 23:29。2026-10-31 の Studio の通常のカメラで、前の厚み 1・透明度 0.6 は
-- 足が光る層に沈んで見え、厚み 0.1・浮かせ 0.05・透明度 0.85 で足が見えて赤と青も分かった。表示だけの値で、範囲の判定は目印で決める）。
-- 2026-11-01 に、地面の一番高い面から浮かせる形にして（下の MARKER_SAGASU_*）、厚み 0.05・浮かせ 0.02 にした。伊賀1の広場の板
-- （上面 0.15）の上に厚み 0.1・浮かせ 0.05 で敷くと、体は当たり判定のある床（0）に立つので、靴が 0.2〜0.3 の板の中で青く見えた
-- 2026-11-02 に、敵の本陣で足が赤い面に埋まって見える本人の報告（#86）から、厚み 0.01 にして、飾りの床も下げた（yukaSageru）
local MARKER_THICKNESS = 0.01
local MARKER_UKI = 0.02
-- 板の四辺の線の部品の名前（#637）
local MARKER_FUCHI = "Fuchi"
-- 板を敷く高さを決めるために地面の面を探す、範囲の中の間隔と、目印の下の面からの上下の幅（スタッド）。この幅の中の一番高い面
-- から MARKER_UKI だけ浮かせる（#86 の PM判断 2026-11-01 08:46。伊賀1の8拠点は広場の板の上面が 0.15 で、目印の下の面 0 から
-- 敷いた板の上面 0.15 と重なり、縞とまだらに見えた。幅より高い柵・箱・建物は数えず、板はその中を通す）
local MARKER_SAGASU_KANKAKU = 4
local MARKER_SAGASU_HABA = 0.5
-- 区画の飾りのフォルダの名前（tools/place/iga1_kari.luau の KAZARI）と、下げた板に下げた量を書く Attribute の名前（同じ道具が読む）
local KAZARI_FOLDER = "KariSenjo"
local YUKA_SAGETA = "YukaSageta"

-- 出撃したプレイヤーの軍
local PLAYER_GUN: Gun.Gun = "Mikatagun"

-- 配置の順の拠点
local entries: { Entry } = {}
-- 出撃したステージの配置。配置の構成が無いステージとロビーでは nil
local haichi: HaichiService.Loaded? = nil
-- 拠点が孤立しているかと、孤立しない拠点かを返す関数（HeitansenService が渡す）
local koritsuProvider: ((id: string) -> (boolean, boolean))? = nil
-- 補充と守備の部隊を作る量を決める関数と、陥落の後片付けの前に呼ぶ関数（軍団の帳簿を使う間だけ GundanService が渡す）
local hojuProvider: HojuProvider? = nil
local kanrakuHook: KanrakuHook? = nil
-- 補充のテンポの比較の今の設定を返す関数（HojuTempoService が渡す。#134）
local tempoProvider: (() -> HojuTempo.Settei)? = nil
-- 拠点の補充に使う軍団の予備兵を返す関数（軍団の帳簿を使う間だけ GundanService が渡す。窓口の補充できない理由と補充元。#134）
local yobiheiProvider: YobiheiProvider? = nil
-- 守備の部隊の下忍の個体の様子を返す関数（GeninKotaiService が渡す。窓口の DumpKyoten の守備の実体。#134）
local jittaiProvider: JittaiProvider? = nil
-- 部隊が属する軍団の ID を返す関数（軍団の帳簿を使う間だけ GundanService が渡す。窓口の DumpKyoten の守備の帳簿。#134）
local gundanOfProvider: ((butaiId: string) -> string?)? = nil
-- 部隊と上忍が撤退か突破で行き先へ動いている間かを返す関数（HoshinService が渡す。攻める軍から除く。#134 の PM判断 2026-10-29 13:45）
local tettaiProvider: TettaiProvider? = nil
-- 部隊 ID と拠点 ID から、その部隊が今もその拠点の守備を担当しているか（方針が防衛で、担当の拠点がその拠点）を返す関数
-- （HoshinService が渡す。取り返した拠点の所属の拠点兵を決める。#134 の PM判断 2026-10-29 13:45）
local tantoProvider: ((butaiId: string, kyotenId: string) -> boolean)? = nil
-- 拠点 ID から引く、補充を受ける守備の部隊の ID
local hojuButai: { [string]: string } = {}
-- 拠点 ID から引く、配置でその拠点の守備を担当する防衛の部隊の ID（Haichi.shozokuButaiOf。開始時の所属の拠点兵。取り返したときに
-- 所属へ戻す。#134 の PM判断 2026-10-29 13:45）
local motoShubi: { [string]: string } = {}
-- 拠点 ID から引く、攻めている拠点の補充（B）で前に補充してからの秒数
local hojuElapsed: { [string]: number } = {}
-- 拠点 ID から引く、守備が目標を下回ってからの秒数（目標以上の間は 0。Kyoten.stepHoju。A も B も、目標を下回ればこの待ちで足す）
local hojuMachi: { [string]: number } = {}
-- 守備が目標を下回る間に足せなかった補充を知らせた拠点 ID（守備が目標に戻るか、足せたら外す）
local hojuFuka: { [string]: boolean } = {}
-- 拠点 ID から引く、まだ耐久に書いていない守備のいない減り（全部 amount と、そのうち C の加速の分 kasoku）と、積み始めてからの秒
-- （TickInterval ごとに積み、Kyoten 節の MushubiKankaku ごとにまとめて耐久を書き換える。書き換えと複製を細かくしない）
local mushubiTame: { [string]: { amount: number, kasoku: number, elapsed: number } } = {}
-- 拠点 ID から引く、守備（データ）の兵数が 0 になった時刻（os.clock。守備がいれば無し。制圧までの秒の起点。#134）
local shubiZeroAt: { [string]: number } = {}
-- 拠点 ID から引く、前の間隔で使った補充の種類（攻めている拠点の補充 B に替わったときに数え方を直す。#134）
local hojuKind: { [string]: HojuTempo.HojuKind } = {}
-- 上忍のキャラクター ID から引く、近方で構えて攻撃している拠点 ID（JoninKotaiService が setJoninKogeki で書く。#134 の PM判断
-- 2026-10-24 朝。数えるときは KyotenKogeki.fukaOf と個体が出ているかで確かめ直す）
local kogekiJonin: { [string]: string } = {}
local folder: Folder
local markerFolder: Folder? = nil
-- 出撃したステージの区画のフォルダ（拠点の所属の色で塗る装飾を探す）。ロビーでは nil
local stageKukaku: Instance? = nil
-- 出撃したステージが拠点の板を出すステージか（Stages.luau の kyotenBan）
local stageBan = false
local showMarkers = false

local taikyuChangedEvent = Instance.new("BindableEvent")
-- 耐久が変わったときに、拠点 ID と新しい耐久で発火する
KyotenService.taikyuChanged = taikyuChangedEvent.Event
local seiatsuEvent = Instance.new("BindableEvent")
-- 拠点が制圧されたときに、拠点 ID・制圧した軍・元の軍で発火する
KyotenService.seiatsu = seiatsuEvent.Event
local hojuDoneEvent = Instance.new("BindableEvent")
-- 補充したときに、拠点 ID・補充を受けた部隊 ID（作ったときは作った部隊）・足した兵数
-- （帳簿の予備兵が無ければ 0）・求めた兵数・補充の種類（A か B。HojuTempo.HojuKind）・守備の部隊を作ったか・
-- 補充の前の守備の兵数・補充の前のその部隊の兵数・守備が目標を下回ってから補充するまでの秒（目標を下回って足したときだけ。
-- B の間隔で足したときは nil）で発火する（HojuTempoService の補充のテンポの記録と、GeninKotaiService の空待ちが受ける）
KyotenService.hojuDone = hojuDoneEvent.Event
-- 耐久を書き換える前に呼ぶ関数（秘計の爆破罠が登録する）
local taikyuListeners: { (id: string, before: number, after: number) -> () } = {}

-- 耐久が減った理由（#134 の比べる記録）。Kotai は下忍の個体が倒れた位置で数えた撃破、Butai は部隊の位置で数えた兵数の減少
-- （個体の出ていない遠い交戦・秘計と、ShiboIchi を切ったときの個体の撃破）、Madoguchi は窓口で出した部隊に属さない下忍の撃破、
-- Mushubi は守備のいない拠点の減少、MushubiKasoku は守備のいない拠点の制圧の加速（C）の間の減少（前の、守る者のいない拠点で
-- 一度に減らした残りの耐久 Mujin は、#134 の PM判断 2026-10-24 JST で無くした）、JoninKogeki は近方の将の型の当たり
-- （#134 の PM判断 2026-10-24 朝）
export type GenshoRiyu = "Kotai" | "Butai" | "Madoguchi" | "Mushubi" | "MushubiKasoku" | "JoninKogeki"

-- 出撃ごとの、拠点1つの耐久の減りの記録
type Kiroku = {
	-- 理由ごとの、減った耐久の合計（制圧で余った分は数えない）
	gensho: { [GenshoRiyu]: number },
	-- 倒れた位置ならこの拠点の耐久に数え、部隊の位置なら数えない撃破の兵数（ShiboIchi によらず数える）
	kotaiNomi: number,
	-- 部隊の位置ならこの拠点の耐久に数え、倒れた位置なら数えない撃破の兵数（ShiboIchi によらず数える）
	butaiNomi: number,
	-- 制圧された時刻（出撃からの秒）と制圧した軍、守備（データ）が 0 になってから制圧までの秒（守備が残るうちに制圧したら無し）、
	-- 制圧した減りの理由（窓口で制圧させたら無し）
	seiatsu: { { at: number, gun: Gun.Gun, machi: number?, riyu: GenshoRiyu? } },
	-- 上忍のキャラクター ID から引く、近方でこの拠点を攻撃した当たりの数と、当たりで減った耐久（制圧で余った分は数えない。#134）
	joninKogeki: { [string]: { ataru: number, gensho: number } },
	-- 出どころごとの、この拠点の耐久に数える位置で減った兵数（#102。重なりで数えなかった分も含む。制圧で余った分も含む）
	dedokoro: { [KyotenJufuku.Shurui]: number },
	-- 個体の撃破と交戦の計算の重なり（#102。兵数）。tsumi は同じ攻防の個体の側として帳簿に積んだ撃破、kasanari はそれと
	-- 重なった交戦の計算の損害（切でも数える）、kazoenai は実際に耐久に数えなかった分（入の間の味方軍の拠点だけ）
	jufuku: { tsumi: number, kasanari: number, kazoenai: number },
}

-- 下忍の個体の撃破を、個体が倒れた位置で拠点の耐久に数えるか（#134）。窓口の SetShiboIchi で切り替える（次の出撃も続く）
local shiboIchi = Config.Kyoten.ShiboIchi
-- 個体の撃破と交戦の計算の重なりを、個体側へ寄せるか（#102）。窓口の SetKyotenJufuku で切り替える（次の出撃も続く）
local jufukuEnabled = Config.Kyoten.Jufuku.Enabled
-- 拠点 ID から引く、重なりの帳簿（守備の部隊ごとの、個体の側で数えた兵数。出撃ごとに作り直し、制圧されたら消す）
local jufukuChobo: { [string]: KyotenJufuku.Chobo } = {}
-- 拠点 ID から引く、この出撃の耐久の減りの記録（次の出撃まで残す）
local kiroku: { [string]: Kiroku } = {}
-- この出撃を始めた時刻（os.clock）。記録の時刻の起点
local startedAt = os.clock()
-- 耐久が減るたびに出力に出すか（窓口の LogGensho）
local genshoLog = false

-- 拠点の記録。無ければ空の記録を作る
local function kirokuOf(id: string): Kiroku
	local found = kiroku[id]
	if found then
		return found
	end
	local created: Kiroku = {
		gensho = { Kotai = 0, Butai = 0, Madoguchi = 0, Mushubi = 0, MushubiKasoku = 0, JoninKogeki = 0 },
		kotaiNomi = 0,
		butaiNomi = 0,
		seiatsu = {},
		joninKogeki = {},
		dedokoro = { Kosen = 0, Tanki = 0, Kotaisen = 0, Sho = 0, Player = 0, Hoka = 0 },
		jufuku = { tsumi = 0, kasanari = 0, kazoenai = 0 },
	}
	kiroku[id] = created
	return created
end

local loadedEvent = Instance.new("BindableEvent")
-- 出撃したステージの拠点を作り終えたときに、ステージ ID で発火する
KyotenService.loaded = loadedEvent.Event

-- 拠点が孤立しているかと、孤立しない拠点か。関数が無ければどちらも false
local function koritsuOf(id: string): (boolean, boolean)
	local provider = koritsuProvider
	if provider then
		return provider(id)
	end
	return false, false
end

local function find(id: string): Entry?
	for _, entry in entries do
		if entry.state.id == id then
			return entry
		end
	end
	return nil
end

-- 拠点の範囲の中か（水平だけを見る）
local function contains(entry: Entry, x: number, z: number): boolean
	local offset = entry.cframe:PointToObjectSpace(Vector3.new(x, entry.cframe.Position.Y, z))
	return Mejirushi.insideBounds(offset.X, offset.Z, entry.size.X, entry.size.Z)
end

local function round(value: number): number
	return math.round(value * 10) / 10
end

local function labelOf(entry: Entry): string
	local state = entry.state
	local koritsu = koritsuOf(state.id)
	local suffix = if koritsu then " 孤立" else ""
	return `{entry.name or state.id} {Kyoten.displayTaikyu(state.taikyu)}/{Kyoten.maxTaikyu(state)}{suffix}`
end

-- 拠点の範囲の中を MARKER_SAGASU_KANKAKU ごとに真上から探した、目印の下の面 soko から上下 MARKER_SAGASU_HABA の間の
-- 地面の面の高さ（目印・キャラクターは数えない。Ground.raycast）と、範囲に重なる区画の部品の上面の高さ
local function jimenTakasaOf(entry: Entry, soko: number): { number }
	local takasa: { number } = {}
	local excluded = Ground.excludedOf(if markerFolder then { markerFolder } else nil)
	local function kizami(size: number): { number }
		local list: { number } = {}
		local count = math.max(math.ceil(size / MARKER_SAGASU_KANKAKU), 1)
		for index = 0, count do
			table.insert(list, -size / 2 + size * index / count)
		end
		return list
	end
	local down = Vector3.new(0, -2 * MARKER_SAGASU_HABA, 0)
	for _, x in kizami(entry.size.X) do
		for _, z in kizami(entry.size.Z) do
			local point = entry.cframe:PointToWorldSpace(Vector3.new(x, 0, z))
			local result = Ground.raycast(Vector3.new(point.X, soko + MARKER_SAGASU_HABA, point.Z), down, excluded)
			if result then
				table.insert(takasa, result.Position.Y)
			end
		end
	end
	-- 光線に当たらない見た目だけの床（伊賀1の広場の板は CanQuery が false）も、区画の部品の上面から数える。範囲の上に重なり、上面が
	-- 同じ幅の中にある見える部品だけ（目印のフォルダの中は数えない）
	local kukaku = stageKukaku
	local mejirushi = kukaku and kukaku:FindFirstChild(Mejirushi.FOLDER)
	if kukaku then
		local hx, hz = entry.size.X / 2, entry.size.Z / 2
		for _, part in kukaku:GetDescendants() do
			if not part:IsA("BasePart") or part.Transparency >= 1 or (mejirushi and part:IsDescendantOf(mejirushi)) then
				continue
			end
			local half = part.Size / 2
			local rel = entry.cframe:ToObjectSpace(part.CFrame)
			local ex = math.abs(rel.RightVector.X) * half.X
				+ math.abs(rel.UpVector.X) * half.Y
				+ math.abs(rel.LookVector.X) * half.Z
			local ez = math.abs(rel.RightVector.Z) * half.X
				+ math.abs(rel.UpVector.Z) * half.Y
				+ math.abs(rel.LookVector.Z) * half.Z
			if math.abs(rel.X) >= hx + ex or math.abs(rel.Z) >= hz + ez then
				continue
			end
			local frame = part.CFrame
			local top = frame.Position.Y
				+ math.abs(frame.RightVector.Y) * half.X
				+ math.abs(frame.UpVector.Y) * half.Y
				+ math.abs(frame.LookVector.Y) * half.Z
			if math.abs(top - soko) <= MARKER_SAGASU_HABA then
				table.insert(takasa, top)
			end
		end
	end
	return takasa
end

-- 区画の飾りの床（道と広場の板）を Config の高さだけ下げる。当たり判定の無い板で、体はその下の床に立つので、板の分だけ足が埋まって
-- 見える（#86）。同じサーバーで出撃し直しても下げ直さない。板の無い区画では何もしない。プレースの板は置いたまま
local function yukaSageru(kukaku: Instance)
	local kazari = kukaku:FindFirstChild(KAZARI_FOLDER)
	if not kazari then
		return
	end
	for name, sage in Config.Kyoten.YukaSage do
		local ban = kazari:FindFirstChild(name)
		for _, part in if ban then ban:GetChildren() else {} do
			if part:IsA("BasePart") and not part.CanCollide and not part:GetAttribute(YUKA_SAGETA) then
				part:SetAttribute(YUKA_SAGETA, sage)
				part.CFrame -= Vector3.new(0, sage, 0)
			end
		end
	end
end

-- 板の四辺に、軍の色の細い線を敷く（#637 の PM判断 2026-12-25）。塗りは敵と技の色を沈めるので薄くし、範囲と所属は
-- 境目で見せる。値は Config の Kyoten 節の BanFuchi
local function addFuchi(marker: BasePart)
	local params = Config.Kyoten.BanFuchi
	local haba = params.Haba
	local x, z = marker.Size.X, marker.Size.Z
	for _, def in
		{
			{ Vector3.new(x, MARKER_THICKNESS, haba), Vector3.new(0, 0, (z - haba) / 2) },
			{ Vector3.new(x, MARKER_THICKNESS, haba), Vector3.new(0, 0, (haba - z) / 2) },
			{ Vector3.new(haba, MARKER_THICKNESS, z - haba * 2), Vector3.new((x - haba) / 2, 0, 0) },
			{ Vector3.new(haba, MARKER_THICKNESS, z - haba * 2), Vector3.new((haba - x) / 2, 0, 0) },
		}
	do
		local part = Instance.new("Part")
		part.Name = MARKER_FUCHI
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Transparency = params.Toumei
		part.Size = def[1]
		part.CFrame = marker.CFrame * CFrame.new(def[2] + Vector3.new(0, MARKER_THICKNESS, 0))
		part.Parent = marker
	end
end

-- 拠点の範囲に軍の色の板を敷く。名前と耐久の名札は、クライアント（LabelSentakuController）が選んで出す
local function updateMarker(entry: Entry)
	local container = markerFolder
	if not container then
		return
	end
	local marker = container:FindFirstChild(entry.state.id) :: Part?
	if not marker then
		local created = Instance.new("Part")
		created.Name = entry.state.id
		created.Anchored = true
		created.CanCollide = false
		created.CanTouch = false
		created.CanQuery = false
		created.CastShadow = false
		created.Material = Enum.Material.SmoothPlastic
		created.Transparency = Kyoten.banToumeiOf(entry.state.stageId)
		created.Size = Vector3.new(entry.size.X, MARKER_THICKNESS, entry.size.Z)
		-- 範囲の地面の一番高い面（無ければ目印の底面）から少し浮かせて敷く（地面と同じ高さの面がちらつかないように）。
		-- 探した一番高い面を Attribute の Jimen に書く（窓口で確かめる用）
		local soko = entry.cframe.Position.Y - entry.size.Y / 2
		local takasa = jimenTakasaOf(entry, soko)
		local shita = Kyoten.banShitaOf(soko, takasa, MARKER_UKI)
		created:SetAttribute("Jimen", math.round((shita - MARKER_UKI) * 1000) / 1000)
		created.CFrame = entry.cframe * CFrame.new(0, -entry.size.Y / 2 + (shita - soko) + MARKER_THICKNESS / 2, 0)
		addFuchi(created)
		created.Parent = container
		marker = created
	end
	local part = marker :: Part
	part.Color = Colors.Gun[entry.state.gun]
	for _, child in part:GetChildren() do
		if child:IsA("BasePart") and child.Name == MARKER_FUCHI then
			child.Color = part.Color
		end
	end
end

-- 拠点の今の状態を Attribute に書いてクライアントへ複製する。確認用の板を出していれば塗り直す
local function publish(entry: Entry)
	local state = entry.state
	local instance = folder:FindFirstChild(state.id)
	if not instance then
		local created = Instance.new("Configuration")
		created.Name = state.id
		created.Parent = folder
		instance = created
	end
	local config = instance :: Instance
	local center = entry.cframe.Position
	config:SetAttribute("Gun", state.gun)
	config:SetAttribute("Taikyu", state.taikyu)
	config:SetAttribute("MaxTaikyu", Kyoten.maxTaikyu(state))
	config:SetAttribute("Honjin", state.honjin)
	config:SetAttribute("Position", Vector2.new(center.X, center.Z))
	config:SetAttribute("Size", Vector2.new(entry.size.X, entry.size.Z))
	local look = entry.cframe.LookVector
	config:SetAttribute("Yaw", Minimap.facingOf(look.X, look.Z))
	config:SetAttribute("Bottom", center.Y - entry.size.Y / 2)
	config:SetAttribute("DisplayName", entry.fugo or entry.name or state.id)
	local koritsu, neverIsolated = koritsuOf(state.id)
	config:SetAttribute("Koritsu", koritsu)
	config:SetAttribute("NeverIsolated", neverIsolated)
	config:SetAttribute("Tojita", entry.tojiru ~= nil)
	if markerFolder then
		updateMarker(entry)
	end
	-- 区画の装飾のうち、この拠点の所属の色で塗る部品（旗など）を今の軍の色にする。紋の面を持つ部品は、紋も今の軍のものに
	-- 張り替える（#351）
	local kukaku = stageKukaku
	if kukaku then
		local stage = if state.stageId then Stages.get(state.stageId) else nil
		local gazo = Kamon.gazoOf(if stage then Stages.clanOf(stage, state.gun) else nil)
		for _, part in CollectionService:GetTagged(Mejirushi.KYOTEN_IRO) do
			if
				part:IsA("BasePart")
				and part:GetAttribute(Mejirushi.KYOTEN_IRO_KYOTEN) == state.id
				and part:IsDescendantOf(kukaku)
			then
				part.Color = Colors.Gun[state.gun]
				for _, men in part:GetChildren() do
					if men:IsA("Decal") and men.Name == Kamon.MEN then
						men.Texture = gazo
					end
				end
			end
		end
	end
end

-- 補充と守備の部隊を作る量を決める関数を登録する（nil で外して、今までどおり上限まで補充する）
function KyotenService.setHojuProvider(provider: HojuProvider?)
	hojuProvider = provider
end

-- 陥落の後片付けの前に呼ぶ関数を登録する（nil で外す）
function KyotenService.setKanrakuHook(hook: KanrakuHook?)
	kanrakuHook = hook
end

-- 補充のテンポの比較（#134）の今の設定を返す関数を登録する（nil で外して、Config.luau の HojuTempo 節の既定に戻す）
function KyotenService.setTempoProvider(provider: (() -> HojuTempo.Settei)?)
	tempoProvider = provider
end

-- 拠点の補充に使う軍団の予備兵を返す関数を登録する（nil で外して、予備兵では尽きない今までどおりにする。#134）
function KyotenService.setYobiheiProvider(provider: YobiheiProvider?)
	yobiheiProvider = provider
end

-- 守備の部隊の下忍の個体の様子を返す関数を登録する（窓口の DumpKyoten で、帳簿の守備と実体の数・出現の位置・枠不足を分けて
-- 読む。#134）
function KyotenService.setJittaiProvider(provider: JittaiProvider?)
	jittaiProvider = provider
end

-- 部隊が属する軍団の ID を返す関数を登録する（窓口の DumpKyoten の守備の部隊ごとの帳簿。nil で外す。#134）
function KyotenService.setGundanOfProvider(provider: ((butaiId: string) -> string?)?)
	gundanOfProvider = provider
end

-- 部隊と上忍が撤退か突破で行き先へ動いている間かを返す関数を登録する（nil で外して、撤退中も攻める軍に数える前の決まりに戻す。
-- #134 の PM判断 2026-10-29 13:45）
function KyotenService.setTettaiProvider(provider: TettaiProvider?)
	tettaiProvider = provider
end

-- 部隊が今もその拠点の守備を担当しているかを返す関数を登録する（nil で外して、取り返した拠点にも守備の部隊を作る前の決まりに戻す。
-- #134 の PM判断 2026-10-29 13:45）
function KyotenService.setTantoProvider(provider: ((butaiId: string, kyotenId: string) -> boolean)?)
	tantoProvider = provider
end

-- 補充のテンポの比較の今の設定。関数が失敗したら既定（失敗で補充と耐久の減少を止めない）
local function tempoOf(): HojuTempo.Settei
	local provider = tempoProvider
	if provider then
		local ok, result = pcall(provider)
		if ok then
			return result
		end
		warn(`KyotenService: 補充のテンポの比較の設定を引けなかった: {result}`)
	end
	return HojuTempo.defaultSettei()
end

-- 守備の補充を求め直す一番長い間隔（秒）。守備が 0 の拠点は Kyoten 節の HojuMachi ごと、攻めている拠点の補充（B）を使う間は
-- B の間隔ごとにも求める（GundanService が、予備兵 0 で補充を待っている軍団を数えるときに使う）
function KyotenService.hojuMotomeKankaku(): number
	local settei = tempoOf()
	if settei.kogeki then
		return math.max(Config.Kyoten.HojuMachi, settei.interval)
	end
	return Config.Kyoten.HojuMachi
end

-- 拠点が孤立しているか。関数が無ければ false
function KyotenService.isKoritsu(id: string): boolean
	return (koritsuOf(id))
end

-- 拠点が孤立しているかと、孤立しない拠点かを返す関数を登録する（名札と Attribute に使う。守備の補充は孤立で変わらない）
function KyotenService.setKoritsuProvider(provider: (id: string) -> (boolean, boolean))
	koritsuProvider = provider
end

-- 全部の拠点を複製し直す。孤立が変わったときに HeitansenService が呼ぶ
function KyotenService.republish()
	for _, entry in entries do
		publish(entry)
	end
end

-- 出撃したステージの配置。配置の構成が無いステージとロビーでは nil
function KyotenService.getHaichi(): HaichiService.Loaded?
	return haichi
end

-- 拠点の今の状態（表はそのもの）。出撃したステージの拠点に無ければ nil
function KyotenService.get(id: string): Kyoten.Kyoten?
	local entry = find(id)
	return if entry then entry.state else nil
end

-- 拠点の画面に出す名前（配置の欄 name）。出撃したステージの拠点に無いか、名前が無ければ nil
function KyotenService.nameOf(id: string): string?
	local entry = find(id)
	return if entry then entry.name else nil
end

-- 拠点 id の名前の符号（Haichi.kyotenFugoOf。#392）。符号が無ければ名前。拠点が無ければ nil
function KyotenService.fugoOf(id: string): string?
	local entry = find(id)
	return if entry then entry.fugo or entry.name else nil
end

-- 配置の順の拠点の一覧（表は写し。拠点の表はそのもの）
function KyotenService.list(): { Kyoten.Kyoten }
	local result = {}
	for _, entry in entries do
		table.insert(result, entry.state)
	end
	return result
end

-- 拠点の中心。出撃したステージの拠点に無ければ nil
function KyotenService.centerOf(id: string): Butai.Point?
	local entry = find(id)
	if not entry then
		return nil
	end
	local center = entry.cframe.Position
	return { x = center.X, z = center.Z }
end

-- 拠点の目印の中心（高さも含む）。出撃したステージの拠点に無ければ nil
function KyotenService.positionOf(id: string): Vector3?
	local entry = find(id)
	return if entry then entry.cframe.Position else nil
end

-- 拠点の目印の下の面の高さ（目印は地面の高さに合わせて置く。再出撃の足場を選ぶときの目安）。無ければ nil
function KyotenService.bottomOf(id: string): number?
	local entry = find(id)
	return if entry then entry.cframe.Position.Y - entry.size.Y / 2 else nil
end

-- 拠点の範囲の水平の大きさと向き（北から時計回りの度）。出撃したステージの拠点に無ければ nil
function KyotenService.rangeOf(id: string): { sizeX: number, sizeZ: number, yaw: number }?
	local entry = find(id)
	if not entry then
		return nil
	end
	local look = entry.cframe.LookVector
	return { sizeX = entry.size.X, sizeZ = entry.size.Z, yaw = Minimap.facingOf(look.X, look.Z) }
end

-- 位置が範囲の中にある拠点の ID。どの拠点の範囲にも無ければ nil
function KyotenService.kyotenAt(position: Butai.Point): string?
	for _, entry in entries do
		if contains(entry, position.x, position.z) then
			return entry.state.id
		end
	end
	return nil
end

-- 秘計の発動者がいる拠点の ID（兵糧庫・爆破罠の発動）。位置から kyotenAt で引き、引けなくても首領なら本陣にいるものとする
-- （首領は本陣の範囲にとどまるので、縁へ寄せた位置が誤差で範囲の外に出ても本陣。秘計の判断の HikeiHandanService.kyotenAround
-- と同じ見方。#133）。joninId は上忍か首領のキャラクター ID（プレイヤーは nil）
function KyotenService.kyotenOfHatsudosha(position: Butai.Point, joninId: string?): string?
	local id = KyotenService.kyotenAt(position)
	if id or not joninId then
		return id
	end
	local jonin = JoninService.get(joninId)
	return if jonin and jonin.shuryo then jonin.kyoten else nil
end

-- 位置が拠点の範囲の中か。拠点が無ければ false
function KyotenService.contains(id: string, position: Butai.Point): boolean
	local entry = find(id)
	return entry ~= nil and contains(entry, position.x, position.z)
end

-- 部隊が拠点の範囲の中にいて、戦場に姿を見せているか（潜んでいる伏兵部隊は数えない）。付いてくる人物の部隊（#159 の PM判断
-- 2026-11-21 18:58「護衛部隊だけで制圧・イベント完了させない」「全体の軍団戦や補充は変えない」）も数えない。守り手にも攻め手にも
-- 入らず、その兵が減っても拠点の耐久は減らない
local function presentIn(entry: Entry, butai: Butai.Butai): boolean
	return not butai.fukuhei
		and ButaiService.goeiOf(butai.id) == nil
		and contains(entry, butai.position.x, butai.position.z)
end

-- 拠点の守備の部隊（拠点の軍の部隊のうち、範囲の中にいるもの）の ID を、部隊の一覧の順に返す
function KyotenService.shubiOf(id: string): { string }
	local result = {}
	local entry = find(id)
	if not entry then
		return result
	end
	for _, butai in ButaiService.list() do
		if butai.gun == entry.state.gun and presentIn(entry, butai) then
			table.insert(result, butai.id)
		end
	end
	return result
end

-- 拠点の守備の兵数（拠点の軍の部隊のうち、範囲の中にいるものの兵数の和。所属の拠点兵もほかの部隊も含む。守備がいるかを見る）
local function shubiHeisuOf(entry: Entry): number
	local total = 0
	for _, butai in ButaiService.list() do
		if butai.gun == entry.state.gun and presentIn(entry, butai) then
			total += butai.heisu
		end
	end
	return total
end

-- 拠点の守備の兵数を、その拠点所属の拠点兵（補充を受ける守備の部隊。範囲の外にいても数える）と、範囲の中のほかの部隊に
-- 振り分ける（Kyoten.shubiFuriwake。#134 の PM判断 2026-10-24 09:52）。補充の目標と足す量は所属の拠点兵で決める
local function furiwakeOf(entry: Entry): Kyoten.Furiwake
	return Kyoten.shubiFuriwake(ButaiService.list(), entry.state.gun, hojuButai[entry.state.id], function(butai)
		return presentIn(entry, butai)
	end)
end

-- 範囲の中にいる、倒れていない出撃メンバー
local function membersIn(entry: Entry): { Player }
	local result = {}
	for _, member in StageService.getMembers() do
		local character = member.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if humanoid and root and humanoid.Health > 0 and contains(entry, root.Position.X, root.Position.Z) then
			table.insert(result, member)
		end
	end
	return result
end

-- 範囲の中にいる攻める軍の数。相手の軍の部隊と、倒れていない相手の軍の上忍・首領（データの位置で見る。率いる部隊が範囲の
-- 中にいれば、その部隊で数えたので重ねない）と、敵軍の拠点では生きている出撃したプレイヤー。
-- 上忍は、単騎で戦う上忍（率いる兵の無い上忍。#181 の PM判断 2026-10-22 18:42）も、率いる部隊から離れて入った上忍も、
-- 拠点を攻める者として数える（#134 の PM判断 2026-10-24 JST「無守備の将対拠点も能動攻撃として扱う」）。
-- 撤退か突破で行き先へ動いている部隊と上忍（#102 の攻め先の後方を失ったときの撤退。HoshinService.isTettaiIdo・
-- isJoninTettaiIdo）は、範囲の中にいても攻める軍に数えない（#134 の PM判断 2026-10-29 13:45「撤退中の部隊・単騎将は、既存の撤退
-- フラグに従って拠点の攻める軍から除外」。時間に比例した減り・攻めている拠点の補充 B・救援が要るかのどれでも同じ）。
-- 撤退者だけを除き、ほかの攻め手はそのまま数える。行き先に着いた（撤退の続きでなくなった）後と、帰り道を塞ぐ相手と戦う間・
-- 突破の拠点の中で攻める間・経路なしで待つ間・判断を止めている間は、撤退のフラグが立たないので今までどおり数える

-- 部隊 butaiId が撤退か突破で行き先へ動いている間か（関数が無いか失敗したら false。前の決まりのまま攻める軍に数える）
local function butaiTettaiKa(butaiId: string): boolean
	local provider = tettaiProvider
	if not provider then
		return false
	end
	local ok, result = pcall(provider.butai, butaiId)
	return ok and result == true
end

-- 上忍 joninId が撤退か突破で行き先へ歩いている間か（率いる部隊の撤退も含む。taoreta なら倒れる前のように見る。
-- 関数が無いか失敗したら false）
local function joninTettaiKa(joninId: string, taoreta: boolean?): boolean
	local provider = tettaiProvider
	if not provider then
		return false
	end
	local ok, result = pcall(provider.jonin, joninId, taoreta)
	return ok and result == true
end

-- 部隊 butai が、拠点 entry の範囲の中にいる相手の軍の部隊か（撤退中かは見ない）
local function semeButaiNakaKa(entry: Entry, butai: Butai.Butai): boolean
	return butai.gun == Gun.opponentOf(entry.state.gun) and butai.heisu > 0 and presentIn(entry, butai)
end

-- 上忍 jonin が、拠点 entry の範囲の中にいる、部隊で数えない相手の軍の上忍・首領か（率いる部隊が範囲の中にいれば部隊で数える。
-- 撤退中かは見ない）。taoreta なら、倒れていても倒れる前のように見る（救援数で、倒れたばかりの上忍・首領を倒す前の攻める軍に
-- 入れる。needsKyuen）
local function semeJoninNakaKa(entry: Entry, jonin: Jonin.Jonin, taoreta: boolean?): boolean
	local opponent = Gun.opponentOf(entry.state.gun)
	if
		jonin.gun ~= opponent
		or (Jonin.isDefeated(jonin) and not taoreta)
		or not contains(entry, jonin.position.x, jonin.position.z)
	then
		return false
	end
	local ledId = jonin.butai
	local led = if ledId then ButaiService.get(ledId) else nil
	return not (led and semeButaiNakaKa(entry, led))
end

-- 上忍 jonin を、拠点 entry の範囲の中にいる攻める軍として数えるか（kogekiCountOf。率いる部隊が範囲の中にいれば部隊で数え、
-- 撤退か突破で歩いている間は数えない）。taoreta は semeJoninNakaKa と同じ
local function kogekiJoninKa(entry: Entry, jonin: Jonin.Jonin, taoreta: boolean?): boolean
	return semeJoninNakaKa(entry, jonin, taoreta) and not joninTettaiKa(jonin.id, taoreta)
end

local function kogekiCountOf(entry: Entry): number
	local count = 0
	for _, butai in ButaiService.list() do
		if semeButaiNakaKa(entry, butai) and not butaiTettaiKa(butai.id) then
			count += 1
		end
	end
	for _, jonin in JoninService.list() do
		if kogekiJoninKa(entry, jonin) then
			count += 1
		end
	end
	if entry.state.gun == Gun.opponentOf(PLAYER_GUN) then
		count += #membersIn(entry)
	end
	return count
end

-- 範囲の中にいる相手の軍の部隊と上忍・首領のうち、撤退か突破で行き先へ動いていて攻める軍から除いた数（#134 の PM判断
-- 2026-10-29 13:45。窓口の DumpKyoten の確認用）
local function tettaiCountOf(entry: Entry): number
	local count = 0
	for _, butai in ButaiService.list() do
		if semeButaiNakaKa(entry, butai) and butaiTettaiKa(butai.id) then
			count += 1
		end
	end
	for _, jonin in JoninService.list() do
		if semeJoninNakaKa(entry, jonin) and joninTettaiKa(jonin.id) then
			count += 1
		end
	end
	return count
end

-- 範囲の中にいる攻める軍として数えた上忍・首領のうち、伏兵の奇襲のきっかけの隙の間（攻撃しない）の数（#113 の PM判断
-- 2026-10-24 本人プレイFB「30秒間、攻撃せず」）。時間に比例した減りの攻める軍から除く（攻められている拠点の補充 B の判断と
-- 救援が要るかには数えたまま）
local function atozusariCountOf(entry: Entry): number
	local count = 0
	for _, jonin in JoninService.list() do
		if kogekiJoninKa(entry, jonin) and JoninService.isAtozusari(jonin.id) then
			count += 1
		end
	end
	return count
end

-- 拠点の軍から見て救援が要る拠点か（耐久が減り、攻める軍が範囲の中にいる。Hoshin.needsKyuen）。
-- taoreta（倒れたばかりの上忍・首領）を渡すと、倒れる前のように攻める軍に数える。倒れた知らせを受けたときは体力が 0 で
-- 攻める軍から外れているので、渡さないと、ただ1人の攻め手だった将の撃破を救援数に数えられない
-- （下忍の個体は、撃破を知らせた後に部隊の兵数を減らすので、最後の1体も倒す前の攻める軍で数える）
local function needsKyuen(entry: Entry, taoreta: Jonin.Jonin?): boolean
	local state = entry.state
	return Hoshin.needsKyuen({
		gun = state.gun,
		taikyuRate = state.taikyu / Kyoten.maxTaikyu(state),
		kogeki = kogekiCountOf(entry) > 0 or (taoreta ~= nil and kogekiJoninKa(entry, taoreta, true)),
	}, state.gun)
end

-- gun の軍の敵が (x, z) で倒れる撃破を、救援数に数えるか（救援が要る味方軍の拠点の範囲の中で倒れる敵軍か）。
-- 倒れたのが上忍・首領なら taoreta に渡す（倒れる前の攻める軍で救援が要るかを見る）
local function kyuenGekihaKa(gun: Gun.Gun, x: number, z: number, taoreta: Jonin.Jonin?): boolean
	if gun ~= Gun.opponentOf(PLAYER_GUN) then
		return false
	end
	for _, entry in entries do
		if entry.state.gun == PLAYER_GUN and contains(entry, x, z) and needsKyuen(entry, taoreta) then
			return true
		end
	end
	return false
end

-- 救援が要る味方軍の拠点の範囲の中で、プレイヤーが敵軍の下忍・上忍・首領を倒したら、倒したプレイヤーの救援数を足す。
-- gun は倒れた敵の軍、(x, z) は倒れた位置。倒れたのが上忍・首領なら taoreta に渡す（倒れる前の攻める軍で救援が要るかを見る）
local function creditKyuen(attacker: Player?, gun: Gun.Gun, x: number, z: number, taoreta: Jonin.Jonin?)
	if attacker and attacker.Parent and kyuenGekihaKa(gun, x, z, taoreta) then
		PlayerService.addKyuensu(attacker)
	end
end

-- 秘計（爆破罠・大火計）がデータの兵数を減らして倒す gun の軍の部隊の兵を、救援数に数えるか。position は部隊の位置。
-- 兵数を減らす前に引く（倒す前の攻める軍で見る。#151 の PM判断 2026-10-29 11:45「秘計による救援も既存条件へ整合」）。
-- 数える条件は、下忍の個体と上忍・首領の撃破と同じ
function KyotenService.kyuenGekihaKa(gun: Gun.Gun, position: Butai.Point): boolean
	return kyuenGekihaKa(gun, position.x, position.z)
end

-- 範囲の中にいる攻める軍の数（相手の軍の部隊と、単騎で戦う相手の軍の上忍と、敵軍の拠点では生きている出撃したプレイヤー。
-- 撤退か突破で行き先へ動いている部隊と上忍は除く。kogekiCountOf）。拠点が無ければ 0
function KyotenService.kogekiOf(id: string): number
	local entry = find(id)
	return if entry then kogekiCountOf(entry) else 0
end

-- 補充を受ける守備の部隊。範囲の中にいる拠点の軍の部隊でなければ nil
local function hojuTargetOf(entry: Entry): string?
	local id = hojuButai[entry.state.id]
	local butai = if id then ButaiService.get(id) else nil
	if butai and butai.gun == entry.state.gun and presentIn(entry, butai) then
		return butai.id
	end
	return nil
end

-- 所属の拠点兵の兵数が目標（B の間隔では守備の上限）より少なければ補充する。範囲の中のほかの部隊の兵数は数えない（#134 の
-- PM判断 2026-10-24 09:52）。補充を受ける部隊がいなければ、拠点の中心に守備の部隊を作る。
-- 補充を受ける部隊が生きていて範囲の外にいる（戻る途中など）間は、戻るまで補充しない
-- 補充と守備の部隊を作る量を、登録した関数（軍団の帳簿）に決めさせる。関数が無ければ want のまま。
-- 関数が失敗したら補充も作りもしない（帳簿の失敗で、同じ間隔のほかの拠点の補充と耐久の減少を止めない）
local function hojuAmountOf(entry: Entry, butaiId: string, want: number, create: boolean): number
	local provider = hojuProvider
	if not provider then
		return want
	end
	local ok, result = pcall(provider, entry.state.id, entry.state.gun, butaiId, want, create)
	if not ok then
		warn(`KyotenService: 拠点 {entry.state.id} の補充の量を帳簿で決められなかった: {result}`)
		return 0
	end
	return result
end

-- heisu は1回に足す兵数の上限（nil なら目標までの不足分。#134 の PM判断 2026-10-24 JST。B の間隔で足すときは B の兵数）、
-- kind は補充の種類（攻めている拠点の補充 B か、今の補充 A。#134）、machiByo は守備が目標を下回ってから補充するまでの秒
-- （目標を下回って足すときだけ。B の間隔で足すときは nil）
local function hoju(entry: Entry, heisu: number?, kind: HojuTempo.HojuKind, machiByo: number?)
	local id = entry.state.id
	local furiwake = furiwakeOf(entry)
	-- 知らせる「補充の前の守備の兵数」は、今までどおり範囲の中の合計（所属の拠点兵とほかの部隊）
	local shubiMae = furiwake.goukei
	local want = Kyoten.hojuHeisu(furiwake.shozoku, entry.state.honjin, Kyoten.hojuParamsOf(entry.state), heisu)
	if want <= 0 then
		return
	end
	-- 補充を知らせる。目標を下回る間は HojuMachi ごとに求め直すので、足せなかった補充は守備が目標に戻るか足せるまで1回だけ
	-- 知らせる
	local function done(butaiId: string, amount: number, created: boolean, butaiMae: number)
		if amount > 0 then
			hojuFuka[id] = nil
		elseif machiByo ~= nil then
			if hojuFuka[id] then
				return
			end
			hojuFuka[id] = true
		end
		hojuDoneEvent:Fire(id, butaiId, math.max(amount, 0), want, kind, created, shubiMae, butaiMae, machiByo)
	end
	local target = hojuTargetOf(entry)
	if target then
		local butaiMae = (ButaiService.get(target) :: Butai.Butai).heisu
		local amount = hojuAmountOf(entry, target, want, false)
		if amount > 0 then
			ButaiService.changeHeisu(target, amount)
		end
		done(target, amount, false, butaiMae)
		return
	end
	local designated = hojuButai[id]
	if designated and ButaiService.get(designated) then
		return
	end
	local shubiId = `Shubi{id}`
	local suffix = 1
	while ButaiService.get(shubiId) do
		suffix += 1
		shubiId = `Shubi{id}{suffix}`
	end
	local amount = hojuAmountOf(entry, shubiId, want, true)
	if amount <= 0 then
		done(shubiId, 0, false, 0)
		return
	end
	local center = entry.cframe.Position
	local ichi = ButaiService.shubiIchiOf(entry.state.id)
	local created = ButaiService.add({
		id = shubiId,
		gun = entry.state.gun,
		heisu = amount,
		position = ichi or { x = center.X, z = center.Z },
		kyoten = id,
		shubi = true,
	})
	if created then
		hojuButai[id] = created.id
		done(created.id, amount, true, 0)
	end
end

-- 範囲の中にいる、拠点の軍の倒れていない上忍と首領の数（データの位置で見る。守備のいない拠点の制圧の加速の判断に使う）
local function joninNakaOf(entry: Entry): number
	local count = 0
	for _, jonin in JoninService.list() do
		if
			jonin.gun == entry.state.gun
			and not Jonin.isDefeated(jonin)
			and contains(entry, jonin.position.x, jonin.position.z)
		then
			count += 1
		end
	end
	return count
end

-- 守備のいない拠点を守る者の内訳（#134 の PM判断 2026-10-24 朝）。範囲の中の拠点の軍の倒れていない上忍・首領の数と、
-- 味方軍の拠点なら範囲の中の生きている出撃メンバーの数（敵軍の拠点のプレイヤーは攻める側なので 0）
local function mamoruNakaOf(entry: Entry): (number, number)
	local playerGun = entry.state.gun == PLAYER_GUN
	return joninNakaOf(entry), if playerGun then #membersIn(entry) else 0
end

-- 守備のいない拠点で dt 秒のあいだに減る耐久と、C で加速したか。shubi は守備の兵数、kogeki は範囲の中の攻める軍の数。
-- 補充のテンポの比較の設定 settei で、C の対象の拠点で守備のいない減りが起きる間だけ、範囲の中の守る者（上忍・首領と、
-- 味方軍の拠点ではプレイヤー。HojuTempo.mamoruOf）を数える（#134）
local function mushubiOf(
	entry: Entry,
	settei: HojuTempo.Settei,
	shubi: number,
	kogeki: number,
	dt: number
): (number, boolean)
	local honjin = entry.state.honjin
	local kasokuKiku = HojuTempo.kasokuKikuOf(settei, honjin) and shubi <= 0 and kogeki > 0
	local mamoru = 0
	if kasokuKiku then
		local joninNaka, memberNaka = mamoruNakaOf(entry)
		mamoru = HojuTempo.mamoruOf(joninNaka, memberNaka, entry.state.gun == PLAYER_GUN)
	end
	return HojuTempo.mushubiDamage(shubi, kogeki, mamoru, honjin, dt, settei)
end

-- 拠点を攻める将の様子（KyotenKogeki.fukaOf に渡す。#134 の PM判断 2026-10-24 朝）
local function shogunOf(jonin: Jonin.Jonin): KyotenKogeki.Shogun
	return {
		gun = jonin.gun,
		shuryo = jonin.shuryo,
		taoreta = Jonin.isDefeated(jonin),
		butai = jonin.butai ~= nil,
		chohatsu = JoninService.isOverridden(jonin.id),
		ikisaki = JoninService.kikanKyotenOf(jonin.id),
	}
end

-- 上忍 jonin が拠点 entry を近方で攻撃できない理由（攻撃してよければ nil。KyotenKogeki.fukaOf）
local function kogekiFukaOf(entry: Entry, jonin: Jonin.Jonin): KyotenKogeki.Fuka?
	return KyotenKogeki.fukaOf(shogunOf(jonin), {
		id = entry.state.id,
		gun = entry.state.gun,
		shubi = shubiHeisuOf(entry),
		naka = contains(entry, jonin.position.x, jonin.position.z),
		tojita = entry.tojiru ~= nil,
	})
end

-- 拠点 entry を近方で構えて攻撃している上忍のキャラクター ID（キャラクター ID の順）。JoninKotaiService が知らせた将のうち、
-- 個体が出ていて、今もその拠点を攻撃してよい将だけ
local function kamaeOf(entry: Entry): { string }
	local result = {}
	for joninId, kyotenId in kogekiJonin do
		local jonin = if kyotenId == entry.state.id then JoninService.get(joninId) else nil
		if jonin and JoninService.isKotai(joninId) and kogekiFukaOf(entry, jonin) == nil then
			table.insert(result, joninId)
		end
	end
	table.sort(result)
	return result
end

-- 上忍 joninId が近方で構えて拠点 kyotenId を攻撃しているかを書く（nil で外す。JoninKotaiService が構えるたびと、やめるたびに
-- 呼ぶ。#134 の PM判断 2026-10-24 朝）。構えている間は、その拠点の時間に比例した減りに数えない
function KyotenService.setJoninKogeki(joninId: string, kyotenId: string?)
	kogekiJonin[joninId] = kyotenId
end

-- 上忍 joninId が近方で攻撃してよい拠点の ID と中心（#134 の PM判断 2026-10-24 朝。KyotenKogeki.fukaOf。部隊を率いない相手の軍の
-- 上忍が、守備のいない拠点の範囲の中にいるときだけ）。戦闘のフェーズの外か、攻撃してよい拠点が無ければ nil
function KyotenService.joninKogekiSakiOf(joninId: string): (string?, Butai.Point?)
	local jonin = JoninService.get(joninId)
	if not jonin or StageService.getPhase() ~= "Battle" then
		return nil, nil
	end
	for _, entry in entries do
		-- 範囲の外の拠点は守備の兵数を数えずに飛ばす（個体ごとに考える間隔で呼ぶので）
		if contains(entry, jonin.position.x, jonin.position.z) and kogekiFukaOf(entry, jonin) == nil then
			local center = entry.cframe.Position
			return entry.state.id, { x = center.X, z = center.Z }
		end
	end
	return nil, nil
end

-- 近方の上忍 joninId の型の判定が拠点 kyotenId に当たった（JoninKotaiService が判定の時刻ごとに呼ぶ。#134 の PM判断 2026-10-24 朝）。
-- 戦闘のフェーズの間で、将が今もその拠点を攻撃してよければ（KyotenKogeki.fukaOf）、耐久を Config.luau の Kyoten 節の JoninKogeki の
-- Gensho 減らし（記録の理由 JoninKogeki）、将ごとの当たりの数と減った耐久を記録する。当たったら true
function KyotenService.joninKogekiAtaru(kyotenId: string, joninId: string): boolean
	local entry = find(kyotenId)
	local jonin = JoninService.get(joninId)
	if not entry or not jonin or StageService.getPhase() ~= "Battle" or kogekiFukaOf(entry, jonin) ~= nil then
		return false
	end
	local before = entry.state.taikyu
	local captured = KyotenService.damage(kyotenId, Config.Kyoten.JoninKogeki.Gensho, "JoninKogeki")
	local record = kirokuOf(kyotenId)
	local kogeki = record.joninKogeki[joninId] or { ataru = 0, gensho = 0 }
	kogeki.ataru += 1
	kogeki.gensho += if captured then before else before - entry.state.taikyu
	record.joninKogeki[joninId] = kogeki
	return true
end

-- 補充元の帳簿（#134 の窓口の確認用）。補充に使う軍団の ID と予備兵。補充を受ける守備の部隊がいればその部隊の軍団、いなければ
-- 拠点の守備を出す軍団（開始時から持つ拠点はその拠点の守備の軍団、陥落の後に取った拠点は取った軍の首領の軍団。補充と同じ。
-- GundanService.hojuYobiheiOf）。帳簿を使わないか引けなければ両方 nil
local function hojuMotoOf(entry: Entry): (number?, string?)
	local provider = yobiheiProvider
	if not provider then
		return nil, nil
	end
	local id = entry.state.id
	local designated = hojuButai[id]
	local butaiId = if designated and ButaiService.get(designated) then designated else nil
	local ok, yobihei, gundan = pcall(provider, id, entry.state.gun, butaiId)
	if not ok then
		-- 帳簿の失敗では補充できるとみなす（窓口に出す理由なので、警告だけにして止めない）
		warn(`KyotenService: 拠点 {id} の補充に使う予備兵を帳簿で引けなかった: {yobihei}`)
		return nil, nil
	end
	return yobihei, gundan
end

-- 守備を補充できない理由（補充に使う帳簿の予備兵が尽きたか。補充できれば nil。#134 の窓口の確認用）。
-- 拠点が無償で兵を出す間（Gundan 節の KyotenHojuMugen）は、予備兵が尽きても補充できるので、理由は無い
local function hojuFunoOf(entry: Entry): Kyoten.HojuFuno?
	-- 敵軍の将を再出撃させないステージ（Stages.luau の tekiSaikiNashi。#159）の敵軍の拠点も無償（本人 2026-11-21 夜「無限に出てほしい」）
	local musho = Config.Gundan.KyotenHojuMugen
	local yobihei = if musho then nil else (hojuMotoOf(entry))
	return Kyoten.hojuFunoOf(yobihei)
end

-- 拠点の守備（データ）の兵数 shubi を見て、0 になった時刻を残すか外す（守備がいれば外し、0 で残っていなければ今にする）
local function markShubiZero(id: string, shubi: number)
	if shubi > 0 then
		shubiZeroAt[id] = nil
	elseif shubiZeroAt[id] == nil then
		shubiZeroAt[id] = os.clock()
	end
end

-- 拠点が守備を補充できない理由（Yobihei。補充できれば nil。拠点が無ければ nil。#202 の窓口 DumpSetsudanMenjo）
function KyotenService.hojuFunoOf(id: string): Kyoten.HojuFuno?
	local entry = find(id)
	return if entry then hojuFunoOf(entry) else nil
end

-- 補充を受ける守備の部隊の ID（範囲の中にいる拠点の軍の部隊。いなければ nil）
function KyotenService.hojuButaiOf(id: string): string?
	local entry = find(id)
	return if entry then hojuTargetOf(entry) else nil
end

-- 制圧した拠点 entry の所属の拠点兵の部隊（#134 の PM判断 2026-10-29 13:45）。配置でその拠点の守備を担当する防衛の部隊（motoShubi）が
-- 生きていて、制圧した軍の部隊で、今もその拠点の守備を担当していれば（HoshinService が setTantoProvider で渡す関数）、その部隊
-- （Kyoten.seiatsuShozokuOf。奪回で取り返した元の防衛の部隊）。ほかは nil（補充で守備の部隊を作る）
local function seiatsuShozokuOf(entry: Entry): string?
	local id = entry.state.id
	local motoId = motoShubi[id]
	local moto = if motoId then ButaiService.get(motoId) else nil
	if not moto then
		return nil
	end
	local tanto = false
	local provider = tantoProvider
	if provider then
		local ok, result = pcall(provider, moto.id, id)
		tanto = ok and result == true
	end
	return Kyoten.seiatsuShozokuOf(moto, entry.state.gun, tanto)
end

-- 制圧した後の片付け。範囲の中にいた元の軍の部隊を敗走させて（消して）、補充をやり直し、
-- 味方軍の制圧なら範囲の中にいた出撃メンバーの制圧数を足して、seiatsu で知らせる（士気は動かさない。#550）。
-- 補充を受ける部隊は、取り返した元の防衛の部隊が担当を続けていればその部隊に戻し（範囲の外にいれば戻るまで補充しない）、
-- ほかは外す（0.5 秒で守備の部隊を作る）
-- 閉じた拠点（配置の tojiru。本人 2026-12-16）のうち、開く拠点がすべて相手の軍のものになった拠点を開く（開いたら閉じない）。
-- 制圧の知らせより先に呼び、知らせを受けた判断（HoshinService の sensenTojita）が開いた後の様子を読めるようにする
local function hirakuTojita()
	local gunOf = function(id: string): Gun.Gun?
		local other = find(id)
		return if other then other.state.gun else nil
	end
	for _, entry in entries do
		local tojiru = entry.tojiru
		if tojiru and Kyoten.hirakuKa(entry.state.gun, tojiru, gunOf) then
			entry.tojiru = nil
			publish(entry)
			print(`[Kyoten] 閉じていた {entry.state.id} が開いた`)
		end
	end
end

-- 拠点 id が閉じているか（配置の tojiru。開くまで耐久が減らず、相手の軍の戦線の部隊は攻めない）
function KyotenService.isTojita(id: string): boolean
	local entry = find(id)
	return entry ~= nil and entry.tojiru ~= nil
end

-- joninNokosu が true なら、上忍の率いる部隊と、将へ走っている増援の部隊は、敗走させずに残す（段の効果 Seiatsu の欄。#657）
local function afterSeiatsu(entry: Entry, previous: Gun.Gun, joninNokosu: boolean?)
	local haiso = {}
	for _, butai in ButaiService.list() do
		local nokosu = joninNokosu and (butai.jonin ~= nil or ButaiService.zoenOf(butai.id) ~= nil)
		if butai.gun == previous and presentIn(entry, butai) and not nokosu then
			table.insert(haiso, butai.id)
		end
	end
	local hook = kanrakuHook
	if hook then
		-- 帳簿の失敗で、陥落の後片付けを止めない
		local ok, err = pcall(hook, entry.state.id, previous, haiso)
		if not ok then
			warn(`KyotenService: 拠点 {entry.state.id} の陥落を帳簿に渡せなかった: {err}`)
		end
	end
	for _, id in haiso do
		ButaiService.remove(id)
	end
	-- 奪回で取り返した元の防衛の部隊は所属へ戻し、別の守備の部隊を重ねて作らない（#134 の PM判断 2026-10-29 13:45。前は
	-- いつも外したので、0.5 秒後に取った軍の首領の軍団から Shubi<拠点 ID> を作り、元の防衛の部隊は補充されないほかの部隊になった）
	hojuButai[entry.state.id] = seiatsuShozokuOf(entry)
	hojuElapsed[entry.state.id] = 0
	hojuMachi[entry.state.id] = 0
	hojuFuka[entry.state.id] = nil
	mushubiTame[entry.state.id] = nil
	shubiZeroAt[entry.state.id] = nil
	-- 味方軍が制圧したら、範囲の中にいた出撃メンバーの制圧数を足す（決着の判定より先に数える）
	if entry.state.gun == PLAYER_GUN then
		for _, member in membersIn(entry) do
			PlayerService.addSeiatsusu(member)
		end
	end
	hirakuTojita()
	seiatsuEvent:Fire(entry.state.id, entry.state.gun, previous)
end

-- 耐久を書き換えた後に、複製し直して知らせる。制圧していれば、制圧の時刻・守備が 0 になってからの秒・理由 riyu
-- （窓口で書き換えたら nil）を記録して片付ける。joninNokosu は afterSeiatsu へ渡す
local function afterChange(entry: Entry, previous: Gun.Gun, captured: boolean, riyu: GenshoRiyu?, joninNokosu: boolean?)
	-- 閉じた拠点が閉じたまま持ち主を変えたら（窓口・段の効果の制圧）、開いたものとする（閉じたまま残すと、もう開かない）
	if captured then
		entry.tojiru = nil
	end
	publish(entry)
	taikyuChangedEvent:Fire(entry.state.id, entry.state.taikyu)
	if captured then
		local now = os.clock()
		local zeroAt = shubiZeroAt[entry.state.id]
		table.insert(kirokuOf(entry.state.id).seiatsu, {
			at = round(now - startedAt),
			gun = entry.state.gun,
			machi = if zeroAt then math.round((now - zeroAt) * 100) / 100 else nil,
			riyu = riyu,
		})
		-- 前の軍の守備の部隊の重なりの帳簿は、取った軍の守備へ持ち越さない（#102）
		jufukuChobo[entry.state.id] = nil
		afterSeiatsu(entry, previous, joninNokosu)
	end
end

-- 耐久を書き換える前に呼ぶ関数を登録する。拠点 ID・今の耐久・書き換えた後の耐久を受け取る。
-- 制圧の前に呼ぶので、この中で倒れた下忍は、まだ元の軍の拠点の中で倒れたものとして数える
function KyotenService.addTaikyuListener(listener: (id: string, before: number, after: number) -> ())
	table.insert(taikyuListeners, listener)
end

-- 耐久を after に書き換える前に、登録した関数を呼ぶ
local function beforeChange(entry: Entry, after: number)
	for _, listener in taikyuListeners do
		local ok, err = pcall(listener, entry.state.id, entry.state.taikyu, after)
		if not ok then
			warn(`KyotenService: {entry.state.id} の耐久を書き換える前の処理が失敗した: {err}`)
		end
	end
end

-- 耐久を amount 減らす。0 になったら相手の軍に制圧させる。制圧したら true。
-- 拠点が無いか、amount が 0 以下なら何もしない。riyu を渡したら、減った耐久をその理由の記録に足す（#134）
function KyotenService.damage(id: string, amount: number, riyu: GenshoRiyu?): boolean
	local entry = find(id)
	-- 閉じた拠点（配置の tojiru）は、開くまで耐久が減らない（本人 2026-12-16）
	if not entry or amount <= 0 or entry.tojiru or entry.mamori then
		return false
	end
	beforeChange(entry, math.max(entry.state.taikyu - amount, 0))
	local previous = entry.state.gun
	local before = entry.state.taikyu
	local captured = Kyoten.damage(entry.state, amount)
	if riyu then
		local decrease = if captured then before else before - entry.state.taikyu
		local record = kirokuOf(id)
		record.gensho[riyu] += decrease
		if genshoLog then
			local rest = round(entry.state.taikyu)
			local seiatsuText = if captured then "、制圧された" else ""
			print(
				`[Kyoten] {id} の耐久が {round(decrease)} 減った（{riyu}、{previous} の拠点、残り {rest}{seiatsuText}）`
			)
		end
	end
	afterChange(entry, previous, captured, riyu)
	return captured
end

-- 拠点 id の耐久を減らさないか（#654。首領の一騎打ちの拠点へ入る門が閉じている間。IkkiuchiService）。拠点ができ直すと外れる
function KyotenService.setMamori(id: string, mamori: boolean)
	local entry = find(id)
	if entry then
		entry.mamori = if mamori then true else nil
	end
end

-- 耐久を value にする（0 から今の所属の上限までに収める）。0 にしたら相手の軍に制圧させ、true を返す。拠点が無ければ false
function KyotenService.setTaikyu(id: string, value: number): boolean
	local entry = find(id)
	if not entry then
		return false
	end
	beforeChange(entry, math.clamp(value, 0, Kyoten.maxTaikyu(entry.state)))
	local previous = entry.state.gun
	local captured = Kyoten.setTaikyu(entry.state, value)
	afterChange(entry, previous, captured)
	return captured
end

-- gun の軍に制圧させる。すでに gun の拠点か、拠点が無ければ false。joninNokosu が true なら、範囲の中にいた元の軍の部隊のうち、
-- 上忍の率いる隊は敗走させずに残す（#657）
function KyotenService.seiatsuBy(id: string, gun: Gun.Gun, joninNokosu: boolean?): boolean
	local entry = find(id)
	if not entry or entry.state.gun == gun then
		return false
	end
	local previous = entry.state.gun
	Kyoten.seiatsu(entry.state, gun)
	afterChange(entry, previous, true, nil, joninNokosu)
	return true
end

local function entryGunOf(entry: Entry): Gun.Gun
	return entry.state.gun
end

-- gun の軍の下忍が point で倒れたときに耐久を減らす拠点（gun の拠点で、範囲が point を含む最初の拠点）
local function genshoSakiOf(gun: Gun.Gun, point: Kyoten.Point): Entry?
	return Kyoten.genshoSaki(entries, gun, point, entryGunOf, contains)
end

-- 範囲の中で gun の軍の下忍が count 人倒れたら、その拠点が gun の拠点なら耐久を減らす。riyu は記録の理由
local function onGeninLost(gun: Gun.Gun, count: number, point: Kyoten.Point, riyu: GenshoRiyu)
	if StageService.getPhase() ~= "Battle" then
		return
	end
	local entry = genshoSakiOf(gun, point)
	if entry then
		KyotenService.damage(entry.state.id, Kyoten.gekihaDamage(count), riyu)
	end
end

-- 部隊 id（軍 gun）の兵数の減少 loss 人のうち、位置 point で選ぶ拠点の耐久に数える兵数（#102。KyotenJufuku）。出どころ
-- dedokoro ごとの兵数を記録し、同じ攻防の個体の側の撃破（守備の部隊の個体が、交戦の相手の部隊の個体か、交戦の相手の部隊を
-- 率いる将に倒された）は帳簿に積み、交戦の計算の損害は帳簿と突き合わせて重なりを記録する。重なりを数えないのは
-- SetKyotenJufuku on の間の味方軍の拠点だけで、ほかは loss のまま（今までどおり）。数える拠点が無ければ何もせず loss
local function jufukuKazoeru(
	id: string,
	gun: Gun.Gun,
	loss: number,
	point: Kyoten.Point,
	dedokoro: KyotenJufuku.Dedokoro?
): number
	local entry = genshoSakiOf(gun, point)
	if not entry then
		return loss
	end
	local kyotenId = entry.state.id
	local record = kirokuOf(kyotenId)
	local shurui = KyotenJufuku.shuruiOf(dedokoro)
	record.dedokoro[shurui] += loss
	local chobo = jufukuChobo[kyotenId]
	if not chobo then
		chobo = KyotenJufuku.new()
		jufukuChobo[kyotenId] = chobo
	end
	local now = os.clock()
	if KyotenJufuku.butaiGawa(shurui) then
		local kasanari = KyotenJufuku.sousai(chobo, id, loss, now)
		local tekiyo = KyotenJufuku.tekiyoOf(jufukuEnabled, entry.state.gun)
		local kazoeru = KyotenJufuku.kazoeruOf(loss, kasanari, tekiyo)
		record.jufuku.kasanari += kasanari
		record.jufuku.kazoenai += loss - kazoeru
		if genshoLog and kasanari > 0 then
			local text = if tekiyo then "数えない" else "記録だけで、今までどおり数える"
			print(
				`[Kyoten] {kyotenId} の部隊 {id} の交戦の計算の損害 {loss} のうち {round(kasanari)} は、`
					.. `個体の撃破でもう数えた攻防と重なる（{text}）`
			)
		end
		return kazoeru
	end
	local sho = if dedokoro then dedokoro.sho else nil
	local jonin = if sho then JoninService.get(sho) else nil
	if KyotenJufuku.kotaiGawa(shurui, ButaiService.aiteListOf(id), if jonin then jonin.butai else nil) then
		KyotenJufuku.tsumu(chobo, id, loss, now)
		record.jufuku.tsumi += loss
	end
	return loss
end

-- 部隊の兵数が減ったら、下忍の個体が倒れた位置（shibo。個体の撃破のときだけ）か部隊の位置で、範囲の中の拠点の耐久を減らす
-- （#134）。個体の撃破は、倒れた位置と部隊の位置で選ぶ拠点が違えば、比べる記録に数える。dedokoro は減少の出どころ（#102）
local function onHeisuLost(
	id: string,
	gun: Gun.Gun,
	loss: number,
	position: Butai.Point,
	shibo: Butai.Point?,
	dedokoro: KyotenJufuku.Dedokoro?
)
	if StageService.getPhase() ~= "Battle" then
		return
	end
	-- 部隊がいる拠点の守備が 0 になった時刻を、耐久を減らす（制圧する）前に残す（制圧までの秒の起点。#134）
	local shubiSaki = genshoSakiOf(gun, position)
	if shubiSaki then
		markShubiZero(shubiSaki.state.id, shubiHeisuOf(shubiSaki))
	end
	local point, ichi = Kyoten.genshoIchi(position, shibo, shiboIchi)
	onGeninLost(gun, jufukuKazoeru(id, gun, loss, point, dedokoro), point, ichi)
	if not shibo then
		return
	end
	local kotaiSaki = genshoSakiOf(gun, shibo)
	local butaiSaki = genshoSakiOf(gun, position)
	if kotaiSaki == butaiSaki then
		return
	end
	if kotaiSaki then
		kirokuOf(kotaiSaki.state.id).kotaiNomi += loss
	end
	if butaiSaki then
		kirokuOf(butaiSaki.state.id).butaiNomi += loss
	end
	if genshoLog then
		local kotaiText = if kotaiSaki then kotaiSaki.state.id else "なし"
		local butaiText = if butaiSaki then butaiSaki.state.id else "なし"
		local imaText = if shiboIchi then "倒れた位置" else "部隊の位置"
		print(
			`[Kyoten] 部隊 {id} の個体が ({round(shibo.x)}, {round(shibo.z)}) で倒れた（耐久に数える拠点は、倒れた位置なら`
				.. ` {kotaiText}、部隊の位置 ({round(position.x)}, {round(position.z)}) なら {butaiText}。今は{imaText}で数える）`
		)
	end
end

-- 敵の撃破。救援数を数え、部隊に属さない窓口で出した下忍は拠点の耐久にも数える（部隊の下忍の個体は兵数の減少で数える）。
-- 救援が要る味方軍の拠点の中で倒した下忍と上忍は、倒したプレイヤーの救援数に数える
local function onGekiha(kind: string, gun: Gun.Gun, position: Vector3, attacker: Player?, butai: string?)
	creditKyuen(attacker, gun, position.X, position.Z)
	-- 部隊の下忍の個体は、兵数の減少（heisuLost）で数えるので、ここでは数えない
	if kind == "Genin" and butai == nil then
		onGeninLost(gun, 1, { x = position.X, z = position.Z }, "Madoguchi")
	end
end

-- 上忍と首領が倒れたら、救援が要る味方軍の拠点の中なら、倒したプレイヤーの救援数に数える。
-- 救援が要るかは、倒れた将を攻める軍に入れて見る（ただ1人の攻め手だった将を倒した撃破も数える）
local function onJoninDefeated(id: string, attacker: Player?)
	local jonin = JoninService.get(id)
	if jonin then
		creditKyuen(attacker, jonin.gun, jonin.position.x, jonin.position.z, jonin)
	end
end

-- 戦闘のフェーズの間、守備を補充し、守備のいない拠点の耐久を減らす。今の補充（A）は所属の拠点兵が目標を下回ってから HojuMachi
-- 秒で補充する（Kyoten.stepHoju。範囲の中のほかの部隊は数えない。#134 の PM判断 2026-10-24 09:52）。補充の兵数と、攻めている拠点の補充 B の間隔、守備のいない減りの速さは、
-- 補充のテンポの比較の設定（#134。攻めている拠点の補充 B と、守備のいない拠点の制圧の加速 C と、それぞれの対象）で決める
local function tick(dt: number)
	if StageService.getPhase() ~= "Battle" then
		return
	end
	-- 見せ場で戦場を止めている間（#680）は進めない
	if SentoTomari.chuKa() then
		return
	end
	local settei = tempoOf()
	for _, entry in table.clone(entries) do
		local id = entry.state.id
		local kogeki = kogekiCountOf(entry)
		local honjin = entry.state.honjin
		local hojuParams = Kyoten.hojuParamsOf(entry.state)
		local interval, heisu, kind = HojuTempo.hojuOf(kogeki > 0, honjin, settei, hojuParams)
		-- 補充は所属の拠点兵の兵数で決め、守備がいるかは範囲の中の合計で見る（#134 の PM判断 2026-10-24 09:52）
		local furiwake = furiwakeOf(entry)
		local shubi = furiwake.goukei
		if furiwake.shozoku >= Kyoten.shubiMokuhyo(honjin, hojuParams) then
			hojuFuka[id] = nil
		end
		markShubiZero(id, shubi)
		-- 孤立した拠点も、両軍とも、つながっている拠点と同じに補充する（孤立は補充の入力に無い）。
		-- 所属の拠点兵が目標を下回ったら HojuMachi 秒で目標までの不足分を足す（A も B も同じ。Kyoten.stepHoju。#134 の PM判断
		-- 2026-10-24 JST）。B は目標以上でも B の間隔ごとに B の兵数まで足し、攻められて短い間隔（B）に替わったら、前の間隔で
		-- 数えた分を今の間隔までにする（HojuTempo.stepHoju）
		local due, machi, elapsed, machiByo = HojuTempo.stepTick(
			hojuMachi[id] or 0,
			hojuElapsed[id] or 0,
			dt,
			furiwake.shozoku,
			honjin,
			kind,
			interval,
			kind ~= hojuKind[id],
			hojuParams
		)
		hojuKind[id] = kind
		hojuMachi[id] = machi
		hojuElapsed[id] = elapsed
		if due then
			-- 目標を下回って足すときは目標までの不足分（machiByo がある）、B の間隔で足すときは B の兵数まで
			hoju(entry, if machiByo ~= nil then nil else heisu, kind, machiByo)
		end
		-- 補充の後の守備で決める（この間隔で補充した兵がいれば、守備のいない減りは起きない）。守る者も補充も無い拠点も、
		-- 残りの耐久を一度に減らさず、守備のいない減りで減らす（#134 の PM判断 2026-10-24 JST。前の Mujin を撤回した）
		local shubiAto = if due then shubiHeisuOf(entry) else shubi
		markShubiZero(id, shubiAto)
		-- 近方で構えて攻撃している将は、攻撃の当たりで減らすので、時間に比例した減りの攻める軍に数えない（#134 の PM判断
		-- 2026-10-24 朝。二重に数えない）
		-- 伏兵の奇襲のきっかけの隙の間の将も、攻撃しないので数えない（#113）
		local jikanKogeki = KyotenKogeki.jikanKogekiOf(kogeki - atozusariCountOf(entry), #kamaeOf(entry))
		local amount, kasoku = mushubiOf(entry, settei, shubiAto, jikanKogeki, dt)
		-- 守備のいない減りは積んでおき、MushubiKankaku ごとか、減りが止まったときか、耐久を減らしきるときにまとめて書く
		local tame = mushubiTame[id]
		if amount > 0 then
			tame = tame or { amount = 0, kasoku = 0, elapsed = 0 }
			tame.amount += amount
			tame.kasoku += if kasoku then amount else 0
			tame.elapsed += dt
			mushubiTame[id] = tame
		end
		if
			tame and (amount <= 0 or tame.elapsed >= Config.Kyoten.MushubiKankaku or tame.amount >= entry.state.taikyu)
		then
			mushubiTame[id] = nil
			-- 加速の分で制圧したら、残りの分は書かない（制圧で余った分は持ち越さず、取った軍の拠点を減らさない）
			local captured = false
			if tame.kasoku > 0 then
				captured = KyotenService.damage(id, tame.kasoku, "MushubiKasoku")
			end
			if not captured and tame.amount - tame.kasoku > 0 then
				KyotenService.damage(id, tame.amount - tame.kasoku, "Mushubi")
			end
		end
	end
end

-- 拠点の板を出す入れ物を用意し、今の拠点の板を出す。クライアントには拠点の名札を出してよいと知らせる
local function showMarkerFolder()
	if not markerFolder then
		local created = Instance.new("Folder")
		created.Name = "KyotenMarkers"
		created.Parent = workspace
		markerFolder = created
	end
	for _, entry in entries do
		updateMarker(entry)
	end
	folder:SetAttribute(KyotenService.BAN_ATTRIBUTE, true)
end

-- 拠点の板を消す。クライアントは拠点の名札も消す
local function hideMarkerFolder()
	local container = markerFolder
	if container then
		container:Destroy()
		markerFolder = nil
	end
	folder:SetAttribute(KyotenService.BAN_ATTRIBUTE, false)
end

-- 拠点をすべて片付ける。窓口で出していなければ、ステージで出した拠点の板も消す
local function clear()
	table.clear(entries)
	table.clear(hojuButai)
	table.clear(motoShubi)
	table.clear(hojuElapsed)
	table.clear(hojuMachi)
	table.clear(hojuKind)
	table.clear(hojuFuka)
	table.clear(mushubiTame)
	table.clear(shubiZeroAt)
	table.clear(kogekiJonin)
	haichi = nil
	stageBan = false
	stageKukaku = nil
	folder:ClearAllChildren()
	local container = markerFolder
	if container then
		container:ClearAllChildren()
	end
	if not showMarkers then
		hideMarkerFolder()
	end
end

-- 出撃したステージの配置から拠点を作る。配置の構成が無いステージでは作らない
local function onStarted(info: StageService.StartInfo)
	clear()
	-- 耐久の減りの記録は、決着の後も読めるよう、次の出撃で数え直す
	table.clear(kiroku)
	table.clear(jufukuChobo)
	startedAt = os.clock()
	if not Haichi.get(info.stageId) then
		return
	end
	local loaded = HaichiService.load(info.stageId)
	if not loaded then
		return
	end
	haichi = loaded
	local stage = Stages.get(info.stageId)
	stageKukaku = if stage then KukakuService.get(stage.kukaku) else nil
	if stageKukaku then
		yukaSageru(stageKukaku)
	end
	local names: { [string]: string } = {}
	local fugo: { [string]: string } = {}
	local tojiru: { [string]: { string } } = {}
	for _, kyoten in (Haichi.get(info.stageId) :: Haichi.Haichi).kyoten do
		if kyoten.tojiru then
			tojiru[kyoten.id] = table.clone(kyoten.tojiru)
		end
		if kyoten.name then
			names[kyoten.id] = kyoten.name
			fugo[kyoten.id] = Haichi.kyotenFugoOf(kyoten)
		end
	end
	for _, kyoten in loaded.kyoten do
		local entry: Entry = {
			state = Kyoten.new(kyoten.id, kyoten.honjin, kyoten.gun, nil, info.stageId),
			cframe = kyoten.cframe,
			size = kyoten.size,
			name = names[kyoten.id],
			fugo = fugo[kyoten.id],
			tojiru = tojiru[kyoten.id],
		}
		table.insert(entries, entry)
		hojuElapsed[kyoten.id] = 0
		hojuMachi[kyoten.id] = 0
		kirokuOf(kyoten.id)
		publish(entry)
	end
	-- 配置で方針が防衛の、その拠点から始まる部隊が、その拠点所属の拠点兵として守備の補充を受ける（1拠点に1部隊。
	-- Haichi.shozokuButaiOf。#134 の PM判断 2026-10-24 09:52）
	-- 取り返したときに所属へ戻す元の防衛の部隊としても覚える（#134 の PM判断 2026-10-29 13:45）
	for kyotenId, butaiId in Haichi.shozokuButaiOf(loaded.butai) do
		if find(kyotenId) then
			hojuButai[kyotenId] = butaiId
			motoShubi[kyotenId] = butaiId
		end
	end
	-- 建物の無い区画のステージでは、拠点の範囲を板で見せる
	stageBan = stage ~= nil and stage.kyotenBan == true
	if stageBan or showMarkers then
		showMarkerFolder()
	end
	loadedEvent:Fire(info.stageId)
end

-- 近方で拠点を攻撃した将ごとの当たりの数と、当たりで減った耐久（キャラクター ID の順。#134）
local function describeJoninKogeki(record: Kiroku): { { id: string, ataru: number, gensho: number } }
	local list = {}
	for id, kogeki in record.joninKogeki do
		table.insert(list, { id = id, ataru = kogeki.ataru, gensho = round(kogeki.gensho) })
	end
	table.sort(list, function(a, b)
		return a.id < b.id
	end)
	return list
end

-- 耐久の減りの記録を窓口に出す形にする（端数は小数1桁）
local function describeGensho(record: Kiroku): { [string]: any }
	return {
		gensho = {
			Kotai = round(record.gensho.Kotai),
			Butai = round(record.gensho.Butai),
			Madoguchi = round(record.gensho.Madoguchi),
			Mushubi = round(record.gensho.Mushubi),
			MushubiKasoku = round(record.gensho.MushubiKasoku),
			JoninKogeki = round(record.gensho.JoninKogeki),
		},
		kotaiNomi = record.kotaiNomi,
		butaiNomi = record.butaiNomi,
		seiatsu = record.seiatsu,
		joninKogeki = describeJoninKogeki(record),
		dedokoro = table.clone(record.dedokoro),
		jufuku = {
			tsumi = round(record.jufuku.tsumi),
			kasanari = round(record.jufuku.kasanari),
			kazoenai = round(record.jufuku.kazoenai),
		},
	}
end

-- 拠点 id のこの出撃（決着の後は最後の出撃）の耐久の減りの記録（DumpGensho の拠点1つと同じ形）。記録が無ければ nil
function KyotenService.genshoOf(id: string): { [string]: any }?
	local record = kiroku[id]
	return if record then describeGensho(record) else nil
end

local function describe(entry: Entry): { [string]: any }
	local state = entry.state
	local center = entry.cframe.Position
	local kogeki = kogekiCountOf(entry)
	local settei = tempoOf()
	-- 今の設定で、この拠点を補充する間隔と種類（攻めている拠点の補充 B を使い、B の対象で攻められていれば B。#134）。
	-- A の間隔は、守備が目標を下回ってから補充するまでの秒
	local hojuParams = Kyoten.hojuParamsOf(state)
	local interval, _, kind = HojuTempo.hojuOf(kogeki > 0, state.honjin, settei, hojuParams)
	-- 守備の兵数の振り分け（範囲の中の合計 shubiHeisu・所属の拠点兵・範囲の中のほかの部隊。#134 の PM判断 2026-10-24 09:52）
	local furiwake = furiwakeOf(entry)
	local shubiHeisu = furiwake.goukei
	local mokuhyo = Kyoten.shubiMokuhyo(state.honjin, hojuParams)
	local koritsu = (koritsuOf(state.id))
	-- 補充までの残りの秒。補充を受ける守備の部隊が生きて範囲の外にいる（戻る途中など）拠点は補充しない
	-- ので無し。所属の拠点兵が目標を下回っていれば下回ってからの待ちの残り、B なら B の間隔の残り（短いほう）。A で目標以上の間は無し
	local hojuIn: number? = nil
	local designated = hojuButai[state.id]
	local soto = designated ~= nil and ButaiService.get(designated) ~= nil and hojuTargetOf(entry) == nil
	if not soto then
		if furiwake.shozoku < mokuhyo then
			hojuIn = round(math.max(Config.Kyoten.HojuMachi - (hojuMachi[state.id] or 0), 0))
		end
		if kind == "B" then
			local elapsed = if hojuKind[state.id] == kind then hojuElapsed[state.id] or 0 else 0
			local kankaku = round(math.max(interval - elapsed, 0))
			hojuIn = if hojuIn then math.min(hojuIn, kankaku) else kankaku
		end
	end
	-- 今の守備のいない減りの種類（減っていなければ nil。C の対象で守る者がいなければ C、ほかは A）。近方で構えて攻撃している将は
	-- 時間の減りに数えない（#134）
	local kamae = kamaeOf(entry)
	local jikanKogeki = KyotenKogeki.jikanKogekiOf(kogeki - atozusariCountOf(entry), #kamae)
	local mushubi, kasoku = mushubiOf(entry, settei, shubiHeisu, jikanKogeki, 1)
	local mamoruJonin, mamoruPlayer = mamoruNakaOf(entry)
	local zeroAt = shubiZeroAt[state.id]
	local motoYobihei, motoGundan = hojuMotoOf(entry)
	-- 守備の部隊ごとの帳簿（データの兵数と属する軍団）と実体（出ている個体の数・最後の判断の目標・足りない理由・出した位置の
	-- 種類。#134 の PM判断 2026-10-24 JST。「補充が2体ずつに見える」を、帳簿の補充と個体の出し入れに分けて読む）
	local shubiButai = {}
	local jittai = 0
	for _, butaiId in KyotenService.shubiOf(state.id) do
		local butai = ButaiService.get(butaiId) :: Butai.Butai
		local gundan: string? = nil
		local gundanOf = gundanOfProvider
		if gundanOf then
			local ok, found = pcall(gundanOf, butaiId)
			gundan = if ok then found else nil
		end
		local yosu: JittaiYosu? = nil
		local jittaiOf = jittaiProvider
		if jittaiOf then
			local ok, found = pcall(jittaiOf, butaiId)
			yosu = if ok then found else nil
		end
		jittai += if yosu then yosu.kotai else 0
		table.insert(shubiButai, {
			id = butaiId,
			heisu = butai.heisu,
			gundan = gundan,
			kotai = if yosu then yosu.kotai else nil,
			target = if yosu then yosu.target else nil,
			riyu = if yosu then yosu.riyu else nil,
			kyori = if yosu then yosu.kyori else nil,
			dashikata = if yosu then yosu.dashikata else nil,
		})
	end
	return {
		id = state.id,
		honjin = state.honjin,
		gun = state.gun,
		taikyu = Kyoten.displayTaikyu(state.taikyu),
		taikyuExact = round(state.taikyu),
		maxTaikyu = Kyoten.maxTaikyu(state),
		center = { round(center.X), round(center.Z) },
		size = { round(entry.size.X), round(entry.size.Z) },
		shubi = KyotenService.shubiOf(state.id),
		-- 範囲の中の拠点の軍の部隊の兵数の合計（所属の拠点兵とほかの部隊。守備がいるかはこの数で見る）
		shubiHeisu = shubiHeisu,
		-- その拠点所属の拠点兵の部隊（補充を受ける守備の部隊。範囲の外に出ていても出す。いなければ無し）と兵数（補充の目標と比べる数。
		-- 範囲の外にいても数える）と、範囲の中のほかの部隊（通過・共闘する軍団の部隊）の兵数（#134 の PM判断 2026-10-24 09:52）
		shozokuButai = if furiwake.shozokuAri then hojuButai[state.id] else nil,
		shozokuHeisu = furiwake.shozoku,
		hokaHeisu = furiwake.hoka,
		-- 守備の目標（両軍・通常拠点と本陣で同じ。目標を下回ったら HojuMachi 秒で不足分を足す。#134 の PM判断 2026-10-24 JST）
		shubiMokuhyo = mokuhyo,
		shubiMax = Kyoten.shubiMax(state.honjin),
		-- 守備の部隊ごとの帳簿と実体（上の shubiButai）と、出ている個体の数の合計
		shubiButai = shubiButai,
		jittai = jittai,
		hojuButai = hojuTargetOf(entry),
		hojuIn = hojuIn,
		hojuKind = kind,
		mushubiKind = if mushubi > 0 then (if kasoku then "C" else "A") else nil,
		-- 守備のいない拠点を守る者の内訳（範囲の中の拠点の軍の倒れていない上忍・首領の数 jonin と、味方軍の拠点では範囲の中の
		-- 生きている出撃メンバーの数 player。1 人でもいれば守備のいない減りは C でなく A。#134 の PM判断 2026-10-24 朝）
		mamoru = { jonin = mamoruJonin, player = mamoruPlayer },
		kogeki = kogeki,
		-- 範囲の中にいる相手の軍の部隊と上忍・首領のうち、撤退か突破で行き先へ動いていて攻める軍（kogeki）から除いた数（#134 の
		-- PM判断 2026-10-29 13:45）
		kogekiTettai = tettaiCountOf(entry),
		-- 近方で構えて拠点を攻撃している相手の軍の上忍（キャラクター ID の順）と、時間に比例した減りに数える攻める軍の数
		-- （kogeki から構えている将を除く）と、この出撃でこの拠点を攻撃した将ごとの当たりの数 ataru と当たりで減った耐久 gensho
		-- （#134 の PM判断 2026-10-24 朝）
		kogekiJonin = kamae,
		jikanKogeki = jikanKogeki,
		joninKogeki = describeJoninKogeki(kirokuOf(state.id)),
		-- 守備（データ）が 0 になってからの秒（守備がいれば無し）と、守備を補充できない理由（Yobihei。補充できれば
		-- 無し。#134）
		shubiNashi = if zeroAt then round(os.clock() - zeroAt) else nil,
		hojuFuno = hojuFunoOf(entry),
		-- 補充元の帳簿（補充に使う軍団の ID と予備兵。帳簿を使わないステージでは無し。#134 の PM判断 2026-10-24 JST）。陥落の後に
		-- 取った拠点は、取った軍の首領の軍団
		hojuMoto = if motoGundan then { gundan = motoGundan, yobihei = motoYobihei } else nil,
		-- 拠点の軍から見て救援が要る拠点か（味方軍の拠点なら、中で倒した敵はプレイヤーの救援数に数える）
		kyuen = needsKyuen(entry),
		koritsu = koritsu,
		-- 閉じた拠点の、開く拠点の並び（配置の tojiru。開いたら無し）
		tojiru = entry.tojiru,
		-- この出撃で耐久が減った理由ごとの合計（#134。DumpGensho と同じ）
		gensho = describeGensho(kirokuOf(state.id)).gensho,
	}
end

local function registerDebugCommands()
	DebugCommand.register(
		"SetShiboIchi",
		"<true|false|default>",
		"下忍の個体の撃破を、個体が倒れた位置で拠点の耐久に数えるか（#134）。false は部隊の位置で数える（#134 の前と同じ）。"
			.. "default で Config.luau の Kyoten 節の ShiboIchi に戻す。すぐ効き、サーバーを止めるまで続く（比べる確認用）",
		function(value)
			if value == "default" then
				shiboIchi = Config.Kyoten.ShiboIchi
			else
				shiboIchi = value == true or value == "true"
			end
			return `下忍の個体の撃破を、{if shiboIchi
				then "倒れた位置"
				else "部隊の位置（#134 の前と同じ）"}で拠点の耐久に数える`
		end
	)
	DebugCommand.register(
		"SetKyotenJufuku",
		"<on|off|default>",
		"拠点の耐久の減りの、個体の撃破と交戦の計算の重なりを個体側へ寄せるか（#102 の PM判断 2026-11-15 15:45 の比較）。on の間は、"
			.. "味方軍の拠点で、守備の部隊の個体が交戦の相手の部隊の個体か相手を率いる将に倒された兵数だけ、同じ部隊の交戦の計算の"
			.. "損害を耐久に数えない（個体の撃破は全部数える。Kyoten 節の Jufuku の Mado 秒で引ける分は消える）。off は今までどおり"
			.. "全部数える。default で Config.luau の Kyoten 節の Jufuku の Enabled（切）に戻す。すぐ効き、サーバーを止めるまで続く。"
			.. "重なりの量は off でも DumpGensho の jufuku に出る",
		function(value)
			if value == "default" then
				jufukuEnabled = Config.Kyoten.Jufuku.Enabled
			else
				jufukuEnabled = value == true or value == "true" or value == "on"
			end
			return `拠点の耐久の、個体の撃破と交戦の計算の重なりを{if jufukuEnabled
				then "個体側へ寄せる（味方軍の拠点で、重なる交戦の計算の損害を数えない）"
				else "寄せない（今までどおり全部数える。重なりは記録だけ）"}`
		end
	)
	DebugCommand.register(
		"DumpGensho",
		"",
		"この出撃（決着の後は最後の出撃）の拠点ごとの耐久の減りの記録を JSON で返す。gensho は理由ごとの減った耐久"
			.. "（Kotai 個体が倒れた位置・Butai 部隊の位置・Madoguchi 窓口で出した下忍・Mushubi 守備のいない拠点・"
			.. "MushubiKasoku 守備のいない拠点の制圧の加速の間。Mushubi と MushubiKasoku の和が守備のいない拠点の時間の減りの全部・"
			.. "JoninKogeki 近方の将の型の当たり）、"
			.. "kotaiNomi・butaiNomi は倒れた位置だけ・部隊の位置だけでその拠点に数える撃破の兵数、seiatsu は制圧された時刻"
			.. "（出撃からの秒）と制圧した軍と、守備（データ）が 0 になってから制圧までの秒 machi（守備が残るうちに制圧したら無し）と"
			.. "制圧した減りの理由 riyu（窓口で制圧させたら無し）、joninKogeki は近方で拠点を攻撃した将ごとの id・当たりの数 ataru・"
			.. "当たりで減った耐久 gensho（#134 の比べる確認用）。dedokoro は出どころごとの、この拠点の耐久に数える位置で減った兵数"
			.. "（Kosen 交戦の計算・Tanki 単騎の将とのデータの戦い・Kotaisen 個体戦・Sho 将の型・Player プレイヤー・Hoka そのほか。"
			.. "重なりで数えなかった分も含む）、jufuku は個体の撃破と交戦の計算の重なりの兵数（tsumi 同じ攻防の個体の側の撃破・"
			.. "kasanari それと重なった交戦の計算の損害（off でも数える）・kazoenai 実際に耐久に数えなかった分）、"
			.. "先頭の jufuku は SetKyotenJufuku の今の値（#102）",
		function()
			local ids = {}
			for id in kiroku do
				table.insert(ids, id)
			end
			table.sort(ids)
			local result = {}
			for _, id in ids do
				result[id] = describeGensho(kiroku[id])
			end
			return HttpService:JSONEncode({
				shiboIchi = shiboIchi,
				jufuku = jufukuEnabled,
				elapsed = round(os.clock() - startedAt),
				kyoten = result,
			})
		end
	)
	DebugCommand.register(
		"LogGensho",
		"<true|false>",
		"拠点の耐久が減るたびに、拠点・理由・減った量を出力に出す。個体の撃破で、倒れた位置と部隊の位置で数える拠点が違うときも"
			.. "出す（#134 の確認用）",
		function(value)
			genshoLog = value == true or value == "true"
			return `拠点の耐久の減りの記録を{if genshoLog then "出す" else "止めた"}`
		end
	)
	DebugCommand.register(
		"DumpKyoten",
		"",
		"拠点の一覧（軍・耐久・今の所属の耐久の上限 maxTaikyu・範囲・守備の部隊・守備の兵数（データ。範囲の中の拠点の軍の部隊の合計）"
			.. "shubiHeisu・その拠点所属の拠点兵の部隊 shozokuButai と兵数 shozokuHeisu（補充を受ける守備の部隊。範囲の外でも数える。"
			.. "目標と比べるのはこの数）・範囲の中のほかの部隊（通過・共闘する軍団）の兵数 hokaHeisu・目標 shubiMokuhyo"
			.. "と上限 shubiMax・守備の部隊ごとの帳簿と実体 shubiButai（部隊 id・兵数 heisu・属する軍団 gundan・出ている個体の数 kotai・"
			.. "最後の出し入れの判断の目標 target・足りない理由の手がかり riyu（Taru・Mokuhyo0・Zentai・Matomari・Mikata・Dasenai）・"
			.. "一番近い出撃メンバーまでの距離 kyori・この戦闘で出した位置の種類ごとの数 dashikata（Near・Wide・Karamachi・Zoen））と"
			.. "出ている個体の合計 jittai・次の補充までの秒 hojuIn（A は所属の拠点兵が目標を下回って"
			.. "いる間だけ。孤立していても変わらない）と今の補充の種類 hojuKind（A か B）・今の守備のいない"
			.. "減りの種類 mushubiKind（A か C。減っていなければ無い）・守備のいない拠点を守る者の内訳 mamoru（拠点の軍の"
			.. "上忍・首領の数 jonin と、味方軍の拠点では生きている出撃メンバーの数 player。いれば C でなく A）・"
			.. "攻める軍の数 kogeki（撤退か突破で行き先へ動いている相手の部隊と上忍は除く）と、除いた数 kogekiTettai・"
			.. "近方で構えて拠点を攻撃している将 kogekiJonin（キャラクター ID）と、時間に比例した減りに数える攻める軍の"
			.. "数 jikanKogeki（kogeki から構えている将を除く）・この出撃でこの拠点を攻撃した将ごとの id・当たりの数 ataru・当たりで減った"
			.. "耐久 gensho の joninKogeki・守備（データ）が 0 になってからの秒 shubiNashi・"
			.. "守備を補充できない理由 hojuFuno（Yobihei。補充できれば無い。孤立は理由にならない）・補充元の帳簿 hojuMoto（補充に使う軍団 gundan と"
			.. "予備兵 yobihei。陥落の後に取った拠点は取った軍の首領の軍団）・救援が要るか）を JSON で返す",
		function()
			local result = {}
			for _, entry in entries do
				table.insert(result, describe(entry))
			end
			return HttpService:JSONEncode(result)
		end
	)
	DebugCommand.register(
		"SetKyotenTaikyu",
		"<拠点 ID> <耐久>",
		"拠点の耐久を書き換える（0 から今の所属の耐久の上限までに収める。上限は Config.luau の Kyoten 節の Taikyu か、"
			.. "試験の上書きの StageTaikyu）。0 にすると相手の軍が制圧し、耐久は制圧直後の値になる（確認用）",
		function(id, value)
			if type(id) ~= "string" or not find(id) then
				return `拠点 {tostring(id)} が出撃したステージに無い（出撃してから使う）`
			end
			local captured = KyotenService.setTaikyu(id, DebugCommand.toNumber(value, "耐久"))
			local entry = find(id) :: Entry
			if captured then
				return `{id} は {entry.state.gun} が制圧した（{labelOf(entry)}）`
			end
			return `{id} の耐久を書き換えた（{labelOf(entry)}）`
		end
	)
	DebugCommand.register(
		"SetKyotenGun",
		"<拠点 ID> <Mikatagun|Tekigun>",
		"拠点をその軍に制圧させる。範囲の中の元の軍の部隊は敗走して消え、耐久は制圧直後の値（制圧した軍の上限 × Config.luau の"
			.. " Kyoten 節の SeiatsuRate。今は 1 で上限いっぱい）になる（確認用）",
		function(id, gun)
			if type(id) ~= "string" or not find(id) then
				return `拠点 {tostring(id)} が出撃したステージに無い（出撃してから使う）`
			end
			if not Gun.isGun(gun) then
				error("軍は Mikatagun か Tekigun で指定する", 0)
			end
			if not KyotenService.seiatsuBy(id, gun :: Gun.Gun) then
				return `{id} はすでに {gun} の拠点`
			end
			return `{id} を {gun} に制圧させた（{labelOf(find(id) :: Entry)}）`
		end
	)
	DebugCommand.register(
		"WarpToKyoten",
		"<プレイヤー名> <拠点 ID>",
		"プレイヤーを拠点の中心へ移す（中にいる拠点を対象にする秘計の確認用）",
		function(name, id)
			local player = DebugCommand.findPlayer(name)
			local entry = if type(id) == "string" then find(id) else nil
			if not entry then
				return `拠点 {tostring(id)} が出撃したステージに無い（出撃してから使う）`
			end
			local character = player.Character
			if not character or not character:FindFirstChild("HumanoidRootPart") then
				return `{player.Name} のキャラクターがいない`
			end
			local center = entry.cframe.Position
			local y = Ground.heightAt(center.X, center.Z) or center.Y
			character:PivotTo(CFrame.new(center.X, y + 5, center.Z))
			return `{player.Name} を {entry.state.id} の中心へ移した`
		end
	)
	DebugCommand.register(
		"ShowLabelId",
		"<プレイヤー名> <true|false>",
		"その人の画面の名札（拠点と、落石地点・大火計地域）に、拠点 ID と地点 ID（R1・D1 など）を添えるかを切り替える（開発確認用）",
		function(name, value)
			local player = DebugCommand.findPlayer(name)
			local show = value == true or value == "true"
			player:SetAttribute(LabelSentaku.ID_ATTRIBUTE, if show then true else nil)
			if show then
				return `{player.Name} の名札に拠点 ID と地点 ID を添えた`
			end
			return `{player.Name} の名札から拠点 ID と地点 ID を外した`
		end
	)
	DebugCommand.register(
		"SetKoteiFuda",
		"<プレイヤー名> <true|false|compact|default>",
		"その人の画面で、中にいる拠点を画面の決まった位置の札（固定札）にも出すかを切り替える。compact は固定札を出し、どの画面でも省スペース版の形にする（置き場所は変えない）。default で Config.luau の LabelSentaku 節の KoteiFuda に戻す（確認用）",
		function(name, value)
			local player = DebugCommand.findPlayer(name)
			local override: (boolean | string)? = nil
			if value == true or value == "true" then
				override = true
			elseif value == false or value == "false" then
				override = false
			elseif value == LabelSentaku.KOTEI_COMPACT_VALUE then
				override = LabelSentaku.KOTEI_COMPACT_VALUE
			elseif value ~= "default" then
				error(`true・false・compact・default のどれかで指定する（{tostring(value)}）`, 0)
			end
			player:SetAttribute(LabelSentaku.KOTEI_ATTRIBUTE, override)
			if override == nil then
				local default = tostring(Config.LabelSentaku.KoteiFuda)
				return `{player.Name} の固定札を Config.luau の KoteiFuda（{default}）に戻した`
			end
			if override == LabelSentaku.KOTEI_COMPACT_VALUE then
				return `{player.Name} の画面の固定札を、どの画面でも省スペース版の形にした（置き場所は変えない）`
			end
			if override then
				return `{player.Name} の画面に固定札を出すようにした`
			end
			return `{player.Name} の画面の固定札を止めた（中にいる拠点はワールドの名札で出す）`
		end
	)
	DebugCommand.register(
		"ShowKyoten",
		"<true|false>",
		"拠点の範囲に軍の色の板を出すか、消すかを切り替える（板を出している間は、各自の画面に名前と耐久の名札を選んで出す）",
		function(value)
			showMarkers = value == true or value == "true"
			if showMarkers then
				showMarkerFolder()
				return `拠点 {#entries} 個の範囲を出した`
			end
			if stageBan then
				return "このステージは拠点の板を出すステージなので、拠点の範囲を残した（出撃している間は消さない）"
			end
			hideMarkerFolder()
			return "拠点の範囲を消した"
		end
	)
end

function KyotenService.start()
	local created = Instance.new("Folder")
	created.Name = KyotenService.FOLDER
	created.Parent = ReplicatedStorage
	folder = created

	StageService.started:Connect(onStarted)
	StageService.finished:Connect(clear)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			clear()
		end
	end)
	ButaiService.setSemekomiProvider(function(kyotenId: string, gun: Gun.Gun, position: Butai.Point): boolean
		local entry = find(kyotenId)
		return entry ~= nil and entry.state.gun ~= gun and contains(entry, position.x, position.z)
	end)
	ButaiService.heisuLost:Connect(onHeisuLost)
	EnemyService.gekiha:Connect(onGekiha)
	JoninService.defeated:Connect(onJoninDefeated)
	registerDebugCommands()

	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(Config.Kyoten.TickInterval)
			local now = os.clock()
			-- 1回の失敗で補充が止まらないよう、失敗は警告にして次の間隔で続ける
			local ok, err = pcall(tick, now - last)
			if not ok then
				warn(`KyotenService: 拠点の補充と減少を進められなかった: {err}`)
			end
			last = now
		end
	end)
end

return KyotenService
