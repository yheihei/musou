---
name: meshy-character
description: musou のキャラクター（上忍・首領・NPC・操作キャラクター・下忍）の 3D モデルを、元の絵から三面図を作って Meshy（本人の Chrome の画面。前は fal）でモデル・リグまで作り、Open Cloud で上げて型紙にするときに使う。下忍のクランの色違いも作る。体つきの基準は今のカルマで、作ったモデルや既存の体の頭の大きさ・体の太さ・全高を測って直すときにも使う。
---

# 三面図から Meshy でキャラクターを作る

元の絵 → 正面・背面・側面の図 → Meshy でテクスチャ付きのモデル → リグ → 頭と体の直し → Open Cloud で上げて型紙、までを Claude が進める。
モデルとリグは Meshy の画面で作る（本人 2026-12-07「今後はfalではなく、Meshy直接で」）。手順は「3-0. Meshy の画面で作る」と「6-0. 画面操作なしで取り込む」。
3・4 節の fal の手順は、その前の体の記録と、道具の前提（骨組み）を知るために残してある。モーションの公開だけは人の手が要る。

参考にした記事（開発者が購入。リンクのみ記載し、中身は書き写さない）
https://brain-market.com/u/haru_mv/a/b1ATN5QjMgoTZsNWa0JXY
記事はブラウザの Meshy で作る。ここでは同じ流れを fal の API と CLI の画像生成に置き換えている。

## 前提

- fal の呼び出しは、fal の MCP か `FAL_KEY` を使う（`docs/design.md`「Meshy と fal」）。`FAL_KEY` が無いシェルでは `zsh -ic '...'` の中で実行する
- fal での生成に、1回ごとの開発者の承認は要らない。値段の確認も挟まない
- fal の残高が尽きると、どの窓口も 403「User is locked. Reason: TOP_UP.」で止まる（2026-10-13、5体目の途中で尽きた）。
  チャージは開発者の作業で、Claude からはしない。止まった段階と request_id を issue に書いて渡す
- 作業用の場所は `$HOME/musou-work/characters/<キャラクター ID の小文字>/`。リポジトリと `~/Documents/yhei`（Obsidian の vault で、画像が外へ上がる）には置かない
- 生成物（png・glb・fbx）はリポジトリに入れない。リポジトリに置くのは型紙（`assets/karada/<キャラクター ID>.rbxmx`。ADR 0007）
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
- 頭の大きさの指示は、頭の上に立つ団子・髷・ポニーテール・リボンを除いた頭で書く。「除いて約 35%」だけだと大人の頭身になることがある（令）。そのときは「約 3 頭身」と書き足す
- 背面は、正面と側面の 2 枚を添付して作ると、後ろ髪と結び目が側面とそろう（咲耶の 2 枚目から）
- 背中の荷物、長く垂れた布、背中の大きな結び目は省く。腕と胴、脚の間がはっきり分かれるようにする

### 作り方（どれか1つ）

1. Codex の画像生成（既定。顔グラフィックと同じ経路）

   ```bash
   { echo "画像生成で1枚作り、作業用の場所に front.png として保存する。"; cat "$SKILL/references/view_front.txt"; } > "$WORK/prompt_front.txt"
   codex exec -m gpt-6.3-astra -c 'model_reasoning_effort="low"' --skip-git-repo-check -C "$WORK" -s workspace-write \
     --add-dir "$HOME/.codex/generated_images" -i "$WORK/source.png" - < "$WORK/prompt_front.txt"
   ```

   - モデルは Astra 6.3、推論は `low`（2026-12-14 本人の指示）。ほかのモデルで代えない
   - `codex` 0.170.0 では「model is not supported」で落ち、0.177.1 で通った。PATH の `codex` が古いときは ChatGPT アプリの中の `/Applications/ChatGPT.app/Contents/Resources/codex-cli/bin/codex` を使う
   - 画像生成に渡せる参考画像は 1 回 5 枚まで。6 枚以上を添付すると Codex が 2 枚を 1 枚につないで渡し、隣の人物の衣装が混ざることがある（石舟斎に金鬼の毛皮が付いた）。人物が多い絵は、できた絵と直す人物の原画だけを添付して直す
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

## 3-0. Meshy の画面で作る（今の作り方。#589 ゴコウで通した）

