---
name: shinchoku-douga
description: musou（CryptoNinja 1000 Slash）の進捗・新要素の紹介動画を、ロマ子さまの声つきで作るときに使う。「いつもの進捗動画」「ロマ子さまボイスで」「今日の進捗を動画にして」「新キャラが増えたよーって動画」「wip紹介動画」「アプデ報告の動画」と言われたとき、2 人以上の人物や複数の新要素を 1 本で見せるとき、作った動画を X に予約投稿するときも使う。Studio で録る → ElevenLabs の声 → 字幕と BGM を付けて組み立て → 映り込みの検品 → X の予約まで（約 40〜55 秒・1440x1120・60fps）。人物 1 人の技を順に見せる、声なしの定型の紹介（毎朝 7:00 の形）は chara-shokai。
---

# 進捗・紹介動画を作る（ロマ子さまの声つき）

手本は `~/Movies/Musou/x_post_nemu_shaoran/`（2026-12-24、ネムとシャオラン、40.9 秒）。
同じ形で前に作ったのは `x_post_koga_wip/`（本人の録画が主の回）、`x_post_update1222/`、`x_post_update1220/`。

本人の頼み方は「明日の5:30にいつもの進捗動画をXに上げたい。甲賀の操作キャラでネムが増えたよー　格闘がすごいよー　リーリーがついてきてかわいいし奥義がダイナミックだよー！みたいな。必要であればStudioで録画してね」。
このくらいの粗い言葉から、台本・録画・声・組み立て・予約までを進める。

`S` はこの Skill の `scripts/`、`P` はその回のフォルダとする。

```bash
S=~/github/musou/.agents/skills/shinchoku-douga/scripts; P=~/Movies/Musou/x_post_<題>
```

## 決まり

- **ゲームの音は入れない。** 音は声と BGM だけ。三味線などの演出の音も入れない（本人 2026-12-22「いつもの通り無音に」）
- 「無双」を字幕・声・本文に書かない。奥義は「奥義」と書く
- 公開していない編は「開発中」と書き、「遊べる」と書かない。逆に、ゲーム全体を「開発中」と書かない（伊賀編は公開済み）
- 冒頭はゲームの画面から始める。一枚絵やロゴは締めに置く。最初の 2 秒で手が止まるかで決まるため
- 見せたい人物は、その場面で一番目立つように映す。1 秒では短い。「マジで一瞬しか映ってなくて令に目がいっちゃう」（本人 2026-12-23）で 2 秒に延ばし、相手だけが映る録画に替えた
- 声は文の途中で切らない、間を足さない。「変に調整しない方がいいかも。直前が変に切れてる」（本人 2026-12-23）。合わないときは画の側を動かす
- まだ見せていない敵の名前や先の展開は出さない
- 頼みの言葉と人物が合わないことがある（ネムの話の中の「格闘・リーリー」はシャオランのこと）。NINJAMCP の `get_character` と Config で確かめ、どう読んだかを報告に書く

## 1. 台本を決める

頼まれた点を全部入れ、人物ごとに「名前 → 見せ場 → オチ」の順に並べる。いちばんの落差（かわいい → 巨大化）は後ろに置く。

手本の並びは次のとおり。25 場面で、1 場面は 0.8〜3 秒。

| 秒 | 場面 | 字幕の例 |
|---|---|---|
| 0〜1.7 | 一番派手な技を 2 つ | 甲賀編の操作キャラに…… |
| 1.7〜3.9 | 2 人を左右に並べる | 新しい仲間が、ふたり！ |
| 3.9〜12.8 | 1 人目（名前・筆・技 3 つ・奥義） | 描いた絵が、飛び出してくる！ |
| 12.8〜20.2 | 2 人目（名前・格闘・蹴り 2 つ） | 回し蹴りからの……後ろ回し蹴り！ |
| 20.2〜34.0 | 相棒と奥義（後ろから → 横から） | かわいい！ → と、思ったら…… → どーーん！！ |
| 34.0〜38.3 | 開発中の判 → 一枚絵 | 甲賀編、乞うご期待！ |
| 38.3〜40.9 | ロゴ | 伊賀編はRobloxで公開中！／甲賀編は開発中 |

調子は明るく、軽い自虐とツッコミ。直っていない動きは笑って見せてよい（「ガニ股でバタバタしてるｗ」）。

## 2. 録る

本人の録画を渡されたらそれを使い、足りない場面だけ録る。
手元にある録画（`~/musou-work/qa/r-*/shots`、`~/Movies/Musou/x_post_*/`）も先に探す。ただし見た目を直した後の技は、録った時刻が直しの commit より後かを見る。

