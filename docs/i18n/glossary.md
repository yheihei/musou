# 用語の対訳表

画面に出る用語（`CONTEXT.md`）の英訳案をまとめた。
PM判断（2026-10-18）で、下書きの統一のために18の用語の訳を仮採用した（特技と特技ツリーを分けて数えた）。
同じ日の PM判断（対訳差分）で、再出撃と再出撃の保護の訳も仮採用した。
`2787d49`（#180）で名札に出るようになった落石地点と大火計地域は、仮採用でない訳案として足した。
`3b1f015`（#119）でミニマップの部隊の詳細に出るようになった交戦・守備・伏兵部隊も、同じく訳案として足した。
`b58efe7`（#182）で HUD の札に出るようになった、続けて倒した数の語（`Renzoku`。訳案は KO Streak）は、#354 で札と数え方ごと無くなったので、表から消した。
#181 の軍団の帳簿が、試験用ステージの伊賀1・軍団の帳簿（試作）で画面に出るようになったので（`761741f`・`5fb7610`・`08d6b03`・`5e0f6d3`）、軍団と兵の数の語（`CONTEXT.md` の「軍団と兵の数」）を訳案として足した。
`b2ffe19` で `CONTEXT.md` に足した再編中断も、`57a983f` からミニマップの詳細の札と2行目に出るので、訳案として足した（Disrupted。PM判断で決めた訳ではない）。
`35e5a2b`（#119）からミニマップの詳細の2行目に「守備（{拠点}）」が出るので、守備の行に、守っている様子の形の Garrisoning を足した（訳案。PM判断で決めた訳ではない）。
どれも `CONTEXT.md` の _Avoid_ に当たる英語（Corps・Respawn など）を避けた。
`54b5fc5`（#119）で戦場の上忍と首領の名前の頭に付くようになった軍と役目の表記（味方将・敵将・味方首領・敵首領）は、上忍の Jonin・首領の Commander に軍の Allied・Enemy を前に付けた訳案として足した（names.md の「戦場の上忍と首領の名前」）。
`14bf37c`（#119）で上忍の表記（味方将・敵将）は画面から消え、表記は首領の味方首領・敵首領だけになった。試験の上忍の仮の名前の「上忍」は、上忍の Jonin のままにした（上忍1 は Jonin 1。開発の仮）。
`ed7399d`（#181）で画面に出るようになった一時退避（上忍の軍団の知らせと、ミニマップの詳細の札の退避中）は、Withdraw の形で訳案として足した。
同じ commit から、上忍の再起は画面では本人の言葉の「再出撃」と書く（`CONTEXT.md` の再起）ので、画面の英語も再出撃の Respawn 系にした（下の再起の行。開発の訳案で、PM判断で決めた訳ではない）。
PM判断（2026-10-21）で、兵力差を Troop Gap、予備兵を Reserve Troops（短い欄では Reserves）、兵力（再出撃の残り回数）を Respawns（総兵力を出す間の残りの表示は Respawns Left）にして、比べる起点にした。
予備兵は Reserves 系、再出撃は Respawns 系の語に分け、PM判断（2026-10-18）で兵力に仮採用した Reserves は兵力には使わない（下の「兵の数と再出撃の数の読み分け」）。
`0713a02`（#119）からミニマップの詳細の3行目に、軍団の残兵力を日本語で「兵力 {N}」と出すので、残兵力の行を Troops の訳案として足した（開発の訳案で、PM判断で決めた訳ではない。下の「兵の数と再出撃の数の読み分け」）。
`d2035c6`（#181）で `CONTEXT.md` に足した突撃は、ミニマップの詳細の札に出るので、Charge（札は Charging）の訳案として足した。同じ commit の単騎は今の画面に語として出ないが、突撃と対になる語なので案だけを置いた（どちらも開発の訳案で、PM判断で決めた訳ではない）。
同じ commit からの上忍の補充の帰還の知らせの「補充」は、画面の日本語は本人の言葉だが、拠点の守備の補充（`CONTEXT.md` の補充）と分けて、再編の Regroup 系で訳した（下の再編の行。`a02297d` から知らせは出ない）。
`a02297d`（#181）で `CONTEXT.md` に足した増援は、`c62fef9` からミニマップの詳細の部隊名（「{上忍の名前}の増援」）に出るので、Reinforcements の訳案として足した（開発の訳案で、PM判断で決めた訳ではない）。
同じ commit から帳簿が帰還・帰還不能・再編中断に入らないので、帰還不能と再編中断の語と、補充の帰還の知らせは今の画面に出ない（下の帰還と帰還不能・再編中断の行）。
`095169d`（#181）から帳簿は再編にも入らないので、再編の語も今の画面に出ない（下の再編の行）。
`fb600bc`（#138）の敵将の撃破の知らせと、`e8ffeeb`（#119）のミニマップの詳細の拠点の段は、今の用語（撃破・一時退避・軍・耐久・孤立）の訳で書いた（下のそれぞれの行。開発の訳案）。
`31b71bc`（#119）から詳細の拠点の段は外れ、上忍の撃破の後に残った部隊も段に出ないので、拠点の段の軍・耐久・孤立と、札の退避中（一時退避の Withdrawn）・退場（Out）と、2行目の再出撃待ち・再出撃不可は、ミニマップの詳細には出ない（下のそれぞれの行。一時退避・再出撃・退場の語は上忍の軍団の知らせに残る）。
PM判断（2026-10-19 09:45）で、画面ごとの表の7行に短い案を仮採用した（ミニマップの札・名札の2行目・伊賀1・敗北確認の名前。README の「はみ出しの推定と対処案」）。
この表の用語の訳（交戦の Engagement など）と状態は変えず、交戦の英訳案の括弧の中（交戦終了の札）と、軍・交戦・孤立の備考を直した。
PM判断（2026-12-08 07:15、#393）で、台詞に出る絵巻を scroll、瞳術を eye jutsu に決めた（下の「世界観」）。
#419 で、伊賀第2ステージの台詞に出る幻術（illusion jutsu）と変わり身（substitute）を、訳案として足した（下の「世界観」。PM判断は受けていない）。
仮採用は確定ではない。
実画面で分かりにくければ見直す。
画面ごとの表の英訳案は、この表の訳と下の書き方の決まりで書いている。
識別子は ADR 0005 のローマ字で、表示名とは別物である。
識別子と日本語の用語は、仮採用で変えていない。
画面ごとの表の状態の意味は [README](README.md) にある。

