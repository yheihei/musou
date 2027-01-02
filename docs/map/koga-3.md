# 甲賀第3ステージ「望まぬ進軍」の配置図

甲賀3（`Koga3`）の骨組み（#694）の図と表。決まったことは親 Issue #690 の本文が正。
遊びの核は「入って、焼いて、追いつかれる前に討つ」。外の陣を落とし、地下道から 1 人で忍び込んで門を内から 1 つ開け、そこから味方が攻め込み、城に火をかけ、本丸の令を倒す。本丸の門が開いた頃から、落とした拠点が南から順に取り返される。

段・城と景色・敵将の奥義・台詞・2 つのムービーまで入っている（2026-12-31）。出撃できるのは Studio でだけ。数値はどれも仮で、本人が遊んで決める。

## 今の持ち方

- ステージの定義は `src/shared/Stages.luau` の `Koga3`。甲賀1・2 と同じ試験用（`shiken`・`shikenSentaku`）。本編入りは甲賀1〜4 をまとめて（#593）
- 構成と位置は `src/shared/Haichi.luau` の `Koga3`（位置は `shikenMejirushi`。プレースに区画 `Workspace.Stages.Koga3` が無い間は、`kariKukaku` の (0, -21800) を中心に灰箱が立つ。z -22800〜-20800 で、甲賀2 の区画の北）。灰箱には地下道の穴が無いので、2 段から先へは歩いて進めない。灰箱で先を見る時は、窓口の `SetMon NishiMon true` などで門を開ける
- 火をつける所は `src/shared/HiTsuke.luau` の `Koga3`（#702）
- 段の表は `src/shared/Dankai.luau` の `Koga3`、目標の文は `DankaiKoga3…`（`Serifu.luau` と `MojiHyoHud.luau`）
- 始まりのシーンは `src/shared/EventScenes.luau` の `Koga3Start`（#701）。場所は甲賀の本陣の南の道（z 815〜890）で、カメラと役者の目印は `Haichi.luau` の `eventScene`。13 カット目まで城を写さない
- 値は `src/shared/Config.luau` の末尾の甲賀3 のまとまり
- 味方軍は甲賀（首領は岩爺）、敵軍は伊賀（首領は令）で名を伏せない。操作キャラクターは甲賀の 4 人
- 区画は 800 × 2000。プレースの区画と景色は #695

## 図

北（上）が敵の本陣、南が甲賀。位置は区画の中心から（x は東、z は南が +）。

```text
z  -370 │            [七の砦] 令                                │  (-120, -370)
z  -290 │                │──────── [六の砦]                     │  (100, -290)
z  -200 │══════ 抜け道の門 ════════ 三の門 ═════════════════════│  x -110・100（5 段が済むと 2 つとも）
z  -100 │            [八の砦] 金鬼     └────────── [五の砦] 石舟斎 │  (-100, -100)・(230, -100)
z     0 │══════ 八の砦への門 ═══════════════════════ 二の門 ════│  x -120・230（4 段が済むと）
z    70 │        ▲西の物見櫓                          東の長屋▲ │
z   100 │ [三の砦] ──────── [中の砦] ──────── [四の砦]          │  x -230・0・230
z   186 │   紫苑              結  ▲二重櫓       餡音            │
z   350 │ [西の番所] ───── [一の砦] ───── [東の番所]            │  x -230・0・230
z   440 │══ 西の門 ═════════ 一の門 ═══════════ 東の門 ════════│  x -230・0・230
z   512 │        ▼地下道の口                                    │  x -135（城の中の出口は -106, 412）
z   620 │ [西の林]         [前の陣]         [東の野]            │  x -240・0・240
z   770 │                 出撃地点                              │
z   800 │               [甲賀の本陣] 岩爺                       │  (0, 800)
```

▲ は火をつける所。門の線は壁で、口のほかは通れない。

## 区画と景色（#695）

プレースに置いてある（2027-01-02。区画の版は `Koga3Jin.VERSION`、地形と林は `Koga3Chikei.VERSION`）。

- 世界の (0, -21800)、東西 800 × 南北 2000。甲賀2 の地形（北の端 z -18980）とは、地形どうしで 1284 離れる（下限は 1024）
- 置く順は、区画（`tools/place/koga3_kukaku.luau`）→ 地形と林（`tools/place/koga3_keshiki.luau`）。地形の道具は、区画が無いと止まる。区画を先に置く時の「地形の印が無い」の WARN は、地形を描けば消える。**前の版から替える時は逆で、地形と林（`Terrain` の Attribute `Koga3KeshikiJotai` が done になるまで待つ）→ 区画**。区画を先に流すと、地形の版が違うので STOP する。区画が前の版のままだと、1 枚の床が地下道の坂をふさぐ。どちらも `MODE` は check / place / remove で、`TAMESHI = true` ならテストプレイのサーバーに置いて試せる（止めれば消える）
- 前の版は、区画が `ServerStorage.Koga3KukakuHokan`、林が `ServerStorage.Koga3KeshikiHokan` へ移る。地形は控えが無い（表から描き直す）
- 部品 約 2910（上限 3000）・明かり 44・炎 29。伊賀2 の城は 3058・65・51。林は別に 300 本（1353 部品）

### 城と陣

城は `src/shared/Koga3Shiro.luau`、陣を足して 1 つにまとめるのは `src/shared/Koga3Jin.luau`。城は伊賀2 と同じ場所・同じ形（作り手は `Iga2ShinShiro.dogu`）で、燃える前の姿。

- 伊賀2 と違う所: z 0 の西は開かない門でなく八の砦への門、z -470 は門の無い塀。松は、道・拠点・火をつける所に掛かる物と、七の砦から南の山を隠す 2 本を外した
- 地下道の木枠と行灯 5 つ、両方の口の岩とやぶは `Koga3Shiro.CHIKADO`・`IWA`。野の口の外には灯を置かず、奥の行灯の明かりだけが漏れる（本人 2027-01-02「洞穴がバレバレすぎる」。#710）
- 城の中の道と拠点の広場には、当たりのある物を置かない（道の真ん中から 21 以上あける。道の半分は 20）
- 旗と陣幕は、拠点の所属の色と、軍のクランの紋に替わる（敵は伊賀、取ると甲賀）
- 甲賀の本陣は、南の辺の真ん中を空ける。岩爺が山の切り通しから歩いてくる道。ここから南を向くと山だけが見え、城は入らない

