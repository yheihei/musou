--!strict
-- 段階の目標（#159 の PM判断 2026-11-17 17:48。伊賀2「伊賀の城 炎上」の襲来 → 救出 → 脱出）。
-- 「敵軍の首領を討つ・本陣を落とす」で終わらないステージの、順に済ませる目標の表と、進み方の判断を持つ。
-- Roblox の API は使わない。文は Serifu.luau（ID は表の mokuhyo）、数値は Config.luau の Dankai 節。
--
-- 決まり
-- - 表のあるステージは、段を上から順に済ませ、最後の段が済んだら表の勝ちの理由（shori）で勝つ
-- - 表のあるステージでは、ふだんの勝ち（敵軍の首領の撃破・敵軍の本陣の制圧）を勝ちにしない（kachiTomeru。段を飛ばして
--   終わらないように。ShohaiService が判定の前に外す）。負けの条件はふだんどおり
-- - 段の条件
--   | shurui | 済むとき |
--   |---|---|
--   | JoninGekiha | 上忍 jonin が1度撃破された（軍団の予備兵で再起しても済んだまま。誰が倒してもよい） |
--   | Totatsu | 出撃メンバーの誰かが、拠点 kyoten の中心から TotatsuHankei スタッド以内にいる |
--   | JoninZenin | 上忍 joninList の全員が1度ずつ撃破された（順は問わない。#159 の PM判断 2026-11-20） |
--   | JoninDareka | 上忍 joninList の誰か 1 人が1度撃破された（本人の指示 2026-11-27「敵将を1人倒すと開く」） |
--   | Seiatsu | 拠点 kyotenList の全部が、1度ずつ味方軍に制圧された（順は問わない。取り返されても済んだまま）。数の欄 kazu を |
--   |         | 書くと、kyotenList のうち kazu 個が1度ずつ制圧されたら済む（#246。どの組み合わせでも。省くと全部）。将の欄 |
--   |         | jonin を書くと、その上忍も1度撃破されて、制圧と撃破の両方がそろったら済む（#682。どちらが先でもよい） |
--   | HeikiZenin | 攻城兵器 heikiList の全部が働いた（#244。Heiki.luau。順は問わない。兵器は、この段の番の間だけ出るので、 |
--   |            | 番の前には済まない。壊されて出し直した兵器も、働けば済む）。数の欄 kazu を書くと、heikiList のうち kazu 個が |
--   |            | 働いたら済む（#547。制圧の kazu と同じ。省くと全部）。済んだ時に働いていない兵器は片付く（Heiki の Owari） |
--   | HiTsuke | 火をつける所 hiList の全部に火がついた（#702。HiTsuke.luau。順は問わない）。操作キャラが、この段の番の間だけ |
--   |         | 篝火を攻撃して倒せるので、番の前には済まない。数の欄 kazu を書くと、hiList のうち kazu か所で済む（省くと全部） |
--   | Taeru | 番が来てから byo 秒のあいだ、将 jonin（配置の部隊の上忍。味方でも敵でも）が倒れなかった（#405。伊賀4 の |
--   |       | 最後の祈り）。番の間に倒れたら、その時に失敗で次の段へ進む（下の「策の成功と失敗」）。番が来た時に将が |
--   |       | もう倒れている（倒れたまま戻っていない）時も、その時に失敗で進む（#405 の PM判断 2026-12-08 09:10。秒は |
--   |       | 進めない。守る将がいないのに耐え切ったことにしない。今倒れているかは、呼ぶ側が susumu の taoreteiru で |
--   |       | 渡す）。番の前に 1 度倒れても、再起して番の時に立っている将は数えない（番の間に倒れなければ済む）。 |
--   |       | 秒は susumu に渡す時刻で数える。省ける欄 tomeru = { hankei } を書くと、番の間だけ、守る将を持ち場（条件の |
--   |       | 拠点 kyoten の中心）から半径 hankei の中に留める（#447。下の「番の間だけ守る将を留める」）。将 jonin を |
--   |       | 省くと、秒だけで済み、失敗は無い（#667）。省ける欄 joninList を書くと、並べた将をこの出撃でみな 1 度ずつ |
--   |       | 撃破したら、秒を待たずに済む（攻めて来る将を倒し切ったら待たせない。本人 2026-12-28）。番の間に守る将も |
--   |       | 倒れていれば失敗が先。一緒に書ける欄 nokoriList の将が 1 人でも戦場に立っている間は済まない（前の段から |
--   |       | 残っている将。出ない回もあり、出し直しもあるので、撃破の記録でなく今立っているかを見る） |
--   | TaiTochaku | 隊 gundanList（配置の部隊 ID = 軍団 ID）の全部が、番の間に 1 度ずつ拠点 kyoten の範囲に着いた（#657。甲賀2 の |
--   |            | しんがり）。率いる将が倒れている隊も着いたと数え、着いた隊は離れても着いたまま（tochakuMiru が覚える）。 |
--   |            | byo を書くと、番が来てからその秒で残りも着いたことにする（段が詰まらない保険）。まだ着いていない隊の数を |
--   |            | 目標の行の右に出す（nokoriTaiOf）。指示で示す拠点は shimesu（省くと kyoten） |
-- - 上忍の撃破の条件（JoninGekiha・JoninZenin・JoninDareka）の対象は、配置の部隊の上忍か、敵軍の首領（Stages.luau の
--   shuryo.tekigun。#265。伊賀3 の最後の段の岩爺）。首領の撃破も JoninService.defeated で届くので、覚え方と進み方は上忍と同じ。
--   表の勝ちの理由が敵軍の首領の撃破（TekigunShuryoGekiha）のステージでは、首領が倒れるとふだんの勝ちの条件も同じ理由で
--   届く。ShohaiService は、最後の段が済んだ知らせ（hokoku）が届いた判定でだけ表の勝ちの理由を残すので、番より前に首領が
--   倒れてもその場では勝たず、最後の段の番で倒れた時は同じ理由が 2 つ届いて決着は 1 回（Shohai.judge）
-- - 制圧の段の数（kazu）も、1度でも味方軍に制圧された拠点を数える（今、誰の拠点かは見ない）。取り返されても数は減らず、
--   同じ拠点を落とし直しても増えない。番の前に落とした拠点も数える（番が来たときに数が足りていれば、すぐ次の段へ進む）
-- - 同じ人物が別の段でもう1度出るときは、出会いごとにキャラクター ID を分ける（撃破の記録は ID ごと。Characters.luau の
--   KariGanzi と KariGanziAto）。前の出会いの撃破で、後の出会いの段は済まない
-- - 段が済んだときの効果（koka。#159 の PM判断 2026-11-20）。サーバー（DankaiService）が済んだ順に1回ずつ起こす
--   | shurui | 起きること |
--   |---|---|
--   | MonAkeru・MonShimeru | 門 mon を開ける・閉じる（Haichi.luau の mon。MonService） |
--   | Shutsugen | 待っている部隊 butai（Haichi.luau の machi）を、率いる上忍と一緒に配置の拠点へ出す |
--   |           | okure を書くと、その秒だけ待って出す |
--   | Ugokidasu | 開始時から持ち場で待っている部隊 butai（Haichi.luau の mochiba。#367）を動き出させる（HoshinService.ugokidasu。 |
--   |           | 次の判断から、配置の方針（攻略・壊しに行く兵器・戦線）で動く。部隊を失った上忍も）。部隊ごとに 1 回だけ書ける |
--   | JoninKieru | 上忍 jonin のうち、まだ倒れていない人を場から消す（幻。#159 の PM判断 2026-11-27。JoninService.kesu）。誰の撃破数にも |
--   |            | 数えず、撃破の知らせ・軍全体の士気の出来事・台詞は出さない。率いていた部隊は上忍を失った部隊として残る |
--   |            | （倒せない強敵の行の上忍は、部隊も同時に敗走で外す。#415 の side⑤。KyotekiService）。煙は kemuri（省くと幻の |
--   |            | 紫の煙、"Tojo" で共通の煙。#415 の side②） |
--   | GekihaShirase | 上忍 jonin のうち、倒された人の「{名前}を撃破！」を、率いていた部隊の全滅を待たずに今 1 回出す（#159 の PM判断 |
--   |               | 2026-11-27 13:20。GundanService.gekihaShirase）。後で部隊が全滅しても、同じ人の知らせは重ねない |
--   | ShikiAgeru | 軍 gun の軍全体の士気を上げる（#202。量は Config.luau の Dankai 節の ShikiAge の、そのステージのその段の値。相手の軍は下げない。 |
--   |            | ShikiService.ageru）。出撃メンバーに「敵の士気が上昇！」の知らせを出す |
--   | HikeiTsukau | 上忍 jonin が、持ち込んだ秘計 hikei を今の場所で使う（#248。HikeiService.useByJonin。1戦1枚1回・断られた枚は |
--   |             | 残る決まりは秘計の入口のまま。使えたか・断られた理由は記録 HikeiTsukau・HikeiTsukauShippai）。同じ段の Shutsugen |
--   |             | の後に並べると、出た場所で使う。持ち込みは配置の mochikomi に書く。使う場所 ichi（拠点 kyoten の中心から zure |
--   |             | ずれた所。#320）を書くと、上忍の今の場所でなくそこで使う（伏兵を、将の立つ場所と別の所に潜ませる） |
--   | SetsudanMenjo | 軍 gun に、兵站切断と孤立の弱体を掛けない（on が true）・また掛ける（false）（#202。HeitansenService.setMenjo）。 |
--   |               | 免除の間、その軍は孤立していない時と同じ（切断の倍率なし・孤立した拠点も支配エリアを持ち、「孤立」の札を |
--   |               | 出さない。HeitanSetsudan.luau の「弱体の免除」）。兵站線は変えない。出撃が終わると元に戻る |
--   | ShikiSageru | 軍 gun の軍全体の士気を下げる（#405。量は効果の欄 ryo の名前の値。下がる側の軍の倍率 Shiki.sageRyo を通す。 |
--   |             | 相手の軍は上げない。ShikiService.sageru） |
--   | HeisuSongai | 部隊 butai の兵数を、今の兵数 × 割合（欄 ryo の名前の値。0〜1）だけ減らす（#405。伊賀4 の最初の一斉射撃）。 |
--   |             | 戦場にいない部隊は飛ばす。欄 oto（Sounds.luau の名前）を書くと、減らした部隊の場所でその音を鳴らす |
--   | Serifu | 台詞の並び narabi（SerifuNarabi.luau の形）を出撃メンバーへ送る（#405。SerifuService.okuruNarabi。話者が撃破中か |
--   |        | 到着待ちの行だけ飛ばす）。欄 mikaeriDan を書くと、その段の見返りの一言として、送る時にその段がもう済んで |
--   |        | いる（条件を満たしている）なら送らない（#477。sudeniOf） |
--   | Tenki | 天気を tenki（Hare・Kumori・Ame。Tenki.luau）へ切り替える（#405。伊賀4 の雨乞い。TenkiService.set） |
--   | TobidoguKae | 部隊の飛び道具（#402）の、ステージ全体の倍率を替える（#405）。komenaoshi は込め直しの秒の倍率、nerai は |
--   |             | 予兆（狙う秒）の倍率の、量の名前。minimap は射線をミニマップに出すか。書いた欄だけ替える（TobidoguService が |
--   |             | DankaiService.setKokaUke で受ける）。kakeru が true なら、倍率を置き換えずに今の倍率へ掛ける（#406。伊賀4 の |
--   |             | 弁天を倒した時。火薬の策の成功・三段撃ちのどの後でも、その時の込め直しから延びる） |
--   | HeikiKae | 攻城兵器 heiki（Heiki.luau のそのステージの表の ID）の値の組を kumi（Config.luau の Heiki 節の Kumi の行）へ |
--   |          | 替える（#405。伊賀4 の祭壇の灯の守る秒。次に出る・出し直す時から効く。HeikiService が setKokaUke で受ける） |
--   | TobidoguKarauchi | 飛び道具の隊 butai（配置の部隊の欄 tobidogu のある部隊。#402）に、斉射の音と煙だけを 1 回出させる |
--   |                  | （#405 の PM判断 2026-12-08 09:10。伊賀4 の最初の一斉射撃の、柵の列の煙と音）。斉射の時と同じ音と煙を |
--   |                  | 1 隊に 1 つ出すだけで、射線の帯は出さず、誰にも当てず、隊の周期（狙う・込め直す）も変えない。戦場に |
--   |                  | いない隊・雨で撃てない隊は飛ばす（TobidoguService が setKokaUke で受ける） |
--   | Hojuu | 上忍が率いる部隊 butai（配置の部隊 ID = 軍団 ID）を、予備兵を使わず定員まで満員に戻す（#507。伊賀4 の最後の |
--   |       | 祈りの始めの祭壇の守り）。部隊 ID が変わった・全滅した・将が倒れた隊も帳簿から引いて戻す（Gundan.manin） |
--   | Seiatsu | 拠点 kyoten を軍 gun に取らせる（#525）。範囲の中の相手の軍の部隊は敗走して消える。joninNokosu が true なら、上忍の |
--   |         | 率いる隊は消さない（#657。敵に拠点を取り返された時に、味方の将の隊を残す）。okure を書くと、その秒だけ待って |
--   |         | 取らせる（#691。並べた拠点が順に取り返される。もう gun の拠点かは、取る時に見る） |
--   | TaiIdo | 隊 butai を拠点 kyoten へ向かわせ、着いたらとどまらせる（#657。HoshinService.mukawaseru。どちらの軍の隊にも使える）。 |
--   |        | 道の途中では交戦せずに通り抜ける。okure を書くと、その秒だけ待って出発する。後の TaiIdo で行き先を替えられる。 |
--   |        | hashiru が true なら、着くまで隊と兵を、率いる将の歩く速さで進める（#682。省くと部隊の速さ） |
--   |        | sensen を書くと、着いた後はその並びを自力で攻める（#669）。torikiru も書くと、並びを順に取り切り、 |
--   |        | 取り切ったら並びの一番後ろの拠点にとどまる（#709） |
--   | ShuryoIdo | 軍 gun の首領を拠点 kyoten へ歩かせ、着いたらそこにとどまらせる（#657。ShuryoIdoService が setKokaUke で受ける）。 |
--   |           | 負けの決まりは変えない。chokko が true なら、着くまで途中で戦わずに歩く（#682） |
--   | HashiOchi | 区画の橋を okure 秒の後に爆ぜさせて落とす（#666。HashiService が setKokaUke で受ける）。橋の上と手前の岸に |
--   |           | いる味方を拠点 kyoten（省くと、今の段の欄 saishutsugeki、それも無ければ橋の向こうの端の拠点）へ、敵をその奥へ |
--   |           | 移し、川の壁を 1 枚につなぐ。待機中に戻るまで落ちたまま。miseba が true なら、爆ぜる所を見せ場にし（#674）、 |
--   |           | その間は戦場を止める（#680） |
-- - 量の名前（効果の欄 ryo・komenaoshi・nerai。#405）は、Config.luau の Dankai 節の Ryo の、そのステージの行の名前（ryoOf）。
--   数値は表に書かず、名前で引く。ShikiAgeru は、欄 ryo を書けばその値、省けば今までどおり ShikiAge のその段の値
-- - 条件つきの効果（効果の欄 moshi。#405）: moshi = { dan, shippai } を書いた効果は、段 dan（同じ段か前の段）が、shippai が
--   true なら失敗で、false なら成功で済んでいた時だけ起こす（kokaOkoruKa）。欄の無い効果は、成功でも失敗でも起こす
--   （部隊を出す・動かす・門を開けるなど、進行に要る効果）。前の段の成否を後の段で読める（伊賀4 の策を落とした報いが、
--   雨乞いの段で出る）
-- - 策の成功と失敗（#405 の PM判断 2026-12-08 07:15「策の時間切れ = 失敗。失敗の時は成功の報いを起こさず、失敗の欄を起こす。
--   時間切れでも次の段へは進む」）: 失敗しうる段は、制限時間のある段（seigenByo。時間切れが失敗）と、耐える段（Taeru。
--   将が倒れたら失敗。番が来た時にもう倒れていても失敗）。済み方は記録に残り（State の shippai・kekkaOf・sakuTextOf）、成功の報いと失敗の報いは、条件つきの
--   効果（moshi）で書き分ける。サーバーは済み方を workspace の Attribute（SAKU_ATTRIBUTE）にも書く
-- - 番の間だけ守る将を留める（耐える段の条件の省ける欄 tomeru。#447 の PM判断 2026-12-08 13:15。伊賀4 の最後の祈り）: 欄を
--   書いた耐える段の番の間だけ、守る将は持ち場（条件の拠点の中心）へ戻り、持ち場から半径 hankei の円の中で迎え撃つ
--   （円の外へは追わない。率いる部隊の迎え撃ちにも付いて行かない）。番の外（前と後）と、欄の無い段は今までどおり。
--   誰をどこへ留めるかは tomeruOf が今の番から返し、留めて放すのはサーバー（DankaiService → JoninService.setTomeru。
--   追いかける範囲は JoninKotaiService が Kata.circle に半径を渡す）。人物・ステージでは分けない
-- - 段の gekihaSugu が true なら、その段の番の間に倒された対象の上忍の「{名前}を撃破！」を、部隊の全滅を待たずにその場で出す
--   （#202 の本文 2026-11-28「倒した 1 人ごとに『岩爺を撃破！』を出してよい」。GekihaShirase と同じ知らせで、重ねない）
-- - 助けた後にリーダーへ付いてくる人物（tsuiju）。段 dan が済むか、拠点 seiatsu が味方軍に制圧されたら付いてくる（TsuijuService）
-- - 窮地（kyuchi。#339 の本人の依頼 2026-12-05）は、行の段の番の間に、味方の将を伏兵が囲む罠（下の Kyuchi の型。判断は
--   Kyuchi.luau、動かすのは KyuchiService）。段の効果では起こさない。伏兵の頭の部隊（待つ部隊）は窮地が出すので、
--   効果 Shutsugen には書かない（check）
-- - 済む時に窮地を起こす段（段の欄 kyuchiOkosu。#343 の PM判断 2026-12-06 03:20「5 段の済む条件（3 拠点）がそろった時、
--   未発動の行をその場で発動させてから済む」。前の、窮地の発動を待つ段はやめた）: true を書いた段は、条件を満たして済む
--   時に、その段の窮地（kyuchi の行の dan がこの段）のうち、まだ発動していない行を発動させる（相手の将が生きて部隊を
--   率いている行だけ。いない行は今までどおり消える）。段は待たずに済む（番の前に条件が済んでいて、番が来たのと同じ
--   呼び出しで済む時も起こす）。susumu は起こす段の ID を返すだけで（Kekka の kyuchiOkosu）、発動させるのは呼ぶ側
--   （判断は Kyuchi.danOwariOkosu）。窓口で段を進める tobasu は起こさない
-- - 囲まれている人物（tsuiju の kakomare。#199 の本人の依頼 2026-11-27）は、助けられるまで体力が時間で減り、下限で止まる
--   （助けられる前は負けにならない。数値は Config.luau の Tsuiju 節の Kakomare、計算は Tsuiju.luau）
-- - 制限時間のある段（段の欄 seigenByo。#399 の伊賀4 の策。本人の確定 2026-12-07「策ごとに制限時間があり、落としても次へ進む」）は、
--   番が来てから seigenByo 秒のうちに条件を満たせなければ、時間切れで次の段へ進む（負けにしない）。時間切れで進んだ段も
--   「済んだ段」に数え、条件の欄（moshi）の無い効果は起こす（部隊を出す・動かす・門を開けるなど、進行に要る効果）。時間切れ
--   だったことは記録に残し（State の shippai・Kekka の shippai・shippaiKa）、成功と失敗で替える効果は、効果の欄 moshi で
--   書き分ける（上の「条件つきの効果」「策の成功と失敗」）。
--   番の前に条件が済んでいる段は、番が来た時にすぐ済む（時間切れにならない）。済む時に窮地を起こす段（kyuchiOkosu）が
--   時間切れで進んだ時は、窮地を起こさない。秒は susumu に渡す時刻 now で数える（渡さない呼び出しは時間を見ない）
-- - 撃破は、その段の番が来る前に起きても覚えておく（okiru）。番が来たときに済んでいれば、すぐ次の段へ進む
--   （後の段の将を先に倒してから前の段の将を倒しても、後の段は倒し直さずに済む。倒す数は変わらない）
-- - 到達は、その段の番の間にいるかだけを見る（覚えない）。到達の段の前にその拠点を通っても、済んだことにならない
-- - 目標の指示は、段の番が来たときに1回出す（Mokuhyo と同じ知らせの並び・効果音。伊賀1 と同じ見た目）
-- - ミニマップの丸い強調は、今の段のまだ済んでいない対象の全部に、その対象が済むまで出し続ける（本人の依頼 2026-11-23・
--   2026-12-01。#234。taishoListOf）。上忍の撃破の段は倒していない上忍の丸、制圧の段はまだ落としていない拠点、到達の段は
--   たどり着く拠点。サーバーが対象を workspace の Attribute（TAISHO_ATTRIBUTE）に書き、クライアントは今の値を戦場の光と
--   同じ集合として読む（Mokuhyo.hikariTaishoOf。済んだ対象の輪はその時に消え、段が進めば次の段の対象に出る。指示が届く
--   のを待たない。1 つの指示で効果音は 1 回）
-- - 制圧の段は、番の間に拠点を 1 つ初めて落として、まだ残りがあるとき、同じ指示をもう 1 回出して残りを示し直す
--   （shimeshiNaosuOf。三の砦を落としたら四の砦、逆の順でも。番の前に落としていた拠点は、番が来たときに初めから外れている。
--   取り返された拠点を落とし直したときと、段が済んだときは出さない）。数の欄のある段は、数が足りるまで、まだ落として
--   いない拠点の全部が対象（どれを落としてもよい）。数が足りたら段が済むので、落とさなかった拠点は対象に残らない
-- - 今の段の目標の文は、戦闘の出撃メンバーの間、知らせの並びに1枠だけ残して出す（nokosuBunOf。段が進んだら同じ枠の文を
--   替える。届いた指示は効果音だけを足す。todokiOf）
-- - 残した枠は、見えていた秒の合計が Config.luau の Mokuhyo 節の BunByo 秒に達したら消す（#201 の本人の依頼 2026-11-27
--   「出っ放しで見づらい」。bunNokoriOf）。段が替わった時と今の段の指示が届いた時に、また同じ秒数だけ見せる
--   （bunMisenaosuOf）。消えている間も「今の段の文」は覚えたままで（届いた指示を捨てない）、並びの 1 枠は空ける（nokoshiWakuOf）。
--   今の目標の対象は、済むまで戦場の光で示す（Mokuhyo.hikariTaishoOf・MokuhyoHikariController）
--
-- 流れ
-- - サーバー（DankaiService）が出撃のたびに new し、上忍の撃破を okiru で覚え、間隔ごとに到達を調べて susumu を呼ぶ
-- - susumu は、済んだ段と、新しく番の来た段（目標の指示を出す段）と、全部済んだかを返す

local Config = require("./Config")
local Heiki = require("./Heiki")
local HiTsuke = require("./HiTsuke")
local Hikei = require("./Hikei")
local Moji = require("./Moji")
local RemoteSchema = require("./RemoteSchema")
local SerifuNarabi = require("./SerifuNarabi")
local Tenki = require("./Tenki")

export type Joken = {
	shurui: "JoninGekiha"
		| "Totatsu"
		| "JoninZenin"
		| "JoninDareka"
		| "Seiatsu"
		| "HeikiZenin"
		| "HiTsuke"
		| "Taeru"
		| "TaiTochaku",
	-- JoninGekiha: 撃破する上忍のキャラクター ID
	-- Taeru: 番の間に倒れてはいけない将のキャラクター ID（配置の部隊の上忍。#405）。省くと秒だけで済み、失敗は無い（#667）
	-- Seiatsu: 制圧と一緒に、1 度撃破する上忍のキャラクター ID（配置の部隊の上忍か敵軍の首領。#682。2026-12-27）。両方がそろったら
	-- 済む。省くと制圧だけで済む
	jonin: string?,
	-- Totatsu: たどり着く拠点 ID（半径は Config.luau の Dankai 節の TotatsuHankei）
	-- Taeru: 目標の指示で示す拠点 ID（将のいる場所。省くと示さない）
	-- TaiTochaku: 隊が着く拠点 ID
	kyoten: string?,
	-- Taeru: 耐える秒（0 より大きい数。番が来てからこの秒数のあいだ将が倒れなければ済む）
	-- TaiTochaku: 番が来てからこの秒が過ぎたら、まだ着いていない隊も着いたことにする（隊がどこかで止まっても段が詰まらない
	-- ための保険。0 より大きい数。省くと待ち続ける）
	byo: number?,
	-- Totatsu: 番が来てからこの秒は、着いても数えない（もう拠点にいる人がいる時に、段が一瞬で済んで目標と台詞が出ないまま
	-- 終わらないように。0 より大きい数。省くとすぐ数える。#660）
	matsuByo: number?,
	-- TaiTochaku: 全部が拠点 kyoten に着けば済む隊の軍団 ID（配置の部隊 ID。1 つ以上。#657）。番の間に 1 度着いた隊は、離れても
	-- 着いたまま。率いる将が倒れている隊も、着いたと数える
	gundanList: { string }?,
	-- TaiTochaku: 目標の指示で示す拠点 ID（隊が渡る間に守る所など）。省くと、隊が着く拠点 kyoten
	shimesu: string?,
	-- JoninZenin: 全員を撃破する上忍のキャラクター ID（1人以上）
	-- JoninDareka: 誰か 1 人を撃破すれば済む上忍のキャラクター ID（1人以上）
	-- Taeru: 全員を撃破したら、秒を待たずに済む上忍のキャラクター ID（この段で出る将。省くと秒だけで済む）
	-- HiTsuke: 火をつける所を守る上忍のキャラクター ID（#704）。段の済み方には使わず、味方の戦線の部隊が向かう将になる
	-- （nokoriJoninOf）。省くと、味方の部隊は火をつける所へ向かわない
	joninList: { string }?,
	-- Taeru: joninList と一緒に書く。この中の 1 人でも戦場に立っている間は、joninList を倒し切っても済まない（前の段から残る将）
	nokoriList: { string }?,
	-- Seiatsu: 全部を制圧する拠点 ID（1つ以上）
	kyotenList: { string }?,
	-- Seiatsu・HeikiZenin・HiTsuke: kyotenList・heikiList・hiList のうち、この数だけ制圧する・働く・火がつけば済む（1 以上、並びの
	-- 数以下の整数。#246・#547・#702）。省くと全部
	kazu: number?,
	-- HeikiZenin: 全部（kazu を書けばその数）が働けば済む攻城兵器の ID（1つ以上。Heiki.luau のそのステージの表。兵器の段 dan はこの段）
	heikiList: { string }?,
	-- HiTsuke: 全部（kazu を書けばその数）に火がつけば済む、火をつける所の ID（1つ以上。#702。HiTsuke.luau のそのステージの表）
	hiList: { string }?,
	-- Taeru: 番の間だけ、守る将 jonin を持ち場（拠点 kyoten の中心）から半径 hankei（スタッド。0 より大きい数）の中に留める
	-- （#447。冒頭の「番の間だけ守る将を留める」。書くなら kyoten も書く）。省くと留めない（今までどおり）
	tomeru: { hankei: number }?,
	-- Totatsu: 着いたと数える所の、拠点 kyoten の中心からのずれ（#668。船着き場のように拠点でない所）。目標の光とミニマップの丸も
	-- その場所に出す。省くと拠点の中心
	zure: { x: number, z: number }?,
}

-- 番の間だけ留める将（#447。tomeruOf）。jonin は留める将、kyoten は持ち場の拠点（中心が持ち場）、hankei は動いてよい半径
export type Tomeru = { jonin: string, kyoten: string, hankei: number }

-- 段が済んだときの効果
export type Koka = {
	shurui: "MonAkeru"
		| "MonShimeru"
		| "Shutsugen"
		| "Ugokidasu"
		| "JoninKieru"
		| "GekihaShirase"
		| "ShikiAgeru"
		| "SetsudanMenjo"
		| "HikeiTsukau"
		| "ShikiSageru"
		| "HeisuSongai"
		| "Serifu"
		| "Tenki"
		| "TobidoguKae"
		| "HeikiKae"
		| "TobidoguKarauchi"
		| "Hojuu"
		| "Seiatsu"
		| "TaiIdo"
		| "ShuryoIdo"
		-- 甲賀2 の作り直し（#656）。どれもほかのサービスが setKokaUke で受ける
		-- JoninKaifuku: 将 jonin の体力を割合 wariai まで戻す（#665。KyuchiService）。味方軍の首領も書ける（#673）
		| "JoninKaifuku"
		-- HashiOchi: 区画の橋を落とす（#666。HashiService）。okure 秒の後に爆ぜ、橋の上と手前の岸の味方を拠点 kyoten へ移す
		| "HashiOchi"
		-- JoninHanareru: 将 jonin を ichi の方へ走らせて、倒さずに戦場から外す（#668。FuneService）
		| "JoninHanareru"
		-- FuneTsuku: 船が ichi に着き、離れていた将 jonin がその上に立つ（#668。FuneService）
		| "FuneTsuku"
		-- FuneNoru: 将 jonin が船へ向かい、船の上に立つ（#668。FuneService）。欄 ichi があれば、その点を通ってから船へ向かう
		| "FuneNoru",
	-- この効果を起こす条件（#405。冒頭の「条件つきの効果」）。省くと、段が成功でも失敗でも起こす
	moshi: Moshi?,
	-- MonAkeru・MonShimeru: 門 ID
	mon: string?,
	-- Seiatsu: 軍 gun に取らせる拠点 ID（#525。範囲の中の相手の軍の部隊は敗走して消える。もう gun の拠点なら何もしない）
	-- TaiIdo: 隊を向かわせる拠点 ID。ShuryoIdo: 首領を進めて、とどまらせる拠点 ID（#657）
	-- HashiOchi: 味方を移す拠点 ID（#666。省ける）
	kyoten: string?,
	-- Seiatsu: true なら、取られる時に範囲の中にいた、上忍の率いる隊を消さない（#657）。省くと全部の部隊が敗走して消える
	joninNokosu: boolean?,
	-- TaiIdo: 効果が起きてからこの秒（0 以上）だけ待って向かわせる（#657。隊ごとに出発をずらす）。省くとすぐ
	-- Shutsugen: この秒だけ待って出す（#656。爆破の後に将を出す）。待つ間に戦闘が終われば出さない。省くとすぐ
	-- Seiatsu: この秒だけ待って取らせる（#691。並べた拠点を順に敵へ戻す）。待つ間に戦闘が終われば起こさない。省くとすぐ
	okure: number?,
	-- HashiOchi: true なら、橋が爆ぜる所を見せ場にする（#674。カメラを橋へ向け、操作と HUD を止め、その間は戦場も止める（#680）。
	-- 秒は Config.HashiOchi の Miseba）。省くと今までどおり戦いを止めずに落とす
	miseba: boolean?,
	-- ShikiAgeru: 士気を上げる軍。ShikiSageru: 士気を下げる軍。SetsudanMenjo: 兵站切断の弱体を掛けない軍。Seiatsu: 拠点を取らせる軍。
	-- ShuryoIdo: 首領を進める軍
	gun: ("Mikatagun" | "Tekigun")?,
	-- ShikiAgeru（省くと ShikiAge のその段の値）・ShikiSageru・HeisuSongai: 量の名前（Config.luau の Dankai 節の Ryo の、
	-- そのステージの行の名前。#405）
	ryo: string?,
	-- HeisuSongai: 減らした部隊の場所で鳴らす音（Sounds.luau の名前）。省くと鳴らさない
	oto: string?,
	-- Serifu: 送る台詞の並び
	narabi: SerifuNarabi.Narabi?,
	-- Serifu: この並びが見返りの一言をいう段（次の策の段 ID。#477）。送る時にその段がもう済んでいれば送らない（sudeniOf）。
	-- 省くといつも送る
	mikaeriDan: string?,
	-- Tenki: 切り替える天気（Tenki.luau の Hare・Kumori・Ame）
	tenki: string?,
	-- TobidoguKae: 込め直しの秒の倍率・予兆（狙う秒）の倍率の、量の名前と、射線をミニマップに出すか。書いた欄だけ替える
	komenaoshi: string?,
	nerai: string?,
	minimap: boolean?,
	-- TobidoguKae: true なら、komenaoshi・nerai の値を今の倍率へ掛ける（#406）。省くと置き換える
	kakeru: boolean?,
	-- HeikiKae: 値の組を替える攻城兵器の ID（1 つ以上）と、替える先の組（Config.luau の Heiki 節の Kumi の行の名前）
	heiki: { string }?,
	kumi: string?,
	-- SetsudanMenjo: 掛けないなら true、また掛けるなら false
	on: boolean?,
	-- Shutsugen: 出す部隊 ID（配置の machi の部隊）
	-- Ugokidasu: 動き出させる部隊 ID（配置の mochiba の部隊。#367）
	-- HeisuSongai: 兵数を減らす部隊 ID（配置の部隊）
	-- TobidoguKarauchi: 斉射の音と煙だけを出す部隊 ID（配置の、飛び道具の欄 tobidogu のある部隊）
	-- Hojuu: 満員（定員）に戻す部隊 ID（配置の、上忍が率いる部隊。#507。再編で部隊 ID が変わっていても、全滅していても、
	-- 軍団の帳簿から引いて戻す。決まりは Gundan.manin）
	-- TaiIdo: 拠点 kyoten へ向かわせる部隊 ID（配置の部隊。#657。再編や増援で作り直した部隊と、部隊を失った上忍にも効く。道の
	-- 途中では交戦せずに通り抜け、着いたらそこにとどまって戦う。HoshinService.mukawaseru）
	butai: { string }?,
	-- JoninKieru: 消す上忍のキャラクター ID（配置の部隊の上忍）
	-- GekihaShirase: 倒されていれば撃破の知らせを出す上忍のキャラクター ID（配置の部隊の上忍）
	-- HikeiTsukau: 秘計を使う上忍のキャラクター ID（配置の部隊の上忍）
	jonin: { string }?,
	-- JoninKieru: 消える時の煙。"Tojo" は将の登場や持ち場へ移す時と同じ共通の煙（Vfx.smoke。#415 の PM判断 2026-12-09
	-- 17:10 の side②。倒せない強敵が去る時）。省くと幻の紫の煙（Vfx.maboroshiKemuri。#159）
	kemuri: "Tojo"?,
	-- HikeiTsukau: 使う秘計の ID（上忍の持ち込みにあるもの）
	hikei: string?,
	-- HikeiTsukau: 使う場所（拠点 kyoten の中心から zure ずれた所。x は東、z は南が +。#320）。省くと上忍の今の場所
	ichi: Ichi?,
	-- JoninKaifuku: 戻す体力の割合（0 より大きく 1 以下。今の体力がそれより多ければ何もしない）
	wariai: number?,
	-- TaiIdo: 着いたら放して、この拠点の並びを新しい戦線にして攻めさせる（#669）。省くと着いてとどまる
	sensen: { string }?,
	-- TaiIdo: true なら、着いて放した後、並び sensen を順に取り切る（#709。sensen と一緒に書く。Hoshin の torikiru）。並びに取って
	-- いない拠点が残る間は、段の目標の将が近くても先に拠点を落とし、全部取ったら、並びの外へ攻めに出ずに一番後ろの拠点にとどまる
	torikiru: boolean?,
	-- TaiIdo: true なら、行き先に着くまで、隊と出ている下忍の個体を、率いる将の歩く速さで進める（#682。本人 2026-12-27「一緒に
	-- 逃げる感じを出したい」。HoshinService の hashiruAteru）。着いたらふだんの速さへ戻す。省くと部隊の速さ（Butai 節の Speed）のまま
	hashiru: boolean?,
	-- ShuryoIdo: true なら、首領は行き先の拠点の範囲に入るまで、途中で戦わずに歩く（#682。ShuryoIdoService）。省くと、とどまる範囲に
	-- 入った敵と戦いながら進む
	chokko: boolean?,
}

