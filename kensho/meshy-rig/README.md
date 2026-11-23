# Meshy のリグと R15 の往復の検証用プレース（#16）

Adaptive Animation で、Meshy のリグ（骨）と R15 のあいだのモーションの往復を確かめるプレース。
musou のプレースとは別に作る。
2026-10-16 に、刃の GLB から組んだ骨で往復とも再生できた（下の「分かったこと」）。
2026-10-17 に本人が刃の FBX とクリップ4本を取り込み、`~/musou-work/meshy-rig/meshy-rig.rbxl` に保存した。
2026-10-29 に実FBX でも差の主な原因が Pose の移動の縮尺だと分かり、R15 へ流す経路は案 A（縮尺を掛けた写し）に暫定で決まった（下の「R15 へ流す経路」）。
2026-10-29 夜に、写しの `~/musou-work/meshy-rig/meshy-rig-torikomi.rbxl` へ、手裏剣セットと火遁のクリップ19本をクリップ編集で取り込んで保存した（下の「取り込みの手順」）。
2026-10-30 に、その写しから刃の骨の体の手裏剣セットと火遁の 20 本を公開した（下の「刃の骨の体のクリップを公開する手順」）。R15 用の写しはまだ公開していない。
刃を操作キャラクターとして出すのは、型紙（`assets/karada`）と公開した ID の通常の出撃（[ADR 0007](../../docs/adr/0007-meshy-player-characters-as-bone-bodies.md)）。
`tools/jin_bundle.luau` は、その導入と受け入れの手順ではない。既存の窓口 `SetMotion` を使う、テストプレイの中だけの任意の試験の資料（下の「一時のクリップに差し替える任意の試験」）。
このプレースは上書きしない（組み直すときは別の名前、道具は「道具を入れ替える」の手順で写しへ同期）。

## 作り方

骨とクリップのデータ（`server/MeshyRig/Jin.luau`）を、刃の GLB から作ってからプレースを組む。
Meshy の出力（`~/musou-work`）は Git に入れないので、`Jin.luau` も Git には無い（`.gitignore`）。
Git で持つかは #141 で決める。

```bash
python3 -I kensho/meshy-rig/tools/glb_to_luau.py ~/musou-work/characters/jin/rig.rigged_character_glb.glb ~/musou-work/characters/jin/motions/id004.glb ~/musou-work/characters/jin/motions/id219.glb ~/musou-work/characters/jin/motions/id179.glb ~/musou-work/characters/jin/motions/id182.glb ~/musou-work/characters/jin/motions/id007.glb ~/musou-work/characters/jin/motions/id189.glb ~/musou-work/characters/jin/motions/id003.glb ~/musou-work/characters/jin/motions/id219.glb@xz ~/musou-work/characters/jin/motions/id179.glb@xz ~/musou-work/characters/jin/motions/id182.glb@all ~/musou-work/characters/jin/motions/id007.glb@all ~/musou-work/characters/jin/motions/id189.glb@xz ~/musou-work/characters/jin/motions/id003.glb@xz > kensho/meshy-rig/server/MeshyRig/Jin.luau
```

`@xz`・`@all` を付けたクリップは `fukuro` で並べて見るためのもの。
`hikaku` は Luau の `MeshyRig.stripRoot` で腰を抜くので、`@` の指定によらず比べられる。

クリップのパスの後ろの `@xz` は腰の水平の移動を、`@all` は腰の移動をすべて抜く。
抜いたクリップの名前は `id182_all` のように後ろに付く（抜く前と並べて比べられる）。

```bash
stylua kensho/meshy-rig/server
selene kensho/meshy-rig/server
```

空のプレースから組み直すときだけ、取り込み済みのプレースと別の名前で書き出す。

```bash
rojo build kensho/meshy-rig/meshy-rig.project.json -o ~/musou-work/meshy-rig/meshy-rig-empty.rbxl
```

プロジェクトの床の `Position` は書き出されないので、床は中心が y=0、上の面が y=2 になる。
道具は、比べる場所の真下の床の上の面を光線で探して体を置く（`MeshyRig.ORIGIN` を入れると、その位置を使う）。

### 道具を入れ替える

取り込み済みのプレースの写しへ、`sync.project.json` で道具だけを同期する。
同期するのは `ServerStorage.MeshyRig`・`ServerScriptService.MeshyRigDemo`・`ReplicatedStorage.Shared` だけ。
Workspace と `RBX_ANIMSAVES` には触れない。
元の `meshy-rig.rbxl` は開かずに保全する（PM判断 2026-10-17）。

```bash
cp ~/musou-work/meshy-rig/meshy-rig.rbxl ~/musou-work/meshy-rig/meshy-rig-dogu.rbxl
```

```bash
rojo serve kensho/meshy-rig/sync.project.json --port 34873
```

1. 上の1つ目で写しを作り、Studio のメニューの「ファイル」→「ファイルから開く」で `meshy-rig-dogu.rbxl` を開く
2. `Jin.luau` がある作業ツリー（musou の main の作業ツリーにある）で、上の2つ目を起動する
3. 写しの Rojo の画面でポートを 34873 にして Connect を押し、変わるのが道具と `Shared` だけか確かめて受け入れる
4. テストプレイを始めて確かめる（同期した中身は、保存しなくてもテストプレイで動く）

- ポートを変えるのは、musou のプレースの Rojo（34872）と分けるため
- `MeshyRig` の知らない子は残す（`$ignoreUnknownInstances`）。`Jin.luau` の無い作業ツリーから同期しても、写しの `MeshyRig.Jin` は消えない
- 元の `meshy-rig.rbxl` は 2026-10-17 21:00 の保存のまま（SHA-256 `ea3619302fdc505ddb385c3cbffcbb2b60c3f4727289e6bf1ef9f807bff1a42a`）

## 中身

| 場所 | 中身 |
|---|---|
| `ServerStorage.MeshyRig` | 往路・復路・関節の対応づけ・見本の再生・下忍の項目の比較の道具 |
| `ServerStorage.MeshyRig.Jin` | 刃の骨 24 本と、クリップ 13 本（刃の攻撃 id004、下忍の6項目 id219・id179・id182・id007・id189・id003、腰の移動を抜いた id219_xz・id179_xz・id182_all・id007_all・id189_xz・id003_xz。10 コマ/秒） |
| `ServerStorage.RBX_ANIMSAVES["rig.rigged_character_fbx"]` | 本人がクリップ編集で読み込んだ刃のクリップ（id004・id182・id189・id003 と、取り込みのときの clip0）。保存先の名前は取り込んだときのモデルの名前で、`workspace.Jin.AnimSaves` から指す |
| `ReplicatedStorage.Shared` | musou の `src/shared`。比較（`hikaku`）が、下忍の区間（`Motions.luau`）・反応の秒数と軌道（`Config.luau`・`Trajectory.luau`）をゲームと同じ定義から引く |
| `ServerScriptService.MeshyRigDemo` | テストプレイを始めると見本を流す |
| Workspace | 床（上の面 y=2）、出現地点、取り込んだ刃 `Jin`（MeshPart 1・Bone 23、`Scale` 0.0294） |

musou の `default.project.json` には入れない。
CI が見る `src` の外に置いてあるので、手元で `stylua kensho/meshy-rig/server` と `selene kensho/meshy-rig/server` を通す。

## 使い方

Studio のメニューの「ファイル」→「ファイルから開く」で、上の「道具を入れ替える」で作った写し `~/musou-work/meshy-rig/meshy-rig-dogu.rbxl` を開く。
テストプレイを始めると、出現地点の前 18 スタッドの床の上に、左に刃の骨、右に R15 が並ぶ。
往路と復路を 6 秒ずつ交互に流す。
刃の骨は青い棒で、白い棒が顔の正面。
スクリプトから `AnimationRigData:LoadFromModel` が呼べないときは往路だけを流し、出力に理由を書く。

`orai`・`fukuro` は、前の見本を片づけてから同じ場所に2体を並べ直し、頭の上に名札を出す。
取り込んだモデル（`workspace.Jin`）を渡すと、刃の骨の代わりにそのモデルを左へ動かし、こちらへ向ける。
動かすのはテストプレイの中だけで、保存したプレースは変わらない。
高さが R15 の 0.8〜1.25 倍の外なら、R15 の高さに縮尺を合わせる。
`MeshyRig.clear()` は、動かしたモデルを元の場所・縮尺・固定に戻す。

出力の最後の行はカメラの1行で、クライアント表示のコマンドバーに打つと2体の全身が画面に収まる。
画角と画面の縦横比は、打ったクライアントで読む。
カメラを戻すときは `workspace.CurrentCamera.CameraType = Enum.CameraType.Custom` を打つ。

コマンドバーをサーバー表示にして（テスト > クライアント表示の切り替え）、次の行を打つ。