クレジットの消費・モデルのダウンロード・Roblox への登録は、始める前に会話で本人の了承を取る（使う見込みのクレジット、落とす物、上げる物を書く）。
クレジットの購入・プランの変更・ログインはしない。足りなければ止めて ask。

1. 本人の Chrome（Claude in Chrome）で `meshy.ai/workspace` を開き、ログイン済みかと残りのクレジットを読む
2. 体: 「画像から 3D」のマルチビューに 正面・側面・背面 を枠の名前どおりに入れ、標準の解像度・テクスチャありで生成する（35 クレジット）。
   ファイルを渡す時に作業用の場所が拒まれたら、そのフォルダを会話に足してもらう（`request_directory`）
3. 小物（武器）: 公式の絵を添えて Codex に「武器 1 つだけ・白背景・真横・縦向き」の絵を作らせ、「画像から 3D」で生成する（30 クレジット）
4. 四方から見て崩れが無ければリメッシュする（0 クレジット、三角面。上忍・首領・操作キャラは 10K、武器は 3K）。色は残る。元は 20 万〜85 万面なので、リメッシュしないと Roblox に入らない
5. 体は アニメーション化 → リギング → ヒューマノイド（0 クレジット）。走りの動きで崩れを見て、FBX（MeshyRig・リグドキャラクターをオン）と GLB を `$WORK/web/` に落とす。武器は GLB を落とす。
   形式を FBX に変えるとリグの種類が Mixamo に戻るので、落とす直前に MeshyRig を選び直す
6. 一覧は新しい物が左上に入って並びがずれる。落とす前に面数を読み、リメッシュの後の物を開いているかを確かめる（#589 で元の 19.7 万面を開いた）。終わったらタブを閉じ、残りのクレジットを記録する

画面のリグは fal のリグと、骨の軸まわりの向き・単位・指と髪の骨が違う。そのまま型紙にすると公開済みのモーションがねじれるので、fal の骨組みに組み直してから 5 節へ進む。

```bash
# 組み直す（最後が ALL OK になること）。書いた FBX が、この後の道具が読む元になる
python3 -I "$SKILL/scripts/web_rig_fal.py" "$WORK/web/rig.rigged_character_fbx.fbx" "$WORK/rig.rigged_character_fbx.fbx"

# 肩の骨が大きく開いている時（ネムは 29 度）は、台の体の傾きへ合わせて組む。つま先の骨が無いリグは自動で補う
python3 -I "$SKILL/scripts/web_rig_fal.py" --kata "$WORK/web/rig.rigged_character_fbx.fbx" "$WORK/rig.rigged_character_fbx.fbx"

# ほかの体と骨の軸の開きを比べる。#589 は肩が 22 度で、fal どうしの最大 16.3 度を超えたが、走り・のけぞり・倒れで崩れは見えなかった
python3 -I "$SKILL/scripts/web_rig_fal.py" --kurabe "$WORK/rig.rigged_character_fbx.fbx" "$HOME/musou-work/characters/jin/rig.rigged_character_fbx.fbx"

# 並べて描く道具・目の高さの道具が色を読む GLB
python3 -I "$SKILL/scripts/web_rig_fal.py" --glb "$WORK/web/rig.rigged_character_glb.glb" "$WORK/rig.rigged_character_fbx.fbx" "$WORK/rig.rigged_character_glb.glb"
```

## 3. モデルを作る（fal。前の作り方）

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

モデルの生成は 2〜13 分かかる（2026-11-18 の岩爺は約 13 分）。Bash の待ちは 10 分で切れるので、`nohup zsh -ic '…' >> "$WORK/requests.txt" 2>&1 &` で切り離して待つ。
待ちが切れても投入し直さない（もう 1 回分の費用がかかる）。`requests.txt` の request_id で待ち直す。

```bash
python3 "$SKILL/scripts/fal_meshy.py" resume --out "$WORK" --stage model --request-id <request_id>
```

`model.thumbnail.png` を Read で見て確かめる。形が崩れたら、上から順に試す。

1. 同じ入力でもう一度作る（結果は毎回変わる）
2. `--pose a-pose` にする
3. 側面図を外し、正面と背面の2枚にする
4. 正面図だけにする（`meshy/v7.1/image-to-3d`）
5. 三面図の側を直す（布や髪が腕と胴をつないでいる絵は崩れやすい）