Studio の決まりは AGENTS.md に従う。`get_studio_state` が Edit のときだけ始め、本人が Play 中なら録らない。

```bash
echo -n <studio_id> > ~/musou-work/qa/r-1225x/id
python3 -B $S/tanmatsu.py on
python3 -B $S/rokuga.py n1 Nemu ougi,cha
python3 -B $S/rokuga.py n2 Nemu kao,kaku
python3 -B $S/rokuga.py n3 Nemu ougiyoko
python3 -B $S/tanmatsu.py off
```

- `studio_id` は `list_roblox_studios` で毎回読む。プレースを開き直すと変わる
- 1 回は 1 分以内。`<tag>` を変えれば前の録画は残る。書き出しは `~/musou-work/qa/r-1225x/shots/<tag>_<場面>.mp4`
- 最後の行が `server 0`・`client 0`（スクリプトのエラーなし）、`Game Stopped`、`Edit` で終わるか見る
- 大きさは 1360x768。1456x688 なら `tanmatsu.py on` が効いていない。録り直す
- 奥義を横から録る `ougiyoko` は単独で録る。後の場面のカメラまで横を向く
- 終わったら `off` の出力が `default`・`Level21` かを見る
- 将（敵・味方の上忍）を録るなら `chara-shokai` の `rokuga_shokai.py`

録ったら並べて見て、使う秒を選ぶ。使うものだけ `$P/rec/` へ写す。

```bash
python3 -B $S/narabe.py <録画>.mp4 <scratchpad>/a.jpg - 6 300 0:7:30
```

## 3. 声を作る

本人の Chrome の ElevenLabs（ログイン済み。`https://elevenlabs.io/app/speech-synthesis/text-to-speech`）で、声 Romaco、モデル Eleven v4。画面に別の声が出ていたら選び直す。

1. 台本を 3 本（1 本 12 秒前後）に分け、`$P/voice/m1.txt`〜`m3.txt` に置く
2. 文字の欄を全部選んで台本に入れ替え、Cmd+Enter で生成する。1 回で 2 テイクできる
3. 2 本とも落とし、すぐ `koe_toru.py` で移す。次の台本はその後に落とす
4. 読みを確かめ、2 テイクから選ぶ

```bash
python3 $S/koe_toru.py $P/voice m1
uvx --offline --from mlx-whisper python $S/koe_yomi.py $P/voice/*.wav
```

書き方の例:

```
[excited] ふたりめは、シャオラン！ [excited] 素手の格闘が、とにかく、すごい！ [laughs] そして、相棒の、リーリー。 [happy] ちょこちょこ、ついてくる…… [excited] かわいい！
```

- 文ごとに感情の札を付ける（`[excited]` `[laughs]` `[happy]` `[surprised]` `[dramatic]` `[mischievously]` `[shouting]`）
- 読み違える字はかなで書く。甲賀は「こうが」、宇迦は「うか」、於兎は「おと」、1人目は「ひとりめ」、乞うは「こう」
- 区切りの読点を多めに入れる。間ができ、場面の切り替えに使える
- 生成のたびに本人のクレジットを使う。台本を固めてから作り、使った回数を報告に書く
- 確かめは文字起こしだけで、耳では聞いていない。報告にそう書く

## 4. 組み立てる

```bash
mkdir -p $P/{rec,voice,img,work,post}; cp $S/build.py $P/build.py
cd $P && REDO=all /opt/homebrew/bin/python3.11 -I build.py
```

`build.py` の中身は手本の回のままなので、次を書き替える。

- `V`: 声の文の区切り。`koe_yomi.py` の「谷」の中に置く
- `SCENES`: 場面。`dur` は声の長さから決める。出力の「間」が 0〜0.2 秒くらいに続けば自然に聞こえる
- `BGM`: 紹介するステージの曲（`src/shared/Bgm.luau` の番号）。`ART`: 締めの一枚絵（`assets/eyecatch/<ステージ>/`）
- 頭の説明: 素材・声・曲の出どころ

画の作り方:

- 技は `speed` 0.3〜0.6 のスローにすると何が起きたか分かる。格闘の連打は 0.85 くらいで勢いを残す
- 小さいもの（相棒・手元・足）は `crop` で寄る。縦横比は 1440:990 にそろえる（550x378、800x550、1116x768 など）
- 本人の録画は角が丸く、左上に Roblox の印がある。`crop` で外す（例は `x_post_koga_wip/build.py` の `FW`・`FO`）。寄るときは、ゲームの台詞の帯が途中で切れて残らない高さにする
- 字幕は 1 行。強調は `<b>`（赤）。`tag` は人物や技の名前
- 1 場面だけ直すなら `REDO=<場面の名前>`。場面を足した・並べ替えたときは番号がずれるので `REDO=all`
- 字幕を描く Chrome が `SIGABRT` で落ちることがある。`REDO` なしで走らせれば続きから作る