| 手順 | 期待動作 |
|---|---|
| `print(require(game.ServerStorage.MeshyRig).orai())` | 6 秒ほどで「往路（R15 のモーションを JinBones で流す…）」。待機は差の最大 33 度、走りは 27 度（10/16 の値） |
| `print(require(game.ServerStorage.MeshyRig).fukuro())` | 3 秒ほどで「復路（id004_Attack を R15 で流す…）」と「クリップ: 合成した刃の骨の値（Jin.luau の id004）」。差の最大 46 度、刃の骨の手足は最大 107 度動く |
| `print(require(game.ServerStorage.MeshyRig).fukuro(nil, "id182"))` | 「復路（id182_Shot_and_Blown_Back を R15 で流す…）」。R15 が後ろへ吹き飛ばされて倒れ、体が 17 スタッドほどずれる。クリップ名は `Jin` の 13 本のどれか |
| `print(require(game.ServerStorage.MeshyRig).fukuro(nil, "id182_all"))` | 同じ吹き飛びを、腰の移動を抜いて流す。R15 はその場で吹き飛ばされる姿を取り、体はずれない |
| `print(require(game.ServerStorage.MeshyRig).map(workspace.MeshyRigCheck.JinBones))` | 「JinBones の関節を 22/22 対応づけた（足りない骨: なし）」と「体の正面は、根元の部品 Root の -Z から 2 度」 |
| `print(require(game.ServerStorage.MeshyRig).hikaku("Knockback"))` | 下の「下忍の6項目をゲームの体の扱いで比べる」 |
| `print(require(game.ServerStorage.MeshyRig).clear())` | 「MeshyRigCheck を片づけた」。刃の骨と R15 が消える |

差は、関節から関節への向き（胴・上腕・前腕・太もも・すね）の角度で、5 つの時刻の平均と最大。
体つきが違う（刃は頭が大きく脚が短い）ので、0 にはならない。
`fukuro` は、R15 の腰（`LowerTorso`）の `HumanoidRootPart` からの離れと、腰の中心の床からの高さも書く。
立った姿の離れは 1 前後。

## 取り込んだ FBX で確かめる

2026-10-17 に本人が取り込んで保存した `Workspace.Jin` と、`RBX_ANIMSAVES["rig.rigged_character_fbx"]` の4本を使う。
取り込み直さずに、このプレースで確かめる。

### クリップの探し方

`fukuro(workspace.Jin)` と `hikaku(項目, workspace.Jin)` は、クリップ編集で読み込んだクリップを `ServerStorage.RBX_ANIMSAVES` の下から探す。

- 探す順は、モデルと同じ名前の保存先、モデルの `AnimSaves` が指す保存先、モデルを指す保存先、ほか（名前の順）
- 選ぶのは、クリップ ID の頭（`id004_` など）で始まる KeyframeSequence
- 2 Keyframes 未満か長さ 0 のもの（取り込みのときの clip0）は選ばない
- 出力の「クリップ」の行に、保存先・名前・Keyframe の数・長さと、見つけた保存先の種類
- 見つからないときの行は「クリップ編集で読み込んだものが無い。GLB の代替（Jin.luau の idNNN）を使う」
- `RBX_ANIMSAVES` は写さない・改名しない・消さない・書き換えない（流すのは親の無い写し）
- `fukuro` には KeyframeSequence を直接渡してもよい（`MeshyRig.savedClip(workspace.Jin, "id004")` で探したもの）

### Pose の移動と刃の縮尺（scalePose）

クリップ編集のクリップの Pose の移動は、刃の縮尺（`Scale` 0.0294、1/34）を掛ける前の値で入っている。
刃が自分で流すときは縮尺が掛かるが、`AnimationRigData` で R15 へ移すときは掛からない。
原本のまま R15 へ移すと移動が 34 倍で効き、R15 の腰が床の下へ沈む。
10/17 に R15 が比べる位置に見えなかった、最有力の候補（2026-10-29 に実FBX で主な原因と確かめた。下の「実FBX を musou のテストプレイで組み直して確かめた」）。
既定は原本のまま流し、10/17 の比べ方を変えない。
`{ scalePose = true }` を渡すと、Pose の移動に刃の `Scale` を掛けた写し（親なし・保存しない）を R15 へ移す。
刃自身には原本を流す。
R15 で流すクリップを公開するときも、この写し（`MeshyRig.scaleMoves`）にする（下の「R15 へ流す経路」）。

| 手順 | 期待動作 |
|---|---|
| `print(require(game.ServerStorage.MeshyRig).saves(workspace.Jin))` | 「クリップ編集の保存先 1 つ（探す順）」。`RBX_ANIMSAVES["rig.rigged_character_fbx"]`（Jin の AnimSaves が指す保存先）の下に5本。clip0 だけに「（選ばない）」 |
| `print(require(game.ServerStorage.MeshyRig).map(workspace.Jin))` | 「Jin の関節を 22/22 対応づけた（足りない骨: なし）」。体の正面のずれ 0 度 |
| `print(require(game.ServerStorage.MeshyRig).orai(workspace.Jin))` | 左に Jin、右に R15 が並んで、Ninja の待機と走りを流す。差の最大は待機 33 度・走り 27 度（10/17 の値） |
| `print(require(game.ServerStorage.MeshyRig).fukuro(workspace.Jin))` | 「クリップ: クリップ編集で読み込んだもの（RBX_ANIMSAVES["rig.rigged_character_fbx"] の id004_…、85 Keyframes、0.00〜2.80 秒。Jin の AnimSaves が指す保存先）」と「移動: Pose の移動はクリップのまま（原本…）」。差の値は 10/17 と同じ見込み（最大 159 度）。腰の離れが 3 を大きく超えて「腰が床の下に沈む」と出れば、R15 が見えない理由はこの移動 |
| `print(require(game.ServerStorage.MeshyRig).fukuro(workspace.Jin, nil, { scalePose = true }))` | 「移動: Pose の移動に Jin の Scale（0.0294）を掛けた写し（親なし・保存しない）で R15 へ移す」。差の最大が合成した骨の 46〜48 度に近く、左前腕の差が右前腕と同じ程度、腰の離れが 3 以下。R15 が Jin の右に立ったまま斬り下ろす。写しでも左前腕が 90 度を超えるなら、縮尺は原因ではない |
| `local M = require(game.ServerStorage.MeshyRig) print(M.fukuro(workspace.Jin, M.savedClip(workspace.Jin, "id004"), { scalePose = true }))` | 「クリップ: 渡された KeyframeSequence（RBX_ANIMSAVES["rig.rigged_character_fbx"] の id004_…、85 Keyframes、0.00〜2.80 秒）」。値は1つ前の行と同じ |
| `print(require(game.ServerStorage.MeshyRig).fukuro(workspace.Jin, "id219"))` | 「クリップ: クリップ編集で読み込んだものが無い。GLB の代替（Jin.luau の id219）を使う（…）」 |
| `print(require(game.ServerStorage.MeshyRig).clear())` | 「MeshyRigCheck を片づけ、Jin を元の場所に戻した」。Jin が保存した位置へ戻る |

### 取り込みの手順（2026-10-17 に済み。取り込み直すときだけ）

| 手順 | 期待動作 |
|---|---|
| 編集中に、ホーム > インポートで `~/musou-work/characters/jin/rig.rigged_character_fbx.fbx` を Rig Type Custom で取り込む（Roblox へのアップロードは外す） | workspace に刃の Model ができる。名前を `Jin` にする |
| コマンドバー（編集中）で `local m = workspace.Jin m:ScaleTo(m:GetScale() * 5 / m:GetExtentsSize().Y) m:PivotTo(CFrame.new(-12, 0, -12) * CFrame.Angles(0, math.pi, 0)) local cf, size = m:GetBoundingBox() m:PivotTo(m:GetPivot() + Vector3.new(0, size.Y / 2 - cf.Position.Y + 2, 0)) print(m:GetExtentsSize())` | 高さ（Y）が 5。刃が床（上の面 y=2）の上に、こちらを向いて立つ |
| アバター > クリップ編集で `Jin` を選び、「⋯」→「インポート」→「次のファイルから...」で `~/musou-work/characters/jin/motions/id004.fbx` を読み込む（「休息ポーズのリソース」は「アニメーション編集用リグ」） | 2.83 秒の Attack が入り、刃が両手で振りかぶって斬り下ろす |

クリップの取り込み（3行目）は、公開するだけなら要らない。GLB から同じものを組める（下の「GLB からクリップを組む」）。

保存先は、取り込んだときのモデルの名前で作られる（刃は `rig.rigged_character_fbx`）。
後でモデルの名前を `Jin` にしても保存先の名前は変わらないが、道具は `AnimSaves` からも探すので、そのままでよい。

2026-10-29 夜に、写しの `meshy-rig-torikomi.rbxl`（元の `meshy-rig.rbxl` を写したもの）へ、3行目の手順で次の19本を足した。
元の `meshy-rig.rbxl` は変えていない（SHA-256 は `ea36193…` のまま）。

| 項目 | クリップ |
|---|---|
| 手裏剣セットの通常攻撃 1〜6段 | id219・id240・id393・id216・id133・id397 |
| 手裏剣セットのチャージ攻撃 C1〜C6 | id206・id218・id422・id127・id238・id200 |
| ジャンプ攻撃・ガード・ガードの被弾・緊急回避・のけぞり・ダウン | id508・id138・id140・id384・id179・id190 |
| 奥義の火遁 | id132 |

- 保存先 `RBX_ANIMSAVES["rig.rigged_character_fbx"]` は 24 本（前からの clip0・id182・id189・id003・id004 と、足した19本）。名前は `id219_Armature|Armature|Right_Hand_Sword_Slash|baselayer` の形で、取り込むと自動で保存される
- 「休息ポーズのリソース」は取り込むたびに「インポートされたリグ（回転ゼロ）」へ戻る。設定の欄をスクロールして毎回「アニメーション編集用リグ」を選ぶ（拡大/縮小の単位 Stud・スケール係数 1.0 は既定のまま）
- クリップ編集を開いている間は Workspace に `RBX_MICROBONE_NODES` ができる。保存の前にクリップ編集を閉じると消え、刃は休息の姿勢に戻る
- 取り込むと FBX の横に `idNNN.fbm`（空のフォルダ）ができる
- 写しを開いたときに照明の移行（互換性照明からボクセル照明）の知らせが出た

