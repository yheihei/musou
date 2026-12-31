# 甲賀第3ステージ「望まぬ進軍」の配置図

甲賀3（`Koga3`）の骨組み（#694）の設計。決まったことは親 Issue #690 の本文が正。
遊びの核は「入って、焼いて、追いつかれる前に討つ」。外の陣を落とし、水路から 1 人で忍び込んで門を内から開け、城に火をかけ、本丸の令を倒す。本丸の門が開いた頃から、落とした拠点が南から順に取り返される。

まだ実装は無い。この文書は、定義をそのまま写せる形で先に書いた表。行番号は 7ad3ee37（#691・#702 が入る前）のもので、関数名を添える。数値はどれも仮で、本人が遊んで決める。

## 今の持ち方（作る場所）

- ステージの定義は `src/shared/Stages.luau` の `Koga3`。甲賀1・2 と同じ試験用（`shiken`・`shikenSentaku`）。本編入りは甲賀1〜4 をまとめて（#593）
- 構成と位置は `src/shared/Haichi.luau` の `Koga3`（位置は `shikenMejirushi`。`kariKukaku = true` で、プレースに区画が無い間は灰箱が立つ）
- 火をつける所は `src/shared/HiTsuke.luau` の `Koga3`（#702）
- 段の表は `src/shared/Dankai.luau` の `Koga3`、目標の文は `DankaiKoga3…`（`Serifu.luau` と `MojiHyoHud.luau`）
- 値は `src/shared/Config.luau` の末尾に甲賀3 のまとまりを足す
- 味方軍は甲賀（首領は岩爺）、敵軍は伊賀（首領は令）で名を伏せない。操作キャラクターは甲賀の 4 人
- 区画は 800 × 2000。プレースの区画と景色は #695

## 図

北（上）が敵の本陣、南が甲賀。位置は区画の中心から（x は東、z は南が +）。

```text
z  -370 │            [七の砦] 令                                │  (-120, -370)
z  -290 │                │──────── [六の砦]                     │  (100, -290)
z  -200 │══════ 抜け道の門 ════════ 三の門 ═════════════════════│  x -110・100（5 段が済むと 2 つとも）
z  -100 │            [八の砦] 金鬼     └────────── [五の砦]     │  (-100, -100)・(230, -100)
z     0 │══════ 八の砦への門 ═══════════════════════ 二の門 ════│  x -120・230（4 段が済むと）
z    70 │        ▲西の物見櫓                          東の長屋▲ │
z   100 │ [三の砦] ──────── [中の砦] ──────── [四の砦]          │  x -230・0・230
z   186 │   紫苑              結  ▲二重櫓       餡音            │
z   350 │ [西の番所] ───── [一の砦] ───── [東の番所]            │  x -230・0・230
z   440 │══ 西の門 ══ 水路 ══ 一の門 ═══════════ 東の門 ════════│  x -230・-115・0・230
z   620 │ [西の林]         [前の陣]         [東の野]            │  x -240・0・240
z   770 │                 出撃地点                              │
z   800 │               [甲賀の本陣] 岩爺                       │  (0, 800)
```

▲ は火をつける所。門の線は壁で、口のほかは通れない。

## 拠点（`kyoten`）

| ID | 名前 | 開始時 | 位置 (x, z) | 大きさ | 耐久 | 役 |
|---|---|---|---|---|---|---|
| `KogaJin` | 甲賀の本陣 | 味方（`honjin`） | 0, 800 | 100 | ふだん | 出撃地点。取り返されない |
| `NishiBayashi` | 西の林 | 敵 | -240, 620 | 90 | 80 | 1 段。取り返し 1 番目 |
| `MaeJin` | 前の陣 | 敵 | 0, 640 | 90 | 80 | 1 段。取り返し 3 番目 |
| `HigashiNo` | 東の野 | 敵 | 240, 620 | 90 | 80 | 1 段。取り返し 2 番目 |
| `NishiBan` | 西の番所 | 敵 | -230, 372 | 80 | 40 | 2 段。落とすと西の門。取り返し 4 番目 |
| `Toride1` | 一の砦 | 敵 | 0, 350 | 90 | 80 | 2 段。落とすと一の門。取り返し 6 番目 |
| `HigashiBan` | 東の番所 | 敵 | 230, 372 | 80 | 40 | 2 段。落とすと東の門。取り返し 5 番目 |
| `Toride3` | 三の砦 | 敵 | -230, 100 | 90 | 80 | 3 段。紫苑 |
| `NakaToride` | 中の砦 | 敵 | 0, 100 | 100 | 80（味方の物の間は 160） | 3 段。結。その後は岩爺がいて、6 段の再出撃の場所 |
| `Toride4` | 四の砦 | 敵 | 230, 100 | 90 | 80 | 3 段。餡音 |
| `Toride8` | 八の砦 | 敵 | -100, -100 | 90 | 80 | 5 段（西の道）。始めは金鬼 |
| `Toride5` | 五の砦 | 敵 | 230, -100 | 90 | 80 | 5 段（東の道） |
| `Toride6` | 六の砦 | 敵 | 100, -290 | 90 | 80 | 東の道の先 |
| `Toride7` | 七の砦 | 敵（`honjin`） | -120, -370 | 100 | 160 | 令 |

