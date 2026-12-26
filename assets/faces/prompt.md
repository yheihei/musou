# 顔グラフィックの作り方

会話窓（#34）・戦闘中の台詞（#35）・出撃前のキャラクターの札・秘計の墨帯のカットインに出す顔グラフィックの作り方。

2026-10-30 から、顔は NINJAMCP の公式原画1枚を切り抜いたもの（`kao.png`）にそろえ、表情の差分は出さない（#13 の PM判断 2026-10-30）。
本人の希望は「全部 NINJAMCP からとってきた公式絵を使った方がいいかも。表情差分なし」。
NINJAMCP の設定と画像は、公式素材として使ってよいと本人が判断している。
Codex で作った5表情（`tsujo.png` など）は「旧」として残し、公式原画を Roblox に登録するまでの代わりと、戻すときのために消さない。

## 公式原画

### 出典

2026-10-30 に NINJAMCP の `get_character` で取った。元画像は `image_url` の 2D イラスト。
元画像はリポジトリに入れない。
ゲームの中で使ってよいことは本人の判断による。元絵の権利者からの外部への公開の許諾は、確認済みとしていない（#13 の PM判断）。

| キャラクター | KaoGraphic の ID | NINJAMCP の ID | 元画像 | 元の大きさ | 切り抜き（1辺・左・上） |
|---|---|---|---|---|---|
| 刃 | `Jin` | #001 | `https://cn-lore-mcp.nubonba.workers.dev/images/001.jpg` | 1000 × 1000 | 580・240・95 |
| 酉花 | `Torika` | #012 | `https://cn-lore-mcp.nubonba.workers.dev/images/012.jpg` | 1000 × 1000 | 580・230・120 |
| 石舟斎 | `Sekishusai` | #038 | `https://cn-lore-mcp.nubonba.workers.dev/images/038.jpg` | 1024 × 1021 | 690・136・10 |
| 金鬼 | `KanaOni` | #005 | `https://cn-lore-mcp.nubonba.workers.dev/images/005.jpg` | 1000 × 1000 | 580・222・95 |
| ハヤテ | `Hayate` | #014 | `https://cn-lore-mcp.nubonba.workers.dev/images/014.jpg` | 1000 × 1000 | 670・128・110 |
| カルマ | `Karma` | #024 | `https://cn-lore-mcp.nubonba.workers.dev/images/024.jpg` | 1000 × 1000 | 580・240・105 |
| アウン | `Aun` | #029 | `https://cn-lore-mcp.nubonba.workers.dev/images/029.jpg` | 1000 × 1000 | 620・210・15 |
| アトザ | `Atoza` | #013 | `https://cn-lore-mcp.nubonba.workers.dev/images/013.jpg` | 1000 × 1000 | 580・243・125 |

### 伊賀2 の 7 人

2026-11-24 の本人の依頼「ゆい、れい、あんね、しおん、岩爺、咲耶、コハクの顔画像も公式絵からとって設定してね」。
元画像は NINJAMCP の `image_url` の 2D イラストで、2026-11-24 に落とし直して `~/musou-work/characters/<id>/source.jpg` と MD5 が同じことを確かめた。
`kao.png` は下の切り抜きで作った。同じ日に本人の承認で、Studio MCP の `upload_image` で登録した（作成者 yhei_hei。公開の設定は変えていない）。
ID は `KaoGraphic.luau` の `genga` にある（七の砦の 2 度目の出会い `…Ato` は、最初の出会いの ID の顔を引く。`KaoGraphic.get`）。

