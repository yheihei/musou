--!strict
-- 上忍と首領をデータで持つ。出撃したステージの配置から作り、上忍は率いる部隊の位置に合わせ、首領は本陣の中心に置く。
-- 型と体力の計算は ReplicatedStorage.Shared.Jonin、能力値は Config.luau の Stats 節にある。
-- 個体（モデル）の出し入れは JoninKotaiService が行う。体力はここに持つので、個体が消えて出直しても体力は残る。
--
-- - 出撃（StageService.started）で作り、決着とロビーのフェーズへの戻りで片付ける。配置の構成が無いステージでは作らない
-- - 敵軍の上忍と首領の体力は、出撃したときの人数（StartInfo.partySize）で上げる。途中で抜けても変えない
-- - 出撃したときの人数に応じて、加勢の上忍（#134。KaseiJonin.luau。汎用の敵軍の上忍）を配置の顔ぶれの後ろへ足す。
--   配置の上忍と同じ道で作り、途中で抜けても消さず、次の出撃で作り直す
-- - 上忍の位置は、部隊を進める間隔（Config.luau の Butai 節）ごとに率いる部隊の位置へ合わせる。
--   戦闘のフェーズで部隊が消えていたら、率いる部隊を外してその場に残す
-- - 首領は本陣の範囲にとどまる。setPosition で範囲の外の位置を渡されたら、範囲の縁へ寄せる（Hoshin.clampToRange）
-- - 首領の戻る位置は本陣の中心。setShuryoIchi で本陣の範囲の中の位置に差し替えられる（#134 の本陣の守備と首領を離す比較で
--   HonjinBunriService が使う）。個体が出ていなければデータの位置もすぐ移す。出撃し直すと外れる
-- - 被ダメージの受け口は damage の1つ。プレイヤーの攻撃（CombatService）も秘計（大火計・爆破罠）もここを通す。
--   与ダメージは威力を防御で軽減し、今の体力で切ったもの（Jonin.damageOf）。damaged で、個体に反応（吹き飛びなど）を始めさせる
-- - 体力が 0 になった上忍は倒れる。率いていた部隊は残し、士気だけ下げる（ButaiService.loseJonin）。
--   倒したプレイヤー（攻撃した人）がいれば、その人の撃破数に1を足す。defeated で、倒した人と一緒に知らせる（両軍、首領を含む）
-- - 体力が変わったら healthChanged、個体として出入りしたら kotaiChanged で知らせる（戦況の台詞の SenkyoSerifuService が受ける）
-- - 毒（酉花の奥義「毒手裏剣」。Config.luau の Poison 節）は、データの上で間隔ごとに体力を減らす。個体が消えても続く。
--   毒でのとどめは、毒を付けたプレイヤーの撃破に数える。毒の間にもう一度付けると、残りの時間を Duration に戻す。
--   与える回数は Duration を Interval で割った回数（8 秒・1 秒おきなら 8 回）で数える
-- - 個体として出ている上忍（setKotai）は、個体が位置を決める（JoninKotaiService が setPosition で写す）。
--   部隊への追従はしない。個体が戻る位置は homeOf（率いる部隊の位置、首領は本陣の中心、目的地を差し替えていればその目的地）
-- - 上忍の目的地は外から差し替えられる（overrideMokutekichi。秘計の挑発が使う）。差し替えている間は部隊に追従しない。
--   個体が出ていれば個体が目的地へ歩き、出ていなければデータの位置を上忍の歩く速さ（Stats 節の WalkSpeed）で、
--   部隊を進める間隔ごとに目的地へ進める。目的地から Config.luau の Jittaikaken 節の HomeRadius の距離で止める
-- - 持ち場に留める（setTomeru。#447。耐える段の番の間だけ守る将を留める。DankaiService が段の表の欄から渡す）は、同じ
--   差し替えの道で将を持ち場へ歩かせ、個体の追いかける範囲を持ち場から半径の円にする（tomeruOf を JoninKotaiService が
--   読む）。放すと、差し替えを外した時と同じに歩いて部隊へ戻る
-- - 差し替えを外したら（releaseMokutekichi）、いきなり部隊の位置へ移さず、率いる部隊へ歩いて戻る。
--   個体が出ていなければデータの位置を歩く速さで進め、部隊の位置から HomeRadius 以内に着いたら部隊への追従に戻す。
--   個体が出ていれば、部隊の位置から個体の追いかける範囲（Kata 節の ChaseRadius）の中に入ったら戻り終えたとみなす
-- - 交戦中の部隊どうしが両方とも上忍に率いられていれば、部隊を進める間隔ごとに上忍同士も戦わせる
--   （ReplicatedStorage.Shared.Kosen の joninStep。味方軍の上忍は士気の差がしきい値以上のときだけ削れる）。
--   目的地を差し替えている上忍と、部隊へ戻る途中の上忍は、部隊から離れているので戦わせない。
--   上忍ごとに攻撃を向ける相手の上忍を1人選び（最初の相手の上忍を先に、引けなければ交戦の相手すべてから。Kosen.joninNerai）、
--   片方向の攻撃を1回ずつ数える（Kosen.joninSenjoStep。#89）。2人の上忍が1人の上忍を同時に攻めてよく、攻められた上忍の攻撃は
--   自分が選んだ1人へだけ向く。最後の間隔に攻撃した相手と攻撃してきた上忍は窓口の DumpJonin の joninAite・joninKogekisha。
--   攻撃される将の体が出ている間は、その組をデータの上で数えない（#650。見えている将の体力は型が当たった時だけ減る。
--   Kosen.joninDataNerai）
-- - 部隊を進める間隔ごとに、上忍と首領が自分の軍の支配エリアの中かを確かめ、中なら攻撃と防御を上げる（Jonin.setShihaiArea）。
--   中かどうかは ShihaiAreaService が setShihaiAreaProvider で渡す関数で引き、関数が無ければ外とみなす
-- - 同じ間隔に、自軍の兵站切断の区域の中かも確かめ、体力以外の4つを下げる（Jonin.setHeitanSetsudan。#101 の PM判断 2026-11-04 20:49。
--   ShihaiAreaService が setHeitanSetsudanProvider で渡す関数で引く。倒れた上忍は外にいるものとする）
-- - 秘計の効果（鬼神化など）の補正は、各秘計の処理が setHikeiHosei で足し外しする
-- - 上忍と首領ごとに ReplicatedStorage.Jonin の下へキャラクター ID の名前で Configuration を置き、Attribute で
--   位置（Position。Vector2 の X と Y にワールドの X と Z）・体力（Health・MaxHealth）・軍（Gun）・
--   率いる部隊（Butai）・首領か（Shuryo）・名前（DisplayName）・個体として出ているか（Kotai）をクライアントへ複製する
-- - 上忍と首領でない将（付いてくる人物。TsuijuService）も、同じフォルダへ同じ形の Attribute で載せる（noseru・orosu。#216 の
--   PM判断 2026-12-01「味方の将と同じ決まりでミニマップに出す。人物専用の描き方を足さず、将の入口に人物を通す」）。
--   クライアントは上忍と見分けず、ミニマップの丸と頭文字・縁・詳細の2段の候補を同じ決まりで出す。載せられるのは出撃から
--   片付け（決着・ロビーへの戻り）までで、片付けでは上忍と首領と一緒に消える。同じ ID の上忍か首領（着く前も）がいる出撃では
--   載せない（伊賀1 の敵首領のアトザ）。データ（joninList）には入れないので、交戦・軍団・方針の判断には加わらない
-- - 将の軍を引く入口は gunOf の 1 つ（台詞の話者の名前の色。SerifuService）。上忍と首領はその軍、上忍と首領でない将は
--   登録した軍（setHitoGun。出番の前でまだ載せていない人物も、出撃から登録する）。順は Jonin.gunJunOf
-- - 部隊を失った上忍（#102）は、HoshinService が決めた拠点へ、つながりの道に沿って歩く（walkToKyoten。瞬間移動しない）。
--   個体が出ていなければデータの位置を上忍の歩く速さで経由点に沿って進める。出ていれば、戻る位置（homeOf）を次の経由点へ
--   向けて KIKAN_LEAD 先の点にして個体に歩かせ（追いかける範囲を個体のそばに保つ）、経由点に 0.5 秒で歩く距離まで近づいたら
--   次の経由点へ移る。着いたら、着いた拠点を最後に着いた拠点にしてその場にとどまる（合流先なら理由を Bobi にする）。
--   目的地を差し替えている間（挑発）は歩くのを止め、外れたら次の判断で選び直す
-- - 部隊を失った上忍だけ、Attribute で動き（Jotai。合流先へ歩いている間は Gouryu、着いて防備している間は Bobi、
--   挑発で誘い出されている間は Chohatsu、単騎（#181）の動きは理由のコード（Koryaku・Geigeki・Kyuen など）、その場で待つ間は Taiki。
--   ButaiJotai.joninJotaiCodeOf）・理由（Riyu。Hoshin.luau の JoninRiyu のコード）・
--   合流先の拠点の名前（Ikisaki。歩いている間と防備している間。単騎の迎え撃ちは相手の部隊の名前）を複製する（#119 の
--   ButaiJotai.joninShosaiOf が読む）。
--   部隊を率いる上忍・首領・倒れた上忍には付けない
-- - 個体が出ていない上忍のデータの位置を歩かせるとき（挑発の目的地へ・部隊へ戻る・部隊を失って拠点へ）は、
--   MichiShohekiService.aruku で歩かせる。道の障壁（#129）を置いている間は、個体と同じ次の点（nextPoint）をたどって壁を
--   回り込み、範囲の外を横切らず、自分の軍を止める落石の岩の手前で止まる（2026-10-21 22:20 の PM判断。見ていない間だけ道を
--   無視しない）。置いていなければまっすぐ歩き、自分の軍を止める落石の岩の手前で止まる（迂回路は探さない。#114 の PM判断
--   2026-10-27 11:46 の4「道の障壁なしでも実体化していない将が岩を抜ける件は、画面内外で岩の移動遮断を揃える」）。
--   部隊を失った上忍の個体の戻る位置（KIKAN_LEAD 先の点）も、同じ歩き方で次の経由点へ向けて求める
-- - 部隊への追従で位置を写すのは、前の間隔に写した位置のまま（部隊と一緒に動いていた）か、部隊の位置との間に壁が無いときだけ。
--   個体が消えた直後などで離れていて、間に壁があれば、写さずに部隊へ戻る途中にして、通れる道筋を歩いて戻らせる
--   （位置を写して壁を越えない）。自分の軍を止める落石の岩の並びも、壁と同じく写さずに歩かせる（道の障壁を置いていなくても。
--   #114。前は障壁が無いと岩を見ず、岩の向こうの部隊の位置へ1回の間隔で写っていた）
-- - 自分の軍を止める落石の岩（#114 で試合の終わりまで残る）は、データの歩きも個体の歩きも、岩の並びを道筋から除いた迂回路で
--   回る（相手の拠点は通り抜けない。迂回路があれば同じ部隊へ戻る。道の障壁を置いていなければ迂回路は探さず、まっすぐの線分が
--   岩にかかれば行けないとする）。迂回路も無ければ、部隊は率いたまま「部隊へ戻る道を切られた
--   上忍」（kirihanashi）にして、部隊を失った上忍と同じ合流先の判断（HoshinService）で、今いる側から行ける自分の軍の拠点へ歩き、
--   着いたら防備する。行ける安全な拠点が無ければ、その場で防備する（個体の戻る位置もそこ）。部隊の位置へ行けるか（tsujiru）は
--   部隊を進める間隔ごとに確かめ、岩が消える・拠点を取り返す・部隊が来るなどで行けるようになったら部隊へ戻る（#129 の PM判断
--   2026-10-22 09:45「永続落石を『消えるまで待つ』帰還にしない」。壁抜け・瞬間移動・岩の自動消去はしない）。
--   個体が出ている間も、部隊の位置から HomeRadius より離れていて行けなければ同じにする（近くと遠くで同じ決まり）。
--   切られている間は、部隊から離れているので上忍同士の戦いに加わらない
-- - 窓口の DumpJoninAruki で、上忍ごとのデータの歩き（動き・位置・範囲の中か・行き先・次の点・残りの経由点・最近の位置）と、
--   個体が出ていない間に位置が壁を越えた回数（kabegoshi）と、自分の軍を止める落石の岩の並びを越えた回数（iwagoshi）を見る
-- - 軍団の帳簿を使うステージ（#181。2026-10-21 20:14 の PM判断で全ステージ）では、GundanService が倒れた上忍を再起先の
--   拠点に戻し（saiki。体力は上限に割合を掛けた値（Config.luau の Gundan 節の SaikiHealth。今は 1 で上限いっぱい）で、
--   部隊を失った上忍としてその拠点にとどまる）、再編で作った部隊を率いさせる（setButai）。首領は戻さない。
--   再起は撃破に数えない（defeated は体力が 0 になったときだけ出す）
-- - 単騎（#181 の PM判断 2026-10-22 18:42「兵力が尽きた生存将は戦い続ける」）。部隊を率いない上忍のうち、GundanService が
--   setTanki で渡した上忍（Zoen は率いる部隊を失ったが予備兵か合流中の増援があり、補充へ帰らずに今の方針で進軍・交戦を続け、
--   増援の合流を受ける上忍（#181 の PM判断 2026-10-23 00:38）、Totsugeki は率いる兵も予備兵も無く到達できる相手へ進んで戦う上忍、
--   Toppa は旧仕様の、予備兵はあるが帰る道が無く、帰り道を開くために戦う上忍（今は渡されない））は、部隊を進める間隔ごとに、交戦の距離（Kosen 節の StartDistance）に入った一番近い相手の部隊か、
--   同じく単騎の相手の上忍と、今の体力・攻撃・防御のまま戦う（計算は ReplicatedStorage.Shared.Tanki と TankiSenjo。上忍同士は
--   片方向の攻撃を1回ずつ数え（Kosen.joninSenjoStep）、部隊と戦っている上忍も相手の単騎の上忍に攻められ、攻められた上忍は選んだ
--   相手と戦い続けて反撃しない。#102 の PM判断 2026-10-28 09:45 の4。攻撃してきた上忍は窓口の DumpJonin の tankiKogekisha）。
--   間を落石の岩が隔てる相手とは戦わず、戦っていた相手との間に岩が来たら次の間隔で戦うのをやめる（#114 の PM判断 2026-10-24 15:45）。
--   道の障壁を置いている間は、間を壁が隔てる相手とも戦わない（#114 の PM判断 2026-10-27 15:48。追う伏兵部隊と壁越しに削り合わない。
--   見方は伏兵の判定と同じ。隔てて選ばなかった相手は窓口の DumpJonin の tankiSaegirare）。部隊が上忍を削る力は、部隊の兵のうち
--   ほかの相手と個体どうしで斬り合う個体戦の担当（ButaiService.kirikomiOf）を除いて求める（#102 の PM判断 2026-10-28 13:45。
--   伏兵の追撃の加勢も同じ。除いた数は窓口の DumpJonin の tankiKirikomi と DumpFukuhei の kogeki の kirikomi）。
--   部隊の兵は changeHeisu で減らし（拠点の耐久と軍団の帳簿の損耗も今までどおり数える）、上忍の体力は setHealth で減らす
--   （0 なら倒れて、帳簿が退場か再起待ちを決める。兵も体力も足さない）。上忍の士気は軍全体の士気（ShikiService が
--   setShikiProvider で渡す）。戦っている間はデータの歩きを止め（交戦中の部隊と同じ）、相手が倒れるか離れたら歩き直す。
--   個体として出ている間も、データの上で戦う（#102・#181。敵軍の個体はプレイヤーしか狙わないので、任せると相手の部隊と誰とも
--   戦わなかった）。個体が実際に戦う間（JoninKotaiService が setKotaiNerai で書く。型で狙う相手を持つか、相手の軍の下忍の
--   個体に斬りかかられている。#102 の PM判断 2026-10-23 13:45）だけは個体の戦いに任せ、データの上では戦わない（二重に戦わない。
--   判定は Tanki.fightsInData。両軍同じ）。見えている所では、上忍の個体の型と下忍の個体の斬りが互いに当たる（semeDamageOf）。
--   データの上で戦う間の個体の見た目（相手へ近づいて型のモーションを振る）は JoninKotaiService が tankiAiteIchiOf で決める。
--   挑発で誘い出されている間・倒れた上忍・首領・部隊を率いる上忍は単騎で戦わない。行き先は HoshinService が決める
--   撤退か突破で行き先へ歩く単騎の上忍（#102 の PM判断 2026-10-28 09:45 の2）が戦いから離れた相手（HoshinService が
--   setTankiRidatsu で渡す。元の攻め先の中か進む向きの後ろの相手）とは、どちらからも戦う相手に選ばない（Hoshin.hanareteiru）。
--   今の相手が離れた相手なら次の間隔で戦うのをやめ、データの歩きを始める。進む向きの前の相手（帰り道を塞ぐ相手）とは戦う
-- - 伏兵の追撃（#113 の PM判断 2026-10-24 00:40「敵将が単騎・兵0でも本人へ接近して攻撃する」）。奇襲のきっかけの敵将を追う伏兵部隊
--   （FukuheiService が setTsuigeki で渡す）は、部隊を率いない将（首領は除く）の本人が交戦の距離（Kosen 節の StartDistance）の内に
--   いれば、部隊を進める間隔ごとに将をデータの上で攻める。将が戦う相手にその伏兵部隊を選んでいれば単騎の戦い（Tanki.step）のまま、
--   ほかの相手を選んでいれば加勢として将の体力だけを削る（Tanki.kaseiDamage。将の攻撃は選んだ相手へだけ向く）。単騎の様子を
--   渡されていない将も削る。個体が実際に戦っている将（kotaiNerai）は、個体の戦い（伏兵部隊の下忍の個体も単騎の上忍の個体へ
--   斬りかかる）に任せ、データの上では削らない（二重に戦わない）。伏兵部隊と将の本人の間を落石の岩か道の障壁の壁が隔てる間は、
--   交戦の距離の内でも削らず、隔てが無くなった次の間隔から今までどおり削る（#114 の PM判断 2026-10-24 15:45・2026-10-27 15:48。
--   Tanki.tsuigekiSemeOf。見方は伏兵の奇襲・追撃の交戦の判定と同じ岩と壁。範囲・ダメージ・追う将の選び方・15 秒の期限は変えない）。
--   最後の間隔に攻めた将（隔てて攻めなかったなら隔てたもの saegirare）は窓口の DumpFukuhei で見る
-- - 伏兵の奇襲のきっかけの敵将の隙（#113 の PM判断 2026-10-24 本人プレイFB「発動時点から30秒間、攻撃せず、その場の近くで極めて
--   ゆっくり後ずさる」。対象・秒・後ずさりの計算は ReplicatedStorage.Shared.Atozusari、値は Config.luau の Fukuhei 節の Atozusari*）。
--   FukuheiService が startAtozusari で始めた将（上忍と首領）は、隙の間、データの上で攻撃しない。部隊の交戦の上忍同士の戦いでは
--   隙の将が攻撃を向ける組を外し（Atozusari.neraiOf）、単騎の戦いでは相手の部隊・上忍を削らない（Atozusari.tankiStep・neraiOf）。
--   ほかの将と部隊からは今までどおり削られる（受けたダメージは記録の hidan）。率いる部隊と周りの兵は止めない。個体が出ていない間は、
--   部隊への追従・挑発の目的地・拠点への歩きを止め、データの位置を伏兵部隊から離れる向きへ後ずさらせる（Atozusari.ippo。一歩ごとに
--   道の障壁の壁と通れる範囲の外・自分の軍を止める落石の岩の並び・首領は本陣の範囲の外を確かめ、通れなければその場で止まる。
--   回り込まない）。個体が出ていれば、JoninKotaiService が個体を同じ決まりで後ずさらせる（atozusariKotai。後ずさった距離は実際に動いた分で数える）。隙は AtozusariTime 秒で
--   終え（追撃の終わりや伏兵の減りでは短くしない）、通常の判断へ戻す（部隊を率いる上忍は部隊へ歩いて戻り、部隊を失った上忍は
--   後ずさった位置にとどまる）。倒れたら（撃破・一時退避・撤退）その場で終え、出撃・決着・ロビーへの戻りで消す。隙の間の将と
--   終えた理由は窓口の DumpJonin の atozusari・atozusariOwari で見る

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Atozusari = require(ReplicatedStorage.Shared.Atozusari)
local Butai = require(ReplicatedStorage.Shared.Butai)
local ButaiJotai = require(ReplicatedStorage.Shared.ButaiJotai)
local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local Hoshin = require(ReplicatedStorage.Shared.Hoshin)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local JoninHidame = require(ReplicatedStorage.Shared.JoninHidame)
local KaseiJonin = require(ReplicatedStorage.Shared.KaseiJonin)
local Kosen = require(ReplicatedStorage.Shared.Kosen)
local Moji = require(ReplicatedStorage.Shared.Moji)
local Enkei = require(ReplicatedStorage.Shared.Enkei)
local Kotaisen = require(ReplicatedStorage.Shared.Kotaisen)
local Rakuseki = require(ReplicatedStorage.Shared.Rakuseki)
local Shiki = require(ReplicatedStorage.Shared.Shiki)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Tanki = require(ReplicatedStorage.Shared.Tanki)
local TankiSenjo = require(ReplicatedStorage.Shared.TankiSenjo)
local Tsuiju = require(ReplicatedStorage.Shared.Tsuiju)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local SentoTomari = require(script.Parent.Parent.SentoTomari)
local ButaiService = require(script.Parent.ButaiService)
local HaichiService = require(script.Parent.HaichiService)
local MichiShohekiService = require(script.Parent.MichiShohekiService)
local PlayerService = require(script.Parent.PlayerService)
local StageService = require(script.Parent.StageService)

