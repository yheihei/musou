---
name: chara-shokai
description: musou（CryptoNinja 1000 Slash）の敵将・上忍・首領のキャラ紹介動画を作るときに使う。「◯◯の紹介動画作って」「攻撃とかチャージとか奥義を見せて」「キャラ紹介も」と言われたとき、X に出す人物の動画を作るとき、作った動画を X に予約投稿するときも使う。Studio のテストプレイで人物に型を出させて録り、立ち絵の札・全身・顔・通常・チャージ・速さ・奥義・締めのアイキャッチを 1 本（約 27 秒・1440x1120・60fps）にまとめる。ロマ子さまの声つきの進捗動画、2 人以上や複数の新要素を 1 本で見せる動画は shinchoku-douga。型の動き（ugoki-motion）や乱舞の見た目（ranbu-enshutsu）を直す作業は扱わない。
---

# キャラ紹介動画を作る

手本は伊賀3 の宇迦（2026-12-19。`~/Movies/Musou/x_uka_shokai_v1.mp4`）。本人の評価は「出来がめっちゃ良い」。
本人の頼み方は「攻撃とかチャージとか奥義の紹介動画作って、通常とチャージと速さの紹介。あとキャラ紹介も」だった。

## 並び

| カット | 秒 | 画 | 字幕の例（宇迦） |
|---|---|---|---|
| 頭の札 | 3.4 | 立ち絵＋名前・英字・一言（クラン・忍術） | 伊賀3の敵将「宇迦」を紹介！ |
| 全身 | 4.2 | 構えで立つ人物の周りをゆっくり回る | 甲賀の護符使い。狐を使役して戦う |
| 顔 | 2.6 | 顔に寄って少し回る | 於兎のライバルで、イズナの妹 |
| 通常 | 3.3 | 通常の段を最後まで | 札打ち → 二枚返し → 狐火の札（3段で約2.8秒） |
| チャージ | 2.8 | 予兆から放つまで | 焔札・扇　燃える札を扇の形に放つ |
| 速さ | 2.6 | 横から追って走る姿 | 普通　於兎より遅く、おえんより速い |
| 奥義 | 3.5 | 予兆から最後の当たりまで | 九尾の焔　九本の尾から火柱を落とす |
| 締め | 4.5 | ステージのアイキャッチに寄る | CryptoNinja 1000 Slash Robloxで公開中！ |

字幕は帯に 1 行。通常・チャージ・速さ・奥義は左に色の札を付ける。人物の紹介の行には札を付けない（札があるとセリフに読める）。

## 字幕の中身の取り方

字幕には、確かめた事実だけを書く。設定を足さない。

- 人物: NINJAMCP の `get_character`（ID は `src/shared/KaoGraphic.luau` の `ninja`。宇迦は #015）。クラン・武器・忍術・関係・一言のプロフィール
- 型の名前: `src/shared/Config.luau` の Kata 節の人物の行（コメントに「札打ち」「焔札・扇」などの名前がある）。動きの説明も同じコメントから
- 速さ: Config の `HitoHayasa`（人物の段）と `HayasaDan`（段の値）。同じステージの人物の段と並べて書く
- 通常の秒: 録画した時のサーバーの記録（`logs/<tag>_<型>_dan.txt` の、1 段目の `UgokiAt` から `UgokiAt=nil` まで）
- 表示名: `src/shared/MojiHyoNames.luau`。奥義は画面の表記どおり「奥義」と書き、「無双」は書かない
- 数は画で数える。Config の数（札 5 枚など）と予兆の線の数が違うことがあるので、合わなければ数字を外す

## 始める前に

- Studio の決まり（AGENTS.md）を守る。`get_studio_state` が Edit のときだけ始め、録り終えたら自分のテストプレイを止める。本人が Play 中なら録らない
- Config やスクリプトは一時的にも変えない。録るのは今の main のまま
- 素材と書き出しは `~/Movies/Musou/x_post_<人物>/`（`work/` に録画）と `~/Movies/Musou/x_<人物>_shokai_v1.mp4`
- 手元の道具 `~/musou-work/qa/bot.py` と `~/musou-work/qa/r-1219u/`（`common.py`・`lib.py`・`base.py`）を使う

## 1. 録る

```bash
python3 -B .agents/skills/chara-shokai/scripts/rokuga_shokai.py --studio <id> --stage Iga3 --cid KariUka \
  --out ~/Movies/Musou/x_post_uka/work --tag u1 \
  --tsujo UkaFudaUchi --charge UkaHomuraOgi --ranbu UkaKyubi
```