### 保存したプレースを Studio なしで読む（`fbx_place.luau`）

保存したプレースの写しから、取り込んだ刃の骨とクリップ編集のクリップを読み出して、GLB と比べる。
元のプレースは渡さず、写しを渡す（rbxl は読むだけで書き換えない）。

```bash
mkdir -p ~/musou-work/fbx-check && cp ~/musou-work/meshy-rig/meshy-rig.rbxl ~/musou-work/fbx-check/
lune run kensho/meshy-rig/tools/fbx_place ~/musou-work/fbx-check/meshy-rig.rbxl > ~/musou-work/fbx-check/fbx.json
```

```bash
python3 -I kensho/meshy-rig/tools/glb_to_luau.py ~/musou-work/characters/jin/rig.rigged_character_glb.glb ~/musou-work/characters/jin/motions/id004.glb ~/musou-work/characters/jin/motions/id182.glb ~/musou-work/characters/jin/motions/id189.glb ~/musou-work/characters/jin/motions/id003.glb > ~/musou-work/fbx-check/Jin.luau
lune run kensho/meshy-rig/tools/fbx_place ~/musou-work/fbx-check/meshy-rig.rbxl ~/musou-work/fbx-check/Jin.luau
```

```bash
lune run kensho/meshy-rig/tools/fbx_place ~/musou-work/fbx-check/meshy-rig.rbxl ~/musou-work/characters/jin/motions
```

- 1つ目は、骨（名前・親・`Bone.CFrame`・根元の部品から見た休息の姿勢）と、クリップごとの各 Keyframe の Pose の JSON
- 2つ目は、GLB から作った骨とクリップとの比較の表（座標系・骨の対応・休息の姿勢・Pose の回転・Pose の移動の単位）
- 3つ目は、`Motions.luau` の `MeshySources` の項目ごとの、FBX の有無と取り込み済みかの表（Issue ごと）
- 比べる `Jin.luau` の置き場所は、プレースを組む `server/MeshyRig/Jin.luau` の外
- `--model=名前` で `Jin` 以外のモデル、`--clip=idNNN` で Pose の回転の表のクリップ（既定は id004）
- 保存先は、モデルを Value に持つ `RBX_ANIMSAVES` の ObjectValue（名前は取り込んだ FBX の名前のまま）

## 下忍の6項目をゲームの体の扱いで比べる（#88）

`hikaku(項目)` は、下忍の項目のクリップを、左に原本、右に腰の移動を抜いた版の R15 で流し、ゲームの体の扱い（`Hanno`）と時間どおりに比べる。
吹き飛びと打ち上げは、手裏剣セットの C1・C2 の強さで軌道を飛び、着地したら倒れて起き上がる。
倒れている間は根元の部品を仰向けに 90 度回し、起き上がりでは立った高さへ戻す（`Hanno` と同じ）。
クリップは区間の頭から等速で流し、区間の終わりの姿で残す（`EnemyService` の被弾の反応と同じ）。
段を移るときに重ねる秒数はゲームと同じ（吹き飛び・打ち上げからダウンへは `LandFade`、ほかは `ActionFade`）。

並べ方と表示は次のとおり。

- 出現地点の前 32 スタッドの床の上に、左に原本（橙）、右に除去版（青）
- 2体は右の攻撃元を向き、根元の部品の間 9 スタッドのまま左へ飛ぶ（横から見て、飛ぶ姿・接地・倒れ・起き上がりが重ならない）
- 薄い黄色の箱が根元の部品（当たり判定の位置）。腰がそこから離れたら二重移動
- 名札は体の最も高い点から 1.2 スタッド上。体には重ねない
- 腰が根元の部品から 20 スタッドより離れたときの名札は、根元の部品の上（離れを書く）
- 上の大きな名札に、今の段（何段目・段の名前・段の中の秒）と、流しているクリップの秒・見せる速さ
- 取り込んだモデルの置き場所は、比べる間だけ出現地点の後ろ 28 スタッド（`MeshyRig.clear()` で戻す）
- 4つ目の引数は見せる速さ（`0.25` か `{ speed = 0.25 }`）。測る値は止めた姿で測るので、速さによらない
- `{ scalePose = true }` で、クリップ編集のクリップを、Pose の移動に縮尺を掛けた写しで比べる（既定は原本のまま）
- カメラの1行の枠は、根元の部品と、そこから 20 スタッドまでの体と名札

段ごとに3つの時刻で、次の値を測る。

| 値 | 意味 | 印 |
|---|---|---|
| 腰のずれ | 腰（LowerTorso）の、根元の部品（当たり判定の位置）からの離れ。水平と縦 | 水平 1 スタッドを超えると「二重移動」 |
| 床から | 体の最も低い点の、床の上の面からの高さ | -0.3 より下で「沈む」、飛んでいないのに 0.5 より上で「浮く」 |
| 胴の傾き | 腰から頭への向きの、鉛直からの角度 | 135 度を超えると「二重回転」 |

| 手順 | 期待動作 |
|---|---|
| `print(require(game.ServerStorage.MeshyRig).hikaku("Knockback"))` | 10 秒ほどで、流れ（飛ぶ 0.26 秒 → 倒れる 1.00 秒 → 起き上がる 0.50 秒 → 待機）と段ごとの値。値は下の結果（合成した骨、5 コマ/秒で測ったもの）に近い見込み。2体が同じ流れを繰り返す |
| `print(require(game.ServerStorage.MeshyRig).hikaku("Knockback", workspace.Jin))` | 「クリップ Knockback・Down・GetUp」の3行が「クリップ編集で読み込んだもの」で、id182・id189・id003 の保存先・名前・Keyframe の数・長さと「Pose の移動はクリップのまま（原本…）」。値は下の 10/17 の実FBX と同じ見込み（飛ぶ段の水平のずれ 原本 450.85・除去版 0.20）。原本の名札が根元の部品の上に残って「腰が N 先」と出て、出力に「枠: 原本の腰が…」 |
| `print(require(game.ServerStorage.MeshyRig).hikaku("Knockback", workspace.Jin, nil, 0.25))` | 値は1つ前の行と同じ。2体が 0.25 倍の速さで流れ、上の名札の秒が 4 倍の時間をかけて進む |
| `print(require(game.ServerStorage.MeshyRig).hikaku("Knockback", workspace.Jin, nil, { speed = 0.25, scalePose = true }))` | 「クリップ」の3行に「Pose の移動に Jin の Scale（0.0294）を掛けた写し」。除去版の値は1つ前の行と同じ。原本の飛ぶ段の水平のずれが十数スタッド（合成した骨は 12.76）に収まり、2体の全身が枠に入る |
| `print(require(game.ServerStorage.MeshyRig).hikaku("Down", nil, { Down = "xz", GetUp = "xz" }))` | 抜き方を差し替えて比べる（`xz`・`all`・`pose`）。この行は PM判断の元の案（水平だけ）で、倒れる段が二重回転して沈む |

### 抜き方の既定

| 項目 | 抜き方 | 区間（`Motions.luau`） |
|---|---|---|
| Attack・Flinch | `xz`（腰の水平の移動） | 0〜1.533・0〜0.6 |
| Knockback・Launch | `all`（腰の移動をすべて。軌道はサーバー） | 0.95〜1.25・0〜1 |
| Down | `pose`（腰の移動と回転。仰向けの向きは `Hanno`） | 1.4〜2.233 |
| GetUp | `all`（腰の移動をすべて） | 1.2〜1.7 |

PM判断（2026-10-17）の案は、吹き飛び・打ち上げが全軸、ほかの4項目が水平だけ。
下の結果で、ダウンと起き上がりを水平だけにすると二重回転と沈みが出たので、ダウンを `pose`、起き上がりを `all` にし、吹き飛びと起き上がりの区間を状態の長さに収まる所へ直した。

### 結果（2026-10-17、合成した刃の骨、GLB の値を 5 コマ/秒にしたもの）

musou のテストプレイの中に道具を読み込んで測った（プレースは変えていない）。
まず PM判断の案（区間は直す前の 0.6〜2・0〜1.867）で測った。

| 段 | 原本 | 除去版（PM の案） |
|---|---|---|
| 吹き飛びで飛ぶ 0.26 秒（id182 の 0.60〜0.86 秒） | 腰が水平に最大 2.31 ずれる（二重移動）。胴の傾き 2〜11 度 | 全軸を抜くと 0.06。胴の傾き 2〜11 度 |
| 打ち上げで飛ぶ 0.83 秒（id007 の 0.00〜0.83 秒） | 腰が縦に -3.19〜+3.33 ずれる（軌道と二重）。胴の傾き 56〜91 度 | 全軸を抜くと縦 -0.22〜-0.10 |
| 倒れる 1.00 秒（id189 の 1.40〜2.23 秒） | 胴の傾き 174〜177 度（二重回転）、床から -5.7（沈む） | 水平だけ抜いても 174〜177 度（二重回転）、床から -2.3、水平のずれ 3.4 |
| 起き上がる 0.50 秒（id003 の 0.00〜0.50 秒） | 0.5 秒で切れた時点で胴が 47〜74 度傾いたまま。床から -1.8（沈む） | 同じ |