## この表の状態

| 状態 | 意味 |
|---|---|
| 仮採用（PM判断 2026-10-18） | PM が下書きの統一に仮に採用した訳。実画面で分かりにくければ見直す |
| 仮採用（PM判断 2026-10-21） | PM が新しい文言の判断待ちを解いたときに、比べる起点に採った訳（兵力・予備兵・兵力差）。実画面で分かりにくければ見直す |
| 決定（PM 2026-12-08） | PM が #393 で決めた訳（絵巻・瞳術）。台詞の表（`MojiHyoSerifu.luau`）はこの語で書く |
| 訳案 | 候補が1つの訳（PM の仮採用の一覧には無い） |
| 未確定用語 | 候補を2つ並べ、訳が決まっていない用語 |

仮採用の用語を使う行は、画面ごとの表で訳案に数える。
採らなかった候補は「見直すときの候補」の列に残した。
画面ごとの表の備考の「用語 …」は、使っている仮採用の用語である（見直したときに直す行を探すため）。
今の表に未確定用語は無い。

## 書き方の決まり

### 大文字と小文字

| 場所 | 書き方 | 例 |
|---|---|---|
| 見出し・欄の名前・ボタン・操作の名前・ゲージや枠の名前・札の名前 | 語の頭を大文字にする。先頭のほかの冠詞・前置詞・接続詞（a・the・to・by・of・in・and）は小文字 | Prepare to Deploy、Open Skill Tree、Back to Lobby、Stratagem Mastery |
| 文（案内・拒否の理由・知らせ・効果の説明・勝敗の理由） | 文の頭だけ大文字にし、用語は小文字 | You can bring up to {max} stratagems、Out of respawns |
| 添え書きと様子（札の短い印） | 頭だけ大文字 | Coming soon、Locked、Other clan、Not chosen、Can learn |
| 見出しの中の括弧の補足 | 文と同じ | For Dev Testing (not a finished stage) |
| どこでも大文字にする語 | 固有名（キャラクター・クラン・秘計・特技・ステージ・CryptoNinja）、ローマ字の用語（Jonin・Genin・Ougi）、系統の名前、能力値の名前、状態の名前（Shaken・Respawn Protection）、略語（KOs・HP・NPC）、名前の前の肩書き | Lure a nearby enemy Jonin、your Attack and Defense rise、Leader {leader} |

### 複数形

| 語 | 決まり |
|---|---|
| Stratagem・Skill・Commander・Scroll・Stage・Story・Character | 数えるときは s を付ける（stratagems・skills） |
| Jonin・Genin | 単数も複数も同じ形（2 Jonin） |
| Ougi・Mastery・Relief | 数えない（s を付けない） |
| KOs・Relief KOs・Captures・Respawns・Reserves・Troops | いつも複数の形（1 でも KOs） |
| 数と並べるラベル | ラベルを前に置き、数で形を変えない（Scrolls 1、Respawns 1、Reserves 1、Slot 1） |

### 語順

| 日本語の形 | 英訳案の形 | 例 |
|---|---|---|
| {名前}の{用語}（持ち主） | {name}'s {Term} | {character}'s Skill Tree、{character}'s Scrolls |
| {分類}の{用語} | 分類を前に置き、's を付けない | {keito} Mastery、{clan} Story、Stratagem Mastery |
| リーダーの {leader} | Leader {leader} | Leader {leader} chooses the story and stage |
| 試験の{用語} | Test {Term} | Test Commander、Test Jonin 1 |
| 第{order}ステージ　{stage} | Stage {order}: {stage} | Stage 1: The Fuma Raid |
| {用語} {数} | {Term} {数} | Respawns {heiryoku}、Mastery {jukurendo} |

### 出撃の形

出撃は、置く場所で形を変える。

| 場所 | 形 | 例 |
|---|---|---|
| ボタン・見出し・操作の名前 | Deploy | Deploy、Prepare to Deploy、Go to Deploy |
| 文の中の動詞 | deploy | Waiting for the leader to deploy |
| 文の中の名詞 | deployment | from your next deployment |
| 出撃中 | deployed | Your party is currently deployed |

## 救援数の意味

救援数は、救った人数や守った拠点の数ではない。
1回のステージで、救援が要る味方の拠点の範囲の中でプレイヤーが倒した、敵軍の下忍・上忍・首領の数である（救援中の撃破数）。
救援が要る拠点は、耐久が上限の KyuenRate（`Config.luau` の Hoshin 節）以下に減り、攻める軍が範囲の中にいる味方軍の拠点である。
数えるのは `src/server/Services/KyotenService.luau` の `creditKyuen`、救援が要るかの判定は `src/shared/Hoshin.luau` の `Hoshin.needsKyuen`。
救援が要るかは倒す前の攻める軍で見るので、ただ1人の攻め手だった敵軍の上忍（部隊を失った上忍・単騎の上忍など）を倒した撃破も数える（`39dd8e7`。#151。前は倒れた将を攻める軍から外して判定し、数えなかった）。
秘計の爆破罠と大火計が、個体として出ていない部隊の兵数を割合で減らした撃破も、救援が要る味方軍の拠点の中の部隊の分を、発動者の救援数に数える（`4d6d0f7`。#151。判定は同じ条件の `KyotenService.kyuenGekihaKa` で、兵数を減らす前に見る。前は撃破数にだけ足し、救援数に数えなかった）。
撤退か突破で行き先へ動いている敵軍の部隊と上忍は、範囲の中にいても攻める軍に数えないので、そうした相手だけが範囲の中にいる拠点は救援が要る拠点にならず、そこでの撃破は救援数に数えない（`5418364`。#134。前は範囲の外へ出るまで攻める軍に数え、救援数にも数えた）。
英訳案の Relief KOs は、救援の中の撃破（KOs）であることを語に出した訳である。
救援（Relief）は、プレイヤーの戦い方としては、救援が要る拠点の範囲の中で敵を倒すことを指す（`CONTEXT.md`）。

## 兵の数と再出撃の数の読み分け