-- 攻撃を当てたときの反応の中身（個体が吹き飛ぶ向きと強さ）。Combat/Hanno の Hit と同じ形
export type Hit = {
	reaction: Config.Reaction,
	-- 攻撃元の位置
	origin: Vector3,
	-- 技の吹き飛ばす強さ（Config.luau の HitDef の Knockback）
	force: number,
	-- 踏ん張る間を貫いてのけぞらせるか（Config.luau の HitDef の Tsuranuku。#108）
	tsuranuku: boolean?,
	-- 無双の最終段か（Config.luau の HitDef の Futtobi。#108）
	futtobi: boolean?,
	-- 吹き飛ぶ向き（Config.luau の HitDef の MaeHe。#623）。省くと攻撃元から離れる向き
	muki: Vector3?,
	-- 届いたときに個体が飛んでいる・倒れている・起き上がる間なら、反応を足さずダメージだけにするか（下忍の体の斬り。#99 の
	-- PM判断 2026-10-28。damaged は遅れて届くので、当てた時でなく届いた時の個体の状態で決める）
	dakeIfBusy: boolean?,
	-- 当たりの種類（Attack・ChargeKogeki・GuardCounter・Ougi・Hikei）。敵のガードで防げるかを決める（Config.luau の TekiGuard 節の Fusegu。#108）。
	-- 省くと防がない
	kogeki: string?,
	-- 防御で軽くした後の量に掛ける倍率（遠くの飛び道具の当たり。Enkei.baiAt。#569）。省くと 1
	songaiBai: number?,
}

-- 毒の中身
type Poison = {
	-- 毒を付けたプレイヤー
	attacker: Player?,
	-- 次に毒のダメージを与える時刻（os.clock）
	nextTick: number,
	-- 残りの毒のダメージの回数
	ticks: number,
}

local JoninService = {}

-- 上忍と首領でない将（付いてくる人物）を、上忍と同じ形で載せるときの様子（noseru。#216）
export type Noseru = {
	displayName: string,
	gun: Gun.Gun,
	position: Jonin.Point,
	health: number,
	maxHealth: number,
	-- 率いている部隊の ID（無ければ nil）
	butai: string?,
}

-- 上忍と首領の Attribute を置くフォルダ（ReplicatedStorage の下）の名前
JoninService.FOLDER = "Jonin"

-- 出撃したステージの上忍と首領（配置の構成の順）
local joninList: { Jonin.Jonin } = {}
local folder: Folder
-- 首領のキャラクター ID から引く、とどまる本陣の範囲（目印のパーツの中心・向き・大きさ）。doko は、同行する首領の動く範囲か
-- （setDoko が本陣の範囲と差し替える。#159）
local honjinRangeOf: { [string]: { cframe: CFrame, size: Vector3, doko: boolean? } } = {}
-- 途中で着く将（Stages.luau の tochaku）で、まだ戦場に着いていないもの（#184）。着くまで joninList に入れない
type TochakuMachi = {
	entry: Jonin.Entry,
	position: Jonin.Point,
	partySize: number,
	range: { cframe: CFrame, size: Vector3 },
}
local tochakuMachi: { [string]: TochakuMachi } = {}
-- 首領のキャラクター ID から引く、戻る位置の差し替え（setShuryoIchi。無ければ本陣の中心）
local shuryoIchiOf: { [string]: Jonin.Point } = {}
-- 個体として出ている上忍と首領のキャラクター ID
local kotaiOf: { [string]: boolean } = {}
-- キャラクター ID から引く、毒の中身
local poisonOf: { [string]: Poison } = {}
-- 将の ID から引く、理由ごとの無敵が切れる時刻（os.clock。#310。ReplicatedStorage.Shared.Muteki の Jotai）。どれか 1 つでも
-- 残っていれば無敵。無双の判定の終わりまで（#108）と、倒せない強敵の倒せない間（#249）
local mutekiMade: { [string]: { [string]: number } } = {}
-- 上忍と首領でない将（付いてくる人物）を載せられる間か（出撃から片付けまで）と、載せているキャラクター ID（noseru。#216）
-- gun は、上忍と首領でない将の登録した軍（setHitoGun。載せる前の出番の前の人物も持つ。台詞の話者の名前の色）
local nose = { dekiru = false, id = {} :: { [string]: boolean }, gun = {} :: { [string]: Gun.Gun } }
-- キャラクター ID から引く、差し替えた目的地を返す関数（秘計の挑発で誘い出された上忍など）
local overrideOf: { [string]: () -> Jonin.Point? } = {}
-- 目的地を差し替えていても、上忍同士の戦いに加わる上忍（窮地で囲まれた将。#562。overrideMokutekichi の tatakau）
local tatakauOf: { [string]: boolean } = {}
-- 差し替えを外した後、率いる部隊へ歩いて戻る途中の上忍のキャラクター ID
local returningOf: { [string]: boolean } = {}
-- 持ち場に留めている将（#447。setTomeru）のキャラクター ID から引く、持ち場・動いてよい半径と、目的地の差し替えに渡した関数
-- （差し替えがほかの口で書き換えられた・倒れて外れたら、留めていないとみなす。tomeruOf）
-- utsushiMachi は、留め始めてから番の始めに持ち場へ移すかをまだ決めていないか（#447 の PM判断 2026-12-09 13:09。体が出ていれば
-- JoninKotaiService が決めて tomeruUtsushiSumi で下ろす）
local tomeruIchiOf: {
	[string]: { x: number, z: number, hankei: number, saki: () -> Jonin.Point?, utsushiMachi: boolean },
} =
	{}
-- 留めた将の記録（#447。番の始めに移した Utsushi・差し替えを取り返した Torikaeshi・持ち場の外へ出た Deta とその時の様子。
-- JoninKotaiService が書く）。新しく留め始めるたびに作り直し、放した後も次に留めるまで残す（窓口の DumpDankai・DumpJoninAruki）
local tomeruKirokuOf: { [string]: { { [string]: any } } } = {}
-- 部隊を失った上忍のキャラクター ID から引く、とどまる位置（部隊を失ったときの位置か、歩いて着いた位置。個体が戻る位置）
local strandedAt: { [string]: Jonin.Point } = {}
-- 部隊を失った上忍の個体を歩かせるとき、戻る位置を個体の今の位置から次の経由点へ向けてこの距離（スタッド）先に置く。
-- 経由点が遠くても、個体が追いかける範囲（Kata 節の ChaseRadius）を個体のそばに保つ（Kata 節の AggroRange より短くする）
local KIKAN_LEAD = 20
-- 部隊を失った上忍が歩いている道筋。次に着く拠点と、残りの経由点（最後が拠点の中の着く位置）と、合流先の拠点
type Kikan = {
	kyoten: string,
	points: { Jonin.Point },
	target: string?,
}
local kikanOf: { [string]: Kikan } = {}
-- 部隊を失った上忍が最後に着いた拠点（部隊を失ったときは、部隊が最後に着いた拠点）
local joninKyotenOf: { [string]: string } = {}
-- 率いる部隊が最後に着いた拠点（部隊を失ったときに、上忍の最後に着いた拠点にする）
local butaiKyotenOf: { [string]: string } = {}
-- 部隊を失った上忍の理由と、合流先の拠点の名前（HoshinService が setKikanRiyu で渡す）
local kikanRiyuOf: { [string]: string } = {}
local kikanIkisakiOf: { [string]: string } = {}
-- 部隊への追従で、前の間隔に上忍へ写した部隊の位置（上忍の位置がこのままなら、部隊と一緒に動いている）
local doukiOf: { [string]: Jonin.Point } = {}
-- 部隊を率いているが、部隊へ戻る道を自分の軍を止める落石の岩に切られ、迂回路も無い上忍のキャラクター ID から引く、
-- とどまる位置（切られた位置か、ほかの拠点へ歩いて着いた位置。個体が戻る位置。#129 の PM判断 2026-10-22 09:45）
local kirihanashiOf: { [string]: Jonin.Point } = {}
-- 窓口の DumpJoninAruki の記録。個体が出ていない間のデータの位置の動き（最近の ARUKI_KIROKU_MAX 回）と、
-- その間に位置が壁を越えた回数と最後の記録
type ArukiKiroku = { byo: number, ugoki: string, x: number, z: number }
type KabegoshiKiroku = { byo: number, ugoki: string, from: { number }, to: { number } }
local ARUKI_KIROKU_MAX = 5
local arukiOf: { [string]: { ArukiKiroku } } = {}
local kabegoshiOf: { [string]: number } = {}
local kabegoshiReiOf: { [string]: KabegoshiKiroku } = {}
-- 個体が出ていない間に、データの位置が自分の軍を止める落石の岩の並びを越えた回数と最後の記録（窓口の DumpJoninAruki）
local iwagoshiOf: { [string]: number } = {}
local iwagoshiReiOf: { [string]: KabegoshiKiroku } = {}
-- 出撃した時刻（os.clock。記録の秒に使う）
local startedAt = os.clock()
-- 受けたダメージの、当てた側ごとの集計（確認用。窓口 DumpJoninHidame。#197）。キャラクター ID から引く。hajime は記録を
-- 始めた時刻（出撃した時と、窓口の reset の時）。体力の減り方は変えない
local hidame = { hajime = os.clock(), kiroku = {} :: { [string]: JoninHidame.Kiroku } }
-- 単騎で戦う上忍のキャラクター ID から引く、単騎の様子（GundanService が setTanki で渡す。Zoen・Totsugeki・Toppa）
local tankiOf: { [string]: string } = {}
-- 単騎で戦っている相手（部隊 ID か、単騎の上忍のキャラクター ID）と、部隊に与える損害の端数（相手が替わったら 0 から）
type TankiAite = TankiSenjo.Kiroku
local tankiAiteOf: { [string]: TankiAite } = {}
-- 単騎で戦う上忍のキャラクター ID から引く、最後の間隔に片方向に攻撃してきた相手の軍の単騎の上忍（並びの順。互いに選び合った
-- 相手も入る。窓口の DumpJonin の tankiKogekisha。#102 の PM判断 2026-10-28 09:45 の4）。間隔ごとに数え直す
local tankiKogekishaOf: { [string]: { string } } = {}
-- 単騎で戦う上忍のキャラクター ID から引く、最後の間隔に交戦の距離の内にいたのに、落石の岩か道の障壁の壁に隔てられて戦う相手に
-- 選ばなかった相手（Tanki.aiteOf の2つ目の値。窓口の DumpJonin の tankiSaegirare。#114 の PM判断 2026-10-27 15:48）。間隔ごとに数え直す
local tankiSaegirareOf: { [string]: { Tanki.Saegirare } } = {}
-- 単騎で部隊と戦う上忍のキャラクター ID から引く、最後の間隔に部隊の押す力のうち自分へ向いた割合（部隊がほかの部隊と交戦しているか、
-- ほかの単騎の上忍・加勢する将も削っているとき。1 なら入らない。窓口の DumpJonin の tankiWariai。#102 の PM判断 2026-10-28 11:45）。
-- 間隔ごとに数え直す
local tankiWariaiOf: { [string]: number } = {}
-- 単騎で部隊と戦う上忍のキャラクター ID から引く、最後の間隔に部隊が上忍を削る力から除いた個体戦の担当の兵の数（ほかの相手と
-- 個体どうしで斬り合う兵。0 なら入らない。窓口の DumpJonin の tankiKirikomi。#102 の PM判断 2026-10-28 13:45）。間隔ごとに数え直す
local tankiKirikomiOf: { [string]: number } = {}
-- 個体として出ている上忍と首領のうち、個体が実際に戦っている（型で狙う相手を持つか、相手の軍の下忍の個体に斬りかかられている）
-- 上忍のキャラクター ID（JoninKotaiService が setKotaiNerai で書く）。単騎の上忍は、この間だけデータの上で戦わない
local kotaiNeraiOf: { [string]: boolean } = {}
-- 部隊の交戦で、最後の間隔に上忍同士の戦いで攻撃した相手の上忍のキャラクター ID（窓口の DumpJonin の joninAite）と、攻撃してきた
-- 上忍のキャラクター ID（joninKogekisha。攻撃してきた順）。間隔ごとに数え直す
local joninAiteOf: { [string]: string } = {}
local joninKogekishaOf: { [string]: { string } } = {}
-- 単騎の上忍の士気に使う、軍全体の士気を引く関数（ShikiService が渡す。無ければ、ステージと軍の開始時の値）
local shikiProvider: ((gun: Gun.Gun) -> number)? = nil
-- 伏兵部隊 ID から引く、追っている敵将のキャラクター ID（FukuheiService が setTsuigeki で渡す。#113 の PM判断 2026-10-24 00:40）
local tsuigekiOf: { [string]: string } = {}
-- 伏兵部隊 ID から引く、最後の間隔にデータの上で攻めた将と、加勢か（将が選んだ相手でなく、片方向に削った）と、加勢で削った体力
-- （将が選んだ相手として互いに戦ったなら nil。その減りは単騎の戦いの中）。交戦の距離の内なのに落石の岩か道の障壁の壁に隔てられて
-- 攻めなかったなら、隔てたもの saegirare（Iwa・Kabe。kasei は false、damage は nil。#114 の PM判断 2026-10-27 15:48）。加勢で、
-- 伏兵部隊の兵のうち個体戦の担当を押す力から除いたなら、その数 kirikomi（#102 の PM判断 2026-10-28 13:45）
export type TsuigekiKogeki = {
	jonin: string,
	kasei: boolean,
	damage: number?,
	saegirare: Tanki.Saegiri?,
	kirikomi: number?,
}
local tsuigekiKogekiOf: { [string]: TsuigekiKogeki } = {}
-- キャラクター ID から引く、伏兵の奇襲のきっかけの敵将の隙（#113 の PM判断 2026-10-24 本人プレイFB。startAtozusari で始める）と、
-- 最後に終えた隙の記録（窓口の DumpJonin の atozusariOwari）。riyu は Jikan 秒が過ぎた・Gekiha 倒れた・Madoguchi 窓口で外した。
-- at は終えた時刻（os.clock）、fukuhei はきっかけの伏兵部隊（同じ理由の古い記録と新しい記録を見分ける）
type AtozusariOwari = {
	riyu: string,
	byo: number,
	aruita: number,
	tomatta: boolean?,
	hidan: number,
	fukuhei: string,
	at: number,
}
local atozusariOf: { [string]: Atozusari.Jotai } = {}
local atozusariOwariOf: { [string]: AtozusariOwari } = {}
-- 撤退か突破で行き先へ歩く単騎の上忍のキャラクター ID から引く、戦いから離れた相手と期限（HoshinService が setTankiRidatsu で渡す。
-- #102 の PM判断 2026-10-28 09:45 の2。Hoshin.hanareteiru で見る）
local tankiRidatsuOf: { [string]: Hoshin.TankiRidatsu } = {}

-- 当たりを受けた個体が構えで防ぐかを返す関数（JoninKotaiService が渡す。防いだときの音と押し戻しもそちらが出す。#108）
local guardProvider: ((id: string, hit: Hit, attacker: Player?) -> boolean)? = nil

-- 軍と位置を受け、その軍の支配エリアの中かを返す関数（ShihaiAreaService が渡す）
local shihaiAreaProvider: ((gun: Gun.Gun, position: Jonin.Point) -> boolean)? = nil
-- 軍と位置を受け、その軍の兵站切断の区域かを返す関数（ShihaiAreaService が渡す。#101）
local heitanSetsudanProvider: ((gun: Gun.Gun, position: Jonin.Point) -> boolean)? = nil

local defeatedEvent = Instance.new("BindableEvent")
-- 上忍か首領が倒れたときに、そのキャラクター ID と、倒したプレイヤー（いなければ nil）で発火する。両軍、首領も含む
JoninService.defeated = defeatedEvent.Event
local damagedEvent = Instance.new("BindableEvent")
-- damage でダメージを与えたときに、キャラクター ID・与えたダメージ（今の体力で切った、実際に減った体力）・反応の中身（Hit。無ければ nil）・
-- 攻撃したプレイヤー（いなければ nil）で発火する
JoninService.damaged = damagedEvent.Event
local healthChangedEvent = Instance.new("BindableEvent")
-- 体力が変わったときに（setHealth。攻撃・秘計・毒・窓口を含む）、キャラクター ID・変わる前の体力・変わった後の体力・
-- 体力の上限で発火する。倒れたときは defeated より先に発火する
JoninService.healthChanged = healthChangedEvent.Event
local kotaiChangedEvent = Instance.new("BindableEvent")
-- 個体として姿を現したとき（true）と、消えたとき（false）に、キャラクター ID と出ているかで発火する
JoninService.kotaiChanged = kotaiChangedEvent.Event

local function find(id: string): Jonin.Jonin?
	for _, jonin in joninList do
		if jonin.id == id then
			return jonin
		end
	end
	return nil
end

function JoninService.get(id: string): Jonin.Jonin?
	return find(id)
end

-- 出撃したステージの上忍と首領の一覧（表は写し。上忍の表はそのもの）
function JoninService.list(): { Jonin.Jonin }
	return table.clone(joninList)
end

-- 戦場に出た敵将（敵軍の上忍と首領）の数。倒れた将も数える。まだ着いていない将と、討ち取れずに幻として消えた将（kieta）と、
-- 最後まで倒せない強敵（taosenai。#657）は数えない。出撃の評価（Hyoka.luau。#636）が、討ち取った数と比べる
function JoninService.tekishoKazu(): number
	local kazu = 0
	for _, jonin in joninList do
		if jonin.gun == "Tekigun" and not JoninService.kieta[jonin.id] and not JoninService.taosenai[jonin.id] then
			kazu += 1
		end
	end
	return kazu
end

-- 将 id の様子を置く Configuration（無ければ作る）に、クライアントが将を描くのに読む Attribute を書く。上忍と首領（publish）も、
-- 上忍と首領でない将（noseru）も、ここを通る（形を 1 つにする。#216）
local function kakuSho(
	id: string,
	displayName: string,
	gun: Gun.Gun,
	shuryo: boolean,
	butai: string?,
	position: Jonin.Point,
	health: number,
	maxHealth: number
): Instance
	local state = folder:FindFirstChild(id)
	if not state then
		local created = Instance.new("Configuration")
		created.Name = id
		created.Parent = folder
		state = created
	end
	local instance = state :: Instance
	instance:SetAttribute("DisplayName", displayName)
	instance:SetAttribute("Gun", gun)
	instance:SetAttribute("Shuryo", shuryo)
	instance:SetAttribute("Butai", butai)
	instance:SetAttribute("Position", Vector2.new(position.x, position.z))
	instance:SetAttribute("Health", health)
	instance:SetAttribute("MaxHealth", maxHealth)
	return instance
end

-- 上忍と首領でない将 id（付いてくる人物。TsuijuService）を、上忍と同じ形で載せる（#216）。載せたか。出撃から片付けまでの
-- 間だけ載せられ、同じ ID の上忍か首領（着く前も）がいる出撃では載せない（書き手を 1 つにする）。呼ぶたびに今の様子で書き直す
function JoninService.noseru(id: string, sho: Noseru): boolean
	if not nose.dekiru or find(id) or tochakuMachi[id] or JoninService.hanareta[id] then
		return false
	end
	nose.id[id] = true
	nose.gun[id] = sho.gun
	kakuSho(id, sho.displayName, sho.gun, false, sho.butai, sho.position, sho.health, sho.maxHealth)
	return true
end

-- noseru で載せた将 id を外す（載せていなければ何もしない）
function JoninService.orosu(id: string)
	if not nose.id[id] then
		return
	end
	nose.id[id] = nil
	local state = folder:FindFirstChild(id)
	if state and not find(id) then
		state:Destroy()
	end
end

-- 上忍と首領でない将 id（付いてくる人物）の軍を登録する（#216）。ミニマップへ載せる（noseru）前の、出番の前の人物も
-- 出撃から登録しておく（付いた直後の台詞の名前に軍の色が付く）。登録できるのは noseru と同じく出撃から片付けまでで、
-- 片付けで上忍と首領のデータと一緒に消える。登録したか
function JoninService.setHitoGun(id: string, gun: Gun.Gun): boolean
	if not nose.dekiru then
		return false
	end
	nose.gun[id] = gun
	return true
end

-- 将 id の軍（台詞の話者の名前の色。SerifuService）。戦場の上忍と首領はその軍、上忍と首領でない将（付いてくる人物）は
-- 登録した軍。player は、id がプレイヤーの使っているキャラクターならその軍（どちらでもないときに使う）。順は Jonin.gunJunOf。
-- 同じ ID の上忍か首領がいる出撃（着く前も）では、人物の登録を読まない（伊賀1 の敵首領のアトザは敵軍のまま）
function JoninService.gunOf(id: string, player: Gun.Gun?): Gun.Gun?
	local jonin = find(id) or JoninService.hanareta[id]
	return Jonin.gunJunOf(
		if jonin then jonin.gun else nil,
		if jonin or tochakuMachi[id] then nil else nose.gun[id],
		player
	)
end

-- 今の状態を Attribute に書いてクライアントへ複製する
local function publish(jonin: Jonin.Jonin)
	local instance = kakuSho(
		jonin.id,
		jonin.displayFugo,
		jonin.gun,
		jonin.shuryo,
		jonin.butai,
		jonin.position,
		jonin.health,
		jonin.stats.MaxHealth
	)
	instance:SetAttribute("Kotai", kotaiOf[jonin.id] == true)
	-- 部隊を失った上忍の状態・理由・合流先（#102・#119）
	local stranded = jonin.butai == nil
		and not jonin.shuryo
		and not Jonin.isDefeated(jonin)
		and strandedAt[jonin.id] ~= nil
	-- 船に乗る・戦場を離れる将（#668）は、目的地を差し替えていても挑発ではない
	local riyu = if not stranded or JoninService.ridatsu[jonin.id]
		then nil
		elseif overrideOf[jonin.id] then "Chohatsu"
		else kikanRiyuOf[jonin.id]
	-- 動きのコード。合流・防備・挑発と、単騎の動き（攻略・迎え撃ち・救援・再接続・突破・撤退・帰還）はそのコード、ほかはその場で
	-- 待つ（Taiki）。決めるのは ButaiJotai.joninJotaiCodeOf
	local jotai = if stranded then ButaiJotai.joninJotaiCodeOf(riyu) else nil
	instance:SetAttribute("Jotai", jotai)
	instance:SetAttribute("Riyu", riyu)
	instance:SetAttribute("Ikisaki", if stranded and riyu ~= "Chohatsu" then kikanIkisakiOf[jonin.id] else nil)
end

-- 部隊を失った上忍（と、部隊へ戻る道を切られた上忍）を、今の位置にとどめる
local function todomeru(jonin: Jonin.Jonin)
	local here = { x = jonin.position.x, z = jonin.position.z }
	if jonin.butai and kirihanashiOf[jonin.id] then
		kirihanashiOf[jonin.id] = here
	else
		strandedAt[jonin.id] = here
	end