### 地形

形は `src/shared/Koga3Chikei.luau`、計算は共通の器 `YamaChikei.luau`。歩く面は、地下道のほかは全部 4 の高さで平ら。

- 南の山: 甲賀の本陣のすぐ裏から立ち上がる尾根（高さ 195〜234）。七の砦の目の高さから、灯は仰角 6.8 度、城の南の塀の屋根は 3〜4 度。**山か塀の高さ、七の砦の南の物を変えたら、灯が見えるかを見直す**。七の砦の柵と、抜け道の門からの道の石垣は、ステージの欄 `michiShohekiHikui` で見た目だけ 8 に下げる（当たりは高いまま）。高いままだと、砦の南半分から灯の 4〜7 割が隠れる
- 野の縁（#710）: 拠点・道・平地のすぐ外から、高さ 7.5 前後の土手（`Koga3Chikei.dote`）が立ち上がり、その上に林。通れる範囲の見えない壁と同じ線
- 小川: 地下道の口のあるくぼ地の脇から湧き、くぼ地へ入る細い道のすぐ東を下り、西の林と前の陣の間の道の北に沿って、前の陣の西の脇で終わる。宇迦の台詞「小川をたどって」のとおり、流れの脇をたどると行き止まりなしでくぼ地に着く。**道を横切らせない**（横切ると、道の縁で流れが切れ、正しくたどった人が見えない壁に当たる）
- 地下道の見た目: 岩肌に木枠と行灯。城の石垣の真下だけ石組み（`Koga3Shiro.ISHIGUMI`）にして、城の下をくぐったことを見せる。岩の塊は面しか描かれないので、カメラが岩に寄っても空が抜けて見えないよう、岩の色の板で包む（`TSUTSUMI`）
- 見えない壁（`TASU_KABE`）: 北の塀と、門の線の石垣の上。門と地下道のほかから城へ入れない
- 遠景は `src/shared/Koga3Enkei.luau`。南の山の稜線の身代わりを、松明の列のすぐ後ろに置く。1024 より先の地形が端末に無い時に、灯だけが宙に浮かないようにするため

### 南の松明（`Taigun.luau` の `Koga3`）

| 段 | 列 | 見え方 |
|---|---|---|
| 6a | 尾根のすぐ下に 2 列 | 南の山に松明が並ぶ |
| 6b | 尾根の下に 1 列、手前の斜面に 2 列、前の陣のあたりに 1 列 | 松明が山を下りて来る。前の陣の列は塀に隠れ、七の砦からは見えない（開いた一の門の中から見える） |

`jimen` は `Koga3Chikei` の高さを写した値。地形を変えたら書き直す。

### 空と火

- 空は `Config.luau` の `Keshiki.Koga3`。段で進む。日の沈んだ直後の薄暮（17.9 時）から、火計で 19.2 時、本丸で 21.1 時の月夜
- 燃える建物は `src/shared/ShiroEnjo.luau` の `Koga3`。篝火を倒した所の建物から燃え（二重櫓の火は、隣の屋敷 2 つにも燃え移る）、3 つ済むと、伊賀2 の夜に燃えていた所の全部へ回る。燃えた建物は焦げた色になる（欄 `koge`）。置いた篝火と合わせた炎は最大 47（上限 49）
- 火の粉と灰は、火計が済むまで舞わない（粒の省ける欄 `RateKara`）

## 拠点（`kyoten`）

| ID | 名前 | 開始時 | 位置 (x, z) | 大きさ | 耐久 | 役 |
|---|---|---|---|---|---|---|
| `KogaJin` | 甲賀の本陣 | 味方（`honjin`） | 0, 800 | 100 | ふだん | 出撃地点。取り返されない |
| `NishiBayashi` | 西の林 | 敵 | -240, 620 | 90 | 100 | 1 段。取り返し 1 番目 |
| `MaeJin` | 前の陣 | 敵 | 0, 640 | 90 | 100 | 1 段。取り返し 3 番目 |
| `HigashiNo` | 東の野 | 敵 | 240, 620 | 90 | 100 | 1 段。取り返し 2 番目 |
| `NishiBan` | 西の番所 | 敵 | -230, 372 | 80 | 40 | 2 段。落とすと西の門。取り返し 4 番目 |
| `Toride1` | 一の砦 | 敵 | 0, 350 | 90 | 80 | 2・3 段。落とすと一の門。取り返し 6 番目 |
| `HigashiBan` | 東の番所 | 敵 | 230, 372 | 80 | 40 | 2 段。落とすと東の門。取り返し 5 番目 |
| `Toride3` | 三の砦 | 敵 | -230, 100 | 90 | 100 | 3 段。紫苑 |
| `NakaToride` | 中の砦 | 敵 | 0, 100 | 100 | 100（味方の物の間は 300） | 3 段。結。その後は岩爺がいて、6 段の再出撃の場所 |
| `Toride4` | 四の砦 | 敵 | 230, 100 | 90 | 100 | 3 段。餡音 |
| `Toride8` | 八の砦 | 敵 | -100, -100 | 90 | 100 | 5 段（西の道）。始めは金鬼 |
| `Toride5` | 五の砦 | 敵 | 230, -100 | 90 | 100 | 5 段（東の道）。石舟斎（#708） |
| `Toride6` | 六の砦 | 敵 | 100, -290 | 90 | 100 | 東の道の先 |
| `Toride7` | 七の砦 | 敵（`honjin`） | -120, -370 | 100 | 600 | 令 |