-- 段の効果を起こす場所（配置の部隊の deruZure と同じ決め方。拠点の中心からのずれ）
export type Ichi = { kyoten: string, zure: { x: number, z: number } }

-- 効果を起こす条件（#405）。段 dan（同じ段か前の段。失敗しうる段）が、shippai が true なら失敗で、false なら成功で済んで
-- いた時だけ起こす
export type Moshi = { dan: string, shippai: boolean }

-- 失敗しうる段の済み方（#405）。Seiko は条件を満たして済んだ、Shippai は時間切れか、耐える段の将が倒れて進んだ
export type SakuKekka = "Seiko" | "Shippai"

-- 策の成否の札の文のキー（段の欄 sakuFuda。#472）
export type SakuFudaKeys = { na: string, seiko: string, shippai: string? }

export type Dan = {
	id: string,
	-- 番が来たときに出す目標の指示の ID（Serifu.luau の表）
	mokuhyo: string,
	-- 目標の行の下に出す見返りの 1 行（#474。落とす・守ると何が得かを短く言う）。画面の文字の表（MojiHyoHud）のキー
	-- （Dankai.<ステージ ID><段 ID>.Mikaeri）。サーバーが符号で workspace に書き（MIKAERI_ATTRIBUTE）、画面が今の言語の文に
	-- 解く。省くと何も出さない（段 ID・ステージ ID で分けない）
	mikaeri: string?,
	-- true なら、番が来た時の目標の札を、前の段が済んだ時の台詞の後ろへ並べる（上の目標の行は 0.2 秒ほど遅れて替わる。#660）。
	-- 省くと指示が先
	serifuSaki: boolean?,
	-- 策の成否の札（#472。SakuFuda.luau）。この段が済んだ時に、知らせの並びへ「{策の名} 成功／失敗」と変わったことを 1 行
	-- 出す。na は策の名、seiko・shippai は変わったことの 1 行（どれも画面の文字の表 MojiHyoHud のキー。中身は見返りの 1 行
	-- mikaeri と同じ）。失敗しない段は shippai を省く。欄の無い段は札を出さない（段 ID・ステージ ID で分けない）
	sakuFuda: SakuFudaKeys?,
	joken: Joken,
	-- 済んだときの効果（並べた順に起こす）。省くと何も起こさない
	koka: { Koka }?,
	-- true なら、この段の番の間に倒された対象の上忍の撃破の知らせを、部隊の全滅を待たずにその場で出す（#202）
	gekihaSugu: boolean?,
	-- true なら、この段が条件を満たして済む時に、この段の窮地（kyuchi の行）のうちまだ発動していない行を発動させる
	-- （#343。冒頭の「済む時に窮地を起こす段」。この段に窮地の行が 1 つ以上要る）。省くと起こさない（発動していない行は消える）
	kyuchiOkosu: boolean?,
	-- 制限時間（秒。0 より大きい数。#399。冒頭の「制限時間のある段」）。番が来てからこの秒数のうちに条件を満たせなければ、
	-- 時間切れで次の段へ進む。省くと時間を見ない（今までどおり、条件を満たすまで待つ）
	seigenByo: number?,
	-- 番の間、出撃メンバーの再出撃を、この拠点の退避地点だけにする（#666。保護つき。拠点が敵の物でも変えない）。省くと今までどおり
	saishutsugeki: string?,
	-- 番の間、区画の橋を塞ぎ、出撃メンバーだけを橋の向こう（味方の本陣の反対の岸）に留める（#674。HashiService）。将と兵は通る。
	-- 手前の岸と橋の上にいるメンバーは陣へ移す（続く段にも書く。HashiOchi の橋が落ちるまで外さない）。省くと塞がない
	hashiTome: boolean?,
	-- 番の間、耐久を減らさない拠点（#667。KyotenService.setMamori）。味方軍の拠点の間だけ守る（敵の物なら取り返せるように
	-- 守らず、取り返したら守る）。省くと無い
	mamoruKyoten: { string }?,
	-- Taeru の段の残りの秒を、制限時間と同じ所（目標の行の右）に出す（#667）。省くと出さない
	nokoriByo: boolean?,
	-- 出す残りの秒に足す秒（#679。nokoriByo の段だけ）。続く耐える段の秒の合計を書くと、段が替わっても残りが通しで減る。省くと 0
	nokoriTasu: number?,
}

-- 助けた後にリーダーへ付いてくる人物。dan か seiatsu のどちらか 1 つを書く
export type Tsuiju = {
	-- キャラクター ID
	id: string,
	-- 付いてくる前に立っている拠点
	kyoten: string,
	-- この段が済んだら付いてくる
	dan: string?,
	-- この拠点が味方軍に制圧されたら付いてくる
	seiatsu: string?,
	-- true なら、助けられるまで囲まれている（体力が時間で減り、助けられる前は下限で止まって負けにならない。#199）
	kakomare: boolean?,
}

-- 付いてくる人物を、リーダーを追わせずに、独立した味方の軍団として段ごとの目標へ自分で動かすときの、1 つの段の目標
-- （#197 の本人の依頼 2026-11-24「護衛兵みたいな扱いではなく、一個の軍団として、ストーリーに沿った動きをしてほしい。プレイヤーに
-- 付き従う必要はない」）。目指す拠点は、並びの先頭から、味方軍がまだ 1 度も落としていないもの（助けに行く砦・攻める砦）。
-- 全部落としていれば先頭（Tsuiju.mokuhyoKyotenOf）。助けられる前の人物は、今までどおり自分の拠点（tsuiju の kyoten）を守る
export type GunMokuhyo = {
	-- 目指す拠点の ID の並び
	kyoten: { string },
	-- 人物ごとに替える並び（キャラクター ID → 拠点 ID の並び）。書いていない人物は kyoten
	hito: { [string]: { string } }?,
	-- 同行する首領（Stages.luau の shuryoDoko）の並び。書いていなければ kyoten。書くと、首領もリーダーを追わず、この並びの
	-- 拠点を順に目指す（本人の依頼 2026-11-24「令・結・餡音・紫苑＋ハヤテはプレイヤーへの護衛追従ではなく」）
	shuryo: { string }?,
}

-- 無限の追手（#212。本人の依頼 2026-11-29「1分間に一回左側の敵拠点から、追手の上忍が無限にわいて来る。1人目の岩爺が
-- 倒された後は、1分間に1回咲耶、こはくのどれかが…無限に来るようにしたい。重複出撃はなし」）。始まりの段が済んでから勝ちまで、
-- 間隔（Config.luau の OiteMugen 節の Kankaku）ごとに、拠点から枠の部隊を 1 つ出し、いちばん近い出撃メンバーを追わせる。
-- 敵の将は「イベント以外で再出撃しない」（Stages.luau の tekiSaikiNashi）ので、その例外のイベントとしてここに書く。
-- 判断は OiteMugen.luau（表の検査も）、動かすのは OiteMugenService
-- - 枠は配置の上忍の率いる部隊（Haichi.luau）。待つ部隊（machi）なら最初はそのまま出し、率いる上忍が撃破された後は、
--   同じ部隊 ID・同じ上忍で出撃する拠点から出し直す。開始時からいる部隊（最初の出会いの咲耶と狐白）も、撃破された後なら
--   枠にできる（配置の拠点・兵数でなく、出撃する拠点と OiteMugen 節の Heisu で出し直す）
-- - 出した枠の上忍が撃破されたら、残った兵は敗走する（枠をすぐ空ける。兵が残ったままだと同じ部隊 ID を使えない）
-- - 同じ人物（Characters.honninOf が同じ上忍。別の出会いの ID も含む）が戦場に生きて出ている間は、その枠を出さない
export type OiteMugen = {
	-- 出撃する拠点
	kyoten: string,
	-- この段が済んだら始める
	hajime: string,
	-- この上忍が撃破されるまでは mumei の枠、撃破された後は namae の枠から出す。省くと、いつも mumei の枠から出す（namae は空。#667）
	kirikae: string?,
	-- 名の無い上忍の枠（部隊 ID。並べた順に空いた枠を使う。同時に出る数の上限は OiteMugen 節の MumeiMax）
	mumei: { string },
	-- 名のある人物の枠（部隊 ID。並べた順に交互に出し、出せない枠は飛ばす。全部出せなければその回は出さない）
	namae: { string },
	-- namae の枠が出撃する時に出す台詞（話者・表情・台詞 ID。話者は出撃する枠の人物でなくてよい）。省くと出さない
	serifu: { speaker: string, hyojo: RemoteSchema.Hyojo, id: string }?,
	-- 出撃する拠点が枠の軍の拠点でなくなっても（相手の軍に落とされても）出すか。省くと、枠の軍の拠点である間だけ出す
	dareNoKyotenDemo: boolean?,
	-- 出す枠の上忍の強さの組（#232。Config.luau の Stats 節の TsuyosaKumi の組の名前）。書くと、ここから出した回の上忍の
	-- 能力値に組の倍率が掛かる（名の無い枠も名のある枠も。同じ人物のほかの出会いには掛からない）。省くと配置の部隊の組のまま
	tsuyosa: string?,
	-- ここから下は、敵の将を常に決めた数だけ出しておくための欄（#667）。省くと Config.luau の OiteMugen 節の値で今までどおり
	-- 同時に出しておく mumei の枠の数。書くと、始まった時にこの数まで続けて出し、減ったら akiByo 秒の後に次を出す
	doji: number?,
	akiByo: number?,
	-- この段が済んだら、次を出さない（残った隊は nerai を外して近い出撃メンバーを追う）
	owari: string?,
	-- 出撃する拠点の並び（順に使う）。書くと kyoten の代わりに使う
	kyotenList: { string }?,
	-- mumei の枠のうち、1 度だけ出す枠の部隊 ID
	ichidoKiri: { string }?,
	-- mumei の枠のうち、段の効果 Shutsugen で先に出す枠の部隊 ID。始まった時に生きていれば数に入れ、追わせる。効果の okure で
	-- 遅れて出る枠は、出るまでの間も数に入れ、追手の側からは出さない
	sakiDashi: { string }?,
	-- 先に狙わせる将のキャラクター ID（味方の将・首領。1 体に 1 人ずつ。代わりの上忍へは読み替える）
	nerai: { string }?,
	-- 来襲の知らせを、始まりの 1 回だけにする
	raishuIkkai: boolean?,
	-- 出した隊の将が、この拠点の範囲に 1 度入るまで、途中で戦わず・止まらずに来る（#673。ChokkoService。兵が尽きて 1 人になっても、
	-- 出し直しても同じ。先の門が閉じている間は、今いる所で戦いながら開くのを待つ）。入ったら今の追い方。省くと、出た所から今の追い方
	tsukiKyoten: string?,
	-- 段 danGoto の行の oikake（#682）を写す所（OiteMugen.danTeigiOf）。表には書かない（行にだけ書く）
	oikake: boolean?,
	-- 段の番の間だけ差し替える値（段 ID → 行。#673）。書いた欄だけ替え、行の無い段では上の値に戻る。nerai = {} なら誰も先に狙わない
	-- （近い出撃メンバーへ）。doji が減っても、今いる将は消さない。owari の後は、どの行の nerai も使わない
	danGoto: { [string]: OiteDan }?,
}

-- oikake = true の段（#682）は、出ている追手の全員が、逃げる道（Teigi の oikakeMichi）をたどって近い出撃メンバー（nerai があれば割り当てた
-- 将）を追い続ける。離れていれば途中で戦わずに次の拠点へ直行し、近づいたら戦う（Oikake.luau）。新しく出した隊も tsukiKyoten へは
-- 寄らずに追う。出撃メンバーの近く（OiteMugen 節の DeruHanare）の拠点からは出さない（並びの全部が近ければ上の kyoten から、それも近ければ
-- 離れるまで待つ）。省くと今までどおり
export type OiteDan = { nerai: { string }?, doji: number?, kyotenList: { string }?, oikake: boolean? }

-- 倒れたら負けになる味方の将（#664）。段 hajime が済んでから勝つまで、並べた将の誰かが倒れたら負け（GoeiShibo）
export type TaoretaraMake = {
	hajime: string,
	-- 配置の味方の部隊の上忍（本人の ID。首領は書かない）。代わりの上忍に代わった人は負けに数えない
	jonin: { string },
	-- 代わりの上忍が囲みの外で倒れた時に動かす士気の組（Config.Kyuchi.Shiki の名前）。省くと動かさない
	kawariShiki: string?,
	-- 段 hajime が済んだ後に、並べた将と自軍の首領の体力が最大のこの割合より下へ減ったら、「<名前>が危ない！ 救援を」を出す（#675。
	-- KikenShirase.luau）。省くと出さない
	kikenWariai: number?,
}

-- 囲まれていない間の、味方の将の体力の下限（#665）。書いた段の番の間だけ、体力が最大の割合 wariai より下がらない
export type Shita = {
	dan: { string },
	-- 配置の味方の部隊の上忍（本人の ID。代わりの上忍へは読み替える）
	jonin: { string },
	wariai: number,
}

export type Teigi = {
	dan: { Dan },
	-- 最後の段が済んだときの勝ちの理由
	shori: RemoteSchema.ResultReason,
	tsuiju: { Tsuiju }?,
	-- 付いてくる人物を独立した軍団として動かす、段ごとの目標（段 ID → 目標）。書くと、助けた後の人物はリーダーを追わず、
	-- 今の段の目標の拠点へ自分の部隊と歩く（直接は移さない）。書くなら全部の段に書く。省くと今までどおりリーダーを追う
	gunMokuhyo: { [string]: GunMokuhyo }?,
	-- 無限の追手（#212）。省くと出さない
	oiteMugen: OiteMugen?,
	-- 倒せない強敵（#249）。省くと無い
	kyoteki: { Kyoteki }?,
	-- 逃げる道（#682）。拠点 ID を、味方が逃げる順に並べる（2 つ以上。隣どうしは配置のつながりで結ばれていること）。追手（oiteMugen の
	-- danGoto）と強敵（kyoteki の ou）の行の oikake が、この道のりで前後を決めて追う。始めの拠点が、道の外とつながる口。oikake を書くなら必ず書く
	-- （OiteMugen.check）
	oikakeMichi: { string }?,
	-- 窮地（#339）。省くと無い
	kyuchi: { Kyuchi }?,
	-- 倒れたら負けになる味方の将（#664）。省くと無い
	taoretaraMake: TaoretaraMake?,
	-- 囲まれていない間の、味方の将の体力の下限（#665）。省くと無い
	shita: Shita?,
	-- 狙撃（#405）。省くと無い
	sogeki: { Sogeki }?,
	-- 将が生きている間、軍の士気を少しずつ上げる（#406）。省くと無い
	shikiJonin: { ShikiJonin }?,
}

-- 将が生きている間、軍の士気を少しずつ上げる行（#406。伊賀4 の弁天の祝詞）。将 jonin（配置の部隊の上忍）が戦場にいて倒れて
-- いない間、kankaku 秒ごとに軍 gun の士気を ryo 上げる。今の士気が jogen 以上なら上げず、jogen を越える分は削る（量の名前は
-- どれも Config.luau の Dankai 節の Ryo のそのステージの行）。倒すと止まる（再起しても、倒れていない間はまた上げる）。
-- 上げ方は段の効果の ShikiAgeru と同じ（ShikiService.ageru。士気の上がりの知らせも出る）。動かすのは DankaiService
-- kata は、士気を上げる時に将に出させる型（#410。弁天の祝詞 BentenNorito。将の人物の型の ID。型を出している最中・のけぞりの最中・
-- 個体が出ていない時は出さず、士気だけ上げる）。省くと型は出さない
export type ShikiJonin = { jonin: string, gun: string, ryo: string, kankaku: string, jogen: string, kata: string? }

-- 狙撃（#405。伊賀4 の最後の祈りの、孫市の狙撃）の行。段 dan の番の間、撃つ将 ite が、狙う将 mato へ 1 発ずつ撃つ。
-- 秒・回数・威力・帯の形は種類の行（Config.luau の Tobidogu 節の Sogeki）。計算は Tobidogu.luau（sogekiByoOf・sogekiSenOf・
-- kabauOf）、動かすのは TobidoguService（射線の帯は鉄砲と同じ帯）。撃つ瞬間に帯の中へ割って入っているプレイヤーがいれば
-- その人が受け、いなければ狙う将が体力を失う。撃つ将か狙う将が倒れている発は撃たない
export type Sogeki = {
	id: string,
	-- 撃つ段（同じステージの段の ID）。この段の番の間だけ
	dan: string,
	-- 撃つ将（配置の部隊の上忍か、敵軍の首領）と、狙う将（配置の部隊の上忍）のキャラクター ID
	ite: string,
	mato: string,
	-- 種類（Tobidogu 節の Sogeki の行の名前）
	shurui: string,
	-- 狙い始めた時に出す知らせの文のキー（#478。MojiHyo の行。1 回の狙いにつき 1 回、足元の帯の札に出す。画面は狙う将が
	-- 自分の軍の将の時だけ出す）。省くと出さない
	shirase: string?,
}

-- 窮地（#339 の本人の依頼 2026-12-05「罠が発動 -> 味方将を救え -> 救えないと士気が下がる、を一連の流れにしたい」）の罠 1 つ。
-- 流れはどの行も同じ: 発動（味方の将が地域に入る）→ 予兆 → 伏兵が将を囲む → 救えた（伏兵の頭を倒すか、囲む兵を全部倒す）/
-- 救えなかった（囲まれた将が倒される）。制限時間は無い。判断は Kyuchi.luau（表の検査も）、動かすのは KyuchiService。
-- 行ごとの専用の処理は書かない。足すときはこの表の行と、配置の伏兵の頭の部隊（Haichi.luau の machi）、兵数（Config.luau の
-- Butai 節の Heisu）だけ
export type Kyuchi = {
	id: string,
	-- 出る段（同じステージの段の ID）。この段の番の間だけ仕掛かっていて、味方の将が来ないまま段が進んだら消える
	-- （段の欄 kyuchiOkosu を書いた段の行は、段が済む時にその場で発動する。#343）
	dan: string,
	-- 罠の地域。拠点の中心から zure ずれた所が中心で、size は東西（x）と南北（z）の大きさ（スタッド。x は東、z は南が +）
	chiiki: { kyoten: string, zure: { x: number, z: number }, size: { x: number, z: number } },
	-- 段 dan の番が来てから、この秒は発動しない（段の始まりの台詞と目標が出てから囲む。0 より大きい数。省くとすぐ。#660）
	matsuByo: number?,
	-- 囲む伏兵。伏兵の頭（名の無い上忍の将）が率いる待つ部隊の ID（配置の machi。兵数は Butai 節の Heisu のその部隊の行）
	fukuhei: string,
	-- 囲む相手の決め方。kimekata の Saisho は、仕掛かっている間に最初に地域に入った味方の将（もう中にいれば、その将）。
	-- kouho を書くと、その将（キャラクター ID）だけを囲む（並びの順は、同時に入った時にどちらを先にするか）。省くと味方の
	-- 部隊を率いる将の誰でも。操作キャラ・首領・増援の部隊は相手にしない
	aite: { kimekata: "Saisho", kouho: { string }? },
	-- 伏兵の強さの組（Config.luau の Kyuchi 節の Tsuyosa の名前。囲まれた将の体力の減りの速さ）
	tsuyosa: string,
	-- 士気の上下の組（Kyuchi 節の Shiki の名前）
	shiki: string,
	-- 見た目の種類（Kyuchi 節の Mitame の名前。伏兵・糸・狐火。予兆と伏兵の頭の現れの演出が変わるだけで、流れは同じ）
	mitame: string,
	-- ほかの窮地と重ねない（省くと重ねる）。true の行は、同じ段のほかの窮地が予兆・囲みの間と、済んで（救えた・倒された）から
	-- Kyuchi 節の KasanenaiByo 秒の間は発動しない（#339 の PM判断 2026-12-05 17:15。1 人で 1 つずつ救える並びにする行に書く。
	-- 山場で何人も同時に囲む行には書かない）
	kasanenai: boolean?,
	-- 罠の主（#343。伏兵を操る敵の将の率いる待つ部隊の ID。配置の machi）。書くと、この主を持つ行のどれかが最初に発動した時に、
	-- 主の部隊が率いる上忍と一緒に配置の拠点へ出る（段の効果 Shutsugen と同じ出方。段の効果には書かない）。主の上忍が
	-- 倒されると、この主を持つ行で囲まれている将は全員自由になり（救えた。理由 Nushi。囲んでいた伏兵の頭は幻として消え、
	-- 残りの兵は敗走する）、まだ発動していない行は消える（理由 NushiNashi）。何行でも同じ主を書ける。省くと主は無い
	nushi: string?,
	-- 罠の主を伏兵の場所に出す（#500 の PM判断。nushi を書いた行だけ。同じ主の行はそろえる）。true なら、主は配置の拠点でなく、
	-- 最初に発動した行の囲まれる将のそば（Kyuchi.nushiIchiOf。伏兵の頭と同じ向きで頭より先）に出て、この主を持つ行が囲んだ
	-- 将の部隊と交戦する（主が戦場にいて倒れていない間。伏兵と一緒に戦う）。省くと配置の拠点に出て、交戦は方針のまま
	nushiSoba: boolean?,
	-- 罠が起きないまま段が過ぎても主を出す（#500 の PM判断 2026-12-11 20:10。nushi を書いた行だけ。同じ主の行はそろえる）。
	-- true なら、この行が発動しないまま段が進んで消える時（Kieta・DanOwari。時間切れ・条件・窓口の段送りのどれでも）に、
	-- 主がまだ 1 度も出ていなければ、主を出す。場所は nushiSoba なら罠の地域の中心（伏兵の場所）、無ければ配置の拠点。
	-- 出た後の戦い方は方針のまま。もう出た主・倒された主には何もしない。省くと出さない（主の出ない回がありうる）
	nushiDanOwari: boolean?,
	-- ここから下は #665。省くと今までどおり
	-- 2 隊目の伏兵の部隊 ID。両方の頭を倒すまで救えない（下の kashiraDake も付いたのと同じになる）
	fukuhei2: string?,
	-- 囲む兵が尽きても救えたにしない（頭を倒した時だけ救える）
	kashiraDake: boolean?,
	-- 救えた時に、将の体力を最大のこの割合まで戻す（0 より大きく 1 以下）
	kaifuku: number?,
	-- 予兆に入った時に起こす秘計。id は配置の落石地点か大火計地域の ID
	hikei: { shurui: "Rakuseki" | "Daikakei", id: string }?,
	-- 囲みの間、遠くから見える煙の柱を残す
	kemuri: boolean?,
	-- 救えた時のお礼の台詞を出さない
	oreiNashi: boolean?,
}

-- 倒せない強敵（#249 の PM判断 2026-12-04 09:25）。jonin の上忍が戦場に出たら（段の効果 Shutsugen）、Config.luau の Kyoteki 節の
-- 秒だけ無敵で戦い、現れた時に味方軍の士気を下げ、足止めの部隊 ashidome をその場へ向かわせ、秒が尽きたら幻として消える
-- （撃破ではない）。deru・saru は現れた時と去る時の台詞の並び（#369。下の型）。動かすのは KyotekiService
--
-- 「この段が済むまで倒せない」（#309。伊賀4 の準備）。秒と段は役目を分ける（判断は Kyoteki.luau、表の検査も）
-- - 秒（Kyoteki 節の Byo）は「去るまで」。現れてから秒が尽きたら、倒せても倒せなくても幻として消える
-- - 段（taoseruDan）は「倒せるようになるまで」。その段が済むまで無敵で、済んだら無敵が解け、ふつうの将と同じに撃破できる
--   （撃破の札・歓声・撃破数・段の条件 JoninGekiha も、ふつうの将と同じ）。解けた時に taoseru の台詞を 1 本出す
-- - taoseruDan を省くと、戦場にいる間ずっと倒せず、秒で去る（#249 のまま。伊賀3 の行は何も足さない）
-- - taoseruDan を書くと、秒では去らない（段が済むまで居座り、済んだら倒せる）。秒でも去らせたい行だけ byoDeSaru = true を
--   足す（両方: 段が済めば倒せるが、倒されないまま秒が尽きたら幻として消える。段が済む前に秒が尽きても消える）
export type Kyoteki = {
	jonin: string,
	ashidome: string?,
	-- 現れた時・去る時の台詞の並び（#369。ReplicatedStorage.Shared.SerifuNarabi の形: 行ごとに話者・表情・Serifu.luau の ID と、
	-- 起点からの秒 at。省くと 0。秒の小さい順に書く）。送るのは SerifuService.okuruNarabi。話者が撃破中か到着待ちの行だけ
	-- 飛ばし、ほかの行の秒は変えない。去る時の秒 0 の行は、幻として消える前に送る。省くと出さない
	deru: SerifuNarabi.Narabi?,
	saru: SerifuNarabi.Narabi?,
	-- この段（同じステージの段の ID）が済むまで倒せない。省くと、戦場にいる間ずっと倒せない
	taoseruDan: string?,
	-- true なら、出た時から倒せる（無敵を掛けない）。オーラ・段ごとの追い方・知らせだけを使い、撃破はふつうの将と同じ。taoseruDan とは
	-- 一緒に書かない。省くと taoseruDan のとおり
	hajimekaraTaoseru: boolean?,
	-- 秒（Kyoteki 節の Byo）で幻として去るか。省くと、taoseruDan が無ければ去り（#249）、あれば去らない
	byoDeSaru: boolean?,
	-- 倒せるようになった時（taoseruDan の段が済んだ時）の台詞の並び（deru・saru と同じ形）。taoseruDan を書くなら必ず書く
	-- （Kyoteki.kensa）
	taoseru: SerifuNarabi.Narabi?,
	-- 戦場にいる間ずっと体に出す全身のオーラの種類（#331。Config.luau の Aura 節の Shurui の名前）。省くと出さない。
	-- 無敵とは結ばない（倒せるようになっても、去るか倒れるまで出たまま）
	aura: string?,
	-- 登場した所に出す現れの演出の種類（#331。Aura 節の Araware の名前。将の登場の煙 #336 と同じ時に出す）。省くと煙だけ
	araware: string?,
	-- 静かに出るか（#406。開始から戦場にいる強敵）。true なら、現れた時の味方の士気の下げ（Kyoteki 節の ShikiSage）と
	-- 知らせ「強敵 {名前} 現る」を出さない（無敵・見た目・台詞 deru は変えない）。省くと出す（#249 のまま）
	shizukaniDeru: boolean?,
	-- 段ごとの追い方（段 ID → 行。#673）。その段の番が来て okure 秒（省くと 0）たったら、拠点 kyoten の範囲に入るまで、途中で戦わず・
	-- 止まらずに来る（ChokkoService。追手の tsukiKyoten と同じ）。入ったら nerai の将（味方の将か首領。本人の ID）を追い、省くか狙えない間は
	-- 近い出撃メンバーを追う。okure の間は今の所にとどまって戦う。行の無い段は前の行のまま。省くと配置の方針のまま
	ou: { [string]: KyotekiOu }?,
	-- 倒せない間も、当てた手応え（白い光・当たりの音・火花・体の止め・奥義のゲージ）を普通の将と同じに返すか（#681 の本人の指摘 2026-12-27
	-- 「被弾音は普通のものにして」）。体力だけは減らない。のけぞり・吹き飛びは、書かなくても普通の将と同じ。乱舞の途中は、普通の将と同じく
	-- 手応えなし。省くと、倒せない間は手応えなし（#249 のまま）
	tegotae: boolean?,
	-- 現れた時に、その場所で鳴らす音（Sounds.luau の名前。#675）。知らせ「強敵 現る」の太鼓とは別に鳴る。省くと鳴らさない
	deruOto: string?,
}

-- oikake = true の行（#682）は、okure の後、kyoten へ入るのを待たずに、逃げる道（Teigi の oikakeMichi）をたどって相手を追い続ける
-- （OiteDan の oikake と同じ）。kyoten は、追う相手がいない間の行き先になる
export type KyotekiOu = { kyoten: string, okure: number?, nerai: string?, oikake: boolean? }

-- 1回の出撃の記録
export type State = {
	stageId: string,
	-- 今の段の番号（1から）。全部済んだら段の数 + 1
	ima: number,
	-- 1度撃破された上忍
	gekiha: { [string]: boolean },
	-- 1度味方軍に制圧された拠点
	seiatsu: { [string]: boolean },
	-- 目標の指示を出した段の ID
	dashita: { [string]: boolean },
	-- 働いた攻城兵器（#244）
	heiki: { [string]: boolean },
	-- 火がついた所（#702）
	hi: { [string]: boolean },
	-- 今の段の番が来た時刻（susumu に渡した now。#399 の制限時間）。まだ時刻を渡されていない間は nil
	banAt: number?,
	-- 失敗で進んだ段の ID（#399 の時間切れ。#405 の耐える段の将が倒れた時も）
	shippai: { [string]: boolean },
	-- 番の間に、倒れてはいけない将が倒れた耐える段（Taeru）の ID（#405。次の susumu で失敗として進める）。番が来た時に
	-- 将がもう倒れていた段も入る（susumu の taoreteiru）
	taoreta: { [string]: boolean },
	-- 隊の到着の段（TaiTochaku。#657）の ID → 番の間に着いた軍団 ID の集まり（tochakuMiru が覚える。離れても消さない）
	tsuita: { [string]: { [string]: boolean } },
}

-- 隊の到着の段（TaiTochaku。#657）で見る、1 つの隊の今の様子。naka は率いる部隊か将が拠点の範囲の中にいるか、taoreta は率いる将が
-- 倒れているか
export type TaiIma = { naka: boolean, taoreta: boolean }

-- susumu の結果
export type Kekka = {
	-- この呼び出しで済んだ段の ID（済んだ順）
	sunda: { string },
	-- この呼び出しで番が来て、目標の指示をまだ出していない段（無ければ nil）
	tsugi: Dan?,
	-- 全部の段が済んだか
	owari: boolean,
	-- この呼び出しで済んだ段のうち、済む時に窮地を起こす段（段の欄 kyuchiOkosu。#343）の ID（済んだ順）。窓口の tobasu は空
	kyuchiOkosu: { string },
	-- この呼び出しで済んだ段のうち、失敗で進んだ段（時間切れ #399・耐える段の将が倒れた #405）の ID（済んだ順）。sunda にも
	-- 入っている。窓口の tobasu は、失敗として進めた時だけ入る
	shippai: { string },
}

local Dankai = {}