- どの拠点も孤立として扱わない（ステージの欄 `koritsuNashi = true`）。南を取り返された後も弱くならない
- 耐久は `Config.Kyoten.StageTaikyu.Koga3`。敵は `ById = { NishiBan = 40, HigashiBan = 40, Toride7 = 160 }`、味方は `ById = { NakaToride = 160 }`。`Kyoten` と `Honjin` は全体の値を読む
- 出撃地点は (-18・-6・6・18, 770)、`facing = 0`

退避地点（`taihiChiten`。どれも `facing = 0`）

| ID | 拠点 | 位置 (x, z) |
|---|---|---|
| `T1`・`T2`・`T3` | `KogaJin` | 0, 770 / -30, 780 / 30, 780 |
| `T4`・`T5`・`T6` | `NakaToride` | 0, 135 / -30, 135 / 30, 135 |

## つながり（`tsunagari`。18 本。`heitanTsunagari` は無し）

| A | B | 経由点（`keiyuten`） | くぐる門 |
|---|---|---|---|
| `KogaJin` | `NishiBayashi`・`MaeJin`・`HigashiNo` | | |
| `NishiBayashi` | `NishiBan` | (-230, 468) | `NishiMon` |
| `MaeJin` | `Toride1` | | `IchiMon` |
| `HigashiNo` | `HigashiBan` | (230, 468) | `HigashiMon` |
| `NishiBan` | `Toride1` | | |
| `Toride1` | `HigashiBan` | | |
| `NishiBan` | `Toride3` | | |
| `Toride1` | `NakaToride` | | |
| `HigashiBan` | `Toride4` | | |
| `Toride3` | `NakaToride` | | |
| `NakaToride` | `Toride4` | | |
| `NakaToride` | `Toride8` | (-120, 28)(-120, -28) | `HachiMon` |
| `Toride4` | `Toride5` | | `NiMon` |
| `Toride8` | `Toride7` | (-110, -172)(-110, -228) | `NukeMon` |
| `Toride5` | `Toride6` | (230, -172)(100, -172) | `SanMon` |
| `Toride6` | `Toride7` | | |

- 伊賀2 の兵站だけのつながり 2 本（一→八、三→八）は入れない
- 五の砦と八の砦を結ぶ道は #690 の道に無いので入れていない

## 門（`mon`）

どれも `aki = false`。水路のほかは `haba = 40`・`tojiTomeru = { "Mikatagun", "Tekigun" }`。

| ID | 位置 (x, z) | `kyotenA`・`kyotenB` | 開く時 | 書く欄 |
|---|---|---|---|---|
| `SuiroMon` 水路の口 | -115, 440 | `MaeJin`・`NishiBan` | 1 段の効果 | `haba = 14`・`playerDake = true`（足りない欄 1） |
| `NishiMon` 西の門 | -230, 440 | `NishiBayashi`・`NishiBan` | 西の番所を取った時 | `akuKyoten = "NishiBan"`（#691） |
| `IchiMon` 一の門 | 0, 440 | `MaeJin`・`Toride1` | 一の砦を取った時 | `akuKyoten = "Toride1"` |
| `HigashiMon` 東の門 | 230, 440 | `HigashiNo`・`HigashiBan` | 東の番所を取った時 | `akuKyoten = "HigashiBan"` |
| `HachiMon` 八の砦への門 | -120, 0 | `NakaToride`・`Toride8` | 4 段の効果 | |
| `NiMon` 二の門 | 230, 0 | `Toride4`・`Toride5` | 4 段の効果 | |
| `NukeMon` 抜け道の門 | -110, -200 | `Toride8`・`Toride7` | 5 段の効果 | |
| `SanMon` 三の門 | 100, -200 | `Toride5`・`Toride6` | 5 段の効果 | |

## 部隊（`butai`）

`gun` は表の見出しのとおり。兵は 1 人出撃の表の値（`Config.Butai.Heisu.Koga3`）で、敵軍は 1.5 倍（`HeisuBairitsu.Koga3 = { Tekigun = 1.5 }`）。敵の予備兵は 5 倍（`Config.Gundan.YobiheiRateStage.Koga3 = { Tekigun = 5 }`。甲賀1 と同じ）。

味方軍