| キャラクター | KaoGraphic の ID | NINJAMCP の ID | 元画像 | 元の大きさ | 切り抜き（1辺・左・上） | Roblox の ID |
|---|---|---|---|---|---|---|
| 令 | `KariRei` | #019 | `https://cn-lore-mcp.nubonba.workers.dev/images/019.jpg` | 1000 × 1000 | 580・215・60 | 131432017129387 |
| 結 | `KariYui` | #017 | `https://cn-lore-mcp.nubonba.workers.dev/images/017.jpg` | 1000 × 1000 | 580・245・85 | 108713878810790 |
| 餡音 | `KariAnne` | #009 | `https://cn-lore-mcp.nubonba.workers.dev/images/009.jpg` | 1000 × 1000 | 600・220・25 | 106046011087500 |
| 紫苑 | `KariShion` | #031 | `https://cn-lore-mcp.nubonba.workers.dev/images/031.jpg` | 1000 × 1000 | 620・170・40 | 134432367774380 |
| 岩爺 | `KariGanzi`（`KariGanziAto` も同じ顔） | #016 | `https://cn-lore-mcp.nubonba.workers.dev/images/016.jpg` | 1000 × 1000 | 620・195・20 | 85996151222303 |
| 咲耶 | `KariSakuya`（`KariSakuyaAto` も同じ顔） | #002 | `https://cn-lore-mcp.nubonba.workers.dev/images/002.jpg` | 1000 × 1000 | 600・200・45 | 70975733898983 |
| 狐白 | `KariKohaku`（`KariKohakuAto` も同じ顔） | #003 | `https://cn-lore-mcp.nubonba.workers.dev/images/003.jpg` | 1000 × 1000 | 600・200・55 | 131036815649335 |

- 咲耶と狐白の結った髪の先は左で少し切れる（カルマの襟巻きと同じ）。狐白は面を着けた姿が公式の絵
- 置き場所は `assets/faces/kari<人物>/kao.png`（`KaoGraphic.gengaPathOf` が引く、ID を小文字にした名前）

- 石舟斎は高い髷の先まで入れたので、ほかの4人より顔が小さい
- ハヤテは相棒の鷹ナルカミの頭まで入れたので、顔が右に寄る
- NPC（#25）は人選が決まってから、同じ手順で足す。カルマだけ先に足した（#25 の PM判断 2026-11-03 15:03）
- アウンは逆立つ髪の先まで入れたので、ほかより顔が小さい。アトザの襟巻きの先は左で切れる（カルマと同じ）
- アウンとアトザは 2026-11-05 に本人の許可で `upload_image` で登録した（アウン 102114165498312・アトザ 87622696829494。作成者 yhei_hei、非公開の限定共有のまま）
- 5枚は 2026-10-30 に Studio MCP の `upload_image` で登録した（刃 83032462007569・酉花 94863058497132・石舟斎 101944848308322・金鬼 130959948282490・ハヤテ 82317754071302）。カルマは 2026-11-03 に本人の「任せる」で同じ方法で登録した（80644920848839）

### 伊賀3 の甲賀の敵将 5 人

#284 の PM判断（2026-12-05）。元画像は NINJAMCP の `image_url` の 2D イラストを 2026-12-05 に落とし、下の切り抜きで作った（前に手元にあった於兎・宇迦・おえんの 3 枚は出どころの記録が無いので、同じ手順で作り直した）。同じ日に `upload_image` で登録した（作成者 yhei_hei。公開の設定は変えていない）。コンガ・イズナは伊賀3 の大手番・二丸番の人物。

| キャラクター | KaoGraphic の ID | NINJAMCP の ID | 元画像 | 元の大きさ | 切り抜き（1辺・左・上） | Roblox の ID |
|---|---|---|---|---|---|---|
| 於兎 | `KariOto` | #006 | `https://cn-lore-mcp.nubonba.workers.dev/images/006.jpg` | 1000 × 1000 | 600・190・20 | 99780134091312 |
| 宇迦 | `KariUka` | #015 | `https://cn-lore-mcp.nubonba.workers.dev/images/015.jpg` | 1000 × 1000 | 600・200・60 | 90078417691206 |
| おえん | `KariOen` | #036 | `https://cn-lore-mcp.nubonba.workers.dev/images/036.jpg` | 1000 × 1000 | 560・250・160 | 89521731149228 |
| コンガ | `KariKogaBan2` | #030 | `https://cn-lore-mcp.nubonba.workers.dev/images/030.jpg` | 1000 × 1000 | 580・210・95 | 120556447634959 |
| イズナ | `KariKogaBan4` | #037 | `https://cn-lore-mcp.nubonba.workers.dev/images/037.jpg` | 1000 × 1000 | 580・200・80 | 114471687433795 |