local definitions: { [string]: Teigi } = {
	-- 伊賀2 の新しい配置の灰箱（#159 の PM判断 2026-11-20 の p0〜p5。Stages.luau・Haichi.luau の Iga2Shin）。文は仮。
	-- 4 人は別々の拠点で囲まれていて、1 人ずつ助ける（#199 の本人の依頼 2026-11-27「早期に4人があつまって戦力が充実して
	-- しまうのと、助け出す焦り感が足りない」）。令は味方拠点、結は五の砦、紫苑は九の砦、餡音は十の砦
	Iga2Shin = {
		dan = {
			-- p1: 味方拠点を攻める咲耶と狐白を倒す → 一の門が閉じ、一の砦から追手が湧き、令だけが付いてくる
			{
				id = "Shurai",
				mokuhyo = "DankaiIga2ShinShurai",
				joken = { shurui = "JoninZenin", joninList = { "KariSakuya", "KariKohaku" } },
				koka = {
					{ shurui = "MonShimeru", mon = "Mon1" },
					{ shurui = "Shutsugen", butai = { "TekiOite1", "TekiOite2", "TekiOite3" } },
				},
			},
			-- p2: 四の砦を落とす → 二の門が開く（三の砦は落とさなくてよい。どちらの砦にも人はいない）
			{
				id = "Yonban",
				mokuhyo = "DankaiIga2ShinYonban",
				joken = { shurui = "Seiatsu", kyotenList = { "Toride4" } },
				koka = { { shurui = "MonAkeru", mon = "Mon2" } },
			},
			-- p3: 五の砦へ入る → 岩爺と上忍 2 人が出る
			{
				id = "Goban",
				mokuhyo = "DankaiIga2ShinGoban",
				joken = { shurui = "Totatsu", kyoten = "Toride5" },
				koka = { { shurui = "Shutsugen", butai = { "TekiGanzi", "TekiGoei1", "TekiGoei2" } } },
			},
			-- p3: 3 人を倒す → 三の門が開き、五の砦で囲まれていた結が付いてくる。同じ壁の西の抜け道の門（八の砦 → 七の砦。
			-- #334）も一緒に開く
			{
				id = "GobanGekiha",
				mokuhyo = "DankaiIga2ShinGobanGekiha",
				joken = { shurui = "JoninZenin", joninList = { "KariGanzi", "KariGoei1", "KariGoei2" } },
				koka = { { shurui = "MonAkeru", mon = "Mon3" }, { shurui = "MonAkeru", mon = "NukeMon" } },
			},
			-- p4: 七の砦へ入る → 岩爺・咲耶・狐白が別の出会いとして出る
			{
				id = "Nanaban",
				mokuhyo = "DankaiIga2ShinNanaban",
				joken = { shurui = "Totatsu", kyoten = "Toride7" },
				koka = { { shurui = "Shutsugen", butai = { "TekiGanziAto", "TekiSakuyaAto", "TekiKohakuAto" } } },
			},
			-- p4: 3 人を倒す → 最後の門が開く
			{
				id = "NanabanGekiha",
				mokuhyo = "DankaiIga2ShinNanabanGekiha",
				joken = {
					shurui = "JoninZenin",
					joninList = { "KariGanziAto", "KariSakuyaAto", "KariKohakuAto" },
				},
				koka = { { shurui = "MonAkeru", mon = "Mon4" } },
			},
			-- 救出（#199）: 九の砦と十の砦を両方落とす（順は問わない）→ 五の門が開く（開始時は閉じている）。紫苑（九の砦）と
			-- 餡音（十の砦）は、それぞれの砦を落とした時に付いてくる
			{
				id = "Kyushutsu",
				mokuhyo = "DankaiIga2ShinKyushutsu",
				joken = { shurui = "Seiatsu", kyotenList = { "Toride9", "Toride10" } },
				koka = { { shurui = "MonAkeru", mon = "Mon5" } },
			},
			-- 罠（本人の指示 2026-11-27）: 五の門を抜けて十一の砦へ入る → 岩爺が 3 人出る（幻術）。目標の文は罠を明かさない。
			-- #202（本人の依頼 2026-11-27）: 3 人が出た時に、敵軍の士気を大きく上げ、この戦いの間は敵軍に兵站切断の弱体を
			-- 掛けず、外のアトザがすぐ六の門を開けて駆けつける（tsuiju のアトザがこの段で動き出す。「ヤバい！となったタイミングで
			-- すぐ出てきて、みんなと一緒にガンジーと戦ってほしい」）。五の門は閉じない（前は閉じた。閉じると、門の南に残った
			-- 4 人とハヤテが戦いの間じゅう門の手前で待ち、一緒に戦えない）
			{
				id = "Wana",
				mokuhyo = "DankaiIga2ShinWana",
				joken = { shurui = "Totatsu", kyoten = "Toride11" },
				koka = {
					{ shurui = "Shutsugen", butai = { "TekiWana1", "TekiWana2", "TekiWana3" } },
					{ shurui = "ShikiAgeru", gun = "Tekigun" },
					{ shurui = "SetsudanMenjo", gun = "Tekigun", on = true },
					{ shurui = "MonAkeru", mon = "Mon6" },
				},
			},
			-- 罠: 3 人を全員倒す（#202 の本人の指示 2026-11-28「3体倒さないと終わらないようにしたい」。前は 1 人倒すと
			-- 残りの 2 人が幻として消えた。JoninDareka と効果 JoninKieru・GekihaShirase の仕組みは残してあるが、この表では
			-- 使わない）。倒した 1 人ごとに「岩爺を撃破！」をその場で出す（gekihaSugu）。済んだら、敵軍の弱体の免除を戻す
			{
				id = "WanaGekiha",
				mokuhyo = "DankaiIga2ShinWanaGekiha",
				joken = {
					shurui = "JoninZenin",
					joninList = { "KariGanziGen1", "KariGanziGen2", "KariGanziGen3" },
				},
				gekihaSugu = true,
				koka = {
					{ shurui = "SetsudanMenjo", gun = "Tekigun", on = false },
				},
			},
			-- p5: 岩爺 3 人を倒した後に、六の門を抜けて脱出地点へ着く → 勝ち（到達は番の間だけ見るので、3 人を倒す前に
			-- 脱出地点へ着いても勝ちにならない。#202）
			{
				id = "Dasshutsu",
				mokuhyo = "DankaiIga2ShinDasshutsu",
				joken = { shurui = "Totatsu", kyoten = "DasshutsuChi" },
			},
		},
		shori = "Dasshutsu",
		-- 無限の追手（#212。本人の依頼 2026-11-29）。襲来の段が済んだ時（追手 3 隊が一の砦から出る時。最初の 1 回）から、
		-- 八の砦（本人の答え「左側の敵拠点」）から 60 秒に 1 回。五の砦の岩爺（本人の答え「1 人目の岩爺」）を倒すまでは
		-- 名の無い上忍、倒した後は咲耶と狐白を交互に（最初の出会いの 2 人を、同じ体・型のまま八の砦から出し直す。兵は 80）。
		-- 七の砦の 2 度目の咲耶・狐白（KariSakuyaAto・KariKohakuAto）が生きて出ている間は、同じ人物を出さない。
		-- 咲耶か狐白が出る時は、どちらの回も狐白が一言（Serifu.luau の Iga2ShinOiteMugen）。
		-- 八の砦が敵軍の拠点でなくなったら出さない（味方の軍団は八の砦を目指さないので、落とすのはプレイヤーだけ。
		-- gunMokuhyo の並びに八の砦は無い）
		oiteMugen = {
			kyoten = "Toride8",
			hajime = "Shurai",
			kirikae = "KariGanzi",
			mumei = { "TekiMugen1", "TekiMugen2" },
			namae = { "TekiSakuya", "TekiKohaku" },
			serifu = { speaker = "KariKohaku", hyojo = "Tsujo", id = "Iga2ShinOiteMugen" },
			-- 追手として出た回の将は、攻撃と体力が 1.5 倍（#232 の本人の依頼 2026-12-01。最初の出会いの咲耶・狐白は変えない）。
			-- 咲耶と狐白の体力だけは 700（Config.luau の Stats 節の TsuyosaKumiHito。2026-12-18）
			tsuyosa = "Oite",
		},
		tsuiju = {
			{ id = "KariRei", kyoten = "MikataKyoten", dan = "Shurai", kakomare = true },
			{ id = "KariYui", kyoten = "Toride5", dan = "GobanGekiha", kakomare = true },
			{ id = "KariAnne", kyoten = "Toride10", seiatsu = "Toride10", kakomare = true },
			{ id = "KariShion", kyoten = "Toride9", seiatsu = "Toride9", kakomare = true },
			-- アトザ（風魔）は、六の門の外の脱出地点で待ち、十一の砦に岩爺 3 人が出たら（段 Wana が済んだら）すぐ門を開けて
			-- 味方として動き出す（#202 の本人の依頼 2026-11-27「アトザが来るのが遅くて『何しに来たの？』状態」。前は罠の将が
			-- 1 人倒れた後。本人の指示 2026-11-27「アトザが外から扉を開けて共闘 → 脱出成功」）。囲まれていない（体力は時間で減らない）
			-- アトザは伊賀1 では敵軍の首領なので、ここでも首領の格（のけぞりの窓が首領の窓。#215。欄はキャラクターの定義表の
			-- shuryoKaku。Characters.luau）
			{ id = "Atoza", kyoten = "DasshutsuChi", dan = "Wana" },
		},
		-- 助けた人物とハヤテは、プレイヤーを追わない。脱出へ続く敵軍の拠点を順に狙う（本人の依頼 2026-11-24
		-- 「護衛追従ではなく、既存の門・物語・脱出条件を変えずに脱出につながる敵拠点を順に狙う」）。並びの先頭から、
		-- 味方軍がまだ 1 度も落としていない拠点を目指し、閉じた門の向こうなら手前で待つか、近くに残った敵軍の将へ向かう
		-- （Tsuiju.shinroOf）。段が進むと、通り過ぎた拠点は並びから外れる（落とさずに先へ進んだプレイヤーに置いていかれない）。
		-- - 襲来: 令は味方拠点（自分の持ち場）。ハヤテは陣から一の砦・二の砦を順に攻めて味方拠点へ
		-- - 四の砦: 令とハヤテは四の砦へ
		-- - 五の砦から先: 五の砦・六の砦・七の砦・九の砦・十の砦・十一の砦・脱出地点の順。到達の段が済むたびに、その手前の
		--   拠点を並びから外す。結は五の砦の 3 人を倒した後から、紫苑・餡音は九の砦・十の砦を落とした後から加わる
		-- - 救出: 九の砦・十の砦の順（先に落ちた砦は飛ばして、残った砦へ）。五の門は閉じているので、その先へは行かない
		-- - 罠の将を倒す段: 五の門は開いたままなので、4 人とハヤテも十一の砦へ入って岩爺と戦う。アトザは脱出地点から
		--   六の門を抜けて十一の砦へ入って共闘する（#202。アトザが動き出すのは段 Wana が済んだ後なので、アトザの並びは
		--   罠の将を倒す段と脱出の段に書く）。アトザの並びは十一の砦だけにする（脱出地点を後ろに並べると、十一の砦が先に
		--   落ちていたとき、残った将へ向かわずに脱出地点から動かない。Tsuiju.shinroOf の 2 と 3）
		-- - 脱出: アトザは十一の砦に残る
		gunMokuhyo = {
			Shurai = { kyoten = { "MikataKyoten" }, shuryo = { "Toride1", "Toride2", "MikataKyoten" } },
			Yonban = { kyoten = { "Toride4" } },
			Goban = {
				kyoten = { "Toride5", "Toride6", "Toride7", "Toride9", "Toride10", "Toride11", "DasshutsuChi" },
			},
			GobanGekiha = {
				kyoten = { "Toride5", "Toride6", "Toride7", "Toride9", "Toride10", "Toride11", "DasshutsuChi" },
			},
			Nanaban = { kyoten = { "Toride6", "Toride7", "Toride9", "Toride10", "Toride11", "DasshutsuChi" } },
			NanabanGekiha = { kyoten = { "Toride7", "Toride9", "Toride10", "Toride11", "DasshutsuChi" } },
			Kyushutsu = { kyoten = { "Toride9", "Toride10", "Toride11", "DasshutsuChi" } },
			Wana = { kyoten = { "Toride9", "Toride10", "Toride11", "DasshutsuChi" } },
			WanaGekiha = { kyoten = { "Toride11", "DasshutsuChi" }, hito = { Atoza = { "Toride11" } } },
			Dasshutsu = { kyoten = { "DasshutsuChi" }, hito = { Atoza = { "Toride11" } } },
		},
	},
	-- 伊賀3「甲賀の城 総攻め」の骨組み（#159 の PM判断 2026-12-03 14:20 の do 5。Stages.luau・Haichi.luau の Iga3）。本人の確定
	-- （2026-12-03）の 6 段に、奥曲輪（#340）と門番（6 段のイズナ。本人 2026-12-28）の段を足した 8 段を、今ある条件・効果だけで仮に通す。文は仮。3 段は攻城兵器を守る（#244）。罠・櫓・援軍の門・
	-- 倒せない強敵は、後の作業で足す（今は近い条件に替えてある。替えた所は docs/map/iga-3.md）
	-- - 味方の将は付いてくる人物（tsuiju）にしない（配置の部隊の将。Haichi.luau）。無限の追手も無い
	-- - 制圧と撃破は番の前に起きても覚えるので、味方の軍団が先に落とした拠点・倒した将は、番が来た時に済んでいる
	-- 甲賀1「消えた咲耶」（#586。親 #585 の 4 段）
	Koga1 = {
		dan = {
			-- 1 救援: 谷口の陣を落とす → 東の陣の狐白の分身と西の陣のゴコウが、持ち場から攻めに動き出す
			{
				id = "Kyuen",
				mokuhyo = "DankaiKoga1Kyuen",
				joken = { shurui = "Seiatsu", kyotenList = { "TaniguchiJin" } },
				koka = { { shurui = "Ugokidasu", butai = { "TekiBunshin", "TekiGoko" } } },
			},
			-- 2 囲み: 砦前の陣を落とす → 砦の門が開き、開始時から砦の中で咲耶と戦っている狐白が、持ち場を離れて攻めに動き出す
			-- （#654 の本人の依頼 2026-12-26「扉が開くタイミングを、砦前の拠点を落としたときにして」「砦の中に最初からコハクが
			-- いるようにしといて」。前は、狐白の分身とゴコウの 2 人を倒すと開き、狐白は 3 段の後に出た）。分身とゴコウは倒さなくてよい
			{
				id = "Kakomi",
				mokuhyo = "DankaiKoga1Kakomi",
				joken = { shurui = "Seiatsu", kyotenList = { "ToridMae" } },
				koka = {
					{ shurui = "MonAkeru", mon = "ToridMon" },
					{ shurui = "Ugokidasu", butai = { "TekiKohaku" } },
				},
			},
			-- 3 合流: 奥の砦へたどり着く
			{
				id = "Goryu",
				mokuhyo = "DankaiKoga1Goryu",
				joken = { shurui = "Totatsu", kyoten = "OkuToride" },
			},
			-- 4 決着: 狐白を倒す → 勝ち
			{
				id = "Kecchaku",
				mokuhyo = "DankaiKoga1Kecchaku",
				joken = { shurui = "JoninGekiha", jonin = "KariKohakuKo" },
				gekihaSugu = true,
			},
		},
		shori = "TekigunShuryoGekiha",
	},
	-- 甲賀3「望まぬ進軍」（#694。配置は Haichi.luau の Koga3、図は docs/map/koga-3.md）
	Koga3 = {
		dan = {
			-- 1 城の外: 外の陣 3 つを落とす → 地下道の途中の岩が消える（プレイヤーだけが通れる。Haichi.luau の chika）。岩爺と兵が前の陣へ進む
			{
				id = "SotoJin",
				mokuhyo = "DankaiKoga3SotoJin",
				joken = { shurui = "Seiatsu", kyotenList = { "NishiBayashi", "MaeJin", "HigashiNo" } },
				koka = {
					{ shurui = "MonAkeru", mon = "ChikaMon" },
					{ shurui = "ShuryoIdo", gun = "Mikatagun", kyoten = "MaeJin" },
					{ shurui = "TaiIdo", butai = { "MikataGanziHei" }, kyoten = "MaeJin" },
				},
			},
			-- 2 忍び込み: 地下道から入って、番所 2 つと一の砦のどれか 1 つを落とす。落とした所の門が開き（配置の門の欄 akuKyoten）、
			-- 外の 4 隊が、そこから城へ攻め込む（配置の部隊の欄 matanai。本人 2027-01-01「とびら一個開いたらみんなそこから攻め込んで」。
			-- #704）。岩爺は前の陣に残る（一の門がまだ閉じていることがある）
			{
				id = "Shinobi",
				mokuhyo = "DankaiKoga3Shinobi",
				serifuSaki = true,
				joken = { shurui = "Seiatsu", kyotenList = { "NishiBan", "Toride1", "HigashiBan" }, kazu = 1 },
			},
			-- 3 三の丸: 一・三・中・四の砦を落とす → 岩爺と兵が、一の門を通って中の砦へ（ここから動かない。一の砦が落ちているので、一の門は
			-- 開いている）。火をつける所 3 つに、伊賀の隊が出る
			{
				id = "Sannomaru",
				mokuhyo = "DankaiKoga3Sannomaru",
				serifuSaki = true,
				joken = { shurui = "Seiatsu", kyotenList = { "Toride1", "Toride3", "NakaToride", "Toride4" } },
				koka = {
					{ shurui = "ShuryoIdo", gun = "Mikatagun", kyoten = "NakaToride" },
					{ shurui = "TaiIdo", butai = { "MikataGanziHei" }, kyoten = "NakaToride" },
					{ shurui = "Shutsugen", butai = { "TekiHi1", "TekiHi2", "TekiHi3" } },
				},
			},
			-- 4 火計: 3 か所に火をつける（#702）→ 奥への門 2 つが開き、金鬼が中の砦へ攻めてくる。コンガは中の砦に残って
			-- 岩爺を支える（戦線のままだと、取り返された南の拠点へ戻る）
			{
				id = "Kakei",
				mokuhyo = "DankaiKoga3Kakei",
				serifuSaki = true,
				-- 味方の 4 隊は、砦で待たずに、火をつける所を守る 3 隊へ向かう（joninList。宇迦とイズナは西の将へ）。番所が敵のまま残っていれば、先に番所を
				-- 落としてから向かう隊がある（Haichi.luau の matanai）
				joken = {
					shurui = "HiTsuke",
					hiList = { "HiNishi", "HiNaka", "HiHigashi" },
					joninList = { "KariIgaHi1", "KariIgaHi2", "KariIgaHi3" },
				},
				koka = {
					{ shurui = "MonAkeru", mon = "HachiMon" },
					{ shurui = "MonAkeru", mon = "NiMon" },
					{ shurui = "Ugokidasu", butai = { "TekiKanaOni" } },
					{ shurui = "TaiIdo", butai = { "MikataKonga" }, kyoten = "NakaToride", hashiru = true },
				},
			},
			-- 5 二の丸: 八の砦か五の砦を落とす → 抜け道の門と三の門が開く。コンガとハヤテの台詞のあと、外の陣が 西 → 東 → 前 の順に伊賀へ
			-- 戻り、戻った所に 1 隊ずつ出る。取り返しより先に、於兎は東の 五 → 六 → 七の砦、宇迦とイズナは西の 八 → 七の砦を、順に落とし
			-- ながら進ませる（#709。途中の砦を素通りせず、南へも引き返さない）
			{
				id = "Ninomaru",
				mokuhyo = "DankaiKoga3Ninomaru",
				serifuSaki = true,
				joken = { shurui = "Seiatsu", kyotenList = { "Toride8", "Toride5" }, kazu = 1 },
				koka = {
					{ shurui = "MonAkeru", mon = "NukeMon" },
					{ shurui = "MonAkeru", mon = "SanMon" },
					{
						shurui = "TaiIdo",
						butai = { "MikataOto" },
						kyoten = "Toride5",
						sensen = { "Toride5", "Toride6", "Toride7" },
						hashiru = true,
						torikiru = true,
					},
					{
						shurui = "TaiIdo",
						butai = { "MikataUka", "MikataIzuna" },
						kyoten = "Toride8",
						sensen = { "Toride8", "Toride7" },
						hashiru = true,
						torikiru = true,
					},
					-- コンガの行（SenkyoSerifu.luau の Koga3Taimatsu）の直後に続ける。ハヤテは戦場にいないので、声だけの行
					{
						shurui = "Serifu",
						narabi = {
							{ speaker = "Hayate", hyojo = "Ikari", id = "Koga3Hayate", at = 0.1, gun = "Tekigun" },
						},
					},
					{
						shurui = "Seiatsu",
						gun = "Tekigun",
						kyoten = "NishiBayashi",
						joninNokosu = true,
						okure = 22,
					},
					{ shurui = "Shutsugen", butai = { "TekiHayate1" }, okure = 22 },
					{ shurui = "Seiatsu", gun = "Tekigun", kyoten = "HigashiNo", joninNokosu = true, okure = 30 },
					{ shurui = "Shutsugen", butai = { "TekiHayate2" }, okure = 30 },
					{ shurui = "Seiatsu", gun = "Tekigun", kyoten = "MaeJin", joninNokosu = true, okure = 38 },
					{ shurui = "Shutsugen", butai = { "TekiHayate3" }, okure = 38 },
				},
			},
			-- 6a 本丸: 誰かが七の砦に着く → 番所 2 つと一の砦が伊賀へ戻る。遅れは、5 段の最後の 38 秒より後になる秒（5 段が済んでから七の砦
			-- まで 3.7 秒はかかる）。ここから再出撃は中の砦で、本陣は落ちない
			{
				id = "Honmaru",
				mokuhyo = "DankaiKoga3Honmaru",
				serifuSaki = true,
				joken = { shurui = "Totatsu", kyoten = "Toride7" },
				saishutsugeki = "NakaToride",
				mamoruKyoten = { "KogaJin" },
				koka = {
					-- 火をつける所で生き残った隊が、八・五の砦へ引く
					{ shurui = "Ugokidasu", butai = { "TekiHi1", "TekiHi2", "TekiHi3" } },
					{ shurui = "Seiatsu", gun = "Tekigun", kyoten = "NishiBan", joninNokosu = true, okure = 36 },
					{ shurui = "Shutsugen", butai = { "TekiHayate4" }, okure = 36 },
					{ shurui = "Seiatsu", gun = "Tekigun", kyoten = "HigashiBan", joninNokosu = true, okure = 44 },
					{ shurui = "Shutsugen", butai = { "TekiHayate5" }, okure = 44 },
					{ shurui = "Seiatsu", gun = "Tekigun", kyoten = "Toride1", joninNokosu = true, okure = 52 },
					{ shurui = "Shutsugen", butai = { "TekiHayate6" }, okure = 52 },
				},
			},
			-- 6b 令: 令を倒せば勝ち
			{
				id = "Rei",
				mokuhyo = "DankaiKoga3Rei",
				joken = { shurui = "JoninGekiha", jonin = "KariReiIga" },
				saishutsugeki = "NakaToride",
				mamoruKyoten = { "KogaJin" },
			},
		},
		shori = "TekigunShuryoGekiha",
	},
	-- 甲賀2「岩爺の追撃」（#656・#669。配置は Haichi.luau の Koga2、図は docs/map/koga-2.md）
	Koga2 = {
		dan = {
			-- 1 渡河: 橋を渡って橋向こうの陣を落とす → ゴコウが敵の本陣に出て、中の陣の番頭 2 人は戦わずにそこへ引いていく。味方の
			-- 3 隊は自分の谷の野営まで駆け、そこから攻め上がる（奥まで行っているほど、退く途中の災難が増える）。橋は次の段から爆破まで、
			-- 俵で塞いでプレイヤーを渡らせない（hashiTome。本人 2026-12-27「間違って通っちゃいそう」）
			{
				id = "Toka",
				mokuhyo = "DankaiKoga2Toka",
				joken = { shurui = "Seiatsu", kyotenList = { "HashiMukou" } },
				koka = {
					{ shurui = "Shutsugen", butai = { "TekiGoko" } },
					{ shurui = "TaiIdo", butai = { "TekiHira1", "TekiHira2" }, kyoten = "OkuHonjin" },
					{
						shurui = "TaiIdo",
						butai = { "MikataUka" },
						kyoten = "NishiYaei",
						sensen = { "NishiYaei", "NishiTani", "NishiOku" },
					},
					{
						shurui = "TaiIdo",
						butai = { "MikataKonga" },
						kyoten = "NakaYaei",
						sensen = { "NakaYaei", "NakaTani", "OkuHonjin" },
					},
					{
						shurui = "TaiIdo",
						butai = { "MikataOto" },
						kyoten = "HigashiYaei",
						sensen = { "HigashiYaei", "HigashiTani", "HigashiOku" },
					},
				},
			},
			-- 2 追撃: ゴコウを倒す → 罠が開く。北の奥から大軍の先手 2 隊が来て野営の列で止まり、味方の 3 隊は兵を満たしてから橋向こうの陣へ
			-- 退く。岩爺が橋を渡って迎えに出る。ここから、3 人の誰が倒れても負け（下の taoretaraMake）
			{
				id = "Tsuigeki",
				mokuhyo = "DankaiKoga2Tsuigeki",
				joken = { shurui = "JoninGekiha", jonin = "KariGoko" },
				gekihaSugu = true,
				saishutsugeki = "HashiMukou",
				hashiTome = true,
				koka = {
					{ shurui = "Shutsugen", butai = { "TekiJin1", "TekiJin2" } },
					{ shurui = "TaiIdo", butai = { "TekiJin1" }, kyoten = "NishiYaei" },
					{ shurui = "TaiIdo", butai = { "TekiJin2" }, kyoten = "HigashiYaei" },
					{ shurui = "ShikiSageru", gun = "Mikatagun", ryo = "WanaShiki" },
					{ shurui = "Hojuu", butai = { "MikataOto", "MikataUka", "MikataKonga" } },
					{
						shurui = "TaiIdo",
						butai = { "MikataOto", "MikataUka", "MikataKonga" },
						kyoten = "HashiMukou",
					},
					{ shurui = "ShuryoIdo", gun = "Mikatagun", kyoten = "HashiMukou" },
				},
			},
			-- 3 救出: 退く途中で囲まれる 3 隊（下の kyuchi）を救い、橋向こうの陣にそろえる。囲まれた将は救うまで動かないので、保険の秒は
			-- 書かない（放っておけば将が倒れて負ける）。大軍の先手は、そろった後に 1 列目まで寄せる
			{
				id = "Kyushutsu",
				mokuhyo = "DankaiKoga2Kyushutsu",
				serifuSaki = true,
				joken = {
					shurui = "TaiTochaku",
					gundanList = { "MikataOto", "MikataUka", "MikataKonga" },
					kyoten = "HashiMukou",
				},
				saishutsugeki = "HashiMukou",
				hashiTome = true,
				koka = {
					{ shurui = "TaiIdo", butai = { "TekiJin1" }, kyoten = "NishiJin" },
					{ shurui = "TaiIdo", butai = { "TekiJin2" }, kyoten = "HigashiJin" },
				},
			},
			-- 4 合流: プレイヤーが橋向こうの陣へ戻る → 岩爺が「橋を渡るぞ」と言った直後に橋が爆ぜ（見せ場）、シンラが名乗り出て攻めて来る
			-- （本人 2026-12-28「この直後 橋が爆破され、シンラが「橋は僕が落としたよ」的なセリフ吐きながら出てきてほしい」）。1 列目の
			-- 3 つの陣は敵が取り返し、シンラと先手 2 隊が陣へ直行する（下の oiteMugen の tsukiKyoten）。コンガが船を探しに離れ、残る 2 人は
			-- 体力を戻す。戻るまで橋を落とさないので、爆破は必ず見られる。岩爺の言い終わり（1 本 5.5 秒）に爆発を、コンガの台詞の途中に
			-- 離脱を合わせる。もう陣にいても 12 秒は待つ（この段の目標の札は約 11 秒続き、出ている間に進むと、札がそのまま次の目標に替わって、岩爺の
			-- 台詞が爆発の後ろへ回る）。見せ場の間（爆発の 0.8 秒前から 2.2 秒後）は台詞の帯が隠れるので、シンラはその後に出し、出てから行を送る
			{
				id = "Goryu",
				mokuhyo = "DankaiKoga2Goryu",
				joken = { shurui = "Totatsu", kyoten = "HashiMukou", matsuByo = 12 },
				saishutsugeki = "HashiMukou",
				hashiTome = true,
				koka = {
					{ shurui = "Shutsugen", butai = { "TekiShinra" }, okure = 7.9 },
					{
						shurui = "Serifu",
						narabi = {
							{ speaker = "KariGanziKo", hyojo = "Tsujo", id = "Koga2Sorou" },
							{ speaker = "KariShinra", hyojo = "Yorokobi", id = "Koga2Shinra", at = 8.5 },
							{ speaker = "KariUkaKo", hyojo = "Odoroki", id = "Koga2Hashi1", at = 14 },
							{ speaker = "KariKongaKo", hyojo = "Ikari", id = "Koga2Hashi2", at = 19.5 },
							-- 船待ちの間、約 40 秒おきに弱音がこぼれ、岩爺が励ます（本人 2026-12-27。#683）。Koga2Fune1 は残り 2:00
							{ speaker = "KariOtoKo", hyojo = "Kumon", id = "Koga2Yowane1", at = 40 },
							{ speaker = "KariGanziKo", hyojo = "Tsujo", id = "Koga2Hagemi1", at = 46 },
							{ speaker = "KariUkaKo", hyojo = "Kumon", id = "Koga2Yowane2", at = 72 },
							{ speaker = "KariGanziKo", hyojo = "Ikari", id = "Koga2Hagemi2", at = 78 },
							{ speaker = "KariKongaKo", hyojo = "Yorokobi", id = "Koga2Fune1", at = 120 },
							{ speaker = "KariOtoKo", hyojo = "Yorokobi", id = "Koga2Fune1Oto", at = 126 },
						},
					},
					{ shurui = "HashiOchi", okure = 5.5, miseba = true },
					{
						shurui = "JoninHanareru",
						jonin = { "KariKongaKo" },
						-- 川べりを東の関の手前まで
						ichi = { kyoten = "HashiMukou", zure = { x = 95, z = 65 } },
						okure = 24.5,
					},
					{ shurui = "JoninKaifuku", jonin = { "KariUkaKo", "KariOtoKo" }, wariai = 1 },
					{ shurui = "Hojuu", butai = { "MikataUka", "MikataOto" } },
					{ shurui = "Seiatsu", gun = "Tekigun", kyoten = "NishiJin", joninNokosu = true },
					{ shurui = "Seiatsu", gun = "Tekigun", kyoten = "NakaJin", joninNokosu = true },
					{ shurui = "Seiatsu", gun = "Tekigun", kyoten = "HigashiJin", joninNokosu = true },
				},
			},
			-- 5 船待ち: 橋向こうの陣で 岩爺・宇迦・於兎 を 4 分守る（本人 2026-12-27「4:00に変更しようか」。#683）。残りの秒は 3 つの段を通して
			-- 4:00 から減る（nokoriTasu）。1 つ目はシンラがプレイヤーへ、先手 2 隊が宇迦・於兎へ来る
			{
				id = "Funamachi",
				mokuhyo = "DankaiKoga2Funamachi",
				serifuSaki = true,
				joken = { shurui = "Taeru", byo = 80, kyoten = "HashiMukou" },
				saishutsugeki = "HashiMukou",
				mamoruKyoten = { "HashiMukou" },
				nokoriByo = true,
				nokoriTasu = 160,
				koka = {
					{ shurui = "JoninKaifuku", jonin = { "KariUkaKo", "KariOtoKo" }, wariai = 1 },
					{ shurui = "Hojuu", butai = { "MikataUka", "MikataOto" } },
				},
			},
			-- 2 つ目は敵の将 3 体が 岩爺・宇迦・於兎 を 1 人ずつ狙う。始めの 40 秒ごろ、コンガが船を見つけたと知らせる（4 段の台詞の並びの at）→
			-- 残り 1 分半で、操られた咲耶と狐白が来る（本人「残り1分半で咲耶とコハクが登場してほしい。ここで、ああ倒せないヤバいって思って
			-- ほしい」）
			{
				id = "Funamachi2",
				mokuhyo = "DankaiKoga2Funamachi2",
				joken = { shurui = "Taeru", byo = 70, kyoten = "HashiMukou" },
				saishutsugeki = "HashiMukou",
				mamoruKyoten = { "HashiMukou" },
				nokoriByo = true,
				nokoriTasu = 90,
				koka = {
					{ shurui = "Shutsugen", butai = { "TekiSakuya", "TekiKohaku" } },
					{ shurui = "JoninKaifuku", jonin = { "KariUkaKo", "KariOtoKo" }, wariai = 1 },
					{ shurui = "JoninKaifuku", jonin = { "KariGanziKo" }, wariai = 0.6 },
					{ shurui = "Hojuu", butai = { "MikataUka", "MikataOto" } },
					{
						shurui = "Serifu",
						narabi = {
							{ speaker = "KariOtoKo", hyojo = "Odoroki", id = "Koga2Sakuya1" },
							{ speaker = "KariUkaKo", hyojo = "Odoroki", id = "Koga2Yowane3", at = 25 },
							{ speaker = "KariGanziKo", hyojo = "Ikari", id = "Koga2Ganzi2", at = 45 },
							{ speaker = "KariGanziKo", hyojo = "Ikari", id = "Koga2Hagemi3", at = 75 },
						},
					},
				},
			},
			-- 3 つ目は 2 人を引きつけてしのぐ（咲耶は岩爺へ、狐白はプレイヤーへ。下の kyoteki の ou）→ 船は橋の残骸で陣へ着けられず、
			-- 東の渡し場に着く。1 つ目の関をコンガが開け、追手の出し足しは止まる
			{
				id = "Funamachi3",
				mokuhyo = "DankaiKoga2Funamachi3",
				serifuSaki = true,
				joken = { shurui = "Taeru", byo = 90, kyoten = "HashiMukou" },
				saishutsugeki = "HashiMukou",
				mamoruKyoten = { "HashiMukou" },
				nokoriByo = true,
				koka = {
					{
						shurui = "FuneTsuku",
						jonin = { "KariKongaKo" },
						ichi = { kyoten = "Kawa3", zure = { x = 0, z = 49 } },
					},
					{ shurui = "MonAkeru", mon = "Seki1" },
					{ shurui = "JoninKaifuku", jonin = { "KariUkaKo", "KariOtoKo" }, wariai = 1 },
					{ shurui = "JoninKaifuku", jonin = { "KariGanziKo" }, wariai = 0.6 },
					{ shurui = "Hojuu", butai = { "MikataUka", "MikataOto" } },
					{ shurui = "ShuryoIdo", gun = "Mikatagun", kyoten = "Kawa1", chokko = true },
					{ shurui = "TaiIdo", butai = { "MikataUka", "MikataOto" }, kyoten = "Kawa1", hashiru = true },
					{
						shurui = "Serifu",
						narabi = {
							{ speaker = "KariKongaKo", hyojo = "Ikari", id = "Koga2Fune2" },
							{ speaker = "KariKongaKo", hyojo = "Yorokobi", id = "Koga2Seki1" },
						},
					},
				},
			},
			-- 6〜8 退き道（本人 2026-12-27「橋から船に向かうまでも3拠点ぐらい経てほしい。またそこで関門が設けられており、シンラや
			-- ゴコウが再登場してほしい」）。関が開くたびに、岩爺・宇迦・於兎もプレイヤーと一緒に次の敵の拠点へ走る（#682 の本人
			-- 2026-12-27「一緒に逃げる感じを出したい」）。再出撃は 1 つ手前の拠点。後ろの関は閉じないので、咲耶と狐白、名の無い追手が追い続ける
			-- （下の oikakeMichi・kyoteki の ou・oiteMugen の danGoto）
			-- 6 1 つ目の関を抜けて川辺の陣を落とす → 2 つ目の関が開き、岩間の陣にゴコウが出る
			{
				id = "Seki1",
				mokuhyo = "DankaiKoga2Seki1",
				serifuSaki = true,
				joken = { shurui = "Seiatsu", kyotenList = { "Kawa1" } },
				saishutsugeki = "HashiMukou",
				mamoruKyoten = { "HashiMukou" },
				koka = {
					{ shurui = "Shutsugen", butai = { "TekiGokoSai" } },
					{ shurui = "MonAkeru", mon = "Seki2" },
					{ shurui = "JoninKaifuku", jonin = { "KariUkaKo", "KariOtoKo" }, wariai = 1 },
					{ shurui = "JoninKaifuku", jonin = { "KariGanziKo" }, wariai = 0.6 },
					{ shurui = "Hojuu", butai = { "MikataUka", "MikataOto" } },
					{ shurui = "ShuryoIdo", gun = "Mikatagun", kyoten = "Kawa2", chokko = true },
					{ shurui = "TaiIdo", butai = { "MikataUka", "MikataOto" }, kyoten = "Kawa2", hashiru = true },
					{
						shurui = "Serifu",
						narabi = { { speaker = "KariGokoSai", hyojo = "Yorokobi", id = "Koga2GokoSai1" } },
					},
				},
			},
			-- 7 岩間の陣を落とし、ゴコウを退ける → 3 つ目の関が開いて、渡し場の陣にシンラが出る
			{
				id = "Seki2",
				mokuhyo = "DankaiKoga2Seki2",
				serifuSaki = true,
				joken = { shurui = "Seiatsu", kyotenList = { "Kawa2" }, jonin = "KariGokoSai" },
				gekihaSugu = true,
				saishutsugeki = "Kawa1",
				mamoruKyoten = { "HashiMukou", "Kawa1" },
				koka = {
					{ shurui = "Shutsugen", butai = { "TekiShinraSai" } },
					{ shurui = "MonAkeru", mon = "Seki3" },
					{ shurui = "JoninKaifuku", jonin = { "KariUkaKo", "KariOtoKo" }, wariai = 1 },
					{ shurui = "JoninKaifuku", jonin = { "KariGanziKo" }, wariai = 0.6 },
					{ shurui = "Hojuu", butai = { "MikataUka", "MikataOto" } },
					{ shurui = "ShuryoIdo", gun = "Mikatagun", kyoten = "Kawa3", chokko = true },
					{ shurui = "TaiIdo", butai = { "MikataUka", "MikataOto" }, kyoten = "Kawa3", hashiru = true },
					{
						shurui = "Serifu",
						narabi = { { speaker = "KariShinraSai", hyojo = "Tsujo", id = "Koga2ShinraSai1" } },
					},
				},
			},
			-- 8 渡し場の陣を落とし、シンラを退ける → 宇迦と於兎が船に乗る。岩爺が残って、先に行けと言う
			{
				id = "Seki3",
				mokuhyo = "DankaiKoga2Seki3",
				serifuSaki = true,
				joken = { shurui = "Seiatsu", kyotenList = { "Kawa3" }, jonin = "KariShinraSai" },
				gekihaSugu = true,
				saishutsugeki = "Kawa2",
				mamoruKyoten = { "HashiMukou", "Kawa1", "Kawa2" },
				koka = {
					-- 渡し場の陣の真ん中を通る（岩間の陣から岸へまっすぐ走ると、関の壁に当たる）
					{
						shurui = "FuneNoru",
						jonin = { "KariUkaKo", "KariOtoKo" },
						ichi = { kyoten = "Kawa3", zure = { x = 0, z = 0 } },
					},
					{ shurui = "JoninKaifuku", jonin = { "KariGanziKo" }, wariai = 0.6 },
					{
						shurui = "Serifu",
						narabi = {
							{ speaker = "KariGanziKo", hyojo = "Ikari", id = "Koga2Saki", at = 4 },
							{ speaker = "KariGanziKo", hyojo = "Ikari", id = "Koga2Watari2", at = 4 },
						},
					},
				},
			},
			-- 9 乗船: 船着き場に着く → 勝ち。もう船のそばにいても、岩爺の「先に行け！」が出るまでは済まない
			{
				id = "Jousen",
				mokuhyo = "DankaiKoga2Jousen",
				serifuSaki = true,
				joken = {
					shurui = "Totatsu",
					kyoten = "Kawa3",
					zure = { x = 0, z = 49 },
					matsuByo = 18,
				},
				saishutsugeki = "Kawa3",
				mamoruKyoten = { "HashiMukou", "Kawa1", "Kawa2", "Kawa3" },
			},
		},
		shori = "Dasshutsu",
		-- 追手がたどる退き道（逃げる向きの順。#682）
		oikakeMichi = { "HashiMukou", "Kawa1", "Kawa2", "Kawa3" },
		-- 船を待つ間の追手。始めの 3 体はシンラ（1 度だけ）と大軍の先手 2 隊で、減ったら名の無い上忍を出し足す。1 列目の陣から来て、橋向こうの
		-- 陣に着くまでは途中の拠点でも戦わない（tsukiKyoten。本人 2026-12-27「全員橋向かいの拠点に問答無用で来るように」）。狙う将は枠の
		-- 並びの順に割り当て、あぶれた将はプレイヤーへ向かう。始めはシンラがあぶれるよう、枠の最後に置く
		oiteMugen = {
			kyoten = "NakaJin",
			kyotenList = { "NishiJin", "NakaJin", "HigashiJin" },
			dareNoKyotenDemo = true,
			hajime = "Goryu",
			mumei = { "TekiJin1", "TekiJin2", "TekiJin3", "TekiJin4", "TekiShinra" },
			namae = {},
			doji = 3,
			akiByo = 5,
			ichidoKiri = { "TekiShinra" },
			sakiDashi = { "TekiShinra", "TekiJin1", "TekiJin2" },
			nerai = { "KariUkaKo", "KariOtoKo" },
			raishuIkkai = true,
			tsukiKyoten = "HashiMukou",
			danGoto = {
				Funamachi2 = { nerai = { "KariGanziKo", "KariUkaKo", "KariOtoKo" } },
				-- 咲耶と狐白が加わる分、名の無い将は 2 体まで
				Funamachi3 = { doji = 2 },
				-- 退き道の追手は、待たずに追い続ける（本人 2026-12-27「引き続き追ってきて。なんか追ってくるのが遅かった」。#682）。出る拠点は
				-- 退き道の後ろの方で、出撃メンバーの近くからは出さない
				Seki1 = { doji = 2, nerai = {}, kyotenList = { "NishiJin", "NakaJin", "HigashiJin" }, oikake = true },
				Seki2 = { doji = 2, nerai = {}, kyotenList = { "HashiMukou" }, oikake = true },
				Seki3 = { doji = 2, nerai = {}, kyotenList = { "HashiMukou", "Kawa1" }, oikake = true },
				Jousen = { doji = 2, nerai = {}, kyotenList = { "Kawa1", "Kawa2" }, oikake = true },
			},
		},
		-- 罠が開いてから勝つまで、3 人の誰が倒れても負け（岩爺は首領なので、ふだんから負け）。操作キャラクターの代わりに出る上忍は、倒れても
		-- 士気が下がるだけ（本人 2026-12-27）
		taoretaraMake = {
			hajime = "Tsuigeki",
			jonin = { "KariOtoKo", "KariUkaKo", "KariKongaKo" },
			kawariShiki = "Futsu",
			kikenWariai = 0.35,
		},
		-- 罠の前に倒れて退くと必ずの災難が起きないので、3 段が済むまでは体力を下限で止める（囲まれている間は止めない）
		shita = {
			dan = { "Toka", "Tsuigeki", "Kyushutsu" },
			jonin = { "KariOtoKo", "KariUkaKo", "KariKongaKo" },
			wariai = 0.8,
		},
		-- 3 段の間の災難（本人 2026-12-27「それぞれ最大2回ずつ」）
		-- - 必ずの 3 つは、谷の幅いっぱいで 1 列目の陣の前後（z 76〜370）。橋向こうの陣へ退く道の途中なので、どこから退いても通る
		-- - 位置しだいの 3 つは、3 列目の拠点から北（z -196 より奥）。罠が開いた時にそこにいた隊だけが囲まれる
		-- - 囲まれた将は救うまで動かず、救うと体力が戻って橋へ向かう
		kyuchi = {
			{
				id = "UkaRakuseki",
				dan = "Kyushutsu",
				chiiki = { kyoten = "NishiJin", zure = { x = 0, z = -5 }, size = { x = 200, z = 294 } },
				fukuhei = "TekiFuse2",
				hikei = { shurui = "Rakuseki", id = "NishiRakuseki" },
				kashiraDake = true,
				kaifuku = 1,
				aite = { kimekata = "Saisho", kouho = { "KariUkaKo" } },
				tsuyosa = "Yowai",
				shiki = "Futsu",
				mitame = "Rakuseki",
			},
			{
				id = "OtoDaikakei",
				dan = "Kyushutsu",
				chiiki = { kyoten = "HigashiJin", zure = { x = 0, z = -5 }, size = { x = 200, z = 294 } },
				fukuhei = "TekiFuse1",
				hikei = { shurui = "Daikakei", id = "HigashiHi" },
				kemuri = true,
				kashiraDake = true,
				kaifuku = 1,
				aite = { kimekata = "Saisho", kouho = { "KariOtoKo" } },
				tsuyosa = "Yowai",
				shiki = "Futsu",
				mitame = "Hinote",
			},
			{
				id = "KongaBunshin",
				dan = "Kyushutsu",
				chiiki = { kyoten = "NakaJin", zure = { x = 0, z = -5 }, size = { x = 190, z = 294 } },
				fukuhei = "TekiBunshin1",
				fukuhei2 = "TekiBunshin2",
				kashiraDake = true,
				kaifuku = 1,
				aite = { kimekata = "Saisho", kouho = { "KariKongaKo" } },
				tsuyosa = "Yowai",
				shiki = "Futsu",
				mitame = "Bunshin",
			},
			{
				id = "UkaOite",
				dan = "Kyushutsu",
				chiiki = { kyoten = "NishiTani", zure = { x = 0, z = -252 }, size = { x = 200, z = 504 } },
				fukuhei = "TekiFuse4",
				kashiraDake = true,
				kaifuku = 1,
				oreiNashi = true,
				aite = { kimekata = "Saisho", kouho = { "KariUkaKo" } },
				tsuyosa = "Yowai",
				shiki = "Futsu",
				mitame = "Fukuhei",
			},
			{
				id = "OtoOite",
				dan = "Kyushutsu",
				chiiki = { kyoten = "HigashiTani", zure = { x = 0, z = -252 }, size = { x = 200, z = 504 } },
				fukuhei = "TekiFuse3",
				kashiraDake = true,
				kaifuku = 1,
				oreiNashi = true,
				aite = { kimekata = "Saisho", kouho = { "KariOtoKo" } },
				tsuyosa = "Yowai",
				shiki = "Futsu",
				mitame = "Fukuhei",
			},
			{
				id = "KongaOite",
				dan = "Kyushutsu",
				chiiki = { kyoten = "NakaTani", zure = { x = 0, z = -252 }, size = { x = 200, z = 504 } },
				fukuhei = "TekiFuse5",
				kashiraDake = true,
				kaifuku = 1,
				oreiNashi = true,
				aite = { kimekata = "Saisho", kouho = { "KariKongaKo" } },
				tsuyosa = "Yowai",
				shiki = "Futsu",
				mitame = "Fukuhei",
			},
		},
		-- 残り 1 分半で北から来る咲耶は倒せず、去りもしない。当てれば普通の将と同じに怯み、体力だけ減らない（tegotae。#681）。狐白は始めから
		-- 倒せる（hajimekaraTaoseru。本人 2026-12-28「コハクは倒せるようにして」）。倒すまでは、咲耶と同じに追い続ける。
		-- 「強敵 現る」と士気の下げは咲耶の 1 回だけ。
		-- 船待ちの間は咲耶が岩爺を、狐白がプレイヤーを追う。関の段からは、2 人とも近いプレイヤーを、
		-- 退き道に沿って待たずに追い続ける（#682。岩爺を狙い続けると、見ていない所で倒れて負ける）
		kyoteki = {
			{
				jonin = "KariSakuyaNe",
				byoDeSaru = false,
				aura = "Kyoteki",
				tegotae = true,
				deruOto = "KyotekiDeru",
				ou = {
					Funamachi3 = { kyoten = "HashiMukou", nerai = "KariGanziKo" },
					Seki1 = { kyoten = "Kawa1", oikake = true },
					Seki2 = { kyoten = "Kawa2", oikake = true },
					Seki3 = { kyoten = "Kawa3", oikake = true },
					Jousen = { kyoten = "Kawa3", oikake = true },
				},
			},
			{
				jonin = "KariKohakuNe",
				byoDeSaru = false,
				hajimekaraTaoseru = true,
				aura = "Kyoteki",
				shizukaniDeru = true,
				ou = {
					Funamachi3 = { kyoten = "HashiMukou" },
					Seki1 = { kyoten = "Kawa1", oikake = true },
					Seki2 = { kyoten = "Kawa2", oikake = true },
					Seki3 = { kyoten = "Kawa3", oikake = true },
					Jousen = { kyoten = "Kawa3", oikake = true },
				},
			},
		},
	},
	Iga3 = {
		dan = {
			-- 1 開戦: 前線の陣を落とす。済んだ時の効果は無い（#367。前は、西の竹林に於兎、東の沢に宇迦が出た。2 人は開始時から
			-- 竹林・沢にいて、その拠点を守る。#320）。2 段の番の間、於兎の
			-- 伏兵（西）と宇迦の伏兵（東）が、罠の地域に入った味方の将を囲む（窮地。#339。表は Kyuchi.luau で、段の効果では
			-- 起こさない。前の効果 HikeiTsukau の於兎の伏兵は外した）。宇迦の油の火（沢の大火計地域と大火計の持ち込み）も
			-- 外した（#342）
			{
				id = "Kaisen",
				mokuhyo = "DankaiIga3Kaisen",
				joken = { shurui = "Seiatsu", kyotenList = { "ZensenJin" } },
			},
			-- 2 奇襲: 於兎と宇迦を倒す → 奇襲を返り討ちにして味方の士気が上がり（#248）、搦手門・大手門・水門の前の持ち場で
			-- 開始時から待っていた門の前の将 3 人が、兵器を壊しに動き出す（#367。前は、ここで門の外に出た）。於兎と宇迦は開始時から
			-- いるので、1 段のうちに 2 人とも倒されていると、2 段は番が来た時にすぐ済む。その時に 2 段の窮地（令・紫苑の囲み）が
			-- 飛ばないよう、済む時に、まだ発動していない行をその場で発動させる（kyuchiOkosu。#343 の共通の欄）
			{
				id = "Kishu",
				mokuhyo = "DankaiIga3Kishu",
				joken = { shurui = "JoninZenin", joninList = { "KariOto", "KariUka" } },
				koka = {
					{ shurui = "ShikiAgeru", gun = "Mikatagun" },
					{ shurui = "Ugokidasu", butai = { "TekiBan1", "TekiBan2", "TekiBan3" } },
				},
				kyuchiOkosu = true,
			},
			-- 3 攻城: 投石機・衝車・火矢台を守り切って 3 つとも働かせる（#244。Heiki.luau。働いた兵器がその門を先に開ける）→
			-- 搦手門・大手門・水門が開く（効果の 3 つは、窓口で段を飛ばした時にも門が開くように残す。開いている門には何も起きない）。
			-- 門の前の将 3 人（搦手番・大手番・水門番）は兵器を壊しに来る（配置の部隊の heiki）。倒しても門は開かない
			{
				id = "Kojo",
				mokuhyo = "DankaiIga3Kojo",
				joken = { shurui = "HeikiZenin", heikiList = { "Tosekiki", "Shosha", "Hiyadai" } },
				koka = {
					{ shurui = "MonAkeru", mon = "KarameteMon" },
					{ shurui = "MonAkeru", mon = "OteMon" },
					{ shurui = "MonAkeru", mon = "SuiMon" },
					-- 4 段の番に、大手に倒せない強敵が出る（#249。下の kyoteki）
					{ shurui = "Shutsugen", butai = { "TekiNise" } },
				},
			},
			-- 4 三の丸: 西曲輪・大手曲輪・東曲輪を落とす（順は問わない）。済んだ時の効果は無い（前の効果「二の丸番が出る」は
			-- 5 段の奥曲輪へ移した。#340）
			{
				id = "Sannomaru",
				mokuhyo = "DankaiIga3Sannomaru",
				joken = { shurui = "Seiatsu", kyotenList = { "NishiKuruwa", "OteKuruwa", "HigashiKuruwa" } },
			},
			-- 5 奥曲輪（#340 の本人の依頼 2026-12-05「敵拠点、もう1段(3拠点)増やしてほしい」）: 西の馬出し・中の櫓台・東の蔵屋敷を
			-- 落とす（中の櫓台は両脇の 2 つを落とすまで閉じていて落とせない。Haichi.luau の tojiru。本人 2026-12-16）。
			-- 二の丸門はここでは開かない（6 段でイズナを倒すと開く）。この段の番の間、味方の 3 つの戦線の将が奥曲輪の範囲へ入ると、戦線ごとにおえんの大伏兵が
			-- 発動して、その戦線の将が 1 人ずつ囲まれる（#343。下の kyuchi の 3 行）。山場が飛ばないよう、3 拠点がそろって段が
			-- 済む時に、まだ発動していない行をその場で発動させる（kyuchiOkosu。#343 の PM判断 2026-12-06。段は待たずに済む。
			-- 操作キャラが 4 段のうちに奥曲輪を先に落としていても、遅れた戦線があっても、3 人とも囲まれる。相手の将が
			-- 生きて部隊を率いていない行は消える）
			{
				id = "Okukuruwa",
				mokuhyo = "DankaiIga3Okukuruwa",
				joken = {
					shurui = "Seiatsu",
					kyotenList = { "OkuNishi", "OkuNaka", "OkuHigashi" },
				},
				kyuchiOkosu = true,
			},
			-- 6 門番: 二の丸門の前の持ち場で開始時から待つ二の丸番（イズナ）を倒す → 二の丸門が開く（本人 2026-12-28「（衝車を）
			-- 出さないようにして、イズナが撃破されたら扉が開くように」。前は、ここで出る衝車を 60 秒守り切ると開いた。味方が
			-- そろっていて衝車はほとんど壊されず、待つだけの時間になっていた）。1 度目の撃破で済む（再出撃しても済んだまま）。5 段の
			-- うちに倒していれば、番が来た時にすぐ済む。イズナは、倒されるまで持ち場を離れない（閉じた門の奥へ退かれると、味方が
			-- 追えずに段が止まる）。門が開いた後に再出撃したら、配置の方針（攻略）で攻めに出る（Ugokidasu）
			{
				id = "Monban",
				mokuhyo = "DankaiIga3Monban",
				joken = { shurui = "JoninGekiha", jonin = "KariKogaBan4" },
				koka = {
					{ shurui = "MonAkeru", mon = "NinomaruMon" },
					{ shurui = "Ugokidasu", butai = { "TekiBan4" } },
				},
			},
			-- 7 二の丸: 二の丸・二の丸西・二の丸東のうち 2 つを落とす（どの 2 つでも。#246）→ 本丸門が開く
			{
				id = "Ninomaru",
				mokuhyo = "DankaiIga3Ninomaru",
				joken = { shurui = "Seiatsu", kyotenList = { "Ninomaru", "NinoNishi", "NinoHigashi" }, kazu = 2 },
				koka = { { shurui = "MonAkeru", mon = "HonmaruMon" } },
			},
			-- 8 本丸: 総大将の岩爺（敵軍の首領。#265）を倒す → 勝ち（敵軍の首領を討ち取った）
			{
				id = "Honmaru",
				mokuhyo = "DankaiIga3Honmaru",
				joken = { shurui = "JoninGekiha", jonin = "KariGanziJo" },
			},
		},
		shori = "TekigunShuryoGekiha",
		-- 4 段の「狐白でない者」（#249）。アトザの部隊が足止めに向かい、約 180 秒（Config.Kyoteki.Byo。#364）で去る。
		-- 台詞（#369）は、出た時に狐白 → アトザ、去る時に狐白 → アトザ → ハヤテ。秒は 1 本を出しておく秒に合わせた仮の値。
		-- 狐白の行は開発の仮の文で、アトザ・ハヤテの去る時の行は本人の文（2026-12-06）。アトザが退避中なら、その行だけ飛ぶ
		kyoteki = {
			{
				jonin = "KariKohakuJo",
				ashidome = "MikataAtoza",
				deru = {
					{ speaker = "KariKohakuJo", hyojo = "Tsujo", id = "Iga3KyotekiDeruKohaku", at = 0 },
					{ speaker = "Atoza", hyojo = "Ikari", id = "Iga3KyotekiDeru", at = 6 },
				},
				saru = {
					{ speaker = "KariKohakuJo", hyojo = "Tsujo", id = "Iga3KyotekiSaruKohaku", at = 0 },
					{ speaker = "Atoza", hyojo = "Odoroki", id = "Iga3KyotekiSaruAtoza", at = 7 },
					{ speaker = "Hayate", hyojo = "Ikari", id = "Iga3KyotekiSaruHayate", at = 13 },
				},
				-- ひと目で強敵と分かる見た目（#331）。速さは部隊の強さの組（Haichi.luau の TekiNise の tsuyosa）
				aura = "Kyoteki",
				araware = "Kitsunebi",
			},
		},
		-- 窮地は 2 段に 2 か所（#339）と、5 段の奥曲輪の大伏兵の 3 行（#343。下）
		-- 2 段の窮地（#339）。西の手で於兎の伏兵が令を、東の手で宇迦の伏兵（見た目は狐火）が紫苑を囲む。地域は、本陣から
		-- 拠点へ向かう道の曲がり角（西 -260, 290・東 305, 300。前の於兎の伏兵の場所）から拠点（竹林・沢）までを覆う
		-- （拠点の中心から南へ 55 が中心で、東西 100・南北 200。2 段に入った時に相手の将がもう曲がり角を過ぎて拠点で
		-- 戦っていても囲む。#320 の確認では、開戦の段が済んだ時に西の手はもう竹林に着いていた）。台詞は開発の仮の文
		kyuchi = {
			{
				id = "OtoFukuhei",
				dan = "Kishu",
				chiiki = { kyoten = "NishiTake", zure = { x = 0, z = 55 }, size = { x = 100, z = 200 } },
				fukuhei = "TekiKyuchi1",
				aite = { kimekata = "Saisho", kouho = { "KariRei" } },
				tsuyosa = "Futsu",
				shiki = "Futsu",
				mitame = "Fukuhei",
				kasanenai = true,
			},
			{
				id = "UkaFukuhei",
				dan = "Kishu",
				chiiki = { kyoten = "HigashiSawa", zure = { x = 0, z = 55 }, size = { x = 100, z = 200 } },
				fukuhei = "TekiKyuchi2",
				aite = { kimekata = "Saisho", kouho = { "KariShion" } },
				tsuyosa = "Futsu",
				shiki = "Futsu",
				mitame = "Kitsunebi",
				kasanenai = true,
			},
			-- 5 段の奥曲輪の大伏兵（#343 の本人の依頼 2026-12-05「そこで伏兵とか発動して皆が窮地に陥ってほしい」）。おえんの糸。
			-- 戦線ごとに 1 行で、その戦線の将（kouho）のうち最初に奥曲輪の範囲へ入った 1 人を囲む（3 つそろうのを待たない。
			-- 重ねない欄は付けないので、3 人同時に囲まれうる）。地域は 3 行とも奥曲輪の 3 拠点を覆う帯（中の櫓台の中心から
			-- 北へ 5 が中心で、東西 300・南北 90。区画の中心から x -150〜150・z -140〜-50）。西・東の手が自分の拠点
			-- （西の馬出し・東の蔵屋敷）へ入っても、3 拠点がもう味方軍のもので中の櫓台へ集まっても発動する。
			-- 罠の主はおえん（nushi。最初の発動で中の櫓台に出て、倒すと囲まれている将が全員自由になる）。体力の減りは将ごとに
			-- ずらす（大手が速く、東の手が遅い。Kyuchi 節の Tsuyosa）。台詞は開発の仮の文
			{
				id = "OenNishi",
				dan = "Okukuruwa",
				chiiki = { kyoten = "OkuNaka", zure = { x = 0, z = -5 }, size = { x = 300, z = 90 } },
				fukuhei = "TekiKyuchi3",
				aite = { kimekata = "Saisho", kouho = { "Karma", "KariYui", "KariRei" } },
				tsuyosa = "Naka",
				shiki = "Futsu",
				mitame = "Ito",
				nushi = "TekiOen",
			},
			{
				id = "OenOte",
				dan = "Okukuruwa",
				chiiki = { kyoten = "OkuNaka", zure = { x = 0, z = -5 }, size = { x = 300, z = 90 } },
				fukuhei = "TekiKyuchi4",
				aite = { kimekata = "Saisho", kouho = { "Atoza" } },
				tsuyosa = "Hayai",
				shiki = "Futsu",
				mitame = "Ito",
				nushi = "TekiOen",
			},
			{
				id = "OenHigashi",
				dan = "Okukuruwa",
				chiiki = { kyoten = "OkuNaka", zure = { x = 0, z = -5 }, size = { x = 300, z = 90 } },
				fukuhei = "TekiKyuchi5",
				aite = { kimekata = "Saisho", kouho = { "Aun", "KariAnne", "KariShion" } },
				tsuyosa = "Osoi",
				shiki = "Futsu",
				mitame = "Ito",
				nushi = "TekiOen",
			},
		},
	},
}