- どの拠点も孤立として扱わない（ステージの欄 `koritsuNashi = true`）。南を取り返された後も弱くならない
- 耐久は `Config.Kyoten.StageTaikyu.Koga3`。敵の砦は 100、番所 2 つは 40、一の砦は 80（全体の値）、七の砦は 600。味方は全体の値で、中の砦だけ 300（#705。七の砦と中の砦は、兵の数に合わせて #707 で 300・160 から上げた）
- 敵の守備の補充の目標は `Config.Kyoten.StageShubiMokuhyo.Koga3`。外の陣 20、三・中・四・八・五・六の砦 18、七の砦 24。番所 2 つと一の砦は、門が開くまでプレイヤーだけで攻めるので、全体の 10 のまま。味方が取った後も 10（#705）
- 出撃地点は (-18・-6・6・18, 770)、`facing = 0`

退避地点（`taihiChiten`。どれも `facing = 0`）

| ID | 拠点 | 位置 (x, z) |
|---|---|---|
| `T1`・`T2`・`T3` | `KogaJin` | 0, 770 / -30, 780 / 30, 780 |
| `T4`・`T5`・`T6` | `NakaToride` | 0, 135 / -30, 135 / 30, 135 |

## つながり（`tsunagari`。20 本。`heitanTsunagari` は無し）

| A | B | 経由点（`keiyuten`） | くぐる門 |
|---|---|---|---|
| `KogaJin` | `NishiBayashi`・`MaeJin`・`HigashiNo` | | |
| `NishiBayashi` | `MaeJin` | | |
| `MaeJin` | `HigashiNo` | | |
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
- 外の陣どうしの横の 2 本（#704）は、隊が本陣まで戻らずに、開いた門へ回るための道

## 通れる範囲（#710）

拠点と道（幅 40）と、次の平地（`hiroba`）だけを歩ける。ステージの欄 `michiShoheki = true`。城の中は伊賀2 と同じ塀、城の外は見えない壁と土手で縁が分かる。

| ID | 中心 (x, z) | 大きさ | 役 |
|---|---|---|---|
| `Toori` | 0, 893 | 40 × 94 | 甲賀の本陣の南の切り通し（始まりのシーン） |
| `MonMae` | 0, 495 | 90 × 100 | 一の門の前の広場 |
| `HigashiHara` | 130, 554 | 110 × 132 | 前の陣と東の野の間の平地 |
| `Kubochi`・`KubochiMichi` | -130, 516 / -152, 580 | 90 × 60 / 26 × 80 | 地下道の口のあるくぼ地と、そこへ入る細い道 |
| `DeguchiAna`・`DeguchiMae` | -126, 412 / -91, 398 | 52 × 26 / 30 × 58 | 地下道の城の中の出口と、その東の平地。1 つの四角にすると、坂へ落ちた将が穴の北の壁へ歩き続ける |
| `HiNishi`・`HiNaka`・`HiHigashi` | -169, 74 / 34, 181 / 296, 86 | 42 × 52 / 36 × 66 / 52 × 92 | 火をつける所の建物のまわり |

- 平地は、1 本の道か 1 つの拠点にだけ接する。2 本の道に接すると近道になる
- 平地を足したら、地形（`Koga3Chikei.HIRABA`）も同じ表から平らになる。描き直しがいる

## 門（`mon`）

どれも `aki = false`・`haba = 40`・`tojiTomeru = { "Mikatagun", "Tekigun" }`。地下道の途中の門 `ChikaMon` は、この並びでなく欄 `chika` に書く（下の「地下道」）。

| ID | 位置 (x, z) | `kyotenA`・`kyotenB` | 開く時 | 書く欄 |
|---|---|---|---|---|
| `NishiMon` 西の門 | -230, 440 | `NishiBayashi`・`NishiBan` | 西の番所を取った時 | `akuKyoten = "NishiBan"`（#691） |
| `IchiMon` 一の門 | 0, 440 | `MaeJin`・`Toride1` | 一の砦を取った時 | `akuKyoten = "Toride1"` |
| `HigashiMon` 東の門 | 230, 440 | `HigashiNo`・`HigashiBan` | 東の番所を取った時 | `akuKyoten = "HigashiBan"` |
| `HachiMon` 八の砦への門 | -120, 0 | `NakaToride`・`Toride8` | 4 段の効果 | |
| `NiMon` 二の門 | 230, 0 | `Toride4`・`Toride5` | 4 段の効果 | |
| `NukeMon` 抜け道の門 | -110, -200 | `Toride8`・`Toride7` | 5 段の効果 | |
| `SanMon` 三の門 | 100, -200 | `Toride5`・`Toride6` | 5 段の効果 | |

## 部隊（`butai`）

`gun` は表の見出しのとおり。兵は 1 人出撃の表の値（`Config.Butai.Heisu.Koga3`）で、敵軍は 2 倍（`HeisuBairitsu.Koga3 = { Tekigun = 2 }`。伊賀3 と同じ）。敵軍は 2504（始めから 1616、段で出る隊 888。伊賀3 の敵軍 3505 の約 0.7 倍）、味方軍は敵軍の始めと同じくらいの 1648。画面の総兵力（上忍の軍団の兵と予備兵）は、始めに味方 3840・敵 3900。2 人以上で増えるのは敵軍だけ。士気は味方 50・敵 80 で、負けて始まる（`Config.Shiki.StageInitial.Koga3`。伊賀3 と同じ値。名前のある敵の将を、味方の将が倒れずに 4 回倒すと 70 と 70 で並ぶ）。将の予備兵は両軍とも全体の値の 2 倍（#707）。画面に出る下忍のうち味方の割合は 0.4 まで（`Config.GeninKotai.MikataRateStage.Koga3`。ふだんは 0.25。#704）。

味方軍

