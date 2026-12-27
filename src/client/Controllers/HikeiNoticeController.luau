--!strict
-- 秘計の知らせ。Remotes.NotifyHikei を受けて、画面の右端に秘計の名前と、誰の秘計がどうなったかを出す。
-- 発動・打ち消し・期限切れは発動者の軍の色、失敗（本人にだけ届く）は灰色の帯を付ける。
-- 文は ReplicatedStorage.Shared.HikeiNotice、出しておく秒数は Config.luau の Hikei 節の NoticeTime にある。
-- 上忍の一時退避・再出撃・撤退と敵将の撃破の知らせ（Remotes.NotifyGundan。#181 の PM判断 2026-10-21 20:14）も、同じ並びに
-- 同じ枠と秒数で、上忍の軍の色の帯を付けて出す（文は ReplicatedStorage.Shared.GundanNotice。見出しは「{名前}が一時退避」の
-- 形で長くなるので、枠の幅に入らなければ添える文の大きさまで縮める。添える文の無い敵将の撃破「{名前}を撃破！」は、見出しを
-- 枠の高さの真ん中に置く）。軍団の知らせには、プレイヤーの側から見た良報（歓声）か悪報（太鼓）の音を添え、敵将の撃破を
-- 伝える札（「{名前}を撃破！」・敵将の一時退避・予備兵なし）には撃破の歓声を添える（#138 の PM判断 2026-10-22・
-- 2026-10-23 20:10。何を鳴らすかは HokokuOto.hyojiOf。撃破したプレイヤーの台詞はサーバーの UchitoriService が戦闘中の台詞で出す）
-- 自分が倒した敵将の撃破の札は、討ち取りのカットイン（UchitoriEnshutsu。#635 の PM判断 2026-12-25）を出せた時は出さない
-- 知らせの音は、どの知らせも、札に持たせて札が初めて画面に見えたコマで鳴らす（#381。本人 2026-12-06「情報表示時に音が
-- なるように」。showPanel の oto → naibu.otoWoNarasu → HokokuOtoKanri.hyoji）。届いた時には鳴らさず、出さなかった札
-- （帯の待ちで捨てた・押し出された・戦闘の外）は鳴らさない。敵将の撃破を伝える札は帯の待ちで捨てない（#382）。退避の
-- 台詞・新しい目標へゆずった敵将の一時退避の札は、ゆずった時（ゆずった先が画面に出ている）に鳴らす（#382。
-- taihiYuzuriKaku）。出している札にまとめて文が増えた時はもう 1 度鳴る
-- 途中で着いた将の鼓舞の士気の知らせ（Remotes.NotifyShiki。「敵の士気が上昇！」。#184 の PM判断追記 2026-11-10）も、同じ並びに
-- 同じ枠と秒数で、士気を上げた軍の色の帯を付けて見出しだけで出す（文は ReplicatedStorage.Shared.ShikiNotice。到着の台詞の
-- 順番待ちとは別の場所）。確認用に、List の Attribute に出した回数（ShikiShiraseKaisu）と最後の文（SaigoShikiShirase）を書く。
-- 音は札に持たせ、札が見えたコマで鳴る（#381。上げた軍が味方なら歓声、敵なら太鼓。良し悪しは HokokuOto の表が決める。
-- 前は #355 の PM判断 2026-12-05 20:20 で受けた時に鳴らしていた）
-- 味方軍の前線の拠点の危機の案内（#134 の PM判断 2026-11-15 11:45。「竹林が危ない！ 救援を」）も、同じ並びに同じ枠と秒数で、
-- 自分の軍の色の帯を付けて見出しだけで出す（危機の知らせ。文は ReplicatedStorage.Shared.KyotenKiki）。サーバーの
-- KyotenKikiService が拠点の Configuration の Attribute（KyotenKiki.ATTRIBUTE）に書く連番の変化を見る（拠点の制圧の知らせと
-- 同じく、新しい Remote は作らない）。まとめた案内（「竹林・川辺が危ない！ 救援を」。既定は切の比較案）は、連番を書いた拠点の
-- Attribute（KyotenKiki.ATTRIBUTE_ISSHO）にある拠点の名前も並べて 1 件で出す。確認用に、List の Attribute に出した回数（KyotenKikiKaisu）と最後の文（SaigoKyotenKiki）を書く
-- 増援の来襲の知らせ（#330 の本人の依頼 2026-12-05。「八の砦から増援が来襲！」）も、同じ並びに同じ枠と秒数で、出撃した軍の
-- 色の帯を付けて見出しだけで出す（危機の知らせ。文と決まりは ReplicatedStorage.Shared.RaishuNotice）。サーバーの来襲の合図
-- （Remotes.NotifyGundan の 2 つ目の値。新しい Remote は作らない）で出し、札と同じ時に悪報の太鼓を鳴らす（#236 と同じ
-- HokokuOto の Kiki。#381 で札が見えたコマ）。出撃に台詞が付いていれば（無限の追手の狐白の一言）、その台詞の後に出す（raishuAizu）。確認用に、
-- List の Attribute に届いた合図の回数（RaishuAizuKaisu）・台詞を待たせた回数（RaishuMachiKaisu）・出した回数
-- （RaishuKaisu）・最後の文（SaigoRaishu）を書く
-- 段の表の狙撃（#405）が自分の軍の将を狙い始めた時の知らせ（#478。「射線に入って受けろ！」。文は狙撃の行の欄 shirase の
-- キー）も、同じ並びに同じ枠で、自分の軍の色の帯を付けて見出しだけで出し、札が見えたコマで悪報の太鼓を鳴らす。サーバーの
-- TobidoguService が Folder の Attribute（Tobidogu.SOGEKI_SHIRASE_ATTRIBUTE）に書く連番の変化を見る（新しい Remote は作らない）。
-- 帯は狙う秒（3 秒）の後に撃たれるので、台詞の順番を待たずに出す（ObiKanri.shirase の kiken）。確認用に、List の Attribute
-- に出した回数（SogekiShiraseKaisu）と最後の文（SaigoSogekiShirase）を書く
-- 策の成否の札（#472。「物見 成功」と変わったことを 1 行。文と決まりは ReplicatedStorage.Shared.SakuFuda、文は段の表の欄
-- sakuFuda のキー）も、同じ並びに同じ枠と秒数で出す。成功は自分の軍の色、失敗は秘計の失敗と同じ灰色の帯。サーバーの
-- DankaiService が workspace の Attribute（SakuFuda.ATTRIBUTE）に書く済んだ札の段の並びの増えた分を見る（新しい Remote は
-- 作らない）。札が見えたコマで成功は歓声、失敗は太鼓（HokokuOto の Saku）。確認用に、List の Attribute に出した回数
-- （SakuFudaKaisu）と最後の札（SaigoSakuFuda。「段 ID:Seiko」）を書く
-- 目標の指示（#184 の PM判断 2026-11-11。「アウンを撃破せよ！」「アトザを撃破せよ！」。MokuhyoKanri の teijiSareta）も、同じ並びに
-- 同じ枠と秒数で、金の帯と見出しだけで出す（効果音 Mokuhyo.OTO は、合図が届いた時に MokuhyoKanri.todoita が鳴らす。#314）。
-- ほかの知らせが続いても押し出さず（件数に数えない）、
-- 戦闘の出撃メンバーの間から外れたら（決着・リザルト）、枠をすぐ消して音を止め、出した目標の対象も忘れさせる（MokuhyoKanri.kesu）。
-- 確認用に、List の Attribute に出した回数（MokuhyoKaisu）と最後の文（SaigoMokuhyo）を、枠の Attribute の Mokuhyo に対象の将を書く
-- 段階の目標（#159。伊賀2 など Dankai.luau の表のあるステージ）の今の段の文は、戦闘の出撃メンバーの間、同じ金の帯の枠を1つ
-- 並びに残して出す（PM判断 2026-11-17 22:58。知らせが消えた後も今の目標を読めるように。nokoshiKimeru）。段が進んだら同じ枠の
-- 文を替え、届いた指示は枠を増やさずに見せ直す。残している間は、出しておける件数を1つ減らす。
-- 目標の文は出しっぱなしにしない（#201 の本人の依頼 2026-11-27「出っ放しで見づらい」）。残した枠は、見えていた秒の合計が
-- Config.luau の Mokuhyo 節の BunByo 秒に達したら薄くして消し、段が替わった時と今の段の指示が届いた時（残りの砦の示し直しも）に
-- 出し直して、また同じ秒数だけ見せる。消えている間も今の段の文は覚えたまま（届いた指示の音は今までどおり）で、
-- 並びの 1 枠は空ける（Dankai.bunNokoriOf・bunMisenaosuOf・nokoshiWakuOf）。伊賀1 などの一時の目標の文も同じ秒数で消す。
-- 確認用に、List の Attribute の NokoshiJikanGire（時間で消したか）を書く。今の目標の対象は、済むまで MokuhyoHikariController が
-- 戦場の光で、MinimapController がミニマップの丸い強調で示す（#234）
-- 残す枠ともう 1 段が入らないタッチの配置では、段が進んだ直後、会話の枠が説明している相手の軍の上忍の一時退避の知らせを
-- 出さずに、新しい目標を先に見せる（PM判断 2026-11-19 09:45。Dankai.taihiYuzuruOf・taihiYuzuriMiru。危機と秘計の知らせは
-- 今までどおり）。確認用に、List の Attribute の TaihiYuzuri（ゆずった数）と SaigoTaihiYuzuri（最後にゆずった上忍の名前）。
-- その上忍の退避の台詞が会話の枠の順番を待っている間（2 人を同時に倒したときの 2 人目）も、知らせを出さずに持っておき、
-- 台詞の番が来たらゆずる。台詞が出ないまま順番待ちから外れたら、知らせを出す（PM判断 2026-11-19 11:45。Dankai.taihiMotsuOf・
-- 持っている間に目標の枠が時間で消えたら、台詞の番を待たずに出す（文が消えたら、ゆずりもそこで終える。#201 の PM判断 2026-11-28 13:20）。
-- taihiMotsuOwariOf。確認用に TaihiMotsu（持った数）・TaihiMotsuDashita（台詞が出ずに知らせを出した数）・TaihiMotsuSuteta
-- （同じ上忍の次の知らせか戦闘の外で、出さずに捨てた数））。予備兵なしの
-- 一時退避（添える文「予備兵なし」）はゆずらず、今までどおり出す（同じ PM判断。Dankai.taihiShiraseOf）
-- 段階の目標の無いステージ（伊賀1など）も、サーバー（MokuhyoService）が今の目標の文と対象を同じ Attribute に書くので、同じ決まりで
-- 残して出す（#227 の PM判断 2026-12-01。ステージ ID で分けない）
--
-- - 枠は #182 の HUD の一時の知らせの意匠（墨の地・角の丸み 4・薄い金属の縁。HudIsho.shirase）で、戦闘中の台詞と同じ系統に
--   そろえる（HUD 監査の 17）。消すときは地・帯・文字と一緒に縁も薄くする
-- - 右端の上寄り（ミニマップの左）に縦に積む。画面の上部の会話の枠（戦闘中の台詞。KaiwaMado）を出している間は、枠の下へ寄せる。新しい知らせを上に出す
-- - 右上のミニマップ（Ui.Minimap）と重ならないよう、ミニマップの左に、ミニマップの上端から積む
--   （ミニマップの下に積むと、低い画面で右下の HUD と重なるため）
-- - 出しておけるのは MAX_NOTICES 件まで。超えたら古いものから消す
-- - 入力を受け取らない表示だけなので、出している間も操作はそのまま
-- - 発動の知らせ（どちらの軍の秘計でも）には、秘計の発動の効果音（HikeiHatsudo）を添える（良報・悪報の音に替えない。少しの間、
--   良報・悪報の音を重ねない）。札を見せたコマで鳴る（#381）。本人の秘計だけは、使った時に枚と墨帯が出るので届いた時に鳴らす。
--   秘計のほかの知らせには音を足さない
-- - 足元の会話の帯の場所に積む画面（Ui.obiShiraseShita が nil でない。PC もタッチの配置も。#182 の PM判断 2026-11-28・
--   2026-11-29 17:15。本人「下の真ん中中央に統一したい」「パソコンと同じ配置でいいからね」）では、並びは帯の場所に下から積む。
--   タッチの配置でも、この間は PC と同じに扱う（このファイルはタッチの配置を Ui.shiraseTouchLayout、上部の会話の枠を
--   Ui.shiraseKaiwaWaku で読む。足元に積む間は「タッチの配置でない・会話の枠なし」が返り、並びを縮めず、幅と件数は PC の値、
--   置き場所は元の場所だけ）。この間、札は透明にして順番・消える時刻・音だけに使い、見た目は画面の左右いっぱいの 1 行の帯
--   （ShiraseObiHyoji。本人 2026-12-25）に出す。下のタッチの配置の決まり（縮める・件数・幅・操作ボタンをよけて上へ移す・絞る・保持する・
--   残す目標の枠と 2 段・退避の知らせをゆずる）は、帯にできない狭い画面のタッチの配置だけに残る
-- - 狭い配置（スマホの小さい画面。帯にできない狭い画面も）で予兆つきの知らせ（罠・敵の秘計。#287）が出ている間は、出ている
--   急がない知らせを切らずに隠し、消えた後に残りの秒で戻す（#316。naibu.kikenKimeru。帯は 1 本）
-- - タッチの配置（スマホの戦闘の操作ボタンを出している間と、画面が小さい人の戦闘の画面。Ui.touchLayout の active）では、画面の大きさに合わせて並びごと縮める（Ui.fitTouchLayout）。
--   ただし一番小さい文字（Detail の Ui.TextSize.Small）が読める下限（Config.luau の SmallScreen 節の MinTextSize）を
--   下回るほどは縮めず（TouchLayout.hikeiNoticeScaleOf）、その分、出しておく件数を Config.luau の TouchControls 節の
--   HikeiNoticeMax までにし、左の秘計の枚に近づく画面では幅を狭める（Ui.touchLayout の placement の hikeiNoticeWidth）。
--   操作ボタンは並びの下に置く（ReplicatedStorage.Shared.TouchLayout）
-- - 並びの中身を会話の枠の下へ寄せるかは、出している件数と高さで決める（#144 の PM判断 2026-11-14 11:00 の 1。並びの枠 List は
--   4 件ぶんの高さのままだが、1 件しか出していなければ 1 件ぶんの範囲が会話の枠に掛かるときだけ寄せる。消える途中の知らせ・
--   目標の指示も数え、保持している知らせは数えない）
-- - 秘計の知らせ（発動・打ち消し・期限切れ・失敗）の置き場所は、タッチの配置（スマホ・タブレットも）で、並びごとに次の順で
--   決める（同じ PM判断の 2〜4。決まりは ReplicatedStorage.Shared.HikeiNoticeOrikaeshi の haichiOf）。上忍の軍団・士気・目標の
--   指示・拠点の制圧の知らせは、並びの元の場所のまま（見出しを幅に合わせて縮める・飾りが幅で決まるため）
--   1. Moto: 並びの元の場所（会話の枠の下へ寄せた後）に元の幅で出して、操作ボタンに掛からなければそのまま（今までと同じ）
--   2. Ue: 掛かるなら、上部の戦況の帯の下・会話の枠の上（SenkyoShita。senkyoShitaOf）に、元の幅・元の字の大きさで全文が
--      入ればそこ（別の枠 Betsu へ付け替える。1 件まで。上下は Config.luau の KaiwaWaku 節の Aida ずつあける）
--   3. Shiboru: 入らなければ、右端を操作ボタンの手前までに絞って折り返す（orikaeshiOf。見出しは 1 行、添える文は区切りで
--      折り返して Config.luau の TouchControls 節の HikeiNoticeShiboriGyoMax 行まで。それより細い絞りは採らない）
--   4. Hoji: どれも無理なら出さずに保持する（元の幅でボタンを覆う形でも、切れた字でも出さない）。件数・会話の枠・入力の配置・
--      画面の大きさが変わるたびに決め直し、置ける場所ができたら出す。発動の効果音は受け取ったときに鳴らす
-- - 元の場所（Moto）も全文の収まりを条件にする（#144 の PM判断 2026-11-14 の 1。末尾の省略はしない）。元の幅の 1 行ずつに
--   全文が入らない知らせは、次の候補（Ue → Shiboru）へ進む。操作ボタンに掛からない知らせの Shiboru は、幅を絞らずに元の
--   場所・元の幅のまま区切りで折り返す（高くなった範囲が操作ボタンに近づけば幅も絞る）
-- - 秘計の知らせは、置き場所が決まるまで透明にしておく（枠・帯・縁・文字の透明度を 1 にする。レイアウトは走る）。どの置き場所
--   （Moto・Ue・Shiboru）も、透明のまま置いた次のコマに実描画を読み、(1) 見出しと添える文の全文が入り（TextFits。文字は
--   縮めない）(2) 絞りは添える文の実際の行数が上限まで (3) 実描画の範囲（AbsolutePosition・AbsoluteSize）が操作ボタンに
--   掛からず (4) 見えている会話の枠の実物（PlayerGui.BattleSerifu.Panel・Dialogue.Panel）と知らせの枠の実描画の範囲の間が
--   Config.luau の KaiwaWaku 節の Aida 以上（丸めずに比べる。kaiwaAidaOf）なら見せる。満たさなければ（見積もりと実描画は 1〜2 行ずれることがある）見せずに、Moto はやめて次の候補へ、Ue は 1 行ぶん
--   高くして、Shiboru は実際の行数ぶん高くして確かめ直し（だめならその幅をやめる）、会話の枠との間が足りなければ枠の下へ
--   寄せ直す・足りない分だけ下げる。見えている知らせの置き場所が変わるときも、同じ処理の中で先に透明にしてから動かす
--   （測っている途中の切れた姿やボタンに掛かる姿を 1 コマも見せない）。実描画で確かめた幅・文のまま、見えたまま並びの中で
--   動くだけの Moto は測り直さず、動いた後に会話の枠との間だけ確かめる。読ませる時間（Hikei 節の NoticeTime）は見せてから
--   数え、隠している間は減らさない
-- - 表示枠（見えている知らせの上限。maxNotices）と保持（未表示）は別に数える（同じ PM判断の 2・5。決まりと種類別の表は
--   ReplicatedStorage.Shared.HikeiNoticeHoji）
--   - 新しい知らせがまだ出せない（保持になる）のに、読めていた知らせを消さない。新しい知らせは、見せたいちばん古い知らせと
--     入れ替えて置けるときだけ入れ替える（古い知らせは隠してゆずらせ、新しい知らせを実際に見せたときに消す。測って
--     入らなければ古い知らせを戻す）
--   - 重要な知らせ（失敗・打ち消し・期限切れ）の保持は、秒で捨てない。TouchControls 節の HikeiNoticeHojiMax 秒を超えたら
--     未解決（Jikan）に数えて保持を続け、置ける場所ができたら出す。緊急性の低い知らせ（発動）は、今までどおり同じ秒で捨てる
--   - 保持の容量は TouchControls 節の HikeiNoticeHoryuMax 件。超えたら種類の優先順で落とし、重要な知らせを落としたら未解決
--     （Yoryo）に数える。同じ操作・同じ結果の重複は、保持している知らせへまとめる（保持を増やさない）
--   - 表示枠が空いたら、保持している知らせを優先順（失敗 → 打ち消し → 期限切れ → 発動、同じ種類は古い順）に置けるかを
--     確かめて出す。戦闘の出撃メンバーの間から外れたとき（決着・イベントシーン・帰還）は、保持をぜんぶ捨てる（Kecchaku）
-- - 確認用の Attribute（List。次の結果まで残す。並びのいちばん上の秘計の知らせについて書く）
--   - SaigoHaichi: 「置き場所（Moto・Ue・Shiboru・Hoji） n=並びの件数 oshi=寄せた高さ @左上 幅x高さ（並びの単位）
--     見出しの行数/添える文の行数 riyu=保持の理由（絞れない理由/上に置けない理由。表示枠が空かない保持は Waku）」。
--     測った後に「| 実描画の左上 幅x高さ TextBounds の高さ TextFits gyo=添える文の実際の行数 Miseru|Yarinaoshi
--     kaiwa=会話の枠の実物との間（実描画どうし。小数 3 桁。枠が無ければ -） botan=いちばん近い操作ボタン:間」を足す
--   - SaigoOrikaeshi: Moto で出したときは Nashi、絞ったら「Shiboru 幅x高さ（並びの単位） 見出しの行数/添える文の行数
--     いちばん近い操作ボタン:間 | 実描画の幅x高さ TextBounds の高さ TextFits いちばん近い操作ボタン:間」、上へ置いたら
--     「Hairanai 絞れない理由」（絞れるのに上を先に採ったときは「Ue Shiboru …」）、保持したら「Hairanai 絞れない理由」
--     （Haba・Midashi・掛かる HUD の名前のほか、行数の上限を超える Gyo、実描画で入らなかった Jitsu）
--   - SaigoOkiba: 上の置き場所を確かめたとき「SenkyoShita Oku|Michi 幅x高さ（並びの単位） 見出しの行数/添える文の行数
--     @左上（実際のピクセル） kakaru=足りない向き（Takasa・Haba）と掛かる部品（並びに残る知らせは Narabi） obi=戦況の帯の
--     下端から会話の枠の上端までの間 aki=空きの幅x高さ iru=要る幅x高さ +1=添える文が 1 行多いときに要る高さ:それでも
--     置けるか」。置いて測った後に「| 実描画の左上 幅x高さ TextBounds の高さ TextFits」を足す
--   - SaigoHoji: 保持の記録（HikeiNoticeHoji.kirokuOf）。「最後の出来事（Hoji・Deta・Suteta:理由・Mikaiketsu:Jikan・Matome）
--     種類:要る幅x高さ t=保持した秒 riyu=理由 | ima=今保持している数 saicho=いちばん長い保持の秒 種類:要る幅x高さ
--     deta=出した数 suteta=Kigen:数,Afure:数,Kecchaku:数 yoryo=容量で落とした数 mikaiketsu=Jikan:数,Yoryo:数
--     mi=未解決のまま今保持している数 matome=まとめた重複の数」
--   - FudaSakeru・FudaSaihantei・FudaKasanari・FudaKasanariKaisu: 固定札の場所を避けているか（切り替え
--     HikeiNoticeFudaMieruDake のときは、固定札を出している間だけ）、重なりを決め直した回数と理由（固定札が出た・消えた・
--     会話の枠が出た・端末の区分が変わった）、見えている知らせのうち出している固定札に重なっている数、重なりが始まった回数
--   - WakuSakidashi: まだ見せていない秘計の知らせの枠の地が、透明でないまま出ていたコマの数（枠の先出しの見張り）
--   - KomaKiroku・SaigoKoma・SaigoHojiMae: コマ単位の見張り（HikeiNoticeKoma。#144 の PM判断 2026-11-15 11:45。記録だけ）。
--     見えていたかは控え（mieru）でなく画素（透明でない部品があるか）と写しで決め、固定札・会話の枠の実描画に重なって
--     見えていたコマ、初めて見えたコマの重なり、保持に入る直前に見えていたコマを残す。動かすのは比較・診断の間だけ
--     （#144 の PM判断 2026-11-15 13:45。切り替え HikeiNoticeKomaShindan か、比較用の切り替え・候補のどれかが既定と違う間。
--     KomaShindan に動かしているかを書く。false の間は 3 つの値は進まない）
--   - OshidashiTome: 見えている本人の操作の結果を、後から届いた低い知らせに押し出させなかった回数（切り替え
--     HikeiNoticeSousaMamoru と分類のときだけ。「n=回数 saigo=待たせた知らせの番号」）
--   - JunMachi: 新しく届いた知らせを、保持している知らせの優先順の後ろで待たせた回数（切り替え HikeiNoticeYusenJun の
--     ときだけ。「n=回数 saigo=待たせた知らせの番号」。待たせた知らせの保持の理由は Jun）
--   - KeizokuTome: 見えている「本人が受けて今も続いている結果」を、効果が続いている間に届いた低い知らせに押し出させ
--     なかった回数（切り替え HikeiNoticeKeizokuMamoru と分類のときだけ。「n=回数 saigo=待たせた知らせの番号」）
--   - ShippaiTanbun: 固定札に掛かって全文が置けない本人の失敗を、短い文で出した記録（切り替え HikeiNoticeShippaiTanbun の
--     ときだけ。「n=短い文で見せた数 kae=短い文へ替えた数 modoshi=短い文をやめて全文へ戻した数 saigo=番号」）。読めた秒は
--     ShiraseKiroku の末尾の tb=（短い文で見えていた秒。yomi の内数）
--   - KeizokuSage: 保持している間に本人が受けた効果が終わって、優先を下げた知らせ（切り替え HikeiNoticeKeizokuSage と分類の
--     ときだけ。「n=下げた数 saigo=番号」）
--   - SaigoMieta: 最後に初めて見せた知らせ（HikeiNoticeHoji.shiraseOf）。「番号:種類 basho=置き場所 machi=受け取ってから
--     見えるまでの秒 mk=未解決に数えた理由（Jikan・Yoryo。無ければ -） matome=まとめた重複の数 yuko=その時に戦闘の出撃
--     メンバーの間か（1・0）」
--   - ShiraseKiroku: 終わった知らせの記録を新しい順に 6 件（" | " でつなぐ）。SaigoMieta の欄に「yomi=見えていた秒
--     owari=終わり方（Kieta は読ませる時間が終わった、Oshidashi は新しい知らせと入れ替わった、Suteta:理由 は見せずに
--     捨てた）」が入る。1 回も見せていない知らせは basho=- で、machi は受け取ってから捨てるまでの秒
--   - KaiwaOshi: 並びの中身を寄せた高さ（実際のピクセル）。知らせの枠（Notice）の Attribute に、Jotai（Hakari は透明で
--     測っている・Mieru・Hoji）、Id（番号）、Basho（置き場所）、Machi（見えるまでの秒）、Mikaiketsu（未解決の理由）を書く
--   - 比較用の候補 E・F、ジャンプの決め方、安全な範囲、分類、本人の操作との対応づけ（#144 の PM判断 2026-11-14 19:54。
--     どれも既定は off）: EKoho・FKoho（試しているか）、EJump・EJumpMoto（避けたジャンプの範囲と決め方）、Anzen（安全な
--     範囲）、SaigoFKoho（候補 F の GUI の結果と戦闘の視界の結果）、FShikai・FShikaiJitsu（取れた障害物と、測ったコマの
--     重なり）、BunruiKiroku（分類を付けて保持した数）、SousaKiroku・SaigoYokushi（連番と抑止した数）。書式は README.md
-- - 前の候補「体力の枠の上・左端」（HikeiNoticeOrikaeshi.tairyokuUeOf）は、移動スティックを出す範囲に掛かるので採らない
--   （#144 の PM判断 2026-11-14 09:00。計算と検査だけ残す）
-- - 味方軍が拠点を制圧したら（サーバーの制圧の合図。Remotes.NotifyGundan の 2 つ目の値が GundanNotice.SEIATSU_AIZU、
--   3 つ目が拠点 ID。#225 の PM判断 2026-11-30「拠点制圧の音と札はいつも出す。制圧の出来事そのものに付ける」。前は
--   ReplicatedStorage.Kyoten の拠点ごとの Attribute の Gun の変化から出した。新しい Remote は作らない。待っている知らせの
--   上限と待ちすぎでは捨てない）、同じ並びに「拠点制圧」の知らせを味方軍の色の帯と金の見出しで
--   出す（#182 の PM判断 10/22 朝。資料の A の「拠点制圧 1.4 + 0.3 秒」を、画面の真ん中でなく今ある知らせの並びに移した）。
--   大演出（ReplicatedStorage.Shared.DaiEnshutsu の Seiatsu。節目の墨帯・自分の秘計の墨帯と同時に1件）を出せるときだけ、
--   墨の払い・金の線・金の飛沫を Config.luau の DaiEnshutsu 節の SeiatsuTime 秒添えて Kieru 秒で消し、危機の間と自分の秘計の
--   帯の間と演出の軽減の間は知らせだけを出す。出している間に危機か自分の秘計の帯が始まったら、飾りだけを打ち切る。
--   出撃で拠点を作ったとき・途中で読み込んだとき・戦闘の出撃メンバーでない間（GekihaHyoji.isActive）は出さない。
--   戦闘の出撃メンバーの間から外れたら（決着でリザルトへ・イベントシーン。GekihaHyoji.onHazureru）、出している制圧の知らせを
--   払いだけでなく枠ごとすぐ消し、大演出の順番の記録からも外す（#182 の PM判断 2026-10-29 13:45。リザルトの幕の下へ持ち越さない。
--   秘計の知らせと上忍の軍団の知らせは消さない）。
--   知らせを出している間の次の制圧は、新しい知らせを積まずに同じ知らせへまとめる（同じ種類の知らせで並びを埋めない）。
--   テストプレイでの確認用に、PlayerGui.HikeiNotice.List の Attribute に、出した制圧の回数（SeiatsuKaisu）・最後の添える文
--   （SaigoSeiatsu）と出し方（SaigoSeiatsuKatachi。Midashi か Hashi）・その時の危機（SaigoSeiatsuKiki）・打ち切った飾りの回数
--   （SeiatsuUchikiriKaisu）を書く

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Colors = require(ReplicatedStorage.Shared.Colors)
local Config = require(ReplicatedStorage.Shared.Config)
local DaiEnshutsu = require(ReplicatedStorage.Shared.DaiEnshutsu)
local Gun = require(ReplicatedStorage.Shared.Gun)
local GundanNotice = require(ReplicatedStorage.Shared.GundanNotice)
local HikeiNotice = require(ReplicatedStorage.Shared.HikeiNotice)
local HikeiNoticeBunrui = require(ReplicatedStorage.Shared.HikeiNoticeBunrui)
local HikeiNoticeFuda = require(ReplicatedStorage.Shared.HikeiNoticeFuda)
local HikeiNoticeHoji = require(ReplicatedStorage.Shared.HikeiNoticeHoji)
local HikeiNoticeKoma = require(ReplicatedStorage.Shared.HikeiNoticeKoma)
local HikeiNoticeOrikaeshi = require(ReplicatedStorage.Shared.HikeiNoticeOrikaeshi)
local HikeiNoticeShikai = require(ReplicatedStorage.Shared.HikeiNoticeShikai)
local HikeiNoticeSousa = require(ReplicatedStorage.Shared.HikeiNoticeSousa)
local HokokuOto = require(ReplicatedStorage.Shared.HokokuOto)
local HudKankaku = require(ReplicatedStorage.Shared.HudKankaku)
local LabelSentaku = require(ReplicatedStorage.Shared.LabelSentaku)
local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Moji = require(ReplicatedStorage.Shared.Moji)
local Mokuhyo = require(ReplicatedStorage.Shared.Mokuhyo)
local KyotenKiki = require(ReplicatedStorage.Shared.KyotenKiki)
local ShikiNotice = require(ReplicatedStorage.Shared.ShikiNotice)
local SmallScreen = require(ReplicatedStorage.Shared.SmallScreen)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local TaihiSerifu = require(ReplicatedStorage.Shared.TaihiSerifu)
local TouchLayout = require(ReplicatedStorage.Shared.TouchLayout)
local DaiEnshutsuKanri = require(script.Parent.Parent.DaiEnshutsuKanri)
local GekihaHyoji = require(script.Parent.Parent.GekihaHyoji)
local HudIsho = require(script.Parent.Parent.HudIsho)
local HokokuOtoKanri = require(script.Parent.Parent.HokokuOtoKanri)
local MokuhyoKanri = require(script.Parent.Parent.MokuhyoKanri)
local SerifuIma = require(script.Parent.Parent.SerifuIma)
local ShiraseObiHyoji = require(script.Parent.Parent.ShiraseObiHyoji)
local Ui = require(script.Parent.Parent.Ui)

local HikeiNoticeController = {}

-- 画面の右端からの位置（ミニマップの左に、HUD の間隔の決まりの隣の部品との間 HudKankaku.TonariShirase をあける）と、
-- 知らせ1件の大きさと、知らせどうしの間（HudKankaku.Narabi）（ピクセル）。ReplicatedStorage.Shared.TouchLayout の
-- NOTICE_RIGHT・NOTICE_ITEM_HEIGHT も同じ間隔を読む（知らせの幅と高さを変えたら TouchLayout も直す）
local RIGHT = Ui.Minimap.Right + Ui.Minimap.Size + HudKankaku.TonariShirase
local WIDTH = 320
local HEIGHT = 56
local STRIPE = 6
local GAP = HudKankaku.Narabi
local MAX_NOTICES = 4
-- 消えるまでの時間（秒）
local FADE_TIME = 0.3
-- 見出しと添える文の枠（知らせの中の位置と高さ。ReplicatedStorage.Shared.HikeiNoticeOrikaeshi の UE・TITLE_TAKASA・
-- DETAIL_TAKASA・YOKO と同じ値）と、折り返す幅を測るときに引くゆとり（TextService と描画の幅の差の分）
local TITLE_Y = HikeiNoticeOrikaeshi.UE
local TITLE_HEIGHT = HikeiNoticeOrikaeshi.TITLE_TAKASA
local DETAIL_HEIGHT = HikeiNoticeOrikaeshi.DETAIL_TAKASA
local ORIKAESHI_YUTORI = 2

