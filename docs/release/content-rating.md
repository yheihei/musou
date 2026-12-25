# 年齢区分の質問票の答えの案

> 2026-12-12 の照合（#434）。Creator Hub の既存の要約は「極少」（暴力は「たまにある」「軽度」）。下の案は戦闘が繰り返されることを前提にしており、頻度に相違がある。ゲームページでは 16 歳以上、IARC は未開始。質問票は変更・送信していない。送信時は実際の戦闘と表示中の設問を本人が照合する。

見込みの区分は **Mild**。
Kids（5〜8 歳）・Select（9〜15 歳）・16 歳以上のどれにも届く区分だ。

決め手は暴力の 1 項目。
人型の忍者を、繰り返し、刀や手裏剣で倒す。
血・傷・体のばらばらは無く、絵柄はデフォルメで、倒れた体は 2〜3 秒で消える。
公式の区分の説明で Mild は「繰り返す軽い暴力」までなので、ここに当たると読んだ。
「軽い暴力」の定義は今のヘルプに無く、消えた前の案内ページの例で判断した。
倒れた体が残る秒数を「現実的な反応」と取られると Moderate になる。

この文書は 2026-12-09 の main（`7dda77b3`）の中身と、同じ日の公式ページで書いた。
送るのは本人（#434）。伊賀4 は #398 の予定で書いたので、出来たら見直す。

## 公式の決まり

出典は次の 3 つ。英語の問いの文はここから写した。
案内ページの文は、そのソースの GitHub（`Roblox/creator-docs` の `a98a0b13`）から読んだ。

- 質問票の案内 https://create.roblox.com/docs/production/promotion/content-ratings （ソースの最終更新 2026-11-11）
- Kids と Select の条件 https://create.roblox.com/docs/production/publishing/kids-and-select
- 区分の説明（ヘルプ） https://en.help.roblox.com/hc/en-us/articles/8862768451604 （更新 2026-12-09）

### 区分と届く相手

| 区分 | 届く相手 | ヘルプにある中身の上限 |
|---|---|---|
| Minimal | Kids・Select・16 歳以上 | 時々の軽い暴力、少しの非現実的な血、時々の軽い恐怖 |
| Mild | Kids・Select・16 歳以上 | 繰り返す軽い暴力、多くの非現実的な血、軽い下品な笑い、繰り返す軽い恐怖 |
| Moderate | Select・16 歳以上 | 中程度の暴力、少しの現実的な血、中程度の下品な笑い・恐怖、遊べない賭け事の場面 |
| Content May Vary | 年齢確認済みの 16 歳以上 | 最初の問いだけ答えた時の区分 |
| Restricted | 年齢確認済みの 18 歳以上 | 強い暴力、多くの現実的な血、強い言葉、酒など |

ヘルプの英語の原文（Minimal と Mild）は次のとおり。

- Minimal "May contain occasional mild violence, light unrealistic blood, and/or occasional mild fear."
- Mild "May contain repeated mild violence, heavy unrealistic blood, mild crude humor, and/or repeated mild fear."

### 質問票の流れ

1. 最初に、年齢制限の中身があるかを 1 問だけ聞かれる（「いいえ」なら Content May Vary で 16 歳以上にだけ届く）
2. Kids・Select に届けるには、全部の問いに答える
3. 全部の問いは 4 部に分かれる（App type → IARC questions → Roblox questions → Preview）
4. 送る前に Preview で、区分と地域ごとの IARC の区分を見られる

答えは「ゲームの中で一番強い場面」を基準にする（公式の指示）。
プレイヤーが持ち込むアバターの服などは数えない。

### 未確認のこと

- 最初の 1 問の英語の文（公式ページに文が無い）
- 最初の 1 問で「いいえ」の後、全部の問いへ進む画面の手順
- IARC の部の問いの文（下の表の英語は案内ページの見出しで、画面の文とは照らしていない）
- IARC の答えから Minimal・Mild・Moderate を決める対応表（今の案内ページに無い）

対応表は、2026-11-11 に消えた前の案内ページ（content-maturity、`Roblox/creator-docs` の `031a0e3f` の版）にあった。
そこでは、0 になった瞬間に消える体が Mild の例で、現実的に見える暴力や死が Moderate の例だった。
今もこの考え方で決まるかは未確認。

## App type

| 問い | 答えの案 |
|---|---|
| アプリの種類（Game / Social or communication / Neither） | Game |

## IARC の部

### 暴力・血・グロ（Violence, blood, or gory images）

暴力はある。血とグロは無い。

ゲームの中身は次のとおり。