| ID | 将 `jonin` | 方針 | 拠点 | 兵 | ほかの欄 |
|---|---|---|---|---|---|
| `MikataHonjin` | ― | `Boei` | `KogaJin` | 48 | 本陣の守備。拠点の補充を受ける |
| `MikataGanziHei` | ― | `Boei` | `KogaJin` | 320 | 岩爺の兵。1 段の後に前の陣、3 段の後に中の砦へ、岩爺を追って動く（段の効果 `TaiIdo`）。減っても補充されない |
| `MikataOto` | `KariOtoKo` | `Koryaku` | `KogaJin` | 320 | `sensen = { HigashiNo, HigashiBan, Toride4, Toride5, Toride6, Toride7 }`、`saikiSaki = { Toride5, Toride4, HigashiBan, HigashiNo }` |
| `MikataUka` | `KariUkaKo` | `Koryaku` | `KogaJin` | 320 | `sensen = { NishiBayashi, NishiBan, Toride3, Toride8, Toride7 }`、`saikiSaki = { Toride8, Toride3, NishiBan, NishiBayashi }` |
| `MikataIzuna` | `KariIzunaKo` | `Koryaku` | `KogaJin` | 320 | 宇迦と同じ `sensen` と `saikiSaki` |
| `MikataKonga` | `KariKongaKo` | `Koryaku` | `KogaJin` | 320 | `sensen = { MaeJin, Toride1, NakaToride }`、`saikiSaki = { NakaToride, Toride1, MaeJin }` |

- 将の 4 隊とも `matanai = true`（#704）。自分の戦線の先へ行けない間、待たずに、道のりが一番近い敵の拠点へ攻める。決まりは [`../sekkei-memo/gun-kosen.md`](../sekkei-memo/gun-kosen.md)
- 2 段の間、4 隊は北の塀の門の前に並んで待つ。西の門の前はイズナ（z 480）と宇迦（z 504）、一の門と東の門の前はコンガと於兎（z 480）。プレイヤーが番所か一の砦を攻め始めると、4 隊ともその門の前へ集まる（z 480・504・528・552）。門が開くと、その順にくぐる（#705）
- 減った隊は、ほかのステージと同じく予備兵からの増援で戻る。段が済んでも満員には戻さない（#707。前は効果 `Hojuu`）

敵軍

| ID | 将 `jonin` | 方針 | 拠点 | 兵 | `saikiSaki` | ほかの欄 |
|---|---|---|---|---|---|---|
| `TekiNishiBayashi` | `KariIgaNishi` | `Boei` | `NishiBayashi` | 40 | `NishiBayashi, Toride3, Toride7` | |
| `TekiMaeJin` | `KariIgaMae` | `Boei` | `MaeJin` | 40 | `MaeJin, NakaToride, Toride7` | |
| `TekiHigashiNo` | `KariIgaHigashi` | `Boei` | `HigashiNo` | 40 | `HigashiNo, Toride4, Toride7` | |
| `TekiNishiBan`・`TekiHigashiBan` | ― | `Boei` | `NishiBan`・`HigashiBan` | 各 9 | | 1 人で落とす所なので少ない |
| `TekiToride1` | `KariIgaOte` | `Boei` | `Toride1` | 45 | `Toride1, NakaToride, Toride7` | |
| `TekiShion` | `KariShionIga` | `Boei` | `Toride3` | 85 | `Toride3, Toride8, Toride7` | |
| `TekiYui` | `KariYuiIga` | `Boei` | `NakaToride` | 85 | `NakaToride, Toride5, Toride7` | 2 番目が五の砦なのは下の「再起した将の動き」 |
| `TekiAnne` | `KariAnneIga` | `Boei` | `Toride4` | 85 | `Toride4, Toride5, Toride7` | |
| `TekiToride8` | ― | `Boei` | `Toride8` | 15 | | 金鬼が出た後の守り |
| `TekiKanaOni` | `KariKanaOniIga` | `Koryaku` | `Toride8` | 85 | `Toride8, Toride7` | `mochiba = true`・`mochibaKyoten = true` |
| `TekiToride5` | `KariSekishusaiIga` | `Boei` | `Toride5` | 85 | `Toride5, Toride7` | |
| `TekiToride6` | `KariIgaRoku` | `Boei` | `Toride6` | 60 | `Toride6, Toride7` | |
| `TekiHonjin` | ― | `Boei` | `Toride7` | 125 | | |
| `TekiHi1` | `KariIgaHi1` | `Boei` | `Toride8` | 40 | `Toride8, Toride7` | `machi`・`mochiba`・`deruZure = { x = -56, z = 186 }` → (-156, 86) |
| `TekiHi2` | `KariIgaHi2` | `Boei` | `Toride5` | 40 | `Toride8, Toride7` | `machi`・`mochiba`・`deruZure = { x = -193, z = 296 }` → (37, 196) |
| `TekiHi3` | `KariIgaHi3` | `Boei` | `Toride5` | 40 | `Toride5, Toride7` | `machi`・`mochiba`・`deruZure = { x = 62, z = 212 }` → (292, 112) |
| `TekiHayate1`〜`6` | `KariHayateTai1`〜`6` | `Boei` | 順に `NishiBayashi`・`HigashiNo`・`MaeJin`・`NishiBan`・`HigashiBan`・`Toride1` | 各 54 | 自分の拠点だけ | `machi` |

- 将なしの守備を置くのは番所・八の砦・七の砦だけ。ほかの砦は将の隊が、その砦の補充を受ける（`Haichi.shozokuButaiOf`。同じ拠点で始めの `Boei` で、`machi` でない部隊）
- 2 人以上の出撃で足す加勢の上忍（#134。1 人増えるごとに 1 人）は、伊賀の `KaseiIga1`〜`3`。三の砦・中の砦・四の砦の順に 1 人ずつ置き、番所には置かない（拠点の欄 `kaseiNashi`）。z 440 の門が閉じている間は置いた砦に残り、門が開くと、取られた番所や一の砦を取り返しに来る
- 外の陣の 3 人の再起先に番所を入れない。番所で戻ると、1 人で落とす 2 段が重くなる
- 書かない欄: `saikiNashi`・`saikiKaisu`（令のほかは全員が兵の続く限り戻る）、`yusen`（開始時に自分の軍の拠点は `Haichi.validate` が受け付けない）、`mochikomi`（書かなければ令は秘計も鬼神化も使わない）
- 金鬼は `Koryaku` のまま動き出すと、道のりが一番近い味方軍の拠点（中の砦）へ攻める
- `TekiHi2` の引く先が五の砦なのは、八の砦へまっすぐ引くと岩爺のいる中の砦を通るから