local FAILURE_COLOR = Ui.Color.Disabled

-- 拠点の Configuration を置くフォルダ（KyotenService.FOLDER）と、プレイヤーの軍（制圧の知らせは味方軍が取ったときだけ出す）
local KYOTEN_FOLDER = "Kyoten"
local PLAYER_GUN: Gun.Gun = "Mikatagun"
-- 拠点の制圧の大演出の飾り。墨の払いが右から左へ伸びる秒数と上下の余白、出している間に墨を薄める透明度、金の線の太さと
-- 枠の下端からの位置、金の飛沫の大きさ・飛ぶ秒数・飛ぶ向き（ピクセル）、打ち切ったときに飾りを消す秒数
local HARAI_IN = 0.12
local HARAI_INSET = 8
local HARAI_USUMERU = 0.45
local SEN_THICKNESS = 2
local SEN_BOTTOM = 5
local SHIBUKI_SIZE = 6
local SHIBUKI_TIME = 0.35
local SHIBUKI_MUKI = { Vector2.new(30, -14), Vector2.new(46, 4), Vector2.new(20, 18) }
local UCHIKIRI_FADE = 0.15
-- 残して出す目標の枠（#159）。作った順に関係なく、並びの一番下に置く LayoutOrder（知らせの LayoutOrder より大きい）
local NOKOSHI_ORDER = 2 ^ 30

-- 出している敵将の撃破の札（「〜を撃破！」）と、1 枚にまとめた中身（GundanNotice.UchitoriMatome）
type UchitoriFuda = {
	panel: Frame,
	title: TextLabel,
	matome: GundanNotice.UchitoriMatome,
}

-- 出している拠点の制圧の知らせ。消し始めたら nil にし、出している間の次の制圧はこの知らせにまとめる
type Seiatsu = {
	panel: Frame,
	title: TextLabel,
	detail: TextLabel,
	-- まとめた拠点の表示名（制圧した順）
	names: { string },
	-- 大演出の飾り。墨の払い・金の線・金の飛沫
	harai: Frame,
	sen: Frame,
	shibuki: { Frame },
	tweens: { Tween },
	token: number,
}

-- 最上位のローカルを減らすための表（#159 の PM判断 do 1）。Luau は 1 つの関数（ファイルの最上位も 1 つの関数）の
-- ローカルが 200 を超えるとコンパイルできず、このファイルは 201 個目で落ちていた（tools/compile/src_compile.spec.luau が
-- 確かめる）。確認用に数えるだけの回数は kaisu の欄に、呼ぶ場所が 1〜2 か所の関数は naibu の欄に置く（名前は元のまま）。
-- この先に足す回数と関数も、ローカルにせずここへ足す
local kaisu = {}
local naibu = {}
-- 足元に積む画面で、札の代わりに見せる 1 行の帯（ShiraseObiHyoji）と、その色・太さ・秒の計算（ShiraseObi）
naibu.obi = ShiraseObiHyoji
naibu.obiKeisan = require(ReplicatedStorage.Shared.ShiraseObi)

local list: Frame
-- 会話の枠を出している間に、並びの中身を下へ寄せる余白
local oshiPad: UIPadding
-- 出している知らせ（新しい順）
local shown: { Frame } = {}
local order = 0
local seiatsu: Seiatsu? = nil
-- 並びにある制圧の知らせの枠と、その飾り（消し始めたものも。seiatsu は消し始めたら外れる）。戦闘の外に出たらまとめて消す
local seiatsuOf: { [Frame]: Seiatsu } = {}
-- 出した制圧の知らせの回数（まとめた制圧も数える）と、打ち切った飾りの回数（確認用の Attribute に書く）
kaisu.seiatsuKaisu = 0
-- 出している敵将の撃破の札（消し始めたら外れる。次の撃破をまとめる先。#213 の PM判断 2026-12-01 17:30）と、まとめた回数
-- （確認用の Attribute に書く）。このファイルはトップレベルのローカルが上限に近いので、naibu と kaisu の欄に置く
naibu.uchitoriFuda = nil :: UchitoriFuda?
-- 札に持たせた音（#381。本人 2026-12-06「情報表示時に音がなるように」）。札が初めて画面に見えたコマで naibu.otoWoNarasu が
-- HokokuOtoKanri.hyoji へ渡して外す。出さなかった札・見える前に消えた札は鳴らさず（ゆずった退避の札だけは、ゆずった時に
-- taihiYuzuriKaku が鳴らす。#382）、隠して見せ直した札も 2 回は鳴らさない。
-- 出している札にまとめて文が増えた時（撃破・制圧）は、もう 1 度持たせる
naibu.otoOf = {} :: { [Frame]: HokokuOto.Oto }
kaisu.uchitoriMatomeKaisu = 0
kaisu.seiatsuAizuKaisu = 0
kaisu.seiatsuUchikiriKaisu = 0
-- 出した士気の知らせの回数（確認用の Attribute に書く）
kaisu.shikiKaisu = 0
-- 出した拠点の危機の案内の数（確認用。List の Attribute の KyotenKikiKaisu）
kaisu.kyotenKikiKaisu = 0
-- 増援の来襲の知らせ（#330）の、届いた合図の数・台詞を待たせた数・出した数（確認用。List の Attribute）
kaisu.raishuAizuKaisu = 0
kaisu.raishuMachiKaisu = 0
kaisu.raishuKaisu = 0
-- 出した狙撃の知らせ（#478）の数（確認用。List の Attribute の SogekiShiraseKaisu）
kaisu.sogekiShiraseKaisu = 0
-- 出した策の成否の札（#472）の数（確認用。List の Attribute の SakuFudaKaisu）
kaisu.sakuFudaKaisu = 0
-- 出した総攻撃の知らせの数（確認用。List の Attribute の SokogekiKaisu）
kaisu.sokogekiKaisu = 0
-- 並びにある目標の指示の枠（#184。ほかの知らせで押し出さない。戦闘の外に出たらまとめて消す）と、出した回数（確認用の Attribute に書く）
local mokuhyoOf: { [Frame]: boolean } = {}
-- 残して出している目標の枠の記録（下の nokoshi。型の別名はローカルを増やさない）
type Nokoshi = {
	panel: Frame,
	title: TextLabel,
	text: string,
	nokori: number,
	miseta: number?,
	gire: boolean,
	ban: number,
	-- 足元の帯に見せているか（#182。見せたら秒数まで隠さない。段が進んで秒数を数え直す時も、見せたままにする）
	dete: boolean,
}
-- 今の段の目標を残して出している枠（#159 の PM判断 2026-11-17 22:58。段階の目標のあるステージの、戦闘の出撃メンバーの間だけ。
-- 1枠だけで、段が進んだら同じ枠の文を替える。mokuhyoOf にも入れる）
-- 枠は見えていた秒の合計が Config.luau の Mokuhyo 節の BunByo 秒に達したら消す（#201 の本人の依頼 2026-11-27）。nokori は
-- 見せておける残りの秒、miseta は見せ始めた時刻（隠れている間は nil）、gire は時間で消したか（枠が消えても、今の段の文は
-- text に覚えたままにする。nil に戻すと、届いた今の段の指示を Dankai.todokiOf が捨てる）、ban は消す予約の番号
local nokoshi: Nokoshi? = nil
-- 残して出している目標の文が次の段の文に替わった時刻（os.clock。#159 の PM判断 2026-11-19 09:45。この出撃でまだ替わって
-- いなければ nil。戦闘の出撃メンバーの間から外れたら忘れる）
local nokoshiSusunda: number? = nil
-- 並びに出している、新しい目標へゆずれる退避の知らせ（枠 → 上忍の表示名と、上忍のキャラクター ID。Dankai.taihiShiraseOf。
-- 台詞の話者と照らすのは ID。#424）
local taihiOf: { [Frame]: { name: string, jonin: string? } } = {}
-- 新しい目標へゆずって、出さなかった・消した退避の知らせの数（確認用。List の Attribute の TaihiYuzuri と SaigoTaihiYuzuri。
-- 最後にゆずった上忍の ID は SaigoTaihiYuzuriId、決めた時の材料は SaigoTaihiHandan。#424）
kaisu.taihiYuzuri = 0
-- ゆずるかを決めるまで出すのを待った退避の知らせの数（確認用。List の Attribute の TaihiMachi）
kaisu.taihiMachi = 0
-- 出すのを待っている退避の知らせ（上忍の表示名・上忍のキャラクター ID と、ゆずるか出すかを決める処理。決めたら dasu を nil にする）。
-- motsu は、待つ秒が過ぎた後も、その上忍の退避の台詞が順番を待っているので出さずに持っている（Dankai.taihiMotsuOf）。
-- motanai は、待つ秒の間に同じ上忍の次の知らせが届いたので持たない。dasuJikoku は、持っている知らせを出すと決めて
-- 確かめ直す時刻（os.clock。まだなら nil）
local taihiMachiChu: {
	{
		name: string,
		jonin: string?,
		dasu: (() -> ())?,
		motsu: boolean,
		motanai: boolean,
		dasuJikoku: number?,
		oto: HokokuOto.Oto?,
	}
} =
	{}
-- 退避の台詞の順番待ちの間、出さずに持った退避の知らせの数と、台詞が出ないまま順番待ちから外れて出した数と、出さずに
-- 捨てた数（確認用。List の Attribute の TaihiMotsu・TaihiMotsuDashita・TaihiMotsuSuteta）
kaisu.taihiMotsu = 0
kaisu.taihiMotsuDashita = 0
kaisu.taihiMotsuSuteta = 0
-- 待つ間に後から出た知らせで並びが埋まり、出さなかった退避の知らせの数（確認用。List の Attribute の TaihiOsare）
kaisu.taihiOsare = 0
kaisu.mokuhyoSuteta = 0
-- 段階の目標の指示の ID（Dankai.luau の表）
local DANKAI_MOKUHYO = Dankai.taishoOfMokuhyo()
kaisu.mokuhyoKaisu = 0
-- 目標の指示の見出しの色（明るい金。ミニマップの丸い強調と同じ系統）
local MOKUHYO_COLOR = Color3.fromRGB(255, 226, 120)

-- 秘計の知らせ（発動・打ち消し・期限切れ・失敗）の見出しと添える文と、置き場所の状態（置き場所は HikeiNoticeOrikaeshi.haichiOf が
-- 並びごと決める。#144 の PM判断 2026-11-14 11:00）
-- 知らせ 1 件の実描画の結果（文ごとに持つ。HikeiWaku の同じ名前の欄）
type Hakari = {
	ueTashi: number,
	ueNg: boolean,
	shiboriNg: { [number]: boolean },
	shiboriNgSubete: boolean,
	hakatta: number,
	motoNg: boolean,
	shiboriTashi: number,
	motoKagi: string?,
	akirame: boolean,
	eNg: boolean,
	eTashi: number,
	fNg: boolean,
	fTashi: number,
}
type HikeiWaku = {
	-- 保持の記録（HikeiNoticeHoji）の番号と、知らせの種類（HikeiNotice の kind）
	id: number,
	-- 当たるまで守る時刻（#287。予兆のある発動の近くにいて、知らせに yocho が付いたときだけ）
	kikenMade: number?,
	shurui: string,
	title: TextLabel,
	detail: TextLabel,
	-- 添える文（折り返す前）とその区切り
	bun: string,
	kugiri: { string }?,
	-- 見せているか（測っている間と保持している間は false）、消える途中か、保持しているか
	mieru: boolean,
	kieru: boolean,
	hoji: boolean,
	-- 今の置き場所の鍵（同じなら置き直さない）と、測り直したら古い読み取りを捨てる番号
	kagi: string?,
	token: number,
	-- 読ませる時間の残り（見せ始めたときの値）と、見せ始めた時刻。隠している間は減らさない
	nokori: number,
	miseta: number,
	-- 実描画の結果（HikeiNoticeOrikaeshi.HaichiKen と同じ）と測った回数。配置が変わったら忘れる
	ueTashi: number,
	ueNg: boolean,
	shiboriNg: { [number]: boolean },
	shiboriNgSubete: boolean,
	hakatta: number,
	-- 隠す前の透明度（隠している間だけ）
	mitame: { [Instance]: { [string]: number } }?,
	-- 保持したまま消すときの理由（省くと Afure）
	suteRiyu: string?,
	-- 集約の鍵（HikeiNoticeHoji.kagiOf。同じ操作・同じ結果の重複を、保持している知らせへまとめる）
	matomeKagi: string,
	-- 受け取ったばかりで、まだ表示枠も保持も決めていないか
	shin: boolean,
	-- 元の場所に 1 行ずつ置いたら実描画で入らなかったか、絞り・折り返しで実描画が見積もりより多かった行数、実描画で全文が
	-- 入ると確かめた元の場所の鍵（幅・倍率・文。同じなら、並びの中で動くだけのときは測り直さない）
	motoNg: boolean,
	shiboriTashi: number,
	motoKagi: string?,
	-- 字が入るかに関係なく、どの置き場所もやめたか（会話の枠との間を直せない・測り直しの上限。会話の枠が変わったら戻す）
	akirame: boolean,
	-- 比較用の候補 E（攻撃ボタンの下）に実描画で入らなかったか、添える文が見積もりより多かった行数
	eNg: boolean,
	eTashi: number,
	-- 比較用の候補 F（固定札の下・画面の中央）に実描画で入らなかったか、添える文が見積もりより多かった行数
	fNg: boolean,
	fTashi: number,
	-- 本人の操作の連番（サーバーが付けた知らせだけ）、だれの発動か、分類（分類を効かせる切り替えのときだけ）
	sousa: number?,
	dare: string?,
	-- 抑止の単位（HikeiNoticeSousa.taniOf。同じ発動者の同じ秘計）
	tani: string?,
	bunrui: HikeiNoticeHoji.Bunrui?,
	-- 秘計 ID と、本人が受けた効果が続いているのを 1 回でも確かめたか（HikeiNoticeHoji.owariOf）
	hikei: string?,
	keizokuMita: boolean,
	-- 本人の失敗の短い文（HikeiNotice.tanbunOf。無ければ nil）とその区切り、全文とその区切り、いま短い文にしているか
	-- （bun が tanbun。測っている・見えている間だけ。保持は全文で持つ）、短い文でも置けなかったか（配置か会話の枠が変わる
	-- まで試さない）、短い文へ替える前の全文の実描画の結果（全文へ戻すときに返す）、短い文で 1 回でも見せたか、短い文で
	-- 見えていた秒
	tanbun: string?,
	tanKugiri: { string }?,
	zenbun: string,
	zenKugiri: { string }?,
	tanbunChu: boolean,
	tanbunNg: boolean,
	zenJotai: Hakari?,
	tanMieta: boolean,
	tanYomi: number,
	-- 記録（HikeiNoticeHoji.shiraseOf）。受け取った時刻、置き場所、1 回でも見せたか、受け取ってから初めて見えるまでの秒、
	-- 見えていた秒（隠した間は入れない）、未解決に数えた理由、終わり方（省くと消え方から決める）
	uketa: number,
	basho: string,
	mietaKoto: boolean,
	machi: number,
	yomi: number,
	mk: string,
	owari: string?,
}
local orikaeshiOf: { [Frame]: HikeiWaku } = {}
-- 当たりまでの秒の付いた発動の知らせ（#287）が、当たるまで守る間か。守る間は、ほかの知らせに押し出されず、保持にも戻らず、
-- 並びの件数にも数えない（帯の 1 件の上に一時的に積む）。ステージやどの罠かでは分けない（知らせの yocho だけを見る）
function naibu.kikenChu(panel: Frame): boolean
	local labels = orikaeshiOf[panel]
	local made = labels and labels.kikenMade
	return made ~= nil and os.clock() < made
end
-- 新しい知らせに表示枠をゆずって隠している知らせ（古い知らせ → 新しい秘計の知らせ）。新しい知らせを実際に見せたら消し、
-- 新しい知らせが保持になったら戻す（新しい知らせがまだ出せないのに、読めていた知らせを消さない）
local yuzuriOf: { [Frame]: Frame } = {}
-- 予兆つきの知らせ（#287）のために、狭い配置で隠している急がない知らせ（#316。naibu.kikenKimeru）。yuzuriOf にも入れて、
-- ゆずって隠している知らせと同じに数えない（並びの件数・帯が使われているか・目標の枠の数え方）が、新しい知らせを見せても
-- 消さない（予兆つきの知らせが消えたら naibu.kikenKimeru が戻す）。値は戻した時に見せておく秒（ObiJun.kakushiOf。秘計の
-- 知らせは枠の記録の nokori で数えるので使わない）
naibu.kikenKakushi = {} :: { [Frame]: { nokori: number? } }
-- 出ている予兆つきの知らせの枠（いちばん新しいもの。当たりの後も、消えるまで。消えかけも。保持している・ゆずって隠している
-- 枠は数えない）。無ければ nil（#316）
function naibu.kikenWakuOf(): Frame?
	for _, panel in shown do
		local labels = orikaeshiOf[panel]
		if labels and labels.kikenMade ~= nil and not labels.hoji and not yuzuriOf[panel] then
			return panel
		end
	end
	return nil
end
-- 実描画で会話の枠との間が足りなかったときの直し（HikeiNoticeOrikaeshi.haichiOf の kaiwaOsu・kaiwaTashi。会話の枠・入力の
-- 配置が変わったら忘れる）
local kaiwaOsu = false
local kaiwaTashi = 0
local KAIWA_TASHI_MAX = 2
-- 知らせごとの記録（List の Attribute の ShiraseKiroku。新しい順）と、残す件数
local shiraseKiroku: { string } = {}
local KIROKU_MAX = 6
-- 上の置き場所（戦況の帯の下・会話の枠の上）へ移した知らせを入れる枠と、その倍率
local betsu: Frame
local betsuScale: UIScale
-- 保持の記録と、秘計の知らせに振る番号
local hojiJotai = HikeiNoticeHoji.new()
-- コマ単位の見張りの記録（HikeiNoticeKoma。記録だけ）と、動かしているか（比較・診断の間だけ。komaShindanWoMiru が決める）
local komaJotai = HikeiNoticeKoma.new()
local komaShindan = false
-- 押し出しを止めた回数（切り替え HikeiNoticeSousaMamoru）と、優先順で新しい知らせを待たせた回数（HikeiNoticeYusenJun）
kaisu.oshidashiTome = 0
kaisu.junMachi = 0
-- 見えている続いている結果の押し出しを止めた回数（切り替え HikeiNoticeKeizokuMamoru）と、本人の失敗を短い文で見せた数・
-- 短い文へ替えた数・全文へ戻した数（HikeiNoticeShippaiTanbun）
kaisu.keizokuTome = 0
kaisu.tanbunMiseta = 0
kaisu.tanbunKae = 0
kaisu.tanbunModoshi = 0
local hikeiId = 0
-- 本人の操作との対応づけの記録（HikeiNoticeSousa。切り替えが off の間は進めない）
local sousaJotai = HikeiNoticeSousa.new()
-- 候補 F が戦闘の視界の障害物に数える敵のフォルダ（Workspace。下忍の体と、上忍・首領の体）と、秘計の仕掛けや演出のフォルダ
local TEKI_FOLDER = { "Enemies", "JoninKotai" }
local SHIKAKE_FOLDER = { "Hikei", "BakuhatsuEnshutsu" }
-- 置き場所を決めている途中か（途中で呼ばれたら、終わってからもう一度決める）
local haichiChu = false
local haichiMouIchido = false
-- 1 件の知らせを測り直す回数の上限（超えたら上の置き場所と絞りをやめて保持する）
local HAKARI_MAX = 4

local remove: (panel: Frame) -> ()
local fadeOut: (panel: Frame) -> ()

-- 出しておける件数と、知らせ1件の幅。タッチの配置では読める大きさで出すので、件数を減らし、狭い画面では幅も狭める
local function maxNotices(): number
	-- 目標を残して出している間は、その1枠ぶん減らす（並びの高さを今までより伸ばさない）。時間で消した後は減らさない（#201）
	local current = nokoshi
	return Dankai.shiraseJogenOf(
		if Ui.shiraseTouchLayout().active
			then Config.TouchControls.HikeiNoticeMax
			else Ui.obiShiraseMax(MAX_NOTICES, Config.KaiwaObi.ShiraseMax),
		Dankai.nokoshiWakuOf(current ~= nil, current ~= nil and current.gire)
	)
end

local function noticeWidth(): number
	local layout = Ui.shiraseTouchLayout()
	local placement = layout.placement
	return if layout.active and placement then placement.hikeiNoticeWidth else WIDTH
end

function naibu.takasaOf(font: Enum.Font, moji: number): HikeiNoticeOrikaeshi.Hakaru
	return function(text: string, haba: number): number
		local box = if haba == math.huge then 4096 else math.max(haba - ORIKAESHI_YUTORI, 1)
		return TextService:GetTextSize(text, moji, font, Vector2.new(box, 4096)).Y
	end
end
local titleTakasaOf = naibu.takasaOf(Ui.Font.Heavy, Ui.TextSize.Large)
local detailTakasaOf = naibu.takasaOf(Ui.Font.Body, Ui.TextSize.Small)

local function kaku(name: string, value: any)
	if list:GetAttribute(name) ~= value then
		list:SetAttribute(name, value)
	end
end

local function kakuTanbun(id: number)
	kaku("ShippaiTanbun", `n={kaisu.tanbunMiseta} kae={kaisu.tanbunKae} modoshi={kaisu.tanbunModoshi} saigo={id}`)
end

local function kakuHoji()
	kaku("SaigoHoji", HikeiNoticeHoji.kirokuOf(hojiJotai, os.clock()))
	kaku("BunruiKiroku", HikeiNoticeHoji.bunruiKirokuOf(hojiJotai))
end

local function kakuKoma()
	kaku("KomaKiroku", HikeiNoticeKoma.kirokuOf(komaJotai))
	kaku("SaigoKoma", komaJotai.saigo)
	kaku("SaigoHojiMae", komaJotai.saigoHojiMae)
end

-- 拠点の固定札を今出しているか（LabelSentakuController が LocalPlayer の Attribute に書く、出している拠点 ID。出していなければ空）
function naibu.koteiFudaOf(): string
	local id = Players.LocalPlayer:GetAttribute(LabelSentaku.KOTEI_RESULT_ATTRIBUTE)
	return if type(id) == "string" then id else ""
end

-- 出している固定札の実描画の範囲（PlayerGui.KoteiFuda.Panel。出していなければ nil）
function naibu.koteiFudaJitsuOf(): TouchLayout.Rect?
	local gui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local screen = gui and gui:FindFirstChild("KoteiFuda")
	if not screen or not screen:IsA("ScreenGui") or not screen.Enabled then
		return nil
	end
	local panel = screen:FindFirstChild("Panel")
	if not panel or not panel:IsA("GuiObject") or not panel.Visible then
		return nil
	end
	local p, z = panel.AbsolutePosition, panel.AbsoluteSize
	return { x = p.X, y = p.Y, width = z.X, height = z.Y }
end

-- 固定札と同居させる比較用の配置（HikeiNoticeFuda）で、固定札を動かす先（実際のピクセルの左上。nil なら動かさない）を
-- LocalPlayer の Attribute に書く（LabelSentakuController が読んで置き直す）。FudaIdo は動かした先の範囲（動かさなければ空）
function naibu.fudaWoUgokasu(fuda: TouchLayout.Rect?)
	local player = Players.LocalPlayer
	local atai = if fuda then Vector2.new(fuda.x, fuda.y) else nil
	if player:GetAttribute(HikeiNoticeFuda.IDO_ATTRIBUTE) ~= atai then
		player:SetAttribute(HikeiNoticeFuda.IDO_ATTRIBUTE, atai)
	end
	kaku("FudaIdo", if fuda then string.format("%.1f,%.1f %.1fx%.1f", fuda.x, fuda.y, fuda.width, fuda.height) else "")
end

-- 比較用の切り替え（HikeiNotice.SHIKEN_ATTRIBUTE。窓口の SetHikeiNoticeShiken）が入っているか
local function shikenOf(komoku: string, kitei: boolean): boolean
	return HikeiNotice.shikenOf(Players.LocalPlayer:GetAttribute(HikeiNotice.SHIKEN_ATTRIBUTE[komoku]), kitei)
end

-- 候補 F が避ける、戦闘の視界の障害物（画面上の自分のキャラクター・近くの敵・秘計の仕掛けや演出。HUD と同じ座標の実際の
-- ピクセル）と、その記録（HikeiNoticeShikai.kirokuOf）。1 種類でも取れなければ障害物は nil（候補 F は置かない）。窓口の
-- SetScreenSize の仮の画面では、3D の描画は実際の窓のままなので、同じカメラ・同じ縦の画角で仮の大きさの画面へ映した見込みを
-- 使う（giji=1）。照準・攻撃や秘計の予兆の円は、今のゲームに表示が無いので取れない（torenai）。決めた瞬間の姿で、その後に
-- 動いた分は見ない
function naibu.shikaiOf(gamenHaba: number, gamenTakasa: number): ({ HikeiNoticeOrikaeshi.Buhin }?, string)
	local giji = typeof(Players.LocalPlayer:GetAttribute(SmallScreen.SIZE_ATTRIBUTE)) == "Vector2"
	local toreta: { [string]: number } = {}
	local camera = Workspace.CurrentCamera
	local character = Players.LocalPlayer.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not camera or not character or not root or not root:IsA("BasePart") then
		return nil, HikeiNoticeShikai.kirokuOf(toreta, giji)
	end
	local haba, takasa, ox, oy = gamenHaba, gamenTakasa, 0, 0
	if not giji then
		-- 実際の画面: 描画の座標（Viewport）から HUD の座標（GUI の inset を引いた座標）へのずれを、カメラの前の 1 点で測る
		local mae = camera.CFrame.Position + camera.CFrame.LookVector * 10
		local hud, byoga = camera:WorldToScreenPoint(mae), camera:WorldToViewportPoint(mae)
		haba, takasa = camera.ViewportSize.X, camera.ViewportSize.Y
		ox, oy = hud.X - byoga.X, hud.Y - byoga.Y
	end
	local fov = camera.FieldOfView
	local shogai: { HikeiNoticeOrikaeshi.Buhin } = {}
	local function tasu(name: string, cframe: CFrame, size: Vector3): boolean
		local ten: { HikeiNoticeShikai.Ten } = {}
		for _, kado in HikeiNoticeShikai.kadoOf(size.X, size.Y, size.Z) do
			local p = camera.CFrame:PointToObjectSpace(cframe:PointToWorldSpace(Vector3.new(kado.x, kado.y, kado.z)))
			table.insert(ten, { x = p.X, y = p.Y, z = p.Z })
		end
		local r = HikeiNoticeShikai.haniOf(ten, fov, haba, takasa)
		if not r then
			return false
		end
		table.insert(shogai, { name = name, rect = { x = r.x + ox, y = r.y + oy, width = r.width, height = r.height } })
		return true
	end
	local function tasuInstance(name: string, instance: Instance): boolean
		if instance:IsA("Model") then
			local cframe, size = instance:GetBoundingBox()
			return tasu(name, cframe, size)
		elseif instance:IsA("BasePart") then
			return tasu(name, instance.CFrame, instance.Size)
		end
		return false
	end
	toreta.Jibun = if tasuInstance("Jibun", character) then 1 else 0
	-- 近くの敵（味方の軍の上忍は入れない）
	local tekiKyori = Config.TouchControls.HikeiNoticeFTekiKyori
	for _, folderName in TEKI_FOLDER do
		local folder = Workspace:FindFirstChild(folderName)
		if not folder then
			continue
		end
		local kazu = toreta.Teki or 0
		for _, model in folder:GetChildren() do
			if
				model:IsA("Model")
				and model:GetAttribute("Gun") ~= PLAYER_GUN
				and (model:GetPivot().Position - root.Position).Magnitude <= tekiKyori
				and tasuInstance("Teki", model)
			then
				kazu += 1
			end
		end
		toreta.Teki = kazu
	end
	-- 秘計の仕掛けや演出（落石の岩・大火計の炎・大喝の波・兵糧庫の俵・爆発の輪）。フォルダは最初の発動で作られるので、
	-- 無ければ 0 個
	local shikake = 0
	for _, folderName in SHIKAKE_FOLDER do
		local folder = Workspace:FindFirstChild(folderName)
		for _, kodomo in if folder then folder:GetChildren() else {} do
			local nakami = if kodomo:IsA("Folder") then kodomo:GetChildren() else { kodomo }
			for _, each in nakami do
				if tasuInstance("Hikei", each) then
					shikake += 1
				end
			end
		end
	end
	toreta.Hikei = shikake
	local kiroku = HikeiNoticeShikai.kirokuOf(toreta, giji)
	if not HikeiNoticeShikai.zenbuOf(toreta) then
		return nil, kiroku
	end
	return shogai, kiroku
end

-- 表示中の枠（写し）と計測用の枠を分ける（#144 の PM判断 2026-11-14 15:51）。読めていた知らせを測り直す・新しい知らせに
-- 表示枠をゆずる間、本物の枠は今までどおり透明にして置き場所を実描画で測る（計測用）。その間は、隠す直前の姿の写しを
-- 同じ画面の位置に出しておき（表示中。並びの外の枠 Utsushi。入力は奪わない）、本物を見せる・保持する・消すのと同じ処理の中で
-- 写しを消す（読めていた知らせが 1 コマも隠れない）。写しは Attribute を持たない（Id・Jotai を数える確認に入らない）
local utsushiOya: Frame
local utsushiOf: { [Frame]: Frame } = {}
kaisu.utsushiKaisu = 0
-- 見えている知らせの、最後に実際に見えていたコマの範囲（毎コマ控える。写しの位置と大きさに使う）と、配置・倍率を切り替えて
-- いる途中か（その間の計測には写しを出さない）
local mietaHani: { [Frame]: TouchLayout.Rect } = {}
local utsushiTomeru = false
function naibu.utsushiKazuOf(): number
	local kazu = 0
	for _ in utsushiOf do
		kazu += 1
	end
	return kazu
end
local function utsushiKesu(panel: Frame)
	local utsushi = utsushiOf[panel]
	if utsushi then
		utsushiOf[panel] = nil
		utsushi:Destroy()
		kaku("UtsushiKazu", naibu.utsushiKazuOf())
	end
end

-- 知らせを出しておく秒。帯で出す札は文の長さで決め（ShiraseObi.byoOf）、ほかは Config.luau の Hikei 節の NoticeTime
function naibu.noticeByo(panel: Frame): number
	local bun = naibu.obi.bunOf(panel)
	return if bun then naibu.obiKeisan.byoOf(bun) else Config.Hikei.NoticeTime
end

-- 知らせを time 秒後（省くと noticeByo 秒後）に消す。出し直した（まとめた）知らせは、最後に出した
-- 時刻から数える。予兆つきの知らせのために隠している間（#316）は、戻した時に見せておく秒だけを替える（隠している間は減らさない）
local function scheduleFade(panel: Frame, time: number?)
	local jikan = time or naibu.noticeByo(panel)
	local kakushi = naibu.kikenKakushi[panel]
	if kakushi then
		require(ReplicatedStorage.Shared.ObiJun).kakushiNaosu(kakushi, jikan)
		return
	end
	local at = os.clock() + jikan
	panel:SetAttribute("KieruJikoku", at)
	task.delay(jikan, function()
		if panel:GetAttribute("KieruJikoku") == at then
			fadeOut(panel)
		end
	end)
end

-- 秘計の知らせを見えなくする（枠・帯・縁・文字を透明にする。レイアウトと文字の計測は走るので、置いて測ってから見せられる）。
-- 見せていたなら、読ませる時間の残りを覚えて、消す予約を止める（隠している間は減らさない）
local function kakusu(panel: Frame, labels: HikeiWaku)
	if labels.mieru then
		local now = os.clock()
		labels.nokori = HikeiNoticeHoji.yomuNokoriOf(labels.nokori, labels.miseta, now)
		labels.yomi += math.max(now - labels.miseta, 0)
		if labels.tanbunChu then
			labels.tanYomi += math.max(now - labels.miseta, 0)
		end
		labels.mieru = false
		panel:SetAttribute("KieruJikoku", nil)
	end
	if labels.mitame then
		return
	end
	local mitame: { [Instance]: { [string]: number } } = {}
	local function oboeru(object: Instance, props: { string })
		local mae: { [string]: number } = {}
		for _, prop in props do
			mae[prop] = (object :: any)[prop];
			(object :: any)[prop] = 1
		end
		mitame[object] = mae
	end
	oboeru(panel, { "BackgroundTransparency" })
	for _, child in panel:GetDescendants() do
		if child:IsA("TextLabel") then
			oboeru(child, { "TextTransparency", "TextStrokeTransparency" })
		elseif child:IsA("Frame") then
			oboeru(child, { "BackgroundTransparency" })
		elseif child:IsA("UIStroke") then
			oboeru(child, { "Transparency" })
		end
	end
	labels.mitame = mitame