-- 伊賀4「雑賀の山の決戦」（#398 の本人の確定 2026-12-07。土台は #399、雨乞いまでの策の連鎖は #405。Stages.luau・Haichi.luau の
-- Iga4。案の 10 段は docs/map/iga-4.md）。案の 10 段を置く（6〜8 段は #406、9 段・追撃・10 段は #415）。案の 5 段（雨乞いの策）は、
-- 四方の灯（Tomoshibi）と最後の祈り（Inori）の 2 つの段に分けて持つ（策は 5 つ: 物見・陽動・火薬・四方の灯・最後の祈り）。
-- 案の 9 段は裏切り（Uragiri）と追撃（Tsuigeki）の 2 つの段に分けて持つ。最後の 10 段（孫市の撃破）が済むと勝ち（#415 の前の仮の
-- 終わりの理由 TekigunHonjinSeiatsu は、敵軍の首領の孫市の撃破 TekigunShuryoGekiha へ決め直した）
-- - 策の成功と失敗（#405 の PM判断 2026-12-08 07:15。冒頭の「策の成功と失敗」）: 策を落としても次の段へ進む。成功の報いと
--   失敗の報いは、条件つきの効果（moshi）で書き分ける。数値は Config.luau の Dankai 節の Ryo の Iga4（量の名前で引く）
--   | 策（段） | 成功 | 失敗 |
--   |---|---|---|
--   | 物見（Monomi。180 秒） | 祭壇の雨乞いがばれず、祭壇へ兵が来ない | 敵士気 +5、雨乞いの番に雑賀の側から祭壇へ伏せ鉄砲が 1 隊送られる（孫市の一言） |
--   | 陽動（Yodo。240 秒） | 尾根の鉄砲隊は祭壇へ来ない | 敵士気 +8、雨乞いの番に尾根の鉄砲隊の別働が祭壇へ出る |
--   | 火薬（Kayaku。240 秒） | 込め直し 3.5 → 6 秒 | 敵士気 +5、祭壇の灯の守る秒 90 → 120（#546） |
--   | 四方の灯（Tomoshibi） | 灯 4 つのどれか 1 つが点って、最後の祈りへ（#547） | 壊された灯は 60 秒後に出し直す（制限時間は無い） |
--   | 最後の祈り（Inori。120 秒） | 雨。敵士気 −25・味方 +20 | 岩爺が倒れたら雨乞い失敗: 敵士気 100、三段撃ち（込め直し 1.5 秒） |
-- - 1 段が済んだ時の「最初の一斉射撃」: 柵の列の鉄砲隊 3 つ（西・中・東の柵）が斉射の音と煙を出し（TobidoguKarauchi。
--   射線の帯は出さない。#405 の PM判断 2026-12-08 09:10）、関の陣へ出た味方の 4 隊（令・餡音・咲耶・紫苑）の兵をまとめて
--   減らし、孫市・令・岩爺の 3 行を出す（平野の柵は関の陣から 370 離れていて、鉄砲の射程 80 では届かないので、段の効果で
--   起こす）
-- - 3 段の「風魔が尾根口を取る」は、今ある制圧の条件（味方軍が尾根口を 1 度落とす。誰が落としてもよい）で持つ。西の筋の
--   風魔の 3 隊（アトザ・アウン・カルマ）は開始時から連合の本陣の西の持ち場で待ち、2 段が済んだ（か、時間切れで進んだ）
--   時に動き出して尾根口へ向かう。久遠の伏兵が 3 人を囲む罠は、窮地の行（下の kyuchi。#407）
-- - 鉄砲の倍率（予兆・込め直し）はステージ全体で 1 つ（#402 の PM判断）。尾根の鉄砲隊の「向き」は、陽動の策を落とした時に
--   だけ、尾根の鉄砲隊の別働を祭壇のそばへ出すことで持つ（尾根の鉄砲陣から祭壇は 660 離れていて、射程では届かない）
-- - 祭壇の灯（Heiki.luau の Iga4 の 4 行。伊賀3 の攻城兵器の守りと同じ仕組み、見た目は要石）は 5 段の番に出る。灯を壊しに
--   来る隊（Haichi.luau の Iga4 の待つ部隊）は、4 段が済んだ（か、時間切れで進んだ）時に出す
-- - 最後の祈りの番の間だけ、岩爺は祭壇の中心から 8 の中に留まる（条件の欄 tomeru。#447）
-- - 最後の祈り（耐える段）: 番が来てから 120 秒、岩爺が倒れなければ雨。番の間に倒れたら、その時に雨乞い失敗。番が来た時に
--   もう倒れていても、その時に雨乞い失敗（秒は進まない）。灯が点った時（祈りの始め）に、中の柵のイチヤが消え（段の効果
--   JoninKieru）、別の出会いのイチヤ（KariIchiyaInori）が鉄砲隊 2 つ（配置の TekiIchiyaInori・TekiIchiyaTeppo）を率いて
--   東の沢からの道を祭壇へ押し寄せる（#505。鉄砲は射程の内の岩爺を先に狙う。配置の飛び道具の欄 saki。イチヤを倒すと 2 隊とも
--   乱れる。欄 kashira）。同じ時に、刀の隊 2 つ（TekiKirikomi・TekiTotsugeki。#532）が鉄砲隊の前を祭壇へ斬り込む。祈りが済むと、倒されていないイチヤは柵の内へ退く（JoninKieru）。中の柵のイチヤは再起しないので、
--   伝令（援軍の門）は祈りの始めから止まる。孫市の狙撃（#405 の段の表の欄 sogeki）は #505 でやめた（仕組みと孫市の型は残す）
-- - 門 7 つは 1〜5 段の間は全部閉じたまま。最後の祈りが済む（雨でも雨乞い失敗でも）と平野の柵 3 つが開き、6 段が済むと
--   両翼の山の門 2 つ、7 段が済むと本山の木戸、8 段が済むと本陣の木戸が開く（#406。開く門は docs/map/iga-4.md の門の表）
-- - 罠（#407）のうち窮地の 5 行（下の kyuchi。伊賀3 と同じ仕組み）: 2 段の伏せ鉄砲・西と東（鉄砲隊が、物見へ向かう味方の
--   将を囲んで撃ち続ける。鉄砲頭を倒すと止まる）、3 段の久遠の伏兵 3 つ（陽動のアトザ・アウン・カルマを 1 人ずつ、3 人同時に
--   囲む）。山場が飛ばないよう、2 段と 3 段は、条件を満たして済む時にまだ発動していない行をその場で発動させる
--   （kyuchiOkosu。時間切れで進んだ時は起こさない）。呪いの釘と火薬樽は罠の地域（Wana.luau）
-- - 倒せない強敵は狐白（#406。下の kyoteki。#309 の段まで倒せない形）: 狐白の陣の防衛のまま攻めて来ず、8 段の Chufuku が
--   済むまで倒せない（済んだ時に陣を離れて消え、9 段で絵巻蔵に別の出会いの狐白が現れる。#415）。近づくと「まだその時ではない」
--   （SenkyoSerifu.luau の Iga4 の遭遇の行）
-- - 弁天の祝詞（#406。下の shikiJonin。弁天は中の柵の防衛で、6 段の始めに倒す。#501）・イチヤの伝令（#406。Haichi.luau の Iga4 の中の柵と鉄砲櫓の援軍の門）
-- - 無限の追手・付いてくる人物はまだ無い
-- 孫市の段の始めに、雑賀の本陣へ集まる敵将の部隊（名前つきの将 5 人と鉄砲頭 7 人。狐白は入れない）
local IGA4_ATSUMARU = {
	"TekiBenten",
	"TekiNagisa",
	"TekiIchiya",
	"TekiKuon",
	"TekiSeori",
	"TekiTeppo1",
	"TekiTeppo2",
	"TekiTeppo3",
	"TekiTeppo4",
	"TekiTeppo5",
	"TekiTeppo6",
	"TekiTeppo8",
}
local IGA4_TOMOSHIBI = { "TomoshibiKita", "TomoshibiHigashi", "TomoshibiMinami", "TomoshibiNishi" }
definitions.Iga4 = {
	dan = {
		-- 1 着陣: 関の陣を落とす → 最初の一斉射撃（柵の列の鉄砲隊 3 つに斉射の音と煙、味方の 4 隊の兵が減り、孫市・令・
		-- 岩爺の 3 行）
		{
			id = "Chakujin",
			mokuhyo = "DankaiIga4Chakujin",
			joken = { shurui = "Seiatsu", kyotenList = { "SekiJin" } },
			koka = {
				{ shurui = "TobidoguKarauchi", butai = { "TekiTeppo1", "TekiTeppo2", "TekiTeppo3" } },
				{
					shurui = "HeisuSongai",
					butai = { "MikataRei", "MikataAnne", "MikataSakuya", "MikataShion" },
					ryo = "IsseiSongai",
					oto = "ZanbatoHit",
				},
				{
					shurui = "Serifu",
					narabi = {
						{ speaker = "KariMagoichi", hyojo = "Ikari", id = "Iga4Issei1", at = 0 },
						{ speaker = "KariRei", hyojo = "Kumon", id = "Iga4Issei2", at = 5 },
						{ speaker = "KariGanziRen", hyojo = "Tsujo", id = "Iga4Issei3", at = 10 },
					},
				},
				-- 物見の段の始めに、落とした時の見返りを餡音が一言（#477。段の欄 mikaeri と同じ中身）。孫市の行の直後で、
				-- 令・岩爺の行の前（3 行の後だと段の始めから 24 秒後になり、15 秒に入らない）
				{
					shurui = "Serifu",
					narabi = { { speaker = "KariAnne", hyojo = "Tsujo", id = "Iga4MonomiMikaeri" } },
					mikaeriDan = "Monomi",
				},
			},
		},
		-- 2 物見の策: 祭壇の雨乞いを見張る物見（西の物見台・中の林・東の沢）を 3 つとも落とす（順は問わない。180 秒）→ 西の筋の
		-- 風魔の 3 隊が動き出す（成功でも失敗でも）。成功の効果は無い（物見が残らず、雨乞いの番に祭壇へ兵が来ない。#491 で
		-- 前の「予兆が長くなり、射線がミニマップに出る」はやめた）。失敗: 敵士気 +5（雨乞いがばれて送られる伏せ鉄砲は 4 段の
		-- 効果で出す）
		{
			id = "Monomi",
			mokuhyo = "DankaiIga4Monomi",
			mikaeri = "Dankai.Iga4Monomi.Mikaeri",
			sakuFuda = {
				na = "Dankai.Iga4Monomi.Saku",
				seiko = "Dankai.Iga4Monomi.SakuSeiko",
				shippai = "Dankai.Iga4Monomi.SakuShippai",
			},
			joken = { shurui = "Seiatsu", kyotenList = { "MonomiNishi", "NakaHayashi", "HigashiSawa" } },
			seigenByo = 180,
			-- この段の番の間、伏せ鉄砲（西・東。下の kyuchi）が物見へ向かう味方の将を囲む（#407）
			kyuchiOkosu = true,
			koka = {
				{ shurui = "Ugokidasu", butai = { "MikataAtoza", "MikataAun", "MikataKarma" } },
				{
					shurui = "Serifu",
					narabi = { { speaker = "KariAnne", hyojo = "Yorokobi", id = "Iga4MonomiSeiko" } },
					moshi = { dan = "Monomi", shippai = false },
				},
				{
					shurui = "ShikiAgeru",
					gun = "Tekigun",
					ryo = "MonomiShippaiShiki",
					moshi = { dan = "Monomi", shippai = true },
				},
				{
					shurui = "Serifu",
					narabi = { { speaker = "KariGanziRen", hyojo = "Kumon", id = "Iga4MonomiShippai" } },
					moshi = { dan = "Monomi", shippai = true },
				},
				-- 陽動の段の始めに、落とした時の見返りをアトザが一言（#477。段の欄 mikaeri と同じ中身。成否の行の直後、
				-- 久遠の一言の前）
				{
					shurui = "Serifu",
					narabi = { { speaker = "Atoza", hyojo = "Tsujo", id = "Iga4YodoMikaeri" } },
					mikaeriDan = "Yodo",
				},
			},
		},
		-- 3 陽動の策: 風魔が尾根口を取る（味方軍が尾根口を落とす。240 秒）。失敗: 敵士気 +8（尾根の鉄砲隊の別働は 4 段の
		-- 効果で出す）
		{
			id = "Yodo",
			mokuhyo = "DankaiIga4Yodo",
			mikaeri = "Dankai.Iga4Yodo.Mikaeri",
			sakuFuda = {
				na = "Dankai.Iga4Yodo.Saku",
				seiko = "Dankai.Iga4Yodo.SakuSeiko",
				shippai = "Dankai.Iga4Yodo.SakuShippai",
			},
			joken = { shurui = "Seiatsu", kyotenList = { "OneGuchi" } },
			seigenByo = 240,
			-- この段の番の間、久遠の伏兵（下の kyuchi の 3 行）が陽動の 3 人を囲む（#407）
			kyuchiOkosu = true,
			koka = {
				{
					shurui = "Serifu",
					narabi = { { speaker = "Atoza", hyojo = "Tsujo", id = "Iga4YodoSeiko" } },
					moshi = { dan = "Yodo", shippai = false },
				},
				{
					shurui = "ShikiAgeru",
					gun = "Tekigun",
					ryo = "YodoShippaiShiki",
					moshi = { dan = "Yodo", shippai = true },
				},
				{
					shurui = "Serifu",
					narabi = { { speaker = "Atoza", hyojo = "Kumon", id = "Iga4YodoShippai" } },
					moshi = { dan = "Yodo", shippai = true },
				},
				-- 火薬の段の始めに、落とした時の見返りを咲耶が一言（#477。段の欄 mikaeri と同じ中身。成否の行の直後）
				{
					shurui = "Serifu",
					narabi = { { speaker = "KariSakuyaRen", hyojo = "Tsujo", id = "Iga4KayakuMikaeri" } },
					mikaeriDan = "Kayaku",
				},
			},
		},
		-- 4 火薬の策: 西の火薬蔵と東の火薬蔵を落とす（順は問わない。240 秒）。成功: 込め直しが遅くなる。失敗: 敵士気 +5、
		-- 祭壇の灯の守る秒が長い組へ。成功でも失敗でも、雨乞いが始まる: 灯を壊しに来る隊（影分身 2 隊・イチヤが呼ぶ
		-- 鉄砲隊）が出る。物見を落としていれば伏せ鉄砲（雨乞いがばれて送られた隊。祭壇の外の東の沢からの道に出て、南の灯へ
		-- 歩いて来る。孫市の一言。#491）、陽動を落としていれば尾根の鉄砲隊の別働も出る
		{
			id = "Kayaku",
			mokuhyo = "DankaiIga4Kayaku",
			mikaeri = "Dankai.Iga4Kayaku.Mikaeri",
			sakuFuda = {
				na = "Dankai.Iga4Kayaku.Saku",
				seiko = "Dankai.Iga4Kayaku.SakuSeiko",
				shippai = "Dankai.Iga4Kayaku.SakuShippai",
			},
			joken = { shurui = "Seiatsu", kyotenList = { "KuraNishi", "KuraHigashi" } },
			seigenByo = 240,
			koka = {
				{
					shurui = "TobidoguKae",
					komenaoshi = "KayakuKomenaoshi",
					moshi = { dan = "Kayaku", shippai = false },
				},
				{
					shurui = "Serifu",
					narabi = { { speaker = "KariSakuyaRen", hyojo = "Yorokobi", id = "Iga4KayakuSeiko" } },
					moshi = { dan = "Kayaku", shippai = false },
				},
				{
					shurui = "ShikiAgeru",
					gun = "Tekigun",
					ryo = "KayakuShippaiShiki",
					moshi = { dan = "Kayaku", shippai = true },
				},
				{
					shurui = "HeikiKae",
					heiki = IGA4_TOMOSHIBI,
					kumi = "TomoshibiNagai",
					moshi = { dan = "Kayaku", shippai = true },
				},
				{
					shurui = "Serifu",
					narabi = { { speaker = "KariGanziRen", hyojo = "Kumon", id = "Iga4KayakuShippai" } },
					moshi = { dan = "Kayaku", shippai = true },
				},
				{ shurui = "Shutsugen", butai = { "TekiKage1", "TekiKage2", "TekiYobi" } },
				{ shurui = "Shutsugen", butai = { "TekiFuse" }, moshi = { dan = "Monomi", shippai = true } },
				{
					shurui = "Serifu",
					narabi = { { speaker = "KariMagoichi", hyojo = "Ikari", id = "Iga4FuseKuru", at = 3 } },
					moshi = { dan = "Monomi", shippai = true },
				},
				{ shurui = "Shutsugen", butai = { "TekiBetsu" }, moshi = { dan = "Yodo", shippai = true } },
				{
					shurui = "Serifu",
					narabi = { { speaker = "KariGanziRen", hyojo = "Tsujo", id = "Iga4Tomoshibi", at = 6 } },
				},
			},
		},
		-- 5 雨乞いの策（四方の灯）: 祭壇の灯 4 つのうち、どれか 1 つを守り切って点す（制限時間は無い。壊された灯は出し直す。
		-- #547 の本人の依頼 2026-12-14「一つでも守り切れれば次の段階に進める」）→ 最後の祈りへ。残りの灯は片付く
		{
			id = "Tomoshibi",
			mokuhyo = "DankaiIga4Tomoshibi",
			mikaeri = "Dankai.Iga4Tomoshibi.Mikaeri",
			sakuFuda = {
				na = "Dankai.Iga4Tomoshibi.Saku",
				seiko = "Dankai.Iga4Tomoshibi.SakuSeiko",
			},
			joken = { shurui = "HeikiZenin", heikiList = IGA4_TOMOSHIBI, kazu = 1 },
			koka = {
				-- 最後の祈りの始めに、祭壇を味方へ戻す（#525。灯の段は祭壇の持ち主を見ないので、敵に取られたまま祈りに入ると
				-- 祭壇の守備の隊が岩爺の隊を削り続けた）
				{ shurui = "Seiatsu", kyoten = "Saidan", gun = "Mikatagun" },
				-- 最後の祈りの始めに、祭壇を守る岩爺・結の隊を満員に戻す（#507。急ぎ送りでも通しでも、祭壇の中の激戦を毎回起こす）
				{ shurui = "Hojuu", butai = { "MikataGanzi", "MikataYui" } },
				-- 最後の祈りの始めに、イチヤが中の柵から消えて、鉄砲隊を率いて祭壇へ押し寄せる（#505）
				{ shurui = "JoninKieru", jonin = { "KariIchiya" }, kemuri = "Tojo" },
				-- 刀の隊 2 つ（#532）が、その前を斬り込む
				{
					shurui = "Shutsugen",
					butai = { "TekiIchiyaInori", "TekiIchiyaTeppo", "TekiKirikomi", "TekiTotsugeki" },
				},
				{
					shurui = "Serifu",
					narabi = {
						{ speaker = "KariGanziRen", hyojo = "Tsujo", id = "Iga4Inori" },
						{ speaker = "KariIchiyaInori", hyojo = "Tsujo", id = "Iga4IchiyaInori", at = 4 },
						{ speaker = "KariGanziRen", hyojo = "Tsujo", id = "Iga4Inori2", at = 6 },
					},
				},
			},
		},
		-- 5 雨乞いの策（最後の祈り）: 岩爺が 120 秒祈る（#505。イチヤが率いる鉄砲隊から守る）。倒れないか、祭壇へ来る将を
		-- 倒し切れば（本人 2026-12-28「待ち時間がけっこう長くて」）雨（敵士気 −25・味方 +20）。番の間に倒れたら（番が来た
		-- 時にもう倒れていても）雨乞い失敗（敵士気 100、三段撃ちで込め直し 1.5 秒。やり直しは無い）
		{
			id = "Inori",
			mokuhyo = "DankaiIga4Inori",
			mikaeri = "Dankai.Iga4Inori.Mikaeri",
			sakuFuda = {
				na = "Dankai.Iga4Inori.Saku",
				seiko = "Dankai.Iga4Inori.SakuSeiko",
				shippai = "Dankai.Iga4Inori.SakuShippai",
			},
			-- 番の間だけ、岩爺を祭壇の中心から 8 の中に留める（#447。迎え撃ちで祭壇を離れない）
			joken = {
				shurui = "Taeru",
				jonin = "KariGanziRen",
				byo = 120,
				kyoten = "Saidan",
				tomeru = { hankei = 8 },
				-- 祈りの始めに出る 4 人を倒し切ったら、秒を待たずに雨
				joninList = { "KariIchiyaInori", "KariYosete", "KariKirikomi", "KariTotsugeki" },
				-- 灯を壊しに来て、祭壇に残っている将
				nokoriList = { "KariKage1", "KariKage2", "KariYobi", "KariFuse", "KariBetsu" },
			},
			koka = {
				-- 倒されていないイチヤは柵の内へ退く（#505。倒されていれば何もしない）。退いても倒されても、この後は伝令の
				-- イチヤが中の柵か鉄砲櫓から再出撃する（配置の TekiIchiya の saikiMatsu）
				{ shurui = "JoninKieru", jonin = { "KariIchiyaInori" }, kemuri = "Tojo" },
				-- 雨でも雨乞い失敗でも、平野の柵 3 つを開ける（#406。6 段の雨中の突破。雨なしの決戦も 6 段から先へ進める）
				{ shurui = "MonAkeru", mon = "SakuMonNishi" },
				{ shurui = "MonAkeru", mon = "SakuMonNaka" },
				{ shurui = "MonAkeru", mon = "SakuMonHigashi" },
				{ shurui = "Tenki", tenki = "Ame", moshi = { dan = "Inori", shippai = false } },
				{
					shurui = "ShikiSageru",
					gun = "Tekigun",
					ryo = "AmagoiTekiSage",
					moshi = { dan = "Inori", shippai = false },
				},
				{
					shurui = "ShikiAgeru",
					gun = "Mikatagun",
					ryo = "AmagoiMikataAge",
					moshi = { dan = "Inori", shippai = false },
				},
				{
					shurui = "Serifu",
					narabi = { { speaker = "KariGanziRen", hyojo = "Yorokobi", id = "Iga4AmagoiSeiko" } },
					moshi = { dan = "Inori", shippai = false },
				},
				{
					shurui = "ShikiAgeru",
					gun = "Tekigun",
					ryo = "AmagoiShippaiShiki",
					moshi = { dan = "Inori", shippai = true },
				},
				{
					shurui = "TobidoguKae",
					komenaoshi = "SandanKomenaoshi",
					moshi = { dan = "Inori", shippai = true },
				},
				{
					shurui = "Serifu",
					narabi = {
						{ speaker = "KariMagoichi", hyojo = "Ikari", id = "Iga4AmagoiShippai1", at = 0 },
						{ speaker = "KariRei", hyojo = "Kumon", id = "Iga4AmagoiShippai2", at = 5 },
					},
					moshi = { dan = "Inori", shippai = true },
				},
			},
		},
		-- 6 中の柵の弁天（#501。6 段を 2 つの段に分けて持つ）: 柵が開くと、中の柵の防衛の弁天が立ちはだかる。倒すと、込め直しが
		-- その時の秒から延びる → 下の平野の柵 3 つ。弁天を先に倒していても、柵を先に落としていても数える（弁天の段を先に置くのは、
		-- 倒した時にすぐ込め直しを延ばすため）。令の「鉄砲が鈍るはずよ」は、雨乞いに失敗した回だけ（雨の回は鉄砲がもう止まっている。#648）
		{
			id = "Benten",
			mokuhyo = "DankaiIga4Benten",
			joken = { shurui = "JoninGekiha", jonin = "KariBenten" },
			gekihaSugu = true,
			koka = {
				{ shurui = "TobidoguKae", komenaoshi = "BentenKomenaoshi", kakeru = true },
				{
					shurui = "Serifu",
					narabi = { { speaker = "KariRei", hyojo = "Yorokobi", id = "Iga4Benten", at = 0 } },
					moshi = { dan = "Inori", shippai = true },
				},
			},
		},
		-- 6 雨中の突破: 平野の柵 3 つ（西・中・東の柵）を落とす（順は問わない。制限時間は無い。弁天より先に落としていても
		-- 数える）→ 雑賀が山へ退く（両翼の山の門 2 つが開いて、7 段の山攻めへ）。柵の門は最後の祈りが済んだ時に開いている
		{
			id = "Uchu",
			mokuhyo = "DankaiIga4Uchu",
			joken = { shurui = "Seiatsu", kyotenList = { "SakuNishi", "SakuNaka", "SakuHigashi" } },
			koka = {
				{ shurui = "MonAkeru", mon = "OneMon" },
				{ shurui = "MonAkeru", mon = "HigashiMon" },
				{
					shurui = "Serifu",
					narabi = {
						{ speaker = "KariMagoichi", hyojo = "Ikari", id = "Iga4Uchu1", at = 0 },
						{ speaker = "KariRei", hyojo = "Tsujo", id = "Iga4Uchu2", at = 5 },
					},
				},
			},
		},
		-- 7 山攻め: 尾根の砦と東の麓を落とす（順は問わない。制限時間は無い。東の麓は 2 段から攻められるので、先に落としていれば
		-- 尾根の砦だけ）→ 本山の木戸が開く。尾根の砦の南の登りに落石の罠（Wana.luau の Iga4 の Rakuseki。この段から）
		{
			id = "Yamazeme",
			mokuhyo = "DankaiIga4Yamazeme",
			joken = { shurui = "Seiatsu", kyotenList = { "OneToride", "HigashiFumoto" } },
			koka = {
				{ shurui = "MonAkeru", mon = "HonzanKido" },
				{
					shurui = "Serifu",
					narabi = { { speaker = "KariAnne", hyojo = "Yorokobi", id = "Iga4Yamazeme", at = 0 } },
				},
			},
		},
		-- 8 本山の中腹: 本山の鉄砲櫓を落とす → 雑賀の本陣の木戸が開く（#501 で祝詞の陣をなくし、鉄砲櫓だけにした）。
		-- 8 段が済むと、9 段の裏切り（#415）が始まる: 狐白の陣の狐白が陣を離れ（幻として消える。撃破ではない）、本山の裏の
		-- 絵巻蔵へ現れる（別の出会いの ID の狐白。下の kyoteki の倒せない強敵で、現れた時に「強敵 現る」と味方の士気 −10）。
		-- 狐白の陣の狐白は、倒せない段（Chufuku）が済んだ時の一言「…そろそろ、か。」を言ってから消える（KyotekiService が
		-- 段が済んだ知らせで送る。消すのは次の順番なので、一言の方が先に届く）
		{
			id = "Chufuku",
			mokuhyo = "DankaiIga4Chufuku",
			joken = { shurui = "Seiatsu", kyotenList = { "Yagura" } },
			koka = {
				{ shurui = "MonAkeru", mon = "HonjinKido" },
				{
					shurui = "Serifu",
					narabi = {
						{ speaker = "KariRei", hyojo = "Kumon", id = "Iga4KohakuKieta", at = 2 },
						{ speaker = "KariMagoichi", hyojo = "Tsujo", id = "Iga4Dan9Fukusho", at = 5 },
						{ speaker = "Hayate", hyojo = "Ikari", id = "Iga4Dan9Kuru", at = 8 },
					},
				},
				{ shurui = "JoninKieru", jonin = { "KariKohakuSai" } },
				{ shurui = "Shutsugen", butai = { "TekiKohakuUra" } },
			},
		},
		-- 9 裏切り（#415）: 絵巻蔵に現れた狐白が、20 秒のうちに雑賀の兵を斬り、絵巻を奪う（耐える段の形。狐白は倒せない強敵
		-- なので倒れず、いつも済む。失敗にならない）→ 絵巻蔵の守備の兵が減り（狐白の兵に斬られる）、狐白と孫市の 2 行（狐白が先。#513）
		{
			id = "Uragiri",
			mokuhyo = "Iga4Dan9Mokuhyo",
			joken = { shurui = "Taeru", jonin = "KariKohakuUra", byo = 20, kyoten = "Emakigura" },
			koka = {
				{ shurui = "HeisuSongai", butai = { "TekiEmaki" }, ryo = "UragiriSongai", oto = "ZanbatoHit" },
				{
					shurui = "Serifu",
					narabi = {
						{ speaker = "KariKohakuUra", hyojo = "Tsujo", id = "Iga4Dan9Ubau", at = 0 },
						{ speaker = "KariMagoichi", hyojo = "Ikari", id = "Iga4Dan9Magoichi", at = 6 },
					},
				},
			},
		},
		-- 追撃（#415。60 秒）: 絵巻を奪った倒せない強敵の狐白を追う。追いつけば足止めはできるが、倒せず、絵巻は取り返せない
		-- （耐える段の形で、狐白は倒れないので、いつも済む。追いつけなくても失敗にしない）→ 狐白は幻として消え（東の山の
		-- 向こうへ。撃破ではない）、咲耶だけが「…狐白？」とつぶやく。孫市は倒せるようになり、決着の 2 行（下の kyoteki の
		-- 孫市の行の taoseru。咲耶の後）
		{
			id = "Tsuigeki",
			mokuhyo = "Iga4TsuigekiMokuhyo",
			joken = { shurui = "Taeru", jonin = "KariKohakuUra", byo = 60, kyoten = "Emakigura" },
			koka = {
				{
					shurui = "Serifu",
					narabi = { { speaker = "KariSakuyaRen", hyojo = "Odoroki", id = "Iga4TsuigekiSakuya", at = 1 } },
				},
				{ shurui = "JoninKieru", jonin = { "KariKohakuUra" }, kemuri = "Tojo" },
				-- 狐白のほかの敵将は、孫市を守りに雑賀の本陣へ集まる（本人 2026-12-28。柵と山を落とされた将は、最後に残る
				-- 絵巻蔵に再出撃して、そこにとどまっていた）。この後に再出撃する将も同じ
				{ shurui = "TaiIdo", butai = IGA4_ATSUMARU, kyoten = "SaikaHonjin" },
			},
		},
		-- 10 決着（#415）: 孫市（敵軍の首領）を倒す → 勝ち。雨を止める（雲が切れて西日。景色は勝った後の姿へ進む。雨の無い
		-- 回は晴れのまま）
		{
			id = "Kessen",
			mokuhyo = "Iga4Dan10Mokuhyo",
			joken = { shurui = "JoninGekiha", jonin = "KariMagoichi" },
			koka = { { shurui = "Tenki", tenki = "Hare" } },
		},
	},
	shori = "TekigunShuryoGekiha",
	-- 最後の祈りの孫市の狙撃（#405 の欄 sogeki の行 MagoichiInori と知らせ Tobidogu.Sogeki.Ukero）は #505 でやめた。祈りの間は、
	-- イチヤが率いる鉄砲隊が岩爺を狙う（上の Tomoshibi の効果と、配置の TekiIchiyaInori・TekiIchiyaTeppo）
	-- 狐白の陣が動かない（#406。案の 1〜8 段）: 狐白は狐白の陣の防衛（Haichi.luau の TekiKohaku）のまま攻めて来ない。倒せない
	-- 強敵として、8 段が済むまで無敵（秒では去らない）。8 段が済んだ時の効果で陣から消える（9 段の裏切り。#415）。
	-- 出た時の台詞は置かない。開始時からいるので、出た時の士気の下げと「強敵 現る」も出さない（shizukaniDeru。#406 の
	-- PM判断 2026-12-09 13:09。オーラは残す）
	kyoteki = {
		-- 9 段で絵巻蔵に現れる狐白（#415。狐白の陣の狐白とは別の出会いの ID）。現れた時に「強敵 現る」と味方の士気 −10。
		-- 倒せず、追撃が済んだ時の段の効果（JoninKieru）で幻として消える（秒 Byo より先。秒で去る時の台詞は置かない）
		{ jonin = "KariKohakuUra", aura = "Kyoteki" },
		-- 総大将の孫市（敵軍の首領。#415）は、追撃が済むまで倒せない（9 段や追撃の間に倒して、決着の段を飛ばさない）。開始から
		-- 戦場にいるので、出た時の知らせと士気の下げは出さない。倒せるようになった時に決着の 2 行（咲耶の「…狐白？」の後）
		{
			jonin = "KariMagoichi",
			taoseruDan = "Tsuigeki",
			shizukaniDeru = true,
			taoseru = {
				{ speaker = "KariMagoichi", hyojo = "Ikari", id = "Iga4Dan10Kessen", at = 5 },
				{ speaker = "Atoza", hyojo = "Ikari", id = "Iga4Dan10Atoza", at = 12 },
			},
		},
		{
			jonin = "KariKohakuSai",
			taoseruDan = "Chufuku",
			shizukaniDeru = true,
			taoseru = { { speaker = "KariKohakuSai", hyojo = "Tsujo", id = "Iga4KohakuTaoseru", at = 0 } },
			aura = "Kyoteki",
		},
	},
	-- 弁天の祝詞（#406。案の 1〜6 段）: 中の柵の弁天（#501）が生きている間、雑賀の士気が少しずつ上がる（上限まで）。倒すと止まり、
	-- 6 段の弁天の段の効果で込め直しが延びる。量・間隔・上限は Config.luau の Dankai 節の Ryo の Iga4（仮の値）
	shikiJonin = {
		{
			jonin = "KariBenten",
			gun = "Tekigun",
			ryo = "NoritoShiki",
			kankaku = "NoritoKankaku",
			jogen = "NoritoJogen",
			-- 上げる時に弁天が祝詞の型を出す（#410。周りの鉄砲隊の頭の上へ金の粒が昇る見た目）
			kata = "BentenNorito",
		},
	},
	-- 罠（#407）のうち、窮地の仕組みの 5 行（伊賀3 と同じ流れ: 発動 → 予兆の土煙 → 伏兵の頭の部隊が将を囲む → 頭を倒すか
	-- 囲む兵を倒し切れば救えた / 将が倒されたら救えなかった。伏兵の頭の部隊は Haichi.luau の Iga4 の待つ部隊、兵数は
	-- Config.luau の Butai 節。台詞は開発の仮の文で、本文は #416）
	kyuchi = {
		-- 2 段の伏せ鉄砲・西と東。関の陣から物見（西の物見台・東の沢）へ向かう道の後ろ半分と物見の拠点を覆う地域に、
		-- 物見へ向かう味方の将（西は餡音、東は咲耶か紫苑の先に入った方）が入ると、草むらから鉄砲隊（囲む部隊の飛び道具の
		-- 欄 tobidogu。#402）が立って囲み、撃ち続ける（射線の帯 → 斉射。囲まれた将のほか、近くの操作キャラと隊も撃つ）。
		-- 鉄砲頭（伏兵の頭）を倒すと、残りの兵は敗走して止まる。2 つは重ねない（1 つずつ救える並び。伊賀3 の 2 段と同じ）。
		-- 地域は関の陣の範囲（x -45〜45）に掛からない。体力の減りは、鉄砲の当たりが足されるので遅い組
		{
			id = "FuseTeppoNishi",
			dan = "Monomi",
			chiiki = { kyoten = "MonomiNishi", zure = { x = 40, z = 30 }, size = { x = 170, z = 150 } },
			fukuhei = "TekiFuseNishi",
			aite = { kimekata = "Saisho", kouho = { "KariAnne" } },
			tsuyosa = "Osoi",
			shiki = "Karui",
			mitame = "FuseTeppo",
			kasanenai = true,
		},
		{
			id = "FuseTeppoHigashi",
			dan = "Monomi",
			chiiki = { kyoten = "HigashiSawa", zure = { x = -40, z = 30 }, size = { x = 170, z = 150 } },
			fukuhei = "TekiFuseHigashi",
			aite = { kimekata = "Saisho", kouho = { "KariSakuyaRen", "KariShion" } },
			tsuyosa = "Osoi",
			shiki = "Karui",
			mitame = "FuseTeppo",
			kasanenai = true,
		},
		-- 3 段の久遠の伏兵（伊賀3 の奥曲輪の大伏兵と同じく 3 人同時）。陽動の 3 人（アトザ・アウン・カルマ）に 1 行ずつで、
		-- 重ねない欄は付けない。地域は 3 行とも、尾根口の拠点と、その南の登り道（連合の本陣から西へ出た角 (-400, 480) の
		-- 手前まで）を覆う帯（区画の中心から x -460〜-340・z 215〜425）。持ち場（本陣の西）と角は地域の外。体力の減りは
		-- 将ごとにずらす（アトザが速く、カルマが遅い。救う順を選べる）。罠の主は久遠（#500 の PM判断。nushi と nushiSoba）:
		-- 最初の発動で伏兵の場所（囲まれる将のそば）に出て、伏兵と一緒に陽動の風魔と戦う。伏兵の頭か久遠を倒すと救える。
		-- 1 つも発動しないまま陽動の段が過ぎたら、その時に地域の中心へ出る（nushiDanOwari。久遠が出ない回を作らない）
		{
			id = "KuonAtoza",
			dan = "Yodo",
			chiiki = { kyoten = "OneGuchi", zure = { x = 0, z = 60 }, size = { x = 120, z = 210 } },
			fukuhei = "TekiKuonFuse1",
			aite = { kimekata = "Saisho", kouho = { "Atoza" } },
			tsuyosa = "Hayai",
			shiki = "Karui",
			mitame = "Fukuhei",
			nushi = "TekiKuon",
			nushiSoba = true,
			nushiDanOwari = true,
		},
		{
			id = "KuonAun",
			dan = "Yodo",
			chiiki = { kyoten = "OneGuchi", zure = { x = 0, z = 60 }, size = { x = 120, z = 210 } },
			fukuhei = "TekiKuonFuse2",
			aite = { kimekata = "Saisho", kouho = { "Aun" } },
			tsuyosa = "Naka",
			shiki = "Karui",
			mitame = "Fukuhei",
			nushi = "TekiKuon",
			nushiSoba = true,
			nushiDanOwari = true,
		},
		{
			id = "KuonKarma",
			dan = "Yodo",
			chiiki = { kyoten = "OneGuchi", zure = { x = 0, z = 60 }, size = { x = 120, z = 210 } },
			fukuhei = "TekiKuonFuse3",
			aite = { kimekata = "Saisho", kouho = { "Karma" } },
			tsuyosa = "Osoi",
			shiki = "Karui",
			mitame = "Fukuhei",
			nushi = "TekiKuon",
			nushiSoba = true,
			nushiDanOwari = true,
		},
	},
}