## 火をつける所（`HiTsuke.definitions.Koga3`。#702）

| `id` | `name` | 篝火 (x, z) | 焼ける範囲 `yake` | 建物（#690） |
|---|---|---|---|---|
| `HiNishi` | 西の物見櫓 | -164, 79 | 中心 (-162, 81)、60 × 60 | (-167, 65) |
| `HiNaka` | 二重櫓 | 37, 184 | 中心 (37, 186)、60 × 60 | (37, 167) |
| `HiHigashi` | 東の長屋 | 292, 100 | 中心 (292, 102)、60 × 60 | (290, 68) |

篝火は、城の建物の当たりから 8 以上あける（#695）。長屋は南北に長い（z 48〜90）ので、篝火はその南の端の先に置く。見た目は藁束を積んだ `KagariWara`。藁束は北へ伸びるので、篝火は 3 つとも燃える建物の南に置き、藁の先を建物の軒に寄せる（西の篝火を物見櫓と蔵の間に置くと、燃えない蔵のほうが藁に近くなる）。隊はどれも焼ける範囲の中に出る。

## 段（`Dankai.luau`。`shori = "TekigunShuryoGekiha"`）

| 段 | ID | 目標の文 | 済む条件 `joken` | 効果 `koka`（この順に書く） |
|---|---|---|---|---|
| 1 | `SotoJin` | 城の外の陣を落とせ！ | `Seiatsu { NishiBayashi, MaeJin, HigashiNo }` | `MonAkeru ChikaMon`、`ShuryoIdo Mikatagun → MaeJin`、`TaiIdo { MikataGanziHei } → MaeJin` |
| 2 | `Shinobi` | 抜け穴から忍び込んで、門を開けろ！ | `Seiatsu { NishiBan, Toride1, HigashiBan }`・`kazu = 1` | なし（門は `akuKyoten` が開ける） |
| 3 | `Sannomaru` | 砦を攻め落とせ！ | `Seiatsu { Toride1, Toride3, NakaToride, Toride4 }` | `ShuryoIdo Mikatagun → NakaToride`、`TaiIdo { MikataGanziHei } → NakaToride`、`Shutsugen { TekiHi1, TekiHi2, TekiHi3 }` |
| 4 | `Kakei` | 城に火をかけろ！ | `HiTsuke { HiNishi, HiNaka, HiHigashi }`・`joninList` 火をつける所の将 3 人 | `MonAkeru HachiMon`、`MonAkeru NiMon`、`Ugokidasu { TekiKanaOni }`、`TaiIdo { MikataKonga } → NakaToride`（`hashiru`） |
| 5 | `Ninomaru` | 奥の門を開け！ | `Seiatsu { Toride8, Toride5 }`・`kazu = 1` | `MonAkeru NukeMon`、`MonAkeru SanMon`、`TaiIdo { MikataOto } → Toride5`（`sensen = { Toride5, Toride6, Toride7 }`）、`TaiIdo { MikataUka, MikataIzuna } → Toride8`（`sensen = { Toride8, Toride7 }`。2 つとも `hashiru`・`torikiru`）、下の取り返し 1〜3 |
| 6a | `Honmaru` | 本丸へ攻め込め！ | `Totatsu Toride7` | `Ugokidasu { TekiHi1, TekiHi2, TekiHi3 }`、下の取り返し 4〜6 |
| 6b | `Rei` | 令を倒せ！ | `JoninGekiha KariReiIga` | （勝ち） |

- 6a と 6b には `saishutsugeki = "NakaToride"` と `mamoruKyoten = { "KogaJin" }` を両方書く（段の欄は、その段の番の間だけ効く）
- 門を 2 つ開ける段は `MonAkeru` を 2 行に分ける（`mon` は 1 つ）
- 2 段は、番所 2 つと一の砦のどれか 1 つで済む（#704）。岩爺は前の陣に残り、3 段の後に一の門を通って中の砦へ行く。3 段に `Toride1` を入れてあるので、その時には一の門が開いている
- 4 段の `joninList` は、段の済み方には使わない。味方の戦線の隊が、火をつける所の将へ向かう。番所が敵のまま残っていれば、先に番所を落としてから向かう隊がある（#704）。宇迦とイズナは西、コンガは中、於兎は東へ分かれ、受け持ちが済んだ隊は、まだの所が近ければそこへ、遠ければ八の砦か五の砦への門の前へ行く（#705）
- 4 段でコンガを中の砦に残す。戦線のままだと、取り返された南へ戻る
- 5 段の `TaiIdo` は、取り返しより先に効かせる。於兎・宇迦・イズナが南へ引き返さない。戦線ごとに順に落とさせ、途中の敵の砦を素通りさせない（#709）。東の於兎は 五 → 六 → 七の砦、西の宇迦とイズナは 八 → 七の砦。全部の砦が落ちるのは待たないので、西の 2 隊は、五・六の砦が敵のままでも七の砦へ進む
- 欄 `torikiru`（#709）で、3 隊は、並びの砦が敵のままの間は令が近くても先に砦を落とし、七の砦まで取った後は令へ向かう。令に向かえない間（隊を失って将だけの間も）は七の砦にとどまる。並びの砦を取り返されたら、戻って取り返す。倒れて南の拠点から出直した時は、並びへの道をふさぐ砦から落とす。決まりは [`../sekkei-memo/gun-kosen.md`](../sekkei-memo/gun-kosen.md)
- 火をつける所の生き残りを引かせるのは 6a 段。拠点の外の部隊はまっすぐ引くので、4 段で動かすと `TekiHi2`・`TekiHi3` の体が z 0 の壁に掛かる。出撃メンバーが離れて個体が消えた後なら、データだけが動く

