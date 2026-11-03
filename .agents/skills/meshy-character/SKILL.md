---
name: meshy-character
description: musou のキャラクター（上忍・首領・NPC・操作キャラクター・下忍）の 3D モデルを、元の絵から三面図を作って fal の Meshy でモデル・リグ・モーションまで作るときに使う。下忍のクランの色違いも作る。体つきの基準は今のカルマで、作ったモデルや既存の体の頭の大きさ・体の太さ・全高を測って直すときにも使う。
---

# 三面図から Meshy でキャラクターを作る

元の絵 → 正面・背面・側面の図 → Meshy 7.1 でテクスチャ付きのモデル → リグとライブラリのモーション、までを Claude が自動で進める。
Studio への取り込みとモーションの公開だけは人の手が要る。

参考にした記事（開発者が購入。リンクのみ記載し、中身は書き写さない）
https://brain-market.com/u/haru_mv/a/b1ATN5QjMgoTZsNWa0JXY
記事はブラウザの Meshy で作る。ここでは同じ流れを fal の API と CLI の画像生成に置き換えている。

## 前提

- fal の呼び出しは、fal の MCP か `FAL_KEY` を使う（`docs/design.md`「Meshy と fal」）。`FAL_KEY` が無いシェルでは `zsh -ic '...'` の中で実行する
- fal での生成に、1回ごとの開発者の承認は要らない。値段の確認も挟まない
- fal の残高が尽きると、どの窓口も 403「User is locked. Reason: TOP_UP.」で止まる（2026-10-13、5体目の途中で尽きた）。
  チャージは開発者の作業で、Claude からはしない。止まった段階と request_id を issue に書いて渡す
- 作業用の場所は `$HOME/musou-work/characters/<キャラクター ID の小文字>/`。リポジトリと `~/Documents/yhei`（Obsidian の vault で、画像が外へ上がる）には置かない
- 生成物（png・glb・fbx）はリポジトリに入れない。Git で管理するかは #139 の結論に従う
- `scripts/fal_meshy.py` は標準ライブラリだけで動く。手元の画像は data URI で渡すので、アップロードは要らない

```bash
SKILL=.agents/skills/meshy-character
WORK="$HOME/musou-work/characters/<id>"
mkdir -p "$WORK"
```

## 1. 元の絵を取る

NINJAMCP の `get_character_image` を `style = 2d` で呼び、`$WORK/source.png`（jpg のままでもよい）に保存する（顔グラフィックと同じ。`assets/faces/prompt.md`）。
NINJAMCP に無いキャラクター（NPC など）は、設定の文章から先に1枚の全身の絵を作る。
NINJAMCP の絵を1枚添付し、「絵柄の参考にだけ使い、別の無名のキャラクターを描く」と書くと、同じ絵柄で描ける
（下忍は刃の絵を添付し、装束の色・頭巾と覆面・武器なしを指示した。fal の画像生成の edit を指示文と添付だけで呼ぶ）。

## 2. 三面図を作る

正面・背面・側面（左）の3枚を作る。指示文は `references/view_front.txt`・`view_back.txt`・`view_side.txt`。
背面と側面は、正面図を1枚目に添付して作り、大きさと位置をそろえる。

決まりごと

- Tポーズ（腕を水平）。全身が入り、白い無地の背景
- 手に持つ物と武器は描かない。武器は別のモデルで手に付ける（#47）
- 背中の荷物、長く垂れた布、背中の大きな結び目は省く。腕と胴、脚の間がはっきり分かれるようにする

### 作り方（どれか1つ）

1. Codex の画像生成（既定。顔グラフィックと同じ経路）

   ```bash
   { echo "画像生成で1枚作り、作業用の場所に front.png として保存する。"; cat "$SKILL/references/view_front.txt"; } > "$WORK/prompt_front.txt"
   codex exec -m <画像生成を使えるモデル> --skip-git-repo-check -C "$WORK" -s workspace-write \
     --add-dir "$HOME/.codex/generated_images" -i "$WORK/source.png" - < "$WORK/prompt_front.txt"
   ```

   - モデル名は `assets/faces/prompt.md` に書いてあるものを使う
   - 背面は `back.png`、側面は `side.png` として保存させ、`-i "$WORK/front.png" -i "$WORK/source.png"` の順で添付する

2. fal の画像生成（Google の Nano Banana 2.1。Codex が使えないとき）

   ```bash
   python3 "$SKILL/scripts/fal_meshy.py" views --source "$WORK/source.png" --out "$WORK" --side
   ```

   `view_front.images.0.png`・`view_back.images.0.png`・`view_side.images.0.png` ができる。`front.png` などに名前を変えて使う。