- 出撃 → 体力を戻し続ける → 下忍の AI を止める → `WarpToJonin` → 人物の AI を止める、の順に進む。出ていない人物は `SusumeDankai` で段を進める
- 画面の UI、拠点の札（`KoteiFuda.Panel`）、名札、ほかの人物と下忍は、自分の画面でだけ消す
- 型のカットは、人物を北向きに錨で置き、プレイヤーを正面 7（奥義は 10）に置いて `UseKata` を 2 回出す。通常は 1 段目だけを渡せば続きの段も出る
- 左上の黄色い札（型の名前と秒）は、切り出しの目印。編集で消す
- 一部だけ録り直すときは `--shots intro` のように絞る。`--tag` を変えれば前の録画は残る
- 段の多い人物は `--byo-tsujo` を延ばす（1 回ぶんの段が終わるまで待つ）

操作キャラ（刃・酉花・石舟斎・金鬼）は `--player` を付ける。伊賀3 に出撃し（明るく開けている。伊賀1 は夕暮れで暗い）、`SelectCharacter` で選び、模擬キーで攻撃する。

```bash
python3 -B .agents/skills/chara-shokai/scripts/rokuga_shokai.py --studio <id> --stage Iga3 --cid Torika --player \
  --out ~/Movies/Musou/x_post_torika/work --tag p1
```

- 通常は Z を `--hold-tsujo` 秒（既定 4.5）押し続けて 6 段。チャージは Z を `--hold-charge` 秒押してから X（段の数で C2〜C6）。奥義は `SetOugiGauge` で満たして Q。速さは D で横へ走る
- 型のたびに周りの敵を倒し、下忍 8 人を正面（北）に並べ直す。並べた下忍だけを画面に残す
- 書き出しは `<tag>_tsujo`・`<tag>_charge`・`<tag>_ougi`。操作キャラには左上の黄色い札が出ない（型の始まりが取れない）ので、つなぐときはコマを並べて `a`・`b` を決め、`kata` を付けない
- 走ると建物にぶつかることがある。ぶつかる前の秒を使う

録ったら、コマを並べて見る。

```bash
ffmpeg -v error -y -i <録画>.mp4 -vf "fps=3,scale=320:-1,tile=6x4" -frames:v 1 /tmp/narabi.jpg
```

- 1 本目の `fps` が 15 前後なら、Studio が背面にある。本人に前面へ出してもらう（宇迦の回は 30）
- 全身・顔のカットで、人物が護符を頬の横に立てるような構えで立っているか見る

## 2. カメラの値

`rokuga_shokai.py` の値で宇迦は収まった（`P` は人物の位置、`f` は人物の正面、`s` は横）。体の大きさが違う人物は、1 本目の画で直す。

| カット | 置き方 |
|---|---|
| 全身 | 半径 9・高さ +0.8 で回り、+0.2 を見る。画角 50 |
| 顔 | 半径 6・高さ +1.2 で回り、+1.0 を見る。画角 32 |
| 通常 | 正面 10・横 11・高さ 2.5 から、正面 3・高さ 0.5 を見る。画角 55 |
| チャージ | 正面 20・横 13・高さ 8 から、正面 7 を見る。画角 60（扇の半径 16 が入る） |
| 奥義 | 正面 27・横 17・高さ 11 から、正面 8 を見る。画角 62（扇の半径 22 が入る） |
| 速さ | 人物の横（-13, 3.5, 4）から追う。画角 55。`Humanoid:MoveTo` で 45 先へ走らせる |

## 3. つなぐ

`scripts/build_shokai.py` に設定の JSON を渡す。例は `shokai_uka.json`（`src` は録画の名前、`a`〜`b` は使う秒）。

```bash
/opt/homebrew/bin/python3.11 -I .agents/skills/chara-shokai/scripts/build_shokai.py ~/Movies/Musou/x_post_uka/shokai.json
```

- `kata: true` のカットは、黄色い札の字が出たコマ（型の始まり）からの秒。頭は `a: -0.05` にする（その前は錨で止めた姿）
- 顔のカットは `"crop": "kao"` で上半分に寄せる。構えの姿に変わった後の秒を選ぶ
- 奥義の `b` は最後の当たりの少し後まで。長いと燃え残りの静かな間が続く
- 立ち絵は `assets/faces/<id>/tachie.png` を使う（先に開いて見る。別のキャラがいれば下の「立ち絵に別のキャラがいるとき」）。BGM はステージの曲（`src/shared/Bgm.luau` の Audiostock の番号。wav は `~/Downloads/Fukubukuro_Emotion/`）、締めは `assets/eyecatch/<ステージ>/` の絵
- 作ったら全体を 0.5 秒おきに並べて見る。札・火・尾など型の見た目が写っているか、字幕が型と合っているか、頭の札・全身・顔・速さのカットに紹介する人物以外のキャラが写っていないか（端に切れた一部も）、HUD・拠点の札・Roblox の名前・黄色い札が残っていないか