| ID | 将 `jonin` | 方針 | 拠点 | 兵 | ほかの欄 |
|---|---|---|---|---|---|
| `MikataHonjin` | ― | `Boei` | `KogaJin` | 48 | |
| `MikataOto` | `KariOtoKo` | `Koryaku` | `KogaJin` | 36 | `sensen = { HigashiNo, HigashiBan, Toride4, Toride5, Toride6, Toride7 }`、`sensenMon = { HigashiBan = "HigashiMon" }` |
| `MikataUka` | `KariUkaKo` | `Koryaku` | `KogaJin` | 36 | `sensen = { NishiBayashi, NishiBan, Toride3, Toride8, Toride7 }`、`sensenMon = { NishiBan = "NishiMon" }` |
| `MikataKonga` | `KariKongaKo` | `Koryaku` | `KogaJin` | 36 | `sensen = { MaeJin, Toride1, NakaToride }`、`sensenMon = { Toride1 = "IchiMon" }` |

敵軍

| ID | 将 `jonin` | 方針 | 拠点 | 兵 | `saikiSaki` | ほかの欄 |
|---|---|---|---|---|---|---|
| `TekiNishiBayashi` | `KariIgaNishi` | `Boei` | `NishiBayashi` | 20 | `NishiBayashi, Toride3, Toride7` | |
| `TekiMaeJin` | `KariIgaMae` | `Boei` | `MaeJin` | 20 | `MaeJin, NakaToride, Toride7` | |
| `TekiHigashiNo` | `KariIgaHigashi` | `Boei` | `HigashiNo` | 20 | `HigashiNo, Toride4, Toride7` | |
| `TekiNishiBan`・`TekiHigashiBan` | ― | `Boei` | `NishiBan`・`HigashiBan` | 各 12 | | 1 人で落とす所なので少ない |
| `TekiToride1` | `KariIgaOte` | `Boei` | `Toride1` | 30 | `Toride1, NakaToride, Toride7` | |
| `TekiShion` | `KariShionIga` | `Boei` | `Toride3` | 45 | `Toride3, Toride8, Toride7` | |
| `TekiYui` | `KariYuiIga` | `Boei` | `NakaToride` | 45 | `NakaToride, Toride5, Toride7` | 2 番目が五の砦なのは下の「再起した将の動き」 |
| `TekiAnne` | `KariAnneIga` | `Boei` | `Toride4` | 45 | `Toride4, Toride5, Toride7` | |
| `TekiToride8` | ― | `Boei` | `Toride8` | 20 | | 金鬼が出た後の守り |
| `TekiKanaOni` | `KariKanaOniIga` | `Koryaku` | `Toride8` | 45 | `Toride8, Toride7` | `mochiba = true`・`mochibaKyoten = true` |
| `TekiToride5` | `KariIgaGo` | `Boei` | `Toride5` | 30 | `Toride5, Toride7` | |
| `TekiToride6` | `KariIgaRoku` | `Boei` | `Toride6` | 30 | `Toride6, Toride7` | |
| `TekiHonjin` | ― | `Boei` | `Toride7` | 60 | | |
| `TekiHi1` | `KariIgaHi1` | `Boei` | `Toride8` | 20 | `Toride8, Toride7` | `machi`・`mochiba`・`deruZure = { x = -40, z = 176 }` → (-140, 76) |
| `TekiHi2` | `KariIgaHi2` | `Boei` | `Toride5` | 20 | `Toride8, Toride7` | `machi`・`mochiba`・`deruZure = { x = -193, z = 296 }` → (37, 196) |
| `TekiHi3` | `KariIgaHi3` | `Boei` | `Toride5` | 20 | `Toride5, Toride7` | `machi`・`mochiba`・`deruZure = { x = 60, z = 196 }` → (290, 96) |
| `TekiHayate1`〜`6` | `KariHayateTai1`〜`6` | `Boei` | 順に `NishiBayashi`・`HigashiNo`・`MaeJin`・`NishiBan`・`HigashiBan`・`Toride1` | 各 30 | 自分の拠点だけ | `machi` |

- 将なしの守備を置くのは番所・八の砦・七の砦だけ。ほかの砦は将の隊が、その砦の補充を受ける（`Haichi.shozokuButaiOf`。同じ拠点で始めの `Boei` で、`machi` でない部隊）
- 外の陣の 3 人の再起先に番所を入れない。番所で戻ると、1 人で落とす 2 段が重くなる
- 書かない欄: `saikiNashi`・`saikiKaisu`（令のほかは全員が兵の続く限り戻る）、`yusen`（開始時に自分の軍の拠点は `Haichi.validate` 3249〜3263 が受け付けない）、`mochikomi`（書かなければ令は秘計も鬼神化も使わない）
- 金鬼は `Koryaku` のまま動き出すと、道のりが一番近い味方軍の拠点（中の砦）へ攻める
- `TekiHi2` の引く先が五の砦なのは、八の砦へまっすぐ引くと岩爺のいる中の砦を通るから

## 火をつける所（`HiTsuke.definitions.Koga3`。#702）