## 4. リグとモーションを付ける（fal。前の作り方）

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
- 敵軍の下忍の赤い体（`GeninTeki`。#578）の絵は `--clans teki=TekiGenin` で作る（`Colors.TekiGenin` を読み、`genin_teki/` に出す）。メッシュは伊賀と同じなので、`texture.jpg` だけを上げて型紙の `TextureUri` を替える
- 伊賀はほぼ黒の元の紺で決まり（本人 2026-11-03）。元の FBX（`rig.rigged_character_fbx.fbx`）の絵のまま使う。`genin_iga.fbx` と、それから作った `head_kogata/s060_h/rig.fbx` の絵は前の明るい青なので、取り込んだら型紙の `TextureUri` を `107733846550777` に直す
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

大きさは全高でなく目の高さで決める（本人の 2026-11-03）。全高は髪やツノの先まで含むので、全高をそろえると髪が高いほど体が小さくなる。目の高さは `me_takasa.py` の線で読む。全高 5 で読んだ値が E なら、`ImportScale` は `karada_kijun.py` の値 × 4.0 / E、全高は 5 × 4.0 / E。全高 5 で取り込んだ体は、本人が言うまでそのまま（目の高さは石舟斎 3.64、ハヤテ 3.81、カルマ 3.84、金鬼・下忍 3.96、刃 4.02、酉花 4.07）。

| 項目（頭高比・頭面積・太さは全高 5 に直したときの値。女性キャラの標準だけ実寸） | 基準 | 扱い |
|---|---|---|
| 目の高さ | 4.0 スタッド | 新しい体と作り直す体はこれにする。背が伸びる分の太さは `body_hosoku.py` で細くし、頭は `head_kogata.py` で縮めて保つ（そのまま拡大すると本人の言う「体格が良くなる」） |
| 頭高比（髪込みの頭の高さ ÷ 全高） | 0.40 | これ以下にする |
| 頭面積（正面の塗りつぶし） | 2.52 | これ以下にする。とがった髪は幅と高さのわりに小さく、頭巾の丸い頭は大きく出る |
| 胴・腕・脚の太さ | 0.97・0.39・0.63 | 目安。アウン（1.14・0.53・0.72）とアトザ（1.22・0.56・0.88）は本人が「体は問題ない」とした。元の絵が大柄なら太くてよい |
| 女性キャラの標準（目の高さ 4.0 の実寸） | 股 2.51（±5%）、肩幅 0.94（±7%）、頭幅 1.55（±5%）、頭面積 2.27（±10%）、芯の頭高 1.35（参考）、芯の頭面積 1.64（参考）、胴 0.77（±5%）、腕 0.41（±5%）、脚 0.62（±5%） | 標準（PM 2026-12-08）。於兎・おえん・宇迦（#326 の後）の平均。幅は 3 人が入る広さ。これから作る女性の体を寄せる的で、今いる体の外れは直さない。芯（耳・リボン・細い髪を落とした頭）の 2 項目は参考で、合否に入れない。外れてよい人物は karada_kijun.json の sabun に理由と書く |