- 目標の札は、段の台詞の後に出す（`serifuSaki`）。2 段の始めは、令・於兎（「どこー？」）・宇迦の 3 行の後。3 段の始めは、於兎の「門が開いた！」の後。5 段が済んだ時のハヤテの声は、ハヤテが戦場にいないので段の効果 `Serifu`

取り返し。同じ `okure` で、効果 `Seiatsu`（`gun = "Tekigun"`・`joninNokosu = true`）の次に `Shutsugen` を書く

| 番 | 段が済んでからの秒 `okure` | 拠点 | 出る隊 |
|---|---|---|---|
| 1 | 5 段の 22 | `NishiBayashi` | `TekiHayate1` |
| 2 | 5 段の 30 | `HigashiNo` | `TekiHayate2` |
| 3 | 5 段の 38 | `MaeJin` | `TekiHayate3` |
| 4 | 6a 段の 36 | `NishiBan` | `TekiHayate4` |
| 5 | 6a 段の 44 | `HigashiBan` | `TekiHayate5` |
| 6 | 6a 段の 52 | `Toride1` | `TekiHayate6` |

- 22 は、コンガとハヤテの 2 行を読み終わってからの秒（#698）。砦を落とした札が先に出るので、ふだんは約 16 秒で読み終わる。将を倒すのと同時に落とすと、討ち取りと倒れた将の台詞が先に入り、約 21 秒になる。別の物語の行まで重なる時だけ、これを過ぎうる
- 36 は、5 段の後に最短で駆けても外の陣 3 つが先に戻る秒。抜け道の門の前から七の砦に着く所（中心から 30）まで約 150 で、一番速い疾走 40.5 で 3.7 秒。3.7 + 36 は 38 より後

### 令を先に倒した時、七の砦を先に落とした時

- 撃破の印は段の番に関わらず残る（`Dankai.okiru`）。令を七の砦の外で倒しても、誰かが七の砦に着いた時に 6a・6b が続けて済んで勝つ
- 段のあるステージでは、首領の撃破と本陣の制圧だけでは勝たない（`Shohai.kachiNozoku`）。七の砦が令より先に落ちても 6a・6b が続く

段の進みは、`Dankai.susumu` に本物の表を渡して確かめた（西の道・東の道・令を 2 段か 5 段の後に先に倒す・七の砦を先に落とす・一の砦や番所を先に落とす、のどれも最後の段が済む）。勝敗の側は読んだだけ。

## 再起した将の動き

`Hoshin.decide` に、上の表と、閉じた門・取った拠点の組を渡して出した答え（部隊の判断だけ。個体は見ていない。火をつける所の隊だけは `HoshinService` のソースも通した）。

| 時 | 隊 | 向かう先 |
|---|---|---|
| 1 段。自分の陣を取った | 於兎・宇迦・イズナ・コンガ | まだ敵の、一番近い外の陣へ加勢に行く |
| 2 段。門が全部閉じている | 於兎・宇迦・イズナ・コンガ | 於兎は東の門、宇迦とイズナは西の門、コンガは一の門の前で待つ |
| 2 段の後。西の門だけ開いた | 宇迦・イズナ・コンガ・於兎 | 宇迦とイズナは西の番所を通って三の砦へ。コンガと於兎は西の門を通って一の砦へ |
| 2 段の後。一の門だけ開いた | 宇迦・イズナ・コンガ・於兎 | 一の門を通って、宇迦とイズナは西の番所、コンガは中の砦、於兎は東の番所へ |
| 2 段の後。東の門だけ開いた | 宇迦・イズナ・コンガ・於兎 | 於兎は東の番所を通って四の砦へ。宇迦・イズナ・コンガは東の門を通って一の砦へ |
| 3 段。自分の砦を取った | 宇迦・イズナ・於兎 | まだ敵の、一番近い砦へ加勢に行く |
| 3 段。一の砦の将が中の砦で再起 | `TekiToride1` | 一の砦を取り返しに来る |
| 4 段。z 0 の門が閉じている | 八・五の砦で再起した将 | その砦に残る |
| 〃 | 火をつける所の将だけが倒れて残った隊 | 将が再起した後も、その所で待つ。6a 段で砦へ引く |
| 5 段。z 0 の門が開いた | 金鬼 | 中の砦 |
| 〃 | 紫苑（八の砦） | 八の砦に残る（三の砦は中の砦の先なのでたどれない） |
| 〃 | 餡音（五の砦） | 四の砦を取り返しに来る |
| 〃 | 結（五の砦） | 五の砦に残る。四の砦が取り返されたら、そこを通って中の砦へ来る。八の砦で再起させると、金鬼と 2 人で中の砦へ来る |
| 5 段の後。八の砦を取った | 宇迦・イズナ・於兎 | 宇迦とイズナは抜け道の門から七の砦へ。四の砦にいる於兎は、五の砦、六の砦の順に落としてから七の砦へ |
| 5 段の後。五の砦を取った | 宇迦・イズナ・於兎 | 三の砦にいる宇迦とイズナは、中の砦を通って八の砦を落としてから七の砦へ。於兎は六の砦を落としてから七の砦へ |
| 〃 | 結（七の砦） | 八の砦を通って中の砦へ来る |
| 南の 6 つを取り返された後 | 於兎・宇迦・イズナ・コンガ | コンガは中の砦のまま。ほかの 3 人は自分の並びの砦を七の砦まで順に落とし、落とした後は七の砦にとどまる。南へ引き返さない |
| 〃 | ハヤテ隊 6 つ | 自分の拠点に残る。中の砦へ来ない |