end

-- 部隊を失った上忍（と、部隊へ戻る道を切られた上忍）が道筋を歩き終えた。次に着く拠点を最後に着いた拠点にして、
-- 今の位置にとどめる。合流先なら理由を Bobi にする
local function arrive(jonin: Jonin.Jonin, kikan: Kikan)
	kikanOf[jonin.id] = nil
	joninKyotenOf[jonin.id] = kikan.kyoten
	todomeru(jonin)
	if kikan.target == kikan.kyoten and kikanRiyuOf[jonin.id] == "Gouryu" then
		kikanRiyuOf[jonin.id] = "Bobi"
	end
	publish(jonin)
end

-- 部隊へ戻る道を切られた上忍の、切られた様子と、ほかの拠点へ歩いている道筋・着いた拠点・理由を捨てる（部隊へ行けるように
-- なった・挑発・倒れた・再編・窓口で位置を書き換えた）。切られていなければ何もしない
local function suteruKirihanashi(id: string)
	if not kirihanashiOf[id] then
		return
	end
	kirihanashiOf[id] = nil
	kikanOf[id] = nil
	joninKyotenOf[id] = nil
	kikanRiyuOf[id] = nil
	kikanIkisakiOf[id] = nil
end

local function round(value: number): number
	return math.round(value * 10) / 10
end

-- 上忍か首領 id の隙を、理由 riyu で終える（決まりは冒頭）。部隊を率いる上忍は、個体が出ていなければ部隊へ歩いて戻る途中にし
-- （位置を写して跳ばない）、部隊を失った上忍は、後ずさった位置をとどまる位置にする。隙の間でなければ何もしない
local function owaruAtozusari(id: string, riyu: string, now: number)
	local jotai = atozusariOf[id]
	if not jotai then
		return
	end
	atozusariOf[id] = nil
	atozusariOwariOf[id] = {
		riyu = riyu,
		byo = round(now - jotai.kaishiAt),
		aruita = round(jotai.aruita),
		tomatta = if jotai.tomatta then true else nil,
		hidan = round(jotai.hidan),
		fukuhei = jotai.fukuhei,
		at = now,
	}
	local jonin = find(id)
	if not jonin or Jonin.isDefeated(jonin) then
		return
	end
	if jonin.butai and not kotaiOf[id] and not overrideOf[id] then
		returningOf[id] = true
	elseif not jonin.butai and not jonin.shuryo and strandedAt[id] then
		strandedAt[id] = { x = jonin.position.x, z = jonin.position.z }
	end
end

-- 上忍か首領 jonin が後ずさる一歩を通れるかを確かめる関数（Atozusari.ippo に渡す）。道の障壁の壁を横切らず、通れる範囲の外へ
-- 出ず、自分の軍を止める落石の岩の並びを横切らず岩の体の中へも入らず（部隊のデータの一歩と同じ Rakuseki.yokogiruMichi）、
-- 首領は本陣の範囲の外へ出ない
local function atozusariTooreru(jonin: Jonin.Jonin): Atozusari.Tooreru
	local iwa = ButaiService.iwaOf(jonin.gun)
	local range = if jonin.shuryo then honjinRangeOf[jonin.id] else nil
	return function(ax: number, az: number, bx: number, bz: number): boolean
		if not MichiShohekiService.mitooshi(ax, az, bx, bz) or not MichiShohekiService.contains(bx, bz) then
			return false
		end
		if Rakuseki.yokogiruMichi(iwa, ax, az, { { x = bx, z = bz } }, 0, true) then
			return false
		end
		if range then
			local offset = range.cframe:PointToObjectSpace(Vector3.new(bx, range.cframe.Position.Y, bz))
			local x, z = Hoshin.clampToRange(offset.X, offset.Z, range.size.X, range.size.Z)
			if math.abs(x - offset.X) > 1e-3 or math.abs(z - offset.Z) > 1e-3 then
				return false
			end
		end
		return true
	end
end

-- 伏兵部隊 fukuheiId（位置 fukuheiIchi）の奇襲のきっかけになった敵将 id の隙を始める（#113 の PM判断 2026-10-24 本人プレイFB。
-- FukuheiService が Atozusari.taishoOf で選んで呼ぶ）。honnin は将の本人の位置（個体が出ていれば個体の位置。省くとデータの位置）。
-- 隙の間なら延ばして向きを替える（Atozusari.hajimeru）。戦闘のフェーズの外か、いないか倒れていれば false
function JoninService.startAtozusari(
	id: string,
	fukuheiId: string,
	fukuheiIchi: Jonin.Point,
	honnin: Jonin.Point?
): boolean
	local jonin = find(id)
	if not jonin or Jonin.isDefeated(jonin) or StageService.getPhase() ~= "Battle" then
		return false
	end
	local now = os.clock()
	local mae = atozusariOf[id]
	if mae and not Atozusari.chuOf(mae, now) then
		-- 秒が過ぎて、まだ終えていなかった隙は、終えてから始め直す
		owaruAtozusari(id, "Jikan", now)
		mae = nil
	end
	atozusariOf[id] = Atozusari.hajimeru(fukuheiId, fukuheiIchi, honnin or jonin.position, now, mae)
	return true
end

-- 上忍か首領 id が、伏兵の奇襲のきっかけの隙の間か（攻撃しない。#113）
function JoninService.isAtozusari(id: string): boolean
	return Atozusari.chuOf(atozusariOf[id], os.clock())
end

-- 上忍か首領 id の隙の様子の写し。隙の間でなければ nil（JoninKotaiService が個体の向きと歩く先に使う）
function JoninService.atozusariOf(id: string): Atozusari.Jotai?
	local jotai = atozusariOf[id]
	return if Atozusari.chuOf(jotai, os.clock()) then table.clone(jotai :: Atozusari.Jotai) else nil
end

-- 隙の間の上忍か首領 id の個体が、前に見た位置 mae から今の位置 here へ実際に動いた分を後ずさった距離に数え（Atozusari.kazoeru。
-- mae が無ければ数えない）、here から dt 秒ぶんの次の一歩を進めるかを返す（JoninKotaiService が呼ぶ。決まりは冒頭）。
-- 通れなければ止められたことを書いて false。隙の間でなければ false
function JoninService.atozusariKotai(id: string, mae: Jonin.Point?, here: Jonin.Point, dt: number): boolean
	local jotai = atozusariOf[id]
	local jonin = find(id)
	if not jonin or not jotai or not Atozusari.chuOf(jotai, os.clock()) then
		return false
	end
	if mae then
		Atozusari.kazoeru(jotai, mae, here)
	end
	return Atozusari.susumeru(jotai, here, dt, atozusariTooreru(jonin))
end

-- 軍と位置を受け、その軍の支配エリアの中かを返す関数を登録する
function JoninService.setShihaiAreaProvider(provider: (gun: Gun.Gun, position: Jonin.Point) -> boolean)
	shihaiAreaProvider = provider
end

-- 軍と位置を受け、その軍の兵站切断の区域かを返す関数を登録する（#101）
function JoninService.setHeitanSetsudanProvider(provider: (gun: Gun.Gun, position: Jonin.Point) -> boolean)
	heitanSetsudanProvider = provider
end

-- 当たりを受けた個体が構えで防ぐかを返す関数を登録する（#108）
function JoninService.setGuardProvider(provider: (id: string, hit: Hit, attacker: Player?) -> boolean)
	guardProvider = provider
end

-- 理由 riyu（Muteki.riyuList。Musou は無双の判定の終わりまで #108、Kyoteki は倒せない強敵の倒せない間 #249、Ridatsu は
-- 船に乗る・戦場を離れる将 #668）の無敵を、
-- made（os.clock の時刻。切れないなら math.huge）まで掛ける。nil で、その理由だけを外す（#310 の PM判断 2026-12-05 09:15。
-- 前は将 1 人に期限が 1 つで、無双の終わりが強敵の無敵まで外していた）。ほかの理由の期限は変えない
function JoninService.setMuteki(id: string, riyu: string, made: number?)
	local jotai = mutekiMade[id]
	if not jotai then
		if made == nil then
			return
		end
		jotai = {}
		mutekiMade[id] = jotai
	end
	require(ReplicatedStorage.Shared.Muteki).kakeru(jotai, riyu, made)
end

-- 無敵の間か（どれか 1 つの理由が残っている）
function JoninService.isMuteki(id: string): boolean
	return require(ReplicatedStorage.Shared.Muteki).ka(mutekiMade[id], os.clock())
end

-- 今残っている無敵の理由の並び（確認用の窓口）
function JoninService.mutekiRiyuOf(id: string): { string }
	return require(ReplicatedStorage.Shared.Muteki).riyuOf(mutekiMade[id], os.clock())
end

-- 幻として消えた上忍の印（kesu。#159 の PM判断 2026-11-27）。トップレベルのローカルを増やさず、モジュールの表に持つ
JoninService.kieta = {} :: { [string]: boolean }
-- 最後まで倒せず去りもしない強敵の印（#657。KyotekiService が現れた時に付け、出撃が終わると消える）
JoninService.taosenai = {} :: { [string]: boolean }
-- 倒せない間も、当たりの手応えを普通の将と同じに返す強敵の印（#681。体力だけ減らない。damage の 4 つ目の返り値。KyotekiService が
-- 付け外しし、出撃が終わると消える）
JoninService.tegotae = {} :: { [string]: boolean }
-- 強敵の印（#685。段の表の kyoteki の行の将。倒せるようになった後も強敵のまま。KyotekiService が現れた時に付け、出撃が終わると消える）
JoninService.kyoteki = {} :: { [string]: boolean }
-- 消える時の煙の種類（kesu の kemuri。段の表の JoninKieru の欄。#415 の side②）。無ければ幻の紫の煙
JoninService.kieKemuri = {} :: { [string]: string }
-- 将が最後に倒れた時の、倒した人の UserId（撃破の帰属。人が倒していなければ nil）と時刻（os.clock）。将の ID から引く（#635。
-- 倒した人の画面に討ち取りのカットインを出すため、撃破の札と合図・決着の演出に添える）
JoninService.todome = {} :: { [string]: { by: number?, at: number } }
-- 軍ごとの、最後に倒された将の ID（幻として消えた将は入れない。#635。敵軍の首領を置かないステージで、勝ちを決めた将を引く）
JoninService.saigoTaoreta = {} :: { [string]: string }

-- 将の見た目の欄（#331。全身のオーラの種類 aura と、登場した所に出す現れの演出の種類 araware。Config.luau の Aura 節の
-- 名前）を返す関数の並び。どの将にどの見た目を付けるかを知っている側（強敵は KyotekiService）が、起動の時に 1 回だけ足す
-- （出撃ごとに消える表に書かない）。体を出し入れする側（JoninKotaiService）が、体にオーラのタグを付け、登場の印に現れの
-- 演出を載せる。人物 ID・ステージ ID では分けない
JoninService.mitameProviders = {} :: { (id: string) -> { aura: string?, araware: string? }? }

function JoninService.addMitameProvider(provider: (id: string) -> { aura: string?, araware: string? }?)
	table.insert(JoninService.mitameProviders, provider)
end

-- 将 id の見た目の欄（最初に答えた関数の値）。どの関数も答えなければ nil
function JoninService.mitameOf(id: string): { aura: string?, araware: string? }?
	for _, provider in JoninService.mitameProviders do
		local mitame = provider(id)
		if mitame then
			return mitame
		end
	end
	return nil
end

-- 登場の印に載せる現れの演出の種類（将の見た目の欄から。無ければ nil）
function JoninService.arawareOf(id: string): string?
	local mitame = JoninService.mitameOf(id)
	return if mitame then mitame.araware else nil
end

-- 将の登場の印（#336。ReplicatedStorage.Shared.Tojo）。将が登場した時（下の tochaku と saiki）だけ立て、体を出し入れする
-- 側（JoninKotaiService）が、体を出す所で見て煙を先に出す。段・追手・再起・兵器の側は印を知らなくてよい。
-- トップレベルのローカルを増やさず、モジュールの表に持つ（require もその場に書く）
JoninService.tojo = require(ReplicatedStorage.Shared.Tojo).new()

-- 上忍 id が、倒されたのではなく幻として消えたか（kesu）。撃破の知らせ・軍全体の士気の出来事・台詞・倒れる体を出さない側が見る
function JoninService.isKieta(id: string): boolean
	return JoninService.kieta[id] == true
end

-- 将 id を倒した人の UserId。倒れてから byo 秒を過ぎていれば nil（後から残った兵が尽きた撃破の札に、倒した人を添えない。#635）
function JoninService.todomeNoHito(id: string, byo: number): number?
	local todome = JoninService.todome[id]
	return if todome and os.clock() - todome.at <= byo then todome.by else nil
end

-- 体力を書き換える。倒れたら、率いていた部隊は残して士気だけ下げ、毒と目的地の差し替えを外す。
-- attacker を渡すと、倒れたときにその人の撃破数に1を足す。いなければ false。
-- moto は当てた側の名札（確認用の集計 DumpJoninHidame だけが読む。JoninHidame.luau。省くと attacker の Player:<名前>、
-- それも無ければ名札なし）
function JoninService.setHealth(id: string, value: number, attacker: Player?, moto: string?): boolean
	local jonin = find(id)
	if not jonin then
		return false
	end
	-- 無敵の間は体力を減らさない（毒とデータの戦いもここを通る）
	if value < jonin.health and JoninService.isMuteki(id) then
		return true
	end
	local before = jonin.health
	local defeated =
		Jonin.setHealth(jonin, require(ReplicatedStorage.Shared.Ikkiuchi).tomeru(before, value, JoninService.shita[id]))
	if jonin.health < before then
		local kiroku = hidame.kiroku[id]
		if not kiroku then
			kiroku = JoninHidame.new()
			hidame.kiroku[id] = kiroku
		end
		JoninHidame.kaku(
			kiroku,
			moto or if attacker then "Player:" .. attacker.Name else JoninHidame.FUMEI,
			before - jonin.health,
			os.clock() - hidame.hajime,
			jonin.health,
			defeated
		)
	end
	-- 隙の間に受けたダメージ（#113。被ダメージは隙の間も今までどおり）
	local jotai = atozusariOf[jonin.id]
	if jotai and jonin.health < before then
		jotai.hidan += before - jonin.health
	end
	if defeated then
		owaruAtozusari(jonin.id, "Gekiha", os.clock())
		local butai = jonin.butai
		suteruKirihanashi(jonin.id)
		jonin.butai = nil
		poisonOf[jonin.id] = nil
		overrideOf[jonin.id] = nil
		tatakauOf[jonin.id] = nil
		returningOf[jonin.id] = nil
		kikanOf[jonin.id] = nil
		tankiAiteOf[jonin.id] = nil
		if butai then
			ButaiService.loseJonin(butai, Shiki.gekihaUgokasuKa(jonin.id))
		end
	end
	publish(jonin)
	if jonin.health ~= before then
		healthChangedEvent:Fire(jonin.id, before, jonin.health, jonin.stats.MaxHealth)
	end
	if defeated then
		local credited = if attacker and attacker.Parent then attacker else nil
		if credited then
			PlayerService.addGekihasu(credited)
			-- 討ち取った敵将（#636）。首領の撃破で決着する前に数える
			if jonin.gun == "Tekigun" then
				PlayerService.addTaishosu(credited)
			end
		end
		JoninService.todome[jonin.id] = { by = if credited then credited.UserId else nil, at = os.clock() }
		if not JoninService.isKieta(jonin.id) then
			JoninService.saigoTaoreta[jonin.gun] = jonin.id
		end
		defeatedEvent:Fire(jonin.id, credited)
	end
	return true
end

-- 上忍か首領の被ダメージの受け口。プレイヤーの攻撃も秘計もここを通す。
-- power は防御で軽減する前の威力（技の倍率 × 攻撃。秘計は Config.luau の威力）。与ダメージは Stats.damage で防御で軽減し、
-- 今の体力で切る（Jonin.damageOf。止めの一撃の、体力を超えた分は数えない）。
-- attacker は攻撃したプレイヤー（倒したら撃破数に数える。NPC の秘計などは nil）、hit を渡すと個体が反応する。
-- 与えたダメージ（実際に減った体力。damaged で知らせる量も同じ）と、これで倒れたかを返す。いないか倒れていれば 0 と false。
-- 個体が構えの正面で防いだら（#108 の PM判断 2026-11-04 20:48）、減らさず、反応も起こさず（damaged も知らせない）、0 と false と3つ目の true を返す。
-- 呼ぶ側は 0 を当たらなかったものとして扱う（CombatService の奥義ゲージ・当たりの音・火花・毒は出ない。撃破にも数えない）。
-- 4つ目は、体力は減らないが当たったか（#681）。手応えを返す強敵（JoninService.tegotae）が、強敵の理由だけで無敵の間に true。呼ぶ側は
-- 0 でも当たったものとして光・音・火花・手応えを出す。無双の途中や戦場を離れる間（ほかの理由の無敵）は、今までどおり当たらない
-- 前は体力で切る前の値を返して知らせ、止めの一撃では首領戦の記録（HonjinBunriService）の damage に超過分が入った。
-- moto は当てた側の名札（setHealth へそのまま渡す。確認用の集計だけが読む）
function JoninService.damage(
	id: string,
	power: number,
	attacker: Player?,
	hit: Hit?,
	moto: string?
): (number, boolean, boolean?, boolean?)
	local jonin = find(id)
	-- 決着の演出の間は、飛んでいた攻撃が当たっても減らさない（#126）
	if not jonin or Jonin.isDefeated(jonin) or power <= 0 or StageService.getPhase() == "Ketchaku" then
		return 0, false
	end
	-- 見せ場で戦場を止めている間（#680）は、プレイヤーの攻撃（先に出した技）だけを通す
	if attacker == nil and SentoTomari.chuKa() then
		return 0, false
	end
	-- 船に乗る・戦場を離れる将（#668）には当たらない（反応も起こさない。船の上の体を飛ばさない）
	if JoninService.ridatsu[id] then
		return 0, false
	end
	-- 無敵の間は減らさず、当たったことだけ知らせる（個体は、のけぞり・吹き飛び・踏ん張りの反応を始める）
	if JoninService.isMuteki(id) then
		damagedEvent:Fire(id, 0, hit, attacker)
		return 0,
			false,
			false,
			JoninService.tegotae[id] == true and require(ReplicatedStorage.Shared.Muteki).dakeKa(
				mutekiMade[id],
				"Kyoteki",
				os.clock()
			)
	end
	local fusegu = guardProvider
	if hit and fusegu and fusegu(id, hit, attacker) then
		return 0, false, true
	end
	local amount = Jonin.damageOf(jonin, power) * math.clamp(if hit and hit.songaiBai then hit.songaiBai else 1, 0, 1)
	JoninService.setHealth(id, jonin.health - amount, attacker, moto)
	damagedEvent:Fire(id, amount, hit, attacker)
	return amount, Jonin.isDefeated(jonin)
end

-- 毒にする。毒の間は Config.luau の Poison 節の間隔ごとに Damage を与え、とどめは attacker の撃破に数える。
-- 毒の間にもう一度付けたら、残りの時間を Duration に戻す。いないか倒れていれば false
function JoninService.poison(id: string, attacker: Player?): boolean
	local jonin = find(id)
	if not jonin or Jonin.isDefeated(jonin) then
		return false
	end
	-- 時刻の足し算の誤差で回数がぶれないよう、回数で数える。下忍の体は時間で数える（EnemyService.poison の untilTime）。
	-- 数え方の差は残す（PM の仮の判断 2026-12-01 #226）
	local ticks = math.max(math.round(Config.Poison.Duration / Config.Poison.Interval), 1)
	local current = poisonOf[id]
	if current then
		current.ticks = ticks
		current.attacker = attacker or current.attacker
		return true
	end
	poisonOf[id] = {
		attacker = attacker,
		nextTick = os.clock() + Config.Poison.Interval,
		ticks = ticks,
	}
	return true
end

-- 毒の間か
function JoninService.isPoisoned(id: string): boolean
	return poisonOf[id] ~= nil
end

-- 毒の間の上忍と首領に、間隔ごとに毒のダメージを与える。切れた毒は外す
local function updatePoison(now: number)
	for id, poison in table.clone(poisonOf) do
		local jonin = find(id)
		while jonin and not Jonin.isDefeated(jonin) and poison.ticks > 0 and now >= poison.nextTick do
			poison.nextTick += Config.Poison.Interval
			poison.ticks -= 1
			local attacker = if poison.attacker and poison.attacker.Parent then poison.attacker else nil
			JoninService.setHealth(id, jonin.health - Config.Poison.Damage, attacker, "Sonota:Doku")
		end
		if not jonin or Jonin.isDefeated(jonin) or poison.ticks <= 0 then
			poisonOf[id] = nil
		end
	end
end

-- 個体として出ているかを書く（JoninKotaiService が呼ぶ）。出ている間は部隊に追従させず、個体の位置を写してもらう
function JoninService.setKotai(id: string, present: boolean)
	local jonin = find(id)
	local was = kotaiOf[id] == true
	if present then
		kotaiOf[id] = true
	else
		kotaiOf[id] = nil
		kotaiNeraiOf[id] = nil
	end
	if jonin then
		publish(jonin)
	end
	if was ~= present then
		kotaiChangedEvent:Fire(id, present)
	end
end

-- 個体として出ているか
function JoninService.isKotai(id: string): boolean
	return kotaiOf[id] == true
end

-- 個体が実際に戦っているか（nerai。型で狙う相手を持つか、相手の軍の下忍の個体に斬りかかられている）を書く（JoninKotaiService が
-- 狙う相手を決めるたびに呼ぶ）。単騎の上忍は、個体が実際に戦う間だけデータの上で戦わない（Tanki.fightsInData。#102）
function JoninService.setKotaiNerai(id: string, nerai: boolean)
	kotaiNeraiOf[id] = if nerai then true else nil
end