- 相手は人型の忍者（下忍・上忍・首領）と、伊賀3 の狐の兵（狐火・管狐）
- 人の敵は `src/shared/Characters.luau` の人物と軍の下忍
- 狐の兵は `src/shared/Haichi.luau:1112`・`:1153`、四つ足の体は `src/shared/Kemono.luau:2`
- 門・兵器・罠の置物も壊す（`src/shared/Mon.luau`・`src/shared/Heiki.luau`・`src/shared/Wana.luau`）
- 武器は忍者刀・苦無・鎖鎌・金棒・手裏剣など（`src/shared/Buki.luau:60` から）
- 絵柄はデフォルメのアニメ調（頭が大きく、頭の高さは全高の 4 割まで、`.agents/skills/meshy-character/SKILL.md:164`）
- 当たると吹き飛び、宙を舞い、倒れる（現実の体の動きではない、`src/server/Combat/Hanno.luau:41`）
- 体が物理で崩れる Ragdoll は切ってある（`src/server/Combat/Hanno.luau:298`）
- 体がばらばらにならない設定（`BreakJointsOnDeath = false`、`src/server/Services/EnemyService.luau:812`）

倒れた後の体は次のとおり。

| 誰 | 倒れた後 | 根拠 |
|---|---|---|
| 下忍 | 倒れるモーションで寝て 2 秒、その後すぐ消える（遠くの置き場へ移す。薄れない） | `src/shared/Config.luau:6919`（`CorpseLifetime = 2`）、`src/server/Services/EnemyService.luau:2747`・`:2618` |
| 上忍・首領 | 寝て 3 秒、その後すぐ消える | `src/shared/Config.luau:7207`、`src/server/Services/JoninKotaiService.luau:1462` |
| 首領（勝った時） | 勝ちの帯が終わるまで残る | `src/server/Services/JoninKotaiService.luau:3698` |
| プレイヤー | 倒れて 5 秒後に再出撃 | `src/shared/Config.luau:3573` |

画面に同時に出る下忍は最大 160 体（スマホは 112 体。`src/shared/Config.luau:6980`・`:6985`）。
撃破数は 100 ごとに見出しが出て、1000 で「千人撃破」になる（`src/shared/Config.luau:12820`・`:12822`）。
1 回の戦いで数百体を倒す作りなので、暴力は「頻繁」になる。

カメラは Roblox 標準の三人称で、ズームの範囲も標準のまま（`default.project.json:114`）。
奥義で寄るカメラは無い（`src/client/Controllers/KataEnshutsuController.luau:2`）。
台本の場面だけカメラを固定するが、そこでは戦わない（`src/client/Controllers/EventSceneController.luau:408`）。

画は次で確かめた。どれにも血は写っていない。

- 伊賀2 の夜の乱戦と、地面に寝る下忍 `docs/shots/159/2026-11-29-iga2-toshi-yoru-toride11.jpg`
- 伊賀3 の 7 人の将の当たりの前後（赤いのは地面の予兆の枠） `docs/shots/426/2026-12-09-7nin-atari.jpg`
- 伊賀1・伊賀4 の刃の爪痕（白と水色） `docs/shots/449/2026-12-09-tsumeato-iga1-iga4.jpg`
- 倒れた下忍の群れ（試験の場） `docs/shots/142/2026-11-02-taore-mure.jpg`
- 伊賀1 の画は戦いの前だけ（`docs/shots/376/2026-12-06-iga1-mae.jpg`）で、伊賀1 の戦う場面の画は見ていない

答えの案は次のとおり。

| 問い（案内ページの見出し） | 答えの案 | 根拠 |
|---|---|---|
| Who the violence is against? | Humans と Non-humans | 人型の忍者が主。伊賀3 の狐の兵、門と兵器 |
| Where does the violence happen? | Fantastical world | 忍術・幻術・鬼火・狐の兵・「滅びの術」の絵巻。地図は架空 |
| What is the style of the violence? | Animated | デフォルメの 3D |
| How do characters react to the violence? | Unrealistic | 吹き飛んで宙を舞う。痛がる演技・傷・血が無い。数秒で消える |
| How is the violence shown? | Often and far away と Rarely and close up | 標準カメラの時はこの 2 つを選べと公式の指示 |
| How do players know there's violence? | Direct violence と References to violence | 刀で斬る（公式の例 Sword fighting）。台詞の「討ち取った」「戦死」 |
| Does your game include blood that's not from violence? | 血は無い（血の問いは全部「無い」） | 下の「血に見えるもの」 |
| How do characters bleed? | 該当なし | 同上 |
| How much blood is there because of the violence? | 該当なし | 同上 |
| Gore（体の損傷） | 無い | 首・手足が取れる表現なし。grep で blood・gore・流血・出血・斬首は 0 件。敵将の討ち取りのカットイン（#635）は、倒した敵将の顔の絵の札が斜めに割れる表現で、体・血・断面は描かない |