### 伊賀4 の雑賀の敵将 6 人

#460（#284 と同じ作り）。元画像は NINJAMCP の `image_url` の 2D イラストを 2026-12-10 に落とし、下の切り抜きで作った。鉄砲頭は名の無い組頭なので、顔は共通のまま。Roblox の ID は 2026-12-10 に登録（孫市の原画はキセルをくわえていて、そのまま上げた 75581200108677 は「タバコ製品」で警告を受けた。使わない。孫市はキセルを消した版 `~/musou-work/props/magoichi_kao/kao.png` を登録し、`karimagoichi/kao.png` もその版。#460・#465）。ほかの 5 人は upload_image。

| キャラクター | KaoGraphic の ID | NINJAMCP の ID | 元画像 | 元の大きさ | 切り抜き（1辺・左・上） | Roblox の ID |
|---|---|---|---|---|---|---|
| 孫市 | `KariMagoichi` | #034 | `https://cn-lore-mcp.nubonba.workers.dev/images/034.jpg` | 1000 × 1000 | 580・215・95 | 132331448725889（キセルを消した版。#460） |
| 弁天 | `KariBenten` | #023 | `https://cn-lore-mcp.nubonba.workers.dev/images/023.jpg` | 1000 × 1000 | 600・220・40 | 91560830737714 |
| 凪紗 | `KariNagisa` | #008 | `https://cn-lore-mcp.nubonba.workers.dev/images/008.jpg` | 1000 × 1000 | 560・220・130 | 88260867172606 |
| イチヤ | `KariIchiya` | #025 | `https://cn-lore-mcp.nubonba.workers.dev/images/025.jpg` | 1000 × 1000 | 580・230・110 | 119742687110176 |
| 久遠 | `KariKuon` | #033 | `https://cn-lore-mcp.nubonba.workers.dev/images/033.jpg` | 1000 × 1000 | 580・265・60 | 77526447137185 |
| 瀬織 | `KariSeori` | #032 | `https://cn-lore-mcp.nubonba.workers.dev/images/032.jpg` | 1000 × 1000 | 600・255・50 | 104217756861241 |

- 久遠の左の鬼火と、瀬織の左の相棒ミタマは、顔を中央に置くため範囲の外にした（左の端に数画素だけ掛かる）

### 甲賀1 のゴコウ

#589（#460 と同じ作り）。元画像は NINJAMCP の `image_url` の 2D イラストを 2026-12-23 に落とし、下の切り抜きで作った。Roblox の ID は同じ日に Open Cloud の Image として登録。タバコ・酒・薬物は写っていない。会話の立ち絵（tachie.png）は下の表（#615）。

| キャラクター | KaoGraphic の ID | NINJAMCP の ID | 元画像 | 元の大きさ | 切り抜き（1辺・左・上） | Roblox の ID |
|---|---|---|---|---|---|---|
| ゴコウ | `KariGoko` | #040 | `https://cn-lore-mcp.nubonba.workers.dev/images/040.jpg` | 1000 × 1000 | 580・245・95 | 71036663674805 |

### 甲賀2 のシンラ

#661（ゴコウと同じ作り）。元画像は NINJAMCP の `image_url` の 2D イラストを 2026-12-27 に落とし、下の切り抜きで作った。Roblox の ID は同じ日に Open Cloud の Image として登録。タバコ・酒・薬物は写っていない（左に髑髏の面の付いた兜が浮いている）。会話の立ち絵（tachie.png）は下の表。

| キャラクター | KaoGraphic の ID | NINJAMCP の ID | 元画像 | 元の大きさ | 切り抜き（1辺・左・上） | Roblox の ID |
|---|---|---|---|---|---|---|
| シンラ | `KariShinra` | #041 | `https://cn-lore-mcp.nubonba.workers.dev/images/041.jpg` | 1024 × 1024 | 590・238・110 | 106074613620374 |

### 操作キャラクターのネム