- 吹き飛びは、軌道が 0.26 秒で着地するので、クリップの 0.60〜0.86 秒しか流れない（後ろへ倒れる 1.0 秒より後は見えない）
- 倒れる段は、クリップ自体が胴を後ろへ約 90 度倒す（GLB の順運動学で 91〜95 度）ので、`Hanno` の仰向けの 90 度と重なる。
  縦の移動は、根元の部品が寝ているので水平の移動になる
- 腰の移動と回転を両方抜く（`pose`）と、倒れる段は水平のずれ 0.00、床から 0.11〜0.21、胴の傾き 78〜85 度になった
- 起き上がりは、ゲームの起き上がりの 0.5 秒に対してクリップが 1.87 秒あり、等速で流すと 27% で切れて待機へ戻る

直した後（吹き飛び 0.95〜1.25 秒、起き上がり 1.2〜1.7 秒、ダウン `pose`、起き上がり `all`）は次のとおり。

| 段 | 原本 | 除去版 |
|---|---|---|
| 吹き飛びで飛ぶ 0.26 秒（id182 の 0.95〜1.21 秒） | 腰が水平に最大 12.76 ずれる（二重移動） | ずれ 0.20。胴が 39 度から 76 度へ後ろへ倒れていく |
| 倒れる 1.00 秒 | 二重回転・沈む（上と同じ） | ずれ 0.00、床から 0.11〜0.21、胴の傾き 78〜85 度 |
| 起き上がる 0.50 秒（id003 の 1.20〜1.70 秒） | 水平のずれ 1.12、床から -0.73（沈む） | ずれ 0.04、床から 0.07〜0.24、胴の傾き 29 度から 12 度（待機へつながる） |

- 起き上がりを `xz`（縦を残す）にすると、床から -0.73〜-0.63 で沈んだ
- 倒れる段から起き上がる段へは、`Hanno` が根元の部品を仰向けから立った高さへすぐ戻すので、胴の傾きが 80 度前後から 29 度へ跳ぶ。
  なめらかにするには `Hanno` の起き上がりで根元の部品を寝た向きから起こす必要がある（ゲームの挙動の変更）

### 結果（2026-10-17、実FBX、PM が `RBX_ANIMSAVES.Jin` の一時の写しで測った、Pose の移動は原本のまま）

3段とも、クリップ編集で読み込んだもの（id182・id189・id003）が選ばれた。
腰のずれは水平の最大、床からは体の最も低い点の範囲（スタッド）。

| 段 | 原本 腰のずれ | 除去版 腰のずれ | 原本 床から | 除去版 床から |
|---|---|---|---|---|
| 飛ぶ | 450.85 | 0.20 | -107.41〜-36.83 | 1.61〜2.71 |
| 倒れる | 111.54 | 0.00 | -119.00〜-113.12 | -0.02〜0.12 |
| 起き上がる | 36.28 | 0.04 | -29.70〜-23.57 | -0.18〜0.01 |
| 待機 | 0.75 | 0.75 | -0.18 | -0.18 |

- 倒れる段の胴の傾きは、原本 174〜178 度、除去版 79〜85 度
- 原本の大きなずれの最有力の候補は、Pose の移動に縮尺が掛かっていないこと（下の「分かったこと（2026-10-18）」。`scalePose` で確かめる）
- 除去版は腰の移動を抜くので、縮尺によらず同じ値

## 実FBX を musou のテストプレイで組み直して確かめた（2026-10-29、#16・#139）

検証用プレースへ切り替えずに、写しの rbxl から取り込んだ刃（メッシュと骨）とクリップ編集のクリップを読み出し、
musou のテストプレイの中に組み直して、上の「取り込んだ FBX で確かめる」の表の 1・2・4・5 行目を流した。
元の `meshy-rig.rbxl` は開かず、SHA-256 は前後で `ea36193…` のまま。Edit とプレースは変えていない（テストプレイを止めれば消える）。

- 読み出しは `tools/fbx_testplay.luau`（Lune。文字列の形は `tools/fbx_data.luau`）、組み直しの手順は `tools/testplay_jin.luau`
- メッシュ（`rbxassetid://75690748310854`）とテクスチャ（`rbxassetid://126465965532045`）は取り込みでアップロードされた ID で、
  `AssetService:CreateMeshPartAsync` でテストプレイの中に組める
- 縮める前の大きさ（170 スタッド）で組んで `ScaleTo(1/34)` すると、`Scale` 0.0294・大きさ 4.26×5×1.83・骨の位置が保存したものと同じになる
- クリップは 10 コマ/秒に間引いた（id004 は 85 Keyframes から 29）。数は有効数字 4 桁

| 比べたもの | 原本のまま | `scalePose`（Pose の移動に 1/34） | 10/17 の実FBX（PM の値） | 10/18 の縮尺をまねた合成骨の `scalePose` |
|---|---|---|---|---|
| 刃の攻撃の差の最大 | 145 度 | 46 度 | 159 度 | 39 度 |
| 左前腕（平均/最大） | 127/145 度 | 16/28 度 | 129/159 度 | 16/35 度 |
| 右前腕（平均/最大） | 49/64 度 | 27/46 度 | 49/64 度 | 25/39 度 |
| R15 の腰の床からの高さ | -45.26〜-17.74（床の下） | 0.95〜1.79 | 見えなかった | 0.98〜1.82 |

- 原本は 10/17 の実FBX の値をほぼ再現した（右前腕は同じ。左前腕の最大の差は間引いた分）。R15 は床の下に沈んで画面に出ない
- `scalePose` では、R15 が刃の右に立って斬り下ろし、値が合成した骨と同じ程度になった（合成した骨をそのまま流すと 46 度、縮尺をまねた写しは 39 度）。実FBX でも、差の主な原因は縮尺
- 画面は `docs/shots/16/2026-10-29-fukuro-genpon.jpg`（原本）と `2026-10-29-fukuro-scalepose.jpg`

### R15 へ流す経路（#16 の PM判断 2026-10-29 15:45）

案 A（R15 で流すものだけ、Pose の移動に縮尺を掛けた写しにする）を、R15 へ流用するときの暫定の経路にした。
クリップ編集で読み込んだクリップ（元クリップ）は書き換えずに残し、写しは別に作る。

| 体 | 流すクリップ |
|---|---|
| 骨の体（刃。#139） | 元クリップの写しの腰の移動だけを、`Motions.luau` の `strip` のとおり `MeshyRig.stripRoot` で抜いたもの。縮尺は掛けない（刃が流すと縮尺が掛かる）。2026-10-30 に「元クリップのまま」から直した（下の「骨の体へ公開する写しの腰の抜き方」） |
| R15 の体（下忍の個体（#88）と、今の仮の見た目の操作キャラクター・上忍・首領） | 元クリップの写しの Pose の移動に、そのクリップを読み込んだモデルの取り込み縮尺（刃は `Scale` 0.0294、1/34）を掛け（`MeshyRig.scaleMoves`）、腰の移動を `Motions.luau` の `strip` のとおり抜き（`stripRoot`）、`AnimationRigData` を付けたもの。`hikaku` の `scalePose` の除去版と同じ順 |

- 縮尺はクリップを読み込んだモデルごと（取り込みで `ScaleTo` した後の `Model.Scale`）。全部を一律 1/34 にはしない
- 刃を縮めずに取り込み直す案 B と、全クリップの作り直しは既定にしない
- 写しにも合成した骨と同じ程度の差（最大約 46 度）が残る。完全に同じ動きとは扱わず、R15 で使う動作に実際の破綻が出たときだけ、そのクリップの接地・腕・切り替えを確かめる
- 下忍の6項目（`MeshySources.Genin`）は R15 の体なので、6本とも写しを公開する。刃のクリップ編集に読み込んであるのは id182・id189・id003 と、写しの `meshy-rig-torikomi.rbxl` だけにある id219・id179（2026-10-29 夜）で、id007 はまだ
- #16 の受け入れの完了ではなく、経路の判断が解けた段階
- 同じ項目を骨の体と R15 の体の両方で流すとき（手裏剣セットの刃と酉花、型で流用する上忍と首領）は、写しの ID を `Motions.luau` の `Bukishu`・`Ougi` に、元クリップの ID を `BoneBukishu`・`BoneOugi` に入れ、流す体で選ぶ（#16 の PM判断 2026-10-29 17:45。`Motions.chooseAction`・`chooseKata`）。一方の体の ID が 0 なら、もう一方の体の ID に代えずに流さない

まだできないこと（この判断でも許可されていない）は次のとおり。

| 止まっていること | 中身 |
|---|---|
| FBX の取り込み | クリップ編集での読み込みは Studio の画面操作が要る。手裏剣セットと火遁の19本は 2026-10-29 夜に写しの `meshy-rig-torikomi.rbxl` へ取り込んだ。刀セット・下忍の id007 などはまだ |
| 公開 | 写しを Roblox へ公開する（アップロード）のは、別の許可が要る。骨の体（刃）の手裏剣セットと火遁の 20 本は 2026-10-30 に公開した（下の「刃の骨の体のクリップを公開する手順」）。R15 用の写し（`MeshyRig.scaleMoves`）は公開しておらず、手順も確かめていない |
| 検証用のプレースでの確認 | 写しの `meshy-rig-dogu.rbxl` を開くのは Studio の切り替え（画面操作）が要る。10/29 の値は musou のテストプレイで組み直したもの |