-- 個体が戻る位置。目的地を差し替えていればその目的地（関数が nil を返したら今の位置）、率いる部隊があればその位置
-- （部隊へ戻る道を落石の岩に切られていれば、選び直した拠点へ向かう点か、とどまる位置）、首領は本陣の中心（setShuryoIchi で
-- 差し替えていればその位置）、部隊を失った上忍は部隊を失ったときの位置（分からなければ今の位置）。いなければ nil
function JoninService.homeOf(id: string): Jonin.Point?
	local jonin = find(id)
	if not jonin then
		return nil
	end
	local override = overrideOf[id]
	if override then
		local target = override()
		return if target then { x = target.x, z = target.z } else { x = jonin.position.x, z = jonin.position.z }
	end
	-- 部隊を失った上忍（と、部隊へ戻る道を切られた上忍）が歩いていれば、次の経由点へ向けて KIKAN_LEAD 先の点（経由点が
	-- それより近ければ経由点）。道の障壁を置いている間は、データの歩きと同じく壁と自分の軍を止める落石の岩を回り込む道筋の上で
	-- KIKAN_LEAD 先の点にする（壁や岩の向こうへ向けない）
	local function kikanSaki(): Jonin.Point?
		local kikan = kikanOf[id]
		local point = if kikan then kikan.points[1] else nil
		if not point then
			return nil
		end
		local x, z =
			MichiShohekiService.aruku(jonin.position.x, jonin.position.z, point.x, point.z, KIKAN_LEAD, 0, jonin.gun)
		return { x = x, z = z }
	end
	local butai = if jonin.butai then ButaiService.get(jonin.butai) else nil
	local kirihanashi = kirihanashiOf[id]
	if butai and kirihanashi then
		-- 部隊へ戻る道を切られた上忍は、選び直した拠点へ歩くか、とどまる位置で防備する（部隊の位置へ向かって岩に押し付けない）
		return kikanSaki() or { x = kirihanashi.x, z = kirihanashi.z }
	end
	if butai then
		return { x = butai.position.x, z = butai.position.z }
	end
	local range = if jonin.shuryo then honjinRangeOf[jonin.id] else nil
	if range then
		local ichi = shuryoIchiOf[jonin.id]
		if ichi then
			return { x = ichi.x, z = ichi.z }
		end
		local center = range.cframe.Position
		return { x = center.X, z = center.Z }
	end
	local saki = kikanSaki()
	if saki then
		return saki
	end
	-- 戻る位置を今の位置にすると、個体の追いかける範囲が個体と一緒に動いてしまうので、部隊を失った位置にとどめる
	local stranded = strandedAt[id]
	if stranded then
		return { x = stranded.x, z = stranded.z }
	end
	return { x = jonin.position.x, z = jonin.position.z }
end

-- 個体が戻る位置 home（homeOf）を、同じ位置の部隊を率いる同じ軍の将が 2 人以上いるときにずらした点（#196 の PM判断
-- 2026-11-28 20:20。拠点に着いた 2 隊は中心がそろい、同じ道を同じ速さで進むので、将 2 人の体が同じ点へ戻ろうとした）。
-- ずらすのは体の戻る位置だけで、部隊と上忍のデータの位置・経由点・速さは変えない。部隊の位置へ戻る上忍だけが対象
-- （目的地を差し替えた上忍・部隊へ戻る道を切られた上忍・部隊を持たない上忍と首領は home のまま）。ずれは
-- KaseiJonin.doshinZureOf（Config の Kasanari 節の DoshinZure・DoshinHanare。DoshinZure が 0 なら home のまま）
function JoninService.doshinHomeOf(id: string, home: Jonin.Point): (number, number)
	local p = Config.Kasanari
	local jonin = find(id)
	if p.DoshinZure <= 0 or not jonin or not jonin.butai or overrideOf[id] or kirihanashiOf[id] then
		return home.x, home.z
	end
	local butai = ButaiService.get(jonin.butai)
	if not butai then
		return home.x, home.z
	end
	local doshin: { string } = {}
	for _, other in joninList do
		if other.id ~= id and other.gun == jonin.gun and other.butai and not Jonin.isDefeated(other) then
			local aite = ButaiService.get(other.butai)
			if aite then
				local dx, dz = aite.position.x - butai.position.x, aite.position.z - butai.position.z
				if dx * dx + dz * dz <= p.DoshinHanare * p.DoshinHanare then
					table.insert(doshin, other.id)
				end
			end
		end
	end
	local zx, zz = KaseiJonin.doshinZureOf(id, doshin, p.DoshinZure)
	return home.x + zx, home.z + zz
end

-- 上忍の目的地を差し替える（秘計の挑発）。mokutekichi は今の目的地を返す関数で、nil を返したら今の位置にとどまる。
-- 差し替えている間は部隊に追従せず、目的地へ歩く。首領と、いないか倒れた上忍は差し替えずに false。
-- 首領に挑発が効かない差は残す（PM の仮の判断 2026-12-01 #226。倒れると負けの将を釣り出させない。Chohatsu.targetsOf も同じ）。
-- tatakau が true なら、差し替えている間も上忍同士の戦いに加わる（部隊から離れた扱いにしない。窮地で囲まれた将をその場に
-- とどめたまま、通常の将どうしの計算で戦わせる。#562）
function JoninService.overrideMokutekichi(id: string, mokutekichi: () -> Jonin.Point?, tatakau: boolean?): boolean
	local jonin = find(id)
	-- 船に乗る・戦場を離れる将（#668）の行き先は、挑発や持ち場の留めで変えない
	if not jonin or jonin.shuryo or Jonin.isDefeated(jonin) or JoninService.ridatsu[id] then
		return false
	end
	overrideOf[id] = mokutekichi
	tatakauOf[id] = if tatakau then true else nil
	returningOf[id] = nil
	-- 部隊へ戻る道を切られていた上忍も、挑発が先に効く（外れたら部隊へ戻る途中にし、また道を確かめる）
	suteruKirihanashi(id)
	publish(jonin)
	return true
end

-- 差し替えた目的地を外す。率いる部隊があれば、歩いて部隊へ戻ってから追従に戻る。差し替えていなければ false
function JoninService.releaseMokutekichi(id: string): boolean
	if not overrideOf[id] or JoninService.ridatsu[id] then
		return false
	end
	overrideOf[id] = nil
	tatakauOf[id] = nil
	local jonin = find(id)
	if jonin and jonin.butai and not Jonin.isDefeated(jonin) then
		returningOf[id] = true
	end
	if jonin then
		-- 部隊を失った上忍は、誘い出された位置にとどまり、次の判断で選び直す（それまで理由と合流先は無し）
		if not jonin.butai and strandedAt[id] then
			kikanOf[id] = nil
			kikanRiyuOf[id] = nil
			kikanIkisakiOf[id] = nil
			strandedAt[id] = { x = jonin.position.x, z = jonin.position.z }
		end
		publish(jonin)
	end
	return true
end

-- 上忍 id の目的地を今差し替えているのが、関数 mokutekichi か（自分の掛けた差し替えだけを外す時に見る。プレイヤーの挑発や窮地の
-- 足止めを外さない。#673）
function JoninService.sashikaeKa(id: string, mokutekichi: () -> Jonin.Point?): boolean
	return overrideOf[id] == mokutekichi
end

-- 将 id を持ち場 ichi から半径 hankei の中に留める（#447。耐える段の番の間だけ守る将を留める。Dankai.tomeruOf を
-- DankaiService が渡す）。目的地の差し替え（overrideMokutekichi）と同じ道で持ち場へ向かわせ、率いる部隊の迎え撃ちには
-- 付いて行かない。個体の追いかける範囲は、持ち場から hankei の円になる（JoninKotaiService が tomeruOf で読む）。
-- 新しく留め始めた時に持ち場から hankei より遠ければ、歩かせずに持ち場へ移す（#447 の PM判断 2026-12-09 13:09。体が出て
-- いなければここでデータの位置を移し、出ていれば JoninKotaiService が体を移す。Tomeru.kimeru）。差し替えをほかの口に
-- 取られた後に取り返す時は移さない（記録 Torikaeshi）。
-- ichi を省くと放す（歩いて部隊へ戻る。releaseMokutekichi）。様子が変わったら true。首領・いない将・倒れた将は留めない
function JoninService.setTomeru(id: string, ichi: Jonin.Point?, hankei: number?): boolean
	local mae = tomeruIchiOf[id]
	if not ichi or not hankei then
		if not mae then
			return false
		end
		tomeruIchiOf[id] = nil
		if overrideOf[id] == mae.saki then
			JoninService.releaseMokutekichi(id)
		end
		return true
	end
	if mae and mae.x == ichi.x and mae.z == ichi.z and mae.hankei == hankei and overrideOf[id] == mae.saki then
		return false
	end
	local ten = { x = ichi.x, z = ichi.z }
	local function saki(): Jonin.Point?
		return ten
	end
	if not JoninService.overrideMokutekichi(id, saki) then
		tomeruIchiOf[id] = nil
		return false
	end
	local atarashii = not mae or mae.x ~= ten.x or mae.z ~= ten.z or mae.hankei ~= hankei
	local record = {
		x = ten.x,
		z = ten.z,
		hankei = hankei,
		saki = saki,
		utsushiMachi = if mae and not atarashii then mae.utsushiMachi else true,
	}
	tomeruIchiOf[id] = record
	if not atarashii then
		JoninService.tomeruKirokuNokosu(id, { shurui = "Torikaeshi" })
		return true
	end
	tomeruKirokuOf[id] = {}
	-- 体が出ていなければ、データの位置で番の始めの移すかを決める（体が出ていれば JoninKotaiService が体の位置で決める）
	local jonin = find(id)
	if jonin and not kotaiOf[id] then
		record.utsushiMachi = false
		local Tomeru = require(ReplicatedStorage.Shared.Tomeru)
		local kyori = Tomeru.kyoriOf(ten, jonin.position)
		if (Tomeru.kimeru(true, false, kyori, hankei)) == "Utsusu" then
			jonin.position = { x = ten.x, z = ten.z }
			publish(jonin)
			JoninService.tomeruKirokuNokosu(id, { shurui = "Utsushi", karada = false, kara = round(kyori) })
		end
	end
	return true
end

-- 将 id を今、持ち場に留めていれば、持ち場と半径と、番の始めに持ち場へ移すかをまだ決めていないか（#447）。留めていなければ nil
function JoninService.tomeruOf(id: string): { x: number, z: number, hankei: number, utsushiMachi: boolean }?
	local ima = tomeruIchiOf[id]
	if not ima or overrideOf[id] ~= ima.saki then
		return nil
	end
	return { x = ima.x, z = ima.z, hankei = ima.hankei, utsushiMachi = ima.utsushiMachi }
end

-- 番の始めに持ち場へ移すかを決め終えた（#447。JoninKotaiService が体の位置で決めた後に呼ぶ）
function JoninService.tomeruUtsushiSumi(id: string)
	local ima = tomeruIchiOf[id]
	if ima then
		ima.utsushiMachi = false
	end
end

-- 留めた将 id の記録に 1 件足す（#447。出撃からの秒 byo を足す。新しいものから 20 件まで）。足した表を返す
-- （出た後に戻った秒・いちばん遠くまで出た距離を、書いた側が後から書き足す）
function JoninService.tomeruKirokuNokosu(id: string, item: { [string]: any }): { [string]: any }
	local list = tomeruKirokuOf[id]
	if not list then
		list = {}
		tomeruKirokuOf[id] = list
	end
	item.byo = math.round((os.clock() - startedAt) * 10) / 10
	table.insert(list, item)
	while #list > 20 do
		table.remove(list, 1)
	end
	return item
end

-- 留めた将 id の記録（#447。古い順。留めたことが無ければ nil）
function JoninService.tomeruKirokuOf(id: string): { { [string]: any } }?
	return tomeruKirokuOf[id]
end

-- 部隊から離れているか（目的地を差し替えているか、部隊へ戻る途中か、部隊へ戻る道を切られているか）
local function isAway(id: string): boolean
	return (overrideOf[id] ~= nil and not tatakauOf[id]) or returningOf[id] == true or kirihanashiOf[id] ~= nil
end

-- 目的地を差し替えているか（秘計の挑発で誘い出されているか）
function JoninService.isOverridden(id: string): boolean
	return overrideOf[id] ~= nil
end

-- 部隊を失った上忍か（倒れていない、首領でない、戦闘のフェーズで率いる部隊を失った上忍）
function JoninService.isStranded(id: string): boolean
	local jonin = find(id)
	return jonin ~= nil
		and jonin.butai == nil
		and not jonin.shuryo
		and not Jonin.isDefeated(jonin)
		and strandedAt[id] ~= nil
end

-- 部隊を率いているが、部隊へ戻る道を自分の軍を止める落石の岩に切られ、迂回路も無い上忍か（#129 の PM判断 2026-10-22 09:45）。
-- この間は、部隊を失った上忍と同じ合流先の判断（HoshinService）で、今いる側から行ける自分の軍の拠点へ歩くか、とどまって防備する
function JoninService.isKirihanashi(id: string): boolean
	local jonin = find(id)
	return jonin ~= nil
		and jonin.butai ~= nil
		and not jonin.shuryo
		and not Jonin.isDefeated(jonin)
		and kirihanashiOf[id] ~= nil
end

-- 部隊を失った上忍（と、部隊へ戻る道を切られた上忍）が最後に着いた拠点（部隊を失ったときは、部隊が最後に着いた拠点）。
-- 分からなければ nil
function JoninService.kyotenOf(id: string): string?
	return joninKyotenOf[id]
end

-- 部隊を失った上忍が歩いて向かっている拠点。歩いていなければ nil
function JoninService.kikanKyotenOf(id: string): string?
	local kikan = kikanOf[id]
	return if kikan then kikan.kyoten else nil
end

-- 部隊を失った上忍が歩いている道筋の、次の経由点（進む向き。撤退か突破で歩く単騎の上忍の、前の相手と後ろの相手を分けるのに
-- HoshinService が使う。#102）。歩いていなければ nil
function JoninService.kikanTsugiOf(id: string): Jonin.Point?
	local kikan = kikanOf[id]
	local point = if kikan then kikan.points[1] else nil
	return if point then { x = point.x, z = point.z } else nil
end

-- 撤退か突破で行き先へ歩く単騎の上忍 id が戦いから離れる相手 aite（部隊 ID か上忍のキャラクター ID）を、seconds 秒のあいだ覚える
-- （#102 の PM判断 2026-10-28 09:45 の2。部隊の ButaiService.ridatsu・keepRidatsu にあたる。HoshinService が判断の間隔ごとに延ばす）。
-- 離れた相手とは、どちらからも単騎の戦い（fightTanki）の相手に選ばない。今の相手が離れた相手なら、次の間隔で戦うのをやめて
-- 歩き出す。aite が空なら外す
function JoninService.setTankiRidatsu(id: string, seconds: number, aite: { string })
	if #aite == 0 then
		tankiRidatsuOf[id] = nil
		return
	end
	local set: { [string]: boolean } = {}
	for _, aiteId in aite do
		set[aiteId] = true
	end
	tankiRidatsuOf[id] = { untilTime = os.clock() + seconds, aite = set }
end

-- 単騎の上忍 id が戦いから離れている相手（ID の順）と、残りの秒数。離れていなければ nil（窓口の DumpHoshin）
function JoninService.tankiRidatsuOf(id: string): ({ string }?, number?)
	local ridatsu = tankiRidatsuOf[id]
	local remaining = if ridatsu then ridatsu.untilTime - os.clock() else 0
	if not ridatsu or remaining <= 0 then
		return nil, nil
	end
	local list: { string } = {}
	for aiteId in ridatsu.aite do
		table.insert(list, aiteId)
	end
	table.sort(list)
	return list, remaining
end

-- 単騎の上忍 id が、相手 aiteId（部隊 ID か上忍のキャラクター ID）と戦いから離れているかを返す関数（Hoshin.hanareteiru。どちらの
-- 側が離れても。TankiSenjo.step が戦う相手の候補から除く）。離れた記録が無ければ nil
local function hanareOf(id: string): ((aiteId: string) -> boolean)?
	if next(tankiRidatsuOf) == nil then
		return nil
	end
	local now = os.clock()
	return function(aiteId: string): boolean
		return Hoshin.hanareteiru(tankiRidatsuOf, id, aiteId, now)
	end
end

-- 部隊を失った上忍（と、部隊へ戻る道を切られた上忍）を、拠点 kyotenId へ points（経由点と、最後に拠点の中の着く位置）に
-- 沿って歩かせる。target は合流先の拠点（kyotenId が合流先なら、着いたときに理由を Bobi にする）。
-- 部隊を失った上忍でも部隊へ戻る道を切られた上忍でもないか、点が無ければ false
function JoninService.walkToKyoten(id: string, kyotenId: string, points: { Jonin.Point }, target: string?): boolean
	if not (JoninService.isStranded(id) or JoninService.isKirihanashi(id)) or #points == 0 then
		return false
	end
	local copied = {}
	for _, point in points do
		table.insert(copied, { x = point.x, z = point.z })
	end
	kikanOf[id] = { kyoten = kyotenId, points = copied, target = target }
	return true
end

-- 歩いている道筋を今の位置で終え、次に着く拠点に着いたことにする（その拠点の範囲の中で、物に阻まれて中の着く位置へ
-- 近づけない個体に使う）。合流先なら理由を Bobi にする。歩いていなければ false
function JoninService.finishKikan(id: string): boolean
	local jonin = find(id)
	local kikan = kikanOf[id]
	if not jonin or not kikan then
		return false
	end
	arrive(jonin, kikan)
	return true
end

-- 部隊を失った上忍（と、部隊へ戻る道を切られた上忍）の歩みを止め、今の位置にとどめる。歩いていなければ何もしない
function JoninService.stopKikan(id: string)
	local jonin = find(id)
	if not jonin or not kikanOf[id] then
		return
	end
	kikanOf[id] = nil
	todomeru(jonin)
	publish(jonin)
end

-- 部隊を失った上忍の理由（Hoshin.luau の JoninRiyu のコード）と、合流先の拠点の名前を書いて複製する
function JoninService.setKikanRiyu(id: string, riyu: string?, ikisaki: string?)
	local jonin = find(id)
	if not jonin or (kikanRiyuOf[id] == riyu and kikanIkisakiOf[id] == ikisaki) then
		return
	end
	kikanRiyuOf[id] = riyu
	kikanIkisakiOf[id] = ikisaki
	publish(jonin)
end

-- 単騎で戦う上忍の様子 mode（Zoen・Totsugeki・Toppa。外すなら nil）を書く（GundanService が軍団の帳簿の状態から決める。#181 の
-- PM判断 2026-10-22 18:42）。外したら戦っている相手も外す。いなければ何もしない
function JoninService.setTanki(id: string, mode: string?)
	local jonin = find(id)
	if not jonin or tankiOf[id] == mode then
		return
	end
	tankiOf[id] = mode
	if not mode then
		tankiAiteOf[id] = nil
	end
	publish(jonin)
end

-- 単騎の様子（Zoen・Totsugeki・Toppa）。渡されていなければ nil
function JoninService.tankiOf(id: string): string?
	return tankiOf[id]
end

-- 単騎で戦う上忍か（単騎の様子を渡されていて、部隊を率いず、首領でなく、倒れておらず、挑発で誘い出されていない、部隊を失った
-- 上忍）。拠点の攻める軍（KyotenService）にも数える
function JoninService.isTanki(id: string): boolean
	local jonin = find(id)
	return jonin ~= nil
		and tankiOf[id] ~= nil
		and jonin.butai == nil
		and not jonin.shuryo
		and not Jonin.isDefeated(jonin)
		and overrideOf[id] == nil
		and strandedAt[id] ~= nil
end

-- 単騎で戦っている相手の部隊 ID か上忍のキャラクター ID。戦っていなければ nil
function JoninService.tankiAiteOf(id: string): string?
	local aite = tankiAiteOf[id]
	return if aite then aite.id else nil
end

-- 単騎でデータの上で戦っている相手の位置（部隊の位置か、単騎の上忍の位置）。戦っていなければ nil
-- （JoninKotaiService が、データの上で戦う間の個体を相手へ近づけて向けるのに使う）
function JoninService.tankiAiteIchiOf(id: string): Jonin.Point?
	local aite = tankiAiteOf[id]
	if not aite then
		return nil
	end
	if aite.kind == "Butai" then
		local butai = ButaiService.get(aite.id)
		return if butai then { x = butai.position.x, z = butai.position.z } else nil
	end
	local other = find(aite.id)
	return if other then { x = other.position.x, z = other.position.z } else nil
end

-- 部隊の交戦で、最後の間隔に上忍同士の戦いで上忍 id が攻撃した相手の上忍のキャラクター ID。いなければ nil
-- （JoninKotaiService が個体の見た目だけの型の相手に使う。#102 の PM判断 2026-11-12 22:54）
function JoninService.joninAiteOf(id: string): string?
	return joninAiteOf[id]
end

-- 軍全体の士気を引く関数を登録する（単騎の上忍の士気に使う。ShikiService が渡す）
function JoninService.setShikiProvider(provider: (gun: Gun.Gun) -> number)
	shikiProvider = provider
end

-- 伏兵部隊 butaiId が追う敵将 joninId を渡す（nil で外す。FukuheiService が渡す。#113 の PM判断 2026-10-24 00:40）。部隊を率いない将の
-- 本人が交戦の距離の内にいれば、部隊を進める間隔ごとにデータの上で攻めさせる
function JoninService.setTsuigeki(butaiId: string, joninId: string?)
	tsuigekiOf[butaiId] = joninId
	if not joninId then
		tsuigekiKogekiOf[butaiId] = nil
	end
end

-- 伏兵部隊 butaiId が最後の間隔にデータの上で攻めた将と、加勢かと、加勢で削った体力と、交戦の距離の内なのに岩か壁に隔てられて
-- 攻めなかったときの隔てたもの saegirare。距離の外などで攻めていなければ nil（窓口の DumpFukuhei）
function JoninService.tsuigekiKogekiOf(butaiId: string): TsuigekiKogeki?
	local kogeki = tsuigekiKogekiOf[butaiId]
	return if kogeki then table.clone(kogeki) else nil
end