#598（ゴコウと同じ作り）。元画像は NINJAMCP の `image_url` の 2D イラストを 2026-12-23 に落とし、下の切り抜きで作った。タバコ・酒・薬物は写っていない。会話の立ち絵（tachie.png）は下の表。2026-12-25 に Open Cloud の Image として登録した（#626）。

| キャラクター | KaoGraphic の ID | NINJAMCP の ID | 元の大きさ | 切り抜き（1辺・左・上） | Roblox の ID |
|---|---|---|---|---|---|
| ネム | `Nemu` | #026 | 1000 × 1000 | 460・292・145 | 96546930527345 |

### 操作キャラクターのシャオラン

#599（ゴコウと同じ作り）。元画像は NINJAMCP の `image_url` の 2D イラストを 2026-12-24 に落とし、下の切り抜きで作った。同じ日に Open Cloud の Image として登録。タバコ・酒・薬物は写っていない。会話の立ち絵（tachie.png）は下の表。

| キャラクター | KaoGraphic の ID | NINJAMCP の ID | 元の大きさ | 切り抜き（1辺・左・上） | Roblox の ID |
|---|---|---|---|---|---|
| シャオラン | `Shaoran` | #028 | 1000 × 1000 | 560・253・118 | 107046854331306 |

- 左肩の後ろのリーリーは、団子髪と顔を中央に置くため左の端で切れる（立ち絵には全部入る）

### 会話の立ち絵（tachie.png。#516）

#515 の会話の左下の大きな顔に使う、背景を抜いた透過の PNG。元は上の表と同じ公式原画（`~/musou-work/characters/<id>/source.jpg` の 1000px）で、描き足し・作り直しはしない。
道具は `tools/faces/tachie.py`（ImageMagick だけを使う）。

1. 上の表の kao.png の切り抜き（1辺 `S`・左 `X`・上 `Y`）を 1.3 倍の正方形に広げる（上はそのまま、左右は中央をそろえる、絵の外に出る時は内へ寄せる）。肩・胸まで入る
2. 左上・右上の 16 画素の角の平均を背景の色にし、四辺のうち背景の色に近い（距離 30 未満）点を 6 画素おきに種にして、色の幅 18%（岩爺・刃・カルマ・アトザは 12%。18% だと岩爺は白い髪とひげ、ほかの 3 人は暗い服まで抜けた）で塗りつぶして抜く。塗りは背景に近い印の色で行い、最後にその色だけを透明にする（縁を足したり透明で塗ったりすると黒い服まで抜けた）
3. 閉じた背景（髪と持ち物の間など）は種を足して抜く（弁天は 2 か所）
4. 768 × 768 の PNG32 で `assets/faces/<ID の小文字>/tachie.png` に置く
5. 登録の前に、タバコ・酒・薬物の小物が写っていないかを見る（#465）。孫市は kao.png でキセルを消した口元（元画像の 466〜697・482〜556）を元画像に戻してから作った。凪紗の左手の筒は公式の武器の巻物
6. Studio MCP の `upload_image` で登録し（公開の設定は変えない）、`KaoGraphic.luau` の `tachie` に ID を書く（`KaoGraphic.tachieOf`）
7. 操作キャラクターは、絵の中の目の高さ（両目の瞳の中心の平均 ÷ 768）を `KaoGraphic.luau` の `me` に書く

```sh
python3 tools/faces/tachie.py ~/musou-work/characters/magoichi/source.jpg assets/faces/karimagoichi/tachie.png 580 215 95
# 岩爺: 色の幅 12
python3 tools/faces/tachie.py ~/musou-work/characters/ganzi/source.jpg assets/faces/kariganzi/tachie.png 620 195 20 1.3 12
# 弁天: 閉じた背景の種（切り抜いた正方形の中の座標）
python3 tools/faces/tachie.py ~/musou-work/characters/benten/source.jpg assets/faces/karibenten/tachie.png 600 220 40 1.3 18 768 559:498,466:505
```