### 刃を操作キャラクターにした（#139 の最初の区切り）

2026-10-29 の試作の記録。StarterCharacter を手で置くこの手順は採らず、今は型紙から KaradaService が組んで出す（ADR 0007）。

組み直した刃に `HumanoidRootPart`（2×2×1、透明）と `Humanoid`（R15、HipHeight 2）と `HumanoidRigDescription` を足し、
テストプレイの `StarterPlayer.StarterCharacter` にして試験用ステージへ出撃した。

| 確かめたこと | 結果 |
|---|---|
| 出撃 | `Shutsugeki yhei_hei Test` で刃の体で出る。`Animate`・`Health` は Roblox が足す |
| 立つ高さ | `Appearance.applyToCharacter` の `ApplyDescription` が HipHeight を -1 にして浮けない（Freefall）。2 に戻すと Running で足が床に着く |
| 待機・走り | Ninja の待機（10921155160）と走り（10921157929）が骨へ移る。走りの速さ 24 |
| 武器 | 手裏剣（`ReplicatedStorage.Weapons.Shuriken`）を右手の骨の子の骨に `RigidConstraint` で付けると、走りの間の差 0.000 |
| 通常攻撃 | 行動の Attribute で id004 の 0.3〜1.7 秒（両手の斬り下ろし。手裏剣セットの1段目の id219 は未取り込み）を流す |
| 被弾 | のけぞり・ダウンで id182 の 0.5〜0.9 秒（腰の水平の移動を抜く。のけぞりの id179 は未取り込み） |
| 命中・撃破 | 窓口の下忍（体力 30）が 30 → 17.27 → 4.54 → -6.92 の3発で倒れる。R15 の体でも同じ値 |
| 被ダメージ | `Damage yhei_hei 10 Flinch` は刃も R15 もダメージ 8.93・押し戻し 0.50 スタッド 0.12 秒・312.0 → 303.1 |

- 名札は付かない（`Head` の部品が無い）。ゲームの `attachBuki` も `RightHand` の部品が無くて武器を付けない（上の表は手で付けた）。
  立つ高さ・名札・武器は `700e7d2` でゲームが骨の体として整えるようにした
- 体を StarterCharacter にする手順（`testplay_jin.luau` の `makeStarter`）は、型紙から組んで刃を選んだ人だけに出すゲームの KaradaService（`c87b3ba`）と二重になるので、道具から外した
- 画面は `docs/shots/139/2026-10-29-taiki.jpg`・`hashiri.jpg`・`kogeki.jpg`・`hidan.jpg`（被弾は止めて撮った）
- 本人の操作・手触り・実画面での見え方の合否は未確認

### 骨の体へ公開する写しの腰の抜き方（2026-10-30）

骨の体（刃）へ公開するクリップは、縮尺を掛けず、腰（Hips）の移動だけを `Motions.luau` の `strip` のとおり抜いた写しにする。
ゲームの再生（MotionPlayer）は腰を抜かないので、元クリップのままだと腰の移動がそのまま体に出る。
抜き方は R15 用の写しと同じ `MeshyRig.stripRoot`（Hips の骨の休息の向きで見て、`xz` は水平を 0、`all` はすべて 0）。
`jin_bundle` の一時のクリップも同じ抜き方で抜く（`FbxData.stripHips`。前はテストプレイの中で、区間の最初のコマの値にそろえていた）。

2026-10-30 の musou のテストプレイ（Test。クライアントから `Remotes.Action` で2段とジャンプ攻撃を出し、Hips の骨の位置を HumanoidRootPart から見た）。

| | 最初のコマにそろえる（前） | `stripRoot`（今） |
|---|---|---|
| 2段目（id240 の 1.3〜2.2 秒）の腰の水平の離れ | 2.83 | 0.13 |
| ジャンプ攻撃（id508。縦も抜く）の腰の高さ | 根元の下 1.62〜上 7.59 | 根元の下 1.33〜0.80 |
| 行動の後に終わりの姿で残す間 | 水平 2.49・上 6.43 | 水平 0.61・下 1.13（待機と同じ） |

- 2段目は区間の頭で体が前へ 2.6 出た所から、ジャンプ攻撃はクリップが高い所から降りる所から始まるので、最初のコマにそろえると体が根元から離れたまま残っていた
- ほかの項目の2つの抜き方の差は、写しの値で 0.25 スタッド以下（ダウン 1.6・4段目 1.0・緊急回避 0.45・起き上がり 0.43 を除く）

### 刃の骨の体のクリップを公開する手順（2026-10-30 に決めて、同じ日に 20 本を公開した）

ゲーム（`game.CreatorType` User・`CreatorId` 11726025429）と、刃のメッシュ・テクスチャの持ち主は同じ本人のアカウント。同じアカウントで公開すれば本番でも流れる。

| 手順 | 期待動作 |
|---|---|
| 写しの `meshy-rig-torikomi.rbxl` を別の Studio で開き、編集中に、`RBX_ANIMSAVES` の 20 本（`Motions.luau` の刃の手裏剣セットと火遁の項目のクリップ）を写して `MeshyRig.stripRoot(写し, strip, workspace.Jin)` で腰を抜き、`ServerStorage.JinKokai` に `Jin_Bone_idNNN_…` の名前で置いて、写しに保存する | 20 本。丸ごと（30 コマ/秒・切らない）。ジャンプ攻撃の id508 だけ `all`、ほかは `xz` |
| 1本ずつ、エクスプローラーで右クリック「Roblox に保存」（またはクリップ編集の「Robloxに公開」）で、持ち主を本人にして公開し、出た ID を控える | 公開した資産は非公開のまま、本人のゲームでだけ流れる。モデレーションの審査がある |
| ID を `Motions.luau` の `BoneBukishu.Shuriken`（1〜6段・C1〜C6・ジャンプ攻撃・ガード・ガードの被弾・緊急回避・のけぞり・ダウン・起き上がり）と `BoneOugi.Katon` に入れる（同じクリップの項目は同じ ID） | R15 の `Bukishu`・`Ougi` は 0 のまま（R15 用の写しは別の段で） |
| `jin_bundle` を流さずにテストプレイし、`DumpMotions` と `DumpMotionPlay` で確かめる | `DumpMotions Shuriken`・`DumpMotions Ougi` の 20 項目の `boneId` が公開した ID で、`DumpMotionPlay` の `id` に公開した ID が流れる |

2026-10-30 0時台に、写しの `ServerStorage.JinKokai` に 20 本を作り（写しに保存）、エクスプローラーの右クリック「保存 / エクスポート」→「Robloxに保存...」で、持ち主「自分」・「ローカルインスタンスを削除」は切ったまま、1本ずつ公開した。

- 公開した ID は `Motions.luau` の `BoneBukishu.Shuriken`・`BoneOugi.Katon`（`Motions.spec.luau` の `JIN_BONE_IDS` がクリップごとの ID）。名前は `Jin_Bone_idNNN_<クリップの名前>`、説明は `musou #139 Jin bone body clip, hips stripped (xz)`（id508 は `(all)`）
- 本人のアニメーションの一覧（`https://inventory.roblox.com/v2/users/11726025429/inventory/24`）で、20 本がそろい重なりが無いことを確かめた
- 公開の画面は「送信できました！」と ID を出す。アップロードが終わる前（「Uploading (100%)」の間）に閉じると ID を読み損ねるが、資産はできていて、上の一覧で引ける
- 刃のモーションは、これからは `jin_bundle` の一時 ID を流さなくても、公開した ID で流れる（窓口の差し替えは一時 ID が先なので、`jin_bundle` を流せば一時 ID に替わる）
- 2026-10-30 の musou のテストプレイ（Rojo で同期した後、`jin_bundle` は流さない）で、1〜6段・C1〜C6・ガード・ガードの被弾・緊急回避・のけぞり・ダウン・起き上がり・火遁の 19 項目が `DumpMotionPlay` の `id` に公開した ID で、一時 ID のときと同じ速さで流れ、ジャンプ攻撃（クライアントで跳んで `Remotes.Action`）も公開した ID（長さ 3.07 秒）で流れて、腰は根元から水平 0.13・根元の下 0.80〜1.34 に収まった

### 一時のクリップに差し替える任意の試験（`tools/jin_bundle.luau`）

刃の通常の導入と受け入れの手順ではない（#139 の PM判断 2026-10-30）。
刃の出撃とモーションは、`jin_bundle` を打たずに、型紙と公開した ID で確かめる（ADR 0007）。
`jin_bundle` は、テストプレイの中だけで打つ任意の試験の資料として残す。
差し替えは既存の窓口 `SetMotion` だけを使う。体を組む処理や、MotionController と別の流し方は、この道具に戻さない。

公開した 20 本の代わりに、写しのクリップを一時 ID で流し直すときに、写しから貼る本を作る。
刃の体はゲームが型紙（`ServerStorage.Karada.Jin`）から出すので、本は体を組まない。
新しいアップロードはしない。Edit とプレースも変えない。
手裏剣セットのクリップを取り込んだ `meshy-rig-torikomi.rbxl` を渡す（元の `meshy-rig.rbxl` には id219 などが無く、止まる）。

```bash
cp ~/musou-work/meshy-rig/meshy-rig-torikomi.rbxl <scratchpad>/copy.rbxl
lune run kensho/meshy-rig/tools/jin_bundle <scratchpad>/copy.rbxl <scratchpad>/bundle
```