書き出しは `work/media_new.mp4`。確認が済むまで `post/` へ写さない。

## 5. 確かめる

```bash
/opt/homebrew/bin/python3.11 -B $S/zenkoma.py $P <scratchpad>/zen
ffmpeg -v error -y -i $P/work/media_new.mp4 -vf "fps=4,scale=250:-1,tile=9x10" -frames:v 1 -update 1 <scratchpad>/f1.jpg
ffmpeg -v error -y -ss 22.5 -i $P/work/media_new.mp4 -vf "fps=4,scale=250:-1,tile=9x10" -frames:v 1 -update 1 <scratchpad>/f2.jpg
ffmpeg -hide_banner -i $P/work/media_new.mp4 -af ebur128=peak=true -f null - 2>&1 | grep -E "I:|Peak:" | tail -2
uvx --offline --from mlx-whisper python $S/koe_yomi.py $P/work/media_new.mp4
```

- **使う区間の元のコマを全部見る（`zenkoma.py`）。** 味方の将・名札・技の粒が 1〜数コマだけ映ることがある。手本の回は 1 秒ごとに並べて合格とした後に 3 か所見つかり、録り直した
- 映り込みは `crop` か頭の秒をずらして外す。外れなければ録り直す
- 完成版は 4 コマ/秒で並べ、字幕と場面が合っているか、短すぎて分からない場面・間延びした場面がないかを見る
- 音は -14.5 LUFS 前後、ピーク -1.4 dBFS 前後
- 「codex に相談して」「桜井さんに相談して」と言われたら `codex-soudan`・`sakurai` を使う。渡すのは 1 秒ごとの並べ画・`build.py`・台本・本文。問いは「冒頭の 3 秒」「間延びと短すぎ」「本文の 1 行目」「出すとまずい点」が役に立った

確認用に、スマホで見る軽い版（幅 720 くらい）を `SendUserFile` で送る。差し替えたら最後の版がどれかを書く。

## 6. X に出す

本人が投稿と時刻を頼んだときだけ予約する。動画だけの頼みなら、作って見せるところで止める。

1. **時刻の被りを見る。** 予定タスクの一覧と、X の予約一覧（内蔵ブラウザで `https://x.com/compose/post/unsent/scheduled`。読むだけ）。被ったら本人の言葉（「ずらしてね」など）に従い、無ければ聞く
2. **本文を書く。** `$P/post/text.txt`。1 行目は、本人を知らない人の手が止まる一言（「このちっちゃいパンダ、奥義がダイナミックすぎるw🐼」）。2 段目で何のゲームの何かを言う（「Robloxで作ってるCryptoNinja 1000 Slash、開発中の「甲賀編」の……」）。リンクは本文にもリプにも付けない（本人 2026-12-28）。280 を超えてよい。`~/Documents/yhei/.agents/skills/post-x/SKILL.md` の「2. 出す前の確認」を通す
3. **動画を写して予行する。** 投稿はされない

   ```bash
   cp $P/work/media_new.mp4 $P/post/media.mp4
   python3 -I ~/Movies/Musou/daily_x/post_daily.py $P/post --at HH:MM --dry-run
   ```

4. **1 回きりの予定タスクを作る。** 名前は `x-post-musou-<題>-<日付>`、投稿の 5 分前に起動。中身は `~/.claude/scheduled-tasks/x-post-musou-nemu-shaoran-20261225/SKILL.md` を写し、日時・フォルダ・本人の言葉・release と台帳の行を替える。`HOLD` で止まる、30 分過ぎたら出さない、`result.json` で二重に出さない、の 3 つは残す。写し元にある「自分へのリプでゲームのリンクを付ける」「リプのリンクが付いたかを報告する」は落とす
5. **記録を書く。** `~/Documents/yhei/tweet/release/<日付>_<時刻>_musou_<題>.md`。形は `20261225_0530_musou_nemu_shaoran.md` にそろえる（素材・声・曲・本人の指示・KPI宣言・本文・検品）
6. **報告する。** 動画と本文、頼みをどう読んだか、耳で聞いていないこと、使った声の回数。止め方は `$P/post/HOLD` を置くこと。予定の時刻に Mac が起きていてアプリが開いている必要があること。予定タスクを作った結果に許可モードの注意が出たら、それも伝える

予約の後に直すときは、`post/` の `media.mp4` と `text.txt` を差し替えれば同じ予約で出る。差し替えたら予行をもう一度通す。