| キャラクター | KaoGraphic の ID | 切り抜き（1辺・左・上） | 色の幅 | 足した種 | Roblox の ID |
|---|---|---|---|---|---|
| 孫市 | `KariMagoichi` | 754・128・95（キセルを消した元画像） | 18% | | 135550470156512 |
| 弁天 | `KariBenten` | 780・130・40 | 18% | 559:498・466:505 | 70844068219917 |
| 凪紗 | `KariNagisa` | 728・136・130 | 18% | | 129949869431407 |
| イチヤ | `KariIchiya` | 754・143・110 | 18% | | 105186181988936 |
| 久遠 | `KariKuon` | 754・178・60 | 18% | | 79840157158932 |
| 瀬織 | `KariSeori` | 780・165・50 | 18% | | 71168672496066 |
| 咲耶 | `KariSakuya` | 780・110・45 | 18% | | 82174162222774 |
| 狐白 | `KariKohaku` | 780・110・55 | 18% | | 88946714151111 |
| 令 | `KariRei` | 754・128・60 | 18% | | 84410278681255 |
| 岩爺 | `KariGanzi` | 806・102・20 | 12% | | 132719831934944 |
| 刃 | `Jin` | 754・153・95 | 12% | | 124676426687885 |
| 酉花 | `Torika` | 754・143・120 | 18% | | 92462153105856 |
| 石舟斎 | `Sekishusai` | 897・33・10 | 18% | | 88910195756520 |
| 金鬼 | `KanaOni` | 754・135・95 | 18% | | 110583006812751 |
| ハヤテ | `Hayate` | 871・28・110 | 18% | | 77414980549728 |
| カルマ | `Karma` | 754・153・105 | 12% | | 111715754803424 |
| アウン | `Aun` | 806・117・15 | 18% | | 103997758768106 |
| アトザ | `Atoza` | 754・156・125 | 12% | | 108839663997911 |
| 結 | `KariYui` | 754・158・85 | 18% | | 133877840618050 |
| 餡音 | `KariAnne` | 780・130・25 | 18% | | 120418465165754 |
| 紫苑 | `KariShion` | 806・77・40 | 18% | | 118608896976044 |
| 於兎 | `KariOto` | 780・100・20 | 18% | | 124812343152369 |
| 宇迦 | `KariUka` | 780・110・60 | 18% | | 91529177707508 |
| おえん | `KariOen` | 728・166・160 | 18% | | 134433151789086 |
| コンガ | `KariKogaBan2` | 754・123・95 | 18% | | 93989860004221 |
| イズナ | `KariKogaBan4` | 754・113・80 | 18% | | 104257283637594 |
| ゴコウ | `KariGoko` | 754・158・95 | 18% | | 113283821903029 |
| シンラ | `KariShinra` | 880・40・125（倍率 1.0） | 12% | 340:415 | 84480849382537 |
| ネム | `Nemu` | 880・82・118（倍率 1.0） | 12% | 550:607・708:628 | 136281506067997 |
| シャオラン | `Shaoran` | 800・118・118（倍率 1.0） | 12% | | 74415377787970 |

- 2026-12-11 に本人の依頼（#516）で登録した（作成者 yhei_hei。公開の設定は変えていない）
- 咲耶・狐白・カルマ・アトザの髪や襟巻きの先、久遠の鬼火、瀬織のミタマは端で切れる
- 持ち物は公式の武器（凪紗・結の巻物、宇迦の護符、瀬織の木槌）で、タバコ・酒・薬物は写っていない

### 規格

| 項目 | 値 |
|---|---|
| 形式 | PNG（RGB。背景は原画の地の色と細かい格子のまま、透過にしない） |
| 大きさ | 512 × 512 の正方形 |
| 範囲 | 頭のてっぺんから胸の上まで。髪・頭巾の結び目・角・刀の柄が切れないように取る |
| 置き場所 | `assets/faces/<キャラクター ID の小文字>/kao.png` |

- 元画像の正方形の範囲を切り抜いて縮めるだけにする。縦横比を変えない、描き足さない、作り直さない
- 背景の色（刃は赤、酉花は紫、石舟斎は青緑、金鬼は橙、ハヤテは緑）は原画のまま残す

### 手順