-- 倒れた上忍を、拠点 kyotenId の位置 position に、体力の上限に rate を掛けた体力で戻す（軍団の帳簿の再起。#181）。
-- 部隊は率いず、部隊を失った上忍としてその拠点にとどまる（次の判断で合流先を選ぶ）。撃破と体力の知らせは出さない。
-- tsuyosa は、この出撃の強さの組（#232。無限の追手の出し直し。省くと配置の部隊の組に戻す）。体力の上限は、組を決めた後の値。
-- 倒れていない上忍か、首領か、いなければ false
function JoninService.saiki(
	id: string,
	kyotenId: string,
	position: Jonin.Point,
	rate: number,
	tsuyosa: string?
): boolean
	local jonin = find(id)
	if not jonin or jonin.shuryo or not Jonin.isDefeated(jonin) then
		return false
	end
	Jonin.setTsuyosa(jonin, tsuyosa)
	Jonin.setHealth(jonin, math.max(jonin.stats.MaxHealth * rate, 1))
	-- 幻として消えた上忍（kesu）を戻したら、消えた印を外す（次に倒された時は、撃破の札・歓声・撃破数を今までどおり出す。
	-- #212 の退いた追手の出し直し）
	JoninService.kieta[id] = nil
	JoninService.kieKemuri[id] = nil
	jonin.butai = nil
	kirihanashiOf[id] = nil
	jonin.position = { x = position.x, z = position.z }
	poisonOf[id] = nil
	overrideOf[id] = nil
	tatakauOf[id] = nil
	returningOf[id] = nil
	kikanOf[id] = nil
	strandedAt[id] = { x = position.x, z = position.z }
	joninKyotenOf[id] = kyotenId
	kikanRiyuOf[id] = nil
	kikanIkisakiOf[id] = nil
	publish(jonin)
	-- 登場の印（#336。体を出す側が煙を先に出す）
	local araware = JoninService.arawareOf(id)
	require(ReplicatedStorage.Shared.Tojo).tateru(JoninService.tojo, id, "Saiki", os.clock(), araware)
	return true
end

-- 部隊を失った上忍（再起した上忍を含む）に、部隊 butaiId を率いさせる（軍団の帳簿の再編で作った部隊。#181）。
-- 倒れているか、首領か、部隊がいなければ false
function JoninService.setButai(id: string, butaiId: string): boolean
	local jonin = find(id)
	if not jonin or jonin.shuryo or Jonin.isDefeated(jonin) or not ButaiService.get(butaiId) then
		return false
	end
	jonin.butai = butaiId
	returningOf[id] = nil
	kirihanashiOf[id] = nil
	kikanOf[id] = nil
	tankiOf[id] = nil
	tankiAiteOf[id] = nil
	strandedAt[id] = nil
	joninKyotenOf[id] = nil
	kikanRiyuOf[id] = nil
	kikanIkisakiOf[id] = nil
	publish(jonin)
	return true
end

-- キー key の補正（秘計の効果・将の弱体。Jonin.setHosei）を足すか（modifiers を渡す）、外す（nil を渡す）。いなければ false
function JoninService.setHosei(id: string, key: string, modifiers: { Stats.Modifier }?): boolean
	local jonin = find(id)
	if not jonin then
		return false
	end
	Jonin.setHosei(jonin, key, modifiers)
	return true
end

-- 秘計 hikeiId の効果の補正を足すか（modifiers を渡す）、外す（nil を渡す）。いなければ false
function JoninService.setHikeiHosei(id: string, hikeiId: string, modifiers: { Stats.Modifier }?): boolean
	return JoninService.setHosei(id, hikeiId, modifiers)
end

-- 敵軍の将 id が、体の戦いで先に狙う味方軍の将 → 将の ID（#651 の本人の選択 2026-12-26「将も狙わせる。伏兵の頭が、囲んだ味方の将を
-- 近くでも斬りに行く」。窮地の伏兵の頭に KyuchiService、無限の追手に OiteMugenService が付ける（#667）。戦闘が終わると消える）。このファイルはローカルの数が上限に近いので、
-- モジュールの表に持つ
JoninService.neraiSho = {} :: { [string]: string }

-- 体力の下限 → 将の ID（#654。一騎打ちの 2 人に、助けに入れない間だけ IkkiuchiService が付ける。setHealth がこれより下へ
-- 減らさない。戦闘が終わると消える）
JoninService.shita = {} :: { [string]: number }
-- 下限を付けた側ごとの値（将の ID → キー → 下限。#665。一騎打ちと段の表の下限がぶつからないよう分けて持ち、shita にはいちばん
-- 高い値を書く）
JoninService.shitaKagi = {} :: { [string]: { [string]: number } }

-- 将 id に体力の下限 shita を付ける（nil で外す）。kagi は付けた側のキー（省くと一騎打ち）
function JoninService.setShita(id: string, shita: number?, kagi: string?)
	local list = JoninService.shitaKagi[id] or {}
	list[kagi or "Ikkiuchi"] = shita
	JoninService.shitaKagi[id] = if next(list) then list else nil
	local ima: number? = nil
	for _, value in list do
		ima = math.max(ima or value, value)
	end
	JoninService.shita[id] = ima
end

-- 将 id に今付いている下限（付けた側のキー → 下限。窓口用。写し）
function JoninService.shitaListOf(id: string): { [string]: number }
	return table.clone(JoninService.shitaKagi[id] or {})
end

-- 部隊の交戦が無くても斬り合う 2 人の組（伏兵の頭 → 囲まれた将。#665。窮地の行の欄 kashiraDake に KyuchiService が付ける。戦闘が
-- 終わると消える）。どちらかの隊が尽きて交戦の組が無くなっても、fightJonin の同じ式で 2 人だけが戦い続ける
JoninService.kakomiKumi = {} :: { [string]: string }

-- 伏兵の頭 kashira と、囲まれた将 sho の組を付ける（nil で外す）
function JoninService.setKakomiKumi(kashira: string, sho: string?)
	JoninService.kakomiKumi[kashira] = sho
end

-- 敵軍の将 id に、先に狙う味方軍の将 sho を付ける（nil で外す）
function JoninService.setNeraiSho(id: string, sho: string?)
	JoninService.neraiSho[id] = sho
end

-- 将 id を、敵軍の将に先に狙わせてよいか（#667。戦場にいて、倒れていない）。船に乗る・戦場を離れる将（下の
-- ridatsu。#668）は狙わせない
function JoninService.neraeruKa(id: string): boolean
	local jonin = JoninService.get(id)
	return jonin ~= nil and not Jonin.isDefeated(jonin) and not JoninService.ridatsu[id]
end

-- 敵軍の将 id が先に狙う味方軍の将（いなければ nil）
function JoninService.neraiShoOf(id: string): string?
	local sho = JoninService.neraiSho[id]
	return if sho and JoninService.ridatsu[sho] then nil else sho
end

-- 船に乗る・戦場を離れる将の印 → 将の ID（#668。FuneService が付ける）。走り出してから出撃が終わるまで残り、その間は狙われず、
-- 倒れず、戦わない。軍団の帳簿（GundanService）は、再起・再編・新しい増援を起こさない
JoninService.ridatsu = {} :: { [string]: boolean }

-- 戦場から外した将 → 将の ID（#668。hazusu）。倒れたのではないので、撃破の知らせ・士気・帳簿・率いる部隊は動かさない。
-- まだ着いていない将（tochakuMachi）と同じに、上忍の一覧にも Configuration にもいない。体力はデータに残る
JoninService.hanareta = {} :: { [string]: Jonin.Jonin }

-- 将 id に離れる印を付け、目的地を mokutekichi に差し替える（nil を返したら今の位置にとどまる）。付いていれば目的地だけ替える。
-- 首領と、いないか倒れた将には付けずに false
function JoninService.setRidatsu(id: string, mokutekichi: () -> Jonin.Point?): boolean
	local mae = JoninService.ridatsu[id]
	JoninService.ridatsu[id] = nil
	if not JoninService.overrideMokutekichi(id, mokutekichi) then
		JoninService.ridatsu[id] = mae
		return false
	end
	JoninService.ridatsu[id] = true
	tomeruIchiOf[id] = nil
	poisonOf[id] = nil
	JoninService.setMuteki(id, "Ridatsu", math.huge)
	-- 差し替えた時の複製は印が付く前なので、部隊を失った将が挑発（Chohatsu）と書かれている。印を付けた後に書き直す
	local jonin = find(id)
	if jonin then
		publish(jonin)
	end
	return true
end

-- 離れる印を外し、いつもの将に戻す（船が来なかった時）。印が無ければ false
function JoninService.yameruRidatsu(id: string): boolean
	if not JoninService.ridatsu[id] then
		return false
	end
	JoninService.ridatsu[id] = nil
	JoninService.setMuteki(id, "Ridatsu", nil)
	JoninService.releaseMokutekichi(id)
	return true
end

function JoninService.isRidatsu(id: string): boolean
	return JoninService.ridatsu[id] == true
end

-- 離れる印の付いた将 id を、倒さずに戦場から外す。いないか、印が無いか、倒れていれば false
function JoninService.hazusu(id: string): boolean
	local jonin = find(id)
	if not jonin or not JoninService.ridatsu[id] or Jonin.isDefeated(jonin) then
		return false
	end
	table.remove(joninList, table.find(joninList, jonin))
	JoninService.hanareta[id] = jonin
	tankiOf[id] = nil
	tankiAiteOf[id] = nil
	local state = folder:FindFirstChild(id)
	if state then
		state:Destroy()
	end
	return true
end

-- 外した将 id を、体力も率いる部隊もそのままで位置 position に戻す（離れる印は付いたまま）。外していなければ false
function JoninService.modosu(id: string, position: Jonin.Point): boolean
	local jonin = JoninService.hanareta[id]
	if not jonin then
		return false
	end
	JoninService.hanareta[id] = nil
	jonin.position = { x = position.x, z = position.z }
	table.insert(joninList, jonin)
	publish(jonin)
	return true
end

-- 将 id の体に出す弱体の見た目（#372。Config.luau の Jakutai 節の Teigi の名前。nil で外す）を、状態の Attribute の Jakutai に
-- 書く（描くのはクライアントの JakutaiController）。状態は再起しても同じものを使うので、再起の後も残る。いなければ false
function JoninService.setJakutai(id: string, jakutaiId: string?): boolean
	local state = if folder then folder:FindFirstChild(id) else nil
	if not state then
		return false
	end
	state:SetAttribute("Jakutai", jakutaiId)
	return true
end

-- 位置を書き換えて複製する。首領は本陣の範囲の外へ出さず、範囲の縁へ寄せる。いなければ false
function JoninService.setPosition(id: string, position: Jonin.Point): boolean
	local jonin = find(id)
	if not jonin then
		return false
	end
	local x, z = position.x, position.z
	local range = if jonin.shuryo then honjinRangeOf[jonin.id] else nil
	if range then
		local offset = range.cframe:PointToObjectSpace(Vector3.new(x, range.cframe.Position.Y, z))
		local localX, localZ = Hoshin.clampToRange(offset.X, offset.Z, range.size.X, range.size.Z)
		local world = range.cframe:PointToWorldSpace(Vector3.new(localX, 0, localZ))
		x, z = world.X, world.Z
	end
	jonin.position = { x = x, z = z }
	publish(jonin)
	return true
end

-- 首領の戻る位置を point に差し替える（nil で外し、本陣の中心に戻す。#134 の比較）。本陣の範囲の外は縁へ寄せる。
-- 個体が出ていなければデータの位置もすぐ移す（出ていれば、戦う相手がいないときに個体が歩いて移る）。
-- 首領でないか、いないか、倒れていれば false
function JoninService.setShuryoIchi(id: string, point: Jonin.Point?): boolean
	local jonin = find(id)
	local range = if jonin and jonin.shuryo then honjinRangeOf[jonin.id] else nil
	if not jonin or not range or Jonin.isDefeated(jonin) then
		return false
	end
	if point then
		local offset = range.cframe:PointToObjectSpace(Vector3.new(point.x, range.cframe.Position.Y, point.z))
		local localX, localZ = Hoshin.clampToRange(offset.X, offset.Z, range.size.X, range.size.Z)
		local world = range.cframe:PointToWorldSpace(Vector3.new(localX, 0, localZ))
		shuryoIchiOf[id] = { x = world.X, z = world.Z }
	else
		shuryoIchiOf[id] = nil
	end
	if not kotaiOf[id] then
		JoninService.setPosition(id, JoninService.homeOf(id) :: Jonin.Point)
	end
	return true
end

-- 首領 id を同行させる（#159 の PM判断 2026-11-21、本人「ハヤテも一緒に救出に同行」）。とどまる範囲を、point を中心にした
-- 一辺 hani の四角へ差し替え、戻る位置を point にする（本陣の範囲と同じ扱いで、中心だけが動く）。個体が出ていれば、戦う
-- 相手がいないときに個体が歩いて移る。データの位置はここでは動かさない（個体が出ていない首領を、壁や門を越えて移さない）。
-- 首領でないか、いないか、倒れていれば false
function JoninService.setDoko(id: string, point: Jonin.Point, hani: number): boolean
	local jonin = find(id)
	local range = if jonin and jonin.shuryo then honjinRangeOf[id] else nil
	if not jonin or not range or Jonin.isDefeated(jonin) then
		return false
	end
	honjinRangeOf[id] = {
		cframe = CFrame.new(point.x, range.cframe.Position.Y, point.z),
		size = Vector3.new(hani, range.size.Y, hani),
		doko = true,
	}
	shuryoIchiOf[id] = { x = point.x, z = point.z }
	return true
end

-- 同行している首領 id の、今のとどまる範囲（setDoko が置いたもの）。同行していなければ nil（本陣の範囲のまま）
function JoninService.dokoHaniOf(id: string): { cframe: CFrame, size: Vector3 }?
	local range = honjinRangeOf[id]
	return if range and range.doko then range else nil
end

-- 上忍 id を、倒されたのではなく幻として場から消す（段の効果 JoninKieru。#159 の PM判断 2026-11-27「1 人撃破で残り 2 人を
-- 消す」）。生きている上忍を場から外す仕組みはほかに無いので、データの上では倒れた上忍と同じ（体力 0。再起しない配置の
-- 上忍に使う）にして defeated で知らせる。先に印（isKieta）を付けるので、聞く側は撃破の知らせ・軍全体の士気の出来事（ShikiService）・台詞を出さず、
-- 個体は倒れずに煙で消える（JoninKotaiService）。誰の撃破数にも数えない。印は、再起（saiki）で戻すまで残る。率いていた部隊は上忍を失った部隊として残る（撃破と同じ loseJonin。部隊の士気は下がる）。
-- 無敵の間でも消す。いないか、すでに倒れていれば false。kemuri は体が消える時の煙の種類（段の表の JoninKieru の欄。
-- "Tojo" で共通の煙。省くと幻の紫の煙。#415 の side②）
function JoninService.kesu(id: string, kemuri: string?): boolean
	local jonin = find(id)
	if not jonin or Jonin.isDefeated(jonin) then
		return false
	end
	JoninService.kieta[id] = true
	JoninService.kieKemuri[id] = kemuri
	require(ReplicatedStorage.Shared.Tojo).hazusu(JoninService.tojo, id)
	mutekiMade[id] = nil
	-- 一騎打ち（#654）のほかの体力の下限（#665）は、付いていても消す
	local ikkiuchi = (JoninService.shitaKagi[id] or {}).Ikkiuchi
	JoninService.shita[id] = ikkiuchi
	JoninService.shitaKagi[id] = if ikkiuchi then { Ikkiuchi = ikkiuchi } else nil
	return JoninService.setHealth(id, 0, nil, "Sonota:Kesu")
end

local function clear()
	table.clear(JoninService.kieta)
	table.clear(JoninService.taosenai)
	table.clear(JoninService.tegotae)
	table.clear(JoninService.kyoteki)
	table.clear(JoninService.neraiSho)
	table.clear(JoninService.ridatsu)
	table.clear(JoninService.hanareta)
	table.clear(JoninService.shita)
	table.clear(JoninService.shitaKagi)
	table.clear(JoninService.kakomiKumi)
	table.clear(JoninService.kieKemuri)
	table.clear(JoninService.todome)
	table.clear(JoninService.saigoTaoreta)
	require(ReplicatedStorage.Shared.Tojo).clear(JoninService.tojo)
	table.clear(joninList)
	table.clear(tochakuMachi)
	table.clear(honjinRangeOf)
	table.clear(shuryoIchiOf)
	table.clear(kotaiOf)
	table.clear(poisonOf)
	table.clear(mutekiMade)
	table.clear(overrideOf)
	table.clear(tatakauOf)
	table.clear(tomeruIchiOf)
	table.clear(tomeruKirokuOf)
	table.clear(returningOf)
	table.clear(strandedAt)
	table.clear(kikanOf)
	table.clear(tankiRidatsuOf)
	table.clear(joninKyotenOf)
	table.clear(butaiKyotenOf)
	table.clear(kikanRiyuOf)
	table.clear(kikanIkisakiOf)
	table.clear(doukiOf)
	table.clear(kirihanashiOf)
	table.clear(arukiOf)
	table.clear(kabegoshiOf)
	table.clear(kabegoshiReiOf)
	table.clear(iwagoshiOf)
	table.clear(iwagoshiReiOf)
	table.clear(tankiOf)
	table.clear(tankiAiteOf)
	table.clear(tankiSaegirareOf)
	table.clear(tankiKogekishaOf)
	table.clear(tankiWariaiOf)
	table.clear(tankiKirikomiOf)
	table.clear(kotaiNeraiOf)
	table.clear(joninAiteOf)
	table.clear(joninKogekishaOf)
	table.clear(tsuigekiOf)
	table.clear(tsuigekiKogekiOf)
	table.clear(atozusariOf)
	table.clear(atozusariOwariOf)
	nose.dekiru = false
	table.clear(nose.id)
	table.clear(nose.gun)
	folder:ClearAllChildren()
end

-- 出撃したステージの配置から上忍と首領を作る。配置の構成が無いステージでは作らない
local function onStarted(info: StageService.StartInfo)
	clear()
	-- 上忍と首領でない将は、配置の構成の無いステージでも載せられる
	nose.dekiru = true
	startedAt = os.clock()
	hidame.hajime = startedAt
	table.clear(hidame.kiroku)
	local stage = Stages.get(info.stageId)
	local haichi = Haichi.get(info.stageId)
	if not stage or not haichi then
		return
	end
	local loaded = HaichiService.load(info.stageId)
	if not loaded then
		return
	end
	local centers: { [string]: Jonin.Point } = {}
	local ranges: { [string]: { cframe: CFrame, size: Vector3 } } = {}
	for _, kyoten in loaded.kyoten do
		local position = kyoten.cframe.Position
		centers[kyoten.id] = { x = position.X, z = position.Z }
		ranges[kyoten.id] = { cframe = kyoten.cframe, size = kyoten.size }
	end
	local tochaku = stage.tochaku
	-- 段の効果で後から出す部隊（Haichi.luau の machi。#159）を率いる上忍。部隊と一緒に、出るまで戦場に出さない
	local machiButai: { [string]: boolean } = {}
	for _, butai in haichi.butai do
		if butai.machi then
			machiButai[butai.id] = true
		end
	end
	-- 顔ぶれに、出撃したときの人数ぶんの加勢の上忍を足す（#134。KaseiJonin.luau。配置の表は書き換えない）
	for _, entry in Jonin.entriesOf(KaseiJonin.haichiOf(haichi, info.partySize, nil, stage, info.kawari), stage) do
		local position = centers[entry.kyoten]
		if not position then
			warn(`JoninService: {entry.id} のいる拠点 {entry.kyoten} の目印が無いので出さない`)
			continue
		end
		-- 部隊を率いる将は、率いる部隊を置いた位置（先に将のいる拠点では中心からずらしてある。加勢の上忍と、同じ拠点から始まる
		-- 2 隊目からの将。#196）から始める。部隊がまだ無ければ拠点の中心から始め、部隊の位置へ合わせる今までの決まりで寄る
		local hikiiru = if entry.butai then ButaiService.get(entry.butai) else nil
		if hikiiru then
			position = { x = hikiiru.position.x, z = hikiiru.position.z }
		end
		-- 途中で着く将は、着くまで戦場に出さない（#184。TochakuService が着かせる）
		if (tochaku and tochaku.jonin == entry.id) or (entry.butai and machiButai[entry.butai]) then
			tochakuMachi[entry.id] =
				{ entry = entry, position = position, partySize = info.partySize, range = ranges[entry.kyoten] }
			continue
		end
		local jonin = Jonin.new(entry, position, info.partySize)
		table.insert(joninList, jonin)
		if entry.shuryo then
			honjinRangeOf[entry.id] = ranges[entry.kyoten]
		end
		publish(jonin)
	end
end

-- 途中で着く将 id が、まだ戦場に着いていないか（#184）
function JoninService.isTochakuMachi(id: string): boolean
	return tochakuMachi[id] ~= nil
end

-- まだ戦場に着いていない将の配置の項目（個体の雛形を先に作るのに使う）
function JoninService.tochakuMachiList(): { Jonin.Entry }
	local result = {}
	for _, machi in tochakuMachi do
		table.insert(result, machi.entry)
	end
	return result
end

-- 途中で着く将 id を、配置の拠点に出す（#184）。待っていなければ false。
-- tsuyosa は、この出撃の強さの組（#232。無限の追手が出す枠。省くと配置の部隊の組）。体力は、組を決めた後の上限から始める
function JoninService.tochaku(id: string, tsuyosa: string?): boolean
	local machi = tochakuMachi[id]
	if not machi then
		return false
	end
	tochakuMachi[id] = nil
	-- 率いる部隊が先に出ていれば、その位置から始める（待つ部隊は拠点の中心からずらして出す。ButaiService.dasuMachi）
	local butai = if machi.entry.butai then ButaiService.get(machi.entry.butai) else nil
	local position = if butai then { x = butai.position.x, z = butai.position.z } else machi.position
	local jonin = Jonin.new(machi.entry, position, machi.partySize)
	if tsuyosa then
		Jonin.setTsuyosa(jonin, tsuyosa)
		jonin.health = jonin.stats.MaxHealth
	end
	table.insert(joninList, jonin)
	if machi.entry.shuryo then
		honjinRangeOf[machi.entry.id] = machi.range
	end
	publish(jonin)
	-- 登場の印（#336。体を出す側が煙を先に出す）
	local araware = JoninService.arawareOf(id)
	require(ReplicatedStorage.Shared.Tojo).tateru(JoninService.tojo, id, "Tochaku", os.clock(), araware)
	return true
end