3. Gemini の CLI で画像を作れる環境なら、同じ指示文と添付で作ってよい

### 確かめる

Read で3枚を開いて目で見る。次のどれかに当たれば、その1枚を作り直す。

- 正面と背面・側面で、頭のてっぺんと足の裏の高さがずれている
- 腕が水平でない、指が開いている、手に物を持っている
- 服の色や髪型が元の絵と違う、背景が白でない、影や文字がある
- 側面図で、体は正面のまま（両腕が左右に水平に伸びたまま）頭だけが横を向いている。このまま使うと、モデルの頭が横を向く。
  作り直すか、側面図を外して正面と背面の2枚でモデルを作る（石舟斎と下忍は2枚で崩れずに作れた。6体のうち2体でこの崩れ方が出た）

作り直さずに使ってよいもの

- 側面図が左右どちら向きでも、正面図の左右非対称な飾り（結び目など）と見える側が合っていればよい
- 背面図で結び目などが左右逆になったときは、背面図を左右反転して使う（`sips -f horizontal back.png`）。費用はかからない

## 3. モデルを作る

```bash
python3 "$SKILL/scripts/fal_meshy.py" model --front "$WORK/front.png" --side "$WORK/side.png" --back "$WORK/back.png" \
  --out "$WORK" --polycount 3000
```

- 窓口は `meshy/v7.1/multi-image-to-3d`。画像は最大4枚で、正面・側面・背面の順に渡す
- テクスチャ付き、三角形、Tポーズ。`model_type: lowpoly` は Meshy 7.1 では使えない
- 三角形数は Roblox の上限（メッシュ1つあたり2万）の内側で決める。指定は目安で、少し超える（刃で 10000 → 10,367）

| 対象 | `--polycount` |
|---|---|
| 下忍・NPC（同時にたくさん出る） | 3000 |
| 上忍・首領・操作キャラクター | 10000 |

`model.thumbnail.png` を Read で見て確かめる。形が崩れたら、上から順に試す。

1. 同じ入力でもう一度作る（結果は毎回変わる）
2. `--pose a-pose` にする
3. 側面図を外し、正面と背面の2枚にする
4. 正面図だけにする（`meshy/v7.1/image-to-3d`）
5. 三面図の側を直す（布や髪が腕と胴をつないでいる絵は崩れやすい）

## 4. リグとモーションを付ける

```bash
python3 "$SKILL/scripts/fal_meshy.py" rig --out "$WORK" --height 1.7 --anims 0,4,92
```

- 窓口は `fal-ai/meshy/rigging/multi-animation`。`model.json` のモデルの GLB を読み、ヒューマノイドのリグを入れる
- 1回で付けられるモーションは10個まで。歩きと走り（`basic_animations`）は別に付いてくる
- モーションの ID（0〜696）は Meshy のライブラリの表から選ぶ（https://docs.meshy.ai/en/api/animation-library）。名前と種類で探し、選んだ ID と名前を issue に残す
- ライブラリの表の各行のプレビュー（`https://cdn.meshy.ai/webapp-assets/feature-demo/animation/preview/biped/<名前>.gif`）を ffmpeg でコマに分けて並べると、動きを見比べて選べる
- musou の行動に使うクリップと区間は `src/shared/Motions.luau` の `MeshyClips`・`MeshySources` に書く。クリップの長さは応答の GLB のアニメーションの長さを読む
- できたもの: `rig.rigged_character_fbx.fbx`（Studio に取り込む本体）、`rig.animations.id<モーション ID>.animation_fbx.fbx`（モーションごと）、`rig.basic_animations.*`（歩きと走り）
- リグが入らないときは、腕と胴が離れていない三面図が多い。2 に戻って作り直す

### クランの色違い（下忍）

下忍は、伊賀（紺）の1体のテクスチャの装束の色だけを塗り替えて、甲賀・風魔・雑賀を作る。
4クランの形・リグ・テクスチャの貼り方がそろい、モデルとリグの生成は1回で済む。

```bash
python3 "$SKILL/scripts/clan_colors.py" --base "$HOME/musou-work/characters/genin_iga" --root "$HOME/musou-work/characters"
```