```bash
# 倍率ごとの値と、基準に入る最初の倍率を見る
python3 -I "$SKILL/scripts/karada_kijun.py" --kouho "$WORK/rig.rigged_character_fbx.fbx"

# 頭を縮める。verify の末尾が ALL OK になること
mkdir -p "$WORK/head_kogata/s080"
python3 -I "$SKILL/scripts/head_kogata.py" build "$WORK/rig.rigged_character_fbx.fbx" "$WORK/head_kogata/s080/rig.fbx" 0.80
python3 -I "$SKILL/scripts/head_kogata.py" verify "$WORK/rig.rigged_character_fbx.fbx" "$WORK/head_kogata/s080/rig.fbx" 0.80

# 体を細くするときだけ。骨は動かさず頂点を骨の軸へ寄せる（カルマは胴 0.78、手足 0.70）
python3 -I "$SKILL/scripts/body_hosoku.py" "$WORK/head_kogata/s080/rig.fbx" "$WORK/head_kogata/s080_h75/rig.fbx" 0.78 0.70

# 太くするときは 1 より大きい値。7 つ目に脚の値を書くと、手足の値は肩と腕だけに掛かる（胴 手足 首 手 脚）
python3 -I "$SKILL/scripts/body_hosoku.py" "$WORK/taikei/a/rig.fbx" "$WORK/taikei/rig.fbx" 1.12 0.82 1.0 1.0 0.96

# 頭身を下げるときだけ。脚の骨（腿とすね）を k 倍に縮める。目の高さを保つので、頭・胴・腕は大きく太く見えるようになる
python3 -I "$SKILL/scripts/ashi_mijikaku.py" "$WORK/taikei/h/rig.fbx" "$WORK/taikei/a/rig.fbx" 0.75

# 髪が肩の近くまで下がる体（ボブ・鉢巻の結び・長い毛先）は、頭でない骨の重みを数える。OUT を渡すと髪の重みだけを頭の骨へ付け直す
# （#621。於兎と宇迦は腕と肩の重みが混ざり、腕を振るたびに髪が最大 2.6〜3.2 倍に伸びていた。ネムは最大 0.04 で直しは要らない）
python3 -I "$SKILL/scripts/kami_omomi.py" "$WORK/taikei/rig.fbx" "$WORK/taikei/kami_omomi/rig.fbx"
# 取り込み済みの体は、6-0 の 1 で上げて LoadAsset で MeshId を読み、大きさと骨が型紙と同じなら型紙の Attribute MeshUri だけを替える
# （貼り絵は元のまま。例 ~/musou-work/qa/r-1224a/sashikae.py）

# カルマと並べて描く（カルマは自動で入る）。front.png と q34.png を本人に見せて倍率を決める
python3 -I "$SKILL/scripts/karada_narabi.py" "$WORK/narabi" "候補0.80=<id>:<id>/head_kogata/s080/rig.fbx" "今=<id>"

# 決めたあとの値を確かめる
python3 -I "$SKILL/scripts/karada_kijun.py" "$WORK/head_kogata/s080/rig.fbx"
```

女性キャラは、カルマではなく「女性キャラの標準」と実寸で比べる（#396。本人 2026-12-07「女性キャラたち並べて標準的な体型をきめたいね」）。新しく作る女性キャラも、この標準に寄せて作る。

- 標準は、これから作る女性の体（#408 の弁天・凪紗・久遠・瀬織など）を寄せる的（PM 2026-12-08）。今いる 7 人（令・結・餡音・紫苑・咲耶と狐白・酉花・イズナ）の外れは直さず、項目ごとの差と理由を `sabun` に書いてある。直すのは本人が言った人物だけ（令は #397 で頭面積だけ入れた）
- 合否に入れるのは 股・肩幅・頭幅・頭面積・胴・腕・脚。芯の頭高・芯の頭面積は参考の値として表に出すだけ（json の `sanko`。外れの % が付かない）

```bash
# 実寸（目の高さ 4.0）で測って標準と並べる。@ の後ろは型紙の ImportScale。外れた項目に（中心からの %）が付く。--md で issue に貼る表
python3 -I "$SKILL/scripts/karada_kijun.py" --kijun josei "於兎=$C/oto/taikei/sakuya_awase/rig.fbx@0.039620" "令=$C/rei/kogata-1229/s0665/rig.fbx@0.036240"

# 頭の倍率ごとの実寸（渡した FBX の頭に掛ける倍率。目の高さ 4.0 を保つ ImportScale も出る）
python3 -I "$SKILL/scripts/karada_kijun.py" --kijun josei --kouho "$C/rei/kogata-1229/s0665/rig.fbx@0.036240"

# 目の高さをそろえた実寸で並べて描く（全員に @ImportScale。カルマは入らない）
python3 -I "$SKILL/scripts/karada_narabi.py" --retsu 5 "$WORK/narabi" "於兎=oto:oto/taikei/sakuya_awase/rig.fbx@0.039620" "令=rei:rei/kogata-1229/s0665/rig.fbx@0.036240"

# 基準の値を変えたら、表の行を作り直して照らす
python3 -I "$SKILL/scripts/karada_kijun.py" --kijun josei --gyo
python3 -I "$SKILL/scripts/karada_kijun.py" --kensa
```