Dankai.definitions = definitions

-- ステージ stageId の窮地（#339）の罠の表。無いステージは空
function Dankai.kyuchiOf(stageId: string?): { Kyuchi }
	local teigi = if stageId then definitions[stageId] else nil
	return if teigi then teigi.kyuchi or {} else {}
end

-- ステージ stageId の狙撃（#405）の行。無いステージは空
function Dankai.shikiJoninOf(stageId: string?): { ShikiJonin }
	local teigi = if stageId then definitions[stageId] else nil
	return if teigi then teigi.shikiJonin or {} else {}
end

-- 行 gyo が今 1 回に上げる士気（#406）。ima は軍の今の士気。上限 jogen までの残りより多くは上げない（上限以上なら 0）。
-- 量の名前が表に無ければ 0
function Dankai.shikiJoninRyoOf(
	stageId: string,
	gyo: ShikiJonin,
	ima: number,
	hyo: { [string]: { [string]: number } }?
): number
	local ryo = Dankai.ryoOf(stageId, gyo.ryo, hyo)
	local jogen = Dankai.ryoOf(stageId, gyo.jogen, hyo)
	if not ryo or not jogen then
		return 0
	end
	return math.max(math.min(ryo, jogen - ima), 0)
end

function Dankai.sogekiOf(stageId: string?): { Sogeki }
	local teigi = if stageId then definitions[stageId] else nil
	return if teigi then teigi.sogeki or {} else {}
end

-- ステージ stageId の倒せない強敵（#249）。無いステージは空
function Dankai.kyotekiOf(stageId: string?): { Kyoteki }
	local teigi = if stageId then definitions[stageId] else nil
	return if teigi then teigi.kyoteki or {} else {}
end

-- ステージ stageId の段階の目標の表。無いステージは nil
function Dankai.get(stageId: string?): Teigi?
	return if stageId then definitions[stageId] else nil
end

-- ステージ stageId で、ふだんの勝ち（敵軍の首領の撃破・敵軍の本陣の制圧）を勝ちにしないか。段階の目標の表があるステージだけ
function Dankai.kachiTomeru(stageId: string?): boolean
	return Dankai.get(stageId) ~= nil
end

-- 段の対象の名前（目標の指示の ID かの判断と、確認用の Attribute に使う。表の先頭の 1 つ）。上忍の撃破は上忍のキャラクター ID、
-- 到達と制圧は拠点 ID、火をつける段（#702）は火をつける所の ID。丸い強調を出す対象は、出撃の進みで決まる taishoListOf（複数）
function Dankai.taishoOf(dan: Dan): string
	local joken = dan.joken
	-- 耐える段（#405）は、倒す相手でなく守る将なので、将でなく拠点（省いていれば段の ID）を対象にする（目標の指示を、
	-- 将の最終離脱で捨てさせない）
	if joken.shurui == "Taeru" then
		return joken.kyoten or dan.id
	end
	-- 撃破する将もいる制圧の段（#682）は、将が倒れても陣が残るので、拠点を対象にする（目標の指示を、将の最終離脱で捨てさせない）
	if joken.shurui == "Seiatsu" and joken.kyotenList and joken.kyotenList[1] then
		return joken.kyotenList[1]
	end
	return joken.jonin
		or joken.kyoten
		or (if joken.joninList then joken.joninList[1] else nil)
		or (if joken.kyotenList then joken.kyotenList[1] else nil)
		or (if joken.hiList then joken.hiList[1] else nil)
		or dan.id
end

-- 差し替えた目標の文（兵器が手前の拠点を待つ間の「<拠点>を取り返せ！」。#300）へ替わった時に、段の指示と同じ目標の音を
-- 1 回鳴らす合図（#314）。サーバー（DankaiService）は、鳴らす文を workspace の Attribute（KAE_ATTRIBUTE）に書いてから、
-- 段の指示と同じ Remotes.PlaySerifu で合図の ID（KAE_MOKUHYO。Serifu.luau の文は画面に出さない）を出撃メンバーへ送る。
-- クライアント（MokuhyoKanri）は、届いた時に Attribute の文が今の目標の文と同じなら目標の音を鳴らし（otoNaruOf。台詞の
-- 順番待ちを通さない。#314 の PM判断 2026-12-06 13:45）、順番が来た時にも同じなら（kaeTodokiOf）、その文で目標の指示を出す
-- （知らせの並びは、残している枠と同じ文なので、枠を見せ直す。todokiOf の Oto）。
-- 元の目標へ戻ったら、サーバーが Attribute を空にする（遅れて順番の来た合図は鳴らさない）
Dankai.KAE_MOKUHYO = "DankaiMokuhyoKae"
Dankai.KAE_ATTRIBUTE = "DankaiMokuhyoKae"