総兵力・兵力差・現在兵・予備兵・残兵力・兵力は、どれも「兵」の数に見えるが、数えるものが違う。
英語でも別の語にし、短い欄でも取り違えない形を残す（PM判断 2026-10-21）。
現在兵は今の画面に出ないが、予備兵と対になる語なので案だけを置いた。
日本語の画面の文は、この整理では変えていない。

| 日本語 | 数えるもの | 英訳案 | 短い欄の案 | 今の画面 | 使わない語 |
|---|---|---|---|---|---|
| 総兵力 | 軍のすべての軍団の残兵力の合計 | Total Troops | 語も軍の名前も出さず、数だけを左右に並べる（`c96cc6e` から。どちらの軍かは位置と色で分ける） | 戦況の1段目（hud.md の `BattleStatus.Man` と、丸めない数） | Reserves（予備兵の語）、Respawns（再出撃の語） |
| 兵力差 | 味方軍の総兵力 − 敵軍の総兵力 | Troop Gap | Troop Gap +90 | 出ない（`2a0f0a5` の前は戦況の3段目の `BattleStatus.Sa`。今は窓口の返す文と確認用の Attribute だけ） | Lead・Advantage（勝ち負けの見込みと読める）。再出撃の回数の差には使わない |
| 現在兵 | 軍団の兵のうち、部隊として戦場に出ている兵 | Active Troops | Active（Active 30 / Reserves 60 の形） | 出ない（`0713a02` の前のミニマップの詳細の「兵 {heisu}」は部隊1つの兵数で、Troops と書いていた。`0713a02` で消えた） | Deployed（出撃の Deploy と重なる） |
| 予備兵 | 軍団の兵のうち、まだ部隊に入っていない控えの兵 | Reserve Troops | Reserves（Troops 30 / Reserves 60） | 上忍の軍団の知らせの下の文（hud.md の `GundanNotice.*`）、ミニマップの詳細の2行目の待つ理由の予備兵なし（`Minimap.Shosai.GundanRiyu.NoYobihei`。`a02297d` からは出ない）、秘計の失敗の理由（`HikeiNotice.Failure.NoYobihei`）。`0713a02` の前はミニマップの詳細の3行目（`Minimap.Shosai.Heisu.*Yobi`）にも出た | Standby・Spare（会計の語として増やさない） |
| 残兵力 | 軍団に残っている兵の数。現在兵と予備兵の合計で、損耗でだけ減る | Troops | Troops 120（日本語の画面は「兵力 120」） | ミニマップの詳細の3行目の左（hud.md の `Minimap.Shosai.Heiryoku`。`0713a02`） | Respawns（日本語の画面の語は兵力だが、再出撃の残り回数ではない）、Reserves（予備兵の語）。部隊1つの兵数と読まれるなら Strength を比べる |
| 兵力 | パーティーが共有する再出撃の残り回数 | Respawns | Respawns 10（総兵力を出す間は Respawns Left 10） | 戦況の中央（`BattleStatus.Heiryoku`・`BattleStatus.Saishutsugeki`）、リザルトの理由（result.md の `Result.Reason.HeiryokuZero`）。`0713a02` からのミニマップの詳細の「兵力 {N}」は残兵力で、この行の語ではない | Reserves（予備兵の語）、Lives（残機・ライフ） |

総兵力と兵力差の大きい数は、10万以上を「~{N}k」と近い数と分かる形で書く（hud.md の「総兵力と兵力差の数の書き方」。兵力差は `2a0f0a5` から画面に出さない）。
#119 の `0713a02`（PM判断 2026-10-22 15:54）から、ミニマップの詳細の3行目に、見ている部隊・上忍が属する軍団の残兵力を、日本語で「兵力 {N}」と出す。
`CONTEXT.md` では兵力は再出撃の残り回数の語で、残兵力と総兵力の _Avoid_ にも兵力があるが、画面の日本語は PM判断の文のまま変えていない（README の「決めること」）。
英語は日本語の語でなく数えるものの側で訳し、Respawns にしない。
Troops にしたのは、総兵力の Total Troops（軍のすべての軍団の残兵力の合計）・現在兵の Active Troops・予備兵の Reserve Troops と同じ系統の語で、詳細の短い欄に入るからである（開発の訳案）。
兵数（部隊1つの下忍の数）の Troops は、`0713a02` で詳細の「兵 {heisu}」が消え、今は画面に語として出ない。兵数をまた語で出すなら、残兵力の Troops と分ける。
短い語が別の兵の数と読み違えられるか、近い数どうしから差が読み取りにくければ、値を変えずに語と桁の書き方を見直す。

## 見直すときの注意

| 注意 | 中身 |
|---|---|
| 首領とリーダー | 首領の訳に Leader を使うと、リーダー（挑むステージを選ぶプレイヤー）と区別できない |
| 兵力と兵数と予備兵 | 兵力（再出撃の残り回数）の Respawns と、兵数（部隊の下忍の数）の Troops と、予備兵（軍団の控えの兵）の Reserves は別の語にする（ADR 0005。兵力は PM判断 2026-10-18 の Reserves から、PM判断 2026-10-21 で Respawns に直した）。`0713a02` からのミニマップの詳細の「兵力 {N}」は軍団の残兵力なので Troops にし、Respawns にしない（兵数の Troops は今は画面に語として出ない） |
| 出撃と再出撃 | 出撃（ロビーから戦場へ出る）の Deploy と、再出撃（倒れた後に戦場へ戻る）の Respawn は意味を分ける（PM判断 2026-10-18） |
| 奥義・極意・熟練度 | Mastery は熟練度だけに使う。極意は Pinnacle、奥義は Ougi |
| 撃破数と救援数 | 救援数の Relief KOs は救援中の撃破の数で、救った人数ではない（上の「救援数の意味」） |
| `CONTEXT.md` の Avoid | 日本語の用語と識別子の決まりで、英語の画面で同じ英語を避けるかは用語ごとに決める |
| 長さ | HUD の枠とタッチのボタンは狭く、短い訳ほど収まる（README の「はみ出しの推定と対処案」） |
| 見直したとき | この表の訳と状態を直し、備考に「用語 …」とある行の英訳案を直す |

## 世界観