end

-- 秘計の知らせ 1 件の記録（HikeiNoticeHoji.shiraseOf）。owari は終わり方（まだ終わっていなければ nil）。まだ有効かは、
-- その時に戦闘の出撃メンバーの間か（GekihaHyoji.isActive）で決める
function naibu.shiraseOf(labels: HikeiWaku, owari: string?): string
	local now = os.clock()
	return HikeiNoticeHoji.shiraseOf({
		id = labels.id,
		shurui = labels.shurui,
		basho = if labels.mietaKoto then labels.basho else "-",
		machi = if labels.mietaKoto then labels.machi else math.max(now - labels.uketa, 0),
		yomi = if owari then labels.yomi + (if labels.mieru then math.max(now - labels.miseta, 0) else 0) else nil,
		owari = owari,
		mikaiketsu = labels.mk,
		kasane = HikeiNoticeHoji.kasaneOf(hojiJotai, labels.id),
		yuko = GekihaHyoji.isActive(),
		sousa = labels.sousa,
		bunrui = if labels.bunrui then labels.bunrui.riyu else nil,
		tanbun = if labels.tanMieta
			then labels.tanYomi + (if labels.mieru and labels.tanbunChu then math.max(now - labels.miseta, 0) else 0)
			else nil,
	})
end

-- 隠した秘計の知らせを見せ、読ませる時間の残りで消す予約をする。初めて見せたときは、受け取ってから見えるまでの秒を記録し
-- （List の Attribute の SaigoMieta と、枠の Attribute の Machi）、この知らせに表示枠をゆずって隠していた古い知らせを消す
function naibu.miseru(panel: Frame, labels: HikeiWaku)
	local mitame = labels.mitame
	if mitame then
		for object, mae in mitame do
			for prop, value in mae do
				(object :: any)[prop] = value
			end
		end
		labels.mitame = nil
	end
	panel.Visible = true
	utsushiKesu(panel)
	panel:SetAttribute("Jotai", "Mieru")
	panel:SetAttribute("Basho", labels.basho)
	if not labels.mieru then
		labels.mieru = true
		labels.miseta = os.clock()
		scheduleFade(panel, labels.nokori)
	end
	if labels.tanbunChu and not labels.tanMieta then
		labels.tanMieta = true
		kaisu.tanbunMiseta += 1
		kakuTanbun(labels.id)
	end
	if not labels.mietaKoto then
		labels.mietaKoto = true
		labels.machi = math.max(labels.miseta - labels.uketa, 0)
		panel:SetAttribute("Machi", labels.machi)
		kaku("SaigoMieta", naibu.shiraseOf(labels, nil))
	end
	local furui: { Frame } = {}
	for mae, saki in yuzuriOf do
		-- 予兆つきの知らせのために隠している知らせは消さない（切らない。#316。消えたら naibu.kikenKimeru が戻す）
		if saki == panel and not naibu.kikenKakushi[mae] then
			table.insert(furui, mae)
		end
	end
	for _, mae in furui do
		yuzuriOf[mae] = nil
		local maeLabels = orikaeshiOf[mae]
		if maeLabels then
			maeLabels.owari = "Oshidashi"
		end
		if mae.Parent then
			remove(mae)
		end
	end
end

-- 秘計の知らせの枠と文字の大きさ。oru は折り返すか（折り返さなければ 1 行ずつ。入らない添える文の末尾は省かない。全文が
-- 入らない置き場所には、測ってから見せる決まりで出さない。#144 の PM判断 2026-11-14 の 1）
function naibu.katachiWoAteru(
	panel: Frame,
	labels: HikeiWaku,
	haba: number,
	takasa: number,
	titleTakasa: number,
	detailTakasa: number,
	bun: string,
	oru: boolean
)
	panel.Size = UDim2.fromOffset(haba, takasa)
	labels.title.Size = UDim2.new(1, -(STRIPE + 20), 0, titleTakasa)
	labels.detail.Position = UDim2.fromOffset(STRIPE + 10, TITLE_Y + titleTakasa)
	labels.detail.Size = UDim2.new(1, -(STRIPE + 20), 0, detailTakasa)
	labels.detail.Text = bun
	labels.title.TextWrapped = oru
	labels.detail.TextWrapped = oru
	labels.detail.TextTruncate = Enum.TextTruncate.None
end

-- 残して出す目標の枠ともう 1 段が、今の並びの場所に操作ボタンへ掛からずに入るか（#159 の PM判断 2026-11-19。
-- HikeiNoticeOrikaeshi.danAkiOf。今出している件数に関係なく、2 段を置いたと仮定した範囲で決める）。タッチの配置でなければ
-- 入る。確認用に List の Attribute の NiDanAki に書く（スマホの小さい画面では決まりに使わず、値だけ書く）
local niDanAki = true
-- 決め直して、変わったかを返す
function naibu.niDanKimeru(): boolean
	local layout = Ui.shiraseTouchLayout()
	local placement = if layout.active then layout.placement else nil
	local aki = true
	if placement then
		local scaler = list:FindFirstChild("TouchScale")
		local position = list.AbsolutePosition
		aki = HikeiNoticeOrikaeshi.danAkiOf({
			x = position.X,
			y = position.Y,
			haba = noticeWidth(),
			scale = if scaler and scaler:IsA("UIScale") then scaler.Scale else 1,
			narabiAida = GAP,
			dan = 2,
			kaiwa = Ui.shiraseKaiwaWaku(),
			aida = Config.KaiwaWaku.Aida,
			kaiwaOsu = kaiwaOsu,
			kaiwaTashi = kaiwaTashi,
			botan = (HikeiNoticeOrikaeshi.buhinOf(placement, nil, true)),
		})
	end
	local kawatta = aki ~= niDanAki
	niDanAki = aki
	list:SetAttribute("NiDanAki", aki)
	return kawatta
end

-- taihiMachiMiru（下で入れる。出すと決めた知らせを、少し置いて確かめ直すのに使う。目標の枠を時間で消した時にも呼ぶ）
local taihiMachiMiruAto: () -> ()

-- 残して出している目標の枠を、今見せるか決め直す（Dankai.nokoshiMieruOf。#159）。スマホの小さい画面のタッチの配置では、ほかの
-- 知らせが見えている間は隠し（並びを 1 段で使う。2 段目が操作ボタンに掛からないように）、消えたら戻す。タブレットの
-- タッチの配置では、2 段が操作ボタンに掛からずに入る（niDanAki）なら見せたままにし、入らない間はほかの知らせが見えている間だけ
-- 隠す（PM判断 2026-11-19）。隠しても枠は消さない（文と段の進みは今までどおり）。確認用に List の Attribute の NokoshiMieru に書く
-- 見せておく秒（#201 の本人の依頼 2026-11-27）もここで数える。見え始めたら残りの秒で消す予約をし、隠れたら見えていた分を
-- 残りから引いて予約をやめる（隠れている間は減らさない。Dankai.bunNokoriOf）。残りが尽きたら、ほかの知らせと同じに薄くして
-- 消す（fadeOut）。消した枠は、段が替わるか今の段の指示が届いたら nokoshiKimeru が出し直す。List の Attribute の
-- NokoshiJikanGire に時間で消したかを書き、消し始めたら NokoshiMieru は false にする
local function nokoshiMieruKimeru()
	local current = nokoshi
	if not current or not current.panel.Parent then
		list:SetAttribute("NokoshiMieru", false)
		return
	end
	local hoka = 0
	-- 当たりまでの予兆がある知らせ（罠・敵の秘計。#287）が出ているか（#302。狭い配置では、その間は残す枠を引っ込める。
	-- ほかの急がない知らせと同じく、当たりの後も消えるまで。#316 の naibu.kikenKimeru）
	local kiken = naibu.kikenWakuOf() ~= nil
	for _, panel in shown do
		local labels = orikaeshiOf[panel]
		if
			Dankai.nokoshiKazoeruOf(
				labels ~= nil and labels.hoji == true,
				yuzuriOf[panel] ~= nil,
				panel == current.panel
			)
		then
			hoka += 1
		end
	end
	local mieru = Dankai.nokoshiMieruOf(Ui.shiraseTouchLayout().active, Ui.isSumaho(), niDanAki, hoka)
	-- 足元の帯は 1 本・1 つずつ（#182 の PM判断 2026-11-29）。帯を使う画面では、帯が空いていて待っている知らせが無い
	-- ときだけ見せ始め、見せたら秒数まで隠さない（ObiKanri.nokoshiYoi。帯を使わない画面ではいつも true）
	mieru = mieru and require(script.Parent.Parent.ObiKanri).nokoshiYoi(current.dete or current.gire, hoka, kiken)
	current.dete = mieru
	if current.panel.Visible ~= mieru then
		current.panel.Visible = mieru
	end
	if current.gire then
		-- 時間で消している途中（薄くなっていく間）。数え直さない
		mieru = false
	elseif mieru and current.miseta == nil then
		current.miseta = os.clock()
		current.ban += 1
		local ban = current.ban
		task.delay(current.nokori, function()
			if nokoshi ~= current or current.ban ~= ban or current.gire then
				return
			end
			current.nokori = 0
			current.miseta = nil
			current.gire = true
			list:SetAttribute("NokoshiJikanGire", true)
			list:SetAttribute("NokoshiMieru", false)
			fadeOut(current.panel)
			-- 文が消えたら、ゆずりもそこで終える。台詞の順番待ちで持っている退避の知らせを出す（Dankai.taihiMotsuOwariOf の waku）
			taihiMachiMiruAto()
		end)
	elseif not mieru and current.miseta ~= nil then
		current.nokori = Dankai.bunNokoriOf(current.nokori, current.miseta, os.clock())
		current.miseta = nil
		current.ban += 1
	end
	list:SetAttribute("NokoshiMieru", mieru)
end

-- 上忍 jonin（知らせの上忍のキャラクター ID。GundanNotice の jonin）の退避の知らせを、今、進んだばかりの段の新しい目標へ
-- ゆずるか（Dankai.taihiYuzuruOf。#159 の PM判断 2026-11-19 09:45）。残す枠ともう 1 段が入らないタッチの配置で、段が進んでから
-- 少しの間、会話の枠がその退避を説明している間だけ
-- 会話の枠が、上忍 jonin の一時退避を今説明しているか（Dankai.taihiSetsumeiOf。出している台詞は SerifuIma）。話者と知らせの
-- 上忍は、今の言語に解く前の ID どうしで比べる（#424。表示名は言語で変わる）
local function taihiSetsumeiIma(jonin: string?): boolean
	local ima = SerifuIma.get()
	return Dankai.taihiSetsumeiOf(ima ~= nil and TaihiSerifu.isTaihi(ima.id), if ima then ima.speaker else nil, jonin)
end

local function taihiYuzuruIma(jonin: string?): boolean
	local susunda = nokoshiSusunda
	local current = nokoshi
	-- 目標の枠を時間で消した後は、ゆずらせない（守る枠が無い。#201）
	return Dankai.taihiYuzuruOf(
		Ui.shiraseTouchLayout().active,
		Ui.isSumaho(),
		niDanAki,
		Dankai.nokoshiWakuOf(current ~= nil, current ~= nil and current.gire),
		if susunda then os.clock() - susunda else nil,
		taihiSetsumeiIma(jonin)
	)
end

-- 上忍 jonin の一時退避の台詞が、会話の枠の順番を待っているか（SerifuIma の順番待ち）。待ちの期限を過ぎた台詞は、
-- 番が来ても出ない（TaihiSerifu.kigenGire）ので数えない
function naibu.taihiSerifuMachiIma(jonin: string?): boolean
	local now = os.clock()
	for _, each in SerifuIma.machi() do
		if
			Dankai.taihiSetsumeiOf(TaihiSerifu.isTaihi(each.id), each.speaker, jonin)
			and not TaihiSerifu.kigenGire(each.id, each.at, now)
		then
			return true
		end
	end
	return false
end

-- 待っていた退避の知らせを、待つ秒が過ぎても出さずに持っておくか（Dankai.taihiMotsuOf。#159 の PM判断 2026-11-19 11:45）
function naibu.taihiMotsuIma(jonin: string?): boolean
	local susunda = nokoshiSusunda
	local current = nokoshi
	return Dankai.taihiMotsuOf(
		Ui.shiraseTouchLayout().active,
		Ui.isSumaho(),
		niDanAki,
		Dankai.nokoshiWakuOf(current ~= nil, current ~= nil and current.gire),
		if susunda then os.clock() - susunda else nil,
		naibu.taihiSerifuMachiIma(jonin)
	)
end

-- 退避の知らせをゆずるか出すかを決めた時の材料を、確認用に List の Attribute の SaigoTaihiHandan へ書く（#424。ASCII だけ。
-- どの条件で決まったかを後から読む）。kekka は決めた結果（Yuzuru ゆずった・Dasu 出す・Motsu 台詞の順番待ちで持つ）、jonin は
-- 知らせの上忍の ID、washa と serifu は出している台詞の話者の ID と台詞 ID、taihi はその台詞が一時退避の文か、machi は
-- その上忍の退避の台詞が順番を待っているか、残りは Dankai.taihiYuzuruOf に渡す値（keika は段が進んでからの秒）
function naibu.taihiHandanKaku(kekka: string, jonin: string?)
	local ima = SerifuIma.get()
	local susunda = nokoshiSusunda
	local current = nokoshi
	local function maru(value: boolean): string
		return if value then "1" else "0"
	end
	list:SetAttribute(
		"SaigoTaihiHandan",
		string.format(
			"%s jonin=%s washa=%s serifu=%s taihi=%s machi=%s touch=%s sumaho=%s niDan=%s waku=%s keika=%s",
			kekka,
			jonin or "-",
			if ima then ima.speaker else "-",
			if ima then ima.id else "-",
			maru(ima ~= nil and TaihiSerifu.isTaihi(ima.id)),
			maru(naibu.taihiSerifuMachiIma(jonin)),
			maru(Ui.shiraseTouchLayout().active),
			maru(Ui.isSumaho()),
			maru(niDanAki),
			maru(Dankai.nokoshiWakuOf(current ~= nil, current ~= nil and current.gire)),
			if susunda then string.format("%.2f", os.clock() - susunda) else "-"
		)
	)
end

-- 退避の知らせを、その上忍の退避の台詞・進んだ段の新しい目標へゆずった。ゆずった札の音 oto（まだ鳴らしていなければ）は、
-- ゆずった先が画面に出ているこの時に鳴らす（#382。札を出さなくても退避は画面に出ているので、撃破の歓声を消さない。#381 の
-- 「情報が画面に出た時に鳴らす」）。name は上忍の表示名（今の言語）、jonin は上忍のキャラクター ID（言語で変わらない。#424）
local function taihiYuzuriKaku(name: string, jonin: string?, oto: HokokuOto.Oto?)
	kaisu.taihiYuzuri += 1
	naibu.taihiHandanKaku("Yuzuru", jonin)
	list:SetAttribute("TaihiYuzuri", kaisu.taihiYuzuri)
	list:SetAttribute("SaigoTaihiYuzuri", name)
	list:SetAttribute("SaigoTaihiYuzuriId", jonin or "")
	if oto then
		HokokuOtoKanri.hyoji(oto, GekihaHyoji.isActive())
	end
end

-- 出すのを待っている退避の知らせを確かめる（台詞が替わった・順番待ちが変わった・並びを置き直した後）。
-- - 待つ秒の間: ゆずらないと決まったらすぐ出す（Dankai.taihiSuguOf。退避の台詞の枠が置かれた後に 2 段が入るタブレットの
--   タッチの配置）
-- - 持っている間（motsu）: 台詞の番が来たらゆずり、台詞が出ないまま順番待ちから外れたら出す（Dankai.taihiMotsuOwariOf）。
--   目標の枠が時間で消えたら（#201）、台詞の番を待たずに出す（ゆずる相手がいない。枠を消した時にここを呼ぶ）。
--   出すと決まっても、待つ秒（TaihiMachiByo）だけ置いて確かめ直してから出す。台詞が順番待ちから外れる理由（その上忍の
--   最終離脱の台詞が届いた・戦闘の外へ出た）と一緒に届く次の知らせ・フェーズの移りが、受け取る順で後になることがあり、
--   すぐ出すと「一時退避」が「撃破」の直前やリザルトの手前に出る（コードの読み。Studio では再現していない）
local function taihiMachiMiru()
	if #taihiMachiChu == 0 then
		return
	end
	for _, machi in table.clone(taihiMachiChu) do
		local dasu = machi.dasu
		if not dasu then
			continue
		end
		if machi.motsu then
			local waku = nokoshi
			local owari = Dankai.taihiMotsuOwariOf(
				taihiSetsumeiIma(machi.jonin),
				naibu.taihiSerifuMachiIma(machi.jonin),
				GekihaHyoji.isActive(),
				Dankai.nokoshiWakuOf(waku ~= nil, waku ~= nil and waku.gire)
			)
			if owari == "Motsu" then
				machi.dasuJikoku = nil
				continue
			end
			if owari == "Dasu" then
				local jikoku = machi.dasuJikoku
				if not jikoku then
					machi.dasuJikoku = os.clock() + Config.Dankai.TaihiMachiByo
					task.delay(Config.Dankai.TaihiMachiByo + 0.02, taihiMachiMiruAto)
					continue
				elseif os.clock() < jikoku then
					continue
				end
			end
			machi.dasu = nil
			local index = table.find(taihiMachiChu, machi)
			if index then
				table.remove(taihiMachiChu, index)
			end
			if owari == "Yuzuru" then
				taihiYuzuriKaku(machi.name, machi.jonin, machi.oto)
			elseif owari == "Suteru" then
				kaisu.taihiMotsuSuteta += 1
				list:SetAttribute("TaihiMotsuSuteta", kaisu.taihiMotsuSuteta)
			elseif owari == "Dasu" then
				kaisu.taihiMotsuDashita += 1
				list:SetAttribute("TaihiMotsuDashita", kaisu.taihiMotsuDashita)
				dasu()
			end
		elseif Dankai.taihiSuguOf(Ui.isSumaho(), niDanAki, taihiSetsumeiIma(machi.jonin)) then
			machi.dasu = nil
			dasu()
		end
	end
end

taihiMachiMiruAto = taihiMachiMiru

-- 持っている退避の知らせ（motsu）を出さずに捨てる。name を渡すとその上忍の分だけ（同じ上忍の後の知らせが届いた。再出撃・
-- 予備兵なし・撤退・撃破が今の様子を伝える。jonin は後の知らせの上忍のキャラクター ID で、同じ上忍かは
-- GundanNotice.onajiJonin が ID で比べる。#424）、渡さなければ全部（戦闘の出撃メンバーの間から外れた）。
-- 待つ秒の間の知らせ（まだ持っていない）は捨てず、持たない印だけを付ける（今までどおり待つ秒の後に出すか決める。
-- 印が無いと、次の知らせの後から持ち始めて、台詞の期限切れで古い「一時退避」を「予備兵なし」の後に出した。
-- 2026-11-19 の Studio）
function naibu.taihiMotsuSuteru(name: string?, jonin: string?)
	for index = #taihiMachiChu, 1, -1 do
		local machi = taihiMachiChu[index]
		if name ~= nil and not GundanNotice.onajiJonin(machi.jonin, machi.name, jonin, name) then
			continue
		end
		if machi.motsu then
			machi.dasu = nil
			table.remove(taihiMachiChu, index)
			kaisu.taihiMotsuSuteta += 1
			list:SetAttribute("TaihiMotsuSuteta", kaisu.taihiMotsuSuteta)
		elseif name ~= nil then
			machi.motanai = true
		end
	end
end

-- 並びに出している退避の知らせを、ゆずるなら消す（薄くせずにすぐ消す。消える途中の知らせと目標が 2 段で並ばないように）。
-- 知らせ・段の進み・退避の台詞は届く順が決まっていないので、段が進んだ・台詞が替わった・並びを置き直した後に毎回確かめる
local function taihiYuzuriMiru()
	local kesu: { Frame } = {}
	for panel, taihi in taihiOf do
		if panel.Parent and taihiYuzuruIma(taihi.jonin) then
			table.insert(kesu, panel)
		end
	end
	for _, panel in kesu do
		-- 消す途中の並べ直しが先に消していたら数えない
		local taihi = taihiOf[panel]
		if taihi then
			taihiOf[panel] = nil
			-- まだ見えずに音を鳴らしていなかった札なら、ここで鳴らす（見えて鳴らした札は otoOf から外してある）
			taihiYuzuriKaku(taihi.name, taihi.jonin, naibu.otoOf[panel])
			remove(panel)
		end
	end
end

local haichi: (dashita: Frame?) -> ()

-- 見えている会話の枠の実物（PlayerGui.BattleSerifu.Panel・PlayerGui.Dialogue.Panel。KaiwaMado の枠）の範囲（AbsolutePosition・
-- AbsoluteSize）。見つからなければ、Ui.kaiwaWaku の計算値を外向きに丸めた範囲（会話の枠を出していなければ空）
local KAIWA_GUI = { "BattleSerifu", "Dialogue" }
local function kaiwaJitsuOf(): { TouchLayout.Rect }
	local kaiwa = Ui.shiraseKaiwaWaku()
	if not kaiwa then
		return {}
	end
	local jitsu: { TouchLayout.Rect } = {}
	local playerGui = list:FindFirstAncestorOfClass("PlayerGui")
	if playerGui then
		for _, name in KAIWA_GUI do
			local screen = playerGui:FindFirstChild(name)
			local waku = if screen then screen:FindFirstChild("Panel") else nil
			if
				screen
				and screen:IsA("ScreenGui")
				and screen.Enabled
				and waku
				and waku:IsA("GuiObject")
				and waku.Visible
			then
				local position, size = waku.AbsolutePosition, waku.AbsoluteSize
				table.insert(jitsu, { x = position.X, y = position.Y, width = size.X, height = size.Y })
			end
		end
	end
	if #jitsu == 0 then
		table.insert(jitsu, HikeiNoticeOrikaeshi.marumeOf(kaiwa, true))
	end
	return jitsu
end

-- 知らせの枠の実描画の範囲（AbsolutePosition・AbsoluteSize。丸めない）と、見えている会話の枠の実物の間のいちばん小さい値と、
-- その会話の枠。会話の枠を出していなければ math.huge（#144 の PM判断 2026-11-14 の 6。計算値でなく実物どうしを比べる）
function naibu.kaiwaAidaOf(panel: Frame): (number, TouchLayout.Rect?)
	local position, size = panel.AbsolutePosition, panel.AbsoluteSize
	local saisho, aite = math.huge, nil :: TouchLayout.Rect?
	for _, r in kaiwaJitsuOf() do
		local aida = math.max(
			math.max(r.x - (position.X + size.X), position.X - (r.x + r.width)),
			math.max(r.y - (position.Y + size.Y), position.Y - (r.y + r.height))
		)
		if aida < saisho then
			saisho, aite = aida, r
		end
	end
	return saisho, aite
end
-- 実物どうしの間が足りているか（小数の誤差だけ許す。7.857 は足りない）
function naibu.kaiwaOkOf(aida: number): boolean
	return aida >= Config.KaiwaWaku.Aida - 1e-3
end

-- 見えている知らせ panel を計測のために隠す直前に、今の姿の写しを同じ画面の位置に出す（utsushiKesu で消す）。今の位置が
-- 会話の枠に重なっているなら出さない（会話を覆わない。そのときは今までどおり測る間だけ隠れる。UtsushiNashiKaisu に数える）
local function utsushiOku(panel: Frame)
	if utsushiOf[panel] or not panel.Visible or not panel.Parent then
		return
	end
	-- 配置・倍率が切り替わった直後は出さない（古い姿を新しい配置に置かない）。見えていたコマの控えが無いときも出さない
	local moto = mietaHani[panel]
	if utsushiTomeru or not moto then
		kaku("UtsushiHaichiNashiKaisu", ((list:GetAttribute("UtsushiHaichiNashiKaisu") :: number?) or 0) + 1)
		return
	end
	-- 位置と大きさは、最後に実際に見えていたコマの本物の範囲（並びへ新しい知らせが入って動いた後の座標は使わない）
	local kaiwaAida = math.huge
	for _, r in kaiwaJitsuOf() do
		kaiwaAida = math.min(
			kaiwaAida,
			math.max(
				math.max(r.x - (moto.x + moto.width), moto.x - (r.x + r.width)),
				math.max(r.y - (moto.y + moto.height), moto.y - (r.y + r.height))
			)
		)
	end
	if kaiwaAida < 0 then
		kaku("UtsushiNashiKaisu", ((list:GetAttribute("UtsushiNashiKaisu") :: number?) or 0) + 1)
		return
	end
	local position = Vector2.new(moto.x, moto.y)
	local haba = panel.Size.X.Offset
	local scale = if haba > 0 and moto.width > 0 then moto.width / haba else 1
	local genten = utsushiOya.AbsolutePosition
	local waku = Ui.create("Frame", {
		Name = "Utsushi",
		Position = UDim2.fromOffset(math.round(position.X - genten.X), math.round(position.Y - genten.Y)),
		Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		Active = false,
	}) :: Frame
	Ui.create("UIScale", { Name = "Scale", Scale = scale, Parent = waku })
	local naka = panel:Clone()
	for name in naka:GetAttributes() do
		naka:SetAttribute(name, nil)
	end
	naka.Name = "Naka"
	naka.AnchorPoint = Vector2.zero
	naka.Position = UDim2.fromOffset(0, 0)
	naka.Active = false
	naka.Visible = true
	naka.Parent = waku
	waku.Parent = utsushiOya
	utsushiOf[panel] = waku
	kaisu.utsushiKaisu += 1
	kaku("UtsushiKaisu", kaisu.utsushiKaisu)
	kaku(
		"SaigoUtsushi",
		string.format(
			"%d,%d %.1fx%.1f moto=%.1f,%.1f %.1fx%.1f",
			waku.Position.X.Offset + genten.X,
			waku.Position.Y.Offset + genten.Y,
			panel.Size.X.Offset * scale,
			panel.Size.Y.Offset * scale,
			moto.x,
			moto.y,
			moto.width,
			moto.height
		)
	)
	kaku("UtsushiKazu", naibu.utsushiKazuOf())
end

-- 実描画で会話の枠との間が Config.luau の KaiwaWaku 節の Aida に足りなかった知らせの直し方を覚える（次の haichi で効く）。
-- 上の置き場所はやめる。並びの知らせは、枠より上に残っていたなら枠の下へ寄せ、寄せた先でも足りなければ足りない分だけ下げる。
-- 下げても足りなければ（KAIWA_TASHI_MAX）、この知らせはどこにも置かない（保持する）
function naibu.kaiwaWoNaosu(panel: Frame, labels: HikeiWaku, basho: string, aida: number, kaiwa: TouchLayout.Rect?)
	if basho == "E" then
		labels.eNg = true
		return
	end
	if basho == "F" then
		labels.fNg = true
		return
	end
	if basho == "Ue" or not kaiwa then
		labels.ueNg = true
		return
	end
	if panel.AbsolutePosition.Y + panel.AbsoluteSize.Y <= kaiwa.y + 1 and not kaiwaOsu then
		kaiwaOsu = true
	elseif kaiwaTashi < KAIWA_TASHI_MAX then
		kaiwaTashi = math.min(kaiwaTashi + math.max(math.ceil(Config.KaiwaWaku.Aida - aida), 1), KAIWA_TASHI_MAX)
	else
		labels.motoNg, labels.ueNg, labels.shiboriNgSubete = true, true, true
		labels.eNg = true
		labels.fNg = true
		labels.akirame = true
	end
end

-- 秘計の知らせを、透明のまま置いた次のコマに実描画で確かめてから見せる（元の場所・上の置き場所・絞りのどれも。#144 の
-- PM判断 2026-11-14 の 1・6）。見せる条件は、(1) 見出しと添える文の全文が入っている（TextFits。文字は縮めず、末尾も省かない）
-- (2) 絞りは添える文の実際の行数が上限まで (3) 実描画の範囲が操作ボタンに掛からない（絞り・上は Gap - 1 以上あく）
-- (4) 実描画の範囲と会話の枠の間が、描画後の座標で Aida 以上。入りきらなければ（見積もりと実描画は 1〜2 行ずれることが
-- ある）見せずに、元の場所はやめて次の候補へ、上の置き場所は 1 行ぶん高くして、絞りは実際の行数ぶん高くして（上限を超える
-- なら・もう高くしたならその幅をやめて）、置き場所を決め直す（切れた姿を先に見せない）。scale は並びの倍率、gap は操作
-- ボタンとの間、ichiban は並びのいちばん上の秘計の知らせか（確認用の Attribute に実描画の値を足す）
function naibu.hakaru(
	panel: Frame,
	labels: HikeiWaku,
	h: HikeiNoticeOrikaeshi.Haichi,
	botan: { HikeiNoticeOrikaeshi.Buhin },
	scale: number,
	gap: number,
	ichiban: boolean,
	orikaeshi: string,
	okiba: string,
	saigo: string,
	motoKagi: string
)
	local token = labels.token
	task.spawn(function()
		RunService.Heartbeat:Wait()
		RunService.Heartbeat:Wait()
		if labels.token ~= token or orikaeshiOf[panel] ~= labels or not panel.Parent then
			return
		end
		local position, size = panel.AbsolutePosition, panel.AbsoluteSize
		local fits = labels.title.TextFits and labels.detail.TextFits
		-- 添える文の実際の行数。TextBounds は並びの倍率を掛けた後の実際のピクセル（倍率 6/7 の 1 行は 12.0）
		local ichi = detailTakasaOf(labels.bun, math.huge) * scale
		local gyo = if ichi > 0 then math.round(labels.detail.TextBounds.Y / ichi) else 0
		-- いちばん近い操作ボタンとの間（実描画の範囲）
		local hani = { x = position.X, y = position.Y, width = size.X, height = size.Y }
		local nokori, namae = math.huge, "-"
		for _, b in botan do
			local r = b.rect
			local aida = math.max(
				math.max(r.x - (hani.x + hani.width), hani.x - (r.x + r.width)),
				math.max(r.y - (hani.y + hani.height), hani.y - (r.y + r.height))
			)
			if aida < nokori then
				nokori, namae = aida, b.name
			end
		end
		-- 候補 E・F は、操作ボタン・ほかの HUD・移動スティックを出す範囲・ほかの知らせの全部と Aida 以上あく（sakeru を渡す）
		local betsuKoho = h.basho == "E" or h.basho == "F"
		local botanOk = nokori
			>= (if h.basho == "Moto" then 0 elseif betsuKoho then Config.KaiwaWaku.Aida - 1e-3 else gap - 1)
		local kaiwaAida, kaiwaAite = naibu.kaiwaAidaOf(panel)
		local kaiwaOk = naibu.kaiwaOkOf(kaiwaAida)
		-- 候補 F は、実描画の範囲が戦闘の視界の障害物に重ならない（障害物が取れなければ通さない）。測った瞬間の姿で確かめ直す
		local shikaiOk = true
		if h.basho == "F" then
			local gamen = Ui.safeAreaSize()
			local shogai, kiroku = naibu.shikaiOf(gamen.X, gamen.Y)
			local ataru: { string } = {}
			for _, b in shogai or {} do
				if TouchLayout.overlaps(hani, b.rect) and not table.find(ataru, b.name) then
					table.insert(ataru, b.name)
				end
			end
			shikaiOk = shogai ~= nil and #ataru == 0
			kaku("FShikai", kiroku)
			kaku(
				"FShikaiJitsu",
				string.format(
					"%s @%.1f,%.1f %.1fx%.1f",
					if not shogai then "Fumei" elseif #ataru == 0 then "Nashi" else table.concat(ataru, ","),
					hani.x,
					hani.y,
					hani.width,
					hani.height
				)
			)
		end
		local ok = fits and botanOk and kaiwaOk and shikaiOk
		labels.hakatta += 1
		if h.basho == "Moto" then
			if not fits or not botanOk then
				labels.motoNg = true
			end
		elseif h.basho == "Shiboru" then
			local gyoMax = Config.TouchControls.HikeiNoticeShiboriGyoMax
			ok = ok and gyo <= gyoMax
			if not botanOk or gyo > gyoMax then
				labels.shiboriNg[h.haba] = true
			elseif not fits then
				if labels.shiboriTashi == 0 and gyo > h.detailGyo then
					labels.shiboriTashi = gyo - h.detailGyo
				else
					labels.shiboriNg[h.haba] = true
				end
			end
		elseif h.basho == "E" then
			if not botanOk then
				labels.eNg = true
			elseif not fits then
				if labels.eTashi == 0 then
					labels.eTashi = 1
				else
					labels.eNg = true
				end
			end
		elseif h.basho == "F" then
			if not botanOk or not shikaiOk then
				labels.fNg = true
			elseif not fits then
				if labels.fTashi == 0 then
					labels.fTashi = 1
				else
					labels.fNg = true
				end
			end
		elseif not botanOk then
			labels.ueNg = true
		elseif not fits then
			if labels.ueTashi == 0 then
				labels.ueTashi = 1
			else
				labels.ueNg = true
			end
		end
		if fits and botanOk and not kaiwaOk then
			naibu.kaiwaWoNaosu(panel, labels, h.basho, kaiwaAida, kaiwaAite)
		end
		if not ok and labels.hakatta >= HAKARI_MAX then
			labels.akirame = labels.akirame or not labels.motoNg
			labels.motoNg = true
			labels.ueNg = true
			labels.shiboriNgSubete = true
			labels.eNg = true
			labels.fNg = true
		end
		if ichiban then
			local jitsu = string.format(
				"%.1f/%.1f %s/%s",
				labels.title.TextBounds.Y,
				labels.detail.TextBounds.Y,
				tostring(labels.title.TextFits),
				tostring(labels.detail.TextFits)
			)
			if h.basho == "Shiboru" then
				kaku(
					"SaigoOrikaeshi",
					string.format("%s | %.1fx%.1f %s %s:%.1f", orikaeshi, size.X, size.Y, jitsu, namae, nokori)
				)
			elseif h.basho == "Ue" or betsuKoho then
				kaku(
					"SaigoOkiba",
					string.format("%s | %.1f,%.1f %.1fx%.1f %s", okiba, position.X, position.Y, size.X, size.Y, jitsu)
				)
			end
			kaku(
				"SaigoHaichi",
				string.format(
					"%s | %.1f,%.1f %.1fx%.1f %s gyo=%d %s kaiwa=%s botan=%s:%.1f",
					saigo,
					position.X,
					position.Y,
					size.X,
					size.Y,
					jitsu,
					gyo,
					if ok then "Miseru" else "Yarinaoshi",
					if kaiwaAida == math.huge then "-" else string.format("%.3f", kaiwaAida),
					namae,
					if nokori == math.huge then 0 else nokori
				)
			)
		end
		if ok then
			if h.basho == "Moto" then
				labels.motoKagi = motoKagi
			end
			naibu.miseru(panel, labels)
		else
			labels.kagi = nil
			haichi()
		end
	end)