差し替える項目は、刃（`Characters.luau` の Jin）の手裏剣セットの行動と火遁の `MeshySources` の20項目（1〜6段・C1〜C6・ジャンプ攻撃・ガード・ガードの被弾・緊急回避・のけぞり・ダウン・起き上がり・火遁）で、クリップと区間は `Motions.luau` のとおり。
クリップ編集のクリップ（元クリップ）を 10 コマ/秒に間引き、区間の両端を挟むコマも書く。腰の移動は項目の `strip` のとおり、公開した写しと同じ `MeshyRig.stripRoot` の抜き方（`FbxData.stripHips`）で抜く（ジャンプ攻撃は縦も）。
20本で `jin_server.luau` が約 380KB になるので、同じことを 30KB までに分けた `jin_server_parts/01.luau`〜`14.luau` も書く。
01〜13 はクリップの欠片を `_G.ClipPieces` に置く本で、欠片ごとに長さと照合値（Adler-32）を添え、受け取った側で確かめる（崩れていれば「id133 の欠片 2/2 が崩れた（…字）。この本を打ち直す」で止まる）。どの順に打っても、打ち直してもよい。
14 は欠片をつないで差し替える本で、足りない欠片があれば「まだ受け取っていない欠片がある: …」で止まる。

| 手順 | 期待動作 |
|---|---|
| musou のテストプレイを始め、`<scratchpad>/bundle/jin_server_parts/` の 01〜13 をサーバーで打ち、最後に 14 を打つ（コマンドバーのサーバー表示か execute_luau の Server。1本の `jin_server.luau` でも同じ） | 01〜13 の出力は「1/14 本目: id219 1/1・id240 1/1・id393 1/2 を受け取った（長さと照合値が一致）」など。14 の出力に「行動のモーション Shuriken Attack 1（骨の体） を 一時 ID … にした（区間 0.15〜1 秒。差し替え 1 件）」から「… Ougi Katon（骨の体） を 一時 ID … にした（区間 0.6〜2.6 秒。差し替え 20 件）」までの20行と「Shutsugeki で出撃する」。骨の体の型紙（`ServerStorage.Karada.Jin`。`assets/karada`）の無いプレース（main を同期していない）では、先に「ServerStorage.Karada.Jin（骨の体の型紙）が無い。main を同期したプレースで打つ…」の警告 |
| `jin_client.luau` の中身をコマンドバー（クライアント表示）に貼って打つ | 「一時のクリップを 20 本登録した。窓口の差し替えのうち、この一時 ID を使う項目 20 件」（一時 ID はクリップの中身で決まるので、サーバーの20行の ID と同じ） |
| サーバー表示: `print(game.ServerStorage.DebugCommand:Invoke("Shutsugeki", "yhei_hei", "Test"))` | 「Test に出撃した（yhei_hei、フェーズ Battle）」。刃の体で出て、名札「刃」・右手の手裏剣・立つ高さ 2 はゲームが付ける（`700e7d2`） |
| クリックで通常攻撃、E でチャージ攻撃、Shift でガード（ガード中に方向で緊急回避）、サーバー表示で `print(game.ServerStorage.DebugCommand:Invoke("Damage", "yhei_hei", "10", "Flinch"))` | 1〜6段は id219〜id397、C1〜C6 は id206〜id200、のけぞりは id179 の 0〜0.8 秒を、ゲームの MotionController が行動の長さに合わせて流す（`DumpMotionPlay yhei_hei` の `content` が一時 ID、`body` が `Bone`） |
| テストプレイを止める | 窓口の差し替え・登録した一時のクリップは消える |

- 刃の体は、2026-10-29 夜から `assets/karada/Jin.rbxmx`（`tools/karada/build.luau` でこの写しの `Workspace.Jin` から書き出した型紙）をゲームの KaradaService が組んで、刃を選んだ人だけ骨の体で出す（README の設計メモ）。本は StarterCharacter を置かず（置くとほかのキャラクターも刃の体になる）、クリップの登録と窓口の差し替えだけをする（型紙の無いときに StarterCharacter を刃にしていた分かれ道は、KaradaService と二重になるので外した）
- 2026-10-29 夜の musou のテストプレイ（Rojo で同期した後）で、`DumpKarada` は「Jin: ready、骨 23、Model.Scale 0.0294、char1 4.26×5×1.83、HipHeight 2」。ロビーで刃の骨の体（MeshPart・R15 の部品なし・Running）で出て、CharacterId を Torika にすると R15 の体、Jin に戻すと骨の体で出し直し、StarterCharacter は残らない。伊賀1 に出撃して、名札・右手の手裏剣・体力 312 で立ち、本を打った後の1〜3段と C4 が一時 ID で流れ、仲間の体力バー（`SetNakamaTairyokuJibun on`）は頭の骨に付いた。刃が出るたびに「Humanoid Description apply new asset's compose decal failed: Missing Head」の警告が出る（顔の画像を貼る頭の部品が無い）。画面は `docs/shots/139/2026-10-29-karada-iga1.jpg`
- 一時のクリップはテストプレイの間だけの代わりで、公開した ID ではない。窓口の差し替えを消せば（`SetMotion off`）、20 項目は公開した ID（`BoneBukishu.Shuriken`・`BoneOugi.Katon`）で流れる
- 2026-10-29 夜の写しから作った本は、Lune で、分けた本と1本の版のクリップが同じこと・20項目とも窓口の項目の名前で区間をクリップの Keyframe が覆うこと・腰の水平の移動（ジャンプ攻撃は縦も）が抜けていることまで確かめた
- `Motions.luau` の区間のうち、ガード（〜3.5 秒）・緊急回避（〜1.2 秒）・起き上がり（〜1.867 秒）は、取り込んだクリップの終わり（3.467・1.167・1.833 秒）より 1 コマ長い。終わりの先は最後の姿勢のまま（MotionPlayer は区間をクリップの終わりで切って流す）

2026-10-29 23時台の musou のテストプレイ（1人、Studio の同期は main と同じ）で、上の表を流した。
14 本は execute_luau（Server）で 1 本 0.1 秒ずつ送れ、欠片は 20 本ともそろい（364161 字）、14 の出力は20行と「関節 22/22・骨 23」、`jin_client.luau` は「20 本登録した…項目 20 件」（サーバーの一時 ID と同じ）。
出撃して、窓口の `Action`・`Damage`・`SetOugiStock` で順に出した行動の `DumpMotionPlay` は次のとおり（速さは区間の長さ ÷ 行動の長さ）。

| 行動 | 流れたクリップ（一時 ID の項目） | 行動の長さ | 速さ |
|---|---|---|---|
| 1〜6段 | Shuriken Attack 1〜6 | 0.30・0.30・0.35・0.36・0.40・0.70 秒 | 2.83・3・4・2.78・2.5・2.14 |
| C1〜C6（1〜5段の後のチャージ攻撃） | Shuriken ChargeKogeki 1〜6 | 0.70・0.70・1.04・0.80・0.97・1.30 秒 | 1.29・1.29・1.15・1.5・1.44・1.31 |
| ジャンプ攻撃（クライアントで跳んで、宙で `Action Attack`） | Shuriken JumpAttack | 0.52 秒（着地まで） | 1 |
| ガード・ガードの被弾（`Damage … Flinch Front`）・緊急回避（`Action KinkyuKaihi 1 0`） | Shuriken Guard・GuardHit・KinkyuKaihi | 押す間・0.25・0.40 秒 | 1・2.8・2.92（クリップの終わり 1.167 秒まで） |
| のけぞり（`Damage … Flinch`） | Shuriken Flinch | 0.35 秒 | 2.29 |
| 吹き飛び（`Damage … Knockback`）→ ダウン → 起き上がり | Shuriken Down・GetUp | 0.80・0.50 秒 | 2.38・3.67（クリップの終わり 1.833 秒まで） |
| 奥義 | Ougi Katon | 1.70 秒 | 1.18 |

- 区間の終わりに着くと、次の行動まで終わりの姿のまま（速さ 0）で残る
- 画面は `docs/shots/139/2026-10-29-shuriken-guard.jpg`（ガード。両腕を上げた構え）と `2026-10-29-shuriken-katon.jpg`（火遁。踏み込んで両手を前へ突き出す）。ほかの行動は値だけ
- 敵の個体は `SetSpawning false`・`SetJoninAI false`・`ClearEnemies` で止めて流した。命中の数・手触り・本人の操作は確かめていない
- 流すのはゲームの MotionController で、区間・抜き方・切り替えは通常の行動と同じ（#139 の PM判断 2026-10-29 17:45。前は `jin_client.luau` が別の流し方 `hookClient` を付けていた）。差し替えは骨の体の項目にだけ入るので、R15 の体の操作キャラクター・上忍・首領には流れない（#16）
- 2026-10-29 20時台の Studio（1人、窓は最小化で値だけ）で、`jin_server.luau`・`jin_client.luau` と同じ関数を、コマを間引いた id004（0.3・1.1・1.7 秒）と id182（0.5・0.9・1.0 秒）で流した。一時 ID はサーバーとクライアントで同じになり（差し替え 8 件と一致）、攻撃1〜3段は一時 ID が速さ 4.67・4.67・4.00（区間 1.4 秒を行動の長さ 0.30・0.30・0.35 秒で）で流れ、窓口の下忍は 30 → 17.27 → 4.54 → -6.92 の3発で倒れ、のけぞりは速さ 1.14 で 0.6 秒の位置を流れ、`Damage yhei_hei 10 Flinch` は「ダメージ 8.93…体力 312.0 → 303.1」（前の回と同じ）
- 10/29 20時台の値は、id004 と id182 を代わりに当てた前の版（`jin_server.luau` は約 40KB）。コマンドバーに一度に貼れるかは確かめていない（Studio では execute_luau で送った）

