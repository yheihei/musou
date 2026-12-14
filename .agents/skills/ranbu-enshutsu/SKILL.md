---
name: ranbu-enshutsu
description: musou の敵将・上忍・首領の無双乱舞や大技の見た目（エフェクト）を新しく作る・直すときに使う。「乱舞をもっと派手に」「嵐のように」「範囲を埋め尽くす感じに」「無数の◯◯が降る」「しょぼい」と言われたとき、新しいステージの人物に乱舞の演出を付けるとき、音符・文字・炎などの粒の絵や釘などのメッシュを作って Roblox に入れるとき、エフェクトの重さを測る・軽くするときも使う。演出の決め方、共通の道具（ArashiDogu・Arashi・KataMesh）の使い方、素材の作り方、実画面の録り方、重さの測り方をまとめてある。体の動き（骨のモーション）は ugoki-motion、人物の体は meshy-character で、このスキルでは扱わない。
---

# 攻撃範囲を埋め尽くす乱舞の演出を作る

手本は伊賀4 の 4 人（[#549](https://github.com/yheihei/musou/issues/549)。2026-12-15）。本人の評価は「めちゃくちゃいいね」。
前は白い棒や音符が数個出るだけだった。良くなった理由は、数を増やしたことより次の 3 つ。

- 1 回目の当たりから円いっぱいに出し、後の当たりで隙間を埋める
- 人物ごとに動きの向きを変え、色を消しても誰の乱舞か分かる
- 部品の棒や光の筒でなく、筆文字・炎・釘と一目で分かる絵とメッシュを使う

前後の画は `docs/shots/549/`。

## 始める前に

- 変えるのは本人が頼んだ人物だけ。過去のステージの人物の型は確定している（AGENTS.md）
- 判定・威力・秒・体の動き・予兆の円は変えない。見た目を当たりに合わせる
- 直す前の乱舞を先に録る。直した後では比べられない
- Issue に本人の言葉をそのまま引用する。途中で向きが変わることがある（釘は「せり上がる」から「上から打ち付ける」へ変わった）
- 案を決める前に Codex（gpt-6.3-astra medium）へ相談すると、弱い所が早く見つかる。`/opt/homebrew/bin/codex` はこのモデルを拒むので、ChatGPT アプリ同梱の CLI を使う

```bash
/Applications/ChatGPT.app/Contents/Resources/codex-cli/CodexCLI.app/Contents/MacOS/codex exec -m gpt-6.3-astra -c model_reasoning_effort=medium -s read-only -C /Users/yhei/github/musou -o <答え.md> - < <問い.md>
```

## 演出を決める

まず、その人物の道具と本人の言葉から **主になる向きを 1 つ** 決める。同じステージの人物と重ねない。

| 人物 | 向き | 見せるもの | 締め |
|---|---|---|---|
| 瀬織 | ↓ 真下に打ち込まれて残る | 大釘 74 本 + 特大 5 本 | 全部の釘が頭まで沈む |
| 弁天 | ↗ 体から四方八方へ弾ける | 音符（粒 + 大きな札 18 枚） | 音符が倍噴き、光の柱 |
| 久遠 | ↘ 空から斜めに降る | 炎の玉 100 発 | 24 発が一斉に落ち、火柱 10 本 |
| イチヤ | 🌀 回りながら巻き上がる | 筆文字の三重の竜巻 | 広がって空へ抜ける |

決まり:

1. **着く瞬間を当たりの時刻に合わせる。** `atari` で落とし始めると、当たった後に落ちてくる。`hajime` で `ActionState.hits(bamen.timeline)` を先に読み、逆算して動かす
2. **当たりちょうどに着く物と、間に着く物を混ぜる。** 全部を当たりにそろえると途切れて見える（`Arashi.ochiOf` の `choudo` 0.45〜0.5）
3. **溜めの間から少し見せる。** 予告になり、初めて使う絵の読み込みも済む
4. **締めは量でなく変化で見せる。** 特大・一斉・抜けるなど、それまでと違う動きにする
5. **自分の体と予兆の円を見失わせない。** 体のそばと、カメラと体の間を薄くする。奥と左右を濃くすれば、画面は埋まって見える
6. **大きさに差を付ける。** 小さい物ばかりだと、遠目でちらつきに見える

## 作る

描き手は `src/client/KataEgaku/<人物>.luau`、位置と時刻の計算は `src/shared/<人物>Enshutsu.luau`。人物 ID の分岐は書かない。
中の作りは手本を読む。近い向きの人物から写すのが早い。

| 使うもの | 役目 |
|---|---|
| `Arashi.tenOf` | 円の中へむらなく散る点。途中まで取っても全体に散る |
| `Arashi.ochiOf` | 当たりに合わせた着く時刻の並び |
| `ArashiDogu.kumu` | 部品を溜めの間に少しずつ作る |
| `ArashiDogu.katazukeru` | 終わりに少しずつ消す |
| `ArashiDogu.jimenOf` | 点ごとの地面の高さ。斜面で浮かせない。`kumu` の中で測る |
| `ArashiDogu.tsubu` | 粒の元。格子の絵を渡すと、粒ごとに違う 1 コマになる |
| `ArashiDogu.fuda`・`fudaWoOku` | 大きい字・音符・炎の札。カメラの前と体の手前では透ける |
| `ArashiDogu.herasu` | 体のそばと手前で粒を減らす割合 |
| `dogu.utsusu` | `KataMesh` のメッシュを写す |

- **大量の物は粒、目立つ物は札かメッシュ。** 粒は画質の設定が低いと間引かれるので、大きい物は札で必ず出す
- 竜巻のように一緒に回すときは、粒を `LockedToPart` にして台の部品を回す。粒を 1 つずつ動かさない
- 作った物は `bamen.jotai.kesu` に片付けを入れる。途中で型をやめた時も、将が消えた時もここを通る
- 将は溜めの間に動くことがある。中心は、落とし始める時に読み直す
- 新しい絵・メッシュは `ArashiDogu.yomu` の先読みに入れる
- 数・大きさ・秒は `<人物>Enshutsu` の頭の定数にまとめ、本人の感想ですぐ変えられるようにする
- 見た目のモジュールに spec は書かない（AGENTS.md）

## 素材を作る

### 粒の絵（文字・音符・炎など）

1. Codex（astra low、`-s workspace-write --skip-git-repo-check`）に、**真っ黒の背景に白だけ**で、2×2 か 4×4 の格子に 1 マス 1 つ描かせる。「マスの縁から 15% 以上あける」「触れない」「格子の線・影を描かない」と書く。保存先は `~/musou-work/props/<名前>/`
2. 格子に整えて、縁か色を付ける。文字と音符は白地に濃い縁（色は粒の側で掛ける）、炎は明るさから色を付ける

```bash
/opt/homebrew/bin/python3.11 .agents/skills/ranbu-enshutsu/scripts/koushi_e.py ji_raw.png ji16.png --masu 4 --fuchi 24,16,34
```

```bash
/opt/homebrew/bin/python3.11 .agents/skills/ranbu-enshutsu/scripts/koushi_e.py hi_raw.png honoo4.png --masu 2 --iro 10,40,170 70,190,255 255,255,255
```

3. 一緒に出る `_mi.jpg` を見て、字形と余白を確かめる
4. `open_cloud_invoke` の POST `/assets/v1/assets` で **`assetType: "Image"`** として上げる。`Decal` だと絵の欄で読めない
5. `ArashiDogu` に 1 行足す（絵の ID・1 辺のコマ数・格子の種類）

組み込みの `fire_main.dds` は橙の絵で、青を掛けると茶色に濁る。橙でない炎は絵を作る。

### メッシュ（釘など）

本人の Chrome の Meshy で作る（手順はメモの `models-via-meshy-direct`）。

1. 画像（Nano Banana Pro）で「その物だけ・白背景・太めで単純な形」の元絵を作る
2. 「画像から 3D」を色付き・ローポリなしで作る
3. リメッシュの「カスタム」で面数を下げる（0 クレジット）。釘は 600 面で形も色も崩れなかった。80 本出す物は 300〜600 面を狙う
4. GLB を落として `~/musou-work/props/<名前>/model.glb` へ移し、`assetType: "Model"` で上げる
5. `insert_asset` で Edit に入れ、MeshId と ColorMap を読んだら**すぐ消す**。プレースに残さない
6. `src/shared/KataMesh.luau` の `HYO` に足す。元の部品はサーバーの `KataMeshService` が起動時に作る

`~/musou-work/props` は Roblox への登録が許可済み。許可の無いフォルダは本人に頼み、写して回避しない。
登録したら、ID・何の絵か・元の絵を Issue に書く。酒・タバコなどが写る絵は上げない。

## 実画面で見る

Studio の決まり（AGENTS.md）に従い、Edit を確かめてから自分の短いテストプレイで録る。
`rokuga.py` は `ugoki-motion` の道具。乱舞は長いので `--byo 6.5` にし、溜めを飛ばして 3 コマおきに並べる。

```bash
python3 -B .agents/skills/ugoki-motion/scripts/rokuga.py --studio <id> --stage Iga4 --tag r1 --camera futsu --kazu 1 --byo 6.5 --kara 20 --tobi 3 --zentai KariSeori:SeoriRanbu
```

壁ぎわに出る将はカメラが壁に埋まる。`--zurasu KariIchiya:0,0,28` で立つ所をずらす。

見る所:

- 一目で何か分かるか（棒・白い筒・ちらつきに見えないか）
- 1 回目の当たりから円が埋まっているか
- 重なった所が白く飛んでいないか。飛ぶなら `LightEmission` を 0 にし、薄い色を掛け、数を減らす
- どのコマでも自分の体の場所が分かるか
- 絵がぼやけた・灰色のコマが無いか（読み込みの遅れ）

`rokuga.py` は下忍を隠し、AI を止め、カメラを固定する。通常プレイの人混みで見たことにはならない。

## 重さを測る

上限は `Config.Omosa`（1 フレームに部品 120・2 ms）。**録画なしで、普段と低画質の両方を 3 回以上測る。**

```bash
python3 -B .agents/skills/ranbu-enshutsu/scripts/omosa.py --studio <id> --stage Iga4 KariKuon:KuonRanbu
```

画質ごとの最大、山が出た秒、終わった後に残った部品、途中で将を消した後に残った部品を出し、画質を元へ戻す。

- **超えたら、削る前に山の秒を見る。** 久遠は低画質で 3.0 ms あった。着弾の炎や札の書き換えを先に削っても下がらず、山は乱舞が終わった後の一斉の `Destroy` だった。片付けを分けたら 0.9 ms になった
- 山が締めの瞬間なら、着いた所の粒を次のフレームへ回す
- 最中がずっと高いなら、変わらない値を毎フレーム書いていないかを見る
- 数えるのは Luau の処理と部品の数だけ。透明の重なりなど GPU の重さは出ないので、スマホ実機は別に確かめる

## 終わりに

- ローカルの確認 → commit → push → CI（AGENTS.md）
- Issue に、前後の画・重さ・素材の ID・確かめていないことを書いて閉じる
- 本人には動画を渡す。静止画では降り方や回り方が伝わらない。多すぎた時に減らせる値も一言添える