| 用語 | 識別子 | 英訳案 | 文の中 | 状態 | 見直すときの候補 | 備考 |
|---|---|---|---|---|---|---|
| クラン | `Clan` | Clan | clan | 訳案 |  | 4つの名前は Iga・Koga・Fuma・Saika（本人 2026-12-14 が採用 #395。公式の英名とは未照合。[names.md](names.md)） |
| 絵巻 | なし | scroll | scroll | 決定（PM 2026-12-08） |  | 伊賀第1ステージの台詞の「風魔の絵巻」（the Fuma scroll。[serifu-iga1.md](serifu-iga1.md)）、台詞の中は小文字、成長の巻物（`Makimono` の Scroll）と同じ語になる |
| 瞳術 | なし | eye jutsu | eye jutsu | 決定（PM 2026-12-08） |  | 伊賀第1ステージの台詞 `Iga1B27`（It's eye jutsu!）、jutsu は小文字 |
| 幻術 | なし | illusion jutsu | illusion jutsu | 訳案 |  | 伊賀第2ステージの台詞 `Iga2ShinWana2`（Father's illusion jutsu!。[serifu-iga2.md](serifu-iga2.md)）、岩爺の術、瞳術の eye jutsu と同じ形で jutsu は小文字、開発の訳で PM判断は受けていない（#419） |
| 変わり身 | なし | substitute | substitute | 訳案 |  | 伊賀第2ステージの狐白の台詞 `TaihiKohaku1`（That was a substitute.）・`SaigoKohaku1`（Out of substitutes.）、変わり身の術で身代わりになった体、術の名前として書く時は substitution jutsu、開発の訳で PM判断は受けていない（#419） |
| 頭領 | なし | chief | chief | 訳案 |  | 伊賀第3ステージの甲賀の敵将が岩爺を呼ぶ言い方（`Iga3OtoDeru` ほか。[serifu-iga3.md](serifu-iga3.md)）、首領の Commander とは別の語（#421） |
| 火矢台 | なし | Arrow Rack | Arrow Rack | 決定 | PM #528 | 台詞では arrow rack |
| クリプト絵巻 | なし | scrolls | scrolls | 決定 | PM #528 | 伊賀第3ステージの台詞 `Iga3KyotekiSaruAtoza`（[serifu-iga3.md](serifu-iga3.md)）、絵巻の scroll と同じく台詞の中は小文字（#421） |
| 滅びの術 | なし | jutsu of ruin | jutsu of ruin | 訳案 |  | 同じ台詞、伊賀第1ステージの the scroll of ruin に合わせた（#421） |
| 管狐 | なし | pipe fox | pipe fox | 訳案 |  | 伊賀第3ステージのイズナの台詞（`Iga3IzunaDeru`・`TaihiIzuna1`。[serifu-iga3.md](serifu-iga3.md)。#421） |
| 灯（祭壇の灯） | なし | lamp | lamp | 訳案 |  | 伊賀第4ステージの台詞（`Iga4Tomoshibi`・`Iga4Inori`。[serifu-iga4.md](serifu-iga4.md)）、岩爺が祭壇の四方に点す灯 |
| 火縄 | なし | matchcord | matchcord | 訳案 |  | 伊賀第4ステージの台詞（`Iga4AmagoiSeiko`・`TobidoguHinawa`）、雨で火縄銃が撃てなくなる |
| 三段撃ち | なし | three-rank volley | three-rank volley | 訳案 |  | 伊賀第4ステージの孫市の台詞 `Iga4AmagoiShippai1`（Saika guns, three-rank volley!） |
| 祝詞 | なし | chanting | chanting | 訳案 |  | 伊賀第4ステージの台詞 `Iga4Benten`。拠点の祝詞の陣（Norito Camp）は #501 でなくした |

## 戦場