- クランの色は `src/shared/Colors.luau` の `Colors.Clan` から読む
- 塗るのは色相が青（200〜265 度）の装束だけで、肌・灰色の帯と腕の布・黒い線は残る。紺でない元から作るときは、スクリプトの色相の帯を直す
- 各画素の明るさの比で陰影を残し、装束の平均の色がクランの色になる
- できたもの: `genin_<クラン>/genin_<クラン>.fbx`（Studio に取り込む本体）・`.glb`・`texture.jpg`
- 埋め込みの画像を元と同じ長さの JPEG に差し替える（足りない分はコメント区画で埋める）。FBX と GLB の大きさも、画像のほかの中身も元と同じ
- モーションの FBX は伊賀のものを使う（骨は同じ）
- 見た目は GLB を model-viewer で並べて確かめる（2026-10-14 は内蔵ブラウザで正面・背面・側面を並べて撮った）

## 5. カルマを基準に頭と体を整える

作ったモデルは、Studio へ上げる前に今のカルマと比べて整える（本人の 2026-11-03）。
Roblox の Bone は拡大できないので、頭の大きさはゲームの中で変えられず、直すたびに新しいメッシュのアップロードが要る。

基準は頭と体を直した今のカルマ（`characters/karma/head_kogata/s060_h75/rig.fbx`、メッシュ `121965940934974`）。生成したままの頭の大きいカルマ（頭高比 0.528）とは比べない。

| 項目（全高 5 での値） | 基準 | 扱い |
|---|---|---|
| 全高 | 5 スタッド | 下忍のほかは全員同じ。下忍はカルマの目の高さの 3.85。`ImportScale` は全高 ÷ 縮める前の高さ。太さは縮尺で下げない |
| 頭高比（髪込みの頭の高さ ÷ 全高） | 0.40 | これ以下にする |
| 頭面積（正面の塗りつぶし） | 2.52 | これ以下にする。とがった髪は幅と高さのわりに小さく、頭巾の丸い頭は大きく出る |
| 胴・腕・脚の太さ | 0.97・0.39・0.63 | 目安。アウン（1.14・0.53・0.72）とアトザ（1.22・0.56・0.88）は本人が「体は問題ない」とした。元の絵が大柄なら太くてよい |

```bash
# 倍率ごとの値と、基準に入る最初の倍率を見る
python3 -I "$SKILL/scripts/karada_kijun.py" --kouho "$WORK/rig.rigged_character_fbx.fbx"

# 頭を縮める。verify の末尾が ALL OK になること
mkdir -p "$WORK/head_kogata/s080"
python3 -I "$SKILL/scripts/head_kogata.py" build "$WORK/rig.rigged_character_fbx.fbx" "$WORK/head_kogata/s080/rig.fbx" 0.80
python3 -I "$SKILL/scripts/head_kogata.py" verify "$WORK/rig.rigged_character_fbx.fbx" "$WORK/head_kogata/s080/rig.fbx" 0.80

# 体を細くするときだけ。骨は動かさず頂点を骨の軸へ寄せる（カルマは胴 0.78、手足 0.70）
python3 -I "$SKILL/scripts/body_hosoku.py" "$WORK/head_kogata/s080/rig.fbx" "$WORK/head_kogata/s080_h75/rig.fbx" 0.78 0.70

# カルマと並べて描く（カルマは自動で入る）。front.png と q34.png を本人に見せて倍率を決める
python3 -I "$SKILL/scripts/karada_narabi.py" "$WORK/narabi" "候補0.80=<id>:<id>/head_kogata/s080/rig.fbx" "今=<id>"

# 決めたあとの値を確かめる
python3 -I "$SKILL/scripts/karada_kijun.py" "$WORK/head_kogata/s080/rig.fbx"
```

- 変えるのは頂点と頭の先の骨だけで、面・重み・UV・テクスチャは元のまま。骨の名前が同じなので公開済みのモーションはそのまま流せる
- 体が縮尺で大きくなるので、頭を縮めるほど腕の幅も広がる（刃は 0.80 倍で 4.26 → 4.57）

## 6. Studio に取り込む（人の手が要る）

FBX の取り込みとモーションの公開は Studio の画面でしかできない。
Claude は、取り込むファイルのパスと手順を issue に「Studio での作業」として書いて渡す（10/27 までは週1回の Studio の確認にまとめる）。

開発者がすること

1. 「ホーム」→「インポート」で本体の FBX を取り込む（検証用のプレースに入れるだけならアップロードは外す。骨の体の型紙にするときは入れたまま）
2. 「アバター」→「クリップ編集」でモーションの FBX を読み込み、「Roblox に公開」して ID を控える。次のモーションは新規作成から同じ手順
   - 読み込みは、ビューポートでモデルを選んでから「⋯」→「インポート」→「次のファイルから...」
   - 「設定をインポート」の「休息ポーズのリソース」は「アニメーション編集用リグ」にする。
     既定の「インポートされたリグ（回転ゼロ）」のままだと、モデルが仰向けに寝たまま動く（2026-10-13 ハヤテで確認）。リグタイプは「カスタム」のまま