作業は、リポジトリの外の作業用の場所（`$WORK`）で行う。

1. `get_character` の `image_url` を落とす（`get_character_image` の `style = 2d` と同じ絵。刃で見比べた）

   ```bash
   curl -sSf -o "$WORK/001/001.jpg" https://cn-lore-mcp.nubonba.workers.dev/images/001.jpg
   ```

2. 上の表の切り抜き（1辺 `S`・左 `X`・上 `Y`）で正方形を取り、512 × 512 に縮める

   ```bash
   magick "$WORK/001/001.jpg" -crop "580x580+240+95" +repage -resize 512x512 -strip "PNG24:assets/faces/jin/kao.png"
   ```

3. 画像を開いて、顔が中央で切れていないか、髪や小物が端で切れていないかを見る
4. `lune run test KaoGraphic` で、512 × 512 の PNG かを確かめる
5. 下の旧の手順の「6. Roblox に登録する」と同じく `upload_image` に `http://localhost:8765/jin/kao.png` などを渡して登録し、返ったアセット ID を `src/shared/KaoGraphic.luau` の `genga` の `assetId` に書く。0 のあいだは旧の生成画像が出る

## 旧: 表情差分の作り方（2026-10-01〜10-29）

会話窓と戦闘中の台詞に添える顔グラフィックを、NINJAMCP のキャラクター画像から Codex で作っていた手順。
刃の5表情（`jin/`）でこの手順を固めた。酉花・石舟斎・金鬼・ハヤテ（#24）も同じ手順と規格で作った。
2026-10-30 の PM判断（#13）で公式原画1枚に替えた。画像と手順は戻すときのために残す。

### 規格

| 項目 | 値 |
|---|---|
| 形式 | PNG（RGBA、背景は透過） |
| 大きさ | 512 × 512 の正方形 |
| 範囲 | 頭のてっぺんから胸の上まで |
| 顔の位置 | 頭は左右の中央、頭のてっぺんは上から 8% 前後、目は上から 42% 前後 |
| 絵柄 | 元画像と同じ太い黒の線と平塗り。目を少し大きく丸くし、少し可愛い方向に寄せる |
| 表情 | 通常・怒り・驚き・喜び・苦悶の5つ（`Tsujo`・`Ikari`・`Odoroki`・`Yorokobi`・`Kumon`） |
| 置き場所 | `assets/faces/<キャラクター ID の小文字>/<表情の小文字>.png` |

- 髪型・服の色・小物（額当て、武器、相棒の鷹など）は元画像のまま残す
- 文字・枠・背景の絵・地面の影は入れない
- 表情を変えるときは、目と眉と小さな漫符（怒りの印、汗）だけを変え、構図は通常の画像とそろえる

### 手順

作業は、リポジトリの外の作業用の場所で行う。元画像はリポジトリに入れない。

#### 1. 元画像を取る

NINJAMCP の `get_character_image` を `style = 2d` で呼び、キャラクターのイラストを取る。
返った画像を作業用の場所に `source.jpg` として保存する。
`get_character` が返す `image_url` を落としてもよい（刃は `https://cn-lore-mcp.nubonba.workers.dev/images/001.jpg`）。

#### 2. 通常の表情を作る

下の「通常のプロンプト」を `prompt_tsujo.txt` に書き、Codex の画像生成で作る。

```bash
codex exec -m gpt-6.3-astra -c 'model_reasoning_effort="low"' --skip-git-repo-check -C "$WORK" -s workspace-write --add-dir "$HOME/.codex/generated_images" -i "$WORK/source.jpg" - < "$WORK/prompt_tsujo.txt"
```

- `$WORK` は作業用の場所
- モデルは Astra 6.3 の `low`（2026-12-14 本人の指示）。「not supported」で落ちるときは `codex` が古い（Skill meshy-character の 2 節）
- 生成した画像は `~/.codex/generated_images` に入り、Codex が作業用の場所に `tsujo.png` として写す
- 目の位置などの構図が規格から外れていたら、Codex に直させる（刃では Codex が自分で目の高さを直した）

#### 3. 残りの4表情を作る