### 手でクリップを作る（`tools/ugoki/`。2026-11-01、#141）

石舟斎と金鬼の攻撃は、ライブラリのクリップの切り貼りでなく、骨の動きを計算して作る。
キーに書くのは腰・胸・刀（握る位置と切っ先の向きと刃の向き）・足で、両手と両足は `rig.py`・`solve.py` が解く。
両手は柄の上に残り、右手の向きは `Buki.boneMountOf` の握りから逆算するので、ゲームの武器の向きと一致する。

| ファイル | 中身 |
|---|---|
| `sekishusai.py`・`kanaoni.py` | 技ごとのキー。時刻は `Config.luau` のタイムライン（金鬼は攻撃の速さ 0.8 で割った実時間）で、打つコマが判定の時刻 |
| `viewer.html`・`serve.py` | 手元で動きを見る画面（three.js）。`sheet` はコマの一覧、`record` は動画にするコマの書き出し |
| `testplay.py` | テストプレイへ送って一時 ID で流す（公開の前に試す） |
| `ugoki_clips.luau` | 公開を待つ rbxl を書く（`ServerStorage.KoukaiMachi`。公開の手順は上と同じ。番号を渡すと直した本だけを書く） |
| `hito.py`・`hito_clips.py`・`hito_e.py` | 伊賀2 の 7 人の人物ごとの動き（#194）。武器なしで両手を自由に置いて解き、公開せずに `src/shared/Ugoki<人物>.luau` へ書く。説明は `docs/jinbutsu-ugoki.md` |

```bash
python3 -I kensho/meshy-rig/tools/ugoki/sekishusai.py
```

```bash
python3 -I kensho/meshy-rig/tools/ugoki/kanaoni.py
```

```bash
lune run kensho/meshy-rig/tools/ugoki/ugoki_clips ~/musou-work/motions/ugoki-bone.rbxl
```

- 2026-11-01 に 35 本を本人のアカウントで公開した（ID は `Motions.luau` の `BoneClips`、説明は `musou #141 handmade bone body clip`）
- 石舟斎の 17 本は同じ日に `--mei=Seki2` で公開し直した。短い名前の行は、右クリックの位置に行の「+」が重なるので、行の右の空いた所を右クリックする
- 2026-11-02 に切っ先の角度を直した石舟斎の 6 本と金鬼の走り（1227）を `--mei=Mou3` で公開した。開いて最初の行だけ右クリックのメニューに「スクリプト同期」が出て、保存の行が 1 段低い（出ないと「ヘルプ」に当たってブラウザが開く）
- 同じ日に金鬼の中継の姿（1228）を `--mei=Mou4` で公開した
- 出力は `~/musou-work/motions/ugoki/<キャラクター>.json`。各行の `check` は、届かず寄せた距離 `moved`、脚の不足 `short_leg`、刃と頭の近さ `head`、切っ先の低さ `ground`、腕の1コマの回転 `pop`
- モデルは頭が大きく腕が短い（肩の高さ約 96、腕の長さ約 35）ので、頭の真上へ手が届かない。真っ向の振りかぶりは顔の前、大きな振りかぶりは右肩の上（八相）を通す
- 重い金鬼は、`LAG` で腰と胸を刃より先に動かす。刃のキーは打つコマのとおりにする（切っ先を遅らせると、判定の時に刃がまだ上にある）

### GLB からクリップを組む（`tools/glb_clips.luau`。2026-11-01、#68）

クリップ編集の画面操作を通さずに、Meshy の GLB から骨の体の写しを Lune で組む。
対象は刀セットと毒手裏剣・無刀取り・金遁のクリップで、残るのは公開（上の「刃の骨の体のクリップを公開する手順」の2行目から）だけになる。
2026-11-01 に、できた `katana-bone.rbxl` の `ServerStorage.KoukaiMachi` の 17 本を本人のアカウントで公開した（#141。ID は `Motions.luau` の `BoneClips`。説明は `musou #141 #68 bone body clip, hips stripped`）。
手順は前と同じで、右クリックのメニューは項目の数が変わることがあるので、「保存 / エクスポート」の位置を画面で確かめる（「パッケージに変換」が開いたら取り消して破棄する）。
写しの rbxl から使うのは Hips の休息の向きと `AnimationRigData` で、Pose はすべて GLB から作る。

```bash
cp ~/musou-work/meshy-rig/meshy-rig-torikomi.rbxl <scratchpad>/copy.rbxl
mkdir -p ~/musou-work/motions
lune run kensho/meshy-rig/tools/glb_clips kuraberu <scratchpad>/copy.rbxl ~/musou-work/characters/jin
lune run kensho/meshy-rig/tools/glb_clips build <scratchpad>/copy.rbxl ~/musou-work/characters/jin ~/musou-work/motions/katana-bone.rbxl
lune run kensho/meshy-rig/tools/glb_clips bundle <scratchpad>/copy.rbxl ~/musou-work/characters/jin <scratchpad>/katana_bundle
```

| 打つもの | 結果 |
|---|---|
| `kuraberu` | 写しのクリップと GLB から組んだものの差の表（クリップごと・骨ごと） |
| `build` | `ServerStorage.KoukaiMachi` に写しを置いた rbxl。名前と長さと項目の表を出し、読み直して比べる。すでにあるファイルは `--overwrite` が無ければ止まる |
| `bundle` | テストプレイで一時 ID を試す本。`jin_bundle` と同じ形（`clip_bundle.luau` を共用） |

`build` の写しは 17 本（丸ごと、30 コマ/秒）。
対象の項目は `tools/honrai.luau` の本来の表（`Motions.luau` の `MeshySources` と同じ）。
腰の移動は表の `strip` のとおり抜く。
`Katana Attack 4`（id240）・`Katana ChargeKogeki 2`（id240）・`Katana ChargeKogeki 4`（id397）・ジャンプ攻撃（id508）・起き上がり（id003）は、公開済みの写しの ID をそのまま使う。

GLB の値とクリップ編集のクリップの対応は次のとおり。
`FLIP` は骨から見た Y 軸まわりの 180 度で、FBX の骨は GLB の骨をこの分ねじった向き。休息は、リグの GLB（`rig.rigged_character_glb.glb`）のノードの値。

| 項目 | クリップ編集のクリップ |
|---|---|
| Pose の回転 | `FLIP *（休息の回転の逆 * GLB の回転）* FLIP` |
| Pose の移動 | `FLIP * 休息の回転の逆 *（GLB の移動 - 休息の移動）`。縮尺は掛けない |
| コマ | GLB の 1/30 秒からのコマを、同じ順で 0 秒から並べる |
| 形 | Keyframe の下に Pose の `char1`（Weight 0）とその下の骨 22 本、Pose の `Armature`。末尾の Keyframe の名前は `End` |

2026-11-01 の `kuraberu` の結果。移動の差の括弧の中はスタッド。

| 相手 | 本数 | 回転の差の最大 | 回転の差の平均（本ごとの最大） | 腰の移動の差の最大 | ほかの骨の移動の差の最大 |
|---|---|---|---|---|---|
| `RBX_ANIMSAVES`（元） | 23 | 0.002 度 | 0.0005 度 | 0.0002（0.00001） | 0.0005（0.00001） |
| `JinKokai`（公開した写し） | 20 | 0.002 度 | 0.0005 度 | 0.0000 | 0.0005（0.00001） |
| 元を `xz` で抜いたもの（id004・id189） | 2 | 0.002 度 | 0.0005 度 | 0.0000 | 0.0005（0.00001） |

- 全 45 行でコマの数・時刻・Keyframe の名前・Pose の階層と重みと補間・Loop・Priority・AuthoredHipHeight が同じ
- 対照の id219 は、1 コマずらすと 66.9 度、id240 と比べると 165.2 度
- `KoukaiMachi` の `AnimationRigData` は 18 本とも `JinKokai` の id219 と同じ中身
- Studio が保存のときに書く property（`GuidBinaryString` と、インスタンスごとの `Tags`・`AttributesSerialize` などの既定値）は、組んだものに無い（rbxmx で比べた）

`bundle` の本の打ち方は `jin_bundle` と同じ。項目は刀セットの 19 と3つの奥義で、クリップは 20 本（id102 と id102@all を含む）。

| 手順 | 期待動作 |
|---|---|
| musou のテストプレイを始め、`katana_server_parts/` の 01〜17 をサーバーで打ち、最後に 18 を打つ（execute_luau の Server） | 01〜17 の出力は「1/18 本目: id097 1/2 を受け取った（長さと照合値が一致）」など。18 の出力に「行動のモーション Katana Attack 1（骨の体） を 一時 ID … にした（区間 0.3〜1.4 秒。…）」から22行と「Shutsugeki で出撃する」 |
| `katana_client.luau` をクライアントで打つ | 「一時のクリップを 20 本登録した。窓口の差し替えのうち、この一時 ID を使う項目 22 件」 |
| 骨の体の石舟斎か金鬼で出撃し、行動を出して `DumpMotionPlay` | `content` が一時 ID、`body` が `Bone` |