| 用語 | 識別子 | 英訳案 | 文の中 | 状態 | 見直すときの候補 | 備考 |
|---|---|---|---|---|---|---|
| 軍 | `Gun` | Forces（味方軍 Allied Forces、敵軍 Enemy Forces） | forces | 訳案 |  | 士気のゲージの名前は軍を付けず Morale（`c96cc6e` で Allied Morale・Enemy Morale は画面から消えた。hud.md の `BattleStatus.ShikiShort`）、勝敗の理由は味方軍を our、敵軍を enemy と書いた、名札の2行目（hud.md の `Label.Kyoten.Detail.*`）は Forces を省いて Allied・Enemy にした（PM判断 2026-10-19 09:45 で仮採用）、`e8ffeeb` からのミニマップの詳細の拠点の段の3行目の右の所属の軍（hud.md の `Minimap.Shosai.Kyoten.Gun.*`）も、固定札と同じく Forces を省いた Allied・Enemy にした（開発の訳案。`31b71bc` で拠点の段を外したので、今は出ない） |
| 首領 | `Shuryo` | Commander | commander | 採用（本人 2026-12-14 #395。PM判断 2026-10-18 の仮採用から） | Warlord | Leader はリーダーと重なる、`31b71bc` からミニマップの詳細の首領の段の1行目（names.md の `Senjo.*` の Enemy Commander・Allied Commander Hayate）にも出る |
| 上忍 | `Jonin` | Jonin | Jonin | 採用（本人 2026-12-14 #395。PM判断 2026-10-18 の仮採用から） | Officer | Officer は `CONTEXT.md` の Avoid にある、複数でも Jonin |
| 下忍 | `Genin` | Genin | Genin | 仮採用（PM判断 2026-10-18） | Grunt | 今の画面には出ない、Soldier は Avoid にある |
| 軍と役目の表記 | `Characters.SHURYO_HYOKI` | Allied Commander・Enemy Commander | Allied Commander など | 訳案 |  | 戦場の首領の名前の頭の味方首領・敵首領（names.md の `Senjo.Hyoki.*`。`54b5fc5` の `Characters.GUN_HYOKI` から、`14bf37c` で上忍の味方将・敵将の Allied Jonin・Enemy Jonin を外した）、軍は名札の2行目と同じく Forces を省いた、Enemy Commander と Allied Commander Hayate は頭上の名札（160px）を超える見込み（names.md）、試験の上忍の仮の名前は表記でなく上忍の Jonin に番号を続ける（Jonin 1。英語は Jonin と番号の間に空白を入れる。names.md の `Senjo.NameBango`） |
| 部隊 | `Butai` | Unit | unit | 訳案 |  | Squad は Avoid にある |
| 兵数 | `Heisu` | Troops | troops | 仮採用（PM判断 2026-10-18） |  | `86f8b64` の前は画面に数だけが出た（伏兵の札。`86f8b64` で札を消したので、今は画面に出ない）、`0713a02` の前はミニマップの詳細の「兵 {heisu}」にも出た、`0713a02` から同じ Troops を残兵力（詳細の「兵力 {N}」）に使う |
| 士気 | `Shiki` | Morale | morale | 訳案 |  | `3dc7659`（#184）からの士気の知らせ（hud.md の `ShikiNotice.*`）は文なので morale、敵・味方は Forces を省いた Enemy・Allied |
| 交戦 | `Kosen` | Engagement（交戦中は Engaged、交戦終了の札は Ended） | engagement・engaged | 訳案 |  | ミニマップの部隊の詳細（hud.md の `Minimap.Shosai.*`。`3b1f015`）、衝突・乱戦は Avoid（日本語の用語として）、交戦終了の札の Ended は PM判断（2026-10-19 09:45）で仮採用した短い案（前の案の Disengaged は札の 64px に収まらない見込み） |
| 拠点 | `Kyoten` | Base | base | 訳案 |  |  |
| 本陣 | `Honjin` | Main Camp | main camp | 訳案 |  | HQ は Avoid にある、ミニマップの字は M |
| 耐久 | `Taikyu` | Durability | durability | 訳案 |  | キャラクターの体力（HP）と分ける、`e8ffeeb` からのミニマップの詳細の拠点の段の3行目（hud.md の `Minimap.Shosai.Kyoten.Taikyu` の Durability {taikyu}/{taikyuMax}）も、兵力の Troops と分けて Durability（`31b71bc` で拠点の段を外したので、今は出ない） |
| 制圧と陥落 | `Seiatsu`・`Kanraku` | Capture と Fall | capture・fall | 訳案 |  |  |
| 守備 | `Shubi` | Garrison（守っている様子は Garrisoning） | garrison | 訳案 |  | ミニマップの部隊の詳細の部隊名「{拠点の名前}の守備」（hud.md の `Minimap.Shosai.ButaiName.Shubi`。`31b71bc` から1行目に出ず、交戦と迎え撃ちの相手の名前だけ）、`35e5a2b` から詳細の2行目の「守備（{拠点}）」と「守備」（`Minimap.Shosai.Jotai.ShubiAt`・`Minimap.Shosai.Taiki.Shubi`）は行の頭に出すので Garrisoning、Guarding はガードの Guard と重なるので採らない（`CONTEXT.md` の守備の _Avoid_ のガード。防備の `Minimap.Shosai.Jotai.BobiAt` の短い案の Guarding も不採用（10/21 11:50 の PM判断）） |
| 兵站線 | `Heitansen` | Supply Line | supply line | 訳案 |  |  |
| 孤立 | `Koritsu` | Isolated | isolated | 訳案 |  | ミニマップの字は I、名札の2行目（hud.md の `Label.Kyoten.Detail.*`）でも、色だけにせず Isolated と書く（PM判断 2026-10-19 09:45）、`ead10a9` から中にいる拠点の固定札では1行目の右端の札（hud.md の `KoteiFuda.Jotai.Koritsu`）に書く、`e8ffeeb` からミニマップの詳細の拠点の段の1行目の札（`Minimap.Shosai.Fuda.Kyoten.Koritsu`）にも書く（`31b71bc` で拠点の段を外したので、今は出ない） |
| 救援 | `Kyuen` | Relief | relief | 仮採用（PM判断 2026-10-18） | Rescue | 系統の見出しの「救援で上がる」に出る |
| 救援数 | `Kyuensu` | Relief KOs | relief KOs | 仮採用（PM判断 2026-10-18） | Rescues | 救った人数ではなく救援中の撃破数（上の「救援数の意味」）、Rescues は救った人数に読める |
| 兵力 | `Heiryoku` | Respawns（総兵力を出す間の「再出撃 残り」は Respawns Left） | respawns | 仮採用（PM判断 2026-10-21） | Respawns Left（総兵力の無い戦いにも） | パーティーが共有する再出撃の残り回数、戦況の中央（hud.md の `BattleStatus.Heiryoku`・`BattleStatus.Saishutsugeki`）とリザルトの理由（result.md の `Result.Reason.HeiryokuZero`）、PM判断（2026-10-18）で仮採用した Reserves は、PM判断（2026-10-21）で予備兵の語にしたので兵力には使わない、Respawns だけで使った回数と読まれるなら Respawns Left にそろえる、Lives は Avoid の残機・ライフに当たる、Reinforcements は増援（`a02297d` から `CONTEXT.md` の用語）の語 |
| 再出撃 | `Saishutsugeki` | Respawn | respawn | 仮採用（PM判断 2026-10-18） | Redeploy | 出撃（ロビーから戦場へ出る）は Deploy、再出撃（倒れた後に戦場へ戻る）は Respawn で意味を分ける、画面に語が出るのは再出撃の保護の表示（`Hud.Hogo.Time`）と、総兵力を出す間の「再出撃 残り」（`BattleStatus.Saishutsugeki` の Respawns Left。PM判断 2026-10-21）、`ed7399d` から上忍の再起も画面では再出撃と書くので、上忍の軍団の知らせ（`GundanNotice.*` の respawned・can't respawn）とミニマップの詳細の2行目（`Minimap.Shosai.Jotai.Saishutsugeki*` の Awaiting respawn・Can't respawn。`31b71bc` から詳細には出ない）にも出る（下の再起の行）、Redeploy は出撃の Deploy とそろう、リスポーンは Avoid（日本語の用語として） |
| 再出撃の保護 | `SaishutsugekiHogo` | Respawn Protection | Respawn Protection | 仮採用（PM判断 2026-10-18） | Respawn Shield | HUD の保護の表示（`Hud.Hogo.Time`。`5277aa6`）で使う、状態の名前なので文の中でも大文字 |
| 軍団 | `Gundan` | Division | division | 訳案 |  | 軍（Forces）の中の兵の数を持つまとまりで、部隊（Unit）より大きい、`CONTEXT.md` の _Avoid_ の Corps は使わない、画面には試験用ステージの名前（names.md の `Stage.Iga1Gundan.Name`）だけに出る |
| 予備兵 | `Yobihei` | Reserve Troops（短い欄では Reserves） | reserve troops | 仮採用（PM判断 2026-10-21） |  | `0713a02` の前のミニマップの詳細の兵数の行（hud.md の `Minimap.Shosai.Heisu.*Yobi`。`0713a02` で消した）は短い欄なので Reserves、`a02297d` の前の再編中断の2行目の予備兵なし（消した `Minimap.Shosai.GundanRiyu.NoYobihei`）も Reserves、秘計の失敗の理由（`HikeiNotice.Failure.NoYobihei`）は文なので reserve troops、前の訳案の Standby と短い案の Spare は会計の語として使わない（PM判断 2026-10-21）、兵力（再出撃の残り回数）は Respawns にして分けた、控え・援軍（`CONTEXT.md` の _Avoid_）に当たる Backup も採らない（Reinforcements は、`a02297d` で予備兵の _Avoid_ から外れて用語になった増援の語） |
| 増援 | `Zoen` | Reinforcements | reinforcements | 訳案 |  | 予備兵から出して部隊を率いる上忍のもとへ走らせ、その部隊に合流させる兵のまとまり（`a02297d`。#181 の PM判断 2026-10-23 00:38）、`c62fef9` からミニマップの詳細の部隊名「{上忍の名前}の増援」（hud.md の `Minimap.Shosai.ButaiName.Zoen` の {jonin}'s Reinforcements）に出る、救援（Relief。拠点を助けに向かう方針）・補充（拠点の守備に兵を足すほう）・再編（Regroup）とは別の語、援軍・援兵（`CONTEXT.md` の _Avoid_）に当たる Allies・Auxiliaries は採らない、英語の部隊名は詳細の1行（約184px）を超える見込みだった（`31b71bc` から1行目に出ず、交戦と迎え撃ちの相手の名前だけ。README の「決めること」の増援の英語） |
| 総兵力 | `Soheiryoku` | Total Troops | total troops | 訳案 |  | 画面には語も軍の名前も出さず、数だけを並べる（`c96cc6e` から）、兵力の Respawns（`CONTEXT.md` の総兵力の _Avoid_ にある兵力）と予備兵の Reserves は使わない、10万以上は ~{N}k（hud.md の `BattleStatus.Man`） |
| 残兵力 | `Zanheiryoku` | Troops | troops | 訳案 | Strength | 軍団に残っている兵の数（現在兵と予備兵の合計で、損耗でだけ減る）、`0713a02`（#119）からミニマップの詳細の3行目の左に、日本語で「兵力 {N}」と出す（hud.md の `Minimap.Shosai.Heiryoku`）、日本語の画面の語は兵力だが、再出撃の残り回数の兵力（Respawns）ではないので Respawns にしない、予備兵を含むので Reserves も使わない、総兵力（Total Troops）は軍のすべての軍団の残兵力の合計、兵数（部隊1つの下忍の数）の Troops は今は画面に語として出ない、部隊1つの兵数と読まれるなら Strength を比べる（README の「決めること」） |
| 兵力差 | `Sa` | Troop Gap | troop gap | 仮採用（PM判断 2026-10-21） |  | `2a0f0a5`（#182）から画面に出さない（前は戦況の中央の `BattleStatus.Sa`。hud.md から消し、窓口 `SetSoheiryoku` の返す文と確認用の Attribute だけに残る）、味方軍の総兵力 − 敵軍の総兵力で勝率ではないので Lead・Advantage は採らない、日本語の「兵力差」は、PM判断（2026-10-21）で `CONTEXT.md` に総兵力の差を画面で短く書く語として定義した（`2a0f0a5` で定義から「画面で」を外した。再出撃の残り回数の差には使わない。前は総兵力の _Avoid_ にあった）、10万以上の差は ~{N}k に符号を付ける（+~249k） |
| 再編 | `Saihen` | Regroup（再編中は Regrouping） | regroup | 訳案 |  | ミニマップの詳細の札（hud.md の `Minimap.Shosai.Fuda.Gundan.Saihen`）、`d2035c6` からの上忍の軍団の知らせの「{name}が補充に戻る」「{saki}で部隊を立て直す」（`GundanNotice.Kikan.*` の {name} returns to regroup・Regrouping at {saki}。画面の日本語は本人の言葉の補充だが、拠点の守備の補充と分けて再編の語にした。`a02297d` から知らせは出ず、hud.md から消した）、部隊を失った上忍の合流（Joining）とは別の語、再編成・補充・回復（`CONTEXT.md` の _Avoid_）に当たる Reinforce・Heal は採らない、`a02297d`（#181 の PM判断 2026-10-23 00:38）から再編は再起した上忍の再起先での再編だけで、部隊を失った上忍は再編へ帰らずに増援（Reinforcements）を受ける、`095169d`（#181 の PM判断 2026-10-23 20:00「再起後も自然増援へ統一」）から再起した上忍も再編に入らないので、札と2行目の再編中（`Minimap.Shosai.Fuda.Gundan.Saihen`・`Minimap.Shosai.Jotai.Saihen`・`Minimap.Shosai.Jotai.SaihenIdou`）は画面に出ず、hud.md から消した（今の画面に再編の語は出ない） |
| 再編中断 | `SaihenChudan` | Disrupted | disrupted | 訳案 |  | ミニマップの詳細の札（hud.md の `Minimap.Shosai.Fuda.Gundan.SaihenChudan`）と、中断の理由が分からないときの2行目の頭（`Minimap.Shosai.Jotai.ChudanTo`・`Minimap.Shosai.Jotai.ChudanMachi` の `{chudan}`）、再編（Regroup）を止めて味方の拠点を選び直している状態、停止中（`Minimap.Shosai.Taiki.Teishi`。`35e5a2b` から語だけの Halted、前は括弧の中の halted）と重なる Halted は採らない、帰還の Returning・撤退の Retreating（`CONTEXT.md` の _Avoid_）とは別の語にし、再編失敗に当たる Failed も採らない、札の 64px に入らない見込みで、短い案は Stalled（README の「はみ出しの推定と対処案」）、`a02297d` から帳簿が再編中断に入らない（再編を止めたら、ほかの拠点を選び直さずに打ち切る）ので、札と2行目は画面に出ない（hud.md から消した。`CONTEXT.md` の再編中断は、今の戦いでは起きないと書く） |
| 突撃 | `Totsugeki` | Charge（突撃の札は Charging） | charge | 訳案 |  | 率いる兵が尽き、同じ軍団の予備兵も（`a02297d` からは合流前の増援も）無い上忍が、補充を待たずに相手の拠点や部隊へ進んで戦う状態（`d2035c6`。#181 の PM判断 2026-10-22 18:42）、ミニマップの詳細の札（hud.md の `Minimap.Shosai.Fuda.Gundan.Totsugeki`）、札は帰還の Returning・再編の Regrouping と同じく様子の形の Charging、前の防備（札の Defending。`d2035c6` で無くなった）とは別の語、玉砕・特攻（`CONTEXT.md` の _Avoid_）に当たる Suicide Attack・Kamikaze は採らない、札の 64px を約1px 超える見込みで、短い案は Charge（README の「はみ出しの推定と対処案」） |
| 単騎 | `Tanki` | Lone（単騎の上忍は a lone Jonin） | lone | 訳案 |  | 率いる兵の無い上忍が、自分の体力・攻撃・防御のまま相手の部隊や上忍と戦うこと（`d2035c6`。突撃の上忍と、帰り道を開くために戦う突破の上忍。`a02297d` からは、増援の合流を受けるまでの上忍と突撃の上忍）、今の画面に語として出ない（詳細の2行目は動きの理由の攻略・突破などで書く）、一騎討ち（上忍同士）とソロ（プレイヤーの1人の出撃）は `CONTEXT.md` の _Avoid_ なので、Duel・Solo は採らない |
| 再起 | `Saiki` | Rally（画面に出すときは再出撃の Respawn 系） | rally | 訳案 |  | `ed7399d`（#181 の PM判断 2026-10-21 20:14）から、画面では本人の言葉に合わせて再起を「再出撃」と書き、撃破されて待つ間を「一時退避」「再出撃待ち」と書く（`CONTEXT.md` の再起）ので、画面の英訳案も再出撃の Respawn 系にした（hud.md の `GundanNotice.*` の {name} respawned・Can't respawn (out of troops) と、`Minimap.Shosai.Jotai.Saishutsugeki*` の Awaiting respawn・Can't respawn（`31b71bc` から詳細には出ない）。予備兵なしの知らせの見出しは、`fb600bc` の前は {name} can't respawn で、`fb600bc` から一時退避の {name} withdrew）、ミニマップの詳細の札の「再起待ち」（Rallying）は `ed7399d` で「退避中」（`Minimap.Shosai.Fuda.Gundan.Saikimachi` の Withdrawn。`31b71bc` から出ない）に替わり、Rally は画面に出なくなった、`CONTEXT.md` の再起の _Avoid_ の再出撃は、`74abb4b` からプレイヤーのほうだけで画面の文を除く、復活の Revive は使わない（`CONTEXT.md` の _Avoid_）、プレイヤーの再出撃と同じ語にしてよいかは README の「決めること」 |
| 一時退避 | `Taihi` | Withdraw（退避中は Withdrawn） | withdraw | 訳案 |  | 撃破された上忍が再起を待つ間（`ed7399d`）、上忍の軍団の知らせの見出し（hud.md の `GundanNotice.Taihi.Title` の {name} withdrew）とミニマップの詳細の札の退避中（`Minimap.Shosai.Fuda.Gundan.Saikimachi` の Withdrawn。`31b71bc` から出ない）、撤退（#102 の部隊の後退の Retreating と、軍団の退場の知らせの retreated）と退場（Out）とは別の語にした、札の 64px には約69px で入らない見込みで、短い案は Away（約38px）、`fb600bc`（#138 の PM判断 2026-10-23 20:10）から、予備兵が無くて今は再起できない上忍の知らせの見出し（`GundanNotice.Fuka.Title`）も同じ {name} withdrew（再出撃不可と断定しない） |
| 帰還と帰還不能 | `Kikan`・`KikanFuno` | Returning と Cut off | returning・cut off | 訳案 |  | ミニマップの詳細の札（hud.md の `Minimap.Shosai.Fuda.Gundan.*`）、帰還は動きの理由（`Minimap.Shosai.Idou.Kikan`）と同じ訳、`d2035c6` からの補充の帰還の知らせの見出し（`GundanNotice.Kikan.Title`）の returns も同じ語、帰還不能は孤立（Isolated）と別の語、`a02297d` から帳簿が帰還・帰還不能に入らないので、札（消した `Minimap.Shosai.Fuda.Gundan.Kikan`・`Minimap.Shosai.Fuda.Gundan.KikanFuno`）と補充の帰還の知らせは画面に出ない（動きの理由の帰還の Returning は残る） |
| 退場 | `Taijo` | Out | out | 訳案 |  | ミニマップの詳細の札（hud.md の `Minimap.Shosai.Fuda.Gundan.Taijo`。`31b71bc` から出ない）、消滅・全滅（`CONTEXT.md` の _Avoid_）に当たる Eliminated・Destroyed は採らない、上忍の軍団の知らせでは日本語が「{name}が撤退」「再出撃不可（兵が尽きた）」と書くので、{name} retreated・Can't respawn (out of troops) にした（hud.md の `GundanNotice.Tettai.*`。`ed7399d`）、`fb600bc` から撤退の知らせは自分の軍の上忍（味方将）の退場だけで、相手の軍の上忍（敵将）の退場は撃破の知らせ（`GundanNotice.Uchitori.Title` の Defeated {name}!） |