Claude が `execute_luau` で整えること（取り込んだ後）

- FBX はそのままだと巨大なので、`Model:ScaleTo()` で縮める。記事の値は 0.038。高さを測り、R15 と同じくらい（約5スタッド）にそろえる。頭だけ小さくした体も 5 にそろえる（4.5 前後だと酉花より小さく見えた。ADR 0007）
- `MeshPart` は `CanCollide`・`CanTouch` を false
- 不要な `InitialPoses` フォルダを消す。明るすぎるときは `SurfaceAppearance` の `Color` を 190, 190, 190 にする
- モーションはクリップを切らずに丸ごと公開する（行動に使う区間は `MeshySources` に置き、コードで切り出す）
- 公開したモーションの ID は `src/shared/Motions.luau` の、そのクリップを使う項目すべてに入れる（窓口の `DumpMotions` で項目を確かめる）
- R15 の体（下忍の個体と、今の仮の見た目の操作キャラクター・上忍・首領）で流すモーションは、クリップ編集のクリップ（元クリップ）を残したまま、写しの Pose の移動にモデルの縮尺（上の `ScaleTo` の後の `Model.Scale`。刃は 1/34）を掛けたものを公開する（`kensho/meshy-rig` の `MeshyRig.scaleMoves`）。骨の体が流すものは元クリップのまま。#16 の PM判断 2026-10-29 15:45 の暫定の経路で、`docs/design.md` の「モーションの使い回し」。写しを公開する画面の手順はまだ確かめていない

### 骨の体を取り込む（本人が席にいれば Claude が進められる）

新しいメッシュをアップロードするので、本人の了承を取ってから進める。画面操作の承認が要るので、席を外している間は進めない。musou のプレースでは行わない。

1. `app_menu` の ファイル → 新規 で別のプロセスに `Place1` を開く。この窓は `app_*` から見えないので、NSRunningApplication で前面に出して全画面操作の許可をもらう（Studio のあるモニタへ `switch_display`）
2. インポート → Cmd+Shift+G で FBX のパス → インポートプレビューでクリップ（`rig_Armature|…|clip0|…`）のチェックを外す（残すとアニメーションの資産も 1 本上がる）。リグタイプがカスタムなのを見て「インポートする」
3. `list_roblox_studios` の `Place1` へ `execute_luau` で、モデルの名前をキャラクター ID にして `m:ScaleTo(m:GetScale() * 5 / m:GetExtentsSize().Y)`
4. 名前をつけてファイルに保存で `~/musou-work/karada/` に rbxl を残す（Robloxに保存・公開は押さない）。pid を指して `terminate` で閉じる
5. `lune run tools/karada/build <rbxl> <モデルの名前> <キャラクター ID>` で型紙を書き出す。前の型紙と骨を比べ、差が腰の位置と `headfront` だけなのを確かめる
6. テストプレイで全高 5 と画面を確かめる。`ReplicatedStorage.Yakusha` の写しをサーバーで並べ、`Root` を Anchored にして `PivotTo`、Ninja の待機（`10921155160`）を流すと全員を同じ姿勢で比べられる。上げた直後のメッシュは HTTP 502 で体が消えることがあり、次のテストプレイで出る

## 7. 操作キャラクターにするとき

記事の手順は `Humanoid` の無い、`AnimationController` で動かすモデルまで。上忍・首領・NPC はこれで足りる。
操作キャラクターは R15 にせず、骨の体のまま出す（ADR 0007。#139・#141 の PM判断 2026-10-30）。骨・メッシュとテクスチャの ID・取り込み縮尺を持つ型紙を `assets/karada/<キャラクター ID>.rbxmx` に置き（重いメッシュとテクスチャはアップロード済みの資産を指す）、サーバーの KaradaService が組む。行動と奥義の ID は `src/shared/Motions.luau` の `BoneBukishu`・`BoneOugi` に入れる。
Meshy のモーションを R15 で流す経路は、#16 の PM判断（2026-10-29 15:45）で、縮尺を掛けた写しを公開する案 A に暫定で決まった（上の6の終わり）。

## 実績