| `id` | `name` | 篝火 (x, z) | 焼ける範囲 `yake` | 建物（#690） |
|---|---|---|---|---|
| `HiNishi` | 西の物見櫓 | -152, 72 | 中心 (-150, 74)、60 × 60 | (-167, 65) |
| `HiNaka` | 二重櫓 | 37, 184 | 中心 (37, 186)、60 × 60 | (37, 167) |
| `HiHigashi` | 東の長屋 | 290, 84 | 中心 (290, 86)、60 × 60 | (290, 68) |

篝火の位置は建物の脇の仮の置き場。城の部品との重なりは #695 で見る。隊はどれも焼ける範囲の中に出る。

## 段（`Dankai.luau`。`shori = "TekigunShuryoGekiha"`）

| 段 | ID | 目標の文 | 済む条件 `joken` | 効果 `koka`（この順に書く） |
|---|---|---|---|---|
| 1 | `SotoJin` | 城の外の陣を落とせ！ | `Seiatsu { NishiBayashi, MaeJin, HigashiNo }` | `MonAkeru SuiroMon`、`ShuryoIdo Mikatagun → MaeJin` |
| 2 | `Shinobi` | 忍び込んで、三つの門を開けろ！ | `Seiatsu { NishiBan, Toride1, HigashiBan }` | `ShuryoIdo Mikatagun → Toride1`（門は `akuKyoten` が開ける） |
| 3 | `Sannomaru` | 三つの砦を落とせ！ | `Seiatsu { Toride3, NakaToride, Toride4 }` | `ShuryoIdo Mikatagun → NakaToride`、`Shutsugen { TekiHi1, TekiHi2, TekiHi3 }` |
| 4 | `Kakei` | 城に火をかけろ！ | `HiTsuke { HiNishi, HiNaka, HiHigashi }` | `MonAkeru HachiMon`、`MonAkeru NiMon`、`Ugokidasu { TekiKanaOni }`、`TaiIdo { MikataKonga } → NakaToride` |
| 5 | `Ninomaru` | 奥の門を開け！ | `Seiatsu { Toride8, Toride5 }`・`kazu = 1` | `MonAkeru NukeMon`、`MonAkeru SanMon`、`TaiIdo { MikataOto, MikataUka } → Toride7`、下の取り返し 1〜3 |
| 6a | `Honmaru` | 本丸へ攻め込め！ | `Totatsu Toride7` | `Ugokidasu { TekiHi1, TekiHi2, TekiHi3 }`、下の取り返し 4〜6 |
| 6b | `Rei` | 令を倒せ！ | `JoninGekiha KariReiIga` | （勝ち） |

- 6a と 6b には `saishutsugeki = "NakaToride"` と `mamoruKyoten = { "KogaJin" }` を両方書く（段の欄は、その段の番の間だけ効く）
- 門を 2 つ開ける段は `MonAkeru` を 2 行に分ける（`mon` は 1 つ）
- 4 段でコンガを中の砦に残す。戦線のままだと、取り返された南へ戻る
- 5 段の `TaiIdo` は、取り返しより先に効かせる。於兎・宇迦が南へ引き返さない
- 火をつける所の生き残りを引かせるのは 6a 段。拠点の外の部隊はまっすぐ引くので（`Hoshin.luau` の `sourcesOf` 958〜）、4 段で動かすと `TekiHi2`・`TekiHi3` の体が z 0 の壁に掛かる。出撃メンバーが離れて個体が消えた後なら、データだけが動く

取り返し。同じ `okure` で、効果 `Seiatsu`（`gun = "Tekigun"`・`joninNokosu = true`）の次に `Shutsugen` を書く

| 番 | 段が済んでからの秒 `okure` | 拠点 | 出る隊 |
|---|---|---|---|
| 1 | 5 段の 12 | `NishiBayashi` | `TekiHayate1` |
| 2 | 5 段の 20 | `HigashiNo` | `TekiHayate2` |
| 3 | 5 段の 28 | `MaeJin` | `TekiHayate3` |
| 4 | 6a 段の 26 | `NishiBan` | `TekiHayate4` |
| 5 | 6a 段の 34 | `HigashiBan` | `TekiHayate5` |
| 6 | 6a 段の 42 | `Toride1` | `TekiHayate6` |

- 12 は、コンガとハヤテの 2 行が出終わる秒（2 本目を 5.5 秒に出し、約 11 秒で消える見込み。#698 で合わせる）
- 26 は、5 段の後に最短で駆けても外の陣 3 つが先に戻る秒。抜け道の門の前から七の砦に着く所（中心から 30）まで約 150 で、一番速い疾走 40.5 で 3.7 秒。3.7 + 26 は 28 より後

### 令を先に倒した時、七の砦を先に落とした時