## 戦闘

| 用語 | 識別子 | 英訳案 | 文の中 | 状態 | 見直すときの候補 | 備考 |
|---|---|---|---|---|---|---|
| 通常攻撃 | `Attack` | Attack | attack | 訳案 |  | タッチのボタンも Attack |
| チャージ攻撃 | `ChargeKogeki` | Charge Attack | charge attack | 訳案 |  | タッチのボタンは Charge |
| ガード | `Guard` | Guard | guard | 訳案 |  |  |
| 奥義 | `Ougi` | Ougi | Ougi | 仮採用（PM判断 2026-10-18） | Secret Art | Musou は Avoid にある、Secret Art は HUD の 40px（`b58efe7` の前は 48px）とタッチの 94px に収まらない、Ougi も HUD の 40px では約43px で超える見込み（hud.md の `Hud.OugiLabel`） |
| 撃破・撃破数 | `Gekiha`・`Gekihasu` | KOs | KOs | 仮採用（PM判断 2026-10-18） | Defeats | 系統の見出しの「撃破で上がる」も KOs、KO数は Avoid（日本語の用語として）、ADR 0005 で識別子の `KOs` を `Gekihasu` に改めた（表示名の KOs とは別）、勝敗の理由の「討ち取る」は defeat（「討たれる」の文は `f294d83` で「敗走した」の routed に替わった）、HUD の撃破の表示の見出し「撃破」（hud.md の `Hud.Gekihasu`。`b58efe7` で「撃破数」から直した）と節目の大見出しの「{value}撃破」も KOs、`8386c6d` からの PC の縦書きの「撃\n破」（`Hud.GekihasuTate`）も KOs（英語は縦に積まない）、`fb600bc`（#138）からの敵将の撃破の知らせの見出し「{name}を撃破！」（hud.md の `GundanNotice.Uchitori.Title`）は数でなく相手を討ち取ったことなので、勝敗の理由と同じ defeat で Defeated {name}! にした（開発の訳案） |
| 制圧数 | `Seiatsusu` | Captures | captures | 訳案 |  |  |