### 立ち絵に別のキャラがいるとき

紹介する人物だけを写す（2026-12-21 本人の指示）。瀬織の `tachie.png` は左端に御霊が切れて入っていて、そのまま頭の札に出た。

- 元の `assets/faces/<id>/tachie.png` は変えない。消した写しを `~/Movies/Musou/x_post_<人物>/tachie.png` に作り、`shokai.json` の `tachie` をそこへ向ける
- 消すのは別のキャラだけ。手に持つ武器、体や技の一部（ろうそく・炎・尾）、腕に止まったハヤテの鷹は残す
- 紹介する人物と離れているときは、消すキャラの中の 1 点から塗りつぶして透明にする（瀬織は点 (40, 480) で御霊だけが消えた）。つながっているときは、境目を手で切る

```bash
/opt/homebrew/bin/python3.11 -I - <元の tachie.png> <写し.png> 40 480 <<'E'
import sys
from PIL import Image, ImageChops, ImageDraw
im = Image.open(sys.argv[1]).convert("RGBA")
a = im.getchannel("A")
m = a.point(lambda v: 255 if v else 0)
ImageDraw.floodfill(m, (int(sys.argv[3]), int(sys.argv[4])), 128)
im.putalpha(ImageChops.multiply(a, m.point(lambda v: 0 if v == 128 else 255)))
im.save(sys.argv[2])
E
```

- 写しを開いて、紹介する人物が欠けていないこと、消したキャラの切れ端が残っていないことを見る

## 4. X に予約投稿する（頼まれたとき）

金鬼・宇迦の回と同じ形にする。

1. `~/Movies/Musou/x_post_<人物>/post/` に `media.mp4`（動画の写し）と `text.txt`（本文）を置く
2. 本文は 280 以内、リンクなし、「無双」を書かない。書き出しの例「CryptoNinja 1000 Slashの伊賀3に出てくる敵将、宇迦を紹介！」、締めの例「Robloxで公開中です！」
3. `python3 -I ~/Movies/Musou/daily_x/post_daily.py <post フォルダ> --at HH:MM --dry-run` で長さとアカウント（yhei_hei）を確かめる
4. 本文を自分で書いたときは、予約の前に本人に見せて OK をもらう
   - 見せる前に、`/Users/yhei/Documents/yhei/.agents/skills/post-x/SKILL.md` の「2. 出す前の確認」の 5 つを通す（本人を知らない人に分かるか・1 行目で手が止まるか・誰が誰になぜ送るか・本人にしか書けない細部・2 行目が 1 行目の約束を果たすか）。書き出しの形を替えるのは本人が頼んだときだけ
5. 1 回きりの予定タスク（`x-post-musou-<人物>-<日付>`）を、投稿の 5 分前に起動するように作る。中身は `x-post-musou-uka-20261220` を写す（`post_daily.py --at`、30 分過ぎたら出さない、`result.json` で二重投稿を防ぐ、release のメモと `daily_x/ledger.md` に書き足す）。写し元にあるゲームのリンクのリプの行は落とす（本人 2026-12-28。リンクは本文にもリプにも付けない）
6. `~/Documents/yhei/tweet/release/<日付>_<時刻>_musou_<人物>_shokai.md` に、素材・本文・確かめたことを書く
7. 同じ朝に別の予約があれば本人に伝える

## つまずいた所（宇迦の回）

- **錨で止めると姿が固まる。** 人物を錨（`Anchored`）と `MoveTo` で置くと、その時の姿のまま止まる。全身・顔のカットでは人物に触らず、プレイヤーだけを 40 離す
- **置いても歩き戻る。** AI を止めても、前に出した `MoveTo` の行き先へ歩き続ける。型のカットでは、置いた後に `MoveTo` を今の場所へ出し直して錨で止め、型を出す直前に錨を外す
- **拠点の札が残る。** 「東の沢 敵軍 耐久」の札は ScreenGui を消しても残った。`PlayerGui.KoteiFuda.Panel` を「耐久」の字で探して隠す
- **緑の伏兵が残る。** Humanoid の無いモデルもある。`Enemies`・`KotaiPool`・`JoninKotai`・`Heiki` の中を人物以外すべて隠す
- **顔のカメラの高さ。** 人物の体つきで顔の高さが違う。1 本目で顔が画面の中央に来るかを見て、高さと見る点を直す