通常の画像を土台にして、下の「残りの表情のプロンプト」で4枚を作る。

```bash
codex exec -m gpt-6.3-astra -c 'model_reasoning_effort="low"' --skip-git-repo-check -C "$WORK" -s workspace-write --add-dir "$HOME/.codex/generated_images" -i "$WORK/tsujo.png" -i "$WORK/source.jpg" - < "$WORK/prompt_others.txt"
```

#### 4. 背景を透過にして大きさをそろえる

Codex の出力は白い背景なので、ImageMagick で縁から白を抜いて透過にし、512 × 512 に縮める。
縁につながった白だけを抜くので、目の白など線で囲まれた白は残る。

```bash
for hyojo in tsujo ikari odoroki yorokobi kumon; do
  magick "$WORK/$hyojo.png" -alpha set -bordercolor white -border 1 -fill none -fuzz 8% \
    -draw "color 0,0 floodfill" -shave 1x1 -resize 512x512 -strip "PNG32:assets/faces/jin/$hyojo.png"
done
```

#### 5. 規格を確かめる

`lune run test KaoGraphic` で、登録した全表情の画像が 512 × 512 の透過ありの PNG かを確かめる。
見た目は、テストプレイで5表情を並べて撮って確かめる。

#### 6. Roblox に登録する

Studio MCP の `upload_image` は HTTP で配信した画像を受け取る。
リポジトリの直下でローカルの HTTP サーバーを立て、画像の URL を渡す。登録が済んだらサーバーを止める。

```bash
python3 -m http.server 8765 --bind 127.0.0.1 --directory assets/faces
```

`upload_image` に `http://localhost:8765/jin/tsujo.png` などを渡すと、`rbxassetid://…` が返る。
アップロードは開発者の Roblox アカウントの画像になり、Roblox の審査を通る。
返ったアセット ID を `src/shared/KaoGraphic.luau` の登録表に書く。

### プロンプト

#### 通常のプロンプト

刃のときの全文。キャラクターの特徴の行は、キャラクターごとに書き換える。

```text
Use your image generation tool to create ONE dialogue portrait ("face graphic") of the ninja character in the attached image (source.jpg). It will be shown next to dialogue text in a game.

Keep the character's identity exactly:
- dark navy ninja hood with the knot tails sticking out on the left side of the head
- dark navy mask covering the nose and mouth (the lower face stays hidden)
- gray forehead plate with three black diamond studs
- skin visible only around the eyes
- black ninja outfit with the net undershirt at the collar
- the sword hilt with the black-and-white wrapped grip sticking up behind the right shoulder

Style:
- the same flat cel-shaded look as the source: thick black outlines, flat colors, simple shading
- make it slightly cuter than the source: a bit bigger, rounder eyes and softer shapes, but do not change the design or colors

Composition (must be followed exactly, other expressions will be drawn on top of the same framing):
- square image, character facing the viewer (very slight three-quarter turn is fine), from the top of the head down to the upper chest
- head centered horizontally
- top of the head at about 8% from the top edge of the image
- eyes at about 42% from the top edge
- the upper chest is cut off by the bottom edge
- plain solid pure white background (#FFFFFF) with nothing else: no scenery, no floor shadow, no frame, no text, no signature

Expression: calm and neutral (eyes open, relaxed brows).

After the image is generated, copy the generated PNG file into the current working directory as tsujo.png (look in ~/.codex/generated_images for the newest file if needed). Reply with the path of the saved file.
```

#### 残りの表情のプロンプト

刃のときの全文。覆面で口元が隠れるキャラクター向けに、目と眉と漫符で表情を出す。
口元の見えるキャラクターは、口の形も変えてよいと書き足す。