-- データの位置を、上忍の歩く速さで dt 秒ぶん target へ進める。target から HomeRadius 以内（間に壁の無い所）に着いたら true。
-- 道の障壁を置いている間は、個体と同じ次の点をたどって壁を回り込み、自分の軍を止める落石の岩の並びを除いた迂回路をたどる
-- （迂回路が無ければその場にとどまる。MichiShohekiService.aruku。置いていなければまっすぐ歩き、岩の手前で止まる）
local function walk(jonin: Jonin.Jonin, target: Jonin.Point, dt: number): boolean
	local x, z, arrived = MichiShohekiService.aruku(
		jonin.position.x,
		jonin.position.z,
		target.x,
		target.z,
		jonin.stats.WalkSpeed * dt,
		Config.Jittaikaken.HomeRadius,
		jonin.gun
	)
	if x ~= jonin.position.x or z ~= jonin.position.z then
		JoninService.setPosition(jonin.id, { x = x, z = z })
	end
	return arrived
end

-- 部隊へ戻る道を、自分の軍を止める落石の岩に切られ、迂回路も無くなった上忍を、今の位置にとどめる（#129 の PM判断
-- 2026-10-22 09:45）。部隊は率いたまま、部隊を失った上忍と同じ合流先の判断（HoshinService）で、今いる側から行ける自分の軍の拠点へ
-- 歩くか、とどまって防備する。部隊へ行けるようになったら（tokeru）部隊へ戻る
local function kirihanasu(jonin: Jonin.Jonin)
	kirihanashiOf[jonin.id] = { x = jonin.position.x, z = jonin.position.z }
	returningOf[jonin.id] = nil
	kikanOf[jonin.id] = nil
	joninKyotenOf[jonin.id] = nil
	kikanRiyuOf[jonin.id] = nil
	kikanIkisakiOf[jonin.id] = nil
	publish(jonin)
end

-- 部隊へ戻る道を切られていた上忍が、部隊へ行けるようになった（岩が消えた・迂回路ができた・部隊が来た）。部隊へ戻る途中にする
local function tokeru(jonin: Jonin.Jonin)
	suteruKirihanashi(jonin.id)
	returningOf[jonin.id] = true
	publish(jonin)
end

-- 部隊の位置へ、帰還の歩き（自分の軍を止める落石の岩を除いた迂回路）で行けるか
local function tsujiru(jonin: Jonin.Jonin, butai: Butai.Butai): boolean
	return MichiShohekiService.tsujiru(
		jonin.position.x,
		jonin.position.z,
		butai.position.x,
		butai.position.z,
		jonin.gun
	)
end

-- 2点の間に、道の障壁の壁も、軍 gun の個体を止める落石の岩の並びも無いか（位置を写してよいか・経由点に着いたか）
local function massugu(gun: Gun.Gun, ax: number, az: number, bx: number, bz: number): boolean
	return MichiShohekiService.mitooshi(ax, az, bx, bz) and not MichiShohekiService.iwaKakaru(ax, az, bx, bz, gun)
end

-- 部隊へ戻る途中の上忍を進める。個体が出ていなければデータの位置を dt 秒ぶん歩かせる（個体は JoninKotaiService が歩かせる）。
-- 部隊の位置から HomeRadius 以内（個体が出ていれば ChaseRadius 以内）に着いたら戻る途中を終え、true を返す（部隊への追従に戻る）。
-- 部隊へ行けなければ（落石の岩に切られ、迂回路も無い）、部隊へ戻る道を切られた上忍にして false を返す
local function walkBack(jonin: Jonin.Jonin, butai: Butai.Butai, dt: number): boolean
	local arrived: boolean
	if kotaiOf[jonin.id] then
		-- 個体は、部隊の位置から追いかける範囲（Kata 節の ChaseRadius）の中で相手と戦うので、
		-- その中に入ったら戻り終えたとみなす（戦っている間に戻る途中のまま残らないように）
		local dx, dz = butai.position.x - jonin.position.x, butai.position.z - jonin.position.z
		arrived = dx * dx + dz * dz <= Config.Kata.ChaseRadius ^ 2
	elseif not tsujiru(jonin, butai) then
		kirihanasu(jonin)
		return false
	else
		arrived = walk(jonin, butai.position, dt)
	end
	if arrived then
		returningOf[jonin.id] = nil
	end
	return arrived
end

-- 部隊を失った上忍（と、部隊へ戻る道を切られた上忍）を、歩いている道筋に沿って進める。個体が出ていなければデータの位置を
-- dt 秒ぶん経由点に沿って歩かせ（経由点の間も walk と同じ歩き方で、壁と自分の軍を止める落石の岩を回り込む）、出ていれば
-- （個体が homeOf の点へ歩く）経由点に 0.5 秒で歩く距離（と HomeRadius）まで、間に壁も岩も無い所で近づいたら次の経由点へ移す
-- （個体が経由点の手前で止まらないように）。着いたら arrive
local function walkKikan(jonin: Jonin.Jonin, dt: number)
	local kikan = kikanOf[jonin.id]
	if not kikan then
		return
	end
	-- 単騎で相手と戦っている間は歩かない（交戦中の部隊と同じ。相手が倒れるか離れたら歩き直す）
	if tankiAiteOf[jonin.id] and not kotaiOf[jonin.id] then
		return
	end
	if kotaiOf[jonin.id] then
		local limit = Config.Jittaikaken.HomeRadius + jonin.stats.WalkSpeed * Config.Butai.MoveInterval
		local point = kikan.points[1]
		while point do
			local dx, dz = point.x - jonin.position.x, point.z - jonin.position.z
			if
				dx * dx + dz * dz > limit * limit
				or not massugu(jonin.gun, jonin.position.x, jonin.position.z, point.x, point.z)
			then
				break
			end
			table.remove(kikan.points, 1)
			point = kikan.points[1]
		end
	else
		local x, z = jonin.position.x, jonin.position.z
		local rest = jonin.stats.WalkSpeed * dt
		while kikan.points[1] and rest > 0 do
			local point = kikan.points[1]
			local arrived: boolean
			x, z, arrived, rest = MichiShohekiService.aruku(x, z, point.x, point.z, rest, 0, jonin.gun)
			if not arrived then
				break
			end
			table.remove(kikan.points, 1)
		end
		if x ~= jonin.position.x or z ~= jonin.position.z then
			JoninService.setPosition(jonin.id, { x = x, z = z })
		end
	end
	if #kikan.points == 0 then
		arrive(jonin, kikan)
	end
end

-- 倒れていない上忍1人を、率いる部隊の位置へ合わせる（follow の中身）
local function followOne(jonin: Jonin.Jonin, dt: number, battle: boolean)
	local id = jonin.butai
	local butai = if id then ButaiService.get(id) else nil
	if butai then
		-- 部隊を失ったときに、上忍の最後に着いた拠点にする
		butaiKyotenOf[jonin.id] = butai.kyoten
	end
	if id and not butai and battle then
		jonin.butai = nil
		returningOf[jonin.id] = nil
		strandedAt[jonin.id] = { x = jonin.position.x, z = jonin.position.z }
		-- 部隊へ戻る道を切られてほかの拠点へ着いていた上忍は、その拠点を最後に着いた拠点のままにする（岩の向こうの、部隊の
		-- 最後に着いた拠点にしない）。歩いている道筋はそのまま、部隊を失った上忍の歩きで続ける
		if not (kirihanashiOf[jonin.id] and joninKyotenOf[jonin.id]) then
			joninKyotenOf[jonin.id] = butaiKyotenOf[jonin.id]
		end
		kirihanashiOf[jonin.id] = nil
		publish(jonin)
	end
	-- 伏兵の奇襲のきっかけの隙の間は、部隊への追従・挑発の目的地・拠点への歩きを止め、個体が出ていなければデータの位置を
	-- 後ずさらせる（個体が出ていれば JoninKotaiService が個体を後ずさらせる。#113）
	local jotai = atozusariOf[jonin.id]
	if jotai and Atozusari.chuOf(jotai, os.clock()) then
		if not kotaiOf[jonin.id] then
			local ichi = Atozusari.ippo(jotai, jonin.position, dt, atozusariTooreru(jonin))
			if ichi.x ~= jonin.position.x or ichi.z ~= jonin.position.z then
				JoninService.setPosition(jonin.id, ichi)
			end
		end
		return
	end
	local override = overrideOf[jonin.id]
	if override then
		local target = if kotaiOf[jonin.id] then nil else override()
		if target then
			walk(jonin, target, dt)
		end
		return
	end
	if not jonin.butai and not jonin.shuryo then
		walkKikan(jonin, dt)
		return
	end
	-- 部隊へ戻る道を切られた上忍は、部隊へ行けるようになるまで、選び直した拠点へ歩くか、とどまる（個体もデータも同じ）
	if butai and kirihanashiOf[jonin.id] then
		if not tsujiru(jonin, butai) then
			walkKikan(jonin, dt)
			return
		end
		tokeru(jonin)
	end
	if not butai or kotaiOf[jonin.id] then
		if butai and kotaiOf[jonin.id] then
			-- 個体が戻る位置（部隊の位置）から離れていて、落石の岩に切られて行けなければ、データと同じく部隊へ戻る道を切られた
			-- 上忍にする（個体を岩へ押し付けて待たせない）
			local dx, dz = butai.position.x - jonin.position.x, butai.position.z - jonin.position.z
			if dx * dx + dz * dz > Config.Jittaikaken.HomeRadius ^ 2 and not tsujiru(jonin, butai) then
				kirihanasu(jonin)
				return
			end
		end
		if butai and returningOf[jonin.id] then
			walkBack(jonin, butai, dt)
		end
		return
	end
	if returningOf[jonin.id] and not walkBack(jonin, butai, dt) then
		return
	end
	if butai.position.x ~= jonin.position.x or butai.position.z ~= jonin.position.z then
		-- 部隊と一緒に動いていた（前の間隔に写した位置のまま）なら、部隊の動きをそのまま写す。離れていた上忍（個体が消えた
		-- 直後など）は、部隊の位置との間に壁か自分の軍を止める落石の岩があれば写さず、部隊へ戻る途中にして通れる道筋を歩かせる
		-- （位置を写して壁や岩を越えない）
		local douki = doukiOf[jonin.id]
		local together = douki ~= nil and douki.x == jonin.position.x and douki.z == jonin.position.z
		if
			not together
			and not massugu(jonin.gun, jonin.position.x, jonin.position.z, butai.position.x, butai.position.z)
		then
			returningOf[jonin.id] = true
			if not walkBack(jonin, butai, dt) then
				return
			end
		end
		jonin.position = { x = butai.position.x, z = butai.position.z }
		publish(jonin)
	end
	doukiOf[jonin.id] = { x = butai.position.x, z = butai.position.z }
end

-- 個体が出ていない上忍のデータの動き（窓口の DumpJoninAruki の ugoki）。伏兵の奇襲のきっかけの隙で後ずさる間は Atozusari（#113）、
-- 首領は Shuryo、挑発で誘い出されている間は Chohatsu、部隊へ戻る途中は Modori、部隊に合わせている間は Tsuiju、
-- 部隊へ戻る道を落石の岩に切られている間は Kirihanashi、部隊を失って拠点へ歩いている間は Kikan、その場にとどまる間は Taiki
local function ugokiOf(jonin: Jonin.Jonin): string
	if atozusariOf[jonin.id] then
		return "Atozusari"
	elseif jonin.shuryo then
		return "Shuryo"
	elseif overrideOf[jonin.id] then
		return if JoninService.tomeruOf(jonin.id) then "Tomeru" else "Chohatsu"
	elseif jonin.butai then
		if kirihanashiOf[jonin.id] then
			return "Kirihanashi"
		end
		return if returningOf[jonin.id] then "Modori" else "Tsuiju"
	end
	return if kikanOf[jonin.id] then "Kikan" else "Taiki"
end

-- 将 id の今の動き（窓口の DumpJoninAruki の ugoki と同じ名前。#447 の留めた将の記録に書く）。いなければ nil
function JoninService.ugokiNameOf(id: string): string?
	local jonin = find(id)
	return if jonin then ugokiOf(jonin) else nil
end

-- 個体が出ていない間にデータの位置が (fromX, fromZ) から今の位置へ動いたことを、窓口の DumpJoninAruki 用に記録する。
-- 2点の間に道の障壁の壁があれば（範囲の外にいた位置から戻るときを含む）、壁を越えた回数に数え、自分の軍を止める落石の岩の
-- 並びがあれば、岩を越えた回数に数える
local function noteAruki(jonin: Jonin.Jonin, fromX: number, fromZ: number)
	local byo = round(os.clock() - startedAt)
	local ugoki = ugokiOf(jonin)
	local x, z = jonin.position.x, jonin.position.z
	local list = arukiOf[jonin.id]
	if not list then
		list = {}
		arukiOf[jonin.id] = list
	end
	table.insert(list, { byo = byo, ugoki = ugoki, x = round(x), z = round(z) })
	while #list > ARUKI_KIROKU_MAX do
		table.remove(list, 1)
	end
	if not MichiShohekiService.mitooshi(fromX, fromZ, x, z) then
		kabegoshiOf[jonin.id] = (kabegoshiOf[jonin.id] or 0) + 1
		kabegoshiReiOf[jonin.id] = {
			byo = byo,
			ugoki = ugoki,
			from = { round(fromX), round(fromZ) },
			to = { round(x), round(z) },
		}
	end
	-- 自分の軍を止める落石の岩の並びを越えたら、岩を越えた回数に数える（#129 の PM判断 2026-10-22 09:45。岩をすり抜けない）
	if MichiShohekiService.iwaKoeru(fromX, fromZ, x, z, jonin.gun) then
		iwagoshiOf[jonin.id] = (iwagoshiOf[jonin.id] or 0) + 1
		iwagoshiReiOf[jonin.id] = {
			byo = byo,
			ugoki = ugoki,
			from = { round(fromX), round(fromZ) },
			to = { round(x), round(z) },
		}
	end
end

-- 伏兵の奇襲のきっかけの隙のうち、AtozusariTime 秒が過ぎたもの（Jikan）と、将が倒れたかいなくなったもの（Gekiha）を終える（#113）
local function updateAtozusari(now: number)
	for id, jotai in table.clone(atozusariOf) do
		local jonin = find(id)
		if not jonin or Jonin.isDefeated(jonin) then
			owaruAtozusari(id, "Gekiha", now)
		elseif not Atozusari.chuOf(jotai, now) then
			owaruAtozusari(id, "Jikan", now)
		end
	end
end

-- 倒れていない上忍を、率いる部隊の位置へ合わせる。戦闘のフェーズで部隊が消えていたら、率いる部隊を外してその場に残す。
-- 目的地を差し替えた上忍と部隊へ戻る途中の上忍は、合わせずに dt 秒ぶん歩かせる。部隊を失った上忍は、道筋があれば歩かせる。
-- 個体として出ている上忍は、個体が位置を決めるので合わせない。個体が出ていない間に動いた位置は記録する（DumpJoninAruki）
local function follow(dt: number)
	local battle = StageService.getPhase() == "Battle"
	for _, jonin in joninList do
		if Jonin.isDefeated(jonin) then
			continue
		end
		local fromX, fromZ = jonin.position.x, jonin.position.z
		local kotai = kotaiOf[jonin.id] == true
		followOne(jonin, dt, battle)
		if not kotai and not kotaiOf[jonin.id] and (jonin.position.x ~= fromX or jonin.position.z ~= fromZ) then
			noteAruki(jonin, fromX, fromZ)
		end
	end
end

-- 上忍と首領が自分の軍の支配エリアの中か、自軍の兵站切断の区域か（#101）を確かめ、変わったら能力値を求め直す。倒れた上忍は外にいるものとする
local function refreshShihaiArea()
	local provider = shihaiAreaProvider
	local setsudanProvider = heitanSetsudanProvider
	for _, jonin in joninList do
		local ikiteiru = not Jonin.isDefeated(jonin)
		local inside = ikiteiru and provider ~= nil and provider(jonin.gun, jonin.position)
		Jonin.setShihaiArea(jonin, inside)
		local setsudan = ikiteiru and setsudanProvider ~= nil and setsudanProvider(jonin.gun, jonin.position)
		Jonin.setHeitanSetsudan(jonin, setsudan)
	end
end

-- 出撃して残っているメンバーの水平の位置（遠くの交戦の倍率 Enkei.baiAt に渡す。#563）
local function enkeiPoints(): { Enkei.Point }
	local points = {}
	for _, member in StageService.getMembers() do
		local root = member.Character and member.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			table.insert(points, { x = root.Position.X, z = root.Position.Z })
		end
	end
	return points
end

local function joninSide(jonin: Jonin.Jonin, butai: Butai.Butai, points: { Enkei.Point }?): Kosen.JoninSide
	return {
		gun = jonin.gun,
		health = jonin.health,
		attack = jonin.stats.Attack,
		defense = jonin.stats.Defense,
		shiki = butai.shiki,
		-- 遠くの交戦の倍率（#563）
		songaiBai = Enkei.baiAt(jonin.position, points or enkeiPoints()),
	}
end

-- 部隊 butaiId を率いて、上忍同士の戦いに加われる上忍（部隊を率いている・倒れていない・部隊から離れていない）。いなければ nil
local function joninOfButai(butaiId: string): string?
	local butai = ButaiService.get(butaiId)
	local other = if butai and butai.jonin then find(butai.jonin) else nil
	if not other or other.butai ~= butaiId or Jonin.isDefeated(other) or isAway(other.id) then
		return nil
	end
	return other.id
end

-- 交戦中の部隊どうしが両方とも上忍に率いられていれば、上忍同士を dt 秒戦わせる。戦闘のフェーズの外では戦わせない。
-- 部隊から離れている上忍（目的地を差し替えているか、部隊へ戻る途中）は戦わせない。
-- 上忍ごとに攻撃を向ける相手の上忍を1人選び（最初の相手の上忍を先に、引けなければ交戦の相手すべてから。Kosen.joninNerai）、
-- 片方向の攻撃を1回ずつ、間隔の始めの体力・攻撃・防御・士気で一度に数える（Kosen.joninSenjoStep）。
-- #89 の PM判断 2026-10-23「攻撃される側を1人に限定しない」で、2人の上忍が1人の上忍を同時に攻めてよい。攻められた上忍の攻撃は
-- 自分が選んだ1人へだけ向き、相手の数だけ写さない（前の 28d9f26 は1人の上忍が1回に入る組を1つにしていて、加勢した上忍が
-- 余って戦わなかった）。
-- 攻撃される将の体が出ている組は数えない（#650。本人 2026-12-26。見えている将の体力は型が当たった時だけ減る。
-- Kosen.joninDataNerai）。攻撃した相手（joninAite）はそのまま書き、攻撃してきた上忍（joninKogekisha。データの損害の名札）は
-- 数えた組だけで書く
-- 窮地の「頭だけ」の行の、伏兵の頭と囲まれた将の組（kakomiKumi。#665）は、どちらかの隊が尽きて交戦の組が無くなっても足す
-- （Kosen.kumiTasu。式も、体が出ている将をデータで減らさない決まりも同じ。部隊の無い側の士気は軍全体の士気）
local function fightJonin(dt: number)
	table.clear(joninAiteOf)
	table.clear(joninKogekishaOf)
	if StageService.getPhase() ~= "Battle" or dt <= 0 then
		return
	end
	local koho: { Kosen.JoninKoho } = {}
	for _, jonin in joninList do
		local butaiId = jonin.butai
		if butaiId and not Jonin.isDefeated(jonin) and not isAway(jonin.id) and ButaiService.get(butaiId) then
			table.insert(koho, { id = jonin.id, aite = ButaiService.aiteListOf(butaiId) })
		end
	end
	-- 伏兵の奇襲のきっかけの隙の間の上忍は攻撃しない（攻撃を向ける組を外す。攻められる組は残す。#113）
	local kumiatta = Kosen.kumiTasu(
		Kosen.joninNerai(koho, joninOfButai),
		JoninService.kakomiKumi,
		function(id: string): boolean
			local jonin = find(id)
			return jonin ~= nil and not Jonin.isDefeated(jonin) and not isAway(id)
		end
	)
	local nerai = Atozusari.neraiOf(kumiatta, JoninService.isAtozusari)
	local sides: { [string]: Kosen.JoninSide } = {}
	local points = enkeiPoints()
	local kumiNaka: { [string]: boolean } = {}
	for kashira, sho in JoninService.kakomiKumi do
		kumiNaka[kashira], kumiNaka[sho] = true, true
	end
	for _, pair in nerai do
		for _, id in { pair.a, pair.b } do
			local jonin = if sides[id] then nil else find(id)
			local butai = if jonin and jonin.butai then ButaiService.get(jonin.butai) else nil
			if jonin and butai then
				sides[id] = joninSide(jonin, butai, points)
			elseif jonin and kumiNaka[id] then
				-- 隊の尽きた、窮地の頭か囲まれた将（#665）
				local side = JoninService.sideOf(jonin)
				side.songaiBai = Enkei.baiAt(jonin.position, points)
				sides[id] = side
			end
		end
		joninAiteOf[pair.a] = pair.b
	end
	local data = Kosen.joninDataNerai(nerai, JoninService.isKotai)
	for _, pair in data do
		local kogekisha = joninKogekishaOf[pair.b] or {}
		table.insert(kogekisha, pair.a)
		joninKogekishaOf[pair.b] = kogekisha
	end
	local health = Kosen.joninSenjoStep(sides, data, dt)
	-- 倒れた上忍の決着（部隊の士気を下げるなど）で並びが変わっても、上忍の並びの順に1回ずつ書く
	for _, jonin in table.clone(joninList) do
		local value = health[jonin.id]
		if value and value ~= jonin.health and not Jonin.isDefeated(jonin) then
			JoninService.setHealth(jonin.id, value, nil, JoninHidame.keisanOf(nil, joninKogekishaOf[jonin.id]))
		end
	end
end

-- 単騎の上忍の士気（軍全体の士気。関数が無ければ、出撃しているステージと軍の開始時の値。Shiki.shokiOf。#235）
local function tankiShikiOf(gun: Gun.Gun): number
	local provider = shikiProvider
	if provider then
		local ok, value = pcall(provider, gun)
		if ok and type(value) == "number" then
			return value
		end
	end
	return Shiki.shokiOf(StageService.getStage(), gun)
end