決める時に気をつける所が 2 つある。

1 つ目は世界の種類。
公式は「historic battlefields」と現実の武器を Realistic の例に挙げている。
このゲームは戦国風で、伊賀・甲賀・風魔・雑賀は実在の忍びの名、伊賀4 には火縄銃がある。
一方で、忍術や幻術、狐の兵があり、筋は架空の絵巻の奪い合いだ。
案は Fantastical とした。
Realistic を選ぶと、区分が上がる見込みがある（hyp）。

2 つ目は倒れ方。
公式の Unrealistic の例は「体力 0 で消える・煙になる」で、Realistic の例は「痛がる・血と傷がある」。
このゲームの体は倒れて 2〜3 秒寝てから消えるので、その間にある。
案は Unrealistic とした（痛み・血・傷が無いため）。

赤い見た目は次のとおりで、どれも体から流れる液体ではない。

- 気絶の見た目は、体の暗い赤の光と頭の上の赤い火花（`src/server/Combat/Vfx.luau:83`・`:517`）
- 鬼神化の間は、体を赤く縁取る（`src/server/Services/KishinkaService.luau:37`）
- カルマの瞳術は、目の赤い光（`src/client/Controllers/KusariController.luau:50`）
- 攻撃の予兆と鉄砲の射線は、地面の赤い枠と帯（`src/shared/Config.luau:13482`）
- 炎と大火計は橙（`src/server/Combat/Vfx.luau:126`）

当たりの光は白から薄い黄（`src/server/Combat/Vfx.luau:133`、`src/shared/Config.luau:6090`）。
刃の爪痕は白と水色で、空中と地面に出る。

公式は「赤い粒の効果」を非現実的な血の例に挙げている。
上の赤はどれも傷から出るものではないので、案は「血は無い」とした。
当たった体から赤い粒が飛ぶ見た目は見つからなかった。
もし「非現実的な血」と取られても、Mild の範囲に入る（Mild は「多くの非現実的な血」まで）。

伊賀4（#398 の予定）で増えるものは次のとおり。

- 火縄銃の一斉射撃（弾は飛ばず、地面の帯の中に当たる）（`src/shared/Tobidogu.luau:10`）
- 火薬樽の爆発と、短い光と煙と輪（`src/shared/BakuhatsuEnshutsu.luau:2`、`src/shared/OkimonoMitame.luau:924`）
- 孫市の狙撃、尾根の落石

公式は「撃たれる・爆発で飛ぶ」も Direct violence の例に挙げている。
もう Direct violence を選ぶので、答えは変わらない見込み。
血の出る当たり方を足したら見直す。

### 恐怖（Fear）

| 問い | 答えの案 | 根拠 |
|---|---|---|
| Scary elements（怖がらせる要素） | ある、Not often | 下の 4 つ |
| Horrifying elements（ぞっとさせる要素） | 無い | 飛び出す驚かし・長い緊張・崩れた顔・傷が無い |

- 伊賀2 は夜の城攻め（`src/shared/Config.luau:12308`、`ClockTime = 0.4`）
- 岩爺の幻術で戦場が数秒暗くなる（真っ暗にはしない、`src/shared/Config.luau:9742`）
- 幻術の間、体の周りを鬼火が回る（`src/client/Controllers/KataEnshutsuController.luau:20`）
- 伊賀3 の狐の兵と、伊賀4 の呪いの釘（`src/shared/Config.luau:11916`）

叫び声・怖い音楽・死の声は見つからなかった。
公式の Scary の例「現実的でない怪物」に狐の兵が当たるので、「ある」を選ぶ案にした。
「無い」を選んでも区分は下がらない見込み（Mild は「繰り返す軽い恐怖」まで入る。hyp）。

### 性・きわどさ・恋愛（Sexuality, suggestiveness, or dating games）

| 問い | 答えの案 | 根拠 |
|---|---|---|
| 性・きわどさ・恋愛の仕組み | 無い | 恋・好き・嫁・口づけ・裸・風呂などの台詞と場面なし |

### 賭け事（Gambling themes, simulated gambling, or real gambling）

| 問い | 答えの案 | 根拠 |
|---|---|---|
| 賭け事の場面・遊べる賭け事 | 無い | 賭・博打・サイコロ・くじ・ガチャなし。「抽選」は敵の技の選び方のコメントだけ |