- 撃破の印は段の番に関わらず残る（`Dankai.okiru`）。令を七の砦の外で倒しても、誰かが七の砦に着いた時に 6a・6b が続けて済んで勝つ
- 段のあるステージでは、首領の撃破と本陣の制圧だけでは勝たない（`Shohai.kachiNozoku` 90、`ShohaiService` の `judge` 47〜）。七の砦が令より先に落ちても 6a・6b が続く

段の進みは、`Dankai.susumu` にこの表を渡して確かめた（西の道・東の道・令を 2 段か 5 段の後に先に倒す・七の砦を先に落とす、のどれも最後の段が済む）。勝敗の側は読んだだけ。

## 再起した将の動き

`Hoshin.decide` に、上の表と、閉じた門・取った拠点の組を渡して出した答え（部隊の判断だけ。個体と `HoshinService` の通しは見ていない）。

| 時 | 隊 | 向かう先 |
|---|---|---|
| 2 段。門が全部閉じている | 於兎・宇迦・コンガ | 東の野・西の林・前の陣で待つ |
| 2 段。西の門だけ開いた | 宇迦 | 三の砦へ攻める。於兎とコンガは自分の門の外で待つ（`sensenMon` が無いと、コンガは本陣まで戻って西の門へ回り込む） |
| 3 段。一の砦の将が中の砦で再起 | `TekiToride1` | 一の砦を取り返しに来る |
| 4 段。z 0 の門が閉じている | 八・五の砦で再起した将 | その砦に残る |
| 5 段。z 0 の門が開いた | 金鬼 | 中の砦 |
| 〃 | 紫苑（八の砦） | 八の砦に残る（三の砦は中の砦の先なのでたどれない） |
| 〃 | 餡音（五の砦） | 四の砦を取り返しに来る |
| 〃 | 結（五の砦） | 五の砦に残る。四の砦が取り返されたら、そこを通って中の砦へ来る。八の砦で再起させると、金鬼と 2 人で中の砦へ来る |
| 5 段の後。八の砦を取った | 宇迦・於兎 | 宇迦は抜け道の門から七の砦へ。四の砦にいる於兎は、五の砦を通り抜けて七の砦へ |
| 5 段の後。五の砦を取った | 宇迦・於兎 | 三の砦にいる宇迦は、中・八の砦を通り抜けて七の砦へ。於兎は六の砦を通り抜けて七の砦へ |
| 〃 | 結（七の砦） | 八の砦を通って中の砦へ来る |
| 南の 6 つを取り返された後 | 於兎・宇迦・コンガ | 七の砦・七の砦・中の砦のまま。南へ引き返さない |
| 〃 | ハヤテ隊 6 つ | 自分の拠点に残る。中の砦へ来ない |

戻れる回数（`Gundan.gekiha` を続けて呼んだ数。率いる隊が全滅していた時の、一番少ない数）: 兵 20 の将は 1 回、30 の将は 2 回、45 の将は 3 回。令のほかは全員が 1 回は戻る。

- 再起先は、自分の砦が落ちていれば次の砦、そこも落ちていれば七の砦。七の砦へ戻った名の無い将は、担当の拠点へたどれないので、そこにとどまって令と一緒に戦う
- 再起した将は 1 人で戻り、予備兵からの増援の隊が後から合流する（`Gundan.saiki` 2086〜）

## 人物の ID（`Characters.luau`）

どれも `clan = "Iga"`・`playable = false`・`kari = true`。体は `Stages.Koga3.karada` に書く。

| ID | 表示・頭文字 | 作り | `karada` |
|---|---|---|---|
| `KariReiIga` | 令・令 | `honnin = "KariRei"`、`buki = "Ninjato"`・`teBuki = "Aikuchi"` | `Rei` |
| `KariYuiIga` | 結・結 | `honnin = "KariYui"`、`Ninjato`・`teBuki = "Sensu"` | `Yui` |
| `KariAnneIga` | 餡音・餡 | `honnin = "KariAnne"`、`Ninjato`・`teBuki = "Dango"` | `Anne` |
| `KariShionIga` | 紫苑・紫 | `honnin = "KariShion"`、`Ninjato`・`teBuki`・`hidariBuki` とも `Kagizume` | `Shion` |
| `KariKanaOniIga` | 金鬼・金 | `honnin = "KanaOni"`、`buki = "Gyuto"`（型は #703） | `KanaOni` |
| `KariIgaNishi`・`KariIgaMae`・`KariIgaHigashi` | 西林頭・林、前陣頭・前、東野頭・野 | 名の無い上忍（`yaku = true`・`Ninjato`） | 書かない |
| `KariIgaOte`・`KariIgaGo`・`KariIgaRoku` | 大手頭・大、五砦頭・五、六砦頭・六 | 〃 | 〃 |
| `KariIgaHi1`・`2`・`3` | 櫓番頭・櫓、二重番頭・重、長屋番頭・長 | 〃 | 〃 |
| `KariHayateTai1`〜`6` | どれもハヤテ隊・疾 | 〃。`2`〜`6` は `honnin = "KariHayateTai1"` | 〃 |