-- 目標の指示の ID から引く対象（全ステージ）。Mokuhyo.luau が、目標の ID かの判断と文と丸い強調に使う
function Dankai.taishoOfMokuhyo(): { [string]: string }
	local result: { [string]: string } = {}
	for _, teigi in definitions do
		for _, dan in teigi.dan do
			result[dan.mokuhyo] = Dankai.taishoOf(dan)
		end
	end
	-- 差し替えた目標の文の合図（#314。上の KAE_MOKUHYO）も、段の指示と同じ道（台詞の順番待ち → 知らせの並び → 目標の音）を
	-- 通す。対象は決まっていない（クライアントが、今の段の対象の Attribute から引く。MokuhyoKanri）ので、ID をそのまま置く
	result[Dankai.KAE_MOKUHYO] = Dankai.KAE_MOKUHYO
	return result
end

-- 今の段の ID と目標の文を、サーバー（DankaiService）が workspace に書く Attribute。無いステージと全部済んだ後は空
Dankai.IMA_ATTRIBUTE = "DankaiIma"
Dankai.MOKUHYO_ATTRIBUTE = "DankaiMokuhyo"
-- 今の段の見返りの 1 行（段の欄 mikaeri。#474）の符号を、サーバーが workspace に書く Attribute。目標の文を差し替えている
-- 間（取り返せ・落とせ・救え）と、欄の無い段・段の無いステージは空
Dankai.MIKAERI_ATTRIBUTE = "DankaiMikaeri"
-- 今の段の、目標の指示で示す対象（taishoListOf を taishoText でつないだもの）を、サーバーが workspace に書く Attribute
Dankai.TAISHO_ATTRIBUTE = "DankaiTaisho"
-- 到達の段の条件に欄 zure がある時の、対象の拠点の代わりに印（戦場の光とミニマップの丸）を出す所（世界の x・z の Vector2。
-- #668）を、サーバーが workspace に書く Attribute。ほかの段と、目標の文を差し替えている間は無い
Dankai.TAISHO_ICHI_ATTRIBUTE = "DankaiTaishoIchi"
-- 制限時間のある段（段の欄 seigenByo。#473）の制限時間（秒）と、番が来た時刻（workspace:GetServerTimeNow の秒）を、
-- サーバーが workspace に書く Attribute。制限時間の無い段・番の時刻をまだ覚えていない間・段の無いステージは 0。
-- 目標の行（MokuhyoGyoController）が残りの秒を出す（seigenNokoriOf）
Dankai.SEIGEN_BYO_ATTRIBUTE = "DankaiSeigenByo"
Dankai.SEIGEN_HAJIME_ATTRIBUTE = "DankaiSeigenHajime"
-- 上の秒が、過ぎれば済む秒（耐える段。欄 nokoriByo。#667）なら true。目標の行は、残りが少なくなっても危険の色にしない
Dankai.SEIGEN_TAERU_ATTRIBUTE = "DankaiSeigenTaeru"

-- 制限時間のある段の残り（秒。0 以上。#473）。seigenByo・hajime は上の 2 つの Attribute の値、now は今の時刻
-- （workspace:GetServerTimeNow）。どちらかが正の数でなければ（制限時間の無い段）nil
function Dankai.seigenNokoriOf(seigenByo: unknown, hajime: unknown, now: number): number?
	if type(seigenByo) ~= "number" or type(hajime) ~= "number" or not (seigenByo > 0) or not (hajime > 0) then
		return nil
	end
	return math.max(seigenByo - (now - hajime), 0)
end

-- 差し替えた目標の文の種類。Torikaese は「<拠点>を取り返せ！」、Otose は「<拠点>を落とせ！」（この出撃でまだ 1 度も
-- 落としていない拠点が混じる。どちらも Heiki.torikaeseTextOf）、Kyuchi は窮地の「<将>を救え！」（#339）
export type KaeShurui = "Torikaese" | "Otose" | "Kyuchi"

-- 差し替えた目標。bun は文、shurui は種類、taisho は対象の ID の並び（待たれている拠点・伏兵の頭）
export type Kae = { bun: string, shurui: KaeShurui, taisho: { string } }

-- 目標の文を差し替えた時に、目標の音を鳴らすか（#314 の PM判断 2026-12-05）。mae は前の見直しで差し替えていた目標
-- （差し替えていなければ nil = 段の文）、ima は今差し替える目標。鳴らすのは「取り返せ！」へ替わった時だけ。
-- | 前 → 今 | 鳴らすか |
-- |---|---|
-- | 段の文・「落とせ！」・「救え！」→「取り返せ！」 | 鳴らす |
-- | 同じ文のまま（段を調べる間隔ごとの見直し） | 鳴らさない |
-- | 「取り返せ！」のまま、拠点の名が減るだけ（1 つ取り返した） | 鳴らさない |
-- | 「取り返せ！」のまま、前に無かった拠点が加わって文が替わった（もう 1 つ取られた） | 鳴らす |
-- | →「落とせ！」（名が減るだけの時も）・→「救え！」 | 鳴らさない（窮地は自分の知らせを持つ） |
function Dankai.kaeOtoOf(mae: Kae?, ima: Kae): boolean
	if ima.shurui ~= "Torikaese" then
		return false
	end
	if not mae then
		return true
	end
	if mae.bun == ima.bun then
		return false
	end
	if mae.shurui ~= "Torikaese" then
		return true
	end
	for _, id in ima.taisho do
		if not table.find(mae.taisho, id) then
			return true
		end
	end
	return false
end

-- 送るのを待っている合図の文（#314。サーバーは目標の Attribute を書くたびに決め直し、段を調べる間隔の見直しで 1 回送って
-- nil に戻す）。machi は今待っている文（無ければ nil）、mae・ima は kaeOtoOf と同じ（ima が nil なら差し替えていない）。
-- 鳴らす替わり方なら今の文、待っている文と同じ文のままならそのまま、ほか（元の目標へ戻った・鳴らさない文へ替わった）は nil
function Dankai.kaeMachiOf(machi: string?, mae: Kae?, ima: Kae?): string?
	if not ima then
		return nil
	end
	if Dankai.kaeOtoOf(mae, ima) then
		return ima.bun
	end
	return if machi == ima.bun then machi else nil
end

-- 次の見直しで「前に差し替えていた目標」（kaeOtoOf・kaeMachiOf の mae）として覚えておくもの（#314）。mae は今覚えている
-- 目標、ima は今差し替えた目標（差し替えていなければ nil）、sento は戦闘のフェーズの間か。戦闘のフェーズの外（途中の
-- イベントシーンなど）は差し替えを止めているだけなので、前の目標を覚えたままにする（戻った時に同じ文なら、段の指示と
-- 同じく鳴らし直さない）。戦闘のフェーズの間に差し替えが終わったら忘れる
function Dankai.kaeMaeOf(mae: Kae?, ima: Kae?, sento: boolean): Kae?
	if ima then
		return ima
	end
	return if sento then nil else mae
end

-- 順番の来た合図（KAE_MOKUHYO）で鳴らす文（#314）。kae は合図の Attribute（KAE_ATTRIBUTE）の値、mokuhyo は今の目標の文の
-- Attribute（MOKUHYO_ATTRIBUTE）の値。合図の文が今の目標の文と同じなら、その文。違う（待っている間に元の目標へ戻った・
-- 別の文へ替わった）か空なら nil（鳴らさない）
function Dankai.kaeTodokiOf(kae: unknown, mokuhyo: unknown): string?
	if type(kae) ~= "string" or kae == "" or kae ~= mokuhyo then
		return nil
	end
	return kae
end

-- 届いた目標の合図の種類（otoNaruOf）。Kae は差し替えた目標の文の合図（KAE_MOKUHYO）、Dankai は段階の目標の指示
-- （taishoOfMokuhyo の ID）、Hoka は段階の目標でない指示（伊賀1 の「〜を撃破せよ！」）
export type OtoShurui = "Kae" | "Dankai" | "Hoka"

-- 届いた目標の合図（Remotes.PlaySerifu の目標の ID）で、届いたその時に目標の音を鳴らすか（#314 の PM判断 2026-12-06 13:45。
-- 音は台詞の順番待ちを通さず、目標の文が替わった時に鳴らす。共通の決まりで、段の指示も同じ）。文字の知らせは今までどおり
-- 順番待ちを通って出し、そこでは鳴らさない（1 つの合図で 1 回）。
-- text は合図の ID の文、mokuhyo・kae は workspace の Attribute（MOKUHYO_ATTRIBUTE・KAE_ATTRIBUTE）の今の値、active は
-- 戦闘の出撃メンバーの間か（Kae・Dankai だけが使う。今の目標の文を残して出す間と同じ）、dasu は対象が最終離脱していないか
-- （Mokuhyo.dasuKa。Hoka だけが使う）
-- - Kae: 戦闘の出撃メンバーの間で、合図の文が今の目標の文と同じ時だけ（kaeTodokiOf）
-- - Dankai: 戦闘の出撃メンバーの間で、指示の文が今の目標の文と同じ時だけ（差し替えている間・段が進んだ後に届いた前の段は
--   鳴らさない。todokiOf の Suteru）
-- - Hoka: 対象が最終離脱していなければ（伊賀1 は Attribute を合図の後に書くので、文は照らさない。今までの順番が来た時の音と
--   同じく、戦闘の出撃メンバーの間かも見ない）
-- 届いた時に鳴らなかった合図は、順番が来た時にもう一度だけ確かめる（SerifuController。今までの音の時と同じで、2 回は鳴らない）
-- - imaNoDan は段の指示が今の段（IMA_ATTRIBUTE）の指示か。段が替わった時に目標の文が「落とせ！」・救え！へ差し替わって
--   いても、今の段の指示は鳴らす（#314。段の頭が無音にならない。前の段の指示は鳴らさない）
function Dankai.otoNaruOf(
	shurui: OtoShurui,
	text: string,
	mokuhyo: unknown,
	kae: unknown,
	active: boolean,
	dasu: boolean,
	imaNoDan: boolean?
): boolean
	if shurui == "Hoka" then
		return dasu
	end
	if not active then
		return false
	end
	if shurui == "Kae" then
		return Dankai.kaeTodokiOf(kae, mokuhyo) ~= nil
	end
	return Dankai.nokosuBunOf(mokuhyo, true) == text or imaNoDan == true
end

-- 届いた合図を、前の目標の音に重なるとして鳴らさずに済ませるか（#314）。maeKara は前に目標の音を鳴らしてからの秒（鳴らして
-- いなければ nil）。Kae・Dankai は Config.Mokuhyo.OtoKasaneByo 秒の内なら済ませる（段の頭の指示と「取り返せ！」の合図が
-- 続けて届いても 1 回。済ませた合図は、順番が来た時に鳴らし直さない）。伊賀1 の指示（Hoka）は見ない
function Dankai.otoKasaneOf(shurui: OtoShurui, maeKara: number?): boolean
	return shurui ~= "Hoka" and maeKara ~= nil and maeKara < Config.Mokuhyo.OtoKasaneByo
end

-- 段の指示の ID から引く段の ID（全ステージ。#314。MokuhyoKanri が、届いた指示が今の段の指示かを見る）
function Dankai.danOfMokuhyo(): { [string]: string }
	local result: { [string]: string } = {}
	for _, teigi in definitions do
		for _, dan in teigi.dan do
			result[dan.mokuhyo] = dan.id
		end
	end
	return result
end

-- 差し替えていた目標から元の目標へ戻った時の、今の段の指示の送り直し（#300 の MokuhyoModoshi）を送るか（#314。#300 の
-- side 2）。okutta は、元の目標へ戻った後にもう送った段の指示の文（無ければ nil）、bun は送り直す段の指示の文。
-- 同じ文が続くなら 2 回目は送らない（差し替えている間に段が進むと、戻ると同時に次の段の指示が出るので、送り直すと
-- 同じ指示が 2 回届いていた）
function Dankai.modoshiOkuruOf(okutta: string?, bun: string): boolean
	return okutta ~= bun
end

-- 今の段の目標を、知らせの並びに残して出す文（#159 の PM判断 2026-11-17 22:58。知らせが消えた後も今の目標を読めるように）。
-- attribute は workspace の MOKUHYO_ATTRIBUTE の値、active は戦闘の出撃メンバーの間か。残さないなら nil
-- （段階の目標の無いステージは Attribute が空なので、伊賀1などは今までどおり何も残らない）
function Dankai.nokosuBunOf(attribute: unknown, active: boolean): string?
	if not active or type(attribute) ~= "string" or attribute == "" then
		return nil
	end
	return attribute
end

-- 段 dan の見返りの 1 行の符号（MIKAERI_ATTRIBUTE に書く値。Moji.fugo。#474）。段が無いか、欄の無い段は空
function Dankai.mikaeriFugoOf(dan: Dan?): string
	local key = if dan then dan.mikaeri else nil
	return if key then Moji.fugo(key) else ""
end

-- 目標の行の下に出す見返りの 1 行（#474）。attribute は workspace の MIKAERI_ATTRIBUTE の値、nokoshi は目標の行に出している
-- 文（無ければ nil）。目標の行を出していない時と、値が空の時は nil。返すのは今の言語に解いた文
function Dankai.mikaeriBunOf(attribute: unknown, nokoshi: string?): string?
	if nokoshi == nil or type(attribute) ~= "string" or attribute == "" then
		return nil
	end
	return Moji.toku(attribute)
end

-- 目標の文 bun（workspace の MOKUHYO_ATTRIBUTE の値か、届いた指示の文）を、画面に出す文にする（#392）。サーバーは表の目標の
-- 文を符号（Serifu.fugoOf。Mokuhyo.textOf も同じ値）で書くので、今の言語の文に解く。表に行の無い文は日本語のまま出る。
-- 将を救う指示（窮地。#462。Kyuchi.mokuhyoFugoOf）と拠点を取りに行く指示（#420。Heiki.torikaeseFugoOf）も符号。
-- 文を比べる所（今の段の文か・同じ文か）は、解く前の値どうしで比べる（サーバーが書いた同じ値。言語で変わらない）
function Dankai.hyojiBunOf(bun: string): string
	return Moji.toku(bun)
end

export type Todoki = "Oto" | "Suteru" | "Ichiji"

-- 届いた目標の指示（知らせ）の出し方。dankai は段階の目標の指示か（ID が taishoOfMokuhyo にある）、text は届いた文、
-- nokoshi は今残して出している文（nokosuBunOf。無ければ nil）
-- | 返り値 | 出し方 |
-- |---|---|
-- | Oto | 残している枠と同じ文。枠は増やさず、効果音と丸い強調だけ |
-- | Suteru | 段階の目標だが今の段の文ではない（遅れて届いた前の段）。出さない |
-- | Ichiji | 段階の目標でない（伊賀1の「〜を撃破せよ！」など）。今までどおり、決まった秒数だけ出す |
function Dankai.todokiOf(dankai: boolean, text: string, nokoshi: string?): Todoki
	-- 残している枠と同じ文なら、段階の目標でなくても（伊賀1 の「〜を撃破せよ！」。#227）音だけ
	if nokoshi ~= nil and text == nokoshi then
		return "Oto"
	end
	return if dankai then "Suteru" else "Ichiji"
end

-- 知らせの並びに出しておける件数の上限。目標を残して出している間は、その1枠ぶん減らす（並びの高さを今までより伸ばさない）
function Dankai.shiraseJogenOf(jogen: number, nokoshiAri: boolean): number
	return if nokoshiAri then math.max(jogen - 1, 1) else jogen
end

-- 残して出している目標の枠を、今見せるか（#159 の PM判断 2026-11-19）。
-- - タッチの配置でなければ、いつも見せる
-- - スマホの小さい画面は、並びを 1 段で使う（会話の枠の下へ寄せた並びが 2 段になると、844×390 で 2 段目がガードのボタンに
--   掛かった。2026-11-18 の Studio）。ほかの知らせが見えている間は隠し、消えたら戻す
-- - タブレットのタッチの配置は、残す枠ともう 1 段が操作ボタンに掛からずに入る（niDan。HikeiNoticeOrikaeshi.danAkiOf）なら
--   2 段で見せたままにする。入らない間は、ほかの知らせが見えている間だけ隠す
-- shirase は並びに見えているほかの知らせの数（nokoshiKazoeruOf で数える）
function Dankai.nokoshiMieruOf(touch: boolean, sumaho: boolean, niDan: boolean, shirase: number): boolean
	if not touch then
		return true
	end
	if sumaho then
		return shirase <= 0
	end
	return niDan or shirase <= 0
end

-- 知らせの並びの枠を、見えているほかの知らせ（nokoshiMieruOf の shirase）に数えるか。保持している（見えていない）秘計の知らせ
-- （hoji）、新しい知らせに表示枠をゆずって隠している枠（yuzuri）、残して出している目標の枠そのもの（nokoshi）は数えない
function Dankai.nokoshiKazoeruOf(hoji: boolean, yuzuri: boolean, nokoshi: boolean): boolean
	return not hoji and not yuzuri and not nokoshi
end

-- 残して出している目標の枠を、あと何秒見せておけるか（#201 の本人の依頼 2026-11-27。見せておく秒は Config.luau の Mokuhyo 節の
-- BunByo）。nokori は見せ始めた時の残りの秒、miseta は見せ始めた時刻（隠れている間は nil）、now は今の時刻（同じ時計）。
-- 隠れている間（スマホの小さい画面でほかの知らせが見えている間など。nokoshiMieruOf）は減らさない。出撃の始めは、段の文の
-- Attribute が開始の台詞より先に届くので、届いた時刻から数えると読まれる前に時間が切れる。0 になったら枠を消す
function Dankai.bunNokoriOf(nokori: number, miseta: number?, now: number): number
	if miseta == nil then
		return math.max(nokori, 0)
	end
	return math.max(nokori - math.max(now - miseta, 0), 0)
end

-- 残して出している目標の枠を、BunByo 秒の初めから見せ直すか（#201）。段が替わって文が替わった時（kawatta）と、今の段の指示が
-- 届いた時（todoki が Oto。制圧の段で残りの砦を示し直す指示も同じ ID で届く。shimeshiNaosuOf）。時間で消えていた枠は出し直す
function Dankai.bunMisenaosuOf(kawatta: boolean, todoki: Todoki?): boolean
	return kawatta or todoki == "Oto"
end

-- 残して出している目標の枠が、知らせの並びの 1 枠を今使っているか（#201）。nokoshiAri は今の段の文を覚えているか、jikanGire は
-- 時間で枠を消したか。時間で消した後は、段階の目標の無いステージと同じ扱いにする（出しておける件数を減らさず、
-- 退避の知らせをゆずらせない。shiraseJogenOf・taihiYuzuruOf の nokoshiAri と、taihiMotsuOwariOf の waku に渡す）。
-- 退避の知らせを待つか（taihiMatsuOf）には渡さない（段の進みが 1 コマ遅れて届くと、消えていた枠が次のコマで出し直される）
function Dankai.nokoshiWakuOf(nokoshiAri: boolean, jikanGire: boolean): boolean
	return nokoshiAri and not jikanGire
end

-- 上忍の軍団の知らせ（GundanNotice の kind）が、新しい目標へゆずれる退避の知らせか（#159 の PM判断 2026-11-19 09:45）。
-- 相手の軍の上忍の一時退避（予備兵がある）だけ。予備兵なしの一時退避（Fuka。見出しは同じ「一時退避」で、添える文が
-- 「予備兵なし」）はゆずらない（#159 の PM判断 2026-11-19 11:45「予備兵が無いことを会話が伝えていなければ、黙って隠さない」。
-- 退避の台詞は戻ると約束する文を外すだけで、予備兵が無いとは言わない。TaihiSerifu.erabu）。危機の知らせ（kiki。自分の軍の
-- 上忍の一時退避など）もゆずらない。再出撃・撤退・敵将の撃破・補充の帰還もゆずらない
function Dankai.taihiShiraseOf(kind: string, kiki: boolean): boolean
	return not kiki and kind == "Taihi"
end

-- 会話の枠に出している台詞が、上忍 jonin の一時退避を説明しているか。taihi は出している台詞が倒れた本人の
-- 一時退避の文か（TaihiSerifu.isTaihi）、washa はその話者のキャラクター ID（台詞を出していなければ nil）、jonin は知らせの
-- 上忍のキャラクター ID（GundanNotice の jonin。分からない知らせは nil で、説明していない扱い）。
-- 表示名では比べない（#424。今の言語に解いた名前は、言語を切り替える途中・訳の重なる名前・話者の欄だけ表記の違う首領
-- （英語の「Atoza」と「Enemy Commander Atoza」）で食い違う。ID は言語で変わらない）
function Dankai.taihiSetsumeiOf(taihi: boolean, washa: string?, jonin: string?): boolean
	return taihi and washa ~= nil and jonin ~= nil and washa == jonin
end

-- 退避の知らせ（taihiShiraseOf）を出す前に、ゆずるかが決まるまで少し待つか（Config.luau の Dankai 節の TaihiMachiByo 秒）。
-- 目標を残して出しているタッチの配置の間だけ（1 段しか入らないかは、退避の台詞の枠が出てから決まるので、ここでは見ない）。
-- PC と、目標を残して出していないステージは待たない
function Dankai.taihiMatsuOf(touch: boolean, nokoshiAri: boolean): boolean
	return touch and nokoshiAri
end

-- 待っている退避の知らせ（taihiMatsuOf）を、待つ秒が過ぎる前にすぐ出すか。会話の枠がその退避を説明していて（setsumei。
-- 退避の台詞の枠が置かれた後）、タブレットのタッチの配置で残す枠ともう 1 段が入る（niDan）なら、ゆずらないと決まるので
-- すぐ出す（待つと、広い画面で新しい目標が上の段に一度出てから下の段へ動いた。2026-11-19 の Studio）。
-- スマホの小さい画面と 2 段が入らない間は、段の進みが届くのを待つ
function Dankai.taihiSuguOf(sumaho: boolean, niDan: boolean, setsumei: boolean): boolean
	return setsumei and not sumaho and niDan
end

-- 待っていた退避の知らせ（taihiMatsuOf）を、出さずに終えるか。待つ間に後から出た知らせ（ato 件。目標の枠・保持・ゆずって
-- いる枠は数えない）だけで、並びに出しておける件数（jogen）が埋まっているとき。待たずに出していれば、後の知らせに押し出されて
-- いた（古い順に消す）ので、同じ結果にする（遅れて出して、後から届いた危機の知らせを押し出さない）
function Dankai.taihiOsareOf(ato: number, jogen: number): boolean
	return ato >= jogen
end

-- 退避の知らせ（taihiShiraseOf）を並びに出さず、進んだばかりの段の新しい目標を先に見せるか（#159 の PM判断 2026-11-19 09:45
-- 「段が進んで 1 段しか入らないときは、次にやることを先に。退避の様子は会話が説明していればゆずってよい」）。
-- - 目標を残して出していて、残す枠ともう 1 段が入らない間だけ（スマホの小さい画面はいつも 1 段。タブレットのタッチの配置は
--   niDan でない間）。PC と 2 段が入る間は、今までどおり知らせと目標を並べる
-- - 段が進んでから Config.luau の Dankai 節の TaihiYuzuriByo 秒まで（keika は進んでからの秒。この出撃でまだ進んでいなければ nil）
-- - 会話の枠がその退避を説明している間だけ（setsumei。taihiSetsumeiOf）。説明の無い退避の知らせは今までどおり出す
-- ゆずった知らせは出し直さない（効果音は今までどおり鳴る）
function Dankai.taihiYuzuruOf(
	touch: boolean,
	sumaho: boolean,
	niDan: boolean,
	nokoshiAri: boolean,
	keika: number?,
	setsumei: boolean
): boolean
	if not touch or not nokoshiAri or not setsumei then
		return false
	end
	if not sumaho and niDan then
		return false
	end
	return keika ~= nil and keika >= 0 and keika <= Config.Dankai.TaihiYuzuriByo
end

-- 待っていた退避の知らせ（taihiMatsuOf）を、待つ秒が過ぎても出さずに持っておくか（#159 の PM判断 2026-11-19 11:45
-- 「順番待ちの、重なるだけの退避の知らせが目標を隠すならゆずらせる」）。その上忍本人の一時退避の台詞が会話の枠の順番を
-- 待っている間（machiSerifu。2 人を同時に倒すと、台詞は 1 本ずつ出るので 2 人目は数秒待つ）。ほかの条件は taihiYuzuruOf と
-- 同じで、段が進んでからの秒（keika）と画面の形（touch・sumaho・niDan）は持ち始めるときに 1 回だけ見る（台詞の番が
-- 来るのが TaihiYuzuriByo 秒より後でも、持っている間に画面の形が変わっても、持っている間は出さない。持った後の
-- 決め方は taihiMotsuOwariOf）
function Dankai.taihiMotsuOf(
	touch: boolean,
	sumaho: boolean,
	niDan: boolean,
	nokoshiAri: boolean,
	keika: number?,
	machiSerifu: boolean
): boolean
	return Dankai.taihiYuzuruOf(touch, sumaho, niDan, nokoshiAri, keika, machiSerifu)
end

-- 持っている退避の知らせ（taihiMotsuOf）をどうするか
-- - Yuzuru: その上忍の一時退避の台詞の番が来て会話の枠に出た（setsumei）。知らせは出さずに終える（会話が説明している）
-- - Motsu: 台詞がまだ順番を待っている（machiSerifu）。持ったまま
-- - Suteru: 戦闘の出撃メンバーの間から外れた（sentoChu でない。決着・リザルト）。出さない
-- - Dasu: 台詞が出ないまま順番待ちから外れた（押し出し・矛盾の整理）か、待ちの期限（Config.luau の TaihiSerifu 節の
--   MachiMax 秒）を過ぎて番が来ても出ない。会話が説明しないので、知らせを出す（黙って隠さない。その時に後の知らせで
--   並びが埋まっていれば出さない。taihiOsareOf）
-- - 目標の枠が並びの 1 枠を使っていなければ（waku でない。nokoshiWakuOf。時間で消えた。#201 の PM判断 2026-11-28 13:20）、
--   ゆずる相手がいないので、台詞の番を待たずに Dasu（文が消えたら、ゆずりもそこで終える。持ったまま台詞の番が来ると、
--   目標の文が見えていないのに知らせが出ないままになった）
export type MotsuOwari = "Yuzuru" | "Motsu" | "Suteru" | "Dasu"

function Dankai.taihiMotsuOwariOf(setsumei: boolean, machiSerifu: boolean, sentoChu: boolean, waku: boolean): MotsuOwari
	if not sentoChu then
		return "Suteru"
	elseif not waku then
		return "Dasu"
	elseif setsumei then
		return "Yuzuru"
	elseif machiSerifu then
		return "Motsu"
	end
	return "Dasu"
end

-- 出撃ごとの記録を新しく作る。段階の目標の無いステージは nil
function Dankai.new(stageId: string): State?
	if not definitions[stageId] then
		return nil
	end
	return {
		stageId = stageId,
		ima = 1,
		gekiha = {},
		seiatsu = {},
		dashita = {},
		heiki = {},
		hi = {},
		shippai = {},
		taoreta = {},
		tsuita = {},
	}
end

-- 今の番の段。全部済んでいれば nil
function Dankai.imaOf(state: State): Dan?
	return definitions[state.stageId].dan[state.ima]
end

-- 全部の段が済んだか
function Dankai.owatta(state: State): boolean
	return state.ima > #definitions[state.stageId].dan
end

-- 上忍 jonin が撃破されたことを覚える（今の番の段でなくても覚える）
function Dankai.okiru(state: State, jonin: string)
	state.gekiha[jonin] = true
	-- 今の番が耐える段（Taeru。#405）で、倒れてはいけない将なら、その段の失敗として覚える（番の前の撃破は数えない）
	local dan = definitions[state.stageId].dan[state.ima]
	if dan and dan.joken.shurui == "Taeru" and dan.joken.jonin == jonin then
		state.taoreta[dan.id] = true
	end
end

-- 拠点 kyoten が味方軍に制圧されたことを覚える（今の番の段でなくても覚える。取り返されても消さない）。この出撃で初めて
-- 覚えたなら true（取り返された拠点の落とし直しは false）
function Dankai.seiatsu(state: State, kyoten: string): boolean
	local hajimete = state.seiatsu[kyoten] ~= true
	state.seiatsu[kyoten] = true
	return hajimete
end

-- 攻城兵器 heiki が働いたことを覚える（#244。HeikiService が知らせる）
function Dankai.hataraita(state: State, heiki: string)
	state.heiki[heiki] = true
end

-- 火をつける所 hi（#702）の篝火を、今倒せるか。今の番がその所を条件に書いた段で、まだ火がついていない間だけ
function Dankai.hiBanKa(state: State, hi: string): boolean
	local dan = Dankai.imaOf(state)
	return dan ~= nil
		and dan.joken.shurui == "HiTsuke"
		and table.find(dan.joken.hiList or {}, hi) ~= nil
		and state.hi[hi] ~= true
end

-- 火をつける所 hi に火がついたことを覚える（#702。HiTsukeService が知らせる）。初めてついたなら true
function Dankai.hiTsuita(state: State, hi: string): boolean
	local hajimete = state.hi[hi] ~= true
	state.hi[hi] = true
	return hajimete
end

-- ステージ stageId の段 danId が済んだときの効果 ShikiAgeru で、軍全体の士気に足す量（Config.luau の Dankai 節の ShikiAge。
-- ステージ ID → 段 ID → 量）。表に無ければ nil。表はステージ ID が先なので、別のステージの同じ段 ID の量は引かない。
-- hyo を渡すとその表から引く（検査用）
function Dankai.shikiAgeOf(stageId: string, danId: string, hyo: { [string]: { [string]: number } }?): number?
	local stage = (hyo or Config.Dankai.ShikiAge or {})[stageId]
	return if stage then stage[danId] else nil
end

-- ステージ stageId の量の名前 name の値（#405。Config.luau の Dankai 節の Ryo。ステージ ID → 名前 → 値。段の効果の欄 ryo・
-- komenaoshi・nerai が引く）。表に無ければ nil。hyo を渡すとその表から引く（検査用）
function Dankai.ryoOf(stageId: string, name: string, hyo: { [string]: { [string]: number } }?): number?
	local stage = (hyo or Config.Dankai.Ryo or {})[stageId]
	return if stage then stage[name] else nil
end

-- 段 id の定義。無ければ nil
function Dankai.danOf(stageId: string, id: string): Dan?
	local teigi = definitions[stageId]
	for _, dan in if teigi then teigi.dan else {} do
		if dan.id == id then
			return dan
		end
	end
	return nil
end

-- 数の欄 kazu を書ける条件 joken（制圧 Seiatsu・攻城兵器 HeikiZenin・火をつける HiTsuke）の、対象の並び。ほかの条件は nil
local function kazoeruListOf(joken: Joken): { string }?
	if joken.shurui == "Seiatsu" then
		return joken.kyotenList or {}
	elseif joken.shurui == "HeikiZenin" then
		return joken.heikiList or {}
	elseif joken.shurui == "HiTsuke" then
		return joken.hiList or {}
	end
	return nil
end

-- 数の欄を書ける条件 joken で、制圧する・働けば済む対象の数（#246・#547）。数の欄 kazu があればその数、省いていれば並びの全部。
-- 表の誤り（1 より小さい・並びの数より大きい・整数でない。Dankai.check が弾く）は、全部として扱う
function Dankai.kazuOf(joken: Joken): number
	local zenbu = #(kazoeruListOf(joken) or {})
	local kazu = joken.kazu
	if kazu ~= nil and kazu >= 1 and kazu <= zenbu and kazu % 1 == 0 then
		return kazu
	end
	return zenbu
end

-- 数の欄を書ける条件 joken の対象のうち、この出撃で済んだ印（1 度でも味方軍に制圧された拠点・働いた兵器・火がついた所）。制圧は
-- 取り返されても減らず、落とし直しても増えない
local function sumiOf(state: State, joken: Joken): { [string]: boolean }
	if joken.shurui == "HiTsuke" then
		return state.hi
	end
	return if joken.shurui == "HeikiZenin" then state.heiki else state.seiatsu
end

-- 数の欄を書ける条件 joken が済むまでに、あといくつ制圧する・働くか（足りていれば 0）
local function atoKazu(state: State, joken: Joken): number
	local sumi = sumiOf(state, joken)
	local ato = Dankai.kazuOf(joken)
	for _, id in kazoeruListOf(joken) or {} do
		if sumi[id] then
			ato -= 1
		end
	end
	return if ato > 0 then ato else 0
end

-- 今の番が条件 shurui（制圧 Seiatsu・攻城兵器 HeikiZenin・火をつける HiTsuke）の段のとき、段が済むまでに、あといくつ制圧する・
-- 働く・火がつくか（窓口の確認用。数の欄のある段は、残りの対象の数 nokoriOf より少ないことがある）。ほかの段と全部済んだ後は nil
function Dankai.atoOf(state: State, shurui: "Seiatsu" | "HeikiZenin" | "HiTsuke"): number?
	local dan = Dankai.imaOf(state)
	if not dan or dan.joken.shurui ~= shurui then
		return nil
	end
	return atoKazu(state, dan.joken)
end

-- 段 dan（隊の到着の段）の、まだ着いていない軍団 ID（表の順）
local function nokoriTaiListOf(state: State, dan: Dan): { string }
	local tsuita = state.tsuita[dan.id] or {}
	local result = {}
	for _, id in dan.joken.gundanList or {} do
		if not tsuita[id] then
			table.insert(result, id)
		end
	end
	return result
end

-- 今の番が隊の到着の段（TaiTochaku。#657）なら、隊が着く拠点 ID。ほかの段と全部済んだ後は nil
function Dankai.tochakuSakiOf(state: State): string?
	local dan = Dankai.imaOf(state)
	return if dan and dan.joken.shurui == "TaiTochaku" then dan.joken.kyoten else nil
end

-- 隊の並び gundanList のうち、まだ着いていない（tsuita に無い）隊で、今着いたことになる隊（表の順）。拠点の中にいる隊と、率いる
-- 将が倒れている隊が着いたことになる。jikan が true なら、残りの全部
function Dankai.tochakuHandan(
	gundanList: { string },
	tsuita: { [string]: boolean },
	imaOf: (gundanId: string) -> TaiIma,
	jikan: boolean
): { string }
	local atarashii = {}
	for _, id in gundanList do
		if tsuita[id] then
			continue
		end
		local ima = imaOf(id)
		if jikan or ima.naka or ima.taoreta then
			table.insert(atarashii, id)
		end
	end
	return atarashii