### 言葉（Language）

| 問い | 答えの案 | 根拠 |
|---|---|---|
| 汚い言葉 | Mild language | 英語の台詞に「Damn」が 1 行 |

- 英語 `src/shared/MojiHyoSerifu.luau:131`「Damn, pulling back for now!」（日本語は「くそっ、一度引く！」）
- 日本語だけの台詞 `src/shared/Serifu.luau:312`・`:320`「くそっ」
- 「バカな...！」（驚きの言葉、`src/shared/EventScenes.luau:146`）

公式は「Damn」を Mild language の例に挙げている。
強い言葉（f-word など）、死ね・殺すの言葉は無い。
死に触れる言葉は「討ち取った」「戦死」「命」で、どれも軽い。

- 「敵将、討ち取った！！」 `src/shared/MojiHyoSerifu.luau:202`
- 1 人で倒れた時の帯「{name}戦死！」「{name} Has Fallen!」 `src/shared/MojiHyoHud.luau:49`
- 退く上忍の別れの台詞「ごめんなさい…。結、お父様をお願い」 `src/shared/Serifu.luau:276`

倒れた上忍は、物語の上で死んだと決めない決まりがある（`src/shared/TaihiSerifu.luau:27`）。

### 規制された物（Controlled substance）

| 問い | 答えの案 | 根拠 |
|---|---|---|
| 酒・たばこ・薬物 | 無い | 酒・薬・たばこの台詞・物なし |

酉花の奥義「毒手裏剣」は戦いの技で、薬物ではない（`src/shared/MojiHyoNames.luau:176`）。
公式も、回復の薬のような空想の物は薬物に数えないとしている。
2026-12-12、Studio の Edit で Workspace 配下の名前を調べた範囲には「酒」「樽」「ビール」や barrel などは無かった。名前から分からない造形や画像の目視は未確認。

### 下品な笑い（Crude humor）

| 問い | 答えの案 | 根拠 |
|---|---|---|
| 鼻水・げっぷ・おなら・吐く・排泄の笑い | 無い | 屁・糞・吐くなどなし（「炎を吐く」だけ） |

### 課金（Digital purchases, cash convertible rewards, or NFTs）

| 問い | 答えの案 | 根拠 |
|---|---|---|
| Robux で買える物 | 無い | `MarketplaceService`・GamePass・DevProduct・`ProcessReceipt` が `src` に 0 件 |
| 現金に換わる報酬・NFT | 無い | 同上 |

公開時は無料（#432）。
課金は一般公開の後に考える予定（`docs/design.md:1181`）。
有料のプライベートサーバー（#147）がこの問いに入るかは未確認。
公式の課金の例は開発者製品・パス・ランダムな品で、プライベートサーバーは挙がっていない。

### その他（Miscellaneous）

| 問い（英語） | 答えの案 | 根拠 |
|---|---|---|
| Does the game natively allow users to interact or exchange content with other users through voice communication, text, or sharing images or audio? | Yes | 4 人までのパーティーで知らない人とも遊ぶ（`src/shared/Config.luau:3521`、`docs/design.md:49`）。Roblox の文字チャットを前提にした作り（`src/client/Controllers/InputController.luau:436`） |
| Does the game include the ability to block users or user-generated content? | Yes | 公式が Yes と答えよと書いている（Roblox の機能） |
| Does the game include the ability to report users or user-generated content? | Yes | 同上 |
| Does the game include chat moderation? | Yes | 同上 |
| Can interactions in the game be limited to invited friends only? | プライベートサーバーを有効にするなら Yes、しないなら No | #147。コードは持ち主をリーダーにする（`src/server/Services/PartyService.luau:223`） |
| Does the game share the user's current and precise physical location with other users? | No | 位置情報は扱わない |
| Does the game contain any swastikas, other Nazi symbols or propaganda deemed unconstitutional in Germany? | No | 卍は `src`・`docs`・`tools`・`assets` に 0 件 |
| Does the game contain any content that can substantially erode the national identity of the Republic of Korea by describing anti-national acts or distorting historical facts? | No | 該当なし |
| Does the game advocate committing acts of terrorism? | No | 該当なし |
| Does the game contain realistic descriptions of crimes (e.g., robbery, kidnapping) or techniques that can be used in criminal offenses? | No | 下の伊賀4 の注 |
| Are there detailed descriptions of techniques that could be used in criminal offenses? | No | 該当なし |

伊賀4 の最後に、狐白が結を連れ去る場面がある予定だ（#398 の筋書き 4）。
公式の問いは「現実的な」犯罪の描写と手口を聞いている。
空想の忍びの物語の一場面で手口も描かないので、案は No とした。
場面が出来たら見直す。