- 味方は甲賀1・2 の ID をそのまま使う。`karada` は `KariGanziKo = "Ganzi"`・`KariOtoKo = "KariOto"`・`KariUkaKo = "KariUka"`・`KariKongaKo = "Konga"`
- 名の無い上忍の体は、`Config.Appearance` の `KariKaradaClan`（18874〜18882）に `Iga = "GeninIga"` を足すと伊賀の下忍の型紙になる（`JoninKarada.kariKaradaOf` 38〜45）。行が無いと風魔の下忍の体になる
- 令・結・餡音・紫苑の型は `Config.Kata.MikataKojin` にある。`Kojin` ではない。末尾で `MikataKojin.KariReiIga = MikataKojin.KariRei` の形で同じ表を指し、`Kari.Yaku` も同じ形で写す。`Kari.Stage.Koga3 = true`
- `Config.Stats.HitoHayasaOnaji`（5053〜）に 4 行（`KariReiIga = "KariRei"` ほか）を足す

ステージの定義の、ほかの欄: `displayName = "望まぬ進軍"`、`shoriRiyu = "Result.Reason.Koga3"`、`clan = "Koga"`、`order = 0`、`next = nil`、`tekigun = "Iga"`、`shuryo = { mikatagun = "KariGanziKo", tekigun = "KariReiIga" }`、`npcs` は首領のほかの 22 人、`kukaku = "Koga3"`、`eventScenes = {}`（#699 が足す）、`koritsuNashi`・`kyotenBan`・`gundan` は `true`。`tekigunFuseru`・`tekiSaikiNashi`・`rengo`・`michiShoheki` は書かない。

## 水路の口を今の `mon` で書けるか

書けない。

- 門は拠点のつながりを 1 つ要る（`Haichi.validate` の「構成に無い」2936）
- 同じ線に並ぶ門は、同じつながりを使えない（2995 付近）。前の陣―一の砦は一の門、西の林―西の番所は西の門が使う
- 前の陣―西の番所のつながりを新しく足すと、味方の隊・敵の隊・兵站線がそこを通る（方針も兵站もつながりの表を読む）
- 開いた扉は `CanCollide = false` になるだけなので（`MonService` の `nuru` 187〜）、両軍の体も通る

足す欄は、門 `MonIchi` の `playerDake: boolean?`（プレイヤーだけが通れる口）。

- `Haichi.validate`（門の検査 2930〜3016）
  - 書いた門は「つながりが構成に無い」を見ない。逆に、両端の拠点の間につながりがあれば誤り
  - 両端の拠点は実在すること。壁の両側に分かれる検査と、口が区画に収まる・拠点に掛からない・隣の口と重ならない検査はそのまま使う（両端の拠点は、門扉の表と裏 `Mon.mukiOf` 163 を決めるためだけに要る）
  - `tojiTomeru` と `akuKyoten` は書けない。`kabeHani` の「つながりの道が口をくぐる」と、同じつながりを 2 つの門が使う検査は、この門では見ない
- `MonService`
  - 兵站線を止めない。`tojiTomeru` を書かないので開始時は止めず（318〜）、後から閉じた時の `tomeru`（307〜）も、つながりが無ければ `HeitansenService.block`（327〜）が `false` を返す
  - `tojitaOf`（527）に入れない。総攻撃の隊が門を開ける処理（`HoshinService` 1718）と、将が門を跳び越える処理（`IkikiTobi`）が数えないようにする
  - 開いた後も、両軍の個体の体を止める見えない板を口に置く。`CollisionGroups.luau` に個体だけを止めるグループ（例 `SHOGAI_KOTAI`）を足し、`ENEMY` と `MIKATAGUN` とだけぶつける。今ある `SHOGAI_PLAYER` の逆
- 触らなくてよい所: `MichiShohekiService` は伊賀1〜3 だけ、`TojiKidoService` はプレイヤーだけを止める物。門の並びを読む `TsuijuService` 509・`OiteMugenService` 310 は「閉じた壁」として読むので、水路の壁もそのままでよい
- 開けるのは 1 段の `MonAkeru SuiroMon`。閉じる効果は無いので、開いたら出撃の終わりまで開いている
- 省いた時に動きが変わらないように、足す分岐は全部 `if mon.playerDake then` の中に入れる

城の中で倒れた人がまた戻れるか: 2 段に `saishutsugeki` を書かないので、番所を 1 つも取っていない間は、兵站のつながった外の拠点から出て（`Saishutsugeki.ikisaki` 586〜）、開いたままの水路へ歩いて戻る。番所を取ると門が開いて兵站もつながり、そこも候補に入る。1 人の出撃では、倒れたら負けなので関わらない。

## 足りない欄