end

-- 今の番が隊の到着の段なら、まだ着いていない隊の様子を imaOf（軍団 ID → 今の様子）で見て、着いた隊を覚える（susumu の前に
-- 呼ぶ）。番の時刻から条件の秒 byo が過ぎていれば、残りも着いたことにする。この呼び出しで着いた軍団 ID を返す（表の順）。
-- ほかの段では何もしない
function Dankai.tochakuMiru(state: State, imaOf: (gundanId: string) -> TaiIma, now: number?): { string }
	local dan = Dankai.imaOf(state)
	if not dan or dan.joken.shurui ~= "TaiTochaku" then
		return {}
	end
	local byo, banAt = dan.joken.byo, state.banAt
	local jikan = byo ~= nil and now ~= nil and banAt ~= nil and now - banAt >= byo
	local tsuita = state.tsuita[dan.id] or {}
	state.tsuita[dan.id] = tsuita
	local atarashii = Dankai.tochakuHandan(dan.joken.gundanList or {}, tsuita, imaOf, jikan)
	for _, id in atarashii do
		tsuita[id] = true
	end
	return atarashii
end

-- 今の番が隊の到着の段なら、まだ着いていない隊の数。ほかの段と全部済んだ後は 0
function Dankai.nokoriTaiOf(state: State): number
	local dan = Dankai.imaOf(state)
	return if dan and dan.joken.shurui == "TaiTochaku" then #nokoriTaiListOf(state, dan) else 0
end

-- サーバー（DankaiService）が、まだ着いていない隊の数（nokoriTaiOf）を workspace に書く Attribute（#657。目標の行の右に
-- 「あと 2 隊」と出す。出さない間は 0）
Dankai.NOKORI_TAI_ATTRIBUTE = "DankaiNokoriTai"

-- Attribute の値 value から、目標の行の右に出す残りの隊の文の符号（MojiHyoHud の Dankai.NokoriTai）を作る。出さなければ nil
function Dankai.nokoriTaiFugoOf(value: unknown): string?
	if type(value) ~= "number" or value < 1 then
		return nil
	end
	return Moji.fugo("Dankai.NokoriTai", { kazu = value })
end

-- 今の番の段の条件のうち、まだ撃破していない上忍のキャラクター ID（上忍の撃破の条件 JoninGekiha・JoninZenin・JoninDareka の
-- 対象と、制圧の条件 Seiatsu の将の欄 jonin と、火をつける条件 HiTsuke の守る将の欄 joninList。表の順）。ほかの条件の段と全部
-- 済んだ後は空。戦線の部隊が段の目標の将へ向かうのに使う（#274・#704）
function Dankai.nokoriJoninOf(state: State): { string }
	local dan = Dankai.imaOf(state)
	local shurui = if dan then dan.joken.shurui else nil
	if dan and shurui == "Seiatsu" then
		local id = dan.joken.jonin
		return if id and not state.gekiha[id] then { id } else {}
	end
	if dan and shurui == "HiTsuke" then
		local mamori: { string } = {}
		for _, id in dan.joken.joninList or {} do
			if not state.gekiha[id] then
				table.insert(mamori, id)
			end
		end
		return mamori
	end
	if shurui ~= "JoninGekiha" and shurui ~= "JoninZenin" and shurui ~= "JoninDareka" then
		return {}
	end
	return Dankai.nokoriOf(state)
end

-- 今の番の段の条件のうち、まだ済んでいない対象（上忍か拠点の ID。隊の到着の段は、まだ着いていない軍団 ID。表の順）。到達の段と
-- 全部済んだ後は空。
-- 数の欄のある制圧・攻城兵器・火をつける段は、数が足りるまではまだ済んでいない対象の全部、足りたら空（落とさなかった拠点を残さない）。
-- 撃破する将もいる制圧の段（#682）は、まだ倒していない将も入る（先頭）
function Dankai.nokoriOf(state: State): { string }
	local dan = Dankai.imaOf(state)
	local result = {}
	if not dan then
		return result
	end
	local joken = dan.joken
	if joken.shurui == "TaiTochaku" then
		return nokoriTaiListOf(state, dan)
	end
	if
		(joken.shurui == "JoninGekiha" or joken.shurui == "Seiatsu")
		and joken.jonin
		and not state.gekiha[joken.jonin]
	then
		table.insert(result, joken.jonin)
	end
	-- 誰か 1 人の段も、済むまでは全員が対象（1 人倒れたら段が済むので、残りを示す間は無い）
	for _, id in if joken.shurui == "JoninZenin" or joken.shurui == "JoninDareka" then joken.joninList or {} else {} do
		if not state.gekiha[id] then
			table.insert(result, id)
		end
	end
	local list = kazoeruListOf(joken)
	if list and atoKazu(state, joken) > 0 then
		local sumi = sumiOf(state, joken)
		for _, id in list do
			if not sumi[id] then
				table.insert(result, id)
			end
		end
	end
	return result
end

-- 上忍 id の撃破の知らせを、部隊の全滅を待たずにその場で出すか（#202）。今の番の段が gekihaSugu で、id がその段の
-- まだ倒していない対象の上忍のときだけ（撃破を覚える okiru の前に呼ぶ）
function Dankai.gekihaSuguOf(state: State, id: string): boolean
	local dan = Dankai.imaOf(state)
	if not dan or dan.gekihaSugu ~= true or state.gekiha[id] then
		return false
	end
	local joken = dan.joken
	return joken.jonin == id or (joken.joninList ~= nil and table.find(joken.joninList, id) ~= nil)
end

-- 今の番の段の、目標の指示で示す対象（戦場の光とミニマップの丸い強調を出す上忍か拠点の ID。表の順）。撃破と制圧の段はまだ済んで
-- いない対象（nokoriOf）、到達の段はたどり着く拠点。攻城兵器の段は、まだ働いていない兵器の手前の拠点（#244。画面は
-- 上忍と拠点の ID しか場所を引けないので、兵器を置く戦線の拠点で示す。同じ拠点は 1 回）。耐える段（#405）は、条件の欄
-- kyoten の拠点（将のいる場所。省いていれば空）。隊の到着の段（#657）は、条件の欄 shimesu の拠点（省いていれば着く拠点）。
-- 火をつける段（#702）は、まだ火のついていない所の全部（画面は HiTsuke.FOLDER の表から場所を引く）。
-- 全部済んだ後は空
function Dankai.taishoListOf(state: State): { string }
	local dan = Dankai.imaOf(state)
	if dan and dan.joken.shurui == "TaiTochaku" then
		local shimesu = dan.joken.shimesu or dan.joken.kyoten
		return if shimesu then { shimesu } else {}
	end
	if dan and (dan.joken.shurui == "Totatsu" or dan.joken.shurui == "Taeru") then
		return if dan.joken.kyoten then { dan.joken.kyoten } else {}
	end
	if dan and dan.joken.shurui == "HeikiZenin" then
		local result: { string } = {}
		for _, id in Dankai.nokoriOf(state) do
			local teigi = Heiki.get(state.stageId, id)
			if teigi and not table.find(result, teigi.kyoten) then
				table.insert(result, teigi.kyoten)
			end
		end
		return result
	end
	return Dankai.nokoriOf(state)
end

-- 拠点 kyoten を制圧したのを覚えた直後に、今の段の目標の指示をもう 1 回出して残りの拠点を示し直すか。hajimete は
-- Dankai.seiatsu の返り値（この出撃で初めて覚えたか）。今の番が制圧の段で、その段の拠点で、初めてで、まだ残りがあるときだけ
-- （数の欄のある段は、数が足りたら残りは無い。撃破する将もいる段は、将が残っていれば残りがある。nokoriOf）
function Dankai.shimeshiNaosuOf(state: State, kyoten: string, hajimete: boolean): boolean
	local dan = Dankai.imaOf(state)
	if not hajimete or not dan or dan.joken.shurui ~= "Seiatsu" then
		return false
	end
	if not table.find(dan.joken.kyotenList or {}, kyoten) then
		return false
	end
	return #Dankai.nokoriOf(state) > 0
end

-- 対象の並び list を、Attribute（TAISHO_ATTRIBUTE）に書く文字列にする（「,」でつなぐ。無ければ空の文字列）
function Dankai.taishoText(list: { string }): string
	return table.concat(list, ",")
end

-- Attribute の値 value から、対象の集合を読む。文字列でなければ空
function Dankai.taishoOfText(value: unknown): { [string]: boolean }
	local result: { [string]: boolean } = {}
	if type(value) == "string" then
		for id in string.gmatch(value, "[^,]+") do
			result[id] = true
		end
	end
	return result
end

-- 今の番の段が到達の段なら、調べる拠点 ID。ほかは nil
function Dankai.totatsuOf(state: State): string?
	local dan = Dankai.imaOf(state)
	if dan and dan.joken.shurui == "Totatsu" then
		return dan.joken.kyoten
	end
	return nil
end

-- 到達の条件 joken の拠点の中心が center の時の、たどり着く所（欄 zure だけずらす。#668）。欄が無ければ中心のまま
function Dankai.totatsuTenOf(joken: Joken, center: { x: number, z: number }): { x: number, z: number }
	local zure = joken.zure
	return if zure then { x = center.x + zure.x, z = center.z + zure.z } else center
end

local function sundaKa(state: State, dan: Dan, totatsu: boolean): boolean
	local joken = dan.joken
	if joken.shurui == "JoninGekiha" then
		return joken.jonin ~= nil and state.gekiha[joken.jonin] == true
	elseif joken.shurui == "JoninZenin" then
		local list = joken.joninList or {}
		for _, id in list do
			if not state.gekiha[id] then
				return false
			end
		end
		return #list > 0
	elseif joken.shurui == "JoninDareka" then
		for _, id in joken.joninList or {} do
			if state.gekiha[id] then
				return true
			end
		end
		return false
	elseif joken.shurui == "TaiTochaku" then
		return #(joken.gundanList or {}) > 0 and #nokoriTaiListOf(state, dan) == 0
	end
	local list = kazoeruListOf(joken)
	if list then
		-- 将の欄 jonin のある制圧の段（#682）は、将の撃破もそろってから済む
		return #list > 0 and atoKazu(state, joken) == 0 and (joken.jonin == nil or state.gekiha[joken.jonin] == true)
	end
	return totatsu
end

-- 段 danId が、もう済んでいるか、番が来ればすぐ済むか（#477。見返りの一言を送るかの判断）。番を過ぎた段と、番の前に条件を
-- 満たした段（先に落としていた拠点など。窓口の tobasu は 1 段ずつ進めるので、番の段がまだ進んでいないことがある）が true。
-- 到達と耐える段は番の間しか済まないので、番を過ぎるまで false。無い段は false
function Dankai.sudeniOf(state: State, danId: string): boolean
	for bango, dan in definitions[state.stageId].dan do
		if dan.id == danId then
			if bango < state.ima then
				return true
			end
			return dan.joken.shurui ~= "Taeru" and sundaKa(state, dan, false)
		end
	end
	return false
end

-- 耐える段の条件 joken の攻めて来る将を倒し切ったか（欄 joninList の全員を撃破し、欄 nokoriList の誰も戦場に立っていない）。
-- 欄の無い段は false。段の番が来たのと同じ評価では、この段で出る将がまだ戦場に出ていないので、joninList は「今いない」でなく
-- 撃破の記録で見る
local function taoshikittaKa(state: State, joken: Joken, tatteiru: ((jonin: string) -> boolean)?): boolean
	local list = joken.joninList or {}
	for _, id in list do
		if not state.gekiha[id] then
			return false
		end
	end
	for _, id in joken.nokoriList or {} do
		if tatteiru and tatteiru(id) then
			return false
		end
	end
	return #list > 0
end

-- 済んだ段を進める。totatsu は、今の番が到達の段のときに、出撃メンバーの誰かが半径の中にいるか（totatsuOf の拠点で
-- 呼ぶ側が調べる。到達の段でなければ false でよい）。1回の呼び出しで到達を使うのは、呼んだときの番の段だけ
-- （続けて番の来た到達の段を、前の段の位置のまま済ませない）。
-- 済む時に窮地を起こす段（段の欄 kyuchiOkosu。#343）が済んだら、その ID を kyuchiOkosu に並べて返す（発動させるのは呼ぶ側。
-- 段は待たない）。
-- now は今の時刻（秒。サーバーの時計）。渡すと、制限時間のある段（段の欄 seigenByo。#399）の秒を数える: 番が来た時刻を
-- 覚え、条件を満たせないまま seigenByo 秒が過ぎた段は、時間切れで進める（sunda と shippai の両方に並べる。窮地は起こさない）。
-- 渡さない呼び出しは時間を見ない（番の時刻も覚えない）
-- 耐える段（Taeru。#405）は、番の間に将が倒れていたら失敗で進め（sunda と shippai の両方）、倒れないまま条件の byo 秒が
-- 過ぎたら済む。
-- taoreteiru は、将（キャラクター ID）が今、倒れているかを返す関数（呼ぶ側が戦場の将から引く。#405 の PM判断 2026-12-08
-- 09:10）。渡すと、耐える段の番で守る将が今倒れていれば、その評価で失敗として進める（番が来た時にもう倒れていた将。
-- 番が来たのと同じ呼び出しでも。秒を待たない）。渡さない呼び出しは、今までどおり番の間の撃破（okiru）だけを見る
-- tatteiru は、将が今、戦場に立っているかを返す関数（耐える段の欄 nokoriList の将を見る。まだ出ていない将は false）。渡さなければ
-- 立っていないと見る
function Dankai.susumu(
	state: State,
	totatsu: boolean,
	now: number?,
	taoreteiru: ((jonin: string) -> boolean)?,
	tatteiru: ((jonin: string) -> boolean)?
): Kekka
	local teigi = definitions[state.stageId]
	local sunda = {}
	local kyuchiOkosu = {}
	local shippai = {}
	local hajime = state.ima
	if now and state.banAt == nil then
		state.banAt = now
	end
	while state.ima <= #teigi.dan do
		local dan = teigi.dan[state.ima]
		local jikanGire = false
		if dan.joken.shurui == "Taeru" then
			-- 耐える段（#405）: 番の間に将が倒れていたら失敗で進め、倒れないまま秒が過ぎたら済む。時刻を渡さない呼び出しは
			-- 秒を見ない（倒れた時だけ進む）。番が来た時に将がもう倒れていれば（taoreteiru）、その時に失敗で進める
			local byo, banAt = dan.joken.byo, state.banAt
			local mamoru = dan.joken.jonin
			if state.taoreta[dan.id] then
				jikanGire = true
			elseif taoreteiru and mamoru and taoreteiru(mamoru) then
				state.taoreta[dan.id] = true
				jikanGire = true
			elseif
				not (byo and now and banAt and now - banAt >= byo) and not taoshikittaKa(state, dan.joken, tatteiru)
			then
				break
			end
		elseif
			not sundaKa(
				state,
				dan,
				totatsu and state.ima == hajime and not Dankai.totatsuMachiKa(dan.joken, state.banAt, now)
			)
		then
			local seigenByo, banAt = dan.seigenByo, state.banAt
			if seigenByo and now and banAt then
				jikanGire = now - banAt >= seigenByo
			end
			if not jikanGire then
				break
			end
		end
		table.insert(sunda, dan.id)
		if jikanGire then
			state.shippai[dan.id] = true
			table.insert(shippai, dan.id)
		elseif dan.kyuchiOkosu then
			table.insert(kyuchiOkosu, dan.id)
		end
		state.ima += 1
		-- 次の段の番は今から数える
		state.banAt = now
	end
	local ima = teigi.dan[state.ima]
	local tsugi: Dan? = nil
	if ima and not state.dashita[ima.id] then
		state.dashita[ima.id] = true
		tsugi = ima
	end
	return {
		sunda = sunda,
		tsugi = tsugi,
		owari = state.ima > #teigi.dan,
		kyuchiOkosu = kyuchiOkosu,
		shippai = shippai,
	}
end

-- 今、持ち場に留める将（#447）。今の番が、留める欄（条件の tomeru）のある耐える段で、まだ失敗が決まっていない間だけ、
-- 留める将・持ち場の拠点・半径を返す。欄の無い段・番の前と後（段が進んだ・全部済んだ）・将か拠点の無い行は nil
-- （留めない = 今までどおり）
function Dankai.tomeruOf(state: State): Tomeru?
	local dan = Dankai.imaOf(state)
	if not dan or dan.joken.shurui ~= "Taeru" or state.taoreta[dan.id] then
		return nil
	end
	local joken = dan.joken
	local tomeru = joken.tomeru
	if not tomeru or not joken.jonin or not joken.kyoten or not (tomeru.hankei > 0) then
		return nil
	end
	return { jonin = joken.jonin, kyoten = joken.kyoten, hankei = tomeru.hankei }
end

-- 段 danId が失敗で進んだか（#399 の時間切れ・#405 の耐える段の将が倒れた。条件を満たして済んだ段・まだ番の済んでいない
-- 段は false）
function Dankai.shippaiKa(state: State, danId: string): boolean
	return state.shippai[danId] == true
end

-- 段 dan が失敗しうる段か（#405。制限時間のある段か、守る将のいる耐える段。将を省いた耐える段は秒だけで済む。#667）
function Dankai.shippaiSuruKa(dan: Dan): boolean
	return dan.seigenByo ~= nil or (dan.joken.shurui == "Taeru" and dan.joken.jonin ~= nil)
end

-- 段 dan の番の間、目標の行の右に残りを出す秒。制限時間のある段（#473）はその秒、欄 nokoriByo のある耐える段（#667）は耐える秒。
-- に欄 nokoriTasu を足した秒（#679）。ほかの段は nil
function Dankai.gyoByoOf(dan: Dan?): number?
	if not dan then
		return nil
	end
	if dan.seigenByo then
		return dan.seigenByo
	end
	if dan.nokoriByo and dan.joken.shurui == "Taeru" and dan.joken.byo then
		return dan.joken.byo + (dan.nokoriTasu or 0)
	end
	return nil
end

-- 段 danId の番号（1 から）。無ければ nil
local function danBangoOf(stageId: string, danId: string): number?
	local teigi = definitions[stageId]
	for index, dan in if teigi then teigi.dan else {} do
		if dan.id == danId then
			return index
		end
	end
	return nil
end

-- 失敗しうる段 danId の済み方（#405）。まだ済んでいない段・失敗しない段・無い段は nil
function Dankai.kekkaOf(state: State, danId: string): SakuKekka?
	local bango = danBangoOf(state.stageId, danId)
	if not bango or bango >= state.ima then
		return nil
	end
	local dan = definitions[state.stageId].dan[bango]
	if not Dankai.shippaiSuruKa(dan) then
		return nil
	end
	return if state.shippai[danId] then "Shippai" else "Seiko"
end

-- 効果 koka を今起こすか（#405。効果の欄 moshi）。欄が無ければ起こす。欄があれば、その段が済んでいて、済み方が欄の
-- shippai と同じ時だけ（失敗しない段を指した欄は、成功として見る）。段が済んだ後（state.ima を進めた後）に呼ぶ
function Dankai.kokaOkoruKa(state: State, koka: Koka): boolean
	local moshi = koka.moshi
	if not moshi then
		return true
	end
	local bango = danBangoOf(state.stageId, moshi.dan)
	if not bango or bango >= state.ima then
		return false
	end
	return (state.shippai[moshi.dan] == true) == moshi.shippai
end

-- サーバー（DankaiService）が、済んだ策の済み方を workspace に書く Attribute（#405。sakuTextOf の文字列。無いステージは空）
Dankai.SAKU_ATTRIBUTE = "DankaiSaku"

-- 済んだ策（失敗しうる段）の済み方を、段の順に「段 ID:Seiko」「段 ID:Shippai」を「,」でつないだ文字列にする（#405。無ければ空）
function Dankai.sakuTextOf(state: State): string
	local kumi: { string } = {}
	for _, dan in definitions[state.stageId].dan do
		local kekka = Dankai.kekkaOf(state, dan.id)
		if kekka then
			table.insert(kumi, `{dan.id}:{kekka}`)
		end
	end
	return table.concat(kumi, ",")
end

-- sakuTextOf の文字列から、段 ID → 済み方を読む。文字列でなければ空
function Dankai.sakuOfText(value: unknown): { [string]: SakuKekka }
	local result: { [string]: SakuKekka } = {}
	if type(value) == "string" then
		for id, kekka in string.gmatch(value, "([^,:]+):([^,:]+)") do
			if kekka == "Seiko" or kekka == "Shippai" then
				result[id] = kekka
			end
		end
	end
	return result
end

-- 今の番の段の、時間で進むまでの秒（制限時間のある段の seigenByo。耐える段の byo。#405）。どちらでもなければ nil
local function imaByoOf(state: State): number?
	local dan = definitions[state.stageId].dan[state.ima]
	if not dan then
		return nil
	end
	if dan.joken.shurui == "Taeru" then
		return dan.joken.byo
	end
	-- 隊の到着の段の保険の秒（#657）。制限時間もあれば、先に来る方
	local hoken = if dan.joken.shurui == "TaiTochaku" then dan.joken.byo else nil
	if hoken and dan.seigenByo then
		return math.min(hoken, dan.seigenByo)
	end
	return hoken or dan.seigenByo
end

-- 今の番の段の制限時間の残り（秒。0 以上。#399）。耐える段（#405）は、済むまでの残り。どちらでもない段・全部済んだ後・
-- 番の時刻をまだ覚えていない間は nil
function Dankai.nokoriByoOf(state: State, now: number): number?
	local byo = imaByoOf(state)
	local banAt = state.banAt
	if not byo or not banAt then
		return nil
	end
	local nokori = byo - (now - banAt)
	return if nokori > 0 then nokori else 0
end

-- 今の番の段の制限時間（耐える段は済むまで）の残りを nokori 秒にする（窓口の確認用。#405。番の時刻をずらす。0 以上）。
-- 時間で進まない段・全部済んだ後は何もせず false
function Dankai.setNokoriByo(state: State, now: number, nokori: number): boolean
	local byo = imaByoOf(state)
	if not byo then
		return false
	end
	state.banAt = now - (byo - math.max(nokori, 0))
	return true
end

-- 戦場を止めていた byo 秒だけ、今の番の段の番の時刻を後ろへずらす（#680。見せ場の間、段の秒を進めない）。番の時刻をまだ覚えて
-- いなければ何もせず false
function Dankai.zurasu(state: State, byo: number): boolean
	local banAt = state.banAt
	if not banAt then
		return false
	end
	state.banAt = banAt + byo
	return true
end