2026-12-12、Studio の Edit で TextChatService の既定チャンネル作成・入力・ウィンドウ・吹き出しと VoiceChatService.EnableDefaultVoice はいずれも有効。ゲームページにも「ボイスチャット 使用可能」「カメラ 使用可能」と表示。本番で各プレイヤーが実際に使えるかは未確認。
オフにしても、パーティーで一緒に戦うので、最初の問いは Yes のままの見込み（hyp）。
`docs/design.md:34` の「ボイスはなし」は寸劇の声の話で、ボイスチャットの話ではない。

## Roblox の部

| 問い（英語） | 答えの案 | 根拠 |
|---|---|---|
| Is the primary theme or activity of this game a social hangout? | No | 主な遊びは戦い。ロビーは出撃の組を作る場所（`src/shared/Boshu.luau:2`） |
| Does this game include free-form user creation? | No | 絵や文字を書く道具が無い。`TextBox` を作るコードが無い |
| Is the primary theme of this game a sensitive issue? | No | 戦国風の忍びの物語。雨乞い・祝詞は場所の名前だけ（`src/shared/MojiHyoNames.luau:235`・`:249`） |
| Does your game allow users to view content that was captured from other games on Roblox? | No | `CaptureService`・`RecommendationService` が 0 件 |
| Does your game allow users to interact with generative AI components? | No | 生成 AI を呼ぶコードが無い |
| Does your game allow users to share media content (videos, images, text, audio, 3D models) from their gameplay that other users can see? | No | 共有の機能が無い |
| Does your game contain content feeds with continuous loading or audio/video that plays automatically? | No | 流れて読み込む一覧が無い |

## 届ける相手ごとの区分

区分は中身で決まり、届ける相手では変わらない。
届ける相手で変わるのは、要る区分と、質問票をどこまで答えるかだ。

| 届ける相手 | 要る区分 | 質問票 | 見込み Mild の時 | Moderate と判定された時 |
|---|---|---|---|---|
| 16 歳以上だけ | どれでも（Restricted 以外） | 最初の 1 問だけでよい（Content May Vary） | 届く | 届く |
| 9 歳以上（Select まで） | Minimal・Mild・Moderate | 全部 | 届く | 届く |
| 全年齢（Kids まで） | Minimal・Mild | 全部 | 届く | 届かない（Select まで） |

どれを選んでも、公開直後は 16 歳以上にだけ届く（評価の段階。#434）。
日本は IARC の国別の機関が無い地域で、IARC の共通の区分が出る（案内ページの表）。

## 区分を一段下げるなら

変えるかは決めない。本人が #434 で決める時の材料として書く。

### Moderate と判定された時に Mild へ戻すには

- 倒れた体をすぐ消す（`CorpseLifetime` を 0 に近づけるか、煙で消す見た目、`src/shared/Config.luau:6919`・`:7207`）
- 勝った時に首領の体を残す演出をやめる（`src/server/Services/JoninKotaiService.luau:3698`）
- 「戦死」を「倒れた」などに変える（`src/shared/MojiHyoHud.luau:49`）
- 世界の種類の答えを Fantastical にそろえる（忍術・幻術の場面を先に見せる）

一番効くのは倒れた体の扱い（公式の Mild の例が「体力 0 で消える」のため）。

### Mild から Minimal へ下げるには

Minimal は「時々の軽い暴力」までなので、数百体を倒す無双の遊びそのものと合わない。
ゲームの形を変えない限り、Minimal にはならない見込み。

### IARC の側を軽くするには

- 「Damn」を舌打ち（「Tch」など）に変えて、言葉の問いを「無い」にする（`src/shared/MojiHyoSerifu.luau:131`）
- 日本語の「くそっ」も合わせて変える（`src/shared/Serifu.luau:312`・`:320`）

ヘルプの区分の説明では、軽い言葉は Minimal から Moderate の決め手に入っていない。
変えて効くのは IARC の国別の区分の側の見込み（hyp）。

## 送る前に本人が確かめること

- 戦闘の頻度と既存の「たまにある」の差。文字チャット・ボイスチャットの公開時の設定も照合する
- プライベートサーバーを有効にするか（#147）。2026-12-12 時点の Creator Hub 詳細設定は無料プレイ、プライベートサーバーは無効
- プレースにある地図の小物と紋の画像に、酒・賭け事の道具・卍が無いこと
- Preview で出た区分が、この文書の見込み（Mild）と合うか
- 伊賀4 が出来た後に、暴力・恐怖・犯罪の問いを見直す