- 2026-10-12 刃: 三面図（fal の Nano Banana、作り直し0回、背面図は左右反転）→ 1万三角形 → リグとモーション3つ。合わせて約6分。モデルの崩れなし
- 2026-10-13 刃のリグに、手裏剣セット・刀セット・奥義・下忍のモーション 39 本（10 本ずつ4回、1回 $0.08、各2〜3分）。作業用の場所は `characters/jin/motions/`
- 2026-10-13 酉花・石舟斎・金鬼・ハヤテ: 三面図（fal、4人並行で約2分、作り直し0回）→ 1万三角形（10,329〜10,414、各3〜5分）→ リグ（24 本、各1分前後）。
  ハヤテの腕の鷹と背中の刀は、三面図の指示で外れた。金鬼の毛皮の肩掛けは残ったが、モデルとリグは崩れなかった。
  石舟斎は側面図の頭だけが横を向いていて、1回目のモデルの頭が横を向いたので、正面と背面の2枚で作り直した。
  request_id はキャラクターごとの作業用の場所の `requests.txt`
- 2026-10-13 ハヤテを検証用のプレース（Baseplate）に取り込み、クリップ編集で 97 Left_Slash（3.17 秒）を流した。
  体の崩れや、腕と胴のつながりは見えなかった
- 2026-10-14 下忍: 伊賀の元の絵から三面図（fal、側面図は頭だけが横を向いたので外し、正面と背面の2枚）→ 3,129 三角形 →
  リグ（24 本）と下忍のモーション7本。生成は合わせて約5分。甲賀・風魔・雑賀は `clan_colors.py` でテクスチャを塗り替えた（約20秒、費用なし）。
  作業用の場所は `characters/genin_<クラン>/`、4クランを並べた画像は `characters/genin_iga/preview/genin_lineup.png`
- 2026-10-14 下忍の4クランを検証用のプレースに取り込んだ。塗り替えたテクスチャは4体とも別の TextureID で入った。
  4体を続けて取り込むと縦に積み上がる（縮尺と並びは `execute_luau` でそろえた）。クリップ編集で 219 Right_Hand_Sword_Slash を流し、
  開発者の感想は「良さげ」。読み込んだクリップは 46 コマ・1.5 秒で、GLB の長さ（1.533 秒）より 1 コマ短い
- 2026-11-03 アウン・アトザ: 三面図（fal、元の 2D と公式の 3D を添付、頭は髪込みで身長の約 4 割と指示。正面の指示で消したマフラーの端が側面に残ったので 1 枚作り直し）→ 1万三角形（10,363・10,355、約 4 分）→ リグ（24 本、約 3 分）。合わせて約 $2.20。頭高/身長は 0.472・0.434（指示なしのカルマは 0.528）
- 2026-11-03 カルマ・アウン・アトザの作り直し: 頭は `head_kogata.py` で FBX の頂点を縮め、カルマの体は `body_hosoku.py` で頂点を骨の軸へ寄せて細くした（骨は動かさない。どちらも `~/musou-work/characters/karma/head_kogata/tools/` で費用なし）。取り込みは Studio の別窓で、3 体で約 3 分
- 2026-11-03 刃・ハヤテ: 本人の「刃だけ頭がデカくてミニキャラっぽい」で測ると、全高は同じ 5 で、頭面積が 3.12・3.19（カルマ 2.52）だった。どちらも頭 0.80 倍で取り込み直し、頭面積 2.32・2.41。刃の胴・腕・脚はカルマとほぼ同じになった（0.96・0.42・0.66）。三面図の指示の「頭は約 35%」はこのあとに足した値で、まだ生成で試していない（約 4 割の指示で 0.472・0.434 になったので下げた）
- 2026-11-03 金鬼・石舟斎: 金鬼は頭 0.90 倍（頭高比 0.391・頭面積 2.30）、石舟斎は 0.80 倍（0.404・1.71）。石舟斎はとがった髪で頭高比が高いので、頭高比に合わせると面積は基準より小さくなる。手作りのクリップ（`kensho/meshy-rig/tools/ugoki`）は 1 スタッド = 34 で足を解いてあるので、`ImportScale` を変えると踏み込みの足が少し滑る計算（石舟斎で前進の約 8%。画面では未確認）
- 2026-11-03 下忍の伊賀・風魔: 本人の「頭でかくて邪魔」で測ると頭高比 0.513・頭面積 4.09。頭 0.60 倍（0.392・2.18）にして胴 0.86 倍・手足 0.70 倍で細くし（0.89・0.40・0.72）、全高は本人の「カルマの目の高さぐらい」で 3.85。新しい生成はなく費用なし。2 本の FBX は同じメッシュ ID になり、テクスチャだけ別に上がった

## 記録

作り終えたら、issue に次を書く。

- 使った三面図の作り方（Codex・fal・Gemini）と作り直した回数
- fal の request_id、三角形数、モーションの ID と名前
- 作業用の場所のパス（生成物そのものは貼らない）