end

-- 見えたまま並びの中で動いた元の場所の知らせ（測り直さない）を、動いた後のコマに会話の枠との間だけ確かめる。足りなければ
-- 直し方を覚えて、置き場所を決め直す（その中で先に透明にしてから動かす）
function naibu.kaiwaAtoMiru(panel: Frame, labels: HikeiWaku)
	if not Ui.shiraseKaiwaWaku() then
		return
	end
	local token = labels.token
	task.spawn(function()
		RunService.Heartbeat:Wait()
		RunService.Heartbeat:Wait()
		if labels.token ~= token or orikaeshiOf[panel] ~= labels or not panel.Parent or not labels.mieru then
			return
		end
		local aida, aite = naibu.kaiwaAidaOf(panel)
		if naibu.kaiwaOkOf(aida) then
			return
		end
		naibu.kaiwaWoNaosu(panel, labels, "Moto", aida, aite)
		labels.kagi = nil
		labels.motoKagi = nil
		haichi()
	end)
end

-- 保持している知らせが、秒の目安（Config.luau の TouchControls 節の HikeiNoticeHojiMax）に達したときの扱いを予約する。緊急性の
-- 低い知らせ（発動）は捨てる（Kigen）。重要な知らせ（失敗・打ち消し・期限切れ）は捨てずに、未解決（Jikan）に数えて保持を
-- 続ける（#144 の PM判断 2026-11-14 の 2）
function naibu.hojiTokei(panel: Frame, labels: HikeiWaku)
	local max = Config.TouchControls.HikeiNoticeHojiMax
	local nokori = HikeiNoticeHoji.nokoriOf(hojiJotai, labels.id, os.clock(), max) or 0
	task.delay(nokori + 0.05, function()
		if orikaeshiOf[panel] ~= labels or not labels.hoji then
			return
		end
		local now = os.clock()
		if table.find(HikeiNoticeHoji.kigenOf(hojiJotai, now, max), labels.id) then
			labels.suteRiyu = "Kigen"
			remove(panel)
		elseif
			table.find(HikeiNoticeHoji.mikaiketsuOf(hojiJotai, now, max), labels.id)
			and HikeiNoticeHoji.mikaiketsuNi(hojiJotai, labels.id, now)
		then
			labels.mk = "Jikan"
			panel:SetAttribute("Mikaiketsu", labels.mk)
			kakuHoji()
		end
	end)
end

-- 知らせの実描画の結果を取り出す・入れる（全文と短い文で別々に持つ。HikeiNoticeShippaiTanbun）
function naibu.hakariOf(labels: HikeiWaku): Hakari
	return {
		ueTashi = labels.ueTashi,
		ueNg = labels.ueNg,
		shiboriNg = labels.shiboriNg,
		shiboriNgSubete = labels.shiboriNgSubete,
		hakatta = labels.hakatta,
		motoNg = labels.motoNg,
		shiboriTashi = labels.shiboriTashi,
		motoKagi = labels.motoKagi,
		akirame = labels.akirame,
		eNg = labels.eNg,
		eTashi = labels.eTashi,
		fNg = labels.fNg,
		fTashi = labels.fTashi,
	}
end
function naibu.hakariNashi(): Hakari
	return {
		ueTashi = 0,
		ueNg = false,
		shiboriNg = {},
		shiboriNgSubete = false,
		hakatta = 0,
		motoNg = false,
		shiboriTashi = 0,
		motoKagi = nil,
		akirame = false,
		eNg = false,
		eTashi = 0,
		fNg = false,
		fTashi = 0,
	}
end
function naibu.hakariWoAteru(labels: HikeiWaku, h: Hakari)
	labels.ueTashi, labels.ueNg, labels.shiboriNg, labels.shiboriNgSubete =
		h.ueTashi, h.ueNg, h.shiboriNg, h.shiboriNgSubete
	labels.hakatta, labels.motoNg, labels.shiboriTashi, labels.motoKagi =
		h.hakatta, h.motoNg, h.shiboriTashi, h.motoKagi
	labels.akirame, labels.eNg, labels.eTashi, labels.fNg, labels.fTashi = h.akirame, h.eNg, h.eTashi, h.fNg, h.fTashi
end

-- 本人の失敗の知らせを短い文へ替える（見えていない間だけ呼ぶ。置き場所は、呼んだ側が短い文で決めた結果を当てる）。全文の
-- 実描画の結果は控えて、短い文は測っていない状態から始める
function naibu.tanbunNi(labels: HikeiWaku)
	local tanbun = labels.tanbun
	if not tanbun or labels.tanbunChu then
		return
	end
	labels.zenJotai = naibu.hakariOf(labels)
	naibu.hakariWoAteru(labels, naibu.hakariNashi())
	labels.bun, labels.kugiri = tanbun, labels.tanKugiri
	labels.tanbunChu = true
	labels.kagi = nil
	kaisu.tanbunKae += 1
	kakuTanbun(labels.id)
end

-- 短い文をやめて全文へ戻す（保持は全文で持つ。空きができたら全文から確かめ直す）。ng は、短い文でも置けなかったか
-- （配置か会話の枠が変わるまで、短い文を試さない）
function naibu.tanbunModosu(labels: HikeiWaku, ng: boolean)
	if not labels.tanbunChu then
		return
	end
	naibu.hakariWoAteru(labels, labels.zenJotai or naibu.hakariNashi())
	labels.zenJotai = nil
	labels.bun, labels.kugiri = labels.zenbun, labels.zenKugiri
	labels.tanbunChu = false
	labels.tanbunNg = labels.tanbunNg or ng
	kaisu.tanbunModoshi += 1
	kakuTanbun(labels.id)
end

-- 秘計の知らせを出さずに保持する（隠して並びから外す。元の幅でボタンを覆う形でも、切れた字でも出さない）。保持を始めたか
local function horyuNi(
	panel: Frame,
	labels: HikeiWaku,
	iruHaba: number,
	iruTakasa: number,
	riyu: string,
	now: number
): boolean
	kakusu(panel, labels)
	-- 短い文にしていた知らせは、全文へ戻して保持する。表示枠の空き待ち（Waku・Jun）でなければ、短い文でも置けなかった
	naibu.tanbunModosu(labels, riyu ~= "Waku" and riyu ~= "Jun")
	panel.Visible = false
	utsushiKesu(panel)
	if panel.Parent == betsu then
		panel.Parent = list
	end
	panel:SetAttribute("Jotai", "Hoji")
	labels.kagi = "Hoji"
	labels.shin = false
	labels.token += 1
	local hajimete = not labels.hoji
	if hajimete and komaShindan then
		HikeiNoticeKoma.hojiNi(komaJotai, labels.id, labels.shurui)
		kakuKoma()
	end
	labels.hoji = true
	HikeiNoticeHoji.hajimeru(
		hojiJotai,
		labels.id,
		labels.shurui,
		iruHaba,
		iruTakasa,
		riyu,
		now,
		labels.matomeKagi,
		labels.bunrui
	)
	if hajimete then
		naibu.hojiTokei(panel, labels)
	end
	kakuHoji()
	return hajimete
end

-- 保持（未表示）が容量（Config.luau の TouchControls 節の HikeiNoticeHoryuMax）を超えていたら、種類の優先順で落とす
-- （HikeiNoticeHoji.afureOf。重要な知らせを落としたら、未解決の Yoryo に数えて記録する）
local function yoryoWoMiru()
	for _ = 1, 16 do
		local id = HikeiNoticeHoji.afureOf(hojiJotai, Config.TouchControls.HikeiNoticeHoryuMax)
		if not id then
			return
		end
		local otosu: Frame? = nil
		for panel, labels in orikaeshiOf do
			if labels.id == id then
				otosu = panel
			end
		end
		if not otosu then
			-- 枠の無い保持（ここへは来ない）は、記録だけ落とす
			HikeiNoticeHoji.suteru(hojiJotai, id, "Yoryo", os.clock())
			kakuHoji()
			continue
		end
		local labels = orikaeshiOf[otosu]
		labels.suteRiyu = "Yoryo"
		if if labels.bunrui then labels.bunrui.juyo else HikeiNoticeHoji.juyoOf(labels.shurui) then
			labels.mk = if labels.mk == "" then "Yoryo" else labels.mk .. "+Yoryo"
		end
		remove(otosu)
	end
end

-- 新しい知らせ saki に表示枠をゆずって隠していた古い知らせを戻す（saki が保持になった・消えた）。戻したか。
-- 予兆つきの知らせのために隠している知らせ（#316）は、ここでは戻さない（ほかの予兆つきの知らせがまだ出ていることがある。
-- この後の置き場所の決め直しの前に naibu.kikenKimeru が決める）
local function yuzuriModosu(saki: Frame): boolean
	local modoshita = false
	for mae, each in yuzuriOf do
		if each == saki and not naibu.kikenKakushi[mae] then
			yuzuriOf[mae] = nil
			modoshita = true
			local labels = orikaeshiOf[mae]
			if labels then
				-- 秘計の知らせは、次の haichi で測り直してから見せる（読ませる時間は隠した間は減っていない）
				labels.kagi = nil
			else
				mae.Visible = true
				utsushiKesu(mae)
			end
		end
	end
	return modoshita
end

-- 本人が受けた効果が今も続いているかの事実（秘計ごと。keizokuWoMiru の説明。true は続いている、false は続いていない、
-- nil は分からない）。見えている続いている結果を守る切り替え（HikeiNoticeKeizokuMamoru）も同じ事実を読む
local DOYO_LABEL = "Doyo"
local KEIZOKU: { [string]: () -> boolean? } = {
	Daikatsu = function(): boolean?
		local character = Players.LocalPlayer.Character
		local head = if character then Appearance.headOf(character) else nil
		if not head then
			return nil
		end
		return head:FindFirstChild(DOYO_LABEL) ~= nil
	end,
}