- 基準の値（カルマも女性の標準も）は `scripts/karada_kijun.json` にだけ置く。上の表の行は `--gyo` の出力を写したもので、`--kensa` が同じかを見る。道具に人物ごとの分岐は無い
- 標準から外れてよい人物（絵が大柄・耳や髪の飾り）は、同じファイルの `sabun` に `{"hito": "<札>", "komoku": "<項目>", "sa": <中心に足す値>, "riyu": "<理由>"}` を足す。札が同じ行だけ中心がずれ、理由が行の終わりに出る。札は `sabun` の `hito` と同じ字で渡す（令・結・餡音・紫苑・咲耶・酉花・イズナ）
- 実寸の項目は 股（`Hips` の骨の高さ）・肩幅（左右の `Arm` の骨の間）・頭幅・頭高・頭面積・胴・腕・脚。「芯」は頭の正面の塗りから半径 0.45 の円が入らない出っ張り（耳・リボン・細い髪・小さい団子）を落とした頭。幅 0.9 を超える団子（令）と背中へ広く下ろした髪（イズナ）は落ちないので、芯の値は図と一緒に読む。団子が円より細くなる倍率で芯の値が段になって下がる
- 測る FBX は取り込み済みの版にする。型紙の部品の大きさ（`size`）と FBX の頂点の幅・高さ・奥行きが同じなら同じ版（2026-12-07 に女性 10 人で一致。令は `kogata-1229/s0665`、咲耶は `kogata-1229/s0756`（どちらも 2026-12-29）、結・餡音・紫苑は `head_kogata/s090`、おえんは `taikei/sakuya_awase`、於兎・宇迦は髪の重みだけを直した `taikei/kami_omomi`（#621。頂点は `sakuya_awase` と同じ）、イズナは `head_kogata/s090`、酉花は元のまま。狐白は咲耶と同じメッシュで、狐面は咲耶の頭と同じ倍率で縮める）
- `karada_narabi.py` の札に候補を書かないと、頭を縮める前の GLB の形で描かれる。今の体を描くときも取り込み済みの FBX を候補に書く
- 女性の頭の大きさはシャオランと於兎にそろえる（本人 2026-12-29）。あごから頭頂（耳・結い髪・団子は数えない）が約 1.35、こめかみの幅が約 1.25（目 4.0 の実寸）。「芯の頭高」は結い髪や団子まで数えて大きく出るので、頭だけを目盛りつきで描いて読む（例 `~/musou-work/characters/_tools_1229/kao.py`、候補の並べは `kouho.py`）
- 酉花は全高 5 で取り込んだ体（目の高さ 約 4.07）なので、目 4.0 にそろえた値は実寸の 0.98 倍

- 細い・脚が長いと言われたら、太さの前に頭身を比べる（本人 2026-12-06「そもそも頭身がちょっとちがうのかね」）。型紙の `ImportScale` で実寸（目 4.0）に直し、股の骨の高さ・頭幅・肩幅を並べる。咲耶は股 2.31・頭幅 1.63・肩幅 1.00、作ったままの於兎・おえん・宇迦は股 2.66〜2.75・頭幅 1.25〜1.46・肩幅 0.77〜0.87 だった（三面図が約 4 頭身で出ていた）。順は 頭（`head_kogata.py`）→ 脚（`ashi_mijikaku.py`）→ 太さ（`body_hosoku.py`）
- `ashi_mijikaku.py` は膝・足首・爪先の骨の位置も動かす（回転は変えない）。脚が縮むぶん目の高さが下がるので、`ImportScale` は 4.0 ÷（目の高さ − 足の裏）で求め直す
- 変えるのは頂点と頭の先の骨だけで、面・重み・UV・テクスチャは元のまま。骨の名前が同じなので公開済みのモーションはそのまま流せる
- 体が縮尺で大きくなるので、頭を縮めるほど腕の幅も広がる（刃は 0.80 倍で 4.26 → 4.57）
- クランの色違い（`genin_koga` など。`rig.rigged_character_fbx.fbx` が無い）は、`karada_narabi.py` と `me_takasa.py` が `<キャラ>.fbx` を元、`<キャラ>.glb` を色として読む（`"甲賀 0.60=genin_koga:genin_koga/head_kogata/s060_h/rig.fbx"`）。GLB・元・候補の頂点の数が合わなければ止まる

## 6-0. 画面操作なしで取り込む（今の作り方。#408・#589）

新しい資産を登録するので、本人の了承を取ってから進める。Studio は musou のプレースが Edit で開いていればよく、プレースには何も置かない。