| 番 | 欄 | 要る度合い | 理由と、足す所 |
|---|---|---|---|
| 1 | 門の `playerDake` | 必須 | 上の節 |
| 2 | 部隊の `machi` と `mochiba` を両方書けるようにする | 要る | 火をつける所の隊は、3 段の後に出て、火のそばにとどまる。`Haichi.validate` 3341〜3346 が両方書くのを断る。断る行を外すだけでよい見込み（`HoshinService.onStarted` 2425〜は `machi` の部隊にも持ち場を入れる）。`machi` だけにすると、出た途端に担当の砦へまっすぐ歩き出し、閉じた門の壁に掛かる |
| 2b | `machi` と `mochiba` を両方書いた軍団は、将が再起したら動き出す | 2 と一緒に | 再起して作り直した隊も同じ表を引く（`HoshinService.inheritHoshin` 472）ので、八・五の砦で戻った隊が、閉じた門の壁を越えて火のそばへ戻ろうとする。`GundanService.stepSaiki` 950〜 で、再起の後に `HoshinService.ugokidasu(gundan.id)` を呼ぶ。両方書いた部隊は今どのステージにも無いので、ほかは変わらない |
| 3 | 効果 `Seiatsu` の `okure`、門の `akuKyoten`、条件 `HiTsuke` | 必須 | #691・#702 が足す |
| 4 | 同時に乱舞を出す将の数の上限 | 通しで見てから | 下の表 |

2 を足さない時の代案は、火の隊を開始時から `mochiba` で置く形。隣の砦の戦いに寄って先に倒れ、4 段で焼く相手がいなくなる恐れがある。#694 が開始時に置くのを避けたのと同じ理由。

## #694 の項目ごとの判定

「書ける」は今の仕組み（#691・#702 が入った後）で書ける。「欄」は足す欄が要る。「遊ぶ」は遊んで決める。

| 項目 | 判定 | 根拠と注意 |
|---|---|---|
| 段の条件と勝ち | 書ける | 上の「段」。`kazu = 1` は数の欄のある条件で使える |
| 三つの門を内側の拠点で開ける | 書ける | #691 の `akuKyoten` |
| 水路の口 | 欄 | 足りない欄 1 |
| 味方の隊が門の外で待つ | 書ける | `sensenMon`（`HoshinService` の `sensenTojitaOf` 440。先例は伊賀3）。門が開くと戦線の続きで入る |
| 閉じた門で両軍を止める | 書ける | `tojiTomeru`。兵站と方針は `MonService` の `tojiTomeru` 318〜、体は扉の当たりが止める |
| 中の砦 → 八の砦の道 | 書ける | 経由点 2 つで口をまっすぐ抜ける |
| 順に取り返す | 書ける | #691 の `okure`。もう敵の物なら何も起きない |
| 上忍の隊を残す | 書ける | `joninNokosu`（`KyotenService.seiatsuBy` 1435） |
| ハヤテ隊 6 つ | 書ける | `machi` + 効果 `Shutsugen` の `okure`。防衛は担当の拠点の範囲の相手だけを迎え撃つ（`Hoshin.decide` 2033〜。#644） |
| 味方が南へ引き返さない | 書ける | `TaiIdo` は戦線を消して向かわせる（`HoshinService.mukawaseru` 536）。コンガだけは行き先が中の砦 |
| 南と切れても弱くならない | 書ける | `SetsudanMenjo` でなく、ステージの欄 `koritsuNashi`（`HeitanSetsudan.jojiMenjoOf` 638）。段を待たず常に効き、甲賀1・2 と同じ |
| 再出撃は中の砦、本陣は落ちない | 書ける | 段の欄 `saishutsugeki`・`mamoruKyoten`。退避地点は `T4`〜`T6` |
| 岩爺の移動 | 書ける | `ShuryoIdo` 3 回。4 段から先は動かない |
| 令のほかの将が戻る | 書ける | `tekiSaikiNashi` を書かない。撃破のたびに 100 を失う（`GekihaSonmo`）ので予備兵は 5 倍。`saikiSaki` の始めの拠点が自分の軍で安全なら、そこから出る（`Gundan.saikisakiOf`） |
| 火の隊を 3 段の後に出す | 欄 | 足りない欄 2・2b。`saikiNashi` は書かない（令のほかは全員が戻る決まり） |
| 金鬼が中の砦へ攻める | 書ける | `mochiba` + `Ugokidasu`。`yusen` は書けないが要らない |
| 型は同じ表を指す | 書ける | 上の「人物の ID」 |
| 奥義が普段の抽選で出る | 後で | 将の乱舞は `Config.Kata.Hamari`（17793〜）に行のある人物だけが抽選で出す（`JoninKotaiService` の `musouWoEraberu` 3333）。4 人の出会いの ID の行は #696・#697、金鬼は #703 が足す |
| 赤い下忍の体 | 書ける | 敵の下忍はクランによらず赤い型紙（`Karada.TEKI_GENIN` 112）。足す行は無い |
| 旗と紋 | 書ける | 拠点の旗は `Stages.clanOf` から `Kamon.gazoOf` を引く（`KyotenService` 589、`Kamon` 24 に伊賀の行）。城の部品の表は別で、`Iga3Shiro` 252 の紋は敵 = 甲賀に固定なので使い回さない（#695） |
| 地図の色・名札 | 書ける | 色は軍で決まる（`Colors.luau` 13）。クランは見ない。Studio で全部見る |
| 代わりの上忍 | 書ける | 於兎・宇迦を選んだ時の行は甲賀1・2 の ID で引くので、足さなくてよい（`KawariJonin` 48〜54） |
| 令が首領になって強くなる | 遊ぶ | 体力 600 → 1500、攻撃 14 → 20.16、防御 12 → 17.28。`HitoHayasaOnaji` の行を足せば、移動 18.48 と攻撃の速さ 1 は上忍の時と同じ（`Stats.npcBaseOf` 77 で確かめた）。型の予兆は縮まない。強すぎれば `Stages.shuryoTsuyosa = { tekigun = <組> }` に `TsuyosaKumi` の組を 1 つ足す。鬼神化は `mochikomi` を書かないので起きない |
| 本丸に将が集まり乱舞が重なる | 遊ぶ | 数を絞る決まりは無い。乱舞を出すのは `Hamari` に行のある人物だけなので、名の無い将は重ならない。七の砦で再起するのは、西の道では紫苑と金鬼（残りは五の砦に戻る）、東の道では餡音と結。令と合わせて 3 人までの見込みで、金鬼と東の道の結はそこから攻めに出る。両方の砦を落とすと最大 5 人。避けられなければ欄 4 |
| 金鬼が攻めて岩爺が倒れる | 遊ぶ | 支えは、コンガの隊・中の砦の耐久 160・結の再起先を五の砦にすること。それでも倒れるなら、金鬼の行き先を門の手前までにする。`TaiIdo` は拠点にしか向けられないので、その時は新しい欄が要る（八の砦から動かさないだけなら、`Boei` にして `mochiba` を外せば済む） |
| 番所を 1 人で落とせる兵数 | 遊ぶ | 兵 12（1.5 倍で 18）・将なし・耐久 40。甲賀2 の谷（兵 20・耐久 40）より軽い所から始める。一の砦は将と兵 30 で、一の門が開くまで味方が来ない。重ければ `TekiToride1` の兵を先に減らす |
| 難しさ | 遊ぶ | 本人が決める。操作ループで決めない |