-- 将か首領 jonin の、将どうしの計算に渡す今の値（士気は軍全体の士気。遠くの交戦の倍率は掛けない。#654）
function JoninService.sideOf(jonin: Jonin.Jonin): Kosen.JoninSide
	return {
		gun = jonin.gun,
		health = jonin.health,
		attack = jonin.stats.Attack,
		defense = jonin.stats.Defense,
		shiki = tankiShikiOf(jonin.gun),
	}
end

local function tankiSide(jonin: Jonin.Jonin, points: { Enkei.Point }?): Kosen.JoninSide
	return {
		gun = jonin.gun,
		health = jonin.health,
		attack = jonin.stats.Attack,
		defense = jonin.stats.Defense,
		shiki = tankiShikiOf(jonin.gun),
		-- 遠くの交戦の倍率（#563）
		songaiBai = Enkei.baiAt(jonin.position, points or enkeiPoints()),
	}
end

-- 部隊 butaiId の下忍の個体が、単騎の上忍 id の個体へ当てる1撃の威力（上忍の防御で軽減する前。Tanki.semeDamage。#102 の
-- PM判断 2026-10-23 13:45）。個体どうしの1撃と同じく、部隊の士気・支配エリアと軍の強さ（Kotaisen.strengthOf）に、上忍の軍全体の
-- 士気との差の倍率を掛ける。軽減と体力の減りは damage が受け持つ。上忍か部隊がいないか、上忍が倒れていれば nil。
-- 付いてくる人物の部隊（ButaiService.goeiOf。Stages.luau の goeiButai のステージにだけある）の下忍は、人物の 1 撃と同じ小さい
-- 決まった威力（Tsuiju 節の Shinro の GoeiHeiShoDamage。#159 の PM判断 2026-11-29 20:11。将を倒す主役はプレイヤーのまま）で、
-- 人物の型・単発の攻撃と同じく将の残りの体力を 1 より下へ減らさない（Tsuiju.shoHeDamageOf。とどめはプレイヤーに残す。#214）。
-- 残りが 1 以下なら nil（当てない。斬りは空振りになり、光・音・のけぞりも出さない）。軍団の部隊と砦の守備の下忍の 1 撃は
-- 今までどおりとどめを刺せる。同行する首領の直属の部隊（部隊の主が同じ軍の将。TsuijuService の dokoButaiSusumeru）も、
-- 味方軍の将の側なので今までどおり（小さい威力のままで、とどめは刺せる）
function JoninService.semeDamageOf(id: string, butaiId: string): number?
	local jonin = find(id)
	local butai = ButaiService.get(butaiId)
	if not jonin or not butai or Jonin.isDefeated(jonin) then
		return nil
	end
	local goei = ButaiService.goeiOf(butaiId)
	if goei ~= nil then
		local power = Config.Tsuiju.Shinro.GoeiHeiShoDamage
		local nushi = find(goei)
		if nushi and nushi.gun == butai.gun then
			return power
		end
		local ryo = Tsuiju.shoHeDamageOf(jonin.health, power)
		return if ryo > 0 then ryo else nil
	end
	return Tanki.semeDamage({
		heisu = butai.heisu,
		shiki = butai.shiki,
		strength = Kotaisen.strengthOf(butai.gun),
		shihaiArea = ButaiService.shihaiAreaOf(butai),
		setsudan = ButaiService.heitanSetsudanOf(butai),
	}, tankiSide(jonin))
end

-- 部隊を失った上忍が、段の効果 TaiIdo で自分の軍の拠点へ退く途中かを返す関数（#657。HoshinService が起動の時に入れる）
JoninService.shirizokuKa = nil :: ((id: string) -> boolean)?
-- 首領が、段の効果 ShuryoIdo の欄 chokko で、着くまで途中で戦わずに歩いている間かを返す関数（#682。ShuryoIdoService が起動の時に
-- 入れ、HoshinService が引く。HoshinService から ShuryoIdoService を require すると循環するため）
JoninService.shuryoTochuKa = nil :: ((id: string) -> boolean)?

-- 単騎で戦う上忍のうち、データの上で戦わせる上忍か（個体として出ていないか、出ていても個体が実際に戦っていない。
-- Tanki.fightsInData）
local function tankiFighter(jonin: Jonin.Jonin): boolean
	-- 段の効果 TaiIdo で自分の軍の拠点へ退く途中なら、相手がいても足を止めない（#657。隊が範囲に入るまで交戦を待つのと同じ）
	local shirizoku = JoninService.shirizokuKa
	if shirizoku and shirizoku(jonin.id) then
		return false
	end
	return Tanki.fightsInData(JoninService.isTanki(jonin.id), kotaiOf[jonin.id] == true, kotaiNeraiOf[jonin.id] == true)
end

-- 軍 gun の単騎の上忍か伏兵部隊と相手の間を隔てる、落石の岩の並びと、道の障壁の壁を見通す関数（#114 の PM判断 2026-10-27 15:48
-- 「既存の見通し判定を使う最小修正」）。FukuheiService の mitooshiOf（伏兵の奇襲・追撃の交戦・隙・設置の判定）と同じ見方で、岩か壁かを
-- 分けて返す。岩は gun か相手の軍を止める岩の並び（岩は両軍を止めるので、今はどの岩も）、壁は道の障壁を置いている間だけ
-- （MichiShohekiService.mitooshi。置いていなければ nil）
local function saegiruOf(gun: Gun.Gun): ({ Rakuseki.Narabi }, Tanki.Mitooshi?)
	local iwa = table.clone(ButaiService.iwaOf(gun))
	for _, narabi in ButaiService.iwaOf(Gun.opponentOf(gun)) do
		table.insert(iwa, narabi)
	end
	return iwa, if MichiShohekiService.isActive() then MichiShohekiService.mitooshi else nil
end

-- 伏兵部隊 butaiId が追っている将を、この間隔にデータの上で攻めるか（fightTsuigeki の決まり。#113・#114）。攻めるなら true と将と
-- 部隊。交戦の距離の内でも間を落石の岩か道の障壁の壁が隔てれば、false と将と部隊と隔てたもの（Tanki.tsuigekiSemeOf）。距離の外なら
-- false と将と部隊。追っていないか、攻めない将（倒れた・首領・部隊を率いる・同じ軍・個体が実際に戦っている）か、部隊の兵が 0 か
-- 潜んでいれば false だけ
local function tsuigekiSemeru(butaiId: string): (boolean, Jonin.Jonin?, Butai.Butai?, Tanki.Saegiri?)
	local joninId = tsuigekiOf[butaiId]
	local jonin = if joninId then find(joninId) else nil
	local butai = if jonin then ButaiService.get(butaiId) else nil
	if
		not jonin
		or not butai
		or Jonin.isDefeated(jonin)
		or jonin.shuryo
		or jonin.butai ~= nil
		or butai.gun == jonin.gun
		or butai.heisu <= 0
		or butai.fukuhei
	then
		return false, nil, nil, nil
	end
	if kotaiOf[jonin.id] and kotaiNeraiOf[jonin.id] then
		return false, nil, nil, nil
	end
	-- 間を落石の岩か道の障壁の壁が隔てる将は攻めない（#114 の PM判断 2026-10-24 15:45・2026-10-27 15:48。岩越し・壁越しに削らない）
	local iwa, kabe = saegiruOf(butai.gun)
	local semeru, saegiri = Tanki.tsuigekiSemeOf(butai.position, jonin.position, Config.Kosen.StartDistance, iwa, kabe)
	return semeru, jonin, butai, saegiri
end

-- 単騎で戦う上忍（#181 の PM判断 2026-10-22 18:42）を、交戦の距離に入った一番近い相手の部隊か単騎の相手の上忍と dt 秒戦わせる。
-- 間を落石の岩が隔てる相手は選ばない（#114 の PM判断 2026-10-24 15:45。Tanki.aiteOf）。道の障壁を置いている間は、間を壁が隔てる
-- 相手も選ばない（#114 の PM判断 2026-10-27 15:48。追う伏兵部隊と壁越しに互いに削らない。ほかの相手も同じに見る。saegiruOf）。
-- 上忍ごとに相手を1つ選び、上忍を選んだら片方向に1回だけ攻める（#102 の PM判断 2026-10-28 09:45 の4「攻撃する側は1更新1回、
-- 攻められる側の人数制限なし」。部隊と戦っている上忍も、相手の単騎の上忍に攻められる。攻められた上忍は選んだ相手と戦い続け、
-- 反撃しない。TankiSenjo.step）。戦闘のフェーズの外では戦わせない。部隊の兵は changeHeisu で減らし（heisuLost を出すので、
-- 拠点の耐久と帳簿の損耗も数える）、上忍の体力は setHealth で減らす（0 なら倒れる）。兵も体力も足さない。伏兵の奇襲のきっかけの
-- 隙の間の上忍は、相手を選んで削られるが、相手を削らない（#113）。部隊が上忍を削る力は、部隊の押す力を、部隊どうしの交戦の相手の
-- 部隊（ButaiService.kosenAiteSuOf）と、その部隊を選んだ上忍と、伏兵の追撃で加勢する将（tsuigekiSemeru）の数で分けた1つ分
-- （#102 の PM判断 2026-10-28 11:45「同じ部隊の同じ時間分の攻撃能力を複製しない」。TankiSenjo.step）。部隊の押す力は、兵のうち
-- 個体戦の担当（ButaiService.kirikomiOf）だけを除いた兵で求める（#102 の PM判断 2026-10-28 13:45）
local function fightTanki(dt: number)
	local points = enkeiPoints()
	table.clear(tankiSaegirareOf)
	table.clear(tankiKogekishaOf)
	table.clear(tankiWariaiOf)
	table.clear(tankiKirikomiOf)
	if StageService.getPhase() ~= "Battle" or dt <= 0 then
		table.clear(tankiAiteOf)
		return
	end
	local list: { TankiSenjo.Jonin } = {}
	for _, jonin in joninList do
		if not tankiFighter(jonin) then
			tankiAiteOf[jonin.id] = nil
			continue
		end
		-- 間を落石の岩が隔てる相手とは戦わない。もう戦っていた相手との間に岩が来たら、ここで戦うのをやめる（#114 の PM判断
		-- 2026-10-24 15:45）。道の障壁の壁も同じ（#114 の PM判断 2026-10-27 15:48）
		local iwa, kabe = saegiruOf(jonin.gun)
		table.insert(list, {
			id = jonin.id,
			side = tankiSide(jonin, points),
			position = { x = jonin.position.x, z = jonin.position.z },
			mae = tankiAiteOf[jonin.id],
			tomaru = JoninService.isAtozusari(jonin.id),
			iwa = iwa,
			kabe = kabe,
			-- 撤退か突破で行き先へ歩く単騎の上忍と、離れた相手とは戦わない。今の相手が離れた相手なら、ここで戦うのをやめて歩き出す
			-- （#102 の PM判断 2026-10-28 09:45 の2）
			hanare = hanareOf(jonin.id),
		})
	end
	if #list == 0 then
		return
	end
	local butaiList: { TankiSenjo.Butai } = {}
	for _, butai in ButaiService.list() do
		-- 交戦を待つ付いてくる人物の部隊（#159）は、単騎の将の相手にもしない（出撃メンバーが近くにいる間だけ戦う）
		if butai.heisu > 0 and not butai.fukuhei and not ButaiService.kosenMachiOf(butai.id) then
			-- 伏兵の追撃でこの間隔に攻める将も、部隊の押す力を分ける数に入れる（加勢は fightTsuigeki が削る）
			local semeru, oikake = tsuigekiSemeru(butai.id)
			table.insert(butaiList, {
				id = butai.id,
				gun = butai.gun,
				position = { x = butai.position.x, z = butai.position.z },
				side = {
					heisu = butai.heisu,
					shiki = butai.shiki,
					strength = Config.Kosen.GunStrength[butai.gun],
					shihaiArea = ButaiService.shihaiAreaOf(butai),
					setsudan = ButaiService.heitanSetsudanOf(butai),
					-- ほかの相手と個体どうしで斬り合う兵は、将を削る力に入れない（#102 の PM判断 2026-10-28 13:45）
					kirikomi = ButaiService.kirikomiOf(butai.id),
					-- 遠くの交戦の倍率（#563）
					songaiBai = Enkei.baiAt(butai.position, points),
				},
				kosenSu = ButaiService.kosenAiteSuOf(butai.id),
				oikake = if semeru and oikake then oikake.id else nil,
			})
		end
	end
	local result = TankiSenjo.step(list, butaiList, dt, Config.Kosen.StartDistance)
	for _, item in list do
		tankiAiteOf[item.id] = result.aite[item.id]
		tankiSaegirareOf[item.id] = result.saegirare[item.id]
		tankiKogekishaOf[item.id] = result.kogekisha[item.id]
		tankiWariaiOf[item.id] = result.wariai[item.id]
		tankiKirikomiOf[item.id] = result.kirikomi[item.id]
	end
	-- 減った兵と体力は、相手の記録を書いた後に、部隊の並びと上忍の並びの順に1回ずつ反映する
	for _, item in butaiList do
		local loss = result.loss[item.id]
		if loss then
			ButaiService.changeHeisu(item.id, -loss, nil, nil, { shurui = "Tanki" })
		end
	end
	for _, item in list do
		local health = result.health[item.id]
		if health then
			local aite = tankiAiteOf[item.id]
			JoninService.setHealth(
				item.id,
				health,
				nil,
				JoninHidame.keisanOf(if aite and aite.kind == "Butai" then aite.id else nil, tankiKogekishaOf[item.id])
			)
		end
	end
end

-- きっかけの敵将を追う伏兵部隊（#113 の PM判断 2026-10-24 00:40）に、交戦の距離の内にいる部隊を率いない将（首領は除く）を dt 秒攻めさせる。
-- 間を落石の岩が隔てる将は攻めない（#114 の PM判断 2026-10-24 15:45）。道の障壁を置いている間は、間を壁が隔てる将も攻めない（#114 の
-- PM判断 2026-10-27 15:48「伏兵部隊と単騎将の間が既存の岩または道の障壁の壁で隔てられている間は、データ上も壁越しに将を削らない。
-- 障害物がなくなれば既存の追撃判定へ戻す」。Tanki.tsuigekiSemeOf、見方は saegiruOf）。隔てて攻めなかったことは記録の saegirare。
-- 将が戦う相手にその伏兵部隊を選んでいれば、単騎の戦い（fightTanki）でもう互いに戦ったので記録だけ。ほかの相手を選んでいるか、
-- 単騎の様子を渡されていない将は、加勢として将の体力だけを削る（Tanki.kaseiDamage。伏兵部隊の兵のうち個体戦の担当は除く。
-- #102 の PM判断 2026-10-28 13:45）。個体が実際に戦っている将はデータの上で削らない（個体の戦いに任せる。fightTanki と同じ）。戦闘のフェーズの外では攻めさせない。体力は setHealth で減らす（0 なら倒れる）
local function fightTsuigeki(dt: number)
	table.clear(tsuigekiKogekiOf)
	if StageService.getPhase() ~= "Battle" or dt <= 0 then
		return
	end
	local butaiIds: { string } = {}
	for butaiId in tsuigekiOf do
		table.insert(butaiIds, butaiId)
	end
	table.sort(butaiIds)
	for _, butaiId in butaiIds do
		local semeru, jonin, butai, saegiri = tsuigekiSemeru(butaiId)
		if not jonin or not butai then
			continue
		end
		if saegiri then
			tsuigekiKogekiOf[butaiId] = { jonin = jonin.id, kasei = false, damage = nil, saegirare = saegiri }
			continue
		end
		if not semeru then
			continue
		end
		local aite = tankiAiteOf[jonin.id]
		if aite and aite.kind == "Butai" and aite.id == butaiId then
			tsuigekiKogekiOf[butaiId] = { jonin = jonin.id, kasei = false, damage = nil }
			continue
		end
		-- 部隊の押す力は、部隊どうしの交戦の相手の部隊と、この部隊を選んだ単騎の上忍と、加勢する将の数で分ける（#102 の PM判断
		-- 2026-10-28 11:45。fightTanki で将がこの部隊を選んだときと同じ数）
		local _, wariai =
			Kosen.wariaiOf(ButaiService.kosenAiteSuOf(butaiId), TankiSenjo.kazuOf(tankiAiteOf, butaiId, jonin.id))
		-- ほかの相手と個体どうしで斬り合う兵は、加勢の押す力に入れない（#102 の PM判断 2026-10-28 13:45。fightTanki と同じ）
		local side: Kosen.Side = {
			heisu = butai.heisu,
			shiki = butai.shiki,
			strength = Config.Kosen.GunStrength[butai.gun],
			shihaiArea = ButaiService.shihaiAreaOf(butai),
			setsudan = ButaiService.heitanSetsudanOf(butai),
			kirikomi = ButaiService.kirikomiOf(butaiId),
		}
		local damage = Tanki.kaseiDamage(tankiSide(jonin), side, dt, wariai)
		local kirikomi = Tanki.kirikomiOf(side)
		tsuigekiKogekiOf[butaiId] = {
			jonin = jonin.id,
			kasei = true,
			damage = damage,
			kirikomi = if kirikomi > 0 then kirikomi else nil,
		}
		if damage > 0 then
			JoninService.setHealth(jonin.id, jonin.health - damage, nil, JoninHidame.keisanOf(butaiId, nil))
		end
	end
end

-- 部隊 butaiId が最後の間隔に削った単騎の上忍の数（単騎の戦いでその部隊を選んだ上忍と、伏兵の追撃で加勢した将。TankiSenjo.kazuOf）。
-- ButaiService が部隊どうしの交戦の押す力から将へ向けた分を除くのに使う（Kosen.Side の tankiSu。#102 の PM判断 2026-10-28 11:45）
local function tankiSuOf(butaiId: string): number
	local kogeki = tsuigekiKogekiOf[butaiId]
	return TankiSenjo.kazuOf(tankiAiteOf, butaiId, if kogeki and kogeki.kasei then kogeki.jonin else nil)
end

-- 窓口の DamageJonin で反応を付けるときの、吹き飛ばす強さ（技の Knockback と同じ。刀セットの C1 ほど）
local DEBUG_KNOCKBACK = 50

-- 窓口の DumpJonin の、隙の間の将の様子（隙の間でなければ nil。#113）
local function describeAtozusari(id: string, now: number): { [string]: any }?
	local jotai = atozusariOf[id]
	if not jotai or not Atozusari.chuOf(jotai, now) then
		return nil
	end
	return {
		nokori = round(Atozusari.nokoriOf(jotai, now)),
		aruita = round(jotai.aruita),
		tomatta = if jotai.tomatta then true else nil,
		hidan = round(jotai.hidan),
		fukuhei = jotai.fukuhei,
	}
end