戻れる回数の見積もり（1 人出撃の兵数で、`Gundan.gekiha` に予備兵の減りを足して数えた。#707）: 倒すたびに隊も全滅していれば、敵の将は全員 1 回、味方の 4 人は 2 回。増援で満員に戻ってから倒れても同じ回数。再起してすぐ、増援が来る前に倒れ続けた時が一番多く、紫苑・結・餡音・金鬼・石舟斎は 3 回、六の砦とハヤテ隊は 2 回、外の陣・一の砦・火をつける所は 1 回、味方の 4 人は 6 回。隊だけが 2 度全滅し、満員に戻ってから倒れた将は、両軍とも予備兵が残らず戻れない。直すなら `YobiheiRateStage` に `Koga3` の行を足すか、兵数を上げる。

- 再起先は、自分の砦が落ちていれば次の砦、そこも落ちていれば七の砦。七の砦へ戻った名の無い将は、担当の拠点へたどれないので、そこにとどまって令と一緒に戦う
- 再起した将は 1 人で戻り、予備兵からの増援の隊が後から合流する（`Gundan.saiki`）
- 八の砦と五の砦は、奥の門（`NukeMon`・`SanMon`）が閉じている間、たどれる自軍の拠点が無く、増援を出す所も無い。2 つの門に `zoenMae` を書いて、門の手前に出す（`HoshinService.zoenMichiOf`・`Mon.michiTemae`）。書かないと、5 段で戻った金鬼が 1 人のままになる

## 人物の ID（`Characters.luau`）

どれも `clan = "Iga"`・`playable = false`・`kari = true`。体は `Stages.Koga3.karada` に書く。

| ID | 表示・頭文字 | 作り | `karada` |
|---|---|---|---|
| `KariReiIga` | 令・令 | `honnin = "KariRei"`、`buki = "Ninjato"`・`teBuki = "Aikuchi"` | `Rei` |
| `KariYuiIga` | 結・結 | `honnin = "KariYui"`、`Ninjato`・`teBuki = "Sensu"` | `Yui` |
| `KariAnneIga` | 餡音・餡 | `honnin = "KariAnne"`、`Ninjato`・`teBuki = "Dango"` | `Anne` |
| `KariShionIga` | 紫苑・紫 | `honnin = "KariShion"`、`Ninjato`・`teBuki`・`hidariBuki` とも `Kagizume` | `Shion` |
| `KariKanaOniIga` | 金鬼・金 | `honnin = "KanaOni"`、`buki = "Gyuto"`（型は #703） | `KanaOni` |
| `KariSekishusaiIga` | 石舟斎・石 | `honnin = "Sekishusai"`、`buki = "Oodenta"`（型は #708） | `Sekishusai` |
| `KariIgaNishi`・`KariIgaMae`・`KariIgaHigashi` | 西林頭・林、前陣頭・前、東野頭・野 | 名の無い上忍（`yaku = true`・`Ninjato`） | 書かない |
| `KariIgaOte`・`KariIgaRoku` | 大手頭・大、六砦頭・六 | 〃 | 〃 |
| `KariIgaHi1`・`2`・`3` | 櫓番頭・櫓、二重番頭・重、長屋番頭・長 | 〃 | 〃 |
| `KariHayateTai1`〜`6` | どれもハヤテ隊・疾 | 〃。`2`〜`6` は `honnin = "KariHayateTai1"` | 〃 |

- 味方は甲賀1・2 の ID をそのまま使う。`karada` は `KariGanziKo = "Ganzi"`・`KariOtoKo = "KariOto"`・`KariUkaKo = "KariUka"`・`KariKongaKo = "Konga"`
- 味方のイズナ（#707）は新しい ID `KariIzunaKo`（`honnin = "KariKogaBan4"`、`karada` は `Izuna`）。型・はめの見張り・速さ・骨の動きは、伊賀3 の二の丸門の番の将の行を指す。乱舞も出す
- 名の無い上忍の体は、`Config.Appearance` の `KariKaradaClan` の行 `Iga` で、伊賀の下忍の型紙を借りる（`JoninKarada.kariKaradaOf`）。行が無いと風魔の下忍の体になる
- 令・結・餡音・紫苑の型は `Config.Kata.MikataKojin` にある。`Kojin` ではない。末尾で `MikataKojin.KariReiIga = MikataKojin.KariRei` の形で同じ表を指す。骨の動きは `Ugoki.HITO` の 4 行。`Kari.Stage.Koga3 = true`
- 金鬼と石舟斎は専用の型（#703・#708）。体は操作キャラと同じ物。金遁・大典太乱舞は操作キャラの奥義と同じ描き手（`KintonController`・`MutoDoriController`）で描く。最後の一撃に重ねる筆の層（`Config.WazaMitame.Ougi` の `Shime`）は操作キャラだけに出る
- 移動と攻撃の速さは `Config.Stats.HitoHayasaOnaji` の 4 行で、味方の時と同じにする

ステージの定義の、ほかの欄: `displayName = "望まぬ進軍"`、`shoriRiyu = "Result.Reason.Koga3"`、`clan = "Koga"`、`order = 0`、`next = nil`、`tekigun = "Iga"`、`shuryo = { mikatagun = "KariGanziKo", tekigun = "KariReiIga" }`、`npcs` は首領のほかの 23 人、`kukaku = "Koga3"`、`eyecatch = "DuskGate"`、`eventScenes = { start = "Koga3Start", victory = "Koga3Kachi" }`、`koritsuNashi`・`kyotenBan`・`gundan` は `true`。`michiShoheki = true`（上の「通れる範囲」）。`tekigunFuseru`・`tekiSaikiNashi`・`rengo` は書かない。

## 地下道（#710）

野のくぼ地から潜り、塀の下を通って、西の番所と一の砦の間へ出る。本人 2027-01-02「地下に潜ってしばらく行くと城内に入れるみたいにしたい」。プレイヤーだけが通れる。配置の欄は `chika`、計算は `src/shared/Chika.luau`、決まりは [`../sekkei-memo/stage-kyoten.md`](../sekkei-memo/stage-kyoten.md)。