## 文を足す所

| 所 | 足す行 |
|---|---|
| `Serifu.luau`・`MojiHyoHud.luau` | `DankaiKoga3SotoJin`・`Shinobi`・`Sannomaru`・`Kakei`・`Ninomaru`・`Honmaru`・`Rei` の 7 つ。無いと `Dankai.check` が落ちる |
| `MojiHyoNames.luau` | `Stage.Koga3.Name`、`Kyoten.Koga3.<拠点 ID>.Name` 14、`Character.<ID>.Name`・`.Initial` 20 人ぶん |
| `MojiHyoResult.luau` | `Result.Reason.Koga3`「令を退け、伊賀の城を落とした」（仮） |
| 台詞・決着の一言・退く台詞 | #698 |
| `docs/story/README.md` 88 行・`docs/story/iga.md` | 「操作キャラの 4 人は NPC として出さない」に、甲賀3 の金鬼だけ例外（本人 12-31）と足す |
| `docs/story/koga.md` 107 行〜・`docs/story/roster.md` | 甲賀3 の節と行（アウン・呂屯・断・アトザほか）を #690 の筋書きへ書き換える |

目標の文と名前の英語は `docs/i18n` の決まりで #694 が付ける。

## まだ確かめていないこと

- Studio では何も動かしていない。表の検査（`Haichi.validate`・`Dankai.check`・`HiTsuke.check`）は、#691・#702 の写しにこの表と目標の文・名前を差し込み、足りない欄 1・2 の検査だけを仮に直した形で誤りなし
- 水路の見えない板を個体が抜けないか、`machi` と `mochiba` を両方書いた隊が火のそばに立つか、再起した隊が動き出すか
- ハヤテ隊 6 人を同じ人物（`honnin`）にした時の見え方。同じ名札を並べるための書き方で、`honnin` を見るのは追手の枠・代わりの上忍・顔・台詞の組（どれもこの 6 人には効かない見込み）
- 火をつける所の隊が、隣の砦の戦いと、中の砦から再出撃した人（`T4` から `HiNaka` まで約 70）に寄ってこないか
- 将が砦の外で倒れずに残った時の動き（紫苑・結・餡音は、砦が落ちた後もその場で戦う）