-- 並びの知らせの置き場所を 1 回決めて当てる。保持を始めた・出した知らせがあったかを返す
-- - 並びの中身を会話の枠の下へ寄せるか（UIPadding の KaiwaOshi。#125 の PM判断 2026-11-10 18:03）は、出している件数と高さで決める
--   （HikeiNoticeOrikaeshi.haichiOf。寄せた高さを List の Attribute の KaiwaOshi に書く）
-- - 秘計の知らせは、元の場所（Moto）・上の置き場所（Ue。枠 Betsu へ付け替える）・絞り（Shiboru）・保持（Hoji。隠して出さない）の
--   どれかに置く。置き場所が変わる知らせは、同じ処理の中で先に透明にしてから動かし、どの置き場所も測ってから見せる
-- - 表示枠（見えている知らせの上限。タッチは 1 件）と保持（未表示）は別に数える（#144 の PM判断 2026-11-14 の 5）
--   - 受け取ったばかりの知らせ（shin）は、表示枠が空いていればそこへ、埋まっていれば、もう見せたいちばん古い知らせと
--     入れ替えて置けるかを確かめる。置けるなら古い知らせを隠してゆずらせ（yuzuriOf。新しい知らせを実際に見せたときに消す）、
--     置けないなら古い知らせはそのままにして、新しい知らせを保持する。入れ替える相手が無ければ（まだ見せていない知らせが
--     枠を使っている）保持する（理由は Waku）
--   - 保持している知らせは、空いた表示枠の数だけ、優先順（HikeiNoticeHoji.tsugiOf）に置けるかを確かめる。置けない知らせは
--     とばして次の知らせを確かめる。見えている知らせとは入れ替えない
--   - 切り替え HikeiNoticeSousaMamoru（分類のときだけ）: 見えている本人の操作の結果は、低い知らせにゆずらない（低い
--     知らせは保持で待つ。#144 の PM判断 2026-11-15 13:45）
--   - 切り替え HikeiNoticeYusenJun: 受け取ったばかりの知らせは、空いた表示枠を直接取らずに、保持している知らせと合わせた
--     優先順（HikeiNoticeHoji.junOf。同じ優先は古い順）で選ぶ。選ばれなかった知らせと、先に出す知らせを保持している間に
--     見えている知らせと入れ替わろうとした知らせは、保持で待つ（理由は Jun）。置けない知らせはとばす（同じ PM判断）
-- - dashita は、今出したばかりの秘計の知らせ（絞らない結果 Nashi は、出したときだけ書く）
function naibu.haichiIkkai(dashita: Frame?): boolean
	local layout = Ui.shiraseTouchLayout()
	local placement = if layout.active then layout.placement else nil
	local scaler = list:FindFirstChild("TouchScale")
	local scale = if scaler and scaler:IsA("UIScale") then scaler.Scale else 1
	local width = noticeWidth()
	local position = list.AbsolutePosition
	local kaiwa = Ui.shiraseKaiwaWaku()
	local botan: { HikeiNoticeOrikaeshi.Buhin }, hoka: { HikeiNoticeOrikaeshi.Buhin } = {}, {}
	local ueHoka: { HikeiNoticeOrikaeshi.Buhin } = {}
	local senkyo: TouchLayout.Rect? = nil
	local gamenHaba, gamenTakasa, gap = 0, 0, 0
	-- 固定札の場所を避けるか（切り替え HikeiNoticeFudaMieruDake のときは、固定札を出している間だけ。既定は off でいつも避ける。
	-- #144 の PM判断 2026-11-15 09:45）
	local fudaDeteiru = naibu.koteiFudaOf() ~= ""
	local fudaSakeru =
		HikeiNoticeFuda.sakeruOf(shikenOf("fuda", Config.TouchControls.HikeiNoticeFudaMieruDake), fudaDeteiru)
	kaku("FudaSakeru", if fudaSakeru then "Sakeru" else "Mienai")
	if placement then
		botan, hoka = HikeiNoticeOrikaeshi.buhinOf(placement, kaiwa, not fudaSakeru)
		ueHoka = { HikeiNoticeOrikaeshi.stickOf(placement) }
		senkyo = HikeiNoticeOrikaeshi.senkyoOf(placement)
		gamenHaba, gamenTakasa = placement.width * placement.scale, placement.height * placement.scale
		gap = HikeiNoticeOrikaeshi.gapOf(placement)
	end
	local now = os.clock()
	local kawatta = false
	-- 比較用の候補 E を試すか（既定は試さない。窓口の SetHikeiNoticeKoho）
	local eKoho = placement ~= nil
		and HikeiNotice.eKohoOf(
			Players.LocalPlayer:GetAttribute(HikeiNotice.KOHO_ATTRIBUTE),
			Config.TouchControls.HikeiNoticeEKoho
		)
	kaku("EKoho", eKoho)
	-- 比較用の候補 F を試すか（既定は試さない。E も試すなら E が先）
	local fKoho = placement ~= nil
		and HikeiNotice.fKohoOf(
			Players.LocalPlayer:GetAttribute(HikeiNotice.KOHO_ATTRIBUTE),
			Config.TouchControls.HikeiNoticeFKoho
		)
	kaku("FKoho", fKoho)
	-- 固定札と同居させる比較用の配置の候補を試すか（既定は試さない。窓口の SetHikeiNoticeFuda。会話の枠を出している間は
	-- 試さない: 480x410 の会話なしの比較用で、会話の枠の下へ寄せた固定札は動かさない）。固定札を出していない間も試さない
	-- （見えていない固定札を動かさない。動かした先を残して、再表示のときに古い位置へ出さない）
	local fudaKoho: HikeiNoticeFuda.Koho? = nil
	if placement and not kaiwa and fudaDeteiru then
		fudaKoho = HikeiNoticeFuda.kohoOf(
			Players.LocalPlayer:GetAttribute(HikeiNoticeFuda.ATTRIBUTE),
			Config.TouchControls.HikeiNoticeFudaKoho
		)
	end
	kaku("FudaKoho", fudaKoho or "Off")
	-- 候補 E・F が避ける部品。ジャンプは標準のボタンの実描画の範囲（PlayerGui.TouchGui.TouchControlFrame.JumpButton）
	local eSakeru: { HikeiNoticeOrikaeshi.Buhin }? = nil
	local fShikai: { HikeiNoticeOrikaeshi.Buhin }? = nil
	local jumpJitsu: TouchLayout.Rect? = nil
	if (eKoho or fKoho or fudaKoho ~= nil) and placement then
		-- 実物を使うのは、見えていて、今の画面（模擬の画面なら SetScreenSize の大きさ）の中に収まっていて、HUD と同じ座標
		-- （ScreenInsets が同じ）のときだけ。そうでなければ画面の大きさから 1 つに決めた計算値。保守的な範囲の切り替え
		-- （窓口の SetHikeiNoticeShiken の jump）なら、計算値・大きいボタン・実物をぜんぶ囲む。EJump は使った範囲、
		-- EJumpMoto はどれで決めたか（Jitsu・Keisan・Hoshu・Hoshu+Jitsu。実物が読めなかった理由が付く）
		local jump: TouchLayout.Rect? = nil
		local yomenai = "Nashi"
		local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local touchGui = if playerGui then playerGui:FindFirstChild("TouchGui") else nil
		local control = if touchGui then touchGui:FindFirstChild("TouchControlFrame") else nil
		local button = if control then control:FindFirstChild("JumpButton") else nil
		local jibun = list:FindFirstAncestorOfClass("ScreenGui")
		if button and button:IsA("GuiObject") and button.Visible and button.AbsoluteSize.X > 0 then
			local p, z = button.AbsolutePosition, button.AbsoluteSize
			if touchGui and touchGui:IsA("ScreenGui") and jibun and touchGui.ScreenInsets ~= jibun.ScreenInsets then
				yomenai = "InsetChigai"
			elseif p.X >= 0 and p.Y >= 0 and p.X + z.X <= gamenHaba + 0.5 and p.Y + z.Y <= gamenTakasa + 0.5 then
				jump = { x = p.X, y = p.Y, width = z.X, height = z.Y }
			else
				yomenai = "GamenSoto"
			end
		elseif button then
			yomenai = "Mienai"
		end
		jumpJitsu = jump
		local hoshu = shikenOf("jump", Config.TouchControls.HikeiNoticeJumpHoshu)
		local eJump = jump or HikeiNoticeOrikaeshi.eJumpOf(placement)
		if hoshu then
			eJump = HikeiNoticeOrikaeshi.eJumpHoshuOf(placement, Config.TouchControls.HikeiNoticeJumpHoshuSize, jump)
		end
		kaku(
			"EJump",
			string.format(
				"%s%.1f,%.1f %.1fx%.1f",
				if hoshu then "Hoshu:" elseif jump then "" else "Keisan:",
				eJump.x,
				eJump.y,
				eJump.width,
				eJump.height
			)
		)
		kaku(
			"EJumpMoto",
			if hoshu
				then (if jump then "Hoshu+Jitsu" else `Hoshu({yomenai})`)
				elseif jump then "Jitsu"
				else `Keisan({yomenai})`
		)
		local sakeru = HikeiNoticeOrikaeshi.eSakeruOf(placement, kaiwa, if hoshu then eJump else jump, not fudaSakeru)
		-- 安全な範囲。HUD の座標は安全な範囲（Roblox のトップバーと端末のノッチ・ホームバーを除いた範囲）の左上が原点なので、
		-- 画面の大きさ（gamenHaba x gamenTakasa）のうち、実際の安全な範囲からはみ出す部分だけが外側になる（模擬の画面が
		-- 実際の窓より大きいとき）。Anzen は「安全な範囲 inset=左上/右下 giji=模擬の画面か soto=外側の部品の数」
		local jitsu = Ui.realSafeAreaSize()
		local anzenSoto = HikeiNoticeOrikaeshi.anzenSotoOf(
			gamenHaba,
			gamenTakasa,
			{ x = 0, y = 0, width = jitsu.X, height = jitsu.Y }
		)
		for _, each in anzenSoto do
			table.insert(sakeru, each)
		end
		local hidariue, migishita = GuiService:GetGuiInset()
		kaku(
			"Anzen",
			string.format(
				"0,0 %.1fx%.1f inset=%.0f,%.0f/%.0f,%.0f giji=%d soto=%d",
				jitsu.X,
				jitsu.Y,
				hidariue.X,
				hidariue.Y,
				migishita.X,
				migishita.Y,
				if typeof(Players.LocalPlayer:GetAttribute(SmallScreen.SIZE_ATTRIBUTE)) == "Vector2" then 1 else 0,
				#anzenSoto
			)
		)
		eSakeru = sakeru
		if fKoho or fudaKoho ~= nil then
			local shogai, kiroku = naibu.shikaiOf(gamenHaba, gamenTakasa)
			fShikai = shogai
			kaku("FShikai", kiroku)
		end
	end

	-- 表示枠を使っているか（見えている・測っている知らせ。保持・受け取ったばかり・ゆずって隠している知らせは使っていない）
	local function hyojiChu(panel: Frame): boolean
		local labels = orikaeshiOf[panel]
		return not yuzuriOf[panel] and not (labels and (labels.hoji or labels.shin))
	end
	local max = maxNotices()
	local hyoji = 0
	for _, panel in shown do
		if hyojiChu(panel) and not mokuhyoOf[panel] and not naibu.kikenChu(panel) then
			hyoji += 1
		end
	end
	-- 並びに入れて置けるかを確かめる知らせ（受け取ったばかり・保持）と、新しい知らせに枠をゆずる候補（古い知らせ → 新しい知らせ）
	local kouho: { [Frame]: boolean } = {}
	local yuzuru: { [Frame]: Frame } = {}
	local mamoruOn = shikenOf("mamoru", Config.TouchControls.HikeiNoticeSousaMamoru)
	local junOn = shikenOf("jun", Config.TouchControls.HikeiNoticeYusenJun)
	local keizokuOn = shikenOf("keizoku", Config.TouchControls.HikeiNoticeKeizokuMamoru)
	local tanbunOn = shikenOf("tanbun", Config.TouchControls.HikeiNoticeShippaiTanbun)
	-- 見えている知らせが「本人が受けて今も続いている結果」で、その効果が今も続いていると確かめられるか（切り替え
	-- HikeiNoticeKeizokuMamoru のときだけ。続いているかは、サーバーが本人について置いた事実 KEIZOKU を今読む）
	local function tsuzukuChu(l: HikeiWaku?): boolean
		if not keizokuOn or not l or not l.bunrui or l.bunrui.riyu ~= "UketaIma" then
			return false
		end
		local miru = if l.hikei then KEIZOKU[l.hikei] else nil
		return HikeiNoticeHoji.tsuzukuOf(keizokuOn, if miru then miru() else nil)
	end
	-- 優先順で選ぶ切り替えのとき、空いた表示枠を保持している知らせと比べて取り合う、受け取ったばかりの知らせ
	local shinMachi: { Frame } = {}
	local shinJoho: { HikeiNoticeHoji.Shin } = {}
	local function junDeMatsu(panel: Frame, labels: HikeiWaku)
		horyuNi(panel, labels, width * scale, HEIGHT * scale, "Jun", now)
		kaisu.junMachi += 1
		kaku("JunMachi", `n={kaisu.junMachi} saigo={labels.id}`)
		kawatta = true
	end
	for index = #shown, 1, -1 do
		local panel = shown[index]
		local labels = orikaeshiOf[panel]
		-- 予兆つきの知らせのために隠している受け取ったばかりの知らせ（#316）は、戻してから置き場所を決める
		if not (labels and labels.shin) or naibu.kikenKakushi[panel] then
			continue
		end
		local joho: HikeiNoticeHoji.Shin = { id = labels.id, shurui = labels.shurui, bunrui = labels.bunrui }
		if hyoji < max then
			if junOn then
				table.insert(shinMachi, panel)
				table.insert(shinJoho, joho)
				continue
			end
			hyoji += 1
			kouho[panel] = true
			continue
		end
		-- 先に出す知らせを保持しているなら、見えている知らせと入れ替わらずに待つ（待っていた知らせを抜かない）
		if junOn and HikeiNoticeHoji.sakiAriOf(hojiJotai, joho) then
			junDeMatsu(panel, labels)
			continue
		end
		local furui: Frame? = nil
		-- 今までの決まりならゆずっていた、見えている本人の操作の結果・続いている結果があったか
		local tometa = false
		local keizokuTometa = false
		for j = #shown, 1, -1 do
			local each = shown[j]
			local eachLabels = orikaeshiOf[each]
			if
				hyojiChu(each)
				and not mokuhyoOf[each]
				and not yuzuru[each]
				and not naibu.kikenChu(each)
				and (eachLabels == nil or eachLabels.mietaKoto)
			then
				-- 受けた結果は、見えている本人の操作の結果にゆずらせない（分類を効かせる切り替えのときだけ分類が付く）。
				-- 切り替え HikeiNoticeSousaMamoru なら、低い知らせにもゆずらせない
				local furuiBunrui = if eachLabels then eachLabels.bunrui else nil
				local tsuzuku = tsuzukuChu(eachLabels)
				if HikeiNoticeHoji.yuzuruOf(labels.bunrui, furuiBunrui, mamoruOn, tsuzuku) then
					furui = each
					break
				elseif tsuzuku and HikeiNoticeHoji.yuzuruOf(labels.bunrui, furuiBunrui, mamoruOn) then
					keizokuTometa = true
				elseif mamoruOn and HikeiNoticeHoji.yuzuruOf(labels.bunrui, furuiBunrui) then
					tometa = true
				end
			end
		end
		if furui then
			yuzuru[furui] = panel
			kouho[panel] = true
		else
			horyuNi(panel, labels, width * scale, HEIGHT * scale, "Waku", now)
			kawatta = true
			if tometa then
				kaisu.oshidashiTome += 1
				kaku("OshidashiTome", `n={kaisu.oshidashiTome} saigo={labels.id}`)
			end
			if keizokuTometa then
				kaisu.keizokuTome += 1
				kaku("KeizokuTome", `n={kaisu.keizokuTome} saigo={labels.id}`)
			end
		end
	end

	-- 3 つ目は、固定札と同居させる比較用の配置で固定札を動かす先（実際の
	-- ピクセル。動かさなければ nil）。4 つ目は、短い文なら置けると決めた本人の失敗の知らせ（切り替え HikeiNoticeShippaiTanbun。
	-- 返した置き場所は短い文で決めてある。呼んだ側が、この結果を使うと決めてから文を替える）
	local function kimeru(): ({ Frame }, HikeiNoticeOrikaeshi.HaichiKekka, TouchLayout.Rect?, { Frame })
		local narabi: { Frame } = {}
		for _, panel in shown do
			if (hyojiChu(panel) and not yuzuru[panel]) or kouho[panel] then
				table.insert(narabi, panel)
			end
		end
		local ken: { HikeiNoticeOrikaeshi.HaichiKen } = {}
		for i, panel in narabi do
			local labels = orikaeshiOf[panel]
			if labels then
				ken[i] = {
					hikei = true,
					title = labels.title.Text,
					detail = labels.bun,
					detailKugiri = labels.kugiri,
					kieru = labels.kieru,
					ueTashi = labels.ueTashi,
					ueNg = labels.ueNg,
					shiboriNg = labels.shiboriNg,
					shiboriNgSubete = labels.shiboriNgSubete,
					motoNg = labels.motoNg,
					shiboriTashi = labels.shiboriTashi,
					eNg = labels.eNg,
					eTashi = labels.eTashi,
					fNg = labels.fNg,
					fTashi = labels.fTashi,
				}
			else
				ken[i] = { hikei = false, takasa = HEIGHT }
			end
		end
		local function yobu(
			botanIma: { HikeiNoticeOrikaeshi.Buhin },
			hokaIma: { HikeiNoticeOrikaeshi.Buhin },
			eSakeruIma: { HikeiNoticeOrikaeshi.Buhin }?,
			fKohoIma: boolean,
			fYoyu: number?
		): HikeiNoticeOrikaeshi.HaichiKekka
			return HikeiNoticeOrikaeshi.haichiOf({
				x = position.X,
				y = position.Y,
				haba = width,
				scale = scale,
				narabiAida = GAP,
				kaiwa = kaiwa,
				senkyo = senkyo,
				kaiwaOsu = kaiwaOsu,
				kaiwaTashi = kaiwaTashi,
				gamenHaba = gamenHaba,
				gamenTakasa = gamenTakasa,
				botan = botanIma,
				hoka = hokaIma,
				ueHoka = ueHoka,
				gap = gap,
				aida = Config.KaiwaWaku.Aida,
				gyoMax = Config.TouchControls.HikeiNoticeShiboriGyoMax,
				titleTakasa = titleTakasaOf,
				detailTakasa = detailTakasaOf,
				ken = ken,
				eKoho = eKoho,
				eSakeru = eSakeruIma,
				fKoho = fKohoIma,
				fShikai = fShikai,
				fYoyu = fYoyu,
			})
		end
		local kekka = yobu(botan, hoka, eSakeru, fKoho, nil)
		-- 固定札に掛かって全文が保持になる本人の失敗は、短い文で置けるかを 1 件ずつ確かめる（HikeiNoticeHoji.tanbunNiOf。
		-- 置き場所は今までの決まりのまま。その知らせが保持から出て、保持が減るときだけ使う。置けなければ全文のまま保持）
		local tanbunKouho: { Frame } = {}
		if tanbunOn then
			local function hojiKazuOf(k: HikeiNoticeOrikaeshi.HaichiKekka): number
				local kazu = 0
				for i, each in k.ken do
					if ken[i].hikei and each.basho == "Hoji" then
						kazu += 1
					end
				end
				return kazu
			end
			for i, panel in narabi do
				local labels = orikaeshiOf[panel]
				local tanbun = if labels then labels.tanbun else nil
				if
					not labels
					or not tanbun
					or kekka.ken[i].basho ~= "Hoji"
					or not HikeiNoticeHoji.tanbunNiOf({
						on = tanbunOn,
						shurui = labels.shurui,
						riyu = kekka.ken[i].riyu,
						ari = true,
						chu = labels.tanbunChu,
						ng = labels.tanbunNg,
						mieru = labels.mieru,
					})
				then
					continue
				end
				local mae = ken[i]
				ken[i] = {
					hikei = true,
					title = labels.title.Text,
					detail = tanbun,
					detailKugiri = labels.tanKugiri,
					kieru = labels.kieru,
					ueTashi = 0,
					ueNg = false,
					shiboriNg = {},
					shiboriNgSubete = false,
					motoNg = false,
					shiboriTashi = 0,
					eNg = false,
					eTashi = 0,
					fNg = false,
					fTashi = 0,
				}
				local ato = yobu(botan, hoka, eSakeru, fKoho, nil)
				if ato.ken[i].basho ~= "Hoji" and hojiKazuOf(ato) < hojiKazuOf(kekka) then
					kekka = ato
					table.insert(tanbunKouho, panel)
				else
					ken[i] = mae
				end
			end
		end
		if not fudaKoho or not placement then
			return narabi, kekka, nil, tanbunKouho
		end
		-- 固定札と同居させる比較用の配置（HikeiNoticeFuda）。保持になる秘計の知らせのいちばん上の 1 件に、候補が成立するかを
		-- 計算で確かめ（SaigoFudaKoho に前後の占める範囲と不足を書く）、成立するなら固定札を動かした先の範囲で置き場所を
		-- 決め直す。保持が減らなければ動かさない。FudaYoko は記録だけ（画面は動かさない）
		local hojiKazu = 0
		local saisho: number? = nil
		for i, each in kekka.ken do
			if ken[i].hikei and each.basho == "Hoji" then
				hojiKazu += 1
				saisho = saisho or i
			end
		end
		local labels = if saisho then orikaeshiOf[narabi[saisho]] else nil
		if not saisho or not labels then
			return narabi, kekka, nil, tanbunKouho
		end
		-- 並びで、この知らせより上に出しているほかの枠の高さ。下にも枠が出ているなら試さない（動かした固定札を、下の枠に
		-- 重ねない）
		local ue: { number } = {}
		for i, each in kekka.ken do
			if each.basho ~= "Moto" and each.basho ~= "Shiboru" then
				continue
			end
			if i > saisho then
				kaku("SaigoFudaKoho", `{fudaKoho} Michi kakaru=NarabiShita`)
				return narabi, kekka, nil, tanbunKouho
			end
			table.insert(ue, each.takasa)
		end
		local jitsu = Ui.realSafeAreaSize()
		local hikaku = HikeiNoticeFuda.hikakuOf({
			gamenHaba = math.round(gamenHaba * 1000) / 1000,
			gamenTakasa = math.round(gamenTakasa * 1000) / 1000,
			sumaho = Ui.isSumaho(),
			tablet = Ui.isTablet(),
			narabiX = position.X,
			narabiY = position.Y,
			ue = ue,
			title = labels.title.Text,
			detail = labels.bun,
			detailKugiri = labels.kugiri,
			titleTakasa = titleTakasaOf,
			detailTakasa = detailTakasaOf,
			-- 保持を決めたのと同じ実描画の結果（motoNg・行数の足し）と、その保持の理由を渡す（同じ入力から要る範囲を決める）
			jitsuKen = ken[saisho],
			haichiRiyu = kekka.ken[saisho].riyu,
			jump = jumpJitsu,
			anzen = { x = 0, y = 0, width = jitsu.X, height = jitsu.Y },
			shikai = fShikai,
		}, fudaKoho)
		kaku("SaigoFudaKoho", HikeiNoticeFuda.kirokuOf(hikaku))
		local maeFuda, atoFuda = hikaku.mae.fuda, hikaku.ato.fuda
		if fudaKoho == "FudaYoko" or hikaku.fuyo or not hikaku.hairu or not maeFuda or not atoFuda then
			return narabi, kekka, nil, tanbunKouho
		end
		local irekae = fudaKoho == "Irekae"
		local botanAto = botan
		if irekae then
			botanAto = table.clone(botan)
			table.insert(botanAto, { name = "KoteiFuda", rect = atoFuda })
		end
		local ato = yobu(
			botanAto,
			HikeiNoticeFuda.hokaOf(hoka, atoFuda),
			if eSakeru then HikeiNoticeFuda.hokaOf(eSakeru, atoFuda) else nil,
			fKoho or irekae,
			if irekae then HikeiNoticeFuda.yoyuOf(maeFuda, atoFuda) else nil
		)
		local atoHoji = 0
		for i, each in ato.ken do
			if ken[i].hikei and each.basho == "Hoji" then
				atoHoji += 1
			end
		end
		if atoHoji >= hojiKazu then
			return narabi, kekka, nil, tanbunKouho
		end
		return narabi, ato, atoFuda, tanbunKouho
	end

	-- 確認用の文字（SaigoHaichi・SaigoOkiba・SaigoOrikaeshi）
	local function saigoOf(h: HikeiNoticeOrikaeshi.Haichi, kensu: number, oshi: number): string
		return string.format(
			"%s n=%d oshi=%.1f @%.1f,%.1f %dx%d %d/%d riyu=%s",
			h.basho,
			kensu,
			oshi,
			h.x,
			h.y,
			h.haba,
			h.takasa,
			h.titleGyo,
			h.detailGyo,
			h.riyu
		)
	end
	local function okibaOf(o: HikeiNoticeOrikaeshi.Okiba?): string
		if not o then
			return ""
		end
		return string.format(
			"%s %s %dx%d %d/%d @%d,%d kakaru=%s obi=%.1f aki=%.1fx%.1f iru=%.1fx%.1f +1=%.1f:%s",
			o.namae,
			if o.hairu then "Oku" else "Michi",
			o.haba,
			o.takasa,
			o.titleGyo,
			o.detailGyo,
			o.x,
			o.y,
			table.concat(o.kakaru, ","),
			o.obiTakasa or 0,
			o.akiHaba or 0,
			o.akiTakasa or 0,
			o.iruHaba or 0,
			o.iruTakasa or 0,
			o.ooiTakasa or 0,
			if o.ooiHairu then "Oku" else "Michi"
		)
	end
	-- 候補 F を確かめた結果の記録（SaigoFKoho）。GUI だけの結果と、戦闘の視界の結果を別々に書く:「Oku|Michi gui=Oku|Michi
	-- shikai=Nashi|重なった障害物|Fumei|- @左上 幅x高さ（実際のピクセル） kakaru=置けない理由」
	local function kakuF(o: HikeiNoticeOrikaeshi.Okiba?)
		if not o or o.namae ~= HikeiNoticeOrikaeshi.F then
			return
		end
		kaku(
			"SaigoFKoho",
			string.format(
				"%s gui=%s shikai=%s @%d,%d %.1fx%.1f kakaru=%s",
				if o.hairu then "Oku" else "Michi",
				if o.guiHairu then "Oku" else "Michi",
				o.shikai or "-",
				o.x,
				o.y,
				o.iruHaba or 0,
				o.iruTakasa or 0,
				table.concat(o.kakaru, ",")
			)
		)
	end
	-- 保持になった（保持のままの）知らせの記録
	local function kakuHojiHaichi(h: HikeiNoticeOrikaeshi.Haichi, kensu: number, oshi: number)
		kakuF(h.fOkiba)
		kaku("SaigoHaichi", saigoOf(h, kensu, oshi))
		local okiba = okibaOf(h.okiba)
		if okiba ~= "" then
			kaku("SaigoOkiba", okiba)
		end
		kaku("SaigoOrikaeshi", "Hairanai " .. (string.split(h.riyu, "/")[1] or ""))
	end

	-- 保持している知らせを、空いた表示枠の数だけ優先順に確かめる。置けない知らせはとばして、次の知らせを確かめる
	local aki = math.max(max - hyoji, 0)
	local tameshita: { [number]: boolean } = {}
	local hojiKouho = 0
	local panelOf: { [number]: Frame } = {}
	for panel, labels in orikaeshiOf do
		panelOf[labels.id] = panel
	end
	local narabi: { Frame }, kekka: HikeiNoticeOrikaeshi.HaichiKekka
	local fudaIdo: TouchLayout.Rect? = nil
	local tanbunKouho: { Frame } = {}
	for _ = 1, Config.TouchControls.HikeiNoticeHoryuMax + 2 + #shinMachi do
		if hojiKouho < aki then
			-- 優先順で選ぶ切り替えのときは、受け取ったばかりの知らせも同じ並びに入れて選ぶ（shinJoho が空なら tsugiOf と同じ）
			local jun = if #shinJoho > 0
				then HikeiNoticeHoji.junOf(hojiJotai, shinJoho, math.huge, tameshita)
				else HikeiNoticeHoji.tsugiOf(hojiJotai, math.huge)
			for _, id in jun do
				local panel = panelOf[id]
				if hojiKouho < aki and panel and not tameshita[id] then
					tameshita[id] = true
					kouho[panel] = true
					hojiKouho += 1
				end
			end
		end
		narabi, kekka, fudaIdo, tanbunKouho = kimeru()
		local ochita = false
		for i, panel in narabi do
			local labels = orikaeshiOf[panel]
			local h = kekka.ken[i]
			if labels and labels.hoji and h.basho == "Hoji" then
				-- 保持のまま。理由と要る大きさだけ書き換えて、並びから外す
				HikeiNoticeHoji.hajimeru(hojiJotai, labels.id, labels.shurui, h.iruHaba, h.iruTakasa, h.riyu, now)
				kakuHojiHaichi(h, #narabi, kekka.oshi)
				kouho[panel] = nil
				hojiKouho -= 1
				ochita = true
			end
		end
		if not ochita then
			break
		end
	end
	-- 短い文なら置けると決めた本人の失敗の知らせは、ここで文を替える（この後の置き場所は、短い文で決めた結果）
	for _, panel in tanbunKouho do
		local labels = orikaeshiOf[panel]
		if labels then
			naibu.tanbunNi(labels)
		end
	end
	kakuHoji()
	-- 固定札と同居させる比較用の配置で固定札を動かす先を、決めた置き場所に合わせる（1 か所だけで書く。動かさない・知らせが
	-- 消えた・切り替えを off にした・会話の枠が出たなら消えて、固定札は TouchLayout が決めた位置へ戻る）
	naibu.fudaWoUgokasu(fudaIdo)

	-- 受け取ったばかりの知らせが置けないなら保持して、決め直す（ゆずる候補だった古い知らせは、見えたまま残る）
	local shinHoji = false
	for i, panel in narabi do
		local labels = orikaeshiOf[panel]
		local h = kekka.ken[i]
		if labels and labels.shin and h.basho == "Hoji" then
			horyuNi(panel, labels, h.iruHaba, h.iruTakasa, h.riyu, now)
			kakuHojiHaichi(h, #narabi, kekka.oshi)
			shinHoji = true
		end
	end
	if shinHoji then
		yoryoWoMiru()
		haichiMouIchido = true
		return true
	end
	-- 優先順で選ぶ切り替えで、空いた表示枠に選ばれなかった受け取ったばかりの知らせは、保持で待つ（枠は先の知らせが使う）
	for _, panel in shinMachi do
		local labels = orikaeshiOf[panel]
		if labels and labels.shin and not kouho[panel] then
			junDeMatsu(panel, labels)
		end
	end
	-- 置ける新しい知らせに、古い知らせの表示枠をゆずらせる（隠すだけ。新しい知らせを実際に見せたときに消す）
	for _, panel in narabi do
		local labels = orikaeshiOf[panel]
		if labels and labels.shin then
			labels.shin = false
			kawatta = true
		end
	end
	for mae, saki in yuzuru do
		yuzuriOf[mae] = saki
		local labels = orikaeshiOf[mae]
		-- 読めていた古い知らせは、新しい知らせを測っている間も写しで見せておく
		if labels == nil or labels.mieru then
			utsushiOku(mae)
		end
		if labels then
			kakusu(mae, labels)
			labels.token += 1
			labels.kagi = nil
		end
		mae.Visible = false
	end

	-- UDim の Offset は整数（並びの単位）なので、切り上げる（寄せた先が会話の枠へ 1px 未満でも近づかない。実 7.857px の原因）
	oshiPad.PaddingTop = UDim.new(0, math.ceil(kekka.oshi / math.max(scale, 0.01) - 1e-6))
	kaku("KaiwaOshi", kekka.oshi)

	local ichiban = true
	local kesu: { Frame } = {}
	for i, panel in narabi do
		local labels = orikaeshiOf[panel]
		if not labels then
			continue
		end
		local h = kekka.ken[i]
		local saki = ichiban
		ichiban = false
		local kagi = if h.basho == "Hoji"
			then "Hoji"
			else string.format(
				"%s %.1f,%.1f %dx%d %d %s",
				h.basho,
				h.x,
				h.y,
				h.haba,
				h.takasa,
				h.detailTakasa,
				h.detailBun
			)
		if labels.kagi == kagi then
			continue
		end
		-- 消える途中の知らせは置き直さない。元の場所のまま並びの中で動くだけなら、今までどおり薄くなりながら動かす。置き場所が
		-- 変わるなら（寄せた先で操作ボタンに掛かるなど）、薄くなる途中の姿を動かさずにすぐ消す
		if labels.kieru then
			local mae = labels.kagi
			if not (h.basho == "Moto" and mae ~= nil and string.sub(mae, 1, 5) == "Moto ") then
				table.insert(kesu, panel)
			end
			labels.kagi = kagi
			continue
		end
		labels.kagi = kagi
		labels.token += 1
		local k = h.orikaeshi
		local okiba = okibaOf(h.okiba)
		local shibori = ""
		if k and k.shiboru then
			local moto = if #k.moto > 0 then " moto=" .. table.concat(k.moto, ",") else ""
			shibori = string.format(
				"Shiboru %dx%d %d/%d %s:%.1f%s",
				k.haba,
				k.takasa,
				k.titleGyo,
				k.detailGyo,
				k.nokoriBuhin or "-",
				k.nokori or 0,
				moto
			)
		end
		local saigo = saigoOf(h, #narabi, kekka.oshi)
		kakuF(if h.basho == "Hoji" then h.fOkiba else h.okiba)
		if saki then
			kaku("SaigoHaichi", saigo)
			if okiba ~= "" then
				kaku("SaigoOkiba", okiba)
			end
		end
		if h.basho == "Hoji" then
			-- 見えていた（測っていた）知らせが置けなくなった。隠して保持する。この知らせに表示枠をゆずっていた古い知らせは戻す
			if saki then
				kaku("SaigoOrikaeshi", "Hairanai " .. (string.split(h.riyu, "/")[1] or ""))
			end
			horyuNi(panel, labels, h.iruHaba, h.iruTakasa, h.riyu, now)
			yuzuriModosu(panel)
			kawatta = true
			haichiMouIchido = true
			continue
		end
		if labels.hoji then
			labels.hoji = false
			kawatta = true
			HikeiNoticeHoji.dasu(hojiJotai, labels.id, now)
			kakuHoji()
		end
		labels.basho = h.basho
		if h.basho == "Moto" then
			if panel.Parent ~= list then
				panel.Parent = list
			end
			naibu.katachiWoAteru(panel, labels, width, HEIGHT, TITLE_HEIGHT, DETAIL_HEIGHT, labels.bun, false)
			if saki and dashita == panel then
				kaku("SaigoOrikaeshi", "Nashi")
			end
			-- 実描画で全文が入ると確かめた幅・倍率・文のまま、見えたまま並びの中で動くだけなら、測り直さない（会話の枠との間
			-- だけ、動いた後に確かめる）
			local motoKagi = string.format("%.2f %.4f %s|%s", width, scale, labels.title.Text, labels.bun)
			if labels.mieru and labels.motoKagi == motoKagi then
				naibu.kaiwaAtoMiru(panel, labels)
				continue
			end
			if labels.mieru then
				utsushiOku(panel)
			end
			kakusu(panel, labels)
			panel.Visible = true
			panel:SetAttribute("Jotai", "Hakari")
			naibu.hakaru(panel, labels, h, botan, scale, gap, saki, "Nashi", okiba, saigo, motoKagi)
			continue
		end
		-- 折り返す置き場所も、透明のまま置いて測ってから見せる
		if labels.mieru then
			utsushiOku(panel)
		end
		kakusu(panel, labels)
		panel.Visible = true
		panel:SetAttribute("Jotai", "Hakari")
		local orikaeshi = shibori
		local hakariBotan = botan
		if h.basho == "E" or h.basho == "F" then
			-- 候補 E・F が実描画で避ける部品。操作ボタン・ほかの HUD・移動スティックを出す範囲（配置の計算値）と、見えている
			-- ほかの知らせ・目標の指示（実描画の範囲）
			-- 固定札と同居させる比較用の配置で固定札を動かしたなら、動かした先の固定札を避ける（元の位置の固定札と比べると、
			-- その跡に置いた知らせがいつも「掛かる」になって fNg が立つ。動かしていなければ今までと同じ表）
			hakariBotan =
				table.clone(if fudaIdo and eSakeru then HikeiNoticeFuda.hokaOf(eSakeru, fudaIdo) else eSakeru or {})
			for _, each in shown do
				local eachLabels = orikaeshiOf[each]
				if each ~= panel and each.Visible and not (eachLabels and not eachLabels.mieru) then
					local p, z = each.AbsolutePosition, each.AbsoluteSize
					table.insert(hakariBotan, {
						name = "Shirase",
						rect = { x = p.X, y = p.Y, width = z.X, height = z.Y },
					})
				end
			end
		end
		if h.basho == "Ue" or h.basho == "E" or h.basho == "F" then
			-- 枠 Betsu の今の左上から、画面の原点（Position の Offset が 0 のときの AbsolutePosition）を出して合わせる
			local genten = betsu.AbsolutePosition - Vector2.new(betsu.Position.X.Offset, betsu.Position.Y.Offset)
			betsuScale.Scale = scale
			betsu.Position = UDim2.fromOffset(math.round(h.x - genten.X), math.round(h.y - genten.Y))
			panel.Parent = betsu
			orikaeshi = if h.basho == "E" or h.basho == "F"
				then h.basho
				elseif shibori ~= "" then "Ue " .. shibori
				else "Hairanai " .. (if k then k.riyu or "" else "")
		elseif panel.Parent ~= list then
			panel.Parent = list
		end
		naibu.katachiWoAteru(panel, labels, h.haba, h.takasa, h.titleTakasa, h.detailTakasa, h.detailBun, true)
		if saki then
			kaku("SaigoOrikaeshi", orikaeshi)
		end
		naibu.hakaru(panel, labels, h, hakariBotan, scale, gap, saki, orikaeshi, okiba, saigo, "")
	end
	for _, panel in kesu do
		if panel.Parent then
			remove(panel)
		end
	end
	yoryoWoMiru()
	return kawatta
end

-- 並びの知らせの置き場所を決め直す。件数・会話の枠・入力の配置・並びの位置が変わるたびに呼ぶ
haichi = function(dashita: Frame?)
	if haichiChu then
		haichiMouIchido = true
		return
	end
	haichiChu = true
	-- 途中で失敗しても、決めている途中の印を残さない（残ると、次からの知らせが透明のまま出なくなる）
	local ok, err = pcall(function()
		local saki = dashita
		for _ = 1, 8 do
			haichiMouIchido = false
			-- 狭い配置で予兆つきの知らせが出ている間は、急がない知らせを隠し、消えたら戻す（#316。置き場所を決める前）
			naibu.kikenKimeru()
			local kiken = naibu.kikenWakuOf()
			-- 2 段が入るか（会話の枠が出た・消えた、配置が変わった）を確かめ直してから、置き場所を決める（#159）
			naibu.niDanKimeru()
			naibu.haichiIkkai(saki)
			saki = nil
			-- 置き場所を決める間に予兆つきの知らせが保持から出た・保持になったら、隠すか戻すかを決め直す
			if naibu.kikenWakuOf() ~= kiken then
				haichiMouIchido = true
			end
			if not haichiMouIchido then
				break
			end
		end
	end)
	haichiChu = false
	if not ok then
		warn("HikeiNoticeController: 知らせの置き場所を決められない", err)
	end
	nokoshiMieruKimeru()
	taihiYuzuriMiru()
	taihiMachiMiru()
end

remove = function(panel: Frame)
	naibu.obi.kesu(panel)
	if seiatsu and seiatsu.panel == panel then
		seiatsu = nil
	end
	local uchitoriFuda = naibu.uchitoriFuda
	if uchitoriFuda and uchitoriFuda.panel == panel then
		naibu.uchitoriFuda = nil
	end
	local index = table.find(shown, panel)
	if index then
		table.remove(shown, index)
	end
	local labels = orikaeshiOf[panel]
	if labels then
		labels.token += 1
		-- 知らせごとの記録（見えるまでの秒・見えていた秒・置き場所・終わり方・未解決の理由）を残す
		local riyu = labels.suteRiyu or "Afure"
		local owari = labels.owari
		if not owari then
			if HikeiNoticeHoji.hojiChu(hojiJotai, labels.id) then
				owari = `Suteta:{riyu}`
			elseif labels.kieru then
				owari = "Kieta"
			else
				owari = if labels.mietaKoto then "Keshita" else "Suteta:Mihyoji"
			end
		end
		kaku("ShiraseKiroku", HikeiNoticeHoji.shiraseTasu(shiraseKiroku, naibu.shiraseOf(labels, owari), KIROKU_MAX))
		-- 保持したまま消える知らせは、理由を付けて数える（秒の目安の Kigen・容量の Yoryo・決着の Kecchaku。ほかは Afure）
		if HikeiNoticeHoji.suteru(hojiJotai, labels.id, riyu, os.clock()) then
			kakuHoji()
		end
		HikeiNoticeKoma.owaru(komaJotai, labels.id)
		kakuKoma()
	end
	-- この知らせに表示枠をゆずって隠していた古い知らせは、見せ直す（予兆つきの知らせのために隠していた知らせは、下の haichi
	-- の初めに naibu.kikenKimeru が戻す。#316）
	yuzuriOf[panel] = nil
	naibu.kikenKakushi[panel] = nil
	yuzuriModosu(panel)
	orikaeshiOf[panel] = nil
	seiatsuOf[panel] = nil
	mokuhyoOf[panel] = nil
	taihiOf[panel] = nil
	mietaHani[panel] = nil
	naibu.otoOf[panel] = nil
	utsushiKesu(panel)
	panel:Destroy()
	haichi()
end

-- 戦闘の出撃メンバーの間から外れた（決着・イベントシーン・帰還）。保持している秘計の知らせを捨てる（古い知らせを次の場面へ
-- 持ち越さない。見えている秘計の知らせは今までどおり残す）
function naibu.hojiKesu()
	local panels: { Frame } = {}
	for panel, labels in orikaeshiOf do
		if labels.hoji then
			labels.suteRiyu = "Kecchaku"
			table.insert(panels, panel)
		end
	end
	for _, panel in panels do
		if panel.Parent then
			remove(panel)
		end
	end
	-- 枠の無い保持が残っていれば（ここへは来ない）、記録だけ捨てる
	if #HikeiNoticeHoji.kecchaku(hojiJotai, os.clock()) > 0 then
		kakuHoji()
	end
end

-- 見えている知らせが上限を超えていたら、古いものから消す。目標の指示（#184）は件数に数えず、押し出さない
-- （出しておく秒数だけ並びが1件長くなる）。保持している・受け取ったばかりの・表示枠をゆずって隠している秘計の知らせは
-- 数えない（表示枠と保持は別に数える。#144 の PM判断 2026-11-14 の 5）。まだ 1 回も見せていない秘計の知らせ（測っている
-- 途中）は消さずに、保持へ回す（未表示の知らせを押し出して失わない）
local function afureWoKesu()
	for _ = 1, 64 do
		local furui: Frame? = nil
		local kazu = 0
		for index = #shown, 1, -1 do
			local panel = shown[index]
			local labels = orikaeshiOf[panel]
			if
				not mokuhyoOf[panel]
				and not yuzuriOf[panel]
				and not (labels and (labels.hoji or labels.shin))
				and not naibu.kikenChu(panel)
			then
				kazu += 1
				furui = furui or panel
			end
		end
		if kazu <= maxNotices() or not furui then
			break
		end
		local labels = orikaeshiOf[furui]
		if labels and not labels.mietaKoto and not labels.kieru then
			local scaler = list:FindFirstChild("TouchScale")
			local scale = if scaler and scaler:IsA("UIScale") then scaler.Scale else 1
			horyuNi(furui, labels, noticeWidth() * scale, HEIGHT * scale, "Waku", os.clock())
			yuzuriModosu(furui)
		else
			if labels then
				labels.owari = "Oshidashi"
			end
			remove(furui)
		end
	end
	yoryoWoMiru()
end

-- 狭い配置（スマホの小さい画面。足元の帯を使わない幅 700 未満の配置も）で予兆つきの知らせ（罠・敵の秘計。#287）が出ている
-- 間は、出ている急がない知らせ（予兆つきでない知らせ全部。種類では分けない）を切らずに隠し、予兆つきの知らせが消えたら
-- （当たりの後も、消えるまで隠す）隠した時の残りの秒で戻す（#316 の PM判断。ObiJun.kikenKakusuOf・kakushiOf。#182「出している
-- 1 本は切らない」）。広い配置と、予兆つきどうしは今までどおり。残して出す目標の枠は nokoshiMieruKimeru が同じ決まりで隠す。
-- 置き場所を決める前に毎回呼ぶ（haichi）。隠した枠は yuzuriOf にも入れる（naibu.kikenKakushi）。足元の帯を使わない配置では、
-- 隠している間に届いた知らせも隠すので、戻した後に件数を超えていれば今までの決まりで古いものから押し出す（afureWoKesu）。
-- 確認用に、隠した数・戻した数を List の Attribute の KikenKakushi・KikenModoshi に書き、時刻の記録（ObiRireki）に
-- Y-（隠した。中身は枠の LayoutOrder）と Y+（戻した。中身は LayoutOrder と戻して見せておく秒）を書く
kaisu.kikenKakushi = 0
kaisu.kikenModoshi = 0
function naibu.kikenKimeru()
	local ObiJun = require(ReplicatedStorage.Shared.ObiJun)
	local ObiKanri = require(script.Parent.Parent.ObiKanri)
	local kiken = naibu.kikenWakuOf()
	local semai = Ui.isSumaho()
	local now = os.clock()
	local modoshita = false
	for _, panel in table.clone(shown) do
		local labels = orikaeshiOf[panel]
		local kakushi = naibu.kikenKakushi[panel]
		local current = nokoshi
		local hikkomeru = panel ~= kiken
			and not (current ~= nil and current.panel == panel)
			and ObiJun.kikenKakusuOf(semai, kiken ~= nil, labels ~= nil and labels.kikenMade ~= nil)
		if kakushi and not hikkomeru then
			naibu.kikenKakushi[panel] = nil
			yuzuriOf[panel] = nil
			modoshita = true
			kaisu.kikenModoshi += 1
			local nokori = if labels then labels.nokori else kakushi.nokori
			if labels then
				-- 秘計の知らせは、この後の置き場所の決め直しで測り直してから見せる（読ませる時間は隠した間は減っていない）
				labels.kagi = nil
			else
				panel.Visible = true
				if nokori then
					scheduleFade(panel, nokori)
				end
			end
			ObiKanri.rireki(`Y+ {panel.LayoutOrder} {if nokori then string.format("%.2f", nokori) else "-"}`)
		elseif hikkomeru and kiken and not kakushi and not yuzuriOf[panel] and not (labels and labels.hoji) then
			if labels then
				-- 秘計の知らせは、読ませる時間の残りを枠の記録に覚えて消す予約を止め（kakusu）、測っている途中の読み取りを捨てる
				kakusu(panel, labels)
				labels.token += 1
				labels.kagi = nil
				naibu.kikenKakushi[panel] = { nokori = nil }
			else
				local at = panel:GetAttribute("KieruJikoku")
				naibu.kikenKakushi[panel] = ObiJun.kakushiOf(if type(at) == "number" then at else nil, now)
				-- 消す予約をやめる（scheduleFade は、消す時刻が替わった予約を捨てる）
				panel:SetAttribute("KieruJikoku", nil)
			end
			utsushiKesu(panel)
			panel.Visible = false
			yuzuriOf[panel] = kiken
			kaisu.kikenKakushi += 1
			ObiKanri.rireki(`Y- {panel.LayoutOrder}`)
		elseif kakushi and kiken then
			-- 予兆つきの知らせが替わった（前の知らせが消え、次の知らせが出ている）。隠したまま付け替える
			yuzuriOf[panel] = kiken
		end
	end
	list:SetAttribute("KikenKakushi", kaisu.kikenKakushi)
	list:SetAttribute("KikenModoshi", kaisu.kikenModoshi)
	if modoshita then
		-- 帯が空くのを待っている台詞は、戻した知らせが消えるまで待つ（待つ秒数の上限を戻した時から数え直す。数え直さないと、
		-- 知らせ → 予兆つき → 戻した知らせの間に上限が来て、戻した知らせの上に台詞が積まれる）
		ObiKanri.nobashita()
		afureWoKesu()
	end
end

-- 並びの幅と、出している知らせの幅と件数を、今の配置に合わせる。秘計の知らせは、実描画の結果を忘れて置き場所を決め直す
-- （並びの枠 List の大きさは 4 件ぶんのまま。会話の枠の下へ寄せるかは haichi が出している件数で決める）
-- 出ている知らせと固定札の重なりを決め直すきっかけ（固定札の再表示・消えた・会話の開始・端末の区分の変更。
-- HikeiNoticeFuda.saihanteiOf。#144 の PM判断 2026-11-15 09:45）を見て、記録する（List の Attribute の FudaSaihantei
-- 「n=決め直した回数 riyu=理由」）。yobu なら、固定札が出た・消えたときに置き場所を決め直す（固定札を出している間だけ避ける
-- 切り替えのときと、比較用の配置で固定札を動かしているとき。会話の枠と配置の変更は、呼んだ側が決め直す）
local fudaJoken: HikeiNoticeFuda.Joken? = nil
kaisu.fudaSaihanteiKazu = 0
local function fudaJokenWoMiru(yobu: boolean)
	local ato: HikeiNoticeFuda.Joken = {
		fuda = naibu.koteiFudaOf(),
		kaiwa = Ui.shiraseKaiwaWaku() ~= nil,
		kubun = HikeiNoticeFuda.kubunOf(Ui.shiraseTouchLayout().active, Ui.isSumaho(), Ui.isTablet()),
	}
	local riyu = HikeiNoticeFuda.saihanteiOf(fudaJoken, ato)
	fudaJoken = ato
	if #riyu == 0 then
		return
	end
	kaisu.fudaSaihanteiKazu += 1
	kaku("FudaSaihantei", `n={kaisu.fudaSaihanteiKazu} riyu={table.concat(riyu, ",")}`)
	if not yobu or not (table.find(riyu, "Fuda") or table.find(riyu, "FudaKie")) then
		return
	end
	local ugokashita = Players.LocalPlayer:GetAttribute(HikeiNoticeFuda.IDO_ATTRIBUTE) ~= nil
	if ugokashita or shikenOf("fuda", Config.TouchControls.HikeiNoticeFudaMieruDake) then
		haichi()
	end
end

-- 見えている知らせのうち、出している固定札（実描画の範囲）に重なっている数を記録する（List の Attribute の FudaKasanari は
-- 今の数、FudaKasanariKaisu は重なりが始まった回数）。置き場所は変えない（見張りだけ）
kaisu.fudaKasanariKaisu = 0
function naibu.fudaKasanariWoMiru()
	local fuda = naibu.koteiFudaJitsuOf()
	local shirase: { TouchLayout.Rect } = {}
	if fuda then
		for _, panel in shown do
			local labels = orikaeshiOf[panel]
			if labels and labels.mieru and panel.Visible and not yuzuriOf[panel] then
				local p, z = panel.AbsolutePosition, panel.AbsoluteSize
				table.insert(shirase, { x = p.X, y = p.Y, width = z.X, height = z.Y })
			end
		end
	end
	local kazu = HikeiNoticeFuda.kasanariOf(fuda, shirase)
	if kazu > 0 and (list:GetAttribute("FudaKasanari") or 0) == 0 then
		kaisu.fudaKasanariKaisu += 1
		kaku("FudaKasanariKaisu", kaisu.fudaKasanariKaisu)
	end
	kaku("FudaKasanari", kazu)
end

-- 枠の先出しの見張り（記録だけ）: 秘計の知らせで、まだ見せていない（置いて測っている・保持している）のに、枠の地が透明で
-- ないまま画面に出ているコマを数える（List の Attribute の WakuSakidashi。0 のままなら、文字より先に枠だけが出ていない）
kaisu.wakuSakidashi = 0
function naibu.wakuSakidashiWoMiru()
	for _, panel in shown do
		local labels = orikaeshiOf[panel]
		if labels and not labels.mieru and panel.Visible and panel.BackgroundTransparency < 1 then
			kaisu.wakuSakidashi += 1
			kaku("WakuSakidashi", kaisu.wakuSakidashi)
			return
		end
	end
end

-- コマ単位の見張り（記録だけ。HikeiNoticeKoma）: 秘計の知らせごとに、本物の枠の実描画・画素が出ているか・出している写しの
-- 範囲を、出している固定札と会話の枠の実描画（koteiFudaJitsuOf・kaiwaJitsuOf）と比べて数える
function naibu.gasoOf(panel: Frame): boolean
	if not panel.Visible then
		return false
	end
	if panel.BackgroundTransparency < 1 then
		return true
	end
	for _, child in panel:GetDescendants() do
		if child:IsA("TextLabel") then
			if child.TextTransparency < 1 or child.TextStrokeTransparency < 1 or child.BackgroundTransparency < 1 then
				return true
			end
		elseif child:IsA("Frame") then
			if child.BackgroundTransparency < 1 then
				return true
			end
		elseif child:IsA("UIStroke") then
			if child.Transparency < 1 then
				return true
			end
		end
	end
	return false
end
-- コマ単位の見張りを動かすか決め直す（比較・診断の間だけ。#144 の PM判断 2026-11-15 13:45）: 切り替え koma の決め打ちか、
-- 既定（HikeiNoticeKomaShindan）か、比較用の切り替え・候補（E・F・固定札と同居させる配置）のどれかが既定と違う間。
-- 本人の Attribute が変わったときだけ決め直し、毎コマは読まない。List の Attribute の KomaShindan に書く
local KOMA_HIKAKU: { [string]: boolean } = {
	bunrui = Config.TouchControls.HikeiNoticeBunrui,
	sousa = Config.TouchControls.HikeiNoticeSousaYokushi,
	jump = Config.TouchControls.HikeiNoticeJumpHoshu,
	fuda = Config.TouchControls.HikeiNoticeFudaMieruDake,
	sage = Config.TouchControls.HikeiNoticeKeizokuSage,
	mamoru = Config.TouchControls.HikeiNoticeSousaMamoru,
	jun = Config.TouchControls.HikeiNoticeYusenJun,
	keizoku = Config.TouchControls.HikeiNoticeKeizokuMamoru,
	tanbun = Config.TouchControls.HikeiNoticeShippaiTanbun,
}
local function komaShindanWoMiru()
	local player = Players.LocalPlayer
	local atai: { [string]: unknown } = {}
	for komoku in KOMA_HIKAKU do
		atai[komoku] = player:GetAttribute(HikeiNotice.SHIKEN_ATTRIBUTE[komoku])
	end
	local koho = player:GetAttribute(HikeiNotice.KOHO_ATTRIBUTE)
	local eKitei, fKitei = Config.TouchControls.HikeiNoticeEKoho, Config.TouchControls.HikeiNoticeFKoho
	local fudaKitei = Config.TouchControls.HikeiNoticeFudaKoho
	local hikakuChu = HikeiNotice.hikakuChuOf(atai, KOMA_HIKAKU)
		or HikeiNotice.eKohoOf(koho, eKitei) ~= eKitei
		or HikeiNotice.fKohoOf(koho, fKitei) ~= fKitei
		or HikeiNoticeFuda.kohoOf(player:GetAttribute(HikeiNoticeFuda.ATTRIBUTE), fudaKitei)
			~= HikeiNoticeFuda.kohoOf(nil, fudaKitei)
	komaShindan = HikeiNoticeKoma.shindanOf(
		player:GetAttribute(HikeiNotice.SHIKEN_ATTRIBUTE.koma),
		Config.TouchControls.HikeiNoticeKomaShindan,
		hikakuChu
	)
	kaku("KomaShindan", komaShindan)
end
function naibu.komaWoMiru()
	if not komaShindan then
		return
	end
	local ken: { HikeiNoticeKoma.Ken } = {}
	for _, panel in shown do
		local labels = orikaeshiOf[panel]
		if not labels then
			continue
		end
		local p, z = panel.AbsolutePosition, panel.AbsoluteSize
		local utsushi: TouchLayout.Rect? = nil
		local waku = utsushiOf[panel]
		local naka = if waku then waku:FindFirstChild("Naka") else nil
		if naka and naka:IsA("GuiObject") then
			local up, uz = naka.AbsolutePosition, naka.AbsoluteSize
			utsushi = { x = up.X, y = up.Y, width = uz.X, height = uz.Y }
		end
		table.insert(ken, {
			id = labels.id,
			shurui = labels.shurui,
			miseteiru = labels.mieru,
			deteiru = panel.Visible,
			gaso = naibu.gasoOf(panel),
			hani = { x = p.X, y = p.Y, width = z.X, height = z.Y },
			utsushi = utsushi,
		})
	end
	if #ken > 0 and HikeiNoticeKoma.kazoeru(komaJotai, ken, naibu.koteiFudaJitsuOf(), kaiwaJitsuOf()) then
		kakuKoma()
	end
end

-- 保持している間に、本人が受けた効果が終わった知らせの優先を下げる（切り替え HikeiNoticeKeizokuSage と分類のときだけ。
-- #144 の PM判断 2026-11-15 11:45）。続いているかは、サーバーが本人について置いた事実だけで決める: 大喝の動揺は、サーバーが
-- 本人の頭に付ける「動揺」の札（DaikatsuService の Doyo。動揺が解けたら外す）。札を 1 回も見ていない間・体が無い間は
-- 分からない（下げない）。経った秒数や、対象の載っていない期限切れの知らせからは決めない
function naibu.keizokuWoMiru()
	if not shikenOf("sage", Config.TouchControls.HikeiNoticeKeizokuSage) then
		return
	end
	for _, labels in orikaeshiOf do
		local bunrui = labels.bunrui
		local miru = if labels.hikei then KEIZOKU[labels.hikei] else nil
		if not bunrui or bunrui.riyu ~= "UketaIma" or not miru then
			continue
		end
		local owatta: boolean
		labels.keizokuMita, owatta = HikeiNoticeHoji.owariOf(labels.keizokuMita, miru())
		if not owatta then
			continue
		end
		-- 下げた後の分類を、保持の記録（出す順・落とす順）と枠の控え（ゆずる判断・記録）の両方に同じ値で持たせる
		local ato = HikeiNoticeHoji.sageru(hojiJotai, labels.id)
		if ato then
			labels.bunrui = ato
			kaku("KeizokuSage", `n={HikeiNoticeHoji.sageKazuOf(hojiJotai)} saigo={labels.id}`)
			kakuHoji()
		end
	end
end

local function applyLayout()
	fudaJokenWoMiru(false)
	local width = noticeWidth()
	list.Size = UDim2.fromOffset(width, (HEIGHT + GAP) * MAX_NOTICES)
	kaiwaOsu, kaiwaTashi = false, 0
	-- 配置・倍率が変わった。この中の計測には写しを出さず、古い配置で控えた範囲も忘れる
	utsushiTomeru = true
	table.clear(mietaHani)
	for _, panel in shown do
		local labels = orikaeshiOf[panel]
		if labels then
			labels.kagi = if labels.kieru then labels.kagi else nil
			labels.ueTashi, labels.ueNg, labels.shiboriNg, labels.shiboriNgSubete = 0, false, {}, false
			labels.eNg, labels.eTashi = false, 0
			labels.fNg, labels.fTashi = false, 0
			labels.motoNg, labels.shiboriTashi, labels.motoKagi = false, 0, nil
			labels.akirame = false
			labels.hakatta = 0
			-- 短い文でも置けなかった印と、控えていた全文の実描画の結果も忘れる（新しい配置で確かめ直す）
			labels.tanbunNg, labels.zenJotai = false, nil
		else
			panel.Size = UDim2.fromOffset(width, HEIGHT)
		end
	end
	afureWoKesu()
	haichi()
	utsushiTomeru = false
end

fadeOut = function(panel: Frame)
	if not panel.Parent then
		return
	end
	-- 消し始めた制圧の知らせには、次の制圧をまとめない
	if seiatsu and seiatsu.panel == panel then
		seiatsu = nil
	end
	-- 消し始めた敵将の撃破の札にも、次の撃破をまとめない（離れて届いた撃破は、新しい札で出す）
	local uchitoriFuda = naibu.uchitoriFuda
	if uchitoriFuda and uchitoriFuda.panel == panel then
		naibu.uchitoriFuda = nil
	end
	local labels = orikaeshiOf[panel]
	if labels then
		labels.kieru = true
	end
	naibu.obi.kieru(panel)
	local info = TweenInfo.new(FADE_TIME)
	TweenService:Create(panel, info, { BackgroundTransparency = 1 }):Play()
	for _, child in panel:GetDescendants() do
		if child:IsA("TextLabel") then
			TweenService:Create(child, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		elseif child:IsA("Frame") then
			TweenService:Create(child, info, { BackgroundTransparency = 1 }):Play()
		elseif child:IsA("UIStroke") then
			-- 薄い金属の縁も地と一緒に消す
			TweenService:Create(child, info, { Transparency = 1 }):Play()
		end
	end
	task.delay(FADE_TIME, function()
		if panel.Parent then
			remove(panel)
		end
	end)
end

-- 札 panel を透明にする（見た目は帯で出す。並びの中の場所と大きさは残る）
function naibu.toumeiNi(panel: Frame)
	panel.BackgroundTransparency = 1
	for _, child in panel:GetDescendants() do
		if child:IsA("TextLabel") then
			child.TextTransparency, child.TextStrokeTransparency = 1, 1
		elseif child:IsA("Frame") then
			child.BackgroundTransparency = 1
		elseif child:IsA("UIStroke") then
			child.Transparency = 1
		end
	end
end

-- 札に持たせる音 oto から決めた色と太さの帯。koho は文の候補（長い順）、namae は文の中で軍 gun の色にする名前
function naibu.obiNew(koho: { string }, oto: HokokuOto.Oto, namae: { string }?, gun: string?): ShiraseObiHyoji.Obi
	local iro = {}
	for _, na in namae or {} do
		table.insert(iro, { na = na, gun = gun or "" })
	end
	return { koho = koho, sugata = naibu.obiKeisan.sugataOf(oto, PLAYER_GUN), namae = iro }
end

-- 目標の指示の文 bun の帯
function naibu.obiMokuhyo(bun: string): ShiraseObiHyoji.Obi
	return { koho = { bun }, sugata = naibu.obiKeisan.MOKUHYO, namae = {} }
end

-- 出している札の帯の文を替える（まとめた撃破と制圧・段の替わった目標）。帯で出していない札は何もしない
function naibu.obiKaeru(panel: Frame, obi: ShiraseObiHyoji.Obi)
	if naibu.obi.bunOf(panel) then
		naibu.obi.kimeru(panel, obi)
	end
end

-- 知らせ1件を並びの一番上に出す。color は左端の帯の色（見出しは shippai でなければ白へ寄せた同じ色）、shippai は失敗の知らせか、
-- scaled は見出しを枠の幅に入らなければ縮めるか（上忍の軍団の知らせ。名前を切らない）、
-- mokuhyo は目標の指示か（件数に数えず、押し出さない）、hikei は秘計の知らせか（置き場所と表示枠は
-- haichi が決める）、obi は足元に積む画面で札の代わりに見せる帯。枠と見出しと添える文を返す
local function showPanel(
	title: string,
	detail: string,
	color: Color3,
	shippai: boolean,
	scaled: boolean,
	mokuhyo: boolean?,
	hikei: boolean?,
	-- 並びの一番下に置く（残して出す目標の枠。省くと一番上）
	saigo: boolean?,
	-- 札に持たせる音（#381。札が初めて画面に見えたコマで鳴る。naibu.otoOf）。音の無い札は省く
	oto: HokokuOto.Oto?,
	obi: ShiraseObiHyoji.Obi?
): (Frame, TextLabel, TextLabel)
	order -= 1
	local titleLabel = Ui.text({
		Name = "Title",
		Position = UDim2.fromOffset(STRIPE + 10, TITLE_Y),
		Size = UDim2.new(1, -(STRIPE + 20), 0, TITLE_HEIGHT),
		Font = Ui.Font.Heavy,
		TextSize = Ui.TextSize.Large,
		TextColor3 = if shippai then Ui.Color.Text else color:Lerp(Color3.new(1, 1, 1), 0.45),
		TextStrokeTransparency = 0.5,
		Text = title,
	})
	if scaled then
		-- 幅に入る間は秘計の知らせと同じ大きさ、入らなければ添える文の大きさまで縮める
		titleLabel.TextScaled = true
		Ui.create("UITextSizeConstraint", {
			MaxTextSize = Ui.TextSize.Large,
			MinTextSize = Ui.TextSize.Small,
			Parent = titleLabel,
		})
	end
	local detailLabel = Ui.text({
		Name = "Detail",
		Position = UDim2.fromOffset(STRIPE + 10, TITLE_Y + TITLE_HEIGHT),
		Size = UDim2.new(1, -(STRIPE + 20), 0, DETAIL_HEIGHT),
		TextSize = Ui.TextSize.Small,
		TextStrokeTransparency = 0.6,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = detail,
	})
	-- 枠は HUD の一時の知らせの意匠（墨の地・薄い金属の縁。HudIsho.shirase）。左端の帯で発動者の軍（失敗は灰色）を示す
	local panel = HudIsho.shirase({
		Name = "Notice",
		LayoutOrder = if saigo then NOKOSHI_ORDER else order,
		Size = UDim2.fromOffset(noticeWidth(), HEIGHT),
	}, {
		Ui.create("Frame", {
			Name = "Stripe",
			Size = UDim2.new(0, STRIPE, 1, 0),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
		}),
		titleLabel,
		detailLabel,
	})
	-- 足元の会話の帯の場所に積む間は、札を透明にして、画面の左右いっぱいの帯を見せる（ShiraseObiHyoji）
	if obi and Ui.obiShiraseShita() then
		naibu.toumeiNi(panel)
		naibu.obi.kimeru(panel, obi)
	end
	panel.Parent = list
	-- shown は並びの上から順（置き場所の計算 haichi が、この順で段を数える）
	if saigo then
		table.insert(shown, panel)
	else
		table.insert(shown, 1, panel)
	end
	if mokuhyo then
		mokuhyoOf[panel] = true
	end
	if oto then
		naibu.otoOf[panel] = oto
	end
	-- 秘計の知らせは、置き場所が決まるまで表示枠を使わない（show が続きを決める。読ませる時間は見せてから数える）
	if not hikei then
		afureWoKesu()
		haichi()
		scheduleFade(panel)
	end
	return panel, titleLabel, detailLabel
end

-- oto は札に持たせる音（#381。秘計の発動の音。札を見せたコマで鳴る）。音の無い知らせは省く
local function show(notice: HikeiNotice.Notice, oto: HokokuOto.Oto?)
	-- 同じ操作・同じ結果の重複は、保持している（まだ見せていない）知らせへまとめる（保持を増やさない。違う結果は別の知らせ）
	local now = os.clock()
	-- 本人の操作との対応づけ（切り替えのときだけ。HikeiNoticeSousa）。対象と効果が同じだと確かめられる置き換えだけ出さない:
	-- 本人の失敗で、同じ秘計のもっと新しい本人の操作の結果が届いているもの（遅れて届いた失敗・まだ見せていない失敗。数は
	-- SousaKiroku）。発動・打ち消し・期限切れは、対象が知らせに載っていないので捨てない（#144 の PM判断 2026-11-15 09:45）。
	-- 集約の鍵にも連番を入れる（種類・秘計・理由が同じでも、別の操作の結果はまとめない）
	local sousaOn = shikenOf("sousa", Config.TouchControls.HikeiNoticeSousaYokushi)
	if sousaOn then
		local yokushi = HikeiNoticeSousa.uketaOf(sousaJotai, {
			shurui = notice.kind,
			dare = notice.dare,
			sousa = notice.sousa,
			uketa = now,
			tani = HikeiNoticeSousa.taniOf(notice),
		})
		if yokushi then
			HikeiNoticeSousa.kazoeru(sousaJotai, yokushi)
			kaku("SousaKiroku", HikeiNoticeSousa.kirokuOf(sousaJotai))
			kaku(
				"SaigoYokushi",
				string.format(
					"%s %s op=%s tani=%s",
					yokushi,
					notice.kind,
					tostring(notice.sousa),
					HikeiNoticeSousa.taniOf(notice) or "-"
				)
			)
			return
		end
		local furui: { Frame } = {}
		for panel, labels in orikaeshiOf do
			if labels.mietaKoto or labels.kieru then
				continue
			end
			local furuiKen: HikeiNoticeSousa.Ken = {
				shurui = labels.shurui,
				dare = labels.dare,
				sousa = labels.sousa,
				uketa = labels.uketa,
				tani = labels.tani,
			}
			local riyu = HikeiNoticeSousa.furuiOf(sousaJotai, furuiKen)
			if riyu then
				HikeiNoticeSousa.kazoeru(sousaJotai, riyu)
				labels.suteRiyu = riyu
				labels.owari = `Yokushi:{riyu}`
				-- 抑止した知らせの番号・種類・連番・単位と、置き換えた側（同じ単位の新しい状態）の種類と連番
				kaku(
					"SaigoYokushi",
					string.format(
						"%s %d:%s op=%s tani=%s by=%s",
						riyu,
						labels.id,
						labels.shurui,
						tostring(labels.sousa),
						labels.tani or "-",
						HikeiNoticeSousa.okikaeOf(sousaJotai, furuiKen) or "-"
					)
				)
				table.insert(furui, panel)
			end
		end
		for _, panel in furui do
			if panel.Parent then
				remove(panel)
			end
		end
		kaku("SousaKiroku", HikeiNoticeSousa.kirokuOf(sousaJotai))
	end
	local nakami: HikeiNoticeHoji.Nakami = {
		kind = notice.kind,
		hikei = notice.hikei,
		userName = notice.userName,
		gun = notice.gun,
		reason = notice.reason,
		sousa = if sousaOn then notice.sousa else nil,
	}
	local matomeKagi = HikeiNoticeHoji.kagiOf(nakami)
	local onaji = HikeiNoticeHoji.matomeOf(hojiJotai, matomeKagi)
	if onaji and HikeiNoticeHoji.matomeru(hojiJotai, onaji, now) then
		kakuHoji()
		return
	end
	local shippai = notice.kind == "Shippai"
	local color = if shippai then FAILURE_COLOR else Colors.Gun[notice.gun]
	-- 分類を効かせる切り替えのとき、本人が効果を直接受けた発動（eikyo が Jibun）は、受けた結果の文にする（「発動」だけで
	-- 終わらせない。#144 の PM判断 2026-11-14 23:00 の 5）。切り替えが off なら今までの文
	local bunruiOn = shikenOf("bunrui", Config.TouchControls.HikeiNoticeBunrui)
	local uketaBun = if bunruiOn then HikeiNotice.uketaDetailOf(notice) else nil
	local uketaKugiri = if bunruiOn then HikeiNotice.uketaKugiriOf(notice) else nil
	local midashi = HikeiNotice.titleOf(notice)
	local soeru = uketaBun or HikeiNotice.detailOf(notice)
	local panel, title, detail = showPanel(midashi, soeru, color, shippai, false, false, true, nil, oto, {
		koho = { Moji.get("ShiraseObi.Tsunagi", { na = midashi, bun = soeru }) },
		sugata = naibu.obiKeisan.sugataOfHikei(notice.kind, notice.gun, PLAYER_GUN),
		namae = if shippai then {} else { { na = notice.userName, gun = notice.gun } },
	})
	hikeiId += 1
	local zenKugiri = uketaKugiri or HikeiNotice.detailKugiriOf(notice)
	-- 本人の失敗の短い文（切り替え HikeiNoticeShippaiTanbun のときに、全文が固定札に掛かって置けなければ使う）
	local tanbun, tanKugiri = HikeiNotice.tanbunOf(notice)
	local labels: HikeiWaku = {
		id = hikeiId,
		shurui = notice.kind,
		title = title,
		detail = detail,
		bun = detail.Text,
		kugiri = zenKugiri,
		mieru = false,
		kieru = false,
		hoji = false,
		kagi = nil,
		token = 0,
		-- 当たりまでの予兆がある知らせは、当たるまでは消さない
		nokori = math.max(naibu.noticeByo(panel), if notice.kind == "Hatsudo" then notice.yocho or 0 else 0),
		miseta = 0,
		ueTashi = 0,
		ueNg = false,
		shiboriNg = {},
		shiboriNgSubete = false,
		hakatta = 0,
		mitame = nil,
		suteRiyu = nil,
		matomeKagi = matomeKagi,
		shin = true,
		motoNg = false,
		shiboriTashi = 0,
		motoKagi = nil,
		akirame = false,
		eNg = false,
		eTashi = 0,
		fNg = false,
		fTashi = 0,
		sousa = notice.sousa,
		dare = notice.dare,
		tani = HikeiNoticeSousa.taniOf(notice),
		bunrui = if bunruiOn then HikeiNoticeBunrui.bunruiOf(notice) else nil,
		hikei = notice.hikei,
		keizokuMita = false,
		tanbun = tanbun,
		tanKugiri = tanKugiri,
		zenbun = detail.Text,
		zenKugiri = zenKugiri,
		tanbunChu = false,
		tanbunNg = false,
		zenJotai = nil,
		tanMieta = false,
		tanYomi = 0,
		uketa = now,
		basho = "-",
		mietaKoto = false,
		machi = 0,
		yomi = 0,
		mk = "",
		owari = nil,
		kikenMade = if notice.kind == "Hatsudo" and notice.yocho then now + notice.yocho else nil,
	}
	orikaeshiOf[panel] = labels
	panel:SetAttribute("Id", labels.id)
	-- 当たりまで守る知らせ（#287）。守り終えたら、件数を超えている分を今の決まりで押し出す
	local yocho = labels.kikenMade and notice.yocho
	if yocho then
		panel:SetAttribute("Yocho", yocho)
		task.delay(yocho + 0.05, afureWoKesu)
	end
	-- 置き場所が決まるまで見せない（読ませる時間は見せてから数える）。元の場所に置ける知らせは、同じ処理の中ですぐ見せる
	panel:SetAttribute("KieruJikoku", nil)
	kakusu(panel, labels)
	panel:SetAttribute("Jotai", "Hakari")
	haichi(panel)
end

-- 出している（消し始めていない）敵将の撃破の札に、次の撃破の知らせ notice をまとめる（#213 の PM判断 2026-12-01 17:30
-- 「札が出る前・出ている間に届いた撃破は 1 枚にまとめる。制圧の『×2』と同じ形」）。まとめたら true。出している札が
-- 無ければ false で、呼んだ側が新しい札を出す（離れて届いた 2 回目は今までどおり出る）。別の将なら見出しを書き換えて
-- （GundanNotice.uchitoriTitleOf。「岩爺・近習を撃破！ ×2」）、最後の撃破から数えて消す（byo は戦闘の終わりの短い秒数。
-- ObiKanri.owariByo）。同じ将の 2 回目（残った兵が尽きた時）は、札の文も消える時刻も変えない。文が増えた時は、札に撃破の
-- 音をもう 1 度持たせる（#381。増えた文が見えたコマで鳴る。2 回目の同じ将は文が変わらないので鳴らさない）。確認用に、まとめた
-- 回数を List の Attribute の UchitoriMatomeKaisu に書く
function naibu.uchitoriMatomeru(notice: GundanNotice.Notice, byo: number?): boolean
	local fuda = naibu.uchitoriFuda
	if not fuda or not fuda.panel.Parent then
		return false
	end
	local ObiKanri = require(script.Parent.Parent.ObiKanri)
	local fueta = GundanNotice.uchitoriIreru(fuda.matome, notice)
	if fueta then
		fuda.title.Text = GundanNotice.uchitoriTitleOf(fuda.matome)
		naibu.obiKaeru(
			fuda.panel,
			naibu.obiNew(
				{ fuda.title.Text },
				HokokuOto.otoGundan(notice.kind, notice.gun, notice.name),
				{ GundanNotice.uchitoriNaOf(fuda.matome) },
				notice.gun
			)
		)
		-- まとめた札は並びの一番上へ上げ、最後の撃破から数えて消す（制圧と同じ。帯の場所に出す画面は 1 件だけなので
		-- 並びは変わらない）
		order -= 1
		fuda.panel.LayoutOrder = order
		local index = table.find(shown, fuda.panel)
		if index then
			table.remove(shown, index)
		end
		table.insert(shown, 1, fuda.panel)
		haichi()
		scheduleFade(fuda.panel, byo)
		-- 台詞が札の消えるのを待つ秒数の上限も数え直させる（札の上に台詞を積まない）
		ObiKanri.nobashita()
		naibu.otoOf[fuda.panel] = HokokuOto.otoGundan(notice.kind, notice.gun, notice.name)
	end
	kaisu.uchitoriMatomeKaisu += 1
	list:SetAttribute("UchitoriMatomeKaisu", kaisu.uchitoriMatomeKaisu)
	local kazu = if fueta then `x{fuda.matome.kazu}` else "same"
	ObiKanri.rireki(`N= Uchitori {notice.id or "-"} {kazu}`)
	return true
end

-- 自分のキャラクターの水平の位置（受け手から遠い知らせ。#561。ObiTooku）。キャラクターが無ければ nil（近い扱いで今までどおり出す）
function naibu.jibunIchi(): { x: number, z: number }?
	local character = Players.LocalPlayer.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root and root:IsA("BasePart") then
		return { x = root.Position.X, z = root.Position.Z }
	end
	return nil
end

-- まとめの鍵（ObiTooku.kagiOf）ごとの、帯で待っている遠い一時退避・予備兵なしの知らせ（届いた順。#561）
naibu.tookuMachi = {} :: { [string]: { GundanNotice.Notice } }

-- 遠い一時退避・予備兵なしの知らせ notice を、同じ鍵 kagi の待ちに足し、帯に渡す「出す処理」を返す（#561）。出す処理は、
-- その時までに待っていた同じ鍵の知らせを 1 枚の札にまとめて出す（GundanNotice.tookuMatomeOf。帯は同じまとめの鍵の知らせを
-- 一緒に取り出す。ObiJun.matomeOf）。2 件目からの出す処理は、もう出したので枠を出さない（ObiKanri が飛ばす）
function naibu.tookuIreru(kagi: string, notice: GundanNotice.Notice): () -> ()
	local machi = naibu.tookuMachi[kagi] or {}
	naibu.tookuMachi[kagi] = machi
	table.insert(machi, notice)
	return function()
		local matome = naibu.tookuMachi[kagi]
		naibu.tookuMachi[kagi] = nil
		if matome and #matome > 0 then
			local ObiKanri = require(script.Parent.Parent.ObiKanri)
			naibu.showGundan(GundanNotice.tookuMatomeOf(matome), ObiKanri.owariByo())
		end
	end
end

-- 同じ上忍の、待っている遠い退避の知らせを外す（その上忍の次の知らせが届いた。古い様子を後から出さない。#561）
function naibu.tookuHazusu(name: string, jonin: string?)
	for _, machi in naibu.tookuMachi do
		for index = #machi, 1, -1 do
			if GundanNotice.onajiJonin(machi[index].jonin, machi[index].name, jonin, name) then
				table.remove(machi, index)
			end
		end
	end
end

-- 上忍の軍団の知らせ（一時退避・再出撃・撤退・敵将の撃破）。帯は上忍の軍の色。自分の軍の上忍の一時退避・予備兵なし・撤退は
-- 危機の知らせ。添える文の無い知らせ（敵将の撃破）は、見出しを枠の高さの真ん中に置く。
-- byo は出しておく秒数（戦闘の終わりに短く出す敵将の撃破。ObiKanri.owariByo。省くとふだんの秒数）。敵将の撃破の枠には
-- Attribute の Uchitori を付ける（戦闘の終わりに、ObiKanri がこの枠だけを縮める・消す。start の setOwari）。
-- 敵将の撃破は、出している札があればそれにまとめる（uchitoriMatomeru。待っていた撃破を一緒に取り出した時の 2 件目から）
function naibu.showGundan(notice: GundanNotice.Notice, byo: number?)
	local detail = GundanNotice.detailOf(notice)
	local shurui = DaiEnshutsu.shiraseShuruiOfGundan(notice.kind, notice.gun, PLAYER_GUN)
	-- 相手の軍の上忍の一時退避は、1 段しか入らない間、進んだばかりの段の新しい目標へゆずる（出さない。#159 の PM判断
	-- 2026-11-19 09:45。出さないので音も鳴らさない。#381）。後から段が進んだ・台詞が出たときは taihiYuzuriMiru が消す
	local yuzureru = Dankai.taihiShiraseOf(notice.kind, shurui == "Kiki")
	-- 同じ上忍の前の退避の知らせを、台詞の順番待ちで持ったままなら捨てる（この知らせが今の様子を伝える）
	naibu.taihiMotsuSuteru(notice.name, notice.jonin)
	-- 待ち始めたときの知らせの番号（待たなければ nil。番号は新しいほど小さい）
	local machiOrder: number? = nil
	local function dasu()
		if notice.kind == "Uchitori" and naibu.uchitoriMatomeru(notice, byo) then
			return
		end
		if yuzureru and taihiYuzuruIma(notice.jonin) then
			taihiYuzuriKaku(notice.name, notice.jonin, HokokuOto.otoGundan(notice.kind, notice.gun, notice.name))
			return
		end
		if yuzureru then
			naibu.taihiHandanKaku("Dasu", notice.jonin)
		end
		-- 待つ間に後から出た知らせで並びが埋まっていたら、出さない（Dankai.taihiOsareOf。待たずに出していれば、後の知らせに
		-- 押し出されていた。待った分だけ遅れて出すと、後から届いた危機の知らせを 1 コマで押し出した。2026-11-19 の Studio）
		if machiOrder then
			local ato = 0
			for _, each in shown do
				local labels = orikaeshiOf[each]
				if
					each.LayoutOrder < machiOrder
					and not mokuhyoOf[each]
					and not yuzuriOf[each]
					and not (labels and (labels.hoji or labels.shin))
				then
					ato += 1
				end
			end
			if Dankai.taihiOsareOf(ato, maxNotices()) then
				kaisu.taihiOsare += 1
				list:SetAttribute("TaihiOsare", kaisu.taihiOsare)
				return
			end
		end
		-- 見出しは、今の知らせの幅に縮める下限の文字で 1 行に入る候補を選ぶ（窮地の知らせの「カルマ・アトザ・アウンが…」は、
		-- 狭いタッチの配置では「カルマら3人が…」。#372）
		local haba = noticeWidth() - (STRIPE + 20) - ORIKAESHI_YUTORI
		local midashi = GundanNotice.titleOf(notice, function(text: string): boolean
			return TextService:GetTextSize(text, Ui.TextSize.Small, Ui.Font.Heavy, Vector2.new(4096, 4096)).X <= haba
		end)
		local panel, title, detailLabel = showPanel(
			midashi,
			detail,
			Colors.Gun[notice.gun],
			false,
			true,
			nil,
			nil,
			nil,
			HokokuOto.otoGundan(notice.kind, notice.gun, notice.name),
			naibu.obiNew(
				GundanNotice.titleKohoOf(notice),
				HokokuOto.otoGundan(notice.kind, notice.gun, notice.name),
				GundanNotice.titleNamesOf(notice),
				notice.gun
			)
		)
		-- 出す途中の並べ直しが、待っていた別の知らせを出してこの枠を押し出していたら覚えない
		if yuzureru and panel.Parent then
			taihiOf[panel] = { name = notice.name, jonin = notice.jonin }
		end
		if detail == "" then
			title.Position = UDim2.fromOffset(STRIPE + 10, (HEIGHT - title.Size.Y.Offset) / 2)
			detailLabel.Visible = false
		end
		if notice.kind == "Uchitori" then
			panel:SetAttribute("Uchitori", true)
			-- 次に届く撃破をまとめる先にする（押し出されてもう無い枠は覚えない）
			if panel.Parent then
				local matome = GundanNotice.uchitoriNew()
				GundanNotice.uchitoriIreru(matome, notice)
				naibu.uchitoriFuda = { panel = panel, title = title, matome = matome }
			end
		end
		if byo and panel.Parent then
			scheduleFade(panel, byo)
		end
	end
	-- 段の進み（workspace の Attribute）は、知らせの次のコマに届くことがある（2026-11-19 の Studio。待たずに出すと、退避の
	-- 知らせが 1 コマだけ出て消え、先に出ていたほかの知らせも押し出した）。ゆずるかもしれない間は、少し待ってから決める
	-- 目標の枠を時間で消した後（#201）も待つ（段の進みが後から届くと、消えていた枠が出し直される）
	if
		yuzureru
		and not taihiYuzuruIma(notice.jonin)
		and Dankai.taihiMatsuOf(Ui.shiraseTouchLayout().active, nokoshi ~= nil)
	then
		-- ここでは「すぐ出す」（Dankai.taihiSuguOf）を見ない。退避の台詞が同じ回に先に届いていると、並びの置き直しがまだで
		-- niDanAki が台詞の枠を置く前の値のまま（狭い画面でも 2 段が入る値）になる。置き直した後の taihiMachiMiru が決める
		machiOrder = order
		kaisu.taihiMachi += 1
		list:SetAttribute("TaihiMachi", kaisu.taihiMachi)
		local machi = {
			name = notice.name,
			jonin = notice.jonin,
			dasu = dasu :: (() -> ())?,
			motsu = false,
			motanai = false,
			dasuJikoku = nil :: number?,
			oto = HokokuOto.otoGundan(notice.kind, notice.gun, notice.name) :: HokokuOto.Oto?,
		}
		table.insert(taihiMachiChu, machi)
		task.delay(Config.Dankai.TaihiMachiByo, function()
			-- その上忍の退避の台詞が会話の枠の順番を待っているなら、出さずに持っておく（2 人を同時に倒したときの 2 人目。
			-- 台詞の番が来たらゆずり、出ないまま順番待ちから外れたら出す。taihiMachiMiru。#159 の PM判断 2026-11-19 11:45）。
			-- 台詞がもう出ていてゆずる場面は、下の dasu がゆずる
			if
				machi.dasu
				and not machi.motanai
				and not taihiYuzuruIma(notice.jonin)
				and naibu.taihiMotsuIma(notice.jonin)
			then
				machi.motsu = true
				kaisu.taihiMotsu += 1
				naibu.taihiHandanKaku("Motsu", notice.jonin)
				list:SetAttribute("TaihiMotsu", kaisu.taihiMotsu)
				-- 前の台詞が長く続いて、待っている退避の台詞が期限切れになったら（番が来ても出ない）、その時点で知らせを出す
				task.delay(Config.TaihiSerifu.MachiMax + 0.1, taihiMachiMiru)
				return
			end
			local index = table.find(taihiMachiChu, machi)
			if index then
				table.remove(taihiMachiChu, index)
			end
			-- 待つ間にすぐ出していたら（taihiMachiMiru）、何もしない
			if machi.dasu then
				machi.dasu = nil
				dasu()
			end
		end)
		return
	end
	dasu()
end

-- 士気の知らせ（途中で着いた将の鼓舞・攻城兵器・窮地・段の効果）。帯は士気を上げた軍の色。添える文は無いので、見出しを
-- 枠の高さの真ん中に置く。音は札に持たせ、札が見えたコマで鳴る（#381。上げた軍が味方なら歓声、敵なら太鼓。前は #355 の
-- PM判断 2026-12-05 20:20 で受けた時に鳴らしていた）
function naibu.showShiki(notice: ShikiNotice.Notice)
	local text = ShikiNotice.titleOf(notice, PLAYER_GUN)
	local _, title, detailLabel = showPanel(
		text,
		"",
		Colors.Gun[notice.gun],
		false,
		true,
		nil,
		nil,
		nil,
		HokokuOto.otoShiki(notice.kind, notice.gun),
		naibu.obiNew({ text }, HokokuOto.otoShiki(notice.kind, notice.gun))
	)
	title.Position = UDim2.fromOffset(STRIPE + 10, (HEIGHT - title.Size.Y.Offset) / 2)
	detailLabel.Visible = false
	kaisu.shikiKaisu += 1
	list:SetAttribute("ShikiShiraseKaisu", kaisu.shikiKaisu)
	list:SetAttribute("SaigoShikiShirase", text)
end

-- 味方軍の前線の拠点の危機の案内（#134 の PM判断 2026-11-15 11:45。文は ReplicatedStorage.Shared.KyotenKiki）。帯は自分の軍の色。
-- 危機の知らせで、添える文は無いので、見出しを枠の高さの真ん中に置く
-- names は危険な拠点の名前（まとめた案内は 2 つ以上。#134 の PM判断 2026-11-15 13:45 の比較案）
-- 守る人物（付いてくる人物）の瀕死の札もここを通る（names は人物の表示名 1 つ）
function naibu.showKyotenKiki(names: { string })
	local text = KyotenKiki.matomeTitleOf(names)
	local oto = HokokuOto.otoOf("Kiki")
	local obi = naibu.obiNew({ text, KyotenKiki.tanTitleOf(names) }, oto)
	-- 札が見えたコマで、悪報の太鼓をいかなるときも鳴らす（#236・#381。回数は HokokuOtoKanri の Attribute の KikiKaisu）
	local _, title, detailLabel = showPanel(text, "", Colors.Gun[PLAYER_GUN], false, true, nil, nil, nil, oto, obi)
	title.Position = UDim2.fromOffset(STRIPE + 10, (HEIGHT - title.Size.Y.Offset) / 2)
	detailLabel.Visible = false
	kaisu.kyotenKikiKaisu += 1
	list:SetAttribute("KyotenKikiKaisu", kaisu.kyotenKikiKaisu)
	list:SetAttribute("SaigoKyotenKiki", text)
end

-- 増援の来襲の知らせ（#330。「八の砦から増援が来襲！」。文は ReplicatedStorage.Shared.RaishuNotice の titleOf）。帯は
-- 出撃した軍の色。拠点の危機の案内と同じ危機の知らせで、添える文は無いので、見出しを枠の高さの真ん中に置く。札が見えた
-- コマで、悪報の太鼓をいかなるときも鳴らす（#236 と同じ。#381）
function naibu.showRaishu(text: string, gun: Gun.Gun)
	local oto = HokokuOto.otoOf("Kiki")
	local _, title, detailLabel =
		showPanel(text, "", Colors.Gun[gun], false, true, nil, nil, nil, oto, naibu.obiNew({ text }, oto))
	title.Position = UDim2.fromOffset(STRIPE + 10, (HEIGHT - title.Size.Y.Offset) / 2)
	detailLabel.Visible = false
	kaisu.raishuKaisu += 1
	list:SetAttribute("RaishuKaisu", kaisu.raishuKaisu)
	list:SetAttribute("SaigoRaishu", text)
end

-- 段の表の狙撃が自分の軍の将を狙い始めた知らせ（#478。「射線に入って受けろ！」）。帯は自分の軍の色。拠点の危機の案内と
-- 同じ危機の知らせで、添える文は無いので、見出しを枠の高さの真ん中に置く。札が見えたコマで、悪報の太鼓を鳴らす（#381）
function naibu.showSogeki(text: string)
	local oto = HokokuOto.otoOf("Kiki")
	local _, title, detailLabel =
		showPanel(text, "", Colors.Gun[PLAYER_GUN], false, true, nil, nil, nil, oto, naibu.obiNew({ text }, oto))
	title.Position = UDim2.fromOffset(STRIPE + 10, (HEIGHT - title.Size.Y.Offset) / 2)
	detailLabel.Visible = false
	kaisu.sogekiShiraseKaisu += 1
	list:SetAttribute("SogekiShiraseKaisu", kaisu.sogekiShiraseKaisu)
	list:SetAttribute("SaigoSogekiShirase", text)
end

-- 相手の軍が総攻撃を始めた知らせ（Sokogeki.luau。「敵軍が総攻撃を開始！」）。帯は自分の軍の色。拠点の危機の案内と同じ
-- 危機の知らせで、添える文は無いので、見出しを枠の高さの真ん中に置く。札が見えたコマで、悪報の太鼓を鳴らす（#381）
function naibu.showSokogeki(text: string)
	local oto = HokokuOto.otoOf("Kiki")
	local _, title, detailLabel =
		showPanel(text, "", Colors.Gun[PLAYER_GUN], false, true, nil, nil, nil, oto, naibu.obiNew({ text }, oto))
	title.Position = UDim2.fromOffset(STRIPE + 10, (HEIGHT - title.Size.Y.Offset) / 2)
	detailLabel.Visible = false
	kaisu.sokogekiKaisu += 1
	list:SetAttribute("SokogekiKaisu", kaisu.sokogekiKaisu)
end

-- 橋の封鎖で陣へ移した知らせ（#674）。どちらでもない墨の帯で、音は鳴らさない
function naibu.showHashiTome(text: string)
	local obi: ShiraseObiHyoji.Obi = { koho = { text }, sugata = { iro = "Futsu", hosoi = false }, namae = {} }
	local _, title, detailLabel = showPanel(text, "", Colors.Gun[PLAYER_GUN], false, true, nil, nil, nil, nil, obi)
	title.Position = UDim2.fromOffset(STRIPE + 10, (HEIGHT - title.Size.Y.Offset) / 2)
	detailLabel.Visible = false
	list:SetAttribute("SaigoHashiTome", text)
end

-- 策の成否の札（#472。ReplicatedStorage.Shared.SakuFuda）。見出し「{策の名} 成功／失敗」と、変わったことを 1 行。成功は自分の
-- 軍の色、失敗は秘計の失敗と同じ灰色の帯。文は出す時の言語で組む。札が見えたコマで、成功は歓声・失敗は太鼓（#381。
-- HokokuOto の Saku）。札の欄の無い段は出さない
function naibu.showSaku(stageId: string, danId: string, kekka: string)
	local SakuFuda = require(ReplicatedStorage.Shared.SakuFuda)
	local fuda = SakuFuda.fudaOf(stageId, danId, if kekka == "Shippai" then "Shippai" else "Seiko")
	if not fuda then
		return
	end
	showPanel(
		fuda.midashi,
		fuda.bun,
		if fuda.seiko then Colors.Gun[PLAYER_GUN] else FAILURE_COLOR,
		not fuda.seiko,
		true,
		nil,
		nil,
		nil,
		HokokuOto.otoSaku(kekka),
		naibu.obiNew(
			{ Moji.get("ShiraseObi.Tsunagi", { na = fuda.midashi, bun = fuda.bun }), fuda.midashi },
			HokokuOto.otoSaku(kekka)
		)
	)
	kaisu.sakuFudaKaisu += 1
	list:SetAttribute("SakuFudaKaisu", kaisu.sakuFudaKaisu)
	list:SetAttribute("SaigoSakuFuda", `{danId}:{kekka}`)
end

-- 今の段の目標（#159。workspace の Attribute の Dankai.MOKUHYO_ATTRIBUTE）を、知らせの並びに残して出すかを決め直す。
-- 段階の目標のあるステージの、戦闘の出撃メンバーの間だけ、目標の指示と同じ金の帯の枠を1つ出しておく（showPanel の消す予約はやめる）。
-- 段が進んだら同じ枠の文を替え、全部済むか戦闘の出撃メンバーの間から外れたら消す。音は鳴らさない（届いた指示が鳴らす）。
-- 確認用に、List の Attribute の NokoshiMokuhyo に残している文（無ければ空）、枠の Attribute の Nokoshi に true を書く。
-- 枠は出しっぱなしにせず、見えていた秒の合計が Config.luau の Mokuhyo 節の BunByo 秒に達したら消す（#201 の本人の依頼
-- 2026-11-27。数えるのは nokoshiMieruKimeru）。段が替わった時と、今の段の指示が届いた時（todoki が Oto。showMokuhyo が渡す）は、
-- 初めから見せ直す。イベントシーンから戻った時は枠を作り直すので、同じ秒数だけもう 1 回見せる（今の目標の確かめ直し）。
-- 枠は、作った順に関係なく並びの一番下に置く（上が知らせ・札、下が目標）。イベントシーンの後など、知らせが見えている間に
-- 作り直した枠が知らせより上に入ると、スマホの小さい画面で隠した枠を置き場所の計算が 1 段と数え、下の秘計の知らせを 2 段目
-- とみなして絞っていた（844×390 で会話の枠の下の知らせの幅が 274 → 236px。2026-11-19 の Studio）
local function nokoshiKimeru(todoki: Dankai.Todoki?)
	local current = nokoshi
	-- 時間で消した枠（gire。#201）は、枠が無くても今の段の文として覚えておく
	if current and not current.panel.Parent and not current.gire then
		current = nil
		nokoshi = nil
	end
	local text = Dankai.nokosuBunOf(workspace:GetAttribute(Dankai.MOKUHYO_ATTRIBUTE), GekihaHyoji.isActive())
	if not text then
		nokoshiSusunda = nil
		if current then
			nokoshi = nil
			if current.panel.Parent then
				remove(current.panel)
			end
		end
	else
		local kawatta = current ~= nil and current.text ~= text
		if current and kawatta then
			current.text = text
			-- 段が進んだ（次の段の文に替わった）。少しの間、会話の枠が説明している退避の知らせより新しい目標を先に見せる
			nokoshiSusunda = os.clock()
		end
		-- 段が替わった・今の段の指示が届いた（todoki。showMokuhyo が渡す）なら、BunByo 秒の初めから見せ直す（#201）
		local misenaosu = Dankai.bunMisenaosuOf(kawatta, todoki)
		if current and not current.gire then
			if kawatta then
				current.title.Text = Dankai.hyojiBunOf(text)
				naibu.obiKaeru(current.panel, naibu.obiMokuhyo(current.title.Text))
			end
			if misenaosu then
				-- 見せ始めた時刻を忘れると、下の nokoshiMieruKimeru が残りの秒で消す予約を取り直す
				current.nokori = Config.Mokuhyo.BunByo
				current.miseta = nil
				current.ban += 1
			end
		elseif not current or misenaosu then
			-- 枠を作る（初めてと、時間で消した後の見せ直し。消えかけの枠が残っていれば先に片付ける）
			if current and current.panel.Parent then
				remove(current.panel)
			end
			-- 文は符号で届く（#392）。今の言語の文に解いて出す（比べるのは解く前の値のまま）
			local bun = Dankai.hyojiBunOf(text)
			local panel, title, detailLabel =
				showPanel(bun, "", MOKUHYO_COLOR, false, true, true, false, true, nil, naibu.obiMokuhyo(bun))
			panel:SetAttribute("KieruJikoku", nil)
			panel:SetAttribute("Nokoshi", true)
			title.Position = UDim2.fromOffset(STRIPE + 10, (HEIGHT - title.Size.Y.Offset) / 2)
			detailLabel.Visible = false
			nokoshi = {
				panel = panel,
				title = title,
				text = text,
				nokori = Config.Mokuhyo.BunByo,
				miseta = nil,
				gire = false,
				ban = if current then current.ban + 1 else 0,
				dete = false,
			}
			-- 残す枠の分、出しておける件数が1つ減る
			afureWoKesu()
			-- 残す枠ができたので、置き場所を決め直す（showPanel の中の決め直しは、残す枠を覚える前。#159）
			haichi()
		end
	end
	local ima = nokoshi
	list:SetAttribute("NokoshiMokuhyo", if text then Dankai.hyojiBunOf(text) else "")
	list:SetAttribute("NokoshiJikanGire", ima ~= nil and ima.gire)
	nokoshiMieruKimeru()
	taihiYuzuriMiru()
end

-- 目標の指示（#184 の PM判断 2026-11-11。「アウンを撃破せよ！」など）。金の帯と見出しだけで出す。ほかの知らせで
-- 押し出さない（showPanel）。効果音は、合図が届いた時に MokuhyoKanri.todoita が鳴らす（#314 の PM判断 2026-12-06 13:45。
-- 台詞の順番待ちを通さない）。
-- 段階の目標の指示（#159。serifuId が Dankai.luau の表の ID）は、残して出している枠と同じ文なら枠を増やさずに見せ直し、
-- 今の段の文でなければ（遅れて届いた前の段）出さない（Dankai.todokiOf。出さなかった回数は List の Attribute の MokuhyoSuteta）
function naibu.showMokuhyo(taisho: string, text: string, serifuId: string?)
	local todoki: Dankai.Todoki = "Ichiji"
	-- 段階の目標の無いステージ（伊賀1）の目標も、サーバーが今の目標の文を同じ Attribute に書くので、同じ入口を通す（#227）
	if
		serifuId
		and (
			DANKAI_MOKUHYO[serifuId]
			or Dankai.nokosuBunOf(workspace:GetAttribute(Dankai.MOKUHYO_ATTRIBUTE), true) == text
		)
	then
		nokoshiKimeru()
		todoki = Dankai.todokiOf(DANKAI_MOKUHYO[serifuId] ~= nil, text, if nokoshi then nokoshi.text else nil)
		if todoki == "Oto" then
			-- 今の段の指示が届いた。目標の枠を BunByo 秒の初めから見せ直す（時間で消えていたら出し直す。#201）
			nokoshiKimeru(todoki)
		end
	end
	if todoki == "Suteru" then
		-- ミニマップの丸い強調は今の段の対象から出るので、遅れて届いた前の段の指示では何も変えない（#234）
		kaisu.mokuhyoSuteta += 1
		list:SetAttribute("MokuhyoSuteta", kaisu.mokuhyoSuteta)
		return
	end
	if todoki == "Oto" and nokoshi then
		nokoshi.panel:SetAttribute("Mokuhyo", taisho)
	else
		local bun = Dankai.hyojiBunOf(text)
		local panel, title, detailLabel =
			showPanel(bun, "", MOKUHYO_COLOR, false, true, true, nil, nil, nil, naibu.obiMokuhyo(bun))
		-- 目標の文は、ほかの知らせの秒数（Hikei 節の NoticeTime）でなく BunByo 秒で消す（段のあるステージと同じ秒数。#201）
		scheduleFade(panel, Config.Mokuhyo.BunByo)
		panel:SetAttribute("Mokuhyo", taisho)
		title.Position = UDim2.fromOffset(STRIPE + 10, (HEIGHT - title.Size.Y.Offset) / 2)
		detailLabel.Visible = false
	end
	-- 音はここで鳴らさない（#314 の PM判断 2026-12-06 13:45。合図が届いた時に MokuhyoKanri.todoita が鳴らしてある）
	kaisu.mokuhyoKaisu += 1
	list:SetAttribute("MokuhyoKaisu", kaisu.mokuhyoKaisu)
	list:SetAttribute("SaigoMokuhyo", Dankai.hyojiBunOf(text))
end

-- 戦闘の出撃メンバーの間から外れた（決着・イベントシーン・リザルトへ）。目標の指示の文・音・出した目標の対象を残さない
-- （残して出している今の段の目標も消す。戦闘の出撃メンバーの間に戻ったら nokoshiKimeru が出し直す）
function naibu.mokuhyoKesu()
	local panels: { Frame } = {}
	for panel in mokuhyoOf do
		table.insert(panels, panel)
	end
	nokoshi = nil
	nokoshiSusunda = nil
	for _, panel in panels do
		remove(panel)
	end
	list:SetAttribute("NokoshiMokuhyo", "")
	list:SetAttribute("NokoshiMieru", false)
	list:SetAttribute("NokoshiJikanGire", false)
	SoundPlayer.stopUi(Mokuhyo.OTO)
	MokuhyoKanri.kesu()
end

local function seiatsuTween(entry: Seiatsu, object: Instance, time: number, goals: { [string]: any })
	local tween =
		TweenService:Create(object, TweenInfo.new(time, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), goals)
	table.insert(entry.tweens, tween)
	tween:Play()
end

-- 制圧の知らせの飾りを止める。fade なら短く薄くして消し、そうでなければすぐ隠す
local function stopKazari(entry: Seiatsu, fade: boolean)
	for _, tween in entry.tweens do
		tween:Cancel()
	end
	table.clear(entry.tweens)
	entry.token += 1
	local token = entry.token
	local parts = { entry.harai, entry.sen }
	for _, dot in entry.shibuki do
		table.insert(parts, dot)
	end
	for _, part in parts do
		if fade and part.Visible then
			seiatsuTween(entry, part, UCHIKIRI_FADE, { BackgroundTransparency = 1 })
		else
			part.Visible = false
		end
	end
	if fade then
		task.delay(UCHIKIRI_FADE, function()
			if token == entry.token then
				for _, part in parts do
					part.Visible = false
				end
			end
		end)
	end
end

-- 制圧の知らせに大演出の飾りを SeiatsuTime 秒出して Kieru 秒で消す。墨の払いが右から左へ伸び（出している間に少し薄れる）、
-- 枠の下の縁に金の線が伸び、見出しの右から金の飛沫が飛ぶ
function naibu.playKazari(entry: Seiatsu)
	stopKazari(entry, false)
	local token = entry.token
	local p = Config.DaiEnshutsu
	local width = noticeWidth()
	entry.harai.Size = UDim2.new(0, 0, 1, -HARAI_INSET)
	entry.harai.BackgroundTransparency = 0
	entry.harai.Visible = true
	seiatsuTween(entry, entry.harai, HARAI_IN, { Size = UDim2.new(1, -STRIPE, 1, -HARAI_INSET) })
	seiatsuTween(entry, entry.harai, p.SeiatsuTime, { BackgroundTransparency = HARAI_USUMERU })
	entry.sen.Size = UDim2.fromOffset(0, SEN_THICKNESS)
	entry.sen.BackgroundTransparency = 0
	entry.sen.Visible = true
	seiatsuTween(entry, entry.sen, HARAI_IN, { Size = UDim2.fromOffset(width - STRIPE - 20, SEN_THICKNESS) })
	-- 金の飛沫は、払いが伸びきったころに見出しの文字の右から飛ばす
	local title = entry.title
	local titleWidth = TextService:GetTextSize(title.Text, title.TextSize, title.Font, Vector2.new(4096, 4096)).X
	local origin = Vector2.new(STRIPE + 10 + titleWidth + 6, 16)
	for index, dot in entry.shibuki do
		local muki = SHIBUKI_MUKI[index]
		dot.Position = UDim2.fromOffset(origin.X, origin.Y)
		dot.BackgroundTransparency = 1
		dot.Visible = true
		task.delay(HARAI_IN, function()
			if token ~= entry.token then
				return
			end
			dot.BackgroundTransparency = 0
			seiatsuTween(entry, dot, SHIBUKI_TIME, {
				Position = UDim2.fromOffset(origin.X + muki.X, origin.Y + muki.Y),
				BackgroundTransparency = 1,
			})
		end)
	end
	task.delay(p.SeiatsuTime, function()
		if token ~= entry.token then
			return
		end
		seiatsuTween(entry, entry.harai, p.Kieru, { BackgroundTransparency = 1 })
		seiatsuTween(entry, entry.sen, p.Kieru, { BackgroundTransparency = 1 })
	end)
	task.delay(p.SeiatsuTime + p.Kieru, function()
		if token == entry.token then
			stopKazari(entry, false)
		end
	end)
end

-- 制圧の知らせの枠に、大演出の飾り（作るときは隠す）を足し、金の見出しにする
function naibu.newSeiatsu(panel: Frame, title: TextLabel, detail: TextLabel): Seiatsu
	-- 見出しは成果の金（白から金へ移る太字に暗い縁取り）。出し方（大演出か知らせだけか）によらない
	HudIsho.kinMoji(title, 1.5, HudIsho.Color.Kin)
	local harai = HudIsho.obi({
		Name = "Harai",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.new(0, 0, 1, -HARAI_INSET),
		ZIndex = 0,
		Visible = false,
		Parent = panel,
	}, 0, "Left")
	local sen = HudIsho.kirikomi({
		Name = "KinSen",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 1, -SEN_BOTTOM),
		Size = UDim2.fromOffset(0, SEN_THICKNESS),
		ZIndex = 2,
		Visible = false,
		Parent = panel,
	}, HudIsho.Color.Kin, -1, "Left")
	local shibuki: { Frame } = {}
	for index = 1, #SHIBUKI_MUKI do
		table.insert(
			shibuki,
			Ui.create("Frame", {
				Name = `Shibuki{index}`,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(SHIBUKI_SIZE, SHIBUKI_SIZE),
				Rotation = 45,
				BackgroundColor3 = HudIsho.Color.Kin,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ZIndex = 3,
				Visible = false,
				Parent = panel,
			})
		)
	end
	return {
		panel = panel,
		title = title,
		detail = detail,
		names = {},
		harai = harai,
		sen = sen,
		shibuki = shibuki,
		tweens = {},
		token = 0,
	}
end

-- 味方軍が拠点 name を制圧した。出している制圧の知らせがあればまとめ、無ければ新しく出す。大演出を出せるときだけ飾りを添える。
-- 制圧の音は札に持たせ、札（まとめた時は増えた文）が見えたコマで鳴る（#381）
function naibu.showSeiatsu(name: string)
	local entry = seiatsu
	local oto = HokokuOto.otoOf("Seiatsu")
	if entry then
		if not table.find(entry.names, name) then
			table.insert(entry.names, name)
		end
		naibu.obiKaeru(entry.panel, naibu.obiNew({ DaiEnshutsu.seiatsuObiOf(entry.names) }, oto))
		-- まとめた知らせは並びの一番上へ上げ、最後の制圧から数えて消す
		order -= 1
		entry.panel.LayoutOrder = order
		local index = table.find(shown, entry.panel)
		if index then
			table.remove(shown, index)
		end
		table.insert(shown, 1, entry.panel)
		haichi()
		scheduleFade(entry.panel)
		naibu.otoOf[entry.panel] = oto
	else
		local obi = naibu.obiNew({ DaiEnshutsu.seiatsuObiOf({ name }) }, oto)
		local panel, title, detail = showPanel("", "", Colors.Gun[PLAYER_GUN], false, false, nil, nil, nil, oto, obi)
		entry = naibu.newSeiatsu(panel, title, detail)
		table.insert(entry.names, name)
		seiatsu = entry
		seiatsuOf[panel] = entry
		-- 帯で出す時は、足した飾りと金の見出しも透明のままにする
		if naibu.obi.bunOf(panel) then
			naibu.toumeiNi(panel)
		end
	end
	local current = entry :: Seiatsu
	local titleText, detailText = DaiEnshutsu.seiatsuTextOf(current.names)
	current.title.Text = titleText
	current.detail.Text = detailText
	local kiki = DaiEnshutsuKanri.isKiki()
	local katachi = DaiEnshutsuKanri.katachiOf("Seiatsu")
	if katachi == "Midashi" and not GekihaHyoji.isKeigen() then
		DaiEnshutsuKanri.hajimeru("Seiatsu", DaiEnshutsu.jikanOf("Seiatsu"))
		if naibu.obi.bunOf(current.panel) then
			stopKazari(current, false)
		else
			naibu.playKazari(current)
		end
	else
		stopKazari(current, false)
	end
	kaisu.seiatsuKaisu += 1
	list:SetAttribute("SeiatsuKaisu", kaisu.seiatsuKaisu)
	list:SetAttribute("SaigoSeiatsu", detailText)
	list:SetAttribute("SaigoSeiatsuKatachi", katachi)
	list:SetAttribute("SaigoSeiatsuKiki", kiki)
end

-- 戦闘の出撃メンバーの間（GekihaHyoji.isActive）から外れた（決着でリザルトへ・イベントシーン）。並びにある制圧の知らせを、
-- 払いなどの飾りだけでなく枠ごとすぐ消し（消し始めていたものも）、大演出の順番の記録からも外す。遅れて走る飾りの処理は
-- 番号が変わって、消す時刻の処理は枠がもう無くて、何もしない（後から出し直さない）。秘計の知らせ・上忍の軍団の知らせは消さない
function naibu.seiatsuKesu()
	local entries: { Seiatsu } = {}
	for _, entry in seiatsuOf do
		table.insert(entries, entry)
	end
	for _, entry in entries do
		stopKazari(entry, false)
		remove(entry.panel)
	end
	DaiEnshutsuKanri.owaru("Seiatsu")
end

-- 自分の軍が拠点 kyotenId を制圧した合図（Remotes.NotifyGundan の 2 つ目の値。GundanNotice.SEIATSU_AIZU）が届いた。
-- 知らせ「拠点制圧」を出す（#225 の PM判断 2026-11-30「拠点制圧の音と札はいつも出す。制圧の出来事そのものに付ける」。
-- 前は拠点の Configuration の軍の変化から出し、待っている知らせの上限と待ちすぎで捨てていた）。出している制圧の知らせには、
-- 今までどおりその場でまとめる。新しく出す知らせは、足元の帯が空くまで待たせる（ObiKanri.shirase。制圧は捨てない知らせ。
-- ObiJun.sutenaiOf。帯を使わない画面ではその場で出す。待っている制圧の知らせは 1 つにまとまる）。戦闘の出撃メンバーの間の
-- 外（決着の後・イベントシーン）は今までどおり出さない（#182 の PM判断 2026-10-29 13:45。音は札が見えたコマで鳴る。#381）。
-- 確認用に、届いた合図の回数を List の Attribute の SeiatsuAizuKaisu に書く
function naibu.seiatsuAizu(kyotenId: string)
	kaisu.seiatsuAizuKaisu += 1
	list:SetAttribute("SeiatsuAizuKaisu", kaisu.seiatsuAizuKaisu)
	if not GekihaHyoji.isActive() then
		return
	end
	local folder = ReplicatedStorage:FindFirstChild(KYOTEN_FOLDER)
	local kyoten = if folder then folder:FindFirstChild(kyotenId) else nil
	-- 名前は Attribute に名前の符号で届く（#392）。今の言語の名前で読む
	local namae = LabelSentaku.kyotenNameOf(if kyoten then kyoten:GetAttribute("DisplayName") else nil, kyotenId)
	if seiatsu then
		naibu.showSeiatsu(namae)
	else
		require(script.Parent.Parent.ObiKanri).shirase("Seiatsu", "Seiatsu", function()
			naibu.showSeiatsu(namae)
		end, `Seiatsu {kyotenId}`)
	end
end

-- Remotes.NotifyGundan の 2 つ目の値 aizu が来襲の合図（RaishuNotice.AIZU）なら、知らせ value（3 つ目の値）を出す（#330）。
-- 知らせ「{拠点の名前}から増援が来襲！」を、危機の知らせとして足元の帯の順番へ入れる（ObiKanri.shirase。帯を使わない
-- 画面ではその場で出す）。出撃に台詞が付いていれば（知らせの serifu。先に届いている）、その台詞が順番を待っている間は
-- 帯の順番へ入れずに持っておき、台詞が出たら入れる（台詞の後に出る。危機の知らせは次の台詞の前に出るので、先に入れると
-- 台詞を追い越す。決まりは RaishuNotice.matsuOf）。持っている間に戦闘の出撃メンバーの間から外れたら出さない。
-- このファイルはトップレベルのローカルが上限に近いので、require はここに置く
function naibu.raishuAizu(aizu: unknown, value: unknown)
	local RaishuNotice = require(ReplicatedStorage.Shared.RaishuNotice)
	if not RaishuNotice.isAizu(aizu) then
		return
	end
	if not RaishuNotice.isNotice(value) then
		warn("HikeiNoticeController: 来襲の知らせの形が正しくない")
		return
	end
	local notice = RaishuNotice.yomu(value :: any)
	local text: string = RaishuNotice.titleOf(notice)
	local gun: Gun.Gun = notice.gun
	local kyoten: string = notice.kyoten
	local serifu: string? = notice.serifu
	kaisu.raishuAizuKaisu += 1
	list:SetAttribute("RaishuAizuKaisu", kaisu.raishuAizuKaisu)
	if not GekihaHyoji.isActive() then
		return
	end
	local ObiKanri = require(script.Parent.Parent.ObiKanri)
	local todoita = os.clock()
	local function matsu(): boolean
		local ima = SerifuIma.get()
		local machi: { string } = {}
		for _, each in SerifuIma.machi() do
			table.insert(machi, each.id)
		end
		return RaishuNotice.matsuOf(
			serifu,
			if ima then ima.id else nil,
			machi,
			ObiKanri.tsukau(),
			os.clock() - todoita,
			Config.Raishu.SerifuMachiMax
		)
	end
	local function dasu()
		if GekihaHyoji.isActive() then
			ObiKanri.shirase("Kiki", nil, function()
				naibu.showRaishu(text, gun)
			end, `Raishu {kyoten}`)
		end
	end
	if not matsu() then
		dasu()
		return
	end
	kaisu.raishuMachiKaisu += 1
	list:SetAttribute("RaishuMachiKaisu", kaisu.raishuMachiKaisu)
	local connection: RBXScriptConnection? = nil
	local sunda = false
	local function miru()
		if sunda or matsu() then
			return
		end
		sunda = true
		if connection then
			connection:Disconnect()
		end
		dasu()
	end
	connection = SerifuIma.kawatta:Connect(miru)
	-- 台詞が長く順番を待ったら、待たずに出す（RaishuNotice.matsuOf の上限）
	task.delay(Config.Raishu.SerifuMachiMax + 0.1, miru)
end

-- 拠点の Configuration の危機の案内を見張る。拠点の Configuration は決着とロビーへの戻りで消えるので、つないだ接続も
-- 一緒に切れる（味方軍の制圧の知らせは、拠点の軍の変化でなく制圧の合図から出す。seiatsuAizu）
function naibu.watchKyoten(kyoten: Instance)
	-- 危機の案内（サーバーの KyotenKikiService が連番を書く）。最初に見た値は覚えるだけで、自分の軍の拠点の間だけ出す
	local kiki = kyoten:GetAttribute(KyotenKiki.ATTRIBUTE)
	kyoten:GetAttributeChangedSignal(KyotenKiki.ATTRIBUTE):Connect(function()
		local ima = kyoten:GetAttribute(KyotenKiki.ATTRIBUTE)
		local kawatta = ima ~= kiki
		kiki = ima
		if
			kawatta
			and type(ima) == "number"
			and kyoten:GetAttribute("Gun") == PLAYER_GUN
			and GekihaHyoji.isActive()
		then
			-- まとめた案内は、一緒に出す拠点（サーバーが連番より先に書く）の名前も並べる
			local names = {}
			local narabi: { Instance } = { kyoten }
			for _, id in KyotenKiki.isshoFromText(kyoten:GetAttribute(KyotenKiki.ATTRIBUTE_ISSHO)) do
				local issho = kyoten.Parent and kyoten.Parent:FindFirstChild(id)
				if issho then
					table.insert(narabi, issho)
				end
			end
			for _, each in narabi do
				table.insert(names, LabelSentaku.kyotenNameOf(each:GetAttribute("DisplayName"), each.Name))
			end
			require(script.Parent.Parent.ObiKanri).shirase("Kiki", nil, function()
				naibu.showKyotenKiki(names)
			end)
		end
	end)
end

-- 札 panel が今画面に見えているか（並びに置いて見せている・表示枠をゆずって隠していない・秘計の知らせなら見せた後）
function naibu.mieteIru(panel: Frame): boolean
	local labels = orikaeshiOf[panel]
	return panel.Parent ~= nil and panel.Visible and not yuzuriOf[panel] and not (labels and not labels.mieru)
end

-- 札 panel の帯を今見せるか。秘計の知らせを測り直している間（写しを出している間）は、見せたままにする
function naibu.obiMieru(panel: Frame): boolean
	return naibu.mieteIru(panel) or (utsushiOf[panel] ~= nil and not yuzuriOf[panel])
end

-- 札に持たせた音（naibu.otoOf）を、札が見えていれば HokokuOtoKanri.hyoji へ渡して鳴らし、札から外す（#381。毎コマ、
-- 描画の後に見る。鳴らせるかは見えた時の戦闘の出撃メンバーの間か。撃破・制圧・危機は、いかなるときも鳴る）
function naibu.otoWoNarasu()
	for _, panel in shown do
		local oto = naibu.otoOf[panel]
		if oto and naibu.mieteIru(panel) then
			naibu.otoOf[panel] = nil
			HokokuOtoKanri.hyoji(oto, GekihaHyoji.isActive())
		end
	end
end

function HikeiNoticeController.start()
	HokokuOtoKanri.start()
	list = Ui.create("Frame", {
		Name = "List",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -RIGHT, 0, Ui.Minimap.Top),
		Size = UDim2.fromOffset(WIDTH, (HEIGHT + GAP) * MAX_NOTICES),
		BackgroundTransparency = 1,
	}, {
		-- 知らせは並びと同じ幅なので、左にそろえても位置は変わらない。幅を絞った知らせ（haichi）だけ左端に寄る
		Ui.create("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			Padding = UDim.new(0, GAP),
		}),
	})
	oshiPad = Ui.create("UIPadding", { Name = "KaiwaOshi", Parent = list })
	-- 次の置き場所へ移した知らせを入れる枠（大きさ 0。左上を実際のピクセルで決め、並びと同じ倍率で縮める）
	betsu = Ui.create("Frame", {
		Name = "Betsu",
		Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
	})
	betsuScale = Ui.create("UIScale", { Name = "Scale", Parent = betsu }) :: UIScale
	-- 写し（表示中の枠）を入れる枠。画面の原点に置き、入力は奪わない
	utsushiOya = Ui.create("Frame", {
		Name = "Utsushi",
		Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		Active = false,
	}) :: Frame
	Ui.screenGui("HikeiNotice", Ui.Layer.HikeiNotice, { list, betsu, utsushiOya })
	-- 足元の帯は 1 本・1 つずつ（#182 の PM判断 2026-11-29。順番の決まりは ReplicatedStorage.Shared.ObiJun、取り次ぎは
	-- ObiKanri）。帯を使う画面（PC もタッチの配置も）では、台詞を出している・順番を待っている間と、ほかの知らせが出ている間は、新しい知らせを
	-- 待たせて後で出す（出している 1 本は切らない）。届いた知らせは下の ObiKanri.shirase に「出す処理」を渡し、枠は出す時に
	-- 作る（読ませる秒数は見せた時から数える。効果音は札に持たせ、札が見えたコマで鳴る。#381。目標の指示の音は上の目標の行の
	-- 文が替わった時に MokuhyoKanri が鳴らす）。
	-- 帯を使わない画面（帯にできない狭い画面）は、その場で出す（今までどおり）。
	-- 見えている知らせの枠があるか（保持している・表示枠をゆずって隠している秘計の知らせと、隠している目標の枠は数えない。
	-- 消えかけは数える）を ObiKanri に読ませ、確認用の記録を List の Attribute の ObiJun に書かせる。
	-- このファイルはトップレベルのローカルが Luau の上限（200）に近いので、require はここ（start の中）に置く
	local ObiKanri = require(script.Parent.Parent.ObiKanri)
	local ObiJun = require(ReplicatedStorage.Shared.ObiJun)
	ObiKanri.setShirase(function(): boolean
		for _, panel in shown do
			local labels = orikaeshiOf[panel]
			if panel.Visible and not yuzuriOf[panel] and not (labels and labels.hoji) then
				return true
			end
		end
		return false
	end, function(kiroku: string)
		list:SetAttribute("ObiJun", kiroku)
	end, function(rireki: string)
		-- 帯に出したものの時刻の記録（確認用。印は ObiKanri.luau の先頭）
		list:SetAttribute("ObiRireki", rireki)
	end)
	-- 帯が空いたら、隠していた今の段の目標の枠を見せるか決め直す
	ObiKanri.onAita(nokoshiMieruKimeru)
	-- 戦闘の終わり（決着）の敵の将の撃破の知らせ（#182 の PM判断 2026-11-29 13:10。ObiKanri.owari）。撃破の枠は
	-- Attribute の Uchitori で見分ける（showGundan）
	ObiKanri.setOwari({
		aru = function(): boolean
			for _, panel in shown do
				if panel.Visible and panel:GetAttribute("Uchitori") then
					return true
				end
			end
			return false
		end,
		-- 出ている撃破の知らせを、残り byo 秒までに縮める（残りがそれより短ければそのまま）
		chijimeru = function(byo: number)
			for _, panel in shown do
				local at = panel:GetAttribute("KieruJikoku")
				if panel:GetAttribute("Uchitori") and type(at) == "number" and at - os.clock() > byo then
					scheduleFade(panel, byo)
				end
			end
		end,
		-- 待っていた撃破の知らせを出す前に、出ている（隠している・保持している）ほかの知らせを枠ごと消す
		akeru = function()
			for _, panel in table.clone(shown) do
				if panel.Parent and not panel:GetAttribute("Uchitori") then
					local labels = orikaeshiOf[panel]
					if labels then
						labels.suteRiyu = "Kecchaku"
					end
					remove(panel)
				end
			end
		end,
		-- 決着の演出が画面を使う。出ている撃破の知らせを枠ごと消す（勝敗の表示・勝利の会話に重ねない）
		kesu = function()
			for _, panel in table.clone(shown) do
				if panel.Parent and panel:GetAttribute("Uchitori") then
					remove(panel)
				end
			end
		end,
	})
	-- 右上でなく自キャラの足元の会話の帯の場所に下から積む（#182 の PM判断 2026-11-28。
	-- 本人「軍団の撃破や指令表示が右上にあり、目に入ってこない」）。下端は Ui.obiShiraseShita（帯を出していなければ帯の下端、
	-- 出している間は帯の上。2026-11-29 からは「帯は 1 本・1 つずつ」で、帯の上に積むのは台詞が待ちきれずに出たときだけ）。
	-- タッチの配置も PC と同じ（#182 の PM判断 2026-11-29 17:15。並びは Ui.shiraseTouchLayout を読み、足元に積む間は
	-- タッチの配置でも縮めず PC の幅と置き方にする）。帯にできない狭い画面は今までの右上。件数は maxNotices が ShiraseMax までにする
	Ui.onObiShiraseChanged(
		Ui.fitTouchLayout(list, nil, nil, TouchLayout.hikeiNoticeScaleOf, function(): (UDim2, Vector2?, number?)
			local shita = Ui.obiShiraseAwaseru(list)
			list:SetAttribute("Ashimoto", shita ~= nil)
			if shita then
				-- 横は帯の中央（#515 から左下の立ち絵の右の細い帯。Ui.obiShiraseChuo）。それが無ければ画面の中央で、タッチの
				-- 配置は、配置に使った画面の幅（窓口の SetScreenSize の仮の大きさ）の中央
				local obiChuo = Ui.obiShiraseChuo()
				if obiChuo then
					return UDim2.fromOffset(obiChuo, shita), Vector2.new(0.5, 1), 1
				end
				local placement = Ui.touchLayout().placement
				local chuo = if placement then math.round(placement.width * placement.scale) / 2 else 0
				return UDim2.new(if placement then 0 else 0.5, chuo, 0, shita), Vector2.new(0.5, 1), 1
			end
			return UDim2.new(1, -RIGHT, 0, Ui.Minimap.Top), Vector2.new(1, 0), 1
		end, nil, Ui.shiraseTouchLayout)
	)
	Ui.onTouchLayoutChanged(function()
		list:SetAttribute("Ashimoto", Ui.obiShiraseAwaseru(list) ~= nil)
	end)
	Ui.onTouchLayoutChanged(applyLayout)
	applyLayout()
	Players.LocalPlayer:GetAttributeChangedSignal(HikeiNotice.KOHO_ATTRIBUTE):Connect(applyLayout)
	Players.LocalPlayer:GetAttributeChangedSignal(HikeiNoticeFuda.ATTRIBUTE):Connect(applyLayout)
	Players.LocalPlayer:GetAttributeChangedSignal(HikeiNotice.SHIKEN_ATTRIBUTE.jump):Connect(applyLayout)
	Players.LocalPlayer:GetAttributeChangedSignal(HikeiNotice.SHIKEN_ATTRIBUTE.fuda):Connect(applyLayout)
	-- コマ単位の見張りを動かすかは、切り替え・候補が変わったときだけ決め直す
	komaShindanWoMiru()
	for _, attribute in HikeiNotice.SHIKEN_ATTRIBUTE do
		Players.LocalPlayer:GetAttributeChangedSignal(attribute):Connect(komaShindanWoMiru)
	end
	Players.LocalPlayer:GetAttributeChangedSignal(HikeiNotice.KOHO_ATTRIBUTE):Connect(komaShindanWoMiru)
	Players.LocalPlayer:GetAttributeChangedSignal(HikeiNoticeFuda.ATTRIBUTE):Connect(komaShindanWoMiru)
	-- 固定札が出た・消えたら、出ている知らせとの重なりを決め直す
	Players.LocalPlayer:GetAttributeChangedSignal(LabelSentaku.KOTEI_RESULT_ATTRIBUTE):Connect(function()
		fudaJokenWoMiru(true)
	end)
	-- 見えている知らせの範囲を毎コマ控える（描画の後。次のコマに並びが動いても、写しは見えていたコマの位置に出せる）
	RunService.Heartbeat:Connect(function(dt: number)
		naibu.obi.maiko(shown, naibu.obiMieru, GekihaHyoji.isKeigen(), dt)
		for _, panel in shown do
			if naibu.mieteIru(panel) then
				local p, z = panel.AbsolutePosition, panel.AbsoluteSize
				mietaHani[panel] = { x = p.X, y = p.Y, width = z.X, height = z.Y }
			end
		end
		naibu.fudaKasanariWoMiru()
		naibu.wakuSakidashiWoMiru()
		naibu.komaWoMiru()
		naibu.keizokuWoMiru()
		-- 札に持たせた音を、札が見えたコマで鳴らす（#381）
		naibu.otoWoNarasu()
	end)
	Ui.onKaiwaWakuChanged(function()
		fudaJokenWoMiru(false)
		-- 会話の枠が変わったら、実描画の結果（会話の枠との間の直し・入らなかった置き場所）を忘れて決め直す
		kaiwaOsu, kaiwaTashi = false, 0
		for _, labels in orikaeshiOf do
			labels.ueTashi, labels.ueNg, labels.shiboriNg, labels.shiboriNgSubete = 0, false, {}, false
			labels.eNg, labels.eTashi = false, 0
			labels.fNg, labels.fTashi = false, 0
			labels.hakatta = 0
			-- 字が入らなくてやめた元の場所（motoNg）は覚えたまま。置き場所ごとあきらめた知らせだけ、元の場所から確かめ直す
			if labels.akirame then
				labels.motoNg, labels.akirame = false, false
			end
			labels.tanbunNg, labels.zenJotai = false, nil
		end
		haichi()
	end)
	list:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
		haichi()
	end)
	list:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		haichi()
	end)
	haichi()
	-- 戦闘の出撃メンバーの間から外れたら、拠点の制圧の知らせを枠ごと消す（リザルトの幕の下へ持ち越さない）
	GekihaHyoji.onHazureru(naibu.seiatsuKesu)
	-- 目標の指示（#184）。順番の来た目標を並びに出し、戦闘の出撃メンバーの間から外れたら文・音・出した目標の対象を片付ける
	MokuhyoKanri.teijiSareta:Connect(function(taisho: string, text: string, serifuId: string?)
		ObiKanri.shirase("Mokuhyo", nil, function()
			naibu.showMokuhyo(taisho, text, serifuId)
		end, `Mokuhyo {serifuId or "-"}`)
	end)
	GekihaHyoji.onHazureru(naibu.mokuhyoKesu)
	-- 段階の目標（#159）の今の段の文を、戦闘の出撃メンバーの間、並びに残して出す
	workspace:GetAttributeChangedSignal(Dankai.MOKUHYO_ATTRIBUTE):Connect(nokoshiKimeru)
	-- 言語が変わったら、残して出している目標の枠を今の言語の文で作り直す（#392。時間で消した後は、次に見せ直す時に引く）
	require(script.Parent.Parent.GengoKanri).onKawatta(function()
		local current = nokoshi
		if current and not current.gire and current.panel.Parent then
			nokoshi = nil
			remove(current.panel)
			nokoshiKimeru()
		end
	end)
	GekihaHyoji.onHairu(nokoshiKimeru)
	-- 退避の台詞が出た・替わったら、並びに出している退避の知らせをゆずるか確かめる（#159 の PM判断 2026-11-19 09:45）
	SerifuIma.kawatta:Connect(function()
		taihiYuzuriMiru()
		-- 台詞の枠の範囲が前の台詞と同じだと並びの置き直しが走らないので、待っている知らせもここで確かめる
		taihiMachiMiru()
	end)
	-- 戦闘の出撃メンバーの間から外れたら、台詞の順番待ちで持っている退避の知らせを捨てる（次の場面へ持ち越さない）
	GekihaHyoji.onHazureru(function()
		naibu.taihiMotsuSuteru(nil)
	end)
	nokoshiKimeru()
	-- 保持している秘計の知らせ（安全な置き場所が無くて出していない知らせ）を、次の場面へ持ち越さない
	GekihaHyoji.onHazureru(naibu.hojiKesu)
	-- まとめるために待たせている遠い退避の知らせも持ち越さない（#561）
	GekihaHyoji.onHazureru(function()
		table.clear(naibu.tookuMachi)
	end)
	-- 戦闘の出撃メンバーの間から外れたら、待っている知らせを捨てる（古い知らせを次の場面へ持ち越さない）。決着で外れた
	-- ときだけ、待っている敵の将の撃破の知らせを残して、決着の演出が画面を使う前に短く出す（ObiKanri.owari）。上の片付け
	-- （制圧・目標・保持）が済んだ後に呼ばせるので、ここ（最後）に置く。入り直したら、撃破の知らせをまたふだんどおり出す
	GekihaHyoji.onHazureru(function()
		local party = require(script.Parent.Parent.PartyClient).get()
		ObiKanri.owari(party ~= nil and party.phase == "Ketchaku")
	end)
	GekihaHyoji.onHairu(ObiKanri.hairu)

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotes:WaitForChild("NotifyHikei") :: RemoteEvent
	remote.OnClientEvent:Connect(function(notice: unknown)
		if not HikeiNotice.isNotice(notice) then
			warn("HikeiNoticeController: 秘計の知らせの形が正しくない")
			return
		end
		-- 発動者の名前（上忍と首領は名前の符号で届く。#392）は、受けた所で今の言語の名前にする
		local received = HikeiNotice.yomu(notice :: HikeiNotice.Notice)
		-- 発動の知らせ（どちらの軍の秘計でも）には、秘計の発動の音を添える（#381。札が見えたコマで鳴る）。本人の秘計は、
		-- 使った時に枚の「済」と墨帯（HUDController・TouchControlsController）が画面に出るので、その時（届いた時）に鳴らし、
		-- 札には持たせない
		local oto: HokokuOto.Oto? = nil
		if received.kind == "Hatsudo" then
			if received.dare == "Honnin" then
				HokokuOtoKanri.hyoji(HokokuOto.otoOf("Hikei"))
			else
				oto = HokokuOto.otoOf("Hikei")
			end
		end
		-- 当たりまでの秒が付いた発動（自分の近くの罠。#287）は、帯の順番待ちを通さずに出す
		ObiKanri.shirase("Hikei", nil, function()
			show(received, oto)
		end, nil, received.kind == "Hatsudo" and received.yocho ~= nil)
	end)
	local gundanRemote = remotes:WaitForChild("NotifyGundan") :: RemoteEvent
	gundanRemote.OnClientEvent:Connect(function(notice: unknown, aizu: unknown, saki: unknown)
		-- 敵の将の撃破の合図（2 つ目の値。札は出さない）は、HokokuOtoKanri が受け、札を送らなかった撃破だけ歓声を鳴らす（#381。
		-- 札を送った撃破は札が見えたコマで鳴る）。自分の軍の拠点の制圧の合図（3 つ目の値が拠点 ID。#225）は、ここで知らせ
		-- 「拠点制圧」を出し、札が見えたコマで制圧の音が鳴る。増援の来襲の合図（3 つ目の値が知らせ。#330）は、ここで知らせ
		-- 「〜から増援が来襲！」を出し、札が見えたコマで太鼓が鳴る
		if notice == nil then
			if GundanNotice.isSeiatsuAizu(aizu) and type(saki) == "string" then
				naibu.seiatsuAizu(saki)
			elseif GundanNotice.isGekihaAizu(aizu) then
				-- 確認用の時刻の記録に、撃破の合図が届いた時刻を残す（札・台詞が出た時刻と比べる）
				ObiKanri.rireki("G")
			else
				-- 増援の来襲の合図（#330。RaishuNotice.AIZU。3 つ目の値が知らせ）なら知らせを出す。ほかの値は何もしない
				naibu.raishuAizu(aizu, saki)
			end
			return
		end
		if not GundanNotice.isNotice(notice) then
			warn("HikeiNoticeController: 上忍の軍団の知らせの形が正しくない")
			return
		end
		-- 名前（上忍・首領・拠点。名前の符号で届く。#392）は、受けた所で今の言語の名前にする。この後の見出し・まとめの鍵は、
		-- 解いた名前だけを見る。台詞の話者との照らし（taihiSetsumeiIma）は、名前でなく上忍の ID（jonin）で比べる（#424）
		local received = GundanNotice.yomu(notice :: GundanNotice.Notice)
		-- 受け手から遠い知らせ（#561。ObiTooku）: 遠い再出撃は帯に出さない。遠い一時退避・予備兵なしは、同じ種類・同じ軍の
		-- 待っている知らせと 1 枚にまとめる。ほかは遠くでも今までどおり。同じ上忍の待っている遠い退避の知らせは、この知らせで
		-- 古くなるので外す
		local ObiTooku = require(ReplicatedStorage.Shared.ObiTooku)
		local shori = ObiTooku.gundanOf(received.kind, ObiTooku.tookuKa(received.ichi, naibu.jibunIchi()))
		if received.jonin then
			naibu.tookuHazusu(received.name, received.jonin)
		end
		-- 自分が倒した敵将の撃破は、札の代わりに討ち取りのカットインを出す（#635。出せなければ今までどおり札）
		if require(script.Parent.Parent.UchitoriEnshutsu).uchitori(received) then
			naibu.taihiMotsuSuteru(received.name, received.jonin)
			ObiKanri.rireki(`N- {received.kind} {received.id or "-"} Cutin`)
			return
		end
		if shori == "Dasanai" then
			-- 持っている同じ上忍の古い退避の知らせも捨てる（出していれば showGundan の頭で捨てていた）
			naibu.taihiMotsuSuteru(received.name, received.jonin)
			ObiKanri.rireki(`N- {received.kind} {received.id or "-"} Toi`)
			return
		end
		-- 自分の軍の上忍の一時退避・予備兵なし・撤退は、危機の知らせ（待たせるときも先に出す）。敵の将の撃破（Uchitori）は
		-- 捨てない知らせ（上限を超えても待ちすぎでも出し、戦闘の終わりにも短く出す。ObiJun.gundanShuruiOf）で、待っている
		-- 知らせの先頭・次の台詞が何でも先に出す（#213 の PM判断 2026-12-01 17:30。ObiJun.SAKI_JUN・warikomuOf）。
		-- 出している撃破の札があれば、帯を待たずにその場でまとめる（制圧と同じ。uchitoriMatomeru）。待たせる撃破は
		-- まとめの鍵（ObiJun.matomeOf）で 1 枚にまとまる
		local kiki = DaiEnshutsu.shiraseShuruiOfGundan(received.kind, received.gun, PLAYER_GUN) == "Kiki"
		-- 敵将の一時退避・予備兵なし（撃破を伝える札）も捨てない（#382。捨てると撃破の歓声も消える）
		-- 強敵が現れた知らせは捨てず、いちばん先に出す（本人 2026-12-07「強敵の知らせは優先して表示してほしい」。ObiJun.SAKI_JUN）
		local shurui = ObiJun.gundanShuruiOf(
			kiki,
			received.kind == "Uchitori",
			HokokuOto.gekihaFudaKa(received.kind, received.gun, PLAYER_GUN),
			received.kind == "Kyoteki"
		)
		if shori == "Matomeru" then
			local kagi = ObiTooku.kagiOf(received.kind, received.gun)
			ObiKanri.shirase(
				shurui,
				ObiJun.matomeOf(shurui, kagi),
				naibu.tookuIreru(kagi, received),
				`Toi{received.kind} {received.id or "-"}`
			)
		elseif not (shurui == "Uchitori" and naibu.uchitoriMatomeru(received, ObiKanri.owariByo())) then
			ObiKanri.shirase(shurui, ObiJun.matomeOf(shurui), function()
				naibu.showGundan(received, ObiKanri.owariByo())
			end, `{received.kind} {received.id or "-"}`)
		end
	end)
	local shikiRemote = remotes:WaitForChild("NotifyShiki") :: RemoteEvent
	shikiRemote.OnClientEvent:Connect(function(notice: unknown)
		if not ShikiNotice.isNotice(notice) then
			warn("HikeiNoticeController: 士気の知らせの形が正しくない")
			return
		end
		local received = notice :: ShikiNotice.Notice
		-- 受け手から遠い出来事の士気の上下は帯に出さない（#561。ObiTooku。位置の無い出来事は今までどおり出す）
		local ObiTooku = require(ReplicatedStorage.Shared.ObiTooku)
		if ObiTooku.shikiOf(ObiTooku.tookuKa(received.ichi, naibu.jibunIchi())) == "Dasanai" then
			ObiKanri.rireki(`N- Shiki.{received.kind} Toi`)
			return
		end
		-- 音は札に持たせ、札が見えたコマで鳴る（#381。受けた時には鳴らさない。札が待ちの上限で捨てられたら鳴らない）
		ObiKanri.shirase("Shiki", nil, function()
			naibu.showShiki(received)
		end)
	end)

	-- 危機か自分の秘計の帯が始まったら、出している制圧の知らせの飾りだけを打ち切る（知らせは残す）
	DaiEnshutsuKanri.onUchikiri("Seiatsu", function()
		local entry = seiatsu
		if entry and entry.harai.Visible then
			stopKazari(entry, true)
			kaisu.seiatsuUchikiriKaisu += 1
			list:SetAttribute("SeiatsuUchikiriKaisu", kaisu.seiatsuUchikiriKaisu)
		end
	end)
	task.spawn(function()
		local kyotenFolder = ReplicatedStorage:WaitForChild(KYOTEN_FOLDER)
		kyotenFolder.ChildAdded:Connect(naibu.watchKyoten)
		for _, kyoten in kyotenFolder:GetChildren() do
			naibu.watchKyoten(kyoten)
		end
	end)
	-- 守る人物（付いてくる人物。#159 の PM判断 2026-11-21）の瀕死の合図。サーバーの TsuijuService が、体を置くフォルダの Attribute
	-- （Tsuiju.HINSHI_ATTRIBUTE）に連番と人物を書く。拠点の危機の案内と同じ枠・文の形（「<名前>が危ない！ 救援を」）で出す。
	-- 最初に見た値は覚えるだけ。フォルダは最初の出撃でサーバーが作る。このファイルはトップレベルのローカルが Luau の上限
	-- （200）に近いので、require も関数もここ（start の中）に置く
	local Characters = require(ReplicatedStorage.Shared.Characters)
	local Tsuiju = require(ReplicatedStorage.Shared.Tsuiju)
	local function watchTsuiju(folder: Instance)
		if folder.Name ~= Tsuiju.FOLDER then
			return
		end
		local shitteiru = folder:GetAttribute(Tsuiju.HINSHI_ATTRIBUTE)
		folder:GetAttributeChangedSignal(Tsuiju.HINSHI_ATTRIBUTE):Connect(function()
			local ima = folder:GetAttribute(Tsuiju.HINSHI_ATTRIBUTE)
			if ima == shitteiru then
				return
			end
			shitteiru = ima
			local id = Tsuiju.hinshiIdOf(ima)
			if id and GekihaHyoji.isActive() then
				local names = { Characters.nameOf(id) }
				ObiKanri.shirase("Kiki", nil, function()
					naibu.showKyotenKiki(names)
				end)
			end
		end)
	end
	Workspace.ChildAdded:Connect(watchTsuiju)
	for _, child in Workspace:GetChildren() do
		watchTsuiju(child)
	end
	-- 攻城兵器（#244 の PM判断 2026-12-03 17:10）の危機の合図。サーバーの HeikiService が、兵器を置くフォルダの Attribute
	-- （Heiki.KIKI_ATTRIBUTE）に連番と兵器を書く。守る人物の瀕死と同じ枠・文の形（「<名前>が危ない！ 救援を」）で出す。
	-- 名前は兵器の表から引く（箱が読み込まれていなくても出せる）。最初に見た値は覚えるだけ
	local Heiki = require(ReplicatedStorage.Shared.Heiki)
	local function watchHeiki(folder: Instance)
		if folder.Name ~= Heiki.FOLDER then
			return
		end
		local shitteiru = folder:GetAttribute(Heiki.KIKI_ATTRIBUTE)
		folder:GetAttributeChangedSignal(Heiki.KIKI_ATTRIBUTE):Connect(function()
			local ima = folder:GetAttribute(Heiki.KIKI_ATTRIBUTE)
			if ima == shitteiru then
				return
			end
			shitteiru = ima
			local id = Heiki.kikiIdOf(ima)
			if id and GekihaHyoji.isActive() then
				local names = { Heiki.nameOf(id) or id }
				ObiKanri.shirase("Kiki", nil, function()
					naibu.showKyotenKiki(names)
				end)
			end
		end)
	end
	Workspace.ChildAdded:Connect(watchHeiki)
	for _, child in Workspace:GetChildren() do
		watchHeiki(child)
	end
	-- 段の表の狙撃（#478）の狙い始めの知らせ。サーバーの TobidoguService が、ReplicatedStorage の Folder の Attribute
	-- （Tobidogu.SOGEKI_SHIRASE_ATTRIBUTE）に連番と狙う将の軍と文のキーを書く。自分の軍の将が狙われた時だけ出す。最初に見た値は
	-- 覚えるだけ。狙う秒の後に撃たれるので、台詞の順番を待たずに出す（kiken）
	task.spawn(function()
		local Tobidogu = require(ReplicatedStorage.Shared.Tobidogu)
		local tobidoguFolder = ReplicatedStorage:WaitForChild(Tobidogu.FOLDER)
		local shitteiru = tobidoguFolder:GetAttribute(Tobidogu.SOGEKI_SHIRASE_ATTRIBUTE)
		tobidoguFolder:GetAttributeChangedSignal(Tobidogu.SOGEKI_SHIRASE_ATTRIBUTE):Connect(function()
			local ima = tobidoguFolder:GetAttribute(Tobidogu.SOGEKI_SHIRASE_ATTRIBUTE)
			if ima == shitteiru then
				return
			end
			shitteiru = ima
			local shirase = Tobidogu.sogekiShiraseOf(ima)
			if shirase and shirase.gun == PLAYER_GUN and GekihaHyoji.isActive() then
				local text = Moji.get(shirase.key)
				ObiKanri.shirase("Kiki", nil, function()
					naibu.showSogeki(text)
				end, "Sogeki", true)
			end
		end)
	end)
	-- 総攻撃の知らせ。サーバーの SokogekiService が、総攻撃をかけている軍を workspace の Attribute（Sokogeki.ATTRIBUTE）に
	-- 書く。相手の軍の値に変わった時だけ出す（最初に見た値は覚えるだけ）。本陣へ戻る時間が要るので、台詞の順番を待たずに出す
	task.spawn(function()
		local Sokogeki = require(ReplicatedStorage.Shared.Sokogeki)
		local shitteiru = workspace:GetAttribute(Sokogeki.ATTRIBUTE)
		workspace:GetAttributeChangedSignal(Sokogeki.ATTRIBUTE):Connect(function()
			local ima = workspace:GetAttribute(Sokogeki.ATTRIBUTE)
			if ima == shitteiru then
				return
			end
			shitteiru = ima
			if ima == Gun.opponentOf(PLAYER_GUN) and GekihaHyoji.isActive() then
				local text = Moji.get("Sokogeki.Title")
				ObiKanri.shirase("Kiki", nil, function()
					naibu.showSokogeki(text)
				end, "Sokogeki", true)
			end
		end)
	end)
	-- 橋の封鎖で陣へ移した知らせ（#674）。サーバーの HashiService が、移した本人の Player の Attribute に回数を書く（1 出撃に
	-- 1 回）。急に景色が変わった理由なので、台詞の順番を待たずに出す
	task.spawn(function()
		local HashiOchi = require(ReplicatedStorage.Shared.HashiOchi)
		local jibun = game:GetService("Players").LocalPlayer
		jibun:GetAttributeChangedSignal(HashiOchi.SHIRASE_ATTRIBUTE):Connect(function()
			if jibun:GetAttribute(HashiOchi.SHIRASE_ATTRIBUTE) ~= nil and GekihaHyoji.isActive() then
				local text = Moji.get("HashiTome.Shirase")
				ObiKanri.shirase("Kiki", nil, function()
					naibu.showHashiTome(text)
				end, "HashiTome", true)
			end
		end)
	end)
	-- 策の成否の札（#472）。サーバーの DankaiService が、済んだ札の段を全部並べた値を workspace の Attribute
	-- （SakuFuda.ATTRIBUTE）に書く。前に見た値から増えた段ごとに 1 枚出す（1 回の評価で 2 つ済んでも落とさない）。最初に見た
	-- 値は覚えるだけ。出撃メンバーの戦闘の間だけ出す
	task.spawn(function()
		local SakuFuda = require(ReplicatedStorage.Shared.SakuFuda)
		local mita = workspace:GetAttribute(SakuFuda.ATTRIBUTE)
		workspace:GetAttributeChangedSignal(SakuFuda.ATTRIBUTE):Connect(function()
			local ima = workspace:GetAttribute(SakuFuda.ATTRIBUTE)
			local atarashi = SakuFuda.atarashiOf(mita, ima)
			mita = ima
			if not GekihaHyoji.isActive() then
				return
			end
			for _, each in atarashi do
				ObiKanri.shirase("Saku", nil, function()
					naibu.showSaku(each.stageId, each.dan, each.kekka)
				end, `Saku:{each.dan}`)
			end
		end)
	end)
end

return HikeiNoticeController