-- 今の番の段を、条件を満たしたことにして 1 つだけ進める（窓口の確認用。撃破と制圧の記録は書き換えない）。
-- 続く段は調べない（次の評価で、済んでいれば進む）。済む時に窮地を起こす段（#343）を飛ばしても、窮地は起こさない。
-- shippai が true なら、失敗しうる段（#405。shippaiSuruKa）を失敗として進める（ほかの段は今までどおり済んだことにする）
function Dankai.tobasu(state: State, shippai: boolean?): Kekka
	local teigi = definitions[state.stageId]
	local sunda = {}
	local shippaiList = {}
	local dan = teigi.dan[state.ima]
	if dan then
		table.insert(sunda, dan.id)
		if shippai and Dankai.shippaiSuruKa(dan) then
			state.shippai[dan.id] = true
			table.insert(shippaiList, dan.id)
		end
		state.ima += 1
		-- 次の段の番の時刻は、次の評価（susumu）で覚え直す（#399 の制限時間）
		state.banAt = nil
	end
	local ima = teigi.dan[state.ima]
	local tsugi: Dan? = nil
	if ima and not state.dashita[ima.id] then
		state.dashita[ima.id] = true
		tsugi = ima
	end
	return { sunda = sunda, tsugi = tsugi, owari = state.ima > #teigi.dan, kyuchiOkosu = {}, shippai = shippaiList }
end

-- 到達の条件 joken で、着いてもまだ数えない秒（matsuByo）の間か。banAt は番が来た時刻。時刻の無い呼び出しは待たない
function Dankai.totatsuMachiKa(joken: Joken, banAt: number?, now: number?): boolean
	local matsu = joken.matsuByo
	return matsu ~= nil and now ~= nil and banAt ~= nil and now - banAt < matsu
end

-- 点 (x, z) が、到達の段のたどり着く所 (cx, cz) から TotatsuHankei 以内か（縁を含む）
function Dankai.totatsuNai(x: number, z: number, cx: number, cz: number): boolean
	local hankei = Config.Dankai.TotatsuHankei
	local dx, dz = x - cx, z - cz
	return dx * dx + dz * dz <= hankei * hankei
end

-- 表の誤りを日本語の文で返す。jonin は stageId から引く、配置の上忍のキャラクター ID の集合、kyoten は拠点 ID の集合、
-- serifu は目標の指示の文があるか、victory は勝ちの理由か、monOf は門 ID の集合、machiOf は待っている部隊の ID から引く
-- 率いる上忍（上忍のいない部隊は空の文字列）、character はキャラクターの定義があるか、shuryoOf は stageId から引く
-- 敵軍の首領のキャラクター ID（首領のいないステージは nil。省くと、どのステージも首領なしとして見る）。
-- 敵軍の首領は、上忍の撃破の条件の対象にだけ書ける（効果の消す上忍・撃破を知らせる上忍は、配置の部隊の上忍だけ）。
-- mochikomiOf は stageId から引く、上忍のキャラクター ID → 持ち込む秘計 ID（Haichi.mochikomiOf。省くと、効果 HikeiTsukau の
-- 秘計が持ち込みにあるかを見ない）。butaiOf は stageId から引く、配置の部隊の ID の集合（省くと、効果 HeisuSongai の部隊を
-- 配置と照らさない。#405）。tobidoguOf は stageId から引く、配置の飛び道具の欄（tobidogu）のある部隊の ID の集合（省くと、
-- 効果 TobidoguKarauchi の部隊を配置と照らさない。#405）。mikataShuryoOf は stageId から引く、味方軍の首領（効果 JoninKaifuku に
-- だけ書ける。省くと、首領は配置の部隊の上忍に無いので弾く。#673）
function Dankai.check(
	joninOf: (stageId: string) -> { [string]: boolean }?,
	kyotenOf: (stageId: string) -> { [string]: boolean }?,
	serifu: (id: string) -> boolean,
	victory: (reason: RemoteSchema.ResultReason) -> boolean,
	monOf: (stageId: string) -> { [string]: boolean },
	machiOf: (stageId: string) -> { [string]: string },
	character: (id: string) -> boolean,
	shuryoOf: ((stageId: string) -> string?)?,
	mochikomiOf: ((stageId: string) -> { [string]: { string } })?,
	mochibaOf: ((stageId: string) -> { [string]: boolean })?,
	butaiOf: ((stageId: string) -> { [string]: boolean })?,
	tobidoguOf: ((stageId: string) -> { [string]: boolean })?,
	mikataShuryoOf: ((stageId: string) -> string?)?
): { string }
	local problems = {}
	local mokuhyoIds: { [string]: string } = {}
	local stageIds = {}
	for stageId in definitions do
		table.insert(stageIds, stageId)
	end
	table.sort(stageIds)
	for _, stageId in stageIds do
		local teigi = definitions[stageId]
		local jonin = joninOf(stageId)
		local kyoten = kyotenOf(stageId)
		if not jonin or not kyoten then
			table.insert(problems, `{stageId} の配置の構成が無い`)
			continue
		end
		if #teigi.dan == 0 then
			table.insert(problems, `{stageId} の段が無い`)
		end
		if not victory(teigi.shori) then
			table.insert(problems, `{stageId} の勝ちの理由 {teigi.shori} は勝ちの理由でない`)
		end
		local mon = monOf(stageId)
		local machi = machiOf(stageId)
		local shuryo = if shuryoOf then shuryoOf(stageId) else nil
		local mikataShuryo = if mikataShuryoOf then mikataShuryoOf(stageId) else nil
		local mochikomi = if mochikomiOf then mochikomiOf(stageId) else nil
		-- 配置の持ち場で待つ部隊（Haichi.luau の mochiba。#367）。渡さなければ、効果 Ugokidasu の部隊を配置と照らさない
		local mochiba = if mochibaOf then mochibaOf(stageId) else nil
		-- 部隊 ID → 動き出させる段
		local ugokasu: { [string]: string } = {}
		-- 上忍の撃破の条件の対象にできる将か（配置の部隊の上忍か、敵軍の首領）
		local function taishoKa(id: string): boolean
			return jonin[id] == true or (shuryo ~= nil and id == shuryo)
		end
		-- 上忍 ID → 撃破の段、部隊 ID → 出す段
		local joninDan: { [string]: string } = {}
		local dasu: { [string]: string } = {}
		local ids: { [string]: boolean } = {}
		-- 配置の部隊（渡さなければ、効果 HeisuSongai の部隊を配置と照らさない）
		local butaiIds = if butaiOf then butaiOf(stageId) else nil
		-- 配置の飛び道具の欄のある部隊（渡さなければ、効果 TobidoguKarauchi の部隊を配置と照らさない）
		local tobidoguIds = if tobidoguOf then tobidoguOf(stageId) else nil
		-- 失敗しうる段（#405。効果の条件 moshi が指せる段。前の段と同じ段だけ指せるので、表の順に足す）
		local shippaiDan: { [string]: boolean } = {}
		-- 段の条件に書いた火をつける所（#702）
		local hiTsukau: { [string]: boolean } = {}
		for _, dan in teigi.dan do
			if ids[dan.id] then
				table.insert(problems, `{stageId} の段 {dan.id} が2つある`)
			end
			ids[dan.id] = true
			if Dankai.shippaiSuruKa(dan) then
				shippaiDan[dan.id] = true
			end
			if mokuhyoIds[dan.mokuhyo] then
				table.insert(problems, `目標の指示 {dan.mokuhyo} が2つの段にある`)
			end
			mokuhyoIds[dan.mokuhyo] = dan.id
			if not serifu(dan.mokuhyo) then
				table.insert(problems, `{stageId} の段 {dan.id} の目標の指示 {dan.mokuhyo} の文が無い`)
			end
			local joken = dan.joken
			-- 数の欄（#246・#547）は、制圧と攻城兵器の条件にだけ書ける。1 以上で並びの数以下の整数。省けば全部
			local kazu = joken.kazu
			local kazoeru = kazoeruListOf(joken)
			if kazu ~= nil and not kazoeru then
				table.insert(
					problems,
					`{stageId} の段 {dan.id} の数の欄は、制圧と攻城兵器と火をつける条件にだけ書く`
				)
			elseif
				kazu ~= nil
				and kazoeru
				and (type(kazu) ~= "number" or kazu < 1 or kazu > #kazoeru or kazu % 1 ~= 0)
			then
				table.insert(
					problems,
					`{stageId} の段 {dan.id} の数 {tostring(kazu)} は、1 以上で並びの数 {#kazoeru} 以下の整数でない`
				)
			end
			if dan.seigenByo ~= nil and not (dan.seigenByo > 0) then
				table.insert(
					problems,
					`{stageId} の段 {dan.id} の制限時間（seigenByo）は 0 より大きい数にする`
				)
			end
			if joken.heikiList ~= nil and joken.shurui ~= "HeikiZenin" then
				table.insert(
					problems,
					`{stageId} の段 {dan.id} の兵器の欄は、攻城兵器の条件にだけ書く`
				)
			end
			if joken.hiList ~= nil and joken.shurui ~= "HiTsuke" then
				table.insert(
					problems,
					`{stageId} の段 {dan.id} の火をつける所の欄は、火をつける条件にだけ書く`
				)
			end
			if joken.shurui == "JoninGekiha" then
				if not joken.jonin or not taishoKa(joken.jonin) then
					table.insert(
						problems,
						`{stageId} の段 {dan.id} の上忍 {tostring(joken.jonin)} が配置の部隊の上忍にも敵軍の首領にも無い`
					)
				elseif joninDan[joken.jonin] then
					table.insert(
						problems,
						`{stageId} の上忍 {joken.jonin} が段 {joninDan[joken.jonin]} と {dan.id} にある`
					)
				else
					joninDan[joken.jonin] = dan.id
				end
			elseif joken.shurui == "Totatsu" then
				if not joken.kyoten or not kyoten[joken.kyoten] then
					table.insert(
						problems,
						`{stageId} の段 {dan.id} の拠点 {tostring(joken.kyoten)} が配置に無い`
					)
				end
			elseif joken.shurui == "JoninZenin" or joken.shurui == "JoninDareka" then
				if not joken.joninList or #joken.joninList == 0 then
					table.insert(problems, `{stageId} の段 {dan.id} の上忍が無い`)
				end
				for _, id in joken.joninList or {} do
					if not taishoKa(id) then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の上忍 {id} が配置の部隊の上忍にも敵軍の首領にも無い`
						)
					end
					if joninDan[id] then
						table.insert(problems, `{stageId} の上忍 {id} が段 {joninDan[id]} と {dan.id} にある`)
					end
					joninDan[id] = dan.id
				end
			elseif joken.shurui == "Seiatsu" then
				if not joken.kyotenList or #joken.kyotenList == 0 then
					table.insert(problems, `{stageId} の段 {dan.id} の拠点が無い`)
				end
				for _, id in joken.kyotenList or {} do
					if not kyoten[id] then
						table.insert(problems, `{stageId} の段 {dan.id} の拠点 {id} が配置に無い`)
					end
				end
				-- 一緒に撃破する将（#682）
				local sho = joken.jonin
				if sho ~= nil and not taishoKa(sho) then
					table.insert(
						problems,
						`{stageId} の段 {dan.id} の上忍 {sho} が配置の部隊の上忍にも敵軍の首領にも無い`
					)
				elseif sho ~= nil and joninDan[sho] then
					table.insert(problems, `{stageId} の上忍 {sho} が段 {joninDan[sho]} と {dan.id} にある`)
				elseif sho ~= nil then
					joninDan[sho] = dan.id
				end
			elseif joken.shurui == "HeikiZenin" then
				-- 攻城兵器（#244）は、そのステージの表（Heiki.luau）にあり、兵器の出る段がこの段
				if not joken.heikiList or #joken.heikiList == 0 then
					table.insert(problems, `{stageId} の段 {dan.id} の兵器が無い`)
				end
				local heikiIds: { [string]: boolean } = {}
				for _, id in joken.heikiList or {} do
					local heiki = Heiki.get(stageId, id)
					if heikiIds[id] then
						table.insert(problems, `{stageId} の段 {dan.id} の兵器 {id} が2つある`)
					elseif not heiki then
						table.insert(problems, `{stageId} の段 {dan.id} の兵器 {id} が兵器の表に無い`)
					elseif heiki.dan ~= dan.id then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の兵器 {id} の出る段 {heiki.dan} が、この段でない`
						)
					end
					heikiIds[id] = true
				end
			elseif joken.shurui == "HiTsuke" then
				local hiList = joken.hiList or {}
				if #hiList == 0 then
					table.insert(problems, `{stageId} の段 {dan.id} の火をつける所の並びが空`)
				end
				local hiIds: { [string]: boolean } = {}
				for _, id in hiList do
					if hiIds[id] then
						table.insert(problems, `{stageId} の段 {dan.id} の火をつける所 {id} が2つある`)
					elseif not HiTsuke.get(stageId, id) then
						table.insert(problems, `{stageId} の段 {dan.id} の火をつける所 {id} が表に無い`)
					end
					hiIds[id] = true
					hiTsukau[id] = true
				end
				for _, id in joken.joninList or {} do
					if not jonin[id] then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の火をつける所を守る将 {id} が配置の部隊の上忍に無い`
						)
					end
				end
			elseif joken.shurui == "Taeru" then
				-- 耐える段（#405）: 将は配置の部隊の上忍、秒は 0 より大きい数。制限時間とは両方書かない（秒が済む条件）
				if joken.jonin ~= nil and not jonin[joken.jonin] then
					table.insert(
						problems,
						`{stageId} の段 {dan.id} の耐える将 {tostring(joken.jonin)} が配置の部隊の上忍に無い`
					)
				end
				if type(joken.byo) ~= "number" or not (joken.byo > 0) then
					table.insert(
						problems,
						`{stageId} の段 {dan.id} の耐える秒（byo）は 0 より大きい数にする`
					)
				end
				if joken.kyoten ~= nil and not kyoten[joken.kyoten] then
					table.insert(problems, `{stageId} の段 {dan.id} の拠点 {joken.kyoten} が配置に無い`)
				end
				-- 倒し切ったら済む将の欄: どちらも配置の部隊の上忍
				for _, list in { joken.joninList or {}, joken.nokoriList or {} } do
					for _, id in list do
						if not jonin[id] then
							table.insert(
								problems,
								`{stageId} の段 {dan.id} の攻めて来る将 {id} が配置の部隊の上忍に無い`
							)
						end
					end
				end
				if dan.seigenByo ~= nil then
					table.insert(
						problems,
						`{stageId} の段 {dan.id} の制限時間（seigenByo）は、耐える段には書かない`
					)
				end
				-- 番の間だけ守る将を留める欄（#447）: 半径は 0 より大きい数。持ち場は条件の拠点なので、拠点も書く
				local tomeru = joken.tomeru
				if tomeru ~= nil then
					if type(tomeru) ~= "table" or type(tomeru.hankei) ~= "number" or not (tomeru.hankei > 0) then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の留める半径（tomeru.hankei）は 0 より大きい数にする`
						)
					end
					if joken.kyoten == nil or joken.jonin == nil then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の留める欄（tomeru）は、守る将（jonin）と持ち場の拠点（kyoten）と一緒に書く`
						)
					end
				end
			elseif joken.shurui == "TaiTochaku" then
				-- 隊の到着の段（#657）: 隊は配置の部隊、着く拠点と示す拠点は配置の拠点、保険の秒は 0 より大きい数
				if not joken.gundanList or #joken.gundanList == 0 then
					table.insert(problems, `{stageId} の段 {dan.id} の着く隊が無い`)
				end
				for _, id in joken.gundanList or {} do
					if butaiIds and not butaiIds[id] then
						table.insert(problems, `{stageId} の段 {dan.id} の着く隊 {id} が配置に無い`)
					end
				end
				if not joken.kyoten or not kyoten[joken.kyoten] then
					table.insert(
						problems,
						`{stageId} の段 {dan.id} の拠点 {tostring(joken.kyoten)} が配置に無い`
					)
				end
				if joken.shimesu ~= nil and not kyoten[joken.shimesu] then
					table.insert(
						problems,
						`{stageId} の段 {dan.id} の示す拠点 {joken.shimesu} が配置に無い`
					)
				end
				if joken.byo ~= nil and not (joken.byo > 0) then
					table.insert(problems, `{stageId} の段 {dan.id} の秒（byo）は 0 より大きい数にする`)
				end
			else
				table.insert(problems, `{stageId} の段 {dan.id} の条件 {tostring(joken.shurui)} は無い`)
			end
			if joken.nokoriList ~= nil and (joken.shurui ~= "Taeru" or #(joken.joninList or {}) == 0) then
				table.insert(
					problems,
					`{stageId} の段 {dan.id} の残る将の欄（nokoriList）は、耐える条件に joninList と一緒に書く`
				)
			end
			if joken.byo ~= nil and joken.shurui ~= "Taeru" and joken.shurui ~= "TaiTochaku" then
				table.insert(
					problems,
					`{stageId} の段 {dan.id} の秒の欄（byo）は、耐える条件と隊の到着の条件にだけ書く`
				)
			end
			if (joken.gundanList ~= nil or joken.shimesu ~= nil) and joken.shurui ~= "TaiTochaku" then
				table.insert(
					problems,
					`{stageId} の段 {dan.id} の隊の欄（gundanList・shimesu）は、隊の到着の条件にだけ書く`
				)
			end
			local matsu = joken.matsuByo
			if matsu ~= nil and (joken.shurui ~= "Totatsu" or not (matsu > 0)) then
				table.insert(
					problems,
					`{stageId} の段 {dan.id} の待つ秒（matsuByo）は、到達の条件にだけ、0 より大きい数で書く`
				)
			end
			if joken.tomeru ~= nil and joken.shurui ~= "Taeru" then
				table.insert(
					problems,
					`{stageId} の段 {dan.id} の留める欄（tomeru）は、耐える条件にだけ書く`
				)
			end
			if joken.zure ~= nil and joken.shurui ~= "Totatsu" then
				table.insert(
					problems,
					`{stageId} の段 {dan.id} のずれ（zure）は、到達の条件にだけ書く`
				)
			end
			if dan.nokoriByo and joken.shurui ~= "Taeru" then
				table.insert(
					problems,
					`{stageId} の段 {dan.id} の残りの秒（nokoriByo）は、耐える条件にだけ書く`
				)
			end
			if dan.nokoriTasu ~= nil and (not dan.nokoriByo or dan.nokoriTasu < 0) then
				table.insert(
					problems,
					`{stageId} の段 {dan.id} の足す秒（nokoriTasu）は、nokoriByo と一緒に 0 以上で書く`
				)
			end
			if dan.saishutsugeki ~= nil and not kyoten[dan.saishutsugeki] then
				table.insert(
					problems,
					`{stageId} の段 {dan.id} の再出撃の拠点 {dan.saishutsugeki} が配置に無い`
				)
			end
			for _, id in dan.mamoruKyoten or {} do
				if not kyoten[id] then
					table.insert(problems, `{stageId} の段 {dan.id} の耐久を守る拠点 {id} が配置に無い`)
				end
			end
			-- 量の名前（#405）が Config.Dankai.Ryo のそのステージの行にあり、0 より大きい数か
			local function ryoKensa(nani: string, name: string?, hitsuyo: boolean)
				if name == nil then
					if hitsuyo then
						table.insert(problems, `{stageId} の段 {dan.id} の{nani}の量の名前が無い`)
					end
					return
				end
				local ryo = Dankai.ryoOf(stageId, name)
				if type(ryo) ~= "number" or not (ryo > 0) then
					table.insert(
						problems,
						`{stageId} の段 {dan.id} の{nani}の量 {name} が Config.Dankai.Ryo の {stageId} に無い`
					)
				end
			end
			for _, koka in dan.koka or {} do
				if koka.hashiru and koka.shurui ~= "TaiIdo" then
					table.insert(
						problems,
						`{stageId} の段 {dan.id} の将の歩く速さで進む欄（hashiru）は、隊を向かわせる効果にだけ書く`
					)
				end
				if koka.torikiru and (koka.shurui ~= "TaiIdo" or #(koka.sensen or {}) == 0) then
					table.insert(
						problems,
						`{stageId} の段 {dan.id} の並びを取り切る欄（torikiru）は、隊を向かわせる効果に、戦線（sensen）と一緒に書く`
					)
				end
				if koka.chokko and koka.shurui ~= "ShuryoIdo" then
					table.insert(
						problems,
						`{stageId} の段 {dan.id} の途中で戦わない欄（chokko）は、首領を進める効果にだけ書く`
					)
				end
				if koka.miseba and koka.shurui ~= "HashiOchi" then
					table.insert(
						problems,
						`{stageId} の段 {dan.id} の見せ場（miseba）は、橋を落とす効果にだけ書く`
					)
				end
				local moshi = koka.moshi
				if moshi then
					if not shippaiDan[moshi.dan] then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の効果 {tostring(koka.shurui)} の条件の段 {tostring(
								moshi.dan
							)} は、`
								.. `同じ段か前の段の、失敗しうる段（制限時間・耐える）でない`
						)
					end
					if type(moshi.shippai) ~= "boolean" then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の効果 {tostring(koka.shurui)} の条件の shippai が無い`
						)
					end
				end
				if koka.shurui == "MonAkeru" or koka.shurui == "MonShimeru" then
					if not koka.mon or not mon[koka.mon] then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の門 {tostring(koka.mon)} が配置に無い`
						)
					end
				elseif koka.shurui == "Shutsugen" then
					if not koka.butai or #koka.butai == 0 then
						table.insert(problems, `{stageId} の段 {dan.id} の出す部隊が無い`)
					end
					if not ((koka.okure or 0) >= 0) then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の部隊を出す遅れ（okure）は 0 以上にする`
						)
					end
					for _, id in koka.butai or {} do
						if machi[id] == nil then
							table.insert(
								problems,
								`{stageId} の段 {dan.id} の出す部隊 {id} は配置の待つ部隊に無い`
							)
						elseif dasu[id] then
							table.insert(problems, `{stageId} の部隊 {id} を段 {dasu[id]} と {dan.id} で出す`)
						end
						dasu[id] = dan.id
					end
				elseif koka.shurui == "Ugokidasu" then
					if not koka.butai or #koka.butai == 0 then
						table.insert(problems, `{stageId} の段 {dan.id} の動き出させる部隊が無い`)
					end
					for _, id in koka.butai or {} do
						if mochiba and not mochiba[id] then
							table.insert(
								problems,
								`{stageId} の段 {dan.id} の動き出させる部隊 {id} は配置の持ち場で待つ部隊に無い`
							)
						elseif ugokasu[id] then
							table.insert(
								problems,
								`{stageId} の部隊 {id} を段 {ugokasu[id]} と {dan.id} で動き出させる`
							)
						end
						ugokasu[id] = dan.id
					end
				elseif koka.shurui == "JoninKieru" or koka.shurui == "GekihaShirase" then
					local nani = if koka.shurui == "JoninKieru" then "消す上忍" else "撃破を知らせる上忍"
					if not koka.jonin or #koka.jonin == 0 then
						table.insert(problems, `{stageId} の段 {dan.id} の{nani}が無い`)
					end
					for _, id in koka.jonin or {} do
						if not jonin[id] then
							table.insert(
								problems,
								`{stageId} の段 {dan.id} の{nani} {id} が配置の部隊の上忍に無い`
							)
						end
					end
					-- 消える時の煙（#415 の side②）は JoninKieru だけの欄で、"Tojo" か省く
					local kemuri: string? = koka.kemuri
					if kemuri ~= nil and (koka.shurui ~= "JoninKieru" or kemuri ~= "Tojo") then
						table.insert(problems, `{stageId} の段 {dan.id} の煙 {kemuri} は使えない`)
					end
				elseif koka.shurui == "HikeiTsukau" then
					if not koka.jonin or #koka.jonin == 0 then
						table.insert(problems, `{stageId} の段 {dan.id} の秘計を使う上忍が無い`)
					end
					if not koka.hikei or not Hikei.get(koka.hikei) then
						table.insert(problems, `{stageId} の段 {dan.id} の秘計 {tostring(koka.hikei)} は無い`)
					end
					if koka.ichi and not kyoten[koka.ichi.kyoten] then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の秘計を使う場所の拠点 {koka.ichi.kyoten} が配置に無い`
						)
					end
					for _, id in koka.jonin or {} do
						if not jonin[id] then
							table.insert(
								problems,
								`{stageId} の段 {dan.id} の秘計を使う上忍 {id} が配置の部隊の上忍に無い`
							)
						elseif mochikomi and not table.find(mochikomi[id] or {}, koka.hikei) then
							table.insert(
								problems,
								`{stageId} の段 {dan.id} の秘計 {tostring(koka.hikei)} が {id} の持ち込みに無い`
							)
						end
					end
				elseif
					koka.shurui == "ShikiAgeru"
					or koka.shurui == "SetsudanMenjo"
					or koka.shurui == "ShikiSageru"
				then
					if koka.gun ~= "Mikatagun" and koka.gun ~= "Tekigun" then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の効果 {koka.shurui} の軍 {tostring(koka.gun)} は無い`
						)
					end
					if koka.shurui == "ShikiAgeru" and koka.ryo ~= nil then
						ryoKensa("士気", koka.ryo, true)
					elseif koka.shurui == "ShikiAgeru" and Dankai.shikiAgeOf(stageId, dan.id) == nil then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の士気の量が Config.Dankai.ShikiAge の {stageId} に無い`
						)
					end
					if koka.shurui == "ShikiSageru" then
						ryoKensa("士気", koka.ryo, true)
					end
					if koka.shurui == "SetsudanMenjo" and type(koka.on) ~= "boolean" then
						table.insert(problems, `{stageId} の段 {dan.id} の効果 SetsudanMenjo の on が無い`)
					end
				elseif koka.shurui == "Seiatsu" then
					if koka.gun == nil then
						table.insert(problems, `{stageId} の段 {dan.id} の効果 Seiatsu の軍が無い`)
					end
					if koka.kyoten == nil or (kyoten ~= nil and not kyoten[koka.kyoten]) then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の取らせる拠点 {tostring(koka.kyoten)} が配置に無い`
						)
					end
					if koka.okure ~= nil and not (koka.okure >= 0) then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の取らせる遅れ（okure）は 0 以上にする`
						)
					end
				elseif koka.shurui == "TaiIdo" then
					if not koka.butai or #koka.butai == 0 then
						table.insert(problems, `{stageId} の段 {dan.id} の向かわせる部隊が無い`)
					end
					for _, id in koka.butai or {} do
						if butaiIds and not butaiIds[id] then
							table.insert(
								problems,
								`{stageId} の段 {dan.id} の向かわせる部隊 {id} が配置に無い`
							)
						end
						-- 持ち場で待つ部隊も、向かわせたら動き出す（HoshinService.mukawaseru）
						ugokasu[id] = ugokasu[id] or dan.id
					end
					if koka.kyoten == nil or not kyoten[koka.kyoten] then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の向かわせる拠点 {tostring(koka.kyoten)} が配置に無い`
						)
					end
					if koka.okure ~= nil and not (koka.okure >= 0) then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の出発の遅れ（okure）は 0 以上にする`
						)
					end
					for _, id in koka.sensen or {} do
						if not kyoten[id] then
							table.insert(
								problems,
								`{stageId} の段 {dan.id} の向かわせた後の戦線の拠点 {id} が配置に無い`
							)
						end
					end
				elseif koka.shurui == "HashiOchi" then
					if koka.okure ~= nil and not (koka.okure >= 0) then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の橋の遅れ（okure）は 0 以上にする`
						)
					end
					if koka.kyoten ~= nil and not kyoten[koka.kyoten] then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の橋が落ちた後の拠点 {koka.kyoten} が配置に無い`
						)
					end
				elseif
					koka.shurui == "JoninKaifuku"
					or koka.shurui == "JoninHanareru"
					or koka.shurui == "FuneTsuku"
					or koka.shurui == "FuneNoru"
				then
					if #(koka.jonin or {}) == 0 then
						table.insert(problems, `{stageId} の段 {dan.id} の効果 {koka.shurui} の将が無い`)
					end
					for _, id in koka.jonin or {} do
						if not jonin[id] and not (koka.shurui == "JoninKaifuku" and id == mikataShuryo) then
							table.insert(
								problems,
								`{stageId} の段 {dan.id} の効果 {koka.shurui} の将 {id} が配置の部隊の上忍に無い`
							)
						end
					end
					local wariai = koka.wariai
					if koka.shurui == "JoninKaifuku" and not (wariai and wariai > 0 and wariai <= 1) then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の戻す体力の割合（wariai）は 0 より大きく 1 以下にする`
						)
					end
					local ichi = koka.ichi
					if (koka.shurui == "JoninHanareru" or koka.shurui == "FuneTsuku") and not ichi then
						table.insert(problems, `{stageId} の段 {dan.id} の効果 {koka.shurui} の場所が無い`)
					end
					if ichi and not kyoten[ichi.kyoten] then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の効果 {koka.shurui} の場所の拠点 {ichi.kyoten} が配置に無い`
						)
					end
				elseif koka.shurui == "ShuryoIdo" then
					if koka.gun ~= "Mikatagun" and koka.gun ~= "Tekigun" then
						table.insert(problems, `{stageId} の段 {dan.id} の首領を進める軍が無い`)
					end
					if koka.kyoten == nil or not kyoten[koka.kyoten] then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の首領を進める拠点 {tostring(koka.kyoten)} が配置に無い`
						)
					end
				elseif koka.shurui == "Hojuu" then
					if not koka.butai or #koka.butai == 0 then
						table.insert(problems, `{stageId} の段 {dan.id} の満員に戻す部隊が無い`)
					end
					for _, id in koka.butai or {} do
						if butaiIds and not butaiIds[id] then
							table.insert(
								problems,
								`{stageId} の段 {dan.id} の満員に戻す部隊 {id} が配置に無い`
							)
						end
					end
				elseif koka.shurui == "HeisuSongai" then
					if not koka.butai or #koka.butai == 0 then
						table.insert(problems, `{stageId} の段 {dan.id} の兵数を減らす部隊が無い`)
					end
					for _, id in koka.butai or {} do
						if butaiIds and not butaiIds[id] then
							table.insert(
								problems,
								`{stageId} の段 {dan.id} の兵数を減らす部隊 {id} が配置に無い`
							)
						end
					end
					ryoKensa("兵数の損害", koka.ryo, true)
					local wariai = if koka.ryo then Dankai.ryoOf(stageId, koka.ryo) else nil
					if wariai and wariai > 1 then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の兵数の損害の量 {tostring(koka.ryo)} は割合（1 以下）にする`
						)
					end
				elseif koka.shurui == "Serifu" then
					if not koka.narabi or #koka.narabi == 0 then
						table.insert(problems, `{stageId} の段 {dan.id} の台詞の並びが無い`)
					end
					for _, gyo in koka.narabi or {} do
						if not character(gyo.speaker) then
							table.insert(
								problems,
								`{stageId} の段 {dan.id} の台詞の話者 {gyo.speaker} はキャラクターの定義表に無い`
							)
						end
						if not serifu(gyo.id) then
							table.insert(problems, `{stageId} の段 {dan.id} の台詞 {gyo.id} の文が無い`)
						end
					end
					if koka.mikaeriDan and not Dankai.danOf(stageId, koka.mikaeriDan) then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の見返りの一言の段 {koka.mikaeriDan} が無い`
						)
					end
				elseif koka.shurui == "Tenki" then
					if not Tenki.isTenki(koka.tenki) then
						table.insert(problems, `{stageId} の段 {dan.id} の天気 {tostring(koka.tenki)} は無い`)
					end
				elseif koka.shurui == "TobidoguKae" then
					if koka.komenaoshi == nil and koka.nerai == nil and koka.minimap == nil then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の効果 TobidoguKae に替える欄が無い`
						)
					end
					ryoKensa("込め直しの倍率", koka.komenaoshi, false)
					ryoKensa("予兆の倍率", koka.nerai, false)
					if koka.kakeru ~= nil and koka.komenaoshi == nil and koka.nerai == nil then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の効果 TobidoguKae の kakeru は、倍率の欄（komenaoshi・nerai）と書く`
						)
					end
				elseif koka.shurui == "TobidoguKarauchi" then
					if not koka.butai or #koka.butai == 0 then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の斉射の音と煙を出す部隊が無い`
						)
					end
					for _, id in koka.butai or {} do
						if tobidoguIds and not tobidoguIds[id] then
							table.insert(
								problems,
								`{stageId} の段 {dan.id} の斉射の音と煙を出す部隊 {id} は配置の飛び道具の部隊に無い`
							)
						end
					end
				elseif koka.shurui == "HeikiKae" then
					if not koka.heiki or #koka.heiki == 0 then
						table.insert(problems, `{stageId} の段 {dan.id} の値の組を替える兵器が無い`)
					end
					for _, id in koka.heiki or {} do
						if not Heiki.get(stageId, id) then
							table.insert(
								problems,
								`{stageId} の段 {dan.id} の値の組を替える兵器 {id} が兵器の表に無い`
							)
						end
					end
					if not koka.kumi or not Heiki.kumiAruKa(koka.kumi) then
						table.insert(
							problems,
							`{stageId} の段 {dan.id} の兵器の値の組 {tostring(koka.kumi)} が Config.Heiki.Kumi に無い`
						)
					end
				else
					table.insert(problems, `{stageId} の段 {dan.id} の効果 {tostring(koka.shurui)} は無い`)
				end
			end
		end
		-- 無限の追手（#212）の枠の待つ部隊は、段の効果でなく無限の追手が出す（表の検査は OiteMugen.check）
		local oite = teigi.oiteMugen
		if oite then
			for _, narabi in { oite.mumei, oite.namae } do
				for _, id in narabi do
					if dasu[id] then
						-- 段の効果で先に出す枠（欄 sakiDashi。#667）は、両方に書いてよい
						if not table.find(oite.sakiDashi or {}, id) then
							table.insert(
								problems,
								`{stageId} の無限の追手の枠 {id} を段 {dasu[id]} でも出す`
							)
						end
					elseif machi[id] ~= nil then
						dasu[id] = oite.hajime
					end
				end
			end
		end
		-- 窮地（#339）の伏兵の頭の部隊は、段の効果でなく窮地が、行の段の番に出す（行の検査は Kyuchi.kensa）
		local kyuchiKazu: { [string]: number } = {}
		for _, wana in teigi.kyuchi or {} do
			kyuchiKazu[wana.dan] = (kyuchiKazu[wana.dan] or 0) + 1
			for _, id in { wana.fukuhei, wana.fukuhei2 } :: { string } do
				if dasu[id] then
					table.insert(
						problems,
						`{stageId} の窮地 {wana.id} の伏兵 {id} を段 {dasu[id]} でも出す`
					)
				elseif machi[id] ~= nil then
					dasu[id] = wana.dan
				end
			end
		end
		-- 倒れたら負けになる将（#664）と体力の下限（#665）: 段はこのステージの段、将は配置の部隊の上忍（首領は書かない）
		local taoretaraMake = teigi.taoretaraMake
		if taoretaraMake then
			if not ids[taoretaraMake.hajime] then
				table.insert(
					problems,
					`{stageId} の倒れたら負けの始まりの段 {taoretaraMake.hajime} が無い`
				)
			end
			if #taoretaraMake.jonin == 0 then
				table.insert(problems, `{stageId} の倒れたら負けの将が無い`)
			end
			for _, id in taoretaraMake.jonin do
				if not jonin[id] then
					table.insert(
						problems,
						`{stageId} の倒れたら負けの将 {id} が配置の部隊の上忍に無い`
					)
				end
			end
			local shiki = taoretaraMake.kawariShiki
			if shiki and not Config.Kyuchi.Shiki[shiki] then
				table.insert(
					problems,
					`{stageId} の倒れたら負けの士気の組 {shiki} が Config.Kyuchi.Shiki に無い`
				)
			end
			local kiken = taoretaraMake.kikenWariai
			if kiken and not (kiken > 0 and kiken < 1) then
				table.insert(
					problems,
					`{stageId} の危ない知らせの割合は 0 より大きく 1 より小さくする`
				)
			end
		end
		local shita = teigi.shita
		if shita then
			for _, id in shita.dan do
				if not ids[id] then
					table.insert(problems, `{stageId} の体力の下限の段 {id} が無い`)
				end
			end
			for _, id in shita.jonin do
				if not jonin[id] then
					table.insert(
						problems,
						`{stageId} の体力の下限の将 {id} が配置の部隊の上忍に無い`
					)
				end
			end
			if not (shita.wariai > 0 and shita.wariai <= 1) then
				table.insert(problems, `{stageId} の体力の下限の割合は 0 より大きく 1 以下にする`)
			end
		end
		-- 罠の主の部隊（#343）も、段の効果でなく窮地が出す（同じ主を持つ行のうち、いちばん前の段）。何行でも同じ主を書ける
		local nushiDan: { [string]: string } = {}
		local nushiKasanari: { [string]: boolean } = {}
		local bangoOf: { [string]: number } = {}
		for index, dan in teigi.dan do
			bangoOf[dan.id] = index
		end
		for _, wana in teigi.kyuchi or {} do
			local nushi = wana.nushi
			if nushi and machi[nushi] ~= nil then
				local mae = nushiDan[nushi]
				if dasu[nushi] and not mae then
					-- 同じ主を持つ行が何行あっても、1 回だけ書く
					if not nushiKasanari[nushi] then
						nushiKasanari[nushi] = true
						table.insert(
							problems,
							`{stageId} の窮地 {wana.id} の罠の主 {nushi} を段 {dasu[nushi]} でも出す`
						)
					end
				elseif not mae or (bangoOf[wana.dan] or math.huge) < (bangoOf[mae] or math.huge) then
					nushiDan[nushi] = wana.dan
					dasu[nushi] = wana.dan
				end
			end
		end
		-- 済む時に窮地を起こす段（#343）は、その段の窮地の行が 1 つ以上要る
		for _, dan in teigi.dan do
			if dan.kyuchiOkosu and (kyuchiKazu[dan.id] or 0) < 1 then
				table.insert(
					problems,
					`{stageId} の段 {dan.id} の kyuchiOkosu は、その段の窮地の行が 1 つ以上要る`
				)
			end
		end
		-- 狙撃（#405）の行: 段はこのステージの段、撃つ将は配置の部隊の上忍か敵軍の首領、狙う将は配置の部隊の上忍、種類は
		-- Tobidogu 節の Sogeki の行
		local sogekiIds: { [string]: boolean } = {}
		for _, sogeki in teigi.sogeki or {} do
			if sogekiIds[sogeki.id] then
				table.insert(problems, `{stageId} の狙撃 {sogeki.id} が2つある`)
			end
			sogekiIds[sogeki.id] = true
			if not ids[sogeki.dan] then
				table.insert(problems, `{stageId} の狙撃 {sogeki.id} の段 {sogeki.dan} が無い`)
			end
			if not taishoKa(sogeki.ite) then
				table.insert(
					problems,
					`{stageId} の狙撃 {sogeki.id} の撃つ将 {sogeki.ite} が配置の部隊の上忍にも敵軍の首領にも無い`
				)
			end
			if not jonin[sogeki.mato] then
				table.insert(
					problems,
					`{stageId} の狙撃 {sogeki.id} の狙う将 {sogeki.mato} が配置の部隊の上忍に無い`
				)
			end
			if sogeki.shirase and not Moji.aru(sogeki.shirase) then
				table.insert(
					problems,
					`{stageId} の狙撃 {sogeki.id} の知らせ {sogeki.shirase} が文の表に無い`
				)
			end
			local sogekiShurui = (Config.Tobidogu.Sogeki or {})[sogeki.shurui]
			if not sogekiShurui then
				table.insert(
					problems,
					`{stageId} の狙撃 {sogeki.id} の種類 {sogeki.shurui} が Config.Tobidogu.Sogeki に無い`
				)
			elseif
				sogekiShurui.Kaisu < 1
				or sogekiShurui.Kankaku <= 0
				or sogekiShurui.Nerai <= 0
				or sogekiShurui.Nagasa <= 0
			then
				table.insert(
					problems,
					`{stageId} の狙撃 {sogeki.id} の種類 {sogeki.shurui} の値が正しくない`
				)
			end
		end
		-- 将が生きている間に士気を上げる行（#406）: 将は配置の部隊の上忍、軍は軍、量・間隔・上限は Ryo の 0 より大きい数
		for _, gyo in teigi.shikiJonin or {} do
			if not jonin[gyo.jonin] then
				table.insert(
					problems,
					`{stageId} の士気を上げる将 {gyo.jonin} が配置の部隊の上忍に無い`
				)
			end
			if gyo.gun ~= "Mikatagun" and gyo.gun ~= "Tekigun" then
				table.insert(problems, `{stageId} の士気を上げる将 {gyo.jonin} の軍 {gyo.gun} は無い`)
			end
			for _, name in { gyo.ryo, gyo.kankaku, gyo.jogen } do
				local atai = Dankai.ryoOf(stageId, name)
				if type(atai) ~= "number" or not (atai > 0) then
					table.insert(
						problems,
						`{stageId} の士気を上げる将 {gyo.jonin} の量 {tostring(name)} が Config.Dankai.Ryo に無いか、0 より大きい数でない`
					)
				end
			end
		end
		-- 持ち場で待つ部隊（#367）は、どれかの段で動き出させる（Ugokidasu か TaiIdo。動き出さない部隊は、防衛の部隊として書く）
		local mochibaIds = {}
		for id in mochiba or {} do
			table.insert(mochibaIds, id)
		end
		table.sort(mochibaIds)
		for _, id in mochibaIds do
			if not ugokasu[id] then
				table.insert(problems, `{stageId} の持ち場で待つ部隊 {id} を動き出させる段が無い`)
			end
		end
		-- 待つ部隊は、どれかの段で出す。待つ上忍の撃破の段は、その上忍を出す段より後
		local machiIds = {}
		for id in machi do
			table.insert(machiIds, id)
		end
		table.sort(machiIds)
		local bango: { [string]: number } = {}
		for index, dan in teigi.dan do
			bango[dan.id] = index
		end
		for _, id in machiIds do
			if not dasu[id] then
				table.insert(problems, `{stageId} の待つ部隊 {id} を出す段が無い`)
			else
				local leader = machi[id]
				local gekihaDan = joninDan[leader]
				if gekihaDan and bango[gekihaDan] <= bango[dasu[id]] then
					table.insert(
						problems,
						`{stageId} の上忍 {leader} を倒す段 {gekihaDan} が、出す段より後でない`
					)
				end
			end
		end
		-- 火をつける所の表（#702）
		for _, problem in
			HiTsuke.check(stageId, hiTsukau, function(id: string): boolean
				return kyoten[id] == true or taishoKa(id)
			end)
		do
			table.insert(problems, problem)
		end
		local tsuijuIds: { [string]: boolean } = {}
		for _, tsuiju in teigi.tsuiju or {} do
			if tsuijuIds[tsuiju.id] then
				table.insert(problems, `{stageId} の付いてくる人物 {tsuiju.id} が2つある`)
			end
			tsuijuIds[tsuiju.id] = true
			if not character(tsuiju.id) then
				table.insert(
					problems,
					`{stageId} の付いてくる人物 {tsuiju.id} はキャラクターの定義表に無い`
				)
			end
			if not kyoten[tsuiju.kyoten] then
				table.insert(
					problems,
					`{stageId} の付いてくる人物 {tsuiju.id} の拠点 {tsuiju.kyoten} が配置に無い`
				)
			end
			if (tsuiju.dan == nil) == (tsuiju.seiatsu == nil) then
				table.insert(
					problems,
					`{stageId} の付いてくる人物 {tsuiju.id} は dan か seiatsu のどちらか 1 つを書く`
				)
			elseif tsuiju.dan and not ids[tsuiju.dan] then
				table.insert(problems, `{stageId} の付いてくる人物 {tsuiju.id} の段 {tsuiju.dan} が無い`)
			elseif tsuiju.seiatsu and not kyoten[tsuiju.seiatsu] then
				table.insert(
					problems,
					`{stageId} の付いてくる人物 {tsuiju.id} の拠点 {tsuiju.seiatsu} が配置に無い`
				)
			end
		end
		-- 独立した軍団の段ごとの目標（書くなら全部の段に。拠点は配置に、人物は付いてくる人物にある）
		local gunMokuhyo = teigi.gunMokuhyo
		if gunMokuhyo then
			if not teigi.tsuiju or #teigi.tsuiju == 0 then
				table.insert(problems, `{stageId} の軍団の目標に、動かす付いてくる人物がいない`)
			end
			for _, dan in teigi.dan do
				if not gunMokuhyo[dan.id] then
					table.insert(problems, `{stageId} の軍団の目標に段 {dan.id} が無い`)
				end
			end
			for danId, mokuhyo in gunMokuhyo do
				if not ids[danId] then
					table.insert(problems, `{stageId} の軍団の目標の段 {danId} が無い`)
				end
				local narabiList: { { string } } = { mokuhyo.kyoten }
				if mokuhyo.shuryo then
					table.insert(narabiList, mokuhyo.shuryo)
				end
				for hitoId, narabi in mokuhyo.hito or {} do
					if not tsuijuIds[hitoId] then
						table.insert(
							problems,
							`{stageId} の軍団の目標（段 {danId}）の人物 {hitoId} は付いてくる人物にいない`
						)
					end
					table.insert(narabiList, narabi)
				end
				for _, narabi in narabiList do
					if #narabi == 0 then
						table.insert(problems, `{stageId} の軍団の目標（段 {danId}）に拠点が無い`)
					end
					for _, kyotenId in narabi do
						if not kyoten[kyotenId] then
							table.insert(
								problems,
								`{stageId} の軍団の目標（段 {danId}）の拠点 {kyotenId} が配置に無い`
							)
						end
					end
				end
			end
		end
	end
	-- 段の無いステージに火をつける所を書いても、倒せる番が来ない（#702）
	for stageId in HiTsuke.definitions do
		if not definitions[stageId] then
			table.insert(problems, `{stageId} の火をつける所の表に、段階の目標が無い`)
		end
	end
	return problems
end

return Dankai