- 道のり約 316（走って 15 秒前後）。幅 18、高さ 16、床は y -27（地面は 4）。両端の坂の約 41 は、上が開いた掘り割り
- 道の点は (-135, 512) → (-71, 512) → (-58, 500) → (-58, 470) → (-100, 452) → (-150, 440) → (-176, 420) → (-170, 412) → (-106, 412)。拠点と道の真下は通さない
- 途中の (-58, 485) に、崩れた岩（門 `ChikaMon`。`playerDake`・`mitame = "Iwa"`）。1 段の `MonAkeru` で消え、出撃の終わりまで開いている
- 両端の拠点 `MaeJin`・`NishiBan` は、岩の表と裏を決めるためだけに書く。味方の隊・敵の隊・兵站線は通らない
- 城の中で倒れた人は、番所を 1 つも取っていない間は城の外の拠点から出て、開いたままの地下道へ歩いて戻る。番所を取ると、そこも再出撃の候補に入る。1 人の出撃では、倒れたら負けなので関わらない

## 勝った後のシーン（#699）

`EventScenes.luau` の `Koga3Kachi`。場所は七の砦の南東寄り、区画の座標で (-110, -345) のまわり。画の左が南（伊賀が戻る道）、右が北（風魔の塀）。

| 列（`Taigun.luau`、`scene = "Koga3Kachi"`） | 見える所 | 出る条件 |
|---|---|---|
| `KachiKitaNishi`・`KachiKitaHigashi`（風魔） | 北の塀の上 | カメラの z が -368 より南 |
| `KachiMinamiNishi`・`KachiMinamiHigashi`（伊賀） | 南の門のまわり | カメラの z が -314 より北 |
| `KachiNishiKita`（風魔）・`KachiNishiMinami`（伊賀） | 西。天守の両脇 | カット 3 の `Kita` から（欄 `shot`）、カメラの x が -110 より東 |

- 北の塀には門が無いので、風魔の大勢は塀の向こうの灯と旗で、先頭のアトザと旗持ち 2 人だけが塀の内に立つ。塀・門・陣の部品は動かしていない
- 西の 2 列は、カット 3 で北を向いている間（画の外）に置き、振っている間には出入りさせない。`shot` を外すと、西を向くカット 1 に鬨の声より前から写る。x を -210 より東へ寄せると、振りの途中で灯が湧く
- 七の砦の陣幕・木・天守を動かしたら、カット 3 の終わり（両側の灯）とカット 8（東を向く画）を見直す

## 遊んで決めること

| 項目 | 今の形と、直す所 |
|---|---|
| 令が首領になって強くなる | 体力 600 → 1500、攻撃 14 → 20.16、防御 12 → 17.28。移動と攻撃の速さは上忍の時と同じ。強すぎれば `Stages.shuryoTsuyosa` に `TsuyosaKumi` の組を 1 つ足す。鬼神化は `mochikomi` を書かないので起きない |
| 本丸に将が集まり乱舞が重なる | 数を絞る決まりは無い。乱舞を出すのは `Config.Kata.Hamari` に行のある人物だけなので、名の無い将は重ならない。令と合わせて、西の道（八の砦を落とす）は紫苑・金鬼との 3 人、東の道（五の砦を落とす）は結・餡音・石舟斎との 4 人までの見込みで、両方の砦を落とすと最大 6 人（#708）。紫苑・結・餡音は抽選の重み（`Weight`）を 6 にして、砦の戦いで 1 度は出るようにした（#696）。重なって避けられなければ、まずこの重みを下げる |
| 金鬼が攻めて岩爺が倒れる | 支えは、コンガの隊・岩爺の兵・中の砦の耐久 300・結の再起先を五の砦にすること。東の道では、七の砦で再起した結も中の砦へ来る。#704 の後に始めから終わりまで通した 3 回とも岩爺は倒れず、体力は 1350 のうち 1311 までしか減らなかった（#707 の前の兵の数で）。逃げ道はまだ作らない（PM判断）。金鬼の行き先を門の手前にするには、新しい欄が要る |
| 番所を 1 人で落とせる兵数 | 兵 9（2 倍で 18）・将なし・耐久 40。一の砦は将と兵 45（2 倍で 90）で、門が 1 つ開くまで味方が来ない。重ければ `TekiToride1` の兵を先に減らす |
| 敵の兵の厚みと、砦が落ちるまでの長さ | 守備の目標と耐久の組（#705）。まだ遊んでいない。長ければ耐久 100 を、敵が多すぎれば目標 20・18 を先に下げる |
| 士気の差 | 始めは 50 対 80（#707）。味方の将が 1 回倒れるごとに差が 10 開く。試遊で差が開き続けるなら、敵の始まりを 80 から 70 へ下げる |
| 難しさ | 本人が決める。操作ループで決めない |

## 台詞と曲（#698）

- 文と出る場面は [serifu-koga3.md](../i18n/serifu-koga3.md)
- 曲は PM仮。伊賀3 と同じ城攻めの曲で始め、本丸の段（コンガとハヤテの声）から伊賀2 の曲に替わる（`Bgm.luau`）

## 確かめたことと、残り

Studio で 1 人・PC で確かめたことは、#694〜#704 のコメントにある。#704 の後は、始めから終わりまで、キー操作だけで 3 回通した（ネムで東の道 2 回と西の道 1 回。戦闘の長さは、#707 の前の兵の数で約 12 分。体力は回復し続けたので、強さは見ていない）。残りは次のとおり。

- #705（守備の厚み・門の前の隊・火計の手分け）は、配置の表を通した計算だけで、Studio では見ていない
- #707（兵の数・士気・イズナ・岩爺の兵・増援だけで戻る形・七の砦と中の砦の耐久）も計算だけ。通す時に、4 段が済んだ時と勝った時の中の砦の耐久、七の砦が落ちた時と令が倒れた時の順を見る
- 2 人以上の出撃、スマホ実機、ゲームパッド
- 難しさ（本人が決める）