1. 5 節で決めた FBX を `$WORK/<ID>.fbx` に写し、`open_cloud_invoke` の `POST /assets/v1/assets`（`assetType` は `Model`、`files` に `fileContent`）で上げる。武器の GLB も `Model`、顔の札の png は `Image`。`GET /assets/v1/operations/<op>` で asset ID と Approved を見る（`upload_image` は手元のパスを受け付けない）
2. 骨の一覧を書き出し、型紙を組む

   ```bash
   L=~/musou-work/qa/lune; D=~/musou-work/karada/<id>-dump; mkdir -p "$D"
   python3 -B ~/musou-work/karada/dump.py <asset ID> "$D/dump.txt"   # 23 行（部品 1・骨 22）
   $L run ~/musou-work/karada/sakuya-dump/mkrbxl.luau "$D/dump.txt" <ID> <ImportScale> ~/musou-work/karada/karada-<id>.rbxl
   $L run tools/karada/build ~/musou-work/karada/karada-<id>.rbxl <ID> <ID>
   ```

3. 武器は `InsertService:LoadAsset`（親なし。読んだら Destroy）で MeshId・TextureID・大きさ・頂点の形を読み、`Buki.mitame` に書く。Roblox に入ると GLB から Y 軸まわりに 180 度回っている。両手に持つ刃物は `boneNigiri` に右手の値を書き、`boneHidari` は `nigiriNoMount` で鏡にする（Kogatana）
4. つなぐ所: `Buki.luau`（ids・names・mitame・握り）、`assets/weapons/<武器>.model.json`、`Characters.luau`（teBuki・hidariBuki）、`Stages.luau` の karada、`KaoGraphic.luau`、`assets/faces/prompt.md`、`docs/map/`、`Config.luau` の `Seni.Ne`（倒れた寝姿の高さと傾き。行が無いと地面から 0.5 前後浮く）。最後に `grep -rn Seori src` のように前の人物の ID で引き、行の無い表が残っていないかを見る
5. テストプレイで見る: `SetMaxKotai 1` で下忍を減らして出撃 → `SetJoninAI false` → `WarpToJonin` → `DamageJonin <ID> 1 <プレイヤー名> Flinch`・`Knockback`（のけぞる・倒れる・起きる）→ 34 離れて `SetJoninAI true`（走る）。例 `~/musou-work/qa/r-1223b/goko3.py`。窓口で急に近くへ飛ぶと体が 1〜3 秒白い（絵の読み込み待ち）ので、色は 120 手前で待ってから近づいて見る
6. 寝姿は `DamageJonin <ID> 1 <プレイヤー名> Launch` で倒した骨の写しを横から撮り、頭・背・かかとの下端がそろう傾きと、地面に着く高さを決める。例 `~/musou-work/qa/r-1223b/goko5.py`（`"-3,0,3,6" 1` で傾きを振り、`"<傾き>" <高さ>` で確かめる）

## 6. Studio の画面で取り込む（前の作り方。モーションの公開は今もここ）

FBX の取り込みとモーションの公開は、画面では次の手順で行う。
Claude は、取り込むファイルのパスと手順を issue に「Studio での作業」として書いて渡す。

開発者がすること

1. 「ホーム」→「インポート」で本体の FBX を取り込む（検証用のプレースに入れるだけならアップロードは外す。骨の体の型紙にするときは入れたまま）
2. 「アバター」→「クリップ編集」でモーションの FBX を読み込み、「Roblox に公開」して ID を控える。次のモーションは新規作成から同じ手順
   - 読み込みは、ビューポートでモデルを選んでから「⋯」→「インポート」→「次のファイルから...」
   - 「設定をインポート」の「休息ポーズのリソース」は「アニメーション編集用リグ」にする。
     既定の「インポートされたリグ（回転ゼロ）」のままだと、モデルが仰向けに寝たまま動く（2026-10-13 ハヤテで確認）。リグタイプは「カスタム」のまま

Claude が `execute_luau` で整えること（取り込んだ後）