```text
Use your image generation tool to create FOUR more dialogue portraits of the same ninja, one image per expression, by editing the attached base portrait tsujo.png (source.jpg is the original character art for reference).

Every image must keep exactly the same framing, size, position, outfit, colors, line style and plain pure white background (#FFFFFF) as tsujo.png. Change ONLY the eyes, the eyebrows drawn on the skin above the eyes, and small manga symbols near the head. The mask always keeps covering the nose and mouth. No text, no frame, no scenery.

1. ikari.png (angry): sharp narrowed eyes, brows slanted down toward the center, a small red anger mark (cross-shaped vein) on the hood near the forehead plate
2. odoroki.png (surprised): wide round eyes with small pupils, brows raised high, one small blue sweat drop beside the head
3. yorokobi.png (happy): eyes closed in happy arcs like ^ ^, light pink blush on the skin under the eyes
4. kumon.png (pained, anguished): eyes squeezed shut like > <, brows tilted up toward the center, two small blue sweat drops

After each image is generated, copy the generated PNG into the current working directory with the file name above (look in ~/.codex/generated_images for the newest files if needed). Reply with the list of saved paths.
```

### キャラクターごとの特徴の行

通常のプロンプトの「Keep the character's identity exactly」の行と、表情の書き分けの違いを、キャラクターごとに残す。
元画像は NINJAMCP の画像（括弧内は ID）。

#### 酉花（#012）

```text
- short dusty rose (reddish pink) bob hair with spiky ends and bangs over the forehead
- black headband with the knot tails sticking out on the left side of the head (left side of the image)
- gray forehead plate shaped like two downward-pointing triangles, each with one black diamond stud
- pinkish violet eyes, two tiny dark beauty marks under the eyes, soft pink blush on the cheeks
- the face is NOT masked: the mouth is visible
- black short-sleeved ninja top with gold stripes on the shoulders, a gold diagonal line along the crossed collar, and a small gold cross mark on the chest
- the sword hilt with the black-and-white wrapped grip and gold end sticking up behind the shoulder on the right side of the image
```

口元が見えるので、残りの表情では口の形も変える（怒りは歯を食いしばって叫ぶ、驚きは丸く開ける、喜びは大きく開けて笑う、苦悶は波線で食いしばる）。

#### 石舟斎（#038）

```text
- spiky black hair gathered into a tall spiky topknot, with an orange hair tie
- a white streak in the front bangs, falling over the right side of the image
- sharp orange-amber eyes with dark brows
- a small black goatee on the chin; the face is NOT masked, the mouth is visible
- black kimono coat (haori) with a stiff white stand-up collar, gray crest marks on the shoulder and red flame patterns on the sleeves
- black inner kimono crossed at the chest
```

通常の表情は、元画像に合わせて自信のある小さな笑みにした。喜びは元画像の大きく開けた笑い。

#### 金鬼（#005）

```text
- a red oni (demon) mask covers the whole face: two ivory horns on the forehead, thick angry brows carved on the mask, a big nose, a wide mouth with gray-white fangs and teeth
- the eyes seen through the mask: round pale yellow eyes with small glowing red pupils
- dark teal ninja hood over the head
- the mask is tied with a red-brown cloth band whose knot tails stick out on the left side of the head (left side of the image)
- shaggy light brown fur collar over both shoulders
- net undershirt at the neck, dark teal ninja outfit, a tan rope tied at the chest
```

鬼の面は形を変えず、面の穴から見える目と、その上の彫りの眉と、漫符だけで表情を出す。
怒りは湯気、喜びはきらめきを足した。

#### ハヤテ（#014）

```text
- messy dark gray spiky hair swept to the side
- golden yellow eyes with sharp brows
- a thin scar on the cheek under the eye on the right side of the image
- dark navy mask covering the nose and mouth (the lower face stays hidden)
- navy blue ninja outfit with the net undershirt at the collar and a small gray four-pointed star mark on the chest
- the sword hilt with the black-and-white wrapped grip and gold end sticking up behind the shoulder on the right side of the image
- his brown hawk partner "Narukami" (brown feathers, gray chest, yellow beak and eyes) perched on his shoulder on the left side of the image, small enough that the whole hawk fits inside the image and does not cover his face
```

相棒の鷹ナルカミを肩に乗せ、表情に合わせて鷹の目と翼も少し変える（怒りは翼を広げてにらむ、驚きは驚く、喜びは落ち着く、苦悶は心配そうにする）。