## 秘計

| 用語 | 識別子 | 英訳案 | 文の中 | 状態 | 見直すときの候補 | 備考 |
|---|---|---|---|---|---|---|
| 秘計 | `Hikei` | Stratagem | stratagem | 仮採用（PM判断 2026-10-18） | Hikei | 計略・スキルは Avoid にある |
| 持ち込み | `Mochikomi` | Bring（動詞） | bring | 訳案 |  | 名詞の loadout は今の画面に出ない |
| 武勇 | `Buyu` | Valor | Valor | 仮採用（PM判断 2026-10-18） | Prowess | 系統の名前、剛力（Might）と重ねない |
| 知略 | `Chiryaku` | Cunning | Cunning | 仮採用（PM判断 2026-10-18） | Strategy | 系統の名前、Strategy は Stratagem と紛れやすい |
| 堅牢 | `Kenro` | Fortitude | Fortitude | 仮採用（PM判断 2026-10-18） | Bulwark | 系統の名前、Defense は能力値の防御と重なる |
| 熟練度 | `Jukurendo` | Mastery | mastery | 仮採用（PM判断 2026-10-18） | Proficiency | Proficiency は系統の見出しの右（約238px）で切れやすい |
| 強化の秘計 | `KyokaHikei` | Enhancement Stratagem | enhancement stratagem | 仮採用（PM判断 2026-10-18） | buff stratagem | バフは Avoid（日本語の用語として）、大喝の説明だけに出る |
| 動揺 | `Doyo` | Shaken | Shaken | 訳案 |  | 大喝の説明と頭上の札、状態の名前なので文の中でも大文字 |
| 落石地点 | `RakusekiChiten` | Rockfall Point | Rockfall point | 訳案 |  | 名札の1行目（hud.md の `Label.Rakuseki.Title`）、落石は秘計の名前の Rockfall、地点は秘計の説明の「決められた地点」（set point）と同じ Point にした、`887fc28` から秘計の説明（hikei-tokugi.md の `Hikei.Rakuseki.Description`）も「落石地点」と書くので、文の中の Rockfall point にした、落石ポイントは Avoid（日本語の用語として） |
| 大火計地域 | `DaikakeiChiiki` | Great Fire Area | Great Fire area | 訳案 |  | 名札の1行目（hud.md の `Label.Daikakei.Title`）、大火計は秘計の名前の Great Fire、地域は秘計の説明の「決められた地域」（set area）と同じ Area、火計エリアは Avoid（日本語の用語として） |
| 伏兵部隊 | `Fukuhei` | Ambush Unit | ambush unit | 訳案 |  | ミニマップの部隊の詳細の部隊名「伏兵部隊」（hud.md の `Minimap.Shosai.ButaiName.Fukuhei`）、伏兵は秘計の名前の Ambush、`0051735` から札を出す間の部隊名の欄（約116px）の9割を超える見込みだった（推定。`31b71bc` から1行目に出ず、交戦と迎え撃ちの相手の名前だけなので、印を外した）、短い案の Ambushers は不採用（10/21 11:50 の PM判断）で、用語は Ambush Unit のまま（README の「はみ出しの推定と対処案」） |