- FBX はそのままだと巨大なので、`Model:ScaleTo()` で縮める。記事の値は 0.038。目の高さを 4.0 スタッドにする（5 節。全高で 4.5 前後だと酉花より小さく見えた。ADR 0007）
- `MeshPart` は `CanCollide`・`CanTouch` を false
- 不要な `InitialPoses` フォルダを消す。明るすぎるときは `SurfaceAppearance` の `Color` を 190, 190, 190 にする
- モーションはクリップを切らずに丸ごと公開する（行動に使う区間は `MeshySources` に置き、コードで切り出す）
- 公開したモーションの ID は `src/shared/Motions.luau` の、そのクリップを使う項目すべてに入れる（窓口の `DumpMotions` で項目を確かめる）
- R15 の体（下忍の個体と、今の仮の見た目の操作キャラクター・上忍・首領）で流すモーションは、クリップ編集のクリップ（元クリップ）を残したまま、写しの Pose の移動にモデルの縮尺（上の `ScaleTo` の後の `Model.Scale`。刃は 1/34）を掛けたものを公開する（`kensho/meshy-rig` の `MeshyRig.scaleMoves`）。骨の体が流すものは元クリップのまま。#16 の PM判断 2026-10-29 15:45 の暫定の経路で、`docs/design.md` の「モーションの使い回し」。写しを公開する画面の手順はまだ確かめていない

### 骨の体を取り込む（本人が席にいれば Claude が進められる）

新しいメッシュをアップロードするので、本人の了承を取ってから進める。画面操作の承認が要るので、席を外している間は進めない。musou のプレースでは行わない。

1. `app_menu` の ファイル → 新規 で別のプロセスに `Place1` を開く。この窓は `app_*` から見えないので、NSRunningApplication で前面に出して全画面操作の許可をもらう（Studio のあるモニタへ `switch_display`）
2. インポート → Cmd+Shift+G で FBX のパス → インポートプレビューでクリップ（`rig_Armature|…|clip0|…`）のチェックを外す（残すとアニメーションの資産も 1 本上がる）。リグタイプがカスタムなのを見て「インポートする」
3. `list_roblox_studios` の `Place1` へ `execute_luau` で、モデルの名前をキャラクター ID にして `m:ScaleTo(<5 節で求めた ImportScale>)`
4. 名前をつけてファイルに保存で `~/musou-work/karada/` に rbxl を残す（Robloxに保存・公開は押さない）。pid を指して `terminate` で閉じる
5. `lune run tools/karada/build <rbxl> <モデルの名前> <キャラクター ID>` で型紙を書き出す。前の型紙と骨を比べ、差が腰の位置と `headfront` だけなのを確かめる
6. テストプレイで `DumpKarada` の大きさと画面を確かめる。`ReplicatedStorage.Yakusha` の写しをサーバーで並べ、`Root` を Anchored にして `PivotTo`、Ninja の待機（`10921155160`）を流すと全員を同じ姿勢で比べられる。上げた直後のメッシュは HTTP 502 で体が消えることがあり、次のテストプレイで出る。`Yakusha` に骨の体が無い人物（令・結・餡音・紫苑・咲耶・イズナは出撃前は仮の体。2026-12-07）は、ロビーで窓口 `SetKaradaDaiyaku <KanaOni か Jin> <型紙>` → `SetCharacter <名前> <同じキャラクター>` で操作キャラをその型紙の体で出し（`KanaOni` と `Jin` を交互に使うと出直す）、`Archivable` を立てて写しを取り、高い所に置いた台へ並べる（#396。`screen_capture` はクライアントで `FieldOfView` を 20 にして 45 離れると歪みが少ない。画面の GUI は撮る間だけ隠す）

## 7. 操作キャラクターにするとき

記事の手順は `Humanoid` の無い、`AnimationController` で動かすモデルまで。上忍・首領・NPC はこれで足りる。
操作キャラクターは R15 にせず、骨の体のまま出す（ADR 0007。#139・#141 の PM判断 2026-10-30）。骨・メッシュとテクスチャの ID・取り込み縮尺を持つ型紙を `assets/karada/<キャラクター ID>.rbxmx` に置き（重いメッシュとテクスチャはアップロード済みの資産を指す）、サーバーの KaradaService が組む。行動と奥義の ID は `src/shared/Motions.luau` の `BoneBukishu`・`BoneOugi` に入れる。
Meshy のモーションを R15 で流す経路は、#16 の PM判断（2026-10-29 15:45）で、縮尺を掛けた写しを公開する案 A に暫定で決まった（上の6の終わり）。

## 実績

過去の作成の記録（数値と作り直した理由）は [実績](references/jisseki.md)。

## 記録

作り終えたら、issue に次を書く。

- 使った三面図の作り方（Codex・fal・Gemini）と作り直した回数
- 使ったクレジット（fal なら request_id）、上げた資産の ID、三角形数、モーションの ID と名前
- 作業用の場所のパス（生成物そのものは貼らない）
