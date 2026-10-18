# 用語の対訳表

画面に出る用語（`CONTEXT.md`）の英訳案をまとめた。
訳が決まらない用語は候補を2つまで並べ、状態を未確定用語にした。
画面ごとの表の英訳案は、1つ目の候補で書いている。
識別子は ADR 0005 のローマ字で、表示名とは別物である。
状態の意味は [README](README.md) にある。

## 決めるときの注意

| 注意 | 中身 |
|---|---|
| 首領とリーダー | 首領の訳に Leader を使うと、リーダー（挑むステージを選ぶプレイヤー）と区別できない |
| 兵力と兵数 | 兵力（再出撃の残り回数）と兵数（部隊の下忍の数）は別の語にする（ADR 0005） |
| 奥義・極意・熟練度 | Secret Art と Mastery は、どれか1つの用語にだけ使う（極意の訳案は Pinnacle） |
| `CONTEXT.md` の Avoid | 日本語の用語と識別子の決まりで、英語の画面で同じ英語を避けるかは用語ごとに決める |
| 大文字と小文字 | 見出しとボタンは語の頭を大文字、文の中の用語は小文字（ローマ字の用語は大文字） |
| 長さ | HUD の枠とタッチのボタンは狭く、短い候補ほど収まる |

## 世界観

| 用語 | 識別子 | 英訳案 | 状態 | 備考 |
|---|---|---|---|---|
| クラン | `Clan` | Clan | 訳案 | 4つの名前は [names.md](names.md)（未照合） |

## 戦場

| 用語 | 識別子 | 英訳案 | 状態 | 備考 |
|---|---|---|---|---|
| 軍 | `Gun` | forces（味方軍 allied forces、敵軍 enemy forces） | 訳案 | 士気のゲージは Allied Morale と Enemy Morale、勝敗の理由は味方軍を our、敵軍を enemy と書いた |
| 首領 | `Shuryo` | Commander / Warlord | 未確定用語 | Leader はリーダーと重なる |
| 上忍 | `Jonin` | Jonin / Officer | 未確定用語 | Officer は `CONTEXT.md` の Avoid にある |
| 下忍 | `Genin` | Genin / Grunt | 未確定用語 | 今の画面には出ない、Soldier は Avoid にある |
| 部隊 | `Butai` | unit | 訳案 | Squad は Avoid にある |
| 兵数 | `Heisu` | troops | 訳案 | 画面には数だけが出る（伏兵の札） |
| 士気 | `Shiki` | morale | 訳案 | |
| 拠点 | `Kyoten` | base | 訳案 | |
| 本陣 | `Honjin` | main camp | 訳案 | HQ は Avoid にある、ミニマップの字は M |
| 耐久 | `Taikyu` | durability | 訳案 | キャラクターの体力（HP）と分ける |
| 制圧と陥落 | `Seiatsu`・`Kanraku` | capture と fall | 訳案 | |
| 兵站線 | `Heitansen` | supply line | 訳案 | |
| 孤立 | `Koritsu` | isolated | 訳案 | ミニマップの字は I |
| 救援・救援数 | `Kyuen`・`Kyuensu` | rescue・Rescues / relief・Relief KOs | 未確定用語 | 救援数は救援で倒した敵の数 |
| 兵力 | `Heiryoku` | Reserves / Reinforcements | 未確定用語 | Lives は Avoid の残機・ライフに当たる、Reinforcements は戦況の 120px に収まらない（約161px） |

## 戦闘

| 用語 | 識別子 | 英訳案 | 状態 | 備考 |
|---|---|---|---|---|
| 通常攻撃 | `Attack` | Attack | 訳案 | タッチのボタンも Attack |
| チャージ攻撃 | `ChargeKogeki` | Charge Attack | 訳案 | タッチのボタンは Charge |
| ガード | `Guard` | Guard | 訳案 | |
| 奥義 | `Ougi` | Ougi / Secret Art | 未確定用語 | Musou は Avoid にある、Secret Art は HUD の 48px とタッチの 94px に収まらない |
| 撃破・撃破数 | `Gekiha`・`Gekihasu` | KOs / Defeats | 未確定用語 | KO数は Avoid（日本語の用語として）、系統の見出しの「撃破で上がる」も同じ語 |
| 制圧数 | `Seiatsusu` | Captures | 訳案 | |

## 秘計

| 用語 | 識別子 | 英訳案 | 状態 | 備考 |
|---|---|---|---|---|
| 秘計 | `Hikei` | stratagem / Hikei | 未確定用語 | 計略・スキルは Avoid にある |
| 持ち込み | `Mochikomi` | bring（動詞） | 訳案 | 名詞の loadout は今の画面に出ない |
| 武勇 | `Buyu` | Valor / Prowess | 未確定用語 | 系統の名前、剛力（Might）と重ねない |
| 知略 | `Chiryaku` | Cunning / Strategy | 未確定用語 | 系統の名前、Strategy は stratagem と紛れやすい |
| 堅牢 | `Kenro` | Fortitude / Bulwark | 未確定用語 | 系統の名前、Defense は能力値の防御と重なる |
| 熟練度 | `Jukurendo` | Mastery / Proficiency | 未確定用語 | Proficiency は系統の見出しの右（約238px）で切れやすい |
| 強化の秘計 | `KyokaHikei` | buff stratagem / enhancement stratagem | 未確定用語 | バフは Avoid（日本語の用語として）、大喝の説明だけに出る |
| 動揺 | `Doyo` | Shaken | 訳案 | 大喝の説明と頭上の札 |

## 進行

| 用語 | 識別子 | 英訳案 | 状態 | 備考 |
|---|---|---|---|---|
| ストーリー | `Story` | Story | 訳案 | |
| ステージ | `Stage` | Stage | 訳案 | 第1ステージは Stage 1 |
| 出撃 | `Shutsugeki` | Deploy / Sortie | 未確定用語 | 出陣・開始は Avoid にある |
| 勝敗 | `Shohai` | Victory と Defeat | 訳案 | リザルトの見出し |
| 試験用ステージ | `Test` | Test Stage | 訳案 | テストステージは Avoid（日本語の用語として） |
| 開放 | なし | unlock（未開放は Locked） | 訳案 | |

## 成長

| 用語 | 識別子 | 英訳案 | 状態 | 備考 |
|---|---|---|---|---|
| 特技 | `Tokugi` | skill / talent | 未確定用語 | スキルは Avoid（日本語の用語として）、秘計の訳と重ねない |
| 特技ツリー | `Tokugi` の `Trees` | Skill Tree / Talent Tree | 未確定用語 | 特技の訳に合わせる |
| 巻物 | `Makimono` | scroll | 訳案 | 数は Scrolls 3 の形 |
| 前提 | `Zentei` | prerequisite（札の前提の文は Requires） | 訳案 | |

## 協力プレイ

| 用語 | 識別子 | 英訳案 | 状態 | 備考 |
|---|---|---|---|---|
| パーティー | `Party` | party | 訳案 | |
| リーダー | `Leader` | Leader | 訳案 | 首領と別の語 |