## 進行

| 用語 | 識別子 | 英訳案 | 文の中 | 状態 | 見直すときの候補 | 備考 |
|---|---|---|---|---|---|---|
| ストーリー | `Story` | Story | story | 訳案 |  |  |
| ステージ | `Stage` | Stage | stage | 訳案 |  | 第1ステージは Stage 1 |
| 出撃 | `Shutsugeki` | Deploy | deploy・deployment・deployed | 仮採用（PM判断 2026-10-18） | Sortie | 出陣・開始は Avoid にある、形は上の「出撃の形」 |
| 勝敗 | `Shohai` | Victory と Defeat | victory・defeat | 訳案 |  | リザルトの見出し |
| 試験用ステージ | `Test` | Test Stage | test stage | 訳案 |  | テストステージは Avoid（日本語の用語として） |
| 開放 | なし | Unlock（未開放は Locked） | unlock | 訳案 |  |  |

## 成長

| 用語 | 識別子 | 英訳案 | 文の中 | 状態 | 見直すときの候補 | 備考 |
|---|---|---|---|---|---|---|
| 特技 | `Tokugi` | Skill | skill | 仮採用（PM判断 2026-10-18） | Talent | スキルは Avoid（日本語の用語として）、秘計の訳と重ねない |
| 特技ツリー | `Tokugi` の `Trees` | Skill Tree | skill tree | 仮採用（PM判断 2026-10-18） | Talent Tree | 特技の訳に合わせる |
| 巻物 | `Makimono` | Scroll | scroll | 訳案 |  | 数は Scrolls 3 の形 |
| 前提 | `Zentei` | Prerequisite（札の前提の文は Requires） | prerequisite | 訳案 |  |  |

## 協力プレイ

| 用語 | 識別子 | 英訳案 | 文の中 | 状態 | 見直すときの候補 | 備考 |
|---|---|---|---|---|---|---|
| パーティー | `Party` | Party | party | 訳案 |  |  |
| リーダー | `Leader` | Leader | leader | 訳案 |  | 首領と別の語、名前の前は Leader {leader} |