-- 窓口の DumpJonin の、最後に終えた隙の記録。終えてからの秒 ago を添える（#113。無ければ nil）
local function describeAtozusariOwari(id: string, now: number): { [string]: any }?
	local owari = atozusariOwariOf[id]
	if not owari then
		return nil
	end
	return {
		riyu = owari.riyu,
		byo = owari.byo,
		aruita = owari.aruita,
		tomatta = owari.tomatta,
		hidan = owari.hidan,
		fukuhei = owari.fukuhei,
		ago = round(now - owari.at),
	}
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpJonin",
		"",
		"出撃したステージの上忍と首領（体力・攻撃・防御・強さの組 tsuyosa（#232。組の倍率は kihon に入る）・登場の印の最後の出来事 tojo"
			.. "（#336。<Tochaku|Saiki>:<Tatsu 印が立った|Kemuri 煙を出した|Dasu 煙の後に体を出した|Suteru 見える所でなく捨てた>）・支配エリアの中か・秘計の効果の補正・個体として出ているか・毒の残り秒数・"
			.. "差し替えた目的地・部隊へ戻る途中か・位置。部隊を失った上忍は、複製した状態 jotai・理由 riyu・合流先 ikisaki と、"
			.. "最後に着いた拠点 joninKyoten・歩いて向かっている拠点と残りの経由点の数 kikan・とどまる位置 stranded。部隊へ戻る道を"
			.. "落石の岩に切られた上忍（#129）は、とどまる位置 kirihanashi・歩いている拠点 kikan・着いた拠点 joninKyoten。単騎で戦う"
			.. "上忍（#181）は、様子 tanki（Zoen 増援・Totsugeki 突撃・Toppa 突破）と戦っている相手 tankiAite と、交戦の距離の内に"
			.. "いたのに隔てられて選ばなかった相手 tankiSaegirare（kind・id・隔てたもの saegirare（Iwa 落石の岩・Kabe 道の障壁の壁）。"
			.. "#114）と、最後の間隔に攻撃してきた相手の単騎の上忍の並び tankiKogekisha（互いに選び合った相手も入る。#102）と、戦った部隊の"
			.. "押す力のうち自分へ向いた割合 tankiWariai（部隊がほかの部隊と交戦しているか、ほかの将も削っていて分けたときだけ。#102）と、"
			.. "戦った部隊が自分を削る力から除いた個体戦の担当の兵の数 tankiKirikomi（ほかの相手と個体どうしで斬り合う兵。除いたときだけ。#102）。個体が実際に戦っている"
			.. "（型で狙う相手を持つか、下忍の個体に斬りかかられている。単騎ならデータの上で戦わない）上忍は kotaiNerai。部隊を率いる上忍は、"
			.. "部隊の交戦で最後の間隔に上忍同士の戦いで攻撃した相手の上忍 joninAite と、攻撃してきた上忍の並び joninKogekisha（#89。自分の体が出ている間は、データの上で数えないので無い。#650）。"
			.. "伏兵の奇襲のきっかけで攻撃せずに後ずさる隙の間の将（#113）は atozusari（残りの秒 nokori・後ずさった距離 aruita・最後の一歩を"
			.. "壁か岩か範囲の外で止められたか tomatta・隙の間に受けたダメージ hidan・きっかけの伏兵部隊 fukuhei）、隙を終えた将は"
			.. "atozusariOwari（理由 riyu は Jikan 秒が過ぎた・Gekiha 倒れた・Madoguchi 窓口で外した、隙の秒 byo・aruita・tomatta・hidan・きっかけの伏兵部隊 fukuhei・終えてからの秒 ago））を"
			.. " JSON で返す",
		function()
			local result = {}
			local now = os.clock()
			for _, jonin in joninList do
				local hikeiHosei = {}
				for hikeiId in jonin.hikeiHosei do
					table.insert(hikeiHosei, hikeiId)
				end
				table.sort(hikeiHosei)
				local poison = poisonOf[jonin.id]
				local mokutekichi = if overrideOf[jonin.id] then JoninService.homeOf(jonin.id) else nil
				local state = folder:FindFirstChild(jonin.id)
				local kikan = kikanOf[jonin.id]
				local stranded = if jonin.butai then nil else strandedAt[jonin.id]
				local kirihanashi = if jonin.butai then kirihanashiOf[jonin.id] else nil
				table.insert(result, {
					id = jonin.id,
					name = jonin.displayName,
					gun = jonin.gun,
					shuryo = jonin.shuryo,
					butai = jonin.butai,
					kyoten = jonin.kyoten,
					health = round(jonin.health),
					maxHealth = round(jonin.stats.MaxHealth),
					attack = round(jonin.stats.Attack),
					defense = round(jonin.stats.Defense),
					walkSpeed = round(jonin.stats.WalkSpeed),
					attackSpeed = round(jonin.stats.AttackSpeed),
					kihon = Stats.npcBaseOf(jonin.shuryo, jonin.id, jonin.tsuyosa),
					tsuyosa = jonin.tsuyosa,
					-- 登場の印の最後の出来事（#336。<Tochaku|Saiki>:<Tatsu|Kemuri|Dasu|Suteru>。登場していない将は無し）
					tojo = JoninService.tojo.saigo[jonin.id],
					shihaiArea = jonin.shihaiArea,
					heitanSetsudan = if jonin.heitanSetsudan then true else nil,
					hikeiHosei = if #hikeiHosei > 0 then hikeiHosei else nil,
					kotai = if kotaiOf[jonin.id] then true else nil,
					poison = if poison
						then math.max(
							round(poison.nextTick - os.clock() + (poison.ticks - 1) * Config.Poison.Interval),
							0
						)
						else nil,
					mokutekichi = if mokutekichi then { round(mokutekichi.x), round(mokutekichi.z) } else nil,
					returning = if returningOf[jonin.id] then true else nil,
					position = { round(jonin.position.x), round(jonin.position.z) },
					-- 部隊を失った上忍（#102）
					jotai = if state then state:GetAttribute("Jotai") else nil,
					riyu = if state then state:GetAttribute("Riyu") else nil,
					-- 行き先の名前は Attribute に名前の符号で書いてある（#392）。窓口へは日本語の名前で返す
					ikisaki = if state then Moji.tokuMoshi(state:GetAttribute("Ikisaki"), Moji.KITEI) else nil,
					joninKyoten = if jonin.butai and not kirihanashi then nil else joninKyotenOf[jonin.id],
					kikan = if kikan then { kyoten = kikan.kyoten, points = #kikan.points } else nil,
					stranded = if stranded then { round(stranded.x), round(stranded.z) } else nil,
					-- 部隊へ戻る道を落石の岩に切られた上忍（#129）
					kirihanashi = if kirihanashi then { round(kirihanashi.x), round(kirihanashi.z) } else nil,
					-- 単騎で戦う上忍（#181 の PM判断 2026-10-22 18:42）の様子（Totsugeki・Toppa）と、戦っている相手
					tanki = tankiOf[jonin.id],
					tankiAite = JoninService.tankiAiteOf(jonin.id),
					-- 最後の間隔に交戦の距離の内にいたのに、岩か道の障壁の壁に隔てられて戦う相手に選ばなかった相手（#114 の
					-- PM判断 2026-10-27 15:48）
					tankiSaegirare = tankiSaegirareOf[jonin.id],
					-- 最後の間隔に片方向に攻撃してきた相手の単騎の上忍（#102 の PM判断 2026-10-28 09:45 の4）
					tankiKogekisha = tankiKogekishaOf[jonin.id],
					-- 最後の間隔に戦った部隊の押す力のうち、自分へ向いた割合（分けたときだけ。#102 の PM判断 2026-10-28 11:45）
					tankiWariai = if tankiWariaiOf[jonin.id]
						then math.round(tankiWariaiOf[jonin.id] * 100) / 100
						else nil,
					-- 最後の間隔に戦った部隊が自分を削る力から除いた、個体戦の担当の兵の数（除いたときだけ。#102 の PM判断
					-- 2026-10-28 13:45）
					tankiKirikomi = tankiKirikomiOf[jonin.id],
					-- 個体が型で狙う相手を持っているか（単騎の上忍は、この間だけデータの上で戦わない。#102・#181）
					kotaiNerai = if kotaiNeraiOf[jonin.id] then true else nil,
					-- 部隊の交戦で、最後の間隔に上忍同士の戦いで攻撃した相手の上忍と、攻撃してきた上忍（#89）
					joninAite = joninAiteOf[jonin.id],
					joninKogekisha = joninKogekishaOf[jonin.id],
					-- 伏兵の奇襲のきっかけの隙（#113）と、最後に終えた隙
					atozusari = describeAtozusari(jonin.id, now),
					atozusariOwari = describeAtozusariOwari(jonin.id, now),
				})
			end
			return HttpService:JSONEncode(result)
		end
	)
	DebugCommand.register(
		"DumpJoninAruki",
		"[キャラクター ID]",
		"上忍と首領のデータの歩き（#129。道の障壁を置いているか shoheki と、上忍ごとの個体として出ているか kotai・動き ugoki"
			.. "（Tsuiju・Modori・Kirihanashi・Chohatsu・持ち場に留めている Tomeru #447・Kikan・Taiki・Shuryo・伏兵の奇襲のきっかけの隙で後ずさる Atozusari。#113）・"
			.. "位置・範囲の中か naka・行き先 ikisaki・壁と自分の軍を止める落石の岩を回り込む次の点 tsugi・残りの経由点 keiyuten・"
			.. "個体が出ていない間の最近の位置 kiseki（出撃からの秒・動き・x・z）と、その間に位置が壁を越えた回数 kabegoshi と最後の記録 kabegoshiRei、落石の岩の並びを越えた回数 iwagoshi と"
			.. "最後の記録 iwagoshiRei。部隊を率いる上忍は、部隊の位置へ岩を除いた迂回路で行けるか tsujiru。部隊へ戻る道を切られた上忍"
			.. "（Kirihanashi）と部隊を失った上忍は、歩いている拠点 kikanSaki・理由 riyu・とどまる位置 todomaru）を JSON で返す。"
			.. "持ち場に留めている将（#447）は tomeru（持ち場 x・z・半径 hankei・番の始めに移すかを決めていないか utsushiMachi）と、"
			.. "留めた記録 tomeruKiroku（Utsushi・Torikaeshi・持ち場の外へ出た Deta とその時の様子。放した後も残る）。"
			.. "ID を渡すとその上忍だけ",
		function(only)
			local list = {}
			for _, jonin in joninList do
				if (only ~= nil and jonin.id ~= only) or Jonin.isDefeated(jonin) then
					continue
				end
				local x, z = jonin.position.x, jonin.position.z
				local ikisaki: Jonin.Point? = nil
				local override = overrideOf[jonin.id]
				local kikan = kikanOf[jonin.id]
				local butai = if jonin.butai then ButaiService.get(jonin.butai) else nil
				local kirihanashi = if jonin.butai then kirihanashiOf[jonin.id] else nil
				if override then
					ikisaki = override()
				elseif kikan then
					ikisaki = kikan.points[1]
				elseif kirihanashi then
					ikisaki = kirihanashi
				elseif jonin.butai then
					ikisaki = if butai then butai.position else nil
				else
					ikisaki = JoninService.homeOf(jonin.id)
				end
				local tsugi: { number }? = nil
				if ikisaki then
					-- データの歩き・個体の戻る歩きと同じ決まり（挑発・部隊へ戻る・拠点へ歩く上忍も、戻る位置へ歩く首領も、自分の軍を
					-- 止める落石の岩を見る。首領は #226 の PM判断 2026-12-01。前は首領だけ見なかった）
					local tx, tz = MichiShohekiService.nextPoint(x, z, ikisaki.x, ikisaki.z, jonin.gun)
					tsugi = { round(tx), round(tz) }
				end
				local todomaru = kirihanashi or (if jonin.butai then nil else strandedAt[jonin.id])
				local keiyuten = {}
				for _, point in if kikan then kikan.points else {} do
					table.insert(keiyuten, { round(point.x), round(point.z) })
				end
				local kiseki = {}
				for _, item in arukiOf[jonin.id] or {} do
					table.insert(kiseki, { item.byo, item.ugoki, item.x, item.z })
				end
				local rei = kabegoshiReiOf[jonin.id]
				table.insert(list, {
					id = jonin.id,
					name = jonin.displayName,
					gun = jonin.gun,
					kotai = kotaiOf[jonin.id] == true,
					ugoki = ugokiOf(jonin),
					position = { round(x), round(z) },
					naka = not MichiShohekiService.isOutside(x, z),
					ikisaki = if ikisaki then { round(ikisaki.x), round(ikisaki.z) } else nil,
					tsugi = tsugi,
					keiyuten = if #keiyuten > 0 then keiyuten else nil,
					kiseki = if #kiseki > 0 then kiseki else nil,
					kabegoshi = kabegoshiOf[jonin.id] or 0,
					kabegoshiRei = rei,
					iwagoshi = iwagoshiOf[jonin.id] or 0,
					iwagoshiRei = iwagoshiReiOf[jonin.id],
					tsujiru = if butai then tsujiru(jonin, butai) else nil,
					kikanSaki = if kikan then kikan.kyoten else nil,
					riyu = kikanRiyuOf[jonin.id],
					todomaru = if todomaru then { round(todomaru.x), round(todomaru.z) } else nil,
					tomeru = JoninService.tomeruOf(jonin.id),
					tomeruKiroku = tomeruKirokuOf[jonin.id],
				})
			end
			return HttpService:JSONEncode({ shoheki = MichiShohekiService.isActive(), jonin = list })
		end
	)
	DebugCommand.register(
		"SetJoninPosition",
		"<キャラクター ID> <x> <z>",
		"上忍か首領の位置を書き換える。首領は本陣の範囲の外へ出さず、範囲の縁へ寄せる。上忍は次の間隔で率いる部隊の位置へ戻る"
			.. "（部隊の位置との間に道の障壁の壁か自分の軍を止める落石の岩（障壁を置いていなくても）があれば、通れる道筋を歩いて戻る。"
			.. "岩に切られて迂回路も無ければ（障壁を置いていなければ、まっすぐ岩にかかれば）、部隊へ戻る道を切られた上忍になる）。"
			.. "部隊を失った上忍は、歩くのを止めてその位置にとどまり、次の判断で今の位置から道筋を決め直す（確認用）",
		function(id, x, z)
			local position = { x = DebugCommand.toNumber(x, "x"), z = DebugCommand.toNumber(z, "z") }
			if type(id) ~= "string" or not JoninService.setPosition(id, position) then
				return `{tostring(id)} は出撃したステージの上忍と首領にいない`
			end
			local jonin = find(id) :: Jonin.Jonin
			if JoninService.isStranded(id) then
				kikanOf[id] = nil
				strandedAt[id] = { x = jonin.position.x, z = jonin.position.z }
			end
			-- 部隊へ戻る道を切られていた上忍は、次の間隔で今の位置から部隊へ行けるかを確かめ直す
			if jonin.butai then
				suteruKirihanashi(id)
			end
			return `{jonin.displayName} の位置を ({round(jonin.position.x)}, {round(jonin.position.z)}) にした`
		end
	)
	DebugCommand.register(
		"SetAtozusari",
		"<キャラクター ID> <x> <z>|off",
		"上忍か首領に、位置 (x, z) に置いた伏兵部隊の奇襲のきっかけになったときと同じ隙を始める（Fukuhei 節の AtozusariTime 秒"
			.. "攻撃せず、(x, z) から離れる向きへ後ずさる。#113）。off で今の隙を終える（記録の理由は Madoguchi）。"
			.. "隙の間の様子は DumpJonin の atozusari（確認用）",
		function(id, x, z)
			local jonin = if type(id) == "string" then find(id) else nil
			if not jonin then
				return `{tostring(id)} は出撃したステージの上忍と首領にいない`
			end
			if x == "off" then
				if not atozusariOf[jonin.id] then
					return `{jonin.displayName} は隙の間でない`
				end
				owaruAtozusari(jonin.id, "Madoguchi", os.clock())
				return `{jonin.displayName} の隙を終えた`
			end
			local point = { x = DebugCommand.toNumber(x, "x"), z = DebugCommand.toNumber(z, "z") }
			if not JoninService.startAtozusari(jonin.id, "Madoguchi", point, nil) then
				return `{jonin.displayName} は倒れているか、戦闘のフェーズでない`
			end
			local byo = Config.Fukuhei.AtozusariTime
			local px, pz = round(point.x), round(point.z)
			return `{jonin.displayName} の隙を始めた（{byo} 秒、({px}, {pz}) から離れる向きへ後ずさる）`
		end
	)
	DebugCommand.register(
		"WarpToJonin",
		"<プレイヤー名> <キャラクター ID>",
		"プレイヤーを上忍か首領のいる位置（南へ 5 スタッドずらす）へ移す（上忍や首領が使う秘計の確認用）",
		function(name, id)
			local player = DebugCommand.findPlayer(name)
			local jonin = if type(id) == "string" then find(id) else nil
			if not jonin then
				return `{tostring(id)} は出撃したステージの上忍と首領にいない`
			end
			local character = player.Character
			if not character or not character:FindFirstChild("HumanoidRootPart") then
				return `{player.Name} のキャラクターがいない`
			end
			local x, z = jonin.position.x, jonin.position.z + 5
			local y = Ground.heightAt(x, z) or 0
			character:PivotTo(CFrame.new(x, y + 5, z))
			return `{player.Name} を {jonin.displayName} のいる ({round(x)}, {round(z)}) へ移した`
		end
	)
	DebugCommand.register(
		"DumpJoninHidame",
		"[reset]",
		"上忍と首領が受けたダメージを、当てた側ごとに集計して JSON で返す（確認用。#197）。byo は記録を始めてからの秒（出撃した時と "
			.. "reset の時から）。jonin はキャラクター ID ごとに、軍 gun・今の体力 health・最大 maxHealth・倒れたか taoreta と、"
			.. "受けていれば名札ごとの moto（kazu 回数・ryo 減った体力の合計）・区分ごとの合計 kubun・止めを刺した当たり todome"
			.. "（名札 moto・区分 kubun・秒 byo・量 ryo）・直近 20 件の saikin（[秒, 名札, 量, 残りの体力]）。名札は Player:<プレイヤー名>・"
			.. "Hito:<付いてくる人物の ID>・Jonin:<将の個体の ID>・Hei:<下忍の個体の部隊 ID>・Keisan:<データの計算の相手。"
			.. "Jonin:<ID> と Butai:<部隊 ID> を + でつなぐ。kazu は間隔の数>・Sonota:<Daikakei・Bakuhawana・Doku・Madoguchi・Kesu・Daisho・->。"
			.. "ガードと無敵で減らなかった当たりは数えない。reset を付けると、返した後に消して秒を 0 に戻す",
		function(mode)
			local now = os.clock()
			local result: { [string]: { [string]: any } } = {}
			local function ireru(id: string, jonin: Jonin.Jonin?)
				local kiroku = hidame.kiroku[id]
				local matome = if kiroku then JoninHidame.matome(kiroku) else nil
				result[JoninHidame.ascii(id)] = {
					gun = if jonin then jonin.gun else nil,
					health = if jonin then round(jonin.health) else nil,
					maxHealth = if jonin then round(jonin.stats.MaxHealth) else nil,
					taoreta = if jonin then Jonin.isDefeated(jonin) else nil,
					kubun = if matome then matome.kubun else nil,
					moto = if matome then matome.moto else nil,
					todome = if matome then matome.todome else nil,
					saikin = if matome then matome.saikin else nil,
				}
			end
			for _, jonin in joninList do
				ireru(jonin.id, jonin)
			end
			-- 決着の後（上忍の並びを片づけた後）も、記録だけは返す
			for id in hidame.kiroku do
				if not find(id) then
					ireru(id, nil)
				end
			end
			local byo = round(now - hidame.hajime)
			if mode == "reset" then
				hidame.hajime = now
				table.clear(hidame.kiroku)
			end
			return HttpService:JSONEncode({ byo = byo, jonin = result })
		end
	)
	DebugCommand.register(
		"SetJoninHealth",
		"<キャラクター ID> <体力>",
		"上忍か首領の体力を書き換える。0 にすると倒れ、率いていた部隊の士気が下がる（確認用）",
		function(id, value)
			local health = DebugCommand.toNumber(value, "体力")
			-- 窓口は無敵の間でも書き換える（理由ごとの無敵を全部外す。倒せない強敵の無敵も外れたままになる）
			if type(id) == "string" then
				mutekiMade[id] = nil
			end
			if type(id) ~= "string" or not JoninService.setHealth(id, health, nil, "Sonota:Madoguchi") then
				return `{tostring(id)} は出撃したステージの上忍と首領にいない`
			end
			local jonin = find(id) :: Jonin.Jonin
			local state = if Jonin.isDefeated(jonin) then "（倒れた）" else ""
			return `{jonin.displayName} の体力を {jonin.health} / {jonin.stats.MaxHealth} にした{state}`
		end
	)
	DebugCommand.register(
		"DamageJonin",
		`<キャラクター ID> <威力> [プレイヤー名] [{table.concat(
			{ "None", "Flinch", "Knockback", "Launch" },
			"|"
		)}] [当たりの種類（Attack など。敵のガードで防げるか。#108）]`,
		"被ダメージの受け口（damage）で上忍か首領に攻撃を当てる。威力は防御で軽減する前の値。プレイヤー名を渡すと、その人の攻撃として"
			.. "撃破数に数え、反応（既定は None）の攻撃元をその人の位置にする（確認用）",
		function(id, value, playerName, reaction, kogeki)
			local power = DebugCommand.toNumber(value, "威力")
			local jonin = if type(id) == "string" then find(id) else nil
			if not jonin then
				return `{tostring(id)} は出撃したステージの上忍と首領にいない`
			end
			local player = if playerName ~= nil then DebugCommand.findPlayer(playerName) else nil
			local kind = reaction or "None"
			if not table.find({ "None", "Flinch", "Knockback", "Launch" }, kind) then
				error(`反応は None、Flinch、Knockback、Launch のどれか（{tostring(kind)}）`, 0)
			end
			local hit: Hit? = nil
			local root = player
				and player.Character
				and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if kind ~= "None" then
				local origin = if root then root.Position else Vector3.new(jonin.position.x, 0, jonin.position.z + 5)
				hit = {
					reaction = kind :: Config.Reaction,
					origin = origin,
					force = DEBUG_KNOCKBACK,
					kogeki = if type(kogeki) == "string" then kogeki else nil,
				}
			end
			local before = jonin.health
			local amount, defeated, fuseida = JoninService.damage(jonin.id, power, player, hit, "Sonota:Madoguchi")
			local state = if defeated then "（倒れた）" elseif fuseida then "（構えで防いだ）" else ""
			return `{jonin.displayName} に {round(amount)} のダメージ（体力 {round(before)} → {round(
				jonin.health
			)}）{state}`
		end
	)
	DebugCommand.register(
		"PoisonJonin",
		"<キャラクター ID> [プレイヤー名]",
		"上忍か首領を毒にする。プレイヤー名を渡すと、毒でのとどめをその人の撃破に数える（確認用）",
		function(id, playerName)
			local player = if playerName ~= nil then DebugCommand.findPlayer(playerName) else nil
			if type(id) ~= "string" or not JoninService.poison(id, player) then
				return `{tostring(id)} は出撃したステージの上忍と首領にいないか、倒れている`
			end
			local jonin = find(id) :: Jonin.Jonin
			return `{jonin.displayName} を毒にした（{Config.Poison.Duration} 秒）`
		end
	)
end

function JoninService.start()
	local created = Instance.new("Folder")
	created.Name = JoninService.FOLDER
	created.Parent = ReplicatedStorage
	folder = created

	StageService.setTekishoProvider(JoninService.tekishoKazu)
	StageService.started:Connect(onStarted)
	StageService.finished:Connect(clear)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			clear()
		end
	end)
	-- 部隊どうしの交戦の押す力を、同じ部隊が削る単騎の上忍の分を除いて相手の部隊へ向けさせる（#102 の PM判断 2026-10-28 11:45）
	ButaiService.setTankiSuProvider(tankiSuOf)
	registerDebugCommands()

	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(Config.Butai.MoveInterval)
			local now = os.clock()
			-- 1回の失敗で追従と戦いが止まらないよう、失敗は警告にして次の間隔で続ける
			local atozusariOk, atozusariErr = pcall(updateAtozusari, now)
			if not atozusariOk then
				warn(`JoninService: 伏兵の奇襲のきっかけの隙を終えられなかった: {atozusariErr}`)
			end
			-- 見せ場で戦場を止めている間（#680）は、追従と戦いを進めない（毒と支配エリアは続ける）
			local tomaru = SentoTomari.chuKa()
			if not tomaru then
				local ok, err = pcall(follow, now - last)
				if not ok then
					warn(`JoninService: 上忍を部隊に合わせられなかった: {err}`)
				end
			end
			local areaOk, areaErr = pcall(refreshShihaiArea)
			if not areaOk then
				warn(`JoninService: 支配エリアの補正を求め直せなかった: {areaErr}`)
			end
			if not tomaru then
				local fightOk, fightErr = pcall(fightJonin, now - last)
				if not fightOk then
					warn(`JoninService: 上忍同士を戦わせられなかった: {fightErr}`)
				end
				local tankiOk, tankiErr = pcall(fightTanki, now - last)
				if not tankiOk then
					warn(`JoninService: 単騎の上忍を戦わせられなかった: {tankiErr}`)
				end
				local tsuigekiOk, tsuigekiErr = pcall(fightTsuigeki, now - last)
				if not tsuigekiOk then
					warn(`JoninService: 将を追う伏兵部隊に攻めさせられなかった: {tsuigekiErr}`)
				end
			end
			local poisonOk, poisonErr = pcall(updatePoison, now)
			if not poisonOk then
				warn(`JoninService: 毒のダメージを与えられなかった: {poisonErr}`)
			end
			last = now
		end
	end)
end

return JoninService