- Lune で窓口と `KeyframeSequenceProvider` を作り物にして本を流し、分けた本と1本の版のクリップが同じこと、22 項目とも窓口の項目の名前であることを確かめた
- 本の中のクリップと GLB の差は回転 0.012 度・腰の移動 0.005（数を有効数字 4 桁に丸めた分）
- 区間のうち、`Katana Guard`・`GuardHit`・`KinkyuKaihi`・`ChargeKogeki 6`・`GetUp` と `Ougi Kinton` は、クリップの終わりより 1 コマ長い（手裏剣セットと同じ）
- 2026-11-01 の時点で、`katana-bone.rbxl` を Studio で開くことと、本をテストプレイで流すことは未確認

## 分かったこと（2026-10-18、保存したプレースの写しを Lune で読んだ）

`meshy-rig.rbxl`（SHA-256 `ea3619302fdc505ddb385c3cbffcbb2b60c3f4727289e6bf1ef9f807bff1a42a`）の写しを読んだ（元のファイルは変えていない）。

| 項目 | 結果 |
|---|---|
| クリップの保存先 | `RBX_ANIMSAVES["rig.rigged_character_fbx"]`（ObjectValue）。`Value` が `workspace.Jin` で、`workspace.Jin.AnimSaves` がこの保存先を指す |
| 刃の縮尺 | `workspace.Jin` の `Scale` は 0.0294（1/34）。`Bone.CFrame` と、クリップ編集がクリップに付けた `JinAnimationRigData` の休息の姿勢は、縮尺を掛けた後の値 |
| クリップの移動 | Pose の移動は縮尺を掛ける前の値。id182 の腰は 2.67 秒で 380 進み、縮尺を掛けると 11.19（GLB は 11.34）。前腕や手の骨にも 0.6〜0.7 の移動があり、R15 ではそのまま効く見込み |
| 床 | `Floor` の中心が y=0 で、上の面は y=2。前の道具は比べる体を y=0 に置き、足が床に 2 スタッド埋まっていた |
| 見本の起動（10/17 の PM の記録） | `MeshyRigDemo`（スクリプト）からの `AnimationRigData:LoadFromModel` は権限（PluginOrOpenCloud）で止まる。コマンドバーからは通る |

R15 の見本が比べる位置に見えなかった理由の候補は次のとおり（Studio では未確認）。

- Pose の移動が 34 倍で効き、R15 の腰が 15〜50 スタッド下へずれる（`fukuro` の「腰」の行で分かる。`scalePose` で比べる）
- 床の上の面を y=0 としていたので、足が床に 2 スタッド埋まる（直した）
- `clear` の後に組んだ R15 は、出現地点に背を向けていた（直した。どちらもこちらを向く）

## 分かったこと（2026-10-16）

musou のテストプレイの中で、刃の GLB から骨 24 本を組んで確かめた（スキンのメッシュは無い）。

| 項目 | 結果 |
|---|---|
| 往路（R15 の Ninja の待機・走りを骨で） | 骨に移る。差の最大は待機 33 度、走り 27 度。胴 5 度、脚 18 度以内 |
| 復路（刃の攻撃を R15 で） | `AnimationRigData` を付けると R15 に移る。差の平均 3〜30 度、最大 46 度 |
| 動かす入れ物 | `AnimationController` でも `Humanoid` でも同じ値 |
| 関節の対応づけ | `HumanoidRigDescription` をスクリプトで作り、22 関節に骨を入れれば足りる（Remap Rig の画面と T ポーズの調整は要らなかった） |
| 体の正面 | 根元の部品（骨の親の部品）の -Z が正面として扱われる。根元の部品だけを 180 度回すと、脚が後ろへ曲がる（差 150 度） |
| 骨の名前のクリップ | `HumanoidRigDescription` の有無によらず骨にそのまま効く。R15 には効かない |
| `AnimationRigData` | `AnimationRigData:LoadFromModel(骨のモデル)` で作れる。公開済みの R15 のモーションには `AnimationRigDataBlocky` が入っている |
| 公開 | `KeyframeSequenceProvider:RegisterKeyframeSequence` の一時 ID でも、`AnimationRigData` があれば移る。確かめるだけなら公開は要らない |
| 混ぜて流す | 待機（R15）の上に、骨の名前のクリップを Action で重ねると、そのクリップの骨だけが上書きされる |
| 止めたとき | トラックを止めても骨の姿勢は残る。次のトラックが流れると戻る |

### 下忍の6項目（`Motions.luau` の `MeshySources.Genin`）

同じ形で、刃の骨で取った下忍のクリップを、`MeshySources.Genin` の区間の中の5つの時刻で R15 と比べた。

| 項目 | クリップ | 区間（秒） | 骨の手足の動きの最大 | 差の平均 / 最大 | 腰の移動（刃の骨 / R15） |
|---|---|---|---|---|---|
| Attack | 219 Right_Hand_Sword_Slash | 0〜1.533 | 141 度 | 3〜39 / 45 度 | 0.69 / 1.05 スタッド |
| Flinch | 179 Hit_Reaction_1 | 0〜0.6 | 101 度 | 5〜31 / 36 度 | 0.33 / 0.51 スタッド |
| Knockback | 182 Shot_and_Blown_Back | 0.6〜2 | 168 度 | 2〜25 / 36 度 | 11.34 / 17.15 スタッド |
| Launch | 7 BeHit_FlyUp | 0〜1 | 131 度 | 4〜30 / 48 度 | 2.99 / 4.53 スタッド |
| Down | 189 dying_backwards | 1.4〜2.2 | 26 度 | 5〜28 / 29 度 | 3.12 / 4.71 スタッド |
| GetUp | 3 Arise | 0〜1.867 | 143 度 | 4〜27 / 57 度 | 2.13 / 3.23 スタッド |

6本とも R15 に移った。
腰の移動（クリップの中で体が動く分）も R15 に移り、脚の長さの比で約 1.5 倍になる。
吹き飛びは R15 で 17 スタッド後ろへ動く。
ゲームでは吹き飛びと打ち上げの軌道をサーバーが決める（#99）ので、公開するクリップは腰の移動を抜く必要がある。
腰の移動を抜いた吹き飛び（`id182_all`）は、R15 でも腰の関節が動かず（0.00 スタッド）、手足の差は抜く前と同じ（最大 36 度）だった。

ゲームで流すには、`AnimationRigData` を付けたクリップを公開して ID を入れる。
公開は開発者のアカウントで行う。
クリップ編集で読み込んだクリップから作るときは、Pose の移動に刃の縮尺を掛けた写しにする（下忍の体は R15。上の「R15 へ流す経路」）。

## 操作キャラクターの技を比べる（#67・#68・#120・#121）

操作キャラクターの技のクリップを、ゲームの行動の長さで流したときの腰と足と胴を、腰の移動の抜き方（原本・水平・全軸）ごとに比べる。
Studio は使わず、刃の GLB の順運動学で計算する。

```bash
lune run kensho/meshy-rig/tools/techniques > ~/musou-work/techniques.json
```

```bash
python3 -I kensho/meshy-rig/tools/hikaku_player.py ~/musou-work/characters/jin ~/musou-work/techniques.json
```

- `techniques.luau` は、musou の `src/shared` から技の区間・行動の長さ・判定の出る間・前進・抜き方（`Motions.luau` の `strip`）を書き出す
- `hikaku_player.py` は、全項目の一覧（指定の抜き方の値）と、代表技（PM判断の手裏剣 6段目・刀 C4・緊急回避・ジャンプ攻撃・ダウンと起き上がり）の3通りの表を出す。技の名前を引数の後ろに並べると、その技の3通りを出す
- 値は R15 の脚の長さとの比（約 1.6）を掛けたスタッド。足は休息の姿勢の足の骨の高さからの差で、構えの姿では水平・原本でも -0.1〜-0.3 ほどになる


### ジャンプ攻撃を落下と合わせて比べる・区間を延ばす候補を比べる（PM判断 2026-10-17 の次作業）

```bash
python3 -I kensho/meshy-rig/tools/hikaku_fall.py ~/musou-work/characters/jin ~/musou-work/techniques.json
```

```bash
python3 -I kensho/meshy-rig/tools/hikaku_kukan.py ~/musou-work/characters/jin ~/musou-work/techniques.json
```

- `hikaku_fall.py` は、ジャンプ攻撃（手裏剣・刀）を、ゲームの落下（行動の始めから Startup の間、Jump 節の DiveSpeed で真下へ落とし、着いたら地面に立つ）と合わせて流し、足の地面からの高さと腰の上下を、落ち始めの高さ（頂点・半分・低い）と抜き方（水平・全軸）ごとに出す。2026-10-17 の Studio の測定（頂点 7.3 で入れると 0.09 秒で着地）に合わせた形で、着地の沈みは入れていない
- `hikaku_kukan.py` は、終わりに腰が下がったままの5つの技（手裏剣 C4・刀 C4・毒手裏剣・刀 6段目・刀 C3）を、今の区間と、腰が立ち上がるところ（休息の姿勢から -0.5 より上）まで終わりを延ばした候補で比べる。行動の長さと判定の出る間は変えず、候補は速く流す。手と足の骨のうちいちばん速く動く時刻を命中の姿とみなし、判定の出る間に入るかとずれを出す（目安。見た目の確認の代わりにはしない）
- どちらも刃の GLB の順運動学の値で、実FBX と R15 の見た目は検証用のプレースで確かめる（#16）
